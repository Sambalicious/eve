/**
 * TEMPORARY local copy of the EPIC-0007 Phase 3 `@eve/contracts` additions
 * (api-contract.r1.md, "Phase 3 → Contract additions in
 * packages/contracts/src/stack-posts.ts"). The backend owns that file and
 * builds it in parallel; this module lets the web build against the contract
 * first. Nothing imports it except `./hiring-contracts.ts`.
 *
 * SWAP AT INTEGRATION (one line): in `./hiring-contracts.ts` change
 * `"./hiring-contracts-p3-shim"` to `"@eve/contracts"`, then delete this file
 * and `./hiring-contracts-p3-shim.test.ts`.
 *
 * What it mirrors, exactly:
 * - the three paths and `HIRING_ALERT_FEED_LIMIT = 10`;
 * - `hiringAlertFeedsResponseSchema`: `{ verification: alertFeedVerificationSchema.nullable(),
 *   feeds: alertFeedSchema[], limit: 10 }`, strict. That is field for field the EPIC-0005
 *   `alertFeedsResponseSchema` (its `limit` is `ALERT_FEED_LIMIT`, also 10), so it is reused;
 * - `hiringPostsResponseSchema`: "same fields and meaning as stackPostsResponseSchema", reused;
 * - the new field problem `in_other_list` on `stackPostsFieldProblemSchema`, which reaches
 *   `stackPostsFieldErrorSchema` and the strict `apiErrorResponseSchema`. The web has no
 *   `zod` dependency, so these two are adapters with zod's `parse` / `safeParse` surface:
 *   an `in_other_list` problem is checked by the contract schema under a known problem
 *   name, then restored. Every other input goes to the contract schema unchanged.
 */
import {
  ALERT_FEED_LIMIT,
  alertFeedsResponseSchema,
  apiErrorResponseSchema as contractEnvelopeSchema,
  stackPostsFieldErrorSchema as contractFieldErrorSchema,
  stackPostsResponseSchema,
  type AlertFeedsResponse,
  type ApiErrorResponse as ContractEnvelope,
  type StackPostsFieldError as ContractFieldError,
  type StackPostsResponse,
} from "@eve/contracts"

export const HIRING_ALERT_FEEDS_PATH = "/v1/stack-posts/hiring-feeds"
/** r1 (D14): the session Candidate's own Hiring feed verification. Any Candidate. */
export const HIRING_FEED_VERIFICATION_PATH = "/v1/stack-posts/hiring-feeds/verification"
export const HIRING_POSTS_PATH = "/v1/stack-posts/hiring-posts"
/** D5: per Candidate, separate from ALERT_FEED_LIMIT. */
export const HIRING_ALERT_FEED_LIMIT = 10

// The reuse below is only sound while both limits are 10.
const sameLimit: typeof ALERT_FEED_LIMIT extends 10 ? true : never = true
void sameLimit

export const hiringAlertFeedsResponseSchema = alertFeedsResponseSchema
export type HiringAlertFeedsResponse = AlertFeedsResponse

export const hiringPostsResponseSchema = stackPostsResponseSchema
export type HiringPostsResponse = StackPostsResponse

/** `url / in_other_list`: the trimmed URL is already registered in the other list for this Candidate. */
export type StackPostsFieldProblem = ContractFieldError["problem"] | "in_other_list"
export type StackPostsFieldError = Omit<ContractFieldError, "problem"> & { problem: StackPostsFieldProblem }

type ContractError = ContractEnvelope["error"]
type OtherFieldError = Exclude<NonNullable<ContractError["fieldErrors"]>[number], ContractFieldError>
export type ApiFieldError = OtherFieldError | StackPostsFieldError
export type ApiErrorResponse = {
  error: Omit<ContractError, "fieldErrors"> & { fieldErrors?: ApiFieldError[] }
}

type SafeParseResult<T> = { success: true; data: T } | { success: false; error: unknown }

/** A known contract problem that stands in for `in_other_list` while the contract schema checks the rest. */
const STAND_IN = "duplicate" satisfies ContractFieldError["problem"]
const IN_OTHER_LIST = "in_other_list"

const isRecord = (value: unknown): value is Record<string, unknown> =>
  typeof value === "object" && value !== null && !Array.isArray(value)

const isInOtherList = (value: unknown) => isRecord(value) && value.problem === IN_OTHER_LIST

function standIn(value: unknown): unknown {
  return isInOtherList(value) && isRecord(value) ? { ...value, problem: STAND_IN } : value
}

function restore(item: ContractFieldError): StackPostsFieldError {
  return { ...item, problem: IN_OTHER_LIST }
}

function checkFieldError(input: unknown): SafeParseResult<StackPostsFieldError> {
  const parsed = contractFieldErrorSchema.safeParse(standIn(input))
  if (!parsed.success) return { success: false, error: parsed.error }
  return { success: true, data: isInOtherList(input) ? restore(parsed.data) : parsed.data }
}

function checkEnvelope(input: unknown): SafeParseResult<ApiErrorResponse> {
  const raw = isRecord(input) && isRecord(input.error) ? input.error.fieldErrors : undefined
  const marked = Array.isArray(raw) ? raw.map(isInOtherList) : []
  const prepared =
    Array.isArray(raw) && isRecord(input) && isRecord(input.error)
      ? { ...input, error: { ...input.error, fieldErrors: raw.map(standIn) } }
      : input
  const parsed = contractEnvelopeSchema.safeParse(prepared)
  if (!parsed.success) return { success: false, error: parsed.error }
  const { fieldErrors, ...rest } = parsed.data.error
  if (!fieldErrors) return { success: true, data: { error: rest } }
  const restored = fieldErrors.map((item, index): ApiFieldError => {
    if (!marked[index]) return item
    const stack = contractFieldErrorSchema.safeParse(item)
    return stack.success ? restore(stack.data) : item
  })
  return { success: true, data: { error: { ...rest, fieldErrors: restored } } }
}

function adapter<T>(check: (input: unknown) => SafeParseResult<T>) {
  return {
    safeParse: check,
    parse(input: unknown): T {
      const result = check(input)
      if (!result.success) throw result.error
      return result.data
    },
  }
}

/** `stackPostsFieldErrorSchema` with the Phase 3 problem `in_other_list`. */
export const stackPostsFieldErrorSchema = adapter(checkFieldError)
/** `apiErrorResponseSchema` whose Stack posts field errors may carry `in_other_list`. */
export const apiErrorResponseSchema = adapter(checkEnvelope)
