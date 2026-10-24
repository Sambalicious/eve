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
