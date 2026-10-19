import { useQuery } from "@tanstack/react-query"
import { CircleAlert } from "lucide-react"

import { AppShell } from "@/components/app-shell"
import { SetupChecklist, useSetupItems } from "@/components/setup-checklist"
import { aiProviderCopy, aiProviderQueryOptions } from "@/entities/ai-provider"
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
 * Home (`/dashboard`). This build has the C-AI-1 alert and the setup checklist
 * only; Home's status, cap and spend cards come with later slices. Until then,
 * a finished checklist leaves C-HOME-2, which the design reserves for exactly
 * this build.
 */
export function DashboardPage() {
  useDocumentTitle(HOME_TITLE)
  const setup = useSetupItems()
  const aiProvider = useQuery(aiProviderQueryOptions())
  const isSetupDone = setup.items?.every((item) => item.state === "done") ?? false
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
          <p className="text-sm text-muted-foreground">{SETUP_DONE}</p>
        ) : setup.items ? (
          <SetupChecklist items={setup.items} />
        ) : (
          <Skeleton aria-hidden="true" className="h-40 w-full" />
        )}
      </div>
    </AppShell>
  )
}
