# H1 backend spec delta: SEC-017, re-check Ranked before the submit click

Run h1, branch `fix/sec-017-recheck-before-click`, base `origin/main` da99d2e. Authority: `.runs/overnight-2/DECISIONS.md` H1 (user-approved). Background: `.runs/g10/reports/security.md` SEC-017, `.runs/g10/reports/review.md`.

Mode: bounded bug repair. No API, contract or migration change.

## Problem

After `claim()` commits, the Application is `submit_claimed`. A Job criteria save never touches `application`, and nothing between the claim and `markSubmitting` read the posting status. So a save that skipped the posting while the form was being filled (or while the form agent, verification or evidence capture ran) did not stop the click. AC 5.8 says a queued Application is dropped before submission, and submission is the click.

## Behaviour

`SubmissionRepository.markSubmitting(applicationId, attemptId, kind, at)` now returns `"submitting" | "posting_closed" | "not_claimable"`.

Automatic attempts, in one transaction:

1. `applyTransactionTimeouts(CLAIM_TIMEOUTS)`: 5 s lock, 10 s statement (lock < statement, reused from the claim).
2. `job_criteria FOR SHARE` (architecture.r1 order: criteria first, the same as the claim and `dropQueuedUnlessRanked`; reuses `shareCriteria`).
3. `application FOR UPDATE`. If the attempt ID no longer matches or the state is not `submit_claimed`: `not_claimable`, as before.
4. Read `job_posting.status`. A missing posting reads as not ranked (fail-closed, as `dropUnlessRanked`).
5. Ranked: set `submitting` and `submit_clicked_at` (the point of no return), then click.
6. Not ranked (`dropClaimed`):
   - `submission_state = not_submitted`, refusal `posting_closed`.
   - Undo the claim as `releaseClaim` does: `attempt_id = null`, `submitted_wat_day = null`, `attempt_number - 1`, `queued_for_wat_day = null`.
   - Log `queued_posting_dropped`, the same event `dropQueued` logs. The daily summary's Dropped list reads that event, so this drop appears there the same as the queued drops.
   - No click. The service returns `{ result: "refused", refusal: "posting_closed" }`, and the existing `finally` closes the session and settles the browser reservation.

Samples: no lock, no timeouts, no status read. The same guarded update as before (O6).

### Daily cap slot

`automaticCount` counts automatic rows with `submitted_wat_day = day` in `submit_claimed`, `submitting` or `confirmed`. `submission_day` holds no counter. It is only the row the claim locks to serialise cap checks. Clearing `submitted_wat_day` and leaving `submit_claimed` frees the slot. This matches `releaseClaim` (pause) and `block`. Nothing in `submission_day` needs a decrement.

`attempt_number` is decremented because nothing was sent. `markNotSubmitted` uses `attempt_number < 2` to decide whether an Uncertain Submission gets one fresh attempt, so a drop must not use up that attempt. It matches `releaseClaim`.

### Evidence

The `evidence_pre_submit` event (the snapshot file names) is kept as the audit record. Nothing is deleted. `evidence_kind` and `evidence_text` on `application` are only written by `finish` after a click, so they stay null.

### Lock timeout (55P03) before the click

When the share lock waits past 5 s behind a save, the transaction throws 55P03 and writes nothing. The service then:

1. Calls `releaseClaim`: the Application goes back to `queued`, with `attempt_id` and `submitted_wat_day` cleared and `attempt_number` decremented. The slot is freed.
2. Rethrows the original 55P03, through the `attempt()` catch without a block (internal `LockTimeoutBeforeClick` wrapper). The `finally` settles the browser.

Why this state: it is the state a claim 55P03 leaves (still `queued`, nothing claimed; SEC-014 tests 5 and 6) and the state a pause before the click leaves. Nothing was sent, and the posting's status is unknown because the save had not committed. So the next daily run re-ranks the Application and re-checks it under the lock. Blocking it as `automation_incomplete` would ask the Candidate to act on a transient database wait. Dropping it would act on a decision that may never commit. The rethrow stops the daily run on that job, the same as a claim 55P03 (SEC-018, still open and non-blocking).

If `releaseClaim` itself fails, the row stays `submit_claimed`, and worker crash recovery (ADR 0005) turns it into Uncertain. It is never re-clicked.

## Lock order and deadlock check

The click transaction takes `job_criteria` S, then `application` X. That is the claim's prefix, and no transaction holds `application` while waiting on `job_criteria`. The save takes `job_criteria` X before `job_posting` and never locks `application`. This adds no cycle. The share lock is held for one row read and one update (milliseconds), not while the browser works.

A save that starts after this transaction commits sees `submitting` and is past the point of no return. That is the only defensible boundary, and it matches the security report.

## Changed files

| File | Change |
|---|---|
| `apps/api/src/submission/submission.repository.ts` | `markSubmitting` takes `kind` and does the locked re-check. New private `setSubmitting`, `dropClaimed` and `isRanked`. `dropUnlessRanked` now uses `isRanked`. |
| `apps/api/src/submission/submission.service.ts` | Maps `posting_closed` to a refusal with no click. The private `markSubmitting` wrapper releases the claim on 55P03 and rethrows. The `attempt()` catch passes the error through. |
| `apps/api/test/support/fake-ats-form.ts` | `onFill(ref)` hook, called after each fill or attach. |
| `apps/api/test/submission.int-spec.ts` | New describe block, `SEC-017 (AC 5.8)`, with 6 tests. |

## Tests (real Postgres via Testcontainers, the real api app, the fake ATS form)

