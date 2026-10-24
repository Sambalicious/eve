# EPIC-0006 QA gate report r2 (step [6a], after repair wave 1 run 2)

Verifier: a fresh QA gate session. I wrote no EPIC-0006 product code or tests, and I ran no earlier gate. This session added no test files. Its only commit is this report.
Candidate under test: branch `epic-0006/role-relevance` at `bb4d6f9` (tree `38be562`). Compared with the r1 gate (`test-plan.r1.md` @`b6d57e9`), it adds:
- `233697f`: Gherkin r6 (Q3-1, Q3-3 / P18).
- `cef530e`: the backend Q3-2 fix. `dailySummaryFacts` now applies `visibleSql` to the failure list, with a regression test in `notifications.int-spec.ts`.
- `4148afe`: QA author alignment (`daily-summary.epic-0006.int-spec.ts`, and the `posted-date:524` rename).

Between `b6d57e9` and `bb4d6f9` the only product file that changed is `apps/api/src/notification/notification.repository.ts`. No file under `apps/web/src` or `packages/contracts/src` changed. The worktree was clean before every run and after the gate (`git status --porcelain` empty).

Content hashes (sha256, first 16 hex):
- `notification.repository.ts` `90774770b9488a07`, `daily-summary.epic-0006.int-spec.ts` `ee304d56ea50dbfc`, `notifications.int-spec.ts` `6ab4a9a98b246267`, `ingestion-and-evaluation.epic-0006.int-spec.ts` `4c59f4960c9ccd64`.
- Inputs: `gherkin/` `a28734cec34b7eb1`, `prd.r3.md` `bb72ac7962967426` (unchanged since r1), `api-contract.r1.md` `1ac5770039dbf351` (unchanged), `qa-tests.md` `b92a611573f1038e`.

Environment: macOS, Node v26.6.0 on the host (v22.23.3 inside `eve-api:local`), Docker 29.9.2, Testcontainers `postgres:16-alpine`/`17-alpine`. Load averages were 9 to 12 from unrelated work. Run window: 2026-10-24 17:29Z to 18:00Z. Progress log: `.runs/epic-0006/qa4/progress.md`. Raw logs and scripts: `.runs/epic-0006/qa4/` (not committed).

## TL;DR

- **Verdict: every required automated check passes on `bb4d6f9`.**
- **Rechecks:** Q3-2 is **resolved**. Q3-1 and Q3-3 are **resolved**.
- **No new product finding.**
- **Still pending:** manual signoffs AC-8.6, AC-9.1 (VPS p95) and `hidden-postings-board:534`. These are pending, not failures.

| # | Check | Result | Counts |
|---|---|---|---|
| 1 | typecheck (`@eve/api`, `@eve/web`, `@eve/contracts`) | **PASS** | `turbo --force`, 7/7 tasks (with lint), 0 cached, exit 0 |
| 2 | lint (same three packages) | **PASS** | same run; no warnings or errors |
| 3a | api unit | **PASS** | 99/99 files, 3938/3938 |
| 3b | web vitest | **PASS** | 120/120 files, 2295/2295 (130 s) |
| 3c | contracts vitest | **PASS** | 13/13 files, 730/730 |
| 4 | api integration (all) | **PASS** | epic files first: 8 files, 430/430. Then 80 non-epic files in four batches of 20: 337 + 522 + 505 + 526. Total 88 files, 2320/2320, 0 skipped |
| 5 | e2e over HTTP (real api and worker, throwaway Postgres, no key) | **PASS** | api phase 52/52; prep 3/3; worker drain 5/5; daily summary through the real sender 11/11 product assertions (one script timing assertion, see below) |
| 6 | Gherkin coverage vs prd.r3 AC-1.1..AC-9.1 | **PASS** | 59/59 AC IDs are tagged in the Gherkin. Every AC has passing automated evidence or is `@manual` by design. AC-3.10 is now fully covered |
| 7 | merge with the latest `origin/main` | **PASS** | `origin/main` is `c01f56b`, already an ancestor of the candidate. `merge --no-ff` reports "Already up to date" and the merged tree is `38be562`, the candidate tree. Migrations 0001-0020 are each registered once. Golden and guard unit tests: 7 files, 73/73. Golden integration: 2 files, 4/4 |

