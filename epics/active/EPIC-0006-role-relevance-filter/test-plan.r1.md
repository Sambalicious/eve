# EPIC-0006 QA gate report r1 (step [6a], after repair wave 1)

Verifier: a fresh QA gate session. I wrote no EPIC-0006 product code and none of the step [5e] tests. My only change is one test file (gap tests), committed separately as `test:`.
Candidate under test: branch `epic-0006/role-relevance` at `36d7c39` (tree `9c3f1ee`). It holds the integrated candidate plus repair wave 1: PRD r3 (P16, P17), Gherkin r5, the backend merge of `origin/main` `c01f56b`, the snapshot-only commit `152d023`, and the QA test fixes. The worktree was clean before every run.
Candidate after this gate: `d6b0c23` adds `apps/api/test/qa-gate-gaps.epic-0006.int-spec.ts` (sha256 `0972b4372be8103b`). The commit after it adds only this report. Product code is unchanged between `36d7c39` and this report's commit.
Input hashes (sha256 of the concatenated files, first 16 hex): `gherkin/` `89a36b4a78f9317d`, `prd.r3.md` `bb72ac7962967426`, `api-contract.r1.md` `1ac5770039dbf351`, `qa-tests.md` `99879c1e58d428d7`.
Environment: macOS, Node v26.6.0 on the host (v22 inside `eve-api:local`), Docker 29.9.2, Testcontainers `postgres:16-alpine`/`17-alpine`. Load averages were 12 to 13 from unrelated projects. Run window: 2026-10-24 15:15Z to 16:20Z. Progress log: `.runs/epic-0006/qa3/progress.md`. Raw logs: `.runs/epic-0006/qa3/logs/` (not committed).
Previous report `test-plan.md` (`@38d075a`) was used as context only. Every check below was re-run in this session.

## TL;DR

- **Verdict: PASS on every required automated check.** One open finding needs triage before `VERIFIED`: under AC-3.10, an Application failure on a hidden posting is still listed in the daily summary (Q3-2). Required manual signoffs remain open.
- **Checks:**
  - Typecheck and lint: pass.
  - Unit tests: api 3938/3938, web 2295/2295, contracts 730/730.
  - Integration: 86 files, 2307/2307. The 6 epic files account for 418 of them. Plus my gap file, 8/8.
  - Real-stack HTTP journey: 59/60 assertions. The single miss was my seed's fault, not the product's (see check 5).
  - Merge with `origin/main`: clean. `origin/main` `c01f56b` is already an ancestor of the candidate, and main's golden and snapshot-guard tests pass.
- **Every failure from the earlier gate is fixed:** the 83 integration failures, the 9 web failures, and the golden semantic conflict.
- **Earlier coverage gaps:** AC-7.6, AC-7.8, AC-3.9 (sample route and sample queue) and the AC-3.9 queued drop are now covered by passing tests. AC-3.10 is covered for the skipped list only (Q3-2).
- **Gherkin findings:**
  - `posted-date:522` orders the cost pause before the discovery run, which cannot happen (Q3-1).
  - `applications-and-links:207` and `evaluation-failure-lines:76` expect posting evaluation failures in the summary's failure list. The summary has never listed them (Q3-3).
- **Pending manual checks:** AC-8.6 (owner cutover), AC-9.1 VPS p95, and the other `@manual` scenarios.

## Results per check

