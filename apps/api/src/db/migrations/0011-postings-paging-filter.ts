import { type Kysely, sql } from "kysely"

import { classifyRoleFamily } from "../../discovery/rules/ranking.js"
import { foldForKeywords } from "../../discovery/rules/rule-result.js"

/**
 * Slice 8: Job Postings paging, the Posting filter and three more role families.
 *
 * - `job_posting.title_folded`: `foldForKeywords(title)`, the form the title
 *   keyword matches against (case, accents and whitespace folded exactly as the
 *   classifier folds). Postgres has no `unaccent` here and its folding would
 *   differ from the code's, so the code writes it. Null when untitled.
 * - Indexes for the keyset orders: newest first on All, and per status for
 *   Skipped. The Ranked order is computed over the ranked rows (status index).
 * - Reclassification (8M): rows stored as `other` get the slice 8 classifier's
 *   answer for their stored title, with no duties: the new families are decided
 *   from the title only (8R.4), and a row the classifier put in `other` cannot
 *   reach steps 1 to 5 on its title alone, because steps 1 to 5 are unchanged.
 *   Only `role_family` changes, only from `other`, only to backend, mobile or
 *   devops_platform. No AI call, no network, deterministic, idempotent.
 */
export async function up(db: Kysely<unknown>): Promise<void> {
  await sql`alter table job_posting add column title_folded text`.execute(db)
  await backfillTitleFolded(db)
  await reclassifyOtherPostings(db)
  await sql`create index job_posting_newest_idx on job_posting (discovered_at desc, id)`.execute(db)
  await sql`create index job_posting_status_newest_idx on job_posting (status, discovered_at desc, id)`.execute(db)
  await sql`create index job_posting_role_family_idx on job_posting (role_family) where role_family is not null`.execute(db)
}

type TitleRow = { id: string; title: string | null }

export async function backfillTitleFolded(db: Kysely<unknown>): Promise<void> {
  const { rows } = await sql<TitleRow>`select id, title from job_posting where title is not null and title_folded is null order by id`.execute(db)
  for (const row of rows) {
    const folded = row.title === null || row.title.trim() === "" ? null : foldForKeywords(row.title)
    if (folded !== null) await sql`update job_posting set title_folded = ${folded} where id = ${row.id}`.execute(db)
  }
}

/** 8M.1 to 8M.6. Exported so the reclassification can be run and tested on its own. Returns the number of rows changed. */
export async function reclassifyOtherPostings(db: Kysely<unknown>): Promise<number> {
  const { rows } = await sql<TitleRow>`select id, title from job_posting where role_family = 'other' order by id`.execute(db)
  let changed = 0
  for (const row of rows) {
    const family = classifyRoleFamily(row.title ?? "", [])
    if (family !== "backend" && family !== "mobile" && family !== "devops_platform") continue
    await sql`update job_posting set role_family = ${family} where id = ${row.id} and role_family = 'other'`.execute(db)
    changed += 1
  }
  return changed
}
