# QA gate r2: EPIC-0007 Phase 2, candidate 40771bf

Verifier: a fresh QA gate session. I wrote none of the candidate's product code or tests, including the commits under review. Mode: feature verification, revision round (repair wave 2, QA-R1-01).

## TL;DR

| Check | Result | One line |
|---|---|---|
| QA-R1-01 recheck | **Resolved** | The product fix matches the approved C-BLOCK-12d behaviour: the refusal stays inline on its card. The new regression test fails 3/3 on the pre-fix code (a0c21be) and passes on 40771bf. The original C-BLOCK-12d test is byte-unchanged. |
| 1. affected-scenarios | **Pass** | Every Phase 2 scenario maps to a passing test on 40771bf: E2E 61/61, web `hiring-view.test.tsx` 51/51, `linkedin-host.test.ts` 12/12, api gap file `qa-check-this-job-paste.int-spec.ts` 3/3. |
| 2. regression | **Pass** | `pnpm turbo run typecheck lint test --concurrency=1 --force --continue` exit 0, 12/12 tasks, 0 cached. Web 2098/2098, api 5464/5464, contracts 690/690. C-BLOCK-12d stress at 8 workers × 8 runs: 64/64 processes exit 0, 128/128 test executions passed. |
| 3. e2e | **Pass** | `pnpm --filter @eve/e2e e2e`: exit 0, 61 passed, 0 failed, 0 skipped, 0 flaky. |

New blockers: none. No test files were added in this session, so the candidate is unchanged by QA.

Carried forward, out of scope per the instruction: FU-1 to FU-3 in `follow-ups.md`. That includes QA-G-03 (FU-3, no quiet-host or CI run). The regression run here was again on a loaded host (load average 7 to 24).

## Test strategy

This is a revision-round rerun. The repair `a0c21be..40771bf` changed shared web code (`use-submission-action.ts`, used by every Blocked and Uncertain card action), so I ran the full regression net and the full E2E suite, not a targeted selection.

Tiers:

- Static: typecheck and lint for contracts, api, web and e2e, inside the turbo run.
- Component: Vitest, React Testing Library and MSW in `apps/web`. These are mocked component checks. The QA-R1-01 fix and its test sit in this tier only.
- Real integration: `apps/api` (Nest, Postgres through testcontainers, real auth/CSRF/RLS; MSW only for outbound third-party hosts).
- E2E: Playwright Chromium against Vite and the built api with real Postgres. Declared doubles are unchanged from qa-gate.r1: ATS fixtures through `support/outbound-stub.mjs`, a synthetic `dashboard_session` row instead of Google OAuth, and the single HV-T5 request abort.

No `@manual` scenario is in Phase 2 scope. The Blocked Applications page has no E2E journey for C-BLOCK-12d, so that behaviour is verified at component tier only (see Coverage gaps).

Identities:

| Commit(s) | Author |
|---|---|
| product `c3c24cb`, `824843e` | frontend-engineer |
| E2E `25c578f`, `147bc51`, repairs `6fae41a`, `a0c21be` | QA author session |
| gap tests `c637563`, `8fbffb2` | first QA gate session |
| repair `40771bf` (product + regression test) | frontend-engineer, repair wave 2 |

Environment: macOS (darwin, 14 cores), Node v26.6.0, pnpm 10.14.0, Docker running, other projects loading the host.

## Candidate identity

| Item | Value |
|---|---|
| Worktree | `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0007-p2` |
| Branch | `feat/epic-0007-phase2` |
| HEAD | `40771bf67bdd7e99dea048ab327a941fdbc09975` (recorded in every log header; rechecked before writing this report) |
| Base | `origin/main` `c01f56b` |
| Working tree | clean (`git status --short` empty) before and after every run |
| `apps/web/src/app/__tests__/blocked-applications.test.tsx` | sha256 `0e085f8d698affb8d13ce01461aec1444f172ab9a5e35722cf7474ee0571854c` |
| `apps/web/src/features/resolve-submission/model/use-blocked-card.ts` | sha256 `5eea3269ef7b6da4d36e7db98a4f1d2addc66c2ac34083336804926c3f4b8f07` |
| `apps/web/src/features/resolve-submission/model/use-submission-action.ts` | sha256 `2ae6d187593297e20792d393a9e7d82bd73a6f3706d65d968923b4ed9e988493` |

Input hashes (sha256), all identical to qa-gate.r1:

