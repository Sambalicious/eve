import { FileText } from "lucide-react"

import { Button } from "@/shared/ui/button"
import { ButtonSpinner } from "@/shared/ui/button-spinner"
import { usePrepareApplication } from "../model/use-prepare-application"

/**
 * "Prepare documents" on a ranked posting. OPEN[designer] FE4-8: the spec only
 * names "Prepare as Manual Application" (unsupported systems, which also marks
 * it manual, slice 5); there's no label for preparing an automatic one. The
 * label says what this slice does: create the Application and open it.
 */
export function PrepareDocumentsButton({ jobPostingId }: { jobPostingId: string }) {
  const { prepare, isPreparing } = usePrepareApplication()
  return (
    <Button onClick={() => prepare(jobPostingId)} aria-busy={isPreparing} disabled={isPreparing}>
      {isPreparing ? <ButtonSpinner /> : <FileText aria-hidden="true" />}
      Prepare documents
    </Button>
  )
}
