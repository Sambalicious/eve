# EPIC-0006 QA gate report r3 (step [6a], after repair wave 2)

Verifier: a fresh QA gate session. I wrote no EPIC-0006 product code or tests, and I ran no earlier gate or authoring session. This session added no test files. Its only commit is this report.

Candidate under test: branch `epic-0006/role-relevance` at `8e9c258` (tree `b8c8df9`). Compared with the r2 gate (`test-plan.r2.md` on `bb4d6f9`), it adds:
- `febb6eb` (backend, repair wave 2):
  - CR-1: `recordEvaluationOnce` now writes `reconcileRoleFamily(stored, evaluated)` under a `FOR UPDATE` read of `job_posting.role_family` (`discovery.repository.ts:508-516`).
  - SEC-601: `PostingEvaluator` runs at most `EVALUATION_SLOTS = 4` evaluations per process through a new `Semaphore` (`posting-evaluator.ts:26-33,60`). The api and worker pools also set `connectionTimeoutMillis` = `POOL_CONNECTION_TIMEOUT_MS` (10 s) (`create-database.ts:33-53`, `database.module.ts:95`).
  - New specs: `evaluation-role-family.int-spec.ts`, `evaluation-concurrency.int-spec.ts`, `shared/semaphore.spec.ts`.
- `2d9598c` (merge of the QA author branch: `4b2fc26`, `35c2097`, `17d2a27`, `6ba275e`):
  - CR-2: evaluator-level AC-1.8 tests in `ingestion-and-evaluation.epic-0006.int-spec.ts`.
  - SEC-603: tests for CHK-5 and CHK-7 (`check-again-and-criteria.epic-0006`), CHK-19 and CHK-21 (ingestion and check-again), and CHK-30 (`role-relevance-migration.epic-0006`).
  - `qa-tests.md` mapping.

Product files changed since `bb4d6f9`: `discovery.repository.ts`, `posting-evaluator.ts`, `create-database.ts`, `database.module.ts`, plus the new `shared/semaphore.ts`. Nothing under `apps/web/src` or `packages/contracts/src` changed. The Gherkin, `prd.r3.md` and `api-contract.r1.md` are unchanged.

The worktree was clean before the gate, after each temporary revert, and at the end (`git status --porcelain` empty, HEAD `8e9c258`).

**Content hashes** (sha256, first 16 hex):
- Product:
  - `discovery.repository.ts` `152c5fd88d86ce99`
  - `posting-evaluator.ts` `1b041e6fc5f96923`
  - `create-database.ts` `5f5adae57e99dc22`
  - `database.module.ts` `c6ab02c4cdb5413e`
  - `semaphore.ts` `7e5323eb63f56576`
  - `notification.repository.ts` `90774770b9488a07` (unchanged since r2)
- Tests:
  - `evaluation-role-family.int-spec.ts` `c923e934d19bbf1b`
  - `evaluation-concurrency.int-spec.ts` `be7fc2759c0872fa`
  - `ingestion-and-evaluation.epic-0006.int-spec.ts` `4a45ddc7c83ff230`
  - `check-again-and-criteria.epic-0006.int-spec.ts` `45f64dbbb5b5e560`
  - `role-relevance-migration.epic-0006.int-spec.ts` `0f1eaa809c76998b`
- Inputs:
  - `gherkin/` `36eec92aa97474b0`
  - `prd.r3.md` `bb72ac7962967426`
  - `api-contract.r1.md` `1ac5770039dbf351`
  - `qa-tests.md` `22cd0ee37a4a0c12`

**Environment:**
- Host: macOS, Node v26.6.0 (v22.23.3 inside `eve-api:local`), Docker 29.9.2.
- Test databases: Testcontainers `postgres:16-alpine`/`17-alpine`.
- Load averages were 8 to 20 from unrelated sessions, whose containers were left untouched.
- Run window: 2026-10-24 20:21Z to 21:00Z.
- Progress log: `.runs/epic-0006/qa5/progress.md`. Raw logs and scripts: `.runs/epic-0006/qa5/` (not committed).

## TL;DR

- **Verdict: every required automated check passes on `8e9c258`.**
- **Rechecks:**
  - CR-1, CR-2, SEC-603: **resolved**.
  - Q3-2 and Q3-1-3: **still resolved**.
  - CR-1 and SEC-601 were shown red→green by temporary reverts. SEC-603's controls were shown to be enforced by temporary mutants.
- **No new product finding.**
- **Still pending:** manual signoffs AC-8.6, AC-9.1 (VPS p95) and `hidden-postings-board:534`. These are pending, not failures.

