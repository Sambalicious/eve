# EPIC-0004 Job criteria in Settings: Architecture (r1)

> **Architect sign-off (r1), 2026-10-21: accepted.** Checked against `0011-job-criteria.ts` (sha256 prefix `8eb767c51051`, matching backend-spec.r1 and devops-config.r1), `backend-spec.r1.md` and `devops-config.r1.md` steps 1–6. (1) `criteria_version integer not null default 0 check (>= 0)` is sound: real versions start at 1 (`job_criteria.version check >= 1`), so 0 is an unambiguous "pre-criteria" marker, and the first save after roll-forward restamps those rows. (2) A pure image rollback is correctly declared unsupported: Kysely refuses executed-but-unknown migrations and the already-built previous image cannot gain a tolerant migrator. (3) The rollback is one owner-role `delete from kysely_migration where name = '0011-job-criteria'` with api and worker stopped, then the previous image. Roll forward re-inserts the marker, then the Candidate saves the criteria once. DevOps verified both directions against the compiled previous build. The in-place edit of 0011 is acceptable only because the repository has not launched; after launch, schema changes need a new migration.

> **Revision r1 (2026-10-21, repair wave 1, written by the Backend Engineer for finding-rollback; Architect sign-off required).** DevOps (`devops-config.md` "Rollback procedure") showed that the r0 claim "keeping the column keeps a rollback to the previous image safe" was false. Changes in this revision:
> 1. `match_evidence.criteria_version` is now `integer not null default 0 check (>= 0)`. 0 means "decided by code that predates Job criteria"; real versions start at 1. The previous image's evaluator, which never names the column, can write again. `criteria_technologies` (`default '{}'`) and `job_posting.technologies` (nullable) already accepted old writes. 0011 was edited in place because the repository is before production launch.
> 2. **A pure image rollback is not supported.** The previous image's `migrate` exits 1 with `corrupted migrations: previously executed migration 0011-job-criteria is missing` (Kysely 0.29 `#ensureNoMissingMigrations`). Kysely has no option that tolerates an executed-but-unknown migration; `allowUnorderedMigrations` covers only ordering. Any such option would also have to be in the already-built previous image, so it cannot be applied retroactively. Rollback is the manual procedure in the new section "Rollback", verified by DevOps and by `job-criteria-migration.int-spec.ts`.
> 3. The `match_threshold` row in "Key design decisions", hard-to-reverse item 5, the Risks bullet on rollback and the DevOps TL;DR now point to that procedure.

Input: `prd.r1.md`, the r1 Gherkin in `gherkin/`, and the code on the current branch, verified by reading it. Checked for forward compatibility against EPIC-0002 `architecture.r2.md`.

### Core technical problem

The verdict that puts a posting on the Ranked tab is computed once, at evaluation time, by `decidePosting` (`apps/api/src/discovery/posting-verdict.ts`). Its only Candidate-dependent input is a threshold read from `evaluation_setting` just before the write (`posting-evaluator.ts:78`). This epic turns that threshold, plus a new technology rule, into Candidate data that changes at any moment. A save must re-decide up to 5,000 stored postings from stored evidence in under 5 s, atomically. It must also never lose a race with an evaluation running in the worker process. That evaluation spends up to 60 s in a model call before it writes its verdict (AC 5.6, 5.10). The rest is plumbing: one more field in the existing model call, an alias table, a Settings form, and copy.

### Architecture decision

The work stays in the existing modular monolith (ADR 0004): one NestJS api, one pg-boss worker, one Postgres. Steps 4 and 5 of AC 5.1 become one pure function, `decideJobCriteria`, with two callers: the evaluator and the save-time re-decider. Both callers serialise on a row lock on a new singleton `job_criteria` row. The evaluator takes `FOR SHARE` inside the transaction that records its verdict. A save takes `FOR UPDATE` and re-decides synchronously in the same transaction, so AC 5.5's "succeed or fail together" is a database property.

Ruled out:
- **A background re-decide job.** The save would return while statuses are stale, and AC 1.3 rollback would need compensation.
- **A version check after the fact plus a repair pass.** This is the second option AC 5.10 offers. It adds a second writer and a window in which the Postings page shows superseded verdicts.
- **Request-level optimistic concurrency (`baseVersion` / 409).** AC 1.4 and the scenario "the last successful save wins without a version check" forbid it. The AC 5.7 criteria version stamps decisions; it is not a precondition on the request. EPIC-0002's `baseVersion` / `preferences_stale` arrives when these fields fold into Job Preferences.

### System context diagram

```
 Candidate (browser; session cookie + x-csrf-token on PUT)
    │ GET/PUT /v1/candidate-settings/job-criteria        GET /v1/job-postings[/:id]
    ▼
┌──────────────────────────── api (NestJS 12 + Fastify) ─────────────────────────────┐
│ JobCriteriaController → JobCriteriaService                                          │
│   parse (contracts schema → fieldErrors)   tx: lock job_criteria FOR UPDATE,        │
│                                            update + version+1, re-decide, stamp     │
│ JobPostingsController → DiscoveryService (summaries + criteria labels)              │
│ Pasted link → PostingEvaluator (in-process) ──┐                                     │
└───────────────────────────────────────────────┼─────────────────────────────────────┘
┌──────────────────────────── worker (pg-boss) ─┼─────────────────────────────────────┐
│ evaluate.posting → PostingEvaluator: 1 ModelGateway call (+technologies)            │
│   verify quotes and technology names → assessPosting (no criteria)                  │
│   → tx: lock job_criteria FOR SHARE → decideJobCriteria → write verdict             │
└──────────────────────────────────────────────────┬──────────────────────────────────┘
                                                   ▼
┌──────────────────────────────────── Postgres ──────────────────────────────────────┐
│ job_criteria (new singleton) │ job_posting (+technologies jsonb)                    │
│ match_evidence (+criteria_version, +criteria_technologies) │ eligibility_result     │
│ evaluation_setting (hours read; match_threshold kept, read by nothing)              │
└────────────────────────────────────────────────────────────────────────────────────┘
 packages/contracts: job-criteria.ts (schemas) + technology-names.ts (alias table,
 normaliser), imported by api (validation, extraction check, matching) and web (UI).
 Anthropic: same single call per posting; it never receives the Candidate's lists.
```

