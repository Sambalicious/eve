# EPIC-0010 QA gate report r1 (step 6a): test plan and execution evidence

Run `epic-0010-c`, task `qa`, checks `affected-scenarios`, `regression`, `e2e`. Independent gate session: it did not write the product code, the step-5e tests or the QA author r1 tests. Candidate `083748bdb61e8f9d11c1c1d93c4228928ac1522f` (`feat/epic-0010-pasted-description` merge of `epic-0010/be-r1` and `epic-0010/qa-tests-r1`), verified in worktree `epic-0010-qag2` on branch `epic-0010/qa-gate-r1`. Date 2026-11-07. Previous gate: `test-plan.md` (FAIL on `1da2c24d`).

## Verdict

**PASS** on all three checks. RP:274 is `@manual` and still pending a named human (as on the previous gate). No blockers.

| Check | Verdict | Why |
|---|---|---|
| affected-scenarios | **PASS** | Every automatable scenario in the 6 feature files now has executable evidence through the real routes and Postgres. The 29 scenarios that had none and the 4 that had only mocked evidence are covered by the QA author r1 files. RP:96 is fixed. The gate added 3 tests where author tests stopped short (SAFE:166 release query, SAFE:268 per email type). |
| regression | **PASS** | Full api integration project 159 files / 4622 passed, 0 failed (before the gate file), with `database.int-spec.ts` and `row-level-security.int-spec.ts` green. Unit, contracts, web all pass. The only edits to existing tests are the approved ones; none weakens an assertion (see "Changed tests"). |
| e2e | **PASS** | Full Playwright suite: 506 tests, **501 passed, 0 failed, 5 skipped** (wizard-step3 Slice C, skipped by design unless `E2E_SLICE_C=1`), 9.3 min. All 6 EPIC-0010 journeys and both CTJ-01 outlines pass. |

## Test strategy

Tiers: static (tsc, eslint) for api, web and e2e. Unit and component tests with Vitest; the web suite uses contract-derived MSW handlers and counts as mocked component evidence only. Integration: the full `apps/api` Vitest `integration` project, which runs the real Nest/Fastify app, Postgres 17 via Testcontainers (random host port), real migrations including 0031, RLS roles and in-process evaluation. Declared doubles: FakeAnthropic for model calls, msw for the Greenhouse, Lever and Ashby public APIs, FakeGoogle for OAuth, and an in-process SMTP server (`FakeSmtp`) for the notification sender. E2E: the full Playwright suite with the Vite dev server on 5199, the built api on a free port, a throwaway `postgres:17-alpine` on a random loopback port, `support/outbound-stub.mjs` (ATS APIs; every other outbound call blocked) and a synthetic session (Google OAuth not exercised). No MSW or route interception for first-party calls in e2e. A full run was required: shared discovery code (`ats-lookup.ts`, `discovery-pipeline.ts`) changed. Isolation: the live `eve-*` containers (ports 3000/5432) were never touched or targeted.

## Execution evidence

Environment: macOS (darwin 24.6), Node v24, pnpm 10.14, Docker, Playwright 1.64.1, Vitest 5.0.5. Working directory `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0010-qag2`, HEAD `083748bd`, clean tree except the gate test file below. Logs are in the gate session scratchpad `qa/` folder.

