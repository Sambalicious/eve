/**
 * LOCAL SHIM, EPIC-0014 Outreach messages. Not a contract package export.
 *
 * TODO(integration): import from @eve/contracts and delete this module.
 * The outreach schemas do not exist in this worktree's `@eve/contracts` yet
 * (another agent writes `packages/contracts/src/outreach.ts`). Every shape,
 * constant, parser and helper below copies `api-contract.md` v1.31.0, sections
 * 5, 6 and 7, so the web can be built and tested against it.
 *
 * AT INTEGRATION delete this module and re-export from `@eve/contracts`:
 * `outreachKindSchema`, `outreachRunStatusSchema`, `outreachItemSchema`,
 * `outreachResponseSchema`, `readerNameRequestSchema`, the types
 * `OutreachKind`, `OutreachRunStatus`, `OutreachItem`, `OutreachResponse`,
 * `ReaderNameRequest`, `OutreachFailureCause`, `ReaderNameResult`, the
 * constants `OUTREACH_KINDS`, `OUTREACH_KIND_SLUGS`, `OUTREACH_BUDGETS`,
 * `OUTREACH_GREETING_RESERVE`, `READER_NAME_MAX`, `READER_NAME_RAW_MAX`,
 * `OUTREACH_FIRST_FAILED_SENTENCE_MAX`, `OUTREACH_FAILURE_CAUSES`,
 * `OUTREACH_CAUSE_PATTERN`, `OUTREACH_MAILTO_MAX`, `OUTREACH_ERROR_MESSAGES`,
 * the path helpers `applicationOutreachPath`, `applicationOutreachWritePath`,
 * `applicationOutreachReaderNamePath`, and the pure helpers `outreachLength`,
 * `composeOutreachText`, `validateReaderName`, `usableTarget`,
 * `outreachSubject`, `outreachMailtoHref`, `quotableFailedSentence`,
 * `isOutreachFailureCause`. The copy deck's greeting and subject templates
 * (`C-OM-44` to `C-OM-46`, `C-OM-51`) also come from the package then.
 *
 * Nothing in the web app reads the wire shapes except through this file.
 */

/** `api-contract.md` 5.1: fixed order, snake case on the wire. */
export const OUTREACH_KINDS = [
  "referral_request",
  "introduction",
  "application_note",
] as const
export type OutreachKind = (typeof OUTREACH_KINDS)[number]

export type OutreachRunStatus = "idle" | "running"

export const OUTREACH_KIND_SLUGS: Record<OutreachKind, string> = {
  referral_request: "referral-request",
  introduction: "introduction",
  application_note: "application-note",
}

/** `api-contract.md` 5.1: code points. */
export const OUTREACH_BUDGETS: Record<OutreachKind, { total: number; body: number }> = {
  referral_request: { total: 600, body: 550 },
  introduction: { total: 800, body: 750 },
  application_note: { total: 500, body: 450 },
}

export const OUTREACH_GREETING_RESERVE = 50
export const READER_NAME_MAX = 40
export const READER_NAME_RAW_MAX = 500
export const OUTREACH_FIRST_FAILED_SENTENCE_MAX = 400
export const OUTREACH_MAILTO_MAX = 2_000
/** `api-contract.md` 7.5: the filled subject's own cap. */
export const OUTREACH_SUBJECT_MAX = 120

export const OUTREACH_FAILURE_CAUSES = [
  "not_approved",
  "not_configured",
  "no_career_profile",
  "provider_error",
  "timed_out",
  "invalid_output",
  "blocked",
  "over_budget",
  "interrupted",
  "unexpected",
] as const
export type OutreachFailureCause = (typeof OUTREACH_FAILURE_CAUSES)[number]

export const OUTREACH_CAUSE_PATTERN = /^[a-z][a-z_]{0,39}$/

export const OUTREACH_ERROR_MESSAGES = {
  outreach_reader_name_invalid:
    "Use letters, spaces, hyphens, apostrophes and full stops, up to 40 characters.",
} as const

/** `api-contract.md` 5.2. `firstFailedSentence` is a required key with a nullable value. */
export interface OutreachItem {
  kind: OutreachKind
  status: OutreachRunStatus
  readerName: string | null
  text: string | null
  profileVersion: number | null
  writtenAt: string | null
  lastFailure: string | null
  firstFailedSentence: string | null
}

/** `api-contract.md` 5.3. */
export interface OutreachResponse {
  items: OutreachItem[]
  approvedProfileVersion: number | null
}

/** `api-contract.md` 5.4. */
export interface ReaderNameRequest {
  readerName: string | null
}

export type ReaderNameResult =
  | { ok: true; value: string | null }
  | { ok: false }

export function applicationOutreachPath(applicationId: string): string {
  return `/v1/applications/${encodeURIComponent(applicationId)}/outreach`
}

