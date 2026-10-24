import { useMutation, useQueryClient } from "@tanstack/react-query"

import { jobPostingsQueryKey, pasteJobLink, type JobPosting } from "@/entities/job-posting"
import { ensureCsrfToken } from "@/entities/session"
import { hasErrorCode } from "@/shared/api"
import { toastActionFailed, toastSuccess } from "@/shared/lib/action-failed"
import { LINK_EMPTY, LINK_INVALID } from "./job-link"

/** C-LINK-1. */
export const LINK_ACCEPTED =
  "Checking the link. It goes through the same Eligibility, Match, duplicate and cap rules as discovered postings."

export type PasteOutcome =
  | { kind: "created"; posting: JobPosting }
  | { kind: "existing"; posting: JobPosting }
  | { kind: "refused"; message: string }

/**
 * Sends a pasted link. A new posting clears the field and shows C-LINK-1; an
 * already stored one shows C-LINK-2 inline; a refusal shows its message
 * inline. Network and server failures toast C-ERR-2 and keep the field.
 *
 * Not built here: the pause variants C-LINK-5 to C-LINK-7 and C-LINK-9/9a need
 * the automation state, which has no endpoint until slice 7 (frontend report).
 */
export function usePasteJobLink({ onOutcome }: { onOutcome: (outcome: PasteOutcome) => void }) {
  const queryClient = useQueryClient()
  const mutation = useMutation({
    mutationFn: async (url: string) => pasteJobLink(url, await ensureCsrfToken(queryClient)),
    onSuccess: ({ created, posting }) => {
      void queryClient.invalidateQueries({ queryKey: jobPostingsQueryKey })
      // EPIC-0006 B7: a hidden result gets the inline line instead of the toast (one message, not two).
      if (created && posting.hiddenReason === null) toastSuccess(LINK_ACCEPTED)
      onOutcome({ kind: created ? "created" : "existing", posting })
    },
    onError: (error) => {
      if (hasErrorCode(error, "job_link_empty")) return onOutcome({ kind: "refused", message: LINK_EMPTY })
      if (hasErrorCode(error, "job_link_invalid")) return onOutcome({ kind: "refused", message: LINK_INVALID })
      toastActionFailed("check the link")
    },
  })
  return { paste: mutation.mutate, isPasting: mutation.isPending }
}
