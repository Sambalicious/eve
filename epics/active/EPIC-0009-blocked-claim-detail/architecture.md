# EPIC-0009 Blocked claim detail: architecture

Inputs: `prd.md`, `run-brief.md`, and the code listed in the brief. Read on 2026-11-10 against
**`origin/main` at `3d36603b`**, not the PRD's base. See "Base branch" below; it changes three of
the six decisions.

### Core technical problem

The validator turns each claim into an internal form before comparing it ("June" becomes `6`,
"1.5m" becomes `1500000`, everything is lower-cased, accent-folded and stripped of invisible
characters). It returns only those internal values in `unsupported`. The PRD needs each failing
term **exactly as written in the paragraph**, with the validator's decisions provably unchanged.
So the hard part is getting from internal values back to written text without a second tokeniser
that could drift from the first. `tokenise` works on a folded copy of the text, so its offsets are
not offsets into the paragraph. The ongoing-date token even records the last character of the
match rather than the word's start. Everything else here is plumbing: one migration, one widened
UPDATE, three nullable contract fields and copy keyed by a closed vocabulary.

**Base branch (read this first).** The PRD and run brief cite code on `feat/apply-anyway` at
`1df47755`. That branch is far behind `origin/main`, which now has migrations `0026` to
`0038-lead-pipeline` and an EPIC-0012 validator that is about 770 lines larger. On main:

- `DocumentValidation` already carries `hardFail?: HardFailCode`, and the CR4-01 number-order path
  returns `hardFail: "number"` (`document-claims.ts` `checkLine`, the
  `numbersFromOneFact` branch). Number order can be identified **without touching the validator**.
- `reason: "unsupported_claim"` now covers ten hard-fail codes (`claim_word`, `gap`, `role_noun`,
  `borrowed_name`, `posting_term`, `support_inflation`, `completion_word`, `unsourced_quote`,
  `number`) plus two **non-hard-fail** paths with `hardFail` undefined. One is a reworded line the
  meaning check did not confirm, with `unsupported: []`. The other is a reworded line with an
  unconfirmed scope verb, with `unsupported: ["led"]`. Neither is "missing from the cited facts",
  so the PRD's six kinds have no true message for them. See Decision 2.
- `markBlocked` is at `documents.repository.ts:415` and the blocking call is at
  `documents.service.ts:437`, not the PRD's line numbers.
- Cover letters now run `dropUnsupportedSentences` before validation, so the owner's Reddit
  paragraph would probably be **trimmed rather than blocked** end to end on main. AC 1.5 must be
  asserted at the `validateDocument` + `blockedClaimOf` level with those two facts, not through a
  full generation.

All implementation work must branch from `origin/main`. BLOCKER[orchestrator]: this checkout is on
the stale `feat/apply-anyway` and holds uncommitted owner work. The brief's "shared checkout"
deviation does not hold. Implementers need a branch, or a worktree, from `origin/main`.

### Architecture decision

**This stays inside the existing modular monolith.** It needs no new module, service, queue or
table, only a pure function seam inside the `documents` module. The validator still decides.
A new pure module, `documents/blocked-claim.ts`, *describes* a decision the validator has already
made. The repository stores that description atomically with the paragraph, and the existing
summary mapper exposes it. This rules out two obvious alternatives:

- **Extending `validateDocument`'s return type with written terms.** The validator, its trims
  and its fallbacks call `checkLine` dozens of times per generation, so this would add cost and a
  diff to the most safety-critical function in the codebase for a presentation concern.
- **Re-validating at read time.** The blocked document's content and fact IDs are not kept, so
  this is impossible. It would also let display logic re-run a safety decision.

### System context diagram

