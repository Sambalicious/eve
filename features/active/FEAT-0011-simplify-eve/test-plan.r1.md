# EPIC-0011 QA gate (step 6a), r1

Gate session: QA gate, separate from the [5e] test author. No product code was edited. Test fixes are on branch `epic-0011/qa-gate` (worktree `job-assistant-worktrees/epic-0011-qagate`).

Verdict: **NOT VERIFIED.** Two product defects on EPIC-0011 scenarios (NAV:89, ADV:141), the copy audit still finds three unused retired strings, `check:budget` fails on the Home chunk, and 110 legacy e2e journeys from EPIC-0007/0008/0009 no longer match the Find jobs screen after FE repair wave 1. Those 110 need a re-baseline by the test owner and a decision from the Gherkin owner on which older scenarios the one-step confirm replaces.

## Candidates and runs

| Run | Code under test | Result |
|---|---|---|
| R1 (11:09 to 12:42 UTC) | `06986f8c` (first candidate) | e2e 579 pass / 41 fail / 5 skip. All 41 triaged: 36 test defects (fixed in `b09934ff`), 5 open |
| R1 rerun | `b09934ff` (`06986f8c` + QA gate test fixes) | e2e 617 pass / 3 fail / 5 skip |
| **R2 (15:44 to 16:58 UTC), the gate result** | `cc8fe5ff` + `8b2ddd27` (NAV:122 locator) | see below; `80166bfa` (FJ:97 heading) verified by a targeted rerun |

`cc8fe5ff` already contains `b09934ff`, repair wave 1 (`f3997e6c`), ADRs 0014/0015 and origin/main (no new migrations). `epic-0011/qa-gate` HEAD is `80166bfa`, which is `cc8fe5ff` plus two test-only commits.

## Execution evidence (R2)

All commands run from the worktree root, Node v24.22.1, pnpm 10.14.0, Docker 29.9.2 (Postgres 17 containers started by the harnesses). Logs: `scratchpad/logs/r2/` (session scratchpad).

| Check | Command | Exit | Result |
|---|---|---|---|
| Contracts build | `pnpm --filter @eve/contracts build` | 0 | pass |
| Typecheck | `pnpm typecheck` (5 packages) | 0 | pass |
| Lint | `pnpm lint` (5 packages) | 0 | pass |
| API unit | `pnpm --filter @eve/api test:unit` | 0 | 133 files, 5768/5768 |
| API integration | `pnpm --filter @eve/api test:int` | 0 | 172 files, 4870/4870 (includes all 5 `qa-epic-0011-*` specs and every existing automation suite, unedited: UPG:104) |
| Web unit | `pnpm --filter @eve/web test` | 0 | 167 files, 3262/3262 (the AC-6.6 keyboard test passed) |
| Web build | `pnpm --filter @eve/web build` (prerender, public-output) | 0 | pass |
| Bundle budget | `pnpm --filter @eve/web check:budget` | 1 | FAIL, dashboard chunk drift (below) |
| e2e unit and copy audit | `pnpm --filter @eve/e2e test` | 1 | 22/24; copy audit 2 fail (below) |
| e2e | `E2E_WEB_PORT=5301 pnpm --filter @eve/e2e e2e` | 1 | 505 pass / 115 fail / 5 skip (36.1 min) |
| e2e targeted | same with `-g "FJ:97\|B1-P02\|NAV:122"` on `80166bfa` | 0 | 3/3 |
| Contract diff | `git diff 4290a2f4 cc8fe5ff -- packages/contracts/src` | | additive only: `offer`, `advanced_locked`, new paths, `MeResponse` and list-row keys. Removed lines are the two schemas redefined in place and test expectations (ST:154, ST:159) |

The 5 skips are `wizard-step3.b1` (B1-W01 to W05), skipped on main as well.

### e2e failures in R2, by cause

