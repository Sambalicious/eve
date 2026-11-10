# EPIC-0009 Blocked claim detail: architecture, revision 2

### Revision 2

| # | Change from revision 1 | Why |
|---|---|---|
| R2-1 | **The taxonomy is OD-1's: eight kinds plus a fallback.** Seven are stored and sent: `unsupported_terms`, `number_order`, `no_fact`, `contact_detail`, `names_target`, `unknown_fact`, `not_confirmed`. The eighth, `fallback`, is never stored and never sent. The web renders it for a null or absent cause, or for a cause it does not know. | OD-1 (binding). |
| R2-2 | **`unsourced_quote`, `goal_completion` and `role_overstated` are gone** as kinds, CHECK values, contract values, copy slots, tests and Gherkin. P4 (`unsourced_quote`), P5 (`completion_word`) and P10 (`support_inflation`) now map to `unsupported_terms`. | OD-1: one kind per remedy. The kind 1 copy must be true for all eight rules it covers ("claims more than the facts this paragraph cites support"). |
| R2-3 | **Terms are persisted only for `unsupported_terms`, `number_order` and `no_fact`.** For the other four kinds, `blocked_claim_terms` and `blocked_claim_more_terms` are **NULL**, not `'{}'`/`0`. The scope verbs P12 returns are thrown away. This is enforced in three layers: `describeBlock`, a database CHECK, and `summaryOf` omitting null keys. The web adds a fourth, ignoring terms by kind. See D2a. | OD-1: `not_confirmed` "never shows a list, even if the validator returns terms". In revision 1, P12 stored the scope verbs. |
| R2-4 | Constraints rebuilt. Revision 1's `application_blocked_claim_cause_all` and `application_blocked_claim_no_terms` are replaced by `application_blocked_claim_terms_pair` and `application_blocked_claim_terms_kind`. The cause CHECK lists 7 values. | Follows from R2-1 and R2-3. |
| R2-5 | The payload classes go from three to two: *terms kinds* (a list plus an overflow count) and *no-terms kinds* (nothing). Revision 1's "at most one term" class is gone. | Follows from R2-2. |
| R2-6 | The unreachable combination `unsupported_claim` + `hardFail: "names_target"` maps to `names_target` (no terms). It is pinned by a unit test of the pure mapper, not by the census. | Totality. The `names_target` message is true for that code by definition. |
| R2-7 | Revision 1's `QUESTION[pm]` (four extra reason slots) is closed. Seven reason slots plus `reason.fallback`. The term label for kind 1 is neutral: no "no fact supports these". | OD-1. |
| R2-8 | Correction: `markFailed` has **no** state guard (`documents.repository.ts:405-409`). Revision 1 said it only touches `generating` rows. It cannot reach a blocked row because it does not clear `blocked_document`, so `application_blocked_pair` would refuse the write. The new constraints keep that property. | Code fact. |
| R2-9 | New caveat on the hotfix form of the Generate-again fix (clears only the two 0005 columns). It is valid only **before** the epic's api has written a cause. After that, an image that clears `blocked_document` but not the three new columns fails with `23514` on exactly those rows. See D4 and Rollback. | `application_blocked_claim_cause_blocked` (cause ⇒ `blocked_document`). |
| R2-10 | Handoff conflict with `design-spec.r1.md` R1-7: the design says a term over 120 units is *counted* in `moreTerms`, and that a count is always sent with a cause. This architecture (unchanged since revision 1, R1-8) leaves such a term out **without counting it**, and sends a count only for the three terms kinds. The Designer must align revision 2 of the spec. | AC 1.4. Also, `unsourced_quote` (now kind 1) is the only rule that can return a value over 120, and that value is a whole sentence the alert already quotes. |
| R2-11 | Census expectations rewritten: P4, P5 and P10 expect `unsupported_terms` with terms. P11 and P12 expect `not_confirmed` with terms and count **null**. Every test naming a removed kind is deleted, not renamed. | R2-2, R2-3. |

Kept from revision 1, unchanged unless the R2 rows above say otherwise:
- the term-position seam (`claim-check.writtenClaims` + `blocked-claim.locateTerms`, with no validator edit);
- migration `0039-blocked-claim-cause` and its three column names;
- the caps: 20 terms counted into the overflow, 120 units per term, longer terms left out and not counted;
- the atomic write in `markBlocked`'s one UPDATE;
- the clearing rules (`recordDocuments`, `startGenerating`, `deleteDetailsLocked`);
- the Generate-again fix (clear in `startGenerating`, constraint unchanged);
- omitting null keys;
- deploy order web → migrate → api/worker;
- image-only rollback;
- RLS, logging and escaping.

### Code facts on this base

Read on 2026-11-10 in the worktree at `origin/main` `3d36603b`. No product code, test, migration or
contract was changed, and no test was run. Revision 1's code-facts table stands. These are the rows
this revision relies on, with R2-8 applied.

