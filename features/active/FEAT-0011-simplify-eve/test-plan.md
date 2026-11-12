# EPIC-0011 test plan (QA test authoring, step [5e])

Author: QA test-authoring session, branch `epic-0011/qa`. Inputs: `gherkin/*.r1.feature` (latest per key, see `gherkin/gherkin-index.r1.md`), `api-contract.md` v1.28.0 responsibility map, `prd.r1.md`, `copy-deck.md`, `overnight-decisions.md`. Test files only; no product code was written or changed. This session cannot run the [6a] gate; a separate QA session runs it.

All suites are expected RED until the feature exists. They compile and lint now (`tsc`, `eslint` clean for `apps/api/test` and `apps/e2e`).

## Existing tests edited

None. Gherkin r1 changes no existing test's expectation. Product-side edits that the builders (not QA) must make to existing files, because the contract makes strict schemas gain required keys:

- `apps/api/src/db/migrations/qa-migration-numbers.spec.ts` (asserts last migration `0032-stuck-checking`): Backend updates it to 0033, as the contract's "Register it in ... qa-migration-numbers.spec.ts" says.
- Any web fake, MSW handler or api builder that builds `MeResponse` (+4 keys) or a `GET /v1/applications` row (+5 keys), and exhaustive `Record<OutcomeType, ...>` maps (`offer`), and `Record<ApiErrorCode, ...>` maps (`advanced_locked`).

## Files

| File | Kind | Count (approx) |
|---|---|---|
| `apps/api/test/support/qa-epic-0011.ts` | fixtures (invitee sign-in, application and outcome inserts, view-setting helpers, table digests) | |
| `apps/api/test/qa-epic-0011-c1-offer.int-spec.ts` | API-C1 | 11 |
| `apps/api/test/qa-epic-0011-c2-advanced.int-spec.ts` | API-C2, RLS, lock race | 33 |
| `apps/api/test/qa-epic-0011-c3-manual-complete.int-spec.ts` | API-C3 guard split | 30 |
| `apps/api/test/qa-epic-0011-c4-board-fields.int-spec.ts` | API-C4 | 15 |
| `apps/api/test/qa-epic-0011-migration-0033.int-spec.ts` | upgrade seeding, UPG:11 | 8 |
| `apps/e2e/support/epic-0011-copy.ts` | the ONE shared copy fixture (deck strings) | |
| `apps/e2e/support/epic-0011-db.ts` | e2e fixtures (flags, applications, outcomes, profile, reset) | |
| `apps/e2e/tests/simplify-eve.nav-advanced.e11.spec.ts` | NAV, ADV journeys | ~35 |
| `apps/e2e/tests/simplify-eve.board.e11.spec.ts` | BRD journeys | ~40 |
| `apps/e2e/tests/simplify-eve.find-upgrade.e11.spec.ts` | FJ, UPG, existing automation with Advanced on | ~35 |
| `apps/e2e/tests/simplify-eve.onboarding-metrics.e11.spec.ts` | ONB, FD, baseline metrics | ~17 |
| `apps/e2e/support/epic-0011-copy-audit.test.ts` | static copy audit (node:test) | 6 |

Strings: all UI strings live in `apps/e2e/support/epic-0011-copy.ts` (PROPOSAL strings marked). When the owner changes copy, edit that file only. API tests assert only the contract's byte-exact messages (`advanced_locked`, `application_state_conflict`, `not_found`, `feature_not_yet_available`).

## Scenario to test map

"Op" means the Operator (Ada in e2e). "Inv" means the invited non-Operator (Bola in e2e, Bisi in api tests). Gherkin line numbers are the `KEY:line` of the latest file.

