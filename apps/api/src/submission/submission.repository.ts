import { randomUUID } from "node:crypto"

import { Injectable } from "@nestjs/common"
import { sql } from "../db/sql.js"

import { CandidateScope } from "../db/candidate-scope.js"
import type { BlockedReason, BlockedSubReason, EvidenceKind, JobPostingStatus } from "../db/schema.js"
import { type CandidateTx, TenantDatabase } from "../db/tenant-database.js"
import { applyTransactionTimeouts, transactionTimeouts } from "../db/transaction-timeouts.js"
import { normaliseApplicationUrl } from "../discovery/application-url.js"
import { tierMapIn } from "../discovery/tier-map.js"
import { sharePreferences } from "../preferences/preferences-lock.js"
import { readPreferences } from "../preferences/preferences-read.js"
import type { AnswerSources } from "./answer-assignment.js"
import { roleLocationOf, workContextOf } from "./work-context.js"
import { eligibilityPreferencesOf } from "../discovery/rules/eligibility.js"
import { recheckEligibility } from "./eligibility-recheck.js"
import type { FormControl } from "./form-session.js"
import { visibilityFactsOf } from "../discovery/discovery.repository.js"
import { hiddenReason, visibilityContext } from "../discovery/visibility.js"

export const DAILY_CAP = 5

/**
 * A queued automatic Application's posting status still allows the submission:
 * ranked, or skipped or excluded when the Candidate chose "apply anyway".
 */
export function isSubmittableStatus(status: JobPostingStatus, candidateOverrideAt: Date | null): boolean {
  if (status === "ranked") return true
  return candidateOverrideAt !== null && (status === "skipped" || status === "excluded")
}

/** States in which an Application is "active" for the same-company rule (AC 6.6). */
export const ACTIVE_STATES = ["queued", "submit_claimed", "submitting", "confirmed", "uncertain", "blocked"] as const

export type ClaimRefusal = "paused" | "gate_not_passed" | "automatic_disabled" | "cap_reached" | "duplicate" | "same_company" | "not_claimable" | "posting_closed"

/**
 * SEC-014: bounds an automatic claim's lock waits (the Job criteria share lock
 * behind a save, the Application row, the company and day locks): 5 s lock,
 * 10 s statement, the create's pair. The lock bound is shorter than the
 * statement bound, so a wait behind a save ends with 55P03, not 57014 (QA-G5-2).
 */
export const CLAIM_TIMEOUTS = transactionTimeouts(5_000, 10_000)

type Db = CandidateTx

/** The Candidate whose `CandidateTx` a method runs in (`forCandidate` sets the scope with the setting). */
const cid = (): string => CandidateScope.require()

/**
 * EPIC-0002 A1: the scope's Candidate's Applications, submission days, events,
 * existing applications, activation state and outbox rows. Every statement runs
 * in a `CandidateTx` and names its `candidate_id`; methods that take a `db`
 * run inside the caller's `run` transaction. `job_posting` and `control_state`
 * are shared tables; a posting's status, origin and discovery time are the
 * Candidate's `candidate_posting` row (item 6). Submission is Operator only until slice E.
 */
@Injectable()
export class SubmissionRepository {
  constructor(private readonly tenant: TenantDatabase) {}

  /** One transaction for the scope's Candidate (replaces the raw `database` handle). */
  run<T>(work: (tx: CandidateTx, candidateId: string) => Promise<T>): Promise<T> {
    return this.tenant.run(work)
  }

  findApplication(id: string) {
    return this.tenant.run((tx, candidateId) =>
      tx
        .selectFrom("application")
        .selectAll()
        .select((eb) => [eb.cast<string | null>("submitted_local_day", "text").as("submitted_local_day"), eb.cast<string | null>("queued_for_local_day", "text").as("queued_for_local_day")])
        .where("candidate_id", "=", candidateId)
        .where("id", "=", id)
        .executeTakeFirst()
    )
  }

  findPostingForApplication(applicationId: string) {
    return this.tenant.run((tx, candidateId) =>
      tx
        .selectFrom("application")
        .innerJoin("job_posting", "job_posting.id", "application.job_posting_id")
        .innerJoin("candidate_posting", (join) => join.onRef("candidate_posting.job_posting_id", "=", "job_posting.id").on("candidate_posting.candidate_id", "=", candidateId))
        .select(["job_posting.id", "job_posting.apply_url", "job_posting.application_url", "candidate_posting.status", "job_posting.apply_mode", "job_posting.application_system", "application.candidate_override_at"])
        .where("application.candidate_id", "=", candidateId)
        .where("application.id", "=", applicationId)
        .executeTakeFirst()
    )
  }

