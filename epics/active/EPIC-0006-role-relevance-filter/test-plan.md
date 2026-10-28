# EPIC-0006 QA gate report (step [6a])

Verifier: a fresh QA gate session. I wrote no EPIC-0006 product code and none of its tests. The authored tests came from the step [5e] session (`qa-tests.md`).
Candidate: branch `epic-0006/role-relevance`, product candidate `04daa1b` (tree `6886464`). HEAD `ef3c3fa` adds only `design-review.md`. The worktree was clean before and after every run; I changed no product code and added no tests.
Base for pre-existing comparisons: `origin/main` `a841b5b` (clean checkout). Latest `origin/main` at merge check: `c01f56b`.
Input hashes (sha256 of concatenated files, first 16 hex): `gherkin/` `26724dcf7ea1f7cf`, `api-contract.r1.md` `1ac5770039dbf351`, `prd.r2.md` `8f9dac89d329a4af`, `qa-tests.md` `52b57636ae77496e`.
Environment: macOS, Node v26.6.0 on the host (v22.23.3 inside `eve-api:local`), Docker 29.9.2, Testcontainers `postgres:17-alpine`. Machine load averages 13 to 18 from unrelated projects. Run window 2026-10-24 11:30Z to 12:22Z. Raw logs: `$TMPDIR/kilo/e6qa2/` (`progress.md` plus one log per command; not committed).

## TL;DR

- **Verdict: FAIL.** The product behaved correctly in every check I could run. The gate still fails because the required checks are not green, and none of the failures is a product defect:
  1. **Integration:** 83 tests fail, all in the step [5e] `*.epic-0006.int-spec.ts` files. Every one of them traces to a test defect or a requirement conflict.
  2. **Web unit:** 9 tests fail, all in the two `*.epic-0006.test.tsx` files, all test defects.
  3. **Merge with latest main:** the merge is textually clean but semantically broken. Main's new EPIC-0002 A0 golden snapshot fails on the merged tree because EPIC-0006 deliberately reclassifies 5 golden postings.
- **Passing checks:**
  - Typecheck and lint pass on all three packages.
  - Contracts unit tests: 730/730.
  - API unit: 3909/3910. The one failure is pre-existing and also fails on base.
  - Every non-epic integration file passes: 80 files. The batches covered 79 files and 1887 tests; `__golden__/controls.int-spec.ts` ran only in the full-project run, where it passed.
  - The real-stack HTTP journey (check 5) passed in full. It ran the real API and the real worker against a throwaway Postgres with `ANTHROPIC_API_KEY` unset: hidden postings, `hiddenCounts`, `ageDays`, a criteria save with no AI call, Check again (CSRF, strict body, queued count, dedupe), worker drain to `not_configured`, and `409 posting_hidden`.
- **Requirement conflicts for the PM, Gherkin and Architect** (FINDING Q-6, Q-7):
  - Remote-board postings that are not ATS-resolved start `skipped`, not `not_checked`.
  - The unchanged pre-filter skips "Data Scientist", "TAM" and other PRD `data_ml` and `solutions_customer` titles. Those postings are then always off-target.

## Results per check

| # | Check | Result | Counts |
|---|---|---|---|
| 1 | typecheck (`@eve/api`, `@eve/web`, `@eve/contracts`) | **PASS** | turbo `--force`, 7/7 tasks, exit 0 (with lint) |
| 2 | lint (same three) | **PASS** | same run, exit 0, no warnings printed |
| 3a | api unit | **PASS** (pre-existing failure only) | 96/97 files, 3909/3910 tests. The 1 failure is pre-existing (env/load) |
| 3b | web vitest | **FAIL** | 118/120 files, 2286/2295 tests. 9 failures, all incorrect tests (qa). Isolated rerun of the two files: 10 fail, 86 pass (1 extra timing failure) |
| 3c | contracts vitest | **PASS** | 13/13 files, 730/730 |
| 4 | api integration | **FAIL** | Full project: 86 files, 2283 tests: 2194 pass, 83 fail, 6 skip. All 80 non-epic files pass. All 83 failures are in 6 `*.epic-0006` files |
| 5 | e2e (real api and worker, throwaway Postgres, HTTP) | **PASS** | 30 HTTP and DB assertions, all as contracted (below) |
| 6 | gherkin coverage | **PARTIAL** | 52 of 59 ACs have passing evidence, 7 have gaps (below) |
| 7 | merge-main | **FAIL** | Clean textual merge with no duplicate migration numbers. The merged tree fails main's `owner-criteria-regression` golden (semantic conflict) |

