# EPIC-0004 Job criteria: QA verification (candidate revision 2)

## Verdict per check

| # | Check | Verdict | Why |
|---|---|---|---|
| 1 | gherkin-coverage | **FAIL** | Of 175 scenarios: 157 have an automated test whose body asserts the Then steps, 7 are weakly asserted (QA-03 to QA-07), and 9 are @manual and pending. Two scenarios (3 rows) cannot have a test, because the behaviour they describe does not exist: the pre-submission re-check (FINDING QA-01, a requirement conflict). |
| 2 | full-suite | **PASS** | All seven commands exit 0 on the candidate. The first web run failed with 427 timeouts while the host load average was about 40. The rerun at load about 20 passed 848/848. This was an environment failure, not a product defect. Both runs are recorded below. |
| 3 | exploratory (real stack) | **PASS, partial scope** | The built API ran against an isolated Postgres migrated by the real CLI. 42/42 HTTP checks passed. A browser pass through Vite to the same API also matched the requirements. Google sign-in, the Anthropic evaluation path and the Playwright E2E tier were **not** run. See "What was not run". |
| 4 | supersession | **PASS** | The EPIC-0001 tests that assumed "the threshold is a backend setting / has no endpoint" now use the Candidate's criteria. No test is skipped, and no expect was deleted without an equal or stronger replacement. |

QA authored no test or product change. The candidate is unchanged.

## Test strategy

- **Scope:** feature verification of EPIC-0004 against `prd.r1.md` and the six Gherkin files. The 46 PRD ACs (1.1–7.4) each map to at least one scenario; no PRD gap was found.
- **Tier 1 (static, unit and component checks):**
  - contracts Vitest, API unit Vitest, `tsc` for the API and web, and ESLint through turbo.
  - Web component and page tests use RTL with MSW fakes. The MSW fake ports `field-errors.ts`. These are mocked checks, not integration evidence.
- **Tier 2 (integration):** the API integration suite.
  - Real NestJS on Fastify and a real `postgres:17-alpine` from Testcontainers.
  - The runtime role, real CSRF and session guard, and real migrations.
  - MSW stubs only Anthropic, Google OIDC and ATS hosts.
- **Exploratory real-stack run:**
  - `dist/main.api.js` started locally against a fresh Postgres container. `provision-roles.cli.js` and `migrate.cli.js` were run first.
  - The real Vite web app was proxied to that API.
  - The session row was inserted directly in the database. This uses the same mechanism as `SessionService.start`, because Google OIDC needs real credentials.
- **Tier 3 (Playwright E2E with the real user and auth flow):** not run. The real Google sign-in is unavailable here.
- **Tier 4 (manual):** 9 scenarios pending.
- **Independence:** the verifier did not author any part of this candidate. Implementation authors are the Backend and Frontend Engineer agents.

## Candidate and inputs

- Branch `epic-0004/job-criteria`, base `14e50c4`, uncommitted tree.
- Candidate snapshot `candidate-2.patch`, sha256 `4b12e9134b329ddd9365bd445824a174412fc7380223031757f8bc90c595d07a`. The verifier recomputed it with `snap.sh`'s method on a temporary index:
  - at 18:18Z (start): match
  - at 18:52Z (end): match
- Input hashes (sha256, first 16 hex):

| File | Hash |
|---|---|
| prd.r1.md | 504a599e0dcc31ce |
| criteria-decision.feature | 8b2e5507d6dba3e9 |
| job-criteria-settings.feature | e4bc31d287e5d53a |
| migration-and-compatibility.feature | 6b160d0d62fbb993 |
| postings-page.feature | a933785d1fe839c5 |
| re-decision-on-save.feature | c5f1c62c02f646b1 |
| technology-extraction.feature | 3e46f7152ecd711b |
| backend-spec.r1.md | 99742fc5501ec785 |
| frontend-spec.r1.md | a6165bc16c87d569 |
| api-contract.md | ee04cca43ee48a0e |
| architecture.r1.md | 03646f19272f2bea |
| design-spec.r1.md | 3875179eda245797 |
| copy-deck.md | 1d17fbacf861e8eb |

Environment: macOS darwin (14 cores), Node v26.6.0, pnpm 10.14.0, Docker 28.3.2, `postgres:17-alpine` (sha256:b0f9560a…).

Logs are in `$TMPDIR/kilo/epic-0004-run/qa-r2/` (`$TMPDIR` = `/var/folders/85/_62w7s6936v3_66s0tjcs_kr0000gn/T`). They are not committed.

## Check 2: full-suite execution evidence

Working directory: repo root. Each command ran in sequence through `qa-r2/run.sh`.

| Command | UTC start–end | Exit | Result | Log |
|---|---|---|---|---|
| `pnpm --filter @eve/contracts build` | 18:19:08–18:19:10 | 0 | built | contracts-build.log |
| `pnpm --filter @eve/contracts test` | 18:19:10–18:19:13 | 0 | 7 files, 247 passed | contracts-test.log |
| `pnpm --filter @eve/api typecheck` | 18:19:13–18:19:31 | 0 | no errors | api-typecheck.log |
| `pnpm --filter @eve/api test:unit` | 18:19:31–18:20:40 | 0 | 48 files, 2434 passed | api-unit.log |
| `pnpm --filter @eve/web test` (run 1) | 18:20:40–18:26:10 | **1** | 23 files failed, 427 failed / 421 passed of 848. Every failure was `Test timed out in 5000ms`, including untouched EPIC-0001 pages (activation gate, sources, home). Load average 38–43. Duration 328 s. | web-test.log |
| `pnpm --filter @eve/web test` (run 2) | 18:28:30–18:29:05 | 0 | 57 files, 848 passed, 0 skipped. Load average about 20. Duration 34 s. | web-test-2.log |
| `pnpm --filter @eve/web typecheck` | 18:26:10–18:26:22 | 0 | `tsc -b` clean | web-typecheck.log |
| `pnpm lint` | 18:26:22–18:26:23 | 0 | 3/3, but all three were **cached** (FULL TURBO), so this run is not evidence | lint.log |
| `pnpm lint --force` | 18:43:08 | 0 | 3/3 successful, 0 cached | lint-force.log |
| `pnpm --filter @eve/api test:int` | 18:26:23–18:27:46 | 0 | 32 files, 815 passed | api-int.log |
| `npx vitest run --project integration --reporter=verbose` on job-criteria, criteria-evaluation, job-criteria-migration, notifications, discovery (dir `apps/api`) | 18:43:59 | 0 | 5 files, 234 passed, each test name listed; 5,000-posting re-decision took 160 ms | api-int-epic-verbose.log |