| # | Command (cwd) | Exit | Result |
|---|---|---|---|
| 1 | `pnpm exec vitest run --project integration` (apps/api, FULL project, 17:10:50Z to 17:13:02Z) | 0 | **159 files, 4622 passed, 0 failed, 0 skipped** (130 s) |
| 2 | `E2E_WEB_PORT=5199 pnpm exec playwright test` (apps/e2e, FULL suite) | 0 | **506 tests: 501 passed, 0 failed, 5 skipped** (9.3 min; log `qa/e2e-full.log`; HTML report `apps/e2e/playwright-report/`) |
| 3 | `pnpm --filter @eve/api typecheck` / `lint` | 0 / 0 | pass / pass |
| 4 | `pnpm --filter @eve/web typecheck` / `lint` | 0 / 0 | pass / pass |
| 5 | `pnpm --filter @eve/e2e typecheck` / `lint` | 0 / 0 | pass / pass |
| 6 | `pnpm --filter @eve/e2e test` (support tests) | 0 | **18 passed** |
| 7 | `pnpm --filter @eve/contracts test` | 0 | 20 files, **982 passed** |
| 8 | `pnpm --filter @eve/api test:unit` (run alone, after e2e) | 0 | 133 files, **5767 passed** (+2: `hasJobBody` unit tests) |
| 9 | `pnpm --filter @eve/web test` | 0 | 157 files, **3117 passed** |
| 10 | EPIC-0010 integration files + the two regression files, JSON reporter (apps/api) | 0 | **285 passed, 0 failed** (per file below) |
| 11 | Gate tests `test/qa-epic-0010-gate-r1.int-spec.ts`, plus `tsc --noEmit` and `eslint` on it | 0 | **3 passed**; typecheck and lint clean |

Run 10 per file:

| File | Author | Passed | Failed |
|---|---|---|---|
| `pasted-description.int-spec.ts` | backend | 34 | 0 |
| `pasted-description-migration.int-spec.ts` | backend | 3 | 0 |
| `database.int-spec.ts` | existing (0031 added) | 8 | 0 |
| `row-level-security.int-spec.ts` | existing (job_posting classified) | 49 | 0 |
| `qa-epic-0010-isolation.int-spec.ts` | QA 5e | 11 | 0 |
| `qa-epic-0010-manual-only.int-spec.ts` | QA 5e | 25 | 0 |
| `qa-epic-0010-paste-validation.int-spec.ts` | QA 5e | 58 | 0 |
| `qa-epic-0010-paste-outcomes.int-spec.ts` | QA 5e + author r1 fixes | 45 | 0 |
| `qa-epic-0010-documents.int-spec.ts` | QA author r1 | 13 | 0 |
| `qa-epic-0010-safety.int-spec.ts` | QA author r1 | 18 | 0 |
| `qa-epic-0010-lifecycle.int-spec.ts` | QA author r1 | 10 | 0 |
| `qa-epic-0010-email.int-spec.ts` | QA author r1 | 1 | 0 |
| `qa-epic-0010-gate-gaps.int-spec.ts` | QA gate (previous) | 7 | 0 |
| `qa-epic-0010-gate-r1.int-spec.ts` | QA gate r1 (new) | 3 | 0 |

E2E journeys exercised (all pass): PD:44 panel on Home, Job Postings and the Hiring view; PD:167 30,001-character block; PD:58/EV:182/DOC:25/MO:75/DOC:146 description-only from Home through evaluation, Prepare documents and the ATS card, with no queue or sample action; RP:46/RP:88 Greenhouse link plus description (C-PD-31, description stored nowhere); CTJ-01 ×2 with the approved control count.

Candidate change made by this gate: one new test file, `apps/api/test/qa-epic-0010-gate-r1.int-spec.ts` (sha256 prefix `887fa809f007ad64`). No product code and no existing test was edited. All other results are for unmodified HEAD `083748bd`; run 1 predates the gate file, which runs 10 and 11 cover.

Input hashes (sha256, first 16 hex): manual-only.feature `83402fe96005a673`, paste-description.feature `78349131d3e4709d` (r2, PD:124), pasted-description-documents.feature `d8370b512bafc815`, pasted-description-evaluation.feature `795055536abe4920`, pasted-description-safety.feature `090bfd39f6ceef71`, re-paste-and-duplicates.feature `135b18d445d6fa55`, api-contract.r1.md `0d4ca6c695850dd4`. Only paste-description.feature changed since the previous gate. Candidate SHA rechecked before this report: unchanged.

