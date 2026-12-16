import { type Kysely, sql } from "kysely"

import { recordSchemaMarker } from "./schema-markers.js"

/**
 * D-A18 (2026-12-02): a posting excluded only by the location rule may be
 * prepared as a manual application.
 *
 * 0026 bounded the stored override to an exclusion for `violated_rule` with
 * violated rules exactly `{industry}` (TM-F-03). The Candidate now wants
 * documents for a posting that fails her location criteria, and Eve never sends
 * those: `overrideIsManual` makes the Application manual in every submission
 * check. The stored decision stays a record of an overridable one, so the
 * constraint is widened rather than dropped:
 *
 * - `override_status` is still `skipped` or `excluded`, and both arrays and the
 *   time are still set together (`application_override_decision_check`, 0026).
 * - The skipped branch keeps 0035's four reasons, `unsupported_application_system`
 *   included, so the manual lane is unchanged.
 * - An excluded decision's rules must now be a non-empty subset of
 *   `{industry, location}`. `<@` is order-insensitive, so the sorted order the
 *   server writes does not matter. Every other rule, alone or alongside these,
 *   is still refused by the database.
 *
 * No data migration: no stored row can hold `location` today. `down` restores
 * the 0035 constraint and fails if a location override exists, rather than
 * silently deleting one.
 */
export const APPLY_ANYWAY_LOCATION_MARKER = "0043-apply-anyway-location"

export async function up(db: Kysely<unknown>): Promise<void> {
  await sql`alter table application drop constraint application_override_decision_overridable`.execute(db)
  await sql`alter table application add constraint application_override_decision_overridable check (
    override_status is null
    or (override_status = 'skipped' and override_skip_reason in ('weak_core_match', 'uncovered_mandatory_prerequisite', 'no_core_responsibilities', 'unsupported_application_system') and override_violated_rules = '{}'::text[])
    or (
      override_status = 'excluded'
      and override_skip_reason = 'violated_rule'
      and cardinality(override_violated_rules) > 0
      and override_violated_rules <@ array['industry', 'location']::text[]
    ))`.execute(db)
  await recordSchemaMarker(db, APPLY_ANYWAY_LOCATION_MARKER)
}

export async function down(db: Kysely<unknown>): Promise<void> {
  const location = await sql<{ n: number }>`select count(*)::int as n from application where override_violated_rules is not null and 'location' = any(override_violated_rules)`.execute(db)
  if ((location.rows[0]?.n ?? 0) > 0) throw new Error("0043-apply-anyway-location: a location override exists; refusing to narrow the constraint")
  await sql`delete from migration_marker where name = ${APPLY_ANYWAY_LOCATION_MARKER}`.execute(db)
  await sql`alter table application drop constraint application_override_decision_overridable`.execute(db)
  await sql`alter table application add constraint application_override_decision_overridable check (
    override_status is null
    or (override_status = 'skipped' and override_skip_reason in ('weak_core_match', 'uncovered_mandatory_prerequisite', 'no_core_responsibilities', 'unsupported_application_system') and override_violated_rules = '{}'::text[])
    or (override_status = 'excluded' and override_skip_reason = 'violated_rule' and override_violated_rules = array['industry']::text[]))`.execute(db)
}
