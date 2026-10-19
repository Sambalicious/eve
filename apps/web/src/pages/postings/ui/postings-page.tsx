import { useQuery } from "@tanstack/react-query"
import { BriefcaseBusiness, Clock } from "lucide-react"
import { Link, useSearchParams } from "react-router-dom"

import { AppShell } from "@/components/app-shell"
import { PostingList } from "@/components/posting-list"
import { jobPostingCopy, jobPostingsQueryOptions, type JobPostingList, type PostingsTab } from "@/entities/job-posting"
import { AddJobLink } from "@/features/paste-job-link"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { Alert, AlertTitle } from "@/shared/ui/alert"
import { ButtonLink } from "@/shared/ui/button-link"
import { Empty, EmptyContent, EmptyDescription, EmptyHeader, EmptyMedia, EmptyTitle } from "@/shared/ui/empty"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { Skeleton } from "@/shared/ui/skeleton"
import { Tabs, TabsList, TabsTrigger } from "@/shared/ui/tabs"

const TABS: readonly PostingsTab[] = ["ranked", "skipped", "all"]

function readTab(value: string | null): PostingsTab {
  return TABS.find((tab) => tab === value) ?? "ranked"
}

/** Job Postings (`/postings`): Add a job link, then the Ranked / Skipped and excluded / All tabs. The tab lives in the URL. */
export function PostingsPage() {
  useDocumentTitle(jobPostingCopy.pageTitle)
  const [params, setParams] = useSearchParams()
  const tab = readTab(params.get("tab"))
  const list = useQuery({ ...jobPostingsQueryOptions(tab), placeholderData: (previous) => previous })
  const isRankedEmpty = tab === "ranked" && list.data?.postings.length === 0 && !list.isPlaceholderData
  // The first-run empty state needs to know whether anything exists at all.
  const all = useQuery({ ...jobPostingsQueryOptions("all"), enabled: isRankedEmpty })

  return (
    <AppShell title={jobPostingCopy.pageTitle}>
      <div className="mx-auto flex w-full max-w-[1280px] flex-col gap-4 px-4 lg:px-6">
        <div className="max-w-xl">
          <AddJobLink />
        </div>
        <Tabs value={tab} onValueChange={(next) => setParams({ tab: readTab(String(next)) })}>
          <TabsList className="max-w-full overflow-x-auto">
            {TABS.map((value) => (
              <TabsTrigger key={value} value={value}>
                {jobPostingCopy.tabs[value]}
              </TabsTrigger>
            ))}
          </TabsList>
        </Tabs>
        <section aria-label={jobPostingCopy.tabs[tab]} aria-live="polite" aria-busy={list.isFetching}>
          {list.isError ? (
            <LoadErrorAlert onRetry={() => void list.refetch()} />
          ) : list.data ? (
            <TabBody tab={tab} data={list.data} isFirstRun={isRankedEmpty && all.data?.postings.length === 0} />
          ) : (
            <ListSkeleton />
          )}
        </section>
      </div>
    </AppShell>
  )
}

function TabBody({ tab, data, isFirstRun }: { tab: PostingsTab; data: JobPostingList; isFirstRun: boolean }) {
  return (
    <div className="flex flex-col gap-4">
      {tab === "ranked" && data.waitingToBeCheckedCount > 0 && (
        <Alert>
          <Clock aria-hidden="true" />
          <AlertTitle className="font-normal">
            {jobPostingCopy.waitingNotice(data.waitingToBeCheckedCount)}{" "}
            <Link to="/postings?tab=all" className="underline underline-offset-4">
              {jobPostingCopy.seeThem}
            </Link>
          </AlertTitle>
        </Alert>
      )}
      {data.postings.length > 0 ? (
        <PostingList postings={data.postings} showRank={tab === "ranked"} />
      ) : isFirstRun || tab !== "ranked" ? (
        <EmptyState first />
      ) : (
        <EmptyState first={false} />
      )}
    </div>
  )
}

/**
 * C-EMPTY-2 when nothing exists yet; the "Nothing eligible right now" zero
 * state on the Ranked tab otherwise. OPEN[designer] FE3-5: the Skipped and All
 * tabs have no empty copy, so they reuse C-EMPTY-2.
 */
function EmptyState({ first }: { first: boolean }) {
  const copy = first ? jobPostingCopy.emptyFirstRun : jobPostingCopy.emptyRanked
  return (
    <Empty className="border">
      <EmptyHeader>
        <EmptyMedia variant="icon" className="size-10 rounded-full">
          <BriefcaseBusiness aria-hidden="true" className="size-6" />
        </EmptyMedia>
        <EmptyTitle>
          <h2 className="text-base font-semibold">{copy.title}</h2>
        </EmptyTitle>
        <EmptyDescription>{copy.text}</EmptyDescription>
      </EmptyHeader>
      {first && (
        <EmptyContent>
          <ButtonLink to="/sources">{jobPostingCopy.emptyFirstRun.action}</ButtonLink>
        </EmptyContent>
      )}
    </Empty>
  )
}

function ListSkeleton() {
  return (
    <div className="flex flex-col gap-2" aria-hidden="true">
      {Array.from({ length: 8 }, (_, i) => (
        <Skeleton key={i} className="h-12 w-full" />
      ))}
    </div>
  )
}
