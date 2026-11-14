# EPIC-0004 Job criteria: QA verification of run 3 (candidate 8)

Delta on `test-plan.r1.md` (candidate 4). Anything not restated here still holds. Verifier: qa-1. I authored no product code, test or fixture in this candidate, and I changed none during this run.

## Verdict per check

| # | Check | Verdict | Why |
|---|---|---|---|
| 1 | gherkin-coverage | **PASS**, with 2 low non-blocking findings | 181 scenarios: 172 asserted by a test body I read, 9 @manual pending, 0 weak, 0 unmapped. AC 5.11 has no scenario (QA-09, gherkin gap). The new quote-verification bounds are unratified behaviour limits (QA-10). |
| 2 | full-suite | **PASS** | All 8 commands exit 0. Contracts 298, API unit 2646, API integration 994, web 1059. Both typechecks clean. `pnpm lint --force` 3/3 with 0 cached. |
| 3 | merge check | **PASS** | `git merge-tree --write-tree HEAD origin/main` exits 0 with no conflicts. origin/main `ec13181` is already an ancestor of HEAD. Migration names in the merged tree are unique, 0001 to 0012. |
| 4 | exploratory real-stack HTTP | **PASS** | 47/47 checks pass on a scratch Postgres with the built API and the session seam. Run 1 had 1 failure, which was an error in my script's expectation, not a product defect (see below). Container and API removed. |

## Candidate and inputs

- **Candidate:** commit `8566b9d773e3907987c5e238e1987b742b988383` on `epic-0004/job-criteria`. The snapshot is `.runs/epic-0004/candidate-8.patch`, sha256 `06ab13682cc99ec0f09fe69694ea5dd394072366063a5e7dbba205ef5d5ff5d5`.
- I recomputed the diff against the merge base at 06:59Z and again at 07:19Z, after the session reset. Both hashes match. `git status` shows no change under `apps/` or `packages/`.
- Input hashes (sha256, first 16 hex):

| File | Hash |
|---|---|
| prd.r3.md | 2534b45d0b49ccdf |
| postings-page.feature (r7) | bcfe8f12155963f5 |
| technology-extraction.feature (r7) | 602385e7101b76f3 |
| criteria-decision.feature (r5, unchanged) | 860aa6d744e336e3 |
| re-decision-on-save.feature (r5, unchanged) | eda7fde16db79db1 |
| job-criteria-settings.feature (unchanged) | e4bc31d287e5d53a |
| migration-and-compatibility.feature (unchanged) | 6b160d0d62fbb993 |
| backend-spec.r4.md | 7ade2d0b9957e774 |
| frontend-spec.r3.md | 7199ba7388539ad9 |
| api-contract.r1.md | 74dcbbbf185841f8 |
| design-spec.r2.md | 401d93dc1fd73b3e |
| copy-deck.md | 1d17fbacf861e8eb |

- **Environment:** macOS (14 cores), Node v26.6.0, pnpm 10.14.0, Docker 28.3.2, `postgres:17-alpine`. Logs are in `.runs/epic-0004/qa-r5/` (gitignored).

## Check 2: full-suite execution evidence

Working directory: repo root, via `.runs/epic-0004/qa-r5/run.sh`. Sequential, one heavy job at a time.

| Command | UTC | Load (1/5/15) | Exit | Result |
|---|---|---|---|---|
| `pnpm --filter @eve/contracts build` | 06:59:32 | 9.9 / 15.9 / 14.7 | 0 | built |
| `pnpm --filter @eve/contracts test` | 06:59:32–33 | 9.9 | 0 | 8 files, 298 passed |
| `pnpm --filter @eve/api typecheck` | 06:59:33–37 | 9.9 | 0 | clean |
| `pnpm --filter @eve/api test:unit` | 06:59:37–49 | 9.9 | 0 | 51 files, 2646 passed |
| `pnpm --filter @eve/api test:int` (Testcontainers) | 06:59:49–07:00:27 | 9.0 | 0 | 34 files, 994 passed |
| `pnpm --filter @eve/web test` | 07:00:27–55 | 12.7 | 0 | 64 files, 1059 passed |
| `pnpm --filter @eve/web typecheck` | 07:00:55–59 | 25.6 | 0 | `tsc -b` clean |
| `pnpm lint --force` | 07:00:59–07:01:04 | 24.5 | 0 | 3/3 successful, 0 cached |