## Previous blockers: resolution

| Previous blocker | Resolution | Evidence |
|---|---|---|
| BLOCKER[backend-engineer] RP:96 "no job content" judged on composed text | **Resolved.** `hasJobBody` (`ats-lookup.ts`) drops the title line and an optional `Location:` line and judges the rest; `discovery-pipeline.ts:161` uses it. | `qa-epic-0010-paste-outcomes.int-spec.ts` "RP:96 Greenhouse no job content…" passes (run 10); unit tests in `board-readers.spec.ts` pass (run 8). |
| BLOCKER[backend-engineer] `database.int-spec.ts:111` migration inventory | **Resolved.** `0031-pasted-description` appended; nothing else changed. | `database.int-spec.ts` 8/8 (run 10). |
| BLOCKER[backend-engineer] `row-level-security.int-spec.ts:219` catalog | **Resolved, not weakened.** `job_posting` moved from `SHARED_TABLES` to a new `OWNER_SCOPED_TABLES`; it stays in the "every table is classified" check, and a new test asserts `relrowsecurity`, `relforcerowsecurity` and exactly the policy `job_posting_owner`. The other tables' no-RLS check is unchanged. | 49/49 (run 10). |
| BLOCKER[gherkin] PD:124 vs PD:44 | **Resolved by Gherkin r2** (`cfa3f68c`): PD:124 now allows the CTJ-01 control-count update only. | See "Changed tests". CTJ-01 ×2 pass (run 2). |
| BLOCKER[qa] e2e `openPanel` helper | **Resolved.** After the click it asserts the description textbox is visible, which is the opened panel (design-spec r2 Disclosure). | 6/6 EPIC-0010 journeys pass (run 2). |
| BLOCKER[qa] RP:46/PD:284 ×3, RP:172, RP:260 oracles | **Resolved** as the previous gate required: RP:46 compares against what a link-only paste of the same link stores and checks it contains the employer body; RP:172 filters on the normalised link and scopes to Ada's holds; RP:260 accepts `[200, 201]` or `[201, 409]` and checks the 409 code is `posting_still_checking`, keeping the one-hold and one-evaluation assertions. | 45/45 in paste-outcomes (run 10). |
| BLOCKER[qa] 29 scenarios without tests; EV:125, EV:139, DOC:155, DOC:175 mocked only | **Resolved.** DOC:76–193 in `qa-epic-0010-documents`; SAFE:29–218 in `qa-epic-0010-safety`; MO:83/103/111, SAFE:244/254, EV:125/139 in `qa-epic-0010-lifecycle`; SAFE:268 in `qa-epic-0010-email`. All through the real routes and Postgres. | Runs 10 and 11. |

## Changed tests (weakening check)

`git diff 08ee3a13..HEAD` over `apps/*/test`, `apps/e2e/tests`, `apps/web/src` and every `*.test.*` / `*.spec.*`: 11 files. Modified existing files and their assertions:

- `apps/e2e/tests/check-this-job.phase2.spec.ts` (CTJ-01): `getByRole("button")` count 1 → 2, plus a new assertion that the "Add the job description" toggle is visible in the region. That is exactly the PD:124 r2 change; the added assertion makes it stricter. No other line changed.
- `apps/e2e/tests/pasted-description.epic10.spec.ts`: only the `openPanel` post-click assertion (approved test-defect fix).
- `apps/api/test/database.int-spec.ts`: inventory gains `0031-pasted-description`.
- `apps/api/test/row-level-security.int-spec.ts`: as above; stricter for `job_posting`, unchanged for the rest.
- `apps/api/test/qa-epic-0010-paste-outcomes.int-spec.ts`: the three oracle fixes above; each keeps or adds assertions.
- `apps/api/src/discovery/sources/board-readers.spec.ts`: additions only.

No test was deleted, skipped or loosened beyond the approved corrections.

## Review of the new QA author r1 tests

