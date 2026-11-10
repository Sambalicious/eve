# EPIC-0009 Blocked claim detail: design spec

Inputs: `prd.md` (approved), `run-brief.md`, EPIC-0001 `design-spec.r4.md` (F5 failure path line 263, `C-DOC-3` line 1025, `C-DOC-7` line 1029, Status vocabulary line 1336), `DESIGN.md`, `apps/web/src/components/application-record/ui/document-blocked-alert.tsx`, `apps/web/src/pages/application-detail/ui/application-detail-page.tsx`, `apps/web/src/entities/application/model/copy.ts`, `apps/web/src/shared/ui/alert.tsx`.

Scope: one existing component, the `C-DOC-3` alert on the existing Application detail page (`/applications/:applicationId`). **No new route, page, section, navigation item, dialog, link or action is introduced.** The page shell, header, breakpoints and the 12-column grid below the alert are unchanged.

### UX flows

**Prerequisite.** Signed in as the owning Candidate (row-level security, PRD AC 8.5). The Application is in `documents_blocked`. The alert renders only in that state (AC 8.2).

**Journey A: a block with failing terms (`unsupported_terms`, `no_fact`, `number_order`). Happy path.**
1. The Candidate opens the Application from `/documents`, Home's "Needs you", or the daily email link. Route unchanged.
2. The header badge reads "Document blocked" (`C-DOC-7`, unchanged).
3. Below the header (and below Submission evidence when it exists), the destructive alert shows: title, the reason message for this failure kind, a labelled list of the failing terms, an overflow line if needed, then the blocked paragraph in full under its label.
4. The Candidate reads the term list ("remote") and knows what failed without scanning the paragraph. The paragraph is underneath for context.
5. The Candidate decides: the word is true and missing from their Career Profile (they go to `/profile` by the existing navigation; the alert adds no link, PRD open question 5), or the model made it up, so they press the existing "Generate again" button below the alert.
6. "Generate again": the badge turns to "Generating" (`C-DOC-6`), the status line `C-DOC-14` shows, and the alert unmounts because the state left `documents_blocked`. On success the documents appear. On a new block the alert comes back with the new kind, terms and paragraph together (AC 8.1). Nothing from the old block survives.

**Journey B: a block with no terms (`contact_detail`, `names_target`, `unknown_fact`).**
1 to 2 as Journey A.
3. The alert shows the title, the reason message for the kind, and the paragraph. There is no term list and no overflow line (AC 3.1, 4.1, 5.1).
4. The reason message tells the Candidate that nothing is missing from their Career Profile; the next step is "Generate again".

**Journey C: an Application blocked before this release (most common failure path for old data).**
1 to 2 as Journey A.
3. No failure kind is stored. The alert shows the title, the fallback message, and the paragraph if one is stored (AC 6.1); with no stored paragraph, the title and fallback only (AC 6.2).
4. "Generate again" works as before.

**Data-driven failure paths (no user-visible error).** An unknown or future failure kind from the API renders as Journey C. A term-bearing kind with zero locatable terms renders as Journey B for that kind's reason message (AC 1.4). The API is unreachable: the existing page-level `LoadErrorAlert` handles it, as today.

### References

Mobbin MCP is not available in this session, so no Mobbin links can be cited. The references below are public products, cited from their documented behaviour.

| Screen | Reference | Adopt | Reject |
|---|---|---|---|
| Blocked alert, term treatment | GitHub push protection ("push declined due to repository rule violations"): names the rule, then lists each detected secret separately, then its location | A reason line per rule, then the offending items as a separate list, then the context | The location line (path, commit). We have one paragraph, so the paragraph itself is the context |
| Blocked alert, reason per kind | Stripe Dashboard, a payment blocked by Radar: the rule that fired is named in plain words, separate from the generic "Blocked" status | One status ("Document blocked") with a reason message keyed to the cause, so the badge stays stable | Showing the internal rule name or code. The reason codes stay internal |
| Term treatment, rejected option | Grammarly and Google Docs spelling: failing words are underlined inside the text | Nothing | Inline marking. It depends on exact character positions, fragments a paragraph with many marks, and `<mark>`/underline is not announced reliably by screen readers |
| Claim quote | Eve's own Submission evidence and Career Profile fact quotes (`border-l-2` rule, `DESIGN.md` Type: "Quotes from the resume or a posting are plain Geist with a thin cobalt-tinted rule") | The quote style for the blocked paragraph | The inline `Claim: "…"` form for a 45-word paragraph |

