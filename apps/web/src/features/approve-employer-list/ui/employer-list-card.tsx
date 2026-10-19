import { useId, useState } from "react"
import { CircleCheck } from "lucide-react"

import { jobSourceCopy, type EmployerList } from "@/entities/job-source"
import { Badge } from "@/shared/ui/badge"
import { Button } from "@/shared/ui/button"
import { Card, CardContent, CardDescription, CardFooter, CardHeader, CardTitle } from "@/shared/ui/card"
import { ConfirmDialog } from "@/shared/ui/confirm-dialog"
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/shared/ui/table"
import { useApproveEmployerList } from "../model/use-approve-employer-list"

/**
 * "Employer list" card (F1 step 7a): status C-SRC-6 or C-SRC-7, help C-SRC-5,
 * the companies (company, Application System, board URL as text) with
 * "{n} companies", and "Approve employer list" until approved. Approval is
 * one action for the whole list; there are no add, remove or edit controls.
 */
export function EmployerListCard({ list }: { list: EmployerList }) {
  const id = useId()
  const [confirming, setConfirming] = useState(false)
  const { approve, isApproving } = useApproveEmployerList({ onApproved: () => setConfirming(false) })
  const n = list.companies.length
  return (
    <Card role="region" id="employer-list" aria-labelledby={`${id}-heading`} className="scroll-mt-20">
      <CardHeader>
        <CardTitle>
          <h2 id={`${id}-heading`} className="text-lg font-semibold">
            {jobSourceCopy.employerListHeading}
          </h2>
        </CardTitle>
        <CardDescription className="flex flex-col gap-1">
          {list.approvedAt ? (
            <span className="flex items-start gap-1.5 text-foreground">
              <CircleCheck aria-hidden="true" className="mt-0.5 size-4 shrink-0 text-success-text" />
              {jobSourceCopy.approved(list.approvedAt, n)}
            </span>
          ) : (
            <span className="text-foreground">{jobSourceCopy.notApproved}</span>
          )}
          <span>{jobSourceCopy.employerListHelp}</span>
        </CardDescription>
      </CardHeader>
      <CardContent className="flex flex-col gap-2">
        <p className="text-sm font-medium tabular-nums">{jobSourceCopy.companyCount(n)}</p>
        <div className="overflow-x-auto rounded-lg border" tabIndex={0} role="region" aria-label="Employer list, scrolls horizontally">
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>Company</TableHead>
                <TableHead>Application System</TableHead>
                <TableHead>Board URL</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {list.companies.map((company) => (
                <TableRow key={company.id} className="align-top">
                  <TableCell className="min-w-40 whitespace-normal">
                    <div className="flex flex-col items-start gap-1">
                      <span className="font-medium [overflow-wrap:anywhere]">{company.company}</span>
                      {/* OPEN[designer] FE3-6: no copy for the crypto flag; shown as a warning badge plus the research note. */}
                      {company.isCrypto && <Badge variant="warning">Crypto</Badge>}
                      {company.note && <span className="text-xs text-muted-foreground">{company.note}</span>}
                    </div>
                  </TableCell>
                  <TableCell>{company.applicationSystem}</TableCell>
                  <TableCell className="max-w-[28rem] font-mono text-[13px] whitespace-normal [overflow-wrap:anywhere]">
                    {company.boardUrl}
                  </TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        </div>
      </CardContent>
      {!list.approvedAt && (
        <CardFooter>
          <Button onClick={() => setConfirming(true)}>{jobSourceCopy.approveButton}</Button>
          <ConfirmDialog
            open={confirming}
            onOpenChange={setConfirming}
            title={jobSourceCopy.confirm.title}
            body={jobSourceCopy.confirm.body(n)}
            confirmLabel={jobSourceCopy.confirm.confirm}
            pendingLabel="Approving…"
            isPending={isApproving}
            onConfirm={approve}
          />
        </CardFooter>
      )}
    </Card>
  )
}