They use the real routes (`/v1/job-postings/links`, `/v1/applications`, `/documents/generate`, `/queue`, `/v1/samples/prepare`, delete-details, minimal-records), real Postgres and real document rendering (PDF and DOCX text are extracted and checked, not only the preview). FakeAnthropic is the only model double, as stated in each file header. The truthfulness and injection tests script the model to obey the injection and assert that the backend validation removes it, which makes them real oracles, not tautologies. Direct DB writes are used only to arrange state (decisions, documents-ready, spend room, pause flags, activation), not to produce the asserted outcome. Weaker spots, none blocking:

- SAFE:268 asserted only "at least one email". Gate test r1 adds the per-type check (below).
- SAFE:166 found waiting rows with raw SQL rather than the worker's release query. Gate test r1 adds that check (below).
- SAFE:92 (2): the scripted "queue this application" model reply is never read by the queue route. The enforced outcome (409 `manual_application_only`, not queued) still holds, because a backend rule enforces it.
- SAFE:121 flow B uses the stub's employer body, not the same text or length as flow A. With FakeAnthropic the request count does not depend on length, so the comparison still holds.

## Rulings on the author's flagged ambiguities

- (a) DOC:122 "blocked by validation" versus the generator dropping the unsupported line. **Non-blocking note → Gherkin owner.** The established generator drops an unsourced resume line and keeps the rest (`documents.int-spec.ts:370`). PRD PD-3.3 requires truthfulness to be unchanged, so blocking only pasted postings would be a behaviour change the PRD does not ask for. The outcome that matters is asserted: no resume containing "Kubernetes" is stored, previewed or downloadable. Suggested wording for a later Gherkin revision: "the unsupported claim is removed or the resume is blocked, as for any Application".
- (b) SAFE:29/SAFE:92 "on-site role in Berlin" violates location only when the text restricts it ("Germany only"). **Non-blocking.** The location rule is the existing rule, applied unchanged. The fixture states the restriction the scenario implies. The Gherkin could name it explicitly.
- (c) SAFE:131/SAFE:92 dollar figures replaced by "room smaller than any estimate". **Non-blocking.** The ceiling check compares spent plus estimate against the ceiling. Leaving USD 0.001 of room exercises the same refusal branch as USD 4.95 + 0.08 > 5.00, and the assertions (no request, posting waiting, spend unchanged) are the scenario's.
- (d) Contract r1 "Idempotency" lists `posting_still_checking` among "the `200` outcome". **Non-blocking doc note → backend-engineer (contract owner)** for the next contract revision: the answer is a 409 and should be listed separately. RP:260 only requires one posting, one evaluation and no 5xx, and all three hold.
- SAFE:166 partial coverage. **Closed by gate test r1** for the release query. Queue dispatch from the spend tick is existing code covered by `discovery-worker.int-spec.ts`.
- SAFE:244 backup role. **Non-blocking.** The test reads every text column as the bootstrap superuser, which sees at least what the read-only BYPASSRLS backup role sees. Finding no marker there is the stronger check.
- SAFE:268 cost_pause. **Closed by gate test r1.** The cost-pause payload is numbers plus a `CostAction` enum (`spend-ledger.ts:startCostPause`), so it cannot carry posting text. The test also sends it and checks it.
- MO:83/SAFE:74 worker job. **Non-blocking.** The tests call `SubmissionRepository.claim(…, "automatic", …)`, the claim the submission worker job makes, and get `not_claimable`. Without a successful claim the worker cannot start a submission.

## Gate gap tests added

`apps/api/test/qa-epic-0010-gate-r1.int-spec.ts` (3 tests, all pass):