- **Cause of run 1:** host contention. Other VMs, IDE renderers and a concurrent `node --test` process were running. The same files passed unchanged at lower load.
- **Risk:** `job-criteria-settings.test.tsx` is the second-slowest web file (22.6 s for 112 tests). Under contention its page tests cross the 5 s default timeout. This is not a product defect, but CI on a busy runner could flake.

## Check 3: exploratory real-stack run

The API, database and migrations were all real. Isolated container `qa-e4-pg` ran on 127.0.0.1:55499. The user's running `eve` compose stack on :3000/:5432 was **not touched**.

1. `provision-roles.cli.js` → "Database roles provisioned" (exit 0).
2. `migrate.cli.js` as the owner role (exit 0):
   - 0001…0011 applied.
   - Log line `{"migration":"0011-job-criteria","storedThreshold":"0.700","minCoreMatchPercent":70,"changedPostings":0}`.
3. Started `node dist/main.api.js` (NODE_ENV=production, runtime role, port 3911, no Anthropic key).
4. Script `qa-r2/e2e/e2e.mjs` sent real `fetch` HTTP requests (log `e2e/e2e.log`), **42/42 passed**:
   - **GET defaults:** `{70,[],[],version 1}` with `cache-control: no-store`.
   - **No session:** GET and PUT return 401 "Sign in to continue.".
   - **CSRF:** a missing, altered or other-session token returns 403 "The request is missing a valid CSRF token.". Nothing is stored.
   - **400 `fieldErrors` with the exact envelope:**
     - Match field: the string "70", 70.5, 101, and an omitted field each give `{field:"minCoreMatchPercent",position:null,problem:"invalid"}`.
     - 21 frameworks gives `too_many_entries`. "Rust!" gives `entry_disallowed_characters` at position 1.
     - A 41-character entry gives `entry_too_long`. "   " gives `entry_empty`.
     - Duplicates: React/react gives frameworks position 2. React with React.js gives technologies position 1. Go, TypeScript, Golang gives technologies position 3.
     - `baseVersion` and malformed JSON give a plain `bad_request` with no `fieldErrors`.
     - After all of these, the criteria, version and statuses are unchanged.
   - **Accepted values:** the JSON text `100.0` is stored as 100. The version increments on every save.
   - **Re-decision effect:**
     - Saving 80 moves the 7/10 ranked posting to `skipped/weak_core_match`. Its stamp becomes threshold 0.800 and version 4. The Skipped tab carries `match {7,10,thresholdPercent 80}`, and Ranked no longer lists it. The request took 126 ms.
     - Saving 60 ranks the 6/10 weak posting.
     - Saving frameworks React:
       - The PHP/Laravel posting becomes `technology_mismatch`.
       - The ReactJS posting stays ranked, its detail has `inCriteria: true`, and the stamp is `["react"]`.
       - The no-data posting stays ranked with `technologiesNotChecked: true`.
       - The excluded and `not_software_role` postings are untouched.
     - Emptying both lists ranks the mismatch posting again, and the not-checked flag becomes false.
     - `criteriaEmptyState` is true when Ranked is empty, a weak skip exists, and the minimum is 100.
     - No `ai_call` rows were written.
   - **Concurrency:** two parallel PUTs (80+React and 60+Vue) both return 200. The stored criteria are one complete set (80, React, version 10). Every ranked or skipped stamp carries 0.800 and version 10.
   - **Expired session:** a session idle for 15 days gets 401 `session_expired` with the copy-deck message.
5. The real web UI ran through Vite on :5297 proxied to :3911, in a separate Chromium context at 1280px. Screenshots are in `qa-r2/e2e/`.
   - **Settings:** section order is Location and work authorization → Job criteria → Contact details → Monthly cost. `#job-criteria` focuses the "Job criteria" H2.
   - **Errors:** "101" shows "Enter a whole number from 1 to 100.". Adding React.js next to React shows "Already in your list.".
   - **Save:** saving 80 + React shows the "Saved." toast. The PUT body is `{"minCoreMatchPercent":80,"frameworks":["React"],"technologies":[]}` with `x-csrf-token`. After a reload the page shows 80 and React.
   - **Postings, Skipped tab:**
     - "Skipped: core Match 70% is below your 80%."
     - "Skipped: core Match 60% is below your 80%."
     - "Skipped: doesn't mention your frameworks or technologies."
   - **Postings, Ranked tab:** shows Globex and the no-data posting, with "Technologies not checked".
6. The verifier stopped Vite and the API with `background_process stop`, ran `docker rm -f qa-e4-pg`, and confirmed that no listener remained on 3911, 5297 or 55499.

### What was not run against the real stack

- **Google OIDC sign-in.** The session came from a direct database insert, so the sign-in redirect flow and `RequireSession` against a real cookie flow were not exercised.
- **Anthropic.** The real API had no key. The single model call, technology extraction, quote verification, the tolerant `technologies` schema against the real provider, and AC 5.10 in-flight races were covered only by integration tests with the fake Anthropic. Backend-spec risk 1, provider acceptance of the `anyOf null` item schema, remains unverified.
- **Discovery, worker and pg-boss jobs.** These were not started.
- **Playwright E2E suite (tier 3).** None exists for this epic, and the browser pass above was a scripted exploratory check, not a committed test.
- **375px viewport, worker, and the docker compose image build.** These were not exercised.

