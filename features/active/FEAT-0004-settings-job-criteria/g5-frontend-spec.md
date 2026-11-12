# g5 Frontend spec delta: SEC-006 Job criteria save limit (web)

Run g5, branch `fix/sec-006-job-criteria-rate-limit`. Inputs: `g5-backend-spec.md`, `api-contract.r3.md` (contract v1.15.0), `copy-deck.md` C-JC-SAVE-ERR-API.

## TL;DR

- The web MSW contract handlers now know `too_many_requests` (429, "Too many requests. Wait a minute, then try again."). Web `tsc -b` passes; the exhaustive `Record<ApiErrorCode, …>` maps required it.
- One new page test pins the existing behaviour: a 429 job-criteria save shows the API message verbatim in the section alert, focuses the alert, keeps the unsaved input and stores nothing. No product code changed. The existing 4xx-with-message rule (C-JC-SAVE-ERR-API) already covers 429.
- Web tests, typecheck and lint pass.

## Changes

| Commit | File | Change |
|---|---|---|
| `1a9a078` | `apps/web/src/shared/testing/contract-handlers.ts` | Applied `.runs/g/g5/web-contract-handlers.patch`: `too_many_requests` in `ERROR_MESSAGES` and `ERROR_STATUS` (429). |
| `a856b63` | `apps/web/src/app/__tests__/job-criteria-settings.test.tsx` | New case in "Job criteria: failed saves": `SEC-006 (contract v1.15.0): a 429 too_many_requests shows the API message verbatim and keeps the unsaved input`. The MSW handler returns the contract envelope with status 429 and `Retry-After: 42`. |

The test passed on its first run. That is expected: it is a regression test for behaviour the UI already has. The task forbids product changes. The UI does not read `Retry-After`; the contract and copy deck do not ask it to.

## Verification evidence

Author: Frontend Engineer (g5). Directory: `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/g5`. Candidate: `a856b63` with a clean tree. File hashes (sha256, first 16 hex): `contract-handlers.ts` 374246e6ba7efcda, `job-criteria-settings.test.tsx` 806c43a549239659. Machine load was 33 to 49 during the runs. No timeouts happened.

| Check | Command | Time (UTC) | Exit | Result |
|---|---|---|---|---|
| Targeted test | `npx vitest run src/app/__tests__/job-criteria-settings.test.tsx -t "SEC-006"` (in `apps/web`) | 2026-10-22T12:34Z | 0 | 1 passed, 115 skipped |
| Web typecheck | `npx tsc -b` (in `apps/web`), before and after the commits | 2026-10-22T12:33Z, 12:36Z | 0 | No errors |
| Lint | `pnpm lint --force` | 2026-10-22T12:36Z | 0 | 3 of 3 tasks successful, 0 cached, no warnings or errors |
| Web tests | `pnpm --filter @eve/web test` | 2026-10-22T12:37Z to 12:39Z | 0 | 67 files, 1126 tests passed, 0 failed, 0 skipped |

Secret scan: grep of each staged diff for key, token, password, private-key, AWS and GitHub token patterns found no matches.

## Gherkin and contract coverage

| Source | Requirement | Test | Result |
|---|---|---|---|
| api-contract.r3 error table, 429 row | Web shows C-JC-SAVE-ERR-API with the message and keeps the input | the new SEC-006 case | Passed |
| copy-deck C-JC-SAVE-ERR-API | 4xx except 401 and 409 with a message: render `error.message` verbatim, no wrapper | same case asserts exact text `^Too many requests\. Wait a minute, then try again\.$` and no retry line | Passed |

## Known gaps and blockers

- No live-API check of the 429 path from the browser. Independent QA can drive 11 saves within 60 seconds against a running api.
- Blockers: none.

## Cost

Mode `reporting_only`. Estimate unavailable: this run had no shared feature estimate. Actual cost unavailable: no token or price telemetry is attributable to this run.
