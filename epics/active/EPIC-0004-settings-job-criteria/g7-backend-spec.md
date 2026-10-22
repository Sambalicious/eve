# g7 backend spec: lock_timeout vs statement_timeout (QA-G5-2)

Run g7, branch `fix/lock-vs-statement-timeout`, from origin/main `e55a397`. Bug repair mode; no API contract change.

## Root cause

Reproduced on `e55a397`: `pnpm exec vitest run --project integration test/criteria-evaluation.int-spec.ts -t "CR-04"` (in `apps/api`) failed alone with `expected [ '57014' ] to deeply equal [ '55P03' ]` (exit 1).

- Slice 8d gives the api pool `statement_timeout` 5 s (`API_STATEMENT_TIMEOUT_MS`, `create-database.ts`) and the worker pool 60 s.
- The evaluator's verdict transaction (`DiscoveryRepository.recordEvaluationOnce`) set only `lock_timeout = 5s`. With the statement bound equal, Postgres cancels the `FOR SHARE` wait as `query_canceled` (57014) first. `isLockTimeout` matches only 55P03, so the CR-04 retry never ran.
- Which process is exposed: the evaluator runs in the worker (60 s pool, not exposed) and in the api for a pasted link (`DiscoveryService.pasteLink` calls `PostingEvaluator.evaluate` in-process, 5 s pool, exposed). The int test runs the api app, which is why it fails. In production the defect affects pasted-link evaluations held behind a save for 5 s or longer. Such an evaluation fell into `evaluation_failed`, and only a paid re-evaluation recovered it.
- Every `lock_timeout` in `apps/api/src`, before the fix:
  | Site | lock_timeout | Effective statement_timeout | OK? |
  |---|---|---|---|
  | `discovery.repository.ts` verdict | 5 s | pool: api 5 s, worker 60 s | api: no |
  | `job-criteria.repository.ts` save | 3 s | local 10 s | yes |
  `BrowserMutex` lifts `statement_timeout` for an advisory-lock wait and sets no `lock_timeout`, so it is not affected.

## Fix

The verdict keeps the architecture's 5 s lock wait. Its transaction now also sets a local `statement_timeout` of 10 s, the same bound as the save. A new helper enforces the rule for both transactions.

- `apps/api/src/db/transaction-timeouts.ts`: `transactionTimeouts(lockMs, statementMs)` throws unless both values are positive integers and lock < statement. `applyTransactionTimeouts(trx, t)` runs `set local statement_timeout` and then `set local lock_timeout`.
- `discovery.repository.ts`: `VERDICT_TIMEOUTS = transactionTimeouts(5_000, 10_000)` (exported), applied first in the verdict transaction.
- `job-criteria.repository.ts`: `SAVE_TIMEOUTS = transactionTimeouts(3_000, 10_000)` (exported), with the same values as before.

Justification:
- architecture.r1.md "Risks: lock waits in the worker" names the 5 s verdict `lock_timeout` and the in-process retry. Its "Save and re-decision" section names the save's 3 s and 10 s values. All three values are unchanged. Shortening the verdict wait to 3 s would also have worked, but it would change an architecture value. The local statement bound restores the architecture's behavior without changing any value.
- SEC-803 in `create-database.ts` requires every pooled api and worker statement to have a bound, so a stuck request cannot hang. The verdict transaction is still bounded, now at 10 s per statement. The bound is `set local`, so it ends with the transaction and the pool's 5 s and 60 s values still apply everywhere else. `statement-timeout.int-spec.ts` still passes. In the worker, the local value lowers the bound for the verdict statements from 60 s to 10 s. Those statements are single-row writes plus the share lock.

## Guard

