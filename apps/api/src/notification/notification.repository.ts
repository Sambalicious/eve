import { randomUUID } from "node:crypto"

import { Inject, Injectable } from "@nestjs/common"
import { type Kysely, type Transaction, sql } from "kysely"

import { DATABASE } from "../db/database.module.js"
import type { AccessRequestStatus, CostPausePayload, Database, NotificationError, NotificationKind } from "../db/schema.js"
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
 */
@Injectable()
export class NotificationRepository {
  constructor(@Inject(DATABASE) private readonly db: Kysely<Database>) {}

  /** Claims due rows (skip-locked, so two senders never take the same row) and counts the attempt. */
  async claimDue(now: Date, limit: number): Promise<ClaimedNotification[]> {
    return this.db.transaction().execute(async (trx) => {
      const control = await trx.selectFrom("control_state").select(["global_paused", "cost_paused"]).executeTakeFirst()
      const paused = control !== undefined && (control.global_paused || control.cost_paused)
      const kinds = paused ? SENDABLE_KINDS.filter((kind) => !(PAUSE_HELD_KINDS as readonly string[]).includes(kind)) : SENDABLE_KINDS
      const due = await trx
        .selectFrom("notification_outbox")
        .select("id")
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
        .where("id", "in", due.map((row) => row.id))
        .returning(["id", "kind", "application_id", sql<string | null>`wat_day::text`.as("wat_day"), "attempts", "payload", "access_request_window_id", "claimed_at"])
        .execute()
      return rows
        .map((row) => ({
          id: row.id,
          kind: row.kind as ClaimedNotification["kind"],
          applicationId: row.application_id,
          watDay: row.wat_day,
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
    const control = await this.db.selectFrom("control_state").select("global_paused").executeTakeFirstOrThrow()
    return control.global_paused
  }

  async markSent(id: string, at: Date): Promise<void> {
    await this.db.transaction().execute(async (trx) => {
      const row = await trx
        .updateTable("notification_outbox")
        .set({ status: "sent", sent_at: at, next_attempt_at: null })
        .where("id", "=", id)
        .where("status", "=", "sending")
        .returning("access_request_window_id")
        .executeTakeFirst()
      await mirrorWindowStatus(trx, row?.access_request_window_id ?? null, "sent")
    })
  }

  /** `retryAt: null` is the last attempt: the row is `failed` and feeds `C-NOTIFY-1`. */
  async markAttemptFailed(id: string, code: NotificationError, at: Date, retryAt: Date | null): Promise<void> {
    await this.db.transaction().execute(async (trx) => {
      const row = await trx
        .updateTable("notification_outbox")
        .set(retryAt ? { status: "pending", last_error: code, next_attempt_at: retryAt } : { status: "failed", last_error: code, last_failed_at: at, next_attempt_at: null })
        .where("id", "=", id)
        .where("status", "=", "sending")
        .returning("access_request_window_id")
        .executeTakeFirst()
      if (!retryAt) await mirrorWindowStatus(trx, row?.access_request_window_id ?? null, "failed")
    })
  }

  /** Worker start: a row left `sending` may or may not have gone out, so it is failed, never resent. */
  async failInterrupted(at: Date): Promise<number> {
    return this.db.transaction().execute(async (trx) => {
      const rows = await trx
        .updateTable("notification_outbox")
        .set({ status: "failed", last_error: "interrupted", last_failed_at: at, next_attempt_at: null })
        .where("status", "=", "sending")
        .returning("access_request_window_id")
        .execute()
      for (const row of rows) await mirrorWindowStatus(trx, row.access_request_window_id, "failed")
      return rows.length
    })
  }

  /**
   * EPIC-0003: the visitor email and every request in an access-request window,
   * oldest first. Null when retention already deleted them (the row then closes
   * as sent with nothing mailed).
   */
  async accessRequestWindow(windowId: string): Promise<{ email: string; requests: { note: string; createdAt: Date }[] } | null> {
    const rows = await this.db
      .selectFrom("access_request")
      .select(["email", "note", "created_at"])
      .where("window_id", "=", windowId)
      .orderBy("created_at")
      .orderBy("id")
      .execute()
    const [first] = rows
    if (!first) return null
    return { email: first.email, requests: rows.map((row) => ({ note: row.note, createdAt: row.created_at })) }
  }

  /** EPIC-0003: accepted access requests on a UTC day, for the cap alert. */
  async acceptedAccessRequestsOn(day: string): Promise<number> {
    const start = new Date(`${day}T00:00:00.000Z`)
    const end = new Date(start.getTime() + 24 * 3_600_000)
    const row = await this.db
      .selectFrom("access_request")
      .select((eb) => eb.fn.countAll<string>().as("count"))
      .where("created_at", ">=", start)
      .where("created_at", "<", end)
      .executeTakeFirstOrThrow()
    return Number(row.count)
  }

  /** AC 7.3: one summary row per WAT day; a second run for the same day changes nothing. */
  async enqueueDailySummary(day: string, at: Date): Promise<boolean> {
    const result = await this.db
      .insertInto("notification_outbox")
      .values({ id: randomUUID(), application_id: null, kind: "daily_summary", wat_day: day, created_at: at, sent_at: null })
      .onConflict((oc) => oc.column("wat_day").where("kind", "=", "daily_summary").doNothing())
      .returning("id")
      .executeTakeFirst()
    return result !== undefined
  }

  /** `C-NOTIFY-1`: the latest final failure, unless a later email was sent. */
  /** The latest final failure among `kinds`, unless a later email (of any kind) sent. */
  async latestFailure(kinds: readonly NotificationKind[]) {
    const failed = await this.db
      .selectFrom("notification_outbox")
      .select(["kind", "application_id", sql<string | null>`wat_day::text`.as("wat_day"), "last_failed_at"])
      .where("kind", "in", kinds)
      .where("status", "=", "failed")
      .where("last_failed_at", "is not", null)
      .orderBy("last_failed_at", "desc")
      .limit(1)
      .executeTakeFirst()
    if (!failed?.last_failed_at) return null
    const laterSend = await this.db.selectFrom("notification_outbox").select("id").where("status", "=", "sent").where("sent_at", ">", failed.last_failed_at).limit(1).executeTakeFirst()
    return laterSend ? null : { ...failed, last_failed_at: failed.last_failed_at }
  }

  /** E1 and E2 facts. Approved Answer values, document content and salary figures are never selected. */
  emailFacts(applicationId: string) {
    return this.db
      .selectFrom("application")
      .innerJoin("job_posting", "job_posting.id", "application.job_posting_id")
      .leftJoin("eligibility_result", "eligibility_result.job_posting_id", "job_posting.id")
      .select([
        "application.id",
        "application.role_title",
        "job_posting.title",
        "application.company",
        "application.requisition_id",
        "application.submission_kind",
        sql<string | null>`application.submitted_wat_day::text`.as("submitted_wat_day"),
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
      .where("application.id", "=", applicationId)
      .executeTakeFirst()
  }

  /**
   * F-QA6-01: the "{n} of 5" both E1 and E3 show. Only Confirmed automatic
   * Submissions for the WAT day; in-flight and unresolved Uncertain ones don't
   * count (prd.r4 AC 6.1), so the number never changes after the email is read.
   */
  async automaticCount(day: string): Promise<number> {
    const row = await this.db
      .selectFrom("application")
      .select((eb) => eb.fn.countAll<string>().as("count"))
      .where("submission_kind", "=", "automatic")
      .where(sql<boolean>`submitted_wat_day = ${day}::date`)
      .where("submission_state", "=", "confirmed")
      .executeTakeFirstOrThrow()
    return Number(row.count)
  }

  /** E3 inputs for one WAT day, each list bounded. */
  async dailySummaryFacts(day: string) {
    const [start, end] = watDayBounds(day)
    const role = sql<string | null>`coalesce(application.role_title, job_posting.title)`
    const [submitted, uncertain, failures, skipped, dropped, counts, control, automaticToday, retention] = await Promise.all([
      this.db
        .selectFrom("application")
        .innerJoin("job_posting", "job_posting.id", "application.job_posting_id")
        .select([role.as("role"), "application.company", "application.requisition_id"])
        .where("application.submission_state", "=", "confirmed")
        .where(sql<boolean>`application.submitted_wat_day = ${day}::date`)
        .orderBy("application.submit_clicked_at")
        .limit(LIST_LIMIT)
        .execute(),
      this.db
        .selectFrom("application")
        .innerJoin("job_posting", "job_posting.id", "application.job_posting_id")
        .select([role.as("role"), "application.company", "application.submit_clicked_at", "application.updated_at", "application.captcha_after_submit"])
        .where("application.submission_state", "=", "uncertain")
        .where(sql<boolean>`application.submitted_wat_day = ${day}::date`)
        .orderBy("application.submit_clicked_at")
        .limit(LIST_LIMIT)
        .execute(),
      this.db
        .selectFrom("application")
        .innerJoin("job_posting", "job_posting.id", "application.job_posting_id")
        .select([role.as("role"), "application.company", "application.state"])
        .where("application.state", "in", ["documents_blocked", "documents_failed"])
        .where("application.updated_at", ">=", start)
        .where("application.updated_at", "<", end)
        .orderBy("application.updated_at")
        .limit(LIST_LIMIT)
        .execute(),
      this.db
        .selectFrom("job_posting")
        .select(["title", "company", "skip_reason", "skip_detail"])
        .where("status", "in", ["skipped", "excluded"])
        .where(sql<boolean>`coalesce(evaluated_at, discovered_at) >= ${start} and coalesce(evaluated_at, discovered_at) < ${end}`)
        .orderBy(sql`coalesce(evaluated_at, discovered_at)`)
        .limit(LIST_LIMIT)
        .execute(),
      this.db
        .selectFrom("submission_event")
        .innerJoin("application", "application.id", "submission_event.application_id")
        .innerJoin("job_posting", "job_posting.id", "application.job_posting_id")
        .select([role.as("role"), "application.company"])
        .where("submission_event.kind", "=", "queued_posting_dropped")
        .where("submission_event.created_at", ">=", start)
        .where("submission_event.created_at", "<", end)
        .orderBy("submission_event.created_at")
        .limit(LIST_LIMIT)
        .execute(),
      this.db
        .selectFrom("application")
        .select((eb) => [
          eb.fn.countAll<string>().filterWhere("submission_state", "=", "blocked").as("blocked"),
          eb.fn.countAll<string>().filterWhere("submission_state", "=", "uncertain").as("uncertain"),
        ])
        .executeTakeFirstOrThrow(),
      this.db.selectFrom("control_state").select(["global_paused", "cost_paused", "cost_pause_cleared_at"]).executeTakeFirstOrThrow(),
      this.automaticCount(day),
      // Automatic expiry (E5.4, D-E7): what that WAT day's runs deleted. Counts only.
      this.db
        .selectFrom("retention_run")
        .select(sql<string>`coalesce(sum(deleted_count), 0)::text`.as("deleted"))
        .where(sql<boolean>`wat_date = ${day}::date`)
        .executeTakeFirstOrThrow(),
    ])
    const clearedAt = control.cost_pause_cleared_at
    const costResumedToday = !control.cost_paused && clearedAt !== null && clearedAt >= start && clearedAt < end
    return { submitted, uncertain, failures, skipped, dropped, counts: { blocked: Number(counts.blocked), uncertain: Number(counts.uncertain) }, control, costResumedToday, automaticToday, retentionDeleted: Number(retention.deleted) }
  }
}

/** Every request in a window takes its email's final status (AC 11.20 "delivery status"). */
async function mirrorWindowStatus(trx: Transaction<Database>, windowId: string | null, status: AccessRequestStatus): Promise<void> {
  if (windowId === null) return
  await trx.updateTable("access_request").set({ status }).where("window_id", "=", windowId).execute()
}
