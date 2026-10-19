import { useQuery } from "@tanstack/react-query"
import { FileQuestion, Info } from "lucide-react"
import { Link, useParams } from "react-router-dom"

import { AppShell } from "@/components/app-shell"
import { EligibilityPanel, MatchPanel } from "@/components/posting-evidence"
import { postingName } from "@/components/posting-list"
import {
  AttributionLink,
  CHECKING_POLL_MS,
  isCheckingTooLong,
  waitingLine,
  EmployerPageLink,
  employmentTypeLabel,
  evaluationFailureLine,
  jobPostingCopy,
  jobPostingQueryOptions,
  ManualApplicationBadge,
  PostingStatusBadge,
  roleFamilyLabel,
  skipLine,
  type JobPostingDetail,
} from "@/entities/job-posting"
import { PrepareDocumentsButton } from "@/features/prepare-application"
import { hasErrorCode } from "@/shared/api"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { Alert, AlertTitle } from "@/shared/ui/alert"
import {
  Breadcrumb,
  BreadcrumbItem,
  BreadcrumbLink,
  BreadcrumbList,
  BreadcrumbPage,
  BreadcrumbSeparator,
} from "@/shared/ui/breadcrumb"
import { ButtonLink } from "@/shared/ui/button-link"
import { Card, CardContent } from "@/shared/ui/card"
import { Empty, EmptyContent, EmptyDescription, EmptyHeader, EmptyMedia, EmptyTitle } from "@/shared/ui/empty"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { Skeleton } from "@/shared/ui/skeleton"
import { PostingText } from "./posting-text"

/** Job Posting detail (`/postings/:postingId`): header, Eligibility panel, Match panel, posting text. */
export function PostingDetailPage() {
  const { postingId = "" } = useParams()
  const query = useQuery({
    ...jobPostingQueryOptions(postingId),
    retry: (count, error) => !hasErrorCode(error, "not_found") && count < 3,
    refetchInterval: (q) =>
      q.state.data?.status === "checking" && !isCheckingTooLong(q.state.data.discoveredAt, new Date())
        ? CHECKING_POLL_MS
        : false,
  })
  const posting = query.data
  const title = posting ? postingName(posting) : jobPostingCopy.pageTitle
  useDocumentTitle(title)

  if (hasErrorCode(query.error, "not_found")) return <NotFound />
  return (
    <AppShell>
      <div className="mx-auto flex w-full max-w-[1280px] flex-col gap-4 px-4 lg:px-6">
        <Breadcrumb>
          <BreadcrumbList>
            <BreadcrumbItem>
              <BreadcrumbLink render={<Link to="/postings" />}>{jobPostingCopy.pageTitle}</BreadcrumbLink>
            </BreadcrumbItem>
            <BreadcrumbSeparator />
            <BreadcrumbItem className="min-w-0">
              <BreadcrumbPage className="truncate">{posting ? title : "…"}</BreadcrumbPage>
            </BreadcrumbItem>
          </BreadcrumbList>
        </Breadcrumb>
        {query.isError ? (
          <LoadErrorAlert onRetry={() => void query.refetch()} />
        ) : posting ? (
          <PostingDetail posting={posting} />
        ) : (
          <DetailSkeleton />
        )}
      </div>
    </AppShell>
  )
}

