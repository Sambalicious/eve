import { useQuery } from "@tanstack/react-query"
import { useEffect } from "react"
import { FileQuestion, TriangleAlert } from "lucide-react"
import { Link, useLocation, useParams } from "react-router-dom"

import { AppShell } from "@/components/app-shell"
import {
  DocumentBlockedAlert,
  DocumentsViewer,
  howSent,
  statusLine,
  SubmissionEvidence,
} from "@/components/application-record"
import { EligibilityPanel, MatchPanel } from "@/components/posting-evidence"
import {
  applicationCopy,
  applicationName,
  applicationQueryOptions,
  ApplicationStatusBadge,
  failureCopy,
  submissionCopy,
  submissionQueryOptions,
  SubmissionStatusBadge,
  type ApplicationDetail,
  type DocumentKind,
} from "@/entities/application"
import {
  employmentTypeLabel,
  EmployerPageLink,
  jobPostingCopy,
  jobPostingQueryOptions,
  UnverifiedLabels,
} from "@/entities/job-posting"
import { GenerateDocumentsButton } from "@/features/generate-documents"
import { hasErrorCode } from "@/shared/api"
import { formatWatDate, formatWatDateTime } from "@/shared/lib/format-wat"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { Alert, AlertDescription, AlertTitle } from "@/shared/ui/alert"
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

/**
 * Application detail (`/applications/:applicationId`), the parts slice 4
 * supports: header (status, dates, "Career Profile version {n}"), Unverified
 * labels, Eligibility and Match (read from the Job Posting the Application
 * came from), employment type, and Documents with `#resume` / `#cover-letter`.
 * Slice 5 adds the submission status badge, "how it was sent", the status line
 * (queued again, queued for tomorrow, not submitted, declined with its
 * reason) and the Evidence card. Answers and Outcomes need slices 6 to 7.
 *
 * The breadcrumb parent is Documents: the `/applications` history list is
 * not in this slice.
 */
export function ApplicationDetailPage() {
  const { applicationId = "" } = useParams()
  const query = useQuery({
    ...applicationQueryOptions(applicationId),
    retry: (count, error) => !hasErrorCode(error, "not_found") && count < 3,
  })
  const app = query.data
  const name = app ? applicationName(app) : "Application"
  useDocumentTitle(name)

  if (hasErrorCode(query.error, "not_found")) return <NotFound />
  return (
    <AppShell>
      <div className="flex w-full max-w-[1120px] flex-col gap-4 px-4 lg:px-6">
        <Breadcrumb>
          <BreadcrumbList>
            <BreadcrumbItem>
              <BreadcrumbLink render={<Link to="/documents" />}>
                {applicationCopy.documentsPageTitle}
              </BreadcrumbLink>
            </BreadcrumbItem>
            <BreadcrumbSeparator />
            <BreadcrumbItem className="min-w-0">
              <BreadcrumbPage className="truncate">
                {app ? name : "…"}
              </BreadcrumbPage>
            </BreadcrumbItem>
          </BreadcrumbList>
        </Breadcrumb>
        {query.isError ? (
          <LoadErrorAlert onRetry={() => void query.refetch()} />
        ) : app ? (
          <ApplicationRecord app={app} />
        ) : (
          <div className="flex flex-col gap-3" aria-hidden="true">
            <Skeleton className="h-8 w-2/3" />
            <Skeleton className="h-40 w-full" />
          </div>
        )}
      </div>
    </AppShell>
  )
}

