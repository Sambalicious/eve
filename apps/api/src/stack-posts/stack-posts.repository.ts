import { randomUUID } from "node:crypto"

import { Injectable } from "@nestjs/common"
import { ALERT_FEED_LIMIT, STACK_POSTS_PAGE_SIZE } from "@eve/contracts"
import { sql } from "kysely"

import type { AlertFeedFailureCode, Database } from "../db/schema.js"
import { type CandidateTx, TenantDatabase } from "../db/tenant-database.js"
import type { CandidateStackPost, MatchCriteria } from "./stack-post-builder.js"

export type VerificationRow = Readonly<{ verifiedOn: string; verificationBasis: string; updatedAt: Date }>

export type FeedRow = Readonly<{
  id: string
  url: string
  label: string | null
  createdAt: Date
  lastReadAt: Date | null
  failureReason: AlertFeedFailureCode | null
  failedAt: Date | null
}>

export type StackPostRow = Readonly<{
  id: string
  canonicalUrl: string
  kind: "post" | "article"
  title: string
  snippet: string
  publishedAt: Date | null
  matchedTechnologies: string[]
  firstSeenAt: Date
  sourceLabel: string | null
  sourceUrl: string | null
  sourceFeedId: string | null
}>

export type InsertFeedResult = Readonly<{ kind: "stored"; feed: FeedRow; storedPosts: number }> | Readonly<{ kind: "refused"; reason: "not_verified" | "limit_reached" | "duplicate" }>

/** AC 5.8: posts first seen more than 90 days before the run are deleted, then all but the newest 2,000. */
export const RETENTION_DAYS = 90
export const RETENTION_MAX_POSTS = 2000

/**
 * Data access for the Stack posts module. The only writer of its four tables.
 *
 * EPIC-0002 A1: the four tables are Candidate data (migration 0015). Every
 * statement runs in the scope's `CandidateTx` and names its `candidate_id`;
 * RLS backs that up. `control_state` (the global pause) is shared.
 */
@Injectable()
export class StackPostsRepository {
  constructor(private readonly tenant: TenantDatabase) {}

  async verification(): Promise<VerificationRow | null> {
    return this.tenant.run((trx, candidateId) => verificationIn(trx, candidateId))
  }

  /** Upsert of the Candidate's one row: the last successful save wins (AC 3.4). */
  async saveVerification(verifiedOn: string, basis: string, at: Date): Promise<VerificationRow> {
    return this.tenant.run(async (trx, candidateId) => {
      await trx
        .insertInto("alert_feed_verification")
        .values({ candidate_id: candidateId, verified_on: verifiedOn, verification_basis: basis, updated_at: at })
        .onConflict((oc) => oc.column("candidate_id").doUpdateSet({ verified_on: verifiedOn, verification_basis: basis, updated_at: at }))
        .execute()
      return (await verificationIn(trx, candidateId))!
    })
  }

  async feeds(): Promise<FeedRow[]> {
    const rows = await this.tenant.run((trx, candidateId) =>
      trx.selectFrom("alert_feed").selectAll().where("candidate_id", "=", candidateId).orderBy("created_at").orderBy("id").execute()
    )
    return rows.map(toFeedRow)
  }

  async feedCount(): Promise<number> {
    const { count } = await this.tenant.run((trx, candidateId) =>
      trx.selectFrom("alert_feed").select((eb) => eb.fn.countAll<string>().as("count")).where("candidate_id", "=", candidateId).executeTakeFirstOrThrow()
    )
    return Number(count)
  }

  async feedUrlExists(url: string): Promise<boolean> {
    const row = await this.tenant.run((trx, candidateId) =>
      trx.selectFrom("alert_feed").select("id").where("candidate_id", "=", candidateId).where("url", "=", url).executeTakeFirst()
    )
    return row !== undefined
  }

  async feedExists(id: string): Promise<boolean> {
    const row = await this.tenant.run((trx, candidateId) =>
      trx.selectFrom("alert_feed").select("id").where("candidate_id", "=", candidateId).where("id", "=", id).executeTakeFirst()
    )
    return row !== undefined
  }

  async criteria(): Promise<MatchCriteria> {
    const row = await this.tenant.run((trx, candidateId) =>
      trx.selectFrom("job_criteria").select(["frameworks", "technologies"]).where("candidate_id", "=", candidateId).executeTakeFirst()
    )
    return { frameworks: row?.frameworks ?? [], technologies: row?.technologies ?? [] }
  }

  async globalPaused(): Promise<boolean> {
    const row = await this.tenant.run((trx) => trx.selectFrom("control_state").select("global_paused").executeTakeFirst())
    return row?.global_paused ?? false
  }

