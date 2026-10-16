import { PostgreSqlContainer, type StartedPostgreSqlContainer } from "@testcontainers/postgresql"
import { type Kysely, sql } from "kysely"

import { createDatabase } from "../../src/db/create-database.js"
import { migrateToLatest } from "../../src/db/migrator.js"
import type { Database } from "../../src/db/schema.js"

const POSTGRES_IMAGE = "postgres:17-alpine"

export type TestDatabase = Readonly<{
  container: StartedPostgreSqlContainer
  url: string
  db: Kysely<Database>
  truncateAll(): Promise<void>
  stop(): Promise<void>
}>

/** A fresh Postgres 17 container with every migration applied. One per test file. */
export async function startMigratedDatabase(): Promise<TestDatabase> {
  const container = await new PostgreSqlContainer(POSTGRES_IMAGE).start()
  const url = container.getConnectionUri()
  const db = createDatabase(url)
  await migrateToLatest(db)
  return {
    container,
    url,
    db,
    truncateAll: async () => {
      await sql`truncate dashboard_session, sign_in_attempt`.execute(db)
    },
    stop: async () => {
      await db.destroy()
      await container.stop()
    },
  }
}
