# EPIC-0007 Phase 2: QA gate (step 6a)

Mode: feature verification, QA gate. This session did not author the candidate's product code or the E2E suite.

## TL;DR

I gated candidate `feat/epic-0007-phase2`. It was published at `e8c0908`. I added two commits of QA gap tests, so the final HEAD is **`8fbffb2155a3437d597e42e9092456869885aa33`**. It is not pushed.

| Check | Result | One line |
|---|---|---|
| 1. affected-scenarios | **Fail** | Web: 51/51 hiring-view tests and 12/12 linkedin-host tests pass. API gap tests: 3/3 pass. E2E: 58/61 pass. The 3 E2E failures (CTJ-18, CTJ-19, HV-T5) are test defects, not product defects. Every Phase 2 scenario has passing coverage at some tier, but the 3 E2E rows are red. |
| 2. regression | **Fail (infra)** | The declared `pnpm turbo run typecheck lint test` exited 1 in all 5 runs. Each run had a different set of failures, almost all `Test timed out in 5000ms`, on a machine at load average 20 to 40. Run alone on 8fbffb2, every task passes: api 5464/5464, web 2097/2097, contracts 690/690, and all typecheck and lint. |
| 3. e2e | **Fail** | `pnpm --filter @eve/e2e e2e`: exit 1 in 3 runs. 58 passed and the same 3 failed each time. No selector disagrees with the frontend markup. |

Blockers:

- **QA-G-01** `BLOCKER[qa]` (test): the E2E seed gives Bola no `job_criteria` row, so her paste returns 500 (CTJ-18, CTJ-19).
- **QA-G-02** `BLOCKER[qa]` (test): HV-T5 uses `context.setOffline`. The existing shared hook then pauses the mutation instead of failing it. The same happens on `/postings`.
- **QA-G-03** `BLOCKER[devops]` (infra): the whole-repo check is not green on this machine under load. It needs a run on a quiet host or in CI.

I found no product defect against frontend-engineer or backend-engineer.

## Test strategy

Split:

- Static: typecheck and lint for 4 workspaces.
- Component: Vitest, React Testing Library and MSW, for `hiring-view.test.tsx` and `linkedin-host.test.ts`. These are mocked component checks, not integration evidence.
- Real integration: `apps/api` Vitest integration project. It runs the real Nest app, real Postgres 16 through testcontainers, real auth/CSRF/RLS, and MSW for the Greenhouse, Lever, Anthropic and Google outbound hosts only.
- E2E: Playwright 1.64.1 Chromium. It runs Vite dev on port 5199, the built api, and Postgres 17 in Docker. There is no route interception, and an ESLint rule forbids it.

Declared doubles in E2E:

- ATS public API fixtures, with every other outbound host failed and logged.
- A synthetic `dashboard_session` row instead of Google OAuth.

No `@manual` scenario is in Phase 2 scope.

Identities: the candidate was authored by frontend-engineer (`824843e`, `c3c24cb`) and the QA author session (`25c578f`, `147bc51`), with integration commit `e8c0908`. This QA gate session is the verifier and authored only `c637563` and `8fbffb2`, which add test files.

Environment:

- macOS. Node v26.6.0, pnpm 10.14.0, Docker 29.9.2.
- The machine was shared with other projects' Postgres containers. Load average was 5 to 41 during the runs.

## Candidate identity and changes made by this gate

| SHA | Author | Content |
|---|---|---|
| `e8c0908c4b2c89df001c857e0cd75914fb61ab56` | published candidate | frontend `c3c24cb` + QA E2E `147bc51` on `origin/main` `c01f56b` |
| `c6375630691e420a76675b27ff34471edacfd16f` | QA gate (this session) | adds `apps/api/test/qa-check-this-job-paste.int-spec.ts` (2 tests) |
| `8fbffb2155a3437d597e42e9092456869885aa33` | QA gate (this session) | same file, + 1 test (cost pause, no spend). **Final HEAD.** |

- Test file sha256: `760f8653e4fedc8a171d86112c37f6a2c53758f6a363c926462bb86c0d7b227a`.
- No product code was changed. The working tree is clean at 8fbffb2.
- Two temporary diagnostics ran and were reverted before any commit; `git status` was clean afterwards. One was a one-line seed patch in `apps/e2e/support/global-setup.ts`; the other was a throwaway spec, `tests/zz-qagate-diag.spec.ts`.
- These commits create a new candidate. Security and the fresh independent reviewer must review 8fbffb2, not e8c0908.

