import { foldForKeywords } from "./rule-result.js"

/**
 * Role families for Role Preference (AC 4.11, 4.12). Families in the first tier
 * rank above the second. `people_management`, `other` and (slice 8, 8R.2)
 * `backend`, `mobile` and `devops_platform` are ranked last, never excluded
 * for their family.
 */
export type RoleFamily =
  | "senior_frontend"
  | "technical_lead"
  | "fullstack"
  | "product_engineering"
  | "backend"
  | "mobile"
  | "devops_platform"
  | "people_management"
  | "other"

/** The one tier table. SQL ordering (job-postings-query.ts) is generated from it, so the two cannot drift. */
export const TIER: Readonly<Record<RoleFamily, number>> = {
  senior_frontend: 0,
  technical_lead: 0,
  fullstack: 1,
  product_engineering: 1,
  backend: 2,
  mobile: 2,
  devops_platform: 2,
  people_management: 2,
  other: 2,
}

/** Tier of a stored family; null and unknown values rank as `other`. */
export function tierOf(family: string | null): number {
  return family !== null && Object.hasOwn(TIER, family) ? TIER[family as RoleFamily] : TIER.other
}

const MANAGEMENT_TITLE = /\b(engineering manager|manager,? engineering|head of engineering|director|vp|vice president|people manager)\b/
const MANAGEMENT_DUTIES = /\b(hiring|performance reviews?|line management|people management|direct reports|career development of)\b/
const HANDS_ON = /\b(code|coding|hands-on|hands on|build|implement|write|ship|react|typescript|frontend|front-end)\b/
const LEAD = /\b(tech(nical)? lead|lead engineer|lead developer|team lead|engineering lead|lead (frontend|front-end|software))\b/
const FRONTEND = /\b(frontend|front-end|front end|ui engineer|web engineer|react)\b/
const FULLSTACK = /\b(full[- ]?stack)\b/
const PRODUCT = /\b(product engineer(ing)?)\b/
// Slice 8 (8R.5): title words for the new families, whole words after folding.
const MOBILE = /\b(ios|android|mobile|flutter|swiftui|react native|xamarin|kotlin multiplatform)\b/
const BACKEND = /\b(backend|back-end|back end|server-side|server side)\b/
const DEVOPS_PLATFORM =
  /\b(devops|dev ops|site reliability|sre|reliability engineer|platform engineer(ing)?|infrastructure|infra engineer|cloud engineer|cloud infrastructure)\b/

/**
 * Classifies by title first, then core responsibilities. Manager roles without
 * hands-on work are never "technical lead". Slice 8 (8R.3, D8-11): the five
 * original rules keep their order and precedence; mobile, backend and DevOps
 * and platform are decided from the title only, after them, so they only take
 * titles that used to land in `other`.
 */
export function classifyRoleFamily(title: string, coreResponsibilities: readonly string[]): RoleFamily {
  const folded = foldForKeywords(title)
  const duties = foldForKeywords(coreResponsibilities.join(". "))
  const managing = MANAGEMENT_TITLE.test(folded) || (MANAGEMENT_DUTIES.test(duties) && !HANDS_ON.test(duties))
  if (managing && !LEAD.test(folded)) return "people_management"
  if (LEAD.test(folded)) return MANAGEMENT_DUTIES.test(duties) && !HANDS_ON.test(duties) ? "people_management" : "technical_lead"
  if (FULLSTACK.test(folded)) return "fullstack"
  if (PRODUCT.test(folded)) return "product_engineering"
  // Every frontend IC title ranks in the first tier; the Candidate targets senior roles but a plain title is not excluded.
  if (FRONTEND.test(folded)) return "senior_frontend"
  if (MOBILE.test(folded)) return "mobile"
  if (BACKEND.test(folded)) return "backend"
  if (DEVOPS_PLATFORM.test(folded)) return "devops_platform"
  return "other"
}

export type Rankable = Readonly<{
  id: string
  family: RoleFamily
  coverage: number
  discoveredAt: Date
  /** Found on an employer board (Greenhouse, Lever, Ashby) from the employer list, rather than on a remote board or a pasted link. */
  fromEmployerBoard: boolean
}>

/**
 * Role Preference tier, then higher Match coverage, then (slice 5 prework) an
 * employer-board posting before an equally matched one from a remote board,
 * then earlier discovery, then id for stability.
 */
export function rankPostings(postings: readonly Rankable[]): string[] {
  return [...postings]
    .sort(
      (a, b) =>
        TIER[a.family] - TIER[b.family] ||
        b.coverage - a.coverage ||
        Number(b.fromEmployerBoard) - Number(a.fromEmployerBoard) ||
        a.discoveredAt.getTime() - b.discoveredAt.getTime() ||
        a.id.localeCompare(b.id)
    )
    .map((posting) => posting.id)
}
