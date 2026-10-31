import { useEffect, useMemo, useRef, useState, type ReactNode } from "react"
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
  HiringPostList,
  StackPostList,
  StackPostPagination,
} from "@/components/stack-post-list"
import {
  HIRING_SEARCH_LINKS_SECTION_ID,
  HiringSearchLinksSection,
  SearchLinksSection,
  type HiringSearchLinksState,
} from "@/components/stack-search-links"
import { jobCriteriaQueryOptions } from "@/entities/candidate-settings"
import {
  alertFeedsQueryOptions,
  hiringAlertFeedsQueryOptions,
  hiringCopy as h,
  hiringHintTermsQueryOptions,
  hiringPostsQueryOptions,
  readPageParam,
  stackPostsCopy as c,
  stackPostsQueryOptions,
  type AlertFeeds,
  type StackPostsPage,
} from "@/entities/stack-post"
import {
  ALERT_FEEDS_SECTION_ID,
  AlertFeedsSection,
  HIRING_ALERT_FEEDS_SECTION_ID,
  HiringAlertFeedsSection,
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
import { HelpPopover, HelpPopoverLead } from "@/shared/ui/help-popover"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { QuietEmpty, Section, SectionNote, SectionStack } from "@/shared/ui/section"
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
 * The Hiring view (EPIC-0007 design-spec r2 H1 step 6): Hiring search links
 * (Phase 1), Check this job (Phase 2), then Hiring Alert feeds and Hiring
 * posts (Phase 3). Check this job shows C-HP-CHECK-HELP only while the links
 * section renders its C-HP-HINT note. Each section has its own query,
 * skeleton and load error, so a slow posts query never hides the paste field.
 * EPIC-0009: the lead line C-EH-HIRING-LINE and its (i) come first, outside
 * every section, so they show in each links state.
 */
function HiringView() {
  const links = useHiringSearchLinks()
  const feeds = useQuery(hiringAlertFeedsQueryOptions())
  useScrollToHash(feeds.data !== undefined)
  return (
    <SectionStack>
      <HiringHelp />
      <HiringSearchLinksSection
        state={links.state}
        onFamilyChange={links.changeFamily}
        onHintLink={() => focusSection(CHECK_THIS_JOB_SECTION_ID)}
        onFeedsLink={() => focusSection(HIRING_ALERT_FEEDS_SECTION_ID)}
        loadingBody={<SearchLinksBodySkeleton />}
        errorBody={<LoadErrorAlert onRetry={links.retry} />}
      />
      <CheckThisJobSection hintShown={links.state.kind === "ready"} />
      <HiringAlertFeedsSection
        data={feeds.data}
        content={
          feeds.isError ? (
            <LoadErrorAlert onRetry={() => void feeds.refetch()} />
          ) : (
            <AlertFeedsBodySkeleton />
          )
        }
      />
      <HiringPostsSection feeds={feeds.data} />
    </SectionStack>
  )
}

/**
 * Hiring posts (`#hiring-posts`, design-spec r2 B4, H7): 50 rows per page from
 * `?page=` (history push links that keep `view=hiring`), the pagination
 * status from `totalCount` and `totalPages`, and exactly one empty state chosen
 * from the session Candidate's own Hiring feeds response (AC 7.5).
 */
function HiringPostsSection({ feeds }: { feeds: AlertFeeds | undefined }) {
  const [params, setParams] = useSearchParams()
  const rawPage = params.get("page")
  const page = readPageParam(rawPage)
  const posts = useQuery(hiringPostsQueryOptions(page))
  useCorrectedPage(rawPage, page, posts.isPlaceholderData ? undefined : posts.data?.totalPages, setParams)
  return (
    <PostsSection
      id="hiring-posts"
      title={h.postsTitle}
      description={h.postsDesc}
      page={page}
      posts={posts.data}
      isError={posts.isError}
      isChangingPage={posts.isPlaceholderData}
      onRetry={() => void posts.refetch()}
      list={(items) => <HiringPostList posts={items} />}
      pagination={(current, totalPages) => (
        <StackPostPagination
          page={current}
          totalPages={totalPages}
          navLabel={h.pageNavSr}
          pageHref={(n) => `?${withPage(params, n).toString()}`}
        />
      )}
      empty={feeds && <HiringPostsEmptyState feeds={feeds} />}
    />
  )
}

/** Exactly one empty state, in the design's order: not recorded, no feeds, waiting (design-spec r2 H7 step 7). */
function HiringPostsEmptyState({ feeds }: { feeds: AlertFeeds }) {
  if (!feeds.verification) {
    return (
      <QuietEmpty
        icon={<ShieldQuestionMark />}
        titleAs="h3"
        title={h.postsEmptyUnverifiedTitle}
        description={h.postsEmptyUnverifiedBody}
        action={
          <SectionLink target={HIRING_ALERT_FEEDS_SECTION_ID}>
            {h.postsEmptyUnverifiedAction}
          </SectionLink>
        }
      />
    )
  }
  if (feeds.feeds.length === 0) {
    return (
      <QuietEmpty
        icon={<Rss />}
        titleAs="h3"
        title={h.postsEmptyNoFeedsTitle}
        description={h.postsEmptyNoFeedsBody}
        action={
          <SectionLink target={HIRING_SEARCH_LINKS_SECTION_ID}>
            {h.postsEmptyNoFeedsAction}
          </SectionLink>
        }
      />
    )
  }
  return (
    <QuietEmpty
      icon={<Clock />}
      titleAs="h3"
      title={h.postsEmptyWaitingTitle}
      description={h.postsEmptyWaitingBody}
    />
  )
}

/** An in-page link that scrolls to a section and focuses its heading, without touching the URL (`?view=hiring` stays). */
function SectionLink({ target, children }: { target: string; children: ReactNode }) {
  return (
    <a
      href={`#${target}`}
      onClick={(event) => {
        event.preventDefault()
        focusSection(target)
      }}
      className="text-sm font-medium underline underline-offset-4"
    >
      {children}
    </a>
  )
}

/**
 * The Hiring view lead (EPIC-0009 design-spec S3): C-EH-HIRING-LINE and one (i)
 * that explains why Eve can't read LinkedIn and the three ways in. Each "Go to"
 * link closes the popover without returning focus to the trigger, then moves
 * focus to the section heading. The URL is untouched, so `view` and `family`
 * stay. It reads no data and sends nothing.
 */
function HiringHelp() {
  const [open, setOpen] = useState(false)
  const [returnFocus, setReturnFocus] = useState(true)
  const why = h.helpWhy

  const changeOpen = (next: boolean) => {
    if (next) setReturnFocus(true)
    setOpen(next)
  }
  const goTo = (sectionId: string) => {
    setReturnFocus(false)
    setOpen(false)
    requestAnimationFrame(() => focusSection(sectionId))
  }
  const ways = [
    { text: why.links, go: why.linksGo, target: HIRING_SEARCH_LINKS_SECTION_ID },
    { text: why.check, go: why.checkGo, target: CHECK_THIS_JOB_SECTION_ID },
    { text: why.feeds, go: why.feedsGo, target: HIRING_ALERT_FEEDS_SECTION_ID },
  ]

  return (
    <div className="flex max-w-[72ch] items-start gap-1">
      <p className="min-w-0 flex-1 text-[0.8125rem] leading-[1.45] text-pretty text-muted-foreground">{h.helpLine}</p>
      <HelpPopover
        triggerLabel={why.triggerSr}
        title={why.title}
        open={open}
        onOpenChange={changeOpen}
        finalFocus={returnFocus}
      >
        <p>{why.reason}</p>
        <HelpPopoverLead>{why.waysLead}</HelpPopoverLead>
        <ul className="flex list-disc flex-col gap-1.5 pl-4">
          {ways.map((way) => (
            <li key={way.target}>
              {way.text}{" "}
              <a
                href={`#${way.target}`}
                onClick={(event) => {
                  event.preventDefault()
                  goTo(way.target)
                }}
                className="font-medium underline underline-offset-4 pointer-coarse:inline-flex pointer-coarse:min-h-10 pointer-coarse:items-center"
              >
                {way.go}
              </a>
            </li>
          ))}
        </ul>
      </HelpPopover>
    </div>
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

/** Scroll to a section and focus its heading (C-HP-HINT-LINK, the posts empty-state links; design-spec r2 H2, H7). */
function focusSection(sectionId: string) {
  const section = document.getElementById(sectionId)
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

  useCorrectedPage(rawPage, page, posts.isPlaceholderData ? undefined : posts.data?.totalPages, setParams)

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
        content={
          feeds.isError ? (
            <LoadErrorAlert onRetry={() => void feeds.refetch()} />
          ) : (
            <AlertFeedsBodySkeleton />
          )
        }
      />
      <PostsSection
        id="posts"
        title={c.postsTitle}
        description={c.postsDesc}
        page={page}
        posts={posts.data}
        isError={posts.isError}
        isChangingPage={posts.isPlaceholderData}
        onRetry={() => void posts.refetch()}
        list={(items) => <StackPostList posts={items} />}
        pagination={(current, totalPages) => (
          <StackPostPagination page={current} totalPages={totalPages} />
        )}
        empty={feeds.data && <PostsEmptyState feeds={feeds.data} />}
        note={feeds.data && feeds.data.verification === null && <PostsUnverifiedNote />}
      />
    </SectionStack>
  )
}

/** A malformed `?page=` reads as page 1; a page past the last becomes the last page (design-spec F6 step 4, r2 H7 step 6). */
function useCorrectedPage(
  rawPage: string | null,
  page: number,
  totalPages: number | undefined,
  setParams: ReturnType<typeof useSearchParams>[1]
) {
  useEffect(() => {
    if (rawPage !== null && String(page) !== rawPage) {
      setParams((current) => withPage(current, null), { replace: true })
    } else if (totalPages !== undefined && totalPages > 0 && page > totalPages) {
      setParams((current) => withPage(current, totalPages), { replace: true })
    }
  }, [page, rawPage, totalPages, setParams])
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

/**
 * A posts section (Stack posts `#posts`, Hiring posts `#hiring-posts`): rows,
 * pagination, or the given empty state. After a page change the new rows
 * replace the old ones, then the view moves to the heading (EPIC-0005 F6 step
 * 3, EPIC-0007 H7 step 6); an open row panel closes with its rows.
 */
function PostsSection({
  id,
  title,
  description,
  page,
  posts,
  isError,
  isChangingPage,
  onRetry,
  list,
  pagination,
  empty,
  note,
}: {
  id: string
  title: string
  description: string
  page: number
  posts: StackPostsPage | undefined
  isError: boolean
  isChangingPage: boolean
  onRetry: () => void
  list: (items: StackPostsPage["items"]) => ReactNode
  pagination: (page: number, totalPages: number) => ReactNode
  empty: ReactNode
  /** Shown above the first row on every page while posts exist (EPIC-0008 C-SP-POSTS-UNVERIFIED-NOTE). */
  note?: ReactNode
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
      id={id}
      title={title}
      description={hasPosts ? description : undefined}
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
            {note}
            {/* Keyed by page so a page change closes any open row panel. */}
            <div key={posts.page}>{list(posts.items)}</div>
            {posts.totalPages > 1 && pagination(posts.page, posts.totalPages)}
          </>
        )
      ) : (
        (empty ?? null)
      )}
    </Section>
  )
}

/**
 * Above the Stack posts rows while the session Candidate has no record of her
 * own (EPIC-0008 design-spec S3 step 2): the list will not grow until she
 * records, so say so and link to Alert feeds.
 */
function PostsUnverifiedNote() {
  return (
    <SectionNote className="mb-3 flex flex-col items-start gap-1.5 text-[0.8125rem] sm:flex-row sm:flex-wrap sm:items-center sm:gap-x-3">
      <p className="flex items-start gap-2">
        <ShieldQuestionMark aria-hidden="true" className="mt-0.5 size-4 shrink-0 text-muted-foreground" />
        {c.postsUnverifiedNote}
      </p>
      <SectionLink target={ALERT_FEEDS_SECTION_ID}>{c.postsEmptyUnverifiedAction}</SectionLink>
    </SectionNote>
  )
}

/** Exactly one empty state, in the design's order: not recorded, no feeds, waiting (EPIC-0008 design-spec S3 step 3). */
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
