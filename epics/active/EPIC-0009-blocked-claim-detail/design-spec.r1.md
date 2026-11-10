# EPIC-0009 Blocked claim detail: design spec, revision 1

Inputs: `prd.md` plus the revision 1 changes from the orchestrator (seventh failure kind `meaning_unconfirmed`; the Generate-again defect in scope; term label honesty), `architecture.md` (Decision 2 cause table, Decision 3 BLOCKER on `startGenerating`, Decisions 4 and 5 contract and caps), `gherkin/blocked-claim-detail.feature`, `run-brief.md`, `design-spec.md` (revision 0), EPIC-0001 `design-spec.r4.md` (`C-DOC-3`, `C-DOC-7`, `C-DOC-13`, `C-DOC-14`), `DESIGN.md`.

Code baseline: the worktree at **`origin/main` `3d36603b`**. Files read: `apps/api/src/documents/document-claims.ts` (`checkLine` lines 440 to 510, `HardFailCode` lines 14 to 24, `unsupportedClaim` line 530), `apps/api/src/career-profile/claim-check.ts` (`supportInflationVerb` line 294, `postingTermsIn` line 385, `unsupportedScopeVerbs` line 399, `numbersIn` line 448), `apps/api/src/documents/company-direction.ts` (`completionWordIn` line 84, `unsourcedQuotationIn` line 244), `apps/api/src/documents/documents.service.ts` (`generateDocuments` lines 206 to 221, `checkMeaning` line 227, block decision lines 429 to 438), `apps/api/src/documents/documents.repository.ts` (`startGenerating` line 348), `apps/api/src/db/migrations/0005-applications-documents.ts` line 38, `apps/web/src/components/application-record/ui/document-blocked-alert.tsx`, `apps/web/src/features/generate-documents/ui/generate-documents-button.tsx`, `apps/web/src/features/generate-documents/model/use-generate-documents.ts`, `apps/web/src/shared/lib/action-failed.ts`, `apps/web/src/pages/application-detail/ui/application-detail-page.tsx` lines 257 to 270.

Scope: one existing component, the `C-DOC-3` alert on the existing Application detail page (`/applications/:applicationId`). **No new route, page, section, navigation item, dialog, link or action.** The page shell, header, breakpoints and the grid below the alert are unchanged. "Generate again" (`C-DOC-13`) and its error toast (`C-ERR-2`) are existing UI and keep their copy.

### Revision 1

| # | Change | Why (code or PRD evidence) | Sections touched |
|---|---|---|---|
| R1-1 | Baseline moved from `feat/apply-anyway` `1df47755` to `origin/main` `3d36603b`. File references re-cited. | Revision 0 was written 533 commits behind main. Main's validator has `hardFail` codes and a meaning check. | Inputs, all code references |
| R1-2 | **New failure kind `meaning_unconfirmed`** and new slot `application.blocked.reason.meaningUnconfirmed`. Same layout as the term-free kinds: title, reason, claim. **No term list, no overflow line**, even when the API sends terms. | PRD r1. `checkLine` returns `unsupportedClaim(line, [])` with no `hardFail` for a line that passed the word check but was never confirmed by the meaning check (`document-claims.ts` line 504). The check may have said no, or not run at all (`checkMeaning` returns `failed: true`, line 225 comment). | Flows, blueprint, anatomy, feedback matrix, copy slots, worst-case data |
| R1-3 | **Term-list label made neutral.** `terms.label.*` must not say "no fact supports", "unsupported", "missing" or "not in your Career Profile". It says only that these are the words or numbers the check stopped on. | Under `unsupported_terms`, three hard-fail codes return a word the cited facts may contain: `support_inflation` returns the line's first verb (`claim-check.ts` line 297), `completion_word` checks a closed word list with no support test (`company-direction.ts` line 86), and `unsourced_quote` returns a whole sentence (`company-direction.ts` line 244). Only `claim_word`, `gap`, `role_noun`, `borrowed_name`, `posting_term` and `no_fact` guarantee the term is absent from the cited facts. The stored cause does not say which code fired, so the label has to be true for all of them. | Copy slots, anatomy |
| R1-4 | `reason.unsupportedTerms` describes what the text **claimed**, not which words are missing: the passage said something the facts it cites don't back up. It **must not tell the Candidate to add the word to their Career Profile** (revision 0 allowed that). | Adding "achieved" to a fact does not release a `completion_word` block, and adding a verb does not release `support_inflation` while every cited fact still opens with a support verb. Advice to add a fact would be false for those codes. | Copy slots |
| R1-5 | **No reason message names "Generate again", says "try again", or promises a result.** Revision 0 allowed naming the button. | The Generate-again defect: `startGenerating` moves `documents_blocked` to `generating` without clearing `blocked_document`, which breaks CHECK `application_blocked_pair` (`0005` line 38). Until the backend fix lands, every press fails. Copy inside the alert must stay true whether the retry works or not. | Copy slots (shared rules), UX flows |
| R1-6 | **What the page shows when Generate again fails** is now specified. It reuses existing UI: the button returns to idle, the existing `C-ERR-2` toast shows, and the alert stays exactly as it was. No new slot. | `useGenerateDocuments` `onError` calls `toastActionFailed("generate the documents")`, which shows "Couldn't generate the documents. Nothing changed. Try again." The state does not change, so "Nothing changed" is true. | Flows (Journey D), feedback matrix, interaction patterns, accessibility |
| R1-7 | Overflow: `terms.overflow.uncounted` **retired**. The API always sends a count (`blockedClaimMoreTerms`, non-null whenever a cause is stored, architecture Decision 5). The overflow line now has to make sense on its own, because it can render with no list. That happens when every located term is longer than 120 characters. | Architecture Decision 5: a term over 120 UTF-16 units is not stored but is counted in `more_terms`. | Copy slots, worst-case data, anatomy |
| R1-8 | The blocked text is called by a **neutral noun**, not "paragraph", in every slot. | A resume block is a summary line, bullet, skills line, heading or education line, not a paragraph. Only a cover-letter block is a paragraph. Copy takes `{document}` only. | Copy slots (shared rules), `claim.label` |
| R1-9 | Kind decides the list: the never-list kinds are now `contact_detail`, `names_target`, `unknown_fact`, **`meaning_unconfirmed`** and fallback. | Architecture step 2 ("Frontend data flow") shows a term list for `meaning_unconfirmed` (scope verbs such as "led"). That conflicts with PRD r1. Raised as Open design question 4. The design does not depend on its outcome. | Anatomy, render rule, Open design questions |
| R1-10 | Wireframe correction: "Generate again" renders as the `outline` button variant (`isRetry`), not filled. It is still the one action. | `generate-documents-button.tsx` line 26. | Wireframes |
| R1-11 | Long term token: a term over 32 characters (realistically only `unsourced_quote`) uses the 10px radius instead of full, so wrapped text never runs into a pill's curved end. | Contract allows terms up to 120 characters (Decision 4). Raised as Open design question 5 against DESIGN.md rule 7. | Term token look, worst-case data |
| R1-12 | Slot ID crosswalk to the Gherkin's `<copy:…>` placeholders added. | Gherkin uses `blocked.reason.unsupported_terms` style IDs. The deck keys follow this spec. | Copy slots |

