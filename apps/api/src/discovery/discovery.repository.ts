import { randomUUID } from "node:crypto"

import { Injectable } from "@nestjs/common"
import { sql } from "kysely"

import type { PostingsTabValue } from "@eve/contracts"

import type { JobPostingStatus, RemoteBoardKey, StoredMatchItem, StoredRule } from "../db/schema.js"
import { TenantDatabase } from "../db/tenant-database.js"
import { type PageFilter, countMatching, ranksOf, readPage } from "./job-postings-query.js"
import type { StructuredFields } from "./rules/eligibility.js"
import { foldForKeywords } from "./rules/rule-result.js"

export type NewPosting = Readonly<{
  applicationUrl: string
  requisitionId: string
  applyUrl: string
  applicationSystem: string
  applyMode: "automatic" | "manual"
  origin: "employer_board" | "remote_board" | "pasted_link"
  employerBoardId: string | null
  remoteBoardKey: RemoteBoardKey | null
  attribution: Readonly<{ name: string; url: string }> | null
  title: string | null
  company: string | null
  postingText: string
  structured: StructuredFields
  status: JobPostingStatus
  skipReason: string | null
  skipDetail: string | null
  discoveredAt: Date
}>

export type StoredPosting = Readonly<{ id: string; created: boolean }>

export type EvaluationRecord = Readonly<{
  status: "ranked" | "excluded" | "skipped"
  skipReason: string | null
  skipDetail: string | null
  roleFamily: string
  eligibility: Readonly<{
    arrangement: "remote" | "relocation" | "onsite"
    relocationCountry: string | null
    employmentType: "direct" | "employer_of_record" | "contract" | null
    rules: StoredRule[]
    eligible: boolean
    normalizedMonthlyMaxUsd: string | null
    fxRateDate: string | null
  }>
  match: Readonly<{
    careerProfileVersion: number
    verdict: "strong" | "weak"
    weakReason: string | null
    coveredCount: number
    totalCount: number
    threshold: number
    items: StoredMatchItem[]
  }>
  evaluatedAt: Date
}>

/**
 * EPIC-0002 A1: every statement runs in the scope's `CandidateTx`. The
 * Candidate tables (`eligibility_result`, `match_evidence`,
 * `career_profile_version`) name `candidate_id`. `job_posting` (with its
 * status), the board catalog, `evaluation_setting`, `employer_list_state` and
 * `control_state` are shared tables until the `candidate_posting` split and
 * slices B and C; only the Operator reaches them until then.
 */
@Injectable()
export class DiscoveryRepository {
  constructor(private readonly tenant: TenantDatabase) {}

  /**
   * Stores a posting once per (application URL, requisition ID) (AC 3.2). A
   * concurrent insert of the same key loses on the unique index and reads the
   * winner, so discovery and a pasted link at the same moment store one row.
   */
  async storeOnce(posting: NewPosting): Promise<StoredPosting> {
    const id = randomUUID()
    const inserted = await this.tenant.run((tx) =>
      tx
      .insertInto("job_posting")
      .values({
        id,
        application_url: posting.applicationUrl,
        requisition_id: posting.requisitionId,
        apply_url: posting.applyUrl,
        application_system: posting.applicationSystem,
        apply_mode: posting.applyMode,
        origin: posting.origin,
        employer_board_id: posting.employerBoardId,
        remote_board_key: posting.remoteBoardKey,
        attribution_name: posting.attribution?.name ?? null,
        attribution_url: posting.attribution?.url ?? null,
        title: posting.title,
        title_folded: posting.title === null || posting.title.trim() === "" ? null : foldForKeywords(posting.title),
        company: posting.company,
        posting_text: posting.postingText,
        structured: JSON.stringify(posting.structured),
        status: posting.status,
        skip_reason: posting.skipReason,
        skip_detail: posting.skipDetail,
        evaluation_failure: null,
        role_family: null,
        discovered_at: posting.discoveredAt,
        evaluated_at: null,
      })
      .onConflict((oc) => oc.columns(["application_url", "requisition_id"]).doNothing())
      .returning("id")
      .executeTakeFirst()
    )
    if (inserted) return { id: inserted.id, created: true }
    const existing = await this.findByKey(posting.applicationUrl, posting.requisitionId)
    if (!existing) throw new Error("Job Posting vanished after a conflicting insert")
    return { id: existing.id, created: false }
  }

  findByKey(applicationUrl: string, requisitionId: string) {
    return this.tenant.run((tx) =>
      tx
        .selectFrom("job_posting")
        .select(["id"])
        .where("application_url", "=", applicationUrl)
        .where("requisition_id", "=", requisitionId)
        .executeTakeFirst()
    )
  }

  /** A pasted URL that matches a stored posting's application or apply URL, before any network read. */
  findByUrl(applicationUrl: string) {
    return this.tenant.run((tx) =>
      tx
        .selectFrom("job_posting")
        .select(["id"])
        .where((eb) => eb.or([eb("application_url", "=", applicationUrl), eb("apply_url", "=", applicationUrl)]))
        .orderBy("discovered_at")
        .executeTakeFirst()
    )
  }

