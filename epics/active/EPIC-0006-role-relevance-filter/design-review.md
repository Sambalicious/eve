# EPIC-0006 Design review (step [6b], review mode)

## TL;DR

Verdict: **pass with nits**. Candidate `04daa1b` on `epic-0006/role-relevance`. Evidence comes from the **real candidate stack**, not a substitute: the api built from this commit, migrations 0001 to 0020 on a throwaway Postgres, and the web dev server proxying `/v1` to that api. Viewed with Playwright at 375px and 1280px.

Every changed state matches design-spec.r2, copy-deck.r1 and DESIGN.md. That covers the age labels, the Updated variant, the hidden-counts line, both all-hidden bodies, Check again (panel, dialog, toast, focus), Not checked yet, the new failure lines, all four hidden detail notices, both paste-hidden lines, Settings Role families and Seniority, and a save that changes the board. The preview fixes DP-1 to DP-5 and DP-7 hold on real data. DP-6 was not measured again; the radio spacing looks the same as the checkbox rows in the screenshots. The four findings below are nits or should-fix items. None blocks the gate.

## Setup (reproducible, all torn down)

- Postgres: container `e6-designer-pg` (postgres:17-alpine) on `127.0.0.1:55433`. Roles come from `provision-roles.cli`; `migrate.cli` applied 0001 to 0020 and bound a synthetic Operator sub.
- API: `apps/api` built with `tsc -p tsconfig.build.json` (contracts built first). Run as `node dist/main.api.js` on `127.0.0.1:3107` with the runtime role. `ANTHROPIC_API_KEY` was unset, and no model was called.
- Web: `npx vite --port 5207` with `API_PROXY_TARGET=http://127.0.0.1:3107`, no `EVE_PREVIEW`, no MSW.
- Sign-in: no dev bypass exists, and Google OAuth is real. A `dashboard_session` row was inserted in the throwaway DB with the same scheme as `SessionService`: a random token, its sha256 `id_hash`, and a CSRF token. The cookie `__Host-ja_session` was set in an isolated Playwright browser context on `127.0.0.1`. It was not set on `localhost`, because a QA session shares that browser and that host.
- Seed (SQL as superuser, synthetic):
  - 42 postings. 26 visible ranked postings: 18 of them for density, the others with ages 31 to 60 days, Posted and Updated, attribution, and a worst-case long title and company.
  - Visible `evaluation_failed`, two kinds: `not_configured` and `provider_error`.
  - A visible `not_checked`, a `skipped`, an `excluded`.
  - Hidden postings: off-target (including a `not_software_role` skip), entry-level, undated, and older than 60 days (Posted and Updated). Hidden postings include failed and not_checked rows.
  - A known pasted entry-level link.
- Not touched: the `eve-*` containers, their volumes, and ports 3000, 5432, 5186.

## States reviewed

| State | 375 | 1280 | Result |
|---|---|---|---|
| Ranked board, real density (25 of 26 rows, Load more) | yes | yes | Pass. The age label shows only at 31 days or more. "Posted 31 days ago" boundary row present. Updated rows read "Updated 37/38/49/60 days ago". |
| DP-3 separator with attribution | yes | yes | Fixed. The `·` wraps with the label (`posting-age-group`). See DR-1. |
| Hidden-counts line, 4 reasons, link | yes | yes | Pass. Text: "11 postings hidden: 4 off-target roles, 3 entry-level, 2 with no posted date and 2 older than 60 days. Change job criteria". Wraps cleanly at 375. |
| Check again panel → dialog → queued toast | yes | yes | Pass. Name "Check again", described by "3 postings on your board haven't been checked." The dialog is named "Check 3 postings again?" and described by the deck body. Cancel has initial focus; Tab goes Cancel → "Check 3 postings" → Cancel. Escape returns focus to "Check again". On confirm: toast "3 postings queued for a check.", the panel unmounts, focus moves to the Ranked tab (DP-2). Not live-retested: the dialog 500 alert and the 403 verbatim message (neither can be triggered on a healthy stack), the nothing-new and waiting toasts. |
| All tab: Not checked yet, failure lines | yes | yes | Pass. Neutral outline badge "Not checked yet" and line "Not checked while it was hidden. Use Check again on Job Postings." The warning badge reads "Not checked" with the deck `not_configured` and `provider_error` lines. Skip and Excluded are unchanged. |
| All hidden, undated body (Ranked, All) | yes | yes | Pass. The line has no link; one "Change job criteria" outline link; h2 "Every posting Eve found is hidden". The panel is absent because nothing visible is recheckable. |
| All hidden, settings body (Skipped tab) | yes | — | Pass. "Your role families, seniority setting and the 60-day age limit decide what shows. The line above gives each reason." |
| Filter empty + hidden line with link | yes | — | Pass. One link. |
| Detail, hidden: off-target, entry-level (link) | yes | yes | Pass. The notice uses `EyeOff` and sits above the grid. No Prepare documents. |
| Detail, hidden: undated, older than 60 days, older Updated (no link) | yes | yes | Pass. "Updated 75 days ago" in the header, "Updated 10 Aug 2026" in the facts, and the notice reads "posted more than 60 days ago" (deck rule). Undated shows no date fact. |
| Detail, hidden failed / not_checked (DP-4) | — | yes | Pass. The badge shows; no failure line or Not-checked-yet line appears. |
| Detail, visible: Posted, Updated, not_checked, failed | yes | yes | Pass. Prepare documents shows only on visible ranked postings. |
| Paste: created + hidden (non-ATS link, no outbound read) | yes | yes | Pass. "Saved, but hidden: no posted date. View it". No success toast. `role="status"` is linked through `aria-describedby`. |
| Paste: known + hidden | yes | yes | Pass. "You already have this Job Posting. It's hidden: entry-level role. View it" links to the posting. |
| Settings, Job criteria | yes | yes | Pass. The group is named exactly "Role families" and described by "9 of 13" and the helper. Each of the 13 checkboxes is named by its label and described by its example. The radiogroup is named "Seniority". Tab order: 13 checkbox stops, 1 radio stop, then Minimum core Match. Two columns at 1280, one at 375. No horizontal scroll. |
| Settings save → board | — | yes | Pass. Choose "Data and ML" (counter "10 of 13") and "Show all levels", then Save: "Saved." On the board, hidden goes from 13 to 8 ("2 off-target roles, 4 with no posted date and 2 older than 60 days") and visible goes from 26 to 28. |
| Dark mode, cards | yes | — | Pass. The muted age label stays legible; no tone colour. |

