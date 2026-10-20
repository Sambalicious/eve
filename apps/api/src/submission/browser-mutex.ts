import { Inject, Injectable } from "@nestjs/common"
import { type Kysely, sql } from "kysely"

import { DATABASE } from "../db/database.module.js"
import type { Database } from "../db/schema.js"

/** Postgres advisory lock key for the one browser session at a time (SEC-503) and the worker's browser lease (SEC-508). */
export const BROWSER_MUTEX_KEY = 72_005_001

/**
 * One browser session at a time across every queue and process (SEC-503). A
 * session-level advisory lock is held on a dedicated pooled connection from
 * before the session opens until after it closes, so `submission.daily` and
 * `submission.sample` never overlap and the single egress allowlist file
 * belongs to the one active attempt. A held lock is also the live-attempt
 * lease crash recovery checks (SEC-508): Postgres frees it when the holder's
 * connection or process dies.
 */
@Injectable()
export class BrowserMutex {
  constructor(@Inject(DATABASE) private readonly db: Kysely<Database>) {}

  /** Waits for the lock, runs `work`, and always releases it. */
  withLock<T>(work: () => Promise<T>): Promise<T> {
    return this.db.connection().execute(async (connection) => {
      await sql`select pg_advisory_lock(${BROWSER_MUTEX_KEY})`.execute(connection)
      try {
        return await work()
      } finally {
        await sql`select pg_advisory_unlock(${BROWSER_MUTEX_KEY})`.execute(connection)
      }
    })
  }

  /** Runs `work` only when no browser session holds the lock; otherwise returns "lease_held" without waiting. */
  ifFree<T>(work: () => Promise<T>): Promise<T | "lease_held"> {
    return this.db.connection().execute(async (connection) => {
      const { rows } = await sql<{ locked: boolean }>`select pg_try_advisory_lock(${BROWSER_MUTEX_KEY}) as locked`.execute(connection)
      if (!rows[0]?.locked) return "lease_held" as const
      try {
        return await work()
      } finally {
        await sql`select pg_advisory_unlock(${BROWSER_MUTEX_KEY})`.execute(connection)
      }
    })
  }
}
