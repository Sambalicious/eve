# g6 Backend spec: SEC-003 and SEC-002 status re-checks

Run g6, branch `fix/sec-002-003-status-rechecks`, base `origin/main` 71a100d. Mode: bug repair of security-review.md SEC-002 and SEC-003. Author: Backend Engineer (g6). This is author evidence, not independent QA or review.

## Technology choices

No change. NestJS, Kysely, Postgres 17, Vitest with Testcontainers. The fix only adds row locks and a conditional insert.

## Data model

No migration and no schema change. The fix uses the singleton `job_criteria` row and the existing unique index `application_requisition_key_idx (application_url, requisition_id)`.

## Backend architecture: what changed

### SEC-003: `POST /v1/applications` (fixed)

Before: `DocumentsService.createApplication` read `job_posting.status` with no lock, then inserted with a separate statement. A criteria save could commit in between.

After: `DocumentsRepository.createIfRanked(postingId, at)` runs one transaction:

1. `set local lock_timeout = '5s'` (the evaluator's verdict bound).
2. `select version from job_criteria for share`. This uses the architecture.r1 lock order: the criteria row first, before any `job_posting` access. A save holds this row `FOR UPDATE` from before it updates any posting until it commits. So:
   - a create that starts during a save waits, then reads the committed status, and is refused if the posting was skipped;
   - a save that starts during a create waits for the create to commit. The Application then stays, as AC 5.8 requires ("re-decision never deletes, withdraws or edits an existing Application").
3. Read the posting. Missing posting: `404 not_found`. Status other than `ranked`: `409 application_not_eligible`.
4. `insertOnce`: `insert into application (...) select ... from job_posting p where p.id = $1 and p.status = 'ranked' on conflict (application_url, requisition_id) do nothing returning id`. The status condition in the insert is a second guard. If nothing was inserted, the existing Application for the posting's requisition key is read and returned (`created: false`, 200). If neither exists, the result is `409 application_not_eligible`.

Deadlock analysis (architecture.r1 "Locks", security-review "Locks and deadlocks"):
- Save: `job_criteria FOR UPDATE`, then `job_posting` and `match_evidence` updates.
- Evaluator: `job_criteria FOR SHARE`, then writes.
- Create (new): `job_criteria FOR SHARE`, then reads `job_posting` and inserts into `application`. The FK insert takes `FOR KEY SHARE` on the posting, which does not conflict with the save's non-key `UPDATE` of status.
- Sample prepare (new step): `activation_state FOR UPDATE`, then `job_criteria FOR SHARE`. No other transaction takes `job_criteria` and then `activation_state`, so this introduces no inversion.

All transactions take the criteria lock before touching postings, so no cycle exists. Waits are bounded: the save uses a 3 s lock timeout and a 10 s statement timeout, the create uses a 5 s lock timeout. A timeout returns `500 internal_error` and the Candidate retries.

### SEC-002: Activation Gate samples (partly fixed, rest blocked on product)

Read prd.r3.md AC 5.8: "Submitted, Uncertain, Blocked, Manual Applications and Activation Gate samples **already shown for review** are unaffected."

- **Allowed and fixed:** choosing new samples. `SampleService.prepare` now takes `job_criteria FOR SHARE` right after the activation lock and before `candidates()`. Candidates already require `job_posting.status = 'ranked'` (`sample.repository.ts`). Before the fix, a save that was mid-transaction could leave a posting it was moving to Skipped still visible as ranked, so the posting could become a new sample. A posting not yet shown for review is covered by "A posting that becomes ranked is treated like any newly ranked posting", and the reverse applies too, so it must not become a sample.
- **Not changed:** `approveSample` on a sample already in `awaiting_review` still ignores a later skip (`weak_core_match` or `technology_mismatch`) and queues it. AC 5.8 says such samples are "unaffected". Refusing them at approval would change behaviour the PRD explicitly allows, so this is raised as a blocker below. A characterization test pins the current behaviour.

## Authentication and authorization model

Unchanged. Both endpoints sit behind the global `AuthGuard` (session, plus `x-csrf-token` on POST). The application has a single tenant and a single Candidate.

## API contract

No contract change. `packages/contracts` is untouched.

**`POST /v1/applications`**: auth: session and CSRF. Body `{ jobPostingId: uuid }`. `201 { created: true, application }` or `200 { created: false, application }`. Errors: `404 not_found`, `409 application_not_eligible`, `400 bad_request`, `401`. New note: the status check and the insert are atomic with respect to Job criteria saves. A request made during a save waits up to 5 s for the save to finish. If that wait times out, the response is `500 internal_error`.

**`POST /v1/samples/prepare`**: unchanged shape. New note: postings that a save is skipping in the same moment are not chosen.

**`POST /v1/applications/{id}/sample/approve`**: unchanged, including for a sample whose posting a later save skipped (see the blocker).

## Implementation and tests

| File | Change |
|---|---|
| `apps/api/src/documents/documents.repository.ts` | `createOnce` replaced by `createIfRanked` (transaction, criteria FOR SHARE, read, check) and `insertOnce` (conditional `insert … select … where status = 'ranked'`, then returns the existing Application on conflict). `CREATE_LOCK_TIMEOUT = "5s"`. |
| `apps/api/src/documents/documents.service.ts` | `createApplication` maps the outcome to 404, 409 or the summary. |
| `apps/api/src/submission/sample.repository.ts` | `shareCriteria(trx)`. |
| `apps/api/src/submission/sample.service.ts` | `prepare` calls `shareCriteria` before reading candidates. |
| `apps/api/test/job-criteria.int-spec.ts` | `SEC-003` describe with 3 tests: a held save blocks a create and the create is then refused; a save waits for a create that is in its transaction, and the Application stays while the posting is skipped; 10 rounds of a real interleaved `PUT job-criteria` and `POST applications` with no deadlock and no Application unless the create returned 201. |
| `apps/api/test/submission.int-spec.ts` | SEC-002 test: a save held mid-transaction keeps its posting from becoming a sample. AC 5.8 characterization test: a sample already under review is still approved and queued after its posting was skipped. |

The integration tests run against real Postgres on Testcontainers, with the real Nest application through supertest. Nothing is mocked, apart from one `vi.spyOn` pass-through on `insertOnce`. It pauses the create inside its transaction so the test can force the opposite interleaving.

Tests written first. Red evidence:
- `/tmp/g6-red1.log`: "a create that starts while a save is skipping the posting…" failed with `expected true to be false`. The create was not blocked.
- `/tmp/g6-red2.log`: the SEC-002 prepare test failed with `created: 2` instead of `1`.

## Verification evidence

The fix was committed as 6b809a6. Full suites ran on 6b809a6 plus the uncommitted characterization test in `apps/api/test/submission.int-spec.ts` (sha256 prefix b4b16c800ef7a952). That test is committed together with this spec. Environment: macOS, Node and pnpm from the workspace, worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/g6`, load average 32 to 42.

| Check | Command (repo root) | Time (UTC) | Exit | Result | Log |
|---|---|---|---|---|---|
| contracts build | `pnpm --filter @eve/contracts build` | 2026-10-22 12:52 | 0 | built | /tmp/g6-cbuild.log |
| contracts test | `pnpm --filter @eve/contracts test` | 12:52 | 0 | 8 files, 335 passed | /tmp/g6-ctest.log |
| api typecheck | `pnpm --filter @eve/api typecheck` | 12:52 | 0 | clean | /tmp/g6-tc.log |
| api unit | `pnpm --filter @eve/api test:unit` | 12:53 | 0 | 52 files, 2659 passed | /tmp/g6-unit.log |
| api integration | `pnpm --filter @eve/api test:int` | 12:53:43 to 12:55:28 | 0 | 34 files, 1003 passed | /tmp/g6-int.log |
| lint | `pnpm lint --force` | 12:56 | 0 | 3 of 3 tasks successful | /tmp/g6-lint.log |

## Gherkin and finding coverage

| ID | Scenario or criterion | Responsibility | Test | Result |
|---|---|---|---|---|
| SEC-003 | A save landing between the check and the insert must not leave an Application on a skipped posting | `createIfRanked` | job-criteria.int-spec "a create that starts while a save is skipping…", "interleaved real saves and creates…" | pass |
| AC 5.8 | Re-decision never deletes an existing Application | lock order: the save waits for the create | job-criteria.int-spec "a save that starts while a create is inside its transaction…" | pass |
| AC 5.8, SEC-002 (allowed part) | A posting moved out of Ranked does not become a new sample | `prepare` + `shareCriteria` | submission.int-spec "SEC-002/AC 5.8: a save that skips…" | pass |
| AC 5.8 (samples already shown) | Unaffected | none: behaviour kept | submission.int-spec "AC 5.8 (unchanged…)" | pass |
| re-decision-on-save.feature "Applications past the queue and samples under review are unaffected" | unchanged | existing job-criteria.int-spec AC 5.8 `it.each` | pass |
| existing create tests | ranked creates once, other statuses 409, unknown 404 | `createIfRanked` | documents.int-spec "Applications (prepared) from ranked postings" | pass |

## Known risks and trade-offs

- `POST /v1/applications` now waits behind a running save, which takes under 0.5 s for 5,000 postings (devops-config.r1). In the worst case a stuck save makes the create return 500 after 5 s.
- Every create and every preparation now takes a share lock on the singleton row, so saves wait for them. Both hold it for a few milliseconds, which is cheaper than the evaluator's existing share lock.
- When EPIC-0002 makes `job_criteria` per Candidate, the share lock must move to that Candidate's row.
- SEC-002's approval path stays as AC 5.8 states, until product decides.

## Blockers and repair handoff

BLOCKER[product-manager]: SEC-002, sample approval after a criteria skip.
- Classification: requirement conflict, not a defect of the candidate.
- Authority: prd.r3.md AC 5.8 says "Activation Gate samples already shown for review are unaffected". EPIC-0001 AC 2.2 says approval submits "subject to the Eligibility, duplicate, and Approved Answer rules", which does not include Match or technology criteria.
- Actual behaviour (kept): `approveSample` (`submission-state.service.ts`) refuses only `status = 'excluded'`. A sample in `awaiting_review` whose posting a later save moved to `skipped` (`weak_core_match` or `technology_mismatch`) is approved and queued, and the worker submits it. The security review rated this Low, by design.
- Evidence: submission.int-spec "AC 5.8 (unchanged, SEC-002 BLOCKER[product-manager])…" passes at 6b809a6.
- Decision needed: should approving such a sample be refused (for example, answer `not_submitted` with a reason), or should it continue, with the review card showing the posting's current status (security-review suggestion, which is frontend work)? Until AC 5.8 changes, no backend change.
- Route: PM, then Gherkin (re-decision-on-save.feature AC 5.8 outline), then Backend or Frontend.

No other blockers.

## Development setup

Unchanged: `pnpm install --frozen-lockfile`, `pnpm --filter @eve/contracts build`, then `pnpm --filter @eve/api test:int`. Docker is required for Testcontainers.

## Cost

Mode: reporting_only. Estimate unavailable: no shared whole-feature estimate was given to this run and no pricing data is available. Actual cost unavailable: no token telemetry is available to this worker.

## TL;DR

SEC-003 is fixed. `POST /v1/applications` checks the status and inserts in one transaction, under `job_criteria FOR SHARE` (criteria row first, the same lock order as the save and the evaluator, so there is no deadlock), using an `insert … select … where status = 'ranked'`. Concurrency tests cover both interleavings and 10 real races. For SEC-002, sample preparation now takes the same share lock, so a posting a save is skipping cannot become a new sample. Approving a sample already under review is unchanged, because prd.r3 AC 5.8 makes such samples "unaffected": BLOCKER[product-manager]. Contract unchanged, no migration. All checks green: contracts 335, unit 2659, integration 1003, typecheck and lint clean.

## r1: repair wave 1 (QA-G6-1, QA-G6-2, finding-g6-timeouts)

Author: Backend Engineer (g6), the same author. This is author evidence, not independent QA or review. Base: origin/main 5988fa7 (it includes #19, `applyTransactionTimeouts` and its guard spec), merged into the branch as 6fb2a09 with no conflicts.

### What changed

- **Create (`DocumentsRepository.createIfRanked`).** The direct `set local lock_timeout = '5s'` is gone. The transaction now starts with `applyTransactionTimeouts(trx, CREATE_TIMEOUTS)`, where `CREATE_TIMEOUTS = transactionTimeouts(5_000, 10_000)`, the verdict pair. Why this pair: a create waits on the same row as the evaluator (`job_criteria`, behind a save's FOR UPDATE). The save's own bounds are lock 3 s and statement 10 s, so a stuck save ends within 10 s. A 5 s lock wait for the create stays strictly shorter than its local 10 s statement bound, so it ends with `55P03` instead of the api pool's 5 s `57014`.
- **Sample preparation (`SampleService.prepare`).** Before this change it set no timeout. In the api, its criteria share-lock wait behind a save therefore ended at the pool's 5 s `statement_timeout` with `57014`, the same masking class. In the worker (60 s pool) it waited up to 60 s. `SampleRepository.transaction` now calls `applyTransactionTimeouts(trx, PREPARE_TIMEOUTS)` first, also 5 s / 10 s. The bound covers both of its lock waits: the activation row FOR UPDATE (a concurrent preparation) and the criteria FOR SHARE. In the worker, the daily preparation now gives up after 5 s on a lock instead of 60 s, and fails like any other preparation error (it retries on the next run).
- **Guard spec.** `transaction-timeouts.spec.ts` now also lists `CREATE_TIMEOUTS` and `PREPARE_TIMEOUTS` in the lock < statement check, and pins both to `VERDICT_TIMEOUTS`.

### Error mapping (unchanged contract)

A lock timeout (`55P03`) is not retried in either path. The global `ApiExceptionFilter` maps it to `500 internal_error` and logs `Database error 55P03`. This is what the original spec says ("If that wait times out, the response is `500 internal_error`"). The difference is that the path now really is the lock timeout, after 5 s. `POST /v1/applications` and `POST /v1/samples/prepare` both answer this way. No contract change.

### Tests (written first)

| Test | Red (before the fix) | Green |
|---|---|---|
| job-criteria.int-spec SEC-003 "a create held behind a save past the 5 s lock_timeout ends with 55P03, not 57014, and answers 500 internal_error" | `expected [ '57014' ] to deeply equal [ '55P03' ]` (/tmp/g6r1-red.log) | pass |
| submission.int-spec "a preparation held behind a save past the 5 s lock_timeout ends with 55P03…" | same, `57014` (/tmp/g6r1-red.log) | pass |
| job-criteria.int-spec "insertOnce copies only a ranked posting (QA-G6-2)": (a) skipped, no Application → `undefined`, no row; (b) skipped, existing Application → `{ id, created: false }` | These pass on the current code because they pin an existing guard. Mutation check instead: with `and p.status = 'ranked'` removed (M2), case (a) fails (/tmp/g6r1-m2.log). M2 is now killed. | pass |
| transaction-timeouts.spec (guard, #19) | failed on the merged tree with the direct `set local lock_timeout` (QA /tmp/qa1-g6-merged-guard.log) | 13 passed |

Each timeout test records the error code with a pass-through `vi.spyOn` on `createIfRanked` or `shareCriteria`. The lock is held by a real transaction holding `job_criteria FOR UPDATE`.

### Verification (worktree g6, HEAD 43f1618, 2026-10-22 UTC, load 12 to 28)

| Check | Command (repo root) | UTC | Exit | Result | Log |
|---|---|---|---|---|---|
| contracts build | `pnpm --filter @eve/contracts build` | 14:03 | 0 | built | /tmp/g6r1-cbuild.log |
| contracts test | `pnpm --filter @eve/contracts test` | 14:03 | 0 | 9 files, 388 passed | /tmp/g6r1-ctest.log |
| api typecheck | `pnpm --filter @eve/api typecheck` | 14:03 | 0 | clean | /tmp/g6r1-tc.log |
| api unit | `pnpm --filter @eve/api test:unit` | 14:03 | 0 | 56 files, 2906 passed (includes the guard spec) | /tmp/g6r1-unit.log |
| api integration | `pnpm --filter @eve/api test:int` | 14:04:09 to 14:06:20 | 0 | 36 files, 1098 passed (includes CR-04) | /tmp/g6r1-int.log |
| CR-04 alone | `vitest run --project integration test/criteria-evaluation.int-spec.ts -t CR-04` | 14:06 | 0 | pass, 5.3 s | /tmp/g6r1-cr04.log |
| lint | `pnpm lint --force` | 14:06 | 0 | 3 of 3 tasks | /tmp/g6r1-lint.log |

### Commits

- 6fb2a09: merge origin/main (A2).
- 1d307c5: create and sample preparation use `applyTransactionTimeouts` (5 s / 10 s), the guard spec lists both, and the two 55P03 tests.
- 43f1618: QA-G6-2 `insertOnce` status-condition tests.

### Blockers

No new blockers. BLOCKER[product-manager] for SEC-002 approval (O6) stands as above.

### TL;DR r1

Merged main (#19). Create and sample preparation now set lock 5 s < statement 10 s through `applyTransactionTimeouts`. Before, both ended a wait behind a save with `57014`; now they end with `55P03`, mapped to `500 internal_error` as specified. Both cases were tests that failed first. QA-G6-2 tests now kill mutation M2. The guard spec, CR-04, and all suites pass.
