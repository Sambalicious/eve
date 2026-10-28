import { Inject, Injectable, Logger, type OnApplicationBootstrap } from "@nestjs/common"

import { TenantDatabase } from "../db/tenant-database.js"
import { CLOCK, type Clock } from "../shared/clock.js"
import { type HiringReadRunResult, HiringPostsReader } from "../stack-posts/hiring-posts-reader.js"
import { type ReadRunResult, StackPostsReader, safeErrorSummary } from "../stack-posts/stack-posts-reader.js"
import { JobQueue, sharedQueue } from "./job-queue.js"

export const STACK_POSTS_READ_QUEUE = "stack-posts.read"
/** D-E5-8: 02:00, 08:00, 14:00 and 20:00 WAT. The 20:00 run precedes the 21:00 summary. */
export const STACK_POSTS_READ_CRON = "0 2,8,14,20 * * *"
export const STACK_POSTS_TIME_ZONE = "Africa/Lagos"
/**
 * SEC-P3-02 (threat model P3-11): one scheduled run must finish within the 6-hour
 * gap between cron ticks. The queue is a singleton, so a longer run makes the
 * next tick be skipped with no other signal; the run logs a warning instead.
 * The sequential per-Candidate loop fits about 85 Candidates with 10 failing
 * feeds each (api-contract.r1.md "Backend risks").
 */
export const SCHEDULED_READ_WARN_AFTER_MS = 6 * 60 * 60 * 1000

/** One Candidate's Hiring read in a scheduled run. */
export type HiringRunEntry = Readonly<{ candidateId: string; result: HiringReadRunResult | "not_active" | "failed" }>

/**
 * Registers the scheduled feed read. Singleton with retries off, so a failed
 * run never re-runs early (AC 4.7); a fixed cron, so registering a feed or a
 * worker restart never shifts the times (AC 4.5). The handler checks the
 * global pause and the verification itself and records a skipped run.
 *
 * EPIC-0002 A1: the Stack posts read runs in the Operator's scope, like the
 * other worker jobs until invitees can register feeds (slice C).
 *
 * EPIC-0007 Phase 3 (api-contract.r1.md "Scheduled read", threat model P3-14):
 * then, in its own try/catch, the Hiring read runs once for each active
 * Candidate, in that Candidate's own scope, one after another, each with its
 * own try/catch. Each run is gated by that Candidate's own record.
 */
@Injectable()
export class StackPostsJobs implements OnApplicationBootstrap {
  private readonly logger = new Logger(StackPostsJobs.name)

  constructor(
    private readonly queue: JobQueue,
    private readonly reader: StackPostsReader,
    private readonly hiringReader: HiringPostsReader,
    private readonly tenant: TenantDatabase,
    @Inject(CLOCK) private readonly clock: Clock
  ) {}

  async onApplicationBootstrap(): Promise<void> {
    const queue = sharedQueue(STACK_POSTS_READ_QUEUE)
    await this.queue.createQueue(queue, { policy: "singleton", retryLimit: 0 })
    await this.queue.schedule(queue, STACK_POSTS_READ_CRON, { tz: STACK_POSTS_TIME_ZONE })
    await this.queue.workShared(queue, { batchSize: 1 }, async () => {
      await this.runScheduled()
    })
  }

  /** One scheduled run: the Stack posts read, then the Hiring reads. Neither stops the other (HAF Outline "A failure in the Stack posts read…"). */
  async runScheduled(): Promise<Readonly<{ stack: ReadRunResult | null; hiring: readonly HiringRunEntry[] }>> {
    const startedAt = this.clock.now().getTime()
    let stack: ReadRunResult | null = null
    let stackError: unknown = null
    try {
      stack = await this.runRead()
    } catch (error) {
      stackError = error
    }
    let hiring: readonly HiringRunEntry[] = []
    try {
      hiring = await this.runHiringReads()
    } catch (error) {
      this.logger.error(`Hiring posts reads failed: ${safeErrorSummary(error)}`)
    }
    this.warnIfOverrun(startedAt, hiring.length)
    if (stackError !== null) throw stackError
    return { stack, hiring }
  }

  /** SEC-P3-02: elapsed minutes and the Candidate count only; no Candidate id, feed or URL. */
  private warnIfOverrun(startedAt: number, candidates: number): void {
    const elapsed = this.clock.now().getTime() - startedAt
    if (elapsed <= SCHEDULED_READ_WARN_AFTER_MS) return
    const minutes = (ms: number) => Math.floor(ms / 60_000)
    this.logger.warn(
      `Stack posts scheduled read took ${minutes(elapsed)} min, over the ${minutes(SCHEDULED_READ_WARN_AFTER_MS)} min limit (Candidates: ${candidates}); the next scheduled run may be skipped`
    )
  }

  async runRead(): Promise<ReadRunResult> {
    try {
      return await this.tenant.asOperator(() => this.reader.runRead())
    } catch (error) {
      this.logger.error(`Stack posts read failed: ${error instanceof Error ? error.name : "unknown"}`)
      throw error
    }
  }

  /**
   * P3-14: every Candidate id from the identity table, sequentially. A Candidate
   * whose state is not `active` is skipped with no run row and no request. Each
   * Candidate's run is its own scope and its own try/catch; nothing carries from
   * one Candidate to the next.
   */
  async runHiringReads(): Promise<HiringRunEntry[]> {
    const results = await this.tenant.eachCandidate(async (candidateId): Promise<HiringRunEntry> => {
      try {
        const identity = await this.tenant.candidateIdentity(candidateId)
        if (identity?.state !== "active") return { candidateId, result: "not_active" }
        return { candidateId, result: await this.hiringReader.runRead() }
      } catch (error) {
        this.logger.error(`Hiring posts read for Candidate ${candidateId} failed: ${safeErrorSummary(error)}`)
        return { candidateId, result: "failed" }
      }
    })
    return results
  }
}
