import { useQuery } from "@tanstack/react-query"
import { ListChecks } from "lucide-react"
import { useSearchParams } from "react-router-dom"

import { AppShell } from "@/components/app-shell"
import { GateStatusCard } from "@/components/activation-gate"
import { submissionCopy, submissionStatusQueryOptions, useSamples, type SampleRow } from "@/entities/application"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { ButtonLink } from "@/shared/ui/button-link"
import { Empty, EmptyContent, EmptyDescription, EmptyHeader, EmptyMedia, EmptyTitle } from "@/shared/ui/empty"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { Skeleton } from "@/shared/ui/skeleton"
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/shared/ui/tabs"
import { SampleList } from "./sample-list"

const g = submissionCopy.gate
type Tab = "awaiting" | "approved" | "rejected"
const readTab = (value: string | null): Tab => (value === "approved" || value === "rejected" ? value : "awaiting")

/**
 * Activation Gate (`/activation`, F2): the gate status card, then the samples
 * in three tabs (the tab lives in the URL). Approval happens on the review
 * page only.
 */
export function ActivationPage() {
  useDocumentTitle(g.title)
  const status = useQuery(submissionStatusQueryOptions())
  const samples = useSamples()
  const [params, setParams] = useSearchParams()
  const tab = readTab(params.get("tab"))
  const tabs: [Tab, string, SampleRow[]][] = [
    ["awaiting", g.tabs.awaiting, samples.awaiting],
    ["approved", g.tabs.approved, samples.approved],
    ["rejected", g.tabs.rejected, samples.rejected],
  ]
  const noSamples = !samples.isLoading && tabs.every(([, , rows]) => rows.length === 0)

  return (
    <AppShell title={g.title}>
      <div className="flex flex-col gap-6 px-4 lg:px-6">
        {status.isError ? (
          <LoadErrorAlert onRetry={() => void status.refetch()} />
        ) : status.data ? (
          <div className="max-w-2xl">
            <GateStatusCard status={status.data} />
          </div>
        ) : (
          <Skeleton aria-hidden="true" className="h-56 w-full max-w-2xl" />
        )}
        {samples.isError ? (
          <LoadErrorAlert onRetry={samples.retry} />
        ) : samples.isLoading ? (
          <Skeleton aria-hidden="true" className="h-40 w-full" />
        ) : noSamples ? (
          <Empty className="border">
            <EmptyHeader>
              <EmptyMedia variant="icon"><ListChecks aria-hidden="true" /></EmptyMedia>
              <EmptyTitle>{g.empty.title}</EmptyTitle>
              <EmptyDescription>{g.empty.text}</EmptyDescription>
            </EmptyHeader>
            {status.data && !status.data.careerProfileApproved && (
              <EmptyContent>
                <ButtonLink to="/profile">{g.empty.action}</ButtonLink>
              </EmptyContent>
            )}
          </Empty>
        ) : (
          <Tabs value={tab} onValueChange={(next) => setParams({ tab: readTab(String(next)) })}>
            <TabsList className="max-w-full overflow-x-auto">
              {tabs.map(([value, label, rows]) => (
                <TabsTrigger key={value} value={value}>
                  {label} ({rows.length})
                </TabsTrigger>
              ))}
            </TabsList>
            {tabs.map(([value, , rows]) => (
              <TabsContent key={value} value={value} className="pt-3">
                <SampleList tab={value} rows={rows} countingSamples={status.data?.countingSamples ?? 0} />
              </TabsContent>
            ))}
          </Tabs>
        )}
      </div>
    </AppShell>
  )
}
