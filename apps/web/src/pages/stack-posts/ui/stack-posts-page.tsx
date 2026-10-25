import { useEffect, useMemo, useRef } from "react"
import { useQuery } from "@tanstack/react-query"
import { Clock, Rss, ShieldQuestionMark } from "lucide-react"
import { Link, useSearchParams } from "react-router-dom"
import { buildStackSearchGroups, type RoleFamilyValue } from "@eve/contracts"

import { AppShell } from "@/components/app-shell"
import {
  AlertFeedsBodySkeleton,
  PostsBodySkeleton,
  SearchLinksBodySkeleton,
} from "@/components/page-skeletons"
import {
  StackPostList,
  StackPostPagination,
} from "@/components/stack-post-list"
import {
  HiringSearchLinksSection,
  SearchLinksSection,
  type HiringSearchLinksState,
} from "@/components/stack-search-links"
import { automationStateQueryOptions } from "@/entities/automation-state"
import { jobCriteriaQueryOptions } from "@/entities/candidate-settings"
import {
  alertFeedsQueryOptions,
  hiringCopy as h,
  hiringHintTermsQueryOptions,
  readPageParam,
  stackPostsCopy as c,
  stackPostsQueryOptions,
  type AlertFeeds,
  type StackPostsPage,
} from "@/entities/stack-post"
import {
  ALERT_FEEDS_SECTION_ID,
  AlertFeedsSection,
} from "@/features/manage-alert-feeds"
import {
  CHECK_THIS_JOB_SECTION_ID,
  CheckThisJobSection,
} from "@/features/paste-job-link"
import {
  buildHiringSearchGroups,
  hiringFamilies,
  resolveHiringFamily,
  ROLE_FAMILY_HIRING_PHRASES,
} from "@/shared/lib/hiring-contracts"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { useScrollToHash } from "@/shared/lib/use-scroll-to-hash"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { QuietEmpty, Section, SectionStack } from "@/shared/ui/section"
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/shared/ui/tabs"

type View = "stack" | "hiring"

/** Only the exact value `hiring` opens the Hiring view; anything else is Stack posts and stays in the URL (H1 step 4). */
const readView = (raw: string | null): View =>
  raw === "hiring" ? "hiring" : "stack"

/**
 * Stack posts (`/stack-posts`) with two views in line tabs (EPIC-0007
 * design-spec r1 Frame, H1). The view lives in `?view=hiring` (history push, so
 * Back returns); switching drops `page` and `family`. Only the active view is
 * mounted, so each view's queries start when it is shown.
 */
export function StackPostsPage() {
  const [params, setParams] = useSearchParams()
  const view = readView(params.get("view"))
  useDocumentTitle(view === "hiring" ? h.docTitle : c.pageTitle)

  const changeView = (next: View) => {
    if (next === view) return
    setParams((current) => {
      const nextParams = new URLSearchParams(current)
      nextParams.delete("page")
      nextParams.delete("family")
      if (next === "hiring") nextParams.set("view", "hiring")
      else nextParams.delete("view")
      return nextParams
    })
  }

  return (
    <AppShell title={c.pageTitle}>
      <div className="flex w-full max-w-[1120px] flex-col px-4 lg:px-6">
        <Tabs
          value={view}
          onValueChange={(next) => changeView(readView(String(next)))}
          className="gap-6"
        >
          <TabsList
            variant="line"
            aria-label={h.viewsSr}
            className="w-full max-w-full justify-start overflow-x-auto"
          >
            <TabsTrigger value="stack">{h.viewStack}</TabsTrigger>
            <TabsTrigger value="hiring">{h.viewHiring}</TabsTrigger>
          </TabsList>
          <TabsContent value="stack">
            {view === "stack" && <StackPostsView />}
          </TabsContent>
          <TabsContent value="hiring">
            {view === "hiring" && <HiringView />}
          </TabsContent>
        </Tabs>
      </div>
    </AppShell>
  )
}

/**
 * The Hiring view (EPIC-0007 design-spec r1 H1 step 6): Hiring search links
 * (Phase 1), then Check this job (Phase 2). Phase 3 adds its sections when it
 * ships; nothing stands in for them before then (AC 1.2). Check this job shows
 * C-HP-CHECK-HELP only while the links section renders its C-HP-HINT note.
 */
function HiringView() {
  useScrollToHash(true)
  const links = useHiringSearchLinks()
  return (
    <SectionStack>
      <HiringSearchLinksSection
        state={links.state}
        onFamilyChange={links.changeFamily}
        onHintLink={focusCheckThisJob}
        loadingBody={<SearchLinksBodySkeleton />}
        errorBody={<LoadErrorAlert onRetry={links.retry} />}
      />
      <CheckThisJobSection hintShown={links.state.kind === "ready"} />
    </SectionStack>
  )
}

/**
 * Hiring search links data (design-spec r1 H2): Job criteria and the hint
 * terms, each read once per load. The Role family lives in `?family=`
 * (history replace); a change re-renders from loaded data and sends nothing,
 * and the value never reaches the API (AC 2.2).
 */
