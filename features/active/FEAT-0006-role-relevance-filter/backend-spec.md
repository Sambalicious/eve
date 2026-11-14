# EPIC-0006 Backend implementation

## TL;DR

The backend implements the `api-contract.r1.md` backend on branch `epic-0006/be`:

- `packages/contracts` v1.18.0.
- Migration `0020-role-relevance` and its schema marker.
- The 13-family classifier and the seniority marker.
- Strict posted-date parsing for each source, with a guarded backfill.
- One visibility rule, in SQL and in TypeScript, with an agreement test.
- Visible-only list, detail and paste responses, with `hiddenCounts`, `recheckableCount`, `targetRoleFamilies` and `waitingReason`.
- Job criteria targets and seniority floor.
- `POST /v1/job-postings/check-again`.
- `409 posting_hidden` on the create and sample routes.
- An evaluator gate that runs before any spend.
- A worker check on the job's Candidate, and a visible-only `spend.tick`.

Tests make no live AI calls. Fast checks pass, except one unit test. That test also fails on this machine with the changes stashed, so the epic did not cause it (see Commands and results).

## What was built

### Contracts (`packages/contracts`, v1.18.0; single writer this run)

- `roleFamilySchema` has 13 keys in AC-1.2 order. New: `DEFAULT_TARGET_ROLE_FAMILIES` (the nine, frozen), `hiddenReasonSchema`, `postedDateKindSchema`, `seniorityFloorSchema`, `DEFAULT_SENIORITY_FLOOR`, `hiddenCountsSchema`, `waitingReasonSchema`, `JOB_POSTINGS_CHECK_AGAIN_PATH`, `checkAgainRequestSchema` (strict `{}`) and `checkAgainResponseSchema`.
- `jobPostingStatusSchema` gains `not_checked`. `JobPostingSummary` requires `postedAt`, `postedOn`, `postedDateKind`, `ageDays` and `hiddenReason`. `JobPostingsResponse` requires `hiddenCounts`, `recheckableCount`, `targetRoleFamilies` and `waitingReason`.
- The Job criteria request and response carry `targetRoleFamilies` (1 to 13 entries; the request transform returns catalog order) and `seniorityFloor`. `fieldErrors` gains the two fields and the problems `too_few_entries` and `unknown_entry`. `apiErrorCode` gains `posting_hidden`.
- Tests: `role-relevance.spec.ts`. The v1.12 and v1.13 spec rows that the contract supersedes were updated, not deleted.

### API (`apps/api`)

- **Classifier** (`discovery/rules/ranking.ts`): the AC-1.3 precedence, title-only `classifyTitle`, and `reconcileRoleFamily`, where only the duty rule can move a posting between lead and management. `TIER` gains the four last-tier families.
- **Seniority marker** (`discovery/rules/seniority.ts`): `entry`, `mid_plus` or `none`, from the title only. An untitled posting gets `null`.
- **Posted date** (`discovery/sources/posted-date.ts`): strict ISO, epoch and RFC 822 parsing with round-trip calendar checks. A date is undated before 2000-01-01 WAT and more than 24 h after the read moment. A date up to 24 h after the read moment is stored as the read moment. A date-only value means 00:00 WAT; a value with no offset is read as UTC. Parsing never throws; an out-of-range epoch is undated. Each reader passes its fields in AC-5.2 order:
  - Greenhouse: `first_published`, then `updated_at`.
  - Lever: `createdAt` (ms).
  - Ashby: `publishedAt`.
  - Himalayas: `pubDate` (s).
  - Remote OK: `date`, then `epoch`.
  - We Work Remotely: `pubDate`.
  - Remotive: `publication_date`.

  When a remote-board posting resolves through an ATS, the board's date is preferred.