## Check 4: supersession review

Command: `git diff HEAD -- '*.spec.ts' '*.int-spec.ts' '*.test.ts' '*.test.tsx'`. It changes 10 files: +82/−32 lines. A grep for `.skip`, `.only`, `.todo` and `xit` found none in the api, web or contracts tests.

| File | Change | Judgement |
|---|---|---|
| `test/discovery.int-spec.ts` | "the threshold is a backend setting: 60% in the table" now saves 60 through `PUT /job-criteria`. "the threshold has no endpoint" is renamed. Its `PUT /eligibility-settings` with `matchThreshold` still expects 400. The hostile-text test reads `job_criteria` 70 in place of `match_threshold`. | Correct supersession (AC 2.4, EPIC-0001 @ac-4.11 reversed). No expect lost. |
| `test/discovery-schema.int-spec.ts` | The `match_threshold: "0.700"` default assertion is replaced by `job_criteria {70,[],[],1}`. | Correct. The column's survival is asserted in `job-criteria-migration` "keeps the column with a superseded comment". |
| `src/discovery/rules/match.spec.ts` | `threshold: 0.7` is dropped from `evaluateMatch` output, because the threshold moved to the decision. "threshold is a setting" now uses the percent 60. "never rounds 69.99%" is kept. | Correct. The threshold is asserted at the decision stamp in the integration tests (`threshold: "0.800"` etc.). |
| `src/discovery/posting-verdict.spec.ts` | The hostile-text test's `match.threshold 0.7` and `verdict weak` assertions are replaced by `matchVerdict` toEqual `{weak, coverage_below_threshold}`. 14 `it` blocks before and after. | Not weakened: the verdict check is stronger. Threshold immunity is covered by criteria-evaluation "posting text cannot change the minimum" and "a model claim…". |
| `test/database.int-spec.ts`, `slice1-upgrade.int-spec.ts` | `0011-job-criteria` is appended to the expected migrations. | Correct. |
| `test/submission.int-spec.ts` | `criteria_version: 1` is added to a seed. | Neutral. |
| `test/notifications.int-spec.ts` | A new AC 5.9 test is added. | Addition. |
| `posting-detail.test.tsx` | The weak line changes from C-SKIP-4 to "Skipped: core Match 66% is below your 70%.". | Correct per AC 2.6 supersession (migration feature header). |
| `http-client.test.ts` | Two `fieldErrors` tests are added. | Addition. |

- No web test at HEAD asserted "no threshold control", so there was nothing to supersede there.
- `job-postings.test.tsx` still expects "Skipped: core Match isn't strong enough." for a `weak_core_match` row with `match: null`. This is the documented fallback in `skipLine`, not a stale assertion.

## Check 1: Gherkin coverage

Each test body was read. The engineers' maps were not taken on trust. Test-file keys:

- **C** = `packages/contracts/src/job-criteria.spec.ts`
- **N** = `packages/contracts/src/technology-names.spec.ts`
- **R** = `apps/api/src/discovery/rules/job-criteria.spec.ts`
- **X** = `apps/api/src/discovery/technology-extraction.spec.ts`
- **J** = `apps/api/test/job-criteria.int-spec.ts`
- **E** = `apps/api/test/criteria-evaluation.int-spec.ts`
- **M** = `apps/api/test/job-criteria-migration.int-spec.ts`
- **Nt** = `apps/api/test/notifications.int-spec.ts`
- **S** = `apps/web/src/app/__tests__/job-criteria-settings.test.tsx`
- **P** = `apps/web/src/app/__tests__/job-criteria-postings.test.tsx`
- **SL** = `apps/web/src/entities/job-posting/model/skip-line.test.ts`
- **JP** = `apps/web/src/app/__tests__/job-postings.test.tsx`
- **SF** = `apps/web/src/app/__tests__/session-flow.test.tsx`
- **Sub** = `apps/api/test/submission.int-spec.ts`

Status values:

- **Pass:** the test asserts the Then steps and passed.
- **Weak:** partly asserted (see the finding).
- **Gap:** no test.
- **Pending manual:** @manual; QA has not yet run it as a named human.

Totals:

| Feature | Scenarios | Pass | Weak | Gap (rows) | Pending manual |
|---|---|---|---|---|---|
| job-criteria-settings | 48 | 44 | 2 | 0 | 2 |
| criteria-decision | 38 | 36 | 0 | 1 (outline row 4) | 1 |
| technology-extraction | 30 | 26 | 1 (outline: row 1 weak, row 2 gap) | 1 | 2 |
| re-decision-on-save | 27 | 22 | 2 | 0 | 3 |
| migration-and-compatibility | 18 | 15 | 2 | 0 | 1 |
| postings-page | 14 | 14 | 0 | 0 | 0 |
| **Total** | **175** | **157** | **7** | **2 scenarios (3 rows)** | **9** |

### job-criteria-settings.feature