No batch came close to 20 minutes; the longest took 52 s. No file failed, so no isolated rerun was needed. The only red runs were the intentional Q3-2 revert run below.

## Rechecks

### recheck:Q3-2: daily summary failure list excludes Applications on hidden postings

**Verdict: resolved.**

- **Authority:**
  - `api-contract.r1.md:517`: "`NotificationRepository.dailySummaryFacts`: the skipped and failure lists include only postings visible for the Operator. No new line and no email contract change (AC-3.10)."
  - Gherkin r6 `hidden-postings-applications-and-links:207`.
- **Fix (`cef530e`):** `notification.repository.ts:284-297`. The `visibilityContext` call moves above the failures query, and that query gains `.where(visibleSql("job_posting", ctx))`. The context uses the end of the summary's WAT day, as the skipped list already did. The diff changes 6 lines in that file and no other product file.
- **Red→green:**
  - **Red:** I replaced `notification.repository.ts` with its `b6d57e9` content (`git show b6d57e9:<file> > <file>`). Then I ran `vitest run --project integration --maxWorkers=4 test/notifications.int-spec.ts test/daily-summary.epic-0006.int-spec.ts`. Exit 1, 2 failed / 29 passed (`qa4/logs/q32-red.log`):
    - `notifications.int-spec.ts:478` "EPIC-0006 (AC-3.10): the failure list leaves out Application failures on postings hidden for the Operator": received `['Globex','Hooli']`, expected `['Hooli']`.
    - `daily-summary.epic-0006.int-spec.ts:140` "applications-and-links:221 the failure list holds 'Senior Frontend Engineer at Hooli' only": the rendered "Failures" section held both "Solutions Architect at Globex: documents not generated" and "Senior Frontend Engineer at Hooli: document validation blocked".
  - **Restore:** `git checkout -- <file>`. The file's sha1 `a357ed3…` matches HEAD again, and `git status --porcelain` is empty.
  - **Green:** the same command exits 0 with 31/31 (`qa4/logs/q32-green.log`). Both files also pass in the full check 4 run.
- **Control in the regression test:** once `solutions_customer` is targeted, the same failure is listed again (`['Globex','Hooli']`). So visibility alone is what removes it.
- **Real-stack confirmation (check 5):** the built worker, with the real `NotificationSender` and nodemailer, delivered one summary over TLS to a recording SMTP server. Its "Failures" section was exactly `["Senior Frontend Engineer at Hooli: document validation blocked"]`. "Globex" and "Solutions Architect" appear nowhere in the email. The hidden Application was `documents_failed` on a `solutions_customer` posting.

### recheck:Q3-1-3: Gherkin r6 matches the product and has passing tests

**Verdict: resolved** (both Q3-1 and Q3-3).

- **Q3-1, `posted-date.feature:524`:**
  - The r6 scenario: Given a stored undated `not_checked` posting, and a Greenhouse response with `first_published` 2026-10-10. And a discovery run has read the source, backfilled and queued the posting. And paid automation has since been paused for the cost ceiling. When evaluation reaches the queued posting. Then no model call, no spend, and `waiting_to_be_checked`.
  - This is the reachable order: a discovery run is a paid action and does not start during the cost pause.
  - The test is `ingestion-and-evaluation.epic-0006.int-spec.ts:640`, "posted-date:524 (r6 Q3-1) @AC-5.8 @AC-7.10 …". It follows the same order: `runDaily()` queues `[id]`, then `cost_paused` is set, then the evaluator runs. It asserts 0 Anthropic requests, 0 spend rows and `waiting_to_be_checked`.
  - Result: **passed** in `int-epic.json` (check 4).
