# EPIC-0015 Find jobs tabs: design review (gate 6b)

Reviewer: Product Designer, in a fresh session. I did not design the implementation. I judged the rendered result against `design-note.md` and `DESIGN.md`.

- Candidate: worktree `find-jobs-review` at 0ec2ecf7. I did not run git, so I could not compare against the old page.
- Page: `apps/web/src/pages/find-jobs/ui/find-jobs-page.tsx`.
- Method: real stack from the e2e harness (Postgres in Docker, built api, Vite dev server on `E2E_WEB_PORT=5287`, because 5199 was taken), driven by Playwright in Chromium as the Operator (Ada). I used a scratch spec outside the suite and then removed it from `apps/e2e`. Copies are in `design-review-screens/scripts/*.txt`. No product code, test or design note was changed.
- Widths: 375px and 1280px as asked. I also checked 320, 414, 639, 640, 768, 1024 and 1440 for the responsive rule.
- Data: an empty Candidate (no feeds, no posts) and a populated one (confirmed feeds, hiring posts, field posts).
- Evidence: screenshots in `epics/active/EPIC-0015-find-jobs-tabs/design-review-screens/`. Raw measurements are in `measurements.json`, `measurements2.json`, `measurements3.json` and `measurements4.json` in the same folder.
- The `review2` script was edited between runs. The `scripts/` copy is the last run only. The measurement files are the record of the earlier ones.

## Verdict: PASS WITH GAPS

No blockers. All seven checks pass against the design note. Four gaps remain: one small focus gap (G1), one narrow-width overflow (G2), and two observations (G3, G4). None has to be fixed before the gate closes, and G1 and G2 are worth a fix.

## Checks

### 1. Tabs: PASS

- With no hash, one `tablist` named "Find jobs" holds four tabs in this order: Search, Hiring posts, Posts from your field, Set up alerts.
- Search is selected, and the URL is untouched. The result is the same for the empty and the populated Candidate, at 375px and 1280px.
- Evidence: `landing-empty-375.png`, `landing-empty-1280.png`, `landing-populated-375.png`, `landing-populated-1280.png` and the `-full` variants.

### 2. Clarity: PASS

**Each tab holds what the note says.** The h2s visible per tab are:

| Tab | Visible h2s |
|---|---|
| Search | Hiring search links, Check this job, Search links |
| Hiring posts | Hiring posts |
| Posts from your field | Posts from your field |
| Set up alerts | Set up alerts, Alert feeds, Hiring alert feeds, and Employer list and Remote-job boards (Operator) |

The Job boards block sits at the end of Set up alerts as decided.

**Landing view.** A stranger can tell where to start.
- The page description reads "Search for jobs and read hiring posts. Set up alerts if you want new ones delivered." The tabs run in that same order.
- Search is already selected, and the first content is a working role-family selector and LinkedIn and Google links.
- At 375px the tablist sits at about y=274, so it is on the first screen with content starting under it.
- Evidence: `landing-empty-375.png`, `landing-empty-1280.png`.

**Reads as four intents.**
- The old wall is gone. Panel heights are short for Hiring posts, Posts from your field and the empty states.
- Evidence: `tab-1-search-1280.png`, `tab-2-hiring-posts-1280.png`, `tab-3-posts-from-your-field-1280.png`, `tab-4-set-up-alerts-1280.png`, the `-375` variants and the `tab-empty-*` set.

Two observations, neither of which needs a change:
- **Panel names repeat the tab name** for tabs 2 to 4. The note accepts this.
- **The Search tab is the long one.** It is about 1,100px tall at 1280. Its first block is a grey hint box pointing down to Check this job. The two similarly named blocks ("Hiring search links", "Search links") are as the note decided.

### 3. Set up alerts: PASS

- There is no `Collapsible`, chevron, trigger or `aria-expanded` on the tab. The h2 "Set up alerts" and its description head the panel, with the confirm step, both feed lists and Job boards below, in the old order.
- No second disclosure wraps the panel. The only disclosure left on the page is the "Google Alerts query" one in the Search tab, which the note keeps.
- `id="set-up-alerts"` resolves and takes focus (see check 4).
- The "Set up alerts" link in the empty states selects tab 4 and focuses its h2. The URL stays and history is unchanged.
- Evidence: `tab-empty-4-set-up-alerts-1280.png`, `tab-4-set-up-alerts-375.png`.

