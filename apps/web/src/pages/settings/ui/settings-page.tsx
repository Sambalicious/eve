import { useQuery } from "@tanstack/react-query"

import { AppShell } from "@/components/app-shell"
import { MonthlyCostSection } from "@/components/spend-breakdown"
import { candidateSettingsQueryOptions, contactQueryOptions, jobCriteriaQueryOptions } from "@/entities/candidate-settings"
import { ContactDetailsForm } from "@/features/edit-contact-details"
import { WorkAuthorizationForm } from "@/features/edit-candidate-settings"
import { JobCriteriaForm } from "@/features/edit-job-criteria"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { useScrollToHash } from "@/shared/lib/use-scroll-to-hash"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { SettingsSkeleton } from "@/components/page-skeletons"

/**
 * Settings (`/settings`): work authorization (slice 2, AC 1.5), Job criteria
 * (EPIC-0004, `#job-criteria`), contact details (slice 4, `#contact`) and
 * Monthly cost (slice 7, `#cost`). Location and hours have no contract yet.
 */
export function SettingsPage() {
  useDocumentTitle("Settings")
  const settings = useQuery(candidateSettingsQueryOptions())
  const contact = useQuery(contactQueryOptions())
  const criteria = useQuery(jobCriteriaQueryOptions())
  useScrollToHash(settings.isSuccess && contact.isSuccess && criteria.isSuccess)
  return (
    <AppShell title="Settings">
      <div className="flex w-full max-w-[960px] flex-col gap-7 px-4 lg:px-6">
        {settings.isError || contact.isError || criteria.isError ? (
          <LoadErrorAlert
            onRetry={() => {
              if (settings.isError) void settings.refetch()
              if (contact.isError) void contact.refetch()
              if (criteria.isError) void criteria.refetch()
            }}
          />
        ) : settings.data && contact.data && criteria.data ? (
          <>
            <WorkAuthorizationForm workAuthorization={settings.data.workAuthorization} />
            <JobCriteriaForm criteria={criteria.data} />
            <ContactDetailsForm contact={contact.data} />
            <MonthlyCostSection />
          </>
        ) : (
          <SettingsSkeleton />
        )}
      </div>
    </AppShell>
  )
}
