# EPIC-0014 Outreach messages: design spec (r2)

## Changes in r2

A small correction pass after the Designer review (`design-review.md`) and the implementation notes. Four decisions changed, plus the column width the review measured. Nothing else changed: placement, tabs, name guard, states, slots, accessibility model and responsive rules stand as in r1.

| Where | r1 | r2 |
|---|---|---|
| The quote's start rule (section 3 "The quoted sentence", section 10, section 12 Contrast) | 2px rule in `border-border`, measured at 1.18:1 in light and 1.27:1 in dark | 2px rule in `border-muted-foreground`, about 7 to 8:1 against the notice. Same shape, same forced-colours behaviour |
| `C-OM-26` budget (section 7) | 30 words, and the full blocked notice "at most 46 words" | 36 words: 34 words and 175 characters as written, with "A new run can differ." restored by the copy deck. The full blocked notice is at most 52 words |
| Section live region (sections 4, 12) | One sr-only `role=status`, `aria-live=polite`, always mounted | Always mounted with `aria-live=polite` and `aria-atomic`, but `role=status` only while it holds a message. Recorded as the decision in section 12 |
| Right column width (sections 1, 2, 3, 13, TL;DR) | About 405px at 1280px, roughly 55 characters a line | About 342px at 1280px, measured in the Designer review, with the text block about 44 characters a line |

**Why the quote rule changed.** The review measured `border-border` at 1.18:1 in light and 1.27:1 in dark: a rule the eye reads as a faint grey line, against `DESIGN.md`'s "thin cobalt-tinted rule" for quotes. The implementation uses `border-muted-foreground`, which measures about 7 to 8:1. The label still carries the meaning; the rule is now visible as well as present.

**Why `C-OM-26` grew.** `CURRENT.md` ("Decisions after the copy deck") allowed 36 words so "A new run can differ." stays: the reassurance is the point of the notice. The copy deck holds the 34-word, 175-character form, so r2 states the budget the deck uses rather than a 30-word figure the deck would read as breaking.

**Why the live region takes `role=status` only while it holds a message.** This is the decision, not an accident of implementation. The region stays mounted with `aria-live="polite"` and `aria-atomic`, so every event is still announced, including two identical messages in a row (cleared, then set). It takes `role="status"` only while it holds a message, because the page's existing generating line is already a `role=status` and an always-present third empty one broke page-level role queries. This ratifies the implementation note raised as G9 in the Designer review.

**Not re-derived.** The quote's 1280px line counts and heights (section 3's bound table, section 11's worst-case row, section 13's 1280px row) are still r1's, computed against the 405px estimate. They are marked where they appear and are for QA to re-measure at the review's 342px. No other figure, rule or slot changed.

## Changes in r1

Cause: the owner closed designer gap G1 (`design-spec.md` section 14) and the PM revised the PRD (`prd.r1.md`). A run that ends `blocked` now shows the cause line **and** the first failed sentence, quoted verbatim as plain text, with Write again. This reverses v1's "cause line only". Everything not listed here is unchanged from v1: placement, tabs, name guard, accessibility model, responsive rules, feedback pattern and all other slots.