| Requirement | Test |
|---|---|
| A skip committed during the fill: no click, `not_submitted`/`posting_closed`, slot freed, evidence kept | "a skip committed while the form is filled: no click, not_submitted, the cap slot freed, evidence kept, the browser settled". Asserts the row was `submit_claimed` during the fill, then: no clicks, `attempt_id`/`submitted_wat_day`/`submit_clicked_at` null, `attempt_number` 0, `countForDay` 0, events `["evidence_pre_submit", "queued_posting_dropped"]`, browser spend `settled`, no outbox row. |
| The click reads the save's committed decision, not the old status | "the click waits for a held skipping save and reads its committed decision". The save holds `job_criteria FOR UPDATE` uncommitted. The test polls `pg_locks` until the click waits, asserts no click and `submit_claimed`, then commits and expects `posting_closed`. |
| A save that keeps the posting Ranked lets the click proceed | "a save that keeps the posting Ranked while the form is filled lets the click proceed". A real `PUT /v1/job-criteria` during the fill, then `confirmed`, 1 click, `countForDay` 1. |
| The freed slot is usable the same day | "the freed slot is usable: …". Four confirmed today, one dropped before its click, then the count is 4 and the next automatic submission confirms as the fifth (count 5). |
| 55P03 is handled safely | "a click held behind a save past the 5 s lock_timeout throws 55P03 with no click: …". Rejects with code 55P03, no click, `queued`, the claim cleared, `countForDay` 0, evidence event kept, browser settled. |
| Samples unchanged (O6) | "O6: a sample is clicked even though a save skipped its posting while the form was filled, and its click never waits on the criteria lock". An uncommitted skipping save holds the lock through the click. The sample confirms and has no drop event. |

Mutation checks (each reverted after the run): the tests catch all three mutations.

| Mutation | Result |
|---|---|
| M1: no `job_criteria FOR SHARE` in `markSubmitting` | 2 failed |
| M2: keep `submitted_wat_day` on a drop | 2 failed |
| M3: no `releaseClaim` on 55P03 | 1 failed |

## Verification evidence

Candidate: `e3e73d7` (clean worktree for every run below). Host: macOS, load average 16 to 41 (shared machine). Author: h1 backend engineer. This is not independent QA or review.

| Check | Command (directory) | Timestamp (UTC) | Exit | Result | Log |
|---|---|---|---|---|---|
| Contracts build | `pnpm --filter @eve/contracts build` (repo root) | 2026-10-22T21:09:34Z | 0 | built | /tmp/h1-cbuild.log |
| Contracts tests | `pnpm --filter @eve/contracts test` (root) | 21:09Z | 0 | 463 passed | /tmp/h1-ctest.log |
| API typecheck | `pnpm --filter @eve/api typecheck` (root) | 21:09Z | 0 | clean | /tmp/h1-tc.log |
| API unit | `pnpm test:unit` (apps/api; the root has no `test:unit` script) | 21:10:13Z | 0 | 64 files, 3128 passed | /tmp/h1-unit.log |
| API integration | `pnpm test:int` (apps/api) | 21:11:06Z to 21:16:52Z | 1 | 1209 passed, 1 failed: PF-53 timing (95.8 ms vs a 73.1 ms bound, `postings-paging.int-spec.ts`, load 31). Unrelated to this diff. | /tmp/h1-int.log |
| PF-53 rerun | `pnpm exec vitest run --project integration test/postings-paging.int-spec.ts` (apps/api) | 21:17Z | 0 | 181 passed (load 40) | /tmp/h1-pf53.log |
| Lint | `pnpm lint --force` (root) | 21:20:05Z | 0 | 3/3 tasks | /tmp/h1-lint.log |
| Targeted, before the fix (red) | `pnpm exec vitest run --project integration test/submission.int-spec.ts -t "SEC-017"` | 21:02Z | 1 | 5 failed, 1 passed (the sample test, by design) | /tmp/h1-red.log |
| Targeted, after the fix | the same, `-t "SEC-01"` | about 21:06Z | 0 | 13 passed (7 SEC-014 + 6 SEC-017) | /tmp/h1-green.log |
| Submission int files | `submission`, `sample-handoff` and `submission-recovery` int specs | about 21:07Z | 0 | 3 files, 162 passed | /tmp/h1-subint.log |

Integration total: 1210 tests = the 1204 counted on main plus the 6 new ones. Every test passed, either in the full run or in the PF-53 rerun.

## Risks and trade-offs

- A second lock wait per automatic attempt: the click can now wait up to 5 s behind a save, then throw 55P03 and stop the daily run (SEC-018, the same class). The remaining queue waits for the next run.
- The window is now closed up to the commit of `submitting`. A save that commits after that cannot stop the click, by design.
- The `posting_closed` refusal at the click logs no `claim_refused_*` event, consistent with the claim-time drop.

## Blockers

None.

## TL;DR

`markSubmitting` now re-checks Ranked for automatic attempts. It runs in one transaction with `CLAIM_TIMEOUTS` and takes the `job_criteria` share lock before the Application row. If the posting is not ranked, the attempt becomes `not_submitted`/`posting_closed`, the claim is undone (the cap slot is freed), `queued_posting_dropped` is logged, evidence events are kept, and nothing is clicked. A 55P03 releases the claim back to `queued` and rethrows. Samples are unchanged. 6 new integration tests, 3 mutations caught. Contracts, typecheck, unit (3128), integration (1210, PF-53 timing flake passed on rerun) and lint are green on `e3e73d7`.
