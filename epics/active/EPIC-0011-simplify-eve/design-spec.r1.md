# EPIC-0011 Design spec r1: Simplify Eve

Spec mode. Input: `prd.r1.md` (approved), `DESIGN.md`, `CONTEXT.md`, and the existing screens under `apps/web/src/pages` and `components`. Mobbin MCP was not available in this session, so References cite public products instead.

**Shell and system are approved and unchanged.** Sidebar, header, inset panel, `Section` stack, 760px reading column and 1120px list column, breakpoints, tokens and the ledger rule all stay. New screens compose inside them. Anything that would change the shell, breakpoints or grid is under Open design questions.

Vocabulary used below (decided by the PRD): posting words **Checking, Good match, Not a match, Couldn't check, Hidden**. Board columns **Draft, Applied, Interview, Offer, Closed**, plus **Sending** and **Needs you** only with Advanced on or under the safety rule. Nav names **Home, Jobs, Find jobs, Applications, Profile, Settings**.

## Changes in r1

Revision round 1, Designer owner. Everything not named here is unchanged from `design-spec.md`. Inputs: `copy-deck.md` blockers, `api-contract.md` v1.28.0, `overnight-decisions.md`.

- **Copy slots added** (the copy deck proposes the text; the Copywriter and owner finalise it): `upload.consent.pendingNonOperator`, `upload.error.empty`, `upload.error.tooLarge`, `upload.error.type` (Upload table); `applications.move.backToInterview`, `applications.move.noTarget.sending`, `applications.move.noTarget.needsYou` (Applications board table); `needs.blocked`, `needs.uncertain`, `needs.sameCompany`, `needs.sample` (each with `.label` and `.link`; new table "Needs-you list rows" under Shell and navigation).
- **`applications.drag.invalid` shortened** to the 10-word cap. Final text proposal "Can't move there. Use Move to…" (6 words). The longer hint moves into the card's Move to menu (the disabled-target reasons `applications.move.noTarget.*` and `applications.move.noDraft`).
- **Q1 resolved (owner decided).** The Needs-you strip opens the real automation page. A direct visit to a hidden page, with Advanced off, shows the hidden-route note and "Turn on Advanced" (AC-3.6). With one kind waiting the strip links straight to that page. With more than one kind it opens a small list, one row per kind (`needs.*`), each row linking to its page.
- **Q2 resolved.** The Pause and cost route is `/pause-and-cost` (matches architecture D9 and the routes table). Old anchors such as `/settings#cost` redirect there.
- **Q4 resolved (owner decided).** Closed from Interview or from Offer records a `rejection` Outcome (contract C4 Move-to table). A backward move edits the placing Outcome with PATCH; no Outcome is deleted because no delete endpoint exists.
- **Move-to menu, Offer card**: items are `Back to Interview` (`applications.move.backToInterview`), `Back to Applied`, `Closed`. Sending and Needs you appear as disabled items with `applications.move.noTarget.*` reasons.
- **Open design questions** 1, 2 and 4 are closed. 3, 5, 6, 7, 8 stay as written.

---

## UX flows

**F1. First run, happy path (Operator or invited Candidate with consent in place)**
1. Invitee signs in with Google (sign-in screen unchanged).
2. No Career Profile in use, so the app lands on `/upload` (Upload screen, state A).
3. User drops or picks a resume. Upload shows progress, then "Reading" (state B).
4. Eve shows what it read as the drafted facts (existing review UI) with one "Use this profile" button (state C). The consent line sits above the upload control from step 2 and is part of the same screen.
5. User confirms. Eve routes to Home. The paste box is the first thing there.
6. User pastes a link or description. Home shows the job's result in place: status word, reason line, Match when known, "Prepare resume and cover letter".
7. User prepares. A Draft card appears under "Recent applications" and the result shows "Writing documents…" then links to the Application.
8. User opens the Application, sees both documents, applies on the employer's site, returns to the board and uses "I applied" (confirm dialog) to move it to Applied.

**F2. Failure paths**
- Upload fails (file type, size, unreadable): inline alert panel in the Upload section with "Try again"; the picker stays.
- Reading fails or the profile can't be drafted: alert panel with "Try again" and a link to enter facts on Profile.
- Paste is not a job or can't be fetched: inline field error under the box; the box keeps the text.
- Check fails: result shows **Couldn't check** with "Check again".
- Not a match: result shows the reason and one "Prepare anyway" confirm (no "Override" word). Non-overridable exclusions (location, sponsorship, pay, hours) show the reason only, no prepare action.
- Pause active: one banner at the top of Home and the result reads "saved, will be checked after the pause".
- Invited non-Operator (NQ-2 default): the result stays **Checking** with a waiting reason; "Prepare resume and cover letter" is offered where the API allows it; no copy implies a Match is imminent.

**F3. Permission and prerequisite paths**
- No Career Profile in use or no AI approval: Home replaces the paste box with one link to `/upload` (AC-1.7).
- Operator only: consent button, Job Sources sub-section. Non-Operator sees a plain statement with no control (AC-2.2a) and no Job Sources sub-section (AC-5.2a).
- Hidden route visited directly with Advanced off: the page body is replaced by a one-line note and "Turn on Advanced" (AC-3.6).

**F4. Advanced on**
1. Settings > Advanced section > switch on. It writes immediately to the server and shows a saving state on the switch.
2. The nav gains the "Automatic applying" group. Home gains the automation cards and the setup checklist. Applications gains Sending and Needs you columns when they hold items.
3. If automatic submission is on, the switch is disabled with the lock note (AC-3.5). The server also refuses (AC-3.9); the UI shows the same note as an inline error if a stale tab tries.

**F5. Board**
1. Applications opens in Board view. Keyboard or pointer: card "Move to" menu.
2. Draft to Applied: "I applied", confirm dialog, outcome toast.
3. Applied to Interview, Offer or Closed: menu, outcome recorded, toast with Undo (Undo edits the Outcome back; no Outcome is deleted).
4. Applied back to Draft is not offered; the menu explains why in one line.

**F6. Find jobs**
1. Search links, Hiring posts, Stack posts, then a collapsed "Set up alerts" section. Operator also sees the job boards sub-section last.
2. Setup of feeds starts with "Confirm you may use these feeds" if the user has not confirmed.

---

## References

| Screen | Reference | Adopt | Reject |
|---|---|---|---|
| Home (paste front door) | Jobmate (job-paste, then tailored documents); Dossier (job link, profile fit) | One input as the page's primary control; result appears below it, not on a new page | A chat panel; Dossier's score gauge (too ornamental for the ledger look) |
| Upload onboarding | Linear workspace setup (single task, consent as one line); Notion import | One screen, one task, state changes in place | Multi-step wizard with progress dots |
| Improve your results | Linear "Get started" checklist; Stripe dashboard setup list | Row list with Done marks, skippable, dismissible | Progress ring, confetti |
| Applications board | Huntr and Teal job boards; Linear board | Columns with count, compact cards, List toggle | Drag as the only way to move; colourful column headers |
| Find jobs | Linear Inbox sections; Raycast settings | Ordered sections, collapsed setup at the bottom | Tabs that hide the first-use order |
| Advanced switch | GitHub settings "Danger zone"/feature preview; Slack Advanced | One switch with an explanatory sentence in a split Section | Hidden toggles in a menu |

Public products drawn from: Jobmate, Dossier, Huntr, Teal, Linear, Stripe, GitHub. The in-repo `Section`, `QuietEmpty`, `Alert`, `ConfirmDialog` and `LoadErrorAlert` are reused.

---

## Screen blueprints

### Shell: navigation and Needs-you entry

