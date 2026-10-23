import { useQuery } from "@tanstack/react-query"
import { History } from "lucide-react"
import { Link, useSearchParams } from "react-router-dom"

import { AppShell } from "@/components/app-shell"
import { ApplicationList } from "@/components/application-list"
import { applicationsQueryOptions } from "@/entities/application"
import { parseRetentionFilter, retentionCopy as c, type RetentionFilter } from "@/entities/retention"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { QuietEmpty, SectionNote } from "@/shared/ui/section"
import { ApplicationsListSkeleton } from "@/components/page-skeletons"

const TITLE = "Applications"

const NOTICE: Record<RetentionFilter, string> = {
  due: c["applications.retentionFilter.due"],
  waiting: c["applications.retentionFilter.waiting"],
}

/**
 * Applications (`/applications`), the part slice 7 needs: every Application
 * with details, row checkboxes, "Select all on this page" and the bulk
 * "Delete detailed records ({n})" toolbar, 25 rows per page. Filter tabs, search
 * and the submission columns of F9 are not in this slice (OPEN[frontend-engineer]).
 *
 * Slice 9 (E5.7, B3): `?retention=due|waiting` asks the API for exactly the
 * Applications in that Retention count, earliest expiry first, with a notice
 * (C-RET-12 / C-RET-12w), "Show all Applications" (C-RET-12a) and an empty
 * line (C-RET-12e). Any other value is no filter, as in the API.
 */
export function ApplicationsPage() {
  useDocumentTitle(TITLE)
  const [params] = useSearchParams()
  const filter = parseRetentionFilter(params)
  const list = useQuery(applicationsQueryOptions(filter))
  const applications = list.data?.filter((a) => a.detailsDeletedAt === null)
  return (
    <AppShell title={TITLE}>
      <div className="flex w-full max-w-[1120px] flex-col gap-4 px-4 lg:px-6">
        {filter && (
          <p className="text-sm text-pretty">
            {NOTICE[filter]}{" "}
            <Link
              to="/applications"
              className="inline-flex font-medium underline underline-offset-4 decoration-foreground/30 hover:decoration-foreground pointer-coarse:min-h-11 pointer-coarse:items-center"
            >
              {c["applications.retentionFilter.showAll"]}
            </Link>
          </p>
        )}
        {list.isError ? (
          <LoadErrorAlert onRetry={() => void list.refetch()} />
        ) : !applications ? (
          <ApplicationsListSkeleton />
        ) : applications.length === 0 ? (
          filter ? (
            <SectionNote className="text-muted-foreground">{c["applications.retentionFilter.empty"]}</SectionNote>
          ) : (
            // OPEN[designer]: no empty-state copy for `/applications`.
            <QuietEmpty icon={<History />} title="No Applications yet" />
          )
        ) : (
          <ApplicationList key={filter ?? "all"} applications={applications} />
        )}
      </div>
    </AppShell>
  )
}
