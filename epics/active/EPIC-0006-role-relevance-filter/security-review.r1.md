# EPIC-0006 security review r1 (candidate pass, step [7], after repair wave 2)

**Verdict: PASS WITH NOTES.** SEC-601 (High) is resolved, and SEC-603 is resolved. No finding blocks release. Two Low items are open:
- SEC-602: no rate limit on paste or Check again. This is accepted risk, unchanged.
- SEC-604: a posting can stay in `checking` with no retry path. I confirmed it, rated it Low, and it can ship as documented with a backend follow-up.

- **Reviewer:** a fresh Security session. I did not write the threat model, `security-review.md`, the SEC-601 recheck, any product code or any test. I made no product change, and I did not edit, stash or revert anything in the shared worktree.
- **Candidate:** branch `epic-0006/role-relevance`, product candidate `8e9c258` (tree `b8c8df9`). HEAD `0fdd381` adds only `test-plan.r3.md`.
- **Delta reviewed:** `git diff bb4d6f9 8e9c258 -- apps packages`, 11 files. `docker-compose.yml`, `packages/`, `pnpm-lock.yaml` and every `package.json` are unchanged since `bb4d6f9`. Product blobs at `8e9c258`:

  | File | Blob |
  |---|---|
  | `posting-evaluator.ts` | `1fa4030f7665` |
  | `discovery.repository.ts` | `87c5727f941c` |
  | `create-database.ts` | `e8a05774e5fe` |
  | `database.module.ts` | `c93ee2f1d560` |
  | `shared/semaphore.ts` (new) | `2b8fc5b8d342` |
- **Inputs:**
  - `threat-model.md` (CHK-1..38)
  - `security-review.md` (FAIL on `bb4d6f9`)
  - `test-plan.r3.md` (QA gate PASS on `8e9c258`)
  - `backend-spec.md` "Repair wave 2"
  - `api-contract.r1.md`, `architecture.r1.md`
  - `.runs/epic-0006/sec2/security-recheck-SEC-601.md`
- **Method:**
  - I read every changed product line.
  - I set up a detached worktree at `.runs/epic-0006/sec3/wt` (`8e9c258`), ran `pnpm install --frozen-lockfile` and built the contracts. The worktree was removed and pruned afterwards.
  - I used Testcontainers only, with no `eve-*` container and not the live DB. The api ran as `ja_runtime`, with `--maxWorkers=4`.
  - Runs, all green:
    - Unit (`src/shared`, `src/discovery`): 22 files, 2336 tests.
    - Integration: `discovery-worker`, `check-again-and-criteria.epic-0006`, `cross-candidate`, `role-relevance-board`, `row-level-security`, `role-relevance-migration` (both), `ingestion-and-evaluation.epic-0006`, `evaluation-concurrency` and `evaluation-role-family`: 10 files, 365 tests.
  - I also ran a scratch probe spec, `test/zz-sec3-probe.int-spec.ts`, with probes A to C below. It was deleted and never committed.

### Threat model

| Actor | Attack vector | Potential impact | Likelihood |
|---|---|---|---|
| Signed-in Candidate (the Operator in normal use, or an invitee) | A burst of pastes or evaluations, the SEC-601 vector | **Closed.** At most 4 evaluations hold connections per process. 40 concurrent evaluations finished, and `/v1/health` answered throughout (probe C) | Low |
| Infrastructure fault (pool starvation, DB blip, api restart) | A pre-`try` DB error, or a restart with paste evaluations queued or in flight | One posting stays "Checking" with no in-app retry (SEC-604). No spend, no leak | Low |
| Thief of the Operator's session | Repeated Check again or paste | Re-spends, bounded by the USD 50 ceiling (SEC-602, TM-03) | Low |
| Hostile job board or ATS tenant | Crafted dates or keys in feeds | Strict parsers. CHK-19 and CHK-21 now have committed tests | Low |
| Compromised api process with DML on `pgboss` | Forged `evaluate.posting` job | The worker gate drops it before spend (TM-01). Unchanged | Low |

### Vulnerability findings