export function applicationOutreachWritePath(applicationId: string, kind: OutreachKind): string {
  return `${applicationOutreachPath(applicationId)}/${OUTREACH_KIND_SLUGS[kind]}/write`
}

export function applicationOutreachReaderNamePath(applicationId: string, kind: OutreachKind): string {
  return `${applicationOutreachPath(applicationId)}/${OUTREACH_KIND_SLUGS[kind]}/reader-name`
}

/** `api-contract.md` 7.3: code points, equal to Postgres `char_length`. Never `.length`. */
export function outreachLength(text: string): number {
  return Array.from(text).length
}

/** `api-contract.md` 7.4. The server composes the stored text; the web never recomposes it. */
export function composeOutreachText({
  kind,
  readerName,
  body,
}: {
  kind: OutreachKind
  readerName: string | null
  body: string
}): string {
  if (readerName !== null && readerName !== "") return `Hi ${readerName},\n\n${body}`
  return kind === "application_note" ? body : `Hello,\n\n${body}`
}

/** `api-contract.md` 7.1, steps in order, first refusal wins. */
export function validateReaderName(input: string | null): ReaderNameResult {
  if (input === null || /^[ \t]*$/.test(input)) return { ok: true, value: null }
  // eslint-disable-next-line no-control-regex -- C0/C1 controls, U+2028 and U+2029 are refused (7.1 step 2)
  if (/[\u0000-\u001f\u007f-\u009f\u2028\u2029]/.test(input)) return { ok: false }
  const value = input.trim().replace(/ {2,}/g, " ")
  const length = outreachLength(value)
  if (length < 1 || length > READER_NAME_MAX) return { ok: false }
  if (!/^[\p{L}\p{M} '\u2019.-]*$/u.test(value)) return { ok: false }
  if (!/\p{L}/u.test(value)) return { ok: false }
  if (/\p{L}{2,}\.\p{L}{2,}/u.test(value)) return { ok: false }
  return { ok: true, value }
}

/** `api-contract.md` 5.2: a cause this build knows. */
export function isOutreachFailureCause(cause: string | null): cause is OutreachFailureCause {
  return cause !== null && (OUTREACH_FAILURE_CAUSES as readonly string[]).includes(cause)
}

/**
 * `api-contract.md` 5.2: the quote to render, or null. Not blocked, empty, or
 * an unfilled `{token}` all mean the cause line alone.
 */
export function quotableFailedSentence(item: OutreachItem): string | null {
  if (item.lastFailure !== "blocked") return null
  const sentence = item.firstFailedSentence
  if (sentence === null) return null
  const trimmed = sentence.trim()
  if (trimmed === "") return null
  if (/\{[^{}\s]*\}/u.test(trimmed)) return null
  return trimmed
}

/** `api-contract.md` 7.5: a role or company the subject can use, exactly as shown. */
export function usableTarget(value: string | null): string | null {
  if (value === null) return null
  const trimmed = value.trim()
  if (trimmed === "") return null
  if (outreachLength(trimmed) > OUTREACH_SUBJECT_MAX) return null
  return trimmed
}

/** The copy deck's subject forms, `C-OM-44` to `C-OM-46`. Code picks the form, never a title's words. */
// TODO(integration): the subject and greeting templates come from @eve/contracts.
const SUBJECT_FORMS: Record<
  OutreachKind,
  { both: (role: string, company: string) => string; noRole: (company: string) => string; noCompany: (role: string) => string; neither: string }
> = {
  referral_request: {
    both: (role, company) => `Referral request for ${role} at ${company}`,
    noRole: (company) => `Referral request for a role at ${company}`,
    noCompany: (role) => `Referral request for ${role}`,
    neither: "Referral request",
  },
  introduction: {
    both: (role, company) => `Interested in ${role} at ${company}`,
    noRole: (company) => `Interested in a role at ${company}`,
    noCompany: (role) => `Interested in ${role}`,
    neither: "A short introduction",
  },
  application_note: {
    both: (role, company) => `Applying for ${role} at ${company}`,
    noRole: (company) => `Applying for a role at ${company}`,
    noCompany: (role) => `Applying for ${role}`,
    neither: "Applying for a role",
  },
}

/**
 * `api-contract.md` 7.5: `C-OM-44` to `C-OM-46`, the first form whose inputs are
 * usable and whose filled length is at most 120 code points, in the order role
 * and company, no role, no company, neither. A title is never shortened.
 */
export function outreachSubject(kind: OutreachKind, roleTitle: string | null, company: string | null): string {
  const forms = SUBJECT_FORMS[kind]
  const role = usableTarget(roleTitle)
  const place = usableTarget(company)
  const candidates: string[] = []
  if (role !== null && place !== null) candidates.push(forms.both(role, place))
  if (place !== null) candidates.push(forms.noRole(place))
  if (role !== null) candidates.push(forms.noCompany(role))
  candidates.push(forms.neither)
  return candidates.find((subject) => outreachLength(subject) <= OUTREACH_SUBJECT_MAX) ?? forms.neither
}

/**
 * `api-contract.md` 7.5: `mailto:?subject=…&body=…`, no recipient, cc or bcc.
 * `null` when the whole encoded href would be over 2,000 characters.
 */
export function outreachMailtoHref({
  kind,
  text,
  roleTitle,
  company,
}: {
  kind: OutreachKind
  text: string
  roleTitle: string | null
  company: string | null
}): string | null {
  const subject = encodeURIComponent(outreachSubject(kind, roleTitle, company))
  const body = encodeURIComponent(text).replace(/%0A/g, "%0D%0A")
  const href = `mailto:?subject=${subject}&body=${body}`
  return href.length <= OUTREACH_MAILTO_MAX ? href : null
}

// ---------------------------------------------------------------------------
// Parsers. The contract package's Zod schemas replace these at integration.
// ---------------------------------------------------------------------------

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value)
}

