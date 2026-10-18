import { Logger } from "@nestjs/common"
import { Kysely, PostgresDialect } from "kysely"
import pg from "pg"

import type { Database } from "./schema.js"

const logger = new Logger("DatabasePool")

/**
 * A Kysely instance over a pg pool. The server can end any pooled connection at
 * any time (restart, failover, admin terminate: FATAL 57P01), and pg reports it
 * as an `error` event. An EventEmitter `error` with no listener is thrown as an
 * uncaught exception, which would crash the api or worker. Two listeners cover it:
 * - on the pool, for idle clients (pg-pool forwards their errors and discards them);
 * - on every client when it connects (QA-O8), for a client checked out by a query or
 *   transaction, which pg-pool does not listen to. The query in flight rejects with
 *   the same error, so the caller still sees the failure; the pool drops the broken
 *   client on release.
 * Both log the code only, never the message.
 */
export function createDatabase(connectionString: string): Kysely<Database> {
  const pool = new pg.Pool({ connectionString, max: 10 })
  pool.on("error", (error: Error & { code?: string }) => {
    logger.warn(`Idle database connection closed: ${error.code ?? error.name}`)
  })
  pool.on("connect", (client) => {
    client.on("error", (error: Error & { code?: string }) => {
      logger.warn(`Database connection closed while in use: ${error.code ?? error.name}`)
    })
  })
  return new Kysely<Database>({ dialect: new PostgresDialect({ pool }) })
}
