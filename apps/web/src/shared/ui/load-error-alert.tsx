import { CircleAlert } from "lucide-react"

import { Alert, AlertAction, AlertTitle } from "@/shared/ui/alert"
import { Button } from "@/shared/ui/button"

/** C-ERR-1, shown at the top of the content area when a page's data fails to load. */
export function LoadErrorAlert({ onRetry }: { onRetry: () => void }) {
  return (
    <Alert variant="destructive">
      <CircleAlert aria-hidden="true" />
      <AlertTitle>Couldn't load this page.</AlertTitle>
      <AlertAction>
        <Button variant="outline" size="sm" onClick={onRetry}>
          Try again
        </Button>
      </AlertAction>
    </Alert>
  )
}