| File | sha256 |
|---|---|
| `gherkin/check-this-job.feature` | `1eb7c23df259c355de886027b56357366f43a7d395c6dba5974ed8165a793b4a` |
| `gherkin/hiring-view.feature` | `a6271aee32681d86ce3a716f14f262c11795af784a958d2fff0285383a65ace9` |
| `gherkin/outbound-and-separation.feature` | `faa8cb68868220ff02db65d156fc4a9172aacad4a00fc133c67fde68fcec29cb` |
| `api-contract.md` | `91d1ba932051b137d221e68af90c662509fffbf1fca32a254cbd14e074b5f473` |
| `copy-deck.r1.md` | `26887941fd78c0b8bc9ea645a4547d5e73b53b102509d280ecac7869d55c39fe` |
| `backend-spec.md` | `7e987558aa05f03825db0c4a53e990a30de39eadd0bdd47a291fd8e3690ef5aa` |
| `follow-ups.md` | `1e123bcd0047dbad248969073b50724be8670ff21ccd8274d08eac081fc89e28` |

Logs: `/var/folders/85/_62w7s6936v3_66s0tjcs_kr0000gn/T/kilo/qa-r2/`, written below as `$LOGS`. The scripts `reg.sh`, `ploop.sh` and `e2e.sh` are kept there. Each log records start time, load average and HEAD, then the exit code, end time and load average.

## QA-R1-01 recheck: resolved

### The approved behaviour

- EPIC-0001 `design-spec.r4.md:282`: "An approve request that reaches a declined posting (second tab, stale page) is refused with `C-BLOCK-12d`."
- EPIC-0001 `design-spec.r4.md:1083`: `C-BLOCK-12d` | Approve refused: already declined | **Inline** "You declined this posting on {date WAT}, so it can't be approved."
- EPIC-0001 `api-contract.md:111`: `posting_declined` 409, "same-company approve after a decline (`C-BLOCK-12d`, which adds the date from `declinedReason`'s Application)". `api-contract.md:679`: `declinedAt` feeds C-BLOCK-12d.
- EPIC-0001 `gherkin/blocked-and-manual.feature:125` "A declined same-company posting cannot then be approved": the request is refused and the form is not submitted. That scenario is backend behaviour and is unchanged by this repair.

### The product change (`git diff a0c21be..40771bf`, 3 files, +33/−10)

- `use-submission-action.ts`: `onRefused` may return `"inline"`. `onError` now calls `onRefused` first, then `refreshSubmissions(queryClient, { keepLists: handled === "inline" })`. With `keepLists`, the invalidation skips `["submission","list",…]` keys and still invalidates the summary counts, single Submissions and Applications. C-ERR-2 shows only when the refusal is unhandled.
- `use-blocked-card.ts`: the approve handler returns `"inline"` for `posting_declined` only. Every other code still returns `false`, so C-ERR-2 and a full refetch apply as before.

Assessment: this matches the spec. Before the fix, the list refetch removed the card (a declined Submission is in neither the `blocked` nor `held` list), and the inline message went with it. After the fix, the refused card stays with the dated message.

Blast radius: `refreshSubmissions` has two call sites, both in `use-submission-action.ts` (grep). The success path still calls it without options. The other `onRefused` callers (`use-uncertain-card.ts` ×2, the other two in `use-blocked-card.ts`) return booleans, so their behaviour is unchanged. `remote-boards-table.tsx` and `use-manage-remote-board.ts` use a different, unrelated `onRefused`. The order change (call `onRefused`, then refresh) is synchronous and does not change when the refresh starts.

### The tests

- The original test "approve after a decline elsewhere is refused inline with the decline date (C-BLOCK-12d)" is not in the diff: same assertions, same timeout.
- New test "C-BLOCK-12d stays on its card after the refusal, also when the decline date arrives late (QA-R1-01)" delays `GET /v1/applications/:id/submission` by 200 ms and asserts the dated text inside the card with `within(c).findByText(...)` and `toBeVisible()`. No timeout raised, no retry, no skip.
- **Red check (mine):** I applied the 40771bf test file to a throwaway detached worktree at a0c21be (`$TMPDIR/kilo/qa-r2-red`, `pnpm install --frozen-lockfile --prefer-offline` exit 0, contracts build exit 0). In `apps/web`, `pnpm exec vitest run src/app/__tests__/blocked-applications.test.tsx -t "QA-R1-01"` ran 3 times: exit 1 each time, `Test timed out in 5000ms`, `1 failed | 24 skipped`. Logs `$LOGS/red-1.log` to `red-3.log`. Worktree removed afterwards. So the test detects the defect.

### Review point, not a blocker

After an inline refusal the list stays stale until the next refetch, so the refused card keeps its "Approve submission" button. A second click is refused again with the same inline message, and the backend refuses it either way (`blocked-and-manual.feature:125`). Design-spec r4 forbids an approve control on a declined posting's *detail*, not on the refused Blocked card. I record this for the fresh reviewer and do not raise it as a finding.

