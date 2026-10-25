# Design spec r2 (EPIC-0006)

## Revision r2 (2026-10-24, orchestrator recording the Designer preview decision DP-4)

- B6 item 4 is amended. On the detail page of a **hidden** posting, do not show the evaluation failure line (`posting.failure.*`) or the `notCheckedYet.line`. Keep the status badge and the skip lines. Reason: AC-7.7 says a failure line never names an action that cannot retry it, and Check again covers only visible postings. Source: `design-preview.md` DP-4 (Designer, preview mode). Implemented on epic-0006/fe at d92ce18.
- All other content is unchanged from r1 below.

---

# EPIC-0006 Design Spec: Role relevance, posting age, and "Check again" (r1)

### Revision r1

Round 1 of 3. Resolves the four `BLOCKER[designer]` items in `copy-deck.md` "Conflicts" and closes the open questions that `prd.r1.md` P13 to P15 settle. No layout, breakpoint, component or flow changes.

- **Role families accessible name.** The legend text is exactly "Role families" (`jobCriteria.families.legend`). The counter `jobCriteria.families.count` is a separate element on the legend line, outside the `<legend>`, referenced from the fieldset with `aria-describedby` (with the helper and, when shown, the error), as `C-JC-LIST-COUNT` does. Satisfies `gherkin/target-families-and-seniority-settings.feature:271`. Changed: B1 reading order, B1 wireframe notes, Accessibility requirements.
- **Failure-kind slots.** Added `posting.failure.no_career_profile`, `posting.failure.not_approved` and `posting.failure.posting_unavailable`, so every failure kind has a deck key. The `no_career_profile` slot must name the cause "the Career Profile isn't approved" (evaluation-failure-lines.feature, "Precondition failure lines name the cause"). Changed: Copy slots, Feedback matrix.
- **`posting.failure.not_configured` budget** raised from ≤15 to ≤18 words. Reason: the line must hold the Gherkin cause (11 words), a server-side step and the retry. The row wraps; nothing truncates.
- **Waiting notice slot.** Added `postings.waitingNotice.text` for the built Ranked waiting notice, which J6 step 4 now shows for Check-again postings stopped by the cost pause (AC-7.4, AC-7.10), not only for saved links. Singular and plural forms; no "(s)". Changed: J6 step 4, Copy slots, Feedback matrix.
- **Status naming.** "Never evaluated" now means status `not_checked` (prd.r1 P11, AC-4.3, AC-7.10). Slot keys are unchanged.
- **Open questions 1 to 3 closed** by P13 (page-level placement), P14 (one combined count) and P15 (hidden line always links except in the all-hidden state; detail notice links only for setting-driven reasons). The spec already matched all three; they are marked Closed below.

Input: `prd.r1.md` (P1 to P15; r0 used `prd.md`) (PROPOSAL P1 to P9 applied as defaults), `overnight-decisions.md` (D1 to D12), `DESIGN.md`, `CONTEXT.md`, EPIC-0004 `design-spec.r2.md` (Job criteria section B1, Postings B2, detail B3), EPIC-0001 `design-spec-slice-08-postings-paging-filter.r4.md` (paging, Posting filter, count line). Grounded in the built UI: `features/edit-job-criteria/ui/job-criteria-form.tsx`, `pages/postings/ui/postings-page.tsx`, `components/posting-list/ui/posting-list.tsx`, `pages/posting-detail/ui/posting-detail-page.tsx`, `features/paste-job-link/ui/add-job-link.tsx`, `shared/ui/confirm-dialog.tsx`. The Gherkin folder was empty when this spec was written (parallel step), so the Gherkin column cites PRD ACs; the Gherkin writer maps scenario IDs to these slot keys.

The app shell, Settings 960px column with `Section layout="split"`, the Postings tabs, filter bar, table (md and up) and card list (below 768px), and the posting detail grid are approved. This spec composes inside them and changes no layout, breakpoint, grid or navigation.

### UX flows

#### Prerequisites

Signed-in dashboard session (EPIC-0001 F0). Unauthenticated visits to `/settings`, `/postings` or `/postings/:id` go to sign-in. An expired session on any write (Save, Check again) uses the existing global 401 handling and `C-AUTH-2`.

#### J1. Choose target Role families and the seniority floor (stories 1, 2, 4; AC-1.5, 1.6, 2.1, 4.1, 4.2)

1. Candidate opens `/settings#job-criteria`. The Job criteria section now reads, top to bottom: Role families, Seniority, Minimum core Match, Frameworks, Technologies, Save. Families and seniority come first because they decide what reaches the board at all; Match and the lists decide ranking among what remains.
2. Role families shows thirteen checkboxes in AC-1.2 order, each with a one-line example of titles it covers. A counter beside the legend reads "{selected} of 13" (`jobCriteria.families.count`). On a migrated install nine are checked (AC-1.6).
3. Candidate checks "Data and ML". Nothing is saved yet; the counter updates. No live announcement beyond the checkbox's own state change.
4. Seniority shows two radio options; "Hide intern, junior, graduate and entry-level roles" is selected on a migrated install.
5. Candidate activates "Save" (existing `C-JC-SAVE`). One PUT carries families, floor, Match and lists (EPIC-0004 AC 1.1 to 1.4: CSRF, spinner `C-JC-SAVING`, every control read-only while the request runs).
6. Success: the existing toast `C-JC-SAVED`. Postings queries are invalidated. No AI call, no fetch (AC-4.1); the Settings page shows no "re-checking" state for a families-or-floor-only change.
7. Candidate opens `/postings`. "Senior Data Engineer" now shows on All with its stored status, or with "Not checked yet" if it was never evaluated (AC-4.3, 4.4). The hidden-counts line shrinks accordingly.

#### J2. Save refused: no family checked (AC-1.5, 1.9)

