# EPIC-0011 QA gate r4: targeted rerun for CR-01

Gate session: QA gate, the same independent session as r1 and r3. No product code was edited. Branch `epic-0011/qa-gate3` is the candidate plus one new e2e test (`e3a43566`) and this report.

Candidate: `epic-0011/simplify-eve` at **`9b0427d6`** ("refresh the viewer after enabling automatic submission (CR-01)").

Verdict: **VERIFIED** (QA scope). This is not merge or deployment authorization.

## Selection and why

- Since r3 (`8ff51401`), the candidate history was rebuilt to split the B-02 snapshot commit, and CR-01 landed.
- `git diff --quiet 8ff51401 9b0427d6 -- apps/api packages apps/e2e` is empty: no API, contract, shared-email or e2e change. `git diff 8ff51401 9b0427d6 -- apps packages` touches only the 4 web files of CR-01: `use-enable-automatic.ts` (invalidates the viewer query), the MSW submission fake, `epic-0011-helpers.tsx`, and the new `epic-0011-cr01.test.tsx`.
- r3 evidence stays valid for API integration (4870/4870), the copy audit, and the e2e journeys outside the selection below (624 passed in r3).
- Rerun: contracts, typecheck, lint, API unit (snapshot guard and rebuilt history), full web unit, web build, check:budget, and the real-stack e2e specs that touch Advanced, Settings, nav, Home, the board and automatic submission. The specs are all five `simplify-eve.*.e11` files, `apply-anyway` (samples and activation), `existing-applications.epic1` (activation checklist) and `settings-b1.gate` (Settings).

## Execution evidence (21:46 to 22:10 UTC, 2026-11-08)

Worktree `job-assistant-worktrees/epic-0011-qagate`, Node v24.22.1, pnpm 10.14.0, Docker 29.9.2. Logs: session scratchpad `logs/r4/`.

| Check | Exit | Result |
|---|---|---|
| `pnpm --filter @eve/contracts build` | 0 | pass |
| `pnpm typecheck` | 0 | pass |
| `pnpm lint` | 0 | pass |
| `pnpm --filter @eve/api test:unit` | 0 | 134 files, 5770/5770. The snapshot guard is green on the rebuilt history, so **B-02 is closed** |
| `pnpm --filter @eve/web test`, first run | 1 | 3272/3273. One timeout (5,007 ms) in `stack-posts-alert-feeds.test.tsx` N-7 "focus on the first invalid field … scrolls it into view", a file CR-01 does not touch |
| `pnpm --filter @eve/web test`, rerun | 0 | 169 files, **3273/3273**, including `epic-0011-cr01.test.tsx`. The N-7 file passed 3 of 3 runs in isolation (92/92), so this is a load-sensitive flake, not a CR-01 regression |
| `pnpm --filter @eve/web build` | 0 | pass |
| `pnpm --filter @eve/web check:budget` | 0 | all pass; dashboard chunk 3,879 B (+89 B over 3,790 B, allowance 512 B) |
| e2e selection on the candidate (`E2E_WEB_PORT=5301`) | 0 | 162 passed |
| e2e selection plus the new CR-01 test, on `e3a43566` | 0 | **163 passed**, 0 failed, 0 skipped (2.8 min) |

## CR-01 on the real stack (gap test added)

The FE fix is covered by a mocked web unit test. To get real-stack evidence for ADV:101 in the same session, the gate added `apps/e2e/tests/simplify-eve.cr01.e11.spec.ts`:
1. The Operator starts with Advanced off and automatic off (gate passed).
2. On `/pause-and-cost` she chooses "Turn on automatic submission", then "Turn on".
3. The database now holds automatic on and Advanced on.
4. She follows the sidebar link to Settings, with no page load. The "Show automatic applying" switch is already checked and disabled, and the Automatic applying group shows in the nav.

The test is a real oracle. With `use-enable-automatic.ts` temporarily restored to its `4a5f9ea5` version (local only, reverted at once, never committed), it fails at "switch is checked". On `9b0427d6` it passes.

## Findings status

| ID | Status |
|---|---|
| CR-01 (code review: viewer not refreshed after enabling automatic) | **Closed**: web unit plus the new real-stack test |
| B-02 (snapshot guard) | **Closed**: API unit 5770/5770 |
| F-01 to F-04, Q-03, the 5 gap scenarios incl. ST:202 | Closed in r3; the code under them is unchanged |
| F-02 Gherkin wording, Q-03 superseded-scenario confirmation | Owner and Gherkin paperwork; not gate failures (r3) |
| UPG:60 | Not automatable (r3) |
| B-01 (Candidate without singleton rows 500s on detail) | Open, pre-existing, unchanged |
| CR-02 and other advisory code-review items | Not in this rerun's scope |
| Flaky N-7 web unit test (`stack-posts-alert-feeds.test.tsx`) | Non-blocking. Suggest a longer per-test timeout or less work inside it (test owner) |

## TL;DR

QA gate r4 on `9b0427d6`: **VERIFIED**. Contracts, typecheck, lint, API unit 5770/5770 (snapshot guard green on the rebuilt history, B-02 closed), web unit 3273/3273 on rerun (one unrelated flake on the first full run, passes 3 of 3 in isolation), web build and check:budget (3,879 B) all pass. 163 real-stack e2e tests covering Advanced, Settings, nav, Home, the board and automatic submission pass, including a new CR-01/ADV:101 test that fails without the fix and passes with it (`e3a43566` on `epic-0011/qa-gate3`). API integration, the copy audit and the other e2e journeys carry over from r3 because no API, contract or e2e code changed. Open but non-blocking: B-01 (pre-existing), the F-02 and Q-03 owner paperwork, and a flaky web unit test. Next: the controller merges the gap test if wanted, then fresh code review and Security confirmation on `9b0427d6`.