## Execution evidence

All commands ran in the candidate worktree at HEAD 40771bf, on a clean tree, unless noted.

### Check 1: affected-scenarios. Pass

| Tier | Source | Exit | Result |
|---|---|---|---|
| e2e | `e2e1` (check 3) | 0 | 61/61. CTJ-01 to CTJ-19, HV-01 to HV-13, HV-T1 to HV-T5, HV-P1, HV-P2, OUT-01 to OUT-06 all passed |
| component | `@eve/web:test` in `reg1` | task OK | `hiring-view.test.tsx` 51/51, `linkedin-host.test.ts` 12/12, `blocked-applications.test.tsx` 25/25 |
| integration | `@eve/api:test` in `reg1` | task OK | 170 files, 5464/5464; `qa-check-this-job-paste.int-spec.ts` 3/3 |

Gherkin mapping: the TC numbering and test mapping are the first gate's (`.runs/epic-0007-p2/reports/qa-gate.md`), carried through `qa-gate.r1.md`. Status on 40771bf:

| TC | Scenario group | r1 (a0c21be) | r2 (40771bf) |
|---|---|---|---|
| TC-001 to TC-021 | check-this-job.feature, through the per-Candidate guard row | Pass | **Pass**. E2E CTJ-01 to CTJ-17, web and api tests green |
| TC-022 | A paste from the Hiring view is stored for the session Candidate only | Pass | **Pass**. CTJ-18; api gap :173 |
| TC-023 | Another Candidate's stored URL is not reported as already stored | Pass | **Pass**. CTJ-19 |
| TC-024 to TC-033 | hiring-view.feature frame, view values, unshipped-phase rule, visitor not signed in | Pass | **Pass**. HV-01 to HV-11, HV-P1 |
| TC-034 | An expired session is sent to sign in again from the Hiring view (:120) | Pass | **Pass**. HV-P2 (asserts exactly :120 per the FU-1 ruling) |
| TC-035 to TC-039 | read without session, CSRF, no-session write, success toast, refused write | Pass | **Pass**. HV-T1 to HV-T4 |
| TC-040 | A network failure on a Hiring view write shows a retry error and keeps the input (:182) | Pass | **Pass**. HV-T5; web `HV:182` |
| TC-041 to TC-046 | keyboard, names, linked error, solo help, C-HP-CHECK-HELP-SOLO, two tabs | Pass | **Pass**. HV-09 to HV-13 |
| TC-047, TC-048, TC-050, TC-051 | outbound hosts, Phase 2 spend, existing paste form unchanged, no live calls | Pass | **Pass**. OUT-01 to OUT-06; api gap tests |
| TC-049 | EPIC-0005 and existing tests pass unchanged (AC 10.4, outbound-and-separation.feature :236) | **Fail** | **Pass**. Check 2 exit 0 |
| TC-052 (new row) | QA-R1-01 regression: C-BLOCK-12d stays inline on its card (EPIC-0001 design-spec.r4 :282, :1083) | n/a | **Pass**. Original and new tests green in reg1 and 128/128 stress executions; red on a0c21be 3/3 |

Phase 1 and Phase 3 rows stay N/A as in the first gate. No Phase 2 acceptance criterion lacks a scenario.

### Check 2: regression. Pass

| Run | Command | Window (UTC) | Load avg start→end | Exit | Result | Log |
|---|---|---|---|---|---|---|
| reg1 | `pnpm turbo run typecheck lint test --concurrency=1 --force --continue` (via `$LOGS/reg.sh reg1`) | 06:21:23–06:23:55 | 7.2 → 24.4 | **0** | `Tasks: 12 successful, 12 total`, `Cached: 0 cached, 12 total`, 2m31s. contracts test 12 files 690/690; api test 170 files 5464/5464; web test 113 files 2098/2098 (QA-R1-01 test 421 ms); all 4 typecheck and 4 lint tasks OK | `$LOGS/reg1.log` |

No timeout appeared, so no isolation rerun was needed.

C-BLOCK-12d stress (fresh processes, 8 parallel workers × 8 runs each), using the same method as the frontend handoff:

| Command | Window (UTC) | Load avg | Result | Log |
|---|---|---|---|---|
| `$LOGS/ploop.sh 8 8 stress1`: each run is `pnpm exec vitest run src/app/__tests__/blocked-applications.test.tsx -t "C-BLOCK-12d"` in `apps/web` | 06:24:12–06:24:48 | 19.6 → 18.2 | **64/64 processes exit 0.** Every run reported `Tests 2 passed \| 23 skipped (25)` (the filter selects the original and the new test), so 128/128 executions passed. No `timed out` in any log | `$LOGS/stress1/` (`summary.txt`, `results.txt`, per-run logs) |

