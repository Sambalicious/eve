import { evaluationFailureLine, skipLine } from "./copy"
import type { JobPosting } from "./job-posting"
import { relevanceCopy } from "./relevance-copy"

/**
 * The reason line a row, card or detail page shows under the status: a failure
 * line, the "Not checked yet" line, or the skip line. Null when none applies.
 * The "Not checked yet" line shows only on a visible posting; a hidden one's
 * detail page shows the hidden notice instead, because Check again would not send it.
 */
export function reasonLine(
  posting: Pick<JobPosting, "status" | "evaluationFailure" | "hiddenReason" | "skipReason" | "skipDetail" | "applicationSystem" | "coverage">
): string | null {
  if (posting.status === "evaluation_failed" && posting.evaluationFailure) return evaluationFailureLine[posting.evaluationFailure]
  if (posting.status === "not_checked") return posting.hiddenReason === null ? relevanceCopy.posting.notCheckedYet.line : null
  return skipLine(posting)
}
