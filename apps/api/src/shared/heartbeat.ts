import { utimesSync, writeFileSync } from "node:fs"
import { stat } from "node:fs/promises"

/**
 * Touches a file on a timer while the event loop runs. A process without an HTTP
 * port (the worker) is healthy when the file's mtime is recent: a blocked or dead
 * process stops touching it. Used by the compose healthcheck (SEC-201).
 */
export class Heartbeat {
  private timer: NodeJS.Timeout | undefined

  constructor(
    private readonly file: string,
    private readonly intervalMs: number
  ) {}

  start(): void {
    writeFileSync(this.file, "")
    this.timer = setInterval(() => this.beat(), this.intervalMs)
    this.timer.unref()
  }

  stop(): void {
    clearInterval(this.timer)
    this.timer = undefined
  }

  private beat(): void {
    const now = new Date()
    try {
      utimesSync(this.file, now, now)
    } catch {
      writeFileSync(this.file, "")
    }
  }
}

/** True when `file` was touched within `maxAgeMs`. */
export async function isHeartbeatFresh(file: string, maxAgeMs: number): Promise<boolean> {
  try {
    return Date.now() - (await stat(file)).mtimeMs <= maxAgeMs
  } catch {
    return false
  }
}
