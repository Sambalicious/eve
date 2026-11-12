# EPIC-0004 Design review r2: Job criteria after the slice 8 merge (run 3)

Review mode, against `design-spec.r2.md` (B2 empty-state precedence, D1, D4), `frontend-spec.r3.md` ("r3 changes"), `api-contract.r1.md` (v1.13.0), the slice 8 design spec (`epics/active/EPIC-0001-job-application-assistant/design-spec-slice-08-postings-paging-filter*.md`) and `DESIGN.md`. This file lists changes since `design-review.r1.md`. Everything not listed here stands.

### Build

- **Candidate:** branch `epic-0004/job-criteria` at `ec05507`, which includes the merge commit `8940a31` and the frontend commits `1f6b07b` and `132aae7`.
- **Web:** the `apps/web` Vite dev server on `127.0.0.1:5792`, with `API_PROXY_TARGET` pointing at the stub.
- **Stub:** a throwaway stub on `127.0.0.1:4791`, at `.runs/epic-0004/stub/server.mjs` (gitignored). It returns v1.13.0 shapes:
  - `GET /v1/job-postings` honours `tab`, `limit`, `families`, `keyword` and an opaque `cursor`, and returns `nextCursor`, `totalCount`, `waitingToBeCheckedCount` and `criteriaEmptyState`.
  - The fixture is 30 ranked postings and 30 skipped ones, so page 2 holds rows 26 to 30 after "Load more". Ranked rows 26 to 30 carry `technologiesNotChecked: true`.
  - Skipped rows alternate between `weak_core_match` and `technology_mismatch`.
  - The `criteriaEmpty` mode returns no ranked postings and `criteriaEmptyState: true` on every tab, page and filter.
- **Contexts:** every scenario ran in a fresh `browser.newContext()`, at 1280×900 and 375×812.
- **Cleanup:** both processes are stopped, ports 4791 and 5792 are free, and the browser is closed.
- **Screenshots:** `.runs/epic-0004/reports/r3-*.png`.

### Findings

**BLOCKER[frontend-engineer]: Postings, Ranked. A filter change briefly shows a false "Nothing eligible right now" between the criteria empty state and the filter-empty state. Seen at 1280 and 375.**

- **Seen:** the Ranked tab showed the criteria empty state ("No postings meet your job criteria."). Then "Backend" was typed into "Search job titles". The tab section went through three states:
  1. The criteria empty state.
  2. The built `EmptyState`, "Nothing eligible right now. No current Job Posting passes Eligibility with a strong core Match. Skipped ones are on the Skipped and excluded tab." (`aria-busy="true"`), with the briefcase icon.
  3. `FilterEmpty`, "No postings match these filters".

  With a local stub, state 2 lasted about 20 ms (MutationObserver timings: 318 ms → 23 ms → final). With the list request held for 2 s, state 2 stayed for the whole request. Evidence: `r3-transient-placeholder-1280.png`, `r3-transient-placeholder-375.png`.
- **Spec:** B2 lists five ordered states, and "Nothing eligible" is only step 5, the fallback when nothing else applies. In this scenario the settled result is step 3, and the starting state was step 4. Slice 8 (design-spec slice 08, "Tab or filter change") keeps the previous content dimmed while placeholder data shows, "so a fast response never flashes".

  The message in state 2 is also false for this Candidate. Postings did pass Eligibility; they were skipped by the Job criteria. That is the confusion AC 6.3 exists to remove.
- **Cause:**
  - In `apps/web/src/pages/postings/ui/postings-page.tsx`, during placeholder data `isFilterEmpty` is false, by design (`!view.isPlaceholder`).
  - The placeholder page has no rows.
  - The r3 gate `tab === "ranked" && !view.isFiltered && page.criteriaEmptyState` is false because the new filter is already in the URL.
  - So the render falls through to `EmptyState`.

  The r3 fix stops the criteria empty state from flashing over a filter-empty result, which is right. But it replaced that flash with a different wrong one.

  From the same branches, refining a keyword while `FilterEmpty` shows also falls through to `EmptyState` during placeholder data. That path is unchanged from `origin/main` (slice 8); I derived it from the code and didn't render it.
