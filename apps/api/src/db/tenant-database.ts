import { Inject, Injectable } from "@nestjs/common"
import { type Kysely, type KyselyPlugin, type PluginTransformQueryArgs, type PluginTransformResultArgs, type QueryResult, type RootOperationNode, type Transaction, type UnknownRow, sql } from "kysely"

import { CandidateScope, assertCandidateId } from "./candidate-scope.js"
import { DATABASE } from "./database-token.js"
import { scopedCheckout } from "./scoped-checkout.js"
import type { Database } from "./schema.js"

declare const candidateTx: unique symbol
declare const sharedTx: unique symbol
declare const installationTx: unique symbol

/**
 * A transaction bound to one Candidate: `eve.candidate_id` set and the
 * transaction recorded by `bind_candidate` (migration 0020), which the RLS
 * policies read. Only `TenantDatabase` makes one.
 */
export type CandidateTx = Transaction<Database> & { readonly [candidateTx]: true }

/** A transaction with `eve.scope = 'shared'` and no Candidate: shared rows only. */
export type SharedTx = Transaction<Database> & { readonly [sharedTx]: true }

/** A transaction with `eve.scope = 'installation'` and no Candidate: installation-only rows (C36) only. */
export type InstallationTx = Transaction<Database> & { readonly [installationTx]: true }

/** A transaction's RLS key no longer holds what TenantDatabase set: the transaction is rolled back and the statement's rows withheld. */
export class TenantScopeTamperedError extends Error {
  constructor() {
    super("Refused: the transaction's tenant scope was changed; the transaction is rolled back")
    this.name = "TenantScopeTamperedError"
  }
}

/** What TenantDatabase set on a transaction: `eve.candidate_id` and `eve.scope` ('' when unset). */
type ScopeKey = Readonly<{ candidate: string; scope: string }>

/**
 * Repair wave 2 (tenant scope integrity): one transaction's guard. After every
 * statement run through the scoped transaction, and once more before commit,
 * it reads both settings on the same connection and compares them with what
 * TenantDatabase set. On a mismatch it throws, so the statement's rows never
 * reach the caller and the transaction rolls back. A caught mismatch still
 * fails the commit (`tampered` stays set).
 */
class ScopeGuard implements KyselyPlugin {
  #tampered = false

  constructor(
    private readonly raw: Transaction<Database>,
    private expected: ScopeKey
  ) {}

  /** operatorStepWithin moves the expectation to the Operator and back. */
  expect(key: ScopeKey): void {
    this.expected = key
  }

  /** Once a change was seen, every later statement is refused before it is sent (repair wave 3). */
  transformQuery(args: PluginTransformQueryArgs): RootOperationNode {
    this.refuseIfTampered()
    return args.node
  }

  async transformResult(args: PluginTransformResultArgs): Promise<QueryResult<UnknownRow>> {
    await this.verify()
    return args.result
  }

