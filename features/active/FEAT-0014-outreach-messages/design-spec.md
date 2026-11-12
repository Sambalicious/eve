# EPIC-0014 Outreach messages: design spec

Inputs: `prd.md`, `.agents/skills/designer.md`, `DESIGN.md`, `CONTEXT.md`, `apps/web/src/pages/application-detail/ui/application-detail-page.tsx`, `apps/web/src/components/application-record/` (`documents-viewer.tsx`, `submission-evidence.tsx`, `document-blocked-alert.tsx`), `apps/web/src/entities/application/model/copy.ts`, `apps/web/src/components/stack-search-links/ui/search-group-parts.tsx` (the existing Copy pattern), `apps/web/src/components/app-shell/ui/automation-banner.tsx`, `apps/web/src/shared/ui/{section,alert,toast}.tsx`, EPIC-0009 `design-spec.md` (house format), Mobbin searches run for this spec.

Scope: one new section on the existing Application detail page (`/applications/:applicationId`). **No new route, page, navigation item, dialog, list column or badge** (PRD AC 1.3). The page shell, header, breakpoints and 7/5 grid are unchanged. The Documents page, Applications board and Home are untouched.

Copy IDs follow the PRD: `C-OM-14` and `C-OM-20` to `C-OM-38` are fixed by PRD section 11 and keep their meaning. This spec fills `C-OM-1` to `C-OM-13`, `C-OM-15` to `C-OM-19` and adds `C-OM-39` to `C-OM-52`.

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

**Journey D: blocked.** The Run ends `blocked` (nothing could be backed by a fact). The notice gives the cause line only. It never shows what was dropped (see Spec gaps G1). Write again.

**Journey E: paused.** The existing banner is already on the page. The block shows its own line (C-OM-31 or C-OM-32), Write is unavailable, and Copy and Open in email keep working for an existing text (AC 6.7).

**Journey F: details deleted while the page is open.** The next request returns not-found, the page switches to the minimal record view, the Outreach section is gone, and focus moves to the page title.

## References

