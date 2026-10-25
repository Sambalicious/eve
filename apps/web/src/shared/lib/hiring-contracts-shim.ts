/**
 * TEMPORARY local copy of the EPIC-0007 Phase 1 `@eve/contracts` exports
 * (api-contract.md, "Phase 1: Hiring links"). The backend owns
 * `packages/contracts/src/stack-search-links.ts` and `stack-posts.ts` and
 * builds them in parallel; this file lets the web build against the contract
 * first. Nothing imports it except `./hiring-contracts.ts`.
 *
 * SWAP AT INTEGRATION: in `./hiring-contracts.ts` change `"./hiring-contracts-shim"`
 * to `"@eve/contracts"`, then delete this file and `./hiring-contracts-shim.test.ts`
 * (the contracts package carries the builder's own unit tests).
 *
 * The algorithm is copied from the contract's "Query construction (exact)":
 * the worked example in the test must match the contract byte for byte.
 */
import {
  GOOGLE_SEARCH_BASE,
  LINKEDIN_CONTENT_SEARCH_BASE,
  roleFamilySchema,
  type RoleFamilyValue,
} from "@eve/contracts"

/** D4: groups of 4 technologies for hiring links. Practitioner links keep STACK_SEARCH_GROUP_SIZE = 8. */
export const HIRING_SEARCH_GROUP_SIZE = 4

/** AC 2.4, fixed order. Straight apostrophe. */
export const HIRING_PHRASES = ["we're hiring", "we are hiring", "now hiring", "join our team"] as const

/** AC 2.1. Shared, fixed, not editable. No phrase contains `"` or a seniority word. */
export const ROLE_FAMILY_HIRING_PHRASES: Readonly<Record<RoleFamilyValue, readonly string[]>> = {
  senior_frontend: ["frontend engineer", "frontend developer", "front-end engineer"],
  technical_lead: ["tech lead", "technical lead", "lead engineer"],
  fullstack: ["full stack engineer", "fullstack engineer", "full-stack developer"],
  product_engineering: ["product engineer"],
  software_engineering: ["software engineer", "software developer"],
  backend: ["backend engineer", "backend developer", "back-end engineer"],
  mobile: ["mobile engineer", "iOS engineer", "Android engineer"],
  platform_engineering: ["platform engineer"],
  devops_platform: ["DevOps engineer", "site reliability engineer", "SRE"],
  people_management: ["engineering manager", "head of engineering"],
  data_ml: ["data engineer", "machine learning engineer", "ML engineer"],
  solutions_customer: ["solutions architect", "customer architect"],
  other: [],
}

/** AC 2.5: the only hint terms, in this order (contract: `hiringHintTermSchema`). */
const HIRING_HINT_TERMS = ["remote", "relocation", "visa sponsorship"] as const
export type HiringHintTerm = (typeof HIRING_HINT_TERMS)[number]

/** The three Job Preferences booleans Phase 1 reads (architecture r1, SA-4). */
export type HiringHintPreferences = Readonly<{
  remoteAccepted: boolean
  relocationAccepted: boolean
  sponsorshipNeededForRelocation: boolean
}>

/** AC 2.5. `null` (no Job Preferences row, or an unreadable one) gives []. */
export function hiringHintTerms(prefs: HiringHintPreferences | null): HiringHintTerm[] {
  if (prefs === null) return []
  const terms: HiringHintTerm[] = []
  if (prefs.remoteAccepted) terms.push("remote")
  if (prefs.relocationAccepted) terms.push("relocation")
  if (prefs.relocationAccepted && prefs.sponsorshipNeededForRelocation) terms.push("visa sponsorship")
  return terms
}

/** AC 2.2: the targets that have at least one phrase, in roleFamilySchema (catalog) order, unique. */
export function hiringFamilies(targets: readonly RoleFamilyValue[]): RoleFamilyValue[] {
  const targeted = new Set(targets)
  return roleFamilySchema.options.filter((family) => targeted.has(family) && ROLE_FAMILY_HIRING_PHRASES[family].length > 0)
}

/**
 * AC 2.2, 3.7: `requested` if it is in hiringFamilies(targets); else the first of
 * hiringFamilies(targets); else null (the no-family empty state).
 */
export function resolveHiringFamily(
  targets: readonly RoleFamilyValue[],
  requested: string | null | undefined
): RoleFamilyValue | null {
  const families = hiringFamilies(targets)
  return families.find((family) => family === requested) ?? families[0] ?? null
}

