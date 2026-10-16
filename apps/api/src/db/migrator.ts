import type { Kysely } from "kysely"
import { Migrator } from "kysely/migration"

import { migrations } from "./migrations/index.js"
import type { Database } from "./schema.js"

export class MigrationFailedError extends Error {
  constructor(
    readonly migrationName: string | undefined,
    cause: unknown
  ) {
    super(`Migration ${migrationName ?? "(unknown)"} failed`, { cause })
    this.name = "MigrationFailedError"
  }
}

/** Applies every pending migration in one run. Returns the names applied. */
export async function migrateToLatest(db: Kysely<Database>): Promise<string[]> {
  const migrator = new Migrator({
    db,
    provider: { getMigrations: async () => migrations },
  })
  const { error, results = [] } = await migrator.migrateToLatest()
  if (error) {
    const failed = results.find((result) => result.status === "Error")
    throw new MigrationFailedError(failed?.migrationName, error)
  }
  return results.map((result) => result.migrationName)
}
