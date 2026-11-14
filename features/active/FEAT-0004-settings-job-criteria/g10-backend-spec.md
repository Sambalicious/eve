# G10 backend spec: SEC-014, automatic submission re-checks Ranked under the Job criteria lock

Run g10, branch `fix/sec-014-claim-recheck`, base `origin/main` eb6fe90. Mode: bug repair. Authority: DECISIONS.md "Answers 2026-10-22T16:40Z", SEC-014 "fix now"; prd.r3 AC 5.8 ("a queued Application … is dropped before submission"); O6 (samples are not refused).

## Problem

`SubmissionService.submit()` read `job_posting.status` with no lock, then waited on the browser lease (`BrowserMutex.withLock`). That wait can take minutes. It then opened the page and planned the answers, and only after that called `claim()`. `claim()` re-checked pause, gate, duplicates, company and cap under locks, but not the posting status. A criteria save that skipped the posting during that window did not stop an irreversible submission.

## Change

One transaction shape, used at two points of the automatic path:

1. `applyTransactionTimeouts(trx, CLAIM_TIMEOUTS)`: 5 s lock, 10 s statement, the same pair as `CREATE_TIMEOUTS` and `PREPARE_TIMEOUTS`. The lock bound is shorter than the statement bound, so the #19 guard holds and a wait behind a save ends with `55P03`, not `57014`.
2. `select version from job_criteria for share`. This follows the architecture.r1 lock order (criteria first, before any posting or Application row), the same order the save, the evaluator and `createIfRanked` (#23) use.
3. Then `application FOR UPDATE`, then read `job_posting.status` through the join. If it is not `ranked`, run `dropQueued` in the same transaction: `submission_state = not_submitted`, `queued_for_wat_day = null`, event `queued_posting_dropped`. The refusal is `posting_closed`. This is the existing pre-submission drop.

The two points:

- **Before any page opens** (`SubmissionRepository.dropQueuedUnlessRanked`, called first in `attempt()`, after the lease is held): this covers the lease wait. If the posting was skipped, the attempt reserves no browser cost and opens no page.
- **Inside `claim()`**, for `kind === "automatic"` only: this covers the time the page is open, while the form is read and planned. `claim()` returns `{ refused: "posting_closed" }` after it has already dropped the Application. `attempt()` returns that refusal without calling `refuse()`, so no `claim_refused_*` event is logged. The page was already open, but nothing has been filled or clicked.

The brief asked for the check inside `claim()` and for no page to be opened. `claim()` runs after `session.open`, so a check in `claim()` alone could not meet "no page opened". The pre-open check is the smallest addition that meets it. It is the same transaction, and both points must hold. The unlocked early check in `submit()` stays as it was: it saves waiting on the lease for a posting that is already closed.

`ClaimRefusal` gains `posting_closed`. `SubmitOutcome` already had it, so `SampleSubmissionRunner`, the worker and the HTTP contract are unchanged.

### Samples (O6)

Sample submission goes through the worker: `SampleSubmissionRunner.run` calls `submit(id, "sample")`, then `attempt()`, then `claim(id, "sample")`. Both new checks are guarded by `kind === "automatic"`. A sample's claim takes no criteria lock and reads no status, so its behaviour on main is unchanged. A test pins this: the sample submits while a save that skipped its posting still holds `job_criteria FOR UPDATE`, uncommitted. If the sample claim waited on the lock, that test would hang.

### Locks and deadlocks

| Transaction | Order |
|---|---|
| Automatic pre-open check | `job_criteria FOR SHARE` → `application FOR UPDATE` → posting read → `application` update |
| Automatic claim | `job_criteria FOR SHARE` → `application FOR UPDATE` → `control_state`/`activation_state` share → company advisory xact lock → `submission_day FOR UPDATE` |
| Sample claim | unchanged (no `job_criteria`) |

No transaction takes `application`, `activation_state`, `control_state` or the company lock and then waits on `job_criteria`. The save locks only `job_criteria`, `job_posting` and `match_evidence`. Prepare takes `activation_state FOR UPDATE` and then `job_criteria FOR SHARE`. The claim takes `activation_state` only after `job_criteria`. A share lock on `activation_state` waiting behind prepare's `FOR UPDATE` cannot form a cycle, because prepare's `job_criteria FOR SHARE` does not conflict with the claim's `FOR SHARE`. The browser lease is a session advisory lock, taken before both transactions. No transaction holds a row lock while it waits for the lease.

### Lock timeout handling

A wait behind a save for more than 5 s throws `55P03` from the pre-open check or from `claim()`. Both are inside `attempt()` before `attemptId` is set, so the existing catch rethrows the error, as for any other claim database error. Nothing is claimed and the Application stays `queued`. In the pre-open case no page is opened. In both cases the browser reservation is settled or released as before. The daily run's job fails and the next run retries. A sample error leads to `returnSampleToReview`, but samples never take this lock.

## API contract

Unchanged. No endpoint, no migration and no contract package change.

## Implementation and tests

| File | Change |
|---|---|
| `apps/api/src/submission/submission.repository.ts` | `CLAIM_TIMEOUTS`; `ClaimRefusal` adds `posting_closed`; `claim()` takes the criteria share lock and re-checks for automatic claims; `dropQueuedUnlessRanked`, the private `shareCriteria` and `dropUnlessRanked`; `dropQueued` accepts a transaction |
| `apps/api/src/submission/submission.service.ts` | Pre-open check in `attempt()`; `posting_closed` from the claim returns without `refuse()` |
| `apps/api/src/db/transaction-timeouts.spec.ts` | `CLAIM_TIMEOUTS` in the hierarchy guard, pinned to 5 s / 10 s |
| `apps/api/test/submission.int-spec.ts` | New block "SEC-014 (AC 5.8)", 7 tests against real Postgres; held saves are real `FOR UPDATE` transactions; the lease wait is a real advisory lock held from a second pool |

Integration tests (no mocks of first-party code; the fake ATS form stands in for the browser):

1. A held save skips the posting while `submit` waits on the browser lease → after the lease is released, the check waits for the save; `posting_closed`, `forms.opened = 0`, `not_submitted`, events `[queued_posting_dropped]`.
2. A save that keeps the posting Ranked (PUT 60) during the lease wait → `confirmed`, one click.
3. A save commits a skip while the page is open (`onOpen`) → the claim drops it: `posting_closed`, nothing filled or clicked, one drop event.
4. A direct `claim()` behind a held skipping save waits (unsettled after 300 ms), then `{ refused: "posting_closed" }` and the drop.
5. A direct `claim()` behind a save held past 5 s → rejects with `55P03`; still `queued`.
6. `submit()` behind a save held past 5 s → rejects with `55P03`; no page, still `queued`.
7. O6: an approved sample, with a skipping save holding the lock uncommitted during the lease wait → `confirmed`, no drop event.

## Verification evidence

Author: g10 backend engineer. Candidate: 56eca9f (base eb6fe90). File sha256 prefixes at commit: repository `d9b1248fac142973`, service `106e845764520a53`, int-spec `ee19f79e96a69551`, timeouts spec `0261e5d69293465e`. macOS, Docker Testcontainers Postgres. Host load 12 to 54 during runs.

| Check | Command (dir) | Time (UTC+1 local) | Exit | Result |
|---|---|---|---|---|
| Red: new tests before the fix | `pnpm exec vitest run --project integration test/submission.int-spec.ts -t "SEC-014"` (apps/api) | 17:56 | 1 | 6 failed, 1 passed (test 2, which is already true on main) |
| Green: same tests after the fix | same | 18:07 | 0 | 7 passed |
| Contracts build + test | `pnpm --filter @eve/contracts build && pnpm --filter @eve/contracts test` (root) | 18:08 | 0 | 10 files, 463 passed |
| api typecheck | `pnpm typecheck` (apps/api) | 18:09 | 0 | clean |
| Unit | `pnpm test:unit` (apps/api) | 18:10 | 1 | 3127 passed, 1 failed: `resume-text.spec.ts` memory-cap test got `timeout` instead of `memory_limit` |
| Unit rerun of that file | `pnpm exec vitest run --project unit src/career-profile/resume-text.spec.ts` | 18:12 | 0 | 16 passed |
| Integration (full) | `pnpm test:int` (apps/api) | 18:12 to 18:15 | 0 | 39 files, 1203 passed |
| Unit (second full run) | `pnpm test:unit` (apps/api) | 18:16 | 1 | 3126 passed, 2 failed, both in `resume-text.spec.ts` (SEC-201 child-process memory cap); load average 54 |
| Lint | `pnpm lint --force` (root) | 18:11 | 0 | 3 tasks successful |

The `resume-text.spec.ts` failures are in a file this change does not touch. They time a child process against a memory cap, the file passes 16/16 when run alone, and they failed only while the load average was 47 to 54. Logs: `/tmp/g10-*.log` (local, not committed). This report is author evidence only. QA and an independent code review still need to verify the candidate.

## Known risks and trade-offs

- Every automatic attempt takes two short criteria share locks. A save waits for at most these two transactions, each a few milliseconds.
- If a save holds the criteria row for more than 5 s, the attempt fails with a 500-class error, and the daily run stops on that job until its next run. That is the same failure mode as SEC-015 for create and prepare. A retry-once, like `recordEvaluation`, is a possible follow-up.
- A skip that commits after the claim, while the form is filled and verified, is not caught. AC 5.8 is met at the claim, which is the commit point for the submission. Re-checking at `markSubmitting` would need another lock while the browser is live, and it was not asked for.
- O6 samples still submit after a skip, by decision. G9 adds the review-card warning.

## Blockers

None.

## TL;DR

An automatic submission now takes `job_criteria FOR SHARE` (5 s lock, 10 s statement) and re-checks `ranked` twice: once after the browser lease and before any page opens, and once inside `claim()`. If the posting is no longer ranked, the queued Application is dropped as `posting_closed` with a `queued_posting_dropped` event. Samples are unchanged (O6), and a test pins that. A lock timeout surfaces as `55P03` and leaves the Application queued. The contract is unchanged. Checks: contracts 463, typecheck clean, integration 1203/1203, lint clean. Unit had 3126 to 3127 of 3128 pass; the 1 to 2 failures were in the untouched `resume-text.spec.ts`, which fails under load and passes alone.
