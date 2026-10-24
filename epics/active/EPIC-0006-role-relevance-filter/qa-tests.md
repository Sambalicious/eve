# EPIC-0006 QA tests (step [5e], test authoring)

Actor: QA Engineer, test-authoring session. I wrote no product code and do not run the [6a] gate. Branch `epic-0006/qa`.

Inputs: `gherkin/` r4 (whole), `api-contract.r1.md` v1.18.0 (shapes, paths, codes), `copy-deck.r1.md` (strings), `prd.r2.md`, `architecture.r1.md` (observed source fields, migration steps).

## TL;DR

- 279 tests in 8 spec files, plus 3 helper and fixture files. All are written from the Gherkin and the contract. None reads the implementation.
- **All are expected to fail until EPIC-0006 lands.** API tests fail at setup until migration `0020-role-relevance` exists (`column "target_role_families" … does not exist`). Migration tests fail on one explicit assertion: `0020-role-relevance must be registered in migrationsFor()`. Web tests render the app and fail on the missing UI. A few negative assertions (for example "no hidden line when nothing is hidden") already pass.
- The tests compile against the backend's v1.18.0 contract exports from `epic-0006-be@ab72269`, built into this worktree's gitignored `packages/contracts/dist`. On this branch alone, `@eve/contracts` lacks those exports until the backend commit merges.
- There is no Playwright e2e runner in the repo; `apps/web/scripts/*.mjs` holds only ad-hoc sweeps. So the UI journeys are Vitest + RTL + MSW, as in the rest of `apps/web`. The real-browser pass belongs to the QA gate.

## Files

| File | Runner | Tests | Covers |
|---|---|---|---|
| `apps/api/test/support/epic-0006.ts` | helper | — | Raw-SQL seeding of shared facts (`posted_at`, `posted_date_kind`, `seniority_marker`) and per-Candidate rows (`not_checked`), criteria setters, a second signed-in Candidate, `list()` parsed with `jobPostingsResponseSchema`, the queued `evaluate.posting` reader |
| `apps/api/test/fixtures/epic-0006-sources.ts` | fixture | — | Recorded job shapes for Greenhouse, Lever, Ashby, Himalayas, Remote OK, Remotive and We Work Remotely, using the Architect's observed fields |
| `apps/api/test/job-postings-visibility.epic-0006.int-spec.ts` | api integration | 73 | List visibility, `hiddenCounts`, ranks, cursors across a save, age and the WAT boundaries, detail `hiddenReason`, 409 `posting_hidden`, per-Candidate isolation, `waitingReason`, `recheckableCount` |
| `apps/api/test/check-again-and-criteria.epic-0006.int-spec.ts` | api integration | 54 | `POST /v1/job-postings/check-again` (claim, dedupe, concurrency, CSRF, strict body, pauses, Operator vs non-Operator `movedTo`); Job criteria GET/PUT `targetRoleFamilies`/`seniorityFloor` validation; settings applied to stored postings with no AI, fetch or spend |
| `apps/api/test/ingestion-and-evaluation.epic-0006.int-spec.ts` | api integration | 56 | Posted-date parsing for each source, epoch units, offset-less UTC, validity bounds, ATS resolution, pasted links, backfill, starting status `not_checked`, the evaluator gate (`"hidden"`), in-flight calls, the gate per Candidate |
| `apps/api/test/role-relevance-migration.epic-0006.int-spec.ts` | api integration | 23 | Migration 0020 on fresh test databases: columns, checks, defaults for every Candidate, ordering after 0019, the schema marker, no deletes, reclassification, the Operator-only duty rule, markers, the JSON log, no network, statuses unchanged, the live distribution, idempotency, rollback |
| `apps/api/test/classifier-and-seniority.epic-0006.int-spec.ts` | api integration | 9 | Black-box classifier (all AC-1.3 fixture, boundary and precedence titles) and seniority marker (every AC-2.2/2.3 title), stored at discovery |
| `apps/api/test/performance.epic-0006.int-spec.ts` | api integration | 3 | AC-9.1 local proxy: 5,000 postings, 2,000 hidden; list p95 and save p95 |
| `apps/web/src/app/__tests__/epic-0006-helpers.tsx` | helper | — | A self-contained MSW fake of the v1.18.0 list, detail, paste, check-again and criteria endpoints, parsed with contract schemas |
| `apps/web/src/app/__tests__/role-relevance-board.epic-0006.test.tsx` | web vitest | 43 | Hidden-count line, empty states, age labels, family labels, the Check again panel, dialog and toasts, Not checked yet and failure lines, the waiting notice variants, the detail hidden notice, the paste result |
| `apps/web/src/app/__tests__/role-relevance-settings.epic-0006.test.tsx` | web vitest | 18 | Role families and Seniority fields, defaults, saves, zero-family refusal, server field error, keyboard, filter-panel labels |