| Group | Count | Classification |
|---|---|---|
| EPIC-0011 journeys (`*.e11.spec.ts`, 116 tests) | 3 | NAV:88 and ADV:141 are product defects. FJ:97 was a test defect: a duplicate heading match after repair wave 1, fixed in `80166bfa`, passes |
| Legacy permitted-use and Hiring feeds journeys: `hiring-alert-feeds.phase3` 32, `stack-feeds-per-user.epic8` 44, `hiring-posts.phase3` 19, `hiring-view-help.epic9` 6, `outbound-and-separation.phase3` 5, `help-accessibility.epic9` 3, `outbound-and-separation.epic9` 1, `hiring-view.phase2` 1 | 111 | Test defect from an approved product change (TD-RW1, below). All of these passed on `b09934ff` |
| `job-postings-four-tabs.b1` B1-P02 | 1 | Flaky: the page was still "Loading…" at the assertion, and the test passes on rerun. Passed in R1 too |

TD-RW1: repair wave 1 (`f3997e6c`) replaced each section's "Record permitted use" panel with one "Confirm you may use these feeds" step at the top of Set up alerts. Its "I confirm" button records every list that still lacks a record. The wave also changed deck strings that these suites assert exactly ("Hiring Alert feeds" became "Hiring alert feeds", "Permitted use recorded {date}" became "Confirmed on {date}", "Go to Hiring alert feeds", the posts empty states, and the dialog title). The page objects (`support/hiring-phase3-page.ts`, `support/stack-feed-page.ts`) wait for the old Record or Update button, so most tests fail in setup. Some old scenarios can no longer be exercised through the UI at all, because one confirm now records both lists. Examples: HAF-06 and E8-06 ("record one list, the other is unchanged") and HAF-01 to HAF-03 (the per-section panel text). This is not a backend change: the same suites passed on `b09934ff`, and the API suites for both lists pass in R2.

## R1 triage (on `06986f8c`), fixed in `b09934ff`

These were test defects: each assertion contradicted the approved Gherkin, the design spec, or behaviour that main already had. No oracle was weakened: each change keeps the Gherkin assertion and fixes the mechanics.

- The sidebar has no `navigation` landmark (shared `Sidebar`, the same as on main). The journeys now locate the item area by `[data-sidebar="content"]` (`SIDEBAR_NAV`). This affected 19 tests across 6 files.
- Find jobs has no tabs, so the stale `view=hiring` assertions became a pathname check (HSL-12, HH9-14). "Set up alerts" collapses on reload, so the test reopens it (HAF-06, E8-06). HH9-12 opens Set up alerts before checking `#hiring-alert-feeds`. E8-22 counts the Record control within Alert feeds.
- Board: with no Applications the page shows one empty state (BRD:47 allows this), so BRD:17, BRD:27 and M6 seed one Application. Column names read "Draft, 1 application". The delete toolbar appears after a row is selected (unchanged from main). NAV:122 uses the multi-kind button.
- Home paste box: FD Background needs an approved AI provider. The new `approveAiProvider()` / `clearAiApproval()` fixture is used by FD:16, FD:137 and PD:44 and cleared afterwards, so ONB:24 still sees no approval. FD:137 now uses the stubbed ATS fixture URL; the `e11` URL had no stub answer, so the job was saved hidden.
- Fixtures: sent submissions (`submitting`, `confirmed`, `uncertain`) now get `submit_clicked_at`, which production always sets; without it the Unsure sends card threw "Invalid time value". Sample Needs-you rows need a pending Activation Gate (the rule is unchanged from main).
- UPG:122: the 404 regex matched Find jobs' intro ("can't find LinkedIn posts"). It is now `/^Page Not Found$/`, and `/activation/abc123` checks the main area. The Activation list action is the "Review sample" link. NAV:88 opens the account menu by the footer button. FJ:35 opens Set up alerts. M1 waits for the nav before counting.
- Copy audit (ST:214): added the listed strings ST:214 allows (Advanced-only automation copy that ONB:150 and UPG:104 keep unchanged, the minimal-record history label, the out-of-scope landing page, the Settings role-family tier "Excluded") and excluded `shared/testing`. Any string not on the list still fails.

## Gherkin coverage

Status key: **E2E** = Playwright on the real stack passed in R2 (or in a targeted R2 rerun). **API** = real-service integration passed in R2. **Unit** = FE component test with MSW (mocked network; passed in R2, not independent real-stack evidence). **Exist** = an existing suite rerun unedited and passing. **FAIL** = failing on the candidate. **Blocked** = its e2e evidence is in the TD-RW1 group. **Not covered** = no test asserts it. **Manual** = needs a named human.