- **Goal**: let the user reach the six default screens and, when Advanced is on, the automation group, without noticing the nav.
- **Primary action**: none (navigation). Active item uses the cobalt bar and icon only.
- **Reading order**: 1. Wordmark. 2. Needs-you strip (only when count > 0, slot `nav.needsYou.entry`). 3. The six items, no group headings, in order Home, Jobs, Find jobs, Applications, Profile, Settings. 4. With Advanced on: group heading `nav.group.automatic` and five items: `nav.item.gate`, `nav.item.blocked`, `nav.item.uncertain`, `nav.item.formAnswers`, `nav.item.pauseCost`. 5. Account menu (Data and privacy lives here, as before).
- **Disclosure**: the group appears only with Advanced on. The Needs-you strip is the safety exception and ignores the switch.
- **Icons** (existing lucide set): Home LayoutDashboard, Jobs BriefcaseBusiness, Find jobs Search, Applications KanbanSquare (or History if not in set), Profile UserRoundCheck, Settings Settings; group items keep ListChecks, Hand, CircleQuestionMark, MessageSquareText, and Pause-and-cost uses PauseCircle. Profile keeps its existing badge.
- **Needs-you strip**: an item-height row above Home, destructive-muted tone, `Hand` icon, the count as the existing nav badge. With one kind non-zero it links straight to that kind's real page (works with Advanced off: owner decision Q1). With more than one kind it opens a small list with one row per kind (`needs.*.label`, `needs.*.link`), each row linking to its page. It is not counted among the six.
- **First paint**: the Advanced flag is read before the nav renders. While it loads the shell shows the existing `AppSidebarSkeleton` with six rows and no group. A failed read renders Advanced off plus the Needs-you strip if its counts are known (AC-3.8).
- **Wireframe 375px** (nav opens as the existing sheet):
```
┌─────────────────────────┐
│ Eve                  ✕  │
│ ─────────────────────── │
│ ✋ Needs you          2  │  only when > 0
│ ▌▣ Home                 │
│    ▤ Jobs               │
│    ⌕ Find jobs          │
│    ▦ Applications       │
│    ◉ Profile          1 │
│    ⚙ Settings           │
│ ── Automatic applying ──│  Advanced on only
│    Check first sends    │
│    Blocked           1  │
│    Uncertain            │
│    Form answers         │
│    Pause and cost       │
│ ─────────────────────── │
│ (avatar) account        │
└─────────────────────────┘
```
1280px: same list in the fixed sidebar.

### Upload (`/upload`, onboarding)

- **Goal**: get a resume in and a profile confirmed.
- **Primary action**: one filled button that changes with state: state A none (the drop target is the action, the "Choose a file" button is outline), state C "Use this profile" (filled).
- **Reading order**: 1. Title `upload.title`. 2. One-sentence description `upload.description` (AC-8.1). 3. Section "Your resume": consent line `upload.consent.line` with link `upload.consent.link`, then the drop target `upload.drop.prompt` with outline `upload.drop.choose`, helper `upload.drop.helper`. 4. After drafting: Section "What Eve read" (state C) with intro `upload.review.intro`, the existing drafted-facts review UI, and "Use this profile" `upload.review.confirm`. 5. Skip nothing: no secondary step.
- **Disclosure**: the full terms open as a link to `/privacy#ai-provider`. Fact editing is the existing review UI's own disclosure.
- **States**: A empty (drop target, dashed because it is a real drop target); B reading (`Skeleton` rows plus `upload.reading.status`, spinner on the section header, `aria-live=polite`); C review; D error.
- **Consent variants** (decided by role, not a control that can fail): Operator without approval: line plus outline button `upload.consent.approve` (records approval); Operator with approval or non-Operator: statement only, `upload.consent.operatorApproved` (AC-2.2a) with terms link; no button.
- **Wireframe 375px (state A)**:
```
┌─────────────────────────┐
│ ☰  Upload               │
│                         │
│ Add your resume         │ (page title)
│ One sentence on what    │
│ Eve does with it.       │
│ ─────────────────────── │
│ Your resume             │
│ Consent line + [terms]  │
│ ┌ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ┐ │
│   Drop your resume here │
│   [ Choose a file ]     │
│ └ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ┘ │
│ Accepted types, size    │
└─────────────────────────┘
```
State C 375px: title, description, "What Eve read" section with fact rows (label over value, 3 lines max, Edit ghost link per row), sticky-bottom "Use this profile" is NOT used; the button sits at the section end, full width at 375px.
1280px: 760px column, drop target 120px high, "Use this profile" right-aligned at the section end.

### Home (`/dashboard`)

- **Goal**: paste a job and see whether Eve can help.
- **Primary action**: "Check this job" (`home.paste.submit`), the one filled button. After a result exists, "Prepare resume and cover letter" becomes the filled button and the paste submit becomes outline (rule 1: one filled button per view).
- **Reading order**:
  1. Title `home.title`, description `home.description`.
  2. Banners (only when active, stacked): pause banner `home.banner.pause` (AC-1.6), AI-provider note when not approved (non-Operator waiting variant), "Eve is simpler now" note once for existing Advanced-off accounts `home.simplerNote.*` (dismissible), notify-failure and access-request alerts exactly as today.
  3. Needs you section (only when counts > 0, any Advanced state): `home.needsYou.heading`, rows from the existing `NeedsYouList`, each linking to its page.
  4. Section "Paste a job": `home.paste.heading`, helper `home.paste.helper`, the existing `AddJobLink` control (one field accepting link or text, submit button).
  5. The job result in place, directly under the field (below).
  6. Section "Recent applications": at most 5 rows (Application title, company, column word, date), link `home.recent.viewAll`. Empty state `home.recent.empty`.
  7. Section "Improve your results" (until done or dismissed): `home.improve.heading`, `home.improve.description`, five rows, "Dismiss" ghost action. See below.
  8. With Advanced on only: existing Automation status, Today's cap, Spend, samples line, and the setup checklist section with its tags (AC-1.5, AC-2.6).
- **Result block** (`ResultRow`, an open section not a card): line 1 posting status word badge (icon plus text) and job title with company; line 2 reason line (<= 25 words); line 3 `{p}%` Match sentence when known; action row: filled "Prepare resume and cover letter" and an outline "Open job" link to posting detail. Match for **Checking** reads "Match shows when the check finishes" only when a check is actually running; for the waiting non-Operator case the reason line replaces it (never both).
  - Good match: Prepare is filled.
  - Not a match, overridable: Prepare is outline `home.result.prepareAnyway`; click opens the confirm dialog (title `home.confirm.anyway.title`, body with the reason line recap, buttons Cancel / `home.confirm.anyway.confirm`). No "Override" word with Advanced off; with Advanced on, the reason line may name the Override.
  - Not a match, not overridable: no Prepare, reason only.
  - Couldn't check: outline "Check again".
  - Hidden: reason names the criteria hiding it; action "Open job".
  - After Prepare: result row shows Draft word and `home.result.preparing` then a link "Open application".
- **Improve rows**: Job preferences, Job criteria, Contact details, Jobs you've already applied to, Set up job alerts. Each row: status icon (Done check-circle / Not done circle), title, one-line helper (what it does and the fallback if skipped), ghost link "Open". Done rows muted. A row never blocks anything. Dismiss hides the whole section; storage is the Architect's choice (AC-2.5). Dismissing needs no confirm; toast `home.improve.dismissed` with Undo.
- **Disclosure**: Improve list dismissible; Advanced sections only when on.
- **Wireframe 375px**:
```
┌─────────────────────────┐
│ ☰  Home                 │
│ Paste a job, see how    │
│ Eve matches, get docs.  │
│ ┌ banner (if any) ────┐ │
│ ✋ Needs you · 2 ▸ (if) │
│ ─────────────────────── │
│ Paste a job             │
│ Helper line             │
│ ┌─────────────────────┐ │
│ │ link or description │ │
│ └─────────────────────┘ │
│ [   Check this job    ] │
│ ─────────────────────── │
│ ● Good match  Senior…   │
│   Acme · reason line    │
│   74% of core resp...   │
│ [Prepare resume & CL]   │
│ Open job                │
│ ─────────────────────── │
│ Recent applications     │
│ Title · Co.  Draft  3d  │
│ ...(max 5)  View all ▸  │
│ ─────────────────────── │
│ Improve your results    │
│ ○ Job preferences    ▸  │
│ ✓ Contact details       │
│ Dismiss                 │
└─────────────────────────┘
```
**1280px** (760px column, single column; no side rail):
```
Home                                   (page title, 36px)
Description sentence.
─────────────────────────────────────────────
Paste a job
[ link or description ........................ ] [Check this job]
─────────────────────────────────────────────
● Good match   Senior Engineer · Acme                [Prepare resume and cover letter]
Reason line.                                         Open job
74% of core responsibilities backed by your profile.
─────────────────────────────────────────────
Recent applications                                  View all
Title      Company   Draft       Mar 3
─────────────────────────────────────────────
Improve your results                                 Dismiss
○ Job preferences — helper                           Open
```
The paste field and submit sit on one row from sm (field flexes, button right); at 375px the button is full-width under the field.

