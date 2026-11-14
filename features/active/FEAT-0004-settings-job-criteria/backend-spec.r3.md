# EPIC-0004 Job criteria: backend implementation report (r3)

> **Revision r3, repair wave 3 of 3 (security-review.md SEC-001 BLOCKER and SEC-004).** The r2, r1 and r0 reports below are unchanged; this section supersedes them where they conflict.

## r3 changes

**SEC-001 (Medium, blocker): partial-word technology quotes.** `verifyItem` used `haystack.includes(needle)`, and `nameAppearsInQuote` tokenised the model's quote, so `{name:"Java", quote:"java"}` passed on a JavaScript-only posting. This was a product defect against AC 4.2, fixed in `apps/api/src/discovery/technology-extraction.ts`:

1. **Word-boundary anchoring.** Each occurrence of the normalised quote in the normalised posting is accepted only on word boundaries. Letters and digits (`\p{L}\p{N}`) are word characters. A boundary fails only where a word character at the quote's edge touches a word character in the posting, so "java" never anchors inside "javascript", "go" inside "good", or "rust" inside "trust". A quote whose edge is a symbol (`C#`, `C++`, `.NET`, `Node.js`) anchors normally.
2. **Name checked against the posting, not the model's cut.** The anchored match is widened to whole posting tokens (out to the nearest separator), and the name must be a whole run of those tokens after alias normalisation. A quote "c" cut from "C#" widens to `c#` and does not yield C. "ava" inside "Java" cannot anchor.
3. **Known-name masking keeps its context.** Up to 3 posting tokens either side are kept only for masking, so "React" quoted from "React Native" still does not yield React (AC 3.5).

If any boundary occurrence verifies, the item is kept. "JavaScript today; Java tomorrow." keeps Java through the second occurrence.

**No minimum quote length was added.** Item 1 removes the reason for one. A minimum (e.g. 8 like `source-quote.ts`) would drop correct one-word quotes such as "Go" or "C#" that the posting really contains, which AC 4.2 accepts. The 60-character AWS name row needs no special case: anchoring is on the quote, and the name matches a 9-token run inside it.

**SEC-004 (Low): quote cap.** `TECHNOLOGY_QUOTE_MAX_LENGTH = 600`, the same as the other extracted quotes. A longer quote drops that item alone (counted in `droppedCount`); the evaluation and the other items continue (AC 4.9).

**Tests added** (`apps/api/src/discovery/technology-extraction.spec.ts`):
- describe "quotes anchored on word boundaries (SEC-001, AC 4.2)":
  - 15 drop rows: Java/"java" on JavaScript; Java/"Java" on "JavaScript and TypeScript"; Go, Rust and C/"go", "rust", "c" on "Good communication and trust in a nice team."; React/"react" on Preact; React/"react" on "reactive"; React/"React" on "Reactive"; Go on "Golang-adjacent"; Java on "Java8"; C on "C#"; C on "C++"; React on "React Native"; Angular on "AngularJS"; Java/"ava".
  - 16 keep rows: C#, .NET, C++ (bare and in a sentence), Node.js, Node from "Node.js", Vue.js, Vue from "Vue.js", Go (both cases), Java beside JavaScript, React/Redux, React, React Native, C in "C and Rust".
  - Plus "a quote that occurs once inside a word and once on boundaries is kept by the boundary occurrence" and "a partial-word quote no longer ranks a JavaScript-only posting under the criterion Java".
- describe "quote length cap (SEC-004, AC 4.9)": a 600-character quote is kept; a 601-character quote is dropped alone and Vue is still kept.

All earlier AC 4.2 and 4.9 rows pass unchanged, including the 60-character "Amazon Web Services Elastic Container Service for Kubernetes" row, the 40-item and 41st-item rows, malformed items, and the evaluator integration rows.

**Files changed in r3** (sha256 prefixes): `apps/api/src/discovery/technology-extraction.ts` (`6cd7a67bb942`), `apps/api/src/discovery/technology-extraction.spec.ts` (`e2e3463a84ef`), and this file. No contract, endpoint, schema or migration change.

