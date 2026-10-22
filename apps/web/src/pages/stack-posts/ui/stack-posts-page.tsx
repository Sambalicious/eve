import { useEffect, useMemo, useRef } from "react"
import { useQuery } from "@tanstack/react-query"
import { Clock, Rss, ShieldQuestionMark } from "lucide-react"
import { Link, useSearchParams } from "react-router-dom"
import { buildStackSearchGroups } from "@eve/contracts"

import { AppShell } from "@/components/app-shell"
import { AlertFeedsBodySkeleton, PostsBodySkeleton, SearchLinksBodySkeleton } from "@/components/page-skeletons"
import { StackPostList, StackPostPagination } from "@/components/stack-post-list"
import { SearchLinksSection } from "@/components/stack-search-links"
import { automationStateQueryOptions } from "@/entities/automation-state"
import { jobCriteriaQueryOptions } from "@/entities/candidate-settings"
import {
  alertFeedsQueryOptions,
  readPageParam,
  stackPostsCopy as c,
  stackPostsQueryOptions,
  type AlertFeeds,
  type StackPostsPage,
} from "@/entities/stack-post"
import { ALERT_FEEDS_SECTION_ID, AlertFeedsSection } from "@/features/manage-alert-feeds"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { useScrollToHash } from "@/shared/lib/use-scroll-to-hash"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { QuietEmpty, Section, SectionStack } from "@/shared/ui/section"

/**
 * Stack posts (`/stack-posts`, design-spec r1): Search links, Alert feeds and
 * Posts, each with its own query, skeleton and load error, so a slow posts
 * query never hides the links. The posts page lives in `?page=`.
 */
export function StackPostsPage() {
  useDocumentTitle(c.pageTitle)
  const [params, setParams] = useSearchParams()
  const rawPage = params.get("page")
  const page = readPageParam(rawPage)

  const criteria = useQuery(jobCriteriaQueryOptions())
  const feeds = useQuery(alertFeedsQueryOptions())
  const posts = useQuery(stackPostsQueryOptions(page))
  const automation = useQuery(automationStateQueryOptions())
  useScrollToHash(feeds.data !== undefined)

  const groups = useMemo(
    () => criteria.data && buildStackSearchGroups(criteria.data.frameworks, criteria.data.technologies),
    [criteria.data]
  )

  // A malformed `?page=` reads as page 1; a page past the last becomes the last page (design-spec F6 step 4).
  const totalPages = posts.isPlaceholderData ? undefined : posts.data?.totalPages
  useEffect(() => {
    if (rawPage !== null && String(page) !== rawPage) {
      setParams((current) => withPage(current, null), { replace: true })
    } else if (totalPages !== undefined && totalPages > 0 && page > totalPages) {
      setParams((current) => withPage(current, totalPages), { replace: true })
    }
  }, [page, rawPage, totalPages, setParams])

  return (
    <AppShell title={c.pageTitle}>
      <div className="flex w-full max-w-[1120px] flex-col px-4 lg:px-6">
        <SectionStack>
          <SearchLinksSection
            groups={groups}
            content={criteria.isError ? <LoadErrorAlert onRetry={() => void criteria.refetch()} /> : <SearchLinksBodySkeleton />}
          />
          <AlertFeedsSection
            data={feeds.data}
            globalPaused={automation.data?.globalPaused ?? false}
            content={feeds.isError ? <LoadErrorAlert onRetry={() => void feeds.refetch()} /> : <AlertFeedsBodySkeleton />}
          />
          <PostsSection
            page={page}
            posts={posts.data}
            isError={posts.isError}
            isChangingPage={posts.isPlaceholderData}
            onRetry={() => void posts.refetch()}
            feeds={feeds.data}
          />
        </SectionStack>
      </div>
    </AppShell>
  )
}

function withPage(current: URLSearchParams, page: number | null): URLSearchParams {
  const next = new URLSearchParams(current)
  if (page === null || page === 1) next.delete("page")
  else next.set("page", String(page))
  return next
}

function PostsSection({
  page,
  posts,
  isError,
  isChangingPage,
  onRetry,
  feeds,
}: {
  page: number
  posts: StackPostsPage | undefined
  isError: boolean
  isChangingPage: boolean
  onRetry: () => void
  feeds: AlertFeeds | undefined
}) {
  const headingRef = useRef<HTMLHeadingElement>(null)
  const shownPage = useRef(page)

  // After a page change, the new rows replace the old ones; then the view moves to the Posts heading (design-spec F6 step 3).
  useEffect(() => {
    if (!posts || isChangingPage || posts.page === shownPage.current) return
    shownPage.current = posts.page
    headingRef.current?.scrollIntoView?.({ block: "start" })
    headingRef.current?.focus({ preventScroll: true })
  }, [posts, isChangingPage])

  const hasPosts = posts !== undefined && posts.totalCount > 0
  return (
    <Section
      id="posts"
      title={c.postsTitle}
      description={hasPosts ? c.postsDesc : undefined}
      headingProps={{ tabIndex: -1, ref: headingRef }}
      aria-busy={isChangingPage || undefined}
    >
      {isError ? (
        <LoadErrorAlert onRetry={onRetry} />
      ) : !posts ? (
        <PostsBodySkeleton />
      ) : hasPosts ? (
        posts.items.length > 0 && (
          <>
            <StackPostList posts={posts.items} />
            {posts.totalPages > 1 && <StackPostPagination page={posts.page} totalPages={posts.totalPages} />}
          </>
        )
      ) : feeds ? (
        <PostsEmptyState feeds={feeds} />
      ) : null}
    </Section>
  )
}

/** Exactly one empty state, in the design's order: not verified, no feeds, waiting (design-spec F6 step 4). */
function PostsEmptyState({ feeds }: { feeds: AlertFeeds }) {
  if (!feeds.verification) {
    return (
      <QuietEmpty
        icon={<ShieldQuestionMark />}
        titleAs="h3"
        title={c.postsEmptyUnverifiedTitle}
        description={c.postsEmptyUnverifiedBody}
        action={
          <Link to={`#${ALERT_FEEDS_SECTION_ID}`} className="text-sm font-medium underline underline-offset-4">
            {c.postsEmptyUnverifiedAction}
          </Link>
        }
      />
    )
  }
  if (feeds.feeds.length === 0) {
    return <QuietEmpty icon={<Rss />} titleAs="h3" title={c.postsEmptyNoFeedsTitle} description={c.postsEmptyNoFeedsBody} />
  }
  return <QuietEmpty icon={<Clock />} titleAs="h3" title={c.postsEmptyWaitingTitle} description={c.postsEmptyWaitingBody} />
}
