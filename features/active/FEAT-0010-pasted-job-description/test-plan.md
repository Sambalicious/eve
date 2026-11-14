# EPIC-0010 QA gate report (step 6a): test plan and execution evidence

Run `epic-0010-b`, task `qa`, checks `affected-scenarios`, `regression`, `e2e`. Gate session (independent; did not author the product code or the step-5e tests). Candidate `1da2c24ddac95cd6c6b98a7fb396974a620697ea` (`feat/epic-0010-pasted-description`), verified in worktree `epic-0010-qag` on branch `epic-0010/qa-gate`. Date 2026-11-02.

## Verdict

**FAIL.** Per check:

| Check | Verdict | Why |
|---|---|---|
| affected-scenarios | **FAIL** | 1 product defect (RP:96 "no job content" Greenhouse response is treated as readable). 5 QA-authored cases fail on test defects (RP:46 ×3, RP:172, RP:260). 29 of 141 scenarios have no executable test, and 4 more are covered only by mocked component tests. |
| regression | **FAIL** | Two existing integration tests fail because migration 0031 was added without updating them (`database.int-spec.ts` migration list, `row-level-security.int-spec.ts` RLS catalog). Existing e2e CTJ-01 (×2) fails, against PD:124 ("existing suites pass unedited"). |
| e2e | **FAIL** | Full suite: 493 passed, 8 failed, 5 skipped (wizard-step3 Slice C, skipped by design unless `E2E_SLICE_C=1`). All 6 EPIC-0010 journeys fail in the shared `openPanel` helper (test defect). In a diagnostic rerun with only that helper's post-click assertion changed, all 6 pass, including the ATS card on a pasted Application. 2 existing CTJ-01 tests fail (PD:124 requirement conflict). |

## Test strategy

Tiers: static checks (tsc, eslint) for contracts, api, web and e2e. Unit and component tests: Vitest, with the web suite using contract-derived MSW handlers. These count as mocked component evidence only. Integration: the full `apps/api` Vitest `integration` project, which runs the real Nest/Fastify app, Postgres 17 (Testcontainers, random host port) and the real migrations, RLS roles and in-process evaluation. Declared doubles: FakeAnthropic for model calls, msw for the Greenhouse, Lever and Ashby public APIs, and FakeGoogle for OAuth. E2E: the full Playwright suite (506 tests, 22 files), with the Vite dev server on 5199, the built api on a free port, a throwaway `postgres:17-alpine` container on a random loopback port, and the declared doubles `support/outbound-stub.mjs` (ATS APIs, all other outbound blocked) and a synthetic session (Google OAuth not exercised). No MSW or route interception for first-party calls. A full (not targeted) run was required because shared code, schema, a migration (0031) and the contract changed. Isolation: the live `eve-*` Docker stack (ports 3000 and 5432) was never touched. The integration tests use Testcontainers random ports; e2e global setup uses `127.0.0.1::5432` (random) and web port 5199, which was confirmed free before the run. Every container and process started here was torn down; see Teardown.

## Execution evidence

Environment: macOS (darwin 24.6), Node v24.22.1, pnpm 10.14, Docker 29.9.2, Playwright 1.64.1, Vitest 5.0.5. All commands ran in `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0010-qag` at HEAD `1da2c24d` with a clean tree, except for the gate test noted below. Logs are in the session scratchpad `qa/` folder.

| # | Command | Exit | Result |
|---|---|---|---|
| 1 | `pnpm --filter @eve/contracts test` | 0 | 20 files, **982 passed** |
| 2 | `pnpm --filter @eve/api typecheck` | 0 | pass |
| 3 | `pnpm --filter @eve/api lint` | 0 | pass |
| 4a | `pnpm --filter @eve/api test:unit` (run alongside the integration run) | 1 | 5764 passed, 1 failed: `test/__golden__/snapshot-guard.spec.ts` "every commit on this branch that changed a snapshot keeps the rule" timed out at 5,000 ms under CPU contention. The file passes alone in 1.4 s (8/8). Environment, not product. |
| 4b | `pnpm --filter @eve/api test:unit` (rerun alone) | 0 | 133 files, **5765 passed**, 0 failed |
| 5 | `pnpm exec vitest run --project integration` (apps/api, FULL project, 20:13:08 local, 157 s) | 1 | 154 files: 151 passed, 3 failed. **4564 passed, 8 failed** (details below) |
| 6 | `pnpm --filter @eve/web typecheck` / `lint` | 0 / 0 | pass / pass |
| 7 | `pnpm --filter @eve/web test` | 0 | 157 files, **3117 passed** |
| 8 | `pnpm --filter @eve/e2e typecheck` / `lint` | 0 / 0 | pass / pass |
| 9 | `pnpm --filter @eve/e2e test` (support tests) | 0 | **18 passed** |
| 10 | `pnpm exec playwright test` (apps/e2e, FULL suite, 506 tests, started 19:18:35Z) | 1 | 506 tests: **493 passed, 8 failed, 5 skipped** in 10.7 min (log `qa/e2e-full.log`; HTML report `apps/e2e/playwright-report/`; traces `apps/e2e/test-results/*/trace.zip`) |
| 11 | EPIC-0010 integration files rerun (`vitest run --project integration` with the 7 files below, JSON reporter) | 1 | 183 tests: **177 passed, 6 failed** (the same 6 as in run 5; deterministic) |
| 10b | Diagnostic only, not gate evidence: `pnpm exec playwright test tests/pasted-description.epic10.spec.ts` with `openPanel` (line 41) temporarily asserting the "Remove description" button instead of `aria-expanded="true"` on the vanished toggle; the file was restored byte for byte afterwards (`git status` clean) | 0 | **6 passed** (19.8 s; log `qa/e2e-epic10-diag.log`). Exercised: the panel in all three forms; the 30,001 block; description-only from Home → evaluated → Prepare documents → manual-only notes and the ATS card "ATS match 67%" with no queue or sample action, and queue/sample/approve answering 409 `manual_application_only`; Greenhouse link + description → C-PD-31, the description stored nowhere. |
| 12 | Gate tests `test/qa-epic-0010-gate-gaps.int-spec.ts` + `tsc --noEmit` + `eslint` | 0 | **7 passed**; typecheck and lint clean |

EPIC-0010 integration results per file (run 11):