### Improve your results
Specified inside Home above. It is a Section, not a page. Each linked destination is an existing screen (Settings sections, Profile, `/existing-applications`, Find jobs "Set up alerts").

### Settings (`/settings`)

- **Goal**: change preferences and criteria; switch Advanced.
- **Primary action**: existing per-section Save buttons stay (each section is its own form, one filled button visible at a time because sections save independently; unchanged).
- **Reading order (Advanced off)**: title `settings.title`, description; Job preferences; Job criteria; Contact details; "Advanced: automatic applying" (`settings.advanced.heading`) with `settings.advanced.description` (two sentences) and the Switch labelled `settings.advanced.switchLabel`; link row "Data and privacy" `settings.privacyLink`; link "Jobs you've already applied to" `settings.existingLink`.
- **Advanced on** additionally shows the ATS minimum and cap warning sections as today. Monthly cost and the global pause control move to the Pause and cost page.
- **Advanced section layout**: `layout="split"` (title and description left, switch right from lg). The switch has a saving state (spinner in place of thumb glow, `aria-busy`), and on failure reverts and shows an inline error line under it (`settings.advanced.error`). Locked state: Switch `disabled`, helper `settings.advanced.locked` with link `settings.advanced.lockedLink` to the automatic-on control. The helper text is associated with the switch via `aria-describedby` so assistive tech reads why it is disabled.
- **Wireframe 375px**:
```
┌─────────────────────────┐
│ ☰  Settings             │
│ Desc sentence.          │
│ ─ Job preferences ───── │
│ ...fields               │
│ ─ Job criteria ──────── │
│ ─ Contact details ───── │
│ ─ Advanced: automatic ─ │
│   applying              │
│ Two plain sentences.    │
│ [ ◯──  ] Show automatic │
│          applying       │
│ (locked note when on)   │
│ ─────────────────────── │
│ Data and privacy ▸      │
└─────────────────────────┘
```
1280px: split sections (15rem title column, content right) as today.

### Advanced-on: "Automatic applying" group and pages