Kept from revision 0 unchanged: a separate labelled term list, not marking inside the paragraph; a reason message per kind plus a fallback; the claim shown as a label above a quote in foreground ink; `C-DOC-7` badge unchanged; the 375px and 1280px behaviour; accessibility; empty and overflow handling (overflow amended by R1-7).

### UX flows

**Prerequisite.** Signed in as the owning Candidate (row-level security, PRD AC 8.5). The Application is in `documents_blocked`. The alert renders only in that state. The API's read rule sends cause, terms and count only then (architecture Decision 3, AC 8.2).

**Journey A: a block with failing terms (`unsupported_terms`, `no_fact`, `number_order`). Happy path.**
1. The Candidate opens the Application from `/documents`, Home's "Needs you", or the daily email link. Route unchanged.
2. The header badge reads "Document blocked" (`C-DOC-7`, unchanged).
3. Below the header (and below Submission evidence when it exists), the destructive alert shows the title, the reason message for this kind, a labelled list of the flagged terms, an overflow line if needed, then the blocked text in full under its label.
4. The Candidate reads the list ("remote") and sees what stopped the document without scanning the text. The text sits underneath for context.
5. The Candidate decides what to do. If the word is true and their Career Profile lacks it, they go to `/profile` by the existing navigation (the alert adds no link and gives no "add it" instruction, R1-4). If the model made it up, they press the existing "Generate again" below the alert.
6. They press "Generate again" and the request succeeds. The badge turns to "Generating" (`C-DOC-6`), the status line `C-DOC-14` shows, and the alert unmounts because the state left `documents_blocked`. On success the documents appear. On a new block the alert comes back with the new kind, terms and text together (AC 8.1). Nothing from the old block survives.

**Journey B: a block with no terms (`contact_detail`, `names_target`, `unknown_fact`, `meaning_unconfirmed`).**
1 to 2 as Journey A.
3. The alert shows the title, the reason message for the kind, and the blocked text. There is no term list and no overflow line (AC 3.1, 4.1, 5.1, and PRD r1 for `meaning_unconfirmed`).
4. The reason message says what happened. For `contact_detail`, `names_target` and `unknown_fact` it says nothing about a missing fact. For `meaning_unconfirmed` it says Eve couldn't confirm the text means what the cited facts say. It names no missing word or fact and does not ask the Candidate to add one.
5. Next step: "Generate again", which the Candidate finds as the only button below the alert. The copy does not point to it (R1-5).

**Journey C: an Application blocked before this release (most common failure path for old data).**
1 to 2 as Journey A.
3. No cause is stored. The alert shows the title, the fallback message, and the blocked text if one is stored (AC 6.1). With no stored text it shows the title and fallback only (AC 6.2).
4. "Generate again" behaves as in Journey A or D.

**Journey D: "Generate again" fails (in scope from revision 1).**
1. The Candidate presses "Generate again". The button shows a spinner, reads "Starting…" (existing), is disabled and `aria-busy`. The alert stays.
2. The request fails: a network error, a 5xx, or today's constraint violation from the defect.
   - The button returns to "Generate again", enabled. Focus stays on it.
   - The existing `C-ERR-2` error toast appears in the polite toaster region: "Couldn't generate the documents. Nothing changed. Try again."
   - The alert, badge, cause, terms and blocked text stay **exactly as they were**. Nothing is cleared or greyed out, and no extra line is added inside the alert. The state never changed, so the alert is still true and "Nothing changed" is true.
3. The request is refused for missing contact details. The existing inline `C-DOC-30` message with the `C-DOC-31` link shows under the button, as today.
4. The request succeeds but generation later fails. The state becomes `documents_failed`, the blocked alert unmounts, and the existing `FailureAlert` with its failure-specific copy and "Generate again" replaces it. That includes the R16 case where the meaning-check call itself fails on a cover letter: it is reported as a provider error, not a block.
5. The request succeeds but another run is already in progress (`startGenerating` returns false). The response is the current summary, and the page shows whatever state that is. No error.

**Dependency (not UI).** With the defect unfixed, step 2 repeats on every press, so `C-ERR-2`'s "Try again" never works from a blocked Application. The design depends on the backend fix the architecture names (clear `blocked_document`, `blocked_claim` and the three new columns in `startGenerating`'s UPDATE). It needs no UI change. QA's blocked → Generate again path (Gherkin `@ac-8.1`, `@ac-8.2`) is what proves Journey A step 6.

**Data-driven failure paths (no user-visible error).** An unknown or future cause from the API renders as Journey C. A term-bearing kind with zero located terms and `moreTerms = 0` renders as Journey B with that kind's reason message (AC 1.4). The API unreachable on load: the existing page-level `LoadErrorAlert`, as today.

### References

Mobbin MCP is not available in this session, so no Mobbin links can be cited. The references below are public products, cited from their documented behaviour.

