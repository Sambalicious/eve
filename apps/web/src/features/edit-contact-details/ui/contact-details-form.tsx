import { useId, useRef, useState, type FormEvent } from "react"

import type { ContactDetails } from "@/entities/candidate-settings"
import { Button } from "@/shared/ui/button"
import { ButtonSpinner } from "@/shared/ui/button-spinner"
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/shared/ui/card"
import { FieldDescription, FieldError, FieldLabel } from "@/shared/ui/field"
import { Input } from "@/shared/ui/input"
import { Textarea } from "@/shared/ui/textarea"
import { contactFormCopy, validateContact, type ContactFormErrors } from "../model/contact-form"
import { useSaveContactDetails } from "../model/use-save-contact-details"

/**
 * Settings, "Contact details" (`#contact`): the name generation needs and up
 * to 4 contact lines. No `maxLength`: a pasted value would be cut silently,
 * so the limit is explained instead (same as the work authorization field).
 */
export function ContactDetailsForm({ contact }: { contact: ContactDetails }) {
  const id = useId()
  const nameRef = useRef<HTMLInputElement>(null)
  const linesRef = useRef<HTMLTextAreaElement>(null)
  const [fullName, setFullName] = useState(contact.fullName)
  const [linesText, setLinesText] = useState(contact.lines.join("\n"))
  const [errors, setErrors] = useState<ContactFormErrors>({})
  const { save, isSaving } = useSaveContactDetails()

  const submit = (event: FormEvent) => {
    event.preventDefault()
    const result = validateContact(fullName, linesText)
    setErrors(result.errors)
    if (result.errors.fullName) return nameRef.current?.focus()
    if (result.errors.lines) return linesRef.current?.focus()
    if (result.value) save(result.value)
  }

  return (
    <Card role="region" id="contact" aria-labelledby={`${id}-heading`} className="scroll-mt-20">
      <CardHeader>
        <CardTitle>
          <h2 id={`${id}-heading`} tabIndex={-1} className="text-lg font-semibold">
            {contactFormCopy.heading}
          </h2>
        </CardTitle>
        <CardDescription>{contactFormCopy.help}</CardDescription>
      </CardHeader>
      <CardContent>
        <form noValidate onSubmit={submit} className="flex flex-col gap-4">
          <div className="flex flex-col gap-1.5">
            <FieldLabel htmlFor={`${id}-name`}>
              {contactFormCopy.nameLabel} <span className="text-muted-foreground">(Required)</span>
            </FieldLabel>
            <Input
              ref={nameRef}
              id={`${id}-name`}
              autoComplete="name"
              value={fullName}
              aria-required="true"
              aria-invalid={errors.fullName ? true : undefined}
              aria-describedby={errors.fullName ? `${id}-name-error` : undefined}
              onChange={(event) => setFullName(event.target.value)}
            />
            {errors.fullName && <FieldError id={`${id}-name-error`}>{errors.fullName}</FieldError>}
          </div>
          <div className="flex flex-col gap-1.5">
            <FieldLabel htmlFor={`${id}-lines`}>{contactFormCopy.linesLabel}</FieldLabel>
            <Textarea
              ref={linesRef}
              id={`${id}-lines`}
              rows={4}
              value={linesText}
              aria-invalid={errors.lines ? true : undefined}
              aria-describedby={`${id}-lines-help${errors.lines ? ` ${id}-lines-error` : ""}`}
              onChange={(event) => setLinesText(event.target.value)}
            />
            <FieldDescription id={`${id}-lines-help`}>{contactFormCopy.linesHelp}</FieldDescription>
            {errors.lines && <FieldError id={`${id}-lines-error`}>{errors.lines}</FieldError>}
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
