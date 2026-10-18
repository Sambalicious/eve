import { useEffect } from "react"
import { useQuery } from "@tanstack/react-query"
import { useLocation } from "react-router-dom"

import { AppShell } from "@/components/app-shell"
import { aiProviderQueryOptions } from "@/entities/ai-provider"
import { AiProviderCard } from "@/features/approve-ai-provider"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { Skeleton } from "@/shared/ui/skeleton"

/**
 * Data and privacy (`/privacy`). Slice 2 builds the "AI provider" section
 * (`#ai-provider`). Retention and minimal records arrive with their slice.
 */
export function PrivacyPage() {
  useDocumentTitle("Data and privacy")
  const provider = useQuery(aiProviderQueryOptions())
  useScrollToHash(provider.isSuccess)

  return (
    <AppShell title="Data and privacy">
      <div className="mx-auto flex w-full max-w-[960px] flex-col gap-6 px-4 lg:px-6">
        {provider.isError ? (
          <LoadErrorAlert onRetry={() => void provider.refetch()} />
        ) : provider.data ? (
          <AiProviderCard provider={provider.data} />
        ) : (
          <Skeleton aria-hidden="true" className="h-56 w-full" />
        )}
      </div>
    </AppShell>
  )
}

/** With a hash such as `#ai-provider`, scroll to that section once it has rendered. */
function useScrollToHash(isReady: boolean) {
  const { hash } = useLocation()
  useEffect(() => {
    if (!isReady || !hash) return
    document.getElementById(decodeURIComponent(hash.slice(1)))?.scrollIntoView?.({ block: "start" })
  }, [hash, isReady])
}
