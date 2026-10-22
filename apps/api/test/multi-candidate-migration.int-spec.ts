import { randomUUID } from "node:crypto"

import { type Kysely, sql } from "kysely"
import { Migrator } from "kysely/migration"
import { afterAll, beforeAll, describe, expect, inject, it } from "vitest"

import { createDatabase } from "../src/db/create-database.js"
import { CANDIDATE_TABLES } from "../src/db/migrations/0014-multi-candidate.js"
import { migrationsFor } from "../src/db/migrations/index.js"

/**
 * EPIC-0002 A1, AC 1 (architecture r2 "Migration test"; gherkin
 * migration-and-operator-bootstrap.feature). A database at the last migration
 * before 0014, seeded with rows in every Candidate table, including the
 * slice 5 to 8 tables: every submission state, both gate seeds, every outbox
 * status and kind, a daily summary, cap days, existing applications, form
 * reads and events. After 0014 every row belongs to the owner and every
 * column is byte-equal through the column map (three renames).
 */
const OWNER_SUB = "google-sub-ada-0001"
const admin = () => createDatabase(inject("postgresAdminUrl")) as unknown as Kysely<unknown>
const ALL = migrationsFor({ operatorGoogleSub: OWNER_SUB })
const BEFORE = Object.fromEntries(Object.entries(ALL).filter(([name]) => name < "0014"))
const SUBMISSION_STATES = ["queued", "submit_claimed", "submitting", "confirmed", "uncertain", "blocked", "manual", "not_submitted", "declined", null] as const

type Db = Kysely<unknown>
const opened: { name: string; db: Db }[] = []
let cluster: Db

beforeAll(() => {
  cluster = admin()
})

afterAll(async () => {
  for (const { name, db } of opened) {
    await db.destroy()
    await sql`drop database if exists ${sql.id(name)} with (force)`.execute(cluster)
  }
  await cluster.destroy()
})

async function databaseAtPrevious(): Promise<Db> {
  const name = `ja_mc_mig_${randomUUID().replaceAll("-", "").slice(0, 16)}`
  await sql`create database ${sql.id(name)}`.execute(cluster)
  const url = new URL(inject("postgresAdminUrl"))
  url.pathname = `/${name}`
  const db = createDatabase(url.toString()) as unknown as Db
  opened.push({ name, db })
  const { error } = await new Migrator({ db, provider: { getMigrations: async () => BEFORE } }).migrateToLatest()
  if (error) throw error
  return db
}

async function migrate(db: Db, sub: string | null = OWNER_SUB) {
  return new Migrator({ db, provider: { getMigrations: async () => migrationsFor({ operatorGoogleSub: sub ?? undefined }) } }).migrateToLatest()
}

async function appliedNames(db: Db): Promise<string[]> {
  const { rows } = await sql<{ name: string }>`select name from kysely_migration order by name`.execute(db)
  return rows.map((row) => row.name)
}