| # | Check | Result | Counts |
|---|---|---|---|
| 1 | typecheck (`@eve/api`, `@eve/web`, `@eve/contracts`) | **PASS** | `turbo --force`, 7/7 tasks (with lint), exit 0 |
| 2 | lint (same three) | **PASS** | same run; no warnings or errors printed |
| 3a | api unit | **PASS** | 99/99 files, 3938/3938 |
| 3b | web vitest | **PASS** | 120/120 files, 2295/2295 (158 s) |
| 3c | contracts vitest | **PASS** | 13/13 files, 730/730 |
| 4 | api integration (all) | **PASS** | 6 epic files 418/418, then 80 non-epic files in four batches of 20: 337, 522, 504 and 526 tests. Total 86 files, 2307/2307, 0 skipped. Gap file 8/8 (three runs) |
| 5 | e2e over HTTP (real api and worker, throwaway Postgres, no key) | **PASS** | api phase 52/52; worker phase 4/5 then 7/7 (details below) |
| 6 | gherkin coverage vs prd.r3 AC-1.1 to AC-9.1 | **PASS with one partial AC** | 58 of 59 ACs have passing automated evidence or are `@manual` by design. AC-3.10 is partial (Q3-2) |
| 7 | merge with latest `origin/main` | **PASS** | `git fetch`: `origin/main` = `c01f56b`, already an ancestor. Merge says "Already up to date"; the tree is unchanged. Migrations 0001-0020 are each registered once in `index.ts`. Golden and guard unit tests: 7 files, 73/73. Golden int: 2 files, 4/4 |

No batch came close to 20 minutes; the longest took 125 s. No test needed an isolated rerun, because nothing failed except the probe described below.

## Test strategy

- **Unit and component tier:** api `--project unit`, web vitest (React Testing Library with mocked network), contracts vitest. I record these as mocked checks.
- **Integration tier:** the real Nest api on Fastify, real Postgres (Testcontainers, one database per file), migrations, RLS roles, the pg-boss schema, and real transactions.
  - Declared doubles: the model gateway fake (`FakeAnthropic`, msw), the fake Google OAuth, and the fake ATS form.
  - The fake Google server fails every other HTTPS request and records it, so nothing reaches a third party (AC-7.8).
- **E2E tier:** there is no Playwright runner in the repository. I ran an HTTP journey against the built candidate api and the real worker process, with first-party boundaries unmocked:
  - Session: one `dashboard_session` row, seeded with the integration-fixture scheme (sha256 of a random cookie token). This replaces only the Google OAuth hop.
  - Browser UI evidence comes from `design-review.md`, cited and not repeated (details in check 5).
- **Isolation:** containers `qa3-e2e-pg` (`127.0.0.1:55881`) and `qa3-e2e-worker`, and the api on `127.0.0.1:55882`. The `eve-*` containers, the live database and ports 3000/5432 were not touched. Everything I started was stopped and removed: both containers, the api process, the temporary dist and data, and the `qa3/base` and `qa3/merge` worktrees.
- **Hang avoidance:** every command ran under a perl process-group timeout wrapper (`qa3/to.sh`), at or below 1150 s, with `--maxWorkers=4`.
- **Base worktree:** I created `qa3/base` at `origin/main` for pre-existing comparisons and then removed it. No check failed, so it was not needed.

## Execution evidence

The working directory is the candidate worktree unless noted. The candidate is `36d7c39` unless noted.

| Check | Command | Exit | Result |
|---|---|---|---|
| 1+2 | `to.sh 1100 pnpm exec turbo run typecheck lint --force --filter=@eve/api --filter=@eve/web --filter=@eve/contracts --concurrency=3` | 0 | 7/7 tasks, 17 s |
| 3c | `packages/contracts: vitest run --maxWorkers=4` | 0 | 730/730 |
| 3a | `apps/api: vitest run --project unit --maxWorkers=4` | 0 | 3938/3938 |
| 3b | `apps/web: vitest run --maxWorkers=4` | 0 | 2295/2295 |
| 4 epic | `apps/api: vitest run --project integration --maxWorkers=4 test/*.epic-0006.int-spec.ts` | 0 | 6 files, 418/418 |
| 4 batches | the same command with the 80 non-epic files (`find src test -name '*.int-spec.ts' ! -name '*.epic-0006.*'`) split into four lists of 20. A guard aborted any list that was not exactly 20 files | 0 ×4 | 337 + 522 + 504 + 526 |
| 4 gaps | `vitest run --project integration test/qa-gate-gaps.epic-0006.int-spec.ts` (three runs), `eslint` on the file, `tsc --noEmit` (on `d6b0c23`) | 0 | 8/8 each run; lint 0; tsc 0 |
| 4 epic rerun | on `d6b0c23`: `vitest run --project integration --reporter=json test/*.epic-0006.int-spec.ts` | 0 | 7 files, 426/426: check-again 83, classifier 21, ingestion 128, visibility 157, performance 6, migration 23, gaps 8 |
| 7 | throwaway worktree `qa3/merge` at `36d7c39`; `git merge --no-commit --no-ff origin/main` | 0 | "Already up to date". The tree stays `9c3f1ee` |
| 7 | `vitest run --project unit` on the four `__golden__/*.spec.ts` files plus `test/__golden__/snapshot-guard.spec.ts`, `migrations/index.spec.ts` and `qa-migration-numbers.spec.ts` | 0 | 73/73. The guard ran "every commit on this branch that changed a snapshot keeps the rule": `152d023` and `cdd6102` are snapshot-only and give a reason |
| 7 | `vitest run --project integration` on `__golden__/*.int-spec.ts` | 0 | 4/4 |
| 5 | see check 5 | — | — |

