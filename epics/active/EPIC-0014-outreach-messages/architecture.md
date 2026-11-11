# EPIC-0014 Outreach messages: architecture

Inputs: `prd.md`, `.agents/skills/architect.md`, `CONTEXT.md`, `README.md`, ADRs 0002, 0004, 0006, 0007, 0009 and 0011, `apps/api/src/documents/` (service, repository, claims, meaning check, generation, contact detail), `apps/api/src/career-profile/claim-check.ts`, `apps/api/src/ai/model-gateway.ts`, `apps/api/src/spend/`, `apps/api/src/records/` (deletion and retention), migrations 0005, 0016, 0017, 0022, 0033, 0038, 0039 and `schema-markers.ts`, `packages/contracts/src/` (documents, errors, controls, leads), and the RLS catalog test. Code was read in this worktree, not run. Where a statement below depends on something I did not run, it says so.

Terms for `CONTEXT.md` under Correspondence (the orchestrator adds them, as the PRD asks): **Outreach Message**, **Referral request**, **Introduction**, **Application note**, **Reader**, with the definitions in the PRD.

## Core technical problem

The hard part is not storage or routes. It is holding a truth guard built for 600-word documents to a 500 to 800 character text that is written for a stranger. Three things make short text harder than a résumé:

1. A document line can fall back to a fact's own wording. A message sentence cannot, so the only safe repair is to drop the sentence, and one dropped sentence can empty a three-sentence text.
2. The Ask sentence ("would you refer me?") cites no fact, and the existing claim check is written so that a line with no cited fact can never pass (`needsMeaningCheck` returns false for it, and `checkLine` then returns "needs a judge"). Asks need a path through the same code, not a second guard.
3. The text has a hard character budget that includes a greeting the model never writes and a name the model never sees, so the budget must be enforced by code on whole sentences.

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

## System context diagram

```
Candidate browser (dashboard, private)
  |  GET  /v1/applications/:id/outreach            (3 items + approved profile version)
  |  POST /v1/applications/:id/outreach/:kind/write       -> 202, run in background
  |  PUT  /v1/applications/:id/outreach/:kind/reader-name -> 200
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
        |                    +--> ModelGateway.generateObject x (1 write + at most 1 judge)
        |                              |  approval -> key -> reserve (ledger) -> ai_call -> one HTTPS request -> settle
        |                              v
        |                         Anthropic (api.anthropic.com, fixed host, no new host)
        v
PostgreSQL 17: outreach_message (new, forced RLS), application, career_profile_version,
               job_posting, candidate_contact, ai_call, spend_entry (existing)

worker: retention.daily -> deleteDetailsLocked (shared) -> also deletes outreach_message rows
```

## Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Storage | New table `outreach_message`, one row per (Candidate, Application, kind), holding text, Reader name, run state and last failure | AC 9.4 forbids touching the Application row; `recordDocuments` deletes all document rows on regenerate; one row makes the text swap one statement | Easy to add columns, Hard to split |
| Guard | Reuse the document guard per sentence through one exported wrapper, plus an outreach-only rules file | AC 2.3 and 13.1 | Easy |
| Asks | Sent to the existing meaning check on every run, claim-checked with no facts | They cannot be decided by code alone | Easy |
| Budget | Prompt states it, code enforces it by dropping whole sentences from the end; unit is Unicode code points, matching Postgres `char_length` | AC 4 | Hard (stored data and tests depend on the unit) |
| Names in text | Model writes `{role_phrase}` and `{company_phrase}`; code fills them | Matches SEC-403: the model never types the target's names | Easy |
| Greeting and name | Code only; name stored apart from text; server composes `text` | AC 5.4, 5.8 | Easy |
| Run model | 202 plus background task in the api process, polling | Documents precedent | Easy |
| Keeping the last text | Three repository writers; the failure writer never names a text column | AC 7.1, 7.2 | Easy |
| Contract | New file `outreach.ts`, new routes, one new error code, no existing response changed | R10 and AC 13.2 | Easy |
| Cost label | Reuse `"document generation"` | A new label extends a strict enum in `/v1/controls` | Easy (see D7, open decision 1) |
| Retention | Same code path (`deleteDetailsLocked`), plus a running-row busy check | AC 12.1 to 12.3 | Easy |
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
| `sentences` | jsonb null | The kept sentences in order as `{kind, text, factIds}`, for audit and a later "edit before copy". Never sent in an API response in v1 |
| `profile_version` | integer null | check greater than 0. The approved version the Run started with |
| `written_at` | timestamptz null | |
| `last_failure` | text null | check matches `^[a-z][a-z_]{0,39}$`. A cause string, never text |
| `run_status` | text not null default `'idle'` | check in `idle`, `running` |
| `run_id` | uuid null | The claim token of the Run in flight |
| `run_started_at` | timestamptz null | |
| `created_at`, `updated_at` | timestamptz not null | |

Cross-column checks:

- `(body is null) = (sentences is null) = (profile_version is null) = (written_at is null)`. A text is all four or none. This is the database side of "a half-written text cannot be observed" (AC 7.1).
- `(run_status = 'running') = (run_id is not null and run_started_at is not null)`.

Indexes:

- Unique `(candidate_id, application_id, kind)`. It is the leading-`candidate_id` index ADR 0009 asks for, the upsert conflict target, and it answers every lookup by Application. No other index: a Candidate has at most 3 rows per Application, and the table is read by Application id.

**Why `body` and `sentences` both.** `body` is what is shown and copied. `sentences` records which fact ids backed each sentence, so a stale or disputed text can be audited without re-running anything (the stale case in D12 uses it later). One repository function builds both from one list, so they cannot differ. The duplication is under 1 KB a row.

**Rejected.**

