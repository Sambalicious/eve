# EPIC-0007 Phase 1: QA gate recheck (step 6a, repair wave 1)

## TL;DR

Candidate: `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0007-p1`, branch `feat/epic-0007-phase1`, HEAD **`412ee140d7b30622f98060c099a18bcafad3c95c`**. The tree was clean before and after the recheck (`git status --porcelain` printed 0 lines). This session added no tests and made no commits, so the candidate is unchanged. Nothing was pushed.

Verifier: an independent QA session. I authored none of the candidate's code or tests, I did not run the first gate (`qa-gate.md`), and I did not run repair wave 1.

| Check | Verdict | One line |
|---|---|---|
| A. Finding rechecks | **8 of 8 resolved** | T-01 to T-07 are fixed correctly. No assertion is weakened beyond what Gherkin r3 changed. P1-B-01 is fixed in `storeOnce`. The shared-prefilter expectation change is a legitimate D13 update, not a weakening. |
| B. affected-scenarios | **Pass** | Every in-scope r3 `@phase1` and `@phase2` scenario maps to a passing test. Exclusions: rows that need Phase 3, and DSH:121, which needs EPIC-0002 slice F. Both were excluded at the first gate too. |
| C. regression | **Pass, by per-file rerun** | The full turbo run gave 10 of 12 tasks green. Every typecheck and lint passes. contracts: 824/824. api: 6453 passed, 1 failed, and the failure was a 5 s timeout in `snapshot-guard.spec.ts`, which passes 8/8 alone. web: 217 failed, all timeouts, at load average 27 to 40. Run alone on 1 worker, web passes 124 files, 2449/2449. |
| D. e2e | **Pass** | Full `pnpm --filter @eve/e2e e2e` with retries 0: **179 of 179 passed** in 7.7 min, even at load average 32 to 51. |

New findings: no blocker. Two non-blocking observations follow (O-1, O-2). Verification is **reached** for the QA gate. Security candidate review and a fresh independent code review come next. Release Manager is not enabled.

## Environment and independence

- Host: macOS, Node v26.6.0, pnpm 10.14.0, Docker Testcontainers.
- The host was heavily shared. `ps` showed other sessions' vitest and playwright workers (for example `~/.kilo-runs/shoopa/wt/e7b-qa`) and the Docker VM at about 260 % CPU. Load average ranged from 23 to 51 during the runs.
- My first turbo run (started 12:47 UTC) was force-killed when the provider connection reset (`Force killed Turborepo tasks: @eve/api#test`). I discarded its log (`turbo.killed.log`) and reran the whole command.
- Logs are in `/tmp/qa-gate-r1/` (local, not committed).

Input hashes (SHA-256, first 12 characters):
- `hiring-view.feature` (r3) 17562ffb546c
- `hiring-search-links.feature` (r3) af2a00632a2a
- `check-this-job.feature` (r3) 2753bc882756
- `daily-summary-hiring.feature` 95b2327e8d57 (unchanged since r2)
- `outbound-and-separation.feature` (r3) bd0db9d7dde8
- `api-contract.md` 91d1ba932051
- `copy-deck.r1.md` 26887941fd78
- `owner-decisions.md` 30280bf1b750

## Execution evidence

All commands ran in the candidate root unless noted.