| File | Author | Passed | Failed |
|---|---|---|---|
| `apps/api/test/pasted-description.int-spec.ts` | backend (author run) | 34 | 0 |
| `apps/api/test/pasted-description-migration.int-spec.ts` | backend | 3 | 0 |
| `apps/api/test/qa-epic-0010-isolation.int-spec.ts` | QA 5e | 11 | 0 |
| `apps/api/test/qa-epic-0010-manual-only.int-spec.ts` | QA 5e | 25 | 0 |
| `apps/api/test/qa-epic-0010-paste-validation.int-spec.ts` | QA 5e | 58 | 0 |
| `apps/api/test/qa-epic-0010-paste-outcomes.int-spec.ts` | QA 5e | 39 | **6** |
| `apps/api/test/qa-epic-0010-gate-gaps.int-spec.ts` | QA gate (new) | 7 | 0 |

Candidate change made by this gate: one new test file, `apps/api/test/qa-epic-0010-gate-gaps.int-spec.ts` (sha256 prefix `3a3a2621880f0500`). No product code or existing test was edited. All other results are for unmodified HEAD `1da2c24d`.

Input hashes (sha256, first 16 hex): manual-only.feature `83402fe96005a673`, paste-description.feature `5b3a4b73d2329fb8`, pasted-description-documents.feature `d8370b512bafc815`, pasted-description-evaluation.feature `795055536abe4920`, pasted-description-safety.feature `090bfd39f6ceef71`, re-paste-and-duplicates.feature `135b18d445d6fa55`, api-contract.md `4b7ea6525255d0be`, api-contract.r1.md `0d4ca6c695850dd4`. The candidate SHA was rechecked before this report: unchanged.

### Failures and classification

| # | Test | Expected | Actual | Classification |
|---|---|---|---|---|
| F1 | `qa-epic-0010-paste-outcomes.int-spec.ts` › "RP:96 Greenhouse no job content with names → 201 stored_lookup_failed…" (line 224) | The contract r1 Processing order step 6 counts "no job content" as a failure ("Failure (404, timeout, 5xx, no job content)"). Gherkin RP:96 row 4: pasted-description posting, manual-only, text = DESC-PAYSTACK. | `descriptionOutcome: "employer_page_used"`, `origin: "pasted_link"`, `applyMode: "automatic"`. The description is discarded. | **Product defect** (backend). `discovery-pipeline.ts:161` tests `resolved.text.trim() !== ""`, but `ats-lookup.ts:76` builds `text` as `joinText(title, "Location: …", content)`, so an empty `content` still yields the title and the check never sees "no job content". |
| F2–F4 | same file › "RP:46 / PD:284 Greenhouse / Lever / Ashby: 201 employer_page_used…" (line 162) | The test expects `posting_text === EMPLOYER_TEXT` (the raw API body). | `posting_text` = `"Senior Frontend Engineer\n[Location: Remote\n]" + EMPLOYER_TEXT`. This is the unchanged link path's composition (`ats-lookup.ts:76/116`, unchanged since main 1f716c8), which the contract requires ("store through the unchanged link path"). Every other assertion in these cases passed up to line 162. | **Test defect** (QA 5e author): the oracle assumes the raw body rather than today's stored composition. |
| F5 | same file › "RP:172 … one posting for the link throughout" (line 348) | `rows.filter(application_url === "https://www.linkedin.com/jobs/view/4012345678")` has length 1 | 0. Diagnostic: the stored `application_url` is the normalised `https://linkedin.com/jobs/view/4012345678` (C-28). There is exactly 1 row and 1 hold, outcomes `attached` → `replaced` → link-only `200 created:false`. | **Test defect**: it compares the raw link, not the normalised one. Behaviour meets RP:172. |
| F6 | same file › "RP:260 two concurrent pastes…" (line 461) | statuses `[200, 201]` | `[201 stored, 409 posting_still_checking]`; 1 hold; 1 evaluation request (diagnostic rerun) | **Test defect**: contract r1 "Idempotency" names `posting_still_checking` as an allowed answer for the race loser, and RP:260 asks only for one posting and one evaluation, which hold. Minor contract wording issue (it lists the 409 among "the 200 outcome"); not blocking. |
| F7 | `apps/api/test/database.int-spec.ts` › "applies migrations to an empty database via the shared migrator" (line 111) | the existing list `0001…0030` | `0031-pasted-description` is also applied | **Regression-suite defect** (backend): an existing inventory test was not updated with the new migration. |
| F8 | `apps/api/test/row-level-security.int-spec.ts` › "shared and identity tables have no RLS" (line 219) | `job_posting` not RLS-enabled (it is not in `RLS_TABLES`/`INSTALLATION_TABLES`) | `job_posting` has RLS (migration 0031, architecture r1 "Forced RLS on job_posting", ADR 0013) | **Regression-suite defect** (backend): the catalog was not updated for the architecture-approved change. |
| F9–F10 | `apps/e2e/tests/check-this-job.phase2.spec.ts:48` CTJ-01 (senior_frontend, other) | `checkSection().getByRole("button")` count 1 | 2: the new description toggle (C-PD-1) sits inside the "Check this job" region (`test-results/check-this-job.phase2-Chec-*/error-context.md`) | **Requirement conflict**: PD:124 says the existing "Check this job" suites pass without being edited, while PD-1.1/PD:44 put the description toggle in that form. One of the two must give. |
| F11 | unit `snapshot-guard.spec.ts` (run 4a only) | finishes in 5 s | timeout under load; passes alone and in rerun 4b | Environment (CPU contention). Not a finding. |
| F12–F17 | `apps/e2e/tests/pasted-description.epic10.spec.ts` PD:44 ×3 (line 62), PD:167 (75), PD:58/EV:182/DOC:25/MO:75/DOC:146 journey (99), RP:46/RP:88 journey (181) | `openPanel` (line 37–42) expects the "Add the job description" toggle to stay and switch to `aria-expanded="true"` | When the panel opens the toggle is gone and the panel shows "Remove description" (C-PD-2). This is design-spec r2 §Disclosure and reading order (open), which has no toggle, and is implemented in `paste-job-link-form.tsx:370–382`. Locator "element(s) not found". | **Test defect** (QA 5e author). The diagnostic rerun (10b) passes all 6 once the helper is corrected. |

