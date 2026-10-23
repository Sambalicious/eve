import { randomUUID } from "node:crypto"

import { Injectable } from "@nestjs/common"
import { sql } from "kysely"

import type { AccessRequestStatus, CostPausePayload, NotificationError, NotificationKind } from "../db/schema.js"
import { type CandidateTx, TenantDatabase } from "../db/tenant-database.js"
import { nextWatDay } from "../submission/wat-day.js"

export type ClaimedNotification = Readonly<{
  id: string
  kind: Exclude<NotificationKind, "uncertain">
  applicationId: string | null
  watDay: string | null
  attempts: number
  /** Set for `cost_pause` (E4 facts captured when the pause started). */
  payload: CostPausePayload | null
  /** Set for `access_request`: the window's first request id (EPIC-0003). */
  accessRequestWindowId: string | null
  /** EPIC-0005 D-E5-3: this attempt's claim time bounds the daily summary's "new" Stack posts. */
  claimedAt: Date
}>

/** Every kind the sender emails. `uncertain` rows feed the daily summary and are never sent alone. */
const SENDABLE_KINDS = ["confirmed", "blocked", "daily_summary", "cost_pause", "access_request", "access_request_cap"] as const satisfies readonly NotificationKind[]
/** Paid-work emails that wait while a cost or global pause is on (EPIC-0003 AC 11.25). `access_request_cap` is band-1-like and always sends. */
const PAUSE_HELD_KINDS = ["access_request"] as const satisfies readonly NotificationKind[]

const LIST_LIMIT = 200

/** UTC bounds of a WAT day (Africa/Lagos is UTC+1 all year). */
function watDayBounds(day: string): readonly [Date, Date] {
  return [new Date(`${day}T00:00:00+01:00`), new Date(`${nextWatDay(day)}T00:00:00+01:00`)]
}

/**
 * The sender's reads and writes. It writes only `notification_outbox`; it
 * reads Applications and postings to fill emails and never updates them
 * (AC 6.15, 7.7: a failed send never resubmits or changes an Application).
 *
 * EPIC-0002 A1: the scope's Candidate's rows only; every statement runs in its
 * `CandidateTx` and names its `candidate_id`. The worker runs the sender in the
 * Operator's scope (Operator rows only until slice F). `control_state` and
 * `job_posting` (titles) are shared tables read in the same transaction; the
 * skipped list reads the Candidate's `candidate_posting` rows.
 */
@Injectable()
export class NotificationRepository {
  constructor(private readonly tenant: TenantDatabase) {}

  /** Claims due rows (skip-locked, so two senders never take the same row) and counts the attempt. */
  async claimDue(now: Date, limit: number): Promise<ClaimedNotification[]> {
    return this.tenant.run(async (trx, candidateId) => {
      const control = await trx.selectFrom("control_state").select(["global_paused", "cost_paused"]).executeTakeFirst()
      const paused = control !== undefined && (control.global_paused || control.cost_paused)
      const kinds = paused ? SENDABLE_KINDS.filter((kind) => !(PAUSE_HELD_KINDS as readonly string[]).includes(kind)) : SENDABLE_KINDS
      const due = await trx
        .selectFrom("notification_outbox")
        .select("id")
        .where("candidate_id", "=", candidateId)
        .where("status", "=", "pending")
        .where("kind", "in", kinds)
        .where((eb) => eb.or([eb("next_attempt_at", "is", null), eb("next_attempt_at", "<=", now)]))
        .orderBy("created_at")
        .limit(limit)
        .forUpdate()
        .skipLocked()
        .execute()
      if (due.length === 0) return []
      const rows = await trx
        .updateTable("notification_outbox")
        .set((eb) => ({ status: "sending", claimed_at: now, attempts: eb("attempts", "+", 1) }))
        .where("candidate_id", "=", candidateId)
        .where("id", "in", due.map((row) => row.id))
        .returning(["id", "kind", "application_id", sql<string | null>`local_day::text`.as("local_day"), "attempts", "payload", "access_request_window_id", "claimed_at"])
        .execute()
      return rows
        .map((row) => ({
          id: row.id,
          kind: row.kind as ClaimedNotification["kind"],
          applicationId: row.application_id,
          watDay: row.local_day,
          attempts: row.attempts,
          payload: row.payload,
          accessRequestWindowId: row.access_request_window_id,
          claimedAt: row.claimed_at ?? now,
        }))
        .sort((a, b) => due.findIndex((d) => d.id === a.id) - due.findIndex((d) => d.id === b.id))
    })
  }

  /** E4 `{Global pause line}` is read at send time. */
  async globalPaused(): Promise<boolean> {
    const control = await this.tenant.run((tx) => tx.selectFrom("control_state").select("global_paused").executeTakeFirstOrThrow())
    return control.global_paused
  }

