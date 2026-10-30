# EPIC-0009 Design Spec: Explanatory help (inline line + (i) popover)

Inputs: `prd.md` (owner accepted every Recommended answer), `scope.md`, DESIGN.md, current UI at base 91109b4. Pattern: an always-visible help line, plus one (i) button that opens a popover with the longer "why". Nothing opens on hover.

### UX flows

Prerequisite: signed-in Candidate. No auth or permission change.

**F1. Verify a board (S1, stories 1–2).** 1. On `/sources`, she activates "Mark verified" on a row or in the refusal. 2. The dialog opens with focus on the date field (unchanged). Under the title she reads C-EH-VERIFY-DESC. Under the basis field she reads C-EH-VERIFY-BASIS-HELP. 3. Optional: she activates (i) after the description. The popover opens and focus moves into it. She reads it, then closes it with Escape, the close button or a click outside. Focus returns to (i). Her typed date and basis are unchanged, and the dialog stays open. 4. She submits. Validation and the payload are unchanged.
*Failure:* she submits an empty basis. The existing C-VAL-SRC-1 error shows under the help line and the basis field takes focus. The help line stays visible above the error.

**F2. Understand the Enabled refusal (S2, story 3).** 1. Under "Remote-job boards" she reads C-EH-SRC-HELP. 2. Optional: (i) opens the section popover (C-EH-SRC-WHY-*). 3. She toggles Enabled on a Not verified board. The revised C-SRC-3 shows under the row with `role="alert"`, linked to the switch, followed by the existing "Mark verified" action, which leads to F1.

**F3. Understand LinkedIn limits (S3, stories 4–5).** 1. On `?view=hiring`, directly under the tabs and before any section, she reads C-EH-HIRING-LINE. It shows in every links state. 2. She activates (i). The popover lists the reason and three ways in. 3. She activates a "Go to …" link. The popover closes, the page scrolls to that section, and focus lands on its heading. The URL keeps `?view=hiring` and `family`.
*Failure:* none possible. The help reads no data and sends no request (AC-17).

### References

Mobbin searches: "info icon popover explaining a setting", "form dialog with field help text and example" (web).

