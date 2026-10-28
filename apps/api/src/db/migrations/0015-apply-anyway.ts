import { type Kysely, sql } from "kysely"

/**
 * Apply anyway: the Candidate can turn a skipped or excluded Job Posting into an
 * Application, and the assistant may submit it.
 *
 * - `application.candidate_override_at`: set when the Application was created
 *   from a posting that was not ranked at that moment. The submission checks
 *   (claim, pre-attempt drop, point of no return) accept a skipped or excluded
 *   posting for these Applications instead of dropping them as no longer ranked.
 *   Null for every existing row, so existing behaviour is unchanged.
 *
 * Additive with a default, so the previous image can still write Applications.
 * Pure SQL, no imports from app code: migrations are history.
 */
export async function up(db: Kysely<unknown>): Promise<void> {
  await sql`alter table application add column candidate_override_at timestamptz`.execute(db)
}

export async function down(db: Kysely<unknown>): Promise<void> {
  await sql`alter table application drop column candidate_override_at`.execute(db)
}