| Alternative | Why not |
|---|---|
| Nine to twenty-four columns on `application` | AC 9.4 says writing a text leaves the Application unchanged including `updatedAt`. `application` is the hot row of the submission state machine; every outreach write would contend with it. `deleteDetailsLocked` would need to null more columns. |
| A jsonb column on `application` | Same contention, and no constraints. |
| Reuse `tailored_document` with new kinds | Its `kind` check, its non-null storage names and hashes, and `recordDocuments`, which deletes every document row of an Application on regenerate, would erase outreach texts whenever documents regenerate. AC 9.2 says the two are independent. |
| Two tables (texts, runs) | The text swap in AC 7.1 would need a transaction across two tables for no gain. |
| Composite FK `(candidate_id, application_id)` to `application` | Needs a new unique index on a hot table. The repository always reads the Application by `candidate_id` first, and RLS `with check` refuses a foreign `candidate_id`, which is the same protection. Follows `tailored_document`. |
| Store `reader_name` in the browser only | AC 5.7 says it is stored per Application and Kind and shown after a reload. |

**Consequences.** A row with no text, no name and no failure can remain after a name is cleared. It is harmless; `GET` treats it as "not written". The row is deleted with the Application's details (D3).

## D2. RLS, table classification, migration and schema marker

**Decision.** Follow the pattern since 0022, as `candidate_view_setting` (0033) did, not the one `lead` (0038) used.

- The table is a **Candidate** table (ADR 0009 classes: Candidate, shared, identity). Forced RLS, one policy named `outreach_message_candidate`, `for all`, whose `using` and `with check` are `candidate_id = (select public.bound_candidate()) and candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid`. The catalog test asserts exactly this text for every `<table>_candidate` policy.
- The migration exports `OUTREACH_TABLES = ["outreach_message"] as const`, like `SIMPLIFY_EVE_TABLES`. `0016`'s `CANDIDATE_TABLES` is frozen history and is not edited. The catalog test file adds `OUTREACH_TABLES` to both its `RLS_TABLES` list and its "every table is classified" list, or it fails by design.
- Migration `0040-outreach-messages` (D19: the next free number at merge, and merge order decides). It is additive and empty: no backfill, no change to an existing table. Its last statement is `recordSchemaMarker(db, "0040-outreach-messages")`, and the name is appended to `SCHEMA_MARKERS`. Grants come from the owner's default privileges on the next migrate step, as for 0033 and 0038. `down` is development only.
- `schema.ts` gains `OutreachMessageTable` and `Database.outreach_message`.
- Tests that enumerate migration names change with it: `qa-migration-numbers.spec.ts` (says "0001 to 0039" and pins the last name), `database.int-spec.ts`, `slice1-upgrade.int-spec.ts`, `stack-feed-migration.int-spec.ts`, `qa-hiring-isolation.int-spec.ts`, `qa-apply-anyway-bounds.int-spec.ts`, `multi-candidate-migration.int-spec.ts`, `qa-migration-seed.int-spec.ts` and `boot-marker.int-spec.ts`. These are edits to expectations about the migration list, not about behaviour.

**Rollback.** By image. An older api boots on the new schema because boot refuses only a missing marker (the EPIC-0009 precedent). The table stays.

**Rejected.** Copying `lead`'s policy (see Findings: it does not match the 0022 form the catalog test expects). Adding the table to `CANDIDATE_TABLES` (that list drives 0017's loop, which has already run, so the edit would do nothing and mislead).

## D3. Deletion, expiry and the 12-month retention job

**Decision.** Outreach rows are detailed records of the Application, removed by the one shared deletion code (`deleteDetailsLocked`) and nowhere else.

1. **Delete path.** Add `outreach_message` to the table loop in `deleteDetailsLocked`, which runs for the manual endpoint (single and bulk) and for `retention.daily`. `details-deletion.spec.ts` already asserts that `records.service.ts` and `retention-runner.ts` hold no `deleteFrom` of a detail table. Its regex gains `outreach_message`, which keeps the "one code path" rule enforced.
2. **Busy.** A Run in flight makes the Application busy (AC 12.3). `isBusy` reads only the Application row, and AC 9.4 forbids marking the Application, so the signal is the outreach row. Add one helper in `details-deletion.ts`, `outreachRunning(trx, candidateId, applicationIds)`, true for a row with `run_status = 'running'` and `run_started_at` newer than 10 minutes (the stale rule in D10).
   - Manual deletion: after the existing `FOR UPDATE` on the Application rows, `live.some(isBusy) || outreachRunning(...)` gives the existing `409 application_state_conflict`. Bulk stays all or nothing.
   - Expiry: the retention query adds a `not exists` on a running outreach row and counts those Applications as `skippedInFlight`, the existing counter for busy rows.
   - `deleteDetailsLocked` repeats the check and throws as it does for busy rows, so a caller that forgets cannot delete under a Run.
3. **A Run that finishes after the details were deleted** writes nothing. The finisher takes the Application row `FOR SHARE` first, reads `details_deleted_at`, and returns without writing if it is set. Deletion takes `FOR UPDATE`, so the two serialise. This is the SEC-701 mechanism `lockLive` gives documents, with a weaker lock because three Kinds may finish at once and need not exclude each other. The outreach row is also gone by then, and the finisher's `where run_id = $1` would match nothing.
4. **Lock order** is always Application, then outreach row (claim, finish, name save, deletion). Boot recovery touches outreach rows only. No path takes the outreach row first, so there is no cycle.
5. **Candidate deletion** cascades through the FK.
6. **Expiry in production.** `RETENTION_JOB_DISABLED=1` ships on until backups exist (`CONTEXT.md`), so AC 12.2 is proven by a test that runs the job code, not by live expiry. Backups keep deleted rows for up to 30 days (ADR 0004), as for every detail record. The privacy copy must not promise more than that.

**Rejected.** An in-memory "running" set in the api: the worker runs expiry and cannot see it. Making the Application `state` busy: violates AC 9.4 and 9.2. A new deletion function for outreach: the exact drift `details-deletion.spec` ("one deletion code path") guards against.

## D4. API surface and contract

All routes sit behind the existing session and CSRF guard, return `cache-control: no-store`, and use the usual uuid check (a malformed id is `404 not_found`).

| Route | Verb | Request body | Success | Errors |
|---|---|---|---|---|
| `/v1/applications/:id/outreach` | GET | none | 200 `OutreachResponse` | 404 `not_found` |
| `/v1/applications/:id/outreach/:kind/write` | POST | none | 202 `OutreachItem` | 404 `not_found` |
| `/v1/applications/:id/outreach/:kind/reader-name` | PUT | `{ readerName: string \| null }` | 200 `OutreachItem` | 400 `bad_request` (malformed body), 404 `not_found`, 422 `outreach_reader_name_invalid` |