function ApplicationRecord({ app }: { app: ApplicationDetail }) {
  const posting = useQuery(jobPostingQueryOptions(app.jobPostingId))
  const submission = useQuery(submissionQueryOptions(app.id)).data
  const sent = submission ? howSent(submission) : null
  const line = submission ? statusLine(app, submission) : null
  const initialTab = useHashTab()
  useFocusHash(app.state === "documents_ready")
  const canGenerate =
    app.state === "prepared" || app.state === "documents_blocked"
  return (
    <>
      <header className="flex flex-col gap-4 border-b pb-6">
        <h1
          tabIndex={-1}
          className="font-display text-[1.75rem] leading-[1.15] font-semibold tracking-[-0.02em] outline-none [overflow-wrap:anywhere] md:text-[2rem]"
        >
          {applicationName(app)}
        </h1>
        <div className="flex flex-wrap items-center gap-x-3 gap-y-1.5 text-sm">
          {submission?.state ? (
            <SubmissionStatusBadge submission={submission} />
          ) : (
            <ApplicationStatusBadge state={app.state} />
          )}
          {app.careerProfileVersion !== null && (
            <span>
              {applicationCopy.profileVersion(app.careerProfileVersion)}
            </span>
          )}
          <span className="text-muted-foreground">
            Created{" "}
            <time dateTime={app.createdAt}>{formatWatDate(app.createdAt)}</time>
          </span>
          <EmployerPageLink href={app.applicationUrl} />
        </div>
        <dl className="grid grid-cols-2 gap-x-6 gap-y-3 text-sm sm:grid-cols-4">
          <div className="flex min-w-0 flex-col gap-0.5">
            <dt className="text-xs text-muted-foreground">
              {jobPostingCopy.requisitionLabel}
            </dt>
            <dd className="min-w-0 font-mono text-[13px] [overflow-wrap:anywhere]">
              {app.requisitionId}
            </dd>
          </div>
          {sent && (
            <div className="flex min-w-0 flex-col gap-0.5">
              <dt className="text-xs text-muted-foreground">
                {submissionCopy.detail.howSentLabel}
              </dt>
              <dd>{sent}</dd>
            </div>
          )}
          {submission?.submittedAt && (
            <div className="flex min-w-0 flex-col gap-0.5">
              <dt className="text-xs text-muted-foreground">
                {submissionCopy.detail.submittedLabel}
              </dt>
              <dd>
                <time dateTime={submission.submittedAt}>
                  {formatWatDateTime(submission.submittedAt)}
                </time>
              </dd>
            </div>
          )}
          {posting.data?.employmentType && (
            <div className="flex min-w-0 flex-col gap-0.5">
              <dt className="text-xs text-muted-foreground">
                {jobPostingCopy.employmentTypeLabel}
              </dt>
              <dd>{employmentTypeLabel[posting.data.employmentType]}</dd>
            </div>
          )}
        </dl>
        {posting.data && posting.data.unverifiedLabels.length > 0 && (
          <UnverifiedLabels labels={posting.data.unverifiedLabels} />
        )}
        {line && <p className="text-sm text-pretty">{line}</p>}
        {submission?.state === "declined" && submission.declinedReason && (
          <div className="text-sm">
            <p className="text-muted-foreground">
              {submissionCopy.detail.yourReason}
            </p>
            <blockquote className="border-l-2 pl-3 whitespace-pre-wrap [overflow-wrap:anywhere]">
              {submission.declinedReason}
            </blockquote>
          </div>
        )}
      </header>
      {submission && <SubmissionEvidence submission={submission} />}
      {app.blocked && (
        <DocumentBlockedAlert
          document={app.blocked.document}
          claim={app.blocked.claim}
        />
      )}
      {app.state === "documents_failed" ? (
        <FailureAlert app={app} />
      ) : (
        canGenerate && (
          <GenerateDocumentsButton
            applicationId={app.id}
            isRetry={app.state !== "prepared"}
          />
        )
      )}
      {app.state === "generating" && (
        <p
          role="status"
          aria-live="polite"
          className="text-sm text-muted-foreground"
        >
          {applicationCopy.writing}
        </p>
      )}
      {app.state === "prepared" && (
        <p className="text-sm text-muted-foreground">
          {applicationCopy.noDocumentsYet}
        </p>
      )}
      <div className="grid gap-x-12 gap-y-7 xl:grid-cols-12">
        <div className="flex min-w-0 flex-col gap-7 xl:col-span-7">
          <DocumentsViewer
            documents={app.documents}
            coverLetterStatus={app.coverLetterStatus}
            initialTab={initialTab}
            name={applicationName(app)}
          />
        </div>
        <div className="flex min-w-0 flex-col gap-7 border-t pt-7 xl:col-span-5 xl:border-t-0 xl:border-l xl:pt-0 xl:pl-8">
          {posting.data?.eligibility && (
            <EligibilityPanel eligibility={posting.data.eligibility} />
          )}
          {posting.data?.match && <MatchPanel match={posting.data.match} />}
        </div>
      </div>
    </>
  )
}

/** C-DOC-20 to C-DOC-29 (C-DOC-27 for an unknown reason), with the action each one names. */
function FailureAlert({ app }: { app: ApplicationDetail }) {
  const copy = failureCopy(app.failure)
  return (
    <Alert>
      <TriangleAlert aria-hidden="true" />
      <AlertTitle className="font-normal [overflow-wrap:anywhere]">
        {copy.line}
      </AlertTitle>
      <AlertDescription className="flex flex-col items-start gap-3 text-pretty [&_p:not(:last-child)]:mb-0">
        {copy.detail && <p>{copy.detail}</p>}
        {copy.action.kind === "generate" && (
          <GenerateDocumentsButton applicationId={app.id} isRetry />
        )}
        {copy.action.kind === "link" && (
          <ButtonLink to={copy.action.to} variant="outline">
            {copy.action.label}
          </ButtonLink>
        )}
      </AlertDescription>
    </Alert>
  )
}

function useHashTab(): DocumentKind {
  const { hash } = useLocation()
  return hash === "#cover-letter" ? "cover_letter" : "resume"
}

/** With `#resume` or `#cover-letter`, scroll to that section and focus its heading (design-spec Accessibility). */
function useFocusHash(isReady: boolean) {
  const { hash } = useLocation()
  useEffect(() => {
    if (!isReady || (hash !== "#resume" && hash !== "#cover-letter")) return
    const heading = document.getElementById(hash.slice(1))
    heading?.scrollIntoView?.({ block: "start" })
    heading?.focus()
  }, [hash, isReady])
}

function NotFound() {
  return (
    <AppShell>
      <div className="flex max-w-[760px] px-4 lg:px-6">
        <QuietEmpty
          className="w-full"
          titleAs="h1"
          icon={<FileQuestion />}
          title={applicationCopy.notFound.title}
          description={applicationCopy.notFound.text}
          action={<ButtonLink to="/documents">Back to Documents</ButtonLink>}
        />
      </div>
    </AppShell>
  )
}