  /**
   * Registration step 3 (architecture "Registration flow"): the verification
   * row is locked FOR UPDATE, so concurrent registrations serialise; verified,
   * count < 10 and URL not present are re-checked, then the feed and its posts
   * are written in one transaction.
   */
  async insertFeedWithPosts(url: string, label: string | null, posts: readonly CandidateStackPost[], at: Date): Promise<InsertFeedResult> {
    return this.tenant.run(async (trx, candidateId) => {
      const verified = await trx.selectFrom("alert_feed_verification").select("candidate_id").where("candidate_id", "=", candidateId).forUpdate().executeTakeFirst()
      if (!verified) return { kind: "refused", reason: "not_verified" } as const
      const { count } = await trx.selectFrom("alert_feed").select((eb) => eb.fn.countAll<string>().as("count")).where("candidate_id", "=", candidateId).executeTakeFirstOrThrow()
      if (Number(count) >= ALERT_FEED_LIMIT) return { kind: "refused", reason: "limit_reached" } as const
      if (await trx.selectFrom("alert_feed").select("id").where("candidate_id", "=", candidateId).where("url", "=", url).executeTakeFirst()) return { kind: "refused", reason: "duplicate" } as const
      const row = await trx
        .insertInto("alert_feed")
        .values({ candidate_id: candidateId, id: randomUUID(), url, label, created_at: at, last_read_at: at, last_failure_reason: null, last_failed_at: null })
        .returningAll()
        .executeTakeFirstOrThrow()
      const storedPosts = await insertPosts(trx, candidateId, posts, row.id, at)
      return { kind: "stored", feed: toFeedRow(row), storedPosts } as const
    })
  }

  /** Hard delete (architecture "Removed feeds"); posts keep `source_feed_id = null`. Idempotent. */
  async deleteFeed(id: string): Promise<void> {
    await this.tenant.run((trx, candidateId) => trx.deleteFrom("alert_feed").where("candidate_id", "=", candidateId).where("id", "=", id).execute())
  }

  /** A successful scheduled read. Discards everything when the feed was removed meanwhile (AC 4.8). */
  async recordRead(feedId: string, posts: readonly CandidateStackPost[], at: Date): Promise<number | null> {
    return this.tenant.run(async (trx, candidateId) => {
      const feed = await trx.selectFrom("alert_feed").select("id").where("candidate_id", "=", candidateId).where("id", "=", feedId).forShare().executeTakeFirst()
      if (!feed) return null
      const stored = await insertPosts(trx, candidateId, posts, feedId, at)
      await trx
        .updateTable("alert_feed")
        .set({ last_read_at: at, last_failure_reason: null, last_failed_at: null })
        .where("candidate_id", "=", candidateId)
        .where("id", "=", feedId)
        .execute()
      return stored
    })
  }

  /** A failed scheduled read; `last_read_at` is kept. A no-op when the feed was removed. */
  async recordFailure(feedId: string, reason: AlertFeedFailureCode, at: Date): Promise<void> {
    await this.tenant.run((trx, candidateId) =>
      trx.updateTable("alert_feed").set({ last_failure_reason: reason, last_failed_at: at }).where("candidate_id", "=", candidateId).where("id", "=", feedId).execute()
    )
  }

  /** AC 5.8, per Candidate: age first, then the count cap, by first-seen time. Also prunes run rows older than 90 days. */
  async applyRetention(now: Date): Promise<number> {
    const cutoff = new Date(now.getTime() - RETENTION_DAYS * 24 * 60 * 60 * 1000)
    return this.tenant.run(async (trx, candidateId) => {
      const aged = await trx.deleteFrom("stack_post").where("candidate_id", "=", candidateId).where("first_seen_at", "<", cutoff).executeTakeFirst()
      const capped = await sql`
        delete from stack_post where candidate_id = ${candidateId} and id in (
          select id from stack_post where candidate_id = ${candidateId} order by first_seen_at desc, id desc offset ${RETENTION_MAX_POSTS}
        )`.execute(trx)
      await trx.deleteFrom("stack_post_run").where("candidate_id", "=", candidateId).where("started_at", "<", cutoff).execute()
      return Number(aged.numDeletedRows) + Number(capped.numAffectedRows ?? 0n)
    })
  }

  async startRun(at: Date): Promise<string> {
    const id = randomUUID()
    await this.tenant.run((trx, candidateId) =>
      trx.insertInto("stack_post_run").values({ candidate_id: candidateId, id, started_at: at, finished_at: null, outcome: "running" }).execute()
    )
    return id
  }

