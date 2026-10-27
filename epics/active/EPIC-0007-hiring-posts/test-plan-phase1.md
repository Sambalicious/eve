# EPIC-0007 Phase 1: QA gate (step 6a)

## TL;DR

Candidate: `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0007-p1`, branch `feat/epic-0007-phase1`, HEAD **`c02a3897facb6a816c3740acf66476c49bd84f7a`**. The tree was clean before and after the gate (`git status --porcelain` printed 0 lines). QA added no files and made no commits, so the candidate is unchanged.

| Check | Verdict | One line |
|---|---|---|
| 1. affected-scenarios | **Fail** | Every @phase1 product behaviour I could observe is correct. The failing tests are a QA-authored E2E race and four over-strict or wrong QA test assertions, plus a CRLF bug in the QA daily-summary test. 17 of 61 @phase2 regression E2E tests fail. 3 of them still assume Phase 2 ships alone (test). 14 fail because EPIC-0006, merged at `7d99d2d`, hides undated or off-target pastes (requirement conflict plus a stale fixture). |
| 2. regression | **Fail** | `pnpm turbo run typecheck lint test --concurrency=1 --force --continue`: 11 of 12 tasks pass, and `@eve/api#test` fails with 15 failed, 6422 passed and 2 skipped. 4 of the failures came from host Postgres connection exhaustion; the same 2 files pass alone, 171 of 171. The other 11 are deterministic test defects or requirement conflicts. Web: 2449 of 2449 pass. Contracts: 824 of 824 pass. Every typecheck and lint passes. |
| 3. e2e | **Fail** | `pnpm --filter @eve/e2e e2e`: 170 tests, 138 passed and 32 failed. A second full run gave 137 passed and 33 failed, and the failing set changed between runs (a race). Phase 1: 94 of 109 passed. Phase 2: 44 of 61 passed. |

The known `qa-check-this-job-paste.int-spec.ts` failures have two causes, and both are proven below.
1. The Greenhouse fixture has no posted date. Under EPIC-0006 AC-5.5 the posting is `undated`, so it is hidden and starts `not_checked`. This is a `test` defect owned by qa.
2. Once the fixture has a date, the :173 test still fails. Ada's posting is `ranked`, but Bola's is `waiting_to_be_checked`, because `evaluationAllowed()` only evaluates Operator postings before EPIC-0002 slice D (PRD D13, confirmed by the owner). The product follows the approved specs. CTJ:183 needs a Gherkin/PM decision.

The frontend's three Phase 2 web test updates (HV:97, HV:191/198, CTJ:29) match the "Phases 2 and 1" Gherkin rows and do not weaken anything.

I found no Phase 1 product (`code`) defect. Verification is **not** reached. Route the blockers below through the controller.

## Test strategy

- **Scope.** Every @phase1 and @phase2 scenario in the r2 Gherkin, with Phase 2 run as regression.
- **Tier 1, static and component.** turbo typecheck, lint and Vitest across 4 packages. Web uses React Testing Library with contract-derived MSW. These are mocked component checks, not integration evidence.
- **Tier 2, real integration.** Vitest with Testcontainers Postgres, the real Nest app, AuthGuard and forced RLS. The production NotificationSender talks to FakeSmtp.
- **Tier 3, E2E.** Playwright 1.64.1 against Vite on port 5199, the built api and Docker Postgres. Declared doubles:
  - `support/outbound-stub.mjs`: ATS fixtures; every other host is blocked.
  - synthetic `dashboard_session` rows (Google OAuth is not exercised)
  - HV-C2's refusing `navigator.clipboard` stub
  - No first-party route interception is used.
- **Environment.** Node v26.6.0, pnpm 10.14.0, Docker 29.9.2, macOS. The host was shared and loaded (load average 8.7 to 9.7).
- **Verifier.** This QA gate session. It authored none of the candidate's code or tests: the Phase 1 tests came from the step-5e authoring session, and the Phase 2 gap tests came from the Phase 2 gate session.
- **Isolation limit.** Every commit carries the same git author ("Sambalicious"), so session independence rests on the run records, not on git.

## Execution evidence

All commands ran in the candidate root unless noted. Logs are copied to `/tmp/qa-gate-evidence/` (local, not committed).

Input hashes (SHA-256, first 12 characters):
- `hiring-view.feature` a6271aee3268
- `hiring-search-links.feature` 604dc36b3cb6
- `check-this-job.feature` 1eb7c23df259
- `daily-summary-hiring.feature` 95b2327e8d57
- `outbound-and-separation.feature` faa8cb688682
- `api-contract.md` 91d1ba932051
- `copy-deck.r1.md` 26887941fd78
- `design-spec.r1.md` fda4468900bf

