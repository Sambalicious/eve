# EPIC-0007 Phase 3 design review

Mode: Designer review (step [6b]). Candidate: `epic-0007-p3`, HEAD `6e7b25f`. While the review ran, the branch moved to `a3afb00`, which adds only `apps/web/src/app/__tests__/hiring-phase3-gate.test.tsx` (QA gate tests, no product code), so every finding applies to both commits. Baseline: `epic-0007-p1` at `412ee14`.

## TL;DR

- **Verdict: 2 blockers, both `BLOCKER[frontend-engineer]`.** No copy blockers. No spec blockers.
- **B-1.** The permitted-use dialog opens with focus on Close, not on the date field. This affects both lists, because `OverlayHeader` puts Close first in tab order. It regresses the Stack posts dialog, which at baseline focused the date field. Spec: H6b step 1, Accessibility "(r2) Permitted-use dialog".
- **B-2.** At 375px, some Hiring post rows are taller than the 7 lines D8 approved. A row with no matched technology takes 8 lines. A row with a 2-line title and chips takes 9. The meta line breaks once per item (date / chips / source), and "Not vetted" often wraps to its own line. Spec: B4 "Row line exception", D8.
- Everything else matches design-spec r2, copy-deck r3 and DESIGN.md at 375px and 1280px, in light and dark: the four sections, the not-recorded panel, the recorded line and Update, the dialog states, the register form errors, limit, duplicate and in_other_list, remove and its errors, the "Not vetted" label, the 2-line clamps, the row panel, pagination, the empty states and their focus moves, the Stack posts in_other_list error and the privacy line. No visible text names the Operator, an admin or a shared record.
- Cost: reporting_only. Estimate unavailable for this role. Actual cost unavailable for this Designer session.

## Method

- Vite dev servers ran on 5288 (candidate) and 5289 (baseline), with `/v1` proxied to a dead port. Playwright (Chromium 1.64, `Africa/Lagos`, `eve-theme` set to light or dark) answered every `/v1` request through MSW `getResponse`, using the tree's own fakes (`shared/testing/*-api.ts`). Each fake checks its body against the contract schemas; one fixture of mine was rejected by that check and then fixed, so the check is active. Network failures came from route aborts, a stalled PUT gave the saving state, and fixed 4xx bodies tested the verbatim-message path.
- Pages: `/stack-posts?view=hiring`, `/stack-posts`, `/privacy`. Widths 375×667 and 1280×800, light and dark. Text checks searched for `operator|person who runs|shared|admin|approv|validat|confirm` in `main`: no matches in any Hiring state.
- Not covered: the frontend's in-app preview scenarios (`hiring-no-record`, `hiring-no-feeds`, `hiring-posts`) were not opened. The same states were built directly from the fakes, plus the extra states listed below. Real devices and 360/768/1024 widths were not checked.
- Screenshots: `.runs/epic-0007-p3/reports/design-shots/` (138 files). Both servers were stopped when the review finished. No product files or git state were changed.

## Per-state verdict

