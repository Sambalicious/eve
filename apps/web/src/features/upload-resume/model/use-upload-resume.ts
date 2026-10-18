import { useState } from "react"
import { useMutation, useQueryClient } from "@tanstack/react-query"

import { careerProfileCopy, careerProfileQueryKey, uploadResume } from "@/entities/career-profile"
import { ensureCsrfToken } from "@/entities/session"
import type { ApiErrorCode } from "@job-assistant/contracts"

import { ApiError } from "@/shared/api"
import { actionFailedMessage } from "@/shared/lib/action-failed"
import { isAcceptableResume } from "./resume-file"

/**
 * Refusals the backend returns for a rule, shown inline next to the drop zone
 * (design-spec, Errors). The catalogue has copy for the first three. The
 * others have no design copy, so the contract's exact message is shown
 * (OPEN[designer] in the frontend report).
 *
 * `resume_storage_unavailable` (503, contract v1.2.0) has no design copy either.
 * It is a 5xx action failure, so it keeps the generic C-ERR-2 below rather
 * than the contract message (OPEN[designer] in the frontend rerun report).
 */
const UPLOAD_REFUSALS: Partial<Record<ApiErrorCode, string>> = {
  resume_file_invalid: careerProfileCopy.wrongFile,
  payload_too_large: careerProfileCopy.wrongFile,
  unsupported_media_type: careerProfileCopy.wrongFile,
  ai_provider_not_approved: careerProfileCopy.uploadDisabled,
  resume_unreadable: careerProfileCopy.draftingFailed,
}
const CONTRACT_MESSAGE_REFUSALS: readonly ApiErrorCode[] = [
  "ai_provider_not_configured",
  "career_profile_draft_exists",
  "resume_drafting_in_progress",
]

/** Sends a resume for drafting. Other failures show C-ERR-2 inline, where the Candidate is looking. */
export function useUploadResume() {
  const queryClient = useQueryClient()
  const [refusal, setRefusal] = useState<string | null>(null)

  const mutation = useMutation({
    mutationFn: async (file: File) => uploadResume(file, await ensureCsrfToken(queryClient)),
    onMutate: () => setRefusal(null),
    onSuccess: (profile) => queryClient.setQueryData(careerProfileQueryKey, profile),
    onError: (error) => {
      setRefusal(refusalMessage(error))
      if (error instanceof ApiError && error.status === 409) {
        void queryClient.invalidateQueries({ queryKey: careerProfileQueryKey })
      }
    },
  })

  const upload = (file: File) => {
    if (!isAcceptableResume(file)) {
      setRefusal(careerProfileCopy.wrongFile)
      return
    }
    mutation.mutate(file)
  }

  return { upload, isUploading: mutation.isPending, refusal }
}

function refusalMessage(error: unknown): string {
  if (!(error instanceof ApiError) || error.code === null) return actionFailedMessage("upload your resume")
  const mapped = UPLOAD_REFUSALS[error.code]
  if (mapped) return mapped
  if (CONTRACT_MESSAGE_REFUSALS.includes(error.code)) return error.message
  return actionFailedMessage("upload your resume")
}
