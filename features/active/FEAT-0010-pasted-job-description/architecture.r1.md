# Architecture r1: Paste a job description for a Manual Application (EPIC-0010)

## Changes in r1

Repair wave 2, finding TM-01 (from `threat-model.md`). These are text corrections only, with no design change.

1. **Retention (PD-6.5).** The r0 text said retention and "delete detailed records" delete the posting. They do not. `deleteDetailsLocked` (`details-deletion.ts`) and `retention-runner.ts` never delete `candidate_posting` or `job_posting`. Only `clearMinimalRecord` (`records.service.ts`) removes the hold and calls `deleteUnheldPosting`. The real lifecycle is now stated, with no new deletion path. The related lines in the migration step 2 and risk R1 are aligned.
2. **Paste outcomes.** OQ-4 (a) answers `descriptionOutcome: "attached"`, not `"stored"`. OQ-4 (b) answers `"replaced"`. New postings answer `"stored"`, or `"stored_lookup_failed"` when an ATS link's lookup failed. The outcome list now matches `api-contract.md` v1.27.0, which is authoritative.

---

Base `origin/main` 1f716c8. Inputs: `prd.md` (commit 721fe910) and the owner decisions on OQ-1 to OQ-7 in `.runs/epic-0010/scope.md`, which override the PRD where they differ. This document extends EPIC-0001 `architecture.r1.md`, EPIC-0002 (shared posting split, forced RLS), EPIC-0006 (visibility module) and the Apply anyway design. It replaces none of them. Code paths named here were read on 1f716c8.

Owner decisions applied: OQ-1 the Candidate types the job title and company (required for a description-only paste and for a link plus description whose link is not a readable Greenhouse, Lever or Ashby posting). OQ-2 200 to 30,000 characters after trimming, refused outside, never truncated. OQ-3 a readable ATS link wins and the pasted text is not stored. OQ-4 PRD defaults (a) to (d). OQ-5 pasted-description postings are exempt from EPIC-0006 hiding and listed with a Pasted mark. OQ-6 no confirmation. OQ-7 no "Mark as applied".

### Core technical problem

`job_posting` is a **shared** table. One row per `(application_url, requisition_id)` serves every Candidate who holds it. The evaluation writes shared facts onto it (`role_family`, `technologies`, `ats_skills`), and `posting_text` is read by every holder (`DiscoveryRepository.recordEvaluationOnce`, `insertPostingOnce`). A pasted description is Candidate-supplied, untrusted, and must stay private to that Candidate (PD-2.6), even when two Candidates paste the same LinkedIn link. Writing pasted text onto the shared row would leak it, and its derived keywords, to every other holder. It would also let one Candidate's text change another Candidate's evaluation and ATS score. The hard part is therefore giving a pasted description its own posting identity and evaluation facts without forking the evaluation, document, ATS and submission code. That code all reads `job_posting` by id. The second problem is making "manual-only" a single, backend-enforced fact that every submission path already checks or can check with one predicate.

### Architecture decision

Stay inside the existing modular monolith (ADR 0004): NestJS api plus worker, one Postgres. No new module, process, queue or store. A pasted description becomes a **Candidate-private `job_posting` row**. It is an ordinary row with a synthetic, never-shared requisition key, `origin = 'pasted_description'`, `apply_mode = 'manual'`, and a new `owner_candidate_id`. Exactly one `candidate_posting` row holds it, the owner's. Because it is a normal `job_posting` row, the existing evaluator, `recordEvaluation`, `DocumentsRepository`, `ats-score.ts`, retention and list queries work on it unchanged. The privacy boundary is the row itself, backed by a forced RLS policy on `job_posting` that hides owned rows from every other scope (ADR 0013). Two alternatives are ruled out. Storing the text in a new Candidate table and keeping the shared row was rejected because evaluation writes `technologies`, `ats_skills` and `role_family` onto the shared row, so the derived keywords would still leak and be overwritten across Candidates. Avoiding that would mean forking `recordEvaluation`, the list SQL and the ATS reads. A separate "manual application" entity outside Job Postings was rejected because it would duplicate the Application, document, ATS and Eligibility paths the owner asked to reuse.

### System context diagram