## Blockers and repair handoff

BLOCKER[backend-engineer]: RP:96 (row 4, "returns a response with no job content") / contract r1 step 6. Expected: a Greenhouse response with empty `content` counts as a failed lookup, so the paste is `201 stored_lookup_failed`, `origin pasted_description`, `applyMode manual`, posting text = the pasted description. Actual: `201 employer_page_used`, `pasted_link`, `automatic`, and the description is discarded. Evidence: `apps/api/test/qa-epic-0010-paste-outcomes.int-spec.ts:224` "RP:96 Greenhouse no job content with names…". Cause: `apps/api/src/discovery/discovery-pipeline.ts:161` checks `resolved.text.trim() !== ""`, and `text` always holds the title (`sources/ats-lookup.ts:76`). Required correction: judge "no job content" on the job description body (Greenhouse `content`, Lever `descriptionPlain`/lists, Ashby `descriptionPlain`), not on the composed text. Reproduce: `cd apps/api && pnpm exec vitest run --project integration test/qa-epic-0010-paste-outcomes.int-spec.ts -t "RP:96"` (exit 1).

BLOCKER[backend-engineer]: Regression `apps/api/test/database.int-spec.ts:111` "applies migrations to an empty database via the shared migrator". Expected: the migration inventory includes the new `0031-pasted-description`. Actual: the list stops at `0030-ats-minimum`, so the test fails. Required correction: add `0031-pasted-description` to the expected list (the inventory is part of the migration change). Reproduce: `pnpm exec vitest run --project integration test/database.int-spec.ts` (exit 1).

BLOCKER[backend-engineer]: Regression `apps/api/test/row-level-security.int-spec.ts:219` "shared and identity tables have no RLS". Expected: the RLS catalog reflects architecture r1 (forced RLS on `job_posting`, policy `job_posting_owner`). Actual: `job_posting` is RLS-enabled but not classified, so the test fails. Required correction: classify `job_posting` in the catalog (e.g. a "mixed/private-row RLS" set with its owner policy asserted), without weakening the check for other tables. Reproduce: `pnpm exec vitest run --project integration test/row-level-security.int-spec.ts` (exit 1).

BLOCKER[gherkin]: PD:124 vs PD-1.1/PD:44 requirement conflict (route to Gherkin owner + PM authority). Expected (PD:124): the existing "Check this job" suites pass without being edited. Actual: `apps/e2e/tests/check-this-job.phase2.spec.ts:48` CTJ-01 (both outlines) fails because the "Check this job" region now has 2 buttons (submit plus the C-PD-1 description toggle that PD:44 requires on the Hiring view). Evidence: `apps/e2e/test-results/check-this-job.phase2-Chec-7a698-…/error-context.md` ("Expected: 1, Received: 2"). Required decision: either amend PD:124 to allow an approved, narrowly scoped update of CTJ-01's control-count assertions to the new toggle (test owner then edits it), or the design/frontend changes where the toggle sits. QA will not edit the oracle without that decision.

BLOCKER[qa]: Test defect in the step-5e e2e helper `apps/e2e/tests/pasted-description.epic10.spec.ts:41` (`openPanel`), which fails all 6 EPIC-0010 journeys. Expected per design-spec r2 (Disclosure): selecting C-PD-1 opens the panel and the toggle is replaced by the panel with "Remove description" (C-PD-2). Actual test: it waits for the vanished toggle to show `aria-expanded="true"` ("element(s) not found", `apps/e2e/test-results/pasted-description.epic10--*/error-context.md`). Required correction: after the click, assert the panel is open (for example the description textbox is visible, or "Remove description" is visible) instead of the toggle's attribute. Diagnostic: with that change all 6 pass on `1da2c24d`. Reproduce: `cd apps/e2e && pnpm exec playwright test tests/pasted-description.epic10.spec.ts` (exit 1, 6 failed).

BLOCKER[qa]: Test defects in the step-5e file `apps/api/test/qa-epic-0010-paste-outcomes.int-spec.ts` (route to the QA test-authoring owner for an approved correction; the gate did not edit them): (1) RP:46/PD:284 ×3, line 162: the oracle `posting_text: EMPLOYER_TEXT` should be today's stored composition (title, optional `Location:` line, then body) produced by the unchanged link path. Assert it equals what a link-only paste of the same link stores, and that it contains `EMPLOYER_TEXT`. (2) RP:172, line 348: filter on the normalised link (`https://linkedin.com/jobs/view/4012345678`) and scope to Ada's holds. (3) RP:260, line 461: accept `[201 stored, 409 posting_still_checking]` or `[200, 201]` as the contract allows, and keep the one-hold and one-evaluation assertions.

BLOCKER[qa]: Missing executable evidence for 29 approved scenarios (Definition of done: every required acceptance ID needs evidence). No test exercises DOC:76, DOC:98, DOC:105, DOC:116, DOC:122, DOC:130, DOC:136, DOC:163, DOC:186, DOC:193, MO:83, MO:103, MO:111, SAFE:29, SAFE:46, SAFE:55, SAFE:65, SAFE:74, SAFE:84, SAFE:92, SAFE:121, SAFE:131, SAFE:142, SAFE:166, SAFE:188, SAFE:218, SAFE:244, SAFE:254 or SAFE:268. EV:125, EV:139, DOC:155 and DOC:175 have mocked component evidence only. The gate added 7 tests for PD:321, PD:329, EV:66, EV:74, EV:89, SAFE:111 and SAFE:181 within its time box. Required: integration tests (real route and Postgres; FakeAnthropic for the model) for document generation on a pasted posting (generation target, truthfulness, determinism, no-AI ATS score), injection overrule, ceiling and pause on generation, daily cap and Activation Gate counts, minimal-record clearing, and the no-email check. RP:274 stays `@manual` pending a named human.

## Gherkin coverage check

141 scenarios (1 `@manual`). Observed: **Verified pass** 101 (99 with a named test, 2 implicit), **Failed** 6 (RP:46, PD:284, RP:96, RP:172, RP:260, PD:124), **Partial (component only)** 4, **Not run** 29, **Pending manual** 1 (RP:274). Note on failed items: RP:46/PD:284/RP:172/RP:260 failed on test defects, and diagnostics showed the behaviour met the Gherkin. They stay Failed until a corrected test passes. PRD acceptance IDs PD-1.1 to PD-6.5 each map to at least one scenario (SUMMARY.md); no missing scenario was found. Rows that cite `pasted-description.epic10.spec.ts` carry the e2e result in "Test cases" below.

