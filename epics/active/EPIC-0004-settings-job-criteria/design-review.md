# EPIC-0004 Design review: Job criteria

Review mode, against `design-spec.md`, `copy-deck.md` (r1), `frontend-spec.md` and `DESIGN.md`. Candidate: branch `epic-0004/job-criteria` with uncommitted frontend changes. Build: `apps/web` Vite dev server on port 5791, with `API_PROXY_TARGET` pointed at a throwaway stub on port 4790. The stub returned bodies shaped like `api-contract.md` v1.12.0, and its fixtures were switched per state. Both processes were stopped after the review. Screenshots: `/var/folders/85/_62w7s6936v3_66s0tjcs_kr0000gn/T/kilo/epic-0004-run/reports/` (`R/` below).

Stub limits: the stub doesn't recompute `technologiesNotChecked` or `inCriteria` after criteria change, so the detail page with the criterion off was checked for layout only. The Gherkin-level hidden-label rule (AC 3.6) depends on server values and belongs to QA.

### Screens reviewed

| Screen | States | Widths | Screenshot paths |
|---|---|---|---|
| Settings, Job criteria | default (migrated 70, empty lists, `C-JC-TECH-OFF`) | 1280, 375 | `R/01-settings-default-1280.png`, `R/10-settings-default-375.png` (stored values, 40-char chip) |
| Settings, Job criteria | client validation: Match "abc"/"101"/"0", entry with `$`, 41 chars, empty, Cyrillic | 1280, 375 | `R/02-settings-validation-1280.png`, `R/11-settings-validation-375.png` |
| Settings, Job criteria | duplicate "ReactJS" against "React" in the other list | 1280, 375 | `R/03-settings-duplicate-reactjs-1280.png`, `R/12-settings-duplicate-375.png` |
| Settings, Job criteria | 20-entry list, 21st add refused | 1280 | `R/06-settings-20-entries-full-1280.png` |
| Settings, Job criteria | saving (spinner, read-only, chip × `aria-disabled`) | 1280, 375 | `R/04-settings-saving-1280.png`, `R/13-settings-saving-375.png` |
| Settings, Job criteria | saved toast | 1280, 375 | `R/05-settings-saved-toast-1280.png`, `R/14-settings-saved-toast-375.png` |
| Settings, Job criteria | server 400 `duplicate_entry` at a position; server 400 on Match | 1280, 375 | `R/07-settings-server-dup-1280.png`, `R/08-settings-server-match-1280.png`, `R/15-settings-server-dup-375.png` |
| Settings, Job criteria | API error alert (403 CSRF, 500) | 1280, 375 | `R/09-settings-api-error-1280.png`, `R/16-settings-api-error-375.png` |
| Settings | errors cleared after fix; loading skeleton; load error | 375, 1280 | `R/17-settings-errors-cleared-375.png`, `R/18-settings-loading-375.png`, `R/18-settings-loading-1280.png`, `R/19-settings-load-error-1280.png` |
| Postings, Ranked | "Technologies not checked" on a ranked row (with Unverified label) | 1280, 375 | `R/20-postings-ranked-1280.png`, `R/20-postings-ranked-375.png` |
| Postings, Skipped and excluded | `C-JC-SKIP-WEAK` (60%/70%, 2%/85% worst case), `C-JC-SKIP-TECH` | 1280, 375 | `R/21-postings-skipped-1280.png`, `R/21-postings-skipped-375.png` |
| Postings, Ranked empty (AC 6.3) | criteria empty state + link; link lands on Settings | 1280, 375 | `R/22-postings-criteria-empty-1280.png`, `R/22-postings-criteria-empty-375.png`, `R/23-empty-link-lands-settings-1280.png`, `R/23-empty-link-lands-settings-375.png` |
| Posting detail, Technologies mentioned | 16 items collapsed/expanded, 3 matched sorted first, summary line | 1280, 375 | `R/30-…`, `R/31-…`, `R/32-detail-page-full-1280.png`, `R/32-detail-page-full-375.png` |
| Posting detail, Technologies mentioned | not checked (`null`, criterion on), none found (`[]`), none in criteria, skipped reason alert | 1280, 375 | `R/33-detail-p1-*.png`, `R/33-detail-p3-*.png`, `R/33-detail-p4-*.png`, `R/34-detail-skipped-reason-*.png`, `R/35-detail-tech-criterion-off-375.png` |

### Findings

BLOCKER[frontend-engineer]: Settings, arriving from the Ranked empty-state link "Change job criteria" (`/settings#job-criteria`), 1280 and 375. The page scrolls the section into view, but focus stays on `<body>`; the measured `document.activeElement` was `BODY`. Design-spec J5 step 5 and Accessibility "Landmarks" require focus on the section heading (`tabIndex=-1`, already rendered by `headingProps`). A keyboard or screen-reader user lands at the top of the document with no announcement of where they are. Fix: once `useScrollToHash` is ready, focus the target section's `tabIndex=-1` heading with `{ preventScroll: true }`, after the scroll. Doing this inside `useScrollToHash` also fixes `#contact`, which behaves the same way today. Add a test that asserts `toHaveFocus()` on the "Job criteria" heading after following the link. Evidence: `R/23-empty-link-lands-settings-1280.png`, `R/23-empty-link-lands-settings-375.png`.

