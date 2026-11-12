# EPIC-0009 Blocked claim detail: architecture, revision 1

Inputs: `prd.md`, `run-brief.md`, `architecture.md` (round 0), `design-spec.md`, and the code in the
worktree `job-assistant-worktrees/epic-0009-blocked-claim` at **`origin/main` `3d36603b`**. Every file
path and line number below was read there on 2026-11-10. No product code, test, migration or
contract was changed, and no test suite was run.

### Revision 1

| # | Change from round 0 | Why |
|---|---|---|
| R1-1 | Baseline is the worktree at `3d36603b`. The run brief's base (`feat/apply-anyway` `1df47755`) and its line numbers are retired, and the code-facts table is rebuilt. Round 0's `BLOCKER[orchestrator]` (stale shared checkout) is closed. | The owner moved the run onto a worktree from `origin/main`. |
| R1-2 | **The Generate-again defect is fixed in scope.** `startGenerating` clears `blocked_document`, `blocked_claim` and the three new columns in its one UPDATE. The constraint is not relaxed. Round 0's `BLOCKER[backend]` ("verify first, owner must approve") is closed: the defect is confirmed from the code and the owner has approved the fix. | Owner approval. `application_blocked_pair` makes today's `documents_blocked → generating` UPDATE fail. |
| R1-3 | The failure-kind vocabulary grows from round 0's 7 values to **10**. The new `unsourced_quote`, `goal_completion` and `role_overstated` are split out of `unsupported_terms`, and round 0's `meaning_unconfirmed` is renamed `not_confirmed`. | For those three paths the `unsupported_terms` message ("words the cited facts don't support") can be false. See Decision 2. |
| R1-4 | Round 0 said "`unsupported_claim` covers ten hard-fail codes". It covers **nine**. The tenth `HardFailCode`, `names_target`, only goes with `reason: "names_target"`. | Code fact correction (`document-claims.ts:15-25`, `:450`). |
| R1-5 | New constraint `application_blocked_claim_cause_blocked`: a stored kind needs `blocked_document`, and through `application_blocked_pair` that means `state = 'documents_blocked'`. AC 8.2 is now enforced by the database, not only by a read rule. | It makes a stale kind impossible on every exit path, including an old image during a rollback. |
| R1-6 | **Rollback is image-only.** Round 0's "run 0039 `down` before the old image" is withdrawn. | Production migrations are never rolled down (`docs/ops/deploy.md` "Rolling back"; 0035 and 0038 say `down` is development only). R1-5 makes image-only rollback safe. |
| R1-7 | The api **omits** the three keys when they are null, instead of always sending them. The deploy order is still web first. | An older web tab that is still open then breaks only on Applications blocked after the deploy, not on every response. |
| R1-8 | Per-term length cap: a term longer than 120 is left out **and not counted** (the AC 1.4 rule). Round 0 counted it in the overflow. The count cap of 20 still feeds the overflow count (AC 1.6). | Only `unsourced_quote` can return a long value, which is then a whole sentence the alert already shows in full. Counting it would show "1 more term" for something that is not a term. |
| R1-9 | The contract fields also reach `submissionListRowSchema`, the submission detail (`submission.ts:208`, `:227`) and `createApplicationResponseSchema`, not only detail and list items. | Each embeds `applicationSummarySchema`. The deploy order has to protect all of them. |
| R1-10 | Round 0's per-code test table is replaced by a **path census**: one case per `ok:false` return path (15), not per code. | Two paths share `hardFail: undefined`, and `no_fact` can reach the scope-verb path. A per-code table misses both. |

### Code facts on this base

