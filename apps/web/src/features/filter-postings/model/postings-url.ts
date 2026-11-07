import { keywordFoldsToEmpty, postingKeywordSchema } from "@eve/contracts"

import { ROLE_FAMILIES, type PostingFilter, type PostingsTab, type RoleFamily } from "@/entities/job-posting"

export const POSTINGS_TABS: readonly PostingsTab[] = ["ranked", "skipped", "excluded_family", "all"]

export interface PostingsView {
  /** Ranked when the URL has none or an unknown one. */
  readonly tab: PostingsTab
  /** Whether the URL named a valid tab; `/postings` stays without one. */
  readonly hasTab: boolean
  readonly filter: PostingFilter
}

/**
 * Reads the tab and the Posting filter from `/postings` search params (8W.3,
 * 8W.6). Invalid values are dropped without an error: unknown, wrong-case or
 * empty family items, a keyword the API would refuse (`postingKeywordSchema`,
 * v1.12.1: over 100 characters after trimming, or a non-whitespace control character),
 * and a keyword that folds to empty (`keywordFoldsToEmpty`, v1.13.1: only zero-width,
 * format or combining characters), which the API treats as no keyword.
 */
export function readPostingsView(params: URLSearchParams): PostingsView {
  const rawTab = params.get("tab")
  const tab = POSTINGS_TABS.find((value) => value === rawTab)
  return { tab: tab ?? "ranked", hasTab: tab !== undefined, filter: readFilter(params) }
}

function readFilter(params: URLSearchParams): PostingFilter {
  const items = new Set((params.get("families") ?? "").split(","))
  const families = ROLE_FAMILIES.filter((family) => items.has(family))
  const parsed = postingKeywordSchema.safeParse(params.get("keyword") ?? "")
  const keyword = parsed.success ? toKeyword(parsed.data) : null
  return { families, keyword }
}

/** The keyword in force for typed or read text: trimmed, or null when it folds to empty (8d.15). */
export function toKeyword(text: string): string | null {
  const trimmed = text.trim()
  return keywordFoldsToEmpty(trimmed) ? null : trimmed
}

/**
 * The search string (no "?") in the order tab, families, keyword, families in
 * Role Preference order and joined by a literal comma, as the API spells them
 * (`tab=ranked&families=backend,mobile&keyword=react`).
 */
export function postingsSearch(view: { tab: PostingsTab | null; filter: PostingFilter }): string {
  const parts: string[] = []
  if (view.tab !== null) parts.push(`tab=${view.tab}`)
  const families = ROLE_FAMILIES.filter((family: RoleFamily) => view.filter.families.includes(family))
  if (families.length > 0) parts.push(`families=${families.join(",")}`)
  const keyword = toKeyword(view.filter.keyword ?? "")
  if (keyword !== null) parts.push(`keyword=${encodeURIComponent(keyword)}`)
  return parts.join("&")
}

export const NO_FILTER: PostingFilter = { families: [], keyword: null }