| # | Check | Result | Counts |
|---|---|---|---|
| 1 | typecheck (`@eve/api`, `@eve/web`, `@eve/contracts`) | **PASS** | `turbo --force`, 7/7 tasks with lint, 0 cached, exit 0 |
| 2 | lint (same three packages) | **PASS** | same run; 0 warnings or errors |
| 3a | api unit | **PASS** | 100/100 files, 3941/3941 (+3 from `semaphore.spec`) |
| 3b | web vitest | **PASS** | 120/120 files, 2295/2295 (87 s) |
| 3c | contracts vitest | **PASS** | 13/13 files, 730/730 |
| 4 | api integration (all) | **PASS** | epic files: 8 files, 454/454. Non-epic: 82 files in four batches, 395 + 473 + 507 + 524. Total 90 files, 2353/2353, 0 skipped |
| 5 | e2e over HTTP (real api and worker, throwaway Postgres, no key) | **PASS** | api phase 52/52; prep 3/3; **12 parallel pastes 7/7, twice** (the second run with slowed evaluations); worker drain 5/5; daily summary through the real sender 13/13 |
| 6 | Gherkin coverage vs prd.r3 | **PASS** | 59/59 AC IDs tagged, 364 scenarios. AC-1.8 now has evaluator-level evidence |
| 7 | merge with the latest main | **PASS** | `origin/main` `c01f56b` and local `main` `b17e786` are both ancestors. `merge --no-ff` reports "Already up to date" (tree `b8c8df9`). 20 migrations, each registered once. Golden, guard and migration-index unit tests 73/73; golden integration 4/4 |

The longest batch took 197 s (batch03, under load). No file failed in a full run, so no isolated rerun was needed. Every red run below was an intentional revert or mutant. Check 5 had one environment failure, caused by my SMTP double; it is described in that section.

## Rechecks

### recheck:CR-1: evaluation changes a stored family only between technical_lead and people_management

**Verdict: resolved.**

- **Authority:**
  - prd.r3 AC-1.8: "Evaluation may change it only between `technical_lead` and `people_management` … No other evaluation output changes a family."
  - architecture.r1 "Reconciling at evaluation".
  - Gherkin `role-family-catalog.feature:337-362` and `:262` (untitled).
- **Fix (`febb6eb`):** `discovery.repository.ts:508-516`.
  - In the verdict transaction, it reads `job_posting.role_family FOR UPDATE`, maps the value through `roleFamilySchema` (anything outside the catalog becomes `null`), and writes `reconcileRoleFamily(stored, record.roleFamily)`.
  - `EvaluationRecord.roleFamily` is now typed `RoleFamilyValue`.
  - The row lock is taken at the point where the old `UPDATE` took it, so the lock order is unchanged.
- **Red:**
  - I replaced `discovery.repository.ts` with its `bb4d6f9` content and ran `vitest run --project integration --maxWorkers=4 test/evaluation-role-family.int-spec.ts test/ingestion-and-evaluation.epic-0006.int-spec.ts -t "AC-1.8"`.
  - Exit 1: **5 failed / 11 passed** (`qa5/logs/cr1-red.log`). Every failure received `"people_management"`:
    - `evaluation-role-family`: Senior Frontend Engineer (`senior_frontend`), Senior Backend Engineer (`backend`) and Senior Software Engineer (`software_engineering`), each with management-only duties.
    - `ingestion-and-evaluation`: `role-family-catalog:351` Senior Frontend Engineer and Senior Backend Engineer, each with "Hiring, performance reviews and line management of 6 engineers".
  - The lead↔management and untitled cases passed both before and after the fix, as expected: the old code also allowed those changes.
- **Restore:** `git checkout -- apps/api/src/discovery/discovery.repository.ts`. The blob is `87c5727f…`, matching HEAD, and `git status` is empty.
- **Green:** the same command exits 0, **16/16** (`cr1-green.log`). The cases also pass in the full check 4 run.
- **Required behaviours, each a passing test on the candidate:**
  - **Senior Frontend with management-only duties stays `senior_frontend`:** `evaluation-role-family` "Senior Frontend Engineer (senior_frontend) with management-only duties keeps its family", and `ingestion-and-evaluation` `role-family-catalog:351` Senior Frontend Engineer.
  - **Lead ↔ management still flips:**
    - `technical_lead` → `people_management`: `role-family-catalog:338`, and `evaluation-role-family` "Engineering Lead (technical_lead) … becomes people_management".
    - `people_management` → `technical_lead`: `evaluation-role-family` "Engineering Lead stored as people_management with hands-on duties becomes technical_lead".
    - Both directions on one posting: `role-family-catalog:338/:345` "a lead title moves to people_management … and back to technical_lead".
  - **Untitled takes the evaluated family:** `evaluation-role-family` "an untitled posting (stored null) takes the evaluated family" and `role-family-catalog:262` in `ingestion-and-evaluation`. Both store `people_management`.

### recheck:CR-2: evaluator-level AC-1.8 tests exist and assert the stored role_family

**Verdict: resolved.**

