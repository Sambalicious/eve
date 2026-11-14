# EPIC-0011 Design review r1 (step 6b, second pass)

Candidate: worktree `epic-0011`, branch `epic-0011/simplify-eve`, commit b36be83b. Reviewer: Product Designer, review mode. Baseline: `design-review.md` (first pass, commit 06986f8c). Inputs: `design-spec.r1.md`, `copy-deck.md` (voice guide, glossary), `DESIGN.md`.
Build: `EVE_PREVIEW=1` Vite on 127.0.0.1:5402 (MSW fakes; scenarios `simple`, `advanced`, `newcomer`, plus `board`, `paste-hidden`, `pasted` for result states). Server stopped after the review.
Tooling: Playwright MCP was not available. I used the built-in preview browser at 375px and 1280px (DOM reads, screenshots). Screenshots are in `design-review-screens/r1/` (paths relative to this folder). Two checks needed a test aid: the 409 `feature_not_yet_available` states were produced by patching `window.fetch` in the page (the fixtures never return that code), and the Home layout-shift check sampled `main` size every 25 ms.

## Screens reviewed

| Screen / state | Scenario | 1280 | 375 | Result | Screenshots |
|---|---|---|---|---|---|
| Find jobs, Set up alerts: single "Confirm you may use these feeds" step, "Alert feeds" and "Hiring alert feeds" | simple | seen | seen (dialog) | Pass (F1 fixed) | find-jobs-confirm-step-1280, find-jobs-confirm-dialog-375 |
| Confirm dialog (date and basis) | simple | seen | seen | Pass | find-jobs-confirm-dialog-1280, find-jobs-confirm-dialog-375 |
| Recorded state ("Confirmed on 8 Nov 2026", Update) | simple | seen | not seen | Pass, P1 | find-jobs-recorded-1280 |
| Empty states `find.hiring.empty`, `find.stack.empty` | simple | seen (DOM) | not seen | Pass, text matches deck | find-jobs-confirm-step-1280 |
| Applications List view, Stage column | advanced, simple | seen | not seen | Pass (F2 fixed) | applications-list-stage-1280 |
| Applications board, Advanced off (Needs you, Draft, Applied, Interview, Offer, Closed) | simple | seen | seen, no horizontal scroll | Pass, but see F4 for the toggle | board-simple-1280, board-simple-375 |
| Applications board, Advanced on (Needs you, Sending) | advanced | DOM | not seen | Pass, old words kept | none |
| Board/List toggle | simple | seen | not seen | Finding F4 | board-toggle-stuck-on-list-1280 |
| Jobs description line | simple | seen | not seen | Pass (F3 fixed) | jobs-simple-1280 |
| Jobs tabs: Not a match tab, All tab (Not a match, Couldn't check rows) | board | seen | not seen | Pass | jobs-not-a-match-tab-1280, jobs-all-tab-1280 |
| Account menu "Data and privacy", `/privacy` | simple | seen | not seen | Pass, P5 | account-menu-1280, privacy-1280 |
| Application detail, Advanced off, blocked Application (badge, Evidence card, link) | simple | seen | seen | Pass for words, F5 | detail-simple-needs-you-1280, detail-simple-375 |
| Application detail, Advanced on, same Application | advanced | DOM | not seen | Pass, old words kept | none |
| Application detail Documents section | simple | seen | seen | Pass; PDF viewer error is a mock limit | detail-simple-needs-you-1280, detail-simple-375 |
| Home, Advanced off (Needs you list, link, Recent applications words) | simple | seen | seen (behind nav sheet) | Pass | home-simple-1280, nav-sheet-375 |
| Home email-failure alert, Advanced off | none | not seen | not seen | No fixture; read from source (F6) | none |
| `/blocked` direct visit, Advanced off | simple | seen | not seen | Pass, note plus page | blocked-advanced-off-note-1280 |
| `/blocked`, `/uncertain`, `/activation` with Advanced on and a simulated 409 | simple | seen | not seen | Pass, F7 | blocked-after-advanced-on-1280, uncertain-not-available-simulated-1280 |
| Home Advanced-on lazy load | advanced | sampled and seen | sampled and seen | Pass | home-advanced-1280, home-advanced-375 |
| Home result states: Good match, Hidden, Checking | board, paste-hidden, pasted | seen | not seen | Pass | home-result-good-match-1280, home-result-hidden-1280, home-result-checking-1280 |
| Home result states: Not a match, Couldn't check | none reachable on Home | not seen | not seen | Seen only as Jobs rows, F8 | jobs-all-tab-1280 |
| 375px nav sheet | simple | n/a | seen | Pass for items, P3 | nav-sheet-375 |
| Onboarding step 2 (drafting, "What Eve read") | none | not seen | not seen | No fixture, F9 | none |
| Error states `hidden.error`, `settings.advanced.error`, `applications.move.error` | none | not seen | not seen | No fixture | none |

## What now matches (first-pass findings closed)

- F1 closed. Set up alerts shows one step: heading "Confirm you may use these feeds", the deck body, button "I confirm". "I confirm" opens a dialog with a 6-word title, a close control and a divider under the header, then date (default today), basis (500 characters), Cancel and "I confirm". After saving, the step is replaced by "Confirmed on 8 Nov 2026" with an Update action, and the feed forms appear. The headings read "Alert feeds" and "Hiring alert feeds". No "Stack posts" or "permitted use" appears on the page. Empty states read as `find.hiring.empty` ("Hiring posts appear here once you set up job alerts. You can also use the search links above.") and `find.stack.empty` ("Posts from your field appear here once you set up job alerts."), each with a "Set up alerts" action that opens the section.
- F2 closed. List header reads "Stage" and every row carries the board word (Draft, Applied, Interview, Offer, Closed, Needs you; Sending only with Advanced on, and Draft in its place with Advanced off).
- F3 closed. The Jobs description is "Jobs Eve found and jobs you pasted, with how well each fits your profile." with no "Manual Applications".
- Plain words with Advanced off hold on every surface I could open: Application detail badge "Needs you", Evidence card "See what needs you", Home Needs you row "1 application is stuck / See what needs you", Recent applications words, board Needs-you card "Eve stopped and needs you. See what needs you", `/privacy` (no minimal records). A DOM scan of each page found none of Blocked Application, Confirmed Submission, Uncertain Submission, Held for your review. With Advanced on, the old words stay ("Blocked Application" badge, "Open Blocked Applications", "Open Blocked" on the board card). `/blocked` opened by URL with Advanced off is unchanged: the Advanced note with "Turn on Advanced", then the page. "Turn on Advanced" turned the group on in place.
- The account menu now lists "Data and privacy" and "Sign out"; `/privacy` has an h1 "Data and privacy", names "posts from your field and Hiring posts", and has the minimal-records link.
- Home Advanced-on lazy load: on a cold client navigation the page shows a skeleton within about 100 ms, then content at about 400 ms. At 1280 the height goes 784 (skeleton) to 1934 to 2134; at 375 it goes 800 to 2130 to 2413. The growth happens below the fold as the Improve list loads. No horizontal overflow (scrollWidth equals viewport width). No flash of empty content, so it passes.
- Documents section on Application detail: jump links Resume and Cover letter, tabs, Download PDF and DOCX, Open PDF, Text version. Works at both widths. The embedded PDF viewer shows "Failed to load PDF document" in the preview because the mock serves no PDF; that is a fixture limit, not a build finding.
- Home result states seen: Good match (heading, one line, "100% of core responsibilities backed by your profile", Prepare resume and cover letter), Hidden ("This job is hidden by your job criteria."), Checking ("Your Match shows when the check finishes."). Jobs rows show Not a match with its reason line and Couldn't check with a cause line.
- 375px nav sheet: six items in the right order, Needs you strip with count at the top, user menu at the bottom, no horizontal scroll.

## Findings

### BLOCKER[frontend-engineer] F4: Applications "Board" button does not return to the Board after List was chosen

- Screen: `/applications`, any scenario, 1280px (same logic at 375). Screenshot: `design-review-screens/r1/board-toggle-stuck-on-list-1280.png`.
- Observed: open `/applications?view=list` (or click List). Click Board. The URL becomes `/applications`, the page still shows the List table, and Board has `aria-pressed="false"`. It only changes when the URL carries `?view=board`.
- Cause (apps/web/src/pages/applications/ui/applications-page.tsx): `setView("board")` deletes the `view` param, and with no param the page reads `rememberedView()` from localStorage. The only write to localStorage (`remember`) runs when the URL has a `view` param, so it still holds "list". The spec says default Board and the choice is remembered, so the toggle must work in both directions.
- Fix: call `remember(next)` inside `setView`, or set `view=board` explicitly instead of deleting the param. Add a test: click List, click Board, expect the board.

### BLOCKER[designer] F5: Application detail breadcrumb parent says "Documents" and links to `/documents`, which is no longer in the nav

- Screen: `/applications/:id`, any state, 1280 and 375. Screenshot: `design-review-screens/r1/detail-simple-375.png`.
- Observed: breadcrumb "Documents > Frontend Engineer at Contoso", linking to `/documents`. The six-item nav has no Documents entry, and the user's route to this page is Applications or Home. Two more "Documents" labels sit just below (jump-link row label and the section heading), so the word appears three times in the first screen.
- The design spec says nothing about the breadcrumb (it only adds the Documents section, AC-6.8), so this is a spec gap, not a build defect.
- Fix: spec the parent as "Applications" linking to `/applications`, and drop the "Documents" label from the jump-link row (keep Resume and Cover letter links). Frontend then changes `applicationCopy.documentsPageTitle` use in the breadcrumb.

### BLOCKER[copywriter] F6: Home email-failure alert with Advanced off uses an invented compound and an Operator-only instruction

- Screen: Home, Advanced off, email failure (no fixture; read from `entities/notification/model/copy.ts`, so not seen rendered).
- Observed text for a blocked-application email: "The needs-you email from {time} couldn't be sent from your Gmail account. Nothing was resubmitted or changed. If this keeps happening, check the Gmail app password in the server's environment." Two problems against the voice guide (Plain, Calm; errors give the cause then the next action): "needs-you email" is a coined phrase the user has never seen, and the last sentence tells a person with an invited account to edit a server environment they cannot reach. This alert is shown to the simple (invitee) view by design.
- Fix: "The email about something that needs you, sent at {time}, couldn't be delivered. Nothing was changed. Try again later or tell the person who runs your Eve." Keep the Operator wording only for Operator accounts. For confirmed sends use "The email about your application, sent at {time}, ...".
- Also pass the viewer's role into the string or add a `.invitee` key. The same sentence ("check the Gmail app password in the server's environment") also appears in the Advanced-on string; it is acceptable there only if the viewer is the Operator.

### BLOCKER[frontend-engineer] F7: `/activation` shows the "isn't available on your account yet" note twice

- Screen: `/activation`, invited user with Advanced on, 1280px. Test aid: all `/v1` calls except me/session/notifications answered 409 `feature_not_yet_available` (the fixtures do not return it). Real submission-gated endpoints would fail the same way together.
- Observed: `/blocked` and `/uncertain` show one note and nothing else (no generic error, no retry), as required (screenshot `uncertain-not-available-simulated-1280.png`). `/activation` shows "Automatic applying isn't available on your account yet." twice in a row, once from the status query and once from the lists query (`activation-page.tsx` lines 44 and 53). `/pause-and-cost` shows the note for its status part, so the paths are wired.
- Fix: render the note once when any query on the page is not-yet-available, and suppress the lists alert when the status alert already shows it.
- Not a finding but worth a check: on `/pause-and-cost` the Monthly cost block showed the generic "Couldn't load this page. Try again" under my blanket 409. `monthly-cost.tsx` does not pass `error` to `LoadErrorAlert`. If the cost endpoint is submission-gated for invitees, Backend or Frontend should confirm; if it is not gated, there is no issue.

### BLOCKER[frontend-engineer] F8: no preview fixture reaches Home Not a match, Couldn't check, onboarding step 2 and the three error states

- I could not view Home "Not a match" (with Prepare anyway) or "Couldn't check", onboarding step 2 (drafting and "What Eve read"), `hidden.error`, `settings.advanced.error`, `applications.move.error`, or the Home email-failure alert. Reasons: every seeded posting shares one application URL so a paste always lands on the first Good match; the `newcomer` scenario is a non-Operator with the upload disabled (approval pending), and no scenario has an approved newcomer, so step 2 is unreachable; the error states need a failing-write scenario.
- Fix (small, preview-only): add scenarios `paste-not-a-match`, `paste-evaluation-failed`, `newcomer-approved` (upload works, then drafting, then review), `advanced-write-fails`, `move-fails`, and `email-failed` (Home with a failed blocked-application email). These are verification gaps, not product defects. QA or a third pass should cover the Home result words and the onboarding step.

## Wording judgement (against the voice guide in copy-deck.md)

No wording breaks the voice guide except F6. All eight Frontend proposals are Plain, Honest and Calm, have no em dashes or parentheses, and keep the word budget.

| String | Verdict | Note |
|---|---|---|
| "Needs you" (badge, strip, list word) | Keep | Matches the EXACT glossary word. |
| "Applied" for an automatic send with Advanced off | Keep | True and plain. The Gherkin/glossary allow it as a column word. |
| "See what needs you" | Keep | Plain. On Home it sits under the heading "Needs you", so the link repeats the heading (see P2). |
| "See what Eve is unsure about" | Keep | Honest: it names the actual uncertainty, not a retired noun. |
| "See samples to review" | Keep with P4 | "Samples" is Advanced jargon a simple-mode user has not met. |
| "Eve stopped and needs you." | Keep | Matches the deck line minus the page name. Calm and honest. |
| "Automatic applying isn't available on your account yet." | Keep | Honest and calm. It is a note with an Info icon and no retry, which is right. |
| "Postings Eve ruled out are on the Not a match tab, each with its reason. Nothing was deleted." | Keep | Matches the Empty tone (what appears, where). |

## Proposals for the owner (not blockers)

- P1 Recorded confirmation shows twice: "Confirmed on 8 Nov 2026 / Update" appears under Alert feeds and again under Hiring alert feeds, though one confirmation covers both. A single line at the top of Set up alerts would match the "one step" decision. Low severity.
- P2 Home Needs you row: heading "Needs you" then link "See what needs you". Consider "Open it" or "See details". The row text "1 application is stuck" is fine.
- P3 375px nav sheet has no visible title or close control (its "Sidebar" title is screen-reader only). The designer skill asks every overlay for a visible title slot of 6 words or fewer and a close control. This is the shared shell component, outside this epic; log for a later pass. Nav rows measure 32px high, below the 40 to 44px coarse-pointer target in DESIGN.md (first-pass P6, still unchecked on a coarse pointer).
- P4 With Advanced off, "a sample is waiting for your review" and "See samples to review" use a term the simple user never sees. Consider "a test application is waiting for your review" or fold sample items into "See what needs you".
- P5 `/privacy` with Advanced off still says "Minimal requisition records", "assistant", "Application" and "Outcomes" in capitals ("Clear it to allow a new Application"). The glossary says lowercase "application" in sentences. Not a retired status word, so not blocked.
- P6 Application detail with Advanced off: the Answers used card says "The form hasn't been read yet; it's read at the next 09:00 run." That describes automatic reading the simple user cannot see. Consider hiding the card with Advanced off or saying "Eve fills these in when you apply." Also "Career Profile version 1" (glossary: use "profile").
- P7 Jobs "Couldn't check" causes read "Not checked: the Anthropic API key isn't set on the server. Set it there, then use Check again." and "Use Check again on Jobs" while already on Jobs. An invitee cannot set a server key. Existing text; the Copywriter could add an invitee variant ("Eve can't check this job yet. Try again later.").
- P8 Home "Recent applications" empty line says "Prepared applications appear here after you paste a job." The glossary lists "Prepared" as retired; "Applications Eve prepares appear here after you paste a job." avoids it.
- P9 Public landing page copy still says "every Confirmed Submission and every Blocked Application" (`pages/landing/model/copy.ts`). It is outside the signed-in surfaces in scope and the retirement rule is for the app, but the landing page is where a new user first meets the words. Owner to decide.
- P10 Carried from first pass and still open: P5 (two search sections on Find jobs), P7 (confirm dialog header holds title and description), P8 (Advanced-on Home shows no Needs you section while Blocked exists; confirmed again on `advanced`: Home shows Recent applications with "Needs you" as a row word but no Needs you list).

## TL;DR

- First-pass findings F1, F2 and F3 are fixed and verified at 1280 and 375: one "Confirm you may use these feeds" step and dialog, "Stage" with board words, and the Jobs description line. Plain words hold with Advanced off on every surface I could open, and the old words stay with Advanced on.
- Five blockers. `BLOCKER[frontend-engineer]`: F4 the Board button does not leave List once List was chosen (localStorage never updated, a real defect), F7 duplicate "isn't available" note on `/activation`, F8 missing preview fixtures. `BLOCKER[designer]`: F5 breadcrumb parent "Documents" should be "Applications". `BLOCKER[copywriter]`: F6 the Advanced-off email-failure alert uses "needs-you email" and an Operator-only server instruction.
- All eight proposed new strings pass the voice guide; the not-available note, "Eve stopped and needs you." and the Not a match line are Plain, Honest and Calm. Ten small proposals are listed for the owner.
- Home Advanced-on lazy load passes at both widths: a skeleton shows within 100 ms, no flash of empty content, no horizontal overflow, growth only below the fold.
- Not viewed, so no verdict: Home Not a match and Couldn't check, onboarding step 2, the three error states, the Home email-failure alert rendered, and a coarse-pointer touch-target check. They need fixtures (F8).
