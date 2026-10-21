# EPIC-0001 slice 8 design addendum r2: Job Postings paging and Posting filter

(r2) Revision r2 of `design-spec-slice-08-postings-paging-filter.md`, repair wave 1 (finding DR8-01 in `RUN_ROOT/reports/design-review.md`, sha256 `d02fbfd4bc5825df427416fe687fee54cf8746b78438790d35dbf0283aefd469`). Candidate decision D13 (12:15Z): menus are not exempt from the overlay header rule. r2 replaces the role family `DropdownMenu` with a `Popover` that has a visible title, a close control and a header divider, holding a checkbox group. It also folds in two in-scope review notes: the Load more width jump while busy, and the family control opening upward over the page title on phones. Every paragraph r2 changes is marked "(r2)". Everything else is r1 unchanged: all slot IDs stay, every Gherkin-quoted string stays, and the API is untouched.

Revision r1 of `design-spec-slice-08-postings-paging-filter.md` was written under the designer instruction at ai-team `bc14005` (run epic-0001-slice-08b). It changes only the Job Postings page (`/postings`) and the role family labels shown on the list and the detail page. Everything else in `design-spec.r4.md` stays. Visual decisions follow `DESIGN.md`.

Inputs: `prd-slice-08-postings-paging-filter.md` (sha256 `b0b6918da857fc7c8b8e25ab268a136eebe4f4cfe77769fad59694f919da85df`); Gherkin `postings-page-filter.feature` (WEB-nn), `postings-paging-and-filter.feature` (PF-nn), `role-family-classification.feature` (RF-nn), `pre-filter-titles.feature` (PRE-nn), with scenario numbers as in the SUMMARY of `postings-paging-and-filter.feature`; `.runs/slice-08b/scope.md`; `api-contract.md` (field names `families`, `keyword`, `limit`, `cursor`, `nextCursor`, `totalCount`, `waitingToBeCheckedCount` are now fixed by the contract); the built page and the uncommitted slice-08 frontend attempt in `apps/web` (read, not edited).

What r1 keeps from the first addendum: layout of the filter bar, "Load more" behaviour, focus rules, URL rules, the 60% dim on refetch, the empty-state decision order, and every string the Gherkin quotes. What r1 changes: copy IDs move to `screen.element.state` slots (mapping table at the end of Copy slots); the spec gains blueprints with wireframes, a feedback matrix, a status map and worst-case data; the copywriter now owns the final words of every slot the Gherkin does not quote.

### UX flows

Prerequisite for every journey: the Candidate has a dashboard session. Without one, `/postings?…` sends them to Google sign-in and returns them to the same URL with its query intact (WEB-45). No other permission applies; the product has one Candidate.

#### J1. Narrow a tab by role family (happy path)

1. The Candidate opens `/postings`. Ranked is selected. Below the tabs sits the filter bar: title search, then the "Role family" button (WEB-01).
2. (r2) They open "Role family". A panel opens below the button. Its header holds the title "Role family" and a Close button on one line, with a divider under it. Below sits the group "Show these role families" with nine checkboxes in Role Preference order (WEB-02). Focus lands on the first checkbox.
3. (r2) They check "Backend", then "Mobile". Each check applies at once and the panel stays open. The URL becomes `/postings?tab=ranked&families=backend,mobile` (history replaced) and the list restarts from page 1 (WEB-04, WEB-18).
4. Until the new first page arrives, the previous rows stay on screen at 60% opacity. When it arrives, the rows swap and the count line updates. The status region announces the new count line (WEB-42).
5. The button now reads "Role family" with a count badge "2"; its accessible name is "Role family 2 selected" (WEB-04). "Clear filters" appears at the end of the bar.
6. (r2) Escape, the Close button, or a click outside closes the panel. Escape and Close return focus to the "Role family" button; an outside click leaves focus where the Candidate clicked. Tabbing past the last control in the panel closes it and moves on to the next control after the button.

Most common failure: the first-page request fails (network or 5xx). The list area shows the existing page alert `postings.loadError.alert` with "Try again". The filter bar keeps the selection and stays usable, so the Candidate can retry or change the filter.

#### J2. Search by title

1. The Candidate types "react" into the search field.
2. 300 ms after the last keystroke, the URL gains `keyword=react` (history replaced, never one entry per keystroke) and the list restarts from page 1, previous rows dimmed (WEB-05, WEB-06, WEB-07).
3. Enter commits at once and never reloads the page (WEB-08).
4. Once the field holds text, a clear button appears inside it. The clear button, or Escape while the field holds text, empties the field and removes `keyword` at once; focus stays in the field (WEB-09). Escape in an empty field does nothing and is not captured.
5. The field accepts at most 100 characters (WEB-10). The URL holds the trimmed value; a field of only spaces removes `keyword`. The field shows what the Candidate typed, untrimmed, until the URL changes from outside (back, forward, a pasted link), which rewrites it.

Failure: as J1.

#### J3. Load more

1. Page 1 shows up to 25 rows. When `nextCursor` is not null, "Load more" sits below the list (WEB-24).
2. The Candidate selects it. The button keeps its place, shows the spinner and the busy label, and is marked busy and `aria-disabled`. A second press does nothing; exactly one request goes out (WEB-25).
3. The next page appends below the loaded rows. Any row whose id is already shown is dropped (WEB-28).
4. Focus moves to the title link of the first new row, scrolled into view with `block: "nearest"`. The status region announces how many rows arrived and how many are shown (WEB-43). The count line updates (WEB-21).
5. On the last page the button is removed (WEB-23). Focus is already on a row, so it is never lost.

Most common failure:
1. The page request fails. Loaded rows stay exactly as they were. An inline error line appears directly above the button and the button label becomes "Try again"; it is the same element, so focus stays on it (WEB-26). The status region announces the error line.
2. "Try again" resends the same cursor. On success the error line goes and step 3 continues.
3. If the failure was a `400` (cursor rejected), "Try again" restarts the view from page 1 without a cursor, because a stale cursor keeps failing (WEB-27). Focus moves to the first row's title link. No separate message: the restart is the recovery.

Edge: every row on the new page was already shown and `nextCursor` is still set. No rows are added, focus stays on "Load more", and the status region says so (WEB-29).

#### J4. Filter matches nothing

1. A family or keyword is set and `totalCount` is 0.
2. The list area shows the filter empty state: title, text, "Clear filters" (WEB-31). It replaces the first-run and "Nothing eligible right now" states while a filter is on (WEB-33, WEB-35). No count line, no "Load more", and the filter bar's own "Clear filters" hides so the page never has two.
3. "Clear filters" removes `families` and `keyword`, keeps `tab`, empties the field, unchecks every family, and moves focus to the search field (WEB-32).
4. The page then shows whichever state fits the unfiltered tab: rows, first-run (WEB-34), or "Nothing eligible right now".

#### J5. Change tab with a filter on

1. The Candidate selects "Skipped and excluded". The URL keeps `families` and `keyword` and changes `tab`; this is a pushed history entry, so Back returns to the previous tab with the same filter (WEB-17).
2. The list restarts from page 1 for the new tab and the same filter, previous rows dimmed until it arrives (WEB-18).

#### J6. Open a shared link, refresh, or a bad link

1. `/postings?tab=ranked&families=backend,mobile&keyword=senior` opens that tab with both families checked, "senior" in the field, page 1 only (WEB-11, WEB-12, WEB-13).
2. An invalid value (unknown or wrong-case family key, empty list item, keyword over 100 characters after trimming, whitespace-only keyword) is dropped without an error page. The URL is rewritten without it, in canonical order, with history replaced (WEB-16).
3. `/postings` with no parameters shows Ranked, nothing checked, empty field (WEB-14). Nothing is read from or written to storage (WEB-15).

#### J7. Waiting notice with a filter on

1. On Ranked, when `waitingToBeCheckedCount` is above 0, the existing waiting notice shows whatever the filter, including above the filter empty state (WEB-39).
2. Its "See them" link goes to `/postings?tab=all` with no filter. Waiting postings have no role family, so a family filter would hide the very rows the link promises.

### References

Mobbin MCP was available. Five web searches: job listings with search and filters; a list with "Load more" and a shown-of-total count; a filter empty state with clear-filters; a multi-select checkbox filter with a count; job search with keyword and family. The approved Eve shell, tabs, table and card list are not up for change; references only inform what sits inside them.

