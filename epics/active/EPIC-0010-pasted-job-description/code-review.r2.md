# Code review r2: SEC-R-02 stuck `checking` recovery (fresh independent reviewer)

## Findings

### CR-1 (Low, advisory): the merge dropped the 0027 boot-refusal case and repeated 0032
- `apps/api/test/boot-marker.int-spec.ts:101`: the `it.each` list ends `"0026-apply-anyway-bounds", "0032-stuck-checking", "0032-stuck-checking"`. Main (`1ef5dd1f^2`) ended `"0026-apply-anyway-bounds", "0027-preferences-version"`. The conflict resolution replaced 0027 with 0032 and then added 0032 a second time.
- Trigger: a regression that stops boot from refusing a database missing `0027-preferences-version`. No test catches it now, though one did on main. The duplicate case adds runtime and no coverage.
- Product behaviour is unaffected because `SCHEMA_MARKERS` still lists 0027 (`schema-markers.ts:14`). This is lost test coverage only. Main also never listed 0028 to 0031.
- Fix: change the first `"0032-stuck-checking"` back to `"0027-preferences-version"`. Optionally add 0028 to 0031. Owner: backend-engineer.

### CR-2 (Low, advisory): two SEC-R-02 assertions do not test the write points they name
- `apps/api/test/stuck-checking-pasted.int-spec.ts:197-201` ("stores checking_since at paste time") and `:258-259` ("The replace restarts the 15 minutes").
- In both tests the paste's in-process evaluation runs, and `PostingEvaluator.evaluateOnce` calls `moveToChecking(..., this.clock.now())` (`posting-evaluator.ts:80`, `discovery.repository.ts:535`). That call writes `checking_since = NOW`, the same value the tests expect. Both assertions would therefore still pass if `checking_since` were removed from `insertPrivate` (`pasted-description-store.ts:216`) or from the replace update (`pasted-description-store.ts:136`).
- Impact if the replace write regressed: a replaced row would go back to `checking` with its old `checking_since`. It would then count as stuck between the commit and the evaluator taking its lock. Check again would claim it in that window and queue a duplicate job. AC-7.16 keeps that harmless: one call, because of the lock and status checks. The production code is correct today. Only the regression guard is missing.
- Fix: hold the evaluation advisory lock with `locker` during the paste, so the in-process evaluation returns `locked` without moving the row. Alternatively, advance `clock` between the store and the evaluation. Then assert `checking_since == NOW` while the status is still `checking`. Owner: backend-engineer (or QA).

### CR-3 (Low, advisory, docs only)
- `apps/api/test/support/epic-0006.ts:115` still says "migration 0026". It should say 0032.
- `apps/api/test/qa-hiring-isolation.int-spec.ts:339`: the test title is missing a comma ("0025 and 0026 B1's 0027").

No blocking findings.

## Verdict and scope
**PASS** (no blocking findings; the advisories above may remain).

- Repository: job-assistant, worktree `sec-r-02`.
- Candidate HEAD `b3a9b7d69906a0b85889e32bd9a3cda863bdb2ef`. The tracked tree is clean. The untracked files are `security-review.r2.md` (not read, per instruction) and `test-plan.r3.md`.
- Base `66261891` (origin/main, the second parent of merge `1ef5dd1f`). The branch-side merge-base is `91109b45`.
- Diff `git diff 66261891 HEAD` (sha256 `f7c94f42…`): 37 files. All `apps/api/src` changes were reviewed in full. Test changes were reviewed, with the four large stuck-checking spec files sampled by test name and their key cases read. Epic docs were read as authority.
- Merge check: for each of the 15 files both sides touched, I compared every line either parent added against the merge result. Every line missing from the merge is an expected renumber (0026 to 0032, or a tail list extended). The exception is CR-1. In `discovery.repository.ts` and `posting-evaluator.ts`, no line from either side was lost.
- Drift check: HEAD was unchanged when this report was written.

## Standards and spec coverage
- Rules: `AGENTS.md` (no nested AGENTS.md under `apps/`).
- Authority (sha256):
  - `prd.r4.md` `3588b6ea…`
  - `architecture-stuck-checking.md` `41aa3785…`
  - `gherkin/stuck-checking-recovery.feature` `21a82a7c…`
  - `bug-sec-r-02.md` `a4b3ab3e…`
