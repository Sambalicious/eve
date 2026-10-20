import { useQuery } from "@tanstack/react-query"
import { Info } from "lucide-react"
import { Link, useParams } from "react-router-dom"

import { AppShell } from "@/components/app-shell"
import { DocumentsViewer } from "@/components/application-record"
import { EligibilityPanel, MatchPanel } from "@/components/posting-evidence"
import {
  applicationCopy,
  applicationName,
  applicationQueryOptions,
  ApplicationStatusBadge,
  submissionCopy,
  submissionQueryOptions,
  SubmissionStatusBadge,
} from "@/entities/application"
import { EmployerPageLink, jobPostingCopy, jobPostingQueryOptions, UnverifiedLabels } from "@/entities/job-posting"
import { sampleOutcome, SampleActionBar, SampleOutcomeAlert, useReviewSample } from "@/features/review-sample"
import { hasErrorCode } from "@/shared/api"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { Breadcrumb, BreadcrumbItem, BreadcrumbLink, BreadcrumbList, BreadcrumbPage, BreadcrumbSeparator } from "@/shared/ui/breadcrumb"
import { Card, CardContent, CardHeader, CardTitle } from "@/shared/ui/card"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { Skeleton } from "@/shared/ui/skeleton"

const g = submissionCopy.gate
const sc = submissionCopy.sample

/**
 * Sample review (`/activation/:applicationId`, F2 step 3): everything that will
 * be sent. Header (role, company, requisition ID, Application System, status,
 * "Career Profile version {n}"), the action bar, the Job Posting, Eligibility,
 * Match, the Documents viewer and the form answers. After a result the action
 * bar is replaced by the result.
 */
export function SampleReviewPage() {
  const { applicationId = "" } = useParams()
  const notFoundRetry = (count: number, error: unknown) => !hasErrorCode(error, "not_found") && count < 3
  const app = useQuery({ ...applicationQueryOptions(applicationId), retry: notFoundRetry })
  const submission = useQuery({ ...submissionQueryOptions(applicationId), retry: notFoundRetry })
  const posting = useQuery({ ...jobPostingQueryOptions(app.data?.jobPostingId ?? ""), enabled: app.data !== undefined })
  const review = useReviewSample(applicationId)
  const name = app.data ? applicationName(app.data) : g.reviewSample
  useDocumentTitle(name)

  const company = app.data?.company ?? app.data?.requisitionId ?? ""
  const sample = submission.data?.sample
  const isAwaiting = sample?.state === "awaiting_review" && (!review.result || review.result.result === "not_submitted")
  const violated = posting.data?.eligibility?.rules.find((r) => r.result === "violated")
  const outcome =
    review.result && app.data
      ? sampleOutcome(review.result, {
          company,
          requisitionId: app.data.requisitionId,
          violatedRule: violated ? jobPostingCopy.ruleLabel[violated.rule] : null,
          submission: submission.data,
        })
      : null

  return (
    <AppShell>
      <div className="mx-auto flex w-full max-w-[1280px] flex-col gap-4 px-4 lg:px-6">
        <Breadcrumb>
          <BreadcrumbList>
            <BreadcrumbItem>
              <BreadcrumbLink render={<Link to="/activation" />}>{g.title}</BreadcrumbLink>
            </BreadcrumbItem>
            <BreadcrumbSeparator />
            <BreadcrumbItem className="min-w-0">
              <BreadcrumbPage className="truncate">{app.data ? name : "…"}</BreadcrumbPage>
            </BreadcrumbItem>
          </BreadcrumbList>
        </Breadcrumb>
        {hasErrorCode(app.error, "not_found") ? (
          <p>{applicationCopy.notFound.text}</p>
        ) : app.isError || submission.isError ? (
          <LoadErrorAlert onRetry={() => void Promise.all([app.refetch(), submission.refetch()])} />
        ) : !app.data || !submission.data ? (
          <Skeleton aria-hidden="true" className="h-56 w-full" />
        ) : (
          <>
            <header className="flex flex-col gap-2">
              <h1 tabIndex={-1} className="text-2xl font-bold tracking-tight [overflow-wrap:anywhere]">
                {name}
              </h1>
              <div className="flex flex-wrap items-center gap-x-3 gap-y-1 text-sm">
                {submission.data.state ? <SubmissionStatusBadge submission={submission.data} /> : <ApplicationStatusBadge state={app.data.state} />}
                {app.data.careerProfileVersion !== null && <span>{applicationCopy.profileVersion(app.data.careerProfileVersion)}</span>}
                <EmployerPageLink href={app.data.applicationUrl} />
              </div>
              <dl className="grid grid-cols-[auto_1fr] gap-x-4 gap-y-1 text-sm sm:max-w-xl">
                <dt className="text-muted-foreground">{jobPostingCopy.requisitionLabel}</dt>
                <dd className="min-w-0 font-mono text-[13px] [overflow-wrap:anywhere]">{app.data.requisitionId}</dd>
                {posting.data && (
                  <>
                    <dt className="text-muted-foreground">{jobPostingCopy.applicationSystemLabel}</dt>
                    <dd>{posting.data.applicationSystem}</dd>
                  </>
                )}
              </dl>
              {posting.data && posting.data.unverifiedLabels.length > 0 && <UnverifiedLabels labels={posting.data.unverifiedLabels} />}
            </header>
            {outcome && <SampleOutcomeAlert key={review.attempt} outcome={outcome} />}
            {isAwaiting && <SampleActionBar review={review} company={company} />}
            {sample?.state === "rejected" && sample.rejectReason && (
              <p className="text-sm [overflow-wrap:anywhere]">
                <span className="text-muted-foreground">{sc.rejectReasonLabel}</span> {sample.rejectReason}
              </p>
            )}
            <div className="grid gap-4 xl:grid-cols-12">
              <div className="flex min-w-0 flex-col gap-4 xl:col-span-7">
                <DocumentsViewer documents={app.data.documents} coverLetterStatus={app.data.coverLetterStatus} initialTab="resume" name={name} />
                <Card>
                  <CardHeader>
                    <CardTitle>
                      <h2 id="answers" className="text-lg font-semibold">{sc.formAnswers}</h2>
                    </CardTitle>
                  </CardHeader>
                  <CardContent>
                    <p className="flex items-start gap-2 text-sm text-muted-foreground">
                      <Info aria-hidden="true" className="mt-0.5 size-4 shrink-0" />
                      {sc.formAnswersUnavailable}
                    </p>
                  </CardContent>
                </Card>
              </div>
              <div className="flex min-w-0 flex-col gap-4 xl:col-span-5">
                {posting.data?.eligibility && <EligibilityPanel eligibility={posting.data.eligibility} />}
                {posting.data?.match && <MatchPanel match={posting.data.match} />}
              </div>
            </div>
          </>
        )}
      </div>
    </AppShell>
  )
}