Input hashes (sha256):

| File | sha256 |
|---|---|
| `gherkin/check-this-job.feature` | `1eb7c23d…3b4a` |
| `gherkin/hiring-view.feature` | `a6271aee…ace9` |
| `gherkin/outbound-and-separation.feature` | `faa8cb68…29cb` |
| `api-contract.md` | `91d1ba93…f473` |
| `copy-deck.r1.md` | `26887941…39fe` |
| `design-spec.r1.md` | `fda44689…6f44` |

Logs: `/var/folders/85/_62w7s6936v3_66s0tjcs_kr0000gn/T/kilo/qa-gate/` (run-local, below as `$LOGS`).

## Execution evidence

All commands ran in `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0007-p2`.

### Check 1: affected-scenarios

| Tier | Command | HEAD | Exit | Result |
|---|---|---|---|---|
| component | `pnpm --filter @eve/web test` (21:21:44Z–21:22:53Z) | 8fbffb2 | 0 | 113 files, 2097 tests passed. `hiring-view.test.tsx` 51/51 (slowest 718 ms). `linkedin-host.test.ts` 12/12. Log `$LOGS/final-web-test.log` |
| integration | `pnpm --filter @eve/api test` (21:20:10Z–21:21:44Z) | 8fbffb2 | 0 | 170 files, 5464 tests passed, including the new gap file 3/3. Log `$LOGS/final-api-test.log` |
| integration | `pnpm exec vitest run --project integration test/qa-check-this-job-paste.int-spec.ts` (in `apps/api`) | 8fbffb2 | 0 | 3/3 |
| e2e | see check 3 | 8fbffb2 | 1 | 58/61 |

**Result: fail.** The three E2E rows below are red. Their scenarios have passing coverage in other tiers, but a red required test is not a pass.

### Check 2: regression

The declared command is `pnpm turbo run typecheck lint test`. I added `--force` to every run so turbo replayed nothing from cache ("Cached: 0").

| Run | HEAD | Window (UTC) | Load avg | Exit | Failures |
|---|---|---|---|---|---|
| R1 `--continue` (background) | e8c0908 | 20:05:49–20:10:42 | high | discarded* | web 15 failed / 2082 (9 timeouts); api 5461/5461 pass |
| R2 | e8c0908 | 20:27:54–20:32:22 | ~25–32 | 1 | web 135 failed / 2097 (111 timeouts); api aborted (pool closed 57P01) |
| R3 `--continue` | e8c0908 | 20:40:21–20:47:34 | 12→35 | 1 | web 211 failed (183 timeouts); api 1 failed: `job-criteria.int-spec.ts` "re-decides 5,000 postings … in under 5 seconds" took 7658 ms |
| R4 `--continue --concurrency=1` | c637563 | 20:59:20–21:02:11 | 5→20 | 1 | web 2097/2097 pass; api 1 failed: `notifications.int-spec.ts` "remaining connection slots are reserved" and "database … is being accessed by other users" |
| R5 | c637563 | 21:08:56–21:13:15 | 14→41 | 1 | web 61 failed (timeouts) |
| R6 `--concurrency=1` | 8fbffb2 | 21:16:25–21:18:34 | 14→25 | 1 | web 2 failed, both `Test timed out in 5000ms` (`blocked-applications`, `job-criteria-postings`); stopped before api test and the e2e tasks |

\* In R1 the shell recorded `EXIT=0`, but turbo printed `Failed: @eve/web#test` / `run failed`. I do not count it.

Isolated runs at HEAD 8fbffb2, each task alone:

| Command | Exit | Result |
|---|---|---|
| `pnpm --filter @eve/e2e typecheck` | 0 | |
| `pnpm --filter @eve/e2e lint` | 0 | |
| `pnpm --filter @eve/api test` | 0 | 5464/5464 |
| `pnpm --filter @eve/web test` | 0 | 2097/2097 |

R6 (8fbffb2) also passed every task it reached: contracts, api and web typecheck; contracts, api and web lint; and contracts test 690/690. Earlier isolated runs were `pnpm --filter @eve/web test` at e8c0908 (exit 1 with 2 timeouts, then exit 0 with 2097/2097) and `pnpm --filter @eve/api test` at c637563 (exit 0, 5463/5463).

The api tests need Docker, through testcontainers in `test/support/postgres.global-setup.ts`. Docker was running, so they ran. Nothing was skipped for a missing prerequisite.