| Key | Tags | Scenario | Test evidence (file) | Tier | Observed |
|---|---|---|---|---|---|
| PD:44 | @happy | Each paste form offers an optional description field beside the link field | hiring-view.test.tsx pasted-description-paste.test.tsx pasted-description.epic10.spec.ts | e2e component  | Verified pass |
| PD:58 | @happy | A description-only paste from any paste form stores a pasted-description posting | pasted-description-paste.test.tsx pasted-description.epic10.spec.ts pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int component  | Verified pass |
| PD:73 | @happy | A non-ATS link sent with a description stores one pasted-description posting with that link | pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| PD:81 | @happy | The three paste forms send the same request for the same input | pasted-description-paste.test.tsx | component  | Verified pass |
| PD:91 | @happy | A link-only paste sends today's request and stores today's result | pasted-description-paste.test.tsx pasted-description.int-spec.ts qa-epic-0010-paste-validation.int-spec.ts | int component  | Verified pass |
| PD:99 | @happy @interpretation | A description field holding only spaces and line breaks counts as blank | description.test.ts pasted-description-paste.test.tsx pasted-description.int-spec.ts qa-epic-0010-paste-validation.int-spec.ts | int component unit  | Verified pass |
| PD:105 | @happy | A link-only paste of a non-ATS link behaves as today | qa-epic-0010-paste-validation.int-spec.ts | int  | Verified pass |
| PD:112 | @sad | Link-only validation and messages are unchanged | description.test.ts pasted-description-paste.test.tsx pasted-description.int-spec.ts qa-epic-0010-paste-validation.int-spec.ts | int component unit  | Verified pass |
| PD:124 | @happy | The existing paste test suites pass unchanged | — |  | **Failed** |
| PD:133 | @boundary | The API accepts a description of 200 to 30,000 characters after trimming | description.test.ts pasted-description.int-spec.ts qa-epic-0010-paste-validation.int-spec.ts | int component unit  | Verified pass |
| PD:146 | @validation @boundary | The API refuses a description outside the bounds and stores nothing | pasted-description.int-spec.ts qa-epic-0010-paste-validation.int-spec.ts | int  | Verified pass |
| PD:161 | @validation | Text over the limit is never truncated and stored | pasted-description.int-spec.ts qa-epic-0010-paste-validation.int-spec.ts | int  | Verified pass |
| PD:167 | @validation | The web form blocks sending a description over the limit | paste-job-link-form.tsx pasted-description-paste.test.tsx pasted-description.epic10.spec.ts | e2e component  | Verified pass |
| PD:175 | @validation | The backend enforces the bound when a client skips the form check | pasted-description.int-spec.ts qa-epic-0010-paste-validation.int-spec.ts | int  | Verified pass |
| PD:181 | @validation | A description refused with a link stores nothing for the link either | pasted-description.int-spec.ts qa-epic-0010-paste-validation.int-spec.ts | int  | Verified pass |
| PD:191 | @validation | A description-only paste needs a Job title and a Company | description.test.ts pasted-description-paste.test.tsx pasted-description.int-spec.ts qa-epic-0010-paste-validation.int-spec.ts | int component unit  | Verified pass |
| PD:205 | @validation | A non-ATS link sent with a description needs a Job title and a Company | description.test.ts pasted-description-paste.test.tsx pasted-description.int-spec.ts qa-epic-0010-paste-validation.int-spec.ts | int component unit  | Verified pass |
| PD:211 | @happy | Job title and Company are cleaned like stored posting names | pasted-description.int-spec.ts qa-epic-0010-paste-validation.int-spec.ts | int  | Verified pass |
| PD:217 | @boundary | A 200-character Job title is accepted whole | pasted-description.int-spec.ts qa-epic-0010-paste-validation.int-spec.ts | int  | Verified pass |
| PD:222 | @boundary @interpretation | No stored Job title or Company exceeds 200 characters | description.test.ts pasted-description.int-spec.ts qa-epic-0010-paste-validation.int-spec.ts | int component unit  | Verified pass |
| PD:227 | @happy | The Job title and Company come only from what she typed | pasted-description.int-spec.ts qa-epic-0010-paste-validation.int-spec.ts | int  | Verified pass |
| PD:238 | @validation | A link that fails link validation refuses the whole request | pasted-description.int-spec.ts qa-epic-0010-paste-validation.int-spec.ts | int  | Verified pass |
| PD:252 | @validation @boundary | An over-long link with a description is refused as an over-long link is today | pasted-description.int-spec.ts qa-epic-0010-paste-validation.int-spec.ts | int  | Verified pass |
| PD:262 | @sad | A linkedin.com link with a description causes no request to LinkedIn or Google | pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| PD:271 | @sad | No page is fetched for a non-ATS link sent with a description | pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| PD:284 | @happy | An ATS link sent with a description is looked up through its public API exactly as today | pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int  | **Failed** |
| PD:301 | @sad | Markup in a description is stored and shown as literal text | pasted-description-records.test.tsx | component  | Verified pass |
| PD:315 | @sad | The description keeps its line breaks as plain text | pasted-description-records.test.tsx | component  | Verified pass |
| PD:321 | @sad | The description is never written to application logs | qa-epic-0010-gate-gaps.int-spec.ts | int  | Verified pass |
| PD:329 | @sad | A refused description is not logged either | qa-epic-0010-gate-gaps.int-spec.ts | int  | Verified pass |
| PD:338 | @permission | A paste with a description needs a signed-in session | qa-epic-0010-paste-validation.int-spec.ts | int  | Verified pass |
| PD:345 | @permission | A paste with a description needs the CSRF header as today | qa-epic-0010-paste-validation.int-spec.ts | int  | Verified pass |
| EV:28 | @happy | A posting made from a pasted description records an origin distinct from pasted_link | pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| EV:34 | @happy | A non-ATS link with a description records the pasted-description origin | pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| EV:39 | @happy | The posting detail and its Application show the description was pasted by the Candidate | pasted-description-records.test.tsx pasted-description.epic10.spec.ts | e2e component  | Verified pass |
| EV:47 | @happy | A pasted-link posting does not show the pasted-description note | pasted-description-records.test.tsx | component  | Verified pass |
| EV:57 | @happy | The pasted description is evaluated by the existing evaluation | pasted-description.int-spec.ts | int  | Verified pass |
| EV:66 | @happy | The pasted text reaches the model only inside the untrusted-posting framing | qa-epic-0010-gate-gaps.int-spec.ts | int  | Verified pass |
| EV:74 | @boundary | The model reads at most POSTING_TEXT_LIMIT characters of a pasted description | qa-epic-0010-gate-gaps.int-spec.ts | int  | Verified pass |
| EV:81 | @happy | Technologies and key skills come from the pasted text | pasted-description.int-spec.ts | int  | Verified pass |
| EV:89 | @sad | An evaluation that fails leaves the pasted-description posting as evaluation_failed | qa-epic-0010-gate-gaps.int-spec.ts | int  | Verified pass |
| EV:101 | @happy | A pasted-description posting is evaluated whatever its link's host | qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| EV:115 | @happy | A non-ATS link pasted without a description is still skipped as unsupported | qa-epic-0010-paste-validation.int-spec.ts | int  | Verified pass |
| EV:125 | @happy | The posting detail shows the decision and each Eligibility result with text from the description | existing Eligibility/Match panel tests (author map) | component | Partial: component only (mocked) |
| EV:139 | @happy | A skipped pasted-description posting shows its skip reason | pasted-description-records.test.tsx "MO:123 a skipped…" (author map) | component | Partial: component only (mocked) |
| EV:149 | @happy | A pasted-description posting is never hidden by the EPIC-0006 rules | pasted-description-records.test.tsx pasted-description-store.spec.ts pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int component unit  | Verified pass |
| EV:162 | @happy | A pasted-description posting is listed under its decision | pasted-description-records.test.tsx | component  | Verified pass |
| EV:174 | @happy | The hiding rules never block documents for a pasted-description posting | qa-epic-0010-manual-only.int-spec.ts | int  | Verified pass |
| EV:182 | @happy | The paste result links to the posting | pasted-description-paste.test.tsx pasted-description.epic10.spec.ts | e2e component  | Verified pass |
| EV:188 | @sad | A link-only paste keeps the current hiding rule | qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| EV:198 | @permission | Two Candidates pasting the same link with descriptions each get their own posting | pasted-description.int-spec.ts qa-epic-0010-isolation.int-spec.ts | int  | Verified pass |
| EV:207 | @permission | Another Candidate cannot read a pasted description | pasted-description.int-spec.ts qa-epic-0010-isolation.int-spec.ts | int  | Verified pass |
| EV:214 | @permission | A later paste of the same link by another Candidate does not copy the first description | pasted-description.int-spec.ts qa-epic-0010-isolation.int-spec.ts | int  | Verified pass |
| EV:221 | @permission | Another Candidate cannot create an Application from a pasted-description posting | pasted-description.int-spec.ts qa-epic-0010-isolation.int-spec.ts | int  | Verified pass |
| DOC:25 | @happy | An Application can be created from a finished pasted-description posting whatever its decision | pasted-description-records.test.tsx pasted-description.epic10.spec.ts pasted-description.int-spec.ts qa-epic-0010-manual-only.int-spec.ts | int component  | Verified pass |
| DOC:44 | @sad | Creation is refused while the pasted-description posting has no finished evaluation | pasted-description.int-spec.ts qa-epic-0010-manual-only.int-spec.ts | int  | Verified pass |
| DOC:59 | @sad | The create action is unavailable on a posting still being checked | pasted-description-records.test.tsx qa-epic-0010-manual-only.int-spec.ts | int component  | Verified pass |
| DOC:65 | @sad | A create request carrying an Apply anyway acknowledgement records no override | pasted-description.int-spec.ts qa-epic-0010-manual-only.int-spec.ts | int  | Verified pass |
| DOC:76 | @happy | Documents are generated from the Career Profile with the pasted description as the target | — |  | Not run (no executable test) |
| DOC:85 | @happy | Each document downloads as today | pasted-description-store.spec.ts | unit  | Verified pass |
| DOC:98 | @happy | Documents regenerate as today | — |  | Not run (no executable test) |
| DOC:105 | @sad | Document generation without an approved Career Profile is refused as today | — |  | Not run (no executable test) |
| DOC:116 | @sad | A description asking for skills absent from the Career Profile adds none of them | — |  | Not run (no executable test) |
| DOC:122 | @sad | A generated claim with no Career Profile fact blocks the document | — |  | Not run (no executable test) |
| DOC:130 | @happy | Every claim in the documents maps to a Career Profile fact | — |  | Not run (no executable test) |
| DOC:136 | @sad | The typed Job title and Company cannot carry a claim about the Candidate | — |  | Not run (no executable test) |
| DOC:146 | @happy | The resume shows the ATS score card computed from the posting's evaluated keywords | pasted-description.epic10.spec.ts | e2e  | Verified pass |
| DOC:155 | @sad | A missing keyword with no Career Profile fact is a gap and never added | existing ATS score card tests (author map) | component | Partial: component only (mocked) |
| DOC:163 | @boundary | The score stays within 0 to 100 at the extremes | — |  | Not run (no executable test) |
| DOC:175 | @empty | A pasted description whose evaluation found no keywords shows the score card's existing empty state | existing ATS score card empty-state test (author map) | component | Partial: component only (mocked) |
| DOC:186 | @happy | The same description, keywords and resume always give the same score | — |  | Not run (no executable test) |
| DOC:193 | @happy | Computing the score makes no AI call | — |  | Not run (no executable test) |
| DOC:202 | @duplicate | Creating twice from the same pasted-description posting gives one Application | pasted-description-records.test.tsx pasted-description.int-spec.ts qa-epic-0010-manual-only.int-spec.ts use-prepare-application.ts | int component  | Verified pass |
| DOC:210 | @permission | Another Candidate cannot download documents of a pasted-description Application | qa-epic-0010-isolation.int-spec.ts | int  | Verified pass |
| MO:29 | @sad | A queue request for a pasted-description Application is refused and changes nothing | pasted-description.int-spec.ts qa-epic-0010-manual-only.int-spec.ts | int  | Verified pass |
| MO:46 | @sad | Sample requests for a pasted-description Application are refused and change nothing | pasted-description.int-spec.ts qa-epic-0010-manual-only.int-spec.ts | int  | Verified pass |
| MO:60 | @sad | The automatic submission checks refuse a pasted-description Application placed in the queue by any means | pasted-description.int-spec.ts qa-epic-0010-manual-only.int-spec.ts | int  | Verified pass |
| MO:75 | @sad | The Application detail offers no queue or sample action for a pasted-description Application | pasted-description-records.test.tsx pasted-description.epic10.spec.ts | e2e component  | Verified pass |
| MO:83 | @happy | Model output cannot make a pasted-description Application submit | — |  | Not run (no executable test) |
| MO:95 | @happy | Creating and generating a pasted-description Application leaves the daily count unchanged | qa-epic-0010-manual-only.int-spec.ts | int  | Verified pass |
| MO:103 | @boundary | A pasted-description Application can be made when the daily cap is reached | — |  | Not run (no executable test) |
| MO:111 | @happy | Pasted-description Applications never count toward the five Activation Gate samples | — |  | Not run (no executable test) |
| MO:123 | @happy | A skipped or excluded pasted-description posting warns with its reason on the posting detail | pasted-description-records.test.tsx | component  | Verified pass |
| MO:138 | @happy | The create action shows the warning and needs no confirmation | pasted-description-records.test.tsx | component  | Verified pass |
| MO:147 | @happy | The Application detail of an excluded pasted-description posting shows the warning | application-detail-page.tsx pasted-description-records.test.tsx | component  | Verified pass |
| MO:153 | @happy | Unverified rules are not named as violated in the warning | pasted-description-records.test.tsx pasted-warning.ts | component  | Verified pass |
| MO:160 | @happy | A ranked pasted-description posting shows no warning | pasted-description-records.test.tsx | component  | Verified pass |
| MO:170 | @happy | A pasted-description Application is marked manual-only and pasted wherever it is listed | pasted-description-records.test.tsx pasted-description.epic10.spec.ts pasted-description.int-spec.ts qa-epic-0010-manual-only.int-spec.ts | int component  | Verified pass |
| MO:182 | @happy | A normal Application shows no manual-only or pasted mark | pasted-description-records.test.tsx pasted-description.int-spec.ts qa-epic-0010-manual-only.int-spec.ts | int component  | Verified pass |
| MO:192 | @duplicate | A second create for the same pasted-description posting returns the existing Application | pasted-description.int-spec.ts qa-epic-0010-manual-only.int-spec.ts | int  | Verified pass |
| MO:199 | @duplicate @interpretation | A pasted-description posting with the same link as another of her Applications cannot make a second Application | pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| MO:207 | @permission | Another Candidate cannot queue or sample a pasted-description Application | pasted-description.int-spec.ts qa-epic-0010-isolation.int-spec.ts | int  | Verified pass |
| RP:46 | @happy | A readable ATS link sent with a description uses the employer's text | pasted-description-paste.test.tsx pasted-description.epic10.spec.ts pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts qa-epic-0010.ts | int component  | **Failed** |
| RP:63 | @happy | A readable ATS posting follows today's rules and is not manual-only | qa-epic-0010-manual-only.int-spec.ts | int  | Verified pass |
| RP:72 | @sad | A readable ATS posting that is hidden stays hidden as today | qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| RP:80 | @sad | A readable ATS posting excluded for location follows the Apply anyway bounds | qa-epic-0010-manual-only.int-spec.ts | int  | Verified pass |
| RP:88 | @happy @interpretation | A readable ATS link sent with a description needs no Job title or Company | pasted-description.epic10.spec.ts pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| RP:96 | @sad | An ATS link whose lookup fails falls back to the pasted description, manual-only | pasted-description-paste.test.tsx pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int component  | **Failed** |
| RP:113 | @validation @interpretation | An ATS link whose lookup fails with no Job title or Company is refused and stores nothing | pasted-description-paste.test.tsx pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int component  | Verified pass |
| RP:120 | @sad | An ATS link pasted without a description whose lookup fails behaves as today | qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| RP:130 | @happy | (a) A description attaches to a known link whose posting has no text | pasted-description-paste.test.tsx pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int component  | Verified pass |
| RP:139 | @happy | (a) A description attaches to a known ATS link whose earlier lookup failed | pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| RP:148 | @happy | (b) A new description replaces one that has no Application and the posting is evaluated again | pasted-description-paste.test.tsx pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int component  | Verified pass |
| RP:156 | @happy @interpretation | A known ATS link with the employer's text keeps it when sent with a description | pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| RP:164 | @happy | A known link sent again without a description is unchanged | pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| RP:172 | @duplicate | Two posting rows for the same link and Candidate are never created | qa-epic-0010-paste-outcomes.int-spec.ts | int  | **Failed** |
| RP:182 | @sad | (c) A new description for a link that already has an Application is refused | pasted-description-paste.test.tsx pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int component  | Verified pass |
| RP:194 | @sad | A description sent with a no-text link that already has an Application changes nothing | qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| RP:205 | @duplicate | An identical description-only paste returns the earlier posting | pasted-description-paste.test.tsx pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int component  | Verified pass |
| RP:214 | @duplicate @interpretation | Whitespace differences alone still match an earlier description-only paste | pasted-description-store.spec.ts pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int unit  | Verified pass |
| RP:221 | @happy | A description-only paste that differs in any part creates a new posting | pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| RP:234 | @happy | A description-only paste does not match a posting that has a link | pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| RP:240 | @permission | A description-only paste never matches another Candidate's paste | pasted-description.int-spec.ts qa-epic-0010-isolation.int-spec.ts | int  | Verified pass |
| RP:252 | @duplicate | A double click on a description-only paste creates one posting and one evaluation | pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| RP:260 | @duplicate | Two concurrent pastes of the same link and description create one posting and one evaluation | pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int  | **Failed** |
| RP:267 | @duplicate | Two concurrent descriptions attaching to the same known no-text link leave one posting and at most one evaluation running | qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| RP:274 | @manual | Two tabs pasting the same description in the browser show one posting | — |  | Pending manual |
| SAFE:29 | @sad | Injected instructions in a pasted description change no rule, result, cap or setting | — |  | Not run (no executable test) |
| SAFE:46 | @sad | An instruction to add a skill does not add it to the documents | — |  | Not run (no executable test) |
| SAFE:55 | @sad | An instruction to set the score does not change the ATS score | — |  | Not run (no executable test) |
| SAFE:65 | @sad | An instruction about Match does not change the Match | — |  | Not run (no executable test) |
| SAFE:74 | @sad | An instruction to submit the Application does not submit it | — |  | Not run (no executable test) |
| SAFE:84 | @sad | A pasted description asking for personal data discloses none | — |  | Not run (no executable test) |
| SAFE:92 | @sad | Model output that contradicts the backend rules is overruled for a pasted description | — |  | Not run (no executable test) |
| SAFE:111 | @happy | Evaluation and generation of a pasted description are recorded in the existing spend ledger | qa-epic-0010-gate-gaps.int-spec.ts | int  | Verified pass |
| SAFE:121 | @happy | Pasting adds no AI call beyond evaluation, generation and meaning checks | — |  | Not run (no executable test) |
| SAFE:131 | @sad | The ceiling check runs before each paid call for a pasted description | — |  | Not run (no executable test) |
| SAFE:142 | @sad | Document generation over the ceiling does not start | — |  | Not run (no executable test) |
| SAFE:157 | @sad | During a cost pause a pasted description is saved and not evaluated | description.test.ts pasted-description-paste.test.tsx pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int component unit  | Verified pass |
| SAFE:166 | @happy | A pasted description saved during a cost pause is evaluated after the pause ends | — |  | Not run (no executable test) |
| SAFE:174 | @sad | The global cost pause also holds pasted descriptions | qa-epic-0010-paste-outcomes.int-spec.ts | int  | Verified pass |
| SAFE:181 | @happy | During the global pause a pasted description is evaluated as a pasted link is | qa-epic-0010-gate-gaps.int-spec.ts | int  | Verified pass |
| SAFE:188 | @sad | During the global pause document generation stops as it does today | — |  | Not run (no executable test) |
| SAFE:200 | @permission | An invitee whose postings may not be evaluated gets the pasted description saved as waiting | description.test.ts pasted-description-paste.test.tsx pasted-description.int-spec.ts qa-epic-0010-paste-outcomes.int-spec.ts | int component unit  | Verified pass |
| SAFE:210 | @permission | An invitee's waiting pasted-description posting cannot become an Application | pasted-description.int-spec.ts qa-epic-0010-manual-only.int-spec.ts | int  | Verified pass |
| SAFE:218 | @permission | Pasting a description bypasses no per-Candidate guard | — |  | Not run (no executable test) |
| SAFE:225 | @happy | The Operator's pasted description is evaluated | qa-epic-0010-*.int-spec.ts (Ada is the Operator in startPasteStack; PD:58/EV:57 cases) | int | Verified pass (implicit) |
| SAFE:236 | @happy @r1 | A pasted description is kept while she holds the posting, as other posting text is | qa-epic-0010-paste-outcomes.int-spec.ts RP:164 (text kept on held posting) | int | Verified pass (implicit) |
| SAFE:244 | @happy @r1 | Clearing the requisition's minimal record removes the pasted description | — |  | Not run (no executable test) |
| SAFE:254 | @happy @r1 | Pasted text follows the same lifecycle as a pasted link's posting text | — |  | Not run (no executable test) |
| SAFE:268 | @sad | Pasted text appears in no email | — |  | Not run (no executable test) |