## Test strategy

- **Selection:** I ran the full suites, with the step [5e] epic files first:
  - Static checks for api, web and contracts.
  - Unit tests: api `--project unit`, web vitest, contracts vitest.
  - API integration: the six `*.epic-0006.int-spec.ts` files one at a time, then the 27 candidate-changed non-epic files in two batches, then the 52 unchanged files in two batches. An empty zsh glob in a fifth batch accidentally ran the whole integration project once (86 files, 201 s). I kept that run as the full-suite datapoint.
- **There is no Playwright runner in the repository.** The e2e tier is therefore an HTTP journey against the real built API and the real worker, with first-party boundaries unmocked:
  - Session: one `dashboard_session` row seeded the way the integration fixtures do (sha256 of a raw cookie token). This replaces only the Google OAuth hop.
  - No AI provider is involved. The worker has no key, so no third-party double is needed.
- **Browser UI evidence:** see `design-review.md`. It is the Designer's real-stack pass at 375 px and 1280 px over the board, Settings, Check again, the hidden detail page and paste. I cite it and did not repeat it.
- **Isolation:** Testcontainers containers, plus a throwaway container `qa6-e2e-pg` on `127.0.0.1:55871` and the API on `127.0.0.1:55872`. Nothing touched the `eve-*` containers, the live database, or ports 3000/5432/5186/5207. Everything I started was stopped and removed: the API process, both containers, the temporary dist, and the two throwaway worktrees.
- **Hang avoidance:** every command ran under a perl process-group timeout wrapper (`to.sh`), with `--maxWorkers=4`. No batch came close to 20 minutes; the longest took 201 s.

## Execution evidence (commands; working directory is the candidate worktree unless noted)

| Check | Command | Exit | Result |
|---|---|---|---|
| typecheck+lint | `to.sh 1100 pnpm exec turbo run typecheck lint --force --filter=@eve/api --filter=@eve/web --filter=@eve/contracts --concurrency=3` | 0 | 7/7 tasks, 22.5 s |
| api unit | `apps/api: to.sh 900 pnpm exec vitest run --project unit --maxWorkers=4` | 1 | 3909/3910 |
| api unit (isolate) | `apps/api: vitest run --project unit src/career-profile/resume-text.spec.ts`, on the candidate and on base `a841b5b` | 1 / 1 | Same test fails on both (`reason: 'timeout'` instead of `'heap_limit'`, 30 s) |
| contracts | `packages/contracts: vitest run --maxWorkers=4` | 0 | 730/730 |
| web | `apps/web: vitest run --maxWorkers=4` | 1 | 2286/2295 |
| web (isolate) | `apps/web: vitest run src/app/__tests__/role-relevance-board.epic-0006.test.tsx src/app/__tests__/role-relevance-settings.epic-0006.test.tsx` | 1 | 86 pass, 10 fail |
| int epic files | `apps/api: vitest run --project integration --maxWorkers=4 test/<file>.int-spec.ts` per file | 1 each | migration 20/23; classifier 10/11; visibility 81/143; check-again 81/83; ingestion 113/128; performance 0/6 (all skipped, setup failed) |
| int visibility (isolate) | same file with `-t '^(?!.*posting-age:65).*$'` | 1 | 128 pass, 11 fail, 4 skip (shows the 401 cascade) |
| int batch A, B | 27 candidate-changed non-epic files | 0 / 0 | 14 files 628/628; 13 files 352/352 |
| int batch C, D | 52 unchanged files | 0 / 0 | 27 files 455/455; 25 files 452/452 |
| int full project | `vitest run --project integration --maxWorkers=4` (empty filter) | 1 | 2194 pass, 83 fail, 6 skip, 201 s |
| e2e | see the e2e section | — | all pass |
| merge | throwaway worktree at `04daa1b`; `git merge --no-commit --no-ff origin/main` (`c01f56b`); `tsc --noEmit`; api unit; golden spec on `origin/main` alone | 0 / 0 / 1 / 0 | Merge clean; tsc 0; unit 3934 pass, 4 fail; golden passes on main alone (20/20) and fails merged |