- **Goal**: let the user who chose Advanced reach each automation item with a plain label.
- **Nav labels (working proposals for the Copywriter to finalise, ids in COPY SLOTS)**: Activation Gate to "Check first sends" (the user reviews sample sends before automatic turns on); Blocked to "Blocked" (keep, already plain); Uncertain to "Unsure sends"; Form answers (fixed); Pause and cost (fixed).
- **Pages**: `/activation`, `/blocked`, `/uncertain`, `/answers` are unchanged in content. Each keeps its own title; the title and the nav label match. **Pause and cost** is a new page (route chosen by the Architect) that holds, unchanged, the Monthly cost section and the global pause control moved out of Settings. Title `pauseCost.title`, one-sentence description `pauseCost.description`.
- **Hidden-route note** (Advanced off, direct visit): inside the shell, the page body shows a soft muted fill panel (not a card): `hidden.note` and one outline button `hidden.turnOn` (a filled button is not used; Advanced is a visibility choice and the page has no other primary). Pressing it writes the flag and the page then loads its content. Failure keeps the note and shows `hidden.error`. A Needs-you item that is non-zero still shows the page content with Advanced off? No: the route follows AC-3.6 always; the Needs-you entry links to the page, which shows content when counts are non-zero is NOT specified by the PRD, so this spec requires: **a link from the Needs-you entry or Home Needs you row opens the real page content even with Advanced off** (route state `?from=needs-you` is the Architect's choice). See Open design questions Q1.
- **Automatic-on state in Advanced**: the existing Automation status card on Home shows the Advanced lock reference line `home.automation.advancedLocked` ("Advanced stays on while automatic applying is on").

### Find jobs (`/find-jobs`; `/stack-posts` and `/sources` redirect to sections)

- **Goal**: find roles to paste, and optionally set up alerts.
- **Primary action**: none filled by default. If the user has no feeds and has not opened Set up alerts, the primary action is the "Set up alerts" disclosure's filled "Set up alerts" button? No: rule 1. The page's primary is the first search link as an outline link; "Set up alerts" expands a section, it is outline. The page therefore has no filled button; this is allowed (rule 1 says "one at most").
- **Reading order**:
  1. Title `find.title`, description `find.description` (AC-8.1).
  2. Section "Search for roles": `find.search.heading`, helper, the existing search-link list (hiring and practitioner search links as rows with an external-link icon). 
  3. Section "Hiring posts": `find.hiring.heading`, the existing Hiring posts list (rows, 3-line max, status word per posting, each linked to detail).
  4. Section "Stack posts": `find.stack.heading`, helper, the existing Stack posts list (practitioner posts). Same row grammar.
  5. Section "Set up alerts" (`find.alerts.heading`, `find.alerts.description`), collapsed by default (`Collapsible`, button labelled with heading and chevron, `aria-expanded`). Expanded contents in this order:
     a. Permitted-use step `find.alerts.confirm.*` (first, visible whenever unconfirmed; feeds below are disabled with `aria-describedby` to it until confirmed. Same endpoints and refusals).
     b. "Alert feeds" list and "Hiring alert feeds" list with add and remove controls as today.
     c. Operator only: sub-section "Job boards checked each morning": `find.boards.heading`, one line `find.boards.description` ("Eve checks these job boards every morning"), then the remote boards and employer-list approval controls unchanged. Non-Operators do not see it.
- **Disclosure**: Set up alerts and everything inside it. Deep links `/sources` open and scroll to the job boards sub-section (Operator) or the top of Set up alerts (non-Operator); `/stack-posts` scrolls to Stack posts; both move focus to that section heading (`tabIndex=-1`).
- **Wireframe 375px**:
```
┌─────────────────────────┐
│ ☰  Find jobs            │
│ Desc sentence.          │
│ ─ Search for roles ──── │
│ Hiring posts search ↗   │
│ Practitioner search ↗   │
│ ─ Hiring posts ──────── │
│ ● Not a match  Title    │
│   Company · reason      │
│ ...      Show more      │
│ ─ Stack posts ───────── │
│ ...                     │
│ ─ Set up alerts ─────▾  │
│ Desc. (collapsed)       │
└─────────────────────────┘
```
1280px: 1120px list column; rows show company, status, date on one line; the sections otherwise stack.

### Jobs (`/postings`)

Existing list page. Tabs renamed (AC-4.5): **Good matches**, **Not a match**, **All**. Each row shows one of the five posting words as an icon plus text badge, the reason line below (<= 2 lines), and the hidden-count line stays. Page description `jobs.description`. No layout change.

### Posting detail (`/postings/:id`)

No layout change. The status badge uses the five words; the reason line sits under it; the "Manual Application" badge is removed and the detail line `posting.detail.applyOnSite` replaces it. Rule results (Met, Unverified, Violated, Not applicable) are unchanged. The Prepare action keeps its place; with Advanced off its not-a-match path uses the Home dialog wording (`home.confirm.anyway.*`).

### Applications board (`/applications`)

- **Goal**: see and move applications by stage.
- **Primary action**: none filled in the board (the page's job is review). "Delete detailed records" stays on the List view's toolbar as today.
- **Reading order**: 1. Title `applications.title`, description `applications.description`. 2. View toggle (ToggleGroup, 2 options "Board" and "List", `applications.view.board`/`.list`; the choice is remembered per browser with localStorage in a try/catch, default Board). 3. Retention notice (existing) when filtered. 4. Board or List.
- **Columns**: Draft, Applied, Interview, Offer, Closed always; Sending and Needs you inserted before Draft only when they hold items and Advanced is on, and Needs you also when the AC-3.7 safety rule applies. Column header: word, count, 12.5px muted. Empty columns show `applications.column.empty.{draft|applied|interview|offer|closed}`, one line, muted.
- **Card** (stand-alone object, so a card is allowed; hairline ring, no shadow): line 1 job title (ellipsis at 2 lines); line 2 company; line 3 reason line or date (1 line, ellipsis); a "Move to" icon button (MoreHorizontal, `aria-label` "Move {title} to…") top right. The whole card title is a link to Application detail. No status badge on a card because the column is the status. Automatic Applications show a small `Sending`/`Needs you` word only through the column.
- **Move to menu** (`DropdownMenu`, keyboard: Enter or Space on the button, arrow keys, Esc closes and returns focus to the button): items are the columns the card may move to. Draft card: "Applied" labelled `applications.move.applied` ("I applied"). Applied card: Interview, Offer, Closed. Interview card: Applied?? No: backward moves edit the placing Outcome (r1: never delete, no delete endpoint); Interview card: Offer, Closed, and "Back to Applied". Offer card: Interview, Closed, "Back to Applied". Closed card: "Back to Applied" (and others by recorded outcome). Applied card has no "Back to Draft"; instead a disabled menu item `applications.move.noDraft` with description why (AC-6.5). Automatic Applications in Sending or Needs you show no Move to; the menu is replaced by a link to their existing page (`applications.move.automaticLink`).
- **Draft to Applied**: opens `ConfirmDialog`, title `applications.confirm.applied.title` (<= 6 words), body states that this is saved permanently and can't be undone, buttons Cancel / `applications.confirm.applied.confirm`. After: card moves, toast `applications.toast.applied`.
- **Applied to Interview/Offer/Closed** and backward moves: no confirm (reversible by Undo); toast with Undo `applications.toast.moved`. Closed from Interview or Offer records `rejection`; the menu item label is "Closed" and the dialog is not shown.
- **Drag**: optional, pointer only, with a drop outline on columns; keyboard users never need it. Dropping onto an invalid column snaps back with `applications.drag.invalid` announced.
- **Wireframe 1280px** (board):
```
Applications                                       [Board|List]
Description sentence.
────────────────────────────────────────────────────────────────────
Draft 3       Applied 5      Interview 1    Offer 0       Closed 4
┌──────────┐  ┌──────────┐   ┌──────────┐   (empty line)  ┌────────┐
│Title   ⋯ │  │Title   ⋯ │   │Title   ⋯ │                 │Title ⋯ │
│Company   │  │Company   │   │Company   │                 │Company │
│Reason/date│ │Date      │   │Date      │                 │Date    │
└──────────┘  └──────────┘   └──────────┘                 └────────┘
```
Columns are equal width, `minmax(220px,1fr)`, in a 1120px container; Sending/Needs you add columns and the grid scrolls horizontally (`overflow-x:auto`, focusable region labelled "Applications board") rather than shrinking below 220px.
- **Wireframe 375px**: columns are a single list of **collapsible column sections** stacked vertically (not horizontal scroll), each with a header "Draft 3" and a chevron; Draft and the first non-empty column are expanded by default. Cards are full-width rows. This keeps the 375px reading order one-dimensional.
```
┌─────────────────────────┐
│ ☰  Applications         │
│ [Board|List]            │
│ ▾ Draft            3    │
│   Title            ⋯    │
│   Company · reason      │
│ ▸ Applied          5    │
│ ▸ Interview        1    │
│ ▸ Offer            0    │
│ ▸ Closed           4    │
└─────────────────────────┘
```
- **List view**: the existing table with its toolbar, plus a "Stage" column (the board word) in place of the many status words. 25 rows per page as today.

### Application detail (`/applications/:id`)

Existing page. Adds (AC-6.8): a "Documents" section linking to the Application's tailored resume and cover letter (`application.documents.heading`, links). Status shows the single board word; sub-states appear only in the reason line.

---

## Screen and component inventory

| Screen / component | Purpose | Key elements | Notes |
|---|---|---|---|
| Sidebar (6 + group) | Navigation | Wordmark, Needs-you strip, six items, Advanced group | Skeleton while flag loads |
| Upload (`/upload`) | Resume + consent + confirm | Consent line, drop target, review UI, "Use this profile" | New route; replaces Privacy approval and Profile first-run |
| Home | Paste front door | Paste field, result row, Recent applications, Improve list, banners, Needs you | Advanced sections gated |
| ResultRow | Job result in place | Status badge, reason, Match line, Prepare | New component |
| Improve your results | Optional setup | 5 rows with Done/Not done, Dismiss | New component; replaces checklist when Advanced off |
| Prepare-anyway dialog | Consequential confirm | Title, body, Cancel, confirm | `ConfirmDialog` |
| Settings > Advanced | The one switch | Switch, description, locked note, error | Split Section |
| Hidden-route note | Direct visit, Advanced off | Muted panel, "Turn on Advanced" | New component |
| Pause and cost page | Monthly cost + global pause | Moved existing sections | New route |
| Find jobs | Discovery | Search links, Hiring posts, Stack posts, Set up alerts | Merges Stack posts and Sources |
| Set up alerts | Alert setup | Permitted-use step, feeds, Operator job boards | `Collapsible` |
| Jobs | Ranked postings | Tabs Good matches / Not a match / All | Renamed |
| Applications board | Track stages | Columns, cards, Move to menu, View toggle | New; List kept |
| Move-to menu | Keyboard-accessible move | DropdownMenu | Per card |
| "I applied" dialog | Permanent move | ConfirmDialog | AC-6.3 |
| "Eve is simpler now" note | One-time notice | Alert note, Dismiss | Existing Advanced-off accounts |
| Pause banner | Delayed checks | Alert, link to Pause and cost | Always visible when active |
| Empty states, error alerts, skeletons | See below | `QuietEmpty`, `LoadErrorAlert`, `Skeleton` | Reused |

---

## Feedback matrix

| Event | Pattern | Tone | Weight | Icon | Copy slot | Recovery |
|---|---|---|---|---|---|---|
| Resume upload failed | Alert panel | destructive | strong | CircleAlert | `upload.error.upload` | Try again |
| Resume could not be read | Alert panel | destructive | strong | CircleAlert | `upload.error.read` | Try again; enter on Profile |
| Profile in use confirmed | Navigate to Home + toast | success | plain | CircleCheck | `upload.toast.confirmed` | none |
| Consent approved by Operator | Toast | success | plain | CircleCheck | `upload.toast.consent` | none |
| Pasted text empty or not a job | Inline field error | destructive | plain | CircleAlert | `home.paste.error.invalid` | edit field |
| Paste fetch failed | Inline alert under field | destructive | strong | CircleAlert | `home.paste.error.fetch` | Try again |
| Job saved, checking | Status label | neutral | outline | Loader | `status.checking` | none |
| Job waiting (pause or not enabled) | Status label + reason | neutral | outline | Clock | `status.checking` + `home.result.waiting.*` | none |
| Check finished: Good match | Status label | success | strong | CircleCheck | `status.goodMatch` | Prepare |
| Check finished: Not a match | Status label + reason | neutral | plain | CircleSlash | `status.notMatch` | Prepare anyway (if allowed) |
| Check failed | Status label + inline retry | destructive | strong | CircleAlert | `status.couldntCheck` | Check again |
| Hidden by criteria | Status label + reason | neutral | plain | EyeOff | `status.hidden` | Open job; edit criteria |
| Prepare started | Inline in result | neutral | outline | Loader | `home.result.preparing` | none |
| Prepare failed | Alert panel | destructive | strong | CircleAlert | `home.result.prepareFailed` | Try again |
| Prepare anyway confirm | Confirmation dialog, then inline outcome | warning | strong | TriangleAlert | `home.confirm.anyway.*` | Cancel |
| Pause or cost pause active | Persistent banner | warning | strong | PauseCircle | `home.banner.pause` | link to Pause and cost |
| Non-Operator waiting for checks | Inline reason | info | plain | Clock | `home.result.waiting.notEnabled` | none |
| Improve list dismissed | Toast with Undo | neutral | plain | Info | `home.improve.dismissed` | Undo |
| Advanced switched on or off | Switch state + toast | neutral | plain | Info | `settings.advanced.toast.on` / `.off` | switch back |
| Advanced write failed | Inline error under switch | destructive | plain | CircleAlert | `settings.advanced.error` | try again |
| Advanced off refused (automatic on) | Locked switch + inline note | warning | plain | Lock | `settings.advanced.locked` | link to control |
| Flag read failed | Safe view silently; no banner | none | n/a | none | none | reload |
| Hidden route, Advanced off | Muted panel | neutral | plain | EyeOff | `hidden.note` | Turn on Advanced |
| Move Draft to Applied | Confirmation dialog, then toast | warning | strong | TriangleAlert | `applications.confirm.applied.*`, `applications.toast.applied` | none (permanent) |
| Move to Interview, Offer, Closed | Toast with Undo | neutral | plain | CircleCheck | `applications.toast.moved` | Undo |
| Move refused (state conflict) | Alert panel | destructive | strong | CircleAlert | `applications.move.error` | Try again |
| Move Applied back to Draft | Disabled menu item with reason | neutral | plain | Lock | `applications.move.noDraft` | none |
| Move failed on network | Inline alert on the card list | destructive | strong | CircleAlert | `applications.move.error` | Try again |
| Board load failed | Alert panel | destructive | strong | CircleAlert | existing `LoadErrorAlert` | Try again |
| Needs-you items exist | Nav strip + Home section | destructive | strong | Hand | `nav.needsYou.entry`, `home.needsYou.heading` | open page |
| Feed added, removed | Toast | success | plain | CircleCheck | `find.alerts.toast.*` | Undo where present |
| Permitted-use unconfirmed | Inline step in Set up alerts | warning | strong | ShieldCheck | `find.alerts.confirm.*` | Confirm |
| Scheduled boards approval (Operator) | Existing controls | unchanged | unchanged | unchanged | `find.boards.*` | existing |

---

## Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Posting: Checking | outline | neutral | Loader (Clock when waiting) | In progress, no action |
| Posting: Good match | strong | success | CircleCheck | The user can act now |
| Posting: Not a match | plain | neutral | CircleSlash | Settled; the reason matters more than the badge |
| Posting: Couldn't check | strong | destructive | CircleAlert | User must retry |
| Posting: Hidden | plain | neutral | EyeOff | Settled; by the user's own criteria |
| Application column: Draft | outline | neutral | FilePen | In progress until the user applies |
| Application column: Applied | plain | success | CircleCheck | Settled fact |
| Application column: Interview | strong | info | CalendarClock | Time-bound, needs prep |
| Application column: Offer | strong | success | Gift | Decision needed |
| Application column: Closed | plain | neutral | Archive | Settled |
| Application column: Sending (Advanced on) | outline | neutral | Send | In progress |
| Application column: Needs you (Advanced on or safety) | strong | destructive | Hand | The user must act |

Plain neutral rows are genuinely secondary: Not a match, Hidden, Closed are end states whose reason line carries the detail.

---

## Copy slots

Convention: IDs are `screen.element.state`. Budgets follow the AGENTS text budget (heading <= 8 words, body <= 25 words, overlay titles <= 6 words, list row <= 3 lines). `Gherkin` column lists the feature file area when a scenario fixes text; the Copywriter reads the `gherkin/` files for exact strings. PENDING-COPY labels in Gherkin resolve to slots below.

### Shell and navigation

| ID | Where | Situation | Condition | Intent | Budget | Gherkin |
|---|---|---|---|---|---|---|
| `nav.item.home` / `.jobs` / `.findJobs` / `.applications` / `.profile` / `.settings` | Sidebar | Always | six defaults | Fixed names: Home, Jobs, Find jobs, Applications, Profile, Settings (exact) | 1-2 words | navigation.feature |
| `nav.group.automatic` | Sidebar group heading | Advanced on | | Name the group "Automatic applying" (exact) | 2 words | navigation.feature |
| `nav.item.gate` | Sidebar | Advanced on | | Plain label for Activation Gate: reviewing first sends before automatic turns on. Proposal "Check first sends" | <= 3 words | PENDING-COPY |
| `nav.item.blocked` | Sidebar | Advanced on | | Plain label for Blocked Applications. Proposal "Blocked" | <= 2 words | PENDING-COPY |
| `nav.item.uncertain` | Sidebar | Advanced on | | Plain label for Uncertain Submissions. Proposal "Unsure sends" | <= 3 words | PENDING-COPY |
| `nav.item.formAnswers` | Sidebar | Advanced on | | "Form answers" (exact) | 2 words | navigation.feature |
| `nav.item.pauseCost` | Sidebar | Advanced on | | "Pause and cost" (exact) | 3 words | navigation.feature |
| `nav.needsYou.entry` | Sidebar strip | Count > 0, any Advanced state | | Say something needs the user, with the count | <= 3 words + count | safety scenarios |
| `nav.needsYou.aria` | Sidebar strip | Same | | Accessible name including count and kinds | <= 12 words | |

#### Needs-you list rows (added in r1)

| ID | Where | Situation | Condition | Intent | Budget | Gherkin |
|---|---|---|---|---|---|---|
| `needs.blocked.label` / `.link` | List row, Home row | Blocked count n | n >= 1 | Plain fact that n applications are stuck (singular and plural); link opens Blocked | <= 8 words / <= 3 words | navigation.feature |
| `needs.uncertain.label` / `.link` | Same | Unsure-send count n | n >= 1 | Plain fact that Eve is unsure about n sends; link opens Unsure sends | <= 9 words / <= 4 words | navigation.feature |
| `needs.sameCompany.label` / `.link` | Same | Held for same-company review | n >= 1 | Plain fact that n applications are on hold for the same company; link opens Blocked | <= 12 words / <= 3 words | navigation.feature |
| `needs.sample.label` / `.link` | Same | Sample awaiting review | n >= 1 | Plain fact that n samples wait for review; link opens Check first sends | <= 10 words / <= 4 words | navigation.feature |

### Upload

| ID | Where | Situation | Condition | Intent | Budget | Gherkin |
|---|---|---|---|---|---|---|
| `upload.title` | Page title | Always | | Ask for the resume | <= 5 words | |
| `upload.description` | Under title | Always | | One sentence: what Eve does with the resume (build a profile used to check jobs and write documents) | <= 25 words | AC-8.1 |
| `upload.section.resume` | Section heading | State A/B | | Name the resume step | <= 4 words | |
| `upload.consent.line` | Above drop target | Operator without approval, Operator with approval | | One short line: sending resume facts to the AI provider needs approval; points to terms | <= 25 words | AC-2.2 |
| `upload.consent.link` | Link in line | Always | | Link text to terms (`/privacy#ai-provider`) | <= 4 words | |
| `upload.consent.approve` | Button (outline) | Operator, no approval | | Record approval | <= 3 words | |
| `upload.consent.operatorApproved` | Line | Non-Operator, or Operator with approval | | State that the person who runs this Eve has approved the AI provider; no control (AC-2.2a) | <= 25 words | AC-2.2a |
| `upload.consent.pendingNonOperator` | Line | Non-Operator, approval not yet given | | Say approval is pending from the person who runs this Eve; no control (added in r1) | <= 12 words | onboarding.feature |
| `upload.drop.prompt` | Drop target | State A | | Say where to drop the file | <= 8 words | |
| `upload.drop.choose` | Button | State A | | Open the file picker | <= 3 words | |
| `upload.drop.helper` | Helper | State A | | Accepted types and max size | <= 15 words | |
| `upload.reading.status` | Status line (live) | State B | | Eve is reading the resume | <= 8 words | |
| `upload.review.heading` | Section heading | State C | | "What Eve read" in plain words | <= 5 words | |
| `upload.review.intro` | Intro | State C | | Ask the user to check the facts; say nothing is used until they confirm | <= 25 words | AC-2.3 |
| `upload.review.confirm` | Primary button | State C | | "Use this profile" (exact) | 4 words | AC-2.3 |
| `upload.error.upload` | Alert | Upload failed | | What failed, what to do | <= 25 words | |
| `upload.error.read` | Alert | Reading failed | | What failed, retry or enter facts on Profile | <= 25 words | |
| `upload.error.empty` | Field error under drop target | Empty file | | Say the file is empty; choose another (added in r1) | <= 12 words | onboarding.feature |
| `upload.error.tooLarge` | Field error | Over the size limit | | Say the file is too large and give the limit {size} (added in r1) | <= 12 words | onboarding.feature |
| `upload.error.type` | Field error | Unsupported type | | Say the type is not supported and list {types} (added in r1) | <= 12 words | onboarding.feature |
| `upload.retry` | Alert action | Both errors | | Try again | 2 words | |
| `upload.toast.confirmed` | Toast | After confirm | | Profile ready | <= 6 words | |
| `upload.toast.consent` | Toast | After approval | | Approval saved | <= 6 words | |

### Home

| ID | Where | Situation | Condition | Intent | Budget | Gherkin |
|---|---|---|---|---|---|---|
| `home.title` | Page title | Always | | "Home" (exact) | 1 word | |
| `home.description` | Under title | Always | | One sentence: paste a job, see the match, get documents | <= 25 words | AC-8.1 |
| `home.paste.heading` | Section | Always | | Name the paste step | <= 4 words | |
| `home.paste.helper` | Helper | Always | | Link or description both work | <= 20 words | |
| `home.paste.label` | Field label (visible) | Always | | Label for the field | <= 4 words | |
| `home.paste.placeholder` | Field | Empty | | Example of link or text | <= 10 words | |
| `home.paste.submit` | Button (filled) | No result yet | | Start the check | <= 3 words | |
| `home.paste.error.invalid` | Field error | Not a job | | What is wrong, what to paste | <= 15 words | |
| `home.paste.error.fetch` | Inline alert | Fetch failed | | Link couldn't be read; paste the description | <= 20 words | |
| `home.paste.noProfile` | Replaces box | No profile or no approval | | One link back to Upload | <= 15 words | AC-1.7 |
| `home.paste.noProfile.link` | Link | Same | | Go to the upload step | <= 4 words | |
| `home.result.reason.*` | Reason line | One variant per posting word and per not-a-match rule | | Why this status in plain words; reworded from today's reasons | <= 25 words | status feature files |
| `home.result.match` | Match line | Match known | | Exact: "{p}% of core responsibilities backed by your profile" | 1 line | AC-1.2 |
| `home.result.matchPending` | Match line | Check running | | Match shows when check finishes | <= 10 words | |
| `home.result.waiting.notEnabled` | Reason | Non-Operator | | Job saved; checks not turned on for the account; no promise of a time | <= 25 words | AC-1.6a |
| `home.result.waiting.pause` | Reason | Pause active | | Job saved; checked after the pause date | <= 25 words | AC-1.6 |
| `home.result.prepare` | Button | Good match, or after check | | Exact: "Prepare resume and cover letter" | 5 words | AC-1.2 |
| `home.result.prepareAnyway` | Button (outline) | Not a match, overridable | | Offer to prepare anyway; no "Override" | <= 4 words | AC-1.3 |
| `home.result.preparing` | Inline status | Preparing | | Documents are being written | <= 8 words | |
| `home.result.openApplication` | Link | After prepare | | Open the Application | <= 4 words | |
| `home.result.prepareFailed` | Alert | Prepare failed | | What failed, retry | <= 20 words | |
| `home.result.checkAgain` | Button | Couldn't check | | Check again | 2 words | |
| `home.result.openJob` | Link | Always | | Open the job | <= 3 words | |
| `home.confirm.anyway.title` | Dialog title | Prepare anyway | | Ask to continue anyway | <= 6 words | AC-1.3 |
| `home.confirm.anyway.body` | Dialog body | Same | | Recap the reason; say Eve will still use only profile facts | <= 25 words | |
| `home.confirm.anyway.confirm` | Dialog button | Same | | Confirm | <= 3 words | |
| `home.banner.pause` | Alert | Global or cost pause | | Plain banner with date; pasted job saved. Example from PRD | <= 25 words | AC-1.6 |
| `home.banner.pause.link` | Link in banner | Same | | Go to pause control | <= 4 words | |
| `home.needsYou.heading` | Section | Count > 0 | | Say something needs the user | <= 4 words | AC-3.7 |
| `home.recent.heading` | Section | Always | | Recent applications | <= 3 words | |
| `home.recent.viewAll` | Link | Has any | | View all on the board | <= 4 words | |
| `home.recent.empty` | Empty | None yet | | What appears here; the one action (paste a job above) | <= 25 words | AC-8.2 |
| `home.improve.heading` | Section | Not done, not dismissed | | "Improve your results" (exact) | 3 words | AC-2.4 |
| `home.improve.description` | Under heading | Same | | Optional; Eve works without these | <= 20 words | |
| `home.improve.item.preferences` / `.criteria` / `.contact` / `.existing` / `.alerts` | Row title | Five | | Titles per PRD: Job preferences, Job criteria, Contact details, Jobs you've already applied to, Set up job alerts | <= 5 words | AC-2.4 |
| `home.improve.helper.*` | Row helper (five) | Five | | What it does and the fallback if skipped (preferences: defaults apply; existing: prevents duplicates) | <= 20 words | AC-2.4 |
| `home.improve.done` / `.notDone` | Row status text | Per state | | Done / Not done (with icon) | 1-2 words | AC-2.5 |
| `home.improve.open` | Row link | Five | | Go to the screen | <= 2 words | |
| `home.improve.dismiss` | Ghost button | Always | | Hide the list | <= 3 words | AC-2.5 |
| `home.improve.dismissed` | Toast | After dismiss | | Hidden; Undo | <= 8 words | |
| `home.simplerNote.title` | Alert title | Existing Advanced-off account, once | | "Eve is simpler now" (exact) | <= 5 words | AC-7.3 |
| `home.simplerNote.body` | Alert body | Same | | Say automation is in Settings, Advanced | <= 25 words | AC-7.3 |
| `home.simplerNote.dismiss` | Button | Same | | Got it | <= 2 words | |
| `home.automation.advancedLocked` | Line on Automation card | Advanced on, automatic on | | Advanced stays on while automatic applying is on | <= 15 words | AC-3.5 |

### Settings and Advanced

| ID | Where | Situation | Condition | Intent | Budget | Gherkin |
|---|---|---|---|---|---|---|
| `settings.title` / `.description` | Page | Always | | "Settings" + one sentence | 1 word / <= 25 words | AC-8.1 |
| `settings.advanced.heading` | Section | Always | | "Advanced: automatic applying" (exact) | 3 words | AC-3.1 |
| `settings.advanced.description` | Section | Always | | Exactly two plain sentences: what appears when on, that nothing is sent by turning it on | <= 40 words (two sentences, written reason: PRD asks for two) | AC-3.1 |
| `settings.advanced.switchLabel` | Switch label | Always | | Name the switch | <= 5 words | |
| `settings.advanced.locked` | Helper | Automatic on | | Turn off automatic applying first | <= 20 words | AC-3.5 |
| `settings.advanced.lockedLink` | Link | Same | | Go to the control | <= 4 words | |
| `settings.advanced.error` | Inline error | Write failed or refused | | Couldn't change; try again | <= 15 words | AC-3.9 |
| `settings.advanced.toast.on` / `.off` | Toast | After write | | State what appeared or went away | <= 8 words | |
| `settings.privacyLink` / `settings.existingLink` | Link rows | Always | | Data and privacy; Jobs you've already applied to | <= 5 words | |
| `pauseCost.title` / `.description` | Page | Advanced on | | "Pause and cost" + one sentence | <= 4 words / <= 25 words | |
| `hidden.note` | Panel | Direct visit, Advanced off | | Exact: "This is part of Advanced: automatic applying." | 1 sentence | AC-3.6 |
| `hidden.turnOn` | Button | Same | | "Turn on Advanced" (exact) | 4 words | AC-3.6 |
| `hidden.error` | Inline error | Write failed | | Couldn't turn on; try again | <= 15 words | |

### Find jobs and Jobs

| ID | Where | Situation | Condition | Intent | Budget | Gherkin |
|---|---|---|---|---|---|---|
| `find.title` / `.description` | Page | Always | | "Find jobs" + one sentence | 2 words / <= 25 words | AC-8.1 |
| `find.search.heading` / `.helper` | Section | Always | | Search links for hiring and practitioner posts | <= 4 words / <= 20 words | AC-5.1 |
| `find.hiring.heading` / `.helper` | Section | Always | | Hiring posts | <= 4 words / <= 20 words | AC-5.1 |
| `find.hiring.empty` | Empty | No posts | | What appears; the action (set up alerts or use search links) | <= 25 words | AC-8.2 |
| `find.stack.heading` / `.helper` / `.empty` | Section | Always | | Stack posts, in plain words, one-line what they are | <= 4 / <= 20 / <= 25 words | AC-5.3 |
| `find.alerts.heading` / `.description` | Collapsible | Always | | "Set up alerts" (exact) + what alerts do | 3 words / <= 25 words | AC-5.2 |
| `find.alerts.confirm.title` / `.body` / `.button` | Step | Unconfirmed | | "Confirm you may use these feeds" (exact title); one-line why; button | <= 6 / <= 25 / <= 3 words | AC-5.2, AC-5.4 |
| `find.alerts.feeds.heading` / `.empty` | Subsection | Always | | Alert feeds in plain words; empty says what appears and the add action | <= 4 / <= 25 words | |
| `find.alerts.hiringFeeds.heading` / `.empty` | Subsection | Always | | Hiring alert feeds in plain words | <= 4 / <= 25 words | |
| `find.alerts.toast.added` / `.removed` | Toast | After change | | Feed saved/removed | <= 6 words | |
| `find.boards.heading` / `.description` | Operator sub-section | Operator only | | Job boards; exact intent: "Eve checks these job boards every morning" | <= 4 / <= 15 words | AC-5.2, NQ-3 |
| `jobs.title` / `.description` | Jobs page | Always | | "Jobs" + one sentence | 1 word / <= 25 words | AC-8.1 |
| `jobs.tab.good` / `.notMatch` / `.all` | Tabs | Always | | Exact: Good matches, Not a match, All | <= 2 words | AC-4.5 |
| `jobs.hiddenCount` | Line | Hidden > 0 | | Existing line reworded to "Hidden" | <= 15 words | |
| `jobs.empty.*` (three) | Empty | Per tab | | What appears here, the one action | <= 25 words | AC-8.2 |
| `posting.detail.applyOnSite` | Detail line | Unsupported Application System | | Exact: "You'll apply on the employer's site" | 1 line | R4 map |

### Status words

| ID | Where | Situation | Condition | Intent | Budget |
|---|---|---|---|---|---|
| `status.checking` / `.goodMatch` / `.notMatch` / `.couldntCheck` / `.hidden` | Badges on Home, Jobs, Find jobs, detail | Always | | Exact posting words: Checking, Good match, Not a match, Couldn't check, Hidden | <= 3 words |
| `status.reason.*` | Reason lines | Per backend reason | | Today's reasons reworded to the new terms | <= 25 words |
| `status.app.draft` / `.applied` / `.interview` / `.offer` / `.closed` | Column heads, List "Stage", detail | Always | | Exact: Draft, Applied, Interview, Offer, Closed | 1 word |
| `status.app.sending` / `.needsYou` | Column heads | Advanced on or safety | | Sending, Needs you | <= 2 words |
| `status.app.reason.*` | Card reason lines | Per sub-state (writing documents, couldn't make documents, queued for tomorrow, CAPTCHA, employer asked for something, sample awaiting review, same-company review) | | Sub-state in plain words; never a second badge | <= 12 words |

### Applications board

| ID | Where | Situation | Condition | Intent | Budget | Gherkin |
|---|---|---|---|---|---|---|
| `applications.title` / `.description` | Page | Always | | "Applications" + one sentence | 1 word / <= 25 words | AC-8.1 |
| `applications.view.board` / `.list` | Toggle | Always | | Board, List | 1 word | AC-6.1 |
| `applications.view.aria` | Toggle group | Always | | Name the control | <= 5 words | |
| `applications.board.aria` | Region | Always | | "Applications board" | <= 3 words | |
| `applications.column.empty.draft` / `.applied` / `.interview` / `.offer` / `.closed` | Empty column | Per column | | One line: what lands here | <= 15 words | AC-8.2 |
| `applications.empty` | Whole board empty | No Applications | | What appears; the one action (paste a job on Home) | <= 25 words | AC-8.2 |
| `applications.card.moveAria` | Menu button | Per card | | "Move {title} to…" | <= 6 words | AC-6.6 |
| `applications.move.menuLabel` | Menu | Open | | Name the menu | <= 3 words | |
| `applications.move.applied` | Menu item | Draft card | | "I applied" (exact) | 2 words | AC-6.3 |
| `applications.move.interview` / `.offer` / `.closed` / `.backToApplied` | Menu items | Per card | | Target column | <= 3 words | AC-6.4 |
| `applications.move.backToInterview` | Menu item | Offer card | | "Back to Interview" (added in r1) | <= 3 words | AC-6.5 |
| `applications.move.noTarget.sending` / `.needsYou` | Disabled item + reason | Any card, Sending or Needs you as target | | Say Eve sets that column, so cards cannot be moved there (added in r1) | <= 12 words | AC-6.7 |
| `applications.move.noDraft` | Disabled item + reason | Applied card | | Can't go back to Draft; the record can't be undone | <= 20 words | AC-6.5 |
| `applications.move.automaticLink` | Link | Automatic card | | Where to act on it | <= 4 words | AC-6.7 |
| `applications.confirm.applied.title` | Dialog title | Draft to Applied | | Ask to mark as applied | <= 6 words | AC-6.3 |
| `applications.confirm.applied.body` | Dialog body | Same | | Say it records you applied and can't be undone | <= 25 words | AC-6.3 |
| `applications.confirm.applied.confirm` | Dialog button | Same | | Confirm applied | <= 3 words | |
| `applications.toast.applied` / `.moved` | Toast | After move | | Moved to {column}; Undo where possible | <= 8 words | |
| `applications.move.error` | Alert | Move failed | | What failed, retry | <= 20 words | |
| `applications.drag.invalid` | Live region | Invalid drop | | Can't move there; point to Move to… (r1: shortened to fit the cap, proposal "Can't move there. Use Move to…", 6 words) | <= 10 words | |
| `applications.list.stage` | List column | List view | | "Stage" column header | 1 word | |
| `application.documents.heading` / `.resume` / `.coverLetter` | Detail section | Always | | Links to documents | <= 4 words | AC-6.8 |

### Sidebar skeleton, errors

All existing `LoadErrorAlert`, 404, 500 and sign-in copy is unchanged (no new slot). **None** for other surfaces.

---

## Interaction patterns

**Loading**
- Nav: skeleton, six rows, no group, until the flag resolves (no flash).
- Home: paste box renders immediately; Recent and Improve use skeleton rows; result row uses skeleton while the first status fetch runs.
- Upload reading: skeleton fact rows plus status line; progressive reveal when the draft arrives.
- Board: skeleton columns (five), three skeleton cards each; List view uses the existing table skeleton.
- Find jobs: each section loads on its own with skeleton rows.

**Empty (first run vs zero results)**
- First run on Applications: board-wide `applications.empty`; per-column empties appear only when at least one Application exists.
- Zero results on Jobs tabs and Find jobs: `QuietEmpty` inside the section (muted fill, no dashed box); dashed only for the Upload drop target.
- Hidden count and filtered notices keep today's wording pattern.

**Motion** (DESIGN.md: ease-out `cubic-bezier(0.25,1,0.5,1)`, 150 to 220ms)
- Result row appears with a 150ms fade and 4px rise; reduced motion: none.
- Card moves between columns: 200ms layout transition on desktop; on mobile the card disappears from its section and a toast confirms (no cross-section animation).
- Set up alerts expand: 200ms height ease-out.
- Switch thumb standard; press scale 0.97 on buttons.
- No celebration motion on Offer or Applied.

**Real-time updates**
- Result row polls the posting while Checking (existing interval) and announces the new status word via `aria-live=polite`.
- Board refetches on focus and after any move; a column count change is announced politely.

**Destructive and consequential confirms**
- "I applied": confirm dialog before, toast after.
- Prepare anyway: confirm dialog before, inline result after.
- Dismiss Improve and non-permanent moves: no confirm, toast with Undo.

---

## Style decisions

Per DESIGN.md.

---

## Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Result row | Job title and company clamp to 2 lines, ellipsis, full text in title attribute and detail | n/a | n/a | No Match known: Match line hidden; no company: omitted | Layout never shifts the action row |
| Recent applications | Title 1 line ellipsis | `home.recent.empty` | Capped at 5 | No company: omit | |
| Board column | Card title 2 lines, company 1, reason 1 | Per-column empty line | Column scrolls inside its region after 20 cards with "Show more" (20 per column step); count shows true number | Missing date: omit | Counts above 99 show "99+" |
| Move to menu | Labels short | n/a | n/a | Missing target (unavailable): item omitted | |
| List view | Table truncates with ellipsis, 25 per page | Existing | Existing paging | Existing | |
| Find jobs rows | 3-line max | `find.*.empty` | Show more at 25 | Missing posted date: omit | |
| Needs-you strip | n/a | Hidden | Count "99+" | Count unknown: strip hidden, Home still tries | |
| Improve list | Helper 2 lines | Never empty (five fixed rows) | n/a | Unknown Done state: shows Not done with skeleton while loading | |
| Upload review | Fact value 3 lines, expand | Fact missing: "Not found" row with Edit | Many facts: grouped, existing review UI | | |
| Switch (Advanced) | n/a | n/a | n/a | Flag unreadable: off, safe view | |

---

## Accessibility requirements

- **Landmarks**: every section is a labelled region (`Section`). Board is a region labelled `applications.board.aria`. Each column is a `section` labelled with its heading and count; cards are list items in a `ul`.
- **Keyboard**: tab order follows reading order. Card: link (title) then "Move to" button (2 tab stops). Menu: Enter or Space opens, arrows move, Esc closes and returns focus to the button. After a move, focus goes to the same card in its new column or, if it left the page, to the column heading; announce "Moved to {column}" in a polite live region. Drag is never required (WCAG 2.5.7).
- **Switch**: `role="switch"`, labelled, `aria-checked`; locked state is `aria-disabled` plus `aria-describedby` to the locked note so the reason is announced. Saving state sets `aria-busy` and keeps focus.
- **Status**: every status is an icon plus visible text; the icon is `aria-hidden`; columns and badges never rely on colour. Count in the Needs-you strip is in the accessible name.
- **Dialogs**: title <= 6 words, same row as the close control, divider, body; focus moves to the first control on open (Cancel for destructive confirms), returns to the trigger on close; Esc closes; toasts inside dialogs dismissed on close (DESIGN rule 8).
- **Live regions**: result status updates and move outcomes are polite; field errors announced by `aria-describedby` on the field and on submit failure focus moves to the field.
- **Upload**: the drop target is a real button with the file input; instructions are text; the reading status is a live region; state C focus lands on the section heading.
- **Collapsible Set up alerts**: button with `aria-expanded` and `aria-controls`.
- **Redirects** `/stack-posts`, `/sources`: move focus to the target section heading.
- **Contrast and targets**: DESIGN tokens (AA); 44px targets on coarse pointers, including the Move to button and menu items.
- **Reduced motion, transparency, contrast**: honoured as the system does.
- **Reading level**: text budgets keep sentences short; no tooltip carries essential information (R8).

---

## Responsive behavior

| Width | Behaviour |
|---|---|
| 375px | Sheet nav; one column; paste button full-width under the field; result actions stack (Prepare full-width, Open job link under); board is vertically stacked collapsible column sections; Find jobs rows 3-line max; Settings sections stack; Upload "Use this profile" full-width at section end |
| 640px (sm) | Paste field and button share a row; result actions inline |
| 768px (md) | Page title 36px; board still vertical sections until lg |
| 1024px (lg) | Fixed sidebar; settings split layout; board as horizontal columns inside the 1120px column; Find jobs rows single line with meta |
| 1280px | Reading column 760px for Home, Upload, Settings; 1120px for Applications, Jobs, Find jobs |

Board at 1024 to 1119px with seven columns scrolls horizontally in a focusable region; five columns fit at 220px minimum within 1120px.

---

## Open design questions

1. **Needs-you link with Advanced off.** RESOLVED in r1 (owner decided): the Needs-you strip opens the real automation page; a direct visit to a hidden page shows the note with "Turn on Advanced".
2. **Pause and cost route.** RESOLVED in r1: `/pause-and-cost`.
3. **Board at 375px.** I specified stacked collapsible columns instead of horizontal scroll. This is a responsive choice inside a new component, not a shell change. If the owner wants horizontal scroll, it needs 44px column snap and a visible hint.
4. **Applied back to Draft and Closed from Offer.** RESOLVED in r1 (owner decided): Closed from Interview or Offer records a `rejection` Outcome. No Back to Draft. Backward moves edit the placing Outcome (no delete endpoint).
5. **Improve dismissal storage.** Per AC-2.5 the Architect decides; the "Eve is simpler now" note needs the same store.
6. **Match for Checking vs waiting.** Home shows the Match line only when known; the PRD does not say whether to show a percentage for Draft cards. Recommendation: never on cards.
7. **Primary button on Find jobs.** The page has no filled button. This is allowed by rule 1 ("at most one"), but flag it in review if it reads as flat.
8. **Mobbin MCP was unavailable.** References cite public products. Re-run with Mobbin if the owner wants visual evidence.

---

## TL;DR for downstream agents

- **Surfaces**: Upload (new, one screen), Home (paste front door, result in place, Recent applications, Improve your results), Settings with the Advanced switch, Find jobs (search links, Hiring posts, Stack posts, collapsed Set up alerts; Operator-only job boards), Jobs (renamed tabs), Applications board plus List, Pause and cost page, Needs-you nav strip, hidden-route note.
- **Primary actions**: Check this job; Prepare resume and cover letter (filled once a result exists); Use this profile. Board and Find jobs have no filled button.
- **Notable feedback**: pause banner always shows; Draft to Applied and Prepare anyway use confirm dialogs; other board moves use toast with Undo; the Advanced switch locks (disabled, described) while automatic is on; the board is vertical collapsible sections at 375px.
- **Copy**: every string has a slot in COPY SLOTS; exact PRD words are marked; the Copywriter finalises the automation group labels (proposals: Check first sends, Blocked, Unsure sends).
- **Open**: none blocking. Q1, Q2 and Q4 are resolved in r1 (see Changes in r1). Copy stays PROPOSAL until the owner's copy review.
