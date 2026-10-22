import { randomUUID } from "node:crypto"

import { Injectable } from "@nestjs/common"
import { sql } from "kysely"

import type { PostingsTabValue } from "@eve/contracts"

import type { JobPostingStatus, RemoteBoardKey, StoredMatchItem, StoredRule, StoredTechnology } from "../db/schema.js"
import { type CandidateTx, TenantDatabase } from "../db/tenant-database.js"
import { applyTransactionTimeouts, transactionTimeouts } from "../db/transaction-timeouts.js"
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

/** What the evaluation found from the posting alone; the verdict is decided under the criteria lock. */
export type EvaluationRecord = Readonly<{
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
    coveredCount: number
    totalCount: number
    items: StoredMatchItem[]
  }>
  /** null = no technology data (AC 4.8). */
  technologies: readonly StoredTechnology[] | null
  evaluatedAt: Date
}>

/** The stored Job criteria (EPIC-0004). */
export type StoredJobCriteria = Readonly<{
  minCoreMatchPercent: number
  frameworks: string[]
  technologies: string[]
  version: number
}>

/** Steps 4 and 5 of AC 5.1 and the stored Match verdict, decided with the criteria read under lock. */
export type CriteriaVerdict = Readonly<{
  status: "ranked" | "excluded" | "skipped"
  skipReason: string | null
  skipDetail: string | null
  verdict: "strong" | "weak"
  weakReason: string | null
  /** Canonical entries of both lists (match_evidence.criteria_technologies). */
  criteriaTechnologies: string[]
}>

/** A posting as one Candidate sees it: shared facts from `job_posting p`, their own state from `candidate_posting cp`. */
const POSTING_LIST_COLUMNS = [
  "p.id",
  "p.application_url",
  "p.requisition_id",
  "p.apply_url",
  "p.application_system",
  "p.apply_mode",
  "cp.origin",
  "p.employer_board_id",
  "p.remote_board_key",
  "p.attribution_name",
  "p.attribution_url",
  "p.title",
  "p.company",
  "p.posting_text",
  "p.structured",
  "cp.status",
  "cp.skip_reason",
  "cp.skip_detail",
  "cp.evaluation_failure",
  "p.role_family",
  "cp.discovered_at",
  "cp.evaluated_at",
] as const

/**
 * Bounds the evaluator's wait for a Job criteria save (architecture "Risks: lock
 * waits in the worker"): 5 s. The evaluator runs in the worker and, for a pasted
 * link, in the api, whose pool statement_timeout is also 5 s; the local 10 s
 * statement bound lets the lock wait end with 55P03, which is retried (QA-G5-2).
 */
export const VERDICT_TIMEOUTS = transactionTimeouts(5_000, 10_000)

/**
 * EPIC-0002 A1: every statement runs in the scope's `CandidateTx`. The
 * Candidate tables (`candidate_posting`, `eligibility_result`,
 * `match_evidence`, `career_profile_version`, `job_criteria`) name
 * `candidate_id`. `job_posting` holds shared posting facts only (item 6); a
 * Candidate's status, skip and evaluation state is their `candidate_posting`
 * row. The board catalog, `evaluation_setting`, `employer_list_state` and
 * `control_state` stay shared until slices B and C; only the Operator reaches
 * them until then.
 */
@Injectable()
export class DiscoveryRepository {
  constructor(private readonly tenant: TenantDatabase) {}

  /**
   * Stores a posting once per (application URL, requisition ID) (AC 3.2). A
   * concurrent insert of the same key loses on the unique index and uses the
   * winner, so discovery and a pasted link at the same moment store one row.
   * Then the scope's Candidate gets their `candidate_posting` row, also once:
   * `created` is true only when this call created that Candidate's row, so a
   * posting another Candidate already holds is new to this one (item 6).
   * The pre-filter skip is also kept on the posting (`prefilter_skip`, r4).
   */
  async storeOnce(posting: NewPosting): Promise<StoredPosting> {
    return this.tenant.run(async (tx, candidateId) => {
      const jobPostingId = await insertPostingOnce(tx, posting)
      const held = await tx
        .insertInto("candidate_posting")
        .values({
          candidate_id: candidateId,
          job_posting_id: jobPostingId,
          origin: posting.origin,
          status: posting.status,
          skip_reason: posting.skipReason,
          skip_detail: posting.skipDetail,
          evaluation_failure: null,
          discovered_at: posting.discoveredAt,
          evaluated_at: null,
        })
        .onConflict((oc) => oc.columns(["candidate_id", "job_posting_id"]).doNothing())
        .returning("job_posting_id")
        .executeTakeFirst()
      return { id: jobPostingId, created: held !== undefined }
    })
  }

