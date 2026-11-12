# EPIC-0009 Blocked claim detail: design spec, revision 2

Inputs: `owner-decisions.md` (OD-1 taxonomy, OD-2 Generate again, OD-3 base, OD-4 oversized terms; binding), `prd.r2.md`, `architecture.r2.md` (D2 mapper, D2a four layers, D4 Generate-again fix, D5 contract, D6 caps), `gherkin/blocked-claim-detail.feature`, `design-spec.r1.md`, EPIC-0001 `design-spec.r4.md` (`C-DOC-3`, `C-DOC-7`, `C-DOC-13`, `C-DOC-14`), `DESIGN.md`.

Code baseline: worktree at **`origin/main` `3d36603b`** (OD-3). The code references in revision 1 still hold. The ones this spec relies on: `apps/web/src/components/application-record/ui/document-blocked-alert.tsx`, `apps/web/src/features/generate-documents/ui/generate-documents-button.tsx` (line 26, `isRetry` → outline), `apps/web/src/features/generate-documents/model/use-generate-documents.ts` (`onError` → `toastActionFailed("generate the documents")`), `apps/web/src/shared/lib/action-failed.ts`, `apps/web/src/pages/application-detail/ui/application-detail-page.tsx` lines 257 to 270.

Scope: one existing component, the `C-DOC-3` alert on the existing Application detail page (`/applications/:applicationId`). **No new route, page, section, navigation item, dialog, link or action.** The page shell, header, breakpoints and the grid below the alert are unchanged. "Generate again" (`C-DOC-13`) and its error toast (`C-ERR-2`) are existing UI and keep their copy.

### Revision 2

| # | Change | Why (binding source) | Sections touched |
|---|---|---|---|
| R2-1 | **Taxonomy is OD-1's eight rows: seven stored causes plus a fallback that is never stored.** `unsupported_terms`, `number_order`, `no_fact`, `contact_detail`, `names_target`, `unknown_fact`, `not_confirmed`; the fallback renders for a null, absent or unknown cause. `meaning_unconfirmed` is renamed **`not_confirmed`**. Slot `reason.meaningUnconfirmed` is **retired**, and `reason.notConfirmed` replaces it. | OD-1; PRD r2 R2-1, R2-3; architecture r2 R2-1 | All |
| R2-2 | **One reason slot per cause, one fallback slot.** `reason.namesTargetUnnamed` is **retired**. `reason.namesTarget` takes `{document}` only, with no `{company}` or `{role}`, so it is the same string whether or not the page knows them. That also removes the missing-data variant. | OD-1 (one kind per remedy); PRD 8.7 "no per-path variants"; PRD 4.2 "may" use names, not must | Copy slots, anatomy, worst-case data |
| R2-3 | **`reason.unsupportedTerms` covers eight rules** (P4 to P10, P15), up from six. The intent is OD-1's reading: the text **claims more than the facts it cites support**. It must not say the words are missing from or not stated in the cited facts. | OD-1 consequence 5; PRD T3, 1.1 | Copy slots, feedback matrix |
| R2-4 | **Term list only for `unsupported_terms`, `number_order`, `no_fact`.** No label, list or overflow line for `contact_detail`, `names_target`, `unknown_fact`, `not_confirmed` or the fallback, **whatever the API sends**. The web enforces this by kind (architecture D2a layer L4). The list label stays neutral. | OD-1 "Terms shown" column and consequences 3, 4; PRD 1.10, 1.11 | Anatomy, render rule, worst-case data, accessibility |
| R2-5 | **Overflow follows OD-4.** `blockedClaimMoreTerms` counts every located term that is not listed, whether it fell past the 20 cap or was over 120 characters. The overflow line is now **one slot**, `terms.overflow`, with `.one` and `.other` plural forms. Its copy must be true when terms were dropped for the cap, for length, or for both, and must read on its own when no list is above it. It must not give a reason ("too many", "too long", "more than 20"). | OD-4; PRD 1.6 (nothing dropped silently) | Copy slots, worst-case data, wireframes |
| R2-6 | **Count is sent only for the three terms kinds.** This amends R1-7, which said it was always sent with a cause. The web reads an absent or null count as 0. | Architecture r2 R2-3, D5 (`blockedClaimMoreTerms` present exactly when `blockedClaimTerms` is) | Worst-case data, inventory |
| R2-7 | **Generate again from a blocked Application is fixed in this epic** (OD-2). Journey A step 6 is now the expected path, and the "Dependency" paragraph and Open question 3 are removed. Journey D now covers only real failures: network, 5xx or a refusal. The alert still **makes no retry promise** and **does not change when the request fails**. | OD-2; PRD 11.1 to 11.8; architecture D4 | UX flows, feedback matrix, copy shared rules, open questions |
| R2-8 | **One permitted retry mention:** `reason.notConfirmed` *may* say that generating again can give a different result (PRD 9.6). It must not instruct ("Try again"), quote the button, or promise a pass. Every other reason slot keeps R1-5's rule of no retry mention at all. | PRD 9.6; R2-7 | Copy slots |
| R2-9 | **No message tells the Candidate to add a fact**, for every kind. This was R1-4 in revision 1 and is now PRD T5. `no_fact` is P14 only, with no carve-out for P11 or P12 (those are `not_confirmed`). | PRD T5, 1.8, 9.1 | Copy slots |
| R2-10 | Term text renders inside `<bdi>` within each `<li>`, as a text node. | Architecture r2 Security handoff | Anatomy, accessibility |
| R2-11 | Open questions: 3 (Generate-again dependency) is closed by OD-2. 4 (terms for `meaning_unconfirmed`) is closed by OD-1 and architecture R2-3. 6 (finer `unsupported_terms` messages) is now PRD backlog. Remaining questions renumbered. New question 3: the architecture's D6 still says "not counted", which OD-4 overrules. | OD-1, OD-2, OD-4 | Open design questions |
| R2-12 | Gherkin crosswalk updated. New placeholder `<copy:blocked.reason.not_confirmed>`. Four stale Gherkin assertions flagged for QA. | Gherkin predates PRD r2 | Copy slots |

