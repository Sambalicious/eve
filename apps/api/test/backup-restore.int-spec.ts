import { execFileSync } from "node:child_process"
import { randomUUID } from "node:crypto"

import { type Kysely, sql } from "kysely"
import { afterAll, beforeAll, describe, expect, inject, it } from "vitest"

import { createDatabase } from "../src/db/create-database.js"
import { type DatabaseRoles, ensureBackupRole, provisionDatabaseRoles } from "../src/db/database-roles.js"
import { migrateAndGrant } from "../src/db/migrate-and-grant.js"
import type { Database } from "../src/db/schema.js"
import { type TestDatabase, startMigratedDatabase, urlFor } from "./support/postgres.js"
import { insertSecondCandidate } from "./support/second-candidate.js"

/**
 * F-QA-01 (fix-backup-role): the disaster runbook restores the dump as the
 * bootstrap superuser (the owner is bound by the restored FORCE RLS), then runs
 * provision-roles and migrate. pg-boss's partitioned tables, their partitions and
 * its enum stayed owned by the superuser, so migrate failed with "permission denied
 * for table job_common". This runs the runbook against a real dump: pg_dump and
 * pg_restore are the server's own (17), inside the cluster container.
 * Roles are cluster-wide, so this file uses its own names (see slice1-upgrade.int-spec.ts).
 */
const RUN = Date.now().toString(36)
const TARGET = `ja_restore_${RUN}`
const ROLES: DatabaseRoles = {
  database: TARGET,
  owner: { name: `ja_restore_owner_${RUN}`, password: "owner-password-for-tests" },
  runtime: { name: `ja_restore_runtime_${RUN}`, password: "runtime-password-for-tests" },
}
const BACKUP = { name: `ja_restore_backup_${RUN}`, password: "backup-password-for-tests" }

let source: TestDatabase
let clusterUrl: string
let superuser: string
let container: string
let cluster: Kysely<unknown>

function inContainer(args: string[], input?: Buffer): Buffer {
  return execFileSync("docker", ["exec", "-i", container, ...args], { input, maxBuffer: 256 * 1024 * 1024, stdio: ["pipe", "pipe", "pipe"] })
}

async function withDb<T>(url: string, work: (db: Kysely<Database>) => Promise<T>): Promise<T> {
  const db = createDatabase(url)
  try {
    return await work(db)
  } finally {
    await db.destroy()
  }
}

/** Objects in the app schemas not owned by `owner`: relations (incl. partitions), types, routines, the pgboss schema. */
async function foreignOwned(db: Kysely<Database>, owner: string): Promise<string[]> {
  const { rows } = await sql<{ object: string }>`
    select 'relation ' || c.oid::regclass::text || ' (' || c.relkind::text || ')' as object
      from pg_class c join pg_namespace n on n.oid = c.relnamespace
      where n.nspname in ('public', 'pgboss', 'tenant_binding') and c.relkind not in ('i', 'I', 't') and pg_get_userbyid(c.relowner) <> ${owner}
    union all
    select 'type ' || t.oid::regtype::text from pg_type t join pg_namespace n on n.oid = t.typnamespace
      where n.nspname in ('public', 'pgboss', 'tenant_binding') and pg_get_userbyid(t.typowner) <> ${owner}
    union all
    select 'routine ' || p.oid::regprocedure::text from pg_proc p join pg_namespace n on n.oid = p.pronamespace
      where n.nspname in ('public', 'pgboss', 'tenant_binding') and pg_get_userbyid(p.proowner) <> ${owner}
    union all
    select 'schema ' || nspname from pg_namespace where nspname in ('public', 'pgboss', 'tenant_binding') and pg_get_userbyid(nspowner) <> ${owner}
    order by 1`.execute(db)
  return rows.map((row) => row.object)
}

beforeAll(async () => {
  clusterUrl = inject("postgresAdminUrl")
  container = inject("postgresContainerId")
  superuser = decodeURIComponent(new URL(clusterUrl).username)
  cluster = createDatabase(clusterUrl) as unknown as Kysely<unknown>
  source = await startMigratedDatabase()
  const other = await insertSecondCandidate(source.db)
  await source.db.insertInto("approved_answer").values([
    { id: randomUUID(), candidate_id: source.operatorId, answer_key: "k-op", answer_group: "custom", topic: null, skill: null, question: "q", value: "v", created_at: new Date(), updated_at: new Date() },
    { id: randomUUID(), candidate_id: other, answer_key: "k-other", answer_group: "custom", topic: null, skill: null, question: "q", value: "v", created_at: new Date(), updated_at: new Date() },
  ]).execute()
})