| Feature | Scenarios | Test |
|---|---|---|
| NAV:24, :33, :42 (six items, group, items open pages) | e2e nav-advanced "NAV:24", "NAV:33", "NAV:98" |
| NAV:62 (default items open pages) | e2e nav-advanced "NAV:98" |
| NAV:77 (Documents etc. leave nav, both modes) | e2e nav-advanced "NAV:77" x2 |
| Data and privacy in account menu | e2e nav-advanced "NAV:88" |
| NAV:98..129 (Needs you, kinds, count, absent) | e2e nav-advanced "Needs you safety rule" (3 kinds, combined count, plain Draft) |
| NAV:139, :147, :155 (first paint, held read, failed read) | e2e nav-advanced "first paint and read failure" (held `/v1/me`, failed `/v1/me`) |
| NAV:168 / :177 (signed out, Needs you opens real page) | e2e nav-advanced "NAV:177", "Needs you ... opens ${route}" |
| ADV:17, :24 (section, off for new) | e2e "ADV:17", "ADV:86 no row"; api C2 "ADV:24" |
| ADV:30 (hidden controls) | e2e "ADV:32" |
| ADV:48 (discovery never hidden) | e2e find-upgrade "FJ:12", "FJ:97" |
| ADV:61, :67, :73 (turn on/off, visibility only) | e2e "ADV:61"; api C2 "ADV:72 (AC-3.4)" digests of activation_state, controls, application, submission_day, events, outbox, outcome, criteria, preferences |
| ADV:79..101 (lock while automatic on, unlock, non-Operator seeded, Operator flow) | e2e "ADV:48 lock", "ADV:86 / UPG:66"; api C2 "ADV:86/93" enable sets flag in one tx, disable never touches it, non-Operator enable 409 |
| ADV:106, :113, :119 (advanced_locked 409, 200, idempotent) | api C2 "ADV:106/113/119" |
| ADV:125, :141, :148 (hidden routes, Turn on, email link) | e2e "hidden routes" (5 routes), "ADV:141", "ADV:148" |
| ADV:154 (per user on server) | e2e "ADV:154"; api C2 "first write creates the row" |
| ADV:160 (only the session Candidate; extra key 400) | api C2 "ADV:160" x6 bodies, "ADV:168" |
| ADV:168/173 (signed out 401, CSRF 403) | api C2 "ADV:173" |
| ADV:162 (failed write rolls back) | e2e "ADV:162" |
| ADV:180 (Needs you with switch off) | e2e nav-advanced Needs you |
| ADV:194 / UPG:116 (automatic keeps working, cannot turn Advanced off) | e2e "ADV:194"; api C2 lock race (12 rounds, no deadlock, never automatic on with flag off), lock-order wait test |
| ST:42, :213, :219 (five posting words, audit) | `epic-0011-copy-audit.test.ts`; e2e "M5" |
| ST:158 (only enum change is offer) | api C1 "ST:158" |
| ST:153 (no API rename) | gate: contract diff against main (see Commands, step 7) |
| ST:159, BRD:155..189 (C1) | api C1; e2e board "BRD:155", "BRD:189", "BRD:180", "BRD:208" |
| ST:182 (paging across merged tab) | gate: existing `postings-paging` suite plus manual check; the contract adds no API change |
| ST:208 (other emails unchanged) | gate: existing `notifications`, `daily-summary*` suites (unedited) |
| ST:188 (Not a match = existing tab queries) | existing postings suites; no new test |
| FJ:12..51 | e2e find-upgrade "FJ:12", "FJ:30", "FJ:35"; "FJ:40" 403 for non-Operator writes (api existing: `converted-feature-guard`, operator-only suites) |
| FJ:56..74 (stack posts, permitted use) | existing `hiring-alert-feeds.phase3`, `stack-feed-*` suites (unedited), re-run |
| FJ:80..92 (employer list gate, paste works, nothing deleted) | existing discovery suites re-run; schema and route diff: 0033 only adds `candidate_view_setting` (api migration test asserts every other table byte-equal) |
| FJ:97, :108, :114, :119..132 | e2e find-upgrade "FJ:97", "FJ:108", "FJ:114", "FJ:132" |
| BRD:17..47 (columns, empty, Sending, Needs you) | e2e board "columns" |
| BRD:53 (placement x12) | e2e board "placement" x12; api C4 supplies inputs |
| BRD:76..148 (C3 and moves) | api C3 (Draft any caller, states, minimal, samples x3, queued/claimed/submitting, idempotent, blocked path Operator-only, another user 404); e2e board "BRD:76", "BRD:85", "BRD:148" |
| BRD:202 (list row only) | api C4 "BRD:202", detail without keys |
| BRD:218 (stale board) | e2e board "BRD:218" |
| BRD:222..255 (keyboard, drag optional, no manual Sending, links) | e2e board "BRD:222", "BRD:232", "BRD:249" |
| UPG:11 (no stored data changes) | api migration 0033 "every other table byte-identical" |
| UPG:19, :25, :37, :48 | api migration 0033 seeding x5; e2e note scenarios |
| UPG:53 | api C2 "UPG:53 / ADV:86" |
| UPG:60, :66, :75, :81, :86 (note) | e2e find-upgrade "UPG:60/81", "UPG:86"; api C2 dismiss |
| UPG:92, :97, :104, :121 (automation unchanged) | api migration test; e2e find-upgrade "UPG:92 / UPG:116" and "existing automation journeys with Advanced on" |
| UPG:99 (existing automation suites pass unedited) | gate: run the existing suites (Commands step 5) |
| UPG:122, :145, :150, :162, :167 (routes, email links, not found, signed out) | e2e find-upgrade "UPG:122" x15 routes, "UPG:145", "UPG:150", "UPG:167" |
| ONB:12..46 (Upload screen, consent line) | e2e onboarding "ONB:12", "ONB:24", "ONB:40" |
| ONB:33 (no AI call before approval) | e2e "ONB:24" asserts zero AI requests; existing model-gateway tests; API `ai-provider*` unedited |
| ONB:52..73 (Use this profile, drafting, validation) | NOT in e2e: no live AI provider in the stack; covered by web unit tests (Frontend) and existing api `career-profile*` suites |
| ONB:84..157 (Improve your results, dismiss, checklist with Advanced) | e2e onboarding "ONB:84", "ONB:133", "ONB:150/157"; api C2 dismiss |
| ONB:163, :169, :175 | e2e "ONB:163/169"; existing `sign-in-decision` (unedited) |
| FD:16..166 (paste front door) | e2e onboarding "FD:16", "FD:137", "FD:166"; Match and prepare flows need an AI provider: covered by existing api suites (`qa-check-this-job-paste`, `qa-epic-0010-*`) and web unit tests |
| EXP:11..84 (self-explaining screens) | copy audit test (strings), e2e headings; one-sentence rule is a Copywriter/Designer check in the gate |
| Isolation, RLS | api C2 "RLS on candidate_view_setting" (bound, unbound, cross-Candidate write refused, forced RLS); C3 and C1 cross-Candidate 404; existing `cross-candidate-registry` (see below) |

