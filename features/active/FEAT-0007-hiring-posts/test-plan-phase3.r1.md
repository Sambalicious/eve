# EPIC-0007 Phase 3: QA gate recheck (r1)

- **Candidate:** `feat/epic-0007-phase3` at `c8d68496898c848d4164fe476f59cb1f9210f063`, worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0007-p3`. The working tree was clean before and after the gate (`git status --short`: 0 lines). HEAD did not change.
- **Verifier:** a fresh QA gate session. It wrote no product code, wrote none of the tests, and did not run the first gate. It added no tests and made no commits.
- **Inputs:** gherkin r6, api-contract.r1, copy-deck.r3, design-spec.r2, owner-decisions, threat-model.r1, qa-gate.md, frontend-fix.md, qa-tests.md "Repair wave 1", and design-review-phase3.md (B-1, B-2).
- **Logs:** `.runs/epic-0007-p3/reports/logs-r1/`. Each log is listed in the evidence table with its SHA-256 prefix.

## Verdict

| Check | Verdict | One line |
|---|---|---|
| A. Finding rechecks | **7 of 7 resolved** | G-01 to G-05 are fixed without weakening any assertion. B-1 is proven by 4 component tests. B-2 has structural guards and plausible line counts; the Designer re-check owns its visual verdict. |
| B. HAF-05 | **Fail: product race (new P3-G-06, `code`, frontend)** | It failed 4 of 20 with `--repeat-each=20`. Instrumentation shows that when the focus callback runs, the registration form is not yet mounted, so focus stays on `<body>`. The race existed before B-1: 2 of 20 also fail at `53d2576`. |
| C. Affected scenarios | **Pass, except HAF:379 (G-06)** | Every `@phase3` scenario maps to a passing test. Every E2E test the Phase 1/2 gate cited passes, except HV1-01 and HSL-06, which r5 retired and which have replacements. |
| D. Regression | **Pass, by rerun alone** | Full turbo: 10 of 12 tasks pass. All 104 failures were timeouts or timing budgets at load average 14 to 34. Rerun alone, web passes 2569/2569 and the api perf spec passes 2/2. |
| E. Full E2E | **Pass twice, but not stable** | 236/236 in run 1 and 236/236 in run 2 (retries 0). HAF-05 passed in both full runs and fails intermittently when repeated (B). |

**Definition of done: not met.** HAF:379 "focus moves to the Feed URL field" (design-spec r2 H6b step 6) is intermittently false in the real browser. This is a product defect, so its route is frontend. Every other required check passes on this candidate.

## A. Finding rechecks

Commands: `git diff 53d2576..c8d6849 -- apps/e2e apps/api/test apps/web/src/app/__tests__` and `git diff 53d2576..09bca44 -- apps/web/src`.

| ID | Verdict | Evidence |
|---|---|---|
| P3-G-01 | **Resolved** | `qa-hiring-scheduled-read.int-spec.ts` `scheduledRun()` now calls `StackPostsJobs.runScheduled()` (api-contract.r1 "Scheduled read"). The try/catch is kept because `runScheduled` rethrows a Stack posts error after the Hiring reads. No assertion changed. In the regression run: `✓ test/qa-hiring-scheduled-read.int-spec.ts (25 tests)`. |
| P3-G-02 | **Resolved** | `problems()` now uses `error?.fieldErrors ?? []`. The race assertions still require one `[201, []]` and one 400 with the specific problem. In the regression run: `✓ test/qa-hiring-registration.int-spec.ts (60 tests)`. |
| P3-G-03 | **Resolved, not weakened** | HAF-03 reads the dialog text while the dialog is open, and asserts the dialog has no `#alert-feeds` link. It then cancels, waits for the dialog to close, and reads the section. The forbidden-text loop runs on both texts, and the section's `#alert-feeds` count-0 check is kept. The check is now stricter, because it covers the dialog's links too. It passed in E2E runs 1 and 2. |
| P3-G-04 | **Resolved, not weakened** | HAF-16, 11th feed: asserts C-HP-FEED-ERR-LIMIT, the kept URL and label, an enabled Add button, 0 browser POSTs to `HIRING_FEEDS_PATH` (recorded from before the click, with a 500 ms settle), 0 requests to the stand-in, and 10 stored feeds. This matches HAF:266 ("no request was made") and design-spec r2 B3 step 8. The server-side 400 `limit_reached` remains covered in `qa-hiring-registration` "cap" (passing). It passed in runs 1 and 2. |
| P3-G-05 | **Resolved** | HV1-01 and HSL-06 are retired with comments citing Gherkin r5 point 1. Their replacements pass: OUT3-01 (HV:104 r5) and OUT3-02 (HSL:89 r5). HSL-06's link assertions continue as HSL-06b (HSL:82 r5: href, target and rel), which passes. Only the removed scenario's assertions were dropped (C-HP-ALERTQ-HOWTO present, HOWTO-FEEDS absent), and r5 removed both. HV1-06 was relabelled HV:291 r5 and its body is unchanged. The other title and comment edits (hiring-view.phase2, outbound phase3) change labels only. |
| P3-B-1 | **Resolved (code and component)** | `VerifyAlertSourceDialog` passes `dateRef` as Base UI `initialFocus`. Both lists use this one component. 4 component tests pass, each asserting that the date field has focus and Close does not: Hiring Record, Hiring Update, Stack Record verification, Stack Update verification (`-t "P3-B"`, 6/6 passed). E2E HAF-04 and HAF-07 now assert `dateField().toBeFocused()` and pass in both full runs. |
| P3-B-2 | **Resolved structurally; Designer owns the visual verdict** | The meta is one inline `<p data-slot="row-meta">` (not flex). Hiring title and badge rows get `max-lg:flex-nowrap`. The source "·" is `max-lg:hidden`. The guards in `hiring-posts.test.tsx` (worst case: 2-line title, 6 technologies; plus a no-tech row) and `stack-posts-page.test.tsx` (Stack posts row has no Hiring nowrap) pass. The reported Chromium counts are plausible: removing per-item flex wrapping turns a 3-line meta into 2 lines, and keeping the badges beside the 2-line title saves the badge line. 9→7 and 8→7 match that arithmetic, and the counts are internally consistent (194 px for 7 lines at a 24 px meta line height). I did not measure in a browser. The existing N-2 separator test and `getByText("from React posts")` pass unchanged. |

