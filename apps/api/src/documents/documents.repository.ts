import { randomUUID } from "node:crypto"

import { Inject, Injectable } from "@nestjs/common"
import { type Kysely, type Transaction, sql } from "kysely"

import { DATABASE } from "../db/database.module.js"
import type { ApplicationState, Database, JobPostingStatus } from "../db/schema.js"
import { applyTransactionTimeouts, transactionTimeouts } from "../db/transaction-timeouts.js"
import type { DocumentContent, DocumentKind } from "./document-model.js"

export type StoredDocument = Readonly<{
  kind: DocumentKind
  content: DocumentContent
  pdfStorageName: string
  docxStorageName: string
  pdfSha256: string
  docxSha256: string
}>

/**
 * Bounds a create's wait for a Job criteria save: the evaluator's verdict pair,
 * 5 s lock, 10 s statement. The api pool's statement_timeout is also 5 s, so the
 * local 10 s statement bound lets the wait end with 55P03 (QA-G5-2, g6 r1).
 * A save holds the criteria row well under a second.
 */
export const CREATE_TIMEOUTS = transactionTimeouts(5_000, 10_000)

/** Statuses a Candidate can turn into an Application: ranked, or skipped/excluded with "apply anyway". */
export const APPLICABLE_STATUSES = ["ranked", "skipped", "excluded"] as const satisfies readonly JobPostingStatus[]

export function isApplicableStatus(status: JobPostingStatus): boolean {
  return (APPLICABLE_STATUSES as readonly JobPostingStatus[]).includes(status)
}

export type CreateOutcome = Readonly<{ outcome: "not_found" } | { outcome: "not_eligible" } | { outcome: "ok"; id: string; created: boolean }>

@Injectable()
export class DocumentsRepository {
  constructor(@Inject(DATABASE) private readonly db: Kysely<Database>) {}

  findPosting(id: string) {
    return this.db
      .selectFrom("job_posting")
      .select(["id", "status", "application_url", "requisition_id", "company", "title", "posting_text", "apply_mode"])
      .where("id", "=", id)
      .executeTakeFirst()
  }

  /**
   * SEC-003: the status check and the insert are one transaction. It takes the
   * Job criteria row FOR SHARE first, the lock order the save (FOR UPDATE) and
   * the evaluator (FOR SHARE) use, so a save that is re-deciding this posting
   * finishes first and a save that starts later waits for this commit. The
   * posting is read after the lock, so it shows the committed decision.
   *
   * Apply anyway: a skipped or excluded posting also becomes an Application,
   * marked with `candidate_override_at` so submission does not drop it. A
   * posting still being checked, or whose evaluation failed, is refused.
   */
  async createIfRanked(postingId: string, at: Date): Promise<CreateOutcome> {
    return this.db.transaction().execute(async (trx) => {
      await applyTransactionTimeouts(trx, CREATE_TIMEOUTS)
      await trx.selectFrom("job_criteria").select("version").forShare().executeTakeFirstOrThrow()
      const posting = await trx.selectFrom("job_posting").select(["id", "status"]).where("id", "=", postingId).executeTakeFirst()
      if (!posting) return { outcome: "not_found" } as const
      if (!isApplicableStatus(posting.status)) return { outcome: "not_eligible" } as const
      const result = await this.insertOnce(trx, postingId, at)
      return result ? ({ outcome: "ok", ...result } as const) : ({ outcome: "not_eligible" } as const)
    })
  }

