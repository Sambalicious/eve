# EPIC-0008 QA gate r1 (recheck after repair wave 1)

Verdict: **NOT VERIFIED.** QG-1 to QG-4 are resolved. Checks A, B and C pass. Check D fails on reliability: one full e2e run passed 276/276, but two full runs failed, and E8-13 (not touched by the repair) failed 1 of 5 times when run alone. New finding QG-10 is a test-timing defect, not a product defect.

## Identity and independence

- Candidate: `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0008`, HEAD `6f83aabffb5ea5b292564e99bffb862b009b4944`. `git status --porcelain` was empty before and after every run (0 lines), and HEAD was rechecked at the end.
- Verifier: a fresh QA gate session. I did not author the product code, the tests or the repair, and I did not run the first gate (`qa-gate.md`).
- No file in the candidate was edited. No assertion was changed. Nothing was pushed.
- Evidence: logs, map, table and failure artifacts are in `.runs/epic-0008/qa-gate-r1/` (`regression.log`, `api-rerun.log`, `e2e.log` = run 1, `e2e-run2.log`, `e2e-isolated.log`, `e2e-run3.log`, `map.json`, `table.md`, `probe.ts`, `test-results-run1/`, `test-results-run2/`).

## Per-finding verdicts

`git diff 9db7488..6f83aab` (one commit, `6f83aab`): 4 files, all under `apps/e2e/`, +60 / −16. The 16 removed lines are 4 `setSharedVerification(true)` seeds, the `setOffline` lines, the old E8-16 `status()).toBe(400)` line, the old E8-24 `check` body and comment text. No `expect` was removed without a replacement that is equal or stricter. A scan of the 22 citing test files found no `.skip`, `.only`, `.fixme`, `.todo` or `xit` (0 hits).

| Finding | Verdict | Evidence |
|---|---|---|
| QG-1 (isolation:155, copy-and-unchanged:178) | **Resolved** | HAF-18 (`hiring-alert-feeds.phase3.spec.ts:354`), HAF-20 (`:374`), HAF-21 (`:391`) and HP-05 (`hiring-posts.phase3.spec.ts:105`) now seed `setOwnStackRecord(ADA.email)`. That helper writes `alert_feed_candidate_verification` (`support/stack-feed-db.ts:58`). Every assertion is unchanged. `resetPhase3` also clears the per-Candidate table, so each test starts with no record. The remaining `setSharedVerification` calls (HAF-01 `:57`, HAF-06 `:146`, HP-10 `:201`) set the shared row only to prove it is ignored, which `isolation:155` permits. HAF-21 passed in all 3 full runs. |
| QG-2 (own-record:287 row 1) | **Resolved** | E8-10 now aborts exactly one PUT to `/v1/stack-posts/alert-feeds/verification` with `internetdisconnected` (`stack-feeds-per-user.epic8.spec.ts:233-239`). This is failure injection, not a canned first-party response, and it matches the precedent in `check-this-job.phase2` QA-G-02. It adds stronger checks: `navigator.onLine === true` and `aborted === 1`. It keeps the C-SP-VERIFY-ERR-NET text, the kept input and the unchanged record. It passed in all 3 full runs. |
| QG-3 (registration-gate:151) | **Resolved** | The 10th feed is registered through the form (201), and the test asserts 10 list items. For the 11th, it asserts C-SP-FEED-ERR-LIMIT, the kept URL, 0 browser POSTs to `/v1/stack-posts/alert-feeds`, 0 stand-in requests, and 10 stored feeds (`:313-329`). These match Gherkin `registration-gate:151-156` ("refused with the EPIC-0005 limit refusal and no request was made to its URL"). The old oracle (HTTP 400) contradicted that scenario, so this replacement is a correction, not a weakening. |
| QG-4 (copy-and-unchanged:28) | **Resolved** | The regions are scanned only after the test asserts that no dialog is open. With a dialog open, the dialog and the toasts are scanned (`checkDialog` asserts the dialog is visible). A new scan runs after Escape closes the Update dialog. `BANNED` and `RETIRED` are unchanged (`support/stack-feed-copy.ts` is identical between `9db7488` and `6f83aab`, exit 0). `found` must equal `[]` (`:478`). Passed in all 3 full runs. |

