# EPIC-0008 QA gate r2 (recheck after repair wave 2)

Verdict: **VERIFIED (QA gate).** QG-1 to QG-4 remain resolved. QG-10 is resolved. Checks A to D pass. The e2e tier was green in both full runs on a fresh Vite cache, and E8-13 passed 20 of 20 repeats alone. No product defect was found.

## Identity and independence

- Candidate: `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0008`, HEAD `0606f05877279578153d6d624aa4c254ec1bd9a1`.
  - `git status --porcelain` returned 0 lines at the start and at the end of the gate.
  - HEAD was rechecked after the last e2e run and had not moved.
- Verifier: a fresh QA gate session. I did not write the product code, the tests or either repair, and I ran neither earlier gate (`qa-gate.md`, `qa-gate.r1.md`).
- I edited no file in the candidate, changed no assertion and pushed nothing. The only change to the worktree was deleting the generated, untracked `apps/web/node_modules/.vite` before each e2e run, as instructed.
- Evidence is in `.runs/epic-0008/qa-gate-r2/`:
  - `e8-13-repeat20.log`
  - `map.json`, `table.md`, `manual-map.json`
  - `regression.log`, `e2e-static.log`
  - `e2e-run1.log`, `e2e-run2.log`

## Per-finding verdicts

### Repair diff
- `git log --oneline 6f83aab..0606f05`: one commit, `0606f05`.
- `git diff --stat 6f83aab..0606f05`: one file, `apps/e2e/tests/stack-feeds-per-user.epic8.spec.ts`, +54 / −1. Every changed line is inside the E8-13 body (`:269`).
- `git diff --name-only 9db7488..0606f05 -- . ':!apps/e2e'`: empty (exit 0).
- That file contains no `.skip`, `.only` or `fixme` (grep found 0 hits).

| Finding | Verdict | Evidence |
|---|---|---|
| QG-1 (HAF-18/20/21, HP-05 seed the per-Candidate record) | **Resolved (unchanged)** | Wave 2 does not touch those files or helpers. HAF-* and HP-* passed in both full runs. |
| QG-2 (E8-10 network failure through an aborted PUT) | **Resolved (unchanged)** | E8-10 is outside the diff. It passed in both full runs. |
| QG-3 (E8-16 11th-feed limit, no request) | **Resolved (unchanged)** | E8-16 is outside the diff. It passed in both full runs. |
| QG-4 (E8-24 dialog-aware region scan) | **Resolved (unchanged)** | E8-24 and `support/stack-feed-copy.ts` are outside the diff. E8-24 passed in both full runs. |
| QG-10 (E8-13 race with the 409 refetch) | **Resolved** | See the detail below. |

### QG-10 detail

**The capture runs before the request.** Before `stack.registerFeed(SFEED_A)` is called, a `MutationObserver` is installed in the page. On the first DOM state in which the Alert feeds section holds an element whose trimmed text equals `SP8.notVerifiedMessage`, it records:
- the Feed URL input value;
- the section's surface text: its `textContent`, plus `aria-label`, `title`, `placeholder` and `alt`, plus the text of every element referenced by `aria-labelledby` or `aria-describedby`.

The observer fires in a microtask on the same mutation that renders the alert, before React can commit the panel swap, so the check no longer depends on the test's timing.

**Every original assertion is kept.**

| Original assertion (`6f83aab`) | At `0606f05` |
|---|---|
| `response.status()` is 409 | Kept, unchanged |
| The 409 body equals `{ error: { code: "alert_feeds_not_verified", message } }` | Kept, unchanged |
| The message is visible in `feedsSection()` | Replaced by a stricter check: `expect.poll(seen).not.toBeNull()`, which requires the exact message in the section, plus `seen.text` contains the message |
| No banned words in `surfaceText(feedsSection())` | Kept, unchanged; it now runs on the panel shown after the swap. A new check also requires no banned words in the captured state while the message showed |
| `feedRequests(SFEED_A)` has length 0 | Kept, unchanged |
| `stackFeedUrls(BOLA.email)` equals `[]` | Kept, unchanged |

The capture uses the same attribute set as the test's existing `surfaceText` helper, so the banned-words scan covers the same surface it covered before.

**New checks** (`registration-gate:76-83`):
- SFEED_A is kept in Feed URL while the message shows (`urlValue === SFEED_A`).
- At least one GET of `ALERT_FEEDS_PATH` is made after the POST.
- The not-recorded heading (`SP8.verifyMissingTitle`) and the record button are visible.
- The Feed URL field and the Add feed button have count 0.

**Results:**
- Repeats: `pnpm exec playwright test tests/stack-feeds-per-user.epic8.spec.ts -g "E8-13" --repeat-each=20` (from `apps/e2e`; port 5199 free, `.vite` cleared) gave **20 passed**, exit 0, in 39.1 s (`e8-13-repeat20.log`). At r1, E8-13 failed 1 of 5 times alone.
- E8-13 also passed in both full runs.
- The API logs `[ApiExceptionFilter] Error: no result` once per E8-13 run. The r1 logs show the same line (7 times in `e2e-isolated.log`, 83 times in `e2e-run3.log`), so it predates wave 2 and is not a failure.

## Per-check verdicts

### A. Finding verdicts: PASS
See the table above. Commands:
- `git diff --stat 6f83aab..0606f05`: 1 file.
- `git diff --name-only 9db7488..0606f05 -- . ':!apps/e2e'`: empty.

### B. Affected scenarios: PASS (173 of 173 mapped, all observed passing)

**Product code is unchanged since `9db7488`:**