  async finishRun(
    id: string,
    at: Date,
    outcome: "completed" | "skipped_global_pause" | "skipped_unverified",
    counts: Readonly<{ feedsRead: number; feedsFailed: number; postsStored: number; postsDeleted: number }> = { feedsRead: 0, feedsFailed: 0, postsStored: 0, postsDeleted: 0 }
  ): Promise<void> {
    await this.tenant.run((trx, candidateId) =>
      trx
        .updateTable("stack_post_run")
        .set({ finished_at: at, outcome, feeds_read: counts.feedsRead, feeds_failed: counts.feedsFailed, posts_stored: counts.postsStored, posts_deleted: counts.postsDeleted })
        .where("candidate_id", "=", candidateId)
        .where("id", "=", id)
        .execute()
    )
  }

  /**
   * One page in one statement (AC 7.1): order coalesce(published, first seen)
   * desc, first seen desc, id desc; totals from the same snapshot.
   */
  async page(page: number): Promise<{ rows: StackPostRow[]; totalCount: number }> {
    const { rows } = await this.tenant.run((trx, candidateId) => sql<{
      id: string
      canonical_url: string
      kind: "post" | "article"
      title: string
      snippet: string
      published_at: Date | null
      matched_technologies: string[]
      first_seen_at: Date
      source_feed_id: string | null
      label: string | null
      url: string | null
      total: string
    }>`
      with counted as (select count(*) as total from stack_post where candidate_id = ${candidateId})
      select p.id, p.canonical_url, p.kind, p.title, p.snippet, p.published_at, p.matched_technologies,
             p.first_seen_at, p.source_feed_id, f.label, f.url, counted.total
      from counted
      left join lateral (
        select * from stack_post
        where candidate_id = ${candidateId}
        order by coalesce(published_at, first_seen_at) desc, first_seen_at desc, id desc
        offset ${(page - 1) * STACK_POSTS_PAGE_SIZE} limit ${STACK_POSTS_PAGE_SIZE}
      ) p on true
      left join alert_feed f on f.candidate_id = ${candidateId} and f.id = p.source_feed_id
      order by coalesce(p.published_at, p.first_seen_at) desc, p.first_seen_at desc, p.id desc`.execute(trx))
    const totalCount = Number(rows[0]?.total ?? 0)
    return {
      totalCount,
      rows: rows
        .filter((row) => row.id !== null)
        .map((row) => ({
          id: row.id,
          canonicalUrl: row.canonical_url,
          kind: row.kind,
          title: row.title,
          snippet: row.snippet,
          publishedAt: row.published_at,
          matchedTechnologies: row.matched_technologies,
          firstSeenAt: row.first_seen_at,
          sourceFeedId: row.source_feed_id,
          sourceLabel: row.label,
          sourceUrl: row.url,
        })),
    }
  }
}

async function verificationIn(trx: CandidateTx, candidateId: string): Promise<VerificationRow | null> {
  const row = await trx
    .selectFrom("alert_feed_verification")
    .select([sql<string>`verified_on::text`.as("verified_on"), "verification_basis", "updated_at"])
    .where("candidate_id", "=", candidateId)
    .executeTakeFirst()
  return row ? { verifiedOn: row.verified_on, verificationBasis: row.verification_basis, updatedAt: row.updated_at } : null
}

function toFeedRow(row: Database["alert_feed"]): FeedRow {
  return {
    id: row.id,
    url: row.url,
    label: row.label,
    createdAt: row.created_at,
    lastReadAt: row.last_read_at,
    failureReason: row.last_failure_reason,
    failedAt: row.last_failed_at,
  }
}

/** `on conflict (candidate_id, canonical_url) do nothing` keeps the first source and the original matches (AC 5.3, 5.6). */
async function insertPosts(trx: CandidateTx, candidateId: string, posts: readonly CandidateStackPost[], feedId: string, at: Date): Promise<number> {
  if (posts.length === 0) return 0
  const result = await trx
    .insertInto("stack_post")
    .values(
      posts.map((post) => ({
        candidate_id: candidateId,
        id: randomUUID(),
        canonical_url: post.canonicalUrl,
        kind: post.kind,
        title: post.title,
        snippet: post.snippet,
        published_at: post.publishedAt,
        matched_technologies: [...post.matchedTechnologies],
        source_feed_id: feedId,
        first_seen_at: at,
      }))
    )
    .onConflict((oc) => oc.columns(["candidate_id", "canonical_url"]).doNothing())
    .executeTakeFirst()
  return Number(result.numInsertedOrUpdatedRows ?? 0n)
}
