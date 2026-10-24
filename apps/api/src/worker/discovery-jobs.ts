import { Inject, Injectable, Logger, type OnApplicationBootstrap } from "@nestjs/common"

import { CandidateScope } from "../db/candidate-scope.js"
import { CLOCK, type Clock } from "../shared/clock.js"

import { TenantDatabase } from "../db/tenant-database.js"
import { DiscoveryPipeline, DISCOVERY_TIME_ZONE } from "../discovery/discovery-pipeline.js"
import { DiscoveryRepository } from "../discovery/discovery.repository.js"
import { evaluationAllowed } from "../discovery/evaluation-allowed.js"
import { EVALUATE_POSTING_QUEUE, EVALUATE_POSTING_QUEUE_OPTIONS } from "../discovery/evaluation-queue.js"
import { PostingEvaluator } from "../discovery/posting-evaluator.js"
import { SpendLedger } from "../spend/spend-ledger.js"
import { JobQueue } from "./job-queue.js"

export const DISCOVERY_DAILY_QUEUE = "discovery.daily"
export { EVALUATE_POSTING_QUEUE } from "../discovery/evaluation-queue.js"
export const SPEND_TICK_QUEUE = "spend.tick"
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
 * slice B/C. Every handler runs in the Operator's scope.
 *
 * EPIC-0006 (contract v1.18.0 "Worker job payloads"): `evaluate.posting`
 * carries `{ postingId, candidateId? }`. Check again always sends
 * `candidateId`; discovery, backfill and spend.tick may omit it (Operator).
 * Before any spend, the worker allows only the Operator (EPIC-0002 D13; threat
 * model TM-01): a job naming an unknown, malformed, revoked, deleting or
 * non-Operator Candidate is dropped with one log line (ids only), no model
 * call and no write. `spend.tick` releases only the Operator's visible waiting
 * rows.
 */
export type EvaluatePostingJob = Readonly<{ postingId: string; candidateId?: string }>


const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i
@Injectable()
export class DiscoveryJobs implements OnApplicationBootstrap {
  private readonly logger = new Logger(DiscoveryJobs.name)

  constructor(
    private readonly queue: JobQueue,
    private readonly pipeline: DiscoveryPipeline,
    private readonly evaluator: PostingEvaluator,
    private readonly ledger: SpendLedger,
    private readonly repository: DiscoveryRepository,
    private readonly tenant: TenantDatabase,
    @Inject(CLOCK) private readonly clock: Clock
  ) {}

  async onApplicationBootstrap(): Promise<void> {
    const { boss } = this.queue
    await boss.createQueue(DISCOVERY_DAILY_QUEUE, { policy: "singleton", retryLimit: 0 })
    await boss.createQueue(EVALUATE_POSTING_QUEUE, EVALUATE_POSTING_QUEUE_OPTIONS)
    await boss.schedule(DISCOVERY_DAILY_QUEUE, DISCOVERY_CRON, null, { tz: DISCOVERY_TIME_ZONE })
    await boss.work(DISCOVERY_DAILY_QUEUE, async () => {
      await this.runDiscovery()
    })
    await boss.work<EvaluatePostingJob>(EVALUATE_POSTING_QUEUE, async (jobs) => {
      for (const job of jobs) await this.evaluateJob(job.data)
    })
    await boss.createQueue(SPEND_TICK_QUEUE, { policy: "singleton", retryLimit: 0 })
    await boss.schedule(SPEND_TICK_QUEUE, SPEND_TICK_CRON, null, { tz: DISCOVERY_TIME_ZONE })
    await boss.work(SPEND_TICK_QUEUE, { batchSize: 1 }, async () => {
      await this.spendTick()
    })
  }

  /**
   * r2: the cost pause clears at 00:00 WAT on the 1st. r4: once it is off
   * (rollover or a raised ceiling), postings saved during the pause are
   * evaluated, each through its own reservation, so evaluating them can pause
   * paid automation again before the month goes over its ceiling.
   */
  /** One `evaluate.posting` job: resolve and check its Candidate before anything that could spend (TM-01). */
  async evaluateJob(data: EvaluatePostingJob): Promise<void> {
    const candidateId = data.candidateId ?? (await this.tenant.operatorId())
    if (typeof data.postingId !== "string" || !UUID.test(data.postingId) || !UUID.test(candidateId)) {
      this.logger.warn(JSON.stringify({ event: "evaluate.posting.dropped", reason: "malformed" }))
      return
    }
    const candidate = await this.repository.candidateIdentity(candidateId)
    if (!evaluationAllowed(candidate)) {
      this.logger.warn(JSON.stringify({ event: "evaluate.posting.dropped", reason: candidate === undefined ? "unknown_candidate" : "not_allowed", postingId: data.postingId, candidateId }))
      return
    }
    await CandidateScope.run(candidateId, () => this.evaluator.evaluate(data.postingId))
  }

  async spendTick(): Promise<number> {
    return this.tenant.asOperator(() => this.releaseWaiting())
  }

  private async releaseWaiting(): Promise<number> {
    if (await this.ledger.rollover()) this.logger.log("Cost pause cleared: a new month started")
    const control = await this.repository.readControl()
    if (control.cost_paused) return 0
    const ids = await this.repository.waitingIds(WAITING_BATCH, this.clock.now())
    for (const postingId of ids) await this.queue.boss.send(EVALUATE_POSTING_QUEUE, { postingId }, { singletonKey: postingId })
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
    for (const postingId of summary.postingIdsToEvaluate) {
      await this.queue.boss.send(EVALUATE_POSTING_QUEUE, { postingId }, { singletonKey: postingId })
    }
    this.logger.log(
      `Discovery: ${summary.sourcesRead} sources read, ${summary.sourcesFailed} failed, ${summary.stored} new, ${summary.alreadyStored} already stored`
    )
  }
}
