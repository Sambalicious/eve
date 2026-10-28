# EPIC-0007 Phase 2: QA gate recheck after repair wave 1 (step 6a, r1)

Mode: feature verification, QA gate recheck. This session did not author the candidate's product code or the E2E suite, did not run the first gate, and made no repair. **No commits were made by this session.** HEAD before and after: `a0c21beb6caf9c1b4cde8c9933a38cac8d970783`, working tree clean, not pushed.

## TL;DR

| Check | Result | One line |
|---|---|---|
| Finding recheck QA-G-01 | **Resolved** | The seed now gives Bola a `job_criteria` row. This is a test-only change and correct, and CTJ-18 and CTJ-19 pass with unchanged assertions. |
| Finding recheck QA-G-02 | **Resolved** | HV-T5 now fails one POST while `navigator.onLine === true`. The one scoped `eslint-disable` is justified. The assertions are the same, and 3 stronger checks were added. |
| Assertion audit `8fbffb2..a0c21be` | **Pass** | One assertion was removed: HV-P2 `reason=expired`. That removal is exactly the orchestrator's ruling for hiring-view.feature:120. No other assertion was weakened. |
| 1. affected-scenarios | **Pass** | Every Phase 2 scenario maps to a passing test on a0c21be: E2E 61/61, web hiring-view 51/51, linkedin-host 12/12, api gap file 3/3. |
| 2. regression | **Fail** | `pnpm turbo run typecheck lint test --concurrency=1 --force --continue` exited 1 in both runs. Both times, 11/12 tasks passed and 1 web test failed: `blocked-applications.test.tsx` "C-BLOCK-12d", `Test timed out in 5000ms`. That test is a **pre-existing intermittent hang**. It fails alone on the candidate (1/5) and alone on base `c01f56b` (1/10). Phase 2 does not touch it. |
| 3. e2e | **Pass** | `pnpm --filter @eve/e2e e2e`: exit 0, 61 passed, 0 failed, 0 skipped, 0 flaky. HV-P2 `--repeat-each=10`: exit 0, 10/10. |

Blockers (neither is caused by Phase 2; both need a controller scope decision):

- `BLOCKER[frontend-engineer]`, routed through triage: **QA-R1-01**. "C-BLOCK-12d" in `blocked-applications.test.tsx` hangs intermittently on `main` `c01f56b` and on the candidate, so the declared regression command is not reliably green. It is pre-existing and outside EPIC-0007 scope. I propose logging it as follow-up FU-4.
- `BLOCKER[devops]`: **QA-G-03**, still open (FU-3). The whole-repo command was again run on a host at load average 13 to 71. I have no quiet-host or CI run.

## Test strategy

The recheck covers four things:

- the repair diff `8fbffb2..a0c21be` (3 files, all in `apps/e2e`)
- the full Phase 2 E2E suite, because the repair touched shared E2E seed code (`global-setup.ts`)
- HV-P2 repeated 10 times
- the whole-repo regression net, run serially per the instruction

Tiers:

- Static: typecheck and lint for contracts, api, web and e2e.
- Component: Vitest, RTL and MSW in `apps/web`. These are mocked component checks.
- Real integration: `apps/api`, with Nest, Postgres 16 through testcontainers, and real auth/CSRF/RLS. MSW runs only on outbound third-party hosts.
- E2E: Playwright 1.64.1 Chromium, Vite on 5199, the built api, and Postgres 17 in Docker.

Declared E2E doubles:

- ATS fixtures through `support/outbound-stub.mjs`.
- A synthetic `dashboard_session` row instead of Google OAuth.
- **New in repair wave 1:** one `page.route` request abort in HV-T5. It injects a network failure, assessed below.

No `@manual` scenario is in Phase 2 scope.

Identities:

| Commit(s) | Author |
|---|---|
| product `c3c24cb`, `824843e` | frontend-engineer |
| E2E `25c578f`, `147bc51`, and repairs `6fae41a`, `a0c21be` | QA author session |
| gap tests `c637563`, `8fbffb2` | first QA gate session |

This session verifies only.

Environment:

- macOS (darwin), Node v26.6.0, pnpm 10.14.0, Docker running.
- 12 containers from other projects were running.
- Load average was 13 to 71 during the runs (recorded per log).

## Candidate identity

