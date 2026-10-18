import { execFileSync, spawn } from "node:child_process"
import { existsSync, readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"

import type { ResumeMediaType } from "@job-assistant/contracts"

/** Below this the file holds no usable text (a scanned image, an empty page). */
const MIN_TEXT_LENGTH = 40
/** Well above any resume; bounds the prompt. */
export const MAX_TEXT_LENGTH = 60_000

/**
 * Bounds for the extraction child process (SEC-201). A real resume parses in well
 * under a second with a peak below 150 MB.
 */
export type ExtractionLimits = Readonly<{
  timeoutMs: number
  heapMb: number
  rssMb: number
  rssSampleMs: number
  maxOutputBytes: number
}>

export const EXTRACTION_LIMITS: ExtractionLimits = {
  /** Wall clock from spawn to result; the child is killed at this point. */
  timeoutMs: 5_000,
  /** V8 old-space limit of the child. */
  heapMb: 128,
  /** Resident memory of the child, sampled by the parent. Catches native buffers outside the V8 heap. */
  rssMb: 384,
  rssSampleMs: 25,
  /** The child's stdout; a result past this is refused unread. */
  maxOutputBytes: 1024 * 1024,
}

/** Why extraction gave no text. Safe to log: it never contains file content. */
export type ExtractionRefusal =
  | "timeout"
  | "memory_limit"
  | "output_limit"
  | "child_failed"
  | "too_short"
  | "too_long"
  | (string & {}) // a parser reason from the child, such as "too_many_pages" or "compression_ratio"

export type ExtractionOutcome = Readonly<{ ok: true; text: string }> | Readonly<{ ok: false; reason: ExtractionRefusal }>

/**
 * The resume's text, or undefined when the file is unreadable, too short, too
 * long, or breaches a limit. Never throws.
 */
export async function extractResumeText(
  mediaType: ResumeMediaType,
  bytes: Buffer,
  limits: ExtractionLimits = EXTRACTION_LIMITS
): Promise<string | undefined> {
  const outcome = await runResumeExtraction(mediaType, bytes, limits)
  return outcome.ok ? outcome.text : undefined
}

/**
 * Parsing runs in a separate Node process with its own heap, so a hostile file
 * can stall or exhaust only that process (SEC-201). The child is killed when it
 * passes the time limit, its resident memory passes the cap, or its output passes
 * the byte limit.
 */
export async function runResumeExtraction(
  mediaType: ResumeMediaType,
  bytes: Buffer,
  limits: ExtractionLimits = EXTRACTION_LIMITS
): Promise<ExtractionOutcome> {
  const outcome = await runExtractionChild(mediaType, bytes, limits)
  if (!outcome.ok) return outcome
  const trimmed = outcome.text.replace(/\n{3,}/g, "\n\n").trim()
  if (trimmed.length < MIN_TEXT_LENGTH) return { ok: false, reason: "too_short" }
  if (trimmed.length > MAX_TEXT_LENGTH) return { ok: false, reason: "too_long" }
  return { ok: true, text: trimmed }
}

function runExtractionChild(mediaType: ResumeMediaType, bytes: Buffer, limits: ExtractionLimits): Promise<ExtractionOutcome> {
  const { command, args } = childCommand()
  return new Promise((resolve) => {
    let settled = false
    let output = Buffer.alloc(0)
    const child = spawn(process.execPath, [...command, `--max-old-space-size=${limits.heapMb}`, ...args, mediaType], {
      // Only what Node needs: no secrets, no database URL, no proxy settings.
      env: EXTRACTION_CHILD_ENV(),
      stdio: ["pipe", "pipe", "ignore"],
    })
    const finish = (outcome: ExtractionOutcome) => {
      if (settled) return
      settled = true
      clearTimeout(deadline)
      clearInterval(memoryWatch)
      if (child.exitCode === null && child.signalCode === null) child.kill("SIGKILL")
      resolve(outcome)
    }
    const deadline = setTimeout(() => finish({ ok: false, reason: "timeout" }), limits.timeoutMs)
    const memoryWatch = setInterval(() => {
      if (child.pid !== undefined && residentMb(child.pid) > limits.rssMb) finish({ ok: false, reason: "memory_limit" })
    }, limits.rssSampleMs)
    child.stdout.on("data", (chunk: Buffer) => {
      output = Buffer.concat([output, chunk])
      if (output.length > limits.maxOutputBytes) finish({ ok: false, reason: "output_limit" })
    })
    child.on("error", () => finish({ ok: false, reason: "child_failed" }))
    // A V8 heap-limit abort ends here with a signal and no output.
    child.on("close", (code) => finish(code === 0 ? parseResult(output) : { ok: false, reason: "child_failed" }))
    child.stdin.on("error", () => finish({ ok: false, reason: "child_failed" }))
    child.stdin.end(bytes)
  })
}

/** The child's whole environment. Exported for the test that checks no secret is passed. */
export function EXTRACTION_CHILD_ENV(): NodeJS.ProcessEnv {
  return { PATH: process.env.PATH ?? "", NODE_ENV: process.env.NODE_ENV ?? "production" }
}

function parseResult(output: Buffer): ExtractionOutcome {
  try {
    const result = JSON.parse(output.toString("utf8")) as { ok?: unknown; text?: unknown; reason?: unknown }
    if (result.ok === true && typeof result.text === "string") return { ok: true, text: result.text }
    return { ok: false, reason: typeof result.reason === "string" ? result.reason.slice(0, 40) : "child_failed" }
  } catch {
    return { ok: false, reason: "child_failed" }
  }
}

/**
 * Resident set size of a process in MB, from /proc on Linux (the container) and
 * `ps` elsewhere (development machines). 0 when the process is gone.
 */
function residentMb(pid: number): number {
  return readProcRss(pid) ?? readPsRss(pid) ?? 0
}

function readProcRss(pid: number): number | undefined {
  try {
    const match = /VmRSS:\s+(\d+) kB/.exec(readFileSync(`/proc/${pid}/status`, "utf8"))
    return match ? Number(match[1]) / 1024 : undefined
  } catch {
    return undefined
  }
}

function readPsRss(pid: number): number | undefined {
  if (process.platform === "linux") return undefined
  try {
    const kilobytes = Number(execFileSync("ps", ["-o", "rss=", "-p", String(pid)], { encoding: "utf8" }).trim())
    return Number.isFinite(kilobytes) ? kilobytes / 1024 : undefined
  } catch {
    return undefined
  }
}

/**
 * The compiled child (`dist/…/extract-text.child.js`) in production. When this
 * module runs from TypeScript source (Vitest), the `.ts` child runs with Node's
 * type stripping and a resolve hook for `.js` specifiers, so tests exercise the
 * same process isolation and limits.
 */
function childCommand(): { command: string[]; args: string[] } {
  const compiled = fileURLToPath(new URL("./extract-text.child.js", import.meta.url))
  if (existsSync(compiled)) return { command: [], args: [compiled] }
  const source = fileURLToPath(new URL("./extract-text.child.ts", import.meta.url))
  const hook = fileURLToPath(new URL("../../test/support/ts-source-hook.mjs", import.meta.url))
  return { command: ["--experimental-strip-types", "--no-warnings=ExperimentalWarning", "--import", hook], args: [source] }
}