| Screen | Reference | Adopt | Reject |
|---|---|---|---|
| Blocked alert, term treatment | GitHub push protection ("push declined due to repository rule violations"): names the rule, then lists each detected secret separately, then its location | A reason line per rule, then the flagged items as a separate list, then the context | The location line (path, commit). We have one passage, so the passage is the context |
| Blocked alert, reason per kind | Stripe Dashboard, a payment blocked by Radar: the rule that fired is named in plain words, separate from the generic "Blocked" status | One status ("Document blocked") with a reason message keyed to the cause, so the badge stays stable | Internal rule names or codes. Causes and hard-fail codes stay internal |
| `meaning_unconfirmed` reason | Grammarly's "clarity" suggestions and Google Docs' "consider rephrasing": the tool says it couldn't be sure, without claiming an error in a specific word | A message about confidence ("couldn't confirm"), with no word singled out | Their inline underline, and suggested rewrites (no editing in scope) |
| Retry failure | Linear and GitHub Actions "Re-run" failures: a transient toast while the failed record stays visible and unchanged | The record (our alert) stays put. The failure of the action is reported apart from it | Replacing the record with the action's error |
| Term treatment, rejected option | Grammarly and Google Docs spelling: failing words underlined inside the text | Nothing | Inline marking. It needs exact positions, fragments a passage with many marks, and `<mark>` or underline is not announced reliably by screen readers |
| Claim quote | Eve's own Submission evidence and Career Profile fact quotes (`border-l-2` rule, `DESIGN.md` Type) | The quote style for the blocked text | The inline `Claim: "…"` form for a 45-word paragraph |

### Screen blueprints

#### Application detail, `documents_blocked`: the blocked alert (`C-DOC-3`, revised)

- **Goal**: understand in seconds what stopped the document, and whether it is a gap in the Career Profile, something to regenerate past, or an Eve rule.
- **Primary action**: "Generate again" (existing `GenerateDocumentsButton isRetry`, `outline` variant, below the alert, unchanged). The alert holds no actions, links or interactive elements, and its copy does not refer to the button.
- **Reading order** (inside the alert, top to bottom):
  1. Icon `CircleX` (decorative, `aria-hidden`, unchanged).
  2. `application.blocked.title`. Always present.
  3. Reason message: one of `application.blocked.reason.*` keyed by cause, or `application.blocked.reason.fallback`. Always present.
  4. Term label (`application.blocked.terms.label.*` or `application.blocked.numbers.label.*`) and the term list. Shown only when the kind is `unsupported_terms`, `no_fact` or `number_order` **and** at least one term is returned.
  5. Overflow line `application.blocked.terms.overflow.*`. Shown only when the kind is one of those three **and** `moreTerms > 0`. It renders even when the list is empty (R1-7).
  6. Claim label `application.blocked.claim.label` and the blocked text as a quote. Shown whenever text is stored, for every kind including the fallback.
- **Disclosure**: none. The quote is never clamped or collapsed. The term list has no "show more". Overflow is a line, not a toggle.

**Anatomy by failure kind**

| Failure kind | Title | Reason slot | Term label slot | Term list | Overflow line | Claim label + quote |
|---|---|---|---|---|---|---|
| `unsupported_terms` | always | `reason.unsupportedTerms` | `terms.label.one` / `.other` | when ≥1 term | when `moreTerms > 0` | when stored |
| `number_order` | always | `reason.numberOrder` | `numbers.label.one` / `.other` | when ≥1 number | when `moreTerms > 0` | when stored |
| `no_fact` | always | `reason.noFact` | `terms.label.one` / `.other` | when ≥1 term | when `moreTerms > 0` (likely, see Worst-case data) | when stored |
| `contact_detail` | always | `reason.contactDetail` | never | never | never | when stored |
| `names_target` | always | `reason.namesTarget`, or `reason.namesTargetUnnamed` when the company or role title is missing | never | never | never | when stored |
| `unknown_fact` | always | `reason.unknownFact` | never | never | never | when stored |
| **`meaning_unconfirmed`** (new) | always | **`reason.meaningUnconfirmed`** | **never** | **never**, even if the API sends terms | **never** | when stored |
| none, or a kind the web doesn't know | always | `reason.fallback` | never | never | never | when stored (AC 6.1); absent when not (AC 6.2) |

Render rule for Frontend: **kind first, then count.** For `contact_detail`, `names_target`, `unknown_fact`, `meaning_unconfirmed` and the fallback, never render a label, list or overflow line, whatever `terms` or `moreTerms` the API sends.

**Term treatment: a separate, labelled term list. No marking inside the text.** (Unchanged from revision 0.)

Why:
- **Plain text** (AC 8.6). Each term is a React text node inside an `<li>`. No `dangerouslySetInnerHTML`, no Markdown, no splitting of the blocked text. Inline marking would mean slicing model output at character offsets and re-assembling it with markup, which is exactly where injection or off-by-one bugs live.
- **Readable in full.** The text renders untouched, as one quote.
- **1 term or 20.** The list wraps. It stays one glanceable row for 1 to 3 terms (the expected case) and a few rows at the cap. Order is first appearance (AC 1.3), so the list reads in the same order as the quote below it.
- **Repeated terms.** The backend de-duplicates case-insensitively (AC 1.3).
- **No position dependency.** Client-side matching is wrong for this data: `5` would match inside `25%`, `remote` inside `remotely`. A list needs only the as-written strings (AC 1.2).
- **Screen readers.** A labelled `<ul>` is announced as "{label}, list, 3 items" in reading order. `<mark>` and underlines are not announced by default in VoiceOver or NVDA.
- **Finding a term in context.** The quote sits directly below and browser find works on plain text. That is why "both" is rejected too.

**Why the label is neutral (R1-3).** The label sits above whatever the validator returned for `unsupported_terms`, and the stored cause hides which hard-fail code fired. For `claim_word`, `gap`, `role_noun`, `borrowed_name` and `posting_term` the term is absent from the cited facts. For `support_inflation` it is the line's opening verb ("Led"), which a cited fact may contain. For `completion_word` it is a word like "achieved", blocked whatever the facts say. For `unsourced_quote` it is a whole quoted sentence. "No fact supports these" would be false for the last three, so the label says only that these are what the check flagged. The reason message carries the why, at the level of the claim (R1-4).

**Term token look** (within `DESIGN.md`, no new tokens): each `<li>` is an inline pill. Radius full (DESIGN.md rule 7, pills), 1px hairline ring in `--border`, transparent ground (no fill, no status colour), Geist 13px weight 500 in `--foreground`, padding 2px 8px, 6px gap, `flex flex-wrap`. No icon, so it cannot be confused with a status badge. No hover, no pointer cursor, not focusable: it is text, not a control. Selectable. `max-width:100%`, `overflow-wrap:anywhere`. **A term longer than 32 characters** (realistically only an `unsourced_quote` sentence or a long compound) uses `rounded-[10px]` instead of full, so text that wraps to several lines never runs into a stadium-shaped end (R1-11, Open design question 5). The 32-character threshold is a plain `term.length > 32` check. No measuring.

