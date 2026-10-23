import { describe, expect, it } from "vitest"

import { safeErrorSummary } from "./stack-posts-reader.js"

/** CR-E5-03: the internal-error log names the error class and Eve's own frame, never the message or cause. */
describe("safeErrorSummary (CR-E5-03)", () => {
  const URL_DIGITS = "01234567890123456789/9876543210987654321"

  function withStack(error: Error, frames: string[]): Error {
    error.stack = [`${error.name}: ${error.message}`, ...frames].join("\n")
    return error
  }

  it.each([
    [
      "first own frame under src/, skipping node_modules",
      ["    at Parser.x (/repo/node_modules/pg/lib/parser.js:12:3)", "    at StackPostsRepository.recordRead (/repo/apps/api/src/stack-posts/stack-posts.repository.ts:130:7)"],
      "TypeError at stack-posts.repository.ts:130",
    ],
    ["a dist/ frame in the image", ["    at buildPosts (file:///app/dist/stack-posts/stack-post-builder.js:152:11)"], "TypeError at stack-post-builder.js:152"],
    ["no own frame", ["    at node:internal/process/task_queues:95:5"], "TypeError at unknown"],
  ])("%s", (_name, frames, summary) => {
    expect(safeErrorSummary(withStack(new TypeError(`boom https://www.google.com/alerts/feeds/${URL_DIGITS}`), frames))).toBe(summary)
  })

  it("uses the class name, not a protocol `name` such as pg's \"error\"", () => {
    class DatabaseError extends Error {}
    const error = withStack(new DatabaseError(`value ${URL_DIGITS}`), ["    at q (/repo/apps/api/src/stack-posts/stack-posts.repository.ts:9:1)"])
    error.name = "error"
    expect(safeErrorSummary(error)).toBe("DatabaseError at stack-posts.repository.ts:9")
  })

  it.each([["a string", `thrown ${URL_DIGITS}`], ["null", null], ["an object", { message: URL_DIGITS }]])("a non-Error (%s) gives UnknownError", (_name, value) => {
    expect(safeErrorSummary(value)).toBe("UnknownError at unknown")
  })

  it("never contains the message or the cause", () => {
    const error = new Error(`message ${URL_DIGITS}`, { cause: new Error(`cause ${URL_DIGITS}`) })
    expect(safeErrorSummary(error)).not.toContain(URL_DIGITS)
  })
})