/** Rows in every Candidate table and the shared tables they reference. Returns the seeded ids. */
async function seed(db: Db, gatePassed: boolean): Promise<void> {
  const q = (statement: ReturnType<typeof sql>) => statement.execute(db)
  const t0 = "2026-10-20T08:00:00Z"
  const resume = randomUUID()
  await q(sql`insert into resume_upload (id, original_filename, media_type, byte_size, sha256, storage_name, status, started_at, finished_at)
    values (${resume}, 'cv.pdf', 'application/pdf', 1234, ${"a".repeat(64)}, ${randomUUID()}, 'drafted', ${t0}, ${t0})`)
  await q(sql`insert into career_profile_version (version, status, source, resume_upload_id, sections, created_at, approved_at)
    values (1, 'approved', 'resume', ${resume}, '[{"id":"s1","kind":"skills","title":"Skills","organization":null,"period":null,"sourceQuote":null,"facts":[]}]', ${t0}, ${t0}),
           (2, 'draft', 'edit', null, '[]', ${t0}, null)`)
  await q(sql`insert into approved_answer (id, answer_group, topic, skill, question, answer_key, value, created_at, updated_at)
    values (${randomUUID()}, 'standard', 'notice_period', null, null, 'standard:notice_period', '4 weeks', ${t0}, ${t0}),
           (${randomUUID()}, 'custom', null, null, 'Why us?', 'custom:why us?', 'Because', ${t0}, ${t0})`)
  await q(sql`insert into gross_salary_answer (kind, amount, currency, period, updated_at) values ('gross_salary_policy', '48000.00', 'USD', 'year', ${t0}), ('current_salary', '30000.50', 'USD', 'year', ${t0})`)
  await q(sql`insert into preferred_net_pay (amount, currency, updated_at) values ('3000.00', 'USD', ${t0})`)
  await q(sql`update candidate_contact set full_name = 'Ada Okafor', lines = '["Lagos, Nigeria","ada@example.com"]'`)
  await q(sql`update candidate_setting set work_authorization = 'None outside Nigeria.'`)
  await q(sql`update evaluation_setting set hours_cutoff = '22:30'`)
  await q(sql`update activation_state set existing_applications_completed_at = ${gatePassed ? t0 : null}, gate_passed_at = ${gatePassed ? t0 : null}, automatic_enabled = ${gatePassed}`)

  for (const [index, state] of SUBMISSION_STATES.entries()) {
    const posting = randomUUID()
    const application = randomUUID()
    const url = `https://boards.greenhouse.io/acme/jobs/${index}`
    await q(sql`insert into job_posting (id, application_url, requisition_id, apply_url, application_system, apply_mode, origin, title, company, structured, status, role_family, discovered_at, evaluated_at, title_folded)
      values (${posting}, ${url}, ${`R-${index}`}, ${url}, 'greenhouse', 'automatic', 'employer_board', 'Senior Frontend Engineer', ${`Co${index}`}, '{}', 'ranked', 'senior_frontend', ${t0}, ${t0}, 'senior frontend engineer')`)
    await q(sql`insert into eligibility_result (job_posting_id, arrangement, relocation_country, employment_type, rules, eligible, normalized_monthly_max_usd, fx_rate_date, evaluated_at)
      values (${posting}, 'remote', null, 'direct', '[{"rule":"location","result":"met","quote":"Remote"}]', true, '5000.00', '2026-10-16', ${t0})`)
    await q(sql`insert into match_evidence (job_posting_id, career_profile_version, verdict, weak_reason, covered_count, total_count, threshold, items, evaluated_at)
      values (${posting}, 1, 'strong', null, 3, 4, '0.700', '[]', ${t0})`)
    const submitted = state === "submit_claimed" || state === "submitting" || state === "confirmed" || state === "uncertain"
    await q(sql`insert into application (id, job_posting_id, application_url, requisition_id, company, role_title, state, career_profile_version, created_at, updated_at,
        submission_state, submission_kind, attempt_id, attempt_number, submit_clicked_at, submitted_wat_day, confirmed_at, evidence_kind, evidence_text,
        blocked_reason, blocked_detail, blocked_at, sample_state, sample_counts, queued_for_wat_day, same_company_approved_at)
      values (${application}, ${posting}, ${url}, ${`R-${index}`}, ${`Co${index}`}, 'Senior Frontend Engineer', 'documents_ready', 1, ${t0}, ${t0},
        ${state}, ${state === null ? null : index % 3 === 0 ? "sample" : "automatic"}, ${submitted ? randomUUID() : null}, ${submitted ? 1 : 0},
        ${state === "submitting" || state === "confirmed" || state === "uncertain" ? t0 : null}, ${submitted ? "2026-10-20" : null},
        ${state === "confirmed" ? t0 : null}, ${state === "confirmed" ? "confirmation_page" : null}, ${state === "confirmed" ? "Thank you" : null},
        ${state === "blocked" ? "captcha" : null}, ${state === "blocked" ? "A CAPTCHA" : null}, ${state === "blocked" ? t0 : null},
        ${index % 3 === 0 && state !== null ? "approved" : null}, ${index % 3 === 0 && state !== null}, ${state === "queued" ? "2026-10-21" : null}, null)`)
    await q(sql`insert into tailored_document (id, application_id, kind, career_profile_version, content, pdf_storage_name, docx_storage_name, pdf_sha256, docx_sha256, created_at)
      values (${randomUUID()}, ${application}, 'resume', 1, '{"a":1}', ${randomUUID()}, ${randomUUID()}, ${"b".repeat(64)}, ${"c".repeat(64)}, ${t0})`)
    await q(sql`insert into application_form_read (application_id, host, controls, read_at) values (${application}, 'boards.greenhouse.io', '[]', ${t0})`)
    await q(sql`insert into submission_event (id, application_id, kind, detail, created_at) values (${randomUUID()}, ${application}, 'claimed', null, ${t0})`)
    await q(sql`insert into ai_call (id, purpose, provider, model, status, input_tokens, output_tokens, job_posting_id, application_id, started_at, finished_at)
      values (${randomUUID()}, 'job_posting_evaluation', 'anthropic', 'claude-haiku-5-5', 'succeeded', 10, 20, ${posting}, null, ${t0}, ${t0}),
             (${randomUUID()}, 'tailored_documents', 'anthropic', 'claude-haiku-5-5', 'succeeded', 10, 20, null, ${application}, ${t0}, ${t0})`)
    if (state === "confirmed") {
      await q(sql`insert into outcome (id, application_id, type, excerpt, created_at, updated_at) values (${randomUUID()}, ${application}, 'confirmation', null, ${t0}, ${t0})`)
    }
    // Every outbox status for the per-Application kinds.
    const kind = index % 2 === 0 ? "blocked" : "confirmed"
    const status = (["pending", "sending", "sent", "failed", "skipped"] as const)[index % 5]
    await q(sql`insert into notification_outbox (id, application_id, kind, created_at, sent_at, status, attempts, next_attempt_at, claimed_at, last_error, last_failed_at)
      values (${randomUUID()}, ${application}, ${kind}, ${t0}, ${status === "sent" ? t0 : null}, ${status}, ${index % 4}, ${status === "pending" ? "2026-10-20T09:05:00Z" : null},
        ${status === "sending" ? t0 : null}, ${status === "failed" ? "timeout" : null}, ${status === "failed" ? t0 : null})`)
  }
  await q(sql`insert into ai_call (id, purpose, provider, model, status, resume_upload_id, started_at) values (${randomUUID()}, 'career_profile_extraction', 'anthropic', 'claude-haiku-5-5', 'started', ${resume}, ${t0})`)
  await q(sql`insert into submission_event (id, application_id, kind, detail, created_at) values (${randomUUID()}, null, 'pre_gate_refused', 'x', ${t0})`)
  await q(sql`insert into notification_outbox (id, application_id, kind, created_at, wat_day, status) values
    (${randomUUID()}, null, 'daily_summary', ${t0}, '2026-10-19', 'sent'),
    (${randomUUID()}, null, 'daily_summary', ${t0}, '2026-10-20', 'pending')`)
  await q(sql`insert into notification_outbox (id, application_id, kind, created_at, status, payload) values
    (${randomUUID()}, null, 'cost_pause', ${t0}, 'pending', '{"month":"2026-10-01","spentMicros":1,"ceilingMicros":2,"action":null,"estimateMicros":null,"pausedAt":"x"}')`)
  await q(sql`insert into submission_day (wat_day) values ('2026-10-19'), ('2026-10-20')`)
  await q(sql`insert into existing_application (id, company, role_title, application_url, requisition_id, applied_on, created_at) values
    (${randomUUID()}, 'Acme', 'FE', 'https://boards.greenhouse.io/acme/jobs/99', null, '2026-09-01', ${t0}),
    (${randomUUID()}, 'Acme', 'FE', 'https://boards.greenhouse.io/acme/jobs/99', 'R-99', '2026-09-02', ${t0})`)
  await q(sql`insert into dashboard_session (id_hash, csrf_token, google_sub, last_active_at) values ('h-owner', 'c', ${OWNER_SUB}, ${t0}), ('h-stranger', 'c', 'someone-else', ${t0})`)
}