No test timed out, so nothing needed a re-run. The four verification-cost unit tests (500 ms wall-clock bound) passed at load 9.9. The load reached 56 later in the morning; see the risk note under QA-10.

## Check 3: merge check

- `git fetch origin`: origin/main is `ec13181`.
- `git merge-tree --write-tree HEAD origin/main`: exit 0, tree `58585807b3e6`, no conflict entries. `git merge-base --is-ancestor origin/main HEAD` is true.
- Merged-tree `migrations/index.ts` registers `0001-dashboard-auth` to `0010-cost-ceiling`, `0011-postings-paging-filter`, `0012-job-criteria`. Each number appears once.
- The only repeated prefix in the directory is `0004` (`0004-discovery.ts` and `0004-discovery.seed.ts`). That pair is already on main, and the seed file is not a registered migration.

## Check 1: coverage delta since test-plan.r1

I read the body of every test added or changed in commits `0b1c875`, `f590055`, `75f8593`, `ecd3a7a`, `9d3332c`, `a4d2628`, `1f6b07b`, `132aae7` and `7e9cc99`. Abbreviations:

| Code | File |
|---|---|
| J | `apps/api/test/job-criteria.int-spec.ts` |
| E | `apps/api/test/criteria-evaluation.int-spec.ts` |
| M | `apps/api/test/job-criteria-migration.int-spec.ts` |
| TX | `apps/api/src/discovery/technology-extraction.spec.ts` |
| RD | `apps/api/src/job-criteria/redecide.spec.ts` |
| P | `apps/web/src/app/__tests__/job-criteria-postings.test.tsx` |
| C | `packages/contracts/src/discovery.spec.ts` |

