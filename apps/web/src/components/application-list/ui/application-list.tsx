import { Link } from "react-router-dom"

import { applicationName, ApplicationStatusBadge, type Application } from "@/entities/application"
import { DeleteSelectedRecords } from "@/features/delete-detailed-records"
import { formatWatDate } from "@/shared/lib/format-wat"
import { Checkbox } from "@/shared/ui/checkbox"
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/shared/ui/table"
import { useSelection } from "../model/use-selection"

const SELECT_ALL = "Select all on this page"

/**
 * Application table with a checkbox column and the bulk toolbar (Composite
 * blocks, F10 retention step 2). The toolbar appears once a row is selected.
 * Rows whose details were deleted aren't listed here; they live on `/privacy`.
 * Table on md and up, card list below 768px.
 */
export function ApplicationList({ applications }: { applications: readonly Application[] }) {
  const selection = useSelection(applications.map((a) => a.id))
  return (
    <div className="flex flex-col gap-3">
      <div className="flex min-h-9 flex-wrap items-center gap-3">
        <label className="flex items-center gap-2 text-sm">
          <Checkbox
            aria-label={SELECT_ALL}
            checked={selection.allSelected}
            indeterminate={selection.someSelected}
            onCheckedChange={(on) => selection.toggleAll(on)}
          />
          <span aria-hidden="true">{SELECT_ALL}</span>
        </label>
        {selection.selected.length > 0 && (
          <div role="toolbar" aria-label="Selected Applications" className="flex items-center gap-2">
            <DeleteSelectedRecords applicationIds={selection.selected} onDeleted={selection.clear} />
          </div>
        )}
      </div>
      <div className="hidden overflow-x-auto md:block" tabIndex={0} role="region" aria-label="Applications, scrolls horizontally">
        <Table scroll={false}>
          <TableHeader>
            <TableRow>
              <TableHead className="w-8"><span className="sr-only">Select</span></TableHead>
              <TableHead>Application</TableHead>
              <TableHead>Requisition ID</TableHead>
              <TableHead>Status</TableHead>
              <TableHead>Created</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {applications.map((app) => (
              <TableRow key={app.id} className="[&>td]:align-top">
                <TableCell>
                  <RowCheckbox app={app} checked={selection.isSelected(app.id)} onChange={(on) => selection.toggle(app.id, on)} />
                </TableCell>
                <TableCell className="max-w-[28rem] min-w-56 whitespace-normal">
                  <Link to={`/applications/${app.id}`} className="font-medium underline-offset-4 [overflow-wrap:anywhere] hover:underline">
                    {applicationName(app)}
                  </Link>
                </TableCell>
                <TableCell className="font-mono text-[13px] [overflow-wrap:anywhere] whitespace-normal">{app.requisitionId}</TableCell>
                <TableCell><ApplicationStatusBadge state={app.state} /></TableCell>
                <TableCell><time dateTime={app.createdAt}>{formatWatDate(app.createdAt)}</time></TableCell>
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </div>
      <ul className="flex flex-col divide-y md:hidden" aria-label="Applications">
        {applications.map((app) => (
          <li key={app.id} className="flex items-start gap-3 py-3">
            <RowCheckbox app={app} checked={selection.isSelected(app.id)} onChange={(on) => selection.toggle(app.id, on)} />
            <div className="flex min-w-0 flex-col gap-1 text-sm">
              <Link to={`/applications/${app.id}`} className="font-medium [overflow-wrap:anywhere]">
                {applicationName(app)}
              </Link>
              <span className="font-mono text-[13px] text-muted-foreground [overflow-wrap:anywhere]">{app.requisitionId}</span>
              <ApplicationStatusBadge state={app.state} />
            </div>
          </li>
        ))}
      </ul>
    </div>
  )
}

function RowCheckbox({ app, checked, onChange }: { app: Application; checked: boolean; onChange: (on: boolean) => void }) {
  return <Checkbox aria-label={`Select ${applicationName(app)}, ${app.requisitionId}`} checked={checked} onCheckedChange={onChange} />
}