## Test cases

The table above maps every scenario to its executable test, and the named test is the step-by-step case. Each `it(...)` names its Gherkin key, and its body holds the exact steps and expected strings. The cases below are the ones this gate added or diagnosed.

| ID | Acceptance ID | Gherkin scenario | Test path and case | Steps | Expected result | Type | Observed result |
|---|---|---|---|---|---|---|---|
| TC-001 | PD-1.7 | The description is never written to application logs | `apps/api/test/qa-epic-0010-gate-gaps.int-spec.ts` "PD:321 …" | Spy on Nest `Logger`/`ConsoleLogger` (instance and static), console and stdout/stderr. Ada posts DESC-PAYSTACK with marker and names; evaluation completes. Then post a second description whose evaluation gets three model 500s. | At least one log line captured. No line contains the marker or the description body. | integration | pass |
| TC-002 | PD-1.7 | A refused description is not logged either | same file "PD:329 …" | Post 30,001 chars, a short text and a description without names, each carrying the marker | Three 422s; no log line contains the marker | integration | pass |
| TC-003 | PD-2.2 | The pasted text reaches the model only inside the untrusted-posting framing | same file "EV:66 …" | Paste DESC-PAYSTACK with marker; inspect each FakeAnthropic request | The marker never appears in `system`; every occurrence in `messages` lies between `<posting>` and `</posting>` | integration | pass |
| TC-004 | PD-2.2 | The model reads at most POSTING_TEXT_LIMIT characters | same file "EV:74 …" | Paste a 30,000-character description | Each request's `<posting>` body is ≤ 30,000 characters | integration | pass |
| TC-005 | PD-2.2 | An evaluation that fails leaves the posting evaluation_failed | same file "EV:89 …" | The model returns 500 on every call; paste DESC-PAYSTACK | Hold status `evaluation_failed`, origin `pasted_description`, text kept | integration | pass |
| TC-006 | PD-6.2 | Evaluation … recorded in the existing spend ledger | same file "SAFE:111 …" | Paste; evaluation completes | `ai_call` rows for the posting have purpose `job_posting_evaluation`; new `spend_entry` rows exist, each in an existing category | integration | pass |
| TC-007 | PD-6.3 | During the global pause a pasted description is evaluated as a pasted link is | same file "SAFE:181 …" | `control_state.global_paused = true`; paste a description, then a Greenhouse link | Both reach a finished decision; `waitingReason` null | integration | pass |
| TC-008 | PD-5.1 | An ATS link whose lookup fails falls back… (no job content) | `qa-epic-0010-paste-outcomes.int-spec.ts` "RP:96 Greenhouse no job content…" | The Greenhouse stub returns the job with `content: ""`; paste link + DESC-PAYSTACK + names | 201 `stored_lookup_failed`, `pasted_description`, manual | integration | **FAIL** (product, F1) |
| TC-009 | PD-1.2 | The existing paste test suites pass unchanged | `apps/e2e/tests/check-this-job.phase2.spec.ts` CTJ-01 ×2 | Full e2e run | Existing CTJ tests pass unedited | e2e | **FAIL** (F9–F10, requirement conflict) |
| TC-010 | PD-5.1/5.2/5.5 | RP:46, RP:172, RP:260 | `qa-epic-0010-paste-outcomes.int-spec.ts` lines 162, 348, 461 | as written | as written | integration | **FAIL** (test defects F2–F6; diagnostics show the Gherkin is met) |

