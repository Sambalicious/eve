import type { FxTable } from "../fx-rates.js"
import { type HoursSettings, evaluateHours } from "./hours.js"
import { evaluateIndustry } from "./industry.js"
import { countriesIn, isExcludedCountry } from "./locations.js"
import { type PayOutcome, type PayRange, evaluatePay } from "./pay.js"
import { type RuleName, type RuleOutcome, RULE_NAMES, foldForKeywords, sentencesOf } from "./rule-result.js"

export type WorkArrangement = "remote" | "relocation" | "onsite" | "unclear"
export type EmploymentType = "direct" | "employer_of_record" | "contract"

/**
 * What the model extracted. Every quote has already been checked to be a
 * substring of the posting (others were set to null). These are pointers and
 * labels only: no field here can set a rule result on its own.
 */
export type PostingFacts = Readonly<{
  workArrangement: WorkArrangement
  locationQuote: string | null
  relocationCountry: string | null
  relocationQuote: string | null
  sponsorshipQuote: string | null
  payQuote: string | null
  hoursQuote: string | null
  employerBusiness: string | null
  businessQuote: string | null
  employmentType: EmploymentType | null
}>

/** Fields read straight from the board API, preferred over anything parsed from text. */
export type StructuredFields = Readonly<{
  workplace: "remote" | "onsite" | "hybrid" | null
  /** Countries or regions the board says the role is limited to. Empty means worldwide; null means not given. */
  locationRestrictions: readonly string[] | null
  pay: PayRange | null
  employmentType: EmploymentType | null
}>

export type EligibilityInput = Readonly<{
  postingText: string
  facts: PostingFacts
  structured: StructuredFields
  settings: HoursSettings
  rates: FxTable
  evaluatedOn: Date
}>

export type EligibilityOutcome = Readonly<{
  arrangement: "remote" | "relocation" | "onsite"
  relocationCountry: string | null
  employmentType: EmploymentType | null
  rules: Readonly<Record<Exclude<RuleName, "pay">, RuleOutcome>> & Readonly<{ pay: PayOutcome }>
}>

export type EligibilityDecision = Readonly<{
  eligible: boolean
  violatedRules: RuleName[]
  /** Rules shown as "Unverified: {rule}" labels, in AC order. Never includes a not-applicable rule. */
  unverifiedLabels: RuleName[]
}>