| # | State | 375 | 1280 | Dark | Verdict | Evidence |
|---|---|---|---|---|---|---|
| 1 | Hiring view order: links, Check this job, Hiring Alert feeds, Hiring posts | ✓ | ✓ | ✓ | Pass. Only Check link is filled (D9). No horizontal overflow | `p3-norecord-375.png`, `p3-norecord-1280.png`, `p3-norecord-375-dark.png` |
| 2 | Feeds, not recorded: `QuietEmpty` with ShieldQuestionMark, title, body, outline "Record permitted use" (full width at 375, at the row end at 1280) | ✓ | ✓ | ✓ | Pass. Text matches the deck byte for byte | `p3-norecord-375-feeds.png`, `p3-norecord-1280.png` |
| 3 | Posts, not recorded: title, body, "Go to Hiring Alert feeds", which focuses the feeds h2 | ✓ | ✓ | ✓ | Pass. Focus lands on the H2 "Hiring Alert feeds" | `p3-emptylink-unv-375.png` |
| 4 | Recorded line "Permitted use recorded 21 Oct 2026" + outline sm Update (accessible name `C-HP-VERIFY-UPDATE-SR`); at 1280 Update sits right after the text | ✓ | ✓ | ✓ | Pass | `p3-waiting-375-feeds.png`, `p3-waiting-1280-feeds.png` |
| 5 | Recorded, no feeds: "None yet…" line; posts show the no-feeds empty state, whose link focuses the Hiring search links h2 | ✓ | ✓ | ✓ | Pass | `p3-nofeeds-375-feeds.png`, `p3-emptylink-nof-375.png` |
| 6 | Feeds registered, 0 posts: waiting empty state with Clock | ✓ | ✓ | ✓ | Pass | `p3-waiting-375-posts-sec.png` |
| 7 | Global pause note above the panel and above the recorded line | ✓ | ✓ | ✓ | Pass | `p3-paused-*.png`, `p3-pausedNoRecord-*.png` |
| 8 | Dialog, record (empty): OverlayHeader title + Close on one row with a divider; help as description; date set to today; basis empty | ✓ | ✓ | ✓ | **Fail on initial focus (B-1).** Layout passes | `p3-dlg-record-375.png`, `p3-dlg-record-1280.png` |
| 9 | Dialog, update (pre-filled 2026-10-21 and the stored basis) | ✓ | ✓ | ✓ | Layout passes. Focus as in B-1. Escape returns focus to Update | `p3-dlg-update-375.png`, `p3-dlg-update-1280-dark.png` |
| 10 | Field errors: all shown at once, focus to the first invalid field; future date; 510/500 counter in destructive text | ✓ | ✓ | ✓ | Pass. The panel stays inside `100dvh-2rem`; header and actions stay pinned | `p3-dlg-errors-*.png`, `p3-dlg-errors2-375-dark.png` |
| 11 | Saving: "Saving…" with spinner, form `aria-busy`, inputs read-only | ✓ | ✓ | ✓ | Pass | `p3-dlg-saving-*.png` |
| 12 | Saved: toast "Permitted use saved."; after a record, focus goes to Feed URL and posts move to the no-feeds state; after an update, focus returns to Update | ✓ | ✓ | ✓ | Pass | `p3-dlg-saved-*.png`, `p3-after-record-*.png` |
| 13 | Network error: `C-HP-VERIFY-ERR-NET` alert above the footer, focus on it, input kept; a 4xx with a message is shown verbatim | ✓ | ✓ | ✓ | Pass | `p3-dlg-neterr-*.png`, `p3-dlg-4xx-375.png` |
| 14 | 500-character basis at 375×667: grows to 192px, then scrolls; title and actions stay visible | ✓ | ✓ | — | Pass (N-7) | `p3-dlg-longbasis-375.png` |
| 15 | Register form: "{n} of 10", outline Add feed (full width under 640), URL help names Hiring search links | ✓ | ✓ | ✓ | Pass | `p3-waiting-*-feeds.png` |
| 16 | Limit reached (10 of 10): `C-HP-FEED-ERR-LIMIT` under URL, focus on URL; a 60-character label wraps; failing badge | ✓ | ✓ | ✓ | Pass | `p3-limit-375.png`, `p3-limit-1280.png` |
| 17 | Duplicate / in_other_list / bad format: inline under URL, focus on URL | ✓ | ✓ | ✓ | Pass. in_other_list shows `C-HP-FEED-ERR-OTHER-LIST` | `p3-form-dup-*.png`, `p3-form-other-*.png`, `p3-form-format-*.png` |
| 18 | Register network error: `C-HP-FEED-ERR-NET` form alert, focus on it | ✓ | ✓ | ✓ | Pass | `p3-form-net-*.png` |
| 19 | Feed added: toast "Hiring Alert feed added.", count 2 of 10, focus on URL, posts refetched | ✓ | ✓ | ✓ | Pass | `p3-added-*.png` |
| 20 | Remove dialog: `C-HP-REMOVE-TITLE` and body with name and mask, initial focus Cancel; network error `C-HP-REMOVE-ERR-NET`; a 4xx shown verbatim; done toast; focus to the next Remove | ✓ | ✓ | ✓ | Pass (see note N-3 on the header) | `p3-remove-*.png`, `p3-remove-neterr-375.png` |
| 21 | Hiring post rows: outline "Not vetted" with `MessageSquareDashed`, kind badge, title clamped to 2 lines, snippet clamped to 2 lines at both widths, "Posted {date}", chips 4 + "+2", source and removed-feed line, Untitled fallback | ✓ | ✓ | ✓ | **Fail on row height at 375 (B-2).** Passes at 1280 (action in the right column, meta on one line) | `p3-rows-375.png`, `p3-rows-1280.png`, `p3-rows-1280-dark.png` |
| 22 | Row panel: `aria-expanded`, focus to the field, help line, outline Check link, ghost Close; one panel open at a time; Escape and Close return focus to the toggle; empty error, LinkedIn warning, result line all inside the panel | ✓ | ✓ | ✓ | Pass. At 1280 the field column is `max-w-xl` and Close sits beside it | `p3-panel-open-*.png`, `p3-panel-liwarn-375.png`, `p3-panel-result-1280.png` |
| 23 | Pagination: `nav` "Hiring posts pages", "Page 1 of 3"; Previous disabled; `page` in the URL; focus to the Hiring posts h2 on page change; page 3 holds 20 rows | ✓ | ✓ | ✓ | Pass | `p3-pag-375.png`, `p3-pag-1280.png`, `p3-pag2-*.png` |
| 24 | Stack posts dialog with OverlayHeader (OQ5): copy and fields unchanged, Close moved into the title row, divider | ✓ | ✓ | ✓ | Pass visually; initial focus as in B-1 | `stackdlg-cand-375.png`, `stackdlg-cand-1280.png`, baseline `stackdlg-base-*.png` |
| 25 | Stack posts form, in_other_list: `C-SP-FEED-ERR-OTHER-LIST` under URL, focus on URL | ✓ | ✓ | — | Pass | `stack-inother-375.png`, `stack-inother-1280.png` |
| 26 | Privacy: `C-RET-1`, then `C-DATA-1` (r3) as its own paragraph; the retired "Outcomes stay until you delete them" is gone | ✓ | ✓ | ✓ | Pass | `p3-privacy-375.png`, `p3-privacy-1280-dark.png` |