Every `describe` names its `@AC-x.y` tags. Every test name starts with `<feature>:<line>`, the Gherkin scenario it covers.

## Scenario → test mapping

The second column gives the Gherkin file and lines; the third gives the spec file and its `describe`.

| AC | Gherkin | Test |
|---|---|---|
| AC-1.1 | role-family-catalog:21-30 | classifier `AC-1.1`; visibility `AC-3.7` "family key %s is a valid filter value" |
| AC-1.2 | role-family-catalog:31-82 | board `AC-1.2`; settings `AC-1.5…`, `AC-1.2 … filter panel` |
| AC-1.3, 1.4 | role-family-catalog:84-247 | classifier `AC-1.3 @AC-1.4` (one discovery run, every fixture title; whole-word cases; pre-filter null) |
| AC-1.5, 1.6, 2.1 | target-families:28-340 | check-again-and-criteria `AC-1.5 …` (API); settings (UI, keyboard, a11y names and descriptions) |
| AC-1.7, 3.2 | hidden-postings-board:47-163 | visibility `AC-1.7`, `AC-3.2` |
| AC-2.2–2.4 | seniority-floor:26-215 | classifier `AC-2.2…` (markers); visibility `AC-2.2` (floor hides only entry) |
| AC-3.1, 3.11 | board:165-180, 483 | visibility "board:165", "board:173" |
| AC-3.3 | board:181-220 | visibility `AC-3.3` |
| AC-3.4 | board:224-264 | visibility `AC-3.4`; per-candidate counts |
| AC-3.5 | board:266-347 | board `AC-3.5` |
| AC-3.6, 8.4 (UI) | board:347-410 | board `AC-3.6` |
| AC-3.7 | board:402-471 | visibility `AC-3.7` (cursors across a save, non-target filter) |
| AC-3.8 | applications-and-links:28-117 | visibility `AC-3.8` (API); board `AC-3.8` (notice and links) |
| AC-3.9 | applications-and-links:154-175; per-candidate:161 | visibility `AC-3.9`, per-candidate:161 |
| AC-4.1–4.4 | settings-apply-to-stored-postings | check-again-and-criteria `AC-4.1…`; board `AC-4.3` |
| AC-5.1–5.4 | posted-date:57-345 | ingestion `AC-5.2`, `AC-5.4`, `AC-5.3` |
| AC-5.5, 5.7 | posted-date:352-398 | ingestion `AC-5.5 @AC-5.7`; board `AC-5.7` |
| AC-5.6, 5.8 | posted-date:402-523; per-candidate:205-245 | ingestion `AC-5.6 @AC-5.8` |
| AC-6.1–6.6 | posting-age | visibility `AC-6.1…` (day 30, 31, 60 and 61 at WAT, instants either side of 23:00Z, midnight roll); board `AC-6.3` (labels, `<time>`, detail facts) |
| AC-7.1, 7.10 | evaluation-of-hidden-postings | ingestion `AC-7.1 @AC-7.10` |
| AC-7.3–7.5, 7.9 | check-again-and-worker-key | check-again-and-criteria `AC-7.3…`, `AC-7.5…`, `AC-7.4…`; board `AC-7.3` |
| AC-7.4 (waiting reason) | per-candidate:347-398 | visibility `AC-7.4`; board `AC-7.4` |
| AC-7.8 | evaluation-of-hidden:172 | ingestion "AC-7.8" (fake gateway only) |
| AC-8.1–8.5 | migration-and-performance:31-284 | migration spec |
| AC-9.1 | migration-and-performance:286-305 | performance spec (local proxy) |
| per-Candidate tenancy | per-candidate-tenancy | visibility "per-candidate:*", check-again-and-criteria "per-candidate:*", ingestion "per-candidate:*" |

The following are not automated here, by design:

- Worker-side Check again scenarios that need a running pg-boss consumer (check-again:270-330: N metered calls, ceiling mid-queue). The API tests assert that the jobs are queued with `candidateId`. The evaluator tests assert the gate. The gate run should drive the real worker.
- `@manual` VPS p95 (AC-9.1).
- AC-8.6 (live database untouched): no test may touch `eve-postgres-1`.
- 375 px layout and the Designer review items.

## Assumptions and flags for the gate

1. **Slice 8 p95 has no number in the epics.** `performance.epic-0006.int-spec.ts` uses 300 ms p95 per list request on local Testcontainers. Adjust `LIST_P95_MS` if the Architect names a figure. The save budget is EPIC-0004 AC 5.5's 5 s.
2. **Migration log shape.** The test expects one stdout JSON line, as `0012` writes, with `migration: "0020-role-relevance"`, `familiesBefore`, `familiesAfter` and `candidates: [{ candidateId, hidden: { offTarget, belowSeniorityFloor, undated, olderThan60Days } }]`. The architecture names the content but not the keys `familiesBefore` and `familiesAfter`. If the backend chooses other key names, update only those two assertions.
3. **Evaluator return value.** Tests expect `PostingEvaluator.evaluate()` to return `"hidden"` for a posting gated as hidden (architecture: "Return `"hidden"` (AC-7.1)").
4. **pg-boss job payload.** `{ postingId, candidateId }` on queue `evaluate.posting` (architecture "Check again" step 3).
5. **Day-61 posting in Gherkin `posting-age:212`.** A posting is hidden by `posted_at < cutoff`, and the tests assert nothing is written to the row.
6. **Contract 409 message.** Tests use the r1 message `api.error.posting_hidden`. The two Gherkin lines that quote the r0 message are a known `BLOCKER[gherkin]` in the contract.

## How to run

The worktree needs the v1.18.0 contract build. The tests compile once the backend commit with `packages/contracts` is merged or rebased in. Until then, build that contract into the gitignored `dist` without touching source:

```sh
cd packages/contracts
mkdir -p node_modules/.be && git -C ../../../epic-0006-be archive <be-sha> packages/contracts/src | tar -x -C node_modules/.be --strip-components=2
echo '{"extends":"../../tsconfig.json","compilerOptions":{"rootDir":"src","outDir":"../../dist","declaration":true,"types":["node"],"typeRoots":["../../node_modules/@types"]},"include":["src/*.ts"],"exclude":["src/*.spec.ts"]}' > node_modules/.be/tsconfig.json
npx tsc -p node_modules/.be/tsconfig.json
```

Then run the tests (Docker is needed for Testcontainers; they never touch `eve-*`):

```sh
# API integration (Testcontainers Postgres)
cd apps/api && npx vitest run --project integration test/*.epic-0006.int-spec.ts
# one file
cd apps/api && npx vitest run --project integration test/role-relevance-migration.epic-0006.int-spec.ts
# Web (Vitest + RTL + MSW)
cd apps/web && npx vitest run src/app/__tests__/*.epic-0006.test.tsx
```

`pnpm test` at the root runs them with everything else. The integration runner picks up `*.int-spec.ts`, and the web runner picks up `src/**/*.test.tsx`.

Typecheck: `apps/api` reports no errors in `epic-0006` files. `apps/web` reports no errors in `epic-0006` files. Other existing files fail against v1.18.0 until the backend and frontend update them; that work belongs to those sessions.

## Cost

Reporting only. Actual cost: unavailable, because this session has no token or price telemetry. Estimate: see the run's shared feature estimate.

## Repair wave 1 (findings Q-1 to Q-4, gherkin r5)

Base: `586af4e` (implementation, PRD r3, gherkin r5). I edited only the step [5e] test files and wrote no product code. No assertion on approved behaviour was weakened, skipped or removed.

### Fixes