Kept from revision 1 unchanged:
- a separate labelled term list, not marking inside the text;
- the claim shown as a label above a quote in foreground ink, placed last;
- `C-DOC-7` badge unchanged;
- the 375px and 1280px behaviour;
- accessibility;
- empty states (no empty list, no empty quote);
- a neutral noun for the blocked text, since resume blocks are lines, not paragraphs;
- the outline "Generate again" button;
- the 10px radius for terms over 32 characters.

### UX flows

**Prerequisite.** Signed in as the owning Candidate (row-level security, PRD AC 8.5). The Application is in `documents_blocked`. The alert renders only in that state, and the API sends cause, terms and count only then (AC 8.2, 8.10).

**Journey A: a block with a term list (`unsupported_terms`, `number_order`, `no_fact`). Happy path.**
1. The Candidate opens the Application from `/documents`, Home's "Needs you", or the daily email link. Route unchanged.
2. The header badge reads "Document blocked" (`C-DOC-7`, unchanged).
3. Below the header (and below Submission evidence when it exists), the destructive alert shows, in order:
   - the title;
   - the reason message for this cause;
   - the neutral label and the list of flagged terms, when any were located;
   - the overflow line, when `moreTerms > 0`;
   - the blocked text in full under its label.
4. The Candidate reads the list ("remote") and sees what stopped the document without scanning the text. The text below gives context.
5. The Candidate decides what to do. The alert offers no link and no "add it" advice (T5). If they judge their Career Profile incomplete, they reach `/profile` by the existing navigation. Otherwise they press the existing "Generate again" below the alert.
6. **Generate again works (OD-2).** The button shows "Starting…", then:
   - the badge becomes "Generating" (`C-DOC-6`) and the status line `C-DOC-14` shows;
   - the alert unmounts, because the state left `documents_blocked` (AC 8.2, 11.8);
   - on success the documents appear;
   - on a new block, the alert comes back with the new cause, terms, count and text together (AC 8.1, 11.2). Nothing from the old block survives.

**Journey B: a block with no term list (`contact_detail`, `names_target`, `unknown_fact`, `not_confirmed`).**
1 to 2 as Journey A.
3. The alert shows the title, the reason message for the cause, and the blocked text. There is no label, no list and no overflow line (AC 1.11, 3.1, 4.1, 5.1, 9.3), even if the response carries terms.
4. The reason message says what happened and nothing about a missing fact. For `not_confirmed`, it says Eve checks that reworded text still means what its cited facts say, and that this check did not confirm this text. It names no word and asks for no new fact (T4). It may say generating again can give a different result (R2-8).
5. Next step: "Generate again", the only button below the alert. Then as Journey A step 6.

**Journey C: an Application blocked before this release, or a cause this web build doesn't know.**
1 to 2 as Journey A.
3. The alert shows the title, the fallback message, and the blocked text when one is stored (AC 6.1, 10.10). With no stored text, it shows the title and the fallback only (AC 6.2). There is never a list.
4. "Generate again" behaves as in Journey A step 6 or Journey D, with no migration or repair (AC 11.4). The owner's Reddit Application is this journey.

**Journey D: the Generate again request fails (network, 5xx or a refusal).**
1. The Candidate presses "Generate again". The button shows a spinner, reads "Starting…" (existing), and is disabled with `aria-busy`. The alert stays.
2. On a network error or 5xx:
   - the button returns to "Generate again", enabled, and focus stays on it;
   - the existing `C-ERR-2` toast appears in the polite toaster region: "Couldn't generate the documents. Nothing changed. Try again.";
   - the alert, badge, cause, terms, count and text stay **exactly as they were**. Nothing is cleared, dimmed or annotated, and no line is added inside the alert.
   The state never changed (AC 11.3: a refused start changes nothing), so the alert and "Nothing changed" are both true.
3. When the request is refused for missing contact details, the existing inline `C-DOC-30` message and `C-DOC-31` link show under the button, as today. The alert is unchanged.
4. When the request succeeds but generation later fails, the state becomes `documents_failed`. The blocked alert unmounts and the existing `FailureAlert` replaces it. That includes R16, where a failed meaning-check call on a cover letter is reported as a provider error, not a block.
5. When the request succeeds but another run is already in progress (`startGenerating` returns false), the response is the current summary and the page shows that state. No error (AC 11.7).
6. When the details were deleted, the existing gate applies (AC 11.6). No new UI.

**Data-driven failure paths (no user-visible error).**
- An unknown or future cause renders as Journey C.
- A terms kind with zero located terms and `moreTerms = 0` renders the kind's reason and the claim, with no list (AC 1.4).
- A terms kind with zero listed terms but `moreTerms > 0` renders the reason, the overflow line on its own, then the claim. This happens when every located term was over 120 characters (OD-4).
- If the API can't be reached on load, the existing page-level `LoadErrorAlert` shows, as today.

### References

Mobbin MCP is not available in this session, so no Mobbin links can be cited. The references below are public products, cited from their documented behaviour.

| Screen | Reference | Adopt | Reject |
|---|---|---|---|
| Blocked alert, term treatment | GitHub push protection ("push declined due to repository rule violations"): names the rule, then lists each detected secret separately, then its location | A reason line per cause, then the flagged items as a separate list, then the context | The location line (path, commit). We have one passage, so the passage is the context |
| Blocked alert, reason per cause | Stripe Dashboard, a payment blocked by Radar: the rule that fired is named in plain words, separate from the generic "Blocked" status | One stable status ("Document blocked") with a reason message keyed to the cause | Internal rule names or codes. Causes and hard-fail codes stay internal |
| `not_confirmed` reason | Grammarly "clarity" suggestions and Google Docs "consider rephrasing": the tool says it couldn't be sure, without claiming an error in a specific word | A message about confirmation ("didn't confirm"), with no word singled out | Their inline underline, and suggested rewrites (no editing in scope) |
| Overflow line | GitHub's "and N more files not shown" in large diffs; Gmail's "N more" chip | A count of what isn't listed, as its own line | "and" or "more" phrasing that assumes a list above. Our line can stand alone (OD-4) |
| Retry failure | Linear and GitHub Actions "Re-run" failures: a transient toast while the failed record stays visible and unchanged | The record (our alert) stays put. The action's failure is reported apart from it | Replacing the record with the action's error |
| Term treatment, rejected option | Grammarly and Google Docs spelling: failing words underlined inside the text | Nothing | Inline marking. It needs exact positions, breaks up a passage with many marks, and `<mark>` or underline is not announced reliably |
| Claim quote | Eve's own Submission evidence and Career Profile fact quotes (`border-l-2` rule, `DESIGN.md` Type) | The quote style for the blocked text | The inline `Claim: "…"` form for a 45-word paragraph |