```
                Candidate (browser, authenticated SPA)
                  │  POST /v1/job-postings/links { url?, description?, title?, company? }
                  │  POST /v1/applications, POST …/documents/generate, GET …
                  ▼
┌──────────────────────────── api (NestJS/Fastify) ─────────────────────────────┐
│ DiscoveryController ──► DiscoveryService.paste()                              │
│                          ├─ checkPastedLink / checkPastedDescription (bounds) │
│                          ├─ link only ─► DiscoveryPipeline.ingestPastedLink   │  (unchanged)
│                          └─ description ─► DiscoveryPipeline.ingestPasted-    │
│                               Description ─► DiscoveryRepository.store-       │
│                               PastedDescription (one tx, advisory lock)       │
│                          └─► PostingEvaluator.evaluate (existing; in-process) │
│ DocumentsService/Repository (createIfRanked: pasted branch, no override)      │
│ SubmissionStateService (queue, makeSample, approveSample: manual 409)         │
│ SpendLedger (existing reserve before every paid call)                         │
└───────┬───────────────────────────────────────┬───────────────────────────────┘
        │ ModelGateway (existing purposes:       │ BoardHttp (existing allowlist)
        │ extraction, generation, meaning check) │ Greenhouse/Lever/Ashby public API
        ▼                                        ▼ only for an ATS link (OQ-3)
   AI provider                         Greenhouse / Lever / Ashby APIs
                                       (never linkedin.com, never Google)
┌──────────────────────────── worker ───────────────────────────────────────────┐
│ waiting-row evaluation after a cost pause (existing)                          │
│ SubmissionService.submit / claim: apply_mode = 'automatic' required           │
└───────────────────────────────────────────────────────────────────────────────┘
┌──────────────────────────── Postgres ─────────────────────────────────────────┐
│ job_posting (shared rows; + private rows: owner_candidate_id, paste_fingerprint│
│   forced RLS: owner_candidate_id is null or = eve.candidate_id)  [0031]        │
│ candidate_posting (RLS) · eligibility_result · match_evidence (RLS)            │
│ application · tailored_document (RLS) · spend ledger · control_state           │
└───────────────────────────────────────────────────────────────────────────────┘
```

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Data store | Existing Postgres. One migration, `0031-pasted-description`, with `down`. | No new store is needed. Follows ADR 0004. | Easy (migration has a down) |
| Where pasted text lives | `job_posting.posting_text` of a new Candidate-private row (`owner_candidate_id` set). Never on a shared row. | Evaluation, documents and ATS read `posting_text` and write shared facts by posting id. A private row reuses them all unchanged and leaks nothing. | Hard: rows written by Candidates. ADR 0013. |
| Origin name (PD-2.1) | `pasted_description` on `job_posting.origin` and `candidate_posting.origin` (CHECK widened). | Kept separate from `pasted_link`, as PD-2.1 requires. One value drives the visibility exemption, the Pasted mark and the create path. | Easy |
| Manual-only marker | `job_posting.apply_mode = 'manual'`, forced by a CHECK for `origin = 'pasted_description'`. Each submission entry point refuses `apply_mode = 'manual'`. | `submit`, `readForm` and the sample-candidates query already key on `apply_mode`. The gaps (`queue`, `makeSample`, `approveSample`, `claim`) take the same predicate. A Greenhouse link whose lookup failed would otherwise get `automatic` from `applyModeFor`, so the paste sets `manualOnly = true`. | Easy |
| Privacy enforcement | Forced RLS on `job_posting`: `using/with check (owner_candidate_id is null or owner_candidate_id = eve.candidate_id)`. Shared rows are unaffected in every scope. | Defence in depth beyond the `candidate_posting` join. Some reads (for example `findTechnologies(id)`) select `job_posting` by id without the join. This matches the EPIC-0002 rule that Candidate data has forced RLS. | Hard-ish (ADR 0013) |
| Synthetic key | `requisition_id = 'pasted:' \|\| id`. `application_url` = normalised link, or `urn:eve:pasted:<id>` when there is no link. `apply_url` = the raw link or the same URN. | Keeps `NOT NULL` and the unique `(application_url, requisition_id)`, plus the Application key `(candidate_id, application_url, requisition_id)`, intact. A URN is not http(s), so no fetcher or browser accepts it, and `checkPastedLink` never produces one. The API never sends the URN (see API surface). | Hard once Applications reference it |
| Duplicates | Description only: `paste_fingerprint` = sha256 of the normalised title, company and text, under a partial unique index `(owner_candidate_id, paste_fingerprint)`. Link plus description: a partial unique index on `(owner_candidate_id, application_url)` for pasted-description rows that have a link. A per-(Candidate, key) `pg_advisory_xact_lock` is taken around the find-and-write. | PD-5.4, PD-5.5 and OQ-4(d). The lock serialises double clicks and two tabs, and the unique indexes are the backstop. | Easy |
| Sync vs async | As for pasted links: the store is synchronous, then evaluation runs in-process after the response (`DiscoveryService.inFlight`). A cost pause leaves the row waiting for the existing worker pick-up. | PD-6.3 and PD-6.4: identical to pasted links. | Easy |
| Authentication | Unchanged. The session cookie plus CSRF on the POST (ADR 0007, 0010). Every repository call runs in the session Candidate's `CandidateTx`. | No new route. | n/a |
| Caching | None. Responses stay `cache-control: no-store`. | Candidate data. | n/a |
| Deployment unit | Unchanged: api and worker images, one migration on deploy. | No infrastructure change. | n/a |
| Evaluation reuse | The same `PostingEvaluator`, prompt, model purpose, `POSTING_TEXT_LIMIT` (30,000) and `<posting>` neutralising. Two branches for pasted rows: the title pre-filter is not applied, and the early `skipByPreferences` exit is skipped. The verdict transaction still applies the preference skip. | Goal 1, PD-2.2 and PD-3.4 need extracted keywords for every pasted job. The verdict transaction already re-applies preference skips, so the decision is unchanged. Only the model call is no longer avoided. | Easy |
| ADR | `docs/adr/0013-candidate-private-pasted-postings.md` | Private rows in a shared table, plus RLS on a previously un-RLS'd table, is a hard-to-reverse data-model decision. | — |

#### Data model change: migration `0031-pasted-description` (with `down`)

`up`, in one transaction. The frozen migration imports nothing from the app.

1. `job_posting.origin` CHECK: drop `job_posting_origin_check` and re-add it with `'pasted_description'`. Do the same for `candidate_posting_origin_check`. The Backend confirms the generated constraint names from 0004 and 0019 in a test.
2. `alter table job_posting add column owner_candidate_id uuid references candidate (id)`. No cascade: candidate deletion is not a product action. Private rows are removed only through `clearMinimalRecord` (see "Retention" below).
3. `alter table job_posting add column paste_fingerprint text`. Hex sha256, set only on description-only rows.
4. Constraints:
   - `job_posting_pasted_owner_check`: `(origin = 'pasted_description') = (owner_candidate_id is not null)`.
   - `job_posting_pasted_manual_check`: `origin <> 'pasted_description' or apply_mode = 'manual'`.
   - `job_posting_pasted_fingerprint_check`: `paste_fingerprint is null or origin = 'pasted_description'`.
