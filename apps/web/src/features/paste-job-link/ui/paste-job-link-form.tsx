import { useId, useRef, useState, type FormEvent } from "react"
import { Link2, TriangleAlert } from "lucide-react"
import { Link } from "react-router-dom"

import { PostingStatusBadge, type JobPosting } from "@/entities/job-posting"
import { hiringCopy as h } from "@/entities/stack-post"
import { Alert, AlertTitle } from "@/shared/ui/alert"
import { Button } from "@/shared/ui/button"
import { ButtonSpinner } from "@/shared/ui/button-spinner"
import { FieldDescription, FieldError, FieldLabel } from "@/shared/ui/field"
import {
  InputGroup,
  InputGroupAddon,
  InputGroupButton,
  InputGroupInput,
} from "@/shared/ui/input-group"
import { jobLinkProblem } from "../model/job-link"
import { isLinkedInHost } from "../model/linkedin-host"
import { usePasteJobLink, type PasteOutcome } from "../model/use-paste-job-link"

/** C-LINK-2. */
const ALREADY_SAVED = "You already have this Job Posting."
const FADE_IN =
  "animate-in fade-in duration-150 ease-[cubic-bezier(0.25,1,0.5,1)] motion-reduce:animate-none"

/**
 * The two places the form is used. Both send the same request through
 * `usePasteJobLink`, with the same validation, toasts and C-LINK-2 line.
 * - `add`: "Add a job link" (Home and `/postings`), its help line under the field.
 * - `check`: Check this job (Hiring view, EPIC-0007 design-spec r1 H4, H5). It
 *   adds the linkedin.com warning (D7), the created result line, a read-only
 *   field while sending, and clears its result lines when the field is edited.
 *   Its help is the section description, linked by `describedBy`.
 */
export type PasteJobLinkFormProps = { label: string } & (
  { kind: "add"; help: string } | { kind: "check"; describedBy: string }
)

type Result =
  | { kind: "created"; posting: JobPosting }
  | { kind: "existing"; postingId: string }

export function PasteJobLinkForm(props: PasteJobLinkFormProps) {
  const id = useId()
  const inputRef = useRef<HTMLInputElement>(null)
  const [value, setValue] = useState("")
  const [error, setError] = useState<string | null>(null)
  const [result, setResult] = useState<Result | null>(null)
  /** The trimmed linkedin.com value the warning was shown for; sending it again goes ahead (H5 step 3). */
  const [warnedFor, setWarnedFor] = useState<string | null>(null)
  const isCheck = props.kind === "check"

  const { paste, isPasting } = usePasteJobLink({
    onOutcome: (outcome: PasteOutcome) => {
      if (outcome.kind === "created") {
        setValue("")
        if (isCheck) {
          setResult({ kind: "created", posting: outcome.posting })
          inputRef.current?.focus()
        }
        return
      }
      if (outcome.kind === "existing")
        return setResult({ kind: "existing", postingId: outcome.posting.id })
      setError(outcome.message)
      inputRef.current?.focus()
    },
  })

  const send = (url: string) => {
    setWarnedFor(null)
    paste(url)
  }

  const submit = (event: FormEvent) => {
    event.preventDefault()
    if (isPasting) return
    setResult(null)
    const problem = jobLinkProblem(value)
    setError(problem)
    if (problem) {
      inputRef.current?.focus()
      return
    }
    const url = value.trim()
    if (isCheck && isLinkedInHost(url) && warnedFor !== url) {
      setWarnedFor(url)
      inputRef.current?.focus()
      return
    }
    send(url)
  }

  const edit = (next: string) => {
    setValue(next)
    if (!isCheck) return
    setWarnedFor(null)
    setResult(null)
  }

  const describedBy = [
    props.kind === "add" ? `${id}-help` : props.describedBy,
    error && `${id}-error`,
    warnedFor && `${id}-warning`,
    result && `${id}-result`,
  ]
    .filter(Boolean)
    .join(" ")

  return (
    <form
      noValidate
      onSubmit={submit}
      aria-busy={isCheck ? isPasting : undefined}
      className="flex flex-col gap-1.5"
    >
      <FieldLabel htmlFor={id} className="sr-only">
        {props.label}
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
          readOnly={isCheck && isPasting}
          aria-invalid={error ? true : undefined}
          aria-describedby={describedBy}
          onChange={(event) => edit(event.target.value)}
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
      {warnedFor && (
        <Alert
          id={`${id}-warning`}
          className={`mt-1 *:[svg]:text-warning-text ${FADE_IN}`}
        >
          <TriangleAlert aria-hidden="true" />
          <AlertTitle className="font-normal text-pretty">
            {h.linkedInWarning}
          </AlertTitle>
          <div className="mt-2">
            <Button
              type="button"
              variant="outline"
              size="sm"
              disabled={isPasting}
              onClick={() => send(warnedFor)}
            >
              {h.linkedInSend}
            </Button>
          </div>
        </Alert>
      )}
      {result?.kind === "created" && (
        <p
          id={`${id}-result`}
          role="status"
          className={`flex flex-wrap items-center gap-x-2 gap-y-1 text-sm ${FADE_IN}`}
        >
          <span>{h.checkCreated}</span>
          <PostingStatusBadge posting={result.posting} />
          <Link
            to={`/postings/${result.posting.id}`}
            className="underline underline-offset-4"
          >
            {h.checkView}
          </Link>
        </p>
      )}
      {result?.kind === "existing" && (
        <p id={`${id}-result`} role="status" className="text-sm">
          {ALREADY_SAVED}{" "}
          <Link
            to={`/postings/${result.postingId}`}
            className="underline underline-offset-4"
          >
            View it
          </Link>
        </p>
      )}
      {props.kind === "add" && (
        <FieldDescription id={`${id}-help`}>{props.help}</FieldDescription>
      )}
    </form>
  )
}