| Item | Value |
|---|---|
| Branch | `feat/epic-0007-phase2` |
| HEAD | `a0c21beb6caf9c1b4cde8c9933a38cac8d970783` (verified before every run; every log header records it) |
| Base | `origin/main` `c01f56b92c1b71f67b78475742ccd0ad5fd974de` |
| Working tree | clean (`git status --short` empty) before and after |
| `apps/e2e/support/global-setup.ts` | sha256 `feee4a559d0f2bba7d073d45536d6a9567507b01e202df52482c9a38bc936ad7` |
| `apps/e2e/tests/check-this-job.phase2.spec.ts` | sha256 `7616f876315888e0ba4d08a421defb97eb1f75f6c4b54b988c7c4501f514484f` |
| `apps/e2e/tests/hiring-view.phase2.spec.ts` | sha256 `05a2f0fef304787bb97b67ffbc7040b034c27622582607799d891f1fe5f47417` |

Input hashes (sha256). These are unchanged from the first gate where both list them.

| File | sha256 |
|---|---|
| `gherkin/check-this-job.feature` | `1eb7c23df259c355de886027b56357366f43a7d395c6dba5974ed8165a793b4a` |
| `gherkin/hiring-view.feature` | `a6271aee32681d86ce3a716f14f262c11795af784a958d2fff0285383a65ace9` |
| `gherkin/outbound-and-separation.feature` | `faa8cb68868220ff02db65d156fc4a9172aacad4a00fc133c67fde68fcec29cb` |
| `api-contract.md` | `91d1ba932051b137d221e68af90c662509fffbf1fca32a254cbd14e074b5f473` |
| `copy-deck.r1.md` | `26887941fd78c0b8bc9ea645a4547d5e73b53b102509d280ecac7869d55c39fe` |
| `backend-spec.md` | `7e987558aa05f03825db0c4a53e990a30de39eadd0bdd47a291fd8e3690ef5aa` |
| `design-spec.r1.md` | `fda4468900bf1738ee1bc6f359a7216a8d27b517ec968b6f4108026639c96f44` |

Logs: `/var/folders/85/_62w7s6936v3_66s0tjcs_kr0000gn/T/kilo/qa-gate-r1/`, written below as `$LOGS`. Each log starts with the command, the start time, HEAD and load average, and ends with the exit code, end time and load average. `.clean.log` copies have the ANSI codes stripped.

## Finding rechecks

### QA-G-01 (CTJ-18, CTJ-19): resolved

- **Diff** (`global-setup.ts`, +6 lines): after the existing Bola `candidate` insert, it adds `insert into job_criteria (candidate_id, min_core_match_percent) select id, 70 from candidate where google_sub = $1 on conflict (candidate_id) do nothing`.
  - This is the exact row the first gate proved missing, and it matches the api fixtures for a second Candidate.
  - It is a seed-only change. No product file is touched: `git diff --stat 8fbffb2..a0c21be` lists only 3 `apps/e2e` files.
- **Assertions:** CTJ-18 (`check-this-job.phase2.spec.ts:286`) and CTJ-19 (`:296`) are byte-identical to 8fbffb2. They are not in the diff. They still assert:
  - C-HP-CHECK-CREATED in the result status line, with an exact match.
  - Stored owners `[bola]` (CTJ-18) and `[ada, bola]` (CTJ-19).
  - No `alreadySaved` text (CTJ-19).
- **Observed:** E2E full run at a0c21be, tests #29 (CTJ-18, 1.3 s) and #30 (CTJ-19, 1.1 s) both passed (`$LOGS/e2e-full.clean.log`).
- **Side effect check:** every other test that signs in as Bola passed in the same full run, and the seed is idempotent (`on conflict do nothing`).

### QA-G-02 (HV-T5): resolved

- **Diff** (`check-this-job.phase2.spec.ts` HV-T5): `context.setOffline(true/false)` is replaced as follows.
  - One `page.route("**/v1/job-postings/links")` handler aborts only the first POST, with `internetdisconnected`, so fetch rejects.
  - Every other request, including non-POST and later POSTs, goes through `route.fallback()`.
  - `page.unrouteAll()` runs after the toast is asserted.