- The tests are in `ingestion-and-evaluation.epic-0006.int-spec.ts`, describe "AC-1.8 @AC-1.8 evaluation changes a stored family only between technical_lead and people_management (role-family-catalog:338-362, CR-2)".
- **How they run:** each test sets every target family and stores a posting with the given store-time family, held `checking` by Ada. The fake gateway returns the given core responsibility. The test runs `PostingEvaluator.evaluate` under `CandidateScope`, asserts `evaluated` and exactly 1 model request, then reads `job_posting.role_family` back from Postgres with `factsOf`.
- **`:338`:** Engineering Lead, `technical_lead`, management duties → `people_management`. Passed.
- **`:345`:** Head of Engineering, `people_management`, hands-on duties → `people_management`. The Gherkin's expected value is "the one the existing classifyRoleFamily rule gives for that title and those duties", and for that title it is management. Passed.
- **`:351`:** all four Gherkin example rows pass: Senior Software Engineer `software_engineering`, Senior Data Engineer `data_ml`, Solutions Architect `solutions_customer`, Senior Platform Engineer `platform_engineering`. Two CR-1 trigger rows (Senior Frontend, Senior Backend with management-only duties) also pass.
- **Untitled (`:262`):** passed.
- Backend's `evaluation-role-family.int-spec.ts` covers the same AC on a second fixture (a Career Profile, and three management duties).
- The tests have teeth: 5 of them fail on the pre-fix repository (CR-1 above).
- **Non-blocking test hygiene (routed to the test owner, no gate impact):**
  - Two test titles still say "(management-only rows expected red pending CR-1)" (`ingestion-and-evaluation…:933`), and one says "(expected red pending Q3-2)" (`daily-summary.epic-0006…:136`).
  - `qa-tests.md:238` still says the two tests "should pass once it merges".
  - These labels are stale now that the fixes have merged. The assertions are correct.

### recheck:SEC-603: committed tests for CHK-5, 7, 19, 21, 30

**Verdict: resolved.**

All 14 run and pass: `vitest run --project integration --reporter=verbose … -t "CHK-"` on the three files, exit 0, 14 passed (`qa5/logs/sec603.log`).

| CHK | Test (file) | Control asserted | Result |
|---|---|---|---|
| 5 | "a failure while inserting the jobs, after the claim UPDATE, rolls back…" (`check-again-and-criteria`) | `enqueue` is spied to throw inside the claim transaction, after checking that the 3 rows read as `checking` there and that the handle is a transaction. Then: 500 `internal_error`, all 3 rows back to `evaluation_failed`/`not_configured`, 0 jobs, `recheckableCount` 3 | pass |
| 5 | "a job-insert failure inside pg-boss (not a mocked enqueue) rolls back the claim too" | A trigger on `pgboss.job` makes the real insert fail. Then: 500, rows unchanged, 0 jobs; the same press then succeeds with `{queued:2}` | pass |
| 7 | "a 929-row claim with its 929 jobs completes inside the api statement timeout (5 s)" | `{queued:929}` in under `API_STATEMENT_TIMEOUT_MS`, and 929 jobs exist (observed 193 ms) | pass |
| 7 | "a claim blocked past the statement timeout returns 500 and rolls back fully" | Another session holds Ada's `job_criteria` row `FOR UPDATE`. The claim gets 500 `internal_error`, with nothing claimed and no job | pass |
| 19 | "one invalid date in a 100-posting source: 99 dated, 1 undated…" (`ingestion-and-evaluation`) | An object `first_published` plus `updated_at: 1.5e400` (Infinity) on posting 42. Then: `sourcesFailed` 0, 100 stored, 99 `published`, only `GH-8042` undated | pass |
| 21 | Greenhouse `__proto__`/`constructor`/`prototype` date keys; Remote OK `__proto__` date (`ingestion-and-evaluation`) | The posting is undated, the source does not fail, and `({}).date`, `first_published`, `epoch` and `Object.prototype.first_published` are undefined | pass (2) |
| 21 | Criteria PUT with `__proto__`, `constructor.prototype` or `prototype`; Check again `{"__proto__":{…}}` (`check-again-and-criteria`) | Strict 400 `bad_request`, criteria unchanged at version 1, nothing claimed, no pollution | pass (4) |
| 30 | zero, two and exactly one status checks (`role-relevance-migration.epic-0006`) | 0 → refuses "found 0", not recorded, no `posted_at` column. 2 → refuses "found 2", every check unchanged. 1 → only `candidate_posting_status_check` changes, and it allows `not_checked` | pass (3) |

**Mutation probe (temporary, to confirm the tests check the control rather than incidental behaviour):**
- I changed the 0020 lookup to `if (rows.length < 1) throw`, and made `checkAgain` swallow `enqueue` errors (`.catch(() => undefined)`).
- The CHK set then failed 3/11 (`sec603-mutant.log`): CHK-30 "two status checks", and both CHK-5 tests.
- Both files were restored with `git checkout` (blobs `87c5727…`, `011d29b…`), and the worktree was clean.
- CHK-7, 19 and 21 assert observable outcomes (timing, row counts, `Object.prototype`) and need no mutant.

### recheck:SEC-601 (extra, because the code changed)

Not one of the five assigned rechecks. Recorded because SEC-601 is the other half of `febb6eb`, and check 5 exercises it.

- **Red:** I removed the `slots.use(...)` wrapper in `posting-evaluator.ts`, keeping the 10 s pool wait, and ran `evaluation-concurrency.int-spec.ts`. Exit 1, **2 failed / 3**: "12 concurrent PostingEvaluator.evaluate calls…" and "12 parallel POST /v1/job-postings/links…". Requests were logged with `Error: timeout exceeded when trying to connect` (`sec601-red.log`). The new pool timeout turns the old permanent hang into errors after 10 s, but the semaphore is what keeps the pool usable.
- **Restore** with `git checkout`; clean. **Green:** 3/3 (`sec601-green.log`).
- CHK-11 (a second evaluation of the same posting returns `not_claimed` and reserves nothing) passes in the same file.

