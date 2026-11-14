# EPIC-0015 Find jobs tabs: design note

Find jobs is six sections in one scroll: two external search-link blocks, a paste form, two post lists, and the alert set-up (hidden behind a collapse). A Candidate cannot tell where to start. Fix: four tabs, grouped by what the Candidate is doing. No new capability, no second navigation layer, no new queries. Built on the existing `shared/ui/tabs.tsx` (Base UI, `variant="line"`, as in Outreach); read: `find-jobs-page.tsx`, `find-jobs-copy.ts`, `DESIGN.md`.

## 1. The tabs

| # | Tab label | Panel holds, in order | Why it sits here |
|---|---|---|---|
| 1 | **Search** (new) | Hiring search links, Check this job, Search links | "I look myself, then bring back what I found." Both link blocks open the Candidate's own browser. Works on day one from Job criteria alone, so it is the start. |
| 2 | **Hiring posts** | Hiring posts | "Read what Eve found for me." The one list that is about jobs to apply for. |
| 3 | **Posts from your field** | Posts from your field | Background reading that "is not job listings". Kept apart so it never buries the hiring list. |
| 4 | **Set up alerts** | Alerts description, Confirm step, Alert feeds, Hiring alert feeds, Job boards (Operator only) | "Get Eve to bring me more." Everything that configures delivery, in one place. |

- The order follows the unchanged page description: "Search for jobs and read hiring posts. Set up alerts if you want new ones delivered." Search is the default and the only tab chosen without a hash or paging query.
- Check this job moves ahead of Search links. The Hiring search links hint ("Paste job links in Check this job") and the `hintShown` help variant are only true when both sit in one visible panel, so they share the Search tab.
- Rejected: Check this job as its own tab (a heading, one line and one button, and it breaks `hintShown`). One "Posts" tab (two 50-row paginated lists again, the same long stack). Search links beside the field list (groups by feed, not by what the Candidate does).
- The lead line and its (i) stay above the tablist, once, unchanged: it explains why Eve cannot read LinkedIn and its three links reach Search and Set up alerts. No counts or badges on tabs.
- Section h2s stay as they are (regions, focus targets, heading levels unchanged). A panel therefore repeats its tab name for tabs 2 to 4. Accepted.

## 2. Set up alerts: the collapse goes

The tab is the only disclosure; hiding the contents twice would be a second layer. Remove the `Collapsible`, the chevron and trigger, `alertsOpen`, `seenHash`, `OpenAlertsContext` and the double `requestAnimationFrame`. The h2 "Set up alerts" and its description stay as the panel's head, and `id="set-up-alerts"` stays on that section. Inner order is unchanged. Every "Set up alerts" link (empty states, unverified note) now selects tab 4.

## 3. Deep links

| Hash | Tab |
|---|---|
| `#hiring-search-links`, `#check-this-job`, `#search-links` | Search |
| `#hiring-posts` | Hiring posts |
| `#practitioner-posts` | Posts from your field |
| `#set-up-alerts`, `#confirm-feeds`, `#alert-feeds`, `#hiring-alert-feeds`, `#job-sources`, `#employer-list` | Set up alerts |

1. The selected tab is page state, seeded in the first render so the panel is visible before any scroll.
2. Choice: a recognised hash wins. Otherwise, on first load only, `?spage` selects Posts from your field and `?page` selects Hiring posts. Otherwise Search. An unknown or malformed hash (decoded safely) counts as no hash and scrolls nothing.
3. A later navigation with a recognised hash selects its tab (Back, a sidebar or checklist link). One without (paging, `family`, Back to page 1) leaves the tab alone.
4. After selecting, scroll to the target and focus its heading on the next frame, once the panel is visible. Wait until that tab's queries have settled, data or error (today the wait is on feeds data only, so a feeds error never scrolls).
5. **A tab click does not rewrite the hash.** A rewrite would fire the scroll-and-focus and pull focus off the tab mid arrow-key; it would add history for what is not navigation; in-page links already leave the URL alone (HH9-17 asserts it). Cost, accepted: a reload returns to the hash's tab or Search.
6. In-page links (hint link, popover "Go to", empty-state and unverified-note "Set up alerts", the Hiring feeds link in the alerts how-to) use one helper: select the target's tab, then focus. URL untouched. It replaces the nested frames.
7. Back: tab switches add no entries. Back undoes the last real navigation (arrival, or a paging push). Legacy `/stack-posts`, `/sources` and email links already end in these hashes and keep working.