function PostingDetail({ posting }: { posting: JobPostingDetail }) {
  const reason =
    posting.status === "evaluation_failed" && posting.evaluationFailure
      ? evaluationFailureLine[posting.evaluationFailure]
      : skipLine(posting.skipReason, posting.skipDetail, posting.applicationSystem)
  const now = new Date()
  return (
    <>
      <header className="flex flex-col gap-2">
        <h1 tabIndex={-1} className="text-2xl font-bold tracking-tight [overflow-wrap:anywhere]">
          {postingName(posting)}
        </h1>
        <div className="flex flex-wrap items-center gap-x-3 gap-y-1">
          <PostingStatusBadge posting={posting} />
          {posting.isManual && <ManualApplicationBadge />}
          {posting.attribution && <AttributionLink attribution={posting.attribution} />}
          <EmployerPageLink href={posting.applyUrl} />
        </div>
        {posting.status === "ranked" && (
          <div>
            <PrepareDocumentsButton jobPostingId={posting.id} role={posting.title} company={posting.company} />
          </div>
        )}
        <dl className="grid grid-cols-[auto_1fr] gap-x-4 gap-y-1 text-sm sm:grid-cols-[auto_1fr_auto_1fr]">
          <Fact label={jobPostingCopy.applicationSystemLabel} value={posting.applicationSystem} />
          <Fact label={jobPostingCopy.requisitionLabel} value={posting.requisitionId} mono />
          {posting.roleFamily && <Fact label={jobPostingCopy.roleFamilyLabel} value={roleFamilyLabel[posting.roleFamily]} />}
          {posting.employmentType && (
            <Fact label={jobPostingCopy.employmentTypeLabel} value={employmentTypeLabel[posting.employmentType]} />
          )}
        </dl>
      </header>
      {reason && (
        <Alert variant={posting.status === "excluded" ? "destructive" : "default"}>
          <Info aria-hidden="true" />
          <AlertTitle className="font-normal [overflow-wrap:anywhere]">{reason}</AlertTitle>
        </Alert>
      )}
      {posting.status === "waiting_to_be_checked" ? (
        <p className="text-sm" aria-live="polite">
          {waitingLine(posting.discoveredAt, now)}
        </p>
      ) : posting.status === "checking" ? (
        <CheckingState tooLong={isCheckingTooLong(posting.discoveredAt, now)} />
      ) : (
        <div className="grid gap-4 xl:grid-cols-12">
          <div className="flex min-w-0 flex-col gap-4 xl:col-span-8">
            {posting.eligibility && <EligibilityPanel eligibility={posting.eligibility} />}
            {posting.match && <MatchPanel match={posting.match} />}
          </div>
          <div className="min-w-0 xl:col-span-4">
            <PostingText text={posting.postingText} />
          </div>
        </div>
      )}
    </>
  )
}

/** "Checking": skeleton rows in both panels, a polite status line, and C-ERR-4 after 10 minutes. */
function CheckingState({ tooLong }: { tooLong: boolean }) {
  return (
    <div className="flex flex-col gap-4">
      <p className="text-sm text-muted-foreground" role="status">
        {tooLong ? jobPostingCopy.pollTimedOut : jobPostingCopy.status.checking}
      </p>
      {!tooLong &&
        ["Eligibility", "Match"].map((name) => (
          <Card key={name} aria-hidden="true">
            <CardContent className="flex flex-col gap-3">
              <Skeleton className="h-5 w-32" />
              {Array.from({ length: 5 }, (_, i) => (
                <Skeleton key={i} className="h-4 w-full" />
              ))}
            </CardContent>
          </Card>
        ))}
    </div>
  )
}

function Fact({ label, value, mono = false }: { label: string; value: string; mono?: boolean }) {
  return (
    <>
      <dt className="text-muted-foreground">{label}</dt>
      <dd className={`min-w-0 [overflow-wrap:anywhere] ${mono ? "font-mono text-[13px]" : ""}`}>{value}</dd>
    </>
  )
}

function NotFound() {
  return (
    <AppShell>
      <div className="px-4 lg:px-6">
        <Empty className="border">
          <EmptyHeader>
            <EmptyMedia variant="icon" className="size-10 rounded-full">
              <FileQuestion aria-hidden="true" className="size-6" />
            </EmptyMedia>
            <EmptyTitle>
              <h1 className="text-base font-semibold">{jobPostingCopy.notFound.title}</h1>
            </EmptyTitle>
            <EmptyDescription>{jobPostingCopy.notFound.text}</EmptyDescription>
          </EmptyHeader>
          <EmptyContent>
            <ButtonLink to="/postings">{jobPostingCopy.notFound.action}</ButtonLink>
          </EmptyContent>
        </Empty>
      </div>
    </AppShell>
  )
}

function DetailSkeleton() {
  return (
    <div className="flex flex-col gap-3" aria-hidden="true">
      <Skeleton className="h-8 w-2/3" />
      <Skeleton className="h-5 w-1/3" />
      <Skeleton className="h-40 w-full" />
    </div>
  )
}

