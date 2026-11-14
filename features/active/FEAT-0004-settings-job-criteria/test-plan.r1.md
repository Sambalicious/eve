# EPIC-0004 Job criteria: QA re-verification after repair wave 2 (candidate 4)

This is a delta on `test-plan.md` (candidate revision 2). Anything not restated here still holds as written there. That includes the check 3 real-stack run and the check 4 supersession review.

## Verdict per check

| # | Check | Verdict | Why |
|---|---|---|---|
| 1 | gherkin-coverage | **PASS**, with one low non-blocking finding | QA-01 to QA-07 are each resolved; I read every new or changed test body. Of the 177 scenarios in the current Gherkin: 167 are properly asserted, 1 outline row is weakly asserted (new QA-08), and 9 are @manual and pending. No scenario lacks a test. |
| 2 | full-suite | **PASS** | All seven commands exit 0 on candidate 4, at load average 4 to 13. Contracts 247, API unit 2434, API integration 824, web 851. Typecheck is clean and `pnpm lint --force` ran with 0 tasks cached. |

QA authored no test or product change in this run. The candidate is unchanged.

## Candidate and inputs

**Candidate:** `.runs/epic-0004/candidate-4.patch`, sha256 `5d2b81d4ed8d1ac5318721d4326255da64ee2e78938999fe7ccd7d36ba5ac162`.

- I rebuilt the patch with `snap.sh`'s path set on a temporary git index. It was byte-identical at 20:59Z (start) and gave the same hash at 21:07:58Z (end).
- Product-code delta from candidate 3 to candidate 4 is one file, `job-criteria-settings.test.tsx`. `frontend-spec.r2.md` was also added.
- Across wave 2 as a whole, the only file outside tests and specs modified after the QA run on revision 2 is `apps/api/src/submission/submission.service.ts`. Its diff is a comment change at line 161 and nothing else.
- So product behaviour is the same as the code I verified in revision 2.

**Inputs** (sha256, first 16 hex):

| File | Hash |
|---|---|
| prd.r2.md | 7b5a88d5ad76f8c7 |
| criteria-decision.feature (r5) | 860aa6d744e336e3 |
| technology-extraction.feature (r6) | 75ef85b39da07bc2 |
| re-decision-on-save.feature (r5) | eda7fde16db79db1 |
| job-criteria-settings.feature (unchanged) | e4bc31d287e5d53a |
| migration-and-compatibility.feature (unchanged) | 6b160d0d62fbb993 |
| postings-page.feature (unchanged) | a933785d1fe839c5 |
| backend-spec.r2.md | e6a1ce199d5c1ea6 |
| frontend-spec.r2.md | aab30241cb586181 |

**Environment:** macOS darwin, Node v26.6.0, pnpm 10.14.0, Docker 28.3.2, `postgres:17-alpine` from Testcontainers. The host had rebooted 16 minutes before the run.

**Logs:** `.runs/epic-0004/qa-r3/` (gitignored).

## Check 2: full-suite execution evidence

Working directory: repo root. The commands ran in sequence through `.runs/epic-0004/qa-r3/run.sh`.