- **Q3-3 / P18, `hidden-postings-applications-and-links.feature:207`:**
  - The fixtures are now Application failures: `documents_failed` on hidden Globex and `documents_blocked` on visible Hooli. The old `evaluation_failed` postings are gone.
  - These states match the product's failure list, which holds Application `documents_blocked`/`documents_failed` only (`notification-sender.ts:36` `FAILURE_LABEL`).
  - Tests, all **passed**:
    - `daily-summary.epic-0006.int-spec.ts` `:220` (skipped list holds Initech only), `:221` (failure list holds Hooli only) and `:224` (no hidden-postings line).
    - The `notifications.int-spec.ts` regression test.
    - The check 5 email.
- **Q3-3 / P18, `evaluation-failure-lines.feature:79`:** "The daily summary lists no posting evaluation failure".
  - The product never lists posting evaluation failures. The failures query reads `application`, not `candidate_posting`.
  - Test: `daily-summary.epic-0006.int-spec.ts` "a visible timed_out posting failure is not in the failure list and the old retry phrase is absent". The "Failures" section is `["Nothing failed."]`, the summary does not contain "Senior Frontend Engineer at Globex", and it does not contain "Paste the link again later". Result: **passed**.
  - Check 5 confirms this on the real worker. The email's Failures section held no line for the three visible `evaluation_failed`/`not_configured` "QA4 Co" postings, and "Paste the link again later" was absent.
- Scenario count is unchanged at 364. The `gherkin-index.md` r6 section matches the file changes.

## Test strategy

- **Unit and component tier:** api `--project unit`, web vitest (React Testing Library with mocked network), and contracts vitest. I record these as mocked checks.
- **Integration tier:** the real Nest api on Fastify and real Postgres (Testcontainers, one database per file). This covers migrations, RLS roles, the pg-boss schema and transactions.
  - Declared doubles: the model gateway fake (`FakeAnthropic`), the fake Google OAuth, the fake ATS, and a recording `Mailer` in `daily-summary.epic-0006`.
  - No repository or first-party service is mocked.
- **E2E tier:** there is no Playwright runner in the repository. I ran an HTTP journey against the api built from `bb4d6f9`, and against the real worker process on a throwaway Postgres.
  - Session: one `dashboard_session` row, seeded with the integration-fixture scheme. This replaces only the Google OAuth hop.
  - The only third-party double is the recording SMTP server. It stands in for `smtp.gmail.com`, so it cannot prove live Gmail delivery.
  - Browser UI evidence is cited from `design-review.md`.
- **Independence:** I am not an author of the candidate's product code or tests. I added no tests, because the rechecked behaviour already has regression tests from its owners (see "Gap tests").
- **Hang avoidance:** every suite ran under a process-group timeout wrapper (`qa4/to.sh`), at or below 1150 s, with `--maxWorkers=4`.

## Execution evidence

The working directory is the candidate worktree `job-assistant-worktrees/epic-0006` (candidate `bb4d6f9`) unless noted. Logs are in `.runs/epic-0006/qa4/logs/`.

