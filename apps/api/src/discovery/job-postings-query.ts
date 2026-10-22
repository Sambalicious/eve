import type { PostingsTabValue, RoleFamilyValue } from "@eve/contracts"
import { type Kysely, type RawBuilder, sql } from "kysely"

import type { Database, JobPostingTable } from "../db/schema.js"
import type { PostingKey } from "./posting-cursor.js"
import { type RoleFamily, TIER } from "./rules/ranking.js"

/**
 * Slice 8: one page of `GET /v1/job-postings`, served by Postgres with keyset
 * pagination (8P.5 to 8P.8, 8K).
 *
 * Orders
 * - Skipped and All: `discovered_at desc, id asc`, at full microsecond
 *   precision, read straight from `job_posting` (index `job_posting_newest_idx`
 *   and, per tab, `job_posting_status_newest_idx`).
 * - Ranked: the `rankPostings` order, in SQL over the ranked rows only:
 *   tier asc (a CASE generated from TIER; null or unknown family ranks as
 *   `other`), coverage desc (`covered::float8 / total`, the same IEEE division
 *   JavaScript does; no evidence or a zero total is 0), employer board first,
 *   `discovered_at` asc truncated to the millisecond (rankPostings compares
 *   `Date.getTime()`, and pg's Date parser truncates), id asc (uuid byte order,
 *   which equals `localeCompare` on lower-case uuid text).
 *
 * Rank is `row_number()` over every ranked posting, computed before the filter
 * and the cursor, so it is the global submission position whatever the view
 * shows (8K.1, D8-4). Its cost is one sort of the ranked rows per request.
 *
 * Filter: families any-of on the stored `role_family` (null never matches);
 * keyword as `strpos(title_folded, folded keyword) > 0`. `strpos` has no
 * wildcard characters, so `%`, `_` and `\` match only themselves, and no
 * keyword changes the plan (8F.7). `title_folded` is `foldForKeywords(title)`,
 * written at ingestion (migration 0011-postings-paging-filter backfills old rows); null when untitled.
 *
 * EPIC-0002 A1: Match evidence joins on the Candidate's rows only
 * (`m.candidate_id`); postings stay one shared table until the
 * `candidate_posting` split.
 */

export type PageFilter = Readonly<{ families: readonly RoleFamilyValue[]; foldedKeyword: string | null }>

export type PageRow = Readonly<
  Omit<JobPostingTable, "posting_text" | "structured" | "title_folded" | "technologies"> & {
    rank: number | null
    covered_count: number | null
    total_count: number | null
    /** EPIC-0004: the threshold the stored decision used (numeric text); null without Match evidence. */
    threshold: string | null
    /** EPIC-0004 AC 4.5: `technologies is null`; the list never carries the technology items. */
    technologies_missing: boolean
    tier: number
    from_employer_board: boolean
    discovered_us: string
    rank_discovered_us: string
  }
>

const SKIPPED_STATUSES = ["excluded", "skipped"] as const

/** `CASE role_family WHEN … END`, generated from the one TIER table; anything else (null included) gets `other`'s tier. */
export function tierSql(column: RawBuilder<unknown>): RawBuilder<number> {
  const whens = (Object.entries(TIER) as [RoleFamily, number][])
    .filter(([family]) => family !== "other")
    .map(([family, tier]) => sql`when ${sql.lit(family)} then ${sql.lit(tier)}`)
  return sql<number>`(case ${column} ${sql.join(whens, sql` `)} else ${sql.lit(TIER.other)} end)`
}

const coverageSql = (covered: RawBuilder<unknown>, total: RawBuilder<unknown>) =>
  sql`(case when ${total} > 0 then ${covered}::float8 / ${total}::float8 else 0::float8 end)`
const usOf = (timestamp: RawBuilder<unknown>) => sql<string>`((extract(epoch from ${timestamp}) * 1000000)::bigint)::text`
const timestampOf = (us: string) => sql`(timestamptz 'epoch' + ${us}::bigint * interval '1 microsecond')`

const COLUMNS = sql`p.id, p.application_url, p.requisition_id, p.apply_url, p.application_system, p.apply_mode, p.origin,
  p.employer_board_id, p.remote_board_key, p.attribution_name, p.attribution_url, p.title, p.company, p.status,
  p.skip_reason, p.skip_detail, p.evaluation_failure, p.role_family, p.discovered_at, p.evaluated_at,
  (p.technologies is null) as technologies_missing`

/** Every ranked posting with its sort columns and global rank. */
function rankedRows(candidateId: string): RawBuilder<unknown> {
  const tier = tierSql(sql.ref("p.role_family"))
  const covered = sql`coalesce(m.covered_count, 0)`
  const total = sql`coalesce(m.total_count, 0)`
  const ms = sql`date_trunc('milliseconds', p.discovered_at)`
  const fromEmployer = sql`(p.origin = 'employer_board')`
  return sql`
    select ${COLUMNS}, p.title_folded, m.covered_count, m.total_count, m.threshold,
      ${tier} as tier, ${coverageSql(covered, total)} as coverage, ${fromEmployer} as from_employer_board,
      ${ms} as rank_discovered_at, ${usOf(sql.ref("p.discovered_at"))} as discovered_us, ${usOf(ms)} as rank_discovered_us,
      (row_number() over (order by ${tier}, ${coverageSql(covered, total)} desc, ${fromEmployer} desc, ${ms}, p.id))::int as rank
    from job_posting p left join match_evidence m on m.job_posting_id = p.id and m.candidate_id = ${candidateId}::uuid
    where p.status = 'ranked'`
}

