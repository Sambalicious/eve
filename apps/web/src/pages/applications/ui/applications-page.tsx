import { useQuery } from "@tanstack/react-query"
import { History } from "lucide-react"

import { AppShell } from "@/components/app-shell"
import { ApplicationList } from "@/components/application-list"
import { applicationsQueryOptions } from "@/entities/application"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { QuietEmpty } from "@/shared/ui/section"
import { Skeleton } from "@/shared/ui/skeleton"

const TITLE = "Applications"

/**
 * Applications (`/applications`), the part slice 7 needs: every Application
 * with details, row checkboxes, "Select all on this page" and the bulk
 * "Delete detailed records ({n})" toolbar, 25 rows per page. Filter tabs, search
 * and the submission columns of F9 are not in this slice (OPEN[frontend-engineer]).
 */
export function ApplicationsPage() {
  useDocumentTitle(TITLE)
  const list = useQuery(applicationsQueryOptions())
  const applications = list.data?.filter((a) => a.detailsDeletedAt === null)
  return (
    <AppShell title={TITLE}>
      <div className="flex w-full max-w-[1120px] flex-col gap-4 px-4 lg:px-6">
        {list.isError ? (
          <LoadErrorAlert onRetry={() => void list.refetch()} />
        ) : !applications ? (
          <Skeleton aria-hidden="true" className="h-48 w-full" />
        ) : applications.length === 0 ? (
          // OPEN[designer]: no empty-state copy for `/applications`.
          <QuietEmpty icon={<History />} title="No Applications yet" />
        ) : (
          <ApplicationList applications={applications} />
        )}
      </div>
    </AppShell>
  )
}