## Check 5: e2e HTTP journey

**Setup:**
- API: `tsc -p tsconfig.build.json` built from `36d7c39`, after a contracts build. It ran as `node main.api.js` on `127.0.0.1:55882` with `env -u ANTHROPIC_API_KEY` and `NODE_ENV=production`.
- Database: `provision-roles.cli` and `migrate.cli` applied 0001-0020 on `qa3-e2e-pg`. The 0020 JSON log line was printed.
- Worker: `node dist/main.worker.js` inside a throwaway `eve-api:local` container, with the candidate `dist` and contracts mounted read-only and no `ANTHROPIC_API_KEY` (`printenv` exits 1). The worker cannot run on the host, because `WORKER_HEARTBEAT_DIR` is hardcoded to `/app/run`.
- Script: `.runs/epic-0006/qa3/e2e.mjs` and `e2e2.mjs`. Results: `e2e-state-*-results.json`.

**Seed for the Operator (dates relative to now):**

| Posting | Facts | State |
|---|---|---|
| Senior Frontend Engineer | 3 days old | failed `not_configured` |
| Senior Backend Engineer | 40 days old | failed `not_configured` |
| Staff Fullstack Engineer | 5 days old | `not_checked` |
| Senior React Engineer | manual | skipped `unsupported_application_system` |
| Senior Data Engineer | `data_ml` | failed |
| Solutions Architect | `solutions_customer` | failed |
| Junior Frontend Developer | entry level | failed |
| Senior Mobile Engineer | undated | — |
| Staff Frontend Engineer | 84 days old | ranked |
| Hotline Paralegal | `not_software_role` | — |

**Observed (api phase, 52/52):**