5. Indexes:
   - `job_posting_pasted_text_uq` unique on `(owner_candidate_id, paste_fingerprint) where paste_fingerprint is not null`.
   - `job_posting_pasted_link_uq` unique on `(owner_candidate_id, application_url) where origin = 'pasted_description' and paste_fingerprint is null`.
6. RLS, last, as in 0019, so that a failure rolls everything back:
   - `alter table job_posting enable row level security; force row level security`.
   - `create policy job_posting_owner on job_posting for all using (owner_candidate_id is null or owner_candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid) with check (same)`.
   - Grants for the runtime role are unchanged (the table is already granted).
7. `recordSchemaMarker(db, "0031-pasted-description")`. Add the entry to `migrations/index.ts` and to the `qa-migration-numbers` expectation. D19 applies: merge order decides the number, so rename it if another migration merges first.

`down`, in this order:

1. Drop policy `job_posting_owner`, then `no force` and `disable row level security`. This must happen before any statement that needs to see private rows, because the migration runs unscoped.
2. Convert the data so the old CHECKs accept it: `update candidate_posting set origin = 'pasted_link' where origin = 'pasted_description'` and the same for `job_posting`. Rows keep `apply_mode = 'manual'`, their synthetic `pasted:` key and their Applications. Old code never auto-submits them, because `submit` refuses `apply_mode <> 'automatic'`. No other Candidate can reach the rows, because their key is never discovered. No data is deleted, so `down` is lossless for documents.
3. Drop the two indexes and three constraints, drop `paste_fingerprint` and `owner_candidate_id`, restore both origin CHECKs to the three old values, and delete the marker.

`apps/api/src/db/schema.ts`: add `"pasted_description"` to both origin unions. Add `owner_candidate_id: string | null` and `paste_fingerprint: string | null` to `JobPostingTable`.

#### How a pasted-description posting is stored

New `DiscoveryPipeline.ingestPastedDescription(input)` and `DiscoveryRepository.storePastedDescription(...)`. The link-only path (`ingestPastedLink`, `storeOnce`) is not touched (PD-1.2).

Request handling in `DiscoveryService.paste(body)`:

1. **Validate.** No body field reaches storage before every check passes, and nothing is stored on any refusal.
   - **Link, if sent:** existing `checkPastedLink` (PD-1.5).
   - **Description, if sent:** `checkPastedDescription`. Steps:
     1. Replace `\r\n` and `\r` with `\n`.
     2. Remove C0 and C1 control characters except `\n` and `\t`. NUL cannot be stored in Postgres text anyway.
     3. Remove bidi override and isolate characters (U+202A to U+202E, U+2066 to U+2069).
     4. Trim.
     5. Check the length: 200 ≤ `length` ≤ 30,000. `length` is JS `.length` (UTF-16 code units), the same unit as `POSTING_TEXT_LIMIT`'s `slice`, so the web counter, the API bound and the model bound agree.
     6. Refuse outside the bounds with a named 400. Never truncate.
     - **Schema-level raw cap:** the body schema caps the raw `description` at 65,536 characters (a plain 400), so the server never normalises a huge string. Fastify's 1 MiB body limit stays.
   - **Title and company:** cleaned the way `cleanPostingName` cleans (non-printing characters become spaces, whitespace runs collapse, trim) and must be non-empty when required (OQ-1).
     - **Over-length typed names are refused, never cut.** If the cleaned value before `cleanPostingName`'s `slice` is longer than `STORED_NAME_MAX_LENGTH` (200), the API refuses with a field error (for example `job_title_too_long` or `company_too_long`, 400) and stores nothing. This matches PD-1.3's no-truncation rule for Candidate-typed input. `cleanPostingName`'s silent cut stays for discovered postings only. The web form mirrors the 200-character limit.
     - Required for a description-only paste.
     - Required for a link plus description whose link is not a Greenhouse, Lever or Ashby URL (`locateAts` is null).
     - For a Greenhouse, Lever or Ashby link they are optional. If its lookup then fails and either is missing, the request is refused with a named 400 that asks for them, and nothing is stored. ⚠ Designer and Copywriter: the form must show the two fields for an ATS link too, as optional, so this refusal can be answered in place.
2. **Link plus description, ATS link not held:** run `lookUpAtsPosting` exactly as today, outside any transaction.
   - Success (OQ-3): store through the unchanged `storeOnce` path as `pasted_link`, discard the description, and answer `descriptionOutcome: "employer_page_used"`. The posting follows today's rules, including the Apply anyway bounds.
   - Failure: continue to step 3 with the description, manual-only.
   - A non-ATS link is never requested. LinkedIn and Google stay unreachable, because `BoardHttp`'s allowlist is unchanged and `lookUpAtsPosting` returns before any I/O for a non-ATS URL. Backend verifies this and PD-1.6 has a test.
