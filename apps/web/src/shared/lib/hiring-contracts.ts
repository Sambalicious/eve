/**
 * EPIC-0007 contract exports, the one place the web reads them from.
 * Phase 1 (contract v1.19.0) comes from `@eve/contracts`.
 *
 * Phase 3 (api-contract.r1.md, expected v1.20.0) comes from the local shim
 * until the backend's `@eve/contracts` build lands. INTEGRATION SWAP (one
 * line): replace `"./hiring-contracts-p3-shim"` in the second export below
 * with `"@eve/contracts"`, then delete `hiring-contracts-p3-shim.ts` and its
 * test. The names and shapes are the contract's, so no caller changes.
 */
export {
  buildHiringSearchGroups,
  HIRING_SEARCH_INPUTS_PATH,
  hiringFamilies,
  hiringHintTerms,
  hiringSearchInputsResponseSchema,
  resolveHiringFamily,
  ROLE_FAMILY_HIRING_PHRASES,
  type HiringHintPreferences,
  type HiringHintTerm,
  type HiringSearchGroup,
  type HiringSearchInputsResponse,
} from "@eve/contracts"

export {
  apiErrorResponseSchema,
  HIRING_ALERT_FEED_LIMIT,
  HIRING_ALERT_FEEDS_PATH,
  HIRING_FEED_VERIFICATION_PATH,
  HIRING_POSTS_PATH,
  hiringAlertFeedsResponseSchema,
  hiringPostsResponseSchema,
  stackPostsFieldErrorSchema,
  type ApiErrorResponse,
  type ApiFieldError,
  type HiringAlertFeedsResponse,
  type HiringPostsResponse,
  type StackPostsFieldError,
} from "./hiring-contracts-p3-shim"
