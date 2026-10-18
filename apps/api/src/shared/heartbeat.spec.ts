import { mkdtemp, rm, stat } from "node:fs/promises"
import { tmpdir } from "node:os"
import { join } from "node:path"

import { afterEach, describe, expect, it } from "vitest"

import { Heartbeat, isHeartbeatFresh } from "./heartbeat.js"

const dirs: string[] = []
afterEach(async () => {
  for (const dir of dirs.splice(0)) await rm(dir, { recursive: true, force: true })
})

async function tempFile(): Promise<string> {
  const dir = await mkdtemp(join(tmpdir(), "ja-heartbeat-"))
  dirs.push(dir)
  return join(dir, "heartbeat")
}

// SEC-201 follow-up: the worker has no HTTP port; compose checks this file instead.
describe("Heartbeat", () => {
  it("writes the file at start and keeps its mtime fresh while the event loop runs", async () => {
    const file = await tempFile()
    const heartbeat = new Heartbeat(file, 50)
    heartbeat.start()
    try {
      const first = (await stat(file)).mtimeMs
      await new Promise((resolve) => setTimeout(resolve, 180))
      expect((await stat(file)).mtimeMs).toBeGreaterThan(first)
      expect(await isHeartbeatFresh(file, 1_000)).toBe(true)
    } finally {
      heartbeat.stop()
    }
  })

  it("is stale when the process stops beating (a blocked or dead worker)", async () => {
    const file = await tempFile()
    const heartbeat = new Heartbeat(file, 50)
    heartbeat.start()
    heartbeat.stop()
    await new Promise((resolve) => setTimeout(resolve, 150))
    expect(await isHeartbeatFresh(file, 100)).toBe(false)
  })

  it("is not fresh when the file does not exist", async () => {
    expect(await isHeartbeatFresh(join(await mkdtemp(join(tmpdir(), "ja-hb-")), "missing"), 1_000)).toBe(false)
  })
})
