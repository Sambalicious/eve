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