  findDocuments(applicationId: string) {
    return this.tenant.run((tx, candidateId) =>
      tx.selectFrom("tailored_document").select(["kind", "pdf_storage_name"]).where("candidate_id", "=", candidateId).where("application_id", "=", applicationId).execute()
    )
  }

  readControl() {
    return this.tenant.run((tx) => tx.selectFrom("control_state").select(["global_paused", "cost_paused"]).executeTakeFirstOrThrow())
  }

  readActivation() {
    return this.tenant.run((tx, candidateId) => tx.selectFrom("activation_state").selectAll().where("candidate_id", "=", candidateId).executeTakeFirstOrThrow())
  }

  /**
   * One transaction, statements in turn: a pooled Promise.all would need four connections.
   * EPIC-0002 B1: the work context comes from the Candidate's Job Preferences
   * (never `candidate_setting.work_authorization`), and the role location from
   * the Application's stored Eligibility result.
   */
  answerSources(applicationId: string) {
    return this.tenant.run(async (tx, candidateId) => {
      const contact = (await tx.selectFrom("candidate_contact").select(["full_name", "lines"]).where("candidate_id", "=", candidateId).executeTakeFirst()) ?? { full_name: "", lines: [] as string[] }
      const preferences = await readPreferences(tx, candidateId)
      const eligibility = await tx
        .selectFrom("application")
        .innerJoin("eligibility_result as e", (join) => join.onRef("e.job_posting_id", "=", "application.job_posting_id").on("e.candidate_id", "=", candidateId))
        .select(["e.arrangement", "e.relocation_country", "e.rules"])
        .where("application.candidate_id", "=", candidateId)
        .where("application.id", "=", applicationId)
        .executeTakeFirst()
      const answers = await tx.selectFrom("approved_answer").select(["answer_group", "topic", "skill", "question", "value"]).where("candidate_id", "=", candidateId).execute()
      const salaries = await tx.selectFrom("gross_salary_answer").select(["kind", "amount", "currency", "period"]).where("candidate_id", "=", candidateId).execute()
      return { contact, preferences, eligibility: eligibility ?? null, answers, salaries }
    })
  }

  /** The Candidate's answers, salary and work context in the shape answer assignment reads, for one Application. */
  async loadAnswerSources(applicationId: string): Promise<AnswerSources> {
    const { contact, preferences, eligibility, answers, salaries } = await this.answerSources(applicationId)
    const salary = (kind: "gross_salary_policy" | "current_salary") => {
      const row = salaries.find((item) => item.kind === kind)
      return row ? { amount: row.amount, currency: row.currency, period: row.period } : null
    }
    return {
      fullName: contact.full_name,
      contactLines: contact.lines,
      // No record (STEP3_DEFAULTS has no home country): null, so every work question blocks.
      work: preferences === null ? null : workContextOf(preferences.values),
      roleLocation: roleLocationOf(eligibility),
      answers: answers.map((row) => ({ group: row.answer_group, topic: row.topic, skill: row.skill, question: row.question, value: row.value })),
      grossSalaryPolicy: salary("gross_salary_policy"),
      currentSalary: salary("current_salary"),
    }
  }

  /**
   * Replaces the recorded form controls for one Application. False, and nothing
   * stored, when the Application's details were deleted while the form was read (SEC-701).
   */
  async saveFormRead(applicationId: string, host: string, controls: readonly FormControl[], at: Date): Promise<boolean> {
    const stored = JSON.stringify(
      controls.map(({ ref, label, kind, required, options, fieldName, fieldId, schemaQuestion }) => ({
        ref,
        label,
        kind,
        required,
        ...(options ? { options: [...options] } : {}),
        ...(fieldName ? { fieldName } : {}),
        ...(fieldId ? { fieldId } : {}),
        ...(schemaQuestion ? { schemaQuestion: { text: schemaQuestion.text, fieldName: schemaQuestion.fieldName, ...(schemaQuestion.options ? { options: [...schemaQuestion.options] } : {}) } } : {}),
      }))
    )
    return this.tenant.run(async (trx, candidateId) => {
      if (!(await this.isLive(trx, applicationId))) return false
      await trx
        .insertInto("application_form_read")
        .values({ candidate_id: candidateId, application_id: applicationId, host, controls: stored, read_at: at })
        .onConflict((oc) => oc.column("application_id").doUpdateSet({ host, controls: stored, read_at: at }))
        .execute()
      return true
    })
  }

  /** Locks the Application row against deletion (which takes it FOR UPDATE) and says whether its details are still there. */
  private async isLive(db: Db, applicationId: string): Promise<boolean> {
    const row = await db.selectFrom("application").select("details_deleted_at").where("candidate_id", "=", cid()).where("id", "=", applicationId).forShare().executeTakeFirst()
    return row !== undefined && row.details_deleted_at === null
  }