| # | Command | When (UTC) | Exit | Result | Log |
|---|---|---|---|---|---|
| R0 | `pnpm install --frozen-lockfile` | 12:47 | 0 | done in 1s | `install.log` |
| R1 | `pnpm turbo run typecheck lint test --concurrency=1 --force --continue` | 12:54:52 to 13:10:09 (load 26.9 at start, 33.6 at end) | 1, per turbo's own lines `Failed: @eve/api#test, @eve/web#test`* | Tasks: 10 of 12 successful, 0 cached. Every typecheck and lint task passed (api, contracts, e2e, web). contracts: 15 files, 824 passed. api: 199 files (1 failed), 6453 passed, 1 failed. web: 124 files (21 failed), 2232 passed, 217 failed. Every one of the 217 web failures was `Test timed out in 5000ms` (178) or `15000ms` (1). | `turbo2.log` |
| R2 | `npx vitest run --project unit test/__golden__/snapshot-guard.spec.ts` (apps/api) | ~13:19 | 0 | 1 file, 8/8 passed. The R1 failure was the `git log` walk timing out at 5 s. | `snapshot-alone.log` |
| R3 | `pnpm --filter @eve/web test` (alone, default workers) | 13:11 to 13:19 (load 24 to 45) | 1 | 428 failed, 2021 passed. 335 failures were timeouts, plus 5 assertion failures in files that pass alone (R6, R7). Worse than R1, which matches the rising load. | `web-alone.log` |
| R4 | `npx vitest run` on the hiring-view, hiring-search-links, check-this-job-hidden and stack-posts-page web files with `--testTimeout=60000` | 13:20 | 1 | 176 passed, 1 failed: stack-posts-page "every control is reachable by keyboard", whose own 15 s timeout overrides the flag. Timeout only. | `web-hiring.log` |
| R5 | `pnpm --filter @eve/web test -- --maxWorkers=2` and `-- --maxWorkers=1` | 13:30 to 13:55 | 1 | 119 and 164 failures. Note: the `--` meant vitest never received the flag, so these were default-worker runs. I discarded them as evidence of nothing beyond load. | `web-w2.log`, `web-t60.log`, `web-w1.log` |
| R6 | `npx vitest run --maxWorkers=1` on approved-answers, automatic-expiry, postings-paging-filter, stack-posts-alert-feeds and stack-posts-page, the files that showed assertion failures in R3/R5 (apps/web) | 13:43 to 13:46 (load 34 to 29) | 0 | 5 files, 314/314 passed | `web-assert-files.log` |
| R7 | `npx vitest run --maxWorkers=1` on activation-gate, hiring-view, hiring-search-links and check-this-job-hidden (apps/web) | ~13:47 | 0 | 4 files, 191/191 passed | `web-assert-files2.log` |
| R8 | `npx vitest run --maxWorkers=1` (apps/web, the whole suite) | 13:56 to 14:23 (load 32, then 23) | 0 | **124 files, 2449/2449 passed**, 1606 s | `web-w1b.log` |
| E1 | `pnpm --filter @eve/e2e e2e` (full, `retries: 0` per `playwright.config.ts:24`) | 13:22:23 to 13:30:09 (load 51, then 32) | 0, and the log ends `179 passed (7.7m)` | **179 run, 179 passed, 0 failed, 0 flaky.** 109 Phase 1 and 70 Phase 2 tests. | `e2e.log` |

\* As the first gate also observed, the background wrapper's `EXIT=` line said 0 although turbo printed `Failed:`. I treated turbo's own lines as authoritative.

`git diff --quiet c02a389 HEAD -- apps/web packages/contracts` succeeded, so web and contracts are byte-unchanged since the first gate, where web passed 2449/2449. Nothing that changed in this wave can explain a web timeout. R8 confirms the web suite is green on this candidate.

## A. Finding rechecks

Diff reviewed: `git diff c02a389..412ee14 -- apps/e2e apps/api/test` (19 files, +758 −129). Product diff: `git diff 0686a05..f822dfd -- apps/api/src` (4 files).

