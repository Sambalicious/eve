import { CircleAlert } from "lucide-react"

import { Alert, AlertAction, AlertTitle } from "@/shared/ui/alert"
import { Button } from "@/shared/ui/button"

/**
 * C-ERR-1, shown at the top of the content area when a page's data fails to
 * load. A page with a copy deck passes its keyed strings; the defaults are C-ERR-1.
 */
export function LoadErrorAlert({
  onRetry,
  title = "Couldn't load this page.",
  retryLabel = "Try again",
}: {
  onRetry: () => void
  title?: string
  retryLabel?: string
}) {
  return (
    <Alert variant="destructive">
      <CircleAlert aria-hidden="true" />
      <AlertTitle>{title}</AlertTitle>
      <AlertAction>
        <Button variant="outline" size="sm" onClick={onRetry}>
          {retryLabel}
        </Button>
      </AlertAction>
    </Alert>
  )
}
