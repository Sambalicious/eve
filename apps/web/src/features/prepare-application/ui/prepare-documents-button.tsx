import { FileText } from "lucide-react"

import { applicationCopy } from "@/entities/application"
import { Button } from "@/shared/ui/button"
import { ButtonSpinner } from "@/shared/ui/button-spinner"
import { usePrepareApplication } from "../model/use-prepare-application"

/** C-DOC-11: "Prepare documents" on a ranked posting, named "Prepare documents for {role} at {company}" when both are known. */
export function PrepareDocumentsButton({
  jobPostingId,
  role,
  company,
}: {
  jobPostingId: string
  role: string | null
  company: string | null
}) {
  const { prepare, isPreparing } = usePrepareApplication()
  return (
    <Button
      onClick={() => prepare(jobPostingId)}
      aria-busy={isPreparing}
      disabled={isPreparing}
      aria-label={role && company ? applicationCopy.prepareFor(role, company) : undefined}
    >
      {isPreparing ? <ButtonSpinner /> : <FileText aria-hidden="true" />}
      {applicationCopy.prepare}
    </Button>
  )
}