- **Visibility** (`discovery/visibility.ts`): `hiddenReasonSql`, `visibleSql` and the TypeScript `hiddenReason` share one ordered rule. The context comes from the Candidate's `job_criteria` row, and FOR SHARE is optional. WAT dates come from `watDate`, `ageDays` and `startOfWatDay`. Every value is bound; no `sql.raw` or `sql.lit` touches criteria values. A missing criteria row throws.
- **Migration `0020-role-relevance`**: adds the columns and checks, adds `not_checked` (it looks up the inline 0019 check and requires exactly one), and sets the criteria defaults. It reclassifies families with a frozen classifier: only the Operator's core items, and only lead to management. It writes the markers, then logs one JSON line `{ familiesBefore, familiesAfter, hidden: [{ candidateId, hidden }] }` and records the marker last. `down` exists for development only. `0020-frozen.spec.ts` keeps the frozen copies equal to the live functions over more than 1,000 strings.
- **Store** (`DiscoveryRepository.storeOnce`): a new row gets its store-time family, marker and bounded date. A new row that is hidden for the Candidate starts `not_checked`. When an undated row is rediscovered with a date, the date is backfilled once and never overwritten. The backfill claims only this Candidate's `not_checked` row, and only when the row is now visible.
- **List** (`DiscoveryRepository.listPage`): one transaction runs the page, the count, a single aggregate pass (hidden counts by first reason, visible waiting, recheckable and empty-state inputs) and the Operator check for `waitingReason`. Ranks count visible ranked rows only.
- **Detail and paste**: return `hiddenReason`. Rank is `null` when the posting is hidden. `evaluationFailure` is non-null only for `evaluation_failed`.
- **Job criteria**: GET and PUT carry targets and floor. When the minimum and both lists are unchanged, the save skips the re-decision and only restamps the Match evidence version (AC-4.2).
- **Check again**: strict body. In one transaction it takes the criteria row FOR SHARE, claims rows with `UPDATE … RETURNING`, and runs `EvaluationQueue.enqueue` (pg-boss `insert` with `fromKysely(trx)`). A non-Operator's rows move to `waiting_to_be_checked` and no job is queued.
- **Evaluator** (`PostingEvaluator.evaluate`): in order:
  1. Takes a per-(Candidate, posting) session advisory lock (TM-04).
  2. Applies `evaluationAllowed` (D13, TM-05): a non-Operator's `checking` row goes to waiting.
  3. Runs the visibility gate before the cost-pause check. A hidden posting returns `"hidden"`, its row goes back as AC-7.1 describes, and nothing is reserved.
- **Worker**: `evaluate.posting` takes `{ postingId, candidateId? }`. Before the evaluator, the worker drops a job whose posting or Candidate ID is malformed, whose Candidate is unknown, revoked or deleting, or whose Candidate is not the Operator (TM-01). The drop logs one line with IDs only. `spend.tick` releases only visible waiting rows.
- **`409 posting_hidden`**: `POST /v1/applications` checks in this order: not held (404), hidden (409, even when an Application exists), then not ranked (409 `application_not_eligible`). `POST /v1/applications/:id/sample` checks: Application not held (404), then hidden (409). The message is the copy-deck row `api.error.posting_hidden`. Visibility is also required by the submission claim, `markSubmitting`, the queue drop and sample selection.
- **Daily summary**: the skipped list includes only postings visible to the Operator. No new line.
- **Cross-Candidate registry**: adds `POST /v1/job-postings/check-again`.

## AC and Gherkin mapping (backend rows)

| AC | Where | Tests |
|---|---|---|
| 1.1–1.4, 1.8 | `ranking.ts`, `storeOnce`, `0020` | `role-family-catalog.spec.ts`, `role-family.spec.ts`, `0020-frozen.spec.ts`, owner golden |
| 1.5, 1.6, 1.9, 2.1 | contracts, Job criteria repository/service | `role-relevance.spec.ts`, `role-relevance-criteria.int-spec.ts` |
| 1.7, 2.2–2.4, 3.1–3.4, 5.5, 6.1, 6.2, 6.6 | `visibility.ts`, `listPage`, summaries | `visibility.spec.ts`, `visibility-agreement.int-spec.ts`, `role-relevance-board.int-spec.ts` |
| 3.7 | cursor binding unchanged; `TIER_HASH` changes | `posting-cursor.spec.ts`, `postings-paging.int-spec.ts` |
| 3.8, 5.7 | detail, paste | `role-relevance-board.int-spec.ts` |
| 3.9 | documents/submission/sample repositories | `role-relevance-board.int-spec.ts` (409, 404 first) |
| 3.10 | `dailySummaryFacts` | `notifications.int-spec.ts` |
| 4.1, 4.2 | criteria save | `role-relevance-criteria.int-spec.ts`, board spec |
| 4.3, 5.6, 5.8 | `storeOnce` backfill | board spec "store-time facts" |
| 5.1–5.4 | readers, `posted-date.ts` | `posted-date.spec.ts` (81), `board-readers.spec.ts` |
| 7.1 | evaluator gate | board spec "evaluator gate" |
| 7.3–7.5 | Check again | board spec, `cross-candidate.int-spec.ts` |
| 7.4 | `spend.tick` | `discovery-worker.int-spec.ts` |
| 8.1–8.5 | migration 0020 | `role-relevance-migration.int-spec.ts` (6) |
| 9.1 | list and save timing | `role-relevance-perf.int-spec.ts` |
| TM-01, TM-04, TM-05, CHK-17..22, CHK-24, CHK-25, CHK-33, CHK-38 | worker, evaluator, parsers, visibility | worker spec, board spec, `posted-date.spec.ts` |

