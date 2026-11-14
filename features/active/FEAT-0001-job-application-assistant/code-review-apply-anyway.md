# Independent code review: PR #55 "Apply anyway"

Reviewer: fresh independent reviewer (not the implementer). Read-only. Nothing was edited, staged or committed in the source tree.

## Findings

### CR-AA-01: High, blocking. The migration renumber missed `qa-stack-feed-migration.int-spec.ts`, so 13 integration tests fail on main

- **Evidence:** `apps/api/test/qa-stack-feed-migration.int-spec.ts:29` builds `ALL` from the unfiltered `migrationsFor(...)`, so it now includes `0025-apply-anyway`. `:69` expects `migrateToLatest` from `BEFORE` to apply only `[[NAME, "Success"]]`, but 0025 is applied as well. `:90` asserts `Object.keys(ALL).sort().at(-1)` is `NAME` (`0024-alert-feed-candidate-verification`), but the last key is now `0025-apply-anyway`.
- **How the gap arose:** merge 1df4775 updated the sibling specs. `stack-feed-migration.int-spec.ts:30` filters `ALL` to `<= 0024`, `:242` expects both migrations, and `:272` changed `at(-1)` to `toContain`. The parallel QA spec was not updated.
- **Corroboration:** the coordinator's full run at c24d4f1 reported 13 failures, all in this file (board message, 246/247 files). I confirmed the cause by reading the file at c24d4f1. I did not run the file, because it needs the shared Postgres that the full suite is using.
- **CI:** CI on PR #55 and on the push to main (runs 40780271640 and 40780460705) never started. GitHub reported "recent account payments have failed". The PR was merged without CI evidence.
- **Impact:** main is red. A later migration will hit the same `at(-1)` assumption.
- **Fix:** filter `ALL` to `<= NAME`, as `stack-feed-migration.int-spec.ts:30` does, or assert `toContain` plus the ordering.
- **Owner:** backend-engineer, with QA, since this is a QA-authored spec.
- **Confidence:** high.

### CR-AA-02: High, blocking (authority). Automatic submission to excluded and weak-Match postings contradicts approved PRD and domain rules, and is approved only in a contract changelog row

- **What the code does:** `apps/api/src/submission/submission.repository.ts:22-25`, `:369` and `submission.service.ts:170` let the assistant automatically submit a queued override whose posting is `excluded` (a violated Eligibility rule, `posting-verdict.ts:97`) or `skipped` (for example `weak_core_match`).
- **Approved rules it conflicts with:**
  - `prd.r4.md:7`: "the assistant submits only to postings whose Eligibility has no violated rule".
  - `prd.r4.md:160`: "never submits to an ineligible or weak-Match posting".
  - `prd.r4.md:204`: "Eligibility exclusions live in backend code. Tests show they hold."
  - `CONTEXT.md:137`: "Apply on a strong core Match".
  - `EPIC-0004 prd.r3.md:131` (AC 5.8): a queued Application whose posting is no longer ranked is dropped.
- **Where the change is approved:** only in `api-contract.md:99`, `:560-561` and `:906` (the v1.23.0 changelog). No PRD, Gherkin file, design spec or copy deck in the repository mentions "apply anyway", a Candidate override, or "Prepare documents anyway" (searched across `epics/**`, `CONTEXT.md` and `docs/`). `design-spec.r4.md:255`, `:549` and `:1031` (C-DOC-11) still restrict "Prepare documents" to ranked postings.
- **Tests that now assert the opposite of old behaviour, justified only by the contract changelog:**
  - `apps/api/test/job-criteria.int-spec.ts:723-744` (the create racing a skip is now 201, not 409), `:812-829` (insertOnce now inserts a skipped posting) and `:840-852` (201 always).
  - `apps/api/test/documents.int-spec.ts:194-210` (skipped and excluded now 201).
  - `apps/web/src/app/__tests__/application-detail.test.tsx:357-376`.
- **Impact:** a product decision that loosens a stated PRD invariant ("Eligibility exclusions") entered without PRD, Gherkin or design approval. The new button style and copy have no design or copy-deck source.
- **Fix:** record the Candidate's decision in a PRD revision that amends `prd.r4.md` AC 7, 160 and 204, EPIC-0004 AC 5.8, and `CONTEXT.md`. Add Gherkin and design-spec and copy-deck entries for the "Prepare documents anyway" button and its copy. Alternatively, restrict overrides to non-automatic (manual) handling.
- **Human decision owner:** the Candidate, through the product-manager.
- **Confidence:** high.