| Scenario | Test (file: name) | Status |
|---|---|---|
| Section between Work authorization and Contact | S "@ac-1.1 sits after Location and work authorization…"; real-stack UI | Pass |
| Three fields, one Save changes | S "@ac-1.1 holds the three fields and exactly one Save changes action" | Pass |
| Candidate saves new Job criteria | S "@ac-1.1 @ac-1.2 saves new criteria with the CSRF token, toasts Saved. and shows them after reload"; J "saves new criteria with the CSRF token and reads them back" | Pass |
| Saving does not save or reset another section | S "…leaves unsaved Contact edits on screen…"; J "saving Job criteria does not touch another section" | Pass |
| Save sent with CSRF token | S same save test (header equals token); J CSRF outline | Pass |
| Migrated installation shows defaults | S "@ac-1.2 a migrated installation shows 70…"; J "@ac-1.2 a migrated installation reads 70…" | Pass |
| Section loads stored values | S "@ac-1.2 loads the stored values in their saved order"; J "loads stored values 65…" | Pass |
| Remove an entry and save | S "@ac-3.1 removes an entry and saves the rest"; J "removing an entry and saving stores the rest" | Pass |
| Failed save (4xx, no field) shows API error, keeps input | S "a 4xx refusal that maps to no field shows the API message verbatim…" | Pass |
| 500 shows the retry line, not the server message | S "a 500 with a message shows the retry line, never the server message…" | Pass |
| Network failure shows the retry line | S "a save that never reaches the server shows the retry line…" | Pass |
| Failed save changes no stored value and no status | J "a failure during re-decision leaves the old criteria, version and every status"; S 500 test (fake state) | Pass |
| Outline: Match field refuses 15 inputs | S "refuses %j on Save, focuses the field and sends nothing" (all 15 rows) | Pass |
| Only spaces refused | S same outline, row `"   "` | Pass |
| Outline: API refuses non-number Match (11 rows), status unchanged | J "refuses the minimum core Match %s with a field error, changing nothing" (11); C "refuses the Match value"; real-stack 4 rows | Pass |
| Outline: API accepts 70, 70.0, 1, 100, 100.0 | J "accepts the JSON text %s and stores %i" (5); real-stack 100.0 | Pass |
| Outline: disallowed characters (6) | S "refuses %j in %s with the characters error, keeping the text" | Pass |
| Outline: empty entry (4) | S "refuses the empty entry %j in %s" | Pass |
| Outline: API list limits (6) | J "refuses %s with a field error on that list" (6) | Pass |
| API accepts no version precondition | J "@ac-1.4 refuses a baseVersion field with no field-level error" | Pass |
| Outline: Match accepts 1, 2, 70, 99, 100 | S "accepts %j and stores %i" (5 rows); J 1/70/100 | Pass |
| Outline: trims whitespace (5) | S same outline, the trimmed rows | Pass |
| Outline: 0 and 101 refused | S "refuses %j…" rows 0, 101 | Pass |
| Outline: allowed character classes (8) | S "accepts %j in %s and stores it"; J "accepts the technology/framework %j" | Pass |
| 40 characters accepted | S "accepts exactly 40 characters and refuses 41" | Pass |
| 41 characters refused | S same | Pass |
| Measured after trimming | S "measures an entry after trimming…"; J same | Pass |
| Outline: up to 20 entries | S "%s holds up to 20 entries" | Pass |
| Outline: 21st refused | S "%s refuses a 21st entry" | Pass |
| Each list has its own limit | S "each list has its own 20-entry limit"; J "each list holds 20 entries on its own" | Pass |
| Outline: normalised duplicates refused (21) | S "with %s %j, refuses %s %j as Already in your list." (21) | Pass |
| Outline: look-alikes not duplicates (6) | S "with %s %j, accepts the look-alike %j and saves it" (6) | Pass |
| Outline: API refuses duplicates with list and position (7), not re-decided | J "refuses frameworks %j and technologies %j at %s position %i…" (asserts criteria_version unchanged) | Pass |
| API never removes a duplicate silently | J "never removes a duplicate silently" | Pass |
| API accepts look-alikes | J "accepts entries that only look alike" | Pass |
| Saving the same criteria twice | S "saving unchanged criteria twice shows Saved. after each save"; J "saving the same criteria twice gives the same result and statuses" | Pass |
| Both lists saved empty | S "@ac-3.1 @ac-3.6 both lists can be saved empty"; J same | Pass |
| Visitor not signed in cannot open the section | SF "sends an unauthenticated visit to sign-in…" (uses `/dashboard`, not `/settings`); J 401 with no body values | Weak (QA-07) |
| Reading without a session | J "reading without a session is refused with no values"; real stack | Pass |
| Saving without a session | J "saving without a session is refused and nothing changes"; real stack | Pass |
| Outline: CSRF refusals (3) | J "a save with %s is refused and no posting changes" (3); real stack | Pass |
| Save after session ended → sign-in | S "a save after the session ended goes to sign-in…"; J "…14-day idle expiry…"; real stack | Pass |
| Every field labelled and keyboard operable | S "every field is named by its visible label and focus moves…", "adds with Enter in each list and saves using only the keyboard" | Weak (QA-04) |
| Remove an entry with the keyboard | S "removes an entry from the keyboard and keeps focus inside the Frameworks field" | Pass |
| Validation error linked to its field | S "@ac-1.5 links the error to the field, marks it invalid…" | Pass |
| @manual Screen reader announces the error | S "the entry error is announced as an alert…" (proxy only) | Pending manual |
| Two tabs, last save wins | J "two tabs: the last successful save wins…" | Pass |
| @manual Two saves at the same moment | J "two saves at the same moment…" (proxy); real-stack parallel PUTs | Pending manual |

### criteria-decision.feature