These match the authoring report wherever it lists them.

| # | Command | When (UTC) | Exit | Result | Log |
|---|---|---|---|---|---|
| R1 | `pnpm install --frozen-lockfile`, then `pnpm turbo run typecheck lint test --concurrency=1 --force --continue` | 07:39 to 07:42:55 | 1 (turbo: `ERROR run failed`, `Failed: @eve/api#test`)* | Tasks: 11 successful of 12, 0 cached. contracts: 15 files, 824 passed. web: 124 files, 2449 passed. api: 198 files (4 failed), 15 failed, 6422 passed, 2 skipped. | `qa-gate-regression.log` |
| R2 | `npx vitest run --project integration test/notifications.int-spec.ts test/stack-posts.int-spec.ts` (apps/api) | ~07:44 | 0 | 2 files, 171 passed. The R1 failures there were `remaining connection slots are reserved…` and `database … is being accessed by other users` (host load). | `qa-gate-rerun-load.log` |
| R3 | `npx vitest run --project integration test/qa-daily-summary-hiring.int-spec.ts` (apps/api) | ~07:45 | 1 | 9 failed, 8 passed: deterministic, same as R1 | `qa-gate-rerun-dsh.log` |
| E1 | `pnpm --filter @eve/e2e e2e` (full) | 07:47:31 to 07:53:38 | 1 (`ERR_PNPM_RECURSIVE_RUN_FIRST_FAIL … Exit status 1`)* | 170 run, 138 passed, 32 failed, 0 skipped | `qa-gate-e2e.log`, artifacts in `e2e-run1-results/` (screenshots, traces, error-context) |
| E2 | the same full command (my filter after `--` was not applied, so this became a second full run) | ~07:54 to 08:00 | 1 | 137 passed, 33 failed. 9 tests failed only here and 8 failed only in E1. | `qa-gate-e2e-rerun.log` |
| E3 | `pnpm exec playwright test` on the 3 Phase 1 files with `--retries=2` (apps/e2e, diagnostic) | ~08:04 | 1 | 94 passed, 6 flaky, 9 failed | `qa-gate-e2e-diag-retries.log` |

\* The `EXIT=` lines that the background wrapper wrote say 0, which contradicts the tool's own failure lines. I took the tool lines as authoritative. Every direct (foreground) rerun reported the exit code correctly.

### Diagnostic runs (temporary copies, deleted afterwards; tree clean after each)

| ID | What changed in a throwaway copy | Result | What it proves |
|---|---|---|---|
| D1 | Dumped the plain text of the DSH:19 email | The part is present and correct, with `Hiring search links\r\n\r\nPast-week search hints for Frontend roles…`, AC 3.4 hrefs and the other-families link | The product renders AC 4.1. The QA test searches for `"Hiring search links\n"` in CRLF text. |
| D2 | Copy of `qa-daily-summary-hiring` with `.replace(/\r\n/g,"\n")` in `plainText` (as `stack-posts-summary.int-spec.ts:250` does) | 17 of 17 passed, exit 0 | QA-P1-T-01 is a test defect only |
| D3 | Copy of `qa-check-this-job-paste` with `first_published: "2026-10-20T10:00:00Z"` in the Greenhouse stub | cost-pause test passes; :173 still fails | Cause 1 is an undated fixture |
| D4 | D3 plus a log of both outcomes and both `job_criteria` rows | Ada: `ranked`, rank 1, full Eligibility and Match. Bola: `waiting_to_be_checked` with no Eligibility or Match. Both rows have the same targets and `hide_entry_level`. | Cause 2 is `evaluationAllowed()` (Operator-only before slice D), not settings |
| D5 | Playwright: hint link click, then focus and URL | Heading focused and in viewport. URL stays `?view=hiring` because the handler calls `preventDefault` and focuses the heading. | HV1-02's URL-hash assertion goes beyond spec and Gherkin |
| D6 | Playwright: `ArrowDown` on the focused native `<select>` | Value unchanged on macOS headless Chromium. With `selectOption("backend")`, the URL gets `family=backend` and Tab reaches LinkedIn, Google, then the toggle. | HV1-13 depends on platform `<select>` key behaviour |
| D7 | Playwright: outerHTML of the any-technology note | `<p>No frameworks… any technology. <a href="/settings#job-criteria">Add job criteria</a></p>` | Matches deck C-HP-ANYTECH-NOTE plus -LINK and design-spec B1 step 6. `getByText(…, {exact:true})` cannot match a `<p>` that also holds the link. |
| D8 | Copies of the Phase 1 specs with `openAs` also waiting for the first LinkedIn link or the no-family title | 99 passed, 5 failed (HSL-35, HSL-42b, HSL-42c, HV1-02, HV1-13) | The run-to-run flakes come from `openAs` returning while the section is still loading |
| D9 | D8 plus waiting for the new family or hint after re-navigating in HSL-42b and 42c, and non-exact note text in HSL-35 | 4 of 4 passed (HSL-35, 42a, 42b, 42c) | HSL-42b and 42c race on re-navigation |
| D10 | `support/ats-fixtures.mjs` Greenhouse job with `first_published` 2 days ago, then the two Phase 2 paste spec files (restored afterwards) | 32 passed, 9 failed. Greenhouse journeys recover (CTJ-02, 10, 18, HV-T4, OUT-02, 05). Undated hosts (careers.example.org, linkedin.com, Ashby, the 2,048-character link) still show "Saved, but hidden: no posted date." | Part of group P2-B is a stale fixture (test). The rest conflicts with EPIC-0006 AC-5.5/5.7 (requirement). |

