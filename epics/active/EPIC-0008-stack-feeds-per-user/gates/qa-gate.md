# EPIC-0008 QA gate (step 6a)

Verifier: QA gate session. I wrote none of the product code or the authored tests. I added no tests and committed nothing; the candidate is unchanged.
Candidate: `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0008`, branch `feat/epic-0008-stack-feeds-per-user`, HEAD `9db74885a4ebe69d93978211e62e11a054fb291a`, clean tree (before and after). Base `origin/main` `d5dbf1b`.
Input trees at HEAD: `gherkin/` `3b811d6c`, `api-contract.md` blob `4b602d2a`, `apps/` tree `4c54913d`.
Environment: macOS, Node 24.22.1 (nvm; the default shell Node is 26.6.0, so it was not used), pnpm, turbo 2.11.8, Playwright 1.64.1 (chromium), Docker Postgres 17 (e2e) and testcontainers Postgres 16 (API integration).
Artifacts: `.runs/epic-0008/qa-gate/` (`regression.log`, `web-rerun.log`, `e2e.log`, `e2e-rerun.log`, `map.mjs`, `map.json`, `manual-map.json`, `table.mjs`, `table.md`). Playwright traces are under `apps/e2e/test-results/` in the candidate worktree.

## TL;DR

- **Verdict: FAIL (not VERIFIED).**
- **Static checks and API:** typecheck and lint pass in all 4 packages. API passes 7,322 of 7,322 tests (220 files), including all 194 QA-authored specs and all 240 backend specs.
- **Web:** 1 test timed out in the full run (`job-criteria-postings.test.tsx`, a file EPIC-0008 does not touch). It passed 38 of 38 when rerun alone.
- **E2E: 272 passed, 4 failed out of 276.** All 4 fail again when rerun alone.
  - **HAF-21:** an unchanged EPIC-0007 test. It still turns on the Stack posts form with the legacy shared row, which EPIC-0008 deliberately no longer does. It is missing from the rewrite list (AC 8.2, `isolation:155/:164`, `copy-and-unchanged:178`).
  - **E8-10, E8-16, E8-24:** QA-authored journeys with harness defects. They contradict how the UI is approved to behave, and none points to a product defect.
- **Scenario mapping:** all 173 scenarios have at least one test. 166 pass in every tier that covers them. 7 depend on a failing e2e test or have an e2e-only gap, and 3 of those 7 also pass at the component and API tiers.
- **Earlier findings:**
  - F-1: the build meets the strict Gherkin reading through BE-9. The QA-authored test is looser than the backend test but still correct.
  - F-2: the test hook sits on a public method of a private field. It is a fragile seam, not a defect.
- **EPIC-0005/0007 rewrites:** they test EPIC-0008 behaviour and none is weakened. Several now assert more than before.

## Per-check verdicts

| # | Check | Verdict | Evidence |
|---|---|---|---|
| 1 | Affected scenarios (173) | **FAIL**: 166 pass in every tier; 7 scenarios depend on failing e2e tests (2 of them also have a partial e2e-only gap) | Scenario table below; mapper `qa-gate/map.mjs` |
| 2 | Regression `pnpm turbo run typecheck lint test --concurrency=1 --force --continue` | **PASS after one rerun** of a timeout in an unrelated file | See "Check 2" |
| 3 | E2E `pnpm --filter @eve/e2e e2e` (276) | **FAIL**: 272 passed, 4 failed; the 4 reproduce alone | See "Check 3" |

### Check 2: regression

- **Command:** run in the worktree root at 2026-10-28T04:27:30Z to 04:32:55Z, Node 24.22.1:
  - `pnpm --filter @eve/contracts build && pnpm turbo run typecheck lint test --concurrency=1 --force --continue`
- **Result:** 0 of 13 tasks cached. Tasks: 12 successful, 13 total. Failed: `@eve/web#test`. Time 5m20s.
  - turbo exit: the wrapper logged `EXIT 0`. Under `--continue`, turbo 2.11.8 returns 0 even when a task fails, so I counted the "Failed:" line, not the exit code.
- **Results per package:**
  - typecheck: contracts, api, web and e2e all pass.
  - lint: contracts, api, web and e2e all pass.
  - `@eve/contracts:test`: 16 files, 857 of 857 passed.
  - `@eve/api:test`: 220 files, 7,322 of 7,322 passed. This includes the 5 `qa-stack-feed-*` specs (194 tests), the 6 backend `stack-feed-*` and `daily-summary-stack-gate` specs, and every rewritten EPIC-0005/0007 file.
  - `@eve/web:test`: 129 files, 2,632 passed, 1 failed. The failure is `src/app/__tests__/job-criteria-postings.test.tsx:291` "@ac-6.4 the not-checked badge renders on rows loaded by Load more…". It timed out at the 5,000 ms limit. `git diff d5dbf1b..HEAD` does not touch this file.
  - `@eve/e2e:test` (node support tests): passed.
- **Solo rerun:**
  - Command: `pnpm exec vitest run src/app/__tests__/job-criteria-postings.test.tsx` (in `apps/web`), at 05:35Z.
  - Result: exit 0, 38 of 38 passed in 27.9 s.
  - Classification: load-related timeout, environment and not product. Log: `web-rerun.log`.

### Check 3: e2e

- **Port check first:** `lsof -i :5199` exited 1, so no listener was on the port. Global setup starts Vite with `--strictPort` from this worktree and builds `apps/api` from this worktree, so the run could not attach to another worktree's app. It used the default `E2E_WEB_PORT`.
- **Full run:**
  - Command: `pnpm --filter @eve/e2e e2e` (worktree root), 04:36Z to 04:47:45Z (11.8 min).
  - Result: `4 failed, 272 passed`, pnpm `Exit status 1`. The trailing `EXIT 0` in the log comes from the wrapper's echo after the redirect and does not reflect the test result.
  - Log: `qa-gate/e2e.log`. Report: `apps/e2e/playwright-report/`.
- **Solo rerun:**
  - Command: `pnpm --filter @eve/e2e exec playwright test tests/stack-feeds-per-user.epic8.spec.ts tests/hiring-alert-feeds.phase3.spec.ts -g "E8-10|E8-16|E8-24|HAF-21"`, at 04:53Z.
  - Result: `4 failed`, the same errors. Log: `qa-gate/e2e-rerun.log`.
- **Journeys that passed** on the real stack (Vite, the built api, Postgres 17, and the feed stand-in as the declared double):
  - E8-01 to E8-09, E8-11 to E8-15, E8-17 to E8-23, E8-25 to E8-30 (36 of 40 epic8 tests).
  - Every EPIC-0007 phase3 test except HAF-21, including HAF-18, HAF-20 and HP-05 (see QG-1).
  - Every older suite.

| Failing test | Error | Cause (from the snapshot and trace) | Classification |
|---|---|---|---|
| `hiring-alert-feeds.phase3.spec.ts:388` HAF-21 | `locator.fill` timeout on the Stack posts "Feed URL" field | The test seeds only `setSharedVerification(true)`. Under EPIC-0008 the Stack posts section correctly shows "You haven't recorded permitted use" and no form. That is the approved behaviour (`registration-gate:68`, `:86` row "the legacy shared record exists"). | Test defect: an unrewritten EPIC-0005/0007 test (AC 8.2) |
| `stack-feeds-per-user.epic8.spec.ts:224` E8-10 | C-SP-VERIFY-ERR-NET not shown within 10 s; the dialog stays at "Saving…" with Cancel disabled | `context.setOffline(true)` flips `navigator.onLine`, so TanStack Query pauses the mutation instead of failing it. This exact trap is documented in `check-this-job.phase2.spec.ts:505` (QA-G-02), which aborts the one request with a route instead. The product path is covered: component `stack-feeds-per-candidate.test.tsx` "SFOR:287" (network, 500, 4xx) passes. | Test defect (harness). Product network failure is not proven at the e2e tier. |
| `stack-feeds-per-user.epic8.spec.ts:297` E8-16 | `page.waitForResponse(POST)` timeout | After the 10th feed, the form shows "The limit is 10 Alert feeds. Remove one to add another." on the field and sends no POST. This is the client-side check from EPIC-0005, unchanged since `d5dbf1b` (`validation.ts:54`; web test "@ac-4.3 … an 11th is refused before any request"). The test expects an HTTP 400 that the approved UI never sends. The Gherkin outcomes still hold: 10 feeds, the limit refusal, and no request to the 11th URL. | Test defect (wrong oracle on how the page answers) |
| `stack-feeds-per-user.epic8.spec.ts:396` E8-24 | `locator.evaluate` timeout on region "Alert feeds" | While the dialog is open, the page regions are `aria-hidden`, so `getByRole("region", { name })` resolves to nothing. `check()` runs during the "record dialog" stage. | Test defect (harness). Component SFCU:28 (all surfaces) passes. Banned-wording coverage at the e2e tier is not proven for the dialog states. |

