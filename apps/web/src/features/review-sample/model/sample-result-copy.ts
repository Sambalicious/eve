import { blockedReasonLabel, evidenceLabel, submissionCopy, type SampleResult, type Submission } from "@/entities/application"

const sc = submissionCopy.sample

/** What the page shows after an approval: C-SAMPLE-1 to 6, with C-SAMPLE-9 or 10 under it, and the link it names. */
export interface SampleOutcome {
  readonly line: string
  readonly countLine: string | null
  readonly link: { readonly label: string; readonly to: string } | null
  readonly tone: "success" | "warning" | "neutral"
}

interface Context {
  readonly company: string
  readonly requisitionId: string
  /** The violated rule's label for C-SAMPLE-3, when the posting is loaded. */
  readonly violatedRule: string | null
  readonly submission: Submission | undefined
}

export function sampleOutcome(result: SampleResult, ctx: Context): SampleOutcome {
  const n = result.countingSamples
  if (result.alreadyDone) return { line: sc.alreadyDone, countLine: null, link: null, tone: "neutral" }
  switch (result.result) {
    case "confirmed": {
      const evidence = ctx.submission?.evidence ? evidenceLabel[ctx.submission.evidence.kind] : evidenceLabel.confirmation_page
      return { line: sc.confirmed(ctx.company, evidence, n), countLine: null, link: null, tone: "success" }
    }
    case "uncertain":
      return {
        line: ctx.submission?.captchaAfterSubmit ? sc.uncertainCaptcha : sc.uncertain,
        countLine: sc.counts(n),
        link: { label: sc.resolveIt, to: "/uncertain" },
        tone: "warning",
      }
    case "excluded":
      // OPEN[designer] FE5-7: C-SAMPLE-3 needs {rule}; when the posting's violated rule is unknown the label "Eligibility" stands in.
      return { line: sc.excluded(ctx.violatedRule ?? "Eligibility"), countLine: sc.doesntCount(n), link: null, tone: "neutral" }
    case "duplicate":
      return { line: sc.duplicate(ctx.requisitionId), countLine: sc.doesntCount(n), link: null, tone: "neutral" }
    case "blocked":
    case "held": {
      const reason = ctx.submission?.blocked?.reason ?? (result.result === "held" ? "same_company_review" : null)
      return {
        line: sc.blocked(reason ? blockedReasonLabel[reason] : submissionCopy.status.blocked),
        countLine: sc.doesntCount(n),
        link: { label: sc.openBlocked, to: "/blocked" },
        tone: "neutral",
      }
    }
    case "not_submitted":
      return { line: sc.notStarted, countLine: null, link: null, tone: "neutral" }
  }
}