| ID | Severity | Status | Component | Description | Recommended fix |
|---|---|---|---|---|---|
| SEC-601 | High | **Resolved** | `posting-evaluator.ts:26-33,51,60`; `shared/semaphore.ts`; `create-database.ts:33-53`; `database.module.ts:95` | `evaluate` takes one of `EVALUATION_SLOTS = 4` in-process slots **before** the TM-04 session lock. A waiter holds no connection, so evaluations use at most 8 of the 10 pool connections. The pools also set `connectionTimeoutMillis` = 10 s, so starvation fails instead of hanging. Evidence:<br>- Committed `evaluation-concurrency.int-spec.ts`: 12 evaluations, 12 pastes, CHK-11 kept. It passed in my run.<br>- Probe C: 40 concurrent evaluations with real (fake-endpoint) model replies, plus 10 parallel Check again presses. Result: 40 `evaluated`, 40 model requests, 531 ms, all presses 200, `/v1/health` 5 polls with max 16 ms and 0 failures, `inUse` 0 afterwards.<br>The sec2 recheck's red→green (both fixes reverted → hang; semaphore alone reverted → 500s) stands. I did not repeat it. | None. |
| SEC-602 | Low | Open, **accepted risk** (TM-03) | `links` and `check-again` routes | Unchanged since r0: no per-session rate limit. With the semaphore, a paste burst no longer harms availability. It only queues the Operator's own evaluations, at 4 per model-call round (see SEC-605). | Unchanged recommendation: `SlidingWindowLimiter`, about 6 per 10 minutes per session → 429. |
| SEC-603 | Low | **Resolved** | api tests | Committed tests now cover:<br>- CHK-5: rollback with a mocked enqueue, and with a real pg-boss insert failure.<br>- CHK-7: a 929-row claim inside 5 s, and a blocked claim that rolls back.<br>- CHK-19: one bad date in a 100-posting source.<br>- CHK-21: `__proto__` in source items, criteria and the Check again body.<br>- CHK-30: 0, 1 or 2 matching constraints.<br>QA r3 shows them enforced by mutants. They pass in my integration run. | None. |
| SEC-604 | **Low** | **Confirmed**, open; follow-up, **not a blocker** | `posting-evaluator.ts:59-80,176`; `discovery.service.ts:236-244`; `discovery.repository.ts:276` | **A posting can stay in `checking` with no retry path.**<br>How it happens:<br>- If a DB or pool error occurs before `evaluateOnce`'s `try` (the lock connection, `deferIfNotAllowed`, `hideIfHidden`, `readControl`, `moveToChecking`, `findPosting`, `approvedFacts`), `evaluate` rejects. The paste caller only logs it.<br>- Inside the `try`, a failing `markFailed` is swallowed.<br>- Check again claims only `evaluation_failed` and `not_checked`, and a re-paste of a known link does not evaluate (`ingestPastedLink` → `evaluate: false`).<br>Probe A (9 of 10 connections held elsewhere): `evaluate` rejected after 10,009 ms ("timeout exceeded when trying to connect"). `inUse` was 0, the row was `{status: checking, evaluation_failure: null}`, Check again returned `{"queued":0}`, the row was still `checking`, and there were 0 spend entries and 0 model requests.<br>A broader trigger with the same outcome: an api restart while paste evaluations are queued in the semaphore or in flight. The queue is in memory. Probe B: a `checking` row with no evaluation running gets `queued: 0` from Check again. The restart case predates this epic, but the semaphore widens its window (queued pastes wait up to about 60 s per round).<br>`backend-spec.md` "Repair wave 2" says this path marks the posting `provider_error`. That is not true for these errors.<br>Why Low:<br>- No confidentiality or tenancy impact.<br>- No spend, because every trigger fires before `reserve` or after `settle`.<br>- Nothing is lost: the posting and the Candidate's row stay.<br>- No attacker can trigger it at will, now that SEC-601 bounds pool use.<br>- The effect is one stale "Checking" row per occurrence. Operator recovery is a DB update of that row to `evaluation_failed`. | **Follow-up (backend-engineer, next slice).** Let Check again also claim this Candidate's `checking` rows whose last change is older than the model timeout plus a margin (for example 5 minutes). This needs an `updated_at` or `checking_since` column, so it needs a migration. Or: in the paste `.catch` and around the pre-`try` steps, move a `checking` row to `evaluation_failed/provider_error`, best effort with one retry. Add a test that starves the pool during a paste and then shows Check again reclaims the row. Correct the "Repair wave 2" sentence in `backend-spec.md`. Until then, document it as a known issue in the release notes and runbook, including the one-line recovery update. |
| SEC-605 | Info | New | `semaphore.ts` | The semaphore's wait queue has no bound and no timeout, and it is per process. Waiters are closures, so memory is negligible. The slot is always released in `finally`: sec2 probes covered a throw, a pool timeout at lock and in the body, and `inUse` returned to 0. Probe A confirmed it again. A non-Operator's paste holds a slot only for the gate (milliseconds, no model call), so an invitee cannot delay the Operator's evaluations in any real way. The only head-of-line effect is the Operator's own bursts: N pastes take about ⌈N/4⌉ model-call rounds. | None now. Pair with the SEC-602 rate limit if paste volume grows. |
| SEC-606 | Info | Carried over (was "SEC-604 Info" in `security-review.md`, renumbered to avoid a clash) | `posted-date.ts` | Offset-less ISO date-times are read as UTC for every source, per `prd.r3` AC-5.4. The parser does not read the process TZ. | None. |