## 4. Accessibility

- Tablist: `role=tablist`, named by the page title (`findJobsCopy.title`, "Find jobs") through `aria-label`, so no new copy.
- Each tab `role=tab` with `aria-selected` and `aria-controls`. Each panel `role=tabpanel`, `aria-labelledby` its tab (the library default; do not override it as Outreach had to). Panels are `keepMounted`, `tabIndex=-1`, not a Tab stop.
- Roving tabindex: only the selected tab is in the Tab order. Left and Right move and wrap, Home and End jump, activation on focus (Outreach precedent; switching is free because nothing fetches). Tab then enters the panel's first control.
- Click or arrow keeps focus on the tab. Only a deep link or in-page link moves focus, to the target heading.
- Live region: a tab change adds none. Focus announces the tab name, "selected" and position. The existing polite statuses (copy, family change) stay in the Search panel and speak only while it is visible.
- Load error in a hidden panel: `LoadErrorAlert` is `role=alert`. Inside a hidden panel it is out of the accessibility tree, so an error that lands there is not announced. Never put a display utility on a panel that beats `hidden`. On reveal it is not announced either: it is already there, directly under the heading, and is read as the Candidate enters. No error badge on a tab (it would need new copy).
- Selected is more than colour: a 1px underline plus foreground weight. Coarse pointer: 44px tall (`pointer-coarse:min-h-11`, already in the trigger). Focus ring unchanged.

## 5. Responsive

- Below 640px: `grid grid-cols-4 gap-2 w-full`, `variant="line"`, labels wrap with `text-balance`, never scroll, never clip, no fixed height. All four are visible at 375px and at 320px (reflow). Rejected: the Jobs page's scrolling strip, because "Set up alerts" would sit off screen.
- From 640px: tabs size to their label, one line, left-aligned, 20px gap (the line variant default).
- Panel starts 16px under the tablist. Gutter 16px, 24px from lg. Panel content is unchanged and already stacks.

```
375px   Find jobs / description / lead line (i)
 Search | Hiring | Posts from | Set up      each cell about 79px,
        |  posts |  your field|  alerts     labels wrap to 2 lines
 ====== (selected underline)
 (panel, 16px below)
```

## 6. Queries and failures

- Hidden tabs keep their queries and their DOM. Every request fires on load as today, so the pinned request sets (OUT:29, OUT:88, H1 step 6, OUT:115) hold. The two feeds queries stay at page level; the posts empty states and the Set up alerts panel read the same data.
- Why not unmount: a typed Feed URL, an open Google Alerts query, the Role family choice, an open row panel or dialog would be lost on a tab switch, and lazy mounting would change the request set.
- Each section keeps its own skeleton, `LoadErrorAlert` and "Try again". One failure never hides another section, now also another tab. When a failed panel becomes visible it shows its alert in place with "Try again". No refetch on reveal. A feeds failure shows in Set up alerts, and the posts panels show no empty state until feeds load (as today).

## 7. Copy

Tab labels: Search (new), Hiring posts, Posts from your field, Set up alerts (existing headings). One note line must change, because "above" is now another tab:
`find.hiring.empty`: "Hiring posts appear here once you set up job alerts. You can also use the search links above." becomes "...You can also use the Search tab."
Unchanged and still true: the lead line's "sections below", "Confirm above to add feeds" (same panel), the Hiring posts description's "use Check this job" (each row also has that button).

## 8. Tests to update

