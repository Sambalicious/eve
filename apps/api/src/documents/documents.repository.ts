import { randomUUID } from "node:crypto"

import { Injectable } from "@nestjs/common"
import { sql } from "kysely"

import type { ApplicationState } from "../db/schema.js"
import { type CandidateTx, TenantDatabase } from "../db/tenant-database.js"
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
 * The scope's Candidate's Applications, Tailored Documents, contact details and
 * approved Career Profile. Every Candidate-table statement runs in its
 * `CandidateTx` and names its `candidate_id` (EPIC-0002 A1). A posting's
 * status is the Candidate's own `candidate_posting` row; a posting they do not
 * hold is not found (item 6).
 */
@Injectable()
export class DocumentsRepository {
  constructor(private readonly tenant: TenantDatabase) {}

  findPosting(id: string) {
    return this.tenant.run((tx, candidateId) =>
      tx
        .selectFrom("job_posting as p")
        .innerJoin("candidate_posting as cp", (join) => join.onRef("cp.job_posting_id", "=", "p.id").on("cp.candidate_id", "=", candidateId))
        .select(["p.id", "cp.status", "p.application_url", "p.requisition_id", "p.company", "p.title", "p.posting_text", "p.apply_mode"])
        .where("p.id", "=", id)
        .executeTakeFirst()
    )
  }

  /**
   * One Application per requisition key (CONTEXT: never apply twice). A
   * concurrent create of the same key loses on the unique index and reads the
   * winner.
   */
  async createOnce(posting: Readonly<{ id: string; application_url: string; requisition_id: string; company: string | null; title: string | null }>, at: Date) {
    return this.tenant.run(async (tx, candidateId) => {
      const inserted = await tx
        .insertInto("application")
        .values({
          id: randomUUID(),
          candidate_id: candidateId,
          job_posting_id: posting.id,
          application_url: posting.application_url,
          requisition_id: posting.requisition_id,
          company: posting.company,
          role_title: posting.title,
          state: "prepared",
          career_profile_version: null,
          blocked_document: null,
          blocked_claim: null,
          failure: null,
          created_at: at,
          updated_at: at,
        })
        .onConflict((oc) => oc.columns(["candidate_id", "application_url", "requisition_id"]).doNothing())
        .returning("id")
        .executeTakeFirst()
      if (inserted) return { id: inserted.id, created: true }
      const existing = await tx
        .selectFrom("application")
        .select("id")
        .where("candidate_id", "=", candidateId)
        .where("application_url", "=", posting.application_url)
        .where("requisition_id", "=", posting.requisition_id)
        .executeTakeFirstOrThrow()
      return { id: existing.id, created: false }
    })
  }

  findApplication(id: string) {
    return this.tenant.run((tx, candidateId) => tx.selectFrom("application").selectAll().where("candidate_id", "=", candidateId).where("id", "=", id).executeTakeFirst())
  }

  listApplications() {
    return this.tenant.run((tx, candidateId) =>
      tx.selectFrom("application").selectAll().where("candidate_id", "=", candidateId).orderBy("created_at", "desc").orderBy("id").limit(500).execute()
    )
  }

  listDocuments(applicationIds: readonly string[]) {
    if (applicationIds.length === 0) return Promise.resolve([])
    return this.tenant.run((tx, candidateId) =>
      tx.selectFrom("tailored_document").selectAll().where("candidate_id", "=", candidateId).where("application_id", "in", applicationIds).execute()
    )
  }

  findDocument(applicationId: string, kind: DocumentKind) {
    return this.tenant.run((tx, candidateId) =>
      tx
        .selectFrom("tailored_document")
        .selectAll()
        .where("candidate_id", "=", candidateId)
        .where("application_id", "=", applicationId)
        .where("kind", "=", kind)
        .executeTakeFirst()
    )
  }

  /** Moves to "generating" from a state that allows it; false when a generation is already running. */
  async startGenerating(id: string, at: Date): Promise<boolean> {
    const result = await this.tenant.run((tx, candidateId) =>
      tx
        .updateTable("application")
        .set({ state: "generating", failure: null, updated_at: at })
        .where("candidate_id", "=", candidateId)
        .where("id", "=", id)
        .where("details_deleted_at", "is", null)
        .where("state", "in", ["prepared", "documents_ready", "documents_blocked", "documents_failed"] satisfies ApplicationState[])
        .executeTakeFirst()
    )
    return Number(result.numUpdatedRows) > 0
  }

  /**
   * F-QA4-02: generation runs inside the api process, so a row still in
   * "generating" when the api starts was cut off by a restart. It becomes a
   * retryable failure. Returns how many of the scope's Candidate's rows were reset.
   */
  async resetInterrupted(at: Date): Promise<number> {
    const result = await this.tenant.run((tx, candidateId) =>
      tx
        .updateTable("application")
        .set({ state: "documents_failed", failure: "interrupted", updated_at: at })
        .where("candidate_id", "=", candidateId)
        .where("state", "=", "generating")
        .executeTakeFirst()
    )
    return Number(result.numUpdatedRows)
  }

