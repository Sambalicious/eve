import { useQuery } from "@tanstack/react-query"
import { CalendarClock, CircleAlert } from "lucide-react"
import { Link } from "react-router-dom"

import { AppShell } from "@/components/app-shell"
import { SetupChecklist, useSetupItems } from "@/components/setup-checklist"
import { aiProviderCopy, aiProviderQueryOptions } from "@/entities/ai-provider"
import { jobSourceCopy, jobSourcesQueryOptions } from "@/entities/job-source"
import { AddJobLink } from "@/features/paste-job-link"
import { Alert, AlertTitle } from "@/shared/ui/alert"
import { ButtonLink } from "@/shared/ui/button-link"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { SectionNote, SectionStack } from "@/shared/ui/section"
import { Skeleton } from "@/shared/ui/skeleton"

/** C-HOME-1 and C-HOME-2. */
const HOME_TITLE = "Home"
const HOME_DESCRIPTION = "What needs you, and what was sent today."
const SETUP_DONE = "Setup is done. Nothing needs you right now."

/**
 * Home (`/dashboard`). This build has the C-AI-1 alert, the setup checklist,
 * the discovery line (C-SRC-8 or "Next discovery: 08:00 WAT") and Add a job
 * link. The automation status, cap and spend cards come with later slices, so
 * the discovery line stands alone until then, and a finished checklist still
 * leaves C-HOME-2, which the design reserves for this build.
 */
export function DashboardPage() {
  useDocumentTitle(HOME_TITLE)
  const setup = useSetupItems()
  const aiProvider = useQuery(aiProviderQueryOptions())
  const sources = useQuery(jobSourcesQueryOptions())
  const isSetupDone =
    setup.items?.every((item) => item.state === "done") ?? false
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
            <SectionNote className="text-muted-foreground">
              {SETUP_DONE}
            </SectionNote>
          ) : setup.items ? (
            <SetupChecklist items={setup.items} />
          ) : (
            <Skeleton aria-hidden="true" className="h-56 w-full" />
          )}
          {sources.data && (
            <DiscoveryLine isOn={sources.data.scheduledDiscoveryOn} />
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