### CR-AA-03: Medium, advisory. "Apply anyway" does nothing for an Application that was created while the posting was ranked

- **Trigger:** the Candidate prepares a ranked posting, so `candidate_override_at` is null (`documents.repository.ts:112`). A criteria save then skips the posting. The detail page now shows "Prepare documents anyway" (`posting-detail-page.tsx:103`, `:131`).
- **What happens:** clicking the button reaches `insertOnce`. The insert conflicts and returns `created: false` (`documents.repository.ts:116-128`), and `candidate_override_at` is never set. Queuing then succeeds (`submission-state.service.ts:182-198` has no status check), and the Application is dropped at claim with the `posting_closed` / `queued_posting_dropped` event.
- **Impact:** the button implies an override that never happens. The daily summary then says "posting closed" for a posting that is still open. This literally matches the contract ("one *created* from a skipped or excluded posting"), but the UI and the outcome are misleading.
- **Fix:** in the conflict branch, set `candidate_override_at` when the existing row's posting is not ranked. Alternatively, do not show "anyway" when an Application already exists.
- **Owner:** backend-engineer and frontend-engineer.

### CR-AA-04: Medium, advisory. The sample path still refuses excluded overrides, which the contract and tests do not cover

- **Evidence:** `submission-state.service.ts:155-158` still marks an approved sample `not_submitted` when `candidate_posting.status === "excluded"`, and it ignores `candidate_override_at`.
- **Trigger:** before the gate, the Candidate prepares an excluded posting with "apply anyway" and makes it a sample (`makeSample` checks only `hidden`, `:126`). Approving it then reports the violated-rule refusal.
- **Assessment:** this may be the correct outcome under `activation-gate.feature:119-131` (samples obey Eligibility), but the contract's v1.23.0 row does not state it, and the automatic path and the sample path now disagree. Skipped overrides, on the other hand, are submitted as samples (only `excluded` is checked).
- **Fix:** decide the rule explicitly as part of CR-AA-02 and add a test.
- **Owner:** backend-engineer and product-manager.

### CR-AA-05: Low, advisory. A transient re-check drops an override, and `not_checked` is undocumented

- **Evidence:** `isSubmittableStatus` (`submission.repository.ts:22-25`) returns false for `checking`, `waiting_to_be_checked` and `not_checked`. A queued override whose posting is being re-evaluated at claim time is dropped permanently.
- **Contract gap:** `api-contract.md:561` names only `evaluation_failed` or hidden as reasons for a drop. `api-contract.md:560` lists the 409 statuses as `checking`, `waiting_to_be_checked` and `evaluation_failed`, but `not_checked` (`packages/contracts/src/discovery.ts:87`) also returns `application_not_eligible` (`documents.repository.ts:89`). The error message "still being checked or couldn't be checked" does fit it.
- **Fix:** document `not_checked` in the contract, and decide whether a transient status should drop the override.
- **Owner:** backend-engineer.

### CR-AA-06: Low, advisory. The MSW create handler does not model the contract

- **Evidence:** `apps/web/src/shared/testing/documents-api.ts:164` decides eligibility from the test-supplied `rankedPostingIds`, not from the posting status. The skipped and excluded web test passes only because it injects `rankedPostingIds: [posting.id]` (`application-detail.test.tsx:363`).
- **Impact:** the frontend tests cannot catch a mismatch between status and outcome.
- **Fix:** derive acceptance from the status: accept ranked, skipped and excluded; return 409 for the others.
- **Owner:** frontend-engineer.

### CR-AA-07: Low, advisory. Missing negative and edge tests

The tests do not cover:

- A hidden skipped or excluded posting refused with `posting_hidden`. The code is correct: `documents.repository.ts:88` checks hidden before status, and `:115` applies `visibleSql`.
- A hidden override dropped at claim. The code is correct: `submission.repository.ts:369`.
- An override whose posting becomes ranked and then skipped again.
- The pre-attempt (`dropQueuedUnlessRanked`) and final pre-click (`markSubmitting`, `:448`) checks for an override. Only the end-to-end `submit` happy path is tested (`submission.int-spec.ts:574-590`).

