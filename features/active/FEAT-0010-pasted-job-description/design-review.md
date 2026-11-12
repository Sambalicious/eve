# Design review: EPIC-0010 pasted job descriptions

Mode: review. This review covers both the mid-task preview and step [6b], on the MSW mocks before integration. Candidate: `epic-0010/fe` at `00bf268b` (worktree `job-assistant-worktrees/epic-0010-fe`), served with `EVE_PREVIEW=1 vite --port 5199`. Judged against `design-spec.r1.md`, `copy-deck.r1.md` (byte-exact) and `DESIGN.md`. The mocks show layout, hierarchy, feedback, copy placement and responsiveness. They are not evidence of backend behaviour.

Screenshot directory (abbreviated as `S/` below): `/private/tmp/claude-501/-Users-sambalicious-Desktop-codes-job-assistant/3e0c10ec-9e29-4927-8b24-60cd9a218d5b/scratchpad/design-review/shots/`. Every file ends in `-375.png` or `-1280.png`. Some full-page captures show the sticky app header in the middle of the image. That comes from Playwright stitching the page together, not from the app.

**Verdict: CHANGES REQUIRED.** 2 `BLOCKER[frontend-engineer]` and 2 `BLOCKER[designer]` findings, all small. Everything else matches the spec. Every rendered C-PD string I checked matches the copy deck byte for byte, including the 4 changed Hiring help strings.

## Screens reviewed

| Screen | States | Widths | Screenshots (`S/…`) |
|---|---|---|---|
| Paste form, `add`, `/postings` | closed; open; blank send (C-PD-20); short + names missing (C-PD-21/23/24); over limit (C-PD-22, counter red); focus on send while over the limit; names > 200 (C-PD-25/25b); non-ATS link without names (server field errors); C-PD-27 alert; C-PD-28 alert; results C-PD-38, 31, 30, 33, 32, 36, 37, 34+35 | 375, 1280 | `postings-closed`, `postings-open`, `postings-err-blank`, `postings-err-short-names`, `postings-err-overlimit`, `postings-overlimit-sendfocus`, `postings-err-names-long`, `postings-err-nonats-names`, `postings-alert-unreadable`, `postings-alert-stillchecking`, `postings-result-{lookupfailed,employerpage,stored,alreadypasted,replaced,costpause,invitee,hasapp}` |
| Paste form, Home `/dashboard` | closed, open | 375, 1280 | `home-closed`, `home-open` |
| Paste form, `check`, Hiring Check this job | the same state set as `/postings`; link-only LinkedIn warning with the updated C-HP-LI-WARN | 375, 1280 | `hiring-page`, `hiring-*` (same suffixes), `hiring-linkedin-warning` |
| Hiring post row Check panel | open (outline submit, focus on the textarea); Escape returns focus to the row button | 375, 1280 | `hiringrows-page`, `hiringrow-open`, `hiringrow-err` |
| Posting detail, pasted | ranked (with `<script>`/`**bold**` shown as literal text), skipped, excluded (long title, 2 violated rules), checking, with a LinkedIn link | 375, 1280 | `posting-{ranked,skipped,excluded,checking,linked}` |
| Application detail, pasted | no link + skipped warning; excluded warning + long title | 375, 1280 | `app-nolink`, `app-excluded` |
| Lists | Job Postings Ranked, Skipped and All; Applications; Documents | 375, 1280 | `postings-closed`, `list-postings-{Skipped,All}`, `list-applications`, `list-documents` |

States I could not show with the mocks are listed under Coverage gaps.

## Findings

Ordered by severity.

### F1 (high, a11y). Focus drops to `<body>` after the form keeps its values

BLOCKER[frontend-engineer]: Paste form, all placements (`add`, `check`, Hiring row), results `already_pasted` (C-PD-33) and `unchanged_has_application` (C-PD-34), and the alert `posting_still_checking` (C-PD-28), at 375 and 1280.