### Screen blueprints

#### Application detail, `documents_blocked`: the blocked alert (`C-DOC-3`, revised)

- **Goal**: understand in seconds what stopped the document. The text may claim more than its facts support, have numbers out of order, cite no fact, break a fixed rule, or be a rewording Eve didn't confirm.
- **Primary action**: "Generate again" (existing `GenerateDocumentsButton isRetry`, `outline` variant, below the alert, unchanged). The alert holds no actions, links or interactive elements. Only `reason.notConfirmed` may mention generating again, and never as an instruction (R2-8).
- **Reading order** (inside the alert, top to bottom):
  1. Icon `CircleX` (decorative, `aria-hidden`, unchanged).
  2. `application.blocked.title`. Always present.
  3. Reason message: one of the seven `application.blocked.reason.<cause>` slots, or `application.blocked.reason.fallback`. Always present.
  4. Term label (`application.blocked.terms.label` or, for `number_order`, `application.blocked.numbers.label`) and the term list. Shown only when the cause is a terms kind **and** at least one term is returned.
  5. Overflow line `application.blocked.terms.overflow`. Shown only when the cause is a terms kind **and** `moreTerms > 0`. It renders even when the list is empty (OD-4).
  6. Claim label `application.blocked.claim.label` and the blocked text as a quote. Shown whenever text is stored, for every cause including the fallback.
- **Disclosure**: none. The quote is never clamped or collapsed. The term list has no "show more". The overflow line is text, not a toggle.

