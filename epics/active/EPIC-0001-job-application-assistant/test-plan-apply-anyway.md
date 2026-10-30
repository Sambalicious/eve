# QA gate: apply anyway (PR #55)

## Test strategy

- **Candidate:** commit `c24d4f188d96f897e0129e2a7b98a082f07ec332` on main (merge of PR #55). The change under test is `git diff d21e81c c24d4f1`.
- **Workspace:** a detached clean worktree. Its tracked files are clean. The only untracked files are the two new QA test files listed below. No product code changed.
- **Verifier:** QA gate session, independent of the author (Sambalicious, commits b8ddf5b and 1df4775).
- **Tiers:**
  - Tier 1, static and component: `tsc --noEmit` for apps/api; Vitest, React Testing Library and contract-derived MSW for apps/web. These are mocked component checks, not integration evidence.
  - Tier 2, integration: the real Nest api app with real Postgres 17 (Testcontainers, Docker 29.9.2), Node v26.6.0. The browser is the in-process fake ATS form behind the FormSession seam (a declared test double).
  - Tier 3, e2e: not run here, as instructed. Main reports Playwright 276/276 at c24d4f1 (board message from main, not verified by this session).
  - Full API suite and Docker image smoke: not run here. Main reports API 8818 passed and 13 failed, all in one file, which this session reproduced (F-01).
- **Requirements authority:**
  - api-contract.md v1.23.0 "Apply anyway" (lines 99, 560–561, 906).
  - Gherkin files under `gherkin/`.
  - prd.r4.md, CONTEXT.md and design-spec.r4.md.

## Gherkin coverage check

No `.feature` file mentions apply anyway, overrides, "Prepare documents anyway" or `candidate_override_at`. The behaviour exists only in the contract. Each behaviour mapped to its Gherkin scenario and test:

| Behaviour (contract v1.23.0) | Gherkin scenario | Existing test (PR) | QA test (new) | Result |
|---|---|---|---|---|
| Skipped posting becomes an Application, override set | **none** | documents.int-spec.ts:194, job-criteria.int-spec.ts:822 | qa-apply-anyway.int-spec.ts (queuedVia) | Verified pass |
| Excluded posting becomes an Application, override set | **none** | documents.int-spec.ts:194 | same | Verified pass |
| Ranked posting is not an override | none (implicit) | documents.int-spec.ts:187 | — | Verified pass |
| 409 application_not_eligible for checking | none | documents.int-spec.ts:204 | QA "which statuses are refused" | Verified pass |
| 409 for waiting_to_be_checked | none | **none** | QA | Verified pass |
| 409 for evaluation_failed | none | documents.int-spec.ts:204 | QA | Verified pass |
| 409 for not_checked (not in the contract's list) | none | none | QA | Verified pass (refused) |
| Hidden skipped/excluded → 409 posting_hidden before the status check | none for apply anyway; AC-3.9 for ranked | ranked only (job-postings-visibility.epic-0006.int-spec.ts:571) | QA | Verified pass |
| Second create on a skipped posting returns the existing Application | daily-cap-and-duplicates.feature "A second Application for the same requisition is refused" (ranked) | none for skipped | QA | Verified pass |
| Queued skipped/excluded override is submitted, not dropped | **contradicted**, see F-02 | submission.int-spec.ts:574 | QA | Verified pass |
| Override dropped when the posting becomes evaluation_failed | none | submission.int-spec.ts:583 (the posting starts as ranked) | QA (excluded → evaluation_failed) | Verified pass |
| Override dropped when the posting becomes hidden | none | **none** | QA (skipped and excluded) | Verified pass |
| Override posting skipped → ranked | none | none | QA | Verified pass (submitted, mark kept) |
| Override posting skipped → ranked → excluded | none | none | QA | Verified pass (submitted) |
| Override posting moves to checking | none (contract silent) | none | QA | Dropped (F-05) |
| Non-override, ranked → skipped, still dropped | criteria-decision r5 | submission.int-spec.ts:1306 | QA | Verified pass |
| Daily cap applies to an override (6th refused, carried over) | daily-cap-and-duplicates.feature cap scenarios (ranked) | none for overrides | QA | Verified pass |
| Global pause and cost pause apply to an override | global-pause.feature (ranked) | none | QA | Verified pass |
| Activation gate and "automatic off" apply to an override | activation-gate.feature (ranked) | none | QA | Verified pass |
| Duplicate (existing application) applies to an override | daily-cap-and-duplicates.feature @ac-6.5 | none | QA | Verified pass |
| Same-company review applies to an override | daily-cap-and-duplicates.feature @ac-6.6 | none | QA | Verified pass |
| Daily run includes overrides with no match evidence, stops at the cap | none | none | QA | Verified pass |
| "anyway" on a posting that already has a non-override Application | none | none | QA | **Observed defect-like behaviour (F-03)** |
| Web: "Prepare documents anyway" on skipped/excluded | **none** (design-spec C-DOC-11 says "ranked posting" only) | application-detail.test.tsx:357 | — | Verified pass (component) |
| Web: no button on checking/evaluation_failed | none | application-detail.test.tsx:372 | — | Verified pass |
| Web: no button on waiting_to_be_checked/not_checked/hidden skipped or excluded | AC-3.8/3.9 (hidden, ranked) | none | qa-apply-anyway.test.tsx | Verified pass |
| Web: ranked keeps the plain label | C-DOC-11 | application-detail.test.tsx:330 | QA | Verified pass |
| Web: 409 application_not_eligible toast (new message) | none | application-detail.test.tsx:380 (ranked) | QA (skipped) | Verified pass |
| Web: 409 posting_hidden / 500 on "anyway" | none | none | QA | Pass: generic C-ERR-2 (F-04) |
| Migration 0025: adds a nullable column, existing rows null, marker | none | slice1-upgrade, boot-marker, stack-feed-migration | QA down/up on a populated db | Verified pass |
| Migration-list specs updated for 0025 | n/a | qa-stack-feed-migration.int-spec.ts **not updated** | — | **Failed, 13 tests (F-01)** |

**Scenarios the change contradicts.** Each still reads as approved behaviour:

- `match-and-ranking.feature:84-91` "Weak-Match postings are never submitted to fill unused cap slots" (@ac-6.4) says "no Application is submitted for that Job Posting". A skipped (weak_core_match) override is now submitted automatically.
- `eligibility.feature:276-281` "Any single violated rule excludes the posting" (@ac-4.9) ends "And no Application is submitted for it". An excluded override is now submitted.
- `daily-cap-and-duplicates.feature:189-195` "A queued posting is evaluated again before it is submitted" (@ac-6.1 @ac-4.9) says the excluded posting gets "no Application is submitted". A queued override that becomes excluded is now submitted.
- prd.r4.md:160: "The assistant never submits to an ineligible or weak-Match posting to fill unused slots." There is no PRD revision for apply anyway.
- design-spec.r4.md:255, :549 and :1031: C-DOC-11 is offered "on a ranked posting". There is no copy key for "Prepare documents anyway", and the `application_not_eligible` message changed without a copy-deck entry.

**`@manual` scenarios touched:** `daily-cap-and-duplicates.feature:510, 515` concurrency. These are not re-executed for overrides. They are pending manual work, and the code path did not change.

## Test cases

| ID | Acceptance ID | Gherkin scenario / criterion | Test path and case | Expected | Type | Observed |
|---|---|---|---|---|---|---|
| TC-001 | contract v1.23.0 | none (contract "Errors") | qa-apply-anyway.int-spec.ts "a visible %s posting is 409…" ×3 | 409, exact v1.23.0 message, no row | integration | pass |
| TC-002 | contract | none | "a visible not_checked posting is refused too" | 409 application_not_eligible | integration | pass |
| TC-003 | AC-3.9 + contract | none for overrides | "a hidden %s posting is 409 posting_hidden…" ×2 | 409 posting_hidden, no row | integration | pass |
| TC-004 | AC 6.5 | "A second Application for the same requisition is refused" | "a second create on a skipped posting…" | 200 created:false, one row | integration | pass |
| TC-005 | contract | none | "an Application created while ranked stays a non-override…" | (contract ambiguous) | integration | pass. Records F-03 |
| TC-006 | contract | none | "a %s override whose posting becomes hidden is dropped" ×2 | posting_closed, no page, not_submitted | integration | pass |
| TC-007 | contract | none | "an excluded override whose posting becomes evaluation_failed is dropped" | posting_closed, no page | integration | pass |
| TC-008 | contract | none | "skipped -> ranked" / "skipped -> ranked -> excluded" | confirmed | integration | pass |
| TC-009 | contract (silent) | none | "…mid re-check (checking) is dropped" | dropped | integration | pass. Records F-05 |
| TC-010 | AC 5.6 | criteria-decision r5 | "a non-override created on ranked whose posting is later skipped…" | posting_closed | integration | pass |
| TC-011 | AC 6.1 | daily-cap scenarios | "the daily cap: a 6th automatic submission that is an override…" | cap_reached, queued, todayCount 5, queuedForTomorrow 1 | integration | pass |
| TC-012 | AC 6.1 | — | "an override counts toward the cap once confirmed" | todayCount 1 | integration | pass |
| TC-013 | AC 10.1 | global-pause.feature | "global pause" / "cost pause" | paused, no page | integration | pass |
| TC-014 | AC 2.5 | activation-gate.feature | "Activation Gate not passed" / "automatic submission off" | refused, no page | integration | pass |
| TC-015 | AC 6.5 | "A requisition recorded as an existing application at setup is refused" | "an existing application … refuses an override as duplicate" | duplicate, no click | integration | pass |
| TC-016 | AC 6.6 | "A posting at a company with an active Application is held for review" | "an override at a company with an active Application…" | blocked same_company_review | integration | pass |
| TC-017 | AC 6.2 | "Queued postings are re-ranked…" | "the daily run picks up overrides…" | 5 submitted, 1 carried | integration | pass |
| TC-018 | migration | none | "down then up: an existing Application survives…" | nullable timestamptz, no default, existing row null, marker present, runtime role can write | integration | pass |
| TC-019 | C-DOC-11 | none | qa-apply-anyway.test.tsx visibility ×7 | label per status; none for waiting/not_checked/hidden | component | pass |
| TC-020 | contract | none | qa-apply-anyway.test.tsx errors ×3 | toasts; button re-enabled | component | pass |
| TC-021 | — | — | existing application-detail.test.tsx (35) | — | component | pass |
| TC-022 | — | — | existing documents, job-criteria, submission, slice1-upgrade and boot-marker int specs | — | integration | pass |
| TC-023 | migration registration | — | existing qa-stack-feed-migration.int-spec.ts | — | integration | **fail, 13 tests** |

## Execution evidence

All commands ran in the worktree root, or in the subdirectory shown, at HEAD c24d4f1, on 2026-10-29 between 11:20 and 11:52 UTC.

| # | Command (workdir) | Exit | Result |
|---|---|---|---|
| 1 | `pnpm install --frozen-lockfile --prefer-offline` (root) | 0 | done |
| 2 | `pnpm build` (packages/contracts). Builds dist so `@eve/contracts` resolves for tsc. Writes only build output | 0 | ok |
| 3 | `npx tsc --noEmit -p tsconfig.json` (apps/api) | 0 | no errors, including the new spec |
| 4 | `npx vitest run --project integration test/qa-apply-anyway.int-spec.ts` (apps/api) | 0 | **1 file, 25/25 passed** |
| 5 | `npx vitest run src/app/__tests__/qa-apply-anyway.test.tsx src/app/__tests__/application-detail.test.tsx` (apps/web) | 0 | **2 files, 45/45 passed** (10 new, 35 existing) |
| 6 | `npx vitest run --project integration test/documents.int-spec.ts test/job-criteria.int-spec.ts test/submission.int-spec.ts test/qa-stack-feed-migration.int-spec.ts test/slice1-upgrade.int-spec.ts test/boot-marker.int-spec.ts` (apps/api) | 1 | **6 files: 5 passed, 1 failed. Tests: 364 passed, 13 failed, 8 skipped** |
| 7 | `npx vitest run --project unit src/db/migrations` (apps/api) | 0 | **5 files, 14/14 passed** |

**New test files** (untracked, worktree only, test code only):

- `apps/api/test/qa-apply-anyway.int-spec.ts`, sha256 `fcf5bc6675aa5d049bc42462a96a56cf00665655138cd9be70affed426c0c639`
- `apps/web/src/app/__tests__/qa-apply-anyway.test.tsx`, sha256 `20584f2da564f5fff0c912a9a7e803b67e6a41abbe44032f41a0fbad66e4a3ab`

Adding these files creates a new candidate if they are committed. The results for c24d4f1's own files do not depend on them.

**Failure detail for run 6.** All 13 failures are in `apps/api/test/qa-stack-feed-migration.int-spec.ts`:

- "exists, is the last migration…" fails with `expected '0025-apply-anyway' to be '0024-alert-feed-candidate-verification'`.
- 11 copy/down-up tests fail with `expected [[…],[…]] to deeply equal [[…]]`: migrating from BEFORE now applies 0024 and 0025.
- The deploy test fails with `corrupted migrations: expected previously executed migration 0025-apply-anyway to be at index 23`.

This matches main's full-suite report.

**Not run by this session:** the full API suite, Playwright e2e and the Docker image smoke (another process owns them), and `@manual` concurrency scenarios.

## Blockers and repair handoff

- **F-01, High, test defect (red required check).** `qa-stack-feed-migration.int-spec.ts` still assumes 0024 is the last migration. The merge renumber (1df4775) updated `stack-feed-migration.int-spec.ts:29-31` with a `<= 0024` filter but not this file. Lines 29-31 build `ALL` from every migration, and the file asserts `.at(-1)` and the list of applied migrations. Required fix: filter `ALL` to migrations up to and including the EPIC-0008 migration, as stack-feed-migration does. The test owner (EPIC-0008 QA authoring) must approve the oracle change. Reproduce with run 6.
- **F-02, High, requirement conflict.** Apply anyway has no PRD acceptance ID, Gherkin scenario, design-spec entry or copy-deck key. It contradicts `match-and-ranking.feature:84-91`, `eligibility.feature:276-281`, `daily-cap-and-duplicates.feature:189-195`, prd.r4.md:160 and design-spec C-DOC-11. The contract alone (v1.23.0) authorizes it, so the approved-behaviour sources disagree. Route to the Gherkin owner and PM authority for a decision and new or revised scenarios. Route the new label and error message to the Designer and Copywriter.
- **F-03, Medium, product behaviour or spec gap.** When a posting's Application was created while it was ranked and the posting is later skipped or excluded, the page shows "Prepare documents anyway". Pressing it returns the existing Application (200) without setting `candidate_override_at`. Code: `documents.repository.ts:119-128` returns the existing row and never updates it. Submission then drops that Application as `posting_closed`, even though the Candidate explicitly chose "anyway". Evidence: TC-005, which records the current behaviour. A decision is needed (Gherkin or PM): either set the override on the existing queued or prepared Application, or hide or relabel the button when an Application exists.
- **F-04, Low, frontend.** `posting_hidden` on create shows the generic "Couldn't prepare the Application. Nothing changed. Try again." toast instead of the contract's posting_hidden message (`use-prepare-application.ts:22-24`). This predates the PR but becomes more reachable now that skipped and excluded postings show a button. Informational.
- **F-05, Low, contract precision.**
  - `not_checked` is refused with `application_not_eligible`, but the contract (api-contract.md:99 and :560) lists only checking, waiting_to_be_checked and evaluation_failed.
  - A queued override whose posting is in `checking` (re-evaluation) is dropped. The contract names only evaluation_failed or hidden as reasons to drop.
  - The behaviour is fail-closed and safe; the contract text should say so.
- **Untested gap (not run):** Activation Gate samples created from an override. `approveSample` refuses an excluded posting (`submission-state.service.ts:156`) but sends a skipped one. Sample candidates are ranked-only (`sample.repository.ts:115`). The intended rule needs Gherkin.

## Edge cases and adversarial scenarios

- A save that skips a posting during "Prepare documents anyway" now yields an override instead of a 409 (job-criteria.int-spec.ts:723 changed). An override can therefore be created without the Candidate seeing the skipped state.
- An override has no `match_evidence` or `eligibility_result` requirement, so ranking treats its coverage as 0. Overrides always queue last behind ranked postings.
- The override mark is permanent. A posting that goes skipped → ranked → skipped stays submittable (TC-008).
- Notification emails and the daily summary use the same "posting closed" reason for dropped overrides. There is no override-specific copy.

## Risk areas

- Changing `isRanked` changes the meaning of every SEC-014 and SEC-017 lock-ordered check. Only the pre-attempt path is tested for overrides; the claim and click paths are not tested specifically with an override.
- The same-company and duplicate rules are unchanged but now apply to postings the Candidate chose for themselves (TC-015 and TC-016 pass).
- Visibility depends on criteria. A Candidate who changes target families can hide an override silently, and the drop is reported only as "posting closed".
- The migration numbering merge already missed one spec (F-01). Other hard-coded "last migration" assertions could break on the next merge.

## Coverage gaps

- No Playwright journey for "Prepare documents anyway" was identified. Main's e2e run passed, but this session did not confirm whether any e2e test covers the new button.
- `@manual` concurrency for override creation alongside a criteria save is covered only by the PR's job-criteria interleaving test.
- Copy and visual review of the outline variant: no Designer review was done.

## Regression safety net

- POST /v1/applications on ranked, skipped, excluded, checking and hidden postings (documents.int-spec, qa-apply-anyway).
- Automatic submission cap, pause, gate, duplicate and same-company rules (submission.int-spec).
- Migration-list specs and boot markers (unit migrations, boot-marker, slice1-upgrade, qa-stack-feed-migration).
- Posting detail Prepare button per status (application-detail.test, qa-apply-anyway.test).

## Definition of done

Not met. F-01 is a failing required check on the candidate, and F-02 is an unresolved requirement conflict. QA verification is not merge or deployment authorization.

## TL;DR

Candidate c24d4f1 (PR #55, apply anyway). The new QA integration spec passed 25/25 against real Postgres. It covers refusals per status, hidden postings, an override's posting changing status or becoming hidden, and the cap, pause, gate, duplicate, same-company and daily-run rules on overrides. The web component checks passed 45/45, including 10 new QA tests. The product logic behaves as contract v1.23.0 describes. Two problems block verification:

- The existing `qa-stack-feed-migration.int-spec.ts` fails 13 tests because the merge renumber missed it (F-01).
- No Gherkin, PRD or design approval exists for apply anyway, and three approved scenarios plus prd.r4.md:160 contradict it (F-02).

Also open: F-03 (Medium), where "anyway" on a posting with an existing ranked-era Application doesn't mark an override, so the Application is still dropped at submission. F-04 and F-05 are Low. The verdict is fail.

Next route: F-01 goes to the test owner and backend, and F-02 to Gherkin and PM, then a fresh QA rerun. Security and the independent code review continue in parallel. Release Manager is not enabled.

## Blockers

BLOCKER[backend-engineer]: F-01. `apps/api/test/qa-stack-feed-migration.int-spec.ts` fails 13 tests at c24d4f1. It asserts 0024 is the last migration and that only 0024 applies from BEFORE, and 0025-apply-anyway breaks both. The merge renumber in 1df4775 missed this spec. Filter `ALL` to migrations up to and including the EPIC-0008 migration; the EPIC-0008 QA test owner must approve the oracle change.
BLOCKER[gherkin]: F-02. No scenario covers apply anyway: creating an Application from a skipped or excluded posting, override submission, drops on evaluation_failed or hidden, and the web button. Approved scenarios `match-and-ranking.feature:84-91`, `eligibility.feature:276-281` and `daily-cap-and-duplicates.feature:189-195` contradict the merged behaviour and need revision or explicit override exceptions.
BLOCKER[product-manager]: F-02. prd.r4.md:160 says the assistant never submits to an ineligible or weak-Match posting. The merged change submits Candidate overrides of exactly those postings, and there is no PRD revision or acceptance ID.
BLOCKER[designer]: F-02. design-spec C-DOC-11 offers Prepare only on ranked postings. The "Prepare documents anyway" outline button and its states have no spec entry.
BLOCKER[copywriter]: F-02. The new copy ("Prepare documents anyway", its accessible name, and the new `application_not_eligible` message) has no copy-deck keys.
BLOCKER[backend-engineer]: F-03. `documents.repository.ts:119-128` returns an existing Application without setting `candidate_override_at`. "Prepare documents anyway" on a posting whose Application was created while ranked therefore leaves it a non-override, and submission drops it as posting_closed. This needs a Gherkin/PM decision on the intended behaviour before the fix.
