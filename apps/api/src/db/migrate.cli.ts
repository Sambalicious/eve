import { createDatabase } from "./create-database.js"
import { migrateToLatest } from "./migrator.js"

const databaseUrl = process.env.DATABASE_URL
if (!databaseUrl) {
  process.stderr.write("DATABASE_URL is required\n")
  process.exit(1)
}

const db = createDatabase(databaseUrl)
try {
  const applied = await migrateToLatest(db)
  process.stdout.write(
    applied.length > 0
      ? `Applied migrations: ${applied.join(", ")}\n`
      : "No pending migrations\n"
  )
} catch (error) {
  process.stderr.write(`${error instanceof Error ? error.message : "Migration failed"}\n`)
  process.exitCode = 1
} finally {
  await db.destroy()
}
