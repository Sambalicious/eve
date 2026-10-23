import { Inject, Injectable } from "@nestjs/common"
import { type Kysely, type Transaction, sql } from "kysely"

import { CandidateScope, assertCandidateId } from "./candidate-scope.js"
import { DATABASE } from "./database-token.js"
import type { Database } from "./schema.js"

declare const candidateTx: unique symbol
declare const sharedTx: unique symbol
declare const installationTx: unique symbol

/** A transaction whose `eve.candidate_id` is set to one Candidate (RLS key). Only `TenantDatabase` makes one. */
export type CandidateTx = Transaction<Database> & { readonly [candidateTx]: true }

/** A transaction with `eve.scope = 'shared'` and no Candidate: shared rows only. */
export type SharedTx = Transaction<Database> & { readonly [sharedTx]: true }

/** A transaction with `eve.scope = 'installation'` and no Candidate: installation-only rows (C36) only. */
export type InstallationTx = Transaction<Database> & { readonly [installationTx]: true }

/**
 * The only door from Candidate code to Postgres (architecture r2, Tenancy
 * mechanism 3). Every transaction it opens sets its scope with
 * `set_config(..., true)`, which lasts until commit or rollback, so a pooled
 * connection never carries one Candidate's setting into another's work.
 */
@Injectable()
export class TenantDatabase {
  constructor(@Inject(DATABASE) private readonly db: Kysely<Database>) {}

  /** Runs `work` in a transaction scoped to `candidateId`. */
  async forCandidate<T>(candidateId: string, work: (tx: CandidateTx) => Promise<T>): Promise<T> {
    const id = assertCandidateId(candidateId)
    return this.db.transaction().execute(async (trx) => {
      await sql`select set_config('eve.candidate_id', ${id}, true)`.execute(trx)
      return CandidateScope.run(id, () => work(trx as CandidateTx))
    })
  }

  /**
   * Shared work only (architecture r2: shared posting extraction and its
   * `ai_call` rows). Never sets `eve.candidate_id`, so no Candidate row is visible.
   */
  forShared<T>(work: (tx: SharedTx) => Promise<T>): Promise<T> {
    return this.db.transaction().execute(async (trx) => {
      await sql`select set_config('eve.scope', 'shared', true)`.execute(trx)
      return work(trx as SharedTx)
    })
  }

  /**
   * Installation-only work (C36, architecture r4 Tenancy 2a): EPIC-0003's access
   * requests, silent drops and their outbox rows. Sets `eve.scope =
   * 'installation'` and never `eve.candidate_id`, so no Candidate or shared row
   * is visible. A lint rule limits callers to the access-request module, the
   * sender's installation outbox and the access-request retention jobs.
   */
  forInstallation<T>(work: (tx: InstallationTx) => Promise<T>): Promise<T> {
    return this.db.transaction().execute(async (trx) => {
      await sql`select set_config('eve.scope', 'installation', true)`.execute(trx)
      return work(trx as InstallationTx)
    })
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
    await sql`select set_config('eve.candidate_id', ${id}, true)`.execute(shared)
    // On failure the transaction rolls back and the setting with it; resetting
    // first would fail on an aborted transaction and hide the real error.
    const result = await work(shared as unknown as CandidateTx, id)
    await sql`select set_config('eve.candidate_id', '', true)`.execute(shared)
    return result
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
