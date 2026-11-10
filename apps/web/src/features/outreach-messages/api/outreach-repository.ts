import { apiRequest } from "@/shared/api"
// TODO(integration): import from @eve/contracts instead of the local shim.
import {
  applicationOutreachPath,
  applicationOutreachReaderNamePath,
  applicationOutreachWritePath,
  parseOutreachItem,
  parseOutreachResponse,
  parseReaderNameRequest,
  type OutreachItem,
  type OutreachKind,
  type OutreachResponse,
} from "@/shared/lib/outreach-contracts"

/** `GET /v1/applications/:id/outreach` (`api-contract.md` 4.1). No CSRF, no body. */
export async function fetchOutreach(applicationId: string): Promise<OutreachResponse> {
  const response = await apiRequest(applicationOutreachPath(applicationId))
  return parseOutreachResponse(await response.json())
}

/**
 * `POST …/outreach/:kind/write` (4.2). No body and no content-type. Never
 * retried automatically: one press is one paid Run.
 */
export async function startOutreachRun(applicationId: string, kind: OutreachKind, csrfToken: string): Promise<OutreachItem> {
  const response = await apiRequest(applicationOutreachWritePath(applicationId, kind), { method: "POST", csrfToken })
  return parseOutreachItem(await response.json())
}

/** `PUT …/outreach/:kind/reader-name` (4.3). No model call; the text comes back recomposed. */
export async function saveOutreachReaderName(
  applicationId: string,
  kind: OutreachKind,
  readerName: string | null,
  csrfToken: string
): Promise<OutreachItem> {
  const response = await apiRequest(applicationOutreachReaderNamePath(applicationId, kind), {
    method: "PUT",
    csrfToken,
    json: parseReaderNameRequest({ readerName }),
  })
  return parseOutreachItem(await response.json())
}