## Findings

### B-1. BLOCKER[frontend-engineer]: the permitted-use dialog opens with focus on Close, not the date field (both lists)

- Seen: on open, `document.activeElement` is the header's Close button (`BUTTON "Close"`). This holds for Record and Update in the Hiring view, and for "Update verification" in the Stack posts view, at 375 and 1280. On the baseline `412ee14`, the same Stack posts dialog focuses `INPUT[type=date]`.
- Cause: `OverlayHeader` puts Close first in the dialog's DOM and tab order. The dialog sets no initial focus, so focus goes to the first tabbable element. In `verify-alert-source-dialog.tsx`, `DialogContent` has `showCloseButton={false}` and no initial-focus target.
- Spec: H6b step 1 ("focus rules are shared and unchanged", EPIC-0005 F3); Accessibility "(r2) Permitted-use dialog: Initial focus on the date field"; feedback matrix "(r2) Dialog opened → focus to the date field". OQ5 accepted only that Close moves into the title row, not a focus change for Stack posts.
- Fix: give the date input the initial focus (for example `initialFocus={dateRef}` on the Base UI `DialogContent`/popup) for both lists. Keep focus return to the opener and the Feed URL focus after a first record, as they are now.
- Evidence: `p3-dlg-record-375.png`, `stackdlg-cand-375.png` vs `stackdlg-base-375.png` (harness log: `cand … focus BUTTON button Close`, `base … focus INPUT date`).

### B-2. BLOCKER[frontend-engineer]: Hiring post rows exceed the D8 budget of 7 lines at 375px

- Seen at 375 (lines counted on screen):
  - Typical row (1-line title, chips): title + Post / Not vetted / snippet ×2 / Posted + chips / from {feed} / Check this job = **7**. Within budget.
  - No matched technology: title + Post / Not vetted / snippet ×2 / Posted / No listed technology in the snippet / from {feed} / button = **8**.
  - 2-line title with 6 technologies: title ×2 / Post + Not vetted / snippet ×2 / Posted / chips +2 / from {feed} / button = **9**.