/** Old column names to new ones (the architecture's column map). */
const RENAMES: Readonly<Record<string, Readonly<Record<string, string>>>> = {
  submission_day: { wat_day: "day" },
  notification_outbox: { wat_day: "local_day" },
  application: { submitted_wat_day: "submitted_local_day", queued_for_wat_day: "queued_for_local_day" },
}
const DROPPED: readonly string[] = ["singleton"]
const ADDED: Readonly<Record<string, readonly string[]>> = { application: ["submitted_local_day_zone"] }

/** Every row as text per column, keyed by its old column names, in a stable order. */
async function snapshot(db: Db, table: string, after: boolean): Promise<Record<string, string | null>[]> {
  const columns = await sql<{ column_name: string }>`
    select column_name from information_schema.columns where table_schema = 'public' and table_name = ${table} order by column_name`.execute(db)
  const back = Object.fromEntries(Object.entries(RENAMES[table] ?? {}).map(([old, renamed]) => [renamed, old]))
  const names = columns.rows.map((row) => row.column_name).filter((name) => name !== "candidate_id" && !DROPPED.includes(name) && !(ADDED[table] ?? []).includes(name))
  const select = sql.join(names.map((name) => sql`${sql.ref(name)}::text as ${sql.id(after ? (back[name] ?? name) : name)}`))
  const { rows } = await sql<Record<string, string | null>>`select ${select} from ${sql.table(table)}`.execute(db)
  return rows.map((row) => Object.fromEntries(Object.entries(row).sort(([a], [b]) => a.localeCompare(b)))).sort((a, b) => JSON.stringify(a).localeCompare(JSON.stringify(b)))
}