## Failures and classification

### Web vitest (9 failures; 10 in isolation): all incorrect tests (qa, step [5e] owner)

| Test (file) | Cause | Evidence |
|---|---|---|
| `AC-3.8 reason <4 reasons>: notice title, body…` (board.epic-0006) ×4 | `findByText(title).closest("[role=alert], [role=status], div")` matches the `AlertTitle` div itself, so the body is not inside it. The product renders the body in `AlertDescription`, a sibling (`posting-detail-page.tsx:238-256`). The author's own test finds it (`role-relevance-detail-paste.test.tsx`, passing). | DOM dump in the web log shows only `data-slot="alert-title"` |
| `check-again:150 the panel is above the tabs…` ×3 | Asserts `getByRole("tabpanel")`. The postings page has never used `TabsContent` (base has none either). The panel-above-tablist order assertion runs earlier and passes. | `postings-page.tsx` uses `TabsList` and `TabsTrigger` only |
| `check-again:184 / :195 … Cancel sends nothing` (isolated run only) | Synchronous `toHaveFocus()` on Cancel while the dialog is opening. The author test `check-again.test.tsx:84` uses `waitFor` and passes. `design-review.md` confirms Cancel has initial focus on the real stack. | Timing |
| `target-families:64/:73 defaults…`, `target-families:151 …` (settings.epic-0006) ×2 | `toHaveValue(80)` (a number) on an `<input type="text" inputMode="numeric">` that holds `"80"`. The input type is unchanged from base. | `Expected 80 (number) Received 80 (string)` |

### API integration (83 failures), all in `*.epic-0006.int-spec.ts`

| Group | Count | Classification | Root cause | Evidence |
|---|---|---|---|---|
| visibility: 401 cascade | 51 | incorrect test (qa) | `posting-age:65` (`it.each`) sets the shared `TestClock` back to 2026-09-23. The shared session's `last_active_at` is touched at that past time. When `beforeEach` restores 2026-10-24, the session is more than 14 days idle and expired (`SESSION_IDLE_TIMEOUT_MS`). Every later test in the file gets 401. | Excluding `posting-age:65` drops the file to 11 failures |
| `hold()` helper writes `match_evidence` with `verdict: "weak"` and `weak_reason: null` | 11 (visibility) + 2 (check-again) + 2 (ingestion) + performance `beforeAll` (6 skipped) | incorrect test (qa) | `test/support/epic-0006.ts:120-127` derives `verdict` from `covered*10 >= 70` but always passes `weak_reason: null`. This violates `match_evidence_verdict_reason` (migration 0004). | `error: new row … violates check constraint "match_evidence_verdict_reason"` |
| migration log key | 1 | incorrect test (qa) | The test reads `log.candidates`; the product writes `log.hidden` (same shape). Architecture names no key, and `qa-tests.md` assumption 2 flagged it. | `0020-role-relevance.ts:82` |
| migration test SQL | 2 | incorrect test (qa) | The test's own `hiddenCountsFor` uses `p.role_family = any((select t from c))`, so Postgres raises `operator does not exist: text = text[]`. | Stack trace at test line 400 |
| classifier stored family | 1 | incorrect test (qa) plus requirement conflict (Q-7) | 9 fixture titles (TAM, Technical Account Manager, Data Scientist, Lead Data Scientist, Head of Data Science, Sales Architect, Member of Technical Staff…) are skipped by the unchanged pre-filter, so the stored family is null. Architecture r1:366 sets null on skip. Gherkin AC-1.3 asks only what the classifier returns, and that passes in `role-family-catalog.spec.ts`. | `got null` ×9 |
| ingestion: `spendRows()` counts the discovery run's own settled `discovery_run` spend row | 5 | incorrect test (qa) | Debug run: status `not_checked` (correct), zero model requests (correct). The only `spend_entry` is `category: discovery, purpose: discovery_run`. | `dbg.log` |
| ingestion: `STRONG` reply quotes "Build React features", which is not in the seeded posting text | 2 | incorrect test (qa) | The quote check rejects it, so the posting is weak `no_core_responsibilities` and `skipped`, not `ranked`. | `dbg2.log` |
| ingestion `posted-date:208` | 1 | incorrect test (qa) | `serve()` registers a catch-all empty Ashby handler after the test's own `globex` handler, so the lookup returns `{jobs:[]}`. The board posting is stored unresolved. | Outbound log shows the globex lookup; the stored row is `application_system: Remotive` |
| ingestion `posted-date:450` | 1 | incorrect test (qa) | `http.all("*", HttpResponse.error())` also intercepts the supertest request to the app. | `TypeError: Network error` from msw interceptors |
| ingestion `posted-date:504` | 1 | incorrect test (qa) | Sets `cost_paused: true` without `cost_paused_month`. `SpendLedger.lockControl` clears such a stale pause on the run's first reservation, so evaluation proceeds (provider_error from the fake). Other suites set `cost_paused_month`. | `dbg2.log` |
| ingestion `posted-date:170` (Himalayas, Remote OK, Remotive, WWR) | 4 | **requirement conflict** (Q-6) | Gherkin posted-date:166-180 expects `not_checked`. The product stores `skipped`/`unsupported_application_system` because remote-board postings that are not ATS-resolved are Manual Applications, and `startingState` checks manual before hidden (architecture r1:371: "startingState stays the same for … unsupported-system skips"). The posting is still undated and hidden. | `expected 'skipped' to be 'not_checked'` |