No assertion was weakened beyond what Gherkin r5/r6 changed.

## B. HAF-05 investigation

### Runs

| Run | HEAD | Command (cwd) | Exit | Result |
|---|---|---|---|---|
| Full E2E 1 | c8d6849 | `pnpm --filter @eve/e2e e2e` (worktree) | 0 | HAF-05 ✓ |
| Full E2E 2 | c8d6849 | same | 0 | HAF-05 ✓ |
| Repeat ×20 | c8d6849 | `pnpm --filter @eve/e2e exec playwright test -g "HAF-05 " --repeat-each=20` | 1 | **16 passed, 4 failed** (repeats 0, 1, 12, 15). Load average ≈26. |
| Repeat ×20, before B-1 | 53d2576 (scratch worktree) | same | 1 | **18 passed, 2 failed**, same assertion. Load average ≈20. |
| Instrumented ×20 | c8d6849 plus a 2-line debug patch (scratch only, reverted, worktree removed) | same | 1 | 17 passed, 3 failed |

All 4 failures at c8d6849 are the same: `hiring-alert-feeds.phase3.spec.ts:132`, `expect(feedUrlField()).toBeFocused()`, received "inactive" for 10 s. The Feed URL input exists and is visible. The earlier steps all passed: PUT 200 with CSRF, the toast, the dialog gone, the recorded line, and "Your feeds". Traces and screenshots are in `logs-r1/haf05-test-results/*/trace.zip`.

### Root cause (product)

`HiringFeedsBody.close()` (`apps/web/src/features/manage-alert-feeds/ui/hiring-alert-feeds-section.tsx:55-61`) runs from the mutation's `onDone`. It sets the dialog closed, then in one `requestAnimationFrame` calls `formRef.current?.focusUrl()`. The form only exists in the recorded branch. That branch renders after the React Query cache update reaches the component, and TanStack's notifyManager delivers that update with `setTimeout(0)`. Nothing orders that macrotask before the animation frame.

The instrumentation (`logs-r1/haf05-instrumentation.patch`) recorded the state inside that rAF callback and again 500 ms later:

- passing runs, 17 of 17: `form;after500:INPUT#…-url`;
- failing runs, 3 of 3: `noform;after500:BODY#`, and `document.hasFocus()` was true.

So in every failure `formRef.current` was null when the callback ran. The optional chain silently skipped the focus call, and focus fell to `<body>`. It never moves later. This is not slowness: even after the form mounted, nothing focused it.

