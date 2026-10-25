import { useId, useRef, useState, type FormEvent } from "react"
import { Link2 } from "lucide-react"
import { Link } from "react-router-dom"

import { pastedHiddenLine, relevanceCopy, type HiddenReason } from "@/entities/job-posting"
import { ButtonSpinner } from "@/shared/ui/button-spinner"
import { Section } from "@/shared/ui/section"
import { FieldDescription, FieldError, FieldLabel } from "@/shared/ui/field"
import {
  InputGroup,
  InputGroupAddon,
  InputGroupButton,
  InputGroupInput,
} from "@/shared/ui/input-group"
import { jobLinkProblem } from "../model/job-link"
import { usePasteJobLink, type PasteOutcome } from "../model/use-paste-job-link"

/** Help under the field when not paused (copy catalogue, Pasted links). */
const HELP =
  "Greenhouse, Lever and Ashby forms can be submitted automatically. Other sites can be prepared as Manual Applications."
/** C-LINK-2. */
const ALREADY_SAVED = "You already have this Job Posting."

/**
 * The status line under the field: a known link (C-LINK-2), or (EPIC-0006 B7) a
 * saved link that is hidden, which names the first hidden reason.
 */
interface PasteStatus {
  readonly postingId: string
  readonly created: boolean
  readonly hiddenReason: HiddenReason | null
}

/**
 * "Add a job link" (Home and `/postings`): input group with the Link2 icon and
 * "Check link". Validation shows inline under the field; focus returns to it.
 */
export function AddJobLink({ className }: { className?: string }) {
  const id = useId()
  const inputRef = useRef<HTMLInputElement>(null)
  const [value, setValue] = useState("")
  const [error, setError] = useState<string | null>(null)
  const [result, setResult] = useState<PasteStatus | null>(null)
  const { paste, isPasting } = usePasteJobLink({
    onOutcome: (outcome: PasteOutcome) => {
      if (outcome.kind === "created") {
        setValue("")
        const reason = outcome.posting.hiddenReason
        if (reason) setResult({ postingId: outcome.posting.id, created: true, hiddenReason: reason })
        return
      }
      if (outcome.kind === "existing") {
        return setResult({ postingId: outcome.posting.id, created: false, hiddenReason: outcome.posting.hiddenReason })
      }
      setError(outcome.message)
      inputRef.current?.focus()
    },
  })

  const submit = (event: FormEvent) => {
    event.preventDefault()
    setResult(null)
    const problem = jobLinkProblem(value)
    setError(problem)
    if (problem) {
      inputRef.current?.focus()
      return
    }
    paste(value.trim())
  }

  const describedBy = [
    `${id}-help`,
    error && `${id}-error`,
    result && `${id}-existing`,
  ]
    .filter(Boolean)
    .join(" ")
  return (
    <Section
      title="Add a job link"
      headingProps={{ id: `${id}-heading` }}
      className={className}
    >
      <div className="max-w-xl">
        <form noValidate onSubmit={submit} className="flex flex-col gap-1.5">
          <FieldLabel htmlFor={id} className="sr-only">
            Job link
          </FieldLabel>
          <InputGroup className="h-10 pr-1 pointer-coarse:h-12">
            <InputGroupAddon>
              <Link2 aria-hidden="true" />
            </InputGroupAddon>
            <InputGroupInput
              ref={inputRef}
              id={id}
              type="url"
              inputMode="url"
              autoComplete="off"
              placeholder="https://"
              value={value}
              aria-invalid={error ? true : undefined}
              aria-describedby={describedBy}
              onChange={(event) => setValue(event.target.value)}
            />
            <InputGroupAddon align="inline-end">
              <InputGroupButton
                type="submit"
                variant="default"
                size="sm"
                className="h-8 rounded-md px-3"
                aria-busy={isPasting}
                disabled={isPasting}
              >
                {isPasting && <ButtonSpinner />}
                {isPasting ? "Checking…" : "Check link"}
              </InputGroupButton>
            </InputGroupAddon>
          </InputGroup>
          {error && <FieldError id={`${id}-error`}>{error}</FieldError>}
          {result && (
            <p id={`${id}-existing`} role="status" className="text-sm [overflow-wrap:anywhere]">
              {result.hiddenReason ? pastedHiddenLine(result.created, result.hiddenReason) : ALREADY_SAVED}{" "}
              <Link
                to={`/postings/${result.postingId}`}
                className="underline underline-offset-4"
              >
                {relevanceCopy.addJobLink.hidden.view}
              </Link>
            </p>
          )}
          <FieldDescription id={`${id}-help`}>{HELP}</FieldDescription>
        </form>
      </div>
    </Section>
  )
}