The `paste` path, `discovery`, `submission`, `features/paste-job-link`, the ATS fixtures and every Phase 2 E2E file are byte-unchanged between `7d99d2d` and HEAD (`git diff --stat` is empty). The Phase 2 regressions were therefore inherited from the EPIC-0006 merge, not caused by Phase 1. Integration at `7d99d2d` ran only the web and contracts tests, so it never surfaced them.

## Adjudications requested

### `qa-check-this-job-paste.int-spec.ts` (2 failures)

- **Cause 1: stale fixture.** `greenhousePosting()` (line 86) returns no `first_published` or `updated_at`.
  - `ats-readers.ts:54` takes the posted date from those fields, so the posting is undated.
  - `visibility.ts:90` then returns `undated` (EPIC-0006 AC-5.5, D7).
  - `discovery.repository.ts:177` calls `startingState(…, hidden=true)`, which gives `not_checked` (`pre-filters.ts:127`, AC-4.3).
  - The PRD keeps this rule for pasted links until the owner decides on proposal P2, and no decision is recorded.
  - Classification: `test`. Owner: qa, the Phase 2 gate session (commits `c637563`, `8fbffb2`). D3 proves the fix restores the cost-pause test.
- **Cause 2: CTJ:183 versus EPIC-0002 D13.** With a dated fixture, Ada (Operator) is evaluated and Bola (invitee) waits, because of `evaluation-allowed.ts` (EPIC-0006 `c78ddf1`: "before slice D only the Operator's postings are evaluated"). PRD D13 (owner, 2026-10-21) confirms that invitee postings wait unevaluated. No built path can give two Candidates with "identical settings" an equal `status`, Eligibility and Match before slice D. The test passed at `40771bf` only because this gate did not exist yet. Classification: requirement conflict. Route: Gherkin/PM, then a qa test correction.

### Frontend's Phase 2 web test updates

| Test | Change | Gherkin row | Verdict |
|---|---|---|---|
| HV:97 | Expects h2 headings `["Hiring search links","Check this job"]` and no Phase 3 text or placeholder. The SOLO and no-hint assertions were removed from this test. | HV:97 Outline row "Phases 2 and 1" | Matches. The removed assertions are carried by `hiring-search-links.test.tsx` "HV:297 Phases 2 and 1" ×2, which asserts SOLO for Other only and C-HP-CHECK-HELP for Frontend; both pass. Not weakened. |
| HV:191 / HV:198 | Tab budget raised from 5 to 15 stops, which is needed because the links section's controls now come before the field. The name sweep adds every link and combobox. | HV:191, HV:198 (Phase 1 part) | Matches. The sweep is stricter than before. Not weakened. |
| CTJ:29 | SOLO is asserted in the no-family state, plus a new assertion that C-HP-CHECK-HELP is absent | HV:297 row "Phases 2 and 1 / Other only → SOLO", deck SA-2 | Not weakened. The SOLO assertion now holds in a state where the spec requires SOLO, instead of depending on load timing. CTJ:29's Background ("Phase 2 has shipped") no longer pins down which help text applies once Phase 1 ships. See BLOCKER[gherkin] QA-P1-R-03 (non-blocking for build). |

## Gherkin coverage check (scenario → test)