The boundary is the same split EPIC-0002 plans. Posting facts (`job_posting.technologies`) contain no Candidate data. The Candidate's criteria (`job_criteria`) and per-posting decisions (`job_posting.status`, the `match_evidence` stamps) are Candidate data. EPIC-0002 then moves those decisions to `candidate_posting` and `match_evidence` keyed by `candidate_id`.

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Data store | Existing Postgres. New singleton `job_criteria`; `job_posting.technologies jsonb` (nullable); `match_evidence` gains `criteria_version` and `criteria_technologies` | Follows the `candidate_setting` / `candidate_contact` singleton pattern. Not in `evaluation_setting`, which EPIC-0002 classifies as a shared table | Medium |
| Criteria row | `min_core_match_percent smallint` (1..100), `frameworks text[]` and `technologies text[]` (≤20 each, trimmed, as typed), `version integer` (≥1), `updated_at` | Whole percents rule out float drift. Entries stay as typed for display; canonical forms are computed, never stored on the row | Medium |
| `evaluation_setting.match_threshold` | **Kept** as a column in 0011 and **removed from the Kysely `EvaluationSettingTable` type**, with a column comment marking it superseded. Only migration 0011 reads it, in raw SQL. A later migration drops it (📌 POST-LAUNCH) | The type removal makes AC 7.2 a compile-time guarantee. Keeping the column means old code still reads a real threshold after a rollback (otherwise `Number(undefined)` marks every posting weak). A rollback still needs the manual step in "Rollback" (r1) | Easy |
| Endpoint | `GET` and `PUT /v1/candidate-settings/job-criteria` (contract v1.12.0) | Same family as `/contact` and `/work-authorization`. A save touches only this section (AC 1.1) | Easy until EPIC-0002 B moves it under `/me/preferences` |
| Save concurrency | No `baseVersion`, no 409. `FOR UPDATE` serialises saves and the last commit wins. Every successful save increments `version`, including an identical one | AC 1.4, 5.7 | Easy |
| In-flight evaluations (AC 5.6, 5.10) | The evaluator reads criteria with `FOR SHARE` inside the verdict transaction, after the model call | Under READ COMMITTED, a locking read that waited returns the newly committed row. Whichever transaction commits second sees the other, so no verdict outlives superseded criteria. The lock is held for milliseconds, never during the model call | Easy |
| Re-decision | Synchronous, inside the save transaction: one read and at most three set-based writes | AC 5.5 atomicity; budget in Scalability | Easy |
| Alias table | `packages/contracts/src/technology-names.ts`: `TECHNOLOGY_ALIASES` and `normaliseTechnologyName()` | One table serves API validation (3.7), extraction checks (4.2), matching (3.5) and UI duplicate refusal (3.3). It is code the Candidate cannot edit. Resolves Open question 4 | Easy |
| Technology storage | `job_posting.technologies`: `null` = not checked, `[]` = checked and none found. Items are `{name, quote}` in model order, at most 40 | A posting fact independent of the Candidate (4.3). EPIC-0002 keeps posting facts on the shared `job_posting` | Hard (null vs empty meaning) |
| Decision stamp (AC 5.7) | `match_evidence.threshold` keeps its meaning (`percent/100`, exact in numeric(4,3)). New `criteria_version integer not null` and `criteria_technologies text[] not null default '{}'` (canonical entries) | The evidence row already exists one per posting. `criteria_version` maps to EPIC-0002's `preferences_version` | Medium |
| Field-level errors | Optional `fieldErrors` on the `bad_request` envelope. No new error code | AC 2.3, 2.7 and 3.7 need field and position; the `api-contract-doc.spec.ts` code table stays valid | Medium (public envelope) |
| Sync vs async | Save and re-decide are synchronous. Evaluation stays async: `evaluate.posting` in the worker, pasted links in-process | Unchanged pattern | Easy |
| Authentication | Existing global session guard, and CSRF on PUT (`auth/auth.guard.ts`) | No new auth | Easy |
| Caching | None on the server. After a save, the web invalidates the `["job-postings"]` queries | AC 5.5: "next opens or refreshes" | Easy |
| Deployment unit | Unchanged api and worker images. 0011 runs in the `migrate` Compose service before api and worker start | `docker-compose.yml` `depends_on` | Easy |

#### Contract (packages/contracts, v1.12.0)

New `job-criteria.ts`:

```ts
export const JOB_CRITERIA_PATH = "/v1/candidate-settings/job-criteria"
export const JOB_CRITERIA_ENTRY_PATTERN = /^[\p{L}0-9 .+#\-/_]+$/u  // AC 3.1, after trim
const entry = z.string().trim().min(1).max(40).regex(JOB_CRITERIA_ENTRY_PATTERN)
const list = z.array(entry).max(20)
export const jobCriteriaRequestSchema = z
  .object({ minCoreMatchPercent: z.int().min(1).max(100), frameworks: list, technologies: list })
  .strict()
  .superRefine(noNormalisedDuplicates) // frameworks then technologies; issue on the later entry
export const jobCriteriaResponseSchema = z
  .object({ minCoreMatchPercent: z.int().min(1).max(100), frameworks: z.array(z.string()),
            technologies: z.array(z.string()), version: z.int().positive() })
  .strict()
```