- Cause: the reused Stack posts meta (`StackPostRowBody`) wraps item by item, so date, chips or no-tech line, and source each take a line and later lines start with an orphaned "·". "Not vetted" also wraps under a 1-line title on most rows. Stack posts rows (no badge, no button) end up 2 lines shorter, so this only breaks D8 in the Hiring list.
- Spec: B4 "Row line exception (budget 3, approved D8): at 375 a row reaches title 2 + snippet 2 + meta 1–2 + action 1 = up to 7 lines"; owner-decisions D8 "Accept up to 7 lines". Measured meta is 2–3 lines; the spec allows 1–2, and the badge line is not in the budget at all. Worst-case table: "Chips … 4 chips then +{n}".
- Fix: keep the meta to at most 2 lines at 375 in Hiring rows. For example, put the date and the chips (or the no-tech line) on one line that wraps inline, put the source on the next, and drop separator dots that start a line. Let the kind and "Not vetted" badges count as the title's trailing line (inline after the title, wrapping together), so a 2-line title with badges stays within 2–3 lines. Target: 7 lines for the worst cases above. If the shared meta component changes, check that the Stack posts row does not get taller, and keep the 1280 layout as it is.
- Evidence: `p3-rows-375.png` (rows 1 and 4), `stackrow-cand-375.png` (Stack posts for comparison).

### No copy blockers

Every Phase 3 string on screen matches copy-deck r3: panel, recorded line, Update and its accessible name, dialog title, help, submit, toast, network error, feeds strings, remove strings, posts strings, row strings, empty states and `C-DATA-1`. The reused label "Verification date (Required)" stays, as the deck's r2 note for the Designer accepts.

## Non-blocking notes

- **N-1 (frontend).** At 375 the success toast "Checking the link…" from the row panel overlays the panel's result line for its duration (`p3-panel-result-1280.png` shows it at 1280 too). Toast placement is the app-wide default and the result line stays in the DOM, so this is not blocking.
- **N-2 (frontend).** After a removal, the "Hiring Alert feed added." toast from the earlier add was still stacked above "Hiring Alert feed removed." at 375. This is standard Sonner stacking; no change needed.
- **N-3 (designer, spec wording).** The Accessibility bullet "Dialogs. `ConfirmDialog` with `OverlayHeader`…" does not match the built remove dialog. That is the shared EPIC-0005 `ConfirmDialog`: an alert dialog with a centred title, no close button, initial focus on Cancel and Escape to close. It is the same in Stack posts and at baseline, and that pattern is correct for a destructive confirmation. The spec line should name only the permitted-use dialog; I will correct it in the next spec revision. No build change.
- **N-4 (frontend).** On the no-feeds empty state, "Go to hiring queries" focuses the "Hiring search links" heading at the top of the view. This works, but the scroll is short (the section is already above). It matches the spec.
- **N-5.** The Stack posts URL help still says "The queries are in Search links." This is the EPIC-0005 string and correct for that view. It is listed only to show it was checked.

## Blockers

- BLOCKER[frontend-engineer]: B-1. Initial focus in `VerifyAlertSourceDialog` must go to the date field for both lists (regression from the OverlayHeader swap). Spec H6b step 1; Accessibility "(r2) Permitted-use dialog".
- BLOCKER[frontend-engineer]: B-2. Hiring post rows at 375px must stay within 7 lines (D8). The meta currently takes 2–3 lines and the badges add their own line, giving 8–9 for no-tech and 2-line-title rows. Spec B4 "Row line exception".

Re-review scope after the fix: dialog open (Record, Update, Stack posts) at 375 and 1280; Hiring rows at 375 (typical, no-tech, 2-line title with 6 chips) and 1280; the Stack posts row at 375 if the shared meta changes.

## r1 re-check

Mode: Designer review re-check after repair wave 1. Candidate `epic-0007-p3` at HEAD `c8d6849`. The product fix is `09bca44`; `c8d6849` adds QA tests only. Baseline for Stack posts: `epic-0007-p1` at `412ee14`. Report checked: `.runs/epic-0007-p3/reports/frontend-fix.md`.

### TL;DR

