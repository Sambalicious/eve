/**
 * Answer assignment in backend code only (AC 6.7 to 6.11, 6.15; architecture
 * r1 journey 2 step 4). Each form field is classified by its label into a
 * category, and a value is chosen only from the Candidate's Approved Answers,
 * salary answers and settings. Nothing is inferred or written by a model.
 * The first field that cannot be answered decides the Blocked reason.
 */

export type FieldKind = "text" | "textarea" | "select" | "radio" | "checkbox" | "file"

export type FormField = Readonly<{
  ref: string
  label: string
  kind: FieldKind
  required: boolean
  options?: readonly string[]
}>

export type ApprovedAnswerRecord = Readonly<{
  group: "standard" | "sensitive" | "custom"
  topic: string | null
  skill: string | null
  question: string | null
  value: string
}>

export type SalaryAnswer = Readonly<{ amount: string; currency: string; period: "year" | "month" }>

export type AnswerSources = Readonly<{
  fullName: string
  contactLines: readonly string[]
  workAuthorization: string
  answers: readonly ApprovedAnswerRecord[]
  grossSalaryPolicy: SalaryAnswer | null
  currentSalary: SalaryAnswer | null
}>

export type FieldAnswer =
  | Readonly<{ ref: string; kind: "value"; value: string }>
  | Readonly<{ ref: string; kind: "document"; document: "resume" | "cover_letter" }>

export type AssignmentBlock = Readonly<{
  reason: "missing_approved_answer" | "personal_data_request" | "declaration" | "assessment"
  /** The Candidate-facing detail line (design-spec C-BLOCK-*), quoting the form's own label. */
  detail: string
  field: string
}>

export type Assignment = Readonly<{
  answers: readonly FieldAnswer[]
  block: AssignmentBlock | null
  /** AC 5.5: the cover letter is uploaded only where the form accepts one. */
  coverLetterField: boolean
}>

const NIGERIA = /\b(nigeria|nigerian)\b/