1. Candidate unchecks every family. Allowed: the checkboxes are never disabled, so the refusal is reachable and explained.
2. Candidate activates Save. Client validation runs with the existing Match and pending-list checks. With zero families: `jobCriteria.families.errorNone` shows under the legend, the fieldset gets `aria-invalid`, focus moves to the first checkbox, and nothing is sent.
3. Once the error shows, it re-validates on every change: checking any family clears it.
4. A 400 `bad_request` with a field-level error on the families field (unknown key, duplicate, empty, non-array: only reachable through a client bug or a stale bundle) maps to the same position under the legend using `jobCriteria.families.errorServer` (the API message is not shown verbatim for this field: the Candidate can't act on "unknown key"). Every other save failure keeps EPIC-0004 J2 routing (`C-JC-SAVE-ERR-API` for 4xx with a message, `C-JC-SAVE-ERR-NET` for 5xx and network).
5. Every checkbox, the radio choice and every other typed value stay as the Candidate left them.

#### J3. Read posting age on the board (stories 5, 6; AC-6.1 to 6.6)

1. Candidate scans Ranked or All. Postings aged 0 to 30 days show no age text. Postings aged 31 to 60 days carry an age label in the title block, under the role link, next to the board credit: "Posted 45 days ago" or, for basis `updated`, "Updated 45 days ago".
2. Postings aged 61 or more, and undated postings, are not on the board (hidden, J4).
3. Candidate opens a posting. The header fact list shows the posted (or updated) date as a WAT calendar date for every dated posting; postings aged 31 or more also show the age label in the header meta row.

#### J4. Understand hidden postings (story 7; AC-3.4 to 3.7)

1. Candidate opens `/postings`. When at least one posting is hidden, one line under the count line reads, for example, "1,293 postings hidden: 1,247 off-target roles, 12 entry-level, 34 older than 60 days. Change job criteria" (final words: Copywriter). Zero-count reasons are left out.
2. The line is the same on every tab and under every Posting filter (counts ignore tab, filter and cursor). It lists no posting.
3. "Change job criteria" goes to `/settings#job-criteria`, which scrolls the section into view and focuses its heading (existing `useScrollToHash` behaviour).

#### J5. Everything is hidden (AC-3.6, 8.4; tonight's real state after the migration)

1. After the migration every stored posting is undated, so every posting is hidden until a discovery read backfills dates (P5).
2. Candidate opens `/postings` on any tab with no Posting filter. Instead of the first-run "add sources" state, the board shows the all-hidden empty state: it says Eve has postings but none are shown, names the reason when it is mostly missing dates (dates fill in on the next source read), and offers "Change job criteria" as an outline link.
3. The hidden-counts line sits above it with the breakdown, without its own link (the empty state carries the one action).
4. If a Posting filter is on and the result is empty, slice 8's filter-empty state wins (the selection is the visible cause; "Clear filters" is the one-step fix). After Clear filters the all-hidden state shows if it still applies.

#### J6. Re-check failed postings with "Check again" (stories 8, 9; AC-7.3 to 7.7)

Prerequisite: the product owner has restarted the worker with `ANTHROPIC_API_KEY` (D12). The UI cannot see this and does not claim it.

1. Candidate opens `/postings`. When at least one visible posting is `evaluation_failed` or never evaluated, a panel sits between "Add a job link" and the tabs: a one-line fact naming the count across all tabs (`postings.checkAgain.panel.text`) and an outline "Check again" button (`postings.checkAgain.panel.action`).
2. Candidate activates "Check again". A confirmation dialog opens: title (`postings.checkAgain.dialog.title`), body naming the count and that each check uses AI spend within the monthly limit (`postings.checkAgain.dialog.body`), "Cancel" (initial focus) and the confirm button (`postings.checkAgain.dialog.confirm`, names the count).
3. Candidate confirms. The dialog stays open; the confirm button shows a spinner and `postings.checkAgain.dialog.pending`; Cancel and Escape are inert while pending (built `ConfirmDialog`).
4. Success (response returns `queued` = number newly queued): the dialog closes, success toast `postings.checkAgain.toast.queued` with the number. Postings queries are invalidated; queued postings now show the existing "Waiting to be checked" badge; postings the cost pause stops (AC-7.4) are `waiting_to_be_checked`, and the Ranked tab's existing waiting notice appears with the new text `postings.waitingNotice.text` (it now covers any waiting posting, not only saved links). When nothing is left to retry the panel disappears. Focus returns to the "Check again" button if it still exists, else to the active tab trigger.
5. `queued` is 0 (pressed twice, or everything was already queued, AC-7.5): dialog closes, info toast `postings.checkAgain.toast.nothingNew`. No error tone: nothing went wrong.
6. Failure (5xx, network): the dialog stays open with an inline destructive alert above its footer (`postings.checkAgain.dialog.errorNet`); the confirm button is the retry. 4xx with a message (for example 403 CSRF): the message verbatim (`postings.checkAgain.dialog.errorApi`). 401: global sign-in redirect.
7. If a precondition is still missing (key not configured), postings fail again within seconds with the same kind and no spend (AC-7.6). Their rows show the cause line again (`posting.failure.not_configured`), and the panel returns with its count. The UI does not pretend the retry worked.

#### J7. Open a hidden posting from an Application (AC-3.8, 3.9; D9)

1. Candidate opens an Application, a sample review, or an email link, and follows the link to `/postings/:id`.
2. The detail page loads normally. Under the header, before any existing reason alert, a hidden notice names the first hidden reason (`postingDetail.hidden.reason.*`) and says the posting is kept, not deleted (`postingDetail.hidden.body`). For off-target and below-floor reasons it links to `/settings#job-criteria` (`postingDetail.hidden.link`); for undated and older-than-60-days reasons there is no link (no setting fixes them).
3. No rank, and no "Prepare documents" button, even when the stored status is `ranked`. Status badge, Eligibility, Match, Technologies and posting text show unchanged.

#### J8. Paste a link that turns out hidden (AC-5.5, 5.7)

1. Candidate pastes a link and activates "Check link". The posting is saved but hidden (no date, or off-target).
2. Instead of the success toast alone, a persistent inline status line under the field says it was saved and names the first hidden reason, with "View it" linking to the detail page (`addJobLink.hidden.created`, `addJobLink.hidden.view`). Inline, not a toast, because the posting will not appear in the list below and the Candidate needs the way to reach it.
3. A known link that is hidden extends the built "You already have this Job Posting. View it" line with the reason (`addJobLink.hidden.existing`).

### References

Mobbin web searches run: "job list with posted date age label"; "job preferences settings with role checkboxes and seniority level"; "retry failed items confirmation dialog"; "list with notice that some items are hidden by filters".

| Screen | Reference | Adopt | Reject |
|---|---|---|---|
| Job criteria, Role families | [Dribbble, "Select up to 3 specialties"](https://mobbin.com/screens/941e1d0b-985f-4f09-9632-e0983153b065) | Plain checkbox list in two columns on wide screens, legend above the group | Pink fill, the cap of 3 and greyed unchecked options (we never disable a family) |
| Job criteria, Role families | [Unify, Fields settings](https://mobbin.com/screens/ec747a86-2467-4add-a346-1e5c899efa7d) | One flat checkbox list under a group heading, saved with the page | Boxed card around the list (ledger rule: nothing is boxed twice) |
| Job criteria, Role families | [Mercor, Work preferences, Domain interests](https://mobbin.com/screens/67236a6c-58e7-477b-ad28-2ac44ee1205f) | Split layout: section title left, choices right; "select all that apply" stated once | Toggle chips with icons (13 families with examples read better as labelled checkboxes; chips here are already used for free-text lists) |
| Job criteria, Seniority | [Uxcel, Career preferences, Seniority level](https://mobbin.com/screens/1377c09d-48f2-4d53-b038-abdc16bd9f7a) | Seniority as its own labelled field with a one-line question | A select menu: with two options, radios show both choices without a click |
| Board, age label | [Mercor, Applications list](https://mobbin.com/screens/a61d83b2-1972-48be-b400-e11eaeefe61a) | Date fact as muted secondary text on the row ("Started on …") | Right-aligned date column (our table has no free column; the title block already holds the meta line) |
| Board, age label | [Emergent, Recent tasks "30 min ago"](https://mobbin.com/screens/970a52c0-a34f-4cc0-b069-7ab990e0f2a4) | Relative age in plain words | Relative age on every row: we label only rows over 30 days, so fresh rows stay quiet |
| Board, hidden-counts line | [Mistral AI, URLs "All (11) Pending (0) Skipped (6)"](https://mobbin.com/screens/003684d5-a229-4cff-a2a4-25dcbe87ad32) | Counts by reason stated next to the list | Counts in tab labels (hidden postings have no tab, D1) |
| Board, all-hidden empty state | [Unify, "No tasks matching these filters"](https://mobbin.com/screens/c4b23ce7-b83a-4f89-99a5-ca874425e715) | Say what caused the emptiness, one action to change it | Centred hero layout (built `QuietEmpty` is inline) |
| Board, all-hidden empty state | [hilos, "No tasks match this view"](https://mobbin.com/screens/3b2ad1e9-5b64-447a-9ce4-5cd630794b41) | Short title plus one-line body naming the fix | Illustration |
| Check again confirmation | [Customer.io, "Retrying may go over message limits"](https://mobbin.com/screens/6002a6bb-f4b0-4257-92b1-29b5b0cbd6c5) | Confirmation names the count being retried and the limit it draws on; confirm button names the action | The override radio choice and warning box (the ceiling is enforced server-side; no choice to make) |
| Check again confirmation | [Buffer, "Add post to queue?"](https://mobbin.com/screens/90a5af5c-f5d6-4e74-96e1-3d8190e38b40) | Short title, one-sentence body with the count, Cancel and Confirm | Generic "Confirm" label (ours names what happens) |
| Check again outcome | [Square, Customer import summary](https://mobbin.com/screens/a13e0b6c-1806-4f5c-a390-956c0fe93ad5) | Outcome states the number processed | A summary modal: a toast is enough because the queued state is visible in the rows |

### Screen blueprints

#### B1. Settings → Job criteria section, Role families and Seniority (`/settings#job-criteria`)

- **Goal**: decide which kinds and levels of role Eve keeps on the board.
- **Primary action**: Save (existing `C-JC-SAVE`), still the only filled button in the section.
- **Reading order** (new items in bold; existing EPIC-0004 slots unchanged unless noted):
  1. Heading `C-JC-SEC-TITLE`; description **`jobCriteria.section.desc`** (replaces `C-JC-SEC-DESC`: the section now also decides what is shown, not only what is ranked).
  2. **Fieldset legend `jobCriteria.families.legend`** (the `<legend>` holds only "Role families"), counter **`jobCriteria.families.count`** right-aligned on the legend line as a sibling element outside the `<legend>`, linked via `aria-describedby` (same placement and pattern as `C-JC-LIST-COUNT`); helper **`jobCriteria.families.help`** (hidden roles cost no AI check and come back unchanged if re-selected).
  3. **Error `jobCriteria.families.errorNone` / `jobCriteria.families.errorServer`**, directly under the helper, above the checkboxes, so it is seen before scanning thirteen rows.
  4. **Thirteen checkbox rows**, AC-1.2 order: label **`family.{key}`**, example line **`jobCriteria.families.example.{key}`** (13px muted).
  5. **Fieldset legend `jobCriteria.seniority.legend`**; radio **`jobCriteria.seniority.option.all`**; radio **`jobCriteria.seniority.option.hideEntry`** with its helper **`jobCriteria.seniority.option.hideEntry.help`** (mid-level and unmarked titles stay).
  6. Existing: Minimum core Match, Frameworks, Technologies, save error alert, Save.
- **Disclosure**: the full word lists for classification and entry-level markers are not shown. The example line per family and the seniority helper carry the rule; the hidden-counts line on Postings shows the effect.
- **Controls**: built `Checkbox` with `Label` per row (whole row is the hit target, 40px min height on coarse pointers); `RadioGroup` from `shared/ui/radio-group.tsx`. Families grid: one column below 640px, two columns (`sm:grid-cols-2`) above, DOM order = AC-1.2 order (row-major). No "Select all" / "Clear all": thirteen items, and "clear all" leads straight to the refusal.
- **Spacing**: 16px between the two fieldsets and between Seniority and Match (DESIGN.md: inside a section, 16px rhythm); checkbox rows 8px apart; label 14px, example 13px muted, 2px apart.
- **Wireframe, 375px**:

```
┌───────────────────────────────────────┐
│ Job criteria                          │ C-JC-SEC-TITLE
│ <what this section decides>           │ jobCriteria.section.desc
│                                       │
│ Role families                 9 of 13 │ .families.legend (<legend>) + .families.count (sibling, aria-describedby)
│ <hidden ones cost no AI check…>       │ .families.help
│ (!) <choose at least one>             │ .families.errorNone (when refused)
│ [x] Frontend                          │ family.senior_frontend
│     <e.g. Senior Frontend Engineer>   │ .families.example.senior_frontend
│ [x] Hands-on technical lead           │
│     <e.g. Lead Engineer, Tech Lead>   │
│ [x] Fullstack                         │
│ [x] Product engineering               │
│ [x] Software engineering              │
│ [x] Backend                           │
│ [x] Mobile                            │
│ [x] Platform engineering              │
│ [ ] DevOps and SRE                    │
│ [x] Engineering management            │
│ [ ] Data and ML                       │
│ [ ] Solutions and customer engineering│ (wraps under the label, never truncates)
│ [ ] Other                             │
│     (each row has its example line)   │
│                                       │
│ Seniority                             │ .seniority.legend
│ ( ) Show all levels                   │ .seniority.option.all
│ (•) Hide intern, junior, graduate and │ .seniority.option.hideEntry
│     entry-level roles                 │
│     <mid-level and unmarked stay>     │ .seniority.option.hideEntry.help
│                                       │
│ Minimum core Match …   (EPIC-0004)    │
│ Frameworks …           (EPIC-0004)    │
│ Technologies …         (EPIC-0004)    │
│ [ Save ]                              │ C-JC-SAVE
└───────────────────────────────────────┘
```

- **Wireframe, 1280px** (split: 15rem heading column, content column ~640px):

```
Job criteria                 │ Role families                                 9 of 13
<section desc>               │ <hidden ones cost no AI check…>
                             │ [x] Frontend                 [x] Hands-on technical lead
                             │     <example>                    <example>
                             │ [x] Fullstack                [x] Product engineering
                             │ [x] Software engineering     [x] Backend
                             │ [x] Mobile                   [x] Platform engineering
                             │ [ ] DevOps and SRE           [x] Engineering management
                             │ [ ] Data and ML              [ ] Solutions and customer
                             │ [ ] Other                        engineering
                             │
                             │ Seniority
                             │ ( ) Show all levels
                             │ (•) Hide intern, junior, graduate and entry-level roles
                             │     <mid-level and unmarked titles stay>
                             │
                             │ Minimum core Match … Frameworks … Technologies …
                             │ [ Save ]
```

#### B2. Posting age label on rows, cards and detail

- **Goal**: let the Candidate spot older postings without reading dates.
- **Primary action**: none (a fact).
- **Rule**: render only when the server's `ageDays >= 31` (AC-6.3). The age is computed server-side in WAT (AC-6.1); the client never computes age from `postedAt` and the browser time zone, so the label agrees with what is hidden. Contract dependency: each row and the detail response carry `ageDays` (integer or null), `postedOn` (WAT calendar date, `YYYY-MM-DD`) and `postedDateBasis` (`published` | `updated`).
- **Text**: `posting.age.posted` ("Posted {n} days ago") or `posting.age.updated` ("Updated {n} days ago"). `n` is always 31 to 60 on the board, so no singular form is needed on rows; the detail page can show up to any age for a hidden posting (no upper bound) and never below 31.
- **Placement, table (md and up)**: inside the Role cell, in the title block under the role link, on the same meta line as the board credit: `via Himalayas · Posted 45 days ago`. Separator `·` with 6px gaps, `aria-hidden`. With no attribution, the label stands alone on that line. No new column (the table has no room at md; Family and Application system already hide below lg).
- **Placement, cards (below 768px)**: the same title block, so the same line under the title. Card stays within 3 lines of meta before the status cell.
- **Placement, detail**: (a) header meta row, after the status badge and attribution, same component; (b) header fact list gains `postingDetail.posted.label` ("Posted") or `postingDetail.updated.label` ("Updated") with the WAT date formatted by the existing `formatWatDate` (for example "8 Sep 2026"), shown for every dated posting regardless of age (AC-6.4). Undated postings omit the fact (they are always hidden, and the hidden notice names "no posted date").
- **Style (over 30 days)**: 12px (`text-xs`) muted secondary text, `CalendarClock` icon 12px `aria-hidden`, tabular figures, wrapped in `<time dateTime="{postedOn}">`. Plain neutral weight, no badge, no warning colour: the age is a settled fact that needs no action, and a warning tone on a third of the board would teach the Candidate to ignore warnings. The icon plus the words carry the meaning, so colour is never the only signal. The "Updated" variant uses the same icon and style; the verb is the difference.
- **Wireframe, 375px card**:

```
┌───────────────────────────────────────┐
│ 3  Senior Frontend Engineer at Globex │ role link
│    via Himalayas · ◷ Posted 45 days   │ attribution · posting.age.posted
│    ago                                │ (wraps; never truncates)
│ Unverified: Hours                     │
│ Match: 8 of 10                        │
├───────────────────────────────────────┤
│ Staff Engineer at Initech             │
│ ◷ Updated 38 days ago                 │ posting.age.updated (no attribution)
│ (◌ Not checked yet)                   │ posting.status.notCheckedYet
│ <use Check again to check it>         │ posting.notCheckedYet.line
└───────────────────────────────────────┘
```

- **Wireframe, 1280px row (Role cell)**:

```
Rank │ Role                                     │ Family    │ Eligibility │ Match  │ System     │ Status
  3  │ Senior Frontend Engineer at Globex       │ Frontend  │ Unverified: │ 8 of 10│ Greenhouse │
     │ via Himalayas · ◷ Posted 45 days ago     │           │ Hours       │        │            │
```

#### B3. Hidden-counts line on the board (`/postings`)

- **Goal**: explain how many postings are hidden and why, so an empty or short board is not mistaken for a bug.
- **Primary action**: none. Secondary: link `postings.hidden.link` → `/settings#job-criteria`.
- **Condition**: `hiddenCounts.total > 0`. Absent when zero (AC-3.5). Counts come from the page response and ignore tab, filter and cursor (AC-3.4); the line is identical on every tab.
- **Placement**: in the tab section, in the built count block (`text-[0.8125rem] leading-[1.45] text-muted-foreground tabular-nums`), as its last line: after `view.countLine` and the filtered rank hint. When the tab shows an empty state, the line sits alone above that empty state, in the same slot. On Ranked, the waiting notice still comes first (it asks for attention; this line does not).
- **Composition**: `EyeOff` icon 14px `aria-hidden`, then `postings.hidden.total` + ": " + the non-zero reason phrases joined by `postings.hidden.join` in AC-3.4 order (off-target, below floor, undated, older than 60 days), then the link. One `<p>`, wraps freely. Plain neutral: a settled fact.
- **Wireframe, 375px**:

```
│ [Ranked] [Skipped and excluded] [All] │
│ [Search job titles   ] [Role family ▾]│
│ Showing 25 of 61 postings             │ count line (built)
│ ⊘ 1,293 postings hidden: 1,247 off-   │ postings.hidden.total + reasons
│ target roles, 12 entry-level, 34      │
│ older than 60 days. Change job        │ postings.hidden.link
│ criteria                              │
│ ┌───────────────────────────────────┐ │
│ │ rows…                             │ │
```

- **1280px**: one line in most cases; same block, same order.

#### B4. All-hidden empty state (`/postings`)

- **Goal**: make an empty board explainable when Eve holds postings but shows none.
- **Primary action**: none new on the page ("Check link" stays the page's only filled button). The state's action is an outline `ButtonLink` `postings.allHidden.action` → `/settings#job-criteria`.
- **Condition**: no visible posting exists on any tab (not just the current tab), `hiddenCounts.total > 0`, and no Posting filter is on. Contract dependency: the page response carries a boolean or count that says whether any visible posting exists across tabs (today's `anyExists` input), computed after hiding.
- **Precedence** on every tab, first match wins:
  1. Load error → built `LoadErrorAlert`.
  2. Rows present → list (+ hidden-counts line).
  3. Posting filter on and `totalCount === 0` → slice 8 `FilterEmpty`, unchanged (+ hidden-counts line with its link).
  4. **All hidden → `AllHiddenEmpty`** (+ hidden-counts line without its link).
  5. Ranked only: `criteriaEmptyState` → EPIC-0004 criteria empty state (+ hidden-counts line with link).
  6. Otherwise → built `EmptyState` (first-run when nothing is stored at all; `rankedEmpty` on Ranked) (+ hidden-counts line with link when anything is hidden, AC-3.6).
- **Body variant**: `postings.allHidden.bodyUndated` when `hiddenCounts.undated > 0` (tonight's case: dates fill in on the next source read, so the board refills without any setting change); otherwise `postings.allHidden.body` (settings decide what shows).
- **Component**: built `QuietEmpty`, icon `EyeOff`, title h2 `postings.allHidden.title`.
- **Wireframe, 375px**:

```
┌───────────────────────────────────────┐
│ ⊘ 2,222 postings hidden: 1,135 off-   │ postings.hidden.total + reasons (no link)
│ target roles, 1,087 without a posted  │
│ date.                                 │
│ ┌───────────────────────────────────┐ │
│ │ (⊘)                               │ │ soft muted fill (QuietEmpty)
│ │ <none of your postings are shown> │ │ postings.allHidden.title
│ │ <dates fill in on the next read…> │ │ postings.allHidden.bodyUndated
│ │ [ Change job criteria ]           │ │ postings.allHidden.action (outline)
│ └───────────────────────────────────┘ │
└───────────────────────────────────────┘
1280px: icon · title/body · action on one row (built QuietEmpty sm:flex-row).
```

#### B5. "Check again" panel, dialog and outcomes (`/postings`)

- **Goal**: re-queue every visible failed or never-checked posting in one step, knowing it uses AI spend.
- **Primary action of the panel**: "Check again", outline `Button` (the page's one filled button stays "Check link").
- **Condition**: `retryableCount > 0` from the page response (visible `evaluation_failed` of any kind plus visible never-evaluated; ignores tab and filter, AC-7.3). Contract dependency: the field and its name.
- **Placement**: page level, between `AddJobLink` and the tabs, so it is the same on every tab and is not mistaken for a per-tab filter result. It replaces nothing.
- **Panel**: built `Alert` default variant (muted fill, no ring), `TriangleAlert` icon in `text-warning-text` (the same icon as the failed badge), text `postings.checkAgain.panel.text` (count), outline `Button size="sm"` `postings.checkAgain.panel.action` on the right from sm, below the text at 375px (full width). Weight: strong-ish by placement, outline by style: the Candidate decides when to spend, so the panel invites but does not alarm.
- **Dialog**: built `ConfirmDialog` (AlertDialog). Header holds the title only, on one line, with the divider; body `postings.checkAgain.dialog.body`; footer Cancel (`postings.checkAgain.dialog.cancel`, initial focus) and confirm (`postings.checkAgain.dialog.confirm`, filled, not destructive: re-checking deletes nothing). Error alert slot above the footer.
- **States**:

| State | Panel | Dialog | Feedback |
|---|---|---|---|
| Idle | Shown with count | Closed | none |
| Confirming | Shown | Open, Cancel focused | none |
| Pending | Shown | Open; confirm shows `ButtonSpinner` + `postings.checkAgain.dialog.pending`; Cancel and Escape inert | none |
| Queued (k > 0) | Recomputed after refetch; gone when count reaches 0 | Closed | Success toast `postings.checkAgain.toast.queued` |
| Nothing new (k = 0) | Recomputed | Closed | Info toast `postings.checkAgain.toast.nothingNew` |
| Failed (5xx, network) | Shown | Stays open; destructive inline alert `postings.checkAgain.dialog.errorNet`; confirm becomes the retry | Inline alert in dialog |
| Failed (4xx with message) | Shown | Stays open; alert shows message verbatim `postings.checkAgain.dialog.errorApi` | Inline alert in dialog |
| 401 | — | Closes | Global sign-in redirect, `C-AUTH-2` |

- **Wireframe, 375px**:

```
│ Add a job link                        │ (built)
│ [🔗 https://            ][Check link] │ page primary
│ ┌───────────────────────────────────┐ │
│ │ ⚠ <929 postings weren't checked,  │ │ postings.checkAgain.panel.text
│ │ across all tabs.>                 │ │
│ │ [ Check again ]                   │ │ postings.checkAgain.panel.action (outline, full width)
│ └───────────────────────────────────┘ │
│ [Ranked] [Skipped and excluded] [All] │

Dialog:
┌───────────────────────────────────────┐
│ <Check 929 postings again?>           │ postings.checkAgain.dialog.title
├───────────────────────────────────────┤
│ <each check uses AI spend within your │ postings.checkAgain.dialog.body
│ monthly limit…>                       │
│ ┌ (x) <couldn't queue … try again> ─┐ │ .dialog.errorNet (only on failure)
│ └───────────────────────────────────┘ │
│              [ Cancel ] [ Check 929 ] │ .dialog.cancel / .dialog.confirm
└───────────────────────────────────────┘
```

- **1280px**: panel text and button on one row (button right-aligned, `sm:w-auto`). Dialog is the built max-width AlertDialog.

#### B6. Detail page of a hidden posting (`/postings/:id`)

- **Goal**: see the posting an Application refers to, and why it is no longer on the board.
- **Primary action**: none. "Prepare documents" is not rendered when `hiddenReason` is set, whatever the stored status (AC-3.8, 3.9).
- **Condition**: detail response field `hiddenReason` (`off_target` | `below_seniority_floor` | `undated` | `older_than_60_days` | null), the first reason in AC-3.4 order. Contract dependency.
- **Reading order**:
  1. Breadcrumb (built), title, status badge, age label (B2), attribution, employer link.
  2. Fact list, including Posted/Updated date (B2) and Role family (new labels).
  3. **Hidden notice**: built `Alert` default variant, `EyeOff` icon, title `postingDetail.hidden.reason.{reason}`, description `postingDetail.hidden.body`, and for `off_target` and `below_seniority_floor` only, link `postingDetail.hidden.link` → `/settings#job-criteria`.
  4. Existing reason alert (skip or failure line), unchanged.
  5. Panels and posting text, unchanged.
- **Wireframe, 375px**:

```
┌───────────────────────────────────────┐
│ Job Postings › Solutions Architect…   │ breadcrumb
│ Solutions Architect at Acme           │ h1
│ (⚠ Not checked) ◷ Posted 75 days ago  │ badge, posting.age.posted
│ via Remote OK · Employer page ↗       │
│ System  Greenhouse   Req ID  4821     │
│ Family  Solutions and…  Posted 10 Aug │ postingDetail.posted.label + date
│ ┌───────────────────────────────────┐ │
│ │ ⊘ <Hidden from your board: posted │ │ postingDetail.hidden.reason.older_than_60_days
│ │ more than 60 days ago.>           │ │
│ │ <kept; your Applications still    │ │ postingDetail.hidden.body
│ │ link here>                        │ │
│ └───────────────────────────────────┘ │
│ ┌ ⓘ Not checked: … ─────────────────┐ │ existing failure line
│ panels…                               │
└───────────────────────────────────────┘
```

- **1280px**: built header and 8/4 grid; the notice spans the content width above the grid like the existing reason alert.

#### B7. Add a job link: hidden result (`/postings`, Home)

- **Goal**: tell the Candidate a pasted posting was saved but will not appear in the list, and how to reach it.
- **Placement**: the built `role="status"` line under the field (where "You already have this Job Posting" renders), not a toast. Created + hidden: `addJobLink.hidden.created` (names the reason) + link `addJobLink.hidden.view`. The existing success toast is not shown in this case (one message, not two). Known + hidden: `addJobLink.hidden.existing` + the built "View it" link. Contract dependency: paste response carries `hiddenReason`.
- **Wireframe, 375px**:

```
│ [🔗 https://…            ][Check link]│
│ <Saved, but hidden: no posted date.>  │ addJobLink.hidden.created
│ View it                               │ addJobLink.hidden.view
│ Greenhouse, Lever and Ashby forms …   │ built help
```

### Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| `RoleFamiliesField` (new, `features/edit-job-criteria`) | Target Role families | `fieldset` + legend, counter, helper, error, 13 × (`Checkbox`, `Label`, example) | Part of `JobCriteriaForm`; same Save and PUT; read-only while saving |
| `SeniorityField` (new, same feature) | Seniority floor | `fieldset` + legend, `RadioGroup` with 2 items, helper under option 2 | Same Save and PUT |
| `PostingAge` (new, `entities/job-posting/ui`) | Age label | `CalendarClock`, `<time>`, text | Renders nothing when `ageDays < 31` or null; used in `PostingTitle` and detail header |
| Posted fact (detail) | Posted/Updated date | built `Fact` | Every dated posting |
| `HiddenCountsLine` (new, `pages/postings/ui`) | Hidden totals by reason | `EyeOff`, text, optional link | Last line of the count block, or above an empty state |
| `AllHiddenEmpty` (new) | Everything hidden | `QuietEmpty`, `EyeOff`, title, body variant, outline `ButtonLink` | Precedence step 4 |
| `CheckAgainPanel` (new, `features/check-again` or under postings) | Retry entry point | `Alert`, `TriangleAlert`, text, outline `Button` | Between AddJobLink and tabs |
| Check again dialog | Confirm spend | built `ConfirmDialog` with `alert` slot | Title ≤6 words, header + divider |
| "Not checked yet" badge (new status display) | Never-evaluated visible posting (AC-4.3) | `Badge variant="outline"`, `CircleDotDashed` icon, label; reason line | Distinct from the failed "Not checked" warning badge and from `CircleDashed` (Unverified) |
| Failure reason lines (changed) | AC-7.7 | existing `evaluationFailureLine` | New text for `provider_error`, `invalid_output`, `timed_out`, `not_configured` |
| Failed badge label | `evaluation_failed` | existing warning badge | Hard-coded "Not checked" moves into the copy deck (resolves FE3-3) |
| Hidden notice (detail) | Why it's off the board | `Alert` default, `EyeOff`, title, body, optional link | Above the existing reason alert |
| Add job link hidden status | Paste result | built status line + link | Replaces the toast when hidden |
| Posting filter panel | Family menu | built | Lists only target families (P7); labels from `family.{key}` |
| Family labels everywhere | 13 labels | `roleFamilyLabel` | Settings, filter menu, Family column, detail fact |

Icons (lucide, existing set): `CalendarClock` (age), `EyeOff` (hidden), `TriangleAlert` (retry panel, failed badge), `CircleDotDashed` (not checked yet).

### Feedback matrix

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Families/floor saved | toast (built) | success | plain | `CircleCheck` (toast) | `C-JC-SAVED` | — |
| Save with no family | inline field error, announced | destructive | strong | `CircleAlert` | `jobCriteria.families.errorNone` | Check a family; error clears on change |
| Server 400 on families field | inline field error | destructive | strong | `CircleAlert` | `jobCriteria.families.errorServer` | Reload page |
| Save 4xx with message / 5xx / network | inline alert above Save (built) | destructive | strong | `CircleX` | `C-JC-SAVE-ERR-API` / `C-JC-SAVE-ERR-NET` | Save again |
| Posting aged 31–60 | status label (text) | neutral | plain | `CalendarClock` | `posting.age.posted` / `posting.age.updated` | — |
| Postings hidden | status line | neutral | plain | `EyeOff` | `postings.hidden.*` | Link to Job criteria |
| Everything hidden | empty state | neutral | plain | `EyeOff` | `postings.allHidden.*` | Change job criteria; run discovery (owner) |
| Visible failed/never-checked exist | inline panel | warning (icon only) | outline | `TriangleAlert` | `postings.checkAgain.panel.*` | Check again |
| Check again requested | confirmation dialog | neutral | — | — | `postings.checkAgain.dialog.*` | Cancel |
| Check again queued k > 0 | toast | success | plain | `CircleCheck` | `postings.checkAgain.toast.queued` | — |
| Check again queued 0 | toast | info | plain | `Info` | `postings.checkAgain.toast.nothingNew` | — |
| Check again 5xx / network | inline alert in dialog | destructive | strong | `CircleX` | `postings.checkAgain.dialog.errorNet` | Confirm again |
| Check again 4xx with message | inline alert in dialog | destructive | strong | `CircleX` | `postings.checkAgain.dialog.errorApi` | Depends on message |
| Session expired on Save / Check again | redirect (built) | — | — | — | `C-AUTH-2` | Sign in |
| Re-check fails again (precondition) | row reason line | warning | outline (badge) | `TriangleAlert` | `posting.failure.not_configured` etc. | Owner fixes cause, Check again |
| Retryable failure on a row | row reason line | warning | outline | `TriangleAlert` | `posting.failure.provider_error` / `.invalid_output` / `.timed_out` | Check again |
| Precondition failure on a row | row reason line | warning | outline | `TriangleAlert` | `posting.failure.no_career_profile` / `.not_approved` / `.posting_unavailable` | Approve Career Profile, or owner action, then Check again (`posting_unavailable`: none) |
| Postings waiting for the cost pause to end | notice on Ranked (built) | neutral | outline | `Clock` | `postings.waitingNotice.text` | — (released automatically when the pause ends) |
| Visible, never evaluated | status label + reason line | neutral | plain | `CircleDotDashed` | `posting.status.notCheckedYet`, `posting.notCheckedYet.line` | Check again |
| Hidden posting opened | inline notice | neutral | plain | `EyeOff` | `postingDetail.hidden.*` | Link to Job criteria (2 reasons) |
| Pasted link saved but hidden | inline status line | neutral | plain | — | `addJobLink.hidden.created`, `.view` | View it |
| Known link, hidden | inline status line | neutral | plain | — | `addJobLink.hidden.existing` | View it (built) |
| Filter names a non-target family | built filter-empty | neutral | plain | `SearchX` | `postings.filterEmpty.*` (built) | Clear filters |

### Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Age label (31–60 days) | plain | neutral | `CalendarClock` | A settled fact; ranking already decides order, and a warning colour on many rows would dilute real warnings |
| Hidden (board line, detail notice) | plain | neutral | `EyeOff` | Nothing is wrong and nothing is lost; the Candidate acts only if the reason surprises them |
| Not checked yet | plain | neutral | `CircleDotDashed` | Not a failure: the posting simply hasn't been sent; the retry panel carries the call to action |
| Not checked (evaluation failed) | outline | warning | `TriangleAlert` | Built; something failed and needs a retry or an owner fix |
| Check again panel | outline | warning icon on muted fill | `TriangleAlert` | Invites a paid action the Candidate chooses; not urgent enough for a filled alert |
| Waiting to be checked (after queueing) | outline | neutral | `Clock` | Built; in progress |

### Copy slots

Keys use `screen.element.state`; the deck uses the same keys. Existing EPIC-0004 `C-JC-*` slots not listed are unchanged.

| ID | Screen/Component | Situation | Condition | Intent | Budget | Gherkin ID |
|---|---|---|---|---|---|---|
| `jobCriteria.section.desc` | Settings, Job criteria | Section description | Always | Replaces `C-JC-SEC-DESC`: these settings decide which postings Eve shows and ranks; saving applies to postings already found | ≤20 words | AC-1.5, 4.1 |
| `jobCriteria.families.legend` | Settings | Fieldset legend | Always | Name the field: Role families | ≤3 words | AC-1.5 |
| `jobCriteria.families.count` | Settings | Counter beside legend | Always | "{selected} of {total}" chosen | ≤4 words | — |
| `jobCriteria.families.help` | Settings | Helper under legend | Always | Unchecked families are hidden from the board and get no AI check; checking one again brings its postings back unchanged | ≤22 words | AC-1.7, 3.1, 4.4 |
| `jobCriteria.families.errorNone` | Settings | Field error | Save with zero families | Choose at least one role family | ≤8 words | AC-1.5 |
| `jobCriteria.families.errorServer` | Settings | Field error | 400 field error on families | The family choice couldn't be saved; reload and choose again | ≤12 words | AC-1.9 |
| `family.senior_frontend` … `family.other` (13 keys: `senior_frontend`, `technical_lead`, `fullstack`, `product_engineering`, `software_engineering`, `backend`, `mobile`, `platform_engineering`, `devops_platform`, `people_management`, `data_ml`, `solutions_customer`, `other`) | Settings, filter menu, Family column, detail | Family label | Always | AC-1.2 labels; Copywriter may refine wording, not merge or split | ≤4 words each | AC-1.2 |
| `jobCriteria.families.example.{key}` (13 keys) | Settings | Example line under each checkbox | Always | One or two typical titles in that family, drawn from the AC-1.3 table, so the Candidate can predict classification (for `other`: e.g. QA, hardware) | ≤8 words each | AC-1.3 |
| `jobCriteria.seniority.legend` | Settings | Fieldset legend | Always | Name the field: Seniority | ≤2 words | AC-2.1 |
| `jobCriteria.seniority.option.all` | Settings | Radio label | Always | Show postings at every level | ≤4 words | AC-2.1 |
| `jobCriteria.seniority.option.hideEntry` | Settings | Radio label | Always | Hide intern, junior, graduate and entry-level roles | ≤8 words | AC-2.1 |
| `jobCriteria.seniority.option.hideEntry.help` | Settings | Helper under option 2 | Always | Mid-level titles and titles with no level stay | ≤12 words | AC-2.2, 2.3 |
| `posting.age.posted` | Rows, cards, detail | Age label | `ageDays ≥ 31`, basis published | "Posted {n} days ago" | ≤5 words | AC-6.3 |
| `posting.age.updated` | Rows, cards, detail | Age label | `ageDays ≥ 31`, basis updated | Same, saying the date is the source's last update, not first publication | ≤5 words | AC-5.3, 6.3 |
| `postingDetail.posted.label` | Detail fact list | Fact label | Dated, basis published | Posted | ≤2 words | AC-6.4 |
| `postingDetail.updated.label` | Detail fact list | Fact label | Dated, basis updated | Updated (date is last update) | ≤2 words | AC-5.3, 6.4 |
| `postings.hidden.total` | Board | Hidden line lead | `total > 0`; singular and plural forms | "{n} postings hidden" | ≤4 words | AC-3.5 |
| `postings.hidden.reason.offTarget` | Board | Reason phrase | count > 0; singular/plural | "{n} off-target roles" | ≤4 words | AC-3.5 |
| `postings.hidden.reason.belowFloor` | Board | Reason phrase | count > 0 | "{n} entry-level" | ≤4 words | AC-3.5 |
| `postings.hidden.reason.undated` | Board | Reason phrase | count > 0 | "{n} without a posted date" | ≤5 words | AC-3.5 |
| `postings.hidden.reason.stale` | Board | Reason phrase | count > 0 | "{n} older than 60 days" | ≤5 words | AC-3.5 |
| `postings.hidden.join` | Board | Separator rules | — | How phrases join (comma list, closing full stop) | — | AC-3.5 |
| `postings.hidden.link` | Board | Link after the line | Line shown, except in all-hidden state | Go to Job criteria | ≤3 words | AC-3.5 |
| `postings.allHidden.title` | Board empty state | Title (h2) | Everything hidden, no filter | Eve has postings but none are shown | ≤8 words | AC-3.6 |
| `postings.allHidden.body` | Board empty state | Body | No undated hidden postings | Your role families, seniority and the 60-day limit decide what shows | ≤20 words | AC-3.6 |
| `postings.allHidden.bodyUndated` | Board empty state | Body | `undated > 0` | Postings without a posted date come back when Eve next reads their sources; settings decide the rest | ≤22 words | AC-5.6, 8.4 |
| `postings.allHidden.action` | Board empty state | Outline link | Always in this state | Change job criteria | ≤3 words | AC-3.6 |
| `postings.checkAgain.panel.text` | Board panel | Fact | `retryableCount > 0`; singular/plural | {n} postings weren't checked (across all tabs) | ≤12 words | AC-7.3 |
| `postings.checkAgain.panel.action` | Board panel | Outline button | Always in panel | Check again | ≤2 words | AC-7.3 |
| `postings.checkAgain.dialog.title` | Dialog | Title | Open | Ask whether to check {n} postings again | ≤6 words | AC-7.3 |
| `postings.checkAgain.dialog.body` | Dialog | Body | Open | Each posting gets one AI check that counts toward the monthly spend limit; if the limit is reached, the rest wait | ≤25 words | AC-7.3, 7.4 |
| `postings.checkAgain.dialog.cancel` | Dialog | Button | Open | Cancel | 1 word | — |
| `postings.checkAgain.dialog.confirm` | Dialog | Filled button | Open | Check {n} | ≤3 words | AC-7.3 |
| `postings.checkAgain.dialog.pending` | Dialog | Button while pending | Request running | Queuing… | ≤2 words | — |
| `postings.checkAgain.dialog.errorNet` | Dialog | Inline alert | 5xx, network, 4xx without message | Couldn't queue the checks; nothing changed; try again | ≤12 words | AC-7.5 |
| `postings.checkAgain.dialog.errorApi` | Dialog | Inline alert | 4xx with message | API message verbatim | — | — |
| `postings.checkAgain.toast.queued` | Toast | Success | queued > 0; singular/plural | {k} postings queued to check | ≤8 words | AC-7.5 |
| `postings.checkAgain.toast.nothingNew` | Toast | Info | queued = 0 | They're already queued; nothing new to check | ≤10 words | AC-7.5 |
| `posting.status.notCheckedYet` | Rows, cards, detail badge | Status label | Visible, never evaluated, not queued | Not sent for a check yet; wording must differ from the failed badge "Not checked" | ≤3 words | AC-4.3 |
| `posting.notCheckedYet.line` | Rows, detail | Reason line | Same | It became visible after a settings change; Check again on Job Postings checks it | ≤15 words | AC-4.3, 7.3 |
| `posting.status.failed` | Badge | Status label | `evaluation_failed` | Moves the hard-coded "Not checked" into the deck (FE3-3) | ≤3 words | — |
| `posting.failure.provider_error` | Rows, detail | Reason line | kind `provider_error` | Anthropic didn't answer; Check again on Job Postings retries. Never "paste the link again" | ≤15 words | AC-7.7 |
| `posting.failure.invalid_output` | Rows, detail | Reason line | kind `invalid_output` | The AI answer was unusable; Check again retries | ≤15 words | AC-7.7 |
| `posting.failure.timed_out` | Rows, detail | Reason line | kind `timed_out` | The check took too long; Check again retries | ≤15 words | AC-7.7 |
| `posting.failure.not_configured` | Rows, detail | Reason line | kind `not_configured` | The Anthropic API key isn't set on the server (Gherkin cause, verbatim); it's set there, not in the dashboard; then Check again. No link | ≤18 words (r1: raised from 15 to fit the 11-word Gherkin cause plus the server step and retry; wraps, never truncates) | AC-7.7; evaluation-failure-lines.feature |
| `posting.failure.no_career_profile` | Rows, detail | Reason line | kind `no_career_profile` | Must contain "the Career Profile isn't approved"; approve it, then Check again | ≤15 words | AC-7.7; evaluation-failure-lines.feature "Precondition failure lines name the cause" |
| `posting.failure.not_approved` | Rows, detail | Reason line | kind `not_approved` | Must contain "Anthropic isn't approved yet" (built text satisfies it) | ≤15 words | evaluation-failure-lines.feature |
| `posting.failure.posting_unavailable` | Rows, detail | Reason line | kind `posting_unavailable` | Must contain "the posting couldn't be read" (built text satisfies it) | ≤15 words | evaluation-failure-lines.feature |
| `postings.waitingNotice.text` | Board, Ranked tab notice (built) | Waiting notice | `waitingToBeCheckedCount > 0`; singular and plural forms, no "(s)" | {q} postings wait for the cost pause to end; Eve then checks and ranks them with the rest. Covers pasted links and Check-again postings alike | ≤22 words | AC-7.4, AC-7.10 |
| `postingDetail.hidden.reason.off_target` | Detail notice title | Hidden | first reason off-target | Hidden from your board: its role family isn't one you target | ≤12 words | AC-3.8 |
| `postingDetail.hidden.reason.below_seniority_floor` | Detail notice title | Hidden | first reason below floor | Hidden from your board: entry-level role | ≤12 words | AC-3.8 |
| `postingDetail.hidden.reason.undated` | Detail notice title | Hidden | first reason undated | Hidden from your board: no posted date | ≤12 words | AC-3.8 |
| `postingDetail.hidden.reason.older_than_60_days` | Detail notice title | Hidden | first reason stale | Hidden from your board: posted more than 60 days ago | ≤12 words | AC-3.8 |
| `postingDetail.hidden.body` | Detail notice body | Hidden | Always with notice | Eve keeps it; Applications still link here; no new Application can start from it | ≤20 words | AC-3.8, 3.9 |
| `postingDetail.hidden.link` | Detail notice | Link | Reason off-target or below floor | Change job criteria | ≤3 words | AC-3.8 |
| `addJobLink.hidden.created` | Add job link | Status line | Created, hidden | Saved, but hidden: {reason phrase} | ≤10 words | AC-5.7 |
| `addJobLink.hidden.existing` | Add job link | Status line | Known, hidden | You already have it; it's hidden: {reason phrase} | ≤12 words | AC-5.7 |
| `addJobLink.hidden.view` | Add job link | Link | With either line | View it | ≤2 words | AC-5.7 |
| `addJobLink.hidden.reason.{off_target,below_seniority_floor,undated,older_than_60_days}` | Add job link | Reason phrases | Filled into the two lines | Short lowercase reason phrases | ≤6 words each | AC-5.7 |
| `postings.announce.queued` | sr-only status | Live announcement | After queued toast | Mirrors the toast for the page status region | ≤10 words | — |

### Interaction patterns

- **Loading**: the hidden-counts line and the Check again panel render only once the first page has loaded; during the skeleton they are absent (no placeholder bar; they are optional lines). On tab or filter change the built 150ms dim applies to the list; the hidden line and panel do not change (counts ignore tab and filter), so they are not dimmed.
- **Empty**: first run (nothing stored) keeps the built first-run state linking to Sources. All hidden uses B4. Zero results under a filter uses slice 8. Ranked empty because of Match/technology criteria uses EPIC-0004. Precedence in B4.
- **Motion**: none new. The panel disappears without animation after the refetch (the toast already marks the change). Button press feedback is built (scale 0.97). Dialog open/close is the built AlertDialog motion; instant under reduced motion.
- **Real-time**: after Check again, the built Ranked waiting notice and row badges update on refetch; existing `checking` polling on the detail page is unchanged. No new polling on the board.
- **Destructive confirmations**: none. Check again is consequential (spend), not destructive, so the confirm button is the filled default, not destructive red.
- **Settings save**: unchanged EPIC-0004 flow; families and floor travel in the same PUT.

### Style decisions

**Per DESIGN.md.** No new tokens, colours or components. New icons come from the existing lucide set.

### Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Family checkbox row | "Solutions and customer engineering" wraps under its label at 375px and in the two-column grid | n/a (13 fixed) | n/a | Unknown key from API (stale bundle) | Unknown stored keys are not rendered; client sends only known keys; a 400 maps to `errorServer` |
| Families counter | — | "0 of 13" with error after Save | — | — | Tabular figures, never wraps off the legend line (legend wraps first) |
| Age label | "Updated 60 days ago" plus a long board name ("via We Work Remotely") wraps to a second meta line | Absent under 31 days | Detail of a hidden 900-day-old posting: "Posted 900 days ago", grouping for 1,000+ via `formatCopy` | `ageDays` null | Never truncated; card meta max 2 lines; null renders nothing |
| Posted fact (detail) | — | Undated: fact omitted | — | `postedOn` null | Omitted |
| Hidden-counts line | All four reasons with 4-digit counts: wraps to 3–4 lines at 375px | Absent when total 0 | 10,000+ uses en-US grouping | A reason count missing from the response | Treat missing as 0; omit; never shows "0 …" |
| All-hidden empty | — | — | 2,222 hidden | `undated` missing | Falls back to `body` |
| Check again panel | — | Absent at 0 | "929" and "10,000" in panel and confirm button; confirm button grows, never truncates | `retryableCount` missing | Panel not rendered |
| Toast | — | — | k = 929 | `queued` missing | Contract error: the dialog stays open and shows `dialog.errorNet`; never a toast without its number |
| Hidden notice (detail) | Reason text wraps | — | — | `hiddenReason` null | No notice; detail renders as today |
| Add job link status | Reason phrase wraps under field | — | — | `hiddenReason` missing | Built success toast path |

### Accessibility requirements

- **Families**: native `fieldset` + `legend`. The `<legend>` contains only "Role families", so the group's accessible name is exactly "Role families" (target-families-and-seniority-settings.feature:271). The visible counter sits outside the legend and is a description: the fieldset's `aria-describedby` lists, in order, the counter, the helper, and the error when shown (as `C-JC-LIST-COUNT`). The counter is not a live region; a checkbox toggle announces only the checkbox state. Each checkbox's accessible name is its label; the example line is linked with `aria-describedby`. On error the fieldset gets `aria-invalid="true"` and focus moves to the first checkbox; the error text is in a `role="alert"`-free `FieldError` announced via focus + description (no double announcement). Tab order: one stop per checkbox, Space toggles.
- **Seniority**: `fieldset` + `legend`; `RadioGroup` is one tab stop, arrow keys move selection; option 2's helper via `aria-describedby`.
- **Read-only while saving**: checkboxes and radios get `aria-disabled` (not `disabled`), so focus is not lost mid-save (EPIC-0004 pattern).
- **Age label**: rendered text inside `<time dateTime>`; icon `aria-hidden`; read as part of the title cell. No tooltip-only information.
- **Hidden line**: plain paragraph; link text "Change job criteria" is unique on the page except when the EPIC-0004 criteria empty state also shows, where both go to the same place (acceptable: same name, same target). Not a live region; the built sr-only status keeps announcing only the count line.
- **All-hidden empty**: title is an h2 like other empty states.
- **Check again panel**: `Alert` with no live role (it is a standing fact, not an interruption, so it is neither `role="alert"` nor `role="status"`). The button name holds no count; the panel text, linked with `aria-describedby`, supplies it.
- **Dialog**: built `ConfirmDialog`: Cancel has initial focus, Escape = Cancel (inert while pending), outside click does not close, title is the accessible name, body is the description. Error alert inside the dialog uses `role="alert"` so it is announced without moving focus. On close, focus returns to "Check again", or, when the panel has unmounted, to the active tab trigger (`finalFocus`).
- **Toasts**: Sonner announces; `postings.announce.queued` mirrors it in the page status region for consistency with other board announcements.
- **Detail hidden notice**: a static `Alert` with no live role, read in page order after the header; the link inside is a normal link.
- **Contrast**: all text uses existing muted/foreground tokens (≥4.5:1). Warning icon colour is decorative next to text.
- **Touch targets**: checkbox rows, radios and the panel button grow to 40–44px on coarse pointers.

### Responsive behavior

- **Below 640px**: families one column; panel button full width under the text; dialog full-width bottom-aligned per the built AlertDialog.
- **640px to 767px**: families two columns; panel text and button on one row; Postings still uses the card list.
- **768px and up (md)**: Postings table; age label in the Role cell meta line.
- **1024px and up (lg)**: Settings split layout (heading column left); Family column appears in the table with the new labels.
- **1280px**: as wireframes. No new breakpoint, no layout change to any template.

### Open design questions

1. **Check again placement. Closed (r1, prd.r1 P13, AC-7.3):** page level, above the tabs, shown whenever the count is above zero. B5 already specifies this.
2. **Not checked yet vs Check again panel count. Closed (r1, prd.r1 P14, AC-7.3):** one combined count of `evaluation_failed` and `not_checked` postings; one phrase in `postings.checkAgain.panel.text`.
3. **Hidden line link for undated/stale. Closed (r1, prd.r1 P15, AC-3.5, 3.6, 3.8):** the line always links to Job criteria except in the all-hidden empty state (B4 precedence step 4); the detail notice links only for `off_target` and `below_seniority_floor` (B6).
4. **Contract fields the UI needs** (for the Architect and contract session, not a design conflict): per row and detail `ageDays`, `postedOn` (WAT date), `postedDateBasis`; page `hiddenCounts {offTarget, belowSeniorityFloor, undated, olderThan60Days, total}`, `retryableCount`, an "any visible posting exists" signal; detail and paste responses `hiddenReason`; Check again response `queued`; never-evaluated visible postings need a distinguishable status value for `posting.status.notCheckedYet`.
5. **P2 (pasted links exempt)** would remove B7's created-and-hidden case for off-target and undated reasons; B7 stays as specified until the owner decides.

### TL;DR for downstream agents

- Surfaces: Settings > Job criteria gains a 13-checkbox Role families fieldset (with example titles and a "n of 13" counter) and a two-option Seniority radio group, above Match, saved by the existing Save; Postings gains an age label in each row/card title meta line (only at 31+ days, server `ageDays`, "Posted/Updated N days ago", plain muted text with `CalendarClock`), a hidden-counts line under the count line, an all-hidden empty state, and a "Check again" panel between Add job link and the tabs; posting detail gains a Posted/Updated date fact and a hidden notice.
- Primary actions: Save (settings) and Check link (Postings) stay the only filled buttons; Check again is outline and opens the built ConfirmDialog naming the count and AI spend; outcomes are a success toast (k queued), an info toast (0 new), or an inline alert inside the dialog for failures.
- Feedback decisions: zero families is refused inline under the legend on Save; age and hidden states are plain neutral facts, never warning colour; the all-hidden state replaces first-run and explains undated postings refill on the next source read; a hidden detail page shows no rank and no Prepare documents; a pasted hidden link gets a persistent inline line with "View it" instead of a toast.
- Copy: about 60 slot keys listed under Copy slots (13 family labels plus 13 example lines, settings, age, hidden line, all-hidden, Check again, failure lines for AC-7.7, Not checked yet, detail hidden notice, paste result); "Not checked yet" must read differently from the failed "Not checked".
- r1: legend accessible name is exactly "Role families" (counter is an `aria-describedby` description); added slots `posting.failure.no_career_profile`, `.not_approved`, `.posting_unavailable` and `postings.waitingNotice.text`; `posting.failure.not_configured` budget is ≤18 words. Open questions 1 to 3 closed by P13 to P15; open: the contract fields in Open question 4 (Architect/contract dependency, not a blocker) and P2 (question 5).
