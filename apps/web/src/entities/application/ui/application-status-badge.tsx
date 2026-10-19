import { CircleX, FileCheck, LoaderCircle, TriangleAlert } from "lucide-react"

import { Badge } from "@/shared/ui/badge"
import { applicationCopy } from "../model/copy"
import type { ApplicationState } from "../model/application"

/**
 * Status badge for a slice 4 Application. "Prepared for you" and the spinning
 * info badge come from the status vocabulary. OPEN[designer] FE4-2: there is
 * no label for a prepared Application without documents, a blocked document,
 * or a failed generation; those use "Prepared for you", "Document blocked"
 * (the C-DOC-3 title) and "Not generated".
 */
export function ApplicationStatusBadge({ state }: { state: ApplicationState }) {
  switch (state) {
    case "generating":
      return (
        <Badge variant="info">
          <LoaderCircle aria-hidden="true" className="animate-spin motion-reduce:animate-none" />
          {applicationCopy.generating}
        </Badge>
      )
    case "documents_blocked":
      return (
        <Badge variant="destructive">
          <CircleX aria-hidden="true" />
          {applicationCopy.blocked.title}
        </Badge>
      )
    case "documents_failed":
      return (
        <Badge variant="warning">
          <TriangleAlert aria-hidden="true" />
          Not generated
        </Badge>
      )
    case "prepared":
    case "documents_ready":
      return (
        <Badge variant="info">
          <FileCheck aria-hidden="true" />
          {applicationCopy.preparedForYou}
        </Badge>
      )
  }
}