BLOCKER[designer]: Settings, save fails with `500 internal_error`, 1280 and 375. The alert above Save reads only "Something went wrong.". The spec (J2 step 4) and deck `C-JC-SAVE-ERR-API` render any API `message` verbatim, and keep `C-JC-SAVE-ERR-NET` for responses with no message. The contract always sends a message on 500, so the deck's recovery copy can never appear for the most likely save failure. "Something went wrong." states no cause, gives no next action, and doesn't confirm that nothing was stored (AC 1.3), so it breaks the deck's own error rule ("cause, then the action that fixes it"). The frontend follows the spec as written, so the fault is in the spec. Fix (spec r1): render `C-JC-SAVE-ERR-API` verbatim only for 4xx. For 5xx and network errors show `C-JC-SAVE-ERR-NET` "Couldn't save your job criteria. Nothing changed. Try again." The CSRF and unauthenticated messages stay verbatim. Gherkin and the frontend follow after r1. Evidence: `R/16-settings-api-error-375.png`. Contrast `R/09-settings-api-error-1280.png`, where the 403 message is actionable.

NIT (frontend-engineer): Settings, saved toast, 375. The bottom-centred Sonner toast covers the Save button and the last chip row for its full duration. In `R/15-settings-server-dup-375.png`, a toast from the earlier save still covered Save while the next attempt's error was showing. Built app-wide toast behaviour, not new in this epic. Consider `offset`/`mobileOffset` so toasts clear the Settings sticky action area. Evidence: `R/14-settings-saved-toast-375.png`.

NIT (designer): Postings, Ranked row, 1280 and 375. "Technologies not checked" (outline, `CircleDashed`) sits next to "Unverified: hours" (warning, also `CircleDashed`). The tones differ, but the same icon on two adjacent labels with close meanings ("not examined" vs "not confirmed") weakens the icon as a signal. Consider `ScanSearch` or `CircleHelp` for not-checked in spec r1. Evidence: `R/20-postings-ranked-1280.png`, `R/20-postings-ranked-375.png`.

NIT (frontend-engineer): Posting detail, "Show all 16" ghost button, both widths. The ghost button's horizontal padding indents its label about 10px from the list's left edge, so it doesn't align with the row names above it. "Show full posting" uses the same pattern, so this only needs to match whatever that does. Evidence: `R/30-detail-tech-collapsed-1280.png`.

Checked and matching spec, no finding:

- Section order (Location and work authorization, Job criteria, Contact details, Monthly cost). Split layout at 1280 and stacked at 375. Match input with `%` addon, `type="text" inputmode="numeric"`. Counter "n of 20" on the legend line. Add stays beside the input at 375. Save is full width under 640px. No horizontal overflow (`scrollWidth` 375).
- All deck strings match byte for byte: section copy, helpers, placeholders, `C-JC-LIST-EMPTY`, `C-JC-TECH-OFF`, "Save changes", "Saving…", "Saved.", the four entry errors, "Already in your list.", `C-JC-ERR-DUP-SERVER`, both skip lines, the empty state, all detail strings, and `C-JC-TECH-NOTCHECKED-BODY`.
- Validation:
  - Match errors only on Save, focuses the field, sets `aria-invalid` and `aria-describedby` to the error, and clears once fixed.
  - Entry errors appear on add, keep the refused text, clear on edit, and the input is linked to its error.
  - Alias duplicates across lists are refused at add time ("ReactJS" against "React").
  - The 21st entry is refused while the input stays enabled.
  - Cyrillic plus `?` is refused with `C-JC-ERR-CHARS`.
- Server field errors: Match maps to the Match field. `frameworks` position 2 marks that chip's × with `aria-invalid`, shows the named-entry error under the list and moves focus to that ×. The 403 alert takes focus.
- Saving: `aria-busy` on the button and the form, inputs read-only, chip × `aria-disabled` but still focusable. A double activation sent one PUT. Focus stays on Save after success.
- Keyboard: Backspace in an empty input moves focus to the last chip ×. Removing a chip moves focus to the previous chip. The live region announced "Added Next.js to Frameworks. 2 of 20.". Chip × is 24×24 on fine pointers and 40px on coarse pointers.
- Postings:
  - The not-checked badge appears on ranked rows only and wraps under the Match line on cards.
  - Skip reason lines use the existing muted style; the worst case (1 of 37, 2%) wraps cleanly.
  - The AC 6.3 empty state uses `QuietEmpty`, with the outline link stacked at 375 and in a row at 1280. "Check link" stays the only filled button.
- Posting detail:
  - The section sits after Match in the left column. Matched rows sort first. `aria-label` "{name}, in your criteria". sr-only "From the posting:". Quotes are clamped to 4 lines.
  - "Show all {n}" has `aria-expanded` and `aria-controls`. Summary line and "Change job criteria" action present. The 1280 row grid matches the Eligibility rows.
  - Not-checked uses `SectionNote` with an outline badge. `[]` shows "None found in the posting.". The skipped reason alert shows the numbered line.
- The loading skeleton has a Job criteria block of matching shape. The load error uses `LoadErrorAlert`.

### TL;DR

- 1 frontend blocker: following "Change job criteria" scrolls to the section but doesn't focus its heading (J5.5). Fix in `useScrollToHash`.
- 1 designer blocker: 500 save failures show "Something went wrong." verbatim. Spec r1 will route 5xx and network errors to `C-JC-SAVE-ERR-NET`.
- Every other state viewed at 375 and 1280 matches the blueprint, feedback matrix, deck strings and accessibility rules, including alias duplicates, the 20-entry limit, server field errors on chips, saving and the toast.
- NITs: the toast covers Save at 375; the not-checked badge reuses the Unverified icon; "Show all" is misaligned.
- Without Release Manager, this review reports blockers only and makes no release verdict.