| Check | Command | Exit | Result | Log |
|---|---|---|---|---|
| 1-2 | `npx turbo run typecheck lint --force --filter=@eve/api --filter=@eve/web --filter=@eve/contracts` | 0 | 7/7 tasks | `static.log` |
| 3c | `packages/contracts: vitest run --maxWorkers=4` | 0 | 730/730 | `contracts.log` |
| 3a | `apps/api: vitest run --project unit --maxWorkers=4` | 0 | 3938/3938 | `api-unit.log` |
| 3b | `apps/web: vitest run --maxWorkers=4` | 0 | 2295/2295 | `web.log` |
| 4 epic | `apps/api: vitest run --project integration --maxWorkers=4 test/*.epic-0006.int-spec.ts --reporter=json` | 0 | 8 files, 430/430, 0 pending | `int-epic.log`, `int-epic.json` |
| 4 batches | the same command on `qa4/batch00..03`: the 80 non-epic `*.int-spec.ts` files from `test/` and `test/__golden__/`, 20 per list | 0 ×4 | 337 + 522 + 505 + 526 | `int-b00..03.log` |
| Q3-2 red | `notification.repository.ts` replaced with its `b6d57e9` content; `vitest run --project integration test/notifications.int-spec.ts test/daily-summary.epic-0006.int-spec.ts` | 1 | 2 failed / 29 passed | `q32-red.log` |
| Q3-2 green | the same command, file restored | 0 | 31/31 | `q32-green.log` |
| 7 unit | in `qa4/merge`: `vitest run --project unit` on the four `__golden__/*.spec.ts`, `test/__golden__/snapshot-guard.spec.ts`, `migrations/index.spec.ts` and `qa-migration-numbers.spec.ts` | 0 | 73/73 | `golden.log` |
| 7 int | in `qa4/merge`: `vitest run --project integration test/__golden__/*.int-spec.ts` | 0 | 4/4 | `golden-int.log` |
| 7 guard | `vitest run --project unit --reporter=verbose test/__golden__/snapshot-guard.spec.ts` | 0 | 8/8, including "every commit on this branch that changed a snapshot keeps the rule" (ran, not skipped) | `guard-verbose.log` |

The guard rerun used the candidate worktree, whose tree is identical to the merged tree.

The integration total rose from r1 (86 files, 2307) to 88 files, 2320. The two new files are `qa-gate-gaps.epic-0006` (8 tests) and `daily-summary.epic-0006` (4 tests). The extra regression test in `notifications.int-spec.ts` makes batch02 505 instead of 504.

## Check 5: e2e over HTTP

**Setup:**
- **Database:** throwaway container `qa4-e2e-pg` (`postgres:16-alpine`, `127.0.0.1:55891`).
  - `provision-roles.cli` then `migrate.cli` (built from the candidate) applied 0001-0020.
  - The 0020 JSON log line was printed (`e2e-migrate.log`).
- **API:** built from the candidate with `tsc -p tsconfig.build.json --outDir dist-qa4`, after a contracts build.
  - It ran as `node dist-qa4/main.api.js` on `127.0.0.1:55892`, with `env -u ANTHROPIC_API_KEY` and `NODE_ENV=production`.
- **Worker:** `node dist/main.worker.js` in a throwaway `eve-api:local` container (`qa4-e2e-worker`).
  - The candidate `dist-qa4` and contracts `dist` were copied in with `docker cp`. The sha1 manifest inside the container (`9305d358…` api, `c7ba236a…` contracts) matched the host build.
  - The worker cannot run on the host, because `WORKER_HEARTBEAT_DIR` is hardcoded to `/app/run`.
  - No `ANTHROPIC_API_KEY` (`printenv` exits 1). `NOTIFY_DAILY_SUMMARY_ENABLED=1`. Synthetic Gmail settings.
  - `NODE_EXTRA_CA_CERTS` held a self-signed cert for `smtp.gmail.com`.
- **Mail:** a recording SMTP server (`smtp-server`, implicit TLS) ran on host port 55893.
  - A passthrough container on throwaway network `qa4-net` carried the alias `smtp.gmail.com`, port 465, and forwarded raw TCP to the host server. TLS ran end to end.
  - The worker therefore used its real `GmailSmtpMailer` against its hardcoded `smtp.gmail.com:465`.
- **Not touched:** the `eve-*` containers, the live database, and ports 3000/5432.
- **Cleanup:** after the run I stopped and removed every qa4 container, the network, the api process, the SMTP server, `dist-qa4`, the private key and the temporary data.
- **Environment limitation:** on the first worker attempt, bind-mounting the host `dist` showed stale file contents (Docker Desktop file sharing): the old contracts without `checkAgainRequestSchema`. The worker exited at import. I switched to `docker cp` and verified the hashes. This is an environment issue only.
- **Scripts:** `qa4/e2e.mjs` (api and after-worker phases), `prep.mjs`, `seed-summary.mjs`, `summary.mjs`, `smtp.mjs`, `proxy.js`.