```
 Candidate (browser, authenticated)
        │  GET /v1/applications/:id, GET /v1/applications   (strict zod parse in web)
        ▼
 ┌─────────────────────────── apps/web ───────────────────────────┐
 │ application-repository.toApplication ─ narrows cause (safeParse)│
 │ application-detail-page ─ C-DOC-3 alert: per-cause copy,        │
 │   claim line, term list or none, overflow line (text nodes only)│
 └────────────────────────────────────────────────────────────────┘
        │ HTTPS, same origin, session + CSRF guard (unchanged)
 ┌─────────────────────────── apps/api (documents module) ─────────┐
 │ DocumentsService.generate                                        │
 │   validateDocument ──(DocumentValidation, UNCHANGED)──┐          │
 │                                                       ▼          │
 │   blocked-claim.ts  blockedClaimOf(failure)  [NEW, pure]         │
 │      ├─ causeOf(reason, hardFail, unsupported)                   │
 │      └─ locate terms ── claim-check.writtenClaims(text) [NEW]    │
 │                          (same tokenise, + raw spans)            │
 │   DocumentsRepository.markBlocked ── one UPDATE ─────────┐       │
 │   summaryOf ── read rule: only while documents_blocked   │       │
 │ records/details-deletion.deleteDetailsLocked ─ clears ───┤       │
 └──────────────────────────────────────────────────────────┼───────┘
                                                            ▼
 ┌──────────── Postgres: application (FORCE RLS application_candidate) ┐
 │ blocked_document, blocked_claim (existing)                          │
 │ blocked_claim_cause text, blocked_claim_terms text[],               │
 │ blocked_claim_more_terms integer          [NEW, migration 0039]     │
 └─────────────────────────────────────────────────────────────────────┘
 Not connected (by design): logger, notification/daily summary, email, worker, analytics.
```

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Data store | Three nullable columns on `application`, migration `0039-blocked-claim-cause` | The values belong to the row's current block and must change atomically with `blocked_claim` | Hard (contract and data) |
| Sync vs async | Synchronous, inside the generation task, before `markBlocked` | Pure and microseconds per block. No queue, so no inconsistency window | Easy |
| Authentication | Unchanged: session + CSRF guard, FORCE RLS on `application` | New columns inherit the row policy and table grants | Easy |
| Caching | None. Responses stay `cache-control: no-store` | Model output about a Candidate; nothing to gain | Easy |
| Deployment unit | Existing api image + web bundle; no new service | Two-person debuggability | Easy |
| 1. Term positions | Separate locator: `claim-check.writtenClaims` (same `tokenise`, with raw spans) + `blocked-claim.ts` matching. `validateDocument` untouched | Positions come from the one tokeniser that made the decision; no validator diff | Easy |
| 2. Failure kind | Derived at the service boundary from `(reason, hardFail, unsupported.length)` by a total pure function; seven causes | Main's validator already returns the discriminator | Medium |
| 3. Storage | `blocked_claim_cause`, `blocked_claim_terms`, `blocked_claim_more_terms`; all-or-none check; one UPDATE in `markBlocked` | AC 8.1 atomicity; names cannot be confused with `blocked_reason`, `blocked_sub_reason`, `blocked_detail` or document `kind` | Hard |
| 4. Contract | `blockedClaimCause` string on the wire, terms array, more-terms int, all `.nullable().optional()`; web deploys first | `.strict()` web parse; unknown cause falls back to the always-true message | Hard (names) |
| 5. Caps | 20 stored terms, 120 UTF-16 units each; the excess is counted in `more_terms`, never an error | PRD 1.6 floor of 10; quoted spans need room | Medium |
| 6. RLS and logging | Inherited row policy; never logged, emailed, summarised or analysed | PRD 8.5 | Easy |

#### Decision 1: where term positions come from

**Choice: a separate locator. `validateDocument` and `checkLine` are not modified at all.**

- `claim-check.ts`: `tokenise` is refactored into one internal pass that also records each span's
  **end**, then returns exactly the same `Token[]` as today. The `start` sort key and the sort
  itself are unchanged. So is the ongoing-date token's odd `start` (last character), which stays
  the sort key, while a separate field records the word's real start. No regex, word list,
  threshold or filter changes.