  async logEvent(applicationId: string | null, kind: string, detail: string | null, at: Date, db?: Db): Promise<void> {
    const write = (tx: Db, candidateId: string) => tx.insertInto("submission_event").values({ id: randomUUID(), candidate_id: candidateId, application_id: applicationId, kind, detail, created_at: at }).execute()
    await (db ? write(db, cid()) : this.tenant.run(write))
  }

  /**
   * The claim (architecture r1 journey 2 step 5), in one transaction: lock the
   * Application row and today's `submission_day` row, re-check pause, gate,
   * duplicates, same company and the cap, then set `submit_claimed` with a new
   * attempt ID. Automatic claims count against the cap; samples do not.
   */
  async claim(applicationId: string, kind: "automatic" | "sample", day: string, at: Date): Promise<{ attemptId: string } | { refused: ClaimRefusal }> {
    return this.tenant.run(async (trx, candidateId) => {
      // SEC-014: automatic only. Samples keep their behaviour (O6): no criteria lock, no status re-check.
      if (kind === "automatic") await this.shareCriteria(trx)
      const app = await trx.selectFrom("application").selectAll().where("candidate_id", "=", candidateId).where("id", "=", applicationId).forUpdate().executeTakeFirst()
      if (!app) return { refused: "not_claimable" as const }
      const claimable = kind === "sample" ? app.sample_state === "approved" && app.submission_state === null : app.submission_state === "queued"
      // AC 10.3: an Application whose detailed records were deleted is a minimal record; it is never submitted.
      if (!claimable || app.state !== "documents_ready" || app.details_deleted_at !== null) return { refused: "not_claimable" as const }
      if (kind === "automatic" && (await this.dropUnlessRanked(trx, applicationId, at))) return { refused: "posting_closed" as const }
      const control = await trx.selectFrom("control_state").select(["global_paused", "cost_paused"]).forShare().executeTakeFirstOrThrow()
      if (control.global_paused || control.cost_paused) return { refused: "paused" as const }
      if (kind === "automatic") {
        const activation = await trx.selectFrom("activation_state").selectAll().where("candidate_id", "=", candidateId).forShare().executeTakeFirstOrThrow()
        if (activation.gate_passed_at === null) return { refused: "gate_not_passed" as const }
        if (!activation.automatic_enabled) return { refused: "automatic_disabled" as const }
      }
      if (await this.isExistingApplication(trx, app.application_url, app.requisition_id)) return { refused: "duplicate" as const }
      // SEC-503: claims at one company run one at a time, so two can't both see "no other active Application".
      if (app.company !== null && app.company.trim() !== "") await sql`select pg_advisory_xact_lock(${COMPANY_LOCK_NAMESPACE}, ${companyLockKey(app.company)})`.execute(trx)
      // CR5-04: the Candidate approved this Application's same-company hold; every other rule still applies.
      if (app.same_company_approved_at === null && (await this.hasOtherActiveAtCompany(trx, app.id, app.company))) return { refused: "same_company" as const }
      if (kind === "automatic") {
        await trx.insertInto("submission_day").values({ candidate_id: candidateId, day }).onConflict((oc) => oc.columns(["candidate_id", "day"]).doNothing()).execute()
        await sql`select day from submission_day where candidate_id = ${candidateId}::uuid and day = ${day}::date for update`.execute(trx)
        if ((await this.automaticCount(trx, day)) >= DAILY_CAP) return { refused: "cap_reached" as const }
      }
      const attemptId = randomUUID()
      await trx
        .updateTable("application")
        .set({
          submission_state: "submit_claimed",
          submission_kind: kind,
          attempt_id: attemptId,
          attempt_number: app.attempt_number + 1,
          submitted_local_day: day,
          queued_for_local_day: null,
          updated_at: at,
        })
        .where("candidate_id", "=", candidateId)
        .where("id", "=", applicationId)
        .execute()
      return { attemptId }
    })
  }

  /**
   * Automatic submissions counted against `day` (AC 6.1, 9.5): claimed or
   * submitting attempts (slot reserved) and Confirmed Submissions. Unresolved
   * Uncertain Submissions, blocked, manual and sample Applications don't count.
   */
  async automaticCount(db: Db, day: string): Promise<number> {
    const row = await db
      .selectFrom("application")
      .select((eb) => eb.fn.countAll<string>().as("count"))
      .where("candidate_id", "=", cid())
      .where("submission_kind", "=", "automatic")
      .where(sql<boolean>`submitted_local_day = ${day}::date`)
      .where("submission_state", "in", ["submit_claimed", "submitting", "confirmed"])
      .executeTakeFirstOrThrow()
    return Number(row.count)
  }

  countForDay(day: string): Promise<number> {
    return this.tenant.run((tx) => this.automaticCount(tx, day))
  }

