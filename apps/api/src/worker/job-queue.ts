import { Inject, Injectable, Logger, type OnApplicationBootstrap, type OnApplicationShutdown } from "@nestjs/common"
import { PgBoss } from "pg-boss"

export const WORKER_CONFIG = Symbol("WORKER_CONFIG")

/**
 * Owns the pg-boss instance in the worker process. Slice 1 registers no jobs;
 * later slices add queues through this class.
 */
@Injectable()
export class JobQueue implements OnApplicationBootstrap, OnApplicationShutdown {
  private readonly logger = new Logger(JobQueue.name)
  readonly boss: PgBoss

  constructor(@Inject(WORKER_CONFIG) config: { databaseUrl: string }) {
    this.boss = new PgBoss(config.databaseUrl)
    this.boss.on("error", (error: Error) => this.logger.error(`pg-boss: ${error.message}`))
  }

  async onApplicationBootstrap(): Promise<void> {
    await this.boss.start()
    this.logger.log("pg-boss started")
  }

  async onApplicationShutdown(): Promise<void> {
    await this.boss.stop({ graceful: true })
  }
}
