# EPIC-0011 Design review (step 6b)

Candidate: worktree `epic-0011`, commit 06986f8c. Reviewer: Product Designer, review mode. Inputs: `design-spec.r1.md`, `copy-deck.md`, `DESIGN.md`, `gherkin/status-words.r1.feature`.
Build: `EVE_PREVIEW=1` Vite on 127.0.0.1:5401 (MSW fakes, scenarios `simple`, `advanced`, `newcomer`). Server stopped after the review.
Tooling note: Playwright MCP was not available in this session. I used the built-in preview browser (same Chromium viewport control, DOM reads and screenshots) at 375px and 1280px. Screenshots are in `design-review-screens/` (paths relative to this folder).

## Coverage

| Screen / state | Scenario | 1280 | 375 | Result |
|---|---|---|---|---|
| Home, Advanced off (note, Needs you, Paste, Recent, Improve) | simple | seen | seen | Pass |
| Home, Advanced on, loading then loaded | advanced | seen | not seen | Pass |
| Nav: six items, Needs you strip, Automatic applying group (five labels) | simple, advanced | seen | sheet not opened | Pass at 1280 |
| Onboarding step 1 (Upload, waiting-approval variant, disabled drop zone) | newcomer | DOM only | seen | Pass |
| Applications board, 7 columns incl. Needs you and Sending | advanced | seen | seen (collapsible sections) | Pass |
| Move to menu (Draft: I applied; Applied: Interview, Offer, Closed, disabled Draft/Sending/Needs you with reasons) | advanced | seen | not seen | Pass |
| I applied dialog, toast with Undo on a reversible move, Undo, empty Draft column | advanced | seen | not seen | Pass |
| Applications List view | advanced | DOM only | not seen | Finding F2 |
| Jobs tabs (Good matches, Not a match, All) and Good match words | simple | DOM only | not seen | Finding F3 |
| Find jobs (sections, Set up alerts expanded, non-Operator) | simple | seen | not seen | Findings F1, P5 |
| Settings, Advanced switch on, toast, group appears, Needs you strip swaps for group | simple | seen | not seen | Pass |
| Hidden route note (`/pause-and-cost`, Advanced off) | simple | seen | not seen | Pass |