afterAll(async () => {
  await source?.stop()
  await sql`select pg_terminate_backend(pid) from pg_stat_activity where datname = ${TARGET} and pid <> pg_backend_pid()`.execute(cluster)
  await sql`drop database if exists ${sql.id(TARGET)}`.execute(cluster)
  for (const role of [BACKUP.name, ROLES.runtime.name, ROLES.owner.name]) {
    await sql`drop owned by ${sql.id(role)}`.execute(cluster).catch(() => undefined)
    await sql`drop role if exists ${sql.id(role)}`.execute(cluster)
  }
  await cluster?.destroy()
})

describe("the disaster restore runbook brings the stack back (F-QA-01)", () => {
  it("restore as the superuser, then provision-roles and migrate succeed, hand everything to the owner and grant the backup role", async () => {
    const sourceName = new URL(source.adminUrl).pathname.slice(1)
    // The dump backup.sh takes (custom format), here as the superuser for the test.
    const dump = inContainer(["pg_dump", "-Fc", "-U", superuser, "-d", sourceName])

    // Runbook step 3: an empty database and the roles.
    await sql`create database ${sql.id(TARGET)}`.execute(cluster)
    const targetAdmin = urlFor(clusterUrl, undefined, TARGET)
    await withDb(targetAdmin, async (admin) => {
      await provisionDatabaseRoles(admin, ROLES)
      await ensureBackupRole(admin, BACKUP, { owner: ROLES.owner.name, runtime: ROLES.runtime.name })
    })

    // Step 5: restore.sh as the bootstrap superuser (--no-owner --no-acl).
    inContainer(["pg_restore", "--no-owner", "--no-acl", "--exit-on-error", "-U", superuser, "-d", TARGET], dump)
    const before = await withDb(targetAdmin, (db) => foreignOwned(db, ROLES.owner.name))
    expect(before.some((object) => object.includes("pgboss.job"))).toBe(true)
    // Run a2e: A2's binding schema (migration 0021) is restored as the superuser's too.
    expect(before).toContain("schema tenant_binding")

    // Step 7: provision-roles, then migrate.
    await withDb(targetAdmin, async (admin) => {
      await provisionDatabaseRoles(admin, ROLES)
      await ensureBackupRole(admin, BACKUP, { owner: ROLES.owner.name, runtime: ROLES.runtime.name })
    })
    expect(await withDb(targetAdmin, (db) => foreignOwned(db, ROLES.owner.name))).toEqual([])
    const ownerUrl = urlFor(clusterUrl, ROLES.owner, TARGET)
    expect(await migrateAndGrant(ownerUrl, ROLES.runtime.name, { operatorGoogleSub: undefined }, { backupRole: BACKUP.name })).toEqual([])

    // The backup role reads every Candidate's rows again; the runtime role is still scoped.
    const answers = await withDb(urlFor(clusterUrl, BACKUP, TARGET), (db) =>
      sql<{ n: number }>`select count(distinct candidate_id)::int as n from approved_answer`.execute(db))
    expect(answers.rows[0]?.n).toBe(2)
    const grants = await withDb(targetAdmin, (db) =>
      sql<{ n: number }>`select count(*)::int as n from information_schema.table_privileges where grantee = ${BACKUP.name} and table_schema = 'pgboss'`.execute(db))
    expect(grants.rows[0]?.n).toBeGreaterThan(0)
    const scoped = await withDb(urlFor(clusterUrl, ROLES.runtime, TARGET), (db) => sql<{ n: number }>`select count(*)::int as n from approved_answer`.execute(db))
    expect(scoped.rows[0]?.n).toBe(0)
    // Migration 0021's binding privileges are back after the --no-acl restore: the runtime role binds, but never reads the table.
    const binding = await withDb(targetAdmin, (db) =>
      sql<{ bind: boolean; schema: boolean; table: boolean }>`select has_function_privilege(${ROLES.runtime.name}, 'public.bind_candidate(uuid)', 'EXECUTE') as bind,
        has_schema_privilege(${ROLES.runtime.name}, 'tenant_binding', 'USAGE') as schema,
        has_table_privilege(${ROLES.runtime.name}, 'tenant_binding.candidate_binding', 'SELECT') as table`.execute(db))
    expect(binding.rows[0]).toEqual({ bind: true, schema: false, table: false })
  })

  it("running provision-roles and migrate again changes nothing", async () => {
    const targetAdmin = urlFor(clusterUrl, undefined, TARGET)
    await withDb(targetAdmin, (admin) => provisionDatabaseRoles(admin, ROLES))
    expect(await migrateAndGrant(urlFor(clusterUrl, ROLES.owner, TARGET), ROLES.runtime.name, undefined, { backupRole: BACKUP.name })).toEqual([])
    expect(await withDb(targetAdmin, (db) => foreignOwned(db, ROLES.owner.name))).toEqual([])
  })
})