| Step | Observed |
|---|---|
| Visibility across tabs | `tab=all` lists exactly the 4 visible postings; `totalCount` is 4. `tab=ranked` has 0 rows (the 84-day ranked posting is absent). `tab=skipped` has only Senior React Engineer. Cursor paging with `limit=2` returns the same 4 over two pages. `families=data_ml` returns 200 with no postings |
| `hiddenCounts` | `{offTarget:3, belowSeniorityFloor:1, undated:1, olderThan60Days:1, total:6}`, identical on every tab and on page 2 |
| `ageDays` | 3, 40, 5 and 2 for the visible postings. Detail: 84 for the old one, null for the undated one |
| Detail of hidden postings | 200 for all of them, with `hiddenReason` `off_target` (data, paralegal), `below_seniority_floor`, `undated` and `older_than_60_days`. The visible posting has `hiddenReason: null`. `rank: null` |
| `409 posting_hidden` | `POST /v1/applications` for off-target, >60-day and undated postings returns 409 with the exact message. No Application row is written. A visible, unranked posting gets 409 `application_not_eligible` (check order is correct) |
| Check again: CSRF and auth | No CSRF header: 403 `csrf_invalid`. Wrong token: 403. No cookie: 401 `unauthenticated` |
| Check again: strict body | `{postingIds}`, `[]`, `null` and `{tab}` each return 400 `bad_request`. No job is queued |
| Criteria validation | `show_all` gives `invalid`; `[]` gives `too_few_entries`; `["nope"]` gives `unknown_entry` at position 1; a duplicate gives `duplicate_entry` at position 2. All 400 |
| A save changes visibility with no AI call | `PUT` +`data_ml`, `all_levels`: 200, version 2. Six postings are visible. `hiddenCounts` becomes `{2,0,1,1,total 4}`. Data and Junior keep `evaluation_failed`/`not_configured`. `ai_call` is unchanged at 0. Non-hosting spend is unchanged. No `candidate_posting` row changed. No job was queued. `recheckableCount` is 5. The `PUT` back to the defaults restores 4 visible and 6 hidden |
| Check again N→0 | `200 {"queued":3,"movedTo":"checking"}` with `Cache-Control: no-store`. 3 `evaluate.posting` jobs `{postingId, candidateId: Operator}`. The hidden failed rows stay `evaluation_failed`. A second press without a body returns `{"queued":0}`, and `recheckableCount` is 0 |
| A row hidden after the claim | A `PUT` without `backend` makes the claimed Senior Backend row off-target before the worker runs |

**Observed (worker phase):**

1. First drain (4/5): all 3 jobs completed. The backend row was skipped with the log line `posting.evaluation_skipped_hidden` reason `off_target` and kept `evaluation_failed`/`not_configured`. `ai_call` 0, non-hosting spend 0.
   - The two visible rows failed as `no_career_profile` instead of `not_configured`. My seed had no approved provider and no Career Profile. `PostingEvaluator` checks the Career Profile before the gateway checks the provider approval and the key (`posting-evaluator.ts:73-77`, `model-gateway.ts:78-80`). This is the precondition order and correct behaviour, so the miss is a seed error, not a product defect.
2. I approved the provider through `POST /v1/ai-provider/approval` and inserted an approved Career Profile. `recheckableCount` was then 2 (the backend row is still off-target), and Check again returned `{"queued":2}`.
3. Second drain (7/7): all 5 jobs completed. Both visible rows ended as `evaluation_failed`/`not_configured`. `ai_call` 0, non-hosting spend 0. This is the `not_configured` drain with no key.

**Browser UI:** cited from `design-review.md`, the Designer's real-stack pass at 375 px and 1280 px on candidate `04daa1b`. It covers:
- the age labels, the hidden-counts line, both all-hidden states, the Check again panel, dialog, toast and focus, "Not checked yet", and the failure lines;
- the four detail notices, the paste-hidden lines, Settings Role families and Seniority, and a save that changes the board.

Since `04daa1b`, the web side changed only in the two `*.epic-0006.test.tsx` test files. No `apps/web/src` product file changed, so the Designer's evidence still applies.

## Gap tests added (`d6b0c23`, `test/qa-gate-gaps.epic-0006.int-spec.ts`)

These run on the real api and Postgres with the existing fakes. Each test has a control step that proves visibility, or the missing precondition, is the cause.

