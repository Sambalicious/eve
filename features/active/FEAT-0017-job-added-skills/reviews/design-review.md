# FEAT-0017 Design review [6b]

Verdict: **CHANGES REQUIRED** (2 blockers, 5 notes).

Candidate: `feat-0017/job-added-skills` at `7943c6a9` (the tip named in the brief, "1af…", does not exist in this
checkout; `7943c6a9` is the branch tip, with the QA gate and repair wave 1 docs). Build run from this worktree with
`EVE_PREVIEW=1`, Vite on **port 5198**, not 5199: 5199 was already held by another thread's server
(`t3-8ac17ebe…/apps/web`), which is a different checkout, so it was left alone. `packages/contracts` had to be built
(`dist` is gitignored) to start the app. Design inputs: `design-spec.r1.md`, `copy-deck.md` (+ Addendum r1),
`run-brief.md` OD-1..19.

## Screens reviewed

Screenshots were captured during review and are shown in the PR description, not committed. `-dark` is the app default; light was checked on E1 only.

| Screen | States | Widths | Screenshots |
|---|---|---|---|
| Application detail, E1 | stale notice, lift panel (confirmation cleared), ATS ticks, Added list, Match panel, light and dark | 375, 1280 | `375-e1-dark`, `375-e1-tick-dark`, `375-e1-ticked-viewport-dark`, `375-e1-light`, `375-e1-added-light`, `1280-e1-dark`, `1280-e1-light` |
| Add a fact form | open, empty-submit errors (3 inline, focus to first) | 375 | `375-form-open-dark`, `375-form-errors-dark` |
| E2 fresh lift, E3 confirmed, E9 busy | copy read from the DOM, full-page captured | 375, 1280 | `375/1280-e2-dark`, `-e3-dark`, `-e9-dark` |
| Frozen (E8) | read-only, no ticks/lift, C-AF-13, C-AF-34, C-AF-36 | 375, 1280 | `375/1280-e8-dark` |
| No ATS result, no role | empty state, C-AF-43 with `/profile` link, ticks stay | 375, 1280 | `375/1280-no-ats-dark`, `-no-role-dark`, `375-no-role-form-dark` |
| Limit (10 of 10) | C-AF-55 under count, form still opens | 375, 1280 | `375/1280-limit-dark`, `375-limit-form-dark` |
| Blocked alert | C-AF-44 button, opens form, C-AF-41, focus in text, C-AF-69 announced | 375, 1280 | `375-blocked-before-dark`, `375-blocked-after-dark`, `1280-blocked-dark` |
| Activation Gate sample | "Added skills used" badge, read-only list, edit link, C-AF-88 | 375 | `375-sample-dark` |
| Flag off | today's ATS card, no Added section | 375, 1280 | `375/1280-flag-off-dark` |

No horizontal scroll at 375 or 1280 (`scrollWidth` equals `clientWidth` on E1, sample, E9, E2, E3, no-role).

## Findings

**BLOCKER[frontend]: Added section, form, 375 and 1280, keyboard: Cancel and Escape drop focus to the page body**
(`apps/web/src/features/added-facts/ui/added-facts-section.tsx:77-80`, `closeForm`). Design spec "Focus" and
"Interaction patterns": after Cancel, focus returns to the control that opened the form (Escape is Cancel when nothing
was typed, `added-fact-form.tsx:102-107`). Observed: open "Add a fact", Escape, `document.activeElement` is `BODY`.
A keyboard user restarts from the top of a very long page. Save paths are fine (`focusRow`, alert button at :109).
Fix: `closeForm` takes the opener and refocuses it (`#added-facts-add`; the row's "Edit" or "Add a sentence" button
for row forms; `#document-blocked-add-fact` for the alert entry), in a `requestAnimationFrame` as `focusRow` does.
Evidence: scripted Escape on E1 (no screenshot, a focus fact).

**BLOCKER[frontend]: ATS card, per-term "Also add to my Career Profile" checkbox, 375 and 1280: accessible name omits the visible label**
(`apps/web/src/features/added-facts/model/copy.ts:23`, used at `ats-score-card.tsx:143`; deck C-AF-7). Ruling on
deviation 2. The name is "Also add design systems to my Career Profile"; the visible label is "Also add to my Career
Profile (needs your approval)". The name does not contain the visible text, so WCAG 2.5.3 Label in Name fails for
voice-control users ("click Also add to my Career Profile" does not match), and the "(needs your approval)" warning is
absent from the name. The deck's note ("this name contains it") is wrong, and `design-spec.r1.md` "Labels in names"
requires visible label first. Fix: name = the visible label text exactly (C-AF-6), with the term as description:
`aria-label` removed, term supplied via `aria-describedby` to a sr-only `{term}` node, or the name "Also add to my
Career Profile (needs your approval), {term}". C-AF-7 should then be re-keyed by the Copywriter; do not widen the
sentence into the middle of the visible phrase. Evidence: `375-e1-ticked-viewport-dark.png`; snapshot name
`checkbox "Also add design systems to my Career Profile"`.