| Finding | Verdict | Evidence |
|---|---|---|
| **QA-P1-T-01** CRLF in `qa-daily-summary-hiring` | **Resolved** | `plainText()` and `decodedRaw()` gain `.replace(/\r\n/g, "\n")` (lines 46 to 52). This matches `stack-posts-summary.int-spec.ts`. No assertion changed. The QP soft-break removal (`=\r\n`) still runs first, so decoding is unaffected. R1: `qa-daily-summary-hiring.int-spec.ts (17 tests)` ✓. |
| **QA-P1-T-02** HV1-02 URL hash | **Resolved, not weakened** | Only `toHaveURL(/#check-this-job$/)` was removed. The focus and in-viewport assertions remain. HV:257 r3 says "the link moves to the Check this job section", and design-spec B1 step 1 says "scrolls to and focuses". Neither requires a URL change. E1: HV1-02 ✓. |
| **QA-P1-T-03** HV1-13 ArrowDown | **Resolved, not weakened** | The test now focuses the select by keyboard, asserts `toBeFocused()` (a new assertion), changes it with `selectOption("backend")`, refocuses, and walks Tab order as before. Keyboard operability of a native `<select>` is platform behaviour. The web test still uses `user.selectOptions`, as before. The Tab-order, copy and accessible-name assertions are unchanged. E1 ✓. |
| **QA-P1-T-04** stale Phase-2-alone specs | **Resolved** | HV-09 and HV-10 are deleted with a pointer comment. r3 removed their scenarios: the HV:104 "Phase 2" row, old HV:288, and the "Phase 2" rows of HV:294 (README r3 item 3). CTJ-01 is now the r3 CTJ:50 Outline with two rows. Each row asserts one field, one button, hint presence, the right help text, and that the other help text is absent. That matches the r3 Examples exactly. E1: CTJ-01 ×2 ✓. |
| **QA-P1-T-05** page-object race | **Resolved** | `openWith`/`openRaw` call `waitUntilReady()`, which waits for the region, then the first LinkedIn link or `C-HP-NOFAMILY-TITLE`. HSL-15 and HSL-43 re-wait after navigation or reload. No assertion was removed or loosened. Stability: E1 had 0 failures with retries 0, at load average 51 (the first gate saw ~10 tests flip per run at load average 9). The repair report's R4 was also 179/179. |
| **QA-P1-T-06** HSL-35 exact match | **Resolved, stricter** | The test locates the `<p>` that contains the note, asserts there is exactly 1 (`toHaveCount(1)`), asserts its full text equals `anyTechNote + " " + anyTechLink`, and asserts the link href inside that paragraph. That is stricter than the original assertion. E1 ✓. |
| **QA-P1-T-07** undated fixtures | **Resolved** | **api:** Greenhouse stub `first_published: "2026-10-20T10:00:00Z"`, with the test clock at 2026-10-24, matches the r3 header's default fixture. Both Candidates get `target_role_families: ["senior_frontend"], seniority_floor: "hide_entry_level"` per the r3 Background. **E2E:** fixtures are dated 2 days before load, because the api uses the real clock. The Ashby title is now "Senior Frontend Engineer", which matches r3 CTJ:79. HIDDEN_CASES equal the 5 rows of CTJ:92. R1: `qa-check-this-job-paste (11 tests)` ✓. |
| **P1-B-01** invitee paste must return and store `waiting_to_be_checked` (D13) | **Resolved** | See the review below. |

### Assertion changes driven by r3 (checked against r3, not counted as weakening)

| Test | Change | r3 authority | Verdict |
|---|---|---|---|
| api `:173` → `:269` | The status, Eligibility and Match equality between Ada and Bola is replaced by: equality of Role family, skip reason, hidden reason and `technologiesNotChecked`; Ada `ranked` with Eligibility and Match; Bola `waiting_to_be_checked` with null Eligibility and Match; no `ai_call` for Bola; no cross-leak of status. | CTJ:269 (D11) states exactly these clauses | Correct and stricter for tenancy |
| api `:260` (new) | Same Candidate, paste, delete, paste again; `outcome()` equal, now including `hiddenReason` and `technologiesNotChecked` | CTJ:260 | Correct |
| api `:245` | Adds `postedAt: null, hiddenReason: "undated"` | CTJ:245, :217 | Stricter |
| api `:92`, `:112`, `:284` (new) | The hidden reason per row; created false with no ATS request; the waiting row is byte-equal (`toEqual(before)`) after Ada's evaluation | CTJ:92, :112, :284 | Correct |
| E2E CTJ-08, 11, 13, 17, OUT-03, OUT-04 | "Job Posting saved." replaced by the B7 hidden line plus "View it", with no toast. CTJ-11 now opens the detail page and asserts "Hidden from your board: no posted date." instead of "Manual Application". | CTJ:158, :182, :208, :251; README r3 item 1 (D10) | Correct. Each still asserts the stored row (origin, skip reason, and now `postedAt: null`). |
| E2E OUT-05 | Is now the OUT:162 two-row Outline. The visible row requires the toast and no inline status. The hidden row requires the B7 line, "View it" and no toast. | OUT:162 r3 | Correct. I confirmed against `origin/main` `6ce2123` `use-paste-job-link.ts:33`, `if (created && posting.hiddenReason === null) toastSuccess(...)`, so the expected messages equal origin/main behaviour. |
| E2E CTJ-03, 14, 16 | Each waits for the paste response before the test ends (test isolation) | n/a | No assertion removed; adds `ok()` checks |
| E2E `insertPastedPosting` | The seeded row is now visible by default (dated, Frontend, mid_plus) | CTJ:122 r3 "visible for her" | Correct. CTJ-05 still asserts already-saved, no second row and no ATS call. |