  async markSent(id: string, at: Date): Promise<void> {
    await this.tenant.run(async (tx, candidateId) => {
      const row = await tx
        .updateTable("notification_outbox")
        .set({ status: "sent", sent_at: at, next_attempt_at: null })
        .where("candidate_id", "=", candidateId)
        .where("id", "=", id)
        .where("status", "=", "sending")
        .returning("access_request_window_id")
        .executeTakeFirst()
      await mirrorWindowStatus(tx, row?.access_request_window_id ?? null, "sent")
    })
  }

  /** `retryAt: null` is the last attempt: the row is `failed` and feeds `C-NOTIFY-1`. */
  async markAttemptFailed(id: string, code: NotificationError, at: Date, retryAt: Date | null): Promise<void> {
    await this.tenant.run(async (tx, candidateId) => {
      const row = await tx
        .updateTable("notification_outbox")
        .set(retryAt ? { status: "pending", last_error: code, next_attempt_at: retryAt } : { status: "failed", last_error: code, last_failed_at: at, next_attempt_at: null })
        .where("candidate_id", "=", candidateId)
        .where("id", "=", id)
        .where("status", "=", "sending")
        .returning("access_request_window_id")
        .executeTakeFirst()
      if (!retryAt) await mirrorWindowStatus(tx, row?.access_request_window_id ?? null, "failed")
    })
  }

  /** Worker start: the scope's Candidate's rows left `sending` may or may not have gone out, so they are failed, never resent. */
  async failInterrupted(at: Date): Promise<number> {
    return this.tenant.run(async (tx, candidateId) => {
      const rows = await tx
        .updateTable("notification_outbox")
        .set({ status: "failed", last_error: "interrupted", last_failed_at: at, next_attempt_at: null })
        .where("candidate_id", "=", candidateId)
        .where("status", "=", "sending")
        .returning("access_request_window_id")
        .execute()
      for (const row of rows) await mirrorWindowStatus(tx, row.access_request_window_id, "failed")
      return rows.length
    })
  }

  /**
   * EPIC-0003: the visitor email and every request in an access-request window,
   * oldest first. Null when retention already deleted them (the row then closes
   * as sent with nothing mailed).
   */
  async accessRequestWindow(windowId: string): Promise<{ email: string; requests: { note: string; createdAt: Date }[] } | null> {
    const rows = await this.tenant.run((tx) =>
      tx.selectFrom("access_request").select(["email", "note", "created_at"]).where("window_id", "=", windowId).orderBy("created_at").orderBy("id").execute()
    )
    const [first] = rows
    if (!first) return null
    return { email: first.email, requests: rows.map((row) => ({ note: row.note, createdAt: row.created_at })) }
  }

  /** EPIC-0003: accepted access requests on a UTC day, for the cap alert. */
  async acceptedAccessRequestsOn(day: string): Promise<number> {
    const start = new Date(`${day}T00:00:00.000Z`)
    const end = new Date(start.getTime() + 24 * 3_600_000)
    const row = await this.tenant.run((tx) =>
      tx.selectFrom("access_request").select((eb) => eb.fn.countAll<string>().as("count")).where("created_at", ">=", start).where("created_at", "<", end).executeTakeFirstOrThrow()
    )
    return Number(row.count)
  }

  /** AC 7.3: one summary row per Candidate and WAT day; a second run for the same day changes nothing. */
  async enqueueDailySummary(day: string, at: Date): Promise<boolean> {
    const result = await this.tenant.run((tx, candidateId) =>
      tx
      .insertInto("notification_outbox")
      .values({ id: randomUUID(), candidate_id: candidateId, application_id: null, kind: "daily_summary", local_day: day, created_at: at, sent_at: null })
      .onConflict((oc) => oc.columns(["candidate_id", "local_day"]).where("kind", "=", "daily_summary").doNothing())
      .returning("id")
      .executeTakeFirst()
    )
    return result !== undefined
  }

  /** `C-NOTIFY-1`: the latest final failure, unless a later email was sent. */
  /** The latest final failure among `kinds`, unless a later email (of any kind) sent. */
  async latestFailure(kinds: readonly NotificationKind[]) {
    return this.tenant.run(async (tx, candidateId) => {
      const failed = await tx
        .selectFrom("notification_outbox")
        .select(["kind", "application_id", sql<string | null>`local_day::text`.as("local_day"), "last_failed_at"])
        .where("candidate_id", "=", candidateId)
        .where("kind", "in", kinds)
        .where("status", "=", "failed")
        .where("last_failed_at", "is not", null)
        .orderBy("last_failed_at", "desc")
        .limit(1)
        .executeTakeFirst()
      if (!failed?.last_failed_at) return null
      const laterSend = await tx
        .selectFrom("notification_outbox")
        .select("id")
        .where("candidate_id", "=", candidateId)
        .where("status", "=", "sent")
        .where("sent_at", ">", failed.last_failed_at)
        .limit(1)
        .executeTakeFirst()
      return laterSend ? null : { ...failed, last_failed_at: failed.last_failed_at }
    })
  }

