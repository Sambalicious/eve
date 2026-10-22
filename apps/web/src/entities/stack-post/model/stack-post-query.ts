import { queryOptions } from "@tanstack/react-query"

import { fetchAlertFeeds, fetchStackPosts } from "../api/stack-post-repository"

export const alertFeedsQueryKey = ["stack-posts", "alert-feeds"] as const
export const stackPostsQueryKey = ["stack-posts", "posts"] as const

export function alertFeedsQueryOptions() {
  return queryOptions({ queryKey: alertFeedsQueryKey, queryFn: fetchAlertFeeds })
}

/** One page of Stack posts. The previous page stays on screen while the next loads (design-spec F6 step 3). */
export function stackPostsQueryOptions(page: number) {
  return queryOptions({
    queryKey: [...stackPostsQueryKey, page] as const,
    queryFn: () => fetchStackPosts(page),
    placeholderData: (previous) => previous,
  })
}
