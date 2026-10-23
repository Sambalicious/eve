import { type Kysely, sql } from "kysely"
import type { Migration } from "kysely/migration"

import { CANDIDATE_TABLES } from "./0015-multi-candidate.js"

/**
 * EPIC-0002 A1 unit 3 (architecture r2, Tenancy and isolation enforcement 1-2).
 * Runs after the multi-candidate migration (numbering per D19: nothing reserved).
 * `job_criteria` (EPIC-0004) is in CANDIDATE_TABLES, so it gets
 * `job_criteria_candidate` like every other Candidate table, and so are three
 * EPIC-0005 Stack posts tables (`alert_feed`, `stack_post`, `stack_post_run`).
 * `alert_feed_verification` is shared (r5 K6): no RLS.
 *
 * 1. The 0015 owner default on `candidate_id` goes: every write names its
 *    Candidate, and a write that forgets is refused (not null, and the policy
 *    check) instead of landing on the owner.
 * 2. Every Candidate-data table gets RLS, enabled and forced, and the policy
 *    `<table>_candidate`: a row is visible and writable only when its
 *    `candidate_id` equals the transaction-local `eve.candidate_id`. An unset
 *    setting yields null, which matches nothing.
 * 3. `ai_call`, the one mixed table, also gets `ai_call_shared`: a row with no
 *    Candidate, only while `eve.scope = 'shared'` (set only by `forShared`).
 *
 * FORCE makes the owner role obey the policies too, so no application role
 * bypasses them; only the bootstrap superuser does, and nothing at runtime
 * connects as it.
 */
export const RLS_TABLES: readonly string[] = [...CANDIDATE_TABLES, "ai_call"]

/** The one table with a second, shared-scope policy (architecture r2, mixed table rule). */
export const MIXED_TABLES: readonly string[] = ["ai_call"]

const CURRENT_CANDIDATE = sql.raw("nullif(current_setting('eve.candidate_id', true), '')::uuid")

export const up: Migration["up"] = async (db: Kysely<unknown>) => {
  for (const table of RLS_TABLES) {
    const t = sql.table(table)
    await sql`alter table ${t} alter column candidate_id drop default`.execute(db)
    await sql`alter table ${t} enable row level security`.execute(db)
    await sql`alter table ${t} force row level security`.execute(db)
    await sql`create policy ${sql.id(`${table}_candidate`)} on ${t} for all
      using (candidate_id = ${CURRENT_CANDIDATE}) with check (candidate_id = ${CURRENT_CANDIDATE})`.execute(db)
  }
  for (const table of MIXED_TABLES) {
    const shared = sql.raw("candidate_id is null and current_setting('eve.scope', true) = 'shared'")
    await sql`create policy ${sql.id(`${table}_shared`)} on ${sql.table(table)} for all using (${shared}) with check (${shared})`.execute(db)
  }
}