  refuseIfTampered(): void {
    if (this.#tampered) throw new TenantScopeTamperedError()
  }

  async verify(): Promise<void> {
    if (!this.#tampered) {
      const { rows } = await sql<{ candidate: string; scope: string }>`select coalesce(current_setting('eve.candidate_id', true), '') as candidate, coalesce(current_setting('eve.scope', true), '') as scope`.execute(this.raw)
      const actual = rows[0]
      if (actual?.candidate === this.expected.candidate && actual.scope === this.expected.scope) return
      this.#tampered = true
    }
    throw new TenantScopeTamperedError()
  }
}

/** A scoped transaction was asked for a member outside the guarded handle's allowlist. */
export class TenantHandleMemberError extends Error {
  constructor(member: string) {
    super(`Refused: ${member} is not available on a scoped transaction`)
    this.name = "TenantHandleMemberError"
  }
}

/**
 * Repair wave 3 (F-SEC-10): members a scoped transaction hands out. Anything
 * else (withoutPlugins, withPlugin, withSchema, connection, fn, ...) throws,
 * however its name was spelled, so a key built at run time cannot drop the guard.
 * `with`/`withRecursive` return a query creator, wrapped the same way.
 */
const QUERY_CREATOR_MEMBERS: ReadonlySet<string> = new Set(["selectFrom", "selectNoFrom", "insertInto", "replaceInto", "deleteFrom", "updateTable", "mergeInto", "with", "withRecursive"])
/** `executeQuery` runs a compiled query through the guarded executor (pg-boss's `fromKysely` adapter needs it). */
const TX_MEMBERS: ReadonlySet<string> = new Set([...QUERY_CREATOR_MEMBERS, "getExecutor", "executeQuery", "isTransaction"])
/** What the executor behind `getExecutor` hands out (raw `sql` runs through it); no way to drop plugins or reach the connection. */
const EXECUTOR_MEMBERS: ReadonlySet<string> = new Set(["adapter", "plugins", "transformQuery", "compileQuery", "executeQuery", "withPlugins", "withPlugin", "withPluginAtFront"])
/** Executor members that return another executor: wrapped the same way. */
const EXECUTOR_FACTORIES: ReadonlySet<string> = new Set(["withPlugins", "withPlugin", "withPluginAtFront"])

type Wrap = (key: string, value: unknown) => unknown

function guardedHandle<T extends object>(target: T, allowed: ReadonlySet<string>, wrap: Wrap): T {
  return new Proxy(target, {
    get(object, key) {
      // Symbols (inspection) and `then` (a thenable check) read as absent, never as a member.
      if (typeof key === "symbol" || key === "then") return undefined
      if (!allowed.has(key)) throw new TenantHandleMemberError(key)
      const value = (object as Record<string, unknown>)[key]
      if (typeof value !== "function") return value
      return (...args: unknown[]) => wrap(key, (value as (...a: unknown[]) => unknown).apply(object, args))
    },
    set(_object, key) {
      throw new TenantHandleMemberError(String(key))
    },
    defineProperty(_object, key) {
      throw new TenantHandleMemberError(String(key))
    },
    deleteProperty(_object, key) {
      throw new TenantHandleMemberError(String(key))
    },
    getOwnPropertyDescriptor() {
      return undefined
    },
    setPrototypeOf() {
      throw new TenantHandleMemberError("prototype")
    },
  })
}

/** Whether the scope already failed; `executeQuery` asks before it sends anything. */
type Refuser = Readonly<{ refuseIfTampered(): void }>

function guardedExecutor(executor: object, guard: Refuser): object {
  return guardedHandle(executor, EXECUTOR_MEMBERS, (key, value) => (EXECUTOR_FACTORIES.has(key) ? guardedExecutor(value as object, guard) : value))
}

function guardedExecutorProxy(executor: object, guard: Refuser): object {
  const inner = guardedExecutor(executor, guard) as { executeQuery: (...a: unknown[]) => unknown }
  return new Proxy(inner, {
    get(object, key) {
      if (key !== "executeQuery") return (object as Record<string | symbol, unknown>)[key]
      return (...args: unknown[]) => {
        guard.refuseIfTampered()
        return object.executeQuery(...args)
      }
    },
  })
}

function guardedCreator<T extends object>(creator: T, allowed: ReadonlySet<string>, guard: Refuser): T {
  const handle = guardedHandle(creator, allowed, (key, value) => {
    if (key === "getExecutor") return guardedExecutorProxy(value as object, guard)
    if (key === "with" || key === "withRecursive") return guardedCreator(value as object, QUERY_CREATOR_MEMBERS, guard)
    return value
  })
  // `executeQuery` on the transaction itself: refused once the scope failed, like the executor's.
  return new Proxy(handle, {
    get(object, key) {
      const value = (object as Record<string | symbol, unknown>)[key]
      if (key !== "executeQuery") return value
      return (...args: unknown[]) => {
        guard.refuseIfTampered()
        return (value as (...a: unknown[]) => unknown)(...args)
      }
    },
  })
}

/** The scoped transaction Candidate code gets: only query builders and a guarded executor. */
export function guardedTransaction(tx: Transaction<Database>, guard: Refuser): Transaction<Database> {
  return guardedCreator(tx, TX_MEMBERS, guard)
}

/** Guards by scoped transaction: operatorStepWithin finds the raw transaction and the guard behind a SharedTx. */
const guards = new WeakMap<object, ScopeGuard>()
const raws = new WeakMap<object, Transaction<Database>>()

/**
 * The only door from Candidate code to Postgres (architecture r2, Tenancy
 * mechanism 3). Every transaction it opens sets its scope with
 * `set_config(..., true)`, which lasts until commit or rollback, so a pooled
 * connection never carries one Candidate's setting into another's work. A
 * Candidate scope also binds the transaction to its Candidate (migration 0020):
 * the policies read that binding, which no later setting change can move.
 */
@Injectable()
export class TenantDatabase {
  constructor(@Inject(DATABASE) private readonly db: Kysely<Database>) {}