Abbreviations: "web" means a mocked component test; "api" means a real integration test; E2E means the real stack, with E1 results. "Pass (BE)" means the backend-authored test passes while the independent QA test fails on a test defect.

### hiring-view.feature

| Line | Scenario (tags) | Tests | Observed |
|---|---|---|---|
| 18, 25, 32, 39, 47, 53, 60, 71 | Frame and view values (@phase1 @phase2) | web HV:18 to HV:71; E2E HV-01 to HV-08 (×6) | **Pass** |
| 90 | Four sections (needs Phase 3) | n/a | Not applicable (Phase 3) |
| 97 | Unshipped phase shows nothing (row "Phases 2 and 1") | web HV:97; E2E HV1-01 | **Pass** |
| 97 | the same, row "Phase 2" | E2E HV-09 | **Failed**. The test is stale (QA-P1-T-04) and the row is unreachable in this build. |
| 113, 120 | Visitor or expired session | web HV:113, HV:120; E2E HV-P1, HV-P2 | **Pass** |
| 127 | Read without a session refused | api `qa-hiring-search-inputs` (24 pass), `hiring-links.int-spec` (28 pass) | **Pass** |
| 134, 148, 157, 169, 182 | Phase 2 writes (CSRF, no session, toast, refused, network) | E2E HV-T1, T2, T3, T5 pass; HV-T4 fails; web HV:157/169/182 pass | **Failed** (HV-T4: P2-B) |
| 191, 198 | Keyboard and accessible names (Phase 1 and 2 parts) | web HV:191/198 pass; E2E HV-13 pass; HV1-13 fails | **Failed** (HV1-13: QA-P1-T-03, test) |
| 206 | Copy announces success | E2E HV1-09, HSL-05; web | **Pass** |
| 212 | Refused copy announced | E2E HV-C2; web HV:212 | **Pass** |
| 219 | Field error linked | E2E HV-12; web | **Pass** |
| 228 | New tab, noopener noreferrer (Phase 1 rows) | E2E HV1-07, HSL-06; web HV:228 | **Pass** |
| 245 | Search-hint statement | E2E HV1-02 (first assertions pass), web HV:245 | **Pass** (statement text) |
| 251 | Statement points to Check this job | web "HV:245 / HV:251 / HV:258" (focus) pass; E2E HV1-02 fails on a URL hash the spec does not require | **Failed** (QA-P1-T-02, test). D5 shows focus and scroll are correct. |
| 258 | Short help with hint on screen | E2E HV1-03; web | **Pass** |
| 265 | Statement before links (375, 1280) | E2E HV1-04 ×2; web HV:265 | **Pass** |
| 278 | Caveat in empty state | E2E HV1-05; web HV:278 | **Pass** |
| 288 | Phase 2 alone (@phase2) | E2E HV-10 | **Failed**: stale, unreachable in this build (QA-P1-T-04) |
| 297 | SOLO exactly when no hint ("Phases 2 and 1" rows) | E2E HV1-06 ×2; web HV:297 ×2 | **Pass** |
| 297 | the same, "Phase 2" rows | E2E HV-10, CTJ-01 | **Failed** (QA-P1-T-04) |
| 316, 324 | Own settings; family never reveals another's | E2E HV1-10, 11, 12; api cross-Candidate | **Pass** |
| 334 | Two tabs | E2E HV-11; web | **Pass** |

### hiring-search-links.feature (all @phase1 except :581 @phase2)