- **It simulates an online network failure:** the test asserts `navigator.onLine === true` before the click, so TanStack Query's `networkMode: "online"` pause cannot apply. It also asserts `aborted === 1`, so exactly one request was failed.
- **Assertions:** none was removed or loosened. All are still present:
  - the C-ERR-2 toast `Couldn't check the link. Nothing changed. Try again.`, exact match (copy-deck.r1 reuses C-ERR-2 unchanged)
  - the input kept as `GREENHOUSE_JOB_URL`
  - `postingCount() === 0`

  Three checks were added: `navigator.onLine === true`, `aborted === 1`, and the button back to "Check link" (`COPY.submit`, C-HP-CHECK-SUBMIT).
- **The eslint-disable is justified, with the scope recorded:**
  - The project rule `no-restricted-properties` in `apps/e2e/eslint.config.js` bans `page.route` and `context.route` so first-party responses are not stubbed (qa.md tier 3).
  - The disable is `eslint-disable-next-line`, for that rule only, with a reason that cites QA-G-02. It is the only `eslint-disable` and the only `.route(` in `apps/e2e/tests` and `apps/e2e/support` (grep).
  - The handler never fulfils a response. It only aborts one request at the network layer. Tier 3 forbids canned first-party responses, and an abort is not one. The rule's intent, that no success or error body is faked, holds.
  - A test double remains: the failed request never reaches the api. That is the scenario's intent, because hiring-view.feature :182 is about client behaviour when the network is unavailable.
  - The ban still guards every other file, and `pnpm --filter @eve/e2e lint` passed inside the turbo run (exit 0 for `@eve/e2e:lint`).
  - The first gate preferred blocking the api so fetch rejects. Stopping the api would affect the rest of the single-worker suite, so a one-request abort has the smaller blast radius. I accept it as a declared double.
- **Observed:** test #35 (HV-T5, 1.2 s) passed in the full run at a0c21be.

### Assertion audit `git diff 8fbffb2..a0c21be`

The diff is 3 files, +23/−3. The changed lines:

| Change | Kind |
|---|---|
| `global-setup.ts` +6 | fixture only |
| HV-T5 `- await context.setOffline(true)` / `- await context.setOffline(false)` | test mechanism, replaced (see above) |
| HV-T5 +3 `expect` | added, stronger |
| HV-P2 `- expect(params.get("reason")).toBe("expired")` | removed |

The HV-P2 removal matches the orchestrator's ruling exactly:

- hiring-view.feature:120 to 124 requires only two things: "she is sent to sign in again" and "after signing in she returns to the Stack posts page with view hiring".
- HV-P2 still asserts both: `toHaveURL(/\/sign-in\?/)` and `next === "/stack-posts?view=hiring"`.
- The `reason` race is QA-A-01, logged as FU-1 in `epics/active/EPIC-0007-hiring-posts/follow-ups.md`.

No other assertion in any file was removed, loosened, skipped or made conditional. There is no `test.skip`, `fixme`, `retries` change or timeout change in the diff.

## Execution evidence

All commands ran in `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0007-p2` unless noted. All ran at HEAD a0c21be.

### Check 1: affected-scenarios. Pass

| Tier | Command | Window (UTC) | Exit | Result | Log |
|---|---|---|---|---|---|
| e2e | `pnpm --filter @eve/e2e e2e --output=$LOGS/e2e-full-results` | 22:14:25–22:15:36 | 0 | 61 passed, 0 failed, 0 skipped, 0 flaky (1.2 min) | `$LOGS/e2e-full.log` |
| component | `pnpm --filter @eve/web test` (2nd isolated run) | 22:16:55–22:17:55 | 0 | 113 files, 2097/2097. `hiring-view.test.tsx` 51/51, `linkedin-host.test.ts` 12/12 | `$LOGS/web-test-alone-2.log` |
| integration | `@eve/api:test` inside turbo reg1 and reg2 | 22:07:45–22:12:14 and 22:18:37–22:23:57 | task OK | 170 files, 5464/5464, both runs. `qa-check-this-job-paste.int-spec.ts` 3/3 | `$LOGS/reg1.clean.log`, `$LOGS/reg2.clean.log` |

Gherkin mapping, Phase 2 in-scope scenarios (r2 files). The TC numbering and test mapping are the first gate's (`qa-gate.md`). Only the status changed for the rows listed here; every other row's evidence was re-observed passing in the runs above.