function isNullableString(value: unknown): value is string | null {
  return value === null || typeof value === "string"
}

function fail(path: string, problem: string): never {
  throw new Error(`outreach contract shim: ${path} ${problem}`)
}

/**
 * Strict: an unknown key, a missing key or a wrong type throws. This stands in
 * for `outreachItemSchema.parse`, so a fixture that drifts fails loudly.
 */
export function parseOutreachItem(body: unknown, path = "item"): OutreachItem {
  if (!isRecord(body)) fail(path, "is not an object")
  const keys = [
    "kind",
    "status",
    "readerName",
    "text",
    "profileVersion",
    "writtenAt",
    "lastFailure",
    "firstFailedSentence",
  ] as const
  for (const key of Object.keys(body)) {
    if (!(keys as readonly string[]).includes(key)) fail(`${path}.${key}`, "is an unknown key")
  }
  for (const key of keys) {
    if (!(key in body)) fail(`${path}.${key}`, "is missing")
  }
  const kind = body.kind
  if (typeof kind !== "string" || !(OUTREACH_KINDS as readonly string[]).includes(kind)) {
    fail(`${path}.kind`, "is not a known kind")
  }
  const status = body.status
  if (status !== "idle" && status !== "running") fail(`${path}.status`, "is not idle or running")
  for (const key of ["readerName", "text", "writtenAt", "lastFailure", "firstFailedSentence"] as const) {
    if (!isNullableString(body[key])) fail(`${path}.${key}`, "is not a string or null")
  }
  const lastFailure = body.lastFailure as string | null
  if (lastFailure !== null && !OUTREACH_CAUSE_PATTERN.test(lastFailure)) fail(`${path}.lastFailure`, "is not a cause")
  const profileVersion = body.profileVersion
  if (profileVersion !== null && (typeof profileVersion !== "number" || !Number.isInteger(profileVersion) || profileVersion < 1)) {
    fail(`${path}.profileVersion`, "is not a positive integer or null")
  }
  return {
    kind: kind as OutreachKind,
    status,
    readerName: body.readerName as string | null,
    text: body.text as string | null,
    profileVersion: profileVersion as number | null,
    writtenAt: body.writtenAt as string | null,
    lastFailure,
    firstFailedSentence: body.firstFailedSentence as string | null,
  }
}

/** Strict stand-in for `outreachResponseSchema.parse`. Exactly three items. */
export function parseOutreachResponse(body: unknown, path = "response"): OutreachResponse {
  if (!isRecord(body)) fail(path, "is not an object")
  for (const key of Object.keys(body)) {
    if (key !== "items" && key !== "approvedProfileVersion") fail(`${path}.${key}`, "is an unknown key")
  }
  if (!Array.isArray(body.items)) fail(`${path}.items`, "is not an array")
  if (body.items.length !== 3) fail(`${path}.items`, "does not hold three items")
  const approved = body.approvedProfileVersion
  if (approved !== null && (typeof approved !== "number" || !Number.isInteger(approved) || approved < 1)) {
    fail(`${path}.approvedProfileVersion`, "is not a positive integer or null")
  }
  return {
    items: body.items.map((item, index) => parseOutreachItem(item, `${path}.items[${index}]`)),
    approvedProfileVersion: approved as number | null,
  }
}

/** Strict stand-in for `readerNameRequestSchema.parse` (5.4). */
export function parseReaderNameRequest(body: unknown, path = "request"): ReaderNameRequest {
  if (!isRecord(body)) fail(path, "is not an object")
  for (const key of Object.keys(body)) {
    if (key !== "readerName") fail(`${path}.${key}`, "is an unknown key")
  }
  if (!("readerName" in body)) fail(`${path}.readerName`, "is missing")
  if (!isNullableString(body.readerName)) fail(`${path}.readerName`, "is not a string or null")
  const readerName = body.readerName as string | null
  if (readerName !== null && readerName.length > READER_NAME_RAW_MAX) fail(`${path}.readerName`, "is too long")
  return { readerName }
}