| Command | UTC start–end | Load (1/5/15 min) | Exit | Result | Log |
|---|---|---|---|---|---|
| `pnpm --filter @eve/contracts build` | 20:59:53–20:59:54 | 4.1 / 6.8 / 7.1 | 0 | built | contracts-build.log |
| `pnpm --filter @eve/contracts test` | 20:59:54–20:59:55 | 4.1 | 0 | 7 files, 247 passed | contracts-test.log |
| `pnpm --filter @eve/api typecheck` | 20:59:55–20:59:59 | 4.1 | 0 | clean | api-typecheck.log |
| `pnpm --filter @eve/api test:unit` | 20:59:59–21:00:11 | 4.7 | 0 | 48 files, 2434 passed | api-unit.log |
| `pnpm --filter @eve/api test:int` (Docker) | 21:00:11–21:00:28 | 6.8 | 0 | 32 files, 824 passed (rev 2: 815, +9 new) | api-int.log |
| `pnpm --filter @eve/web test` | 21:00:28–21:00:53 | 9.6 | 0 | 57 files, 851 passed (rev 2: 848, +3 new) | web-test.log |
| `pnpm --filter @eve/web typecheck` | 21:00:53–21:00:57 | 13.3 | 0 | `tsc -b` clean | web-typecheck.log |
| `pnpm lint --force` | 21:00:57–21:01:02 | 12.7 | 0 | 3/3 successful, 0 cached | lint.log |
| Per-test evidence: `npx vitest run --project integration --reporter=verbose` on submission, job-criteria, criteria-evaluation, job-criteria-migration (dir `apps/api`) | 21:05:31 | — | 0 | 4 files, 321 passed. Every new test is listed by name. | api-int-changed-verbose.log |
| Per-test evidence: `npx vitest run src/app/__tests__/job-criteria-settings.test.tsx --reporter=verbose` (dir `apps/web`) | ~21:06 | — | 0 | 115 passed, including the 4 new or rewritten tests | web-settings-verbose.log |

The +9 integration tests are:

| Finding | New tests |
|---|---|
| QA-01 | 2 |
| QA-03 | 3 (replacing 1) |
| QA-05 | 2 |
| QA-06 | 2 new outline rows |
| daily cap | 1 |

The +3 web tests are QA-02, the second QA-04 order test, and QA-07. QA-04's first test was rewritten in place.

A grep for `.skip`, `.only`, `.todo` and `xit` in the api, web and contracts tests found none.

## Check 1: QA-01 to QA-07 resolution, from the test bodies

