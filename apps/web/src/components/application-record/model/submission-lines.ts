import { submissionCopy, type Application, type Submission } from "@/entities/application"

const d = submissionCopy.detail

/** "How it was sent" (F9): Approved sample, Automatic, Manual; null before submission. */
export function howSent(submission: Submission): string | null {
  if (submission.state === "manual") return submissionCopy.howSent.manual
  if (submission.kind === "sample" && submission.submittedAt) return submissionCopy.howSent.sample
  if (submission.kind === "automatic" && submission.submittedAt) return submissionCopy.howSent.automatic
  return null
}

/**
 * The status line under the header: C-UNC-6 (queued again), C-CAP-3 (queued
 * for tomorrow), C-UNC-9 or C-UNC-10 (not submitted), C-BLOCK-13 (declined,
 * with the reason shown separately). The "marked" date is the Application's
 * last change: the contract has no mark date (FE5-B3).
 */
export function statusLine(app: Application, submission: Submission): string | null {
  switch (submission.state) {
    case "queued":
      if (submission.queuedForWatDay) return submissionCopy.cap.queuedForTomorrowLine
      return submission.attemptNumber >= 1 ? d.queuedAgain(app.updatedAt) : null
    case "not_submitted":
      return submission.kind === "sample" ? d.sampleNotSubmitted(app.updatedAt) : d.notSubmittedFinal
    case "declined":
      return d.declined(app.updatedAt)
    default:
      return null
  }
}