### The E8-24 retired-label exemption

I agree with the author's decision.

- **Both strings are approved deck copy.** In `epics/active/EPIC-0008-stack-feeds-per-user/copy-deck.md` (unchanged in this wave):
  - Line 59, C-SP-FEEDS-DESC: "Eve reads your Google Alerts feeds at 02:00, 08:00, 14:00 and 20:00 WAT. It never opens LinkedIn." It is marked "Reuse … AC 7.1 clean".
  - Line 96, C-SP-ERR-NOT-VERIFIED: "Record the permitted-use verification for Google Alerts feeds before registering a feed." It is marked "**Reviewed, unchanged** (OD-C1)".
  - The repair note cites "line 119" for the second string. Line 119 is actually the retired C-SP-VERIFY-SOURCE row; the string is at line 96. The citation is wrong, but the code is right.
  - The deck, like all EPIC-0008 copy, is owner-provisional (OD-C1 to OD-C6). It is the approved deck for this run (`scope.md`: "Copywriter done").
- **The stripped strings are exact.** `SP8.feedsDesc` and `SP8.notVerifiedMessage` are byte-identical to deck lines 59 and 96. The scan removes only those two full strings, not the substring "Google Alerts feeds".
- **The check still fails on the retired label.** `node probe.ts` runs the exact predicate from `:434-435` against the real `RETIRED` and `SP8` imports. It exited 0, with 5 of 5 expectations met:
  - Text made only of the approved strings: no hit.
  - "Google Alerts feeds" alone: hit.
  - The label as a row next to the approved description: hit, along with "Not verified".
  - The label right after the 409 message: hit.
  - A reworded, unapproved description containing the label: hit.

## Per-check verdicts

### A. Repair diff: PASS
See the per-finding verdicts above. Commands:
- `git diff --stat 9db7488..6f83aab` showed 4 files, all `apps/e2e`.
- `git diff --name-only 9db7488..6f83aab -- . ':!apps/e2e'` returned nothing (exit 0).