| Command | Exit |
|---|---|
| `git diff --quiet 9db7488..0606f05 -- apps/api apps/web packages` | 0 |
| `git diff --quiet 9db7488..0606f05 -- epics` (Gherkin unchanged) | 0 |
| `git diff --name-only 9db7488..0606f05 -- . ':!apps/e2e'` | 0, empty |

**Mapping:**
- `node ../qa-gate/map.mjs <candidate> map.json` (the first gate's mapper, unchanged) exited 0. It found 173 scenarios, 166 with citations.
- The 7 scenarios without citations are the same 7 the earlier gates mapped by hand: `copy-and-unchanged:134, :141, :163, :178` and `isolation:144, :155, :164`. `manual-map.json` is carried over from r1, and its verdicts stay Pass because the suites it cites passed again here.
- Compared with r1's `map.json`: 0 header differences and 0 lost citing files. One citing file was gained: `registration-gate:76` now cites E8-13 at the e2e tier.

**Table:** `table.md` has 173 rows, all Pass.
- The two r1 Pass-with-note rows (`isolation:123`, `registration-gate:27`) no longer depend on an intermittent test: E8-13 is stable.
- The E8-13 comment still labels it `registration-gate:27 to :105; isolation:123` in its describe title. That is a citation-accuracy note carried under QG-8, not a coverage gap.

**Every citing test passed on `0606f05`:**
- API, web and contracts passed in check C.
- E2E passed in both full runs in check D.

**`@manual` scenarios:** 0.

### C. Regression: PASS (first attempt, no rerun needed)
`pnpm turbo run typecheck lint test --concurrency=1 --force --continue` (`regression.log`, 07:56:50Z to 08:01:20Z) exited 0: 13 of 13 tasks successful, 0 cached, 4m30s.

| Package | typecheck | lint | test |
|---|---|---|---|
| api | pass | pass | 7,322 of 7,322 (220 files) |
| web | pass | pass | 2,633 of 2,633 (129 files) |
| contracts | pass | pass | 857 of 857 (16 files) |
| e2e | pass | pass | support unit tests: 4 of 4 |

- No connection-exhaustion or timeout failures occurred this time, so no isolated rerun was needed. At r1, 12 api failures were connection exhaustion.
- I also ran `pnpm --filter @eve/e2e typecheck` (exit 0) and `pnpm --filter @eve/e2e lint` (exit 0) directly (`e2e-static.log`). This confirms the wave-2 test file compiles and lints.

### D. E2E: PASS (2 of 2 full runs green)
Before each run:
- `lsof -nP -iTCP:5199 -sTCP:LISTEN` returned exit 1 (nothing listening). The only Playwright processes present were idle `playwright-mcp` servers, which do not use 5199.
- `rm -rf apps/web/node_modules/.vite` ran, and the directory was confirmed absent.

Each run used `pnpm --filter @eve/e2e e2e`, whose global setup starts its own stack.

| Run | Window (UTC) | Result | Exit |
|---|---|---|---|
| 1 (`e2e-run1.log`) | 08:01:58 to 08:06:46 | 276 passed, 0 failed, 0 flaky (4.8 m) | 0 |
| 2 (`e2e-run2.log`) | 08:07:01 to 08:11:52 | 276 passed, 0 failed, 0 flaky (4.8 m) | 0 |

Neither log contains "Re-optimizing", so the QG-12 two-React-copies condition did not occur, and HSL-46 and HV-04 passed in both runs.

## Findings status

- QG-1, QG-2, QG-3, QG-4 and QG-10: resolved.
- QG-11 (INFO, Designer): carried. The C-SP-ERR-NOT-VERIFIED message on the stale-page path is replaced within about 40 ms. E8-13 now proves the message renders, but a user effectively cannot read it. This conforms to the Gherkin as written.
- QG-12 (INFO, test infrastructure): carried. Global setup still reuses the Vite dep cache. Both green runs here cleared it manually, so a fresh clone or a dirty cache can still hit the two-React-copies failure. Clearing the cache in global setup, or running `vite --force`, would remove the manual step.
- QG-5 to QG-9 (INFO): carried. QG-8 (stale citations) now also covers:
  - E8-13's describe or test labels (`registration-gate:27 … isolation:123`), although the test exercises `registration-gate:76-83`;
  - the wave-1 note's copy-deck line citation (it says line 119; the string is at line 96).

## Definition of done

Met for the QA gate on `0606f05`:
- Every required tier is green: static, unit, component, integration and e2e.
- All 173 scenarios are mapped to passing tests.
- The fix for the only open blocker (QG-10) is stable over 20 repeats and 2 full runs.
- No assertion was weakened.

This is not release approval. Security candidate review and fresh independent code review still apply to `0606f05`. Because wave 2 changed only an e2e test, their product-code evidence from `6f83aab` carries over, but the review of the changed test file must be fresh.

## TL;DR for downstream agents

QA gate r2 on `0606f05`: **PASS**. Wave 2 changed only E8-13: +54/−1 in one e2e spec, with product code and Gherkin identical to `9db7488`. E8-13 now captures the 409 message with an in-page MutationObserver before the refetch swaps in the panel. Every original assertion is kept, and checks for the kept URL, the second list read and the panel swap were added.

| Check | Result |
|---|---|
| E8-13 alone | 20 of 20 |
| API | 7,322 of 7,322 |
| Web | 2,633 of 2,633 |
| Contracts | 857 of 857 |
| E2E support tests | 4 of 4 |
| Typecheck and lint | clean |
| Full e2e | 276 of 276 twice, exit 0 both times |
| Scenarios | 173 of 173 Pass |

Open items are INFO only: QG-5 to QG-9, QG-11 and QG-12.

## Cost

Mode: `reporting_only`. Actual cost unavailable: this session has no attributable token or price telemetry.