| Line(s) | Tests | Observed |
|---|---|---|
| 29, 41, 51, 59, 70, 78, 96 | E2E HSL-01 to HSL-06; web; contracts `stack-search-links.spec` (84 pass) | **Pass** |
| 87 | Phase 3 | Not applicable |
| 107 (12 rows), 136, 141, 146, 152 | E2E HSL-07 ×12, HSL-09; web HSL:107, HSL:146/152; contracts phrase-table specs | **Pass** |
| 130 | E2E HSL-08 (E1 fail, E2 pass), web HSL:130 | **Failed** in E1 (race, QA-P1-T-05). Behaviour passes in E2 and in D8. |
| 162, 170, 178, 187, 195, 203, 211 (7), 229, 243 | E2E HSL-10 to HSL-17, HSL-19; web | **Pass** |
| 236 | E2E HSL-18 (E1 pass, E2 fail) | **Flaky** (race, QA-P1-T-05) |
| 254, 315 | E2E HSL-20, HSL-26 (E1 pass, E2 fail) | **Flaky** (race) |
| 262, 269, 277 (8), 297, 306, 324, 331 (4) | E2E HSL-21 to HSL-25, HSL-27, HSL-28; contracts | **Pass** |
| 348 (8 rows) | E2E HSL-29 ×8 (4 fail in E1, a different 4 in E2); api `it.each` ×8 pass | **Failed** in E2E (race). Pass (api). |
| 367, 375 | api pass; E2E HSL-31 (E1 pass, E2 fail) | **Flaky** (race) |
| 384 | E2E HSL-30 | **Pass** |
| 392 | E2E HSL-32 (fail E1, flaky E3); api pass | **Failed** (race) |
| 404 | E2E HSL-33 (fail E1) | **Failed** (race) |
| 412 | E2E HSL-34 | **Pass** |
| 420, 431 | E2E HSL-35 | **Failed** (QA-P1-T-06, test: locator). D7 shows correct markup and text. |
| 439 | E2E HSL-36 (fail E1) | **Failed** (race) |
| 448 (4), 465 | E2E HSL-37 ×4, HSL-38 (E1 pass, E2 fail) | **Flaky** (race) |
| 473, 481 | E2E HSL-39, HSL-40 (fail E1) | **Failed** (race) |
| 491 | E2E HSL-41; golden spec | **Pass** |
| 500 | E2E HSL-01/HSL-23 with api DSH:35/54 | Pass (view), Pass (BE) for the email (QA DSH test fails: QA-P1-T-01) |
| 510 (3 rows) | E2E HSL-42a pass; HSL-42b and 42c fail | **Failed** (QA-P1-T-05, re-navigation race). D9 passes. |
| 524, 541 | E2E HSL-43, HSL-44 | **Pass** |
| 531 | Phase 3 tables | Not applicable |
| 549, 559, 566, 573, 581 | E2E HSL-45 to HSL-49, HV1-05 | **Pass** |
| 591, 597, 604, 610 | E2E OUT1-01, OUT1-03, HSL-50; api | **Pass** |
| 617, 624, 631 | E2E HSL-51 ×3; api | **Pass** |
| 640 | contracts `stack-search-links.spec` (84 pass) | **Pass** |

### daily-summary-hiring.feature (@phase1)

| Line | QA test (`qa-daily-summary-hiring`) | Backend test | Observed |
|---|---|---|---|
| 20, 28, 36, 47, 55, 63, 78, 102 | DSH:19, 27, 35, 46, 54, 62, 77, 101, plus the AC 4.1 verification test: **fail** (CRLF) | `email-hiring-links.spec` (16), `stack-posts-summary.int-spec` (18), `hiring-links.int-spec` (28): all pass | **Pass (BE)**. The QA oracle fails on a test defect (QA-P1-T-01). D1/D2 show the product output equals the oracle. |
| 71, 87, 93, 111, 128 | DSH:70, 86, 92, 110 ×2, 127: pass | pass | **Pass** |
| 121 | not authored (needs EPIC-0002 slice F) | existing sender | Not run (scope) |
| 273 | golden snapshot plus `stack-posts-summary.int-spec` | pass | **Pass** |

### check-this-job.feature (@phase2 regression)

| Line(s) | Tests | Observed |
|---|---|---|
| 29 | web CTJ:29 pass; E2E CTJ-01 fail | **Failed** (QA-P1-T-04, stale precondition) |
| 35, 44 | E2E CTJ-02 fail, CTJ-03 pass; web pass | **Failed** (P2-B, undated fixture) |
| 50 | E2E CTJ-04 fail (Ashby: "Saved, but hidden: no posted date.") | **Failed** (P2-B) |
| 59, 69, 78, 99, 126, 148, 155 | E2E CTJ-05, 06, 07 ×5, 09, 12 ×5, 15, 16 ×4 (CTJ-06 failed in E2 only); web | **Pass** (CTJ-06 flaky in E2) |
| 93, 109, 116, 140, 174 | E2E CTJ-08, 10, 11, 13, 14, 17 (14 passes; the rest fail); web pass | **Failed** (P2-B) |
| 168 | api `qa-check-this-job-paste` :158 test: pass | **Pass** |
| 183 | api :173 test fails | **Failed** (QA-P1-R-02, requirement, plus the fixture) |
| 190, 206 | covered by the same request (Phase 2 gate TC-019/020) | Pass (inherited reasoning; no new evidence) |
| 212 | api cost-pause test fails | **Failed** (QA-P1-T-07, undated fixture) |
| 221, 228 | E2E CTJ-18, CTJ-19 fail | **Failed** (P2-B) |

### outbound-and-separation.feature