| Scenario | Test | Status |
|---|---|---|
| Saved 60 is the threshold | E "60 ranks 6 of 10"; R row 60/6/10 | Pass |
| Higher minimum skips; line | E "80 skips 7 of 10 with the numbered line fields"; SL line; P detail line | Pass |
| No backend default overrides 90; records 90 | E "no backend default overrides 90; the decision records threshold 90" | Pass |
| Model output cannot lower the minimum | E "a model claim of a lower threshold changes nothing" (threshold 0.700) | Pass |
| Posting text cannot change the minimum | E "posting text cannot change the minimum" | Pass |
| Outline: covered ÷ total ≥ minimum, no rounding (14) | R "minimum %i with core Match %i of %i is %s" (all 14); E 8 rows through the evaluator | Pass |
| Outline: weak line rounded down (6) | SL "weak_core_match at minimum %i…" (all 6); E/J contract fields | Pass |
| Uncovered prerequisite skips first at 100% and min 1 | E "an uncovered mandatory prerequisite wins at minimum 1…"; JP line | Pass |
| No core responsibilities keeps its reason | E "no core responsibilities keeps its own reason…"; JP line | Pass |
| Listed framework ranks | R "ranks a posting that mentions a listed framework"; E "a mentioned framework ranks…" | Pass |
| Any one entry from either list | R "needs any one entry from either list" | Pass |
| Outline: Frameworks and Technologies alike | R "%s behave the same in matching" | Pass |
| No listed entry → technology_mismatch; line | R "skips a posting that mentions no listed entry"; E; SL tech line | Pass |
| Outline: alias matching (29) | R "entry %j matches the posting technology %j" (29); N | Pass |
| Outline: look-alikes do not match (12) | R "entry %j does not match %j" (12) | Pass |
| Violated rule excludes first; line | E "a violated Eligibility rule excludes before any criteria"; JP line | Pass |
| Weak Match stored when both fail; line | E "weak core Match is stored when both criteria fail"; R; SL row 50/70 via the 60% row pattern | Pass |
| Prerequisite stored over technology fail | E "an uncovered mandatory prerequisite wins…, and over a technology mismatch" | Pass |
| No core stored over technology fail | E "no core responsibilities keeps its own reason… with a technology mismatch" | Pass |
| Empty lists: PHP ranked | E "with both lists empty a PHP posting and a zero-technology posting are ranked"; R | Pass |
| Empty lists: zero technologies ranked | E same | Pass |
| Empty lists: not-checked label hidden everywhere | J "with both lists empty the not-checked flag is false everywhere"; P "@ac-3.6 the not-checked label is absent…", "@ac-3.6 no technology data with the criterion off…" | Pass |
| Empty lists: detail lists technologies without marks | J "the detail lists technologies with quotes; inCriteria…"; P "@ac-3.6 @ac-4.4 with both lists empty…" | Pass |
| Criterion on, zero technologies → mismatch | E "with the criterion on, zero verified technologies counts as mentioning none" | Pass |
| Outline: every evaluation path (4) | E "the discovery evaluation", "a pasted link", "a pasted link during a global pause". Row 4 "pre-submission re-check of a queued Application": **no test, no code path**. | Gap, row 4 (QA-01) |
| Save during evaluation decides verdict | E "a save of 80 during the model call decides the posting…" | Pass |
| Save + in-flight evaluation → version 5 | E same (criteria_version 5, threshold 0.800) | Pass |
| Superseded verdict re-decided, one model call | E "a save that commits while the verdict transaction waits on the lock still wins" (asserts 1 request) | Pass |
| Save during evaluation can rank | E "a save of 70 during an evaluation started at 80 ranks the posting" | Pass |
| Technology list saved during evaluation | E "a technology list saved during an evaluation decides it" | Pass |
| @manual Real overlap with a discovery run | — | Pending manual |
| Records threshold and normalised entries | E "@ac-5.7 the decision records threshold 75, normalised entries and the criteria version"; R canonicalEntries | Pass |
| Records criteria version | E same (version 6 → save → 7) | Pass |
| Every save increments the version | J "every successful save increments the version, including an identical one…" | Pass |
| Refused save keeps the version | J same | Pass |
| Match evidence threshold keeps its meaning | J "the detail Match carries the threshold the stored decision used"; E thresholdPercent | Pass |
| Daily summary lists technology_mismatch | Nt "lists technology_mismatch skips with the dashboard line…" | Pass |
| Daily summary keeps "weak core Match" | Nt same (`not.toContain("is below your")`) | Pass |

### technology-extraction.feature

| Scenario | Test | Status |
|---|---|---|
| Technologies from the single call | E "one model call returns the technologies, verified with their quotes…"; X | Pass |
| Canonical name via alias | X "accepts the canonical name when the alias table maps it" | Pass |
| Verbatim name kept | X "keeps a verbatim name such as Phoenix" | Pass |
| Quote normalisation | X "matches quotes with the same normalisation as other quotes" | Pass |
| Detail lists technologies with quotes | P "@ac-4.4 lists each verified technology with its quote…" (blockquote); J detail | Pass |
| Matching technology marked | P "@ac-4.4 marks a technology in the criteria…"; J inCriteria | Pass |
| Outline: evaluated again gets technology data (2) | Row 1: E "a posting evaluated before this epic gets technology data when evaluated again, with one call" seeds a never-evaluated `waiting_to_be_checked` posting, not a re-fetched pasted link. Row 2 (pre-submission): no test, no code path. | Weak row 1 (QA-03); Gap row 2 (QA-01) |
| Evaluated again → rule applies, queued Application dropped | Partial: E (re-evaluation → mismatch) plus Sub "a queued posting that has since been excluded… is dropped". No re-check is triggered by submission. | Gap (QA-01) |
| Quote not in posting dropped | X "drops a technology whose quote is not in the posting" | Pass |
| Outline: name not used dropped (6) | X "drops %j when the model returns %j" (6) | Pass |
| Lists never sent to the model | E "…the prompt never names the Candidate's lists" | Pass |
| Same extraction whatever the lists | E "the same response gives the same technologies whatever the Candidate's lists" | Pass |
| Failed posting without text unchanged | E "@ac-4.7 an evaluation-failed posting with no text is not changed by a save"; M snapshot row | Pass |
| Outline: omitted or non-array field → not checked (5) | E "technologies %s: the evaluation succeeds, ranked, not checked" (5, asserts 1 request and `technologiesNotChecked`); X | Pass |
| Malformed field doesn't hide weak Match | E "a malformed technologies field doesn't hide a failing Match verdict" | Pass |
| Malformed field, criterion off, no label | E "a malformed field with the criterion off: ranked, no not-checked flag" | Pass |
| Valid empty array = zero technologies | X "a valid empty array…"; E zero-technology mismatch | Pass |
| All items dropped = zero technologies | E "an array whose items all fail verification…"; X | Pass |
| Outline: first 40 kept (5) | X "posting names %i, model returns %i passing items…" (5) | Pass |
| Dropped items don't count to 40 | X "dropped items do not count toward the 40 kept" | Pass |
| Matching technology beyond the 40th discarded | E "a matching technology past the 40th passing item is discarded and the posting skips"; X | Pass |
| Outline: name 1–60 characters (3) | X "a name of %j is %s alone, and Vue is still kept" | Pass |
| Outline: malformed item dropped alone (7) | X "drops the malformed item %j alone" (7) | Pass |
| Dropped items no effect on verdicts | E "dropped items have no effect on other verdicts" | Pass |
| Evaluated after with none → empty list | E zero-technology case; J "a posting with an empty technology list is technology data…"; P "@ac-4.5 an empty list…" | Pass |
| Evaluated before → not checked | P "@ac-4.5 a posting evaluated before this epic shows Technologies not checked…"; J | Pass |
| Criterion on, no data not skipped | J "a posting with no technology data stays ranked… marked not checked"; real stack | Pass |
| No data keeps other verdicts | J "…no technology data that misses the minimum is skipped…" | Pass |
| @manual AI cost within 15% | — | Pending manual |
| @manual Extraction quality bar | — | Pending manual |