### navigation.r1.feature (NAV)

| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 24 | Advanced off: exactly six items | E2E | NAV:24, M1 (6) |
| 33 | Advanced on: six plus the group | E2E | NAV:33, M1 (6 + 5) |
| 42 | Each Automatic applying item opens its page | E2E | NAV:33 |
| 55 | Pause and cost opens Monthly cost and pause | E2E | find-upgrade "Pause and cost shows…" |
| 62 | Each default item opens its page | E2E | NAV:98 default items |
| 77 | Documents, Job Sources, Stack posts, Existing applications leave the nav | E2E | NAV:77 x2 |
| 89 | Data and privacy in the account menu and in Settings | **FAIL** | NAV:88: the account menu holds only Sign out (BLOCKER F-01) |
| 98 | Needs you with Advanced off (Blocked, Uncertain, sample) | E2E | NAV:98 x3. The same-company held row is Unit only (NAV:95) |
| 114 | Needs you counts every kind and links to each page | E2E | NAV:122 (count 3, rows to /blocked, /uncertain, /activation) |
| 122 | Needs you absent when nothing needs the user | E2E | NAV:122 first half |
| 129 | Needs you disappears once the last item is resolved | Not covered | NAV:129 tests a plain Draft instead. Gap for the test owner |
| 139 | Hidden items never before the flag is read | E2E | NAV:139 |
| 147 | Advanced-on renders the group once read, no flash | E2E | NAV:147 |
| 155 | Failed read falls back to the safe view | E2E | NAV:155 |
| 168 | Signed-out visitor sees no app nav | E2E | NAV:177 signed out |
| 177 | Needs you opens the real automation page | E2E | NAV:98 x3. The page also shows the hidden-route note; the Gherkin does not exclude it (Q-02) |

### advanced-switch.r1.feature (ADV)

| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 17 | Settings has the Advanced section | E2E | ADV:17 |
| 24 | Off for a new account | E2E, API | ADV:86 no row; C2 ADV:24 |
| 30 | Switch off removes controls from nav, Home, Settings | E2E | ADV:32 |
| 48 | Discovery never hidden | E2E | FJ:12, ADV:48 |
| 61 | Turning on shows everything | E2E | ADV:61 |
| 67 | Turning off hides them | E2E | ADV:61 |
| 73 | Visibility only | API | C2 ADV:72 table digests |
| 79 | Locked on while automatic is on | E2E, API | ADV:194; C2 lock race |
| 86 | Unlocks when automatic is off | E2E, API | ADV:86/UPG:66; C2 |
| 93 | Non-Operator with automatic on stays locked | API | C2 ADV:93 |
| 101 | Operator turns Advanced on then automatic: stays locked | API | C2 ADV:86/93 |
| 106, 113, 119 | 409 advanced_locked, 200 off, idempotent true | API | C2 ADV:106/113/119 |
| 125 | Hidden route loads with note and Turn on Advanced (5 routes) | E2E | ADV:125 x5 |
| 141 | Turn on Advanced from a hidden route reveals the page | **FAIL** | ADV:141 (BLOCKER F-02 / Q-01) |
| 148 | Email link to Blocked works with Advanced off | E2E | ADV:148 |
| 154 | Flag stored per user on the server | E2E, API | ADV:154; C2 first write |
| 160 | Only the session Candidate; extra key 400 | API | C2 ADV:160 x6 |
| 168 | Signed out 401, CSRF 403 | API | C2 ADV:173 |
| 173 | Failed save keeps the old state | E2E | ADV:162 |
| 180 | Needs you with the switch off | E2E | NAV:98 |
| 194 | Automatic with Advanced on behaves as before | E2E, API, Exist | ADV:194, UPG:92; full api int |

### status-words.r1.feature (ST)

| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 15 | Each posting state maps to one word | Unit, E2E partial | FE posting tests; M5 rendered Jobs words; B1-P suites |
| 38 | Waiting posting shows a reason line | Unit | FD:AC-1.6a; CTJ-24 shows "Checking" |
| 43 | Only five posting words | **FAIL** (low) | copy audit: unused `jobPostingCopy.status.skipped/excluded` (F-03) |
| 48 | Couldn't check offers Check again | Unit | FD:AC-1.2 |
| 53 | Reason line keeps detail, no Skipped/Excluded | Unit | posting detail tests. No e2e |
| 59 | Manual Application badge removed | Unit | repair wave 1 "Jobs help line" |
| 65 | Rule result labels unchanged | Not covered | |
| 72 | Each application maps to one column word | E2E | BRD:53 placement x12 |
| 101, 112, 124, 129, 134 | Sub-states as reason lines, flags as lines, Override hidden, employer request, newest Outcome | E2E, Unit | BRD:53 rows; board unit AC-6.2. Override line Advanced-off: Unit only |
| 139 | Advanced off never shows Sending or Needs you | E2E | BRD:27 Advanced off |
| 154 | No API rename | Static | contract diff |
| 159 | Only enum change is offer | API | C1 ST:158 |
| 166 | Tabs renamed | Not run this round | known FE lead (stale tab-name copy), held for the next wave |
| 171, 177, 183, 189, 194 | Not a match tab, hidden-count line, paging, queries, empty state | Exist, E2E | B1-P suites pass; B1-P02 flaky (passes on rerun) |
| 202 | Daily summary email uses the new posting words | Not covered | `daily-summary*` suites pass unedited, but nothing asserts "Not a match" in the email |
| 209 | Other email wording unchanged | Exist | notification suites unedited, pass |
| 214 | Copy audit lists every status string | **FAIL** (low) | F-03 |
| 220 | Word counts meet the metrics | E2E | M5, M6 (5 words) |

### applications-board.r1.feature (BRD)

| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 17, 22, 27, 41, 47 | Columns, List view, Sending/Needs you rules, safety rule, empty board | E2E | board "columns" x6 |
| 53 | Placement derives from existing data | E2E, API | placement x12; C4 |
| 76, 85 | I applied with confirm; cancel changes nothing | E2E | BRD:76, BRD:85 |
| 92, 100, 114, 121, 128, 141, 148 | manual-complete guard split | API | C3 (30 tests) |
| 155, 168, 175, 189 | Outcomes incl. offer, unknown type 400, Closed records rejection | API, E2E | C1; BRD:155, BRD:189 |
| 180, 208 | Moving back edits the placing Outcome | E2E | BRD:180, BRD:208 |
| 202 | Only the list carries board fields | API | C4 BRD:202 |
| 215 | Applied cannot go back to Draft | E2E, Unit | board moves |
| 222 | Keyboard menu | E2E | BRD:222 |
| 228 | Drag optional | E2E | BRD:232 |
| 232 | Automatic cards not movable by hand | E2E | BRD:232 |
| 244 | Actions stay on Blocked and Uncertain pages | Unit | AC-6.7 |
| 249 | Card links to detail, detail to documents | E2E | BRD:249 |
| 255 | /documents still resolves | E2E | UPG:122 |
| 260 | Failed move rolls back | E2E | BRD:148 |
| 267 | Card changed elsewhere refreshes first | E2E | BRD:218 |
| 273 | Signed-out visitor sent to sign in | Not covered | no test for /applications signed out |

### upgrade-and-compat.r1.feature (UPG)

| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 12 | Upgrade changes no stored data | API | migration 0033 table digests |
| 19, 25, 37, 43, 48 | Operator on, others off, no detection, new account off, idempotent | API | migration 0033 x5 |
| 54 | Non-Operator cannot use automation | Exist | converted-feature-guard |
| 60 | Non-Operator with a future automation item gets Needs you | Not covered | not reachable without seeding; ADV:141 shows the page errors for them (Q-01) |
| 66 | Non-Operator can turn Advanced on, locked while automatic | API | C2 UPG:53/ADV:86 |
| 75, 81, 86 | Simpler note once, dismissible, not for Advanced-on or new | E2E | UPG:60/81, UPG:86 |
| 97, 121 | Automation unchanged after upgrade | E2E, API | UPG:92/116; migration test |
| 104 | Existing automation suites pass unedited | Exist | api int 4870/4870 |
| 127 | Every existing route resolves (15) | E2E | UPG:122 x15 |
| 150 | Email links load with content | E2E | UPG:150 |
| 162 | Unknown route still not found | E2E | UPG:145 |
| 167 | Signed-out email link returns to target | E2E | UPG:167 |

