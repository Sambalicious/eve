import {
  ALERT_FEED_LABEL_MAX,
  ALERT_FEED_LIMIT,
  ALERT_FEED_VERIFICATION_PATH,
  ALERT_FEEDS_PATH,
  alertFeedsResponseSchema,
  apiErrorResponseSchema,
  codePointLength,
  CSRF_HEADER,
  hasDisallowedControlCharacters,
  isAlertFeedUrl,
  isCalendarDate,
  maskAlertFeedUrl,
  registerAlertFeedResponseSchema,
  STACK_POSTS_PAGE_PATTERN,
  STACK_POSTS_PAGE_SIZE,
  STACK_POSTS_PATH,
  stackPostsResponseSchema,
  VERIFICATION_BASIS_MAX,
  type AlertFeedFailureReason,
  type AlertFeedsResponse,
  type ApiErrorResponse,
  type StackPost,
  type StackPostsFieldError,
} from "@eve/contracts"
import { http, HttpResponse, type JsonBodyType } from "msw"

import { apiErrorResponse, TEST_CSRF_TOKEN } from "./contract-handlers"

/** FEED_A from `alert-feeds.feature`; mask "…654321". */
export const FEED_A = "https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321"
/** FEED_B; mask "…222333". */
export const FEED_B = "https://www.google.com/alerts/feeds/01234567890123456789/1111111111111222333"

const NOW = "2026-10-21T13:00:00.000Z"
/** Today in WAT (UTC+1) at request time, for the future-date rule. */
const todayWat = () => new Date(Date.now() + 60 * 60 * 1000).toISOString().slice(0, 10)

export interface StoredFeed {
  id: string
  url: string
  label: string | null
  createdAt: string
  lastReadAt: string | null
  failure: { reason: AlertFeedFailureReason; at: string } | null
}

export interface StoredPost extends Omit<StackPost, "source"> {
  /** Null: from a removed feed. */
  feedId: string | null
}

export interface StackPostsApiState {
  verification: AlertFeedsResponse["verification"]
  feeds: StoredFeed[]
  posts: StoredPost[]
  /** What the one registration fetch finds: a reason refuses it, a number stores that many posts. */
  registrationFetch: AlertFeedFailureReason | { storedPosts: number }
  /**
   * v1.15.2 (SEC-E5F-04): how many of the next registrations that pass every check find the
   * storing transaction's lock wait timed out: 503 `service_unavailable`, `Retry-After: 5`, nothing stored.
   */
  registrationBusy: number
}

let counter = 0
const uuid = (prefix: string) => `${prefix}-0000-4000-8000-${String(++counter).padStart(12, "0")}`

/** A stored feed row. */
export function storedFeed(overrides: Partial<StoredFeed> = {}): StoredFeed {
  return { id: uuid("a0000000"), url: FEED_A, label: "React posts", createdAt: NOW, lastReadAt: NOW, failure: null, ...overrides }
}

/** A stored Stack post (posts-list.feature "A row shows…"). */
export function storedPost(overrides: Partial<StoredPost> = {}): StoredPost {
  return {
    id: uuid("b0000000"),
    canonicalUrl: "https://www.linkedin.com/posts/ada-obi_react-activity-1-abcd",
    kind: "post",
    title: "Hooks in practice",
    snippet: "What we learned moving a large app to React hooks and TypeScript.",
    date: "2026-10-20T23:30:00.000Z",
    dateKind: "posted",
    matchedTechnologies: ["React", "TypeScript"],
    feedId: null,
    firstSeenAt: "2026-10-21T07:00:00.000Z",
    ...overrides,
  }
}

/** The recorded verification from the Gherkin backgrounds. */
export const verifiedOn20Oct = {
  verifiedOn: "2026-10-20",
  verificationBasis: "Reviewed Google Alerts terms.",
  updatedAt: "2026-10-20T09:00:00.000Z",
}

function badRequest(fieldErrors?: StackPostsFieldError[]) {
  const body: ApiErrorResponse = {
    error: { code: "bad_request", message: "The request is not valid.", ...(fieldErrors?.length && { fieldErrors }) },
  }
  return HttpResponse.json(body, { status: 400 })
}