**Seed:** the same 10 Operator postings as r1. Dates are relative to now.
- Visible: Senior Frontend 3 days failed `not_configured`; Senior Backend 40 days failed; Staff Fullstack `not_checked`; Senior React manual skipped.
- Hidden: Senior Data `data_ml`; Solutions Architect `solutions_customer`; Junior Frontend entry; Senior Mobile undated; Staff Frontend 84 days ranked; Hotline Paralegal `not_software_role`.

**Observed:**

| Phase | Assertions | Key observations |
|---|---|---|
| api (`e2e-api.log`) | 52/52 | Visibility on all/ranked/skipped tabs and across cursor pages. `hiddenCounts` is `{offTarget 3, below 1, undated 1, old 1, total 6}` on every tab. Server `ageDays` is 3/40/5/2. Detail `hiddenReason` is right for each reason. `POST /v1/applications` on a hidden posting returns 409 `posting_hidden` with the exact deck message, and no row is created. Check again: 403 `csrf_invalid` with no or a wrong token; 401 with no cookie; 400 `bad_request` for `{postingIds}`, `[]`, `null` and `{tab}`, with no job queued. Criteria: 4 validation 400s. A save adding `data_ml` with `all_levels` brings back 2 postings with 0 `ai_call`, 0 spend, statuses unchanged and nothing queued; reverting it hides them again. Press 1 returns `{queued:3, movedTo:"checking"}` with `no-store`, as 3 Operator jobs. Press 2 returns `{queued:0}`. `recheckableCount` is 0 afterwards. Then backend is removed from the targets, which hides a claimed row |
| prep (`e2e-prep.log`) | 3/3 | Provider approved through `POST /v1/ai-provider/approval` (200). Approved Career Profile v1 seeded. 3 jobs still `created` |
| seed summary (`e2e-seed-summary.log`) | — | Application `documents_failed` on the hidden Solutions Architect (company "Globex"), and `documents_blocked` on the visible Senior Frontend (company "Hooli"). Both are dated today |
| worker drain (`e2e-after.log`, `e2e-worker.log`) | 5/5 | 3 jobs `completed`. The two visible rows ended `evaluation_failed`/`not_configured`. The row hidden after its claim was not evaluated: log line `posting.evaluation_skipped_hidden` reason `off_target`, and it returned to `evaluation_failed`/`not_configured`. `ai_call` 0, non-hosting spend 0 |
| daily summary (`e2e-summary.log`, `smtp-out/mail-1.eml`) | 11/11 product, 1 script timing | See below |

**Daily summary detail:**
- I sent one job to the `notification.daily-summary` pg-boss queue, the queue the 21:00 WAT cron feeds. The worker's `enqueueDailySummary` created one outbox row for `2026-10-24`, then `sendDue` delivered it. The worker logged "Notifications: 1 sent, 0 to retry, 0 failed".
- The recording server logged AUTH for the synthetic user and `RECEIVED mail-1`. Subject: "Eve, 24 Oct 2026: 0 submitted, 0 need you".
- Failures: `["Senior Frontend Engineer at Hooli: document validation blocked"]`.
- Skipped: `["Senior React Engineer at QA4 Co: unsupported Application System. …"]`.
- Absent from the email: "Globex", "Solutions Architect", "Hotline Paralegal", any evaluation-failure line for the three visible failed postings, "Paste the link again later", and any "hidden" text.
- **Script timing assertion:** the first `summary.mjs` run delivered the email, then crashed on a wrong column name in my script. The rerun sent a second job, which found the outbox row already sent and added nothing (still 1 row, 1 email). This shows the daily summary is idempotent within a day. The rerun's assertion "pg-boss job completed" read that second job while still `created`. Eight seconds later both jobs were `completed` (17:54:11 and 17:54:40, `e2e-summary-jobs.log`). This is a race in my script, not a product result.