3. **Find and write, in one transaction** (`storePastedDescription`):
   1. `pg_advisory_xact_lock` on `hash('eve/paste/' || candidate || '/' || key)`, where key is the normalised link or the fingerprint.
   2. Re-check what the Candidate holds:
      - **Link plus description:** `findByUrl(normalised)` semantics inside the transaction (`application_url` or `apply_url`, held rows only).
      - **Description only:** the fingerprint index.
   3. Apply the re-paste rules (next section), then insert or update.
   - **New private row:** insert `job_posting` with:
     - `id` = new uuid, `requisition_id = 'pasted:' || id`, `application_url` = link or `urn:eve:pasted:<id>`, `apply_url` = raw link or the URN.
     - `application_system` = `applicationSystemName(link)`, or `'none'` without a link.
     - `apply_mode = 'manual'`, `origin = 'pasted_description'`, `owner_candidate_id` = scope Candidate.
     - `title` and `company` typed by the Candidate, already cleaned. `title_folded`, `role_family` (`classifyTitle`) and `seniority_marker` are derived as `insertPostingOnce` derives them.
     - `posting_text` = normalised text, `structured = EMPTY_STRUCTURED`.
     - `posted_at = null`, `prefilter_skip = null` (the pre-filter is not applied, see Evaluation reuse).
     - `paste_fingerprint` only when there is no link.
   - **Then the hold:** insert the `candidate_posting` row, with `origin = 'pasted_description'` and status from `startingState(facts)`. `startingState` gains a `pastedDescription` fact that bypasses the `prefilterSkip` and `applyMode === 'manual'` skips. The visibility exemption means it is never `not_checked`, and `evaluationAllowed` still decides between `checking` and `waiting_to_be_checked` (PD-6.4).
   - `evaluate` is true only for the call that created or replaced the row and left it `checking`, so at most one evaluation starts (PD-5.5).
4. **Answer:** start the evaluation in-process when `evaluate` is true, exactly as `pasteLink` does. Answer 201 for a new row and 200 otherwise.

#### Re-paste and duplicate rules (OQ-4, PD-5)

Evaluate the rules top to bottom inside the transaction, after the advisory lock.

| Candidate already holds | Request | Result |
|---|---|---|
| Any posting for this link that has an Application (`application` joined on key) | link + description | (c) No change. Answer `descriptionOutcome: "unchanged_has_application"` with the existing posting and its `applicationId`. Documents and the ATS score are untouched (PD-5.3). |
| A **shared** row for this link with non-empty `posting_text` | link + description | OQ-3: no change, no network. Answer `employer_page_used`. |
| A **shared** row for this link with empty `posting_text` (a non-ATS paste, or an ATS paste whose lookup failed), no Application | link + description | (a) The description attaches. In the same transaction: insert the new private row and its hold, then delete the Candidate's `candidate_posting` row on the shared row (their empty `eligibility_result` and `match_evidence` cascade). Then call the existing `deleteUnheldPosting` for the shared row. The Candidate never holds two rows for the link (PD-5.2). The posting id changes, and the response carries the new posting. `created: false`, `descriptionOutcome: "attached"`. |
| A **private** pasted row for this link, no Application, status ≠ `checking` | link + description | (b) Replace in place. Lock `candidate_posting` FOR UPDATE, then re-check that no Application exists. Update `posting_text`, `title` and `company` (typed again, required as above), the derived title facts, `technologies = null` and `ats_skills = null`. Delete this Candidate's `eligibility_result` and `match_evidence`. Set the status from `startingState` (`checking` or `waiting_to_be_checked`) with skip and failure cleared. Evaluate again. `descriptionOutcome: "replaced"`. |
| A **private** pasted row for this link, status `checking` | link + description | 409 `posting_still_checking`. Nothing changes. Replacing text under an in-flight evaluation could record a verdict for the old text. ⚠ Copywriter needs a line. |
| Nothing for this link | link + description | A new private row. `descriptionOutcome: "stored"` for a non-ATS link, `"stored_lookup_failed"` for an ATS link whose lookup failed. |
| A description-only row with the same fingerprint | description only | (d) No change. `created: false`, `descriptionOutcome: "already_pasted"`, which the UI shows as "You already have this Job Posting." |
| Anything else | description only | A new private row. `descriptionOutcome: "stored"`. |
| Anything | link only | Today's behaviour exactly (PD-1.2). A held private row for that link is "already stored". |

Fingerprint normalisation (exact, so PD-5.4 tests can be precise). Case is kept, and there is no Unicode normalisation (NFC/NFKC):
- Title and company: the cleaned stored value (one line, single spaces, trimmed).
- Text: the stored normalised text (line endings, controls and bidi characters handled as above, trimmed), then every whitespace run (`\s+`, newlines included) collapsed to one space.
- Hash: `sha256(title + "\u0000" + company + "\u0000" + text)`.

Two pastes therefore match when they differ only in whitespace, line breaks or leading and trailing space. Any difference in letters, case or punctuation is a new posting.

**Application creation versus replace.** `createIfRanked`'s pasted branch reads the posting's `candidate_posting` row FOR SHARE before inserting. Replace takes it FOR UPDATE and then checks for an Application. Whichever commits first wins:
- A create after a replace sees `checking` and gets `not_eligible`.
- A replace after a create sees the Application and gives outcome (c).

**Evaluation versus replace.** Replace refuses a row in `checking`. The evaluator's `moveToChecking` is an atomic UPDATE before it reads `posting_text`, so an evaluation either started before the replace (and the replace is refused) or reads the new text.

Known accepted race: a link-only paste and a link-plus-description paste of the same new non-ATS link, sent at the same moment, can leave the Candidate one shared and one private row. The link-only path does not take the paste lock, to keep PD-1.2 exactly as today. A later link-plus-description paste resolves it through rule (a). 📌 POST-LAUNCH if seen.