### paste-front-door.feature (FD)

| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 16 | Paste control leads Home | E2E | FD:16 (with the AI approval fixture) |
| 22, 30, 37, 43 | Result word and Match, prepare unchanged, Checking, Couldn't check | Unit | FD:AC-1.2 x4 (no AI provider in the e2e stack) |
| 49 | Not a match offers prepare with one confirm | Unit | FD:AC-1.3 |
| 59 | Non-overridable exclusions offer no prepare | Exist | qa-apply-anyway api suites. No Home UI test |
| 72, 79, 85 | Recent applications, empty, Improve your results | Unit, E2E | FD:AC-1.4; ONB:84 |
| 91, 104 | Automation cards hidden or shown by Advanced | Unit, E2E | FD:AC-1.5; ADV:32, ADV:48 |
| 110, 125, 132 | Pause banner, link turns Advanced on, no pause no banner | Unit | FD:AC-1.6 x3 |
| 137 | Non-Operator's pasted job waits with a plain reason | E2E | FD:137 |
| 147 | API refuses prepare: no failing control | Unit | FD:AC-1.6a |
| 154 | Without consent or profile, one link to Upload | Unit, E2E | FD:AC-1.7; observed in R1 PD:44 failure screen |
| 166 | Signed out sent to sign in | E2E | FD:166 |

### onboarding.feature (ONB)

| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 12 | First sign-in lands on Upload | E2E | ONB:12 x2 |
| 19 | After drafting, confirmation on Upload | Unit | ONB:AC-2.1 |
| 24, 33 | Operator consent line; no AI call before approval | E2E | ONB:24 (zero AI requests) |
| 40, 46 | Non-Operator consent line, no 403 control | E2E, Unit | ONB:40; ONB:AC-2.2a |
| 52, 60 | Use this profile; never implicit | Unit, Exist | ONB:AC-2.3 x2; career-profile api suites |
| 67 | Drafting fails | Exist | career-profile api suites. No UI test on Upload |
| 73 | Upload validation | Exist | resume upload api suites. No UI test on Upload |
| 84, 96, 101 | Improve your results replaces the checklist; items link | E2E | ONB:84 |
| 114 | Items show Done or Not done | Unit | Home unit tests; seen in e2e screenshots. No assertion per item |
| 133 | Dismiss hides it for good | E2E | ONB:133 |
| 139 | Dismissal contract change flagged | API | C2 dismiss (`POST /v1/me/notes/:note/dismiss`) |
| 144 | Every item done still dismissible | Not covered | |
| 150, 157 | Advanced on returns the checklist; off removes it | E2E | ONB:150/157 |
| 163, 169 | Profile in use never sees Upload; redirect | E2E | ONB:163/169 |
| 175 | No invite cannot sign in | Exist | sign-in-decision, auth-sign-in suites |

### find-jobs.feature (FJ)

| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 12 | Sections in order | E2E | FJ:12. Legacy HV-07 order test is in TD-RW1 |
| 18 | Search links | Exist | hiring-search-links e2e passes |
| 23 | Set up alerts holds feeds, permitted use, then Job boards | Unit, E2E partial | FJ:AC-5.2; FJ:35 |
| 30 | Wording is plain | Manual | copy review pending (PROPOSAL strings) |
| 35 | Non-Operator does not see Job boards | E2E | FJ:35 |
| 40 | Non-Operator write to Job Sources refused | Exist | operator-only api suites |
| 51 | Operator can still approve and enable | Exist, E2E | api suites; FJ:35 Operator side |
| 56 | Stack posts below Hiring posts | E2E | FJ:12 |
| 61, 74 | Permitted-use step before adding a feed; then add | Unit; **Blocked** for e2e | FE unit tests; the e2e journeys are in TD-RW1 |
| 68 | Adding a feed without permitted use refused | API, Exist | stack-feed api suites |
| 80, 86, 92 | Employer-list gate, paste without approval, nothing deleted | Exist, API | discovery suites; migration 0033 digests |
| 97 | Old routes resolve into Find jobs | E2E | FJ:97 (targeted rerun on `80166bfa`) |
| 108 | Non-Operator /sources lands on Set up alerts | E2E | FJ:108 |
| 114 | Jobs stays its own nav item | E2E | FJ:114 |
| 119 | Hiring posts empty state | Unit; **Blocked** for e2e | FJ unit; HP empty-state e2e in TD-RW1 |
| 125 | Section failure does not break the screen | Unit | FJ:AC-5.1 failure test |
| 132 | Signed out sent to sign in | E2E | FJ:132 |

