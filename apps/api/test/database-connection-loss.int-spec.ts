import type { INestApplication } from "@nestjs/common"
import { type Kysely, sql } from "kysely"
import { afterAll, beforeAll, describe, expect, it } from "vitest"

import { createDatabase } from "../src/db/create-database.js"
import { JobQueue } from "../src/worker/job-queue.js"
import { Browser } from "./support/browser.js"
import { FakeGoogle } from "./support/fake-google.js"
import { type TestDatabase, startMigratedDatabase } from "./support/postgres.js"
import { signInCandidate } from "./support/signed-in.js"
import { TEST_CLIENT_ID, TEST_CLIENT_SECRET, createTestApp } from "./support/test-app.js"
import { TestClock } from "./support/test-clock.js"

let database: TestDatabase
let admin: Kysely<unknown>

beforeAll(async () => {
  database = await startMigratedDatabase()
  admin = createDatabase(database.adminUrl) as unknown as Kysely<unknown>
})

afterAll(async () => {
  await admin?.destroy()
  await database?.stop()
})

/** What Postgres does to every session on shutdown or restart: FATAL 57P01 on idle connections. */
async function terminateRuntimeConnections(): Promise<number> {
  const result = await sql<{ pid: number }>`
    select pg_terminate_backend(pid) as pid from pg_stat_activity
    where usename = ${database.roles.runtime.name} and datname = ${database.roles.database}`.execute(admin)
  return result.rows.length
}

/** Collects uncaught exceptions while `work` runs, then lets pending socket events settle. */
async function uncaughtDuring(work: () => Promise<void>): Promise<string[]> {
  const seen: string[] = []
  const record = (error: Error & { code?: string }) => void seen.push(`${error.code ?? error.name}`)
  process.on("uncaughtException", record)
  try {
    await work()
    await waitForNoConnectionsFrom(database.roles.runtime.name, "terminated")
  } finally {
    process.off("uncaughtException", record)
  }
  return seen
}

/** Polls until the terminated backends are gone, so their FATAL message has reached the client. */
async function waitForNoConnectionsFrom(role: string, label: string): Promise<void> {
  for (let attempt = 0; attempt < 50; attempt++) {
    const { rows } = await sql<{ n: string }>`select count(*)::text as n from pg_stat_activity where usename = ${role} and state is not null and datname = ${database.roles.database}`.execute(admin)
    if (rows[0]?.n === "0") return
    await new Promise((resolve) => setTimeout(resolve, 20))
  }
  throw new Error(`${label} connections of ${role} did not go away`)
}

// A database restart ends every pooled connection. That must not crash the api or worker.
describe("losing database connections", () => {
  it("an idle pooled connection ended by the server is not an uncaught exception, and the pool recovers", async () => {
    const db = createDatabase(database.url)
    try {
      await sql`select 1`.execute(db)
      const seen = await uncaughtDuring(async () => {
        expect(await terminateRuntimeConnections()).toBe(1)
      })
      expect(seen).toEqual([])
      const { rows } = await sql<{ one: number }>`select 1 as one`.execute(db)
      expect(rows[0]?.one).toBe(1)
    } finally {
      await db.destroy()
    }
  })

  it("the running api keeps serving after its database connections are ended", async () => {
    const google = await FakeGoogle.create(TEST_CLIENT_ID, TEST_CLIENT_SECRET)
    google.listen()
    const app: INestApplication = await createTestApp({ databaseUrl: database.url, clock: new TestClock(new Date()) })
    try {
      const browser = new Browser(app, google)
      const candidate = await signInCandidate(browser)
      const seen = await uncaughtDuring(async () => {
        expect(await terminateRuntimeConnections()).toBeGreaterThan(0)
      })
      expect(seen).toEqual([])
      await candidate.get("/v1/session").expect(200)
      await browser.http().get("/v1/health").expect(200)
    } finally {
      await app.close()
      google.close()
    }
  })

  it("the worker's job queue survives its connections being ended and keeps working", async () => {
    const queue = new JobQueue({ databaseUrl: database.url })
    await queue.onApplicationBootstrap()
    try {
      await queue.boss.createQueue("connection-loss-probe")
      const seen = await uncaughtDuring(async () => {
        expect(await terminateRuntimeConnections()).toBeGreaterThan(0)
      })
      expect(seen).toEqual([])
      const id = await queue.boss.send("connection-loss-probe", {})
      const [job] = await queue.boss.fetch("connection-loss-probe")
      expect(job?.id).toBe(id)
    } finally {
      await queue.onApplicationShutdown()
    }
  })
})