The interleaving test at `job-criteria.int-spec.ts:840-852` no longer checks whether `candidate_override_at` matches which side won the race.

**Owner:** backend-engineer and QA.

### CR-AA-08: Low, advisory. Migration rollback and mixed-version behaviour

`0025-apply-anyway.ts:24` is additive and nullable, and it records its marker. That part is correct. Two risks:

- `down` (`:29-30`) silently discards override marks, after which queued overrides are dropped.
- During a rolling deploy, the previous image drops queued overrides, because it reads only `status = 'ranked'`.

Both are acceptable if they are documented. **Owner:** devops.

### Claims verified true at c24d4f1

- **Column:** a nullable `application.candidate_override_at` (`0025-apply-anyway.ts:24`, `schema.ts:443-444`).
- **Create:** POST accepts ranked, skipped and excluded. Non-ranked postings get `candidate_override_at` (`documents.repository.ts:32-36`, `:89`, `:112`, `:115`). Checking, waiting and evaluation_failed still return 409.
- **Lock order:** unchanged. The criteria row is taken FOR SHARE (`documents.repository.ts:77`) before the posting read. The insert's `CASE` reads the same `cp.status` in the same statement under the same lock, so the override flag always matches the status that was decided.
- **Submission checks:** all three use `isSubmittableStatus`: claim (`submission.repository.ts:183` to `:369`), pre-attempt (`:342-344`) and final pre-click (`:448`). The service-level pre-check (`submission.service.ts:170`) uses it too.
- **Ranked to skipped:** a ranked Application whose posting becomes skipped is still dropped, because its override is null.
- **Override to ranked:** an override posting that later becomes ranked is submitted.
- **Hidden postings:** refused at creation and dropped at submission.
- **Renumbering:** consistent in `index.ts:64`, `schema-markers.ts:14`, `index.spec.ts`, `qa-migration-numbers.spec.ts`, `boot-marker`, `database`, `slice1-upgrade`, `multi-candidate-migration`, `qa-migration-seed`, `qa-hiring-isolation` and `stack-feed-migration`. `qa-stack-feed-migration` is the exception (CR-AA-01).
- **Error message:** identical in `api-exception.ts:82`, `copy.ts:61`, `contract-handlers.ts:49` and `api-contract.md:99`.
- **Web button:** the outline "Prepare documents anyway" button is shown on skipped and excluded postings (`prepare-documents-button.tsx:24-32`, `posting-detail-page.tsx:103`, `:131`).

## Verdict and scope