| Fact | Where |
|---|---|
| `validateDocument(content, facts, target, contact, meaningChecked, posting, wording)` returns the **first** failing `checkLine` result unchanged, or `{ ok: true }`. No other exported function builds a failing `DocumentValidation`. | `apps/api/src/documents/document-claims.ts:233-249` |
| Failure shape: `{ ok: false; reason; claim: line.text; unsupported: string[]; hardFail?: HardFailCode }`. | `:27-38`, `unsupportedClaim` `:530-534` |
| `ClaimFailureReason` has 5 members. `HardFailCode` has 10. Nine of the codes go with `unsupported_claim`. `names_target` goes only with `reason: "names_target"`. | `:9`, `:15-25`, `:450` |
| `checkLine` has exactly **15** `ok:false` return sites: `:448, 449, 450, 456, 470, 475, 477, 481, 483, 489, 504, 506 (×2: scope / number), 508, 509`. | `grep -n "return {\|return unsupportedClaim(" document-claims.ts` |
| P14 (`no_fact`, `:508`) is reached only when `factClaimsMissing` returned at least one value (the empty case is handled by the `if` at `:497` and returns before `:508`), so `unsupported` is never empty there. | `:497-508` |
| The call `markBlocked(id, profile.version, kind, validation.claim, now())` stores only `claim`. | `documents.service.ts:437` |
| `startGenerating` sets `{ state: "generating", failure: null, updated_at }` from 4 states, including `documents_blocked`, and does not clear `blocked_document`. `application_blocked_pair` therefore makes Generate again from a blocked row raise `23514`. | `documents.repository.ts:348-363`; `0005-applications-documents.ts:38` |
| `markPaused` and `resetInterrupted` are guarded by `state = 'generating'`. `markFailed` has **no state guard**. It is safe only because the pair constraint refuses it on a blocked row (R2-8). | `documents.repository.ts:371-409` |
| `recordDocuments` sets `blocked_document = null, blocked_claim = null`. `markBlocked` sets them in one UPDATE after `lockLive`. | `:427`, `:477` |
| `deleteDetailsLocked` nulls `blocked_claim` and leaves `state` and `blocked_document` as they are. | `records/details-deletion.ts:42-88` |
| `applicationSummarySchema` is `.strict()` and is embedded in six response schemas. The optional-field precedent is `expiresOn: ….nullable().optional()`. The latest contract version is v1.29.0. | `packages/contracts/src/documents.ts:78-134`; EPIC-0001 `api-contract.md` |
| Highest migration: `0038-lead-pipeline`. Boot refuses only a **missing** marker, so an older image boots on a newer schema. | `db/migrations/`, `database.module.ts:54` |

### Core technical problem

The validator says *what* failed in its own internal vocabulary, and that vocabulary cannot be shown
to a Candidate as it is. The kind is spread across `reason`, `hardFail` and the absence of `hardFail`.
The terms are claim-check values: folded, number-normalised, in ATS form. The design has to turn
that into one of OD-1's seven stored kinds, by a function that is total over the 15 real return
paths and that reads the decision without influencing it. It then has to recover each failing term
exactly as written, and only for the three kinds whose remedy depends on knowing the words. The
safety-critical function must not change in a single decision, and for four kinds the terms the
validator *did* return must never reach the Candidate. The second problem is plumbing with a sharp
edge. The "Generate again" path the alert sends the Candidate to has been broken since 0005 by a
check constraint, and this epic's new columns have to leave that path in the same UPDATE.

### Architecture decision

**Existing modular monolith, `documents` module, with a pure describe-after-decide seam.**
`document-claims.ts` is not edited. A new pure module, `documents/blocked-claim.ts`, *describes* a
failure `validateDocument` has already returned:
- `blockedClaimCause(failure)` derives the kind from `reason` and `hardFail` only;
- `locateTerms` finds the failing terms as written, and only for terms kinds;
- `describeBlock` combines the two and never throws.

`claim-check.ts` gains one export, `writtenClaims`, which reports raw spans from the same tokeniser
pass. `markBlocked` writes the description in the same UPDATE as the paragraph. The database enforces
that a cause sits only on a blocked row and that terms sit only on a terms kind. `summaryOf` exposes
only non-null keys. Ruled out:
- **Computing the kind or spans inside `checkLine`.** It runs dozens of times per generation and would put presentation code into five matchers for one consumer.
- **Re-validating at read time.** The content and fact IDs are deleted, and it would let display code re-run a safety decision.
- **A wire enum.** A newer api's kind would then fail the whole strict response (D5).

### System context diagram

```
 Candidate (browser, authenticated; strict zod parse of every Application response)
        │ GET /v1/applications/:id · GET /v1/applications · submission lists · POST /v1/applications
        │ POST /v1/applications/:id/documents/generate   ("Generate again")
        ▼
 ┌──────────────────────────── apps/web ──────────────────────────────────┐
 │ entities/application/api toApplication:                                 │
 │   cause = blockedClaimCauseSchema.safeParse(wire) → kind | null         │
 │   terms = TERMS_KINDS.has(kind) ? wire terms ?? [] : []   (D2a layer 4) │
 │ components/application-record DocumentBlockedAlert (C-DOC-3):           │
 │   reason.<kind> | reason.fallback · list only for terms kinds · claim   │
 └─────────────────────────────────────────────────────────────────────────┘
        │ same origin, session + CSRF guard (unchanged)
 ┌──────────────────────────── apps/api · documents ───────────────────────┐
 │ startGeneration ─► repository.startGenerating                           │
 │     one UPDATE: generating + clears blocked_document, blocked_claim,    │
 │     blocked_claim_cause/terms/more_terms                    (D4)        │
 │ generate:                                                               │
 │   validateDocument ── DocumentValidation (UNCHANGED) ──┐                │
 │                                                        ▼                │
 │   blocked-claim.ts describeBlock(failure)       [NEW, pure, total]      │
 │     ├─ blockedClaimCause(reason, hardFail)  → 7 causes  (D2)            │
 │     └─ terms kind? locateTerms(claim, unsupported, cause)  (D1, D2a L1) │
 │            └─ claim-check.writtenClaims(claim) [NEW export]             │
 │   repository.markBlocked(id, version, kind, block, at)  one UPDATE      │
 │   repository.recordDocuments ─ clears all five                          │
 │   summaryOf ─ emits each new key only when non-null        (D2a L3)     │
 │ records/details-deletion.deleteDetailsLocked ─ clears the three         │
 └──────────────────────────────────┬──────────────────────────────────────┘
                                    ▼
 ┌──── Postgres · application (FORCE RLS application_candidate) ───────────┐
 │ blocked_document, blocked_claim               (0005, pair constraint)    │
 │ blocked_claim_cause text · blocked_claim_terms text[] ·                  │
 │ blocked_claim_more_terms integer                       [NEW, 0039]       │
 │ cause ⇒ blocked_document ⇒ state = documents_blocked                     │
 │ terms present ⇔ cause ∈ {unsupported_terms, number_order, no_fact} (L2)  │
 └──────────────────────────────────────────────────────────────────────────┘
 Not connected by design: logger, notification/daily summary, email, worker, analytics.
```

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Data store | Three nullable columns on `application`, migration `0039-blocked-claim-cause` | They describe the row's current block and must change atomically with `blocked_claim` | **Hard** (data plus contract names) |
| Sync vs async | Synchronous, in the generation task, between `validateDocument` and `markBlocked` | Pure, linear in ≤600 characters, runs once per block | Easy |
| Authentication | Unchanged: session + CSRF guard, FORCE RLS on `application` | The row policy and table grants cover added columns | Easy |
| Caching | None. Responses stay `no-store` | Model output about a Candidate | Easy |
| Deployment unit | Existing api image + web bundle, one migration | Two-person debuggability | Easy |
| D1 Term positions | `claim-check.writtenClaims` (same pass, raw spans) + `locateTerms`. No validator edit | Positions come from the tokeniser that made the decision | Easy |
| D2 Failure kind | Pure function of `(reason, hardFail)`: `reason` first, then `hardFail` inside `unsupported_claim`, and no `hardFail` means `not_confirmed`. 7 stored causes; `fallback` is the absence of one | OD-1. Total over 15 paths, exhaustive `switch` + `assertNever` | Medium (stored vocabulary) |
| D2a Terms only for 3 kinds | Gated in `describeBlock`, enforced by a CHECK, omitted by `summaryOf`, ignored by the web | OD-1. Four layers, so no single bug can show a list for a no-terms kind | Easy |
| D3 Storage | `blocked_claim_cause`, `blocked_claim_terms`, `blocked_claim_more_terms`, written in one UPDATE, coupling enforced by the DB | AC 8.1–8.3 | **Hard** |
| D4 Generate again | Clear all five block columns in `startGenerating`'s UPDATE. Constraint unchanged | OD-2. The constraint is the AC 8.2 invariant | Easy |
| D5 Contract | String cause on the wire, narrowed to an enum in the web. Terms array and count. All `.nullable().optional()`, omitted when null. Web deploys first | `.strict()` on six embedding schemas; forward compatibility | **Hard** (names) |
| D6 Caps | 20 terms (the overflow is counted). 120 UTF-16 units per term (longer terms left out, not counted) | PRD floor of 10. An honest overflow | Medium |
| D7 RLS, logging, escaping | Inherited row policy. Never logged, emailed or summarised. Text nodes only | AC 8.5, 8.6 | Easy |

