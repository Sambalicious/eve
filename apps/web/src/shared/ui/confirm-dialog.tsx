import * as React from "react"

import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
} from "@/shared/ui/alert-dialog"
import { ButtonSpinner } from "@/shared/ui/button-spinner"

interface ConfirmDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
  title: string
  /** Empty for a confirmation whose title says everything. */
  body: string
  confirmLabel: string
  /** Shown on the confirm button while `isPending`, for example "Approving…". */
  pendingLabel: string
  isPending: boolean
  destructive?: boolean
  onConfirm: () => void
  /** Where focus goes on close, when the element that opened it is gone (for example a closed menu's item). */
  finalFocus?: React.RefObject<HTMLElement | null>
  /** A failure shown inside the dialog above the footer, when the dialog stays open after a refused request. */
  alert?: React.ReactNode
}

/**
 * Confirmation for a consequential action (design-spec, Interaction patterns).
 * "Cancel" has initial focus; Escape counts as Cancel; outside clicks do not
 * close it. The dialog stays open while the request runs.
 */
export function ConfirmDialog({
  open,
  onOpenChange,
  title,
  body,
  confirmLabel,
  pendingLabel,
  isPending,
  destructive = false,
  onConfirm,
  finalFocus,
  alert,
}: ConfirmDialogProps) {
  const cancelRef = React.useRef<HTMLButtonElement>(null)
  return (
    <AlertDialog open={open} onOpenChange={(next) => !isPending && onOpenChange(next)}>
      <AlertDialogContent initialFocus={cancelRef} finalFocus={finalFocus}>
        <AlertDialogHeader>
          <AlertDialogTitle>{title}</AlertDialogTitle>
          {body && <AlertDialogDescription>{body}</AlertDialogDescription>}
        </AlertDialogHeader>
        {alert}
        <AlertDialogFooter>
          <AlertDialogCancel ref={cancelRef} disabled={isPending}>
            Cancel
          </AlertDialogCancel>
          <AlertDialogAction
            variant={destructive ? "destructive" : "default"}
            aria-busy={isPending}
            disabled={isPending}
            onClick={onConfirm}
          >
            {isPending && <ButtonSpinner />}
            {isPending ? pendingLabel : confirmLabel}
          </AlertDialogAction>
        </AlertDialogFooter>
      </AlertDialogContent>
    </AlertDialog>
  )
}