### 4. Hash and history: PASS, with gap G1

Every case below was a fresh load, using `about:blank` first so the hash did not become a same-document navigation.

| URL | Tab selected | Focus |
|---|---|---|
| `#hiring-posts` | Hiring posts | h2 |
| `#search-links` | Search | none (G1) |
| `#set-up-alerts` | Set up alerts | h2 |
| `#job-sources` | Set up alerts | "Job boards" h3 |
| `#alert-feeds` | Set up alerts | h2 |
| `#hiring-alert-feeds` | Set up alerts | h2 |
| `#hiring-search-links` | Search | h2 |
| `#check-this-job` | Search | h2 |
| `#practitioner-posts` | Posts from your field | h2 |
| `#employer-list` | Set up alerts | none (G1) |
| `#confirm-feeds` | Set up alerts | none; the element is absent once feeds are confirmed, so there is nothing to scroll to |
| `#nope`, `#%E0%A4%A` (malformed) | Search | none, and nothing scrolls |
| `?spage=1` | Posts from your field | none |
| `?page=1` | Hiring posts | none |
| `?spage=1#hiring-posts` | Hiring posts | h2 (hash wins) |
| `?page=1#set-up-alerts` | Set up alerts | h2 |
| `?family=backend` | Search | none |
| `?spage=2` with 3 posts | Posts from your field | page is corrected to 1 |

Evidence: `hash-_job-sources-1280.png`, `hash-_hiring-alert-feeds-1280.png`, `hash-_practitioner-posts-1280.png`, `hash-set-up-alerts-375.png`, `hash-practitioner-posts-375.png`. The panel is visible before the scroll in all of them.

**History**
- Five tab clicks, ending back on Search: `history.length` 3 before and 3 after, URL unchanged. Back goes to `/dashboard`.
- Arrive on `#set-up-alerts`, click two tabs, Back: lands on `/dashboard`.
- In-page links (the empty-state "Set up alerts", the popover "Go to" links) leave the URL alone and add no history. Each selects the right tab and focuses its heading: Hiring search links and Check this job stay on Search, and Hiring alert feeds goes to Set up alerts.
- Paging in Posts from your field (60 seeded posts) pushes one entry (`?spage=2`). The tab stays, and focus goes to the h2 as before. Back returns to page 1 on the same tab.
- A reload at `?spage=2` returns to Posts from your field.
- Evidence: `popover-1280.png`, `hiring-empty-1280.png`, `paging-spage2-1280.png`.
- A feeds failure with `#set-up-alerts` still selects the tab and focuses the h2, and both alerts show with Try again (`error-deeplink-set-up-alerts-1280.png`). This matches note section 3.4.

**Observation G3.** A later in-page hash navigation (`location.hash = "#hiring-posts"`) selects that tab. Back then returns to the URL without a hash but leaves the tab on Hiring posts, not on Search. This is rule 3 of the note ("one without a hash leaves the tab alone"). It matches the decision and I am not asking for a change.

### 5. A11y: PASS, with a count to reconcile (G4)

**Structure**
- One `tablist`, `aria-label="Find jobs"`.
- Four `role=tab`, each with `aria-selected` and `aria-controls`.
- Roving tabindex: the selected tab has `0`, the other three have `-1`, and it follows the selection.
- Four `role=tabpanel`, each `aria-labelledby` its own tab (the library default, no override), `tabindex=-1`. Hidden ones carry `hidden` and compute to `display:none`.

**Keys.** Starting on Search:
- Right moves Hiring posts, Posts from your field, Set up alerts, then wraps to Search.
- Left from Search wraps to Set up alerts.
- End goes to the last tab and Home to the first.
- Selection follows focus.
- Tab from the Search tab enters "Change job criteria", the first control in the panel. Shift+Tab returns to the tab.
- A click leaves focus on the tab.
- Evidence: `focus-ring-tab-1280.png`, `tablist-keyboard-focus-1280.png`. The focus ring is visible and tight to the label (see G5).