| TC | AC / Gherkin | Test | Observed |
|---|---|---|---|
| TC-G1..3 | AC-7.6, check-again:546 (3 examples) | 3 failed postings per precondition (no key, provider not approved, no Career Profile). Check again returns `queued:3`; the worker evaluator drains them. Each re-fails with the same kind, with 0 model requests and 0 `ai` spend rows | pass |
| TC-G4 | AC-7.6, AC-7.7, check-again:562 | After a failed retry, the board row is `evaluation_failed`/`not_configured` and `recheckableCount` is 1 | pass |
| TC-G5 | AC-7.6, check-again:571 | A retry with a key and a provider error records the new kind `provider_error`. `timed_out` is replaced by a 500 because the gateway deadline is a fixed 60 s; the "new kind replaces the old" rule is the same | pass |
| TC-G6 | AC-3.9, applications-and-links:151 | `POST /v1/samples/prepare`: the first-ranked `data_ml` Application is not picked and the visible one is. Once `data_ml` is targeted, the same Application is picked | pass |
| TC-G7 | AC-3.9, applications-and-links:143 | A queued automatic Application at age 60 is kept. At 2026-10-25 00:01 WAT, `SubmissionService.submit` refuses it as `posting_closed`, opens no form, and logs `queued_posting_dropped` | pass |
| TC-G8 | AC-3.10, applications-and-links:207 (skipped list) | Of the four decided postings, `dailySummaryFacts.skipped` holds only Initech. Targeting `solutions_customer` brings Globex back, and the `not_software_role` row stays out | pass |

**Probe (not committed; saved as `qa3/probe-ac310-failures.int-spec.ts.txt`):**
- Setup: an Application in `documents_failed` on a `data_ml` posting, which is hidden for the Operator.
- Expected: `dailySummaryFacts("2026-10-20").failures` is `[]` (api-contract.r1 "Other": "the skipped and failure lists include only postings visible for the Operator").
- Actual: `["Umbrella"]`.
- Cause: `notification.repository.ts:284-294`, the failures query, has no `visibleSql` filter. Only the skipped query has one (`:297-305`). See Q3-2.

## Gherkin and AC coverage (check 6)

Evidence key: **U** = passing unit or component test (mocked); **I** = passing integration test; **E** = the check 5 journey; **D** = `design-review.md`; **G** = the gap file above. All the step [5e] epic files pass now (418/418).

| AC | Evidence | Status |
|---|---|---|
| 1.1-1.4 | U `role-family-catalog.spec`, `role-family.spec`, `0020-frozen.spec`; I `classifier-and-seniority.epic-0006` (r5 P17 fixtures); E (9 targets) | covered |
| 1.5, 1.6, 1.9, 2.1 | I `check-again-and-criteria.epic-0006`, `role-relevance-criteria`; U settings tests (2 of them now pass); E (four validation cases); D | covered |
| 1.7, 1.8 | U `visibility.spec`; I board and classifier files; E (paralegal off-target) | covered |
| 2.2-2.4 | U `seniority.spec`; I; E (junior hidden, then shown under `all_levels`) | covered |
| 3.1-3.4, 3.11 | U; I `job-postings-visibility.epic-0006` (157/157 now), `role-relevance-board`; E | covered |
| 3.5, 3.6 | U board tests; D | covered |
| 3.7 | I (cursor across a save, `families=other`); E (non-target family) | covered |
| 3.8 | I; U board notice tests (now pass); E (detail reasons); D | covered |
| 3.9 | I (409 on `/v1/applications` and `/v1/applications/{id}/sample`, the "sample route"); G6 (sample queue); G7 (queued drop); E (409) | covered (gap closed) |
| 3.10 | I `notifications.int-spec:459`; G8 (skipped list) | **partial**: the failure list is not filtered (Q3-2). The Gherkin failure-list steps do not match the product (Q3-3) |
| 4.1-4.4 | I; E (no AI, no spend, statuses unchanged, hidden again after the revert) | covered |
| 5.1-5.8 | U `posted-date.spec`, `board-readers.spec`; I `ingestion-and-evaluation.epic-0006` (128/128 now; P16 starting state) | covered; wording finding Q3-1 |
| 6.1-6.6 | U; I (WAT boundaries, now passing); E (`ageDays`); D | covered |
| 7.1, 7.10 | I (evaluator gate, in-flight verdict `evaluation-of-hidden:154`); E (claimed row hidden before the worker is skipped and logged) | covered |
| 7.2 | `docker-compose.yml:120-121` gives the worker `ANTHROPIC_API_KEY`/`ANTHROPIC_MODEL` with the api's defaults; U `env-isolation.spec` | covered (static) |
| 7.3, 7.5 | I (claim, dedupe, concurrent presses); E; D | covered |
| 7.4, 7.9 | I (cost pause and global pause cases) | covered |
| 7.6 | G1-G5; E (no-key drain to `not_configured`) | covered (gap closed). A real-key run is out of scope (D12) |
| 7.7 | U `reason-line.ts` tests; G4; D | covered |
| 7.8 | I `evaluation-of-hidden:172` (fake only, synthetic key); the fake Google server fails every unexpected HTTPS request; E (no key, 0 `ai_call`) | covered (gap closed) |
| 8.1-8.5 | I `role-relevance-migration.epic-0006` (23/23 now), `role-relevance-migration`; E (0020 applied, log printed) | covered |
| 8.6 | migration-and-performance:266, :275 `@manual` | **pending manual** (product owner) |
| 9.1 | I `performance.epic-0006` (6/6 now), `role-relevance-perf` (local proxy) | `@manual` VPS p95 **pending manual** |