| Scenario / AC | Test (what the body asserts) | Status |
|---|---|---|
| postings-page r7 "The Postings page offers no Job criteria controls" | P "@ac-6.1 @ac-7.3 keeps exactly the tabs…": on each tab, no slider, no spinbutton, no field labelled minimum core match/threshold/frameworks/technologies. The only searchbox is `postings-title-search`, and the Role family button is present. | Pass |
| postings-page r7 "Slice 8's role-family and title-keyword controls narrow the Ranked tab's criteria-matching postings" | J "@ac-6.1 family and keyword narrow Ranked…": the scenario's 5 postings. Ranked with `families=senior_frontend&keyword=React` gives `[globex]`, totalCount 1. Skipped gives Umbrella and Pied Piper. Cleared gives the 3 ranked. Every posting row `toEqual` its state before. P "@ac-6.1 role family and title search narrow…": real menu and searchbox, then exactly `["Senior React Engineer at Globex"]`. Umbrella and Pied Piper absent. Clear filters restores the 3 in order. Skip lines unchanged on Skipped. | Pass |
| postings-page r7 "A slice 8 selection that empties the Ranked tab shows slice 8's empty state…" | P "@ac-6.1 @ac-6.3 a selection that empties Ranked…": H2 "No postings match these filters", criteria title absent, no "Change job criteria" link, one Clear filters. J "@ac-6.3 criteriaEmptyState ignores the Posting filter…" (`keyword=Kotlin`, 90, criteriaEmptyState false because a posting is ranked). | Pass |
| AC 6.3 precedence (design-spec r2 B2), with no Gherkin change | P: "a selection on an already criteria-empty Ranked tab still shows filter-empty; Clear filters then shows the criteria empty state", "with no selection and criteriaEmptyState false, Ranked keeps the built empty state", "a load error wins over every empty state". J: "criteriaEmptyState stays on under a filter…" (3 tabs × 2 filters), "…the same on every page of a paged tab". | Pass |
| Loading (finding-r3-empty-flash, design-spec r2) | P describe "…the last settled empty state stays while a view loads", 8 tests. List requests are held by a gate, and a `MutationObserver` records any one-frame appearance of "Nothing eligible right now" or "No Job Postings yet". The previous state is asserted dimmed (`opacity-60`) until release, then the new state is undimmed. Covers type filter, Clear filters ×3, Skipped, All, tab change and first visit. | Pass |
| AC 6.4 on paged rows | P "@ac-6.4 the not-checked badge renders on rows loaded by Load more…": 27 rows, badge absent on the first 25, present on R26 and R27 after Load more. Skip lines on S26 and S27. | Pass |
| technology-extraction r7 outline "An item whose quote contains a bidi control character is dropped alone" (6 rows) | E "@ac-4.10 a React quote carrying bidi control %j…", one case per Examples row (U+202E, 202A, 2066, 2069, 200F, 061C). Through the real evaluator: technologies `toEqual [Vue]`, no stored quote matches the bidi class, `skipped/technology_mismatch`, match 8/10. TX covers all 12 code points of AC 4.10, mid-quote and trailing. | Pass |
| technology-extraction r7 "Bidi-dropped items do not count toward the 40 kept" | TX "bidi-dropped items do not count toward the 40 kept": names `toEqual` items 1–4 and 6–41. Unit tier at `verifyTechnologies`; the 40-cap persistence path is integration-tested in r1. | Pass |
| AC 4.10 "every item dropped → zero technologies (AC 4.8)" | TX "every bidi item dropped means zero technologies, not 'not checked'" (`technologies: []`, droppedCount 2). Zero-width space keeps its old handling. | Pass |
| technology-extraction r7 outline "A posting evaluated again later…" (1 row left, cost-pause release) | E "saved during a cost pause, then released" (unchanged). The failed-check row and its test target are gone (D2). | Pass; **QA-08 closed** by D2 |
| **AC 5.11** (no scenario) | RD "malformed stored technology names" (6 malformed types × 2, criterion off, only malformed counts as data, row isolation). J "malformed stored technology entries (SEC-008, AC 5.11)": 9 raw jsonb shapes × "counts as not mentioned and the save succeeds" and × "other stored entries are matched", plus the same-save isolation case (version 2 stamp) and criterion off. Real stack: see check 4. | Asserted against the PRD; **gherkin gap QA-09** |
| AC 4.9 verification cost (perf bounds) | TX "verification cost on short, frequent quotes": 30k and 210k characters × quotes "." and "a", 40 items each, `droppedCount 40` and `elapsed < 500 ms`. The backend recorded it red on old code (37.6 s, 26.6 s, killed at 60 s). TX "verification bounds keep the anchored-name rules": masking deep in a long posting, the 64th boundary occurrence kept, the 65th not examined, a 600+ character token skipped. Every pre-existing SEC-001 and AC 4.2 test is unchanged. | Pass; behaviour limits raised as **QA-10** |
| migration renumber 0011→0012 | M: every reference renamed, including `before0012`, the log line `"migration":"0012-job-criteria"`, the rollback marker SQL and the AC 7.2 source scan. No assertion removed. Slice 8's `postings-migration` migrates `through0011` only. Contracts C "requires nextCursor, totalCount and criteriaEmptyState" keeps both refusal cases and adds the missing-field refusal. | Pass |

**Weakened-assertion check:** the `dc2f8cc..HEAD` diffs of J, M, P, E and C remove only renamed strings, the r1 `expect.any` block (QA-04, already reviewed) and the old two-field contract case, which was replaced by a stricter one. `zz-qa-perf-probe.spec.ts` (my r4 scratch probe) was deleted in favour of the bounded TX test, as requested. A grep for `.skip`, `.only`, `.todo` and `xit` found none.

## Totals (181 scenarios)

| Feature | Scenarios | Pass | Weak | Gap | Pending manual |
|---|---|---|---|---|---|
| job-criteria-settings | 48 | 46 | 0 | 0 | 2 |
| criteria-decision (r5) | 39 | 38 | 0 | 0 | 1 |
| technology-extraction (r7) | 33 | 31 | 0 | 0 | 2 |
| re-decision-on-save (r5) | 27 | 24 | 0 | 0 | 3 |
| migration-and-compatibility | 18 | 17 | 0 | 0 | 1 |
| postings-page (r7) | 16 | 16 | 0 | 0 | 0 |
| **Total** | **181** | **172** | **0** | **0** | **9** |