| Screen | Reference (Mobbin link) | Adopt | Reject |
|---|---|---|---|
| Postings filter bar | [Mercor, Explore opportunities](https://mobbin.com/screens/b1527c3a-5d57-4e86-b310-bc6a5b9ec23e) | Search field and filter button on one row directly under the tabs; filter menu anchored to its button, applies without a submit step | Applied-filter chips on a second row (adds a row at 360px; the badge on the button carries the count); numbered pagination |
| Postings filter bar | [Workable, Candidates](https://mobbin.com/screens/3f7ea552-a3d2-4733-bfb2-d4aab1c4ece9) | Count in the filter trigger ("Job (1)"); count line above the list ("3 CANDIDATES") | Separate "Search" submit button; a row of five filter dropdowns |
| Postings filter bar | [OpenAI Platform, Projects](https://mobbin.com/screens/33fe4ddf-be14-468f-8937-d19529a4a5ce) | Compact search left, quiet filter buttons beside it, no filled button in the bar | Its chip with an inline remove for each active filter |
| Load more | [OpenAI Platform, Projects](https://mobbin.com/screens/33fe4ddf-be14-468f-8937-d19529a4a5ce) | Plain outline "Load more" directly under the last row, no page numbers | Centred button (Eve aligns to the left ledger edge) |
| Count line | [Jira, List](https://mobbin.com/screens/1999248d-f1d5-41bf-8c63-f25c6ac7e1de) | "3 of 3" style shown-of-total count in quiet secondary text | Placing the count in the table footer (Eve's card list has no footer) |
| Count line | [komoot, Activities](https://mobbin.com/screens/ca640630-e768-4a0f-bdef-70599727cccf) | Count as one muted line between filters and list ("8 Activities") | Sort control on the same line (no sort in scope) |
| Filter empty state | [hilos, Tasks](https://mobbin.com/screens/3b2ad1e9-5b64-447a-9ce4-5cd630794b41) | Title says nothing matches "this view", one line of text, one outline "Clear filters" action | Illustration; the bordered box (Eve uses a soft muted fill, DESIGN.md rule 4) |
| Filter empty state | [Unify, Tasks](https://mobbin.com/screens/c4b23ce7-b83a-4f89-99a5-ca874425e715) | "No tasks matching these filters" plus a clear-filters action inside the list area | Text that repeats the title ("There are no tasks matching the filters you defined") |
| Filter empty state | [Square, Customers](https://mobbin.com/screens/908849c0-225c-47bc-ac34-767672676b5a) | Empty state sits where the rows would be, filters stay visible above | A help link in the body ("Learn more about smart groups") |
| Family panel (r2) | [Klaviyo, select list or segment](https://mobbin.com/screens/86ef11b2-efbb-4727-90a3-8581f1c92ac7) | Checkboxes that stay open while toggling; group label above the checkboxes | Type-to-filter field (nine fixed options don't need one); chips in the trigger |
| Family panel (r2) | [Voicenotes, notes filter](https://mobbin.com/screens/4aba8305-0618-4eba-acea-04ffe613307e) | "All" reset control in the same panel as the options | Putting "All notes" as a checkbox among the options (we use a separate item after a divider) |
| Family panel (r2) | [Workable, Job filter](https://mobbin.com/screens/3f7ea552-a3d2-4733-bfb2-d4aab1c4ece9) | Selected count shown in the trigger | Explanatory banner inside the panel |
| Family panel (r2) | [H&M, Color filter](https://mobbin.com/screens/e897be7a-d332-49f5-8df1-f0fbaeb617f7) | Filter overlay with its title and a close control on one header line, checkbox rows below | Full-height side sheet and a "View [12]" apply button (Eve applies each check at once; a sheet would change the approved layout) |
| Family panel (r2) | [GetYourGuide, Filters](https://mobbin.com/screens/1d06e8c2-82cd-4909-a9e5-ff7d175f2e9b) | Header with title and close, divider, checkbox group under a group heading | Modal dialog and "Show 323 results" submit; several groups in one overlay |

### Screen blueprints

One screen changes: Job Postings (`/postings`). It has one blueprint per state that changes the reading order. All slot IDs are defined under Copy slots.

#### B1. Job Postings, list state (rows exist)

- **Goal**: find the postings worth attention in the current tab, narrowed if needed.
- **Primary action**: unchanged from r4. The page's one filled button stays "Check link" in Add a job link. Within the list region, the main action is the title link of a row; "Load more" is outline.
- **Reading order**:
  1. Page title (existing).
  2. Add a job link (existing, unchanged).
  3. Tabs: Ranked, Skipped and excluded, All (existing).
  4. Filter bar, landmark `postings.filterBar.landmark`:
     1. Title search: hidden label `postings.search.label`, placeholder `postings.search.placeholder`, clear button `postings.search.clear` while it holds text.
     2. (r2) "Role family" button `postings.familyMenu.trigger`, plus a count badge `postings.familyMenu.badgeCount` and the hidden suffix `postings.familyMenu.triggerSelected` when 1 or more are checked. It opens the family panel (B2).
     3. "Clear filters" `postings.clearFilters.button`, only while a filter is on.
  5. Waiting notice `postings.waitingNotice.text` with link `postings.waitingNotice.link` (Ranked only, when the count is above 0).
  6. Count line: one of `postings.count.*`.
  7. Rank hint `postings.rankHint.filtered` (Ranked only, filter on).
  8. Posting list (existing table from 768px, card list below). Role family cell uses `postings.family.*` labels. Rank shows the global rank with gaps.
  9. Load more error line `postings.loadMore.error` (only after a failed page).
  10. "Load more" `postings.loadMore.idle` / `.busy` / `.retry` (only while `nextCursor` is set).
  11. Status region (visually hidden), messages `postings.announce.*`.
- **Disclosure**: (r2) the nine family checkboxes sit behind the "Role family" button, in the family panel. "Show all role families" `postings.familyMenu.showAll` sits in the panel after a divider, only when 1 or more are checked. No chips: the badge plus the panel carry the checked set. Explaining rank gaps is the only extra line; it shows only when gaps can occur (Ranked plus a filter).
- **Wireframe, 375px** (content box 343px; the Gherkin checks 360px, where the box is 328px and the same layout holds):

```
┌─────────────────────────────────────┐
│ ☰  Job Postings                     │  shell header (existing)
├─────────────────────────────────────┤
│ Add a job link                      │
│ [ https://…                       ] │
│ [ Check link ]  (primary, existing) │
│                                     │
│ Ranked  Skipped and excluded  All   │  tabs, scroll-x if needed
│ ‾‾‾‾‾‾                              │
│ ┌─────────────────────────────────┐ │
│ │ 🔍 Search titles              ✕ │ │  search, full width, 44px coarse
│ └─────────────────────────────────┘ │
│ [ Role family (2) ▾ ] Clear filters │  row 2: outline button, ghost button
│                                     │
│ ⏱ 2 saved link(s) aren't checked…   │  waiting notice (Ranked, count>0)
│   See them                          │
│                                     │
│ Showing 25 of 312 matching postings │  count line, 13px muted
│ Ranks are positions in the full …   │  rank hint (Ranked + filter)
│─────────────────────────────────────│
│ 1  Senior Backend Engineer          │  card list row (existing)
│    Acme · via Greenhouse            │
│    ✓ Ranked                         │
│─────────────────────────────────────│
│ 4  Flutter Developer                │
│    …                                │
│─────────────────────────────────────│
│ ⓘ Couldn't load more postings. …    │  error line, only after a failure
│ [          Load more              ] │  outline, full width below 640px
└─────────────────────────────────────┘
```

- **Wireframe, 1280px** (layout changes: one-row filter bar, table with role family column):

```
┌──────────┬────────────────────────────────────────────────────────────────────────────┐
│ sidebar  │ Job Postings                                                               │
│ (exist.) │                                                                            │
│          │ Add a job link   [ https://…                                ] [Check link] │
│          │                                                                            │
│          │ Ranked   Skipped and excluded   All                                        │
│          │ ‾‾‾‾‾‾                                                                     │
│          │ [🔍 Search titles          ✕] [ Role family (2) ▾ ]  Clear filters         │
│          │                                                                            │
│          │ ⏱ 2 saved link(s) aren't checked yet. … See them                           │
│          │                                                                            │
│          │ Showing 25 of 312 matching postings                                        │
│          │ Ranks are positions in the full Ranked list, so they can skip numbers here.│
│          │ Rank  Role                     Role family   Eligibility  Match  App sys  Status │
│          │ ──────────────────────────────────────────────────────────────────────── │
│          │ 1     Senior Backend Engineer  Backend       All rules…   4 of 5 Greenh.  Ranked │
│          │ 4     Flutter Developer        Mobile        …            …      …        …      │
│          │ …                                                                          │
│          │ [ Load more ]                                                              │
└──────────┴────────────────────────────────────────────────────────────────────────────┘
```

Search is 288px from 1024px, 256px from 640px. Nothing in the bar is right-aligned; it reads left to right like the tabs.

#### B2. Job Postings, family panel open (r2)

- **Goal**: pick which role families to see.
- **Primary action**: toggle a family checkbox (applies at once). No apply button.
- **Component**: non-modal `Popover` from `shared/ui/popover.tsx`, anchored to the "Role family" button. Its popup is a `role="dialog"` named by its title (Base UI default). This replaces the r1 `DropdownMenu` (Candidate decision D13: menus are not exempt from the overlay header rule).
- **Reading order**:
  1. Header (`PopoverHeader`, laid out as one row: `flex-row items-center justify-between gap-2`): title `postings.familyMenu.title` (`PopoverTitle`, DESIGN.md Section title role: Geist 15px / 1.4, 600) and the close button `postings.familyMenu.close` (ghost icon button, Lucide `X`, accessible name from the slot) on the same line. The header holds the title and close only, no description.
  2. Divider: `Separator`, full panel width, directly under the header.
  3. Checkbox group: a `<fieldset>` whose visible `<legend>` is `postings.familyMenu.groupLabel` (12.5px muted, meta-label role). Nine rows, each a `<label>` wrapping `Checkbox` plus the family label `postings.family.<key>`, in Role Preference order (WEB-02). The whole row is the hit area.
  4. Divider and "Show all role families" `postings.familyMenu.showAll` (ghost button, full width, start-aligned text), only when 1 or more are checked.
- **Disclosure**: none inside the panel.
- **Overlay header rule**: met. Visible title of 2 words on the same line as the close control, divider below, no description.
- **Placement (r2, fixes the review note "opens upward over the page title on phones")**: `side="bottom"`, `align="start"`, `sideOffset={4}`. Prefer below the button at every width. Flip above only when the space below the button is under 240px (enough for the header and three rows), and never overlap the sticky shell header: collision padding at the top equals the header height (56px, `--header-height`), 16px elsewhere. The panel's height is at most the available height on its side (Base UI `--available-height`) and at most 480px. When the nine rows don't fit, only the checkbox group scrolls (`overflow-y-auto`, `overscroll-contain`); the header with the title and Close, and the "Show all" footer, stay fixed. The panel is non-modal, so the page can still scroll; the panel follows its button.
- **Size**: `w-72` (288px) default, `max-w-[calc(100vw-32px)]` so it fits at 320px. Label text wraps, never clips.
- **Wireframe, 375px** (button on row 2 of the filter bar; panel opens below, left edges aligned):

```
│ [ 🔍 Search titles                ] │
│ [ Role family (2) ▾ ] Clear filters │
│ ┌──────────────────────────────┐    │
│ │ Role family               ✕  │    │  header: title (15px/600) + Close, one line
│ │──────────────────────────────│    │  divider
│ │ Show these role families     │    │  legend, 12.5px muted
│ │ ☐ Senior frontend            │ ▲  │  44px rows on coarse pointer
│ │ ☐ Hands-on technical lead    │ █  │  only this group scrolls
│ │ ☐ Fullstack                  │ █  │  when the viewport is short
│ │ ☐ Product engineering        │ │  │
│ │ ☑ Backend                    │ │  │
│ │ ☑ Mobile                     │ │  │
│ │ ☐ DevOps and platform        │ │  │
│ │ ☐ People management          │ │  │
│ │ ☐ Other                      │ ▼  │
│ │──────────────────────────────│    │
│ │ Show all role families       │    │  only when 1+ checked, fixed footer
│ └──────────────────────────────┘    │
```

- **Wireframe, 1280px**: the same panel under the button on the one-row filter bar; on a fine pointer rows are 32px, so all nine fit (about 400px tall) without scrolling.

```
│ [🔍 Search titles          ] [ Role family (2) ▾ ]  Clear filters             │
│                              ┌──────────────────────────────┐                  │
│                              │ Role family               ✕  │                  │
│                              │──────────────────────────────│                  │
│                              │ Show these role families     │                  │
│                              │ ☐ Senior frontend            │                  │
│                              │ …nine rows…                  │                  │
│                              │──────────────────────────────│                  │
│                              │ Show all role families       │                  │
│                              └──────────────────────────────┘                  │
```

#### B3. Job Postings, filter empty state

- **Goal**: understand that the filter, not the database, is empty, and get out in one step.
- **Primary action**: "Clear filters" `postings.filterEmpty.action` (outline; the page's filled button stays "Check link").
- **Reading order**: 1 to 4 as B1 (the bar's own "Clear filters" hidden); 5. waiting notice (Ranked, count above 0); 6. icon `SearchX`, title `postings.filterEmpty.title` (h2), text `postings.filterEmpty.text`, action.
- **Disclosure**: none.
- **Wireframe, 375px**:

```
│ [ 🔍 flutter                     ✕ ] │
│ [ Role family (1) ▾ ]               │  bar "Clear filters" hidden here
│                                     │
│ ┌─────────────────────────────────┐ │  soft muted fill, no border
│ │ (⌕)  No postings match these     │ │
│ │      filters                     │ │
│ │      Try fewer words in the …    │ │
│ │ [ Clear filters ]                │ │
│ └─────────────────────────────────┘ │
```

At 1280px `QuietEmpty` lays out in one row: icon, title and text, action at the end. Existing component behaviour.

#### B4. Job Postings, first load

- **Goal**: show the page frame at once while page 1 loads.
- **Primary action**: none until data arrives; the filter bar is already usable.
- **Reading order**: 1 to 4 as B1 (the bar renders from the URL at once); 5. a skeleton line `w-40` where the count line goes; 6. `PostingsListSkeleton` (existing).
- **Disclosure**: none.
- **Wireframe, 375px**:

```
│ [ 🔍 Search titles                ] │
│ [ Role family ▾ ]                   │
│ ▒▒▒▒▒▒▒▒▒▒                          │  count skeleton
│ ▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒             │  existing list skeleton rows
│ ▒▒▒▒▒▒▒▒▒▒▒▒▒▒                      │
```

#### B5. Job Postings, page-load error

- **Goal**: recover from a failed first page.
- **Primary action**: "Try again" in the alert (existing `LoadErrorAlert`, outline, small).
- **Reading order**: 1 to 4 as B1 (filter bar usable); 5. destructive alert `postings.loadError.alert` with `postings.loadError.retry`.
- **Disclosure**: none.
- **Wireframe, 375px**:

```
│ [ 🔍 react                       ✕ ] │
│ [ Role family ▾ ]   Clear filters   │
│ ┌─────────────────────────────────┐ │
│ │ ⓘ Couldn't load this page.       │ │  destructive alert (existing)
│ │                    [ Try again ] │ │
│ └─────────────────────────────────┘ │
```

#### B6. Job Postings, unfiltered empty states (unchanged, listed for the decision order)

First-run (`C-EMPTY-2`, "No Job Postings yet", "Choose Job Sources") and Ranked zero ("Nothing eligible right now") keep their r4 copy and layout. They show only with no filter on (WEB-36, WEB-37, WEB-38). The first-run check now reads `totalCount` of an unfiltered `tab=all&limit=1` request. Their slots are listed under Copy slots as existing, unchanged.

### Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| Job Postings (`/postings`), revised | Ranked list and paste, now narrowed and paged | Add a job link; tabs; filter bar; waiting notice; count line; rank hint; posting list; load-more error line; Load more; status region | Order exactly as B1. Every r4 element keeps its behaviour |
| Filter bar (new, composed) (r2) | Narrow the current tab | `role="search"` (or `<search>`) named `postings.filterBar.landmark`; title search; "Role family" button; "Clear filters" | FSD home `features/filter-postings` (UI and URL parsing); the page composes it with the list (WEB-44). Built from existing `InputGroup`, `Popover`, `Checkbox`, `Separator`, `Button`, `Badge` |
| Title search | Keyword filter | `InputGroup`: `Search` icon addon (inline-start), `InputGroupInput type="search"`, clear `InputGroupButton` with `X` (inline-end, only when non-empty) | Visually hidden `<label>`; `maxLength={100}` (contract `POSTING_KEYWORD_MAX_LENGTH`); `autoComplete="off"`; `enterKeyHint="search"`; native WebKit cancel button hidden so only one clear control exists |
| Role family button (r2) | Opens the family panel | `PopoverTrigger` rendered as `Button variant="outline" size="lg"`: text, count `Badge variant="secondary"` (tabular, `shrink-0`), hidden suffix, `ChevronDown` | `aria-haspopup="dialog"`, `aria-expanded` (Base UI defaults). Accessible name unchanged: "Role family", or "Role family {count} selected" (WEB-04) |
| Role family panel (r2) | Family filter | `PopoverContent` (`side="bottom" align="start"`, `w-72 max-w-[calc(100vw-32px)]`, `p-0`, flex column, max height from `--available-height` capped at 480px): `PopoverHeader` row with `PopoverTitle` and a ghost icon `Button` closing the popover (`PopoverPrimitive.Close` render prop); `Separator`; scrollable `<fieldset>` with `<legend>` and nine `<label>` + `Checkbox` rows; `Separator` and ghost "Show all role families" button when 1+ checked | Non-modal. Replaces the r1 `DropdownMenu`; `closeOnClick={false}` no longer needed. Header and footer fixed, group scrolls |
| Clear filters (bar) | Remove family and keyword | `Button variant="ghost" size="sm"` | Hidden with no filter on, and while the filter empty state shows |
| Count line (new) | How many postings the view has | One `<p>`, Secondary type, tabular figures | Hidden when `totalCount` is 0. Skeleton `w-40` before the first page |
| Rank hint (new) | Explain rank gaps | One `<p>`, Secondary type, directly under the count line | Ranked only, filter on, at least one row shown |
| Posting list, revised | Rows | Unchanged layout; role family cell uses `postings.family.*`; rank cell shows global rank | Role family column from lg only, as r4. Card list below 768px |
| Load-more error line (new) | A later page failed | `CircleAlert` 16px plus text, 13px `text-destructive-text`, `id` referenced by the button's `aria-describedby` | Directly above the button; removed while the retry is in flight and after success |
| Load more (new) | Fetch the next page | `Button variant="outline" size="lg"`, `ButtonSpinner` while busy | `w-full sm:w-auto`, left-aligned. `aria-disabled` and `aria-busy`, never `disabled`. Removed on the last page |
| Status region (new) | Screen-reader announcements | One visually hidden `<p role="status">` per page | Replaces `aria-live` on the list `<section>` |
| Filter empty state (new) | Filter matched nothing | `QuietEmpty`, icon `SearchX`, `titleAs="h2"`, outline action | Replaces the list area. Beats first-run and Ranked zero |
| First-run empty state (`C-EMPTY-2`) | Nothing exists anywhere | Unchanged | Only with no filter |
| Ranked zero state | Postings exist, none ranked | Unchanged | Only with no filter |
| Page load error (`C-ERR-1`) | First page failed | Existing `LoadErrorAlert` | Filter bar stays usable above it |
| Waiting notice (`C-LINK-11`) | Unchecked pasted links | Existing `Alert` with `Clock` | Ignores the filter; link has no filter |
| Posting detail page | Role family label | Existing meta row | Only the label set grows (WEB-03) |

New primitives: none. (r2) The family panel uses the existing `shared/ui/popover.tsx` header primitive (`PopoverHeader`, `PopoverTitle`) with class overrides for the one-line title-and-close layout; `PopoverHeader` stays a plain `div`, so no change to the shared component is needed. If Frontend prefers a reusable `title + close` header across overlays, adding an optional close slot to `PopoverHeader` is a `shared/ui` change outside this slice; do it only through a separate decision.

### Feedback matrix

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Family checked or unchecked (r2) | Checkbox state in the panel, count badge on the button, count line update and announcement | Neutral | Plain | `ChevronDown` on button (badge carries the number); check mark in the checkbox | `postings.familyMenu.badgeCount`, `postings.familyMenu.triggerSelected`, `postings.count.*`, `postings.announce.viewSettled` | Uncheck, "Show all role families", "Clear filters" |
| Family panel opened (r2) | Overlay (non-modal popover) with title, Close and divider; focus to first checkbox | Neutral | Plain | `X` on Close | `postings.familyMenu.title`, `postings.familyMenu.close`, `postings.familyMenu.groupLabel` | Escape, Close, outside click |
| Family panel closed (r2) | Overlay removed; focus back on the button (Escape, Close, "Show all") | Neutral | Plain | none | none | n/a |
| "Show all role families" (r2) | Every checkbox unchecked, panel closes, focus to button, count announced | Neutral | Plain | none | `postings.familyMenu.showAll`, `postings.count.*`, `postings.announce.viewSettled` | Check families again |
| Keyword committed (debounce, Enter) | Count line update and announcement | Neutral | Plain | none | `postings.count.*`, `postings.announce.viewSettled` | Clear button, Escape, "Clear filters" |
| Tab or filter change in flight | Previous rows dimmed to 60% after 150 ms; list `aria-busy` | Neutral | Outline (in progress) | none | none (no text) | Wait, or change the filter again |
| Tab or filter settles with rows | Count line text, announced | Neutral | Plain | none | `postings.count.*`, `postings.announce.viewSettled` | n/a |
| Filter settles with 0 matches | Inline empty state in the list area, title announced | Neutral | Plain | `SearchX` | `postings.filterEmpty.title`, `.text`, `.action`, `postings.announce.filterEmpty` | "Clear filters" |
| First page fails | Inline alert panel in place of the list | Destructive | Strong | `CircleAlert` | `postings.loadError.alert`, `postings.loadError.retry` | "Try again" (same request) |
| Load more pressed | Busy state on the button | Neutral | Outline | spinner (`ButtonSpinner`) | `postings.loadMore.busy` | none needed; second press ignored |
| Load more succeeds, more remain | Rows appended, focus to first new row, announcement | Neutral | Plain | none | `postings.announce.loadedMore`, `postings.count.*` | n/a |
| Load more succeeds, last page | Rows appended, button removed, announcement | Neutral | Plain | none | `postings.announce.loadedAll`, `postings.count.*` | n/a |
| Load more page held only repeats | Announcement only, focus stays on button | Neutral | Plain | none | `postings.announce.nothingNew` | "Load more" again |
| Load more fails (network, 5xx) | Inline error line above the button, button becomes retry, announced | Destructive | Strong | `CircleAlert` | `postings.loadMore.error`, `postings.loadMore.retry`, `postings.announce.loadFailed` | "Try again" resends the cursor |
| Load more fails with 400 (cursor rejected) | Same as above | Destructive | Strong | `CircleAlert` | `postings.loadMore.error`, `postings.loadMore.retry`, `postings.announce.loadFailed` | "Try again" restarts from page 1, focus to first row |
| Invalid value in URL | Silent: value dropped, URL rewritten (replace) | n/a | n/a | none | none | n/a. Silence is deliberate (WEB-16): the Candidate sees the valid view and the controls show what applies |
| "Clear filters" (bar or empty state) | Controls reset, focus to search, count announced | Neutral | Plain | none | `postings.count.*`, `postings.announce.viewSettled` | n/a |
| Clear search (button or Escape) | Field empties, view restarts, count announced | Neutral | Plain | none | `postings.count.*`, `postings.announce.viewSettled` | n/a |
| Poll refresh (rows in "Checking") | Silent in-place update; count line may change | n/a | n/a | none | none | n/a. No announcement, focus move or dim |
| Waiting postings exist | Existing notice (alert panel, neutral) | Neutral | Outline | `Clock` | `postings.waitingNotice.text`, `.link` | "See them" |

No toasts in this slice. Every event is visible in the list itself, and the Candidate's eyes are on the list or the button.

### Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Filter active (badge "n" on "Role family", "Clear filters" shown) | Plain | Neutral (secondary badge) | `ChevronDown` with badge; the visible count is the signal | Settled user choice, not something needing action. Secondary neutral because it is a fact about the view, not about a posting |
| View refreshing (dimmed rows) | Outline (in progress) | Neutral | none, opacity only, plus `aria-busy` | Transient, under one request long; text would flash on every keystroke |
| Loading next page | Outline (in progress) | Neutral | spinner | In progress; the button itself carries it |
| Next page failed | Strong | Destructive | `CircleAlert` | The Candidate must act to get the rest |
| First page failed | Strong | Destructive | `CircleAlert` | Nothing to show until they retry |
| Nothing matches the filter | Plain | Neutral | `SearchX` | Settled, caused by their own choice; one recovery action, no alarm |
| All loaded (button gone, count without "Showing") | Plain | Neutral | none | Settled; the count line wording carries it |
| Global rank with gaps | Plain | Neutral | none | Secondary fact, explained by the hint line |

Posting statuses (Ranked, Checking, Skipped, Excluded, Waiting to be checked) keep the r4 status vocabulary unchanged.

### Copy slots

Rules for every slot:

- Numbers use `en-US` grouping ("1,204") and tabular figures. `{n}` is `totalCount`; `{loaded}` is the rows on screen after dedupe; `{k}` is the rows a page added after dedupe; `{count}` is the number of checked families.
- A filter is "on" when `families` or `keyword` is set. "More remain" means `nextCursor` is not null. Never decide wording by comparing `{loaded}` with `{n}`; data can change between loads.
- Each plural slot has a separate singular slot (`…One`). Messages are whole sentences with structured variables, never concatenated fragments, so a translator can reorder them.
- **Exact** means the Gherkin quotes the string: the copywriter keeps it word for word, or a change goes through the Revision loop with a Gherkin revision. Other slots carry the intent and the current draft; the copywriter owns the final words.
- Voice: plain, calm, exact, as `design-spec.r4.md`. Product terms from `CONTEXT.md`: Job Posting, Role family, Posting filter, Ranked. Never "role filter", "category", "search results".

#### New slots (44) (r2: two added, `postings.familyMenu.title` and `postings.familyMenu.close`; every other ID unchanged)

| ID | Screen/Component | Situation | Condition | Intent (what the string must convey) | Budget | Gherkin ID |
|---|---|---|---|---|---|---|
| `postings.filterBar.landmark` | Filter bar | Accessible name of the search landmark | Always | Names the region as the place to narrow Job Postings. Exact: "Filter Job Postings" | 3 words | WEB-01 |
| `postings.search.label` | Title search | Visually hidden label | Always | Says the field searches job titles only, not descriptions. Exact: "Search job titles" | 4 words | WEB-01, WEB-41 |
| `postings.search.placeholder` | Title search | Placeholder in the empty field | Field empty | Short hint of what to type; not the label. Draft: "Search titles" | 3 words, fits 220px at 14px | none |
| `postings.search.clear` | Title search | Accessible name of the icon-only clear button | Field holds text | Names what the button clears. Exact: "Clear title search" | 4 words | WEB-41 |
| `postings.familyMenu.trigger` | Role family button | Visible button text | Always | Names the filter by its glossary term. Exact: "Role family" | 2 words | WEB-01, WEB-41 |
| `postings.familyMenu.badgeCount` | Role family button | Count badge after the text | 1 or more checked | The number of checked families, digits only: "{count}" | 1 number | WEB-04 |
| `postings.familyMenu.triggerSelected` | Role family button | Visually hidden text after the badge | 1 or more checked | Completes the accessible name so it reads "Role family {count} selected". Exact: " selected" (leading space) | 1 word | WEB-04 |
| `postings.familyMenu.title` (r2) | Family panel | Visible overlay title (`PopoverTitle`), also the panel's accessible name | Panel open | Names the panel by its glossary term, matching the button that opened it. Proposed: "Role family" | 6 words max (overlay title budget); 2 proposed | WEB-02 (proposed revision quotes it) |
| `postings.familyMenu.close` (r2) | Family panel | Accessible name of the icon-only close button in the header | Panel open | Closes the panel; selections already applied stay. Proposed: "Close" (same word as the shared dialog close button) | 1 to 3 words | WEB-41 (proposed revision quotes it), WEB-46 (proposed new) |
| `postings.familyMenu.groupLabel` (r2) | Family panel | Visible legend of the checkbox group | Panel open | Says that checked families are the ones shown. Exact: "Show these role families" | 5 words | WEB-02 |
| `postings.familyMenu.showAll` (r2) | Family panel | Ghost button after the divider | 1 or more checked | Unchecks every family in one step; phrased as the outcome. Draft: "Show all role families" | 5 words | none |
| `postings.family.senior_frontend` (r2) | Family panel checkbox, list cell, detail page | Label for the key | Always | Exact: "Senior frontend" | 3 words | WEB-02 |
| `postings.family.technical_lead` | as above | Label for the key | Always | Exact: "Hands-on technical lead" | 3 words | WEB-02 |
| `postings.family.fullstack` | as above | Label for the key | Always | Exact: "Fullstack" | 3 words | WEB-02 |
| `postings.family.product_engineering` | as above | Label for the key | Always | Exact: "Product engineering" | 3 words | WEB-02 |
| `postings.family.backend` | as above | Label for the key | Always | Exact: "Backend" | 3 words | WEB-02, WEB-03 |
| `postings.family.mobile` | as above | Label for the key | Always | Exact: "Mobile" | 3 words | WEB-02, WEB-03 |
| `postings.family.devops_platform` | as above | Label for the key | Always | Exact: "DevOps and platform" | 3 words | WEB-02, WEB-03 |
| `postings.family.people_management` | as above | Label for the key | Always | Exact: "People management". Closes r4 OPEN[designer] FE3-2 | 3 words | WEB-02 |
| `postings.family.other` | as above | Label for the key | Always | Exact: "Other". Closes r4 OPEN[designer] FE3-2 | 3 words | WEB-02 |
| `postings.clearFilters.button` | Filter bar | Ghost button | Filter on, and the filter empty state not shown | Removes families and keyword, keeps the tab. Exact: "Clear filters" | 2 words | WEB-04, WEB-41 |
| `postings.count.all` | Count line | Count, no filter | All loaded, `{n}` ≠ 1 | How many postings this tab has. Exact form: "{n} postings" | 8 words | WEB-20, WEB-23 |
| `postings.count.allOne` | Count line | Count, no filter | All loaded, `{n}` = 1 | Exact: "1 posting" | 8 words | WEB-20 |
| `postings.count.partial` | Count line | Count, no filter | More remain | How many are shown of the tab's total. Exact form: "Showing {loaded} of {n} postings" | 8 words | WEB-20, WEB-21 |
| `postings.count.filteredAll` | Count line | Count, filter on | All loaded, `{n}` ≠ 1 | How many postings match. Exact form: "{n} matching postings" | 8 words | WEB-20 |
| `postings.count.filteredAllOne` | Count line | Count, filter on | All loaded, `{n}` = 1 | Exact: "1 matching posting" | 8 words | WEB-20 |
| `postings.count.filteredPartial` | Count line | Count, filter on | More remain | How many are shown of the matches. Exact form: "Showing {loaded} of {n} matching postings" | 8 words | WEB-19, WEB-20 |
| `postings.rankHint.filtered` | Rank hint | Helper line under the count | Ranked tab, filter on, 1+ rows | Ranks are global submission positions, so numbers skip here. Exact: "Ranks are positions in the full Ranked list, so they can skip numbers here." | 14 words; helper text, exceeds the 8-word heading budget by design because it is not a heading | WEB-30 |
| `postings.loadMore.idle` | Load more | Button text | More remain, not busy, no error | Fetch the next 25. Exact: "Load more" | 2 words | WEB-22 to WEB-25 |
| `postings.loadMore.busy` | Load more | Button text while fetching | Request in flight | Honest progress word, no promise of time. Exact: "Loading…" (single ellipsis character) | 1 word | WEB-25 |
| `postings.loadMore.retry` | Load more | Button text after a failure | Last page request failed | Retry the same page (or restart after a 400). Exact: "Try again" | 2 words | WEB-26, WEB-27 |
| `postings.loadMore.error` | Load-more error line | Inline line above the button | Last page request failed | What failed and that nothing already shown was lost. Exact: "Couldn't load more postings. The ones above are still here." | 11 words | WEB-26, WEB-27 |
| `postings.announce.viewSettled` | Status region | After a tab, family, keyword or clear change settles with rows | `totalCount` > 0 | Same text as the count line now shown (one of `postings.count.*`). Example exact: "12 matching postings" | as count line | WEB-42 |
| `postings.announce.filterEmpty` | Status region | After a change settles with no matches | Filter on, `totalCount` = 0 | Same text as `postings.filterEmpty.title` | 6 words | WEB-31 |
| `postings.announce.loadedMore` | Status region | After Load more | `{k}` ≠ 1, more remain | Rows added and the new shown-of-total. Exact form: "{k} more postings loaded. Showing {loaded} of {n}." | 10 words | WEB-43 |
| `postings.announce.loadedMoreOne` | Status region | After Load more | `{k}` = 1, more remain | Form: "1 more posting loaded. Showing {loaded} of {n}." | 10 words | WEB-43 (plural form) |
| `postings.announce.loadedAll` | Status region | After Load more | `{k}` ≠ 1, last page | Rows added and that everything is now shown. Exact form: "{k} more postings loaded. All {n} are shown." | 10 words | WEB-28 |
| `postings.announce.loadedAllOne` | Status region | After Load more | `{k}` = 1, last page | Form: "1 more posting loaded. All {n} are shown." | 10 words | WEB-28 (plural form) |
| `postings.announce.nothingNew` | Status region | After Load more | `{k}` = 0, more remain | The page held only rows already shown; pressing again continues. Exact: "No new postings on that page. Load more to keep going." | 11 words | WEB-29 |
| `postings.announce.loadFailed` | Status region | After Load more fails | Request failed | Same text as `postings.loadMore.error` | 11 words | WEB-26 |
| `postings.announce.restarted` | Status region | After "Try again" restarted the list from page 1 following a rejected cursor | 400 on a page request, retry succeeded | The list started over from the top, then the count. Draft: "The list started again from the top. Showing {loaded} of {n}." (use the matching/unfiltered count wording of the view; `{n}`-only forms when all loaded) | 14 words | WEB-27 (behaviour; text not quoted) |
| `postings.filterEmpty.title` | Filter empty state | Heading (h2) | Filter on, `totalCount` = 0 | The filter, not the database, is empty. Exact: "No postings match these filters" | 6 words | WEB-31, WEB-33, WEB-35 |
| `postings.filterEmpty.text` | Filter empty state | One line under the title | as above | The two ways to widen the view. Exact: "Try fewer words in the title search or more role families." | 11 words | WEB-31 |
| `postings.filterEmpty.action` | Filter empty state | Outline button | as above | Same action and wording as the bar button. Exact: "Clear filters" | 2 words | WEB-31, WEB-32, WEB-34 |

#### Existing slots this slice renders (12, unchanged; listed so the deck and the build stay complete)

| ID | Screen/Component | Situation | Condition | Intent | Budget | Gherkin ID |
|---|---|---|---|---|---|---|
| `postings.loadError.alert` | Page load error | Alert title | First page failed | r4 `C-ERR-1`. Exact: "Couldn't load this page." | existing | none in slice 8 |
| `postings.loadError.retry` | Page load error | Alert action | as above | r4 `C-ERR-1`. Exact: "Try again" | existing | none in slice 8 |
| `postings.waitingNotice.text` | Waiting notice | Notice text | Ranked, `waitingToBeCheckedCount` > 0, any filter | r4 `C-LINK-11`. Exact: "{q} saved link(s) aren't checked yet. They're checked when the cost pause ends, then ranked with the rest." | existing (23 words) | WEB-39 |
| `postings.waitingNotice.link` | Waiting notice | Link to `/postings?tab=all`, no filter | as above | Exact: "See them" | existing | WEB-39 |
| `postings.firstRun.title` | First-run empty state | Heading | No filter, no posting on any tab | r4 `C-EMPTY-2`. Exact: "No Job Postings yet" | existing | WEB-34, WEB-36 |
| `postings.firstRun.text` | First-run empty state | Text | as above | r4 `C-EMPTY-2` text, unchanged | existing | none |
| `postings.firstRun.action` | First-run empty state | Button link to `/sources` | as above | Exact: "Choose Job Sources" | existing | WEB-34, WEB-36 |
| `postings.rankedEmpty.title` | Ranked zero state | Heading | No filter, Ranked, no rows, postings exist | Exact: "Nothing eligible right now" | existing | WEB-37, WEB-38 |
| `postings.rankedEmpty.text` | Ranked zero state | Text | as above | r4 text, unchanged | existing | none |
| `postings.list.familyColumn` | Posting table | Column header (lg and up) | Always | Exact: "Role family" | existing | none |
| `postingDetail.meta.familyLabel` | Posting detail page | Meta row label | Posting has a family | Exact: "Role family"; value is a `postings.family.*` label | existing | WEB-03 |
| `postings.list.skipNotSoftware` | Posting row reason line | Skip reason `not_software_role` | Skipped tab and All | Exact: "Skipped: not a software engineering role." | existing | PRE-06 |

Total: (r2) 56 slots (44 new, 12 existing). The tab labels, "Add a job link", the table's other headers and the scroll-region name are r4 strings this slice does not touch.

#### Old copy ID to new slot ID

The Gherkin quotes strings under the old IDs. No string changed, so no Gherkin scenario changes; only the ID used to find the string moves.

| Old ID (first addendum) | New slot ID | String unchanged? |
|---|---|---|
| C-FILTER-1 | `postings.search.label` | yes |
| C-FILTER-2 | `postings.search.placeholder` | yes (draft, copywriter may change) |
| C-FILTER-3 | `postings.search.clear` | yes |
| C-FILTER-4 | `postings.familyMenu.trigger` | yes |
| C-FILTER-5 | `postings.familyMenu.triggerSelected` | yes |
| (badge digits, unnumbered) | `postings.familyMenu.badgeCount` | yes |
| C-FILTER-6 | `postings.familyMenu.groupLabel` | yes |
| C-FILTER-7 | `postings.familyMenu.showAll` | yes (draft) |
| C-FILTER-8 | `postings.clearFilters.button` | yes |
| C-FILTER-9 | `postings.rankHint.filtered` | yes |
| C-FILTER-10 | `postings.filterBar.landmark` | yes |
| C-PAGE-1 | `postings.count.all`, `postings.count.allOne` | yes |
| C-PAGE-2 | `postings.count.partial` | yes |
| C-PAGE-3 | `postings.count.filteredAll`, `postings.count.filteredAllOne` | yes |
| C-PAGE-4 | `postings.count.filteredPartial` | yes |
| C-PAGE-5 | `postings.loadMore.idle` | yes |
| C-PAGE-6 | `postings.loadMore.busy` | yes |
| C-PAGE-7 | `postings.loadMore.error`, `postings.announce.loadFailed` | yes |
| C-PAGE-8 | `postings.loadMore.retry` | yes |
| C-PAGE-9 | `postings.announce.loadedMore`, `postings.announce.loadedMoreOne` | yes |
| C-PAGE-10 | `postings.announce.loadedAll`, `postings.announce.loadedAllOne` | yes |
| C-PAGE-11 | `postings.announce.nothingNew` | yes |
| C-EMPTY-9 (title / text / action) | `postings.filterEmpty.title` / `.text` / `.action` | yes |
| C-FAMILY-1 (nine labels) | `postings.family.<key>` (nine slots) | yes |
| none (r2) | `postings.familyMenu.title`, `postings.familyMenu.close` | new slots |
| (implicit: count line re-announced) | `postings.announce.viewSettled`, `postings.announce.filterEmpty` | yes |
| none | `postings.announce.restarted` | new slot |
| C-ERR-1, C-LINK-11, C-EMPTY-2, Ranked zero (r4) | `postings.loadError.*`, `postings.waitingNotice.*`, `postings.firstRun.*`, `postings.rankedEmpty.*` | yes, existing |

### Interaction patterns

#### Loading

- First visit, no data: the filter bar renders at once from the URL. The count line is a `SkeletonText` of width `w-40`; the list is the existing `PostingsListSkeleton` (B4).
- Tab or filter change: keep the previous rows on screen (placeholder data from the previous view). While placeholder data shows, the list wrapper goes to `opacity-60`, with `transition-opacity duration-150 delay-150 ease-[cubic-bezier(0.25,1,0.5,1)]`, so a response under 150 ms never flashes. The count line keeps its old text until the new data arrives. "Load more" is `aria-disabled` while placeholder data shows, so it can't fetch a page of the old view. No skeleton on filter changes: rows turning into grey blocks on every keystroke is worse than a short dim.
- Load more: rows above never dim. Only the button shows the busy state.
- The list `<section>` keeps `aria-busy` while any request is in flight.

#### Empty states

Decision order for the list area once data has arrived:

1. First page failed: page alert (B5).
2. Filter on and `totalCount` is 0: filter empty state (B3). This is the "no results" kind of empty state: it names the cause (the filter) and gives the one way out.
3. No filter, rows exist: the list.
4. No filter, no rows, nothing on any tab (unfiltered `tab=all&limit=1` returns `totalCount` 0): first-run `C-EMPTY-2`. This is the first-use state; its copy and its "Choose Job Sources" action are unchanged.
5. No filter, Ranked, no rows, postings exist: "Nothing eligible right now".
6. No filter, Skipped or All, no rows: `C-EMPTY-2` (unchanged r4 FE3-5 decision).

The waiting notice sits above whichever of 2 to 5 shows, on Ranked, whenever the count is above 0 (J7).

#### Transitions and motion

Decided with `emil-design-eng`'s frequency test. Filtering and paging happen tens of times a session, often from the keyboard, so motion stays minimal.

| What | Animates? | Why | Duration and easing |
|---|---|---|---|
| Dim on placeholder data | Yes, opacity only | State indication: the view is changing; prevents rows swapping with no cue | 150 ms, `cubic-bezier(0.25, 1, 0.5, 1)` (DESIGN.md ease-out), 150 ms delay |
| Button press (Load more, Role family, Clear filters) | Yes | Feedback that the press registered | Existing: scale 0.97, 75 ms in, 150 ms out |
| Family panel open and close (r2) | Yes | Existing `PopoverContent` animation (fade and zoom from 95%, origin-aware from the button, 100 ms); preventing a jarring appearance of a 400px panel | Existing, within DESIGN.md's 150 to 220 ms ceiling; no change |
| New rows after Load more | No | Keyboard-initiated and repeated; animation would slow scanning | n/a |
| Scroll to the first new row | No smooth scroll | `scrollIntoView({ block: "nearest" })`, default `behavior: "auto"` | n/a |
| Count line text change | No | Text swap is the signal | n/a |
| Error line appearing | No | Must be read at once | n/a |

`prefers-reduced-motion: reduce`: the dim switches instantly (`motion-reduce:transition-none`), the spinner is static (existing `ButtonSpinner`), the popover animation is off (existing CSS). (r2)

#### Real-time updates

Unchanged from r4: rows in "Checking" poll every 5 s. The paged query refetches its loaded pages in place. A poll never moves focus, never dims, never announces. If a poll changes `totalCount`, the count line updates silently.

#### URL behaviour

| Change | URL update | History |
|---|---|---|
| Tab | `tab` set, `families` and `keyword` kept | Push (as today) |
| Family checked or unchecked | `families` rewritten in Role Preference order, removed when empty | Replace |
| Keyword (debounce, Enter, clear button, Escape) | `keyword` trimmed, removed when empty | Replace |
| Clear filters (bar or empty state) | `families` and `keyword` removed | Replace |
| Invalid value on load | Value dropped, canonical order | Replace |

Parameter order: `tab`, `families`, `keyword`. Loaded pages and cursors never go in the URL. Nothing is written to local or session storage.

#### Family panel behaviour (r2)

| Aspect | Behaviour |
|---|---|
| Open | Click, tap, Enter or Space on the "Role family" button. Focus moves to the first checkbox ("Senior frontend"). `aria-expanded="true"` on the button |
| Toggle | Click or tap anywhere on a row, or Space on a focused checkbox. Applies at once: URL `families` rewritten (replace), list restarts from page 1, previous rows dim. The panel stays open and focus stays on the checkbox |
| "Show all role families" | Unchecks every family, closes the panel, focus returns to the button (as r1's built behaviour, which the review verified) |
| Close button | Closes the panel; focus returns to the button. Selections stay applied |
| Escape | From anywhere inside the panel: closes it and returns focus to the button. Escape is not passed on to the page |
| Outside click or tap | Closes the panel. Focus goes where the Candidate clicked (Base UI default); no focus is forced back, so a click into the search field lands in the field |
| Tab | Moves through the panel in DOM order: Close, nine checkboxes, "Show all" (when shown). (Focus starts on the first checkbox, so Shift+Tab from it reaches Close.) Tab from the last control closes the panel and moves focus to the next control after the button in page order ("Clear filters", or the first list control). Shift+Tab from Close closes it and returns focus to the button. No focus trap: the panel is non-modal |
| Arrow keys, typeahead | Not used. The checkboxes are a native-style group reached with Tab, which is the expected model for a `<fieldset>` of checkboxes. (r1's menu typeahead goes away with the menu semantics) |
| Reopen | Shows the current selection from the URL |
| URL changed from outside while open (Back, Forward) | The checkboxes reflect the new URL; the panel stays open |
| Placement | Below the button; flips above only when less than 240px fits below; never covers the sticky shell header; header and footer fixed, group scrolls (B2) |

#### Load more width (r2, fixes the review note "width jump while busy")

From 640px the button has a minimum width so the three labels (`postings.loadMore.idle`, `.busy` with spinner, `.retry`) share one width: `sm:min-w-32` (128px), which fits "Loading…" plus the 16px spinner and gap at 14px Geist with room for a slightly longer copywriter label. Below 640px the button is full width, so nothing changes. The label is centred inside the button.

#### Destructive confirmations

None. Clearing a filter loses nothing: the URL history keeps the previous view, and the action is one click to redo.

### Style decisions

**Per DESIGN.md.** No new colour, font, token, radius, icon set or primitive. Specifics used here:

- Count line and rank hint: Secondary role (Geist 13px / 1.45, muted), tabular figures. Error line: 13px in `--destructive-text`.
- Cobalt appears only as the focus ring in this slice; the filter bar has no filled button.
- (r2) Radius: 10px controls; the family panel uses the existing `PopoverContent` (12px panel radius per DESIGN.md rule 7, hairline ring, soft offset shadow per rule 6). Panel title uses the Section title role (Geist 15px / 1.4, 600); legend uses the meta-label role (12.5px muted). Dividers are the existing `Separator` hairline.
- Icons (Lucide, 16px, `aria-hidden="true"`): `Search`, `X` (search clear and, r2, panel close), `ChevronDown`, `SearchX`, `CircleAlert`, `Clock` (existing).
- Spacing (existing `gap-4` steps): tabs, 16px, filter bar, 16px, notice (if any), 16px, count line, 4px, rank hint (if any), 12px, list, 16px, error line (if any), 8px, Load more.

### Worst-case data

Values come from the contract limits (`keyword` 100, `limit` 25 to 100, nine families) and realistic titles from the starter Job Sources.

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Title search | 100 characters, for example a pasted full title "Senior Staff Frontend Platform Engineer, Developer Experience and Design Systems (Remote, EMEA)" (95) | Placeholder shows; clear button hidden | n/a | n/a | Single line, scrolls horizontally inside the input; never grows the bar. `maxLength` 100 stops the 101st character (WEB-10). Clear button stays reachable because it is an addon outside the text box |
| Role family button | Label fixed at 2 words | No badge, no hidden suffix | 9 checked: badge "9" | n/a | Badge `white-space: nowrap`, `shrink-0`; the button sizes to content, so 1 or 9 changes width by one digit only |
| Family panel (r2) | Longest label "Hands-on technical lead" (23 characters); title fixed at 2 words | n/a | 9 rows, fixed; 9 checked | n/a | Panel `w-72`, `max-w-[calc(100vw-32px)]`; labels wrap beside the checkbox (checkbox `shrink-0`, top-aligned) rather than clip at 320px. Short viewport (375×667 with the keyboard closed, or landscape phone at 375px tall): header and "Show all" stay fixed, only the group scrolls, so Close is always reachable |
| Clear filters button | Fixed text | Hidden with no filter | n/a | n/a | Shares row 2 with "Role family" at 375px; about 230px of 343px |
| Count line | "Showing 1,000 of 12,345 matching postings" (42 characters) | Hidden when `totalCount` is 0 | 5-digit totals with grouping | n/a | Wraps freely on narrow screens; never truncated (numbers are compared) |
| Rank hint | Fixed 14-word sentence | Hidden unless Ranked plus filter | n/a | n/a | Wraps to two lines at 375px; no truncation |
| Posting row title | 95-character title above, or a title with no spaces such as a long URL slug | Untitled posting shows the existing `postingName` fallback | n/a | No role family: list cell blank (lg); detail page omits the row (existing) | `[overflow-wrap:anywhere]` on the title link (existing); the row shows at most 3 lines in the card list: title, attribution, status block (existing r4 layout) |
| Rank cell | 4-digit rank, for example 1204 | Blank when `rank` is null (All tab) | 4-digit rank | `rank` null | Tabular figures; `w-12` column fits 4 digits at 14px. Gaps (1, 4, 9) are expected under a filter |
| Loaded list | n/a | 0 rows: an empty state replaces the list | 1,000+ loaded rows after 40 presses | n/a | No virtualization in this slice: each press adds 25 rows, so 1,000 rows means the Candidate chose to load them. Recorded as a watch item under Open design questions (Q3) |
| Load more (r2) | Fixed labels; "Loading…" with spinner | Removed on last page | n/a | n/a | Button keeps one width across its three labels: full width below 640px, `sm:min-w-32` from 640px (fixes the 91px to 105px jump the review measured) |
| Load-more error line | 11-word sentence | Hidden | n/a | n/a | Wraps at 375px; icon `shrink-0`, top-aligned with the first line |
| Waiting notice | Count up to 3 digits | Hidden when 0 | "120 saved link(s)…" | n/a | Existing alert wraps |
| Filter empty state | Fixed text | n/a | n/a | n/a | `QuietEmpty` stacks below 640px |
| Pluralization | n/a | n/a | n/a | n/a | Separate `…One` slots for `{n}` = 1 and `{k}` = 1; "1 posting", "1 matching posting", "1 more posting loaded" |

### Accessibility requirements

WCAG 2.2 AA, per `DESIGN.md`.

- **Landmark**: the filter bar is `role="search"` (or a `<search>` element) named `postings.filterBar.landmark`. The list `<section>` keeps its tab-name label and `aria-busy` while fetching.
- **Live regions**: remove `aria-live` from the list `<section>`; it would read 25 appended rows aloud. One visually hidden `<p role="status">` per page carries code-set messages:
  - after a tab, family, keyword or clear change settles: `postings.announce.viewSettled`, or `postings.announce.filterEmpty`;
  - after Load more: `postings.announce.loadedMore*`, `loadedAll*`, `nothingNew`, `loadFailed`, or `restarted`;
  - nothing on first load or on polls.
  Clear the region before setting a repeated message so the same string is read again.
- **Keyboard path** (r2): Add a job link, tabs (arrow keys, existing), search field, clear-search button (when shown), "Role family" (when its panel is open: Close, the nine checkboxes, "Show all role families" when shown, then on to the next item here), "Clear filters" (when shown), table scroll region (md and up, existing), list title links, "Load more".
- **Search field**: Escape clears when non-empty and is not captured when empty. Enter commits without submitting a form. The clear button is a real `<button>`; after it runs, focus returns to the input.
- **Family panel** (r2): the button has `aria-haspopup="dialog"` and `aria-expanded`, and its accessible name stays "Role family" or "Role family {count} selected" (WEB-04). The popup is a non-modal `role="dialog"` whose accessible name comes from its visible title `postings.familyMenu.title` (`aria-labelledby`, Base UI `Popover.Title`). Opening moves focus to the first checkbox. The group is a `<fieldset>` with a visible `<legend>` (`postings.familyMenu.groupLabel`), so each checkbox is announced with the group name. Each checkbox's name is its `postings.family.*` label (the `<label>` wraps the control). Space toggles; the state is `aria-checked` (Base UI `Checkbox`). The close button is a real `<button>` named `postings.familyMenu.close`. Escape and Close return focus to the button; Tab out of the last control closes the panel and continues in page order; outside click leaves focus where the Candidate clicked. No focus trap. Toggling never moves focus. The status region still announces the settled count after each toggle (WEB-42).
- **Label in name (2.5.3)**: the trigger's accessible name starts with its visible text: "Role family", then "{count} selected".
- **Focus after Load more**: the first new row's title link in whichever list is visible (table from 768px, cards below). On the last page the button disappears after focus has moved. On failure focus stays on the same button. After a 400 restart, focus goes to the first row's title link. When a page added nothing, focus stays on the button.
- **Focus after Clear filters** (either control): the search field.
- **Focus on tab or filter change**: stays on the control the Candidate used.
- **Busy button**: `aria-disabled="true"` and `aria-busy="true"`, never `disabled`, so focus is not dropped. Presses are ignored while busy.
- **Contrast**: count line and hint use the existing muted foreground, AA on the page background. The error line uses `--destructive-text` (5.3:1 or more per DESIGN.md). The 60% dim is a transient busy state no longer than one request.
- **Target size** (r2): 44px on coarse pointers for search, "Role family", "Load more", each checkbox row (`pointer-coarse:min-h-11`, whole row clickable) and "Show all role families"; 40px for the panel's Close button (`size="icon-sm"` growing to `pointer-coarse:size-10`), the clear-search button and "Clear filters". On fine pointers checkbox rows are 32px and Close 28px, all above 2.5.8's 24px minimum.
- **No duplicate controls**: never two "Clear filters" at once.
- **Zoom**: at 200% zoom on a 1280px window the layout behaves as the 640px band: bar wraps, nothing clips.

### Responsive behavior

The approved shell breakpoints stay: card list below 768px, table from 768px, role family column from 1024px.

| Width | Filter bar | Count and hint | List | Load more |
|---|---|---|---|---|
| Below 640px (360px and 375px references) | Search full width on row 1; "Role family" and "Clear filters" on row 2, `gap-2` | Own lines, wrap freely | Card list | Full width |
| 640 to 767px | One row, wraps if needed; search 256px | Own lines | Card list | Auto width, left-aligned |
| 768 to 1023px | One row; search 256px | Own lines | Table without role family column (r4) | Auto width, left-aligned |
| 1024px and up (1280px reference) | One row; search 288px | Own lines | Table with role family column | Auto width, left-aligned |

No horizontal page scroll at 360px, 375px or 1280px (WEB-40). (r2) The family panel is at most `100vw - 32px` wide and opens below its button at every width; below 640px it starts at the button's left edge, which is the content edge, so it never needs to shift sideways. The table keeps its existing horizontal-scroll region from 768px.

### Open design questions

1. **Q1. Resolved (r2).** Candidate decision D13 (12:15Z): menus are not exempt. The family control is now a Popover with title, Close and divider (B2). The r1 text follows for the record. **Was:** The designer instruction asks every overlay, including popovers, for a visible title of 6 words or fewer on the same line as a close control, with a divider below. The family menu is a `DropdownMenu` per DESIGN.md and r4: it has a group label, no close control and no divider, and closes on Escape, Tab, or outside click. This spec keeps the menu as built, because a menu with a close button breaks the menu keyboard model and the existing component. Product owner: confirm menus are exempt from the overlay header rule. If not, the alternative is a `Popover` with title "Role family", close button and divider, holding a checkbox group; that changes semantics and needs a Gherkin revision for WEB-02.
2. **Q2. Placeholder wording (copywriter).** `postings.search.placeholder` ("Search titles") nearly repeats the hidden label. An example value ("e.g. React") would add information instead. Not quoted by Gherkin; the copywriter decides.
3. **Q3. Very long loaded lists (non-blocking, watch item).** Each "Load more" adds 25 rows with no virtualization. 1,000+ rows means 40 presses, so it is unlikely; if usage shows deep loading, virtualize the table in a later slice. No layout change now.
4. **Q4. Filter empty text length (copywriter, carried from the first addendum).** `postings.filterEmpty.text` is quoted by WEB-31, so it stays exact. A shorter line ("Clear filters to see every posting on this tab.") would need a Gherkin revision.
5. **Q5. Stale-cursor restart message.** `postings.announce.restarted` is a new slot for screen readers when "Try again" restarts from page 1 after a 400. Gherkin WEB-27 checks the request only, not an announcement. No visible text is added. Frontend may implement it without a Gherkin change; if QA wants it asserted, add a step to WEB-27.

6. **Q6 (r2). Pre-existing issues outside this slice (review notes, for a later r4 revision; not fixed here):**
   - `LoadErrorAlert` action overflows its panel by about 1px on coarse pointers (`shared/ui/alert.tsx`, used on every page). Suggested fix: vertically centre `AlertAction` or give alerts with an action `pointer-coarse:min-h-14`.
   - The waiting notice uses `role="alert"`, so a calm, persistent fact is announced assertively on every load. Suggested: `role="status"` or no live role. Also its "link(s)" pseudo-plural (copy deck note).
   - The first-run empty state shows two filled buttons ("Check link" and "Choose Job Sources"), against DESIGN.md rule 1. Suggested: make "Choose Job Sources" outline in r4.
7. **Q7 (r2). Shared title-and-close header.** `PopoverHeader` has no close slot, so the family panel composes the close button itself. A shared overlay header with an optional close control would keep every future popover consistent. That is a `shared/ui` change outside this slice.

No layout change is proposed. The approved shell, page template, tabs, table and card list are unchanged.

### TL;DR for downstream agents

- (r2) One screen changes: Job Postings. Under the tabs, a filter bar (title search, "Role family" button with a count badge that opens a family panel, "Clear filters" while a filter is on), then a count line, a rank-gap hint on filtered Ranked, the existing list with global ranks, and an outline "Load more". Wireframes at 375px and 1280px in B1 to B5; no layout change to the approved shell.
- Load more appends 25 rows, moves focus to the first new row, and announces through one `role="status"` region; on failure the rows stay, an inline error line appears and the button becomes "Try again" (a 400 restarts from page 1). Filter and tab changes dim the old rows to 60% after 150 ms; no skeleton, no toast.
- A filter that matches nothing shows "No postings match these filters" with "Clear filters", ahead of first-run and "Nothing eligible right now". The waiting notice ignores the filter. Tab changes push history and keep the filter; filter changes replace history; invalid URL values are dropped silently.
- (r2) The family panel is a non-modal Popover: header "Role family" with Close on one line, a divider, then the "Show these role families" checkbox group (nine families), and "Show all role families" when any is checked. Checks apply at once; focus opens on the first checkbox; Escape and Close return focus to the button. It opens below the button, never over the shell header, with only the list scrolling. Load more keeps one width while busy.
- (r2) 56 copy slots (44 new, 12 existing) keyed `screen.element.state`; new: `postings.familyMenu.title`, `postings.familyMenu.close`. Every Gherkin-quoted string is unchanged and marked Exact; the old C-FILTER/C-PAGE/C-EMPTY-9/C-FAMILY IDs map one-to-one in the mapping table. The copywriter owns the placeholder, "Show all role families" and the new restart announcement.
- (r2) Gherkin must change: WEB-01, WEB-02, WEB-04, WEB-11, WEB-18, WEB-40, WEB-41, WEB-42 wording ("menu" to "panel"/"checkbox"), plus one new keyboard scenario (see "Required Gherkin changes"). No API change.
- Open questions: Q1 resolved (D13); placeholder wording (Q2), virtualization watch item (Q3), shorter empty text needs Gherkin (Q4), restart announcement not asserted (Q5). None blocks.

### Required Gherkin changes (r2)

Owner: gherkin writer. Only `postings-page-filter.feature` changes; PF, RF and PRE files are untouched. Scenario IDs below are positional (WEB-nn as in the SUMMARY). Append the new scenario at the end of the file, after WEB-45, so no existing ID shifts; then add it to the SUMMARY row for 8W.14. No quoted string other than the ones below changes, and no step outside these lines changes.

| Scenario | Line | Current step | Proposed step |
|---|---|---|---|
| WEB-01 | 27 | `And it holds the title search field "Search job titles" and the "Role family" menu button` | `And it holds the title search field "Search job titles" and the "Role family" button` |
| WEB-02 (title) | 36 | `Scenario: The family multi-select lists every family label in Role Preference order` | unchanged |
| WEB-02 | 39 | `When the Candidate opens the "Role family" menu on "/postings"` | `When the Candidate opens the "Role family" panel on "/postings"` |
| WEB-02 | 40 | `Then the menu group "Show these role families" lists these checkbox items, in this order:` | `Then the panel shows the title "Role family" and a "Close" button in its header, above a divider` / `And the panel's group "Show these role families" lists these checkboxes, in this order:` (table unchanged) |
| WEB-04 | 73 | `When the Candidate checks "Backend" and "Mobile" in the "Role family" menu` | `When the Candidate checks "Backend" and "Mobile" in the "Role family" panel` |
| WEB-04 | 76 | `And the menu button's accessible name is "Role family 2 selected"` | `And the "Role family" button's accessible name is "Role family 2 selected"` |
| WEB-04 | new step after 76 | n/a | `And the "Role family" panel is still open` |
| WEB-11 | 150 | `And "Backend" and "Mobile" are checked in the "Role family" menu` | `And "Backend" and "Mobile" are checked in the "Role family" panel` |
| WEB-18 | 231 | `\| checks "Backend" in the "Role family" menu \|` | `\| checks "Backend" in the "Role family" panel \|` |
| WEB-40 | 458 | `And the "Role family" menu button, the title search, …` | `And the "Role family" button, the title search, …` (rest unchanged) |
| WEB-41 | 472 | `… the menu button "Role family", each menu item by its family label, and the buttons "Load more" and "Clear filters"` | `… the "Role family" button "Role family", the panel by its title "Role family", its close button "Close", each checkbox by its family label, and the buttons "Load more" and "Clear filters"` |
| WEB-42 | 479 | `When the Candidate checks "Backend" in the "Role family" menu` | `When the Candidate checks "Backend" in the "Role family" panel` |

Proposed new scenario (WEB-46, append after WEB-45):

```gherkin
  @happy @ac-8W.14
  Scenario: The Role family panel has a title and Close, and Escape or Close return focus to its button
    Given the Candidate is signed in to the dashboard with their Google account
    And 3 Job Postings exist
    And the Candidate is on "/postings?tab=ranked"
    When the Candidate opens the "Role family" panel with the keyboard
    Then the panel is a dialog named "Role family" with a "Close" button in its header and a divider below it
    And focus is on the "Senior frontend" checkbox
    When the Candidate presses Space
    Then "Senior frontend" is checked, the URL is "/postings?tab=ranked&families=senior_frontend" and the panel stays open
    When the Candidate presses Escape
    Then the panel is closed and focus is on the "Role family" button
    When the Candidate opens the "Role family" panel again and selects "Close"
    Then the panel is closed, focus is on the "Role family" button, and "Senior frontend" is still checked
```

Optional, for Q5: add to WEB-27 `And the status region announces that the list started again from the top` only if QA wants the restart announcement asserted.

### API change (r2)

None. The panel sends the same `families` parameter as the r1 menu; the contract, Backend code and API tests are unaffected. The change is web-only: `features/filter-postings/ui/filter-bar.tsx` (FamilyMenu becomes a Popover panel), `pages/postings/ui/postings-page.tsx` (Load more `sm:min-w-32`), the copy deck (two new slots) and the WEB tests named above.

### Blockers

None.