## Commands and results (final, at the handoff commit)

| Command (in the worktree) | Result |
|---|---|
| `pnpm --filter @eve/contracts exec vitest run` | 13 files, 730 passed |
| `pnpm --filter @eve/contracts typecheck`, `lint` | pass |
| `pnpm --filter @eve/api typecheck` | pass |
| `pnpm --filter @eve/api lint` | pass |
| `pnpm --filter @eve/api test:unit` | 3907 passed, 1 failed: `resume-text.spec.ts` heap_limit. It times out at 30 s on this machine and also fails with all EPIC-0006 changes stashed. |
| `pnpm --filter @eve/api test:int` | 80 files, 1889 passed |

## Test changes made by design

These changes follow architecture.r1 "Migration interplay" and the contract's list of tests that break by design:

- `0011-frozen.spec.ts` RF-33 now compares 0011 with a captured snapshot of its own outputs. The snapshot was taken while 0011 still matched the slice 8 classifier.
- `0018-owner-preferences.spec.ts` reads a frozen catalog of nine families.
- The EPIC-0002 chain tests (`multi-candidate-migration`, `qa-migration-seed`) migrate only through 0019. Tests that name the latest migration now name 0020.
- The owner-regression golden was re-captured in its own commit: five titles move to new families, and the ranking is unchanged.
- The job-postings-page golden was re-captured in its own commit: off-target skips are hidden and fixtures are dated.
- Pre-epic fixtures are visible by default. `support/candidate-posting.ts` `visibleByDefault` dates each row at discovery, folds the title, sets the marker and sets the store-time family.
- ATS MSW fixtures send a date. The edit was made by `scripts/epic-0006/ats-fixture-dates-codemod.py`.
- Job criteria PUT bodies carry the two required fields. The edit was made by `scripts/epic-0006/criteria-body-codemod.py`.
- Slice 8 order specs target all 13 families with `all_levels`.

## Known gaps and notes

- **QA alignment.** The migration log keys are `familiesBefore` and `familiesAfter`, as QA expects. The perf test uses QA's 300 ms list p95, measured locally on Testcontainers; the VPS figure is QA's.
- **Gate read.** The evaluator gate reads criteria without FOR SHARE. FOR SHARE blocked the gate behind an in-progress save and broke the EPIC-0004 CR-04 verdict-lock test. The verdict transaction keeps its FOR SHARE. AC-7.1 lets an in-flight call record its verdict, so a save that starts after the gate cannot cause a wrong spend.
- **Advisory lock.** The TM-04 lock holds one pool connection for the length of an evaluation. The worker evaluates jobs one at a time, and the api runs paste evaluations in the background. The pool has 10 connections. A key collision only serialises two unrelated evaluations.
- **Defensive drop.** The worker drops a job for a revoked or deleting Operator. The contract names only unknown Candidates. Threat model TM-01 asked for this drop, and it applies the D13 rule only.
- **Live DB.** The live DB (eve-postgres-1) was not touched. Migration 0020 runs at deploy (AC-8.6).

## Blockers

None for the backend. Contract defects found: none. The implementation follows `api-contract.r1.md` as written.

Cost: reporting_only. Estimate unavailable. Actual cost unavailable for this Backend session.

## Repair wave 1 (Q-5)