- **Expected:** spec B1 and Interaction patterns say "focus stays on send". The B5 network/5xx toast has the same rule.
- **Actual:** `document.activeElement` is `BODY` after each of these outcomes, in all 6 runs. Keyboard and screen-reader users lose their place in the form.
- **Cause:** the send button in `paste-job-link-form.tsx` uses `disabled={isPasting}`. The native `disabled` attribute blurs the button while the request is pending, so `sendRef.current?.focus()` runs while the button is still disabled and does nothing.
- **Fix:** pass `focusableWhenDisabled` to the send `Button`, the pattern `shared/ui/button.tsx` documents for "focus stays put while a request is pending". Alternatively, move focus after `isPasting` clears. Add a test asserting focus is on send after C-PD-33, C-PD-34 and C-PD-28.
- **Evidence:** the focus log from my capture scripts for `postings-result-alreadypasted`, `postings-result-hasapp`, `postings-alert-stillchecking`, `hiring-result-alreadypasted` and `hiring-alert-stillchecking` (both widths).

### F2 (medium). Over the limit, the send button still looks available

BLOCKER[frontend-engineer]: Paste form, over-limit state (description over 30,000 characters), at 375 and 1280.

- **Expected:** spec F6 and Gherkin PD-1.3 say the send action is "unavailable". The button is `aria-disabled="true"` but still focusable.
- **Actual:** the button has `aria-disabled` and `aria-describedby`, and clicking it does nothing, which is correct. But it renders as a full-strength filled cobalt button. A hand-set `aria-disabled` gets no `data-disabled`, so the Button primitive does not dim it, as its own comment notes. A sighted user sees a working button that does nothing when clicked.
- **Fix:** render the send button with `disabled={isPasting || overLimit}` together with `focusableWhenDisabled`. That gives `aria-disabled` plus the `data-disabled` dimmed look, keeps the button focusable, and resolves F1 in the same change. Keep the `aria-describedby` to the C-PD-22 error.
- **Evidence:** `S/postings-overlimit-sendfocus-375.png`, `S/hiring-overlimit-sendfocus-1280.png`.

### F3 (medium). "Answers used" contradicts the manual-only notice on a pasted Application

BLOCKER[designer]: Application detail, pasted (`manualOnly`), any state, at 375 and 1280.

- **Problem:** the existing "Answers used" card says "The form hasn't been read yet; it's read at the next 09:00 run." On a pasted, manual-only Application, Eve never reads or fills a form, and the C-PD-60 notice just above says "Eve never sends this one." The spec's B3 reading order and inventory never mention this card, so the build renders it unchanged.
- **Exact fix (spec r2, B3):** hide the Answers used card when `manualOnly` is true, the same way the queue, sample and approve controls are hidden. No new copy slot is needed. Frontend then implements it.
- **Evidence:** `S/app-nolink-375.png` (card under the documents viewer), `S/app-excluded-1280.png`.

### F4 (low to medium). The Application System column shows the raw value "none"

BLOCKER[designer]: Job Postings list, desktop table, description-only pasted rows, at 1280.

- **Problem:** the Application System cell shows the literal enum value `none`. r1 hides Application system on posting detail when `applyUrl` is null, and hides the Requisition ID cell in the Applications and Documents lists. But B4 says nothing about the Job Postings list's Application System column, so the raw value leaks through. The mobile rows don't show this column.
- **Exact fix (spec r2, B4):** when `applyUrl` is null, render the Application System cell empty, with no placeholder text, consistent with the Requisition ID rule.
- **Evidence:** `S/postings-closed-1280.png`, first row.

## Non-blocking polish (6)

