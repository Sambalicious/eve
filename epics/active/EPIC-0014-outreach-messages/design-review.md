# EPIC-0014 Outreach messages: design review (candidate f9bfe6c2)

Reviewer: Product Designer, review mode. Inputs: `design-spec.r1.md`, `copy-deck.md`, `DESIGN.md`, `CURRENT.md`, the rendered candidate.

## Verdict: BLOCKER

Four findings stop the gate (F1 to F4). Nine more are non-blocking gaps. Everything else I could measure matched the spec, including the whole blocked-notice model (order, quote presentation, no announcement of the quote).

Tag key: every finding carries `BLOCKER[owner]`. The column "Stops gate" says whether it blocks VERIFIED (yes) or is carried as a gap (no).

## How it was rendered

- Stack started the way the e2e harness does it: `apps/e2e/support/global-setup.ts` (build contracts and api, Docker Postgres 17, built api, Vite). `E2E_WEB_PORT=5214`, because 5199 was held by another worktree's Vite.
- Driven with `playwright-core` (Chromium) from `apps/web`. Signed in with the harness's synthetic session. States were seeded with `apps/e2e/support/outreach-db.ts` plus direct SQL (running Runs, blocked quotes, `control_state` pauses, deleted details, profile version bump for the stale line). The stack has no Anthropic key, so no real Run can succeed.
- 375px used touch and mobile emulation (so `pointer: coarse` applies and the 40 to 44px targets are measured). 1280px used a desktop viewport. Extra widths: 320, 768, 1100, 1279.
- Screenshots: `design-review/*.png` (58 files, section crops, plus `-page.png` full pages for ready, blocked, paused and details deleted). Drivers and raw measurements: `design-review/driver/`.

### Screens captured (each at 375 and 1280)

| State | Files |
|---|---|
| Empty | `empty-*` |
| Writing, no earlier text / with earlier text | `writing-no-earlier-*`, `writing-earlier-*` |
| Ready | `ready-*` (+ `-page`) |
| Copied | `copied-*` |
| Blocked with a quote (no earlier text / earlier text / 400-char with 120-char token / hostile characters) | `blocked-quote-*`, `blocked-quote-earlier-*`, `blocked-quote-long-*`, `blocked-quote-hostile-*` |
| Blocked, withheld `{role_phrase}` token | `blocked-token-*` (+ `-page`). Also `blocked-no-sentence-*` (identical render) |
| Paused: global, cost, global with a stored blocked quote | `paused-*`, `paused-cost-*`, `paused-blocked-stored-*` |
| Name unsaved (with text / without text), name refused | `name-unsaved-*`, `name-unsaved-empty-*`, `name-refused-*` |
| Details deleted | `details-deleted-*-page` |
| Extras | `failed-earlier-*`, `stale-*`, `copy-refused-1280`, `write-pressed-not-configured-1280`, `ready-768`, `ready-1100`, `blocked-quote-1100`, `blocked-quote-earlier-375-{dark,contrast-more,forced-colors,reduced-motion}` |

## Findings