| Where | v1 | r1 |
|---|---|---|
| Journey D | Cause line only | Cause line, the quoted sentence under its label, then Write again |
| Blueprint (section 2) | Notice item has the cause line and `C-OM-30` | Notice item also holds the label `C-OM-53` and the quote, between the cause line and `C-OM-30`. New blocked wireframe |
| State matrix, Blocked row (section 3) | One row, "cause line only" | Two rows: Blocked with a stored sentence, Blocked with none (a Referral request or Introduction whose reply held no Ask). New row: a Run that drops sentences but still writes shows nothing |
| New: "The quoted sentence" (section 3) | None | How it is presented, its bound, and what it never does |
| Inventory (section 4) | Notice | Adds Quoted sentence; Notice gains the quote |
| Feedback matrix (section 5) | "Blocked or over budget: cause line only" | Blocked has its own row. Over budget stays cause line only. New row for a partly salvaged Run |
| Status map (section 6) | None | Adds a row for the quote |
| Copy slots (section 7) | 52 IDs. `C-OM-26` "must name no sentence" | **53 IDs.** New `C-OM-53` (the quote's label). `C-OM-26` rewritten as intent. `C-OM-30` placement stated. Announcement wording stated |
| What never appears (section 8) | "A dropped sentence, its terms or its reason" never shown | Split: the **first failed sentence** is shown (blocked only); everything else about a removal never is. New row for partly salvaged Runs |
| Worst-case data (section 11) | Notice row | Adds a Quoted sentence row |
| Accessibility (section 12) | Notice, live region | Quote role and name, reading order, announcement, focus, contrast, forced colours |
| Responsive (section 13) | None for the quote | One row |
| Section 14 | 12 gaps tagged `BLOCKER[designer]` | **Resolved decisions.** G1 to G12 closed with their decision and source. G13 and G14 added and closed. No `BLOCKER[designer]` remains |
| TL;DR | 12 bullets | 12 bullets, changed ones marked |

**Slot numbering, deliberate.** The PM's r1 draft names the quote's label `C-OM-39`. This deck already uses `C-OM-39` for the character count (`outreach.meta.count`), and the Copywriter, Architect and Gherkin writer have it from v1. I did **not** renumber the deck. The label is allocated as **`C-OM-53`**. Wherever `prd.r1.md` says `C-OM-39` in its role as the quote's label (section 11 table, AC 8 table, Handoffs), read `C-OM-53`. `C-OM-39` keeps meaning the count. The orchestrator should carry that mapping into the Copywriter and Gherkin prompts, or amend the PRD in a later round.

**Not decided by me (storage).** The cap and cut rule for the stored sentence are the Architect's (PRD starting point: 750 characters, cut at the last whole word, visible ellipsis). This spec only states what the page does with whatever arrives.

Inputs: `prd.r1.md`, `design-spec.md` (v1), `CURRENT.md` (Orchestrator decisions table), `architecture.md` (for G4, G5 and G7 only), `.agents/skills/designer.md`, `DESIGN.md`, `CONTEXT.md`, `apps/web/src/pages/application-detail/ui/application-detail-page.tsx`, `apps/web/src/components/application-record/` (`documents-viewer.tsx`, `submission-evidence.tsx`, `document-blocked-alert.tsx`), `apps/web/src/entities/application/model/copy.ts`, `apps/web/src/components/stack-search-links/ui/search-group-parts.tsx` (the existing Copy pattern), `apps/web/src/components/app-shell/ui/automation-banner.tsx`, `apps/web/src/shared/ui/{section,alert,toast}.tsx`, EPIC-0009 `design-spec.md` (house format), the Mobbin searches cited in References.

Scope: one new section on the existing Application detail page (`/applications/:applicationId`). **No new route, page, navigation item, dialog, list column or badge** (PRD AC 1.3). The page shell, header, breakpoints and 7/5 grid are unchanged. The Documents page, Applications board and Home are untouched.

Copy IDs follow the PRD: `C-OM-14` and `C-OM-20` to `C-OM-38` are fixed by PRD section 11 and keep their meaning. This spec fills `C-OM-1` to `C-OM-13`, `C-OM-15` to `C-OM-19` and adds `C-OM-39` to `C-OM-53`. (r1) `C-OM-53` carries the meaning the PRD drafted as `C-OM-39`.

## UX flows

**Prerequisite.** Signed in as the Candidate. The Application has details (not the minimal record view). Any Application state, manual or automatic (AC 1.2, 9.1). Nothing here needs documents to exist.

**Journey A: first Referral request (happy path).**
1. The Candidate opens the Application. The Outreach section is in the right column at 1280px, after Documents in the single column on a phone.
2. The first kind, Referral request, is selected and shows its purpose line, an empty Reader name field and "nothing written yet" with Write.
3. Optional: the Candidate types the employee's first name and presses Save name. Pressing Write with a typed, valid, unsaved name saves it first (AC 5.6).
4. Write: the button reads "Writing…" and cannot be pressed again, the writing line appears, the tab shows a spinner. The Candidate may switch kind or leave the page; the Run continues.
5. The text arrives whole, only after every check has passed. A screen reader hears "{Kind} written". Under the text: count, "Profile version {n}", written date, and the line that Eve adds no links or sign-off.
6. The Candidate reads it, presses Copy ("Copied" for 2 seconds, announced), pastes into LinkedIn, adds a link and signs off themselves.

**Journey B: Application note for a Manual Application.** Select Application note, leave the name blank, Write. The text has no greeting line (AC 3). The Candidate checks the count against the form field's own limit, then Copy, or Open in email for an email application.

**Journey C: most common failure (a Run fails, an earlier text exists).** Write again. The earlier text stays visible and copyable throughout. The Run ends `provider_error`: a static notice shows the cause line and "Your earlier {kind} is unchanged". The Candidate presses Write again, or copies the earlier text.

**Journey D: blocked (changed in r1).** The Run ends `blocked`: nothing could be backed by a fact.
1. The writing line and spinner end. A polite announcement speaks the cause line (and `C-OM-30` when an earlier text exists). Focus and scroll do not move. The quote is not spoken (section 12).
2. The notice shows, in this order: the cause line `C-OM-26`; the label `C-OM-53`; the first failed sentence, verbatim, as plain text; `C-OM-30` when an earlier text exists. Write again sits below the notice.
3. The Candidate reads the sentence and decides. If it is true of them, they add the fact to their Career Profile (the cause line says so, in the Copywriter's words). If it is not, nothing needs changing. Either way they press Write again. A new Run can differ, and it never receives the quoted sentence (AC 2.2).
4. If no sentence failed (a Referral request or Introduction whose reply held no Ask at all), the notice is the cause line alone and there is no label and no quote (AC 7.10).
5. The earlier text, if any, stays visible and copyable throughout. The notice and its quote persist over reload and end when the next Run starts or succeeds (AC 7.4, 7.10).
6. A Run that dropped some sentences but still wrote a text is **not** this journey: it ends in Ready with nothing about the dropped sentences shown (AC 2.11).

**Journey E: paused.** The existing banner is already on the page. The block shows its own line (C-OM-31 or C-OM-32), Write is unavailable, and Copy and Open in email keep working for an existing text (AC 6.7).

**Journey F: details deleted while the page is open.** The next request returns not-found, the page switches to the minimal record view, the Outreach section is gone, and focus moves to the page title. A stored quote goes with the details (AC 12.1).

## References

Mobbin MCP was available. The six screens named in the brief could not be opened as images from here (Mobbin's page text gives captions only), so those rows rest on the brief's descriptions. Where Mobbin's caption differs from the brief, the row says so. The last five rows are screens I did view in Mobbin searches for this spec. No new reference was needed for r1: the quote follows the EPIC-0009 blocked-claim pattern already on this page.

| Surface | Reference | Adopt | Reject |
|---|---|---|---|
| Kind picker | [Front, template field and picker](https://mobbin.com/screens/2b35ad59-25fb-4ed2-ba89-5f28f16c42c5) (Mobbin's caption is "Create message template modal with the access dropdown open"; the brief describes a compose modal with a "Type to insert a message template" field. I used the brief's description) | The picker sits above the text and changes only the text below it, never the page | Free-text template search (Eve has three fixed kinds), and inserting a template into a draft |
| Kind picker and text | [folk, Templates dropdown and "Save as template"](https://mobbin.com/screens/88ed83f7-bd0c-4e1c-ada6-239531e6ec33) (caption on Mobbin: "Empty State Screen") | Picker in the header zone, the text area dominant below it | "Save as template" and any saved variant (v1 has no editing; one text per kind per Application). The rich-text toolbar |
| Composer density | [Attio, compact compose with "Use template"](https://mobbin.com/screens/29e17829-a603-43c7-9c77-61132580dfd4) (generic caption on Mobbin) | Few controls above the text, one row of actions | To, Cc, Bcc and Subject fields, and Send. Eve knows no recipient and sends nothing |
| Reader name | [Calendly, bulk composer with merge fields](https://mobbin.com/screens/808df572-5875-4e33-9d05-da66a45cbe9c) (generic caption on Mobbin) | One personalised field, with its effect visible in the text | Per-recipient sending, bulk, and visible `{{token}}` placeholders (AC 3.2 forbids brackets; the greeting is composed, never a token) |
| Text as it will be pasted | [Slack, "Send a message" with a preview block](https://mobbin.com/screens/180a621a-7bea-459c-94da-6df1e243c18e) | The block shows exactly what Copy puts on the clipboard, nothing more | The dialog host and the channel picker. This is an inline section |
| Copy near the text | [Fiverr, quick-response picker in a thread](https://mobbin.com/screens/58f39697-8b24-47d1-bcd6-ef98b3a38b47) | A prepared reply one action from use, beside where the person works | The popover list and the thread. No list of replies, no thread |
| Rewrite | [Square, AI-written announcement with Regenerate and Insert](https://mobbin.com/screens/4b0e8cdc-3203-4446-ad26-3931a11beca8) | Generated text in a contained block, Regenerate secondary, "AI-generated, check it" caution beside it | Length and Tone selectors (non-goal: no length choices). "Insert" as the primary action |
| Rewrite | [Buffer, AI Assistant with Retry and Insert](https://mobbin.com/screens/ff1e037e-1a9f-4bd3-8264-45189fe6ec0e) | Retry as a quiet action next to the result | Rephrase, Shorten, More formal chips (editing is out of v1) |
| Copy confirmation | [Cursor, key dialog with "Copied!"](https://mobbin.com/screens/677f7095-c550-48bf-8bb6-d81d8fe98898) and [Ferndesk, "Copied to clipboard"](https://mobbin.com/screens/ebe079c2-7b78-47f8-9cb0-877693af69f5) | The confirmation lives in the button itself | The extra toast. A toast would double the announcement and appear top right, far from the control |
| Character count | [Xero, "477 characters left"](https://mobbin.com/screens/51bfdde9-9d94-4fb3-b832-c6cb8433971c), [Whop, "0 / 255"](https://mobbin.com/screens/5ab1eeb1-2e28-4591-8447-93521f841140), [Mercor, "171/200" on a candidate vouch](https://mobbin.com/screens/fbc8e145-242e-40d5-a4da-960dbd7912f9) | A plain numeric count under the text, never colour alone | "Left" countdown framing (the text cannot be edited), and Mercor's "Good" quality word (Eve does not grade its own text) |

## 1. Placement and hierarchy

### Current page order (from `application-detail-page.tsx`)

1. Breadcrumb, header (title, status badge, dates, `dl`, status line).
2. Manual-only notice, pasted warning, override notice.
3. **Submission** evidence card (only once there is something to show).
4. Blocked alert, failure alert or "Generate documents"; writing line; "No documents yet"; Documents anchor nav.
5. 7/5 grid at xl. Left: **Documents** (tabs and a 70vh PDF preview), Answers used (automatic Applications only). Right: Eligibility, Match, Outcomes. Below xl it is one column in that DOM order.

### Decision

Outreach is the **first section of the right column** at xl, and in the single column below xl it follows Documents and Answers used and precedes Eligibility. Nothing existing moves or changes. Eligibility, Match and Outcomes each shift down by one section.

| Order | xl (1280px) | Below xl (375px, 768px) |
|---|---|---|
| 1 | Header, notices | Header, notices |
| 2 | Submission evidence (unchanged, above the grid) | Submission evidence |
| 3 | Blocked, failure or Generate (unchanged, above the grid) | Blocked, failure or Generate |
| 4 | Left: Documents, Answers used. Right: **Outreach**, Eligibility, Match, Outcomes | Documents, Answers used, **Outreach**, Eligibility, Match, Outcomes |

### Why here

1. **It is an action surface, not evidence.** Eligibility and Match explain why the posting qualifies and are read while deciding. Outreach is used after that, when the Candidate wants a person behind the Application. Actions sit ahead of evidence in the right column.
2. **Visible without scrolling at 1280px.** The Documents preview is 70vh tall, so anything below it in the left column starts beyond the first screen. The right column's first section is level with the Documents heading, so the Outreach heading and tabs are on the first screen.
3. **A readable measure.** The right column is about 342px of text width at 1280px, as measured in the Designer review (r1 estimated about 405px), with the text block about 44 characters a line. That sits just under the 45 to 75 character range this section aims at for 600 to 800 character texts, so the measure reads tight rather than long. The 7-column left column would run near 90 characters unless capped.
4. **It never competes with Submission or Documents.** Submission evidence and the status line stay above the grid. Outreach never repeats a submission state (AC 3, "Application status"). The Documents alerts and the Generate button stay above the grid and are not touched by a Run (AC 9.2). When Documents and Outreach both fail for the same cause (for example Anthropic not approved), both notices show: each is about a different thing. (r1) The same holds when Documents are blocked and Outreach is blocked: the Documents alert quotes a document line, the Outreach notice quotes an outreach sentence, and neither refers to the other.
5. **Not in a modal or a drawer.** The Candidate re-reads the text and compares it with the posting on the same page. An overlay would hide both.

### When the page is long

| Case | Behaviour |
|---|---|
| 1280px, automatic Application | Outreach heading, description, tabs and the Reader name field are on the first screen. The text and Copy are about one screen down at worst, and Copy sits above the text (see the blueprint), so it is never below an 800 character text |
| 1280px, manual-only Application | Same. The Answers used card is absent (existing rule), so the left column is shorter |
| 375px | The section is reached after the header, Documents (70vh preview) and, for automatic Applications, the Answers table: about two to three screens of scroll. The kind tabs keep the section to one panel (about 600 to 700px) instead of three stacked panels (about 1,800px), which is the main reason for tabs. See G10. (r1) A blocked panel with a long quote is taller by up to about 400px (section 3, "The quoted sentence"); it is still one panel |
| Tab switch | The section height changes by the difference between two panels only. Scroll position is not moved |
| A Run finishes in a tab the Candidate cannot see | The tab's status icon changes and a polite announcement is made (section 7). Focus and scroll do not move |

## 2. Screen blueprint: the Outreach section

- **Goal**: get a short, truthful text for one person and copy it.
- **Primary action**: Copy (when a Ready text exists) or Write (when none does). Both are **outline** buttons: `DESIGN.md` allows one filled button per view, and the page's primary is Generate documents.
- **Reading order** (DOM equals visual order):
  1. Heading `C-OM-1` (h2, names the `region`).
  2. Description `C-OM-2`.
  3. Kind tablist (named `C-OM-52`): `C-OM-4.label`, `C-OM-5.label`, `C-OM-6.label`, with optional status icon plus sr-only `C-OM-18` or `C-OM-19`.
  4. Selected panel (named `C-OM-4.name` etc.):
     1. Purpose line `C-OM-4.purpose` etc.
     2. Reader name form: label `C-OM-7`, input, Save name `C-OM-9` (pending `C-OM-10`), hint `C-OM-8`, unsaved hint `C-OM-47`, field error `C-OM-37` or `C-OM-48`.
     3. Use row (only when a Ready text exists): Copy `C-OM-41` (Copied `C-OM-42`), Open in email `C-OM-43`, link-too-long line `C-OM-36`, copy-failed line `C-OM-34`.
     4. Writing line `C-OM-14` (only while a Run is in flight).
     5. The text block (read-only, `C-OM-50`) or the empty fill `C-OM-17`.
     6. Meta line (only with text): `C-OM-39`, "Profile version {n}" (existing string), `C-OM-40`.
     7. Link note `C-OM-3` (only with text), stale line `C-OM-33` (only when stale).
     8. Notice: `C-OM-20` to `C-OM-29` with `C-OM-30`, or the pause note `C-OM-31` or `C-OM-32`. (r1) For `blocked` with a stored sentence the notice is, in order: cause line `C-OM-26`, label `C-OM-53`, the quote, then `C-OM-30` if an earlier text exists.
     9. Write row: Write `C-OM-13` or Write again `C-OM-15`, or `C-OM-16` while a Run is in flight.
  5. Section live region (sr-only, no slot of its own; it speaks `C-OM-11`, `C-OM-12`, `C-OM-35`, `C-OM-49` and the cause lines, never the quote).
- **Disclosure**: none. The text is never clamped or collapsed. Nothing is hidden behind a toggle. (r1) The quote is not clamped or collapsed either. The only hidden things are the two inactive kinds.
- **Why Copy sits above the text and Write again below it.** "Use this" belongs where the text starts, so it is reachable even when an 800 character text runs below the fold. "Redo this" sits at the bottom, away from the Copy target, which prevents an accidental rewrite and keeps it next to the notice that explains the last Run (the notice is the DOM sibling just before it). (r1) The quote sits inside that notice, so the sentence the Candidate has just read is directly above the action that starts the next Run.

### Wireframe, 375px: Ready (Referral request)

```
┌ gutter 16 ──────────────────────────────────┐
│ Outreach                              C-OM-1│
│ Short texts for people… Eve sends     C-OM-2│
│ nothing.                                    │
│─────────────────────────────────────────────│
│  Referral    Introduction   Application     │  tablist, 3 equal cells,
│  request     ───────────    note            │  labels may wrap to 2 lines
│ ━━━━━━━━━                                   │  selected = line indicator
│ {C-OM-4.purpose}                            │
│                                             │
│ Reader name                          C-OM-7 │
│ [ Amara______________ ] [ Save name ]       │
│ Optional. Eve never fills this.      C-OM-8 │
│                                             │
│ [⧉ Copy] [✉ Open in email]                  │  outline, 8px gap
│ ┌─────────────────────────────────────────┐ │
│ │ Hi Amara,                               │ │  read-only text, soft fill,
│ │                                         │ │  Geist 14/1.5, no sign-off
│ │ {Statement. Statement. Ask sentence.}   │ │
│ └─────────────────────────────────────────┘ │
│ 412 of 600 characters · Profile version 3   │  meta, 13px muted
│ · Written 10 Nov 2026                       │
│ Eve adds no links or sign-off…       C-OM-3 │
│                                             │
│ [↻ Write again]                             │  ghost
└─────────────────────────────────────────────┘
```

### Wireframe, 375px: Blocked, with a stored sentence (new in r1)

An earlier text exists in the left drawing. With no earlier text (right), the use row, text, meta and link note are absent and the notice stands where the empty fill would be.

```
Blocked, earlier text exists         Blocked, nothing written before
┌─────────────────────────────────┐  ┌─────────────────────────────────┐
│ … name, Copy row, earlier text, │  │ {purpose}                       │
│ meta, C-OM-3 …                  │  │ Reader name  [____] [Save name] │
│ ┌ ⚠ ─────────────────────────┐  │  │ ┌ ⚠ ─────────────────────────┐ │
│ │ {C-OM-26 cause line, plain} │  │  │ │ {C-OM-26 cause line, plain} │ │
│ │                             │  │  │ │                             │ │
│ │ {C-OM-53 label}             │  │  │ │ {C-OM-53 label}             │ │  13px, 600, foreground
│ │ ▏{first failed sentence,    │  │  │ │ ▏{first failed sentence,    │ │  2px start rule, 12px
│ │ ▏verbatim, plain text,      │  │  │ │ ▏verbatim, plain text,      │ │  inset, Geist 14/1.5,
│ │ ▏wraps in full, up to ~19   │  │  │ │ ▏wraps in full}             │ │  no fill, no box
│ │ ▏lines at the cap}          │  │  │ │                             │ │
│ │                             │  │  │ └─────────────────────────────┘ │
│ │ {C-OM-30 Your earlier …}    │  │  │ [✎ Write]                       │
│ └─────────────────────────────┘  │  └─────────────────────────────────┘
│ [↻ Write again]                  │
└─────────────────────────────────┘
```

In the right drawing the button reads Write (`C-OM-13`), because no Ready text exists. The PRD says "Write again" for the action; the button's label follows the existing rule: Write until a Ready text exists, then Write again (`C-OM-15`). The action is the same.

### Wireframe, 375px: other states of the same panel

```
Not written                       Writing, earlier text exists
┌──────────────────────────┐      ┌──────────────────────────────┐
│ {purpose}                │      │ {purpose}                    │
│ Reader name              │      │ Reader name  [____] [Save]   │
│ [__________] [Save name] │      │ [⧉ Copy] [✉ Open in email]   │  still usable
│ Optional. Eve never…     │      │ ◌ Writing your referral      │  C-OM-14, role=status
│ ┌──────────────────────┐ │      │   request. Usually under…    │
│ │ ○ Nothing written yet│ │      │ ┌──────────────────────────┐ │
│ └──────────────────────┘ │      │ │ Hi Amara, …earlier text… │ │  not dimmed
│ [✎ Write]                │      │ └──────────────────────────┘ │
└──────────────────────────┘      │ 412 of 600 · v3 · 9 Nov 2026 │  earlier date shows
                                  │ [◌ Writing…]  (aria-disabled)│
                                  └──────────────────────────────┘

Ready with a failure notice        Paused (global), earlier text exists
(provider error, as an example)
┌──────────────────────────┐      ┌──────────────────────────────┐
│ … name, Copy row, text,  │      │ … name, Copy row, text, meta │
│ meta, C-OM-3 …           │      │ ┌ ⏸ Eve is paused, so the … ┐│  C-OM-31, role=status,
│ ┌ ⚠ {C-OM-22 cause line} ┐│      │ └───────────────────────────┘│  not an alert, not stored
│ │ {C-OM-30}              ││      │ [↻ Write again] (aria-disabled)│
│ └────────────────────────┘│      └──────────────────────────────┘
│ [↻ Write again]          │
└──────────────────────────┘      Name edited, not saved
                                  ┌──────────────────────────────┐
                                  │ Reader name                  │
                                  │ [ Amar__ ] [ Save name ]     │  Save enabled
                                  │ ⓘ Name not saved yet. Save…  │  C-OM-47
                                  │ [⧉ Copy] [✉ Open…] aria-disabled
                                  └──────────────────────────────┘
```

### Wireframe, 1280px (xl): section in the right column

The panel is the same as at 375px, in a column about 342px wide at 1280px (`xl:col-span-5`, `pl-8`), measured in the Designer review (r1 estimated about 405px). The hairline above the next section (Eligibility) is the Section's own `border-t`. Below xl the section spans the content width, with the tab list, text block and name field capped at 72ch so lines stay readable. (r1) A blocked notice and its quote are capped at the same 72ch below xl.

```
┌ max 1120 ───────────────────────────────────────────────────────────────────────────┐
│ …header, Submission evidence, alerts (unchanged)…                                   │
│ ┌ col-span-7 ───────────────────────────────┐ │ ┌ col-span-5 ─────────────────────┐   │
│ │ Documents        [Resume | Cover letter]  │ │ │ Outreach                        │   │
│ │ [Download PDF] [Download DOCX]            │ │ │ {C-OM-2 description}            │   │
│ │ ┌───────────────────────────────────────┐ │ │ │ [Referral request][Intro…][Note]│   │
│ │ │              PDF preview 70vh         │ │ │ │ {purpose}   Reader name [  ][S] │   │
│ │ │                                       │ │ │ │ [Copy] [Open in email]          │   │
│ │ └───────────────────────────────────────┘ │ │ │ ┌─────────────────────────────┐ │   │
│ │───────────────────────────────────────────│ │ │ │ Hi Amara, …                 │ │   │
│ │ Answers used                              │ │ │ └─────────────────────────────┘ │   │
│ └───────────────────────────────────────────┘ │ │ 412 of 600 · v3 · 10 Nov 2026   │   │
│                                               │ │ [Write again]                   │   │
│                                               │ │─────────────────────────────────│   │
│                                               │ │ Eligibility, Match, Outcomes    │   │
└─────────────────────────────────────────────────────────────────────────────────────┘
```

## 3. The composer: exact states

Each state applies to one kind. Kinds are independent (AC 7.7). "Earlier text" is the Ready text from a previous Run.

| State | When (PRD) | What shows | Actions | Announced |
|---|---|---|---|---|
| **Loading** | Section data not yet loaded | Heading, description, one `Skeleton` (h-24, `aria-hidden`), as `OutcomesList` does. No tabs yet | None | Nothing. The page's existing skeleton behaviour applies |
| **Load error** | The outreach read fails the first time | Heading, then the existing `LoadErrorAlert` with "Try again". A failed background poll never replaces text or the writing line with this | Try again | The existing component's own announcement |
| **Empty** (Not written) | No Ready text, no Run | Purpose line, Reader name form, soft fill with `C-OM-17`, Write. No Copy, no Open in email (absent, not disabled) | Write, Save name | Nothing |
| **Generating, no earlier text** | Run in flight | Writing line `C-OM-14` (`LoaderCircle`, role=status) in place of the fill. Write reads `C-OM-16` and is `aria-disabled`. Tab shows the spinner | Reader name still editable and savable (AC 5.5) | `C-OM-14` (the line itself is the live region) |
| **Generating, earlier text** | Run in flight, Ready text exists | The writing line sits above the text. The text is not dimmed, not marked busy, not hidden. Its meta line keeps the earlier date and version, which says it is the earlier one. (r1) Any earlier notice, including a quote, clears when the Run starts (AC 7.4) | Copy, Open in email, Save name | `C-OM-14` |
| **Ready** | Ready text, last Run succeeded or none since | Use row, text, meta, `C-OM-3`, Write again | Copy, Open in email, Write again, Save name | On arrival: `C-OM-49` |
| **Ready, some sentences dropped** (new in r1) | A Run dropped one or more sentences but still wrote a text (AC 2.11) | Exactly the Ready state. No notice, no note, no count, no label, no quote. Any earlier cause and quote are cleared with the new text | As Ready | `C-OM-49` only |
| **Copied** | Copy succeeded | The Copy button shows `Check` and `C-OM-42` for 2 seconds (`COPIED_MS`), then reverts. A second press restarts the 2 seconds | As Ready | `C-OM-35`, once per press |
| **Copy refused** | Clipboard missing or refused | `C-OM-34` under the use row (`CircleAlert`, destructive text, role=alert). The text is selected and the textarea is focused so Ctrl or Cmd+C works. "Copied" is never shown | As Ready | `C-OM-34` |
| **Link too long** | The encoded `mailto:` is over the safe length | Open in email is **not rendered**. `C-OM-36` (`Info`, muted) sits beside Copy | Copy | Nothing (static text) |
| **Name unsaved** | The input differs from the saved name | `C-OM-47` under the field. Save name enabled. Copy and Open in email `aria-disabled`, described by `C-OM-47`. Write still works (saves the name first, see G4) | Save name, Write | Nothing on typing. No per-keystroke announcement |
| **Name refused** | Save refused (AC 5.2) | `C-OM-37` under the field (`CircleAlert`, destructive text, role=alert), `aria-invalid`, focus in the field. Nothing saved. Never a toast | Edit, Save name | `C-OM-37` |
| **Name save failed** | The request failed, not a validation refusal | `C-OM-48` under the field, same pattern | Save name again | `C-OM-48` |
| **Blocked, with a sentence** (changed in r1) | Run ended `blocked` and a first failed sentence is stored (AC 7.10) | Notice, in this order: cause line `C-OM-26`; label `C-OM-53`; the quote (see "The quoted sentence"); `C-OM-30` when an earlier text exists. The earlier text, if any, stays and stays copyable. Static notice, persists over reload, ends when the next Run starts or succeeds | Write again | The cause line, then `C-OM-30` if a text exists, via the live region. **Not the quote** |
| **Blocked, no sentence** (new in r1) | Run ended `blocked` and no sentence failed: a Referral request or Introduction whose reply held no Ask (AC 7.10) | Notice with `C-OM-26` alone. No label, no quote, no empty block. `C-OM-30` appended when an earlier text exists | Write again | The cause line, then `C-OM-30` if a text exists |
| **Failed** | `provider_error`, `timed_out`, `invalid_output`, `interrupted`, other or unknown | Notice `C-OM-22`, `C-OM-23`, `C-OM-24`, `C-OM-28`, `C-OM-29`. An unknown string from the api shows `C-OM-29` (AC 11.3). A failure to start the request at all (offline) shows `C-OM-29` inline and is not stored. (r1) A sentence in the response is ignored unless the cause is `blocked`, including for an unknown cause | Write again | Cause line |
| **Over budget** | `over_budget` | Notice `C-OM-27` with `{max}` = 600, 800 or 500 for the kind. No sentence, ever: a sentence removed for length is not a failed sentence (AC 4.4) | Write again | Cause line |
| **Anthropic not approved or key missing** | `not_approved`, `not_configured` | `C-OM-20` with link "Review and approve" (`/privacy#ai-provider`), or `C-OM-21` with no link | Write again, link | Cause line |
| **Profile not approved** | `no_career_profile` | `C-OM-25` with link "Go to Career Profile" (`/profile`) | Write again, link | Cause line |
| **Paused (global)** | Automation state says paused, or the api reports it | Pause note `C-OM-31` (`CirclePause`, muted warning tone, role=status). Not stored, never listed as a failure, stores no sentence. Write `aria-disabled` | Copy, Open in email, Save name | `C-OM-31` |
| **Paused (cost)** | Cost pause, or the estimate would cross the ceiling | Pause note `C-OM-32` (`CircleDollarSign`) with a link to `/pause-and-cost#cost` | As above | `C-OM-32` |
| **Stale** | A newer approved Career Profile version exists | `C-OM-33` under the meta line (`Info`), naming both versions. Text stays copyable | As Ready | Nothing (static) |
| **Conflict** | A second request while one Run is in flight (second tab, double press) | The writing state. No error text (`C-OM-38` is intentionally silent) | As Generating | `C-OM-14` |
| **Details deleted** | `detailsDeletedAt` set or not-found | The Outreach section does not render at all: no heading, no placeholder, no string. The minimal record view applies. If the Candidate was inside the section, focus moves to the page title | None | The existing minimal record text |

Notices clear when the next Run starts (AC 7.4). A new notice never stacks on another: one notice per kind, the latest. (r1) The quote belongs to its notice: it appears, persists and clears with it, and never outlives the cause.

### The quoted sentence (new in r1)

The quote is part of the Blocked notice, nowhere else. It shows the first failed sentence the page received for that kind, exactly as received.

**Presentation**

| Rule | Decision |
|---|---|
| Where | Inside the notice, after the cause line and the label, before `C-OM-30`. Not in the text block, not in the use row, not beside Copy |
| Label | `C-OM-53`, on its own line above the quote, Geist 13 at weight 600 in `--foreground`. It says what the sentence is, so the sentence is never mistaken for Eve's text |
| Form | Plain text node in a `<blockquote>` with a 2px start rule (`border-muted-foreground`, about 7 to 8:1 against the notice; r1's `border-border` measured 1.18:1 in light and 1.27:1 in dark, a rule the eye reads as a faint grey line) and 12px inset. No fill, no box, no soft background, no `textarea`: none of the Ready text block's cues, so the quote does not look like something to copy. Geist 14/1.5 in `--foreground`, not in the warning tone: it is content, and the cause line carries the warning |
| Quotation marks | None added. Marks drawn by code would blur where the sentence ends when the sentence has quotation marks of its own (PRD test). The rule and the label mark it as a quote. The sentence's own punctuation, including a trailing ellipsis from the Architect's cut, is shown as stored |
| Verbatim | The string is rendered as received. No rewriting, correction, shortening, paraphrase, highlighting, bolding or linking of any word. Line breaks and runs of spaces are kept (`white-space: pre-wrap`) |
| Plain text | Rendered as a text node, never `dangerouslySetInnerHTML`, never Markdown. Angle brackets, ampersands, quotation marks and non-Latin script appear as typed (`dir="auto"`) |
| No link | A URL, email address or phone number in the sentence stays inert text. No `<a>`, no `mailto:`, no `tel:`, no click handler, no auto-linking library. Frontend checks at 375px on iOS Safari that data detectors do not turn it into a link and, if the shell does not already prevent that, opts the block out |
| No action | No Copy button, no Open in email, no "use this", no "add to Career Profile" shortcut, no per-sentence dismiss. Native text selection still works; Eve adds no control for it (AC 11.4) |
| Colour | Meaning never rests on colour: the label says what it is and the rule is a shape |

**Bound.** The page applies no limit of its own and never cuts the sentence a second time. Any cut was made once, at storage, by the Architect's rule (PRD: a cap, the last whole word that fits, a visible ellipsis, no mid-word cut). The layout is designed and checked for the largest sentence that rule can produce, taken as **750 characters** (the PRD's starting point, the largest body budget):

| Width | Lines at 750 characters (Geist 14/1.5) | Height |
|---|---|---|
| 375px | about 19 (about 41 characters a line inside the notice) | about 400px |
| 1280px (342px column, measured in the review) | about 16 (about 48 characters a line; r1 computed this against its 405px estimate) | about 340px |

- **No clamp, no inner scroll, no "Show more".** A disclosure would hide the part of the sentence the Candidate came to read, and the block is short enough to read in full. A line limit would clip mid-word.
- **Very long words and unbroken strings.** `overflow-wrap: anywhere`, so a 200 character token wraps to the next line instead of widening the page. This is wrapping, not truncation: every character is still on screen.
- **If the cap changes or a longer string arrives.** The block grows with content. The design does not rely on 750, and the web imports the cap from the contract rather than copying it. If the Architect raises it well above 750, QA re-checks the 375px height and this row is revisited.
- **Zoom and text spacing.** No fixed heights. At 200% zoom and with increased text spacing the block reflows to one column at 320 CSS px.
- **(r2) The 1280px row's line count and height are r1's, computed against a 405px column.** The review measured the column at 342px, with the text block at about 44 characters a line, so QA re-checks the 1280px lines and height at that width. The design does not change: no clamp, no scroll, auto height.

**Reading order.** Cause line, label, quote, `C-OM-30`, Write again. The cause line says why nothing was kept. The label says what follows. The quote shows it. The cause line is written to be true on its own (the Copywriter must not point to "the sentence below" in `C-OM-26`), because the same line is the whole notice when no sentence failed.

### Name field rules

- One text input, label `C-OM-7`, hint `C-OM-8` always visible. **No placeholder**: Eve never suggests a name (AC 5.1), and an example name in a placeholder would be one.
- `autocomplete="off"` (it is a third party's name, not the Candidate's), `spellcheck="false"`, `autocapitalize="words"`, `dir="auto"` (right-to-left names are allowed). **No `maxlength`**: a longer paste is refused with `C-OM-37`, never silently cut (AC 5.2).
- The input and Save name are one `<form>`. Enter saves. Save name is enabled only when the value differs from the saved value; clearing the field and saving clears the name (AC 5.4).
- Validation runs on save, not per keystroke. The error clears as soon as the value changes.
- The name is held per kind. Switching kind keeps an unsaved name in its own panel; no panel unmounts its state.
- On save the greeting in the text changes at once with no model call and no spinner beyond the button's `C-OM-10`.

### Copy and Open in email rules

- Copy writes the stored Ready text string, not text read back from the page. Open in email is a plain `<a href="mailto:…">` styled as an outline button, with no `target`, no `rel`, and no script that opens a window or sets the location (AC 6.3).
- `mailto:` has **no recipient, no cc, no bcc**. Body is exactly the Ready text, line breaks encoded as CRLF, spaces as `%20`. Subject is built by code from `C-OM-44`, `C-OM-45` or `C-OM-46`.
- Subject rules: role and company exactly as on the Application; never shortened; 120 characters at most after filling; if the filled form would exceed 120, fall back one step (no role, then no company, then neither); no placeholder, bracket, emoji, hashtag, link or mention of Eve in the output; no "Re:" or "Fwd:" (they imply an existing thread, which AC 3 forbids); no claim that an Application was submitted.
- The subject is never shown on the page. Copy copies the body only (AC 6.1).
- Open in email gives no feedback from Eve: it cannot know whether a mail app opened. Copy sits first in the row as the fallback (PRD edge case "No email app installed").
- (r1) Neither Copy nor Open in email can reach the quoted sentence. Both read the stored Ready text only, and a blocked Run with no earlier text has no Ready text, so neither control is present.

## 4. Screen and component inventory

| Screen / component | Purpose | Key elements | Notes |
|---|---|---|---|
| Application detail page (host) | Existing | Header, Submission evidence, Documents, grid | Only change: one section added at the top of the right column |
| Outreach section | Hold the three kinds | `Section` (h2, region), description, tablist, panel, live region | Rendered only when details exist (AC 1.2). `Section` already gives the hairline rule |
| Kind tabs | Pick the kind | Three `role=tab`, status icon plus sr-only text | Same Tabs component and `line` variant as Documents. Fixed order (AC 1.1) |
| Kind panel | One kind's composer | Purpose, name form, use row, text, meta, notice, write row | Panels keep their local state (an unsaved name) when hidden |
| Reader name form | The one input | Label, input, Save name, hint, errors | See Name field rules |
| Text block | Show the Ready text | Read-only `textarea` (see Accessibility), soft fill, auto height | Equals the clipboard string. Never editable, never HTML |
| Empty fill | Not written | `SectionNote`, `C-OM-17` | Soft muted fill, never dashed (`DESIGN.md` rule 4) |
| Notice | Cause of the last Run | `Alert`, icon, one cause line, `C-OM-30`, optional link. (r1) For `blocked` with a stored sentence, also the label and the quote | Static (no live role); the live region speaks the cause line once |
| Quoted sentence (new in r1) | Show the first sentence that had no fact behind it | Label `C-OM-53`, `<blockquote>` with a start rule, plain text node | Inside the Blocked notice only. No controls. No fill. Not a text block |
| Pause note | Pause or cost pause | Icon, line, optional link | `role=status`, muted, not an alert. Icons match the shell banner |
| Use row | Copy and mailto | Copy, Open in email, `C-OM-36`, `C-OM-34` | Absent when no Ready text |
| Section live region | Announcements | sr-only, always mounted, `aria-live=polite`, atomic; `role=status` only while it holds a message (r2) | One per section, unmounted only with the section |
| Minimal record view | Existing | Unchanged | Outreach absent |

Copy slots in this inventory: 53 IDs (`C-OM-1` to `C-OM-53`), see section 7.

## 5. Feedback matrix

No toasts are used in this section. Every acknowledgement is already visible in the record or the control, so a toast would repeat it, open top right at 1280px away from the control, and add a second polite announcement. Field errors are never toasts (`DESIGN.md` rule 8).

| Event | What changes | Pattern, tone, weight, icon | Announced to assistive tech | Reversible or recovery | Slot |
|---|---|---|---|---|---|
| Section loads | Skeleton, then tabs | Skeleton, neutral | Nothing | n/a | none |
| Section load fails | Alert panel replaces the panel | Alert panel, existing component, "Try again" | The component's own | Try again | existing `LoadErrorAlert` |
| Switch kind | Another panel shows | Tab selection, none | Tab name and selected state (native) | Switch back; unsaved name kept | `C-OM-4` to `C-OM-6` |
| Type in the name field | Hint, Copy and Open in email become `aria-disabled` | Inline hint, info, plain, `Info` | The hint through `aria-describedby` on focus, not while typing | Revert the text, or Save | `C-OM-47` |
| Save name, valid | Greeting in the text changes, hint clears, Save returns to disabled | Visible text change, no badge | `C-OM-11` | Type the old name or clear it. No model call, no cost | `C-OM-11` |
| Clear name | Greeting reverts (Hello, or no greeting for a note) | As above | `C-OM-12` | Type it again | `C-OM-12` |
| Save name, refused | Nothing saved, error and focus in the field | Inline field error, destructive text, `CircleAlert`, strong | `C-OM-37` (role=alert) | Edit and save | `C-OM-37` |
| Save name, request failed | Nothing saved | Inline under the field, same look | `C-OM-48` | Save again | `C-OM-48` |
| Press Write | Button reads Writing…, writing line, tab spinner, the earlier notice (and any quote) clears | Status line, info, outline, `LoaderCircle` | `C-OM-14` | Nothing to undo. The Run cannot be cancelled by the Candidate in v1 | `C-OM-13`, `C-OM-14`, `C-OM-16` |
| Write with a conflicting Run | Writing state shows, no error | Same as above | `C-OM-14` | None needed | `C-OM-38` (silent) |
| Run succeeds | Text, meta and date replace the earlier ones in one step; stale line clears; notice and any quote clear | Content change, none | `C-OM-49` | **Not reversible**: no history, the earlier text is gone. It stayed visible and copyable until now (G8) | `C-OM-49` |
| Run succeeds after dropping sentences (new in r1) | Exactly as the row above. Nothing says anything was dropped | Content change, none | `C-OM-49` only | As above | `C-OM-49` |
| Run ends with a cause (20 to 25, 27 to 29) | Static notice appears, earlier text unchanged | Alert panel, warning icon `TriangleAlert`, persistent, recovery action | The cause line, plus `C-OM-30` if a text exists | Nothing was changed, so nothing to undo. Write again | `C-OM-20` to `C-OM-25`, `C-OM-27` to `C-OM-30` |
| Run ends blocked (changed in r1) | Static notice appears with the cause line, the label and the quote (none if no sentence failed). Earlier text unchanged | Alert panel, warning icon `TriangleAlert`, persistent, recovery action. The quote is plain text under its label, no icon of its own | The cause line, plus `C-OM-30` if a text exists. The quote is read in place, not announced (section 12) | Nothing was changed, so nothing to undo. Write again. A new run can differ | `C-OM-26`, `C-OM-53`, `C-OM-30` |
| Run ends over budget | Static notice, cause line only, no sentence | As the cause rows | Cause line, plus `C-OM-30` if a text exists | Write again | `C-OM-27` |
| Pause starts or is on | Pause note; Write `aria-disabled`; no failure stored | Status note, warning-muted, plain, `CirclePause` or `CircleDollarSign` | `C-OM-31`, `C-OM-32` | Resume in the shell banner, then Write | `C-OM-31`, `C-OM-32` |
| Press Copy, success | Button shows Check and "Copied" for 2 seconds | In-control state change, success only by icon and text (no green fill), `Check` | `C-OM-35` | The clipboard can be overwritten by any later copy. Nothing in Eve changes | `C-OM-41`, `C-OM-42`, `C-OM-35` |
| Press Copy, refused | Text selected, focus in the textarea, failure line | Inline alert line, destructive text, `CircleAlert` | `C-OM-34` | Copy by hand with Ctrl or Cmd+C | `C-OM-34` |
| Follow Open in email | The browser hands over to the mail app | None from Eve | Nothing from Eve | Close the mail app. Eve sent nothing | `C-OM-43` |
| Link too long | Open in email absent, line beside Copy | Static line, info, muted, `Info` | Nothing | Copy instead | `C-OM-36` |
| Newer profile version approved | Stale line under the meta | Static line, info, plain, `Info` | Nothing | Write again | `C-OM-33` |
| Details deleted while open | Section disappears, minimal record view, focus to the title | Page swap | The existing minimal-view text on the focused title | None. This is the Candidate's earlier deletion | existing |
| Copy, Save name or Write while the Application is busy for deletion | The api answers with its own conflict | Handled as `C-OM-29` inline | `C-OM-29` | Try again after the step finishes | `C-OM-29` |

## 6. Status map

Statuses here are lines and alerts, not header badges. A badge in this section would compete with the Application's own status badge in the header.

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Not written | plain | neutral | `Circle` (muted, inside the fill) | A normal first state, nothing to fix |
| Writing | outline | neutral (info) | `LoaderCircle`, `motion-safe:animate-spin` | In progress. Same icon the page uses for generating |
| Ready | none | none | none | The text itself is the status. A badge would repeat it |
| Ended without a text (20 to 29) | strong | warning | `TriangleAlert` | The Candidate asked for something and got nothing. Recovery exists. Not destructive: nothing was lost |
| Quoted sentence (new in r1) | none | none | none | It is evidence inside a notice that already carries the warning. A second icon or tone would double the alarm and could read as a status of the sentence. The label and the start rule set it apart |
| Paused, cost pause | plain | warning (muted) | `CirclePause`, `CircleDollarSign` | Not a failure; the shell banner already carries the weight |
| Stale | plain | info | `Info` | The text is usable. Plain neutral is right: it is a genuinely secondary fact |
| Copied | plain | success by icon and label only | `Check` | Two-second acknowledgement; no filled success surface |
| Tab: writing | outline | neutral | `LoaderCircle` | Lets the Candidate see a Run in a tab they are not on |
| Tab: needs a look | plain | warning | `TriangleAlert` | A notice waits in that kind. A blocked notice with a quote uses the same icon: the tab never hints at the quote |

Cobalt appears nowhere in this section except the focus ring (`DESIGN.md` World). No filled status colour is used.

## 7. Copy slots

Wording belongs to the Copywriter. Voice rules for the deck: Eve is the actor ("Eve couldn't…"), the Candidate is never the subject of a failure, plain nouns the Candidate already knows (Career Profile, facts, text), no "AI", "model", "validator" or internal codes, no apology, no alarm, no em dash. Placeholders: `{kind}` lower-case kind name from `C-OM-4` to `C-OM-6` (`.lower`), `{Kind}` sentence-case (`.label`), `{max}` 600, 800 or 500, `{n}` and `{m}` profile versions, `{application}` the existing `applicationName` output (for example "Frontend Engineer at Reddit"), `{name}` the Reader name the Candidate typed, `{date}` a WAT date.

**Budgets.** Headings 8 words or fewer. Single-line labels as stated. Body 25 words or fewer, except `C-OM-20` to `C-OM-32`: up to 30 words each, `C-OM-26` at up to 36 words (r2), and `C-OM-30` is a second sentence of up to 8 words. Reason: PRD section 11 wording is already near 30 words and matches the length of `C-DOC-20` to `C-DOC-29` that the Candidate reads today. Every slot that appears with a `{kind}` must read correctly for all three kinds. (r2) A full blocked notice is `C-OM-26` (36), `C-OM-53` (8), the sentence (not copy), `C-OM-30` (8): at most 52 words of copy plus the quote. (r1 said 30 and 46; see "Changes in r2".)

**Structural strings** (fixed by this spec, the Copywriter does not reword them): the button labels "Copy" and "Open in email"; the count pattern shape `{n} of {max} characters` (wording of the unit is the Copywriter's; the numbers use tabular figures); "Profile version {n}" (existing `applicationCopy.profileVersion`, reused, no new slot); the label-in-name rule for buttons (visible label first, then a comma and `{kind}` as sr-only text, as `DownloadButtons` does). (r1) Structural for the quote: it is never wrapped in marks by code, never abbreviated by code, and never part of any slot. The label slot holds the label only.

| ID and key | Component | Situation | Condition | Intent | Budget | PRD ID |
|---|---|---|---|---|---|---|
| `C-OM-1` `outreach.heading` | Section | Always | Details exist | Name what the section holds. Must match the PRD term "Outreach" unless the Copywriter has a clearer word the Candidate already uses | 3 words | AC 1.1 |
| `C-OM-2` `outreach.description` | Section | Always | Always | Say these are short texts for people, written from the approved Career Profile only, for the Candidate to send themselves, and that Eve sends nothing. This is the one-line trust statement | 25 words | Handoffs |
| `C-OM-3` `outreach.linkNote` | Panel | A Ready text is shown | Ready, stale or Ready with notice | The text has no links and no sign-off, and the Candidate adds their own before sending. One fact, one next step | 15 words | Handoffs |
| `C-OM-4` `outreach.referral.*` | Tab and panel | Kind: Referral request | Always | `.label` the kind name (tab text and `{Kind}`). `.lower` its lower-case form. `.purpose` who it is for (an employee of the company) and what it asks (to refer the Candidate), never mentioning pay or availability. `.name` the panel's accessible name with `{application}` | label 3 words, purpose 20 words | AC 1.4 |
| `C-OM-5` `outreach.introduction.*` | Tab and panel | Kind: Introduction | Always | Same fields. Purpose: a hiring manager or decision maker, what the Candidate brings, no claim about the company | label 3 words, purpose 20 words | AC 1.4 |
| `C-OM-6` `outreach.note.*` | Tab and panel | Kind: Application note | Always | Same fields. Purpose: a form field or the body of an email application. Must read the same for manual and automatic Applications (AC 9.1) | label 3 words, purpose 20 words | AC 1.4, 9.1 |
| `C-OM-7` `outreach.name.label` | Name form | Always | Always | Label for the name of the person the Candidate will send the text to. May avoid the PRD term "Reader" if a plainer word exists | 3 words | AC 5 |
| `C-OM-8` `outreach.name.hint` | Name form | Always visible | Always | It is optional, and Eve never fills it | 12 words | AC 5.1 |
| `C-OM-9` `outreach.name.save` | Button | Name form | Always | Save the name | 2 words | AC 5.4 |
| `C-OM-10` `outreach.name.saving` | Button | Save pending | Request in flight | Saving state of the same button | 2 words | none |
| `C-OM-11` `outreach.name.savedAnnounce` | Live region | Name saved | Saved, not empty | The name is saved and the greeting uses it | 8 words | AC 5.4 |
| `C-OM-12` `outreach.name.clearedAnnounce` | Live region | Name cleared | Saved empty | The name is cleared. Says nothing about which greeting results, so it is true for all three kinds | 6 words | AC 5.4 |
| `C-OM-13` `outreach.write` | Button | No Ready text | Not written | Write the text. Label only; the kind arrives as sr-only text | 1 word | AC 1.4 |
| `C-OM-14` `outreach.writing` | Status line | Run in flight | Any | Binding code. Eve is writing the {kind}; usually under a minute | 15 words | AC 7.5, section 11 |
| `C-OM-15` `outreach.writeAgain` | Button | A Ready text exists | Ready, with notice, stale | Write the text again, replacing it only if the new one passes | 2 words | AC 1.4 |
| `C-OM-16` `outreach.writingButton` | Button | Run in flight | Any | Busy state of the Write button | 2 words | AC 7.5 |
| `C-OM-17` `outreach.empty` | Empty fill | Not written | No text, no Run, no notice | Nothing has been written for this kind yet. The purpose line already says what it is for, so this does not repeat it | 6 words | section 8 |
| `C-OM-18` `outreach.tab.writing` | Tab (sr-only) | A Run is in flight for that kind | Any | Status suffix for the tab name | 3 words | AC 7.7 |
| `C-OM-19` `outreach.tab.notice` | Tab (sr-only) | A notice is waiting for that kind | Any notice or pause note | Status suffix for the tab name. Must not say "failed", since a pause is not a failure | 3 words | AC 7.7 |
| `C-OM-20` `outreach.cause.notApproved` | Notice | Run ended `not_approved` | Stored | Binding. Nothing was written because Anthropic isn't approved, and nothing was sent. Action link: "Review and approve" to `/privacy#ai-provider` | 30 words | AC 10.2 |
| `C-OM-21` `outreach.cause.notConfigured` | Notice | `not_configured` | Stored | Binding. The server's API key is missing; where to add it; nothing was sent. No link | 30 words | AC 10.2 |
| `C-OM-22` `outreach.cause.providerError` | Notice | `provider_error` | Stored | Binding. Anthropic didn't answer; try again in a few minutes | 30 words | AC 7.2 |
| `C-OM-23` `outreach.cause.timedOut` | Notice | `timed_out` | Stored | Binding. Anthropic took too long; try again in a few minutes | 30 words | AC 7.2 |
| `C-OM-24` `outreach.cause.invalidOutput` | Notice | `invalid_output` | Stored | Binding. The reply couldn't be turned into a message; nothing kept | 30 words | AC 7.2 |
| `C-OM-25` `outreach.cause.noProfile` | Notice | `no_career_profile` | Stored | Binding. No approved Career Profile yet. Action link: "Go to Career Profile" to `/profile` | 30 words | AC 10.2 |
| `C-OM-26` `outreach.cause.blocked` | Notice | `blocked` | Stored. Shown with or without a quote | Binding. (r1) None of it could be backed by facts in the approved Career Profile, so nothing was kept, copied or sent. Tells the Candidate what to do about a sentence that is true of them (add the fact to the Career Profile) and that a new run can differ. **It must be true when no sentence is shown**, so it does not say "below" or "the sentence shown", and it carries no rule name, fact id, failed term or per-sentence reason (AC 11.1). It never repeats or paraphrases the quote. The PRD's provisional "The first sentence that failed is shown below" is replaced by the label `C-OM-53`, which does that job only when a sentence exists. (r2) Its budget is 36 words, and the copy deck's approved string is 34 words and 175 characters, with "A new run can differ." kept | 36 words | AC 2.9, 11.1 |
| `C-OM-27` `outreach.cause.overBudget` | Notice | `over_budget` | Stored, `{max}` of the kind | Binding. It came out longer than `{max}` characters and Eve doesn't cut sentences short | 30 words | AC 4.4 |
| `C-OM-28` `outreach.cause.interrupted` | Notice | `interrupted` | Stored | Binding. The server restarted mid-write; nothing was lost | 30 words | AC 7.9 |
| `C-OM-29` `outreach.cause.other` | Notice | Any other or unknown cause, or a failed start of the request | Stored or not | Binding. The {kind} wasn't written; write it again. Must be true for every cause not listed | 15 words | AC 11.3 |
| `C-OM-30` `outreach.cause.earlierKept` | Notice (appended) | A Ready text exists | Any of 20 to 29 | Binding. The earlier {kind} is unchanged. (r1) For `blocked` with a quote it is the last line of the notice, after the quote, so the cause line and the label stay together | 8 words | AC 7.3 |
| `C-OM-31` `outreach.pause.global` | Pause note | Global pause | Not stored | Binding. Eve is paused, so the {kind} wasn't written; nothing was sent; how to resume. Must be true when the Resume control is absent (see G5) | 30 words | AC 10.3 |
| `C-OM-32` `outreach.pause.cost` | Pause note | Cost pause | Not stored | Binding. Paid automation is paused for the month's cost ceiling, so it wasn't written. Link label to `/pause-and-cost#cost` | 30 words | AC 10.4 |
| `C-OM-33` `outreach.stale` | Line | A newer approved version exists | Ready | Binding. Written from version `{n}`; approved version is now `{m}`; write again to use it | 25 words | AC 7.8 |
| `C-OM-34` `outreach.copyFailed` | Inline alert | Clipboard refused | Any | Binding. Couldn't copy; select the text and copy it yourself | 15 words | AC 6.2 |
| `C-OM-35` `outreach.copiedAnnounce` | Live region | Copy succeeded | Any | Binding. "{Kind} copied." | 4 words | AC 6.2 |
| `C-OM-36` `outreach.linkTooLong` | Line | `mailto:` over the safe length | Ready | Binding. Too long to open in an email app; copy it instead | 15 words | AC 6.4 |
| `C-OM-37` `outreach.name.refused` | Field error | Save refused | Any | Binding. What a name may contain and the 40 character limit | 20 words | AC 5.2 |
| `C-OM-38` `outreach.conflict` | none | Second request | Any | Binding code with **no string**: the writing state shows and no error appears | none | AC 7.6 |
| `C-OM-39` `outreach.meta.count` | Meta | A Ready text exists | Any | Character count against the kind's budget. Always shown as numbers, never coloured. **Unchanged: this is not the quote's label (see `C-OM-53`)** | 5 words | AC 1.4, 4.1 |
| `C-OM-40` `outreach.meta.written` | Meta | A Ready text exists | Any | The date the text was written, in WAT, in `<time>` | 3 words | AC 1.4 |
| `C-OM-41` `outreach.copy` | Button | A Ready text exists | Any | Structural: "Copy" | 1 word | AC 6.1 |
| `C-OM-42` `outreach.copied` | Button | 2 seconds after a copy | Copy succeeded | Confirmation state of the same button | 1 word | AC 6.2 |
| `C-OM-43` `outreach.openInEmail` | Link | A Ready text exists | Link not too long | Structural: "Open in email" | 3 words | AC 6.3 |
| `C-OM-44` `outreach.subject.referral` | `mailto:` subject | Referral request | Code fills it | Four forms: role and company, no role, no company, neither. Follows the subject rules in section 3 | 120 characters filled | AC 6.3, 9.6 |
| `C-OM-45` `outreach.subject.introduction` | `mailto:` subject | Introduction | Code fills it | Same four forms | 120 characters filled | AC 6.3, 9.6 |
| `C-OM-46` `outreach.subject.note` | `mailto:` subject | Application note | Code fills it | Same four forms | 120 characters filled | AC 6.3, 9.6 |
| `C-OM-47` `outreach.name.unsaved` | Name form | Input differs from saved | Any | The name isn't saved yet and Copy and Open in email wait for it, with the one action to take | 12 words | G3 |
| `C-OM-48` `outreach.name.saveFailed` | Field error | Save request failed | Not a validation refusal | The name wasn't saved; try again. Distinct from `C-OM-37` | 10 words | AC 5.4 |
| `C-OM-49` `outreach.writtenAnnounce` | Live region | Run succeeded | Any | The {kind} is written and ready to copy | 8 words | AC 7.1 |
| `C-OM-50` `outreach.text.label` | Text block | A Ready text exists | Any | Accessible name of the read-only text: the text of the {kind}. "Read only" is announced by the control itself | 6 words | AC 1.5 |
| `C-OM-51` `outreach.greeting.*` | Text (written by code) | Greeting | `.hi` with `{name}`, `.hello` when the name is blank for Referral request or Introduction, `.none` for Application note with a blank name | The three greeting forms the code inserts (the Copywriter owns the wording, the code owns the placement and the blank line after). Plain, no emoji | 3 words each | AC 3 table |
| `C-OM-52` `outreach.tabs.label` | Tablist | Always | Always | Accessible name for the three kinds as a group | 4 words | AC 1.1 |
| `C-OM-53` `outreach.cause.blockedQuoteLabel` (new in r1) | Notice (label) | A Run ended `blocked` and a first failed sentence is stored | Only with cause `blocked` and a non-empty stored sentence. Absent otherwise, with no empty label | Binding. A label, not a sentence about the sentence: it says the line below is the first sentence of the reply that had no fact behind it. It never contains, repeats or abbreviates the quote. It names no claim rule, fact id or failed term, gives no count, and does not say the sentence was in a text or that the Candidate wrote it. True for all three kinds, so it takes no `{kind}`. It carries no quotation marks and ends so that it reads naturally before a block (a colon is the Copywriter's choice; code adds none). No em dash. It is also the quote's accessible name (section 12) | 8 words, one line at 375px if it fits, may wrap | AC 11.4, 11.5. Drafted in `prd.r1.md` as `C-OM-39` |

Count: **53 IDs** (`C-OM-1` to `C-OM-53`). 20 are fixed by the PRD by ID (`C-OM-14`, `C-OM-20` to `C-OM-38`) and 33 are new; one of the new ones, `C-OM-53`, carries the meaning the PRD drafted as `C-OM-39`. `C-OM-38` renders no string, so 52 are rendered, and `C-OM-53` renders only for a blocked Run that stored a sentence. `C-OM-4` to `C-OM-6` and `C-OM-44` to `C-OM-46` and `C-OM-51` are small records with named fields. Reused and not new: "Profile version {n}", the existing `LoadErrorAlert` copy, the existing resume and cost-banner strings, and the existing minimal record view text. v1 had 52 IDs, 32 new, 51 rendered. Nothing was renumbered.

## 8. What never appears

| Never | Where the design enforces it | Where the PRD enforces it (not repeated here) |
|---|---|---|
| **Links** (URL, domain-like text, `@handle`, hashtag, the Candidate's own profile or portfolio) | There is no control that adds a link, no field for one, no "include my portfolio" option. The text block is read-only. The `mailto:` has no recipient, cc or bcc. The only links in the section are page links inside a notice or pause note (`/privacy#ai-provider`, `/profile`, `/pause-and-cost#cost`), which are outside the text block and never reach the clipboard or the `mailto:` body. `C-OM-3` tells the Candidate to add their own. (r1) The quoted sentence is a text node: a URL, email address or phone number in it never becomes a link | AC 3.3, 3.2, 11.4 |
| **Sign-off** ("Best,", a name, a title, "Sent from") | There is no signature setting, no sign-off preview and no footer in the block. Copy and the `mailto:` body use the stored string verbatim, never a string assembled from the DOM. The text block shows the text ending on its last sentence | AC 3, 6.1 |
| **Contact details** | The only input is a name. Its validation refuses `@`, digits, `/` and `:` (AC 5.2), so a name cannot carry an email, phone or link. The section never reads Settings contact lines and offers no import | AC 3, 2.2 |
| **Pay, salary, availability, notice period, start date** | No toggle, option or field for them, no length or tone selector, no template picker. The three purpose lines (`C-OM-4` to `C-OM-6`) must not mention them, so the page never invites them | AC 3 |
| **Work authorisation, sponsorship, relocation, location** | Same: no control and no purpose line that mentions them | AC 3 |
| **A claim of relationship or a past referral** | The section has no "reply", "follow up" or "thread" control. Subjects never start with "Re:" or "Fwd:". No Sent mark exists | AC 3 |
| **The Reader's title, team or seniority** | One field only. No second field for a role (backlog item) | AC 3 |
| **Anything about a removal except the first failed sentence of a blocked Run** (changed in r1) | A blocked notice shows the cause line and, when one exists, the label and that one sentence, verbatim. There is no second sentence, no term list, no highlight, no per-sentence reason, no rule name, no fact id, no count of removed sentences, no "show what was removed" control and no "N more". The cause line never repeats or paraphrases the sentence | AC 2.3, 7.10, 11.1, 11.4 |
| **A trace of dropped sentences when a text is written** (new in r1) | A Run that drops sentences but still produces a text shows the Ready state and nothing else: no note, no count, no label, no quote. Any earlier cause and quote are cleared with the new text | AC 2.11 |
| **A quote under any other cause** (new in r1) | The quote renders only with cause `blocked`. Under any other cause, including an unknown one, a sentence in the response is ignored. Over budget, pauses and every failure show the cause line only | AC 4.4, 11.3 |
| **The quote as something to copy or send** (new in r1) | No Copy, Open in email or other action on it. It is never in the clipboard text or the `mailto:` body, which read the Ready text only. It is not a `textarea`, not a focus stop and not in a soft fill, so it does not look like the Ready text | AC 6.1, 11.4 |
| **Edited text** | A read-only `textarea`, no pencil, no edit action. The only interaction is selecting for a manual copy | Non-goals |
| **Streaming or a partial text** | The text block is empty or complete. Nothing appears while checks run, because an unchecked sentence must never be visible. (r1) A failed sentence appears only once the Run has ended `blocked` and the stored result is read, never while the Run is in flight | AC 2.3 |
| **A copy, send or open record** | No "sent" mark, no "last copied" time, no history. Copy makes no request | AC 6.5, 6.6 |
| **A submission state or Eve branding inside the text** | No status chip inside or beside the text block except the Application's header badge. No Eve mention in Copy or `mailto:` | AC 3, 6.1 |

## 9. Interaction patterns

- **Loading.** The section shows its heading and one skeleton, then the tabs. After that, a failed background poll keeps showing the last data.
- **First run vs zero results.** Not written is the first-run state for each kind. There is no zero-results case.
- **Real-time.** While any kind has a Run in flight the section is refreshed on the contract's polling cadence; it stops when none does. Each kind's tab shows its own state. A poll never moves focus or scroll. (r1) The notice and quote arrive in one step with the end of the Run, from the same read.
- **Micro-interactions that earn their place** (nothing else moves):
  1. **Copy confirmation.** On success the icon swaps `Copy` to `Check` and the label to `C-OM-42`, instantly, for 2 seconds (`COPIED_MS`). A second press restarts the 2 seconds and re-announces. No transition, no toast, no confetti. Reason: it is the only visible proof the clipboard took the text.
  2. **Generating.** The `LoaderCircle` spins under `motion-safe`; under reduced motion it is static and the line `C-OM-14` carries the state. The text arrives whole, with no typewriter and no shimmer. Reason: a spinner says "working", and streaming would show unchecked text.
  3. **Press feedback** on every button is the existing `DESIGN.md` scale 0.97 (75ms in, 150ms out). Not added here.
  4. The tab indicator uses the Documents tabs' existing behaviour. No new animation.
- **No motion** when the text is replaced, when a notice or its quote appears, or when a tab changes panel. These are changes the Candidate caused, and the content change is the feedback.
- **Destructive confirmations.** None. Write again replaces a text only on success and the earlier one stays visible and copyable while the new one is written (AC 7.5). See G8.

## 10. Style decisions

**Per DESIGN.md.** No new tokens, colours, radii or components. Used: `Section` (ledger rule, h2 15px/600), `SectionNote` for the text block and the empty fill (`bg-muted/60`, 12px radius), `Alert` default for notices, outline and ghost `Button` at `size sm`, `buttonVariants` on an `<a>` for Open in email, the existing Tabs `line` variant. Text is Geist 14/1.5 in `--foreground`. Meta and purpose lines are Geist 13 in muted text. Icons are Lucide as elsewhere: `Copy`, `Check`, `Mail`, `PenLine` (Write), `RotateCw` (Write again), `LoaderCircle`, `TriangleAlert`, `CirclePause`, `CircleDollarSign`, `CircleAlert`, `Info`, `Circle`. No sparkle icon: the look must not read as a chat assistant (`DESIGN.md` World). (r1) The quote uses no new component and no new icon: a `<blockquote>` with the existing border token for its 2px start rule, inside the existing `Alert`. (r2) That token is `border-muted-foreground`, not r1's `border-border`: the review measured the lighter rule at 1.18:1 and 1.27:1, and this one at about 7 to 8:1.

## 11. Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Reader name input | 40 characters of one wide letter; a pasted 200 characters | Blank is valid and optional | n/a | n/a | The input scrolls inside itself. No `maxlength`, so a long paste is refused with `C-OM-37` and kept in the field for correction. Right-to-left and non-Latin names render as typed (`dir="auto"`) |
| Greeting in the text | A 40 character name | "Hello," or no greeting line | n/a | n/a | The 50 character reservation holds, so the stored text never exceeds its budget (AC 4.1). The block wraps, never clips |
| Text block | 800 characters, a 40 character unbroken technology name, non-ASCII, several line breaks | The empty fill | n/a | Text present, version null: meta omits "Profile version" | Auto height, no inner scroll, no clamp. `overflow-wrap:anywhere`. Line breaks kept exactly. Height follows content at 200% zoom and with increased text spacing |
| Count | `600 of 600 characters` at the limit | Absent with no text | Tabular figures, three digits | Budget unknown: the count is not shown rather than guessed | Never coloured and never a warning: a stored text cannot exceed its budget |
| Profile version and date | Version in the hundreds | n/a | n/a | Date missing: omit the line, never show an invalid date | Wraps with the meta line |
| Tab labels | Longer wording from the Copywriter, or 200% zoom | n/a | n/a | n/a | Labels wrap to two lines inside three equal cells. No horizontal scroll, no truncation, no hidden tab |
| Notice | Longest cause with `C-OM-30` appended | No notice with no cause | n/a | Unknown cause: `C-OM-29`. `{max}` missing for over budget: use the kind's known budget, never a blank | Wraps. One notice per kind |
| Quoted sentence (new in r1) | 750 characters (the design bound); one 200 character unbroken token; a sentence ending in the Architect's ellipsis; quotation marks, `&`, `<script>`, a URL, an email, a phone number, Arabic or Chinese script, an emoji | Stored sentence null or blank with cause `blocked`: no label, no quote, no empty block (the cause line alone) | n/a | Sentence present with a cause other than `blocked`, or with an unknown cause: ignored, `C-OM-29` or the cause's own notice shows. Label string missing from the deck: the label is a required slot, so the quote is not rendered without it; the cause line alone shows | Auto height, no clamp, no scroll, no "more". `overflow-wrap:anywhere`, `white-space: pre-wrap`, `dir="auto"`. Rendered as a text node, so markup is inert and nothing is linkified. About 19 lines and 400px at 375px, about 16 lines and 340px at 1280px (r2: the 1280px figures were computed against r1's 405px estimate and are re-checked at the review's measured 342px). Reflows at 200% zoom and 320px |
| Panel name (`{application}`) | Role title of 300 characters | n/a | n/a | Role or company null: `applicationName` already falls back to the part that exists, then the requisition ID | Long names appear only in an accessible name, never in the visible UI |
| Subject (`mailto:`) | Role over 120 characters | n/a | n/a | Role or company null | Fall back one step (no role, no company, neither), never shorten a title (G11) |
| Kinds from the api | A kind the web does not know | Fewer than three returned | n/a | Missing kind | Render the three known kinds only. A missing one renders as Not written. An unknown extra is ignored |
| Run state | Run in flight for hours (stuck) | n/a | n/a | n/a | The server ends it (`timed_out` or `interrupted`). The page shows what the server says |

## 12. Accessibility requirements

### Roles, names and labels

| Element | Role and name |
|---|---|
| Section | `<section>` labelled by the h2 (`C-OM-1`), a landmark `region` (`DESIGN.md`) |
| Kind picker | `role=tablist`, name `C-OM-52`. Each `role=tab` has `aria-selected`, `aria-controls`; the visible label is `.label`. A status icon is `aria-hidden` and the status is sr-only text (`C-OM-18` or `C-OM-19`) |
| Panel | `role=tabpanel`, `aria-label` = `.name` of the kind (role and company) |
| Reader name | A real `<label>` (`C-OM-7`); `aria-describedby` lists the hint, the unsaved hint and the error ids in that order; `aria-invalid` only after a refusal |
| Save name | `<button type=submit>`, `aria-disabled` when the value is unchanged (not `disabled`, so focus is never lost) |
| Text block | A read-only `<textarea>` named `C-OM-50`, `dir="auto"`, `resize:none`, sized to content, no inner scroll. Reason below |
| Copy, Write | `<button>`; visible label then sr-only `, {kind}` so the accessible name contains the visible label (WCAG 2.5.3) |
| Open in email | `<a href="mailto:…">`, same naming. While the name is unsaved the anchor carries no `href` and `aria-disabled="true"` with `role="link"`, so it is not followable |
| Notice | `Alert` with `role` removed (static) so it is not announced a second time. The section live region speaks the cause line. Its children, in DOM order: cause line, label, quote, `C-OM-30` |
| Quoted sentence (new in r1) | A `<blockquote>` whose accessible name is the label `C-OM-53` (`aria-labelledby` the label's id). The label is a `<p>` in the notice, so it is read by a screen reader moving through the notice and also names the quote. No `role=alert`, no `aria-live`, no `tabindex`, no landmark role. Its text is a plain text node: no link, no button, no nested role. A screen reader in browse mode reads it as ordinary text, and the cursor or caret can select it by hand |
| Writing line | `role=status` (precedent: the page's existing generating line) |
| Pause note | `role=status` |
| Copy failed, name error | `role=alert` (immediate, and each has focus moved next to it) |
| Live region | One sr-only region, always mounted, with `aria-live=polite` and `aria-atomic`. (r2) `role=status` is applied only while the region holds a message; see the note below. Cleared then set on each message so two identical messages in a row are both announced |

**Why a read-only `textarea` for the text.** In a `<div>`, Ctrl or Cmd+A selects the whole page. In a read-only textarea it selects only the text, so a keyboard user can copy by hand after `C-OM-34`, and the text is a focus stop a screen reader can read line by line. (r1) The quote is **not** a `textarea`: it is not something to copy, and it must not become a focus stop or look like the Ready text.

### Focus order and keyboard

Tab order inside the panel: tablist (one stop, arrows move) → Reader name input → Save name → Copy → Open in email → text block → notice link (if any) → Write or Write again.

(r1) The quoted sentence adds **no** stop. It is static text with no control in it, so Tab passes from the earlier text block (or the Save name button, when no text exists) to Write or Write again. A keyboard or screen-reader user reads it in the browse order, directly after the cause line. This is deliberate: a stop on plain text adds a key press for every blocked Run and promises an action that is not there.

| Key | Behaviour |
|---|---|
| Left, Right, Home, End on a tab | Move between kinds (automatic activation). Focus stays on the tablist |
| Tab, Shift+Tab | Follow the order above. The whole section is reachable without a pointer |
| Enter in the name input | Saves the name |
| Enter, Space on Copy, Write, Save name | Activate. Enter on Open in email follows the link |
| Ctrl or Cmd+A, then C, in the text block | Selects and copies the stored text by hand |
| Escape | No behaviour added. There is no overlay |

No global shortcuts. No focus trap.

### Focus management

- Pressing Write or Copy leaves focus where it is. The button becomes `aria-disabled`, not `disabled`, while a Run is in flight, so focus survives.
- A finished Run, a notice, a quote, a stale line and a poll never move focus or scroll. (r1) A blocked Run in particular does not move focus to the quote: the Candidate may be reading another tab or the earlier text.
- Copy refused: focus moves into the text block and selects its content.
- Name refused: focus moves to the input. Fields scroll with `scroll-mt-20` so the sticky header never covers them (WCAG 2.4.11).
- Details deleted while the Candidate is inside the section: focus moves to the page `h1` (`tabIndex=-1`) of the minimal record view.

### Live regions: what is announced

| Event | Announcement | Source |
|---|---|---|
| Run starts | `C-OM-14` | The visible writing line (`role=status`) |
| Run succeeds | `C-OM-49` | Section live region |
| Run ends with a cause | The cause line, then `C-OM-30` if a text exists | Section live region |
| Run ends `blocked`, sentence stored (new in r1) | The cause line `C-OM-26`, then `C-OM-30` if a text exists. **The label and the sentence are not spoken** | Section live region |
| Run ends `blocked`, no sentence (new in r1) | As the row above. Identical, because the notice is the cause line alone | Section live region |
| Pause or cost pause | `C-OM-31` or `C-OM-32` | The pause note |
| Copy succeeds | `C-OM-35` | Section live region |
| Copy refused | `C-OM-34` | The inline alert |
| Name saved or cleared | `C-OM-11` or `C-OM-12` | Section live region |
| Name refused or save failed | `C-OM-37` or `C-OM-48` | The field error |

There is at most one message per event. The button's own name changing to "Copied" is not relied on. Persisted notices present at page load are not announced (they are static); only a change during the visit is. (r1) That includes a persisted quote: it is read in place, never announced on load.

**The live region's role (r2).** One region per section, mounted for as long as the section renders, carrying `aria-live=polite` and `aria-atomic`. It carries `role=status` only while it holds a message. This is the decision, not an implementation accident: the page's existing generating line is already a `role=status`, and making this region an always-present third empty one broke page-level role queries. Keeping the region mounted preserves the announcement path, and clearing then setting the text still announces every event once, including two identical messages in a row. Ratifies the implementation note raised as G9 in `design-review.md`.

**Why the quote is not announced (r1).** A polite live message cannot be paused, skipped or re-read, and the sentence can run to about 750 characters, a minute of speech the Candidate did not ask for. The sentence is also, by definition, a claim that failed, and it should be met when the Candidate chooses to read it, not pushed into whatever they were doing. The announcement still tells a screen-reader user the one fact they need first: nothing was kept, and why.

**Relationship between the quote and the cause line (r1).**

1. The cause line is the notice's first child and the only part spoken on arrival. It is complete without the quote.
2. The label is the next child. It names the quote and is read when the Candidate moves on. It is the quote's accessible name, so a screen reader that lists blockquotes by name lists it as the label.
3. The quote follows, then `C-OM-30`, then the Write row. The sentence the Candidate has just read is therefore immediately before the action that starts the next Run.
4. When no sentence failed there is no label and no blockquote. Nothing is announced about the absence.

### Contrast, target size, motion

- **Contrast.** Cause lines, errors and meta use the `--*-text` shades, at least 4.5:1 on every surface they sit on (`DESIGN.md` Colour). Verify muted text on `bg-muted/60` in light, dark and `prefers-contrast: more`. The focus ring (`--ring`) is at least 3:1 against the soft fill. `forced-colors`: the text block gets a 1px border, because its fill disappears. (r1) The quote's text is `--foreground` on the Alert's surface, at least 4.5:1 in light, dark and `prefers-contrast: more`. (r2) Its start rule is `border-muted-foreground`, about 7 to 8:1 against that surface, so the rule is visibly drawn as well as present; r1's `border-border` measured 1.18:1 in light and 1.27:1 in dark. `forced-colors` keeps the rule as a 2px border (borders survive; fills do not), and the label carries the meaning regardless of the rule.
- **Colour is never the only signal.** Count is a number. Copied is an icon and a word. Notices carry an icon and a sentence. Tab status is an icon and sr-only text. (r1) The quote is marked by its label and by a shape (the rule), never by colour.
- **Target size.** All controls grow to 40px on coarse pointers (`pointer-coarse:h-10`); tab triggers are at least 44px tall at 375px. Gaps between adjacent targets are at least 8px (Copy and Open in email). (r1) The quote has no target. Write again keeps its existing size and gap below the notice.
- **Reduced motion.** Spinner static, nothing else moves. **Reduced transparency**: no translucent surface is used. **Text spacing and zoom**: no fixed heights anywhere in the panel, including the quote. Reflow at 320 CSS px without horizontal scroll (WCAG 1.4.10), including a 200 character unbroken string in the quote.
- **Language.** The text is English (AC 3.4). A non-English posting does not change `lang`. (r1) The quote is model output from a Run that was asked for English, but it may hold a non-English fragment: `dir="auto"` handles direction, and `lang` is not changed.

## 13. Responsive behaviour

Mobile responsiveness is required. No breakpoint, grid or shell change (precedence rule): Outreach is composed inside the existing template.

| Width | Behaviour |
|---|---|
| **375px** (base, gutter 16px) | One column. Outreach comes after Documents and Answers used and before Eligibility. A manual-only Application has no Answers used card, so it follows Documents directly. Tablist is three equal cells, labels wrapping to two lines, no scroll. Panel content is one column. Name input and Save name share a row; below 360px Save name drops under the input. Copy and Open in email share a row (about 210px). The text block is full width, so an 800 character text is about 20 lines. The writing line, notices and the pause note are full width. (r1) A blocked notice is full width: cause line, label, quote (about 41 characters a line, up to about 19 lines at the cap), `C-OM-30`. The label wraps rather than truncates. Nothing sits beside the quote |
| **768px** (md) | Still one column. The tab list, name row and text block are capped at 72ch so an 800 character text does not run to 1,000px lines. The Copy row stays on one line. (r1) The notice and its quote are capped at 72ch too |
| **1280px** (xl) | Outreach is the first section of the right column (about 342px of text width, measured in the Designer review, about 44 characters a line). It sits level with the Documents heading. The right column keeps its `xl:border-l` and the hairline between sections. Copy and Open in email share a row. No side-by-side name and text. Content stays inside the 1120px page maximum. (r1) The quote fills the notice's width inside the 342px column, about 48 characters a line and up to about 16 lines at the cap (r1's figures, computed against the 405px estimate; QA re-checks them at the measured width, section 3) |

Nothing is hidden at a breakpoint: every control and string exists at all three.

## 14. Spec gaps: resolved decisions

v1 listed 12 open gaps, all tagged `BLOCKER[designer]`. All are now closed, so none is a blocker. Numbers G1 to G12 are kept so references from the PRD, the Architect and the run notes hold. Each row states the decision, who made it, and where it is applied. G13 and G14 are new in r1 and closed in this revision.

| # | Gap | Status | Decision | Closed by | Applied in |
|---|---|---|---|---|---|
| G1 | Show the dropped sentence in a blocked run? | **Closed** (reverses v1) | Yes: the first failed sentence, quoted verbatim as plain text, with the cause line and Write again. Nothing else about the removal. A run that drops sentences but still writes shows nothing | Owner (via `CURRENT.md`, then `prd.r1.md` AC 2.3, 2.11, 7.10, 11.1, 11.4 to 11.6) | Journey D; sections 2, 3 ("The quoted sentence"), 4 to 8, 11 to 13; `C-OM-26`, `C-OM-53` |
| G2 | Tabs or three stacked blocks | **Closed** | Tabs: three blocks in a fixed order, one shown at a time, status icons so a hidden Run is visible | Orchestrator decision in `CURRENT.md` | Sections 1 to 3, 12, 13; `C-OM-18`, `C-OM-19`, `C-OM-52` |
| G3 | Copy with an unsaved name | **Closed** | Keep the guard: Copy and Open in email are `aria-disabled` while the input differs from the saved name, with `C-OM-47` beside the field | Orchestrator decision in `CURRENT.md` | Section 3 (Name unsaved), 12; `C-OM-47` |
| G4 | Write with a typed, unsaved name | **Closed** | Write saves a valid unsaved name first, then starts the Run; an invalid name refuses with `C-OM-37` and starts nothing. The Architect's routes keep the name on its own `PUT` and give `POST write` no body, so the page makes two requests, in that order. The Candidate sees one action | Orchestrator decision in `CURRENT.md` ("one request if the api can, two if not"); `architecture.md` routes | Sections 3, 5, Journey A step 3 |
| G5 | Resume control for the global pause | **Closed** | No control inside the section. The shell banner owns it. `C-OM-31` is not stored. The pause is read from the existing controls state (`architecture.md` reads `GET /v1/controls` for it). `C-OM-31` must be true whether or not the Resume button is visible | Orchestrator decision in `CURRENT.md` | Sections 3, 5, 7 |
| G6 | PRD Handoffs name the range `C-OM-20` to `C-OM-38` for the trust line and the link note | **Closed** | The trust line is part of `C-OM-2`; the link note is `C-OM-3`. Read the PRD range as `C-OM-1` to `C-OM-53` | Designer decision, no owner input needed (it only maps PRD wording to this deck) | Section 7 |
| G7 | Latest approved version for the stale line without touching strict schemas | **Closed** | The outreach read carries the latest approved version beside the three items. `architecture.md` names it `approvedProfileVersion`; this spec's earlier name `latestApprovedVersion` was a working name | Architect (`architecture.md`, outreach response schema) | Section 3 (Stale); `C-OM-33` |
| G8 | Confirmation before Write again | **Closed** | None. The earlier text stays visible and copyable while the new Run writes | Orchestrator decision in `CURRENT.md` | Sections 3, 5, 9 |
| G9 | Third-party field limits (LinkedIn, forms) | **Closed** | A plain "n of max" count only. No warning about another site's limit in v1 | Orchestrator decision in `CURRENT.md` | Section 11; `C-OM-39` |
| G10 | Phone jump link | **Closed** | None in v1. Tabs keep the section short; the in-page `#outreach` anchor stays a later option | Orchestrator decision in `CURRENT.md` | Section 1 |
| G11 | `mailto:` subject for a role over 120 characters | **Closed** | Fall back one step (no role, then no company, then neither), never shorten the title. The Copywriter fills the three templates and the four forms inside this rule; code builds the subject | Designer decision stands; the Architect's `mailto` builder is in `architecture.md`. No owner input needed | Section 3 (Copy and Open in email rules); `C-OM-44` to `C-OM-46` |
| G12 | Shell pause banner wording does not name texts | **Closed** | No change to the banner for this epic. `C-OM-31` covers it inside the section. A banner wording change would be a separate Copywriter change | Designer decision, no owner input needed | Section 7 |
| G13 | Whether the blocked announcement speaks the quote, and the quote's length bound (new in r1) | **Closed** | The live region speaks the cause line and `C-OM-30` only. The sentence is read in place, in DOM order after the cause line and the label, never announced. The page applies no bound of its own: it renders the string it receives in full, and the layout is verified up to 750 characters (the PRD's starting cap, the Architect's to set), with no clamp, scroll or disclosure | Designer decision for this revision. The PRD's Handoffs ask the Designer to decide "whether the alert announces its quote" | Sections 3, 11, 12, 13 |
| G14 | Slot ID collision: PRD r1 draft names the quote's label `C-OM-39`, which this deck uses for the count (new in r1) | **Closed** | The label is `C-OM-53`. `C-OM-39` stays the count. The deck is not renumbered. The PRD's `C-OM-39` in its quote-label role reads `C-OM-53` | Designer decision for this revision | Change notes; section 7 |

### Carried to other roles (not blockers)

| Item | For | Note |
|---|---|---|
| Carry the `C-OM-39` to `C-OM-53` mapping into the Copywriter and Gherkin prompts, or amend the PRD | Orchestrator | The PRD still says `C-OM-39` for the label in its section 11 table, AC 8 table and Handoffs |
| Write `C-OM-26` so it is true with no sentence shown (no "below") and `C-OM-53` as a label only | Copywriter | The PRD's provisional `C-OM-26` says "shown below". The missing-Ask case has no quote, so the line must stand alone |
| Name the field, set the storage cap and cut rule, and confirm the web imports the cap | Architect | Layout is checked at 750 characters. A materially larger cap means a QA re-check of the 375px height |
| Check iOS Safari data detectors do not linkify the quote at 375px, and opt the block out if the shell does not | Frontend | Plain text node, no `<a>`, no `mailto:` or `tel:` |

## TL;DR

- **Placement**: a new Outreach section, first in the right column at 1280px and after Documents and Answers used below xl. Documents, Submission and their alerts do not move. It is visible on the first screen at 1280px and reached after the Documents preview on a phone.
- **Composer**: three tabs (Referral request, Introduction, Application note) showing one panel at a time. Each panel: purpose, optional Reader name with Save name, Copy and Open in email above a read-only text block, count, version, date, then Write or Write again below.
- **States specified**: loading, load error, empty, generating (with and without an earlier text), ready, copied, copy refused, link too long, name unsaved, name refused, blocked, failed, over budget, not approved, no approved profile, paused, cost pause, stale, conflict, details deleted. **Changed:** blocked is two states (with a stored sentence, and with none), and a run that drops sentences but still writes is plain Ready.
- **Blocked** (**changed**): the notice shows the cause line `C-OM-26`, the label `C-OM-53`, the first failed sentence verbatim as plain text, `C-OM-30` when an earlier text exists, then Write again. With no sentence (no Ask in the reply) it is the cause line alone.
- **The quote** (**new**): a `<blockquote>` with a start rule inside the notice, no fill, no quotation marks added, no link, no Copy action, no markdown, wrapping in full and never cut by the page. Layout is bounded at 750 characters (about 19 lines and 400px at 375px). It is not a text block and not a focus stop.
- **Name guard**: Copy and Open in email wait while the name is unsaved, so a wrong greeting is never copied (G3).
- **Feedback**: no toasts. Copy confirms in the button and by one announcement. Run results come through one polite live region. Field errors are inline alerts. Only a successful Write again is irreversible.
- **Accessibility** (**changed**): a labelled region, ARIA tabs with arrow keys, a read-only `textarea` for the Ready text, `aria-disabled` so focus survives, label-in-name buttons, one live region, forced-colours border, 40 to 44px targets. A blocked run announces the cause line only; the quote is named by its label and read in place, after the cause line, and never announced.
- **Responsive**: one column at 375px with wrapping tab labels and 16px gutters; text, tabs, name and notice capped at 72ch at 768px; right column about 342px at 1280px, measured in the Designer review (r1 estimated about 405px). No shell, grid or breakpoint change.
- **Copy slots** (**changed**): 53 IDs (`C-OM-1` to `C-OM-53`): 20 fixed by the PRD, 33 new, 52 rendered (`C-OM-38` is silent). `C-OM-53` is the quote's label. The PRD's draft `C-OM-39` for it clashes with the count, so the deck is not renumbered; read the PRD's label as `C-OM-53`. `C-OM-26` is rewritten to be true with or without a quote.
- **Never appears** (**changed**): links, sign-off, contact details, pay, availability, eligibility topics, relationship claims, edits, streamed text, and anything about a removal except the first failed sentence of a blocked run. Nothing at all is shown when sentences are dropped but a text is written.
- **Spec gaps** (**changed**): section 14 is now resolved decisions. G1 to G12 are closed from `CURRENT.md`, `architecture.md` or the designer default, and G13 (quote announcement and bound) and G14 (slot ID clash) are closed in this revision. No `BLOCKER[designer]` remains.
