import { useRef, useState } from "react"
import { useQuery } from "@tanstack/react-query"
import { ClipboardList } from "lucide-react"

import { AppShell } from "@/components/app-shell"
import { ExistingApplicationsSkeleton } from "@/components/page-skeletons"
import {
  existingApplicationCopy as c,
  existingApplicationsQueryOptions,
} from "@/entities/existing-application"
import { ExistingApplicationForm } from "@/features/add-existing-application"
import { StepStatus } from "@/features/complete-existing-applications"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { useIsMobile } from "@/shared/lib/use-mobile"
import { Button } from "@/shared/ui/button"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { OverlayHeader } from "@/shared/ui/overlay-header"
import { QuietEmpty, Section } from "@/shared/ui/section"
import { Sheet, SheetContent } from "@/shared/ui/sheet"
import { useRowHighlight } from "../model/use-row-highlight"
import {
  ExistingApplicationsTable,
  ROW_ATTRIBUTE,
} from "./existing-applications-table"

/**
 * Existing applications (`/existing-applications`, F1 step 6a). Reading order:
 * the step status, the add form (a section at 768px and up; a button that
 * opens a full-screen sheet below), then the table or C-EXIST-1.
 */
export function ExistingApplicationsPage() {
  useDocumentTitle(c.pageTitle)
  const list = useQuery(existingApplicationsQueryOptions())
  const isMobile = useIsMobile()
  const [sheetOpen, setSheetOpen] = useState(false)
  const { highlightedId, highlight } = useRowHighlight(ROW_ATTRIBUTE)

  // "View it" from the sheet: the row is under it, so the sheet closes and hands focus to the row.
  const focusAfterSheet = useRef<HTMLElement | null>(null)
  const openButtonRef = useRef<HTMLButtonElement>(null)
  const viewIt = (id: string) => {
    focusAfterSheet.current = highlight(id)
    if (sheetOpen) setSheetOpen(false)
  }
  const openSheet = () => {
    focusAfterSheet.current = null
    setSheetOpen(true)
  }

  return (
    <AppShell title={c.pageTitle} description={c.pageDescription}>
      <div className="flex w-full max-w-[1120px] flex-col gap-7 px-4 lg:px-6">
        {list.isError ? (
          <LoadErrorAlert onRetry={() => void list.refetch()} />
        ) : list.data ? (
          <>
            <StepStatus completedAt={list.data.completedAt} />
            {isMobile ? (
              <>
                <div>
                  <Button
                    ref={openButtonRef}
                    variant="outline"
                    onClick={openSheet}
                  >
                    {c.addButton}
                  </Button>
                </div>
                <Sheet open={sheetOpen} onOpenChange={setSheetOpen}>
                  <SheetContent
                    side="right"
                    showCloseButton={false}
                    finalFocus={() =>
                      focusAfterSheet.current ?? openButtonRef.current ?? true
                    }
                    className="w-full gap-0 overflow-y-auto data-[side=right]:w-full data-[side=right]:max-w-none"
                  >
                    <OverlayHeader
                      title={c.addHeading}
                      closeLabel={c.close}
                      titleSlot="sheet"
                    />
                    <div className="px-6 py-6">
                      <ExistingApplicationForm
                        layout="stacked"
                        onAdded={() => setSheetOpen(false)}
                        onViewIt={viewIt}
                      />
                    </div>
                  </SheetContent>
                </Sheet>
              </>
            ) : (
              <Section title={c.addHeading} className="border-t-0 pt-0">
                <ExistingApplicationForm
                  layout="row"
                  onViewIt={viewIt}
                  primary={list.data.completedAt !== null}
                />
              </Section>
            )}
            {list.data.applications.length === 0 ? (
              <QuietEmpty
                icon={<ClipboardList />}
                title={c.empty.title}
                description={c.empty.text}
              />
            ) : (
              <ExistingApplicationsTable
                applications={list.data.applications}
                highlightedId={highlightedId}
              />
            )}
          </>
        ) : (
          <ExistingApplicationsSkeleton />
        )}
      </div>
    </AppShell>
  )
}