- **Fix:** while `view.isPlaceholder` is true and the placeholder rows are empty, keep rendering the last settled empty state, dimmed like the rows (opacity-60, 150 ms delay), until the new page decides B2 again.

  One way: remember the empty-state kind decided on the last non-placeholder render, and reuse it during placeholder data. Add a test with a delayed MSW handler that asserts "Nothing eligible right now" never appears between the criteria empty state and `FilterEmpty`, in both directions (typing a filter, and Clear filters).

**NIT (designer, informational): the B2 wording "never appears while a selection is on" holds for the settled states.** All five steps rendered correctly once settled (see below). The blocker above concerns only the in-flight frame. No spec change is needed; the slice 8 "keep previous content dimmed" rule already covers it.

### Verified, no finding

**Filter bar together with the criteria tabs (D1)**
- The tabs read "Ranked / Skipped and excluded / All". Under them, the slice 8 filter bar has the "Search job titles" box (hidden label; placeholder "e.g. React") and the "Role family" button. "Clear filters" shows only while a filter is on.
- At 375 the search box is full width and Role family wraps under it. There is no horizontal overflow (`scrollWidth` 1280 / 375). Evidence: `r3-postings-ranked-filterbar-1280.png`, `r3-postings-ranked-filterbar-375.png`.
- With `families=backend` on Ranked:
  - The count line reads "6 matching postings", with the rank hint "Ranks are positions in the full Ranked list, so they can skip numbers here.".
  - Rows keep their global ranks (4, 9, 14 …).
  - "Technologies not checked" still shows on the filtered rows that carry it, and the badge is "Role family 1".
  - The requests were `tab=ranked&families=backend`; the criteria add no query parameter.
  - Evidence: `r3-ranked-filtered-family-1280.png`, `r3-ranked-filtered-family-375.png`.

**Empty-state precedence (B2), settled states**
- **Step 4:** with no selection and `criteriaEmptyState` true, the criteria empty state shows (`ListChecks`, the `C-JC-EMPTY-*` copy, an outline "Change job criteria" button). "Clear filters" isn't shown. Evidence: `r3-empty-criteria-no-selection-*.png`.
- **Step 3 over step 4:** typing "Backend" with `criteriaEmptyState` still true settles on slice 8's `FilterEmpty` ("No postings match these filters", `SearchX` icon, "Clear filters" inside the state). The bar hides its own "Clear filters", and the criteria copy is absent. Evidence: `r3-empty-filter-over-criteria-1280.png`, `r3-empty-filter-over-criteria-375.png`.
- **Clear filters:** the URL returns to `?tab=ranked`, the criteria empty state returns, and focus goes to the search box (slice 8 behaviour).
- **Step 3 with `criteriaEmptyState` false:** `?keyword=zzzz` shows `FilterEmpty`. Evidence: `r3-empty-filter-normal-*.png`.
- **Step 5:** with no postings at all, the built first-run state "No Job Postings yet" shows with "Choose Job Sources".
- **Link focus:** the criteria empty state's link still lands on `#job-criteria` with `document.activeElement` = H2 "Job criteria" (r1 fix intact).

**The new icon (D4)**
- **Rows:** every "Technologies not checked" badge renders Lucide `CircleQuestionMark` (`lucide-circle-question-mark`, with `aria-hidden="true"`), on table rows at 1280 and cards at 375.
- **Unverified labels:** "Unverified: {rule}" labels keep `lucide-circle-dashed`, so the two now differ (the r0 designer nit is closed).
- **Detail:** the not-checked panel on the posting detail page shows the same `CircleQuestionMark` badge with the `C-JC-TECH-NOTCHECKED-BODY` note. The checked panel ("3 of 14 are in your criteria.", "In your criteria" with `Check`) is unchanged. Evidence: `r3-detail-not-checked-icon-1280.png`, `r3-detail-not-checked-icon-375.png`.