| # | Owner tag | Stops gate | Finding | Evidence |
|---|---|---|---|---|
| F1 | `BLOCKER[frontend-engineer]` | yes | **The kind tabs overflow when more than one carries a status icon, and at 320px regardless.** Spec section 11 and 13: three equal cells, labels wrap to two lines, no scroll, no truncation, no hidden tab. Rendered tabs are content-width (`flex: 0 0 auto`, `white-space: nowrap`). With a pause on, all three tabs get the warning icon and the row is 380px in a 343px list: the first tab starts at x=-3 and the last ends at x=378 with its icon cut by the viewport edge (375). At 1280 the row spans x=887 to 1267 in a column that is 906 to 1248. Two icons (for example one Writing and one Needs a look) add 44px to the 314px base, which I computed as 358px against 343px; I did not render that case. At 320px the row is 336px against 288px even with one icon, the layout viewport widens to 328 and the rows spill (WCAG 1.4.10 reflow). | `paused-375.png`, `paused-1280.png`, `paused-cost-375.png`; `driver/measure.json` (`tablist.scrollW 362 > clientW 343`); `driver/final.json` `reflow320` |
| F2 | `BLOCKER[frontend-engineer]` | yes | **`aria-disabled` buttons look enabled.** `button.tsx` styles only `disabled` and `data-disabled`, so a hand-set `aria-disabled` has no visual state. Save name at rest, Copy while the name is unsaved, and Write or Write again under a pause are all inert but drawn normally. Open in email is dimmed (explicit `opacity-50`), so in the unsaved-name state one of the two sibling controls looks disabled and the other does not. Pressing the inert buttons does nothing and says nothing. The guard in G3 exists to stop a wrong greeting being copied; it should be visible on the control. | `name-unsaved-375.png`, `paused-375.png`; measure: Copy `aria-disabled=true opacity=1`, Open in email `opacity=0.5` |
| F3 | `BLOCKER[frontend-engineer]` | yes | **Details deleted while the Candidate is in the section: focus lands on `<body>`, not the page title.** Spec Journey F and section 12 "Focus management": focus moves to the minimal view's `h1` (`tabIndex=-1`). `outreachUnavailable` only invalidates the applications query and nothing focuses the `h1`. Section and strings do disappear correctly. Sampled 6 times over 3 seconds: `activeElement` is `BODY`, `h1Focused=false`. | `driver/final.json` `deletionFocus`; `application-detail-page.tsx` lines 143 to 146 |
| F4 | `BLOCKER[copywriter]` | yes | **`C-OM-26` is missing "A new run can differ."** `CURRENT.md` ("Decisions after the copy deck") allows 36 words and says to restore the line; the design spec Journey D and feedback matrix also rely on it. `copy-deck.md` was not revised (no `copy-deck.r1.md`), so the UI correctly renders the old 30-word string. Fix the deck, then the string. | `blocked-quote-*`; `copy-deck.md` row `C-OM-26` |
| G1 | `BLOCKER[frontend-engineer]` | no | `C-OM-47` ("Name not saved…") shows when no Ready text exists. `CURRENT.md`: show it only while a Ready text exists (Copy and Open in email are what it guards). With no text it tells the Candidate to save before copying something that is not there. | `name-unsaved-empty-375.png` |
| G2 | `BLOCKER[frontend-engineer]` | no | Blocked notice is tight. Measured gaps: cause line to label 2px, label to quote 6px, quote to earlier-text line 8px. The wireframe leaves a blank line between the cause line and the label. As built, the label reads as the next line of the cause paragraph and only its weight separates them. Give the label group about 12px above. | `blocked-quote-375.png`; measured on both widths |
| G3 | `BLOCKER[frontend-engineer]` | no | Tabs are not "three equal cells". At 375 they are content-width; below xl on wide viewports (1100) they sit as a centred group inside a 764px bar while every other element is start-aligned. Fix together with F1. | `blocked-quote-1100.png`, `ready-1100.png` |
| G4 | `BLOCKER[frontend-engineer]` | no | Notice links are 18px tall at coarse pointer ("Review cost ceiling" measured). Spec: controls 40 to 44px on coarse pointers. The link sits alone with clear space around it, so I expect it clears WCAG 2.5.8 (24px) through the spacing exception, but I did not compute that formally. "Review and approve" and "Go to Career Profile" share the pattern and were not rendered. | `paused-cost-375.png` |
| G5 | `BLOCKER[frontend-engineer]` | no | Meta line wraps at 375 and 1280 leaving a dangling separator: "281 of 600 characters · Profile version 1 ·" then "Written 11 Nov 2026". Keep the dot with the next item (or drop it on wrap). Also, button accessible names compute as "Copy , referral request" (space before the comma); the label-in-name rule still holds. | `ready-375.png` |
| G6 | `BLOCKER[designer]` | no | **Quote rule conflicts with `DESIGN.md` and is nearly invisible.** `DESIGN.md` Type: quotes carry "a thin cobalt-tinted rule". The existing blocked-claim alert uses `border-primary/30`. `design-spec.r1` section 3 says `border-border` and "cobalt appears nowhere in this section". The implementation follows the spec. Measured rule contrast: 1.18:1 against the notice in light, 1.27:1 in dark. The label carries the meaning so this is not an a11y failure by itself, but the rule is a faint grey line. Decide: token, and whether it should match EPIC-0009. | `blocked-quote-375.png`, `driver/final.json` `rule-light`, `rule-dark` |
| G7 | `BLOCKER[designer]` | no | **Spec measure estimates are off.** Spec: right column about 405px, about 55 characters a line. Measured: 342px column, text block about 44 characters per line (310px inside its padding), under the 45 to 75 range the spec cites. At 768 the app shell's sidebar leaves 472px of content, so the 72ch caps never bind there; I verified them at 1100 and 1279 instead (text block, name row and notice all capped at 668px = 72ch). Purpose and description lines are uncapped (967px, over 100 characters, at 1279), which the spec does not address. | `ready-1280.png`, `ready-1100.png`; `driver/final.json` |
| G8 | `BLOCKER[designer]` | no | **Spec is silent on pause versus a stored blocked notice.** With a global pause and a stored blocked quote for a kind, the page shows only the pause note; the cause line and the quote vanish until resume. `CURRENT.md` says the notice and quote "stay" (stored), and the spec says one notice per kind. Say which wins. A Candidate reading the quote when a pause toggles would lose it. | `paused-blocked-stored-375.png` |
| G9 | `BLOCKER[designer]` | no | **Live-region role differs from the spec.** Spec: one sr-only `role=status`, always mounted. Built: always mounted with `aria-live=polite aria-atomic`, but `role=status` only while a message exists (code comment: to avoid shadowing the page's other status line). Behaviour is right: one message per event, nothing on load. I found no recorded decision about this role in `CURRENT.md` at this commit, although the brief says there is one; please point me to it or ratify the deviation in the spec. | `driver/interact.json` `writeFlow`, `liveRole` |

## What matched (measured or seen)

- **Placement.** 1280: Outreach is first in the right column, level with the Documents heading (both y=356), hairline above the next section, heading, description, tabs and name field on the first screen, Copy at y=675 above the text. 375: order is Documents, Answers used, Outreach, Outcomes. Page source puts Eligibility and Match between Outreach and Outcomes; my seed did not render those two.
- **Order inside the panel (DOM equals visual):** purpose, name form, hint, Copy, Open in email, read-only text, count/version/date, link note, notice, Write or Write again. Empty: purpose, name, "Nothing written yet." fill, Write.
- **Tabs.** `tablist` named "Kind of text"; three `tab`s with `aria-selected`, `aria-controls` resolving, roving `tabindex`; three `tabpanel`s named "{Kind} for {role} at {company}". Arrow Left and Right, Home and End all work with automatic activation, wrap, and focus stays on the tab. Status icons are `aria-hidden` and the sr-only text reads "Introduction, Writing" or "Introduction, Needs a look". Spinner under `reduced-motion` has no animation; with no preference it spins.
- **Text block.** Read-only `textarea`, named "Text of the referral request", `dir=auto`, `resize: none`, no inner scroll, 12px-class radius, soft fill, forced-colours 1px border. Clipboard text equals the stored string including greeting; live region says "Referral request copied." once. Copy refused: alert text, focus and full selection move into the text block, "Copied" never shown.
- **Name.** Label "Their name", no placeholder, hint always visible, Enter saves. Save: "Name saved. The greeting uses it.", text becomes "Hi Amar,"; clear: "Name cleared.", text becomes "Hello,". Refused: alert with `C-OM-37`. Unsaved: `C-OM-47`, Copy and Open in email `aria-disabled`, Open in email has no `href`.
- **Blocked notice.** Order is cause line, label, quote, earlier-text line, then Write or Write again. The quote is a `<blockquote>` named by its label (`aria-labelledby`), no role, no tabindex, no live attribute, no link or button inside, no added quotation marks, `pre-wrap`, `overflow-wrap: anywhere`, `dir=auto`. Hostile text (`"ship it" & <b>Q&A</b> 日本語 https://…`) renders inert. A 400-character sentence with a 120-character unbroken token wraps fully (12 lines, 252px, no clamp, no overflow) at 375 and at 1280. Withheld `{...}` token and no-sentence cases show the cause line alone, no label, no empty block.
- **Announcements (driven live).** A blocked Run arriving while the page is open: the live region held only the cause line ("… add that fact to your Career Profile."); it did not contain the quote; focus (the Referral tab) and scroll (0) did not move; the Introduction tab gained "Needs a look". A Run finishing Ready: "Your referral request is ready to copy." Pressing Write with no provider: button goes to "Writing…" (`aria-disabled=true`) with focus kept, then the cause line plus "Your earlier referral request is unchanged." was announced once.
- **Tab order.** Tablist, name input, Save name, Copy, Open in email, text block, Write again. The quote adds no stop.
- **Targets (375, coarse pointer).** Tabs 44px, name input 44px, buttons and Open in email 40px, 8px between Copy and Open in email. At 1280 they are 28 to 32px, as the system intends for fine pointers.
- **Contrast (computed from rendered colours).** Light: heading 18.1, text 17.0, cause and quote 16.9 on the notice, purpose and meta 5.98, earlier-text line 5.59, inactive tab 4.74 (marginal). Dark: all at least 6.74. `prefers-contrast: more` raises purpose and meta to 9.97 but leaves the inactive tab at 4.74. Forced colours: text block border 1px, quote rule 2px solid, notice bordered.
- **Responsive.** No horizontal scroll at 375 or 1280 in any state captured, except F1. Text block, name row and notice are capped at 668px (72ch) at 1100 and 1279.
- **Copy.** Every rendered string I compared (description, purposes, hint, empty, writing, causes, pause lines, stale, unsaved, label) matches `copy-deck.md` verbatim, apart from F4's decision gap. No forbidden words seen.
- **Details deleted.** No heading, placeholder or string from the section on reload, minimal record view shown. (Focus: F3.)
- **Hierarchy.** One outline Copy per view, ghost Write, no filled button added, no toast, warning icon plus text in notices, uniform 16px rhythm inside the panel, soft fill only on the text block and the empty fill.

## What I could and could not judge

**Judged from measurement (DOM, computed styles, accessibility tree, driven interactions):** placement and order, roles and names, keyboard behaviour, focus handling, live-region contents and timing, target sizes, overflow and widths, line lengths, caps at 72ch, computed contrast ratios, copy strings, state logic.

**Judged from screenshots only, by looking:** overall balance, density, spacing rhythm, whether the notice reads calmly, whether the faint rule and the tab row look right. This is one reviewer's reading of static images, not a pixel-level taste review on real devices, and I did not do side-by-side comparison with other EPIC pages beyond what I opened.

**Not judged or not possible here:**
- Real screen readers (VoiceOver, NVDA, TalkBack). Announcement behaviour is inferred from the live-region DOM and text, and the accessibility tree.
- iOS Safari data detectors on the quote (the spec asks Frontend to check); real touch hardware; hover, press and focus-ring transitions; the focus ring's 3:1 contrast (not computed).
- 200% zoom and increased text spacing (only 320px reflow was tested).
- A real model Run: the stack has no Anthropic key. Arrival of Ready and blocked results was driven by updating the seeded rows and watching the real poll (about 2 seconds). Cost pause was set through `control_state` columns, and the stale line by bumping the approved version.
- Eligibility and Match sections (my seed did not render them), and the Documents 70vh PDF preview (no documents seeded), so the 375px scroll depth to Outreach is shorter here than in real use.
- The `<a>` that Open in email actually launching a mail client; right-to-left names; the 40-character name case; Save name pending state; Documents blocked alert and Outreach blocked notice shown together.
- Whether the `apps/e2e/test-results/` failure artefact from an earlier OM14-E2E-01 run is related to anything here: not examined.

**Side effects of the harness:** it rewrote the ignored artefacts under `apps/e2e/test-results/` and cleared `apps/web/node_modules/.vite`. I ran no git command, so I cannot confirm tracked state. I changed no product code, tests or specs. New files are only this report and `design-review/` (screenshots, drivers, raw JSON). The stack and its Docker container were torn down.

## TL;DR

- **Captured:** 58 screenshots at 375 and 1280 for empty, writing (2 variants), ready, copied, blocked with a quote (4 variants), blocked with a withheld `{...}` token, paused (global, cost, with a stored quote), name unsaved (2), details deleted, plus stale, copy refused, dark, forced colours and 768/1100 views.
- **Matched:** placement and order (first in the right column at 1280, after Answers used at 375), tab roles and arrow keys, read-only text block, count/version/date, Copy and Open in email, name field and guard, the whole blocked-notice order, quote inert, wrapped in full, never announced, no focus stop, 72ch caps, no horizontal scroll at 375 except F1, targets 40 to 44px, contrast at or above 4.5:1.
- **BLOCKER[frontend-engineer] F1:** tabs overflow with two or more status icons and at 320px (paused state clips the first and last tab).
- **BLOCKER[frontend-engineer] F2:** `aria-disabled` buttons have no disabled look (Save name, Copy while name unsaved, Write under pause); Open in email is dimmed, so the pair is inconsistent.
- **BLOCKER[frontend-engineer] F3:** details deleted while inside the section leaves focus on `<body>`, not the page title.
- **BLOCKER[copywriter] F4:** `C-OM-26` lacks "A new run can differ." despite the recorded 36-word decision; the deck was never revised.
- **Gaps, not blocking:** frontend G1 to G5 (`C-OM-47` shown with no text, tight label spacing, tabs not equal cells, 18px notice links, orphan separator); designer G6 to G9 (quote rule vs `DESIGN.md` and 1.2:1 contrast, spec measure estimates, pause vs stored notice, live-region role).
- **Could not judge:** real screen readers, iOS data detectors, real model Runs, 200% zoom, pixel-level taste on devices; screenshots were read by one reviewer, not compared on hardware.
- **Verdict: BLOCKER** (F1 to F4). Re-review after the fixes: rerun `design-review/driver/shoot.mts` and `final.mts`.
