import { useQuery } from "@tanstack/react-query"
import { CalendarClock, CircleAlert } from "lucide-react"
import { Link } from "react-router-dom"

import { AppShell } from "@/components/app-shell"
import { SetupChecklist, useSetupItems } from "@/components/setup-checklist"
import { AutomationStatusCard, NeedsYouList, TodaysCapCard } from "@/components/submission-overview"
import { submissionListQueryOptions, submissionStatusQueryOptions, useSamples } from "@/entities/application"
import { aiProviderCopy, aiProviderQueryOptions } from "@/entities/ai-provider"
import { jobSourceCopy, jobSourcesQueryOptions } from "@/entities/job-source"
import { AddJobLink } from "@/features/paste-job-link"
import { Alert, AlertTitle } from "@/shared/ui/alert"
import { ButtonLink } from "@/shared/ui/button-link"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { Skeleton } from "@/shared/ui/skeleton"

/** C-HOME-1 and C-HOME-2. */
const HOME_TITLE = "Home"
const HOME_DESCRIPTION = "What needs you, and what was sent today."
const SETUP_DONE = "Setup is done. Nothing needs you right now."

/**
 * Home (`/dashboard`). This build has the C-AI-1 alert, the setup checklist,
 * the Automation status card (with the discovery line, C-SRC-8 or "Next
 * discovery: 08:00 WAT"), Today's cap card, the Needs you list and Add a job
 * link. The spend card comes with slice 7.
 */
export function DashboardPage() {
  useDocumentTitle(HOME_TITLE)
  const setup = useSetupItems()
  const aiProvider = useQuery(aiProviderQueryOptions())
  const sources = useQuery(jobSourcesQueryOptions())
  const status = useQuery(submissionStatusQueryOptions())
  const attention = useQuery(submissionListQueryOptions("attention"))
  const samples = useSamples()
  const isSetupDone = setup.items?.every((item) => item.state === "done") ?? false
  const count = (state: "blocked" | "uncertain") => attention.data?.filter((row) => row.submission.state === state).length ?? 0
  const nothingNeedsYou = count("blocked") + count("uncertain") + samples.awaiting.length === 0
  return (
    <AppShell title={HOME_TITLE} description={HOME_DESCRIPTION}>
      <div className="flex flex-col gap-4 px-4 lg:px-6">
        {aiProvider.data && aiProvider.data.approval === null && (
          <Alert role="note">
            <CircleAlert aria-hidden="true" />
            <AlertTitle className="font-normal">{aiProviderCopy.homeAlert}</AlertTitle>
            {/* In the flow below the text, not AlertAction's absolute corner, which squeezed the text at 360px. */}
            <div className="col-start-2 mt-2">
              <ButtonLink size="sm" variant="outline" to="/privacy#ai-provider">
                {aiProviderCopy.reviewAndApprove}
              </ButtonLink>
            </div>
          </Alert>
        )}
        {setup.isError ? (
          <LoadErrorAlert onRetry={setup.retry} />
        ) : isSetupDone ? (
          // OPEN[designer] FE5-9: C-HOME-2 is for a build without the status, cap and spend cards; this one lacks only
          // the spend card. Kept, but only while nothing needs the Candidate, so it never contradicts Needs you.
          nothingNeedsYou && <p className="text-sm text-muted-foreground">{SETUP_DONE}</p>
        ) : setup.items ? (
          <SetupChecklist items={setup.items} />
        ) : (
          <Skeleton aria-hidden="true" className="h-40 w-full" />
        )}
        {status.data ? (
          <div className="grid gap-4 @3xl/main:grid-cols-3">
            <AutomationStatusCard status={status.data}>
              {sources.data && <DiscoveryLine isOn={sources.data.scheduledDiscoveryOn} />}
            </AutomationStatusCard>
            <TodaysCapCard status={status.data} />
            <NeedsYouList samples={status.data.gatePassedAt ? null : samples.awaiting.length} blocked={count("blocked")} uncertain={count("uncertain")} />
          </div>
        ) : (
          sources.data && <DiscoveryLine isOn={sources.data.scheduledDiscoveryOn} />
        )}
        <div className="max-w-xl">
          <AddJobLink />
        </div>
      </div>
    </AppShell>
  )
}

/** C-SRC-8 with "Review the list" while the employer list waits; "Next discovery: 08:00 WAT" once approved. */
function DiscoveryLine({ isOn }: { isOn: boolean }) {
  return (
    <p className="flex items-start gap-2 text-sm">
      <CalendarClock aria-hidden="true" className="mt-0.5 size-4 shrink-0 text-muted-foreground" />
      {isOn ? (
        <span>{jobSourceCopy.nextDiscovery}</span>
      ) : (
        <span>
          {jobSourceCopy.discoveryOff}{" "}
          <Link to="/sources#employer-list" className="underline underline-offset-4">
            {jobSourceCopy.reviewTheList}
          </Link>
        </span>
      )}
    </p>
  )
}