| Finding | Status | Evidence (file: test) and what the body asserts |
|---|---|---|
| QA-01 (spec: pre-submission re-check) | **Resolved** | **Spec:** prd.r2 AC 4.6 and 5.6 now say the pre-submission check is a status check with no model call. criteria-decision r5 drops outline row 4 and adds "A criteria save moves a queued Application's posting out of Ranked…". technology-extraction r5 replaces "evaluated again then follows the rule…" with the same-titled scenario. The old title no longer exists. **Test:** `submission.int-spec.ts` "saving 80 skips a queued 7 of 10 posting as weak_core_match; submission drops it, makes no model call and leaves the decision unchanged". It goes through the real `PUT /job-criteria` (posting becomes skipped/weak_core_match), then `SubmissionService.submit`. That returns `posting_closed`, `submission_state` is `not_submitted`, `submit_clicked_at` is null, and `forms.opened` is 0. There are 0 Anthropic requests and the `ai_call` count is unchanged, a `queued_posting_dropped` event is written, and the posting and `match_evidence` are `toEqual` their state after the save. A sibling test, "saving React skips a queued Vue/Laravel posting as technology_mismatch…", asserts the drop, no form, 0 requests, and technologies still `[Vue, Laravel]`. |
| QA-02 (gherkin: re-decision failure copy) | **Resolved** | **Spec:** re-decision-on-save r5 Then reads "Couldn't save your job criteria. Nothing changed. Try again." and "the server's message is not shown". **Tests:** `job-criteria-settings.test.tsx` "re-decision-on-save r5: a failure during re-decision shows the retry line…" asserts the exact alert text by an anchored regex, "Something went wrong." absent, the stored fake equal to `{70,[],[],1}`, the PUT body `{60,["React"],[]}`, and on Postings, Initech still ranked and Hooli still showing the 60%/70% line. The server-side rollback stays covered by J "a failure during re-decision leaves the old criteria, version and every status". |
| QA-03 (weak: "re-fetched pasted link") | **Resolved** (row 2 now carries QA-08) | **Spec:** prd.r2b and technology-extraction r6 change the rows to "released after a cost pause" and "retried after a failed check", and add "Re-pasting a known link adds no technology data". **Tests:** `criteria-evaluation.int-spec.ts`, describe "a stored pasted link evaluated again…", stores the posting through the real `POST /v1/job-postings/links`. `expectEvaluatedAgain` asserts `origin = pasted_link`, technologies null before, exactly 1 model call, `[Vue, Laravel]` stored, `technology_mismatch`, `technologiesNotChecked` false, and the detail lists Vue and Laravel. "saved during a cost pause, then released" first asserts `waiting_to_be_checked` with 0 calls. "evaluated before this epic … whose later check failed, then retried" seeds `criteria_version 0`, technologies null and `evaluation_failed`, then asserts `criteria_version` 2. "re-pasting an already evaluated link…" asserts `created:false`, 0 calls, no outbound URL, and technologies still null. |
| QA-04 (weak: keyboard order) | **Resolved** | `job-criteria-settings.test.tsx` "every field is named by its visible label and focus moves…" finds 6 elements by role and accessible name, tabs from Match, and compares `document.activeElement` at each step by identity (`visited` toEqual `expected`). `expect.any` is gone. The test also asserts the three accessible names. A new test, "with entries saved, each chip's remove button sits…", does the same over 8 positions including the chip remove buttons. |
| QA-05 (weak: migration makes no AI call or spend) | **Resolved** | `job-criteria-migration.int-spec.ts` "@ac-7.1 @ac-7.4 stored %s: 0011 writes no ai_call or spend row and makes no outbound request (%i re-decided)", 2 rows (0.700 → 0 changed, 0.655 → 1 changed). The counts of `ai_call`, `spend_entry` and `spend_month` are equal before and after, `ai_call` is 0, and the MSW `OutboundRecorder` (`setupServer().listen()` around the migration) records no non-loopback URL. Interception covers fetch and http in this Node process, where the Migrator runs. |
| QA-06 (weak: Application states, daily cap) | **Resolved** | `job-criteria.int-spec.ts` "re-decision never edits an Application in state %s or its documents" has 7 rows: queued, confirmed, uncertain, **blocked**, manual, **sample_awaiting_review**, prepared. Each is seeded with the submission-flow columns plus two `tailored_document` rows. The whole application row and its documents are `toEqual` before and after the save, and the posting becomes skipped. `submission.int-spec.ts` "a posting a save moves to Ranked is still held by the daily cap of 5" confirms 5 submissions; the save of 60 makes the posting ranked; `submit` returns `cap_reached` with no form opened; the Application stays queued; `/v1/submission/status` reports `todayCount` 5 and `queuedForTomorrow` 1. |
| QA-07 (weak: signed-out /settings) | **Resolved** | `job-criteria-settings.test.tsx` "a visitor who is not signed in opening /settings#job-criteria is sent to sign-in and sees no criteria" uses `renderApp("/settings#job-criteria")` with no session handler. It asserts the sign-in button, the path `/sign-in?next=%2Fsettings%23job-criteria`, no "Job criteria" region and no "Minimum core Match" field. |

**Weakened-assertion check:** the candidate-3 to candidate-4 diff of the web test removes only the old `expect.any` order block and an import line. The `submission.int-spec.ts` diff against HEAD removes one line, the r1 seed that gained `criteria_version`. The one replaced backend test (QA-03 r0) keeps every assertion inside `expectEvaluatedAgain`, and those are stronger. No assertion was weakened.

## Check 1: new and changed r5/r6 scenarios