Finding Q-5 (`.runs/epic-0006/findings/Q-5.md`): `origin/main` moved to `c01f56b` (EPIC-0002 A0 gap, PR #39). That commit added the guarded snapshot `owner-criteria-regression.snap.json`. With this branch merged in, the 13-family classifier changes five of its role families.

### What changed

- `08037ca`: merge of `origin/main` (`c01f56b`) into `epic-0006/be`. No conflicts. The merge adds the A0-gap golden builders, specs and snapshots, the Stack posts golden, and two more entries in `GOLDEN_SNAPSHOTS`.
- `152d023`: snapshot-only commit. It re-captures `apps/api/src/discovery/rules/__golden__/owner-criteria-regression.snap.json` with `UPDATE_GOLDEN=1`. The commit body gives the reason and each changed row, as the `snapshot-guard.ts` rule requires: the commit touches only the snapshot, and its message has a body.
- No product code, contract or `*.epic-0006.*` test file changed.

### Changed snapshot rows (`underCriteriaSet2`, `roleFamily` only)

| Fixture | Title | Old family | New family | Spec row |
|---|---|---|---|---|
| golden-36 | Data Analyst | other | data_ml | Classifier output for a title the pre-filter skips (see note) |
| golden-48 | Platform Engineer | devops_platform | platform_engineering | AC-1.1 example; role-family-catalog "devops_platform no longer holds platform engineering titles" |
| golden-50 | Machine Learning Engineer | other | data_ml | AC-1.1 example; catalog AC-1.1 examples table |
| golden-54 | Customer Engineer | other | solutions_customer | Classifier output for a title the pre-filter skips (see note) |
| golden-55 | Solutions Engineer | other | solutions_customer | Classifier output for a title the pre-filter skips (see note) |

`technologyPostingsUnderOwnerCriteria`: no change. Ranked order: unchanged in both parts. The old families (`other`, `devops_platform`) and the new ones are all in the last ranking tier (AC-1.4). Coverage, origin, discovery time and id still decide the order.

Note on golden-36, -54 and -55: the golden harness calls `assessPosting` directly, which runs `classifyRoleFamily` without the pre-filter. In production, `isSoftwareTitle` skips "Data Analyst" (no software word), "Customer Engineer" and "Solutions Engineer" (`NON_SOFTWARE_ENGINEER_TITLE`, slice 8S.1). `discovery.repository.ts:640` stores those titles with `role_family = null`, and they stay `skipped` / `not_software_role` (P17, AC-1.7). The gherkin r5 note on the "pre-filter skips" outline allows this: "Calling the classifier function directly may still return a family; only the stored fact is asserted here." The sibling `owner-regression.snap.json` already records the same five families (its `preFilter` field shows `not_software_role` for these three), re-captured in `cdd6102`. No row contradicts AC-1.3 or role-family-catalog r5, so this is not a code defect.

### Migration numbering

`src/db/migrations` after the merge: `0001` to `0020`, one migration per number. `0020-role-relevance.ts` is the only `0020` migration. The other files that share a number are specs or seeds: `0004-discovery.seed.ts`, `0011-frozen.spec.ts`, `0018-owner-preferences.spec.ts` and `0020-frozen.spec.ts`. `c01f56b` adds no migration.

### P16 and P17: no product change

- **P16**: `startingState` (`pre-filters.ts:127`) returns the stored pre-filter skip first, then `skipped` / `unsupported_application_system` for a manual-apply posting, and checks `hidden` only after both. So an undated remote-board posting that is not resolved through an ATS keeps `unsupported_application_system`, and `not_checked` applies only to a posting that would otherwise start as `checking`. The code matches prd.r3 AC-4.3 and AC-7.10.
- **P17**: `isSoftwareTitle` is unchanged from `main` (`git diff c01f56b HEAD -- pre-filters.ts` touches only `StartingState` and `startingState`). `storeShared` sets `role_family` only when `prefilterSkip === null` (`discovery.repository.ts:640`). The code matches prd.r3 AC-1.1, AC-1.3 and AC-1.7.

### Fast checks (HEAD `152d023`, `apps/api`, macOS, 2026-10-24)

| Check | Command | Result |
|---|---|---|
| Typecheck | `pnpm typecheck` | exit 0 |
| Lint | `pnpm lint` | exit 0 |
| Unit | `pnpm test:unit` (run in parallel with typecheck and lint) | exit 1: 4 failed, 3934 passed (99 files) |
| Unit rerun | `npx vitest run --project unit` on the 4 failing files plus `src/discovery/rules/__golden__` | 1 failed, 259 passed. The two CPU-time budgets (504 ms over 500, 1026 ms over 1000) and the `snapshot-guard` 5 s git-log timeout pass when run alone, so they were load effects. |
| Pre-existing unit failure | `resume-text.spec.ts` "heap_limit" | Fails on a clean `origin/main` worktree too (`timeout` instead of `heap_limit`, 30 s). This branch does not touch `career-profile/`. It is the same environmental failure recorded above. |
| Golden and snapshot specs | `src/discovery/rules/__golden__`, `test/__golden__/snapshot-guard.spec.ts` | pass, including "every commit on this branch that changed a snapshot keeps the rule" |
| Targeted integration | `npx vitest run --project integration --maxWorkers=4` on 12 discovery and migration specs plus `test/__golden__/` | exit 0: 14 files, 222 tests passed |
| Full integration | `npx vitest run --project integration --maxWorkers=4` (12:52 to 12:55 UTC) | exit 1: 6 files failed, 80 passed. 83 tests failed, 2194 passed, 6 skipped. All 83 failures are in the six QA-owned `*.epic-0006.int-spec.ts` files: 62 job-postings-visibility, 15 ingestion-and-evaluation, 3 role-relevance-migration, 2 check-again-and-criteria, 1 classifier-and-seniority, plus the performance file. That is the same count and the same files as the QA gate's Q-1 to Q-4 baseline (test-plan.md). The merge added no integration failure. |

Logs: `/tmp/q5-unit.log`, `/tmp/q5-int-targeted.log`, `/tmp/q5-int-full.log` (local, not committed). Integration used Testcontainers. The `eve-*` containers and the live DB were not touched.

### Blockers

None for the backend. The open `*.epic-0006.*` failures belong to QA (Q-1 to Q-4) and are being fixed in a parallel QA session.

Cost: reporting_only. Estimate unavailable. Actual cost unavailable for this repair session.

## Repair wave 1 (Q3-2)

Finding Q3-2 (`.runs/epic-0006/findings/Q3-2.md`, QA gate r1 `test-plan.r1.md`): `api-contract.r1.md` "Other" requires both the skipped list and the failure list of `NotificationRepository.dailySummaryFacts` to hold only postings visible for the Operator (AC-3.10). Only the skipped list was filtered. The failures query listed an Application in `documents_failed` on a hidden posting.

### Change

- `apps/api/src/notification/notification.repository.ts`: the failures query now applies `visibleSql("job_posting", ctx)`, the shared SQL predicate from `discovery/visibility.ts`. It uses the same `visibilityContext` as the skipped list, evaluated at the last instant of the summary's WAT day. I moved the context lookup above the failures query so both lists share it. Nothing else changed: no new line, no new field, and no change to the email template or the contract (P18). The failure list still holds only `documents_blocked` and `documents_failed`.
- `apps/api/test/notifications.int-spec.ts`: a backend-owned regression test, "EPIC-0006 (AC-3.10): the failure list leaves out Application failures on postings hidden for the Operator; no new line". It follows `hidden-postings-applications-and-links.feature:207` (r6) and the QA probe. It uses a `documents_failed` Application on an off-target `solutions_customer` posting (Globex) and a `documents_blocked` Application on a visible posting (Hooli). The failure list must be `["Hooli"]`. A control step adds `solutions_customer` to the targets, after which the list is `["Globex", "Hooli"]`, so visibility alone made the difference. A `finally` restores the targets. No `*.epic-0006.*` file changed.

### Red to green (`apps/api`, real Postgres via Testcontainers)

| Step | Command | Result |
|---|---|---|
| Red, before the fix | `npx vitest run --project integration test/notifications.int-spec.ts -t "failure list leaves out"` | exit 1: `expected [ 'Globex', 'Hooli' ] to deeply equal [ 'Hooli' ]` |
| Green, with the fix | same | exit 0: 1 passed |
| Red again: final test, fix stashed | same, with `git stash` on `notification.repository.ts` | exit 1: same assertion |

### Fast checks (2026-10-24, base `233697f` plus this change)

| Check | Result |
|---|---|
| `pnpm typecheck` | exit 0 |
| `pnpm lint` | exit 0 |
| `pnpm test:unit` | exit 0: 99 files, 3938 tests passed |
| Integration (`--maxWorkers=4`): `notifications`, `notifications-isolation`, `notification-migration`, `retention`, `retention-isolation`, and all seven `*.epic-0006.int-spec.ts` files | exit 0: 12 files, 537 tests passed (16:55 to 16:56 UTC) |

Logs: `/tmp/q32-red.log`, `/tmp/q32-green.log`, `/tmp/q32-red2.log`, `/tmp/q32-unit.log`, `/tmp/q32-int.log` (local). The `eve-*` containers and the live DB were not touched.

### Blockers

None.

Cost: reporting_only. Estimate unavailable. Actual cost unavailable for this repair session.

## Repair wave 2 (CR-1, SEC-601)

Base: `601acd6` (candidate `bb4d6f9` plus the QA, code-review and security reports). Both findings are High. No contract change and no migration. No `*.epic-0006.*` file changed.

### CR-1: AC-1.8 reconcile at evaluation

Finding (`code-review.md`, `findings/CR-1.md`): `recordEvaluation` wrote `classifyRoleFamily(title, duties)` straight to the shared `job_posting.role_family`. `reconcileRoleFamily` had no production caller.

Fix (`discovery.repository.ts`, `recordEvaluationOnce`): in the verdict transaction, before the shared update, read the stored family with `SELECT ... FOR UPDATE` and write `reconcileRoleFamily(stored, evaluated)`.
- **Race:** the row lock is the one the existing `UPDATE job_posting` took, now taken one statement earlier in the same transaction, so the lock order is unchanged. Two evaluations of one posting for different Candidates serialise on it, and the second reconciles against the first one's result.
- **Values:** a stored value outside the catalog parses to null and takes the evaluated family. That shape cannot occur after `0020`, which maps every row to a catalog key.
- **Types:** `EvaluationRecord.roleFamily` is now `RoleFamilyValue`, not `string`.

Regression test (new, backend-owned): `apps/api/test/evaluation-role-family.int-spec.ts`. It runs through `PostingEvaluator` with real Postgres and the fake Anthropic endpoint.

| Case | Before the fix | After the fix |
|---|---|---|
| "Senior Frontend Engineer" (senior_frontend) with management-only duties keeps its family | **fail**: `people_management` | pass |
| "Senior Backend Engineer" (backend), same duties | **fail**: `people_management` | pass |
| "Senior Software Engineer" (software_engineering), same duties | **fail**: `people_management` | pass |
| "Engineering Lead" stored technical_lead with management duties → people_management | pass (control) | pass |
| "Engineering Lead" stored people_management with hands-on duties → technical_lead | pass (control) | pass |
| untitled (stored null) takes the evaluated family | pass (control) | pass |

Red: `npx vitest run --project integration test/evaluation-role-family.int-spec.ts`, exit 1, 3 failed and 3 passed (`/tmp/cr1-red.log`). Green: exit 0, 6 passed (`/tmp/cr1-green.log`).

### SEC-601: api pool deadlock from the TM-04 session lock

Finding (`security-review.md`, `findings/SEC-601.md`): each evaluation held one of the 10 pooled connections for `pg_try_advisory_lock`, and its body needed a second. With 10 or more overlapping evaluations every connection was a lock holder waiting for another, and pg-pool waited forever. The api hung, `/v1/health` included.

Fix, in two parts:
1. **Bounded evaluation concurrency per process** (`posting-evaluator.ts`, new `shared/semaphore.ts`). `PostingEvaluator.evaluate` takes one of `EVALUATION_SLOTS = 4` slots before it takes the TM-04 lock. A waiter holds no connection. Each running evaluation holds at most 2 connections (the lock, plus one short transaction at a time: the ledger reserve, the call rows and the settle are sequential, never nested). So evaluations use at most 8 of 10, and at least 2 always remain for requests, sessions and `/v1/health`. The worker already runs `evaluate.posting` one at a time, so the bound only changes the api's background paste evaluations.
2. **Pool wait timeout** (`create-database.ts`, `database.module.ts`). The api and worker pools set `connectionTimeoutMillis: POOL_CONNECTION_TIMEOUT_MS` (10 s). If anything else ever starves the pool, the waiting query fails with an error instead of hanging. The paste evaluation catch marks the posting `provider_error`, which Check again can retry, and the process stays up. `migrate` and role provisioning keep pg's default: no options, no timeout.

Why not move the lock into the transaction (`pg_try_advisory_xact_lock`)? The evaluation is not one transaction. It is several short ones: the gate, the claim, the ledger reserve in shared scope, the model call of up to 60 s, the settle, and the verdict under `FOR SHARE` criteria. A transaction-scoped lock would either be released after the first step, which gives no exclusivity, or need one transaction held open idle across the model call, which still holds a connection per evaluation, keeps locks open for up to 60 s, and changes the CR-04 verdict-lock timing. A claim-token column would remove the held connection, but it needs a migration and changes the evaluator's claim protocol. That is too large for a bounded repair, and the security review lists the semaphore and the pool timeout as acceptable alternatives. TM-04 is unchanged: same key, same session lock, database-wide across api and worker.

Trade-off: a fifth concurrent paste evaluation waits for a slot. Its row shows `checking` meanwhile, and the paste response is unaffected. With 60 s model calls, a burst of 12 pastes finishes in about 3 call rounds, not one. `SEC-602` (no paste rate limit) is still open as accepted risk.

Regression test (new, backend-owned): `apps/api/test/evaluation-concurrency.int-spec.ts`. It uses the default api config: the 5 s statement timeout and the api pool.

| Case | Before the fix | After the fix |
|---|---|---|
| 12 concurrent `PostingEvaluator.evaluate` (hidden postings, no model call) finish within 15 s; `/v1/health` then 200 | **fail**: "12 concurrent evaluations did not finish within 15000 ms"; the `afterAll` hook then timed out at 120 s (pool deadlocked) | pass |
| TM-04 / CHK-11: a second evaluation of the same posting while the first holds its model call → `not_claimed`; 1 model request, 1 `ai` reservation | pass when run alone on the old code (control); failed in the full red run only because the earlier case had deadlocked the pool | pass |
| 12 parallel `POST /v1/job-postings/links` (new Lever links) return 201 with `/v1/health` answering 200 meanwhile; all 12 evaluate to `ranked` with 12 model requests | **fail**: "GET /v1/health did not finish within 15000 ms" | pass |

Red, with only the product fix stashed (`posting-evaluator.ts`, `create-database.ts`, `database.module.ts`): exit 1, 3 failed, and the hook timed out (`/tmp/sec601-red.log`, `/tmp/sec601-red2.log`). CHK-11 alone on the old code: exit 0 (`/tmp/chk11-old.log`). Green: exit 0, 3 passed, 5.5 s for the file (`/tmp/sec601-green.log`). `src/shared/semaphore.spec.ts` (unit): 3 passed.

### Fast checks (HEAD before commit = `601acd6` plus this change; `apps/api`; 2026-10-24)

| Check | Result |
|---|---|
| `pnpm typecheck` | exit 0 |
| `pnpm lint` | exit 0 |
| `pnpm test:unit` | exit 1: 1 failed, 3940 passed (100 files). The failure is `snapshot-guard.spec.ts` "every commit on this branch…" with a 5 s timeout on `git log`, under load. Alone: 8 passed. Same load effect as in Q-5. |
| `pnpm test:int`, via `npx vitest run --project integration --maxWorkers=4` (20:11 to 20:15 UTC) | exit 0: 90 files, 2329 tests passed. This includes the two new specs, all `*.epic-0006.int-spec.ts`, `criteria-evaluation` (CR-04 verdict lock), `discovery-worker` (TM-01) and `role-relevance-board` (TM-05, CHK-38). |

Logs: `/tmp/w2-tc.log`, `/tmp/w2-lint.log`, `/tmp/w2-unit.log`, `/tmp/w2-int.log` (local). Testcontainers only. The `eve-*` containers and the live DB were not touched.

### Blockers

None. Security should re-verify CHK-11 and SEC-601 on the new candidate.

Cost: reporting_only. Estimate unavailable. Actual cost unavailable for this repair session.