### re-decision-on-save.feature

| Scenario | Test (J unless noted) | Status |
|---|---|---|
| Raising the minimum → skipped, line | "raising the minimum moves a ranked 7 of 10 posting…"; SL; real stack | Pass |
| Lowering the minimum → ranked | "lowering the minimum moves a 6 of 10 weak posting to ranked"; real stack | Pass |
| Adding technology → mismatch, line | "adding React skips a PHP/Laravel posting…"; SL; real stack | Pass |
| Adding technology keeps matching ranked | same test (ReactJS stays ranked); real stack | Pass |
| Emptying lists → ranked | "emptying both lists moves technology_mismatch postings back to ranked"; real stack | Pass |
| Mismatch → weak when minimum rises | "a technology_mismatch posting becomes weak_core_match…" | Pass |
| Weak → mismatch when minimum drops | "a weak_core_match posting becomes technology_mismatch…" | Pass |
| No AI call, fetch or spend | "makes no model call, no fetch and records no spend" | Pass |
| Uses the stored Career Profile version | "uses the stored evidence's counts, not a later Career Profile" | Pass |
| Postings reflects on next load | "the Postings page reflects the save on its next load"; S "invalidates the postings queries after a save…" | Pass |
| Records threshold and normalised entries | "stamps threshold, normalised entries and the new version…" | Pass |
| Records the new criteria version | same (version 4 → 5) | Pass |
| Outline: outside steps 4 and 5 unchanged (8) | "a %s posting with reason %s keeps its status and reason" (8) | Pass |
| Excluded meeting every criterion stays excluded | "an excluded posting meeting every criterion stays excluded with its rule" | Pass |
| No Match evidence → not re-decided | "a skipped posting without Match evidence is not re-decided" | Pass |
| Queued Application dropped before submission | J posting → skipped, Application row unchanged; Sub drop test uses `excluded`, not `skipped`. `submission.service.ts:160` checks `status !== "ranked"`. | Pass (code-read for skipped) |
| Never edits an Application | "re-decision never edits an Application in state %s" | Pass |
| Outline: states unaffected (5) | same outline: queued, confirmed, uncertain, manual, null. "Blocked Application" and "Activation Gate sample" are not seeded. | Weak (QA-06) |
| Newly ranked follows normal flow and cap | No EPIC-0004 test; relies on EPIC-0001 cap tests in Sub | Weak (QA-06) |
| Failure during re-decision leaves old state | J "a failure during re-decision leaves the old criteria, version and every status". UI shows the retry line, not "the error returned by the API" (see QA-02). | Pass (API); Gherkin conflict QA-02 |
| @manual 5,000 postings p95 under 5 s on VPS | J proxy "a save re-decides 5,000 postings… under 5 seconds" (160 ms laptop) | Pending manual |
| Identical save leaves statuses | "a save with exactly the stored criteria leaves every status unchanged" | Pass |
| Save with no postings | "a save with no stored postings succeeds"; S save test (toast) | Pass |
| Two saves in sequence | "two tabs: the last successful save wins…" (threshold 0.600) | Pass |
| @manual Overlapping saves never mix | J proxy "two saves at the same moment…"; real-stack parallel PUT | Pending manual |
| Discovery run during save | E "re-decision-on-save: a stored posting and an in-flight one both end decided by the saved 80" | Pass |
| @manual No overwrite under real load | — | Pending manual |

### migration-and-compatibility.feature

| Scenario | Test (M unless noted) | Status |
|---|---|---|
| Copies 0.700 as 70 with empty lists | "@ac-7.1 copies 0.700 as 70 with empty lists and logs zero changes"; real-stack migrate CLI log | Pass |
| Snapshot statuses identical | "@ac-7.1 every status and skip reason in a production-shaped snapshot is identical…" (a synthetic snapshot, not real production data) | Pass |
| Weak-Match reason line after migration | M evidence counts kept; SL row 6/10/70 | Pass |
| Pre-migration postings have no technology data | "@ac-7.1 @ac-4.5 existing postings have no technology data…" | Pass |
| Migration makes no AI call or fetch (200 postings) | Structural only: 0011 imports only `kysely` (verified) | Weak (QA-05) |
| Idempotent | "is idempotent: running the migrator again keeps saved criteria" | Pass |
| Outline: whole-percent (4) | "a stored %s migrates to %i and the log records both" | Pass |
| Outline: rounding and clamping (11) | same outline (11 rows, log asserted) | Pass |
| No stored threshold → 70 | "@ac-7.4 with no stored threshold it uses 70 with empty lists" | Pass |
| 0.655 re-decides 21/32, line, logs 1 | "…0.655 re-decides 21 of 32 to weak_core_match…"; SL row 21/32/66 | Pass |
| Re-decision leaves outside step 4 unchanged | same test (pied, mobile) | Pass |
| Migration re-decision makes no AI call or spend | Structural only | Weak (QA-05) |
| Whole percent logs 0 changes (200 postings) | first M test (200 postings, `changedPostings: 0`) | Pass |
| Failure rolls back the whole migration | "@ac-7.4 a failure during the re-decision rolls back the whole migration" | Pass |
| Old setting no longer moves the line | E "@ac-7.2 writing evaluation_setting.match_threshold = 0.500 directly moves nothing" | Pass |
| Only 0011 reads the column | "no source file except migrations 0004… and 0011… names the column"; "keeps the column…"; typecheck | Pass |
| UI never says Filters | S "Settings has no Filters wording"; P "@ac-6.1 keeps exactly the tabs…" | Pass |
| @manual Storage reviewable for EPIC-0002 | — | Pending manual |

