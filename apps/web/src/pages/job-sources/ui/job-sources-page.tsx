import { useQuery } from "@tanstack/react-query"

import { AppShell } from "@/components/app-shell"
import { jobSourceCopy, jobSourcesQueryOptions } from "@/entities/job-source"
import { EmployerListCard } from "@/features/approve-employer-list"
import { RemoteBoardsTable } from "@/features/manage-job-source"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { Skeleton } from "@/shared/ui/skeleton"

/** Job Sources (`/sources`): the Employer list card above the remote-job boards. */
export function JobSourcesPage() {
  useDocumentTitle(jobSourceCopy.pageTitle)
  const sources = useQuery(jobSourcesQueryOptions())
  return (
    <AppShell title={jobSourceCopy.pageTitle}>
      <div className="mx-auto flex w-full max-w-[1280px] flex-col gap-4 px-4 md:gap-6 lg:px-6">
        {sources.isError ? (
          <LoadErrorAlert onRetry={() => void sources.refetch()} />
        ) : sources.data ? (
          <>
            <EmployerListCard list={sources.data.employerList} />
            <RemoteBoardsTable boards={sources.data.remoteBoards} />
          </>
        ) : (
          <div className="flex flex-col gap-2" aria-hidden="true">
            {Array.from({ length: 8 }, (_, i) => (
              <Skeleton key={i} className="h-12 w-full" />
            ))}
          </div>
        )}
      </div>
    </AppShell>
  )
}
