import { lstat, readdir } from "node:fs/promises"
import { join, resolve } from "node:path"

import { Inject, Injectable, Logger, type OnApplicationBootstrap, type OnApplicationShutdown } from "@nestjs/common"
import { type Kysely, sql } from "kysely"

import { APP_CONFIG } from "../config/config.module.js"
import type { AppConfig } from "../config/env.js"
import { DATABASE } from "../db/database.module.js"
import type { Database } from "../db/schema.js"
import { STORAGE_NAME, removeDocumentFile } from "./document-storage.js"

/** E4.4 (D-E4): first sweep 60 s after api start, then every hour. */
export const SWEEP_FIRST_DELAY_MS = 60_000
export const SWEEP_INTERVAL_MS = 60 * 60 * 1000
/** A file younger than this is never removed: a generation writes its files before it commits its rows. */
export const SWEEP_MIN_AGE_MS = 24 * 60 * 60 * 1000
/** pg_try_advisory_lock key: one sweep at a time across api instances. */
export const SWEEP_LOCK_KEY = 72_000_914

export type SweepResult = Readonly<{ scanned: number; removed: number; failed: number; ignored: number; skipped?: "locked" | "unreadable" }>

/**
 * The api's orphan document file sweep (PRD E4.4, D-E4, D-E13; architecture
 * "Files and orphan sweep"). The worker mounts the document volume read-only,
 * so automatic expiry only releases file names; this sweep, in the only
 * process that can write the volume, removes every file that:
 * - matches the storage name pattern `<uuid>.pdf|docx` (any other name is left alone),
 * - is a regular file (lstat: a symlink is never followed or removed),
 * - was last modified more than 24 hours ago,
 * - and no `tailored_document` row references, re-checked just before the unlink.
 * It never writes the database. It logs one counts line when it removed or
 * failed to remove a file, and never a file name (E6.3).
 */
@Injectable()
export class DocumentSweep implements OnApplicationBootstrap, OnApplicationShutdown {
  private readonly logger = new Logger(DocumentSweep.name)
  private first: NodeJS.Timeout | null = null
  private interval: NodeJS.Timeout | null = null

  constructor(
    @Inject(DATABASE) private readonly db: Kysely<Database>,
    @Inject(APP_CONFIG) private readonly config: AppConfig
  ) {}

  onApplicationBootstrap(): void {
    this.first = setTimeout(() => {
      void this.runLogged()
      this.interval = setInterval(() => void this.runLogged(), SWEEP_INTERVAL_MS)
      this.interval.unref()
    }, SWEEP_FIRST_DELAY_MS)
    this.first.unref()
  }

  onApplicationShutdown(): void {
    if (this.first) clearTimeout(this.first)
    if (this.interval) clearInterval(this.interval)
  }

  async sweep(): Promise<SweepResult> {
    return this.db.connection().execute(async (connection) => {
      const lock = await sql<{ locked: boolean }>`select pg_try_advisory_lock(${SWEEP_LOCK_KEY}) as locked`.execute(connection)
      if (!lock.rows[0]?.locked) return { scanned: 0, removed: 0, failed: 0, ignored: 0, skipped: "locked" as const }
      try {
        return await this.sweepUnlocked(connection)
      } finally {
        await sql`select pg_advisory_unlock(${SWEEP_LOCK_KEY})`.execute(connection)
      }
    })
  }

  private async sweepUnlocked(db: Kysely<Database>): Promise<SweepResult> {
    const root = resolve(this.config.documentStorageDir)
    let names: string[]
    try {
      names = await readdir(root)
    } catch (error) {
      this.logger.warn(`Document sweep: could not read the document directory (${errorCode(error)}); removed 0, not removed 0`)
      return { scanned: 0, removed: 0, failed: 0, ignored: 0, skipped: "unreadable" }
    }
    // Wall time, not the injected business clock: mtimes are filesystem time.
    const cutoff = Date.now() - SWEEP_MIN_AGE_MS
    let ignored = 0
    const old: string[] = []
    for (const name of names) {
      if (!STORAGE_NAME.test(name)) {
        ignored++
        continue
      }
      try {
        const info = await lstat(join(root, name))
        if (!info.isFile()) ignored++
        else if (info.mtime.getTime() < cutoff) old.push(name)
      } catch {
        ignored++
      }
    }
    const referenced = await this.referenced(db, old)
    let removed = 0
    let failed = 0
    for (const name of old.filter((candidate) => !referenced.has(candidate))) {
      // Closes the race with a generation that committed rows for this name after the first read.
      if ((await this.referenced(db, [name])).size > 0) continue
      try {
        await this.removeFile(name)
        removed++
      } catch {
        failed++
      }
    }
    const result = { scanned: names.length, removed, failed, ignored }
    if (removed + failed > 0) this.logger.log(`Document sweep: scanned ${result.scanned}, removed ${removed}, not removed ${failed}, ignored ${ignored}`)
    return result
  }

  /** The unlink, through the storage name and root checks (SEC-705). A seam for the failed-removal test. */
  protected removeFile(name: string): Promise<void> {
    return removeDocumentFile(this.config.documentStorageDir, name)
  }

  private async referenced(db: Kysely<Database>, names: readonly string[]): Promise<Set<string>> {
    if (names.length === 0) return new Set()
    const rows = await db
      .selectFrom("tailored_document")
      .select(["pdf_storage_name", "docx_storage_name"])
      .where((eb) => eb.or([eb("pdf_storage_name", "in", names), eb("docx_storage_name", "in", names)]))
      .execute()
    return new Set(rows.flatMap((row) => [row.pdf_storage_name, row.docx_storage_name]))
  }

  private async runLogged(): Promise<void> {
    try {
      await this.sweep()
    } catch (error) {
      this.logger.warn(`Document sweep failed: ${errorCode(error)}`)
    }
  }
}

function errorCode(error: unknown): string {
  if (error && typeof error === "object" && "code" in error && typeof error.code === "string") return error.code
  return error instanceof Error ? error.name : "unknown"
}