- **B-1: resolved.** All three dialogs open with focus on the date field, at 375 and 1280, light and dark. Escape returns focus to the opener.
- **B-2: resolved for the cases it named.** A row with no technology and a row with a 2-line title and 6 technologies now take 7 lines at 375. The badges sit on the title's first line. Stack posts rows gain no line anywhere, and 4 of 7 test rows lose one.
- **New B-3, `BLOCKER[designer]`.** A Hiring row whose source label is long (the contract allows 60 characters) takes **8 lines** at 375, because its meta takes 3 lines. At 375 no layout fits the date, the chips and a 60-character source into 2 lines, so the gap is in my spec, not in the build. The fix is a spec change below, plus one small frontend change when the spec revision is approved.
- **Line-height ruling: accepted.** Rows that keep their line count are 4 to 12px taller (24px meta leading). This is not a blocker; reasons below.
- **Regression pass: no regressions.** Every Phase 3 state, the row panel, pagination and the Stack posts dialog look as they did in the first review, in light and dark.

### Method

Same harness as the first review: Vite on 5288 (candidate) and 5289 (baseline), `/v1` answered through MSW `getResponse` with each tree's own fakes, Chromium, `Africa/Lagos`, 375×667 and 1280×800, `eve-theme` light and dark. Rows were measured per part: title lines (height ÷ line height), the badge group's top compared with the title's top, meta lines (text rects grouped by vertical centre), snippet (clamp 2) and the button line. Seven test rows on both lists: A no technology; B 2-line title + 6 technologies; C a 60-character source label ("Frontend hiring in Lagos, Nairobi and Berlin (remote EMEA ok)") + 2 technologies; D 2-line title + no technology + long label + article; E 2-line title + 6 technologies + long label + article; F untitled + removed feed; G 1-word title. The QA gate's port 5199 was not used. Both servers were stopped. No product files or git state were changed. Screenshots: `.runs/epic-0007-p3/reports/design-shots/recheck-*` (80 files).

### B-1 verdict: Pass

| Dialog | 375 | 1280 | Dark | Escape returns to |
|---|---|---|---|---|
| Hiring, Record permitted use | `INPUT[type=date]` | `INPUT[type=date]` | same | Record permitted use |
| Hiring, Update (pre-filled 2026-10-21) | `INPUT[type=date]` | `INPUT[type=date]` | same | Update |
| Stack posts, Update verification | `INPUT[type=date]` | `INPUT[type=date]` | same | Update verification |
| Stack posts, Record verification | `INPUT[type=date]` | `INPUT[type=date]` | same | — |

This matches the baseline, which also focuses the date field. Shift+Tab from the date field reaches the header's Close, so Close is still reachable by keyboard. The layout is unchanged: title and Close on one row, divider, help, fields, pinned actions. Evidence: `recheck-dlg-record-375.png`, `recheck-dlg-record-375-dark.png`, `recheck-dlg-update-1280.png`, `recheck-stackdlg-cand-375.png` vs `recheck-stackdlg-base-375.png`.

### B-2 verdict: Pass for the named cases; long source label fails (B-3)