#### D1: term positions, kept as written (unchanged from revision 1)

**`claim-check.ts` gains one export and two private helpers. Every regex, list, threshold and filter
stays as it is.**

1. `tokenise(raw, options)` becomes a thin wrapper over a new private `claimSpans(raw, options)`.
   `claimSpans` returns `Array<{ start; from; to; token }>`, sorted by `start` with today's sort, and
   `tokenise` maps it to `token`. `start` is today's sort key, including the ongoing-date token's
   last-character offset, so token order and values stay byte-identical. `from` and `to` are the real
   span in the folded text:
   - year: `[offset, offset+4)`;
   - "present": from the second capture of `ONGOING`;
   - `DIGITS` and `COUNT_WORD`: the whole match;
   - `NUMBER_WORD`, months and `TOKEN` words: the match.
2. A new private `foldWithSource(raw)` applies `foldAccents`'s steps one code point at a time and
   records each folded index's raw start and end. Guard: if the concatenation `!== foldAccents(raw)`,
   `writtenClaims` returns `[]`. Terms are then hidden, never shown wrong.
3. The new export:
   ```ts
   export type WrittenClaim = Readonly<{ value: string; isNumber: boolean; fromWord: boolean; written: string; at: number }>
   export function writtenClaims(raw: string): readonly WrittenClaim[]
   ```
   It returns every token of the default-options pass, unfiltered and in token order. `written` is
   the trimmed raw slice, and `at` is its raw start.

**`document-claims.ts` gains nothing.**

`locateTerms(claim, unsupported, cause)` in `documents/blocked-claim.ts` returns
`{ terms: string[]; moreTerms: number }`. It is **only called for a terms kind** (D2a, layer 1).
1. **Token match.** Take each `writtenClaims(claim)` entry whose `value` is in `new Set(unsupported)`.
   - Skip `value === "i"` and `value === "1" && fromWord`, the same exemptions `factClaimsMissing` and `numbersIn` apply.
   - For `number_order`, only `isNumber` entries count.
   - This covers `claim_word`, `no_fact`, `posting_term`, `support_inflation` and `number`. "6" finds "June", "1500000" finds "1.5m", "company" finds "Co".
2. **Literal match** for each value no token matched: `gap`, `role_noun`, `borrowed_name`,
   `completion_word` and `unsourced_quote`.
   - Take the first window `claim.slice(i, i+v.length)` whose `toLowerCase()` equals `v.toLowerCase()`, with no `[\p{L}\p{N}]` character on either side.
   - The boundary test is a fixed regex on one character. **No `RegExp` is built from model text.**
3. Unlocated values are dropped (AC 1.4).
4. Sort by `at`, then de-duplicate on `written.toLowerCase()`.
5. Drop terms over 120 units **without counting them**.
6. Keep the first 20. `moreTerms = max(0, remaining − 20)`.

Accepted imprecision, pinned by tests: every occurrence of a failing value is shown (for
`June 2021 … 6 engineers` with failing `6`, both "June" and "6"). A failing `present` can match the
prose word. A failing value inside the stripped direction quote is located there too. Every shown
term really occurs in the paragraph, so AC 1.2 holds.

Proof obligations, with no edit to any existing test expectation:
- **Tokeniser equivalence** over every line in the claim-check, validator and `realistic-lines` fixtures:
  - the non-number `writtenClaims` values ≡ `claimWords(t)`;
  - the number entries without `fromWord "1"` ≡ `numbersIn(t)`;
  - every `written` is a substring of `t`.
- **AC 1.2 property:** every stored term occurs in the stored claim, case-insensitively.

#### D2: the failure-kind mapping, a pure function of what `validateDocument` returns