| Feature, scenario | Test | Status |
|---|---|---|
| criteria-decision r5, outline "Every kind of new evaluation…" (3 rows: discovery, pasted link, pasted link during global pause) | E "the discovery evaluation (evaluate.posting)", "a pasted link", "a pasted link during a global pause" | Pass (unchanged tests; row 4 removed from the spec) |
| criteria-decision r5, "A criteria save moves a queued Application's posting out of Ranked … with no model call" (weak_core_match) | Sub "saving 80 skips a queued 7 of 10 posting as weak_core_match; …" | Pass |
| technology-extraction r6, outline "A posting evaluated again later…", row "a pasted link released after a cost pause" | E "saved during a cost pause, then released" | Pass |
| technology-extraction r6, same outline, row "a pasted link retried after a failed check" | E "evaluated before this epic …, whose later check failed, then retried" | **Weak** (QA-08) |
| technology-extraction r6, "Re-pasting a known link adds no technology data" | E "re-pasting an already evaluated link is recognised with no read, no model call and no new technology data" | Pass |
| technology-extraction r5, "A criteria save moves a queued Application's posting out of Ranked … with no model call" (technology_mismatch) | Sub "saving React skips a queued Vue/Laravel posting as technology_mismatch; …" | Pass |
| re-decision-on-save r5, "A failure during re-decision leaves the old criteria and every old status" | S "re-decision-on-save r5: a failure during re-decision shows the retry line…" (UI); J "a failure during re-decision leaves the old criteria, version and every status" (API) | Pass |
| re-decision-on-save, "A queued automatic Application whose posting is no longer ranked is dropped before submission" (unchanged text, stronger test) | Sub "saving 80 skips a queued 7 of 10 posting…" (the drop is now driven by a real save, not a direct status update) | Pass |
| re-decision-on-save, "Re-decision never deletes, withdraws or edits an existing Application" | J outline row queued (whole row and documents) | Pass |
| re-decision-on-save, outline "Applications past the queue and samples under review are unaffected" (5 rows) | J outline rows confirmed, uncertain, blocked, manual, sample_awaiting_review | Pass |
| re-decision-on-save, "A posting that becomes ranked follows the normal flow and daily cap" | Sub "a posting a save moves to Ranked is still held by the daily cap of 5" | Pass |
| migration, "The migration makes no AI call and no network fetch"; "The migration's re-decision makes no AI call" | M "stored %s: 0011 writes no ai_call…" (2 rows) | Pass |
| job-criteria-settings, "Every Job criteria field is labelled and keyboard operable" | S two exact-order tests plus "adds with Enter … saves using only the keyboard" | Pass |
| job-criteria-settings, "A visitor who is not signed in cannot open the Job criteria section" | S "a visitor who is not signed in opening /settings#job-criteria…"; J 401 | Pass |

## Spot-check: the rest of the map is unaffected

- **Unchanged files:** `job-criteria-settings`, `migration-and-compatibility` and `postings-page` Gherkin hashes match the rev 2 inputs.
- **Product code:** no product file changed apart from the one comment.
- **Tests, file level:** the only test files modified are the four API int-specs and the one web test named above.
- **Tests, name level:** I grep-confirmed that these rev-2 mapping tests still exist once each, under the same names:
  - J "a failure during re-decision leaves the old criteria…", "two saves at the same moment…", "refuses the minimum core Match %s…", "the Postings page reflects the save…"
  - E "a save of 80 during the model call…", "a save that commits while the verdict transaction waits…", "technologies %s…", "a matching technology past the 40th…"
  - M "0.655 re-decides 21 of 32…", "rolls back the whole migration", "only migration 0011 reads…"
- **Superseded test:** the rev-2 E test "a posting evaluated before this epic gets technology data when evaluated again, with one call" (the QA-03 weak test) is gone, as intended.
- **Pass status:** every file in that map passed in this run, with the totals above.

## Totals (current Gherkin, 177 scenarios)

| Feature | Scenarios | Pass | Weak | Gap | Pending manual |
|---|---|---|---|---|---|
| job-criteria-settings | 48 | 46 | 0 | 0 | 2 |
| criteria-decision (r5) | 39 | 38 | 0 | 0 | 1 |
| technology-extraction (r6) | 31 | 28 | 1 (outline row 2, QA-08) | 0 | 2 |
| re-decision-on-save (r5) | 27 | 24 | 0 | 0 | 3 |
| migration-and-compatibility | 18 | 17 | 0 | 0 | 1 |
| postings-page | 14 | 14 | 0 | 0 | 0 |
| **Total** | **177** | **167** | **1** | **0** | **9** |