  /** CR5-05: stored URLs are normalised on write (and by migration 0008), so the lookup normalises its side the same way. */
  async isExistingApplication(db: Db, applicationUrl: string, requisitionId: string): Promise<boolean> {
    const row = await db
      .selectFrom("existing_application")
      .select("id")
      .where("candidate_id", "=", cid())
      .where("application_url", "=", normaliseApplicationUrl(applicationUrl))
      .where((eb) => eb.or([eb("requisition_id", "=", requisitionId), eb("requisition_id", "is", null)]))
      .executeTakeFirst()
    return row !== undefined
  }

  async hasOtherActiveAtCompany(db: Db, applicationId: string, company: string | null): Promise<boolean> {
    if (company === null || company.trim() === "") return false
    const row = await db
      .selectFrom("application")
      .select("id")
      .where("candidate_id", "=", cid())
      .where("id", "!=", applicationId)
      .where(sql<boolean>`lower(company) = lower(${company})`)
      .where((eb) => eb.or([eb("submission_state", "in", [...ACTIVE_STATES]), eb("sample_state", "=", "approved").and("submission_state", "is", null)]))
      .executeTakeFirst()
    return row !== undefined
  }

  /**
   * Queued automatic Applications with what ranking needs (AC 6.2: carried-over
   * Applications are re-ranked with the day's new ones).
   */
  /** Queued Applications with their ranking inputs, and the Candidate's tier map (EPIC-0002 B1), read in one transaction. */
  queuedForRanking() {
    return this.tenant.run(async (tx, candidateId) => ({
      tiers: await tierMapIn(tx, candidateId),
      rows: await tx
        .selectFrom("application")
        .innerJoin("job_posting", "job_posting.id", "application.job_posting_id")
        .innerJoin("candidate_posting", (join) => join.onRef("candidate_posting.job_posting_id", "=", "job_posting.id").on("candidate_posting.candidate_id", "=", candidateId))
        .leftJoin("match_evidence", (join) => join.onRef("match_evidence.job_posting_id", "=", "job_posting.id").on("match_evidence.candidate_id", "=", candidateId))
        .select([
        "application.id",
        "job_posting.id as job_posting_id",
        "job_posting.role_family",
        "candidate_posting.discovered_at",
        "candidate_posting.origin",
        "match_evidence.covered_count",
        "match_evidence.total_count",
      ])
      // Not filtered on posting status: a queued posting that is no longer ranked is dropped by `submit`.
      .where("application.candidate_id", "=", candidateId)
      .where("application.submission_state", "=", "queued")
      .limit(500)
      .execute(),
    }))
  }

  async dropQueued(applicationId: string, at: Date, db?: Db, eligibilityChanged = false): Promise<void> {
    const drop = async (tx: Db, candidateId: string) => {
      await tx
        .updateTable("application")
        .set({ submission_state: "not_submitted", queued_for_local_day: null, updated_at: at })
        .where("candidate_id", "=", candidateId)
        .where("id", "=", applicationId)
        .where("submission_state", "=", "queued")
        .execute()
      await this.logEvent(applicationId, eligibilityChanged ? "queued_posting_preferences_changed" : await this.dropKind(tx, applicationId), null, at, tx)
    }
    await (db ? drop(db, cid()) : this.tenant.run(drop))
  }

  /**
   * SEC-014 (AC 5.8): the pre-submission status check, made atomic. Under the
   * Job criteria share lock, a queued automatic Application whose posting is
   * no longer ranked for the scope's Candidate is dropped exactly as the
   * unlocked check drops it. True when it was dropped. Runs after the browser
   * lease is held and before any page opens; `claim` repeats it for the time
   * the page is open.
   */
  async dropQueuedUnlessRanked(applicationId: string, at: Date): Promise<boolean> {
    return this.tenant.run(async (trx, candidateId) => {
      await this.shareCriteria(trx)
      const app = await trx.selectFrom("application").select("submission_state").where("candidate_id", "=", candidateId).where("id", "=", applicationId).forUpdate().executeTakeFirst()
      if (app?.submission_state !== "queued") return false
      return this.dropUnlessRanked(trx, applicationId, at)
    })
  }

  /**
   * Sets CLAIM_TIMEOUTS, then takes the scope's Candidate's Job Preferences
   * row and then Job criteria row FOR SHARE (EPIC-0002 B1): the lock order of architecture.r1 and r6 (criteria first, before any
   * posting or Application row), as the save, the evaluator and the create
   * (SEC-003) take it. A save that is re-deciding postings finishes first, so
   * the posting read after this shows the committed decision; a save that
   * starts later waits for this commit.
   */
  private async shareCriteria(trx: Db): Promise<void> {
    await applyTransactionTimeouts(trx, CLAIM_TIMEOUTS)
    // EPIC-0002 B1 lock order: the Job Preferences row FOR SHARE first, then job_criteria FOR SHARE.
    await sharePreferences(trx, cid())
    await trx.selectFrom("job_criteria").select("version").where("candidate_id", "=", cid()).forShare().executeTakeFirstOrThrow()
  }