**Live regions.** A tab change adds none.
- The page has two sr-only `role=status aria-live=polite` paragraphs, both inside the Search panel (the copy and family-change statuses from `search-group-parts.tsx`). They are not announced while Search is hidden.
- It also has Sonner's app-wide "Messages" polite region, outside any panel.
- That is three polite elements, not literally one (G4).

**Error in a hidden panel.** For each of Posts from your field, Hiring posts, Alert feeds and Hiring alert feeds, I aborted that request at the network layer.
- While another tab was selected, `getByRole("alert")` returned 0. The alert exists in the DOM, inside the hidden panel only.
- On reveal, exactly one alert showed in that panel, with Try again.
- No other panel showed an alert.
- Try again recovered every panel (0 alerts after).
- Evidence: `error-hidden-*-1280.png`, `error-revealed-*-1280.png`, `error-revealed-*-375.png`.

### 6. Responsive: PASS, with gap G2

**At 375px**
- All four labels are visible in four equal cells of 79.8px.
- Search is on one line; Hiring posts, Posts from your field and Set up alerts wrap to two. Labels are vertically centred and the cells are equal height (51px).
- No label overflows its tab and no word breaks mid-word. I checked each word with a range measurement for a split across lines.
- No horizontal page scroll on any tab. The tablist is not scrollable.
- The Operator's remote-boards table sits in its own scroll container.
- Evidence: `landing-*-375.png`, `tab-*-375.png`.

**At 320px**
- Four cells of 66px. "Posts from your field" wraps to three lines, with no mid-word break, clipping or page scroll.
- Evidence: `responsive-320.png`.

**Other widths**
- At 414px each cell is 89.5px, and at 639px 145.8px. Both are fine.
- At 640px and above the tabs size to their label on one line. The tablist is 377px wide and left-aligned with the content column's left edge, which is x=16 at 640px and x=280 at 1024 to 1440px.
- Evidence: `responsive-640.png`, `responsive-1024.png`, `responsive-1440.png`.

**At 1280px**
- The tablist sits under the lead line, left-aligned with the title and sections. It is quiet, in 14px muted text.
- Evidence: `landing-*-1280.png`, `settled-tab-2-1280.png`.
- Observation G5 below.

**Coarse pointer** (touch context at 375px)
- Tabs are 51px tall, above the 44px floor.
- Evidence: `responsive-coarse-375.png`.

**Dark mode.** The landing view holds up (`dark-landing-1280.png`).

### 7. Loading: PASS

- With every request held, each panel shows its own skeleton under its own heading. Search, Hiring posts, Posts from your field and Set up alerts all do.
- Evidence: `loading-1-search-1280.png`, `loading-2-hiring-posts-1280.png`, `loading-3-posts-from-your-field-1280.png`, `loading-4-set-up-alerts-1280.png`. Some of these were taken a frame after a tab click, so the underline is mid-fade. `settled-tab-2-1280.png` shows the settled state.
- A failure in one panel shows only that panel's alert, as covered under check 5.
- The alert sits directly under the heading, with the message "Couldn't load this page." and a Try again button, on reveal. Nothing refetches on reveal; the alert was already there.
- The empty-state copy is the decided one: "Hiring posts appear here once you set up job alerts. You can also use the Search tab." (`tab-empty-2-hiring-posts-375.png`).

## Findings

There are no BLOCKER[frontend-engineer], BLOCKER[copywriter] or BLOCKER[designer] findings.