/** Labels that ask for data a job application doesn't need (C-BLOCK-8). */
const PERSONAL_DATA = /\b(bank|account number|iban|sort code|routing number|bvn|bank verification|nin\b|national identification|national id|social security|ssn|passport number|tax (id|number)|credit card|mother'?s maiden)\b/
const DECLARATION = /\b(i certify|i declare|i hereby|sign below|signature|sign here|attest)\b/
const ASSESSMENT = /\b(assessment|coding (exercise|challenge|test)|skills test|take-home|take home|exercise)\b/
const SPONSORSHIP = /\bsponsor(ship)?\b/
const AUTHORIZED = /\b(authori[sz]ed|eligible|legally (able|permitted)|right) to work\b/
const LOCATION = /\b(where are you (currently )?(located|based)|current location|location|city of residence|where do you live)\b/
const RESUME = /\b(resume|résumé|cv|curriculum vitae)\b/
const COVER_LETTER = /\bcover letter\b/
const FIRST_NAME = /\b(first|given) name\b/
const LAST_NAME = /\b(last|family) name\b|\bsurname\b/
const FULL_NAME = /^(full )?name\b|\bfull name\b|\byour name\b/
const EMAIL = /\be-?mail\b/
const PHONE = /\b(phone|mobile|telephone)\b/
const CURRENT_SALARY = /\b(current|present) (salary|compensation|pay)\b/
const EXPECTED_SALARY = /\b(salary|compensation|pay)\b/
const SENSITIVE: ReadonlyArray<readonly [topic: string, pattern: RegExp]> = [
  ["veteran_status", /\bveteran\b/],
  ["disability", /\bdisabilit(y|ies)\b/],
  ["demographic", /\b(gender|race|ethnicity|ethnic|sexual orientation|pronouns|hispanic|latino)\b/],
]
const STANDARD: ReadonlyArray<readonly [topic: string, pattern: RegExp]> = [
  ["notice_period", /\bnotice period\b/],
  ["start_date", /\b(start date|when can you start|earliest start|available to start)\b/],
  ["profile_links", /\b(linkedin|github|portfolio|personal website|website)\b/],
  ["relocation_willingness", /\brelocat(e|ion)\b/],
]
const SKILL_YEARS = /\byears of ([\p{L}\p{N}.+#/ -]+?) experience\b|\bexperience (?:do you have )?(?:with|in) ([\p{L}\p{N}.+#/ -]+?)\b(?:\?|$)/u

export type Leftover = Readonly<{ field: FormField; block: AssignmentBlock }>

export type AnswerPlan = Readonly<{
  /** Fields backend code answers itself (deterministic fill). */
  answers: readonly FieldAnswer[]
  /**
   * Required free questions code could not answer from an Approved Answer
   * ("Nothing was guessed"). Only these may go to the form agent; each keeps
   * the Missing Approved Answer block it gets if the agent leaves it empty.
   */
  leftovers: readonly Leftover[]
  /** A block no agent may resolve: sensitive, salary, personal data, declaration, assessment, missing contact data. */
  block: AssignmentBlock | null
  coverLetterField: boolean
}>

/** Deterministic-first (architecture r1 journey 2 steps 4, 6, 7): code answers, agent leftovers, hard blocks. */
export function planAnswers(fields: readonly FormField[], sources: AnswerSources): AnswerPlan {
  const answers: FieldAnswer[] = []
  const leftovers: Leftover[] = []
  let coverLetterField = false
  for (const field of fields) {
    const outcome = answerFor(field, sources)
    if (outcome === "skip") continue
    if ("leftover" in outcome) {
      leftovers.push({ field, block: outcome.leftover })
      continue
    }
    if ("reason" in outcome) return { answers, leftovers, block: outcome, coverLetterField }
    if (outcome.kind === "document" && outcome.document === "cover_letter") coverLetterField = true
    answers.push(withoutSource(outcome))
  }
  return { answers, leftovers, block: null, coverLetterField }
}

/** Code only, no agent: the first unanswerable field (leftover or hard block, in form order) decides the Blocked reason. */
export function assignAnswers(fields: readonly FormField[], sources: AnswerSources): Assignment {
  const answers: FieldAnswer[] = []
  let coverLetterField = false
  for (const field of fields) {
    const outcome = answerFor(field, sources)
    if (outcome === "skip") continue
    if ("leftover" in outcome) return { answers, block: outcome.leftover, coverLetterField }
    if ("reason" in outcome) return { answers, block: outcome, coverLetterField }
    if (outcome.kind === "document" && outcome.document === "cover_letter") coverLetterField = true
    answers.push(withoutSource(outcome))
  }
  return { answers, block: null, coverLetterField }
}

export type CatalogEntry = Readonly<{ key: string; description: string }>

/**
 * The answer keys the form agent may choose from: standard, skill-years and
 * custom Approved Answers, described without their values. Sensitive answers,
 * salary, contact details and settings are never in it.
 */
export function agentCatalog(sources: AnswerSources): readonly CatalogEntry[] {
  return catalogRecords(sources).map(({ key, description }) => ({ key, description }))
}

/** Backend-side lookup: the value behind a catalog key, or null. Never sent to a model. */
export function catalogValue(sources: AnswerSources, key: string): string | null {
  return catalogRecords(sources).find((record) => record.key === key)?.value ?? null
}

function catalogRecords(sources: AnswerSources): ReadonlyArray<CatalogEntry & { value: string }> {
  return sources.answers.flatMap((answer, index) => {
    if (answer.group === "sensitive") return []
    const key = `A${index + 1}`
    const description =
      answer.group === "custom"
        ? `Custom answer to "${answer.question ?? ""}"`
        : answer.topic === "skill_years"
          ? `Years of experience with ${answer.skill ?? ""}`
          : `Standard answer: ${(answer.topic ?? "").replace(/_/g, " ")}`
    return [{ key, description, value: answer.value }]
  })
}

/** Where a planned value comes from (contract `FormAnswerSource`, sample review). */
export type AnswerSource =
  | "approved_answer_standard"
  | "approved_answer_custom"
  | "approved_answer_skill"
  | "approved_answer_sensitive"
  | "salary_gross_policy"
  | "salary_current"
  | "settings_contact"
  | "settings_location"
  | "settings_work_authorization"
  | "rule_sponsorship"
  | "document_resume"
  | "document_cover_letter"

export type SourcedAnswer = FieldAnswer & Readonly<{ source: AnswerSource }>
export type Outcome = SourcedAnswer | AssignmentBlock | Readonly<{ leftover: AssignmentBlock }> | "skip"

/** One field's outcome with its source; `planAnswers` and `assignAnswers` drop the source. */
export function answerFor(field: FormField, sources: AnswerSources): Outcome {
  const label = normalise(field.label)
  const value = (text: string, source: AnswerSource): SourcedAnswer => ({ ref: field.ref, kind: "value", value: text, source })
  const contact = (text: string) => value(text, "settings_contact")
  const missing = (detail: string): AssignmentBlock | "skip" =>
    field.required ? { reason: "missing_approved_answer", detail, field: field.label } : "skip"
  const askedFor = `The form asks "${field.label}" and you have no Approved Answer for it. Nothing was guessed.`
  // A free question code could not answer: the form agent may pick an approved key for it.
  const free = (): Outcome => (field.required ? { leftover: { reason: "missing_approved_answer", detail: askedFor, field: field.label } } : "skip")

  if (field.kind === "file") {
    if (COVER_LETTER.test(label)) return { ref: field.ref, kind: "document", document: "cover_letter", source: "document_cover_letter" }
    if (RESUME.test(label)) return { ref: field.ref, kind: "document", document: "resume", source: "document_resume" }
    return free()
  }
  if (DECLARATION.test(label)) {
    return { reason: "declaration", detail: `The form asks you to sign a declaration: "${field.label}". Only you can sign it.`, field: field.label }
  }
  if (ASSESSMENT.test(label)) {
    return { reason: "assessment", detail: `The form includes an assessment: "${field.label}". Only you can take it.`, field: field.label }
  }
  const custom = customAnswer(field.label, sources.answers)
  if (PERSONAL_DATA.test(label)) {
    if (custom !== null) return value(custom, "approved_answer_custom")
    return { reason: "personal_data_request", detail: `The form asks for "${field.label}", which a job application doesn't need. Nothing was entered.`, field: field.label }
  }
  for (const [topic, pattern] of SENSITIVE) {
    if (!pattern.test(label)) continue
    const answer = sources.answers.find((item) => item.group === "sensitive" && item.topic === topic)
    if (answer) return value(answer.value, "approved_answer_sensitive")
    // AC 6.8: a sensitive question with no Approved Answer blocks even when it is voluntary.
    return {
      reason: "missing_approved_answer",
      detail: `The form asks a sensitive question, "${field.label}", and you have no Approved Answer for it. Nothing was inferred.`,
      field: field.label,
    }
  }
  if (SPONSORSHIP.test(label)) return value("Yes", "rule_sponsorship")
  if (AUTHORIZED.test(label)) return value(authorizedIn(label, sources.workAuthorization) ? "Yes" : "No", "settings_work_authorization")
  if (CURRENT_SALARY.test(label)) {
    if (sources.currentSalary) return value(salaryText(sources.currentSalary, " gross"), "salary_current")
    return missing("The form asks for your current salary and you haven't approved a current-salary answer.")
  }
  if (EXPECTED_SALARY.test(label)) {
    if (sources.grossSalaryPolicy && policyCovers(label, sources.grossSalaryPolicy)) return value(salaryText(sources.grossSalaryPolicy, ""), "salary_gross_policy")
    return missing(`The form asks "${field.label}", which your gross-salary policy doesn't cover.`)
  }
  if (FIRST_NAME.test(label)) return nonEmpty(sources.fullName.split(/\s+/)[0], contact, missing, askedFor)
  if (LAST_NAME.test(label)) return nonEmpty(sources.fullName.split(/\s+/).slice(1).join(" "), contact, missing, askedFor)
  if (EMAIL.test(label)) return nonEmpty(sources.contactLines.find((line) => /\S+@\S+\.\S+/.test(line)), contact, missing, askedFor)
  if (PHONE.test(label)) return nonEmpty(sources.contactLines.find((line) => /\d[\d\s()+-]{6,}\d/.test(line) && !/@/.test(line)), contact, missing, askedFor)
  if (LOCATION.test(label)) return nonEmpty(locationLine(sources.contactLines), (text) => value(text, "settings_location"), missing, askedFor)
  if (FULL_NAME.test(label)) return nonEmpty(sources.fullName, contact, missing, askedFor)
  if (custom !== null) return value(custom, "approved_answer_custom")
  const skill = SKILL_YEARS.exec(label)
  if (skill) {
    const name = normalise(skill[1] ?? skill[2] ?? "")
    const answer = sources.answers.find((item) => item.topic === "skill_years" && normalise(item.skill ?? "") === name)
    return answer ? value(answer.value, "approved_answer_skill") : free()
  }
  for (const [topic, pattern] of STANDARD) {
    if (!pattern.test(label)) continue
    const answer = sources.answers.find((item) => item.group === "standard" && item.topic === topic)
    return answer ? value(answer.value, "approved_answer_standard") : free()
  }
  // AC 6.15: anything else is a custom question, answered only from a custom Approved Answer key.
  return free()
}

function withoutSource(answer: SourcedAnswer): FieldAnswer {
  return answer.kind === "value" ? { ref: answer.ref, kind: "value", value: answer.value } : { ref: answer.ref, kind: "document", document: answer.document }
}

function nonEmpty(
  text: string | undefined,
  value: (text: string) => SourcedAnswer,
  missing: (detail: string) => AssignmentBlock | "skip",
  detail: string
): SourcedAnswer | AssignmentBlock | "skip" {
  return text && text.trim() !== "" ? value(text.trim()) : missing(detail)
}

/** AC 6.15: a custom question matches its Approved Answer case- and space-insensitively, and nothing else does. */
function customAnswer(label: string, answers: readonly ApprovedAnswerRecord[]): string | null {
  const wanted = normalise(label)
  return answers.find((item) => item.group === "custom" && normalise(item.question ?? "") === wanted)?.value ?? null
}

/** AC 6.11: "none outside Nigeria" means authorized only in Nigeria. */
function authorizedIn(label: string, workAuthorization: string): boolean {
  if (NIGERIA.test(label)) return true
  const setting = normalise(workAuthorization)
  if (setting === "none outside nigeria" || setting === "") return false
  return false
}

/** The contact line that names a place: no digit, "@" or link. */
function locationLine(lines: readonly string[]): string | undefined {
  return lines.find((line) => !/[\d@]|https?:|www\.|\.com\b|linkedin/i.test(line))
}

/**
 * AC 6.10: the policy covers a question only when the question's currency and
 * period, where it states them, are the policy's, and it does not ask for a
 * total that includes bonus, equity or benefits, or for net pay.
 */
function policyCovers(label: string, policy: SalaryAnswer): boolean {
  if (/\b(bonus|equity|stock|total compensation|ote|on-target|benefits|net|take-home)\b/.test(label)) return false
  const currencies = label.match(/\b(usd|eur|gbp|ngn|cad|aud|chf)\b/g) ?? []
  if (currencies.some((currency) => currency !== policy.currency.toLowerCase())) return false
  if (/\b(month|monthly)\b/.test(label) && policy.period !== "month") return false
  if (/\b(annual|annually|year|yearly|per annum)\b/.test(label) && policy.period !== "year") return false
  if (/\b(hour|hourly|day rate|daily)\b/.test(label)) return false
  return true
}

function salaryText(salary: SalaryAnswer, suffix: string): string {
  const amount = Number(salary.amount).toLocaleString("en-US", { maximumFractionDigits: 2 })
  return `${salary.currency} ${amount} per ${salary.period}${suffix}`
}

function normalise(text: string): string {
  return text.normalize("NFKC").toLowerCase().replace(/[’']/g, "'").replace(/\s+/g, " ").trim()
}