### postings-page.feature

| Scenario | Test | Status |
|---|---|---|
| Exactly three tabs | P "@ac-6.1 keeps exactly the tabs Ranked, Skipped and excluded, All…" | Pass |
| No filter, threshold or technology controls | P same (no searchbox, combobox, slider or spinbutton; no "filters") | Pass |
| Each tab lists by status | P "@ac-6.2 each tab lists the postings with the matching status"; J "tabs list postings by status…" | Pass |
| Outline: skip reason lines (2) | P "@ac-6.2 @ac-2.6 @ac-5.2 %s at %s skipped as %s shows its reason line"; real-stack UI | Pass |
| Not-checked posting in Ranked | P "@ac-6.4 @ac-4.5 a ranked posting with no technology data shows Technologies not checked…"; J; real-stack UI | Pass |
| No data, below minimum → Skipped line 80/90 | P outline row 3; J "…misses the minimum is skipped with the numbered line" | Pass |
| Ranked names the criteria when empty | P "@ac-6.3 Ranked names the Job criteria…" | Pass |
| Link opens the section | P same (path, region id, title, heading focus) | Pass |
| Outline: only when all three hold (9) | J "minimum %i, frameworks %j, skips %j gives %s" (9); P rendering on flag true/false | Pass |
| Technologies alone differ from defaults | J "technologies alone make the criteria differ from the defaults" | Pass |
| New installation first-run state | P "@ac-6.3 a new installation with no postings keeps the first-run empty state"; J flag false | Pass |
| Ranked posting → no empty state | P "@ac-6.3 a ranked posting means no empty state…"; J | Pass |
| Skipped tab lists criteria skips when Ranked empty | P "@ac-6.2 lists both weak-Match skips…" | Pass |
| Visitor cannot open Postings | J "an unauthenticated visitor gets no posting data"; SF route guard | Pass |

## Findings

FINDING: QA-01 | spec | backend | AC 4.6, AC 5.6; criteria-decision.feature "Every kind of new evaluation uses the Job criteria current…" row 4; technology-extraction.feature "A posting evaluated again later…" row 2 and "A posting evaluated again then follows the rule for evaluated postings" | expected: a queued Application's posting is re-evaluated before submission through the single model call, gets technology data, and is decided with the current criteria (PRD cites EPIC-0001 AC 6.2) | actual: no pre-submission re-evaluation exists. `SubmissionService.submit` only drops a queued automatic Application whose posting is not `ranked` (`submission.service.ts:160`). These 3 scenario rows have no test and cannot have one. backend-spec.r1 Deviation 2 records this and declines to add a paid re-evaluation as new scope. | evidence: E has no such test; `grep pre-submission` finds no code path; backend-spec.r1.md lines 266, 280, 353. **Route: requirement conflict to PM and Gherkin.** Either remove or reword the rows to match the existing status check, or approve the new re-evaluation behaviour as scope. Severity: medium. This blocks a coverage PASS.

FINDING: QA-02 | gherkin | frontend | re-decision-on-save.feature "A failure during re-decision leaves the old criteria and every old status", Then "the save shows the error returned by the API" | expected (job-criteria-settings.feature r4 and design-spec.r1 J2 step 4): a 500 shows "Couldn't save your job criteria. Nothing changed. Try again.", not the server message | actual: the re-decision failure returns 500 `internal_error` "Something went wrong.". The UI correctly shows the retry line, so the re-decision feature's Then step contradicts the r4 settings scenario. | evidence: J atomic-save test (500 body); S "a 500 with a message shows the retry line, never the server message…". Route: Gherkin owner, to align re-decision-on-save.feature with r4. Severity: low. No code change.

FINDING: QA-03 | test | backend | AC 4.6; technology-extraction.feature "A posting evaluated again later gets technology data…" row "a re-fetched pasted link" | expected: a posting already evaluated before the epic (stored evidence, `technologies` null) is re-fetched as a pasted link, evaluated once, gains technology data, and the not-checked label goes | actual: E "a posting evaluated before this epic gets technology data when evaluated again, with one call" seeds a never-evaluated `waiting_to_be_checked` posting and calls the evaluator directly. The re-fetch path for an existing pasted posting is not exercised. | evidence: criteria-evaluation.int-spec.ts:426–436. Route: Backend test owner. Severity: low.

FINDING: QA-04 | test | frontend | AC 1.5; "Every Job criteria field is labelled and keyboard operable" | expected: focus order Minimum core Match → Frameworks → Technologies → Save changes, with each field's name equal to its label | actual: the tab-order assertion uses `expect.any(String)` at the Frameworks and Technologies input positions, so a wrong control there would pass. The names are checked separately with `toHaveAccessibleName`. | evidence: job-criteria-settings.test.tsx:611. Route: Frontend test owner. Severity: low.

FINDING: QA-05 | test | backend | AC 7.1, 7.4; migration "The migration makes no AI call and no network fetch", "The migration's re-decision makes no AI call" | expected: an assertion that no `ai_call` or `spend_entry` row is written and no outbound request is made during 0011 | actual: covered only structurally. 0011 is raw SQL importing only `kysely`, which QA verified, and no M test asserts AI-call, spend or outbound counts. | evidence: job-criteria-migration.int-spec.ts (no such assertion); `0011-job-criteria.ts` imports. Route: Backend test owner. Severity: low.

