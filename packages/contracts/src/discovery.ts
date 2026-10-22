import { z } from "zod"

import { keywordFoldsToEmpty } from "./keyword-fold.js"

/** v1.4.0 (slice 3): Job Sources, the employer list, Job Postings, Eligibility and Match. */
export const JOB_SOURCES_PATH = "/v1/job-sources"
export const EMPLOYER_LIST_APPROVE_PATH = "/v1/job-sources/employer-list/approve"
export const JOB_POSTINGS_PATH = "/v1/job-postings"
export const JOB_POSTING_LINKS_PATH = "/v1/job-postings/links"
export const ELIGIBILITY_SETTINGS_PATH = "/v1/eligibility-settings"

export const applicationSystemSchema = z.enum(["greenhouse", "lever", "ashby"])
export type ApplicationSystem = z.infer<typeof applicationSystemSchema>

export const remoteBoardKeySchema = z.enum(["himalayas", "remoteok", "remotive", "weworkremotely"])
export type RemoteBoardKey = z.infer<typeof remoteBoardKeySchema>

export const employerListCompanySchema = z
  .object({
    id: z.uuid(),
    position: z.int().positive(),
    company: z.string(),
    applicationSystem: applicationSystemSchema,
    boardToken: z.string(),
    boardUrl: z.url(),
    /** Set for companies the Candidate must decide on at approval (crypto). */
    flag: z.enum(["crypto"]).nullable(),
    note: z.string().nullable(),
  })
  .strict()

export const employerListSchema = z
  .object({
    status: z.enum(["draft", "approved"]),
    approvedAt: z.iso.datetime({ offset: true }).nullable(),
    companies: z.array(employerListCompanySchema),
  })
  .strict()

export const remoteBoardSchema = z
  .object({
    key: remoteBoardKeySchema,
    name: z.string(),
    /** Fixed verification order (AC 1.9): Himalayas 1, Remote OK 2, Remotive 3, We Work Remotely 4. */
    order: z.int().positive(),
    verifiedOn: z.iso.date().nullable(),
    verificationBasis: z.string().nullable(),
    enabled: z.boolean(),
    /** False while the board needs something only the Candidate can obtain (Remotive: written permission). */
    available: z.boolean(),
    unavailableReason: z.string().nullable(),
    attributionName: z.string(),
    attributionUrl: z.url(),
  })
  .strict()

export const jobSourcesResponseSchema = z
  .object({
    employerList: employerListSchema,
    remoteBoards: z.array(remoteBoardSchema),
    /** True once the employer list is approved: the 08:00 Africa/Lagos run is on (C-SRC-8 otherwise). */
    scheduledDiscoveryOn: z.boolean(),
  })
  .strict()
export type JobSourcesResponse = z.infer<typeof jobSourcesResponseSchema>

export const verifyJobSourceRequestSchema = z
  .object({ verifiedOn: z.iso.date(), basis: z.string().trim().min(1).max(2000) })
  .strict()
export type VerifyJobSourceRequest = z.infer<typeof verifyJobSourceRequestSchema>

export const setJobSourceEnabledRequestSchema = z.object({ enabled: z.boolean() }).strict()
export type SetJobSourceEnabledRequest = z.infer<typeof setJobSourceEnabledRequestSchema>

export const ruleResultSchema = z.enum(["met", "unverified", "violated", "not_applicable"])
export const ruleNameSchema = z.enum(["location", "sponsorship", "pay", "hours", "industry"])
export type RuleNameValue = z.infer<typeof ruleNameSchema>

export const jobPostingStatusSchema = z.enum([
  /** Stored; evaluation is queued or running ("Checking"). */
  "checking",
  /** Saved during the cost pause, not evaluated yet ("Waiting to be checked"). */
  "waiting_to_be_checked",
  /** Eligible with a strong core Match; on the Ranked tab. */
  "ranked",
  /** Not eligible: a rule is violated (C-SKIP-1). */
  "excluded",
  /** Skipped by a pre-filter or the Match (C-SKIP-2, 3, 4, 4a). */
  "skipped",
  /** The evaluation could not run or finish (see `evaluationFailure`). */
  "evaluation_failed",
])
export type JobPostingStatus = z.infer<typeof jobPostingStatusSchema>