**Result: fail.** The declared command never exited 0. The failing tests differ from run to run. They are almost all 5-second timeouts in files Phase 2 does not touch: activation-gate, approved-answers, landing-request-access, career-profile and others. The two api failures are a wall-clock budget and Postgres connection slots. Every task passes when run alone. My classification is environment load, not a product regression, but that is a diagnosis, not a pass. See QA-G-03.

### Check 3: e2e

`pnpm --filter @eve/e2e e2e`. Global setup started `postgres:17-alpine` in Docker, built contracts and api, ran migrations, started the api with `support/outbound-stub.mjs`, and started Vite on 5199.

| Run | HEAD | Window (UTC) | Exit | Result | Artifacts |
|---|---|---|---|---|---|
| E1 | e8c0908 | 20:16:24–20:18:09 | 1 | 58 passed, 3 failed | `$LOGS/e2e.log`, `$LOGS/e2e-run1-results/`, `$LOGS/e2e-run1-report/` |
| E2 | c637563 | 21:03:26–21:05:00 | 1 | 58 passed, 3 failed (same 3) | `$LOGS/e2e-run2.log`, `-results/`, `-report/` |
| E3 | 8fbffb2 | 21:23:38–21:25:10 | 1 | 58 passed, 3 failed (same 3) | `$LOGS/e2e-run3-final.log`, `$LOGS/e2e-run3-results/`, `$LOGS/e2e-run3-report/` |

Failed in all three runs:

- `check-this-job.phase2.spec.ts:286` CTJ-18
- `:296` CTJ-19
- `:346` HV-T5

Each has a trace, a screenshot and `error-context.md`.

Selector audit: every locator in `support/hiring-page.ts` resolved in the failure snapshots. That covers:

- the `tablist "Stack posts views"`
- `tab "Hiring" [selected]`
- `tabpanel "Hiring"`
- `region "Check this job"`
- `textbox "Application link"`
- `button "Check link"`, and `"Checking…" [disabled]` while pending
- `region "Messages"`
- the `status` result line and the `alert` warning (passing CTJ-04, CTJ-12 and CTJ-13)

The deck strings in `support/copy.ts` matched the product in all 58 passing tests. No selector disagrees with the frontend markup.

Diagnostics:

- **CTJ-18 and CTJ-19.** The trace's network log shows `POST /v1/job-postings/links 500` for Bola, and the api logged `ApiExceptionFilter Error: no result`. That is Kysely `NoResultError` from `criteriaRow(...).executeTakeFirstOrThrow()` in `discovery.repository.ts:331/384`. Global setup inserts Bola into `candidate` only (`support/global-setup.ts:120`), without her per-Candidate `job_criteria` row. I patched one temporary line to insert that row, then ran `pnpm e2e -g "CTJ-1[89]"`: exit 0, 2 passed. Log `$LOGS/e2e-diag-ctj18.log`. I reverted the patch.
- **HV-T5.** With `context.setOffline(true)` the browser sends no POST, the button stays "Checking…", and no toast appears. On reconnect, the request is sent and the posting is stored. The same happens on `/postings` with the existing form, which is unchanged since `c01f56b`. Throwaway spec log: `$LOGS/e2e-diag-offline.log`:

  ```
  DIAG /postings offline: posts=0 button="Checking…" toasts=""
  DIAG /postings after reconnect: posts=1 stored=1 toasts="Checking the link. …"
  DIAG /stack-posts?view=hiring offline: posts=0 button="Checking…" toasts=""
  DIAG /stack-posts?view=hiring after reconnect: posts=1 stored=1 toasts="Checking the link. …"
  ```

  Cause: TanStack Query 5.104.3 mutations default to `networkMode: "online"`, and `setOffline` also sets `navigator.onLine = false`, so the mutation is paused rather than failed (`retryer.js:20,91`). `usePasteJobLink` and `query-client.ts` have no Phase 2 changes.

**Result: fail.**

## Gherkin coverage check

These are the in-scope scenarios (`@phase2`) from the r2 files. A scenario that needs Phase 1 or Phase 3 to have shipped is listed as not applicable. Statuses:

- **Pass**: verified on 8fbffb2.
- **Fail**: a required test is red.
- **N/A**: out of Phase 2 scope.

Web test names are abbreviated by their Gherkin line tag.

### check-this-job.feature