| Finding | File | Change |
|---|---|---|
| Q-1 | visibility | `posting-age:65` rewinds the clock to 2026-09-23. It now signs in its own session of the same Operator at the rewound time and restores `TODAY` in `finally`, so the shared session is never touched in the past. The age assertions are unchanged. |
| Q-2 | `support/epic-0006.ts`, performance | Weak `match_evidence` rows now carry `weak_reason = 'coverage_below_threshold'`, as the `match_evidence_verdict_reason` constraint requires. |
| Q-3 spend | ingestion | `spendRows()` counts only non-discovery spend. The run settles its own `discovery`/`discovery_run` row, which is not evaluation spend. Every "no spend" and "spend > 0" assertion stays. |
| Q-3 quote | `support/epic-0006.ts` | The default posting text includes "Build React features", so the fake model's core-responsibility quote is verifiable. |
| Q-3 shadowing | ingestion | The empty employer-board answers are registered once in `beforeEach`, before any test handler. `serve()` adds only the source under test, so a test's own ATS lookup (Ashby `globex`) wins. |
| Q-3 `http.all` | ingestion | `posted-date:450` fails only outbound requests (a regex that excludes loopback), so supertest reaches the app. "No fetch" is still asserted. |
| Q-3 cost pause | ingestion | The cost pause is set with `cost_paused_month`, and `beforeEach` clears it. In `posted-date:504` the pause starts after the backfilling run, because a discovery run is itself a paid action and does not start during the cost pause (slice 7, SEC-306). All four assertions are kept: queued by the run, no model call, no spend, `waiting_to_be_checked`. |
| Q-3 log key | migration | The test reads `log.hidden`, which is what the product writes (`0020-role-relevance.ts:82`, same shape). |
| Q-3 SQL | migration | `any((select t from c)::text[])` fixes `text = text[]`. The 2,222-row seed now writes a folded title, as live rows have; the product reads `title_folded` as "titled". |
| Q-4 | web board | The hidden notice is the title's container (`parentElement`), not the title itself. Tab content is checked against the `<section>` region named after the tab (no `tabpanel` role exists). Cancel focus is asserted with `waitFor`. |
| Q-4 | web settings | `toHaveValue("80")` and `toHaveValue("85")`: the Match field is a text input. |
| r5 P16 | ingestion, visibility | Undated remote-board postings that are not ATS-resolved (Himalayas, Remote OK, Remotive, WWR) now expect `skipped`/`unsupported_application_system`, hidden as undated, `recheckableCount` 0, no model call. ATS sources (Lever, Ashby) still expect `not_checked`. Added: store-time skips count in neither count, and a pre-filter skip with every family targeted lists nothing. |
| r5 P17 | classifier, visibility | The fixture table now matches r5. Customer Architect is `solutions_customer`. Lead Data Engineer, Head of Data Engineering, Solutions Architect Manager and Metadata Platform Engineer are added. Added: 10 pre-filter-skipped titles are stored `skipped`/`not_software_role` with a null family and no AI call; 6 such titles stay off-target when `data_ml` and `solutions_customer` are targeted; 5 titles that pass the pre-filter are listed when targeted. "Junior Data Scientist" is replaced by "Junior Data Engineer", as in r5. |

### Results on `epic-0006/qa`, final tree

Commands: `apps/api: vitest run --project integration --maxWorkers=4 test/<file>`, one file at a time, each well under the 20-minute cap; `apps/web: vitest run <both epic files>`.

| File | Pass / total |
|---|---|
| `role-relevance-migration.epic-0006.int-spec.ts` | 23 / 23 |
| `classifier-and-seniority.epic-0006.int-spec.ts` | 21 / 21 |
| `job-postings-visibility.epic-0006.int-spec.ts` | 157 / 157 |
| `check-again-and-criteria.epic-0006.int-spec.ts` | 83 / 83 |
| `ingestion-and-evaluation.epic-0006.int-spec.ts` | 128 / 128 |
| `performance.epic-0006.int-spec.ts` | 6 / 6 |
| `role-relevance-board.epic-0006.test.tsx` | 78 / 78 |
| `role-relevance-settings.epic-0006.test.tsx` | 18 / 18 |

No failures remain. Typecheck and lint report no errors in the epic files.

### Notes for the gate

- **Gherkin `posted-date:522` cannot happen in the order written.** Its Given clause, "paid automation is paused for the cost ceiling" before the run, cannot occur, because the run refuses to start (`notStarted("cost_paused")`). The test covers the reachable order: the run, then the pause, then evaluation. Suggest a `BLOCKER[gherkin]` wording fix: "the cost pause starts after the run queues it". This is not a product defect.
- The pre-filter list (P17) and the remote-board starting state (P16) are now the approved r5 behaviour. No candidate product defect was found in this wave.

## Repair wave 1 (run2): gherkin r6

