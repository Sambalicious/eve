import { useId, useRef, useState, type FormEvent } from "react"

import { jobSourceCopy, type RemoteBoard } from "@/entities/job-source"
import { Button } from "@/shared/ui/button"
import { ButtonSpinner } from "@/shared/ui/button-spinner"
import { Dialog, DialogContent, DialogFooter, DialogHeader, DialogTitle } from "@/shared/ui/dialog"
import { FieldError, FieldLabel } from "@/shared/ui/field"
import { Input } from "@/shared/ui/input"
import { Textarea } from "@/shared/ui/textarea"
import { useVerifyRemoteBoard } from "../model/use-manage-remote-board"

/** Today in WAT as `YYYY-MM-DD`, the dialog's default date. */
function todayWat(): string {
  return new Date(Date.now() + 60 * 60 * 1000).toISOString().slice(0, 10)
}

/**
 * Mark verified dialog: date (default today) and basis, both required
 * (C-VAL-SRC-1). Uses a native date input in place of the calendar popover
 * (frontend report, deviation FE3-D1). Basis is limited to 2,000 characters
 * by the contract.
 */
export function MarkVerifiedDialog({ board, onClose }: { board: RemoteBoard | null; onClose: () => void }) {
  return (
    <Dialog open={board !== null} onOpenChange={(open) => !open && onClose()}>
      <DialogContent className="sm:max-w-lg">{board && <VerifyForm key={board.key} board={board} onClose={onClose} />}</DialogContent>
    </Dialog>
  )
}

function VerifyForm({ board, onClose }: { board: RemoteBoard; onClose: () => void }) {
  const id = useId()
  const dateRef = useRef<HTMLInputElement>(null)
  const basisRef = useRef<HTMLTextAreaElement>(null)
  const [date, setDate] = useState(todayWat)
  const [basis, setBasis] = useState("")
  const [errors, setErrors] = useState<{ date?: string; basis?: string }>({})
  const { verify, isVerifying } = useVerifyRemoteBoard({ onVerified: onClose })

  const submit = (event: FormEvent) => {
    event.preventDefault()
    const next = {
      date: /^\d{4}-\d{2}-\d{2}$/.test(date) ? undefined : jobSourceCopy.verifyDialog.dateMissing,
      basis: basis.trim() ? undefined : jobSourceCopy.verifyDialog.basisMissing,
    }
    setErrors(next)
    if (next.date) return dateRef.current?.focus()
    if (next.basis) return basisRef.current?.focus()
    verify({ key: board.key, verifiedOn: date, basis: basis.trim() })
  }

  return (
    <form noValidate onSubmit={submit} className="flex flex-col gap-4">
      <DialogHeader>
        <DialogTitle>
          {jobSourceCopy.markVerified}: {board.name}
        </DialogTitle>
      </DialogHeader>
      <div className="flex flex-col gap-1.5">
        <FieldLabel htmlFor={`${id}-date`}>
          {jobSourceCopy.verifyDialog.date} <span className="text-muted-foreground">(Required)</span>
        </FieldLabel>
        <Input
          ref={dateRef}
          id={`${id}-date`}
          type="date"
          value={date}
          aria-required="true"
          aria-invalid={errors.date ? true : undefined}
          aria-describedby={errors.date ? `${id}-date-error` : undefined}
          onChange={(event) => setDate(event.target.value)}
        />
        {errors.date && <FieldError id={`${id}-date-error`}>{errors.date}</FieldError>}
      </div>
      <div className="flex flex-col gap-1.5">
        <FieldLabel htmlFor={`${id}-basis`}>
          {jobSourceCopy.verifyDialog.basis} <span className="text-muted-foreground">(Required)</span>
        </FieldLabel>
        <Textarea
          ref={basisRef}
          id={`${id}-basis`}
          value={basis}
          maxLength={2000}
          aria-required="true"
          aria-invalid={errors.basis ? true : undefined}
          aria-describedby={errors.basis ? `${id}-basis-error` : undefined}
          onChange={(event) => setBasis(event.target.value)}
        />
        {errors.basis && <FieldError id={`${id}-basis-error`}>{errors.basis}</FieldError>}
      </div>
      <DialogFooter>
        <Button type="button" variant="outline" onClick={onClose} disabled={isVerifying}>
          Cancel
        </Button>
        <Button type="submit" aria-busy={isVerifying} disabled={isVerifying}>
          {isVerifying && <ButtonSpinner />}
          {isVerifying ? "Saving…" : jobSourceCopy.markVerified}
        </Button>
      </DialogFooter>
    </form>
  )
}