**Claim quote look** (unchanged): the label `application.blocked.claim.label` on its own line (13px, weight 500, alert description colour), then a `<blockquote>` with `border-l-2 border-primary/30 pl-3`, Geist 14px/1.5 in `--foreground`, `whitespace-pre-line`, `overflow-wrap:anywhere`, `max-width:72ch`, no italic, no quote marks (the rule is the quote mark).

**Wireframe, 375px, `unsupported_terms`, the owner's reproduction**

```
┌ page gutter 16 ─────────────────────────────┐
│ Documents › Frontend Engineer, Ads · Reddit │
│ Frontend Engineer, Ads at Reddit         ⋯  │
│ [FileX Document blocked]  Career Profile v2 │  ← C-DOC-7, unchanged
│ Created 10 Nov 2026   Employer page ↗       │
│ …header dl…                                 │
│─────────────────────────────────────────────│
│ ┌─────────────────────────────────────────┐ │
│ │ ⊗  Document blocked                     │ │  ← title
│ │    {reason.unsupportedTerms: the cover  │ │  ← reason, ≤25 words,
│ │    letter said something its cited      │ │    claim-level, no
│ │    facts don't back up …}               │ │    "add it", no retry
│ │                                         │ │
│ │    {terms.label.one}                    │ │  ← neutral label
│ │    ( remote )                           │ │  ← list, 1 pill
│ │                                         │ │
│ │    {claim.label}                        │ │
│ │    ┃ I work well in remote teams. I     │ │  ← quote, full,
│ │    ┃ acted as the main frontend partner │ │    foreground ink
│ │    ┃ to product, backend and testing    │ │
│ │    ┃ teams and cut implementation       │ │
│ │    ┃ rework by 50%. At another company, │ │
│ │    ┃ I cut production crashes by 25%.   │ │
│ └─────────────────────────────────────────┘ │
│ [ Generate again ]  (outline)               │  ← existing, the one action
│─────────────────────────────────────────────│
│ Documents  [Resume | Cover letter]          │
│ No cover letter for this Application yet.   │  ← C-DOC-15
└─────────────────────────────────────────────┘
```

**Wireframe, 375px, `meaning_unconfirmed`** (the alert only, new)

```
┌─────────────────────────────────────────┐
│ ⊗  Document blocked                     │
│    {reason.meaningUnconfirmed: Eve      │  ← ≤25 words. "Couldn't
│    couldn't confirm this … means what   │    confirm", no missing
│    its cited facts say …}               │    fact, no "add a fact"
│                                         │
│    {claim.label}                        │  ← no term label, no list,
│    ┃ Led the migration of the payments  │    no overflow line, even
│    ┃ service to the new platform.       │    if the API sends "Led"
└─────────────────────────────────────────┘
```

**Wireframe, 375px, `no_fact` at the cap with overflow** (the alert only)

```
┌─────────────────────────────────────────┐
│ ⊗  Document blocked                     │
│    {reason.noFact}                      │
│                                         │
│    {terms.label.other}                  │
│    ( Kubernetes ) ( 10 ) ( years )      │
│    ( Brightwave ) ( Staff ) ( 2018 )    │
│    … up to 20 pills …                   │
│    {terms.overflow.other: count = 4}    │  ← sibling of the <ul>
│                                         │
│    {claim.label}                        │
│    ┃ …text in full…                     │
└─────────────────────────────────────────┘
```

**Wireframe, 375px, `unsupported_terms` with one long quoted term** (`unsourced_quote`, R1-11)

```
┌─────────────────────────────────────────┐
│ ⊗  Document blocked                     │
│    {reason.unsupportedTerms}            │
│                                         │
│    {terms.label.one}                    │
│    ╭─────────────────────────────────╮  │  ← 10px radius, >32 chars,
│    │ As your CEO said, "we lead the  │  │    wraps inside the token
│    │ market in green logistics".     │  │
│    ╰─────────────────────────────────╯  │
│                                         │
│    {claim.label}                        │
│    ┃ …text in full…                     │
└─────────────────────────────────────────┘
```

**Wireframe, 375px, every located term over 120 characters** (list empty, `moreTerms = 1`, R1-7)

```
┌─────────────────────────────────────────┐
│ ⊗  Document blocked                     │
│    {reason.unsupportedTerms}            │
│                                         │
│    {terms.overflow.one}                 │  ← stands alone: no label,
│                                         │    no empty <ul>
│    {claim.label}                        │
│    ┃ …text in full…                     │
└─────────────────────────────────────────┘
```

**Wireframe, 375px, `number_order`** (the alert only)

```
┌─────────────────────────────────────────┐
│ ⊗  Document blocked                     │
│    {reason.numberOrder}                 │
│                                         │
│    {numbers.label.other}                │
│    ( 2 ) ( 3 )                          │
│                                         │
│    {claim.label}                        │
│    ┃ I cut our release cycle from 2     │
│    ┃ days to 3 weeks                    │
└─────────────────────────────────────────┘
```

**Wireframe, 375px, `contact_detail` / `names_target` / `unknown_fact` / fallback** (same shape as `meaning_unconfirmed`; only the reason slot differs)

```
┌─────────────────────────────────────────┐
│ ⊗  Document blocked                     │
│    {reason.<kind> | reason.fallback}    │
│                                         │
│    {claim.label}                        │  ← omitted with the quote
│    ┃ …text in full…                     │    when no text is
└─────────────────────────────────────────┘    stored (AC 6.2)
```

**Wireframe, 375px, Generate again failed** (Journey D, existing UI only)

```
│ ┌─────────────────────────────────────────┐ │
│ │ ⊗  Document blocked                     │ │  ← unchanged: same reason,
│ │    {reason.<kind>}                      │ │    terms and text as
│ │    …                                    │ │    before the press
│ └─────────────────────────────────────────┘ │
│ [ Generate again ]  (outline, enabled)      │  ← back to idle, focus here
│                                             │
│        ┌───────────────────────────────┐    │
│        │ ⓧ Couldn't generate the       │    │  ← existing C-ERR-2 toast,
│        │ documents. Nothing changed.   │    │    polite region, existing
│        │ Try again.                    │    │    position and timing
│        └───────────────────────────────┘    │
```