### recheck:Q3-2: daily summary failure list excludes Applications on hidden postings

**Verdict: still resolved on `8e9c258`.**

- `notification.repository.ts` is unchanged since `bb4d6f9` (`90774770…`).
- **Red:** with the file replaced by its `b6d57e9` content, `notifications.int-spec.ts` and `daily-summary.epic-0006.int-spec.ts` give 2 failed / 29 (`q32-red.log`): the AC-3.10 regression test and `applications-and-links:221`.
- **Restored:** clean, then 31/31 (`q32-green.log`).
- **Real stack (check 5):** the built worker delivered one email over TLS through the real `GmailSmtpMailer`. Its Failures section was exactly `["Senior Frontend Engineer at Hooli: document validation blocked"]`. "Globex" and "Solutions Architect" (a `documents_failed` Application on a hidden `solutions_customer` posting) appear nowhere in the email.

### recheck:Q3-1-3: Gherkin r6 order and P18 still match

**Verdict: still resolved.**

- **Q3-1:**
  - `posted-date.feature` is byte-identical to `bb4d6f9` (`8bb28a4b…`). Scenario `:524` keeps the r6 order: the run backfills and queues, then the cost pause starts, then evaluation runs.
  - The test `ingestion-and-evaluation.epic-0006:640` follows that order (`runDaily()` → `cost_paused` → evaluate) and asserts 0 requests, 0 spend and `waiting_to_be_checked`. It passed in check 4 (`int-epic.json`).
- **Q3-3 / P18:**
  - `hidden-postings-applications-and-links:207` still uses Application `documents_failed`/`documents_blocked` fixtures. `evaluation-failure-lines:79` is unchanged.
  - Tests passed in check 4: `daily-summary.epic-0006` `:220`, `:221`, `:224`, and "a visible timed_out posting failure is not in the failure list and the old retry phrase is absent".
  - Check 5's email had no evaluation-failure line for the three visible failed "QA5 Co" postings, and no "Paste the link again later".
- Scenario count is unchanged at 364.

## Test strategy

- **Unit and component tier:** api `--project unit`, web vitest (RTL with mocked network), and contracts vitest. I record these as mocked checks.
- **Integration tier:** the real Nest api on Fastify and real Postgres (Testcontainers, one database per file), covering migrations, RLS roles, the pg-boss schema and transactions.
  - Declared doubles: `FakeAnthropic`, fake Google OAuth, fake ATS responses (MSW at the third-party boundary), and a recording `Mailer` in `daily-summary.epic-0006`.
  - No first-party repository or service is mocked, except the deliberate `EvaluationQueue.enqueue` fault injection in one CHK-5 test, which a second, unmocked pg-boss trigger test backs up.
- **E2E tier:** there is no Playwright runner in the repository. I ran an HTTP journey against the api built from `8e9c258`, and against the real worker process on a throwaway Postgres.
  - Session: one `dashboard_session` row, seeded with the integration-fixture scheme. This replaces only the Google OAuth hop.
  - Third-party doubles, both declared:
    1. A recording TLS SMTP server for `smtp.gmail.com`.
    2. An in-process `fetch` override, loaded with `node --import` into the api process, that answers only `https://api.lever.co/v0/postings/...`. The real `BoardHttp` allowlist and the zod parse still run.
  - Neither double proves the live Gmail or Lever integration.
  - Browser UI evidence is cited from `design-review.md`. No `apps/web/src` file changed since that review's candidate, or since r2.
- **Independence:** I authored nothing in the candidate. I added no tests: every recheck target already had committed regression tests that fail on the pre-fix code (shown above).
- **Hang avoidance:** every suite ran under a process-group timeout wrapper (`qa5/to.sh`, at or below 1150 s) with `--maxWorkers=4`.

## Execution evidence

The working directory is the candidate worktree `job-assistant-worktrees/epic-0006` unless noted. Logs are in `.runs/epic-0006/qa5/logs/`.

