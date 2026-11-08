# EPIC-0011 integration

Worktree: job-assistant-worktrees/epic-0011, branch epic-0011/simplify-eve. Nothing pushed, no PR.

## Merges
- epic-0011/be, epic-0011/fe, epic-0011/qa merged (no conflicts). origin/main merged (c91e692d, no conflicts). Main's new files: factory adapters, turbo.json, package.json only.
- Migration 0033: main added no migrations; no renumbering needed.
- No mechanical fixes were needed.

## Candidate commit
Code state = 892e56e2 plus the commit that adds this file (see git log; the doc commit changes no code).

## Commands and results
| Command | Result |
|---|---|
| contracts build | pass |
| pnpm typecheck (5 pkgs) | pass |
| pnpm lint (5 pkgs) | pass |
| api test:unit | pass, 5768/5768 |
| api test:int | 6 failed / 4870 (see below) |
| web test | 3258/3259; 1 flaky (passes in isolation, 19/19) |
| web build (incl. prerender, public-output) | pass |
| web check:budget | FAIL: dashboard chunk drift (known open item, script untouched) |

## Failures
All six int failures are in QA-authored specs (apps/api/test/qa-epic-0011-*), not Backend logic:
- c1-offer "minimal record" and c3 BRD:100: fixture `insertApplication` (test/support/qa-epic-0011.ts:46) violates DB check `application_deleted_has_final_status`.
- c3 BRD:92: fixture violates `application_blocked_pair` (documents_blocked with no submission state).
- c3 BRD:114, c4 "detail keeps v1.27.0 shape" (500 instead of 200): not diagnosed to root cause; the detail 500 is a possible Backend issue if the fixture is valid. Log: "Stored Job Preferences history row matches neither v1.25.0 nor 0018 shape" appears in the run and may belong to a different test.
- migration-0033 UPG:48: the test re-runs `up()` which does `create table candidate_view_setting` (already exists); the spec needs to run only the seed SQL or drop the table first.

BLOCKER[qa]: fix fixtures/specs above (check constraints, UPG:48 re-run).
BLOCKER[backend-engineer] (conditional): after QA fixes, confirm GET /v1/applications/{id} returns 200 for a valid fixture; if still 500, it is a Backend defect.
Web: epic-0011-board.test.tsx "AC-6.6 menu works from the keyboard alone" is order/load-sensitive (passes alone). BLOCKER[frontend-engineer] (low): stabilise it.

## Open items (not fixed)
- check:budget dashboard chunk drift (Home 3790 B -> 7532 B vs 0.5 KB allowance, EPIC-0003 OPEN-FE-1).
- apps/e2e legacy specs still target the old nav; QA updating in epic-0011-qa; re-merge later.

## TL;DR
All three branches and origin/main merged cleanly; migration 0033 is free. Typecheck, lint, API unit, web build pass. 6 API int failures are mostly QA fixture defects (one detail-500 needs confirming), plus one flaky FE test and the known budget drift. Not VERIFIED.