Responsibility-map rows marked QA with no new test (they re-run existing suites unedited): ONB:33, ONB:175, FJ:40, FJ:68, FJ:80, FJ:86, UPG:53, UPG:99, ST:208, ADV:183.

Cross-candidate registry: `cross-candidate.cases.ts` / `cross-candidate-registry.int-spec.ts` require an entry for every authenticated route. The three new routes (`PUT /v1/me/advanced`, `POST /v1/me/notes/:note/dismiss`, and the changed `manual-complete`) will make that existing test fail until Backend adds registry entries; that is a Backend edit to an existing test and is expected to be flagged at the gate. This session did not edit it.

## Commands

Run from the repo root of the worktree. Use unique ports when starting anything by hand (API 3301, web 5301); the e2e harness starts its own stack (set `E2E_WEB_PORT=5301`).

1. Build contracts: `pnpm --filter @eve/contracts build`
2. Typecheck: `pnpm --filter @eve/api typecheck && pnpm --filter @eve/e2e typecheck`
3. Lint: `pnpm --filter @eve/e2e lint && pnpm --filter @eve/api lint`
4. API integration (needs Docker for the Postgres container): `pnpm --filter @eve/api exec vitest run --project integration qa-epic-0011` (one file: append the file name, e.g. `qa-epic-0011-c3-manual-complete`).
5. Existing automation regression (must pass unedited, UPG:99): `pnpm --filter @eve/api test:int` (full) or at least `submission`, `activation`, `daily-cap`, `controls`, `notification*`, `converted-feature-guard`, `cross-candidate*`, `qa-apply-anyway*`, `qa-epic-0010-*`.
6. Copy audit and e2e unit: `pnpm --filter @eve/e2e test`
7. Contract diff (ST:153, ST:158): `git diff main -- packages/contracts/src` must show only additive changes (`offer`, `advanced_locked`, the new paths and `MeResponse`/list-row keys), nothing renamed or removed.
8. E2E journeys: `E2E_WEB_PORT=5301 pnpm --filter @eve/e2e e2e -- simplify-eve` (all EPIC-0011 files carry `.e11.spec.ts`; `-g "BRD:76"` selects by scenario tag). Docker and the built api (`pnpm --filter @eve/api build`) are prerequisites, as for every e2e run.
9. Metrics: after step 8, read `apps/e2e/test-results/epic-0011-metrics.json` and `epic-0011-metrics-screens.json`.
10. Responsive and accessibility: Designer review [6b] at 375px and 1280px is separate; these journeys run at 1280px only (existing harness project).

## Baseline metrics (prd.r1.md "Success metrics")

