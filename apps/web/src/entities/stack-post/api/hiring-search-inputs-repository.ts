import { apiRequest } from "@/shared/api"
import {
  HIRING_SEARCH_INPUTS_PATH,
  type HiringSearchInputsResponse,
  hiringSearchInputsResponseSchema,
} from "@/shared/lib/hiring-contracts"

/**
 * `GET /v1/stack-posts/hiring-search-inputs` (EPIC-0007 api-contract.md,
 * Phase 1, D19): the session Candidate's hint terms in AC 2.5 order, and the
 * excluded relocation countries by display name in stored order. Read-only;
 * never carries the Role family choice.
 */
export async function fetchHiringSearchInputs(): Promise<HiringSearchInputsResponse> {
  return hiringSearchInputsResponseSchema.parse(await (await apiRequest(HIRING_SEARCH_INPUTS_PATH)).json())
}