  /**
   * One Application per requisition key (CONTEXT: never apply twice). The
   * insert copies the posting only while it is ranked, skipped or excluded
   * (SEC-003); a non-ranked posting sets `candidate_override_at`. A concurrent
   * create of the same key loses on the unique index and reads the winner.
   * Undefined when the posting can't be applied to and no Application exists.
   */
  async insertOnce(trx: Transaction<Database>, postingId: string, at: Date): Promise<{ id: string; created: boolean } | undefined> {
    const { rows } = await sql<{ id: string }>`
      insert into application (id, job_posting_id, application_url, requisition_id, company, role_title, state,
                               career_profile_version, blocked_document, blocked_claim, failure, created_at, updated_at,
                               candidate_override_at)
      select ${randomUUID()}::uuid, p.id, p.application_url, p.requisition_id, p.company, p.title, 'prepared',
             null, null, null, null, ${at}, ${at},
             case when p.status = 'ranked' then null else ${at}::timestamptz end
      from job_posting p
      where p.id = ${postingId} and p.status in ('ranked', 'skipped', 'excluded')
      on conflict (application_url, requisition_id) do nothing
      returning id`.execute(trx)
    if (rows[0]) return { id: rows[0].id, created: true }
    const existing = await trx
      .selectFrom("application")
      .innerJoin("job_posting", (join) =>
        join.onRef("job_posting.application_url", "=", "application.application_url").onRef("job_posting.requisition_id", "=", "application.requisition_id")
      )
      .select("application.id")
      .where("job_posting.id", "=", postingId)
      .executeTakeFirst()
    return existing ? { id: existing.id, created: false } : undefined
  }

  findApplication(id: string) {
    return this.db.selectFrom("application").selectAll().where("id", "=", id).executeTakeFirst()
  }

  listApplications() {
    return this.db.selectFrom("application").selectAll().orderBy("created_at", "desc").orderBy("id").limit(500).execute()
  }

  listDocuments(applicationIds: readonly string[]) {
    if (applicationIds.length === 0) return Promise.resolve([])
    return this.db.selectFrom("tailored_document").selectAll().where("application_id", "in", applicationIds).execute()
  }

  findDocument(applicationId: string, kind: DocumentKind) {
    return this.db
      .selectFrom("tailored_document")
      .selectAll()
      .where("application_id", "=", applicationId)
      .where("kind", "=", kind)
      .executeTakeFirst()
  }

  /** Moves to "generating" from a state that allows it; false when a generation is already running. */
  async startGenerating(id: string, at: Date): Promise<boolean> {
    const result = await this.db
      .updateTable("application")
      .set({ state: "generating", failure: null, updated_at: at })
      .where("id", "=", id)
      .where("details_deleted_at", "is", null)
      .where("state", "in", ["prepared", "documents_ready", "documents_blocked", "documents_failed"] satisfies ApplicationState[])
      .executeTakeFirst()
    return Number(result.numUpdatedRows) > 0
  }

  /**
   * F-QA4-02: generation runs inside the api process, so a row still in
   * "generating" when the api starts was cut off by a restart. It becomes a
   * retryable failure. Returns how many rows were reset.
   */
  async resetInterrupted(at: Date): Promise<number> {
    const result = await this.db
      .updateTable("application")
      .set({ state: "documents_failed", failure: "interrupted", updated_at: at })
      .where("state", "=", "generating")
      .executeTakeFirst()
    return Number(result.numUpdatedRows)
  }

  /**
   * A generation stopped by a pause: back to `documents_ready` if documents are stored, else `prepared`.
   * SEC-701: every late writer below skips a row whose details were deleted; the UPDATE re-checks the
   * condition after waiting for the delete's row lock.
   */
  async markPaused(id: string, at: Date): Promise<void> {
    await this.db
      .updateTable("application")
      .set({
        state: sql<ApplicationState>`case when exists (select 1 from tailored_document where application_id = ${id}) then 'documents_ready' else 'prepared' end`,
        failure: null,
        updated_at: at,
      })
      .where("id", "=", id)
      .where("state", "=", "generating")
      .where("details_deleted_at", "is", null)
      .execute()
  }

  async markFailed(id: string, failure: string, at: Date): Promise<void> {
    await this.db.updateTable("application").set({ state: "documents_failed", failure, updated_at: at }).where("id", "=", id).where("details_deleted_at", "is", null).execute()
  }

