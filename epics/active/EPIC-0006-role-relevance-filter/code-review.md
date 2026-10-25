# EPIC-0006 independent code review (step [8])

Reviewer: a fresh independent session. I wrote none of the EPIC-0006 code, tests or specs. I stayed read-only on product code; my only write is this file.

## Findings

### CR-1: evaluation overwrites the store-time Role family with any family, not only lead and management (High, blocking)

- **Where:** `apps/api/src/discovery/posting-verdict.ts:82`, `apps/api/src/discovery/posting-evaluator.ts:117`, `apps/api/src/discovery/discovery.repository.ts:507-511`. The reconcile rule is in `apps/api/src/discovery/rules/ranking.ts:116-120` (`reconcileRoleFamily`), and no production code calls it.
- **Trigger:** a titled posting stored with one family, for example "Senior Backend Engineer" (`backend`) or "Senior Frontend Engineer" (`senior_frontend`), is evaluated. The model returns core responsibilities that match `MANAGEMENT_DUTIES` and no `HANDS_ON` word, for example "Hiring, performance reviews and line management of 6 engineers".
- **What happens:** `assessPosting` calls `classifyRoleFamily(title, core)`, which returns `people_management`. `recordEvaluationOnce` writes that value to the shared `job_posting.role_family` without reconciling it against the stored family. I checked the classifier with `npx tsx`: `Senior Backend Engineer`, `Senior Frontend Engineer`, `Platform Engineer`, `Fullstack Developer` and `DevOps Engineer` each give their own family from `classifyTitle`, and `people_management` from `classifyRoleFamily` with those duties.
- **Impact:**
  - The shared family changes for every holder. A Candidate who does not target `people_management` gets the posting hidden as `off_target` (AC-1.7). A frontend posting also drops from tier 0 to tier 2, so its rank changes (AC-1.4).
  - The data stays wrong: later reads and the 0020 reclassification never correct it.
  - Families that `classifyRoleFamily` decides from the title first (`data_ml`, `solutions_customer`) are not affected. The other families are.
- **Violated requirement:**
  - prd.r3 AC-1.8: "Evaluation may change it only between `technical_lead` and `people_management` … No other evaluation output changes a family."
  - architecture.r1 "Reconciling at evaluation (`posting-verdict.ts`)": `final = (stored ∈ {lead, mgmt} && computed ∈ same) ? computed : (stored ?? computed)`.
  - Gherkin `role-family-catalog.feature:337-362`.
  - backend-spec.md:32 says reconcile is implemented, but nothing calls it.
- **Fix:** read the stored `role_family` in the verdict transaction (`recordEvaluationOnce`) and write `reconcileRoleFamily(stored, assessment.roleFamily)`. An untitled posting has a null stored family and keeps the evaluated value. Add an integration test through the evaluator for the outline at `role-family-catalog:351` and the lead↔management scenarios at `:338` and `:345`.
- **Confidence:** high. This is a direct code read plus a run of the classifier. The missing call site is confirmed with `grep reconcileRoleFamily`, which returns only the definition and `role-family-catalog.spec.ts`.
- **Owner:** backend-engineer.

### CR-2: the AC-1.8 "no other evaluation output changes a family" scenarios have no product-level test (Medium, blocking)

- **Where:** `apps/api/src/discovery/rules/role-family-catalog.spec.ts:148-166` tests `reconcileRoleFamily` alone. No integration test evaluates a stored posting and reads `role_family` back. `test-plan.r2.md:176` reports AC-1.8 as "Verified pass" from `visibility.spec` and integration tests that cover only store-time family (`role-relevance-board.int-spec.ts:288`, `classifier-and-seniority.epic-0006.int-spec.ts`) and the migration (`role-relevance-migration.epic-0006.int-spec.ts:286`).
- **Impact:** the unit test passes against a function that is never wired in, so the gate reported AC-1.8 as covered while the product violates it (CR-1).
- **Fix:** add an integration test in the QA-authored suite. Store each title from `role-family-catalog:357-362`, run the evaluator with a fake gateway that returns the given core items, and assert the stored family. Add the `:338` and `:345` lead↔management cases too. Map them in qa-tests.md.
- **Owner:** qa.

