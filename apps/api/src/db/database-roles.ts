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
  await transferExistingObjects(admin, roles.owner.name)
  await sql`revoke create on schema public from public`.execute(admin)
  await sql`revoke all on database ${database} from public`.execute(admin)
  // Run a2c repair wave 2 (F-SEC-14, migration 0021): no temporary tables, which would outlive a Candidate scope on its pooled connection.
  await sql`grant connect on database ${database} to ${runtime}`.execute(admin)
  await sql`revoke temporary on database ${database} from ${runtime}`.execute(admin)
  await sql`grant usage on schema public to ${runtime}`.execute(admin)

  // Every table, sequence, and schema the owner creates later (migrations, pg-boss)
  // is usable by the runtime role for DML only.
  await sql`alter default privileges for role ${owner} grant select, insert, update, delete on tables to ${runtime}`.execute(admin)
  await sql`alter default privileges for role ${owner} grant usage, select on sequences to ${runtime}`.execute(admin)
  await sql`alter default privileges for role ${owner} grant execute on functions to ${runtime}`.execute(admin)
}

/**
 * CR2-09: a slice 1 installation ran migrations as the image's superuser, so its
 * tables, sequences and functions (and `kysely_migration`) belong to that role and
 * the owner role could neither migrate nor grant on them. This hands every object
 * in the application schemas to the owner role. It is scoped to `public` and
 * `pgboss` on purpose: `REASSIGN OWNED BY <superuser>` would also try to move
 * objects that role owns in other databases and system catalogs. A fresh database
 * has nothing to transfer, so this is safe to run every time.
 */
async function transferExistingObjects(admin: AnyDatabase, ownerName: string): Promise<void> {
  const owner = sql.id(ownerName)
  const relations = await sql<{ schema: string; name: string; kind: string }>`
    select n.nspname as schema, c.relname as name, c.relkind as kind
    from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname in ('public', 'pgboss') and c.relkind in ('r', 'p', 'v', 'm', 'S', 'f')
      and pg_get_userbyid(c.relowner) <> ${ownerName}
      and not exists (select 1 from pg_depend d where d.objid = c.oid and d.deptype in ('a', 'i', 'e'))`.execute(admin)
  for (const relation of relations.rows) {
    const target = sql.id(relation.schema, relation.name)
    const kind = relation.kind === "S" ? sql.raw("sequence") : relation.kind === "v" ? sql.raw("view") : relation.kind === "m" ? sql.raw("materialized view") : sql.raw("table")
    await sql`alter ${kind} ${target} owner to ${owner}`.execute(admin)
  }
  const functions = await sql<{ signature: string }>`
    select p.oid::regprocedure::text as signature
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname in ('public', 'pgboss') and pg_get_userbyid(p.proowner) <> ${ownerName}
      and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')`.execute(admin)
  for (const fn of functions.rows) {
    await sql`alter routine ${sql.raw(fn.signature)} owner to ${owner}`.execute(admin)
  }
  const schemas = await sql<{ name: string }>`
    select nspname as name from pg_namespace where nspname = 'pgboss' and pg_get_userbyid(nspowner) <> ${ownerName}`.execute(admin)
  for (const schema of schemas.rows) await sql`alter schema ${sql.id(schema.name)} owner to ${owner}`.execute(admin)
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
  // Migration 0021: re-applied on every migrate, as restoreCandidateBindingAcl is. PUBLIC too
  // (run a2d, F-QA-14): every role holds PUBLIC's privileges, and a new or restored database grants it TEMPORARY.
  const { rows: current } = await sql<{ name: string }>`select current_database() as name`.execute(owner)
  await sql`revoke temporary on database ${sql.id(current[0]!.name)} from public, ${runtime}`.execute(owner)
  await restoreCandidateBindingAcl(owner, runtimeRole)
}

/**
 * Migration 0020 (F-SEC-10) sets these privileges once. A restore with
 * `--no-acl` loses them: the restored `bind_candidate` falls back to the
 * default PUBLIC execute, and the owner's default privileges grant the runtime
 * role DML on the restored binding table. Re-applied on every `migrate`, so
 * the documented restore (restore, then `migrate`) ends with 0020's privileges.
 */
async function restoreCandidateBindingAcl(owner: AnyDatabase, runtimeRole: string): Promise<void> {
  const { rows } = await sql<{ n: number }>`select 1 as n from pg_namespace where nspname = 'tenant_binding'`.execute(owner)
  if (rows.length === 0) return
  const runtime = sql.id(runtimeRole)
  await sql`revoke all on schema tenant_binding from public, ${runtime}`.execute(owner)
  await sql`revoke all on table tenant_binding.candidate_binding from public, ${runtime}`.execute(owner)
  await sql`revoke all on function public.bind_candidate(uuid) from public`.execute(owner)
  await sql`grant execute on function public.bind_candidate(uuid) to ${runtime}`.execute(owner)
  await sql`grant execute on function public.bound_candidate() to public`.execute(owner)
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
