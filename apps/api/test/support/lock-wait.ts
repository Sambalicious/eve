import { type Kysely, sql } from "kysely"

import type { Database } from "../../src/db/schema.js"

/**
 * What a waiting backend waits on: "row" for a row lock (FOR UPDATE / FOR SHARE
 * conflicts wait on the holder's transaction id or on the tuple), "advisory" for
 * pg_advisory_lock / pg_advisory_xact_lock.
 */
export type LockWaitKind = "row" | "advisory"

const LOCKTYPES: Record<LockWaitKind, readonly string[]> = { row: ["transactionid", "tuple"], advisory: ["advisory"] }

/**
 * Resolves once some backend connected to this test's database waits on a lock of
 * `kind`; throws when none does within `timeoutMs`. Replaces "sleep, then assert
 * the request is still pending": a fixed sleep passes when the request has not yet
 * reached the lock, so it cannot tell waiting apart from slow. `pg_locks` is
 * readable by every role; joining `pg_stat_activity` keeps other test files'
 * databases on the shared cluster out (row-lock waits carry no database column).
 */
export async function untilLockWait(db: Kysely<Database>, what: string, kind: LockWaitKind, timeoutMs = 10_000): Promise<void> {
  const deadline = Date.now() + timeoutMs
  for (;;) {
    const { rows } = await sql<{ n: number }>`
      select count(*)::int as n
      from pg_locks l join pg_stat_activity a on a.pid = l.pid
      where not l.granted and a.datname = current_database() and l.locktype in (${sql.join(LOCKTYPES[kind])})`.execute(db)
    if ((rows[0]?.n ?? 0) > 0) return
    if (Date.now() > deadline) throw new Error(`${what} never waited on a lock (${kind}) within ${timeoutMs} ms`)
    await new Promise((resolve) => setTimeout(resolve, 20))
  }
}