For comparison, r1 saw 1/5 alone on a0c21be and 1/10 on base; the frontend handoff saw 5/64 at 8×8 before the fix.

### Check 3: e2e. Pass

| Command | Window (UTC) | Exit | Result | Log |
|---|---|---|---|---|
| `pnpm --filter @eve/e2e e2e --output=$LOGS/e2e1-results` (via `$LOGS/e2e.sh e2e1`) | 06:25:10–06:26:08 | **0** | 61 passed (57.4 s), 0 failed, 0 skipped, 0 flaky. (The two `grep "skipped"` hits are test titles CTJ-11 and CTJ-13, not skips.) | `$LOGS/e2e1.log`, artifacts `$LOGS/e2e1-results` |

## Blockers and repair handoff

No new blockers.

QA-R1-01 (`BLOCKER[frontend-engineer]`, product defect: refetch race unmounts the refused card) is **resolved on 40771bf**, pending fresh independent review of `a0c21be..40771bf`.

Still open, out of scope per the instruction: FU-1 to FU-3. In particular, QA-G-03 / FU-3 (`BLOCKER[devops]`, environment/missing evidence): there is still no whole-repo run on a quiet host or in CI. This gate passed on a host at load average up to 24, which is evidence the suite tolerates load but is not the quiet-host run FU-3 asks for.

## Edge cases and adversarial scenarios

- Inline refusal leaves the list stale: the refused card keeps its approve control until the next refetch. A second approve is refused again, so no submission is possible, but the user may be confused.
- `GET /submission` fails after the refusal: the `.catch` keeps the undated "You declined this posting, so it can't be approved." text. Not covered by a test.
- `declinedAt` missing in the current Submission (pre-v1.7.0 rows are null per api-contract :680): the undated text stays. Not covered by a test.
- Approve refused with another 4xx code on the same card: still a full refetch plus C-ERR-2. Covered by existing tests through the unchanged boolean path.
- Two tabs both deciding the same card: decline in one, approve in the other, then decline again. Covered at component tier (C-BLOCK-12a test) but not E2E.

## Risk areas

- `use-submission-action.ts`: shared by every Blocked and Uncertain action. The new `keepLists` predicate depends on the query-key shape `["submission","list",view]`; a key rename would silently make every refresh full again (safe direction) or, if another key used index 1 `"list"`, skip it.
- Stale UI after inline refusal: deliberate, but it diverges from the general "backend state wins" refresh rule.
- Component-only coverage for C-BLOCK-12d: no E2E proves the real api plus real refetch timing.
- Load-sensitive web tests: the whole web suite runs 2098 tests on jsdom; earlier gates saw load-driven timeouts in this file.
- Phase 2 E2E doubles: the HV-T5 abort and the synthetic session remain declared doubles.

## Coverage gaps

- No E2E journey for the two-tab approve-after-decline flow on Blocked Applications (EPIC-0001 scope, not Phase 2).
- No quiet-host or CI run of the whole-repo command (FU-3).
- Real Google OAuth and live ATS hosts are not exercised (declared doubles).

## Regression safety net

- `pnpm turbo run typecheck lint test --concurrency=1 --force --continue` exits 0.
- `pnpm --filter @eve/e2e e2e` exits 0 with 61 passed.
- `blocked-applications.test.tsx -t "C-BLOCK-12d"` passes both tests.
- OUT-06: the whole E2E run reaches no live host.
- HV-P1 and HV-P2: signed-out and expired sessions are sent to sign in from `?view=hiring`.

## Definition of done

For QA on 40771bf: all three required checks pass, every in-scope Phase 2 scenario has passing evidence, there are no Phase 2 manual checks, and no QA-authored change was made. QA verification is done for this candidate. FU-3 remains an open environment item for the controller. This is not merge or deployment authorization.

## TL;DR for downstream agents

Candidate `feat/epic-0007-phase2` at 40771bf passed the QA gate. The whole-repo turbo command exited 0 (12/12 tasks; web 2098, api 5464, contracts 690). Full E2E passed 61/61, and C-BLOCK-12d passed 128/128 under 8×8 parallel stress. The QA-R1-01 fix keeps the `posting_declined` refusal inline on its card as EPIC-0001 design-spec.r4 requires, and its new test fails on the pre-fix code. No new blockers. FU-1 to FU-3 stay open as follow-ups. Next: Security candidate review and a fresh independent code review of `a0c21be..40771bf` on 40771bf. Release Manager is not enabled.

## Cost

Mode `reporting_only`. Actual cost unavailable: this session has no token or price telemetry.