Change from r1: +2 postings-page and +2 technology-extraction scenarios; QA-08's weak row was removed by D2. The `@manual` tag count by grep is 9. PRD gap: AC 5.11 (QA-09).

## Check 4: exploratory real-stack HTTP pass

- **Setup:**
  - Container `qa1-e5-pg` (`postgres:17-alpine`) on 127.0.0.1:55517.
  - `provision-roles.cli.js` printed "Database roles provisioned".
  - `migrate.cli.js` as owner applied 0001 to 0012 and logged `{"migration":"0012-job-criteria","storedThreshold":"0.700","minCoreMatchPercent":70,"changedPostings":0}`.
  - `pnpm --filter @eve/api build` exited 0. `node dist/main.api.js` ran with NODE_ENV=production, the runtime role, port 3917, dummy Google values and no Anthropic key.
  - Session seam: a `dashboard_session` row was inserted with the sha256 of a random cookie token, the same mechanism as `SessionService.start`, and requests sent the `__Host-ja_session` cookie and `x-csrf-token`.
  - All credentials were throwaway local values. Postings were synthetic and seeded by SQL.
  - The user's `eve` stack and the `ja-s08d-qa` stack were not touched.
- **Script:** `.runs/epic-0004/qa-r5/e2e.mjs`. Log `e2e.log`: 47/47, exit 0, run 07:12Z on a truncated database.

| Area | Observed |
|---|---|
| GET/PUT job-criteria | No session gives 401 `unauthenticated`. Defaults are `{70,[],[],1}` with no-store. PUT without CSRF gives 403 `csrf_invalid`. 101 gives `fieldErrors [{minCoreMatchPercent,null,invalid}]`. The string "70" gives 400. React/react gives frameworks position 2. React with React.js gives technologies position 1. Criteria stay at version 1 after the refusals. |
| Re-decision | Saving React (8 ms) moves Vue-only Umbrella to `technology_mismatch`. The ReactJS alias stays ranked. The no-data posting stays ranked with `technologiesNotChecked: true`; every other row has false. 10 of 30 PHP postings become `technology_mismatch` on a later save. Saving 100 leaves 0 ranked and Pied Piper's `thresholdPercent` becomes 100. Saving 70 with empty lists restores 35 ranked. Restoring React re-ranks from stored evidence. 0 `ai_call` rows. |
| r7 filters | Ranked `families=senior_frontend&keyword=React` gives exactly Globex, totalCount 1. Skipped gives Umbrella and Pied Piper with their skip reasons and match 5/10 at 70. Cleared Ranked gives the 4 ranked. No status changed across the filter calls. |
| Slice 8 paging | `limit=7` for Ranked, Ranked+keyword, Skipped+keyword and All+family: no duplicates, row count equals totalCount, every row has the tab's status, and Ranked ranks run 1..n. A cursor reused on another tab gives 400. `limit=0`, `limit=101`, an unknown family, an unknown tab and a 101-character keyword each give 400. |
| criteriaEmptyState | False while anything is ranked, including when `keyword=Kotlin` empties Ranked (`[]`, totalCount 0). At 100 with empty lists it is true on all 3 tabs × {none, `families=mobile`, `keyword=Kotlin`, `limit=1`} and on Skipped page 2. With nothing ranked but criteria at 70 and empty lists (condition 3), it is false. |
| AC 5.11 | Stored `[{name:null},42,{React}]` and `[{quote only}]` entries: the save returns 200, the first posting stays ranked, the second becomes `technology_mismatch`, and the list renders both. |

- **Run 1** (`e2e-run1.log`): 46/47. The failing check expected 34 ranked after resetting to 70 with empty lists. The API returned 35, which is correct: Umbrella (8/10) ranks again once the technology rule is off. I fixed my expectation, truncated the database and re-ran the whole script.
- **Teardown:** the API was stopped with `background_process stop` and the container removed with `docker rm -f qa1-e5-pg`. After the session reset I confirmed that nothing listens on 3917 or 55517 and no `qa1` container remains.
- **Not exercised:** Google OIDC, the real Anthropic API, the worker and pg-boss, and the browser UI. The browser UI was covered by the r2b design re-review at 375 and 1280 px; qa-2 is rechecking the empty-state flash.

