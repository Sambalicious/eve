import { useMutation, useQueryClient } from "@tanstack/react-query"

import { candidateSettingsQueryKey, setWorkAuthorization } from "@/entities/candidate-settings"
import { ensureCsrfToken } from "@/entities/session"
import { toastActionFailed, toastSuccess } from "@/shared/lib/action-failed"

/** "Saved." toast from the copy catalogue (Approved Answers and settings). */
const SAVED = "Saved."

export function useSaveWorkAuthorization() {
  const queryClient = useQueryClient()
  const mutation = useMutation({
    mutationFn: async (workAuthorization: string) =>
      setWorkAuthorization(workAuthorization, await ensureCsrfToken(queryClient)),
    onSuccess: (settings) => {
      queryClient.setQueryData(candidateSettingsQueryKey, settings)
      toastSuccess(SAVED)
    },
    onError: () => toastActionFailed("save your settings"),
  })
  return { save: mutation.mutate, isSaving: mutation.isPending }
}
