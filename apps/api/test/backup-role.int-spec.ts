import { randomUUID } from "node:crypto"

import { type Kysely, sql } from "kysely"
import { afterAll, beforeAll, describe, expect, it } from "vitest"

import { createDatabase } from "../src/db/create-database.js"
import { ensureBackupRole } from "../src/db/database-roles.js"
import { migrateAndGrant } from "../src/db/migrate-and-grant.js"
import { INSTALLATION_TABLES } from "../src/db/migrations/0017-row-level-security.js"
import type { Database } from "../src/db/schema.js"
import { insertPostingFor } from "./support/candidate-posting.js"
import { type TestDatabase, startMigratedDatabase, urlFor } from "./support/postgres.js"
import { insertSecondCandidate } from "./support/second-candidate.js"

/**
 * fix-backup-role: since 0017 forces RLS on every Candidate and installation
 * table and no role bypasses it, `pg_dump` as the owner fails ("query would be
 * affected by row-level security policy"). The backup role is the one
 * read-only role that bypasses RLS. Roles are cluster-wide, so this file uses
 * its own role names (see slice1-upgrade.int-spec.ts on shared-role races).
 */
const RUN = Date.now().toString(36)
const BACKUP = { name: `ja_backup_${RUN}`, password: "backup-password-for-tests" }
const NOLOGIN_BACKUP = `ja_backup_nologin_${RUN}`

let database: TestDatabase
let backup: Kysely<Database>
let owner: Kysely<Database>
let runtime: Kysely<Database>
let otherId: string

async function seedApplication(candidateId: string, title: string): Promise<void> {
  const postingId = randomUUID()
  const id = randomUUID()
  const url = `https://boards.greenhouse.io/backup/jobs/${id.slice(-6)}`
  await insertPostingFor(database.db, candidateId, { id: postingId, application_url: url, requisition_id: id.slice(-6), apply_url: url, application_system: "greenhouse", apply_mode: "automatic", origin: "employer_board", employer_board_id: null, remote_board_key: null, attribution_name: null, attribution_url: null, title, company: "Backup Co", status: "ranked", skip_reason: null, skip_detail: null, evaluation_failure: null, role_family: "senior_frontend", discovered_at: new Date("2026-10-01"), evaluated_at: new Date("2026-10-01") })
  await database.db
    .insertInto("application")
    .values({ id, candidate_id: candidateId, job_posting_id: postingId, application_url: url, requisition_id: id.slice(-6), company: "Backup Co", role_title: title, state: "documents_ready", career_profile_version: 1, blocked_document: null, blocked_claim: null, failure: null, created_at: new Date("2026-10-01T10:00:00Z"), updated_at: new Date("2026-10-01T10:00:00Z") })
    .execute()
}

async function withAdmin<T>(work: (admin: Kysely<unknown>) => Promise<T>): Promise<T> {
  const admin = createDatabase(database.adminUrl) as unknown as Kysely<unknown>
  try {
    return await work(admin)
  } finally {
    await admin.destroy()
  }
}

/** Every table in public and pgboss with at least one row, as the superuser sees it. */
async function tablesWithRows(): Promise<{ table: string; n: number }[]> {
  const tables = await sql<{ schema: string; name: string }>`
    select schemaname as schema, tablename as name from pg_tables where schemaname in ('public', 'pgboss') order by 1, 2`.execute(database.db)
  const counts: { table: string; n: number }[] = []
  for (const t of tables.rows) {
    const { rows } = await sql<{ n: number }>`select count(*)::int as n from ${sql.table(`${t.schema}.${t.name}`)}`.execute(database.db)
    if ((rows[0]?.n ?? 0) > 0) counts.push({ table: `${t.schema}.${t.name}`, n: rows[0]!.n })
  }
  return counts
}

async function count(db: Kysely<Database>, table: string): Promise<number> {
  const { rows } = await sql<{ n: number }>`select count(*)::int as n from ${sql.table(table)}`.execute(db)
  return rows[0]!.n
}