| TC | Tags | Scenario | Tests (tier) | Status |
|---|---|---|---|---|
| TC-001 | @happy @ac-5.1 | The "Check this job" section has one URL field, one submit button and its help text | web `CTJ:29` (component); E2E `CTJ-01` | Pass |
| TC-002 | @happy @ac-5.2 | Submitting a Greenhouse link uses the existing pasted-link flow and stores origin pasted_link | web `CTJ:35 / CTJ:44`; E2E `CTJ-02`, `OUT-02` | Pass |
| TC-003 | @happy @ac-5.2 | The request carries no new field | web `CTJ:35 / CTJ:44`; E2E `CTJ-03` | Pass |
| TC-004 | @happy @ac-5.3 | A new posting is shown with its current status and a link to its detail page | web `CTJ:50`, `CTJ:53`; E2E `CTJ-04` | Pass |
| TC-005 | @happy @duplicate | A link already stored is shown as an already-stored posting | web `CTJ:59`; E2E `CTJ-05`; api `discovery.int-spec` "pasting a stored link returns it with created false and sends nothing (C-LINK-2)" | Pass |
| TC-006 | @duplicate | Double-submitting the same link stores one posting | web `CTJ:69`; E2E `CTJ-06` | Pass |
| TC-007 | @validation (5 rows) | Empty and invalid links show the existing field errors and keep the input | web (outline block ahead of `HV:169`); E2E `CTJ-07` ×5; api `discovery.int-spec` "refuses %j with the exact message and creates nothing" ×4 | Pass |
| TC-008 | @boundary | A 2,048-character link is accepted by the existing paste flow | web `CTJ:93`; E2E `CTJ-08` | Pass |
| TC-009 | @boundary | A 2,049-character link gets the existing plain 400 and the existing failure toast, with the input kept | web `CTJ:99`; E2E `CTJ-09` | Pass |
| TC-010 | @boundary | Spaces around a pasted link are trimmed as the existing form trims them | web `CTJ:109`; E2E `CTJ-10` | Pass |
| TC-011 | @sad @ac-5.4 | A host that is not Greenhouse, Lever or Ashby is stored with no fetch and skipped as unsupported | web `CTJ:116`; E2E `CTJ-11`, `OUT-04`; api `discovery.int-spec` "an unsupported Application System is skipped before any AI cost and offered as manual (C-SKIP-3)" | Pass |
| TC-012 | @sad @ac-5.5 (5 rows) | A linkedin.com URL shows a warning before anything is sent | web linkedin outline (before `CTJ:140`); `linkedin-host.test.ts`; E2E `CTJ-12` ×5 | Pass |
| TC-013 | @happy @ac-5.5 | The Candidate can send a linkedin.com URL anyway and gets today's server result | web `CTJ:140`, `H5 step 3`; E2E `CTJ-13`, `CTJ-14` | Pass |
| TC-014 | @happy @ac-5.5 | The Candidate can go back and replace the link instead of sending | web `CTJ:148`; E2E `CTJ-15` | Pass |
| TC-015 | @validation (4 rows) | Hosts that only look like LinkedIn get no warning | `linkedin-host.test.ts`; E2E `CTJ-16` ×4 | Pass |
| TC-016 | @happy @ac-5.5 | The warning is client-side only and the API treats a linkedin.com URL as today | api **new** `qa-check-this-job-paste.int-spec` ":158 … stores one pasted_link posting skipped as unsupported_application_system, with no outbound request and no AI call" | Pass |
| TC-017 | @happy @ac-5.7 | A pasted linkedin.com URL causes no request to any linkedin.com host | E2E `CTJ-17`, `OUT-03`; api new :158 test (`outbound.urls` empty) | Pass |
| TC-018 | @happy @ac-5.6 | The same URL pasted through both forms gives the same stored result | web `CTJ:183 / OUT:156` (same request); api **new** ":173 Ada and Bola paste the same Greenhouse URL and get equal origin, status, Eligibility, Match, Role family, technologies and skip reason" | Pass |
| TC-019 | @happy @ac-5.6 (7 rows) | Pasting from the Hiring view follows the existing rule for each guard | The same request to the same endpoint is proven by TC-003 and TC-018. Existing api tests per row, all passing on 8fbffb2: global pause → `discovery.int-spec` "during the global pause only, a pasted link is still evaluated"; cost pause → `discovery.int-spec` "during the cost pause a pasted link is saved and waits, with no model call" and new cost-pause test; same company → `submission.int-spec` "daily cap, duplicates and same company …" / "CR5-04 …"; daily cap → same describe, `cap_reached`; Activation Gate → `submission.int-spec` "Activation Gate (activation-gate.feature AC 2)"; spend ceiling → `discovery.int-spec` "slice 7: saved links after a cost pause still obey the ceiling", `spend-ledger.int-spec`; duplicate → `submission.int-spec` duplicate requisition tests | Pass (by existing endpoint coverage) |
| TC-020 | @happy @ac-5.6 | A per-Candidate paste guard on main applies to the Hiring view too | No per-Candidate paste guard exists on `main`/candidate (grep of `apps/api/src/discovery` for non-Operator / paste wait: none; EPIC-0006 D13 not merged). Nothing to apply. | Pass (vacuous; recorded) |
| TC-021 | @happy @ac-5.6 @ac-10.2 | A paste from the Hiring view spends only what the existing evaluation spends | Identical request (TC-003); `discovery.int-spec` "evaluates a pasted Lever link …" (exactly one `ai_call`, purpose `job_posting_evaluation`); "slice 7 …" (reservation per evaluation) | Pass |
| TC-022 | @permission | A paste from the Hiring view is stored for the session Candidate only | E2E `CTJ-18` **red** (QA-G-01); api new :173 test (each Candidate holds own row); `candidate-posting-isolation.int-spec` | **Fail** (E2E) |
| TC-023 | @permission | Another Candidate's stored URL is not reported as already stored | E2E `CTJ-19` **red** (QA-G-01); api new :173 test (Bola gets `created: true` while Ada holds the URL) | **Fail** (E2E) |

