# EPIC-0004 independent code review (code-review-1)

Reviewer: code-review-1, a fresh context that wrote none of this candidate. The review was read-only. This report is the only file written.

## Findings

| ID | Severity | Blocking | Owner | File:line | Issue | Required change |
|---|---|---|---|---|---|---|
| CR-01 | Medium | NIT | product-manager, then backend-engineer | `packages/contracts/src/job-criteria.ts:13,22,42`; `apps/api/src/discovery/rules/job-criteria.ts:15,68` | An entry made only of `.`, `-` or `_` passes AC 3.1 (it matches `JOB_CRITERIA_ENTRY_PATTERN`). `normaliseTechnologyName` turns it into `""`. Probe on the built contracts: `{frameworks:[".","-"],technologies:["_"]}` parses successfully, and every form is `""`. Effect: (a) `canonicalEntries` stores `""`, so `entries.size > 0` turns the technology criterion on. No verified name ever normalises to `""` (`technology-extraction.ts:183`), so every posting with technology data is skipped as `technology_mismatch`. (b) `findDuplicateEntries` skips `""` forms, so `"."` and `"-"` are both accepted. This differs from api-contract.r1 "Entry whose normalised form equals an earlier entry … duplicate_entry". It is unlikely input, but a one-character typo can empty Ranked. | PM: decide whether an entry must keep at least one letter or digit after normalisation. Expected answer: yes, refused as `entry_disallowed_characters` in the shared schema and in `checkNewEntry`. Until then, align the duplicate rule with the contract text, or amend the contract. |
| CR-02 | Low | NIT | backend-engineer | `apps/api/src/discovery/discovery.service.ts:176`; `discovery.repository.ts` `findTechnologies` | SEC-011, confirmed. The detail read calls `normaliseTechnologyName(technology.name)` on unfiltered stored jsonb, and a non-string name throws, which returns a 500 for that posting. The save path already tolerates this (AC 5.11). The read path does not. | Filter the stored array to `{name: string, quote: string}` objects in `findTechnologies`, using the SQL or `wellFormedNames` shape check. Add one int test with a malformed entry on GET `/v1/job-postings/:id`. |
| CR-03 | Low | NIT | backend-engineer | `apps/api/src/discovery/technology-extraction.ts:61,113-118` | SEC-009, confirmed by reading the code. Occurrences that the boundary check rejects do not count toward `MAX_OCCURRENCES`. Verification also scans the whole stored `posting_text`, not the 30,000 characters that the model saw. A strict reading of AC 4.11 ("at most its first 64 occurrences in the posting") counts raw occurrences, so this is also a partial AC 4.11 gap. | Verify against `postingText.slice(0, POSTING_TEXT_LIMIT)`. Count every raw `indexOf` hit, or cap raw hits separately. Add the 2M-character cost test from the security review. |
| CR-04 | Low | NIT | backend-engineer | `apps/api/src/discovery/discovery.repository.ts:268-278` | The evaluator retries a lock timeout (`55P03`) once, as architecture "Lock waits in the worker" requires. No unit or int test reaches this branch (`git grep 55P03\|isLockTimeout apps/api/test` finds nothing). | Add a test that holds `FOR UPDATE` past a short `lock_timeout` and asserts that the retry runs, or unit-test `recordEvaluation` with a fake that throws `55P03` once. |
| CR-05 | Low | NIT | backend-engineer | `apps/api/src/discovery/discovery.repository.ts:352-356` | `idsWithoutTechnologies` is dead code: nothing calls it (git grep shows only its definition). | Delete it. |
| CR-06 | Low | NIT | backend-engineer | `apps/api/src/discovery/posting-verdict.ts:121-125` | `decidePosting` is a production export used only by `posting-verdict.spec.ts` ("for unit tests"). | Move it into the spec file as a helper, or leave it with this note. |
| CR-07 | Low | NIT | frontend-engineer | `apps/web/src/shared/testing/career-setup-api.ts:476-514` | The MSW fake copies `apps/api/src/job-criteria/field-errors.ts` line for line. The two can drift silently, and web tests would still pass against a stale mapping. | Move `jobCriteriaFieldErrors` into `@eve/contracts`, next to `jobCriteriaRequestSchema`, and import it in both places. Or add a contract test that runs the same inputs through both. |
| CR-08 | Low | NIT | backend-engineer, frontend-engineer | `packages/contracts/src/job-criteria.ts:6`, `discovery.ts` (summary and detail comments), `job-criteria.controller.ts:9`, `api-exception.ts`, `http-client.ts` (22 places in non-test source) | Doc comments still say "contract v1.12.0" for the EPIC-0004 additions, which api-contract.r1 renumbered to v1.13.0. In slice 8, "v1.12.0" now means something else. | Replace the EPIC-0004 "v1.12.0" mentions with "v1.13.0". |
| CR-09 | Low | NIT | frontend-engineer | `apps/web/src/pages/postings/model/use-postings-view.ts:17` | A second import from `@/entities/job-posting` sits next to the existing import block on lines 7-15. | Merge `PostingsTab` into the existing import. |