export type HiringSearchInput = Readonly<{
  family: RoleFamilyValue
  frameworks: readonly string[]
  technologies: readonly string[]
  hintTerms: readonly HiringHintTerm[]
}>

export type HiringSearchGroup = Readonly<{
  /** Technology terms joined with ", ". "" for the any-technology group (the UI shows C-HP-GROUP-ANY). */
  label: string
  /** This group's technology terms, entered form, saved order. [] for the any-technology group. */
  terms: readonly string[]
  /** Clauses joined with " AND " (AC 3.2). */
  linkedinExpression: string
  /** Clauses joined with " " (AC 3.2). */
  googleExpression: string
  /** AC 3.4. */
  linkedin: string
  /** AC 3.5. */
  google: string
  /** AC 3.6, unencoded: `site:linkedin.com/posts ` + googleExpression. Equal to the decoded `q` of `google`. */
  alertsQuery: string
}>

const clause = (list: readonly string[]): string | null =>
  list.length === 0 ? null : `(${list.map((term) => `"${term}"`).join(" OR ")})`

/** Decision C-1: `encodeURIComponent` plus `'` → `%27`. */
const enc = (value: string) => encodeURIComponent(value).replace(/'/g, "%27")

const query = (params: ReadonlyArray<readonly [string, string]>) =>
  params.map(([key, value]) => `${key}=${enc(value)}`).join("&")

function chunks(terms: readonly string[]): (readonly string[])[] {
  if (terms.length === 0) return [[]]
  const result: (readonly string[])[] = []
  for (let start = 0; start < terms.length; start += HIRING_SEARCH_GROUP_SIZE) {
    result.push(terms.slice(start, start + HIRING_SEARCH_GROUP_SIZE))
  }
  return result
}

/** Pure. No I/O, no AI, no write. Page and daily summary both call it (AC 3.1). */
export function buildHiringSearchGroups({ family, frameworks, technologies, hintTerms }: HiringSearchInput): HiringSearchGroup[] {
  const phrases = ROLE_FAMILY_HIRING_PHRASES[family]
  if (phrases.length === 0) return []
  return chunks([...frameworks, ...technologies]).map((chunk) => {
    const clauses = [clause(HIRING_PHRASES), clause(phrases), clause(chunk), clause(hintTerms)].filter(
      (part): part is string => part !== null
    )
    const linkedinExpression = clauses.join(" AND ")
    const googleExpression = clauses.join(" ")
    const alertsQuery = `site:linkedin.com/posts ${googleExpression}`
    return {
      label: chunk.join(", "),
      terms: chunk,
      linkedinExpression,
      googleExpression,
      linkedin: `${LINKEDIN_CONTENT_SEARCH_BASE}?${query([
        ["keywords", linkedinExpression],
        ["sortBy", '"date_posted"'],
        ["datePosted", '"past-week"'],
      ])}`,
      google: `${GOOGLE_SEARCH_BASE}?${query([
        ["q", alertsQuery],
        ["tbs", "qdr:w"],
      ])}`,
      alertsQuery,
    }
  })
}

export const HIRING_SEARCH_INPUTS_PATH = "/v1/stack-posts/hiring-search-inputs"

export type HiringSearchInputsResponse = { hintTerms: HiringHintTerm[] }

const isHintTerm = (value: unknown): value is HiringHintTerm => HIRING_HINT_TERMS.some((term) => term === value)

/**
 * Stand-in for the contract's strict zod schema
 * `z.object({ hintTerms: z.array(hiringHintTermSchema).max(3) }).strict()`.
 * Only `parse` is offered, the one method the web calls. It throws on any
 * other shape, as zod does.
 */
export const hiringSearchInputsResponseSchema = {
  parse(input: unknown): HiringSearchInputsResponse {
    if (typeof input !== "object" || input === null || Array.isArray(input)) throw new TypeError("Expected an object")
    const keys = Object.keys(input)
    if (keys.length !== 1 || keys[0] !== "hintTerms") throw new TypeError("Expected exactly the key hintTerms")
    const hintTerms: unknown = Reflect.get(input, "hintTerms")
    if (!Array.isArray(hintTerms) || hintTerms.length > 3) throw new TypeError("hintTerms must be an array of at most 3")
    const parsed: HiringHintTerm[] = []
    for (const term of hintTerms) {
      if (!isHintTerm(term)) throw new TypeError("Unknown hint term")
      parsed.push(term)
    }
    return { hintTerms: parsed }
  },
}
