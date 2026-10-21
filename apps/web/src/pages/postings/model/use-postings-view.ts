import { useEffect, useRef, useState, type RefObject } from "react"
import { useInfiniteQuery, useQuery, useQueryClient } from "@tanstack/react-query"

import { focusPostingTitle } from "@/components/posting-list"
import {
  anyJobPostingQueryOptions,
  countLine as formatCountLine,
  formatCopy,
  isPostingFilterActive,
  jobPostingsInfiniteQueryOptions,
  loadedAnnouncement,
  loadedPostings,
  postingsCopy,
  type JobPostingPage,
} from "@/entities/job-posting"
import { NO_FILTER, usePostingsUrl } from "@/features/filter-postings"
import { ApiError } from "@/shared/api"
import { useAnnouncer } from "./use-announcer"

/**
 * View model of the Job Postings page (design addendum F4-8a to F4-8f): the
 * URL view, the paged list, Load more with its failure and restart rules,
 * focus after a page loads, and the status-region announcements.
 *
 * Polling (rows in "Checking", every CHECKING_POLL_MS) refetches every loaded
 * page from page 1 with fresh cursors (see jobPostingsInfiniteQueryOptions). It
 * keeps the number of loaded pages, never dims, never moves focus and never
 * announces; only a tab or filter change, or Load more, does those.
 */
export function usePostingsView({
  listRef,
  searchRef,
}: {
  listRef: RefObject<HTMLElement | null>
  searchRef: RefObject<HTMLInputElement | null>
}) {
  const queryClient = useQueryClient()
  const { tab, filter, setTab, setFilter } = usePostingsUrl()
  const options = jobPostingsInfiniteQueryOptions(tab, filter)
  const list = useInfiniteQuery({ ...options, placeholderData: (previous) => previous })
  const { message, announce } = useAnnouncer()
  const [isRestarting, setIsRestarting] = useState(false)
  const pendingFocus = useRef<string | null>(null)

  const pages: readonly JobPostingPage[] = list.data?.pages ?? []
  const rows = loadedPostings(pages)
  const latest = pages.at(-1)
  const isFiltered = isPostingFilterActive(filter)
  const isPlaceholder = list.isPlaceholderData
  // From the shown page, not `list.hasNextPage`: while the previous view's rows
  // show as placeholder data, Load more stays in place (aria-disabled) rather than vanishing.
  const hasMore = latest?.nextCursor != null
  const countLine = latest
    ? formatCountLine({ total: latest.totalCount, loaded: rows.length, hasMore, filtered: isFiltered })
    : null

  const needsAnyCheck = !isFiltered && tab === "ranked" && !!latest && rows.length === 0 && !isPlaceholder
  const any = useQuery({ ...anyJobPostingQueryOptions(), enabled: needsAnyCheck })

  // A settled tab or filter change announces the new count, or the filter empty state's title.
  const viewKey = options.queryKey.join("|")
  const announcedKey = useRef(viewKey)
  useEffect(() => {
    if (viewKey === announcedKey.current || !latest || isPlaceholder) return
    announcedKey.current = viewKey
    if (latest.totalCount > 0 && countLine) announce(formatCopy(postingsCopy.announce.viewSettled, { countLine }))
    else if (isFiltered) announce(postingsCopy.announce.filterEmpty)
  }, [viewKey, latest, isPlaceholder, isFiltered, countLine, announce])

  // Focus waits for the new rows to render.
  useEffect(() => {
    if (pendingFocus.current && listRef.current && focusPostingTitle(listRef.current, pendingFocus.current)) {
      pendingFocus.current = null
    }
  })

  const loadMoreError = list.isFetchNextPageError
  const isStaleCursor = loadMoreError && list.error instanceof ApiError && list.error.status === 400
  const isLoadingMore = list.isFetchingNextPage || isRestarting
  const isLoadMoreBusy = isLoadingMore || isPlaceholder

  async function loadMore() {
    if (isLoadMoreBusy || !hasMore) return
    if (isStaleCursor) return restart()
    const shown = new Set(rows.map((p) => p.id))
    const result = await list.fetchNextPage({ cancelRefetch: false })
    if (result.isFetchNextPageError || !result.data) return announce(postingsCopy.announce.loadFailed)
    const after = loadedPostings(result.data.pages)
    const added = after.filter((p) => !shown.has(p.id))
    const page = result.data.pages.at(-1)
    if (added.length === 0 || !page) return announce(postingsCopy.announce.nothingNew)
    pendingFocus.current = added[0].id
    announce(
      loadedAnnouncement({ added: added.length, loaded: after.length, total: page.totalCount, hasMore: page.nextCursor !== null })
    )
  }

  /** A cursor the server refused (400) won't work again: reload this view from page 1. */
  async function restart() {
    setIsRestarting(true)
    try {
      queryClient.setQueryData(options.queryKey, (data) =>
        data && { pages: data.pages.slice(0, 1), pageParams: data.pageParams.slice(0, 1) }
      )
      const result = await list.refetch()
      const page = result.data?.pages.at(-1)
      const first = result.data?.pages[0]?.postings[0]
      if (result.isError || !result.data || !page || !first) return announce(postingsCopy.announce.loadFailed)
      pendingFocus.current = first.id
      const line = formatCountLine({
        total: page.totalCount,
        loaded: loadedPostings(result.data.pages).length,
        hasMore: page.nextCursor !== null,
        filtered: isFiltered,
      })
      announce(formatCopy(postingsCopy.announce.restarted, { countLine: line }))
    } finally {
      setIsRestarting(false)
    }
  }

  function clearFilters() {
    setFilter(NO_FILTER)
    searchRef.current?.focus()
  }

  return {
    tab,
    filter,
    setTab,
    setFilter,
    clearFilters,
    rows,
    page: latest ?? null,
    isFiltered,
    isPlaceholder,
    isFetching: list.isFetching,
    /** The first page failed; a failed Load more keeps the rows instead. */
    isError: list.isError && !list.data,
    retry: () => void list.refetch(),
    countLine,
    isFirstRun: needsAnyCheck && any.data === false,
    loadMore: {
      isShown: hasMore,
      isBusy: isLoadMoreBusy,
      isLoading: isLoadingMore,
      hasError: loadMoreError,
      onPress: () => void loadMore(),
    },
    status: message,
  }
}
