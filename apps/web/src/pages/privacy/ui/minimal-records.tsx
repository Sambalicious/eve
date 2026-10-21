import { finalStatusLabel, recordCopy, type RequisitionRecord } from "@/entities/requisition-record"
import { ClearRecordButton } from "@/features/clear-requisition-record"
import { formatWatDate } from "@/shared/lib/format-wat"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { Section } from "@/shared/ui/section"
import { Skeleton } from "@/shared/ui/skeleton"
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/shared/ui/table"

const c = recordCopy

/** "Retention" (C-DATA-1). Manual only in the MVP. */
export function RetentionSection() {
  return (
    <Section title={c.retentionHeading} layout="split">
      <p className="max-w-[60ch] text-sm text-pretty">{c.retention}</p>
    </Section>
  )
}

/**
 * "Minimal requisition records" (`#records`): help C-DATA-2, then company,
 * URL, requisition ID, date, final status and "Clear" (C-CONFIRM-13). Empty:
 * C-EMPTY-6. Table on md and up, card list below 768px. URLs are text, not links.
 */
export function MinimalRecordsSection({ records, isError, onRetry }: { records: readonly RequisitionRecord[] | undefined; isError: boolean; onRetry: () => void }) {
  return (
    <Section id="records" title={c.recordsHeading} description={c.recordsHelp} layout="split" headingProps={{ id: "records-heading" }}>
      {isError ? (
        <LoadErrorAlert onRetry={onRetry} />
      ) : !records ? (
        <Skeleton aria-hidden="true" className="h-24 w-full" />
      ) : records.length === 0 ? (
        <p className="text-sm text-muted-foreground">{c.empty}</p>
      ) : (
        <>
          <div className="hidden overflow-x-auto md:block" tabIndex={0} role="region" aria-label={`${c.recordsHeading}, scrolls horizontally`}>
            <Table scroll={false}>
              <TableHeader>
                <TableRow>
                  <TableHead>{c.columns.company}</TableHead>
                  <TableHead>{c.columns.url}</TableHead>
                  <TableHead>{c.columns.requisitionId}</TableHead>
                  <TableHead>{c.columns.date}</TableHead>
                  <TableHead>{c.columns.finalStatus}</TableHead>
                  <TableHead><span className="sr-only">{c.clear}</span></TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {records.map((record) => (
                  <TableRow key={record.applicationId} className="[&>td]:align-top">
                    <TableCell className="max-w-48 whitespace-normal [overflow-wrap:anywhere]">{companyOf(record)}</TableCell>
                    <TableCell className="max-w-64 font-mono text-[13px] whitespace-normal [overflow-wrap:anywhere]">{record.applicationUrl}</TableCell>
                    <TableCell className="font-mono text-[13px] whitespace-normal [overflow-wrap:anywhere]">{record.requisitionId}</TableCell>
                    <TableCell><time dateTime={record.createdAt}>{formatWatDate(record.createdAt)}</time></TableCell>
                    <TableCell>{finalStatusLabel(record.finalStatus)}</TableCell>
                    <TableCell className="text-right"><ClearButton record={record} /></TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          </div>
          <ul className="flex flex-col divide-y md:hidden" aria-label={c.recordsHeading}>
            {records.map((record) => (
              <li key={record.applicationId} className="flex flex-col gap-1.5 py-3 text-sm">
                <span className="font-medium [overflow-wrap:anywhere]">{companyOf(record)}</span>
                <span className="font-mono text-[13px] text-muted-foreground [overflow-wrap:anywhere]">{record.applicationUrl}</span>
                <span className="font-mono text-[13px] [overflow-wrap:anywhere]">{record.requisitionId}</span>
                <span className="text-muted-foreground">
                  <time dateTime={record.createdAt}>{formatWatDate(record.createdAt)}</time> · {finalStatusLabel(record.finalStatus)}
                </span>
                <div><ClearButton record={record} /></div>
              </li>
            ))}
          </ul>
        </>
      )}
    </Section>
  )
}

function companyOf(record: RequisitionRecord): string {
  return record.company ?? record.requisitionId
}

function ClearButton({ record }: { record: RequisitionRecord }) {
  return (
    <ClearRecordButton
      applicationId={record.applicationId}
      requisitionId={record.requisitionId}
      company={companyOf(record)}
      label={c.clear}
      ariaLabel={`${c.clear} ${record.requisitionId} at ${companyOf(record)}`}
    />
  )
}