### P1-B-01 product review (`0686a05..f822dfd`)

- **Mechanism.** `DiscoveryRepository.storeOnce` (`discovery.repository.ts:176-207`) computes `visible`. It computes `startingState(...)` and, only when that is `checking`, reads `identityIn(tx, candidateId)` and applies `evaluationAllowed` (`evaluation-allowed.ts`: Operator and active only). If evaluation is not allowed, the row is inserted `waiting_to_be_checked` with `evaluate: false`.
- **Effect on the paste path.** `DiscoveryService.pasteLink` (`discovery.service.ts:239`) starts `evaluator.evaluate` only when `stored.evaluate` is set, so an invitee gets no in-flight task, no model call and no spend. The response is then built from the stored row, so it says `waiting_to_be_checked`.
- **Hidden and skipped paths.** These are untouched. `startingState` returns `not_checked` or `skipped` before the identity read, and the conditional applies only to `checking`. `startingState` itself is unchanged; only the `StartingState` type widened.
- **Operator path.** Unchanged. `evaluationAllowed` is true for the Operator, so `checking` and `evaluate: true` stay as before, and discovery runs (`asOperator`) are unaffected. The defence-in-depth guards (`PostingEvaluator` → `deferIfNotAllowed`, `discovery.repository.ts:402`) are kept.
- **AC-5.8 backfill claim.** An invitee's held `not_checked` row that a backfill makes visible is now claimed straight to `waiting_to_be_checked` with `evaluate: false`. Before, it went to `checking`, and the worker guard then moved it back to waiting. The end state is the same as before, now with no transient `checking`. The existing EPIC-0006 tests `per-candidate:205/:213/:236` (Kofi = second Candidate holding `not_checked`) pass in R1. No new test claims an invitee's backfilled row; see O-1.
- **Tests.** The new `paste-evaluation-allowed.int-spec.ts` has 7 cases, all passing in R1 (`(7 tests) 8086ms ✓`):
  - invitee new visible paste: response and row waiting, no queued job, 0 Anthropic requests, no `ai_call`, no `spend_entry`, detail with Eligibility and Match null
  - invitee re-paste: 200, created false
  - invitee hidden paste: `not_checked` with `undated`
  - invitee cost pause
  - Operator visible paste: `checking`, 1 model call, `ranked`
  - Operator cost pause: `checking`, then waiting, no spend
  - Operator hidden paste

  Together these prove all three clauses of the D13 behaviour and that the Operator and hidden paths are unchanged.
- **Shared-prefilter expectation change** (`shared-prefilter.int-spec.ts:149-157`). Wanjiru is `insertSecondCandidate` → `role: "candidate"` (`test/support/second-candidate.ts:14`), an invitee. The old expectation (`evaluate: true`, `checking`) encoded the very behaviour EPIC-0002 D13 and EPIC-0007 D13 forbid for an invitee: "Backend stores and returns an invitee's new pasted row as `waiting_to_be_checked`." The test's subject (AC 5.17, "not pre-filtered again", with `preFilterSpy` not called and no skip) is kept verbatim. The new expectation is also exact and strict: `toEqual` on the whole result and on the whole state row. **Verdict: a legitimate update required by D13, not a weakening.** The "goes on to evaluation" behaviour for a Candidate who is allowed evaluation is still covered by the Operator test in the same file, `:178` "the Operator's scope still reaches the pipeline as before", and by `paste-evaluation-allowed` "Operator new visible paste".

## B. Gherkin coverage check (r3 scenario → test)

Abbreviations:
- "api" means a real integration test passing in R1.
- "web" means a mocked component test passing in R8.
- "E2E" means the real stack, passing in E1.

Every listed test passed.

### hiring-view.feature (r3)