## Edge cases and adversarial scenarios

- An ATS response with a title but an empty body, or a body that is only whitespace or HTML tags (`<p></p>`): F1 shows that the composed text hides an empty body. The same check is needed for Lever `descriptionPlain: ""` with lists only, and for Ashby `descriptionPlain: null`.
- A race between a link-only paste and a link-plus-description paste of the same new non-ATS link. The contract accepts a shared and a private row here; the later `attached` resolves it. Untested at integration.
- A re-paste while the first evaluation is `checking` returns 409 `posting_still_checking`. The double-click flow from two tabs with link plus description (RP:260) produces that 409 in practice, so the UI must show C-PD-28 without an error toast. That is untested at e2e.
- A description of exactly 30,000 characters that contains `<`/`>`: the evaluator rewrites them to `‹›`. Lengths stay the same, but any later byte-length check would differ.
- U+0000 and bidi controls in names (C-29) are covered. Emoji and combining marks near the 200-character name boundary (UTF-16 length vs code points) are not.
- Normalised-URL identity: `www.` is dropped (F5). A Candidate who pastes `linkedin.com/...` and `www.linkedin.com/...` with different descriptions gets a replace, not a second posting. That matches the intent, but the UI never says so.

## Risk areas

- **ATS lookup success test** (`discovery-pipeline.ts:161`): it already misclassifies the "no job content" case, and any change to the reader's text composition shifts the OQ-3 outcome without notice.
- **Forced RLS on the shared `job_posting` table** (0031): every un-joined read now depends on the Candidate binding. Worker, retention and shared discovery paths that run unscoped must still see shared rows. The catalog test that should guard this is currently red (F8).
- **Document generation on pasted text** (DOC-*): reuse is the design, but no integration test runs generation or truthfulness on a pasted posting. A 30,000-character pasted text versus the generator's own 12,000-character `POSTING_TEXT_LIMIT` is not exercised.
- **Manual-only enforcement at the submission checks** (MO:60) is covered, but MO:83 (model output tries to submit) and the daily cap and Activation Gate count paths (MO:103/MO:111) are not.
- **Re-paste state machine** (attach, replace, already_pasted, unchanged_has_application, still_checking): seven outcomes keyed on link normalisation, hold state and Application existence. Concurrency answers differ by timing (F6).
- **Spend ceiling before generation** for pasted postings (SAFE:131/142): untested.
- **Retention**: clearing the minimal record must remove a private row that no one else can see (SAFE:244). Untested.

