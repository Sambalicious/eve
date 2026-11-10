# EPIC-0014 Outreach messages: architecture (r1)

## Changes in r1

Cause: the owner's decision on G1 (`design-spec.md` section 14), carried into `prd.r1.md`. In a `blocked` Run only, the first sentence that failed is stored as its own field so the Outreach section can quote it. Every other v1 decision stands. New text is marked "(r1)". Where r1 changes a v1 decision, the table below says which.

| Where | v1 | r1 |
|---|---|---|
| D1 columns and checks | No sentence column | New nullable column `first_failed_sentence` (text), three checks, and a statement that it sits outside the all-or-none text group |
| D2 migration and tests | Table, policy, marker, catalog lists | Same migration (0040 has not shipped, so the column is in its `create table`). Catalog and migration tests gain column, constraint and two-Candidate cases |
| D3 retention | Rows deleted by `deleteDetailsLocked`; running-row rule | Unchanged in mechanism. Confirmed explicitly that the sentence is a column of the row, with no separate path and no shorter clock. Running-row rule re-stated with the sentence |
| D4 contract | `outreachItemSchema` without the field; v1.31.0 | Adds `firstFailedSentence` (required, nullable, non-null only with `lastFailure` `blocked`). **No second version bump**: v1.31.0 is not yet published. Strict-schema analysis added |
| D5 pipeline | A dropped sentence is counted and discarded | Each part carries its raw text and its position. Step 3 to 7 failures are recorded by position. A blocked Run keeps the lowest position. Splitting now runs before normalising so the raw text survives |
| D7 failure mapping and logs | `blocked` stores the cause only | `blocked` stores the cause and the sentence. Every other ending clears it. Logs gain one enum field, never text |
| D8 Reader name | The Run never selects the name | Narrowed: the Run's inputs never select it. Two repository writers read it inside their own transaction for one comparison, after the last model call, and never return it |
| D10 and D11 writers | Three writers | Four: `finishBlocked` is new. The failure writer's type excludes `blocked`. The name writer may null the sentence |
| D13 (new) | None | The first failed sentence in full: column, lifecycle, selection rule, stored form, length bound, privacy enforcement, ready Runs |
| D14 (new) | None | Decisions on designer gaps G4, G7 and G11 |
| Risks, needs, tests, open decisions, findings, TL;DR | v1 | Extended. Open decisions 8 and 9 are new; 1 to 4 and 7 are marked as settled by the orchestrator (`CURRENT.md`) |

Not changed by r1: the table and its other columns, the routes and their status codes, the budgets, the counting unit, the shared-code seam in D5 (r1 adds no shared-code change: the selection is outreach-only), the gateway calls, the cost figures, the lock order, `OUTREACH_TABLES`, the retention mechanism, and the "Public routes changed: no" answer.

Inputs: `prd.md`, `prd.r1.md`, `design-spec.md` (section 14), `CURRENT.md` (orchestrator decisions), `.agents/skills/architect.md`, `CONTEXT.md`, `README.md`, ADRs 0002, 0004, 0006, 0007, 0009 and 0011, `apps/api/src/documents/` (service, repository, claims, meaning check, generation, contact detail, `blocked_claim*` storage), `apps/api/src/career-profile/claim-check.ts`, `apps/api/src/ai/model-gateway.ts`, `apps/api/src/spend/`, `apps/api/src/records/` (deletion and retention), migrations 0005, 0016, 0017, 0022, 0033, 0038, 0039 and `schema-markers.ts`, `packages/contracts/src/` (documents, errors, controls, leads), and the RLS catalog test. Code was read in this worktree, not run. Where a statement below depends on something I did not run, it says so.

Terms for `CONTEXT.md` under Correspondence (the orchestrator adds them, as the PRD asks): **Outreach Message**, **Referral request**, **Introduction**, **Application note**, **Reader**, and (r1) **First failed sentence**, with the definitions in the PRD.

## Core technical problem

The hard part is not storage or routes. It is holding a truth guard built for 600-word documents to a 500 to 800 character text that is written for a stranger. Three things make short text harder than a résumé:

1. A document line can fall back to a fact's own wording. A message sentence cannot, so the only safe repair is to drop the sentence, and one dropped sentence can empty a three-sentence text.
2. The Ask sentence ("would you refer me?") cites no fact, and the existing claim check is written so that a line with no cited fact can never pass (`needsMeaningCheck` returns false for it, and `checkLine` then returns "needs a judge"). Asks need a path through the same code, not a second guard.
3. The text has a hard character budget that includes a greeting the model never writes and a name the model never sees, so the budget must be enforced by code on whole sentences.

(r1) A fourth, narrower problem: the owner wants one rejected sentence on screen. That sentence is, by definition, text the guard refused. It must reach the Candidate's page and nowhere else, so the design has to say where it is held, for how long, and which code may touch it (D13).

Everything else is plumbing that follows the Tailored Documents precedent.

## Architecture decision

A new Nest module `apps/api/src/outreach/` inside the existing modular monolith (ADR 0004). It runs in the `api` process, the same way document generation does, calls Anthropic only through `ModelGateway` (ADR 0006), and reads the Candidate's rows only through `TenantDatabase` (ADR 0009). One new table, three new routes, one new contract file, one new migration, and a small number of additive exports in shared claim code.

Ruled out:

| Alternative | Why not |
|---|---|
| Put outreach in `DocumentsService` | It is already about 700 lines, and any slip in shared code risks AC 13.1 (documents unchanged). A separate module can import only what it needs. |
| A pg-boss job on the worker | The worker has a read-only document volume and no gateway wiring today, and the run is one call of under a minute. Documents run in the api process for the same reason. The cost is recorded under Scalability. |
| A second guard written for outreach | Two guards drift. The PRD requires the same claim rules (AC 2.3, 13.1). Outreach reuses the guard and adds only what outreach alone needs. |
| Server-sent events or websockets for the writing state | New transport for a one-minute wait. The web already polls while documents generate (`refetchInterval`). |
| (r1) Reuse `application.blocked_claim` for the quoted sentence | AC 9.4 forbids touching the Application row, and `blocked_claim` belongs to the documents flow (EPIC-0009). The sentence lives on the outreach row with the cause it explains. |

## System context diagram

```
Candidate browser (dashboard, private)
  |  GET  /v1/applications/:id/outreach            (3 items + approved profile version)
  |  PUT  /v1/applications/:id/outreach/:kind/reader-name -> 200   (page does this first when the name is unsaved, D14 G4)
  |  POST /v1/applications/:id/outreach/:kind/write       -> 202, run in background
  |  Copy / mailto: link  ......... stays in the browser, no request
  v
apps/api (Nest, Fastify)  ---------------------------------------------+
  OutreachController -> OutreachService -> OutreachRepository          |
        |                    |                                         |
        |                    +--> DocumentsRepository (read-only: Application, posting,
        |                    |        approved profile, contact row; for filtering and the guard only)
        |                    +--> shared claim code: checkSentence (document-claims),
        |                    |        needsMeaningCheck, postingGuard, containsContactDetail,
        |                    |        meaning-check schema/prompt/builder, dedupeLines
        |                    +--> outreach-rules.ts (outreach-only deterministic checks)
        |                    +--> failed-sentence.ts (r1: cap and Reader-name comparison, pure)
        |                    +--> ModelGateway.generateObject x (1 write + at most 1 judge)
        |                              |  approval -> key -> reserve (ledger) -> ai_call -> one HTTPS request -> settle
        |                              v
        |                         Anthropic (api.anthropic.com, fixed host, no new host)
        v
PostgreSQL 17: outreach_message (new, forced RLS; holds the first failed sentence of a blocked Run),
               application, career_profile_version, job_posting, candidate_contact, ai_call, spend_entry (existing)

worker: retention.daily -> deleteDetailsLocked (shared) -> also deletes outreach_message rows
```

## Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Storage | New table `outreach_message`, one row per (Candidate, Application, kind), holding text, Reader name, run state, last failure and (r1) the first failed sentence of a blocked Run | AC 9.4 forbids touching the Application row; `recordDocuments` deletes all document rows on regenerate; one row makes the text swap one statement | Easy to add columns, Hard to split |
| Guard | Reuse the document guard per sentence through one exported wrapper, plus an outreach-only rules file | AC 2.3 and 13.1 | Easy |
| Asks | Sent to the existing meaning check on every run, claim-checked with no facts | They cannot be decided by code alone | Easy |
| Budget | Prompt states it, code enforces it by dropping whole sentences from the end; unit is Unicode code points, matching Postgres `char_length` | AC 4 | Hard (stored data and tests depend on the unit) |
| Names in text | Model writes `{role_phrase}` and `{company_phrase}`; code fills them | Matches SEC-403: the model never types the target's names | Easy |
| Greeting and name | Code only; name stored apart from text; server composes `text` | AC 5.4, 5.8 | Easy |
| Run model | 202 plus background task in the api process, polling | Documents precedent | Easy |
| Keeping the last text | Four repository writers; the failure writer never names a text column or a sentence value | AC 7.1, 7.2 | Easy |
| (r1) Quoted sentence | One nullable text column on the same row, set only by `finishBlocked`, cleared by every other writer, tied to `last_failure = 'blocked'` by a check | PRD AC 7.10; one atomic write with the cause | Easy (drop the column) |
| (r1) Quote length | 400 code points, equal to the model's per-sentence limit, so nothing is cut in practice | A larger cap would be dead range | Easy to raise by migration |
| Contract | New file `outreach.ts`, new routes, one new error code, no existing response changed; (r1) one new item field, still v1.31.0 | R10 and AC 13.2 | Easy |
| Cost label | Reuse `"document generation"` (settled, `CURRENT.md`) | A new label extends a strict enum in `/v1/controls` | Easy |
| Retention | Same code path (`deleteDetailsLocked`), plus a running-row busy check; (r1) covers the sentence with no extra code | AC 12.1 to 12.3 | Easy |
| Public routes | None | Private dashboard only | Not applicable |

---

## D1. Where the three texts are stored

**Decision.** One new table, `outreach_message`, one row per (Candidate, Application, kind). A row can exist before any text does, because the Reader name can be saved first (AC 5.6).

| Column | Type | Rules |
|---|---|---|
| `id` | uuid, primary key | |
| `candidate_id` | uuid not null | FK to `candidate(id)` on delete cascade (ADR 0009) |
| `application_id` | uuid not null | FK to `application(id)` on delete cascade, as `tailored_document` does |
| `kind` | text not null | check in `referral_request`, `introduction`, `application_note` |
| `reader_name` | text null | check null or `char_length` 1 to 40. Stored after validation (D8) |
| `body` | text null | The model-derived part, tokens already filled, no greeting. Check: `char_length(body)` at most 550 for `referral_request`, 750 for `introduction`, 450 for `application_note` (the body budgets, AC 4) |
| `sentences` | jsonb null | The kept sentences in order as `{kind, text, factIds}`, for audit and a later "edit before copy". Never sent in an API response in v1. Holds kept sentences only: never a dropped one |
| `profile_version` | integer null | check greater than 0. The approved version the Run started with |
| `written_at` | timestamptz null | |
| `last_failure` | text null | check matches `^[a-z][a-z_]{0,39}$`. A cause string, never text |
| (r1) `first_failed_sentence` | text null | The first sentence that failed in a `blocked` Run, verbatim. Rules in D13. Checks below |
| `run_status` | text not null default `'idle'` | check in `idle`, `running` |
| `run_id` | uuid null | The claim token of the Run in flight |
| `run_started_at` | timestamptz null | |
| `created_at`, `updated_at` | timestamptz not null | |

Cross-column checks:

- `(body is null) = (sentences is null) = (profile_version is null) = (written_at is null)`. A text is all four or none. This is the database side of "a half-written text cannot be observed" (AC 7.1). (r1) `first_failed_sentence` is **not** in this group: a blocked Run with no earlier text has a sentence and no body, and a blocked Run with an earlier text has both, from different Runs.
- `(run_status = 'running') = (run_id is not null and run_started_at is not null)`.
- (r1) `outreach_message_failed_sentence_blocked`: `first_failed_sentence is null or (last_failure = 'blocked' and run_status = 'idle')`. This is the constraint the PRD asks for: the sentence exists only with the cause `blocked`. It also gives "never with a ready body from the same run" without a Run concept in the database: the only writer of a body, `finishReady`, sets `last_failure` to null in the same `update`, so the check forces the sentence null in that same write. A running row cannot hold one either, so `claimRun` must clear it (D13).
- (r1) `outreach_message_failed_sentence_form`: `first_failed_sentence is null or (char_length(first_failed_sentence) between 1 and 400 and first_failed_sentence !~ '^\s' and first_failed_sentence !~ '\s$' and first_failed_sentence !~ <the CONTROL_CHARACTERS class>)`. Length 400 in code points, trimmed, and none of the control characters the write schema already refuses (`document-generation.ts` `CONTROL_CHARACTERS`; line feed, carriage return and tab stay allowed, as there). The migration author writes the class as a Postgres regular expression equal to that constant.

