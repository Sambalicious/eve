import { useState } from "react"
import { Link } from "react-router-dom"

import { applicationCopy } from "@/entities/application"
import { Button } from "@/shared/ui/button"
import { ButtonSpinner } from "@/shared/ui/button-spinner"
import { useGenerateDocuments } from "../model/use-generate-documents"

/**
 * "Generate documents" / "Generate again". OPEN[designer] FE4-6: the spec has
 * no label for starting or retrying generation; these are the plain verbs.
 * A missing name shows the contract message with a link to Settings > Contact details.
 */
export function GenerateDocumentsButton({ applicationId, isRetry }: { applicationId: string; isRetry: boolean }) {
  const [contactMissing, setContactMissing] = useState(false)
  const { generate, isStarting } = useGenerateDocuments(applicationId, { onContactMissing: () => setContactMissing(true) })
  return (
    <div className="flex flex-col items-start gap-2">
      <Button
        onClick={() => {
          setContactMissing(false)
          generate()
        }}
        aria-busy={isStarting}
        disabled={isStarting}
        variant={isRetry ? "outline" : "default"}
      >
        {isStarting && <ButtonSpinner />}
        {isRetry ? "Generate again" : "Generate documents"}
      </Button>
      {contactMissing && (
        <p role="alert" className="text-sm text-destructive-text">
          {applicationCopy.contactMissing}{" "}
          <Link to="/settings#contact" className="underline underline-offset-4">
            Add contact details
          </Link>
        </p>
      )}
    </div>
  )
}