### Screen blueprints

#### Application detail, `documents_blocked`: the blocked alert (`C-DOC-3`, revised)

- **Goal**: understand in seconds what failed and whether it is a Career Profile gap, a model mistake or an Eve rule.
- **Primary action**: "Generate again" (existing `GenerateDocumentsButton`, below the alert, unchanged). The alert holds no actions, links or interactive elements.
- **Reading order** (inside the alert, top to bottom):
  1. Icon `CircleX` (decorative, `aria-hidden`, unchanged).
  2. `application.blocked.title`. Always present.
  3. Reason message: one of `application.blocked.reason.*` keyed by failure kind, or `application.blocked.reason.fallback`. Always present.
  4. Term label (`application.blocked.terms.label.*` or `application.blocked.numbers.label.*`) and the term list. Conditional: kind is `unsupported_terms`, `no_fact` or `number_order`, **and** at least 1 term is returned.
  5. Overflow line `application.blocked.terms.overflow.*`. Conditional: the API reports more failing terms than it returned.
  6. Claim label `application.blocked.claim.label` and the blocked paragraph as a quote. Present whenever a paragraph is stored, for every kind including the fallback.
- **Disclosure**: none. The paragraph is never clamped or collapsed; the Candidate needs it in full (PRD). There is no "show more" on the term list; overflow is a line, not a toggle.

**Anatomy by failure kind**

| Failure kind | Title | Reason slot | Term label slot | Term list | Overflow line | Claim label + quote |
|---|---|---|---|---|---|---|
| `unsupported_terms` | always | `reason.unsupportedTerms` | `terms.label.one` / `.other` | when ≥1 term | when truncated | when stored |
| `number_order` | always | `reason.numberOrder` | `numbers.label.one` / `.other` | when ≥1 number | when truncated | when stored |
| `no_fact` | always | `reason.noFact` | `terms.label.one` / `.other` | when ≥1 term | when truncated (likely, see Worst-case data) | when stored |
| `contact_detail` | always | `reason.contactDetail` | never | never | never | when stored |
| `names_target` | always | `reason.namesTarget`, or `reason.namesTargetUnnamed` when the company or role title is missing | never | never | never | when stored |
| `unknown_fact` | always | `reason.unknownFact` | never | never | never | when stored |
| none, or a kind the web doesn't know | always | `reason.fallback` | never | never | never | when stored (AC 6.1); absent when not (AC 6.2) |

Render rule for Frontend: the term list is decided by **kind first, then count**. For `contact_detail`, `names_target`, `unknown_fact` and the fallback, never render a list even if the API sends terms.

**Term treatment: a separate, labelled term list. No marking inside the paragraph.**

Defence against the PRD constraints:
- **Plain text** (AC 8.6). Each term is a React text node inside an `<li>`. No `dangerouslySetInnerHTML`, no Markdown, no string splitting of the paragraph. Inline marking would require slicing model output at character offsets and re-assembling it with markup, which is exactly where an injection or an off-by-one bug lives.
- **Paragraph readable in full.** The paragraph is rendered untouched, as one quote. With 10 inline marks a 45-word paragraph becomes a striped block that is harder to read than the original.
- **1 term or 10.** The list wraps; it stays one glanceable row for 1 to 3 terms (the expected case) and a few wrapped rows for 10. Order is first appearance in the paragraph (AC 1.3), so the list reads in the same order as the quote below it.
- **Repeated terms.** The backend de-duplicates case-insensitively (AC 1.3), so a repeated term appears once in the list. Inline marking would have to choose between marking every occurrence (noise) and marking one (misleading).
- **No position dependency.** Inline marking needs exact offsets from the API or client-side matching. Client matching is wrong for this data: the number `5` would match inside `25%` or `50%`, `remote` inside `remotely`. A list needs only the as-written strings the PRD already requires (AC 1.2).
- **Screen readers.** A labelled `<ul>` is announced as "{label}, list, 3 items" in reading order. `<mark>` and underlines are not announced by default in VoiceOver or NVDA, so inline marking would need hidden "start/end of term" text injected into the paragraph, which would interrupt its reading.
- **Finding a term in context.** The term is short and the paragraph sits directly below it; browser find works on plain text. Inline marking adds nothing the list doesn't give, and it brings every risk above. That is why "both" is rejected too.