### Pre-existing and environment

- `resume-text.spec.ts` heap_limit: fails alone on the candidate and on base `a841b5b`. Classified pre-existing; it is load-sensitive.
- Merged-tree unit runs: `technology-extraction.spec.ts` (500 ms budget) and `stack-post-match.spec.ts` (1000 ms budget) failed under load. The candidate changes neither source file. Classified environment and not rerun, because of the time box.
- No integration batch hung or exceeded 20 minutes.

## E2E HTTP journey (check 5)

The API is the candidate build (`tsc -p tsconfig.build.json`) on `127.0.0.1:55872`, with `ANTHROPIC_API_KEY` unset and `NODE_ENV=production`.

Database: `qa6-e2e-pg` (postgres:17-alpine) on `127.0.0.1:55871`. Roles and migrations 0001-0020 were applied by `migrateAndGrant`. The 0020 JSON log line was printed.

Seed for the Operator:

| Posting | Family | State |
|---|---|---|
| Senior Frontend Engineer | senior_frontend | failed |
| Senior Backend Engineer | backend | failed, 40 days old |
| Staff Fullstack Engineer | fullstack | not_checked |
| Senior Data Engineer | data_ml | failed |
| Solutions Architect | solutions_customer | failed |
| Junior Frontend Developer | entry level | failed |
| Senior Mobile Engineer | — | undated |
| Staff Frontend Engineer | — | 84 days old |
| Senior React Engineer | — | skipped, unsupported system |