  /**
   * A blocked document (AC 5.3): earlier documents are removed so nothing
   * stale can be downloaded, and the Application does not proceed.
   */
  async markBlocked(id: string, version: number, kind: DocumentKind, claim: string, at: Date): Promise<string[]> {
    return this.db.transaction().execute(async (trx) => {
      if (!(await lockLive(trx, id))) return []
      // SEC-408: return the removed rows' storage names so the caller deletes the files.
      const removed = await trx
        .deleteFrom("tailored_document")
        .where("application_id", "=", id)
        .returning(["pdf_storage_name", "docx_storage_name"])
        .execute()
      await trx
        .updateTable("application")
        .set({ state: "documents_blocked", career_profile_version: version, blocked_document: kind, blocked_claim: claim, failure: null, updated_at: at })
        .where("id", "=", id)
        .execute()
      return removed.flatMap((row) => [row.pdf_storage_name, row.docx_storage_name])
    })
  }

  /** Every storage name a tailored_document row references (SEC-408 startup sweep). */
  async referencedStorageNames(): Promise<Set<string>> {
    const rows = await this.db.selectFrom("tailored_document").select(["pdf_storage_name", "docx_storage_name"]).execute()
    return new Set(rows.flatMap((row) => [row.pdf_storage_name, row.docx_storage_name]))
  }

  /**
   * Replaces both documents and marks the Application ready, in one transaction.
   * Returns the storage names the caller must remove: the replaced ones, or,
   * when the details were deleted while the documents were generated (SEC-701),
   * the new ones, which are then not recorded.
   */
  async recordDocuments(id: string, version: number, documents: readonly StoredDocument[], at: Date): Promise<{ recorded: boolean; remove: string[] }> {
    return this.db.transaction().execute(async (trx) => {
      if (!(await lockLive(trx, id))) return { recorded: false, remove: documents.flatMap((document) => [document.pdfStorageName, document.docxStorageName]) }
      const previous = await trx
        .selectFrom("tailored_document")
        .select(["pdf_storage_name", "docx_storage_name"])
        .where("application_id", "=", id)
        .execute()
      await trx.deleteFrom("tailored_document").where("application_id", "=", id).execute()
      for (const document of documents) {
        await trx
          .insertInto("tailored_document")
          .values({
            id: randomUUID(),
            application_id: id,
            kind: document.kind,
            career_profile_version: version,
            content: JSON.stringify(document.content),
            pdf_storage_name: document.pdfStorageName,
            docx_storage_name: document.docxStorageName,
            pdf_sha256: document.pdfSha256,
            docx_sha256: document.docxSha256,
            created_at: at,
          })
          .execute()
      }
      await trx
        .updateTable("application")
        .set({ state: "documents_ready", career_profile_version: version, blocked_document: null, blocked_claim: null, failure: null, updated_at: at })
        .where("id", "=", id)
        .execute()
      return { recorded: true, remove: previous.flatMap((row) => [row.pdf_storage_name, row.docx_storage_name]) }
    })
  }

  approvedProfile() {
    return this.db.selectFrom("career_profile_version").select(["version", "sections"]).where("status", "=", "approved").executeTakeFirst()
  }

  readContact() {
    return this.db.selectFrom("candidate_contact").select(["full_name", "lines"]).executeTakeFirstOrThrow()
  }

  async updateContact(fullName: string, lines: readonly string[], at: Date): Promise<void> {
    await this.db.updateTable("candidate_contact").set({ full_name: fullName, lines: JSON.stringify(lines), updated_at: at }).execute()
  }
}

/** Locks the Application row (the lock deletion takes) and says whether its details are still there. */
async function lockLive(trx: Transaction<Database>, id: string): Promise<boolean> {
  const row = await trx.selectFrom("application").select("details_deleted_at").where("id", "=", id).forUpdate().executeTakeFirst()
  return row !== undefined && row.details_deleted_at === null
}
