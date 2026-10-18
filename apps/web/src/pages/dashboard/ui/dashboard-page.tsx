import { useQuery } from "@tanstack/react-query"
import { CircleAlert } from "lucide-react"
import { Link } from "react-router-dom"

import { AppShell } from "@/components/app-shell"
import { SetupChecklist, useSetupItems } from "@/components/setup-checklist"
import { aiProviderCopy, aiProviderQueryOptions } from "@/entities/ai-provider"
import { Alert, AlertTitle } from "@/shared/ui/alert"
import { Button } from "@/shared/ui/button"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { Skeleton } from "@/shared/ui/skeleton"

/**
 * Home. Slice 2 adds the setup checklist and the C-AI-1 alert. The page title
 * stays "Dashboard" until the Home slice replaces this placeholder with the
 * design's "Home" content.
 */
export function DashboardPage() {
  const setup = useSetupItems()
  const aiProvider = useQuery(aiProviderQueryOptions())
  return (
    <AppShell title="Dashboard" description="Applications, blockers, and today's submissions.">
      <div className="flex flex-col gap-4 px-4 lg:px-6">
        {aiProvider.data && aiProvider.data.approval === null && (
          <Alert role="note">
            <CircleAlert aria-hidden="true" />
            <AlertTitle className="font-normal">{aiProviderCopy.homeAlert}</AlertTitle>
            {/* In the flow below the text, not AlertAction's absolute corner, which squeezed the text at 360px. */}
            <div className="col-start-2 mt-2">
              <Button size="sm" variant="outline" render={<Link to="/privacy#ai-provider" />}>
                {aiProviderCopy.reviewAndApprove}
              </Button>
            </div>
          </Alert>
        )}
        {setup.isError ? (
          <LoadErrorAlert onRetry={setup.retry} />
        ) : setup.items ? (
          <SetupChecklist items={setup.items} />
        ) : (
          <Skeleton aria-hidden="true" className="h-40 w-full" />
        )}
      </div>
    </AppShell>
  )
}