  findPosting(id: string) {
    return this.tenant.run((tx) => tx.selectFrom("job_posting").selectAll().where("id", "=", id).executeTakeFirst())
  }

  /** Slice 8: one keyset page of the list, with its global ranks (job-postings-query.ts). */
  readPage(input: Parameters<typeof readPage>[2]) {
    return this.tenant.run((tx, candidateId) => readPage(tx, candidateId, input))
  }

  countMatching(tab: PostingsTabValue, filter: PageFilter): Promise<number> {
    return this.tenant.run((tx) => countMatching(tx, tab, filter))
  }

  ranksOf(ids: readonly string[]): Promise<Map<string, number>> {
    return this.tenant.run((tx, candidateId) => ranksOf(tx, candidateId, ids))
  }

  /** Postings saved during a cost pause, oldest first (cost-ceiling.feature @r4). */
  async waitingIds(limit: number): Promise<string[]> {
    const rows = await this.tenant.run((tx) => tx.selectFrom("job_posting").select("id").where("status", "=", "waiting_to_be_checked").orderBy("discovered_at").orderBy("id").limit(limit).execute())
    return rows.map((row) => row.id)
  }

  countWaiting(): Promise<number> {
    return this.tenant.run((tx) =>
      tx
        .selectFrom("job_posting")
        .select((eb) => eb.fn.countAll<string>().as("n"))
        .where("status", "=", "waiting_to_be_checked")
        .executeTakeFirstOrThrow()
        .then((row) => Number(row.n))
    )
  }

  /** `date` columns are read as text so no time zone can shift the day. */
  findEligibility(id: string) {
    return this.tenant.run((tx, candidateId) =>
      tx
      .selectFrom("eligibility_result")
      .selectAll()
      .select((eb) => eb.cast<string | null>("fx_rate_date", "text").as("fx_rate_date"))
      .where("candidate_id", "=", candidateId)
      .where("job_posting_id", "=", id)
      .executeTakeFirst()
    )
  }

  findMatch(id: string) {
    return this.tenant.run((tx, candidateId) => tx.selectFrom("match_evidence").selectAll().where("candidate_id", "=", candidateId).where("job_posting_id", "=", id).executeTakeFirst())
  }

  findMatchCounts(ids: readonly string[]) {
    if (ids.length === 0) return Promise.resolve([])
    return this.tenant.run((tx, candidateId) =>
      tx.selectFrom("match_evidence").select(["job_posting_id", "covered_count", "total_count"]).where("candidate_id", "=", candidateId).where("job_posting_id", "in", ids).execute()
    )
  }

  findUnverifiedLabels(ids: readonly string[]) {
    if (ids.length === 0) return Promise.resolve([])
    return this.tenant.run((tx, candidateId) =>
      tx.selectFrom("eligibility_result").select(["job_posting_id", "rules"]).where("candidate_id", "=", candidateId).where("job_posting_id", "in", ids).execute()
    )
  }

  /** Moves a posting to "checking" from one of `from`; false when it is in any other state. */
  async moveToChecking(id: string, from: readonly JobPostingStatus[]): Promise<boolean> {
    const result = await this.tenant.run((tx) =>
      tx
        .updateTable("job_posting")
        .set({ status: "checking", evaluation_failure: null })
        .where("id", "=", id)
        .where("status", "in", from)
        .executeTakeFirst()
    )
    return Number(result.numUpdatedRows) > 0
  }

  async markFailed(id: string, failure: string, at: Date): Promise<void> {
    await this.tenant.run((tx) =>
      tx
        .updateTable("job_posting")
        .set({ status: "evaluation_failed", evaluation_failure: failure, evaluated_at: at })
        .where("id", "=", id)
        .execute()
    )
  }

  async markWaiting(id: string): Promise<void> {
    await this.tenant.run((tx) => tx.updateTable("job_posting").set({ status: "waiting_to_be_checked" }).where("id", "=", id).execute())
  }