**Other `@manual` scenarios:**
- `check-again:464` and `per-candidate:409` (concurrent presses) are automated by `check-again-and-criteria.epic-0006:207` and `role-relevance-board.int-spec:221`. Both pass.
- `hidden-postings-board:534` (a discovery run overlapping paging) remains manual; the cursor rule itself is automated.

## Findings

| ID | Category | Owner | Summary |
|---|---|---|---|
| Q3-1 | requirement wording (Gherkin) | gherkin | `posted-date:522` "A posting a backfill makes visible during the cost pause waits": its Given puts the cost pause in force before "a discovery run reads that source". A discovery run is a paid action and does not start during the cost pause (slice 7, SEC-306). The authored test (`ingestion-and-evaluation.epic-0006:640`) uses the reachable order instead: the run backfills and queues, then the cost pause starts, then evaluation meets it. Reword the Given and When to that order. No product change |
| Q3-2 | product defect or requirement ambiguity (triage) | backend-engineer via triage | AC-3.10 and api-contract.r1 "Other" say hidden postings are left out of the skipped **and failure** lists. `dailySummaryFacts` filters only the skipped list. The failure list (Applications in `documents_blocked`/`documents_failed`) still names an Application whose posting is hidden. Counter-reading: AC-3.9 keeps existing Applications and their links unchanged when a posting becomes hidden, so the PM may decide that Application failures stay listed. Low impact: no spend, no submission |
| Q3-3 | requirement conflict (Gherkin) | gherkin, PM | `applications-and-links:207` ("the failure list holds 'Senior Frontend Engineer at Hooli' only", from an `evaluation_failed` posting) and `evaluation-failure-lines:76` ("its failure entry for … timed_out") assume posting evaluation failures appear in the daily summary's failure list. The summary has never listed them: its failure list holds only Application document failures (`notification-sender.ts:36,151`). No test can satisfy these steps without new summary behaviour, which PRD AC-3.10 rules out ("The summary gains no new line") |

## Blockers and repair handoff

- **BLOCKER[backend-engineer] Q3-2** (route through triage first):
  - Expected: AC-3.10 and api-contract.r1. Actual: the failures query has no visibility filter (`notification.repository.ts:284-294`).
  - Repro: the probe file `qa3/probe-ac310-failures.int-spec.ts.txt`, copied to `apps/api/test/` and run with `vitest run --project integration <file>`. Exit 1: `expected ['Umbrella'] to deeply equal []`.
  - Decision: if the PM confirms that Application failures on hidden postings are left out, add `visibleSql` to the failures query and turn the probe into a test. Otherwise, reword AC-3.10 and the contract line.
- **BLOCKER[gherkin] Q3-1, Q3-3:** wording and requirement corrections. Q3-3 also needs the PM to say whether evaluation failures belong in the summary at all.
- **Pending manual:** AC-8.6 (owner cutover, `eve-postgres-1` untouched by this run) and AC-9.1 VPS p95, each with a named executor.