- `z.int()` accepts JSON `70` and `70.0`, which parse to the same number. It refuses `"70"`, `70.5`, `null`, booleans, arrays, objects and a missing field (AC 2.7). `.strict()` refuses unknown keys, `baseVersion` included.
- "Letters" (AC 3.1) means Unicode letters (`\p{L}`). Digits are ASCII. The only space allowed is U+0020, so a tab is refused.
- `version` appears in the response only, read-only. It makes AC 5.7 observable and mirrors EPIC-0002's Job Preferences. The request carries no version.

`apiErrorResponseSchema.error` gains:

```ts
fieldErrors: z.array(z.object({
  field: z.enum(["minCoreMatchPercent", "frameworks", "technologies"]),
  position: z.int().positive().nullable(),   // 1-based list position; null = whole field
  problem: z.enum(["invalid", "too_many_entries", "entry_empty", "entry_too_long",
                   "entry_disallowed_characters", "duplicate_entry"]),
}).strict()).min(1).optional()
```

`fieldErrors` appears only on `400 bad_request` from `PUT …/job-criteria`, and only for an object body whose problems are in these fields. Malformed JSON, a non-object body or an unknown key gets a plain `bad_request`. Values are never echoed. The api maps Zod issues to this shape in one function and throws `ApiException("bad_request", { fieldErrors })`. `ApiExceptionFilter` renders it the same way it renders `reason`, and the web `ApiError` exposes it.

`discovery.ts` changes:
- `skipReasonSchema` adds `"technology_mismatch"`.
- `jobPostingSummarySchema.match` becomes `{ coveredCount, totalCount, thresholdPercent }`. `thresholdPercent` is the threshold the posting's stored decision used. The AC 2.6 row line needs it: "core Match {⌊covered·100/total⌋}% is below your {thresholdPercent}%". The floor is integer maths, for display only.
- `jobPostingSummarySchema.technologiesNotChecked: boolean` is true only when all three hold:
  - the technology criterion is on now;
  - Match evidence exists;
  - `job_posting.technologies` is null.

  This covers AC 4.5 and 3.6. Placement is the Designer's choice (Open question 5).
- `jobPostingDetailSchema.technologies` is `Array<{ name, quote, inCriteria: boolean }> | null`. `inCriteria` is false whenever the criterion is off. The list is shown either way (AC 3.6, 4.4).
- `jobPostingsResponseSchema.criteriaEmptyState: boolean` implements AC 6.3. It is true only when all three hold:
  - no posting is `ranked`;
  - at least one posting is skipped as `weak_core_match` or `technology_mismatch`;
  - the criteria differ from 70 with empty lists.

  The server computes it from counts, so the 500-row list limit cannot affect it. The link target is `/settings#job-criteria`.
- `matchResultSchema.thresholdPercent` keeps its shape. Its comment "there is no endpoint to change it" becomes "the threshold this decision used".

New endpoint, per the error table in EPIC-0001 `api-contract.md`:
- `GET` → `200 JobCriteriaResponse`.
- `PUT` → `200 JobCriteriaResponse` after commit.
- `400 bad_request`, with `fieldErrors` when validation can name a field.
- `401 unauthenticated` / `session_expired`.
- `403 csrf_invalid` (PUT).
- `500 internal_error`: re-decision failure or lock timeout. Rolled back, so old criteria and old statuses stay (AC 1.3).
- Both methods send `cache-control: no-store`.

#### Storage: migration `0011-job-criteria`

The migration is one Kysely file in pure SQL with no imports from app code, added to `migrations/index.ts`. Kysely runs each migration in a transaction when the dialect supports transactional DDL (`migrator.js:442`), and Postgres does. The migration and its re-decision therefore succeed or fail together (AC 7.4).

1. Create the criteria table:
   ```sql
   create table job_criteria (
     singleton boolean primary key default true check (singleton),
     min_core_match_percent smallint not null check (min_core_match_percent between 1 and 100),
     frameworks text[] not null default '{}' check (cardinality(frameworks) <= 20),
     technologies text[] not null default '{}' check (cardinality(technologies) <= 20),
     version integer not null default 1 check (version >= 1),
     updated_at timestamptz not null default now()
   )
   ```