### Does the repair add new DoS, availability or data-integrity risk?

- **Semaphore (availability):** it adds none, and it removes the pool deadlock. A wait holds no connection, a slot cannot leak (`release` runs in `finally`; there is no cancellation path), and the TM-04 winner is unchanged because the slot is taken outside the lock. sec2 showed 8 calls on one posting giving 1 `evaluated` and 7 `not_claimed`, and the committed CHK-11 test passes. The worker's own semaphore does nothing extra there: pg-boss runs `evaluate.posting` one job at a time (`localConcurrency 1`, sequential `for … await` at `discovery-jobs.ts:72`).
- **10 s pool wait (availability):** it turns a permanent hang into a request error, which is the intended trade. Normal load sits far from the limit:
  - api: at most 8 connections for evaluations, plus requests. The hourly `DocumentSweep` holds at most 2.
  - worker: queues run with batch 1. `BrowserMutex` holds one connection while it waits, which is long-standing behaviour, and its work needs one more.
  - pg-boss pools are separate (`max 2` in the api).
  - Migrations and role provisioning keep no timeout (`migrate-and-grant.ts`, `provision-roles.cli.ts`).
- **10 s pool wait (data integrity):** pg-pool's timeout applies only to checkout. A transaction that already holds its client is never cut off, so every write transaction commits or rolls back as one unit. Two cases matter:
  - A timeout between `ledger.reserve` and `settle` leaves the spend entry `reserved`, which counts at its full estimate. That is conservative, and the ceiling cannot be exceeded.
  - A timeout before the `try`: see SEC-604.

  For TM-01, the worker gate's identity read times out *before* any spend, and pg-boss retries the job (`retryLimit 2`), so the check cannot be skipped.
- **CR-1 reconcile (`discovery.repository.ts:508-516`):** it uses a parameterized Kysely `SELECT … FOR UPDATE` on the shared `job_posting` row inside the verdict transaction, which keeps the CR-04 lock and statement timeouts. The row lock is the one the existing `UPDATE` took, taken one statement earlier, so the lock order is unchanged and there is no new deadlock edge. `storedFamily` parses with `roleFamilySchema.safeParse`, so an unknown stored value becomes `null`. The change is also an **integrity improvement** across Candidates. Before it, one Candidate's evaluation could rewrite the shared family, for example a Senior Frontend posting to `people_management`, and so hide the posting for every other Candidate. Now only the `technical_lead`↔`people_management` move (or a null family) is allowed. Covered by `evaluation-role-family.int-spec.ts` (6 cases) and the CR-2 evaluator tests, which pass in my run.

### CHK table (candidate `8e9c258`)

"Unchanged" means the control's code is byte-identical to `bb4d6f9`, so the r0 evidence in `security-review.md` stands, re-confirmed by the green suites listed above.