| r3 line | Tests | Observed |
|---|---|---|
| 25, 32, 39, 46, 54, 60, 67, 78 | web HV:*; E2E HV-01 to HV-08 (×6) | **Pass** |
| 97 | needs Phase 3 | Not applicable |
| 104 row "Phases 2 and 1" | web HV:97; E2E HV1-01 | **Pass**. The Phase 3 row is not applicable. |
| 119, 126 | web; E2E HV-P1, HV-P2 | **Pass** |
| 133 | api `qa-hiring-search-inputs` (24), `hiring-links.int-spec` | **Pass** |
| 140, 154, 163, 175, 188 (Phase 2 rows) | E2E HV-T1 to T5; web HV:157/169/182 | **Pass** (HV-T4 now passes) |
| 197, 204 (Phase 1 and 2 parts) | web HV:191/198; E2E HV-13, HV1-13 | **Pass** |
| 212 | E2E HV1-09, HSL-05; web | **Pass** |
| 218 | E2E HV-C2; web | **Pass** |
| 225 | E2E HV-12; web | **Pass** |
| 234 (Phase 1 rows) | E2E HV1-07, HSL-06; web | **Pass** |
| 251, 257, 264 | E2E HV1-02, HV1-03; web | **Pass** |
| 271 | E2E HV1-04 ×2; web | **Pass** |
| 284 | E2E HV1-05; web | **Pass** |
| 294 ("Phases 2 and 1" rows) | E2E HV1-06 ×2, CTJ-01 ×2; web | **Pass**. The Phase 3 rows are not applicable. |
| 311, 319 | E2E HV1-10, 11, 12; api | **Pass** |
| 329 | E2E HV-11; web | **Pass** |

### hiring-search-links.feature (r3; all `@phase1`, plus :581 `@phase2`)

r3 changed only :581 here. The other line numbers equal r2, so the first gate's map applies line for line. Every listed test passes in E1, R1 or R8:

| r3 line(s) | Tests | Observed |
|---|---|---|
| 29 to 78, 96 | E2E HSL-01 to 06; contracts `stack-search-links.spec` | **Pass** |
| 107 to 152 | E2E HSL-07 ×12, HSL-08, HSL-09; web; contracts | **Pass** (HSL-08 no longer races) |
| 162 to 243 | E2E HSL-10 to 19 (HSL-16 ×7) | **Pass** |
| 254 to 331 | E2E HSL-20 to 28 (HSL-23 ×8, HSL-28 ×4) | **Pass** |
| 348 | E2E HSL-29 ×8; api `it.each` ×8 | **Pass** |
| 367, 375 | api; E2E HSL-31 | **Pass** |
| 384, 392, 404, 412 | E2E HSL-30, 32, 33, 34; api | **Pass** |
| 420, 431 | E2E HSL-35 (T-06) | **Pass** |
| 439 | E2E HSL-36 | **Pass** |
| 448, 465, 473, 481 | E2E HSL-37 ×4, 38, 39, 40 | **Pass** |
| 491 | E2E HSL-41; golden spec | **Pass** |
| 500 | E2E HSL-01/23 plus api DSH:35/54 | **Pass** (the QA DSH oracle now passes) |
| 510 (3 rows) | E2E HSL-42a/b/c | **Pass** |
| 524, 541 | E2E HSL-43, 44 | **Pass** |
| 549, 559, 566, 573 | E2E HSL-45 to 48 | **Pass** |
| 581 (`@phase2 @r3`: no hint, SOLO) | E2E HSL-49, HV1-05, CTJ-01 row "Other" | **Pass** |
| 592, 598, 605, 611 | E2E OUT1-01, OUT1-03, HSL-50; api | **Pass** |
| 618, 625, 632 | E2E HSL-51 ×3; api | **Pass** |
| 641 | contracts `stack-search-links.spec` (824 contracts tests pass) | **Pass** |
| 87, 531 | Phase 3 | Not applicable |

### daily-summary-hiring.feature (`@phase1`, unchanged)

| Line | Tests | Observed |
|---|---|---|
| 20, 28, 36, 47, 55, 63, 71, 78, 87, 93 | api `qa-daily-summary-hiring` DSH:19 to DSH:92 plus AC 4.1 verification (17/17); backend `email-hiring-links.spec`, `stack-posts-summary.int-spec`, `hiring-links.int-spec` | **Pass** (T-01 fixed) |
| 102, 111, 128 | DSH:101, DSH:110 ×2, DSH:127 | **Pass** |
| 121 | needs EPIC-0002 slice F (no invitee summary sender exists) | Not run, by scope, as at the first gate. The Operator-only send path is covered by `notifications-isolation.int-spec` "the Operator-scoped sender claims and sends none of the other Candidate's rows". |
| 273 | golden snapshot, `stack-posts-summary.int-spec` | **Pass** |

### check-this-job.feature (r3; `@phase2`, run as regression; CTJ:50 is `@phase1 @phase2`)