| Line | Tests | Observed |
|---|---|---|
| 18 (Phase 1 rows) | E2E OUT1-01, 02, 03, 04 | **Pass** |
| 18 (Phase 2 rows) | E2E OUT-01 pass; OUT-02, 03, 04 fail | **Failed** (P2-B) |
| 50 (generated-link row) | OUT1-05; DSH (FakeSmtp) | **Pass** |
| 66, 73 (Phase 1 part) | OUT1-01, HSL-51, DSH:92 | **Pass** |
| 81 | api cost-pause test | **Failed** (QA-P1-T-07) |
| 150 | full turbo run | **Failed** (check 2) |
| 156 | E2E OUT-05 (expects the pre-EPIC-0006 toast; the product hides the undated paste) | **Failed** (P2-B). D10 recovers it with a dated fixture. |
| 164 | OUT-06, OUT1-05 | **Pass** |

No PRD acceptance criterion in Phase 1 scope lacks a scenario. Not run by scope: DSH:121 and the Phase 3 rows.

## Blockers and repair handoff

Candidate for every item: `c02a3897facb6a816c3740acf66476c49bd84f7a` (clean). Evidence is in `/tmp/qa-gate-evidence/`.

**BLOCKER[qa]: QA-P1-T-01. `qa-daily-summary-hiring.int-spec.ts` searches CRLF text for `\n`; 9 of 17 tests fail.**
- Category: `test`. Source: Phase 1 QA authoring (`b077415`). The authoring smoke ran on a base where the feature was absent, so the 404 failures masked this bug.
- Expected (daily-summary-hiring.feature :20 to :102, deck C-HP-EMAIL-*): the "Hiring search links" part follows the Stack posts links. The product does this (D1).
- Actual: `plainText()` keeps `\r\n`, and `hiringPart()` searches for `"Hiring search links\n"`, so it finds -1.
- Reproduce: `cd apps/api && npx vitest run --project integration test/qa-daily-summary-hiring.int-spec.ts` exits 1 with 9 failed.
- Correction to approve: normalise CRLF in the helper, as `stack-posts-summary.int-spec.ts:250` does. Assertions stay unchanged. With that change, D2 passes 17 of 17.

**BLOCKER[qa]: QA-P1-T-02. HV1-02 asserts the URL ends in `#check-this-job`.**
- Category: `test`. Source: Phase 1 QA authoring (`9ee4f70`).
- Expected (HV:251 "the link moves to the Check this job section"; design-spec.r1 B1 step 1 "scrolls to and focuses that heading"): neither requires a URL change.
- Actual: the link has `href="#check-this-job"`; its click handler calls `preventDefault` and focuses the heading. The heading is focused and in the viewport (D5).
- Reproduce: `pnpm --filter @eve/e2e e2e` → HV1-02 `toHaveURL(/#check-this-job$/)` receives `…/stack-posts?view=hiring`.
- Correction to approve: drop the URL-hash assertion and keep the focus and viewport assertions.

**BLOCKER[qa]: QA-P1-T-03. HV1-13 relies on `ArrowDown` changing a native `<select>`.**
- Category: `test`. Source: Phase 1 QA authoring.
- Expected (HV:191): the Role family choice can be reached and operated by keyboard. A native `<select>` meets this by platform behaviour.
- Actual: on macOS headless Chromium, `ArrowDown` leaves the value at `senior_frontend` (D6). Every other part of HV1-13 passes once the value changes.
- Reproduce: the full E2E run → `toHaveURL(/family=backend/)` times out.
- Correction to approve: operate the select with a platform-independent key path (`selectOption` after keyboard focus, or type-ahead), then keep the Tab-order and copy assertions.

**BLOCKER[qa]: QA-P1-T-04. Phase 2 E2E specs HV-09, HV-10 and CTJ-01 still assume "Phase 2 ships alone".**
- Category: `test`. Source: Phase 2 E2E authoring (`25c578f`). The Phase 1 authoring report states they are "unchanged and still valid with Phase 1 shipped", which is wrong for these 3.
- Expected (HV:97 row "Phases 2 and 1"; HV:297 rows): Hiring search links then Check this job; C-HP-CHECK-HELP for Frontend.
- Actual: the product matches the Gherkin. The tests expect `["Check this job"]` only, the SOLO text, and no hint.
- Correction to approve: retarget them to the "Phases 2 and 1" rows, mirroring the frontend's web changes (HV:97; CTJ:29 in the no-family state). The Phase-2-alone rows (HV:288 and the "Phase 2" rows of HV:97 and HV:297) cannot be reached in this build; record them as not applicable.

