import { fileURLToPath } from "node:url"

import { ESLint } from "eslint"
import { beforeAll, describe, expect, it } from "vitest"

/**
 * SEC-E5-02 / SEC-E5-07 (ADR 0012): the lint guard must fail every way of
 * making an HTTP request from the Stack posts module, except in
 * `alert-feed-http.ts`. Each probe is linted as if it were a file in
 * `src/stack-posts/`, so this test is the committed negative probe.
 */
const API_ROOT = fileURLToPath(new URL("../..", import.meta.url))
const MODULE_FILE = `${API_ROOT}src/stack-posts/probe.ts`
const ALLOWED_FILE = `${API_ROOT}src/stack-posts/alert-feed-http.ts`

const eslint = new ESLint({ cwd: API_ROOT })

async function guardMessages(code: string, filePath = MODULE_FILE): Promise<string[]> {
  const [result] = await eslint.lintText(code, { filePath })
  return result!.messages.filter((message) => message.message.includes("ADR 0012")).map((message) => message.ruleId ?? "")
}

/**
 * CR-E5F-03: the first `lintText` loads the typed config and the
 * typescript-eslint parser, which takes seconds on a loaded host. It runs
 * once in `beforeAll` with its own timeout, and each probe gets an explicit
 * timeout instead of vitest's default 5 s.
 */
const WARM_UP_TIMEOUT_MS = 120_000
const PROBE_TIMEOUT_MS = 30_000

describe("ADR 0012 lint guard (SEC-E5-02, SEC-E5-07)", { timeout: PROBE_TIMEOUT_MS }, () => {
  beforeAll(async () => {
    await eslint.lintText("export const warmUp = 1\n", { filePath: MODULE_FILE })
  }, WARM_UP_TIMEOUT_MS)

  it.each([
    ["global fetch", `export const run = () => fetch("https://example.com")`],
    ["globalThis.fetch", `export const run = () => globalThis.fetch("https://example.com")`],
    ["static import of node:https", `import https from "node:https"\nexport const run = () => https`],
    ["static import of undici", `import { request } from "undici"\nexport const run = () => request`],
    ["dynamic import of node:https", `export const run = () => import("node:https")`],
    ["dynamic import of undici", `export const run = () => import("undici")`],
    ["dynamic import of an undici subpath", `export const run = () => import("undici/lib/fetch/index.js")`],
    ["dynamic import with a template literal", "export const run = () => import(`node:http`)"],
    ["dynamic import with a computed source", `const name = "node:" + "https"\nexport const run = () => import(name)`],
    ["static import of an undici subpath", `import { fetch } from "undici/lib/fetch/index.js"\nexport const run = () => fetch`],
    ["export from an undici subpath", `export { fetch } from "undici/lib/fetch/index.js"`],
    ["window.fetch", `declare const window: { fetch: typeof fetch }\nexport const run = () => window.fetch("https://example.com")`],
    ["self.fetch", `declare const self: { fetch: typeof fetch }\nexport const run = () => self.fetch("https://example.com")`],
    ["require of node:https", `declare const require: (name: string) => unknown\nexport const run = () => require("node:https")`],
    ["createRequire", `import { createRequire } from "node:module"\nexport const run = () => createRequire(import.meta.url)("node:https")`],
  ])("fails %s in src/stack-posts/", async (_name, code) => {
    expect(await guardMessages(code)).not.toEqual([])
  })

  it.each([
    ["a static import of a local module", `import { parseAlertFeed } from "./alert-feed-parser.js"\nexport const run = () => parseAlertFeed`],
    ["a dynamic import of a local module", `export const run = () => import("./alert-feed-parser.js")`],
    ["a URL object", `export const run = () => new URL("https://www.linkedin.com/posts/x").pathname`],
  ])("allows %s", async (_name, code) => {
    expect(await guardMessages(code)).toEqual([])
  })

  it("does not apply to alert-feed-http.ts, the one allowed client", async () => {
    expect(await guardMessages(`export const run = () => fetch("https://www.google.com/alerts/feeds/1/2")`, ALLOWED_FILE)).toEqual([])
  })
})