- New export `writtenClaims(text): ReadonlyArray<{ value; isNumber; fromWord; written; at }>`
  returns **every** token, with no filtering, in token order. `written` is the paragraph's own
  characters for that token, trimmed of surrounding whitespace (a `COUNT_WORD` match can start with
  a space). `at` is its UTF-16 index in the raw paragraph.
- Folded to raw mapping: fold the paragraph **one code point at a time** with the same steps as
  `foldAccents` (invisible removal, small capitals, NFKD, mark removal, dash and digit mapping),
  and record each folded index's raw source range. This equals whole-string folding because
  NFKD's only cross-character effect, combining-mark reordering, is erased by mark removal. Guard:
  if the per-code-point result `!== foldAccents(raw)`, `writtenClaims` returns `[]` and the
  locator falls through to the literal search below. A surprise can only hide terms (AC 1.4),
  never show a wrong one.
- `documents/blocked-claim.ts` does all the policy:
  1. Candidates are tokens whose `value ∈ new Set(failure.unsupported)`. Skip `value === "i"` and
     `value === "1" && fromWord`, the same exemptions `factClaimsMissing` and `numbersIn` apply.
     For `number_order`, only `isNumber` tokens count.
  2. Any `unsupported` value that matched no token, such as a `gap` keyword in ATS form or an
     `unsourced_quote` sentence, gets a case-insensitive literal search in the raw paragraph with
     letter or digit boundaries on both sides (`indexOf` on lower-cased copies, no `RegExp` built
     from model text). A hit contributes `paragraph.slice(at, at + value.length)`.
  3. Unlocated values are dropped (AC 1.4). Sort by `at`, then de-duplicate case-insensitively,
     keeping the first occurrence (AC 1.3). Apply the caps (Decision 5).
- Every occurrence of a failing value is shown. For `June 2021 … 6 engineers` with failing `6`,
  that gives both "June" and "6". They are the same unsupported claim. Known imprecision:
  for `unsupported_terms` a failing ongoing marker `present` can also mark a prose word "present".
  This is accepted and documented in a test.

Proof of AC 7.1 to 7.3: no validator file changes, so `ok`, `reason`, `claim`, `unsupported` and
`hardFail` are identical by construction. The `tokenise` refactor is covered by the unedited
claim-check and validator suites plus a new invariant test over every line in the existing spec
fixtures:

- `writtenClaims(t).filter(c => !c.isNumber).map(c => c.value)` deep-equals `claimWords(t)`.
- The number tokens, minus `fromWord` `"1"`, deep-equal `numbersIn(t)`.
- Every `written` is a substring of `t`.

This ties the locator to the decision's tokeniser for good.

#### Decision 2: how the failure kind is represented

**Choice: derived at the service boundary, not computed in the validator.** A total, pure
function in `blocked-claim.ts`:

| `reason` | `hardFail` | `unsupported` | Stored cause | Terms |
|---|---|---|---|---|
| `contact_detail` | any | `[]` | `contact_detail` | none |
| `unknown_fact` | any | `[]` | `unknown_fact` | none |
| `names_target` | any | `[]` | `names_target` | none |
| `no_fact` | any | any | `no_fact` | located |
| `unsupported_claim` | `"number"` | numbers | `number_order` | located numbers |
| `unsupported_claim` | `undefined` | any | **`meaning_unconfirmed`** (new, see below) | located (scope verbs) or none |
| `unsupported_claim` | any other code | values | `unsupported_terms` | located |

Why deriving at the boundary is safe:

- It reads only fields the validator already returns, *after* the decision, and feeds nothing
  back, so it cannot change `ok`, `reason` or `claim`.
- `ClaimFailureReason` is a closed union. The function `switch`es on it with an
  `assertNever` default, so a new reason is a compile error, not a silent misdescription.
- `hardFail: "number"` is set on exactly one return path. A unit test drives one input per
  `HardFailCode` and per `undefined` path through `validateDocument` and asserts the cause. This is
  the PRD's AC 7.4 table, extended to main's codes.
