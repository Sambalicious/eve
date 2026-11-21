# FEAT-0017 Job added skills: design spec

r1: OD-16 sample marker; supersedes design-spec.md.

Inputs: `prd.r1.md` (approved; `prd.md` superseded), `run-brief.md` (OD-1 to OD-15), `gherkin/` (`README.md`, `added-skills-entry-points.feature`, `-tick.feature` titles, `-lifecycle.feature` titles, `-match-and-queue.feature` titles), `DESIGN.md`, `.agents/skills/designer.md`, FEAT-0014 `design-spec.md` (format), FEAT-0009 `design-spec.r2.md` (C-DOC-3), and the code: `ui/ats-score-card.tsx`, `ui/document-blocked-alert.tsx`, `application-detail-page.tsx` (grid at line 316, right column at 329), `sample-review-page.tsx`, `shared/ui/{section,checkbox,native-select,confirm-dialog}.tsx`.

Scope: extend four existing surfaces and add **one new section**. No new route, page, navigation item or dialog.

| Surface | Change |
|---|---|
| ATS score card (`AtsScoreCard`) | "Not in your profile" becomes a multi-select list with a save bar. Plus a one-line summary of what was added |
| Application detail page | New section **Added for this job** (first in the right column), a stale notice, a "Submit with your added skills" panel |
| Blocked alert (C-DOC-3) | One new secondary action for `unsupported_terms` only |
| Match panel | Two numbers and a coverage list |
| Activation Gate sample review | A marker and a read-only list of the facts |
| Career Profile page | **Not changed.** The only link to it is from the form when no role exists (PRD 2.4) |

Mobbin MCP needs sign-in in this session and was not usable (non-interactive). References below are public products, per the role file.

Copy IDs use `C-AF-n`. Wording is the Copywriter's; strings quoted in the PRD are fixed and marked **fixed**.

## UX flows

**Prerequisite.** Signed in as the Candidate. Editable Application (PRD terms). A gap list exists only once documents carry an ATS result (OD-14).

**Journey A: tick gap terms (happy path, the primary one).**
1. The Candidate opens the Application. The ATS card shows "Not in your profile" as a list of tick boxes under the line `C-AF-2` and the affirmation `C-AF-3`.
2. They tick the terms they have used. Each ticked row shows its own unticked box "Also add to my Career Profile" (`C-AF-6`). The save bar at the bottom of the list counts the ticks.
3. They press "Add 7 skills to this job". The button reads "Adding…" and stays focusable.
4. The saved terms leave the gap list and appear under **Added for this job** as "skill only". The ATS card keeps a one-line summary of them with a link to the section. A polite announcement says how many were added.
5. The documents are now stale: the notice `C-AF-60` appears above the grid next to the existing "Generate again" button, and the ATS score is marked stale (`C-AF-14`).
6. The Candidate presses Generate again. The notice clears. Added skills appear in the resume Skills section.

**Journey B: turn a skill into an experience bullet.** In the Added list, the skill-only row has "Add a sentence". An inline form opens in the row: sentence (300), role dropdown, no second affirmation (already given). The term must be named in the sentence (OD-13). Saving turns the row into a one-liner (one fact). Stale notice appears again if documents exist.

**Journey C: free entry.** "Add a fact" in the section header opens the same form with no term attached: sentence, role, affirmation checkbox (required, unticked), "Also add to my Career Profile" checkbox. Works with or without an ATS result.

**Journey D: from the blocked alert.** The alert for `unsupported_terms` shows a link-style button "Add a fact about {term}" under the term list. It opens the free-entry form in the Added section with the helper line naming the term, moves focus to the sentence field and scrolls it into view. The term is never inserted as text. Saving does not regenerate; the stale notice appears beside the alert's Generate again.

**Journey E: lifted by added facts (OD-7).** A posting was skipped for weak Match. After the Candidate adds facts, the Application Match reaches strong. The page shows the panel "Strong with your added facts", both numbers, which fact covers which responsibility, and the one action "Submit with your added skills". Disabled with a reason while documents are stale. One tap confirms; no dialog (see Open design questions 1).

**Journey F: failure paths (most common).** Save refused for a field (inline, per field, focus to the first one). Conflict or limit (inline alert in the form, list reloaded). Network failure (inline alert with "Try again"; ticks and typed text are kept). Application became Frozen or busy while the page was open (inline line, controls drop out).

**Journey G: sent Application.** Facts are read-only with the line `C-AF-34`. No tick boxes. Sample review shows them read-only.

**Journey H: "not submitted" after an Uncertain Submission.** The Application is Editable again with no page reload copy of its own: the controls reappear, the frozen line goes. The earlier documents stay; any change makes them stale.

## References

| Screen | Reference (public, Mobbin unavailable) | Adopt | Reject |
|---|---|---|---|
| Gap tick list | Jobscan "Missing keywords" with add-to-resume; Teal keyword matcher | Missing terms as a plain list the user acts on in place; count of what was added | Scores that rise on tick without the user writing anything, and one-click "add all" (PRD backlog) |
| Multi-select with save bar | GitHub issue label picker (apply on confirm); Linear bulk bar | Pending selection with one apply action and a visible count | Floating bars over the page, which collide with the mobile keyboard |
| Per-item option on a selected row | Notion multi-select option menu | Options appear only on the selected item | A table of columns per term (12 terms at 375px) |
| Inline row editing | Stripe Dashboard list rows with inline edit; GitHub task-list edit | Edit in the row, Cancel and Save, focus returns to the row's action | A modal for a 300 character sentence |
| Character count and field errors | FEAT-0014 Reader name and count patterns (existing) | "n of 300" numeric, never coloured alone; errors under the field | Countdown "left" wording |
| Lift confirmation | Mercury and Stripe "review and confirm" panels | Facts that caused the change shown next to the one action | A confirm dialog for a reversible step |

## Placement and hierarchy

Current page order (`application-detail-page.tsx`): header, notices, Submission evidence, blocked alert or Generate, writing line, Documents anchor nav, then the 7/5 grid (left Documents and Answers used; right Outreach, Eligibility, Match, Outcomes).

| Order | 1280px (xl) | 375px |
|---|---|---|
| Above the grid | Header, notices, Submission evidence, blocked alert (with the new action), Generate or Generate again, **stale notice** (`C-AF-60`), **Submit with your added skills panel** | Same |
| Left column | Documents (ATS card inside, now with ticks), Answers used | Documents, Answers used |
| Right column | **Added for this job** (new, first), Outreach, Eligibility, Match (with the two numbers), Outcomes | Added for this job, Outreach, Eligibility, Match, Outcomes |

Why the facts section is first in the right column: it is an action surface, like Outreach, and at 1280px it sits level with the Documents heading, so the effect of a tick is visible without scrolling. The stale notice and the lift panel sit above the grid because they are about the documents and the queue, next to the buttons that act on them.