const COMPARED = [...CANDIDATE_TABLES, "ai_call", "job_posting", "control_state", "evaluation_setting", "notification_sender_state", "spend_month", "spend_entry"]

describe("migration 0014 on the owner's live data (AC 1)", () => {
  let db: Db
  const before = new Map<string, Record<string, string | null>[]>()

  beforeAll(async () => {
    db = await databaseAtPrevious()
    await seed(db, true)
    for (const table of COMPARED) before.set(table, await snapshot(db, table, false))
    const { error } = await migrate(db)
    if (error) throw error
  })

  it("runs after 0012-job-criteria (EPIC-0004), leaving 0013 to EPIC-0003", async () => {
    expect(await appliedNames(db)).toContain("0014-multi-candidate")
    expect((await appliedNames(db)).at(-1)).toBe("0015-row-level-security")
    expect(Object.keys(ALL).filter((name) => name.startsWith("0013"))).toEqual([])
    expect(Object.keys(ALL).slice(-3)).toEqual(["0012-job-criteria", "0014-multi-candidate", "0015-row-level-security"])
  })

  it("creates one Candidate for the owner, the Operator, with the bound sub and no email yet", async () => {
    const { rows } = await sql<{ role: string; google_sub: string; email: string | null; state: string; onboarded: boolean }>`
      select role, google_sub, email, state, onboarded_at is not null as onboarded from candidate`.execute(db)
    expect(rows).toEqual([{ role: "operator", google_sub: OWNER_SUB, email: null, state: "active", onboarded: true }])
  })

  it.each(COMPARED)("%s: same rows, every column byte-equal through the column map", async (table) => {
    expect(await snapshot(db, table, true)).toEqual(before.get(table))
  })

  it.each([...CANDIDATE_TABLES, "ai_call"])("%s: every row belongs to the owner, with a not-null FK and a leading index", async (table) => {
    const owner = await sql<{ id: string }>`select id from candidate`.execute(db)
    const { rows } = await sql<{ n: number; owners: number }>`
      select count(*)::int as n, count(*) filter (where candidate_id = ${owner.rows[0]?.id})::int as owners from ${sql.table(table)}`.execute(db)
    expect(rows[0]?.owners).toBe(rows[0]?.n)
    const fk = await sql<{ n: number }>`select count(*)::int as n from pg_constraint where conrelid = ${table}::regclass and contype = 'f' and conname = ${`${table}_candidate_fk`}`.execute(db)
    expect(fk.rows[0]?.n).toBe(1)
    const nullable = await sql<{ is_nullable: string }>`select is_nullable from information_schema.columns where table_name = ${table} and column_name = 'candidate_id'`.execute(db)
    expect(nullable.rows[0]?.is_nullable).toBe(table === "ai_call" ? "YES" : "NO")
  })

  it("has a row for every slice 5 to 8 Candidate table, so the comparison covered real data", async () => {
    for (const table of CANDIDATE_TABLES) expect(before.get(table)?.length, table).toBeGreaterThan(0)
    expect(before.get("application")?.map((row) => row.submission_state).sort()).toEqual([...SUBMISSION_STATES].map((s) => s ?? null).sort())
  })

  it("keeps today's automatic count and the cap days, now keyed by Candidate and local day", async () => {
    const { rows } = await sql<{ n: number }>`select count(*)::int as n from application
      where submission_kind = 'automatic' and submission_state in ('submit_claimed', 'submitting', 'confirmed') and submitted_local_day = '2026-10-20'`.execute(db)
    expect(rows[0]?.n).toBe(before.get("application")?.filter((r) => r.submission_kind === "automatic" && ["submit_claimed", "submitting", "confirmed"].includes(r.submission_state ?? "") && r.submitted_wat_day === "2026-10-20").length)
    const zones = await sql<{ zone: string | null; n: number }>`select submitted_local_day_zone as zone, count(*)::int as n from application where submitted_local_day is not null group by 1`.execute(db)
    expect(zones.rows).toEqual([{ zone: "Africa/Lagos", n: 4 }])
    const pk = await sql<{ def: string }>`select pg_get_constraintdef(oid) as def from pg_constraint where conrelid = 'submission_day'::regclass and contype = 'p'`.execute(db)
    expect(pk.rows[0]?.def).toBe("PRIMARY KEY (candidate_id, day)")
  })

  it("a summary row written before migration still blocks a second summary for that day", async () => {
    await expect(sql`insert into notification_outbox (candidate_id, id, kind, created_at, local_day) values ((select id from candidate where role = 'operator'), ${randomUUID()}, 'daily_summary', now(), '2026-10-20')`.execute(db)).rejects.toThrow(/notification_outbox_summary_once/)
  })

  it("existing applications keep their URLs and still block a duplicate for the owner", async () => {
    await expect(sql`insert into existing_application (candidate_id, id, company, role_title, application_url, requisition_id, applied_on, created_at)
      values ((select id from candidate where role = 'operator'), ${randomUUID()}, 'Acme', 'FE', 'https://boards.greenhouse.io/acme/jobs/99', null, '2026-09-03', now())`.execute(db)).rejects.toThrow(/existing_application_key_idx/)
  })

  it("the owner's sessions keep working; a session for any other Google account is removed", async () => {
    const { rows } = await sql<{ id_hash: string }>`select id_hash from dashboard_session`.execute(db)
    expect(rows).toEqual([{ id_hash: "h-owner" }])
  })

  it("writes the multi_candidate marker", async () => {
    const { rows } = await sql<{ name: string }>`select name from migration_marker`.execute(db)
    expect(rows).toEqual([{ name: "multi_candidate" }])
  })

  it("re-keys every per-Candidate unique as the column map says", async () => {
    const { rows } = await sql<{ indexname: string; indexdef: string }>`select indexname, indexdef from pg_indexes where schemaname = 'public'`.execute(db)
    const def = (name: string) => rows.find((row) => row.indexname === name)?.indexdef ?? ""
    expect(def("application_requisition_key_idx")).toMatch(/\(candidate_id, application_url, requisition_id\)/)
    expect(def("approved_answer_candidate_key_idx")).toMatch(/\(candidate_id, answer_key\)/)
    expect(def("existing_application_key_idx")).toMatch(/\(candidate_id, application_url, COALESCE\(requisition_id, ''::text\)\)/)
    expect(def("notification_outbox_summary_once")).toMatch(/\(candidate_id, local_day\) WHERE \(kind = 'daily_summary'::text\)/)
    expect(def("career_profile_one_approved_idx")).toMatch(/\(candidate_id\) WHERE/)
    expect(def("resume_upload_one_drafting_idx")).toMatch(/\(candidate_id\) WHERE/)
    expect(def("notification_outbox_due")).toMatch(/\(candidate_id, created_at\)/)
  })
})