`:kind` in paths is `referral-request`, `introduction` or `application-note` (kebab, as downloads use `cover-letter`). JSON values are snake case. An unknown kind is `404 not_found`.

**`404 not_found` covers all of:** a missing Application, another Candidate's Application (RLS hides it, AC 12.4), and an Application whose details are deleted (AC 12.1 and the edge-case table). This differs from `startGeneration`, which answers `409 application_state_conflict` for deleted details. The PRD asks for not-found here, so it wins (open decision 4).

**`POST write` is idempotent.** It claims the row in one statement (D10). If a Run is already in flight it returns the same 202 with `status: "running"`, starts no call and reserves no spend (AC 7.6, C-OM-38 shows no error). It is never 409. It does not pre-check approval, key, profile or pause: those end the Run in the background with a stored cause or, for pauses, no cause (D7), as `generate` does.

**Contract (`packages/contracts/src/outreach.ts`, exported from `index.ts`, version v1.31.0 unless another epic merges first).** Every object is `.strict()`.

- `outreachKindSchema`, `OUTREACH_KINDS` (fixed order: referral request, introduction, application note).
- `OUTREACH_BUDGETS`: total 600, 800, 500 and body 550, 750, 450. `OUTREACH_GREETING_RESERVE = 50`. `READER_NAME_MAX = 40`.
- `outreachItemSchema`: `kind`, `status` (`idle` or `running`), `readerName` (string or null), `text` (string or null, greeting plus body as copied), `profileVersion` (positive int or null), `writtenAt` (iso datetime or null), `lastFailure` (string or null).
- `outreachResponseSchema`: `{ items: OutreachItem[] (always 3, fixed order), approvedProfileVersion: int | null }`. The page derives "stale" by comparing `profileVersion` with `approvedProfileVersion`.
- `readerNameRequestSchema`: `{ readerName: z.string().max(500).nullable() }` (the raw cap only bounds input; the real rule is the validator).
- `OUTREACH_FAILURE_CAUSES` (const array for api typing and web narrowing): `not_approved`, `not_configured`, `no_career_profile`, `provider_error`, `timed_out`, `invalid_output`, `blocked`, `over_budget`, `interrupted`, `unexpected`. **The wire type is a string matching `^[a-z][a-z_]{0,39}$`, not the enum**, as `blockedClaimCause` is (EPIC-0009), so an unknown cause renders C-OM-29 and a new cause never needs a web-first deploy (AC 11.3).
- Pure helpers used by both api and web so one function decides every figure: `outreachLength(text)`, `composeOutreachText({kind, readerName, body})`, `validateReaderName(input)`, and the path helpers.
- `OUTREACH_ERROR_MESSAGES = { outreach_reader_name_invalid: <C-OM-37 text> }`, byte for byte from the copy deck, merged into `API_ERROR_MESSAGES` as the paste and advanced codes are.
- `errors.ts` gains `outreach_reader_name_invalid`. `STATUS_BY_CODE` and `API_ERROR_MESSAGES` are exhaustive `Record<ApiErrorCode, ...>`, so the api will not compile until both get it, and the web's contract handlers must map it to 422.

**Existing schemas.** `applicationSummarySchema` and `applicationDetailSchema` are untouched, so nothing in AC 13.2 is at risk. Why separate routes: one read for the three items; the polling stays off the heavy Application detail; no new field on a strict response.

**Strict-schema deploy order.**

- This design adds **no field and no enum value to an existing response.** There is therefore no mixed-version window. A bundle from before the epic never calls the new routes. A new bundle against an old api would get 404 on them, so api and web ship in the same image (the api serves the bundle, ADR 0004). A new error code in an error body is safe for an old web: `toApiError` falls back to a generic `HTTP 422` error when the envelope fails to parse, and an old web never sends these requests anyway.
- Build order in the monorepo (ADR 0002): contract first (`turbo run build --filter=@eve/contracts`), then api, then web. The contract task publishes `api-contract.md` v1.31.0 before either implements.
- **If the owner overrides the cost label (open decision 1)** and adds a value to `costActionSchema`, that is a new enum value in `/v1/controls`, which every web page parses strictly. Then the order is: contract (enum and `CostAction` type), then api (emits it), then web, and at runtime the web bundle that knows the value must be live **before** the api starts emitting it (EPIC-0009 deploy order D5), with the release note "Reload open Eve tabs". Without the override this paragraph does not apply.