Indexes:

- Unique `(candidate_id, application_id, kind)`. It is the leading-`candidate_id` index ADR 0009 asks for, the upsert conflict target, and it answers every lookup by Application. No other index: a Candidate has at most 3 rows per Application, and the table is read by Application id. (r1) The new column needs no index.

**Why `body` and `sentences` both.** `body` is what is shown and copied. `sentences` records which fact ids backed each sentence, so a stale or disputed text can be audited without re-running anything (the stale case in D12 uses it later). One repository function builds both from one list, so they cannot differ. The duplication is under 1 KB a row. (r1) A row now adds at most 400 code points for the quote, under 1.6 KB.

**Rejected.**

| Alternative | Why not |
|---|---|
| Nine to twenty-four columns on `application` | AC 9.4 says writing a text leaves the Application unchanged including `updatedAt`. `application` is the hot row of the submission state machine; every outreach write would contend with it. `deleteDetailsLocked` would need to null more columns. |
| A jsonb column on `application` | Same contention, and no constraints. |
| Reuse `tailored_document` with new kinds | Its `kind` check, its non-null storage names and hashes, and `recordDocuments`, which deletes every document row of an Application on regenerate, would erase outreach texts whenever documents regenerate. AC 9.2 says the two are independent. |
| Two tables (texts, runs) | The text swap in AC 7.1 would need a transaction across two tables for no gain. |
| Composite FK `(candidate_id, application_id)` to `application` | Needs a new unique index on a hot table. The repository always reads the Application by `candidate_id` first, and RLS `with check` refuses a foreign `candidate_id`, which is the same protection. Follows `tailored_document`. |
| Store `reader_name` in the browser only | AC 5.7 says it is stored per Application and Kind and shown after a reload. |
| (r1) Put the quote inside `last_failure` | That column is a cause code with a strict pattern and is read by the web as a code. A free sentence there would break the pattern check and mix a code with content. |
| (r1) Store the quote inside `sentences` | `sentences` is the kept text's audit trail; a failed sentence in it would let a later feature mistake it for kept text. It stays a separate field, as the PRD says. |

**Consequences.** A row with no text, no name and no failure can remain after a name is cleared. It is harmless; `GET` treats it as "not written". The row is deleted with the Application's details (D3).

## D2. RLS, table classification, migration and schema marker

**Decision.** Follow the pattern since 0022, as `candidate_view_setting` (0033) did, not the one `lead` (0038) used.

- The table is a **Candidate** table (ADR 0009 classes: Candidate, shared, identity). Forced RLS, one policy named `outreach_message_candidate`, `for all`, whose `using` and `with check` are `candidate_id = (select public.bound_candidate()) and candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid`. The catalog test asserts exactly this text for every `<table>_candidate` policy. (r1) Policy and forced RLS are table-level, so the new column is covered by them. No column-level grant is added, and a test asserts there is none (below).
- The migration exports `OUTREACH_TABLES = ["outreach_message"] as const`, like `SIMPLIFY_EVE_TABLES`. `0016`'s `CANDIDATE_TABLES` is frozen history and is not edited. The catalog test file adds `OUTREACH_TABLES` to both its `RLS_TABLES` list and its "every table is classified" list, or it fails by design.
- Migration `0040-outreach-messages` (D19: the next free number at merge, and merge order decides). It is additive and empty: no backfill, no change to an existing table. (r1) It has not shipped, so `first_failed_sentence` and its two checks are part of the same `create table`, not a second migration. Its last statement is `recordSchemaMarker(db, "0040-outreach-messages")`, and the name is appended to `SCHEMA_MARKERS`. Grants come from the owner's default privileges on the next migrate step, as for 0033 and 0038. `down` is development only.
- `schema.ts` gains `OutreachMessageTable` and `Database.outreach_message`. (r1) `first_failed_sentence: string | null`, not `Generated` for inserts that omit it, because `claimRun` writes it explicitly as null.
- Tests that enumerate migration names change with it: `qa-migration-numbers.spec.ts` (says "0001 to 0039" and pins the last name), `database.int-spec.ts`, `slice1-upgrade.int-spec.ts`, `stack-feed-migration.int-spec.ts`, `qa-hiring-isolation.int-spec.ts`, `qa-apply-anyway-bounds.int-spec.ts`, `multi-candidate-migration.int-spec.ts`, `qa-migration-seed.int-spec.ts` and `boot-marker.int-spec.ts`. These are edits to expectations about the migration list, not about behaviour.

**(r1) Added to the RLS and catalog tests.**

| Test | Asserts |
|---|---|
| Catalog (`row-level-security` family) | `outreach_message` is in both lists; the `_candidate` policy text matches; forced RLS is on |
| New `outreach-message-schema.int-spec.ts` | `first_failed_sentence` exists, type `text`, nullable. Both new checks reject: a sentence with `last_failure` null; with `last_failure` `provider_error`; with `run_status` `running`; of 401 code points; with a leading or trailing space; with a control character. Both accept a 400 code point sentence made of astral characters. The all-or-none text group still accepts a sentence with no body |
| Two-Candidate isolation (RLS) | With Candidate A's row holding a distinctive sentence: under Candidate B's binding a `select` of that column returns zero rows, an `update` touches zero rows, an `insert` with A's `candidate_id` is refused by `with check`, and with no binding every statement sees nothing |
| No column-level exception | `information_schema.column_privileges` (or the catalog equivalent) shows no grant on `outreach_message` that is narrower or wider than the table grant, so the column cannot be read through a path the policy does not cover |
| Cascade | Deleting the Candidate removes the row and its sentence |

**Rollback.** By image. An older api boots on the new schema because boot refuses only a missing marker (the EPIC-0009 precedent). The table stays. (r1) An older api never reads or writes the new column; because the column is nullable and has no default, its inserts stay valid, and no old code path inserts into this table at all.

**Rejected.** Copying `lead`'s policy (see Findings: it does not match the 0022 form the catalog test expects). Adding the table to `CANDIDATE_TABLES` (that list drives 0017's loop, which has already run, so the edit would do nothing and mislead).

## D3. Deletion, expiry and the 12-month retention job

**Decision.** Outreach rows are detailed records of the Application, removed by the one shared deletion code (`deleteDetailsLocked`) and nowhere else. (r1) The first failed sentence is a column of that row, so it counts against the 12-month retention and every deletion path **identically to the rest of the row**: it has no separate delete, no separate timer, no separate path and no shorter clock. It ends earlier only when its own cause ends (D13: the next Run starts, succeeds or fails).

1. **Delete path.** Add `outreach_message` to the table loop in `deleteDetailsLocked`, which runs for the manual endpoint (single and bulk) and for `retention.daily`. `details-deletion.spec.ts` already asserts that `records.service.ts` and `retention-runner.ts` hold no `deleteFrom` of a detail table. Its regex gains `outreach_message`, which keeps the "one code path" rule enforced. (r1) Deleting the row deletes the sentence. No other table holds a copy (D13), so there is nothing else to clear.
2. **Busy (confirmed).** A Run in flight makes the Application busy (AC 12.3). `isBusy` reads only the Application row, and AC 9.4 forbids marking the Application, so the signal is the outreach row. Add one helper in `details-deletion.ts`, `outreachRunning(trx, candidateId, applicationIds)`, true for a row with `run_status = 'running'` and `run_started_at` newer than 10 minutes (the stale rule in D10).
   - Manual deletion: after the existing `FOR UPDATE` on the Application rows, `live.some(isBusy) || outreachRunning(...)` gives the existing `409 application_state_conflict`. Bulk stays all or nothing.
   - Expiry: the retention query adds a `not exists` on a running outreach row and counts those Applications as `skippedInFlight`, the existing counter for busy rows.
   - `deleteDetailsLocked` repeats the check and throws as it does for busy rows, so a caller that forgets cannot delete under a Run.
   - (r1) Only a `running` row is busy. An idle row that holds a blocked cause and a sentence is not busy and is deleted with the rest. A row `running` for over 10 minutes is not busy either (stale), so it is deleted, and its late finisher then writes nothing (item 3).
3. **A Run that finishes after the details were deleted** writes nothing. The finisher takes the Application row `FOR SHARE` first, reads `details_deleted_at`, and returns without writing if it is set. Deletion takes `FOR UPDATE`, so the two serialise. This is the SEC-701 mechanism `lockLive` gives documents, with a weaker lock because three Kinds may finish at once and need not exclude each other. The outreach row is also gone by then, and the finisher's `where run_id = $1` would match nothing. (r1) This holds for every finisher, including `finishBlocked`: after deletion no text, cause or sentence is written.
4. **Lock order** is always Application, then outreach row (claim, finish, name save, deletion). Boot recovery touches outreach rows only. No path takes the outreach row first, so there is no cycle. (r1) `finishBlocked` and the name writer lock the outreach row `FOR UPDATE` after the Application `FOR SHARE`, which keeps the order.
5. **Candidate deletion** cascades through the FK.
6. **Expiry in production.** `RETENTION_JOB_DISABLED=1` ships on until backups exist (`CONTEXT.md`), so AC 12.2 is proven by a test that runs the job code, not by live expiry. Backups keep deleted rows for up to 30 days (ADR 0004), as for every detail record, and (r1) that includes a stored first failed sentence. The privacy copy must not promise more than that.

**(r1) Tests added here.** `details-deletion.spec.ts` and the records integration suite: manual single and bulk deletion of an Application whose three rows hold a Ready text, a name and, on one Kind, a blocked cause with a sentence: afterwards no row, no sentence in any table (a catalog-wide search of every text column for the distinctive string). Expiry does the same through the job code. A running row refuses manual deletion with 409 and is skipped by expiry; a stale running row (older than 10 minutes) is deleted. `finishBlocked` after deletion writes nothing.

**Rejected.** An in-memory "running" set in the api: the worker runs expiry and cannot see it. Making the Application `state` busy: violates AC 9.4 and 9.2. A new deletion function for outreach: the exact drift `details-deletion.spec` ("one deletion code path") guards against. (r1) A shorter expiry for the sentence alone: not asked for, and a second clock is a second path.

## D4. API surface and contract

All routes sit behind the existing session and CSRF guard, return `cache-control: no-store`, and use the usual uuid check (a malformed id is `404 not_found`).

| Route | Verb | Request body | Success | Errors |
|---|---|---|---|---|
| `/v1/applications/:id/outreach` | GET | none | 200 `OutreachResponse` | 404 `not_found` |
| `/v1/applications/:id/outreach/:kind/write` | POST | none | 202 `OutreachItem` | 404 `not_found` |
| `/v1/applications/:id/outreach/:kind/reader-name` | PUT | `{ readerName: string \| null }` | 200 `OutreachItem` | 400 `bad_request` (malformed body), 404 `not_found`, 422 `outreach_reader_name_invalid` |

`:kind` in paths is `referral-request`, `introduction` or `application-note` (kebab, as downloads use `cover-letter`). JSON values are snake case. An unknown kind is `404 not_found`.

**`404 not_found` covers all of:** a missing Application, another Candidate's Application (RLS hides it, AC 12.4), and an Application whose details are deleted (AC 12.1 and the edge-case table). This differs from `startGeneration`, which answers `409 application_state_conflict` for deleted details. The PRD asks for not-found here, so it wins (settled: open decision 4).

**`POST write` is idempotent.** It claims the row in one statement (D10). If a Run is already in flight it returns the same 202 with `status: "running"`, starts no call and reserves no spend (AC 7.6, C-OM-38 shows no error). It is never 409. It does not pre-check approval, key, profile or pause: those end the Run in the background with a stored cause or, for pauses, no cause (D7), as `generate` does.

(r1) **No route accepts the first failed sentence.** It is write-only for the Run and read-only on `GET`, `POST` (the running item) and `PUT` (the recomposed item). Its absence from every request body is what keeps it out of request logs and error bodies.