describe("migration 0014 with the gate not yet passed (AC 1, second gate seed)", () => {
  it("keeps the unpassed gate exactly", async () => {
    const db = await databaseAtPrevious()
    await seed(db, false)
    const before = await snapshot(db, "activation_state", false)
    const { error } = await migrate(db)
    expect(error).toBeUndefined()
    expect(await snapshot(db, "activation_state", true)).toEqual(before)
    expect(before).toEqual([{ automatic_enabled: "false", existing_applications_completed_at: null, gate_passed_at: null }])
  })
})

describe("migration 0014 preflight and rollback (AC 1, R2-6)", () => {
  it.each([
    ["hours cutoff 00:00", sql`update evaluation_setting set hours_cutoff = '00:00'`, /hours_cutoff/],
    ["work authorization Nigeria and Ghana", sql`update candidate_setting set work_authorization = 'Nigeria and Ghana'`, /work_authorization/],
  ])("refuses on %s, names the setting and changes nothing", async (_name, change, message) => {
    const db = await databaseAtPrevious()
    await seed(db, true)
    await change.execute(db)
    const before = new Map<string, unknown>()
    for (const table of COMPARED) before.set(table, await snapshot(db, table, false))
    const { error } = await migrate(db)
    expect(String((error as Error | undefined)?.message ?? "")).toMatch(message)
    expect((await appliedNames(db)).at(-1)).toBe("0012-job-criteria")
    for (const table of COMPARED) expect(await snapshot(db, table, false)).toEqual(before.get(table))
    const candidate = await sql<{ t: string | null }>`select to_regclass('public.candidate')::text as t`.execute(db)
    expect(candidate.rows[0]?.t).toBeNull()
  })

  it.each(["", "none outside Nigeria", "Nigeria", "Nigeria only", "only Nigeria", "  NIGERIA ONLY! "])("accepts work authorization %j", async (text) => {
    const db = await databaseAtPrevious()
    await sql`update candidate_setting set work_authorization = ${text}`.execute(db)
    const { error } = await migrate(db)
    expect(error).toBeUndefined()
  })

  it("refuses without the owner's Google sub when the owner has data", async () => {
    const db = await databaseAtPrevious()
    await seed(db, true)
    const { error } = await migrate(db, null)
    expect(String((error as Error | undefined)?.message ?? "")).toMatch(/CANDIDATE_GOOGLE_SUB/)
    expect((await appliedNames(db)).at(-1)).toBe("0012-job-criteria")
  })

  it("rolls everything back when the last step fails", async () => {
    const db = await databaseAtPrevious()
    await seed(db, true)
    const before = new Map<string, unknown>()
    for (const table of COMPARED) before.set(table, await snapshot(db, table, false))
    // The marker table already existing makes the final step fail.
    await sql`create table migration_marker (name text primary key)`.execute(db)
    const { error } = await migrate(db)
    expect(error).toBeDefined()
    expect((await appliedNames(db)).at(-1)).toBe("0012-job-criteria")
    for (const table of COMPARED) expect(await snapshot(db, table, false)).toEqual(before.get(table))
    const columns = await sql<{ n: number }>`select count(*)::int as n from information_schema.columns where table_schema = 'public' and column_name = 'candidate_id'`.execute(db)
    expect(columns.rows[0]?.n).toBe(0)
  })
})