  /** Runs `work` in a transaction scoped to `candidateId`. */
  async forCandidate<T>(candidateId: string, work: (tx: CandidateTx) => Promise<T>): Promise<T> {
    const id = assertCandidateId(candidateId)
    return this.scoped(sql`select set_config('eve.candidate_id', ${id}, true), public.bind_candidate(${id}::uuid)`, { candidate: id, scope: "" }, (tx) => CandidateScope.run(id, () => work(tx as CandidateTx)))
  }

  /**
   * Shared work only (architecture r2: shared posting extraction and its
   * `ai_call` rows). Never sets `eve.candidate_id`, so no Candidate row is visible.
   */
  forShared<T>(work: (tx: SharedTx) => Promise<T>): Promise<T> {
    return this.scoped(sql`select set_config('eve.scope', 'shared', true)`, { candidate: "", scope: "shared" }, (tx) => work(tx as SharedTx))
  }

  /**
   * Installation-only work (C36, architecture r4 Tenancy 2a): EPIC-0003's access
   * requests, silent drops and their outbox rows. Sets `eve.scope =
   * 'installation'` and never `eve.candidate_id`, so no Candidate or shared row
   * is visible. A lint rule limits callers to the access-request module, the
   * sender's installation outbox and the access-request retention jobs.
   */
  forInstallation<T>(work: (tx: InstallationTx) => Promise<T>): Promise<T> {
    return this.scoped(sql`select set_config('eve.scope', 'installation', true)`, { candidate: "", scope: "installation" }, (tx) => work(tx as InstallationTx))
  }

  /**
   * One Operator-scoped step inside a shared transaction (A1 unit 3: the E4
   * cost-pause email must commit with the pause itself). Sets `eve.candidate_id`
   * to the Operator for `work`, then clears it again, so the rest of the shared
   * transaction still sees no Candidate row. Reads the Operator from the
   * identity table; never takes an ID from the caller.
   */
  async operatorStepWithin<T>(shared: SharedTx, work: (tx: CandidateTx, operatorId: string) => Promise<T>): Promise<T> {
    const operator = await shared.selectFrom("candidate").select("id").where("role", "=", "operator").executeTakeFirst()
    if (!operator) throw new Error("No Operator: the multi-candidate migration has not run")
    const id = assertCandidateId(operator.id)
    const raw = raws.get(shared)
    const guard = guards.get(shared)
    if (!raw || !guard) throw new Error("operatorStepWithin needs a transaction from TenantDatabase.forShared")
    const step = new ScopeGuard(raw, { candidate: id, scope: "shared" })
    await sql`select set_config('eve.candidate_id', ${id}, true), public.bind_candidate(${id}::uuid)`.execute(raw)
    guard.expect({ candidate: id, scope: "shared" })
    // On failure the transaction rolls back and the setting with it; resetting
    // first would fail on an aborted transaction and hide the real error.
    const result = await work(guardedTransaction(raw.withPlugin(step), step) as CandidateTx, id)
    await step.verify()
    await sql`select set_config('eve.candidate_id', '', true)`.execute(raw)
    guard.expect({ candidate: "", scope: "shared" })
    return result
  }