**Skip lines and badge on "Load more" rows**
- **Ranked:** page 1 shows "Showing 25 of 30 postings". "Load more" appended rows 26 to 30, and each carries "Technologies not checked" (badge count 12 → 22). Then "Load more" disappears, and the status region reads "5 more postings loaded. All 30 are shown.". Evidence: `r3-postings-ranked-loadmore-rows-1280.png`, `r3-postings-ranked-loadmore-rows-375.png`.
- **Skipped and excluded:** after "Load more", the paged rows show "Skipped: core Match 60% is below your 75%." and "Skipped: doesn't mention your frameworks or technologies.", in the existing muted style. No not-checked badge appears on skipped rows, even though the fixture sets `technologiesNotChecked: true` on the `technology_mismatch` rows (ranked-only rule). Evidence: `r3-postings-skipped-loadmore-rows-1280.png`, `r3-postings-skipped-loadmore-rows-375.png`.

**Settings, Job criteria (regression), 1280 and 375**
- Direct load of `#job-criteria` focuses H2 "Job criteria". Evidence: `r3-settings-default-*.png`.
- Validation: 101 together with "Reakt$" shows both errors, and focus goes to Match. Evidence: `r3-settings-validation-*.png`.
- "ReactJS" against "React" shows "Already in your list.". Evidence: `r3-settings-duplicate-*.png`.
- Saving: "Saving…" with `aria-busy`, and the inputs are read-only. The "Saved." toast appears after. Evidence: `r3-settings-saved-toast-*.png`.
- Failed saves:
  - A 500 shows "Couldn't save your job criteria. Nothing changed. Try again." and the input (81) is kept. Evidence: `r3-settings-500-*.png`.
  - A 403 shows the CSRF message verbatim.
- A server `duplicate_entry` at position 1 shows `"React" repeats another entry. Remove one to save.` and focus goes to that chip's ×. Evidence: `r3-settings-server-dup-*.png`.
- A 21st entry shows "This list is full at 20 entries. Remove one to add another." with "20 of 20". Evidence: `r3-settings-20-full-*.png`.

### Carried forward, not blocking

- NIT (frontend-engineer): at 375 the toast covers Save. This is app-wide toast placement, deferred.
- Closed: the icon nit (D4 applied, verified above).

### Verdict

**Not passing.** One blocker remains: `BLOCKER[frontend-engineer]`, a false "Nothing eligible right now" appears during the filtered placeholder on Ranked. Everything else checked in run 3 matches `design-spec.r2.md` at 375 and 1280:
- the filter bar together with the tabs;
- every settled B2 step;
- the D4 icon on rows and on the detail page;
- the badge and skip lines on "Load more" rows;
- the Settings section.

This is a design verification only. It isn't a release approval.

### TL;DR

- BLOCKER[frontend-engineer]: when a filter is typed on a criteria-empty Ranked tab, "Nothing eligible right now" shows for the whole request before "No postings match these filters". Keep the last settled empty state, dimmed, during placeholder data.
- The settled B2 precedence is correct at both widths:
  - filter-empty beats criteria-empty;
  - Clear filters brings the criteria empty state back;
  - with no postings at all, the first-run state shows.
- `CircleQuestionMark` shows on rows and the detail page; Unverified keeps `CircleDashed`.
- Load-more rows carry the badge (ranked) and both skip lines (skipped).
- No Settings regressions.

## r2b: run 3 wave 1 re-review (commit 7e9cc99)

Re-review of the `finding-r3-empty-flash` fix (`frontend-spec.r3.md`, "r3b changes"). Candidate: `epic-0004/job-criteria` at `4ba2f41` (fix `7e9cc99`).

### Build

- **Stub:** the same `.runs/epic-0004/stub/server.mjs` on `127.0.0.1:4791`, with one addition: a `listDelay` switch that holds every `GET /v1/job-postings` response. It was set to 2000 ms for the transition checks.
- **Web:** the `apps/web` Vite dev server on `127.0.0.1:5792`.
- **Contexts:** fresh browser contexts at 1280×900 and 375×812.
- **How states were recorded:** a `MutationObserver` on the tab section recorded every distinct first line of text, with `aria-busy`, so a one-frame state would also be caught. The opacity of the shown state was read about 1 s into each 2 s request.
- **Cleanup:** both processes are stopped, ports 4791 and 5792 are free, and the browser is closed.
- **Screenshots:** `.runs/epic-0004/reports/r3b-*.png`.