function filterParts(alias: string, filter: PageFilter): RawBuilder<unknown>[] {
  const parts: RawBuilder<unknown>[] = []
  if (filter.families.length > 0) parts.push(sql`${sql.ref(`${alias}.role_family`)} in (${sql.join(filter.families.map((family) => sql`${family}`))})`)
  if (filter.foldedKeyword !== null) parts.push(sql`strpos(${sql.ref(`${alias}.title_folded`)}, ${filter.foldedKeyword}) > 0`)
  return parts
}

function tabParts(alias: string, tab: PostingsTabValue): RawBuilder<unknown>[] {
  if (tab === "ranked") return [sql`${sql.ref(`${alias}.status`)} = 'ranked'`]
  if (tab === "skipped") return [sql`${sql.ref(`${alias}.status`)} in (${sql.join(SKIPPED_STATUSES.map((status) => sql.lit(status)))})`]
  return []
}

const and = (parts: RawBuilder<unknown>[]) => (parts.length === 0 ? sql`true` : sql.join(parts, sql` and `))

function rankedAfter(key: Extract<PostingKey, { kind: "ranked" }>): RawBuilder<unknown> {
  const cov = coverageSql(sql`${key.covered}::int`, sql`${key.total}::int`)
  const at = timestampOf(key.discoveredUs)
  return sql`(r.tier > ${key.tier} or (r.tier = ${key.tier} and (r.coverage < ${cov} or (r.coverage = ${cov} and (
    r.from_employer_board < ${key.fromEmployerBoard} or (r.from_employer_board = ${key.fromEmployerBoard} and (
      r.rank_discovered_at > ${at} or (r.rank_discovered_at = ${at} and r.id > ${key.id}::uuid))))))))`
}

function newestAfter(key: Extract<PostingKey, { kind: "newest" }>): RawBuilder<unknown> {
  const at = timestampOf(key.discoveredUs)
  return sql`(p.discovered_at < ${at} or (p.discovered_at = ${at} and p.id > ${key.id}::uuid))`
}

/**
 * At most `limit + 1` rows after `after` (null: from the start), so the caller
 * knows whether a next page exists. Ranks on newest-first tabs come from
 * `ranksOf`, the same SQL order.
 */
export async function readPage(
  db: Kysely<Database>,
  candidateId: string,
  input: Readonly<{ tab: PostingsTabValue; filter: PageFilter; after: PostingKey | null; limit: number }>
): Promise<PageRow[]> {
  const take = input.limit + 1
  if (input.tab === "ranked") {
    const parts = filterParts("r", input.filter)
    if (input.after?.kind === "ranked") parts.push(rankedAfter(input.after))
    const result = await sql<PageRow>`with r as (${rankedRows(candidateId)})
      select * from r where ${and(parts)}
      order by r.tier, r.coverage desc, r.from_employer_board desc, r.rank_discovered_at, r.id
      limit ${take}`.execute(db)
    return result.rows
  }
  const parts = [...tabParts("p", input.tab), ...filterParts("p", input.filter)]
  if (input.after?.kind === "newest") parts.push(newestAfter(input.after))
  const result = await sql<Omit<PageRow, "rank">>`
    select ${COLUMNS}, m.covered_count, m.total_count, m.threshold, ${tierSql(sql.ref("p.role_family"))} as tier,
      (p.origin = 'employer_board') as from_employer_board,
      ${usOf(sql.ref("p.discovered_at"))} as discovered_us, ${usOf(sql`date_trunc('milliseconds', p.discovered_at)`)} as rank_discovered_us
    from job_posting p left join match_evidence m on m.job_posting_id = p.id and m.candidate_id = ${candidateId}::uuid
    where ${and(parts)}
    order by p.discovered_at desc, p.id
    limit ${take}`.execute(db)
  const ranks = await ranksOf(db, candidateId, result.rows.filter((row) => row.status === "ranked").map((row) => row.id))
  return result.rows.map((row) => ({ ...row, rank: ranks.get(row.id) ?? null }))
}

/** Exact count of postings matching the tab and the filter (8P.3). */
export async function countMatching(db: Kysely<Database>, tab: PostingsTabValue, filter: PageFilter): Promise<number> {
  const parts = [...tabParts("p", tab), ...filterParts("p", filter)]
  const result = await sql<{ n: string }>`select count(*)::text as n from job_posting p where ${and(parts)}`.execute(db)
  return Number(result.rows[0]?.n ?? 0)
}

/** Global ranks of the given postings, from the same SQL order as the Ranked tab. Non-ranked ids are absent. */
export async function ranksOf(db: Kysely<Database>, candidateId: string, ids: readonly string[]): Promise<Map<string, number>> {
  if (ids.length === 0) return new Map()
  const result = await sql<{ id: string; rank: number }>`with r as (${rankedRows(candidateId)})
    select r.id, r.rank from r where r.id in (${sql.join(ids.map((id) => sql`${id}::uuid`))})`.execute(db)
  return new Map(result.rows.map((row) => [row.id, row.rank]))
}

/** The keyset position of `row` in the tab's order. */
export function keyOf(tab: PostingsTabValue, row: PageRow): PostingKey {
  if (tab !== "ranked") return { kind: "newest", discoveredUs: row.discovered_us, id: row.id }
  const total = row.total_count ?? 0
  return {
    kind: "ranked",
    tier: Number(row.tier),
    covered: total > 0 ? (row.covered_count ?? 0) : 0,
    total,
    fromEmployerBoard: row.from_employer_board,
    discoveredUs: row.rank_discovered_us,
    id: row.id,
  }
}
