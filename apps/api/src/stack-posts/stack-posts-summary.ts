import { Inject, Injectable } from "@nestjs/common"
import { type AlertFeedFailureReason, type StackSearchGroup, buildStackSearchGroups, maskAlertFeedUrl } from "@eve/contracts"
import { type Kysely, sql } from "kysely"

import { DATABASE } from "../db/database.module.js"
import { applyTransactionTimeouts, transactionTimeouts } from "../db/transaction-timeouts.js"
import type { Database } from "../db/schema.js"
import { SUMMARY_WINDOW_LOCK_KEY } from "./stack-posts.repository.js"

/**
 * Architecture r4 item 3 (SEC-E5F-04): the window read waits at most 5 s for the exclusive lock, inside a
 * 10 s local statement bound (the worker default pair, `CLAIM_TIMEOUTS`), instead of the 60 s pool bound.
 * A timed-out wait throws; the sender records an `unknown` failed send and its backoff retries it.
 */
export const SUMMARY_READ_TIMEOUTS = transactionTimeouts(5_000, 10_000)

/** The most new posts the email lists; the rest are a count (AC 8.2). */
export const SUMMARY_POST_LIMIT = 10
const DAY_MS = 24 * 60 * 60 * 1000

export type StackPostsSummary = Readonly<{
  groups: readonly StackSearchGroup[]
  /** False: the posts and failures parts and the plain-text count are left out (AC 8.3). */
  verified: boolean
  newPosts: readonly Readonly<{ title: string; kind: "post" | "article"; canonicalUrl: string; date: Date; dateKind: "posted" | "found"; matchedTechnologies: readonly string[] }>[]
  newCount: number
  failingFeeds: readonly Readonly<{ label: string | null; maskedUrl: string; reason: AlertFeedFailureReason }>[]
}>

/**
 * The daily summary's view of Stack posts (architecture "Daily summary
 * integration"). Read-only. "New" (D-E5-3): first seen after the claim time
 * of the last `daily_summary` actually sent, up to this row's claim time;
 * with none ever sent, the 24 hours before this claim. No snippet is read
 * (D-E5-4); failing feeds carry the mask, never the URL (AC 7.4).
 *
 * The posts are read holding the window lock exclusively (F-QA-E5F-01,
 * architecture.r1.md "Revision r2"): no write can commit posts while this
 * read runs, and a write that stamped its posts before the read is waited
 * for, so a post is in exactly one window.
 */
@Injectable()
export class StackPostsSummaryReader {
  constructor(@Inject(DATABASE) private readonly db: Kysely<Database>) {}

  async summary(outboxId: string, claimedAt: Date): Promise<StackPostsSummary> {
    const criteria = await this.db.selectFrom("job_criteria").select(["frameworks", "technologies"]).executeTakeFirst()
    const groups = buildStackSearchGroups(criteria?.frameworks ?? [], criteria?.technologies ?? [])
    const verified = (await this.db.selectFrom("alert_feed_verification").select("singleton").executeTakeFirst()) !== undefined
    if (!verified) return { groups, verified, newPosts: [], newCount: 0, failingFeeds: [] }

    const previous = await this.db
      .selectFrom("notification_outbox")
      .select("claimed_at")
      .where("kind", "=", "daily_summary")
      .where("status", "=", "sent")
      .where("id", "!=", outboxId)
      .where("claimed_at", "is not", null)
      .where("claimed_at", "<", claimedAt)
      .orderBy("claimed_at", "desc")
      .limit(1)
      .executeTakeFirst()
    const lower = previous?.claimed_at ?? new Date(claimedAt.getTime() - DAY_MS)

    const { count, rows } = await this.db.transaction().execute(async (trx) => {
      await applyTransactionTimeouts(trx, SUMMARY_READ_TIMEOUTS)
      await sql`select pg_advisory_xact_lock(${SUMMARY_WINDOW_LOCK_KEY})`.execute(trx)
      const window = trx.selectFrom("stack_post").where("first_seen_at", ">", lower).where("first_seen_at", "<=", claimedAt)
      const { count } = await window.select((eb) => eb.fn.countAll<string>().as("count")).executeTakeFirstOrThrow()
      const rows = await window
        .select(["title", "kind", "canonical_url", "published_at", "first_seen_at", "matched_technologies"])
        .orderBy(sql`coalesce(published_at, first_seen_at)`, "desc")
        .orderBy("first_seen_at", "desc")
        .orderBy("id", "desc")
        .limit(SUMMARY_POST_LIMIT)
        .execute()
      return { count, rows }
    })
    const failing = await this.db
      .selectFrom("alert_feed")
      .select(["label", "url", "last_failure_reason"])
      .where("last_failure_reason", "is not", null)
      .orderBy("created_at")
      .orderBy("id")
      .execute()

    return {
      groups,
      verified,
      newCount: Number(count),
      newPosts: rows.map((row) => ({
        title: row.title,
        kind: row.kind,
        canonicalUrl: row.canonical_url,
        date: row.published_at ?? row.first_seen_at,
        dateKind: row.published_at ? "posted" : "found",
        matchedTechnologies: row.matched_technologies,
      })),
      failingFeeds: failing.map((row) => ({ label: row.label, maskedUrl: maskAlertFeedUrl(row.url), reason: row.last_failure_reason! })),
    }
  }
}
