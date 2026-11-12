# EPIC-0007 Phase 3: independent code review

Reviewer: a fresh independent session. It did not write any of this candidate. It was read-only: no edits, commits, pushes or tracker writes. It did not run candidate code (see Verification).

## Findings

No blocking findings in the reviewed scope. Five advisory observations follow.

### CR-P3-01 (Low, advisory): the JSON-only guard is on the Hiring writes only

- **Where:** `apps/api/src/stack-posts/hiring-posts.controller.ts:22-24`, used at `:47` and `:58`. The EPIC-0005 equivalents at `apps/api/src/stack-posts/stack-posts.controller.ts:49-66` have no guard.
- **Trigger:** a `PUT /v1/stack-posts/alert-feeds/verification` or `POST /v1/stack-posts/alert-feeds` with `content-type: application/x-www-form-urlencoded` (or `text/plain`) still gets to validation. The same body on the Hiring routes is refused as a plain 400.
- **Impact:** low. Both route families still need the session and the `x-csrf-token` header. A cross-site form cannot set that header, so this does not open a CSRF path. The cost is inconsistency: the two families answer the same media type differently.
- **Why it is not a blocker:** threat model r1 P3-12(c) asks for the guard on the Hiring PUT only. The contract says nothing about a media-type refusal on either route family. P3-17 and the "EPIC-0005 tests pass unchanged" rule argue against adding it to EPIC-0005 inside this epic.
- **Recommendation:** a follow-up that adds the same guard to the two EPIC-0005 writes, or moves it into a shared pipe or guard. Owner: backend-engineer, after Security agrees.

### CR-P3-02 (Low, advisory): the summary's Hiring fields are optional in the renderer but required in the reader

- **Where:** `apps/api/src/notification/email-content.ts:265-269` (`hiringVerified?`, `hiringNewPosts?`, `hiringNewCount?`, `failingHiringFeeds?`). The reader declares them required at `apps/api/src/stack-posts/stack-posts-summary.ts:76-82`.
- **Impact:** none at run time. The reader always fills them, and absent means "no Hiring part", which is safe. The optional fields keep older render fixtures compiling. The cost is that a future caller can forget `hiringVerified` without a type error.
- **Recommendation:** make them required when someone next edits the renderer fixtures. Owner: backend-engineer.

### CR-P3-03 (Info): `future_date` is checked twice

- **Where:** `apps/api/src/stack-posts/hiring-posts.service.ts:72`. `verificationFieldErrors(body, today)` in the controller (`hiring-posts.controller.ts:48`) already refuses a future date.
- **Impact:** none. The service line cannot fire after the controller's check, except at the WAT midnight boundary between the two `today()` calls, where it gives the correct answer. Leaving it in is harmless.

### CR-P3-04 (Info): saving a verification sets the cached feeds, then refetches them at once

- **Where:** `apps/web/src/features/manage-alert-feeds/model/use-alert-feed-writes.ts:25-26`.
- **Impact:** one extra `GET hiring-feeds` (and `GET alert-feeds` for Stack posts, a new behaviour there) after each save. The response already carries the saved state. It also makes the P3-G-06 Feed URL focus depend on a render that would happen anyway. No user-visible effect.

### CR-P3-05 (Info): stray leading blank line

- **Where:** `apps/web/src/features/manage-alert-feeds/model/write-failure.ts:1`. This is left over from removing the `@eve/contracts` import. Lint and format passed in the QA gate, so the repo's tooling accepts it.

## Verdict and scope