| Check | Command | Exit | Result | Log |
|---|---|---|---|---|
| 1-2 | `npx turbo run typecheck lint --force --filter=@eve/api --filter=@eve/web --filter=@eve/contracts` | 0 | 7/7 tasks, 0 cached | `static.log` |
| 3c | `packages/contracts: vitest run --maxWorkers=4` | 0 | 730/730 | `contracts.log` |
| 3a | `apps/api: vitest run --project unit --maxWorkers=4` | 0 | 3941/3941 | `api-unit.log` |
| 3b | `apps/web: vitest run --maxWorkers=4` | 0 | 2295/2295 | `web.log` |
| 4 epic | `apps/api: vitest run --project integration --maxWorkers=4 test/*.epic-0006.int-spec.ts --reporter=json` | 0 | 8 files, 454/454, 0 pending | `int-epic.log`, `int-epic.json` |
| 4 batches | the same on `qa5/batch00..03`: 82 non-epic `*.int-spec.ts` from `test/` and `test/__golden__/` (21, 21, 21, 19) | 0 ×4 | 395 + 473 + 507 + 524 | `int-b00..03.log` |
| CR-1 red / green | `discovery.repository.ts` at `bb4d6f9`, then restored; `vitest run --project integration test/evaluation-role-family.int-spec.ts test/ingestion-and-evaluation.epic-0006.int-spec.ts -t "AC-1.8"` | 1 / 0 | 5 failed of 16 / 16 passed | `cr1-red.log`, `cr1-green.log` |
| SEC-603 | `vitest run --project integration --reporter=verbose test/check-again-and-criteria.epic-0006.int-spec.ts test/ingestion-and-evaluation.epic-0006.int-spec.ts test/role-relevance-migration.epic-0006.int-spec.ts -t "CHK-"` | 0 | 14/14 | `sec603.log` |
| SEC-603 mutants | the same (two files), with the CHK-30 and CHK-5 mutants | 1 | 3 failed / 11 | `sec603-mutant.log` |
| SEC-601 red / green | semaphore wrapper removed, then restored; `vitest run --project integration test/evaluation-concurrency.int-spec.ts` | 1 / 0 | 2 failed of 3 / 3 passed | `sec601-red.log`, `sec601-green.log` |
| Q3-2 red / green | `notification.repository.ts` at `b6d57e9`, then restored; `notifications.int-spec.ts` + `daily-summary.epic-0006.int-spec.ts` | 1 / 0 | 2 failed / 29; 31/31 | `q32-red.log`, `q32-green.log` |
| 7 unit | in `qa5/merge`: `vitest run --project unit --reporter=verbose` on the four `__golden__/*.spec.ts`, `test/__golden__/snapshot-guard.spec.ts`, `migrations/index.spec.ts`, `qa-migration-numbers.spec.ts` | 0 | 73/73. The guard test "every commit on this branch that changed a snapshot keeps the rule" ran | `golden.log` |
| 7 int | in `qa5/merge`: `vitest run --project integration test/__golden__/*.int-spec.ts` | 0 | 4/4 | `golden-int.log` |

Totals versus r2:
- Integration rose from 88 files / 2320 to 90 files / 2353. The two new files are `evaluation-role-family` and `evaluation-concurrency`.
- The epic files rose from 430 to 454 (CR-2 and SEC-603 tests).
- api unit rose by 3 (`semaphore.spec`).

## Check 5: e2e over HTTP

**Setup:**
- **Database:** `qa5-e2e-pg` (`postgres:16-alpine`, `127.0.0.1:55901`).
  - `provision-roles.cli` then `migrate.cli`, both built from the candidate, applied 0001-0020. The 0020 JSON log line was printed (`e2e-migrate.log`).
  - Environment note: the first provisioning attempt refused a 9-character synthetic password ("must be at least 12 characters"). That is product validation working; I reran it with longer synthetic passwords.
- **API:** `tsc -p tsconfig.build.json --outDir dist-qa5` after a contracts build.
  - It ran as `node --import qa5/lever-double.mjs dist-qa5/main.api.js` on `127.0.0.1:55902`, with `env -u ANTHROPIC_API_KEY` and `NODE_ENV=production`. The process command line has no `ANTHROPIC` variable.
- **Worker:** `node dist/main.worker.js` in a throwaway `eve-api:local` container (`qa5-e2e-worker`) on network `qa5-net`.
  - The candidate `dist-qa5` and contracts `dist` went in with `docker cp`. The in-container hash of the copied files is `8c85dd1561178465`, equal to the host build. `EVALUATION_SLOTS` and `reconcileRoleFamily` are present in the copied JS.
  - `printenv ANTHROPIC_API_KEY` exits 1. `NOTIFY_DAILY_SUMMARY_ENABLED=1`, synthetic Gmail settings, and `NODE_EXTRA_CA_CERTS` holding a throwaway self-signed `smtp.gmail.com` cert.
- **Mail:** a recording SMTP server (implicit TLS, host port 55903). A passthrough container aliased `smtp.gmail.com:465` on `qa5-net` forwarded raw TCP, so TLS ran end to end.
- **Not touched:** the `eve-*` containers, the live database, ports 3000/5432, and other sessions' containers.
- **Cleanup:** every qa5 container, the network, the api and SMTP processes, `dist-qa5`, `/tmp/qa5-data` and the private key were removed. No listener remains on 55901-55904. The worktree is clean.

**Seed:** the same 10 Operator postings as r1/r2, company "QA5 Co", with dates relative to now.

**Observed:**