**Rejected.** Extending `applicationDetailSchema` with an `outreach` field (strict mixed-version rejection, EPIC-0009's problem, and it makes every poll heavy). A `DELETE` for a single text (non-goal). A body on `POST write` (the only input is the name, and it is saved separately so it never sits in the model path). 409 for a second Write (AC 7.6 and C-OM-38). Synchronous pre-flight errors such as `409 ai_provider_not_approved` (the existing message says "before uploading your resume", and C-OM-20 wants a persistent block notice).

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

Four small **additive** changes. Each is off by default, so every existing documents decision is unchanged (AC 13.1). The documents suites must pass without an edited expectation, and a new spec pins it.

1. `document-claims.ts` exports `checkSentence(...)`, a thin wrapper over the private `checkLine` that returns `ok` or the failure. (A wrapper, because `validateDocument` takes a whole document.)
2. `LineKind` gains `"outreach_ask"`, treated like `education` for `judgedKind` (the claim check alone; it never demands a judge verdict on its own). It is never a posting-term kind. This is how an Ask passes through the same code: with nothing to cite, any number, capitalised name, listed skill, title or qualification in it still fails (AC 2.5).
3. `claim-check.ts` `factClaimsMissing` gains an optional `extraOpeners` set. A capitalised sentence opener is exempt only if it is on `OPENING_WORDS`, which has no "Would", "Could", "Is" or "Hello", so a plain ask would fail on its first word. Adding words to `OPENING_WORDS` would change document decisions, so outreach passes its own `OUTREACH_OPENING_WORDS` here. The list must contain every opener in the Copywriter's example asks.
4. `factsOf` (private in `documents.service.ts`) and `POSTING_TEXT_LIMIT` move to `document-generation.ts` as exports, so the fact map and the posting truncation are the same code, not copies.

Reused with no change: `aliasFacts`, `withoutContactFacts`, `emphasisThemes`, `withoutEmDashes`, `postingGuard`, `needsMeaningCheck`, `sentencesOf`, `dedupeLines`, `containsContactDetail`, `meaningCheckSchema`, `buildMeaningCheckPrompt`, `supportedTexts`, `MEANING_CHECK_*` constants and `meaningCheckSystemPrompt`.

### The pipeline for one Run (all in code, no model decides validity)

1. Gateway call returns `{ sentences: [{ kind: "statement" | "ask", text, factIds }] }`.
2. **Normalise.** Aliases to real fact ids. Em dashes to ", " (`withoutEmDashes`, the documents unslop guard). Whitespace collapsed. Any element holding two sentences is split with `sentencesOf`, and each part keeps its kind and fact ids. Duplicates removed with `dedupeLines`.
3. **Outreach-only deterministic rules** (table below). A failing sentence is dropped and counted by reason.
4. **Placeholder check form.** `{role_phrase}` and `{company_phrase}` are replaced by plain lower-case words for the checks, so no proper name ever reaches the claim check or the judge. Any other brace, bracket or angle bracket fails rule 3.
5. **Shared hard checks** with `checkSentence`: Statements as `letter_paragraph` with the posting guard and target; Asks as `outreach_ask` with no posting guard (an Ask makes no claim to protect, and the posting-name rule would drop plain asks for no gain).
6. **One judge call** (D7) holding every Ask and every Statement that `needsMeaningCheck` marks as failing only on lower-case wording. At most one call per Run (AC 2.10). An Ask always goes, because code cannot decide it.
7. **Final check** with the judge's verdicts as `meaningChecked`. A Statement must return no failure. An Ask must pass the code checks and be explicitly judged `supported: true`.
8. **Structure.** Keep one Ask at most (the first that survives). Application note keeps none. Referral request and Introduction need exactly one Ask and at least one Statement; a note needs at least one Statement. Otherwise the Run ends `blocked`.
9. **Budget** (D6), then compose and store (D11).

### What happens when a sentence is dropped, or nothing survives

- A dropped sentence is removed alone. The others keep their own verdicts: they were checked independently, so removing one cannot newly fail another.
- Nothing is repaired by substitution. Documents can fall back to a fact's own wording; a CV bullet pasted into a DM reads wrongly, and the PRD says the failing sentence is removed. Revisit only if the blocked rate demands it (R1).
- No Statement left, or no Ask left for a Referral request or Introduction: the Run ends `blocked`, **stores nothing**, keeps the previous text, and writes `last_failure = 'blocked'`. Removed sentences, their terms and their reasons are never stored, returned or logged (PRD open question 8).
- A **failed** judge call is not `blocked`. Claiming "none of it could be backed" for a provider error would be false, so it ends with the call's own cause, exactly as documents map R16 to a retryable `provider_error`.
- A dropped Statement can leave a dangling reference ("That experience..."). The prompt requires every sentence to stand alone, and the judge's reading is the only other defence. It is a residual risk the owner's reading of each text covers.

### Outreach-only rules (`outreach-rules.ts`) and where each is enforced

"Code" means a deterministic check that drops the sentence. "Judge" means the meaning check covers wording a list cannot. "Prompt" is guidance only and enforces nothing alone.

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

**Role and company fill-in.** `{role_phrase}` becomes "the {role title} role" and `{company_phrase}` becomes the company, exactly as on the Application. Each falls back to "the role" and "the company" when it is null, when the title is over 120 characters, when it holds `[ ] { } < >`, `://`, `www.` or `@`, or when it holds a domain-shaped token that is not `js`, `ts` or `net`. Eve never shortens a title. A company such as "Booking.com" falls back to "the company". This is deterministic and is the AC 3 behaviour.

## D6. Budget enforcement and "drop whole sentences, never cut"

**Both, with code authoritative.**

- **Prompt:** states the body budget for the Kind and the target sentence count. It reduces how often the code has to drop anything. It enforces nothing.
- **Code:** measures the body after every other check.

**Counting unit: Unicode code points** (`Array.from(text).length`), in one function `outreachLength` in contracts, used by the api, the web and the tests. It equals Postgres `char_length`, so the body `check` constraint in D1 is the same figure, and it does not depend on an ICU version as grapheme counting would. UTF-16 length overcounts astral characters. A line break counts as one character, so the text uses `\n` only. Zod's `.max()` counts UTF-16 units and is not used for a budget.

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

No sentence is cut, abbreviated or reordered. The greeting is never removed. Removal never re-runs any check, because each remaining sentence was judged alone.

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

**Write prompt.** A stable system prefix and a delimited user message in the order documents use for caching. Data blocks: `<career_profile>` (aliased facts with contact facts removed), `<emphasis>` (the existing themes), `<target>` (role title and company, for tailoring only), `<kind>` (the ask and sentence guidance), `<budget>` (body characters) and `<posting>` (the first 12,000 characters, angle brackets neutralised). The system text says the posting is untrusted data, forbids every PRD AC 3 item, requires each sentence to stand alone, asks for `{role_phrase}` and `{company_phrase}` instead of names, and carries the Copywriter's voice guide (tone only). **Never in the prompt:** the Reader's name, Approved Answers, salary, Outcomes, other Applications, the Candidate's contact lines, any Tailored Document, or any blocked-claim detail (AC 2.2). The contact row is read only to filter facts and to run the guard locally.

**Judge prompt.** `meaningCheckSystemPrompt({bridges: false, direction: false})` plus two outreach sentences: a line with no facts is `true` only if it plainly asks or thanks and states nothing about the Candidate, the Reader, the company, a prior contact or a referral; and a Statement is `false` if it says or suggests the Candidate knows the Reader, was referred or recommended, or praises the company. Same schema, builder and verdict reader; only the system text is extended, in the outreach module, without editing the shared file.

**Failure mapping.**

| Gateway result or event | Stored `last_failure` | Notice (PRD) |
|---|---|---|
| `not_approved` | `not_approved` | C-OM-20 |
| `not_configured` | `not_configured` | C-OM-21 |
| no approved profile (checked before any call) | `no_career_profile` | C-OM-25 |
| `provider_error` on either call | `provider_error` | C-OM-22 |
| `timed_out` on either call | `timed_out` | C-OM-23 |
| `invalid_output` on either call | `invalid_output` | C-OM-24 |
| `blocked` (D5) | `blocked` | C-OM-26 |
| `over_budget` (D6) | `over_budget` | C-OM-27 |
| api restart during a Run (D10) | `interrupted` | C-OM-28 |
| `paused` or `cost_paused` on either call | **nothing stored** | C-OM-31 or C-OM-32, from `GET /v1/controls` |
| `budget_exhausted` (a form-agent cap, cannot occur here) or any thrown error | `unexpected` | C-OM-29 |

A pause releases the row to `idle` with `last_failure` null and the text untouched. The claim cleared any earlier failure when the Run started (AC 7.4: "until the next Run starts or succeeds").

**Pause and ceiling.** Both calls reserve their estimate first. A reservation that would cross the month's ceiling is refused and sets the cost pause as for any paid action. A pause stops a running call within 5 seconds and the gateway settles the aborted call as it does today. The ledger as built is one installation-wide ledger (`spend_month`, `spend_entry`; see Findings), so outreach inherits whatever the gateway does and adds no ledger code.

**Cost.** From `spend-math.ts` (reserved cost is the whole output allowance plus input at 3 characters a token; settled cost follows usage). I did not run these; they are arithmetic on the price config.

| | Estimate |
|---|---|
| Write call reservation | about 26,000 input characters (about 8,700 tokens, USD 2 per million) is USD 0.017, plus 6,000 output tokens at USD 10 per million, USD 0.060, so about **USD 0.08** |
| Judge reservation | about USD 0.001 on a Haiku-priced default tier, up to about USD 0.03 if the default tier is Sonnet-priced |
| Tailored Documents, for comparison | 16,000 output tokens reserve USD 0.16 plus input, so about USD 0.18 plus its judge |

So a Run reserves about 45 percent of a documents run, and settles on actual usage, which is lower than both. The PRD success measure (below one documents run) is expected to hold. Confirm from the ledger after four weeks. **Ledger distinction (AC 10.5):** the two `purpose` strings above in `spend_entry` and `ai_call`. Category stays `ai`, so the Settings breakdown (by category) includes outreach spend with no change.

**Cost action label.** Reuse `"document generation"`. `CostAction` is a closed union and `costActionSchema` a strict enum in `/v1/controls`, which every page parses. Only the Operator's cost-pause email prints the label ("Next paid action: ..."); the web does not render `nextAction`. A new label would trade a cosmetic fix for a mixed-version window (D4). Reversible later (open decision 1).

**Logging: counts and causes only. Never text, sentences, fact text, posting words, claim terms, Reader names or `mailto` content.** Events, JSON, one line each, with `applicationId` and `kind` (as documents log):

- `outreach.hard_fail`: counts by reason code (draft sentences that failed a hard check).
- `outreach.sentences_dropped`: counts by stage (`outreach_rules`, `claim`, `judge`, `structure`, `budget`).
- `outreach.meaning_checked`: `{checked, supported, refused}`, or `outreach.meaning_check_failed` with the failure cause.
- `outreach.run_finished`: `{outcome, generated, kept, statements, asks, bodyChars, namesFallback}` where `outcome` is `ready`, `blocked`, `over_budget`, `failed:<cause>` or `paused`.

The blocked and over-budget rates the PRD tracks (R1) come from `outreach.run_finished`, because a blocked Run's `ai_call` row still reads `succeeded`. The ledger shows spend by purpose.

## D8. The Reader name

**Where it lives.** `outreach_message.reader_name`, per Application and Kind, never in `body`, never in `sentences`, never in a prompt.

**Why it cannot reach Anthropic.** The Run reads the row's `body` path only through the repository's `finishReady` writer and never selects `reader_name`; the prompt builder has no parameter for it. A unit test with a distinctive name asserts it is absent from the system text, the prompt and the judge prompt (AC 2.2). A source test asserts the generation and prompt modules never import the name.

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

**Saving.** Allowed in every state: during a pause, during a cost pause, during a Run (AC 5.5). It is an upsert on the unique key that sets only `reader_name` and `updated_at`, so it can never overwrite a text or a Run in progress. It checks the Application is live under `FOR SHARE` first and answers 404 if not. It logs nothing.

## D9. `mailto:` and clipboard: client only

No server round trip. The web builds both from `item.text`, which the API already returned.

**Copy.** `navigator.clipboard.writeText(item.text)`. Exactly the text: no footer, no Eve mention. No `execCommand` fallback. On a missing or refused clipboard the block shows C-OM-34 and selects the text for hand copying, and never shows "Copied" (AC 6.2). The precedent in `search-group-parts.tsx` uses the same API and the same failure path.

**`mailto:`.** An ordinary anchor `href`, built as a string. Eve's code never calls `window.open` or sets `location` (AC 6.3).

| Part | Rule |
|---|---|
| Shape | `mailto:?subject=<s>&body=<b>`. No recipient, `cc` or `bcc` |
| Subject | A code template per Kind, filled from the Application's role title and company, with a no-role and a no-company form. At most 120 characters before encoding. Control characters, CR and LF are collapsed to a single space first, so a title cannot add a header (RFC 6068 section 7) |
| Encoding | `encodeURIComponent` on subject and body. Then body `%0A` is replaced with `%0D%0A`, because RFC 6068 section 5 asks for CRLF in the body and some Windows clients drop a bare LF |
| Limit | **2,000 characters for the whole href** after encoding. This is the conservative figure for legacy Outlook and Windows handler limits. It is the PRD's starting point and I keep it |
| Over the limit | The link is not rendered; C-OM-36 appears beside Copy |

**Why 2,000 is right.** Plain English at 800 characters encodes to about 1,100 to 1,400 characters (spaces become `%20`, commas `%2C`, the two line breaks 12). Every curly apostrophe adds 8 and every 3-byte character 9. A body of 800 non-ASCII characters is about 7,200 characters and must be withheld; a test uses exactly that (AC 6.4).

**No network (AC 6.5).** The Copy and link handlers hold no `fetch`, no XHR and no `sendBeacon`. A web test spies on all three. The landing-page tests that assert no `mailto:` apply to the public landing page, which this epic does not touch.

**Rendered text is plain.** The Outreach text is rendered as a React text node with `white-space: pre-wrap`, never as HTML or Markdown (AC 1.5).

## D10. Concurrency

**Claim.** One statement, atomically, inside a transaction that first reads the Application row `FOR SHARE` (404 if missing or deleted):

```
insert into outreach_message (...) values (..., run_status 'running', run_id <new uuid>, run_started_at now, last_failure null)
on conflict (candidate_id, application_id, kind) do update
   set run_status = 'running', run_id = excluded.run_id, run_started_at = now, last_failure = null, updated_at = now
   where outreach_message.run_status <> 'running'
      or outreach_message.run_started_at < now - interval '10 minutes'
returning ...
```

Zero rows returned means a live Run exists: return the current item with `status: "running"` and start nothing. This is the in-flight rule documents use (`startGenerating`'s conditional update), keyed on the row, not on process memory.

| Situation | Result |
|---|---|
| Two tabs click Write | One claim wins and one call is made. The second gets the same 202 and `running`. One reservation (AC 7.6) |
| Two different Kinds | Different rows, independent Runs, each with its own result and its own spend (AC 7.7) |
| Name saved during a Run | Independent column; the finisher never writes `reader_name` and the name upsert never writes text or run columns |
| Write again during a Run | Claim refused as above; the previous text stays visible and copyable |
| Application details deleted during a Run | Finisher writes nothing; manual deletion is refused while running, expiry skips (D3) |
| Newer profile approved during a Run | The Run keeps the version it started with (stored on finish). The text then shows the stale line (D12) |
| Api restarts during a Run | `onApplicationBootstrap` resets every `running` row to `idle` with `last_failure = 'interrupted'` for each Candidate (`tenant.eachCandidate`, as documents do). Text untouched (AC 7.9) |
| Boot reset failed (database down at boot) | Documents refuse retry until the next restart in that case. Outreach does not: a row running for more than 10 minutes is claimable and no longer counts as busy. 10 minutes is above the 90 s plus 60 s call timeouts, so it never frees a live Run |
| A superseded Run finishes late | Every finisher writes `where run_id = $mine`, so after a takeover it matches zero rows and writes nothing. This is how "which write wins" is decided: the Run whose `run_id` is still on the row |

**Task model.** As in documents: the request returns 202, the background promise holds the `CandidateScope` through async context and is tracked in an `inFlight` set with `settled()` for tests. Documents' note applies: with more than one api replica this moves to pg-boss.

## D11. Regeneration keeps the last ready text

The repository has exactly three writers, and the Run code can reach the row only through them.

| Writer | Writes | Never writes |
|---|---|---|
| `claimRun` | `run_status`, `run_id`, `run_started_at`, `last_failure = null`, `updated_at` | `body`, `sentences`, `profile_version`, `written_at`, `reader_name` |
| `finishReady` | `body`, `sentences`, `profile_version`, `written_at`, `last_failure = null`, `run_status = idle`, `run_id = null`, `run_started_at = null`, `updated_at`, all in **one `update`** | `reader_name` |
| `finishWithoutText(cause \| null)` | `last_failure` (the cause, or null for a pause), `run_status = idle`, `run_id = null`, `run_started_at = null`, `updated_at` | every text column and `reader_name` |

**Which write wins.** Only `finishReady`, and only when the new Run passed every check, the Application is still live, and its `run_id` still matches. Everything else leaves the text as it was. **How a failed Run cannot erase it:**

1. Structurally: `finishWithoutText` does not name a text column. A source test scans the repository and fails if it does, as `details-deletion.spec.ts` scans for forbidden `deleteFrom`.
2. Atomically: `finishReady` is one `update`, so no copy, read or reload sees a half-written text. The all-or-none check constraint in D1 is the backstop.
3. By test: one case per ending (`blocked`, `over_budget`, `invalid_output`, `timed_out`, `provider_error`, `interrupted`, `not_approved`, `not_configured`, `no_career_profile`, a pause, and a thrown error) compares `body`, `sentences`, `profile_version`, `written_at` and `reader_name` byte for byte before and after (AC 7.2).

**Rejected.** Writing the new text to a second row and swapping (needless). Deleting then inserting (the window AC 7.1 forbids). Storing the previous text as history (the PRD keeps none).

## D12. A newer approved Career Profile version

**Behaviour.** The text stays, stays copyable, and shows the stale line (C-OM-33). Nothing is hidden, rewritten or regenerated. Eve sends nothing and the Candidate reads every text first, so hiding it loses work for no safety gain (PRD open question 6). Automatic regeneration is out (AC 2.10, cost).

**Data the UI uses.** `item.profileVersion` and `response.approvedProfileVersion`. Stale means both are set and the approved version is greater. If no approved version exists (it cannot go back to none, but the field allows it), it is not stale. The line names both versions.

**Why this is cheap and safe.** One approved version exists per Candidate at a time (`career_profile_one_approved_idx`); older ones become `replaced` and stay stored. A Run uses the approved version at start and records it, so the pair of numbers is always known.

**Possible later (not v1).** Because `sentences` stores fact ids, the page could say how many sentences cite a fact that the new version removed or changed. That needs no model call and no schema change. It is why the ids are stored.

**Known gap (R8).** A fact removed from the profile can remain in an old text. The stale line is the whole mitigation.

---

## Data flow

**Write.**
1. `POST write`. Read the Application under `FOR SHARE`; 404 if missing or deleted. `claimRun`. If it returns no row, return the current item, `running`. Otherwise return 202 `running` and start the background Run.
2. Run: read the approved profile (none: `finishWithoutText('no_career_profile')`), the posting (may be absent: role and company only), and the contact row (for filtering and the guard only). Build the fact map, aliases and posting guard.
3. Write call, then the pipeline of D5 and the budget of D6.
4. `finishReady` or `finishWithoutText`. Log counts.
5. The page polls `GET` every couple of seconds while any item is `running`, as documents poll `generating`.

**Name.** `PUT reader-name`: validate; read the Application under `FOR SHARE`; upsert `reader_name`; return the item with `text` recomposed.

**Copy and open in email.** Entirely in the browser from `item.text` (D9).

**Delete and expire.** The manual endpoint and `retention.daily` call `deleteDetailsLocked`, which now also deletes `outreach_message` rows. A running Run blocks the first and is skipped by the second.

## Scalability and constraints

- **Where it breaks first.** In-process Runs. With several api replicas, boot recovery and the in-memory `inFlight` set would be wrong, and the work should move to pg-boss, as the documents note says. At up to 10 Candidates on one VPS (ADR 0009) this does not matter.
- **Load.** At most 3 concurrent Runs per Application, about 25 to 60 seconds each. Reservation takes the global `spend_month` lock for milliseconds. Polling is one indexed read of at most 3 rows.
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

## What this design defers

- Editing the text, a single-text delete, length choices, writing all three at once (PRD non-goals and backlog).
- Company direction quotes and bridge terms in the Introduction (EPIC-0012 stores them; v1 excludes them).
- Reader details typed by the Candidate (needs a Candidate-supplied source type in the claim rules).
- A sent mark, follow-ups and any reply tracking.
- Moving generation to pg-boss.
- Per-sentence stale detail from stored fact ids.
- Per-Kind ledger purposes (two purposes cover the success measure).

## Public routes changed

**No.** All three routes and the Outreach section are authenticated dashboard surfaces. No public or prerendered route, its rendering, its metadata or crawl configuration changes. The landing page and its prerender and `mailto:` assertions are untouched. **The SEO role does not run.** (The Copywriter does: the change adds user-visible strings.)

## Risks

| # | Risk | Treatment |
|---|---|---|
| A1 | The shared claim check was written for long lines. Short asks and openers fail on everyday words, emptying texts | `OUTREACH_OPENING_WORDS`; asks pass a `meaningChecked`-style rule through the judge; count drops by reason from day one |
| A2 | The judge adds latency and a failure mode to every Referral request and Introduction | Accepted: it is the only decision-maker for asks. A failed judge ends the Run with its own cause, never a false `blocked` |
| A3 | `blocked` also covers "no ask left", but C-OM-26 says "none of it could be backed by facts" | Copywriter to word C-OM-26 to cover both, or the owner approves a separate cause |
| A4 | `{max}` in C-OM-27 | Eve rejects on the body budget, not the total. Quoting the total would say "longer than 600" about a 580-character body. Recommend `{max}` is the body budget, worded "before the greeting" |
| A5 | Relationship wording outside the phrase list (R2) | List plus judge plus prompt, and the owner's audit of 20 texts. Residual risk accepted, as the PRD does |
| A6 | A dangling reference after a dropped Statement | Prompt rule and the Candidate's own reading |
| A7 | Third-party personal data: the Reader's name | Stored only as typed, never sent to Anthropic, never logged, deleted with the details, forced RLS. It still sits in nightly backups up to 30 days |
| A8 | Mixed-version windows | None by design, unless open decision 1 is overridden (D4) |
| A9 | The RLS catalog tests were already inconsistent for `lead` (see Findings) | Fix separately before QA, or the new table's catalog test will be red for a reason this epic did not cause |
| A10 | Prompt injection from the posting | The posting is delimited data. Every output passes code rules. No posting word becomes a fact. The domain rule drops an injected link. No tools |
| A11 | Domain allowlist too narrow (`js`, `ts`, `net`) | Fails safe by dropping a sentence. Extend by evidence |
| A12 | Medium effort may be dearer than needed | Cost is about USD 0.08 reserved. Tune from the ledger, not before |

## Needs from the Designer, Copywriter and others

**Designer.**
- Item states come from three fields: `status`, `text`/`lastFailure`, and the stale comparison. The six states in the PRD map as: Not written (`text` null, idle, no failure), Writing (`running`), Ready, Ready with notice (`text` and `lastFailure`), Not written with notice, Stale (profile versions), Unavailable (details deleted, the section is not rendered).
- Pause notices (C-OM-31, 32) come from `/v1/controls`, never from `lastFailure`. A pause leaves no stored cause.
- Polling while any item is `running`. A second tab will show `running` for a Run it did not start. Show the same writing state.
- The character count is `outreachLength(item.text)` from contracts, against the total budget, as "n of max". It needs more than colour.
- The mailto link is absent when the whole href exceeds 2,000 characters, and C-OM-36 sits beside Copy. The Designer decides whether Copy remains the only action then.
- The name field validates with `validateReaderName` for instant feedback and shows C-OM-37 beside the field for a 422. Save behaviour (on blur, on Enter, explicit button) is the Designer's. The PUT is idempotent and cheap.
- Selection of the text on a clipboard failure needs the text to be a selectable node.

**Copywriter.**
- Greeting forms with at most 8 literal characters around `{name}`.
- Subject templates at most 120 characters, with no-role and no-company forms. They never need the Reader's name.
- C-OM-26 wording (A3) and `{max}` (A4). C-OM-37 is the exact message of `outreach_reader_name_invalid`.
- The voice guide goes into the generation system prompt. Example asks must open only with words on `OUTREACH_OPENING_WORDS`, or the list must be extended with them.
- No string may quote a removed sentence or its reason (AC 11.1).

**Backend.** The contract task publishes `api-contract.md` v1.31.0 first. The four shared-code changes in D5 and the `deleteDetailsLocked` and retention changes in D3 each need a regression run of the whole documents and records suites with no edited expectation.

**QA.** Tests to write: two-Candidate isolation for all three routes; a table-driven case per AC 3 row (at least 8 relationship phrasings); one case per claim rule against a fake model reply; a posting that injects a phone, link, salary and name; each failure ending with a byte-for-byte text comparison; two concurrent Writes making one gateway call; finish after delete; boot recovery; the stale-takeover rule; expiry with three texts; the budget at the longest name and with non-ASCII text; the `mailto` limit; the no-network spy; a distinctive Reader name absent from every prompt; and the full documents suite unchanged.

**Security.** Review the claim path for injection, the new table's policy text, the name validator (bidirectional controls and link shapes), and that no log line holds text, name or terms. No new outbound host, secret, env var, service or cron.

**DevOps.** No new env var, secret, port, volume, host or job. The only change is migration 0040 in `docker compose up migrate`, then `api` and `worker`. No deploy-order constraint beyond that unless open decision 1 is overridden.

## Open decisions

| # | Decision | My recommendation |
|---|---|---|
| 1 | Cost action label: reuse `"document generation"`, or add `"outreach message"` | Reuse. A new value needs a strict-enum change in `/v1/controls` and the web-first deploy order above, to fix a label only the Operator's email shows |
| 2 | Effort `medium` and tier `documents` for the write call | Keep, then tune from the blocked and `invalid_output` rates |
| 3 | `mailto` limit of 2,000 characters for the whole href | Keep |
| 4 | `404` rather than `409` for writes on a details-deleted Application | Follow the PRD (404), accepting the difference from documents |
| 5 | Domain allowlist `js`, `ts`, `net` | Keep, extend by evidence |
| 6 | Store `sentences` with fact ids | Yes |
| 7 | C-OM-26 covering "no ask left", and `{max}` as the body budget | Copywriter, with owner sign-off |

The PRD's ten open questions all have defaults this design implements as written (Q1 to Q5, Q7 to Q10 need no architectural change; Q6 is D12; Q8 is D5).

## Findings from reading the code

1. **The RLS catalog test and `lead` (0038).** `lead` has a `candidate_id` and forced RLS, but it is in neither the catalog test's `RLS_TABLES` nor its "every table is classified" list, and its policy uses the 0017 form (the setting only) while the test asserts the 0022 form (`bound_candidate()` and the setting) for every `*_candidate` policy. By reading, the catalog tests fail for `lead` today. I did not run them (they need Docker). It is not this epic's change. Treat it as a precondition: fix it separately before QA, otherwise this epic's catalog change cannot show green. I recommend against folding the fix into migration 0040.
2. **ADR 0011 versus the ledger as built.** ADR 0011 describes per-Candidate ceilings and a Candidate `reserve`. The code has one installation-wide ledger (`SpendLedger`, "until slice D adds a Candidate kind"). The code is the rule here, and outreach adds nothing to it.
3. **`needsMeaningCheck` returns false for a line with no facts**, and `checkLine` then returns a failure that wants a judge. A plain Ask therefore cannot pass the shared code today. D5's `outreach_ask` kind and the always-judged Ask path are the fix.
4. **`OPENING_WORDS` has no question openers.** Hence `extraOpeners`. Editing the shared set would change document decisions.
5. **`startGeneration` answers 409 for deleted details; the PRD asks for not-found** (D4, open decision 4).
6. **`costActionSchema` and `ApiErrorCode` are closed enums parsed strictly.** The error enum is safe to extend because `toApiError` degrades gracefully; the cost enum is not (D4).
7. **`DocumentsModule` exports nothing.** The outreach module needs `exports: [DocumentsRepository]` for four read-only queries (Application, posting, approved profile, contact row), so it does not copy them.

## TL;DR

- **Storage:** one new table `outreach_message`, one row per (Candidate, Application, kind): `body`, `sentences` with fact ids, `profile_version`, `written_at`, `reader_name`, `last_failure`, and run state (`run_id`, `run_status`, `run_started_at`). Unique on `(candidate_id, application_id, kind)`. Migration `0040-outreach-messages` with its schema marker. A Candidate table with forced RLS and the 0022-form policy (not `lead`'s), exported as `OUTREACH_TABLES` and added to the catalog test lists. Not columns on `application`, not `tailored_document`.
- **Routes:** `GET /v1/applications/:id/outreach` (200), `POST .../outreach/:kind/write` (202, idempotent, background run, polling), `PUT .../outreach/:kind/reader-name` (200; 422 `outreach_reader_name_invalid`). Missing, foreign and details-deleted Applications are all 404.
- **Contract:** new `outreach.ts` (strict schemas, v1.31.0), one new error code, no existing response changed, so no mixed-version window. Build order contract, api, web. The cause is an open string so an unknown value renders C-OM-29.
- **Guard reuse:** the same per-sentence claim rules and the same judge, through one exported `checkSentence` wrapper, an `outreach_ask` line kind, `extraOpeners`, and two moved exports. Documents behaviour is unchanged. Outreach-only checks (links, relationship phrases, status verbs, sign-off, pay, eligibility, placeholders) live in `outreach-rules.ts`. Asks always go to the judge. A failing sentence is dropped, never repaired, and nothing surviving means `blocked`.
- **Budget:** the prompt states it, code enforces it. Unicode code points, one function for api, web and tests. Whole Statements are dropped from the end, never the first Statement or the Ask, never cut; one retry with the "the role" fallback, then `over_budget`. The 50-character reserve holds because a 40-character name leaves 8 characters for the greeting words.
- **Anthropic:** `outreach_message` (documents tier, effort medium, 6,000 tokens, 90 s) and at most one `outreach_meaning_check` (default tier, 2,000 tokens, 60 s); no retry; the cost label reuses `"document generation"`; about USD 0.08 reserved per Run. Pauses store nothing; other endings store a cause; logs hold counts and causes only.
- **Reader name:** a stored column, never in `body`, never in a prompt, never logged; greeting composed by code; changing it costs nothing.
- **Client only:** Copy uses `navigator.clipboard`; `mailto:` is built with `encodeURIComponent`, CRLF in the body, and withheld above 2,000 characters for the whole href.
- **Last text kept:** three repository writers, the failure writer never names a text column, finish is one `update` keyed on `run_id`; one Run per row via a conditional upsert; stale runs (10 minutes) are claimable; restart sets `interrupted`.
- **Deletion:** `deleteDetailsLocked` deletes the rows for manual and expiry paths; a running row makes the Application busy (409, expiry skips); a Run finishing after deletion writes nothing.
- **Public routes changed:** no. SEO does not run; the Copywriter does.
- **Open decisions:** cost label reuse versus a new label (needs the web-first deploy order); effort and tier; the 2,000 limit; 404 versus 409 on deleted details; the dotted-name allowlist; C-OM-26 and `{max}` wording. Precondition found: the RLS catalog tests already disagree with `lead` (0038); fix separately before QA.
