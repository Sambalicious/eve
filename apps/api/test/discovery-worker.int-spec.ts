import type { INestApplicationContext } from "@nestjs/common"
import { Test } from "@nestjs/testing"
import { sql } from "kysely"
import { setupServer } from "msw/node"
import { afterAll, beforeAll, describe, expect, it } from "vitest"

import { anthropicConfig } from "../src/config/env.js"
import { CLOCK } from "../src/shared/clock.js"
import { DISCOVERY_CRON, DISCOVERY_DAILY_QUEUE, DiscoveryJobs, EVALUATE_POSTING_QUEUE } from "../src/worker/discovery-jobs.js"
import { WorkerHeartbeat } from "../src/worker/worker-heartbeat.js"
import { WorkerModule } from "../src/worker/worker.module.js"
import { type TestDatabase, startMigratedDatabase } from "./support/postgres.js"
import { TestClock } from "./support/test-clock.js"

let database: TestDatabase
let worker: INestApplicationContext
const outbound: string[] = []
const server = setupServer()
const clock = new TestClock("2026-10-20T07:00:00.000Z")

beforeAll(async () => {
  server.listen({ onUnhandledFrame: "bypass" })
  server.events.on("request:start", ({ request }) => {
    if (!["127.0.0.1", "localhost"].includes(new URL(request.url).hostname)) outbound.push(request.url)
  })
  database = await startMigratedDatabase()
  const moduleRef = await Test.createTestingModule({
    imports: [WorkerModule.forRoot({ databaseUrl: database.url, anthropic: anthropicConfig(undefined, "claude-haiku-5-5") })],
  })
    .overrideProvider(WorkerHeartbeat)
    .useValue({ onApplicationBootstrap: () => undefined, onApplicationShutdown: () => undefined })
    .overrideProvider(CLOCK)
    .useValue(clock)
    .compile()
  worker = moduleRef
  await worker.init()
})

afterAll(async () => {
  await worker?.close()
  server.close()
  await database?.stop()
})

describe("worker discovery jobs (AC 3.1, 3.2)", () => {
  it("boots as the runtime role and schedules discovery.daily at 08:00 Africa/Lagos with the singleton policy", async () => {
    const schedule = await sql<{ name: string; cron: string; timezone: string }>`
      select name, cron, timezone from pgboss.schedule where name = ${DISCOVERY_DAILY_QUEUE}`.execute(database.db)
    expect(schedule.rows).toEqual([{ name: DISCOVERY_DAILY_QUEUE, cron: DISCOVERY_CRON, timezone: "Africa/Lagos" }])
    const queues = await sql<{ name: string; policy: string }>`
      select name, policy from pgboss.queue where name in (${DISCOVERY_DAILY_QUEUE}, ${EVALUATE_POSTING_QUEUE}) order by name`.execute(database.db)
    expect(queues.rows).toEqual([
      { name: DISCOVERY_DAILY_QUEUE, policy: "singleton" },
      { name: EVALUATE_POSTING_QUEUE, policy: "standard" },
    ])
  })

  it("the scheduled handler reads no board until the employer list is approved", async () => {
    outbound.length = 0
    await worker.get(DiscoveryJobs).runDiscovery()
    expect(outbound).toEqual([])
    expect(await database.db.selectFrom("job_posting").select("id").execute()).toEqual([])
  })
})