| Phase | Assertions | Key observations |
|---|---|---|
| api (`e2e-api.log`) | 52/52 | **Visibility:**<br>- All, ranked and skipped tabs, and cursor pages, show only visible postings.<br>- `hiddenCounts` is `{offTarget 3, below 1, undated 1, old 1, total 6}` on every tab.<br>- Server `ageDays` is 3/40/5/2.<br>- Detail `hiddenReason` is right for each reason.<br>**409:** `POST /v1/applications` on a hidden posting returns 409 `posting_hidden` with the exact deck message, and no row is created.<br>**Check again input:** 403 `csrf_invalid` with no or a wrong token; 401 with no cookie; 400 for `{postingIds}`, `[]`, `null` and `{tab}`, with no job queued.<br>**Criteria:** 4 validation 400s. A save with `data_ml` and `all_levels` brings back 2 postings with 0 `ai_call`, 0 spend, statuses unchanged and nothing queued. Reverting it restores the hidden total of 6.<br>**Check again:** press 1 returns `{queued:3, movedTo:"checking"}` with `no-store`, as 3 Operator jobs. Press 2 returns `{queued:0}`. `recheckableCount` is then 0. Finally backend is removed from the targets, which hides a claimed row |
| prep (`e2e-prep.log`) | 3/3 | Provider approved through `POST /v1/ai-provider/approval` (200). Approved Career Profile v1. 3 jobs still `created` |
| **12 parallel pastes** (`e2e-pastes.log`) | 7/7 | <br>- 12 × `POST /v1/job-postings/links` (new Lever links) all returned 201 `created:true` within 152-171 ms, giving 12 distinct postings.<br>- All 12 background evaluations, run in the api process through the semaphore, finished as `evaluation_failed`/`not_configured` (no key).<br>- `/v1/health` answered 200 on every probe.<br>- `GET /v1/job-postings` answered 200 afterwards.<br>- 0 `ai_call`, 0 spend, 0 `idle in transaction` sessions for `eve_app` |
| **12 pastes, slowed** (`e2e-pastes-slow.log`) | 7/7 | <br>- A temporary trigger on the throwaway database made each `checking → evaluation_failed` update `pg_sleep(1.5)`. Each evaluation then holds its lock connection and a second connection for 1.5 s, which is the SEC-601 starvation shape.<br>- 12 pastes: all 201 within 68-89 ms. The evaluations drained in about 5 s, in waves of 4.<br>- `/v1/health` was probed 12 times across those 5 s: **all 200**, max 402 ms.<br>- All 12 ended `not_configured`. The trigger was dropped afterwards |
| seed summary (`e2e-seed-summary.log`) | — | An Application `documents_failed` on the hidden Solutions Architect ("Globex"), and `documents_blocked` on the visible Senior Frontend ("Hooli") |
| worker drain (`e2e-after.log`, `e2e-worker.log`) | 5/5 | <br>- 3 jobs `completed`.<br>- The visible rows ended `evaluation_failed`/`not_configured`.<br>- The row hidden after its claim was logged as `posting.evaluation_skipped_hidden` `off_target` and returned to its prior state.<br>- 0 `ai_call`, 0 non-hosting spend |
| daily summary (`e2e-summary.log`, `smtp-out/mail-1.eml`) | 13/13 | <br>- One job to `notification.daily-summary` produced one outbox row for `2026-10-24`, status `sent`; the log says "1 sent, 0 to retry".<br>- The recording server logged AUTH and `RECEIVED mail-1`. Subject: "Eve, 24 Oct 2026: 0 submitted, 0 need you".<br>- Failures: `["Senior Frontend Engineer at Hooli: document validation blocked"]`.<br>- Skipped: `["Senior React Engineer at QA5 Co: unsupported Application System. …"]`.<br>- Absent: Globex, Solutions Architect, Hotline Paralegal, any evaluation-failure line, "Paste the link again later", and "hidden" |

**Environment failure, then rerun (daily summary):**
- The first `summary.mjs` run failed 4 assertions. The outbox row was `pending` with `connection_failed`, and no email arrived.
- Cause: my recording SMTP server was bound to `127.0.0.1`, which Docker's host gateway cannot reach (`ECONNREFUSED` from the proxy container; TLS reset from the worker).
- This is a harness defect, not a product result: the sender correctly classified the failure and scheduled a retry ("attempt 1 of 5", then "attempt 2 of 5").
- I rebound the double to `0.0.0.0:55903` and confirmed `tls ok authorized=true` from the worker. I then deleted the one synthetic outbox row and reran: 13/13.
- I also fixed the r2 script race: `summary.mjs` now polls the job state before asserting.

## Gherkin coverage check (check 6)

- `prd.r3.md` defines 59 AC IDs (AC-1.1..AC-9.1). The `@AC-x.y` tags across all 14 feature files cover the same 59, with none missing and none extra. There are 364 scenarios. `gherkin/` and `prd.r3.md` are unchanged since r2.
- The per-AC table in `test-plan.r2.md` ("Gherkin coverage check") still applies on this candidate, because every file it cites passes in check 4. The changes are:

| AC | Evidence on `8e9c258` | Status |
|---|---|---|
| 1.8 | **Corrected from r2:** r2 cited store-time and unit evidence only (CR-2). Now: I `ingestion-and-evaluation.epic-0006` AC-1.8 describe (`:338`, `:345`, `:338/:345`, all four `:351` rows plus two CR-1 rows, `:262`), and I `evaluation-role-family` (6). Red on the pre-fix repository | Verified pass |
| 5.4 | Adds I CHK-19 and CHK-21 source-date tests | Verified pass |
| 7.5 | Adds I CHK-5 (×2) and CHK-7 (×2) atomicity and bound tests | Verified pass |
| 8.1 | Adds I CHK-30 (×3) | Verified pass |
| 1.5 | Adds I CHK-21 criteria prototype-key tests | Verified pass |
| 3.3 (paste) / non-functional availability | Adds I `evaluation-concurrency` (×3); E 12 parallel pastes, normal and slowed | Verified pass |
| 8.6 | `migration-and-performance:266`, `:275` `@manual` | **Pending manual** (product owner). This run did not touch `eve-postgres-1` |
| 9.1 | I `performance.epic-0006`, `role-relevance-perf` (local proxy); `migration-and-performance:305` `@manual` VPS p95 | **Pending manual** |

