import { Injectable, Logger, type OnApplicationBootstrap } from "@nestjs/common"

import { TenantDatabase } from "../db/tenant-database.js"
import { type ReadRunResult, StackPostsReader } from "../stack-posts/stack-posts-reader.js"
import { JobQueue, sharedQueue } from "./job-queue.js"

export const STACK_POSTS_READ_QUEUE = "stack-posts.read"
/** D-E5-8: 02:00, 08:00, 14:00 and 20:00 WAT. The 20:00 run precedes the 21:00 summary. */
export const STACK_POSTS_READ_CRON = "0 2,8,14,20 * * *"
export const STACK_POSTS_TIME_ZONE = "Africa/Lagos"

/**
 * Registers the scheduled feed read. Singleton with retries off, so a failed
 * run never re-runs early (AC 4.7); a fixed cron, so registering a feed or a
 * worker restart never shifts the times (AC 4.5). The handler checks the
 * global pause and the verification itself and records a skipped run.
 *
 * EPIC-0002 A1: runs in the Operator's scope, like the other worker jobs
 * until invitees can register feeds (slice C); then it reads each Candidate's
 * feeds in their own scope.
 */
@Injectable()
export class StackPostsJobs implements OnApplicationBootstrap {
  private readonly logger = new Logger(StackPostsJobs.name)

  constructor(
    private readonly queue: JobQueue,
    private readonly reader: StackPostsReader,
    private readonly tenant: TenantDatabase
  ) {}

  async onApplicationBootstrap(): Promise<void> {
    const queue = sharedQueue(STACK_POSTS_READ_QUEUE)
    await this.queue.createQueue(queue, { policy: "singleton", retryLimit: 0 })
    await this.queue.schedule(queue, STACK_POSTS_READ_CRON, { tz: STACK_POSTS_TIME_ZONE })
    await this.queue.workShared(queue, { batchSize: 1 }, async () => {
      await this.runRead()
    })
  }

  async runRead(): Promise<ReadRunResult> {
    try {
      return await this.tenant.asOperator(() => this.reader.runRead())
    } catch (error) {
      this.logger.error(`Stack posts read failed: ${error instanceof Error ? error.name : "unknown"}`)
      throw error
    }
  }
}