No blocking findings were identified in the reviewed scope.

### Checked with no finding

- **Re-decision transaction and locks** (`job-criteria.repository.ts:49-99`, `discovery.repository.ts:268-340`):
  - A save runs `set local lock_timeout 3s`, then `statement_timeout 10s`, then `FOR UPDATE` on the singleton. It then updates the criteria, selects the ranked or skipped postings with evidence, writes only the changed rows (bulk `unnest`), and stamps every ranked or skipped `match_evidence` row. All of this runs in one Kysely transaction.
  - The evaluator takes `FOR SHARE` on the same row inside its verdict transaction, after the model call. Both writers lock `job_criteria` first, so they cannot deadlock. Under READ COMMITTED, a `FOR SHARE` that waits returns the committed save, so the second committer always sees the first (AC 5.10).
  - No other code path writes `job_posting.status` for ranked or skipped rows. `moveToChecking` accepts only checking, waiting and failed postings. `markFailed` runs after rollback. The pipeline insert is `doNothing`.
  - Int tests cover a held model call, a held `FOR UPDATE`, two concurrent saves (version 3, consistent statuses) and a trigger-injected failure that rolls back.
- **Decision order** (`posting-verdict.ts`, `rules/job-criteria.ts`):
  - Steps 1 to 3 never read the criteria. Steps 4 and 5 are one pure function shared by the evaluator and the save.
  - The comparison is integer: `covered*100 >= percent*total`.
  - `technologyNames: null` is never skipped for technology. A `technology_mismatch` row keeps a `strong` Match verdict.
- **Migration 0012**: It seeds from `round(match_threshold*100)`, clamped to 1-100, or 70. The new columns have rollback-safe defaults. Step 4 re-decides `total_count > 0` rows. Every `match_evidence` row gets version 1, and ranked or skipped rows get the threshold. The migration imports no app code. `match_threshold` is dropped from the Kysely type, which enforces AC 7.2 at compile time.
- **Slice 8 merge**:
  - `criteriaEmptyState` comes from global counts, independent of tab, filter and cursor.
  - The new list columns (`m.threshold`, `technologies is null`) are added in both `rankedRows` and `readPage`.
  - The cursor binding and filter SQL are unchanged.
  - The web precedence is filterEmpty, then list, then criteriaEmpty (Ranked, unfiltered), then the built empty state. This matches api-contract.r1 "Ranked empty-state precedence".
  - The migration number follows `0011-postings-paging-filter`.
- **Contract conformance**:
  - GET and PUT, `no-store`, strict request, and `fieldErrors` only on a mappable `bad_request` (an unknown key or a non-object body gets a plain 400). The success and error shapes match api-contract.r1, apart from CR-01(b).
  - Summary: `match.thresholdPercent`, `technologiesNotChecked` and `skipReason: technology_mismatch`.
  - Detail: `technologies` with `inCriteria`.
  - Email: the `technology_mismatch` label is verbatim (AC 5.9).
- **Error handling**: A save failure logs only the error name and rethrows, which gives a 500 through the filter. The web routes 5xx and network failures to C-JC-SAVE-ERR-NET, other 4xx with a message verbatim, and a 400 with field errors to fields (design-spec.r2 J2). The 409 path stays defensive, per J4.
- **FSD boundaries**: features import only entities and shared. Pages import components, features and entities. Components import entities. `eslint-plugin-boundaries` passes.
- **Scope**: Every change maps to prd.r3/r3b, architecture.r1, design-spec.r2 or DECISIONS D1/D3. This includes the focus move in `use-scroll-to-hash` (J5) and the 4,000-token budget (architecture.r1:171). No scope creep found.
- **Tests**: The tests are not tautological. Int tests use a real Testcontainers Postgres through HTTP, with the CSRF guard and session. Assertions read the stored rows and the response bodies. The 5,000-posting test asserts the per-row outcome as well as the timing.

## Opinion on SEC-009 and SEC-011

Neither should block merge. Both are cheap and fit the repair wave already planned (PROGRESS 07:38:02Z), so fix them in that wave, before the PR merges.