- **Other `@manual` scenarios:**
  - `check-again:464` and `per-candidate:409` (concurrent presses) are automated and pass.
  - `hidden-postings-board:534` (a discovery run overlapping paging) is **pending manual**.

## Test cases (rows new since r2)

| ID | Acceptance ID | Gherkin scenario | Test path and case | Steps | Expected result | Type | Observed |
|---|---|---|---|---|---|---|---|
| TC-301 | AC-1.8 | Evaluation may move a family from technical_lead to people_management… | `ingestion-and-evaluation.epic-0006` `role-family-catalog:338` | Store "Engineering Lead" as `technical_lead`, held `checking`. The fake model returns "Hiring, performance reviews and line management of 12 engineers". Evaluate, then read `job_posting.role_family` | `people_management`; 1 model request | integration | pass |
| TC-302 | AC-1.8 | Evaluation may move a family from people_management to technical_lead… | `:345`; `evaluation-role-family` "Engineering Lead stored as people_management…" | Head of Engineering / Engineering Lead stored `people_management`, with hands-on duties | Head of Engineering: `people_management` (title rule). Engineering Lead: `technical_lead` | integration | pass |
| TC-303 | AC-1.8 | No other evaluation output changes a stored family (4 examples) | `:351` ×4 | Each example title and family with its duties | The family is unchanged | integration | pass |
| TC-304 | AC-1.8 | the same; CR-1 trigger | `:351` Senior Frontend / Senior Backend; `evaluation-role-family` ×3 | An IC title with management-only duties | The family is unchanged (`senior_frontend`, `backend`, `software_engineering`) | integration | pass; **red** on `bb4d6f9` repository |
| TC-305 | AC-1.8 | An untitled posting is other unless its duties make it people management | `:262`; `evaluation-role-family` untitled | Title null, family null, management duties | `people_management` | integration | pass |
| TC-306 | AC-7.5 | (TM-03, CHK-5) Check again claims and enqueues atomically | `check-again-and-criteria` CHK-5 ×2 | A forced `enqueue` throw; a pg-boss insert trigger failure | 500; rows unchanged; 0 jobs; the next press succeeds | integration | pass; red under mutant |
| TC-307 | AC-7.5 | (CHK-7) claim bounded by the statement timeout | CHK-7 ×2 | 929 failed rows; a claim blocked by `FOR UPDATE` | `{queued:929}` under 5 s; a blocked claim gets 500 and rolls back | integration | pass |
| TC-308 | AC-5.4 | (CHK-19, CHK-21) hostile source dates | `ingestion-and-evaluation` CHK-19, CHK-21 ×2 | A 100-posting feed with one hostile date; `__proto__` keys | 99 dated, 1 undated, the source does not fail; no pollution | integration | pass |
| TC-309 | AC-1.5 | (CHK-21) prototype keys in request bodies | `check-again-and-criteria` CHK-21 ×4 | A criteria PUT or Check again body with prototype keys | 400 `bad_request`, nothing stored or claimed | integration | pass |
| TC-310 | AC-8.1 | (CHK-30) 0020 status-check lookup | `role-relevance-migration.epic-0006` CHK-30 ×3 | 0, 2 or 1 status checks before 0020 | Refuses (0, 2) with no change; with 1, only the status check changes | integration | pass; red under mutant |
| TC-311 | AC-3.3, TM-04 | (SEC-601) concurrent evaluations | `evaluation-concurrency` ×3 | 12 concurrent evaluations; 12 parallel pastes; a same-posting second evaluation | All finish within 15 s; health 200; `not_claimed` with no reservation | integration | pass; **red** without the semaphore |
| TC-312 | AC-3.3, TM-04 | (SEC-601) 12 parallel pastes over real HTTP | check 5 `pastes.mjs` (normal and slowed) | Built api, no key, provider approved, Career Profile. 12 parallel `POST /v1/job-postings/links` while polling `/v1/health` every 100 ms | 12 × 201; 12 evaluated to `not_configured`; health 200 throughout; no `idle in transaction` | e2e | pass |

r2's TC-201..207 and r1's TC-G1..G8 still pass in check 4 and check 5.

## Blockers and repair handoff

None from this gate. CR-1, CR-2 and SEC-603 are resolved. Q3-1, Q3-2 and Q3-3 are still resolved.

**Non-blocking, for the QA test owner:** stale "expected red pending …" labels in two test titles, and in `qa-tests.md:238` (see CR-2). This is cosmetic, with no assertion impact and no gate impact.

**Pending manual signoffs**, each needing a named executor and candidate-bound evidence:
- AC-8.6: owner cutover. The live database stays at `0015-retention`.
- AC-9.1: VPS p95 on a 5,000-row copy.
- `hidden-postings-board:534`.

## Edge cases and adversarial scenarios

