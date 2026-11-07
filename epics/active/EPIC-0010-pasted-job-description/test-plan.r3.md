# EPIC-0010 QA gate r3: SEC-R-02 stuck-checking recovery

**Verdict: PASS** (no blockers)

- Mode: bug verification, gate session. I did not author this candidate's code or tests.
- Candidate: `fix/sec-r-02-stuck-checking` at `b3a9b7d69906a0b85889e32bd9a3cda863bdb2ef`, clean working tree before and after the runs.
- Diff base: `origin/main` (66261891, merged at 1ef5dd1f). Fix commits 99b4dd3e, 4354e81e, b3a9b7d6.
- Authority: `bug-sec-r-02.md`; EPIC-0006 `prd.r4.md` AC-7.10 to AC-7.17; `gherkin/stuck-checking-recovery.feature`; `architecture-stuck-checking.md`.
- I changed no product or test code. The only file I wrote is this report.

## Commands and results

All commands ran in `apps/api`. Docker was up and testcontainers started Postgres.

| Command | Result |
|---|---|
| `npx vitest run --project unit` | PASS: 133 files, 5767 tests, 0 failed, 0 skipped |
| `npx vitest run --project integration` (whole project) | PASS: 165 files, 4721 tests, 0 failed, 0 skipped |
| `npx tsc -p tsconfig.json --noEmit` | PASS (exit 0) |
| `npx eslint .` | PASS (exit 0; only a typescript-eslint deprecation warning from tooling) |
| Targeted verbose rerun: `stuck-checking`, `stuck-checking-pasted`, `stuck-checking-migration`, `qa-stuck-checking-gaps`, `database` int-specs | PASS: 5 files, 89 tests |

The integration log contains one `ERROR [DiscoveryJobs] discovery.stuck_requeue_failed`. The test "a failed recovery does not stop the source read step" triggers that error on purpose, and the test passed.

## Web and e2e

`git diff --stat origin/main...HEAD -- apps/web apps/e2e` is empty. Outside `apps/api` and `epics/`, the diff touches no files at all, including `packages/`. I ran no web or e2e suites.

## Migration chain 0001 to 0032

- `test/database.int-spec.ts` "migrate CLI > applies migrations to an empty database via the shared migrator" creates an empty database and runs `migrateToLatest`. It asserts the applied list in order from `0001-dashboard-auth` to `0032-stuck-checking`. It passed.
- `src/db/migrations/index.spec.ts` (keys strictly increasing and unique, last is `0032-stuck-checking`) and `qa-migration-numbers.spec.ts` ("numbers run 0001 to 0032 with no gap and in order") both pass in the unit run.
- `schema-markers.ts` lists `"0032-stuck-checking"`. `boot-marker.int-spec.ts` passes: boot fails with `missing 0032-stuck-checking` when the marker row is deleted.
- `stuck-checking-migration.int-spec.ts` covers registration after 0031, the backfill of existing `checking` rows, and down then up. It passes.
- Every name-list spec that pins the tail now ends at 0032: slice1-upgrade, stack-feed-migration, qa-hiring-isolation, qa-apply-anyway-bounds, qa-migration-seed, multi-candidate-migration, pasted-description-migration. Each one passes.
- Files in `src/db/migrations` share a prefix only with their `.spec.ts` or `.seed.ts` companion files (0004, 0011, 0018, 0020, 0027). No two migrations share a number.

## Scenario map: stuck-checking-recovery.feature (43 scenarios)

Unless noted, tests are in `apps/api/test/stuck-checking.int-spec.ts`. All tests listed passed.