Base: `233697f`, which is gherkin r6 (Q3-1, Q3-3 / P18) plus the gate's gap tests `d6b0c23`. I changed test files only. No assertion was weakened.

### Changes

| Gherkin r6 | File | Change |
|---|---|---|
| posted-date:524 (Q3-1, reordered) | ingestion | The test from run 1 already used this order: backfill and queue, then the cost pause, then evaluation. It is renamed to the r6 scenario and tagged `@AC-5.8 @AC-7.10`. All four assertions are unchanged: queued by the run, no model call, no spend, `waiting_to_be_checked`. |
| applications-and-links:206-221 (AC-3.10, P18) | new `daily-summary.epic-0006.int-spec.ts` | The real `NotificationSender` (in `NotificationWorkerModule`) runs with a recording Mailer and the real renderer. The seed: a hidden `not_software_role` skip, a visible weak skip, a `documents_failed` Application on hidden Solutions Architect at Globex, and a `documents_blocked` Application on visible Senior Frontend Engineer at Hooli. Asserts: the "Skipped" section holds only "Frontend Engineer at Initech: weak core Match"; the "Failures" section holds only "Senior Frontend Engineer at Hooli: document validation blocked". |
| applications-and-links:224 (AC-3.10) | daily-summary | 40 hidden postings stored that day give exactly one summary, no "hidden" text, and "Nothing was skipped." |
| evaluation-failure-lines:78-84 (AC-7.7, P18) | daily-summary | A visible `timed_out` evaluation failure does not appear in the failure list ("Nothing failed."), and the summary does not contain "Paste the link again later". |

The gate's `qa-gate-gaps.epic-0006.int-spec.ts` is not mine. I ran it and did not edit it.

### Results on `epic-0006/qa`, final tree

