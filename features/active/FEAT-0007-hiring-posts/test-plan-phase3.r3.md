# EPIC-0007 Phase 3: QA gate (run epic-0007-p3b, r3)

- **Candidate:** `feat/epic-0007-phase3` at `186ae68de2b042838ba8a98d6967117795307777`, worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0007-p3`. Parent `17c1a3a`. The tree was clean before and after the gate (`git status --short`: 0 lines). HEAD did not change.
- **Verifier:** a fresh QA gate session. It wrote no product code or tests and ran no earlier gate. It added no tests and made no commits. One control run put back the `17c1a3a` version of the test file for a single command, then reverted it with `git checkout`. The tree was clean afterwards.
- **Inputs:** `qa-gate.r2.md` (run epic-0007-p3), `backend-fix.md` (run epic-0007-p3b), `design-review-phase3.md` (r2 re-check: B-3 Pass, no blockers).
- **Environment:** macOS shared host, Node v26.6.0, Docker 29.9.2 (isolated Postgres), Playwright Chromium, `retries: 0`. Load average 6 to 30 during the gate.
- **Logs:** `.runs/epic-0007-p3b/reports/qa-logs/`. Hashes are in the evidence index.

## Verdict

| Check | Verdict | One line |
|---|---|---|
| A. P3-G-07 | **Resolved** | The diff is test-only: one query in P3-4d gains a database filter, and the expected value stays `0`. The 4-file Hiring api subset passed 5 of 5 (236/236 each). A control with the old query failed at the same load (`expected 2 to be +0`). |
| B. No other change; affected scenarios | **Pass** | `17c1a3a..186ae68` is one commit touching one test file. The r2 verdicts for the other 9 findings carry over. The `@phase3` scenario map is byte-identical to r2 (SHA-256 `d5e9603a715f`). |
| C. Regression | **Pass on isolated rerun** | Turbo: 11 of 12 tasks. api 6885/6885 (P3-4d included), contracts 828/828, all typecheck and lint pass. web: 8 tests failed with `Test timed out in 5000ms` in 5 files. Those 5 files pass alone (296/296), and the full web suite passes alone (2571/2571). |
| D. E2E | **Pass** | Full E2E 236/236, 0 retries. HAF-05 `--repeat-each=10`: 10/10. |

**Definition of done:** met on `186ae68`. No open findings and no blockers. This report authorizes neither merge nor deployment.

## A. P3-G-07

`git diff 17c1a3a..186ae68` changes `apps/api/test/hiring-posts-security.int-spec.ts` only (3 insertions, 1 deletion). In P3-4d:

- the `pg_locks` query adds `and database = (select oid from pg_database where datname = current_database())`;
- two comments explain why;
- `expect(rows[0]!.n).toBe(0)` is unchanged.

**The scoping is legitimate.** Each integration file gets its own database from the template, so every session in that database (the app pool, `database.db`, the file's admin clients) belongs to this file. The filter removes only locks held by other files in their own databases. A lock left by the registration in this file's database is still counted. The author's mutation check shows this (`expected 1 to be +0`, `.runs/epic-0007-p3b/reports/logs/mutation-held-lock.log`). The query matches the diagnostic patch proposed in r2 (`logs-r2/p3-4d-diagnosis.patch`). The assertion is not weakened.

| Run | Command (apps/api) | Time UTC | Load | Exit | Result | Log |
|---|---|---|---|---|---|---|
| ×5 | `npx vitest run --project integration test/hiring-posts-security.int-spec.ts test/qa-hiring-registration.int-spec.ts test/qa-hiring-isolation.int-spec.ts test/hiring-posts.int-spec.ts` | 13:17–13:19 | 15–21 | 0 ×5 | 4 files, **236/236** each run | subset-1..5.log |
| Control | same, with the `17c1a3a` test file put back temporarily | 13:19 | ≈19 | 1 | 1 failed, 235 passed: P3-4d `expected 2 to be +0` | control-old-oracle.log |

The control shows that the parallel overlap still happened at this load, so 5 of 5 passes are evidence of the fix, not of a quieter host.

## B. Change scope and affected scenarios

- `git log --oneline 17c1a3a..HEAD`: one commit, `186ae68 test(api): ... P3-4d counts registration advisory locks in its own database only`.
- `git diff --stat 17c1a3a..HEAD`: 1 file, `apps/api/test/hiring-posts-security.int-spec.ts`. No product, contracts, e2e, web or configuration file changed.
- So the r2 verdicts carry over unchanged: G-01 to G-06, B-1, B-2 and B-3 (B-3 visual verdict: Designer r2 re-check Pass on `17c1a3a`, with no product change since).
- **`@phase3`:** `node .runs/epic-0007-p3/reports/tools/gate/scenario-map.mjs epics/active/EPIC-0007-hiring-posts/gherkin <worktree>` exited 0. Its output is identical to r2 (SHA-256 `d5e9603a715f...`): 204 scenarios, 199 cited by ID, and the same 5 covered as in r1/r2. Every citing file passes in this gate: api in turbo, web alone, e2e in the full run.
- **`@phase1` / `@phase2` regression:** the Phase 1 r1 E2E IDs plus OUT3-01, OUT3-02 and HSL-06b pass in the full E2E run. The web and api suites they cite pass (web 2571/2571 alone, api 6885/6885 in turbo).

## C. Regression

| Command (cwd) | Time UTC | Load | Exit | Result | Log |
|---|---|---|---|---|---|
| `pnpm turbo run typecheck lint test --concurrency=1 --force --continue` (worktree) | 13:19–13:27 | 21 → 30 | 1 | **11 of 12 tasks.** All typecheck and lint pass. contracts 828/828. api 208 files, **6885/6885**. web 2563/2571: 8 failures, all `Test timed out in 5000ms`, in application-detail (1), blocked-applications (1), hiring-posts (HP:277), job-criteria-settings (2), postings-paging-filter (WEB-26, WEB-27, WEB-28). | regression.log |
| `npx vitest run --maxWorkers=1 <the 5 failing files>` (apps/web) | 13:27–13:29 | ≈22 | 0 | 5 files, **296/296** | web-failed-files-alone.log |
| `npx vitest run --maxWorkers=1` (apps/web) | 13:29–13:38 | 22 → 6 | 0 | **127 files, 2571/2571** | web-alone.log |

The web timeouts are host load: none of the files changed since `17c1a3a`, no product code changed, and all pass alone. The set differs from r2's set, which also points to load. The r2 api perf p95 failure did not recur.

## D. E2E

| Command (worktree) | Time UTC | Load | Exit | Result | Log |
|---|---|---|---|---|---|
| `pnpm --filter @eve/e2e e2e` | 13:38–13:42 | 7–10 | 0 | **236 passed** (4.0 min), 0 failed, 0 retries | e2e-full.log |
| `pnpm --filter @eve/e2e exec playwright test -g "HAF-05 " --repeat-each=10` | 13:42 | ≈7 | 0 | **10/10 passed** | haf05-x10.log |

Real stack: Vite web, the built api, isolated Postgres in Docker, the loopback feed stand-in (declared third-party double), and an outbound stub that blocks every other host. First-party boundaries are not mocked.

## Blockers and repair handoff

None. P3-G-07 is closed by test-only commit `186ae68`, verified above.

## Edge cases, risk areas, coverage gaps

Unchanged from `qa-gate.md`, r1 and r2. Other tests that read cluster-wide catalogs (`pg_locks`, `pg_stat_activity`) can interfere across parallel files the same way; `test/support/lock-wait.ts` already filters by holder pid.

## Regression safety net

Unchanged from r2, plus the 4-file Hiring api subset run together (now green).

## Evidence index (`.runs/epic-0007-p3b/reports/qa-logs/`, SHA-256 prefix)

| Log | Content | SHA-256 prefix |
|---|---|---|
| subset-1..5.log | 4-file Hiring api subset ×5, 236/236 | 7eb06137ad20, 437879c6e3d4, 602ba7465638, 16bc48960d4b, c83d486570e0 |
| control-old-oracle.log | Subset with the `17c1a3a` test file, P3-4d fails | 1c9fa2b72f72 |
| scenario-map-p3.md | `@phase3` map, identical to r2 | d5e9603a715f |
| regression.log | Full turbo | 40587c619ad5 |
| web-failed-files-alone.log | 5 timed-out web files alone, 296/296 | 778425be0d90 |
| web-alone.log | Web suite alone, 2571/2571 | 60a7a708288b |
| e2e-full.log | Full E2E, 236/236 | 8ee9e48c1a56 |
| haf05-x10.log | HAF-05 ×10, 10/10 | 46b868bd7b14 |

## TL;DR for downstream agents

- **HEAD:** `186ae68` (`17c1a3a` plus one test-only commit).
- **P3-G-07:** resolved. The P3-4d query is scoped to the file's own database, the expected value is still 0, the subset passed 5/5, and the old query still fails under the same load.
- **Other findings:** the r2 verdicts carry over, because nothing else changed. The Designer r2 re-check passed.
- **Regression:** api 6885/6885 and contracts 828/828 in turbo. Web passes alone, 2571/2571, after 8 load timeouts in turbo.
- **E2E:** 236/236. HAF-05 ×10: 10/10.
- **Blockers:** none.
- **Next:** Security candidate review and a fresh independent code review on `186ae68`. The diff since `17c1a3a` is test-only, so the controller decides whether reviews done on `17c1a3a` carry over.

## Cost

Mode `reporting_only`. Whole-feature estimate: **Estimate unavailable**. Actual cost: **Actual cost unavailable** (no pricing or telemetry in this session).
