import {
  CSRF_HEADER,
  EMPLOYER_LIST_APPROVE_PATH,
  JOB_POSTING_LINKS_PATH,
  JOB_POSTINGS_PATH,
  JOB_SOURCES_PATH,
  jobPostingDetailSchema,
  jobPostingsQuerySchema,
  jobPostingsResponseSchema,
  jobSourcesResponseSchema,
  pasteJobLinkRequestSchema,
  pasteJobLinkResponseSchema,
  setJobSourceEnabledRequestSchema,
  verifyJobSourceRequestSchema,
  type JobPostingDetail,
  type JobPostingSummary,
  type JobSourcesResponse,
} from "@eve/contracts"
import { http, HttpResponse, type JsonBodyType } from "msw"

import { apiErrorResponse, TEST_CSRF_TOKEN } from "./contract-handlers"

/**
 * An in-memory stand-in for the slice 3 API (api-contract.md v1.4.0): Job
 * Sources, the employer list, Job Postings and pasted links. Every body is
 * parsed with the contract schema before it is sent, so a test can't pass
 * against a shape the API doesn't send.
 */
export interface DiscoveryState {
  postings: JobPostingDetail[]
  waitingToBeCheckedCount: number
  /** v1.12.0 (AC 6.3): the server computes it from counts; tests set it directly. */
  criteriaEmptyState: boolean
  sources: JobSourcesResponse
  /** What the next pasted, new link becomes. */
  nextPasted: (url: string) => JobPostingDetail
}

const NOW = "2026-10-19T09:00:00.000Z"
let idCounter = 0
export const postingId = () => `10000000-0000-4000-8000-${String(++idCounter).padStart(12, "0")}`

/** An evaluated, ranked posting with every rule met and a strong Match. */
export function rankedPosting(overrides: Partial<JobPostingDetail> = {}): JobPostingDetail {
  return {
    id: postingId(),
    title: "Senior Frontend Engineer",
    company: "Acme Payments",
    applicationUrl: "https://boards.greenhouse.io/acme/jobs/1042",
    requisitionId: "R-1042",
    applicationSystem: "Greenhouse",
    applyUrl: "https://boards.greenhouse.io/acme/jobs/1042",
    applyMode: "automatic",
    origin: "employer_board",
    attribution: null,
    status: "ranked",
    skipReason: null,
    skipDetail: null,
    evaluationFailure: null,
    roleFamily: "senior_frontend",
    rank: 1,
    unverifiedLabels: [],
    match: null,
    technologiesNotChecked: false,
    technologies: null,
    discoveredAt: NOW,
    postingText: "Acme builds payment APIs for merchants.\nRemote, open to candidates in Nigeria.",
    employmentType: "direct",
    eligibility: {
      arrangement: "remote",
      relocationCountry: null,
      rules: [
        { rule: "location", result: "met", quote: "Remote, open to candidates in Nigeria" },
        { rule: "sponsorship", result: "not_applicable", quote: null },
        { rule: "pay", result: "met", quote: "Salary USD 60,000–80,000 per year" },
        { rule: "hours", result: "met", quote: "Core hours 10:00–18:00 WAT" },
        { rule: "industry", result: "met", quote: "Acme builds payment APIs for merchants" },
      ],
      normalizedMonthlyMaxUsd: "6666.67",
      fxRateDate: null,
      evaluatedAt: NOW,
    },
    ...overrides,
  }
}

/** A strong Match result with 2 of 2 core duties covered, for `match` on a detail. */
export function strongMatch(): NonNullable<JobPostingDetail["match"]> {
  return {
    verdict: "strong",
    weakReason: null,
    coveredCount: 2,
    totalCount: 2,
    thresholdPercent: 70,
    careerProfileVersion: 1,
    coreResponsibilities: [
      { text: "Build React features", factId: "F1", factText: "Built a React and TypeScript merchant dashboard" },
      { text: "Mentor engineers", factId: "F3", factText: "Mentored 6 junior developers" },
    ],
    mandatoryPrerequisites: [{ text: "5+ years TypeScript", factId: null, factText: null }],
    niceToHave: [{ text: "GraphQL", factId: null, factText: null }],
  }
}

export function draftSources(): JobSourcesResponse {
  return {
    employerList: {
      status: "draft",
      approvedAt: null,
      companies: [
        company(1, "Railway", "ashby", "railway"),
        company(2, "Phantom", "ashby", "phantom", "crypto", "Crypto wallet. Decide at approval."),
        company(3, "GitLab", "greenhouse", "gitlab"),
      ],
    },
    remoteBoards: [
      board("himalayas", "Himalayas", 1, "https://himalayas.app", { verifiedOn: "2026-10-19", verificationBasis: "Terms clauses 30A and 113 allow API use with credit." }),
      board("remoteok", "Remote OK", 2, "https://remoteok.com", { verifiedOn: "2026-10-19", verificationBasis: "API terms allow use with a link back." }),
      board("remotive", "Remotive", 3, "https://remotive.com", {
        available: false,
        unavailableReason: "Remotive's terms (section 8) require written permission for automated access. The Candidate must obtain it first.",
      }),
      board("weworkremotely", "We Work Remotely", 4, "https://weworkremotely.com"),
    ],
    scheduledDiscoveryOn: false,
  }
}