### hiring-view.feature

| TC | Tags | Scenario | Tests | Status |
|---|---|---|---|---|
| TC-024 | @happy @ac-1.1 | The Stack posts page offers two views, "Stack posts" and "Hiring" | web `HV:18`; E2E `HV-01` | Pass |
| TC-025 | @happy | Choosing "Hiring" puts the view in the page URL | web `HV:25`; E2E `HV-02` | Pass |
| TC-026 | @happy | Opening the page URL with the hiring view shows the Hiring view directly | web `HV:32`; E2E `HV-03` | Pass |
| TC-027 | @happy | The view choice is not saved | web `HV:39` (no write sent); E2E `HV-04` | Pass |
| TC-028 | @happy | The browser back control returns from the Hiring view to the Stack posts view | web `HV:25` (Back); E2E `HV-05` | Pass |
| TC-029 | @happy | The sidebar entry is unchanged | web `HV:53`; E2E `HV-06` | Pass |
| TC-030 | @happy | The "Stack posts" view is unchanged by EPIC-0007 | web `HV:60`; E2E `HV-07`; existing `stack-posts-page.test.tsx` and `stack-posts-alert-feeds.test.tsx` pass alone | Pass |
| TC-031 | @validation (7 rows) | A missing, empty or unknown view value shows the "Stack posts" view | web view-value outline; E2E `HV-07` + `HV-08` ×6 | Pass |
| TC-032 | @happy @ac-1.2 (row Phase 2) | A phase that has not shipped shows nothing, not a placeholder | web `HV:97 / HV:288`; E2E `HV-09` | Pass |
| TC-033 | @permission | A visitor who is not signed in cannot open the Hiring view | web `HV:113`; E2E `HV-P1` | Pass |
| TC-034 | @permission | An expired session is sent to sign in again from the Hiring view | web `HV:120` (return path, mocked); E2E `HV-P2` (redirect + `next`; return after real OAuth not exercised) | Pass |
| TC-035 | @permission | Reading Hiring view data without a session is refused | Phase 2 loads no Hiring data (web `H1 step 7`). Write path: TC-037. | Pass (no read endpoint) |
| TC-036 | @permission (row paste) | Every write from the Hiring view without a valid CSRF token is refused and changes nothing | E2E `HV-T1` | Pass |
| TC-037 | @permission | A write from the Hiring view without a session is refused before the CSRF check | E2E `HV-T2`; api `discovery.int-spec` "an unauthenticated request cannot paste a link and nothing is created" | Pass |
| TC-038 | @happy (row paste) | A successful write in the Hiring view shows a success toast | web `HV:157`; E2E `HV-T4` | Pass |
| TC-039 | @sad (row paste) | A refused write shows the API error and keeps the input | web `HV:169`; E2E `HV-T3` | Pass |
| TC-040 | @sad | A network failure on a Hiring view write shows a retry error and keeps the input | web `HV:182` (MSW `HttpResponse.error()`: toast C-ERR-2, input kept); E2E `HV-T5` **red** (QA-G-02) | **Fail** (E2E) |
| TC-041 | @happy (Phase 2 controls) | Every control in the Hiring view is reachable and operable by keyboard alone | web `HV:191 / HV:198`; E2E `HV-13` (Phase 2 controls only; full list needs Phases 1, 3) | Pass (Phase 2 part) |
| TC-042 | @happy | Every control in the Hiring view has an accessible name | web `HV:191 / HV:198`; every E2E locator is by accessible name. No axe audit is in the repo. | Pass (Phase 2 part) |
| TC-043 | @happy @phase2 | A field validation error is linked to its field and announced | web outline; E2E `HV-12` | Pass |
| TC-044 | @happy @ac-1.2 @ac-1.4 | With Phase 2 shipped alone the Hiring view shows the solo help text and no links section | web `HV:97 / HV:288`; E2E `HV-09`, `HV-10` | Pass |
| TC-045 | @boundary (rows Phase 2) | "Check this job" shows C-HP-CHECK-HELP-SOLO exactly when the C-HP-HINT note is not rendered | web `HV:97 / HV:288`; E2E `HV-10` | Pass |
| TC-046 | @concurrent | Two tabs can show different views at the same time | web `HV:334`; E2E `HV-11` | Pass |
| — | @phase1 @phase2 | C-HP-HINT link, short help with hint, empty-state caveat | Need Phase 1 | N/A |