NOTE: **Touch targets, 375.** Row actions (Edit, Remove, Add a sentence), "Add a fact" and the blocked-alert button
measure 28px tall, "Add a fact about {term}" 28px, tick rows about 44px. The spec asks 40 to 44px on coarse pointers.
The headless browser reports a fine pointer, so coarse sizing could not be measured; the same 28px `sm` button is used
across the app (Record Outcome, Write). Confirm on a coarse-pointer device or emulation before release; if it stays
28px, the 8px spacing rule still holds. Owner frontend. No fix required from this review alone.

NOTE: **Blocked alert, "Add a fact about {term}", 375.** It renders as plain red text with no border or fill, inside
a red alert. It reads as a label, not a button (`375-blocked-before-dark.png`). It is reachable, has the right name
(`Add a fact about Storybook`) and works (focus to the textarea, helper C-AF-41, live message C-AF-69). Suggest the
ghost button's hover and focus ring stay, plus an underline or leading icon so it reads as actionable.
Owner frontend. Not blocking.

NOTE: **ATS card, stale line C-AF-15, 375 and 1280.** "This score is from before your added facts." is the last line
of the card, after the "Added for this job" summary and Manage link. The blueprint puts it directly under the score.
Move it under the "ATS match 62%" line. Owner frontend.

NOTE: **Limit state, live region.** At 10 of 10 the C-AF-55 line is a static paragraph and the live region is empty
when the form opens, so a screen-reader user hears no limit message until a save is refused. Spec: "announced once".
Make C-AF-55 `role="status"` or send it to the section live region on open. Owner frontend.

NOTE: **No-role state, Added section.** With the form open (C-AF-43 plus the link) the empty-state note "Nothing added
yet…" still shows below it, and the replaced form has no text field to take focus. Hide the empty note while the form
is open, or accept. Owner frontend.

## Deviation rulings

1. **"Add a fact" enabled at the 10-sentence limit (`074fb8e0`): ACCEPT.** The form opens with C-AF-55 already shown
   above it, so the limit is stated before any typing, and the refusal at save is real and inline. This is better than
   `aria-disabled` with no way to read the reason from the control. Record it as an amendment of `design-spec.r1.md`
   (feedback matrix row "One-liner limit reached") rather than a defect. Keep the live-region note above.
2. **Profile checkbox name is C-AF-7 only: REQUIRE CHANGE.** See the second blocker.
3. **Outreach record keeps the blocked-sentence text: OUT OF SCOPE for FEAT-0017.** OD-10: outreach keeps the Career
   Profile only and stores its own record; the added fact never enters outreach, and the blocked-alert action only
   adds a fact, it does not edit past outreach. "Removed everywhere" in the gherkin should read "removed from this
   feature's surfaces"; log the stored-text retention as a FEAT-0014 follow-up. Gherkin wording fix: spec-writer.
4. **Tick checkbox name stray space ("Figma , I have used this"): not re-reported**, as instructed. Also visible on the
   other rows ("design systems , I have used this").

## Verified, no finding

- ATS card: heading C-AF-1 with count, C-AF-2, C-AF-3, tick rows, per-row profile checkbox only under a ticked row,
  "Add 1 skill to this job" and "Clear ticks" appear on tick, announcement "1 term ticked" in the live region,
  C-AF-10/12 summary and link, frozen line C-AF-13. Copy matches the deck exactly.
- Added section: C-AF-16/17/18/19, kind labels with icon and text, role meta, usage meta, profile marker, C-AF-37 under
  Remove, C-AF-36 note; row buttons carry "Edit, {fact}" and "Remove, {fact}" names (visible label first).
- Form: title, label, helper (one example), count, role select with placeholder, C-AF-3 and C-AF-6 checkboxes,
  inline `role=alert` errors C-AF-50, "Choose a role.", "Tick the box to say you have done this.", focus to the first
  invalid field, "Add fact" and "Cancel".
- Stale notice C-AF-60 and C-AF-61 above Generate again; lift panel C-AF-62/63/80/81 with a disabled button, the stale
  reason C-AF-67 and the voided notice C-AF-68 (E1, E2); confirmed line C-AF-66 (E3); busy line C-AF-35 (E9).
- Sample: badge "Added skills used", heading C-AF-86, link C-AF-87, voided line C-AF-88, both Match numbers and C-AF-83.
- Light mode on E1 renders without clipping; no horizontal scroll.

## Not covered

The eight new error codes were not each triggered from the UI: only the form field errors (empty text, role, affirmation)
were exercised. List-level and conflict alerts (C-AF-51/52/57/58) have no preview scenario that forces them and are
covered by the authored e2e; I did not review their rendering. E2, E3, E9 and frozen were read from DOM text and
full-page captures, not inspected pixel by pixel. Contrast was judged by eye in dark and light, not measured.
Coarse-pointer target sizes and 320 px reflow were not measured. Edit and Add a sentence row forms were not opened.

## TL;DR

- CHANGES REQUIRED: 2 blockers (focus lost on Cancel and Escape; profile checkbox name fails Label in Name), 5 notes.
- Copy matches the deck on every slot checked; the build follows the spec's layout, placement and states.
- Ruling: limit behaviour accepted (amend the spec); outreach text out of scope; checkbox name must change.
- Both blockers are small frontend edits; a re-review of the focus path and the checkbox name is enough.
- Port 5198 used because 5199 belongs to another thread; the dev server is stopped.