/** v1.15.2: a lock wait in the storing transaction timed out. `Retry-After` is a header only, never in the body. */
function busy() {
  const body = apiErrorResponseSchema.parse({ error: { code: "service_unavailable", message: SERVICE_UNAVAILABLE_MESSAGE } })
  return HttpResponse.json(body, { status: 503, headers: { "retry-after": "5", "cache-control": "no-store" } })
}

const SERVICE_UNAVAILABLE_MESSAGE = "The service is unavailable. Try again shortly."

const fe = (field: StackPostsFieldError["field"], problem: StackPostsFieldError["problem"]): StackPostsFieldError => ({
  field,
  position: null,
  problem,
})

const isObject = (value: unknown): value is Record<string, unknown> => typeof value === "object" && value !== null && !Array.isArray(value)

/**
 * An in-memory Stack posts API (contract v1.15.2): every JSON body is parsed
 * with the contract schema before it is sent, writes check the CSRF header,
 * and the registration check order is the contract's. Text rules come from the
 * shared `hasDisallowedControlCharacters` (v1.15.2: C1, bidi, U+200B, U+2060
 * and U+FEFF refused; ZWNJ, ZWJ and U+00A0 allowed). `registrationBusy` makes
 * the next registrations answer the v1.15.2 lock-timeout 503. Ordering of posts is
 * the contract's (date, first seen, id; all descending).
 */
