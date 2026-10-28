import { FileText } from "lucide-react"

import { applicationCopy } from "@/entities/application"
import { Button } from "@/shared/ui/button"
import { ButtonSpinner } from "@/shared/ui/button-spinner"
import { usePrepareApplication } from "../model/use-prepare-application"

/**
 * C-DOC-11: "Prepare documents" on a ranked posting, named "Prepare documents for {role} at {company}" when both are known.
 * Apply anyway: on a skipped or excluded posting it reads "Prepare documents anyway" and is the outline variant.
 */
export function PrepareDocumentsButton({
  jobPostingId,
  role,
  company,
  anyway = false,
}: {
  jobPostingId: string
  role: string | null
  company: string | null
  anyway?: boolean
}) {
  const { prepare, isPreparing } = usePrepareApplication()
  const label = anyway ? applicationCopy.prepareAnyway : applicationCopy.prepare
  const named = anyway ? applicationCopy.prepareAnywayFor : applicationCopy.prepareFor
  return (
    <Button
      variant={anyway ? "outline" : undefined}
      onClick={() => prepare(jobPostingId)}
      aria-busy={isPreparing}
      disabled={isPreparing}
      aria-label={role && company ? named(role, company) : undefined}
    >
      {isPreparing ? <ButtonSpinner /> : <FileText aria-hidden="true" />}
      {label}
    </Button>
  )
}
