import { useId, useState, type FormEvent } from "react"

import { WORK_AUTHORIZATION_MAX } from "@/entities/candidate-settings"
import { Button } from "@/shared/ui/button"
import { ButtonSpinner } from "@/shared/ui/button-spinner"
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/shared/ui/card"
import { FieldDescription, FieldError, FieldLabel } from "@/shared/ui/field"
import { Input } from "@/shared/ui/input"
import { useSaveWorkAuthorization } from "../model/use-save-work-authorization"

/** C-SET-1. */
const HELP =
  "Location and work authorization questions are answered truthfully from these settings. Sponsorship need is always answered Yes."
/** Read-only line from the Settings screen inventory. */
const SPONSORSHIP_LINE = "Sponsorship need: always answered Yes"
/** OPEN[designer]: no catalogue copy for an empty work authorization. */
const EMPTY_ERROR = "Enter your work authorization."

/**
 * Settings, "Location and work authorization". Slice 2 has only the work
 * authorization field; location has no contract field yet (frontend report).
 */
export function WorkAuthorizationForm({ workAuthorization }: { workAuthorization: string }) {
  const id = useId()
  const [value, setValue] = useState(workAuthorization)
  const [error, setError] = useState<string | null>(null)
  const { save, isSaving } = useSaveWorkAuthorization()

  const submit = (event: FormEvent) => {
    event.preventDefault()
    if (value.trim() === "") {
      setError(EMPTY_ERROR)
      document.getElementById(id)?.focus()
      return
    }
    setError(null)
    save(value.trim())
  }

  return (
    <Card role="region" aria-labelledby={`${id}-heading`}>
      <CardHeader>
        <CardTitle>
          <h2 id={`${id}-heading`} className="text-lg font-semibold">
            Location and work authorization
          </h2>
        </CardTitle>
        <CardDescription>{SPONSORSHIP_LINE}</CardDescription>
      </CardHeader>
      <CardContent>
        <form noValidate onSubmit={submit} className="flex flex-col gap-4">
          <div className="flex flex-col gap-1.5">
            <FieldLabel htmlFor={id}>Work authorization</FieldLabel>
            <Input
              id={id}
              value={value}
              maxLength={WORK_AUTHORIZATION_MAX}
              aria-invalid={error ? true : undefined}
              aria-describedby={`${id}-help${error ? ` ${id}-error` : ""}`}
              onChange={(event) => setValue(event.target.value)}
            />
            <FieldDescription id={`${id}-help`}>{HELP}</FieldDescription>
            {error && <FieldError id={`${id}-error`}>{error}</FieldError>}
          </div>
          <div>
            <Button type="submit" aria-busy={isSaving} disabled={isSaving}>
              {isSaving && <ButtonSpinner />}
              {isSaving ? "Saving…" : "Save changes"}
            </Button>
          </div>
        </form>
      </CardContent>
    </Card>
  )
}