- **Per-process bound:** `EVALUATION_SLOTS` limits one process. The api and worker each have their own pool and semaphore, so the two do not add up against one pool. A future second api replica would also be fine per pool. The bound depends on pool `max: 10` staying at least 2 × slots + headroom; a pool size change must revisit it.
- **Queued pastes are unbounded:** waiters hold no connection, but they hold memory. SEC-602 (no paste rate limit) is an accepted risk that this leaves unchanged.
- **Pool wait failure:** a request that waits more than 10 s for a connection now returns a 500 `internal_error` instead of hanging (seen in the SEC-601 red run). Under real overload the dashboard shows errors, not a frozen page.
- **Reconcile under concurrency:** two evaluations of one posting by different Candidates serialise on the `FOR UPDATE` row read, and the second reconciles against the first one's result. A lead posting evaluated twice with conflicting duties ends with the last writer's lead/management value. This is allowed by AC-1.8.
- **Out-of-catalog stored family:** a stored family outside the catalog is treated as `null`, so the evaluated family is written. Only data outside the catalog takes this path, and the 0020 CHECK prevents such data on criteria, not on `job_posting.role_family`.

## Risk areas

- **Semaphore sizing coupled to pool size:** `EVALUATION_SLOTS = 4` against `max: 10` is documented only in a comment, and no test fails if `max` drops.
- **Summary visibility clock:** any future summary list must reuse `visibilityContext`/`visibleSql`.
- **Golden snapshots pin classifier output:** the snapshot-guard enforces snapshot-only commits.
- **Pre-filter and catalog drift (P17):** `data_ml` and `solutions_customer` targets see fewer postings than their labels suggest.
- **Precondition order:** the stored failure kind depends on which check runs first.
- **Worker heartbeat hardcoded to `/app/run`, and Docker Desktop bind-mount staleness:** verify hashes inside the container (done here).
- **SMTP host hardcoded to `smtp.gmail.com:465`:** real-sender tests need DNS aliasing, a trusted cert, and a double reachable from Docker's host gateway (this run's environment failure).

## Coverage gaps

- A real-key run: N metered calls, and the cost ceiling reached mid-queue (out of scope by D12).
- Live Gmail and live Lever (doubles were used).
- AC-8.6, AC-9.1 VPS p95 and `hidden-postings-board:534` (manual).
- The 375 px layout and keyboard behaviour: `design-review.md` only. No web change since then.

## Regression safety net

- `GET /v1/job-postings?tab=all` returns only visible postings, and `hiddenCounts.total` equals the sum of the four reasons on every tab.
- A criteria `PUT` makes 0 `ai_call`, 0 spend and 0 status changes.
- Check again: 403 without CSRF; 400 for any body key; the second press returns `queued: 0`; a failure mid-claim rolls back.
- `POST /v1/applications` for a hidden posting returns 409 `posting_hidden`.
- 12 parallel pastes all return 201, and `/v1/health` keeps answering.
- An evaluation never changes a stored family except between lead and management.
- The worker with no key drains to `not_configured` and skips hidden rows.
- The daily summary lists no hidden posting and no posting evaluation failure.
- 0020 applies after 0019, and main's golden and guard tests pass.

## Definition of done

Every required automated check passes on `8e9c258`. CR-1, CR-2 and SEC-603 are resolved with red→green, mutant or passing evidence, and the r2 findings still hold. The manual signoffs (AC-8.6, AC-9.1 VPS, `hidden-postings-board:534`) remain pending. This gate changed no product or test code; its only commit is this report. QA verification is not merge or deployment authorization.

## Cost

- Mode: reporting only.
- Estimate: see the run's shared feature estimate.
- Actual cost unavailable: this session has no token or price telemetry.

## TL;DR for downstream agents

Candidate `8e9c258`, tree `b8c8df9`. This report's commit adds only this file.

- **Passes:**
  - Static checks.
  - Unit tests: api 3941, web 2295, contracts 730.
  - All 90 integration files (2353).
  - The real api and worker HTTP journey with no key: 52 + 3 + 5 assertions.
  - 12 parallel pastes, normal and with slowed evaluations, with `/v1/health` at 200 throughout.
  - The daily summary through the real sender: it lists only the visible Application failure.
  - A clean merge with main; golden and guard pass.
- **Rechecks:**
  - CR-1 resolved: 5 AC-1.8 tests fail on the pre-fix repository and pass on the candidate.
  - CR-2 resolved: evaluator-level tests for `:338`, `:345`, `:351` and untitled read back the stored `role_family`.
  - SEC-603 resolved: 14 CHK tests pass, and the mutants turn CHK-5 and CHK-30 red.
  - Q3-2 and Q3-1-3 still resolved.
  - SEC-601 also shown red without the semaphore and green with it.
- **Open:** manual AC-8.6, AC-9.1 VPS and `hidden-postings-board:534`. Cosmetic stale "expected red" test labels (QA owner, non-blocking).
- **Next (controller-owned):** Security recheck of SEC-601/CHK-11 and a fresh independent code review of the wave-2 delta on `8e9c258`. `VERIFIED` needs those verdicts, plus the manual signoffs or an explicit controller decision on them.