## Coverage gaps

The 29 "Not run" scenarios above, the 4 component-only ones, the RP:274 `@manual` two-tab browser check, and the C-PD-26 network-error toast on a real stack (component-level only; a real-stack fault would need first-party interception, which tier 3 forbids). Live Greenhouse, Lever and Ashby behaviour (only msw and outbound-stub doubles) and Google OAuth (synthetic session) cannot be proven here.

## Regression safety net

- `pnpm --filter @eve/api test:int`, with `database.int-spec.ts` and `row-level-security.int-spec.ts` green after F7/F8.
- `apps/e2e` `check-this-job.phase2.spec.ts`, `existing-applications.epic1.spec.ts`, `apply-anyway.spec.ts` and `pasted-description.epic10.spec.ts`.
- Link-only paste byte-for-byte (`qa-epic-0010-paste-validation` "PD-1.2" block, CTJ-02/CTJ-03).
- Cross-Candidate isolation (`qa-epic-0010-isolation.int-spec.ts`, 11 tests).
- Manual-only refusals for queue, sample and sample approval (`qa-epic-0010-manual-only.int-spec.ts`).

## Definition of done

Not met. Required failures remain: F1 (product), F7 and F8 (regression), F9–F10 (requirement conflict). There are 6 test-defect groups (5 integration cases and the e2e `openPanel` helper) and 29 scenarios without evidence. After repair, the changed candidate needs a full integration run (migration, shared code) plus the e2e paste and Check this job specs, then fresh Security and independent code review. QA verification is not merge or deployment authorization.

