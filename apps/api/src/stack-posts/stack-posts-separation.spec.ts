import { readFileSync, readdirSync, statSync } from "node:fs"
import { join, relative } from "node:path"
import { fileURLToPath } from "node:url"

import { describe, expect, it } from "vitest"

/**
 * outbound-and-separation.feature @ac-9.1 "Discovery, evaluation, ranking and
 * submission do not read Stack posts" (architecture "Testing", Separation):
 * no source file in those modules imports the Stack posts module or names its
 * tables. Only the daily summary (notification) and the worker wiring may.
 */
const SRC = fileURLToPath(new URL("..", import.meta.url))
const SEPARATED = ["discovery", "submission", "ai", "job-criteria", "documents", "records", "spend"]

function sources(dir: string): string[] {
  return readdirSync(dir).flatMap((entry) => {
    const path = join(dir, entry)
    return statSync(path).isDirectory() ? sources(path) : path.endsWith(".ts") && !path.endsWith(".spec.ts") ? [path] : []
  })
}

describe("Stack posts stay separate from Job Postings and Applications (AC 9.1)", () => {
  it.each(SEPARATED)("no file under src/%s imports stack-posts or names its tables", (module) => {
    const offenders = sources(join(SRC, module)).filter((path) => /stack-posts\/|stack_post|alert_feed/.test(readFileSync(path, "utf8")))
    expect(offenders.map((path) => relative(SRC, path))).toEqual([])
  })
})

/**
 * EPIC-0007 Phase 1 (AC 3.9, 10.1, 10.2): the hiring links builder and hint reader
 * are read-only and local. No file that builds or reads them makes a request,
 * calls the AI module or records spend, and no separated module reads them.
 */
describe("hiring links stay local and separate (EPIC-0007 AC 3.9, 10.1, 10.2)", () => {
  const HIRING_FILES = ["stack-posts/hiring-hints.ts", "stack-posts/stack-posts-summary.ts", "notification/email-content.ts", "../../../packages/contracts/src/stack-search-links.ts"]

  it.each(HIRING_FILES)("%s imports no HTTP client, AI or spend code", (file) => {
    // Code only: doc comments name the forbidden APIs on purpose.
    const source = readFileSync(join(SRC, file), "utf8").replace(/\/\*[\s\S]*?\*\//g, "").replace(/^\s*\/\/.*$/gm, "")
    expect(source).not.toMatch(/\bfetch\(|node:https?|undici|board-http|alert-feed-http|\.\.\/ai\/|\.\.\/spend\/spend-ledger|insertInto\(/)
  })

  it.each(SEPARATED)("no file under src/%s reads the hiring links or hints", (module) => {
    const offenders = sources(join(SRC, module)).filter((path) => /buildHiringSearchGroups|hiringHintTerms|hiring-hints|job_preferences/.test(readFileSync(path, "utf8")))
    expect(offenders.map((path) => relative(SRC, path))).toEqual([])
  })
})