  /**
   * Drops the queued Application, in `trx`, when its posting is not ranked for
   * the scope's Candidate (their `candidate_posting` row, item 6). Call under
   * the criteria share lock.
   */
  private async dropUnlessRanked(trx: Db, applicationId: string, at: Date): Promise<boolean> {
    const ranked = await this.rankedState(trx, applicationId, at)
    if (ranked === "ranked") return false
    await this.dropQueued(applicationId, at, trx, ranked === "preferences_changed")
    return true
  }

  /**
   * The Application's posting is ranked for the scope's Candidate, or skipped
   * or excluded when they chose "apply anyway" (`candidate_override_at`), and,
   * since EPIC-0006 (AC-3.9), visible for them at `at`: a queued Application
   * whose posting became hidden is dropped by this same check, override or
   * not. A missing `candidate_posting` row reads as not ranked (fail-closed).
   * Call under the criteria share lock (the visibility context reads that same row).
   *
   * EPIC-0002 B1 (r4 :426, R6-AC13, `:695`): a ranked posting without an
   * override is re-checked against the Candidate's current Eligibility
   * preferences (read under the share lock the caller holds). A rule the
   * stored result had not violated and the current version now violates means
   * `preferences_changed`. The re-check runs from stored facts only (posting
   * text, board fields, the stored arrangement, relocation country and
   * employment type, and the stored rule quotes): no model call. A rule that
   * becomes Unverified does not drop it. An apply-anyway Application is not
   * re-checked: the Candidate chose to apply despite the rules.
   */
  private async rankedState(trx: Db, applicationId: string, at: Date): Promise<"ranked" | "not_ranked" | "preferences_changed"> {
    const candidateId = cid()
    const ctx = await visibilityContext(trx, candidateId, at)
    const posting = await trx
      .selectFrom("application")
      .innerJoin("candidate_posting", (join) => join.onRef("candidate_posting.job_posting_id", "=", "application.job_posting_id").on("candidate_posting.candidate_id", "=", candidateId))
      .innerJoin("job_posting as p", "p.id", "application.job_posting_id")
      .leftJoin("eligibility_result as e", (join) => join.onRef("e.job_posting_id", "=", "application.job_posting_id").on("e.candidate_id", "=", candidateId))
      .select(["candidate_posting.status", "application.candidate_override_at", "p.title", "p.title_folded", "p.prefilter_skip", "p.role_family", "p.seniority_marker", "p.posted_at", "p.posting_text", "p.structured", "e.arrangement", "e.relocation_country", "e.employment_type", "e.rules"])
      .where("application.candidate_id", "=", candidateId)
      .where("application.id", "=", applicationId)
      .executeTakeFirst()
    if (!posting) return "not_ranked"
    if (!isSubmittableStatus(posting.status, posting.candidate_override_at) || hiddenReason(visibilityFactsOf(posting), ctx) !== null) return "not_ranked"
    // Apply anyway: the Candidate chose this posting despite the rules, so the B1 re-check does not drop it.
    if (posting.candidate_override_at !== null) return "ranked"
    if (posting.rules === null || posting.arrangement === null) return "ranked"
    const preferences = await readPreferences(trx, candidateId)
    if (preferences === null) return "ranked"
    const newlyViolated = recheckEligibility(
      { title: posting.title, postingText: posting.posting_text, structured: posting.structured, arrangement: posting.arrangement, relocationCountry: posting.relocation_country, employmentType: posting.employment_type, rules: posting.rules },
      eligibilityPreferencesOf(preferences.values),
      at
    )
    return newlyViolated.length > 0 ? "preferences_changed" : "ranked"
  }

  /**
   * EPIC-0006 (AC-3.9): the posting is hidden for `candidateId` at `at`, with
   * the visibility context read from their criteria row FOR SHARE in `trx`. A
   * posting they do not hold reads as hidden (fail-closed).
   */
  async postingHiddenFor(trx: Db, candidateId: string, postingId: string, at: Date): Promise<boolean> {
    const ctx = await visibilityContext(trx, candidateId, at, "share")
    const posting = await trx
      .selectFrom("job_posting as p")
      .innerJoin("candidate_posting as cp", (join) => join.onRef("cp.job_posting_id", "=", "p.id").on("cp.candidate_id", "=", candidateId))
      .select(["p.title_folded", "p.prefilter_skip", "p.role_family", "p.seniority_marker", "p.posted_at"])
      .where("p.id", "=", postingId)
      .executeTakeFirst()
    return posting === undefined || hiddenReason(visibilityFactsOf(posting), ctx) !== null
  }