**Rule: `reason` first. Inside `unsupported_claim`, `hardFail` decides. `unsupported_claim` with no
`hardFail` is `not_confirmed`.**

```ts
// documents/blocked-claim.ts
export function blockedClaimCause(f: Readonly<{ reason: ClaimFailureReason; hardFail?: HardFailCode }>): BlockedClaimCause {
  switch (f.reason) {
    case "contact_detail": return "contact_detail"                                   // P1
    case "unknown_fact":   return "unknown_fact"                                     // P2
    case "names_target":   return "names_target"                                     // P3
    case "no_fact":        return "no_fact"                                          // P14
    case "unsupported_claim":
      if (f.hardFail === undefined) return "not_confirmed"                           // P11, P12
      switch (f.hardFail) {
        case "number": return "number_order"                                         // P13
        case "claim_word": case "gap": case "role_noun": case "borrowed_name":
        case "posting_term": case "support_inflation": case "completion_word":
        case "unsourced_quote": return "unsupported_terms"                           // P4–P10, P15
        case "names_target": return "names_target"                                   // unreachable today (R2-6)
        default: return assertNever(f.hardFail)
      }
    default: return assertNever(f.reason)
  }
}
export const TERMS_CAUSES: ReadonlySet<BlockedClaimCause> = new Set(["unsupported_terms", "number_order", "no_fact"])
```

**Exhaustive table of the 15 return paths** (`checkLine`, `document-claims.ts` at `3d36603b`):

| # | Line | Trigger | `reason` | `hardFail` | `unsupported` holds | **Cause** | Terms persisted |
|---|---|---|---|---|---|---|---|
| P1 | 448 | Email, phone or contact line | `contact_detail` | — | `[]` | `contact_detail` | **No** (NULL) |
| P2 | 449 | Fact ID not in the approved version | `unknown_fact` | — | `[]` | `unknown_fact` | **No** (NULL) |
| P3 | 450 | Letter names the employer or role title | `names_target` | `names_target` | `[]` | `names_target` | **No** (NULL) |
| P4 | 456 | Quotation no source backs (R19) | `unsupported_claim` | `unsourced_quote` | `[span]`, raw sentence or NFC envelope | `unsupported_terms` | Yes (usually dropped by the 120 cap) |
| P5 | 470 | Completion word outside the quoted direction (R11) | `unsupported_claim` | `completion_word` | `[word]` | `unsupported_terms` | Yes |
| P6 | 475 | ATS gap keyword not in the cited facts | `unsupported_claim` | `gap` | `[keyword]`, ATS form | `unsupported_terms` | Yes |
| P7 | 477 | Role noun not in the cited facts | `unsupported_claim` | `role_noun` | `[word]`, `normaliseForAts` form | `unsupported_terms` | Yes |
| P8 | 481 | Posting name not in the cited facts | `unsupported_claim` | `borrowed_name` | `[word]`, `matchedWords` form | `unsupported_terms` | Yes |
| P9 | 483 | More than 2 posting terms, or one in a non-prose line | `unsupported_claim` | `posting_term` | tokenise values | `unsupported_terms` | Yes, with count |
| P10 | 489 | Bigger verb than the support-verb facts (R8) | `unsupported_claim` | `support_inflation` | `[verb]`, tokenise value | `unsupported_terms` | Yes |
| P11 | 504 | Reword: every word supported, numbers fit, not judged supported | `unsupported_claim` | — | `[]` | `not_confirmed` | **No** (NULL) |
| P12 | 506 | Reword with an added scope verb, not judged supported | `unsupported_claim` | — | scope verbs | `not_confirmed` | **No** (NULL). The scope verbs are discarded |
| P13 | 506 | Numbers not all from one fact, in order (CR4-01) | `unsupported_claim` | `number` | every number of `checked` | `number_order` | Yes (numbers), with count |
| P14 | 508 | Claim words, no cited fact | `no_fact` | — | tokenise values (≥1) | `no_fact` | Yes, with count |
| P15 | 509 | Claim words missing from the cited facts | `unsupported_claim` | `claim_word` | tokenise values | `unsupported_terms` | Yes, with count |

"Yes" means the column is non-NULL. The list can still be empty (`'{}'`, count 0) when nothing
locates, for example a reordered gap keyword, or a P4 sentence over 120 units. The web then shows
the kind's message and the claim with no list. OD-1's "terms shown" means "when any locate".

**Why no decision can change.**
1. **The order of calls.** `describeBlock` runs only after `validateDocument` has returned `ok:false`,
   and after the service has already decided between a block and `markFailed("provider_error")`
   (`letterBlocksOnlyOnUnjudged`). Its output goes only to `markBlocked`. Nothing feeds back into
   validation, trimming, the meaning check, fallbacks or `hardFailCounts`.
2. **No validator file is edited.** `document-claims.ts`, `company-direction.ts`, `contact-detail.ts`,
   `meaning-check.ts` and `line-text.ts` stay byte-identical, so `ok`, `reason`, `claim`, `unsupported`
   and `hardFail` are unchanged by construction (AC 7.1–7.3).
3. **The only shared file touched is `claim-check.ts`**, and only by the refactor of `tokenise` into
   `claimSpans` with identical tokens. The tokeniser-equivalence test proves this over every fixture
   line. Every existing validator and claim-check test runs unedited.
4. **The mapper cannot fail a block.** It reads two fields, is total (`assertNever`) and allocates
   nothing that can throw. `locateTerms` runs inside `try`, and its catch returns
   `{ terms: [], moreTerms: 0 }`. A locator bug costs the list, never the block, and never turns a
   block into `markFailed`.
5. **The compiler and the census close the gaps.** A new `ClaimFailureReason` or `HardFailCode` member
   is a compile error in the `switch`. A new `ok:false` path *without* `hardFail` would silently become
   `not_confirmed`. The path census (QA, `blocked-claim.spec.ts`) catches that case. It drives one
   input per P1–P15 through `validateDocument`, asserts the pre-change
   `ok`/`reason`/`claim`/`unsupported`/`hardFail`, the cause, and whether terms are null. It also counts
   `checkLine`'s `return {` / `return unsupportedClaim(` sites, so a 16th path fails until someone adds
   its row (AC 7.4).