`apps/api/src/db/transaction-timeouts.spec.ts` (unit, 10 tests):
- Asserts lock < statement for `VERDICT_TIMEOUTS` and `SAVE_TIMEOUTS`, and pins the architecture values (5/10 and 3/10).
- Records why the local bound exists: the verdict lock is ≥ `API_STATEMENT_TIMEOUT_MS` and < `WORKER_STATEMENT_TIMEOUT_MS`.
- Checks that `transactionTimeouts` rejects equal, inverted, zero, negative and fractional values. Any future constant that breaks the rule throws when the module loads, so every test importing the repository fails.
- Scans `apps/api/src` and fails if any file other than the helper sets `lock_timeout` (`set [local|session] lock_timeout` or `set_config('lock_timeout'`). A new lock wait therefore has to go through the helper.

TDD: the spec was red on `e55a397` (missing exports, raw `set local lock_timeout` in discovery.repository.ts) and green after the fix.

## Pending exposure: run g6 (separate branch, not edited)

Run g6 adds a `job_criteria FOR SHARE` wait with a 5 s `lock_timeout` to documents `createIfRanked`. It has the same exposure under the api's 5 s pool, and under any pool bound of 5 s or less. Once both branches merge, the scan test in `transaction-timeouts.spec.ts` will fail on g6's raw `set local lock_timeout`. That site must then use `applyTransactionTimeouts(trx, transactionTimeouts(5_000, 10_000))` or a lock bound below its effective statement_timeout. The second branch to merge must apply this rule.

## Verification evidence

Candidate `bc6451b5594195d4350a9093342e44f736d8a2b1`. Source SHA-256 prefixes: transaction-timeouts.ts `7c6e3844a136c1d7`, transaction-timeouts.spec.ts `312883ef395b7dbc`, discovery.repository.ts `cf889fe77dd8ca27`, job-criteria.repository.ts `1883d6a940814d7e`. Local macOS, Docker Testcontainers Postgres, load 26 to 90.

| Check | Command (dir) | Time (UTC) | Exit | Result |
|---|---|---|---|---|
| Repro on e55a397 | `pnpm exec vitest run --project integration test/criteria-evaluation.int-spec.ts -t "CR-04"` (apps/api) | 13:10 | 1 | 1 failed: 57014 not 55P03 |
| CR-04 ×5 after fix | same, 5 sequential runs | 13:14 | 0 ×5 | 1 passed each run |
| contracts build | `pnpm --filter @eve/contracts build` (root) | 13:16 | 0 | built |
| contracts test | `pnpm --filter @eve/contracts test` | 13:16 | 0 | 387 passed |
| api typecheck | `pnpm --filter @eve/api typecheck` | 13:16 | 0 | clean |
| api unit | `pnpm --filter @eve/api test:unit` | 13:17 | 0 | 56 files, 2889 passed |
| lint | `pnpm lint --force` | 13:17 | 0 | 3/3 tasks |
| api int | `pnpm --filter @eve/api test:int` | 13:17 to 13:18 | 0 | 36 files, 1084 passed |

Logs: `/tmp/g7-repro.log`, `/tmp/g7-cr04-{1..5}.log`, `/tmp/g7-{c-build,c-test,tc,unit,lint,int}.log`. Author: g7 backend engineer. Independent QA and code review are still needed.

## Known risks

- The verdict statements in the worker now have a 10 s bound instead of 60 s. They are single-row writes, so this is not a practical limit.
- The scan test matches literal SQL text. A lock_timeout set through some other mechanism, such as a role setting, would get past it. `statement-timeout.int-spec.ts` already forbids role-level and migration-level timeout settings.

## Blockers

None.

## TL;DR

On the api pool, the verdict's 5 s `lock_timeout` equalled the 5 s `statement_timeout`. The wait ended with 57014, so the CR-04 retry never ran for pasted links. The verdict transaction now sets a local 10 s `statement_timeout`; the architecture's 5 s lock wait is unchanged. A helper rejects any lock bound that is not shorter than its statement bound. A unit guard pins both transactions and forbids raw `lock_timeout` settings. CR-04 passed 5 of 5 runs, and all suites and lint are green. g6's `createIfRanked` 5 s wait needs the same rule when both branches merge.