  findByKey(applicationUrl: string, requisitionId: string) {
    return this.tenant.run((tx) => findPostingIdByKey(tx, applicationUrl, requisitionId))
  }

  /** A pasted URL that matches a posting this Candidate holds, by its application or apply URL, before any network read. */
  findByUrl(applicationUrl: string) {
    return this.tenant.run((tx, candidateId) =>
      tx
        .selectFrom("job_posting as p")
        .innerJoin("candidate_posting as cp", (join) => join.onRef("cp.job_posting_id", "=", "p.id").on("cp.candidate_id", "=", candidateId))
        .select(["p.id"])
        .where((eb) => eb.or([eb("p.application_url", "=", applicationUrl), eb("p.apply_url", "=", applicationUrl)]))
        .orderBy("cp.discovered_at")
        .executeTakeFirst()
    )
  }

  /** The posting as this Candidate sees it; undefined when they do not hold it (another Candidate's posting is not found). */
  findPosting(id: string) {
    return this.tenant.run((tx, candidateId) =>
      tx
        .selectFrom("job_posting as p")
        .innerJoin("candidate_posting as cp", (join) => join.onRef("cp.job_posting_id", "=", "p.id").on("cp.candidate_id", "=", candidateId))
        .select(POSTING_LIST_COLUMNS)
        .select(sql<boolean>`p.technologies is null`.as("technologies_missing"))
        .where("p.id", "=", id)
        .executeTakeFirst()
    )
  }

  /** Slice 8: one keyset page of the list, with its global ranks (job-postings-query.ts). */
  readPage(input: Parameters<typeof readPage>[2]) {
    return this.tenant.run((tx, candidateId) => readPage(tx, candidateId, input))
  }

  countMatching(tab: PostingsTabValue, filter: PageFilter): Promise<number> {
    return this.tenant.run((tx, candidateId) => countMatching(tx, candidateId, tab, filter))
  }

  ranksOf(ids: readonly string[]): Promise<Map<string, number>> {
    return this.tenant.run((tx, candidateId) => ranksOf(tx, candidateId, ids))
  }

  /** Postings saved during a cost pause, oldest first (cost-ceiling.feature @r4). */
  async waitingIds(limit: number): Promise<string[]> {
    const rows = await this.tenant.run((tx, candidateId) =>
      tx
        .selectFrom("candidate_posting")
        .select("job_posting_id")
        .where("candidate_id", "=", candidateId)
        .where("status", "=", "waiting_to_be_checked")
        .orderBy("discovered_at")
        .orderBy("job_posting_id")
        .limit(limit)
        .execute()
    )
    return rows.map((row) => row.job_posting_id)
  }

  countWaiting(): Promise<number> {
    return this.tenant.run((tx, candidateId) =>
      tx
        .selectFrom("candidate_posting")
        .select((eb) => eb.fn.countAll<string>().as("n"))
        .where("candidate_id", "=", candidateId)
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
      tx
        .selectFrom("match_evidence")
        .select(["job_posting_id", "covered_count", "total_count", "threshold"])
        .where("candidate_id", "=", candidateId)
        .where("job_posting_id", "in", ids)
        .execute()
    )
  }

  findUnverifiedLabels(ids: readonly string[]) {
    if (ids.length === 0) return Promise.resolve([])
    return this.tenant.run((tx, candidateId) =>
      tx.selectFrom("eligibility_result").select(["job_posting_id", "rules"]).where("candidate_id", "=", candidateId).where("job_posting_id", "in", ids).execute()
    )
  }

  /** Moves this Candidate's posting to "checking" from one of `from`; false when it is in any other state. */
  async moveToChecking(id: string, from: readonly JobPostingStatus[]): Promise<boolean> {
    const result = await this.tenant.run((tx, candidateId) =>
      tx
        .updateTable("candidate_posting")
        .set({ status: "checking", evaluation_failure: null })
        .where("candidate_id", "=", candidateId)
        .where("job_posting_id", "=", id)
        .where("status", "in", from)
        .executeTakeFirst()
    )
    return Number(result.numUpdatedRows) > 0
  }

