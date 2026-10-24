import { type CompiledQuery, type DatabaseConnection, type Driver, Kysely, PostgresAdapter, PostgresIntrospector, PostgresQueryCompiler, type QueryResult, sql } from "kysely"
import { describe, expect, it } from "vitest"

import type { Database } from "./schema.js"
import { TenantDatabase, TenantHandleMemberError, TenantScopeTamperedError } from "./tenant-database.js"

/**
 * Repair wave 3 (F-SEC-10), no database: a fake driver answers the scope check
 * with whatever `eve.candidate_id` the last `set_config` statement named.
 */
const OWN = "00000000-0000-4000-8000-000000000001"
const OTHER = "00000000-0000-4000-8000-000000000002"

function fakeDatabase() {
  const statements: string[] = []
  const events: string[] = []
  let candidate = ""
  const connection: DatabaseConnection = {
    executeQuery: async <R>(query: CompiledQuery): Promise<QueryResult<R>> => {
      statements.push(query.sql)
      if (query.sql.includes("set_config('eve.candidate_id'")) candidate = String(query.parameters[0])
      if (query.sql.includes("current_setting('eve.candidate_id', true)")) return { rows: [{ candidate, scope: "" }] as R[] }
      return { rows: [] }
    },
    // eslint-disable-next-line require-yield -- never streamed
    streamQuery: async function* () {
      throw new Error("not used")
    },
  }
  const driver: Driver = {
    init: async () => undefined,
    acquireConnection: async () => connection,
    beginTransaction: async () => void events.push("begin"),
    commitTransaction: async () => void events.push("commit"),
    rollbackTransaction: async () => void events.push("rollback"),
    releaseConnection: async () => undefined,
    destroy: async () => undefined,
  }
  const db = new Kysely<Database>({
    dialect: { createAdapter: () => new PostgresAdapter(), createDriver: () => driver, createIntrospector: (k) => new PostgresIntrospector(k), createQueryCompiler: () => new PostgresQueryCompiler() },
  })
  return { tenant: new TenantDatabase(db), statements, events }
}

/** A member name the type checker and lint cannot read: built at run time. */
const runtimeKey = (...parts: string[]) => parts.join("")
const member = (target: object, key: string) => (target as Record<string, unknown>)[key]
const callMember = (target: object, key: string) => (member(target, key) as () => unknown)()

