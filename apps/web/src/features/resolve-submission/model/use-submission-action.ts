import { useMutation, useQueryClient } from "@tanstack/react-query"

import {
  applicationsQueryKey,
  submissionQueryKey,
  submitAction,
  submitReasonAction,
  type Submission,
  type SubmissionAction,
  type SubmissionReasonAction,
} from "@/entities/application"
import { ensureCsrfToken } from "@/entities/session"
import { ApiError } from "@/shared/api"
import { toastActionFailed } from "@/shared/lib/action-failed"

export type ActionRequest =
  | { readonly action: SubmissionAction; readonly id: string }
  | { readonly action: SubmissionReasonAction; readonly id: string; readonly reason: string }

interface Options {
  /** C-ERR-2 action phrase for a network or server failure, e.g. "mark this confirmed". */
  readonly failure: string
  readonly onDone: (submission: Submission) => void
  /** A contract refusal (4xx with a code). Return true when handled; otherwise C-ERR-2 shows. */
  readonly onRefused?: (error: ApiError) => boolean
}

/**
 * One of the Candidate's submission actions. On success every submission and
 * Application query refetches, so the lists, counts and status update; the
 * backend's state wins over the screen.
 */
export function useSubmissionAction({ failure, onDone, onRefused }: Options) {
  const queryClient = useQueryClient()
  const mutation = useMutation({
    mutationFn: async (request: ActionRequest) => {
      const csrfToken = await ensureCsrfToken(queryClient)
      return "reason" in request
        ? submitReasonAction(request.action, request.id, request.reason, csrfToken)
        : submitAction(request.action, request.id, csrfToken)
    },
    onSuccess: async (submission) => {
      onDone(submission)
      await refreshSubmissions(queryClient)
    },
    onError: (error) => {
      // The screen may be stale (another tab); the backend's state wins.
      void refreshSubmissions(queryClient)
      if (error instanceof ApiError && error.code && error.status < 500 && onRefused?.(error)) return
      toastActionFailed(failure)
    },
  })
  return { run: mutation.mutate, isPending: mutation.isPending }
}

export async function refreshSubmissions(queryClient: ReturnType<typeof useQueryClient>) {
  await Promise.all([
    queryClient.invalidateQueries({ queryKey: submissionQueryKey }),
    queryClient.invalidateQueries({ queryKey: applicationsQueryKey }),
  ])
}
