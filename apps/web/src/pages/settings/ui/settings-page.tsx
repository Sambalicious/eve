import { useQuery } from "@tanstack/react-query"

import { AppShell } from "@/components/app-shell"
import { MonthlyCostSection } from "@/components/spend-breakdown"
import { atsMinimumQueryOptions, contactQueryOptions, jobCriteriaQueryOptions } from "@/entities/candidate-settings"
import { submissionStatusQueryOptions } from "@/entities/application"
import { preferencesQueryOptions } from "@/entities/job-preferences"
import { JobPreferencesSection } from "@/components/job-preferences-section"
import { JobPreferencesForm, prefsCopy } from "@/features/edit-job-preferences"
import { ContactDetailsForm } from "@/features/edit-contact-details"
import { AtsMinimumForm } from "@/features/edit-ats-minimum"
import { JobCriteriaForm } from "@/features/edit-job-criteria"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { useScrollToHash } from "@/shared/lib/use-scroll-to-hash"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { SettingsSkeleton } from "@/components/page-skeletons"

/**
 * Settings (`/settings`), B1 interim order (EPIC-0002 design-spec.r6 "B1 interim
 * Settings"): Job preferences (`#preferences`), Job criteria (`#job-criteria`),
 * Contact details (`#contact`) and Monthly cost (`#cost`). Location and work
 * authorization is gone: Job preferences owns country, work authorization and
 * sponsorship from B1. Each form saves only itself.
 */
export function SettingsPage() {
  useDocumentTitle("Settings")
  const contact = useQuery(contactQueryOptions())
  const criteria = useQuery(jobCriteriaQueryOptions())
  const preferences = useQuery(preferencesQueryOptions())
  // ATS minimum: optional on the page, so a failed read hides only its form.
  const atsMinimum = useQuery({ ...atsMinimumQueryOptions(), retry: false })
  // C-PREF-CAP-WARN only; a failed or slow read never holds the page.
  const submission = useQuery({ ...submissionStatusQueryOptions(), retry: false })
  useScrollToHash(contact.isSuccess && criteria.isSuccess && preferences.isSuccess)
  return (
    <AppShell title="Settings">
      <div className="flex w-full max-w-[960px] flex-col gap-7 px-4 lg:px-6">
        {contact.isError || criteria.isError || preferences.isError ? (
          <LoadErrorAlert
            onRetry={() => {
              if (contact.isError) void contact.refetch()
              if (criteria.isError) void criteria.refetch()
              if (preferences.isError) void preferences.refetch()
            }}
          />
        ) : contact.data && criteria.data && preferences.data ? (
          <>
            <JobPreferencesSection title={prefsCopy.settingsTitle}>
              <JobPreferencesForm
                mode="settings"
                preferences={preferences.data}
                todayCount={submission.data?.todayCount ?? null}
                boardFamilies={criteria.data.targetRoleFamilies}
              />
            </JobPreferencesSection>
            <JobCriteriaForm criteria={criteria.data} />
            {atsMinimum.data !== undefined && <AtsMinimumForm minAtsPercent={atsMinimum.data} />}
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
