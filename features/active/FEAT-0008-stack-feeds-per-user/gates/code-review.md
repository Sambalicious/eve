# EPIC-0008 independent code review

Reviewer: fresh independent code-review session (`.agents/skills/code-review/SKILL.md`). I authored none of the candidate, its specs or its tests. Read-only: no file in the candidate was edited, staged or checked out.

## Findings

No blocking findings were identified in the reviewed scope. Five advisory findings follow (no `BLOCKER[...]` tags).

### CR-E8-01 (Low, advisory): the summary reads the basis column, which the contract says it never selects

- Location: `apps/api/src/stack-posts/stack-posts-summary.ts:129`, via `ownStackRecordIn` (`apps/api/src/stack-posts/stack-posts.repository.ts:322-329`).
- Trigger: every daily summary build. `ownStackRecordIn` selects `verified_on`, `verification_basis` and `updated_at`; the summary uses only `!== null`.
- Impact: none observable. The basis is read into memory inside the summary `CandidateTx` and discarded. It never reaches the payload; `daily-summary-stack-gate.int-spec.ts:294` (DSS:161) and `qa-stack-feed-summary.int-spec.ts:292` prove no basis in the email.
- Cause: `api-contract.md:280` and threat model T8-9 say "never selects `verification_basis`", but `api-contract.md:285-292` and architecture also name `ownStackRecordIn` as the summary's helper. The contract contradicts itself, and the code follows the helper line.
- Fix (optional): a `select candidate_id` existence read in the summary, like the Hiring line beside it, or correct the contract sentence. Owner: backend-engineer (code) or the contract owner (wording).

### CR-E8-02 (Low, advisory): Candidates without a record never get retention, so "These posts stay until they age out" is not true for them

- Location: `apps/api/src/stack-posts/stack-posts-reader.ts:44` (skip before `applyRetention` at `:74`); copy `apps/web/src/entities/stack-post/model/copy.ts` `postsUnverifiedNote` (C-SP-POSTS-UNVERIFIED-NOTE).
- Trigger: an invitee with legacy feeds and posts and no Stack posts record (OD-7, OD-D4). Each run ends `skipped_unverified` before retention.
- Impact: her posts never age out (90-day and 2,000 caps are not applied), and her `stack_post_run` rows are never pruned (4 per day per Candidate, now for every active Candidate rather than only the Operator). The note says the posts "stay until they age out".
- Cause: pre-existing EPIC-0005 skip order, kept by AC 3.2 and mirrored by the Hiring reader. EPIC-0008 extends it from the Operator to every Candidate and adds copy that promises ageing out.
- Not a contract violation (AC 3.2 fixes the order). Volume is small. Fix options for a follow-up: apply retention on the skip paths, or reword the note. Decision owner: product owner; implementation backend-engineer or copywriter.

### CR-E8-03 (Low, advisory): E8-24's "Verified" exemption is broader than needed

- Location: `apps/e2e/tests/stack-feeds-per-user.epic8.spec.ts:488`.
- Trigger: any recorded-state region scan. The retired label "Verified" is skipped whenever "Permitted use recorded" appears anywhere in the region.
- Impact: in recorded states the "Verified" retired-slot check is vacuous, so a reintroduced "Verified" badge next to the recorded line would pass E8-24. No current string in the region contains "Verified" (case-sensitive), so the exemption guards against nothing I could find. Residual coverage exists: `stack-feeds-per-candidate.test.tsx:633` asserts the `verifiedBadge`/`verifyRecord` copy keys are gone, and the design review regex scan found 0 hits.
- The other exemption on the same line (stripping exactly `SP8.feedsDesc` and `SP8.notVerifiedMessage` before the "Google Alerts feeds" check) is correct: both are approved deck strings (copy-deck lines 59 and 96), whole-string removal only, and QA r1's probe showed the standalone label is still caught. Not a weakening.
- Fix (optional): drop the `retired === "Verified"` clause, or match `/\bVerified\b/` per element. Owner: qa.

### CR-E8-04 (Low, advisory): contract map row for `stack-feed-scheduled-reads:296` is stale against BE-9

- Location: `epics/active/EPIC-0008-stack-feeds-per-user/api-contract.md:510` ("EPIC-0005 removal handling unchanged"); code `stack-posts-reader.ts:55`.
- BE-9 adds a `feedExists` read before each feed's first request. Behaviour is correct and stricter (SFS:296: no request after removal; `stack-feed-scheduled-reads.int-spec.ts` asserts 0 requests). It costs one indexed primary-key read per feed per run, bounded by 10 feeds per Candidate. Recorded in `overnight-decisions.md` BE-9 and QA QG-5. Only the map row needs updating. Owner: contract owner (backend-engineer, contract task).

### CR-E8-05 (Low, advisory): copy step in 0022 has no lock against a concurrent old-api write

