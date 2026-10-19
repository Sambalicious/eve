/**
 * A Tailored Document as structured content (architecture r1: "Structured
 * sections with fact IDs, validated in code, rendered to PDF and DOCX").
 * Contact details are not part of what the model writes; the backend adds the
 * header from the profile after validation.
 */
export type DocumentKind = "resume" | "cover_letter"

/** Resume headings in their fixed order (scope item 5: Summary, Experience, Skills, Education). */
export const RESUME_HEADINGS = ["Summary", "Experience", "Skills", "Education"] as const
export type ResumeHeading = (typeof RESUME_HEADINGS)[number]

export type DocumentLine = Readonly<{
  text: string
  /** Approved Career Profile fact IDs this line restates. Empty only for lines with no claim. */
  factIds: readonly string[]
}>

export type ExperienceEntry = Readonly<{
  /** Title, employer and dates, e.g. "Senior Frontend Engineer, Brightwave Ltd, 2021–2024". */
  heading: DocumentLine
  bullets: readonly DocumentLine[]
}>

export type ResumeContent = Readonly<{
  kind: "resume"
  summary: readonly DocumentLine[]
  experience: readonly ExperienceEntry[]
  skills: readonly DocumentLine[]
  education: readonly DocumentLine[]
}>

/**
 * Every sentence that names the posting's employer or role is backend text
 * (SEC-403 r2): greeting, opening, closing line and sign-off are fixed
 * templates and are not validated as claims. `paragraphs` are the model's body
 * and must never name the employer or role. `opening`/`closingLine` are null
 * only in content stored before v1.5.2.
 */
export type CoverLetterContent = Readonly<{
  kind: "cover_letter"
  /** "Dear Hiring Team at Acme," style greeting. */
  greeting: string
  /** "I am applying for the {role} role at {employer}." */
  opening: string | null
  paragraphs: readonly DocumentLine[]
  /** "I would welcome the chance to discuss how I can contribute to {employer}." */
  closingLine: string | null
  /** "Kind regards," sign-off. The name is added from the contact header. */
  closing: string
}>

export type DocumentContent = ResumeContent | CoverLetterContent

/** Name and contact lines inserted by the backend after generation; never sent to the model. */
export type ContactHeader = Readonly<{
  name: string
  lines: readonly string[]
}>

/** The plain text a renderer must produce, in reading order. The PDF text check compares against this. */
export function plainTextOf(content: DocumentContent, contact: ContactHeader): string[] {
  const header = [contact.name, ...contact.lines]
  if (content.kind === "cover_letter") {
    const backend = (text: string | null | undefined) => (text ? [text] : [])
    return [
      ...header,
      content.greeting,
      ...backend(content.opening),
      ...content.paragraphs.map((line) => line.text),
      ...backend(content.closingLine),
      content.closing,
      contact.name,
    ]
  }
  const out = [...header]
  if (content.summary.length > 0) out.push("Summary", ...content.summary.map((line) => line.text))
  if (content.experience.length > 0) {
    out.push("Experience")
    for (const entry of content.experience) out.push(entry.heading.text, ...entry.bullets.map((line) => line.text))
  }
  if (content.skills.length > 0) out.push("Skills", ...content.skills.map((line) => line.text))
  if (content.education.length > 0) out.push("Education", ...content.education.map((line) => line.text))
  return out
}

/** Every claim-bearing line of a document, with where it is, for validation and error reporting. */
export function linesOf(content: DocumentContent): DocumentLine[] {
  if (content.kind === "cover_letter") return [...content.paragraphs]
  return [
    ...content.summary,
    ...content.experience.flatMap((entry) => [entry.heading, ...entry.bullets]),
    ...content.skills,
    ...content.education,
  ]
}
