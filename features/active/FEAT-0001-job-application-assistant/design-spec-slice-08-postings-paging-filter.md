# EPIC-0001 slice 8 design addendum: Job Postings paging and Posting filter

Addendum to `design-spec.r4.md`. It changes only the Job Postings page (`/postings`) and the role family labels. Everything else in r4 stays as it is. Visual decisions follow `DESIGN.md`, which supersedes r4 for type, colour, spacing and elevation. No new colour, font, token or radius.

Inputs: `prd-slice-08-postings-paging-filter.md` (sha256 `b0b6918da857fc7c8b8e25ab268a136eebe4f4cfe77769fad59694f919da85df`), `.runs/slice-08/scope.md`, the built page `apps/web/src/pages/postings/ui/postings-page.tsx`, `components/posting-list`, `entities/job-posting` and `shared/ui`.

Copy IDs added here: `C-FILTER-1` to `C-FILTER-10`, `C-PAGE-1` to `C-PAGE-11`, `C-EMPTY-9`, `C-FAMILY-1`. Field names (`families`, `keyword`, `nextCursor`, `totalCount`) follow the PRD's proposed names; if Backend renames them in `api-contract.md`, the contract wins and this spec's behaviour stays.

### UX flows

#### F4-8a. Narrow a tab by role family

Prerequisite: signed in (as today). Works on all three tabs.

1. The Candidate opens `/postings`. Below the tabs sits the filter bar: title search, then the "Role family" button.
2. They select "Role family". A menu opens with nine checkbox items in the `C-FAMILY-1` order.
3. They check "Backend" and "Mobile". Each check applies at once: the URL becomes `/postings?tab=ranked&families=backend,mobile` (history entry replaced, not pushed), the list restarts from the first page, and the menu stays open.
4. While the new first page loads, the previous rows stay on screen at 60% opacity. When it arrives, the rows swap, the count line reads `C-PAGE-3` or `C-PAGE-4`, and the status region announces the same string.
5. The button now shows "Role family" with a count badge "2". "Clear filters" appears at the end of the filter bar.
6. Escape, Tab or a click outside closes the menu. Escape returns focus to the "Role family" button.

Failure path: the request fails (network, 5xx). The list area shows `LoadErrorAlert` (`C-ERR-1`, "Try again") as today. The filter bar stays usable and keeps the selection, so the Candidate can retry or change the filter.

#### F4-8b. Search by title

1. The Candidate types "react" into the search field.
2. 300 ms after the last keystroke, the URL gains `keyword=react` (replaced, not pushed) and the list restarts from page 1, previous rows dimmed as in F4-8a step 4.
3. Enter commits at once, skipping the wait. It never submits a form or reloads the page.
4. The clear button (`C-FILTER-3`) appears inside the field once it holds any text. Selecting it, or pressing Escape while the field holds text, empties the field and removes `keyword` from the URL at once. Focus stays in the field.
5. The URL holds the trimmed value. A field holding only spaces removes `keyword`. The field shows exactly what the Candidate typed, untrimmed, until the URL changes from outside (back, forward, a pasted link), which rewrites the field.

Failure path: as F4-8a.

#### F4-8c. Load more

1. The first page shows up to 25 rows. When `nextCursor` is not null, "Load more" (`C-PAGE-5`) sits below the list.
2. The Candidate selects it. The button keeps its width, shows the spinner, reads "Loading…" (`C-PAGE-6`) and sets `aria-busy="true"` and `aria-disabled="true"`. A second press does nothing.
3. The next page appends below the loaded rows. Rows whose id is already shown are dropped (8W.9).
4. Focus moves to the title link of the first new row, which scrolls into view with `block: "nearest"`. The status region announces `C-PAGE-9`, or `C-PAGE-10` on the last page. The count line updates.
5. On the last page (`nextCursor` null) the button is removed. Focus is already on the first new row, so it is never lost.

Failure path:
1. The page request fails. The loaded rows stay exactly as they were. An inline error line `C-PAGE-7` appears directly above the button, and the button label becomes "Try again" (`C-PAGE-8`). It is the same button element, so focus stays on it.
2. The status region announces `C-PAGE-7`.
3. "Try again" requests the same cursor. On success the error line goes and the flow continues at step 3.
4. If the server says the cursor is invalid (400), the client treats it like any other failure. "Try again" then restarts the view from page 1 instead of resending the cursor, because a stale cursor will keep failing. Focus moves to the first row's title link.