export const skipReasonSchema = z.enum([
  "unsupported_application_system",
  "not_software_role",
  "violated_rule",
  "uncovered_mandatory_prerequisite",
  "weak_core_match",
  "no_core_responsibilities",
  /** v1.12.0 (EPIC-0004 AC 5.1 step 5): the technology criterion is on and the posting mentions no listed entry. */
  "technology_mismatch",
])
export type SkipReason = z.infer<typeof skipReasonSchema>

export const evaluationFailureSchema = z.enum([
  "not_approved",
  "not_configured",
  "provider_error",
  "invalid_output",
  "timed_out",
  "no_career_profile",
  "posting_unavailable",
])

/**
 * Role families in display order (PRD slice 8, 8R.7): Role Preference tiers
 * first, then the last tier. v1.12.0 adds `backend`, `mobile` and
 * `devops_platform`, which rank in the last tier with `people_management` and
 * `other`.
 */
export const roleFamilySchema = z.enum([
  "senior_frontend",
  "technical_lead",
  "fullstack",
  "product_engineering",
  "backend",
  "mobile",
  "devops_platform",
  "people_management",
  "other",
])
export type RoleFamilyValue = z.infer<typeof roleFamilySchema>

export const employmentTypeSchema = z.enum(["direct", "employer_of_record", "contract"])

export const jobPostingSummarySchema = z
  .object({
    id: z.uuid(),
    title: z.string().nullable(),
    company: z.string().nullable(),
    applicationUrl: z.url(),
    requisitionId: z.string(),
    /** "Greenhouse", "Lever", "Ashby", or the detected name of another system (C-SKIP-3 `{system}`). */
    applicationSystem: z.string(),
    /** Where the Apply action starts. For Himalayas this is the API's applicationLink, never an ATS link. */
    applyUrl: z.url(),
    /** `manual`: never submitted automatically (unsupported system, or a board whose terms require it). */
    applyMode: z.enum(["automatic", "manual"]),
    origin: z.enum(["employer_board", "remote_board", "pasted_link"]),
    /** Board credit the dashboard must show with a followed link, e.g. "via Himalayas". */
    attribution: z.object({ name: z.string(), url: z.url() }).strict().nullable(),
    status: jobPostingStatusSchema,
    skipReason: skipReasonSchema.nullable(),
    /** For `violated_rule`: the first violated rule in AC order. For `uncovered_mandatory_prerequisite`: the requirement text. */
    skipDetail: z.string().nullable(),
    evaluationFailure: evaluationFailureSchema.nullable(),
    roleFamily: roleFamilySchema.nullable(),
    /** 1-based Role Preference rank among `ranked` postings; null otherwise. */
    rank: z.int().positive().nullable(),
    unverifiedLabels: z.array(ruleNameSchema),
    match: z
      .object({
        coveredCount: z.int().nonnegative(),
        totalCount: z.int().nonnegative(),
        /**
         * v1.12.0: the minimum core Match the stored decision used, as a whole percent.
         * The `weak_core_match` line is "core Match {⌊covered·100/total⌋}% is below your {thresholdPercent}%".
         */
        thresholdPercent: z.int().min(1).max(100),
      })
      .strict()
      .nullable(),
    /**
     * v1.12.0 (AC 4.5, 3.6): true only when the technology criterion is on now, the posting has
     * Match evidence, and it has no technology data (evaluated before EPIC-0004 or with a malformed field).
     */
    technologiesNotChecked: z.boolean(),
    discoveredAt: z.iso.datetime({ offset: true }),
  })
  .strict()
export type JobPostingSummary = z.infer<typeof jobPostingSummarySchema>

export const jobPostingsResponseSchema = z
  .object({
    postings: z.array(jobPostingSummarySchema),
    /** Every `waiting_to_be_checked` posting; ignores the tab, the Posting filter and the cursor (8P.11). */
    waitingToBeCheckedCount: z.int().nonnegative(),
    /** v1.12.0: opaque; pass it back as `cursor` with the same tab and filter. Null on the last page. */
    nextCursor: z.string().min(1).nullable(),
    /** v1.12.0: exact number of postings matching the tab and the Posting filter when this page was served. */
    totalCount: z.int().nonnegative(),
    /**
     * v1.13.0 (EPIC-0004 AC 6.3): true only when no posting is ranked, at least one is skipped as
     * `weak_core_match` or `technology_mismatch`, and the criteria differ from 70 with empty lists.
     * Computed from counts over all postings, ignoring the tab, the Posting filter and the cursor
     * (decision D1). Same value on every tab and page.
     */
    criteriaEmptyState: z.boolean(),
  })
  .strict()