export function createStackPostsApi(initial: Partial<StackPostsApiState> = {}) {
  const state: StackPostsApiState = {
    verification: null,
    feeds: [],
    posts: [],
    registrationFetch: { storedPosts: 0 },
    registrationBusy: 0,
    ...initial,
  }
  const requests: { method: string; path: string; body: unknown }[] = []
  const respond = <T,>(schema: { parse: (input: unknown) => T }, body: T, status = 200) =>
    HttpResponse.json(schema.parse(body) as JsonBodyType, { status, headers: { "cache-control": "no-store" } })
  const csrfRefused = (request: Request) => request.headers.get(CSRF_HEADER) !== TEST_CSRF_TOKEN
  const record = async (request: Request) => {
    const body: unknown = request.method === "DELETE" ? null : await request.json().catch(() => undefined)
    const url = new URL(request.url)
    requests.push({ method: request.method, path: `${url.pathname}${url.search}`, body })
    return body
  }
  const toFeed = (feed: StoredFeed) => ({
    id: feed.id,
    label: feed.label,
    maskedUrl: maskAlertFeedUrl(feed.url),
    createdAt: feed.createdAt,
    lastReadAt: feed.lastReadAt,
    failure: feed.failure,
  })
  const feedsBody = (): AlertFeedsResponse => ({ verification: state.verification, feeds: state.feeds.map(toFeed), limit: ALERT_FEED_LIMIT })

  const handlers = [
    http.get(ALERT_FEEDS_PATH, async ({ request }) => {
      await record(request)
      return respond(alertFeedsResponseSchema, feedsBody())
    }),

    http.put(ALERT_FEED_VERIFICATION_PATH, async ({ request }) => {
      if (csrfRefused(request)) return apiErrorResponse("csrf_invalid")
      const body = await record(request)
      if (!isObject(body) || Object.keys(body).some((k) => k !== "verifiedOn" && k !== "verificationBasis")) return badRequest()
      const errors: StackPostsFieldError[] = []
      const { verifiedOn, verificationBasis } = body
      if (verifiedOn === undefined || verifiedOn === null || verifiedOn === "") errors.push(fe("verifiedOn", "missing"))
      else if (typeof verifiedOn !== "string" || !isCalendarDate(verifiedOn)) errors.push(fe("verifiedOn", "invalid"))
      else if (verifiedOn > todayWat()) errors.push(fe("verifiedOn", "future_date"))
      if (typeof verificationBasis !== "string" && verificationBasis !== undefined && verificationBasis !== null)
        errors.push(fe("verificationBasis", "invalid"))
      else if (typeof verificationBasis !== "string" || verificationBasis.trim() === "") errors.push(fe("verificationBasis", "missing"))
      else if (hasDisallowedControlCharacters(verificationBasis.trim(), { allowLineBreaks: true }))
        errors.push(fe("verificationBasis", "invalid_characters"))
      else if (codePointLength(verificationBasis.trim()) > VERIFICATION_BASIS_MAX) errors.push(fe("verificationBasis", "too_long"))
      if (errors.length > 0) return badRequest(errors)
      state.verification = { verifiedOn: verifiedOn as string, verificationBasis: (verificationBasis as string).trim(), updatedAt: NOW }
      return respond(alertFeedsResponseSchema, feedsBody())
    }),

    http.post(ALERT_FEEDS_PATH, async ({ request }) => {
      if (csrfRefused(request)) return apiErrorResponse("csrf_invalid")
      const body = await record(request)
      if (!isObject(body) || Object.keys(body).some((k) => k !== "url" && k !== "label")) return badRequest()
      const errors: StackPostsFieldError[] = []
      const url = typeof body.url === "string" ? body.url.trim() : null
      if (url === null || !isAlertFeedUrl(url)) errors.push(fe("url", "invalid_format"))
      const rawLabel = body.label
      if (rawLabel !== undefined && rawLabel !== null && typeof rawLabel !== "string") errors.push(fe("label", "invalid"))
      else if (typeof rawLabel === "string" && hasDisallowedControlCharacters(rawLabel.trim(), { allowLineBreaks: false }))
        errors.push(fe("label", "invalid_characters"))
      else if (typeof rawLabel === "string" && codePointLength(rawLabel.trim()) > ALERT_FEED_LABEL_MAX) errors.push(fe("label", "too_long"))
      if (errors.length > 0) return badRequest(errors)
      if (!state.verification) return apiErrorResponse("alert_feeds_not_verified")
      if (state.feeds.length >= ALERT_FEED_LIMIT) return badRequest([fe("url", "limit_reached")])
      if (state.feeds.some((f) => f.url === url)) return badRequest([fe("url", "duplicate")])
      if (typeof state.registrationFetch === "string") return badRequest([fe("url", state.registrationFetch)])
      if (state.registrationBusy > 0) {
        state.registrationBusy -= 1
        return busy()
      }
      const label = typeof rawLabel === "string" && rawLabel.trim() !== "" ? rawLabel.trim() : null
      const feed = storedFeed({ url: url as string, label, createdAt: NOW, lastReadAt: NOW })
      state.feeds.push(feed)
      const stored = Array.from({ length: state.registrationFetch.storedPosts }, (_, i) =>
        storedPost({ feedId: feed.id, title: `Registration post ${i + 1}`, canonicalUrl: `https://www.linkedin.com/posts/reg-${feed.id}-${i}` })
      )
      state.posts.push(...stored)
      return respond(registerAlertFeedResponseSchema, { feed: { ...toFeed(feed), url: feed.url }, storedPosts: stored.length }, 201)
    }),

    http.delete(`${ALERT_FEEDS_PATH}/:id`, async ({ request, params }) => {
      if (csrfRefused(request)) return apiErrorResponse("csrf_invalid")
      await record(request)
      state.feeds = state.feeds.filter((f) => f.id !== params.id)
      state.posts = state.posts.map((p) => (p.feedId === params.id ? { ...p, feedId: null } : p))
      return new HttpResponse(null, { status: 204, headers: { "cache-control": "no-store" } })
    }),

    http.get(STACK_POSTS_PATH, async ({ request }) => {
      await record(request)
      const raw = new URL(request.url).searchParams.get("page")
      if (raw !== null && !STACK_POSTS_PAGE_PATTERN.test(raw)) return badRequest([fe("page", "invalid")])
      const page = raw === null ? 1 : Number(raw)
      const sorted = [...state.posts].sort(
        (a, b) => b.date.localeCompare(a.date) || b.firstSeenAt.localeCompare(a.firstSeenAt) || b.id.localeCompare(a.id)
      )
      const items = sorted.slice((page - 1) * STACK_POSTS_PAGE_SIZE, page * STACK_POSTS_PAGE_SIZE).map(({ feedId, ...post }) => {
        const feed = state.feeds.find((f) => f.id === feedId)
        return { ...post, source: feed ? { label: feed.label, maskedUrl: maskAlertFeedUrl(feed.url) } : null }
      })
      return respond(stackPostsResponseSchema, {
        items,
        page,
        pageSize: STACK_POSTS_PAGE_SIZE,
        totalCount: sorted.length,
        totalPages: Math.ceil(sorted.length / STACK_POSTS_PAGE_SIZE),
      })
    }),
  ]

  const requestsTo = (method: string, path: string) => requests.filter((r) => r.method === method && r.path.startsWith(path))
  return { state, handlers, requests, requestsTo }
}

export type StackPostsApi = ReturnType<typeof createStackPostsApi>
