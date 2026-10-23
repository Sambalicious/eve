import type { Kysely } from "kysely"

import type { Database } from "../db/schema.js"
import type { StoredFileRow } from "./storage-migrate.js"

/**
 * Every stored file the database names, with its owner and recorded SHA-256.
 * Read with the migration owner role (it bypasses RLS: storage:migrate is
 * system work over all Candidates). A failed upload may never have written its
 * file, so only its absence is tolerated.
 */
export async function storedFileRows(db: Kysely<Database>): Promise<StoredFileRow[]> {
  const resumes = await db.selectFrom("resume_upload").select(["candidate_id", "storage_name", "sha256", "status"]).execute()
  const documents = await db.selectFrom("tailored_document").select(["candidate_id", "pdf_storage_name", "docx_storage_name", "pdf_sha256", "docx_sha256"]).execute()
  return [
    ...resumes.map((row): StoredFileRow => ({ candidateId: row.candidate_id, area: "resumes", storageName: row.storage_name, sha256: row.sha256, required: row.status !== "failed" })),
    ...documents.flatMap((row): StoredFileRow[] => [
      { candidateId: row.candidate_id, area: "documents", storageName: row.pdf_storage_name, sha256: row.pdf_sha256, required: true },
      { candidateId: row.candidate_id, area: "documents", storageName: row.docx_storage_name, sha256: row.docx_sha256, required: true },
    ]),
  ]
}
