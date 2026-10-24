import { fileURLToPath } from "node:url"

import { ESLint } from "eslint"
import { beforeAll, describe, expect, it } from "vitest"

/**
 * EPIC-0002 A2 (architecture r1/r4 Tenancy mechanism 3 and Worker job scoping;
 * gap G3): Candidate code cannot import the raw database or the shared queue
 * (pg-boss), and only JobQueue and CandidateJobRunner touch pg-boss's raw
 * instance, so CandidateJobRunner is the only way to register a Candidate
 * handler. Each probe is linted as if it were the named source file.
 */
const API_ROOT = fileURLToPath(new URL("../..", import.meta.url))
const eslint = new ESLint({ cwd: API_ROOT })
const RAW_DATABASE = `import { DATABASE } from "../db/database.module.js"\nexport const handle = DATABASE\n`
const PG_BOSS = `import { PgBoss } from "pg-boss"\nexport const make = () => new PgBoss("postgres://x")\n`
const RAW_BOSS = `import type { JobQueue } from "./job-queue.js"\nexport const register = (queue: JobQueue) => queue.rawBoss.work("q", async () => undefined)\n`

/** F-SEC-02: syntax variants that reached the queue or the raw database past the static rules. */
const BYPASSES: Record<string, string> = {
  "rawBoss destructuring": `import type { JobQueue } from "./job-queue.js"\nexport const f = (q: JobQueue) => { const { rawBoss } = q; return rawBoss }\n`,
  "rawBoss bracket access": `import type { JobQueue } from "./job-queue.js"\nexport const f = (q: JobQueue) => q["rawBoss"]\n`,
  "rawBoss template bracket access": "import type { JobQueue } from \"./job-queue.js\"\nexport const f = (q: JobQueue) => q[`rawBoss`]\n",
  "dynamic import of pg-boss": `export const f = async () => import("pg-boss")\n`,
  "dynamic import of the raw database": `export const f = async () => import("../db/database.module.js")\n`,
  "dynamic import of create-database": `export const f = async () => import("../db/create-database.js")\n`,
  "dynamic import with a computed source": `const name = "pg-" + "boss"\nexport const f = async () => import(name)\n`,
}

async function messages(code: string, file: string, pattern: RegExp): Promise<string[]> {
  const [result] = await eslint.lintText(code, { filePath: `${API_ROOT}${file}` })
  return result!.messages.filter((message) => pattern.test(message.message)).map((message) => message.message)
}

describe("job queue and raw database lint rules (A2, gap G3)", { timeout: 30_000 }, () => {
  beforeAll(async () => {
    await eslint.lintText("export const warmUp = 1\n", { filePath: `${API_ROOT}src/db/warm-up.ts` })
  }, 120_000)

  it.each(["src/discovery/posting-evaluator.ts", "src/worker/discovery-jobs.ts", "src/stack-posts/stack-posts.repository.ts", "src/me/me.controller.ts"])("raw database import fails in %s", async (file) => {
    expect(await messages(RAW_DATABASE, file, /must not use the raw database/)).toHaveLength(1)
  })

  it.each(["src/discovery/posting-evaluator.ts", "src/worker/discovery-jobs.ts", "src/worker/submission-jobs.ts", "src/stack-posts/stack-posts.reader.ts", "src/records/records.service.ts"])("pg-boss import fails in %s", async (file) => {
    expect(await messages(PG_BOSS, file, /shared queue/)).toHaveLength(1)
  })

  it.each(["src/worker/job-queue.ts", "src/worker/candidate-job-runner.ts", "src/submission/sample-submission-queue.ts", "src/db/job-queue-schema.ts"])("pg-boss import passes in %s", async (file) => {
    expect(await messages(PG_BOSS, file, /shared queue/)).toEqual([])
  })

  it.each(["src/worker/discovery-jobs.ts", "src/worker/submission-jobs.ts", "src/worker/notification-jobs.ts", "src/stack-posts/stack-posts.reader.ts", "src/discovery/discovery.service.ts"])("rawBoss use fails in %s", async (file) => {
    expect(await messages(RAW_BOSS, file, /CandidateJobRunner/)).toHaveLength(1)
  })

  it.each(["src/worker/job-queue.ts", "src/worker/candidate-job-runner.ts"])("rawBoss use passes in %s", async (file) => {
    expect(await messages(RAW_BOSS, file, /CandidateJobRunner/)).toEqual([])
  })

  it.each(Object.keys(BYPASSES).flatMap((probe) => ["src/worker/discovery-jobs.ts", "src/stack-posts/stack-posts.reader.ts", "src/access-request/access-request.service.ts"].map((file) => [probe, file] as const)))("%s fails in %s (F-SEC-02)", async (probe, file) => {
    expect(await messages(BYPASSES[probe]!, file, /CandidateJobRunner|static import/)).toHaveLength(1)
  })

  it.each(["src/worker/job-queue.ts", "src/worker/candidate-job-runner.ts"])("rawBoss destructuring and bracket access pass in %s", async (file) => {
    expect(await messages(BYPASSES["rawBoss destructuring"]!, file, /CandidateJobRunner/)).toEqual([])
    expect(await messages(BYPASSES["rawBoss bracket access"]!, file, /CandidateJobRunner/)).toEqual([])
  })
})