- Computing it inside the validator would add an output to every internal `checkLine` call (trims,
  fallbacks, meaning-check prefilter, hard-fail counts) for one consumer.

PRD delta (QUESTION[pm], non-blocking, default chosen): `meaning_unconfirmed` is a seventh cause
the PRD does not list. It is a line the meaning check did not confirm. Its words may all be in the
facts, so the `unsupported_terms` message ("not supported by the cited facts") would be false. It is
stored as its own cause so the data stays true. **Default until the Copywriter adds a slot: the web
renders the fallback message** (AC 6.1, true for every reason) with the claim line and no term
list. Copywriter note: the `unsupported_terms` message must say "**the facts this paragraph
cites**", not "your Career Profile". A `claim_word` term can exist in an uncited fact, and a `gap`
term is about the profile as a whole.

#### Decision 3: storage

Migration **`0039-blocked-claim-cause.ts`**. It follows `0038-lead-pipeline` on `origin/main`. Per
D19 no number is reserved, so renumber if another migration merges first. Frozen, pure SQL, one
transaction, `recordSchemaMarker("0039-blocked-claim-cause")`. Add the marker to `SCHEMA_MARKERS`
and the entry to `migrations/index.ts`, and update `qa-migration-numbers.spec.ts` to end at 0039.

```sql
alter table application
  add column blocked_claim_cause text
    check (blocked_claim_cause in ('unsupported_terms','number_order','no_fact','contact_detail',
                                   'names_target','unknown_fact','meaning_unconfirmed')),
  add column blocked_claim_terms text[],
  add column blocked_claim_more_terms integer check (blocked_claim_more_terms >= 0),
  add constraint application_blocked_claim_cause_all check (
    (blocked_claim_cause is null) = (blocked_claim_terms is null)
    and (blocked_claim_cause is null) = (blocked_claim_more_terms is null)),
  add constraint application_blocked_claim_terms_bound check (
    blocked_claim_terms is null or cardinality(blocked_claim_terms) <= 20),
  add constraint application_blocked_claim_no_terms check (
    blocked_claim_cause is null
    or blocked_claim_cause not in ('contact_detail','names_target','unknown_fact')
    or (blocked_claim_terms = '{}'::text[] and blocked_claim_more_terms = 0));
```

`down` drops the three constraints, the three columns and the marker.