| # | Owner | Gap | Where |
|---|---|---|---|
| G1 | frontend-engineer | `#search-links` and `#employer-list` select the right tab and scroll, but focus stays on the page. Note 3.4 says to focus the target's heading. The Search links section has no focusable heading (`headingProps={{ tabIndex: -1 }}` is missing in `search-links-section.tsx`), and the Employer list card's heading (`employer-list-card.tsx`) also has no `tabIndex: -1`. `#search-links` is a recognised and legacy hash. This is likely older than the tabs change, but I could not compare against the old page. | `hash-cases-fresh` in `measurements2.json` |
| G2 | frontend-engineer | At 768px and 769px only (not 767, not 770 or wider), the Search panel makes the document 7px wider than the window. The "Google Alerts queries" button reaches x=775. The same widths on `/dashboard` and `/postings` do not overflow. It is probably not caused by the tabs, since the panel content is unchanged, but it shows up in this page's Search panel. | `measurements3.json`, `responsive-768.png` |
| G3 | designer (observation) | Back after an in-page hash navigation leaves the tab where it was, per note rule 3. No action. | check 4 |
| G4 | designer (observation) | The brief says "one polite live region". The page has three polite elements (two statuses in Search, and Sonner's region). The tabs add none, which is what the note requires. If the brief meant exactly one on the whole page, the note and the brief disagree. | `live-regions` in `measurements2.json` |
| G5 | designer (observation) | The tablist's bottom rule at 640px and wider is only as wide as the four tabs (377px of about 968px), while section hairlines run the full column. The line variant has `px-0`, so the focus ring hugs the label text. This follows the note ("line variant default", "focus ring unchanged"), so I do not ask for a change. | `landing-*-1280.png`, `tablist-keyboard-focus-1280.png` |

Two smaller notes:
- `goTo` still uses a nested double `requestAnimationFrame` for in-page links to another tab. The note said the helper "replaces the nested frames". The code comment ties it to HH9-13, and the behaviour is correct in every case I ran. Frontend can confirm whether the frames are still needed.
- Copy: "The sections below help you find them." on the lead line is now technically a tab list rather than sections below. The note keeps it as "still true", so this is not a blocker. Copywriter may want to reconsider it later.

## What I could not judge

- Real screen-reader speech (VoiceOver, NVDA, TalkBack). I read the accessibility tree and DOM through Playwright. I know the alert is out of the tree while hidden, but I did not hear that it stays silent, nor how Focus announces the tab name, "selected" and position.
- Safari and Firefox. Everything ran in Chromium, plus one touch-emulated 375px context for the coarse pointer. I did not use a real phone.
- Reduced motion, forced colours and more-contrast modes. I only looked at the default light theme and one dark landing screenshot.
- Hiring posts paging past 50 rows. I exercised paging on Posts from your field, which shares the same section code. I did not seed more than 50 hiring posts.
- A non-Operator Candidate's Set up alerts (no Job boards). I rendered only Ada, the Operator.
- `#confirm-feeds` with scroll and focus while the confirm step exists. In the populated run it was gone. The empty-Candidate Set up alerts screenshot shows the confirm step rendering.
- Individual alert-feed row ids. I did not test any beyond the section ids above.
- Whether G1 and G2 pre-date this change. I did not run git, so I could not render the previous page.
- Real slow-network skeleton behaviour. I used held requests, not throttling.
- I did not run the unit, component or e2e suites.

## TL;DR

- **Tabs:** PASS. Four tabs in the decided order with the right labels, one tablist named "Find jobs", and Search is the default with no hash.
- **Clarity:** PASS. Each tab holds what the note says, the page reads as four intents, and the landing view shows where to start. Observation: Search is long, and panel names repeat the tab name (accepted).
- **Set up alerts:** PASS. No collapse, trigger or `aria-expanded`. The h2 and description head the panel and no second disclosure is added.
- **Hash and history:** PASS with G1. All recognised hashes and params select the right tab. Tab clicks, in-page links and paging add the expected entries (none for clicks and links, one for a page), and Back returns to where the Candidate was. G1: `#search-links` and `#employer-list` do not move focus.
- **A11y:** PASS. Roving tabindex, arrows with wrap, Home and End, panels labelled by their tab, no live region added by tabs. A hidden-panel error is not in the accessibility tree and is present with Try again on reveal. G4: the page holds three polite elements, not one.
- **Responsive and loading:** PASS. 375px and 320px show four labels, no clipping, no mid-word break and no page scroll, and tabs are 51px on a coarse pointer. Each panel keeps its own skeleton, alert and Try again. G2: 7px page scroll at 768 and 769px only, in the Search panel.
- **Blockers:** none. Gaps for frontend-engineer: G1 (focus on `#search-links` and `#employer-list`) and G2 (768px overflow).
- **Could not judge:** screen-reader speech, Safari and Firefox, real devices, reduced-motion and contrast modes, hiring-posts paging past 50, a non-Operator view, and whether G1 and G2 pre-date this change (no git).
- **Verdict: PASS WITH GAPS.**
