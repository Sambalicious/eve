# EPIC-0007 Phase 3: QA gate recheck (r2)

- **Candidate:** `feat/epic-0007-phase3` at `17c1a3a226e9cfebb4f214e1eb193f8b2737095e`, worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0007-p3`. The tree was clean before and after the gate (`git status --short`: 0 lines), and HEAD did not change.
- **Verifier:** a fresh QA gate session. It wrote no product code and none of the tests, and it ran neither earlier gate. It added no tests and made no commits. Diagnostic patches were applied only for the duration of single commands, then reverted with `git checkout`. Each revert was confirmed by a clean tree.
- **Inputs:** gherkin r6, api-contract.r1, copy-deck.r3, owner-decisions, threat-model.r1, design-spec.r3 (item 1, B-3), design-review-phase3 (r1 re-check), qa-gate.md, qa-gate.r1.md, frontend-fix.md, frontend-fix-2.md, qa-tests.md (Repair wave 1).
- **Environment:** macOS shared host, Node v26.6.0, Docker 29.9.2 (isolated Postgres), Playwright 1.64.1 Chromium, `retries: 0`. Load average 8 to 20 during the gate.
- **Logs:** `.runs/epic-0007-p3/reports/logs-r2/`. Hashes are in the evidence index.

## Verdict

| Check | Verdict | One line |
|---|---|---|
| A. Findings (9) | **9 of 9 resolved** | G-01 to G-05, B-1 and B-2 are unchanged since c8d6849: the diff touches no test file they depend on, and no api, e2e or contracts file. G-06 is fixed: HAF-05 passed 20/20 twice, while a control with the old focus code failed 2/20 at the same load. The new component test fails on c8d6849 code. B-3 is structurally correct; the Designer owns the visual verdict. |
| B. Affected scenarios | **Pass** | Every `@phase3` scenario maps to a passing test (204 total, 199 cited by ID, 5 covered as in r1). The `@phase1`/`@phase2` regression E2E passes in both full runs. |
| C. Regression | **Pass on isolated rerun, with 1 new test defect** | Full turbo: 10 of 12 tasks pass. The 10 web failures are 5 s timeouts and pass alone (6 files 364/364, then the full web suite 2571/2571). The api perf p95 failure passes alone. **P3-4d** fails deterministically when its file runs in parallel with other Hiring files. This is a test-oracle defect (new **P3-G-07**), not a product defect. |
| D. Full E2E | **Pass twice** | 236/236 and 236/236, with 0 retries. |

**Definition of done:** product behaviour is verified on `17c1a3a`. One open item remains: **P3-G-07**, a test defect in `hiring-posts-security.int-spec.ts` P3-4d. I did not change that test; the controller routes it to the test owner for an approved correction (see Blockers). The test and the api code are both unchanged since c8d6849, and P3-4d passed in the r1 full run. Its failure here depends on ordering, not on this repair. This report authorizes neither merge nor deployment.

## A. Findings

Diff inspected: `git diff c8d6849..17c1a3a`. It changes 6 files, all under `apps/web`:

- `hiring-alert-feeds-section.tsx`
- `hiring-post-list.tsx`
- `preview/scenarios.ts`
- three web test files

`git diff --stat c8d6849..17c1a3a -- apps/api apps/e2e apps/contracts` is empty.

| ID | Verdict at 17c1a3a | Evidence |
|---|---|---|
| P3-G-01 | **Resolved, still** | Unchanged test. In the regression log, `qa-hiring-scheduled-read` passes. |
| P3-G-02 | **Resolved, still** | Unchanged test. `qa-hiring-registration` passes in the regression run and in all 5 parallel subset runs. |
| P3-G-03 | **Resolved, still** | E2E HAF-03 is unchanged and passes in both full runs. |
| P3-G-04 | **Resolved, still** | E2E HAF-16 is unchanged and passes in both full runs. |
| P3-G-05 | **Resolved, still** | OUT3-01, OUT3-02 and HSL-06b pass in both full runs. Nothing changed for the retired tests. |
| P3-B-1 | **Resolved, still** | `verify-alert-source-dialog.tsx` is unchanged. The 4 P3-B component tests pass within the 233/233 affected-file run. HAF-04 and HAF-07 (`dateField().toBeFocused()`) pass in both full E2E runs. |
| P3-B-2 | **Resolved structurally, still** | `stack-post-list.tsx` is unchanged. The only change in this area is the added `meta` slot in `ROW_PARTS`. The P3-B-2 guards pass, and the Stack guard now also asserts that no `line-clamp` class is present. |
| **P3-G-06** | **Resolved** | See below. |
| **P3-B-3** | **Resolved structurally. The Designer owns the visual verdict.** | See below. |

### P3-G-06: review of the fix

- **Code:** after a first record, `close(saved)` sets `focusUrlPending`. An effect on `[focusUrlPending, recorded]` focuses `formRef.current?.urlInput()` once it exists, then clears the flag. The form ref is attached during commit, before effects run, so the effect that follows the render that mounts `RegisterFeedForm` sees the input. Focus no longer depends on the order of frames and timers.
- **Unchanged paths:** Update, Cancel and Escape still use an rAF to focus an opener that is already mounted.
- **Residual risk (noted by the author, accepted as low):** the flag survives a save whose refetch returns `verification: null`. Only a server contradiction can produce that response.
- **The new component test fails on the old code.** I put the c8d6849 version of `hiring-alert-feeds-section.tsx` under the HEAD tests and ran `pnpm --filter @eve/web exec vitest run src/app/__tests__/hiring-alert-feeds.test.tsx -t "P3-G-06"`. It exited 1 with `toHaveFocus`, and focus was on `<body>` (1 failed, 71 skipped). After the revert, the 4 affected files pass 233/233 (exit 0, `web-affected-head.log`).
- **HAF-05 on the real stack:**

| Run | Code | Command (worktree) | Load | Exit | Result | Log |
|---|---|---|---|---|---|---|
| ×20 #1 | 17c1a3a | `pnpm --filter @eve/e2e exec playwright test -g "HAF-05 " --repeat-each=20` | 8–12 | 0 | **20/20 passed** | haf05-x20.log |
| Control | 17c1a3a, with the c8d6849 focus code put back temporarily | same | 12–14 | 1 | **18 passed, 2 failed** | haf05-x20-control-c8d6849-focus.log |
| ×20 #2 | 17c1a3a | same | 13 | 0 | **20/20 passed** | haf05-x20-b.log |

The control matters because the host load (8–14) was lower than in r1 (≈26). At this load the old code still fails, so 40 of 40 passes on HEAD is evidence of the fix, not just a quieter host.

### P3-B-3: structural check

- `hiring-post-list.tsx` `ROW_PARTS.meta = "max-lg:line-clamp-2"`. This passes through the existing `parts.meta` slot on `p[data-slot="row-meta"]` (`stack-post-list.tsx:110`). The shared markup is unchanged, and `StackPostList` passes no `parts`. That matches design-spec r3 item 1, "Where" and "Where it does not apply".
- **The new "P3-B-3" test** (60-character label, 6 technologies) asserts:
  - the meta has `max-lg:line-clamp-2` and no plain `line-clamp-2`;
  - neither the meta nor the source has an `aria-label` or a `title`;
  - the meta text order is date, chips, "+2", then the full "from {label}".
- **The test fails without the clamp.** With the c8d6849 `hiring-post-list.tsx` under the HEAD tests, it exited 1 on `toHaveClass("max-lg:line-clamp-2")` (`p3b3-on-c8d6849-list.log`).
- **Stack posts guard:** the meta class contains no `line-clamp`. It passes.
- **Dev-only preview:** `preview/scenarios.ts` is imported only by `src/app/preview/main.tsx`.
- **Not verified by me:** I did not measure in a browser. The author reports rows C, D and E at 375px dropping from 8 lines to 7, with the clamp computed only below 1024px. Those counts and the screenshots in `design-shots/fix2-*` are for the Designer re-check (rows C, D and E at 375, plus one Stack long-label row).

## B. Affected scenarios

- **`@phase3`:** `node .runs/epic-0007-p3/reports/tools/gate/scenario-map.mjs epics/active/EPIC-0007-hiring-posts/gherkin <worktree>` exited 0. It reports 204 scenarios, 199 cited, 5 uncited. The map is unchanged from r1 (same SHA-256 prefix `d5e9603a715f`). The 5 uncited by ID are covered as in r1:
  - HP:222 and HP:256 by the `hiring-phase3-gate.test.tsx` "(r6)" describes, which pass in web-alone;
  - OUT:134 by construction;
  - OUT:174 by this regression run;
  - OUT:197 by the E2E outbound stub and the api `outbound.urls == []` guards.
- **Result:** every citing file passes in this gate, either in the turbo run or rerun alone. HAF:379 is now stable (A).
- **`@phase1` and `@phase2` regression:** the 71 E2E IDs from the Phase 1 r1 coverage table pass in both full runs, plus the r5 replacements OUT3-01, OUT3-02 and HSL-06b. The web and api suites those rows cite pass: web 2571/2571 alone, api 6883/6885 in turbo, with both failures accounted for in C.

## C. Regression

| Command (cwd) | Time UTC | Load | Exit | Result | Log |
|---|---|---|---|---|---|
| `pnpm turbo run typecheck lint test --concurrency=1 --force --continue` (worktree) | 21:38–21:46 | 12 → 20 | 1 | **Tasks 10 of 12 successful.** All typecheck and lint pass. contracts 828/828. api 6883/6885 (P3-4d; `performance.epic-0006` p95 369 ms > 300). web 2561/2571: 10 failures, all `Test timed out in 5000ms`, in 6 files: activation-gate, hiring-posts (HP:277, HP:289), job-criteria-postings ×2, job-criteria-settings ×3, postings-paging-filter, stack-posts-page. | regression.log |
| `npx vitest run --maxWorkers=1 <the 6 failing files>` (apps/web) | 21:50 | 10–15 | 0 | 6 files, **364/364** | web-failed-files-alone.log |
| `npx vitest run --maxWorkers=1` (apps/web) | 21:52–21:59 | 9 | 0 | **127 files, 2571/2571** | web-alone.log |
| `npx vitest run --project integration test/hiring-posts-security.int-spec.ts test/performance.epic-0006.int-spec.ts` (apps/api) | 21:47 | 11–18 | 0 | 2 files, **23/23** | api-alone.log |
| `npx vitest run --project integration test/hiring-posts-security.int-spec.ts test/qa-hiring-registration.int-spec.ts test/qa-hiring-isolation.int-spec.ts test/hiring-posts.int-spec.ts` (apps/api), ×5 | 21:48–21:55 | 10–18 | 1 ×5 | **235/236 each time**, and P3-4d is the only failure in every run (`expected 2 to be +0`) | p3-4d-parallel-{1..5}.log |
| Same 4 files, ×3, with P3-4d's query limited to the test's own database (diagnostic patch, reverted) | 21:55–21:58 | ≈10 | 0 ×3 | **236/236 each time** | p3-4d-diagnosis-{1..3}.log, p3-4d-diagnosis.patch |

### P3-4d diagnosis (new P3-G-07)

- **What the test does:** P3-4d counts `pg_locks` rows with `locktype = 'advisory' and classid = FEED_REGISTRATION_LOCK_CLASS`.
- **Why that count is wrong:** `pg_locks` is cluster-wide. Every integration file gets its own database, but they all share one Postgres container (`vitest.config.ts`: "each file gets its own database from a template"), and files run in parallel.
- **Where the extra locks come from:** `qa-hiring-registration.int-spec.ts` HAF:186 and "the Stack posts registration takes the same per-Candidate lock first" both hold that same lock class on purpose, in their own database, while their tests run. When P3-4d runs at the same moment, it counts those locks: 2 in every failing run.
- **Proof:** adding `and database = (select oid from pg_database where datname = current_database())` makes the subset pass 3 of 3. So the registration leaves no lock held in its own database, which is the property P3-4d is meant to prove (threat-model P3-4, transaction-scoped lock).
- **Product side:** the product takes only `pg_advisory_xact_lock` for this class (`stack-posts.repository.ts:78`). The lock is released at commit.
- **Timing:** P3-4d passed in the r1 full run (`logs-r1/regression.log`) because the files happened not to overlap.

## D. Full E2E

| Run | Time UTC | Load | Exit | Result | Log |
|---|---|---|---|---|---|
| `pnpm --filter @eve/e2e e2e` #1 (worktree) | 21:59:23–22:03:31 | ≈9 | 0 | **236 passed** (4.1 min), 0 failed, retries 0 | e2e-run1.log |
| `pnpm --filter @eve/e2e e2e` #2 | 22:03:31–22:07:38 | ≈13 | 0 | **236 passed** (4.1 min), 0 failed, retries 0 | e2e-run2.log |

The stack under test is real:

- Vite web and the built api;
- isolated Postgres in Docker;
- the loopback feed stand-in, which is the declared third-party double;
- an outbound stub that blocks every other host.

First-party boundaries are not mocked.

## Blockers and repair handoff

### BLOCKER[qa]: P3-G-07. P3-4d counts advisory locks across the whole cluster, so it fails whenever another test file holds the same lock class

- **Owner:** the test owner of `apps/api/test/hiring-posts-security.int-spec.ts` (authored in `dae8529`, the Phase 3 api security tests).
- **Classification:** `test` defect. The oracle is wrong; the product is not.
- **Expected:** the threat-model.r1 P3-4 lock is transaction-scoped, so no lock of this class is held in the Candidate's database after a registration.
- **Actual:** the test fails with `expected 2 to be +0`. The 2 locks are held by other test files in their own databases.
- **Candidate:** `17c1a3a`, clean tree. The test and the api code are unchanged since c8d6849.
- **Reproduction** (apps/api), exit 1, failed 5 of 5:
  `npx vitest run --project integration test/hiring-posts-security.int-spec.ts test/qa-hiring-registration.int-spec.ts test/qa-hiring-isolation.int-spec.ts test/hiring-posts.int-spec.ts`
- **Evidence:** `logs-r2/p3-4d-parallel-*.log`, `p3-4d-diagnosis.patch`, `p3-4d-diagnosis-*.log`, `regression.log`.
- **Proposed correction (needs approval; not applied):** limit the `pg_locks` query to the test's own database, as in `p3-4d-diagnosis.patch`. This keeps the assertion at `0`, so it does not weaken it.
- **Route:** controller → test owner. The change is test-only, then a QA rerun of `hiring-posts-security` together with the 3 other Hiring files. It needs no product, Designer or Security rework. If the controller accepts the patch, this gate's other evidence stays valid, because no product file changes.

No product blockers.

## Edge cases and risk notes

- Unchanged from `qa-gate.md` and r1.
- The focus-after-refetch risk from r1 is closed for HAF:379. The audit table in `frontend-fix-2.md` lists the other uses of the idiom; each targets an element that already exists. I spot-checked `feeds-list.tsx:54`: it falls back to the always-mounted `urlInput()`.
- Any cluster-global catalog read in an integration test (`pg_locks`, `pg_stat_activity`) can interfere with parallel files the same way. `test/support/lock-wait.ts` already filters by holder pid.
- The B-3 clamp hides the end of the source label on narrow screens. The full label stays in the DOM and in "Your feeds" (spec r3).

## Regression safety net

Unchanged from `qa-gate.md`, plus:

- HAF-05 `--repeat-each=20` for any change to the Hiring feeds section;
- the 4-file Hiring api subset, once P3-G-07 is corrected.

## Evidence index (logs-r2, SHA-256 prefix)

| Log | Content | SHA-256 prefix |
|---|---|---|
| web-affected-head.log | 4 affected web test files at HEAD, 233/233 | 1522de36329a |
| p3b3-on-c8d6849-list.log | P3-B-3 test against the old list code, fails | a6c712b97c88 |
| haf05-x20.log | HAF-05 ×20 at HEAD, 20/20 | 7758dea20608 |
| haf05-x20-control-c8d6849-focus.log | Control with the old focus code, 18/20 | 916da2ae3259 |
| haf05-x20-b.log | HAF-05 ×20 at HEAD, 20/20 | a4d873c8a05f |
| regression.log | Full turbo | 1c019e7144da |
| web-failed-files-alone.log | 6 failing web files alone | b9fd66df215d |
| web-alone.log | Web suite alone | 3e1505e91cc0 |
| api-alone.log | P3-4d file and perf spec alone | 203752b441ac |
| p3-4d-parallel-1..5.log | Parallel subset ×5, P3-4d fails | b4cc7253e2eb, 666711e2d6d2, 8507d36bc030, 2b67e77e4883, c687d23bd6ae |
| p3-4d-diagnosis.patch | Database-scoped query (diagnostic, reverted) | 1522292c7189 |
| p3-4d-diagnosis-1..3.log | Subset with the patch, 236/236 | 5a470a96919e, 381ff83620d1, bd08dd0a0f61 |
| e2e-run1.log, e2e-run2.log | Full E2E | 16abfbccf11a, 3c3e130ce302 |
| scenario-map-p3.md | `@phase3` map | d5e9603a715f |

The component check for P3-G-06 against the old code was captured from the terminal: exit 1, 1 failed and 71 skipped, `toHaveFocus` received `<body>`. It has no separate log.

## TL;DR for downstream agents

- **HEAD:** `17c1a3a`.
- **Findings:** all 9 resolved.
  - G-01 to G-05, B-1 and B-2 are still resolved.
  - G-06 is fixed: HAF-05 passed 20/20 twice, against 18/20 for the old-code control at the same load. The new component test fails on the old code.
  - B-3 is structurally correct (Hiring only, below 1024px, full label in the DOM); its test fails without the clamp. The Designer owns the visual verdict.
- **Scenarios:** all `@phase3` scenarios are mapped and passing.
- **Regression:** passes on isolated rerun (web 2571/2571; api perf spec and P3-4d file alone, 23/23).
- **E2E:** 236/236 twice.
- **New finding:** **P3-G-07**, a test defect. P3-4d's `pg_locks` count is cluster-wide and fails when it runs in parallel with other Hiring files. It needs a test-only fix that has a proven patch but no approval yet. It is not a product blocker.
- **Next:** the controller routes P3-G-07 to the test owner. In parallel: Designer re-check (B-3 rows C, D and E at 375, plus one Stack row), Security candidate review, and a fresh independent code review on `17c1a3a`.

## Cost

Mode `reporting_only`. Whole-feature estimate: **Estimate unavailable**. Actual cost: **Actual cost unavailable** (no pricing or telemetry in this session).