  /** Writes the evaluation in one transaction: eligibility_result, match_evidence and the posting's status. */
  async recordEvaluation(id: string, record: EvaluationRecord): Promise<void> {
    await this.tenant.run(async (trx, candidateId) => {
      const eligibility = {
        arrangement: record.eligibility.arrangement,
        relocation_country: record.eligibility.relocationCountry,
        employment_type: record.eligibility.employmentType,
        rules: JSON.stringify(record.eligibility.rules),
        eligible: record.eligibility.eligible,
        normalized_monthly_max_usd: record.eligibility.normalizedMonthlyMaxUsd,
        fx_rate_date: record.eligibility.fxRateDate,
        evaluated_at: record.evaluatedAt,
      }
      await trx
        .insertInto("eligibility_result")
        .values({ candidate_id: candidateId, job_posting_id: id, ...eligibility })
        .onConflict((oc) => oc.columns(["candidate_id", "job_posting_id"]).doUpdateSet(eligibility))
        .execute()
      const match = {
        career_profile_version: record.match.careerProfileVersion,
        verdict: record.match.verdict,
        weak_reason: record.match.weakReason,
        covered_count: record.match.coveredCount,
        total_count: record.match.totalCount,
        threshold: record.match.threshold.toFixed(3),
        items: JSON.stringify(record.match.items),
        evaluated_at: record.evaluatedAt,
      }
      await trx
        .insertInto("match_evidence")
        .values({ candidate_id: candidateId, job_posting_id: id, ...match })
        .onConflict((oc) => oc.columns(["candidate_id", "job_posting_id"]).doUpdateSet(match))
        .execute()
      await trx
        .updateTable("job_posting")
        .set({
          status: record.status,
          skip_reason: record.skipReason,
          skip_detail: record.skipDetail,
          role_family: record.roleFamily,
          evaluation_failure: null,
          evaluated_at: record.evaluatedAt,
        })
        .where("id", "=", id)
        .execute()
    })
  }

  // Settings, pauses and Job Sources.

  readControl() {
    return this.tenant.run((tx) => tx.selectFrom("control_state").selectAll().executeTakeFirstOrThrow())
  }

  async readSettings(): Promise<{ matchThreshold: number; hoursCutoff: string; hoursTimeZone: string }> {
    const row = await this.tenant.run((tx) => tx.selectFrom("evaluation_setting").selectAll().executeTakeFirstOrThrow())
    return { matchThreshold: Number(row.match_threshold), hoursCutoff: row.hours_cutoff, hoursTimeZone: row.hours_time_zone }
  }

  async updateHours(hoursCutoff: string, hoursTimeZone: string, at: Date): Promise<void> {
    await this.tenant.run((tx) => tx.updateTable("evaluation_setting").set({ hours_cutoff: hoursCutoff, hours_time_zone: hoursTimeZone, updated_at: at }).execute())
  }

  readEmployerListState() {
    return this.tenant.run((tx) => tx.selectFrom("employer_list_state").selectAll().executeTakeFirstOrThrow())
  }

  /** Idempotent: the first approval time is kept. */
  async approveEmployerList(at: Date): Promise<void> {
    await this.tenant.run((tx) => tx.updateTable("employer_list_state").set({ approved_at: sql`coalesce(approved_at, ${at})` }).execute())
  }

  listEmployerBoards() {
    return this.tenant.run((tx) => tx.selectFrom("employer_board").selectAll().orderBy("position").execute())
  }

  listRemoteBoards() {
    return this.tenant.run((tx) =>
      tx
        .selectFrom("remote_board")
        .selectAll()
        .select((eb) => eb.cast<string | null>("verified_on", "text").as("verified_on"))
        .orderBy("position")
        .execute()
    )
  }

  findRemoteBoard(key: string) {
    return this.tenant.run((tx) =>
      tx
        .selectFrom("remote_board")
        .selectAll()
        .select((eb) => eb.cast<string | null>("verified_on", "text").as("verified_on"))
        .where("key", "=", key as RemoteBoardKey)
        .executeTakeFirst()
    )
  }

  async verifyRemoteBoard(key: RemoteBoardKey, verifiedOn: string, basis: string): Promise<void> {
    await this.tenant.run((tx) => tx.updateTable("remote_board").set({ verified_on: verifiedOn, verification_basis: basis }).where("key", "=", key).execute())
  }

  async setRemoteBoardEnabled(key: RemoteBoardKey, enabled: boolean): Promise<void> {
    await this.tenant.run((tx) => tx.updateTable("remote_board").set({ enabled }).where("key", "=", key).execute())
  }

  /**
   * Claims today's read of a board: true only if it was not read since `since`
   * (start of today in Africa/Lagos). Enforces "at most once a day per board".
   */
  async claimBoardRead(table: "employer_board" | "remote_board", id: string, since: Date, at: Date): Promise<boolean> {
    const result =
      table === "employer_board"
        ? await this.tenant.run((tx) =>
          tx
              .updateTable("employer_board")
              .set({ last_read_at: at })
              .where("id", "=", id)
              .where((eb) => eb.or([eb("last_read_at", "is", null), eb("last_read_at", "<", since)]))
              .executeTakeFirst()
          )
        : await this.tenant.run((tx) =>
          tx
              .updateTable("remote_board")
              .set({ last_read_at: at })
              .where("key", "=", id as RemoteBoardKey)
              .where((eb) => eb.or([eb("last_read_at", "is", null), eb("last_read_at", "<", since)]))
              .executeTakeFirst()
          )
    return Number(result.numUpdatedRows) > 0
  }

  approvedFacts() {
    return this.tenant.run((tx, candidateId) =>
      tx.selectFrom("career_profile_version").select(["version", "sections"]).where("candidate_id", "=", candidateId).where("status", "=", "approved").executeTakeFirst()
    )
  }
}