  /** Nothing was sent for an approved sample: it waits for the Candidate's review again (C-SAMPLE-13). */
  async returnSampleToReview(applicationId: string, at: Date): Promise<void> {
    await this.tenant.run((tx, candidateId) =>
      tx
        .updateTable("application")
        .set({ sample_state: "awaiting_review", updated_at: at })
        .where("candidate_id", "=", candidateId)
        .where("id", "=", applicationId)
        .where("sample_state", "=", "approved")
        .where("submission_state", "is", null)
        .execute()
    )
  }

  /**
   * Approved samples with no submission and no job waiting in `queue` (the
   * worker stopped before claiming). Run at worker start, before jobs are
   * taken, so no job of this worker is running. The scope's Candidate's rows only.
   */
  async returnLostSamplesToReview(queue: string, at: Date): Promise<number> {
    const result = await this.tenant.run((tx, candidateId) =>
      tx
        .updateTable("application")
        .set({ sample_state: "awaiting_review", updated_at: at })
        .where("candidate_id", "=", candidateId)
        .where("sample_state", "=", "approved")
        .where("submission_state", "is", null)
        .where(sql<boolean>`not exists (select 1 from pgboss.job j where j.name = ${queue} and j.singleton_key = application.id::text and j.state in ('created', 'retry'))`)
        .executeTakeFirst()
    )
    return Number(result.numUpdatedRows)
  }

  /**
   * The point of no return (journey 2 step 9): committed before the backend's
   * single submit click. "submitting" means click; anything else means don't.
   *
   * SEC-017 (AC 5.8, automatic only): in one `CandidateTx` under CLAIM_TIMEOUTS,
   * the Job criteria share lock first (architecture.r1 order, as `claim`), then
   * the Application row, then the Candidate's posting status. A save that
   * skipped the posting after the claim (during fill, the form agent, verify or
   * evidence capture) drops the attempt here, before the click: see
   * `dropClaimed`. A save that starts later waits for this commit, and by then
   * `submitting` is committed: past the point of no return. A lock wait past
   * 5 s throws 55P03 with nothing written; the caller releases the claim.
   *
   * Samples keep their behaviour (O6): no criteria lock, no status re-check.
   */
  async markSubmitting(applicationId: string, attemptId: string, kind: "automatic" | "sample", at: Date): Promise<"submitting" | "posting_closed" | "not_claimable"> {
    return this.tenant.run(async (trx, candidateId) => {
      if (kind === "sample") return (await this.setSubmitting(trx, candidateId, applicationId, attemptId, at)) ? ("submitting" as const) : ("not_claimable" as const)
      await this.shareCriteria(trx)
      const app = await trx
        .selectFrom("application")
        .select(["attempt_id", "submission_state"])
        .where("candidate_id", "=", candidateId)
        .where("id", "=", applicationId)
        .forUpdate()
        .executeTakeFirst()
      if (app?.attempt_id !== attemptId || app.submission_state !== "submit_claimed") return "not_claimable" as const
      const ranked = await this.rankedState(trx, applicationId, at)
      if (ranked === "ranked") return (await this.setSubmitting(trx, candidateId, applicationId, attemptId, at)) ? ("submitting" as const) : ("not_claimable" as const)
      await this.dropClaimed(trx, candidateId, applicationId, attemptId, at, ranked === "preferences_changed")
      return "posting_closed" as const
    })
  }

  private async setSubmitting(db: Db, candidateId: string, applicationId: string, attemptId: string, at: Date): Promise<boolean> {
    const result = await db
      .updateTable("application")
      .set({ submission_state: "submitting", submit_clicked_at: at, updated_at: at })
      .where("candidate_id", "=", candidateId)
      .where("id", "=", applicationId)
      .where("attempt_id", "=", attemptId)
      .where("submission_state", "=", "submit_claimed")
      .executeTakeFirst()
    return Number(result.numUpdatedRows) === 1
  }

  /**
   * SEC-017: drops a claimed automatic attempt whose posting is no longer
   * ranked, before the click, as `dropQueued` drops a queued one: Not
   * Submitted, logged as `queued_posting_dropped` (the daily summary's Dropped
   * list). The claim is undone as `releaseClaim` undoes it (attempt ID, day
   * and attempt number), so the cap slot is free: `automaticCount` counts
   * claimed rows by `submitted_local_day`, and `submission_day` holds no count,
   * only the lock row. Pre-click evidence events stay as the audit record.
   */
  private async dropClaimed(trx: Db, candidateId: string, applicationId: string, attemptId: string, at: Date, eligibilityChanged = false): Promise<void> {
    await trx
      .updateTable("application")
      .set({ submission_state: "not_submitted", attempt_id: null, submitted_local_day: null, queued_for_local_day: null, attempt_number: sql`attempt_number - 1`, updated_at: at })
      .where("candidate_id", "=", candidateId)
      .where("id", "=", applicationId)
      .where("attempt_id", "=", attemptId)
      .where("submission_state", "=", "submit_claimed")
      .execute()
    await this.logEvent(applicationId, eligibilityChanged ? "queued_posting_preferences_changed" : await this.dropKind(trx, applicationId), null, at, trx)
  }

