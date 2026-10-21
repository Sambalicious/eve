import {
  DELETE_DETAILS_PATH,
  deleteDetailsResponseSchema,
  MINIMAL_RECORDS_PATH,
  minimalRecordPath,
  minimalRecordsResponseSchema,
} from "@eve/contracts"

import { apiRequest } from "@/shared/api"
import type { RequisitionRecord } from "../model/requisition-record"

export async function fetchRequisitionRecords(): Promise<RequisitionRecord[]> {
  const response = await apiRequest(MINIMAL_RECORDS_PATH)
  return minimalRecordsResponseSchema.parse(await response.json()).records.map((r) => ({ ...r }))
}

/** Deletes the detailed records of up to 100 Applications; returns how many were deleted now (already-deleted ones don't count). */
export async function deleteDetailedRecords(applicationIds: readonly string[], csrfToken: string): Promise<number> {
  const response = await apiRequest(DELETE_DETAILS_PATH, { method: "POST", csrfToken, json: { applicationIds } })
  return deleteDetailsResponseSchema.parse(await response.json()).deletedCount
}

/** Removes a minimal record, so the requisition can be applied to again. */
export async function clearRequisitionRecord(applicationId: string, csrfToken: string): Promise<void> {
  await apiRequest(minimalRecordPath(encodeURIComponent(applicationId)), { method: "DELETE", csrfToken })
}
