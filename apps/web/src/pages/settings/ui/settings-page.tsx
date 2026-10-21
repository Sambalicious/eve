import { useQuery } from "@tanstack/react-query"

import { AppShell } from "@/components/app-shell"
import { MonthlyCostSection } from "@/components/spend-breakdown"
import { candidateSettingsQueryOptions, contactQueryOptions } from "@/entities/candidate-settings"
import { ContactDetailsForm } from "@/features/edit-contact-details"
import { WorkAuthorizationForm } from "@/features/edit-candidate-settings"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { useScrollToHash } from "@/shared/lib/use-scroll-to-hash"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { Skeleton } from "@/shared/ui/skeleton"

/**
 * Settings (`/settings`): work authorization (slice 2, AC 1.5) and contact
 * details (slice 4, `#contact`) and Monthly cost (slice 7, `#cost`). Location
 * and hours have no contract yet and arrive with their slices.
 */
export function SettingsPage() {
  useDocumentTitle("Settings")
  const settings = useQuery(candidateSettingsQueryOptions())
  const contact = useQuery(contactQueryOptions())
  useScrollToHash(settings.isSuccess && contact.isSuccess)
  return (
    <AppShell title="Settings">
      <div className="flex w-full max-w-[960px] flex-col gap-7 px-4 lg:px-6">
        {settings.isError || contact.isError ? (
          <LoadErrorAlert
            onRetry={() => {
              if (settings.isError) void settings.refetch()
              if (contact.isError) void contact.refetch()
            }}
          />
        ) : settings.data && contact.data ? (
          <>
            <WorkAuthorizationForm workAuthorization={settings.data.workAuthorization} />
            <ContactDetailsForm contact={contact.data} />
            <MonthlyCostSection />
          </>
        ) : (
          <Skeleton aria-hidden="true" className="h-48 w-full" />
        )}
      </div>
    </AppShell>
  )
}