| r3 line | Tests | Observed |
|---|---|---|
| 50 (2 rows) | E2E CTJ-01 ×2; web CTJ:29 | **Pass** |
| 64, 73 | E2E CTJ-02, CTJ-03 | **Pass** |
| 79 | E2E CTJ-04 | **Pass** |
| 92 (5 rows) | E2E CTJ-20 ×5; api `:92` ×5 | **Pass** |
| 112 | E2E CTJ-21; api `:112` | **Pass** |
| 122, 133 | E2E CTJ-05, CTJ-06 | **Pass** |
| 143 (5 rows) | E2E CTJ-07 ×5; web | **Pass** |
| 158, 165, 175 | E2E CTJ-08, 09, 10 | **Pass** |
| 182 | E2E CTJ-11, OUT-04 | **Pass** |
| 194 (5 rows), 225, 232 (4 rows), 251 | E2E CTJ-12 ×5, 15, 16 ×4, 17 | **Pass** |
| 208 | E2E CTJ-13, CTJ-14 | **Pass** |
| 217 | E2E CTJ-22; api `:245` second paste | **Pass** |
| 245 | api `:245` | **Pass** |
| 260 | E2E CTJ-23; api `:260` | **Pass** |
| 269 | E2E CTJ-24; api `:269`; `paste-evaluation-allowed` invitee cases | **Pass** |
| 284 | api `:284` | **Pass** |
| 292 (7 rows) | Cost pause row: api `outbound :85` test and `paste-evaluation-allowed` cost-pause cases. Other rows: the same endpoint and request (CTJ-02/03, api :260) plus the existing api suites named in the Phase 2 gate TC-019 (`discovery.int-spec`, `submission.int-spec`, `spend-ledger.int-spec`), all inside the 6453 passing api tests. | **Pass** (by shared endpoint) |
| 309 | Phase 2 gate TC-020: no per-Candidate paste wait exists on main. The only per-Candidate rule is D13, now proven by `paste-evaluation-allowed`. | **Pass** (as recorded) |
| 315 | Existing pasted-link spend path (`spend-ledger.int-spec`, `discovery.int-spec`) on the same endpoint; Operator new visible paste makes exactly 1 model call | **Pass** (by shared endpoint) |
| 325, 332 | E2E CTJ-18, CTJ-19; api `:269` (created true for Bola) and `:284` | **Pass** |
| 342 to 398 | Phase 3 row form | Not applicable |

### outbound-and-separation.feature (r3)

| r3 line | Tests | Observed |
|---|---|---|
| 22 (Phase 1 and Phase 2 rows) | E2E OUT1-01 to 04, OUT-01 to 04 | **Pass** |
| 54 (generated-link row) | OUT1-05; DSH (FakeSmtp) | **Pass** |
| 70, 77 (Phase 1 part) | OUT1-01, HSL-51, DSH:92 | **Pass** |
| 85 | api "outbound :85 … cost pause"; `paste-evaluation-allowed` cost-pause cases | **Pass** |
| 135 (Phase 2 part) | Check this job is the only path. CTJ-02 and OUT-02. | **Pass** |
| 156 | check C (regression) | **Pass**, by per-file rerun |
| 162 (2 rows) | E2E OUT-05 ×2 | **Pass** |
| 179 | OUT-06, OUT1-05 (outbound stub blocks every non-fixture host) | **Pass** |
| 46, 97 to 148 | Phase 3 | Not applicable |

No r3 `@phase1` or `@phase2` scenario in scope lacks a passing test.

## C. Regression: detail

- Every typecheck and lint task passes (R1).
- api: 1 failure in R1, `snapshot-guard.spec.ts` "every commit on this branch that changed a snapshot keeps the rule". It timed out at 5 s walking `git log` under load and passes alone (R2, 8/8). The backend handoff saw the same file time out at load 32 to 45.
- **Also green inside the full run (R1):**
  - `paste-evaluation-allowed` (7)
  - `shared-prefilter` (7)
  - `qa-check-this-job-paste` (11)
  - `qa-daily-summary-hiring` (17)
  - `qa-hiring-search-inputs` (24)
  - the EPIC-0006 ingestion and backfill suites
