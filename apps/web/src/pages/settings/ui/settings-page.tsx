import { useQuery } from "@tanstack/react-query"

import { AppShell } from "@/components/app-shell"
import { MonthlyCostSection } from "@/components/spend-breakdown"
import { candidateSettingsQueryOptions, contactQueryOptions, jobCriteriaQueryOptions } from "@/entities/candidate-settings"
import { submissionStatusQueryOptions } from "@/entities/application"
import { preferencesQueryOptions } from "@/entities/job-preferences"
import { JobPreferencesSection } from "@/components/job-preferences-section"
import { JobPreferencesForm, prefsCopy } from "@/features/edit-job-preferences"
import { ContactDetailsForm } from "@/features/edit-contact-details"
import { WorkAuthorizationForm } from "@/features/edit-candidate-settings"
import { JobCriteriaForm } from "@/features/edit-job-criteria"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { useScrollToHash } from "@/shared/lib/use-scroll-to-hash"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { SettingsSkeleton } from "@/components/page-skeletons"

/**
 * Settings (`/settings`): work authorization (slice 2, AC 1.5), Job preferences
 * (EPIC-0002 B1, `#preferences`), Job criteria
 * (EPIC-0004, `#job-criteria`), contact details (slice 4, `#contact`) and
 * Monthly cost (slice 7, `#cost`). Location and hours have no contract yet.
 */
export function SettingsPage() {
  useDocumentTitle("Settings")
  const settings = useQuery(candidateSettingsQueryOptions())
  const contact = useQuery(contactQueryOptions())
  const criteria = useQuery(jobCriteriaQueryOptions())
  const preferences = useQuery(preferencesQueryOptions())
  // C-PREF-CAP-WARN only; a failed or slow read never holds the page.
  const submission = useQuery({ ...submissionStatusQueryOptions(), retry: false })
  useScrollToHash(settings.isSuccess && contact.isSuccess && criteria.isSuccess && preferences.isSuccess)
  return (
    <AppShell title="Settings">
      <div className="flex w-full max-w-[960px] flex-col gap-7 px-4 lg:px-6">
        {settings.isError || contact.isError || criteria.isError || preferences.isError ? (
          <LoadErrorAlert
            onRetry={() => {
              if (settings.isError) void settings.refetch()
              if (contact.isError) void contact.refetch()
              if (criteria.isError) void criteria.refetch()
              if (preferences.isError) void preferences.refetch()
            }}
          />
        ) : settings.data && contact.data && criteria.data && preferences.data ? (
          <>
            <WorkAuthorizationForm workAuthorization={settings.data.workAuthorization} />
            <JobPreferencesSection title={prefsCopy.settingsTitle}>
              <JobPreferencesForm mode="settings" preferences={preferences.data} todayCount={submission.data?.todayCount ?? null} />
            </JobPreferencesSection>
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