| CHK | Result | Evidence |
|---|---|---|
| 1 | PASS | Unchanged (`discovery.controller.ts:65-76`, global `AuthGuard` and CSRF). `role-relevance-board`, `check-again-and-criteria.epic-0006` green. |
| 2 | PASS | Unchanged strict schema. Also: `{"__proto__":{…}}` body → 400, nothing claimed (new CHK-21 test). |
| 3 | PASS | Unchanged. `cross-candidate.int-spec.ts` green. |
| 4 | PASS | Unchanged `checkAgain` claim (`discovery.repository.ts:268-280`, RLS plus `visibleSql`). |
| 5 | PASS | **Now tested** (SEC-603): rollback on enqueue failure, both mocked and real pg-boss. |
| 6 | PASS | Unchanged. `check-again…` green: 0 jobs, 0 requests, 0 spend for non-Operators. |
| 7 | PASS | **Now tested**: a 929-row claim with 929 jobs inside 5 s; a blocked claim → 500 and full rollback. |
| 8 | PASS | Unchanged. Probe C: 10 parallel presses during 40 evaluations, all 200. |
| 9 | PASS | Unchanged worker gate (`discovery-jobs.ts:87-99`). `discovery-worker.int-spec.ts` green. The new pool timeout can only fail the gate read before spend (see above). |
| 10 | PASS | `deferIfNotAllowed` and `hideIfHidden` still run before `readControl` and the gateway (`posting-evaluator.ts:66-73`). The semaphore wraps the whole call and does not reorder it. |
| 11 | PASS | **Re-verified after the SEC-601 fix.** Same key and session lock (`discovery.repository.ts:256`, `tenant-database.ts:117`). The slot is taken outside the lock. The committed CHK-11 test passes (`not_claimed`, 1 request, 1 reservation). sec2's 8-on-one probe stands. |
| 12 | PASS | Unchanged `waitingIds` and `spendTick`. |
| 13 | PASS | Unchanged contracts (`packages/` diff empty). |
| 14 | PASS | `TIER[a.family]` unchanged. The new `storedFamily` uses `safeParse`, not an object lookup. |
| 15 | PASS | Unchanged migration. `role-relevance-migration.epic-0006` green. |
| 16 | PASS | Unchanged strict body. |
| 17 | PASS | `posted-date.ts` unchanged. `posted-date.spec.ts` in the unit run. |
| 18 | PASS | Unchanged (r0 TZ probe stands). |
| 19 | PASS | **Now tested**: 100-posting source, 99 dated, 1 undated, the read does not fail. |
| 20 | PASS | Unchanged (r0 ReDoS probe stands). |
| 21 | PASS | **Now tested**: `__proto__`, `constructor` and `prototype` keys in source items (Remote OK too), criteria and Check again input; `Object.prototype` clean. |
| 22 | PASS | No new date parsing in the delta. |
| 23 | PASS | Unchanged gates. |
| 24 | PASS | Unchanged `visibilityContext`. |
| 25 | PASS | The delta adds no `sql.lit` or `sql.raw`. The reconcile query is Kysely builder, all bound. |
| 26 | PASS | Unchanged. The suites run as the runtime role with forced RLS (`ja_runtime` confirmed). |
| 27 | PASS | Unchanged. |
| 28 | PASS | `0020` unchanged. |
| 29 | PASS | `0020` unchanged. `row-level-security.int-spec.ts` green. |
| 30 | PASS | **Now tested**: 0 and 2 matches refuse and roll back; exactly 1 changes only `candidate_posting_status_check`. |
| 31 | PASS | `0020` unchanged. |
| 32 | PASS | `0020` unchanged. |
| 33 | PASS | Unchanged. |
| 34 | PASS | Unchanged. |
| 35 | PASS | `docker-compose.yml` unchanged since `bb4d6f9`. |
| 36 | PASS | The delta adds no log lines that touch config or keys. The existing evaluator logs carry IDs and the error *name* only. |
| 37 | PASS | Secret scan of `git diff bb4d6f9 8e9c258` (`sk-ant-`, `-----BEGIN`, `AKIA`, `ghp_`, `xox[bp]-`, `AIza`, `password[=:]`): no match outside the quoted r0 table text. This file was scanned before commit. |
| 38 | PASS | `deferIfNotAllowed` is still first inside the lock. A non-Operator's slot is held only for the gate (no model call). `role-relevance-board…:279` green. |