**Browser UI:** cited from `design-review.md`, the Designer's real-stack pass at 375 px and 1280 px on candidate `04daa1b`. It covers:
- the age labels, the hidden-counts line, both all-hidden states, the Check again panel, dialog, toast and focus, "Not checked yet", and the failure lines;
- the four detail notices, Settings Role families and Seniority, and a save that changes the board.

No `apps/web/src` file changed between `04daa1b` and `bb4d6f9`; since r1, nothing under `apps/web/src` changed at all. The Designer's evidence still applies. The daily summary is an email, not browser UI. Check 5 covers it.

## Gap tests

None added. The rechecked behaviour has committed regression tests from its owners: Backend's `notifications.int-spec.ts` test, and the step [5e] `daily-summary.epic-0006.int-spec.ts`. Each exercises the real repository and the real sender, and each fails on the pre-fix code (shown above). The r1 probe is superseded by these tests.

## Gherkin coverage check (check 6)

- **Tag cross-check:** `prd.r3.md` defines 59 AC IDs (AC-1.1..AC-9.1). The `@AC-x.y` tags across all 14 feature files cover the same 59, with no missing and no extra IDs. There are 364 scenarios.
- **Evidence key:** **U** = unit or component (mocked); **I** = integration (all 88 files pass on `bb4d6f9`); **E** = check 5; **D** = `design-review.md`.

| AC | Evidence | Status |
|---|---|---|
| 1.1-1.4 | U `role-family-catalog.spec`, `role-family.spec`; I `classifier-and-seniority.epic-0006`; E (9 default targets) | Verified pass |
| 1.5, 1.6, 1.9, 2.1 | I `check-again-and-criteria.epic-0006`, `role-relevance-criteria`; U settings tests; E (4 validation 400s); D | Verified pass |
| 1.7, 1.8 | U `visibility.spec`; I; E (paralegal off-target) | Verified pass |
| 2.2-2.4 | U `seniority.spec`; I; E (junior hidden, then shown under `all_levels`) | Verified pass |
| 3.1-3.4, 3.11 | I `job-postings-visibility.epic-0006`, `role-relevance-board`; E | Verified pass |
| 3.5, 3.6 | U board tests; D | Verified pass |
| 3.7 | I; E (non-target family) | Verified pass |
| 3.8 | I; U; E (detail reasons); D | Verified pass |
| 3.9 | I (409 on Applications and samples); `qa-gate-gaps` G6, G7; E (409) | Verified pass |
| 3.10 | I `daily-summary.epic-0006` (:220, :221, :224), `notifications.int-spec` (skipped and failure lists), `qa-gate-gaps` G8; E (real sender email) | **Verified pass** (was partial in r1) |
| 4.1-4.4 | I; E (no AI, no spend, statuses unchanged) | Verified pass |
| 5.1-5.8 | U `posted-date.spec`; I `ingestion-and-evaluation.epic-0006`, including `posted-date:524` r6 | Verified pass |
| 6.1-6.6 | U; I; E (`ageDays`); D | Verified pass |
| 7.1, 7.10 | I; E (hidden-after-claim skipped and logged) | Verified pass |
| 7.2 | `docker-compose.yml:120-121`; U `env-isolation.spec` | Verified pass (static) |
| 7.3, 7.5 | I (claim, dedupe, concurrent presses); E; D | Verified pass |
| 7.4, 7.9 | I (cost pause and global pause) | Verified pass |
| 7.6 | I `qa-gate-gaps` G1-G5; E (no-key drain to `not_configured`) | Verified pass |
| 7.7 | U `reason-line` tests; I `daily-summary.epic-0006` (P18); E (no evaluation-failure line in the email); D | Verified pass |
| 7.8 | I (fake only); E (no key, 0 `ai_call`) | Verified pass |
| 8.1-8.5 | I `role-relevance-migration.epic-0006`, `role-relevance-migration`; E (0020 applied, log printed) | Verified pass |
| 8.6 | `migration-and-performance:266`, `:275` `@manual` | **Pending manual** (product owner). This run did not touch `eve-postgres-1` |
| 9.1 | I `performance.epic-0006`, `role-relevance-perf` (local proxy); `migration-and-performance:305` `@manual` VPS p95 | **Pending manual** |