beforeAll(async () => {
  database = await startMigratedDatabase()
  otherId = await insertSecondCandidate(database.db)
  await seedApplication(database.operatorId, "Operator role")
  await seedApplication(otherId, "Second Candidate role")
  await seedApplication(otherId, "Second Candidate role 2")
  // Installation-only data (C36): visible to no application role without the installation scope.
  await sql`insert into access_request (id, email, email_key, note, created_at, window_id)
    values (${randomUUID()}, 'Someone@example.test', 'someone@example.test', '', now(), ${randomUUID()})`.execute(database.db)
  await withAdmin((admin) => ensureBackupRole(admin, BACKUP))
  await migrateAndGrant(database.ownerUrl, database.roles.runtime.name, { operatorGoogleSub: undefined }, { backupRole: BACKUP.name })
  const clusterUrl = new URL(database.adminUrl)
  backup = createDatabase(urlFor(clusterUrl.toString(), BACKUP, clusterUrl.pathname.slice(1)))
  owner = createDatabase(database.ownerUrl)
  runtime = createDatabase(database.url)
})

afterAll(async () => {
  await backup?.destroy()
  await owner?.destroy()
  await runtime?.destroy()
  await database?.stop()
  await withAdminCluster(async (admin) => {
    for (const role of [BACKUP.name, NOLOGIN_BACKUP]) {
      await sql`drop owned by ${sql.id(role)}`.execute(admin).catch(() => undefined)
      await sql`drop role if exists ${sql.id(role)}`.execute(admin)
    }
  })
})

/** The database is dropped by then; `drop owned` and `drop role` need any database on the cluster. */
async function withAdminCluster(work: (admin: Kysely<unknown>) => Promise<void>): Promise<void> {
  const url = new URL(database.adminUrl)
  url.pathname = "/postgres"
  const admin = createDatabase(url.toString()) as unknown as Kysely<unknown>
  try {
    await work(admin)
  } finally {
    await admin.destroy()
  }
}

describe("backup role attributes (fix-backup-role)", () => {
  it("bypasses RLS but is not a superuser and cannot create databases, roles or replicate", async () => {
    const { rows } = await sql<Record<string, boolean>>`
      select rolbypassrls, rolsuper, rolcreatedb, rolcreaterole, rolreplication, rolinherit, rolcanlogin
      from pg_roles where rolname = current_user`.execute(backup)
    expect(rows[0]).toEqual({ rolbypassrls: true, rolsuper: false, rolcreatedb: false, rolcreaterole: false, rolreplication: false, rolinherit: false, rolcanlogin: true })
  })

  it("is a member of no role (no server program or file roles)", async () => {
    const { rows } = await sql<{ rolname: string }>`
      select r.rolname from pg_auth_members m join pg_roles r on r.oid = m.roleid
      where m.member = (select oid from pg_roles where rolname = current_user)`.execute(backup)
    expect(rows).toEqual([])
  })

  it("without a password the role exists but cannot log in (never LOGIN with no password)", async () => {
    await withAdmin((admin) => ensureBackupRole(admin, { name: NOLOGIN_BACKUP, password: undefined }))
    const { rows } = await sql<{ login: boolean; password: boolean; bypass: boolean }>`
      select rolcanlogin as login, rolpassword is not null as password, rolbypassrls as bypass from pg_authid where rolname = ${NOLOGIN_BACKUP}`.execute(database.db)
    expect(rows[0]).toEqual({ login: false, password: false, bypass: true })
  })

  it("refuses a short password, an unsafe name, and the owner or runtime role's name", async () => {
    await withAdmin(async (admin) => {
      await expect(ensureBackupRole(admin, { name: `ja_backup_short_${RUN}`, password: "short" })).rejects.toThrow(/at least 12 characters/)
      await expect(ensureBackupRole(admin, { name: "Robert'); drop", password: BACKUP.password })).rejects.toThrow(/Not a safe identifier/)
    })
    await expect(migrateAndGrant(database.ownerUrl, database.roles.runtime.name, undefined, { backupRole: database.roles.runtime.name })).rejects.toThrow(/must differ/)
    await expect(migrateAndGrant(database.ownerUrl, database.roles.runtime.name, undefined, { backupRole: `ja_backup_missing_${RUN}` })).rejects.toThrow(/does not exist.*provision-roles/)
  })
})