### Authentication and authorization review

The delta changes no authentication or authorization:
- Sessions, CSRF, `AuthGuard`, `CandidateScope` and RLS are unchanged.
- The semaphore is process-global, not per Candidate. That is acceptable: it holds no Candidate data, and a non-Operator's slot is released after the gate.
- The CR-1 reconcile writes a shared posting fact (the r4 design). It now writes less: only within the lead and management pair, or when the family is null. This narrows one Candidate's influence over what other Candidates see.

No bypass found.

### Secrets and credentials review

No new secret, environment variable or config surface. `POOL_CONNECTION_TIMEOUT_MS` is a code constant. The r0 table (`ANTHROPIC_API_KEY` env-only in api and worker, owner and runtime DB URLs kept separate, synthetic test keys) stands unchanged.

### Dependency and supply chain risks

No new dependencies: the lockfile and every `package.json` are unchanged. The semaphore is 41 lines of hand-written code and pulls in no library. Versions in use: `pg-pool` 3.14.0 and `pg` 8.23.1. `connectionTimeoutMillis` is a long-standing pg-pool option.

### Data handling and privacy

Nothing new is collected. The reconcile reads and writes `job_posting.role_family`, a public job fact. The logs added in this epic carry IDs, counts and error names only.

### Security checklist

- [x] TLS unchanged; no new route.
- [x] Secrets only in env (CHK-35..37).
- [x] Dependency scan: no new packages.
- [x] Input validation (CHK-2, 13..22), now with committed regression tests.
- [ ] Rate limiting on paste and Check again (SEC-602, accepted risk TM-03).
- [x] Access control and tenancy (CHK-1, 3, 9, 23..26, 33, 38).
- [x] RLS integrity after migration (CHK-28..32).
- [x] Spend safety (CHK-6, 10..12).
- [x] **Availability: concurrent evaluations cannot deadlock the api pool (SEC-601 resolved). Pool waits are bounded at 10 s.**
- [ ] Recovery of stale `checking` rows (SEC-604, Low): runbook note now, code fix next slice.
- [x] Logging: IDs and counts only.
- [ ] Backups: a verified backup before `0016`→`0020` is a DevOps runbook step. Not verifiable in code.

### Overall risk rating

**Low.** The one High finding (SEC-601) is fixed with a bounded, leak-free semaphore and a fail-fast pool wait. Regression tests, the sec2 red→green and my 40-evaluation probe back the fix, and TM-04 exclusivity is intact. Every CHK-1..38 passes, and the five controls that were proven only by probe in r0 now have committed tests. What remains is availability housekeeping, not a security exposure:
- SEC-604: a rare stale "Checking" row with no in-app retry.
- SEC-602: no rate limit, which the spend ceiling bounds.

### TL;DR for the engineering manager

The repair fixed the blocking issue. Bursts of pasted links no longer hang the api. I ran 40 evaluations at once alongside 10 Check again presses, and everything finished in about half a second while health checks stayed fast. The CR-1 change also stops one person's evaluation from hiding a posting for everyone else. All 38 threat-model checks pass, and the controls that earlier relied on my manual probes now have permanent tests.

One small issue remains. A posting can stay "Checking" with no retry button in two cases: the database is briefly overloaded at the start of an evaluation, or the api restarts while pastes are still queued. It costs no money and exposes no data. It should be documented, and fixed next slice so Check again can pick up stale "Checking" rows.

Recommendation: **cleared for release from a security standpoint**, with SEC-604 and SEC-602 documented. This is not a merge or deploy authorization.

### Cost reporting

Mode: reporting_only. Estimate unavailable: this session has no pricing or attempt telemetry. Actual cost unavailable.

### Blockers

None. Follow-ups, not blockers:
- backend-engineer: SEC-604. Reclaim stale `checking` rows, fix the paste-path failure marking, add a regression test, and correct the "Repair wave 2" note in `backend-spec.md`.
- devops: add the SEC-604 recovery step to the runbook until the fix lands.