/**
 * EPIC-0002 A1 unit 4: rollback of 0015 (RLS) on its own and of 0014 + 0015 in
 * one migrate run. A policy named like the one 0015 creates makes 0015 fail
 * partway through its loop, after earlier tables already have RLS forced.
 */
describe("migration 0015 rollback, alone and together with 0014", () => {
  const THROUGH_0014 = Object.fromEntries(Object.entries(ALL).filter(([name]) => name < "0015"))
  const BLOCKER = sql`create policy application_candidate on application for select using (true)`

  async function rlsTables(db: Db): Promise<string[]> {
    const { rows } = await sql<{ name: string }>`
      select c.relname as name from pg_class c join pg_namespace n on n.oid = c.relnamespace
      where n.nspname = 'public' and (c.relrowsecurity or c.relforcerowsecurity) order by 1`.execute(db)
    return rows.map((row) => row.name)
  }

  async function policies(db: Db): Promise<string[]> {
    const { rows } = await sql<{ name: string }>`select polname::text as name from pg_policy order by 1`.execute(db)
    return rows.map((row) => row.name)
  }

  async function defaults(db: Db): Promise<string[]> {
    const { rows } = await sql<{ name: string }>`
      select table_name as name from information_schema.columns
      where table_schema = 'public' and column_name = 'candidate_id' and column_default is not null order by 1`.execute(db)
    return rows.map((row) => row.name)
  }

  it("a failure inside 0015 leaves the database at 0014: no RLS, no policy, owner defaults kept, rows unchanged", async () => {
    const db = await databaseAtPrevious()
    await seed(db, true)
    const step = await new Migrator({ db, provider: { getMigrations: async () => THROUGH_0014 } }).migrateToLatest()
    if (step.error) throw step.error
    const defaultsBefore = await defaults(db)
    expect(defaultsBefore.length).toBeGreaterThan(0)
    const before = new Map<string, unknown>()
    for (const table of COMPARED) before.set(table, await snapshot(db, table, true))
    await BLOCKER.execute(db)

    const { error } = await migrate(db)
    expect(String((error as Error | undefined)?.message ?? "")).toMatch(/application_candidate.*already exists/)
    expect((await appliedNames(db)).at(-1)).toBe("0014-multi-candidate")
    expect(await rlsTables(db)).toEqual([])
    expect(await policies(db)).toEqual(["application_candidate"])
    expect(await defaults(db)).toEqual(defaultsBefore)
    for (const table of COMPARED) expect(await snapshot(db, table, true)).toEqual(before.get(table))

    // Roll forward once the blocker is gone.
    await sql`drop policy application_candidate on application`.execute(db)
    const retry = await migrate(db)
    expect(retry.error).toBeUndefined()
    expect((await appliedNames(db)).at(-1)).toBe("0015-row-level-security")
    expect(await defaults(db)).toEqual([])
  })

  it("a failure in 0015 during one migrate run also rolls back 0014: no candidate table, no candidate_id, rows unchanged", async () => {
    const db = await databaseAtPrevious()
    await seed(db, true)
    const before = new Map<string, unknown>()
    for (const table of COMPARED) before.set(table, await snapshot(db, table, false))
    await BLOCKER.execute(db)

    const { error } = await migrate(db)
    expect(error).toBeDefined()
    expect((await appliedNames(db)).at(-1)).toBe("0012-job-criteria")
    const candidate = await sql<{ present: boolean }>`select to_regclass('public.candidate') is not null as present`.execute(db)
    expect(candidate.rows[0]?.present).toBe(false)
    const columns = await sql<{ n: number }>`select count(*)::int as n from information_schema.columns where table_schema = 'public' and column_name = 'candidate_id'`.execute(db)
    expect(columns.rows[0]?.n).toBe(0)
    const renamed = await sql<{ n: number }>`select count(*)::int as n from information_schema.columns where table_schema = 'public' and column_name like '%wat_day%'`.execute(db)
    expect(renamed.rows[0]?.n).toBeGreaterThanOrEqual(4)
    expect(await rlsTables(db)).toEqual([])
    for (const table of COMPARED) expect(await snapshot(db, table, false)).toEqual(before.get(table))
  })
})