#### Gherkin interpretations (gherkin/SUMMARY.md I-1 to I-7)

| Item | Architect ruling |
|---|---|
| I-1 | **Confirmed.** A blank or whitespace-only description is treated as absent, so the request is link-only and behaves as today. A present description under 200 characters after normalisation and trimming is refused. The API applies the same rule, so a blank `description` sent by any client is treated as absent. |
| I-2 | **Confirmed, and the blocker is resolved: refuse.** Cleaned as described above, so empty counts as missing. Over 200 characters is refused with a field error and nothing is stored. It is never cut. |
| I-3 | **Confirmed, made exact:** case kept, whitespace runs (including line breaks) collapsed to one space, trimmed, no Unicode normalisation. Title and company are compared in their cleaned form, also with case kept. See "Fingerprint normalisation" above. |
| I-4 | **Confirmed.** A held posting with the employer's text keeps it. No lookup is made and the description is not stored (`employer_page_used`). |
| I-5 | **Confirmed.** Nothing is stored. The API answers 200 (not an error status) with `descriptionOutcome: "unchanged_has_application"`, the existing posting and its `applicationId`. |
| I-6 | **Confirmed.** Title and company are optional with a Greenhouse, Lever or Ashby link. If the lookup fails and either is missing, the request gets a named 400 and nothing is stored. |
| I-7 | **Confirmed.** A pasted-description posting with a link is identified by (Candidate, normalised link): the `job_posting_pasted_link_uq` index, and its Application key uses that link with `requisition_id = 'pasted:<posting id>'`. Since only one such row can exist per Candidate and link, "same requisition" means "same link for the same Candidate". A description-only posting is its own requisition (`urn:eve:pasted:<id>`, `pasted:<id>`). It can only be re-found by an exact fingerprint match (OQ-4 d), never by another posting. |

#### Where manual-only is enforced (PD-4.1, PD-4.2)

There is one predicate, `job_posting.apply_mode = 'manual'`, which the DB CHECK guarantees for every pasted-description row. The new refusal code is `409 manual_application_only` (final name in the contract). Nothing is written on refusal.

| Path | File | Today | Change |
|---|---|---|---|
| `POST /v1/applications/:id/queue` | `submission/submission-state.service.ts` `queue` | No `apply_mode` check | After the row lock, join `job_posting` and refuse `manual`. The check runs before the state checks, so the answer does not depend on state. |
| `POST …/sample` | `makeSample` | Checks ranked and override, not `apply_mode` | Refuse `manual` (after `not_found` and `posting_hidden`, before `sample_not_allowed`). |
| `POST …/sample/approve` | `approveSample` | Not reachable today without a sample | Refuse `manual` under the row lock, before any write. |
| Claim (worker) | `submission/submission.repository.ts` `claim` | No `apply_mode` check | Read `apply_mode` with the locked row and return `not_claimable` when it is `manual`. Nothing is counted toward `submission_day` or the cap. |
| `submit` / `readForm` | `submission/submission.service.ts` | Already refuse `apply_mode !== 'automatic'` | Unchanged. Integration tests now cover pasted rows. |
| Sample candidates (`samples/prepare`) | `submission/sample.repository.ts` | Already `apply_mode = 'automatic'` | Unchanged. Tested. |
| Daily cap and Activation Gate count | `automaticCount`, `sample_counts` | Count only claimed automatic attempts and approved samples | Nothing is needed: a pasted row can never be claimed or become a sample. Tests assert both counts stay at zero (PD-4.2). |
| `requeueAtsHeld`, `approveSameCompany` | documents and submission | Reachable only after an automatic claim | Unreachable for manual rows, so no change. |

Including any existing manual posting in these refusals changes nothing in practice. Today those postings are skipped as `unsupported_application_system`, which is not overridable, so they never have Applications.

#### Visibility exemption (OQ-5, PD-2.5)

`discovery/visibility.ts` is the single definition. `VisibilityFacts` gains `pastedDescription: boolean` (from `job_posting.origin`). Both forms change:
- `hiddenReason` returns `null` when the posting is a pasted description.
- `reasonConditions` adds `and p.origin <> 'pasted_description'` to each of the four conditions.

The agreement test (`test/visibility-agreement.int-spec.ts`) gets pasted cases. Every caller inherits the exemption: lists, rank, `hideIfHidden`, `createIfRanked`, `makeSample`, `postingStates` and notifications. `POSTING_LIST_COLUMNS`, `findSharedFacts` and `postingStates` select `p.origin`. Ranking does not read `posted_at`, so undated pasted rows sort by `discovered_at` like any other row.

#### Evaluation reuse (PD-2.2 to PD-2.4, PD-3)

