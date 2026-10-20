import { type Kysely, sql } from "kysely"

import { normaliseApplicationUrl } from "../../discovery/application-url.js"

/**
 * Slice 5 repair wave 3.
 * CR5-04: the Candidate's approval of a same-company hold, per Application.
 * The claim skips the same-company check for an approved Application.
 * CR5-05: existing applications are matched on the normalised application URL,
 * the same normalisation postings use, so rows typed before this migration
 * are rewritten. Where two spellings of one link collapse to the same key,
 * the earliest record is kept.
 */
export async function up(db: Kysely<unknown>): Promise<void> {
  await sql`alter table application add column same_company_approved_at timestamptz`.execute(db)
  await normaliseExistingApplicationUrls(db)
}

type Row = { id: string; application_url: string; requisition_id: string | null }

/**
 * Rewrites every existing application URL to its normalised form. Later
 * duplicates of a key are deleted first, so after that every remaining row
 * has its own normalised key and the updates can't hit the unique index.
 */
export async function normaliseExistingApplicationUrls(db: Kysely<unknown>): Promise<void> {
  const { rows } = await sql<Row>`select id, application_url, requisition_id from existing_application order by created_at, id`.execute(db)
  const seen = new Set<string>()
  const updates: Array<Readonly<{ id: string; url: string }>> = []
  for (const row of rows) {
    const url = normaliseApplicationUrl(row.application_url)
    const key = JSON.stringify([url, row.requisition_id ?? ""])
    if (seen.has(key)) {
      await sql`delete from existing_application where id = ${row.id}`.execute(db)
      continue
    }
    seen.add(key)
    if (url !== row.application_url) updates.push({ id: row.id, url })
  }
  for (const { id, url } of updates) await sql`update existing_application set application_url = ${url} where id = ${id}`.execute(db)
}