Hiring rows. Lines at 375 = title lines (the badges share the title's first line) + snippet 2 + meta lines + button 1:

| Row | 375 lines (title + snippet + meta + button) | 375 height | 1280 lines |
|---|---|---|---|
| A no technology | 2 + 2 + 2 + 1 = **7** | 194px | 4 |
| B 2-line title + 6 technologies (4 + "+2") | 2 + 2 + 2 + 1 = **7** | 194px | 5 |
| C long source label + 2 technologies | 2 + 2 + **3** + 1 = **8** | 218px | 4 |
| D 2-line title, no technology, long label | 2 + 2 + **3** + 1 = **8** | 218px | 5 |
| E 2-line title, 6 technologies, long label | 2 + 2 + **3** + 1 = **8** | 218px | 5 (meta 2) |
| F untitled + removed feed | 1 + 2 + 1 + 1 = 5 | 150px | 4 |
| G 1-word title | 1 + 2 + 2 + 1 = 6 | 173px | 4 |

- Badges: at 375 the "Post"/"Article" and "Not vetted" badges sit on the title's first line in every row (top offset 0), aligned right, and they never overlap. A title that would fit on one line alone now wraps beside the badges and can end in an ellipsis at 2 lines (row C: "Frontend Engineer (React)…"). This is the clamp working as specified; the full title is in the link's accessible name and opens on click.
- Meta: no line starts with "·", no "·" stands alone on a line, chips do not overlap, and no part overflows the row. The `Rss` icon stays with "from".
- 1280: the meta stays on 1 line except row E (60-character label + 6 chips, 2 lines, 5 lines in total). This is within the spec's 4 to 5. The action stays in the right column.
- Evidence: `recheck-rows-375.png`, `recheck-rows-375-dark.png`, `recheck-rows-1280.png`, `recheck-rows-1280-dark.png`.

Stack posts rows compared with the baseline (title + badge line + snippet 2 + meta):

| Row | 375 base → candidate | 1280 base → candidate |
|---|---|---|
| A no technology | 7 lines / 176px → 6 / 162px | 108 → 114px |
| B 2-line + 6 technologies | 8 / 198px → 7 / 182px | 154 → 158px |
| C long label | 7 / 174px → 7 / 186px (+12) | 110 → 114px |
| D | 9 / 214px → 8 / 206px | 152 → 158px |
| E | 9 / 216px → 8 / 206px | 154 → 158px |
| F | 5 / 110px → 5 / 114px (+4) | 110 → 114px |
| G | 5 / 131px → 5 / 137px (+6) | 109 → 113px |

No Stack posts row gains a line. On the baseline, lines started with orphaned "·" separators; on the candidate none do. Evidence: `recheck-stackrows-cand-375.png` vs `recheck-stackrows-base-375.png`, and the `-1280` pair.

### Line-height ruling: accepted

The meta's 24px leading makes rows that keep their line count 4 to 12px taller: +4 to +6px at 1280, and up to +12px at 375 for a 3-line meta. I accept this:

- The inline chips are `Badge` at 20px. With less than about 22px of leading, chips on a wrapped line would touch or overlap the line above. 24px is the nearest value on the 4px grid that avoids this.
- No row gains a line. Four of seven Stack posts rows at 375 lose one, so the list is shorter overall (−26px over the seven test rows at 375; +32px at 1280).
- The extra space falls inside rows that are already separated by hairlines. The ledger rhythm and the section spacing do not change, and both lists use the same meta.
- DESIGN.md sets the meta size (12.5px), not its leading. The 1.45 leading belongs to 13px secondary text without inline badges.

No change needed. If the meta ever drops inline badges, it should return to the secondary leading.

### B-3. BLOCKER[designer]: Hiring post rows with a long source label take 8 lines at 375 (D8 allows 7)

- Seen: rows C, D and E above. With a feed label of 60 characters (the contract maximum, `ALERT_FEED_LABEL_MAX`), the meta wraps to 3 lines at 375, so the row takes 8 lines. A 40-character label still fits.
- Why this is my finding, not Frontend's: at 375 the meta has about 343px per line. The date (~125px), 2 chips (~150px) and "from" + a 60-character label (~420px) add up to about 700px, more than two lines hold. The spec says "meta 1–2" and "Clamps cap each part", but it sets no clamp on the meta, and it carries over the EPIC-0005 rule "Meta wraps" for the source. The budget therefore cannot hold for the longest valid label. The build follows the spec.
- Fix (spec r3, then Frontend): below 1024px, clamp the Hiring row meta to 2 lines (`line-clamp-2`, `overflow-wrap:anywhere` as now). The source is the last part, so only the end of a long label is cut, with an ellipsis. The full label stays in the DOM for screen readers, and in full in "Your feeds". From 1024px nothing changes. The Stack posts row keeps its current meta, because it has no D8 budget and its long-label row is no taller than at baseline. Target after the fix: rows C, D and E take 7 lines at 375. Frontend should re-run the same seven rows.
- The other route is for the product owner to extend D8 to 8 lines for rows with a long label. I recommend the clamp, because it keeps the D8 rule exact and loses only the tail of the label, which the Candidate wrote.
- Evidence: `recheck-rows-375.png` (rows 3 to 5), measurements above.

### Regression pass: Pass

Viewed at 375 and 1280, light and dark: not recorded, recorded with no feeds, waiting, posts, global pause with and without a record (`recheck-p3-*.png`), the row panel open, the empty error, the LinkedIn warning, the result line, one panel at a time, Escape and Close focus return (`recheck-panel-*.png`), and pagination (page 2 focuses the Hiring posts h2; page 3 holds 20 rows). No horizontal overflow at either width. The text search for Operator, admin or shared-record wording found no matches. Copy is unchanged from the first review. The panel row at 375 shows the new meta wrapping inline ("· React TypeScript from / Frontend hiring") with the badges on the title's first line.

### Blockers (r1)

- B-1: resolved.
- B-2: resolved for the rows it named (no technology; 2-line title with 6 technologies).
- BLOCKER[designer]: B-3. The spec's D8 budget does not hold when the source label is 60 characters (8 lines at 375). I will issue design-spec r3 with a 2-line meta clamp for Hiring rows below 1024px. After that, Frontend implements the clamp and I re-check rows C, D and E at 375.

Cost: reporting_only. Estimate unavailable for this role. Actual cost unavailable for this Designer session.

## r2 re-check

Mode: Designer review re-check after repair wave 2. Candidate `epic-0007-p3` at HEAD `17c1a3a` (P3-B-3 meta clamp, P3-G-06 Feed URL focus). Rule checked: `design-spec.r3.md` item 1. Report checked: `.runs/epic-0007-p3/reports/frontend-fix-2.md`. Baseline for Stack posts: `epic-0007-p1` at `412ee14`.

### TL;DR

- **B-3: resolved.** At 375, rows C, D and E (60-character source label) take 7 lines, the same 194px as rows A and B. Only the source label is cut, with "…". The date and the chips are never cut. The full label stays in the DOM with no `aria-label` and no `title`.
- **Stack posts: unaffected.** No line clamp at any width. Its long-label rows have the same heights as in the r1 re-check.
- **1280: unclamped.** `-webkit-line-clamp: none`. Row E's meta takes 2 lines, as the r3 spec allows.
- **First-save focus (P3-G-06): Pass.** 30/30 at 375 and 50/50 at 1280 land on Feed URL, with the `GET hiring-feeds` refetch delayed by 0 to 400ms. One early miss came from an external dev-server reload, not from the app (see Method).
- **B-1 still holds; regression pass clean in light and dark.** No new blockers.

### Method

Same harness as before: Vite on 5288 (candidate) and 5289 (baseline), `/v1` answered by each tree's MSW fakes, Chromium, `Africa/Lagos`, 375×667 and 1280×800, light and dark. The same seven test rows A to G were used in both lists. The line count leaves out text hidden below a line clamp. New this round: for each meta part (date, technologies, source), whether any of its text sits below the clamped box. I did not open the frontend's `hiring-rows` preview scenario. My rows were built directly from the fakes and match its A to G definitions.

Shared worktree: during the run, Vite logged HMR updates to `hiring-post-list.tsx` and `hiring-alert-feeds-section.tsx` and several full page reloads from `packages/contracts/dist` rebuilds (22:33 to 22:39 WAT). These came from a concurrent session, most likely the QA gate r2, which was running vitest in the same worktree. HEAD stayed at `17c1a3a`, and no committed product file changed. The only working-tree change during the run was `apps/api/test/hiring-posts-security.int-spec.ts`, a test file outside the web app. One first-save sample that left focus on `<body>` was taken during one of these reloads: its request log shows a full app boot after Save, and the page's focus listener was gone. I discarded it and re-ran the row and focus checks after the reloads stopped; both passed. The QA gate's port 5199 was not used. Both servers were stopped. No product files or git state were changed. Screenshots: `.runs/epic-0007-p3/reports/design-shots/recheck2-*` (93 files).

### B-3 verdict: Pass

Hiring rows at 375 (lines = title, with the badges on its first line, + snippet 2 + visible meta lines + button):

| Row | Lines | Height | Meta clamp | Meta box | Date cut | Chips cut | Source cut |
|---|---|---|---|---|---|---|---|
| A no technology | 7 | 194px | 2 | 48px | no | no | no |
| B 2-line title + 6 technologies | 7 | 194px | 2 | 48px | no | no | no |
| C 60-character label + 2 technologies | **7** (was 8) | 194px | 2 | 48px | no | no | **yes**: "…(remote EMEA…" |
| D 2-line title, no technology, 60-character label | **7** (was 8) | 194px | 2 | 48px | no | no | **yes**: "…and Berli…" |
| E 2-line title, 6 technologies, 60-character label | **7** (was 8) | 194px | 2 | 48px | no | no | **yes**: "…Nairobi…" |
| F untitled + removed feed | 5 | 150px | 2 | 24px | no | no | no |
| G 1-word title | 6 | 173px | 2 | 48px | no | no | no |

- The ellipsis always falls inside the label, after the `Rss` icon and "from". No line starts with "·".
- The meta's and the source's text content still holds the full "from Frontend hiring in Lagos, Nairobi and Berlin (remote EMEA ok)". Neither has an `aria-label` or a `title`. This matches r3 item 1 (Accessibility).
- The same in dark: `recheck2-rows-375-dark.png`. Light: `recheck2-rows-375.png`.

At 1280 the Hiring meta is unclamped (`-webkit-line-clamp: none`): A, B, C, D, F and G take 1 meta line. E (60-character label + 6 chips) takes 2 meta lines, a 182px row, within r3's "1–2". The button stays in the right column. Evidence: `recheck2-rows-1280.png`, `recheck2-rows-1280-dark.png`.

### Stack posts long-label row: Pass (unaffected)

| Row | 375 now | r1 re-check | 1280 now | Clamp |
|---|---|---|---|---|
| C 60-character label | meta 3 lines, 186px | 186px | 114px | none |
| D | meta 3 lines, 206px | 206px | 158px | none |
| E | meta 3 lines, 206px | 206px | 158px | none |

The full label is visible, wrapping onto a third meta line, and nothing is cut. The other rows also match r1 to the pixel. Compared with the baseline, no row gains a line (deltas as in r1). Evidence: `recheck2-stackrows-cand-375.png` vs `recheck2-stackrows-base-375.png`, and the `-1280` pair.

### First-save focus (P3-G-06): Pass

Record permitted use from the not-recorded state, fill the basis, Save. The `GET /v1/stack-posts/hiring-feeds` refetch was delayed by the route handler, and focus was read after the delay plus 900 to 1,200ms.

| Width | Refetch delay | Runs | Focus |
|---|---|---|---|
| 375 | 0 / 60 / 400ms | 15 (1 dark per delay) | Feed URL (`INPUT[type=url]`, label "Feed URL") 15/15 |
| 375 | 0 / 30 / 60 / 90 / 150ms | 50 (half dark) | Feed URL 50/50 |
| 1280 | 0 / 30 / 60 / 90 / 150ms | 50 (half dark), after the reloads stopped | Feed URL 50/50 |

The toast "Permitted use saved." shows, the dialog closes, "0 of 10" and the register form render, and the Feed URL field has the focus ring. Evidence: `recheck2-firstsave-375-d400.png`, `recheck2-firstsave-1280-d60.png`, and `-dark` variants.

### B-1: still holds

All four dialogs open with focus on `INPUT[type=date]` at 375 and 1280, in light and dark: Hiring Record, Hiring Update (pre-filled 2026-10-21), Stack posts Update verification and Stack posts Record verification. The baseline dialogs do the same. Escape returns focus to the opener. Shift+Tab from the date field reaches Close. Evidence: `recheck2-dlg-*.png`, `recheck2-stackdlg-cand-*.png` vs `recheck2-stackdlg-base-*.png`.

### Regression pass: Pass

Viewed at 375 and 1280, light and dark: not recorded, recorded with no feeds, waiting, posts, paused with and without a record (`recheck2-p3-*.png`); row panel open, empty error, LinkedIn warning, one panel at a time, Escape and Close focus return (`recheck2-panel-*.png`); pagination (page 2 focuses the Hiring posts h2, page 3 holds 20 rows). No horizontal overflow at either width. The text search for Operator, admin or shared-record wording found no matches. Copy is unchanged.

### Blockers (r2)

- B-1: resolved (still holds).
- B-2: resolved.
- B-3: resolved.
- No new blockers. Design review [6b] for Phase 3 passes at `17c1a3a`.

Cost: reporting_only. Estimate unavailable for this role. Actual cost unavailable for this Designer session.