### Result: BLOCKER `finding-r3-empty-flash` RESOLVED

"Nothing eligible right now" appeared in **no** recorded trace, at either width.

| Path (2 s delayed list) | Recorded sequence (1280; 375 identical) | Shown state at about 1 s | Evidence |
|---|---|---|---|
| Criteria-empty Ranked, type "Backend" | criteria empty → [busy] criteria empty → filter-empty | criteria empty state at opacity 0.6 | `r3b-type-filter-mid-*.png` |
| Filter-empty Ranked, Clear filters (unfiltered view not cached; page loaded on `?keyword=Backend`) | [busy] filter-empty → criteria empty | filter-empty at opacity 0.6, one "Clear filters" on screen | `r3b-clear-filters-uncached-mid-*.png`, `-end-*.png` |
| Filter-empty Ranked, Clear filters, no postings at all | [busy] filter-empty → filter-empty (still dimmed while the first-run check runs) → "No Job Postings yet" | filter-empty at opacity 0.6 until first-run settles | `r3b-clear-to-firstrun-3s-*.png` |
| Criteria-empty Ranked → Skipped and excluded tab | criteria empty → [busy] criteria empty → "Showing 25 of 30 postings" | criteria empty state at opacity 0.6 | `r3b-tab-change-mid-*.png` |
| Skipped rows, type "zzzz" | rows → [busy] rows (dimmed, "matching") → filter-empty | rows at opacity 0.6 (slice 8 WEB-18b, unchanged) | — |
| First visit, empty Ranked, no postings | [busy] skeleton → skeleton (first-run check pending) → "No Job Postings yet" | skeleton | `r3b-first-visit-1s-*.png`, `-3s-*.png`, `-end-*.png` |
| First visit, criteria-empty Ranked | [busy] skeleton → criteria empty | skeleton | — |

Cached transitions also go straight to their final state, with no intermediate one: Clear filters back to an already loaded Ranked view, and the tab change back to Ranked. Those aren't placeholder loads (`r3b-clear-filters-mid-*.png`, `r3b-tab-back-mid-*.png`).

### Notes, not blocking

- **NIT (designer, informational):** when Clear filters leads to "no postings at all", the dimmed filter-empty state stays for the length of a second request: the first-run check, `tab=all&limit=1`. With the 2 s stub that was about 2 s after the list itself arrived. Its "Clear filters" button stays visible but dimmed during that time.

  This matches r3b ("unsettled while the first-run check is pending"), and it never shows wrong copy. A shorter path would be to read first-run from the unfiltered list's `totalCount` when the tab is All. That is a slice 8 optimisation and needs no change now.
- **Screenshot artefact:** one first-visit screenshot at 375 (`r3b-first-visit-3s-375.png`) rendered in the dark theme. A later fresh context reported `<html class="light">`, no `prefers-color-scheme: dark` and empty `localStorage`, and every other capture is light. I couldn't reproduce it, and I'm recording it only so nobody mistakes it for a design change.

### Spot-checks, no regression (1280 and 375)

- "Technologies not checked" uses `lucide-circle-question-mark` on rows and on the detail page.
- "Load more" loads rows 26 to 30 with the badge (count 12 → 22), and the status reads "5 more postings loaded. All 30 are shown.".
- Settled B2 precedence is unchanged:
  - filter-empty beats criteria-empty;
  - Clear filters leads to criteria-empty, or to first-run when there are no postings;
  - the filter bar hides its own "Clear filters" while filter-empty shows.
- Settings: `#job-criteria` focuses H2 "Job criteria", and a 500 shows "Couldn't save your job criteria. Nothing changed. Try again." (`r3b-settings-500-*.png`).

### r2b verdict

**Passes. No blockers remain.** The empty-state flash is gone for typing a filter, Clear filters, a tab change and a first visit. The last settled state stays dimmed at 0.6 while a view loads, and nothing checked has regressed. This is a design verification only. It isn't a release approval.