  async markFailed(id: string, failure: string, at: Date): Promise<void> {
    await this.tenant.run((tx, candidateId) =>
      tx
        .updateTable("candidate_posting")
        .set({ status: "evaluation_failed", evaluation_failure: failure, evaluated_at: at })
        .where("candidate_id", "=", candidateId)
        .where("job_posting_id", "=", id)
        .execute()
    )
  }

  async markWaiting(id: string): Promise<void> {
    await this.tenant.run((tx, candidateId) =>
      tx.updateTable("candidate_posting").set({ status: "waiting_to_be_checked" }).where("candidate_id", "=", candidateId).where("job_posting_id", "=", id).execute()
    )
  }

  /**
   * Writes the evaluation in one transaction: eligibility_result, match_evidence
   * and the posting's status (EPIC-0004 AC 5.6, 5.10). The Job criteria row is
   * read FOR SHARE inside that transaction, after the model call, and `decide`
   * applies them. A save holds FOR UPDATE while it re-decides, so whichever
   * commits second sees the other: no verdict outlives superseded criteria. A
   * lock timeout is retried once; the model result is already in memory.
   */
  async recordEvaluation(
    id: string,
    record: EvaluationRecord,
    decide: (criteria: StoredJobCriteria) => CriteriaVerdict
  ): Promise<StoredJobCriteria> {
    try {
      return await this.recordEvaluationOnce(id, record, decide)
    } catch (error) {
      if (!isLockTimeout(error)) throw error
      return this.recordEvaluationOnce(id, record, decide)
    }
  }

