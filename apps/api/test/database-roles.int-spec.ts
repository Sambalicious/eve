import { type Kysely, sql } from "kysely"
import { afterAll, beforeAll, describe, expect, it } from "vitest"

import { createDatabase } from "../src/db/create-database.js"
import { grantDatabaseAccess } from "../src/db/database-roles.js"
import { migrateAndGrant } from "../src/db/migrate-and-grant.js"
import { type TestDatabase, startMigratedDatabase } from "./support/postgres.js"

let database: TestDatabase
let runtime: Kysely<unknown>

beforeAll(async () => {
  database = await startMigratedDatabase()
  runtime = createDatabase(database.url) as unknown as Kysely<unknown>
})

afterAll(async () => {
  await runtime?.destroy()
  await database?.stop()
})

async function refusal(statement: ReturnType<typeof sql>): Promise<string> {
  try {
    await statement.execute(runtime)
  } catch (error) {
    return (error as { code?: string; message: string }).message
  }
  throw new Error("statement succeeded but should have been refused")
}

// SEC-001: the api and worker connect as a role that cannot reach the OS or server files.
describe("least-privilege runtime role (SEC-001)", () => {
  it("is not a superuser and cannot create databases or roles", async () => {
    const role = await sql<{ rolsuper: boolean; rolcreatedb: boolean; rolcreaterole: boolean; rolbypassrls: boolean }>`
      select rolsuper, rolcreatedb, rolcreaterole, rolbypassrls from pg_roles where rolname = current_user`.execute(runtime)
    expect(role.rows[0]).toEqual({ rolsuper: false, rolcreatedb: false, rolcreaterole: false, rolbypassrls: false })
  })

  it("holds none of the server program or file roles", async () => {
    const memberships = await sql<{ rolname: string }>`
      select r.rolname from pg_auth_members m join pg_roles r on r.oid = m.roleid
      where m.member = (select oid from pg_roles where rolname = current_user)`.execute(runtime)
    expect(memberships.rows).toEqual([])
  })

  it("is refused COPY ... FROM PROGRAM", async () => {
    await sql`create temp table probe (line text)`.execute(runtime)
    expect(await refusal(sql`copy probe from program 'id'`)).toMatch(/permission denied|must be superuser|pg_execute_server_program/)
  })

  it("is refused pg_read_file", async () => {
    expect(await refusal(sql`select pg_read_file('/etc/passwd')`)).toMatch(/permission denied/)
  })

  it("is refused COPY ... TO a server file", async () => {
    expect(await refusal(sql`copy (select 1) to '/tmp/ja-probe'`)).toMatch(/permission denied|must be superuser|pg_write_server_files/)
  })

  it("cannot create tables in public or alter application tables", async () => {
    expect(await refusal(sql`create table public.intruder (x int)`)).toMatch(/permission denied/)
    expect(await refusal(sql`alter table dashboard_session add column x int`)).toMatch(/must be owner|permission denied/)
    expect(await refusal(sql`drop table dashboard_session`)).toMatch(/must be owner|permission denied/)
  })

  it("cannot read or change migration bookkeeping", async () => {
    expect(await refusal(sql`select * from kysely_migration`)).toMatch(/permission denied/)
  })

  it("can read and write application rows", async () => {
    await sql`insert into dashboard_session (id_hash, csrf_token, google_sub, last_active_at, candidate_id) values ('h', 'c', 's', now(), (select id from candidate where role = 'operator'))`.execute(runtime)
    const rows = await sql<{ n: string }>`select count(*)::text as n from dashboard_session where id_hash = 'h'`.execute(runtime)
    expect(rows.rows[0]?.n).toBe("1")
    await sql`delete from dashboard_session where id_hash = 'h'`.execute(runtime)
  })

  it("can create a queue, send, and fetch a pg-boss job without DDL rights", async () => {
    const { PgBoss } = await import("pg-boss")
    const boss = new PgBoss({ connectionString: database.url, migrate: false, supervise: false, schedule: false })
    await boss.start()
    try {
      await boss.createQueue("role-probe")
      const id = await boss.send("role-probe", { n: 1 })
      const [job] = await boss.fetch("role-probe")
      expect(job?.id).toBe(id)
    } finally {
      await boss.stop({ graceful: false, close: true })
    }
  })

  it("the migration owner is not a superuser either", async () => {
    const owner = createDatabase(database.ownerUrl)
    try {
      const role = await sql<{ rolsuper: boolean }>`select rolsuper from pg_roles where rolname = current_user`.execute(owner)
      expect(role.rows[0]?.rolsuper).toBe(false)
      await expect(sql`copy (select 1) to program 'id'`.execute(owner)).rejects.toThrow(/permission denied|superuser|pg_execute/)
    } finally {
      await owner.destroy()
    }
  })

  it("provisioning and migration are safe to run again", async () => {
    // Database-level steps only. The shared ja_owner/ja_runtime roles are altered by
    // the cluster setup once; re-running ALTER ROLE here races other files' role
    // changes ("tuple concurrently updated"). Re-provisioning roles is covered with
    // file-owned roles in slice1-upgrade.int-spec.ts.
    const admin = createDatabase(database.adminUrl)
    try {
      await grantDatabaseAccess(admin, database.roles)
    } finally {
      await admin.destroy()
    }
    expect(await migrateAndGrant(database.ownerUrl, database.roles.runtime.name)).toEqual([])
  })
})