Baseline was recorded on main 5c24f151 from the PRD: 14 nav items in 4 groups; 5 checklist items plus Career Profile approval before Home works (AI approval a separate page); about 20 concept names; 8 posting status words; about 19 application status words. The gate session should re-measure the baseline on main with the same method (below) so the before and after numbers come from one tool.

| Metric | How it is measured | Target | Test |
|---|---|---|---|
| Sidebar items for a new user | Count links in the first `navigation` landmark for `new.invitee` on `/welcome`, Advanced off | exactly 6 | e2e "M1/M2/M3" (writes `navItemsNewUserAdvancedOff`) |
| Advanced on | Same for the Operator on `/dashboard`; group items = total minus 6 | 6 + at most 5 | same test (`navGroupItems`) |
| Blocking setup steps before paste works | New invitee on `/welcome`: no "Required for automatic submission" tags; path recorded (sign in, Upload with consent and confirmation) | 2 steps | same test (`stepsBeforeHomePasteWorks`, `checklistItemsOnNewUserScreens`) |
| Screens from first sign-in to first prepared documents | Distinct pathnames visited from Home to the application detail with documents (`framenavigated`) | at most 3 (Upload, Home, result or detail) | e2e "M4". On main, run the same journey by hand: expected 4 or more (Privacy, Profile, Home or Postings, Posting detail). The Upload hop needs a live AI provider, so the automated count starts after the profile exists; add 1 for Upload |
| Distinct concept names before first prepared application | Copy audit of the strings on the path: Profile, Job, Match, Resume, Cover letter, Application, Board column | at most 7 | NOT automated. Manual copy audit by the gate session using the E11 copy file and the screens at `/welcome`, `/dashboard`, `/postings/:id`, `/applications/:id`; list each distinct term and count |
| Distinct posting status words | Static scan plus rendered Jobs page | at most 5, no retired words | `epic-0011-copy-audit.test.ts` and e2e "M5" |
| Distinct application status words | Board region names | 5 (Advanced off), at most 7 (on) | e2e "M6", board "columns" |
| Existing users whose automation values changed | Row digests of every table other than `candidate_view_setting` before and after 0033 | 0 | api migration test |
| Existing in-app URLs that stop resolving | 15 routes opened as the Operator, plus unknown route, plus signed-out return | 0 | e2e "UPG:122" x15 |

## Measurable only for the Operator (NQ-2 working default c)

The Match, Prepare, "Prepare anyway", the pause waiting line with a date, and the first-prepared-documents timing depend on the person's own AI approval and evaluation (EPIC-0002 slices C and D, a separate epic). For an invited non-Operator the front door shows the honest waiting line ("It waits until checks are turned on for your account"); the e2e test FD:137 asserts that line and no failing control. The full paste-to-documents path (FD:49..FD:137 for a Match, Prepare, Prepare anyway) and the Upload drafting path (ONB:52..73) are measurable only for the Operator, and in the e2e stack only with an AI provider double, which this harness does not have (outbound is blocked except ATS public APIs). They are covered by the existing api suites (`qa-check-this-job-paste`, `qa-epic-0010-*`, `career-profile*`) and by the web unit tests Frontend writes. Counts for "screens to first prepared documents" for a non-Operator are therefore not measurable in this release.

Also not measurable by tests: whether the two-sentence explanations read well (EXP), the owner's PROPOSAL copy review, and 375px layout (Designer review).

## Notes for the gate session

- Seeds: e2e rows use the company prefix `E11 `; `resetEpic11` removes them. Bola and Ada get an approved empty Career Profile version so Home does not redirect to `/welcome`; `new.invitee@example.com` is created with none.
- The api tests set up non-Operator "automatic on" directly in the database (the route returns 409 for them), per the r1 Gherkin.
- `PUT /v1/me/advanced` lock-race test runs 12 rounds; the "waits on the activation_state row" test proves lock order with `pg_locks` (`untilLockWait`), not timing.
- The C3 "queued/claimed/submitting/confirmed/uncertain/declined/not_submitted" rows assert `application_state_conflict` for both Operator and non-Operator (contract step 7); if Backend returns `feature_not_yet_available` for a non-Operator in those states, that is a contract question, not a test fix.
- Locator assumptions to confirm at the gate (design-spec r1): board = region "Applications board" with one labelled region per column and cards as list items; Move to menu button named "Move {title} to…"; switch is `role="switch"` named "Show automatic applying"; Find jobs at `/find-jobs`, Pause and cost at `/pause-and-cost`, Upload at `/welcome`.
