import { useId } from "react"

import { jobPostingCopy, RuleResultBadge, type Eligibility, type EligibilityRule } from "@/entities/job-posting"
import { formatWatDate } from "@/shared/lib/format-wat"
import { Card, CardContent, CardHeader, CardTitle } from "@/shared/ui/card"

/**
 * Eligibility panel: one row per rule (location, sponsorship, pay, hours,
 * industry) with its result badge and the posting text that supports it. Each
 * row reads as "{Rule}: {result}. {supporting text}".
 */
export function EligibilityPanel({ eligibility }: { eligibility: Eligibility }) {
  const headingId = useId()
  return (
    <Card role="region" aria-labelledby={headingId}>
      <CardHeader>
        <CardTitle>
          <h2 id={headingId} className="text-lg font-semibold">
            Eligibility
          </h2>
        </CardTitle>
      </CardHeader>
      <CardContent>
        <ul className="flex flex-col divide-y">
          {eligibility.rules.map((rule) => (
            <RuleRow key={rule.rule} rule={rule} eligibility={eligibility} />
          ))}
        </ul>
      </CardContent>
    </Card>
  )
}

function RuleRow({ rule, eligibility }: { rule: EligibilityRule; eligibility: Eligibility }) {
  const label = jobPostingCopy.ruleLabel[rule.rule]
  const isRemoteSponsorship = rule.rule === "sponsorship" && rule.result === "not_applicable"
  return (
    <li
      className="flex flex-col gap-2 py-3 first:pt-0 last:pb-0 sm:flex-row sm:gap-4"
      aria-label={`${label}: ${jobPostingCopy.resultLabel[rule.result]}`}
    >
      <div className="flex w-36 shrink-0 items-start justify-between gap-2 sm:flex-col sm:justify-start">
        <span className="text-sm font-medium">{label}</span>
        <RuleResultBadge result={rule.result} />
      </div>
      <div className="flex min-w-0 flex-col gap-1">
        {isRemoteSponsorship ? (
          <p className="text-sm text-muted-foreground">{jobPostingCopy.sponsorshipNotApplicable}</p>
        ) : rule.quote ? (
          <blockquote className="max-w-[72ch] border-l-2 border-border pl-3 text-sm whitespace-pre-line text-muted-foreground [overflow-wrap:anywhere]">
            {rule.quote}
          </blockquote>
        ) : (
          <p className="text-sm text-muted-foreground">{jobPostingCopy.postingDoesntSay}</p>
        )}
        {rule.rule === "pay" && eligibility.normalizedMonthlyMaxUsd && (
          <p className="text-sm tabular-nums">
            {jobPostingCopy.normalizedPay(eligibility.normalizedMonthlyMaxUsd)}
            {eligibility.fxRateDate && (
              // OPEN[designer] FE3-4: no copy for the rate date; shown so the conversion can be checked.
              <span className="text-muted-foreground"> (rate of {formatWatDate(eligibility.fxRateDate)})</span>
            )}
          </p>
        )}
      </div>
    </li>
  )
}
