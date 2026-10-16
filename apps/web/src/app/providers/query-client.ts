import { MutationCache, QueryCache, QueryClient } from "@tanstack/react-query"

import { ApiError, isUnauthorizedError, type ApiRequestMeta } from "@/shared/api"

const MAX_RETRIES = 2

/**
 * One QueryClient for the app. Any API call that returns 401 calls
 * `onUnauthorized`, unless its query or mutation handles 401 itself.
 * Client errors (4xx) are not retried: repeating them cannot succeed.
 */
export function createAppQueryClient(onUnauthorized: (error: ApiError) => void) {
  const reportUnauthorized = (error: unknown, meta: ApiRequestMeta | undefined) => {
    if (isUnauthorizedError(error) && !meta?.handlesUnauthorized) onUnauthorized(error)
  }

  return new QueryClient({
    queryCache: new QueryCache({
      onError: (error, query) => reportUnauthorized(error, query.meta),
    }),
    mutationCache: new MutationCache({
      onError: (error, _variables, _context, mutation) =>
        reportUnauthorized(error, mutation.meta),
    }),
    defaultOptions: {
      queries: { retry: shouldRetry },
    },
  })
}

function shouldRetry(failureCount: number, error: unknown): boolean {
  const isClientError = error instanceof ApiError && error.status < 500
  return !isClientError && failureCount < MAX_RETRIES
}
