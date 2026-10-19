import { CircleCheck } from "lucide-react"

import { Badge } from "@/shared/ui/badge"
import { ButtonLink } from "@/shared/ui/button-link"
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/shared/ui/card"
import type { SetupItem } from "../model/setup-items"

/** Labels from design-spec.r2 F1 step 1 and its failure paths. */
const STATE_LABELS = {
  start: "Start",
  continue: "Continue",
  "needs-anthropic": "Needs Anthropic approved first", // C-SETUP-2
} as const
const REQUIRED_TAG = "Required for automatic submission"
/** C-SETUP-1: {total} is the number of items the card shows. */
const TITLE = "Set up Job Assistant"
const progress = (done: number, total: number) => `${done} of ${total} done`

/**
 * The first-run checklist (F1). Slice 2 shows the three items it can derive;
 * the other four arrive with their slices. The card hides once all are done.
 */
export function SetupChecklist({ items }: { items: readonly SetupItem[] }) {
  const doneCount = items.filter((item) => item.state === "done").length
  if (doneCount === items.length) return null
  return (
    <Card role="region" aria-labelledby="setup-checklist-heading">
      <CardHeader>
        <CardTitle>
          <h2 id="setup-checklist-heading" className="text-base font-semibold">
            {TITLE}
          </h2>
        </CardTitle>
        <CardDescription className="tabular-nums">{progress(doneCount, items.length)}</CardDescription>
      </CardHeader>
      <CardContent>
        <ol className="flex flex-col divide-y">
          {items.map((item) => (
            <li key={item.id} className="flex flex-wrap items-center gap-x-3 gap-y-2 py-3 first:pt-0 last:pb-0">
              <div className="flex min-w-48 flex-1 flex-col gap-1">
                <span className="text-sm font-medium">{item.label}</span>
                {item.requiredForAutomaticSubmission && (
                  <Badge variant="outline" className="text-muted-foreground">
                    {REQUIRED_TAG}
                  </Badge>
                )}
              </div>
              <SetupItemAction item={item} />
            </li>
          ))}
        </ol>
      </CardContent>
    </Card>
  )
}

function SetupItemAction({ item }: { item: SetupItem }) {
  switch (item.state) {
    case "done":
      return (
        <span className="flex items-center gap-1.5 text-sm text-success-text">
          <CircleCheck aria-hidden="true" className="size-4" />
          Done
        </span>
      )
    case "needs-anthropic":
      return <span className="text-sm text-muted-foreground">{STATE_LABELS["needs-anthropic"]}</span>
    case "start":
    case "continue":
      return (
        <ButtonLink
          variant="outline"
          size="sm"
          aria-label={`${STATE_LABELS[item.state]}: ${item.label}`}
          to={item.href}
        >
          {STATE_LABELS[item.state]}
        </ButtonLink>
      )
    default: {
      const exhaustive: never = item.state
      return exhaustive
    }
  }
}