**BLOCKER[qa]: QA-P1-T-05. Race in the Phase 1 E2E page object: tests read hrefs and queries before the links render.**
- Category: `test`. Source: Phase 1 QA authoring (`hiring-search-links.phase1.spec.ts` `openAs`, `hiring-view.phase1.spec.ts` `openAs`, HSL-42b, HSL-42c).
- Expected (all affected HSL scenarios): `openAs` waits only until the region is visible, but the region renders in its loading state (design-spec H4 step 1).
- Actual: `linkedinHrefs()` and `alertsQueries()` return `[]` or `undefined`. The failing set changes between runs:
  - E1: HSL-08, 29 ×4, 32, 33, 36, 39, 40, 42b, 42c
  - E2: a different set
  - E3: 6 flaky with retries
- Proof: D8 (99 of 104 pass with a ready-wait) and D9 (42b and 42c pass with a post-navigation wait).
- Reproduce: run `pnpm --filter @eve/e2e e2e` twice and compare the failure lists.
- Correction to approve: wait for the ready state (first link, or the no-family title) in `openAs` and after each re-navigation. Assertions stay unchanged.

**BLOCKER[qa]: QA-P1-T-06. HSL-35 matches C-HP-ANYTECH-NOTE with `exact: true` on a `<p>` that also contains the link.**
- Category: `test`. Source: Phase 1 QA authoring.
- Expected (deck C-HP-ANYTECH-NOTE + -LINK; design-spec B1 step 6): the note with the link inside it.
- Actual: the markup and text are correct (D7). Playwright's exact text match fails on the combined text.
- Correction to approve: match the note text without `exact` (D9 passes), or assert the paragraph text equals note + " " + link.

**BLOCKER[qa]: QA-P1-T-07. The `qa-check-this-job-paste` Greenhouse stub has no posted date (cost-pause test and :173).**
- Category: `test`. Source: Phase 2 QA gate session (`c637563`, `8fbffb2`).
- Expected (outbound :81; CTJ:212): during the cost pause, a paste is saved and waits.
- Actual: the posting is `not_checked` because it is hidden as `undated` (EPIC-0006 AC-5.5, applied to pastes until the owner decides on P2).
- Reproduce: `cd apps/api && npx vitest run --project integration test/qa-check-this-job-paste.int-spec.ts` exits 1 (it also fails on `7d99d2d`, per the backend handoff).
- Correction to approve: add `first_published` within 60 days of the test clock. D3 shows this fixes the cost-pause test.

**BLOCKER[gherkin]: QA-P1-R-01. EPIC-0007 check-this-job r2 conflicts with EPIC-0006 AC-5.5/5.7 for pasted links (14 Phase 2 E2E failures).**
- Category: requirement conflict. Authority: PM and the owner (EPIC-0006 proposal P2 is undecided).
- Affected E2E: CTJ-02, 04, 08, 10, 11, 13, 17, 18, 19, HV-T4, OUT-02, 03, 04, 05.
- Expected per EPIC-0007:
  - CTJ:50 "Job Posting saved." with a status badge
  - CTJ:116 and :140 "the existing unsupported copy with the Manual Application route"
  - OUT:156 "the existing paste form exactly as before"
- Actual per EPIC-0006, as built and merged at `7d99d2d`:
  - A created posting that is hidden shows the B7 line ("Saved, but hidden: no posted date." or "…off-target role.") instead.
  - An unsupported host, a linkedin.com URL, a 2,048-character example.org link and Ashby without a date are always undated, so they are always hidden.
- Integration deliberately put B7 into the `check` form (integration.md).
- Phase 1 did not cause this: the paths are byte-unchanged since `7d99d2d`.
- Decision needed:
  - Option (a): accept P2 (exempt pastes from undated and off-target), which makes it a code change for the EPIC-0006 owner.
  - Option (b): revise check-this-job/outbound scenarios to name the B7 line when the paste is hidden.
- After the decision, qa updates the E2E fixtures and expectations. A dated Greenhouse fixture alone recovers 6 of the 14 (D10).

**BLOCKER[gherkin]: QA-P1-R-02. CTJ:183 ("identical settings give the same stored result") cannot hold before EPIC-0002 slice D.**
- Category: requirement conflict. Authority: PM (EPIC-0002 PRD D13).
- Expected: equal status, Eligibility and Match for Ada and Bola.
- Actual: the Operator's posting is evaluated and the invitee's waits (`evaluation-allowed.ts`; D4 evidence).
- Decision needed: scope :183 to the fields that are equal before slice D (origin, skip, Role family, apply mode), or defer the status, Eligibility and Match equality to slice D. qa then corrects the :173 test.