- **Unchanged:** `PostingEvaluator.evaluateOnce`'s order (D13 deferral, the hidden gate, which pasted rows always pass, the cost-pause check, then `moveToChecking`), the extraction prompt (`buildExtractionPrompt`, `POSTING_TEXT_LIMIT` slice, `<`/`>` neutralised inside `<posting>`), technology and key-skill verification against quotes, Eligibility, Match, `ats_fit`, and `recordEvaluation`.
- **Pasted-only change 1: no title pre-filter.** `prefilter_skip` stays null, because the pre-filter only avoids AI spend on discovered postings.
- **Pasted-only change 2: no early preference skip.** `evaluateOnce` does not take the early `skipByPreferences` exit for a pasted row. The verdict transaction already re-applies the preference skip under lock (`decidePreferenceSkip`), so the stored decision is the same skip with its reason. The difference is that Eligibility, Match, `technologies` and `ats_skills` are recorded, so the resume gets a meaningful ATS score (Goal 1, PD-3.4). The cost is one existing evaluation per paste, which the Candidate asked for. This adds no new AI call type (PD-6.2).
- **Application creation** (`DocumentsRepository.createIfRanked`): `postingStates` returns `pastedDescription`. For a pasted posting:
  1. The order of checks up to `not_eligible` is unchanged. The four "still checking" statuses are still refused (PD-3.1), and `hidden` cannot happen.
  2. The `candidate_posting` row is read FOR SHARE.
  3. `insertOnce` runs with statuses `('ranked','skipped','excluded')` and **no** override columns.
  4. A request carrying an `acknowledgement` for a pasted posting is refused `override_not_allowed`, so no override is ever recorded (PD-4.4).
  5. The response `applyAnyway` on the posting detail is `null` for pasted rows, so the UI shows no override dialog.
- **Unchanged downstream:** documents (`document-generation.ts`, which reads the first 12,000 characters of `posting_text` as for every posting, inside `neutral()` and `<posting>`), claim validation, the meaning check, PDF and DOCX rendering, downloads, regeneration, and `ats-score.ts` on `technologies` and `ats_skills`.

#### Untrusted text and size bounds (PD-1.3, PD-1.7, PD-6.1)

- **Bounds:** 200 to 30,000 after normalisation and trimming, enforced by the API whatever the client sends, with named 400s and nothing stored. The raw schema cap is 65,536. The web form mirrors the same `.length` count.
- **Into the model only inside existing framing:** the extraction `<posting>` block with angle brackets neutralised, and generation's `neutral()` block. Neither prompt nor model purpose changes. Truthfulness is still decided by claim validation against Career Profile facts. Keywords count only when the verifier finds their quote in the text, and the score is computed by deterministic code. Instructions in the text therefore cannot change Eligibility (rules computed in code from extracted fields with quotes), the cap, the score or validation. Tests from PD-6.1 cover this.
- **Stored and shown as plain text:** React text nodes with `white-space: pre-wrap`. Never `dangerouslySetInnerHTML`, never Markdown.
- **Never logged:** log lines carry posting ids and error names only, as `pasteLink` does today. Request-body logging stays off for this route. Security confirms the Fastify logger configuration does not serialise bodies.
- **Never emailed:** emails read titles only, never `posting_text`.
- **Retention (PD-6.5), the real lifecycle.** Pasted text is kept while the Candidate holds the posting, exactly like other posting text.
  - Deleting detailed records (`details-deletion.ts` `deleteDetailsLocked`) and the automatic expiry (`retention-runner.ts`) never delete `candidate_posting` or `job_posting` rows. They leave the posting, and its text, in place, as they do for every posting.
  - The only path that removes a posting is `RecordsService.clearMinimalRecord` (`records.service.ts`, about lines 128 to 140). It deletes the Candidate's `candidate_posting` hold and then calls `deleteUnheldPosting`, which deletes the private row and its text, because nobody else holds it.
  - No posting-delete route, account deletion or data export exists today, so none applies.
  - This epic adds no new deletion path or sweep, which gives PRD parity with other posting text. `clearMinimalRecord` runs in the Candidate's scope, so it sees the private row under the forced RLS (confirmed by Backend on `epic-0010/be`).

#### Spend and pause interplay (PD-6.2 to PD-6.4)

There is no new spend category and no new call. The extraction, generation and meaning-check calls go through `ModelGateway` → `SpendLedger.reserve` as today, and the ceiling check runs before each paid call.

| State | Paste | Evaluation | Documents |
|---|---|---|---|
| Normal | Stored | Runs in-process after the response | Generated on request |
| Cost pause | Stored | `markWaiting`, then the existing worker pick-up when the pause ends | Refused as today |
| Global pause | Stored | Runs (EPIC-0001 r3, as for pasted links) | Generation stops as today |
| `evaluationAllowed` false (D13) | Stored as `waiting_to_be_checked` | None | n/a |

#### API surface outline (the Backend Engineer writes the exact contract)

- **`POST /v1/job-postings/links`** (same route, same CSRF and session).
  - Request: `{ url?: string ≤2048, description?: string ≤65536 raw, title?: string, company?: string }`, strict.
    - `url` only: today's behaviour, byte for byte.
    - Neither `url` nor `description`: today's `job_link_empty`.
  - New named 400s: description too short, description too long, job title required, company required, job title too long, company too long (over 200 characters, refused, not cut). Contract names them, for example `job_description_too_short`.
  - New 409: `posting_still_checking`.
  - Response adds:
    - `descriptionOutcome`: `stored | stored_lookup_failed | attached | replaced | already_pasted | employer_page_used | unchanged_has_application`, or null for link-only. Authoritative values: `api-contract.md` v1.27.0.
    - `applicationId`: uuid or null, so the result can point to an existing Application (PD-5.3).
  - Statuses: 201 created, 200 otherwise.
- **`JobPostingSummary`:**
  - `origin` adds `"pasted_description"`.
  - `applicationUrl` and `applyUrl` become nullable and are null for a description-only posting. The URN sentinel never leaves the API. Map it with one helper at the response boundary, and use the same helper for `application.applicationUrl` and records.
  - `applyAnyway` is null for pasted rows.
  - Detail keeps `postingText`, now also the pasted text.