FINDING: QA-06 | test | backend | AC 5.8; re-decision-on-save.feature "Applications past the queue and samples under review are unaffected" rows Blocked Application and Activation Gate sample; "A posting that becomes ranked follows the normal flow and daily cap" | expected: each listed state seeded and unchanged after a save; a newly ranked posting is not submitted past the cap | actual: the J outline seeds `submission_state` queued, confirmed, uncertain, manual and null, but not a blocked Application or a shown Activation Gate sample. No EPIC-0004 test covers the cap case. Risk is low, because the re-decision SQL never touches `application` and the J test compares whole rows. | evidence: job-criteria.int-spec.ts:588–595; job-criteria.repository.ts:45. Route: Backend test owner. Severity: low.

FINDING: QA-07 | test | frontend | AC 1.1; "A visitor who is not signed in cannot open the Job criteria section" | expected: opening `/settings#job-criteria` without a session shows the sign-in page | actual: only the generic route-guard test runs, on `/dashboard`. No test opens `/settings`. The API side (401, no values) is covered. | evidence: session-flow.test.tsx:29. Route: Frontend test owner. Severity: low.

No product-code defect was found. The verifier found no `BLOCKER[backend-engineer]` or `BLOCKER[frontend-engineer]` against the implementation.

## Blockers and repair handoff

- `BLOCKER[product-manager]` QA-01: requirement conflict on the pre-submission re-check (AC 4.6, AC 5.6). The Gherkin owner must update the three rows after the PM decides. This is a decision, not a code repair. Classification: requirement conflict. Route: triage, then PM and Gherkin, through the controller.
- QA-02 to QA-07 are non-blocking test and Gherkin quality items. Route: the test owners and the Gherkin owner, at the controller's discretion.
- Pending manual (named human required):
  - screen-reader announcement
  - simultaneous saves
  - real discovery-run overlap
  - real-load no-overwrite
  - overlapping saves
  - 5,000-posting p95 on the VPS
  - AI cost within 15%
  - extraction quality bar (30 labelled postings)
  - Architect and EPIC-0002 PM storage review

## Edge cases and adversarial scenarios

- A `PUT` body with duplicate JSON keys, for example `{"minCoreMatchPercent":70,"minCoreMatchPercent":101}`, gets last-wins JSON parsing. This was not tested.
- Unicode letters are accepted, for example "Реакт" (frontend Deviation 1). Homoglyph look-alikes, such as Cyrillic "Rеact", are not normalised to the alias table and count as distinct entries.
- The session CSRF token is never rotated. A tab open for 13 days and 23 hours still saves.
- Every save rewrites every ranked or skipped `match_evidence` row (stamp amplification). This is fine at 5,000 postings but grows linearly.
- When the real provider rejects the tolerant `technologies` schema, every evaluation could fail rather than degrade. This was not verified against Anthropic.
- "ReactJS-based" does not yield React, because names are not split on `-`. This lowers recall for the technology criterion.

## Risk areas

- **Real Anthropic acceptance of the `technologies` schema** (`anyOf` with null items). It is verified only against the fake.
- **The verdict lock (`FOR SHARE`) under the worker's concurrency.** It is tested with one held evaluation, not a 30-posting run (pending manual).
- **Web page-test timing.** At high host load, 427 tests timed out. `job-criteria-settings.test.tsx` takes 22.6 s even when idle.
- **Rollback.** A pure image rollback is refused. The documented `kysely_migration` delete is tested, but it is an operator step.
- **Status gates.** `technology_mismatch` keeps verdict `strong`. Every gate that should exclude such postings must check `status = 'ranked'`, not the verdict.

## Coverage gaps

The 9 @manual scenarios above need a named executor and candidate-bound evidence. Google sign-in and the full worker or discovery path need a deployed environment with real credentials.

## Regression safety net

- `GET /v1/candidate-settings/job-criteria` returns 200 for the Candidate and 401 without a session.
- `PUT` without CSRF returns 403 and stores nothing.
- `PUT` 80 moves a 7/10 ranked posting to `skipped/weak_core_match`. `PUT` 70 restores it.
- Migration 0011 logs `changedPostings: 0` on a whole-percent threshold.
- The Settings section renders between Location and Contact. The Postings Skipped tab shows the numbered weak line.

## Definition of done (current state)

The required automated checks pass on candidate revision 2. Verification is **not complete**, for two reasons:

- QA-01, a requirement conflict, is unresolved.
- 9 @manual scenarios are pending.

QA verification does not authorize merge or deployment.

## TL;DR for downstream agents

**Candidate:** revision 2, sha256 `4b12e913…d07a`, unchanged during QA.

**Checks run on it:**
- contracts: 247 passed
- API typecheck: clean
- API unit: 2434 passed
- API integration (Docker): 815 passed
- web: 848 passed (on rerun; the first run timed out under host load)
- web typecheck: clean
- lint: 3/3, forced uncached

**Real stack:** the built API ran on a fresh Postgres migrated by the real CLI.
- 42/42 HTTP checks passed: GET/PUT, CSRF, every `fieldErrors` shape, re-decision of statuses, concurrency and session expiry.
- A browser pass through Vite to that API matched the copy and behaviour.
- Google OIDC and the Anthropic evaluation path were not exercised for real.

**Supersession:** EPIC-0001 threshold tests were correctly updated, and no assertion was weakened.

**Blocking:** QA-01. AC 4.6 and AC 5.6 describe a pre-submission re-evaluation that does not exist, so it routes to PM and Gherkin. Six low test and Gherkin items (QA-02 to QA-07) and 9 @manual checks remain.

**Next route:** controller → triage for QA-01. Security and a fresh independent code review can proceed on this candidate. They do not wait for the manual checks.