**Anatomy by cause (OD-1's eight rows)**

| # | Cause | Paths | Reason slot | Label slot | Term list | Overflow line | Claim label + quote |
|---|---|---|---|---|---|---|---|
| 1 | `unsupported_terms` | P4 to P10, P15 | `reason.unsupportedTerms` | `terms.label` (one / other) | when ≥1 term | when `moreTerms > 0` | when stored |
| 2 | `number_order` | P13 | `reason.numberOrder` | `numbers.label` (one / other) | when ≥1 number | when `moreTerms > 0` | when stored |
| 3 | `no_fact` | P14 | `reason.noFact` | `terms.label` (one / other) | when ≥1 term | when `moreTerms > 0` | when stored |
| 4 | `contact_detail` | P1 | `reason.contactDetail` | never | never | never | when stored |
| 5 | `names_target` | P3 | `reason.namesTarget` | never | never | never | when stored |
| 6 | `unknown_fact` | P2 | `reason.unknownFact` | never | never | never | when stored |
| 7 | `not_confirmed` | P11, P12 | `reason.notConfirmed` | never | **never**, even if the API sends terms | never | when stored |
| 8 | fallback (null, absent or unknown cause; never stored) | none stored | `reason.fallback` | never | never | never | when stored (AC 6.1); absent when not (AC 6.2) |

**Render rule for Frontend: cause first, then count.**
- `TERMS_CAUSES = {unsupported_terms, number_order, no_fact}`, the contract's `BLOCKED_CLAIM_TERMS_CAUSES`.
- If the narrowed cause is not in that set, or is null, render no label, list or overflow line. The response contents don't matter.
- If it is in the set:
  - render the label and list when `terms.length > 0`;
  - render the overflow line when `moreTerms > 0`;
  - the two conditions are independent.
- The label slot is `numbers.label` when the cause is `number_order`, otherwise `terms.label`.
- Plural form: label `.one` when `terms.length === 1`, else `.other`. Overflow `.one` when `moreTerms === 1`, else `.other`.

**Term treatment: a separate, labelled term list. No marking inside the text.** (Unchanged.)

Why:
- **Plain text** (AC 8.6). Each term is a React text node in a `<bdi>` inside an `<li>`. No `dangerouslySetInnerHTML`, no Markdown, and the blocked text is not split. Inline marking would mean slicing model output at character offsets and re-assembling it with markup, which is where injection and off-by-one bugs live.
- **Readable in full.** The text renders untouched, as one quote.
- **1 term or 20.** The list wraps. It stays one glanceable row for 1 to 3 terms, the expected case, and a few rows at the cap. Order is first appearance (AC 1.3), so the list reads in the same order as the quote below.
- **No position dependency.** Client-side matching is wrong for this data: `5` would match inside `25%`, `remote` inside `remotely`. A list needs only the as-written strings, which the API supplies (AC 1.2).
- **Screen readers.** A labelled `<ul>` is announced as "{label}, list, 3 items" in reading order. `<mark>` and underlines are not announced by default in VoiceOver or NVDA.
- **Finding a term in context.** The quote sits directly below, and browser find works on plain text.

**Why the label is neutral (OD-1 consequence 3, PRD 1.10).** One label sits above whatever `unsupported_terms` returned, and the cause hides which of its eight rules fired.
- For `claim_word`, `gap`, `role_noun` and `borrowed_name`, the term is absent from the cited facts.
- For `support_inflation`, it is the line's opening verb, which a cited fact may contain.
- For `completion_word`, it is a word blocked by placement, whatever the facts say.
- For `posting_term`, it is blocked by count or line type.
- For `unsourced_quote`, it is a quoted sentence whose words may appear in the facts.

"No fact supports these" would be false for several of these, so the label says only that these are what the check flagged. The reason message carries the why, at the level of the claim. `no_fact` uses the same label, and `number_order` uses the numbers form of the same neutral wording.

**Term token look** (within `DESIGN.md`, no new tokens):
- Each `<li>` is an inline pill: radius full (DESIGN.md rule 7, pills), 1px hairline ring in `--border`, transparent ground (no fill, no status colour).
- Text: Geist 13px weight 500 in `--foreground`. Padding 2px 8px, 6px gap, `flex flex-wrap`.
- No icon, so it can't be confused with a status badge.
- No hover, no pointer cursor, not focusable: it is text, not a control. Selectable.
- `max-width:100%`, `overflow-wrap:anywhere`.
- **A term longer than 32 characters** uses `rounded-[10px]` instead of full, so wrapped text never runs into a stadium-shaped end. Realistically that is an `unsourced_quote` sentence of 33 to 120 characters, or a long compound. The test is a plain `term.length > 32`, with no measuring (Open question 3).

**Claim quote look** (unchanged):
- The label `application.blocked.claim.label` on its own line: 13px, weight 500, in the alert description colour.
- Then a `<blockquote>`: `border-l-2 border-primary/30 pl-3`, Geist 14px/1.5 in `--foreground`, `whitespace-pre-line`, `overflow-wrap:anywhere`, `max-width:72ch`.
- No italic and no quote marks; the rule acts as the quote mark.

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
│ │    {reason.unsupportedTerms: part of    │ │  ← ≤25 words. Claims more
│ │    the cover letter claims more than    │ │    than its cited facts
│ │    the facts it cites support …}        │ │    support. No "add it",
│ │                                         │ │    no retry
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

**Wireframe, 375px, `not_confirmed`** (the alert only)

```
┌─────────────────────────────────────────┐
│ ⊗  Document blocked                     │
│    {reason.notConfirmed: Eve checks     │  ← ≤25 words. "Didn't
│    that reworded text still means what  │    confirm". No missing
│    its facts say, and didn't confirm …} │    word, no "add a fact",
│                                         │    no "wrong", no promise
│    {claim.label}                        │  ← no label, no list, no
│    ┃ Led the migration of the payments  │    overflow line, even if
│    ┃ service to the new platform.       │    the API sends "led"
└─────────────────────────────────────────┘
```

**Wireframe, 375px, `no_fact` at the cap with overflow** (20 listed; `moreTerms = 5` can be 5 past the cap, or 4 past the cap plus 1 over length; the line reads the same)

```
┌─────────────────────────────────────────┐
│ ⊗  Document blocked                     │
│    {reason.noFact}                      │
│                                         │
│    {terms.label.other}                  │
│    ( Kubernetes ) ( 10 ) ( years )      │
│    ( Brightwave ) ( Staff ) ( 2018 )    │
│    … up to 20 pills …                   │
│    {terms.overflow.other, count = 5}    │  ← sibling after the <ul>
│                                         │
│    {claim.label}                        │
│    ┃ …text in full…                     │
└─────────────────────────────────────────┘
```

**Wireframe, 375px, `unsupported_terms`, some terms listed and one dropped for length** (OD-4: 2 listed, `moreTerms = 1`)

```
┌─────────────────────────────────────────┐
│ ⊗  Document blocked                     │
│    {reason.unsupportedTerms}            │
│                                         │
│    {terms.label.other}                  │
│    ( achieved ) ( market leader )       │
│    {terms.overflow.one, count = 1}      │  ← no "too long", no "more
│                                         │    than 20". Count only
│    {claim.label}                        │
│    ┃ …text in full, including the long  │
│    ┃ quoted sentence that wasn't listed │
└─────────────────────────────────────────┘
```

**Wireframe, 375px, every located term over 120 characters** (list empty, `moreTerms = 1`)

```
┌─────────────────────────────────────────┐
│ ⊗  Document blocked                     │
│    {reason.unsupportedTerms}            │
│                                         │
│    {terms.overflow.one, count = 1}      │  ← stands alone: no label,
│                                         │    no empty <ul>
│    {claim.label}                        │
│    ┃ …text in full…                     │
└─────────────────────────────────────────┘
```

**Wireframe, 375px, `unsupported_terms` with one long quoted term** (`unsourced_quote`, 33 to 120 characters)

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

**Wireframe, 375px, `contact_detail` / `names_target` / `unknown_fact` / fallback** (same shape as `not_confirmed`; only the reason slot differs)

```
┌─────────────────────────────────────────┐
│ ⊗  Document blocked                     │
│    {reason.<cause> | reason.fallback}   │
│                                         │
│    {claim.label}                        │  ← omitted with the quote
│    ┃ …text in full…                     │    when no text is
└─────────────────────────────────────────┘    stored (AC 6.2)
```

**Wireframe, 375px, Generate again failed** (Journey D, existing UI only)

```
│ ┌─────────────────────────────────────────┐ │
│ │ ⊗  Document blocked                     │ │  ← unchanged: same reason,
│ │    {reason.<cause>}                     │ │    terms, overflow and
│ │    …                                    │ │    text as before the press
│ └─────────────────────────────────────────┘ │
│ [ Generate again ]  (outline, enabled)      │  ← back to idle, focus here
│                                             │
│        ┌───────────────────────────────┐    │
│        │ ⓧ Couldn't generate the       │    │  ← existing C-ERR-2 toast,
│        │ documents. Nothing changed.   │    │    polite region, existing
│        │ Try again.                    │    │    position and timing
│        └───────────────────────────────┘    │
```

**Wireframe, 1280px, `unsupported_terms`.** Layout unchanged: the alert spans the content width (max 1120px, gutter 24px from lg). Text inside is capped at 72ch, and the pills wrap within the same cap.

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

At 1280px, `not_confirmed` and the other term-free causes have the same shape as at 375px, with the reason and quote capped at 72ch.

**Delta against EPIC-0001 `C-DOC-3`**
1. The single text "…included a claim with no matching Career Profile fact…" is retired. Seven reason messages, one per stored cause, plus one fallback replace it.
2. New conditional term list for three causes, with a neutral label (singular, plural, and a numbers form) and an overflow line.
3. The claim line `Claim: "{claim}"` becomes a label plus a quote block in foreground ink, placed last in the alert. It is no longer in `--destructive-text`.
4. Title "Document blocked" is kept unless the Copywriter changes it.
5. The F5 failure path, `C-DOC-15`, the "no download for the blocked document" rule, `C-DOC-13` "Generate again" and `C-ERR-2` are unchanged.
6. `C-DOC-7` (status badge, "Document blocked", destructive, `FileX`) is **unchanged**.

### Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| Application detail page | Existing host page | Header, badge, alert, Generate again, Documents viewer | Unchanged apart from the alert's contents |
| `DocumentBlockedAlert` (`C-DOC-3`) | Say what stopped the document and why | `CircleX`, title, reason, term label + list, overflow line, claim label + quote | Props: document kind, claim, cause (narrowed; unknown → null), terms, `moreTerms`. **No company or role props** (R2-2) |
| Term list | Show the flagged words or numbers | `<p id>` label, `<ul role="list" aria-labelledby>`, `<li><bdi>` pills | Plain text. Not interactive. Absent rather than empty. Only for the three terms causes |
| Overflow line | Say how many located terms aren't listed (cap, length, or both) | One `<p>` after the list, or alone | Only when `moreTerms > 0` on a terms cause |
| Claim quote | Show the blocked text in context | Label, `<blockquote>` | Full text, never clamped |
| Status badge `C-DOC-7` | Header status | "Document blocked", `FileX` | Unchanged |
| Generate again `C-DOC-13` | The one action | Existing `GenerateDocumentsButton isRetry`, outline | Unchanged UI. Works from `documents_blocked` after OD-2. Failure toast `C-ERR-2` unchanged |
| Empty state | (none new) | — | No terms means no label and no list. No "no terms" text |

### Feedback matrix

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Block, claims more than cited facts support (`unsupported_terms`, any of 8 rules) | Alert panel (persistent) | destructive | strong | `CircleX` | `reason.unsupportedTerms`, `terms.label` | Generate again (button, not named in copy) |
| Block, number order | Alert panel | destructive | strong | `CircleX` | `reason.numberOrder`, `numbers.label` | Generate again |
| Block, cites no fact | Alert panel | destructive | strong | `CircleX` | `reason.noFact`, `terms.label` | Generate again |
| Block, contact details | Alert panel | destructive | strong | `CircleX` | `reason.contactDetail` | Generate again |
| Block, names the employer or role | Alert panel | destructive | strong | `CircleX` | `reason.namesTarget` | Generate again |
| Block, cites a fact Eve didn't generate from | Alert panel | destructive | strong | `CircleX` | `reason.unknownFact` | Generate again |
| Block, meaning check didn't confirm | Alert panel | destructive | strong | `CircleX` | `reason.notConfirmed` | Generate again (the copy may say a new run can differ; R2-8) |
| Block recorded before this release, or unknown cause | Alert panel | destructive | strong | `CircleX` | `reason.fallback` | Generate again |
| Located terms not listed (cap or length) | Line inside the alert | inherits | — | none | `terms.overflow` | none |
| Generate again pressed | Button busy ("Starting…", spinner, disabled); alert stays | — | — | `ButtonSpinner` | existing `C-DOC-13` loading label | — |
| Generate again accepted (OD-2) | Status line `C-DOC-14`, badge "Generating", alert unmounts | info | outline | `LoaderCircle` (badge) | existing | — |
| Generate again request fails (network, 5xx) | Toast (existing `C-ERR-2`). **Alert unchanged** | destructive | strong | toaster's error icon (existing) | existing `C-ERR-2` | Press Generate again again |
| Generate again refused, contact name missing | Inline under the button (existing) | destructive | strong | none (existing) | existing `C-DOC-30`, `C-DOC-31` | Link to Settings › Contact details |
| Generation ends failed after Generate again | Existing `FailureAlert` (`documents_failed`); blocked alert unmounts | destructive | strong | existing | existing failure copy | Generate again |
| New block after Generate again | Alert remounts with the new cause, terms, count and text together | destructive | strong | `CircleX` | as above | Generate again |

### Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| `documents_blocked` badge (`C-DOC-7`) | strong | destructive | `FileX` | **Unchanged.** The Candidate must act before the Application can go ahead |
| Blocked alert (`C-DOC-3`) | strong | destructive | `CircleX` | Blocked work with a recovery action. Same for all seven causes and the fallback; only the contents change |
| Term pill | none (neutral ring) | none | none | It is evidence, not a status. A tone or icon would read as a second status badge |

### Copy slots

All slots belong to `DocumentBlockedAlert` (`C-DOC-3`, revised). Keys are prefixed `application.blocked.`, and the Copywriter's deck uses the same keys. **Final set: title, seven reason slots (one per stored cause), one fallback, the terms label, the numbers label, the overflow line, the claim label.** The label and overflow slots each have `.one` and `.other` plural forms.

**Shared rules for every reason message:**
- One or two complete sentences, **25 words or fewer** including placeholders. Whole translatable sentences; no concatenated fragments.
- The only placeholder is `{document}`, filled with "resume" or "cover letter" (lower case, mid-sentence). No `{company}`, `{role}`, `{count}` or `{term}` (R2-2).
- **Neutral noun for the blocked text.** For a cover letter it is a paragraph; for a resume it is a line (summary, bullet, skills, heading or education). Use a word true for both ("part", "passage", "text"). Never "paragraph" for a resume.
- Says what about the text failed and that the Application didn't go ahead.
- **Must be true for every path mapped to the cause** (PRD T1). The Paths column in the anatomy table is the test set.
- **No retry promise.** Never says "try again", "regenerate", "will pass", "should work" or "fix", and never quotes the button label. The copy must stay true when a retry fails or blocks again. Only exception: `reason.notConfirmed` may say generating again can give a different result (R2-8, PRD 9.6).
- **Never refers to the term list** ("below", "these words", "highlighted"), because the list may be absent (AC 1.4, OD-4).
- **No instruction to add a fact or word to the Career Profile**, for any cause (PRD T5).
- **Never speaks of the whole Career Profile lacking something** (PRD T2). Say "the facts it cites".
- **Never says the rest of the text passed** (PRD T6).
- Tone: plain, factual, calm. The guardrail worked, and the Candidate did nothing wrong. No blame, alarm or apology. No internal codes or names (`unsupported_claim`, `hardFail`, `CR4-01`, "judge", "model", "AI").
- Matches the voice of `C-DOC-20` to `C-DOC-29`.

| ID | Screen/Component | Situation | Condition | Intent (what the string must convey) | Budget | Gherkin / PRD ID |
|---|---|---|---|---|---|---|
| `application.blocked.title` | Blocked alert | Any block | Always | Name the state. Same words as the badge `C-DOC-7` unless the Copywriter has a reason to differ | ≤4 words | AC 8.7; `<copy:blocked.title>` |
| `application.blocked.reason.unsupportedTerms` | Blocked alert | Cause `unsupported_terms` (P4 to P10, P15) | Cause stored | **Revised (R2-3).** Part of the {document} **claims more than the facts it cites support**, so the Application didn't go ahead. It has to be true for all eight rules: an absent word (`claim_word`, `gap`, `role_noun`, `borrowed_name`), an overstated opening verb (`support_inflation`), a completion word (`completion_word`), too many posting words or one in the wrong line (`posting_term`), and an unsourced quotation (`unsourced_quote`). It **must not** say a word is missing from, not stated in, or unsupported by the facts or the Career Profile, and must not suggest adding one. It must read true with no list (OD-4: a long quotation is often counted, not listed) | ≤25 words | AC 1.1, 1.5, 1.9, 10.1; `<copy:blocked.reason.unsupported_terms>` |
| `application.blocked.reason.numberOrder` | Blocked alert | Cause `number_order` (P13) | Cause stored | The text's numbers have to come from one cited fact, in the order that fact gives them, and here they didn't. Must not say any number is missing. Must not say which numbers are out of order (all are listed) | ≤25 words | AC 2.2, 2.3; `<copy:blocked.reason.number_order>` |
| `application.blocked.reason.noFact` | Blocked alert | Cause `no_fact` (P14 only) | Cause stored | The text pointed to no Career Profile fact, so nothing backed up what it said. Must not tell the Candidate to add a fact (the text failed to cite one; the profile may be complete). Must not say a specific fact is wrong | ≤25 words | AC 1.8; `<copy:blocked.reason.no_fact>` |
| `application.blocked.reason.contactDetail` | Blocked alert | Cause `contact_detail` (P1) | Cause stored | The text contained contact details (an email address, a phone number or one of the Candidate's contact lines); Eve adds those only in the document header. Must not mention a missing fact or suggest adding one | ≤25 words | AC 3.1, 3.2; `<copy:blocked.reason.contact_detail>` |
| `application.blocked.reason.namesTarget` | Blocked alert | Cause `names_target` (P3; cover letter only) | Cause stored | **Revised (R2-2): one string, no names.** The text named the employer or the role the letter is addressed to; Eve writes those itself. **No `{company}` or `{role}` placeholder.** Must not say which of the two matched. Must not mention a missing fact or suggest adding one | ≤25 words | AC 4.1, 4.2; `<copy:blocked.reason.names_target>` |
| `application.blocked.reason.unknownFact` | Blocked alert | Cause `unknown_fact` (P2) | Cause stored | The text cited a fact that wasn't among the approved Career Profile facts Eve generated from. Must not say "not in your approved version" (contact facts are filtered out, PRD 5.2). Must not say "no matching fact" or suggest adding one | ≤25 words | AC 5.1, 5.2; `<copy:blocked.reason.unknown_fact>` |
| `application.blocked.reason.notConfirmed` | Blocked alert | Cause `not_confirmed` (P11, P12) | Cause stored | **Replaces `meaningUnconfirmed` (R2-1).** Eve checks that reworded text still means what its cited facts say, and that check **didn't confirm** this part of the {document}, so the Application didn't go ahead. It **must not**: say or imply a word, number or fact is missing, unsupported or not stated; tell the Candidate to add a fact or edit their Career Profile; say the check found the text false, wrong, refused or rejected it (it may not have run); say the text cites facts (P11 and P12 can cite none); say the rest passed; name the machinery ("AI", "model", "judge"); point to a list. It **may** say generating again can give a different result, but not as an instruction and not as a promise (PRD 9.6) | ≤25 words, 1 or 2 sentences | AC 9.1 to 9.6; **new** `<copy:blocked.reason.not_confirmed>` |
| `application.blocked.reason.fallback` | Blocked alert | Blocked before this release, or an unknown cause | Cause null, absent or not recognised | Part of the {document} didn't pass Eve's checks, so the Application didn't go ahead. **Must be true for all fifteen paths and any future one**: it names no cause (no "missing fact", "contact", "employer", "numbers", "order", "meaning", "confirm", "claims more"), implies no list, and doesn't mention releases or versions. It may say the exact reason wasn't recorded for this block | ≤25 words | AC 6.1, 6.2, 6.6, 10.10; `<copy:blocked.reason.fallback>` |
| `application.blocked.terms.label.one` | Term list label | 1 term | `unsupported_terms` or `no_fact`, `terms.length = 1` | Introduce the one word, number or quoted phrase the check flagged. **Neutral (OD-1, PRD 1.10)**: must not say "unsupported", "no fact supports", "missing", "not stated", "not in your Career Profile" or anything equivalent. Must fit a word, a number or a whole quoted sentence. Reads as a label, not a sentence | ≤5 words | AC 1.1, 1.7, 1.10; `<copy:blocked.terms.label.one>` |
| `application.blocked.terms.label.other` | Term list label | 2 or more terms | Same, `terms.length ≥ 2` | Plural of the above, same neutrality. No count (the list shows it) | ≤5 words | AC 1.1, 1.7, 1.10; `<copy:blocked.terms.label.other>` |
| `application.blocked.numbers.label.one` | Term list label | 1 number | `number_order`, `terms.length = 1` (possible after de-duplication, for example "from 2 days to 2 weeks") | Introduce the number involved. Same neutrality: not unsupported, missing or wrong | ≤5 words | AC 2.2, 1.10; `<copy:blocked.terms.label.numbers>` |
| `application.blocked.numbers.label.other` | Term list label | 2 or more numbers | `number_order`, `terms.length ≥ 2` | Introduce the text's numbers. Not unsupported, missing or out of order (all of them are listed, not only the culprits) | ≤5 words | AC 2.2, 1.10; `<copy:blocked.terms.label.numbers>` |
| `application.blocked.terms.overflow.one` | Overflow line | 1 located term not listed | Terms cause, `moreTerms = 1` | **Revised (R2-5, OD-4).** Say one more flagged item isn't listed. Takes `{count}`. It must be true **whether the item fell past the 20 cap or was too long to list**, so it gives **no reason**: no "too many", "too long", "more than 20", "limit", "couldn't show". It **must read on its own** with no list above (no "and", "plus", "also", "more", "other"). It may say the item is in the quoted text, which is always true because every counted term was found in it. Must not say "unsupported" or "missing" (neutral, as the label) | ≤8 words | AC 1.6; OD-4; `<copy:blocked.terms.overflow>` |
| `application.blocked.terms.overflow.other` | Overflow line | 2 or more located terms not listed | Terms cause, `moreTerms ≥ 2` | Same, plural, `{count}`. Must stay true when the count mixes cap and length drops | ≤8 words | AC 1.6; OD-4; `<copy:blocked.terms.overflow>` |
| `application.blocked.claim.label` | Claim label | Text stored | Any cause, including the fallback | Name what the quote is: the part of the {document} that was blocked. Neutral noun. Replaces the `Claim:` prefix; the quote has no quote marks | ≤5 words | AC 8.7; `<copy:blocked.claim>` |

**Overflow self-test for the Copywriter.** The overflow string must read correctly in all four cases:
- (a) 20 listed, `count = 4`, all past the cap;
- (b) 2 listed, `count = 1`, dropped for length;
- (c) 20 listed, `count = 5`, mixed;
- (d) nothing listed, `count = 1`, so the line sits directly under the reason.

Retired slots (do not appear in the deck):
- `application.blocked.reason.meaningUnconfirmed` (R2-1, replaced by `reason.notConfirmed`).
- `application.blocked.reason.namesTargetUnnamed` (R2-2).
- `application.blocked.terms.overflow.uncounted` (retired in revision 1).
- Any per-rule slot for `support_inflation`, `role_noun`, `gap`, `borrowed_name`, `posting_term`, `completion_word`, `unsourced_quote`, `goal_completion` or `role_overstated` (OD-1). None existed in revision 1, and none may be added.
- The `C-DOC-3` text "The {resume or cover letter} included a claim with no matching Career Profile fact, so this Application didn't go ahead." and the `Claim: "{claim}"` format.

Not slots, unchanged and not to be re-worded in this epic: `C-DOC-7`, `C-DOC-13` ("Generate again", "Starting…"), `C-DOC-14`, `C-DOC-30`, `C-DOC-31`, `C-ERR-2`.

`<copy:blocked.terms.a11y_name>` from the Gherkin is **not needed**. The list is named by its visible label through `aria-labelledby`, so the accessible name equals the visible text.

**Gherkin crosswalk.**
- `<copy:blocked.reason.X>` maps to `application.blocked.reason.{camelCase X}`.
- `<copy:blocked.terms.label.numbers>` maps to `numbers.label.one` and `.other`.
- `<copy:blocked.terms.overflow>` maps to `terms.overflow.one` and `.other`.
- `<copy:blocked.claim>` maps to `claim.label` plus the quote.

The Gherkin needs these updates (QA owns them, recorded here so the copy and tests agree):
1. A new placeholder `<copy:blocked.reason.not_confirmed>`, and scenarios for P11 and P12 that show that reason, the claim, and no list or overflow line even with terms in the response (AC 9.5, 1.11).
2. The fallback row's "true for all five reasons" becomes "true for all fifteen paths".
3. The `unknown_fact` row's "approved Career Profile version" contradicts PRD 5.2. It becomes "not among the approved facts Eve generated from".
4. The `names_target` step "filled from company … and role … if the slot uses them" becomes: the slot uses neither (R2-2).
5. The overflow step "{count} equal to 30 minus N" holds only when no term is over 120 characters. Add an OD-4 example where `count` includes a term dropped for length.
6. Drop `<copy:blocked.terms.a11y_name>`.

### Interaction patterns

- **Loading**: no new loading state. The page uses the existing `ApplicationDetailSkeleton`; the alert renders with the record, never on its own. While "Generate again" is pending, the button shows its existing busy state and the alert stays mounted.
- **Empty**:
  - No terms means no label and no list: no empty `<ul>`, no empty quotes, no "none" text.
  - No text stored means no claim label and no quote.
  - The title and reason message are never empty.
  - An empty list with `moreTerms > 0` shows the overflow line alone.
- **Generate again success** (OD-2): the state moves to `generating`, so the alert unmounts and the existing generating UI takes over. No transition is added.
- **Generate again failure**: the button goes back to idle and the existing `C-ERR-2` toast shows. The alert is not re-rendered, dimmed or annotated, and no inline error is added to it, because the alert describes the block, not the retry.
- **Motion**: none added. The alert does not animate in or out, and pills have no hover or press state. Per `emil-design-eng`, motion only explains a change the user caused, and that change is already carried by the badge and status line. The toast keeps the toaster's existing motion.
- **Real-time**: the page's existing 5s poll during `generating`. Cause, terms, count and text come from one record and change together (AC 8.1). Frontend must not cache terms apart from the claim.
- **Destructive confirmations**: none. The alert has no actions.

### Style decisions

**Per DESIGN.md.** No new tokens, components or colours.
- The pill uses `--border` and `--foreground`.
- Long terms use the 10px radius DESIGN.md gives controls (Open question 3).
- The quote uses `border-primary/30`, as `profile-sections.tsx` does.
- The alert keeps the `destructive` variant of `shared/ui/alert.tsx`.

### Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Term pill | 33 to 120 characters (contract max): an `unsourced_quote` sentence, a long compound, "1,500,000" | n/a | n/a | n/a | Over 32 characters: 10px radius. Always `max-width:100%`, `overflow-wrap:anywhere`. Wraps inside the token at 375px and never overflows the alert. Text inside `<bdi>`. Never truncated by the web |
| Term over 120 characters | Not sent (OD-4). Counted in `moreTerms` | — | — | — | Appears only as part of the overflow count. The full text is in the quote |
| Term list | Multi-word terms ("June 2021") | 0 terms → no list and no label (AC 1.4) | 20 shown (cap), wrapped across rows, plus the overflow line. `no_fact` will often hit the cap | `blockedClaimTerms` absent or null → `[]` | Order as returned. No client sorting, de-duplication or case change |
| Term list, repeated term | — | — | "remote" ×3 | — | Shown once (backend de-duplicates). Frontend does not re-count |
| Term list on a term-free cause | — | — | — | Terms or count sent with `contact_detail`, `names_target`, `unknown_fact`, `not_confirmed`, null or unknown cause (valid by contract, D2a) | **Not rendered.** Cause decides |
| Overflow line | — | `moreTerms` 0, null or absent → not rendered | `moreTerms` in the hundreds | — | Never inside the `<ul>`. Renders alone when the list is empty and `moreTerms > 0`. Never on a term-free cause. Copy gives no reason for the drop (OD-4) |
| Reason message | — | — | — | Cause null or unknown → `reason.fallback`. No company or role needed (R2-2) | Wraps; `overflow-wrap:anywhere` |
| Claim quote | 200-word cover-letter paragraph; one-word skills line | `null` → no label, no quote (AC 6.2) | — | — | Full text, no clamp, 72ch cap, `whitespace-pre-line`. Plain text only (AC 8.6) |
| Generate again | — | — | Pressed repeatedly while the network fails | — | Disabled while pending, so one request at a time. Each failure shows one `C-ERR-2` toast; the toaster's existing stacking applies. The alert never changes |

### Accessibility requirements

- **Reading order** (DOM equals visual): title → reason → term label → term list → overflow line → claim label → quote. Then, outside the alert, "Generate again".
- **Term list semantics**:
  - `<p id={useId()}>{label}</p>`, then `<ul role="list" aria-labelledby=…>` with one `<li><bdi>{term}</bdi></li>` per term.
  - `role="list"` is required because Safari drops list semantics under `list-style:none`.
  - Announced as "{label}, list, N items", then each term.
  - `<bdi>` keeps a right-to-left term from reordering its neighbours.
- **Overflow line alone**: a plain `<p>`. With no list, it is read straight after the reason, which is why its copy must stand alone.
- **Not colour alone (AC 1.7)**: terms are identified by a visible text label, list structure, and their position apart from the quote. The ring is decoration. In forced-colours mode the label and list still identify the terms.
- **Contrast**:
  - title, reason, labels and overflow use `--destructive-text` on `--card` (≥4.5:1, DESIGN.md Colour);
  - terms and quote use `--foreground` on `--card`;
  - the ring and the quote rule carry no meaning on their own.
  - Verify in light, dark and `prefers-contrast: more`.
- **Live region**: the `Alert` primitive's `role="alert"` is kept, so the alert is announced when it mounts after the poll flips the state. See Open question 1.
- **Generate again failure**: the toaster's existing polite region announces `C-ERR-2`. Focus stays on the button, which is enabled again, so a keyboard user can press it again or Tab on. The alert is not re-announced, because it does not re-mount.
- **Generate again success**: the alert unmounts. Focus stays on the button, which now reflects the generating state per existing behaviour. No new focus handling.
- **Keyboard**: nothing inside the alert is focusable. Pills get no `tabindex`, `role="button"` or pointer cursor.
- **Focus management**: unchanged. Focus never moves to the alert, on mount or on retry failure.
- **Reflow**: at 200% zoom and 320 CSS px, pills (including long ones) and the quote wrap without horizontal scrolling (WCAG 1.4.10).
- **Language**: terms and quote are in the document's language. No `lang` override.

### Responsive behavior

No breakpoint, grid or page-layout change. Within the alert:

| Width | Behaviour |
|---|---|
| 375px (base, gutter 16px) | Alert at full content width. Icon column 16px + 8px gap, so the text column is about 287px. Pills wrap with a 6px gap; a long term wraps inside its 10px-radius token. The overflow line wraps as normal text. The quote fills the text column. No horizontal scroll. "Generate again" sits below the alert. The `C-ERR-2` toast uses the toaster's existing mobile position. |
| 768px (md) | Same structure. Page title grows (existing). |
| 1280px (lg/xl, gutter 24px, content max 1120px) | Alert spans the content width above the 7/5 grid, as today. Reason, term list, overflow line and quote are each capped at `max-width:72ch`. |

Coarse pointers: nothing in the alert is interactive. "Generate again" keeps its existing 40 to 44px coarse-pointer height.

### Open design questions

1. **`role="alert"` with the full text** (carried, non-blocking).
   - Default: keep it.
   - Alternative: keep `role="alert"` on the title and reason only, with the list, overflow and quote outside the live region, through a variant of `DocumentBlockedAlert`, not `shared/ui/alert.tsx`.
2. **Claim line format** (carried, non-blocking). This spec changes `Claim: "{claim}"` to a label plus a quote, which changes an EPIC-0001 format and the AC 8.8 assertion. PRD AC 8.7 allows it ("kept or revised").
3. **Oversized terms: the architecture text is behind OD-4** (new, Architect, non-blocking for design).
   - `architecture.r2.md` R2-10 and D6 step 5 still say a term over 120 characters is left out and **not counted**. OD-4 rules it **is counted** in `blockedClaimMoreTerms`, and this spec follows OD-4.
   - The web renders the count as sent either way, so Frontend is unaffected. Backend's `locateTerms` step 5 and its tests must count the dropped term.
   - R2-10's "a count is always sent with a cause" description of revision 1 is also superseded: this spec now expects a count only for the three terms causes (R2-6).
4. **10px radius on long term tokens** (carried, minor DESIGN.md rule 7 conflict). Rule 7 gives pills a full radius and controls 10px. A full radius on a token that wraps to three lines clips into the text.
   - Default: tokens over 32 characters use 10px.
   - Alternative: full radius always, with long terms shown as a plain quoted line instead of a pill.

### TL;DR for downstream agents

- Surface: the existing `C-DOC-3` alert on `/applications/:id` only. No new route, link, action or slot outside the alert. `C-DOC-7`, `C-DOC-13` and `C-ERR-2` are unchanged.
- Slots: title; `reason.unsupportedTerms`, `numberOrder`, `noFact`, `contactDetail`, `namesTarget`, `unknownFact`, `notConfirmed`; `reason.fallback`; `terms.label` and `numbers.label` (one/other, neutral); `terms.overflow` (one/other); `claim.label`. `meaningUnconfirmed` and `namesTargetUnnamed` are retired.
- A list appears only for `unsupported_terms`, `number_order` and `no_fact`, decided by cause before count. The overflow line counts terms dropped for the cap **and** for length (OD-4), gives no reason, and reads alone.
- Generate again works (OD-2). The alert promises nothing and stays the same when the request fails. Only `notConfirmed` may say a new run can differ.
- Open: `role="alert"` scope, the claim format, the architecture's "not counted" text (OD-4 wins), and the 10px radius.
