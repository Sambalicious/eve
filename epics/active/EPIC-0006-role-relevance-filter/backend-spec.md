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