- **Verdict: PASS (approve).** The review was independent and complete for the recorded scope. The QA gate verified the required test evidence on this exact SHA. No blocking finding remains. This verdict does not authorize merge or deployment. It does not replace the Security candidate review.
- **Repository:** `job-assistant`, worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0007-p3`, branch `feat/epic-0007-phase3`.
- **Comparison:** `git diff 412ee14..186ae68`, a direct comparison as the request specified. Phases 1 and 2 were reviewed independently at `412ee14` and `40771bf`, so the base is the last reviewed Phase 1 head.
- **Head:** `186ae68de2b042838ba8a98d6967117795307777`. Base: `412ee14`.
- **Timestamps:** review started 2026-10-26T13:44Z. Drift check at 13:56Z: HEAD unchanged and `git status --porcelain` empty.
- **Delta:** 31 commits, 95 files, +10,076 / −403. All product files were read in full or as full hunks: migration 0021 and its registrations; `schema.ts`; the contracts; the Hiring controller, service, repository and reader; the EPIC-0005 repository, service and module changes; `stack-posts-summary.ts`; `email-content.ts`; `stack-posts-jobs.ts`; and the web entity, feature, component and page files.
- **Test files:** the changed existing tests were read in full. The new test files (about 6,000 lines) were sampled. These were read: the scenario names of every new api file, P3-4 (a–d), P3-16 (c, d), the RLS catalog, cross-Candidate registry entries, scheduled-read isolation, DSH:267 byte-identity, and P3-12c. Not every assertion in the new web and e2e suites was read line by line.
- **No binary or generated files in the delta.**

## Standards and spec coverage

Authority: `prd.r2.md`, `owner-decisions.md` D1–D16, `gherkin/` r6, `api-contract.r1.md`, `architecture.r2.md`, `design-spec.r3.md`, `copy-deck.r3.md`, `design-review-phase3.md` (r2 re-check Pass), `threat-model.r1.md`, `follow-ups.md`, and the candidate's `AGENTS.md`, `CONTEXT.md` and `DESIGN.md`.

| Area | Result | Evidence |
|---|---|---|
| Migration 0021 | Conforms | The four tables match the contract's Migration section column for column: checks, unique and list indexes, the composite FK `on delete set null (source_feed_id)` as 0016, and `hiring_feed_verification` keyed by `candidate_id` with a cascade. RLS is enabled and forced on all four. Each table has one `<table>_candidate` policy built from the same `CURRENT_CANDIDATE` expression as 0017 and 0019. There is no backfill (D16). `recordSchemaMarker` runs last. `down` deletes the marker, then drops only the four tables in reverse order. The file is pure SQL and imports only `schema-markers`. Registered in `migrationsFor`, `SCHEMA_MARKERS`, `index.spec.ts` and `qa-migration-numbers.spec.ts` (0001–0021, no gap). The RLS catalog test classifies `HIRING_TABLES`. The P3-16c test proves no backfill and a `down` scoped to these tables. |
| Contract v1.20.0 | Conforms | `packages/contracts/src/stack-posts.ts:29-40, 131-132, 262-284`: paths, `HIRING_ALERT_FEED_LIMIT`, `in_other_list` placed after `invalid_characters` and before the failure reasons, both response schemas strict. There is no `canRecordVerification` and no `hiringFeedsVerificationSchema` (withdrawn in r1). The web shim is removed (`6e7b25f`), and `shared/lib/hiring-contracts.ts` re-exports from `@eve/contracts`. |
| POST hiring-feeds check order | Conforms | Service `:79-82`: own record → 409, limit, duplicate, `in_other_list`, then the fetch. Repository `:113-131`: timeouts, `pg_advisory_xact_lock(class, hashtext(candidate_id))` from the scope, then the same four re-checks in order, then insert and `settleHiringFirstSeen` under the shared window lock. Lock timeout → 503 `Retry-After` (`REGISTRATION_RETRY_AFTER_SECONDS`). `url_not_allowed` → `invalid_format`, as in EPIC-0005. |
| EPIC-0005 changes | Limited to the contract's list | `stack-posts.repository.ts:65-79, 147-153, 185, 191`: lock class constant and helper, the advisory lock first after the timeouts, then `alert_feed_verification FOR UPDATE` as before, plus the `in_other_list` re-check after `duplicate`. `stack-posts.service.ts:103` adds the matching pre-check. The Operator-only verification route, its 404 and the shared-record 409 are unchanged (D15, P3-17). Lock order is the same in both routes, so there is no deadlock. |
| PUT verification | Conforms | Session and CSRF from the global guard. JSON-only. Every field error at once; plain 400 for a non-object body or unknown key. Upsert keyed by the scope's `candidate_id`, with `updated_at` from the server clock. Read-back in the same `CandidateTx`. The log carries the Candidate id only. There is no role check. |
| GET feeds, DELETE, GET posts | Conforms | One transaction for verification and feeds. DELETE answers 204 for an unknown or foreign id. Posts are one statement with a lateral page and a total; a page past the end returns `items: []` with true totals. Every statement filters on `candidate_id` explicitly, on top of RLS. |
| Scheduled read | Conforms | `stack-posts-jobs.ts:51-96`: the Stack posts read in the Operator scope, then `eachCandidate` in its own try/catch. Each iteration checks `state === 'active'` and has its own try/catch. Neither list stops the other: a Stack posts error is rethrown after the Hiring loop. `HiringPostsReader` holds no Candidate state. The global pause stops it; the cost pause does not. A missing own record → `skipped_unverified` with no request. Covered by `qa-hiring-scheduled-read.int-spec.ts` (HAF:746, :756, :774, :783 rows 1–2, :797). |
| Summary gating | Conforms | `stack-posts-summary.ts:128-163`: `verified` (shared record) and `hiringVerified` (own row, `where candidate_id`). Links-only return when neither exists. One window bound and one exclusive lock. Each list is read only under its own gate. `email-content.ts:378-383, 387-407`: `stackPostsReadBlocks` is the old code moved into a function, with text unchanged. The Hiring part follows it (design-spec r3 B5 order). The summary line appends the Hiring count only with the own record. DSH:267 asserts the Stack posts parts are byte-identical with and without her record. |
| Web sections vs design-spec r3 | Conforms | The dialog uses `OverlayHeader` with `showCloseButton={false}` and `initialFocus={dateRef}`, which fixes B-1; the Stack posts focus test is added. Rows: badges inline below 1024px and meta `line-clamp-2` (B-2, B-3). The per-row Check this job panel has an empty field, opens one at a time, and returns focus on Close or Escape. Empty states come only from `verification`, then feed count, then waiting. The Designer's r2 re-check passed on `17c1a3a`; product code has not changed since. |
| D12 wording | Conforms | No Phase 3 web or email string names the Operator, another person or a shared record. Tests assert the banned phrases are absent (`FORBIDDEN_ROLE_TEXT`, HAF:338). `C-HP-VERIFY-MISSING-BODY-OPERATOR` is gone. The only "Operator" mentions in the diff are in test comments and fixtures. |
| Copy | Conforms | `hiring-copy.ts` and `HIRING_COPY` (email) match the copy-deck r3 strings that were spot-checked: C-HP-NOTCHECKED "Not vetted", C-HP-EMAIL-*, C-HP-FEED-ERR-OTHER-LIST, C-SP-FEED-ERR-OTHER-LIST, and C-DATA-1 r3 (second paragraph after C-RET-1). |
| Separation (AC 10.1) | Conforms | `stack-posts-separation.spec.ts` extends the table pattern to the Hiring tables and asserts that the Hiring files import no discovery, submission (except `wat-day`), AI or spend code, and never name `alert_feed_verification` or `isOperator`. It also asserts the repository is the only writer of `hiring_feed_verification`. |

### Changed existing tests (justification)

- `role-relevance-migration.int-spec.ts`: `ALL` now stops at `< "0021"`. Justified: the file tests 0020 and its `down`, and with 0021 present, `migrateDown` from latest would undo 0021 instead. 0021's own `down` is tested in P3-16c. No assertion is weakened.
- `stack-posts-alert-feeds.test.tsx`: the header slot changes from `dialog-header` to `overlay-header`, and a Close assertion is added. Justified by design-spec r2 H6b step 2 / OQ5, which applies to both lists. A new F3 focus test guards the B-1 regression.
- `boot-marker`, `database`, `slice1-upgrade`, `index.spec`, `qa-migration-numbers`: the expected migration list or last name gains 0021. Mechanical.
- `hiring-search-links.test.tsx` HSL:78, e2e HSL-06 → HSL-06b, and HV1-01 retired: justified by Gherkin r5 point 1, which removes the "before Phase 3" scenarios. Replacements: OUT3-01 and OUT3-02 (seen in the e2e log).
- P3-G-07 (`186ae68`): the `pg_locks` count is limited to the file's own database. Legitimate, because `pg_locks` covers the whole cluster and each integration file has its own database. `toBe(0)` is unchanged, and the QA control with the old query fails under the same load.

## Verification

- **Not run by this reviewer:** no candidate code was executed. There is no CI evidence for this SHA. FU-3 and CR-06 track the missing e2e and CI jobs.
- **Verified QA gate evidence, bound to `186ae68`** (`.runs/epic-0007-p3b/reports/qa-gate.md`; logs read in `qa-logs/`):
  - turbo `typecheck lint test --concurrency=1 --force`: contracts 16/16 files, api 208/208 files (6885 tests), all typecheck and lint pass. The web tests failed in that run: 8 tests in 5 files timed out under load average 21–30.
  - The full web suite run alone: 2571/2571.
  - E2E: 236/236 with 0 retries (the log tail confirms 236 passed). HAF-05 ×10.
  - P3-G-07 subset ×5 and the control.
- **Gap:** the web suite is green only in an isolated rerun. FU-3 tracks this as an environment issue. Not blocking: no web file changed between `17c1a3a` and `186ae68`, and the failures are timeouts in files unrelated to this epic as well as in `hiring-posts`.

## Risks and handoff

- **Residual risks:** the sequential per-Candidate read time grows with the number of Candidates (contract "Backend risks": about 85 Candidates fit the gap). Two Candidates whose ids collide under `hashtext` may wait on each other, but the result never changes.
- **Required next gate:** the Security candidate review (threat model r1, P3-3 to P3-17), in a session different from the one that wrote the threat model. Release Manager is not enabled, so this report gives no release verdict.
- **Follow-ups (non-blocking):** CR-P3-01 (backend-engineer, with Security) and CR-P3-02 (backend-engineer). CR-P3-03 to 05 need no action.

## TL;DR

**PASS (approve)** for `feat/epic-0007-phase3` at `186ae68`, reviewed as the delta `412ee14..186ae68`. Migration 0021, contract v1.20.0, the registration check order and advisory lock, the per-Candidate scheduled read, summary gating and the web sections all match the approved specs. EPIC-0005 changes are limited to `in_other_list` and the lock. There are no blockers. Five advisory notes, the main one being the JSON-only guard on Hiring writes only (CR-P3-01). The next step is the Security candidate review. This verdict authorizes neither merge nor deployment.