**Contract (`packages/contracts/src/outreach.ts`, exported from `index.ts`, version v1.31.0 unless another epic merges first).** Every object is `.strict()`.

- `outreachKindSchema`, `OUTREACH_KINDS` (fixed order: referral request, introduction, application note).
- `OUTREACH_BUDGETS`: total 600, 800, 500 and body 550, 750, 450. `OUTREACH_GREETING_RESERVE = 50`. `READER_NAME_MAX = 40`.
- (r1) `OUTREACH_FIRST_FAILED_SENTENCE_MAX = 400` (code points).
- `outreachItemSchema`: `kind`, `status` (`idle` or `running`), `readerName` (string or null), `text` (string or null, greeting plus body as copied), `profileVersion` (positive int or null), `writtenAt` (iso datetime or null), `lastFailure` (string or null), and (r1) `firstFailedSentence`.
- `outreachResponseSchema`: `{ items: OutreachItem[] (always 3, fixed order), approvedProfileVersion: int | null }`. The page derives "stale" by comparing `profileVersion` with `approvedProfileVersion` (G7, D14).
- `readerNameRequestSchema`: `{ readerName: z.string().max(500).nullable() }` (the raw cap only bounds input; the real rule is the validator).
- `OUTREACH_FAILURE_CAUSES` (const array for api typing and web narrowing): `not_approved`, `not_configured`, `no_career_profile`, `provider_error`, `timed_out`, `invalid_output`, `blocked`, `over_budget`, `interrupted`, `unexpected`. **The wire type is a string matching `^[a-z][a-z_]{0,39}$`, not the enum**, as `blockedClaimCause` is (EPIC-0009), so an unknown cause renders C-OM-29 and a new cause never needs a web-first deploy (AC 11.3).
- Pure helpers used by both api and web so one function decides every figure: `outreachLength(text)`, `composeOutreachText({kind, readerName, body})`, `validateReaderName(input)`, `outreachSubject(...)` (G11, D14), and the path helpers.
- `OUTREACH_ERROR_MESSAGES = { outreach_reader_name_invalid: <C-OM-37 text> }`, byte for byte from the copy deck, merged into `API_ERROR_MESSAGES` as the paste and advanced codes are.
- `errors.ts` gains `outreach_reader_name_invalid`. `STATUS_BY_CODE` and `API_ERROR_MESSAGES` are exhaustive `Record<ApiErrorCode, ...>`, so the api will not compile until both get it, and the web's contract handlers must map it to 422.

### (r1) The `firstFailedSentence` field

| Property | Decision |
|---|---|
| Name | `firstFailedSentence` (camel case in the schema, as `blockedClaim` is; the column is `first_failed_sentence`) |
| Type | `z.string().min(1).max(OUTREACH_FIRST_FAILED_SENTENCE_MAX * 2).nullable()`. The raw cap is in UTF-16 units and is twice the 400 code point limit, so a legitimate sentence of astral characters is never rejected by Zod. The real limit is the database check and `capFailedSentence` (D13), the same rule as for `reader_name` |
| Optionality | **Required key, nullable value, always present on every item.** It is a new schema in its first publication, so no older reader exists, and a required nullable key gives the web one shape and cannot be forgotten by the api. This differs from EPIC-0009's `.nullable().optional()`, which was needed there because the schemas it extended already had readers |
| Present only for a blocked Run | The value is non-null only when `lastFailure` is `blocked` **and** a sentence is stored. For `running`, a Ready item with no failure, every other cause, and a pause it is `null`. The api mapper applies the rule itself (`lastFailure === 'blocked' ? row.first_failed_sentence : null`) on top of the database check, as `documents.service.ts` guards `blockedClaimCause` today |
| No Zod refinement | The schema does **not** refine "non-null only with `blocked`". A refinement would turn an api bug into a page that fails to parse. The invariant is held by the database check and the mapper, tested in the api. The web narrows instead: it renders the quote only when `lastFailure === 'blocked'` and ignores the field otherwise (AC 11.3) |
| Content | Plain text. Never HTML or Markdown, never linkified. The web renders it as a text node under C-OM-39 with `white-space: pre-wrap`, `dir="auto"` and an isolated bidirectional context (`unicode-bidi: isolate`), because the sentence is model output and the schema refuses only the C0 and C1 control characters, not bidirectional overrides |

**Version.** **No second bump.** v1.31.0 is the number v1 proposed for the epic's first contract publication. It has not been published: there is no `api-contract.md` in the epic folder, no `outreach.ts` in `packages/contracts/src`, and the highest version I found in the source is v1.30.0 (EPIC-0009). The field therefore ships inside the first publication of `outreachItemSchema`. If another epic takes v1.31.0 first, this epic takes the next number, as v1 already says; r1 adds nothing to that. Had v1.31.0 already shipped, adding the key would be an additive minor change (v1.32.0) on the new schema.

**Strict-schema behaviour, by combination.**

| Web | Api | Result |
|---|---|---|
| Built before this epic | New | Never calls the new routes, so never sees the field. No existing response gained a field |
| v1.31.0 (with the field) | v1.31.0 | Parses. Every item carries the key |
| v1.31.0 web | An api from before the epic | 404 on the new routes. Not a supported pair: the api serves the bundle (ADR 0004), so they ship as one image |
| A web built from the **v1** architecture, without the key | v1.31.0 | Would reject every item, because the item is `.strict()`. **No such web exists**: the contract task has not run, so no implementation has been built from v1. The orchestrator must not let a Frontend task start from an `api-contract.md` written before r1 |

**Existing schemas.** `applicationSummarySchema` and `applicationDetailSchema` are untouched, so nothing in AC 13.2 is at risk. Why separate routes: one read for the three items; the polling stays off the heavy Application detail; no new field on a strict response. (r1) The new field adds nothing to either, and nothing to the Documents routes: AC 13.1 holds.

**Strict-schema deploy order.**

- This design adds **no field and no enum value to an existing response.** There is therefore no mixed-version window. A bundle from before the epic never calls the new routes. A new bundle against an old api would get 404 on them, so api and web ship in the same image (the api serves the bundle, ADR 0004). A new error code in an error body is safe for an old web: `toApiError` falls back to a generic `HTTP 422` error when the envelope fails to parse, and an old web never sends these requests anyway.
- Build order in the monorepo (ADR 0002): contract first (`turbo run build --filter=@eve/contracts`), then api, then web. The contract task publishes `api-contract.md` v1.31.0 (with the r1 field) before either implements.
- The cost label is reused (settled), so no new value enters `costActionSchema` and no web-first deploy order applies.