  /**
   * EPIC-0002 B1 (architecture.r6 "Drop event", R6-AC13): why the posting is
   * no longer ranked. The Candidate's own rules (a preferences or criteria
   * skip, or an Eligibility exclusion) log `queued_posting_preferences_changed`;
   * anything else (closed, hidden, missing) keeps `queued_posting_dropped`.
   */
  private async dropKind(trx: Db, applicationId: string): Promise<"queued_posting_preferences_changed" | "queued_posting_dropped"> {
    const candidateId = cid()
    const row = await trx
      .selectFrom("application")
      .innerJoin("candidate_posting", (join) => join.onRef("candidate_posting.job_posting_id", "=", "application.job_posting_id").on("candidate_posting.candidate_id", "=", candidateId))
      .select(["candidate_posting.status", "candidate_posting.skip_reason"])
      .where("application.candidate_id", "=", candidateId)
      .where("application.id", "=", applicationId)
      .executeTakeFirst()
    return row !== undefined && isRulesDrop(row.status, row.skip_reason) ? "queued_posting_preferences_changed" : "queued_posting_dropped"
  }

  /** Releases a claim before the click (pause): nothing was submitted, so the Application returns to where it was. */
  async releaseClaim(applicationId: string, attemptId: string, kind: "automatic" | "sample", at: Date): Promise<void> {
    await this.tenant.run((tx, candidateId) =>
      tx
        .updateTable("application")
        .set({ submission_state: kind === "automatic" ? "queued" : null, attempt_id: null, submitted_local_day: null, attempt_number: sql`attempt_number - 1`, updated_at: at })
        .where("candidate_id", "=", candidateId)
        .where("id", "=", applicationId)
        .where("attempt_id", "=", attemptId)
        .where("submission_state", "=", "submit_claimed")
        .execute()
    )
  }

  async block(
    applicationId: string,
    attemptId: string | null,
    block: Readonly<{ reason: BlockedReason; subReason?: BlockedSubReason | null; detail: string | null; question?: string | null }>,
    at: Date
  ): Promise<void> {
    await this.tenant.run(async (trx, candidateId) => {
      let query = trx
        .updateTable("application")
        .set({
          submission_state: "blocked",
          blocked_reason: block.reason,
          blocked_sub_reason: block.subReason ?? null,
          blocked_detail: block.detail,
          // FE5-B5: the Missing Approved Answer question as the form asked it.
          blocked_question: block.reason === "missing_approved_answer" ? (block.question ?? null) : null,
          blocked_at: at,
          submitted_local_day: null,
          updated_at: at,
        })
        .where("candidate_id", "=", candidateId)
        .where("id", "=", applicationId)
        // SEC-701: a pre-claim block that lands after the details were deleted writes no employer text back.
        .where("details_deleted_at", "is", null)
        .where((eb) => eb.or([eb("submission_state", "is", null), eb("submission_state", "not in", ["submitting", "confirmed", "uncertain", "manual", "declined"])]))
      if (attemptId !== null) query = query.where("attempt_id", "=", attemptId)
      const result = await query.executeTakeFirst()
      if (Number(result.numUpdatedRows) === 1) await this.outbox(trx, applicationId, "blocked", at)
    })
  }

  /** Journey 2 step 10: Confirmed or Uncertain, with the outbox row in the same transaction. Never retried. */
  async finish(
    applicationId: string,
    attemptId: string,
    result: Readonly<{ evidence: { kind: EvidenceKind; text: string } | null; captchaAfterSubmit: boolean; coverLetterUploaded: boolean | null }>,
    at: Date
  ): Promise<void> {
    await this.tenant.run(async (trx, candidateId) => {
      const app = await trx.selectFrom("application").select(["submission_kind"]).where("candidate_id", "=", candidateId).where("id", "=", applicationId).forUpdate().executeTakeFirstOrThrow()
      const updated = await trx
        .updateTable("application")
        .set({
          submission_state: result.evidence ? "confirmed" : "uncertain",
          confirmed_at: result.evidence ? at : null,
          evidence_kind: result.evidence?.kind ?? null,
          evidence_text: result.evidence?.text ?? null,
          captcha_after_submit: result.captchaAfterSubmit,
          cover_letter_status: result.coverLetterUploaded === null ? undefined : result.coverLetterUploaded ? "uploaded" : "no_field",
          sample_counts: app.submission_kind === "sample" ? true : undefined,
          updated_at: at,
        })
        .where("candidate_id", "=", candidateId)
        .where("id", "=", applicationId)
        .where("attempt_id", "=", attemptId)
        .where("submission_state", "=", "submitting")
        .executeTakeFirst()
      if (Number(updated.numUpdatedRows) !== 1) return
      await this.outbox(trx, applicationId, result.evidence ? "confirmed" : "uncertain", at)
      if (app.submission_kind === "sample") await this.passGateIfReady(trx, at)
    })
  }

