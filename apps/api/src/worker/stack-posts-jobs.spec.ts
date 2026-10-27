import { Logger } from "@nestjs/common"
import { afterEach, describe, expect, it, vi } from "vitest"

import type { TenantDatabase } from "../db/tenant-database.js"
import type { Clock } from "../shared/clock.js"
import type { HiringPostsReader } from "../stack-posts/hiring-posts-reader.js"
import type { StackPostsReader } from "../stack-posts/stack-posts-reader.js"
import type { JobQueue } from "./job-queue.js"
import { SCHEDULED_READ_WARN_AFTER_MS, StackPostsJobs } from "./stack-posts-jobs.js"

/**
 * SEC-P3-02 (threat model P3-11): one scheduled run (the Stack posts read, then
 * every Candidate's Hiring read) must finish inside the 6-hour gap between cron
 * ticks. The queue is a singleton, so an overrunning run makes the next tick be
 * skipped silently; the job logs a warning with the elapsed time and the
 * Candidate count instead.
 */
const HOUR = 3_600_000
const START = Date.parse("2026-10-24T01:00:00Z")

function jobs(hiringRunMs: readonly number[]) {
  let now = START
  const clock: Clock = { now: () => new Date(now) }
  const ids = hiringRunMs.map((_, i) => `c${i}`)
  const tenant = {
    asOperator: <T>(work: () => Promise<T>) => work(),
    eachCandidate: async <T>(work: (id: string) => Promise<T>) => {
      const out: T[] = []
      for (const id of ids) out.push(await work(id))
      return out
    },
    candidateIdentity: async () => ({ role: "candidate", state: "active" }),
  } as unknown as TenantDatabase
  const reader = { runRead: async () => ({ outcome: "completed", feedsRead: 0, feedsFailed: 0, postsStored: 0, postsDeleted: 0 }) } as unknown as StackPostsReader
  let call = 0
  const hiringReader = {
    runRead: async () => {
      now += hiringRunMs[call++] ?? 0
      return { outcome: "completed", feedsRead: 0, feedsFailed: 0, postsStored: 0, postsDeleted: 0 }
    },
  } as unknown as HiringPostsReader
  return new StackPostsJobs({} as JobQueue, reader, hiringReader, tenant, clock)
}

afterEach(() => vi.restoreAllMocks())

describe("scheduled read run time (SEC-P3-02)", () => {
  it("the limit is the 6-hour gap between the 02:00, 08:00, 14:00 and 20:00 runs", () => {
    expect(SCHEDULED_READ_WARN_AFTER_MS).toBe(6 * HOUR)
  })

  it("warns once with the elapsed time and the Candidate count when a run passes 6 hours", async () => {
    const warn = vi.spyOn(Logger.prototype, "warn").mockImplementation(() => undefined)
    await jobs([3 * HOUR, 3 * HOUR + 60_000, 0]).runScheduled()
    expect(warn.mock.calls).toEqual([["Stack posts scheduled read took 361 min, over the 360 min limit (Candidates: 3); the next scheduled run may be skipped"]])
  })

  it("does not warn at exactly 6 hours or less", async () => {
    const warn = vi.spyOn(Logger.prototype, "warn").mockImplementation(() => undefined)
    await jobs([2 * HOUR, 4 * HOUR]).runScheduled()
    await jobs([60_000]).runScheduled()
    expect(warn).not.toHaveBeenCalled()
  })

  it("still warns when a Hiring read fails, and never logs anything but the counts", async () => {
    const warn = vi.spyOn(Logger.prototype, "warn").mockImplementation(() => undefined)
    vi.spyOn(Logger.prototype, "error").mockImplementation(() => undefined)
    const job = jobs([7 * HOUR])
    const hiring = (job as unknown as { hiringReader: { runRead: () => Promise<unknown> } }).hiringReader
    const original = hiring.runRead
    hiring.runRead = async () => {
      await original()
      throw new Error("feed https://www.google.com/alerts/feeds/1/2 failed")
    }
    const result = await job.runScheduled()
    expect(result.hiring).toEqual([{ candidateId: "c0", result: "failed" }])
    expect(warn.mock.calls).toEqual([["Stack posts scheduled read took 420 min, over the 360 min limit (Candidates: 1); the next scheduled run may be skipped"]])
  })
})