| Step | Observed |
|---|---|
| `GET /v1/job-postings?tab=ranked\|skipped\|all` | `all` lists exactly the 4 visible postings. Hidden postings appear on no tab. `hiddenCounts` is `{offTarget:2, belowSeniorityFloor:1, undated:1, olderThan60Days:1, total:5}`, identical on every tab. `recheckableCount: 3`. `ageDays` is 3, 40, 5, 2 with matching WAT `postedOn`. `targetRoleFamilies` holds the 9 defaults. `waitingReason: null` |
| `GET /v1/job-postings/{id}` ×6 | 200 for hidden postings, with `hiddenReason` `off_target` ×2, `below_seniority_floor`, `undated` (null date fields) and `older_than_60_days` (`ageDays: 84`). Visible posting: `hiddenReason: null`. `rank: null` on all of them |
| `POST /v1/applications` for a hidden posting (off-target, and >60 days) | `409 posting_hidden` with the exact r1 message. A visible, unranked posting gets `409 application_not_eligible` (check order is correct) |
| Check again: no CSRF header / wrong token / no cookie | 403 `csrf_invalid` / 403 `csrf_invalid` / 401 `unauthenticated` |
| Check again: `{"postingIds":[…]}` / `[]` / `null` | 400 `bad_request` ×3; nothing claimed (0 jobs) |
| `GET` criteria, then `PUT` with `seniorityFloor: "show_all"` | 400 `fieldErrors[{seniorityFloor, invalid}]`. Zero families gives `too_few_entries`; `["nope"]` gives `unknown_entry` at position 1 |
| `PUT` +`data_ml`, `all_levels` | 200, version 2. `totalCount` goes from 4 to 6. Senior Data Engineer and Junior Frontend reappear with their stored status (`evaluation_failed`, `not_configured`). `hiddenCounts.total` drops to 3. `ai_call` 0, `spend_entry` 0, no new jobs |
| Check again (Operator) | `200 {"queued":3,"movedTo":"checking"}`; 3 `evaluate.posting` jobs `{postingId, candidateId}`. Hidden rows keep `evaluation_failed`. A second press returns `{"queued":0,"movedTo":"checking"}` and `recheckableCount: 0` |
| Check again after the save | `queued: 2` (the newly visible failed rows) |
| `PUT` back to defaults | 200, version 3; back to 4 visible and 5 hidden; still 0 AI calls and 0 spend |
| Worker (candidate `dist` and contracts mounted into a throwaway `eve-api:local` container, no key, 70 s) | All 5 jobs completed. 3 visible rows went to `evaluation_failed`/`not_configured`. The 2 rows hidden again were skipped with `posting.evaluation_skipped_hidden` (reasons `off_target`, `below_seniority_floor`) and returned to their prior state. `ai_call` 0, non-hosting spend 0 |

Limitation: the worker cannot run on the host because `WORKER_HEARTBEAT_DIR` is hardcoded to `/app/run`. I ran it inside the image instead.

## Gherkin and AC coverage (check 6)

Evidence key: **U** = passing unit or component test (mocked); **I** = passing integration test; **E** = e2e HTTP journey above; **D** = `design-review.md`. A row carries an ✗ when the step [5e] coverage for it is failing.

| AC | Evidence | Gap |
|---|---|---|
| 1.1-1.4 | U `role-family-catalog.spec`, `role-family.spec`, `0020-frozen.spec`; I classifier 10/11; E (13-key `targetRoleFamilies`) | Stored family for pre-filter-skipped titles: ✗ (Q-7) |
| 1.5, 1.6, 1.9, 2.1 | I `role-relevance-criteria.int-spec`, check-again-and-criteria (criteria cases pass); U `role-families-settings.test`; E (validation); D | Settings component ✗ ×2 (test defect) |
| 1.7, 1.8 | U `visibility.spec`; I `role-relevance-board.int-spec`; E | — |
| 2.2-2.4 | U `seniority.spec`, `visibility.spec`; E (below floor; all_levels reveals) | — |
| 3.1-3.4, 3.11 | U `visibility.spec`; I `role-relevance-board.int-spec`; E (`hiddenCounts`, totals, no rank) | Visibility epic file ✗ (401 cascade) |
| 3.5, 3.6 | U `role-relevance-board.test`; D | — |
| 3.7 | U web; I `role-relevance-board.int-spec` | Cursor-across-save ✗ (hold helper) |
| 3.8 | I `role-relevance-board.int-spec`; E (detail 200 plus reasons); U `role-relevance-detail-paste.test`; D | Board epic notice ✗ ×4 (test defect) |
| 3.9 | I `role-relevance-board.int-spec`; E (409 for 2 reasons) | Sample-route 409 only in the ✗ visibility file; not exercised by E |
| 3.10 | I `notifications.int-spec` (non-epic, passes) | No EPIC-0006-specific assertion seen |
| 4.1-4.4 | I `role-relevance-criteria.int-spec`; E (no AI, no spend, statuses unchanged, re-hide) | — |
| 5.1-5.4 | U `posted-date.spec`, `board-readers.spec`; I ingestion (most pass) | Remote boards without ATS ✗ (Q-6); ATS-fallback ✗ (test defect) |
| 5.5, 5.7 | U `visibility.spec`, `role-relevance-detail-paste.test`; E (undated null fields) | — |
| 5.6, 5.8 | I ingestion backfill cases (most pass) | 450/468/504 ✗ (test defects) |
| 6.1-6.6 | U `visibility.spec`; E (`ageDays`, WAT `postedOn`); U web age labels; D | WAT midnight boundaries only in the ✗ visibility file |
| 7.1, 7.10 | I `role-relevance-board.int-spec`; E (worker skips hidden, logs reason) | Discovery-time gate ✗ ×5 (spend helper) |
| 7.2 | U `env-isolation.spec`; `docker-compose.yml:120` passes `ANTHROPIC_API_KEY` to the worker | — |
| 7.3, 7.5 | I check-again-and-criteria (81/83); E; U `check-again.test`; D | — |
| 7.4, 7.9 | I check-again-and-criteria (pause cases pass) | waitingReason cases only in the ✗ visibility file |
| 7.6 | — | **Gap.** No test names it. The checks with a real key (N metered calls, ceiling mid-queue) need a live worker and are by design not automated (`qa-tests.md`) |
| 7.7 | U `role-relevance-board.test`, `reason-line.ts` | — |
| 7.8 | — | **Gap.** In-flight call keeps its verdict: ✗ (STRONG fixture) |
| 8.1-8.5 | I `role-relevance-migration.int-spec` (author, passes); migration epic file 20/23; E (0020 applied, log printed) | 3 ✗ (test defects) |
| 8.6 | Manual, owner cutover; no test may touch `eve-postgres-1` | **Pending manual** (owner) |
| 9.1 | I `role-relevance-perf.int-spec` (author, passes, local proxy) | Epic performance file 0/6 (setup ✗). `@manual` VPS p95 **pending manual** |