describe("the backup role reads every row under forced RLS", () => {
  it("sees every row of every table, for both Candidates and the installation, with no scope set", async () => {
    const expected = await tablesWithRows()
    expect(expected.map((e) => e.table)).toEqual(expect.arrayContaining(["public.application", "public.candidate", "public.kysely_migration"]))
    for (const { table, n } of expected) expect({ table, n: await count(backup, table) }).toEqual({ table, n })
    const perCandidate = await sql<{ candidate_id: string; n: number }>`
      select candidate_id, count(*)::int as n from application group by candidate_id order by n`.execute(backup)
    expect(perCandidate.rows).toEqual([{ candidate_id: database.operatorId, n: 1 }, { candidate_id: otherId, n: 2 }])
  })

  it("the owner and runtime roles still see no Candidate rows without a scope (RLS is not weakened)", async () => {
    expect(await count(owner, "application")).toBe(0)
    expect(await count(runtime, "application")).toBe(0)
    for (const table of INSTALLATION_TABLES) expect(await count(owner, table)).toBe(0)
  })

  it("pg_dump's default row_security = off works for the backup role and errors for the owner", async () => {
    const read = await backup.transaction().execute(async (trx) => {
      await sql`set local row_security = off`.execute(trx)
      return count(trx as unknown as Kysely<Database>, "application")
    })
    expect(read).toBe(3)
    await expect(owner.transaction().execute(async (trx) => {
      await sql`set local row_security = off`.execute(trx)
      return count(trx as unknown as Kysely<Database>, "application")
    })).rejects.toThrow(/row-level security/)
  })

  it("can read the migration bookkeeping and the job queue (a restore needs them)", async () => {
    await expect(count(backup, "kysely_migration")).resolves.toBeGreaterThan(0)
    await expect(sql`select count(*) from pgboss.version`.execute(backup)).resolves.toBeTruthy()
  })
})

describe("the backup role cannot write", () => {
  it("is refused INSERT, UPDATE, DELETE and TRUNCATE", async () => {
    await expect(sql`insert into candidate (email, google_sub, role) values ('x@example.test', 'x', 'candidate')`.execute(backup)).rejects.toThrow(/permission denied/)
    await expect(sql`update application set role_title = 'changed'`.execute(backup)).rejects.toThrow(/permission denied/)
    await expect(sql`delete from application`.execute(backup)).rejects.toThrow(/permission denied/)
    await expect(sql`truncate application`.execute(backup)).rejects.toThrow(/permission denied/)
    expect(await count(database.db, "application")).toBe(3)
  })

  it("cannot create objects or change policies", async () => {
    await expect(sql`create table public.intruder (x int)`.execute(backup)).rejects.toThrow(/permission denied/)
    await expect(sql`alter table application disable row level security`.execute(backup)).rejects.toThrow(/must be owner/)
  })

  it("holds only SELECT on application tables", async () => {
    const { rows } = await sql<{ privilege: string }>`
      select distinct privilege_type as privilege from information_schema.table_privileges
      where grantee = ${BACKUP.name} order by 1`.execute(database.db)
    expect(rows.map((r) => r.privilege)).toEqual(["SELECT"])
    const sequences = await sql<{ name: string; usage: boolean; select: boolean; update: boolean }>`
      select c.oid::regclass::text as name, has_sequence_privilege(${BACKUP.name}, c.oid, 'USAGE') as usage,
        has_sequence_privilege(${BACKUP.name}, c.oid, 'SELECT') as select, has_sequence_privilege(${BACKUP.name}, c.oid, 'UPDATE') as update
      from pg_class c join pg_namespace n on n.oid = c.relnamespace where c.relkind = 'S' and n.nspname in ('public', 'pgboss')`.execute(database.db)
    for (const seq of sequences.rows) expect(seq).toEqual({ name: seq.name, usage: false, select: true, update: false })
  })
})

describe("future tables and re-runs", () => {
  it("a table the owner creates later is readable by the backup role (default privileges)", async () => {
    await sql`create table public.backup_probe_future (id int)`.execute(owner)
    try {
      await sql`insert into public.backup_probe_future values (1)`.execute(owner)
      expect(await count(backup, "backup_probe_future")).toBe(1)
      await expect(sql`insert into public.backup_probe_future values (2)`.execute(backup)).rejects.toThrow(/permission denied/)
    } finally {
      await sql`drop table public.backup_probe_future`.execute(owner)
    }
  })

  it("provisioning and migrate are safe to run again", async () => {
    await withAdmin((admin) => ensureBackupRole(admin, BACKUP))
    expect(await migrateAndGrant(database.ownerUrl, database.roles.runtime.name, undefined, { backupRole: BACKUP.name })).toEqual([])
    expect(await count(backup, "application")).toBe(3)
  })
})