describe("TenantDatabase: the scoped transaction refuses members outside its allowlist", () => {
  it.each([
    ["withoutPlugins"], ["withPlugin"], ["withPlugins"], ["withPluginAtFront"], ["withSchema"], ["withTables"],
    ["connection"], ["transaction"], ["startTransaction"], ["fn"], ["schema"], ["dynamic"], ["introspection"], ["case"], ["destroy"], ["constructor"], ["__proto__"],
  ])("a call through a non-literal %s throws", async (name) => {
    const { tenant } = fakeDatabase()
    const key = runtimeKey(...name.split(""))
    await expect(tenant.forCandidate(OWN, async (tx) => callMember(tx, key))).rejects.toBeInstanceOf(TenantHandleMemberError)
  })

  it("a computed key on the executor cannot drop the plugins or reach the connection", async () => {
    const { tenant } = fakeDatabase()
    for (const name of ["withoutPlugins", "withConnectionProvider", "provideConnection", "stream"]) {
      await expect(tenant.forCandidate(OWN, async (tx) => callMember(tx.getExecutor(), runtimeKey(name)))).rejects.toBeInstanceOf(TenantHandleMemberError)
    }
    await expect(tenant.forCandidate(OWN, async (tx) => callMember(tx.getExecutor().withPlugins([]), runtimeKey("without", "Plugins")))).rejects.toBeInstanceOf(TenantHandleMemberError)
  })

  it("a query creator from `with` is guarded the same way", async () => {
    const { tenant } = fakeDatabase()
    await expect(tenant.forCandidate(OWN, async (tx) => callMember(tx.with("x", (db) => db.selectNoFrom(sql`1`.as("n"))), runtimeKey("without", "Plugins")))).rejects.toBeInstanceOf(TenantHandleMemberError)
  })

  it("the handle cannot be patched, and reflection sees no members", async () => {
    const { tenant } = fakeDatabase()
    await expect(tenant.forCandidate(OWN, async (tx) => Object.assign(tx, { selectFrom: () => undefined }))).rejects.toBeInstanceOf(TenantHandleMemberError)
    await expect(tenant.forCandidate(OWN, async (tx) => Object.setPrototypeOf(tx, null))).rejects.toThrow()
    expect(await tenant.forCandidate(OWN, async (tx) => Object.getOwnPropertyDescriptor(tx, "selectFrom"))).toBeUndefined()
  })

  it("query builders, raw sql and the executor still work", async () => {
    const { tenant, statements, events } = fakeDatabase()
    await tenant.forCandidate(OWN, async (tx) => {
      await tx.selectFrom("approved_answer").select("value").execute()
      await sql`select 1`.execute(tx)
      await tx.with("x", (db) => db.selectNoFrom(sql`1`.as("n"))).selectFrom("x").selectAll().execute()
    })
    expect(statements.some((text) => /from "approved_answer"/.test(text))).toBe(true)
    expect(events.at(-1)).toBe("commit")
  })

  it("forCandidate binds the transaction to its Candidate (migration 0020)", async () => {
    const { tenant, statements } = fakeDatabase()
    await tenant.forCandidate(OWN, async () => undefined)
    expect(statements[0]).toMatch(/set_config\('eve\.candidate_id', \$1, true\), public\.bind_candidate\(\$2::uuid\)/)
  })
})

describe("TenantDatabase: after a detected change, every later statement and the commit fail", () => {
  it("a caught tamper error does not let later statements, raw sql or the commit through", async () => {
    const { tenant, statements, events } = fakeDatabase()
    const outcomes: string[] = []
    const attempt = tenant.forCandidate(OWN, async (tx) => {
      await sql`select set_config('eve.candidate_id', ${OTHER}, true)`.execute(tx).catch((error: unknown) => outcomes.push((error as Error).name))
      const before = statements.length
      const raw = { sql: "select 1", parameters: [], query: { kind: "RawNode" }, queryId: { queryId: "q" } } as unknown as CompiledQuery
      for (const next of [async (): Promise<unknown> => tx.selectFrom("approved_answer").select("value").execute(), async (): Promise<unknown> => sql`select 1`.execute(tx), async (): Promise<unknown> => tx.getExecutor().executeQuery(raw), async (): Promise<unknown> => tx.executeQuery(raw)]) {
        await Promise.resolve().then(next).catch((error: unknown) => outcomes.push((error as Error).name))
      }
      outcomes.push(`sent:${statements.length - before}`)
    })
    await expect(attempt).rejects.toBeInstanceOf(TenantScopeTamperedError)
    expect(outcomes).toEqual(["TenantScopeTamperedError", "TenantScopeTamperedError", "TenantScopeTamperedError", "TenantScopeTamperedError", "TenantScopeTamperedError", "sent:0"])
    expect(events).toEqual(["begin", "rollback"])
  })

  it("setting the key back after a caught error still fails the commit", async () => {
    const { tenant, events } = fakeDatabase()
    const attempt = tenant.forCandidate(OWN, async (tx) => {
      await sql`select set_config('eve.candidate_id', ${OTHER}, true)`.execute(tx).catch(() => undefined)
      await sql`select set_config('eve.candidate_id', ${OWN}, true)`.execute(tx).catch(() => undefined)
    })
    await expect(attempt).rejects.toBeInstanceOf(TenantScopeTamperedError)
    expect(events).toEqual(["begin", "rollback"])
  })
})