- web: R1 had 217 timeout-only failures. R3 had 428 failures, 335 of them timeouts, plus 5 assertion failures, all in files that pass on 1 worker (R6, R7). R8 ran the full web suite on 1 worker: 2449/2449. The web tree has not changed since the first gate. **Classification: environment (host load), not product or test.**

## D. E2E: detail

- E1: 179/179, retries 0.
  - Phase 1: 109 tests across `hiring-search-links.phase1`, `hiring-view.phase1` and `outbound-and-separation.phase1`.
  - Phase 2: 70 tests across `check-this-job.phase2` (45), `hiring-view.phase2` (19) and `outbound-and-separation.phase2` (7).
- The previously failing tests all pass:
  - the Phase 1 race set
  - HV1-02, HV1-13, HSL-35
  - the 14 R-01 Phase 2 tests, now on r3 expectations
  - CTJ-24
- The log has no `retry` or `flaky` line.
- Observation carried over from the first gate: `ApiExceptionFilter Error: no result` is still logged during E1 (for example at 14:29:45 local, during OUT1-04). No assertion depends on it. It remains routed to triage, not a gate item.

## New findings

No blockers.

- **O-1 (observation, test gap, non-blocking).** The changed AC-5.8 branch (an invitee's backfilled `not_checked` row is claimed to `waiting_to_be_checked`) has no direct test.
  - The existing backfill tests cover only the Operator claim and an invitee row that stays hidden (per-candidate:205, :236).
  - The end state equals the old behaviour after the worker guard (`deferIfNotAllowed`), so the risk is low.
  - Suggested owner: backend-engineer or qa, in a later wave. It does not block Phase 1, because no Phase 1 or Phase 2 Gherkin scenario exercises a backfill for an invitee.
- **O-2 (environment).** On this host the web suite times out under parallel load and passes on 1 worker. This affects every branch equally. Consider `--maxWorkers` or larger RTL timeouts for shared CI hosts (FU-3, carried from Phase 2). It is not a gate item.

## Risk areas

- **AC-5.8 for invitees (O-1).** Once EPIC-0002 slice D changes `evaluationAllowed`, invitee waiting rows need a release path. Today `waitingIds` covers only the Operator scope (backend-fix risk note). This gap existed before this wave.
- **Shared-host flakiness.** Green results depend on per-file or single-worker reruns. A quiet-host or CI run is still recommended.
- **Relative E2E dates** (`RECENT_ISO` = now − 2 days). These are safe for runs within 58 days of the stub starting, because the stub reloads each run.

## Coverage gaps

- DSH:121 needs EPIC-0002 slice F.
- The Phase 3 rows are out of scope.
- No axe audit runs.
- Real Google OAuth and live linkedin.com/google.com are not exercised; fixtures block them by design.

## Regression safety net

The full Phase 1 and Phase 2 E2E (179 tests), plus:
- api: `paste-evaluation-allowed`, `qa-check-this-job-paste`, `qa-daily-summary-hiring`, `qa-hiring-search-inputs`, `shared-prefilter`, `hiring-links.int-spec`, `stack-posts-summary.int-spec`, and the EPIC-0006 ingestion suite
- web: `hiring-view`, `hiring-search-links`, `check-this-job-hidden`
- contracts: `stack-search-links.spec`
- the golden Stack posts spec

## Definition of done

Met for the QA gate. A, B and D pass. C passes by per-file and single-worker rerun, and every failure in the full run was a load timeout in a file that passes alone. QA verification does not authorize merge or deployment. Next: Security candidate review and a fresh independent code review on `412ee14`, run in parallel.

## TL;DR for downstream agents

On HEAD `412ee14`, all 7 QA test defects (T-01 to T-07) are fixed correctly, with no assertion weakened beyond r3. P1-B-01 is fixed:
- `storeOnce` applies `evaluationAllowed`, so an invitee's paste is stored and returned as `waiting_to_be_checked`, with no job, model call or spend.
- The Operator and hidden paths are unchanged.
- The shared-prefilter test edit is a legitimate D13 update.

E2E passes 179/179 with retries 0. Every typecheck, lint, contracts and api test passes; the one api timeout passes alone. Web passes 2449/2449 on 1 worker; the full-run failures were load timeouts. There are no blockers. O-1 is a non-blocking test gap for the invitee AC-5.8 claim branch.

## Cost

Mode `reporting_only`. Estimate unavailable (no pricing or token telemetry). Actual cost unavailable for this session.
