# Design re-review r1: EPIC-0010 pasted job descriptions

Mode: review, run `epic-0010-b`. Candidate: the integrated branch in `job-assistant-worktrees/epic-0010` at `e544f1c3`, served with `EVE_PREVIEW=1 vite --port 5199` on MSW mocks.

Judged against:
- `design-spec.r2.md`, including DR-03 and DR-04
- `copy-deck.r1.md`
- `DESIGN.md`

Screenshot directory (abbreviated as `R/` below): `/private/tmp/claude-501/-Users-sambalicious-Desktop-codes-job-assistant/3e0c10ec-9e29-4927-8b24-60cd9a218d5b/scratchpad/design-review/r1/`.

Some full-page captures show the sticky app header in the middle of the image. That comes from Playwright stitching the page together, not from the app.

**Verdict: PASS. No blockers.**
- All 4 DR findings are fixed at both widths.
- P2 is fixed.
- P3 is implemented, but its motion is weak; see polish item 1.
- The two states that had no fixture before now render to spec, as does dark mode.
- Two items could not be shown with the mocks: the ATS score card on a pasted Application, and the C-PD-26 network/5xx toast. Check both at integration.

## Results per item

| Item | Result | Evidence |
|---|---|---|
| **DR-01** Focus stays on send after C-PD-33, C-PD-34 and C-PD-28 | **Fixed.** `activeElement` is the "Check this job" button after all three outcomes, at 375 and 1280, on `/postings`. It is also on that button after C-PD-33 on the Hiring Check this job form. | `R/dr01-alreadypasted-{375,1280}.png`, `R/dr01-hasapp-*`, `R/dr01-stillchecking-*`, plus the focus log |
| **DR-02** Over the limit, send is visibly unavailable but still focusable | **Fixed.** The button has `aria-disabled="true"` and `data-disabled`, renders at opacity 0.5, and is not natively disabled. It keeps its focus ring, and `aria-describedby` points to the C-PD-22 error. Pressing Enter on it sends nothing: focus stays on send and the error stays. | `R/dr02-overlimit-{375,1280}.png` |
| **DR-03** No "Answers used" card when `manualOnly` | **Fixed.** The text "Answers used" appears 0 times on the pasted Application. The manual-only notice, the warning and the documents viewer are unchanged. | `R/dr03-app-{375,1280}.png`, `R/dark-app-375-dark.png` |
| **DR-04** Empty Application System cell when `applyUrl` is null | **Fixed.** The cell is empty with no placeholder. A pasted posting with a link still shows `linkedin.com`. | `R/dr04-list-1280.png` |
| **P2** Hiring row label | **Fixed.** The visible label is "Application link (Optional)". The accessible name still carries the post name, because the label holds a hidden span ("Application link for A Frontend Engineer (React)"). | `R/p2-rowlabel-{375,1280}.png` |
| **P3** Close animation | **Implemented, weak.** An inert copy of the panel fades out over 150ms. There is no exit copy under reduced motion, which is correct. But the copy keeps its full height while it fades: at 375px, a blank area about 550px tall sits under the toggle, then the help line and the content below jump up. Not a blocker; see polish item 1. | `R/p3-exit-40ms-375.png` |
| **Skipped pasted posting, no Application** (`…0006`) | **Correct.** "Prepare documents" is filled, full width at 375 and right-aligned at 1280. The warning uses the warning icon and tone, then the reason line, then C-PD-43 as the last line. | `R/skipped-noapp-{375,1280}.png`, `-dark` |
| **Excluded pasted posting, no Application** (`…0007`) | **Correct.** "Prepare documents" is shown. The destructive warning shows C-PD-42, then C-PD-44 "It breaks these rules:", then the rule list (Sponsorship), then C-PD-43. In code, the button's `aria-describedby` points to the warning title id. | `R/excluded-noapp-{375,1280}.png`, `-dark` |
| **ATS card on a pasted Application** | **Not viewable.** Every preview fixture has `ats: null`. A code check found no pasted or `manualOnly` condition around it: `documents-viewer.tsx` renders `AtsScoreCard` whenever `document.ats` is present, which is the unchanged path the spec asks for. Check it at integration with a real score. | none (no fixture) |
| **Dark mode** (paste panel, alerts, badges, warning panels, lists) | **Correct.** Contrast holds on all of these: the C-PD-27 destructive alert and invalid-field rings, the over-limit counter, the Pasted, Manual Application and "Pasted, manual only" badges, both warning panels, the manual-only notice and the result line. No colour is hard-coded. | `R/dark-alert-unreadable-*`, `R/dark-overlimit-*`, `R/dark-result-*`, `R/dark-list-*`, `R/dark-excluded-withapp-*`, `R/dark-app-*`, `R/*-noapp-*-dark.png` |
| **C-PD-26 network/5xx toast** | **Not verified.** The preview mocks have no network-failure trigger for a paste. | — |
| **P1 "(Optional)"** | **Not a defect.** It renders the deck's C-PD-3 string ("Optional") inside parentheses. The only difference from the older "(optional)" on the Hiring feed form is the capital letter. No `BLOCKER[copywriter]`. | — |

## Blockers

None.

## Non-blocking polish (3)

1. **P3 exit motion keeps the panel's height.**
   - Problem: the inert copy fades out but keeps its full height. Users see a blank area below the toggle (about 550px at 375), then the content below snaps up after 150ms. The spec's Motion section asks for "height and opacity". The visible link label also disappears at once while the fields below are still fading.
   - Fix: animate the height too, for example a `grid-template-rows: 1fr → 0fr` wrapper over 150ms. Or drop the exit copy and close at once; an instant close reads better than a fade followed by a jump.
   - Owner: frontend-engineer.
2. **Gap before the warning's last line.** In the skipped warning panel, on posting detail and on Application detail, the space between the reason line and the C-PD-43 / C-PD-63 line is about 20px. That is visibly larger than the gap after the excluded panel's rule list (`R/skipped-noapp-1280.png` vs `R/excluded-noapp-1280.png`). Match the two gaps (`gap-1.5`, no paragraph margin).
3. **The ATS card and the network toast are still unviewed.** Add a preview fixture with an `ats` score on a pasted Application, and a paste-failure trigger, so the next review can see both.

## TL;DR

- **PASS, no blockers.**
- DR-01 and DR-02: focus stays on send after C-PD-33, C-PD-34 and C-PD-28. Over the limit, send is dimmed but focusable, and pressing it does nothing.
- DR-03 and DR-04: no "Answers used" card on manual-only Applications, and an empty Application System cell when there is no link. P2: the row label is now short.
- New fixtures: skipped and excluded pasted postings with no Application show "Prepare documents" and C-PD-43 correctly. Dark mode is clean.
- Polish: the P3 exit fades without collapsing its height (a blank area, then a jump), and the skipped warning has a larger gap before its last line. The ATS card and the C-PD-26 toast could not be shown with the mocks; check them at integration.