**Wireframe, 1280px, `unsupported_terms`.** The layout is unchanged: the alert spans the content width (max 1120px, gutter 24px from lg). Text inside is capped at 72ch. Pills wrap within the same cap.

```
┌ max 1120 ───────────────────────────────────────────────────────────────────────────┐
│ Documents › Frontend Engineer, Ads at Reddit                                        │
│ Frontend Engineer, Ads at Reddit                                                 ⋯  │
│ [FileX Document blocked]  Career Profile version 2  Created 10 Nov 2026  Employer ↗ │
│─────────────────────────────────────────────────────────────────────────────────────│
│ ┌─────────────────────────────────────────────────────────────────────────────────┐ │
│ │ ⊗  Document blocked                                                             │ │
│ │    {reason.unsupportedTerms ………………………………………………… ≤72ch}                          │ │
│ │                                                                                 │ │
│ │    {terms.label.one}                                                            │ │
│ │    ( remote )                                                                   │ │
│ │                                                                                 │ │
│ │    {claim.label}                                                                │ │
│ │    ┃ I work well in remote teams. I acted as the main frontend partner to       │ │
│ │    ┃ product, backend and testing teams and cut implementation rework by 50%.   │ │
│ │    ┃ At another company, I cut production crashes by 25%.          ← 72ch cap   │ │
│ └─────────────────────────────────────────────────────────────────────────────────┘ │
│ [ Generate again ]  (outline)                                                       │
│─────────────────────────────────────────────────────────────────────────────────────│
│ Documents (xl: col-span-7)                 │ Eligibility, Match, Outcomes (col 5)  │
└─────────────────────────────────────────────────────────────────────────────────────┘
```

At 1280px `meaning_unconfirmed` and the other term-free kinds have the same shape as at 375px, with the reason and quote capped at 72ch.

**Delta against EPIC-0001 `C-DOC-3`**
1. The single text "…included a claim with no matching Career Profile fact…" is retired. Seven reason messages keyed by cause (plus `namesTargetUnnamed`) and one fallback replace it.
2. New conditional term list with a neutral label (singular, plural, and a numbers form) and an overflow line.
3. The claim line `Claim: "{claim}"` becomes a label plus a quote block in foreground ink, placed last in the alert. It is no longer in `--destructive-text`.
4. Title "Document blocked" is kept unless the Copywriter changes it.
5. The F5 failure path, `C-DOC-15`, the "no download for the blocked document" rule, `C-DOC-13` "Generate again" and `C-ERR-2` are unchanged.
6. `C-DOC-7` (status badge, "Document blocked", destructive, `FileX`) is **unchanged**.

### Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| Application detail page | Existing host page | Header, badge, alert, Generate again, Documents viewer | Unchanged apart from the alert's contents |
| `DocumentBlockedAlert` (`C-DOC-3`) | Say what stopped the document and why | `CircleX`, title, reason, term label + list, overflow line, claim label + quote | Takes the document kind, claim, cause (narrowed; unknown → null), terms, `moreTerms`, and the company and role title (for `names_target`) |
| Term list | Show the flagged words or numbers | `<p id>` label, `<ul role="list" aria-labelledby>`, `<li>` pills | Plain text. Not interactive. Absent rather than empty. Only for the three term-bearing kinds |
| Overflow line | Say more flagged terms exist than are shown | One `<p>` after the list, or alone | Only when `moreTerms > 0` on a term-bearing kind |
| Claim quote | Show the blocked text in context | Label, `<blockquote>` | Full text, never clamped |
| Status badge `C-DOC-7` | Header status | "Document blocked", `FileX` | Unchanged |
| Generate again `C-DOC-13` | The one action | Existing `GenerateDocumentsButton isRetry`, outline | Unchanged. Its failure toast `C-ERR-2` is unchanged |
| Empty state | (none new) | — | No terms means no label and no list. No "no terms" text |