| TC | Scenario | First gate | Recheck (a0c21be) |
|---|---|---|---|
| TC-001 to TC-021 | check-this-job.feature :1 to the per-Candidate guard row | Pass | **Pass**. E2E CTJ-01 to CTJ-17 (incl. CTJ-07 ×5, CTJ-12 ×5, CTJ-16 ×4) green; web and api tests green |
| TC-022 | A paste from the Hiring view is stored for the session Candidate only | Fail (E2E) | **Pass**. CTJ-18 green; api `qa-check-this-job-paste` :173 green |
| TC-023 | Another Candidate's stored URL is not reported as already stored | Fail (E2E) | **Pass**. CTJ-19 green |
| TC-024 to TC-033 | hiring-view.feature frame, view values, unshipped-phase rule, visitor not signed in | Pass | **Pass**. HV-01 to HV-11, HV-08 ×6, HV-P1 green |
| TC-034 | An expired session is sent to sign in again from the Hiring view (:120) | Pass | **Pass**. HV-P2 green in the full run and 10/10 repeats. It asserts exactly :120 per the scope ruling |
| TC-035 to TC-039 | read without session, CSRF, no-session write, success toast, refused write | Pass | **Pass**. HV-T1 to HV-T4 green |
| TC-040 | A network failure on a Hiring view write shows a retry error and keeps the input (:182) | Fail (E2E) | **Pass**. HV-T5 green (online failure); web `HV:182` green |
| TC-041 to TC-046 | keyboard, names, linked error, solo help, C-HP-CHECK-HELP-SOLO rule, two tabs | Pass | **Pass**. HV-09 to HV-13 green |
| TC-047, TC-048, TC-050, TC-051 | outbound hosts, Phase 2 spend, existing paste form unchanged, no live calls | Pass | **Pass**. OUT-01 to OUT-06 green; api gap tests green |
| TC-049 | EPIC-0005 and existing tests pass unchanged (AC 10.4) | Fail (check 2) | **Fail**. See check 2. Every existing suite passes alone, but the declared whole-repo command hits the pre-existing C-BLOCK-12d hang |

Phase 1 and Phase 3 rows stay N/A as in the first gate. No Phase 2 acceptance criterion (AC 5.1 to 5.7, 1.1 to 1.4 frame, 10.2 to 10.5) lacks a scenario.

### Check 2: regression. Fail

Declared command, serial as instructed, with `--force` (turbo printed "Cached: 0 cached, 12 total" in both runs) and `--continue` so every task ran:

| Run | Command | Window (UTC) | Load avg start→end | Exit | Result |
|---|---|---|---|---|---|
| reg1 | `pnpm turbo run typecheck lint test --concurrency=1 --force --continue` | 22:07:45–22:12:14 | 17.6 → 35.4 | **1** | Tasks 11/12 successful. Failed: `@eve/web#test`, 1 failed and 2096 passed of 2097 (113 files, 1 failed). Failure: `blocked-applications.test.tsx` "approve after a decline elsewhere is refused inline with the decline date (C-BLOCK-12d)", `Test timed out in 5000ms` (5447 ms). contracts test 690/690, api test 5464/5464, all 4 typecheck and 4 lint tasks exit 0. |
| reg2 | same | 22:18:37–22:23:57 | 13.9 → 46.6 | **1** | Identical: 11/12, the same single C-BLOCK-12d timeout (5097 ms), everything else green. |

Isolation reruns of the failing test (not in the diff):

| Command | Window (UTC) | Exit | Result | Log |
|---|---|---|---|---|
| `pnpm exec vitest run src/app/__tests__/blocked-applications.test.tsx` (in `apps/web`) | 22:12:32–22:12:40 | 0 | 24/24 passed, C-BLOCK-12d 428 ms | `$LOGS/web-blocked-alone.log` |
| `pnpm --filter @eve/web test` (isolated run 1) | 22:12:47–22:14:13 | 1 | 2096/2097, the same C-BLOCK-12d timeout (5014 ms); load average 71 at end | `$LOGS/web-test-alone.log` |
| `pnpm --filter @eve/web test` (isolated run 2) | 22:16:55–22:17:55 | 0 | 2097/2097 | `$LOGS/web-test-alone-2.log` |
| `pnpm exec vitest run …blocked-applications.test.tsx -t "C-BLOCK-12d"` ×5, candidate | ~22:24 | — | **4 passed (320–458 ms), 1 failed (5007 ms timeout)** | `$LOGS/c-block-12d-x5.log` |
| same ×10 on **base `c01f56b`**, in a throwaway worktree at `$TMPDIR/kilo/qa-r1-base` (`pnpm install --frozen-lockfile`, contracts built), removed afterwards | ~22:25–22:26 | — | **9 passed (428–1002 ms), 1 failed (5006 ms timeout)** | `$LOGS/c-block-12d-base-x10.log` |