- **Verdict:** `CHANGES_REQUIRED`. CR-AA-01 is a substantiated test failure on main. CR-AA-02 is a substantiated conflict with approved requirements.
- **Repository:** Sambalicious/eve.
- **Base selection:** the merge commit's first parent, as the request specified. Destination: `main`.
- **Commits:**
  - base: `d21e81c026e2bdc4fe217f9fa296d3cfbc66606a`
  - head: `c24d4f188d96f897e0129e2a7b98a082f07ec332` (merge of PR #55)
  - PR commit: `b8ddf5b43c720dd8b87badcc9c2ad2aa358b39b9`
  - merge with main: `1df47755e70dabd2196061cd84f02ef94da67382`, which is the PR head
  - `git diff 1df4775 c24d4f1` is empty.
- **Reviewed:** 2026-10-29 (UTC).
- **Diff:** all 27 changed paths reviewed (`git diff --stat d21e81c c24d4f1`: 204 insertions, 66 deletions). No binary or generated files.
- **Dirty tree:** the local working tree is at 1df4775 and has unrelated uncommitted landing-page changes. Every file was read with `git show c24d4f1:<path>`, so no dirty state affects this review.
- **Context read beyond the diff:** `submission-state.service.ts`, `visibility.ts`, `notification.repository.ts`, `documents-api.ts`, `use-prepare-application.ts`, `qa-stack-feed-migration.int-spec.ts` and `packages/contracts/src/discovery.ts`.
- **Final drift check:** `git rev-parse c24d4f1` is unchanged, and so is the contract at c24d4f1.

## Standards and spec coverage

- **Rules:** `AGENTS.md` (role activation policy) and `CONTEXT.md`. Neither `apps/api` nor `apps/web` has an `AGENTS.md` at c24d4f1.
- **Specifications consulted:** `api-contract.md` v1.23.0 rows (lines 99, 560-561, 906); `prd.r4.md` (lines 7, 144-146, 160, 204); `design-spec.r4.md` C-DOC-11; EPIC-0001 `gherkin/*.feature` (`activation-gate.feature:119-131`, `daily-cap-and-duplicates.feature:180`); EPIC-0002 `job-criteria-in-preferences.feature:632-668` and `job-postings-per-candidate.feature:411`, `:982`; EPIC-0004 `prd.r3.md` AC 5.8.
- **Gaps:**
  - No approved PRD, Gherkin or design source exists for apply anyway (CR-AA-02).
  - The EPIC-0002 Gherkin drop scenarios still hold for non-override Applications.
  - No Gherkin covers override Applications.

## Verification

- **CI:** none for the exact SHA. Runs 40780271640 (PR) and 40780460705 (main push) did not start, because of an account billing failure.
- **Local, executed:** `npx vitest run src/db/migrations/index.spec.ts src/db/migrations/qa-migration-numbers.spec.ts` in `apps/api`. The working tree at 1df4775 has a tree identical to c24d4f1 for `apps/api`, with no dirty `apps/api` files. Exit 0, 4/4 passed.
- **Not run:** the integration specs, which need the shared Postgres used by the concurrent full run.
- **Coordinator evidence (not independently rerun):** the full API run had 246/247 files passing, with 13 failures in `qa-stack-feed-migration.int-spec.ts`. Playwright had 276/276 passing, and the image smoke test passed. I confirmed the failure cause by reading the source.
- **Still required:** QA gate and Security review of the candidate. A manual check of the outline button against the design system cannot be done until a design-spec entry exists.

## Risks and handoff

- **Residual risk:** automatic submission to postings that violate Eligibility rules (CR-AA-02) is live on main.
- **Routing:**
  - CR-AA-01 to backend-engineer.
  - CR-AA-02 to the Candidate and product-manager for a decision, then designer and copywriter for the spec and copy, then gherkin for the scenarios.
  - CR-AA-03, CR-AA-04 and CR-AA-05 to backend-engineer, frontend-engineer and product-manager.
  - CR-AA-06 to frontend-engineer. CR-AA-07 to QA. CR-AA-08 to devops.
- This review grants no merge or deploy approval. Release Manager is not enabled.

## Blockers

- `BLOCKER[backend-engineer]: CR-AA-01. Update apps/api/test/qa-stack-feed-migration.int-spec.ts:29, :69 and :90 for 0025-apply-anyway (filter ALL to <= NAME, as stack-feed-migration.int-spec.ts:30 does); 13 tests fail at c24d4f1.`
- `BLOCKER[product-manager]: CR-AA-02. Apply anyway (automatic submission to excluded or weak-Match postings, submission.repository.ts:22-25) contradicts prd.r4.md:7, :160 and :204, CONTEXT.md:137 and EPIC-0004 AC 5.8, and is approved only in the api-contract.md v1.23.0 changelog. Record the Candidate's decision in a PRD revision, with Gherkin, design-spec (C-DOC-11) and copy entries, or restrict overrides.`

## TL;DR

`CHANGES_REQUIRED` for PR #55, merged as c24d4f1 (base d21e81c). The implementation matches the v1.23.0 contract:

- Locking order is unchanged.
- The override flag is set atomically with the status read.
- All three submission checks honour the override.
- Hidden postings are refused.
- The error message matches across the api, the contract, web copy and MSW.

Two problems block it:

- The merge renumber missed `qa-stack-feed-migration.int-spec.ts`, and 13 tests fail on main. CI never ran.
- The feature lets the assistant automatically submit to excluded and weak-Match postings. The approved PRD and `CONTEXT.md` forbid that, and only a contract changelog row approves it. No PRD, Gherkin or design spec does.

Next steps: backend fixes the spec, and the Candidate and product manager decide and record the override rule. QA and Security gates are still required.