### self-explaining-screens.feature (EXP)

| Line | Scenario | Status | Evidence |
|---|---|---|---|
| 11 | Each default screen has a one-sentence description | E2E partial, Unit | headings in journeys; the description text is visible in the screenshots |
| 28 | Exactly one sentence | Manual | Copywriter/Designer check |
| 33 | Empty states say what will appear and give one action | Unit, E2E | BRD:47, FD unit, FJ unit |
| 48, 62, 66 | Domain terms explained; Copywriter audit; R4 vocabulary | Manual | concept count below |
| 72 | No default-path screen needs an automation concept | E2E | ADV:32 |
| 84 | Pause banner is the allowed exception | Unit | FD:AC-1.6 |

PRD acceptance check: every AC-1.x to AC-8.x maps to at least one scenario above. Scenario gaps for the Gherkin owner and test owner: NAV:129, BRD:273, ST:65, ST:202, ONB:144 (no test), and UPG:60 (unreachable in the stack).

## Metrics (R2, `test-results/epic-0011-metrics.json`)

| Metric | Measured | Target | Baseline (PRD, main 5c24f151) |
|---|---|---|---|
| Sidebar items, new user, Advanced off | 6 | exactly 6 | 14 in 4 groups |
| Operator, Advanced on | 6 + 5 | 6 + at most 5 | |
| Blocking setup steps before paste works | 2 (sign in, Upload) | 2 | 5 checklist items plus approval |
| Checklist items on new-user screens | 0 | 0 | 5 |
| Screens to first prepared documents (M4) | 2 automated (Home, detail) + Upload = 3 | at most 3 | 4 or more |
| Posting status words | 5 rendered (M5); 2 unused strings remain (F-03) | at most 5 | 8 |
| Application status words | 5 (Advanced off) | 5 / at most 7 | about 19 |
| Automation values changed by the upgrade | 0 (table digests) | 0 | |
| In-app URLs that stop resolving | 0 of 15 | 0 | |
| Distinct concept names before the first prepared application | Not measured (manual audit pending) | at most 7 | about 20 |

## check:budget

| Build | Dashboard chunk (gzip) | Drift vs 3,790 B baseline | Allowance |
|---|---|---|---|
| main at `4290a2f4` (measured by building it) | 4,291 B | +501 B (passes by 11 B) | 512 B |
| candidate `cc8fe5ff` | 7,514 B | +3,724 B | 512 B |

All other budget checks pass (entry 184,584 B, landing 39,219 B, first load of `/` 375,029 B). The +3,223 B over main comes from the feature: `src/pages/dashboard` gained the paste box with its result card, Recent applications, the Needs-you list, the pause banner and the simpler note (`git diff --stat` on `apps/web/src/pages/dashboard`: 7 files, +238/-73). It is not an accidental import. This is the EPIC-0003 OPEN-FE-1 guard, so either the owner records a new baseline under that ruling or Frontend moves the paste result card into a lazy chunk. The script was not edited.

## Invitee job_criteria check (GET /v1/applications/{id})

- With the `job_criteria` row: 200 (`qa-epic-0011-c4` "detail keeps the v1.27.0 shape", R2 pass).
- Without the row: **500** `internal_error`. Reproduced on this candidate with a scratch integration test (not committed): invitee signed in, an Application inserted, the row deleted, then GET detail returned 500. `GET /v1/applications` and `GET /v1/me` still returned 200. The cause is `visibilityContext()` (`apps/api/src/discovery/visibility.ts:91`), which reads the row with `executeTakeFirstOrThrow`, called from `DocumentsService.detail` through `detailFacts`.
- Nothing in the API creates per-Candidate singleton rows for a new Candidate. Migration 0016 seeds them only for the owner, and the API has no invite or Candidate insert path (`decideSignIn` only accepts an existing bound row). So an invitee created after 0016 has `job_criteria` only if whoever provisioned them inserted it. In the e2e stack, `new.invitee@example.com` has no `job_criteria`, `candidate_setting` or `candidate_contact` row, and Bola has no `candidate_setting` or `candidate_contact` row. The API logged `no result for Candidate …` 500s for both during R1.
- Pre-existing: the detail read path is unchanged since EPIC-0010. EPIC-0011 exposes it more, because new invitees now go Upload, Home, board, then detail.