function useHiringSearchLinks(): {
  state: HiringSearchLinksState
  changeFamily: (family: RoleFamilyValue) => void
  retry: () => void
} {
  const [params, setParams] = useSearchParams()
  const requested = params.get("family")
  const criteria = useQuery(jobCriteriaQueryOptions())
  const targets = criteria.data?.targetRoleFamilies
  const family = targets ? resolveHiringFamily(targets, requested) : null
  // The no-family empty state reads nothing more (design-spec r1 H2, AC 3.7).
  const hints = useQuery({
    ...hiringHintTermsQueryOptions(),
    enabled: family !== null,
  })

  const state = useMemo((): HiringSearchLinksState => {
    if (criteria.isError) return { kind: "error" }
    if (!criteria.data) return { kind: "loading" }
    if (family === null) return { kind: "no-family" }
    if (hints.isError) return { kind: "error" }
    if (!hints.data) return { kind: "loading" }
    return {
      kind: "ready",
      families: hiringFamilies(criteria.data.targetRoleFamilies),
      family,
      phrases: ROLE_FAMILY_HIRING_PHRASES[family],
      hintTerms: hints.data,
      groups: buildHiringSearchGroups({
        family,
        frameworks: criteria.data.frameworks,
        technologies: criteria.data.technologies,
        hintTerms: hints.data,
      }),
    }
  }, [criteria.data, criteria.isError, family, hints.data, hints.isError])

  const changeFamily = (family: RoleFamilyValue) =>
    setParams(
      (current) => {
        const next = new URLSearchParams(current)
        next.set("family", family)
        return next
      },
      { replace: true }
    )
  const retry = () => {
    if (criteria.isError) void criteria.refetch()
    if (hints.isError) void hints.refetch()
  }
  return { state, changeFamily, retry }
}

/** C-HP-HINT-LINK: scroll to Check this job and focus its heading (design-spec r1 H2 step 1). */
function focusCheckThisJob() {
  const section = document.getElementById(CHECK_THIS_JOB_SECTION_ID)
  if (!section) return
  section.scrollIntoView?.({ block: "start" })
  const headingId = section.getAttribute("aria-labelledby")
  if (headingId) document.getElementById(headingId)?.focus({ preventScroll: true })
}

/**
 * The Stack posts view (EPIC-0005 design-spec r1): Search links, Alert feeds and
 * Posts, each with its own query, skeleton and load error, so a slow posts
 * query never hides the links. The posts page lives in `?page=`.
 */
function StackPostsView() {
  const [params, setParams] = useSearchParams()
  const rawPage = params.get("page")
  const page = readPageParam(rawPage)

  const criteria = useQuery(jobCriteriaQueryOptions())
  const feeds = useQuery(alertFeedsQueryOptions())
  const posts = useQuery(stackPostsQueryOptions(page))
  const automation = useQuery(automationStateQueryOptions())
  useScrollToHash(feeds.data !== undefined)

  const groups = useMemo(
    () =>
      criteria.data &&
      buildStackSearchGroups(
        criteria.data.frameworks,
        criteria.data.technologies
      ),
    [criteria.data]
  )

  // A malformed `?page=` reads as page 1; a page past the last becomes the last page (design-spec F6 step 4).
  const totalPages = posts.isPlaceholderData
    ? undefined
    : posts.data?.totalPages
  useEffect(() => {
    if (rawPage !== null && String(page) !== rawPage) {
      setParams((current) => withPage(current, null), { replace: true })
    } else if (
      totalPages !== undefined &&
      totalPages > 0 &&
      page > totalPages
    ) {
      setParams((current) => withPage(current, totalPages), { replace: true })
    }
  }, [page, rawPage, totalPages, setParams])

  return (
    <SectionStack>
      <SearchLinksSection
        groups={groups}
        content={
          criteria.isError ? (
            <LoadErrorAlert onRetry={() => void criteria.refetch()} />
          ) : (
            <SearchLinksBodySkeleton />
          )
        }
      />
      <AlertFeedsSection
        data={feeds.data}
        globalPaused={automation.data?.globalPaused ?? false}
        content={
          feeds.isError ? (
            <LoadErrorAlert onRetry={() => void feeds.refetch()} />
          ) : (
            <AlertFeedsBodySkeleton />
          )
        }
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
  )
}

function withPage(
  current: URLSearchParams,
  page: number | null
): URLSearchParams {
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
            {posts.totalPages > 1 && (
              <StackPostPagination
                page={posts.page}
                totalPages={posts.totalPages}
              />
            )}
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
          <Link
            to={`#${ALERT_FEEDS_SECTION_ID}`}
            className="text-sm font-medium underline underline-offset-4"
          >
            {c.postsEmptyUnverifiedAction}
          </Link>
        }
      />
    )
  }
  if (feeds.feeds.length === 0) {
    return (
      <QuietEmpty
        icon={<Rss />}
        titleAs="h3"
        title={c.postsEmptyNoFeedsTitle}
        description={c.postsEmptyNoFeedsBody}
      />
    )
  }
  return (
    <QuietEmpty
      icon={<Clock />}
      titleAs="h3"
      title={c.postsEmptyWaitingTitle}
      description={c.postsEmptyWaitingBody}
    />
  )
}