  private async recordEvaluationOnce(
    id: string,
    record: EvaluationRecord,
    decide: (criteria: StoredJobCriteria) => CriteriaVerdict
  ): Promise<StoredJobCriteria> {
    return this.tenant.run(async (trx, candidateId) => {
      await applyTransactionTimeouts(trx, VERDICT_TIMEOUTS)
      const row = await criteriaRow(trx, candidateId).forShare().executeTakeFirstOrThrow()
      const criteria = criteriaOf(row)
      const verdict = decide(criteria)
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
        verdict: verdict.verdict,
        weak_reason: verdict.weakReason,
        covered_count: record.match.coveredCount,
        total_count: record.match.totalCount,
        threshold: (criteria.minCoreMatchPercent / 100).toFixed(3),
        items: JSON.stringify(record.match.items),
        evaluated_at: record.evaluatedAt,
        criteria_version: criteria.version,
        criteria_technologies: verdict.criteriaTechnologies,
      }
      await trx
        .insertInto("match_evidence")
        .values({ candidate_id: candidateId, job_posting_id: id, ...match })
        .onConflict((oc) => oc.columns(["candidate_id", "job_posting_id"]).doUpdateSet(match))
        .execute()
      await trx
        .updateTable("candidate_posting")
        .set({ status: verdict.status, skip_reason: verdict.skipReason, skip_detail: verdict.skipDetail, evaluation_failure: null, evaluated_at: record.evaluatedAt })
        .where("candidate_id", "=", candidateId)
        .where("job_posting_id", "=", id)
        .execute()
      // Role family and technologies are facts about the posting, shared by every Candidate (r4).
      await trx
        .updateTable("job_posting")
        .set({ role_family: record.roleFamily, technologies: record.technologies === null ? null : JSON.stringify(record.technologies) })
        .where("id", "=", id)
        .execute()
      return criteria
    })
  }

  /** The current Job criteria, without a lock (read path). */
  async readCriteria(): Promise<StoredJobCriteria> {
    return criteriaOf(await this.tenant.run((tx, candidateId) => criteriaRow(tx, candidateId).executeTakeFirstOrThrow()))
  }

  /**
   * The verified technologies of one posting; null = no technology data.
   * SEC-011 (AC 5.11): only `{ name: string, quote: string }` entries are
   * returned. Anything else stored is dropped, so the detail never fails on it.
   */
  async findTechnologies(id: string): Promise<StoredTechnology[] | null> {
    const row = await this.tenant.run((tx) => tx.selectFrom("job_posting").select("technologies").where("id", "=", id).executeTakeFirst())
    return wellFormedTechnologies(row?.technologies ?? null)
  }

  /** AC 6.3 inputs over every posting, not the 500-row list: ranked count and criteria-skip count. */
  async criteriaEmptyStateCounts(): Promise<{ ranked: number; criteriaSkipped: number }> {
    const row = await this.tenant.run((tx, candidateId) =>
      tx
        .selectFrom("candidate_posting")
        .where("candidate_id", "=", candidateId)
        .select((eb) => [
          eb.fn.countAll<string>().filterWhere("status", "=", "ranked").as("ranked"),
          eb.fn
            .countAll<string>()
            .filterWhere((w) => w.and([w("status", "=", "skipped"), w("skip_reason", "in", ["weak_core_match", "technology_mismatch"])]))
            .as("criteria_skipped"),
        ])
        .executeTakeFirstOrThrow()
    )
    return { ranked: Number(row.ranked), criteriaSkipped: Number(row.criteria_skipped) }
  }

  // Settings, pauses and Job Sources.

  readControl() {
    return this.tenant.run((tx) => tx.selectFrom("control_state").selectAll().executeTakeFirstOrThrow())
  }

  /** The hours rule settings. The minimum core Match lives in `job_criteria` (EPIC-0004 AC 2.4, 7.2). */
  async readSettings(): Promise<{ hoursCutoff: string; hoursTimeZone: string }> {
    const row = await this.tenant.run((tx) => tx.selectFrom("evaluation_setting").select(["hours_cutoff", "hours_time_zone"]).executeTakeFirstOrThrow())
    return { hoursCutoff: row.hours_cutoff, hoursTimeZone: row.hours_time_zone }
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

/** Inserts the shared posting once per requisition key; returns the stored id, this insert's or the winner's. */
async function insertPostingOnce(tx: CandidateTx, posting: NewPosting): Promise<string> {
  const inserted = await tx
    .insertInto("job_posting")
    .values({
      id: randomUUID(),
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
      role_family: null,
      discovered_at: posting.discoveredAt,
      prefilter_skip: posting.skipReason === "not_software_role" ? "not_software_role" : null,
    })
    .onConflict((oc) => oc.columns(["application_url", "requisition_id"]).doNothing())
    .returning("id")
    .executeTakeFirst()
  if (inserted) return inserted.id
  const existing = await findPostingIdByKey(tx, posting.applicationUrl, posting.requisitionId)
  if (!existing) throw new Error("Job Posting vanished after a conflicting insert")
  return existing.id
}

function findPostingIdByKey(tx: CandidateTx, applicationUrl: string, requisitionId: string) {
  return tx.selectFrom("job_posting").select(["id"]).where("application_url", "=", applicationUrl).where("requisition_id", "=", requisitionId).executeTakeFirst()
}

/** The Candidate's one `job_criteria` row (EPIC-0002 A1: keyed by `candidate_id`, RLS-backed). */
export function criteriaRow(tx: CandidateTx, candidateId: string) {
  return tx.selectFrom("job_criteria").selectAll().where("candidate_id", "=", candidateId)
}

export function criteriaOf(row: Readonly<{ min_core_match_percent: number; frameworks: string[]; technologies: string[]; version: number }>): StoredJobCriteria {
  return { minCoreMatchPercent: row.min_core_match_percent, frameworks: row.frameworks, technologies: row.technologies, version: row.version }
}

/** Keeps stored entries shaped `{ name: string, quote: string }`; a stored non-array is data that mentions nothing. */
export function wellFormedTechnologies(stored: unknown): StoredTechnology[] | null {
  if (stored === null) return null
  if (!Array.isArray(stored)) return []
  return stored.flatMap((entry: unknown) => {
    if (typeof entry !== "object" || entry === null) return []
    const { name, quote } = entry as Record<string, unknown>
    return typeof name === "string" && typeof quote === "string" ? [{ name, quote }] : []
  })
}

/** Postgres `lock_not_available` (55P03): a `lock_timeout` expired. */
export function isLockTimeout(error: unknown): boolean {
  return typeof error === "object" && error !== null && "code" in error && (error as { code: unknown }).code === "55P03"
}