  /** Rows still waiting or going out (C-NOTIFY-1 pending count), leaving out `excluding` kinds. */
  async pendingCount(excluding: readonly NotificationKind[] = []): Promise<number> {
    const row = await this.tenant.run((tx, candidateId) => {
      const query = tx.selectFrom("notification_outbox").select((eb) => eb.fn.countAll<string>().as("count")).where("candidate_id", "=", candidateId).where("status", "in", ["pending", "sending"])
      return (excluding.length > 0 ? query.where("kind", "not in", excluding) : query).executeTakeFirstOrThrow()
    })
    return Number(row.count)
  }

  /**
   * EPIC-0003 (7.11): access-request email counts for the Home alert. Counts only,
   * never content. The scope's Candidate's outbox only.
   */
  async accessRequestCounts(): Promise<{ waiting: number; failed: number }> {
    const row = await this.tenant.run((tx, candidateId) =>
      tx
        .selectFrom("notification_outbox")
        .select((eb) => [
          eb.fn.countAll<string>().filterWhere((w) => w.and([w("kind", "=", "access_request"), w("status", "in", ["pending", "sending"])])).as("waiting"),
          eb.fn.countAll<string>().filterWhere("status", "=", "failed").as("failed"),
        ])
        .where("candidate_id", "=", candidateId)
        .where("kind", "in", ["access_request", "access_request_cap"])
        .executeTakeFirstOrThrow()
    )
    return { waiting: Number(row.waiting), failed: Number(row.failed) }
  }

  /** The shared sender singleton: is Gmail configured on the worker? */
  async senderConfigured(): Promise<boolean> {
    const row = await this.tenant.run((tx) => tx.selectFrom("notification_sender_state").select("configured").executeTakeFirst())
    return row?.configured ?? false
  }

  /** Worker start writes the shared sender singleton; no Candidate data, so a shared transaction. */
  async recordSenderState(configured: boolean, at: Date): Promise<void> {
    await this.tenant.forShared((tx) =>
      tx
        .insertInto("notification_sender_state")
        .values({ singleton: true, configured, updated_at: at })
        .onConflict((oc) => oc.column("singleton").doUpdateSet({ configured, updated_at: at }))
        .execute()
    )
  }

  /** E1 and E2 facts. Approved Answer values, document content and salary figures are never selected. */
  emailFacts(applicationId: string) {
    return this.tenant.run((tx, candidateId) =>
      tx
        .selectFrom("application")
        .innerJoin("job_posting", "job_posting.id", "application.job_posting_id")
        .leftJoin("eligibility_result", (join) => join.onRef("eligibility_result.job_posting_id", "=", "job_posting.id").on("eligibility_result.candidate_id", "=", candidateId))
        .select([
          "application.id",
          "application.role_title",
          "job_posting.title",
          "application.company",
          "application.requisition_id",
          "application.submission_kind",
          sql<string | null>`application.submitted_local_day::text`.as("submitted_local_day"),
          "application.submit_clicked_at",
          "application.confirmed_at",
          "application.evidence_kind",
          "application.evidence_text",
          "application.cover_letter_status",
          "application.blocked_reason",
          "application.blocked_sub_reason",
          "application.blocked_detail",
          "eligibility_result.employment_type",
          "eligibility_result.rules",
        ])
        .where("application.candidate_id", "=", candidateId)
        .where("application.id", "=", applicationId)
        .executeTakeFirst()
    )
  }

  /**
   * F-QA6-01: the "{n} of 5" both E1 and E3 show. Only Confirmed automatic
   * Submissions for the WAT day; in-flight and unresolved Uncertain ones don't
   * count (prd.r4 AC 6.1), so the number never changes after the email is read.
   */
  async automaticCount(day: string): Promise<number> {
    return this.tenant.run((tx, candidateId) => automaticCount(tx, candidateId, day))
  }

  /** E3 inputs for one WAT day, each list bounded; one transaction, statements in turn. */
  dailySummaryFacts(day: string) {
    return this.tenant.run((tx, candidateId) => dailySummaryFacts(tx, candidateId, day))
  }
}

