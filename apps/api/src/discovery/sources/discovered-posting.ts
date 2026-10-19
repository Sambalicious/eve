import type { EmploymentType, StructuredFields } from "../rules/eligibility.js"

/** One posting as a Job Source reports it, before it is stored or evaluated. */
export type DiscoveredPosting = Readonly<{
  /** Employer application URL (or the board's own page for a remote-board posting with no ATS link). */
  applicationUrl: string
  /** Requisition ID, or the Application System's posting ID as the fallback (architecture r1). */
  requisitionId: string
  /** Where Apply starts. Himalayas: the API's applicationLink, always. */
  applyUrl: string
  title: string
  company: string
  /** Plain text of the posting. Untrusted. */
  text: string
  structured: StructuredFields
  /** Board credit to show, with a followed link (remote boards only). */
  attribution: Readonly<{ name: string; url: string }> | null
  /** True when the board's terms forbid automatic submission (Himalayas). */
  manualOnly: boolean
}>

export const EMPTY_STRUCTURED: StructuredFields = {
  workplace: null,
  locationRestrictions: null,
  pay: null,
  employmentType: null,
}

export function employmentTypeFrom(value: string | null | undefined): EmploymentType | null {
  const folded = (value ?? "").toLowerCase()
  if (/contract|freelance/.test(folded)) return "contract"
  if (/full|part|permanent|employee/.test(folded)) return "direct"
  return null
}

/** Strips tags and decodes the common entities. Never used to render HTML. */
export function htmlToText(html: string): string {
  return decodeEntities(
    html
      .replace(/<\s*(script|style)[^>]*>[\s\S]*?<\s*\/\s*\1\s*>/gi, " ")
      .replace(/<\s*(br|\/p|\/li|\/div|\/h\d)\s*\/?>/gi, "\n")
      .replace(/<[^>]+>/g, " ")
  )
    .replace(/[ \t]+/g, " ")
    .replace(/\s*\n\s*/g, "\n")
    .trim()
}

export function decodeEntities(text: string): string {
  return text
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&quot;/g, '"')
    .replace(/&#39;|&apos;/g, "'")
    .replace(/&nbsp;/g, " ")
    .replace(/&#(\d+);/g, (_m, code: string) => String.fromCodePoint(Number.parseInt(code, 10)))
    .replace(/&amp;/g, "&")
}
