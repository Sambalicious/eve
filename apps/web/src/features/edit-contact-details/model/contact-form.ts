import { CONTACT_LINE_MAX, CONTACT_LINES_MAX, CONTACT_NAME_MAX } from "@/entities/candidate-settings"

/** OPEN[designer] FE4-1: no copy for this form. Messages follow C-VAL-SET-1/2 in tone. */
export const contactFormCopy = {
  heading: "Contact details",
  help: "Your name and these lines head every resume and cover letter. They're added after generation and never sent to Anthropic.",
  nameLabel: "Full name",
  linesLabel: "Contact lines",
  linesHelp: "One per line, for example city, email, phone or a profile link. Up to 4.",
  nameMissing: "Enter your name.",
  nameTooLong: `Keep your name under ${CONTACT_NAME_MAX} characters.`,
  tooManyLines: `Use at most ${CONTACT_LINES_MAX} lines.`,
  lineTooLong: `Keep each line under ${CONTACT_LINE_MAX} characters.`,
} as const

export interface ContactFormErrors {
  readonly fullName?: string
  readonly lines?: string
}

/** Same rules as `candidateContactSchema`: trimmed name 1-120, 0-4 non-empty lines of at most 120. Blank lines are dropped. */
export function validateContact(fullName: string, linesText: string): { value: { fullName: string; lines: string[] } | null; errors: ContactFormErrors } {
  const name = fullName.trim()
  const lines = linesText.split("\n").map((l) => l.trim()).filter((l) => l !== "")
  const errors: { fullName?: string; lines?: string } = {}
  if (name === "") errors.fullName = contactFormCopy.nameMissing
  else if (name.length > CONTACT_NAME_MAX) errors.fullName = contactFormCopy.nameTooLong
  if (lines.length > CONTACT_LINES_MAX) errors.lines = contactFormCopy.tooManyLines
  else if (lines.some((l) => l.length > CONTACT_LINE_MAX)) errors.lines = contactFormCopy.lineTooLong
  return { value: errors.fullName || errors.lines ? null : { fullName: name, lines }, errors }
}