**Why `not_confirmed` covers both P11 and P12, and why it never shows a list.**
- The validator's distinction is "the judge did not confirm". For P12, the scope verb is why the
  judge was *needed*, not proof the claim is false.
- Showing "led" would invite the Candidate to add a fact, and OD-1 forbids that.
- P11 and P12 can occur with no cited fact, so the copy must not assert that facts were cited.

#### D2a: terms persisted only for the three terms kinds

OD-1 requires that `contact_detail`, `names_target`, `unknown_fact` and `not_confirmed` never carry
terms, even when the validator returned some (P12 returns scope verbs). There are four layers. Each
one alone is enough.

| Layer | Where | Rule |
|---|---|---|
| L1, producer | `blocked-claim.ts` `describeBlock` | `const cause = blockedClaimCause(f); const located = TERMS_CAUSES.has(cause) ? safeLocate(f.claim, f.unsupported, cause) : null`. It returns `{ claim, cause, terms: located?.terms ?? null, moreTerms: located?.moreTerms ?? null }`. `locateTerms` is never called for a no-terms kind, so `f.unsupported` is not read. |
| L2, database | 0039 `application_blocked_claim_terms_kind` | `(blocked_claim_terms is not null) = coalesce(blocked_claim_cause in ('unsupported_terms','number_order','no_fact'), false)`. A write of terms (even `'{}'`) for any other cause, or with no cause, fails `23514` and the transaction rolls back. |
| L3, wire | `documents.service.ts` `summaryOf` | It emits `blockedClaimTerms` and `blockedClaimMoreTerms` only when the column is non-null. By L2 that is only for a terms kind, so for the other four kinds **the keys are absent from the response**. |
| L4, web | `entities/application/api` `toApplication` | `terms: TERMS_CAUSES.has(cause) ? wire.blockedClaimTerms ?? [] : []` and the same for `moreTerms` → 0. `DocumentBlockedAlert` renders the label, list and overflow line only when the kind is a terms kind **and** `terms.length > 0` (overflow: `moreTerms > 0`). For `contact_detail`, `names_target`, `unknown_fact`, `not_confirmed` and the fallback (null or unknown cause), the web never renders a list, whatever the response holds. |

Tests: P12 and P11 census rows assert `terms === null`. A repository int test asserts that writing
`cause = 'not_confirmed', terms = '{}'` raises `23514` naming `application_blocked_claim_terms_kind`.
A `summaryOf` unit test asserts the keys are absent for each no-terms kind. A web component test
feeds `{ blockedClaimCause: "not_confirmed", blockedClaimTerms: ["led"], blockedClaimMoreTerms: 3 }`
and asserts that no list or overflow line renders. That payload is valid by the contract, as D5
explains, which is why L4 exists.

#### D3: storage and migration

Migration **`0039-blocked-claim-cause.ts`**, next after `0038-lead-pipeline`. If another migration
lands first, renumber at merge (D19).
- It is frozen, pure SQL, one transaction and DDL only, so FORCE RLS stays on.
- It calls `recordSchemaMarker(db, "0039-blocked-claim-cause")`.
- Also add the marker to `SCHEMA_MARKERS` and the entry to `migrationsFor`.
- Add the three columns to `ApplicationTable`:
  - `blocked_claim_cause: BlockedClaimCause | null`;
  - `blocked_claim_terms: string[] | null`, typed like `override_violated_rules`;
  - `blocked_claim_more_terms: number | null`.
- Move `qa-migration-numbers.spec.ts` to end at 0039.

```sql
alter table application
  add column blocked_claim_cause text
    constraint application_blocked_claim_cause_check check (blocked_claim_cause in (
      'unsupported_terms','number_order','no_fact',
      'contact_detail','names_target','unknown_fact','not_confirmed')),
  add column blocked_claim_terms text[],
  add column blocked_claim_more_terms integer
    constraint application_blocked_claim_more_terms_check check (blocked_claim_more_terms >= 0),
  -- terms and count travel together
  add constraint application_blocked_claim_terms_pair check (
    (blocked_claim_terms is null) = (blocked_claim_more_terms is null)),
  -- terms exist exactly for the three terms kinds (D2a L2); no cause ⇒ no terms
  add constraint application_blocked_claim_terms_kind check (
    (blocked_claim_terms is not null)
      = coalesce(blocked_claim_cause in ('unsupported_terms','number_order','no_fact'), false)),
  -- a cause only on a blocked row: with application_blocked_pair this means state = 'documents_blocked'
  add constraint application_blocked_claim_cause_blocked check (
    blocked_claim_cause is null or blocked_document is not null),
  add constraint application_blocked_claim_terms_bound check (
    blocked_claim_terms is null
    or (cardinality(blocked_claim_terms) <= 20 and array_position(blocked_claim_terms, null) is null));
```

- **`coalesce` matters.** Without it, `null in (…)` is NULL, the CHECK passes, and a row with terms
  and no cause would be allowed.
- **`fallback` is not a value.** It is what the web renders for a NULL cause. Every existing row is
  NULL, and so is every row blocked by an older image.
- **Why the cause is not also tied to `blocked_claim`.** `deleteDetailsLocked` nulls `blocked_claim`
  but keeps `blocked_document`. If an image from before the epic ran during a rollback, it would not
  null the cause, and a `cause ⇒ blocked_claim` CHECK would make its deletion fail. Coupling to
  `blocked_document` keeps the old image's deletion working. The new `summaryOf` also guards
  `details_deleted_at`.
- **Names.** Every column has the `blocked_claim_` prefix of the paragraph it describes. None collides
  with `blocked_reason`, `blocked_sub_reason`, `blocked_detail`, `blocked_at` or `blocked_question`,
  which all belong to the submission block. "Cause" is used because `reason`, `detail`, `failure` and
  `kind` are taken.
