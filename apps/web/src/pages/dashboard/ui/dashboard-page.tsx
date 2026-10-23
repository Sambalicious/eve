import { useQuery } from "@tanstack/react-query"
import { CalendarClock, CircleAlert } from "lucide-react"
import { Link } from "react-router-dom"

import { AppShell } from "@/components/app-shell"
import { SetupChecklist, useSetupItems } from "@/components/setup-checklist"
import { SpendCard } from "@/components/spend-breakdown"
import {
  AutomationStatusCard,
  NeedsYouList,
  TodaysCapCard,
} from "@/components/submission-overview"
import {
  submissionStatusQueryOptions,
  submissionSummaryQueryOptions,
} from "@/entities/application"
import { aiProviderCopy, aiProviderQueryOptions } from "@/entities/ai-provider"
import { automationCopy, automationStateQueryOptions } from "@/entities/automation-state"
import { jobSourceCopy, jobSourcesQueryOptions } from "@/entities/job-source"
import { AccessRequestAlert, notificationStatusQueryOptions, NotifyFailureAlert } from "@/entities/notification"
import { AddJobLink } from "@/features/paste-job-link"
import { Alert, AlertTitle } from "@/shared/ui/alert"
import { ButtonLink } from "@/shared/ui/button-link"
import { formatWatDate } from "@/shared/lib/format-wat"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { SectionNote, SectionStack } from "@/shared/ui/section"
import { SetupChecklistSkeleton, StatusCardsSkeleton } from "@/components/page-skeletons"

/** C-HOME-1 and C-HOME-2. */
const HOME_TITLE = "Home"
const HOME_DESCRIPTION = "What needs you, and what was sent today."
const SETUP_DONE = "Setup is done. Nothing needs you right now."

/**
 * Home (`/dashboard`). This build has the C-AI-1 alert, the setup checklist,
 * the Automation status card (with the discovery line, C-SRC-8 or "Next
 * discovery: 08:00 WAT") and the C-NOTIFY-1 send-failure alert under it,
 * Today's cap card, the Spend card (slice 7), the Needs you list and Add a
 * job link. The status card reads "Paused for cost" with C-COST-4 during the
 * cost pause.
 */
export function DashboardPage() {
  useDocumentTitle(HOME_TITLE)
  const setup = useSetupItems()
  const aiProvider = useQuery(aiProviderQueryOptions())
  const sources = useQuery(jobSourcesQueryOptions())
  const status = useQuery(submissionStatusQueryOptions())
  const summary = useQuery(submissionSummaryQueryOptions())
  // A failed controls read hides the Spend card and the cost line; the banner says nothing either.
  const automation = useQuery(automationStateQueryOptions()).data
  const costPause = automation?.costPause
    ? { title: automationCopy.cost.pausedForCost, line: automationCopy.cost.resumesLine(formatWatDate(automation.costPause.resumesAt)) }
    : null
  // A failed status read only hides C-NOTIFY-1; the rest of Home doesn't depend on it.
  const notificationStatus = useQuery(notificationStatusQueryOptions()).data
  const notifyFailure = notificationStatus?.latestFailure ?? null
  // EPIC-0003: unsent access requests, beside C-NOTIFY-1 (OQ7: every signed-in session until EPIC-0002).
  const accessRequests = notificationStatus?.accessRequests ?? null
  const isSetupDone =
    setup.items?.every((item) => item.state === "done") ?? false
  const blocked = summary.data ? summary.data.blocked + summary.data.held : 0
  const uncertain = summary.data?.uncertain ?? 0
  const awaitingSamples = summary.data?.samples.awaitingReview ?? 0
  // C-HOME-2 rule: only when samples awaiting review, Blocked and Uncertain are all zero and no C-NOTIFY-1 alert.
  // Unknown counts are not zero.
  const nothingNeedsYou =
    summary.data !== undefined && blocked + uncertain + awaitingSamples === 0 && notifyFailure === null
  return (
    <AppShell title={HOME_TITLE} description={HOME_DESCRIPTION}>
      <div className="flex max-w-[760px] flex-col gap-7 px-4 lg:px-6">
        {aiProvider.data && aiProvider.data.approval === null && (
          <Alert role="note">
            <CircleAlert aria-hidden="true" />
            <AlertTitle className="font-normal">
              {aiProviderCopy.homeAlert}
            </AlertTitle>
            {/* In the flow below the text, not AlertAction's absolute corner, which squeezed the text at 360px. */}
            <div className="col-start-2 mt-2">
              <ButtonLink size="sm" variant="outline" to="/privacy#ai-provider">
                {aiProviderCopy.reviewAndApprove}
              </ButtonLink>
            </div>
          </Alert>
        )}
        <SectionStack>
          {setup.isError ? (
            <LoadErrorAlert onRetry={setup.retry} />
          ) : isSetupDone ? (
            nothingNeedsYou && (
              <SectionNote className="text-muted-foreground">
                {SETUP_DONE}
              </SectionNote>
            )
          ) : setup.items ? (
            <SetupChecklist items={setup.items} />
          ) : (
            <SetupChecklistSkeleton />
          )}
          {status.data ? (
            // CRI-01: stacked. Three columns of about 240px in the 760px column were cramped, and C-NOTIFY-1 sits
            // directly under the Automation status card.
            <div className="flex flex-col gap-4">
              <AutomationStatusCard status={status.data} costPause={costPause}>
                {sources.data && (
                  <DiscoveryLine isOn={sources.data.scheduledDiscoveryOn} />
                )}
              </AutomationStatusCard>
              {notifyFailure && <NotifyFailureAlert failure={notifyFailure} />}
              {accessRequests && <AccessRequestAlert counts={accessRequests} />}
              <TodaysCapCard status={status.data} />
              {automation && <SpendCard spend={automation.spend} />}
              <NeedsYouList
                samples={status.data.gatePassedAt ? null : awaitingSamples}
                blocked={blocked}
                uncertain={uncertain}
              />
            </div>
          ) : status.isPending ? (
            <StatusCardsSkeleton />
          ) : (
            <>
              {sources.data && (
                <DiscoveryLine isOn={sources.data.scheduledDiscoveryOn} />
              )}
              {notifyFailure && <NotifyFailureAlert failure={notifyFailure} />}
              {accessRequests && <AccessRequestAlert counts={accessRequests} />}
            </>
          )}
          <AddJobLink />
        </SectionStack>
      </div>
    </AppShell>
  )
}

/** C-SRC-8 with "Review the list" while the employer list waits; "Next discovery: 08:00 WAT" once approved. */
function DiscoveryLine({ isOn }: { isOn: boolean }) {
  return (
    <p className="flex items-start gap-2 text-[0.8125rem] text-muted-foreground">
      <CalendarClock aria-hidden="true" className="mt-0.5 size-3.5 shrink-0" />
      {isOn ? (
        <span>{jobSourceCopy.nextDiscovery}</span>
      ) : (
        <span>
          {jobSourceCopy.discoveryOff}{" "}
          <Link
            to="/sources#employer-list"
            className="text-foreground underline underline-offset-4"
          >
            {jobSourceCopy.reviewTheList}
          </Link>
        </span>
      )}
    </p>
  )
}