const RELOCATION = /\b(relocat(e|ion|ing)|must (move|be willing to move) to|move to|moving to)\b/
/** A positive remote statement. "Distributed systems" or "remote" inside a negation is not one. */
const REMOTE = /\b(remote|work from (home|anywhere)|fully distributed|distributed (team|company)|home[- ]based)\b/
/** Onsite and office floors that win over any remote reading (SEC-302). */
const ONSITE = [
  /\b(not|isn't|is not|no)( a| an)? (fully )?remote\b/,
  /\bremote (work )?(is )?not (possible|available|offered|an option)\b/,
  /\b(on-?site|in-?person|in the office|in office|office-based|office based)\b/,
  /\b\d+ days? (a|per) week\b/,
  /\bdays? (a|per) week in\b/,
  /\bbased (in|at|out of) (our|the) [a-z .'-]*office\b/,
  /\b(our|the) [a-z .'-]+ office\b(?! (is|are) optional)/,
  /\b[a-z]+ office, \d/,
]
const NIGERIA = /\b(nigeria|nigerian|lagos|abuja)\b/
const NIGERIA_REFUSED = [
  /\b(cannot|can't|can ?not|unable to|do not|don't|not able to|won't|will not) (hire|employ|accept|consider)\b[^.;]*\b(nigeria|lagos)\b/,
  /\b(excluding|except|not including|not open to|not available in|outside of)\b[^.;]*\b(nigeria|lagos)\b/,
]
/** A negation in a clause that names Nigeria excludes it (F-QA3-03). */
const NIGERIA_NEGATION =
  /\b(not|no|never|cannot|can't|can ?not|unable|don't|do not|doesn't|does not|won't|will not|aren't|isn't|excluding|excluded|exclude|except|outside( of)?|other than|barring|besides|apart from|unsupported|ineligible|restricted|prohibited|unavailable)\b/
/** Words that say a clause includes Nigeria. */
const NIGERIA_INCLUSION =
  /\b(open to|including|includes|include|welcome[sd]?|eligible|accepted|accept|hire|hiring|hires|considered|consider|available|based in|located in|living in|residing in|work from|from anywhere in|candidates in|applicants in|anywhere in)\b/
/** A bare location list ("Remote, Lagos, Nigeria", "Location: Nigeria"). */
const LOCATION_LIST = /^(location: ?)?((remote|hybrid|on-?site|lagos|abuja|nigeria|africa|emea|kenya|ghana|south africa|worldwide|global)[ ,/|()-]*)+$/

const WORLDWIDE = /\b(anywhere in the world|worldwide|work from anywhere|globally|global remote|any country)\b/
const RESTRICTED_REGION = String.raw`(u\.?s\.?a?|united states|america|north america|americas|canada|uk|u\.k\.|united kingdom|eu|e\.u\.|europe|european union|latam|latin america|apac|asia|india|germany|france|spain|portugal|poland|ireland|netherlands|australia|brazil|mexico|philippines)`
const RESTRICTIONS = [
  new RegExp(String.raw`\b${RESTRICTED_REGION}[- ](only|based only|residents only)\b`),
  new RegExp(String.raw`\b(only|must be|must live|must reside|located|based|residing) (in|within) (the )?${RESTRICTED_REGION}\b`),
  new RegExp(String.raw`\bremote within (the )?${RESTRICTED_REGION}\b`),
  new RegExp(String.raw`\b${RESTRICTED_REGION}[- ]based\b`),
]
const SPONSORSHIP_REFUSED = [
  /\b(unable to|cannot|can't|can ?not|do not|don't|won't|will not|not able to|does not|doesn't)( offer| provide)?( visa)? sponsor/,
  /\bsponsorship (is |will )?not (be )?(available|offered|provided|possible)\b/,
  /\bno (visa )?sponsorship\b/,
  /\bwithout (visa )?sponsorship\b/,
]
const SPONSORSHIP_OFFERED = [/\bvisa sponsorship\b/, /\bsponsor(ship)? (is )?(provided|available|offered)\b/, /\bwe (will )?sponsor\b/, /\bwith (visa )?sponsorship\b/]
const EMPLOYMENT_TYPES: ReadonlyArray<readonly [EmploymentType, RegExp]> = [
  ["employer_of_record", /\b(employer[- ]of[- ]record|eor)\b/],
  ["contract", /\b(contract(or|ing)?|freelance|independent contractor)\b/],
  ["direct", /\b(direct employment|full[- ]time|permanent|employee)\b/],
]

/**
 * Computes every Eligibility rule in code (AC 4.1 to 4.8). Structured board
 * fields come first, then keyword floors over the posting text. Model output is
 * used only for the employer's business and to fill a quote the code found no
 * better text for; it can never turn a violated result into anything else.
 */
export function evaluateEligibility(input: EligibilityInput): EligibilityOutcome {
  const sentences = sentencesOf(input.postingText)
  const relocation = findRelocation(sentences, input.structured)
  const arrangement = relocation ? "relocation" : isRemote(input) ? "remote" : "onsite"
  const relocationCountry = relocation?.country ?? null
  return {
    arrangement,
    relocationCountry,
    employmentType: input.structured.employmentType ?? employmentTypeIn(input.postingText) ?? input.facts.employmentType,
    rules: {
      location: relocation ? locationForRelocation(relocation) : locationForRemote(sentences, input),
      sponsorship: arrangement === "remote" ? { result: "not_applicable", quote: null } : sponsorship(sentences),
      pay: evaluatePay({ structured: input.structured.pay, quote: input.facts.payQuote, postingText: input.postingText }, input.rates),
      hours: evaluateHours(input.postingText, input.settings, input.evaluatedOn),
      industry: evaluateIndustry({
        postingText: input.postingText,
        employerBusiness: input.facts.employerBusiness,
        businessQuote: input.facts.businessQuote,
      }),
    },
  }
}

/** AC 4.9: any violated rule excludes; Unverified rules never block and become labels. */
export function decideEligibility(outcome: EligibilityOutcome): EligibilityDecision {
  const violatedRules = RULE_NAMES.filter((rule) => outcome.rules[rule].result === "violated")
  const unverifiedLabels = RULE_NAMES.filter((rule) => outcome.rules[rule].result === "unverified")
  return { eligible: violatedRules.length === 0, violatedRules, unverifiedLabels }
}

type Relocation = Readonly<{ country: string | null; quote: string }>

function findRelocation(sentences: readonly string[], structured: StructuredFields): Relocation | null {
  for (const sentence of sentences) {
    const folded = foldForKeywords(sentence)
    if (!RELOCATION.test(folded)) continue
    const countries = countriesIn(folded.replace(NIGERIA, " "))
    return { country: countries[0] ?? null, quote: sentence }
  }
  if (structured.workplace === "onsite" || structured.workplace === "hybrid") {
    const country = (structured.locationRestrictions ?? []).flatMap((place) => countriesIn(foldForKeywords(place)))[0]
    const inNigeria = (structured.locationRestrictions ?? []).some((place) => NIGERIA.test(foldForKeywords(place)))
    if (country && !inNigeria) return { country, quote: (structured.locationRestrictions ?? []).join(", ") }
  }
  return null
}

/**
 * Remote or not, decided in code (SEC-302). Structured board fields come first.
 * Then any onsite or office floor in the text means not remote, whatever the
 * model says. Otherwise a positive remote statement in the text makes it
 * remote. The model can only narrow: "onsite" or "relocation" turns a remote
 * reading off, and "remote" alone never turns one on. Hybrid with office days
 * counts as onsite for sponsorship.
 */
function isRemote(input: EligibilityInput): boolean {
  if (input.structured.workplace === "remote") return true
  if (input.structured.workplace !== null) return false
  const sentences = sentencesOf(input.postingText).map(foldForKeywords)
  if (sentences.some((sentence) => ONSITE.some((pattern) => pattern.test(sentence)))) return false
  if (input.facts.workArrangement === "onsite" || input.facts.workArrangement === "relocation") return false
  return sentences.some((sentence) => REMOTE.test(sentence))
}

function locationForRelocation(relocation: Relocation): RuleOutcome {
  if (relocation.country === null) return { result: "unverified", quote: relocation.quote }
  return { result: isExcludedCountry(relocation.country) ? "violated" : "met", quote: relocation.quote }
}

function locationForRemote(sentences: readonly string[], input: EligibilityInput): RuleOutcome {
  for (const sentence of sentences) {
    const folded = foldForKeywords(sentence)
    if (NIGERIA_REFUSED.some((pattern) => pattern.test(folded)) || nigeriaNegated(folded)) return { result: "violated", quote: sentence }
  }
  const restrictions = input.structured.locationRestrictions
  if (restrictions && restrictions.length > 0) {
    const label = restrictions.join(", ")
    const nigeria = restrictions.some((place) => NIGERIA.test(foldForKeywords(place)))
    return { result: nigeria ? "met" : "violated", quote: label }
  }
  for (const sentence of sentences) {
    if (nigeriaIncluded(foldForKeywords(sentence))) return { result: "met", quote: sentence }
  }
  for (const sentence of sentences) {
    const folded = foldForKeywords(sentence)
    if (RESTRICTIONS.some((pattern) => pattern.test(folded))) return { result: "violated", quote: sentence }
  }
  const worldwide = sentences.find((sentence) => WORLDWIDE.test(foldForKeywords(sentence)))
  return { result: "unverified", quote: worldwide ?? input.facts.locationQuote }
}

/**
 * Clauses of a folded sentence, split on ";", "but", "however" and commas that
 * start a new clause. A list of places ("Nigeria, Ghana or Kenya") stays with
 * its clause because a comma followed by a place name does not split.
 */
function clausesOf(folded: string): string[] {
  return folded
    .split(/;|\bbut\b|\bhowever\b|,(?=\s*(?:we|you|they|this|the role|it|and we|which|although|though)\b)/)
    .map((clause) => clause.trim())
    .filter((clause) => clause !== "")
}

/** True when a clause names Nigeria and is negated (F-QA3-03). */
function nigeriaNegated(folded: string): boolean {
  return clausesOf(folded).some((clause) => NIGERIA.test(clause) && NIGERIA_NEGATION.test(clause))
}

/** True only when a clause positively includes Nigeria; merely naming it is not enough. */
function nigeriaIncluded(folded: string): boolean {
  return clausesOf(folded).some(
    (clause) => NIGERIA.test(clause) && !NIGERIA_NEGATION.test(clause) && (NIGERIA_INCLUSION.test(clause) || LOCATION_LIST.test(clause))
  )
}

function sponsorship(sentences: readonly string[]): RuleOutcome {
  for (const sentence of sentences) {
    if (SPONSORSHIP_REFUSED.some((pattern) => pattern.test(foldForKeywords(sentence)))) return { result: "violated", quote: sentence }
  }
  for (const sentence of sentences) {
    if (SPONSORSHIP_OFFERED.some((pattern) => pattern.test(foldForKeywords(sentence)))) return { result: "met", quote: sentence }
  }
  return { result: "unverified", quote: null }
}

function employmentTypeIn(text: string): EmploymentType | null {
  const folded = foldForKeywords(text)
  for (const [type, pattern] of EMPLOYMENT_TYPES) if (pattern.test(folded)) return type
  return null
}