- **Application summary and detail:**
  - Add a manual-only marker (for example `manualOnly: boolean` from `apply_mode = 'manual'`) and the origin (`pasted_description`), so lists can show the mark (PD-4.4).
  - `override` is always null for these.
  - Detail `posting` already carries the decision, skip reason and violated rules for the warning (PD-4.3).
- **`POST /v1/applications`:** for a pasted posting, ranked, skipped and excluded all create without an acknowledgement. An acknowledgement is refused `override_not_allowed`.
- **`POST …/queue`, `POST …/sample`, `POST …/sample/approve`:** `409 manual_application_only` for manual postings.

#### Frontend touch points (FSD, DESIGN.md, shared/ui)

- **`features/paste-job-link`:**
  - `paste-job-link-form.tsx` gains:
    - an optional description textarea with a live `.length` counter and the 200/30,000 limits, blocking send when over;
    - job title and company inputs, required as in OQ-1 and also shown for an ATS link (optional there);
  - `model/job-link.ts` mirrors validation.
  - `use-paste-job-link.ts` sends the new body and maps each `descriptionOutcome` and the new errors to Copywriter lines.
  - Used unchanged by `add-job-link.tsx` (Home and Job Postings) and `check-this-job-section.tsx` (Hiring), so both send the same request (PD-1.1).
- **`entities/job-posting`:** schema types for the new origin, nullable links and response fields.
- **`components/posting-list`:** the Pasted mark. A null link renders no outbound link.
- **`pages/posting-detail`:**
  - a "pasted by you" line;
  - the description as plain text;
  - a skipped or excluded warning naming the skip reason or each violated rule;
  - the create action without the Apply anyway dialog (OQ-6: no confirmation).
- **`entities/application`, `pages/applications`, `pages/application-detail`, `features/prepare-application`, `features/review-sample` and queue actions:**
  - the manual-only and pasted mark, and never the Override badge;
  - the same decision warning;
  - Queue, Make sample and Approve actions hidden for manual-only Applications. The backend still refuses them.
- **Copy:** every new string comes from the Copywriter's deck.

### Data flow

**Journey 1: description-only paste of a LinkedIn job, then documents.**
1. The SPA posts `{ description, title, company }`.
2. The api normalises and bounds the text and cleans the names.
3. In one transaction, under an advisory lock on the fingerprint, the api finds no duplicate. It inserts the private `job_posting` (`urn:` key, `manual`, owner) and `candidate_posting` (`checking`), and answers 201. No outbound request is made.
4. The in-process evaluation:
   1. reserves spend;
   2. extracts from `posting_text` (≤30,000 characters, inside `<posting>`);
   3. verifies quotes for technologies and key skills;
   4. computes Eligibility, Match and `ats_fit`;
   5. writes `eligibility_result`, `match_evidence`, `candidate_posting.status` (ranked, skipped or excluded, with any preference skip applied under lock), and `technologies`, `ats_skills` and `role_family` on the private row only.
5. The Candidate opens the posting (visible, Pasted mark, warning if not ranked) and creates an Application. The pasted branch locks the hold FOR SHARE and inserts `application` with no override.
6. Generate documents runs the existing path: reserve, generate, validate claims, meaning check, render PDF and DOCX, store, score the ATS. The Application ends `documents_ready`. Queue and Sample are refused with 409, and the claim refuses it.

**Journey 2: Greenhouse link plus description.**
1. Link and description pass validation, and the link is not held.
2. `lookUpAtsPosting` (public API, allowlisted host).
   - Success: the unchanged `storeOnce` stores a shared `pasted_link` row, the description is discarded, and the response says `employer_page_used`. Today's rules apply, including automatic submission eligibility.
   - Failure: Journey 1 from step 3, keyed by the normalised link, manual-only even though the host is Greenhouse.

**Journey 3: re-paste of a known non-ATS link with a description.**
1. The Candidate already holds the shared empty row from an earlier link-only paste.
2. In one transaction, under the advisory lock: no Application exists, so the api inserts a private row and hold, deletes the old hold, and calls `deleteUnheldPosting` on the shared row (deleted only if no one else holds it).
3. The evaluation starts.
4. A later paste with different text replaces the text in place (rule b) unless the row is `checking` (409) or an Application exists (rule c).

### Scalability and constraints

Load is one Candidate's manual pastes, a few a day each, on a single-VPS install with a handful of Candidates. The first cost is AI spend, not the database: every pasted description is one full evaluation, plus generation when asked. The existing monthly ceiling and cost pause bound it. A Candidate pasting in a loop is limited by the ceiling, not by a rate limit. 📌 POST-LAUNCH: a per-Candidate paste rate limit if abuse appears.

Private rows grow `job_posting` by one row per paste, which is negligible. The RLS predicate (`owner_candidate_id is null or …`) adds a cheap filter to every `job_posting` scan. The hot list query already filters by `candidate_posting`. A 30,000-character text is about 120 KB worst case per row, which is TOASTed. At 10 times the Candidates nothing structural changes. What would change first is evaluation concurrency (`EVALUATION_SLOTS` in the api process), shared with pasted links.

### Hard-to-reverse decisions