| File | Pass / total |
|---|---|
| `role-relevance-migration.epic-0006.int-spec.ts` | 23 / 23 |
| `classifier-and-seniority.epic-0006.int-spec.ts` | 21 / 21 |
| `job-postings-visibility.epic-0006.int-spec.ts` | 157 / 157 |
| `check-again-and-criteria.epic-0006.int-spec.ts` | 83 / 83 |
| `ingestion-and-evaluation.epic-0006.int-spec.ts` | 128 / 128 |
| `performance.epic-0006.int-spec.ts` | 6 / 6 |
| `daily-summary.epic-0006.int-spec.ts` | 3 / 4 (1 expected red) |
| `qa-gate-gaps.epic-0006.int-spec.ts` (gate's) | 8 / 8 |
| `role-relevance-board.epic-0006.test.tsx` | 78 / 78 |
| `role-relevance-settings.epic-0006.test.tsx` | 18 / 18 |

### Expected red

- `daily-summary.epic-0006.int-spec.ts` › "applications-and-links:221 the failure list holds 'Senior Frontend Engineer at Hooli' only (expected red pending Q3-2)". Received: both "Solutions Architect at Globex: documents not generated" and "Senior Frontend Engineer at Hooli: document validation blocked". The cause: `NotificationRepository.dailySummaryFacts` filters the skipped list by visibility (`visibleSql`), but not the failures query (`notification.repository.ts:284-294`). This is product defect Q3-2, which Backend is fixing in parallel. The assertion is kept as written and should turn green when that fix merges.

## Repair wave 2 (run2): CR-2 and SEC-603

Base: `601acd6` (candidate `bb4d6f9` plus code-review and security-review reports). I changed test files only. No assertion was weakened.

### CR-2: evaluator-level AC-1.8 (`ingestion-and-evaluation.epic-0006.int-spec.ts`)

Each test stores a visible, dated posting with its store-time family and gives Ada a `checking` row. It then runs the real `PostingEvaluator` with the fake model. The model returns the given duty as the one core responsibility, quoted in the posting text. Each test reads `job_posting.role_family` back.

| Gherkin | Case | Expected stored family |
|---|---|---|
| role-family-catalog:338 | Engineering Lead (`technical_lead`), management duties | `people_management` |
| role-family-catalog:345 | Head of Engineering (`people_management`), hands-on duties | `classifyRoleFamily`'s result, `people_management` (management title) |
| :338/:345 round trip | Lead Engineer: management duties, then a re-check with hands-on duties | `people_management`, then `technical_lead` |
| role-family-catalog:351 ×4 | the outline rows (software_engineering, data_ml, solutions_customer, platform_engineering) | unchanged |
| :351 plus the CR-1 trigger | Senior Frontend Engineer and Senior Backend Engineer with management-only duties | unchanged (`senior_frontend`, `backend`) |
| :262 untitled | null title, null stored family, management duties | `people_management` (the evaluated family) |

### SEC-603: committed regression tests for the threat-model controls

| Control | File | Test |
|---|---|---|
| CHK-5 | check-again-and-criteria | (1) `EvaluationQueue.enqueue` is spied to throw after the claim. Inside the transaction it first checks that the 3 rows read as claimed and that the handle is a transaction. Then: 500 `internal_error`, all 3 rows back to `evaluation_failed`/`not_configured`, no `evaluate.posting` job, `recheckableCount` 3. (2) A trigger on `pgboss.job` makes pg-boss's own insert fail; the claim rolls back, and the same press then succeeds with `{queued: 2}`. |
| CHK-7 | check-again-and-criteria | (1) 929 visible failed postings: Check again returns `{queued: 929}` in under `API_STATEMENT_TIMEOUT_MS` (5 s), with 929 jobs. (2) Another session holds Ada's `job_criteria` row `FOR UPDATE`, so the claim's `FOR SHARE` read waits until the api `statement_timeout` cancels it: 500, nothing claimed, no job. |
| CHK-19 | ingestion | One Greenhouse feed of 100 postings. Posting 42 has `first_published` as an object with `toString`/`valueOf` and `updated_at: 1.5e400` (Infinity after `JSON.parse`). Result: `sourcesFailed` 0, 100 stored, 99 dated `published`, only `GH-8042` undated. |
| CHK-21 | ingestion, check-again-and-criteria | Raw JSON feeds (Greenhouse, Remote OK) with `__proto__`, `constructor.prototype` and `prototype` keys carrying date fields: the posting is undated, the source does not fail, and `({}).date`, `({}).first_published` and `Object.prototype.first_published` stay undefined. A criteria PUT with a `__proto__`, `constructor` or `prototype` key is a strict 400 `bad_request` with nothing stored. A Check again body of `{"__proto__":{…}}` is 400 with nothing claimed. No object is polluted. |
| CHK-30 | role-relevance-migration | (1) With zero status checks on `candidate_posting`, 0020 refuses with "expected one status check … found 0", rolls back and is not recorded. (2) With two checks, it refuses with "found 2" and every check constraint is left unchanged. (3) With exactly one, `candidate_posting_status_check` is the only existing check whose definition changes; it now allows `not_checked`, and new checks appear only on `job_posting` and `job_criteria`. |

Every control was reachable from tests without product changes.

### Results on `epic-0006/qa`, final tree

| File | Pass / total |
|---|---|
| `role-relevance-migration.epic-0006.int-spec.ts` | 26 / 26 |
| `classifier-and-seniority.epic-0006.int-spec.ts` | 21 / 21 |
| `job-postings-visibility.epic-0006.int-spec.ts` | 157 / 157 |
| `check-again-and-criteria.epic-0006.int-spec.ts` | 91 / 91 |
| `ingestion-and-evaluation.epic-0006.int-spec.ts` | 139 / 141 (2 expected red) |
| `performance.epic-0006.int-spec.ts` | 6 / 6 |
| `daily-summary.epic-0006.int-spec.ts` | 4 / 4 (Q3-2 fixed in `bb4d6f9`; no longer red) |
| `qa-gate-gaps.epic-0006.int-spec.ts` (gate's) | 8 / 8 |
| `role-relevance-board.epic-0006.test.tsx` | 78 / 78 |
| `role-relevance-settings.epic-0006.test.tsx` | 18 / 18 |

### Expected red (pending CR-1)

- `ingestion-and-evaluation` › "role-family-catalog:351 Senior Frontend Engineer stored senior_frontend keeps its family after evaluation returns 'Hiring, performance reviews and line management of 6 engineers'". Received `people_management`.
- `ingestion-and-evaluation` › "role-family-catalog:351 Senior Backend Engineer stored backend keeps its family …". Received `people_management`.

Cause: `assessPosting` writes `classifyRoleFamily(title, core)` directly; `reconcileRoleFamily` is not wired in (code-review CR-1). Backend's CR-1 fix is running in parallel. These two tests should pass once it merges. The other 8 AC-1.8 cases already pass, because the lead↔management moves and the title-first families are unaffected.
