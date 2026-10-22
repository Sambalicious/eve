import { useRef } from "react"
import { BriefcaseBusiness, CircleAlert, Clock, ListChecks, SearchX } from "lucide-react"
import { Link } from "react-router-dom"
import { cn } from "cn"

import { AppShell } from "@/components/app-shell"
import { PostingsListSkeleton } from "@/components/page-skeletons"
import { PostingList } from "@/components/posting-list"
import { jobPostingCopy, postingsCopy, type PostingsTab } from "@/entities/job-posting"
import { FilterBar, POSTINGS_TABS } from "@/features/filter-postings"
import { AddJobLink } from "@/features/paste-job-link"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { Button } from "@/shared/ui/button"
import { ButtonLink } from "@/shared/ui/button-link"
import { ButtonSpinner } from "@/shared/ui/button-spinner"
import { Alert, AlertTitle } from "@/shared/ui/alert"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { QuietEmpty } from "@/shared/ui/section"
import { SkeletonText } from "@/shared/ui/skeleton"
import { Tabs, TabsList, TabsTrigger } from "@/shared/ui/tabs"
import { usePostingsView } from "../model/use-postings-view"

/**
 * Job Postings (`/postings`): Add a job link, the Ranked / Skipped and
 * excluded / All tabs, the filter bar, the count line and the paged list with
 * Load more. Tab and filter live in the URL; loaded pages don't.
 */
export function PostingsPage() {
  useDocumentTitle(jobPostingCopy.pageTitle)
  const listRef = useRef<HTMLDivElement>(null)
  const searchRef = useRef<HTMLInputElement>(null)
  const view = usePostingsView({ listRef, searchRef })
  const { tab, page } = view
  const { content } = view
  const isFilterEmpty = content === "filterEmpty"

  return (
    <AppShell title={jobPostingCopy.pageTitle}>
      <div className="flex w-full max-w-[1120px] flex-col gap-4 px-4 lg:px-6">
        <AddJobLink className="mb-6" />
        <Tabs value={tab} onValueChange={(next) => view.setTab(String(next) as PostingsTab)}>
          <TabsList variant="line" className="w-full max-w-full justify-start overflow-x-auto">
            {POSTINGS_TABS.map((value) => (
              <TabsTrigger key={value} value={value}>
                {jobPostingCopy.tabs[value]}
              </TabsTrigger>
            ))}
          </TabsList>
        </Tabs>
        <FilterBar
          filter={view.filter}
          onChange={view.setFilter}
          showClear={!isFilterEmpty}
          searchRef={searchRef}
        />
        <section aria-label={jobPostingCopy.tabs[tab]} aria-busy={view.isFetching}>
          {view.isError ? (
            <LoadErrorAlert
              onRetry={view.retry}
              title={postingsCopy.loadError.alert}
              retryLabel={postingsCopy.loadError.retry}
            />
          ) : page && content ? (
            <div className="flex flex-col gap-4">
              {tab === "ranked" && page.waitingToBeCheckedCount > 0 && (
                <WaitingNotice count={page.waitingToBeCheckedCount} />
              )}
              {content === "list" ? (
                <div className="flex flex-col gap-3">
                  <div className="flex flex-col gap-1 text-[0.8125rem] leading-[1.45] text-muted-foreground tabular-nums">
                    <p>{view.countLine}</p>
                    {tab === "ranked" && view.isFiltered && <p>{postingsCopy.rankHint.filtered}</p>}
                  </div>
                  <div
                    ref={listRef}
                    className={cn(
                      "flex flex-col gap-4 transition-opacity duration-150 ease-[cubic-bezier(0.25,1,0.5,1)] motion-reduce:transition-none",
                      view.isPlaceholder && "opacity-60 delay-150"
                    )}
                  >
                    <PostingList postings={view.rows} showRank={tab === "ranked"} />
                    {view.loadMore.isShown && <LoadMore {...view.loadMore} />}
                  </div>
                </div>
              ) : (
                // design-spec r2 B2. While a new view loads, the last settled empty state
                // stays, dimmed like the rows (finding-r3-empty-flash).
                <div
                  className={cn(
                    "transition-opacity duration-150 ease-[cubic-bezier(0.25,1,0.5,1)] motion-reduce:transition-none",
                    view.isStale && "opacity-60 delay-150"
                  )}
                >
                  {content === "filterEmpty" ? (
                    <FilterEmpty onClear={view.clearFilters} />
                  ) : content === "criteriaEmpty" ? (
                    <CriteriaEmptyState />
                  ) : (
                    <EmptyState first={content === "firstRun"} />
                  )}
                </div>
              )}
            </div>
          ) : (
            <div className="flex flex-col gap-3">
              <SkeletonText className="text-[0.8125rem] leading-[1.45]" widths={["w-40"]} />
              <PostingsListSkeleton />
            </div>
          )}
        </section>
        <p role="status" className="sr-only">
          {view.status}
        </p>
      </div>
    </AppShell>
  )
}