Edge: every row on the new page was already shown (`k` = 0 after dedupe) and `nextCursor` is still not null. No rows are added, focus stays on "Load more", and the status region announces `C-PAGE-11`.

#### F4-8d. Filter matches nothing

1. With a family or keyword set, `totalCount` is 0.
2. The list area shows `C-EMPTY-9`: title, text and the "Clear filters" action. This replaces `C-EMPTY-2` and the "Nothing eligible right now" state (D8-17). No count line, no "Load more".
3. "Clear filters" removes `families` and `keyword` from the URL, keeps `tab`, empties the search field, unchecks every family and moves focus to the search field.
4. The page then shows whichever state applies to the unfiltered tab: rows, `C-EMPTY-2`, or "Nothing eligible right now".

#### F4-8e. Change tab with a filter on

1. The Candidate selects "Skipped and excluded". The URL keeps `families` and `keyword` and changes `tab` (history entry pushed, as today).
2. The list restarts from page 1 for the new tab and the same filter, previous rows dimmed until it arrives.

#### F4-8f. Open a shared link or refresh

1. `/postings?tab=all&families=backend&keyword=go` opens the All tab filtered to Backend titles containing "go", first page only.
2. An invalid value (unknown family key, wrong case, keyword over 100 characters after trimming) is dropped without an error. The page rewrites the URL without it (replace) and shows the view for what remains. Example: `families=backend,frontend` becomes `families=backend`.
3. `/postings` with no parameters shows Ranked with no filter, as today.

### Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| Job Postings (`/postings`), revised | Ranked list, paste, now narrowed and paged | Add a job link; tabs; **filter bar**; `C-LINK-11` notice (Ranked); **count line**; **rank hint** (Ranked, filter on); posting list; **Load more**; status region | Order top to bottom exactly as listed. Every r4 element keeps its behaviour |
| Filter bar (new, composed) | Narrow the current tab | `<search>` element (or `role="search"`) named `C-FILTER-10`; title search; "Role family" menu button; "Clear filters" (only while a filter is on) | Composed from existing `InputGroup`, `DropdownMenu`, `Button`, `Badge`. Proposed FSD home: `features/filter-postings` (UI and URL parsing). The page composes it with the list (8W.15) |
| Title search | Keyword filter | `InputGroup`: `Search` icon addon (inline-start), `InputGroupInput type="search"`, clear `InputGroupButton` with `X` icon (inline-end, only when non-empty) | Visually hidden `<label>` `C-FILTER-1`; placeholder `C-FILTER-2`; `maxLength={100}`; `autoComplete="off"`; `enterKeyHint="search"`. Hide the native WebKit cancel button so only one clear control exists |
| Role family menu | Family filter | `DropdownMenuTrigger` rendered as `Button variant="outline"`: text `C-FILTER-4`, count `Badge variant="secondary"` when 1 or more selected, `ChevronDown` icon; `DropdownMenuContent` with `DropdownMenuLabel` `C-FILTER-6`, nine `DropdownMenuCheckboxItem`s, then a separator and `DropdownMenuItem` `C-FILTER-7` when 1 or more selected | Menu stays open on check (see Interaction patterns). Align start, `min-w-56` |
| Clear filters | Remove family and keyword | `Button variant="ghost" size="sm"`, text `C-FILTER-8` | Hidden when no filter is on. Not shown while `C-EMPTY-9` is on screen (the empty state carries the same action), so the page never has two "Clear filters" controls |
| Count line (new) | Say how many postings the view has | One line of 13px secondary text, tabular figures: `C-PAGE-1` to `C-PAGE-4` | Hidden when `totalCount` is 0. On first load (no data yet) a `SkeletonText` of width `w-40` takes its place |
| Rank hint (new) | Explain rank gaps | One line of 13px secondary text, `C-FILTER-9`, directly under the count line | Only on Ranked, only while a filter is on and at least one row shows |
| Posting list, revised | Rows | Unchanged layout. Role family cell uses `C-FAMILY-1` labels. Rank cell shows the global `rank` with gaps | Column visibility unchanged: the role family column shows from lg; the md table and the card list below 768px don't show it, as in r4 |
| Load more (new) | Fetch the next page | `Button variant="outline"`; `ButtonSpinner` while loading; error line above it | Full width below 640px (`w-full sm:w-auto`), left-aligned from 640px (ledger alignment). Removed on the last page |
| Load-more error line (new) | Page fetch failed | `CircleAlert` 16px in `--destructive-text`, text `C-PAGE-7` in 13px `text-destructive-text` | Linked to the button with `aria-describedby` |
| Status region (new) | Screen-reader announcements | Visually hidden `<p role="status">` (polite) | One per page. Replaces `aria-live` on the list `<section>` (see Accessibility) |
| `C-EMPTY-9` filter-empty state (new) | Filter matched nothing | `QuietEmpty`, icon `SearchX`, title, text, action `Button variant="outline"` `C-EMPTY-9` action | `titleAs="h2"` as the other Job Postings empty states |
| `C-EMPTY-2`, "Nothing eligible right now" | Unfiltered empty states | Unchanged | First-run decision changes source, see Interaction patterns |

