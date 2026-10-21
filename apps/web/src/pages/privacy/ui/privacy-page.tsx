import { useQuery } from "@tanstack/react-query"

import { AppShell } from "@/components/app-shell"
import { aiProviderQueryOptions } from "@/entities/ai-provider"
import { requisitionRecordsQueryOptions } from "@/entities/requisition-record"
import { AiProviderCard } from "@/features/approve-ai-provider"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { useScrollToHash } from "@/shared/lib/use-scroll-to-hash"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { Skeleton } from "@/shared/ui/skeleton"
import { MinimalRecordsSection, RetentionSection } from "./minimal-records"

/**
 * Data and privacy (`/privacy`): "AI provider" (`#ai-provider`, slice 2),
 * "Retention" (C-DATA-1) and "Minimal requisition records" (`#records`,
 * slice 7).
 */
export function PrivacyPage() {
  useDocumentTitle("Data and privacy")
  const provider = useQuery(aiProviderQueryOptions())
  const records = useQuery(requisitionRecordsQueryOptions())
  useScrollToHash(provider.isSuccess && !records.isPending)

  return (
    <AppShell title="Data and privacy">
      <div className="flex w-full max-w-[960px] flex-col gap-7 px-4 lg:px-6">
        {provider.isError ? (
          <LoadErrorAlert onRetry={() => void provider.refetch()} />
        ) : provider.data ? (
          <AiProviderCard provider={provider.data} />
        ) : (
          <Skeleton aria-hidden="true" className="h-56 w-full" />
        )}
        <RetentionSection />
        <MinimalRecordsSection records={records.data} isError={records.isError} onRetry={() => void records.refetch()} />
      </div>
    </AppShell>
  )
}
