import { Inject, Injectable, Logger } from "@nestjs/common"
import { maskAlertFeedUrl } from "@eve/contracts"

import { CLOCK, type Clock } from "../shared/clock.js"
import { ALERT_FEED_HTTP } from "./alert-feed-http.provider.js"
import { AlertFeedError, type AlertFeedHttp } from "./alert-feed-http.js"
import { NotAFeedError, parseAlertFeed } from "./alert-feed-parser.js"
import { toStackPosts } from "./stack-post-builder.js"
import { StackPostsRepository } from "./stack-posts.repository.js"

export type ReadRunResult = Readonly<{
  outcome: "completed" | "skipped_global_pause" | "skipped_unverified"
  feedsRead: number
  feedsFailed: number
  postsStored: number
  postsDeleted: number
}>

/**
 * One scheduled read run (architecture "Scheduled read flow"): pause and
 * verification checks, then every feed in turn with its own try/catch, then
 * retention. Reads the global pause only, never the cost pause (AC 6.5, 6.6).
 * Logs carry the feed id and mask, never the URL (AC 7.4).
 */
@Injectable()
export class StackPostsReader {
  private readonly logger = new Logger(StackPostsReader.name)

  constructor(
    private readonly repository: StackPostsRepository,
    @Inject(ALERT_FEED_HTTP) private readonly http: AlertFeedHttp,
    @Inject(CLOCK) private readonly clock: Clock
  ) {}

  async runRead(): Promise<ReadRunResult> {
    const runId = await this.repository.startRun(this.clock.now())
    const skip = async (outcome: "skipped_global_pause" | "skipped_unverified"): Promise<ReadRunResult> => {
      await this.repository.finishRun(runId, this.clock.now(), outcome)
      this.logger.log(`Stack posts read skipped: ${outcome}`)
      return { outcome, feedsRead: 0, feedsFailed: 0, postsStored: 0, postsDeleted: 0 }
    }
    if (await this.repository.globalPaused()) return skip("skipped_global_pause")
    if (!(await this.repository.verification())) return skip("skipped_unverified")

    const feeds = await this.repository.feeds()
    const criteria = await this.repository.criteria()
    let feedsRead = 0
    let feedsFailed = 0
    let postsStored = 0
    for (const feed of feeds) {
      const name = `Alert feed ${feed.id} (${maskAlertFeedUrl(feed.url)})`
      try {
        const body = await this.http.get(feed.url, { retries: true, stillWanted: () => this.repository.feedExists(feed.id) })
        if (body === null) continue
        let posts
        try {
          posts = toStackPosts(parseAlertFeed(body), criteria, this.clock.now())
        } catch (error) {
          if (error instanceof NotAFeedError) throw new AlertFeedError("not_a_feed")
          throw error
        }
        const stored = await this.repository.recordRead(feed.id, posts, this.clock.now())
        if (stored === null) continue
        feedsRead += 1
        postsStored += stored
      } catch (error) {
        if (error instanceof AlertFeedError && error.reason !== "url_not_allowed") {
          feedsFailed += 1
          await this.repository.recordFailure(feed.id, error.reason, this.clock.now())
          this.logger.warn(`${name} read failed: ${error.reason}`)
        } else {
          feedsFailed += 1
          await this.repository.recordFailure(feed.id, "unexpected_response", this.clock.now()).catch(() => undefined)
          this.logger.error(`${name} read failed: ${error instanceof Error ? error.name : "unknown"}`)
        }
      }
    }
    const postsDeleted = await this.repository.applyRetention(this.clock.now())
    const counts = { feedsRead, feedsFailed, postsStored, postsDeleted }
    await this.repository.finishRun(runId, this.clock.now(), "completed", counts)
    this.logger.log(`Stack posts read: ${feedsRead} feeds read, ${feedsFailed} failed, ${postsStored} new, ${postsDeleted} deleted`)
    return { outcome: "completed", ...counts }
  }
}