## Blockers and repair handoff

`BLOCKER[frontend-engineer]: F-01 NAV:89 the account menu has no "Data and privacy"`
Owner Frontend. Product defect. Expected (navigation.r1.feature:89, design-spec r1 shell "Account menu (Data and privacy lives here, as before)"): the account menu offers "Data and privacy" linking to /privacy. Actual: `nav-user.tsx` menu holds the user label and Sign out only. Main had it as a sidebar item, which EPIC-0011 removed. Repro: `E2E_WEB_PORT=5301 pnpm --filter @eve/e2e e2e -g "NAV:88"` on `80166bfa`, exit 1. The Settings link works.

`BLOCKER[frontend-engineer]: F-02 / Q-01 ADV:141 a non-Operator who turns Advanced on from /blocked gets "Couldn't load this page"`
Owner Frontend, with a decision from Gherkin/PM. Expected (advanced-switch.r1.feature:141): Advanced turns on (it does, 200) and the Blocked page content is shown. Actual: `/v1/submissions*`, `/v1/submission/status` and `/v1/controls` return 409 `feature_not_yet_available` to a non-Operator (contract, `CONVERTED`). The page renders the generic load error. The same happens on every automation page a non-Operator reaches with Advanced on, and they can turn it on (ADV:61). Decision needed: what a non-Operator sees on automation pages (a plain "not available for your account yet" state, or the hidden-route note), and the Gherkin wording to match. Repro: `-g "ADV:141"`.

`BLOCKER[frontend-engineer]: F-03 (low) ST:43 / ST:214 unused retired strings`
`entities/job-posting/model/copy.ts:79-80` `status.skipped: "Skipped"`, `status.excluded: "Excluded"` and `entities/job-source/model/copy.ts:8` `pageTitle: "Job Sources"` are no longer read anywhere. Delete them. Repro: `pnpm --filter @eve/e2e test`, exit 1.

`BLOCKER[frontend-engineer]: F-04 check:budget dashboard chunk 7,514 B (allowance 512 B over 3,790 B)`
The growth is feature-driven (see above). The owner decides between a new baseline under OPEN-FE-1 and lazy-loading the paste result card.

`BLOCKER[qa]: TD-RW1 re-baseline 111 legacy e2e journeys to the repair wave 1 Find jobs screen`
Owner: QA test author. Test defect. Files: `hiring-alert-feeds.phase3`, `stack-feeds-per-user.epic8`, `hiring-posts.phase3`, `hiring-view-help.epic9`, `help-accessibility.epic9`, `outbound-and-separation.phase3/epic9`, `hiring-view.phase2`, plus the copy fixtures `support/phase3-copy.ts`, `stack-feed-copy.ts`, `explanatory-help-copy.ts`, `copy.ts` and the page objects. These suites passed on `b09934ff`. The gate did not rewrite them: about a fifth assert behaviour that no longer exists, and that needs the decision below first.

`BLOCKER[gherkin-writer]: Q-03 which EPIC-0007/0008/0009 scenarios does the one-step confirm replace?`
With one "I confirm" recording every pending list, scenarios that record one list's permitted use independently through the UI, or that assert the per-section "You haven't recorded permitted use" panel, cannot hold. Examples: HAF:362 to :421, own-record:35 to :120, HVH:70 and :198. Mark them superseded by find-jobs.feature AC-5.4, or ask for per-list confirm back. The API still records each list separately (api suites pass).

`BLOCKER[backend-engineer]: B-01 (pre-existing, decision) GET /v1/applications/{id} 500s for a Candidate without a job_criteria row`
Expected: detail works for any signed-in invitee. Actual: 500 when the row is missing, and no code path creates it for a new Candidate. Either seed the per-Candidate singletons (`job_criteria`, `candidate_setting`, `candidate_contact`, `activation_state`) wherever invitees are provisioned, or treat a missing row as defaults in `visibilityContext`. Not an EPIC-0011 regression. Route it to the owner if invitees are provisioned by hand today.

