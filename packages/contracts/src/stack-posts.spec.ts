import { describe, expect, it } from "vitest"

import { apiErrorResponseSchema } from "./errors.js"
import {
  ALERT_FEED_FAILURE_PHRASES,
  alertFeedFailurePhrase,
  alertFeedVerificationRequestSchema,
  isAlertFeedUrl,
  isCalendarDate,
  maskAlertFeedUrl,
  registerAlertFeedRequestSchema,
} from "./stack-posts.js"
import { buildStackSearchGroups } from "./stack-search-links.js"

const FEED_A = "https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321"

describe("Alert feed URL pattern (AC 4.2, alert-feeds.feature)", () => {
  it.each([
    "http://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321",
    "https://google.com/alerts/feeds/01234567890123456789/9876543210987654321",
    "https://www.google.co.uk/alerts/feeds/01234567890123456789/9876543210987654321",
    "https://www.google.com.evil.example/alerts/feeds/01234567890123456789/98765432109876",
    "https://WWW.GOOGLE.COM/alerts/feeds/01234567890123456789/9876543210987654321",
    `${FEED_A}/`,
    `${FEED_A}?hl=en`,
    `${FEED_A}#top`,
    "https://user:pw@www.google.com/alerts/feeds/01234567890123456789/9876543210987654321",
    "https://www.google.com:443/alerts/feeds/01234567890123456789/9876543210987654321",
    "https://www.google.com/alerts/feeds/01234567890123456789",
    "https://www.google.com/alerts/feeds/01234567890123456789/98765/4321",
    "https://www.google.com/alerts/feeds//9876543210987654321",
    "https://www.google.com/alerts/feeds/0123456789abcdef/9876543210987654321",
    "https://www.google.com/alerts/feeds/０１２３/9876543210987654321",
    "https://www.google.com/alerts/feed/01234567890123456789/9876543210987654321",
    "https://www.google.com/Alerts/feeds/01234567890123456789/9876543210987654321",
    "https://www.google.com/search?q=react",
    "https://www.google.com/url?url=https://www.linkedin.com/posts/x",
    "https://www.linkedin.com/feed/",
    "https://www.google.com/alerts/feeds/01234567890123456789/98765%2F43210",
    "www.google.com/alerts/feeds/01234567890123456789/9876543210987654321",
    "",
  ])("refuses %j", (url) => {
    expect(isAlertFeedUrl(url)).toBe(false)
    expect(registerAlertFeedRequestSchema.safeParse({ url }).success).toBe(false)
  })

  it("refuses a blank URL after trimming", () => {
    expect(registerAlertFeedRequestSchema.safeParse({ url: "   " }).success).toBe(false)
  })

  it.each([FEED_A, "https://www.google.com/alerts/feeds/1/2", "https://www.google.com/alerts/feeds/0/0", "https://www.google.com/alerts/feeds/12345678901234567890123456789/98765432109876543210987654321"])(
    "accepts %j",
    (url) => {
      expect(isAlertFeedUrl(url)).toBe(true)
    }
  )

  it("trims the URL and the label; a blank label is no label", () => {
    expect(registerAlertFeedRequestSchema.parse({ url: `   ${FEED_A}  `, label: "   React posts   " })).toEqual({ url: FEED_A, label: "React posts" })
    expect(registerAlertFeedRequestSchema.parse({ url: FEED_A, label: "    " })).toEqual({ url: FEED_A, label: null })
    expect(registerAlertFeedRequestSchema.parse({ url: FEED_A })).toEqual({ url: FEED_A, label: null })
    expect(registerAlertFeedRequestSchema.parse({ url: FEED_A, label: null })).toEqual({ url: FEED_A, label: null })
  })

  it.each([
    [1, 0, true],
    [60, 0, true],
    [60, 4, true],
    [61, 0, false],
  ])("label of %d characters with %d spaces each side: accepted %s", (length, padding, accepted) => {
    const label = `${" ".repeat(padding)}${"a".repeat(length)}${" ".repeat(padding)}`
    expect(registerAlertFeedRequestSchema.safeParse({ url: FEED_A, label }).success).toBe(accepted)
  })
})