  /** AC 2.4: the gate passes once, when the Career Profile is approved, existing applications are complete and five samples count. */
  async passGateIfReady(db: Db, at: Date): Promise<void> {
    const candidateId = cid()
    const activation = await db.selectFrom("activation_state").selectAll().where("candidate_id", "=", candidateId).forUpdate().executeTakeFirstOrThrow()
    if (activation.gate_passed_at !== null || activation.existing_applications_completed_at === null) return
    const profile = await db.selectFrom("career_profile_version").select("version").where("candidate_id", "=", candidateId).where("status", "=", "approved").executeTakeFirst()
    if (!profile) return
    if ((await this.countingSamples(db)) < 5) return
    await db.updateTable("activation_state").set({ gate_passed_at: at }).where("candidate_id", "=", candidateId).execute()
  }

  async countingSamples(db?: Db): Promise<number> {
    const read = async (tx: Db, candidateId: string) => {
      const row = await tx.selectFrom("application").select((eb) => eb.fn.countAll<string>().as("count")).where("candidate_id", "=", candidateId).where("sample_counts", "=", true).executeTakeFirstOrThrow()
      return Number(row.count)
    }
    return db ? read(db, cid()) : this.tenant.run(read)
  }

  /** ADR 0005: after a crash, the scope's Candidate's claims or clicks in flight become Uncertain and are never re-queued. */
  async recoverInterrupted(at: Date): Promise<number> {
    return this.tenant.run(async (trx, candidateId) => {
      const rows = await trx
        .updateTable("application")
        .set({ submission_state: "uncertain", updated_at: at })
        .where("candidate_id", "=", candidateId)
        .where("submission_state", "in", ["submit_claimed", "submitting"])
        .returning(["id", "submission_kind"])
        .execute()
      let sampleRecovered = false
      for (const row of rows) {
        await this.outbox(trx, row.id, "uncertain", at)
        if (row.submission_kind !== "sample") continue
        await trx.updateTable("application").set({ sample_counts: true }).where("candidate_id", "=", candidateId).where("id", "=", row.id).execute()
        sampleRecovered = true
      }
      // CR5-06: a recovered sample counts, so the gate is re-evaluated as `finish` does.
      if (sampleRecovered) await this.passGateIfReady(trx, at)
      return rows.length
    })
  }

  async outbox(db: Db, applicationId: string, kind: "confirmed" | "blocked" | "uncertain", at: Date): Promise<void> {
    // SEC-701: no notification row for an Application whose details were deleted.
    if (!(await this.isLive(db, applicationId))) return
    // Slice 6: one success email per Application (unique index), so a second confirmation adds no row.
    await db
      .insertInto("notification_outbox")
      .values({ id: randomUUID(), candidate_id: cid(), application_id: applicationId, kind, created_at: at, sent_at: null, status: kind === "uncertain" ? "skipped" : "pending" })
      .onConflict((oc) => oc.column("application_id").where("kind", "=", "confirmed").doNothing())
      .execute()
  }
}

/** First key of the two-key advisory lock that serialises one company's claims (SEC-503). */
export const COMPANY_LOCK_NAMESPACE = 72_006

/** Second key: a stable 32-bit hash of the trimmed, lower-cased company name (the same comparison the check uses). */
export function companyLockKey(company: string): number {
  let hash = 0
  for (const char of company.trim().toLowerCase()) hash = (Math.imul(hash, 31) + char.codePointAt(0)!) | 0
  return hash
}

/** Skip reasons that come from the Candidate's own rules (EPIC-0002 B1 "Drop event"). */
const RULE_SKIP_REASONS: ReadonlySet<string> = new Set(["excluded_role_family", "keyword_mismatch", "weak_core_match", "technology_mismatch"])

/** A posting no longer ranked because of the Candidate's rules: a rule skip, or an Eligibility exclusion. */
export function isRulesDrop(status: string, skipReason: string | null): boolean {
  return status === "excluded" || (status === "skipped" && skipReason !== null && RULE_SKIP_REASONS.has(skipReason))
}