New primitives: none. Every control is an existing `shared/ui` component or a direct composition of them. `shared/ui` has no `combobox`, and none is needed: nine fixed options need no type-to-filter, and `DropdownMenuCheckboxItem` already gives `menuitemcheckbox` semantics and typeahead.

### Interaction patterns

#### Layout of the filter bar

- From 1024px (lg): one row, `flex items-center gap-2`. Search `w-72` (288px), then "Role family", then "Clear filters". Nothing is right-aligned; the row reads left to right like the tabs above it.
- 640 to 1023px: same row; it wraps if needed (`flex-wrap`). Search `w-64`.
- Below 640px (360px reference): search full width on its own row; "Role family" and "Clear filters" on the second row, `gap-2`. At 360px the content box is 328px; the second row needs about 230px.
- Spacing: tabs, 16px, filter bar, 16px, notice (if any), 16px, count line, 4px, rank hint (if any), 12px, list, 16px, Load more. These are the page's existing `gap-4` steps; the count line and rank hint form one caption block.
- Heights: search group and buttons are 32px on a fine pointer. On a coarse pointer they grow to 44px: add `pointer-coarse:h-11` to the `InputGroup` (the inner `Input` already has it); `Button size="default"` already grows to 40px; use `size="lg"` (44px coarse) for "Role family" and "Load more". The clear-search button is `size="icon-sm"` (28px fine, 40px coarse). Menu items get `pointer-coarse:min-h-11`.

#### Selected families

The trigger always reads "Role family". With one or more checked it adds a count badge (`Badge variant="secondary"`, tabular figures) followed by the visually hidden suffix `C-FILTER-5`. No chips: the menu shows the checked set, and chips would add a third row at 360px. The trigger width only changes by the badge, so the bar doesn't jump.

#### Loading

- First visit, no data: the filter bar renders at once from the URL; the count line is a skeleton and the list is `PostingsListSkeleton`, as today.
- Tab or filter change: keep the previous rows (the existing `placeholderData: (previous) => previous` pattern, carried over to the paged query). While the shown data is placeholder data, the list wrapper gets `opacity-60` with `transition-opacity duration-150 delay-150 ease-[cubic-bezier(0.25,1,0.5,1)]`, so a fast response never flashes. The count line keeps its old text until the new data arrives. "Load more" is `aria-disabled` while placeholder data shows, so it can't fetch a page of the old view. No skeleton on filter changes: rows jumping to grey blocks on every keystroke would be worse than a short dim.
- Load more: rows above never dim. Only the button shows the busy state.
- Polling (rows in "Checking", every 5 s, as today) refreshes data in place. It never moves focus, never dims, and never announces.

#### Empty states and the waiting notice

Decision order for the list area once data has arrived:

1. Request failed: `C-ERR-1` alert (as today).
2. A filter is on and `totalCount` is 0: `C-EMPTY-9`.
3. No filter, rows exist: the list.
4. No filter, no rows, and nothing exists on any tab: `C-EMPTY-2`. The "anything at all" check reads `totalCount` of an unfiltered All-tab request with `limit=1`, instead of the current full All-tab list.
5. No filter, Ranked tab, no rows, but postings exist: "Nothing eligible right now".
6. No filter, Skipped or All tab, no rows: `C-EMPTY-2` (unchanged FE3-5 decision).

The `C-LINK-11` waiting notice shows on Ranked whenever `waitingToBeCheckedCount` > 0, whatever the filter, including above `C-EMPTY-9` (8W.13). Its "See them" link stays `/postings?tab=all` with no filter: waiting postings have no role family, so a family filter would hide the very rows the link promises.

#### Rank column

Ranked shows each row's global `rank`. Under a filter the numbers have gaps (1, 4, 9); they are never renumbered. `C-FILTER-9` explains this under the count line. Across loaded pages numbers can repeat or skip when the ranking changed between loads (8P.8); the client shows what the server sent and adds no hint for that case.

#### URL behaviour

| Change | URL update | History |
|---|---|---|
| Tab | `tab` set, `families` and `keyword` kept | Push (as today) |
| Family checked or unchecked | `families` rewritten in `C-FAMILY-1` order, removed when empty | Replace |
| Keyword (debounced, Enter, clear, Escape) | `keyword` trimmed, removed when empty | Replace |
| Clear filters (bar or `C-EMPTY-9`) | `families` and `keyword` removed | Replace |
| Invalid value on load | Value dropped | Replace |

Loaded pages and cursors never go in the URL. Parameter order is `tab`, `families`, `keyword`. The current tab handler (`setParams({ tab })`) drops other parameters and must be changed to keep them.

#### Errors

- First page fails: `C-ERR-1` alert in place of the list, filter bar still usable (as today).
- A later page fails: inline `C-PAGE-7` above the button, rows kept (F4-8c). Never a toast: the Candidate is looking at the button.

#### Motion

- Dim on placeholder data: opacity, 150 ms, ease-out, 150 ms delay.
- Button press feedback: existing (scale 0.97).
- Menu open and close: existing `DropdownMenu` animation.
- New rows appear without animation. No scroll animation: `scrollIntoView({ block: "nearest" })` with the default `behavior: "auto"`.
- `prefers-reduced-motion: reduce`: the dim switches instantly (`motion-reduce:transition-none`), the spinner is static (existing `ButtonSpinner` behaviour), the menu animation is off (existing CSS).

#### Real-time updates

Unchanged from r4: rows in "Checking" poll every 5 s. The paged query refetches its loaded pages in place. If a poll changes `totalCount`, the count line updates silently.

### Copy catalogue additions

Numbers use `toLocaleString("en-US")` grouping ("1,204"). `{n}` is `totalCount`. `{loaded}` is the number of rows on screen after dedupe. `{k}` is the number of rows a page added after dedupe. A filter is "on" when `families` or `keyword` is set.