| Line | Scenario | Test |
|---|---|---|
| 50 | >15 min, no evaluation, counts toward Check again | `stuck:50 …` |
| 61 | queued, not started 20 min, stuck | `stuck:61 …` |
| 69 | stuck is not a status | `stuck:69 …` |
| 81 | Outline: strictly more than 15 min | `stuck:81 entered 09:45:00, read at %s` ×5 + `stuck:81 boundary at millisecond precision` |
| 97 | Outline: lock held, never stuck | `stuck:97 …` ×3 (also `qa-stuck-checking-gaps` "lock held in another database") |
| 111 | Outline: non-checking status never stuck | `stuck:111 …` ×5 |
| 129 | Outline: each move into checking restarts the timer | `stuck:129` ×6 (discovery backfill, paste backfill, Check again failed, Check again stuck, scheduled re-queue, evaluator at cost-pause release) |
| 148 | first store starts the timer | `stuck:148 …`; pasted: `stuck-checking-pasted` "a new pasted description stores checking_since at paste time" |
| 156 | re-queued, new job dies, stuck again | `stuck:156 …` |
| 171 | checking at ship becomes stuck within 15 min | `stuck-checking-migration` "stuck:171 / :187 …" |
| 179 | checking at ship with lock held not stuck | `stuck-checking-migration` "stuck:179 …" |
| 187 | ship moves no row, no model call | `stuck-checking-migration` "stuck:171 / :187 …" |
| 197 | Check again claims stuck with failed/not-checked | `stuck:197 …` |
| 211 | panel count includes stuck, text unchanged | `stuck:211 / :218 …` |
| 218 | action shows when only stuck postings count | `stuck:211 / :218 …` |
| 224 | claimed stuck evaluated through normal path | `stuck:224 …`; pasted: `stuck-checking-pasted` "Check again recovers the stranded description …" |
| 232 | Kofi's Check again → waiting (D13) | `stuck:232 …` |
| 241 | not yet stuck: queues nothing | `stuck:241 …`; pasted: "inside its 15 minutes is left alone by both recoveries" |
| 248 | ignores hidden stuck | `stuck:248 …` |
| 260 | Ada claims none of Kofi's | `stuck:260 …`; pasted RLS: "Kofi's stranded private pasted description stays checking …" |
| 269 | Outline: refused request claims nothing | `stuck:269` ×3 (no CSRF, wrong CSRF, no session) |
| 285 | 08:00 run re-queues and logs count | `stuck:285 …`; `qa-stuck-checking-gaps` "stuck:285 (read started)"; pasted: "the 08:00 run's requeueStuck recovers it" |
| 294 | scheduled re-queue normal path | `stuck:294 …` |
| 302 | Outline: re-queues with no source read (P18) | `stuck:302` ×2 |
| 316 | global pause: evaluated, only submission waits | `stuck:316 …` |
| 325 | none stuck: logs zero | `stuck:325 …` |
| 332 | lock held: not re-queued | `stuck:332 …` |
| 340 | no invitee re-queue | `stuck:340 …`; pasted RLS test |
| 350 | spend tick recovers nothing | `stuck:350 …` |
| 359 | Outline: hidden stuck → AC-7.1 state, no call (P19) | `stuck:359` ×6; pasted: "a stranded pasted link follows P19" |
| 378 | hidden → not_checked counts after save | `stuck:378 …` |
| 386 | hidden for Ada, stuck for Kofi: left alone | `stuck:386 …` |
| 397 | Outline: cost pause, waits, no spend | `stuck:397` ×2 |
| 411 | ceiling stops mid-queue | `stuck:411 …` |
| 420 | no new budget, cap or price | **No named test.** Checked by diff: no budget, ceiling, price or setting lines added under `apps/api/src`; the diff changes no files in `packages/` or `apps/web`. See Q-1. |
| 429 | Outline: re-queued twice, evaluated once | `stuck:429` ×5 |
| 446 | second job, lock held, no-op | `stuck:446 …` |
| 454 | second job, already finished, no-op | `stuck:454` ×2 |
| 462 | re-queue racing lock holder claims nothing | `stuck:462 …` |
| 471 | re-paste racing Check again: one evaluation | `stuck:471 …`; pasted: "after recovery a re-paste … no longer gets still_checking 409" |
| 482 | same "Checking" state, no stuck label (UI) | **No named test.** Checked by diff: `apps/web` and `packages/` unchanged against origin/main. API status values are unchanged (asserted in `stuck:69`). See Q-1. |
| 490 | poll-timed-out message unchanged (UI) | **No named test.** Checked by diff: `apps/web` is unchanged. See Q-1. |
| 497 | no copy string added or changed | **No named test.** Checked by diff: `apps/web` is unchanged. See Q-1. |

Bug-brief regression (SEC-R-02, pasted rows stranded in `checking`): all six tests in `stuck-checking-pasted.int-spec.ts` pass, as does `posted-date-repaste.r4.int-spec.ts`.

Coverage: 39 of 43 scenarios map to passing executable tests. The other four are "nothing changed" assertions (420, 482, 490, 497). I verified each one against the candidate diff.

## Findings

- **Q-1 (minor, non-blocking; Gherkin index and test owner):** `gherkin-index.md` and the feature footer say "43 automated". Scenarios 420, 482, 490 and 497 have no test that names them. This candidate does not touch web, copy or cost settings, so the diff confirms each one. If the index claim is to hold, a later change should add a copy-catalogue snapshot test and a no-new-setting assertion. Raise it with the Gherkin owner rather than blocking SEC-R-02.

No failures, so I created no comparison worktree at origin/main.

## Blockers

None.

## TL;DR

- PASS on `b3a9b7d6`. Unit: 133 files and 5767 tests pass. Integration (whole project, testcontainers): 165 files and 4721 tests pass. No skips. Lint and typecheck are clean.
- The migration chain 0001 to 0032 applies from scratch (`database.int-spec` "migrate CLI"). `index.spec`, `qa-migration-numbers.spec`, `schema-markers` and `boot-marker` all agree that 0032-stuck-checking is last.
- 39 of 43 `stuck-checking-recovery.feature` scenarios map to passing tests, along with all six SEC-R-02 pasted-description tests. The other four (420 no new budget; 482, 490 and 497 UI and copy unchanged) have no named test. The diff confirms each: web, e2e and packages are untouched. This is non-blocking finding Q-1 for the Gherkin owner, whose index claims 43 automated.
- Web and e2e: the diff is empty, so I ran neither. There were no failures, so I needed no origin/main comparison. No blockers.