| Screen | Reference | Adopt | Reject |
|---|---|---|---|
| S1, S2 trigger | [AirOps, Mention Extraction](https://mobbin.com/screens/d47664f5-ff95-4e10-9dd3-3beedf65c371) | Small muted (i) right after the text it explains | Hover-only tooltip behaviour |
| S2 help line | [Mercury, Insights settings](https://mobbin.com/screens/e88f1daf-83bf-4645-a1de-c932788f2ac5) | One muted line under each setting title saying what it does | Boxed row cards (DESIGN.md ledger rule) |
| S1 description | [Voicenotes, Notion dialog](https://mobbin.com/screens/0de37ddf-218e-43d6-a6b4-42dca7c247c1) | One-sentence purpose line under the dialog title | Centered text; "help article" link (no docs route, PRD backlog) |
| S1 field help | [incident.io, Help text field](https://mobbin.com/screens/c2ec8042-ffe3-46c0-85ae-d1acfad6f5b7) | Help line placed tight to its field | Rich-text editor |
| S3 line | [Square, passcodes](https://mobbin.com/screens/9dd1985f-1031-4bc8-a53b-9b0f3a79ad34) | Plain lead line before options; numbered ways | Illustration and tabs |

### Shared component: HelpPopover (trigger + popover)

The same composition is used on all three surfaces. It composes `shared/ui/popover.tsx` and `Button`. Its location is the Architect's call (PRD Q4).

**Placement rule (all surfaces):** the (i) follows the always-visible line it expands. It is a **sibling** of that line, never inside it. Row: `flex items-start gap-1`. The text block is `min-w-0 flex-1` and the trigger is `shrink-0`. This keeps the button's name out of `aria-describedby` text and keeps the trigger out of `<label>` and `<h2>`.

**Trigger**
- `PopoverTrigger render={<Button variant="ghost" size="icon-sm" />}`, `type="button"`.
- Icon: lucide `Info`, 16px, `aria-hidden`, `text-muted-foreground`. On hover or `aria-expanded=true`, the icon is `text-foreground` on `bg-muted`. The open state stays visibly pressed.
- Size: 28px on fine pointers (passes WCAG 2.5.8), 40px on coarse pointers (`pointer-coarse:size-10`, DESIGN.md:64).
- The trigger must not grow the line. Add a negative vertical margin of (target − line-height)/2: `-my-1` fine, `pointer-coarse:-my-2.5`. Align with the first text line. The trigger never wraps below the text.
- Accessible name: the per-surface `*-WHY-TRIGGER-SR` slot as `aria-label`. The pattern is "Why …" so the name says what it explains (AC-13). `aria-expanded` and `aria-haspopup` come from Base UI. It opens on click, tap, Enter or Space. There is no `openOnHover`.
- Focus ring: Button default `focus-visible:ring-3 ring-ring/40` plus `border-ring` (cobalt). There is no press scale: the Button already skips `aria-haspopup`.

**Popover**
- `PopoverContent side="bottom" align="start" sideOffset={6} collisionPadding={16}`. Base UI flips it to top when there is no room.
- Width `w-[min(22rem,calc(100vw-2rem))]` (352px desktop, 343px at 375). Padding 0. Sections pad themselves.
- Max height `min(30rem, var(--available-height))`. Layout: `flex flex-col`. The header is pinned and the body is `overflow-y-auto overscroll-contain`, so it scrolls inside, never the page.
- **Header** (overlay rule): `PopoverTitle` (Geist 14px/600, ≤6 words) and a ghost close button (`XIcon` 16px, 28px / coarse 40px, `aria-label` C-EH-POPOVER-CLOSE) on one row. Padding `py-2.5 pl-3.5 pr-2`, `border-b` divider, no description in the header.
- **Body**: `px-3.5 py-3 flex flex-col gap-2.5`, 14px/1.5 foreground. It holds short paragraphs (≤2 sentences each) and one `ul` (`list-disc pl-4 gap-1.5`). The disclaimer note sits last in 13px muted. There are no headings inside the body except the list lead-in (13px/500 muted).
- Semantics: Base UI popup `role="dialog"`, `aria-labelledby` the title. Non-modal.
- Focus: on open, initial focus goes to the popup container (`tabIndex=-1`), so the title is announced first. Tab reaches the close button and any links. On close, focus returns to the trigger, except after an S3 section link (see S3).
- Close: Escape, click or tap outside, the close button, or the trigger again. Inside the Mark verified dialog, Escape closes only the popover, and an outside click on the dialog closes only the popover (AC-14). Frontend proves this with a test.
- Motion: existing popover fade + zoom-95, 100ms. With reduced motion: `motion-reduce:animate-none` (instant). No slide.

### Screen blueprints

#### S1. Mark verified dialog
- **Goal:** record a dated permitted-use basis, knowing why. **Primary action:** "Mark verified" (unchanged).
- **Reading order:** 1. Title `Mark verified: {board}` (unchanged). 2. C-EH-VERIFY-DESC (`DialogDescription`), then (i) with name C-EH-VERIFY-WHY-TRIGGER-SR. 3. Date label and field (unchanged). 4. Basis label and textarea. 5. C-EH-VERIFY-BASIS-HELP (`FieldDescription id=…-basis-help`). 6. Error C-VAL-SRC-1 if shown. 7. Cancel, Mark verified.
- **Disclosure:** the (i) popover holds C-EH-VERIFY-WHY-* (why, 3 basis examples, note).
- The help line sits under the textarea and above the error, matching `verify-alert-source-dialog.tsx:157-166` (no counter). Textarea `aria-describedby="{help} {error?}"`. The description sits between the header and the date field, the same as the alert-feed dialog's `DialogDescription`. The header structure is unchanged (see Open design questions).

```
375px (dialog = viewport − 32)              1280px (sm:max-w-lg, 512px)
┌─────────────────────────────────┐         ┌──────────────────────────────────────────────┐
│ Mark verified: Remote OK     [×]│         │ Mark verified: Remote OK                  [×]│
│                                 │         │                                              │
│ C-EH-VERIFY-DESC wraps to   [i] │         │ C-EH-VERIFY-DESC, one or two lines …     [i] │
│ two or three muted lines        │         │                                              │
│                                 │         │ Verification date (Required)                 │
│ Verification date (Required)    │         │ [ 2026-10-30            ]                    │
│ [ 2026-10-30            ]       │         │ Basis for permitted use (Required)           │
│ Basis for permitted use (Req.)  │         │ ┌──────────────────────────────────────────┐ │
│ ┌─────────────────────────────┐ │         │ │                                          │ │
│ │                             │ │         │ └──────────────────────────────────────────┘ │
│ └─────────────────────────────┘ │         │ C-EH-VERIFY-BASIS-HELP (muted, with example) │
│ C-EH-VERIFY-BASIS-HELP, muted,  │         │ ! C-VAL-SRC-1 (only on error)                │
│ wraps; includes one example     │         ├──────────────────────────────────────────────┤
│ ! C-VAL-SRC-1 (only on error)   │         │                    [Cancel] [Mark verified]  │
├─────────────────────────────────┤         └──────────────────────────────────────────────┘
│ [Mark verified]   (full width)  │   Popover from [i]: below, align start, flips up if short;
│ [Cancel]                        │   rendered above the dialog (portal, z-50 after dialog).
└─────────────────────────────────┘
```

#### S2. Job Sources: Remote-job boards section
- **Goal:** enable boards she has verified. **Primary action:** none filled (unchanged).
- **Reading order:** 1. h2 "Remote-job boards". 2. Section `description` row: C-EH-SRC-HELP, then (i) with name C-EH-SRC-WHY-TRIGGER-SR. 3. Rows (unchanged text, AC-8). 4. On refusal: revised C-SRC-3 + "Mark verified" link-button (unchanged, `role="alert"`).
- **Disclosure:** one popover for the section, never per row (AC-6): C-EH-SRC-WHY-*.

```
375px                                       1280px (column max 1120)
Remote-job boards                           Remote-job boards
C-EH-SRC-HELP muted 13px,  [i]              C-EH-SRC-HELP, one line, max 60ch  [i]
wraps to two lines                          ──────────────────────────────────────────────────
─────────────────────────────               Remote OK                 [Mark verified] (○ ) Enabled
Remote OK                                   Remote-job board
Remote-job board                            ◌ Not verified
◌ Not verified                              C-SRC-3 (revised) Mark verified        ← red, role=alert
[Mark verified]  (○ ) Enabled               ──────────────────────────────────────────────────
C-SRC-3 (revised), destructive text,
max two lines. Mark verified
```

#### S3. Hiring view lead
- **Goal:** know what Eve can and cannot show from LinkedIn, and where to go instead. **Primary action:** none new (Check this job submit stays the only filled button).
- **Placement:** the first child of the Hiring `SectionStack`, above Hiring search links. It is plain, not a `Section` and not a `SectionNote`. This avoids a second Info-filled note stacked on C-HP-HINT. The links section then draws its hairline above itself (ledger rule). The text is 13px/1.45 muted, max 72ch, and it renders in every links state (AC-9). The Stack posts view is untouched (AC-12).
- **Reading order:** 1. Tabs (unchanged). 2. C-EH-HIRING-LINE, then (i) with name C-EH-HIRING-WHY-TRIGGER-SR. 3. Existing sections, unchanged.
- **Disclosure, popover body:** C-EH-HIRING-WHY-REASON (paragraph), lead-in C-EH-HIRING-WHY-WAYS, then `ul` of 3 items. Each item is text + in-page link: LINKS + LINKS-GO → `#hiring-search-links`; CHECK + CHECK-GO → `#check-this-job`; FEEDS + FEEDS-GO → `#hiring-alert-feeds`.
- **Link behaviour:** `<a href="#id">`. On click: preventDefault, close the popover with return-focus disabled (`finalFocus` false), then `focusSection(id)` on the next frame. The URL is untouched. Links are plain text links, `underline-offset-4`, 14px/500, and 40px tall on coarse pointers via `pointer-coarse:inline-flex min-h-10 items-center`.

```
375px                                       1280px
Stack posts   Hiring                        Stack posts   Hiring
              ‾‾‾‾‾‾                                      ‾‾‾‾‾‾
C-EH-HIRING-LINE muted, wraps    [i]        C-EH-HIRING-LINE, one or two lines, max 72ch  [i]
to 3–4 lines                                ─────────────────────────────────────────────────
─────────────────────────────               Hiring search links          Change job criteria
Hiring search links                         ⓘ C-HP-HINT … (ready only, unchanged)
(loading / error / no family / ready)       …
                                    ┌──────────────────────────────┐  popover 352px, below,
 popover 343px, align start →       │ C-EH-HIRING-WHY-TITLE    [×] │  align start
                                    ├──────────────────────────────┤
                                    │ C-EH-HIRING-WHY-REASON       │
                                    │ C-EH-HIRING-WHY-WAYS         │
                                    │ • LINKS … Go to search links │
                                    │ • CHECK … Go to Check this job│
                                    │ • FEEDS … Go to Alert feeds  │
                                    └──────────────── scrolls ─────┘
```

### Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| HelpTrigger | Opens the "why" | ghost icon button, `Info` | One per surface (3 total) |
| HelpPopover | Longer explanation | title + close, divider, scroll body | Non-modal, portal |
| S1 dialog additions | Purpose + basis guidance | `DialogDescription`, `FieldDescription` | Submit/validation unchanged |
| S2 section additions | Section rule + reason | description row, revised C-SRC-3 | Row states unchanged |
| S3 lead | LinkedIn limit + ways | plain line, popover with 3 links | Hiring view only |

### Feedback matrix

| Event | Pattern | Tone | Weight | Icon | Copy slot | Recovery |
|---|---|---|---|---|---|---|
| (i) activated | popover opens, focus to popup | neutral | — | `Info` | `*-WHY-TITLE`, body slots | Close / Esc |
| Popover closed (Esc, outside, ×, trigger) | popover closes, focus to (i) | neutral | — | — | — | — |
| Esc in popover inside S1 dialog | popover only closes; inputs kept | neutral | — | — | — | — |
| S3 "Go to …" link | popover closes, scroll, focus section heading | neutral | — | — | `*-GO` | — |
| Enable on unverified board | inline alert under row, linked to switch | destructive | plain text | — (unchanged) | C-SRC-3 (revised) | Mark verified |
| S1 submit missing field | inline field error (unchanged) | destructive | strong | (unchanged) | C-VAL-SRC-1 | fix field |
| S1 saved / failed | unchanged (existing toast/handling) | — | — | — | unchanged | — |

### Status map

No new status. Not verified (outline, `ShieldQuestionMark`), Verified (success, `ShieldCheck`) and the Remotive `Lock` reason are unchanged (AC-8).

### Copy slots

Keys follow `C-EH-*`, except the revised C-SRC-3. S1 and S2 strings live in `entities/job-source/model/copy.ts`; S3 strings live in `entities/stack-post/model/hiring-copy.ts` (AC-18). Every slot must avoid saying a board or Google Alerts is permitted, that Eve checked terms, or that this is legal advice (AC-19). Plain words; "Job Source", "Candidate" stay off screen except "Job Source" where existing copy uses it.

| ID | Surface | Type | Situation / condition | Intent | Budget | PRD/AC |
|---|---|---|---|---|---|---|
| C-EH-VERIFY-DESC | S1 | dialog description | Always, under title | Eve reads this board automatically every day, so its terms must allow that first; saving records that you checked | ≤25 words | S1, AC-1 |
| C-EH-VERIFY-WHY-TRIGGER-SR | S1 | aria-label | (i) button | "Why…" name: why this record is needed | ≤6 words | AC-13 |
| C-EH-VERIFY-WHY-TITLE | S1 | popover title | Popover open | Names the topic: why verify | ≤6 words | AC-3, AC-15 |
| C-EH-VERIFY-WHY-P1 | S1 | paragraph | Popover body 1 | Automated reading can break a site's terms; Eve reads a board only after this record exists | ≤30 words | S1 |
| C-EH-VERIFY-WHY-P2 | S1 | paragraph | Popover body 2 | The record keeps a dated trail of what you checked; it changes nothing beyond this board | ≤30 words | S1 |
| C-EH-VERIFY-WHY-EXAMPLES | S1 | list lead-in | Before examples | Introduces example bases | ≤4 words | S1 |
| C-EH-VERIFY-WHY-EX-1 | S1 | list item | Example | Format: terms or API page plus the section that allows it | ≤16 words | S1 |
| C-EH-VERIFY-WHY-EX-2 | S1 | list item | Example | Format: a written permission email (who, date) | ≤16 words | S1 |
| C-EH-VERIFY-WHY-EX-3 | S1 | list item | Example | Format: a public feed or API policy page | ≤16 words | S1 |
| C-EH-VERIFY-WHY-NOTE | S1 | note (13px muted) | Last in body | Examples are formats, not claims a board allows it; not legal advice; Eve doesn't check terms | ≤25 words | AC-19 |
| C-EH-VERIFY-BASIS-HELP | S1 | field help | Always, under basis | What to write (where you checked, what it says) with one short example | ≤25 words | S1, AC-2 |
| C-EH-SRC-HELP | S2 | section description | Always | Each board must be verified for permitted use before Eve reads it; "Mark verified" records that | ≤25 words | S2, AC-5 |
| C-EH-SRC-WHY-TRIGGER-SR | S2 | aria-label | (i) button | "Why…" name: why boards need verification | ≤6 words | AC-13 |
| C-EH-SRC-WHY-TITLE | S2 | popover title | Popover open | Names the topic | ≤6 words | AC-6 |
| C-EH-SRC-WHY-P1 | S2 | paragraph | Popover body 1 | The reason in more depth: daily automated reading must be allowed by each board's terms | ≤35 words | S2 |
| C-EH-SRC-WHY-P2 | S2 | paragraph | Popover body 2 | After verifying, you can enable the board; discovery reads it daily at 08:00 WAT | ≤30 words | S2, AC-6 |
| C-EH-SRC-WHY-NOTE | S2 | note | Last in body | Eve doesn't check the terms for you; this is your record, not legal advice | ≤20 words | AC-19 |
| C-SRC-3 (revised) | S2 | inline alert | Enable on unverified board | What to do plus why (Eve reads only verified boards), followed by existing "Mark verified" | ≤20 words, ≤2 lines at 375 | S2, AC-7, PRD Q1 |
| C-EH-HIRING-LINE | S3 | lead line | Always, all links states | Eve doesn't open or read LinkedIn, so it can't list matching LinkedIn posts by itself; here are the ways to find them | ≤28 words (over 25: it carries the limit and the way forward) | S3, AC-9 |
| C-EH-HIRING-WHY-TRIGGER-SR | S3 | aria-label | (i) button | "Why…" name: why Eve doesn't show LinkedIn posts | ≤8 words | AC-13 |
| C-EH-HIRING-WHY-TITLE | S3 | popover title | Popover open | Names the topic | ≤6 words | AC-10 |
| C-EH-HIRING-WHY-REASON | S3 | paragraph | Body 1 | LinkedIn's terms restrict automated access, so Eve makes no request to linkedin.com (fact, no interpretation) | ≤25 words | S3, PRD Q5 |
| C-EH-HIRING-WHY-WAYS | S3 | list lead-in | Before list | Introduces the three ways | ≤5 words | S3 |
| C-EH-HIRING-WHY-LINKS | S3 | list item | Item 1 | Search links open LinkedIn and Google searches in your own browser, where you're signed in | ≤22 words | S3 |
| C-EH-HIRING-WHY-LINKS-GO | S3 | link | After item 1 | Go to Hiring search links | ≤5 words | AC-11 |
| C-EH-HIRING-WHY-CHECK | S3 | list item | Item 2 | Paste the employer's application link from a post; Eve checks it with your usual rules | ≤22 words | S3 |
| C-EH-HIRING-WHY-CHECK-GO | S3 | link | After item 2 | Go to Check this job | ≤5 words | AC-11 |
| C-EH-HIRING-WHY-FEEDS | S3 | list item | Item 3 | Google Alerts sends snippets Google found; Eve reads them four times a day after you record permitted use; incomplete, not vetted | ≤35 words (over: four required facts) | S3, AC-10 |
| C-EH-HIRING-WHY-FEEDS-GO | S3 | link | After item 3 | Go to Hiring Alert feeds | ≤5 words | AC-11 |
| C-EH-POPOVER-CLOSE | S1–S3 | aria-label | Popover × | Close the popover | ≤2 words | AC-14 |

The existing C-HP-*, `stackPostsCopy`, C-SRC-2/4, C-VAL-SRC-1 and dialog labels are unchanged byte for byte.

### Interaction patterns

- Loading and empty: the help needs no data. S2 renders only when the Job Sources data has loaded, which is the existing skeleton behaviour. S3 renders immediately, including while the links section loads or errors.
- Motion: see Popover. There is no motion on the help lines. The S3 section link uses the existing `scrollIntoView`, which is instant under reduced motion because it uses the browser default.
- No destructive actions. No real-time updates.

### Style decisions

**Per DESIGN.md.** No new tokens. The trigger is muted ghost and turns cobalt only on the focus ring.

### Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Help lines | Copy at budget, 200% zoom, 320px | n/a | n/a | n/a | Wraps, `text-pretty`, no horizontal scroll; trigger stays top-right of the text |
| Popover body | Copy at max budget, short viewport (e.g. 375×560 with keyboard) | n/a | n/a | n/a | Height capped at the available height; body scrolls, header pinned; flips to top |
| S1 title | Very long board name | n/a | n/a | n/a | Existing wrap; the description row is unaffected |
| C-SRC-3 | ≤2 lines at 375 | n/a | 4 boards refused in turn | n/a | One refusal at a time (existing state) |

### Accessibility requirements

- Keyboard: Tab → (i) → Enter/Space opens. Focus goes to the popup, Tab → links → ×. Esc closes and focus returns to (i). In S1, the tab order is date (initial) … then (i) after the description in DOM order. The existing date → basis focus and error focus order stay unchanged (AC-4). Frontend confirms that initial focus remains on the date field, not on (i).
- Screen reader: the trigger has a "Why…" name and `aria-expanded`. The popup is `role="dialog"` labelled by its title. The S1 dialog description and textarea `aria-describedby` exclude the trigger's text because it is a sibling.
- Contrast: muted text on popover and background meets ≥4.5:1 with existing tokens. The icon, as a non-text control, meets ≥3:1.
- Touch: the trigger, close button and links are 40px on coarse pointers. Tapping outside closes. Hover adds nothing.
- Preferences: reduced motion = instant. More contrast and reduced transparency are inherited from the tokens.

### Responsive behavior

One layout with no breakpoint changes beyond the existing ones (dialog `sm:max-w-lg`, footer stacking). At 375 the help lines wrap and the popover is viewport − 32px wide. At 1280 the popover is 352px. Positioning is collision-aware with a 16px padding, so the popover never leaves the viewport.

### Open design questions

1. The Mark verified dialog uses `DialogHeader` with the corner close and no divider, unlike `OverlayHeader` in the alert-feed dialog and the overlay rule. This epic keeps it, because changing it moves the close button in the focus order and touches AC-4. Recommended: a follow-up to adopt `OverlayHeader` with `initialFocus` on the date field.
2. PRD Q2 is unresolved (is the basis shared across Candidates?). No slot may say who sees the basis.

### TL;DR for downstream agents

- Three surfaces use one pattern: an always-visible muted help line, then a sibling ghost `Info` button (28px, 40px on coarse pointers, "Why…" aria-label) that opens a Base UI popover. The popover is 352px or viewport − 32px, below and start-aligned, with a pinned title and close row over a divider, and its body scrolls inside.
- S1 Mark verified dialog: a description under the title plus (i), and a basis help line with an example under the textarea, before the error. Submit, validation and focus are unchanged.
- S2 Remote-job boards: one description line plus one (i) per section, and the revised C-SRC-3 refusal keeps `role="alert"` and "Mark verified".
- S3 Hiring view: a plain lead line plus (i) directly under the tabs, in every links state. The popover holds the reason and three items, each with an in-page "Go to …" link that closes the popover and focuses the section heading.
- 29 C-EH-* slots plus the revised C-SRC-3 go to the Copywriter. No blockers. Open: Mark verified header style (deferred), basis visibility (PRD Q2).