| ID | Where | String |
|---|---|---|
| C-FILTER-1 | Search field label (visually hidden) | "Search job titles" |
| C-FILTER-2 | Search field placeholder | "Search titles" |
| C-FILTER-3 | Clear-search button accessible name (icon only) | "Clear title search" |
| C-FILTER-4 | Family menu button text | "Role family" |
| C-FILTER-5 | Visually hidden suffix after the count badge | " selected" (accessible name reads "Role family 2 selected") |
| C-FILTER-6 | Menu group label | "Show these role families" |
| C-FILTER-7 | Menu item, shown when 1 or more checked | "Show all role families" |
| C-FILTER-8 | Filter bar button | "Clear filters" |
| C-FILTER-9 | Rank hint, Ranked tab, filter on | "Ranks are positions in the full Ranked list, so they can skip numbers here." |
| C-FILTER-10 | Filter bar landmark name | "Filter Job Postings" |
| C-PAGE-1 | Count, no filter, last page loaded | "{n} postings". Singular: "1 posting" |
| C-PAGE-2 | Count, no filter, more to load | "Showing {loaded} of {n} postings" |
| C-PAGE-3 | Count, filter on, last page loaded | "{n} matching postings". Singular: "1 matching posting" |
| C-PAGE-4 | Count, filter on, more to load | "Showing {loaded} of {n} matching postings" |
| C-PAGE-5 | Load more button | "Load more" |
| C-PAGE-6 | Load more, busy | "Loading…" |
| C-PAGE-7 | Load more failed (inline and announced) | "Couldn't load more postings. The ones above are still here." |
| C-PAGE-8 | Load more button after a failure | "Try again" |
| C-PAGE-9 | Announcement, page loaded, more remain | "{k} more postings loaded. Showing {loaded} of {n}." Singular: "1 more posting loaded. Showing {loaded} of {n}." |
| C-PAGE-10 | Announcement, last page loaded | "{k} more postings loaded. All {n} are shown." Singular: "1 more posting loaded. All {n} are shown." |
| C-PAGE-11 | Announcement, page added nothing new | "No new postings on that page. Load more to keep going." |
| C-EMPTY-9 | Filter on, nothing matches | Title "No postings match these filters" Text "Try fewer words in the title search or more role families." Action "Clear filters" |
| C-FAMILY-1 | Role family labels: filter menu (in this order), list column, detail page | `senior_frontend` "Senior frontend"; `technical_lead` "Hands-on technical lead"; `fullstack` "Fullstack"; `product_engineering` "Product engineering"; `backend` "Backend"; `mobile` "Mobile"; `devops_platform` "DevOps and platform"; `people_management` "People management"; `other` "Other" |

Use "1 posting" forms when the number is exactly 1. `C-PAGE-1` and `C-PAGE-3` show when `nextCursor` is null, `C-PAGE-2` and `C-PAGE-4` when it isn't; don't compare `{loaded}` with `{n}`, since data can change between loads. `C-FAMILY-1` closes the r4 gap OPEN[designer] FE3-2 for `people_management` and `other`.

### Style decisions

No new decisions. Everything follows `DESIGN.md`:

