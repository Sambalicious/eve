import { randomUUID } from "node:crypto"

import { Injectable } from "@nestjs/common"
import { sql } from "../db/sql.js"

import { CandidateScope } from "../db/candidate-scope.js"
import { visibilityFactsOf } from "../discovery/discovery.repository.js"
import { type VisibilityContext, hiddenReason, visibilityContext, visibleSql } from "../discovery/visibility.js"
import type { ApplicationState, JobPostingStatus } from "../db/schema.js"
import { type CandidateTx, TenantDatabase } from "../db/tenant-database.js"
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

export type CreateOutcome = Readonly<{ outcome: "not_found" } | { outcome: "hidden" } | { outcome: "not_eligible" } | { outcome: "ok"; id: string; created: boolean }>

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
   * SEC-003: the status check and the insert are one transaction. It takes the
   * Job criteria row FOR SHARE first, the lock order the save (FOR UPDATE) and
   * the evaluator (FOR SHARE) use, so a save that is re-deciding this posting
   * finishes first and a save that starts later waits for this commit. The
   * posting is read after the lock, so it shows the committed decision.
   *
   * Apply anyway: a skipped or excluded posting also becomes an Application,
   * marked with `candidate_override_at` so submission does not drop it. A
   * hidden posting, or one still being checked or whose evaluation failed, is
   * refused.
   */
  async createIfRanked(postingId: string, at: Date): Promise<CreateOutcome> {
    return this.tenant.run(async (trx, candidateId) => {
      await applyTransactionTimeouts(trx, CREATE_TIMEOUTS)
      // EPIC-0006: the visibility context comes from the same criteria row, FOR SHARE (AC-3.9 serialisation).
      const ctx = await visibilityContext(trx, candidateId, at, "share")
      const posting = await trx
        .selectFrom("candidate_posting as cp")
        .innerJoin("job_posting as p", "p.id", "cp.job_posting_id")
        .select(["cp.job_posting_id", "cp.status", "p.title_folded", "p.prefilter_skip", "p.role_family", "p.seniority_marker", "p.posted_at"])
        .where("cp.candidate_id", "=", candidateId)
        .where("cp.job_posting_id", "=", postingId)
        .executeTakeFirst()
      if (!posting) return { outcome: "not_found" } as const
      // Contract order: not held 404, then hidden 409 posting_hidden (even with an existing Application), then not applicable.
      if (hiddenReason(visibilityFactsOf(posting), ctx) !== null) return { outcome: "hidden" } as const
      if (!isApplicableStatus(posting.status)) return { outcome: "not_eligible" } as const
      const result = await this.insertOnce(trx, postingId, at, ctx)
      return result ? ({ outcome: "ok", ...result } as const) : ({ outcome: "not_eligible" } as const)
    })
  }

  /**
   * One Application per requisition key per Candidate (CONTEXT: never apply
   * twice). The insert copies the posting only while the scope's Candidate's
   * `candidate_posting` row is ranked, skipped or excluded (SEC-003, item 6;
   * apply anyway); a non-ranked one sets `candidate_override_at`. A concurrent
   * create of the same key loses on the unique index and reads the winner.
   * Undefined when the posting can't be applied to and no Application exists.
   */
  async insertOnce(trx: CandidateTx, postingId: string, at: Date, ctx?: VisibilityContext): Promise<{ id: string; created: boolean } | undefined> {
    const candidateId = CandidateScope.require()
    const visible = visibleSql("p", ctx ?? (await visibilityContext(trx, candidateId, at)))
    const { rows } = await sql<{ id: string }>`
      insert into application (id, candidate_id, job_posting_id, application_url, requisition_id, company, role_title, state,
                               career_profile_version, blocked_document, blocked_claim, failure, created_at, updated_at,
                               candidate_override_at)
      select ${randomUUID()}::uuid, cp.candidate_id, p.id, p.application_url, p.requisition_id, p.company, p.title, 'prepared',
             null, null, null, null, ${at}, ${at},
             case when cp.status = 'ranked' then null else ${at}::timestamptz end
      from job_posting p
      join candidate_posting cp on cp.job_posting_id = p.id and cp.candidate_id = ${candidateId}::uuid
      where p.id = ${postingId} and cp.status in ('ranked', 'skipped', 'excluded') and ${visible}
      on conflict (candidate_id, application_url, requisition_id) do nothing
      returning id`.execute(trx)
    if (rows[0]) return { id: rows[0].id, created: true }
    const existing = await trx
      .selectFrom("application")
      .innerJoin("job_posting", (join) =>
        join.onRef("job_posting.application_url", "=", "application.application_url").onRef("job_posting.requisition_id", "=", "application.requisition_id")
      )
      .select("application.id")
      .where("application.candidate_id", "=", candidateId)
      .where("job_posting.id", "=", postingId)
      .executeTakeFirst()
    return existing ? { id: existing.id, created: false } : undefined
  }

  findApplication(id: string) {
    return this.tenant.run((tx, candidateId) => tx.selectFrom("application").selectAll().where("candidate_id", "=", candidateId).where("id", "=", id).executeTakeFirst())
  }

  listApplications() {
    return this.tenant.run((tx, candidateId) =>
      tx.selectFrom("application").selectAll().where("candidate_id", "=", candidateId).orderBy("created_at", "desc").orderBy("id").limit(500).execute()
    )
  }

  /** E5.7: every Application whose details exist (application_live_created_idx); the retention filter narrows it in code with the job's date rule. */
  listLiveApplications() {
    return this.tenant.run((tx, candidateId) =>
      tx.selectFrom("application").selectAll().where("candidate_id", "=", candidateId).where("details_deleted_at", "is", null).orderBy("created_at").orderBy("id").execute()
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