## Merge with latest main (check 7)

- `origin/main` is at `c01f56b`, 3 commits past `a841b5b`. They are EPIC-0002 A0 golden snapshots and the snapshot-change guard.
- The merge is clean. The candidate and main changed 0 files in common.
- No migration number is duplicated: 0001-0020 are unique. 0004 has a `.ts` and a `.seed.ts` file; that is on base too, and it is not two migrations.
- On the merged tree, `tsc` passes. `owner-criteria-regression.spec.ts > is byte-equal to the committed snapshot` fails: 5 golden postings change `roleFamily` (other → `data_ml` ×2, `devops_platform` → `platform_engineering`, other → `solutions_customer` ×2).
- The same spec passes on `origin/main` alone (20/20). The cause is EPIC-0006's intended classifier change meeting main's frozen snapshot.
- The snapshot-change guard requires a dedicated snapshot-only commit with a reason, so the regeneration needs an owner decision. It is not a mechanical fix.

## Blockers and repair handoff

- `BLOCKER[qa]` Q-1 to Q-4: correct the step [5e] tests listed above. This needs controller approval, because the oracle owner must change the oracles; I did not touch them. Fix 1 fixes about 51 tests, fix 2 fixes 15 tests plus the performance file, fix 3 fixes 7.
  1. Give `posting-age:65` its own session, or re-sign-in after the clock moves back.
  2. Make `hold()` write `weak_reason` for weak evidence.
  3. Exclude `discovery_run` spend from `spendRows()`, put the STRONG quote in the posting text, register the Ashby test handler after `serve()`'s catch-alls, scope `http.all` to the external host, and set `cost_paused_month`.
  4. Then the migration log key and the `any()` SQL, `closest()`, the `tabpanel` assertion, async focus, and string `toHaveValue`.
