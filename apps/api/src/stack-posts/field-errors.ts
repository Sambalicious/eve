import {
  ALERT_FEED_LABEL_MAX,
  STACK_POSTS_PAGE_PATTERN,
  type StackPostsFieldError,
  VERIFICATION_BASIS_MAX,
  isAlertFeedUrl,
  isCalendarDate,
} from "@eve/contracts"

/**
 * Field-level errors for the Stack posts request bodies (architecture
 * "Error codes"). Computed from the raw body, all at once, never echoing a
 * value. An empty list means the body cannot be named by field (not an
 * object, or an unknown key): the caller sends a plain `bad_request`.
 */
type Problem = StackPostsFieldError["problem"]
const error = (field: StackPostsFieldError["field"], problem: Problem): StackPostsFieldError => ({ field, position: null, problem })

function plainObject(body: unknown, keys: readonly string[]): Record<string, unknown> | null {
  if (typeof body !== "object" || body === null || Array.isArray(body)) return null
  if (Object.keys(body).some((key) => !keys.includes(key))) return null
  return body as Record<string, unknown>
}

export function verificationFieldErrors(body: unknown): StackPostsFieldError[] {
  const value = plainObject(body, ["verifiedOn", "verificationBasis"])
  if (!value) return []
  const errors: StackPostsFieldError[] = []
  const { verifiedOn, verificationBasis } = value
  if (verifiedOn === undefined || verifiedOn === null || verifiedOn === "") errors.push(error("verifiedOn", "missing"))
  else if (typeof verifiedOn !== "string" || !isCalendarDate(verifiedOn)) errors.push(error("verifiedOn", "invalid"))
  if (verificationBasis === undefined || verificationBasis === null) errors.push(error("verificationBasis", "missing"))
  else if (typeof verificationBasis !== "string") errors.push(error("verificationBasis", "invalid"))
  else if (verificationBasis.trim() === "") errors.push(error("verificationBasis", "missing"))
  else if (verificationBasis.trim().length > VERIFICATION_BASIS_MAX) errors.push(error("verificationBasis", "too_long"))
  return errors
}

export function registrationFieldErrors(body: unknown): StackPostsFieldError[] {
  const value = plainObject(body, ["url", "label"])
  if (!value) return []
  const errors: StackPostsFieldError[] = []
  if (typeof value["url"] !== "string" || !isAlertFeedUrl(value["url"].trim())) errors.push(error("url", "invalid_format"))
  const label = value["label"]
  if (label !== undefined && label !== null) {
    if (typeof label !== "string") errors.push(error("label", "invalid"))
    else if (label.trim().length > ALERT_FEED_LABEL_MAX) errors.push(error("label", "too_long"))
  }
  return errors
}

/** `?page=`: omitted means 1; otherwise digits only, no leading zero (AC 7.1). */
export function parsePage(raw: unknown): number | null {
  if (raw === undefined) return 1
  if (typeof raw !== "string" || !STACK_POSTS_PAGE_PATTERN.test(raw)) return null
  return Number(raw)
}
