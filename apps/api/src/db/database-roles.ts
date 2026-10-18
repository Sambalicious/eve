import { type Kysely, sql } from "kysely"

/** Role and grant statements do not depend on the table schema, so any Kysely instance works. */
// eslint-disable-next-line @typescript-eslint/no-explicit-any
type AnyDatabase = Kysely<any>

/**
 * SEC-001: the api and worker connect as a runtime role that can only read and
 * write application rows. Migrations run as a separate owner role. Neither is a
 * superuser, can create databases or roles, or holds pg_execute_server_program
 * or pg_read_server_files, so SQL cannot run OS commands or read server files.
 */
export type DatabaseRoles = Readonly<{
  database: string
  owner: Readonly<{ name: string; password: string }>
  runtime: Readonly<{ name: string; password: string }>
}>

const ROLE_NAME = /^[a-z_][a-z0-9_]{0,62}$/

/** Run once by the bootstrap superuser. Safe to run again: it converges roles and grants. */
export async function provisionDatabaseRoles(admin: AnyDatabase, roles: DatabaseRoles): Promise<void> {
  await ensureLoginRole(admin, roles.owner.name, roles.owner.password)
  await ensureLoginRole(admin, roles.runtime.name, roles.runtime.password)
  await grantDatabaseAccess(admin, roles)
}

/**
 * The per-database part of provisioning: owner, schema, connect and default
 * privileges. `admin` must be connected to `roles.database` because schema and
 * default-privilege statements apply to the current database. Roles must exist.
 */
export async function grantDatabaseAccess(admin: AnyDatabase, roles: DatabaseRoles): Promise<void> {
  assertRoleName(roles.owner.name)
  assertRoleName(roles.runtime.name)
  assertRoleName(roles.database)
  const owner = sql.id(roles.owner.name)
  const runtime = sql.id(roles.runtime.name)
  const database = sql.id(roles.database)

  await sql`alter database ${database} owner to ${owner}`.execute(admin)
  await sql`alter schema public owner to ${owner}`.execute(admin)
  await sql`revoke create on schema public from public`.execute(admin)
  await sql`revoke all on database ${database} from public`.execute(admin)
  await sql`grant connect, temporary on database ${database} to ${runtime}`.execute(admin)
  await sql`grant usage on schema public to ${runtime}`.execute(admin)

  // Every table, sequence, and schema the owner creates later (migrations, pg-boss)
  // is usable by the runtime role for DML only.
  await sql`alter default privileges for role ${owner} grant select, insert, update, delete on tables to ${runtime}`.execute(admin)
  await sql`alter default privileges for role ${owner} grant usage, select on sequences to ${runtime}`.execute(admin)
  await sql`alter default privileges for role ${owner} grant execute on functions to ${runtime}`.execute(admin)
}

/** Run by the owner after migrations: grants on objects that already existed, minus bookkeeping tables. */
export async function grantRuntimeAccess(owner: AnyDatabase, runtimeRole: string, schemas: readonly string[]): Promise<void> {
  assertRoleName(runtimeRole)
  const runtime = sql.id(runtimeRole)
  for (const schemaName of schemas) {
    assertRoleName(schemaName)
    const schema = sql.id(schemaName)
    await sql`grant usage on schema ${schema} to ${runtime}`.execute(owner)
    await sql`grant select, insert, update, delete on all tables in schema ${schema} to ${runtime}`.execute(owner)
    await sql`grant usage, select on all sequences in schema ${schema} to ${runtime}`.execute(owner)
    await sql`grant execute on all functions in schema ${schema} to ${runtime}`.execute(owner)
  }
  await sql`revoke all on table public.kysely_migration, public.kysely_migration_lock from ${runtime}`.execute(owner)
}

async function ensureLoginRole(admin: AnyDatabase, name: string, password: string): Promise<void> {
  assertRoleName(name)
  if (password.length < 12) throw new Error(`Password for role ${name} must be at least 12 characters`)
  const exists = await sql<{ n: number }>`select 1 as n from pg_roles where rolname = ${name}`.execute(admin)
  const role = sql.id(name)
  const attributes = sql.raw("login nosuperuser nocreatedb nocreaterole noinherit noreplication nobypassrls")
  if (exists.rows.length === 0) {
    await sql`create role ${role} with ${attributes} password ${sql.lit(password)}`.execute(admin)
  } else {
    await sql`alter role ${role} with ${attributes} password ${sql.lit(password)}`.execute(admin)
  }
  for (const powerful of ["pg_execute_server_program", "pg_read_server_files", "pg_write_server_files"]) {
    await sql`revoke ${sql.id(powerful)} from ${role}`.execute(admin)
  }
}

function assertRoleName(name: string): void {
  if (!ROLE_NAME.test(name)) throw new Error(`Not a safe identifier: ${name}`)
}