## Findings

- **BLOCKER[qa]: QG-1. HAF-21, an unchanged EPIC-0007 e2e test, fails because it still uses the legacy shared row as the Stack posts gate.**
  - Category: test defect (an unrewritten test in the AC 8.2 rewrite set).
  - Source task: [5b] Frontend/[5a] Backend rewrites (`b8e084c`, FE-5) together with [5e] QA authoring (`qa-tests.md` listed HAF-18/20/21 and HP-05 as rewrite candidates).
  - Authority: `stack-feed-isolation:155` ("no test expects the shared row to gate Stack posts registration…"), `:164`, and `copy-and-unchanged:178`.
  - Actual behaviour: `hiring-alert-feeds.phase3.spec.ts:388` fails. HAF-18 (`:351`), HAF-20 (`:371`) and HP-05 (`hiring-posts.phase3.spec.ts:102`) also seed `setSharedVerification(true)` for the Stack side. They pass only because their assertions do not need the Stack form. They violate `isolation:155` all the same.
  - Repro: the solo rerun command in Check 3 (HAF-21).
  - Required correction: in these 4 tests, replace `setSharedVerification(true)` with the own Stack posts record (`setOwnStackRecord(ADA.email)` from `support/stack-feed-db.ts`). Keep every assertion. Add them to the EPIC-0008 rewritten-test list.
  - Route: the test owner (e2e support files and phase3 specs) through the controller. This is not a product defect.
- **BLOCKER[qa]: QG-2. E8-10 uses `context.setOffline`, which pauses TanStack mutations, so the network-failure message never appears.**
  - Category: test defect (harness).
  - Source: [5e] QA authoring (`0674e74`).
  - Authority: `stack-feed-own-record:287`, row 1.
  - Required correction: inject the failure the way `check-this-job.phase2.spec.ts:505` (QA-G-02) does: abort the single PUT with `route.abort("internetdisconnected")`. Keep the assertions on the message, the kept input and the unchanged record.
- **BLOCKER[qa]: QG-3. E8-16 expects a POST and an HTTP 400 for the 11th feed. The approved UI refuses on the client with no request.**
  - Category: test defect (wrong oracle).
  - Source: [5e].
  - Authority: `registration-gate:151` ("refused with the EPIC-0005 limit refusal and no request was made to its URL") and the existing EPIC-0005 client limit check.
  - Required correction: for the 11th feed, fill and submit, then assert C-SP-FEED-ERR-LIMIT on the field, no POST to `/v1/stack-posts/alert-feeds`, and 10 stored feeds. Do not wait for a response.
- **BLOCKER[qa]: QG-4. E8-24 reads page regions by accessible name while the modal sets them `aria-hidden`.**
  - Category: test defect (harness).
  - Source: [5e].
  - Authority: `copy-and-unchanged:28`.
  - Required correction: while a dialog is open, scan the dialog and the toasts only, or locate the regions with `includeHidden` or by id (`#alert-feeds`). Keep the banned and retired lists unchanged.
- **INFO: QG-5 (F-1 resolved).** BE-9 adds `feedExists` before each feed's first request (`stack-posts-reader.ts:55`). The backend test `stack-feed-scheduled-reads.int-spec.ts:574` "SFS:296" asserts zero requests to SFEED_C, and it passes. The build therefore meets the strict Gherkin reading.
  - The QA-authored `qa-stack-feed-scheduled-read:704` asserts `<= 1` and passes. It is weaker than the build guarantees but not wrong.
  - The contract map row ("EPIC-0005 removal handling unchanged") is now stale against BE-9. This is a documentation note for the contract owner, not a gate failure.
- **INFO: QG-6 (F-2).** `qa-stack-feed-scheduled-read:497` patches `tenant.candidateIds`. `candidateIds()` is public on `TenantDatabase` (`tenant-database.ts:99`); only the `tenant` field on `StackPostsJobs` is private. The test depends on OD-6: the Stack loop is the first caller. It passes. The seam is fragile, but it is not a defect.
- **INFO: QG-7. Missing coverage at the e2e tier and on the registration path.**
  - `copy-and-unchanged:134` is covered for save, read and summary through `ai_call` and `spend_entry` counts. The registration step is covered only by the no-outbound `afterEach`, and no test asserts `ai_call` after a registration.
  - `isolation:144` ("Ada React"/"Bola Go" lists) has no matching e2e test. It is covered by `cross-candidate.int-spec:159` and the ISO:76 tests.
  - I did not add tests: both are low-risk, and the gate already fails on QG-1 to QG-4.
- **INFO: QG-8. Citation drift.** Several tests cite r0 line numbers for own-record (`:352` to `:471`, now `:355` to `:474`) and daily-summary (`:125` to `:176`). The mapper resolves both by scenario name. Updating the citations would help traceability, but no behaviour depends on them.
- **INFO: QG-9. `stack-posts-separation.spec.ts` was edited** (+35 lines, 0 removed: new guard (a) against naming the legacy table). Strictly, `copy-and-unchanged:141` says "without edits". Nothing was relaxed, so I report this for PM and Gherkin awareness only.

## Rewritten EPIC-0005/0007 assertions: review

I read every hunk in `git diff d5dbf1b..HEAD` for the 19 existing API test files and 4 web test files (84 removed assertion lines). Each one maps to a superseded scenario (gherkin README: HAF:697/701/706/710/715/783/788, DSH:222/319, r5 K6, the 0021-only migration tests). In every case, the old assertion was replaced by the EPIC-0008 rule. None was replaced by a weaker one.

Examples:
- **`cross-candidate` PUT:** the old test checked 404 and an empty table. The new one checks that the caller's own row is written and that A's row is byte-equal. It adds: an unknown `candidateId` key gets 400, A's gate is unchanged (`limit_reached` at 10), and A's basis is intact. GET now asserts `verification: null` for B, where it used to assert that B saw the shared record.
- **`stack-posts-isolation`, r5 K6 pair:** now asserts the per-Candidate row, null for the other Candidate, and `bad_request` instead of `not_found` for an invalid body.
- **`hiring-posts` and `qa-hiring-verification`, HAF:701/706/710/715:** each asserts a 200 response, the exact per-Candidate row, an empty legacy table, and the Hiring record unchanged. HAF:692/697 add a "no Stack posts row" assertion.
- **`stack-posts-races`:**
  - The first-verification race still runs over 20 rounds, now per Candidate under RLS.
  - The lock-timeout case holds the per-Candidate advisory lock. The old version held the shared row lock.
  - New: SRG:193, where a held legacy row must not delay registration (under 2.9 s).
- **`hiring-posts-reader` HAF:788 and `qa-hiring-scheduled-read` HAF:783:** the old tests expected a rejection. The new ones expect the run to resolve, with `result.stack[ada] === "failed"` and both Hiring feeds read once (AR-10).
- **0021-only migration tests (BE-13):** the migration list is filtered to `<= 0021`. These tests still exercise 0021 exactly as before, and 0022 has its own tests.
- **Web:** the old text strings were swapped for copy-deck strings. "Verified {date}: {basis}" became the date line plus an assertion that the basis is absent. Focus now moves to Feed URL (design S1/S2 step 6). HAF:697 adds "no Feed URL textbox".

