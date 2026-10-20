import type { ReactNode } from "react"
import { submissionCopy, type SubmissionStatus } from "@/entities/application"
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/shared/ui/card"

const g = submissionCopy.gate

/**
 * Automation status card (Composite blocks): "Automatic submission is off" with
 * C-GATE-1, "Automatic submission is on" with C-GATE-4, or "Paused". The cost
 * pause is slice 7.
 */
export function AutomationStatusCard({ status, children }: { status: SubmissionStatus; children?: ReactNode }) {
  const title = status.globalPaused ? g.paused : status.automaticEnabled ? g.isOn : g.isOff
  const line = status.globalPaused ? null : status.automaticEnabled ? g.on : status.gatePassedAt ? g.passed(status.gatePassedAt) : g.before
  return (
    <Card size="sm">
      <CardHeader>
        <CardTitle>
          <h2 className="text-base font-semibold">{title}</h2>
        </CardTitle>
        {line && <CardDescription>{line}</CardDescription>}
      </CardHeader>
      {children && <CardContent className="flex flex-col gap-2 text-sm">{children}</CardContent>}
    </Card>
  )
}
