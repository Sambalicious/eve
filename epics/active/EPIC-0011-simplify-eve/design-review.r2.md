# EPIC-0011 Design review r2 (step 6b, third pass)

Candidate: worktree `epic-0011`, branch `epic-0011/simplify-eve`, commit 75defa94. Reviewer: Product Designer, review mode. Baseline: `design-review.r1.md` (second pass, commit b36be83b). Inputs: `design-spec.r1.md`, `copy-deck.md`, `DESIGN.md`.
Build: `EVE_PREVIEW=1` Vite on 127.0.0.1:5403 (MSW fakes). Server stopped after the review. Tooling: Playwright MCP was not available; I used the built-in preview browser at 1280px and 375px (DOM reads, screenshots). Screenshots are in `design-review-screens/r2/` (relative to this folder).
Test aid: the 409 `feature_not_yet_available` states were produced by wrapping `window.fetch` in the page for `/v1/submission*`, `/v1/samples`, `/v1/controls` and clearing the query cache (body shape `{error:{code,message}}`). Data stays on screen when a refetch fails, so the cache had to be cleared first.

## Wave 3 fixes

| Fix | Result | Evidence |
|---|---|---|
| F4 Board/List switch, both ways, persists | PASS | Start on `?view=list`: Board gives `?view=board`, table gone, `aria-pressed` Board true. List gives `?view=list` and the table. Board again works. `localStorage eve-applications-view` follows each click. Loading plain `/applications` after choosing List shows the List (Stage column); after Board it shows the board. `f4-list-remembered-1280.png` |
| F5 breadcrumb and not-found | PASS | Application detail breadcrumb is "Applications > Senior Frontend Engineer at Acme Payments"; the parent links to `/applications`. "Documents" now appears once on the page (the section heading). Not-found page: "This Application doesn't exist or its records were cleared." with link "Back to Applications" to `/applications`. `f5-not-found-1280.png` |
| F6 email-failure alert wording | PASS | Advanced off (`email-failed`): "An email didn't send. The email about something that needs you, sent at 20 Oct 2026, 10:15 WAT, couldn't be delivered. Nothing was changed. Try again later or tell the person who runs your Eve." Action "See what wasn't sent". No Gmail or server wording. Advanced on (`email-failed-advanced`): "The Blocked Application email from 20 Oct 2026, 10:15 WAT couldn't be sent from your Gmail account. Nothing was resubmitted or changed. If this keeps happening, check the Gmail app password in the server's environment." for the Operator. `f6-email-failed-simple-1280.png`, `f6-email-failed-advanced-1280.png` |
| F7 `/activation` note shown once | PASS | `/activation`, `/blocked` and `/uncertain` each show "Automatic applying isn't available on your account yet." exactly once, with the page title and nothing else (no generic error, no retry). `f7-activation-one-note-1280.png` |

## New preview states

| State | Scenario | 1280 | 375 | Result |
|---|---|---|---|---|
| Home Not a match | paste-not-a-match | seen | DOM | Pass. Heading "Not a match", "Backend Engineer · Umbrella", reason "Your profile backs only 60% of the core responsibilities. Your minimum is 70%." (`home.result.reason.weakMatch`), match line, "Prepare anyway" (outline), "Open the job". No "Override". |
| Prepare anyway dialog | same | seen | n/a | Pass. `alertdialog` labelled by its title "Prepare this job anyway?", body per `home.confirm.anyway.body`, focus lands on Cancel, button "Prepare". See P1 for the missing close control. |
| Home Couldn't check | paste-evaluation-failed | seen | seen | Pass. "Eve couldn't finish the check. Try again." (`home.result.reason.couldntCheck`), "Check again", "Open the job". No horizontal overflow at 375. |
| Onboarding step 1 | newcomer-approved | n/a | seen | Pass. Provider-approved line, "Choose a file", drop prompt. |
| Onboarding step 2 | newcomer-approved | n/a | seen | Pass. After upload "Eve is reading your resume." (`upload.reading.status`, a live status). About 4 s later "What Eve read", "Check these facts. Eve uses nothing until you confirm.", fact rows with "From your resume", "Edit facts", "Use this profile". No horizontal overflow. See P2 and P3. |
| Advanced switch error | advanced-write-fails | n/a | seen | Pass. Switch returns to off, inline "Couldn't save that change. Try again." under the switch, matching `settings.advanced.error`. |
| Hidden-route error | advanced-write-fails, `/blocked` | n/a | seen | Pass. Note and button stay; `role="alert"` text "Couldn't turn on Advanced. Try again." matches `hidden.error`; the page content stays below. |
| Board move error | move-fails | n/a | seen | Pass. "Move to…" menu, "Interview" fails, `role="alert"` "Couldn't move the card. It is back where it was. Try again." matches `applications.move.error`. The card stays in Applied and focus returns to the "Move Staff Engineer to…" button. |

Mark as applied (Draft to Applied) uses a different write that this scenario does not fail; it works and announces "Moved to Applied" in a status region. The failing write is on outcome moves (Applied to Interview, Offer, Closed).

375px: no horizontal overflow on any state above (scrollWidth 375). Dialogs and alerts: titles are programmatic labels, focus starts on the safe action (Cancel), error alerts use `role="alert"`, the saving result uses `role="status"`.

## Findings

None. No `BLOCKER[...]` is open.

## Proposals for the owner (not blockers)

- P1 The confirm alertdialogs (Prepare this job anyway?, Mark as applied?) have a title and Cancel but no visible close control on the title line. The designer skill asks every overlay for both. Alertdialogs commonly omit it because Cancel is the exit; the r1 date-and-basis dialog does have a close control. Owner to decide whether alertdialogs are exempt.
- P2 Onboarding drafting status shows a second line, "Drafting your Career Profile from resume.pdf…", under "Eve is reading your resume." The glossary says "profile" in new screens, and the deck has only the first line. Cut the second line or reword to "Drafting your profile from resume.pdf…".
- P3 Step 2 fact rows show raw ids ("fact-team", "fact-checkout") as text under each fact. They come from the fixture facts; Frontend should confirm that the real UI does not render the id. After drafting finishes, focus falls to `body`; moving focus to the "What Eve read" heading would help keyboard and screen-reader users.
- P4 Touch targets at 375: "Check again" 32px, "Turn on Advanced" 28px, nav rows 32px, below the 40 to 44px coarse-pointer target in DESIGN.md (carried from r1 P3; no coarse-pointer check was possible here).
- P5 The email-failure alert is a `role="status"` region. A failed send is in the "persistent alert panel" tier in the spec; `role="alert"` would match.
- P6 Carried from r1 and still open: P1 (Recorded confirmation shown twice on Find jobs), P2, P4 to P9 (small wording and landing-page items), and the Home Needs-you list absent with Advanced on.

## TL;DR

- Verdict: PASS. No open blockers.
- F4 (Board/List both ways, remembered), F5 (Applications breadcrumb and "Back to Applications"), F6 (plain email-failure wording with Advanced off, Operator wording with Advanced on) and F7 (not-available note once on `/activation`, `/blocked`, `/uncertain`) are fixed and verified.
- The previously unviewed states now render and match `copy-deck.md`: Home Not a match and Couldn't check, onboarding step 2 (about 4 s after upload), Advanced switch and hidden-route errors, board move error. No horizontal overflow at 375px; dialogs and alerts carry labels, roles and sensible focus.
- Six small proposals (P1 to P6), none blocking: confirm dialogs lack a close control, extra "Career Profile" drafting line, fixture fact ids and lost focus after drafting, touch-target heights, `role="alert"` for the email alert.