  /**
   * Opens a transaction, sets its scope with `setScope`, and hands `work` the
   * guarded transaction. The guard checks the scope after every statement and
   * before commit (repair wave 2).
   */
  private scoped<T>(setScope: { execute(db: Transaction<Database>): Promise<unknown> }, key: ScopeKey, work: (tx: Transaction<Database>) => Promise<T>): Promise<T> {
    // The transaction's connection is the scope's first checkout, so every statement on it uses the extended protocol (run a2c).
    return scopedCheckout(() =>
      this.db.transaction().execute(async (raw) => {
        await setScope.execute(raw)
        const guard = new ScopeGuard(raw, key)
        const tx = guardedTransaction(raw.withPlugin(guard), guard)
        guards.set(tx, guard)
        raws.set(tx, raw)
        const result = await work(tx)
        await guard.verify()
        return result
      })
    )
  }

  /**
   * A transaction for the ambient scope's Candidate; throws before any query
   * outside a scope. `work` also gets the ID, so queries name `candidate_id`
   * explicitly (app scoping, which RLS backs up).
   */
  async run<T>(work: (tx: CandidateTx, candidateId: string) => Promise<T>): Promise<T> {
    const candidateId = CandidateScope.require()
    return this.forCandidate(candidateId, (tx) => work(tx, candidateId))
  }

  /**
   * Every Candidate's ID, from the identity table (architecture r2, Tenancy
   * mechanism 5). Cross-Candidate system work (boot recovery, sweeps) reads the
   * IDs here, then does each Candidate's work in its own scope.
   */
  async candidateIds(): Promise<string[]> {
    const rows = await this.db.selectFrom("candidate").select("id").orderBy("id").execute()
    return rows.map((row) => row.id)
  }

  /** Runs `work` once per Candidate, each in that Candidate's scope, one after another. */
  async eachCandidate<T>(work: (candidateId: string) => Promise<T>): Promise<T[]> {
    const results: T[] = []
    for (const id of await this.candidateIds()) results.push(await CandidateScope.run(id, () => work(id)))
    return results
  }

  /**
   * Runs `work` while this process holds the session advisory lock `key`, or
   * returns "locked" at once when another holder has it. The lock is on its own
   * pooled connection and carries no scope, so `work` opens its own scoped
   * transactions. Used by system sweeps that must run one at a time (E4.4).
   */
  async tryWithSessionLock<T>(key: number, work: () => Promise<T>): Promise<T | "locked"> {
    return this.db.connection().execute(async (connection) => {
      const lock = await sql<{ locked: boolean }>`select pg_try_advisory_lock(${key}) as locked`.execute(connection)
      if (!lock.rows[0]?.locked) return "locked" as const
      try {
        return await work()
      } finally {
        await sql`select pg_advisory_unlock(${key})`.execute(connection)
      }
    })
  }

  /** One Candidate's role and state from the identity table (EPIC-0002 A2: CandidateJobRunner's checks). */
  async candidateIdentity(candidateId: string): Promise<{ role: "operator" | "candidate"; state: "active" | "revoked" | "deleting" } | undefined> {
    return this.db.selectFrom("candidate").select(["role", "state"]).where("id", "=", assertCandidateId(candidateId)).executeTakeFirst()
  }

  /** The Operator's ID, from the identity table (Operator-only worker jobs, A1). */
  async operatorId(): Promise<string> {
    const row = await this.db.selectFrom("candidate").select("id").where("role", "=", "operator").executeTakeFirst()
    if (!row) throw new Error("No Operator: the multi-candidate migration has not run")
    return row.id
  }

  /** Runs `work` in the Operator's scope. */
  async asOperator<T>(work: () => Promise<T>): Promise<T> {
    return CandidateScope.run(await this.operatorId(), work)
  }
}