- **Private rows in the shared `job_posting` table (ADR 0013).** Once Applications and documents reference them, moving the text elsewhere needs a data migration. Made anyway because it is the only design that reuses evaluation, ATS, documents and lists without forking them and without leaking derived keywords.
- **Forced RLS on `job_posting`.** Every future query on the table runs under the policy. Any future unscoped job that must see private rows has to run in the owner's scope. Made anyway because Candidate data in this codebase is always behind forced RLS (EPIC-0002), and shared rows are unaffected in every scope.
- **Synthetic `pasted:<id>` requisition and `urn:eve:pasted:<id>` URL in Application keys.** These are persisted in `application` and records. Made because it keeps every NOT NULL and unique key intact. The API boundary hides the URN.
- **Manual-only as `apply_mode = 'manual'` plus a CHECK.** Future "allow automatic for pasted" would need the CHECK dropped. That is intended: it makes the rule a database invariant, not a convention.
- **No early pre-filter or preference exit for pasted rows.** This spends one evaluation on a job the Candidate's preferences would skip. It is reversible in code, but it is a visible spend behaviour. Gherkin should pin it.

### What this design defers

- Mark a pasted Application as applied (OQ-7) 📌 POST-LAUNCH.
- Editing a pasted description after an Application exists, and regenerating from it (PRD backlog). Rule (c) refuses it today.
- File or screenshot upload, and extracting title and company from the text (PRD backlog).
- Documents for readable but ineligible ATS postings beyond the Apply anyway bounds (PRD backlog).
- A per-Candidate paste rate limit 📌 POST-LAUNCH.
- Generation reading more than the first 12,000 characters of long descriptions. This is existing behaviour for every posting, noted under risks.
- Merging a concurrent link-only and link-plus-description paste of the same new link (accepted race above).

### Risks

- **R1: a shared-scope or unscoped code path that must see private rows.** Under forced RLS it silently sees nothing. Mitigation: Backend greps every `job_posting` read for scope (`forShared`, migrations, sweeps), and an integration test runs `clearMinimalRecord` and the evaluation worker on a private row.
- **R2: lost CHECK constraint names.** Names generated in 0004 and 0019 could differ. Mitigation: `up` looks them up by `pg_constraint` and fails loudly, and the migration test runs up, down, up.
- **R3: the URN leaks to the UI or a fetcher.** Mitigation: one response-boundary helper and a contract test. Any http client rejects non-http(s) schemes, and `checkPastedLink` never yields one.
- **R4: the fingerprint is too strict.** A re-paste with one changed character creates a second posting. Accepted, because this is the OQ-4(d) owner default.
- **R5: long descriptions.** Generation uses the first 12,000 characters (existing). Requirements late in a 30,000-character paste may not shape the documents. Keywords still come from the 30,000-character extraction, so the ATS score covers them.
- **R6: extra spend from the dropped early preference exit.** Bounded by the ceiling, and visible in the spend ledger under the existing evaluation purpose.
- **R7: prompt injection through pasted text.** Mitigated by the existing framing, deterministic rules, quote verification and claim validation. Security's threat model should still include PD-6.1 payloads aimed at the meaning check and at quote verification, for example text that quotes a skill so the verifier accepts it as a posting keyword. That is correct behaviour: posting keywords come from the posting. It cannot add the skill to the resume, because claim validation blocks it.

### Public routes changed

`no`. All changes are on authenticated SPA pages (Home, Job Postings, Hiring, posting detail, Applications, application detail) and on the existing authenticated `POST /v1/job-postings/links`. No public route, rendering strategy, metadata or crawl configuration changes. SEO stays skipped.

Public routes changed: no
Infra change: no. One database migration ships with the normal deploy. There are no new services, environment variables, hosts, egress rules, containers or CI steps, so DevOps stays skipped.

### TL;DR for downstream agents

A pasted job description becomes a **Candidate-private `job_posting` row**. The key is a synthetic `requisition_id = 'pasted:<id>'`, plus the normalised link or `urn:eve:pasted:<id>` as `application_url`. The row has `origin = 'pasted_description'`, `apply_mode = 'manual'` and a new `owner_candidate_id`. Exactly one `candidate_posting` row, the owner's, holds it. Migration `0031-pasted-description` (with a lossless `down`) widens both origin CHECKs and adds `owner_candidate_id` and `paste_fingerprint`. It adds CHECKs that tie pasted ⇒ owner ⇒ manual, two partial unique indexes for duplicates, and forced RLS on `job_posting` that hides owned rows from every other scope (ADR 0013). Everything downstream is reused unchanged because the row is a normal posting: the evaluator and its prompt framing and 30,000 limit, Eligibility, Match, ATS keywords, documents and the ATS score. Pasted rows skip only the title pre-filter and the early preference exit, so they always get keywords. The EPIC-0006 visibility rules exempt them, and Application creation accepts ranked, skipped or excluded with no override recorded. Re-paste rules (OQ-3 and OQ-4) run in one transaction under a per-(Candidate, key) advisory lock: a readable ATS link wins, a link with empty text gets a new private row and the old hold is dropped, a private row is replaced unless it is `checking` (409) or has an Application, and duplicate description-only pastes are matched by fingerprint. **Backend:** manual-only is the single predicate `apply_mode = 'manual'`, and you must add it to `queue`, `makeSample`, `approveSample` and `claim` (`409 manual_application_only` or `not_claimable`). The link-only path must stay byte-for-byte unchanged. **DevOps:** nothing to do, no infrastructure change. **Security:** the privacy boundary is the private row plus forced RLS on `job_posting`. Verify that no unscoped path reads or writes private rows, that pasted text never reaches logs, emails or HTML rendering, and that no linkedin.com or Google request is possible from the paste path. **Frontend:** one shared paste form gains description, title and company fields. Show a Pasted mark and a manual-only mark, never offer Queue, Sample or the Apply anyway dialog for these, and render the text only as plain text.