Web (`apps/web/src/app/__tests__`):
- `epic-0011-find-jobs.test.tsx`: "FJ:AC-5.1 the sections come in order" (tab order, headings per tab); "FJ:AC-5.2 Set up alerts is collapsed until opened" (no toggle, no `aria-expanded`; select the tab); both "FJ:AC-5.2a" Job boards tests and "F1 Set up alerts has one confirm step" (select the tab, not click the button); both "FJ:AC-5.6 /sources" tests (assert tab selected, not open); "FJ:AC-5.6 /stack-posts" and "an email link" (assert tab); "FJ:AC-5.1 a Hiring posts failure" (other sections now in hidden panels).
- `stack-posts-page.test.tsx`: "@ac-1.1 shows Search links, Posts from your field and Set up alerts ... in order". `stack-posts-helpers.tsx` `openStackPosts` defaults to `#set-up-alerts`, which hides Search links for the "Search links" suite; take a tab or hash per suite.
- `hiring-view.test.tsx`: "HV:71" (title says "no tabs"), "HV:104" (order), "HV:194" (spans two tabs, split), "HV:201", "HV:231", "@ac-9 the unconfirmed Hiring posts empty state", "@ac-17 the popover's links", the `it.each` "Go to" cases (about line 858) and "@ac-11"; literal at lines 673 and 813. `hiring-view-helpers.tsx` `openHiringFeeds` (`#set-up-alerts`).
- Literal for `find.hiring.empty`: `hiring-posts.test.tsx` (HP:357 / HP:388, HP:395, line 356), `hiring-alert-feeds.test.tsx` (line 173).
- `stack-feeds-per-candidate.test.tsx` and `stack-posts-alert-feeds.test.tsx`: hash already selects the tab; check nothing reads another tab. `stack-posts-list.test.tsx`, `setup-checklist.test.tsx`, `legacy-redirects.test.ts`: no change expected (URL is never written).
- New: tablist name and order; hash and param to tab table; Left, Right, Home, End; panel labelled by tab; hidden-panel error absent from `getByRole("alert")`; draft survives a tab switch; `grid-cols-4` below sm (Outreach precedent at `outreach-section.test.tsx` line 945).

E2E (`apps/e2e`):
- `simplify-eve.find-upgrade.e11.spec.ts`: FJ:12 (order), FJ:35 (uses `openAlerts`), FJ:97, FJ:108.
- `hiring-view.phase2.spec.ts`: HV-07 (order, collapsed Alert feeds, `openAlerts`). HV-02, HV-03, HV-04, HV-08 open on Search and should pass.
- `hiring-view-help.epic9.spec.ts`: HH9-07, HH9-13 (feeds target now switches tab, still keeps `?family=backend`), HH9-16, HH9-18 ("beside it"). HH9-17 stays valid and must keep passing.
- `hiring-posts.phase3.spec.ts`: HP-05 and every spec through its `openAs` need the Hiring posts tab or `#hiring-posts`. `support/phase3-copy.ts` `postsEmptyHiring` literal.
- Support: `hiring-page.ts` `openAlerts` and its toggle (button with `aria-expanded` becomes the "Set up alerts" tab), used by `hiring-phase3-page.ts` and the e11 spec; `stack-feed-page.ts` `open()`; `help-page.ts` comment on `openSources`. `hiring-links-page.ts` line 98 is the Google Alerts disclosure and stays.

## TL;DR

- Tabs, in order: **Search** (Hiring search links, Check this job, Search links), **Hiring posts**, **Posts from your field**, **Set up alerts** (feeds, Job boards). Search is the start.
- The Set up alerts collapse is removed. The tab is the only disclosure; its h2 and description stay as the panel head.
- Hash rule: a recognised hash picks the tab, else `?spage` or `?page` on first load, else Search. Tab clicks and in-page links never write the URL, so no history entries and Back is unchanged.
- A11y rule: proper tablist named "Find jobs", roving tabindex with arrows, Home, End, panel labelled by its tab, no new live region, hidden-panel errors not announced.
- Responsive rule: four equal columns below 640px, labels wrap, no scrolling, all four visible at 375px.
- Queries: all panels stay mounted, every query fires as today; a failed panel shows its own alert and "Try again" when revealed.
- One copy change: `find.hiring.empty` drops "search links above" for "the Search tab".
- Tests to change: `epic-0011-find-jobs`, `stack-posts-page`, `hiring-view`, `hiring-posts`, `hiring-alert-feeds` (web); the e11 find-upgrade, `hiring-view.phase2`, `hiring-view-help.epic9`, `hiring-posts.phase3` specs and the `openAlerts` helpers (e2e).