### B. Affected scenarios: PASS (173 of 173 mapped, all observed passing)
- I ran `node .runs/epic-0008/qa-gate/map.mjs <candidate> map.json` (the first gate's mapper, unchanged) on `6f83aab`. It found 173 scenarios, 166 with citations; the 7 without citations are the same ones the first gate resolved by hand.
- The scenario headers are identical to the first gate's (0 differences), since the Gherkin did not change (`git diff --quiet 9db7488..6f83aab -- epics`, exit 0).
- Citation changes: the e2e line numbers moved, and `registration-gate:151` gained E8-16. No citation was lost.
- `table.md` has 173 rows: 171 Pass and 2 Pass-with-note (`isolation:123` and `registration-gate:27`). Both of those cite E8-13 at the e2e tier. E8-13 really exercises `registration-gate:76` (the stale page) and is intermittent (QG-10). Their integration and component citations pass.
- Every test passed in at least one run on `6f83aab`: API and web in the turbo run (with the environment rerun below), and e2e in full run 3.
- The 7 hand-mapped rows were updated: `copy-and-unchanged:178`, `isolation:155` and `isolation:164` changed from FAIL to Pass.
- `@manual` scenarios: 0.

### C. Regression: PASS (after an environment rerun)
- **Product code is unchanged.**
  - `git diff --quiet 9db7488..6f83aab -- 'apps/*/src' packages`: exit 0.
  - `git diff --quiet 9db7488..6f83aab -- apps/api apps/web packages`: exit 0.
- **Turbo run:** `pnpm turbo run typecheck lint test --concurrency=1 --force --continue` (`regression.log`). It reported 12 of 13 tasks successful, 0 cached, in 5m05s. Turbo returned exit 0 despite the failure, the `--continue` quirk noted in r0.
  - typecheck and lint passed for api, web and contracts. The e2e package has no turbo tasks of these types; the repair's own typecheck and lint result is the author's claim and is not re-proven here.
  - contracts: 857 of 857 passed.
  - web: 2,633 of 2,633 passed (129 files).
  - api: 7,310 of 7,322 passed. The 12 failures are in 3 files: `stack-feed-migration`, `role-relevance-migration.epic-0006` and `multi-candidate-migration`. Every one failed with `sorry, too many clients already` or `remaining connection slots are reserved for roles with the SUPERUSER attribute`, which is Postgres connection exhaustion, not an assertion. That is an environment failure.
- **Rerun alone:** `pnpm exec vitest run test/stack-feed-migration.int-spec.ts test/role-relevance-migration.epic-0006.int-spec.ts test/multi-candidate-migration.int-spec.ts` exited 0 with 136 of 136 passing (`api-rerun.log`).
- **API total:** 7,322 of 7,322 passed.

### D. E2E: FAIL (not reliably green)
Port 5199 was free before every run (`lsof -nP -iTCP:5199 -sTCP:LISTEN` returned exit 1 each time). Every run used `pnpm --filter @eve/e2e e2e`, and every run's global setup started its own stack.

| Run | Result | Exit |
|---|---|---|
| 1 (`e2e.log`, 07:10Z) | 273 passed, 3 failed: HSL-46, HV-04, E8-13 | 1 |
| 2 (`e2e-run2.log`, 07:18Z) | 274 passed, 2 failed: HSL-46, HV-04. E8-13 passed. (I meant to run 3 files only, but the argument separator dropped the filter, so this became a full run.) | 1 |
| isolated (`pnpm exec playwright test <3 tests> --repeat-each=5`) | 14 of 15 passed. HSL-46 and HV-04 passed 5 of 5; E8-13 passed 4 of 5 (it failed on repeat 2). | 1 |
| 3 (`e2e-run3.log`, 07:29Z, after moving aside the Vite dep cache `apps/web/node_modules/.vite/deps`) | 276 passed, 0 failed, 4.8m | 0 |

- **HSL-46 and HV-04 (EPIC-0007 tests, unchanged): environment failure.**
  - In runs 1 and 2, Vite logged "Re-optimizing dependencies because vite config has changed".
  - The failure traces show two React copies loaded: `react-B1-as5lt.js` (no version query) alongside `react-JaXEsK56.js?v=99777566`. The page then crashes with "Invalid hook call" and `Cannot read properties of null (reading 'useContext'/'useState')` in Base UI `useFieldRootContext` / `ProgressRoot`, so the Role families group and the sidebar link never render.
  - Both tests pass alone, and in full run 3 on a fresh optimizer cache.
  - This is a stale dep-optimizer cache in the shared worktree, not a candidate defect: `apps/web` is unchanged.
- **E8-13: intermittent test defect (QG-10).** See below.

The author reported "276 passed, 0 failed, 0 flaky". That matches run 3, but not runs 1 and 2 or the isolated E8-13 repeats.

## New findings

- **BLOCKER[qa]: QG-10. E8-13 races against the refetch that the 409 triggers.**
  - Category: test defect (timing). E8-13 was not changed in wave 1; it passed in the r0 gate by chance.
  - Source: [5e] QA authoring.
  - Authority: `registration-gate:76-83`. "Then the form shows '…' (C-SP-ERR-API) and keeps SFEED_A / And her … list is read again / And the section **then** shows 'You haven't recorded permitted use'…". See also design-spec S2 step 9.
  - Actual behaviour: in the failing trace, the POST returns 409 and the GET refetch starts 32 ms later, taking 7 ms. When the refetch lands, the not-recorded panel replaces the form, and the form alert goes with it.
    - The test awaits the POST response and only then asserts the message inside `feedsSection()` (`stack-feeds-per-user.epic8.spec.ts:280`). If the panel has already replaced the form by then, the assertion finds nothing and times out after 10 s.
    - The error-context snapshot shows the panel and no alert, which matches the "then" step.
    - Observed: 1 failure in 3 full runs, and 1 in 5 isolated runs.
  - Repro: `cd apps/e2e && pnpm exec playwright test tests/stack-feeds-per-user.epic8.spec.ts:269 --repeat-each=5`.
  - Required correction: observe the transient alert without depending on timing. For example, before activating "Add feed", start `stack.feedsSection().getByText(SP8.notVerifiedMessage, { exact: true }).waitFor()`, or install a MutationObserver that records the alert text. Then assert, in order: the message appeared with SFEED_A kept, a second GET of the list was made, and the panel replaced the form. Keep every existing assertion: 409 body, banned-words scan, no stand-in request, no stored feed. Route to the test owner through the controller.
  - E8-13's citations also label it `isolation:123` / `registration-gate:27`. Its behaviour is `registration-gate:76`, so its citation should be updated as part of this fix.
- **INFO for the Designer: QG-11.** For C-SP-ERR-NOT-VERIFIED in the stale-page path, the design (S2 step 9 plus S1 step 4) lets the panel replace the form about 40 ms after the 409. The user effectively never sees the message. That conforms to the Gherkin as written, so it is not a gate failure; it is a UX note.
- **INFO for test infrastructure: QG-12.** The e2e global setup reuses `apps/web/node_modules/.vite/deps`. After a config-hash change, Vite re-optimized mid-session and served two React copies, which broke HSL-46 and HV-04 in 2 of 3 full runs.
  - Running `vite --force`, or clearing `.vite/deps` in global setup, would make the e2e tier deterministic.
  - This is not a candidate defect. I only moved aside the cache, a generated, untracked file, for run 3; no tracked file changed.
- **Carried from r0 (unchanged):** QG-5 to QG-9 remain INFO. QG-8 (stale citations) now also covers the wave-1 repair note's copy-deck line citation (it says 119; the string is at 96).

## Definition of done

Not met. QG-1 to QG-4 are closed. The required e2e tier is green in one full run but not repeatable on `6f83aab`. E8-13 (QG-10) is a required test with a known race and needs a test-owner correction.

- QG-12 is environment noise, and run 3 shows the suite is otherwise green. After the QG-10 fix, rerun:
  - E8-13 with `--repeat-each=10`
  - the full `pnpm --filter @eve/e2e e2e`, with a fresh Vite dep cache
- Product code is unchanged, so API, web and contracts need no rerun unless the fix touches them.
- Security candidate review and independent code review can proceed against this product code. Final verification waits for QG-10.

## TL;DR for downstream agents

On `6f83aab`, the repair is test-only and does not weaken any assertion. QG-1 to QG-4 are resolved, and the E8-24 exemption is limited to the two approved deck strings (deck lines 59 and 96); a standalone "Google Alerts feeds" still fails.

| Tier | Result |
|---|---|
| API | 7,322 of 7,322; 12 connection-exhaustion failures pass when rerun alone, 136 of 136 |
| Web | 2,633 of 2,633 |
| Contracts | 857 of 857 |
| Typecheck and lint | clean |
| Scenarios | 173 of 173 mapped and passing |
| E2E run 3 (fresh Vite cache) | 276 of 276, exit 0 |
| E2E runs 1 and 2 | failed: HSL-46 and HV-04 (stale Vite dep cache, two React copies; environment) and E8-13 |

E8-13 is a pre-existing race (QG-10, 1 in 5 alone): it asserts the 409 alert after the refetch may already have swapped in the not-recorded panel. Route QG-10 to the test owner as the next repair wave. No product defect was found.

## Cost

Mode: `reporting_only`. Actual cost unavailable: this session has no attributable token or price telemetry.
