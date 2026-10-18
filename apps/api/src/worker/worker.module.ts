import { type DynamicModule, Module } from "@nestjs/common"

import { JobQueue, WORKER_CONFIG } from "./job-queue.js"
import { WorkerHeartbeat } from "./worker-heartbeat.js"
import type { WorkerConfig } from "./worker.config.js"

/** The `worker` process: queued and scheduled jobs (none in slice 1). */
@Module({})
export class WorkerModule {
  static forRoot(config: WorkerConfig): DynamicModule {
    return {
      module: WorkerModule,
      // JobQueue first: Nest runs bootstrap hooks in order, so the heartbeat starts after pg-boss.
      providers: [{ provide: WORKER_CONFIG, useValue: config }, JobQueue, WorkerHeartbeat],
      exports: [JobQueue],
    }
  }
}