## Findings

FINDING: QA-09 | gherkin | gherkin owner (source: qa) | AC 5.11 (prd.r3) | expected: at least one scenario tagged @ac-5.11 that pins "a malformed stored technology entry is ignored during re-decision and never fails the save", as every other PRD AC has | actual: none of the six r7 features mentions 5.11 (grep `ac-5.11\|5\.11` gives 0 hits). The behaviour itself is asserted by RD (14 cases), J (20 cases) and the real-stack check | evidence: `grep -c "ac-5.11\|5\.11" gherkin/*.feature` all 0; redecide.spec.ts "malformed stored technology names (SEC-008, AC 5.11)"; job-criteria.int-spec.ts "malformed stored technology entries (SEC-008, AC 5.11)"; qa-r5/e2e.log "AC 5.11". Route: Gherkin owner (already told by the backend, backend-spec.r4 "notes to … the Gherkin owner"). Severity low, non-blocking, no code repair.

FINDING: QA-10 | spec | backend / PM (source: qa) | AC 4.9, 4.2 (prd.r3) | expected: a product behaviour limit on quote verification is approved by the PM or Gherkin owner before it ships (rule 10, no silent deviation) | actual: `a4d2628` adds two limits recorded only in backend-spec.r4 "Behaviour change, deliberately limited". An item verifies only through its first 64 boundary occurrences, and never inside a single token longer than 600 characters. Neither appears in prd.r3, technology-extraction r7 or design/copy specs. Real-world reachability is negligible, and the bound fixes a confirmed CPU-cost defect (37.6 s worst case) | evidence: technology-extraction.spec.ts "only the first 64 boundary occurrences are examined; a later one does not verify", "a match inside a posting token longer than 600 characters is skipped"; backend-spec.r4.md lines 30–43. Route: PM for acknowledgement, through triage. If accepted, the Gherkin owner may add a note to AC 4.9 scenarios. Severity low, non-blocking.

**Risk note (not a finding):** the verification-cost unit tests assert `elapsed < 500 ms` by wall clock inside the shared unit suite. They passed at load 9.9, with measured 67–148 ms per the backend. At a 1-minute load of 40 to 56, as seen this morning, a false red is possible. Re-run at lower load before routing any such failure as a defect.

**Closed:** QA-08 (D2 removed the unreachable row). No product-code defect was found.

## Blockers and repair handoff

- **No blocker** from this run.
- QA-09 and QA-10: low, routed through triage to the Gherkin owner and the PM. No repair wave is needed.
- **Still pending:** the 9 @manual scenarios. A named human must run each one against candidate 8.

## Definition of done (current state)

Every required automated check passes on candidate 8 at `8566b9d`. Every non-manual scenario has asserted evidence, and the merge against origin/main is clean with unique migration numbers. Verification is complete except for the 9 pending @manual signoffs and the two low routed findings. QA verification does not authorize merge or deployment.

## TL;DR for downstream agents

**Candidate:** candidate 8 (`8566b9d`, patch sha256 `06ab1368…5ff5d5`).

**Results:**
- contracts: 298 passed
- API unit: 2646 passed
- API integration: 994 passed
- web: 1059 passed
- typechecks: clean
- lint: 3/3, uncached
- merge-tree vs origin/main `ec13181`: clean; migrations 0001–0012 unique
- real-stack HTTP: 47/47 (GET/PUT, re-decision, slice 8 filters and paging, criteriaEmptyState, AC 5.11)

**Coverage:** 172/181 scenarios asserted, 9 @manual pending.

**Findings:** 2 low, non-blocking. QA-09: AC 5.11 has no Gherkin scenario. QA-10: unratified 64-occurrence and 600-character verification limits. QA-08 is closed.

**Next:** Security and a fresh independent code review can proceed on candidate 8.
