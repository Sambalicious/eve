import { Minus } from "lucide-react"

import { applicationName, SubmissionStatusBadge, submissionCopy, type SampleRow } from "@/entities/application"
import { Badge } from "@/shared/ui/badge"
import { ButtonLink } from "@/shared/ui/button-link"

const g = submissionCopy.gate
const sc = submissionCopy.sample

/** One tab's sample rows: role and company, requisition ID, status, and why a sample doesn't count. */
export function SampleList({ tab, rows, countingSamples }: { tab: "awaiting" | "approved" | "rejected"; rows: SampleRow[]; countingSamples: number }) {
  if (rows.length === 0) return <p className="text-sm text-muted-foreground">{tab === "rejected" ? g.emptyTab.rejected : tab === "approved" ? g.emptyTab.approved : g.empty.title}</p>
  return (
    <ul className="flex flex-col divide-y rounded-xl border">
      {rows.map(({ application, submission }) => {
        const doesntCount = tab === "approved" && submission.sample?.counts === false
        const markedNotSubmitted = submission.state === "not_submitted"
        return (
          <li key={application.id} className="flex flex-col gap-2 p-4 sm:flex-row sm:items-start sm:justify-between">
            <div className="flex min-w-0 flex-col gap-1">
              <span className="font-medium [overflow-wrap:anywhere]">{applicationName(application)}</span>
              <span className="font-mono text-[13px] text-muted-foreground [overflow-wrap:anywhere]">{application.requisitionId}</span>
              {tab === "approved" && (
                <div className="flex flex-wrap items-center gap-2">
                  <SubmissionStatusBadge submission={submission} />
                  {doesntCount && (
                    <Badge variant="outline">
                      <Minus aria-hidden="true" />
                      {submissionCopy.status.doesntCount}
                    </Badge>
                  )}
                </div>
              )}
              {doesntCount && (
                <p className="text-sm text-muted-foreground">
                  {markedNotSubmitted ? sc.markedNotSubmittedLine(application.updatedAt) : sc.doesntCount(countingSamples)}
                </p>
              )}
              {tab === "rejected" && submission.sample?.rejectReason && (
                <p className="text-sm [overflow-wrap:anywhere]">
                  <span className="text-muted-foreground">{sc.rejectReasonLabel}</span> {submission.sample.rejectReason}
                </p>
              )}
            </div>
            <ButtonLink to={`/activation/${application.id}`} variant={tab === "awaiting" ? "default" : "outline"} size="sm" aria-label={`${g.reviewSample}, ${applicationName(application)}`}>
              {g.reviewSample}
            </ButtonLink>
          </li>
        )
      })}
    </ul>
  )
}