/** `postings.waitingNotice.*`. Ignores the filter, and its link drops it: waiting postings have no role family (8W.13). */
/** C-LINK-11. A calm, persistent fact: a polite status, not an alert (design r3, 8d.24). */
function WaitingNotice({ count }: { count: number }) {
  return (
    <Alert role="status">
      <Clock aria-hidden="true" />
      <AlertTitle className="font-normal">
        {postingsCopy.waitingNotice.text(count)}{" "}
        <Link to="/postings?tab=all" className="underline underline-offset-4">
          {postingsCopy.waitingNotice.link}
        </Link>
      </AlertTitle>
    </Alert>
  )
}

/** `postings.loadMore.*`. aria-disabled, not disabled, so focus stays on the button while it loads. */
function LoadMore({
  isBusy,
  isLoading,
  hasError,
  onPress,
}: {
  isBusy: boolean
  isLoading: boolean
  hasError: boolean
  onPress: () => void
}) {
  return (
    <div className="flex flex-col items-start gap-2">
      {hasError && !isLoading && (
        <p id="postings-load-more-error" className="flex items-start gap-1.5 text-[0.8125rem] leading-[1.45] text-destructive-text">
          <CircleAlert aria-hidden="true" className="mt-px size-4 shrink-0" />
          {postingsCopy.loadMore.error}
        </p>
      )}
      <Button
        variant="outline"
        size="lg"
        className="w-full sm:w-auto sm:min-w-32"
        aria-disabled={isBusy || undefined}
        aria-busy={isLoading || undefined}
        aria-describedby={hasError && !isLoading ? "postings-load-more-error" : undefined}
        onClick={() => {
          if (!isBusy) onPress()
        }}
      >
        {isLoading ? (
          <>
            <ButtonSpinner />
            {postingsCopy.loadMore.busy}
          </>
        ) : hasError ? (
          postingsCopy.loadMore.retry
        ) : (
          postingsCopy.loadMore.idle
        )}
      </Button>
    </div>
  )
}

/** `postings.filterEmpty.*`: a filter is on and nothing matches. Wins over first-run and "Nothing eligible" (8W.11). */
function FilterEmpty({ onClear }: { onClear: () => void }) {
  return (
    <QuietEmpty
      icon={<SearchX />}
      title={postingsCopy.filterEmpty.title}
      description={postingsCopy.filterEmpty.text}
      action={
        <Button variant="outline" onClick={onClear}>
          {postingsCopy.filterEmpty.action}
        </Button>
      }
    />
  )
}

/**
 * AC 6.3: Ranked is empty because of the saved Job criteria (C-JC-EMPTY-*).
 * Outline action: "Check link" stays the page's only primary. A slice 8
 * selection that empties the tab shows FilterEmpty first (AC 6.3, decision D1).
 */
function CriteriaEmptyState() {
  const copy = jobPostingCopy.criteria
  return (
    <QuietEmpty
      icon={<ListChecks />}
      title={copy.emptyTitle}
      description={copy.emptyBody}
      action={
        <ButtonLink to={copy.settingsHref} variant="outline">
          {copy.change}
        </ButtonLink>
      }
    />
  )
}

/**
 * `postings.firstRun.*` when nothing exists yet; `postings.rankedEmpty.*` on
 * the Ranked tab otherwise. OPEN[designer] FE3-5: the Skipped and All
 * tabs have no empty copy, so they reuse C-EMPTY-2.
 */
function EmptyState({ first }: { first: boolean }) {
  const copy = first ? postingsCopy.firstRun : postingsCopy.rankedEmpty
  return (
    <QuietEmpty
      icon={<BriefcaseBusiness />}
      title={copy.title}
      description={copy.text}
      action={first && <ButtonLink to="/sources">{postingsCopy.firstRun.action}</ButtonLink>}
    />
  )
}

