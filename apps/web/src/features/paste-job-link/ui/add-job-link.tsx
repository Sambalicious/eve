import { useId, useRef, useState, type FormEvent } from "react"
import { Link2 } from "lucide-react"
import { Link } from "react-router-dom"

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
 * "Add a job link" (Home and `/postings`): input group with the Link2 icon and
 * "Check link". Validation shows inline under the field; focus returns to it.
 */
export function AddJobLink({ className }: { className?: string }) {
  const id = useId()
  const inputRef = useRef<HTMLInputElement>(null)
  const [value, setValue] = useState("")
  const [error, setError] = useState<string | null>(null)
  const [existingId, setExistingId] = useState<string | null>(null)
  const { paste, isPasting } = usePasteJobLink({
    onOutcome: (outcome: PasteOutcome) => {
      if (outcome.kind === "created") {
        setValue("")
        return
      }
      if (outcome.kind === "existing") return setExistingId(outcome.posting.id)
      setError(outcome.message)
      inputRef.current?.focus()
    },
  })

  const submit = (event: FormEvent) => {
    event.preventDefault()
    setExistingId(null)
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
    existingId && `${id}-existing`,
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
          {existingId && (
            <p id={`${id}-existing`} role="status" className="text-sm">
              {ALREADY_SAVED}{" "}
              <Link
                to={`/postings/${existingId}`}
                className="underline underline-offset-4"
              >
                View it
              </Link>
            </p>
          )}
          <FieldDescription id={`${id}-help`}>{HELP}</FieldDescription>
        </form>
      </div>
    </Section>
  )
}
