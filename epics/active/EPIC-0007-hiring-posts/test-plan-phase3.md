# EPIC-0007 Phase 3: QA gate

Mode: feature verification, gate session [6a]. I authored none of the product code and none of the QA-authored tests. I added one component test file for gaps (2 commits). Not pushed.

## TL;DR

- **Verdict: not verified.** No product defect found. 4 QA-authored test defects block the regression and E2E checks, plus the 2 expected QA-P3-T-01 failures.
- **Candidate:** `job-assistant-worktrees/epic-0007-p3`, branch `feat/epic-0007-phase3`. Received HEAD `6e7b25f`. Final HEAD **`53d25764e1d4a2f29939b6a8e86512c6de20c9e8`**, clean tree.
- **Gate commits** (test files only, one new file `apps/web/src/app/__tests__/hiring-phase3-gate.test.tsx`, 8 tests):
  - `a3afb00` HP:256 (r6 WAT day boundary, 3 rows), CTJ:369 (hidden link from a row), HV:291 (r5 Outline, 3 rows).
  - `53d2576` HP:222 (r6 privacy page: C-DATA-1 follows C-RET-1).
  - Each test was mutation-checked: it fails when the expected value is changed.
- **Check 1, affected scenarios: PASS.** 204 of 204 `@phase3` scenarios in Gherkin r6 have at least one passing test (198 cite the ID, 6 are covered by construction, harness or the gate file). The `@phase1` and `@phase2` regression suites pass, except the 2 QA-P3-T-01 tests.
- **Check 2, regression: FAIL.** `turbo typecheck lint test`: 10 of 12 tasks pass. 24 failures in 2 QA-authored api files are deterministic test defects (G-01, G-02). Every other failure was a timeout or timing budget on a loaded host (load 26 to 44), and each passed when rerun alone.
- **Check 3, E2E: FAIL.** 233 passed, 4 failed, 0 skipped of 237. HV1-01 and HSL-06 are QA-P3-T-01 (expected). HAF-03 and HAF-16 are test defects (G-03, G-04). All 4 failed again in an isolated rerun.
- **Route:** G-01 to G-05 go to the QA test-authoring owner (category `test`). After the repair the candidate changes, so rerun the two api files, the 4 E2E tests and the full regression. Then Security candidate review and a fresh independent code review.

## Test strategy

Gherkin r6 is the expected-behaviour authority: `@phase3` is primary, `@phase1`/`@phase2` are regression. Tiers:

- **Static:** turbo typecheck and lint for 4 packages.
- **Unit and component:** Vitest. The web tests use React Testing Library, user-event and contract-derived MSW handlers. These are mocked component checks.
- **Integration:** api `*.int-spec.ts` through the real Nest app or `WorkerModule`, real Postgres in Docker (testcontainers), the runtime role with forced RLS, and a local feed server. Declared double: `FakeFeedServer`.
- **E2E:** Playwright 1.64.1 on Chromium at 1280x900, one worker. It runs the Vite web app, the built api (`dist/main.api.js`) and an isolated Docker Postgres. Declared doubles:
  - `support/outbound-stub.mjs`: ATS fixtures; every other non-loopback host is blocked.
  - `support/feed-stand-in.mjs`: the Google Alerts feed stand-in.
  - The synthetic session in `support/db.ts`: Google OAuth is not exercised.
  - No `page.route` and no MSW.
- **Not proven by any tier:** the live Google Alerts integration.
- **Environment:** Node v26.6.0, pnpm 10.14.0, Docker 29.9.2, macOS on a shared, heavily loaded host.
- **Identities:** BE, FE and QA authoring were separate sessions. Integration merged them. This gate is a separate session.
- **Manual and visual items left to Designer review [6b]:** the 2-line snippet clamp (HP:282) and the 375px layout. HP:282 has a class-level component check (`line-clamp-2`), which does not prove the rendered clamp.

## Execution evidence

Logs are in `.runs/epic-0007-p3/reports/logs/gate/` (SHA-256 prefixes in parentheses). Tools are in `.runs/epic-0007-p3/reports/tools/gate/`: `scenario-map.mjs`, `annotate.mjs`, `run-regression.sh`, `run-e2e.sh`, `rerun-timeouts.sh`.

Input hashes (SHA-256 prefixes), unchanged from start to end of the gate:

| Input | Hash |
|---|---|
| `check-this-job.feature` | c21f200b26dd |
| `daily-summary-hiring.feature` | 2de6201e7bb6 |
| `hiring-alert-feeds.feature` | ae0e5655ce3e |
| `hiring-posts.feature` | 23e13cda1eed |
| `hiring-search-links.feature` | 110e524dfde5 |
| `hiring-view.feature` | 954dc0f322e6 |
| `outbound-and-separation.feature` | 1fc87c341563 |
| `api-contract.r1.md` | e7538a168c48 |
| `architecture.r2.md` | 4dee8dc2b2e5 |
| `copy-deck.r3.md` | 66270f2dff51 |
| `design-spec.r2.md` | f0fc4e9d9038 |
| `owner-decisions.md` | 9651108315c7 |
| `threat-model.r1.md` | 5b0dd3039673 |
| `backend-spec.r2.md` | fc31bcb3f335 |

### Check 2: regression

The working directory is the worktree root. The command is `pnpm turbo run typecheck lint test --concurrency=1 --force --continue`.

