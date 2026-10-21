/**
 * EPIC-0005 AC 2.1-2.6: search links and Google Alerts query strings built from
 * the saved Job criteria. Pure: no request, no write. The web page and the
 * daily summary email both call this one function, so their links are equal.
 */
export const STACK_SEARCH_GROUP_SIZE = 8

export const LINKEDIN_CONTENT_SEARCH_BASE = "https://www.linkedin.com/search/results/content/"
export const GOOGLE_SEARCH_BASE = "https://www.google.com/search"
export const GOOGLE_ALERTS_URL = "https://www.google.com/alerts"

export type StackSearchGroup = Readonly<{
  /** Terms joined with ", " (AC 2.2). */
  label: string
  terms: readonly string[]
  /** `("A" OR "B")` (AC 2.3). */
  expression: string
  /** AC 2.4: keywords = expression + " NOT hiring", sortBy "date_posted", datePosted "past-week", each percent-encoded. */
  linkedin: string
  /** AC 2.5: q = alertsPostsQuery, tbs = qdr:w. */
  googlePosts: string
  /** AC 2.5: q = alertsArticlesQuery, tbs = qdr:w. */
  googleArticles: string
  /** AC 2.6, unencoded: `site:linkedin.com/posts ("A" OR "B") -hiring -job`. */
  alertsPostsQuery: string
  /** AC 2.6, unencoded: `site:linkedin.com/pulse ("A" OR "B") -hiring -job`. */
  alertsArticlesQuery: string
}>

function query(params: ReadonlyArray<readonly [string, string]>): string {
  return params.map(([key, value]) => `${key}=${encodeURIComponent(value)}`).join("&")
}

function group(terms: readonly string[]): StackSearchGroup {
  // EPIC-0004 AC 3.1 forbids `"` in an entry, so no quote escaping is needed (AC 2.3).
  const expression = `(${terms.map((term) => `"${term}"`).join(" OR ")})`
  const alertsPostsQuery = `site:linkedin.com/posts ${expression} -hiring -job`
  const alertsArticlesQuery = `site:linkedin.com/pulse ${expression} -hiring -job`
  return {
    label: terms.join(", "),
    terms,
    expression,
    linkedin: `${LINKEDIN_CONTENT_SEARCH_BASE}?${query([
      ["keywords", `${expression} NOT hiring`],
      ["sortBy", '"date_posted"'],
      ["datePosted", '"past-week"'],
    ])}`,
    googlePosts: `${GOOGLE_SEARCH_BASE}?${query([["q", alertsPostsQuery], ["tbs", "qdr:w"]])}`,
    googleArticles: `${GOOGLE_SEARCH_BASE}?${query([["q", alertsArticlesQuery], ["tbs", "qdr:w"]])}`,
    alertsPostsQuery,
    alertsArticlesQuery,
  }
}

/**
 * Frameworks then Technologies, in saved order and entered form, in groups of 8
 * (AC 2.1, 2.2). Empty input gives `[]`, which is the AC 2.9 empty state.
 */
export function buildStackSearchGroups(frameworks: readonly string[], technologies: readonly string[]): StackSearchGroup[] {
  const terms = [...frameworks, ...technologies]
  const groups: StackSearchGroup[] = []
  for (let start = 0; start < terms.length; start += STACK_SEARCH_GROUP_SIZE) {
    groups.push(group(terms.slice(start, start + STACK_SEARCH_GROUP_SIZE)))
  }
  return groups
}
