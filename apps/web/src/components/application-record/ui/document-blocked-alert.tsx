import { CircleX } from "lucide-react"

import { applicationCopy, type DocumentKind } from "@/entities/application"
import { Alert, AlertDescription, AlertTitle } from "@/shared/ui/alert"

/** C-DOC-3, destructive. The claim line is shown when the backend returns the claim; it is plain text. */
export function DocumentBlockedAlert({ document, claim }: { document: DocumentKind; claim: string | null }) {
  return (
    <Alert variant="destructive">
      <CircleX aria-hidden="true" />
      <AlertTitle>{applicationCopy.blocked.title}</AlertTitle>
      <AlertDescription className="flex flex-col gap-1 text-pretty [&_p:not(:last-child)]:mb-0">
        <p>{applicationCopy.blocked.text(document)}</p>
        {claim && <p className="[overflow-wrap:anywhere]">{applicationCopy.blocked.claim(claim)}</p>}
      </AlertDescription>
    </Alert>
  )
}
