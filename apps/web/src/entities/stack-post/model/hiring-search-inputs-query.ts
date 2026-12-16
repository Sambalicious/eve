import { queryOptions } from "@tanstack/react-query"

import { fetchHiringSearchInputs } from "../api/hiring-search-inputs-repository"

export const hiringSearchInputsQueryKey = ["stack-posts", "hiring-search-inputs"] as const

/** Read once per page load, like Job criteria (AC 3.8): a settings save shows on the next load. */
export function hiringSearchInputsQueryOptions() {
  return queryOptions({ queryKey: hiringSearchInputsQueryKey, queryFn: fetchHiringSearchInputs })
}
