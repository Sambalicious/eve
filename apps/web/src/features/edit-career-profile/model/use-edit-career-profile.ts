import { useState } from "react"
import { useMutation, useQueryClient } from "@tanstack/react-query"

import {
  careerProfileCopy,
  careerProfileQueryKey,
  discardDraft,
  saveDraft,
  type DraftContent,
} from "@/entities/career-profile"
import { ensureCsrfToken } from "@/entities/session"
import { hasErrorCode } from "@/shared/api"
import { toastActionFailed, toastSuccess } from "@/shared/lib/action-failed"

/** "Save draft": creates version n+1 from the version in use, or updates the one draft. */
export function useSaveDraft({ onSaved }: { onSaved: () => void }) {
  const queryClient = useQueryClient()
  const [refusal, setRefusal] = useState<string | null>(null)
  const mutation = useMutation({
    mutationFn: async (content: DraftContent) => saveDraft(content, await ensureCsrfToken(queryClient)),
    onMutate: () => setRefusal(null),
    onSuccess: async (draft) => {
      await queryClient.invalidateQueries({ queryKey: careerProfileQueryKey })
      toastSuccess(careerProfileCopy.draftSaved(draft.version))
      onSaved()
    },
    onError: (error) => {
      // A rule refusal stays inline; the contract message is the only copy for it.
      if (hasErrorCode(error, "resume_drafting_in_progress")) return setRefusal(error.message)
      toastActionFailed("save the draft")
    },
  })
  return { save: mutation.mutate, isSaving: mutation.isPending, refusal }
}

/** "Discard draft" after C-CONFIRM-17. The approved version stays in use. */
export function useDiscardDraft(version: number) {
  const queryClient = useQueryClient()
  const [isConfirming, setIsConfirming] = useState(false)
  const mutation = useMutation({
    mutationFn: async () => discardDraft(version, await ensureCsrfToken(queryClient)),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: careerProfileQueryKey })
      setIsConfirming(false)
    },
    onError: (error) => {
      setIsConfirming(false)
      if (hasErrorCode(error, "not_found")) {
        void queryClient.invalidateQueries({ queryKey: careerProfileQueryKey })
        return
      }
      toastActionFailed("discard the draft")
    },
  })
  return { isConfirming, setIsConfirming, discard: () => mutation.mutate(), isDiscarding: mutation.isPending }
}