- **Types.** `text` with a named CHECK, not a Postgres enum, so adding a kind is one constraint swap
  (the 0030 pattern). `text[]` follows `override_violated_rules`, and the count is an `integer`.
- **Nullability.** All nullable, with no default and no backfill. Each CHECK passes on one scan of a
  small table.
- **Caps in the database:** at most 20 elements, no null element. Per-term length (≤120) and non-empty
  elements are enforced in code and in the contract. `markBlocked` is the only writer.
- **Atomic write.** `markBlocked(id, version, kind, block: BlockedClaim, at)`, where
  `BlockedClaim = { claim: string; cause: BlockedClaimCause; terms: string[] | null; moreTerms: number | null }`.
  Inside the existing `tenant.run`, after `lockLive`, **one** UPDATE sets `state`,
  `career_profile_version`, `blocked_document`, `blocked_claim`, `blocked_claim_cause`,
  `blocked_claim_terms`, `blocked_claim_more_terms`, `failure = null` and `updated_at`. A new block
  overwrites all of them together, and writes NULL terms when the new cause is a no-terms kind
  (AC 8.1).
- **Clearing.**
  - `recordDocuments` nulls all five.
  - `startGenerating` nulls all five (D4).
  - `deleteDetailsLocked` nulls the three next to `blocked_claim` (AC 8.4; manual deletion and expiry).
  - `markPaused` and `resetInterrupted` touch only `generating` rows, where the columns are already
    null. `markFailed` cannot touch a blocked row (R2-8). None of them needs a change.
- **Read rule.** `summaryOf` emits `blockedClaimCause` only when
  `row.blocked_claim_cause !== null && row.state === "documents_blocked" && row.details_deleted_at === null`.
  It emits the terms and count under the same condition, and only when they are non-null (D2a L3).
  Otherwise it omits the keys.

#### D4: the Generate-again fix (OD-2)

**Mechanism: clear all five block columns in `startGenerating`'s one UPDATE. `application_blocked_pair` stays as it is.**

```ts
.set({ state: "generating", failure: null, blocked_document: null, blocked_claim: null,
       blocked_claim_cause: null, blocked_claim_terms: null, blocked_claim_more_terms: null, updated_at: at })
```

- **Why not relax the constraint.** The pair constraint is the AC 8.2 invariant. Relaxing it would let
  a stale paragraph ride into `generating` and then, through `markPaused` or `markFailed` (neither
  clears), into other states. Clearing happens under the same row lock and in the same transaction as
  the state change. For rows coming from the other three states, it is a no-op.
