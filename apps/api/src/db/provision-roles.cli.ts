import { createDatabase } from "./create-database.js"
import { provisionDatabaseRoles } from "./database-roles.js"

/**
 * One-time bootstrap, run with the superuser the Postgres image creates (SEC-001).
 * Creates the owner and runtime roles. Values come from the environment only.
 */
const required = [
  "ADMIN_DATABASE_URL",
  "POSTGRES_DB",
  "DB_OWNER_ROLE",
  "DB_OWNER_PASSWORD",
  "DB_RUNTIME_ROLE",
  "DB_RUNTIME_PASSWORD",
] as const
const missing = required.filter((key) => !process.env[key])
if (missing.length > 0) {
  process.stderr.write(`Missing environment variables: ${missing.join(", ")}\n`)
  process.exit(1)
}
const env = process.env as Record<(typeof required)[number], string>

const admin = createDatabase(env.ADMIN_DATABASE_URL)
try {
  await provisionDatabaseRoles(admin, {
    database: env.POSTGRES_DB,
    owner: { name: env.DB_OWNER_ROLE, password: env.DB_OWNER_PASSWORD },
    runtime: { name: env.DB_RUNTIME_ROLE, password: env.DB_RUNTIME_PASSWORD },
  })
  process.stdout.write("Database roles provisioned\n")
} catch (error) {
  process.stderr.write(`${error instanceof Error ? error.message : "Provisioning failed"}\n`)
  process.exitCode = 1
} finally {
  await admin.destroy()
}