| Fact | Where (`3d36603b`) | Correction against round 0, the PRD or the run brief |
|---|---|---|
| `validateDocument(content, facts, target = null, contact = null, meaningChecked = new Set(), posting: PostingGuard \| null = null, wording: FactWording = null): DocumentValidation`. It makes one `directionAllowance()` per pass and returns the **first** failing `checkLine` result in `kindedLines` order (resume: summary, experience heading then its bullets, skills, education; letter: paragraphs). | `apps/api/src/documents/document-claims.ts:233-249` | Run brief: the signature had three parameters. It now has seven. |
| Failure shape: `{ ok: false; reason: ClaimFailureReason; claim: string; unsupported: string[]; hardFail?: HardFailCode }`. `claim` is always `line.text`, the raw paragraph: never the direction-stripped `checked` text. | `:27-38`, `:448-509`, `unsupportedClaim` `:530-534` | Round 0 is right. The run brief listed no `hardFail`. |
| `ClaimFailureReason`: `unsupported_claim`, `unknown_fact`, `no_fact`, `contact_detail`, `names_target` (5). | `:9` | Unchanged. |
| `HardFailCode` (10): `borrowed_name`, `gap`, `role_noun`, `support_inflation`, `completion_word`, `posting_term`, `number`, `claim_word`, `names_target`, `unsourced_quote`. **Nine** of them go with `unsupported_claim`. `names_target` goes only with `reason: "names_target"`. | `:15-25` | **Round 0 said ten codes under `unsupported_claim`.** That was wrong; it is nine. |
| `hardFail` is absent on 5 paths: `contact_detail`, `unknown_fact`, `no_fact`, and two `unsupported_claim` paths. One is the unjudged reword with `unsupported: []` (`:504`). The other is the unconfirmed scope verb with `unsupported` = the scope verbs (`:506`, `scope.length > 0`). | `:448-449`, `:504`, `:506`, `:508` | Round 0 is right. The PRD's six kinds did not cover these. |
| Number order (CR4-01) returns `unsupported: numbersIn(checked)`, i.e. **every** number of the direction-stripped text, with `hardFail: "number"`. It does not return only the out-of-order numbers. | `:506`, `numbersFromOneFact` `:710-717` | **Run brief wrong:** it said "the out-of-order numbers". The PRD assumption ("all of the paragraph's numbers") is right. |
| Check order in `checkLine`: contact detail → unknown fact → names target → unsourced quotation (not for headings or education) → direction span strip → completion word (direction paragraphs only) → with a posting guard: gap, role noun, borrowed name, posting terms → support inflation → claim words (`factClaimsMissing`). Then: no claim words → scope verbs or numbers; claim words → `no_fact` (no cited fact) or `claim_word`. | `:437-510` | **PRD AC 7.2's order (five steps) is stale.** The order above is the one AC 7.2 must freeze. |
| Meaning check: before validation, lines for which `needsMeaningCheck` holds (fail only on lower-case wording, cite known facts, no contact, no target) go to the model judge in one call (`documents.service.ts:243-275`). A `supported: true` verdict puts `meaningKey(text, factIds)` into `meaningChecked`. In `checkLine` such a line (`alreadyJudged`) is only held to the hard lower-case list and skips the scope-verb test. Hard fails are never released. If the judge call fails and the letter blocks only on unjudged lines, the result is `markFailed("provider_error")`, **not** a block (R16, `documents.service.ts:433-435`). | `meaning-check.ts`, `line-text.ts:32`, `document-claims.ts:490-505` | New on this base. Not in the PRD. |
| Before validation, cover letters run `dropUnsupportedSentences` (`documents.service.ts:365`): a failing paragraph keeps only the sentences that pass. Resumes run `fallBackToFactWording`. **The owner's Reddit paragraph is therefore trimmed, not blocked, in a full generation on this base.** | `document-claims.ts:347-375`, `:261-314` | Round 0 is right. AC 1.5 must be tested at the `validateDocument` + `describeBlock` level. |
| The blocking call is `this.removeFiles(await this.repository.markBlocked(id, profile.version, kind, validation.claim, now()))`. Only `claim` is kept. `reason`, `unsupported` and `hardFail` are dropped. | `documents.service.ts:429-438` | Run brief cited `:215-220`. |
| `markBlocked(id, version, kind: DocumentKind, claim: string, at)`: inside `tenant.run`, it calls `lockLive` (FOR UPDATE, skips a deleted row), deletes `tailored_document` rows returning their storage names, then one UPDATE sets `state = 'documents_blocked'`, `career_profile_version`, `blocked_document`, `blocked_claim`, `failure = null`, `updated_at`. | `documents.repository.ts:415-433` | Run brief cited `:231`. |
| `recordDocuments`: in one transaction, `lockLive`, replace the documents, then an UPDATE sets `documents_ready` and `blocked_document = null`, `blocked_claim = null`, `failure = null`. | `documents.repository.ts:447-482` | New citation. |
| `startGenerating(id, at)`: one UPDATE `set { state: 'generating', failure: null, updated_at }` from `prepared`, `documents_ready`, **`documents_blocked`** or `documents_failed`, details present, no submission (or blocked for `ats_below_minimum`), and sample null or `awaiting_review`. **It does not clear `blocked_document`.** | `documents.repository.ts:348-363` | The defect. Confirmed by reading (R1-2). |
| `application_blocked_pair`: `CHECK ((state = 'documents_blocked') = (blocked_document is not null))`, unchanged since 0005. No later migration drops or alters it. So `startGenerating` on a `documents_blocked` row raises `23514`, the exception escapes `startGeneration` (`documents.service.ts:209`), and "Generate again" fails. No test covers it: `documents.int-spec.ts:812` regenerates from `documents_ready`, and `:961` starts from `prepared`. | `db/migrations/0005-applications-documents.ts:38`; `apps/api/test/documents.int-spec.ts` | Round 0 flagged it unverified. Now confirmed statically. |
| Details deletion: `deleteDetailsLocked(trx, candidateId, rows, now, by)` is shared by the manual delete and expiry. It refuses busy rows (`generating`, or a submission in flight), deletes the child tables, and sets `final_status`, `details_deleted_at`, `details_deleted_by`, and nulls `role_title`, **`blocked_claim`**, `blocked_detail`, `blocked_question`, `evidence_text`, `sample_reject_reason`, `declined_reason`, `failure` and the override columns. It leaves `state` and `blocked_document`, so a deleted blocked row stays `documents_blocked` and keeps the pair. | `records/details-deletion.ts:42-88` | New detail: `blocked_document` survives deletion. |
| Highest migration: **`0038-lead-pipeline`**. The registry is `migrationsFor` in `db/migrations/index.ts`. Markers are `SCHEMA_MARKERS` in `schema-markers.ts`, and boot refuses only on a **missing** marker (`database.module.ts:54`), so an older image boots on a newer schema. Number guard: `qa-migration-numbers.spec.ts:30-32` ("0001 to 0038"). D19: no number is reserved. | `db/migrations/` | Round 0 is right. |
| `application` columns (`db/schema.ts:413-473`): `candidate_id, id, job_posting_id, application_url, requisition_id, company, role_title, state, career_profile_version, blocked_document, blocked_claim, failure, created_at, updated_at`. From 0006: `submission_state, submission_kind, attempt_id, attempt_number, submit_clicked_at, submitted_local_day, confirmed_at, evidence_kind, evidence_text, captcha_after_submit, blocked_reason, blocked_sub_reason, blocked_detail, blocked_at, cover_letter_status, sample_state, sample_reject_reason, sample_counts, declined_reason, manual_completed_at, queued_for_local_day`. From 0007: `declined_at, marked_not_submitted_at, blocked_question`. From 0008: `same_company_approved_at`. From 0010: `details_deleted_at, final_status`. From 0016: `submitted_local_day_zone`. From 0015: `details_deleted_by`. From 0025: `candidate_override_at`. From 0026: `override_created_at, override_status, override_skip_reason, override_skip_detail, override_violated_rules text[]`. | `db/schema.ts` | `blocked_reason`, `blocked_sub_reason`, `blocked_detail`, `blocked_at` and `blocked_question` belong to the **submission** block. |
| `application` check constraints: `state` (5 values); `blocked_document in ('resume','cover_letter')`; `application_blocked_pair`; `submission_state`, `submission_kind`, `evidence_kind`, `blocked_sub_reason`, `cover_letter_status`, `sample_state` value checks (0006); `application_blocked_reason_check` (0006, rebuilt in 0030 with `ats_below_minimum`); `application_submitting_has_click`; `application_blocked_has_reason`; `application_deleted_has_final_status` (0010); `details_deleted_by` (0015); `override_status`, `application_override_decision_check` (0026), `application_override_decision_overridable` (0026, rebuilt in 0035). Uniqueness is on `(candidate_id, application_url, requisition_id)` (0016). | `db/migrations/0005`, `0006`, `0010`, `0015`, `0016`, `0026`, `0030`, `0035` | New. |
| RLS: `application` has FORCE row-level security with the `application_candidate` policy (0017, rebound to the transaction's Candidate in 0022). Grants are table-level and re-applied on every `migrate` (`migrate-and-grant.ts`). 0026 had to lift FORCE for a data statement. A DDL-only migration does not. | `0017`, `0022`, `0026:49` | Round 0 is right. |
| Contract: `applicationSummarySchema` is `.strict()` and has `blockedDocument: documentKindSchema.nullable()` and `blockedClaim: z.string().nullable()`. It is embedded, also strict, in `applicationDetailSchema`, `applicationListItemSchema` (`application-board.ts:19`), `createApplicationResponseSchema` (`documents.ts:161-166`), `submissionListRowSchema` (`submission.ts:208`) and `submission.ts:227`. The optional-field precedent is `expiresOn: z.iso.date().nullable().optional()` ("optional only so an older api's response still parses"). Latest contract version: **v1.29.0** (EPIC-0001 `api-contract.md` changelog). | `packages/contracts/src/documents.ts:78-134` | Round 0 listed only detail and list items (R1-9). |
| The api builds every summary in `summaryOf(row, …)` (`documents.service.ts:589-614`, 5 call sites). The web parses with the strict schemas (`application-repository.ts:31`, `:53`) and maps `blocked` only when `state === "documents_blocked" && blockedDocument` (`:96`). `DocumentBlockedAlert` renders the title, `applicationCopy.blocked.text(document)` and the claim as text nodes (`components/application-record/ui/document-blocked-alert.tsx:7-14`). "Generate again" is offered for `documents_blocked` (`application-detail-page.tsx:145`). | web | Run brief cited `application-repository.ts:71`. |
| Line length: every document line is `.max(600)` characters in the generation schema, with at most 8 fact IDs per line and 1 to 6 letter paragraphs. | `documents/document-generation.ts:33-45` | New. It bounds the term locator and the length of an `unsourced_quote` value. |
| Daily summary: the failures query selects only `role`, `company`, `state` and `override` for `documents_blocked` and `documents_failed` rows. | `notification/notification.repository.ts:299-310` | New columns are not read there. |

### Core technical problem

The validator reports *what* failed in its own internal vocabulary, in a form that cannot be shown.
`unsupported` holds claim-check values: lower-cased, accent-folded, "June" as `6`, "1.5m" as
`1500000`, "Co" as `company`, a gap keyword in ATS form, a quotation in NFC. And the *kind* of failure
is spread across `reason`, `hardFail` and whether `unsupported` is empty. Three of those internal
cases would make any "words the facts don't support" message false. The design has to get from
there to an owner-visible kind whose copy is **true for every return path**, and to each failing
term **exactly as written**. It must do so without changing one decision of the most
safety-critical function in the codebase. The second problem is plumbing with a sharp edge: the
"Generate again" path the alert sends the Candidate to has been broken since 0005 by a check
constraint, and this epic's new columns must leave that path through the same door.

### Architecture decision

**Existing modular monolith, `documents` module, with a pure describe-after-decide seam.**
`validateDocument` and `checkLine` are not edited, so `ok`, `reason`, `claim`, `unsupported` and
`hardFail` are identical by construction (AC 7.1 to 7.3), and so is `hardFailCounts`. A new pure
module, `documents/blocked-claim.ts`, *describes* a failure the validator has already returned: it
derives the kind and locates the terms. One new export in `claim-check.ts`, `writtenClaims`, reuses
the same tokeniser pass to report raw spans. The repository writes the description in the same
UPDATE as the paragraph, the database enforces that it can only sit on a blocked row, and the
existing summary mapper exposes it. Ruled out:

- **Adding the kind or term spans to `DocumentValidation`.** That is allowed by AC 7.1, but
  `checkLine` runs dozens of times per generation (trims, fallbacks, the meaning-check prefilter,
  hard-fail counts). It would put a presentation diff into five matchers (`gapKeywordIn`,
  `roleNounIn`, `borrowedNameIn`, `completionWordIn`, `unsourcedQuotationIn`) for one consumer.
- **Re-validating at read time.** The blocked content and fact IDs are deleted, so this is
  impossible, and it would let display code re-run a safety decision.

### System context diagram

```
 Candidate (browser, authenticated, strict zod parse of every Application response)
        │ GET /v1/applications/:id · GET /v1/applications · submission lists · POST create
        │ POST /v1/applications/:id/documents/generate   ("Generate again")
        ▼
 ┌──────────────────────────── apps/web ─────────────────────────────┐
 │ entities/application/api toApplication: kind narrowed by          │
 │   blockedClaimCauseSchema.safeParse; unknown → null (fallback)     │
 │ components/application-record DocumentBlockedAlert (C-DOC-3):      │
 │   reason by kind · term pills (text nodes in <bdi>) · overflow ·   │
 │   claim quote                                                      │
 └────────────────────────────────────────────────────────────────────┘
        │ same origin, session + CSRF guard (unchanged)
 ┌──────────────────────────── apps/api · documents ──────────────────┐
 │ DocumentsService.startGeneration ─► repository.startGenerating     │
 │      (one UPDATE: generating + clears blocked_* and new columns)   │
 │ DocumentsService.generate                                          │
 │   validateDocument ── DocumentValidation (UNCHANGED) ──┐           │
 │                                                        ▼           │
 │   blocked-claim.ts  describeBlock(failure)   [NEW, pure, total]    │
 │      ├─ blockedClaimKind(reason, hardFail)   10 kinds              │
 │      └─ locateTerms(claim, unsupported, kind)                      │
 │           └─ claim-check.writtenClaims(claim) [NEW export,         │
 │              same tokenise pass + raw spans]                       │
 │   repository.markBlocked(id, version, kind, block, at)             │
 │      one UPDATE: state, blocked_document, blocked_claim,           │
 │      blocked_claim_cause/terms/more_terms                          │
 │   repository.recordDocuments ─ clears all five                     │
 │   summaryOf ─ emits the three keys only when non-null              │
 │ records/details-deletion.deleteDetailsLocked ─ clears the three    │
 └──────────────────────────────────┬─────────────────────────────────┘
                                    ▼
 ┌──── Postgres · application (FORCE RLS application_candidate) ──────┐
 │ blocked_document, blocked_claim   (0005, pair constraint)           │
 │ blocked_claim_cause text · blocked_claim_terms text[] ·             │
 │ blocked_claim_more_terms integer          [NEW, 0039]               │
 │ cause ⇒ blocked_document ⇒ state = documents_blocked                │
 └─────────────────────────────────────────────────────────────────────┘
 Not connected by design: logger, notification/daily summary, email, worker, analytics.
```

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Data store | Three nullable columns on `application`, migration `0039-blocked-claim-cause` | They describe the row's current block and must change atomically with `blocked_claim` | **Hard** (data plus contract names) |
| Sync vs async | Synchronous, in the generation task, between `validateDocument` and `markBlocked` | Pure, linear in ≤600 characters, once per block. No queue, so no inconsistency window | Easy |
| Authentication | Unchanged: session + CSRF guard, FORCE RLS on `application` | Row policy and table grants cover added columns | Easy |
| Caching | None. Responses stay `no-store` | Model output about a Candidate | Easy |
| Deployment unit | Existing api image + web bundle, one migration | Two-person debuggability | Easy |
| D1 Term positions | `claim-check.writtenClaims` (same pass, raw spans) + `blocked-claim.locateTerms`. No validator edit | Positions come from the tokeniser that made the decision | Easy |
| D2 Failure kind | Derived from `(reason, hardFail)` by a total `switch` with `assertNever`. 10 kinds | Every return path maps to exactly one kind whose message is true | Medium (stored vocabulary) |
| D3 Storage | `blocked_claim_cause`, `blocked_claim_terms`, `blocked_claim_more_terms`; one UPDATE; DB-enforced coupling | AC 8.1, 8.2, 8.3 | **Hard** |
| D4 Generate again | Clear in `startGenerating`'s UPDATE. Constraint unchanged | The constraint is the AC 8.2 invariant. The fix is code only | Easy |
| D5 Contract | String kind on the wire, terms array, count; all `.nullable().optional()`; omitted when null; web first | `.strict()` on six embedding schemas | **Hard** (names) |
| D6 Caps | 20 terms (overflow counted), 120 UTF-16 units per term (longer ones left out, not counted) | PRD floor of 10; honest overflow | Medium |
| D7 RLS, logging, escaping | Inherited row policy; never logged, emailed or summarised; text nodes only | AC 8.5, 8.6 | Easy |

#### D1: term positions, kept as written

**`claim-check.ts` gains one export and one internal helper. Every regex, list, threshold and
filter stays as it is.**

1. `tokenise(raw, options)` becomes a thin wrapper over a new internal `claimSpans(raw, options)`.
   It returns `Array<{ start; from; to; token }>` sorted by `start` with the **same** sort as today,
   and `tokenise` maps that to `token`. `start` is today's sort key, including the ongoing-date
   token's last-character offset (`:498`), so token order and values are byte-identical. `from` and
   `to` are the real folded-text span:
   - year: `[offset, offset + 4)`;
   - "present": `[offset + match.length - word.length, offset + match.length)`, from the second
     capture of `ONGOING`;
   - `DIGITS`: the whole match, magnitude included ("1.5m", "400 thousand");
   - `COUNT_WORD`: the whole match (it can start with spaces or "a");
   - `NUMBER_WORD`, months and `TOKEN` words: the match.
2. New private `foldWithSource(raw)` applies `foldAccents`'s steps **one code point at a time**:
   invisible removal, small capitals, NFKD, mark removal, dash mapping, `asciiDigits`. It records,
   for each folded UTF-16 index, the raw start and end of the code point it came from. Guard: if the
   concatenation `!== foldAccents(raw)`, the folded text and spans are not used (see 4). The only
   cross-character effect of NFKD is the reordering of combining marks, and mark removal erases it,
   so the guard should never trip. If it does, terms are hidden, never shown wrong.
3. New export:
   ```ts
   export type WrittenClaim = Readonly<{ value: string; isNumber: boolean; fromWord: boolean; written: string; at: number }>
   export function writtenClaims(raw: string): readonly WrittenClaim[]
   ```
   It covers every token from the default-options pass (the same options `factClaimsMissing`,
   `numbersIn` and `claimWords` use), unfiltered, in token order. `written` is
   `raw.slice(rawFrom, rawTo).trim()`, and `at` is the raw index of its first non-space character.
   If the guard trips, it returns `[]`.

**`document-claims.ts` gains nothing.**

**New `documents/blocked-claim.ts`** exports `blockedClaimKind`, `locateTerms` and `describeBlock`.
`locateTerms(claim, unsupported, kind)` returns `{ terms: string[]; moreTerms: number }`:

1. If the kind takes no terms (D2), it returns `{ terms: [], moreTerms: 0 }`.
2. **Token match.** For each `writtenClaims(claim)` entry whose `value ∈ new Set(unsupported)`, it
   takes `(at, written)`. It skips `value === "i"` and `value === "1" && fromWord`, which are the
   exemptions `factClaimsMissing` (`:334-335`) and `numbersIn` (`:450`) apply. For `number_order`,
   only `isNumber` entries count. This covers `claim_word`, `no_fact`, `posting_term`,
   `support_inflation`, scope verbs and `number`: their values come from `tokenise`, so "6" finds
   "June", "1500000" finds "1.5m" and "company" finds "Co".
3. **Literal match** for every value no token matched. These are `gap` (an ATS keyword),
   `role_noun` (`normaliseForAts` form), `borrowed_name` (`matchedWords` form), `completion_word`,
   and `unsourced_quote` (a raw sentence or an NFC envelope). It finds the first window
   `claim.slice(i, i + v.length)` whose `toLowerCase()` equals `v.toLowerCase()`, where the
   characters on both sides are not `[\p{L}\p{N}]`, tested with a fixed regex on one character.
   **No `RegExp` is built from model text.** A hit contributes `claim.slice(i, i + v.length)`.
4. Unlocated values are dropped (AC 1.4). Known misses that become "no list": a gap keyword the
   line only matched reordered or by stem ("accounted for carbon" against "carbon accounting"), a
   dotted acronym ("E.S.G." against `esg`), an accented role noun, and an NFD quotation.
5. Sort by `at`. De-duplicate on `written.toLowerCase()`, keeping the first (AC 1.3). Drop any term
   longer than 120 UTF-16 units without counting it (R1-8). Keep the first 20.
   `moreTerms = distinct kept-length terms − 20`, floored at 0.

Accepted imprecision, pinned by tests:

- Every occurrence of a failing value is a candidate. For `June 2021 … 6 engineers` with failing
  `6`, both "June" and "6" are shown. They are the same claim.
- A failing ongoing marker `present` can also match a prose word "present".
- A failing word that also sits inside the stripped direction quote is located there too.

All three show text that really is in the paragraph, so AC 1.2 holds.

Proof obligations, with no edit to an existing test expectation:

- **Tokeniser equivalence.** Over every line string in the claim-check, validator and
  `realistic-lines` fixtures:
  - `writtenClaims(t).filter(c => !c.isNumber).map(c => c.value)` deep-equals `claimWords(t)`;
  - the number entries minus `fromWord` `"1"` deep-equal `numbersIn(t)`;
  - every `written` is a substring of `t`.
- **AC 1.2 property.** Every stored term occurs in the stored claim, case-insensitively.

#### D2: the failure-kind mapping over the real validator

Every `ok:false` result comes from `checkLine`. `validateDocument` returns it unchanged
(`:245-246`), and no other function in `document-claims.ts` constructs a failing
`DocumentValidation` that leaves the module. These are the 15 return paths:

| # | Line | Trigger | `reason` | `hardFail` | `unsupported` holds | **Kind** | Payload |
|---|---|---|---|---|---|---|---|
| P1 | 448 | Email, phone or contact line | `contact_detail` | — | `[]` | `contact_detail` | nothing |
| P2 | 449 | A fact ID not in the approved version | `unknown_fact` | — | `[]` | `unknown_fact` | nothing |
| P3 | 450 | Letter names the employer or role title | `names_target` | `names_target` | `[]` | `names_target` | nothing |
| P4 | 456 | Quotation no source backs (R19) | `unsupported_claim` | `unsourced_quote` | `[span]`: raw sentence or NFC envelope | `unsourced_quote` | terms (≤1) |
| P5 | 470 | Completion word outside a quoted direction (R11) | `unsupported_claim` | `completion_word` | `[word]`, lower-case | `goal_completion` | terms (≤1) |
| P6 | 475 | ATS gap keyword not in cited facts | `unsupported_claim` | `gap` | `[keyword]`, ATS form | `unsupported_terms` | terms |
| P7 | 477 | Role noun not in cited facts | `unsupported_claim` | `role_noun` | `[word]`, `normaliseForAts` form | `unsupported_terms` | terms |
| P8 | 481 | Posting name not in cited facts | `unsupported_claim` | `borrowed_name` | `[word]`, `matchedWords` form | `unsupported_terms` | terms |
| P9 | 483 | More than 2 posting terms, or one in a non-prose line | `unsupported_claim` | `posting_term` | tokenise values | `unsupported_terms` | terms + count |
| P10 | 489 | Bigger verb than support-verb facts (R8) | `unsupported_claim` | `support_inflation` | `[verb]`, tokenise value | `role_overstated` | terms (≤1) |
| P11 | 504 | Reword, every word supported, numbers fit, not judged supported | `unsupported_claim` | — | `[]` | `not_confirmed` | nothing (no list) |
| P12 | 506 | Reword with a scope verb, not judged supported | `unsupported_claim` | — | scope verbs, tokenise values | `not_confirmed` | terms + count |
| P13 | 506 | Numbers not all from one fact in order (CR4-01) | `unsupported_claim` | `number` | every number of `checked` | `number_order` | numbers + count |
| P14 | 508 | Claim words and no cited fact | `no_fact` | — | tokenise values | `no_fact` | terms + count |
| P15 | 509 | Claim words missing from cited facts | `unsupported_claim` | `claim_word` | tokenise values | `unsupported_terms` | terms + count |

**10 kinds. Mapping rule: `reason` first. Within `unsupported_claim`, `hardFail` decides, and a
missing `hardFail` means `not_confirmed`.**

```ts
switch (f.reason) {
  case "contact_detail": case "unknown_fact": case "names_target": case "no_fact": return f.reason
  case "unsupported_claim":
    if (f.hardFail === undefined) return "not_confirmed"                       // P11, P12
    switch (f.hardFail) {
      case "number": return "number_order"                                      // P13
      case "unsourced_quote": return "unsourced_quote"                          // P4
      case "completion_word": return "goal_completion"                          // P5
      case "support_inflation": return "role_overstated"                        // P10
      case "claim_word": case "gap": case "role_noun": case "borrowed_name": case "posting_term": return "unsupported_terms"
      case "names_target": return "names_target"                                // unreachable today (P3 carries reason names_target)
      default: return assertNever(f.hardFail)
    }
  default: return assertNever(f.reason)
}
```

- **Payload classes.**
  - *Terms + count*: `unsupported_terms`, `no_fact`, `number_order` (numbers label),
    `not_confirmed` (P12; P11 yields an empty list).
  - *Terms, at most one, count always 0*: `unsourced_quote`, `goal_completion`, `role_overstated`.
  - *Nothing* (empty array and 0, enforced by the database): `contact_detail`, `unknown_fact`,
    `names_target`.
- **Additive, by construction.** The function reads `reason` and `hardFail` after the decision and
  feeds nothing back. No validator file changes, so `ok`, `reason`, `claim`, `unsupported`, the
  `hardFail` contract and `hardFailCounts` are unchanged. A new `ClaimFailureReason` or
  `HardFailCode` member is a compile error here.
- **The gap the compiler cannot see.** A new `ok:false` path *without* `hardFail` would silently
  map to `not_confirmed`. The **path census** test (QA, `blocked-claim.spec.ts`) drives one input
  through `validateDocument` for each of P1 to P15. It asserts the pre-change
  `ok`/`reason`/`claim`/`unsupported`/`hardFail` and the kind. It also includes a comment-anchored
  count of `checkLine`'s `return {`/`return unsupportedClaim(` sites, so adding a path fails the
  census until someone adds its row. This is AC 7.4, made exhaustive.
- **Why three kinds leave `unsupported_terms`.** P4: every quoted word can be in the facts while
  the quotation is not verbatim. P5: "delivered" can be in the cited fact. P10: the verb can appear
  in the fact after its opening support verb. For all three, "words the cited facts don't support"
  can be false. P6 to P9 and P15 are true by construction, because each checks "not in the cited
  facts".
- **`not_confirmed` copy rule.** P11 and P12 can occur on a line with **no** cited fact (an
  everyday-word sentence, or a scope verb with `factIds: []`). So the copy must not assert that
  facts were cited ("Eve couldn't confirm this paragraph matches your Career Profile facts" is true
  in both cases).
- **QUESTION[pm] (non-blocking, default chosen).** The PRD lists six kinds. The four extra ones
  (`unsourced_quote`, `goal_completion`, `role_overstated`, `not_confirmed`) are EPIC-0012 paths
  the PRD's base did not have. Default: the Copywriter adds four reason slots
  (`application.blocked.reason.unsourcedQuote`, `.goalCompletion`, `.roleOverstated`,
  `.notConfirmed`), and the term label for `not_confirmed` must not say "unsupported". Until a slot
  exists, the web treats that kind as unknown and renders `reason.fallback` with no list, which is
  true for every path. The Gherkin writer adds one scenario per new kind.

#### D3: storage and migration

Migration **`0039-blocked-claim-cause.ts`**, next after `0038-lead-pipeline`. Renumber at merge if
another migration lands first (D19). It is frozen, pure SQL, one transaction, and DDL only (FORCE RLS
stays on), and it calls `recordSchemaMarker(db, "0039-blocked-claim-cause")`. Add the marker to
`SCHEMA_MARKERS`, the entry to `migrationsFor`, the three columns to `ApplicationTable` (terms typed
like `override_violated_rules`), and move `qa-migration-numbers.spec.ts` to end at 0039.

```sql
alter table application
  add column blocked_claim_cause text
    constraint application_blocked_claim_cause_check check (blocked_claim_cause in (
      'unsupported_terms','no_fact','number_order','not_confirmed','unsourced_quote',
      'goal_completion','role_overstated','contact_detail','unknown_fact','names_target')),
  add column blocked_claim_terms text[],
  add column blocked_claim_more_terms integer
    constraint application_blocked_claim_more_terms_check check (blocked_claim_more_terms >= 0),
  -- all three or none
  add constraint application_blocked_claim_cause_all check (
    (blocked_claim_cause is null) = (blocked_claim_terms is null)
    and (blocked_claim_cause is null) = (blocked_claim_more_terms is null)),
  -- only on a blocked row: with application_blocked_pair this means state = 'documents_blocked'
  add constraint application_blocked_claim_cause_blocked check (
    blocked_claim_cause is null or blocked_document is not null),
  add constraint application_blocked_claim_terms_bound check (
    blocked_claim_terms is null
    or (cardinality(blocked_claim_terms) <= 20 and array_position(blocked_claim_terms, null) is null)),
  add constraint application_blocked_claim_no_terms check (
    blocked_claim_cause is null
    or blocked_claim_cause not in ('contact_detail','unknown_fact','names_target')
    or (blocked_claim_terms = '{}'::text[] and blocked_claim_more_terms = 0));
```

- **Names.** Every column carries the `blocked_claim_` prefix of the paragraph it describes, so it
  greps and sorts next to `blocked_claim` and never matches `blocked_reason`,
  `blocked_sub_reason`, `blocked_detail`, `blocked_at` or `blocked_question` (all submission
  block). "Cause" is used because `reason` (`blocked_reason`), `detail` (`blocked_detail`),
  `failure` (column `failure`) and `kind` (`blocked_document`'s values, `markBlocked`'s parameter,
  `tailored_document.kind`) are all taken. The PRD's term "failure kind" maps to this column.
- **Types.** `text` with a named CHECK, not a Postgres enum, so adding a kind is one constraint
  swap (the 0030 `blocked_reason` pattern). `text[]` follows `override_violated_rules`. `integer`
  for the count.
- **Nullability.** All nullable, **no default, no backfill**. Null means "blocked before this
  release" (AC 6.1 to 6.3) or "not blocked". Every existing row is null, so each CHECK passes on one
  scan of a small table.
- **Caps in the database.** At most 20 terms and no null element. Per-term length (≤120) and
  non-empty elements are enforced in code and in the contract. Element CHECKs need a subquery or a
  custom function, and `markBlocked` is the only writer.
- **Atomic write.** `markBlocked(id, version, kind, block: BlockedClaim, at)`, with
  `BlockedClaim = { claim: string; cause: BlockedClaimCause; terms: string[]; moreTerms: number }`.
  Inside the existing `tenant.run`, after `lockLive`, **one** UPDATE sets `state`,
  `career_profile_version`, `blocked_document`, `blocked_claim`, `blocked_claim_cause`,
  `blocked_claim_terms`, `blocked_claim_more_terms`, `failure = null` and `updated_at`. A new block
  overwrites all of them together (AC 8.1).
- **Never fail a block on description.** `describeBlock` is total: `blockedClaimKind` cannot throw,
  and `locateTerms` runs in a `try` whose catch yields `{ terms: [], moreTerms: 0 }`. A locator bug
  costs the term list, never the block, and never turns a block into `markFailed`.
- **Clearing.**
  - `recordDocuments`' UPDATE nulls all three with `blocked_document` and `blocked_claim`.
  - `startGenerating` nulls them (D4).
  - `deleteDetailsLocked` adds `blocked_claim_cause: null, blocked_claim_terms: null,
    blocked_claim_more_terms: null` next to `blocked_claim: null` (AC 8.4). It serves both manual
    deletion and expiry.
  - `markFailed`, `markPaused` and `resetInterrupted` only ever touch rows in `generating` (or rows
    being failed out of it), where the new constraint guarantees the columns are already null.
- **Read rule.** `summaryOf` emits the three keys only when `row.blocked_claim_cause !== null &&
  row.state === "documents_blocked" && row.details_deleted_at === null`. The database already
  guarantees the state part. The rest is defence in depth. Otherwise it omits them (D5).

#### D4: the Generate-again fix

**Mechanism: clear in `startGenerating`'s UPDATE. Do not relax `application_blocked_pair`.**

```ts
.set({ state: "generating", failure: null, blocked_document: null, blocked_claim: null,
       blocked_claim_cause: null, blocked_claim_terms: null, blocked_claim_more_terms: null, updated_at: at })
```

- **Why not relax the constraint.** `application_blocked_pair` is exactly the invariant AC 8.2
  needs: block data exists if and only if the row is blocked. Relaxing it to allow
  `generating` with `blocked_document` would let a stale paragraph ride into `generating` and, via
  `markFailed` or `markPaused` (which don't clear), into `documents_failed`, `prepared` or
  `documents_ready`. Every reader would then need a state guard forever. Clearing is one
  statement, in the same row lock and transaction as the state change, and it is a no-op for rows
  coming from the other three states.
- **Reversibility.** It is a code change only, with no migration. **Easy.**
- **Existing rows.** Nothing is needed. The constraint has always been enforced, so every row
  satisfies it. Rows stuck in `documents_blocked` (the owner's Reddit Application among them) keep
  their paragraph, show the fallback message, and become regenerable as soon as the new api runs.
- **Side effect, accepted.** A Generate again that the cost pause stops (`markPaused`) now goes
  `documents_blocked → prepared`, because `markBlocked` already deleted the documents, and the old
  block text is gone. That is what Generate again means, and no state is left that is both
  "blocked" and "not being regenerated".
- **Sequencing.** Make it the **first backend commit**, red test first. Its first form clears only
  `blocked_document` and `blocked_claim` and does not depend on 0039, so it can be cherry-picked as
  a hotfix if the epic slips. The commit that adds 0039 then extends the same `.set`.
- **Regression tests the QA gate must run** (`pnpm --filter ./apps/api test:int --
  test/documents.int-spec.ts`; all four new, none edits an existing expectation):
  1. *Repository, red first.* `startGenerating` from `prepared`, `markBlocked(…, block, …)`, then
     `startGenerating` again returns `true`. The row is `generating` with `blocked_document`,
     `blocked_claim`, `blocked_claim_cause`, `blocked_claim_terms` and `blocked_claim_more_terms`
     all null. Without the fix, this throws `23514` naming `application_blocked_pair`. The gate
     records that it saw it red.
  2. *HTTP end to end.* Block a cover letter (the existing "every paragraph is unsourced" reply),
     queue `GOOD` + `supportAll()`, `POST …/documents/generate` → **202** (not 500), `settled()`.
     The detail is `documents_ready` with `blockedDocument: null`, `blockedClaim: null`, and none
     of the three new keys present.
  3. *Block replaces block (AC 8.1).* Block with kind A and terms, Generate again into a different
     block (kind B, other paragraph). The detail shows only B's paragraph, kind and terms.
  4. *Pause from blocked.* Generate again while cost-paused ends in `prepared`, with no block
     fields and no model request.

#### D5: contract and deploy order

Added to `applicationSummarySchema` (so to all six embedding schemas). Contract version **v1.30.0**,
renumbered at merge per D19:

```ts
export const BLOCKED_CLAIM_CAUSES = ["unsupported_terms","no_fact","number_order","not_confirmed","unsourced_quote",
  "goal_completion","role_overstated","contact_detail","unknown_fact","names_target"] as const
export const blockedClaimCauseSchema = z.enum(BLOCKED_CLAIM_CAUSES)   // api typing, web narrowing; not used on the wire
export type BlockedClaimCause = z.infer<typeof blockedClaimCauseSchema>
export const BLOCKED_CLAIM_TERMS_LIMIT = 20
export const BLOCKED_CLAIM_TERM_MAX = 120
// in applicationSummarySchema:
blockedClaimCause: z.string().min(1).max(40).nullable().optional(),
blockedClaimTerms: z.array(z.string().min(1).max(BLOCKED_CLAIM_TERM_MAX)).max(BLOCKED_CLAIM_TERMS_LIMIT).nullable().optional(),
blockedClaimMoreTerms: z.int().min(0).nullable().optional(),
```

- **A string on the wire, an enum in code.** A web that meets a kind it does not know (a future
  validator path) narrows it to `null` with `safeParse` and renders the fallback. A wire enum would
  instead fail the *whole* strict response, every list included, as EPIC-0011's `offer` Outcome did.
- **Absent and null are equivalent** (AC 6.4). The new web renders correctly against an older api
  that never sends the keys (AC 6.5).
- **The api omits the three keys when null** (R1-7). They appear only on Applications blocked by
  the new api.
- **Deploy order (required):** (1) publish the **web** bundle that knows the optional keys and has
  the new copy; (2) `docker compose up migrate` (0039); (3) `docker compose up -d api worker`
  (compose already starts the api only after `migrate` completes). The worker uses the api image
  but does not read the columns. If the api goes first, an older web fails to parse any response
  that contains a new block, and with lists that is every list holding one.
- **Residual risk.** A tab still running the old bundle breaks on a newly blocked Application until
  it is reloaded. Omission keeps this to new blocks only. DevOps puts "reload open Eve tabs" in the
  release note. The web host is not in `docker-compose.yml` or `docs/ops/deploy.md`. QUESTION[devops]
  (non-blocking): confirm where the bundle is published, and that it is live before step 3.
- **Rollback.** The api image rolls back first and the web after it, the reverse of the deploy. The
  migration stays, with no `down` in production (R1-6). An old image boots (an extra marker is
  ignored, `database.module.ts:54`) and ignores the columns. Its `markBlocked` writes no kind, which
  is allowed: that block shows the fallback. Its `startGenerating` still has the defect. A stale
  kind next to a newer paragraph is impossible, because a kind can only exist on a blocked row and
  every way out of `documents_blocked` clears it.
- **Shared bounds.** Both the api's capping and the schema use the shared constants. Raising one is
  a web-first change.

#### D6: caps and behaviour beyond them

- **Count.** At most 20 terms are stored and shown. The PRD floor is 10, and real blocks fail on 1
  to 3. Beyond 20, the first 20 by position are kept and `moreTerms` = distinct located terms − 20.
  The web shows the overflow line when `moreTerms > 0` (AC 1.6). It is never an error, and the block
  is unaffected.
- **Length.** At most 120 UTF-16 units per term. A longer located term is **left out and not
  counted**, like an unlocatable term (AC 1.4, R1-8). In practice only an `unsourced_quote` that
  returns its whole sentence can exceed it, and the alert already shows that sentence in the
  paragraph.
- **Never truncated.** A stored term is always a whole located term, so AC 1.2 holds.
- **Worst case.** 20 × 120 = 2,400 UTF-16 units per row. The locator is linear in a ≤600-character
  line (literal search is O(n·m) with n ≤ 600 and at most 20 values) and builds no `RegExp` from
  model text, so there is no ReDoS surface.
- **Database backstop.** A write past 20 terms or with a null element fails the CHECK, and the
  transaction rolls back. The code caps first, so this is a bug signal, not a path.

#### D7: RLS, logging, escaping

- **RLS.** The columns sit on `application` under FORCE RLS (`application_candidate`, bound per
  transaction since 0022), with table-level grants re-applied by `migrate`. Every read and write
  goes through `tenant.run`. There is no policy or grant change.
- **Logging and egress.** No new logger call, event field or metric carries the kind, the terms or
  the count. `documents.hard_fail` and the other `documents.*` events are unchanged. Error handlers
  keep logging `error.name` only. The daily-summary query (`notification.repository.ts:301`), the
  sender and the worker do not select the columns. QA guard test: the column names appear only
  under `db/`, `documents/`, `records/details-deletion.ts` and the 0039 file. The contract names
  appear only under `packages/contracts`, `apps/web/src/entities/application`,
  `components/application-record` and `pages/application-detail`. `notification/` and `logger`
  call sites never reference them.
- **Escaping.** The paragraph and the terms are untrusted model output and are stored raw (no
  HTML-encoding at rest, so nothing is double-encoded). The web renders them **only as React text
  nodes**:
  - no `dangerouslySetInnerHTML`, no Markdown renderer, no HTML strings;
  - never interpolated into a URL, class, style, `RegExp` source, `title` or `aria-label`. An
    accessible name that needs a term uses `aria-labelledby` on the text node.
  - Each term is wrapped in `<bdi>`, because a term can carry a bidi control (`written` keeps the
    raw characters, invisibles included) and must not reorder the surrounding copy.
  - If the Designer marks terms inside the paragraph, the web splits the string with
    case-insensitive `indexOf` into text segments, never with a regex built from a term.

### Data flow

1. **A generation blocks.** `generate` runs the trims, the meaning check and `validateDocument`,
   all unchanged. On the first failure that `letterBlocksOnlyOnUnjudged` does not turn into
   `provider_error`, the service calls `describeBlock(validation)`. That returns
   `{ claim, cause, terms, moreTerms }`: the kind from `(reason, hardFail)`, and terms from
   `writtenClaims(claim)` token matches plus literal matches, ordered, de-duplicated and capped.
   `markBlocked` writes it all in one UPDATE with the state change, deletes the
   `tailored_document` rows, and the service removes the files. Nothing new is logged.
2. **The Candidate opens the Application.** `GET /v1/applications/:id` → `findApplication`
   (RLS-scoped `selectAll`) → `summaryOf` (keys only when set) → strict web parse →
   `toApplication` builds `blocked: { document, claim, cause, terms, moreTerms }`, narrowing an
   unknown kind to `null`. The alert picks `reason.<kind>` (null or unknown → `reason.fallback`)
   and shows the claim when it is stored. It shows the term list only for a terms kind with at
   least one term, and the overflow line when `moreTerms > 0`.
3. **Generate again.** `POST …/documents/generate` → `startGenerating` moves the row to
   `generating` and clears all five block columns in one UPDATE (D4) → the alert unmounts →
   `recordDocuments` (ready), `markBlocked` (a new, complete block), `markFailed` or `markPaused`.
   Details deletion or expiry → `deleteDetailsLocked` clears the three new columns and
   `blocked_claim`.

### Scalability and constraints

Nothing here is load-sensitive: one pure pass per block, and three columns on a row that is already
read. The first thing to give is list payload size. `GET /v1/applications` (up to 500 rows) grows by
at most about 2.4 kB per blocked row, which matters only at thousands of blocked rows per Candidate.
The fix then is to send the terms on the detail only. At 10x users nothing changes. The real limit
is semantic: a kind is only as precise as `reason` + `hardFail`. Every new validator path needs a
deliberate row in D2, and the exhaustive switch plus the path census enforce that. The locator's
literal fallback cannot find terms a matcher reordered or stemmed. Those blocks show the right
message with no list, which is honest but less helpful.

### Hard-to-reverse decisions

- **Column names** `blocked_claim_cause`, `blocked_claim_terms`, `blocked_claim_more_terms`, and
  **contract names** `blockedClaimCause`, `blockedClaimTerms`, `blockedClaimMoreTerms`. Renaming a
  field on a strict schema embedded in six response schemas needs a two-release, web-first change.
  They are made now because they mirror `blocked_claim` and avoid every confusable existing name.
- **The 10-value kind vocabulary as stored data.** Renaming or splitting a value needs a data
  migration plus web compatibility. Adding one is cheap: a string on the wire plus one CHECK swap.
  The values come from the 15 real return paths, not from the PRD's six.
- **Storing model-written terms on the Application.** This is new retained data, at the same
  sensitivity as `blocked_claim`, under the same RLS, and cleared by the same deletion and expiry
  path.
- **The DB coupling `cause ⇒ blocked_document`.** Every future writer that leaves
  `documents_blocked` must clear the kind, or its UPDATE fails. This is intended: it turns a
  forgotten clear into a loud error instead of a lying alert. It is reversible with a migration.
- **Contract bounds 20 / 120.** Raising them is a web-first deploy, because an older web rejects
  longer arrays or strings.
- **Not computing the kind inside the validator.** If `hardFail` is renamed or a new path ships
  without it, the derivation degrades to `not_confirmed`, whose copy is true but vague. The path
  census exists to catch exactly this.

### What this design defers

- Showing every failing paragraph (the validator stops at the first).
- Storing `hardFail` itself, for reporting (backlog "Block-reason reporting"). It can be added as a
  column later, but older blocks won't have it.
- Locating reordered or stemmed gap keywords, dotted acronyms and NFD quotations.
- Pointing at the exact contact detail, or saying whether the employer or the role matched.
- Narrowing `number_order` to the out-of-order numbers only.
- Backfilling old rows (impossible) and any change to the daily summary, the `/documents` table or
  `C-DOC-7`.
- A web policy of non-strict response parsing (it would remove the deploy-order dependency for
  every future additive field). It is out of scope and worth its own decision.

### Public routes changed

`no`. `/applications/:id` is behind auth, and its route and client-side rendering are unchanged. The
responses of `GET /v1/applications`, `GET /v1/applications/:id`, the submission lists and
`POST /v1/applications` gain three optional fields. `POST …/documents/generate` from
`documents_blocked` goes from a 500 to its documented 202. SEO stays skipped.

### TL;DR for downstream agents

Base: worktree `origin/main` `3d36603b`. `document-claims.ts` is untouched. A new pure
`documents/blocked-claim.ts` maps every `ok:false` path (15 of them) to one of 10 kinds, `reason`
first and then `hardFail`, with an absent `hardFail` meaning `not_confirmed`. It locates each
failing term as written using a new `claim-check.writtenClaims`: the same tokenise pass plus raw
spans, so the tokens are identical. `markBlocked` stores the kind, the terms and the overflow count
with `blocked_claim` in one UPDATE (migration 0039). A CHECK ties a kind to a blocked row.
`startGenerating` now clears every block column, which fixes "Generate again".

- **Engineer:** commit the Generate-again fix first, red test first. Never edit
  `document-claims.ts`. The `tokenise` refactor must keep `start`, the sort and the tokens
  identical, which the `writtenClaims` ≡ `claimWords` / `numbersIn` test proves. `describeBlock`
  must never throw into the block path.
- **DevOps:** deploy order is web → `migrate` (0039) → api and worker. Rollback is image-only (api
  first, then web), with no `down`. Confirm where the web bundle is hosted.
- **Security:** terms are untrusted model output. Render them only as text nodes in `<bdi>`, cap
  them at 20 × 120, and never log, email or summarise them. The FORCE RLS policy on `application`
  is unchanged. No `RegExp` is built from model text.