- **Reversibility.** Code only. **Easy.**
- **Existing rows** (the owner's Reddit Application is the acceptance case) keep their paragraph with a
  NULL cause. They show `reason.fallback` with the claim, and become regenerable as soon as the new
  api runs.
- **Side effect, accepted.** If the cost pause stops a Generate again, the row goes
  `documents_blocked → prepared`, because `markBlocked` already deleted the documents.
- **Sequencing.**
  - First backend commit, red test first. Its first form clears only `blocked_document` and
    `blocked_claim` and does not depend on 0039, so it can be cherry-picked as a hotfix.
  - The 0039 commit extends the same `.set`.
  - **Caveat (R2-9):** the two-column form is valid only before the epic's api has written a cause.
    Once a row holds a cause, clearing `blocked_document` without the cause violates
    `application_blocked_claim_cause_blocked`.
- **Regression tests the QA gate must run** (`pnpm --filter ./apps/api test:int -- test/documents.int-spec.ts`; all new, none edits an existing expectation):
  1. *Repository, red first.* `startGenerating` from `prepared` → `markBlocked(…, { cause: "unsupported_terms", terms: ["x"], moreTerms: 0 }, …)` → `startGenerating` returns `true`. The row is `generating` with all five columns null. Without the fix it throws `23514` naming `application_blocked_pair`, and the gate records that it saw it red.
  2. *HTTP end to end.* Block a cover letter, queue `GOOD` + `supportAll()`, then `POST …/documents/generate` returns **202**, not 500, and `settled()`. The detail is `documents_ready`, with `blockedDocument: null`, `blockedClaim: null` and none of the three new keys.
  3. *A block replaces a block (AC 8.1).* Block A (`unsupported_terms`, terms), then Generate again into block B (`not_confirmed`). The detail shows B's paragraph and cause, and **no terms keys**: the DB holds NULL terms, not A's.
  4. *Pause from blocked.* A Generate again while cost-paused ends in `prepared`, with no block fields and no model request.
  5. *Reddit case.* A row seeded `documents_blocked` with `blocked_claim` and a NULL cause, as from before the release, regenerates with 202.

#### D5: contract and deploy order

These fields are added to `applicationSummarySchema`, so they reach all six embedding schemas
(detail, list item, `createApplicationResponseSchema`, `submissionListRowSchema`, the submission
detail at `submission.ts:227`, and the summary itself). Contract version **v1.30.0**, renumbered at
merge per D19.

```ts
export const BLOCKED_CLAIM_CAUSES = [
  "unsupported_terms", "number_order", "no_fact",
  "contact_detail", "names_target", "unknown_fact", "not_confirmed",
] as const
export const blockedClaimCauseSchema = z.enum(BLOCKED_CLAIM_CAUSES)       // api typing + web narrowing; NOT on the wire
export type BlockedClaimCause = z.infer<typeof blockedClaimCauseSchema>
export const BLOCKED_CLAIM_TERMS_CAUSES = ["unsupported_terms", "number_order", "no_fact"] as const satisfies readonly BlockedClaimCause[]
export const BLOCKED_CLAIM_TERMS_LIMIT = 20
export const BLOCKED_CLAIM_TERM_MAX = 120

// in applicationSummarySchema (stays .strict()):
/** v1.30.0: why the paragraph was blocked. One of BLOCKED_CLAIM_CAUSES today; a client must treat any other string as unknown (fallback). Absent or null: blocked before v1.30.0, or not blocked. */
blockedClaimCause: z.string().regex(/^[a-z][a-z_]{0,39}$/).nullable().optional(),
/** v1.30.0: the failing words or numbers as written, in paragraph order. Present only with a terms cause (unsupported_terms, number_order, no_fact); may be empty. */
blockedClaimTerms: z.array(z.string().min(1).max(BLOCKED_CLAIM_TERM_MAX)).max(BLOCKED_CLAIM_TERMS_LIMIT).nullable().optional(),
/** v1.30.0: located terms beyond the first 20. Present exactly when blockedClaimTerms is present. */
blockedClaimMoreTerms: z.int().min(0).nullable().optional(),
```

- **Allowed cause strings (v1.30.0):** `unsupported_terms`, `number_order`, `no_fact`,
  `contact_detail`, `names_target`, `unknown_fact`, `not_confirmed`. `fallback` is **not** a wire
  value.
- **An unknown cause from a newer api, in a web build that has this contract.** The wire type is a
  bounded string, so a value such as `"some_future_kind"` passes the schema and the strict response
  parses. `.strict()` rejects unknown *keys*, never unknown *values* of a known key. `toApplication`
  narrows with `blockedClaimCauseSchema.safeParse(...)`, and a failure becomes `cause: null`. The alert
  then renders `reason.fallback`, the claim, **no list** (L4 zeroes the terms for a null cause), and
  Generate again. It never throws, and no other Application in a list is affected. Had the wire used
  `z.enum`, one new kind would fail every list response containing it, as EPIC-0011's `offer`
  Outcome did.
- **No cross-field refine on the wire.** "Terms only with a terms cause" is guaranteed by the producer
  (L1–L3) and enforced by the consumer (L4), not by a zod refine. A newer api may legitimately make a
  new kind a terms kind, and an older web must still parse that response.
- **Absent and null are equivalent** (AC 6.4). The new web renders correctly against an older api that
  never sends the keys (AC 6.5). **The api omits null keys**, so the keys appear only on Applications
  blocked by the new api, and terms keys only for terms kinds.
- **A web build from before this epic** (strict schema without the keys) fails to parse any response
  that carries a key. That is why the deploy order is fixed.
- **Deploy order (required):**
  1. Publish the **web** bundle that knows the optional keys and has the 7 reason slots and the fallback.
  2. `docker compose up migrate` (0039).
  3. `docker compose up -d api worker` (compose starts the api only after `migrate` completes). The worker does not read the columns.
- **Residual risk.** A tab still running the old bundle breaks on a newly blocked Application until it
  is reloaded. Omission limits this to new blocks. The release note says "reload open Eve tabs".
  QUESTION[devops] (non-blocking, carried over): confirm where the web bundle is published and that
  it is live before step 3.
- **Rollback** is image-only: the api first, then the web. There is no `down` in production.
  - An old image boots, because the extra marker is ignored. It ignores the columns, and its
    `markBlocked` writes no cause, which shows as the fallback.
  - The old image's `deleteDetailsLocked` still works (D3 note).
  - Rolling back to a **pre-epic** image restores the Generate-again defect for every blocked row.
  - Rolling back to the **two-column hotfix** image fails Generate again only for rows the epic's api
    blocked (R2-9).
  - **The rollback target after the epic ships is therefore the epic's previous good image, not the
    hotfix.**
  - A stale cause next to a newer paragraph is impossible.
- **Shared bounds.** The api's capping and the schema use the same constants. Raising one is a
  web-first change.

#### D6: caps and behaviour beyond them (unchanged)

- **Count.** At most 20 terms are stored and shown. Beyond that, the first 20 by position are kept and
  `moreTerms` = distinct located terms − 20. The web shows the overflow line when `moreTerms > 0` and
  the kind is a terms kind (AC 1.6).
- **Length.** At most 120 UTF-16 units per term. A longer located term is left out and **not counted**
  (AC 1.4, R2-10). Under OD-1, that is most P4 (`unsourced_quote`) values: `unsupported_terms` then
  shows the message and the claim with no list. The kind 1 copy must therefore read true with no list.
- **Never truncated.** A stored term is always a whole located term.
- **Worst case:** 20 × 120 = 2,400 units per row. The locator is linear-ish in a line of at most 600
  characters, and no `RegExp` is built from model text, so there is no ReDoS surface. The DB CHECK is
  a backstop: a write past 20 terms is a bug signal and rolls back.

#### D7: RLS, logging, escaping (unchanged)

- **RLS.** The columns sit under FORCE RLS `application_candidate`, with table-level grants re-applied
  by `migrate`. No policy or grant change.
- **Logging and egress.** No logger call, event field or metric carries the cause, the terms or the
  count. The daily summary, the sender and the worker do not select the columns. A QA guard test
  restricts where the names appear:
  - column names: only under `db/`, `documents/`, `records/details-deletion.ts` and the 0039 file;
  - contract names: only under `packages/contracts`, `apps/web/src/entities/application`,
    `components/application-record` and `pages/application-detail`.
- **Escaping.** The terms are untrusted model output, stored raw.
  - They are rendered only as React text nodes, each wrapped in `<bdi>`.
  - No `dangerouslySetInnerHTML`, Markdown, URL, class, style, `RegExp`, `title` or `aria-label`
    interpolation. An accessible name that needs a term uses `aria-labelledby`.

#### Tests removed or rewritten by OD-1 (QA and Engineer checklist)

- **Delete:**
  - every case that expects the causes `unsourced_quote`, `goal_completion` or `role_overstated`, in the mapper, the census, the contract enum, the DB CHECK and the web alert;
  - every copy-slot test for `reason.unsourcedQuote`, `.goalCompletion` and `.roleOverstated`;
  - every Gherkin scenario for those kinds.
- **Rewrite expectations:**
  - P4, P5 and P10 → `unsupported_terms`, terms non-null;
  - P11 and P12 → `not_confirmed`, terms and count NULL, keys absent on the wire.
- **Add:**
  - a contract test that `blockedClaimCauseSchema` has exactly the 7 values, and that `applicationSummarySchema` accepts an unknown cause string and keeps rejecting an unknown key;
  - a DB test that `blocked_claim_cause = 'goal_completion'` fails `application_blocked_claim_cause_check`;
  - the D2a layer tests;
  - a web test that an unknown cause renders the fallback with no list.

### Data flow

1. **A generation blocks.** `generate` runs the trims, the meaning check and `validateDocument`, all
   unchanged. On a failure that becomes a block, the service calls `describeBlock(validation)`:
   - the cause comes from `(reason, hardFail)`;
   - for a terms kind, the terms are located, ordered, de-duplicated and capped;
   - for the other four kinds, terms and count are `null` and `unsupported` is never read.

   `markBlocked` writes everything with the state change in one UPDATE and deletes the
   `tailored_document` rows, and the service removes the files. Nothing new is logged.
2. **The Candidate opens the Application.** `GET /v1/applications/:id` → RLS-scoped `findApplication` →
   `summaryOf` emits the cause when set, and the terms and count only when non-null → strict web parse
   → `toApplication` narrows the cause (unknown → null) and zeroes the terms for a no-terms or null
   cause → the alert shows `reason.<cause>` or `reason.fallback`, the claim when stored, and the list
   only for a terms kind with at least one term.
3. **Generate again.** `POST …/documents/generate` → `startGenerating` moves the row to `generating`
   and clears all five block columns in one UPDATE → the alert unmounts → `recordDocuments`,
   `markBlocked` (a new, complete block), `markFailed` or `markPaused`. Details deletion or expiry runs
   `deleteDetailsLocked`, which clears the three new columns and `blocked_claim`.

### Scalability and constraints

Nothing here is load-sensitive: one pure pass per block, and three columns on a row that is already
read. The first thing to give is list payload size. `GET /v1/applications` (up to 500 rows) grows by
at most about 2.4 kB per blocked row of a terms kind. The fix, if it is ever needed, is to send terms
on the detail only. At 10x users nothing changes. The real limit is semantic: a cause is only as
precise as `reason` + `hardFail`. Every new validator path needs a deliberate row in D2, and the
exhaustive switch plus the census enforce that. The locator cannot find terms a matcher reordered or
stemmed. Those blocks show the right message with no list, which is honest but less helpful.

### Hard-to-reverse decisions

- **Column names** `blocked_claim_cause`, `blocked_claim_terms`, `blocked_claim_more_terms`, and
  **contract names** `blockedClaimCause`, `blockedClaimTerms`, `blockedClaimMoreTerms`. Renaming a
  field of a strict schema embedded six times takes a two-release, web-first change.
- **The 7 stored cause values.** Renaming or merging one needs a data migration plus web
  compatibility. Adding one is cheap: one CHECK swap, and older webs show the fallback. OD-1 fixes
  the set, so splitting kind 1 by hard-fail code later would mean storing `hardFail` (deferred), not
  re-deriving old rows.
- **Terms only for three kinds, enforced by the DB.** Making a fourth kind a terms kind needs a CHECK
  swap and copy, and old rows of that kind have NULL terms (they show no list, which is acceptable).
- **Storing model-written terms on the Application.** New retained data at the sensitivity of
  `blocked_claim`, under the same RLS and the same deletion and expiry path.
- **The coupling `cause ⇒ blocked_document`.** Every future writer that leaves `documents_blocked` must
  clear the cause, or its UPDATE fails. This is intended: a forgotten clear becomes a loud error
  instead of a lying alert. It is also why the two-column hotfix must not be the rollback target
  (R2-9).
- **Contract bounds 20 / 120 and the cause regex.** Raising them is a web-first deploy.
- **The kind is not computed inside the validator.** If a new path ships without `hardFail`, it
  degrades to `not_confirmed`, whose copy is true but vague. The census exists to catch exactly this.

### What this design defers

- Showing every failing paragraph (the validator stops at the first).
- Storing `hardFail` for reporting ("Block-reason reporting" backlog).
- Locating reordered or stemmed gap keywords, dotted acronyms and NFD quotations.
- Pointing at the exact contact detail, or saying whether the employer or the role matched.
- Narrowing `number_order` to the out-of-order numbers.
- Backfilling old rows (impossible), and any change to the daily summary, the `/documents` table or
  `C-DOC-7`.
- A non-strict web parsing policy, which would remove the deploy-order dependency for every additive
  field.

### Public routes changed

`no`. `/applications/:id` is behind auth, and its route and client-side rendering are unchanged. The
responses of `GET /v1/applications`, `GET /v1/applications/:id`, the submission lists and
`POST /v1/applications` gain three optional fields. `POST …/documents/generate` from
`documents_blocked` goes from a 500 to its documented 202. SEO stays skipped.

### TL;DR for downstream agents

Base: worktree `origin/main` `3d36603b`. `document-claims.ts` is untouched. The new pure
`documents/blocked-claim.ts` maps each of the 15 `ok:false` paths to one of OD-1's seven stored
causes: `reason` first, then `hardFail` inside `unsupported_claim`, and no `hardFail` means
`not_confirmed`. `fallback` is a NULL or unknown cause, never stored. Terms are located as written
(through `claim-check.writtenClaims`, same tokenise pass) and persisted **only** for
`unsupported_terms`, `number_order` and `no_fact`. The other four kinds store NULL terms, enforced by
a CHECK, and the api omits the keys. Migration 0039 adds three columns, written in one UPDATE with
`blocked_claim`. `startGenerating` now clears all five block columns, which fixes Generate again.

- **Engineer:** ship the Generate-again fix first, red test first. Never edit `document-claims.ts`.
  `describeBlock` must not call `locateTerms` for a no-terms kind and must never throw. Delete every
  test that names `unsourced_quote`, `goal_completion` or `role_overstated` as a kind.
- **DevOps:** deploy web → `migrate` (0039) → api and worker. Roll back by image only (api, then web),
  with no `down`, and never roll back to the two-column hotfix image after the epic has blocked rows.
- **Security:** terms are untrusted model output. Render them only as text nodes in `<bdi>`, cap them
  at 20 × 120, never log, email or summarise them, and never build a `RegExp` from them. RLS is
  unchanged.
