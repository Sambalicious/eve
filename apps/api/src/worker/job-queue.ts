import { Inject, Injectable, Logger, type OnApplicationBootstrap, type OnApplicationShutdown } from "@nestjs/common"
import type { ConvertedFeature } from "@eve/contracts"
import { type Job, PgBoss, type Queue, type ScheduleOptions, type SendOptions, type WorkOptions } from "pg-boss"

import { assertCandidateId } from "../db/candidate-scope.js"

export const WORKER_CONFIG = Symbol("WORKER_CONFIG")

declare const sharedBrand: unique symbol
declare const candidateBrand: unique symbol

/**
 * A queue whose jobs act for no Candidate (architecture r1/r4, Worker job
 * scoping): schedules, installation jobs and system sweeps. Handlers that touch
 * Candidate data open each Candidate's scope themselves (identity table, then
 * `forCandidate`), as the Operator-only fan-outs do until their slices.
 */
export type SharedQueue = Readonly<{ name: string; kind: "shared"; [sharedBrand]: true }>

export type CandidateQueueOptions = Readonly<{
  /** Payloads queued before the job carried `candidateId` belong to the Operator (submission.sample before 0010). */
  legacyMissingIsOperator?: boolean
  /** Refuses non-Operator jobs until this feature's converting slice (architecture r3 "Fail closed before conversion"). */
  operatorOnlyUntil?: ConvertedFeature
}>

/** A queue whose every job acts for one Candidate, named by `candidateId` in its payload. `T` is the payload without it. */
export type CandidateQueue<T extends object> = Readonly<{ name: string; kind: "candidate"; options: CandidateQueueOptions; [candidateBrand]: T }>

export const sharedQueue = (name: string): SharedQueue => ({ name, kind: "shared" }) as SharedQueue
export const candidateQueue = <T extends object>(name: string, options: CandidateQueueOptions = {}): CandidateQueue<T> => ({ name, kind: "candidate", options }) as CandidateQueue<T>

/** The payload a Candidate job carries on the wire. */
export type CandidateJobData<T extends object> = T & { candidateId: string }

/** Registers a Candidate handler on the pg-boss instance behind a JobQueue. */
export type CandidateWorkerRegistration = (queue: JobQueue, name: string, options: WorkOptions, handler: (jobs: Job<object>[]) => Promise<void>) => Promise<string>

let registerCandidateWorker: CandidateWorkerRegistration | undefined
let claimedBy: string | undefined

/**
 * Owns the pg-boss instance in the worker process and is the only door to it
 * (EPIC-0002 A2). Every job is shared or Candidate, decided by queue:
 * `sendShared` / `workShared` for shared queues, `sendForCandidate` for
 * Candidate queues, and `CandidateJobRunner.work` is the only way to register a
 * Candidate handler.
 *
 * F-SEC-02: the pg-boss instance is a `#private` field, so no property access
 * (`q.x`, `q[k]`, destructuring, `Reflect.get`) returns it. Candidate handler
 * registration goes through a one-shot capability that CandidateJobRunner
 * claims when its module loads (`claimCandidateWorker`); a second claim throws.
 */
@Injectable()
export class JobQueue implements OnApplicationBootstrap, OnApplicationShutdown {
  private readonly logger = new Logger(JobQueue.name)
  readonly #boss: PgBoss

  static {
    registerCandidateWorker = (queue, name, options, handler) => queue.#boss.work<object>(name, options, handler as never)
  }

  constructor(@Inject(WORKER_CONFIG) config: { databaseUrl: string }) {
    // The runtime role cannot run DDL (SEC-001); the migrate step installs the schema.
    this.#boss = new PgBoss({ connectionString: config.databaseUrl, migrate: false })
    this.#boss.on("error", (error: Error) => this.logger.error(`pg-boss: ${error.message}`))
  }

  async onApplicationBootstrap(): Promise<void> {
    await this.#boss.start()
    this.logger.log("pg-boss started")
  }

  async onApplicationShutdown(): Promise<void> {
    await this.#boss.stop({ graceful: true })
  }

  createQueue(queue: SharedQueue | CandidateQueue<object>, options?: Omit<Queue, "name">): Promise<void> {
    return this.#boss.createQueue(queue.name, options)
  }

  schedule(queue: SharedQueue, cron: string, options?: ScheduleOptions): Promise<void> {
    return this.#boss.schedule(requireShared(queue).name, cron, null, options)
  }

  unschedule(queue: SharedQueue): Promise<void> {
    return this.#boss.unschedule(requireShared(queue).name)
  }

  /** A shared job: its payload never names a Candidate. */
  async sendShared(queue: SharedQueue, data: object, options?: SendOptions): Promise<string | null> {
    requireShared(queue)
    if ("candidateId" in data) throw new Error(`A ${queue.name} job carries no Candidate ID`)
    return this.#boss.send(queue.name, data, options)
  }

  /** A Candidate job: the ID goes into the payload, where CandidateJobRunner reads it. */
  async sendForCandidate<T extends object>(queue: CandidateQueue<T>, candidateId: string, data: T, options?: SendOptions): Promise<string | null> {
    if (queue.kind !== "candidate") throw new Error(`${queue.name} is a shared queue: use sendShared`)
    let id: string
    try {
      id = assertCandidateId(candidateId)
    } catch {
      throw new Error(`Refused a ${queue.name} job: not a Candidate ID`)
    }
    const payload: CandidateJobData<T> = { ...data, candidateId: id }
    return this.#boss.send(queue.name, payload, options)
  }

  /** Registers a shared handler. Candidate handlers go through CandidateJobRunner.work. */
  async workShared<O extends WorkOptions>(queue: SharedQueue, options: O, handler: (jobs: Job<object>[]) => Promise<void>): Promise<string> {
    if (queue.kind !== "shared") throw new Error(`${queue.name} is a Candidate queue: register its handler with CandidateJobRunner.work`)
    return this.#boss.work<object>(queue.name, options, handler as never)
  }
}

/**
 * Hands out the Candidate handler registration once. candidate-job-runner.ts
 * claims it at module load, before any other module can; lint restricts the
 * import to that file. Every later claim throws.
 */
export function claimCandidateWorker(claimant = "CandidateJobRunner"): CandidateWorkerRegistration {
  if (claimedBy !== undefined || registerCandidateWorker === undefined) throw new Error(`The Candidate worker registration is already claimed by ${claimedBy ?? "nobody"}`)
  claimedBy = claimant
  const registration = registerCandidateWorker
  registerCandidateWorker = undefined
  return registration
}

function requireShared(queue: SharedQueue): SharedQueue {
  if (queue.kind !== "shared") throw new Error(`${queue.name} is a Candidate queue: use sendForCandidate`)
  return queue
}
