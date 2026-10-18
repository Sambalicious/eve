import { useQuery } from "@tanstack/react-query"

import { AppShell } from "@/components/app-shell"
import { candidateSettingsQueryOptions } from "@/entities/candidate-settings"
import { WorkAuthorizationForm } from "@/features/edit-candidate-settings"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { Skeleton } from "@/shared/ui/skeleton"

/**
 * Settings (`/settings`). Slice 2 builds the work authorization field (AC 1.5).
 * Location, hours, Gmail and monthly cost have no contract yet and arrive with
 * their slices.
 */
export function SettingsPage() {
  useDocumentTitle("Settings")
  const settings = useQuery(candidateSettingsQueryOptions())
  return (
    <AppShell title="Settings">
      <div className="mx-auto flex w-full max-w-[960px] flex-col gap-6 px-4 lg:px-6">
        {settings.isError ? (
          <LoadErrorAlert onRetry={() => void settings.refetch()} />
        ) : settings.data ? (
          <WorkAuthorizationForm workAuthorization={settings.data.workAuthorization} />
        ) : (
          <Skeleton aria-hidden="true" className="h-48 w-full" />
        )}
      </div>
    </AppShell>
  )
}