**BLOCKER[gherkin]: QA-P1-R-03 (non-blocking for build). CTJ:29 Background "Phase 2 has shipped" with the SOLO help.**
- Once Phase 1 ships and a family is targeted, HV:297 requires C-HP-CHECK-HELP, which contradicts CTJ:29 as written.
- Proposed: CTJ:29 cites the SOLO or CHECK-HELP rule of HV:297.

### Observation, not a gate item

The api logged `ApiExceptionFilter Error: no result` 12 times during E1, on `GET /v1/submission/status` according to the traces. It happened during both passing and failing tests and no assertion depends on it. The likely cause is an `executeTakeFirstOrThrow` in `submission-state.service.ts` or `sample.repository.ts` for a Candidate with no row, but I have not verified this. Route to triage. It was not investigated further, because no Phase 1 or Phase 2 scenario reads this endpoint.

## Edge cases and adversarial scenarios

- A term with `"`, which the contract strips (SEC-E7-04). The Job criteria pattern forbids it, but an older row could hold it.
- A `family` URL value with markup or a trailing space. HSL-16 covers 7 rows and passes.
- 40 terms in 10 groups with 1 LinkedIn and 1 Google link each. Covered in the email by the backend; the QA test is blocked by T-01.
- `job_preferences` row that is malformed, or has keys renamed by EPIC-0002 B1. `hiring-hints.spec` catches renames.
- A settings save during a load. HSL-44 passes.
- A two-tab family choice that is not saved. HSL-15 passes.
- Clipboard refused, and clipboard granted. Both pass.

## Risk areas

- **EPIC-0006 × EPIC-0007 pastes.** The hidden rules change what Check this job shows for most pasted URLs (R-01). Users will see "Saved, but hidden" for every unsupported host.
- **Invitee evaluation gate.** Bola's pastes never evaluate before slice D (R-02).
- **E2E suite stability.** One race makes about 10 tests flip per run. Until T-05 is fixed, a green E2E run is not reliable evidence.
- **Email CRLF.** Any new QA email oracle must normalise line endings.
- **Duplicated family labels.** `ROLE_FAMILY_LABEL` exists in both the api and the web (backend-spec risk note).
- **Provisional preference keys.** The `job_preferences` keys stay provisional until EPIC-0002 B1.

## Coverage gaps

- DSH:121 (non-recipient) needs EPIC-0002 slice F.
- No axe audit runs; accessible names are checked by locators only.
- Real Google OAuth return and live linkedin.com/google.com links are not exercised; fixtures block them.
- No quiet-host or CI run (Phase 2 FU-3 carries over).

## Regression safety net

`hiring-search-links.test.tsx`, `hiring-view.test.tsx`, `check-this-job-hidden.test.tsx`, contracts `stack-search-links.spec`, api `hiring-links.int-spec` and `stack-posts-summary.int-spec`, the golden Stack posts spec, and E2E OUT1-01 and OUT1-05 (no live host). After the T-0x fixes, add the full Phase 1 and Phase 2 E2E.

## Definition of done

Not met. Required checks 1 to 3 fail on the current candidate. Correcting the 7 qa test defects needs approval through the controller, and R-01 and R-02 need Gherkin/PM decisions before the Phase 2 regression can be green. QA verification does not authorize merge or deployment.

## TL;DR for downstream agents

Candidate `c02a389` failed the QA gate on all three checks. Phase 1 product behaviour looks correct in every observed state:
- links, encoding, the family picker, hints, the empty state, keyboard and names, tenancy, no outbound hosts
- the daily-summary part, confirmed by direct dump and by passing backend tests

The failures fall into three groups:
- QA-authored test defects (T-01 to T-07): a CRLF helper, a page-object race, three over-strict or platform-dependent assertions, stale Phase-2-alone E2E specs, and an undated fixture
- two requirement conflicts inherited from the EPIC-0006 merge at `7d99d2d` (R-01: hidden pastes; R-02: invitee evaluation)
- host-load api failures, which pass on rerun

Next controller route:
1. Gherkin/PM decide R-01 and R-02.
2. The qa test owner corrects T-01 to T-07 with approval.
3. A fresh QA gate reruns checks 1 to 3 on the new candidate.
4. Then Security candidate review and fresh independent code review.

Release Manager is not enabled.

## Cost

Mode `reporting_only`. Estimate unavailable (no pricing or token telemetry). Actual cost unavailable for this session.