The gap is the e2e rewrites. HAF-18, HAF-20, HAF-21 and HP-05 were listed but not rewritten (QG-1).

## Scenario → test table (173)

Tiers come from the citing files. The full citations are in `qa-gate/map.json`; the mapper matches `PREFIX:line` citations against r1 and r0 line numbers by scenario name, and `manual-map.json` holds 7 hand-resolved rows. "Pass" means every citing test passed in the run above. @manual: none (0 of 173 scenarios are tagged @manual).

| # | Scenario (feature:line r1) | Tiers | Citing tests (file:line, count) | Observed |
|---|---|---|---|---|
| 1 | daily-summary-stack-gate:25 With her own Stack posts record the summary shows her new posts and failing feeds | integration | daily-summary-stack-gate.int-spec.ts:139,140; qa-stack-feed-summary.int-spec.ts:120,121 | Pass |
| 2 | daily-summary-stack-gate:34 With her own Stack posts record and no new posts the part says so | integration | daily-summary-stack-gate.int-spec.ts:139,152; qa-stack-feed-summary.int-spec.ts:120,135 | Pass |
| 3 | daily-summary-stack-gate:41 An invited Candidate's summary shows her Stack posts parts on her own record | integration | daily-summary-stack-gate.int-spec.ts:139,159; qa-stack-feed-summary.int-spec.ts:120,141 | Pass |
| 4 | daily-summary-stack-gate:51 Without her own Stack posts record the Stack posts parts are left out, whatever other records exist | integration | daily-summary-stack-gate.int-spec.ts:171,177; qa-stack-feed-summary.int-spec.ts:152 | Pass |
| 5 | daily-summary-stack-gate:68 The summary reads no shared verification row | integration | daily-summary-stack-gate.int-spec.ts:204,205; qa-stack-feed-summary.int-spec.ts:191,205 | Pass |
| 6 | daily-summary-stack-gate:77 The summary renders when the legacy shared record is unreadable | integration | daily-summary-stack-gate.int-spec.ts:204,217; qa-stack-feed-summary.int-spec.ts:191,192 | Pass |
| 7 | daily-summary-stack-gate:86 The search links are built whatever the records say | integration | daily-summary-stack-gate.int-spec.ts:229,235; qa-stack-feed-summary.int-spec.ts:212,218 | Pass |
| 8 | daily-summary-stack-gate:102 The Stack posts parts follow only her Stack posts record and the Hiring posts part only her Hiring record | integration | daily-summary-stack-gate.int-spec.ts:229,248; qa-stack-feed-summary.int-spec.ts:212,218 | Pass |
| 9 | daily-summary-stack-gate:118 With her own Stack posts record the Stack posts parts are byte-identical to EPIC-0005's verified output | integration | daily-summary-stack-gate.int-spec.ts:261,262,273; qa-stack-feed-summary.int-spec.ts:240,246 | Pass |
| 10 | daily-summary-stack-gate:126 Without her own Stack posts record the summary is byte-identical to EPIC-0005's unverified output | integration | daily-summary-stack-gate.int-spec.ts:261,262,273; qa-stack-feed-summary.int-spec.ts:240,264 | Pass |
| 11 | daily-summary-stack-gate:136 Another Candidate's Stack posts record does not add Stack posts parts to her summary | integration | daily-summary-stack-gate.int-spec.ts:171,189; qa-stack-feed-summary.int-spec.ts:152,175 | Pass |
| 12 | daily-summary-stack-gate:144 Her missing record does not remove the Stack posts parts from another Candidate's summary | integration | daily-summary-stack-gate.int-spec.ts:171,197; qa-stack-feed-summary.int-spec.ts:183 | Pass |
| 13 | daily-summary-stack-gate:151 Each Candidate's summary lists only her own Stack posts and failing feeds | integration | daily-summary-stack-gate.int-spec.ts:282,283; qa-stack-feed-summary.int-spec.ts:279,280 | Pass |
| 14 | daily-summary-stack-gate:161 No summary contains a permitted-use basis | integration | daily-summary-stack-gate.int-spec.ts:282,294; qa-stack-feed-summary.int-spec.ts:279,292 | Pass |
| 15 | daily-summary-stack-gate:169 A record saved just before the summary is built gates that summary | integration | daily-summary-stack-gate.int-spec.ts:318,319; qa-stack-feed-summary.int-spec.ts:316,317 | Pass |
| 16 | daily-summary-stack-gate:178 A Stack post stored by her own read while her summary renders appears in exactly one summary | integration | daily-summary-stack-gate.int-spec.ts:318,327 | Pass |
| 17 | sf-copy-and-unchanged:28 No Stack posts surface names another person or a shared record | component | stack-feeds-per-candidate.test.tsx:572,601 | FAIL (e2e E8-24 test defect; component SFCU:28 pass) |
| 18 | sf-copy-and-unchanged:46 The 409 alert_feeds_not_verified message names no other person or shared record | integration | qa-stack-feed-registration.int-spec.ts:195,226; stack-feed-registration-gate.int-spec.ts:141,151 | Pass |
| 19 | sf-copy-and-unchanged:54 The Stack posts parts of the daily summary name no other person or shared record | e2e, integration | daily-summary-stack-gate.int-spec.ts:282,306; qa-stack-feed-summary.int-spec.ts:279,303; stack-feeds-per-user.epic8.spec.ts:395 | Pass |
| 20 | sf-copy-and-unchanged:66 The Stack posts copy object holds no banned wording | component, e2e | stack-feeds-per-candidate.test.tsx:611; stack-feeds-per-user.epic8.spec.ts:395 | Pass |
| 21 | sf-copy-and-unchanged:72 The Stack posts Alert feeds section has no control or link that points to another person or the Hiring record | component | stack-feeds-per-candidate.test.tsx:138 | Pass |
| 22 | sf-copy-and-unchanged:81 The not-recorded state says she has not recorded her own check and offers the record action | component, e2e | stack-feeds-per-candidate.test.tsx:101,106; stack-posts-alert-feeds.test.tsx:50; stack-feeds-per-user.epic8.spec.ts:374 | Pass |
| 23 | sf-copy-and-unchanged:91 The Posts empty state before her own record points to her own record action | component | stack-feeds-per-candidate.test.tsx:539 | Pass |
| 24 | sf-copy-and-unchanged:101 The global pause note does not tell an invitee to resume automation | component, e2e | stack-feeds-per-candidate.test.tsx:559,566; stack-feeds-per-user.epic8.spec.ts:395 | Pass |
| 25 | sf-copy-and-unchanged:110 The Operator and an invited Candidate without a record see the same not-recorded text and action | component | stack-feeds-per-candidate.test.tsx:101,125 | Pass |
| 26 | sf-copy-and-unchanged:119 Across every Stack posts action the only outbound host is the Google Alerts feed host | e2e, integration | qa-stack-feed-own-record.int-spec.ts:102; stack-feeds-per-user.epic8.spec.ts:519 | Pass |
| 27 | sf-copy-and-unchanged:134 The EPIC-0008 changes call no AI and record no spend | integration | stack-feed-own-record:377 SOR:364 (ai_call/spend_entry empty); qa-stack-feed-own-record:356; stack-feed-scheduled-reads:364 SFS:163; qa-stack-feed-scheduled-read:426; stack-posts-summary:232,261 (no ai_call on summary) | Pass (registration path asserts no outbound, not ai_call: gap noted) |
| 28 | sf-copy-and-unchanged:141 The outbound allowlist and separation tests pass unchanged | unit, integration | alert-feed-http, outbound/allowlist suites unchanged and passing; stack-posts-separation.spec.ts passing but EDITED (+35 lines, 0 removed: new guard (a)) | Pass with note (separation spec gained assertions, none removed) |
| 29 | sf-copy-and-unchanged:149 Hiring Alert feed registration still follows only her own Hiring record | e2e | stack-feeds-per-user.epic8.spec.ts:458 | Pass |
| 30 | sf-copy-and-unchanged:156 Hiring reads still follow only her own Hiring record | integration | stack-feed-scheduled-reads.int-spec.ts:667 | Pass |
| 31 | sf-copy-and-unchanged:163 The Hiring permitted-use panel, save and response are unchanged | e2e, component | epic8 E8-28 (P3 panel text, C-HP-VERIFY-SAVED, keys feeds/limit/verification); hiring-alert-feeds.phase3 HAF-01..HAF-08 pass; hiring-alert-feeds.test.tsx | Pass |
| 32 | sf-copy-and-unchanged:171 The EPIC-0008 migration changes no Hiring record, Hiring Alert feed or Hiring post | integration | qa-stack-feed-migration.int-spec.ts:129; stack-feed-migration.int-spec.ts:122 | Pass |
| 33 | sf-copy-and-unchanged:178 The EPIC-0007 Hiring suites pass unchanged except the shared-record scenarios EPIC-0008 supersedes | e2e, integration, component | hiring-alert-feeds.phase3.spec.ts:388 HAF-21 FAILS (needs rewrite, not in the rewritten list); all API/web EPIC-0007 suites pass | FAIL (HAF-21) |
| 34 | sf-isolation:18 A Candidate-scoped database session sees only her own Stack posts record | integration | qa-stack-feed-own-record.int-spec.ts:477,491; stack-feed-isolation.int-spec.ts:45,46 | Pass |
| 35 | sf-isolation:25 A database session with no Candidate scope reads no Stack posts record | integration | qa-stack-feed-own-record.int-spec.ts:491; stack-feed-isolation.int-spec.ts:45,55 | Pass |
| 36 | sf-isolation:31 A write in her scope that names another Candidate is refused | integration | qa-stack-feed-own-record.int-spec.ts:504,519; stack-feed-isolation.int-spec.ts:45,66 | Pass |
| 37 | sf-isolation:45 The table owner role is not used at runtime to bypass the policy | integration | qa-stack-feed-own-record.int-spec.ts:526; stack-feed-isolation.int-spec.ts:45,77 | Pass |
| 38 | sf-isolation:53 The save takes no id and writes only the caller's row | integration | qa-stack-feed-own-record.int-spec.ts:533; stack-feed-own-record.int-spec.ts:497,498 | Pass |
| 39 | sf-isolation:62 An attempt to aim the save at another Candidate is refused and changes nothing | integration | qa-stack-feed-own-record.int-spec.ts:239,533; stack-feed-own-record.int-spec.ts:497,512 | Pass |
| 40 | sf-isolation:76 The Alert feeds list never shows or counts another Candidate's record | integration | qa-stack-feed-own-record.int-spec.ts:542; stack-feed-own-record.int-spec.ts:166,185 | Pass |
| 41 | sf-isolation:85 The Stack posts and Hiring records are stored separately per Candidate | integration | qa-stack-feed-own-record.int-spec.ts:392; stack-feed-own-record.int-spec.ts:410,443 | Pass |
| 42 | sf-isolation:92 A save of either record reads nothing from the other | integration | qa-stack-feed-own-record.int-spec.ts:392,417,424; stack-feed-own-record.int-spec.ts:410,450 | Pass |
| 43 | sf-isolation:101 The RLS coverage test lists the per-Candidate Stack posts verification table | integration | stack-feed-isolation.int-spec.ts:85,86 | Pass |
| 44 | sf-isolation:107 The cross-Candidate isolation suite includes the Stack posts save and list | integration | stack-feed-isolation.int-spec.ts:85,92 | Pass |
| 45 | sf-isolation:114 EPIC-0002 Candidate deletion removes her Stack posts record with her other data | integration | qa-stack-feed-own-record.int-spec.ts:549; stack-feed-isolation.int-spec.ts:101 | Pass |
| 46 | sf-isolation:123 A records and B is still refused and not read on A's record | e2e, integration | qa-stack-feed-registration.int-spec.ts:232; stack-feed-registration-gate.int-spec.ts:109; stack-feed-scheduled-reads.int-spec.ts:211,261; stack-feeds-per-user.epic8.spec.ts:256 | Pass |
| 47 | sf-isolation:134 B records and both are read in the same scheduled run, each into her own Stack posts | integration | stack-feed-scheduled-reads.int-spec.ts:145 | Pass |
| 48 | sf-isolation:144 A Candidate never sees another Candidate's Stack posts or Alert feeds | integration, e2e(partial) | cross-candidate.int-spec:159 GET stack posts B-only; stack-feed-own-record:185 ISO:76; qa-stack-feed-own-record:542; epic8 E8-06 | Pass (no e2e of exactly 'Ada React'/'Bola Go' lists) |
| 49 | sf-isolation:155 Tests that asserted the Operator-only save or the shared row now assert the per-Candidate rule | all | grep: no test expects invitee PUT 404; stack-posts-races per-Candidate (pass); BUT hiring-alert-feeds.phase3 HAF-18/20/21 and hiring-posts.phase3 HP-05 still seed setSharedVerification(true) to enable Stack posts; HAF-21 fails | FAIL (shared row still used as the Stack gate in 4 e2e tests; HAF-21 fails) |
| 50 | sf-isolation:164 Every EPIC-0005 and EPIC-0007 test that does not depend on the shared row or the Operator-only save passes unchanged | all | turbo regression (API 7322/7322, web 2633 after rerun, contracts 857); e2e 272/276 | FAIL (HAF-21 unchanged EPIC-0007 e2e fails) |
| 51 | sf-migration:21 The legacy row is copied unchanged into the single Operator's own record | integration | qa-stack-feed-migration.int-spec.ts:96,97; stack-feed-migration.int-spec.ts:90 | Pass |
| 52 | sf-migration:30 No invited Candidate gets a copied record | integration | qa-stack-feed-migration.int-spec.ts:96,113; stack-feed-migration.int-spec.ts:105; role-relevance-migration.epic-0006.int-spec.ts:154,165 | Pass |
| 53 | sf-migration:43 After the migration the Operator's section shows her original date and basis | integration | stack-feed-migration.int-spec.ts:248; role-relevance-migration.epic-0006.int-spec.ts:180; qa-stack-feed-scheduled-read.int-spec.ts:263,340 | Pass |
| 54 | sf-migration:53 The Operator's live feeds are read at the next scheduled run with no action from her | integration | stack-feed-scheduled-reads.int-spec.ts:573,628; role-relevance-migration.epic-0006.int-spec.ts:180 | Pass |
| 55 | sf-migration:63 The Operator can still register a new feed after the migration with no new record | e2e, integration | qa-stack-feed-registration.int-spec.ts:161; stack-feeds-per-user.epic8.spec.ts:365; role-relevance-migration.epic-0006.int-spec.ts:218,227 | Pass |
| 56 | sf-migration:72 The Operator's copied record does not touch her Hiring record | integration | qa-stack-feed-migration.int-spec.ts:96,129; stack-feed-migration.int-spec.ts:122; role-relevance-migration.epic-0006.int-spec.ts:237 | Pass |
| 57 | sf-migration:82 With no legacy row the migration creates no record | integration | qa-stack-feed-migration.int-spec.ts:145,146; stack-feed-migration.int-spec.ts:153 | Pass |
| 58 | sf-migration:90 With other than exactly one Operator the migration copies nothing | integration | qa-stack-feed-migration.int-spec.ts:145,152,160(+1); stack-feed-migration.int-spec.ts:171; role-relevance-migration.epic-0006.int-spec.ts:265,266 | Pass |
| 59 | sf-migration:104 Without a copied record the Operator records her check once, like everyone else | integration | stack-feed-scheduled-reads.int-spec.ts:270,285 | Pass |
| 60 | sf-migration:113 An Operator whose identity state is not active still gets the copy | e2e, integration | qa-stack-feed-migration.int-spec.ts:96,121; stack-feed-migration.int-spec.ts:114; role-relevance-migration.epic-0006.int-spec.ts:286; qa-stack-feed-scheduled-read.int-spec.ts:263,352; stack-feeds-per-user.epic8.spec.ts:310 | Pass |
| 61 | sf-migration:122 An invitee's feeds registered before the migration are kept and are not read | integration | qa-stack-feed-registration.int-spec.ts:320; stack-feed-scheduled-reads.int-spec.ts:573,641; role-relevance-migration.epic-0006.int-spec.ts:295,308 | Pass |
| 62 | sf-migration:133 An invitee with legacy feeds sees the saved-feeds panel and a read-only feed list | component, integration | qa-stack-feed-registration.int-spec.ts:320,321; stack-feeds-per-candidate.test.tsx:410,411; role-relevance-migration.epic-0006.int-spec.ts:318 | Pass |
| 63 | sf-migration:143 The saved-feeds panel body counts her feeds, singular and plural | component, integration | stack-feeds-per-candidate.test.tsx:440; role-relevance-migration.epic-0006.int-spec.ts:330,337 | Pass |
| 64 | sf-migration:155 Removing a legacy feed without a record works, and removing the last one switches the panel body | component, integration | qa-stack-feed-registration.int-spec.ts:320,328; stack-feeds-per-candidate.test.tsx:447,460 | Pass |
| 65 | sf-migration:163 After she records her check, the read-only list gains the form | component, integration | role-relevance-migration.epic-0006.int-spec.ts:360; stack-feeds-per-candidate.test.tsx:470 | Pass |
| 66 | sf-migration:170 Legacy Stack posts without a record show a note above the list on every page | component, integration | stack-feeds-per-candidate.test.tsx:483; role-relevance-migration.epic-0006.int-spec.ts:373,374 | Pass |
| 67 | sf-migration:177 With her own record the Posts note is not shown | component, integration | stack-feeds-per-candidate.test.tsx:410,504; role-relevance-migration.epic-0006.int-spec.ts:389; qa-stack-feed-scheduled-read.int-spec.ts:263,300 | Pass |
| 68 | sf-migration:183 After the invitee records her own check, the next scheduled run reads her legacy feeds | component, integration | stack-feed-scheduled-reads.int-spec.ts:270,271; role-relevance-migration.epic-0006.int-spec.ts:397,412; role-relevance-board.epic-0006.test.tsx:111 | Pass |
| 69 | sf-migration:193 An invitee's legacy feeds count toward her limit of 10 | integration | qa-stack-feed-registration.int-spec.ts:294,313; stack-feed-registration-gate.int-spec.ts:237,256; role-relevance-migration.epic-0006.int-spec.ts:412 | Pass |
| 70 | sf-migration:201 The migration deletes no Alert feed, Stack post or read run | integration | qa-stack-feed-migration.int-spec.ts:179,180; stack-feed-migration.int-spec.ts:180; role-relevance-migration.epic-0006.int-spec.ts:438 | Pass |
| 71 | sf-migration:211 The legacy shared row is left unchanged by the migration | integration | qa-stack-feed-migration.int-spec.ts:179,180; stack-feed-migration.int-spec.ts:98 | Pass |
| 72 | sf-migration:217 No application request or job reads or writes the legacy shared record after EPIC-0008 | integration | qa-stack-feed-scheduled-read.int-spec.ts:373; qa-stack-feed-summary.int-spec.ts:191; stack-feed-own-record.int-spec.ts:522,523; stack-feed-scheduled-reads.int-spec.ts:652 | Pass |
| 73 | sf-migration:226 A save of her own record never changes the legacy shared row | integration | qa-stack-feed-own-record.int-spec.ts:392,429; role-relevance-migration.epic-0006.int-spec.ts:438; stack-feed-own-record.int-spec.ts:522,537 | Pass |
| 74 | sf-migration:233 Deleting the legacy shared row has no effect on any Candidate after EPIC-0008 | integration | qa-stack-feed-own-record.int-spec.ts:437; qa-stack-feed-scheduled-read.int-spec.ts:363; stack-feed-own-record.int-spec.ts:522,545; stack-feed-scheduled-reads.int-spec.ts:573,652 | Pass |
| 75 | sf-migration:244 The down migration drops the new table and leaves the legacy row as it was | integration | qa-stack-feed-migration.int-spec.ts:208,209; stack-feed-migration.int-spec.ts:207 | Pass |
| 76 | sf-migration:252 Up, down, up leaves the same copied record | integration | qa-stack-feed-migration.int-spec.ts:208; stack-feed-migration.int-spec.ts:223; role-relevance-migration.epic-0006.int-spec.ts:456,457 | Pass |
| 77 | sf-migration:261 The per-Candidate table enforces the EPIC-0005 column rules | integration | qa-stack-feed-migration.int-spec.ts:228,244,255(+1); stack-feed-isolation.int-spec.ts:123,135,140; role-relevance-migration.epic-0006.int-spec.ts:467,473 | Pass |
| 78 | sf-migration:276 The table holds at most one row per Candidate | integration | qa-stack-feed-migration.int-spec.ts:228,264; stack-feed-isolation.int-spec.ts:123,147 | Pass |
| 79 | sf-migration:284 Deleting a Candidate deletes her Stack posts record | integration | qa-stack-feed-own-record.int-spec.ts:549; stack-feed-isolation.int-spec.ts:123,153; performance.epic-0006.int-spec.ts:79 | Pass |
| 80 | sf-migration:291 The per-Candidate table has forced row-level security with one Candidate policy | integration | qa-stack-feed-own-record.int-spec.ts:477,478; stack-feed-migration.int-spec.ts:275; performance.epic-0006.int-spec.ts:92 | Pass |
| 81 | sf-migration:301 The migration runs in the normal deploy with no manual step | integration | qa-stack-feed-migration.int-spec.ts:87,280; stack-feed-migration.int-spec.ts:236 | Pass |
| 82 | sf-migration:309 Running migrations again after EPIC-0008 changes nothing | integration | qa-stack-feed-migration.int-spec.ts:87,280,308; stack-feed-migration.int-spec.ts:258 | Pass |
| 83 | sf-migration:319 A scheduled run that starts while the deploy migrates reads the Operator either on the old rule or the new, never neither | integration | stack-feed-scheduled-reads.int-spec.ts:573,628 | Pass |
| 84 | sf-own-record:35 Any Candidate records her own Stack posts check from the Alert feeds section | component, e2e, integration | qa-stack-feed-own-record.int-spec.ts:118; stack-feed-own-record.int-spec.ts:108,112; stack-feeds-per-candidate.test.tsx:161; stack-feeds-per-user.epic8.spec.ts:69 | Pass |
| 85 | sf-own-record:52 "Record permitted use" opens the EPIC-0005 dialog with an empty basis | component | stack-feeds-per-candidate.test.tsx:147 | Pass |
| 86 | sf-own-record:65 The basis is stored trimmed | integration | qa-stack-feed-own-record.int-spec.ts:118; stack-feed-own-record.int-spec.ts:108,125 | Pass |
| 87 | sf-own-record:73 With her own record the section shows her date and an Update button, and not the basis | component | stack-feeds-per-candidate.test.tsx:203 | Pass |
| 88 | sf-own-record:82 "Update" opens the dialog pre-filled with her own record | component | stack-feeds-per-candidate.test.tsx:216 | Pass |
| 89 | sf-own-record:90 A save from "Update" replaces her earlier record | component, integration | qa-stack-feed-own-record.int-spec.ts:183; stack-feed-own-record.int-spec.ts:108,133; stack-feeds-per-candidate.test.tsx:224 | Pass |
| 90 | sf-own-record:104 Updating her record keeps her Stack posts Alert feeds and Stack posts | integration | qa-stack-feed-own-record.int-spec.ts:171; stack-feed-own-record.int-spec.ts:108,140 | Pass |
| 91 | sf-own-record:113 Cancel discards edits in the dialog | component | stack-feeds-per-candidate.test.tsx:243,255 | Pass |
| 92 | sf-own-record:123 The Alert feeds list returns her own record as verification | integration | qa-stack-feed-own-record.int-spec.ts:118; stack-feed-own-record.int-spec.ts:108,152 | Pass |
| 93 | sf-own-record:129 The Alert feeds list returns verification null when she has no record, whatever other records exist | component, integration | qa-stack-feed-own-record.int-spec.ts:166; stack-feed-own-record.int-spec.ts:166,180; stack-feeds-per-candidate.test.tsx:101,106,552 | Pass |
| 94 | sf-own-record:146 The Alert feeds list has exactly the fields verification, feeds and limit and no role field | integration | qa-stack-feed-own-record.int-spec.ts:118,145; stack-feed-own-record.int-spec.ts:108,157 | Pass |
| 95 | sf-own-record:153 Another Candidate's update never changes her Alert feeds list | integration | qa-stack-feed-own-record.int-spec.ts:193; stack-feed-own-record.int-spec.ts:166,192 | Pass |
| 96 | sf-own-record:162 The Stack posts permitted-use save has no role check | integration | hiring-posts.int-spec.ts:435; qa-hiring-verification.int-spec.ts:362; qa-stack-feed-own-record.int-spec.ts:118,131; stack-feed-own-record.int-spec.ts:201,202 | Pass |
| 97 | sf-own-record:169 An invited Candidate who saves a valid record is not told the record was not found | component, integration | qa-stack-feed-own-record.int-spec.ts:118; stack-feed-own-record.int-spec.ts:201,202; stack-feeds-per-candidate.test.tsx:161 | Pass |
| 98 | sf-own-record:177 Field errors are returned to every Candidate, Operator or invitee | integration | qa-stack-feed-own-record.int-spec.ts:204; stack-feed-own-record.int-spec.ts:201,233 | Pass |
| 99 | sf-own-record:201 A refused field shows its error in the dialog, keeps the input and saves nothing | component, e2e, integration | stack-feed-own-record.int-spec.ts:242,250; stack-feeds-per-candidate.test.tsx:271,279; stack-feeds-per-user.epic8.spec.ts:191 | Pass |
| 100 | sf-own-record:220 Every field error is shown at once after one submit | component, integration | stack-feed-own-record.int-spec.ts:242,256; stack-feeds-per-candidate.test.tsx:271,298 | Pass |
| 101 | sf-own-record:229 An invalid update keeps her earlier record | component, integration | qa-stack-feed-own-record.int-spec.ts:204,226; stack-feed-own-record.int-spec.ts:242,264; stack-feeds-per-candidate.test.tsx:271,309 | Pass |
| 102 | sf-own-record:237 A malformed save body is refused as a plain bad request | integration | qa-stack-feed-own-record.int-spec.ts:204,239; stack-feed-own-record.int-spec.ts:242,276 | Pass |
| 103 | sf-own-record:254 The date may be today in WAT but not tomorrow in WAT | integration | qa-stack-feed-own-record.int-spec.ts:204,255; stack-feed-own-record.int-spec.ts:242,291 | Pass |
| 104 | sf-own-record:269 Basis length is measured in code points after trimming | integration | qa-stack-feed-own-record.int-spec.ts:204,267,275; stack-feed-own-record.int-spec.ts:242,306 | Pass |
| 105 | sf-own-record:287 A failed save shows the right message, keeps the input and changes nothing | component | stack-feeds-per-candidate.test.tsx:271,335 | FAIL (e2e E8-10 test defect; component SFOR:287 5 rows pass) |
| 106 | sf-own-record:305 A save without a session or a valid CSRF token is refused and records nothing | integration | qa-stack-feed-own-record.int-spec.ts:280; stack-feed-own-record.int-spec.ts:313,320 | Pass |
| 107 | sf-own-record:318 A save with an expired session is refused and records nothing | integration | qa-stack-feed-own-record.int-spec.ts:280,299; stack-feed-own-record.int-spec.ts:313,326 | Pass |
| 108 | sf-own-record:326 A Candidate whose access is revoked cannot save a Stack posts record | integration | qa-stack-feed-own-record.int-spec.ts:280,308; stack-feed-own-record.int-spec.ts:313,335 | Pass |
| 109 | sf-own-record:334 The Stack posts Alert feeds list without a session is refused | integration | qa-stack-feed-own-record.int-spec.ts:280,295; stack-feed-own-record.int-spec.ts:313,345 | Pass |
| 110 | sf-own-record:342 Her recorded Stack posts check cannot be deleted | component, integration | qa-stack-feed-own-record.int-spec.ts:318; stack-feed-own-record.int-spec.ts:350; stack-feeds-per-candidate.test.tsx:263 | Pass |
| 111 | sf-own-record:355 The Stack posts permitted-use save works during both pauses | component, integration | qa-stack-feed-own-record.int-spec.ts:346; stack-feed-own-record.int-spec.ts:367,371; stack-feeds-per-candidate.test.tsx:353 | Pass |
| 112 | sf-own-record:367 Recording or updating the check makes no outbound request, calls no AI and spends nothing | integration | qa-stack-feed-own-record.int-spec.ts:102,346,356; stack-feed-own-record.int-spec.ts:367,377 | Pass |
| 113 | sf-own-record:378 The basis is never logged | integration | qa-stack-feed-own-record.int-spec.ts:346,363; stack-feed-own-record.int-spec.ts:367,386 | Pass |
| 114 | sf-own-record:387 The basis is returned only to its author | integration | qa-stack-feed-own-record.int-spec.ts:346,373; stack-feed-own-record.int-spec.ts:367,395 | Pass |
| 115 | sf-own-record:396 The success toast does not contain the basis | component | stack-feeds-per-candidate.test.tsx:362 | Pass |
| 116 | sf-own-record:404 Saving her Stack posts record never creates or changes her Hiring record | component, e2e, integration | hiring-posts.int-spec.ts:444; qa-hiring-verification.int-spec.ts:371; qa-stack-feed-own-record.int-spec.ts:392,393; stack-feed-own-record.int-spec.ts:410,411; stack-feeds-per-candidate.test.tsx:638,660; stack-feeds-per-user.epic8.spec.ts:458 | Pass |
| 117 | sf-own-record:412 Updating her Stack posts record leaves her Hiring record unchanged | component, integration | qa-stack-feed-own-record.int-spec.ts:399; stack-feed-own-record.int-spec.ts:410,419; stack-feeds-per-candidate.test.tsx:638,660 | Pass |
| 118 | sf-own-record:419 Saving her Hiring record never creates or changes her Stack posts record | component, integration | qa-stack-feed-own-record.int-spec.ts:407; stack-feed-own-record.int-spec.ts:410,428; hiring-alert-feeds.test.tsx:796,798; stack-feeds-per-candidate.test.tsx:638,672,687 | Pass |
| 119 | sf-own-record:427 Updating her Hiring record leaves her Stack posts record unchanged | integration | qa-stack-feed-own-record.int-spec.ts:407; stack-feed-own-record.int-spec.ts:410,435 | Pass |
| 120 | sf-own-record:433 Each list's section state follows only its own record | component | stack-feeds-per-candidate.test.tsx:638,644 | Pass |
| 121 | sf-own-record:449 Saving the same record twice leaves one record with a newer update time | integration | qa-stack-feed-own-record.int-spec.ts:183; stack-feed-own-record.int-spec.ts:461,462 | Pass |
| 122 | sf-own-record:456 Double-activating "Save permitted use" leaves one record | component, integration | stack-feed-own-record.int-spec.ts:461,471; stack-feeds-per-candidate.test.tsx:372 | Pass |
| 123 | sf-own-record:466 When two saves of her record race, the last successful save wins with no conflict prompt | component, integration | qa-stack-feed-own-record.int-spec.ts:448,449; stack-feed-own-record.int-spec.ts:461,477; stack-feeds-per-candidate.test.tsx:395 | Pass |
| 124 | sf-own-record:474 Two Candidates saving at the same moment each get only their own record | integration | qa-stack-feed-own-record.int-spec.ts:448,458; stack-feed-own-record.int-spec.ts:461,484 | Pass |
| 125 | sf-registration-gate:27 A Candidate with her own Stack posts record registers a Stack posts Alert feed | component, e2e, integration | qa-stack-feed-registration.int-spec.ts:161; stack-feed-registration-gate.int-spec.ts:109,113; stack-feeds-per-candidate.test.tsx:512,513; stack-feeds-per-user.epic8.spec.ts:256 | Pass |
| 126 | sf-registration-gate:42 An invited Candidate registers with her own record while the legacy shared record does not exist | integration | qa-stack-feed-registration.int-spec.ts:161,174; stack-feed-registration-gate.int-spec.ts:109,123 | Pass |
| 127 | sf-registration-gate:50 Recording her own check unlocks registration without a reload | component | stack-feeds-per-candidate.test.tsx:161,187 | Pass |
| 128 | sf-registration-gate:60 Registering without her own record is refused with 409 and nothing is fetched | integration | qa-stack-feed-registration.int-spec.ts:195; stack-feed-registration-gate.int-spec.ts:141,142 | Pass |
| 129 | sf-registration-gate:68 Without her own record the registration form is unavailable and the section offers the record action | component | stack-feeds-per-candidate.test.tsx:101,106 | Pass |
| 130 | sf-registration-gate:76 A registration refused for no own record from a stale page shows the API message and re-reads the list | component, integration | stack-feed-registration-gate.int-spec.ts:141,142; stack-feeds-per-candidate.test.tsx:512,523 | Pass |
| 131 | sf-registration-gate:86 No record other than her own enables her registration | integration | qa-stack-feed-registration.int-spec.ts:195; stack-feed-registration-gate.int-spec.ts:141,172 | Pass |
| 132 | sf-registration-gate:103 The Operator is refused like anyone else when she has no Stack posts record of her own | integration | qa-stack-feed-registration.int-spec.ts:195,219; stack-feed-registration-gate.int-spec.ts:141,180 | Pass |
| 133 | sf-registration-gate:113 When several refusals apply, the own-record 409 comes before limit, duplicate and in_other_list | integration | qa-stack-feed-registration.int-spec.ts:238; stack-feed-registration-gate.int-spec.ts:187,192,198(+3) | Pass |
| 134 | sf-registration-gate:130 A registration with both a field error and no own record is refused for the field error first | integration | qa-stack-feed-registration.int-spec.ts:238,278; stack-feed-registration-gate.int-spec.ts:187,225 | Pass |
| 135 | sf-registration-gate:137 Session and CSRF refusals come before the own-record refusal | integration | qa-stack-feed-registration.int-spec.ts:238,285; stack-feed-registration-gate.int-spec.ts:187,232 | Pass |
| 136 | sf-registration-gate:151 An invited Candidate with her own record reaches the 10th feed and is refused the 11th | integration | qa-stack-feed-registration.int-spec.ts:294,295; stack-feed-registration-gate.int-spec.ts:237,238 | FAIL (e2e E8-16 test defect; API SRG:151 + qa registration pass) |
| 137 | sf-registration-gate:158 Another Candidate's 10 feeds do not count toward her limit | integration | qa-stack-feed-registration.int-spec.ts:294,305; stack-feed-registration-gate.int-spec.ts:237,248 | Pass |
| 138 | sf-registration-gate:168 A registration racing her first Stack posts save never stores a feed without her record | integration | qa-stack-feed-registration.int-spec.ts:343,344,368; stack-feed-registration-gate.int-spec.ts:264,265 | Pass |
| 139 | sf-registration-gate:177 Over 20 simultaneous save-and-register pairs, a feed is never half-stored | integration | qa-stack-feed-registration.int-spec.ts:383; stack-feed-registration-gate.int-spec.ts:264,292 | Pass |
| 140 | sf-registration-gate:184 Registrations of different Candidates never wait on each other | integration | qa-stack-feed-registration.int-spec.ts:412,432; stack-feed-registration-gate.int-spec.ts:264,323 | Pass |
| 141 | sf-registration-gate:193 The registration no longer locks the legacy shared record | integration | qa-stack-feed-registration.int-spec.ts:452,471; stack-feed-registration-gate.int-spec.ts:264,338; stack-posts-races.int-spec.ts:770 | Pass |
| 142 | sf-registration-gate:202 The cross-list race between Stack posts and Hiring registration stays closed | integration | qa-stack-feed-registration.int-spec.ts:483; stack-feed-registration-gate.int-spec.ts:264,352 | Pass |
| 143 | sf-registration-gate:211 Two registrations competing for her 10th slot leave at most 10 Alert feeds | integration | qa-stack-feed-registration.int-spec.ts:509; stack-feed-registration-gate.int-spec.ts:264,374 | Pass |
| 144 | sf-registration-gate:220 Double-submitting a registration with her own record stores one feed | integration | qa-stack-feed-registration.int-spec.ts:525; stack-feed-registration-gate.int-spec.ts:264,390 | Pass |
| 145 | sf-registration-gate:227 The same feed URL registered by two Candidates on their own records is stored for each | integration | qa-stack-feed-registration.int-spec.ts:161,181; stack-feed-registration-gate.int-spec.ts:109,130 | Pass |
| 146 | sf-scheduled-reads:26 An invited Candidate's verified feeds are read in the same run as the Operator's, each into her own posts | integration, unit | worker/stack-posts-jobs.spec.ts:99; qa-stack-feed-scheduled-read.int-spec.ts:198,199; stack-feed-scheduled-reads.int-spec.ts:144,145 | Pass |
| 147 | sf-scheduled-reads:36 Reads run at 02:00, 08:00, 14:00 and 20:00 WAT for every verified Candidate, one GET per feed per run | integration | qa-stack-feed-scheduled-read.int-spec.ts:198,215; stack-feed-scheduled-reads.int-spec.ts:144,162 | Pass |
| 148 | sf-scheduled-reads:44 Candidates' Stack posts reads run one after another, not in parallel | integration, unit | worker/stack-posts-jobs.spec.ts:99; qa-stack-feed-scheduled-read.int-spec.ts:198,229; stack-feed-scheduled-reads.int-spec.ts:144,176 | Pass |
| 149 | sf-scheduled-reads:51 Within a Candidate's run the feeds are read with the EPIC-0005 order and finish | integration | qa-stack-feed-scheduled-read.int-spec.ts:198,242; stack-feed-scheduled-reads.int-spec.ts:144,192 | Pass |
| 150 | sf-scheduled-reads:63 A Candidate without her own record is skipped_unverified with no request | integration | qa-stack-feed-scheduled-read.int-spec.ts:263,264; stack-feed-scheduled-reads.int-spec.ts:211,212 | Pass |
| 151 | sf-scheduled-reads:72 No record other than her own lets Eve read her feeds | integration | qa-stack-feed-scheduled-read.int-spec.ts:263,281; stack-feed-scheduled-reads.int-spec.ts:211,228 | Pass |
| 152 | sf-scheduled-reads:88 The Operator's feeds are not read on the legacy shared record alone | integration | qa-stack-feed-scheduled-read.int-spec.ts:263,291; stack-feed-scheduled-reads.int-spec.ts:211,238 | Pass |
| 153 | sf-scheduled-reads:96 Her feeds are read from the first scheduled run after she records her check | integration, unit | worker/stack-posts-jobs.spec.ts:165; qa-stack-feed-scheduled-read.int-spec.ts:263,300; stack-feed-scheduled-reads.int-spec.ts:270,271 | Pass |
| 154 | sf-scheduled-reads:105 Updating her record keeps her feeds read on schedule | integration | qa-stack-feed-scheduled-read.int-spec.ts:263,314; stack-feed-scheduled-reads.int-spec.ts:270,296 | Pass |
| 155 | sf-scheduled-reads:112 A Candidate with her own record and no feeds gets a completed run and no request | integration | qa-stack-feed-scheduled-read.int-spec.ts:263,324; stack-feed-scheduled-reads.int-spec.ts:211,246 | Pass |
| 156 | sf-scheduled-reads:119 A run where no Candidate has her own record makes no request | integration | qa-stack-feed-scheduled-read.int-spec.ts:263,332; stack-feed-scheduled-reads.int-spec.ts:211,253 | Pass |
| 157 | sf-scheduled-reads:129 A Candidate who is not active is skipped with no run row and no request | integration, unit | worker/stack-posts-jobs.spec.ts:110; qa-stack-feed-scheduled-read.int-spec.ts:385,386; stack-feed-scheduled-reads.int-spec.ts:325,326 | Pass |
| 158 | sf-scheduled-reads:144 A Candidate restored to active is read again at the next run | integration, unit | worker/stack-posts-jobs.spec.ts:165; qa-stack-feed-scheduled-read.int-spec.ts:385,401; stack-feed-scheduled-reads.int-spec.ts:325,340 | Pass |
| 159 | sf-scheduled-reads:154 During the global pause each active Candidate's run is skipped_global_pause before her record is checked | integration | qa-stack-feed-scheduled-read.int-spec.ts:385,414; stack-feed-scheduled-reads.int-spec.ts:325,353 | Pass |
| 160 | sf-scheduled-reads:163 A cost-ceiling pause does not stop per-Candidate Stack posts reads | integration | qa-stack-feed-scheduled-read.int-spec.ts:385,426; stack-feed-scheduled-reads.int-spec.ts:325,364 | Pass |
| 161 | sf-scheduled-reads:173 One Candidate's Stack posts read failure does not stop another Candidate's Stack posts read | integration, unit | worker/stack-posts-jobs.spec.ts:120; qa-stack-feed-scheduled-read.int-spec.ts:438,450; stack-feed-scheduled-reads.int-spec.ts:376,393 | Pass |
| 162 | sf-scheduled-reads:188 Stack posts read failures and Hiring read failures never stop each other | integration, unit | worker/stack-posts-jobs.spec.ts:138; qa-stack-feed-scheduled-read.int-spec.ts:438,483; stack-feed-scheduled-reads.int-spec.ts:376,429 | Pass |
| 163 | sf-scheduled-reads:203 Listing the active Candidates for the Stack posts loop fails, and the Hiring reads still run | integration, unit | worker/stack-posts-jobs.spec.ts:152; qa-stack-feed-scheduled-read.int-spec.ts:438,491; stack-feed-scheduled-reads.int-spec.ts:376,440 | Pass |
| 164 | sf-scheduled-reads:211 A Candidate's failed read is logged with her Candidate id and no feed URL or basis | integration, unit | worker/stack-posts-jobs.spec.ts:120; qa-stack-feed-scheduled-read.int-spec.ts:438,514,530; stack-feed-scheduled-reads.int-spec.ts:376,460 | Pass |
| 165 | sf-scheduled-reads:221 A failing feed of one Candidate is marked failing for her only and the others continue | integration | qa-stack-feed-scheduled-read.int-spec.ts:438,537; stack-feed-scheduled-reads.int-spec.ts:376,483 | Pass |
| 166 | sf-scheduled-reads:230 A Candidate whose read failed is read again at the next run | integration | qa-stack-feed-scheduled-read.int-spec.ts:438,554; stack-feed-scheduled-reads.int-spec.ts:376,503 | Pass |
| 167 | sf-scheduled-reads:239 The same feed URL registered by two Candidates is read once for each, into separate posts and state | integration | qa-stack-feed-scheduled-read.int-spec.ts:568,569; stack-feed-scheduled-reads.int-spec.ts:519,520 | Pass |
| 168 | sf-scheduled-reads:249 A Candidate's run reads and writes only her own scope | integration | qa-stack-feed-scheduled-read.int-spec.ts:568,582; stack-feed-scheduled-reads.int-spec.ts:519,538 | Pass |
| 169 | sf-scheduled-reads:258 Per-Candidate reads request only the allowed Google Alerts feed host | integration | qa-stack-feed-scheduled-read.int-spec.ts:606,607,621; stack-feed-scheduled-reads.int-spec.ts:519,560 | Pass |
| 170 | sf-scheduled-reads:270 No code comment or document says the Stack posts read is Operator-only | integration | stack-feed-scheduled-reads.int-spec.ts:573,619 | Pass |
| 171 | sf-scheduled-reads:279 A scheduled time that fires twice does not read a Candidate's feeds twice in one window | integration | qa-stack-feed-scheduled-read.int-spec.ts:635; stack-feed-scheduled-reads.int-spec.ts:573,590,610 | Pass |
| 172 | sf-scheduled-reads:288 A record saved while the run is reading another Candidate takes effect in the same run or the next, never half | integration | qa-stack-feed-scheduled-read.int-spec.ts:676,677; stack-feed-scheduled-reads.int-spec.ts:270,305 | Pass |
| 173 | sf-scheduled-reads:296 A feed removed during her run is not read after its removal | integration | stack-feed-scheduled-reads.int-spec.ts:573,574; qa-stack-feed-scheduled-read.int-spec.ts:676,704 | Pass |