**Other `@manual` scenarios:**
- `check-again:464` and `per-candidate:409` (concurrent presses) are automated by `check-again-and-criteria.epic-0006` and `role-relevance-board.int-spec`. Both pass.
- `hidden-postings-board:534` (a discovery run overlapping paging) is **pending manual**. The cursor rule itself is automated.

## Test cases (rows new or changed since r1)

The full per-AC mapping is in the table above. r1's TC-G1..G8 still pass (`qa-gate-gaps.epic-0006`, 8/8 in check 4).

| ID | Acceptance ID | Gherkin scenario | Test path and case | Steps | Expected result | Type | Observed |
|---|---|---|---|---|---|---|---|
| TC-201 | AC-3.10 | Hidden postings are left out of the daily summary's skipped and failure lists | `notifications.int-spec.ts:469` | Two queued Applications. Globex's posting is set to `solutions_customer` and `documents_failed`; Hooli's to `documents_blocked`. Read `dailySummaryFacts("2026-10-20")`. Then target `solutions_customer` and read again | `['Hooli']`, then `['Globex','Hooli']` | integration | pass; red on pre-fix code |
| TC-202 | AC-3.10 | the same, skipped list | `daily-summary.epic-0006:220` | Seed a hidden paralegal skip, a visible Initech weak skip and the two failed Applications. Send the summary through the real sender | Skipped section holds only "Frontend Engineer at Initech: weak core Match" | integration | pass |
| TC-203 | AC-3.10 | the same, failure list | `daily-summary.epic-0006:221` | The same seed | Failures section holds only "Senior Frontend Engineer at Hooli: document validation blocked", and the email has no "Solutions Architect at Globex" | integration | pass; red on pre-fix code |
| TC-204 | AC-3.10 | The daily summary gains no hidden-postings line | `daily-summary.epic-0006:224` | 40 hidden postings decided today. Send the summary | One summary, no "hidden" text, "Nothing was skipped." | integration | pass |
| TC-205 | AC-7.7, AC-3.10 | The daily summary lists no posting evaluation failure | `daily-summary.epic-0006` (AC-7.7 describe) | A visible `timed_out` evaluation failure today. Send the summary | Failures section is `["Nothing failed."]`, and no "Paste the link again later" | integration | pass |
| TC-206 | AC-5.8, AC-7.10 | A posting a backfill queued waits when the cost pause starts before it is evaluated… | `ingestion-and-evaluation.epic-0006:640` | Stored undated posting. A Greenhouse run backfills and queues it. Set `cost_paused`. Evaluate | Queued `[id]`; 0 model requests; 0 spend; `waiting_to_be_checked` | integration | pass |
| TC-207 | AC-3.10, AC-7.7 | applications-and-links:207, evaluation-failure-lines:79 | check 5 `summary.mjs` | Real worker, real `GmailSmtpMailer` to a recording TLS SMTP server. Hidden `documents_failed` and visible `documents_blocked` Applications, plus 3 visible failed evaluations. Send a `notification.daily-summary` job | One email. Failures holds Hooli only. No Globex, no evaluation-failure line, no old phrase | e2e | pass |

## Blockers and repair handoff

None from this gate. Q3-1, Q3-2 and Q3-3 are resolved (see Rechecks).

Pending manual signoffs, each needing a named executor and candidate-bound evidence:
- AC-8.6: owner cutover. The live database stays at `0015-retention` until then.
- AC-9.1: VPS p95 on a 5,000-row copy.
- `hidden-postings-board:534`.

## Edge cases and adversarial scenarios