The 9 pending scenarios match the @manual tag count by grep. They include the 5,000-posting p95 scenario, whose automated proxy passed (re-decision of 5,000 postings in under 5 s in the integration run).

## Findings

FINDING: QA-08 | spec | backend | AC 4.6 (prd.r2b); technology-extraction.feature r6 outline "A posting evaluated again later gets technology data through the normal single call", row "a pasted link retried after a failed check" | expected: some product path re-evaluates a stored pasted posting after a failed check, so that row describes reachable behaviour | actual: no trigger re-evaluates an `evaluation_failed` posting. `PostingEvaluator.evaluate` accepts `evaluation_failed` (`posting-evaluator.ts:48`), but `pasteLink` evaluates only new links (`discovery-pipeline.ts:125`, `evaluate:false` when known). `spendTick` releases only `waiting_to_be_checked`. The `evaluate.posting` worker cannot retry these failures: `evaluate` records them with `markFailed` and returns `"failed"` without throwing, and the worker handler never throws on that result (`discovery-jobs.ts:47`), so pg-boss `retryLimit: 2` never fires. The test calls `evaluator().evaluate(id)` directly, so the evaluator half is proven, but the "retried" trigger is not. The EPIC-0001 copy `evaluationFailureLine.provider_error` still tells the Candidate "Paste the link again later.", which the new r6 scenario "Re-pasting a known link adds no technology data" shows does nothing. | evidence: criteria-evaluation.int-spec.ts:471–480; posting-evaluator.ts:48, 75–77, 143–146; discovery-jobs.ts:41–47, 62–68; discovery-pipeline.ts:122–125; apps/web/src/entities/job-posting/model/copy.ts:167–169. Route: PM and Gherkin, through triage. Either remove the row or name the real trigger. Adding a retry path would be new scope. The "Paste the link again later" copy is a pre-existing EPIC-0001 inconsistency; note it to the PM and Copywriter, out of this epic's scope. Severity: low, non-blocking. The cost-pause row covers AC 4.6's reachable path.

No product-code defect was found. QA-01 to QA-07 are closed.

## Blockers and repair handoff

- **No blocker** from this re-verification.
- **QA-08:** low, routed to triage, then PM and Gherkin. It needs no code repair wave.
- **Still pending:** the 9 @manual scenarios listed in `test-plan.md`. A named human must run each one against this candidate.
- **Not re-run this round:** the check 3 real-stack run. Product code is unchanged from revision 2, where it passed 42/42, so I did not repeat it. Google OIDC and real Anthropic remain unexercised, as before.

## Definition of done (current state)

All required automated checks pass on candidate 4, and every non-manual acceptance scenario has asserted evidence. The one weak row is low and routed (QA-08). Verification is complete except for the 9 pending @manual signoffs. QA verification does not authorize merge or deployment.

## TL;DR for downstream agents

**Candidate:** candidate 4, sha256 `5d2b81d4…a5ac162`. Wave 2 changed tests, specs and one code comment only.

**Results:**
- contracts: 247 passed
- API typecheck: clean
- API unit: 2434 passed
- API integration (Docker): 824 passed
- web: 851 passed
- web typecheck: clean
- lint: 3/3, forced uncached

**Findings:** QA-01 to QA-07 are resolved, each confirmed from the test bodies. One new low finding: QA-08. The r6 row "pasted link retried after a failed check" has no product trigger, and its test calls the evaluator directly. It routes to PM and Gherkin and is non-blocking.

**Next:** Security and a fresh independent code review can proceed on candidate 4. The 9 @manual checks remain for a named human.