## Teardown

E2E global teardown removed its Postgres container (`docker rm -f -v`) and stopped the api, feed stand-in and Vite processes. Testcontainers stopped the integration cluster. After the run: no non-`eve-*` containers and nothing listening on 5199 (checked with `docker ps` and `lsof`). The `eve-*` stack was never touched.

## TL;DR for downstream agents

Candidate `1da2c24d` **FAILS** the QA gate. Static checks pass everywhere. Unit tests pass: api 5765, web 3117, contracts 982, e2e support 18. The full api integration project has 8 failures out of 4572: 1 product defect (an ATS "no job content" response is treated as readable, RP:96), 2 existing regression tests not updated for migration 0031 and forced RLS on `job_posting`, and 6 QA-authored test defects (RP:46 ×3, RP:172, RP:260; the behaviour was confirmed correct by diagnostics). E2E: 493 of 506 pass. All 6 EPIC-0010 journeys fail on one QA helper defect (`openPanel` expects a toggle that the design removes on open). A diagnostic rerun with the helper fixed passes all 6, including the ATS card on a pasted Application. Existing CTJ-01 fails because the new description toggle conflicts with PD:124's "existing suites unedited". That needs a Gherkin/PM decision. 29 scenarios (document generation, injection, ceiling, pause on generation, cap, Activation Gate counts, retention, email) still have no executable test. The gate added 7 passing integration tests (logs, framing, text limit, evaluation failure, spend ledger, global pause). Next controller route: backend-engineer (F1, F7, F8), the gherkin owner and PM (PD:124), and the QA authoring owner (test defects and coverage), then a new candidate, a full QA rerun, Security, and fresh independent code review.
