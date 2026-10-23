import { afterEach, describe, expect, it, vi } from "vitest"

import { DocumentSweep, SWEEP_FIRST_DELAY_MS, SWEEP_INTERVAL_MS } from "./document-sweep.js"

/** automatic-expiry.feature "The api sweep runs every hour and 60 seconds after the api starts" (E4.4). */
describe("DocumentSweep schedule", () => {
  afterEach(() => vi.useRealTimers())

  it("sweeps 60 s after start, then once an hour, and stops on shutdown", () => {
    vi.useFakeTimers()
    const sweep = new DocumentSweep({} as never, { documentStorageDir: "/x" } as never)
    const run = vi.spyOn(sweep, "sweep").mockResolvedValue({ scanned: 0, removed: 0, failed: 0, ignored: 0 })
    sweep.onApplicationBootstrap()
    vi.advanceTimersByTime(SWEEP_FIRST_DELAY_MS - 1)
    expect(run).not.toHaveBeenCalled()
    vi.advanceTimersByTime(1)
    expect(run).toHaveBeenCalledTimes(1)
    vi.advanceTimersByTime(SWEEP_INTERVAL_MS * 2)
    expect(run).toHaveBeenCalledTimes(3)
    sweep.onApplicationShutdown()
    vi.advanceTimersByTime(SWEEP_INTERVAL_MS * 3)
    expect(run).toHaveBeenCalledTimes(3)
  })
})
