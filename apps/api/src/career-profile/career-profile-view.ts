import type {
  CareerProfileResponse,
  CareerProfileVersion,
  CareerProfileVersionSummary,
  ResumeDrafting,
} from "@job-assistant/contracts"
import { resumeDraftingFailureSchema } from "@job-assistant/contracts"

import type { ResumeUploadRow, VersionRow } from "./career-profile.repository.js"

export function toSummary(row: VersionRow): CareerProfileVersionSummary {
  return {
    version: row.version,
    status: row.status,
    source: row.source,
    createdAt: row.created_at.toISOString(),
    approvedAt: row.approved_at?.toISOString() ?? null,
  }
}

export function toVersion(row: VersionRow): CareerProfileVersion {
  return { ...toSummary(row), sections: row.sections, droppedFactCount: row.rejected_fact_count }
}

/** Shows the latest upload while it drafts, and after it failed until a newer draft exists. */
export function toDrafting(upload: ResumeUploadRow | undefined, draft: VersionRow | undefined): ResumeDrafting | null {
  if (!upload || upload.status === "drafted") return null
  if (upload.status === "failed" && draft && draft.created_at > upload.started_at) return null
  const reason = resumeDraftingFailureSchema.safeParse(upload.failure_reason)
  return {
    status: upload.status,
    filename: upload.original_filename,
    startedAt: upload.started_at.toISOString(),
    failureReason: upload.status === "failed" && reason.success ? reason.data : null,
  }
}

export function toProfileResponse(versions: VersionRow[], upload: ResumeUploadRow | undefined): CareerProfileResponse {
  const inUse = versions.find((row) => row.status === "approved")
  const draft = versions.find((row) => row.status === "draft")
  return {
    inUse: inUse ? toVersion(inUse) : null,
    draft: draft ? toVersion(draft) : null,
    drafting: toDrafting(upload, draft),
    history: versions.map(toSummary),
  }
}
