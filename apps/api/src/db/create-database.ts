import { Logger } from "@nestjs/common"
import { Kysely, PostgresDialect } from "kysely"
import pg from "pg"

import type { Database } from "./schema.js"

const logger = new Logger("DatabasePool")

/**
 * A Kysely instance over a pg pool. An idle pooled connection can be ended by
 * the server at any time (restart, failover, admin terminate: FATAL 57P01).
 * pg-pool then emits `error` on the pool, and an EventEmitter `error` with no
 * listener is thrown as an uncaught exception, which would crash the api or
 * worker. The pool has already discarded that client, so the next query opens
 * a new connection; the event is logged by code only and otherwise ignored.
 */
export function createDatabase(connectionString: string): Kysely<Database> {
  const pool = new pg.Pool({ connectionString, max: 10 })
  pool.on("error", (error: Error & { code?: string }) => {
    logger.warn(`Idle database connection closed: ${error.code ?? error.name}`)
  })
  return new Kysely<Database>({ dialect: new PostgresDialect({ pool }) })
}