describe("maskAlertFeedUrl (D-E5-2)", () => {
  it.each([
    [FEED_A, "…654321"],
    ["https://www.google.com/alerts/feeds/1/42", "…142"],
    ["https://www.google.com/alerts/feeds/123456/7", "…234567"],
    ["https://www.google.com/alerts/feeds/98765/4321", "…654321"],
    ["https://www.google.com/alerts/feeds/1/2", "…12"],
  ])("%s -> %s", (url, masked) => {
    expect(maskAlertFeedUrl(url)).toBe(masked)
  })
})

describe("verification request (AC 3.1, 3.2)", () => {
  it.each(["2026-02-30", "2026-13-01", "2025-02-29", "2026-00-10", "20-10-2026", "yesterday", "not-a-date", ""])("refuses the date %j", (verifiedOn) => {
    expect(isCalendarDate(verifiedOn)).toBe(false)
    expect(alertFeedVerificationRequestSchema.safeParse({ verifiedOn, verificationBasis: "x" }).success).toBe(false)
  })

  it.each(["2024-02-29", "2020-01-01", "2026-10-21"])("accepts the date %j", (verifiedOn) => {
    expect(isCalendarDate(verifiedOn)).toBe(true)
  })

  it("stores the basis trimmed and measures it after trimming", () => {
    expect(alertFeedVerificationRequestSchema.parse({ verifiedOn: "2026-10-20", verificationBasis: `     ${"b".repeat(500)}     ` }).verificationBasis).toHaveLength(500)
    expect(alertFeedVerificationRequestSchema.safeParse({ verifiedOn: "2026-10-20", verificationBasis: "b".repeat(501) }).success).toBe(false)
  })

  it.each(["", "   ", "\t\n "])("refuses the blank basis %j", (verificationBasis) => {
    expect(alertFeedVerificationRequestSchema.safeParse({ verifiedOn: "2026-10-20", verificationBasis }).success).toBe(false)
  })

  it("refuses a body that would clear the verification", () => {
    expect(alertFeedVerificationRequestSchema.safeParse({}).success).toBe(false)
    expect(alertFeedVerificationRequestSchema.safeParse({ verifiedOn: null, verificationBasis: null }).success).toBe(false)
  })
})

describe("reason phrases (copy deck C-SP-FAIL-*)", () => {
  it("has the six fixed phrases and falls back to Unexpected response", () => {
    expect(ALERT_FEED_FAILURE_PHRASES).toEqual({
      not_reachable: "Not reachable",
      unexpected_response: "Unexpected response",
      redirected: "Redirected (not followed)",
      not_a_feed: "Not a feed",
      too_large: "Too large",
      timed_out: "Timed out",
    })
    expect(alertFeedFailurePhrase("something_new")).toBe("Unexpected response")
  })
})

describe("error envelope (v1.13.0)", () => {
  it("accepts the Stack posts field errors and the new code", () => {
    expect(
      apiErrorResponseSchema.safeParse({ error: { code: "bad_request", message: "The request is not valid.", fieldErrors: [{ field: "url", position: null, problem: "redirected" }] } }).success
    ).toBe(true)
    expect(apiErrorResponseSchema.safeParse({ error: { code: "alert_feeds_not_verified", message: "x" } }).success).toBe(true)
  })
})

