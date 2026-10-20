import { Injectable, Logger, type OnApplicationBootstrap } from "@nestjs/common"

import type { PrepareSamplesResult } from "@job-assistant/contracts"

import { SampleService } from "../submission/sample.service.js"
import { type DailyRunSummary, SubmissionService } from "../submission/submission.service.js"
import { JobQueue } from "./job-queue.js"

export const SUBMISSION_DAILY_QUEUE = "submission.daily"
/** 09:00 every day, Africa/Lagos: after the 08:00 discovery run. Each attempt re-checks gate, pause and cap. */
export const SUBMISSION_CRON = "0 9 * * *"

/**
 * The submission job (architecture r1: queue concurrency 1, retries off). The
 * singleton policy keeps one run active; `retryLimit: 0` means a failed run is
 * never retried, so nothing is clicked twice. The handler refuses before the
 * Activation Gate passes and while automatic submission is off, so the
 * schedule is harmless in every real environment until the Candidate acts.
 */
@Injectable()
export class SubmissionJobs implements OnApplicationBootstrap {
  private readonly logger = new Logger(SubmissionJobs.name)

  constructor(
    private readonly queue: JobQueue,
    private readonly submissions: SubmissionService,
    private readonly samples: SampleService
  ) {}

  async onApplicationBootstrap(): Promise<void> {
    const { boss } = this.queue
    await boss.createQueue(SUBMISSION_DAILY_QUEUE, { policy: "singleton", retryLimit: 0 })
    await boss.schedule(SUBMISSION_DAILY_QUEUE, SUBMISSION_CRON, null, { tz: "Africa/Lagos" })
    await boss.work(SUBMISSION_DAILY_QUEUE, { batchSize: 1 }, async () => {
      await this.runSamples()
      await this.runSubmissions()
    })
  }

  /**
   * Before the gate passes: prepares the samples the five still need, then
   * reads (never fills) each new sample's form so its review lists every
   * planned answer. A no-op after the gate, while paused, or without an
   * approved Career Profile; without a browser the forms stay unread.
   */
  async runSamples(): Promise<{ prepared: PrepareSamplesResult; formsRead: number }> {
    const prepared = await this.samples.prepare()
    let formsRead = 0
    for (const id of await this.samples.awaitingWithoutFormRead()) {
      const result = await this.submissions.readForm(id).catch(() => "failed" as const)
      if (result === "read") formsRead += 1
      if (result === "paused" || result === "browser_unavailable") break
    }
    this.logger.log(`Samples: ${prepared.created} prepared (stopped by ${prepared.stoppedBy ?? "nothing"}), ${formsRead} forms read`)
    return { prepared, formsRead }
  }

  async runSubmissions(): Promise<DailyRunSummary> {
    const summary = await this.submissions.runDaily()
    this.logger.log(`Submission run: ${summary.submitted} submitted, ${summary.carriedOver} carried over, stopped by ${summary.stoppedBy ?? "nothing"}`)
    return summary
  }
}