**Candidate change:** `d6b0c23` adds test code only. It needs fresh independent code review together with the product candidate. I re-ran the added file itself; it does not change any other result.

## Edge cases and adversarial scenarios

- A WAT-midnight crossing between a list request and its next cursor page. This is covered at the integration level only.
- A criteria save racing a Check again claim at the HTTP level. The claim takes `job_criteria FOR SHARE`; E covers the row hidden after the claim, but not a true race.
- A posting with several preconditions missing re-fails with the first one in evaluator order: `no_career_profile`, then `not_approved`, then `not_configured`. A Candidate who fixes the key but has no Career Profile will see the kind change. That is correct, but a support question is likely.
- A queued automatic Application is dropped at the next submit when its posting ages past 60 days (G7). A day that ends with a full queue loses those Applications silently, except for the summary's "posting closed" line.
- Remote-board undated manual postings stay `skipped` (P16). They never count toward Check again, even once dated.

## Risk areas

- **Daily summary visibility (Q3-2):** two lists use different filtering rules.
- **Main's golden snapshots pin classifier output:** every classifier change needs a snapshot-only commit. The guard enforces this.
- **Pre-filter and catalog drift (P17):** `data_ml` and `solutions_customer` targets see fewer postings than their labels suggest.
- **Precondition order:** the stored failure kind depends on which precondition is checked first. The UI lines name only that one.
- **Worker heartbeat path hardcoded to `/app/run`:** the worker cannot run outside the image. This affects tests only.

## Coverage gaps

- A real-key run: N metered calls, and the cost ceiling hit mid-queue (out of scope by D12).
- AC-8.6, the live-database cutover (owner, manual).
- AC-9.1 VPS p95 (`@manual`).
- `hidden-postings-board:534`, a discovery run overlapping paging (`@manual`).
- The 375 px layout and keyboard behaviour are covered only by `design-review.md`. DR-2 (focus after "Check link") is pre-existing.

## Regression safety net

- `GET /v1/job-postings?tab=all` returns only visible postings, and `hiddenCounts.total` equals the sum of the four reasons on every tab.
- A `PUT` of job criteria that changes families or the floor writes 0 `ai_call` rows, 0 spend and 0 status changes.
- `POST /v1/job-postings/check-again`: 403 without CSRF; 400 for any body key; a second press returns `queued: 0`.
- `POST /v1/applications` for a hidden posting returns 409 `posting_hidden`.
- The worker with no key drains claimed visible rows to `evaluation_failed`/`not_configured` and skips hidden rows with no AI call.
- Migration 0020 applies after 0019 on a fresh database, and main's golden and snapshot-guard specs pass.

## Definition of done

Not met yet:
- Q3-2 is unresolved (triage, then backend or PM).
- Q3-1 and Q3-3 are Gherkin corrections.
- AC-8.6 and AC-9.1 (VPS) need named manual signoffs.

Every required automated check passes on `36d7c39`, and the test-only change `d6b0c23` passes on its own. QA verification is not merge or deployment authorization.

## Cost

Mode: reporting only. Estimate: see the run's shared feature estimate. Actual cost unavailable: this session has no token or price telemetry.

## TL;DR for downstream agents

Candidate `36d7c39`, plus the test-only commit `d6b0c23`:

- **Passes:** static checks; unit tests (api 3938, web 2295, contracts 730); all 86 integration files (2307 tests) plus 8 gap tests; the real api and worker HTTP journey with no key; and a clean merge with `origin/main` `c01f56b`, whose golden and guard tests pass.
- **Every failure from the earlier gate is fixed.**
- **Open:**
  - Q3-2, the AC-3.10 failure list, goes to triage, then backend or PM.
  - Q3-1 and Q3-3 are Gherkin corrections.
  - Manual AC-8.6 and AC-9.1 are pending.
- **Next (controller-owned):** Security candidate review and fresh independent code review can proceed on `d6b0c23`, including the new test file. `VERIFIED` requires those verdicts, Q3-2 resolved, and the manual signoffs or an explicit controller decision on them.