- **Names.** Every new column has the `blocked_claim_` prefix of the paragraph it describes.
  "Cause" was chosen because `reason` (`blocked_reason`), `detail` (`blocked_detail`), `failure`
  (column `failure`) and `kind` (`markBlocked`'s document-kind parameter) are all taken.
- **Types.** `text` with a CHECK, not a Postgres enum type, so adding a cause is one constraint
  swap. `text[]` follows `override_violated_rules` (0026). `integer` for the count.
- **Nullability and defaults.** All nullable, **no defaults, no backfill**. Null cause means
  "blocked before this release", which renders the fallback (AC 6.1 to 6.3). The CHECK only
  validates existing rows, all of which are null, so the migration is metadata plus one scan of a
  small table.
- **Atomic write.** `markBlocked(id, version, kind, block: BlockedClaim, at)` with
  `BlockedClaim = { claim, cause, terms, moreTerms }`. It runs **one** `UPDATE application SET
  state, career_profile_version, blocked_document, blocked_claim, blocked_claim_cause,
  blocked_claim_terms, blocked_claim_more_terms, failure = null, updated_at` in the existing
  `tenant.run` transaction after `lockLive`. A new block overwrites all four together (AC 8.1).
- **Clearing.** `recordDocuments`' UPDATE sets all three to null alongside `blocked_claim`.
  `summaryOf` emits the three fields **only when `state = 'documents_blocked'` and
  `details_deleted_at is null`**, otherwise `null`. That read rule is what guarantees AC 8.2 on
  every exit path.
- **Details deletion.** `deleteDetailsLocked` (`details-deletion.ts`) adds `blocked_claim_cause:
  null, blocked_claim_terms: null, blocked_claim_more_terms: null` next to `blocked_claim: null`
  (AC 8.4). It is shared by manual deletion and automatic expiry, so both clear them.
- BLOCKER[backend], verify first: `startGenerating` (`documents.repository.ts:348` on main) moves
  `documents_blocked` to `generating` without clearing `blocked_document`. That appears to violate
  `application_blocked_pair` (`(state = 'documents_blocked') = (blocked_document is not null)`,
  migration 0005), so "Generate again" from a blocked Application may fail today. I have not run
  it. Write an integration test for blocked → Generate again. If it fails, the fix is to clear
  `blocked_document`, `blocked_claim` and the three new columns in that UPDATE. The PRD lists
  "Generate again" behaviour as a non-goal, so the owner must approve that one-line fix. The
  design does not depend on it, because of the read rule.
- **Rollback.** Run 0039 `down` (drops the columns) **before** starting the previous image.
  Image-only rollback would also work, but an old-image block during the rollback window would
  leave a stale cause next to a new paragraph after roll-forward. Under FORCE RLS a plain
  `UPDATE … SET null` as the owner role touches no rows, so dropping is the clean reset. Rows then
  show the fallback.

#### Decision 4: contract and deploy order

Added to `applicationSummarySchema`, so they also appear in `applicationDetailSchema` and
`applicationListItemSchema`:

```ts
export const BLOCKED_CLAIM_CAUSES = ["unsupported_terms","number_order","no_fact","contact_detail",
  "names_target","unknown_fact","meaning_unconfirmed"] as const
export const blockedClaimCauseSchema = z.enum(BLOCKED_CLAIM_CAUSES)   // for api typing and web narrowing
export const BLOCKED_CLAIM_TERMS_LIMIT = 20
export const BLOCKED_CLAIM_TERM_MAX = 120
// in applicationSummarySchema:
blockedClaimCause: z.string().min(1).max(40).nullable().optional(),
blockedClaimTerms: z.array(z.string().min(1).max(BLOCKED_CLAIM_TERM_MAX)).max(BLOCKED_CLAIM_TERMS_LIMIT).nullable().optional(),
blockedClaimMoreTerms: z.int().nonnegative().nullable().optional(),
```

- **String on the wire, enum in code.** The web parses responses with the `.strict()` schema, so
  an unknown enum value fails the *whole* Application or list response. EPIC-0011's `offer`
  Outcome already hit this. The validator gained ten failure codes in one epic, so causes will be
  added. With a string, an older web meets a new cause, `blockedClaimCauseSchema.safeParse` fails,
  and it renders the fallback message, which is true for every reason by PRD design. The api types
  its output as `BlockedClaimCause`.
- **`.nullable().optional()`** follows the `expiresOn` precedent. The new web treats absent and
  null the same (AC 6.4) and renders correctly against an older api (AC 6.5).
- **The api always sends all three keys** (null when not blocked, old row, or details deleted).
- **Deploy order (required):** (1) the **web** bundle that knows the three optional keys; (2)
  `migrate` (0039); (3) the **api** image, which compose starts only after `migrate` completes.
  If the api goes first, every older web fails to parse every Application response, not only
  blocked ones, because the keys are always sent. Residual risk: a browser tab still running an
  older bundle breaks on its next fetch until it is reloaded. That is the same as every previous
  additive field on this strict schema; DevOps puts it in the release note.
- The bounds are shared constants used by both the api's capping and the schema, so they cannot
  drift. Raising them later is a web-first change.

#### Decision 5: caps and abuse

- At most **20** terms stored (PRD floor 10; real blocks fail on 1 to 3). At most **120** UTF-16
  code units per term. That fits an `unsourced_quote` sentence or a long hyphenated compound, and
  bounds a row to about 2.4 kB of terms.
- Beyond the caps, the api **never errors and never truncates a term's text**. A located term
  longer than 120 is not stored. The first 20 remaining terms by position are stored.
  `blocked_claim_more_terms` = located distinct terms − stored terms. The web shows the overflow
  line when it is > 0 (AC 1.6). The block itself is unaffected.
- The DB `cardinality <= 20` CHECK is a backstop. Per-term length is enforced in code and the
  contract only, because Postgres array element CHECKs are awkward and the code path is the only
  writer.
- Cost: the locator is linear in the paragraph, which is bounded by the generation schema, and
  runs once per block. It builds no `RegExp` from model text, so there is no ReDoS surface.
- **Escaping rule.** Terms and the paragraph are untrusted model output. They are stored raw: no
  HTML-encoding at rest, so nothing is double-encoded. They are rendered **only as React text
  nodes**: no `dangerouslySetInnerHTML`, no Markdown renderer, no HTML string building, never in a
  URL, class name, style or `RegExp` source. If the Designer marks terms inside the paragraph, the
  web splits the paragraph string with case-insensitive `indexOf` into segments and renders each
  as a text node. Each term is wrapped in `<bdi>` (or `unicode-bidi: isolate`), because a term can
  carry a bidi control the model emitted and should not reorder the surrounding copy (AC 8.6).

#### Decision 6: RLS and logging

- `application` is in `CANDIDATE_TABLES` (0016). 0017 gives it FORCE RLS with
  `application_candidate` (`candidate_id = eve.candidate_id`, using and with check). RLS is
  row-level, so the new columns are covered with no policy change. Grants are table-level (no
  column grants exist), so they cover added columns too. Every new read and write goes through
  `tenant.run`, so it names the Candidate.
- **Excluded from logs, emails, the daily summary and analytics.** No new logger call carries the
  cause, terms or count. The existing `documents.hard_fail` counts event is unchanged. The
  notification repository and the worker do not select the new columns. A QA guard test asserts
  that `blocked_claim_cause`, `blocked_claim_terms` and `blocked_claim_more_terms` appear only
  under `db/`, `documents/`, `records/details-deletion.ts` and the migration, and the contract
  names only under `packages/contracts` and `apps/web/src/entities/application` plus
  `pages/application-detail`. Error handlers log `error.name` only, as today.

### Data flow

1. **A generation blocks.** `generate` validates each document, unchanged. On the first failure
   that `letterBlocksOnlyOnUnjudged` does not rescue, the service calls
   `blockedClaimOf(validation)`. That derives the cause (Decision 2), calls
   `writtenClaims(validation.claim)`, matches and literal-searches the `unsupported` values,
   de-duplicates, orders and caps them, and returns `{ claim, cause, terms, moreTerms }`.
   `markBlocked` writes it in one UPDATE with the state change and deletes earlier
   `tailored_document` rows. The service removes the files. Nothing is logged beyond what is
   logged today.
2. **The Candidate opens the Application.** `GET /v1/applications/:id` → `findApplication`
   (`selectAll`, RLS-scoped) → `summaryOf` applies the read rule → strict web parse →
   `toApplication` builds `blocked: { document, claim, cause, terms, moreTerms }`, narrowing an
   unknown cause to `null`. The alert picks the per-cause message (null or unknown → fallback),
   shows the claim line when `claim` is non-null, and shows the term list only for
   `unsupported_terms`, `number_order` (numbers label), `no_fact` and `meaning_unconfirmed`, and
   only when it is non-empty. It adds the overflow line when `moreTerms > 0`.
3. **Leaving the block.** "Generate again" → `startGenerating` → `generating` (see the BLOCKER
   above) → `recordDocuments` (all cleared) or `markFailed` / `markPaused` (state changes, so the
   read rule hides any leftover). Details deletion or expiry → `deleteDetailsLocked` clears them.

### Scalability and constraints

Nothing here is load-sensitive: one pure pass per block plus three columns on a row that is
already read. The first thing to give is response size on `GET /v1/applications` (up to 500 rows),
which grows by at most about 2.4 kB per blocked row. That is irrelevant at one to a few Candidates
and only matters at thousands of blocked rows per Candidate. The fix then would be to drop the
terms from the list items and send them on the detail only. At 10x users nothing changes, because
the work is per row and per Candidate. The real limit is semantic: the cause is only as precise as
`HardFailCode`. Each new validator path needs a deliberate row in the Decision 2 table, which the
exhaustive switch and the per-code test enforce.

### Hard-to-reverse decisions

- **Column and contract names** (`blocked_claim_cause`, `blocked_claim_terms`,
  `blocked_claim_more_terms`; `blockedClaimCause`, `blockedClaimTerms`, `blockedClaimMoreTerms`).
  Renaming a strict-schema field needs a two-release, web-first dance. They are made now because
  they mirror `blocked_claim` and avoid every existing confusable name.
- **The cause vocabulary as stored data.** Renaming or splitting a value later means a data
  migration plus web compatibility. Adding one is easy: a string on the wire and one CHECK swap.
  The seven values come from the PRD plus `meaning_unconfirmed`, the case main's validator really
  produces.
- **Storing model-written terms on the Application.** This creates retained data. It is the same
  sensitivity as `blocked_claim`, under the same RLS, and cleared by the same deletion and expiry
  path, so retention is unchanged in kind.
- **Contract bounds 20 / 120.** Raising them is a web-first deploy, because older webs would
  reject longer arrays. They are generous enough that this should not come up.
- **Not computing the cause in the validator.** If the validator later loses `hardFail` or
  changes the number-order path, the derivation silently degrades to `unsupported_terms`. The
  per-code test exists to catch exactly this.
- **Building on `origin/main`, not the PRD's base.** This is necessary; the base it was written
  against no longer exists in that form.

### What this design defers

- Showing every failing paragraph; the validator still stops at the first one.
- Storing `hardFail` itself, or block reasons for reporting (backlog "Block-reason reporting"). It
  can be added as another column later, but blocks recorded before then won't have it.
- Pointing at the exact contact detail, or saying whether the employer or the role matched.
- Narrowing `number_order` to only the out-of-order numbers.
- Logging the cause (it holds no text). Left out per AC 8.5; the owner can revisit it for reporting.
- Backfill of old rows (impossible) and any change to the daily summary or `/documents` table.
- Fixing `startGenerating` beyond the flagged verification, pending owner approval.

### Public routes changed

`no`. `/applications/:id` is behind auth and its route and rendering strategy (client-rendered
SPA) are unchanged. `GET /v1/applications` and `GET /v1/applications/:id` gain three nullable
fields. SEO stays skipped.

### TL;DR for downstream agents

Build on `origin/main` (`3d36603b`), not `feat/apply-anyway`. The validator is untouched. A new
pure `documents/blocked-claim.ts` derives a cause from `(reason, hardFail, unsupported)` and
locates each failing term as written, using a new `claim-check.writtenClaims`. That function is the
same `tokenise`, with raw spans recorded and identical tokens. `markBlocked` stores the cause,
terms and overflow count with `blocked_claim` in one UPDATE, under migration 0039. `summaryOf`
exposes them only while the Application is `documents_blocked` with its details present.

- **Engineer:** never edit `document-claims.ts`. The `tokenise` refactor must keep `start`, the
  sort and the returned tokens identical, which the `writtenClaims` ≡ `claimWords` / `numbersIn`
  invariant test proves. Confirm the `startGenerating` / `application_blocked_pair` BLOCKER with a
  test before doing anything else.
- **DevOps:** deploy order is web → migrate 0039 → api. Rollback runs 0039 `down` before the old
  image.
- **Security:** terms are untrusted model output. They are rendered only as text nodes in `<bdi>`,
  capped at 20 × 120, never logged, emailed or summarised, and under the existing FORCE RLS policy
  on `application`.