Not viewed (no fixture reached it in the time available, so no verdict): onboarding step 2 (drafting and "What Eve read" review), Home result block states (Good match, Not a match with Prepare anyway, Couldn't check, Hidden), error states (`hidden.error`, `settings.advanced.error`, `applications.move.error`), the 375px nav sheet, Operator-only "Job boards" sub-section, Application detail Documents section, drag-invalid announcement. QA or the next pass should cover these.

## What matches the spec

- Nav: Home, Jobs, Find jobs, Applications, Profile, Settings; Advanced adds the group "Automatic applying" with Check first sends, Blocked (count badge), Unsure sends, Form answers, Pause and cost. Needs you strip shows with Advanced off, links to the real `/blocked` page, and is replaced by the group count once Advanced is on.
- Home order follows the blueprint: description, "Eve is simpler now" note with Got it, Needs you, Paste a job (one filled button), Recent applications (5 rows, column words), Improve your results with Done/Not done icon and text, Open links, Hide this list.
- Board: columns Draft, Applied, Interview, Offer, Closed plus Needs you and Sending only when populated and Advanced on. Cards carry no status badge, reason line under the company, Move to button with `aria-label` "Move {title} to...". At 375px the columns become collapsible sections (Needs you and Draft open), no horizontal scroll.
- Move menu: Draft offers only "I applied"; confirm dialog "Mark as applied?" with "This records that you applied. It can't be undone." and Cancel / I applied; Applied menu shows disabled Draft, Sending and Needs you with the reason text; Applied to Interview shows "Moved to Interview" with Undo, and Undo restores the card.
- Status words on Home Recent applications and board columns are the five application words, plus Needs you only for the safety case.
- Hidden-route note reads "This is part of Advanced: automatic applying." with an outline "Turn on Advanced"; the page loads below it (Gherkin AC-3.6).
- Settings: "Advanced: automatic applying" section, switch "Show automatic applying", success toast "Advanced is on. Automatic applying is now in the menu."
- Jobs tabs renamed Good matches, Not a match, All; posting badge reads Good match.

## Findings

### BLOCKER[frontend-engineer] F1: Find jobs, Set up alerts does not follow the deck or the spec reading order

- Screen: `/find-jobs`, Set up alerts expanded and the Hiring posts and Posts from your field empty states. Scenario `simple`, 1280px. Screenshot: `design-review-screens/find-jobs-1280.png` (top of page; the strings below were read from the DOM).
- Observed:
  - Spec (Set up alerts, step a) and deck keys `find.alerts.confirm.title/body/button` require one permitted-use step first: "Confirm you may use these feeds", body, button "I confirm", with the feeds below disabled until confirmed.
  - The build shows two separate panels, each "You haven't recorded permitted use" with a "Record permitted use" button (one under Alert feeds, one under Hiring Alert feeds). That is the pre-EPIC-0011 copy.
  - Headings read "Hiring Alert feeds" and the helper says "They're separate from the Alert feeds under Stack posts." The deck uses "Alert feeds" and "Hiring alert feeds" with no "Stack posts" label, which the PRD retired for "Posts from your field".
  - Empty states read "Hiring posts start after you record permitted use / Go to Hiring Alert feeds" and "Posts start after you record permitted use / Go to Alert feeds". Deck keys `find.hiring.empty` and `find.stack.empty` say "Hiring posts appear here once you set up job alerts. You can also use the search links above." and "Posts from your field appear here once you set up job alerts." with the action Set up alerts.
- Fix: wire `find.alerts.confirm.*`, `find.alerts.feeds.heading/empty`, `find.alerts.hiringFeeds.heading/empty`, `find.hiring.empty` and `find.stack.empty` from the deck. Show one confirm step at the top of Set up alerts. Remove "Stack posts" and "permitted use" from every user-facing string on this page (the Gherkin step name can stay). The empty-state action opens Set up alerts rather than linking to a feed section.

### BLOCKER[frontend-engineer] F2: Applications List view still shows the old status column

- Screen: `/applications?view=list`, Advanced and non-Advanced, 1280px (DOM read; screenshot not saved).
- Observed: column header "Status" and cell text "Prepared for you" on every row; no board word. Spec (List view) and deck `applications.list.stage` (EXACT: "Stage") require the column "Stage" with the same word as the board (Draft, Applied, Interview, Offer, Closed, and Sending or Needs you with Advanced on). The deck glossary lists "Prepared" as a retired word. Gherkin AC-4.2 allows exactly one status word per Application.
- Fix: rename the header to `applications.list.stage` and render the board word through the same mapping the board uses. "Requisition ID" stays (existing, not in scope).

### BLOCKER[frontend-engineer] F3: Jobs page still says "Manual Applications"

- Screen: `/postings`, `simple`, 1280px (DOM read). Text: "Greenhouse, Lever and Ashby forms can be submitted automatically. Other sites can be prepared as Manual Applications."
- Observed: AC-4.1 and the deck glossary retire "Manual Application" as user-visible wording; with Advanced off the same sentence also advertises automatic submission, which the user cannot see.
- Fix: replace with a string from the deck (`posting.detail.applyOnSite` style: "You'll apply on the employer's site") or drop the sentence when Advanced is off. If the deck has no slot for this line, raise it as BLOCKER[copywriter] for a new key.

## Proposals for the owner (not blockers)

These are documented copywriter gaps or small design observations. Wording stays as built until the owner decides.

- P1 Documented gap, contact full-name helper: Settings, Contact details shows "Full name (Required)" with no helper line. Observed as missing.
- P2 Documented gap, Profile description: not viewed in this pass.
- P3 Documented gap, `applications.move.noReopen`: not seen; no Closed card menu was opened.
- P4 Documented gap, two "Not a match" headings and the no-date pause banner: not seen in this pass (no fixture reached them).
- P5 Find jobs shows two search sections ("Hiring search links" and "Search links") plus a "Check this job" section. The spec reading order lists one "Search for roles" section and the deck has one key, `find.search.heading` ("Search links"). This is existing layout, so I did not raise it as a blocker. Owner can decide whether to merge them in a later epic.
- P6 Touch targets: Home "Open" links measure 34 by 20px and the board Move to button 28 by 28px with a fine pointer. DESIGN.md says targets grow to 40 to 44px on coarse pointers; I could not emulate a coarse pointer, so QA should verify.
- P7 Confirm dialogs (shared `ConfirmDialog`, "Mark as applied?"): the title and the description sit together in the header, and the divider falls above the buttons rather than between header and body. The designer skill wants a title-only header with a divider below it. This is an existing shared component the spec named, so it is a spec question, not a build defect.
- P8 Advanced-on Home does not show the Home "Needs you" section while the Blocked item exists (the group's Blocked badge carries it). Spec step 3 says the section shows for any Advanced state. Low severity; confirm intent.

## TL;DR

- Viewed Home, nav, board (Move menu, I applied dialog, Undo, empty column), hidden-route note, Settings Advanced switch, Jobs tabs, Find jobs and onboarding step 1 at 1280px and 375px where noted. Core front door, nav labels, Advanced switch and board behave as specified.
- Three blockers, all `frontend-engineer`: F1 Find jobs Set up alerts and empty states use old EPIC-0007 copy ("permitted use", "Stack posts", two panels) instead of the deck; F2 Applications List view shows "Status" and "Prepared for you" instead of "Stage" and the five words; F3 Jobs page still says "Manual Applications".
- No `BLOCKER[copywriter]` or `BLOCKER[designer]`. Documented copywriter gaps and eight small observations are listed as proposals.
- Not viewed, so no verdict: onboarding review step, Home result states, error states, 375px nav sheet, Operator Job boards, Application detail. Playwright MCP was unavailable; the built-in preview browser was used instead.