1. **"(Optional)" capitalisation.** The form renders "(Optional)" with a capital O. The existing Hiring feed form uses "Label (optional)" in lower case (`S/hiringrows-page-375.png`). The deck leaves the rendering to Frontend; lower case would match the rest of the app. Frontend's call.
2. **Row panel label is long.** The Hiring row panel's visible link label is "Application link for A Frontend Engineer (React) (Optional)": the existing sr-only name becomes visible and produces doubled parentheses (`S/hiringrow-open-1280.png`). Consider a visible "Application link" and keep the post name for screen readers only.
3. **No close animation.** "Remove description" and a successful send close the panel instantly. The spec asks for a 150ms height/opacity close; only the opening animates. Low value.
4. **"Remove description" alignment.** On the label row, the ghost button sits on a slightly different baseline from the label, and its padding sets it in from the column's right edge by about 10px (`S/home-open-1280.png`). Could tighten with `-mr-2` or `size="xs"`.
5. **Checking pasted posting.** It shows only the existing "taking longer than usual" line, with no Posting section or C-PD-41 note (`S/posting-checking-1280.png`). That is existing Checking behaviour. Showing the pasted text while checking would help the Candidate confirm what they sent. Not required by the spec.
6. **Selection checkboxes on pasted rows.** The Applications list shows selection checkboxes on pasted rows (`S/list-applications-1280.png`). Check that no bulk action offered there is a queue or sample action, which would be refused with 409 for `manualOnly`.

## Coverage gaps (not viewable with the current mocks)

- **Skipped or excluded pasted posting with no Application.** Here "Prepare documents" should sit beside the warning, with C-PD-43 as the panel's last line. Both fixture postings already have Applications, so the page correctly shows neither. Frontend should add a fixture for this state. Re-check it at integration.
- **Network or 5xx toast with C-PD-26.** No mock trigger.
- **The ATS score card on a pasted Application.** The fixture has no score, so I could not confirm the card is unchanged.
- **Dark mode.** Not captured. The panel uses only existing tokens and primitives.

## Checked and correct

- **Closed form.** Unchanged except for the C-PD-1 toggle.
- **Open form.** Link label and "(Optional)" visible; description label, help C-PD-5, counter `0 / 30,000` right-aligned with tabular figures.
- **Name fields.** Stacked at 375 and in two columns from 640px; help C-PD-11 below them.
- **Send button.** Filled and full width at 375, auto width at 1280; outline in the Hiring row panel.
- **Focus.** Moves to the textarea on open, to the toggle after Remove, and to the link field after a success that clears the form.
- **Field errors.** Inline, with focus on the first invalid field.
- **Over the limit.** The counter turns destructive live.
- **C-PD-27.** Destructive alert with `CircleX`; missing names marked invalid; focus on Job title.
- **C-PD-28.** Default alert with a `Clock` icon in the warning colour.
- **Result lines.** One line per outcome, with the status badge and "View it" or "Go to that Application". They wrap cleanly at 375.
- **LinkedIn warning.** Only for link-only pastes, with the updated copy.
- **Posting detail.** Pasted badge, warning panels (destructive with a rule list for excluded, warning with the reason for skipped), C-PD-41 note. Requisition ID and Application system hidden; employer link shown only with a link. Pasted text rendered literally.
- **Application detail.** C-PD-51 badge, never Override; C-PD-60 with C-PD-62; warning with C-PD-63.
- **Lists.** Badges wrap within 3 lines at 375; long titles wrap with no horizontal scroll.

## TL;DR

- Verdict **CHANGES REQUIRED**: 2 frontend blockers, 2 designer (spec) blockers, 6 polish items. Copy matches the deck byte for byte.
- F1 (frontend): focus drops to `<body>` after C-PD-33, C-PD-34 and C-PD-28 because the send button is natively `disabled` while pending. Fix with `focusableWhenDisabled`.
- F2 (frontend): over the limit, the send button looks enabled. `disabled={isPasting || overLimit}` with `focusableWhenDisabled` fixes both F1 and F2.
- F3 (designer): "Answers used" promises a 09:00 form read on manual-only Applications. Hide it when `manualOnly`. F4 (designer): the Job Postings table shows a raw "none" Application System. Render it empty when `applyUrl` is null.
- Not viewable in the mocks: skipped or excluded pasted posting with no Application (Prepare documents + C-PD-43), the network toast, the ATS score card, dark mode. Add a fixture or re-check at integration.