Questions, non-blocking:
- Q-02: with Advanced off, Needs you opens /blocked, which shows its items and also the "This is part of Advanced" note. The Gherkin allows it. Designer to confirm the note is wanted there.
- The sidebar exposes no `navigation` landmark (unchanged from main). Suggest `<nav aria-label="Main">` around the item area (Designer/Frontend a11y; the journeys no longer depend on it).
- Known leads held for the next FE wave, untested here as instructed: stale tab-name copy and old submission words with Advanced off.

## Edge cases and adversarial scenarios

- Invitee rows: a new Candidate without singleton rows 500s on detail and on other reads (B-01).
- Non-Operator with Advanced on: every automation page shows a generic error (F-02).
- Fixtures that miss columns production always sets (`submit_clicked_at`) crash Unsure sends rendering. Production rows always have it, but a migration or manual fix that leaves it null would break the page (the card has no null guard).
- AI approval is installation-wide: removing it hides the Home paste box for every user at once.
- Samples awaiting review after the gate passes do not count in Needs you (rule unchanged from main), so a stray sample is silent.
- One confirm writes two lists in sequence (two requests). If the second fails after the first succeeds, one list is recorded and the step stays for the other. Not tested.

## Risk areas

- Find jobs after repair wave 1: the largest UI change with the least real-stack coverage right now (TD-RW1).
- Advanced flag and the lock order (`activation_state` then `candidate_view_setting`): well covered by the API race tests, but a deadlock in production would block enabling automation.
- C3 guard split (Draft path open to all, blocked path Operator-only): covered by 30 API tests. Keep it in Security review.
- Board placement is derived on the web from five list fields. Any drift between the API and the web derivation misplaces cards silently.
- Home chunk growth (F-04) and the first-load budget headroom (375 KB of 400 KB).
- Copy is still PROPOSAL. Every copy change breaks exact-string e2e assertions, as repair wave 1 showed.

## Coverage gaps

- The Match and prepare path, and Upload drafting, need a live AI provider. They are covered only by FE unit tests and existing API suites.
- 375px layout and visual review: Designer [6b].
- The concept-name count, the one-sentence rule and the owner copy review are manual.
- ST:202 (daily summary uses the new words) has no assertion.

## Regression safety net

`pnpm typecheck && pnpm lint`; `pnpm --filter @eve/api test:int` (all automation suites unedited); `pnpm --filter @eve/web test`; e2e `-g "NAV:24|NAV:98|ADV:194|UPG:122|UPG:150|BRD:53|FD:16|ONB:12"`; `check:budget`.

## Definition of done (not met)

Open: F-01, F-02, F-03, F-04, TD-RW1 with Q-03, and B-01 (decision). After any repair: rerun the e11 journeys, the TD-RW1 files and the copy audit, plus the full e2e suite, because repair wave 1 touched shared Find jobs code. QA verification is not merge or deployment authorization.

## TL;DR for downstream agents

Gate on `cc8fe5ff` (plus test-only `8b2ddd27` and `80166bfa` on `epic-0011/qa-gate`): typecheck, lint, API unit (5768) and integration (4870), web unit (3262) and web build all pass. Of 116 EPIC-0011 e2e journeys, 114 pass; NAV:88 (account menu lacks Data and privacy) and ADV:141 (a non-Operator with Advanced on gets "Couldn't load this page" on automation pages) fail on the product. The copy audit flags three unused retired strings. check:budget fails: the Home chunk is 7,514 B against main's 4,291 B, and the growth is the feature's own. 111 legacy permitted-use and Hiring feeds e2e journeys broke because repair wave 1 replaced per-section Record buttons with one "I confirm" step and changed their exact copy. That is a test re-baseline, but the Gherkin owner first has to say which older scenarios the one-step confirm replaces. GET /v1/applications/{id} returns 500 for any Candidate without a `job_criteria` row, and nothing creates one for a new invitee; this is pre-existing, so it needs a decision. Verdict: NOT VERIFIED. Next: the FE repair wave (F-01 to F-04 plus the known leads), the QA re-baseline after the Gherkin decision, then a fresh gate, Security and independent code review on the changed candidate.