### outbound-and-separation.feature

| TC | Tags | Scenario | Tests | Status |
|---|---|---|---|---|
| TC-047 | @ac-10.3 (Phase 2 rows: load view, Greenhouse paste, linkedin anyway, unsupported) | Across every hiring action the only outbound hosts are the allowed ones | E2E `OUT-01` to `OUT-04`; api new :158 test | Pass |
| TC-048 | @ac-10.2 | Phase 2 spends only what the existing pasted-link evaluation spends, under the existing ceilings | api **new** "during the cost pause a pasted Greenhouse link is saved and waits, with no model call, no ai_call row and no spend entry"; `discovery.int-spec` cost-pause test | Pass |
| TC-049 | @ac-10.4 | EPIC-0005 Stack posts tests and existing … tests pass unchanged | Every existing suite passes alone on 8fbffb2 (api 5464, web 2097, contracts 690). The declared whole-repo run is red under load (QA-G-03). | **Fail** (check 2) |
| TC-050 | @ac-10.4 | The existing paste form behaves exactly as before | E2E `OUT-05`; web "the existing paste form does not warn for a LinkedIn link"; existing `job-postings` web tests pass | Pass |
| TC-051 | @ac-10.5 | The EPIC-0007 test suite runs with every live network call blocked | E2E `OUT-06` + stub failing non-fixture hosts; api MSW `onUnhandledRequest` setup | Pass |
| — | @phase2 @phase3 | The only route from a hiring post to a Job Posting is the Candidate pasting a link | Needs Phase 3 rows | N/A |

No PRD Phase 2 acceptance criterion (AC 5.1–5.7, 1.1–1.4 frame, 10.2–10.5) lacks a scenario.

## Blockers and repair handoff

### BLOCKER[qa]: QA-G-01 the E2E seed gives Bola no per-Candidate rows, so her paste returns 500 (CTJ-18, CTJ-19)

- **Owner:** QA test author (`apps/e2e`, commit `25c578f`). **Category:** test (fixture).
- **Expected (authority):** CTJ :211 and :219, AC 1.3 and 5.2. Bola's Hiring-view paste is stored for her and shows "Job Posting saved." (C-HP-CHECK-CREATED).
- **Actual:**
  - `POST /v1/job-postings/links` returns 500. The api logs `ApiExceptionFilter Error: no result` (Kysely `NoResultError`) from `criteriaRow(...).executeTakeFirstOrThrow()` in `apps/api/src/discovery/discovery.repository.ts` (lines 331 and 384). The E2E fixture never gives Bola a `job_criteria` row.
  - `apps/e2e/support/global-setup.ts:120` (`seedIdentities`) inserts only a `candidate` row.
  - The existing api fixtures for a second Candidate always add the `job_criteria` row. Examples: `candidate-posting-isolation.int-spec.ts:72`, `qa-two-candidate-postings.int-spec.ts:65`, `shared-prefilter.int-spec.ts:95`.
  - The product has no invite or onboarding path yet that creates non-Operator Candidates (slice C). So no product-reachable Candidate lacks this row; only this fixture creates one.