- An Application fails on day D while its posting is visible. The posting becomes hidden (a criteria save, or it ages past 60 days) before the 21:00 WAT summary. The failure is then left out of that day's email, because visibility is evaluated at the end of the WAT day (`end - 1 ms`). This is consistent with the skipped list and AC-3.10, but the Operator learns of that failure only from the dashboard.
- An Application created against a posting that later ages out: the failure list follows the posting's age, not the Application's. This is intended under AC-3.10 and is likely to raise support questions.
- If two summary jobs run on the same day, the second adds nothing. Observed in check 5: 2 jobs, 1 outbox row, 1 email.
- A criteria save racing a Check again claim. The claim takes `job_criteria FOR SHARE`; check 5 covers a row hidden after its claim, but not a true race.
- A posting missing several preconditions re-fails with the first one in evaluator order: `no_career_profile`, then `not_approved`, then `not_configured`.

## Risk areas

- **Summary visibility clock:** both summary lists now use the end of the WAT day. Any future list added to the summary must reuse `visibilityContext` and `visibleSql`, or the lists will diverge again.
- **Golden snapshots pin classifier output:** every classifier change needs a snapshot-only commit. The guard enforces this.
- **Pre-filter and catalog drift (P17):** `data_ml` and `solutions_customer` targets see fewer postings than their labels suggest.
- **Precondition order:** the stored failure kind depends on which precondition is checked first.
- **Worker heartbeat path hardcoded to `/app/run`, and Docker Desktop bind-mount staleness:** a worker run outside the image can silently read stale code. Verify file hashes inside the container.
- **SMTP host hardcoded to `smtp.gmail.com:465`:** a real-sender test needs DNS aliasing and a trusted cert. Live Gmail delivery is not proven here.

## Coverage gaps

- A real-key run: N metered calls, and the cost ceiling hit mid-queue (out of scope by D12).
- Live Gmail delivery (a recording SMTP double was used).
- AC-8.6, AC-9.1 VPS p95 and `hidden-postings-board:534` (manual).
- The 375 px layout and keyboard behaviour are covered only by `design-review.md`.

## Regression safety net

- `GET /v1/job-postings?tab=all` returns only visible postings, and `hiddenCounts.total` equals the sum of the four reasons on every tab.
- A `PUT` of job criteria writes 0 `ai_call` rows, 0 spend and 0 status changes.
- `POST /v1/job-postings/check-again`: 403 without CSRF; 400 for any body key; a second press returns `queued: 0`.
- `POST /v1/applications` for a hidden posting returns 409 `posting_hidden`.
- The worker with no key drains claimed visible rows to `not_configured` and skips hidden rows with no AI call.
- The daily summary's Skipped and Failures lists name no hidden posting, and it carries no posting evaluation failure.
- Migration 0020 applies after 0019, and main's golden and snapshot-guard specs pass.

## Definition of done

Every required automated check passes on `bb4d6f9`. All three r1 findings are resolved with red→green or passing evidence. The required manual signoffs (AC-8.6, AC-9.1 VPS, `hidden-postings-board:534`) remain pending. This gate changed no product or test code; its only commit is this report. QA verification is not merge or deployment authorization.

## Cost

Mode: reporting only. Estimate: see the run's shared feature estimate. Actual cost unavailable: this session has no token or price telemetry.

## TL;DR for downstream agents

Candidate `bb4d6f9`, tree `38be562`. This report's commit adds only this file.

- **Passes:**
  - Static checks.
  - Unit tests: api 3938, web 2295, contracts 730.
  - All 88 integration files (2320 tests).
  - The real api and worker HTTP journey with no key: 52 + 3 + 5 assertions.
  - The daily summary through the real sender and SMTP. It lists only the visible Application failure and no evaluation failures.
  - A clean merge with `origin/main` `c01f56b`, whose golden and guard tests pass.
- **Rechecks:** Q3-2 resolved (red on the pre-fix repository, green on the candidate). Q3-1 and Q3-3 resolved (Gherkin r6 matches the product, and the tests pass).
- **Open:** manual AC-8.6, AC-9.1 VPS and `hidden-postings-board:534`.
- **Next (controller-owned):** Security candidate review and fresh independent code review on `bb4d6f9`. `VERIFIED` needs those verdicts, plus the manual signoffs or an explicit controller decision on them.