| Run | HEAD | Window (UTC) | Exit | Result |
|---|---|---|---|---|
| regression-1 (b8f95c4d17ee) | 6e7b25f | 17:12:17 to 17:20:32 | 1 (Failed: api#test, web#test) | Tasks 10/12. Contracts 828/828, 16 files. Web 2536/2555: 19 failed, every one `Test timed out in 5000ms`. Api 6860/6885: 25 failed (24 QA-authored, 1 PF-53 timing budget). Typecheck and lint pass in all 4 packages. |
| regression-2 (a7755fddf723) | a3afb00 | 17:46:34 to 18:00:27 | 1 (same tasks) | Tasks 10/12. Contracts 828/828. Web 2463/2562: 99 failed, 17 files, every one a timeout (81 at 5 s). Api 6854/6885: 31 failed (the same 24 QA-authored failures, plus snapshot-guard timeout, hostile-resume 7446 ms > 7000 ms, 4 performance p95 budgets, PF-53). The gate file passes 7/7 here. Typecheck and lint pass. |
| regression-3-web (61b981b614a2) | 53d2576 | 18:14:41 to 18:18:31 | 1 | `--filter=@eve/web`, the only package the last gate commit touches. Typecheck and lint pass. Tests 2556/2563: 7 timeouts. |

Each run that failed only on timing was rerun alone:

| Rerun | HEAD | Exit | Result |
|---|---|---|---|
| web-timeouts-rerun (58e598079156), the 7 web files from run 1 | 6e7b25f | 0 | 520/520 |
| api-pf53-rerun (7a1cb95c8f51) | 6e7b25f | 0 | 1 passed |
| rerun-web-r2 (d6687458b7fe), the 17 web files from run 2 | a3afb00 | 1 | 979/980. 1 timeout in job-criteria-settings. |
| rerun-web-r2b (02ffd947bb91), job-criteria-settings alone | a3afb00 | 0 | 121/121 |
| rerun-api-r2 (5ec7ebd824b8): snapshot-guard, hostile-resume, performance.epic-0006, postings-paging | a3afb00 | 0 | 205/205 |
| rerun-web-r3 (f69e5d077d82), the 5 web files from run 3 | 53d2576 | 0 | 311/311 |

The QA-authored api failures are deterministic:

- **api-qa-rerun (7fd0906519aa).** `npx vitest run --project integration test/qa-hiring-registration.int-spec.ts test/qa-hiring-scheduled-read.int-spec.ts` in `apps/api` on 6e7b25f, started 17:23:58Z. Exit 1. 24 failed, 61 passed, 85 tests. The same 24 tests failed in regression-1 and regression-2.
- **Diagnostic, not candidate evidence: api-qa-scratch (2355c0a01215).** I ran temporary copies, deleted afterwards and never committed, with one change in each file:
  - `runRead()` → `runScheduled()` in the scheduled-read spec;
  - `.error.fieldErrors` → `.error?.fieldErrors` in the registration spec.
  - Exit 0, 85/85. This identifies one cause per file (G-01, G-02).

### Check 3: E2E

**e2e-1 (6065b7c8b845).** Run with `run-e2e.sh`, which runs `pnpm --filter @eve/e2e e2e` from the worktree root.

- HEAD a3afb00, 17:37:31Z to 17:43:52Z.
- 237 tests, 1 worker. 233 passed, 4 failed, 0 skipped. Exit 1.
- Phase 3 files: 58 tests, 56 passed. Phase 1 and 2 files: 179 tests, 177 passed.
- Traces and screenshots are under `apps/e2e/test-results/<test>/` (`trace.zip`, `test-failed-1.png`, `error-context.md`). The HTML report is in `apps/e2e/playwright-report/`.

**e2e-failures-rerun (645d6f879d30).** `pnpm --filter @eve/e2e exec playwright test -g "HAF-03 |HAF-16 |HV1-01 |HSL-06 "`. Exit 1, the same 4 failed. They are deterministic.

**HEAD 53d2576 versus a3afb00.** The difference is 19 added lines in one web Vitest file. No E2E or api code imports that file, so the E2E and api results carry over. I re-ran the web package on 53d2576 (regression-3-web and rerun-web-r3).

### Check 1: scenarios

`node tools/gate/scenario-map.mjs <gherkin r6 dir> <worktree>` lists every `@phase3` scenario and the test files that cite its ID.

- It maps r6 `hiring-posts.feature` lines to the r5 IDs that the tests cite. Only HP lines moved in r6.
- The output is `tools/gate/scenario-map.md`: 204 scenarios, 198 cited.
- `annotate.mjs` adds a result per scenario from the runs above.

The 6 uncited scenarios, how each is covered, and the result:

| Scenario | Coverage | Result |
|---|---|---|
| HP:222, HP:256 | The gate file | Pass |
| HSL:89 | `hiring-search-links.test.tsx` "HSL:78 @phase3 … HOWTO-FEEDS" (r4 label) and E2E OUT3-02 | Pass |
| OUT:134 | By construction: the separation spec bans the hiring tables under `src/discovery` (ranking lives in `src/discovery/rules/ranking.ts`). Also web HP:245 (no "Ranked") and api HP:154. | Pass |
| OUT:174 | The whole regression | Pass, with the note under G-06 |
| OUT:197 | The E2E outbound stub blocks every non-loopback host, and the api specs assert `outbound.urls == []` in `afterEach` | Pass |

### Items the QA author left for the gate

**Daily summary rendering, DSH:141 to :213 and :297 to :319.** Covered, no gap.

- `apps/api/src/notification/email-hiring-posts.spec.ts` (unit, 17 cases):
  - DSH:142 order;
  - DSH:150 meta "Posted 24 Oct 2026 · React · Not vetted" with no snippet;
  - DSH:159 for 1, 10, 11 and 57 posts, with "N more on the Hiring view" and the `#hiring-posts` link;
  - DSH:174 none;
  - DSH:196 and :205 failing feeds;
  - DSH:214 escaping and caps;
  - DSH:222, :239, :267 gates and byte-identity;
  - DSH:298 and :306 counts 0, 1 and 2;
  - DSH:319 and :330.
- `apps/api/test/hiring-posts-summary.int-spec.ts` (real SMTP capture):
  - the sent email, end to end;
  - DSH:181 and :189 window;
  - DSH:250, :259, :280 cross-Candidate;
  - DSH:290 the exactly-one race.
- All pass in regression-2.

**Feed parsing rules, HP:33 to :88 (r6 HP:36 to :91).** Covered by `apps/api/test/hiring-posts-reader.int-spec.ts` through the real worker and Postgres:

- "HP:33, OUT:54, OUT:62" 20 redirect entries → 1 request;
- "HP:41, HP:59, P3-2b", 11 targets covering kept, refused and canonicalised;
- "HP:66" plain text and caps;
- "HP:82" via OUT:115;
- "HP:88" date fallback.
- HP:75 (render as text) is in `apps/web/.../hiring-posts.test.tsx`. All pass.

**Network failure and stale 409 in the UI.** Covered by component tests in `apps/web/src/app/__tests__/hiring-alert-feeds.test.tsx`, all passing:

- HAF:525 (network on save);
- HAF:535 ×n (500, 4xx with message);
- HV:185 (registration network failure);
- HV:172;
- HAF:643 (stale page 409 → panel after refetch);
- "C-HP-REMOVE-ERR-NET".

**Snippet clamp, HP:282.** Left to Designer review.

## Blockers and repair handoff

All findings are on candidate `53d25764` (the failing files are unchanged since `6e7b25f`). Owner: the QA test-authoring session. Route through the controller. The fix for each is an approved test correction, not a product change.

### BLOCKER[qa]: G-01. The scheduled-read spec drives the Stack posts job only, so every Hiring read assertion sees no reads.

- **Category:** `test`.
- **Source task:** [5e] QA test authoring, `apps/api/test/qa-hiring-scheduled-read.int-spec.ts` (from `41bd2cf`, merged in `5cad288`).
- **Expected:** api-contract.r1 "Scheduled read" says that inside the `stack-posts.read` job the Stack posts read runs first, then `tenant.eachCandidate` runs the Hiring reads. The candidate implements this in `StackPostsJobs.runScheduled()` (`apps/api/src/worker/stack-posts-jobs.ts:51`). `runRead()` (`:68`) is the Stack posts read only, in the Operator scope. The QA handoff's assumption 5, "the Hiring read is reached through `runRead()`", was wrong.
- **Actual:** `scheduledRun()` at `:118` calls `worker.get(StackPostsJobs).runRead()`. 21 of 25 tests fail. Examples:
  - `expected +0 to be 1` (feed request counts);
  - `expected [] to deeply equal [ 'skipped_unverified' ]` (no Hiring run rows).
- **Reproduction:** in `apps/api`, run `npx vitest run --project integration test/qa-hiring-scheduled-read.int-spec.ts`. Exit 1, 21 failed (logs `api-qa-rerun.log`, `regression-2.log`).
- **Evidence the cause is the test:** a temporary copy that calls `runScheduled()` passes 25/25 (`api-qa-scratch.log`). The same behaviours pass in the backend's own `hiring-posts-reader.int-spec.ts`, which calls `runScheduled()`.
- **Required correction:** call `runScheduled()`. It rethrows a Stack posts error after the Hiring reads, so the existing try/catch still applies.

### BLOCKER[qa]: G-02. The registration concurrency tests read `error.fieldErrors` from the 201 response and crash.

- **Category:** `test`.
- **Source task:** [5e], `apps/api/test/qa-hiring-registration.int-spec.ts:117` (`problems`), used at `:496`, `:512` and `:524`.
- **Expected:** HAF:849, HAF:302 and HAF:175. One request gets 201 and the other gets 400 with `url/duplicate`, `url/limit_reached` or `url/in_other_list`. A 201 body is `{ feed, storedPosts }` and has no `error` key.
- **Actual:** `TypeError: Cannot read properties of undefined (reading 'fieldErrors')` while mapping the 201 body. The `[201, []]` tuple the assertions expect can never be built. 3 tests fail. HAF:186 (50 rounds) passes because it does not map both bodies.
- **Reproduction:** in `apps/api`, run `npx vitest run --project integration test/qa-hiring-registration.int-spec.ts -t "HAF:849|HAF:302|HAF:175"`. Exit 1.
- **Evidence:** with `error?.fieldErrors`, a temporary copy passes 60/60 (`api-qa-scratch.log`). The same races pass in the backend's `hiring-posts-security.int-spec.ts` (HAF:855, HAF:307, HAF:180/:191).
- **Required correction:** make `problems` return `[]` when the body has no `error`.

### BLOCKER[qa]: G-03. HAF-03 reads the Hiring Alert feeds region while the modal dialog is open.

- **Category:** `test`. The selector disagrees with the markup, and the test is wrong.
- **Source task:** [5e], `apps/e2e/tests/hiring-alert-feeds.phase3.spec.ts:83` (HAF:338 r6 / HAF:333 r4).
- **Expected:** design-spec r2 H6b specifies a modal dialog (EPIC-0005 `VerifyAlertSourceDialog`). While it is open, the rest of the page is `aria-hidden`, so the page has no `region "Hiring Alert feeds"` in the accessibility tree. This is correct modal behaviour.
- **Actual:** the call `hiring.feedsSection().innerText()` at `:90` comes after `updateButton().click()`. It waits 60 s for `getByRole('region', { name: 'Hiring Alert feeds' })` and times out. The error context shows `region [aria-hidden]` with heading "Hiring Alert feeds", and the open dialog "Permitted use for Hiring Alert feeds".
- **Reproduction:** `pnpm --filter @eve/e2e exec playwright test -g "HAF-03 "`. Exit 1. Trace at `apps/e2e/test-results/hiring-alert-feeds.phase3--730f2-the-Stack-posts-Alert-feeds-chromium/trace.zip`.
- **Coverage meanwhile:** the scenario is covered by the passing component test `hiring-alert-feeds.test.tsx` "HAF:338".
- **Required correction:** read the section text before opening the dialog, or read the dialog alone while it is open.

### BLOCKER[qa]: G-04. HAF-16 waits for a POST that the approved design never sends.

- **Category:** `test`.
- **Source task:** [5e], `apps/e2e/tests/hiring-alert-feeds.phase3.spec.ts:305` (HAF:266 r6, "An 11th Hiring Alert feed is refused…").
- **Expected:**
  - design-spec r2 B3 step 8: "10 already → C-HP-FEED-ERR-LIMIT under URL (form never disabled at 10)", checked on submit;
  - HAF:266: "no request was made to the 11th feed's URL";
  - the web refuses the 11th feed before any request, as the component test "HAF:266 … before anything is sent" shows.
- **Actual:** the 10th feed registers (201, "10 of 10"). For the 11th, `registerFeed()` (`support/hiring-phase3-page.ts:91`) waits for a `POST /v1/stack-posts/hiring-feeds` response and times out at 60 s, and the test then expects status 400. The page snapshot shows the correct product state:
  - URL field `[invalid]` keeps the 11th URL;
  - `alert`: "The limit is 10 Hiring Alert feeds. Remove one to add another.";
  - the label is kept.
- **Reproduction:** `pnpm --filter @eve/e2e exec playwright test -g "HAF-16 "`. Exit 1. Trace at `apps/e2e/test-results/hiring-alert-feeds.phase3--470eb--input-and-makes-no-request-chromium/trace.zip`.
- **Coverage meanwhile:** the server-side 400 `limit_reached` is covered by api `hiring-posts.int-spec.ts` "HAF:259, HAF:266…" and `qa-hiring-registration` "cap".
- **Required correction:** for the 11th feed, assert that no POST was sent, along with the alert, the kept input and 10 stored feeds.

### BLOCKER[qa]: G-05 (QA-P3-T-01, known). HV1-01 and HSL-06 assert the unreachable "Phases 2 and 1" state.

- **Category:** `test`.
- **Source task:** EPIC-0007 Phase 1 QA, `apps/e2e/tests/hiring-view.phase1.spec.ts:33` and `apps/e2e/tests/hiring-search-links.phase1.spec.ts:138`.
- **Expected:** Gherkin r5 point 1 removed HV:105 "Phases 2 and 1" and HSL:96 and directs QA to retire both tests. The requirement decision is made.
- **Actual:**
  - HV1-01 receives the 4 headings where it expects 2.
  - HSL-06 cannot find C-HP-ALERTQ-HOWTO, because the build correctly shows C-HP-ALERTQ-HOWTO-FEEDS.
- **Reproduction:** `pnpm --filter @eve/e2e exec playwright test -g "HV1-01 |HSL-06 "`. Exit 1.
- **Coverage meanwhile:** the Phase 3 replacements pass: OUT3-01 and OUT3-02, and web HV:104 and HSL:78.
- **Required correction:** retire both tests. Optional hygiene: rename HV1-06 and web "HV:297 Phases 2 and 1" to HV:291 r5 (both pass, only the labels are stale).

### Notes (not blockers)

- **G-06, OUT:174 "pass unchanged".** Existing tests changed in this candidate, and each change traces to an approved change:
  - the migration list, numbers and boot marker for `0021-hiring-posts`;
  - the RLS table list gains `HIRING_TABLES`;
  - the Stack posts verify dialog header becomes `OverlayHeader` (design-spec r2 H6b, OQ5);
  - the removed web Phase-2-alone tests HV:97 and HSL:78/96 (Gherkin r5 point 1).
  - No assertion was weakened to pass.
- **G-07, labels.** Tests cite r4 and r5 line numbers. HP IDs are off by 3 to 23 from r6, and HSL:89 r6 is cited as HSL:78 or HSL:87. `tools/gate/scenario-map.mjs` translates them. A relabel is optional hygiene.
- **Environment.** The shared host had load averages of 9 to 44 during the runs. Vitest's 5 s per-test timeout and the api timing budgets (PF-53, hostile-resume, performance p95) failed under that load and passed alone. They are recorded above, not counted as passes in the full runs.

## Edge cases and adversarial scenarios

- Feed entries with `javascript:`, look-alike hosts (`linkedin.com.evil.example`) or http targets. These are covered in reader `HP:41`.
- A title with markup or a 400-character script, in the email and in the UI. Covered by DSH:214 and HP:75/:66.
- A WAT day boundary at exactly 23:00Z for the posted date and the verification date. Covered by HP:256 in the gate file, and the web `validation.test.ts` boundary.
- Concurrent registrations into both lists, the 10th-slot race, and a lock wait over 3 s → 503 `Retry-After: 5`. Covered by backend `hiring-posts-security`. The QA copies are blocked by G-02.
- A registration racing the first permitted-use save (HAF:730). Covered.
- A Candidate whose state moves to `revoked` or `deleting` between runs (HAF:797/802). Covered.
- Page query values `0`, `-1`, `1e3`, `01` and a page past the last (HP:315). Covered.
- Not covered: a feed that returns more than the cap of entries in one response combined with retention at exactly 2,000. The reader covers each separately.

## Risk areas

- **The per-Candidate sequential loop** (`runHiringReads`). One slow Candidate's feeds delay everyone's reads (threat model P3-11). The only independent QA test of this loop is G-01, which is currently broken.
- **The transaction advisory lock across two routes.** Lock ordering bugs show only under load. The QA race tests are blocked by G-02; the backend's pass.
- **The summary gate split between the shared and own records.** Two gates in one email, and the byte-identity of the Stack parts depends on render order.
- **Modal dialog and section focus handoffs.** E2E selectors already tripped on `aria-hidden` (G-03).
- **Client-side limit refusal versus the server's limit.** These can drift if `HIRING_ALERT_FEED_LIMIT` changes on only one side.
- **Retention at 90 days and 2,000 per Candidate.** This is a deletion job: a scoping bug deletes another Candidate's data.
- **Copy reuse between the Stack posts and Hiring lists.** A shared component parametrised by list risks showing the wrong list's copy.

## Coverage gaps

- The live Google Alerts RSS behaviour (format drift, 429s): no tier can prove it. It needs production monitoring of `last_failure_reason`.
- The 2-line clamp and the 375px layout: Designer review.
- Screen-reader announcement quality for the limit alert and the toasts: manual.

## Regression safety net

- E2E OUT3-01: the Hiring view shows exactly 4 sections.
- E2E HAF-05 and HAF-13: record permitted use, then register a feed.
- E2E HP-01 and HP-08: a row renders, and Check this job from a row goes through the paste flow.
- Api `hiring-posts-security` RLS check 1, and `cross-candidate.int-spec.ts` with the 5 Phase 3 routes.
- Api `hiring-posts-reader` per-Candidate gate, and `hiring-posts-summary` "the sent email".
- The EPIC-0005 Stack posts suites (`stack-posts-*.int-spec.ts`, `stack-posts-alert-feeds.test.tsx`).

## Definition of done

Not met. Required checks 2 and 3 fail on G-01 to G-05. Every failure is a test defect, and no product defect was found. After the QA author's corrections are approved and committed, the candidate changes, so:

1. Rerun the two api QA files and the 4 E2E tests.
2. Run full regression and full E2E.
3. Run Security candidate review and a fresh independent code review on the new HEAD.

This verdict does not authorize merge or deployment.

## TL;DR for downstream agents

- **Candidate:** `feat/epic-0007-phase3` at `53d25764e1d4a2f29939b6a8e86512c6de20c9e8`.
- **Static checks pass.**
- **Unit and component:** contracts 828/828. The web suite passes once load timeouts are rerun alone, including the 8 gate tests for HP:222, HP:256, CTJ:369 and HV:291.
- **Integration:** passes except 24 deterministic failures in 2 QA-authored files (G-01 wrong job entry point, G-02 crash on the 201 body).
- **E2E:** 233/237. 2 failures are expected (QA-P3-T-01). 2 are test defects (G-03 modal `aria-hidden`, G-04 an 11th-feed POST that the design never sends).
- **Scenarios:** every `@phase3` scenario has a passing test.
- **Next controller route:** the test-authoring owner corrects G-01 to G-05, then fresh QA reruns, then Security candidate review and a fresh independent code review. Release Manager is not enabled.

## Cost

Mode `reporting_only`. Whole-feature estimate: **Estimate unavailable** (no shared estimate or pricing telemetry in this session). Actual cost: **Actual cost unavailable**.

## Scenario → test table (`@phase3`, Gherkin r6)

Paths are relative to `apps/` or `packages/`. "Cited as" is the ID the tests use (r5 for HP). "Pass (+ failing QA test)" means another citing test passed, while a QA-authored file that cites the scenario has failures (G-01 to G-04). The file-level flag includes passing tests in those files.

| r6 ID | Cited as | Tags | Scenario | Result | Tests |
|---|---|---|---|---|---|
| HAF:52 | HAF:52 | @happy @phase3 @ac-6.1 @ac-6.4 | A Candidate registers a Hiring Alert feed with a label | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:62 | HAF:62 | @happy @phase3 @ac-6.1 | A Hiring Alert feed is listed only in the Hiring view | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:71 | HAF:71 | @happy @phase3 @ac-6.1 | A Stack posts Alert feed is not listed under Hiring Alert feeds | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:79 | HAF:79 | @happy @phase3 @ac-6.4 | A Hiring Alert feed with no label is shown as a feed with the last 6 digits of its URL | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:87 | HAF:87 | @happy @phase3 @ac-6.4 | Items from the registration fetch are stored as Hiring posts without a second request | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:99 | HAF:99 | @sad @phase3 @ac-6.1 | A URL registered as a Stack posts Alert feed is refused as a Hiring Alert feed with a message naming that list | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:110 | HAF:110 | @sad @phase3 @ac-6.1 | A URL registered as a Hiring Alert feed is refused as a Stack posts Alert feed with a message naming that list | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:121 | HAF:121 | @sad @phase3 @ac-6.1 | The Stack posts form shows the in_other_list error where it shows the duplicate error and keeps the input | Pass | web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:133 | HAF:133 | @sad @phase3 @ac-6.1 @ac-6.4 | The Stack posts cross-list check compares the trimmed URL | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:142 | HAF:142 | @happy @phase3 @ac-6.1 @ac-10.4 | A Stack posts Alert feed registration that is in no other list behaves exactly as in EPIC-0005 | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:152 | HAF:152 | @sad @phase3 @ac-6.1 @ac-6.4 | The cross-list check compares the trimmed URL | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:160 | HAF:160 | @happy @phase3 @ac-6.1 | After removing a Stack posts Alert feed its URL can be registered as a Hiring Alert feed | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:169 | HAF:169 | @permission @phase3 @ac-6.1 @ac-6.5 | Another Candidate's Stack posts Alert feed URL does not block registration and is not revealed | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:180 | HAF:180 | @concurrent @phase3 @ac-6.1 | Registering one URL in both lists at the same moment stores it in at most one list | Pass | api/test/hiring-posts-security.int-spec.ts |
| HAF:191 | HAF:191 | @concurrent @phase3 @ac-6.1 | The cross-list race stays closed over many repeats, with no deadlock and no partial row | Pass | api/test/hiring-posts-security.int-spec.ts |
| HAF:203 | HAF:203 | @validation @phase3 @ac-6.1 @ac-6.2 @ac-6.3 | When several refusals apply to a Hiring Alert feed registration, the first in check order wins | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:221 | HAF:221 | @validation @phase3 @ac-6.3 | A Hiring Alert feed registration with both a field error and no own record is refused for the field error first | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:229 | HAF:229 | @permission @phase3 @ac-6.3 | Session and CSRF refusals come before the own-record refusal | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:241 | HAF:241 | @validation @phase3 @ac-6.1 @ac-6.2 @ac-6.3 | When several refusals apply to a Stack posts Alert feed registration, the first in check order wins | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:259 | HAF:259 | @boundary @phase3 @ac-6.2 | The 10th Hiring Alert feed is accepted | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:266 | HAF:266 | @boundary @phase3 @ac-6.2 | An 11th Hiring Alert feed is refused with a message naming the limit of 10 | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:275 | HAF:275 | @boundary @phase3 @ac-6.2 | 10 Stack posts Alert feeds do not block Hiring Alert feeds | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:284 | HAF:284 | @boundary @phase3 @ac-6.2 | 10 Hiring Alert feeds do not block Stack posts Alert feeds | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:292 | HAF:292 | @boundary @phase3 @ac-6.2 @ac-6.4 | After removing one of 10 Hiring Alert feeds a new one can be registered | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:299 | HAF:299 | @permission @phase3 @ac-6.2 @ac-6.5 | The cap counts only the session Candidate's Hiring Alert feeds | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:307 | HAF:307 | @concurrent @phase3 @ac-6.2 | Two registrations competing for the 10th slot leave at most 10 Hiring Alert feeds | Pass | api/test/hiring-posts-security.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:319 | HAF:319 | @sad @phase3 @ac-6.3 @ac-6.6 | A Candidate with no permitted-use record of her own sees the not-recorded panel, whatever the shared record says | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:338 | HAF:338 | @sad @phase3 @ac-6.3 | The Hiring Alert feeds section names no other person and no shared record | Pass | web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:346 | HAF:346 | @happy @phase3 @ac-6.6 | With her own record the section shows its date and an Update button, and the form | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:357 | HAF:357 | @permission @phase3 @ac-6.3 @ac-6.6 | The Hiring Alert feeds response has no role field, and the Operator and an invited Candidate see the same panel | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:367 | HAF:367 | @happy @phase3 @ac-6.6 | "Record permitted use" opens the permitted-use dialog empty | Pass | web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:379 | HAF:379 | @happy @phase3 @ac-6.6 | Any Candidate records her own permitted use and the registration form appears | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:391 | HAF:391 | @happy @phase3 @ac-6.6 | "Update" opens the dialog pre-filled with her own record | Pass | web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:400 | HAF:400 | @happy @phase3 @ac-6.6 | A save from "Update" replaces her earlier record | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:411 | HAF:411 | @happy @phase3 @ac-6.6 | Updating the record keeps her Hiring Alert feeds | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:418 | HAF:418 | @happy @phase3 @ac-6.6 | Cancel discards edits in the permitted-use dialog | Pass | web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:427 | HAF:427 | @validation @phase3 @ac-6.6 | A refused permitted-use field shows its error in the dialog, keeps the input and saves nothing | Pass | web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:447 | HAF:447 | @validation @phase3 @ac-6.6 | The permitted-use save refuses each invalid field with its problem code and saves nothing | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:472 | HAF:472 | @validation @phase3 @ac-6.6 | Every field error of a permitted-use save is returned and shown at once | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:482 | HAF:482 | @validation @phase3 @ac-6.6 | A malformed permitted-use body is refused as a plain bad request | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:495 | HAF:495 | @boundary @phase3 @ac-6.6 | The permitted-use date may be today in WAT but not tomorrow in WAT | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:510 | HAF:510 | @boundary @phase3 @ac-6.6 | Basis length is measured in code points after trimming | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:525 | HAF:525 | @sad @phase3 @ac-6.6 | A network failure while saving shows the retry error and keeps the input | Pass | web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:535 | HAF:535 | @sad @phase3 @ac-6.6 | A failed save shows the right message and keeps the input | Pass | web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:550 | HAF:550 | @permission @phase3 @ac-6.6 | A permitted-use save without a session or a valid CSRF token is refused and records nothing | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:563 | HAF:563 | @permission @phase3 @ac-6.6 | The permitted-use save has no role check | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:570 | HAF:570 | @duplicate @phase3 @ac-6.6 | Saving the same permitted use twice leaves one record with a newer update time | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:577 | HAF:577 | @concurrent @phase3 @ac-6.6 | When two saves of her record race, the last successful save wins with no conflict prompt | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:585 | HAF:585 | @boundary @phase3 @ac-6.6 | A recorded permitted use cannot be deleted | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:593 | HAF:593 | @happy @phase3 @ac-6.6 @ac-10.2 | The permitted-use save works during both pauses | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:606 | HAF:606 | @happy @phase3 @ac-6.6 @ac-10.2 @ac-10.3 | Recording or updating permitted use makes no outbound request, calls no AI and spends nothing | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:615 | HAF:615 | @permission @phase3 @ac-6.6 | The basis is never logged | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:624 | HAF:624 | @permission @phase3 @ac-6.5 @ac-6.6 | The basis is returned only to its author | Pass | api/test/hiring-posts-summary.int-spec.ts, api/test/hiring-posts.int-spec.ts |
| HAF:635 | HAF:635 | @sad @phase3 @ac-6.3 | Registering a Hiring Alert feed without her own record is refused and nothing is fetched | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:643 | HAF:643 | @sad @phase3 @ac-6.3 | A registration refused for no own record shows the not-recorded panel when the page was stale | Pass | web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:653 | HAF:653 | @permission @phase3 @ac-6.3 @ac-6.5 | One Candidate's own record never enables another Candidate's registration | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:661 | HAF:661 | @permission @phase3 @ac-6.5 @ac-6.6 | Saving one Candidate's record never changes another Candidate's record | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:670 | HAF:670 | @permission @phase3 @ac-6.5 | Permitted-use records are protected by forced row-level security | Pass | api/test/hiring-posts-security.int-spec.ts |
| HAF:678 | HAF:678 | @happy @phase3 @ac-6.3 | The shared EPIC-0005 record neither enables Hiring Alert feeds for the Operator nor for anyone else | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:686 | HAF:686 | @happy @phase3 @ac-6.3 | The missing shared EPIC-0005 record does not block a Candidate's own Hiring Alert feeds | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:697 | HAF:697 | @happy @phase3 @ac-6.3 @ac-6.6 | Recording her own permitted use never changes the shared EPIC-0005 record | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:706 | HAF:706 | @permission @phase3 @ac-6.3 | The shared EPIC-0005 verification write stays Operator-only | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:715 | HAF:715 | @happy @phase3 @ac-6.3 | The Operator's EPIC-0005 verification write is unchanged and leaves every Hiring record alone | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:722 | HAF:722 | @happy @phase3 @ac-6.3 | The Operator's existing EPIC-0005 record is not copied into a Hiring record when Phase 3 ships | Pass | api/test/hiring-posts-security.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:730 | HAF:730 | @concurrent @phase3 @ac-6.3 | A registration racing her first permitted-use save never stores a feed without her record | Pass | api/test/hiring-posts-security.int-spec.ts |
| HAF:738 | HAF:738 | @concurrent @phase3 @ac-6.1 @ac-6.5 | Registrations of different Candidates do not change each other's result | Pass | api/test/hiring-posts-security.int-spec.ts |
| HAF:751 | HAF:751 | @sad @phase3 @ac-6.3 | A scheduled run reads no Hiring Alert feed when no Candidate has her own record | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HAF:761 | HAF:761 | @happy @phase3 @ac-6.3 @ac-6.5 | A scheduled run reads only the Hiring Alert feeds of Candidates with their own record | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HAF:770 | HAF:770 | @happy @phase3 @ac-6.3 | A Candidate's Hiring Alert feeds are read from the first scheduled run after she records her check | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HAF:779 | HAF:779 | @sad @phase3 @ac-6.3 @ac-6.4 | A failure in one Candidate's Hiring read does not stop another Candidate's read | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HAF:788 | HAF:788 | @sad @phase3 @ac-6.4 | A failure in the Stack posts read does not stop Hiring reads, and a Hiring read failure does not stop the Stack posts read | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HAF:802 | HAF:802 | @permission @phase3 @ac-6.3 | A Candidate whose account is not active is not read, even with her own record | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HAF:811 | HAF:811 | @validation @phase3 @ac-6.4 | A URL that does not match the Alert feed pattern exactly is refused before any request | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:831 | HAF:831 | @validation @phase3 @ac-6.4 | The label follows the EPIC-0005 rules | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:847 | HAF:847 | @duplicate @phase3 @ac-6.4 | A URL already registered as a Hiring Alert feed is refused as a duplicate | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:855 | HAF:855 | @duplicate @phase3 @ac-6.4 | Double-submitting a Hiring Alert feed registration stores one feed | Pass | api/test/hiring-posts-security.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:863 | HAF:863 | @sad @phase3 @ac-6.4 | A failing registration fetch stores nothing and gives the EPIC-0005 reason | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:881 | HAF:881 | @happy @phase3 @ac-6.4 | Hiring Alert feeds are read at 02:00, 08:00, 14:00 and 20:00 WAT, one GET per feed per run | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HAF:888 | HAF:888 | @happy @phase3 @ac-6.4 | Stack posts Alert feeds and Hiring Alert feeds are read on the same schedule without double reads | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HAF:897 | HAF:897 | @sad @phase3 @ac-6.4 | A failed read marks the Hiring Alert feed failing with reason and time, and the others continue | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HAF:907 | HAF:907 | @sad @phase3 @ac-6.4 | A failed Hiring Alert feed read is retried with the board readers' bounded backoff | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HAF:916 | HAF:916 | @happy @phase3 @ac-6.4 | Removing a Hiring Alert feed stops reading it and keeps its Hiring posts | Pass | api/test/hiring-posts-reader.int-spec.ts, api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:925 | HAF:925 | @duplicate @phase3 @ac-6.4 | Removing a Hiring Alert feed that was already removed changes nothing | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:933 | HAF:933 | @sad @phase3 @ac-6.4 @ac-10.3 | A redirect during a scheduled read of a Hiring Alert feed is not followed | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HAF:942 | HAF:942 | @sad @phase3 @ac-6.4 @ac-10.3 | A Hiring Alert feed URL outside the Google Alerts feed path cannot be stored, so Eve never requests a Google search page | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HAF:952 | HAF:952 | @happy @phase3 @ac-6.4 | A scheduled run during the global pause reads no Hiring Alert feed | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HAF:961 | HAF:961 | @happy @phase3 @ac-6.4 | Hiring Alert feed registration follows the EPIC-0005 global pause rule | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:970 | HAF:970 | @happy @phase3 @ac-6.4 @ac-10.2 | A cost-ceiling pause does not stop Hiring Alert feed reads | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HAF:979 | HAF:979 | @happy @phase3 @ac-6.4 | After registration no response, page or log shows the full Hiring Alert feed URL again | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:987 | HAF:987 | @happy @phase3 @ac-6.4 | The full Hiring Alert feed URL appears only in the response that registers it | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HAF:998 | HAF:998 | @permission @phase3 @ac-6.5 | A Candidate never sees another Candidate's Hiring Alert feeds | Pass (+ failing QA test) | api/test/hiring-posts.int-spec.ts, api/test/qa-hiring-registration.int-spec.ts; failing: qa-hiring-registration.int-spec.ts: 3 of 60 fail (G-02) |
| HAF:1006 | HAF:1006 | @permission @phase3 @ac-6.5 | A Candidate cannot remove another Candidate's Hiring Alert feed by its id | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:1015 | HAF:1015 | @permission @phase3 @ac-6.5 | Hiring Alert feed rows are protected by forced row-level security | Pass | api/test/hiring-posts-security.int-spec.ts |
| HAF:1023 | HAF:1023 | @permission @phase3 @ac-6.5 | One Candidate's failing Hiring Alert feed is never shown to another | Pass | api/test/hiring-posts.int-spec.ts |
| HAF:1030 | HAF:1030 | @permission @phase3 @ac-6.5 | The same feed URL registered by two Candidates is stored and read for each separately | Pass | api/test/hiring-posts-reader.int-spec.ts, api/test/qa-hiring-isolation.int-spec.ts |
| HAF:1038 | HAF:1038 | @permission @phase3 @ac-6.5 | Hiring Alert feed data without a session is refused | Pass (+ failing QA test) | api/test/hiring-posts.int-spec.ts, api/test/qa-hiring-scheduled-read.int-spec.ts; failing: qa-hiring-scheduled-read.int-spec.ts: 21 of 26 fail (G-01) |
| HAF:1046 | HAF:1046 | @happy @phase3 @ac-10.2 | Registration and scheduled reads make no AI call and record no spend | Pass | api/test/hiring-posts-reader.int-spec.ts, api/test/hiring-posts.int-spec.ts |
| HP:36 | HP:33 | @happy @phase3 @ac-7.1 @ac-10.3 | The target of a Google redirect link is read from its url parameter without requesting it | Pass (+ failing QA test) | api/test/hiring-posts-reader.int-spec.ts, api/test/qa-hiring-scheduled-read.int-spec.ts; failing: qa-hiring-scheduled-read.int-spec.ts: 21 of 26 fail (G-01) |
| HP:44 | HP:41 | @happy @phase3 @ac-7.1 | Only https LinkedIn posts and articles are kept | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HP:62 | HP:59 | @happy @phase3 @ac-7.1 | The canonical URL is www.linkedin.com plus the path, without trailing slash, query or fragment | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HP:69 | HP:66 | @happy @phase3 @ac-7.1 | Title and snippet are stored as plain text with the EPIC-0005 caps | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HP:78 | HP:75 | @happy @phase3 @ac-7.1 | Untrusted title and snippet text is rendered as text, never as HTML | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| HP:85 | HP:82 | @happy @phase3 @ac-7.1 | Instructions inside a snippet are never acted on | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HP:91 | HP:88 | @happy @phase3 @ac-7.1 | The published date falls back to updated, then to first-seen | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HP:102 | HP:99 | @duplicate @phase3 @ac-7.1 | The same post seen again in a later read stores nothing new | Pass (+ failing QA test) | api/test/hiring-posts-reader.int-spec.ts, api/test/qa-hiring-scheduled-read.int-spec.ts; failing: qa-hiring-scheduled-read.int-spec.ts: 21 of 26 fail (G-01) |
| HP:110 | HP:107 | @duplicate @phase3 @ac-7.1 | The same post in two of the Candidate's Hiring Alert feeds keeps the first source feed | Pass (+ failing QA test) | api/test/hiring-posts-reader.int-spec.ts, api/test/qa-hiring-scheduled-read.int-spec.ts; failing: qa-hiring-scheduled-read.int-spec.ts: 21 of 26 fail (G-01) |
| HP:118 | HP:115 | @duplicate @phase3 @ac-7.1 | The same LinkedIn URL may exist as a Stack post and as a Hiring post | Pass (+ failing QA test) | api/test/hiring-posts-reader.int-spec.ts, api/test/qa-hiring-scheduled-read.int-spec.ts; failing: qa-hiring-scheduled-read.int-spec.ts: 21 of 26 fail (G-01) |
| HP:126 | HP:123 | @duplicate @phase3 @ac-7.1 | Two entries in one response that share a canonical URL store one Hiring post | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HP:133 | HP:130 | @permission @phase3 @ac-7.1 @ac-6.5 | De-duplication is per Candidate | Pass (+ failing QA test) | api/test/hiring-posts-reader.int-spec.ts, api/test/qa-hiring-scheduled-read.int-spec.ts; failing: qa-hiring-scheduled-read.int-spec.ts: 21 of 26 fail (G-01) |
| HP:143 | HP:140 | @happy @phase3 @ac-7.2 | Matched technologies are computed as for Stack posts and fixed at first store | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HP:150 | HP:147 | @happy @phase3 @ac-7.2 @ac-3.8 | Later Job criteria edits do not re-match stored Hiring posts | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HP:157 | HP:154 | @happy @phase3 @ac-7.2 | Matched technologies never order, score or filter the list | Pass | api/test/hiring-posts.int-spec.ts |
| HP:165 | HP:162 | @empty-state @phase3 @ac-7.2 | A Hiring post with no matched technology is kept and says so | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| HP:173 | HP:170 | @boundary @phase3 @ac-7.3 | After each read run Hiring posts first seen more than 90 days ago are deleted | Pass (+ failing QA test) | api/test/hiring-posts-reader.int-spec.ts, api/test/qa-hiring-scheduled-read.int-spec.ts; failing: qa-hiring-scheduled-read.int-spec.ts: 21 of 26 fail (G-01) |
| HP:180 | HP:177 | @boundary @phase3 @ac-7.3 | After age deletion only the newest 2,000 Hiring posts are kept | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HP:187 | HP:184 | @boundary @phase3 @ac-7.3 | Age deletion runs before the count cap | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HP:194 | HP:191 | @happy @phase3 @ac-7.3 | Hiring post retention never deletes Stack posts | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HP:201 | HP:198 | @happy @phase3 @ac-7.3 | Stack post retention never deletes Hiring posts | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HP:208 | HP:205 | @permission @phase3 @ac-7.3 @ac-6.5 | Retention counts each Candidate's Hiring posts separately | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HP:215 | HP:212 | @happy @phase3 @ac-7.3 | Retention also runs after a run in which every Hiring Alert feed failed | Pass | api/test/hiring-posts-reader.int-spec.ts |
| HP:222 | new r6 | @happy @phase3 @ac-7.3 | The privacy page states the posts retention under the 12-month rule | Pass | web/src/app/__tests__/hiring-phase3-gate.test.tsx "HP:222 (r6)" (gate-added, asserts the order); automatic-expiry.test.tsx "EPIC-0007 C-DATA-1 (Phase 3)" |
| HP:232 | HP:221 | @happy @phase3 @ac-7.4 | Hiring posts are listed newest first by published date | Pass | api/test/hiring-posts.int-spec.ts, api/test/qa-hiring-isolation.int-spec.ts, web/src/app/__tests__/hiring-posts.test.tsx, e2e/tests/hiring-posts.phase3.spec.ts |
| HP:238 | HP:227 | @happy @phase3 @ac-7.4 | Ties on published date are broken by first-seen time, newest first | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-posts.test.tsx |
| HP:245 | HP:234 | @happy @phase3 @ac-7.4 | A row shows title link, posted date, matched technologies, snippet, source label and the not-checked label | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| HP:256 | new r6 | @boundary @phase3 @ac-7.4 | The posted date is the WAT calendar day of the post's date | Pass | web/src/app/__tests__/hiring-phase3-gate.test.tsx "HP:256 (r6)" ×3 (gate-added) |
| HP:268 | HP:245 | @happy @phase3 @ac-7.4 | The not-checked label does not reuse EPIC-0006's posting status wording | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| HP:276 | HP:253 | @happy @phase3 @ac-7.4 | The title link opens the canonical URL in a new tab without opener or referrer | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| HP:282 | HP:259 | @boundary @phase3 @ac-7.4 | A long snippet is clamped to 2 lines at each width | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| HP:294 | HP:271 | @happy @phase3 @ac-7.4 | A row from a removed Hiring Alert feed shows the removed-feed source label | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| HP:300 | HP:277 | @boundary @phase3 @ac-7.4 | The list shows 50 Hiring posts per page with next and previous controls | Pass | api/test/qa-hiring-isolation.int-spec.ts, web/src/app/__tests__/hiring-posts.test.tsx |
| HP:312 | HP:289 | @boundary @phase3 @ac-7.4 | Exactly 50 Hiring posts fit on one page with no next control | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-posts.test.tsx |
| HP:319 | HP:296 | @boundary @phase3 @ac-7.4 | totalPages is the total count divided by 50, rounded up | Pass | api/test/hiring-posts.int-spec.ts, api/test/qa-hiring-isolation.int-spec.ts |
| HP:332 | HP:309 | @permission @phase3 @ac-7.4 @ac-6.5 | totalCount counts only the session Candidate's Hiring posts | Pass | api/test/hiring-posts.int-spec.ts, api/test/qa-hiring-isolation.int-spec.ts |
| HP:338 | HP:315 | @validation @phase3 @ac-7.4 | An invalid or out-of-range page request is handled safely | Pass | api/test/hiring-posts.int-spec.ts, api/test/qa-hiring-isolation.int-spec.ts, web/src/app/__tests__/hiring-posts.test.tsx |
| HP:351 | HP:328 | @concurrent @phase3 @ac-7.4 | New Hiring posts stored while the Candidate is on page 2 appear only after reload | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| HP:357 | HP:334 | @permission @phase3 @ac-7.4 @ac-6.5 | A Candidate's list shows only her own Hiring posts | Pass | api/test/hiring-posts.int-spec.ts, e2e/tests/hiring-posts.phase3.spec.ts |
| HP:364 | HP:341 | @permission @phase3 @ac-6.5 | Hiring post rows are protected by forced row-level security | Pass | api/test/hiring-posts-security.int-spec.ts, api/test/qa-hiring-isolation.int-spec.ts |
| HP:371 | HP:348 | @happy @phase3 @ac-7.4 | Hiring posts never appear in the Stack posts list, and Stack posts never appear in the Hiring posts list | Pass | api/test/hiring-posts.int-spec.ts, api/test/qa-hiring-isolation.int-spec.ts, web/src/app/__tests__/hiring-posts.test.tsx |
| HP:380 | HP:357 | @empty-state @phase3 @ac-7.5 @ac-6.3 | A Candidate with no permitted-use record of her own sees the not-recorded empty state | Pass (+ failing QA test) | web/src/app/__tests__/hiring-posts.test.tsx, e2e/tests/hiring-alert-feeds.phase3.spec.ts, e2e/tests/hiring-posts.phase3.spec.ts; failing: hiring-alert-feeds.phase3.spec.ts: HAF-03, HAF-16 fail (G-03, G-04) |
| HP:396 | HP:373 | @empty-state @phase3 @ac-7.5 @ac-6.6 | "Go to Hiring Alert feeds" moves focus to the section that holds "Record permitted use" | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| HP:404 | HP:381 | @empty-state @phase3 @ac-7.5 @ac-6.6 | After her first permitted-use save the empty state moves from not recorded to no feeds | Pass | web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HP:411 | HP:388 | @empty-state @phase3 @ac-7.5 @ac-6.5 | Another Candidate's record does not change which empty state a Candidate sees | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| HP:418 | HP:395 | @empty-state @phase3 @ac-7.5 | With her own record but no Hiring Alert feeds the section points to the query strings | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| HP:426 | HP:403 | @empty-state @phase3 @ac-7.5 | Feeds registered but no Hiring posts yet | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| HP:433 | HP:410 | @empty-state @phase3 @ac-7.5 | Hiring posts from removed feeds are still listed when no feed is registered | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| HP:440 | HP:417 | @empty-state @phase3 @ac-7.5 | Exactly one empty state is shown at a time | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| HP:447 | HP:424 | @empty-state @phase3 @ac-7.5 @ac-3.7 | The recorded-no-feeds empty state still points to the links section when that section is empty | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| DSH:142 | DSH:142 | @happy @phase3 @ac-9.1 | With her own record the section gains a "Hiring posts" part after the hiring links part | Pass | api/src/notification/email-hiring-posts.spec.ts, api/test/hiring-posts-summary.int-spec.ts |
| DSH:150 | DSH:150 | @happy @phase3 @ac-9.1 | A new Hiring post shows title link, date, matched technologies and the not-checked label, with no snippet | Pass | api/src/notification/email-hiring-posts.spec.ts |
| DSH:159 | DSH:159 | @boundary @phase3 @ac-9.1 | Up to 10 new Hiring posts are listed, newest first, with a remaining-count line beyond 10 | Pass | api/src/notification/email-hiring-posts.spec.ts, api/test/hiring-posts-summary.int-spec.ts |
| DSH:174 | DSH:174 | @empty-state @phase3 @ac-9.1 | With no new Hiring posts the part says so | Pass | api/src/notification/email-hiring-posts.spec.ts |
| DSH:181 | DSH:181 | @happy @phase3 @ac-9.1 | "New" uses the EPIC-0005 boundary | Pass | api/test/hiring-posts-summary.int-spec.ts |
| DSH:189 | DSH:189 | @happy @phase3 @ac-9.1 | A Hiring post listed in a sent summary is not listed again in the next one | Pass | api/test/hiring-posts-summary.int-spec.ts |
| DSH:196 | DSH:196 | @happy @phase3 @ac-9.1 | Every Hiring Alert feed whose last read failed is listed with label and reason | Pass | api/src/notification/email-hiring-posts.spec.ts |
| DSH:205 | DSH:205 | @happy @phase3 @ac-9.1 | Failing Stack posts feeds and failing Hiring Alert feeds are listed in their own parts | Pass | api/src/notification/email-hiring-posts.spec.ts |
| DSH:214 | DSH:214 | @validation @phase3 @ac-9.1 | Hiring post titles in email are escaped and capped as untrusted text | Pass | api/src/notification/email-hiring-posts.spec.ts |
| DSH:222 | DSH:222 | @sad @phase3 @ac-9.1 | Without her own record the "Hiring posts" part is left out, whatever the shared record says | Pass | api/src/notification/email-hiring-posts.spec.ts, api/test/hiring-posts-summary.int-spec.ts, api/test/qa-hiring-isolation.int-spec.ts |
| DSH:239 | DSH:239 | @happy @phase3 @ac-9.1 | With her own record and no shared record the "Hiring posts" part is shown and the Stack posts parts are left out | Pass | api/src/notification/email-hiring-posts.spec.ts, api/test/hiring-posts-summary.int-spec.ts |
| DSH:250 | DSH:250 | @permission @phase3 @ac-9.1 @ac-6.5 | Another Candidate's record does not add the "Hiring posts" part to a Candidate's summary | Pass | api/test/hiring-posts-summary.int-spec.ts |
| DSH:259 | DSH:259 | @permission @phase3 @ac-9.1 @ac-6.5 | A Candidate's missing record does not remove the "Hiring posts" part from another Candidate's summary | Pass | api/test/hiring-posts-summary.int-spec.ts |
| DSH:267 | DSH:267 | @happy @phase3 @ac-9.1 @ac-10.4 | For a given shared-record state the Stack posts parts are byte-identical with or without her own record | Pass | api/src/notification/email-hiring-posts.spec.ts |
| DSH:280 | DSH:280 | @permission @phase3 @ac-9.1 @ac-6.5 | Each Candidate's summary lists only her own Hiring posts and failing feeds | Pass | api/test/hiring-posts-summary.int-spec.ts |
| DSH:290 | DSH:290 | @concurrent @phase3 @ac-9.1 | A Hiring post stored while the summary is rendering appears in exactly one summary | Pass | api/test/hiring-posts-summary.int-spec.ts |
| DSH:298 | DSH:298 | @happy @phase3 @ac-9.2 | The plain-text summary line adds the count of new Hiring posts separately | Pass | api/src/notification/email-hiring-posts.spec.ts |
| DSH:306 | DSH:306 | @boundary @phase3 @ac-9.2 | The plain-text Hiring posts count is shown for zero and uses the singular and plural forms | Pass | api/src/notification/email-hiring-posts.spec.ts |
| DSH:319 | DSH:319 | @sad @phase3 @ac-9.2 | Without her own record the plain-text line shows no Hiring posts count, even with the shared record | Pass | api/src/notification/email-hiring-posts.spec.ts, api/test/hiring-posts-summary.int-spec.ts |
| DSH:330 | DSH:330 | @happy @phase1 @phase3 @ac-10.4 | The rest of the summary is unchanged apart from the hiring parts | Pass | api/src/notification/email-hiring-posts.spec.ts |
| OUT:29 | OUT:29 | @happy @phase1 @phase2 @phase3 @ac-10.3 | Across every hiring action the only outbound hosts are the allowed ones | Pass | web/src/app/__tests__/hiring-view.test.tsx |
| OUT:54 | OUT:54 | @happy @phase3 @ac-10.3 @ac-7.1 | A feed entry pointing at LinkedIn and a Google redirect is never requested | Pass | api/test/hiring-posts-reader.int-spec.ts |
| OUT:62 | OUT:62 | @sad @phase1 @phase3 @ac-10.3 | A stored or fixture value that points at LinkedIn or Google results is never requested | Pass | api/test/hiring-posts-reader.int-spec.ts |
| OUT:75 | OUT:75 | @sad @phase3 @ac-10.3 | A Google search URL never becomes a Hiring Alert feed, so Eve never requests it | Pass | api/test/hiring-posts-reader.int-spec.ts, api/test/hiring-posts.int-spec.ts |
| OUT:88 | OUT:88 | @happy @phase1 @phase3 @ac-10.2 | Phases 1 and 3 make no AI call and record no spend | Pass | api/test/hiring-posts-reader.int-spec.ts, web/src/app/__tests__/hiring-view.test.tsx |
| OUT:95 | OUT:95 | @happy @phase1 @phase3 @ac-10.2 | Hiring links and Hiring Alert feed reads continue while the cost ceiling has paused paid work | Pass | api/test/hiring-posts-reader.int-spec.ts, api/test/hiring-posts.int-spec.ts |
| OUT:115 | OUT:115 | @happy @phase3 @ac-10.1 | Stored Hiring posts never become Job Postings, Job Sources or Applications | Pass | api/test/hiring-posts-reader.int-spec.ts, web/src/app/__tests__/hiring-view.test.tsx |
| OUT:122 | OUT:122 | @happy @phase3 @ac-10.1 | Hiring posts are never Activation Gate samples | Pass | api/src/stack-posts/stack-posts-separation.spec.ts |
| OUT:128 | OUT:128 | @happy @phase3 @ac-10.1 | Hiring posts do not count toward the daily cap | Pass | api/src/stack-posts/stack-posts-separation.spec.ts |
| OUT:134 | OUT:134 | @happy @phase3 @ac-10.1 | Hiring posts are never ranked | Pass (by construction) | api/src/stack-posts/stack-posts-separation.spec.ts "no file under src/discovery … names its tables" (ranking is src/discovery/rules/ranking.ts); web hiring-posts.test.tsx HP:245 (no 'Ranked'), api hiring-posts.int-spec.ts HP:154 |
| OUT:141 | OUT:141 | @happy @phase3 @ac-10.1 | Discovery, evaluation, ranking and submission code reads neither Hiring posts nor Hiring Alert feeds | Pass | api/src/stack-posts/stack-posts-separation.spec.ts |
| OUT:147 | OUT:147 | @happy @phase3 @ac-10.1 | Hiring Alert feeds do not appear as Job Sources | Pass | api/src/stack-posts/stack-posts-separation.spec.ts |
| OUT:153 | OUT:153 | @happy @phase2 @phase3 @ac-10.1 | The only route from a hiring post to a Job Posting is the Candidate pasting a link | Pass | api/test/hiring-posts-reader.int-spec.ts |
| OUT:160 | OUT:160 | @concurrent @phase3 @ac-10.1 | A Hiring Alert feed read running at the same time as discovery changes no discovery result | Pass | api/src/stack-posts/stack-posts-separation.spec.ts, api/test/hiring-posts-reader.int-spec.ts |
| OUT:166 | OUT:166 | @empty-state @phase3 @ac-10.1 | With no Hiring posts, Job Posting behaviour is unchanged | Pass | api/src/stack-posts/stack-posts-separation.spec.ts |
| OUT:174 | OUT:174 | @happy @phase1 @phase2 @phase3 @ac-10.4 | EPIC-0005 Stack posts tests and existing discovery, ranking, submission and notification tests pass unchanged | Pass with note | regression-2 + reruns; existing tests changed for approved reasons only (G-06) |
| OUT:197 | OUT:197 | @happy @phase1 @phase2 @phase3 @ac-10.5 | The EPIC-0007 test suite runs with every live network call blocked | Pass (harness) | e2e support/outbound-stub.mjs (all non-loopback blocked) on 237 tests; api specs assert outbound.urls == [] in afterEach |
| CTJ:342 | CTJ:342 | @happy @phase3 @ac-8.1 | A Hiring post row's "Check this job" control opens an empty URL field for that row | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| CTJ:352 | CTJ:352 | @happy @phase3 @ac-8.1 @ac-10.3 | Opening the row field never fetches the LinkedIn post | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| CTJ:360 | CTJ:360 | @happy @phase3 @ac-8.2 | Submitting from a row follows the same pasted-link flow | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| CTJ:369 | CTJ:369 | @happy @phase3 @ac-8.2 | Submitting a hidden link from a row shows the EPIC-0006 hidden line in that row | Pass | web/src/app/__tests__/hiring-phase3-gate.test.tsx |
| CTJ:377 | CTJ:377 | @sad @phase3 @ac-8.2 @ac-5.5 | A row field shows the LinkedIn warning for a linkedin.com URL | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| CTJ:384 | CTJ:384 | @validation @phase3 @ac-8.2 @ac-5.3 | A row field shows the existing empty-link error | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| CTJ:390 | CTJ:390 | @happy @phase3 @ac-8.2 | Submitting from a row changes nothing about the Hiring post and stores no link between them | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| CTJ:398 | CTJ:398 | @happy @phase3 @ac-8.1 | Opening one row's field leaves the other rows' fields closed | Pass | web/src/app/__tests__/hiring-posts.test.tsx |
| HSL:89 | HSL:89 | @happy @phase1 @phase3 @ac-3.6 | Once Phase 3 ships the instruction names Hiring Alert feeds | Pass | web hiring-search-links.test.tsx "HSL:78 @phase3 …HOWTO-FEEDS"; e2e OUT3-02 "(HSL:87)" (r4 labels, G-08) |
| HSL:524 | HSL:524 | @happy @phase1 @phase3 @ac-3.8 | Changing settings never changes registered Hiring Alert feeds or stored Hiring posts | Pass | api/test/hiring-posts-reader.int-spec.ts, web/src/app/__tests__/hiring-search-links.test.tsx |
| HV:104 | HV:104 | @happy @phase1 @phase2 @phase3 @ac-1.2 | With all three phases shipped the Hiring view shows exactly four sections in order | Pass | web/src/app/__tests__/hiring-view.test.tsx, e2e/tests/hiring-view.phase2.spec.ts |
| HV:135 | HV:135 | @permission @phase2 @phase3 @ac-1.3 @ac-6.6 | Every write from the Hiring view without a valid CSRF token is refused and changes nothing | Pass | api/test/hiring-posts.int-spec.ts, web/src/app/__tests__/hiring-alert-feeds.test.tsx, web/src/app/__tests__/hiring-view.test.tsx |
| HV:150 | HV:150 | @permission @phase2 @phase3 @ac-1.3 | A write from the Hiring view without a session is refused before the CSRF check | Pass | api/test/hiring-posts.int-spec.ts |
| HV:159 | HV:159 | @happy @phase2 @phase3 @ac-1.3 | A successful write in the Hiring view shows a success toast | Pass | web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HV:172 | HV:172 | @sad @phase2 @phase3 @ac-1.3 | A refused write shows the API error and keeps the input | Pass | web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HV:185 | HV:185 | @sad @phase2 @phase3 @ac-1.3 | A network failure on a Hiring view write shows a retry error and keeps the input | Pass | web/src/app/__tests__/hiring-alert-feeds.test.tsx |
| HV:194 | HV:194 | @happy @phase1 @phase2 @phase3 @ac-1.3 | Every control in the Hiring view is reachable and operable by keyboard alone | Pass | web/src/app/__tests__/hiring-view.test.tsx |
| HV:201 | HV:201 | @happy @phase1 @phase2 @phase3 @ac-1.3 | Every control in the Hiring view has an accessible name | Pass | web/src/app/__tests__/hiring-view.test.tsx |
| HV:231 | HV:231 | @happy @phase1 @phase3 @ac-1.3 | Every linkedin.com or google.com link in the Hiring view opens in a new tab without opener or referrer | Pass | web/src/app/__tests__/hiring-posts.test.tsx, web/src/app/__tests__/hiring-view.test.tsx |
| HV:291 | HV:291 | @boundary @phase1 @phase2 @phase3 @ac-1.4 | "Check this job" shows C-HP-CHECK-HELP-SOLO exactly when the C-HP-HINT note is not rendered | Pass | web/src/app/__tests__/hiring-phase3-gate.test.tsx |