Totals: 173 scenarios, 173 with at least one citing test, 166 Pass. 7 are FAIL or partial: `copy-and-unchanged:28`, `:178`, `isolation:155`, `:164`, `own-record:287`, `registration-gate:151`, plus `copy-and-unchanged:134`, which passes with the QG-7 gap. `isolation:144` passes with the QG-7 e2e gap.

## Edge cases and risk notes

- The legacy table still has runtime DML (AR-5). Its controls are the SEP guard (a), the Kysely type, and the revoked-grant tests, and all of them pass.
- The per-Candidate loop is sequential (SFS:44). Overrun timing grows with the number of Candidates (BE-10 logs it). No load test covers more than 3 Candidates.
- `useMutation` pauses offline (QG-2). A real user who goes offline sees "Saving…" stuck until they reconnect. This is EPIC-0005 behaviour, shared by all forms; it is not new in EPIC-0008, and I note it only for the designer.
- turbo `--continue` returns 0 when a task fails, and so does the `pnpm --filter` wrapper inside `$(...)`. CI should gate on the reported failure, not on the exit code alone.

## Regression safety net

API `stack-feed-*` and `qa-stack-feed-*` specs; `cross-candidate`; `row-level-security`; `stack-posts-races`; `stack-posts-regression.spec.ts` (byte golden); e2e E8-01, E8-06, E8-13, E8-17, E8-27 and HAF-01.