  /**
   * A generation stopped by a pause: back to `documents_ready` if documents are stored, else `prepared`.
   * SEC-701: every late writer below skips a row whose details were deleted; the UPDATE re-checks the
   * condition after waiting for the delete's row lock.
   */
  async markPaused(id: string, at: Date): Promise<void> {
    await this.tenant.run((tx, candidateId) =>
      tx
        .updateTable("application")
        .set({
          state: sql<ApplicationState>`case when exists (select 1 from tailored_document where candidate_id = ${candidateId} and application_id = ${id}) then 'documents_ready' else 'prepared' end`,
          failure: null,
          updated_at: at,
        })
        .where("candidate_id", "=", candidateId)
        .where("id", "=", id)
        .where("state", "=", "generating")
        .where("details_deleted_at", "is", null)
        .execute()
    )
  }

  async markFailed(id: string, failure: string, at: Date): Promise<void> {
    await this.tenant.run((tx, candidateId) =>
      tx.updateTable("application").set({ state: "documents_failed", failure, updated_at: at }).where("candidate_id", "=", candidateId).where("id", "=", id).where("details_deleted_at", "is", null).execute()
    )
  }

  /**
   * A blocked document (AC 5.3): earlier documents are removed so nothing
   * stale can be downloaded, and the Application does not proceed.
   */
  async markBlocked(id: string, version: number, kind: DocumentKind, claim: string, at: Date): Promise<string[]> {
    return this.tenant.run(async (trx, candidateId) => {
      if (!(await lockLive(trx, candidateId, id))) return []
      // SEC-408: return the removed rows' storage names so the caller deletes the files.
      const removed = await trx
        .deleteFrom("tailored_document")
        .where("candidate_id", "=", candidateId)
        .where("application_id", "=", id)
        .returning(["pdf_storage_name", "docx_storage_name"])
        .execute()
      await trx
        .updateTable("application")
        .set({ state: "documents_blocked", career_profile_version: version, blocked_document: kind, blocked_claim: claim, failure: null, updated_at: at })
        .where("candidate_id", "=", candidateId)
        .where("id", "=", id)
        .execute()
      return removed.flatMap((row) => [row.pdf_storage_name, row.docx_storage_name])
    })
  }

  /** Every storage name the scope's Candidate's tailored_document rows reference (SEC-408 startup sweep). */
  async referencedStorageNames(): Promise<Set<string>> {
    const rows = await this.tenant.run((tx, candidateId) => tx.selectFrom("tailored_document").select(["pdf_storage_name", "docx_storage_name"]).where("candidate_id", "=", candidateId).execute())
    return new Set(rows.flatMap((row) => [row.pdf_storage_name, row.docx_storage_name]))
  }

  /**
   * Replaces both documents and marks the Application ready, in one transaction.
   * Returns the storage names the caller must remove: the replaced ones, or,
   * when the details were deleted while the documents were generated (SEC-701),
   * the new ones, which are then not recorded.
   */
  async recordDocuments(id: string, version: number, documents: readonly StoredDocument[], at: Date): Promise<{ recorded: boolean; remove: string[] }> {
    return this.tenant.run(async (trx, candidateId) => {
      if (!(await lockLive(trx, candidateId, id))) return { recorded: false, remove: documents.flatMap((document) => [document.pdfStorageName, document.docxStorageName]) }
      const previous = await trx
        .selectFrom("tailored_document")
        .select(["pdf_storage_name", "docx_storage_name"])
        .where("candidate_id", "=", candidateId)
        .where("application_id", "=", id)
        .execute()
      await trx.deleteFrom("tailored_document").where("candidate_id", "=", candidateId).where("application_id", "=", id).execute()
      for (const document of documents) {
        await trx
          .insertInto("tailored_document")
          .values({
            id: randomUUID(),
            candidate_id: candidateId,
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
        .where("candidate_id", "=", candidateId)
        .where("id", "=", id)
        .execute()
      return { recorded: true, remove: previous.flatMap((row) => [row.pdf_storage_name, row.docx_storage_name]) }
    })
  }

  approvedProfile() {
    return this.tenant.run((tx, candidateId) =>
      tx.selectFrom("career_profile_version").select(["version", "sections"]).where("candidate_id", "=", candidateId).where("status", "=", "approved").executeTakeFirst()
    )
  }

  /** The Candidate's contact row; a Candidate with none yet (before onboarding, slice C) reads as empty. */
  async readContact(): Promise<{ full_name: string; lines: string[] }> {
    const row = await this.tenant.run((tx, candidateId) => tx.selectFrom("candidate_contact").select(["full_name", "lines"]).where("candidate_id", "=", candidateId).executeTakeFirst())
    return row ?? { full_name: "", lines: [] }
  }

  async updateContact(fullName: string, lines: readonly string[], at: Date): Promise<void> {
    await this.tenant.run((tx, candidateId) =>
      tx
        .insertInto("candidate_contact")
        .values({ candidate_id: candidateId, full_name: fullName, lines: JSON.stringify(lines), updated_at: at })
        .onConflict((oc) => oc.column("candidate_id").doUpdateSet({ full_name: fullName, lines: JSON.stringify(lines), updated_at: at }))
        .execute()
    )
  }
}

/** Locks the Application row (the lock deletion takes) and says whether its details are still there. */
async function lockLive(trx: CandidateTx, candidateId: string, id: string): Promise<boolean> {
  const row = await trx.selectFrom("application").select("details_deleted_at").where("candidate_id", "=", candidateId).where("id", "=", id).forUpdate().executeTakeFirst()
  return row !== undefined && row.details_deleted_at === null
}