The race existed before B-1 (2/20 at `53d2576`). B-1 neither causes nor fixes it. It shows more often under host load. The component test "HAF:379 / HP:381" passes because jsdom's timer and rAF ordering differs from the browser's. Classification: **code, frontend-engineer**. The test is correct and matches HAF:379 and H6b step 6.

## C. Affected scenarios

- **`@phase3` (r6):** `node .runs/epic-0007-p3/reports/tools/gate/scenario-map.mjs epics/active/EPIC-0007-hiring-posts/gherkin <worktree>` reports 204 scenarios, 199 cited. The 5 uncited by ID are covered as follows:
  - HP:222 and HP:256 by `hiring-phase3-gate.test.tsx` "(r6)" describes (passing, web alone);
  - OUT:134 by construction, as in the first gate;
  - OUT:174 by this regression;
  - OUT:197 by the E2E outbound stub and the api `outbound.urls == []` guards.
- **Mapping and results:** the scenario-to-test table in `qa-gate.md` still holds. The citing files that it marked failing now pass:
  - `qa-hiring-scheduled-read` 25/25;
  - `qa-hiring-registration` 60/60;
  - E2E HAF-03 and HAF-16.
- **Exception:** HAF:379 "focus moves to the Feed URL field" is intermittent in E2E (G-06). Its component test passes.
- **Regression `@phase1` and `@phase2`:** the E2E test IDs cited in the Phase 1 r1 gate's coverage table are 71 IDs. All passed in full run 2, except HV1-01 and HSL-06 (retired by r5; replaced by OUT3-01, OUT3-02 and HSL-06b, all passing). The web and api suites those rows cite pass: web alone 2569/2569 and api 6884/6885. The one api failure is a timing budget unrelated to Phase 1/2, and it passes alone. HV1-06 (HV:291 r5) passes in both rows.

## D. Regression

| Command (cwd) | Time (UTC) | Load | Exit | Result |
|---|---|---|---|---|
| `pnpm turbo run typecheck lint test --concurrency=1 --force --continue` (worktree) | 20:08–20:19 | 14 → 34 | 0 (turbo `--continue`) | **Tasks 10 successful of 12.** Every typecheck and lint passes. contracts 828/828. api 6884/6885: `role-relevance-perf.int-spec.ts` p95 budget, 3991 ms. web 2466/2569: 103 failed, of which 102 are `Test timed out in 5000ms`/`15000ms` and 1 is `approved-answers` "stores Profile links…" (a deep-equal on a test that timed out in the step before). |
| `npx vitest run --maxWorkers=1` (apps/web) | 20:22–20:36 | 16–28 | 0 | **127 files, 2569/2569 passed** |
| `npx vitest run --project integration test/role-relevance-perf.int-spec.ts` (apps/api) | 20:32 | 27–30 | 0 | 2/2 passed |

The regression run includes the new P3-B tests. Run alone: hiring-alert-feeds, stack-posts-alert-feeds, hiring-posts and stack-posts-page with `-t "P3-B"`, 6/6.

## E. E2E

| Run | Time (UTC) | Exit | Result |
|---|---|---|---|
| `pnpm --filter @eve/e2e e2e` #1 | 19:40:51–19:49:29 | 0 | **236 passed** (8.6 min), 0 failed, retries 0 |
| `pnpm --filter @eve/e2e e2e` #2 | 20:03:17–20:07:31 | 0 | **236 passed** (4.2 min), 0 failed, retries 0 |

236 = 237 − 2 retired + 1 HSL-06b. The real stack: Vite web, built api, isolated Postgres in Docker, and the loopback feed stand-in. First-party boundaries are not mocked, and the outbound stub blocks all other hosts.

## Blockers and repair handoff

### BLOCKER[frontend-engineer]: P3-G-06. After a first permitted-use save, focus intermittently stays on `<body>` instead of the Feed URL field.

- **Owner:** frontend-engineer.
- **Classification:** `code`, a product race.
- **Expected:**
  - HAF:379 "And focus moves to the Feed URL field";
  - design-spec r2 H6b step 6;
  - Accessibility "(r2) Permitted-use dialog": "after a first record, focus goes to Feed URL".