- **Reproduction:**
  - `pnpm --filter @eve/e2e e2e -g "CTJ-1[89]"` gives exit 1 with 2 failures.
  - Adding `insert into job_criteria (candidate_id, min_core_match_percent) select id, 70 from candidate where google_sub = $1 on conflict do nothing` to `seedIdentities` gives exit 0, 2 passed. Log: `$LOGS/e2e-diag-ctj18.log`.
  - Evidence: `$LOGS/e2e-run3-results/check-this-job.phase2-Chec-70801-…/trace.zip` (network: `POST …/links 500`) and `…-8e519-…/`.
- **Required correction:** the seed gives Bola the per-Candidate rows a migrated Candidate needs (at least `job_criteria`, as the api fixtures do). The assertions stay as they are. The correction needs controller approval as a test-owner change.
- **Route:** controller → QA author session.
- **Non-blocking observation for backend-engineer:** a Candidate without a `job_criteria` row gets a 500 instead of a handled error. This is not reachable today. Once invites ship (slice C), onboarding must create the row, or the reads must tolerate its absence.

### BLOCKER[qa]: QA-G-02 HV-T5 simulates "network unavailable" with `setOffline`, which pauses the existing mutation instead of failing it

- **Owner:** QA test author (`apps/e2e/tests/check-this-job.phase2.spec.ts:346`). **Category:** test. The cause is disputed, so route it through triage.
- **Expected (authority):** HV :182 says a submit that fails because the network is unavailable shows a retry error and keeps the input. Design-spec r1 H4 and the feedback matrix row "Paste: 5xx, network…" specify the C-ERR-2 toast with the input kept. AC 5.6 and 10.4 say the Hiring form behaves exactly like the existing paste form.
- **Actual:**
  - With `context.setOffline(true)`, TanStack Query 5.104.3, in its default `networkMode: "online"`, never sends the request. The button stays "Checking…" and no toast appears.
  - On reconnect, the paste is sent and stored.
  - `/postings` behaves identically, and `usePasteJobLink` and `query-client.ts` are unchanged from `c01f56b`. So Phase 2 matches the existing form, as AC 5.6 requires.
  - With a fetch that rejects while the browser reports online, the C-ERR-2 toast appears with the input kept: web `HV:182` passes.
- **Reproduction:**
  - `pnpm --filter @eve/e2e e2e -g "HV-T5"` gives exit 1.
  - Diagnostic log `$LOGS/e2e-diag-offline.log`.
  - Trace `$LOGS/e2e-run3-results/check-this-job.phase2-Chec-75c69-…/`.
- **Required decision:** one of two.
  - (a) Test correction. Simulate a failed request without flipping `navigator.onLine`, for example by stopping or blocking the api so fetch rejects. Route interception stays banned.
  - (b) Product change. Make failed and offline pastes fail fast in both forms, for example `networkMode: "always"` on the paste mutation. This changes the existing EPIC-0001 form's behaviour, so it needs PM and Designer approval and is outside Phase 2's "no change to the existing form" scope.
  - My recommendation is (a).
- **Route:** controller → triage (`.agents/skills/triage/SKILL.md`) → QA author for (a), or PM/Designer for (b).
- **Note for PM/Designer, not Phase 2 scope:** today a paste submitted while the browser is offline sits on "Checking…" with no message until the connection returns, then saves. This is existing behaviour on `main`.

### BLOCKER[devops]: QA-G-03 the whole-repo regression command is not green on this host under load

- **Owner:** devops (CI and test environment). **Category:** infra.
- **Expected (authority):** outbound-and-separation :236 (AC 10.4), and README "Checks for the whole repo": `pnpm turbo run typecheck lint test` passes.
- **Actual:**
  - Exit 1 in 5 of 5 counted runs (R2 to R6). The failing tests differ each time, and almost all are `Test timed out in 5000ms`: 2 to 183 web tests per run, in files Phase 2 does not change. The other failures were:
    - `job-criteria.int-spec.ts` "re-decides 5,000 postings … in under 5 seconds" took 7658 ms.
    - `notifications.int-spec.ts` hit `remaining connection slots are reserved` and `database … is being accessed by other users`.
  - Load average was 5 to 41, with 10 to 17 other Docker containers from other projects running.
  - Every task passes alone on 8fbffb2: api 5464/5464, web 2097/2097, contracts 690/690, and all typecheck and lint.