- Checked against each requirement:
  - **Migration 0032** (`0032-stuck-checking.ts:24-32`): `not null default now()` uses a fast default with no table rewrite. Existing rows get the migration time, so a row already `checking` becomes stuck 15 minutes after ship (AC-7.12). Status is unchanged. `down` removes the marker and drops the column. The marker is registered in `SCHEMA_MARKERS`, `migrationsFor` and both name-pin specs. Every migration-number pin I found ends at 0032.
  - **Lock-key agreement** (`stuck.ts:23-27` against `discovery.repository.ts:939-942`): both take 48 bits (12 hex characters, `bit(48)::bigint`; `readUIntBE(0,6)`, where `% 2^52` is a no-op). In `pg_locks`, `classid<<32 | objid` with `objsubid = 1` matches a single-bigint lock, filtered to the current database and `granted`. `stuck-checking.int-spec.ts:287` checks agreement and that a held lock is seen. `qa-stuck-checking-gaps:121` covers another database. The comparison is strict `<`, so exactly 15 minutes is not stuck (tested at `:256`).
  - **Every write into `checking` sets `checking_since`**: `storeOnce` insert (`:232`), `claimNotChecked` (`:906`), Check again (`:347`), `requeueStuck` (`:378`), `moveToChecking` (`:535`), pasted insert (`pasted-description-store.ts:216`) and replace (`:136`). No other write into `checking` exists in `apps/api/src`. `preferences-save-effects` and `job-criteria` re-decide only ranked, skipped and excluded rows. Migration 0020 is frozen and runs before 0032.
  - **Claim logic and races**:
    - Check again and `requeueStuck` claim by `UPDATE … RETURNING` with stuck in the WHERE clause. For two concurrent presses, Postgres re-checks a locked row after the first press commits. The fresh `checking_since` then fails `< now-15m`, so the claims are disjoint.
    - Claim against `startEvaluation`: a fresh store sets `checking_since = now`, so the row is not stuck for 15 minutes. If a claim races an evaluator that has just taken its lock, the claimed job later finds the lock held or the status final and does nothing (AC-7.16; tests at `:707`, `:728`, `:742`).
    - Cost pause: `markWaitingIfClaimable` stops a duplicate job from overwriting a verdict.
  - **P19 hidden rows** (`discovery.repository.ts:372-376`): a hidden stuck row goes to `evaluation_failed` when it has a stored kind, else to `not_checked`, with no job. Check again ignores hidden stuck rows through `visibleSql`. `requeueStuck` does nothing when `evaluationAllowed` is false (AC-7.14, D13).
  - **`checking_since` stays out of the API**: it is omitted from `CandidatePostingView`, and no `cp.*` or `selectAll` on `candidate_posting` exists.

## Verification
- I ran no tests; the review stayed read-only. I relied on QA evidence `test-plan.r3.md` (sha256 `3a1abb43…`), which is bound to `b3a9b7d6`:
  - unit: 133 files, 5767 tests pass
  - integration: 165 files, 4721 tests pass, no skips
  - lint and typecheck clean
- I found no CI run for this SHA.

## Risks and handoff
- Accepted gap (bug brief):
  - Recovery runs only on Check again or the 08:00 run, so worst case is about 24 hours.
  - The scheduled run recovers only the Operator. Invitees have to wait for EPIC-0002 slice D (AC-7.14).
  - A stuck pasted link still gets the 409 `posting_still_checking` until Check again or the 08:00 run recovers it. This is by design.
- Deploy window: an old image moving a row into `checking` does not write `checking_since`. The row may count as stuck early, but the evaluation lock covers it (architecture, line 135).
- Optional fixes for CR-1 to CR-3: backend-engineer. Security review is a separate required gate. This PASS does not authorize merge or deploy.

## TL;DR
PASS on `b3a9b7d6` (base `66261891`), with no blocking findings:
- Migration 0032 and its backfill meet AC-7.12.
- The SQL lock key matches `evaluationLockKey`.
- All 7 writes into `checking` set `checking_since`, including both EPIC-0010 pasted paths.
- Claims are race-safe through the `UPDATE … RETURNING` re-check, and P19 is implemented.
- Apart from CR-1, the merge kept every line from both parents.

Three Low advisories:
- CR-1: the boot-marker test lost the 0027 case and lists 0032 twice.
- CR-2: two pasted-path `checking_since` assertions would pass even without the fix, because the evaluator's `moveToChecking` also writes NOW.
- CR-3: a stale "0026" comment and a missing comma in a test title.

QA evidence is r3 (5767 unit and 4721 integration tests pass). I ran no tests myself.