**Term token look** (within `DESIGN.md`, no new tokens): each `<li>` is an inline pill. Radius full (DESIGN.md rule 7, pills), 1px hairline ring in `--border`, transparent ground (no fill, no status colour), Geist 13px weight 500 in `--foreground`, padding 2px 8px, gap 6px between pills, `flex flex-wrap`. No icon, so it cannot be confused with a status badge (badges carry an icon and a tone). No hover, no pointer cursor, not focusable: it is text, not a control. Text is selectable. A long term breaks with `overflow-wrap:anywhere` inside its pill; `max-width:100%`.

**Claim quote look**: the label `application.blocked.claim.label` on its own line (13px, weight 500, inherits the alert description colour), then a `<blockquote>` with `border-l-2 border-primary/30 pl-3`, Geist 14px/1.5 in `--foreground`, `whitespace-pre-line`, `overflow-wrap:anywhere`, `max-width:72ch`, no italic, no quote marks (the rule is the quote mark). This matches `profile-sections.tsx` fact quotes and `DESIGN.md` Type.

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
│ │    {reason.unsupportedTerms: cover      │ │  ← reason, ≤25 words
│ │    letter … didn't go ahead.}           │ │
│ │                                         │ │
│ │    {terms.label.one}                    │ │  ← label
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
│ [ Generate again ]                          │  ← existing primary
│─────────────────────────────────────────────│
│ Documents  [Resume | Cover letter]          │
│ No cover letter for this Application yet.   │  ← C-DOC-15
└─────────────────────────────────────────────┘
```

**Wireframe, 375px, `no_fact` with overflow** (the alert only)

```
┌─────────────────────────────────────────┐
│ ⊗  Document blocked                     │
│    {reason.noFact}                      │
│                                         │
│    {terms.label.other}                  │
│    ( Kubernetes ) ( 10 ) ( years )      │
│    ( Brightwave ) ( Staff ) ( 2018 )    │
│    ( 2024 ) ( AWS ) ( Certified )       │
│    ( Architect )                        │
│    {terms.overflow.other: n = 4}        │
│                                         │
│    {claim.label}                        │
│    ┃ …paragraph in full…                │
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

**Wireframe, 375px, `contact_detail` / `names_target` / `unknown_fact` / fallback** (same shape; only the reason slot differs)

```
┌─────────────────────────────────────────┐
│ ⊗  Document blocked                     │
│    {reason.<kind> | reason.fallback}    │
│                                         │
│    {claim.label}                        │  ← omitted with the quote
│    ┃ …paragraph in full…                │    when no paragraph is
└─────────────────────────────────────────┘    stored (AC 6.2)
```

**Wireframe, 1280px, `unsupported_terms`.** The layout is unchanged: the alert spans the page's content width (max 1120px, gutter 24px from lg). Text inside it is capped at 72ch so lines stay readable; the pills wrap within the same cap.

```
┌ max 1120 ───────────────────────────────────────────────────────────────────────────┐
│ Documents › Frontend Engineer, Ads at Reddit                                        │
│ Frontend Engineer, Ads at Reddit                                                 ⋯  │
│ [FileX Document blocked]  Career Profile version 2  Created 10 Nov 2026  Employer ↗ │
│ Requisition ID      …                                                               │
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
│ [ Generate again ]                                                                  │
│─────────────────────────────────────────────────────────────────────────────────────│
│ Documents (xl: col-span-7)                 │ Eligibility, Match, Outcomes (col 5)  │
└─────────────────────────────────────────────────────────────────────────────────────┘
```

**Delta against EPIC-0001 `C-DOC-3`** (line 1025)
1. The single text "…included a claim with no matching Career Profile fact…" is retired. It is replaced by six reason messages keyed by failure kind and one fallback (`application.blocked.reason.*`).
2. New conditional term list with a label (singular, plural, and a numbers form) and an overflow line.
3. The claim line `Claim: "{claim}"` is revised to a label plus a quote block in foreground ink. The paragraph moves to the end of the alert, after the terms. It is no longer rendered in `--destructive-text` (a 45-word paragraph in red is hard to read and makes the whole quote look like the error).
4. Title "Document blocked" is kept unless the Copywriter changes it.
5. The F5 failure path (line 263), `C-DOC-15`, the "no download for the blocked document" rule and "Generate again" are unchanged.
6. `C-DOC-7` (the status badge, "Document blocked", destructive, `FileX`) is **unchanged**.

### Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| Application detail page | Existing host page | Header, badge, alert, Generate again, Documents viewer | Unchanged apart from the alert's contents. No new route or navigation |
| `DocumentBlockedAlert` (`C-DOC-3`) | Say what failed and why | `CircleX`, title, reason, term label + list, overflow line, claim label + quote | Takes the document kind, the claim, the failure kind, the terms, the overflow count or flag, and the company and role title (for `names_target`) |
| Term list | Show the failing words or numbers | `<p id>` label, `<ul aria-labelledby>`, `<li>` pills | Plain text. Not interactive. Absent rather than empty |
| Overflow line | Say that more terms exist than are shown | One line after the list | Only when the API says it truncated |
| Claim quote | Show the blocked paragraph in context | Label, `<blockquote>` | Full text, never clamped |
| Status badge `C-DOC-7` | Header status | "Document blocked", `FileX` | Unchanged |
| Generate again | Primary action | Existing `GenerateDocumentsButton isRetry` | Unchanged, outside the alert |
| Empty state | (none new) | — | With no terms, the list and its label are not rendered. No "no terms" text |

### Feedback matrix

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Block, unsupported words or numbers | Alert panel (persistent) | destructive | strong | `CircleX` | `reason.unsupportedTerms`, `terms.label.*` | Generate again; or add the fact through Career Profile (no link) |
| Block, number order | Alert panel | destructive | strong | `CircleX` | `reason.numberOrder`, `numbers.label.*` | Generate again |
| Block, paragraph cites no fact | Alert panel | destructive | strong | `CircleX` | `reason.noFact`, `terms.label.*` | Generate again |
| Block, contact details in a paragraph | Alert panel | destructive | strong | `CircleX` | `reason.contactDetail` | Generate again |
| Block, paragraph names the employer or role | Alert panel | destructive | strong | `CircleX` | `reason.namesTarget` / `reason.namesTargetUnnamed` | Generate again |
| Block, cites a fact outside the approved version | Alert panel | destructive | strong | `CircleX` | `reason.unknownFact` | Generate again |
| Block recorded before this release, or unknown kind | Alert panel | destructive | strong | `CircleX` | `reason.fallback` | Generate again |
| More terms than the cap | Line inside the alert | inherits | — | none | `terms.overflow.*` | none |
| Generate again pressed | Status line (existing `C-DOC-14`), alert unmounts | info | outline | `LoaderCircle` (badge) | existing | — |
| New block after Generate again | Alert remounts with the new kind, terms and paragraph together | destructive | strong | `CircleX` | as above | Generate again |

### Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| `documents_blocked` badge (`C-DOC-7`) | strong | destructive | `FileX` | **Unchanged.** The Candidate must act before the Application can go ahead. EPIC-0009 does not touch the badge, its copy or its icon |
| Blocked alert (`C-DOC-3`) | strong | destructive | `CircleX` | Unchanged weight: blocked work with a recovery action. Only the contents change |
| Term pill | none (neutral ring) | none | none | It is evidence, not a status. A tone or icon would read as a second status badge |

### Copy slots

All slots belong to `DocumentBlockedAlert` on the Application detail page (`C-DOC-3`, revised). Keys are prefixed `application.blocked.`; the Copywriter's deck uses the same keys. Shared rules for every reason message:
- One or two complete sentences, **25 words or fewer** including the placeholder. Whole translatable sentences; no concatenation of fragments.
- `{document}` is filled by the web with "resume" or "cover letter" (lower case, mid-sentence). The Copywriter may write it as `{resume or cover letter}`; the web maps it the same way.
- States what about the paragraph failed and that the Application didn't go ahead. It may point to "Generate again" by name, since that button is always shown in this state.
- **Never refers to the term list's position ("below", "these words")**, because the list may be absent (AC 1.4).
- Tone: plain, factual, calm. The guardrail worked; the Candidate did nothing wrong. No blame, no alarm, no apology, no internal codes (`unsupported_claim`, `CR4-01`, `SEC-401`).
- Matches the voice of `C-DOC-20` to `C-DOC-29`.

| ID | Screen/Component | Situation | Condition | Intent (what the string must convey) | Budget | Gherkin / PRD ID |
|---|---|---|---|---|---|---|
| `application.blocked.title` | Blocked alert | Any block | Always | Name the state. Same words as the badge `C-DOC-7` unless the Copywriter has a reason to differ | ≤4 words | AC 8.7; EPIC-0001 `tailored-documents.feature` outline line 81 (revised per AC 8.8) |
| `application.blocked.reason.unsupportedTerms` | Blocked alert | Kind `unsupported_terms` | Kind stored | A paragraph in the {document} used words or numbers that the Career Profile facts it cited don't support, so the Application didn't go ahead. Must say "the facts it cited", not "your Career Profile": the word may exist in another fact. May say a term needs to be in a cited fact before it can appear | ≤25 words | AC 1.1, 1.5 |
| `application.blocked.reason.numberOrder` | Blocked alert | Kind `number_order` | Kind stored | The paragraph's numbers are in the Career Profile, but they have to come from one fact in the order that fact gives them. Must not say any number is missing | ≤25 words | AC 2.2, 2.3 |
| `application.blocked.reason.noFact` | Blocked alert | Kind `no_fact` | Kind stored | The paragraph pointed to no Career Profile fact at all, so nothing could support its words | ≤25 words | AC 1.8 |
| `application.blocked.reason.contactDetail` | Blocked alert | Kind `contact_detail` | Kind stored | The paragraph contained contact details (an email, phone number or contact line); Eve puts those only in the document header. Must not mention a missing fact | ≤25 words | AC 3.2 |
| `application.blocked.reason.namesTarget` | Blocked alert | Kind `names_target` | Company and role title both known | The paragraph named the employer or the role ({company}, {role}); Eve writes those itself. Must not say which of the two matched. Must not mention a missing fact | ≤25 words | AC 4.2 |
| `application.blocked.reason.namesTargetUnnamed` | Blocked alert | Kind `names_target` | Company or role title missing | Same as above without names | ≤25 words | AC 4.2 |
| `application.blocked.reason.unknownFact` | Blocked alert | Kind `unknown_fact` | Kind stored | The paragraph cited a fact that isn't in the approved Career Profile version these documents were generated from. Must not say "no matching fact" and must not tell the Candidate to add one | ≤25 words | AC 5.2 |
| `application.blocked.reason.fallback` | Blocked alert | Blocked before this release, or an unknown kind | No kind stored, or kind not recognised | A paragraph in the {document} didn't pass Eve's checks, so the Application didn't go ahead. **Must be true for all five reasons**: it names no cause (no "missing fact", no "contact", no "employer", no "numbers"), implies no term list, and does not mention releases or versions. It may say that the exact reason wasn't recorded for this block | ≤25 words | AC 6.1, 6.2 |
| `application.blocked.terms.label.one` | Term list label | 1 term | `unsupported_terms` or `no_fact`, 1 term | Introduce the one word or number that no cited fact supports. Must cover a word or a number without the web choosing which. Reads as a label; no trailing sentence | ≤6 words | AC 1.1, 1.7 |
| `application.blocked.terms.label.other` | Term list label | 2 or more terms | Same, ≥2 terms | Plural of the above. Count-free; the list shows the count | ≤6 words | AC 1.1, 1.7 |
| `application.blocked.numbers.label.one` | Term list label | 1 number | `number_order`, 1 number (only possible after de-duplication) | Introduce the number involved. Must not say it is unsupported or missing | ≤6 words | AC 2.2 |
| `application.blocked.numbers.label.other` | Term list label | 2 or more numbers | `number_order`, ≥2 numbers | Introduce the paragraph's numbers. Must not say they are unsupported or missing | ≤6 words | AC 2.2 |
| `application.blocked.terms.overflow.one` | Overflow line | Exactly 1 term not shown | API reports a total, total − shown = 1 | Say one more term exists that isn't listed. Takes `{count}` | ≤6 words | AC 1.6 |
| `application.blocked.terms.overflow.other` | Overflow line | 2 or more terms not shown | Total − shown ≥ 2 | Same, plural, `{count}` | ≤6 words | AC 1.6 |
| `application.blocked.terms.overflow.uncounted` | Overflow line | Truncated, count unknown | The API reports truncation but no total | Say more terms exist than are listed, with no number | ≤6 words | AC 1.6 |
| `application.blocked.claim.label` | Claim label | Paragraph stored | Any kind, including fallback | Name what the quote is: the paragraph from the {document} that was blocked. Replaces the `Claim:` prefix; the quote itself has no quote marks | ≤4 words | AC 8.7 (claim line revised) |

Accessible names: **no extra slot is needed.** The list is named by its visible label through `aria-labelledby`, so the accessible name always equals the visible text. The quote is introduced by its visible label in reading order.

Retired: the `C-DOC-3` text "The {resume or cover letter} included a claim with no matching Career Profile fact, so this Application didn't go ahead." and the `Claim: "{claim}"` format. The Gherkin writer revises EPIC-0001's outline (AC 8.8) to the deck's `reason.*` strings.

### Interaction patterns

- **Loading**: no new loading state. The page uses the existing `ApplicationDetailSkeleton`; the alert renders with the record, never on its own.
- **Empty**: no terms means no label and no list (no empty `<ul>`, no empty quotes, no "none" text). No paragraph means no claim label and no quote. The title and the reason message are never empty.
- **Motion**: none added. The alert does not animate in. Pills have no hover or press state. This follows `emil-design-eng`: motion only where it explains a change the user caused. When the polled state flips from `generating` to `documents_blocked`, the alert appears with the page update, as today.
- **Real-time**: the page's existing 5s poll during `generating`. The alert's contents come from one record, so kind, terms and paragraph change together (AC 8.1). Frontend must not cache terms separately from the claim.
- **Destructive confirmations**: none. The alert has no actions.

### Style decisions

**Per DESIGN.md.** No new tokens, components or colours. The pill uses `--border` and `--foreground`; the quote uses `border-primary/30` as `profile-sections.tsx` already does; the alert keeps the `destructive` variant of `shared/ui/alert.tsx`.

### Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Term pill | A 40+ character term with no spaces (a URL fragment, "1,500,000") | n/a | n/a | n/a | `max-width:100%`, `overflow-wrap:anywhere` inside the pill. At 375px the pill may wrap to two lines; it never overflows the alert |
| Term list | Multi-word terms ("June 2021") | 0 located terms → list and label not rendered (AC 1.4) | The cap (≥10) shown, wrapped across rows, plus the overflow line. `no_fact` will often hit the cap because every content word is unsupported | Terms `null` or absent → treated as 0 | Order as returned (first appearance). No client-side sorting, de-duplication or case change; show exactly what the API sends |
| Term list, repeated term | — | — | "remote" ×3 in the paragraph | — | Shown once (backend de-duplicates, AC 1.3). Frontend does not re-count occurrences |
| Overflow line | — | Not truncated → not rendered | Total in the hundreds | Total missing but truncated → `overflow.uncounted` | Never inside the `<ul>`; it is a sibling line, so the list's item count equals the visible pills |
| Reason message | `{company}`/`{role}` very long | — | — | Company or role null → `reason.namesTargetUnnamed`. Kind unknown → `reason.fallback` | Wraps; `overflow-wrap:anywhere` on the description |
| Claim quote | 200-word paragraph | `null` → label and quote not rendered (AC 6.2) | — | — | Full text, no clamp, 72ch cap, `whitespace-pre-line`. Plain text only (AC 8.6): React text node, never HTML or Markdown |
| Kind/term mismatch | — | — | — | Terms sent with `contact_detail`, `names_target`, `unknown_fact` or no kind | List not rendered; kind decides |

### Accessibility requirements

- **Reading order** (DOM equals visual): title → reason message → term label → term list → overflow line → claim label → quote. Then, outside the alert, "Generate again".
- **Term list semantics**: `<p id="blocked-terms-label">{label}</p>` followed by `<ul aria-labelledby="blocked-terms-label">` with one `<li>` per term. Use a per-instance id (`useId`). VoiceOver and NVDA announce "{label}, list, N items" and then each term as text. Do not add `list-style:none` without keeping list semantics (Safari drops list semantics on `list-style:none` unless the element has `role="list"`; add `role="list"`).
- **Not colour alone (PRD AC 1.7)**: terms are identified by a visible text label, list structure, and their own position apart from the paragraph. The pill ring is decoration; with it removed (forced colours, user stylesheets) the label and list still identify the terms. The pill uses no status colour at all.
- **Contrast**: title, reason, labels and the overflow line use `--destructive-text` on `--card`, ≥4.5:1 (DESIGN.md Colour). Terms and the quote use `--foreground` on `--card`, which is higher. The pill ring (`--border`) and the quote rule are non-text decoration and carry no meaning on their own, so the 3:1 non-text rule does not bind them. Verify in light, dark and `prefers-contrast: more`.
- **Live region**: the `Alert` primitive sets `role="alert"`. It is kept, so the alert is announced when it mounts after the poll flips the state, as today. Because the quote is now longer content inside that region, see Open design questions 1.
- **Keyboard**: nothing inside the alert is focusable. Tab moves from the header to "Generate again". Pills must not get `tabindex`, `role="button"` or a pointer cursor.
- **Focus management**: unchanged. No focus moves to the alert.
- **Text resize and reflow**: at 200% zoom and at 320 CSS px wide, the pills and quote wrap without horizontal scrolling (WCAG 1.4.10).
- **Language**: terms and the quote are in the document's language. No `lang` override.

### Responsive behavior

No breakpoint, grid or page-layout change. Within the alert:

| Width | Behaviour |
|---|---|
| 375px (base, gutter 16px) | Alert full content width. Icon column 16px + 8px gap; text column about 287px. Pills wrap, gap 6px. Quote fills the text column. Each pill and quote line wraps with `overflow-wrap:anywhere`; no horizontal scroll. "Generate again" sits below the alert, as today. |
| 768px (md) | Same structure. The page title grows (existing). |
| 1280px (lg/xl, gutter 24px, content max 1120px) | Alert spans the content width, above the 7/5 column grid, as today. The reason message, term list and quote are each capped at `max-width:72ch` so lines stay readable in a wide alert. |

Coarse pointers: nothing in the alert is interactive, so no target sizing applies. "Generate again" keeps its existing 40 to 44px coarse-pointer height.

### Open design questions

1. **`role="alert"` with the full paragraph.** The existing primitive makes the whole alert, now including a long quote, an assertive live region announced on mount when the poll changes state. The default in this spec is to keep it (no regression, and the announcement is the block itself). Alternative for the product owner: keep `role="alert"` on the title and reason only, and render the term list and quote outside the live region. That needs a small variant of `DocumentBlockedAlert`, not a change to `shared/ui/alert.tsx`. Non-blocking.
2. **Claim line format.** This spec revises `Claim: "{claim}"` to a label plus a foreground-ink quote, which changes a visible EPIC-0001 format and the AC 8.8 Gherkin assertion. PRD AC 8.7 allows it ("kept or revised"). If the owner wants the old inline form, the term list still works above it. Non-blocking.
3. **Overflow count is a contract dependency.** The overflow slots need the total failing-term count, or at least a truncation flag, from the Architect's contract (PRD open question 3). With neither, the web cannot honour AC 1.6, so the Architect must expose one of them. `overflow.uncounted` covers the flag-only case.

### TL;DR for downstream agents

- Surface: the existing `C-DOC-3` alert on `/applications/:id` only. No new route, page, navigation, link or action. `C-DOC-7` badge unchanged. "Generate again" stays the one primary action, outside the alert.
- Term treatment: a separate, labelled, plain-text term list (`<ul aria-labelledby>` of neutral pills) between the reason and the paragraph. No inline marking: it would need exact offsets, client matching mis-marks `5` in `25%`, `<mark>` is not announced reliably, and 10 marks wreck the paragraph's readability.
- Anatomy: title + reason message always; term label + list only for `unsupported_terms`, `no_fact`, `number_order` with ≥1 term (kind decides, then count); overflow line only when truncated; claim label + full quote whenever a paragraph is stored, including the fallback.
- Slots: `application.blocked.title`, `.reason.{unsupportedTerms,numberOrder,noFact,contactDetail,namesTarget,namesTargetUnnamed,unknownFact,fallback}`, `.terms.label.{one,other}`, `.numbers.label.{one,other}`, `.terms.overflow.{one,other,uncounted}`, `.claim.label`. Reasons ≤25 words and never point at the list. Fallback names no cause.
- Open: `role="alert"` scope, claim-line revision sign-off, and the overflow total from the Architect's contract.