- **Reproduction:** in the candidate worktree, run `pnpm turbo run typecheck lint test --force`. Logs: `$LOGS/regression2.log` to `$LOGS/regression6-serial-final.log` (`.clean` copies have no ANSI codes).
- **Required correction:** run the declared command on a quiet host or in CI against 8fbffb2 and attach the result. If it still fails there, route the specific failures through triage.
- **Route:** controller → devops. Nothing here is attributed to Phase 2 code.

## Edge cases and adversarial scenarios

- **Input:**
  - 2,048 and 2,049 characters are covered.
  - A Unicode or IDN host (`https://јobs.lever.co`, Cyrillic j) or a punycode host would get no LinkedIn warning and no ATS match. It would fall to "unsupported". Not tested.
  - A trailing dot, as in `linkedin.com.`, is not in `linkedin-host.test.ts`. Check whether the host parser treats it as linkedin.com.
- **State:**
  - A paste while the session expires mid-request gets a 401 and redirects. The field value is lost on redirect. That is the existing behaviour.
  - An offline paste is queued and later sends (QA-G-02 note).
- **Data:** a Candidate missing per-Candidate rows causes a 500 (QA-G-01 note).
- **Scale:** there is no per-Candidate paste rate limit (threat model SEC-E7-03). The cost ceiling bounds spend. Repeated unsupported pastes are free, but they create rows.

## Risk areas

- **The shared `PasteJobLinkForm` extraction** (`add-job-link.tsx` −108 lines). Both forms now share it, so a regression hits `/postings` too. It is covered by OUT-05 and the existing job-postings tests, which pass alone.
- **The LinkedIn host classifier** (`linkedin-host.ts`) is the only new decision logic. It has 12 unit tests. IDN and trailing-dot hosts are untested.
- **The `?view=` URL state and history**: back/forward and two tabs are covered.
- **Second-Candidate fixtures**: they drift from what migrations and onboarding create (QA-G-01).
- **Whole-repo timing**: the web suite sits close to Vitest's 5 s default timeout under load (QA-G-03).
- **The offline UX of the shared paste hook** (QA-G-02 note).

## Coverage gaps

- The return after a real Google OAuth sign-in (HV :120, second step) is not exercised end to end, because Google OAuth is a declared double. The web test covers it with mocks.
- No automated axe audit exists for "every control has an accessible name". Only locator-by-name evidence exists.
- Live ATS responses are not exercised (fixtures only, as AC 10.5 requires).

## Regression safety net

1. `pnpm turbo run typecheck lint test` on a quiet host or in CI.
2. `pnpm --filter @eve/e2e e2e`: HV-01, CTJ-02, CTJ-12, CTJ-13, OUT-05, OUT-06.
3. `apps/api` `discovery.int-spec.ts` "pasted links (AC 3.3)" and `qa-check-this-job-paste.int-spec.ts`.
4. `apps/web` `hiring-view.test.tsx` and the existing `job-postings` paste tests.

## Definition of done

Not met for 8fbffb2:

- Check 1 and check 3 have 3 red E2E tests (QA-G-01, QA-G-02).
- Check 2 has no green run of the declared command (QA-G-03).

Every Phase 2 scenario has passing coverage in at least one tier, and no product defect was found. QA verification is not merge or deployment authorization.

## TL;DR for downstream agents

Candidate `feat/epic-0007-phase2` is now HEAD `8fbffb2`. That is published `e8c0908` plus two QA-gate test-only commits, `c637563` and `8fbffb2`, which add `apps/api/test/qa-check-this-job-paste.int-spec.ts` (3 tests: direct linkedin.com API paste, the same URL for two identical Candidates, a paste during the cost pause with no spend).

Observed results:

- Component: web 2097/2097, hiring-view 51/51.
- Real integration: api 5464/5464 alone.
- E2E: 58/61.
- Whole-repo turbo: exit 1 in every run under heavy host load, while each task passes alone.

Remaining blockers:

- QA-G-01 `BLOCKER[qa]`: the E2E seed lacks Bola's `job_criteria` row.
- QA-G-02 `BLOCKER[qa]`: HV-T5's `setOffline` pauses the unchanged shared mutation instead of failing it. Disputed cause, so it goes to triage.
- QA-G-03 `BLOCKER[devops]`: rerun the regression check on a quiet host or in CI.

No frontend or backend product defect was found. Because the candidate changed, Security and the fresh independent code reviewer must review 8fbffb2. Release Manager is not enabled.

## Cost

Mode `reporting_only`.

- Estimate unavailable: this session has no pricing or token telemetry.
- Actual cost unavailable.
- Missing coverage: all model usage for this gate session, including the discarded R1 run.