- Type: Geist. Count line and rank hint use the Secondary role (13px / 1.45, muted, tabular figures). Load-more error line is 13px in `--destructive-text`. Badge is the existing 12px badge.
- Colour: existing tokens only. Cobalt appears only as focus ring here; the filter bar has no filled button (the page's one primary action stays "Check link").
- Spacing: 4px base; the steps are listed under "Layout of the filter bar".
- Radius: 10px controls (existing `InputGroup`, `Button`), menu content as the existing `DropdownMenuContent` with its soft offset shadow.
- Icons: Lucide. `Search`, `X`, `ChevronDown`, `SearchX`, `CircleAlert`. 16px, `aria-hidden="true"`.
- Components: existing `shared/ui` only (`input-group`, `dropdown-menu`, `button`, `button-spinner`, `badge`, `section` `QuietEmpty`, `skeleton`, `alert` via `LoadErrorAlert`).

### Accessibility requirements

WCAG 2.2 AA, per `DESIGN.md`.

- Landmark: the filter bar is a `<search>` element (or `<div role="search">`) named `C-FILTER-10`. The list `<section>` keeps its tab-name label and `aria-busy` while fetching.
- Live regions: remove `aria-live="polite"` from the list `<section>`. Today it would read 25 appended rows aloud on every "Load more". Instead, one visually hidden `<p role="status">` per page gets a message set by code:
  - after a tab or filter change settles: the new count line (`C-PAGE-1` to `C-PAGE-4`), or `C-EMPTY-9`'s title when nothing matches;
  - after "Load more": `C-PAGE-9`, `C-PAGE-10`, `C-PAGE-11` or `C-PAGE-7`;
  - nothing on polls or on first page load.
  Clear the region before setting a repeated message so the same string is announced again.
- Keyboard path: Add a job link, tabs (arrow keys, existing), search field, clear-search button (when shown), "Role family", "Clear filters" (when shown), list (first title link onward), "Load more".
- Search field: Escape clears when non-empty and is left alone when empty (no `preventDefault`), so it never traps Escape. Enter commits. The clear button is a real `<button>` named `C-FILTER-3`; after it runs, focus returns to the input.
- Family menu: trigger has `aria-haspopup="menu"` and `aria-expanded` (Base UI default). Arrow keys move, Home and End jump, typing a letter jumps to the matching label, Space or Enter toggles `aria-checked` and keeps the menu open, Escape closes and returns focus to the trigger, Tab closes and moves on. Each item's name is its `C-FAMILY-1` label; the check mark is decorative.
- Trigger name contains its visible text ("Role family", then the count), meeting 2.5.3 Label in Name.
- Focus after "Load more": the first new row's title link, in whichever list is visible (the table from 768px, the card list below). After the last page the button disappears, so focus has already moved. On failure, focus stays on the same button.
- Focus after "Clear filters" (either control): the search field.
- Focus on tab or filter change: unchanged; it stays on the control the Candidate used.
- Contrast: count line and hint use the existing muted foreground (AA on the page background). The 60% dim is a transient busy state, at most the length of one request; rows are readable again when data arrives.
- Target size: 44px on coarse pointers for search, "Role family", "Load more" and menu items; 40px for the clear-search button and "Clear filters" (both pass 2.5.8's 24px minimum on fine pointers too).
- Duplicate controls: never two "Clear filters" at once (bar version hides while `C-EMPTY-9` shows).

### Responsive behavior

| Width | Filter bar | Count and hint | Load more |
|---|---|---|---|
| Below 640px (360px reference) | Search full width; "Role family" and "Clear filters" on row 2 | Own lines, wrap freely | Full width |
| 640 to 767px | One row, wraps if needed, search `w-64` | Own lines | Auto width, left-aligned |
| 768 to 1023px (md) | One row, search `w-64`. Table returns without the role family column (r4) | Own lines | Auto width, left-aligned |
| 1024px and up (1280px reference) | One row, search `w-72`. Table shows the role family column | Own lines | Auto width, left-aligned |

No horizontal page scroll at 360px or 1280px. The menu content is at most `calc(100vw - 32px)` wide so it fits at 360px. The table keeps its existing horizontal-scroll region from md.

### TL;DR for downstream agents

The Job Postings page gains a filter bar under the tabs: a title search (`InputGroup` with a search icon and a clear button, 300 ms debounce, Enter commits, Escape clears, max 100 characters) and a "Role family" `DropdownMenu` of nine checkbox items in the PRD 8R.7 order, shown as "Role family" plus a count badge. "Clear filters" appears while a filter is on. Under it sits a count line (`C-PAGE-1` to `C-PAGE-4`, "matching" when filtered, "Showing x of y" while more pages remain), a rank-gap hint on Ranked when filtered (`C-FILTER-9`), the list with global ranks, and an outline "Load more" that appends 25 rows, shows "Loading…", disappears on the last page, and on failure keeps the rows and turns into "Try again" with an inline error. After "Load more", focus moves to the first new row's title link and a single `role="status"` region announces "{k} more postings loaded"; the list section loses its `aria-live`. Filter and tab changes keep previous rows dimmed to 60% (150 ms delay), never skeletons. A filter matching nothing shows `C-EMPTY-9` with "Clear filters", which beats the first-run and "Nothing eligible" states; with no filter those work as today, with first-run now read from an unfiltered `totalCount`. The waiting notice ignores the filter and its link drops it. Tab changes push history and keep the filter; filter changes replace history; invalid URL values are dropped silently. No new colours, fonts or primitives.

### Blockers

None.

Notes for Frontend (non-blocking, verify while building):

1. Base UI `Menu.CheckboxItem` must keep the menu open on toggle. Confirm the default `closeOnClick` in `@base-ui/react` 1.8; set `closeOnClick={false}` if it isn't already.
2. `PostingList` renders both the table and the card list and hides one with CSS. Focus after "Load more" must target the visible one; pass a ref or id per row and pick the list that has a layout box.
3. Use `aria-disabled` and ignore presses on the busy "Load more", not `disabled`, so focus isn't dropped while loading.
4. The first-run check should use `totalCount` from an unfiltered All-tab request with `limit=1`, replacing the current full All-tab query.
5. Keep polling silent: no announcements, no focus moves, no dim.

Question for PM (non-blocking): `C-EMPTY-9` text suggests the two ways out ("fewer words", "more role families"). If the Candidate prefers a shorter line, "Clear filters to see every posting on this tab." works with the same action.
