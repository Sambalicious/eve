import { useState } from "react"
import { useQuery } from "@tanstack/react-query"
import { CalendarClock } from "lucide-react"
import { Link, Navigate } from "react-router-dom"

import { AppShell } from "@/components/app-shell"
import { ImproveResults } from "@/components/improve-results"
import { PasteResultCard } from "@/components/paste-result-card"
import { RecentApplications } from "@/components/recent-applications"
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
import { aiProviderQueryOptions } from "@/entities/ai-provider"
import { careerProfileQueryOptions } from "@/entities/career-profile"
import { homeCopy, type WaitingReason } from "@/entities/job-posting"
import { isAdvancedOn, useViewer } from "@/entities/viewer"
import { automationCopy, automationStateQueryOptions } from "@/entities/automation-state"
import { jobSourceCopy, jobSourcesQueryOptions } from "@/entities/job-source"
import { AccessRequestAlert, notificationStatusQueryOptions, NotifyFailureAlert } from "@/entities/notification"
import { HomePasteBox } from "@/features/paste-job-link"
import { ButtonLink } from "@/shared/ui/button-link"
import { HomeNeedsYou } from "./home-needs-you"
import { HomePauseBanner } from "./pause-banner"
import { SimplerNote } from "./simpler-note"
import { formatWatDate } from "@/shared/lib/format-wat"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { Section, SectionNote, SectionStack } from "@/shared/ui/section"
import { SetupChecklistSkeleton, StatusCardsSkeleton } from "@/components/page-skeletons"

const SETUP_DONE = "Setup is done. Nothing needs you right now."

/**
 * Home (`/dashboard`, R1): the paste box leads, the pasted job's result shows in place, then Recent applications
 * and Improve your results. The automation cards and the setup checklist show only with Advanced on; the pause
 * banner and Needs you show whatever the switch says. A Candidate with no resume at all goes to Upload.
 */
export function DashboardPage() {
  useDocumentTitle(homeCopy.title)
  const viewer = useViewer()
  const advanced = isAdvancedOn(viewer)
  const profile = useQuery(careerProfileQueryOptions())
  const provider = useQuery(aiProviderQueryOptions())
  const [pasted, setPasted] = useState<{ postingId: string; waitingReason: WaitingReason | null } | null>(null)
  const canPaste = profile.data?.inUse != null && provider.data?.approval != null
  const setup = useSetupItems()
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
  // AC-2.1: nothing uploaded yet means the Upload screen (a user with Advanced on is an existing user and stays). A draft or a drafting resume keeps Home, with the link back.
  if (!advanced && profile.data && !profile.data.inUse && !profile.data.draft && !profile.data.drafting) return <Navigate to="/welcome" replace />
  return (
    <AppShell title={homeCopy.title} description={homeCopy.description}>
      <div className="flex max-w-[760px] flex-col gap-7 px-4 lg:px-6">
        <HomePauseBanner />
        {viewer.simplerNoteDue && !advanced && <SimplerNote />}
        {/* With Advanced on these sit under the Automation status card, as they always did. */}
        {!advanced && notifyFailure && <NotifyFailureAlert failure={notifyFailure} />}
        {!advanced && accessRequests && <AccessRequestAlert counts={accessRequests} />}
        {!advanced && <HomeNeedsYou />}
        <SectionStack>
          <Section title={homeCopy.paste.heading}>
            {profile.isPending || provider.isPending ? (
              <div className="h-10" aria-hidden="true" />
            ) : canPaste ? (
              <div className="flex flex-col gap-5">
                <HomePasteBox filled={pasted === null} onPasted={(job) => setPasted({ postingId: job.postingId, waitingReason: job.waitingReason })} />
                {pasted && <PasteResultCard key={pasted.postingId} postingId={pasted.postingId} waitingReason={pasted.waitingReason} />}
              </div>
            ) : (
              <p className="flex flex-wrap items-center gap-x-3 gap-y-2 text-sm">
                <span>{homeCopy.paste.noProfile}</span>
                <ButtonLink size="sm" variant="outline" to="/welcome">
                  {homeCopy.paste.noProfileLink}
                </ButtonLink>
              </p>
            )}
          </Section>
          <RecentApplications />
          {!viewer.improveListDismissed && <ImproveResults />}
          {advanced && (
            <>
              {setup.isError ? (
                <LoadErrorAlert onRetry={setup.retry} />
              ) : isSetupDone ? (
                nothingNeedsYou && <SectionNote className="text-muted-foreground">{SETUP_DONE}</SectionNote>
              ) : setup.items ? (
                <SetupChecklist items={setup.items} />
              ) : (
                <SetupChecklistSkeleton />
              )}
              {status.data ? (
                <div className="flex flex-col gap-4">
                  <AutomationStatusCard status={status.data} costPause={costPause}>
                    {sources.data && <DiscoveryLine isOn={sources.data.scheduledDiscoveryOn} />}
                  </AutomationStatusCard>
                  {viewer.advancedLocked && <p className="text-[0.8125rem] text-muted-foreground">{homeCopy.automationLocked}</p>}
                  {notifyFailure && <NotifyFailureAlert failure={notifyFailure} />}
                  {accessRequests && <AccessRequestAlert counts={accessRequests} />}
                  <TodaysCapCard status={status.data} />
                  {automation && <SpendCard spend={automation.spend} />}
                  <NeedsYouList samples={status.data.gatePassedAt ? null : awaitingSamples} blocked={blocked} uncertain={uncertain} />
                </div>
              ) : status.isPending ? (
                <StatusCardsSkeleton />
              ) : (
                <>
                  {sources.data && <DiscoveryLine isOn={sources.data.scheduledDiscoveryOn} />}
                  {notifyFailure && <NotifyFailureAlert failure={notifyFailure} />}
                  {accessRequests && <AccessRequestAlert counts={accessRequests} />}
                </>
              )}
            </>
          )}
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
            to="/find-jobs#employer-list"
            className="text-foreground underline underline-offset-4"
          >
            {jobSourceCopy.reviewTheList}
          </Link>
        </span>
      )}
    </p>
  )
}
