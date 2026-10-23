import { Injectable, Logger, type OnApplicationBootstrap } from "@nestjs/common"

import { CandidateScope } from "../db/candidate-scope.js"
import { TenantDatabase } from "../db/tenant-database.js"
import { DiscoveryPipeline, DISCOVERY_TIME_ZONE } from "../discovery/discovery-pipeline.js"
import { DiscoveryRepository } from "../discovery/discovery.repository.js"
import { PostingEvaluator } from "../discovery/posting-evaluator.js"
import { SpendLedger } from "../spend/spend-ledger.js"
import { CandidateJobRunner } from "./candidate-job-runner.js"
import { JobQueue, candidateQueue, sharedQueue } from "./job-queue.js"

export const DISCOVERY_DAILY_QUEUE = "discovery.daily"
export const EVALUATE_POSTING_QUEUE = "evaluate.posting"
export const SPEND_TICK_QUEUE = "spend.tick"
/** Shared schedules: each handler reads the Operator from the identity table (Operator-only until B/C/D). */
const DISCOVERY_DAILY = sharedQueue(DISCOVERY_DAILY_QUEUE)
const SPEND_TICK = sharedQueue(SPEND_TICK_QUEUE)
/** EPIC-0002 A2: a Candidate queue. Jobs queued before A2 carry only `postingId`, and all are the Operator's. */
export const EVALUATE_POSTING = candidateQueue<{ postingId: string }>(EVALUATE_POSTING_QUEUE, { legacyMissingIsOperator: true })
/** Every minute: the 00:00 WAT cost-pause rollover and releasing postings saved during a cost pause. */
export const SPEND_TICK_CRON = "* * * * *"
/** Postings released per tick; each still reserves its own cost, so the ceiling holds. */
const WAITING_BATCH = 50
/** 08:00 every day, Africa/Lagos (AC 3.1). */
export const DISCOVERY_CRON = "0 8 * * *"

/**
 * Registers the discovery jobs in the worker. `discovery.daily` uses the
 * singleton policy, so at most one run is active at a time. The schedule is
 * always registered; the handler itself checks the global pause and the
 * employer-list approval, so the run is a no-op until the Candidate approves
 * (AC 3.2) and resumes on its own once they do.
 *
 * EPIC-0002 A1 (architecture r2, Worker job scoping): Operator only until
 * slice B/C. Every handler runs in the Operator's scope. A2: `evaluate.posting`
 * is a Candidate queue (payload `{ postingId, candidateId }`, the Operator's ID
 * until B) run by CandidateJobRunner.
 */
@Injectable()
export class DiscoveryJobs implements OnApplicationBootstrap {
  private readonly logger = new Logger(DiscoveryJobs.name)

  constructor(
    private readonly queue: JobQueue,
    private readonly runner: CandidateJobRunner,
    private readonly pipeline: DiscoveryPipeline,
    private readonly evaluator: PostingEvaluator,
    private readonly ledger: SpendLedger,
    private readonly repository: DiscoveryRepository,
    private readonly tenant: TenantDatabase
  ) {}

  async onApplicationBootstrap(): Promise<void> {
    const { queue } = this
    await queue.createQueue(DISCOVERY_DAILY, { policy: "singleton", retryLimit: 0 })
    await queue.createQueue(EVALUATE_POSTING, { policy: "standard", retryLimit: 2, retryDelay: 60, retryBackoff: true })
    await queue.schedule(DISCOVERY_DAILY, DISCOVERY_CRON, { tz: DISCOVERY_TIME_ZONE })
    await queue.workShared(DISCOVERY_DAILY, {}, async () => {
      await this.runDiscovery()
    })
    await this.runner.work(EVALUATE_POSTING, {}, async (_candidateId, data) => {
      await this.evaluator.evaluate(data.postingId)
    })
    await queue.createQueue(SPEND_TICK, { policy: "singleton", retryLimit: 0 })
    await queue.schedule(SPEND_TICK, SPEND_TICK_CRON, { tz: DISCOVERY_TIME_ZONE })
    await queue.workShared(SPEND_TICK, { batchSize: 1 }, async () => {
      await this.spendTick()
    })
  }

  /**
   * r2: the cost pause clears at 00:00 WAT on the 1st. r4: once it is off
   * (rollover or a raised ceiling), postings saved during the pause are
   * evaluated, each through its own reservation, so evaluating them can pause
   * paid automation again before the month goes over its ceiling.
   */
  async spendTick(): Promise<number> {
    return this.tenant.asOperator(() => this.releaseWaiting())
  }

  private async releaseWaiting(): Promise<number> {
    if (await this.ledger.rollover()) this.logger.log("Cost pause cleared: a new month started")
    const control = await this.repository.readControl()
    if (control.cost_paused) return 0
    const ids = await this.repository.waitingIds(WAITING_BATCH)
    const candidateId = CandidateScope.require()
    for (const postingId of ids) await this.queue.sendForCandidate(EVALUATE_POSTING, candidateId, { postingId }, { singletonKey: postingId })
    return ids.length
  }

  async runDiscovery(): Promise<void> {
    await this.tenant.asOperator(() => this.discover())
  }

  private async discover(): Promise<void> {
    const summary = await this.pipeline.runDaily()
    if (!summary.started) {
      this.logger.log(`Discovery not started: ${summary.reason}`)
      return
    }
    const candidateId = CandidateScope.require()
    for (const postingId of summary.postingIdsToEvaluate) {
      await this.queue.sendForCandidate(EVALUATE_POSTING, candidateId, { postingId }, { singletonKey: postingId })
    }
    this.logger.log(
      `Discovery: ${summary.sourcesRead} sources read, ${summary.sourcesFailed} failed, ${summary.stored} new, ${summary.alreadyStored} already stored`
    )
  }
}