### Feedback matrix

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Block, unsupported words or numbers (`unsupported_terms`, any hard-fail code) | Alert panel (persistent) | destructive | strong | `CircleX` | `reason.unsupportedTerms`, `terms.label.*` | Generate again (button, not named in copy) |
| Block, number order | Alert panel | destructive | strong | `CircleX` | `reason.numberOrder`, `numbers.label.*` | Generate again |
| Block, cites no fact | Alert panel | destructive | strong | `CircleX` | `reason.noFact`, `terms.label.*` | Generate again |
| Block, contact details | Alert panel | destructive | strong | `CircleX` | `reason.contactDetail` | Generate again |
| Block, names the employer or role | Alert panel | destructive | strong | `CircleX` | `reason.namesTarget` / `reason.namesTargetUnnamed` | Generate again |
| Block, cites a fact outside the approved version | Alert panel | destructive | strong | `CircleX` | `reason.unknownFact` | Generate again |
| **Block, meaning not confirmed** (new) | Alert panel | destructive | strong | `CircleX` | `reason.meaningUnconfirmed` | Generate again |
| Block recorded before this release, or unknown cause | Alert panel | destructive | strong | `CircleX` | `reason.fallback` | Generate again |
| More terms than shown | Line inside the alert | inherits | — | none | `terms.overflow.*` | none |
| Generate again pressed | Button busy ("Starting…", spinner, disabled); alert stays | — | — | `ButtonSpinner` | existing `C-DOC-13` loading label | — |
| Generate again accepted | Status line `C-DOC-14`, badge "Generating", alert unmounts | info | outline | `LoaderCircle` (badge) | existing | — |
| **Generate again request fails** (network, 5xx, today's constraint defect) | Toast (existing `C-ERR-2`). Alert unchanged | destructive | strong | toaster's error icon (existing) | existing `C-ERR-2` "Couldn't generate the documents. Nothing changed. Try again." | Press Generate again again. Real recovery from the defect is the backend fix |
| Generate again refused, contact name missing | Inline under the button (existing) | destructive | strong | none (existing) | existing `C-DOC-30`, `C-DOC-31` | Link to Settings › Contact details |
| Generation ends failed after Generate again | Existing `FailureAlert` (`documents_failed`); blocked alert unmounts | destructive | strong | existing | existing failure copy | Generate again |
| New block after Generate again | Alert remounts with the new cause, terms and text together | destructive | strong | `CircleX` | as above | Generate again |

### Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| `documents_blocked` badge (`C-DOC-7`) | strong | destructive | `FileX` | **Unchanged.** The Candidate must act before the Application can go ahead |
| Blocked alert (`C-DOC-3`) | strong | destructive | `CircleX` | Unchanged weight: blocked work with a recovery action. Same for all seven kinds and the fallback; only the contents change |
| Term pill | none (neutral ring) | none | none | It is evidence, not a status. A tone or icon would read as a second status badge |

### Copy slots

All slots belong to `DocumentBlockedAlert` (`C-DOC-3`, revised). Keys are prefixed `application.blocked.`. The Copywriter's deck uses the same keys.

**Shared rules for every reason message** (revised):
- One or two complete sentences, **25 words or fewer** including placeholders. Whole translatable sentences; no concatenated fragments.
- `{document}` is filled with "resume" or "cover letter" (lower case, mid-sentence).
- **Neutral noun for the blocked text (R1-8).** For a cover letter it is a paragraph; for a resume it is a line (summary, bullet, skills, heading or education). Use a word true for both ("part", "passage", "text"), or let the Copywriter supply per-document variants. Never "paragraph" for a resume.
- Says what about the text failed and that the Application didn't go ahead.
- **No recovery promise (R1-5).** Never names "Generate again", never says "try again", "regenerate", "will", "should work" or "fix". The button below speaks for itself, and the copy must stay true even when a retry fails.
- **Never refers to the term list** ("below", "these words", "highlighted"), because the list may be absent (AC 1.4, R1-7).
- **No instruction to add a fact or word to the Career Profile**, for any kind (R1-4; already a rule for `unknown_fact`, now for all).
- Tone: plain, factual, calm. The guardrail worked; the Candidate did nothing wrong. No blame, alarm or apology. No internal codes or names (`unsupported_claim`, `hardFail`, `CR4-01`, `SEC-401`, "judge", "model", "AI").
- Matches the voice of `C-DOC-20` to `C-DOC-29`.

| ID | Screen/Component | Situation | Condition | Intent (what the string must convey) | Budget | Gherkin / PRD ID |
|---|---|---|---|---|---|---|
| `application.blocked.title` | Blocked alert | Any block | Always | Name the state. Same words as the badge `C-DOC-7` unless the Copywriter has a reason to differ | ≤4 words | AC 8.7; `<copy:blocked.title>` |
| `application.blocked.reason.unsupportedTerms` | Blocked alert | Cause `unsupported_terms` | Cause stored | **Revised (R1-4).** Part of the {document} said something that the Career Profile facts it cites don't back up, so the Application didn't go ahead. Talk about the **claim**, not missing words: it must be true when the flagged item is an absent word (`claim_word`, `gap`, `role_noun`, `borrowed_name`, `posting_term`), an overstated opening verb (`support_inflation`), a completion word (`completion_word`) or an unsourced quotation (`unsourced_quote`). Say "the facts it cites", not "your Career Profile". Must not say a word is missing from the Career Profile, and must not suggest adding one | ≤25 words | AC 1.1, 1.5; `<copy:blocked.reason.unsupported_terms>` |
| `application.blocked.reason.numberOrder` | Blocked alert | Cause `number_order` | Cause stored | The text's numbers are in the Career Profile, but they have to come from one fact, in the order that fact gives them. Must not say any number is missing | ≤25 words | AC 2.2, 2.3; `<copy:blocked.reason.number_order>` |
| `application.blocked.reason.noFact` | Blocked alert | Cause `no_fact` | Cause stored | The text pointed to no Career Profile fact, so nothing could back up what it said. Must not tell the Candidate to add a fact (the model failed to cite; the profile may be complete) | ≤25 words | AC 1.8; `<copy:blocked.reason.no_fact>` |
| `application.blocked.reason.contactDetail` | Blocked alert | Cause `contact_detail` | Cause stored | The text contained contact details (an email, phone number or contact line); Eve puts those only in the document header. Must not mention a missing fact | ≤25 words | AC 3.2; `<copy:blocked.reason.contact_detail>` |
| `application.blocked.reason.namesTarget` | Blocked alert | Cause `names_target` | Company and role title both known | The text named the employer or the role ({company}, {role}); Eve writes those itself. Must not say which of the two matched. Must not mention a missing fact | ≤25 words | AC 4.2; `<copy:blocked.reason.names_target>` |
| `application.blocked.reason.namesTargetUnnamed` | Blocked alert | Cause `names_target` | Company or role title missing | Same as above, without names | ≤25 words | AC 4.2; `<copy:blocked.reason.names_target>` (variant) |
| `application.blocked.reason.unknownFact` | Blocked alert | Cause `unknown_fact` | Cause stored | The text cited a fact that isn't in the approved Career Profile version these documents were generated from. Must not say "no matching fact" and must not tell the Candidate to add one | ≤25 words | AC 5.2; `<copy:blocked.reason.unknown_fact>` |
| **`application.blocked.reason.meaningUnconfirmed`** (new) | Blocked alert | Cause `meaning_unconfirmed` | Cause stored | **Eve couldn't confirm that this part of the {document} means only what the Career Profile facts it cites say, so the Application didn't go ahead.** It may say the wording itself matches those facts (true: every word passed the word check). **Must not** say or imply a fact, word or number is missing. **Must not** tell the Candidate to add a fact or edit their Career Profile: they already have the facts it cites. **Must not** say the text was judged wrong, false or different in meaning: "couldn't confirm" has to cover both a check that answered no and a check that didn't run. Must not name the check's machinery ("AI", "model", "judge") or point to a term list | ≤25 words, 1 or 2 sentences | PRD r1 seventh kind; new `<copy:blocked.reason.meaning_unconfirmed>` |
| `application.blocked.reason.fallback` | Blocked alert | Blocked before this release, or an unknown cause | No cause stored, or cause not recognised | Part of the {document} didn't pass Eve's checks, so the Application didn't go ahead. **Must be true for all seven causes and any future one**: it names no cause (no "missing fact", "contact", "employer", "numbers", "meaning", "confirm"), implies no term list, and does not mention releases or versions. It may say the exact reason wasn't recorded for this block | ≤25 words | AC 6.1, 6.2; `<copy:blocked.reason.fallback>` |
| `application.blocked.terms.label.one` | Term list label | 1 term | `unsupported_terms` or `no_fact`, 1 term | **Revised (R1-3).** Introduce the one word, number or quoted phrase the check flagged. **Neutral**: must not say "unsupported", "no fact supports", "missing" or "not in your Career Profile". Must fit a word, a number or a whole quoted sentence without the web choosing which. Reads as a label, not a sentence | ≤5 words | AC 1.1, 1.7; `<copy:blocked.terms.label.one>` |
| `application.blocked.terms.label.other` | Term list label | 2 or more terms | Same, ≥2 terms | Plural of the above, same neutrality. Count-free; the list shows the count | ≤5 words | AC 1.1, 1.7; `<copy:blocked.terms.label.other>` |
| `application.blocked.numbers.label.one` | Term list label | 1 number | `number_order`, 1 number (possible after de-duplication, for example "from 2 days to 2 weeks") | Introduce the number involved. Must not say it is unsupported or missing | ≤5 words | AC 2.2; `<copy:blocked.terms.label.numbers>` |
| `application.blocked.numbers.label.other` | Term list label | 2 or more numbers | `number_order`, ≥2 numbers | Introduce the text's numbers. Must not say they are unsupported or missing | ≤5 words | AC 2.2; `<copy:blocked.terms.label.numbers>` |
| `application.blocked.terms.overflow.one` | Overflow line | 1 term not shown | Term-bearing kind, `moreTerms = 1` | **Revised (R1-7).** Say one more flagged term isn't listed. **Must read on its own**, with or without a list above it (no "and", "plus", "also"). Must stay true whether the term was left out for the cap or for length. Takes `{count}` | ≤7 words | AC 1.6; `<copy:blocked.terms.overflow>` |
| `application.blocked.terms.overflow.other` | Overflow line | 2 or more terms not shown | Term-bearing kind, `moreTerms ≥ 2` | Same, plural, `{count}` | ≤7 words | AC 1.6; `<copy:blocked.terms.overflow>` |
| `application.blocked.claim.label` | Claim label | Text stored | Any kind, including fallback | Name what the quote is: the part of the {document} that was blocked. Neutral noun (R1-8). Replaces the `Claim:` prefix; the quote has no quote marks | ≤5 words | AC 8.7; `<copy:blocked.claim>` |

Retired:
- `application.blocked.terms.overflow.uncounted` (R1-7). The contract always sends a count when a cause is stored.
- The `C-DOC-3` text "The {resume or cover letter} included a claim with no matching Career Profile fact, so this Application didn't go ahead." and the `Claim: "{claim}"` format.

Not slots, unchanged and not to be re-worded in this epic: `C-DOC-7`, `C-DOC-13` ("Generate again", "Starting…"), `C-DOC-14`, `C-DOC-30`, `C-DOC-31`, `C-ERR-2`. `<copy:blocked.terms.a11y_name>` from the Gherkin is **not needed**: the list is named by its visible label through `aria-labelledby`, so the accessible name equals the visible text.

**Gherkin crosswalk.** `<copy:blocked.reason.X>` maps to `application.blocked.reason.{camelCase X}`. `<copy:blocked.terms.label.numbers>` maps to `numbers.label.one` and `.other`. `<copy:blocked.terms.overflow>` maps to `terms.overflow.one` and `.other`. `<copy:blocked.claim>` maps to `claim.label` plus the quote. The Gherkin needs one new placeholder, `<copy:blocked.reason.meaning_unconfirmed>`, and one new scenario (a `meaning_unconfirmed` block shows that reason, the claim and no term list, even when terms are present).

### Interaction patterns

- **Loading**: no new loading state. The page uses the existing `ApplicationDetailSkeleton`; the alert renders with the record, never on its own. While "Generate again" is pending, the button shows its existing busy state and the alert stays mounted.
- **Empty**: no terms means no label and no list (no empty `<ul>`, no empty quotes, no "none" text). No text stored means no claim label and no quote. The title and reason message are never empty.
- **Generate again failure**: the button goes back to idle and the existing `C-ERR-2` toast shows. The alert is not re-rendered, dimmed or annotated. No inline error is added to the alert, because the alert describes the block, not the retry.
- **Motion**: none added. The alert does not animate in or out. Pills have no hover or press state. Per `emil-design-eng`, motion only explains a change the user caused, and the change of state is already carried by the badge and status line. The toast keeps the toaster's existing motion.
- **Real-time**: the page's existing 5s poll during `generating`. Cause, terms, count and text come from one record and change together (AC 8.1). Frontend must not cache terms apart from the claim.
- **Destructive confirmations**: none. The alert has no actions.

### Style decisions

**Per DESIGN.md.** No new tokens, components or colours. The pill uses `--border` and `--foreground`. Long terms use the 10px radius DESIGN.md gives controls (Open design question 5). The quote uses `border-primary/30`, as `profile-sections.tsx` does. The alert keeps the `destructive` variant of `shared/ui/alert.tsx`.

### Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Term pill | Up to 120 characters (contract max): an `unsourced_quote` sentence, a URL fragment, "1,500,000" | n/a | n/a | n/a | Over 32 characters: 10px radius. Always `max-width:100%`, `overflow-wrap:anywhere`. Wraps inside the token at 375px; never overflows the alert |
| Term list | Multi-word terms ("June 2021") | 0 located terms → no list and no label (AC 1.4) | 20 shown (cap), wrapped across rows, plus the overflow line. `no_fact` will often hit the cap | Terms `null` or absent → 0 | Order as returned. No client sorting, de-duplication or case change |
| Term list, repeated term | — | — | "remote" ×3 | — | Shown once (backend de-duplicates). Frontend does not re-count |
| Term list on a term-free kind | — | — | — | Terms sent with `contact_detail`, `names_target`, `unknown_fact`, **`meaning_unconfirmed`** or no cause | Not rendered. Kind decides |
| Overflow line | — | `moreTerms` 0 or null → not rendered | `moreTerms` in the hundreds | — | Never inside the `<ul>`. Renders alone when the list is empty and `moreTerms > 0`. Never on a term-free kind |
| Reason message | `{company}` or `{role}` very long | — | — | Company or role null → `reason.namesTargetUnnamed`. Cause unknown → `reason.fallback` | Wraps; `overflow-wrap:anywhere` |
| Claim quote | 200-word cover-letter paragraph; one-word skills line | `null` → no label, no quote (AC 6.2) | — | — | Full text, no clamp, 72ch cap, `whitespace-pre-line`. Plain text only (AC 8.6) |
| Generate again | — | — | Pressed repeatedly while failing | — | Disabled while pending, so one request at a time. Each failure shows one `C-ERR-2` toast; the toaster's existing stacking applies |

### Accessibility requirements

- **Reading order** (DOM equals visual): title → reason → term label → term list → overflow line → claim label → quote. Then, outside the alert, "Generate again".
- **Term list semantics**: `<p id={useId()}>{label}</p>` then `<ul role="list" aria-labelledby=…>` with one `<li>` per term. `role="list"` is required because Safari drops list semantics under `list-style:none`. Announced as "{label}, list, N items", then each term.
- **Overflow line alone**: a plain `<p>`. With no list it is read straight after the reason, which is why its copy must stand alone.
- **Not colour alone (AC 1.7)**: terms are identified by a visible text label, list structure and their position apart from the quote. The ring is decoration. In forced-colours mode the label and list still identify the terms.
- **Contrast**: title, reason, labels and overflow use `--destructive-text` on `--card` (≥4.5:1, DESIGN.md Colour). Terms and quote use `--foreground` on `--card`. Ring and quote rule carry no meaning on their own. Verify in light, dark and `prefers-contrast: more`.
- **Live region**: the `Alert` primitive's `role="alert"` is kept, so the alert is announced when it mounts after the poll flips the state. See Open design question 1.
- **Generate again failure**: `C-ERR-2` is announced by the toaster's existing polite region. Focus stays on the button, which is enabled again, so a keyboard user can press it again or Tab on. The alert is not re-announced, because it does not re-mount.
- **Keyboard**: nothing inside the alert is focusable. Pills get no `tabindex`, `role="button"` or pointer cursor.
- **Focus management**: unchanged. No focus moves to the alert, on mount or on retry failure.
- **Reflow**: at 200% zoom and 320 CSS px, pills (including long ones) and the quote wrap without horizontal scrolling (WCAG 1.4.10).
- **Language**: terms and quote are in the document's language. No `lang` override.

### Responsive behavior

No breakpoint, grid or page-layout change. Within the alert:

| Width | Behaviour |
|---|---|
| 375px (base, gutter 16px) | Alert full content width. Icon column 16px + 8px gap; text column about 287px. Pills wrap, gap 6px; a long term wraps inside its 10px-radius token. Quote fills the text column. No horizontal scroll. "Generate again" below the alert; `C-ERR-2` toast in the toaster's existing mobile position. |
| 768px (md) | Same structure. Page title grows (existing). |
| 1280px (lg/xl, gutter 24px, content max 1120px) | Alert spans the content width above the 7/5 grid, as today. Reason, term list, overflow line and quote each capped at `max-width:72ch`. |

Coarse pointers: nothing in the alert is interactive. "Generate again" keeps its existing 40 to 44px coarse-pointer height.

### Open design questions

1. **`role="alert"` with the full text** (carried from revision 0, non-blocking). Default: keep it. Alternative: keep `role="alert"` on the title and reason only, with the list and quote outside the live region, via a variant of `DocumentBlockedAlert`, not `shared/ui/alert.tsx`.
2. **Claim line format** (carried, non-blocking). This spec revises `Claim: "{claim}"` to a label plus a quote, which changes an EPIC-0001 format and the AC 8.8 assertion. PRD AC 8.7 allows it.
3. **Generate again fix is a hard dependency, not UI** (new, owner and backend). Journey A step 6 only works once `startGenerating` clears the blocked fields; the architecture marks this BLOCKER[backend] and the PRD r1 brings it into scope. Until then `C-ERR-2`'s "Try again" cannot succeed from a blocked Application. Default: no UI change, and the fix must land in this epic. Escalating copy after repeated failures is not proposed; that would be a new slot for a state that should not exist once fixed.
4. **Terms stored for `meaning_unconfirmed`** (new, Architect). Architecture Decision 2 stores scope verbs ("led") for `meaning_unconfirmed`, and its data-flow step 2 shows them as a list. PRD r1 says this kind has no failing terms and no list. Showing "led" under any label would point at a word that passed the word check. Default in this spec: **the web never renders a list or overflow line for `meaning_unconfirmed`** (kind decides). Recommendation to the Architect: store `{}` and `0` for this cause and add it to the `application_blocked_claim_no_terms` CHECK, so the data matches the alert.
5. **10px radius on long term tokens** (new, minor DESIGN.md rule 7 conflict). Rule 7 gives pills full radius and controls 10px. A full radius on a token wrapping to three lines clips visually into the text. Default: tokens over 32 characters use 10px. Alternative: full radius always, with long terms shown as a plain quoted line instead of a pill.
6. **Finer `unsupported_terms` messages** (new, backlog, non-blocking). The cause does not record the hard-fail code, so one claim-level message covers eight codes. Storing the code (or a sub-cause) would allow exact messages such as "opened with a bigger role than the facts give". This fits the PRD backlog item "Point at the exact contact detail or target name".

### TL;DR for downstream agents

- Surface: the existing `C-DOC-3` alert on `/applications/:id` only. No new route, link, action or slot outside the alert. `C-DOC-7`, `C-DOC-13` "Generate again" and `C-ERR-2` are unchanged.
- New kind `meaning_unconfirmed` → `application.blocked.reason.meaningUnconfirmed` (≤25 words): "couldn't confirm" the text means only what its cited facts say. No missing fact, no "add a fact", no "wrong". Same layout as `contact_detail`: title, reason, claim quote, **never a list**, even if terms arrive.
- `terms.label.*` is neutral ("flagged"), because `support_inflation`, `completion_word` and `unsourced_quote` return words the facts may contain. `reason.unsupportedTerms` talks about the claim and never says "add it".
- No reason message names Generate again or promises a retry. If Generate again fails, the alert stays unchanged, the button goes back to idle and the existing `C-ERR-2` toast shows. The real fix is the backend `startGenerating` change.
- `overflow.uncounted` retired; the overflow line must read on its own. Terms over 32 characters use a 10px-radius token. Resume blocks are lines, not paragraphs.
