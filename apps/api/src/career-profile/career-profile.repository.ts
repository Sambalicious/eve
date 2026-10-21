import { Inject, Injectable } from "@nestjs/common"
import { type Kysely, type Selectable, type Transaction, sql } from "kysely"

import { DATABASE } from "../db/database.module.js"
import type { CareerProfileVersionTable, Database, ResumeUploadTable, StoredSection } from "../db/schema.js"

export type VersionRow = Selectable<CareerProfileVersionTable>
export type ResumeUploadRow = Selectable<ResumeUploadTable>

const UNIQUE_VIOLATION = "23505"

/** Serialises every version change: one draft, one approved version, no lost update. */
const VERSION_LOCK_KEY = 72_000_002

@Injectable()
export class CareerProfileRepository {
  constructor(@Inject(DATABASE) private readonly db: Kysely<Database>) {}

  listVersions(): Promise<VersionRow[]> {
    return this.db.selectFrom("career_profile_version").selectAll().orderBy("version", "desc").execute()
  }

  findVersion(version: number): Promise<VersionRow | undefined> {
    return this.db.selectFrom("career_profile_version").selectAll().where("version", "=", version).executeTakeFirst()
  }

  /**
   * Inside `inVersionLock`, pass its `trx`: a query on the pool from there waits
   * for a second connection while holding the lock, and with the pool busy with
   * other lock waiters that never comes (CR2-01).
   */
  latestUpload(db: Transaction<Database> | Kysely<Database> = this.db): Promise<ResumeUploadRow | undefined> {
    return db.selectFrom("resume_upload").selectAll().orderBy("started_at", "desc").orderBy("id", "desc").limit(1).executeTakeFirst()
  }

  /** Runs `work` holding the version lock, so concurrent saves and approvals queue. */
  inVersionLock<T>(work: (trx: Transaction<Database>) => Promise<T>): Promise<T> {
    return this.db.transaction().execute(async (trx) => {
      await sql`select pg_advisory_xact_lock(${VERSION_LOCK_KEY})`.execute(trx)
      return work(trx)
    })
  }

  findDraft(trx: Transaction<Database>): Promise<VersionRow | undefined> {
    return trx.selectFrom("career_profile_version").selectAll().where("status", "=", "draft").executeTakeFirst()
  }

  findApproved(trx: Transaction<Database> | Kysely<Database> = this.db): Promise<VersionRow | undefined> {
    return trx.selectFrom("career_profile_version").selectAll().where("status", "=", "approved").executeTakeFirst()
  }

  async nextVersion(trx: Transaction<Database>): Promise<number> {
    const row = await trx
      .selectFrom("career_profile_version")
      .select((eb) => eb.fn.coalesce(eb.fn.max("version"), sql<number>`0`).as("max"))
      .executeTakeFirstOrThrow()
    return Number(row.max) + 1
  }

  async insertDraft(
    trx: Transaction<Database>,
    draft: { version: number; source: "resume" | "edit"; resumeUploadId: string | null; sections: StoredSection[]; rejectedFacts: number; createdAt: Date }
  ): Promise<VersionRow> {
    return trx
      .insertInto("career_profile_version")
      .values({
        version: draft.version,
        status: "draft",
        source: draft.source,
        resume_upload_id: draft.resumeUploadId,
        sections: JSON.stringify(draft.sections),
        rejected_fact_count: draft.rejectedFacts,
        created_at: draft.createdAt,
        approved_at: null,
      })
      .returningAll()
      .executeTakeFirstOrThrow()
  }

  async replaceDraftSections(trx: Transaction<Database>, version: number, sections: StoredSection[]): Promise<VersionRow> {
    return trx
      .updateTable("career_profile_version")
      .set({ sections: JSON.stringify(sections) })
      .where("version", "=", version)
      .where("status", "=", "draft")
      .returningAll()
      .executeTakeFirstOrThrow()
  }

  /** Approves `version` and replaces the version in use, in the caller's transaction. */
  async approve(trx: Transaction<Database>, version: number, approvedAt: Date): Promise<void> {
    await trx.updateTable("career_profile_version").set({ status: "replaced" }).where("status", "=", "approved").execute()
    await trx
      .updateTable("career_profile_version")
      .set({ status: "approved", approved_at: approvedAt })
      .where("version", "=", version)
      .where("status", "=", "draft")
      .execute()
  }

  async deleteDraft(trx: Transaction<Database>, version: number): Promise<void> {
    await trx.deleteFrom("career_profile_version").where("version", "=", version).where("status", "=", "draft").execute()
  }

  /** Returns false when a resume is already being drafted (partial unique index). */
  async startUpload(row: Omit<ResumeUploadRow, "candidate_id">): Promise<boolean> {
    try {
      await this.db.insertInto("resume_upload").values(row).execute()
      return true
    } catch (error) {
      if ((error as { code?: string }).code === UNIQUE_VIOLATION) return false
      throw error
    }
  }

  async finishUpload(id: string, outcome: { status: "drafted" } | { status: "failed"; reason: string }, finishedAt: Date, trx?: Transaction<Database>): Promise<void> {
    await (trx ?? this.db)
      .updateTable("resume_upload")
      .set({ status: outcome.status, failure_reason: outcome.status === "failed" ? outcome.reason : null, finished_at: finishedAt })
      .where("id", "=", id)
      .execute()
  }
}
