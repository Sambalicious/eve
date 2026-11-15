import { useEffect, useCallback, useRef, useState } from "react"
import { Link2 } from "lucide-react"
import { cn } from "cn"

import { Button } from "@/shared/ui/button"
import { Dialog, DialogContent, DialogHeader, DialogTitle, DialogTrigger } from "@/shared/ui/dialog"
import { addJobLinkCopy } from "../model/add-job-link-copy"
import { PasteJobLinkForm } from "./paste-job-link-form"

/**
 * "Add a job link" on `/postings` (EPIC-0011): one outline button on its own row
 * opens the same form in a dialog, so the page's first block is a row rather than
 * a full-width section. Home keeps the inline section (`AddJobLink`).
 *
 * - Outline, not primary: "Check link" inside stays the page's only filled button.
 * - The button is full width below `sm` and content width from `sm` up, where it
 *   lines up with the page column's start.
 * - A request in flight keeps the dialog open (Esc, the overlay and the close
 *   button do nothing until it settles), as `RaiseCeiling` does.
 */
export function AddJobLinkDialog({ className }: { className?: string }) {
  const [open, setOpen] = useState(false)
  const [isPending, setIsPending] = useState(false)
  const triggerRef = useRef<HTMLButtonElement>(null)
  const wasOpen = useRef(false)
  const onSaved = useCallback(() => setOpen(false), [])
  const onPendingChange = useCallback((isPasting: boolean) => setIsPending(isPasting), [])
  // Every close path returns focus to the trigger: Esc, the overlay, Close, and a saved
  // posting. The primitive skips its own return on an outside press, so this is explicit.
  useEffect(() => {
    if (open) {
      wasOpen.current = true
      return
    }
    if (!wasOpen.current) return
    wasOpen.current = false
    triggerRef.current?.focus()
  }, [open])
  return (
    <Dialog
      open={open}
      onOpenChange={(next) => {
        if (!next && isPending) return
        setOpen(next)
      }}
    >
      <DialogTrigger
        render={<Button ref={triggerRef} variant="outline" />}
        className={cn("w-full sm:w-auto sm:self-start", className)}
      >
        <Link2 aria-hidden="true" />
        {addJobLinkCopy.title}
      </DialogTrigger>
      <DialogContent className="sm:max-w-md">
        <DialogHeader>
          <DialogTitle>{addJobLinkCopy.title}</DialogTitle>
        </DialogHeader>
        <PasteJobLinkForm
          kind="add"
          label={addJobLinkCopy.label}
          help={addJobLinkCopy.help}
          dialog={{ onSaved, onPendingChange }}
        />
      </DialogContent>
    </Dialog>
  )
}