export type JobPostingsResponse = z.infer<typeof jobPostingsResponseSchema>

/** v1.12.0 (slice 8): page size bounds and the longest cursor or keyword the API accepts. */
export const JOB_POSTINGS_DEFAULT_LIMIT = 25
export const JOB_POSTINGS_MAX_LIMIT = 100
export const JOB_POSTINGS_CURSOR_MAX_LENGTH = 1024
export const POSTING_KEYWORD_MAX_LENGTH = 100

export const postingsTabSchema = z.enum(["ranked", "skipped", "all"])
export type PostingsTabValue = z.infer<typeof postingsTabSchema>

/** Canonical positive integer text only: "25" yes; "025", "25.0", "1e2", "+5" no (8P.1). */
const limitSchema = z
  .string()
  .regex(/^[1-9]\d{0,2}$/)
  .transform(Number)
  .pipe(z.int().min(1).max(JOB_POSTINGS_MAX_LIMIT))

/**
 * Comma-separated role family keys, sent once (`families=backend,mobile`).
 * Exact keys only; an empty item is refused; a repeated key counts once. The
 * parsed value is deduplicated and in display order, so `mobile,backend` and
 * `backend,mobile,backend` are the same filter. Empty means no family filter.
 */
const familiesSchema = z.string().transform((value, ctx) => {
  if (value === "") return []
  const keys = value.split(",")
  const families = new Set<RoleFamilyValue>()
  for (const key of keys) {
    const parsed = roleFamilySchema.safeParse(key)
    if (!parsed.success) {
      ctx.addIssue({ code: "custom", message: "unknown role family" })
      return z.NEVER
    }
    families.add(parsed.data)
  }
  return roleFamilySchema.options.filter((family) => families.has(family))
})

/**
 * v1.12.1 (F-QA8-01): C0 control characters other than whitespace (U+0000 to
 * U+0008, U+000E to U+001F) and DEL (U+007F). Tab, line feed, vertical tab,
 * form feed and carriage return are whitespace: trimmed at the ends and folded
 * to one space inside, like any other whitespace.
 */
function hasNonWhitespaceControl(value: string): boolean {
  for (let index = 0; index < value.length; index++) {
    const code = value.charCodeAt(index)
    if (code <= 0x08 || (code >= 0x0e && code <= 0x1f) || code === 0x7f) return true
  }
  return false
}

/**
 * A title keyword (8F.4): trimmed; at most 100 UTF-16 code units after
 * trimming; no non-whitespace control character (v1.12.1). Parses to the
 * trimmed string, which may be empty (no keyword).
 */
export const postingKeywordSchema = z
  .string()
  .refine((value) => !hasNonWhitespaceControl(value))
  .transform((value) => value.trim())
  // `.length` (UTF-16 code units), the unit the browser's maxlength counts; zod's max counts differently.
  .refine((value) => value.length <= POSTING_KEYWORD_MAX_LENGTH)

/** Blank means no keyword; so does a keyword that folds to empty (v1.13.1, 8d.13: zero-width, format or combining characters only). */
const keywordSchema = postingKeywordSchema.transform((value) => (keywordFoldsToEmpty(value) ? null : value))

/**
 * Query of `GET /v1/job-postings`. Strict: unknown parameters are refused,
 * and every parameter is sent at most once (a repeated parameter is a 400).
 */
export const jobPostingsQuerySchema = z
  .object({
    tab: postingsTabSchema.default("all"),
    limit: limitSchema.default(JOB_POSTINGS_DEFAULT_LIMIT),
    families: familiesSchema.default([]),
    keyword: keywordSchema.default(null),
    cursor: z.string().min(1).max(JOB_POSTINGS_CURSOR_MAX_LENGTH).nullable().default(null),
  })
  .strict()
export type JobPostingsQuery = z.infer<typeof jobPostingsQuerySchema>

/**
 * Builds a list URL in the order tab, families, keyword, limit, cursor. Leaves
 * out an empty family list, a blank keyword, the default limit and a null cursor.
 */