- **SEC-011 (CR-02):** fix it before merge. The change is a few lines with an obvious shape. It makes the read path match AC 5.11, which the save path already meets, and it removes the only 500 the new detail field can cause.
- **SEC-009 (CR-03):** fix the slice to `POSTING_TEXT_LIMIT` and the raw-hit cap before merge. Both are local to `technology-extraction.ts`, change no verdict for real postings, and close the strict AC 4.11 reading. The per-call n-gram budget can follow later if the wave runs short. Exploiting it needs a multi-megabyte posting and cooperating model output, and the worker is single-tenant with no data impact.

## Verdict and scope

**APPROVE** (skill gate `PASS`). The review is complete for the recorded candidate. The required local evidence was verified, and no blocking finding remains. The nine NITs are advisory. CR-01 needs a PM decision and should be scheduled, but it is spec-conformant as written.

- Repository: `/Users/sambalicious/Desktop/codes/job-assistant`, branch `epic-0004/job-criteria`.
- Candidate head: `8566b9d773e3907987c5e238e1987b742b988383`.
- Destination: `origin/main` = `ec1318125f5d6d4e148cdd418518992133bfeb0e`. Merge-base = the same SHA, so the branch already contains main.
- Base semantics: branch review against the merge-base with the intended destination.
- Timestamp: 2026-10-22T07:50Z.
- Reviewed scope: all 88 non-markdown files under `apps/` and `packages/` in `git diff ec13181 8566b9d` (+19,196 / −232, all 128 files including epic docs).
- Exclusions: epic documents were read as authority, not reviewed as code.
- Drift check: `git diff --quiet 8566b9d HEAD -- apps packages` exits 0. HEAD `c70a9d1` adds docs only. The working tree has uncommitted user factory files (`.agents/`, `.claude/`, `AGENTS.md`) outside the reviewed paths; they were left untouched per DECISIONS.

## Standards and spec coverage

- Rules: `AGENTS.md`, `.agents/rules/01,02,03,04,05,10,11`, `.agents/skills/code-review/SKILL.md`, and the web FSD config at `apps/web/eslint.config.js`.
- Authority: `prd.r3.md` (r3b), `gherkin/*.feature`, `architecture.r1.md`, `api-contract.r1.md` (v1.13.0), `design-spec.r2.md`, `copy-deck.md` and `.runs/epic-0004/DECISIONS.md`.
- ACs checked: 1.1 to 1.4, 2.4 to 2.7, 3.1 to 3.7, 4.1 to 4.11, 5.1 to 5.11, 6.1 and 6.3, and 7.1, 7.2 and 7.4.
- Partial conformance: copy strings were checked only where the code and tests name them, not byte by byte against every copy-deck key. The visual design was not re-verified; design-review.r2 covers it.

## Verification

All checks below ran locally on the `8566b9d` tree. HEAD equals it under `apps/` and `packages/`.

| Command | Result |
|---|---|
| `pnpm -w turbo run typecheck lint` | 7/7 tasks passed. |
| `apps/api pnpm test:unit` | 51 files, 2,646 tests passed. |
| `apps/web pnpm test` | 64 files, 1,059 tests passed. |
| `packages/contracts pnpm test` | 8 files, 298 tests passed. |
| `apps/api vitest --project integration` on `job-criteria`, `criteria-evaluation`, `job-criteria-migration`, `submission`, `notifications` and `postings-paging` | 6 files, 507 tests passed. Testcontainers ran on Docker 28.3.2. |

Not run by me: the remaining integration files, Playwright E2E and the real-stack run. test-plan.r2 reports these as passing (47/47 real-stack), but they are not independently re-run here. No CI run for this SHA was inspected.

## Risks and handoff

- CR-01: route to the product-manager for a decision, then to the backend and frontend engineers for the shared-schema change.
- CR-02 and CR-03: backend-engineer, in the planned repair wave.
- CR-04 to CR-09: hygiene for the backend and frontend engineers.
- Any candidate change invalidates this review and the QA and security evidence for the touched files. Re-run QA and Security, then do a fresh review of the delta.
- This verdict grants no merge or deploy permission.

## TL;DR

APPROVE `8566b9d`. The re-decision transaction and lock protocol, the slice 8 merge, migration 0012 and contract v1.13.0 are correct and well tested. Typecheck, lint, 4,003 unit and component tests and 507 targeted integration tests pass locally. Nine NITs remain. The main one is CR-01: an entry of only `.`, `-` or `_` normalises to empty, which turns on a technology criterion that nothing can match, and duplicates of it are not refused. That needs a PM decision. SEC-011 and the cheap parts of SEC-009 should go into the planned repair wave before merge. Neither blocks.