## Definition of done

Not met. QG-1 to QG-4 are required e2e failures on this candidate. Every fix is a test correction routed to the test owner with controller approval. No product code change is indicated. After the fixes, rerun the full e2e suite (the fixes touch shared e2e support) and the scenarios in `copy-and-unchanged`, `own-record:287` and `registration-gate:151`, then send the changed candidate for fresh independent review.

## TL;DR for downstream agents

Candidate `9db7488` passes typecheck, lint, the API (7,322 of 7,322) and web (2,633, after one unrelated timeout passed when rerun alone). E2E is 272 of 276. Of the 4 failures, 3 are QA-authored harness defects: E8-10 (offline pauses the mutation), E8-16 (the UI refuses the 11th feed with no request) and E8-24 (aria-hidden regions behind the modal). The fourth is an unrewritten EPIC-0007 test, HAF-21, which still uses the legacy shared row as the Stack gate; HAF-18, HAF-20 and HP-05 share that seed and should be rewritten too. No product defect was found. F-1 is satisfied by BE-9. Next, the controller routes QG-1 to QG-4 to the test owner as one repair wave, then QA re-runs the gate on the new candidate. Security candidate review and fresh independent code review can proceed against this candidate's product code, but final verification waits for the e2e repair.

## Cost

Mode: `reporting_only`. Actual cost unavailable: this session has no attributable token or price telemetry.