**r3 verification** (candidate: base `14e50c4` plus the uncommitted tree, including the Frontend's concurrent web files; macOS, Docker 28.3.2, `postgres:17-alpine`):

| Check | Command | Timestamp (UTC) | Exit | Result |
|---|---|---|---|---|
| Contracts | `pnpm --filter @eve/contracts build && pnpm --filter @eve/contracts test` | 2026-10-21T21:32Z | 0 | 7 files, 247 passed |
| API typecheck | `pnpm --filter @eve/api typecheck` | 2026-10-21T21:32Z | 0 | clean |
| API unit | `pnpm --filter @eve/api test:unit` | 2026-10-21T21:33Z | 0 | 48 files, 2469 passed (r2: 2434; +35 new) |
| API integration | `pnpm test:int` in `apps/api` | 2026-10-21T21:32:46Z, 36.2 s | 0 | 32 files, 824 passed |
| Web | `pnpm --filter @eve/web test` | 2026-10-21T21:33Z | 0 | 57 files, 851 passed (count includes Frontend files outside my change) |
| Lint | `pnpm lint --force` | 2026-10-21T21:34Z | 0 | 3 of 3 tasks, 0 cached |

**Blockers:** none from backend. The r2 `BLOCKER[product-manager]` on the wording of "re-fetched pasted link" is a spec question with no code impact and stays open as written. SEC-002, 003, 005, 006, 007 and 008 are non-blocking and were outside this wave's brief, so they are not changed.

---


> **Revision r2, repair wave 2 of 3 (finding-qa-tests, QA `test-plan.md`; spec corrected to `prd.r2.md` and Gherkin r5).** Test-coverage repair only. No product behaviour changed, and no product defect was found. The r1 report and the r0 report below are unchanged; this section supersedes them where they conflict.

## r2 changes

| Finding | Change | Test (file: name) |
|---|---|---|
| QA-01 (criteria-decision.feature r5 and technology-extraction.feature r5, "A criteria save moves a queued Application's posting out of Ranked and the Application is dropped at submission with no model call") | Two new tests drive the real path: `PUT /v1/candidate-settings/job-criteria`, then `SubmissionService.submit(id, "automatic")`. They assert: refusal `posting_closed`; `submission_state` `not_submitted` with no submit click; no form page opened; zero Anthropic requests and no new `ai_call` row; a `queued_posting_dropped` event; the stored posting and `match_evidence` rows identical after the submission run; technologies still Vue and Laravel. The comment at `submission.service.ts:160` was reworded to prd.r2: a status check, not an evaluation, with no model call. | `apps/api/test/submission.int-spec.ts`: "saving 80 skips a queued 7 of 10 posting as weak_core_match; submission drops it, makes no model call and leaves the decision unchanged"; "saving React skips a queued Vue/Laravel posting as technology_mismatch; submission drops it with no model call and the technologies stay Vue and Laravel" |
| QA-03 (technology-extraction.feature "A posting evaluated again later…", row "a re-fetched pasted link") | The r0 test seeded a never-evaluated, non-pasted posting. It was replaced by three tests on a posting stored by `POST /v1/job-postings/links`, so its `origin` is `pasted_link`. A stored pasted posting is evaluated again only through the existing paths, the cost-pause release and the failed-check retry; both now run on a posting with no technology data. One call each; Vue and Laravel are stored; `technologiesNotChecked` becomes false. The pre-epic case seeds stored evidence with `criteria_version 0` and `technologies` null, as the previous image leaves it. A third test pins the EPIC-0001 rule that re-pasting a known link is recognised with no read and no model call. | `apps/api/test/criteria-evaluation.int-spec.ts`, describe "a stored pasted link evaluated again gets technology data through one call (AC 4.6)": "saved during a cost pause, then released"; "evaluated before this epic (stored evidence, no technology data), whose later check failed, then retried"; "re-pasting an already evaluated link is recognised with no read, no model call and no new technology data" |
| QA-05 (migration-and-compatibility.feature "The migration makes no AI call and no network fetch", "The migration's re-decision makes no AI call") | MSW `setupServer` plus `OutboundRecorder` listen while 0011 runs on a fresh database. The test asserts counts of `ai_call`, `spend_entry` and `spend_month` unchanged (and zero), and no non-loopback request. It runs for 0.700 (0 re-decided) and 0.655 (1 re-decided). | `apps/api/test/job-criteria-migration.int-spec.ts`: "@ac-7.1 @ac-7.4 stored %s: 0011 writes no ai_call or spend row and makes no outbound request (%i re-decided)" (2 rows) |
| QA-06 (re-decision-on-save.feature "Applications past the queue and samples under review are unaffected"; "A posting that becomes ranked follows the normal flow and daily cap") | The outline now seeds each state with the columns the submission flow writes: Confirmed (evidence, click, day), Uncertain (click, CAPTCHA), **Blocked** (`missing_approved_answer`, detail, time), Manual, **Activation Gate sample awaiting review** (`submission_kind sample`, `sample_state awaiting_review`), queued and prepared. Each has resume and cover-letter `tailored_document` rows. Whole rows of `application` and its documents are compared before and after the save. The daily-cap test: 5 confirmed today; a queued Application's posting moves from `weak_core_match` to ranked by saving 60; `submit` is refused `cap_reached` with no page opened; it stays queued and `queuedForTomorrow` is 1. | `apps/api/test/job-criteria.int-spec.ts`: "re-decision never edits an Application in state %s or its documents" (7 rows). `apps/api/test/submission.int-spec.ts`: "a posting a save moves to Ranked is still held by the daily cap of 5" |

Coverage map rows replaced (r0 map below; these rows supersede it):

| Feature, scenario | Test |
|---|---|
| criteria-decision r5, "A criteria save moves a queued Application's posting out of Ranked … with no model call" | submission.int-spec "saving 80 skips a queued 7 of 10 posting as weak_core_match; …" |
| technology-extraction r5, same title | submission.int-spec "saving React skips a queued Vue/Laravel posting as technology_mismatch; …" |
| technology-extraction, "A posting evaluated again later gets technology data…" (row "a re-fetched pasted link") | criteria-evaluation "saved during a cost pause, then released", "evaluated before this epic … then retried" |
| criteria-decision, "Every kind of new evaluation…" (3 rows in r5) | unchanged (E "the discovery evaluation", "a pasted link", "a pasted link during a global pause") |
| re-decision-on-save, "A queued automatic Application whose posting is no longer ranked is dropped before submission" | submission.int-spec "saving 80 skips a queued 7 of 10 posting…" (previously the generic EPIC-0001 drop test) |
| re-decision-on-save, "Re-decision never deletes, withdraws or edits an existing Application" | J "re-decision never edits an Application in state queued or its documents" |
| re-decision-on-save, "Applications past the queue and samples under review are unaffected" (5 rows) | J "re-decision never edits an Application in state %s or its documents" (confirmed, uncertain, blocked, manual, sample_awaiting_review) |
| re-decision-on-save, "A posting that becomes ranked follows the normal flow and daily cap" | submission.int-spec "a posting a save moves to Ranked is still held by the daily cap of 5" |
| migration, "The migration makes no AI call and no network fetch"; "The migration's re-decision makes no AI call" | M "stored 0.700 … (0 re-decided)", "stored 0.655 … (1 re-decided)" |

r0 Deviation 2 ("pre-submission re-check") is withdrawn: prd.r2 and Gherkin r5 now describe the existing status check, and it is tested.

**Files changed in r2** (sha256 prefixes):
- `apps/api/src/submission/submission.service.ts` (`a4c32ca52c3a`): comment only.
- `apps/api/test/submission.int-spec.ts` (`a68c23aee29f`).
- `apps/api/test/job-criteria.int-spec.ts` (`9389de86d748`).
- `apps/api/test/criteria-evaluation.int-spec.ts` (`8bd85c5c9b14`).
- `apps/api/test/job-criteria-migration.int-spec.ts` (`958c9340cb13`).
- This file.

No assertion was deleted or weakened. The replaced QA-03 test was the weak one QA named; its assertions are kept inside the new tests.

Stale evidence: the first full integration run (20:04Z) failed one new QA-01 assertion. "No `ai_call` rows" also saw rows left by earlier tests in `submission.int-spec.ts`, which never cleans `ai_call`. This was a test defect, not product code. The assertion now compares the count before and after the submission run, and the run at 20:15Z passes.

**r2 final verification (after the aborted session, re-run 2026-10-21T20:50Z on an unchanged tree, same file hashes as listed above; Docker 28.3.2 was running):**

| Check | Exit | Result |
|---|---|---|
| `pnpm --filter @eve/contracts build && pnpm --filter @eve/contracts test` | 0 | 7 files, 247 passed |
| `pnpm --filter @eve/api typecheck` | 0 | clean |
| `pnpm --filter @eve/api test:unit` | 0 | 48 files, 2434 passed |
| `pnpm test:int` in `apps/api` (started 20:50:15Z, 19.2 s) | 0 | 32 files, 824 passed |
| `pnpm --filter @eve/web test` | 0 | 57 files, 848 passed |
| `pnpm lint` | 0 | 3 of 3 tasks |

Earlier r2 run, superseded by the table above: **r2 verification** (candidate: base `14e50c4` plus the uncommitted tree, including the Frontend's concurrent web files; Docker 28.3.2, `postgres:17-alpine`):

| Check | Command | Timestamp (UTC) | Exit | Result |
|---|---|---|---|---|
| Contracts | `pnpm --filter @eve/contracts build && pnpm --filter @eve/contracts test` | 2026-10-21T20:00Z | 0 | 7 files, 247 passed |
| API typecheck | `pnpm --filter @eve/api typecheck` | 2026-10-21T20:15Z (rerun after fix) | 0 | clean |
| API unit | `pnpm --filter @eve/api test:unit` | 2026-10-21T20:01Z | 0 | 48 files, 2434 passed |
| API integration | `pnpm test:int` in `apps/api` | 2026-10-21T20:15Z | 0 | 32 files, 824 passed (r1: 815) |
| Web | `pnpm --filter @eve/web test` | 2026-10-21T20:02Z | 0 | 57 files, 848 passed (count includes the Frontend's concurrent r2 work) |
| Lint | `pnpm lint` | 2026-10-21T20:15Z (rerun after fix) | 0 | 3 of 3 tasks |

## BLOCKER (spec, not a code defect)

- **BLOCKER[product-manager]: "re-fetched pasted link" has no product path matching its literal meaning.** EPIC-0001 (discovery.feature "Pasting a link for an already stored Job Posting does not create a second one"; `DiscoveryPipeline.ingestPastedLink`) recognises a known URL with no network read and no evaluation. Re-pasting therefore never re-fetches or re-evaluates, and the third QA-03 test pins that. A stored pasted posting is evaluated again only when released after a cost pause or retried after a failed check, which is what the two QA-03 tests cover. If "re-fetched pasted link" means a new behaviour, such as re-reading and re-evaluating on re-paste, that is new scope with a paid call per paste, and I have not added it. Recommendation: reword the Gherkin row to "a stored pasted link evaluated again (released after a cost pause, or retried after a failed check)". This branch is not otherwise blocked.

---


> **Revision r1, repair wave 1 of 3 (finding-rollback, DevOps).** The r0 report follows unchanged below this section except where marked. This section supersedes r0 where they conflict.

## r1 changes

**Finding.** After 0011, (1) the previous image's `migrate` exits 1 (`corrupted migrations: previously executed migration 0011-job-criteria is missing`), and (2) the previous image's evaluator cannot insert `match_evidence`, because `criteria_version` was `not null` with no default.

**Launch status.** Before production launch. `epics/completed/` is empty, no release or deploy tag exists, and `architecture.md` and `devops-config.md` describe 0011 as not yet deployed (DevOps tested it on scratch databases only). So `0011-job-criteria.ts` was **edited in place**; no 0012 was added.

**Fix for (2):** `match_evidence.criteria_version` is now `integer not null default 0 check (criteria_version >= 0)`. 0 means "decided by code that predates Job criteria". 0011 still stamps every existing row with 1, and new code always writes the real version (≥ 1), so readers are unaffected. The next save restamps every ranked or skipped row, including any written during a rollback. I checked every other 0011 column the previous image writes past:

| Column | Old code writes it? | Status |
|---|---|---|
| `match_evidence.criteria_technologies` | no | already `not null default '{}'` |
| `job_posting.technologies` | no | nullable; old writes leave it null ("not checked") |
| `job_criteria.*` | no (unknown table) | ignored |

**(1) is not fixable in code for the rollback target.** Kysely 0.29.6 `Migrator.#getState` always calls `#ensureNoMissingMigrations` (`migrator.js:452, 496-502`). Its only related prop, `allowUnorderedMigrations`, governs order, not an executed migration that the image doesn't ship. A tolerant wrapper in `migrate*.ts` could only help images built after that change; the previous image is already built and cannot gain it. **A pure image rollback is therefore not supported.** The supported procedure is DevOps' SQL step, reduced to `delete from kysely_migration where name = '0011-job-criteria'` now that the `drop not null` step is unnecessary. Roll forward by re-inserting the marker, then save the criteria once. It is documented in `architecture.r1.md` "Rollback", which is a copy of `architecture.md` with a revision note; `architecture.md` itself is untouched. Architect sign-off on architecture.r1.md is required.

**Files changed in r1:**
- `apps/api/src/db/migrations/0011-job-criteria.ts` (sha256 `8eb767c51051`): `criteria_version` default 0 plus check; the later `set not null` removed (now set at creation); header comment.
- `apps/api/test/job-criteria-migration.int-spec.ts` (sha256 `cdfd203aaacc`):
  - Removed the r0 assertion "an insert without criteria_version is rejected". It pinned the defective behaviour; this repair's brief requires the reverse.
  - Added "old-code posting and match_evidence writes (insert and upsert) succeed without the new columns". The SQL mirrors HEAD `recordEvaluation`; the result is `criteria_version 0`, `criteria_technologies {}`, `technologies null`.
  - Added "the previous image's migrator refuses the database; the documented SQL step makes it run, and roll-forward restores the marker". It runs Kysely with the 0001–0010 list (the old image), the rollback delete, then the new list with the marker restored. Pending is empty and 0011 is not re-run.
- `epics/active/EPIC-0004-settings-job-criteria/architecture.r1.md` (new, sha256 `c3411e621d90`).
- `epics/active/EPIC-0004-settings-job-criteria/backend-spec.r1.md` (this file).

No contract, endpoint or behaviour change for the Frontend. `api-contract.md` is unchanged.

**r1 verification** (candidate: base `14e50c4` plus the uncommitted tree; Docker 28.3.2, `postgres:17-alpine`):

| Check | Command | Timestamp (UTC) | Exit | Result |
|---|---|---|---|---|
| Contracts | `pnpm --filter @eve/contracts build && pnpm --filter @eve/contracts test` | 2026-10-21T16:53Z | 0 | 7 files, 247 passed |
| API typecheck | `pnpm --filter @eve/api typecheck` | 2026-10-21T16:53Z | 0 | clean |
| API unit | `pnpm --filter @eve/api test:unit` | 2026-10-21T16:54Z | 0 | 48 files, 2434 passed |
| API integration | `pnpm test:int` in `apps/api` | 2026-10-21T16:55Z | 0 | 32 files, 815 passed (r0: 813; +2 rollback tests, −0 files) |
| Web | `pnpm --filter @eve/web test` | 2026-10-21T16:54Z | 0 | 56 files, 830 passed |
| Lint | `pnpm lint` | 2026-10-21T16:54Z | 0 | 3 of 3 tasks |

The web count grew from 613 to 830 because the Frontend Engineer's concurrent uncommitted work is in the same tree (new `features/edit-job-criteria`, `career-setup-api.ts` handlers, Postings and detail UI). I did not author or change those files in r1. That also resolves r0 Deviation 1.

**Blockers:** none for backend. Architect sign-off on `architecture.r1.md` (the rollback claim changed) and DevOps acknowledgement of the shortened procedure are routed to the controller. These are approvals, not repairs.

---


Mode: feature implementation, approved scope "EPIC-0004 backend". Branch `epic-0004/job-criteria`, base commit `14e50c488157610a84b6d49c02153cbc5dcf623c`. Nothing is committed: the candidate is that commit plus the uncommitted files listed under "Implementation and tests". Author: Backend Engineer agent. This report is not independent verification; QA, Security and a fresh code reviewer are still required.

Cost reporting (`reporting_only`): Estimate unavailable. The architecture records no per-token price or posting volume. Actual cost unavailable. This session has no attributable token or price telemetry.

API contract handoff: [`api-contract.md`](./api-contract.md), sha256 prefix `ee04cca43ee4`.

### Technology choices

| Layer | Choice | Rationale |
|---|---|---|
| Language | TypeScript 6 (strict) | Existing. |
| Framework | NestJS 12 on Fastify | Existing modular monolith (ADR 0004). New `JobCriteriaModule` in the api process only. |
| Database | Postgres 17 | Existing. Row locks give the AC 5.10 guarantee without a second writer. |
| Query builder | Kysely 0.29 | Existing. Set-based `unnest` updates in raw SQL where Kysely has no builder. |
| Authentication | Existing global session guard plus CSRF on mutations | No new auth. |
| Caching | None (`cache-control: no-store`) | AC 5.5: the next read shows the result. |
| Background jobs | None added | Re-decision is synchronous inside the save (architecture). |
| Hosting | Unchanged api, worker and migrate images | 0011 runs in the `migrate` service. |
| Testing | Vitest 5, Supertest, Testcontainers Postgres, MSW (Anthropic and ATS only) | Existing stack. No first-party mocks in integration tests. |

### Data model

- **`job_criteria`** (new singleton). Fields:
  - `singleton boolean pk default true check(singleton)`
  - `min_core_match_percent smallint not null check 1..100`
  - `frameworks text[] not null default '{}' check cardinality <= 20`
  - `technologies text[] not null default '{}' check cardinality <= 20`
  - `version integer not null default 1 check >= 1`
  - `updated_at timestamptz not null default now()`

  Lists are stored trimmed, as typed. Canonical forms are computed, never stored here.
- **`job_posting.technologies jsonb`** (new, nullable, `check jsonb_typeof = 'array'`). `null` means not checked; `[]` means checked, none found. Items are `{name, quote}`, at most 40. Hard to reverse: every reader depends on null vs `[]`.
- **`match_evidence.criteria_version integer not null default 0`** (r1: default added for rollback) and **`criteria_technologies text[] not null default '{}'`** (new). `threshold numeric(4,3)` keeps its meaning (`percent / 100`).
- **`evaluation_setting.match_threshold`** is kept, with the comment "Superseded by job_criteria (EPIC-0004). Read by no code." It is removed from the Kysely type. Dropping it later is POST-LAUNCH.
- No new index. The re-decision reads every ranked or skipped posting by primary-key join, which is bounded at 5,000 by PRD assumption.

### Backend architecture overview

A `PUT /v1/candidate-settings/job-criteria` passes the global guard (session plus CSRF). `JobCriteriaController` parses the body with the contract schema; failures map to `fieldErrors` in `job-criteria/field-errors.ts`. `JobCriteriaService.save` logs `job_criteria.saved` with counts and duration, never entries. `JobCriteriaRepository.saveAndRedecide` runs one transaction with `lock_timeout 3s` and `statement_timeout 10s`:

1. `select … for update` on `job_criteria`, then update with `version + 1`.
2. Read `(id, status, reason, verdict, counts, technology names)` for ranked and skipped postings with evidence.
3. Run the pure `redecide()` over steps 4 and 5 via `decideJobCriteria`.
4. Write `unnest` updates for changed rows only.
5. Stamp `threshold`, `criteria_version` and `criteria_technologies` on every ranked or skipped posting's evidence.

The evaluator keeps its single model call; the schema gains a tolerant `technologies` field and the output budget rises to 4,000 tokens. `assessPosting` runs AC 5.1 steps 1 to 3 and verifies technologies (`technology-extraction.ts`) with no criteria input. `DiscoveryRepository.recordEvaluation` opens the verdict transaction with `lock_timeout 5s`. It reads `job_criteria` FOR SHARE, applies `finishVerdict` (steps 4 and 5 through the same `decideJobCriteria`), and writes eligibility, evidence with the stamp, and the posting with its technologies. A lock timeout is retried once with the in-memory model result. Whichever of a save and a verdict commits second sees the other.

Business logic lives in pure functions: `rules/job-criteria.ts`, `posting-verdict.ts`, `technology-extraction.ts`, `job-criteria/redecide.ts`, and `@eve/contracts` `technology-names.ts`. Repositories own SQL and transactions. The read path (`DiscoveryService`) reads criteria once per request without a lock. It computes `thresholdPercent` from the stamp, `technologiesNotChecked` from `technologies is null` (the list never carries the jsonb), `inCriteria` on the detail, and `criteriaEmptyState` from one `count(*) filter` query over all postings.

```
packages/contracts/src/
  job-criteria.ts            schemas, limits, findDuplicateEntries, fieldErrorSchema
  technology-names.ts        TECHNOLOGY_ALIASES, normaliseTechnologyName
  discovery.ts, errors.ts    v1.12.0 field changes
apps/api/src/
  db/migrations/0011-job-criteria.ts
  discovery/
    rules/job-criteria.ts    decideJobCriteria, matchVerdict, canonicalEntries
    rules/match.ts           evaluateMatch without a threshold
    technology-extraction.ts verifyTechnologies, nameAppearsInQuote
    posting-verdict.ts       assessPosting, finishVerdict, decidePosting
    posting-evaluator.ts     criteria read under lock at verdict time
    discovery.repository.ts  recordEvaluation(FOR SHARE), read-path queries
    discovery.service.ts     summaries and detail fields
  job-criteria/              controller, service, repository, redecide, field-errors
  http/api-exception*.ts     fieldErrors rendering
  notification/notification-sender.ts   technology_mismatch summary label
```

### Authentication and authorization model

Sessions and CSRF are unchanged (EPIC-0001). The global `AuthGuard` enforces both. The installation has one role.

| Role | Access |
|---|---|
| Candidate (signed-in session) | `GET` and `PUT` job criteria (PUT needs CSRF); job-postings reads |
| Visitor | Nothing; 401 |

### API contract

See [`api-contract.md`](./api-contract.md): endpoints, request and response shapes, the `fieldErrors` table, every changed posting field, and examples. Each error traces to Gherkin:

| Error | Scenario |
|---|---|
| 400 + `minCoreMatchPercent` | "The API refuses a minimum core Match that is not a JSON number…" |
| 400 + list | "The API enforces the list limits…" |
| 400 + duplicate position | "The API refuses lists holding two entries with equal normalised forms" |
| 400 without field errors | "The API accepts no version precondition on a save" |
| 401 / 403 | Permission scenarios |
| 500 | "A failure during re-decision leaves the old criteria and every old status" |

### Implementation and tests

New files:
- `packages/contracts/src/technology-names.ts`, `job-criteria.ts`, `technology-names.spec.ts`, `job-criteria.spec.ts`
- `apps/api/src/db/migrations/0011-job-criteria.ts`
- `apps/api/src/discovery/rules/job-criteria.ts` and `.spec.ts`
- `apps/api/src/discovery/technology-extraction.ts` and `.spec.ts`
- `apps/api/src/job-criteria/{job-criteria.controller,job-criteria.service,job-criteria.repository,job-criteria.module,redecide,field-errors}.ts`
- `apps/api/test/job-criteria.int-spec.ts` (endpoint, re-decision, read path, 5,000-posting timing)
- `apps/api/test/criteria-evaluation.int-spec.ts` (evaluator, AC 5.6 and 5.10 races, extraction)
- `apps/api/test/job-criteria-migration.int-spec.ts` (0011 on databases migrated to 0010; source scan for AC 7.2)
- `epics/active/EPIC-0004-settings-job-criteria/api-contract.md`, `backend-spec.md`

Modified files:
- `packages/contracts/src/discovery.ts`: `technology_mismatch`, `match.thresholdPercent`, `technologiesNotChecked`, `technologies`, `criteriaEmptyState`, and the reworded `thresholdPercent` comment.
- `packages/contracts/src/errors.ts`: `fieldErrors`. `packages/contracts/src/index.ts`: exports.
- `apps/api/src/db/schema.ts`: `JobCriteriaTable`, the new columns, `match_threshold` removed from the type. `db/migrations/index.ts`: registers 0011.
- `apps/api/src/discovery/rules/match.ts`: threshold and `DEFAULT_MATCH_THRESHOLD` removed. `posting-verdict.ts`: rewritten as `assessPosting` / `finishVerdict`.
- `apps/api/src/discovery/posting-extraction.ts`: tolerant `technologies` field, one prompt line, 4,000 output tokens.
- `apps/api/src/discovery/posting-evaluator.ts`, `discovery.repository.ts`, `discovery.service.ts`: verdict under lock and the read-path fields.
- `apps/api/src/http/api-exception.ts` and `api-exception.filter.ts`: `fieldErrors`.
- `apps/api/src/notification/notification-sender.ts`: summary label. `apps/api/src/app.module.ts`: module registration.
- Superseded tests updated as the architecture lists:
  - `test/discovery.int-spec.ts`: beforeEach resets `job_criteria`. "the threshold is a backend setting" became "the minimum core Match is the Candidate's: saving 60 makes 6 of 10 strong". "the threshold has no endpoint" was renamed to "…eligibility settings refuse a matchThreshold field"; its assertions are kept. The hostile-text test asserts `job_criteria` 70.
  - `test/discovery-schema.int-spec.ts`: asserts the `job_criteria` seed in place of `match_threshold`.
  - `test/database.int-spec.ts`, `test/slice1-upgrade.int-spec.ts`: `0011-job-criteria` appended to the expected migrations.
  - `test/submission.int-spec.ts`: `criteria_version: 1` added to the evidence seed.
  - `src/discovery/rules/match.spec.ts`, `posting-verdict.spec.ts`: thresholds are now percents through `matchVerdict` / `decisionCriteria`.
- New AC 5.9 case added to `test/notifications.int-spec.ts`.
- `epics/active/EPIC-0001-job-application-assistant/api-contract.md`: v1.12.0 notes and changelog row. Its error table is unchanged, so `api-contract-doc.spec.ts` still passes.
- Web, only to keep existing tests compiling and passing under the stricter contracts:
  - `apps/web/src/shared/testing/discovery-api.ts`: fixture defaults for `technologiesNotChecked`, `technologies`, `criteriaEmptyState` and `match.thresholdPercent` in summaries.
  - `apps/web/src/entities/job-posting/model/job-posting.ts`: `SkipReason` gains `technology_mismatch`.
  - `apps/web/src/entities/job-posting/model/copy.ts`: the exhaustive `skipLine` switch gains the fixed copy-deck line C-JC-SKIP-TECH, required for `tsc -b` to pass.

Integration boundaries: the real NestJS app on Fastify, a real Postgres per file from a migrated template, and real roles (the runtime role runs the app). MSW stubs only Anthropic, Google OIDC and ATS hosts. The 0011 tests run the real Kysely `Migrator` on fresh databases migrated to 0010. Failure injection uses Postgres statement triggers (a save-time stamp failure and a migration-time update failure), not mocks.

### Verification evidence

Environment: macOS (darwin), Node >= 22.13, pnpm 10.14.0, Docker 28.3.2, image `postgres:17-alpine`. Working directory: the repo root unless noted. Candidate: `14e50c4` plus the uncommitted files above. Content hashes (sha256 prefixes):

| File | Hash |
|---|---|
| `api-contract.md` | `ee04cca43ee4` |
| `job-criteria.ts` (contracts) | `56a949cb50e7` |
| `technology-names.ts` | `39ff3485d416` |
| `discovery.ts` (contracts) | `d49b8f170d5a` |
| `errors.ts` (contracts) | `033bdec634fb` |
| `0011-job-criteria.ts` | `acc8064fc9b2` (r0; r1 is `8eb767c51051`) |

| Check | Command | Timestamp (UTC) | Exit | Result |
|---|---|---|---|---|
| Contracts build and test | `pnpm --filter @eve/contracts build && pnpm --filter @eve/contracts test` | 2026-10-21T15:53Z | 0 | 7 files, 247 tests passed |
| API typecheck | `pnpm --filter @eve/api typecheck` | 2026-10-21T15:53Z | 0 | no errors |
| API unit | `pnpm --filter @eve/api test:unit` (in `apps/api`: `pnpm test:unit`) | 2026-10-21T15:48Z | 0 | 48 files, 2434 tests passed |
| API integration (Docker) | `pnpm test:int` in `apps/api` | 2026-10-21T15:49Z (38.0 s) | 0 | 32 files, 813 tests passed |
| Web | `pnpm test` in `apps/web` (= `pnpm --filter @eve/web test`) | 2026-10-21T15:52Z | 0 | 51 files, 613 tests passed |
| Web typecheck | `npx tsc -b` in `apps/web` | 2026-10-21T15:52Z | 0 | no errors |
| Lint | `pnpm lint` | 2026-10-21T15:53Z | 0 | 3 of 3 tasks successful |
| Contract doc | `npx vitest run --project unit test/api-contract-doc.spec.ts` in `apps/api` | after the EPIC-0001 doc edit | 0 | 39 tests passed |

The 5,000-posting save measured 223 ms (Testcontainers, laptop), against the 5 s budget asserted in the test.

Evidence that went stale during the run and was re-run: two `criteria-evaluation` cases failed on the first run.
- "1 of 100": the existing extraction schema caps core responsibilities at 30, so the integration case now uses 1 of 30. The unit spec keeps 1 of 100.
- The excluded-posting case: the fixture text contained "Remote, open to candidates in Nigeria", so the location rule passed. The fixture was fixed.

Both pass in the final run above. Logs are local and temporary (`/tmp/*.log`); they are not committed.

### Gherkin scenario coverage

Test files: **C** `packages/contracts/src/job-criteria.spec.ts`, **N** `packages/contracts/src/technology-names.spec.ts`, **R** `apps/api/src/discovery/rules/job-criteria.spec.ts`, **X** `apps/api/src/discovery/technology-extraction.spec.ts`, **J** `apps/api/test/job-criteria.int-spec.ts`, **E** `apps/api/test/criteria-evaluation.int-spec.ts`, **M** `apps/api/test/job-criteria-migration.int-spec.ts`, **S** `apps/api/test/notifications.int-spec.ts`. All observed results are pass in the final run.

**job-criteria-settings.feature**

| AC | Scenario | Responsibility | Test |
|---|---|---|---|
| 1.1 | Section order; three fields; keyboard; focus; error linking; screen reader (@manual) | Frontend | — |
| 1.1/1.2 | The Candidate saves new Job criteria | GET/PUT | J "saves new criteria with the CSRF token and reads them back" |
| 1.1 | Saving Job criteria does not save or reset another section | PUT touches one row | J "saving Job criteria does not touch another section" (stored side; the unsaved field is Frontend) |
| 1.1 | The save is sent with the session's CSRF token | Guard | J same as above, plus the CSRF outline |
| 1.2 | A migrated installation shows the default Job criteria | GET plus 0011 | J "a migrated installation reads 70…"; M "copies 0.700 as 70" |
| 1.2 | The section loads the stored values | GET | J "loads stored values 65…" |
| 3.1 | Removes an entry and saves | PUT | J "removing an entry and saving stores the rest" |
| 1.3 | Failed save shows the API error and keeps input | Frontend; the API returns the envelope | J "a failure during re-decision…" (500 envelope) |
| 1.3 | Failed save changes no stored value and no posting status | Transaction | J "a failure during re-decision leaves the old criteria, version and every status" |
| 2.2 | UI field refusals and trimming outlines; only spaces | Frontend | — |
| 2.3/2.7 | API refuses non-JSON-number Match values (11 rows) | PUT plus `fieldErrors` | J "refuses the minimum core Match %s…" (11 cases); C "refuses the Match value" |
| 2.7 | API accepts 70, 70.0, 1, 100, 100.0 | PUT | J "accepts the JSON text %s" (5 cases) |
| 3.1/3.2 | Disallowed characters, empty entry, 41 characters, 21st entry (UI) | Frontend; the API mirrors them | C "refuses the entry"; J list-limit outline |
| 3.2 | API enforces list limits (6 rows) | PUT plus `fieldErrors` | J "refuses %s with a field error on that list" (6 cases) |
| 1.4 | API accepts no version precondition | strict schema | J "refuses a baseVersion field with no field-level error" |
| 2.1 | Accepts 1, 2, 70, 99, 100 | PUT | J "accepts the JSON text" (1, 70, 100); C "accepts the JSON number" |
| 3.1 | Allowed character classes (8 rows) | PUT | J "accepts the technology %j" (7), "accepts the framework %j" (2) |
| 3.1 | Exactly 40 accepted; measured after trimming | PUT | J "accepts the technology 'Amazon Web Services Elastic Beanstalk v2'"; J "measures an entry after trimming" |
| 3.1 | 20 per list; each list has its own limit | PUT | J "each list holds 20 entries on its own"; C "holds 20 entries per list" |
| 3.3/3.5 | UI refuses normalised duplicates; look-alikes accepted (UI) | Frontend using `normaliseTechnologyName` | N alias outline and look-alike cases |
| 3.7 | API refuses normalised duplicates with list and position (7 rows), nothing re-decided | PUT | J "refuses frameworks %j and technologies %j at %s position %i…" (7); C same table |
| 3.7 | API never removes a duplicate silently | PUT | J "never removes a duplicate silently" |
| 3.7 | API accepts entries that only look alike | PUT | J "accepts entries that only look alike" |
| 1.1 | Saving the same criteria twice | PUT | J "saving the same criteria twice gives the same result and statuses" |
| 3.6 | Both lists can be saved empty | PUT | J "both lists can be saved empty" |
| 1.1 | Visitor opens section → sign-in page | Frontend; API 401 | J "reading without a session is refused" |
| 1.1 | Reading or saving without a session | Guard | J "reading without a session…", "saving without a session…" |
| 1.1 | CSRF outline (3 rows) | Guard | J "a save with %s is refused and no posting changes" (3) |
| 1.1 | Save after 14-day idle expiry | Guard | J "a save after the 14-day idle expiry is refused as session_expired…" |
| 1.4 | Two tabs, last save wins | PUT | J "two tabs: the last successful save wins…" |
| 1.4 | Two saves at the same moment (@manual) | Row lock | Automated as well: J "two saves at the same moment leave one complete set…" |

**criteria-decision.feature**

| AC | Scenario | Test |
|---|---|---|
| 2.4 | Saved 60 ranks 6 of 10; 80 skips 7 of 10 with the line; no backend default (90) | E "60 ranks 6 of 10", "80 skips 7 of 10…", "no backend default overrides 90…" |
| 2.4/10.8 | Model output and posting text cannot change the minimum | E "a model claim of a lower threshold…", "posting text cannot change the minimum" |
| 2.5 | Boundary outline (14 rows) | R "minimum %i with core Match %i of %i" (all 14 plus 3); E 8 rows through the evaluator |
| 2.6 | Reason line floor outline (6 rows) | Fields: J/E `thresholdPercent` plus counts (line computation is Frontend); J "raising the minimum…" asserts "70% is below your 80%" |
| 5.1 | Uncovered prerequisite first; no core responsibilities | E "an uncovered mandatory prerequisite wins…", "no core responsibilities keeps its own reason…" |
| 3.4 | Listed framework ranks; either list; frameworks and technologies alike; mismatch | R technology criterion block; E "a mentioned framework ranks; no listed entry skips…" |
| 3.5 | Alias outline (29 rows); substring outline (12 rows) | R "entry %j matches…" (29), "entry %j does not match…" (12); N |
| 5.1 | Violated rule excludes; weak wins over technology; prerequisite and no-core win | E decision-order block; R "a weak core Match is the stored reason…" |
| 3.6 | Empty lists: PHP ranked; zero technologies ranked | E "with both lists empty…"; R |
| 3.6 | "Technologies not checked" hidden; detail without marks | J "with both lists empty the not-checked flag is false everywhere", "the detail lists technologies with quotes; inCriteria…" (rendering is Frontend) |
| 4.5 | Criterion on, zero technologies → mismatch | E "with the criterion on, zero verified technologies…" |
| 5.6 | Every evaluation path (4 rows) | E "the discovery evaluation", "a pasted link", "a pasted link during a global pause", "a posting saved during a cost pause…" (see Deviation 2 for the pre-submission row) |
| 5.6/5.10 | Save lands during an evaluation; version 5; superseded read re-decided with one model call; save ranks; technology list saved during | E "a save of 80 during the model call…", "a save that commits while the verdict transaction waits on the lock…", "a save of 70 during an evaluation started at 80…", "a technology list saved during an evaluation…" |
| 5.10 | Real overlap with a discovery run (@manual) | QA |
| 5.7 | Records threshold and normalised entries; records version; saves increment; refused save keeps version; threshold keeps meaning | E "the decision records threshold 75, normalised entries and the criteria version"; J "every successful save increments the version…"; E threshold assertions |
| 5.9 | Daily summary lists technology_mismatch; keeps "weak core Match" | S "lists technology_mismatch skips with the dashboard line…" |

**technology-extraction.feature**

| AC | Scenario | Test |
|---|---|---|
| 4.1 | Technologies from the single call | E "one model call returns the technologies…"; X "keeps names the quote uses…" |
| 4.2 | Canonical via alias; verbatim name; quote normalisation | X "accepts the canonical name…", "keeps a verbatim name…", "matches quotes with the same normalisation…" |
| 4.4 | Detail lists technologies with quotes; "In your criteria" mark | J "the detail lists technologies with quotes; inCriteria…" (styling is Frontend) |
| 4.6 | Evaluated again gets data (2 rows) | E "a posting evaluated before this epic gets technology data when evaluated again…" (see Deviation 2) |
| 4.6/4.5 | Queued Application's posting re-checked → mismatch, dropped | Partial: E (re-evaluation gives `technology_mismatch`); the drop is the existing `submission.int-spec.ts` "a queued posting that has since been excluded…" path, which checks `status !== 'ranked'` (Deviation 2) |
| 4.2 | Quote not in posting; name not used (6 rows) | X "drops a technology whose quote…", "drops %j when the model returns %j" (6) |
| 4.3 | Lists never sent to the model; same extraction whatever the lists | E "…the prompt never names the Candidate's lists", "the same response gives the same technologies…" |
| 4.7 | Failed posting with no text unchanged | E "an evaluation-failed posting with no text is not changed by a save"; J status outline (`evaluation_failed`) |
| 4.8 | Omitted or non-array field (5 rows) | E "technologies %s: the evaluation succeeds, ranked, not checked" (5); X tolerant field |
| 4.8 | Malformed field doesn't hide weak Match; criterion off hides label; empty array; all dropped | E corresponding cases; X "a valid empty array…", "an array whose items are all dropped…" |
| 4.9 | First 40 kept (5 rows); dropped don't count; 41st discarded; name 1..60 (3 rows); malformed items (7 rows); dropped items don't affect verdicts | X outlines; E "a matching technology past the 40th…", "dropped items have no effect…" |
| 4.5 | Empty list is not missing; pre-epic posting shows not checked; criterion on doesn't skip no-data; no-data keeps other verdicts | J "a posting with an empty technology list…", "a posting with no technology data stays ranked…", "…misses the minimum is skipped…" |
| 4.1/4.2 | Cost within 15%; quality bar (@manual) | QA / Architect, before merge |

**re-decision-on-save.feature**

| AC | Scenario | Test (J unless noted) |
|---|---|---|
| 5.3 | Raise → skip; lower → rank; add tech → skip; ReactJS stays ranked; empty lists → rank; mismatch → weak; weak → mismatch | "raising the minimum…", "lowering the minimum…", "adding React skips…", "emptying both lists…", "a technology_mismatch posting becomes weak_core_match…", "a weak_core_match posting becomes technology_mismatch…" |
| 5.3 | No AI, fetch or spend | "makes no model call, no fetch and records no spend" |
| 5.3 | Uses the stored Career Profile version | "uses the stored evidence's counts, not a later Career Profile" |
| 5.5 | Postings page reflects on next load | "the Postings page reflects the save on its next load" |
| 5.7 | Records threshold, entries and version | "stamps threshold, normalised entries and the new version…" |
| 5.4 | Statuses never touched (8 rows); excluded meeting criteria; no evidence | "a %s posting with reason %s keeps its status and reason" (8), "an excluded posting meeting every criterion…", "a skipped posting without Match evidence…" |
| 5.8 | Queued dropped before submission | Existing `submission.int-spec.ts` "a queued posting that has since been excluded…" (same `status !== 'ranked'` check) plus J "re-decision never edits an Application…" |
| 5.8 | Never edits an Application; states unaffected | "re-decision never edits an Application in state %s" (queued, confirmed, uncertain, manual, prepared) |
| 5.8 | Newly ranked follows cap | Existing submission flow, unchanged (no new code path) |
| 5.5/1.3 | Failure leaves old criteria and statuses | "a failure during re-decision leaves the old criteria, version and every status" |
| 5.5 | 5,000 in under 5 s (@manual on VPS) | Automated proxy: "a save re-decides 5,000 postings inside the request in under 5 seconds…" (223 ms) |
| 5.3 | Identical save leaves statuses; no postings | "a save with exactly the stored criteria…", "a save with no stored postings succeeds" |
| 1.4/5.5 | Two saves in sequence | "two tabs: the last successful save wins…" |
| 5.5 | Overlapping saves (@manual) | Automated proxy: "two saves at the same moment…" |
| 5.6/5.10 | Discovery run in progress during a save | E "re-decision-on-save: a stored posting and an in-flight one both end decided by the saved 80" |
| 5.10 | Real load (@manual) | QA |

**migration-and-compatibility.feature** (M unless noted)

| AC | Scenario | Test |
|---|---|---|
| 7.1 | Copies 0.700 as 70; whole-percent logs 0 | "copies 0.700 as 70 with empty lists and logs zero changes" |
| 7.1 | Snapshot statuses identical | "every status and skip reason in a production-shaped snapshot is identical…" |
| 7.1 | Weak-Match reason line after migration | Data: evidence keeps counts and `threshold 0.700`, giving "60% is below your 70%" from contract fields (rendering is Frontend) |
| 7.1/4.5 | No technology data, still ranked | "existing postings have no technology data…" |
| 7.1/7.4 | No AI call or fetch | Structural: 0011 is pure SQL with no imports (file review); no network in the migrate tests |
| 7.1 | Idempotent | "is idempotent: running the migrator again keeps saved criteria" |
| 7.1/7.4 | Whole-percent (4) and rounding (11) outlines with log | "a stored %s migrates to %i and the log records both" (15) |
| 7.4 | No stored value → 70 | "with no stored threshold it uses 70 with empty lists" |
| 7.4 | 0.655 re-decides 21/32, logs 1, keeps others | "0.655 re-decides 21 of 32 to weak_core_match…" |
| 7.4 | Failure rolls back | "a failure during the re-decision rolls back the whole migration" |
| 7.2 | Old setting no longer moves the line | E "writing evaluation_setting.match_threshold = 0.500 directly moves nothing" |
| 7.2 | Only 0011 reads the column; type has no field; column kept | "no source file except migrations 0004 and 0011 names the column"; "keeps the column with a superseded comment"; typecheck |
| 7.3 | UI wording; storage review (@manual) | Frontend / Architect |

**postings-page.feature**

| AC | Scenario | Test |
|---|---|---|
| 6.1 | Three tabs; no controls | Frontend |
| 6.2 | Each tab lists by status; reason lines | J "tabs list postings by status and each criteria skip carries what its reason line needs" |
| 6.4/4.5 | Not checked in Ranked; no-data misses minimum | J "a posting with no technology data stays ranked…", "…misses the minimum is skipped with the numbered line" |
| 6.3 | Empty state outline (9 rows); technologies alone; first run; ranked present | J "minimum %i, frameworks %j, skips %j gives %s" (9), "technologies alone…", "no postings: false; a ranked posting: false" (rendering and link are Frontend) |
| 6.2 | Skipped tab lists criteria skips when Ranked is empty | J "tabs list postings…" plus the empty-state outline |
| 6.1 | Visitor cannot open Postings | J "an unauthenticated visitor gets no posting data" |

No backend scenario is left without a handler.

### Known risks and trade-offs

- **Provider acceptance of the tolerant schema (unverified).** Zod emits `items: { default: null, anyOf: [{…}, {type: "null"}] }` for `technologies` (checked with `z.toJSONSchema`, the conversion Mastra uses). The fake Anthropic accepts it. Real Anthropic structured output has not been called. The architecture's fallback is `technologies: z.unknown().optional()` with all item checks in `verifyTechnologies`, which already handles raw items. Confirm on the before-merge 20-posting cost measurement.
- **Stamp write amplification.** Every save rewrites every ranked or skipped `match_evidence` row. That is fine at 5,000; at 50,000 or frequent saves, stamp changed rows only.
- **Name-in-quote recall.** "ReactJS-based" does not yield React, because tokens are not split on `-`. This is accepted by the architecture; Open question 3 measures it.
- **`technology_mismatch` keeps verdict `strong`.** Every Application, document and sample gate checks `status = 'ranked'`, so these postings are excluded today. Security should re-check any new gate.
- **The 5,000-posting timing ran on a laptop Testcontainers instance**, not the production VPS. The VPS p95 check stays @manual.

### Deviations

1. **`career-setup-api.ts` MSW handlers were not added.** The architecture lists them; my brief limits web changes to what keeps existing tests passing, and all 613 pass without them. Frontend adds the stateful `GET`/`PUT JOB_CRITERIA_PATH` handler and the `apiErrorResponse` `fieldErrors` argument alongside the new form.
2. **"Pre-submission re-check" path.** No code path re-evaluates a queued posting before submission: `SubmissionService.submit` only drops a queued Application whose posting is not `ranked`. Every evaluation, whatever the path, runs through the one `PostingEvaluator.evaluate`, which records with the criteria lock. That is tested for the discovery, pasted-link, global-pause and cost-pause paths. The AC 4.6 / 5.6 "pre-submission re-check" rows are covered only as far as that existing code allows: a save re-decides the queued posting's status, and the existing drop check applies. I did not add a new re-evaluation-before-submission flow, which would be new scope (a paid call per queued Application).
3. **`apps/web/.../copy.ts` gained one `skipLine` case** with the fixed C-JC-SKIP-TECH string. It was required for `tsc -b` once `technology_mismatch` entered the contract enum. The other UI copy is left to Frontend.
4. **The name-in-quote check compares runs of up to 12 tokens**, not the architecture's 1 to 4. Masking applies only to known multi-word names. Without this, the Gherkin row requiring the 60-character name "Amazon Web Services Elastic Container Service for Kubernetes" to be kept could not pass. Every AC 4.2 outline row still behaves as specified.

### Blockers and repair handoff

None blocking. Follow-ups that need no repair wave:
- Frontend: the UI, the `career-setup-api.ts` handlers (Deviation 1), and the line rendering from `thresholdPercent`.
- QA: the @manual scenarios and the Open question 3 sample.
- DevOps: watch the 0011 JSON line in `docker compose logs migrate`; a pure image rollback is not supported, so roll back with the `kysely_migration` delete in `architecture.r1.md` "Rollback (r1)" (r1).
- Security: re-check the `status = 'ranked'` gates.
- Product: if the pre-submission re-evaluation is meant as new behaviour, it needs a decision (Deviation 2).

### Development setup

`pnpm install`, Docker running, then `pnpm --filter @eve/contracts build`, `pnpm --filter @eve/api test:unit` and `pnpm --filter @eve/api test:int`. Integration tests start `postgres:17-alpine` through Testcontainers. No new environment variable. Migrations run with `pnpm --filter @eve/api migrate` after a build, or through the `migrate` Compose service.

### TL;DR for downstream agents

The backend for EPIC-0004 is in place on `epic-0004/job-criteria` (uncommitted, base `14e50c4`). It adds `GET`/`PUT /v1/candidate-settings/job-criteria` (session; CSRF on PUT; no version precondition; read-only `version`) with a `fieldErrors` 400 envelope. Migration 0011 creates `job_criteria` seeded from the old threshold (rounded half up, clamped, default 70), adds `job_posting.technologies` and the decision stamp, and re-decides in the same transaction, logging one JSON line. A save re-decides up to 5,000 postings synchronously in one transaction (223 ms measured). Evaluations read the criteria FOR SHARE at verdict time. The model call returns a tolerant, quote-verified `technologies` list. Contract v1.12.0 adds `technology_mismatch`, `match.thresholdPercent`, `technologiesNotChecked`, `technologies[].inCriteria` and `criteriaEmptyState`; see [`api-contract.md`](./api-contract.md). All checks pass: contracts 247, API unit 2434, API integration 813 (Docker), web 613, typecheck and lint clean. There are no blockers. The four deviations above are for Frontend, QA and Product to note.