2. Insert the row with `coalesce((select least(100, greatest(1, round(match_threshold * 100)))::int from evaluation_setting), 70)`. Postgres `round(numeric)` rounds half away from zero, which is half up for the positive values, and negatives clamp to 1. With no stored row the value is 70 (AC 7.1, 7.4).
3. `alter table job_posting add column technologies jsonb check (technologies is null or jsonb_typeof(technologies) = 'array')`. Existing rows stay null, which means "not checked" (AC 4.5).
4. `alter table match_evidence add column criteria_version integer not null default 0 check (criteria_version >= 0), add column criteria_technologies text[] not null default '{}'` (r1: the default lets the previous image's evaluator insert after a rollback).
5. Re-decide. The lists are empty, so only step 4 can change anything. It applies to postings that are `ranked`, or skipped as `weak_core_match`, and that have evidence. Strong means `covered_count*100 >= percent*total_count`. Update `job_posting.status/skip_reason` and `match_evidence.verdict/weak_reason` together, which keeps the `match_evidence_verdict_reason` check true. Count the changed rows with `returning`.
6. Stamp every `match_evidence` row with `criteria_version = 1`, and stamp `threshold = percent/100.0` on rows for `ranked` and `skipped` postings.
7. `comment on column evaluation_setting.match_threshold is 'Superseded by job_criteria (EPIC-0004). Read by no code.'`
8. Print one JSON line to stdout: `{"migration":"0011-job-criteria","storedThreshold":<text|null>,"minCoreMatchPercent":N,"changedPostings":K}`. This is "the migration log". It shows in `docker compose logs migrate`, and tests capture it by spying on `process.stdout.write`.

The 0004 column is `numeric(4,3)` with `check (match_threshold > 0 and match_threshold <= 1)`, so production can never hold the Gherkin values `0.7049`, `0.000`, `-0.100` or `1.250`. The test migrates to 0010, drops the check and widens the column to plain `numeric`, writes the value, and then migrates to latest. The "no stored value" case deletes the row first.

#### Technology extraction (`posting-extraction.ts`, new `technology-extraction.ts`)

- Schema: `technologies: z.array(technologyItem.catch(null)).optional().catch(undefined)`, where `technologyItem = z.object({ name: z.string(), quote: z.string() })`.
  - Verified on zod 4.6.7: a missing field, or a non-array such as `null`, a string or an object, parses to `undefined` without failing the object (AC 4.8). A malformed item becomes `null` and is dropped individually (AC 4.9). The input JSON Schema still describes an array of `{name, quote}`.
  - The schema gets no `.max()`, so limits can never fail the evaluation.
  - The backend engineer snapshots the JSON Schema that `MastraModelClient` sends, because items carry `default: null`. 📌 Confirm the provider accepts that.
- Prompt: one added instruction. "List the frameworks, languages, platforms and tools the posting names, each with the name as written and a verbatim quote." The prompt says nothing about the Candidate (AC 4.3).
- `POSTING_EXTRACTION_MAX_OUTPUT_TOKENS` rises from 2,500 to 4,000, so a 40-item answer cannot truncate the whole evaluation into `invalid_output`. Only the reservation grows; settled cost follows actual usage.
- `verifyTechnologies(raw, postingText)` returns `null` for `undefined`. Otherwise it walks the items in model order and drops an item if any of these is true:
  - it is not `{name: string, quote: string}`;
  - the trimmed name is empty or longer than 60 characters;
  - `normaliseForQuote(quote)` is not a substring of `normaliseForQuote(postingText)`, the same check other quotes use;
  - the name fails the name-in-quote check below.

  It keeps the first 40 that pass and discards the rest. An empty result is `[]`.
- Name-in-quote check (AC 4.2):
  1. Split the quote on whitespace and `, ; : ( ) [ ] { } ! ? " ' |`. Also offer each `/`-separated part, so "React/Redux" yields React.
  2. Form n-grams of 1 to 4 tokens.
  3. Mask any span that matches a longer multi-word alias-table name, so "React Native" never yields "React".
  4. The name passes when `normaliseTechnologyName(name)` equals the normalised form of a remaining n-gram.

  This meets every row of the AC 4.2 outline: Preact/React, AngularJS/Angular, JavaScript/Java, Heroku/AWS, React Native/React, and modern/TypeScript.
- `job_posting.technologies` is written in the verdict transaction. A re-evaluation (AC 4.6) overwrites it. Postings with no text never reach the evaluator (AC 4.7).

#### Alias table and normaliser

`normaliseTechnologyName(raw)`:
1. NFKC, trim, `toLowerCase()`.
2. Strip spaces, `.`, `-` and `_`, keeping `#` and `+`.
3. Map through `TECHNOLOGY_ALIASES`, which is keyed by stripped form.

Looking up after stripping gives the PRD's result for every PRD pair, and also catches "Next JS" and "Tailwind  CSS".

| Canonical form | Aliases |
|---|---|
| `react` | reactjs |
| `vue` | vuejs |
| `nextjs` | next |
| `nuxt` | nuxtjs |
| `nodejs` | node |
| `express` | expressjs |
| `typescript` | ts |
| `javascript` | js, ecmascript |
| `go` | golang |
| `postgresql` | postgres |
| `kubernetes` | k8s |
| `tailwind` | tailwindcss |
| `reactnative` | rn |
| `graphql` | gql |
| `aws` | amazonwebservices |
| `gcp` | googlecloud, googlecloudplatform |

`angular` and `angularjs` stay distinct. `criteria_technologies` stores these canonical strings, which match the Gherkin's "react", "nextjs", "typescript", "vue" and "go". A match is equality of canonical forms; substrings never match.

#### Decision function and ordering

- `rules/match.ts`: `evaluateMatch(input, approvedFactIds)` keeps the fact-ID filter and returns items, counts and `unmetMandatory` without a threshold. Delete `DEFAULT_MATCH_THRESHOLD` (AC 2.4: no backend default).
- `posting-verdict.ts` → `assessPosting(input)`. It returns eligibility, the decision, the match counts and items, the role family, and `base`. `base` is one of: excluded `violated_rule`, skipped `uncovered_mandatory_prerequisite`, skipped `no_core_responsibilities`, or `"criteria"`. These are steps 1 to 3 of AC 5.1, unchanged. No criteria input exists here.
- New `rules/job-criteria.ts` → `decideJobCriteria({coveredCount, totalCount, technologyNames: string[] | null}, {minCoreMatchPercent, entries: ReadonlySet<string>})`.
  - Step 4: if `covered*100 < percent*total`, the posting is skipped `weak_core_match`, with Match verdict `weak` and `coverage_below_threshold`. Integer maths keeps the comparison exact (AC 2.5).
  - Step 5: if `entries.size > 0`, `technologyNames !== null`, and no normalised name is in `entries`, the posting is skipped `technology_mismatch`. The Match verdict stays `strong`, because Match is coverage only.
  - Otherwise the posting is ranked. Only the first failing reason is stored.
- `decidePosting(input, criteria)` remains as their composition for unit tests. The evaluator calls the two halves on either side of the lock. The save path calls only `decideJobCriteria`, so one function owns steps 4 and 5.

#### Evaluator flow (AC 5.6, 5.10)

Everything up to the model call is unchanged. Afterwards:
1. Verify the extraction and the technologies, then run `assessPosting`. None of this reads criteria.
2. `repository.recordEvaluation(id, assessed, technologies)` opens a transaction and runs `select … from job_criteria for share`. If `base = "criteria"`, it runs `decideJobCriteria`.
3. In that transaction it writes:
   - `eligibility_result`;
   - `match_evidence`: verdict, weak_reason, counts, items, `threshold = percent/100`, `criteria_version`, `criteria_technologies`;
   - `job_posting`: status, reason, detail, role family, technologies, `evaluated_at`.

Every path uses this one method: discovery (`worker/discovery-jobs.ts`), pasted links (`DiscoveryService.pasteLink`, which also runs during a global pause), waiting postings after a cost pause, and re-checks. `readSettings()` drops `matchThreshold` and returns the hours only.

The r1 scenarios at `criteria-decision.feature` lines 353 to 405 (threshold 80, version 5, one model call) follow directly from this flow.

#### Save and re-decision (`JobCriteriaService.save`)

One transaction with `set local lock_timeout = '3s'` and `set local statement_timeout = '10s'`:

1. `select … from job_criteria for update`.
2. `update job_criteria set …, version = version + 1, updated_at = now() returning *`. Lists are stored trimmed, in the order sent.
3. `entries` = the canonical forms of both lists.
4. Read:
   ```sql
   select p.id, p.status, p.skip_reason, m.covered_count, m.total_count, m.verdict,
          jsonb_path_query_array(p.technologies, '$[*].name') as names,
          p.technologies is null as unchecked
   from job_posting p join match_evidence m on m.job_posting_id = p.id
   where p.status in ('ranked','skipped')
   ```
   It reads names only, never quotes or posting text.
5. In code, re-decide only the rows that are `ranked`, or skipped as `weak_core_match` or `technology_mismatch` (AC 5.4). Keep the rows whose status, reason or Match verdict changed.
6. `update job_posting p set status, skip_reason, skip_detail = null from unnest($ids::uuid[], $statuses::text[], $reasons::text[]) …` for the changed rows only.
7. `update match_evidence … from unnest(…)` for the changed verdict and weak_reason.
8. One set-based stamp: `update match_evidence set threshold = $p/100.0, criteria_version = $v, criteria_technologies = $entries where job_posting_id in (select id from job_posting where status in ('ranked','skipped'))`. Postings skipped for other reasons get the stamp too, so the @manual invariant holds: "every ranked and skipped posting's stored decision records the current criteria version".
9. Commit and return the response.

Excluded, `checking`, `waiting_to_be_checked` and `evaluation_failed` postings are never touched. A `checking` posting is covered by the evaluator's locked read. An Application is never written (AC 5.8). `submission.service.ts:160` already drops a queued automatic Application whose posting is no longer `ranked`. Documents (`documents.service.ts:80`) and samples (`sample.repository.ts:73-76`) already gate on `status = 'ranked'` and `verdict = 'strong'`. A `technology_mismatch` posting is therefore excluded by its status, even though its verdict stays strong.

The save needs no AI call, no fetch and no ledger write. The controller depends on no `ModelGateway` or `SpendLedger`, and an integration test asserts `ai_call` and spend rows are unchanged (AC 5.3).

#### Read path (`DiscoveryService.summaries` / `posting`)

- One `readCriteria()` per request, without a lock.
- `findMatchCounts` adds `threshold`, giving `thresholdPercent = round(threshold*100)`.
- `technologiesNotChecked` is computed per row from `job_posting.technologies is null`; the column is selected as `technologies is null`, so the list never carries the jsonb.
- The detail reads the full `technologies` array and sets `inCriteria = entries.has(normalise(name))`.
- `criteriaEmptyState` comes from one extra `count(*) filter (…)` query.
- A new `TAB_STATUSES` entry is not needed. Skipped is still `['excluded','skipped']`.

#### Web (FSD)

- Entity: `entities/candidate-settings` gains `api/job-criteria-repository.ts` (`fetchJobCriteria`, `saveJobCriteria(body, csrfToken)` through `apiRequest`) and `model/job-criteria-query.ts`.
- Feature: new `features/edit-job-criteria`, with the form, the client validation (shared contract schema plus the AC 2.2 trim rule), the duplicate check through `normaliseTechnologyName`, and `useSaveJobCriteria`. On success the hook calls `setQueryData`, shows the toast "Saved." and invalidates `jobPostingsQueryKey`. On error it maps `fieldErrors` to fields and keeps the input (AC 1.3).
- Page: `pages/settings/ui/settings-page.tsx` renders `JobCriteriaForm` with `id="job-criteria"` between `WorkAuthorizationForm` and `ContactDetailsForm` (AC 1.1) and adds its query to the loading and error gates. Contact and cost keep their anchors.
- `entities/job-posting/model/copy.ts`: the `weak_core_match` line becomes the AC 2.6 template (copy from the Copywriter). Add `technology_mismatch`. "Technologies not checked", "In your criteria", "Technologies mentioned" and the AC 6.3 empty state come from the copy deck.
- The Postings page adds no controls (AC 6.1). It reads `criteriaEmptyState`.

#### Notification

`notification-sender.ts` `SKIP_LABEL` adds `technology_mismatch: () => "doesn't mention your frameworks or technologies"`. The final wording follows the copy deck under AC 5.2 and 5.9. `weak_core_match` keeps "weak core Match". The summary query (`notification.repository.ts:202`) already selects every skipped row.

#### Observability

- Save: one `info` log line `job_criteria.saved` with `version`, `minCoreMatchPercent`, the list sizes, `considered`, `changed`, `changedToRanked`, `changedToSkipped` and `durationMs`. Entries are not logged; they are harmless but stay out of logs by habit. Over 2 s, also log a `warn` with the same fields.
- A failure logs `job_criteria.save_failed` with an error class only (`ApiExceptionFilter` already logs 500s by name).
- Evaluator: the existing per-posting log adds `criteriaVersion` and `technologies: null|count`. A per-run counter, `technologyItemsDropped`, sits beside `droppedQuoteCount`. It feeds the Open question 3 recall and precision review.
- Migration: the JSON line in step 8.
- Cost: `ai_call` already records input and output tokens per `job_posting_evaluation` call. The before-merge measurement compares mean output tokens on 20 real postings against the last 30 days of `ai_call` rows for that purpose (PRD risk 1).

### Data flow

**1. Candidate saves Job criteria.**
1. The browser sends a PUT with the CSRF token.
2. The global guard checks session and CSRF.
3. `parseRequest` runs with field mapping. A 400 leaves nothing written and nothing re-decided (AC 3.7).
4. The transaction runs: lock the criteria row, update it and increment `version`, read about 5,000 (id, status, reason, counts, names) rows, run `decideJobCriteria` in memory, run 0 to 2 `unnest` updates for changed rows, run one stamp update, commit.
5. The api returns `200 {minCoreMatchPercent, frameworks, technologies, version}`.
6. The web shows "Saved." and invalidates the posting queries.

The next Postings load reads new statuses, `thresholdPercent` from the stamp, and `criteriaEmptyState`.

**2. A new posting is evaluated (discovery, pasted link, re-check).**
1. pg-boss `evaluate.posting` runs, or `pasteLink` starts the evaluation in-process.
2. `moveToChecking` claims the posting.
3. The evaluator reads the approved Career Profile.
4. One `ModelGateway` call returns the extraction plus `technologies`.
5. Quotes, fact IDs and technology names are verified. `assessPosting` runs, with no criteria.
6. In the transaction, the `job_criteria` row is locked `FOR SHARE`. Then `decideJobCriteria` runs and the transaction writes `eligibility_result`, `match_evidence` (with the stamp) and `job_posting` (status and `technologies`).

If a save holds `FOR UPDATE`, the evaluator waits milliseconds and then reads the saved criteria. If the evaluator commits first, the save's read in step 4 sees its row and re-decides it.

**3. Deploy (migration 0011).**
1. The `migrate` service runs 0011 in one transaction: create and seed `job_criteria` from `evaluation_setting`, add columns, re-decide step 4 (a no-op for 0.700), stamp, and log the JSON line.
2. Api and worker start on code that no longer types `match_threshold`.

On 0.700 every status and reason is unchanged. The test over a production snapshot proves it (AC 7.1).

### Scalability and constraints

- Re-decision budget at 5,000 postings:
  - The read is a join on two primary keys over at most 5,000 rows, plus a jsonb path over at most 40 names each. Expect about 10 to 30 ms and well under 1 MB.
  - JS decision: under 5 ms.
  - Writes: one `unnest` update for changed rows and one stamp update of at most 5,000 `match_evidence` rows, about 50 to 200 ms on the VPS disk.
  - End to end, under 0.5 s p95, a 10× margin on the 5 s goal.
  - The int test seeds 5,000 postings and asserts under 5 s against Testcontainers. A second test seeds 5,000 and checks a sample of statuses.
- First bottleneck: the stamp update writes every ranked or skipped `match_evidence` row on every save, so WAL and table bloat grow with saves × postings. This is fine for one Candidate saving a few times a day. At 50,000 postings or frequent saves, stamp only changed rows and store "decided under version N" as a per-posting watermark compared with `job_criteria.version` on read.
- Lock contention: the evaluator's `FOR SHARE` waits at most one save transaction, under 0.5 s. Saves wait on evaluator commits of a few milliseconds. `lock_timeout = 3s` bounds the worst case. A timeout returns a 500 and the Candidate retries.
- 10× Candidates is EPIC-0002's problem. The singleton row becomes a per-Candidate `job_preferences` row, re-decision scopes to `candidate_posting where candidate_id = $1`, and the lock becomes per Candidate. Nothing here blocks that.
- Cost: the output grows by about 300 to 600 tokens per posting, about 1,500 at the cap. **Estimate unavailable**: the PRD and repository give no per-token price for the configured model and no posting volume, so no USD range is stated. The +15% bar is measured before merge from `ai_call` usage, not from this document. The save path itself costs nothing.

### Rollback (r1)

Supported procedure, verified by DevOps on `postgres:17-alpine` and covered by `apps/api/test/job-criteria-migration.int-spec.ts` "rollback to the previous image after 0011". Run as the owner role with api and worker stopped:

```
docker compose stop api worker
docker compose exec postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 -c \
  "delete from kysely_migration where name = '0011-job-criteria';"
# retag/check out the previous image
docker compose up -d
```

r1 removed the need for DevOps' earlier `alter column criteria_version drop not null` step: the column defaults to 0. Left behind and ignored by old code: `job_criteria`, `job_posting.technologies`, and both stamp columns. While rolled back, the old code applies `evaluation_setting.match_threshold` (unchanged by 0011), not saved criteria. Postings it evaluates get `criteria_version = 0`.

Roll forward. Do **not** rerun 0011 (`create table job_criteria` would fail). Restore the marker, then start the new image:

```
docker compose exec postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 -c \
  "insert into kysely_migration (name, timestamp) values ('0011-job-criteria', now()::text);"
docker compose up -d --build     # migrate prints "No pending migrations"
```

Then save the current Job criteria once. The save re-decides and restamps every ranked or skipped posting, including those decided during the rollback with version 0.

Why a pure image rollback cannot work: Kysely's migrator refuses any executed migration missing from its list, with no opt-out. A tolerant migrator could only help images built after the change, never the image you are rolling back to. 📌 POST-LAUNCH (optional): wrap `migrateToLatest` to treat executed-but-unknown migrations as "newer image ran" for future rollbacks. That needs its own decision.

### Hard-to-reverse decisions

1. **`technologies` null vs `[]` on `job_posting`.** Every reader and the AC 4.5 rule depend on it, and EPIC-0002's shared-facts table inherits it. It is the only way to tell "not checked" from "checked, none".
2. **Canonical forms in `TECHNOLOGY_ALIASES`, stored in `match_evidence.criteria_technologies`.** Renaming a canonical form later changes historical stamps. Keep canonical forms as the stripped first PRD name, and treat additions as the only routine change.
3. **`fieldErrors` on the shared error envelope.** It is a public contract change, additive and optional. It is general enough for EPIC-0002 forms, so it is the right place.
4. **Synchronous re-decision in the request.** Moving to a job later changes the observable rule in AC 5.5. It is chosen because the PRD's success semantics require it and the measured cost is small.
5. **Keeping `evaluation_setting.match_threshold` for one release.** It is cheap now and keeps the previous image's reads meaningful after the manual rollback step (r1). The drop is 📌 POST-LAUNCH, together with EPIC-0002 B, which already rewrites `evaluation_setting`.

### What this design defers

- 📌 POST-LAUNCH: dropping `evaluation_setting.match_threshold`, together with EPIC-0002 slice B.
- Technology backfill for older postings, criteria preview (dry run), suggested technologies, exclusion lists, and Match % on rows (PRD Future backlog).
- Per-Candidate criteria, `baseVersion` / `preferences_stale`, and moving the endpoint to `/me/preferences` (EPIC-0002 B). These fields map one to one: `min_core_match_percent`, `frameworks`, `technologies`, `version`. `criteria_version` becomes `preferences_version`.
- Stamp-only-changed-rows optimisation (see Scalability).
- Alias table editing by the Candidate. It changes only through code (PRD assumption).

### Impact on existing tests, fakes and documents

These tests and fixtures must change because the behaviour they pin is superseded. They are not regressions to work around.

| File | Change |
|---|---|
| `apps/api/test/discovery.int-spec.ts:444` "tabs filter by status …; **the threshold has no endpoint**" | Rename and drop the claim. Keep the tab checks. The `matchThreshold: 0.1` → 400 on `/v1/eligibility-settings` still holds (strict schema). Move the "no endpoint" meaning to the new job-criteria tests |
| `discovery.int-spec.ts:338` "**the threshold is a backend setting**: 60% in the table makes 6 of 10 strong" | Replace with: save `minCoreMatchPercent: 60` through the endpoint, then 6 of 10 is strong and `thresholdPercent` is 60. Add the AC 7.2 sad test: writing `evaluation_setting.match_threshold = 0.500` in raw SQL changes nothing |
| `discovery.int-spec.ts:101` (beforeEach resets `match_threshold`) and `:334-335` (asserts `"0.700"`) | Reset and assert `job_criteria` (70, `{}`, `{}`) instead. `evaluation_setting` resets only the hours |
| `apps/api/test/discovery-schema.int-spec.ts:69-70` | `match_threshold` is no longer in the Kysely type. Assert the `job_criteria` seed and the new columns. Read the old column, if at all, in raw SQL |
| `apps/api/test/database.int-spec.ts:111`, `slice1-upgrade.int-spec.ts:74` | Append `"0011-job-criteria"` to the expected migration lists |
| `apps/api/test/submission.int-spec.ts:1254`, `notifications.int-spec.ts` posting seeds | `match_evidence` inserts must supply `criteria_version` (not null) |
| `apps/api/src/discovery/rules/match.spec.ts`, `posting-verdict.spec.ts` | `evaluateMatch` loses its threshold. The threshold cases move to a new `rules/job-criteria.spec.ts`. `posting-verdict.spec.ts` passes criteria |
| `apps/api/test/api-contract-doc.spec.ts` | No code change; it still passes because no `ApiErrorCode` is added. `api-contract.md` must still document `fieldErrors` and the endpoint |
| `packages/contracts/src/schemas.spec.ts` (envelope rejects extra fields) | Add `fieldErrors` acceptance cases. Keep rejecting unknown keys |
| `apps/web/src/shared/testing/discovery-api.ts` (MSW fake: `match` lacks `thresholdPercent`, no `technologiesNotChecked` / `technologies` / `criteriaEmptyState`) | Add the fields to the fixtures. Fixtures parse against the strict schemas, so they fail until updated |
| `apps/web/src/shared/testing/career-setup-api.ts` | Add `GET`/`PUT JOB_CRITERIA_PATH` handlers with state (default 70, empty lists, version 1) and `fieldErrors` responses. `server.listen({ onUnhandledFrame: "error" })` makes Settings tests fail until this exists |
| `apps/web/src/shared/testing/contract-handlers.ts` `apiErrorResponse` | Optional `fieldErrors` argument |
| `apps/web/src/app/__tests__/job-postings.test.tsx:47,119`, `posting-detail.test.tsx:108-124`, `application-detail.test.tsx:358-361` | The C-SKIP-4 text "Skipped: core Match isn't strong enough." for `weak_core_match` becomes the AC 2.6 line (copy deck). It stays for `no_core_responsibilities` |
| `apps/web/src/app/__tests__/route-skeleton.test.tsx`, `contact-details.test.tsx`, `cost-and-pause.test.tsx` (Settings renders) | Settings now also waits for the job-criteria query; handlers needed |
| `apps/api/src/db/migrations/0004-discovery.ts:20` comment "The Match threshold has no endpoint" | Do not edit; migrations are history. The 0011 column comment supersedes it |
| EPIC-0001 `api-contract.md` | v1.12.0 changelog row, endpoint section, `fieldErrors`, `technology_mismatch`, summary and detail fields. Remove "Read-only: there is no endpoint to change it" from `thresholdPercent` |
| EPIC-0001 `gherkin/match-and-ranking.feature` | Supersessions as listed in the PRD (header r5, lines ~159, ~167, ~173). That edit is owned by the Gherkin writer and orchestrator |

### Risks

- **Provider schema handling of `.catch()`.** If Anthropic structured output refuses `default: null` on array items, the fallback is `technologies: z.unknown().optional()` with item parsing done entirely in `verifyTechnologies`. AC 4.8 and 4.9 behaviour is the same either way. The schema-snapshot test decides.
- **Name-in-quote check precision vs recall.** A strict n-gram check drops a correct name phrased oddly ("ReactJS-based"). Tokens split on `-` only through normalisation, so `reactjsbased` does not match. This is accepted. It produces "Technologies mentioned" omissions and possible `technology_mismatch` skips, visible in Skipped (PRD risk 2). The Open question 3 sample measures it.
- **Lock waits in the worker.** `statement_timeout` bounds a stuck save transaction. The evaluator's verdict transaction uses `lock_timeout = 5s`. On a timeout it retries the transaction once in-process; the model result is already in memory, so the retry costs nothing. Only a second failure falls into the existing catch (`evaluation_failed`, `provider_error`), and that would need a paid re-evaluation. Given save durations under 0.5 s, it should never happen.
- **Rollback to the previous image after a save.** The old code reads `match_threshold` (still 0.700), not the Candidate's value, until the new image returns. This is acceptable for an emergency rollback. r1: a rollback is the manual procedure in "Rollback", not an image swap alone.
- **Stale `match_evidence.verdict` semantics.** A `technology_mismatch` posting has verdict `strong`. Any code gating only on `verdict = 'strong'` without `status = 'ranked'` would leak it. Every current gate checks both (`sample.repository.ts:73-76`, `documents.service.ts:80`, `submission.service.ts:160`). The security reviewer should re-check this.
- **Daily summary timing.** Re-decided postings keep their old `evaluated_at`, so a save does not put them in today's summary. AC 5.9 lists skips "alongside other skip reasons", and the summary already keys on `coalesce(evaluated_at, discovered_at)`. Re-decision does not touch `evaluated_at`, so no posting moves days by accident.

### Blockers

- No blocker on criteria timing. The r1 `criteria-decision.feature` no longer has the pre-r1 "criteria stored when it starts" scenario, so it agrees with AC 5.6 and 5.10 and with this design.
- BLOCKER[gherkin] (small, non-structural): `migration-and-compatibility.feature` scenario "The old backend setting no longer moves the Match line" and "No code path reads evaluation_setting.match_threshold" carry notes that wait on this document. Decision: the column is **kept but read by no code except migration 0011**. The first scenario stands as written (a raw write of 0.500 changes nothing). The second becomes "only migration 0011 reads it". Retag accordingly.

No blocker on the PRD. Open questions 1, 2 and 4 are answered here. Open question 3 (quality bar) and 5 (label placement) belong to QA and the Designer.

### TL;DR for downstream agents

A new singleton `job_criteria` table (`min_core_match_percent` 1..100, `frameworks`/`technologies` text[] ≤20, `version`) replaces `evaluation_setting.match_threshold`. Migration 0011 seeds it from the old value, rounded half up and clamped, or 70. The old column stays in the database but leaves the Kysely type, so no code can read it.

Endpoints are `GET`/`PUT /v1/candidate-settings/job-criteria`, with CSRF on PUT and no `baseVersion`, so the last save wins. The response carries a read-only `version`. Validation errors are `400 bad_request` with a new optional `fieldErrors: [{field, position, problem}]`. No new error code.

The model call adds a tolerant `technologies` array, verified by quote and name and stored on `job_posting.technologies`, where `null` means not checked and `[]` means none. One alias table and normaliser live in `packages/contracts/src/technology-names.ts`. AC 5.1 steps 4 and 5 are the pure `decideJobCriteria`, used by both the evaluator and the save.

- **Engineer:** the evaluator reads criteria `FOR SHARE` inside the verdict transaction, after the model call. The save takes `FOR UPDATE` and re-decides ranked, `weak_core_match` and `technology_mismatch` rows in the same transaction, then stamps `threshold`, `criteria_version` and `criteria_technologies` on every ranked or skipped `match_evidence` row. That pair of locks is the whole AC 5.10 mechanism.
- **DevOps:** 0011 runs re-decision inside the migration transaction and prints one JSON log line. r1: a pure image rollback is **not** supported; run the SQL step in "Rollback" first. Old-image writes then succeed because `criteria_version` defaults to 0.
- **Security:** a `technology_mismatch` posting keeps Match verdict `strong`. Every Application, document and sample gate must keep checking `status = 'ranked'`, not the verdict alone.