1. SAFE:166 ×2: during a cost pause a pasted description is saved `waiting_to_be_checked` with no AI request. Once the pause ends, `DiscoveryRepository.waitingIds` (the query the worker's spend tick uses, including the EPIC-0006 visibility filter) returns it, both for an on-target title and for an off-target title ("Head Chef", OQ-5 exemption).
2. SAFE:268: for a pasted Application with the marker in its stored text, the daily-summary, blocked and cost-pause outbox rows produce exactly 3 sent emails (`sendDue` → sent 3, retrying 0, failed 0). The blocked email names the pasted Application's company, and no email contains the marker or the description's body text.

## Gherkin coverage check

All 6 feature files (141 scenarios, including outline rows counted as one scenario). Status on `083748bd`:

- Verified pass: every scenario except RP:274, with integration and/or e2e evidence (files above). Scenario-to-test mapping is the `gherkin-responsibility.md` test column (author r1) and the file headers' "Covers" lists. The gate checked each previously uncovered ID against a passing test case.
- Pending manual: RP:274 `@manual` (two browser tabs pasting the same description show one posting). It needs a named human executor on this candidate. The API side (RP:252/RP:260) passes.
- Failed / Blocked / Stale: none.
- PRD gaps: none found.

## Test cases

Rows for the scenarios this round changed. Earlier rows are unchanged from `test-plan.md`.

| ID | Acceptance ID | Scenario | Test path and case | Type | Observed |
|---|---|---|---|---|---|
| TC-201 | PD-1.4 / OQ-3 | RP:96 row 4 "no job content" | `qa-epic-0010-paste-outcomes.int-spec.ts` "RP:96 Greenhouse no job content…" | integration | pass |
| TC-202 | PD-1.2 | PD:124 r2 existing suites pass, only CTJ-01 edited | `check-this-job.phase2.spec.ts:48` ×2 + full e2e | e2e | pass |
| TC-203 | PD-3.2 | DOC:76, DOC:98, DOC:105 | `qa-epic-0010-documents.int-spec.ts` PD-3.2 block | integration | pass |
| TC-204 | PD-3.3 | DOC:116, DOC:122, DOC:130, DOC:136 | same file, PD-3.3 block | integration | pass |
| TC-205 | PD-3.4/3.5 | DOC:155, DOC:163 ×2, DOC:175, DOC:186, DOC:193 | same file, ATS block | integration | pass |
| TC-206 | PD-6.1 | SAFE:29 ×4, SAFE:46, SAFE:55, SAFE:65, SAFE:74, SAFE:84, SAFE:92 ×3 | `qa-epic-0010-safety.int-spec.ts` | integration | pass |
| TC-207 | PD-6.2 | SAFE:121, SAFE:131, SAFE:142 | same file | integration | pass |
| TC-208 | PD-6.3/6.4 | SAFE:166, SAFE:188, SAFE:218 | same file + `qa-epic-0010-gate-r1` SAFE:166 ×2 | integration | pass |
| TC-209 | PD-4.1/4.2 | MO:83, MO:103, MO:111 | `qa-epic-0010-lifecycle.int-spec.ts` | integration | pass |
| TC-210 | PD-2.4 | EV:125 ×2, EV:139 | same file | integration | pass |
| TC-211 | PD-6.5 | SAFE:244, SAFE:254 ×3 | same file | integration | pass |
| TC-212 | PD-6.5 | SAFE:268 | `qa-epic-0010-email.int-spec.ts` + `qa-epic-0010-gate-r1` SAFE:268 | integration | pass |
| TC-213 | PD-5.5 | RP:274 two tabs | manual | manual | pending (named human) |

## Blockers and repair handoff

None. Non-blocking notes for owners (no repair wave needed):

- Gherkin owner: DOC:122 wording ("blocked" → "removed or blocked, as for any Application"); SAFE:29/92 could name the location restriction.
- backend-engineer (contract owner): contract r1 Idempotency lists the 409 `posting_still_checking` among "the 200 outcome"; list it separately in the next revision.
- RP:274 `@manual`: a named human must run it on this candidate before release.

## Edge cases and adversarial scenarios

- `hasJobBody`: a title that contains a newline would leave its second line in place and count as a body, so an empty ATS description would be treated as readable. ATS titles are single-line in practice. Worth a look in code review.
- `hasJobBody`: an employer body that legitimately starts with "Location: " right after the title loses that line before judging. It is harmless, since the rest of the body still counts.
- Large pastes near 30,000 characters combined with injection text: the length bound and the framing are tested separately (PD:167, EV:66/EV:74), not together.
- Two tabs pasting at once in a real browser (RP:274) is manual only.

## Risk areas

- Shared discovery code (`ats-lookup.ts`, `discovery-pipeline.ts`): the RP:96 fix touches the pasted-link path only, through `lookupForPaste`. The full integration and e2e runs cover the board-reader paths.
- Forced RLS on `job_posting`: any query run outside a tenant scope now sees no private rows. The full integration run passes, but production jobs that run in the installation scope need care (Security review).
- Manual-only enforcement depends on `apply_mode` and the claim refusal. Any new submission path must check both.
- Document truthfulness relies on the existing validator. Pasted text is a new, larger untrusted input to it.
- Retention: pasted text goes only when the minimal record is cleared. A missed clear path would keep the text indefinitely.

## Coverage gaps

RP:274 (manual). Live Greenhouse, Lever and Ashby behaviour (only msw and outbound-stub doubles). Google OAuth (synthetic session). Real Anthropic behaviour under injection (FakeAnthropic scripts the worst case; the backend validators are what is tested). The C-PD-26 network-error toast on a real stack (component level only).

## Regression safety net

- `pnpm --filter @eve/api test:int` (full), including `database.int-spec.ts` and `row-level-security.int-spec.ts`.
- `apps/e2e`: `check-this-job.phase2.spec.ts`, `pasted-description.epic10.spec.ts`, `existing-applications.epic1.spec.ts`, `apply-anyway.spec.ts`.
- `qa-epic-0010-isolation` (cross-Candidate), `qa-epic-0010-manual-only` (queue, sample and approval refusals), `qa-epic-0010-documents` PD-3.3 block (truthfulness).

## Definition of done

Met for the automated checks: every required check passed on `083748bd` plus the gate test file, every automatable acceptance ID has evidence, and there are no failures, skips of required tests, stale results or open behaviour conflicts. RP:274 is pending manual sign-off by a named human. QA verification is not merge or deployment authorisation.

## Teardown

E2E global teardown removed its Postgres container and stopped the api, feed stand-in and Vite processes. Testcontainers stopped the integration clusters. After the runs, `docker ps` shows only `eve-worker-1`, `eve-api-1`, `eve-egress-1` and `eve-browser-1` (never touched), and nothing listens on 5199.

## TL;DR for downstream agents

Candidate `083748bd` **PASSES** the QA gate. The full api integration project passes (159 files, 4622 tests), as do api unit (5767), web (3117), contracts (982), e2e support (18) and all static checks. The full Playwright suite runs 506 tests: 501 passed, 0 failed, 5 skipped by design. Every previous blocker is resolved: RP:96 is fixed by `hasJobBody`, migration 0031 is in the inventory, `job_posting` is classified with forced RLS asserted, PD:124 r2 allows only the CTJ-01 count change, and the QA oracle fixes match the corrections the previous gate asked for. No existing test was weakened. The 29 uncovered scenarios and the 4 that were mock-only now have real-route integration tests. The gate added 3 tests: the SAFE:166 release query and SAFE:268 per email type. The flagged ambiguities are ruled non-blocking, with wording notes for the Gherkin owner (DOC:122) and the contract owner (409 in the Idempotency list). RP:274 stays `@manual` pending a named human. Next controller route: Security candidate review and a fresh independent code review on `083748bd` plus the gate test commit. Worth a look there: `hasJobBody` with multi-line titles, and forced RLS on `job_posting` for installation-scope jobs.