At 375px the Added section is two to three screens below the ATS card. Mitigation: the ATS card keeps a one-line summary of what was added ("Added for this job: Figma, CI/CD") with the link `C-AF-12` to `#added-facts`, and focus moves to the section heading when it is followed (`scroll-mt-20`). No other jump links.

## Screen blueprints

### 1. ATS score card: ticking gap terms

- **Goal**: say which missing posting terms you have really used.
- **Primary action**: "Add {n} skills to this job" (outline; the page's primary is Generate). Absent until something is ticked.
- **Reading order**:
  1. Existing title and counts (unchanged).
  2. Existing "In this resume" and "In your profile, not in this resume" lines (unchanged).
  3. Group heading "Not in your profile" (`C-AF-1`, existing label) with count.
  4. Line `C-AF-2` (what ticking means) and affirmation `C-AF-3`, both above the list.
  5. The tick list: one row per gap term (checkbox with the term as its label).
  6. For each ticked row, a sub-row: "Also add to my Career Profile (needs your approval)" (`C-AF-6`).
  7. Field-level or list-level error (`C-AF-50` to `C-AF-58`).
  8. Save bar: Add button (`C-AF-4`), Clear ticks (`C-AF-5`).
  9. Existing secondary line with the "add it to your Career Profile" link (kept, muted; PRD 1.1).
  10. Added summary line (`C-AF-10`) with link `C-AF-12`.
- **Disclosure**: none. Ticked-row options expand in place. The sentence form is **not** here: a sentence is added from the Added list (Journey B), so there is one place to write one.
- **States**: Editable (ticks), Frozen (read-only list, `C-AF-13`, no checkboxes), busy (checkboxes `aria-disabled`, `C-AF-14b`), no gaps (the "Not in your profile" group is absent as today), all added (`C-AF-9`).

Wireframe, 375px:

```
┌ ATS card ───────────────────────────────────┐
│ ATS match 62%       18 of 29 requirements   │
│ In this resume: React, TypeScript …         │
│ ⓘ Score from before your added facts. C-AF-15│  (only when stale)
│─────────────────────────────────────────────│
│ Not in your profile · 12            C-AF-1  │
│ Tick the ones you have used.        C-AF-2  │
│ ┌ I have done this in real work, a project │
│ │ or study. It is not something I plan    │ C-AF-3 (muted, 13px, always visible)
│ │ to learn.                               │
│ ☑ Figma                                    │  row min-height 44px
│    ☐ Also add to my Career Profile  C-AF-6 │  only under a ticked row
│ ☐ design systems                           │
│ ☑ CI/CD pipelines                          │
│    ☑ Also add to my Career Profile         │
│ ☐ component library                        │
│ … 8 more                                   │
│ [ Add 2 skills to this job ] [Clear ticks] │  outline, ghost
│ Eve never claims what your profile doesn't │
│ state. add it to your Career Profile…      │  existing line, muted
│─────────────────────────────────────────────│
│ Added for this job: Figma, CI/CD   C-AF-10 │
│ Manage added facts →               C-AF-12 │
└─────────────────────────────────────────────┘
```

At 1280px the card sits in the 7-column left column (about 660px). The tick list flows in two columns from `sm` (CSS grid, two equal columns, row order left to right) so 12 terms take six rows. Sub-rows for "Also add" span both columns under their term. Save bar is one row. Nothing else changes.

### 2. Section: Added for this job

- **Goal**: see, change and add what this job knows beyond the Career Profile.
- **Primary action**: "Add a fact" (outline, in the section header actions).
- **Reading order**:
  1. Heading `C-AF-16` (h2, names the region, `id="added-facts"`), description `C-AF-17`.
  2. Header action "Add a fact" (`C-AF-18`), then the count line `C-AF-19` ("{n} of 10 sentences").
  3. Frozen or busy line (`C-AF-34`, `C-AF-35`) when applicable.
  4. Inline form (when open): see Blueprint 3.
  5. The list of added facts, one row each (see row anatomy).
  6. Empty state when none (`C-AF-20` or `C-AF-21`).
  7. Outreach note `C-AF-36` (only with facts and Outreach shown).
- **Disclosure**: row actions are always visible (no overflow menu): 2 to 3 text buttons per row. The form is inline, not a dialog.

**Row anatomy** (hairline between rows, 12px vertical padding, at most 3 lines of text before the meta):

```
Set up GitHub Actions CI/CD at Acme                 ← one-liner text, 14px, wraps (bdi, escaped)
Sentence · at Frontend Engineer, Acme Ltd           ← meta, 13px muted: kind label, role
Used in the documents · Also in Career Profile v4   ← meta, usage + profile marker
[Edit]  [Remove]                                    ← ghost text buttons, 8px gap
```

```
Figma                                               ← skill-only text
Skill only · Posting term: Figma
Not used in the documents yet
[Add a sentence]  [Remove]
```

Kind label is an icon plus text: skill only (`Tag`), sentence (`TextQuote`). Colour is never the only signal. Remove has no confirmation (PRD 4.1); when the fact was saved to the profile the line `C-AF-37` shows under the Remove button (always visible, never a tooltip).

Wireframe, 375px, section with form open (free entry, one error shown):

```
┌ Added for this job ───────────── [Add a fact]┐
│ Things you have really done, for this job    │
│ only. C-AF-17                                │
│ 3 of 10 sentences                    C-AF-19 │
│ ┌ form (soft muted fill, 12px radius) ─────┐ │
│ │ Add a fact                       C-AF-38 │ │
│ │ What you did                     C-AF-39 │ │
│ │ [ textarea, 3 rows, grows ]              │ │
│ │ Say what you did and, if you can, with   │ │
│ │ what and where. e.g. "Set up GitHub …"   │ │  helper C-AF-40
│ │ ⛔ Write only what you have done. C-AF-53│ │  inline error, role=alert
│ │                               142 of 300 │ │
│ │ Role                             C-AF-42 │ │
│ │ [ Frontend Engineer, Acme Ltd        ⌄ ] │ │  native select, 44px
│ │ ☐ I have done this in real work, a       │ │
│ │   project or study. It is not something  │ │  C-AF-3
│ │   I plan to learn.                       │ │
│ │ ☐ Also add to my Career Profile (needs   │ │
│ │   your approval)                         │ │  C-AF-6
│ │ [ Add fact ]  [ Cancel ]                 │ │
│ └──────────────────────────────────────────┘ │
│ Set up GitHub Actions CI/CD at Acme          │
│ Sentence · at Frontend Engineer, Acme Ltd    │
│ Used in the documents                        │
│ [Edit] [Remove]                              │
│──────────────────────────────────────────────│
│ Figma                                        │
│ Skill only · Not used in the documents yet   │
│ [Add a sentence] [Remove]                    │
└──────────────────────────────────────────────┘
```

At 1280px the section is the first block of the right column (about 405px, about 55 characters a line). Same layout. Buttons stay on one row.

### 3. The form (add, add a sentence, edit)

One component, three modes, always **inline** (never a dialog). Opens above the list for "Add a fact", and inside the row for Edit and Add a sentence.

| Mode | Title | Text | Role | Affirmation | Save to profile | Notes |
|---|---|---|---|---|---|---|
| Add a fact | `C-AF-38` | empty | required | required checkbox, unticked | shown, unticked | From the alert: helper becomes `C-AF-41` (names the term) |
| Add a sentence (on a skill-only fact) | `C-AF-38b` | empty; the term is shown as a chip above | required | not shown (given at tick), meaning stated by `C-AF-3` in muted text | not shown (kept as chosen at tick) | Sentence must name the term (`C-AF-54`) |
| Edit a one-liner | `C-AF-38c` | current | current | not shown, `C-AF-3` in muted text | not shown | Same rules as add |

Fields and rules:
- Text: `<textarea>`, `maxlength` **not** set (a longer paste is refused with the count in the message and kept for correction). Count "n of 300" with tabular figures, always visible once typed, announced only on blur. `autocomplete="off"`, `spellcheck="true"`.
- Role: `NativeSelect` (the platform picker on phones). Options are the roles of the Career Profile version this Application uses, label "{title} at {employer}", in profile order. First option is a disabled placeholder. One role only: it is preselected and still shown. No role at all: the select is replaced by `C-AF-43` and a link to `/profile`; the text field and Save are not rendered, and ticks stay available.
- Affirmation: a `Checkbox` with the label from `C-AF-3`. Required for Add a fact. Unticked by default. Not a default-on.
- Save to profile: `Checkbox`, label `C-AF-6`, unticked.
- Validation runs on save. Errors sit under the field, never toasts. Focus moves to the first invalid field. Typing clears that field's error.
- Buttons: "Add fact" (outline), "Cancel" (ghost). Pending: `C-AF-47` and `aria-disabled`, not `disabled`. Escape closes the form and returns focus to the control that opened it, unless text was typed (then it keeps the text and does nothing; Cancel discards).

### 4. Blocked alert entry (C-DOC-3)

Only change: for cause `unsupported_terms` on an Editable Application, one ghost button inside the alert after the term list: "Add a fact about {term}" (`C-AF-44`). `{term}` is the first listed term. Hidden for `contact_detail`, `names_target`, `no_fact`, `unknown_fact`, `number_order`, `not_confirmed`, the fallback, a Frozen Application, and while busy. When the list is empty (only overflow), the button uses `C-AF-45` ("Add a fact") with no term. It is a button, not a link: it changes focus within the page, it does not navigate. The alert keeps its icon, title, reasons and layout; the "Generate again" button stays below it. FEAT-0009's rule "the alert holds no actions" is amended here by this one button (record in Open design questions 3).

Wireframe, 375px (added line only):

```
┌ ✖ Document blocked ─────────────────────────┐
│ {reason}                                    │
│ Terms Eve couldn't back:                    │
│ (Storybook) (design tokens)                 │
│ [ Add a fact about Storybook ]       C-AF-44│  ghost, 44px
│ Claim: "…"                                  │
└─────────────────────────────────────────────┘
[ Generate again ]
```

On activation: the form opens in the Added section with the term helper `C-AF-41`, the section scrolls into view with `scroll-mt-20`, focus lands in the text field, and a polite announcement says so (`C-AF-69`). After saving, focus returns to the alert's button.

### 5. Stale documents and Generate again

- **Goal**: tell the Candidate that the documents don't match the facts, and give the one action.
- **Primary action**: the existing "Generate again" (`GenerateDocumentsButton isRetry`), unchanged.
- **Placement**: a notice directly above that button, below the blocked alert and failure alert, above the grid.
- **Content**: `C-AF-60` (fixed) as a muted info alert (`Info` icon, outline weight). A second line `C-AF-61` appears only when the lift panel or the queue is affected ("It won't be submitted automatically until you generate again."). No button inside the notice: the one action is the existing button below. It is static text (not live); the Added section's live region speaks the change.
- **Clears** when the recorded set equals the current set (including after the Candidate reverts a change).
- **Never** shown for a frozen Application, or when there are no documents (no documents, nothing is stale: the Generate button already leads).

```
┌ ⓘ Your added facts changed after these documents were written.  │
│   Regenerate to use them.                                       │ C-AF-60
│   It won't be submitted automatically until you generate again. │ C-AF-61
└─────────────────────────────────────────────────────────────────┘
[ ↻ Generate again ]
```

### 6. "Submit with your added skills" panel (OD-7)

- **Goal**: confirm that a posting that was skipped on Match alone can be sent on the facts the Candidate added.
- **Primary action**: "Submit with your added skills" (**fixed**). It is the page's one filled button **only when** it is enabled and Generate again is not in play; otherwise it is outline.
- **Placement**: above the grid, after the stale notice and Generate button. Shown only when the Application Match is strong only with added facts and the Application is Editable.
- **Reading order**: heading `C-AF-62`; the two numbers (fixed labels `C-AF-80`, `C-AF-81`); "What lifted it" list (`C-AF-63`, one line per covering fact, skill-only marked `C-AF-82`); the action with its helper `C-AF-64`.
- **States**: ready, pending (`C-AF-65`), confirmed (static line `C-AF-66` plus the existing "Remove from queue" action, which is the undo), stale (button `aria-disabled`, reason `C-AF-67` beside it, described by it), voided (notice `C-AF-68` in place of the button's helper; button returns to the stale or ready state), error (inline `C-AF-58` with Try again), paused (button stays; the existing banner explains the pause, and the confirmed line says it waits).
- **No dialog.** The action is reversible through "Remove from queue" and the facts it relies on are on screen directly above it. See Open design questions 1.

```
┌ Strong match with your added facts ─────────── C-AF-62 ┐
│ Match with your Career Profile: 4/9                     │
│ With the facts you added: 7/9                           │
│ • Figma → "own the design system"      (skill only)     │
│ • Set up CI/CD at Acme → "ship via CI" (sentence)       │
│ [ Submit with your added skills ]                       │
│ Eve will submit it with the automatic queue.   C-AF-64 │
└─────────────────────────────────────────────────────────┘
```

### 7. Match panel (existing, extended)

When an Application has added facts, the Match panel shows two lines instead of one number: "Match with your Career Profile: {n}/{m}" and "With the facts you added: {n}/{m}" (both **fixed**), then "What your added facts cover" (`C-AF-83`): one line per covering fact, skill-only coverage marked `C-AF-82`. With no added facts, the panel is unchanged and shows one number. With facts that cover nothing, the second number equals the first and is shown (it states honestly that nothing changed). The Posting Match elsewhere is unchanged.

An Override line and a lift panel can both show; `C-AF-84` says the Override stays as the Candidate saw it.

### 8. Activation Gate sample review

- Header: when the sample's documents cite added facts (`tailored_document.added_facts.cited` is non-empty), a badge "Added skills used" (**fixed**, `C-AF-85`) after the status badge. Outline weight, info tone, icon `ListPlus`. Not shown otherwise (no "strong" badge for the normal case).
- Right column, above Eligibility: the same Added list, **read-only** (no Edit, Remove, Add), heading `C-AF-86`, with a line and link "Edit on the Application page" (`C-AF-87`). Rows show kind, role, used or not used.
- The Match panel there shows both numbers as above.
- Voided: if the facts change while a sample waits, an info line `C-AF-88` replaces the approve bar's helper and the sample returns to review. The existing approve and reject controls are unchanged.
- An Override never shows the badge.

### 9. Frozen state and unfreezing

Frozen means: submitted, marked manually completed, or an Uncertain Submission. The ATS card shows terms read-only, no checkboxes. The Added section shows the list read-only (no Edit, Remove, Add a sentence, no Add a fact button) and `C-AF-34` above it. The profile marker is a plain text line. Unfrozen after "not submitted": the same components re-render with controls; no extra banner. An Uncertain Submission shows `C-AF-34` as well.

## Screen and component inventory

| Screen/component | Purpose | Key elements | Notes |
|---|---|---|---|
| ATS card, tick list | Choose terms you have used | Group heading, `C-AF-2`, `C-AF-3`, checkbox rows, per-row profile checkbox, save bar, summary line | Extends `AtsScoreCard`; needs an `editable` flag and roles |
| Added for this job (section) | Show, add, edit, remove | `Section`, header action, count, frozen line, form, rows, empty, Outreach note | New. `id="added-facts"` |
| Added fact row | One fact | Text, kind (icon plus text), role, usage, profile marker, actions | Read-only variant for Frozen and the sample screen |
| Fact form | Add, edit, add a sentence | Textarea, count, helper, role select, two checkboxes, Save, Cancel, errors | Inline, no dialog |
| No-role state | Explain why sentences are off | `C-AF-43`, link to `/profile` | Ticks stay |
| Blocked alert action | Entry from the alert | One ghost button | `unsupported_terms` only |
| Stale notice | Documents out of date | Info alert | Above the Generate button |
| Lift panel | One-tap confirm | Numbers, covering list, action, helper | Voided and stale variants |
| Match panel lines | Two numbers, coverage | Fixed labels, list | Extends `MatchPanel` |
| Sample marker and list | Activation Gate | Badge, read-only list, link | Extends the sample review page |
| Live region | Announcements | One sr-only `role=status` in the Added section | Always mounted; also used by the ATS card |

## Feedback matrix

No toasts in this feature. Every outcome is visible in the record (the row moves, the list changes) or in the control, and field errors are never toasts (`DESIGN.md` rule 8). Announcements come from one live region.

| Event | Pattern | Tone / weight / icon | Announced | Recovery | Slot |
|---|---|---|---|---|---|
| Open the page, gap list loading | Skeleton rows (3) in place of the list | neutral | nothing | n/a | none |
| No ATS result yet | Empty note in the Added section | neutral, plain, `Info` | nothing | Add a fact | `C-AF-21` |
| Tick a term | Row checked, sub-row and save bar appear | none | the count after 600 ms of no change, polite | Untick | `C-AF-4` |
| Save ticks, pending | Button "Adding…", boxes `aria-disabled` | outline, `LoaderCircle` | nothing | none | `C-AF-47` |
| Save ticks, success | Rows leave the gap list, appear in Added, summary updates | in-record change | `C-AF-70` (one or many) | Remove from the Added list | `C-AF-70` |
| Save ticks, partial (profile draft full) | The fact rows show the note; the others show nothing | info, plain, `Info` | `C-AF-29` | None needed (it is on this job) | `C-AF-29` |
| Save ticks, already in the profile | Row shows `C-AF-30` | info, plain | `C-AF-30` | none | `C-AF-30` |
| Save ticks, refused (term gone, over the ceiling) | List-level inline alert above the save bar, ticks kept | destructive text, `CircleAlert`, strong | the message | Untick or reload | `C-AF-51`, `C-AF-52` |
| Save ticks, network or server failure | Inline alert with "Try again" | destructive text, `CircleAlert` | the message | Try again | `C-AF-58` |
| Conflict (changed elsewhere) | Inline alert, list reloads, typed text kept | warning text, `TriangleAlert` | the message | Review the list, save again | `C-AF-57` |
| Form field errors | Under the field, `aria-invalid`, focus to first | destructive text, `CircleAlert` | the message | Edit | `C-AF-50` to `C-AF-56` |
| One-liner limit reached | "Add a fact" and "Add a sentence" stay enabled (amended at design review [6b]: the form opens and the save is refused with `C-AF-55`), line under the count | info, plain, `Info` | `C-AF-55` once | Remove one | `C-AF-55` |
| Skill ceiling | List-level message | as above | the message | Untick | `C-AF-52` |
| Add or edit success | Form closes, row appears or updates, focus to the row's first action | in-record change | `C-AF-71` | Edit, Remove | `C-AF-71` |
| Remove | Row disappears, focus to the next row's first action (or the Add button), term returns to the gap list | none | `C-AF-72` | Add again (no undo, PRD 4.1) | `C-AF-72`, `C-AF-37` |
| Documents become stale | Stale notice appears; ATS score marked stale | info, outline, `Info` | `C-AF-60` once, via the live region | Generate again | `C-AF-60`, `C-AF-15` |
| Generate again | Existing patterns (spinner on button, writing line, existing error toast `C-ERR-2`) | unchanged | existing | existing | existing |
| Frozen, or goes busy while open | Controls drop out; line replaces them; typed text in an open form is kept with an inline note and Save is `aria-disabled` | info, plain, `Info` | `C-AF-34` or `C-AF-35` | Wait, or none | `C-AF-34`, `C-AF-35` |
| Alert entry opened | Form opens, focus in text, helper names the term | none | `C-AF-69` | Cancel | `C-AF-41`, `C-AF-69` |
| Lift panel appears | Panel with numbers and action | info, outline | `C-AF-62` once | n/a | `C-AF-62` |
| Confirm, pending | Button "Confirming…" | outline, `LoaderCircle` | nothing | none | `C-AF-65` |
| Confirm, success | Panel shows confirmed line and "Remove from queue" | plain, success by icon and text only (`Check`), no filled green | `C-AF-66` | Remove from queue | `C-AF-66` |
| Confirm refused (stale, below threshold, frozen) | Inline line under the button | info, plain | the line | Generate again | `C-AF-67` |
| Confirm voided | Panel returns to ready or stale with notice | warning text, `TriangleAlert`, strong enough to act | `C-AF-68` | Generate again, confirm again | `C-AF-68` |
| Confirm network failure | Inline alert with Try again | destructive text | `C-AF-58` | Try again | `C-AF-58` |
| Sample marked | Badge in header | outline, info, `ListPlus` | read as part of the page's heading block | none | `C-AF-85` |
| Sample voided | Info line replaces approve helper | warning text | `C-AF-88` | Review again | `C-AF-88` |

## Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Skill only (fact kind) | plain | neutral | `Tag` | A settled fact about the record. Plain neutral is right: it is a secondary label |
| Sentence (fact kind) | plain | neutral | `TextQuote` | Same |
| Used in the documents | plain | neutral | none | Meta text only |
| Not used in the documents yet | plain | neutral | none | Meta text only. Not a warning: a fact may legitimately go unused |
| Also in Career Profile v{n} / draft | plain | neutral | `BookCheck` | A convenience marker, not an action |
| Stale documents | outline | info | `Info` | The Candidate must act (regenerate), but nothing is lost |
| Confirmed with added skills | plain | success (icon and text) | `Check` | Settled; the record shows it |
| Confirmation cleared | strong | warning | `TriangleAlert` | The Candidate must act again before it goes out |
| Added skills used (sample) | outline | info | `ListPlus` | A fact the reviewer needs; not an error |
| Frozen line | plain | neutral | `Lock` | Nothing to do; explains missing controls |

Cobalt appears only on focus rings and the one filled button. No filled status colour.

## Copy slots

Voice rules (deck): Eve is the actor; the Candidate is never the subject of a failure; plain nouns the Candidate already knows (Career Profile, facts, documents); no "AI", "model", "validator", "fact id", "kind"; no apology, no alarm, no em dash. Never aspirational wording ("learn", "familiar"). Placeholders: `{term}` the posting term as worded, `{n}` and `{m}` counts, `{version}` a profile version number, `{role}` "title at employer", `{fact}` the added fact text, `{kind}` document name.

Budgets: heading 8 words or fewer; body 25 or fewer, except where marked; field errors 14 or fewer; buttons 5 or fewer. Fixed strings are not reworded. Slots with a plural take `.one` and `.other`.

| # | ID and key | Location | Purpose | Constraints | Placeholders | Spec |
|---|---|---|---|---|---|---|
| 1 | `C-AF-1` `ats.gaps.label` | ATS card group heading | Name the gap list. Existing label "Not in your profile" is kept | Fixed (existing). Count added by code | `{n}` | AC 1.1 |
| 2 | `C-AF-2` `ats.gaps.hint` | Under heading | Say ticking means "I have used this" | 8 words | none | AC 1.1, 3.1 |
| 3 | `C-AF-3` `affirm.text` | ATS card and form, label of the affirmation checkbox, and muted text in edit forms | The Affirmation: done in real work, a project or study; not a plan to learn | Meaning fixed by PRD 3.1; text 22 words or fewer | none | AC 3.1 |
| 4 | `C-AF-4` `ats.gaps.add.one` / `.other` | Save bar button | Add the ticked terms to this job | 5 words; plural | `{n}` | AC 1.2 |
| 5 | `C-AF-5` `ats.gaps.clear` | Save bar ghost button | Untick everything | 2 words | none | none |
| 6 | `C-AF-6` `saveToProfile.label` | Under each ticked row and in the form | The fact also goes to the Career Profile draft, and needs approval | Fixed meaning "Also add to my Career Profile (needs your approval)"; Copywriter may only adjust punctuation | none | AC 6.1 |
| 7 | `C-AF-7` `ats.gaps.row.profileHelp` | Sr-only on the per-row profile checkbox | Associates the box with its term | 8 words | `{term}` | AC 6.1 |
| 8 | `C-AF-8` `ats.gaps.moreTerms` | Only if the list is collapsed past 12 on mobile | Not used: the list is never collapsed | n/a (reserved, not rendered) | none | none |
| 9 | `C-AF-9` `ats.gaps.allAdded` | Gap list, when all terms are added | Say every missing term is added for this job | 10 words | none | AC 1.3 |
| 10 | `C-AF-10` `ats.added.summary` | ATS card, last line | List what was added here | 1 line; terms comma-joined; "and {n} more" after 5 | `{terms}`, `{n}` | AC 1.3 |
| 11 | `C-AF-11` `ats.added.summary.more` | Same | The overflow phrase | 4 words | `{n}` | none |
| 12 | `C-AF-12` `ats.added.manage` | Same | Link to the Added section | 4 words | none | none |
| 13 | `C-AF-13` `ats.gaps.frozen` | ATS card, Frozen | Say the list is read-only because the Application was sent | 12 words | none | AC 4.2 |
| 14 | `C-AF-14` `ats.gaps.busy` | ATS card, busy | Say to wait for documents | 12 words | none | AC 4.4 |
| 15 | `C-AF-15` `ats.stale` | ATS card, under the score | The score is from before the added facts | 12 words | none | AC 1.3 |
| 16 | `C-AF-16` `added.heading` | Section | Name the section | Fixed "Added for this job" | none | AC 1.3 |
| 17 | `C-AF-17` `added.description` | Section | They are things you have really done, used for this job only | 25 words | none | OD-1 |
| 18 | `C-AF-18` `added.add` | Header action | Open the free-entry form. Fixed "Add a fact" | Fixed | none | AC 2.2 |
| 19 | `C-AF-19` `added.count` | Under the description | One-liners used of 10 | Pattern "{n} of 10 sentences"; tabular figures | `{n}` | AC 1.7 |
| 20 | `C-AF-20` `added.empty.withGaps` | Empty state | Nothing added yet; tick on the score card or add a fact | 18 words | none | AC 1.5 |
| 21 | `C-AF-21` `added.empty.noList` | Empty state when there is no ATS result | The posting terms are not known yet; generate to see them, or add a fact now | 22 words | none | AC 1.5, OD-14 |
| 22 | `C-AF-22` `added.kind.skillOnly` | Row meta | Fixed "skill only" | Fixed | none | AC 1.3 |
| 23 | `C-AF-23` `added.kind.oneLiner` | Row meta | A fact with a sentence | 2 words | none | AC 2.1 |
| 24 | `C-AF-24` `added.role` | Row meta | The role it prints under | "at {role}" | `{role}` | AC 2.1 |
| 25 | `C-AF-25` `added.term` | Row meta | The posting term it answers | 4 words | `{term}` | AC 1.2 |
| 26 | `C-AF-26` `added.used` | Row meta | It is cited in the current documents | 5 words | none | AC 5.10 |
| 27 | `C-AF-27` `added.unused` | Row meta | It is not cited in the current documents | 7 words | none | AC 5.10 |
| 28 | `C-AF-28` `added.inProfile` | Row meta | Fixed "also in Career Profile version {n}" once approved; a variant for a draft | Fixed (approved); draft variant 6 words | `{version}` | AC 6.5 |
| 29 | `C-AF-29` `added.profilePartial` | Row note | Fixed "Saved to this job only: your Career Profile draft is full." | Fixed | none | AC 6.3 |
| 30 | `C-AF-30` `added.profileDuplicate` | Row note | It is already in your Career Profile | 8 words | none | AC 6.4 |
| 31 | `C-AF-31` `added.action.edit` | Row | Edit | 1 word; sr-only context `{fact}` | `{fact}` | AC 4.1 |
| 32 | `C-AF-32` `added.action.addSentence` | Row (skill-only) | Add a sentence | 3 words | `{term}` | AC 1.4 |
| 33 | `C-AF-33` `added.action.remove` | Row | Remove | 1 word; sr-only context | `{fact}` | AC 4.1 |
| 34 | `C-AF-34` `added.frozen` | Section, Frozen | The Application was sent, so facts can't change | 14 words | none | AC 4.2 |
| 35 | `C-AF-35` `added.busy` | Section, busy | Wait until the documents finish | 12 words | none | AC 4.4 |
| 36 | `C-AF-36` `added.outreachNote` | Under the list | Texts you copy to send are written from your Career Profile only | Meaning fixed by PRD 8.2 | none | AC 8.2 |
| 37 | `C-AF-37` `added.remove.profileNote` | Under Remove | Removing it here doesn't remove it from your Career Profile | 12 words | none | AC 6.6 |
| 38 | `C-AF-38` `form.title.add` / `.addSentence` / `.edit` | Form title | Name the mode | 3 words each | none | AC 2.2, 1.4, 4.1 |
| 39 | `C-AF-39` `form.text.label` | Form label | What you did | 3 words | none | AC 2.1 |
| 40 | `C-AF-40` `form.text.helper` | Under the field | What to write and one example. Example: "Set up GitHub Actions CI/CD at Acme" | 25 words | none | AC 2.6 |
| 41 | `C-AF-41` `form.text.helper.term` | Under the field when opened from the alert | Fixed "The documents mentioned {term}. If you have done this, say what you did." | Fixed | `{term}` | AC 2.7 |
| 42 | `C-AF-42` `form.role.label` | Label | Role | 1 word | none | AC 2.1 |
| 43 | `C-AF-43` `form.role.none` | Replaces the form when there is no role | A role is needed in the Career Profile first; sentences print under a role; ticks still work | 25 words; link label "Go to Career Profile" | none | AC 2.4 |
| 44 | `C-AF-44` `alert.addFact.term` | Blocked alert button | Fixed "Add a fact about {term}" | Fixed; terms over 32 characters are shown in full, wrapped | `{term}` | AC 2.7 |
| 45 | `C-AF-45` `alert.addFact.noTerm` | Blocked alert button when no term is listed | "Add a fact" | 3 words | none | AC 2.7 |
| 46 | `C-AF-46` `form.role.placeholder` | Select placeholder | Choose a role | 3 words | none | AC 2.1 |
| 47 | `C-AF-47` `form.save` / `.saving` / `.cancel` | Form and save bar buttons | "Add fact", "Adding…", "Cancel" and edit variants "Save", "Saving…" | 2 words each | none | none |
| 48 | `C-AF-48` `form.count` | Under the field | "{n} of 300" | Numbers only plus "of" | `{n}` | AC 2.5 |
| 49 | `C-AF-49` `form.chip.term` | In "add a sentence" mode | Shows the term being written about | 4 words | `{term}` | AC 1.4 |
| 50 | `C-AF-50` `error.text.empty` | Field error | Say to write what you did | 8 words | none | AC 2.5 |
| 51 | `C-AF-51` `error.term.notInList` | List error | The term is no longer a gap for this job; list refreshed | 14 words | `{term}` | AC 1.2 |
| 52 | `C-AF-52` `error.limit.skills` | List error | The ceiling of 40 skill-only facts | 14 words | none | AC 1.7 |
| 53 | `C-AF-53` `error.aspiration` | Field error | Fixed "Write only what you have done." | Fixed | none | AC 3.3 |
| 54 | `C-AF-54` `error.mustName` | Field error | Fixed "Say what you did with {term}." | Fixed | `{term}` | AC 2.3 |
| 55 | `C-AF-55` `error.limit.oneLiner` | Form and count line | Names the limit of 10 sentences | 14 words | none | AC 1.7 |
| 56 | `C-AF-56` `error.text.tooLong` | Field error | Over 300 characters, with the count | 12 words | `{n}` | AC 2.5 |
| 57 | `C-AF-57` `error.conflict` | Inline alert | The list changed; it is refreshed; check and try again | 20 words | none | AC 4.5 |
| 58 | `C-AF-58` `error.network` | Inline alert, with "Try again" | It wasn't saved; nothing was lost; try again. Used for ticks, add, edit, remove, confirm | 16 words | none | none |
| 59 | `C-AF-59` `error.fields` (set) | Field errors | Distinct short messages for: contact detail in text; duplicate fact; role required; affirmation required; text duplicates another fact; the three states the API refuses (frozen, busy, not found) | 14 words each; each its own key (`error.contact`, `error.duplicate`, `error.role`, `error.affirm`, `error.frozen`, `error.busy`, `error.gone`) | none | AC 2.5, 3.2, 4.2, 4.4, 1.9 |
| 60 | `C-AF-60` `stale.notice` | Stale notice | Fixed "Your added facts changed after these documents were written. Regenerate to use them." | Fixed | none | AC 5.6 |
| 61 | `C-AF-61` `stale.queue` | Stale notice, second line | It won't be submitted automatically until you generate again | 12 words | none | AC 5.7 |
| 62 | `C-AF-62` `lift.title` | Lift panel heading | Strong match with your added facts | 6 words | none | AC 7.6 |
| 63 | `C-AF-63` `lift.covers.heading` | Lift panel | What lifted it | 4 words | none | AC 7.4 |
| 64 | `C-AF-64` `lift.action.helper` | Under the action | Says it joins the automatic queue; no new documents | 15 words | none | AC 7.6 |
| 65 | `C-AF-65` `lift.action` / `.pending` | Button | Fixed "Submit with your added skills"; "Confirming…" | Fixed; pending 1 word | none | AC 7.6 |
| 66 | `C-AF-66` `lift.confirmed` | Panel, after confirm | Confirmed; Eve submits it with the automatic queue | 14 words | none | AC 7.6 |
| 67 | `C-AF-67` `lift.staleReason` | Under the disabled button | Generate again first, so the documents match | 10 words | none | AC 7.6, 5.7 |
| 68 | `C-AF-68` `lift.voided` | Panel notice | The confirmation was cleared because facts changed; generate again and confirm again | 20 words | none | AC 7.7 |
| 69 | `C-AF-69` `announce.formOpened` | Live region | Form opened from the alert for `{term}` | 8 words | `{term}` | AC 2.7 |
| 70 | `C-AF-70` `announce.added.one` / `.other` | Live region | "{n} skill added to this job" | 8 words; plural | `{n}` | AC 1.2 |
| 71 | `C-AF-71` `announce.saved` | Live region | A fact was added, or updated | 5 words | none | AC 2.2, 4.1 |
| 72 | `C-AF-72` `announce.removed` | Live region | A fact was removed; term is back in the list when it was a gap term | 10 words | `{term}` | AC 4.1 |
| 73 | `C-AF-73` `announce.ticks` | Live region | "{n} terms ticked" | 4 words | `{n}` | none |
| 74 | `C-AF-74` `ats.gaps.row.sr` | Sr-only per row | "{term}, I have used this" | 6 words | `{term}` | AC 3.1 |
| 75 | `C-AF-75` `form.region.label` | Accessible name of the form | The form's name per mode | 4 words | none | none |
| 76 | `C-AF-76` `added.list.label` | Accessible name of the list | Facts added for this job | 5 words | none | none |
| 77 | `C-AF-77` `ats.gaps.list.label` | Accessible name of the tick group | Terms not in your profile | 5 words | none | none |
| 78 | `C-AF-78` `added.row.meta.sr` | Sr-only prefix | "Kind", "Role", "Used" labels so the meta reads as a sentence | 3 words each | none | none |
| 79 | `C-AF-79` `added.noRole.sr` | Sr-only | Why "Add a sentence" is off | 8 words | none | AC 2.4 |
| 80 | `C-AF-80` `match.profile` | Match panel and lift panel | Fixed "Match with your Career Profile: {n}/{m}" | Fixed | `{n}`, `{m}` | AC 7.4 |
| 81 | `C-AF-81` `match.withAdded` | Same | Fixed "With the facts you added: {n}/{m}" | Fixed | `{n}`, `{m}` | AC 7.4 |
| 82 | `C-AF-82` `match.skillOnlyMark` | Coverage lines | Marks coverage that came from a skill-only fact | 3 words | none | AC 7.4 |
| 83 | `C-AF-83` `match.coverage.heading` | Match panel | What your added facts cover | 5 words | none | AC 7.4 |
| 84 | `C-AF-84` `match.override.note` | Match panel when an Override exists | The Override stays as you saw it; the facts now make it strong | 18 words | none | AC 7.8 |
| 85 | `C-AF-85` `sample.marker` | Sample review badge | Fixed "Added skills used" | Fixed | none | AC 7.9 (OD-16) |
| 86 | `C-AF-86` `sample.facts.heading` | Sample review list | Added facts in this sample | 5 words | none | AC 7.9 |
| 87 | `C-AF-87` `sample.editLink` | Sample review | Edit on the Application page | 5 words | none | AC 7.9 |
| 88 | `C-AF-88` `sample.voided` | Sample review | The facts changed; this sample needs a new review | 14 words | none | AC 7.9 |
| 89 | `C-AF-89` `evidence.addedFacts` | Submission evidence card | "Added facts used" heading and rows for the sent Application | 4 words | none | AC 5.10, 9.5 |

Count: 89 IDs. Rendered strings only; structure not worded (keys of the form `error.*` in slot 59 are seven separate keys). Reused and not new: "Generate again", "Remove from queue", "Profile version {n}", the existing blocked-alert strings, existing Match strings, `C-ERR-2`.

## Interaction patterns

- **Loading.** Section and card render with the page's skeleton behaviour. A mutation never replaces the list with a skeleton: the row being saved shows `aria-busy` and keeps its text. Optimistic rows are **not** used: a fact is added only after the server accepts it, because the server decides duplicates, limits and the Affirmation.
- **Empty.** First run is `C-AF-20` or `C-AF-21`. There is no zero-results case.
- **Ticking.** Selection is local until Add. Leaving the page or navigating away discards ticks silently, as for any unsaved selection: nothing is stored on tick. Ticks survive a failed save and a refreshed list; a term that is no longer a gap is unticked with `C-AF-51`.
- **Motion.** Rows moving from the gap list to the Added list do not animate. The sub-row under a ticked term and the form open and close with an opacity change, 150ms ease-out `cubic-bezier(0.25, 1, 0.5, 1)`, none under reduced motion. Press feedback is the existing `DESIGN.md` scale. No celebration.
- **Real-time.** The page refetches after each mutation and while generating (existing). A refetch never moves focus or scroll.
- **Destructive.** Remove has no confirmation (PRD 4.1) and no undo. The lift confirmation is undone by "Remove from queue". Cancel with typed text discards without asking.
- **Focus.** After Add fact or Save, focus goes to the row's first action. After Remove, to the next row's first action, else "Add a fact". After save of ticks, to the Added section heading link if followed, else it stays on the Add button which becomes absent: focus then goes to the group heading. After Cancel, to the control that opened the form.

## Style decisions

**Per DESIGN.md.** No new tokens, colours, radii, components or breakpoints. Used: `Section` (ledger rule), `SectionNote` (form fill, empty fill), `Alert`, `Checkbox`, `NativeSelect`, `Textarea`, outline and ghost `Button` at `size sm`, `Badge` outline. Icons are Lucide: `Tag`, `TextQuote`, `BookCheck`, `ListPlus`, `Lock`, `Info`, `CircleAlert`, `TriangleAlert`, `Check`, `LoaderCircle`. One filled button per view: Generate documents when it leads; the lift action when it is the page's one next step; never both.

## Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Gap term row | A 60 character term, no spaces | n/a | 40 terms | n/a | Label wraps (`overflow-wrap:anywhere`); row grows; two columns at `sm` collapse to one when any term is over 28 characters. 40 rows are listed in full, no virtualisation, no "show more" |
| Added row text | 300 characters, a 40 character unbroken name, non-Latin, line breaks collapsed | n/a | 10 sentences and 40 skills | Role deleted from the profile version (cannot happen for a sent Application; keeps its version) | Text in `<bdi>`, escaped, wraps, no clamp. Rows are at most 3 lines before meta; the text itself is not clamped |
| Role select option | "{title} at {employer}" of 120 characters | No role: `C-AF-43` | 30 roles | Employer or title missing: show the part that exists | The native select truncates its own display only; the option text is never cut in the list or the row meta, where it wraps |
| Count and limit | "300 of 300" | hidden until typing | "10 of 10 sentences" | n/a | Never coloured; disabled state states the reason |
| Match numbers | n/m with m of 3 digits | no added facts: one number | n/a | Application Match not computed yet: the second line is absent | Tabular figures |
| Coverage list | A 200 character responsibility | none | 20 lines | n/a | Wraps; at most 3 lines per item, then the item is not clamped but its fact is named first |
| Blocked alert button | 120 character term | no term: `C-AF-45` | n/a | n/a | Button wraps, full width at 375px, left-aligned text |
| Stale and lift notices | Longest slot text | n/a | n/a | Application Match missing: the lift panel is absent, not empty | Wrap |
| Frozen sample list | 40 facts | no facts: marker absent | n/a | n/a | Read-only rows only |

## Accessibility requirements

- **Landmarks.** The Added section is a labelled `region` (h2 `C-AF-16`). The ATS card keeps its `section` with `aria-labelledby`. The lift panel is a `region` labelled by `C-AF-62`.
- **Tick group.** The list is a `<fieldset>` with a `<legend>` (`C-AF-77`), or `role=group` labelled by the heading; each row is a real checkbox with a `<label>` that contains the term. The affirmation and hint are `aria-describedby` on the group. The per-row profile checkbox is a separate checkbox with its own label (`C-AF-7`) and is in the tab order only when its row is ticked.
- **Form.** `<form>` with a name (`C-AF-75`); text is a `<label>`ed textarea with `aria-describedby` = helper, count, error. `aria-invalid` only after a refusal. Role is a native select. Affirmation and profile boxes are real checkboxes. Save and Cancel are buttons; pending is `aria-disabled`.
- **Keyboard.** Tab order: ATS card tick list in DOM order, save bar, summary link; Added section header action, form fields, buttons, then each row's actions; blocked alert action; lift action. Space toggles checkboxes. Enter in a single-line control does nothing special; Enter in the textarea inserts a newline; Save is a button. Escape closes a form with no typed text and returns focus.
- **Focus management.** Never lost: pending and busy buttons are `aria-disabled`, not `disabled`. After remove, after save, and when the page goes Frozen with a form open: focus rules above; a Frozen page leaves focus on the form's heading with `C-AF-34` read. The alert action focuses the text field and the form scroll uses `scroll-mt-20` (WCAG 2.4.11).
- **Live region.** One sr-only `role=status`, `aria-live=polite`, `aria-atomic`, always mounted in the Added section, cleared then set so repeats are announced. One message per event (`C-AF-69` to `C-AF-73`). Field errors use `role=alert` with focus moved beside them. The stale notice, frozen and busy lines are static; the live region speaks their appearance once.
- **Labels in names.** Row actions: visible label first, then sr-only context (`Edit, Set up GitHub Actions…`), so the accessible name contains the visible label (WCAG 2.5.3).
- **Contrast and targets.** Meta and helper text at least 4.5:1 (`--muted-foreground` and `--*-text` shades). Checkbox hit areas grow to 44px on coarse pointers (the shared checkbox already extends its target); the row is the click target. Native select and buttons 40 to 44px on coarse pointers; adjacent targets at least 8px apart.
- **Colour is never the only signal.** Kind labels have an icon and text; errors have an icon and text; the count is a number; the marker is an icon and text.
- **Motion, text spacing, zoom.** Reduced motion honoured. No fixed heights. Reflow at 320 CSS px with no horizontal scroll. Forced colours: the form fill gets a 1px border.
- **Untrusted text.** Fact text and terms render as escaped text nodes in `<bdi>`, never as HTML (PRD 9.4).

## Responsive behavior

No shell, grid or breakpoint change. Composed inside the existing template.

| Width | Behaviour |
|---|---|
| **375px** (gutter 16px) | One column. ATS card tick list is one column; rows at least 44px; sub-row under the ticked term. Save bar buttons wrap under each other below 360px; Add is full width. Added section follows Answers used. Form fields are full width; role select is the native picker; checkboxes wrap their labels. Row actions sit on one line, wrapping if the labels are long. The lift panel and stale notice are full width. Sample review: single column; the badge wraps under the status badge |
| **768px** | One column; form, rows and tick list capped at 72ch. Tick list in two columns from `sm` (640px) |
| **1280px** (xl) | ATS card in the left column (about 660px) with a two-column tick list. Added section first in the right column (about 405px). Lift panel and stale notice above the grid at content width. Sample review mirrors the same column placement |

Nothing is hidden at a breakpoint.

## Open design questions

1. **No dialog for "Submit with your added skills."** OD-7 says "one-tap". The role file says a consequential action gets a confirmation dialog. Default used: no dialog, because the facts that caused it are on screen directly above the button and "Remove from queue" undoes it. If the owner wants a dialog, add one overlay (title "Submit with your added skills", body lists the facts) and slots for it. Needs a product-owner decision.
2. **One place to write a sentence.** A sentence is added from the Added list (Add a sentence), not from the tick list. This costs one extra tap for a term the Candidate wants to write about, and keeps one form. Alternative: let a ticked row expand "Add a sentence" before save. Recommended: keep as written; revisit after use.
3. **Amends FEAT-0009's "the alert holds no actions".** One ghost button is added to the blocked alert (PRD 2.7). Confirm that this amendment of that spec's rule is intended.
4. **Where the stale and lift blocks sit.** Both are above the grid, beside Generate again. On a long page at 375px they are near the top, which is intended; if they push the Documents too far down, move the lift panel into the Added section. Not blocking.
5. **Sample marker only for a lifted sample.** A sample strong on the Career Profile alone shows no marker (PRD 7.9, gherkin).
6. **Added-fact summary on the ATS card duplicates the section.** Kept as one line only so the card's effect is visible at 375px without scrolling. Cut if it feels redundant at 1280px.

## BLOCKER lines

- `BLOCKER[architect]`: the ATS card needs from the contract: a per-Application `editable` and `frozen` flag and a `busy` reason, the list of Career Profile roles for the version in use (id, title, employer), the added facts with kind, role, gap term, used-in-documents flag, "also in profile" marker (draft or version), and a stale flag. Without them the web cannot hide controls or show used and stale states.
- `BLOCKER[architect]`: the Match panel needs both numbers, the covering list with a skill-only marker, and a "strong only with added facts" flag for the sample review and the lift panel; the lift panel also needs confirmed, voided and stale states.
- `BLOCKER[architect]`: the blocked alert needs to know whether to show the action (cause, Editable, not busy) and the first listed term; confirm it comes from fields already sent.
- `BLOCKER[copywriter]`: 89 slots (`C-AF-1` to `C-AF-89`), about 20 of them fixed by the PRD. Slot 59 is seven keys. Slot 8 is reserved and is not rendered.

## TL;DR for downstream agents

- **Surfaces**: the ATS card's "Not in your profile" list becomes tickable (multi-select, one shared "I have done this" affirmation, a per-term "Also add to my Career Profile" checkbox, an "Add n skills to this job" bar); a new first-in-right-column section **Added for this job** (rows with edit, add a sentence, remove; inline free-entry form with sentence, role dropdown, affirmation and profile checkbox); a stale notice and the lift panel above the grid; one new button in the blocked alert for `unsupported_terms`; two Match numbers; a marker and read-only list on the Activation Gate sample.
- **Primary actions**: "Add n skills to this job" (outline), "Add a fact" (outline), the existing Generate again, and "Submit with your added skills" (filled only when it is the page's one next step).
- **Feedback**: no toasts. Rows move in the record, one live region announces, field errors are inline, conflict and network errors are inline alerts with recovery. Frozen and busy states remove controls and say why. The stale notice names the one action, Generate again.
- **Limits**: 10 sentences shown as "n of 10 sentences", 300 characters counted, 40 skill-only ceiling as a list message, aspiration and naming rules as fixed field messages. A sentence is written only from the Added list.
- **Open questions**: no dialog on the one-tap confirm (decision needed); the alert-action amendment to FEAT-0009; the extra tap for a sentence. Contract needs are in the BLOCKER lines. 89 copy slots for the Copywriter.