- `BLOCKER[backend-engineer]` Q-5: the semantic merge conflict with main's golden. Regenerate `owner-criteria-regression.snap.json` under the snapshot-change rule (a snapshot-only commit that gives the EPIC-0006 reclassification as the reason), or have the Architect decide that main's golden should pin the old classifier.
- `BLOCKER[gherkin]`/`BLOCKER[architect]` Q-6: decide the starting status of undated remote-board postings that are not ATS-resolved: `not_checked` (Gherkin) or `skipped` `unsupported_application_system` (architecture). Either way they are hidden, so there is no spend or visibility impact.
- `BLOCKER[product-manager]` Q-7: PRD AC-1.1 lists "Data Scientist", "TAM", "Technical Account Manager" and "Sales Architect" as titles "that pass the pre-filter". They do not. They are stored as `not_software_role`, which AC-1.7 makes always off-target. A Candidate who selects `data_ml` or `solutions_customer` will never see them. Decide whether to widen the pre-filter (new scope) or correct the PRD wording.

## Edge cases and adversarial scenarios

- A clock or WAT-midnight crossing between a list request and a later cursor page (covered only by the failing visibility file).
- Check again pressed concurrently with a criteria save. The claim locks `job_criteria FOR SHARE`; the concurrency test passes, but a save racing a claim was not exercised at HTTP level.
- A posting hidden between the claim and the worker run. Observed working: the worker logs the skip and returns the row.
- Unicode and folded titles reaching the classifier after the pre-filter (unit-covered; DÉVELOPPEUR passes).
- Undated plus manual remote-board postings (Q-6). The board's `not_checked` line will not include them.

## Risk areas

- The pre-filter and classifier disagree (Q-7). Users who target `data_ml` see far fewer postings than the PRD implies.
- Session idle expiry with a test clock. Any future test that rewinds the clock more than 14 days will cascade 401s in the same way.
- The first-reason order in `hiddenCounts` against the detail `hiddenReason`. Today the agreement is checked only in unit tests and by E.
- Main's golden snapshots now pin classifier output. Every classifier change will need a snapshot commit.
- The worker heartbeat path is hardcoded to `/app/run`, so the worker cannot run outside the container (test ergonomics only).

## Coverage gaps

- AC-7.6 and the checks with a real key: N metered calls and the cost ceiling hit mid-queue. These need a live worker with a sandbox key.
- AC-8.6, the live-database cutover. Owner manual step.
- AC-9.1 VPS p95. `@manual`.
- 375 px layout and keyboard behaviour. Covered by `design-review.md`; DR-2 (focus drops to `<body>` after "Check link") is pre-existing and should be fixed.

## Regression safety net

- `GET /v1/job-postings?tab=all` returns only visible postings, and `hiddenCounts.total` equals the sum of the four reasons.
- `PUT` job criteria changing families makes no AI call and writes no spend.
- `POST /v1/job-postings/check-again` without CSRF returns 403. Any body key returns 400. A second press returns `queued: 0`.
- `POST /v1/applications` for a hidden posting returns 409 `posting_hidden`.
- The worker with no key: claimed visible rows go to `evaluation_failed`/`not_configured`, and hidden rows are skipped with no AI call.
- Migration 0020 applies on a fresh database after 0019, then the api boots.

## Definition of done

Not met. Required checks 3b, 4 and 7 fail. Q-6 and Q-7 are open behaviour conflicts. AC-8.6 and AC-9.1 (VPS) need manual signoff. The product evidence from E, the passing author tests and the Designer's review shows no candidate implementation defect. QA verification is not merge or deployment authorization.

## Cost

Mode: reporting only. Estimate: see the run's shared feature estimate. Actual cost unavailable: this session has no token or price telemetry.

## TL;DR for downstream agents

Candidate `04daa1b` (HEAD `ef3c3fa`):

- **Passes:** static checks, contracts tests, api unit (1 pre-existing failure), every non-epic integration file, and the real-stack HTTP journey with no API key.
- **Fails the gate on:** 83 integration and 9 web failures in the step [5e] epic test files, all classified as test defects or requirement conflicts; and a semantic merge conflict with main's new owner-criteria golden.
- **No candidate product defect was found.**
- **Next routes (controller-owned):**
  - Q-1 to Q-4 to the step [5e] test owner.
  - Q-5 to backend-engineer, for the snapshot regeneration under the snapshot-change rule.
  - Q-6 to Gherkin and Architect.
  - Q-7 to PM.
- **Afterwards:** Security candidate review and fresh independent code review may proceed on the product code. Their verdicts plus a rerun of this gate after the repairs are required before `VERIFIED`.