Diagnosis:

- C-BLOCK-12d either completes in about 0.3 to 1 s or hangs until the 5 s timeout, with nothing in between. That pattern points to an intermittent hang, a race in the test or the component, not slowness that load explains.
- It reproduces in isolation on unchanged `main` `c01f56b`.
- Phase 2 does not modify `blocked-applications.test.tsx` or the Blocked Applications page. `git diff --stat c01f56b..a0c21be` lists no file under those paths.
- The first gate's logs show this file timing out under load too (5 distinct tests across runs).

So this is a pre-existing intermittent failure, not a Phase 2 regression. Even so, the declared command did not exit 0, and a diagnosis is not a pass.

Environment caveats: the host was shared, with 12 foreign containers and load average 13 to 71. The first gate's load-driven timeouts (QA-G-03) mostly disappeared with `--concurrency=1`, leaving only this test. A quiet-host or CI run is still unavailable.

### Check 3: e2e. Pass

Global setup:

- started `postgres:17-alpine` in Docker
- built contracts and the api
- migrated
- started the api with `support/outbound-stub.mjs`
- started Vite on 5199

| Run | Command | Window (UTC) | Exit | Result | Artifacts |
|---|---|---|---|---|---|
| Full | `pnpm --filter @eve/e2e e2e --output=$LOGS/e2e-full-results` | 22:14:25–22:15:36 | 0 | **61 passed**, 0 failed, 0 skipped, 0 flaky, 1 worker, 1.2 min. Includes CTJ-18 (#29), CTJ-19 (#30), HV-T5 (#35), HV-P2 (#55), OUT-06 (#61, no live host reached) | `$LOGS/e2e-full.log`, `$LOGS/e2e-full-results/` |
| HV-P2 ×10 | `pnpm --filter @eve/e2e e2e -g HV-P2 --repeat-each=10 --output=$LOGS/e2e-hvp2-results` | 22:15:59–22:16:18 | 0 | **10 passed**, 0 failed (572–857 ms each) | `$LOGS/e2e-hvp2-x10.log` |

Only one non-test line appears: the api's `DocumentSweep … ENOENT` warning, which is benign for the E2E temp directory.

## Blockers and repair handoff

### BLOCKER[frontend-engineer]: QA-R1-01 "C-BLOCK-12d" in `blocked-applications.test.tsx` hangs intermittently (pre-existing on `main`)

- **Owner:** frontend-engineer, after triage (`.agents/skills/triage/SKILL.md`). The cause is not isolated: it could be the test's mid-test mutation of `api.state` racing the refetch, or the component.
- **Classification:** pre-existing intermittent test or product defect, outside EPIC-0007 scope.
- **Expected (authority):** outbound-and-separation.feature :236 (AC 10.4). The existing tests pass unchanged, and the README's whole-repo `pnpm turbo run typecheck lint test` passes.
- **Actual:** `approve after a decline elsewhere is refused inline with the decline date (C-BLOCK-12d)` (`apps/web/src/app/__tests__/blocked-applications.test.tsx:198`) waits forever about 10 to 20% of the time, until `Test timed out in 5000ms`.
  - Candidate a0c21be: 1/5 alone, and 3 of 4 full web runs.
  - Base c01f56b: 1/10 alone.
- **Reproduction:** in `apps/web`, run `for i in $(seq 10); do pnpm exec vitest run src/app/__tests__/blocked-applications.test.tsx -t "C-BLOCK-12d"; done`. The loop shows about 1 timeout in 10 on `c01f56b` or on a0c21be.
- **Evidence:** `$LOGS/c-block-12d-x5.log`, `$LOGS/c-block-12d-base-x10.log`, `$LOGS/reg1.clean.log`, `$LOGS/reg2.clean.log`, `$LOGS/web-test-alone.clean.log`.
- **Required decision (controller):** EPIC-0007 did not cause this. One option mirrors the HV-P2 ruling: log it as FU-4 in `follow-ups.md` and accept the regression check as "every suite green except a pre-existing flake proven on base". The other is to require a fix before VERIFIED. I did not skip, retry-wrap or edit the test.

### BLOCKER[devops]: QA-G-03 still open: no whole-repo run on a quiet host or in CI

- This finding is unchanged from the first gate (FU-3).
- `--concurrency=1` removed nearly all load-driven timeouts, but both runs were still on a host at load average 13 to 71.
- **Required:** run `pnpm turbo run typecheck lint test --force` against a0c21be in CI or on a quiet host and attach the result. QA-R1-01 will still show there about 10 to 20% of the time.

No new product defect was found against Phase 2 code. No new test defect was found in the EPIC-0007 suite.

## Edge cases and adversarial scenarios

These carry over from the first gate. They are still untested and not blocking:

- an IDN or punycode look-alike host (`јobs.lever.co`)
- `linkedin.com.` with a trailing dot in `linkedin-host.ts`
- a session expiring mid-paste, where the input is lost on redirect (existing behaviour)
- an offline paste that is queued and sent after reconnect (existing behaviour, now documented by HV-T5's comment)
- unbounded unsupported-host pastes creating rows (SEC-E7-03)

One new item comes from the repair: HV-T5's handler aborts only the first POST, so a product retry of the paste mutation would pass through to the real api. The test would then fail on `postingCount() === 0`. That is the desired sensitivity: it would detect a silent retry.

## Risk areas

- **The shared `PasteJobLinkForm`** is used by both forms. It is covered by OUT-05 and existing job-postings tests, all green.
- **The `linkedin-host.ts` classifier** is the only new decision logic, with 12 unit tests.
- **E2E fixtures for second Candidates** can drift from onboarding (FU-2). The seed now matches the api fixtures.
- **The single allowed `page.route` in E2E** could be copied into a canned response later. A future lint guard could allow only `route.abort`.
- **Intermittent web tests** (QA-R1-01) erode trust in the regression net.
- **Expired-session double redirect** (FU-1): HV-P2 no longer guards `reason=expired`.

## Coverage gaps

- The return after real Google OAuth (HV :120, second step) is only checked through the `next` parameter in E2E plus mocked web tests.
- There is no axe audit; accessible names are proven only by locator-by-name.
- `reason=expired` on the sign-in page is no longer asserted for the Hiring view (FU-1).
- Live ATS responses are not exercised (fixtures only, per AC 10.5).

## Regression safety net

1. `pnpm turbo run typecheck lint test --force` in CI or on a quiet host. Today that means green apart from QA-R1-01.
2. `pnpm --filter @eve/e2e e2e`, expecting 61 passed.
3. `apps/api` `discovery.int-spec.ts` "pasted links" and `qa-check-this-job-paste.int-spec.ts`.
4. `apps/web` `hiring-view.test.tsx` and the existing job-postings paste tests.

## Definition of done

Met for a0c21be:

- QA-G-01 and QA-G-02 are resolved.
- Check 1 and check 3 pass.

Not met:

- Check 2 did not exit 0, because of the pre-existing QA-R1-01 hang.
- QA-G-03, a quiet-host or CI run, is still missing.

Both need a controller decision, not a Phase 2 repair. QA verification is not merge or deployment authorization.

## TL;DR for downstream agents

The candidate is `feat/epic-0007-phase2` at **a0c21be**, clean and unpushed, with no commits from this session.

- Repair wave 1 resolved both test defects. QA-G-01: the Bola `job_criteria` seed now exists, and CTJ-18 and CTJ-19 pass. QA-G-02: HV-T5 fails one POST while online, behind a single scoped eslint-disable, and passes.
- The only assertion removed is HV-P2 `reason=expired`, per the hiring-view.feature:120 ruling (FU-1).
- E2E: 61/61, and HV-P2 10/10.
- Web: 2097/2097 alone. Api: 5464/5464. Contracts: 690/690. All typecheck and lint pass.

The whole-repo turbo command still exits 1, on one web test, C-BLOCK-12d in `blocked-applications.test.tsx`. That test hangs intermittently on base `c01f56b` too (1/10 alone), and Phase 2 does not touch it.

Open items for the controller: QA-R1-01 (`BLOCKER[frontend-engineer]` through triage; proposed FU-4) and QA-G-03 (`BLOCKER[devops]`, a CI or quiet-host run). Security and the fresh independent reviewer should review a0c21be: the repair commits `6fae41a` and `a0c21be` changed the candidate since 8fbffb2. Release Manager is not enabled.

## Cost

Mode `reporting_only`.

- Estimate unavailable: this session has no pricing or token telemetry.
- Actual cost unavailable.
- Missing coverage: all model usage for this recheck session.