export function jobPostingsPath(query: {
  tab: PostingsTabValue
  families?: readonly RoleFamilyValue[]
  keyword?: string | null
  limit?: number
  cursor?: string | null
}): string {
  const params = new URLSearchParams({ tab: query.tab })
  if (query.families && query.families.length > 0) params.set("families", query.families.join(","))
  const keyword = query.keyword?.trim() ?? ""
  if (!keywordFoldsToEmpty(keyword)) params.set("keyword", keyword)
  if (query.limit !== undefined && query.limit !== JOB_POSTINGS_DEFAULT_LIMIT) params.set("limit", String(query.limit))
  if (query.cursor) params.set("cursor", query.cursor)
  return `${JOB_POSTINGS_PATH}?${params.toString()}`
}

export const eligibilityRuleSchema = z
  .object({
    rule: ruleNameSchema,
    result: ruleResultSchema,
    /** Verbatim posting text (or the structured field shown as text); null means "The posting doesn't say." */
    quote: z.string().nullable(),
  })
  .strict()

const matchItemSchema = z
  .object({
    text: z.string(),
    /** Approved Career Profile fact ID, or null for "Not covered". */
    factId: z.string().nullable(),
    factText: z.string().nullable(),
  })
  .strict()

export const matchResultSchema = z
  .object({
    verdict: z.enum(["strong", "weak"]),
    weakReason: z.enum(["unmet_mandatory", "coverage_below_threshold", "no_core_responsibilities"]).nullable(),
    coveredCount: z.int().nonnegative(),
    totalCount: z.int().nonnegative(),
    /** The minimum core Match this decision used, as a whole percent (v1.12.0: the Candidate's Job criteria). */
    thresholdPercent: z.int().min(1).max(100),
    careerProfileVersion: z.int().positive(),
    coreResponsibilities: z.array(matchItemSchema),
    mandatoryPrerequisites: z.array(matchItemSchema),
    niceToHave: z.array(matchItemSchema),
  })
  .strict()

/** v1.12.0 (AC 4.4): one verified technology the posting mentions, with its verbatim quote. */
export const postingTechnologySchema = z
  .object({
    name: z.string(),
    quote: z.string(),
    /** True when it matches an entry in the Candidate's lists. Always false when both lists are empty. */
    inCriteria: z.boolean(),
  })
  .strict()
export type PostingTechnology = z.infer<typeof postingTechnologySchema>

export const jobPostingDetailSchema = jobPostingSummarySchema
  .extend({
    /**
     * v1.12.0: verified technologies in model order (at most 40). `null` = no technology data
     * ("not checked"); `[]` = checked and none found. Shown whether or not the criterion is on.
     */
    technologies: z.array(postingTechnologySchema).nullable(),
    postingText: z.string(),
    employmentType: employmentTypeSchema.nullable(),
    eligibility: z
      .object({
        arrangement: z.enum(["remote", "relocation", "onsite"]),
        relocationCountry: z.string().nullable(),
        rules: z.array(eligibilityRuleSchema),
        /** Monthly gross maximum in USD with 2 decimals, e.g. "2000.27"; null when pay is undisclosed or unconvertible. */
        normalizedMonthlyMaxUsd: z.string().nullable(),
        /** Publication date of the rate used for non-USD pay. */
        fxRateDate: z.iso.date().nullable(),
        evaluatedAt: z.iso.datetime({ offset: true }),
      })
      .strict()
      .nullable(),
    match: matchResultSchema.nullable(),
  })
  .strict()
export type JobPostingDetail = z.infer<typeof jobPostingDetailSchema>

export const pasteJobLinkRequestSchema = z.object({ url: z.string().max(2048) }).strict()
export type PasteJobLinkRequest = z.infer<typeof pasteJobLinkRequestSchema>

export const pasteJobLinkResponseSchema = z
  .object({
    /** False when the link resolved to an already stored Job Posting (C-LINK-2). */
    created: z.boolean(),
    posting: jobPostingSummarySchema,
  })
  .strict()
export type PasteJobLinkResponse = z.infer<typeof pasteJobLinkResponseSchema>

const hhmm = z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/)

export const eligibilitySettingsSchema = z
  .object({ hoursCutoff: hhmm, hoursTimeZone: z.string().min(1).max(64) })
  .strict()
export type EligibilitySettings = z.infer<typeof eligibilitySettingsSchema>