- **Actual:** in 4 of 20 runs at `c8d6849` and 2 of 20 at `53d2576`, focus is on `<body>` after the save, and the Feed URL input is never focused.
- **Mechanism:** `close()` calls `formRef.current?.focusUrl()` in a single rAF. `RegisterFeedForm` mounts only after the TanStack cache notification (`setTimeout(0)`) re-renders `HiringFeedsBody` into its recorded branch. When the rAF wins, the ref is null and the call is a no-op.
- **Candidate:** `c8d68496898c848d4164fe476f59cb1f9210f063`, clean tree.
- **Reproduction:** `pnpm --filter @eve/e2e exec playwright test -g "HAF-05 " --repeat-each=20` (worktree). Exit 1.
- **Evidence:**
  - `logs-r1/haf05-x20.log`, `haf05-x20-at-53d2576.log`, `haf05-instrumented-scratch.log` (FOCUSDBG lines);
  - `haf05-instrumentation.patch`;
  - traces in `logs-r1/haf05-test-results/`.
- **Required correction:** move focus once the form has mounted, rather than on a fixed frame. For example:
  - keep a pending "focus URL after record" flag that `RegisterFeedForm` (or an effect in `HiringFeedsBody`) consumes when the ref attaches; or
  - set the query data synchronously before closing, and retry until the ref exists.

  Then add a component test that delays the feeds re-render past the rAF, so it would have failed. Do not loosen HAF-05.
- **Route:** frontend fix, then QA reruns HAF-05 ×20 and the full E2E. Then Designer, Security and fresh code review on the changed candidate.
- **Related, not in scope:** the Stack posts `alert-feeds-section.tsx:88-91` refocuses its opener in an rAF. That button always exists, so it has no race.

## Edge cases and risk notes

- Unchanged from `qa-gate.md`.
- New risk: focus handoffs that depend on rAF timing relative to React Query's async notifications. The same pattern is in `feeds-list.tsx:56` (focus after removal). There the target exists before removal, so it is lower risk, but it is the same idiom.
- HAF-05's previous green full runs (first gate, author, and both runs here) hid a 10–20% failure rate. Single full runs cannot show this kind of race.

## Regression safety net

Unchanged from `qa-gate.md`, plus HAF-05 ×20 until G-06 is fixed.

## Definition of done

**Not met:**

- P3-G-06 (HAF:379 focus) is a product defect. Its route is frontend.
- G-01 to G-05, B-1 and B-2 (structurally) are resolved.
- Regression passes when the timeouts are rerun alone.
- Full E2E passes twice.

After the frontend fix, the candidate changes. Rerun HAF-05 ×20, the full E2E, and the web suite. Then run the Designer check (B-2 visual), Security candidate review, and a fresh independent code review. This report authorizes neither merge nor deployment.

## Evidence index (logs-r1, SHA-256 prefix)

| Log | Content | SHA-256 prefix |
|---|---|---|
| e2e-run1.log | Full E2E run 1 | 11be34eefb69 |
| e2e-run2.log | Full E2E run 2 | dd6ea3deb7aa |
| haf05-x20.log | HAF-05 ×20 at c8d6849 | f83d788a5dcf |
| haf05-x20-at-53d2576.log | HAF-05 ×20 before B-1 | e44c7bcf0d9c |
| haf05-instrumented-scratch.log | Instrumented HAF-05 ×20 | 0bc889b456e9 |
| haf05-instrumentation.patch | Debug patch, scratch only | d4b171390e58 |
| regression.log | Full turbo regression | 89b46a4d6493 |
| web-alone.log | Web suite alone | ee017ac76ac7 |
| api-perf-alone.log | api perf spec alone | 67d54b03d925 |
| scenario-map-p3.md | `@phase3` scenario map | d5e9603a715f |

## TL;DR for downstream agents

- **HEAD:** `c8d6849`.
- **Finding rechecks:**
  - G-01 to G-05 resolved, no weakening.
  - B-1 resolved (4 component tests).
  - B-2 structurally resolved; the Designer owns the visual verdict.
- **New:** **P3-G-06**, `code`, frontend. HAF:379 Feed URL focus after the first permitted-use save races the form mount. HAF-05 fails 4/20, and the race predates B-1.
- **Regression:** passes on rerun alone (web 2569/2569, api perf 2/2).
- **Full E2E:** 236/236 twice.
- **Next:** frontend fixes G-06, then a QA rerun, Designer, Security and a fresh review.

## Cost

Mode `reporting_only`. Whole-feature estimate: **Estimate unavailable**. Actual cost: **Actual cost unavailable** (no pricing or telemetry in this session).