Mobbin MCP was available. The six screens named in the brief could not be opened as images from here (Mobbin's page text gives captions only), so those rows rest on the brief's descriptions. Where Mobbin's caption differs from the brief, the row says so. The last five rows are screens I did view in Mobbin searches for this spec.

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
3. **A readable measure.** The right column is about 405px of text width, roughly 55 characters a line, inside the 45 to 75 range for 600 to 800 character texts. The 7-column left column would run near 90 characters unless capped.
4. **It never competes with Submission or Documents.** Submission evidence and the status line stay above the grid. Outreach never repeats a submission state (AC 3, "Application status"). The Documents alerts and the Generate button stay above the grid and are not touched by a Run (AC 9.2). When Documents and Outreach both fail for the same cause (for example Anthropic not approved), both notices show: each is about a different thing.
5. **Not in a modal or a drawer.** The Candidate re-reads the text and compares it with the posting on the same page. An overlay would hide both.

### When the page is long

| Case | Behaviour |
|---|---|
| 1280px, automatic Application | Outreach heading, description, tabs and the Reader name field are on the first screen. The text and Copy are about one screen down at worst, and Copy sits above the text (see the blueprint), so it is never below an 800 character text |
| 1280px, manual-only Application | Same. The Answers used card is absent (existing rule), so the left column is shorter |
| 375px | The section is reached after the header, Documents (70vh preview) and, for automatic Applications, the Answers table: about two to three screens of scroll. The kind tabs keep the section to one panel (about 600 to 700px) instead of three stacked panels (about 1,800px), which is the main reason for tabs. See Spec gaps G10 |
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
     8. Notice: `C-OM-20` to `C-OM-29` with `C-OM-30`, or the pause note `C-OM-31` or `C-OM-32`.
     9. Write row: Write `C-OM-13` or Write again `C-OM-15`, or `C-OM-16` while a Run is in flight.
  5. Section live region (sr-only, no slot of its own; it speaks `C-OM-11`, `C-OM-12`, `C-OM-35`, `C-OM-49` and the cause lines).
- **Disclosure**: none. The text is never clamped or collapsed. Nothing is hidden behind a toggle. The only hidden things are the two inactive kinds.
- **Why Copy sits above the text and Write again below it.** "Use this" belongs where the text starts, so it is reachable even when an 800 character text runs below the fold. "Redo this" sits at the bottom, away from the Copy target, which prevents an accidental rewrite and keeps it next to the notice that explains the last Run (the notice is the DOM sibling just before it).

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

Ready with notice (Blocked)       Paused (global), earlier text exists
┌──────────────────────────┐      ┌──────────────────────────────┐
│ … name, Copy row, text,  │      │ … name, Copy row, text, meta │
│ meta, C-OM-3 …           │      │ ┌ ⏸ Eve is paused, so the … ┐│  C-OM-31, role=status,
│ ┌ ⚠ The referral request ┐│      │ └───────────────────────────┘│  not an alert, not stored
│ │ wasn't kept: none of it││      │ [↻ Write again] (aria-disabled)│
│ │ could be backed by facts││     └──────────────────────────────┘
│ │ …Your earlier referral  ││
│ │ request is unchanged.   ││     Name edited, not saved
│ └─────────────────────────┘│     ┌──────────────────────────────┐
│ [↻ Write again]          │      │ Reader name                  │
└──────────────────────────┘      │ [ Amar__ ] [ Save name ]     │  Save enabled
                                  │ ⓘ Name not saved yet. Save…  │  C-OM-47
                                  │ [⧉ Copy] [✉ Open…] aria-disabled
                                  └──────────────────────────────┘
```

### Wireframe, 1280px (xl): section in the right column

The panel is the same as at 375px, in a column about 405px wide (`xl:col-span-5`, `pl-8`). The hairline above the next section (Eligibility) is the Section's own `border-t`. Below xl the section spans the content width, with the tab list, text block and name field capped at 72ch so lines stay readable.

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
| **Generating, earlier text** | Run in flight, Ready text exists | The writing line sits above the text. The text is not dimmed, not marked busy, not hidden. Its meta line keeps the earlier date and version, which says it is the earlier one | Copy, Open in email, Save name | `C-OM-14` |
| **Ready** | Ready text, last Run succeeded or none since | Use row, text, meta, `C-OM-3`, Write again | Copy, Open in email, Write again, Save name | On arrival: `C-OM-49` |
| **Copied** | Copy succeeded | The Copy button shows `Check` and `C-OM-42` for 2 seconds (`COPIED_MS`), then reverts. A second press restarts the 2 seconds | As Ready | `C-OM-35`, once per press |
| **Copy refused** | Clipboard missing or refused | `C-OM-34` under the use row (`CircleAlert`, destructive text, role=alert). The text is selected and the textarea is focused so Ctrl or Cmd+C works. "Copied" is never shown | As Ready | `C-OM-34` |
| **Link too long** | The encoded `mailto:` is over the safe length | Open in email is **not rendered**. `C-OM-36` (`Info`, muted) sits beside Copy | Copy | Nothing (static text) |
| **Name unsaved** | The input differs from the saved name | `C-OM-47` under the field. Save name enabled. Copy and Open in email `aria-disabled`, described by `C-OM-47`. Write still works (saves the name first, see Spec gaps G4) | Save name, Write | Nothing on typing. No per-keystroke announcement |
| **Name refused** | Save refused (AC 5.2) | `C-OM-37` under the field (`CircleAlert`, destructive text, role=alert), `aria-invalid`, focus in the field. Nothing saved. Never a toast | Edit, Save name | `C-OM-37` |
| **Name save failed** | The request failed, not a validation refusal | `C-OM-48` under the field, same pattern | Save name again | `C-OM-48` |
| **Blocked** | Run ended `blocked` | Notice `C-OM-26`, **cause line only**: no sentence, term or reason words (AC 11.1). With an earlier text, `C-OM-30` is appended and the text stays. Static alert, persists over reload | Write again | Cause line (plus `C-OM-30`) via the live region |
| **Failed** | `provider_error`, `timed_out`, `invalid_output`, `interrupted`, other or unknown | Notice `C-OM-22`, `C-OM-23`, `C-OM-24`, `C-OM-28`, `C-OM-29`. An unknown string from the api shows `C-OM-29` (AC 11.3). A failure to start the request at all (offline) shows `C-OM-29` inline and is not stored | Write again | Cause line |
| **Over budget** | `over_budget` | Notice `C-OM-27` with `{max}` = 600, 800 or 500 for the kind | Write again | Cause line |
| **Anthropic not approved or key missing** | `not_approved`, `not_configured` | `C-OM-20` with link "Review and approve" (`/privacy#ai-provider`), or `C-OM-21` with no link | Write again, link | Cause line |
| **Profile not approved** | `no_career_profile` | `C-OM-25` with link "Go to Career Profile" (`/profile`) | Write again, link | Cause line |
| **Paused (global)** | Automation state says paused, or the api reports it | Pause note `C-OM-31` (`CirclePause`, muted warning tone, role=status). Not stored, never listed as a failure. Write `aria-disabled` | Copy, Open in email, Save name | `C-OM-31` |
| **Paused (cost)** | Cost pause, or the estimate would cross the ceiling | Pause note `C-OM-32` (`CircleDollarSign`) with a link to `/pause-and-cost#cost` | As above | `C-OM-32` |
| **Stale** | A newer approved Career Profile version exists | `C-OM-33` under the meta line (`Info`), naming both versions. Text stays copyable | As Ready | Nothing (static) |
| **Conflict** | A second request while one Run is in flight (second tab, double press) | The writing state. No error text (`C-OM-38` is intentionally silent) | As Generating | `C-OM-14` |
| **Details deleted** | `detailsDeletedAt` set or not-found | The Outreach section does not render at all: no heading, no placeholder, no string. The minimal record view applies. If the Candidate was inside the section, focus moves to the page title | None | The existing minimal record text |

Notices clear when the next Run starts (AC 7.4). A new notice never stacks on another: one notice per kind, the latest.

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
| Notice | Cause of the last Run | `Alert`, icon, one cause line, `C-OM-30`, optional link | Static (no live role); the live region speaks it once |
| Pause note | Pause or cost pause | Icon, line, optional link | `role=status`, muted, not an alert. Icons match the shell banner |
| Use row | Copy and mailto | Copy, Open in email, `C-OM-36`, `C-OM-34` | Absent when no Ready text |
| Section live region | Announcements | sr-only, `role=status`, `aria-live=polite`, atomic | One per section, always mounted |
| Minimal record view | Existing | Unchanged | Outreach absent |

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
| Press Write | Button reads Writing…, writing line, tab spinner, the earlier notice clears | Status line, info, outline, `LoaderCircle` | `C-OM-14` | Nothing to undo. The Run cannot be cancelled by the Candidate in v1 | `C-OM-13`, `C-OM-14`, `C-OM-16` |
| Write with a conflicting Run | Writing state shows, no error | Same as above | `C-OM-14` | None needed | `C-OM-38` (silent) |
| Run succeeds | Text, meta and date replace the earlier ones in one step; stale line clears; notice clears | Content change, none | `C-OM-49` | **Not reversible**: no history, the earlier text is gone. It stayed visible and copyable until now (G8) | `C-OM-49` |
| Run ends with a cause (20 to 29) | Static notice appears, earlier text unchanged | Alert panel, warning icon `TriangleAlert`, persistent, recovery action | The cause line, plus `C-OM-30` if a text exists | Nothing was changed, so nothing to undo. Write again | `C-OM-20` to `C-OM-30` |
| Blocked or over budget | As above, cause line only | As above | Cause line | Write again. A new run can differ | `C-OM-26`, `C-OM-27` |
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
| Paused, cost pause | plain | warning (muted) | `CirclePause`, `CircleDollarSign` | Not a failure; the shell banner already carries the weight |
| Stale | plain | info | `Info` | The text is usable. Plain neutral is right: it is a genuinely secondary fact |
| Copied | plain | success by icon and label only | `Check` | Two-second acknowledgement; no filled success surface |
| Tab: writing | outline | neutral | `LoaderCircle` | Lets the Candidate see a Run in a tab they are not on |
| Tab: needs a look | plain | warning | `TriangleAlert` | A notice waits in that kind |

Cobalt appears nowhere in this section except the focus ring (`DESIGN.md` World). No filled status colour is used.

## 7. Copy slots

Wording belongs to the Copywriter. Voice rules for the deck: Eve is the actor ("Eve couldn't…"), the Candidate is never the subject of a failure, plain nouns the Candidate already knows (Career Profile, facts, text), no "AI", "model", "validator" or internal codes, no apology, no alarm, no em dash. Placeholders: `{kind}` lower-case kind name from `C-OM-4` to `C-OM-6` (`.lower`), `{Kind}` sentence-case (`.label`), `{max}` 600, 800 or 500, `{n}` and `{m}` profile versions, `{application}` the existing `applicationName` output (for example "Frontend Engineer at Reddit"), `{name}` the Reader name the Candidate typed, `{date}` a WAT date.

**Budgets.** Headings 8 words or fewer. Single-line labels as stated. Body 25 words or fewer, except `C-OM-20` to `C-OM-32`: up to 30 words each, and `C-OM-30` is a second sentence of up to 8 words. Reason: PRD section 11 wording is already near 30 words and matches the length of `C-DOC-20` to `C-DOC-29` that the Candidate reads today. Every slot that appears with a `{kind}` must read correctly for all three kinds.

**Structural strings** (fixed by this spec, the Copywriter does not reword them): the button labels "Copy" and "Open in email"; the count pattern shape `{n} of {max} characters` (wording of the unit is the Copywriter's; the numbers use tabular figures); "Profile version {n}" (existing `applicationCopy.profileVersion`, reused, no new slot); the label-in-name rule for buttons (visible label first, then a comma and `{kind}` as sr-only text, as `DownloadButtons` does).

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
| `C-OM-26` `outreach.cause.blocked` | Notice | `blocked` | Stored | Binding. None of it could be backed by approved facts, so nothing was kept. **Must name no sentence, term or reason** (AC 11.1). May say a new run can differ | 30 words | AC 2.9, 11.1 |
| `C-OM-27` `outreach.cause.overBudget` | Notice | `over_budget` | Stored, `{max}` of the kind | Binding. It came out longer than `{max}` characters and Eve doesn't cut sentences short | 30 words | AC 4.4 |
| `C-OM-28` `outreach.cause.interrupted` | Notice | `interrupted` | Stored | Binding. The server restarted mid-write; nothing was lost | 30 words | AC 7.9 |
| `C-OM-29` `outreach.cause.other` | Notice | Any other or unknown cause, or a failed start of the request | Stored or not | Binding. The {kind} wasn't written; write it again. Must be true for every cause not listed | 15 words | AC 11.3 |
| `C-OM-30` `outreach.cause.earlierKept` | Notice (appended) | A Ready text exists | Any of 20 to 29 | Binding. The earlier {kind} is unchanged | 8 words | AC 7.3 |
| `C-OM-31` `outreach.pause.global` | Pause note | Global pause | Not stored | Binding. Eve is paused, so the {kind} wasn't written; nothing was sent; how to resume. Must be true when the Resume control is absent (see Spec gaps G5) | 30 words | AC 10.3 |
| `C-OM-32` `outreach.pause.cost` | Pause note | Cost pause | Not stored | Binding. Paid automation is paused for the month's cost ceiling, so it wasn't written. Link label to `/pause-and-cost#cost` | 30 words | AC 10.4 |
| `C-OM-33` `outreach.stale` | Line | A newer approved version exists | Ready | Binding. Written from version `{n}`; approved version is now `{m}`; write again to use it | 25 words | AC 7.8 |
| `C-OM-34` `outreach.copyFailed` | Inline alert | Clipboard refused | Any | Binding. Couldn't copy; select the text and copy it yourself | 15 words | AC 6.2 |
| `C-OM-35` `outreach.copiedAnnounce` | Live region | Copy succeeded | Any | Binding. "{Kind} copied." | 4 words | AC 6.2 |
| `C-OM-36` `outreach.linkTooLong` | Line | `mailto:` over the safe length | Ready | Binding. Too long to open in an email app; copy it instead | 15 words | AC 6.4 |
| `C-OM-37` `outreach.name.refused` | Field error | Save refused | Any | Binding. What a name may contain and the 40 character limit | 20 words | AC 5.2 |
| `C-OM-38` `outreach.conflict` | none | Second request | Any | Binding code with **no string**: the writing state shows and no error appears | none | AC 7.6 |
| `C-OM-39` `outreach.meta.count` | Meta | A Ready text exists | Any | Character count against the kind's budget. Always shown as numbers, never coloured | 5 words | AC 1.4, 4.1 |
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

Count: **52 IDs** (`C-OM-1` to `C-OM-52`). 20 are fixed by the PRD (`C-OM-14`, `C-OM-20` to `C-OM-38`) and 32 are new. `C-OM-38` renders no string, so 51 are rendered. `C-OM-4` to `C-OM-6` and `C-OM-44` to `C-OM-46` and `C-OM-51` are small records with named fields. Reused and not new: "Profile version {n}", the existing `LoadErrorAlert` copy, the existing resume and cost-banner strings, and the existing minimal record view text.

## 8. What never appears

| Never | Where the design enforces it | Where the PRD enforces it (not repeated here) |
|---|---|---|
| **Links** (URL, domain-like text, `@handle`, hashtag, the Candidate's own profile or portfolio) | There is no control that adds a link, no field for one, no "include my portfolio" option. The text block is read-only. The `mailto:` has no recipient, cc or bcc. The only links in the section are page links inside a notice or pause note (`/privacy#ai-provider`, `/profile`, `/pause-and-cost#cost`), which are outside the text block and never reach the clipboard or the `mailto:` body. `C-OM-3` tells the Candidate to add their own | AC 3.3, 3.2 |
| **Sign-off** ("Best,", a name, a title, "Sent from") | There is no signature setting, no sign-off preview and no footer in the block. Copy and the `mailto:` body use the stored string verbatim, never a string assembled from the DOM. The text block shows the text ending on its last sentence | AC 3, 6.1 |
| **Contact details** | The only input is a name. Its validation refuses `@`, digits, `/` and `:` (AC 5.2), so a name cannot carry an email, phone or link. The section never reads Settings contact lines and offers no import | AC 3, 2.2 |
| **Pay, salary, availability, notice period, start date** | No toggle, option or field for them, no length or tone selector, no template picker. The three purpose lines (`C-OM-4` to `C-OM-6`) must not mention them, so the page never invites them | AC 3 |
| **Work authorisation, sponsorship, relocation, location** | Same: no control and no purpose line that mentions them | AC 3 |
| **A claim of relationship or a past referral** | The section has no "reply", "follow up" or "thread" control. Subjects never start with "Re:" or "Fwd:". No Sent mark exists | AC 3 |
| **The Reader's title, team or seniority** | One field only. No second field for a role (backlog item) | AC 3 |
| **A dropped sentence, its terms or its reason** | A blocked notice is one cause line. No quote block, no term list, no "show what was removed". Nothing is stored to show | AC 2.3, 11.1 |
| **Edited text** | A read-only `textarea`, no pencil, no edit action. The only interaction is selecting for a manual copy | Non-goals |
| **Streaming or a partial text** | The text block is empty or complete. Nothing appears while checks run, because an unchecked sentence must never be visible | AC 2.3 |
| **A submission state or Eve branding inside the text** | No status chip inside or beside the text block except the Application's header badge. No Eve mention in Copy or `mailto:` | AC 3, 6.1 |
| **A copy, send or open record** | No "sent" mark, no "last copied" time, no history. Copy makes no request | AC 6.5, 6.6 |

## 9. Interaction patterns

- **Loading.** The section shows its heading and one skeleton, then the tabs. After that, a failed background poll keeps showing the last data.
- **First run vs zero results.** Not written is the first-run state for each kind. There is no zero-results case.
- **Real-time.** While any kind has a Run in flight the section is refreshed on the contract's polling cadence; it stops when none does. Each kind's tab shows its own state. A poll never moves focus or scroll.
- **Micro-interactions that earn their place** (nothing else moves):
  1. **Copy confirmation.** On success the icon swaps `Copy` to `Check` and the label to `C-OM-42`, instantly, for 2 seconds (`COPIED_MS`). A second press restarts the 2 seconds and re-announces. No transition, no toast, no confetti. Reason: it is the only visible proof the clipboard took the text.
  2. **Generating.** The `LoaderCircle` spins under `motion-safe`; under reduced motion it is static and the line `C-OM-14` carries the state. The text arrives whole, with no typewriter and no shimmer. Reason: a spinner says "working", and streaming would show unchecked text.
  3. **Press feedback** on every button is the existing `DESIGN.md` scale 0.97 (75ms in, 150ms out). Not added here.
  4. The tab indicator uses the Documents tabs' existing behaviour. No new animation.
- **No motion** when the text is replaced, when a notice appears, or when a tab changes panel. These are changes the Candidate caused, and the content change is the feedback.
- **Destructive confirmations.** None. Write again replaces a text only on success and the earlier one stays visible and copyable while the new one is written (AC 7.5). See Spec gaps G8.

## 10. Style decisions

**Per DESIGN.md.** No new tokens, colours, radii or components. Used: `Section` (ledger rule, h2 15px/600), `SectionNote` for the text block and the empty fill (`bg-muted/60`, 12px radius), `Alert` default for notices, outline and ghost `Button` at `size sm`, `buttonVariants` on an `<a>` for Open in email, the existing Tabs `line` variant. Text is Geist 14/1.5 in `--foreground`. Meta and purpose lines are Geist 13 in muted text. Icons are Lucide as elsewhere: `Copy`, `Check`, `Mail`, `PenLine` (Write), `RotateCw` (Write again), `LoaderCircle`, `TriangleAlert`, `CirclePause`, `CircleDollarSign`, `CircleAlert`, `Info`, `Circle`. No sparkle icon: the look must not read as a chat assistant (`DESIGN.md` World).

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
| Notice | `Alert` with `role` removed (static) so it is not announced a second time. The section live region speaks it |
| Writing line | `role=status` (precedent: the page's existing generating line) |
| Pause note | `role=status` |
| Copy failed, name error | `role=alert` (immediate, and each has focus moved next to it) |
| Live region | One sr-only `role=status`, `aria-live=polite`, `aria-atomic`, always mounted. Cleared then set on each message so two identical messages in a row are both announced |

**Why a read-only `textarea` for the text.** In a `<div>`, Ctrl or Cmd+A selects the whole page. In a read-only textarea it selects only the text, so a keyboard user can copy by hand after `C-OM-34`, and the text is a focus stop a screen reader can read line by line.

### Focus order and keyboard

Tab order inside the panel: tablist (one stop, arrows move) → Reader name input → Save name → Copy → Open in email → text block → notice link (if any) → Write or Write again.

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
- A finished Run, a notice, a stale line and a poll never move focus or scroll.
- Copy refused: focus moves into the text block and selects its content.
- Name refused: focus moves to the input. Fields scroll with `scroll-mt-20` so the sticky header never covers them (WCAG 2.4.11).
- Details deleted while the Candidate is inside the section: focus moves to the page `h1` (`tabIndex=-1`) of the minimal record view.

### Live regions: what is announced

| Event | Announcement | Source |
|---|---|---|
| Run starts | `C-OM-14` | The visible writing line (`role=status`) |
| Run succeeds | `C-OM-49` | Section live region |
| Run ends with a cause | The cause line, then `C-OM-30` if a text exists | Section live region |
| Pause or cost pause | `C-OM-31` or `C-OM-32` | The pause note |
| Copy succeeds | `C-OM-35` | Section live region |
| Copy refused | `C-OM-34` | The inline alert |
| Name saved or cleared | `C-OM-11` or `C-OM-12` | Section live region |
| Name refused or save failed | `C-OM-37` or `C-OM-48` | The field error |

There is at most one message per event. The button's own name changing to "Copied" is not relied on. Persisted notices present at page load are not announced (they are static); only a change during the visit is.

### Contrast, target size, motion

- **Contrast.** Cause lines, errors and meta use the `--*-text` shades, at least 4.5:1 on every surface they sit on (`DESIGN.md` Colour). Verify muted text on `bg-muted/60` in light, dark and `prefers-contrast: more`. The focus ring (`--ring`) is at least 3:1 against the soft fill. `forced-colors`: the text block gets a 1px border, because its fill disappears.
- **Colour is never the only signal.** Count is a number. Copied is an icon and a word. Notices carry an icon and a sentence. Tab status is an icon and sr-only text.
- **Target size.** All controls grow to 40px on coarse pointers (`pointer-coarse:h-10`); tab triggers are at least 44px tall at 375px. Gaps between adjacent targets are at least 8px (Copy and Open in email).
- **Reduced motion.** Spinner static, nothing else moves. **Reduced transparency**: no translucent surface is used. **Text spacing and zoom**: no fixed heights anywhere in the panel. Reflow at 320 CSS px without horizontal scroll (WCAG 1.4.10).
- **Language.** The text is English (AC 3.4). A non-English posting does not change `lang`.

## 13. Responsive behaviour

Mobile responsiveness is required. No breakpoint, grid or shell change (precedence rule): Outreach is composed inside the existing template.

| Width | Behaviour |
|---|---|
| **375px** (base, gutter 16px) | One column. Outreach comes after Documents and Answers used and before Eligibility. A manual-only Application has no Answers used card, so it follows Documents directly. Tablist is three equal cells, labels wrapping to two lines, no scroll. Panel content is one column. Name input and Save name share a row; below 360px Save name drops under the input. Copy and Open in email share a row (about 210px). The text block is full width, so an 800 character text is about 20 lines. The writing line, notices and the pause note are full width |
| **768px** (md) | Still one column. The tab list, name row and text block are capped at 72ch so an 800 character text does not run to 1,000px lines. The Copy row stays on one line |
| **1280px** (xl) | Outreach is the first section of the right column (about 405px of text width, about 55 characters a line). It sits level with the Documents heading. The right column keeps its `xl:border-l` and the hairline between sections. Copy and Open in email share a row. No side-by-side name and text. Content stays inside the 1120px page maximum |

Nothing is hidden at a breakpoint: every control and string exists at all three.

## 14. Spec gaps

Each is tagged `BLOCKER[designer]` as instructed. For each, the design proceeds on the stated default so Frontend is not held, and one owner decision closes it.

| # | Gap | Default used in this spec | Recommendation |
|---|---|---|---|
| G1 | `BLOCKER[designer]` The brief asked for a blocked state "with cause and dropped sentence". The PRD forbids it: AC 2.3 and 11.1 say a blocked run never shows the removed sentence, its terms or its reason words, and nothing is stored; open question 8 sets the default "no". No drop count is stored either | Cause line only (`C-OM-26`). No sentence, no count, no list | Keep the PRD. Showing a dropped sentence would put an unsupported claim on screen and needs a stored field the PRD removed. If the owner wants it, change the PRD (AC 2.3, 7.2, 11.1), add a contract field and a slot, and revisit the EPIC-0009 pattern |
| G2 | `BLOCKER[designer]` The brief asks for a kind picker; PRD AC 1.1 says "three blocks in a fixed order" | Tabs: three blocks in a fixed order, one shown at a time, status icons so a hidden Run is visible | Tabs, for page length on mobile (about 650px against 1,800px). If the owner wants all three visible, stack the same panels: no slot changes, the tablist and `C-OM-52`, `C-OM-18`, `C-OM-19` drop out |
| G3 | `BLOCKER[designer]` AC 6.7 makes Copy and Open in email available while a Run is in flight or paused, and says nothing about an unsaved name. Copy cannot save (AC 6.5), so a Candidate who types a name and presses Copy at once would copy "Hello," | Copy and Open in email are `aria-disabled` while the name input differs from the saved name, with `C-OM-47` beside the field | Keep the guard: a wrong greeting sent to a hiring manager is the failure this product exists to prevent. The alternative is a hint with no guard |
| G4 | `BLOCKER[designer]` AC 5.6 wants a name typed before the first Write to appear in the first text. The PRD does not say whether Write carries the name or the page saves it first | Write with a valid unsaved name saves it, then starts the Run. An invalid name refuses with `C-OM-37` and starts nothing | Architect to confirm one request or two. The user-visible behaviour above is the same either way |
| G5 | `BLOCKER[designer]` AC 10.3 says the action for the global pause is "Existing resume control". That control (`ResumeAutomationButton`) renders only in the shell banner and only when advanced mode is on, and it opens its own dialog | The block shows `C-OM-31` with no button of its own. The shell banner already on the page carries the control. The pause is derived from the existing automation state, so `C-OM-31` and `C-OM-32` are not stored (AC 7.4, 11.2). If the page cannot read that state, the note appears only after a Write attempt returns "paused" | Do not duplicate a global control inside a section. Copywriter must write `C-OM-31` so it is true whether or not the Resume button is visible |
| G6 | `BLOCKER[designer]` The Handoffs list the "Eve adds no link" note and the "Eve sends nothing" trust line inside "`C-OM-20` to `C-OM-38`", but no code in that range carries them | The trust line is part of `C-OM-2`. The link note is `C-OM-3` | Accept. PRD wording of the Handoffs should read "C-OM-1 to C-OM-52" |
| G7 | `BLOCKER[designer]` The "stale" line (`C-OM-33`) needs the latest approved version number `{m}`. The Application schemas are `.strict()` and must stay untouched (AC 13.2) | The outreach read carries `latestApprovedVersion` beside the three texts | Architect to include it in the outreach read response. Without it, drop the line rather than guess |
| G8 | `BLOCKER[designer]` Write again replaces the text on success with no history and no way back (AC 7.1) | No confirmation dialog. The earlier text stays visible and copyable for the whole Run (AC 7.5) | Keep. The Candidate can copy the earlier text before the new one lands. A dialog before every rewrite is friction for a free, low-risk action |
| G9 | `BLOCKER[designer]` The count is meant to help with a 300 character LinkedIn field or a short form field (R9). v1 has one budget per kind and no editing, so a text over a field's limit cannot be trimmed here | The count is a plain "n of max" figure. Nothing warns against a third party's limit, because Eve cannot know it | Accept for v1. Length choices are in the PRD backlog |
| G10 | `BLOCKER[designer]` On a phone the section is two to three screens below the header, behind a 70vh preview. A jump link would help but adds an element to the header area, and AC 1.3 forbids new navigation | No jump link. Tabs keep the section short | Decide after the first weeks of use. If the owner asks, add one in-page "#outreach" anchor to the existing Documents anchor row, and extend `useFocusHash`, in a later change |
| G11 | `BLOCKER[designer]` AC 3 handles a role title over 120 characters in the text ("the role"). The `mailto:` subject rule for that case is not stated | Fall back one step in the subject (no role form), never shorten the title | Architect and Copywriter to confirm in the subject templates |
| G12 | `BLOCKER[designer]` The shell's global pause banner text lists what stops ("discovery, document generation or submission"). It does not name writing texts | No change. `C-OM-31` covers it inside the section | Copywriter may add "texts" to the banner in a separate change. Not needed for this epic |

## TL;DR

- **Placement**: a new Outreach section, first in the right column at 1280px and after Documents and Answers used below xl. Documents, Submission and their alerts do not move. It is visible on the first screen at 1280px and reached after the Documents preview on a phone.
- **Composer**: three tabs (Referral request, Introduction, Application note) showing one panel at a time. Each panel: purpose, optional Reader name with Save name, Copy and Open in email above a read-only text block, count, version, date, then Write or Write again below.
- **States specified**: loading, load error, empty, generating (with and without an earlier text), ready, copied, copy refused, link too long, name unsaved, name refused, blocked, failed, over budget, not approved, no approved profile, paused, cost pause, stale, conflict, details deleted.
- **Blocked** shows the cause line only. It never shows the dropped sentence, which the PRD forbids (G1).
- **Name guard**: Copy and Open in email wait while the name is unsaved, so a wrong greeting is never copied (G3).
- **Feedback**: no toasts. Copy confirms in the button and by one announcement. Run results come through one polite live region. Field errors are inline alerts. Only a successful Write again is irreversible.
- **Accessibility**: a labelled region, ARIA tabs with arrow keys, a read-only `textarea` so Ctrl or Cmd+A and C work by hand, `aria-disabled` rather than `disabled` so focus survives, label-in-name buttons, one live region, forced-colours border, 40 to 44px targets, no motion beyond a spinner and the 2 second Copied swap.
- **Responsive**: one column at 375px with wrapping tab labels and 16px gutters; text, tabs and name capped at 72ch at 768px; right column about 405px at 1280px. No shell, grid or breakpoint change.
- **Copy slots**: 52 IDs (`C-OM-1` to `C-OM-52`): 20 fixed by the PRD, 32 new, 51 rendered strings (`C-OM-38` is silent). Structural strings: "Copy", "Open in email", the count shape and the `mailto:` subject rules.
- **Never appears**: links, sign-off, contact details, pay, availability, eligibility topics, relationship claims, dropped sentences, edits, streamed text. Enforced by absence of controls, one name-only input, a read-only text block and verbatim clipboard text.
- **Spec gaps**: 12, all tagged `BLOCKER[designer]` with defaults: dropped sentence (G1), tabs vs three blocks (G2), name guard (G3), Write with an unsaved name (G4), resume control (G5), slot ranges (G6), latest version in the read (G7), rewrite without confirmation (G8), third-party field limits (G9), mobile depth (G10), subject for a long role (G11), banner wording (G12).
- **References**: the six briefed Mobbin screens (images not openable here, so cited from the brief and captions) plus Square, Buffer, Cursor, Ferndesk, Xero, Whop and Mercor viewed in searches.
