import { ALERT_FEED_LABEL_MAX, ALERT_FEED_LIMIT, isAlertFeedUrl, isCalendarDate, VERIFICATION_BASIS_MAX } from "@eve/contracts"

import { stackPostsCopy as c } from "@/entities/stack-post"
import type { FeedFieldMessages, VerificationFieldMessages } from "./write-failure"

/** Today in WAT (UTC+1, no DST) as `YYYY-MM-DD`: the date input's default and `max`. */
export function todayWat(now: Date = new Date()): string {
  return new Date(now.getTime() + 60 * 60 * 1000).toISOString().slice(0, 10)
}

/** Lengths count code points, as the server does after trimming. */
const length = (text: string) => [...text].length

/** Verification dialog checks on submit (design-spec F3 step 4). Mirrors the server rules; the server still decides. */
export function checkVerification(input: { date: string; basis: string }, now: Date = new Date()): VerificationFieldMessages {
  const errors: VerificationFieldMessages = {}
  if (!isCalendarDate(input.date)) errors.date = c.verifyDateErr
  else if (input.date > todayWat(now)) errors.date = c.verifyDateFuture
  const basis = input.basis.trim()
  if (basis === "") errors.basis = c.verifyBasisErr
  else if (length(basis) > VERIFICATION_BASIS_MAX) errors.basis = c.verifyBasisLong
  return errors
}

/**
 * Registration checks on submit (design-spec F4 step 3): the 10-feed limit,
 * then the URL pattern, then the label. A duplicate needs the stored URL, which
 * the page never holds after registration (D-E5-5), so only the server checks
 * it. The form is never disabled at 10, so the limit line stays reachable.
 */
export function checkFeedForm(input: { url: string; label: string }, existingCount: number): FeedFieldMessages {
  const errors: FeedFieldMessages = {}
  if (existingCount >= ALERT_FEED_LIMIT) errors.url = c.feedErrLimit
  else if (!isAlertFeedUrl(input.url.trim())) errors.url = c.feedUrlErrFormat
  if (length(input.label.trim()) > ALERT_FEED_LABEL_MAX) errors.label = c.feedLabelErrLong
  return errors
}