- Location: `apps/api/src/db/migrations/0022-alert-feed-candidate-verification.ts:49-56`.
- Trigger: an old-image api writing the legacy row for the first time between the `count(*)` and the `insert … select` (READ COMMITTED). Only possible if the old api is serving during `migrate` and the Operator has never recorded before.
- Impact: the Operator gets no copy and must record once. With an existing row (the normal case), an update in that gap is copied at the insert's snapshot or the earlier value is copied; both are the Operator's own text.
- Threat model SEC-E8-04 recommended `lock table alert_feed_verification in share mode` before the count; it was not taken. Compose ordering (AR-12) makes the window practically empty. Owner: backend-engineer (optional).

## Verdict and scope

**Verdict: PASS.** Independent review completed for the recorded candidate. No blocking findings. Required verification evidence (QA gate r2 on the exact head SHA) is present and checked. Five Low advisory observations remain. This is not merge, deploy or release approval and does not replace Security candidate review.

- Repository: `job-assistant`, worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0008`.
- Branch `feat/epic-0008-stack-feeds-per-user`. Head `0606f05877279578153d6d624aa4c254ec1bd9a1`.
- Base semantics: branch review against intended destination `origin/main`. Destination SHA `d5dbf1b98b52b2534f1b690ca0c0badd4c50f5a3`; merge-base is the same SHA (`git merge-base HEAD origin/main`).
- Working tree clean (`git status --porcelain` 0 lines). Diff `origin/main...HEAD` sha256 `5e6a54cdeea337ff136a45df2973121e94c3c8e075aa5ff0fc303ff34c8f51a4`; 91 files, +12,038 / −437.
- Timestamp: 2026-10-28T08:26Z. Final drift check: HEAD unchanged, tree clean.
- Reviewed in full: every `apps/api/src`, `apps/web/src` (non-test) and `packages/contracts` hunk; the migration and its registration; every rewritten EPIC-0005/0007 test hunk in `apps/api/test` and `apps/web/src/app/__tests__`; e2e support and the EPIC-0007 e2e seed changes; E8-24.
- Sampled, not read line by line: the new QA/backend integration suites (`stack-feed-*.int-spec.ts`, `qa-stack-feed-*.int-spec.ts`, ~5,500 lines), the new web suite and the e2e spec beyond E8-13/E8-24. I read their describe/it structure, key assertions and harness helpers. Spec documents under `epics/` were read for authority, not reviewed as code.
- No binary or generated files in the diff.

## Standards and spec coverage

Rules: `AGENTS.md` (role, cost, gate policies), `CONTEXT.md`, `DESIGN.md`. Authority (all owner-provisional per `overnight-decisions.md`; EPIC-0007 D12/D15 owner-confirmed): `prd.md`, `gherkin/` r1, `architecture.md`, `api-contract.md` v1.21.0, `design-spec.md`, `copy-deck.md`, `threat-model.md`.

Checked against focus areas:

- **Migration 0022.** Table, columns, check, cascade and policy text match `hiring_feed_verification` (0021/0017 `CURRENT_CANDIDATE`). ENABLE + FORCE RLS. Copy only when `operators.rows.length === 1` and legacy count `=== 1`; Operator id bound through the `sql` template; `set_config(..., true)` transaction-local, reset after; in-database `insert … select`, so values are byte-identical; state not checked (GH-3). Marker recorded last. `down` deletes the marker and drops only the new table. Numbering: `index.ts`, `SCHEMA_MARKERS`, `index.spec.ts`, `qa-migration-numbers.spec.ts` and `boot-marker` all moved to 0022; no gap. Grants come from `grantRuntimeAccess` (all tables) and `grantBackupAccess`. Legacy table untouched; removed from `Database`. Conforms (see CR-E8-05).
- **isOperator removal and role leaks.** All three checks and `StackPostsRepository.isOperator`/`StackPostsService.isOperator` removed. `grep -i operator|role` over `stack-posts/`, `features/manage-alert-feeds`, `pages/stack-posts`, `entities/stack-post` (non-test) returns nothing. Separation guards (a)-(d) added and pass. The `discovery.repository.ts` change is a comment only. Remaining `asOperator` uses are other jobs (summary recipient unchanged per contract).
- **Own-row reads.** `ownStackRecordIn` filters `candidate_id` explicitly at GET (`feedsWithVerification`, now one transaction), PUT read-back, registration pre-check (`register` → `verification()`), locked re-check, reader and summary. No reference to `alert_feed_verification` in `src/` outside migrations.
- **Registration lock (AR-4).** `FOR UPDATE` on the shared row dropped; advisory lock then plain own-row read, then limit, duplicate, in_other_list. Correct because no route deletes a record (documented in code and contract). Race tests: SRG:168/177/184/193 and the 503 lock-timeout case rewritten to hold the per-Candidate lock.
- **Per-Candidate read and failure isolation (AR-10).** `runStackReads` mirrors `runHiringReads`: `eachCandidate` scope, active check, own try/catch, `safeErrorSummary` log with id only, `"failed"` entry. Whole-loop failure held and rethrown after the Hiring loop; per-Candidate failures resolve the job. Unit tests cover order, not_active, isolation, whole-loop failure, re-check per run, overrun count, cron/singleton registration. Integration HAF:783 rewritten to assert the `"failed"` entry and resolution.
- **BE-9.** Correct and bounded (CR-E8-04 doc only).
- **Summary gating.** `verified` name/type kept; email code and the golden snapshot (`__golden__/stack-posts.snap.json`, `stack-posts-regression.spec.ts`) are unchanged in the diff, so output is byte-identical for a given `verified`. Matrix and legacy-row-ignored tests present (see CR-E8-01).
- **Web.** States S1 (not recorded / not recorded with feeds read-only / recorded date-only + Update), S2 dialog help and strings, S3 note and empty state, pause note; strings match `copy-deck.md`. Stack 409 now refetches (FE-3). No role input. Design review PASS at `6f83aab`; web is unchanged since (`git diff 9db7488..0606f05` outside `apps/e2e` is empty).
- **Shared focus hook.** `use-permitted-use-dialog.ts` is the Hiring logic moved verbatim (state, refs, pending-focus effect); Hiring section reduced to a call. Read-only last-removal focus to Record handled in the Stack section.
- **Rewritten EPIC-0005/0007 tests.** Each rewritten assertion maps to a superseded scenario in `gherkin/README.md` (HAF:686/697/701/706/710/715/783/788, DSH:222/238/319, r5 K6, EPIC-0005 installation-wide record). Old Operator-only/shared assertions are replaced by equal or stricter own-row assertions (exact rows, other row byte-equal, legacy row empty, Hiring record untouched). The shared-record-never-enables-Hiring tests (HAF:673/678/717/746) still seed the legacy row and still hold. 0021-only migration tests scoped to `<= 0021` (BE-13) still prove 0021. No weakening found.
- **E8-24.** See CR-E8-03.
- **Contract v1.21.0.** Doc-comment edits in `packages/contracts/src/stack-posts.ts` match the contract text exactly; no schema change. Cross-candidate registry entries match.
- **Scope creep.** None material. Extra edits: `EPIC-0007/owner-decisions.md` notes the D15/D16 confirmation (documentation of an owner decision cited as binding input); `discovery.repository.ts` comment.

Gaps: owner decisions are provisional; conformance is checked against them as the run's approved authority.

## Verification

- Local, by me, at head `0606f05`, clean tree: `pnpm exec vitest run --project unit src/worker/stack-posts-jobs.spec.ts src/stack-posts/stack-posts-separation.spec.ts src/db/migrations` in `apps/api`: 7 files, 59 tests passed, exit 0. Integration and e2e not run by me (need Postgres and the e2e stack).
- QA gate r2 (`qa-gate.r2.md`, fresh QA session, HEAD `0606f05`, rechecked after runs): api 7,322/7,322, web 2,633/2,633 (log confirms 129 files / 2,633 passed), contracts 857/857, e2e 276/276 in two full runs, E8-13 20/20 repeats; 173/173 scenarios mapped to passing tests.
- Design review (`design-review.md`): PASS at `6f83aab`; product web code identical at `0606f05`.
- CI: none. The branch is not on a remote (`git branch -r --contains` empty), so no exact-SHA CI evidence exists. Local QA evidence is bound to the SHA instead.
- Still required: Security candidate review on `0606f05`.

## Risks and handoff

- Residual: legacy table keeps its runtime write grant for one release (AR-5, SEC-E8-01); rollback path A loses records saved during the release (documented). Read loop worst case about 43 Candidates per 6-hour gap with every feed failing; overrun warning in place.
- Advisories route (no repair wave required): CR-E8-01, CR-E8-04, CR-E8-05 to backend-engineer / contract owner; CR-E8-02 to the product owner for a decision; CR-E8-03 to qa.
- Next authorized step: Security candidate review completes; then the controller reports verification. This review grants no merge or deploy permission.

## TL;DR

**PASS** for `feat/epic-0008-stack-feeds-per-user` at `0606f05` against `origin/main` `d5dbf1b`. Migration 0022, the isOperator removal, own-row reads, the AR-4 lock change, per-Candidate read isolation, summary gating and the web states conform to contract v1.21.0 and the specs; rewritten EPIC-0005/0007 tests are equal or stricter. No blockers. Five Low advisories: summary selects the basis column (contract wording), unrecorded Candidates never get retention (copy says posts age out), an over-broad "Verified" exemption in E8-24, a stale contract map row for BE-9, and no share lock in the 0022 copy. Not merge, deploy or release approval; Security candidate review still applies.

## Cost

Mode: `reporting_only`. Actual cost unavailable: this session has no attributable token or price telemetry.
