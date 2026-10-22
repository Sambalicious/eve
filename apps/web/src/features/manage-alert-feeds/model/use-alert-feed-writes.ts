import { useMutation, useQueryClient } from "@tanstack/react-query"

import {
  alertFeedsQueryKey,
  registerAlertFeed,
  removeAlertFeed,
  saveAlertFeedVerification,
  stackPostsCopy as c,
  stackPostsQueryKey,
  type AlertFeeds,
} from "@/entities/stack-post"
import { ensureCsrfToken } from "@/entities/session"
import { toastSuccess } from "@/shared/lib/action-failed"
import { toWriteFailure, type WriteFailure } from "./write-failure"

type Handlers<T> = { onDone: (result: T) => void; onFailed: (failure: WriteFailure) => void }

/** PUT the verification. Success replaces the cached Alert feeds and toasts C-SP-VERIFY-SAVED. */
export function useSaveVerification() {
  const queryClient = useQueryClient()
  const mutation = useMutation({
    mutationFn: async (input: { verifiedOn: string; verificationBasis: string }) =>
      saveAlertFeedVerification(input, await ensureCsrfToken(queryClient)),
    onSuccess: (feeds) => {
      queryClient.setQueryData(alertFeedsQueryKey, feeds)
      void queryClient.invalidateQueries({ queryKey: stackPostsQueryKey })
      toastSuccess(c.verifySaved)
    },
  })
  const save = (input: { verifiedOn: string; verificationBasis: string }, handlers: Handlers<AlertFeeds>) =>
    mutation.mutate(input, { onSuccess: handlers.onDone, onError: (error) => handlers.onFailed(toWriteFailure(error)) })
  return { save, isSaving: mutation.isPending }
}

/**
 * POST a feed. The full URL in the 201 is dropped by the repository; the new
 * row is appended from the label, mask and last-read time only (D-E5-5). Posts
 * refetch so items stored by the registration fetch appear.
 */
export function useRegisterFeed() {
  const queryClient = useQueryClient()
  const mutation = useMutation({
    mutationFn: async (input: { url: string; label: string | null }) => registerAlertFeed(input, await ensureCsrfToken(queryClient)),
    onSuccess: ({ feed }) => {
      queryClient.setQueryData<AlertFeeds>(alertFeedsQueryKey, (current) =>
        current && { ...current, feeds: [...current.feeds.filter((f) => f.id !== feed.id), feed] }
      )
      void queryClient.invalidateQueries({ queryKey: alertFeedsQueryKey })
      void queryClient.invalidateQueries({ queryKey: stackPostsQueryKey })
      toastSuccess(c.feedAdded)
    },
  })
  const register = (input: { url: string; label: string | null }, handlers: Handlers<unknown>) =>
    mutation.mutate(input, { onSuccess: handlers.onDone, onError: (error) => handlers.onFailed(toWriteFailure(error)) })
  return { register, isRegistering: mutation.isPending }
}

/** DELETE a feed. Its posts stay and read "Removed feed", so posts refetch too. */
export function useRemoveFeed() {
  const queryClient = useQueryClient()
  const mutation = useMutation({
    mutationFn: async (id: string) => removeAlertFeed(id, await ensureCsrfToken(queryClient)),
    onSuccess: (_, id) => {
      queryClient.setQueryData<AlertFeeds>(alertFeedsQueryKey, (current) =>
        current && { ...current, feeds: current.feeds.filter((f) => f.id !== id) }
      )
      void queryClient.invalidateQueries({ queryKey: alertFeedsQueryKey })
      void queryClient.invalidateQueries({ queryKey: stackPostsQueryKey })
      toastSuccess(c.removeDone)
    },
  })
  const remove = (id: string, handlers: Handlers<unknown>) =>
    mutation.mutate(id, { onSuccess: handlers.onDone, onError: (error) => handlers.onFailed(toWriteFailure(error)) })
  return { remove, isRemoving: mutation.isPending }
}