async function automaticCount(tx: CandidateTx, candidateId: string, day: string): Promise<number> {
  const row = await tx
    .selectFrom("application")
    .select((eb) => eb.fn.countAll<string>().as("count"))
    .where("candidate_id", "=", candidateId)
    .where("submission_kind", "=", "automatic")
    .where(sql<boolean>`submitted_local_day = ${day}::date`)
    .where("submission_state", "=", "confirmed")
    .executeTakeFirstOrThrow()
  return Number(row.count)
}

/** Skipped postings are the Candidate's own `candidate_posting` rows, with title and company from the shared posting (item 6). */
async function dailySummaryFacts(tx: CandidateTx, candidateId: string, day: string) {
  const [start, end] = watDayBounds(day)
  const role = sql<string | null>`coalesce(application.role_title, job_posting.title)`
  const submitted = await tx
    .selectFrom("application")
    .innerJoin("job_posting", "job_posting.id", "application.job_posting_id")
    .select([role.as("role"), "application.company", "application.requisition_id"])
    .where("application.candidate_id", "=", candidateId)
    .where("application.submission_state", "=", "confirmed")
    .where(sql<boolean>`application.submitted_local_day = ${day}::date`)
    .orderBy("application.submit_clicked_at")
    .limit(LIST_LIMIT)
    .execute()
  const uncertain = await tx
    .selectFrom("application")
    .innerJoin("job_posting", "job_posting.id", "application.job_posting_id")
    .select([role.as("role"), "application.company", "application.submit_clicked_at", "application.updated_at", "application.captcha_after_submit"])
    .where("application.candidate_id", "=", candidateId)
    .where("application.submission_state", "=", "uncertain")
    .where(sql<boolean>`application.submitted_local_day = ${day}::date`)
    .orderBy("application.submit_clicked_at")
    .limit(LIST_LIMIT)
    .execute()
  const failures = await tx
    .selectFrom("application")
    .innerJoin("job_posting", "job_posting.id", "application.job_posting_id")
    .select([role.as("role"), "application.company", "application.state"])
    .where("application.candidate_id", "=", candidateId)
    .where("application.state", "in", ["documents_blocked", "documents_failed"])
    .where("application.updated_at", ">=", start)
    .where("application.updated_at", "<", end)
    .orderBy("application.updated_at")
    .limit(LIST_LIMIT)
    .execute()
  const decidedAt = sql`coalesce(cp.evaluated_at, cp.discovered_at)`
  const skipped = await tx
    .selectFrom("candidate_posting as cp")
    .innerJoin("job_posting as p", "p.id", "cp.job_posting_id")
    .select(["p.title", "p.company", "cp.skip_reason", "cp.skip_detail"])
    .where("cp.candidate_id", "=", candidateId)
    .where("cp.status", "in", ["skipped", "excluded"])
    .where(sql<boolean>`${decidedAt} >= ${start} and ${decidedAt} < ${end}`)
    .orderBy(decidedAt)
    .limit(LIST_LIMIT)
    .execute()
  const dropped = await tx
    .selectFrom("submission_event")
    .innerJoin("application", "application.id", "submission_event.application_id")
    .innerJoin("job_posting", "job_posting.id", "application.job_posting_id")
    .select([role.as("role"), "application.company"])
    .where("submission_event.candidate_id", "=", candidateId)
    .where("application.candidate_id", "=", candidateId)
    .where("submission_event.kind", "=", "queued_posting_dropped")
    .where("submission_event.created_at", ">=", start)
    .where("submission_event.created_at", "<", end)
    .orderBy("submission_event.created_at")
    .limit(LIST_LIMIT)
    .execute()
  const counts = await tx
    .selectFrom("application")
    .select((eb) => [
        eb.fn.countAll<string>().filterWhere("submission_state", "=", "blocked").as("blocked"),
        eb.fn.countAll<string>().filterWhere("submission_state", "=", "uncertain").as("uncertain"),
      ])
    .where("candidate_id", "=", candidateId)
    .executeTakeFirstOrThrow()
  const control = await tx.selectFrom("control_state").select(["global_paused", "cost_paused", "cost_pause_cleared_at"]).executeTakeFirstOrThrow()
  const automaticToday = await automaticCount(tx, candidateId, day)
  const clearedAt = control.cost_pause_cleared_at
  const costResumedToday = !control.cost_paused && clearedAt !== null && clearedAt >= start && clearedAt < end
  return { submitted, uncertain, failures, skipped, dropped, counts: { blocked: Number(counts.blocked), uncertain: Number(counts.uncertain) }, control, costResumedToday, automaticToday }
}

/** Every request in a window takes its email's final status (AC 11.20 "delivery status"). */
async function mirrorWindowStatus(tx: CandidateTx, windowId: string | null, status: AccessRequestStatus): Promise<void> {
  if (windowId === null) return
  await tx.updateTable("access_request").set({ status }).where("window_id", "=", windowId).execute()
}