## Findings

### DR-1 Age label sits on its own line in most 1280 rows (nit)
- **State:** Ranked and All tabs, 1280, real data.
- **Expected:** Spec B2 1280 wireframe: `via Himalayas · ◷ Posted 45 days ago` on one meta line.
- **Actual:** The Role column is about 230px wide at 1280. When a row has attribution, `via Himalayas ↗` fills the line and `· ◷ Posted 45 days ago` wraps as one unit (DP-3 fix works). The title cell becomes 4 lines on about a third of rows. Nothing truncates, and the separator no longer dangles.
- **Note:** A column-width question for a later table pass, for example giving Role more width than Eligibility. Not EPIC-0006 scope.

### DR-2 Focus drops to `<body>` after "Check link" (should-fix, pre-existing)
- **State:** Add a job link, created + hidden and known + hidden, both viewports.
- **Expected:** DESIGN.md keyboard rule: focus is never lost after an action. The paste result is announced through `role="status"`, and focus stays on the form (the input or Check link).
- **Actual:** `document.activeElement` is `BODY` after the response, because `InputGroupButton` gets native `disabled` while pending. That is the same pattern DP-1 fixed for the Check again dialog. The status line is still announced, so a screen-reader user hears the result. A keyboard user must Tab back from the top of the page.
- **Note:** Built behaviour from slice 3 (`add-job-link.tsx:113`). EPIC-0006 did not introduce it. Owner: frontend-engineer, backlog. Not a gate blocker for this epic.

### DR-3 The queued result is announced from two live regions (nit)
- **State:** Check again confirm, 1280.
- **Expected:** One announcement per event.
- **Actual:** Sonner's polite region and the page sr-only status both hold "3 postings queued for a check.". This matches spec r2 Accessibility ("`postings.announce.queued` mirrors it"), but some screen readers read it twice.
- **Note:** Spec decision, so the owner is designer. In a later revision, pick one: keep the page status region and mark the toast `aria-hidden`, or drop the mirror. Not blocking.

### DR-4 Empty left grid column on detail pages with no Match panel (nit, pre-existing)
- **State:** Detail of a failed or not_checked posting, hidden or visible, 1280.
- **Expected:** Content fills the 8/4 grid, or the posting text takes the full width when there is no Match panel.
- **Actual:** The 8-column area is blank, and the posting text sits in the narrow right column. The hidden notice does not change this; the layout came before EPIC-0006.
- **Note:** Later detail-page pass. Not blocking.

## Preview findings recheck (design-preview.md)

| ID | Recheck on real stack |
|---|---|
| DP-1 | Dialog focus never lands on `BODY`: Cancel → confirm → tab. The pending state passed too quickly to inspect. RTL covers it. |
| DP-2 | Pass. After the queued result, focus is on the Ranked tab and the panel is gone. |
| DP-3 | Pass. The separator wraps with the label (see DR-1 for column width). |
| DP-4 | Pass. Hidden failed and hidden not_checked detail pages show only the badge and the hidden notice. |
| DP-5 | Superseded: tested against the real api instead of the preview scenario. |
| DP-6 | Not measured again. The screenshots look consistent. |
| DP-7 | Not re-triggered on the real stack (zero-family refusal); covered by RTL. |

## Blockers

None.

## Cost reporting

Mode: reporting_only. Estimate unavailable: this session has no pricing or attempt telemetry. Actual cost unavailable for this Designer review session.