function company(
  position: number,
  name: string,
  applicationSystem: "greenhouse" | "lever" | "ashby",
  token: string,
  flag: "crypto" | null = null,
  note: string | null = null
) {
  const urls = {
    ashby: `https://api.ashbyhq.com/posting-api/job-board/${token}?includeCompensation=true`,
    greenhouse: `https://boards-api.greenhouse.io/v1/boards/${token}/jobs?content=true`,
    lever: `https://api.lever.co/v0/postings/${token}?mode=json`,
  }
  return {
    id: `20000000-0000-4000-8000-${String(position).padStart(12, "0")}`,
    position,
    company: name,
    applicationSystem,
    boardToken: token,
    boardUrl: urls[applicationSystem],
    flag,
    note,
  }
}

function board(
  key: JobSourcesResponse["remoteBoards"][number]["key"],
  name: string,
  order: number,
  url: string,
  overrides: Partial<JobSourcesResponse["remoteBoards"][number]> = {}
): JobSourcesResponse["remoteBoards"][number] {
  return {
    key,
    name,
    order,
    verifiedOn: null,
    verificationBasis: null,
    enabled: false,
    available: true,
    unavailableReason: null,
    attributionName: name,
    attributionUrl: url,
    ...overrides,
  }
}

function summaryOf(detail: JobPostingDetail): JobPostingSummary {
  // eslint-disable-next-line @typescript-eslint/no-unused-vars
  const { postingText, employmentType, eligibility, match, technologies, ...summary } = detail
  return {
    ...summary,
    match: match && { coveredCount: match.coveredCount, totalCount: match.totalCount, thresholdPercent: match.thresholdPercent },
  }
}