No other blocking finding in the reviewed scope.

### Advisory (non-blocking)

- **A-1 (Low)** `discovery.repository.ts:236-239`, `listPage`: the transaction reads `criteriaRow` and `visibilityContext` as two statements. Under READ COMMITTED, a save that commits between them can make `targetRoleFamilies` in the response differ from the visibility context of that same response. Build the context from the one row already read (`buildVisibilityContext(criteriaOf(row), now)`). This also saves a query.
- **A-2 (Low)** `0020-role-relevance.ts:133,147` selects titled rows with `btrim(title) <> ''`, but the store path uses JS `title.trim()`, which also strips tabs, newlines and Unicode spaces. Titles go through `cleanPostingName`, so this is unlikely to matter. Using the same predicate as `title_folded is not null` would make them agree.
- **A-3 (Nit)** `postings-page.tsx:93`: `page.waitingReason ?? "cost_pause"`. The contract guarantees non-null when the count is above 0, so the fallback can never apply. If it did, it would choose Operator copy for an invitee. Prefer rendering the notice only when `waitingReason` is set.
- **A-4 (Nit)** `worker/discovery-jobs.ts:86`: the JSDoc for `spendTick` now sits above `evaluateJob`. There is also a stray blank line at `:46`.

## Verdict and scope

- **Verdict: `CHANGES_REQUIRED`.** CR-1 is a substantiated defect against an approved AC, and CR-2 is a matching evidence gap.
- **Repository:** job-assistant, worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0006`.
- **Branch:** `epic-0006/role-relevance`.
- **Candidate:** `bb4d6f93016d643ffb269d38823b6ec1ddbe707a`. HEAD is `e3e19f8a`, which adds only `test-plan.r2.md`.
- **Base:** destination `origin/main` = `c01f56b92c1b71f67b78475742ccd0ad5fd974de`. It is an ancestor of the candidate, so merge-base = destination. I reviewed `git diff c01f56b...bb4d6f9`: 200 files, +23824 / −530. Diff sha256 prefix: `0a5896d1681e3c66`.
- **Timestamp:** 2026-10-24T18:23Z.
- **Worktree state:** one untracked file, `apps/api/test/zz-secprobe.int-spec.ts` (mtime 19:13 local). It is not part of the candidate and is probably another session's probe. I excluded it from the review and did not touch it.
- **Reviewed:**
  - every product file under `apps/api/src`, `apps/web/src` and `packages/contracts/src`, plus `docker-compose.yml`, `vite.config.ts`, `preview.html` and `scripts/epic-0006/*`;
  - the changed and removed test assertions (sampled by grep for removed `expect`/`it`);
  - the golden re-captures (`152d023`, `cdd6102`, `0fb4714`) and their commit messages.
- **Not line-reviewed:** the epic markdown artifacts under `epics/` (authority only) and the 844-line `0011-classifier.snap.json` fixture (generated; only its reason was checked).
- **Drift check:** HEAD and the authority hashes were unchanged at the end of the review.

## Standards and spec coverage

- **Rules:** `AGENTS.md`, `.agents/rules/01-…11-*.md`, `CONTEXT.md`.
- **Authority (sha256 prefix):**
  - `prd.r3.md` `bb72ac7962967426`
  - `api-contract.r1.md` `1ac5770039dbf351`
  - `architecture.r1.md` `5accf31b2b5be780`
  - `design-spec.r2.md` `b7fc814adc7d70ca`
  - `copy-deck.r1.md` `da3e7a3237772c93`
  - `test-plan.r2.md` `464653058e25001d`
  - Gherkin r6, whole folder.
- **Checked and conforming:**
  - **Visibility, one module.** `discovery/visibility.ts` has `hiddenReasonSql`, `visibleSql` and the TS `hiddenReason`. They use the same order and the same predicates: untitled is never off-target; `is not distinct from 'entry'` matches TS `=== "entry"`; the cutoff is `posted_at < startOfWatDay(now) − 60 d`. Age 60 is visible and age 61 is hidden. The WAT offset is a fixed +1 h. `ageDays` rounds the difference of WAT day starts, so 30, 31, 60 and 61 land correctly. Every reader imports this module: list, count, aggregate, ranks, detail, paste, Check again, evaluator gate, `waitingIds`, submission `isRanked`, sample candidates, `createIfRanked`, `makeSample` and the daily summary. No rule is duplicated outside the module. The migration's frozen SQL copy is intentional (it imports nothing from the app). `visibility-agreement.int-spec.ts` covers SQL/TS agreement.
  - **Posted-date parsing (AC-5.2–5.4).** Fields per source match the AC-5.2 table: Greenhouse `first_published`→`updated_at`, Lever `createdAt` ms, Ashby `publishedAt` (`updatedAt` accepted), Himalayas `pubDate` s, Remote OK `date`→`epoch` s, Remotive `publication_date` with no offset read as UTC, WWR RFC 822 by regex. Date-only values are 00:00 WAT. Calendar values are validated with no rollover. Values before 2000-01-01 WAT and more than 24 h ahead are undated; up to 24 h ahead is clamped to the read moment. Raw source values are never stored. A remote board's date is tried before the ATS date.
  - **Backfill.** `UPDATE … WHERE posted_at IS NULL`, so a stored date is never overwritten. Only the run's own Candidate's `not_checked` row is claimed when the backfill makes it visible (AC-5.8). A known pasted link does no fetch.
  - **Tenancy.** Every query runs under `tenant.run` with an explicit `candidate_id`. Check again cannot name rows or a Candidate (strict body). The cross-Candidate registry gained `check-again`. The worker checks `candidateId` (UUID, identity, `evaluationAllowed`) before any spend, and old `{postingId}` jobs fall back to the Operator.
  - **Check again atomicity.** One transaction: criteria `FOR SHARE`, `UPDATE … RETURNING` claim of visible `evaluation_failed`/`not_checked` rows, and transactional `boss.insert` (via `fromKysely(trx)`) for the Operator only. `movedTo` comes from the same `evaluationAllowed` rule. `evaluation_failure` stays stored, and the response sends null while the row is checking. Toast order is `queued === 0`, then `movedTo`.
  - **`not_checked` transitions.** A hidden row starts `not_checked`; pre-filter and manual-system skips keep their state. The evaluator gate maps `checking` + kind → `evaluation_failed`, `checking` → `not_checked`, and leaves waiting and failed rows unchanged. `spend.tick` releases visible waiting rows only. The gate runs before the cost-pause check. The D13 defer runs first, per the threat model.
  - **409 `posting_hidden`.** The message is byte-exact. The order is not held 404 → hidden 409 → not ranked 409. The sample route checks 404 first, then hidden.
  - **Daily summary.** The skipped and failure lists use `visibleSql` with a context at the end of the summary's WAT day (`cef530e`).
  - **Migration 0020.**
    - Additive columns with CHECKs.
    - The status check is looked up by definition, and the migration refuses unless exactly one matches.
    - Defaults come from `ADD COLUMN … DEFAULT`.
    - Reclassification runs in one `unnest` batch, with core items read under the Operator setting, and the setting is reset afterwards.
    - Markers are written only for titled rows. Statuses, skips and evidence are untouched.
    - It logs per-Candidate hidden counts and records the marker last.
    - It runs inside the migrator's single transaction, so a failure rolls back the whole migration. It is not re-runnable by design (marker plus Kysely bookkeeping).
    - `down` is dev-only and lossy as documented.
  - **Scope.**
    - The only non-epic files are `docker-compose.yml` (AC-7.2 worker env, as the contract states) and the dev-only preview plugin (`apply: "serve"`, gated on `EVE_PREVIEW=1`, `noindex`).
    - `152d023` re-captures five `roleFamily` values that follow from AC-1.3, with a per-row reason. Ranked order is unchanged.
    - Both codemods are idempotent and add only fields required by v1.18.0: migrated-default criteria fields, and ATS fixture dates within 60 days so the old tests keep their meaning under AC-5.5.
    - Changed assertions in older tests follow from AC-1.7, AC-3.2 or v1.18.0 fields, each with a comment. I found no weakened assertion without a stated reason.
  - **Frontend.**
    - The Check again panel is above the tabs and shows when `recheckableCount > 0`. The button name has no count. The confirm button is filled and not destructive. Pending keeps focus (`aria-disabled`). A refusal keeps the dialog open with the confirm button focused. Focus moves to the active tab when the panel leaves.
    - The hidden-counts line uses AC-3.4 order and no serial comma, and has no link in the all-hidden state.
    - The detail notice links to Job criteria only for setting reasons. Prepare is not rendered when hidden.
    - The paste line replaces the toast when the posting is hidden.
    - The age label shows from 31 days, as `<time dateTime=postedOn>`.
    - The 13 family checkboxes use the legend as the group name and have no live error region.
    - The waiting-notice copy follows `waitingReason`.
    - Copy strings match `copy-deck.r1.md`, enforced by `relevance-copy.test.ts`.
- **Gap:** AC-1.8 (evaluation path) does not conform (CR-1) and has no product test (CR-2). I did not re-verify design pixel fidelity; Designer review [6b] owns that.

## Verification

- **Local runs (exact candidate tree, clean except the excluded untracked file):**
  - `cd apps/api && npx vitest run --project unit --maxWorkers=4 src/discovery/visibility.spec.ts src/discovery/rules/role-family-catalog.spec.ts src/discovery/sources/posted-date.spec.ts src/db/migrations/0020-frozen.spec.ts`: exit 0, 4 files, 201/201.
  - `npx tsx -e '…classifyTitle / classifyRoleFamily…'` (read-only import of `ranking.ts`). This is the CR-1 evidence:
    - `Senior Frontend Engineer`: `senior_frontend` → `people_management`
    - `Senior Backend Engineer`: `backend` → `people_management`
    - `Platform Engineer`: `platform_engineering` → `people_management`
    - `Fullstack Developer`: `fullstack` → `people_management`
    - `DevOps Engineer`: `devops_platform` → `people_management`
    - The four rows of the `role-family-catalog:357-362` table keep their family by coincidence: the classifier decides them from the title first, or their duties contain a hands-on word.
- **QA evidence used as a lead:** `test-plan.r2.md`, bound to tree `38be562` = `bb4d6f9`. It reports typecheck, lint, api unit 3938, web 2295, contracts 730, integration 2320/2320 and the e2e checks all passing. I did not re-run the full suites. No CI run exists for this SHA; the evidence is local.
- **Manual checks still pending (from QA):** AC-8.6, AC-9.1 VPS p95, `hidden-postings-board:534`.

## Risks and handoff

- `BLOCKER[backend-engineer]: CR-1; reconcile the evaluated Role family with the stored one in the verdict transaction (only lead↔management may change, untitled takes the evaluated family); evidence posting-verdict.ts:82 → discovery.repository.ts:510 writes classifyRoleFamily(title, core) directly, reconcileRoleFamily has no caller, classifier run above.`
- `BLOCKER[qa]: CR-2; add evaluator-level integration tests for role-family-catalog:338, :345 and the :351 outline (including a non-lead title with management-only duties, e.g. "Senior Backend Engineer"), and correct the AC-1.8 row in the test plan; evidence test-plan.r2.md:176 claims a pass from tests that never exercise evaluation.`
- **Rerun scope after the fix:** backend unit and integration for discovery and evaluation, the QA gate on the AC-1.8 group plus the regression net, Security reuse (the fix changes no boundary), and a fresh review of the delta. No frontend, contract or migration change is expected.
- **Residual risk:** none found beyond CR-1. Data written by evaluations before the fix only exists in test databases. The live DB is at 0015 and is not migrated in this run.
- This verdict grants no merge or deploy permission.

## TL;DR

`CHANGES_REQUIRED` on `bb4d6f9`. Visibility, posted dates, backfill, tenancy, Check again, migration 0020, the daily summary, scope and the frontend conform. One defect: evaluation writes `classifyRoleFamily(title, duties)` straight to the shared `role_family`, and the AC-1.8 `reconcileRoleFamily` is never called. Any titled posting whose duties read as management-only becomes `people_management`, and that can hide it or change its rank. The QA evidence missed it because only the unused function is tested. Next step: backend repair plus a QA test, then a delta review.
