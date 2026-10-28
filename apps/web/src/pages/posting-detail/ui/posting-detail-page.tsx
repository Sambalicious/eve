import { useQuery } from "@tanstack/react-query"
import { FileQuestion, Info } from "lucide-react"
import { Link, useParams } from "react-router-dom"

import { AppShell } from "@/components/app-shell"
import { EligibilityPanel, MatchPanel, TechnologiesPanel } from "@/components/posting-evidence"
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
import { isTechnologyCriterionOn, jobCriteriaQueryOptions } from "@/entities/candidate-settings"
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
import { QuietEmpty } from "@/shared/ui/section"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { Skeleton } from "@/shared/ui/skeleton"
import { PostingDetailSkeleton } from "@/components/page-skeletons"
import { PostingText } from "./posting-text"

/** Job Posting detail (`/postings/:postingId`): header, Eligibility panel, Match panel, posting text. */
export function PostingDetailPage() {
  const { postingId = "" } = useParams()
  const query = useQuery({
    ...jobPostingQueryOptions(postingId),
    retry: (count, error) => !hasErrorCode(error, "not_found") && count < 3,
    refetchInterval: (q) =>
      q.state.data?.status === "checking" &&
      !isCheckingTooLong(q.state.data.discoveredAt, new Date())
        ? CHECKING_POLL_MS
        : false,
  })
  const posting = query.data
  const title = posting ? postingName(posting) : jobPostingCopy.pageTitle
  useDocumentTitle(title)

  if (hasErrorCode(query.error, "not_found")) return <NotFound />
  return (
    <AppShell>
      <div className="flex w-full max-w-[1120px] flex-col gap-4 px-4 lg:px-6">
        <Breadcrumb>
          <BreadcrumbList>
            <BreadcrumbItem>
              <BreadcrumbLink render={<Link to="/postings" />}>
                {jobPostingCopy.pageTitle}
              </BreadcrumbLink>
            </BreadcrumbItem>
            <BreadcrumbSeparator />
            <BreadcrumbItem className="min-w-0">
              <BreadcrumbPage className="truncate">
                {posting ? title : "…"}
              </BreadcrumbPage>
            </BreadcrumbItem>
          </BreadcrumbList>
        </Breadcrumb>
        {query.isError ? (
          <LoadErrorAlert onRetry={() => void query.refetch()} />
        ) : posting ? (
          <PostingDetail posting={posting} />
        ) : (
          <PostingDetailSkeleton />
        )}
      </div>
    </AppShell>
  )
}

function PostingDetail({ posting }: { posting: JobPostingDetail }) {
  // Only the "m of n are in your criteria" line needs this; until it loads, that line is hidden.
  const criteria = useQuery(jobCriteriaQueryOptions())
  const criterionOn = criteria.data ? isTechnologyCriterionOn(criteria.data) : null
  const reason =
    posting.status === "evaluation_failed" && posting.evaluationFailure
      ? evaluationFailureLine[posting.evaluationFailure]
      : skipLine(posting)
  const now = new Date()
  return (
    <>
      <header className="flex flex-col gap-5 border-b pb-6">
        <div className="flex flex-wrap items-start justify-between gap-x-6 gap-y-4">
          <div className="flex min-w-0 flex-1 flex-col gap-2.5">
            <h1
              tabIndex={-1}
              className="font-display text-[1.75rem] leading-[1.15] font-semibold tracking-[-0.02em] outline-none [overflow-wrap:anywhere] md:text-[2rem]"
            >
              {postingName(posting)}
            </h1>
            <div className="flex flex-wrap items-center gap-x-3 gap-y-1.5 text-sm">
              <PostingStatusBadge posting={posting} />
              {posting.isManual && <ManualApplicationBadge />}
              {posting.attribution && (
                <AttributionLink attribution={posting.attribution} />
              )}
              <EmployerPageLink href={posting.applyUrl} />
            </div>
          </div>
          {(posting.status === "ranked" || posting.status === "skipped" || posting.status === "excluded") && (
            <div className="w-full sm:w-auto">
              <PrepareDocumentsButton
                jobPostingId={posting.id}
                role={posting.title}
                company={posting.company}
                anyway={posting.status !== "ranked"}
              />
            </div>
          )}
        </div>
        <dl className="grid grid-cols-2 gap-x-6 gap-y-3 text-sm sm:grid-cols-4">
          <Fact
            label={jobPostingCopy.applicationSystemLabel}
            value={posting.applicationSystem}
          />
          <Fact
            label={jobPostingCopy.requisitionLabel}
            value={posting.requisitionId}
            mono
          />
          {posting.roleFamily && (
            <Fact
              label={jobPostingCopy.roleFamilyLabel}
              value={roleFamilyLabel[posting.roleFamily]}
            />
          )}
          {posting.employmentType && (
            <Fact
              label={jobPostingCopy.employmentTypeLabel}
              value={employmentTypeLabel[posting.employmentType]}
            />
          )}
        </dl>
      </header>
      {reason && (
        <Alert
          variant={posting.status === "excluded" ? "destructive" : "default"}
        >
          <Info aria-hidden="true" />
          <AlertTitle className="font-normal [overflow-wrap:anywhere]">
            {reason}
          </AlertTitle>
        </Alert>
      )}
      {posting.status === "waiting_to_be_checked" ? (
        <p className="text-sm" aria-live="polite">
          {waitingLine(posting.discoveredAt, now)}
        </p>
      ) : posting.status === "checking" ? (
        <CheckingState tooLong={isCheckingTooLong(posting.discoveredAt, now)} />
      ) : (
        <div className="grid gap-x-12 gap-y-7 xl:grid-cols-12">
          <div className="flex min-w-0 flex-col gap-7 xl:col-span-8">
            {posting.eligibility && (
              <EligibilityPanel eligibility={posting.eligibility} />
            )}
            {posting.match && <MatchPanel match={posting.match} />}
            <TechnologiesPanel
              technologies={posting.technologies}
              notChecked={posting.technologiesNotChecked}
              criterionOn={criterionOn}
            />
          </div>
          <div className="min-w-0 border-t pt-7 xl:col-span-4 xl:border-t-0 xl:border-l xl:pt-0 xl:pl-8">
            <div>
              <PostingText text={posting.postingText} />
            </div>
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
          <div
            key={name}
            aria-hidden="true"
            className="flex flex-col gap-3 border-t pt-6 first:border-t-0"
          >
            <Skeleton className="h-4 w-28" />
            {Array.from({ length: 5 }, (_, i) => (
              <Skeleton key={i} className="h-4 w-full" />
            ))}
          </div>
        ))}
    </div>
  )
}

function Fact({
  label,
  value,
  mono = false,
}: {
  label: string
  value: string
  mono?: boolean
}) {
  return (
    <>
      <div className="flex min-w-0 flex-col gap-0.5">
        <dt className="text-xs text-muted-foreground">{label}</dt>
        <dd
          className={`min-w-0 [overflow-wrap:anywhere] ${mono ? "font-mono text-[13px]" : ""}`}
        >
          {value}
        </dd>
      </div>
    </>
  )
}

function NotFound() {
  return (
    <AppShell>
      <div className="flex max-w-[760px] px-4 lg:px-6">
        <QuietEmpty
          className="w-full"
          titleAs="h1"
          icon={<FileQuestion />}
          title={jobPostingCopy.notFound.title}
          description={jobPostingCopy.notFound.text}
          action={
            <ButtonLink to="/postings">
              {jobPostingCopy.notFound.action}
            </ButtonLink>
          }
        />
      </div>
    </AppShell>
  )
}