export function createDiscoveryApi(initial: Partial<DiscoveryState> = {}) {
  const state: DiscoveryState = {
    postings: [],
    waitingToBeCheckedCount: 0,
    criteriaEmptyState: false,
    sources: draftSources(),
    nextPasted: (url) =>
      rankedPosting({ applicationUrl: url, applyUrl: url, status: "checking", rank: null, eligibility: null, match: null, title: null, company: null }),
    ...initial,
  }
  const requests: { method: string; path: string; body: unknown }[] = []
  /** Every `GET /v1/job-postings` query string, in order (`tab=all&cursor=…`). */
  const listRequests: URLSearchParams[] = []
  const respond = <T,>(schema: { parse: (input: unknown) => T }, body: T, status = 200) =>
    HttpResponse.json(schema.parse(body) as JsonBodyType, { status })
  const csrfRefused = (request: Request) => request.headers.get(CSRF_HEADER) !== TEST_CSRF_TOKEN
  const readJson = async (request: Request): Promise<unknown> => request.json().catch(() => undefined)
  const record = (request: Request, body: unknown) =>
    requests.push({ method: request.method, path: new URL(request.url).pathname, body })

  const byTab = (tab: string) => {
    if (tab === "ranked") return state.postings.filter((p) => p.status === "ranked").sort((a, b) => (a.rank ?? 0) - (b.rank ?? 0))
    if (tab === "skipped") return state.postings.filter((p) => p.status === "skipped" || p.status === "excluded")
    return state.postings
  }

  const handlers = [
    http.get(JOB_POSTINGS_PATH, ({ request }) => {
      const search = new URL(request.url).searchParams
      listRequests.push(search)
      const keys = [...search.keys()]
      if (new Set(keys).size !== keys.length) return apiErrorResponse("bad_request")
      const parsed = jobPostingsQuerySchema.safeParse(Object.fromEntries(search))
      if (!parsed.success) return apiErrorResponse("bad_request")
      const { tab, limit, families, keyword, cursor } = parsed.data
      // The view a cursor belongs to: tab and normalised filter, as the API binds it (v1.12.0).
      const view = JSON.stringify([tab, families, keyword === null ? "" : fold(keyword)])
      let offset = 0
      if (cursor !== null) {
        const decoded = readCursor(cursor)
        if (!decoded || decoded.view !== view) return apiErrorResponse("bad_request")
        offset = decoded.offset
      }
      const matching = byTab(tab).filter(
        (p) =>
          (families.length === 0 || (p.roleFamily !== null && families.includes(p.roleFamily))) &&
          (keyword === null || (p.title !== null && fold(p.title).includes(fold(keyword))))
      )
      const page = matching.slice(offset, offset + limit)
      const next = offset + limit < matching.length ? writeCursor({ view, offset: offset + limit }) : null
      return respond(jobPostingsResponseSchema, {
        postings: page.map(summaryOf),
        waitingToBeCheckedCount: state.waitingToBeCheckedCount,
        nextCursor: next,
        totalCount: matching.length,
        criteriaEmptyState: state.criteriaEmptyState,
      })
    }),
    http.get(`${JOB_POSTINGS_PATH}/:id`, ({ params }) => {
      const found = state.postings.find((p) => p.id === params.id)
      return found ? respond(jobPostingDetailSchema, found) : apiErrorResponse("not_found")
    }),
    http.post(JOB_POSTING_LINKS_PATH, async ({ request }) => {
      if (csrfRefused(request)) return apiErrorResponse("csrf_invalid")
      const body = await readJson(request)
      record(request, body)
      const parsed = pasteJobLinkRequestSchema.safeParse(body)
      if (!parsed.success) return apiErrorResponse("bad_request")
      const url = parsed.data.url.trim()
      if (url === "") return apiErrorResponse("job_link_empty")
      if (!/^https?:\/\/[^\s/@]+\.[^\s/@]+/i.test(url)) return apiErrorResponse("job_link_invalid")
      const existing = state.postings.find((p) => p.applicationUrl === url)
      if (existing) return respond(pasteJobLinkResponseSchema, { created: false, posting: summaryOf(existing) })
      const created = state.nextPasted(url)
      state.postings.unshift(created)
      return respond(pasteJobLinkResponseSchema, { created: true, posting: summaryOf(created) }, 201)
    }),
    http.get(JOB_SOURCES_PATH, () => respond(jobSourcesResponseSchema, state.sources)),
    http.post(EMPLOYER_LIST_APPROVE_PATH, ({ request }) => {
      if (csrfRefused(request)) return apiErrorResponse("csrf_invalid")
      record(request, null)
      const list = state.sources.employerList
      state.sources = {
        ...state.sources,
        employerList: { ...list, status: "approved", approvedAt: list.approvedAt ?? NOW },
        scheduledDiscoveryOn: true,
      }
      return respond(jobSourcesResponseSchema, state.sources)
    }),
    http.put(`${JOB_SOURCES_PATH}/remote-boards/:key/verification`, async ({ request, params }) => {
      if (csrfRefused(request)) return apiErrorResponse("csrf_invalid")
      const body = await readJson(request)
      record(request, body)
      const target = state.sources.remoteBoards.find((b) => b.key === params.key)
      if (!target) return apiErrorResponse("not_found")
      const parsed = verifyJobSourceRequestSchema.safeParse(body)
      if (!parsed.success) return apiErrorResponse("bad_request")
      if (!target.available) return apiErrorResponse("job_source_unavailable")
      updateBoard(target.key, { verifiedOn: parsed.data.verifiedOn, verificationBasis: parsed.data.basis.trim() })
      return respond(jobSourcesResponseSchema, state.sources)
    }),
    http.put(`${JOB_SOURCES_PATH}/remote-boards/:key/enabled`, async ({ request, params }) => {
      if (csrfRefused(request)) return apiErrorResponse("csrf_invalid")
      const body = await readJson(request)
      record(request, body)
      const target = state.sources.remoteBoards.find((b) => b.key === params.key)
      if (!target) return apiErrorResponse("not_found")
      const parsed = setJobSourceEnabledRequestSchema.safeParse(body)
      if (!parsed.success) return apiErrorResponse("bad_request")
      if (parsed.data.enabled) {
        if (!target.available) return apiErrorResponse("job_source_unavailable")
        if (!target.verifiedOn) return apiErrorResponse("job_source_not_verified")
      }
      updateBoard(target.key, { enabled: parsed.data.enabled })
      return respond(jobSourcesResponseSchema, state.sources)
    }),
  ]

  function updateBoard(key: string, patch: Partial<JobSourcesResponse["remoteBoards"][number]>) {
    state.sources = {
      ...state.sources,
      remoteBoards: state.sources.remoteBoards.map((b) => (b.key === key ? { ...b, ...patch } : b)),
    }
  }

  return { state, requests, listRequests, handlers }
}

export type DiscoveryApi = ReturnType<typeof createDiscoveryApi>

/** Case-, accent- and whitespace-insensitive, like the API's title fold. */
function fold(text: string): string {
  return text.normalize("NFKD").replace(/\p{M}/gu, "").replace(/\s+/g, " ").toLowerCase()
}

/** The fake's cursor: opaque to the client, an offset bound to one view. */
function writeCursor(value: { view: string; offset: number }): string {
  return btoa(JSON.stringify(value))
}

function readCursor(cursor: string): { view: string; offset: number } | null {
  try {
    const value: unknown = JSON.parse(atob(cursor))
    if (typeof value !== "object" || value === null) return null
    const { view, offset } = value as Record<string, unknown>
    return typeof view === "string" && typeof offset === "number" ? { view, offset } : null
  } catch {
    return null
  }
}

/** Read-only defaults: no postings, the draft list. Keeps unrelated tests off unhandled requests. */
export const freshDiscoveryHandlers = createDiscoveryApi().handlers.filter((_, i) => i === 0 || i === 3)
