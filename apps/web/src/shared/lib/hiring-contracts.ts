/**
 * EPIC-0007 Phase 1 contract exports, the one place the web reads them from.
 * Until the backend's `@eve/contracts` build lands, they come from the local
 * shim. INTEGRATION SWAP (one line): replace `"./hiring-contracts-shim"` below
 * with `"@eve/contracts"`, then delete `hiring-contracts-shim.ts` and its test.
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
} from "./hiring-contracts-shim"