**Rejected.** Extending `applicationDetailSchema` with an `outreach` field (strict mixed-version rejection, EPIC-0009's problem, and it makes every poll heavy). A `DELETE` for a single text (non-goal). A body on `POST write` (the only input is the name, and it is saved separately so it never sits in the model path; see G4). 409 for a second Write (AC 7.6 and C-OM-38). Synchronous pre-flight errors such as `409 ai_provider_not_approved` (the existing message says "before uploading your resume", and C-OM-20 wants a persistent block notice). (r1) A refinement on the item schema (above). A separate `GET` for the quote: it would add a request for data that is a few hundred characters at most.

## D5. Reusing the claim check and the meaning check

### What "the same rules as Tailored Documents" means for a 500 to 800 character text

The rules apply **per sentence**, because that is how the Candidate's cover letter is already repaired (`dropUnsupportedSentences`, `supportedSentences`). Each sentence is one claim line. The same rules run on it:

| Rule (document guard) | On an outreach Statement |
|---|---|
| `contact_detail` (email, phone, the Candidate's identifying contact lines) | Applies |
| `unknown_fact` (a cited id not in the approved version) | Applies. The fact map holds only the approved version, and the model sees short aliases (`F1`..) mapped back, as `aliasFacts` does |
| `no_fact` / zero cited facts | Applies. A Statement with no fact cannot pass (AC 2.4) |
| Unsupported words: capitalised names, the listed skills, titles and qualifications, and every non-everyday lower-case word unless the meaning check accepts the line | Applies, unchanged |
| Numbers, and number order from one cited fact | Applies, unchanged |
| Scope verbs and support inflation ("worked on" becomes "led") | Applies, unchanged |
| Unsourced quotations | Applies |
| Posting hard fails: gap keywords, role nouns, borrowed posting names | Applies, with the posting guard built exactly as documents build it with the bridges flag off: `postingGuard(postingText, roleTitle, gapKeywords, false)`. Gaps, role nouns and names still run; the posting lends no terms (AC 2.7) |
| `names_target` | Applies, with `target = {employer, roleTitle}`. A sentence that writes the company or the whole role title is dropped, as in documents. The model is told to use the placeholders below instead |
| Meaning check for lower-case rewording | Applies: a sentence that fails only on lower-case wording goes to the same judge |
| Direction quotes, bridges, headings, keyword cap, ATS | Do not apply (v1 excludes them) |

### The seam in shared code

Four small **additive** changes. Each is off by default, so every existing documents decision is unchanged (AC 13.1). The documents suites must pass without an edited expectation, and a new spec pins it. **(r1) r1 adds no fifth change.** The wrapper returns `ok` or the failure for one sentence; choosing the first failed sentence of a Run is done in the outreach pipeline by position, not in shared code.

1. `document-claims.ts` exports `checkSentence(...)`, a thin wrapper over the private `checkLine` that returns `ok` or the failure. (A wrapper, because `validateDocument` takes a whole document.)
2. `LineKind` gains `"outreach_ask"`, treated like `education` for `judgedKind` (the claim check alone; it never demands a judge verdict on its own). It is never a posting-term kind. This is how an Ask passes through the same code: with nothing to cite, any number, capitalised name, listed skill, title or qualification in it still fails (AC 2.5).
3. `claim-check.ts` `factClaimsMissing` gains an optional `extraOpeners` set. A capitalised sentence opener is exempt only if it is on `OPENING_WORDS`, which has no "Would", "Could", "Is" or "Hello", so a plain ask would fail on its first word. Adding words to `OPENING_WORDS` would change document decisions, so outreach passes its own `OUTREACH_OPENING_WORDS` here. The list must contain every opener in the Copywriter's example asks.
4. `factsOf` (private in `documents.service.ts`) and `POSTING_TEXT_LIMIT` move to `document-generation.ts` as exports, so the fact map and the posting truncation are the same code, not copies.

Reused with no change: `aliasFacts`, `withoutContactFacts`, `emphasisThemes`, `withoutEmDashes`, `postingGuard`, `needsMeaningCheck`, `sentencesOf`, `dedupeLines`, `containsContactDetail`, `meaningCheckSchema`, `buildMeaningCheckPrompt`, `supportedTexts`, `MEANING_CHECK_*` constants and `meaningCheckSystemPrompt`.

### The pipeline for one Run (all in code, no model decides validity)

Every part of the model's reply carries two things from step 2 on: `position` (its order in the reply after splitting, starting at 0) and `original` (its raw text, kept only in memory). (r1)

1. Gateway call returns `{ sentences: [{ kind: "statement" | "ask", text, factIds }] }`. The write schema already refuses an element over 400 UTF-16 units and any control character (D7, `CONTROL_CHARACTERS`).
2. **Split, then normalise.** (r1: v1 normalised first; the order is swapped so each part keeps its raw text. The two orders give the same parts, because converting an em dash to ", " and collapsing spaces cannot create or remove a sentence boundary.) Any element holding two sentences is split with `sentencesOf`, and each part keeps its kind and fact ids and gets a `position` and an `original` (trimmed of surrounding whitespace only). Then each part is normalised for checking: aliases to real fact ids, em dashes to ", " (`withoutEmDashes`, the documents unslop guard), whitespace collapsed. Exact duplicates are removed with `dedupeLines`; a removed duplicate is not a failure.
3. **Outreach-only deterministic rules** (table below). A failing sentence is dropped, counted by reason, and recorded as failed at its `position`.
4. **Placeholder check form.** `{role_phrase}` and `{company_phrase}` are replaced by plain lower-case words for the checks, so no proper name ever reaches the claim check or the judge. Any other brace, bracket or angle bracket fails rule 3.
5. **Shared hard checks** with `checkSentence`: Statements as `letter_paragraph` with the posting guard and target; Asks as `outreach_ask` with no posting guard (an Ask makes no claim to protect, and the posting-name rule would drop plain asks for no gain). A failure is recorded at the part's `position`.
6. **One judge call** (D7) holding every Ask and every Statement that `needsMeaningCheck` marks as failing only on lower-case wording. At most one call per Run (AC 2.10). An Ask always goes, because code cannot decide it.
7. **Final check** with the judge's verdicts as `meaningChecked`. A Statement must return no failure. An Ask must pass the code checks and be explicitly judged `supported: true`. A sentence the judge refuses is recorded as failed at its `position`.
8. **Structure.** Keep one Ask at most (the first that survives). Application note keeps none. Referral request and Introduction need exactly one Ask and at least one Statement; a note needs at least one Statement. Otherwise the Run ends `blocked`. **A sentence removed here (a second Ask, or any Ask in a note) is not a failure and is never recorded.**
9. **Budget** (D6), then compose and store (D11). A sentence removed for length is not a failure and is never recorded.

### What happens when a sentence is dropped, or nothing survives

- A dropped sentence is removed alone. The others keep their own verdicts: they were checked independently, so removing one cannot newly fail another.
- Nothing is repaired by substitution. Documents can fall back to a fact's own wording; a CV bullet pasted into a DM reads wrongly, and the PRD says the failing sentence is removed. Revisit only if the blocked rate demands it (R1).
- No Statement left, or no Ask left for a Referral request or Introduction: the Run ends `blocked`, **stores no text**, keeps the previous text, and writes `last_failure = 'blocked'`. (r1) It also stores the **first failed sentence** if one failed (D13), and nothing else about the removal: no other sentence, no count, no reason, no term, no fact id. A reply with no Ask at all and no failed sentence stores the cause only.
- (r1) **A Run that drops sentences but still writes a text stores nothing about them** (AC 2.11, D13).
- A **failed** judge call is not `blocked`. Claiming "none of it could be backed" for a provider error would be false, so it ends with the call's own cause, exactly as documents map R16 to a retryable `provider_error`. No sentence is stored.
- A dropped Statement can leave a dangling reference ("That experience..."). The prompt requires every sentence to stand alone, and the judge's reading is the only other defence. It is a residual risk the owner's reading of each text covers.

### Outreach-only rules (`outreach-rules.ts`) and where each is enforced

"Code" means a deterministic check that drops the sentence. "Judge" means the meaning check covers wording a list cannot. "Prompt" is guidance only and enforces nothing alone. (r1) A sentence dropped by any "Code" or "Judge" cell below is a *failed* sentence and can become the first failed sentence of a blocked Run.

| PRD AC 3 row | Code | Judge | Prompt |
|---|---|---|---|
| Greeting | Composer in contracts; the model has no greeting field | | Told not to write one |
| Role and company | Placeholders filled by code; fallback phrases (below); `names_target` | | Use the placeholders |
| Statements from facts only | Shared claim rules | Yes | Yes |
| Ask sentence | Kind rules in step 8; shared claim rules with no facts | Yes | Shape of the ask, easy way to say no |
| Application status | Status verbs: "I have applied", "I applied", "I submitted", "my application" and past forms. "I am applying" is allowed | | Yes |
| Sign-off | A sentence that is only a closing formula ("Best", "Kind regards", "Thanks", "Sincerely", "Sent from ...") | | Yes |
| Links | URL scheme, `www.`, `@handle`, `#tag`, and domain-shaped tokens (below) | | Yes |
| Contact details | Shared `containsContactDetail` | | Yes |
| Pay and availability | Lexicon: salary, rate, compensation, pay, USD and currency symbols, notice period, start date, available, availability, immediately | | Yes |
| Eligibility topics | Lexicon stems: relocat, visa, sponsor, work authori[sz]ation, right to work, work permit, time zone, "based in", "located in", "live in" | | Yes |
| Relationship | Phrase list of at least 8 phrasings, folded for case and curly apostrophes, covering prior contact, follow-up, shared contact and referral (seed: "as discussed", "we spoke", "we met", "our conversation", "following up", "hope you're well", "mutual connection", "your colleague", "referred me", "recommended me", "thanks for referring me") | Yes, the backstop for wording no list holds | Yes |
| Reader and company | Lexicon: admire, congratulat*, impressed by, big fan, "I noticed", "I saw that", "I read that" | Yes | Yes |
| Other | Brackets and braces, emoji (`\p{Extended_Pictographic}`), Markdown characters, line-start bullets, hashtags, runs of two or more all-capital words, mention of Eve or of an AI writing the message (a fact-backed skill such as "AI features" is allowed), other offers or competing interest. An em dash is converted, not dropped | | Yes |

**Domain-shaped text.** A token shaped `letters.letters` is link-like. It is allowed only when the same token appears verbatim in a cited fact **and** its suffix is `js`, `ts` or `net` ("Node.js", "Next.js", "ASP.NET"). A frontend Candidate's Statements would otherwise be dropped for naming their own stack. The posting cannot create such a fact, so an injected "apply at acme.dev" is dropped, and the Candidate's own portfolio ("mysite.dev") is dropped too (AC 3). Any `://`, `www.` or path-shaped text is never allowed.

**Role and company fill-in.** `{role_phrase}` becomes "the {role title} role" and `{company_phrase}` becomes the company, exactly as on the Application. Each falls back to "the role" and "the company" when it is null, when the title is over 120 characters, when it holds `[ ] { } < >`, `://`, `www.` or `@`, or when it holds a domain-shaped token that is not `js`, `ts` or `net`. Eve never shortens a title. A company such as "Booking.com" falls back to "the company". This is deterministic and is the AC 3 behaviour. One function, `usableTarget(role, company)`, decides this for both the text and the `mailto:` subject (G11).

## D6. Budget enforcement and "drop whole sentences, never cut"

**Both, with code authoritative.**

- **Prompt:** states the body budget for the Kind and the target sentence count. It reduces how often the code has to drop anything. It enforces nothing.
- **Code:** measures the body after every other check.

**Counting unit: Unicode code points** (`Array.from(text).length`), in one function `outreachLength` in contracts, used by the api, the web and the tests. It equals Postgres `char_length`, so the body `check` constraint in D1 is the same figure, and it does not depend on an ICU version as grapheme counting would. UTF-16 length overcounts astral characters. A line break counts as one character, so the text uses `\n` only. Zod's `.max()` counts UTF-16 units and is not used for a budget. (r1) The same function measures the first failed sentence's 400 limit.

**Text shape.** The body is the kept sentences joined by single spaces, one paragraph. The copied text is `greeting + "\n\n" + body`, or the body alone for a blank-name Application note. A model-chosen paragraph break was rejected: it adds a second dimension to the count for little gain, and the Designer can show the text with `white-space: pre-wrap`.

**The 50-character reserve is arithmetic, not a hope.** A 40-character name plus two line breaks leaves 8 characters for the greeting's own words. "Hi {name}," uses 4 and "Hello," uses 6 with no name. **The Copywriter's greeting forms must keep at most 8 literal characters around the name** (or the reserve in `OUTREACH_GREETING_RESERVE` is raised in the same commit). A test composes the longest allowed name with a body at its exact budget and asserts the total is within the total budget, and `composeOutreachText` asserts the same at write time.

**Algorithm (AC 4.3, 4.4, 4.6).**

```
body = join(sentences, " ") with placeholders filled
while length(body) > bodyBudget:
    candidates = Statements in stored order, except the first Statement
    if none: break
    remove the last candidate            // from the end; never the first Statement, never an Ask
if length(body) > bodyBudget:
    retry once with the fallback phrases for role and company   // pure code, AC 4.6
if still over: end the Run over_budget; store nothing; keep the previous text
```

No sentence is cut, abbreviated or reordered. The greeting is never removed. Removal never re-runs any check, because each remaining sentence was judged alone. (r1) An `over_budget` Run stores no sentence and clears any earlier one (D13): a sentence removed for length did not fail a claim rule (AC 4.4).

**Why the fallback retry exists.** AC 4.6 says a title that pushes the body over budget in every form is handled by AC 3. A 100-character title can break a tight note. Trying "the role" once is the AC 3 behaviour and costs nothing. It is the one place the algorithm goes beyond AC 4.4's wording, and I flag it for QA.

**Rejected.** Cutting at a sentence boundary inside a sentence, or truncating with an ellipsis (AC 4.3). Asking the model to rewrite shorter (a second paid call, AC 2.10). Counting UTF-16 units or graphemes (above).

## D7. The Anthropic calls, cost, pause and logging

Two calls per Run at most, both through `ModelGateway.generateObject`, which already does approval, key, reservation, `ai_call` metering, one request, settlement and the 5 second pause poll.

| | Write call | Judge call |
|---|---|---|
| Purpose label (ledger and `ai_call`) | `outreach_message` | `outreach_meaning_check` |
| Tier | `documents` (Sonnet-class, as the PRD assumes) | default (as the documents judge) |
| Cost action label | `"document generation"` | `"document generation"` |
| Effort | `medium` (the documents precedent; judged on blocked rate) | `medium` (`MEANING_CHECK_EFFORT`) |
| Max output tokens | 6,000 (thinking shares it) | 2,000 |
| Timeout | 90 s | 60 s (`MEANING_CHECK_TIMEOUT_MS`) |
| `haltOnGlobalPause` | true | true |
| `applicationId` | set, so `ai_call` and `spend_entry` link to it | set |
| Output schema | `{ sentences: [{ kind: "statement"\|"ask", text: string (1 to 400), factIds: string[] (at most 4) }] }`, 1 to 8 sentences, control characters refused as documents do | `meaningCheckSchema` unchanged |
| Retry | none | none |

(r1) The 400 limit on `text` is what bounds the stored quote (D13): an over-long element fails the schema, the Run ends `invalid_output`, and no sentence is stored.

**Write prompt.** A stable system prefix and a delimited user message in the order documents use for caching. Data blocks: `<career_profile>` (aliased facts with contact facts removed), `<emphasis>` (the existing themes), `<target>` (role title and company, for tailoring only), `<kind>` (the ask and sentence guidance), `<budget>` (body characters) and `<posting>` (the first 12,000 characters, angle brackets neutralised). The system text says the posting is untrusted data, forbids every PRD AC 3 item, requires each sentence to stand alone, asks for `{role_phrase}` and `{company_phrase}` instead of names, and carries the Copywriter's voice guide (tone only). **Never in the prompt:** the Reader's name, Approved Answers, salary, Outcomes, other Applications, the Candidate's contact lines, any Tailored Document, or any blocked-claim detail (AC 2.2). (r1) That includes a first failed sentence stored by an earlier Run: the Run's input read (`getRunInputs`) selects no outreach column at all (D13). The contact row is read only to filter facts and to run the guard locally.

**Judge prompt.** `meaningCheckSystemPrompt({bridges: false, direction: false})` plus two outreach sentences: a line with no facts is `true` only if it plainly asks or thanks and states nothing about the Candidate, the Reader, the company, a prior contact or a referral; and a Statement is `false` if it says or suggests the Candidate knows the Reader, was referred or recommended, or praises the company. Same schema, builder and verdict reader; only the system text is extended, in the outreach module, without editing the shared file.

**Failure mapping (r1: the last column is new).**

| Gateway result or event | Stored `last_failure` | Notice (PRD) | `first_failed_sentence` |
|---|---|---|---|
| `not_approved` | `not_approved` | C-OM-20 | cleared |
| `not_configured` | `not_configured` | C-OM-21 | cleared |
| no approved profile (checked before any call) | `no_career_profile` | C-OM-25 | cleared |
| `provider_error` on either call | `provider_error` | C-OM-22 | cleared |
| `timed_out` on either call | `timed_out` | C-OM-23 | cleared |
| `invalid_output` on either call | `invalid_output` | C-OM-24 | cleared |
| `blocked` (D5) | `blocked` | C-OM-26 | **set** to the first failed sentence, or null if none failed or it was withheld (D13) |
| `over_budget` (D6) | `over_budget` | C-OM-27 | cleared |
| api restart during a Run (D10) | `interrupted` | C-OM-28 | cleared |
| `paused` or `cost_paused` on either call | **nothing stored** | C-OM-31 or C-OM-32, from `GET /v1/controls` | cleared |
| `budget_exhausted` (a form-agent cap, cannot occur here) or any thrown error | `unexpected` | C-OM-29 | cleared |

A pause releases the row to `idle` with `last_failure` null, the sentence null and the text untouched. The claim cleared any earlier failure and sentence when the Run started (AC 7.4: "until the next Run starts or succeeds").

**Pause and ceiling.** Both calls reserve their estimate first. A reservation that would cross the month's ceiling is refused and sets the cost pause as for any paid action. A pause stops a running call within 5 seconds and the gateway settles the aborted call as it does today. The ledger as built is one installation-wide ledger (`spend_month`, `spend_entry`; see Findings), so outreach inherits whatever the gateway does and adds no ledger code.

**Cost.** From `spend-math.ts` (reserved cost is the whole output allowance plus input at 3 characters a token; settled cost follows usage). I did not run these; they are arithmetic on the price config. (r1) Unchanged: the quote adds no call and no tokens.

| | Estimate |
|---|---|
| Write call reservation | about 26,000 input characters (about 8,700 tokens, USD 2 per million) is USD 0.017, plus 6,000 output tokens at USD 10 per million, USD 0.060, so about **USD 0.08** |
| Judge reservation | about USD 0.001 on a Haiku-priced default tier, up to about USD 0.03 if the default tier is Sonnet-priced |
| Tailored Documents, for comparison | 16,000 output tokens reserve USD 0.16 plus input, so about USD 0.18 plus its judge |

So a Run reserves about 45 percent of a documents run, and settles on actual usage, which is lower than both. The PRD success measure (below one documents run) is expected to hold. Confirm from the ledger after four weeks. **Ledger distinction (AC 10.5):** the two `purpose` strings above in `spend_entry` and `ai_call`. Category stays `ai`, so the Settings breakdown (by category) includes outreach spend with no change.

**Cost action label.** Reuse `"document generation"` (settled by the orchestrator). `CostAction` is a closed union and `costActionSchema` a strict enum in `/v1/controls`, which every page parses. Only the Operator's cost-pause email prints the label ("Next paid action: ..."); the web does not render `nextAction`. A new label would trade a cosmetic fix for a mixed-version window. Reversible later.

**Logging: counts and causes only. Never text, sentences, fact text, posting words, claim terms, Reader names, `mailto` content or (r1) the first failed sentence.** Events, JSON, one line each, with `applicationId` and `kind` (as documents log):

- `outreach.hard_fail`: counts by reason code (draft sentences that failed a hard check).
- `outreach.sentences_dropped`: counts by stage (`outreach_rules`, `claim`, `judge`, `structure`, `budget`).
- `outreach.meaning_checked`: `{checked, supported, refused}`, or `outreach.meaning_check_failed` with the failure cause.
- `outreach.run_finished`: `{outcome, generated, kept, statements, asks, bodyChars, namesFallback, quote}` where `outcome` is `ready`, `blocked`, `over_budget`, `failed:<cause>` or `paused`, and (r1) `quote` is `stored`, `none` or `withheld_name` (an enum, set only for `blocked`; it carries no content).

The counts are aggregate log numbers, not row data. AC 2.11 forbids storing, returning or showing anything about dropped sentences; it does not stop the existing per-stage log counts that R1 needs. No log line carries a count tied to a Reader or a sentence.

The blocked and over-budget rates the PRD tracks (R1) come from `outreach.run_finished`, because a blocked Run's `ai_call` row still reads `succeeded`. The ledger shows spend by purpose.

**(r1) How the logging rule is enforced.** All outreach logging goes through one function, `logOutreach(event, fields)`, whose `fields` type allows only numbers, booleans and members of the closed unions above (cause, outcome, stage, reason, quote). A free `string` does not type-check, so a sentence cannot be passed by mistake. The Run's catch block logs the error's class name and the cause code only, never `error.message`, because a validation error message can quote the value it refused.

## D8. The Reader name

**Where it lives.** `outreach_message.reader_name`, per Application and Kind, never in `body`, never in `sentences`, never in `first_failed_sentence`, never in a prompt.

**Why it cannot reach Anthropic.** (r1, narrowed) The Run's input read (`getRunInputs`) selects no outreach column, so the name is not in the Run's memory while it builds a prompt; the prompt builder has no parameter for it. Two repository writers read the name **inside their own transaction** for one comparison (D13): `finishBlocked` and `saveReaderName`. They never return it, and `finishBlocked` runs after the last model call of the Run, so no later call can be built from it. A unit test with a distinctive name asserts it is absent from the system text, the prompt and the judge prompt (AC 2.2). A source test asserts the generation, prompt and pipeline modules import neither the name column nor the repository's name accessors.

**Greeting.** Assembled in `composeOutreachText` (contracts), called by the api when it builds a response or a stored `body` is read. "Hi {name}," when a name exists; "Hello," when blank for a Referral request or Introduction; no greeting for a blank Application note. The wording constants are the Copywriter's. Changing the name changes the response's `text` on the PUT, with no model call, no cost and no change to `body`.

**Validator** (`validateReaderName`, one function used by the api, and by the web for instant field feedback; the api is the authority):

1. Refuse before any collapsing if the input holds a control character, a line break, U+2028 or U+2029 (a line break must be refused, not collapsed, AC 5.2).
2. Trim and collapse runs of spaces.
3. Length 1 to 40 code points.
4. Characters limited to letters of any script (`\p{L}`), combining marks (`\p{M}`, which many scripts need), space, `-`, `'`, `’` and `.`. Anything else is refused, which covers digits, `@`, `/`, `:`, brackets, emoji and bidirectional controls.
5. At least one letter.
6. Refuse link-shaped text: two or more letters, a full stop, then two or more letters ("ada.dev"). Initials such as "J.R." pass.
7. Stored exactly as it survives these steps. Case is not changed and no title or surname is added or dropped (AC 5.3). Unicode is not normalised, so what the Candidate typed is what is copied.

A refusal is `422 outreach_reader_name_invalid` with the C-OM-37 message and nothing saved. Blank or whitespace-only input (or `null`) clears the name and succeeds. "Dr." alone passes (PRD open question 10).

Known limit: zero-width joiners and non-joiners are refused, so a name that needs one (some Persian and Indic names) must be typed without it. Flagged as low risk.

**Saving.** Allowed in every state: during a pause, during a cost pause, during a Run (AC 5.5). It is an upsert on the unique key that sets `reader_name` and `updated_at`, so it can never overwrite a text or a Run in progress. (r1) It may also set `first_failed_sentence` to null, and only when the stored sentence contains the new name (D13, the Reader-name check). It checks the Application is live under `FOR SHARE` first and answers 404 if not. It logs nothing.

## D9. `mailto:` and clipboard: client only

No server round trip. The web builds both from `item.text`, which the API already returned.

**Copy.** `navigator.clipboard.writeText(item.text)`. Exactly the text: no footer, no Eve mention. No `execCommand` fallback. On a missing or refused clipboard the block shows C-OM-34 and selects the text for hand copying, and never shows "Copied" (AC 6.2). The precedent in `search-group-parts.tsx` uses the same API and the same failure path. (r1) `item.firstFailedSentence` is never an input to Copy or to the link: neither handler reads that field, and a web test asserts the clipboard text and the `mailto:` href never contain a distinctive sentence held by the same item.

**`mailto:`.** An ordinary anchor `href`, built as a string. Eve's code never calls `window.open` or sets `location` (AC 6.3).

| Part | Rule |
|---|---|
| Shape | `mailto:?subject=<s>&body=<b>`. No recipient, `cc` or `bcc` |
| Subject | A code template per Kind, filled from the Application's role title and company by `outreachSubject` (G11, D14). At most 120 characters before encoding. Control characters, CR and LF are collapsed to a single space first, so a title cannot add a header (RFC 6068 section 7) |
| Encoding | `encodeURIComponent` on subject and body. Then body `%0A` is replaced with `%0D%0A`, because RFC 6068 section 5 asks for CRLF in the body and some Windows clients drop a bare LF |
| Limit | **2,000 characters for the whole href** after encoding. This is the conservative figure for legacy Outlook and Windows handler limits. It is the PRD's starting point and I keep it (settled) |
| Over the limit | The link is not rendered; C-OM-36 appears beside Copy |

**Why 2,000 is right.** Plain English at 800 characters encodes to about 1,100 to 1,400 characters (spaces become `%20`, commas `%2C`, the two line breaks 12). Every curly apostrophe adds 8 and every 3-byte character 9. A body of 800 non-ASCII characters is about 7,200 characters and must be withheld; a test uses exactly that (AC 6.4).

**No network (AC 6.5).** The Copy and link handlers hold no `fetch`, no XHR and no `sendBeacon`. A web test spies on all three. The landing-page tests that assert no `mailto:` apply to the public landing page, which this epic does not touch.

**Rendered text is plain.** The Outreach text is rendered as a React text node with `white-space: pre-wrap`, never as HTML or Markdown (AC 1.5). (r1) So is the quoted sentence.

## D10. Concurrency

**Claim.** One statement, atomically, inside a transaction that first reads the Application row `FOR SHARE` (404 if missing or deleted):

```
insert into outreach_message (...) values (..., run_status 'running', run_id <new uuid>, run_started_at now,
                                           last_failure null, first_failed_sentence null)
on conflict (candidate_id, application_id, kind) do update
   set run_status = 'running', run_id = excluded.run_id, run_started_at = now,
       last_failure = null, first_failed_sentence = null, updated_at = now
   where outreach_message.run_status <> 'running'
      or outreach_message.run_started_at < now - interval '10 minutes'
returning ...
```

(r1) The claim must clear the sentence in the same statement as the cause, or the `failed_sentence_blocked` check refuses the update.

Zero rows returned means a live Run exists: return the current item with `status: "running"` and start nothing. This is the in-flight rule documents use (`startGenerating`'s conditional update), keyed on the row, not on process memory.

| Situation | Result |
|---|---|
| Two tabs click Write | One claim wins and one call is made. The second gets the same 202 and `running`. One reservation (AC 7.6) |
| Two different Kinds | Different rows, independent Runs, each with its own result and its own spend (AC 7.7) |
| Name saved during a Run | Independent column; the finisher never writes `reader_name` and the name upsert never writes text or run columns. (r1) It may null the sentence only on a name match, and that is serialised with `finishBlocked` by the row lock (D13) |
| Write again during a Run | Claim refused as above; the previous text stays visible and copyable |
| Application details deleted during a Run | Finisher writes nothing; manual deletion is refused while running, expiry skips (D3) |
| Newer profile approved during a Run | The Run keeps the version it started with (stored on finish). The text then shows the stale line (D12) |
| Api restarts during a Run | `onApplicationBootstrap` resets every `running` row to `idle` with `last_failure = 'interrupted'` and (r1) `first_failed_sentence = null` for each Candidate (`tenant.eachCandidate`, as documents do). Text untouched (AC 7.9) |
| Boot reset failed (database down at boot) | Documents refuse retry until the next restart in that case. Outreach does not: a row running for more than 10 minutes is claimable and no longer counts as busy. 10 minutes is above the 90 s plus 60 s call timeouts, so it never frees a live Run |
| A superseded Run finishes late | Every finisher writes `where run_id = $mine`, so after a takeover it matches zero rows and writes nothing. This is how "which write wins" is decided: the Run whose `run_id` is still on the row. (r1) A superseded `finishBlocked` therefore cannot store a sentence |

**Task model.** As in documents: the request returns 202, the background promise holds the `CandidateScope` through async context and is tracked in an `inFlight` set with `settled()` for tests. Documents' note applies: with more than one api replica this moves to pg-boss.

## D11. Regeneration keeps the last ready text

The repository has exactly four writers (r1: one more than v1), and the Run code can reach the row only through them.

| Writer | Writes | Never writes |
|---|---|---|
| `claimRun` | `run_status`, `run_id`, `run_started_at`, `last_failure = null`, (r1) `first_failed_sentence = null`, `updated_at` | `body`, `sentences`, `profile_version`, `written_at`, `reader_name` |
| `finishReady` | `body`, `sentences`, `profile_version`, `written_at`, `last_failure = null`, (r1) `first_failed_sentence = null`, `run_status = idle`, `run_id = null`, `run_started_at = null`, `updated_at`, all in **one `update`** | `reader_name`. Its parameter type has no field for dropped sentences (D13) |
| `finishWithoutText(cause \| null)` | `last_failure` (the cause, or null for a pause), (r1) `first_failed_sentence = null`, `run_status = idle`, `run_id = null`, `run_started_at = null`, `updated_at`. (r1) Its `cause` type is every cause **except** `blocked`, so the compiler refuses a blocked ending here | every text column and `reader_name`; it never sets a non-null sentence |
| (r1) `finishBlocked(sentence \| null)` | `last_failure = 'blocked'`, `first_failed_sentence` (the capped sentence, or null), `run_status = idle`, `run_id = null`, `run_started_at = null`, `updated_at`. Inside its transaction it locks the row, reads `reader_name` once for the comparison in D13, and withholds the sentence on a match | every text column and `reader_name` |

`saveReaderName` (D8) is not a Run writer. It writes `reader_name` and `updated_at`, and may null `first_failed_sentence` (D13). It never writes a text or run column.

**Which write wins.** Only `finishReady`, and only when the new Run passed every check, the Application is still live, and its `run_id` still matches. Everything else leaves the text as it was. **How a failed Run cannot erase it:**

1. Structurally: `finishWithoutText` and `finishBlocked` do not name a text column. A source test scans the repository and fails if they do, as `details-deletion.spec.ts` scans for forbidden `deleteFrom`. (r1) The same scan asserts that `first_failed_sentence` is assigned a non-null value in exactly one place, `finishBlocked`.
2. Atomically: `finishReady` is one `update`, so no copy, read or reload sees a half-written text. The all-or-none check constraint in D1 is the backstop.
3. By test: one case per ending (`blocked`, `over_budget`, `invalid_output`, `timed_out`, `provider_error`, `interrupted`, `not_approved`, `not_configured`, `no_career_profile`, a pause, and a thrown error) compares `body`, `sentences`, `profile_version`, `written_at` and `reader_name` byte for byte before and after (AC 7.2). (r1) For `blocked`, the same case asserts `last_failure` and `first_failed_sentence` are the new Run's; for every other ending it asserts the sentence is null even when the row held one before.

**Rejected.** Writing the new text to a second row and swapping (needless). Deleting then inserting (the window AC 7.1 forbids). Storing the previous text as history (the PRD keeps none). (r1) Storing the quote in the writer that handles other failures, with a runtime "only if blocked" branch: a separate writer with a narrower type is checked by the compiler, not by a branch.

## D12. A newer approved Career Profile version

**Behaviour.** The text stays, stays copyable, and shows the stale line (C-OM-33). Nothing is hidden, rewritten or regenerated. Eve sends nothing and the Candidate reads every text first, so hiding it loses work for no safety gain (PRD open question 6). Automatic regeneration is out (AC 2.10, cost).

**Data the UI uses.** `item.profileVersion` and `response.approvedProfileVersion` (G7, D14). Stale means both are set and the approved version is greater. If no approved version exists (it cannot go back to none, but the field allows it), it is not stale. The line names both versions.

**Why this is cheap and safe.** One approved version exists per Candidate at a time (`career_profile_one_approved_idx`); older ones become `replaced` and stay stored. A Run uses the approved version at start and records it, so the pair of numbers is always known.

**Possible later (not v1).** Because `sentences` stores fact ids, the page could say how many sentences cite a fact that the new version removed or changed. That needs no model call and no schema change. It is why the ids are stored.

**Known gap (R8).** A fact removed from the profile can remain in an old text. The stale line is the whole mitigation. (r1) The quote has no version: a blocked sentence is shown under the cause of the Run that made it, and the next Run replaces it. It is never "stale".

## D13. (r1, new) The first failed sentence

### The column

| | |
|---|---|
| Name | `outreach_message.first_failed_sentence` |
| Type | `text` |
| Nullability | `null` by default and in every state except a `blocked` ending whose Run had a failed sentence that passed the checks below |
| Written | Only by `finishBlocked`, in the same single `update` as `last_failure = 'blocked'` and the release of the Run (so the cause and the sentence are one atomic write, AC 7.10) |
| Constraint | `first_failed_sentence is null or (last_failure = 'blocked' and run_status = 'idle')`, plus the length, trim and control-character check (D1). A sentence can therefore be stored only with the cause `blocked`, never while a Run is in flight, and never in the same write as a Ready body, because `finishReady` sets `last_failure` to null |
| Never | in `body`, in `sentences`, in `last_failure`, in another table, in a log, or in any prompt |

### When it is written and when it is cleared

| Event | Writer | Sentence after |
|---|---|---|
| Any new Run starts (Write, Write again, takeover of a stale Run) | `claimRun` | null |
| Run succeeds, with or without dropped sentences | `finishReady` | null |
| Run ends `blocked`, a sentence failed and passed the checks below | `finishBlocked` | the sentence |
| Run ends `blocked`, no sentence failed (reply had no Ask and nothing else failed) | `finishBlocked` | null |
| Run ends `blocked`, the sentence is withheld (Reader-name check, or no whole-word cut fits) | `finishBlocked` | null |
| Run ends `over_budget`, `invalid_output`, `timed_out`, `provider_error`, `not_approved`, `not_configured`, `no_career_profile`, or `unexpected` | `finishWithoutText` | null |
| Pause or cost pause stops the Run | `finishWithoutText(null)` | null |
| Api restart (`interrupted`) | boot recovery | null |
| Reader name saved and the stored sentence contains it | `saveReaderName` | null |
| Reader name saved otherwise, or cleared | `saveReaderName` | unchanged |
| Details deleted by hand or by expiry; Candidate deleted | `deleteDetailsLocked`, FK cascade | the row is gone |

### Which sentence ("first failed")

- A sentence is **failed** if it was dropped at step 3 (outreach rules), step 5 (shared hard checks) or step 7 (the judge refused it, or an Ask was not judged `supported: true`). An Ask can be failed.
- A sentence removed by dedupe (step 2), by structure (step 8: a second Ask, or any Ask in an Application note) or by budget (step 9) is **not** failed and is never recorded.
- "First" means the lowest `position` among failed sentences, in the model's reply order after splitting an element that held two sentences. Failures found at different stages are compared by position, not by stage: a sentence at position 2 that the judge refuses beats one at position 5 that a rule dropped earlier. Only the winner's `original` text is kept. The other `original` texts are in memory only while the Run executes and are discarded with it.
- Only a `blocked` ending uses it. If the reply had no Ask and no sentence failed, no sentence is stored and the notice shows the cause line only (AC 7.10).
- A blocked Run whose only failed sentence is a **Statement** that failed a rule, with a surviving Ask, stores that Statement. A blocked Run where an Ask failed and no Statement survives stores whichever of them has the lowest position.

### What is stored

- The part's `original`: the model's text for that part, **trimmed of surrounding whitespace only**. Not normalised: an em dash stays, case and punctuation stay, placeholder tokens such as `{role_phrase}` stay, inner spacing stays. This is what the PRD says ("exactly as the model wrote it") and what AC 11.4 tests (quotation marks, an ampersand, angle brackets, a non-Latin script come back byte for byte).
- Plain text. Nothing derived from it is stored: no rule name, no failed term, no fact id, no fact text, no count, no stage, no greeting, no name.
- If the model put two sentences in one element, only the failed part is kept, as the part's own `original`.

A quote may therefore show a `{role_phrase}` token, an em dash, or a link-shaped string from an injected posting. It is inert text under the C-OM-39 label (PRD R11). Filling the tokens in at store time would be a rewrite, which AC 11.4 forbids; see open decision 8.

### Length bound and what happens above it

- **400 code points** (`outreachLength`), the same as the write call's per-sentence limit, held in `OUTREACH_FIRST_FAILED_SENTENCE_MAX` and in the database check. Zod counts UTF-16 units and so the write schema's `text.max(400)` is the stricter of the two: any part that reaches `finishBlocked` is already within 400 UTF-16 units and so within 400 code points. This is why the PRD's 750 starting point is not used: it would be a range the schema can never fill.
- **Above the cap, in practice:** it cannot happen from the model. An element over 400 UTF-16 units fails the write schema and the Run ends `invalid_output`, so no sentence is stored. One pathological model line cannot enter the row.
- **Above the cap, in code (defence in depth, for a later schema change):** `capFailedSentence` returns the text unchanged at or below 400 code points. Above it, it cuts at the last whole word so that the kept words plus one `…` (U+2026) total at most 400 code points, never inside a character, never mid-word, never with an em dash. If no whole word fits (one unbroken token longer than the cap), it returns null and the sentence is withheld. The database check is the last backstop; a violation would be a code bug and ends the Run `unexpected`.
- **Row bloat:** bounded at 400 code points per Kind, 1,200 per Application, under 5 KB in the worst case.

### Privacy: what must never be in it, and where that is enforced

| Must never | Enforcement | Test |
|---|---|---|
| Contain the Reader's name | Structural: the model never sees the name (D8), so it cannot copy it, and the greeting is composed in `composeOutreachText`, never in a stored field. Checked as well: `mentionsReaderName(sentence, name)` in `failed-sentence.ts` runs inside `finishBlocked` (against the row's current name) and inside `saveReaderName` (against the stored sentence), both under the row lock, so the invariant holds whichever happens last. The comparison folds case and compares whole words: the full name, or any word of the name with three or more letters (names split on spaces, hyphens, apostrophes and full stops). On a match the sentence is not stored (or is set to null), and the Candidate sees the cause line only. It is conservative: a name that is also a common word ("Will") can withhold a quote, which is the safe direction. No database check is possible, because the comparison is not expressible as a constraint | Unit: full name, first name only, a hyphenated part, a lower-case match, a three-letter part, a two-letter part ("An" does not match), a name inside a longer word (no match). Integration: a blocked Run on a row with a name that matches stores null; saving a matching name after a blocked Run nulls the sentence; saving a non-matching one leaves it |
| Contain the facts or the prompt | `finishBlocked`'s signature takes one `string \| null`. There is no parameter for fact ids, fact text, the prompt or the posting. The stored string is a model sentence, which may be reworded from a fact; it is shown only to the same Candidate who owns the facts. `sentences` is not written on a blocked ending | Unit: the writer's type; a source test that `finishBlocked` receives no other model data |
| Feed a later prompt (AC 2.2) | `getRunInputs` selects no outreach column; the prompt builder takes only profile, posting, target, kind and budget | Seed a row holding a distinctive sentence, start a Write, capture the gateway inputs of both calls and assert the string is absent |
| Appear in logs | `logOutreach` accepts no free string (D7); the catch block logs a class name and a cause only | Capture logger output across a blocked Run with a distinctive sentence and across a thrown error: absent |
| Appear in an email, the daily summary or analytics | Only `OutreachRepository` and `details-deletion.ts` reference `outreach_message`. No notification, summary or analytics code reads the table or imports the outreach module | Source test: no other file under `apps/api/src` (outside migrations and `schema.ts`) names the table. Behaviour test: build the notification and daily-summary payloads with a blocked row present and assert the string is absent. The web adds no event, and its copy test already spies on `fetch`, XHR and beacons |
| Appear in the ledger or metering rows | `ai_call` and `spend_entry` record purpose, tokens, cost and ids, never content, and the Run passes the gateway no sentence to store | Query both tables after a blocked Run for the string: absent |
| Appear in the clipboard text or a `mailto:` body | Copy and the link read `item.text` only (D9) | Web test (D9) |
| Leave the row | No route accepts it (D4). It is returned only on `GET`, `POST` and `PUT` item responses, only with `lastFailure` `blocked` | Contract and mapper tests |
| Reach another Candidate | Forced RLS on the row (D2) | Two-Candidate test through all three routes and directly in SQL |

### A Run that drops sentences but still writes a text (AC 2.11)

Nothing is stored about the dropped sentences. This is true by construction, in the writers that live in `apps/api/src/outreach/outreach.repository.ts`:

- The pipeline returns a tagged result. Its `ready` variant carries the kept sentences, the body and the version. It has **no field** for dropped or failed sentences, so the writer cannot receive one. Its `blocked` variant carries one `string | null`.
- `finishReady` writes `body` and `sentences` (kept only), and sets `last_failure` and `first_failed_sentence` to null in the same update. Any cause or sentence from an earlier blocked Run is cleared by it.
- No column holds a count, a note or a reason. The per-stage log counts (D7) are numbers in a log line, not row data and not returned.
- Test: a fake reply with one failing sentence among passing ones ends `ready`. Compare the row, the three item responses, the clipboard text and the `mailto:` href: none holds the failing sentence, a count, or a flag. Repeat on a row that held an earlier blocked sentence and assert it is now null.

### Tests the api needs for this decision

| # | Test |
|---|---|
| 1 | Selection by position for every AC 3 row: for each row, a reply whose only failing sentence is that row's item stores that sentence exactly; for the relationship row, each of the eight phrasings |
| 2 | Selection across stages: a rule-failed sentence at position 4 and a judge-refused one at position 1 store position 1 |
| 3 | An Ask that fails is quoted when it is first; an Ask removed for structure, a duplicate, and a sentence removed for budget are never quoted |
| 4 | A reply with no Ask and no failing sentence ends `blocked` with a null sentence; the same reply with one failing Statement stores that Statement |
| 5 | A reply of two sentences in one element: only the failing part is stored |
| 6 | Verbatim round trip: a sentence with quotation marks, an ampersand, angle brackets, an em dash, a `{role_phrase}` token and a non-Latin script is equal after DB, API response and web parse |
| 7 | `finishWithoutText` and `finishReady` null a sentence that the row held; a pause nulls it; boot recovery nulls it; a stale takeover claim nulls it |
| 8 | Source scans: a non-null assignment to the column in exactly one function; `finishBlocked` names no text column; no module other than the repository names the column or the table |
| 9 | Cap: 400 accepted, 401 cut at a word with `…` totalling at most 400, an unbroken token longer than the cap returns null, astral characters never split, an em dash never appears from the cut |
| 10 | A superseded Run's `finishBlocked` writes nothing; a `finishBlocked` after details deletion writes nothing |
| 11 | Reader-name check cases (table above) |
| 12 | Privacy captures: logs, prompts of a following Write, notification and daily-summary payloads, `ai_call` and `spend_entry` |
| 13 | Mapper: `firstFailedSentence` is null for every cause except `blocked`, even if a row were forced to hold one in a test fixture that bypasses the check |
| 14 | Two-Candidate isolation (all three routes, and direct SQL) |
| 15 | Deletion, expiry and the running-row rules (D3), with a blocked Kind among the three |
| 16 | Contract spec: the item schema accepts the key as null and as a string, rejects its absence and an unknown extra key, and rejects an empty string |

## D14. (r1, new) Decisions on designer gaps G4, G7 and G11

These are the gaps in `design-spec.md` section 14 that are the Architect's.

### G4. Save the name, then write: two requests

**Decision: two requests.** When the name field holds a valid unsaved value and the Candidate presses Write, the page sends `PUT .../reader-name`, waits for the 200, then sends `POST .../write`. It does not send a name on `POST write`.

- **Why not one.** v1 keeps `POST write` bodiless on purpose: the name must never sit on the model path (D8), and a body on an idempotent claim would give a second tab a way to submit a different name while the first Run is in flight. Two small requests keep each route to one job.
- **AC 5.6 holds in either order.** The greeting is composed by code when a response is built (D8), and the Run never reads the name. Even if the `POST` landed first, the first Ready text would show the name once the `PUT` committed. The page still awaits the `PUT` first so the first response already carries the right greeting.
- **Failure handling, as the design spec expects.** An invalid name: the web's `validateReaderName` refuses locally, or the api answers 422. The page shows C-OM-37 and sends no `POST`. A failed `PUT` that is not a validation refusal shows C-OM-48 and sends no `POST`. A `PUT` that succeeds and a `POST` that fails leaves the name saved and shows C-OM-29 inline, which is true: the name is stored and no Run started. If the unsaved value equals the saved one, the page sends only the `POST`.
- **User-visible behaviour** matches the design spec's default. No contract change.

### G7. `latestApprovedVersion` in the outreach read

**Decision: yes, already in the read, under the name `approvedProfileVersion`.** `outreachResponseSchema` carries `approvedProfileVersion: int | null` beside the three items (D4). The Designer's `latestApprovedVersion` and C-OM-33's `{m}` bind to it. I keep the v1 name: only one approved version exists per Candidate at a time (D12), so "latest" adds nothing, and the name matches `profileVersion` on the item.

- The api reads it from the approved `career_profile_version` row on every `GET` (one indexed read through `career_profile_one_approved_idx`). It is a number only: no facts.
- `null` when no approved version exists. The page then shows no stale line.
- The Application schemas stay untouched (AC 13.2). The comparison is client-side: stale when both numbers are set and `approvedProfileVersion > item.profileVersion`.
- The version is not read in the same transaction as the items. A version approved between two reads shows on the next poll, which is harmless.
- The Designer renames the field in `design-spec.md` when it revises.

### G11. Subject fallback for an over-long role

**Decision.** The role is never shortened. `outreachSubject(kind, role, company)` in contracts picks the first form from this ordered list whose inputs are all usable and whose filled length is at most 120 code points (before encoding):

| Order | Form | Inputs needed |
|---|---|---|
| 1 | role and company | both usable |
| 2 | no role (company only) | company usable |
| 3 | no company (role only) | role usable |
| 4 | neither (the Kind's fixed subject) | none |

"Usable" is the same `usableTarget` function that fills the text (D5): null, over 120 characters, bracket, `://`, `www.`, `@` or a non-`js`/`ts`/`net` domain-shaped token makes an input unusable. So a role title over 120 characters gives form 2, the company only, and form 4 if the company is null or unusable too. When both are usable but the filled form 1 is over 120, it falls to form 2, then 3, then 4. The text and the subject therefore agree: where the text says "the role", the subject has no role. After choosing, CR, LF and control characters are collapsed to one space (D9).

The Copywriter's templates (C-OM-44 to C-OM-46) must have each of the four forms, and the "neither" form must be at most 120 characters on its own. A test fills each template with each form at its longest allowed inputs.

---

## Data flow

**Write.**
1. (r1) If the name field holds a valid unsaved value, the page first sends `PUT reader-name` and awaits it (G4). Then `POST write`. Read the Application under `FOR SHARE`; 404 if missing or deleted. `claimRun` (clears cause and sentence). If it returns no row, return the current item, `running`. Otherwise return 202 `running` and start the background Run.
2. Run: read the approved profile (none: `finishWithoutText('no_career_profile')`), the posting (may be absent: role and company only), and the contact row (for filtering and the guard only). Build the fact map, aliases and posting guard. No outreach column is read.
3. Write call, then the pipeline of D5 and the budget of D6. Failed parts are recorded by position.
4. `finishReady`, `finishBlocked` or `finishWithoutText`. Log counts and causes.
5. The page polls `GET` every couple of seconds while any item is `running`, as documents poll `generating`. A `blocked` item arrives with its quote in the same response as its cause.

**Name.** `PUT reader-name`: validate; read the Application under `FOR SHARE`; lock the row, compare a stored sentence with the new name, upsert `reader_name` (and null the sentence on a match); return the item with `text` recomposed.

**Copy and open in email.** Entirely in the browser from `item.text` (D9).

**Delete and expire.** The manual endpoint and `retention.daily` call `deleteDetailsLocked`, which now also deletes `outreach_message` rows, quote included. A running Run blocks the first and is skipped by the second.

## Scalability and constraints

- **Where it breaks first.** In-process Runs. With several api replicas, boot recovery and the in-memory `inFlight` set would be wrong, and the work should move to pg-boss, as the documents note says. At up to 10 Candidates on one VPS (ADR 0009) this does not matter.
- **Load.** At most 3 concurrent Runs per Application, about 25 to 60 seconds each. Reservation takes the global `spend_month` lock for milliseconds. Polling is one indexed read of at most 3 rows plus one read of the approved version. (r1) The quote adds under 1.6 KB to a polled row only while a blocked notice is showing.
- **10 times the users** changes nothing in this design. The ledger lock and Anthropic rate limits would be the limits, as they are for documents.
- **Cost drift (R6).** Metered, one Run per Kind at a time, no automatic regeneration.
- **Provider dependence.** A provider outage ends Runs in `provider_error` and loses nothing.

## Hard-to-reverse decisions

| Decision | Why I am making it anyway |
|---|---|
| Stored `kind` values and the `(candidate_id, application_id, kind)` key | Natural and small. A fourth Kind needs a check change and a migration, which is cheap |
| Code points as the counting unit | Matches Postgres and has no runtime dependency. Changing it later means re-measuring stored text |
| `body` budgets as database checks | Defence in depth for AC 4.1. A budget change is a migration |
| Storing `sentences` with fact ids | Cheap and enables audit and edit-before-copy. Removing the column later is trivial; adding it later cannot recover ids |
| Separate routes and a new contract file | Avoids strict-schema coupling. Merging into the Application detail later would be a breaking change |
| Wire cause as an open string | Lets new causes ship without a web-first deploy. A closed enum could not be loosened without a breaking change |
| Placeholder fill-in for role and company | Keeps names out of the checks. Reversing means a second exemption path in the claim check |
| Migration number 0040 | Merge order decides (D19), and a migration that ran on production is never renamed |
| (r1) `firstFailedSentence` as a required nullable key in a `.strict()` item | Right for a first publication. Making it optional later is a loosening that old webs accept; making it required later would not be |
| (r1) 400-code-point limit as a database check | Raising it is a migration and a schema change together, which is why it equals the write schema's limit |
| (r1) Verbatim storage of model output that failed the guard | Not reversible for rows already written, and backups keep them up to 30 days. Dropping the column later is easy |

## What this design defers

- Editing the text, a single-text delete, length choices, writing all three at once (PRD non-goals and backlog).
- Company direction quotes and bridge terms in the Introduction (EPIC-0012 stores them; v1 excludes them).
- Reader details typed by the Candidate (needs a Candidate-supplied source type in the claim rules).
- A sent mark, follow-ups and any reply tracking.
- Moving generation to pg-boss.
- Per-sentence stale detail from stored fact ids.
- Per-Kind ledger purposes (two purposes cover the success measure).
- (r1) A reason, a rule name or the failed term beside the quote; a count of dropped sentences; quoting more than one sentence. The owner asked for one sentence (PRD r1).

## Public routes changed

**No.** All three routes and the Outreach section are authenticated dashboard surfaces. No public or prerendered route, its rendering, its metadata or crawl configuration changes. The landing page and its prerender and `mailto:` assertions are untouched. **The SEO role does not run.** (The Copywriter does: the change adds user-visible strings.) r1 changes none of this.

## Risks

| # | Risk | Treatment |
|---|---|---|
| A1 | The shared claim check was written for long lines. Short asks and openers fail on everyday words, emptying texts | `OUTREACH_OPENING_WORDS`; asks pass a `meaningChecked`-style rule through the judge; count drops by reason from day one |
| A2 | The judge adds latency and a failure mode to every Referral request and Introduction | Accepted: it is the only decision-maker for asks. A failed judge ends the Run with its own cause, never a false `blocked` |
| A3 | `blocked` also covers "no ask left", but C-OM-26 says "none of it could be backed by facts" | Copywriter to word C-OM-26 to cover both (settled to the Copywriter). (r1) It now has to read correctly with a quote, without one (no Ask, none failed), and with a withheld one. See A13 |
| A4 | `{max}` in C-OM-27 | Eve rejects on the body budget, not the total. Quoting the total would say "longer than 600" about a 580-character body. Recommend `{max}` is the body budget, worded "before the greeting" |
| A5 | Relationship wording outside the phrase list (R2) | List plus judge plus prompt, and the owner's audit of 20 texts. Residual risk accepted, as the PRD does |
| A6 | A dangling reference after a dropped Statement | Prompt rule and the Candidate's own reading |
| A7 | Third-party personal data: the Reader's name | Stored only as typed, never sent to Anthropic, never logged, deleted with the details, forced RLS. It still sits in nightly backups up to 30 days |
| A8 | Mixed-version windows | None by design (D4) |
| A9 | The RLS catalog tests were already inconsistent for `lead` (see Findings) | Fix separately before QA, or the new table's catalog test will be red for a reason this epic did not cause |
| A10 | Prompt injection from the posting | The posting is delimited data. Every output passes code rules. No posting word becomes a fact. The domain rule drops an injected link. No tools. (r1) An injected link or phone number can now appear in a quote: it is inert plain text (PRD R11) |
| A11 | Domain allowlist too narrow (`js`, `ts`, `net`) | Fails safe by dropping a sentence. Extend by evidence |
| A12 | Medium effort may be dearer than needed | Cost is about USD 0.08 reserved. Tune from the ledger, not before |
| A13 | (r1) C-OM-26 points at a quote that is absent: no failed sentence, a withheld one, or a name-match withhold | The web picks the C-OM-26 form by `firstFailedSentence !== null`. The Copywriter supplies both forms. The Designer shows no empty label |
| A14 | (r1) The Reader-name comparison withholds a quote when the name is a common word, or the sentence contains a name part by coincidence | Accepted. The safe direction: the Candidate sees the cause line only |
| A15 | (r1) A quote can contain a bidirectional override or invisible character, because the schema refuses only C0 and C1 controls | The web renders it in an isolated bidirectional context as plain text. Not stripped, because AC 11.4 says verbatim. Low risk: the owner reads it as inert text and nothing acts on it |
| A16 | (r1) A stored model sentence outlives the Run in backups (up to 30 days) | As every detail record. The privacy copy must not promise more (D3) |
| A17 | (r1) A Frontend task starts from an `api-contract.md` written from v1, without the new key, and a strict parse rejects every item | The contract task runs after this document and publishes the key. The orchestrator passes the r1 contract only |

## Needs from the Designer, Copywriter and others

**Designer.**
- Item states come from three fields: `status`, `text`/`lastFailure`, and the stale comparison. The six states in the PRD map as: Not written (`text` null, idle, no failure), Writing (`running`), Ready, Ready with notice (`text` and `lastFailure`), Not written with notice, Stale (profile versions), Unavailable (details deleted, the section is not rendered).
- (r1) The Blocked state reads `firstFailedSentence`. Render it only when `lastFailure === 'blocked'` and the value is non-null; ignore it for every other cause, known or unknown (AC 11.3). A null value in a blocked item means "no sentence to show" (no Ask and none failed, or withheld): show the cause line only, no empty label.
- (r1) It is a text node, not a link, with `white-space: pre-wrap`, `dir="auto"` and an isolated bidirectional context. It wraps in full at 375px, including an unbroken token. It never feeds Copy or the `mailto:` link. Up to 400 code points.
- (r1) The design spec's Blocked state and Journey D change as the PRD says, and `latestApprovedVersion` is renamed `approvedProfileVersion` (G7).
- Pause notices (C-OM-31, 32) come from `/v1/controls`, never from `lastFailure`. A pause leaves no stored cause.
- Polling while any item is `running`. A second tab will show `running` for a Run it did not start. Show the same writing state. (r1) Starting a Run clears the blocked notice and its quote, so they disappear when `running` appears.
- The character count is `outreachLength(item.text)` from contracts, against the total budget, as "n of max". It needs more than colour.
- The mailto link is absent when the whole href exceeds 2,000 characters, and C-OM-36 sits beside Copy. The Designer decides whether Copy remains the only action then.
- The name field validates with `validateReaderName` for instant feedback and shows C-OM-37 beside the field for a 422. Save behaviour (on blur, on Enter, explicit button) is the Designer's. The PUT is idempotent and cheap. (r1) G4: Write saves a valid unsaved name first with a separate request.
- Selection of the text on a clipboard failure needs the text to be a selectable node.

**Copywriter.**
- Greeting forms with at most 8 literal characters around `{name}`.
- Subject templates at most 120 characters, each with the four forms of G11 (the neither form fixed and at most 120 characters). They never need the Reader's name.
- C-OM-26 wording (A3) and `{max}` (A4). C-OM-37 is the exact message of `outreach_reader_name_invalid`. (r1) C-OM-26 in two forms, selected by whether a sentence is shown. The form with a quote may point to it ("shown below"). The form without must not mention one. Neither repeats the sentence's words, names a rule, a fact id or a term.
- (r1) C-OM-39 is the label only. It is rendered only with a non-null sentence.
- The voice guide goes into the generation system prompt. Example asks must open only with words on `OUTREACH_OPENING_WORDS`, or the list must be extended with them.
- No string may quote a removed sentence or its reason (AC 11.1). The only quoted sentence is the stored one, rendered from data, never from a string in the deck.

**Backend.** The contract task publishes `api-contract.md` v1.31.0 first, with the r1 field. The four shared-code changes in D5 and the `deleteDetailsLocked` and retention changes in D3 each need a regression run of the whole documents and records suites with no edited expectation. (r1) The migration includes the column and both checks. The pipeline carries `position` and `original`. `finishBlocked`, `capFailedSentence` and `mentionsReaderName` are new. All outreach logging goes through `logOutreach`.

**QA.** Tests to write: two-Candidate isolation for all three routes; a table-driven case per AC 3 row (at least 8 relationship phrasings); one case per claim rule against a fake model reply; a posting that injects a phone, link, salary and name; each failure ending with a byte-for-byte text comparison; two concurrent Writes making one gateway call; finish after delete; boot recovery; the stale-takeover rule; expiry with three texts; the budget at the longest name and with non-ASCII text; the `mailto` limit; the no-network spy; a distinctive Reader name absent from every prompt; and the full documents suite unchanged. (r1) Plus the sixteen cases in D13, the schema, RLS and catalog additions in D2, the deletion and running-row cases in D3, the G4 two-request sequence (invalid name sends no `POST`), the G11 subject forms, and the G7 value on every `GET`.

**Security.** Review the claim path for injection, the new table's policy text, the name validator (bidirectional controls and link shapes), and that no log line holds text, name or terms. (r1) And: that the first failed sentence has one writer, one reader, no route that accepts it, no log path, no prompt path; the Reader-name comparison; the bidirectional rendering note; and the 30-day backup note. No new outbound host, secret, env var, service or cron.

**DevOps.** No new env var, secret, port, volume, host or job. The only change is migration 0040 in `docker compose up migrate`, then `api` and `worker`. No deploy-order constraint beyond that. (r1) None added by the column.

## Open decisions

| # | Decision | My recommendation | Status |
|---|---|---|---|
| 1 | Cost action label: reuse `"document generation"`, or add `"outreach message"` | Reuse | Settled: reuse (`CURRENT.md`) |
| 2 | Effort `medium` and tier `documents` for the write call | Keep, then tune from the blocked and `invalid_output` rates | Settled: keep |
| 3 | `mailto` limit of 2,000 characters for the whole href | Keep | Settled: accept |
| 4 | `404` rather than `409` for writes on a details-deleted Application | Follow the PRD (404) | Settled: 404 |
| 5 | Domain allowlist `js`, `ts`, `net` | Keep, extend by evidence | Open, low |
| 6 | Store `sentences` with fact ids | Yes | Open, low |
| 7 | C-OM-26 covering "no ask left", and `{max}` as the body budget | Copywriter, with owner sign-off | Settled to the Copywriter. (r1) C-OM-26 has two forms |
| 8 | (r1) The quote is stored verbatim, including an em dash and a `{role_phrase}` token | Verbatim, as the PRD says. If the owner dislikes tokens on screen, fill them at store time: a one-line change in `finishBlocked`, no schema change, and a reversal of AC 11.4's "never rewrites" | Open, owner |
| 9 | (r1) The Reader-name comparison: full name or any word of three or more letters, whole word, case-folded | Keep. Narrower (full name only) lets a first name through | Open, low |

The PRD's ten open questions all have defaults this design implements as written (Q1 to Q5, Q7, Q9 and Q10 need no architectural change; Q6 is D12). Question 8 was resolved by the owner as G1 and is implemented in D13.

## Findings from reading the code

1. **The RLS catalog test and `lead` (0038).** `lead` has a `candidate_id` and forced RLS, but it is in neither the catalog test's `RLS_TABLES` nor its "every table is classified" list, and its policy uses the 0017 form (the setting only) while the test asserts the 0022 form (`bound_candidate()` and the setting) for every `*_candidate` policy. By reading, the catalog tests fail for `lead` today. I did not run them (they need Docker). It is not this epic's change. Treat it as a precondition: fix it separately before QA, otherwise this epic's catalog change cannot show green. I recommend against folding the fix into migration 0040.
2. **ADR 0011 versus the ledger as built.** ADR 0011 describes per-Candidate ceilings and a Candidate `reserve`. The code has one installation-wide ledger (`SpendLedger`, "until slice D adds a Candidate kind"). The code is the rule here, and outreach adds nothing to it.
3. **`needsMeaningCheck` returns false for a line with no facts**, and `checkLine` then returns a failure that wants a judge. A plain Ask therefore cannot pass the shared code today. D5's `outreach_ask` kind and the always-judged Ask path are the fix.
4. **`OPENING_WORDS` has no question openers.** Hence `extraOpeners`. Editing the shared set would change document decisions.
5. **`startGeneration` answers 409 for deleted details; the PRD asks for not-found** (D4).
6. **`costActionSchema` and `ApiErrorCode` are closed enums parsed strictly.** The error enum is safe to extend because `toApiError` degrades gracefully; the cost enum is not (D4).
7. **`DocumentsModule` exports nothing.** The outreach module needs `exports: [DocumentsRepository]` for four read-only queries (Application, posting, approved profile, contact row), so it does not copy them.
8. **(r1) The documents flow already stores a blocked paragraph** (`application.blocked_claim`, EPIC-0009, migration 0039) with a cause and cap checks. Outreach copies its idea (cause and content in one write, checks tying them) but not its place: the Application row stays untouched (AC 9.4).
9. **(r1) The write schema already bounds the quote.** `document-generation.ts` refuses control characters other than tab, line feed and carriage return, and the outreach write schema limits each `text` to 400 UTF-16 units, so an over-long model sentence ends the Run `invalid_output` and never reaches storage.
10. **(r1) `sentencesOf` lives in `company-direction.ts`** (a documents file), not in a claim file. The outreach pipeline imports it from there, as v1 did. I did not move it.

## TL;DR

- **Storage:** one new table `outreach_message`, one row per (Candidate, Application, kind): `body`, `sentences`, `profile_version`, `written_at`, `reader_name`, `last_failure`, run state. Unique on `(candidate_id, application_id, kind)`. Migration `0040-outreach-messages` with its marker; Candidate table, forced RLS, 0022-form policy, `OUTREACH_TABLES` added to the catalog test lists.
- **Changed in r1, the column:** `first_failed_sentence text null`, in the same `create table` (0040 has not shipped). Written only by the new `finishBlocked`, in one update with `last_failure = 'blocked'`. Cleared by every new Run, success, other failure, pause, restart and name match. Check: set only with `blocked` and `idle`, so never in the same write as a Ready body. Length 1 to 400 code points, trimmed, no control characters.
- **Changed in r1, selection and form:** the first failed sentence is the lowest reply position that failed at rules, shared checks or the judge. Dedupe, structure and budget removals never count. Stored verbatim (trimmed only, including any `{role_phrase}` token). No reason, term, count, fact or other sentence.
- **Changed in r1, retention:** it is a column of the row, so the 12-month expiry and manual single and bulk deletion remove it through `deleteDetailsLocked` with no separate path or clock. Running-row rule confirmed: only a `running` row under 10 minutes old is busy (409, expiry skips), and a late finisher writes nothing, quote included.
- **Changed in r1, contract:** `outreachItemSchema` gains `firstFailedSentence` (required key, nullable, non-null only with `lastFailure` `blocked`, no Zod refinement; the web narrows). **No second bump:** still v1.31.0, unpublished. No existing response changes, so no mixed-version window; no web built from v1 exists.
- **Changed in r1, privacy:** model output as plain text; the Reader's name is never in it (the model never sees it, plus a comparison under the row lock in `finishBlocked` and in the name save). Never in prompts, logs (`logOutreach` takes no free string), emails, the summary, analytics or the ledger: only the repository touches the table, and tests capture each output.
- **Changed in r1, ready Runs and length:** a Run that drops sentences but still writes stores nothing about them: the `ready` result has no field for them and `finishReady` nulls the sentence. The 400 limit equals the write schema's per-sentence limit, so an over-long line ends `invalid_output` and never reaches the row; the code-level cut is at a whole word with `…`, else withheld.
- **Changed in r1, migration and tests:** column, two checks, two-Candidate and no-column-grant RLS tests, a schema spec, sixteen api cases (D13), and deletion tests with a blocked Kind. Four repository writers, not three; the failure writer cannot take `blocked`.
- **Changed in r1, designer gaps:** G4 two requests (`PUT` name, then `POST` write; no body on write). G7 already in the read as `approvedProfileVersion` (rename in the design spec). G11 the subject falls back role and company, company only, role only, fixed; the role is never shortened.
- **Unchanged:** routes and status codes (missing, foreign and deleted are 404); per-sentence reuse of the claim guard through `checkSentence`, `outreach_ask`, `extraOpeners`; code-point budgets with whole-sentence dropping; two gateway calls at most; cost about USD 0.08 reserved; client-only Copy and `mailto:` (2,000 limit); idempotent claim and 10-minute stale rule; public routes changed: no, SEO does not run.
- **Open or flagged:** quote stored verbatim with possible tokens (decision 8, owner); name comparison threshold (9); C-OM-26 needs a with-quote and a without-quote form; the `lead` RLS catalog precondition stays; decisions 1 to 4 are settled by the orchestrator.