describe("buildStackSearchGroups (AC 2.1-2.6, search-links.feature)", () => {
  const decoded = (url: string, key: string) => new URL(url).searchParams.get(key)
  const raw = (url: string, key: string) => new URL(url).search.slice(1).split("&").find((pair) => pair.startsWith(`${key}=`))!.slice(key.length + 1)

  it("orders Frameworks then Technologies, quoted and joined with OR", () => {
    const [group] = buildStackSearchGroups(["Next.js", "NestJS"], ["TypeScript"])
    expect(group!.expression).toBe('("Next.js" OR "NestJS" OR "TypeScript")')
    expect(group!.label).toBe("Next.js, NestJS, TypeScript")
    expect(buildStackSearchGroups(["nestjs", "React"], ["postgreSQL", "AWS"])[0]!.expression).toBe('("nestjs" OR "React" OR "postgreSQL" OR "AWS")')
  })

  it("builds the LinkedIn link with NOT hiring and quoted, encoded sortBy and datePosted", () => {
    const [group] = buildStackSearchGroups(["Next.js", "NestJS"], [])
    expect(group!.linkedin.startsWith("https://www.linkedin.com/search/results/content/?keywords=")).toBe(true)
    expect(decoded(group!.linkedin, "keywords")).toBe('("Next.js" OR "NestJS") NOT hiring')
    expect(decoded(group!.linkedin, "sortBy")).toBe('"date_posted"')
    expect(decoded(group!.linkedin, "datePosted")).toBe('"past-week"')
    expect(raw(group!.linkedin, "sortBy")).toBe("%22date_posted%22")
    expect(raw(group!.linkedin, "datePosted")).toBe("%22past-week%22")
  })

  it("builds the two Google links and the two Alerts query strings", () => {
    const [group] = buildStackSearchGroups(["Next.js", "NestJS"], [])
    expect(group!.googlePosts.startsWith("https://www.google.com/search?")).toBe(true)
    expect(decoded(group!.googlePosts, "q")).toBe('site:linkedin.com/posts ("Next.js" OR "NestJS") -hiring -job')
    expect(decoded(group!.googleArticles, "q")).toBe('site:linkedin.com/pulse ("Next.js" OR "NestJS") -hiring -job')
    expect(decoded(group!.googlePosts, "tbs")).toBe("qdr:w")
    expect(group!.alertsPostsQuery).toBe('site:linkedin.com/posts ("Next.js" OR "NestJS") -hiring -job')
    expect(group!.alertsArticlesQuery).toBe('site:linkedin.com/pulse ("Next.js" OR "NestJS") -hiring -job')
    for (const text of [group!.alertsPostsQuery, group!.alertsArticlesQuery]) {
      expect(text).not.toMatch(/https:\/\/|tbs|qdr:w/)
    }
  })

  it.each([
    ["C#", "#", "%23"],
    ["C++", "+", "%2B"],
    ["CI/CD", "/", "%2F"],
    [".NET", '"', "%22"],
  ])("encodes %s in every link", (term, rawChar, encoded) => {
    const [group] = buildStackSearchGroups([term], [])
    const keywords = raw(group!.linkedin, "keywords")
    expect(keywords).toContain(encoded)
    expect(keywords).not.toContain(rawChar)
    expect(decoded(group!.linkedin, "keywords")).toBe(`("${term}") NOT hiring`)
    expect(decoded(group!.googlePosts, "q")).toBe(`site:linkedin.com/posts ("${term}") -hiring -job`)
    expect(decoded(group!.googleArticles, "q")).toBe(`site:linkedin.com/pulse ("${term}") -hiring -job`)
  })

  it.each([
    [1, 0, 1, 1],
    [0, 1, 1, 1],
    [8, 0, 1, 8],
    [9, 0, 2, 1],
    [5, 4, 2, 1],
    [16, 0, 2, 8],
    [17, 0, 3, 1],
    [20, 19, 5, 7],
    [20, 20, 5, 8],
  ])("%d frameworks + %d technologies -> %d groups, last of %d", (f, t, groups, last) => {
    const built = buildStackSearchGroups(
      Array.from({ length: f }, (_, i) => `F${i + 1}`),
      Array.from({ length: t }, (_, i) => `T${i + 1}`)
    )
    expect(built).toHaveLength(groups)
    expect(built.at(-1)!.terms).toHaveLength(last)
    expect(built.flatMap((g) => g.terms)).toHaveLength(f + t)
  })

  it("spans the Frameworks/Technologies boundary and keeps multi-word terms whole", () => {
    const built = buildStackSearchGroups(["React", "Next.js", "Vue", "Nuxt", "Svelte", "Angular"], ["TypeScript", "GraphQL", "PostgreSQL"])
    expect(built.map((g) => g.label)).toEqual(["React, Next.js, Vue, Nuxt, Svelte, Angular, TypeScript, GraphQL", "PostgreSQL"])
    expect(buildStackSearchGroups([], ["Google Cloud", "React Native"])[0]!.expression).toBe('("Google Cloud" OR "React Native")')
    expect(buildStackSearchGroups(["React"], [])[0]!.expression).toBe('("React")')
  })

  it("returns no group for empty criteria and the same links on every call", () => {
    expect(buildStackSearchGroups([], [])).toEqual([])
    expect(buildStackSearchGroups(["React"], ["TypeScript"])).toEqual(buildStackSearchGroups(["React"], ["TypeScript"]))
  })
})
