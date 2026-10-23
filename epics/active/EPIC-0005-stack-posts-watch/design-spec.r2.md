# EPIC-0005 Design Spec: Stack posts (r2)

### Revision r2

Run `epic-0005-g` (follow-ups batch 2), scope `.runs/epic-0005-g/scope.md`, Candidate decision D-E5-23. Revises `design-spec.r1.md`; `diff design-spec.r1.md design-spec.r2.md` shows every change. Inputs added: `architecture.r1.md` "Revision r4", `design-review.md` of run `epic-0005-f` (N-7, N-9), the built `shared/ui/dialog.tsx`, `shared/ui/textarea.tsx` and `features/manage-alert-feeds/ui/verify-alert-source-dialog.tsx`.

1. **N-7: verification dialog fits a 375px phone (binding).** Measured in design-review: at 375×667 a 500-character basis made the dialog 769px tall (title off screen); at 375×812, 501 unbroken emoji made it 1,105px tall (Save unreachable by pointer). Cause: the dialog is centred with no `max-height`, and the textarea grows with its content (`field-sizing: content`) with no cap.

   Choice: **a scrollable dialog body between a pinned title and pinned actions**, plus a cap on the textarea. A textarea cap alone is not enough: with the date error, basis error and server alert all showing, the dialog still reaches about 640px at 375×667, and an on-screen keyboard takes far more. The pinned title and actions keep the Candidate oriented and keep Save one tap away whatever the content. The textarea cap keeps the counter and the basis error next to the text being edited instead of 500 characters below the top of the field.

   | Part | Value |
   |---|---|
   | Dialog panel (`VerifyAlertSourceDialog`'s `DialogContent` only) | `max-height: calc(100dvh - 2rem)` (16px clear above and below, matching the existing 16px side inset `max-w-[calc(100%-2rem)]`); `overflow: hidden`; flex column. Width unchanged (`sm:max-w-lg`). Still centred. |
   | Structure | Today the `<form>` holds title, fields and footer as one flex column. r2: the `<form>` fills the panel (`flex: 1 1 auto; min-height: 0`, flex column, 16px gap) and wraps the fields in one body element between `DialogHeader` and `DialogFooter`. Footer buttons stay inside the form so Enter and Save still submit. |
   | Title (`DialogHeader`) | `flex: none`; unchanged look (title, `border-b`, `pb-4`). Never scrolls. |
   | Body (date field, basis field, counter row, field errors, form alert) | `flex: 1 1 auto; min-height: 0; overflow-y: auto; overscroll-behavior: contain`. Bleeds to the panel edge (`-mx-6 px-6`) with 4px vertical padding inside (`py-1`) so focus rings (3px) are not clipped. Gap between fields stays 16px. |
   | Actions (`DialogFooter`) | `flex: none`; unchanged look (top border, muted fill, buttons stacked below 640px). Never scrolls. |
   | Basis textarea | Grows with content from its 64px minimum (`min-h-16`) to **192px** (`max-h-48`), then scrolls inside (`overflow-y: auto`). Keeps `overflow-wrap: anywhere`. No `maxLength` (r1 rule stands). |

   Resulting budget at 375×667 with no keyboard: panel 635px; title about 69px; stacked actions about 121px; body about 413px. Date field, basis field with a full 192px textarea, helper and counter, and one field error fit in about 362px; the form alert as well (about 448px) scrolls the body by about 35px. At 375×812 the panel is 780px and everything fits without scrolling. At 1280 nothing changes visually: the content is shorter than the panel.

   Behaviour:
   - Focus on a validation error (first invalid field) and on the form alert scrolls that element into view inside the body (`scrollIntoView({ block: "nearest" })`, instant, no smooth scroll). The title and actions do not move.
   - The body is a scroll container, not a focus stop: it holds focusable fields, so keyboard scrolling follows focus. Tab order is unchanged: title (not focusable), date, basis, alert when shown, Cancel, Save, close button.
   - With an on-screen keyboard, `100dvh` follows the visible viewport where the browser resizes it (Chrome on Android). Where it does not (iOS Safari), the browser scrolls the focused field into view as it does today; the title and actions stay attached to the panel. Review checks both.
   - No new motion. The header divider stays a permanent hairline, as built.
   - Scope: this layout applies to `VerifyAlertSourceDialog` only. `shared/ui/dialog.tsx` keeps its defaults, so no other dialog changes. If Frontend prefers a reusable `DialogBody` slot in `shared/ui/dialog.tsx`, it must default to no scroll and no height cap.

   Acceptance (Designer review, Playwright at 375×667, 375×812 and 1280×800): with a 500-character prose basis, with 501 unbroken emoji, and with date error, basis error and form alert shown together, the title's top and Save's bottom are inside the viewport, the panel is at most viewport height minus 32px, and the basis text and the alert are reachable by scrolling the body.

2. **N-9: the three r1 copy keys get design slots.** Copy deck r1 keyed `C-SP-FEED-LABEL-ERR-CHARS`, `C-SP-VERIFY-BASIS-ERR-CHARS` and `C-SP-EMAIL-TEXT-SUMMARY` in the slot pattern without a design-spec row. They now have rows in Copy slots and, for the two field errors, in the Feedback matrix, and F3 step 4 and F4 step 3 name them. The keys keep the deck's names. Architecture r4 widens `invalid_characters` to C1, bidi and three invisible characters; the slot intent ("hidden characters") already covers them, so no copy change follows.

3. **New slot for the registration lock timeout (architecture r4 item 3).** `POST /alert-feeds` answering `503 service_unavailable` (with `Retry-After: 5`) shows new slot `C-SP-FEED-ERR-BUSY` in the registration form alert, instead of `C-SP-FEED-ERR-NET`. Same placement, tone, icon and focus as `C-SP-FEED-ERR-NET`: destructive `Alert` above Add, `CircleAlert`, input kept, focus to the alert. It says Eve was briefly busy, nothing was saved, and to try again in a few seconds. The 5xx server message is still never shown. No automatic retry and no countdown: the Candidate presses Add again. Every other 5xx keeps `C-SP-FEED-ERR-NET`. The verification save and feed removal set no lock timeout (architecture r4) and get no busy slot.

### Revision r1

Revises `design-spec.md` for `prd.r1.md` (Candidate decisions D-E5-1 to D-E5-8, 2026-10-21) and Gherkin r1 (`gherkin/README.md`, 274 scenarios). `diff design-spec.md design-spec.r1.md` shows every change; the list below is the reason for each.

1. **Redirect gets its own reason (D-E5-1).** `C-SP-FEED-ERR-UNEXPECTED` / `C-SP-FAIL-UNEXPECTED` now cover a non-200, non-redirect status only. New `C-SP-FEED-ERR-REDIRECT` (registration field error) and `C-SP-FAIL-REDIRECT` (row reason and email reason). The two PRD-fixed phrases "Unexpected response" and "Redirected (not followed)" are fixed text in the reason slots. Six reason codes now (BLOCKER[architect] updated).
2. **Mask shape (D-E5-2).** `{last6}` is the last 6 digits of the whole URL with slashes ignored, rendered `…{last6}` (no slash). Fewer than 6 digits in the URL shows all of them (`/1/2` → `…12`). An unlabelled feed's name is now just "Alert feed" and the masked URL follows it, as Gherkin asserts ("Alert feed" with "142"); the old "Alert feed {last6}" duplicated the digits on one row. Posts source and email failure lines carry the mask too.
3. **Full URL only at registration (D-E5-5).** No reveal, copy or edit control on a feed row. New helper `C-SP-FEEDS-CHANGE-HELP` under "Your feeds" says how to change a URL (remove, then add the new one). The UI never renders the full URL from the registration response; it uses the response only to insert the row (name + mask).
4. **No snippets in email (D-E5-4).** Already true in `design-spec.md`; B4 now says so in the order diagram as well, and a post with an empty title uses `C-SP-UNTITLED-*` in email.
5. **New-post window (D-E5-3).** The page never says "new". The email does not name the window either, because it moves (last sent summary, or 24 hours on the first). `C-SP-EMAIL-NONE-NEW` becomes "no new Stack posts" with no time phrase.
6. **Sidebar (D-E5-6)** and **2-line snippet at 375px (D-E5-7)** confirmed; old Open questions 1 and 2 closed. The B3 row-line exception now cites D-E5-7 as approval.
7. **Fixed read times (D-E5-8).** "Every 6 hours" is replaced by the four WAT times wherever the page says when Eve reads: `C-SP-FEEDS-DESC`, `C-SP-PAUSED`, `C-SP-POSTS-EMPTY-WAITING-BODY`. I did not add a per-row "next read" line: the description already gives the times, and ten rows repeating them is noise.
8. **Copy slots mapped to Gherkin.** The slot table's last column now cites feature file and scenario title (abbreviations below the table heading) instead of PRD AC numbers. The feedback matrix reaches the same scenarios through its slot IDs.
9. **Empty title (Gherkin README note).** New `C-SP-UNTITLED-POST` / `C-SP-UNTITLED-ARTICLE`: visible link text and accessible name for a post whose title is empty. Replaces the r0 fallback (canonical path as link text), which read as a URL dump.
10. **5xx and network (Gherkin README note, AC 1.2).** This page follows the EPIC-0004 r1 rule, no exception: 4xx `error.message` verbatim; any Eve API 5xx and any network failure show the write's fixed `*-ERR-NET` retry line. An upstream Google 500 during the registration fetch is not an Eve 5xx: Eve answers 400 with reason "Unexpected response", which goes to the URL field.
11. **Icons where they aid scanning (Candidate request).** Lucide only, all present in the installed `lucide-react` 1.58. Added: `Trash2` on Remove, `Rss` before a post's source, `CalendarDays` before a post's date, `Clock` before a feed's last-read line in place of the muted `Check` (it states a time, not a verdict), `Info` on the change-URL helper. Not added: icons on section titles (DESIGN.md keeps titles plain). Reason lines get no per-reason icon: the `CircleX` Failing badge is what the eye looks for, and six different glyphs would compete with it. Full list in the inventory.
12. Housekeeping: Inputs line updated, the copy table's "PRD AC" column is now "Gherkin", Open questions renumbered, one new open question (mask on labelled email failure lines), BLOCKER[architect] widened to six codes and a server-side mask.

Input: `prd.r1.md` (EPIC-0005), `gherkin/*.feature` r1 and `gherkin/README.md`, Candidate decisions 2026-10-21 (D-E5-1 to D-E5-8), `DESIGN.md`, EPIC-0004 `design-spec.r1.md` (format, Job criteria anchor, error routing), EPIC-0001 `design-spec.r4.md` (status vocabulary, email content rules). Grounded in the built web app: `AppShell`, `app-sidebar.tsx` nav groups, `Section` / `SectionNote` / `QuietEmpty` / `SectionStack`, `LoadErrorAlert`, the Job Sources page (`RemoteBoardsTable`, `MarkVerifiedDialog`), `ExternalButton`, `PostingList` row rhythm, `formatWatDate` / `formatWatDateTime`, and `renderDailySummary` in `apps/api/src/notification/email-content.ts`. The app shell, 1120px list column, sidebar, breakpoints and list-as-rows rule are approved; this spec composes inside them and changes no layout or breakpoint. `architecture.md` was being written in parallel and was not available to this revision.

Copy slot IDs use the repository's `C-<AREA>-<NAME>` form (EPIC-0004 used `C-JC-*`), here `C-SP-*`. The Copywriter's deck uses the same keys.

### UX flows

#### Prerequisites

Signed-in dashboard session (EPIC-0001 F0, `RequireSession`). An unauthenticated visit to `/stack-posts` goes to sign-in. An expired session on any write goes to sign-in with the existing `C-AUTH-2` copy. Every write (verification, register feed, remove feed) sends the CSRF token (AC 1.2).

#### F1. Open a fresh stack search (user story 1, AC 2.1 to 2.5, 2.7, 2.8)

1. Candidate selects **Stack posts** in the sidebar (Work group, after Documents, icon `Newspaper`). Route `/stack-posts`. Document title `C-SP-PAGE-TITLE`.
2. The page shows three sections in order: Search links, Alert feeds, Posts (AC 1.1).
3. Search links lists one row per group of up to 8 terms. Each row is labelled by its terms (`C-SP-GROUP-LABEL`, e.g. "React, TypeScript, Next.js") and holds three external links: LinkedIn posts (`C-SP-LINK-LI`), Google posts (`C-SP-LINK-G-POSTS`), Google articles (`C-SP-LINK-G-ARTICLES`).
4. Candidate activates a link. It opens in a new tab with `rel="noopener noreferrer"` (AC 1.4). Eve makes no request.
5. The section description says excluding hiring posts is a hint, not a filter (`C-SP-LINKS-DESC`, AC 2.7).
6. After a Job criteria save in Settings, the next load of this page shows the new groups (AC 2.8). No live update while the page is open.

**Empty criteria (AC 2.9).** Both lists empty: the section shows `QuietEmpty` (`C-SP-LINKS-EMPTY-TITLE`, `C-SP-LINKS-EMPTY-BODY`) with an outline link `C-SP-LINKS-EMPTY-ACTION` to `/settings#job-criteria`. No group rows, no Alerts queries.

#### F2. Copy a Google Alerts query (user story 2, AC 2.6)

1. Under each group row, a disclosure button `C-SP-ALERTQ-TOGGLE` is collapsed by default.
2. Expanded, it shows the setup line `C-SP-ALERTQ-HOWTO` with the external link `C-SP-ALERTQ-OPEN` to `https://www.google.com/alerts`, then two read-only query blocks: posts (`C-SP-ALERTQ-POSTS-LABEL`) and articles (`C-SP-ALERTQ-ARTICLES-LABEL`), each with a Copy button (`C-SP-COPY`).
3. Candidate activates Copy. The query text goes to the clipboard. The button label changes to `C-SP-COPIED` with a `Check` icon for 2 s, then reverts; the page's polite live region says `C-SP-LIVE-COPIED` (AC 1.3). Focus stays on the button.
4. Clipboard refused (permissions, insecure context): inline line under that block `C-SP-COPY-ERR`; the query text is selected so Ctrl/Cmd+C works. No toast.
5. Candidate creates the alert in Google, sets "Deliver to" to "RSS feed", copies the feed URL, returns to Eve and pastes it under Alert feeds (F4).

#### F3. Record permitted use (user story 3, AC 3.1 to 3.4)

1. Alert feeds section opens with the verification row: name `C-SP-VERIFY-SOURCE`, and either the badge `C-SP-VERIFY-NONE` (outline, `ShieldQuestionMark`) with `C-SP-VERIFY-WHY`, or the badge `C-SP-VERIFY-DONE` (success, `ShieldCheck`) with `C-SP-VERIFY-RECORD` ("Verified {date}: {basis}").
2. Not verified: filled button `C-SP-VERIFY-ACTION` (the page's one primary in this state). Verified: outline button `C-SP-VERIFY-UPDATE`.
3. Either opens the verification dialog (same layout as the built `MarkVerifiedDialog`): title `C-SP-VERIFY-DIALOG-TITLE`; date `C-SP-VERIFY-DATE-LABEL` (native date input, default today in WAT, `max` = today WAT); basis textarea `C-SP-VERIFY-BASIS-LABEL` with helper `C-SP-VERIFY-BASIS-HELP` and counter `C-SP-VERIFY-BASIS-COUNT`; Cancel `C-SP-CANCEL`; submit `C-SP-VERIFY-SUBMIT` / `C-SP-SAVING`. Update pre-fills the stored date and basis.
4. Validation on submit (client) and API 400 field errors (server) map to the field: date missing or not a real date `C-SP-VERIFY-DATE-ERR`; date after today WAT `C-SP-VERIFY-DATE-FUTURE`; basis blank after trim `C-SP-VERIFY-BASIS-ERR`; basis over 500 after trim `C-SP-VERIFY-BASIS-LONG`; basis with a disallowed character `C-SP-VERIFY-BASIS-ERR-CHARS` (r2 name; order per architecture r1 item 4: blank, then characters, then length). Focus goes to the first invalid field. The textarea has no `maxLength` (a paste must reach the 500 check and its message, same reason as EPIC-0004's Match input).
5. Success: dialog closes, toast `C-SP-VERIFY-SAVED`, focus returns to the row button (now `C-SP-VERIFY-UPDATE`). The feed list and form (F4) appear.
6. Other failure: destructive `Alert` inside the dialog above the footer: 4xx API message verbatim (`C-SP-ERR-API`), or `C-SP-VERIFY-ERR-NET` for any 5xx, any network failure and a 4xx without a message (EPIC-0004 r1 rule: a 5xx server message is never shown). Input stays. Focus moves to the alert.
7. No "remove verification" control (AC 3.4).

#### F4. Register an Alert feed (user story 4, AC 4.1 to 4.4)

1. Verified only. Below the verification row: subsection title `C-SP-FEEDS-TITLE` with counter `C-SP-FEEDS-COUNT`, the feed rows (F5), then the registration form.
2. Form: URL field `C-SP-FEED-URL-LABEL` (`type="url"`, `inputmode="url"`, `autocomplete="off"`, `spellcheck="false"`, placeholder `C-SP-FEED-URL-PLACEHOLDER`, helper `C-SP-FEED-URL-HELP`); label field `C-SP-FEED-LABEL-LABEL` + `C-SP-OPTIONAL`, helper `C-SP-FEED-LABEL-HELP`; filled button `C-SP-FEED-ADD` (the page's one primary in the verified state). No `maxLength` on either input (messages must be reachable).
3. Client validation on submit, then on every change once an error shows (EPIC-0004 rule). Trim, then check in order and show the first failure: list already holds 10 → `C-SP-FEED-ERR-LIMIT` (under URL); URL fails AC 4.2 → `C-SP-FEED-URL-ERR-FORMAT`; URL already registered → `C-SP-FEED-URL-ERR-DUP`; label with a disallowed character → `C-SP-FEED-LABEL-ERR-CHARS`; label over 60 → `C-SP-FEED-LABEL-ERR-LONG` (r2 name). The form is never disabled at 10, so the limit message is reachable (AC 4.3).
4. Pass: POST with CSRF. Button shows spinner and `C-SP-FEED-CHECKING` (Eve fetches the feed once). Inputs read-only, form `aria-busy`.
5. Success: toast `C-SP-FEED-ADDED`. Form clears. The new row appears at the end of the list with its name, masked URL and last read time. Posts refetches, so items from that fetch appear. Counter updates. Focus stays on the URL input. The registration response carries the full URL (D-E5-5); the UI reads only the label, mask and last-read time from it and never renders the URL, so the first sight after the Candidate's own paste is the mask.
6. Fetch refused (AC 4.4, 6.2): nothing stored, input kept, reason under the URL field with `aria-invalid`, one slot per reason code: `C-SP-FEED-ERR-UNREACHABLE`, `-UNEXPECTED` (non-200, non-redirect, e.g. Google answered 404 or 500), `-REDIRECT` (3xx, not followed), `-NOTFEED`, `-TOOLARGE`, `-TIMEOUT`. Each starts with its fixed reason phrase from `C-SP-FAIL-*` so the Candidate sees the same words here as on a failing row later (Gherkin "Registration and a scheduled read report the same reason for the same response"). Server-side format, duplicate and limit refusals map to the step 3 slots. Focus moves to the URL input.
7. Other 4xx (CSRF, `job_source_not_verified` or the Architect's equivalent): destructive `Alert` above Add with the message verbatim (`C-SP-ERR-API`). Eve API `503 service_unavailable`: `C-SP-FEED-ERR-BUSY` (r2, a lock timeout; nothing saved). Any other Eve API 5xx, network failure, or 4xx without a message: `C-SP-FEED-ERR-NET`. Input kept; focus to the alert. A Google 5xx inside the registration fetch is step 6 ("Unexpected response"), not this step.
8. Global pause: registration still works (AC 6.6). The only pause UI is the section note (F5 step 5).

#### F5. Watch feed health and remove a feed (AC 4.5 to 4.8, 6.6, 7.4)

1. Each feed row: display name (label, or `C-SP-FEED-FALLBACK-NAME` "Alert feed"), masked URL in mono `C-SP-FEED-MASKED` ("…142"), status. Mask (D-E5-2): the last 6 digits of the whole URL with slashes ignored; all digits when the URL has fewer than 6. The API supplies the mask; the client never derives it.
2. Status:
   - **Reading**: plain line, muted `Clock` icon, `C-SP-FEED-LASTREAD`. No badge: it is the common, healthy case, and a badge on every row would hide the failing ones.
   - **Failing**: destructive badge `C-SP-FEED-FAILING` (`CircleX`), then `C-SP-FEED-FAIL-REASON` with the reason phrase from `C-SP-FAIL-*` (keyed by stored reason code, six codes) and time, then `C-SP-FEED-LASTREAD` when a good read exists.
   - **Never read** cannot occur: registration requires one good fetch.
3. No edit, reveal or copy-URL control on a row (D-E5-5; Gherkin "The Candidate changes a feed URL by removing the feed and registering the new URL" asserts the row offers none). Helper `C-SP-FEEDS-CHANGE-HELP` (`Info` icon, 13px muted) sits once under the "Your feeds" heading, only when at least one feed exists.
4. Remove: ghost button `C-SP-FEED-REMOVE` with `Trash2` icon, accessible name `C-SP-FEED-REMOVE-SR`. Opens the built `ConfirmDialog`: title `C-SP-REMOVE-TITLE`, body `C-SP-REMOVE-BODY`, destructive confirm `C-SP-REMOVE-CONFIRM`, `C-SP-CANCEL`. Success: toast `C-SP-REMOVE-DONE`, row leaves, counter updates; focus to the next row's Remove, else the previous row's, else the URL input. Its posts now show `C-SP-SOURCE-REMOVED`. Failure: `Alert` in the dialog (`C-SP-ERR-API` for 4xx with message / `C-SP-REMOVE-ERR-NET` for 5xx, network, 4xx without message); dialog stays open; the row stays.
5. Global pause on: `SectionNote` under the section header, `CirclePause`, `C-SP-PAUSED`. No action: the global automation banner owns Resume. A cost-ceiling pause shows nothing here (AC 6.5).
6. Full feed URLs never render after registration (AC 7.4, D-E5-5): not in rows, toasts, errors, dialogs or the posts list. The registration input clears on success, so a reload shows an empty form (Gherkin "After registration no response or page shows the full feed URL again").

#### F6. Read Stack posts (user story 5, AC 7.1 to 7.3, 5.6, 5.7)

1. Posts lists 50 per page, newest first.
2. Row: title as external link, kind badge (`C-SP-KIND-POST` / `C-SP-KIND-ARTICLE`), snippet (2-line clamp at every width, D-E5-7), meta line: date (`C-SP-POSTED` or `C-SP-FOUND`), matched technology chips or `C-SP-NO-TECH`, source (`C-SP-SOURCE` with the feed's display name, which for an unlabelled feed is "Alert feed" plus its mask, or `C-SP-SOURCE-REMOVED`).
   - **Empty title** (AC 5.5 keeps such posts): the link text is `C-SP-UNTITLED-POST` or `C-SP-UNTITLED-ARTICLE` by kind, in muted text, so the link still has a visible label and an accessible name. Empty snippet: the snippet line is omitted (row shrinks; no placeholder).
3. Pagination below the list when there is more than one page: `C-SP-PAGE-PREV`, `C-SP-PAGE-STATUS`, `C-SP-PAGE-NEXT`. Both buttons always render for layout stability; the unavailable one is `aria-disabled` and muted. Page lives in the URL (`?page=2`) so Back works. On change, the old page stays visible with `aria-busy` (placeholder data, as on Postings), then the new page replaces it, the view scrolls to the Posts heading and focus moves to it.
4. Empty states (AC 7.3), each a `QuietEmpty` inside the section, chosen in this order:
   - Not verified: `C-SP-POSTS-EMPTY-UNVERIFIED-TITLE`, `-BODY`, link `C-SP-POSTS-EMPTY-UNVERIFIED-ACTION` → `#alert-feeds` (focus to the Alert feeds heading).
   - Verified, zero feeds, zero posts: `C-SP-POSTS-EMPTY-NOFEEDS-TITLE`, `-BODY`.
   - Feeds registered, zero posts: `C-SP-POSTS-EMPTY-WAITING-TITLE`, `-BODY`.
   - Zero feeds but posts remain (all feeds removed): list shows normally.
   - Stale `?page=` beyond the last page: replace with the last page; non-numeric → page 1.
5. No link from a Stack post to Postings, Applications or any Eve action (AC 9.1). No hide, save or search.

#### F7. Daily summary email (user story 6, AC 8)

See B4.

### References

Mobbin searches run (web, Mobbin responded): RSS feed management with add-URL field and list; copy-to-clipboard snippet with copied confirmation; list of saved articles with title, source, date, tags and pagination; integration list with failing sync and last-synced time.

| Screen | Reference | Adopt | Reject |
|---|---|---|---|
| Alert feeds, register form | [Plain, Knowledge sources](https://mobbin.com/screens/55a23b0b-bc0b-4ced-aaf4-f23f14f69626) | URL input with its Add button inline in the section; added item becomes a row with a "last indexed" status line | Item inside a bordered card; tag chips per item |
| Alert feeds, rows | [Gumloop, Connectors](https://mobbin.com/screens/50de7372-2322-48d0-92db-380153b66a09) | One row per connection with "Last refreshed" | Relative time; we show absolute WAT time per the date rule |
| Alert feeds, rows | [Delphi, Knowledge Feeds](https://mobbin.com/screens/96323107-29ba-4cda-99d8-a86ba32b7c6c) | Name + last synced in a quiet row; action at row end | Overflow `…` menu for a single action; Remove stays a visible ghost button |
| Alert feeds, failing | [Meetup, Mailchimp sync](https://mobbin.com/screens/9a6077fe-c60a-4d32-8ce4-743766568e57) | Destructive pill with icon beside the item | "Reconnect": a failing feed has no in-Eve fix |
| Alert feeds, healthy | [Replit, Integrations](https://mobbin.com/screens/a6d01421-edf4-4644-8cb9-925132ba9fe8) | Status as icon + text | Coloured dot alone (colour-only signal) |
| Search links, queries | [Square, Embed code](https://mobbin.com/screens/60aea69d-cfa7-4c16-b860-29895a5b974c) | Read-only code block with a labelled Copy in its header | Modal container |
| Search links, queries | [Sweatpals, Copy Code](https://mobbin.com/screens/6390a088-2986-4c52-a9f1-032dcb60afeb) | Instruction line above the snippet, Copy beside it | Success toast per copy |
| Search links, queries | [MagicPath, Theme code](https://mobbin.com/screens/68f4e37d-ad7f-4ecd-a944-33465a13f374) | Small outline Copy, mono text | Line numbers |
| Posts list | [NYT, Reading List](https://mobbin.com/screens/bee7bc73-a211-448d-ae1b-e022bd1b09ed) | Title, short dek, byline-sized meta; hairline rows; text only | Thumbnails; serif |
| Posts list | [Buffer, Feeds](https://mobbin.com/screens/f5858449-ce6b-4c4a-86e4-78a5413b5764) | Title, source name and time per item, newest first | Images; grouping by feed (our list merges feeds) |
| Posts list | [Canny, Changelog](https://mobbin.com/screens/b4e59be4-edb7-4794-b82e-f5f221324ab0) | Small kind badge beside the title | Full body inline |

### Screen blueprints

#### Page frame (`/stack-posts`)

- Sidebar (D-E5-6): `NavItem` `C-SP-NAV`, `Newspaper` icon, Work group, directly after Documents (Gherkin "The sidebar has a "Stack posts" entry in the Work group after Documents that opens the Stack posts page").
- `AppShell title={C-SP-PAGE-TITLE}`. Content column `max-w-[1120px] px-4 lg:px-6` (Job Sources pattern), `SectionStack`. All three sections use `layout="stack"`: this is a list page, not a settings page.
- Section ids: `search-links`, `alert-feeds`, `posts`.
- One filled button per view: `C-SP-VERIFY-ACTION` when not verified, `C-SP-FEED-ADD` when verified.

#### B1. Search links

- **Goal**: open a past-week search for stack posts.
- **Primary action**: none filled; the links are links. The page primary sits in Alert feeds.
- **Reading order**:
  1. Heading `C-SP-LINKS-TITLE` (h2), description `C-SP-LINKS-DESC`. `Section actions`: ghost link `C-SP-LINKS-EDIT` → `/settings#job-criteria` (hidden in the empty state).
  2. Group rows (`ul`, hairline rows). Each:
     a. Meta label `C-SP-GROUP-N` (only with 2+ groups).
     b. Group label `C-SP-GROUP-LABEL` (14px medium; never truncated).
     c. Three built `ExternalButton`s (outline `sm`, `ExternalLink` icon, sr-only `C-SP-NEWTAB`), accessible names `C-SP-LINK-*-SR`.
     d. Ghost `sm` disclosure `C-SP-ALERTQ-TOGGLE` (`ChevronDown`, `aria-expanded`, `aria-controls`). Panel: `C-SP-ALERTQ-HOWTO` + inline external link `C-SP-ALERTQ-OPEN`; two blocks, each a meta label, mono 12.5px text in a `SectionNote` inset (`select-all`, `[overflow-wrap:anywhere]`), and an outline `sm` Copy (`Copy` icon) top right; `C-SP-COPY-ERR` under a block when copy fails.
  3. Or the empty state: `QuietEmpty` (`ListChecks`), `C-SP-LINKS-EMPTY-TITLE`, `C-SP-LINKS-EMPTY-BODY`, outline `ButtonLink` `C-SP-LINKS-EMPTY-ACTION`.
- **Disclosure**: Alerts queries, per group, collapsed. Query operators never appear in link labels.
- **Wireframe, 375px**:

```
┌───────────────────────────────────────┐
│ Search links           Change stack   │ C-SP-LINKS-TITLE, C-SP-LINKS-EDIT
│ Past-week searches from your job      │ C-SP-LINKS-DESC
│ criteria. Hiring posts may still show.│
│ ───────────────────────────────────── │
│ GROUP 1 OF 2                          │ C-SP-GROUP-N
│ React, TypeScript, Next.js, NestJS,   │ C-SP-GROUP-LABEL
│ Node.js, GraphQL, Tailwind CSS, Vite  │
│ [LinkedIn posts ↗] [Google posts ↗]   │ C-SP-LINK-LI, C-SP-LINK-G-POSTS
│ [Google articles ↗]                   │ C-SP-LINK-G-ARTICLES (wraps)
│ ▸ Google Alerts queries               │ C-SP-ALERTQ-TOGGLE
│ ───────────────────────────────────── │
│ GROUP 2 OF 2                          │
│ Playwright, AWS                       │
│ [LinkedIn posts ↗] [Google posts ↗]   │
│ [Google articles ↗]                   │
│ ▾ Google Alerts queries               │ expanded
│ Create an alert with a query, set     │ C-SP-ALERTQ-HOWTO
│ "Deliver to" to "RSS feed", then paste│
│ its feed URL under Alert feeds.       │
│ Open Google Alerts ↗                  │ C-SP-ALERTQ-OPEN
│ POSTS                        [⧉ Copy] │ C-SP-ALERTQ-POSTS-LABEL, C-SP-COPY
│ ┌───────────────────────────────────┐ │
│ │ site:linkedin.com/posts           │ │ mono, select-all
│ │ ("Playwright" OR "AWS") -hiring   │ │
│ │ -job                              │ │
│ └───────────────────────────────────┘ │
│ ARTICLES                   [✓ Copied] │ C-SP-COPIED (2 s)
│ ┌───────────────────────────────────┐ │
│ │ site:linkedin.com/pulse (…)       │ │
│ └───────────────────────────────────┘ │
└───────────────────────────────────────┘
```

- **Wireframe, 1280px** (from md the row is a grid: label column `minmax(0,20rem)`, links column; the panel spans the full row width below; the two query blocks sit side by side from lg):

```
Search links                                                          Change stack
Past-week searches from your job criteria. Hiring posts may still show.
──────────────────────────────────────────────────────────────────────────────────
GROUP 1 OF 2
React, TypeScript, Next.js, NestJS,    [LinkedIn posts ↗] [Google posts ↗] [Google articles ↗]
Node.js, GraphQL, Tailwind CSS, Vite   ▸ Google Alerts queries
──────────────────────────────────────────────────────────────────────────────────
GROUP 2 OF 2
Playwright, AWS                        [LinkedIn posts ↗] [Google posts ↗] [Google articles ↗]
                                       ▾ Google Alerts queries
 Create an alert with a query, set "Deliver to" to "RSS feed", then paste its feed URL under Alert feeds.  Open Google Alerts ↗
 POSTS                              [⧉ Copy]   ARTICLES                             [⧉ Copy]
 ┌────────────────────────────────────────┐    ┌────────────────────────────────────────┐
 │ site:linkedin.com/posts ("Playwright"… │    │ site:linkedin.com/pulse ("Playwright"… │
 └────────────────────────────────────────┘    └────────────────────────────────────────┘
```

Empty criteria (built `QuietEmpty`; stacked below sm, row from sm):

```
┌───────────────────────────────────────┐
│ (☰✓)                                  │
│ No stack saved yet                    │ C-SP-LINKS-EMPTY-TITLE
│ Links come from Frameworks and        │ C-SP-LINKS-EMPTY-BODY
│ Technologies in your job criteria.    │
│ [ Add job criteria ]                  │ C-SP-LINKS-EMPTY-ACTION (outline)
└───────────────────────────────────────┘
```

(Example strings in wireframes are placeholders; the copy deck is authoritative.)

#### B2. Alert feeds (`#alert-feeds`)

- **Goal**: let Eve read the Candidate's Google Alerts feeds, after permitted use is recorded.
- **Primary action**: `C-SP-VERIFY-ACTION` (not verified) or `C-SP-FEED-ADD` (verified).
- **Reading order**:
  1. Heading `C-SP-FEEDS-SEC-TITLE` (h2, `tabIndex=-1`), description `C-SP-FEEDS-DESC`.
  2. `C-SP-PAUSED` note, only during a global pause.
  3. Verification row (Job Sources `Verification` shape): `C-SP-VERIFY-SOURCE`; badge; `C-SP-VERIFY-WHY` or `C-SP-VERIFY-RECORD`; button.
  4. Not verified: nothing more. No locked form: the row already says why and what to do.
  5. Verified: `C-SP-FEEDS-TITLE` (h3) with `C-SP-FEEDS-COUNT` right-aligned; `C-SP-FEEDS-CHANGE-HELP` when ≥ 1 feed; feed rows or `C-SP-FEEDS-NONE`; registration form with its alert slot and `C-SP-FEED-ADD`.
- **Disclosure**: Google Alerts setup lives in Search links; `C-SP-FEED-URL-HELP` points there.
- **Feed row**: line 1 name (14px medium, wraps) + masked URL (mono 12.5px muted, `…142`); line 2 status; line 3 failure detail when failing. Remove (`Trash2` + text) top-aligned at row end. Max 3 lines.
- **Wireframe, 375px (verified, one healthy feed, one failing)**:

```
┌───────────────────────────────────────┐
│ Alert feeds                           │ C-SP-FEEDS-SEC-TITLE
│ Eve reads your Google Alerts feeds at │ C-SP-FEEDS-DESC
│ 02:00, 08:00, 14:00 and 20:00 WAT.    │
│ ┌ (⏸) Scheduled reads are paused… ──┐ │ C-SP-PAUSED (only when paused)
│ └───────────────────────────────────┘ │
│ Google Alerts feeds                   │ C-SP-VERIFY-SOURCE
│ (🛡✓ Verified)                         │ C-SP-VERIFY-DONE
│ Verified 21 Oct 2026: Reviewed Google │ C-SP-VERIFY-RECORD
│ Alerts help on RSS delivery…          │
│ [ Update verification ]               │ C-SP-VERIFY-UPDATE (outline)
│ ───────────────────────────────────── │
│ Your feeds                    2 of 10 │ C-SP-FEEDS-TITLE, C-SP-FEEDS-COUNT
│ ⓘ To change a feed's URL, remove it   │ C-SP-FEEDS-CHANGE-HELP
│ and add the new one.                  │
│ ───────────────────────────────────── │
│ React and TypeScript      [🗑 Remove] │ name, C-SP-FEED-REMOVE
│ …482913                               │ C-SP-FEED-MASKED
│ 🕓 Last read 21 Oct 2026, 20:00 WAT   │ C-SP-FEED-LASTREAD
│ ───────────────────────────────────── │
│ Alert feed                [🗑 Remove] │ C-SP-FEED-FALLBACK-NAME
│ …771204                               │
│ (⊗ Failing) Redirected (not followed) │ C-SP-FEED-FAILING, C-SP-FEED-FAIL-REASON
│ · 21 Oct 2026, 14:00 WAT              │ (C-SP-FAIL-REDIRECT)
│ Last read 20 Oct 2026, 20:00 WAT      │ C-SP-FEED-LASTREAD
│ ───────────────────────────────────── │
│ Feed URL                              │ C-SP-FEED-URL-LABEL
│ ┌───────────────────────────────────┐ │
│ │ https://www.google.com/alerts/fe… │ │ C-SP-FEED-URL-PLACEHOLDER
│ └───────────────────────────────────┘ │
│ (!) This feed is already registered.  │ C-SP-FEED-URL-ERR-DUP (when refused)
│ The RSS link from your Google alert.  │ C-SP-FEED-URL-HELP
│ Label (optional)                      │ C-SP-FEED-LABEL-LABEL, C-SP-OPTIONAL
│ ┌───────────────────────────────────┐ │
│ └───────────────────────────────────┘ │
│ Shown in the list and email.          │ C-SP-FEED-LABEL-HELP
│ [            Add feed             ]   │ C-SP-FEED-ADD (filled, full width <640)
└───────────────────────────────────────┘
```

Not verified, 375px:

```
┌───────────────────────────────────────┐
│ Alert feeds                           │
│ Eve reads your Google Alerts feeds at…│
│ Google Alerts feeds                   │ C-SP-VERIFY-SOURCE
│ (🛡? Not verified)                     │ C-SP-VERIFY-NONE
│ Record that reading these feeds is    │ C-SP-VERIFY-WHY
│ permitted before Eve reads any. Search│
│ links work without it.                │
│ [      Record verification      ]     │ C-SP-VERIFY-ACTION (filled)
└───────────────────────────────────────┘
```

- **Wireframe, 1280px** (from lg: rows are a grid: name + masked URL `minmax(0,1fr)`, status `minmax(0,1.4fr)`, Remove `auto`; the form is one row: URL `flex-[2]`, Label `flex-1`, Add aligned to the inputs, helpers and errors under their inputs):

```
Alert feeds
Eve reads your Google Alerts feeds at 02:00, 08:00, 14:00 and 20:00 WAT.

Google Alerts feeds  (🛡✓ Verified)  Verified 21 Oct 2026: Reviewed Google Alerts help…   [ Update verification ]
───────────────────────────────────────────────────────────────────────────────────────────────────
Your feeds                                                                                   2 of 10
ⓘ To change a feed's URL, remove it and add the new one.
───────────────────────────────────────────────────────────────────────────────────────────────────
React and TypeScript   …482913     🕓 Last read 21 Oct 2026, 20:00 WAT                    [🗑 Remove]
Alert feed             …771204     (⊗ Failing) Unexpected response · 21 Oct 2026, 14:00   [🗑 Remove]
                                   WAT · Last read 20 Oct 2026, 20:00 WAT
───────────────────────────────────────────────────────────────────────────────────────────────────
Feed URL                                           Label (optional)
[ https://www.google.com/alerts/feeds/…         ]  [                       ]  [ Add feed ]
The RSS link from your Google alert.               Shown in the list and email.
```

#### B3. Posts (`#posts`)

- **Goal**: choose which stack post to read.
- **Primary action**: none filled (title links).
- **Reading order**:
  1. Heading `C-SP-POSTS-TITLE` (h2, `tabIndex=-1`), description `C-SP-POSTS-DESC` (only when posts exist).
  2. Rows (`ol`, hairline, 12px padding):
     a. Title external link (14px medium, clamp 2 lines, `ExternalLink` icon inline, sr-only `C-SP-NEWTAB`) and the kind badge after it (`Badge variant="outline"`, `MessageSquare` / `FileText`).
     a'. Empty title: `C-SP-UNTITLED-POST` / `C-SP-UNTITLED-ARTICLE` as muted link text (same link, icon and badge).
     b. Snippet (13px muted, clamp 2 lines at every width including 375px, D-E5-7; `max-w-[80ch]`). Omitted when empty.
     c. Meta (12.5px muted, wraps, separated by " · "): `CalendarDays` icon + date (`C-SP-POSTED` / `C-SP-FOUND`, tabular figures); sr-only `C-SP-TECH-SR` + up to 4 `Badge variant="secondary"` chips then `C-SP-TECH-MORE`, or `C-SP-NO-TECH`; `Rss` icon + `C-SP-SOURCE` / `C-SP-SOURCE-REMOVED`. Icons 14px, muted, `aria-hidden`: they let the eye find date and source in a wrapped meta line without reading the separators.
  3. Pagination bar (more than one page).
  4. Or an empty state (F6 step 4). Icons: not verified `ShieldQuestionMark`, no feeds `Rss`, waiting `Clock`.
- **Row line exception (budget is 3 lines; rows reach 5 at 375px, meta may wrap to a 6th)**: title 2 + snippet 2 + meta 1–2. Approved by the Candidate (D-E5-7). Reason: the snippet is the only evidence the Candidate uses to decide what to open, and LinkedIn snippets lead with hook text, so one line says almost nothing. Clamps cap each row; the full text stays in the DOM. A one-line snippet takes one line (Gherkin "A one-line snippet at 375px takes one line").
- **Untrusted text**: title and snippet render as text nodes, never HTML (AC 5.5); no auto-linking inside snippets; `dir="auto"` on both.
- **Wireframe, 375px**:

```
┌───────────────────────────────────────┐
│ Posts                                 │ C-SP-POSTS-TITLE
│ LinkedIn posts and articles from your │ C-SP-POSTS-DESC
│ feeds, newest first.                  │
│ ───────────────────────────────────── │
│ Why we moved our design system to     │ title link, clamp 2
│ Tailwind v4 and what broke ↗ (◻ Post) │ C-SP-KIND-POST
│ After three months on React 19 and    │ snippet, clamp 2
│ the new compiler, here is what we…    │
│ 📅 Posted 21 Oct 2026 · (React)       │ C-SP-POSTED, chips
│ (Tailwind CSS) · ⌁ from React and TS  │ C-SP-SOURCE (Rss icon)
│ ───────────────────────────────────── │
│ NestJS modules at scale ↗ (▤ Article) │ C-SP-KIND-ARTICLE
│ Lessons from splitting a monolith…    │
│ 📅 Found 20 Oct 2026 · No listed      │ C-SP-FOUND, C-SP-NO-TECH
│ technology in the snippet · ⌁ Removed │ C-SP-SOURCE-REMOVED
│ feed                                  │
│ ───────────────────────────────────── │
│ Untitled LinkedIn post ↗ (◻ Post)     │ C-SP-UNTITLED-POST (muted)
│ 📅 Posted 19 Oct 2026 · (AWS) ·       │ empty snippet: line omitted
│ ⌁ from Alert feed …654321             │ unlabelled source = name + mask
│ ───────────────────────────────────── │
│ Page 2 of 5                           │ C-SP-PAGE-STATUS
│ [‹ Previous]            [Next ›]      │ C-SP-PAGE-PREV, C-SP-PAGE-NEXT
└───────────────────────────────────────┘
```

- **Wireframe, 1280px** (same rows; meta on one line; status left, buttons right):

```
Posts
LinkedIn posts and articles from your feeds, newest first.
──────────────────────────────────────────────────────────────────────────────────
Why we moved our design system to Tailwind v4 and what broke ↗   (◻ Post)
After three months on React 19 and the new compiler, here is what we changed in…
📅 Posted 21 Oct 2026 · (React) (Tailwind CSS) · ⌁ from React and TypeScript
──────────────────────────────────────────────────────────────────────────────────
Page 2 of 5                                                 [‹ Previous] [Next ›]
```

Empty state example (feeds registered, no posts yet):

```
┌───────────────────────────────────────┐
│ (🕓)                                  │
│ No posts yet                          │ C-SP-POSTS-EMPTY-WAITING-TITLE
│ Eve reads your feeds at 02:00, 08:00, │ C-SP-POSTS-EMPTY-WAITING-BODY
│ 14:00 and 20:00 WAT and keeps only    │
│ LinkedIn posts and articles.          │
└───────────────────────────────────────┘
```

#### B4. Daily summary email: Stack posts section

Uses the existing block model in `email-content.ts` (heading, p, lines, link; one column, 600px, no images; the existing email rules from EPIC-0001 r4 hold). Placement: after "Skipped", before "Spend" (AC 8.1). HTML and text parts carry the same content.

**Decision on PRD open question 5 (up to 15 links):** one compact block per group. HTML: the group label on one line, then the three links inline on the next line separated by " · ". Plain text: the group label, then three `label: url` lines. Every AC 2.4 and 2.5 link is present. This needs one new block kind (a label line plus inline links) that renders as `label: url` lines in text; Backend owns it. Alerts query strings are not in the email: AC 8.2 does not list them, and creating alerts is a desk task.

Order (AC 8.2, 8.3):

```
Stack posts                                        heading  C-SP-EMAIL-HEADING
Past-week searches from your job criteria.         p        C-SP-EMAIL-LINKS-INTRO
Hiring posts may still show.
React, TypeScript, Next.js, NestJS, …              group label (C-SP-GROUP-LABEL)
LinkedIn posts · Google posts · Google articles    inline links (C-SP-EMAIL-LINK-*)
Playwright, AWS
LinkedIn posts · Google posts · Google articles

New posts (14)                                     p        C-SP-EMAIL-NEW-TITLE
Why we moved our design system to Tailwind…        link (title → canonical URL)
Posted 21 Oct 2026 · React, Tailwind CSS           lines    C-SP-EMAIL-POST-META
                                                   (no snippet line, D-E5-4)
Untitled LinkedIn post                             link, empty title → C-SP-UNTITLED-*
Posted 19 Oct 2026 · AWS
… up to 10 posts, newest first
4 more on your Stack posts page                    link → {base}/stack-posts  C-SP-EMAIL-MORE

Alert feeds that failed                            p        C-SP-EMAIL-FAIL-TITLE
React and TypeScript (…482913): Not a feed         lines    C-SP-EMAIL-FAIL-LINE
Alert feed (…654321): Redirected (not followed)
```

| Condition | Section shows | AC |
|---|---|---|
| Both Job criteria lists empty | `C-SP-EMAIL-LINKS-EMPTY` + link `C-SP-EMAIL-LINKS-EMPTY-LINK` → `{base}/settings#job-criteria`, instead of intro and groups | 8.3 |
| Not verified | Links part only | 8.3 |
| Verified, 0 new posts | `C-SP-EMAIL-NONE-NEW` | 8.3 |
| More than 10 new | 10 posts, then `C-SP-EMAIL-MORE` with the remaining count | 8.2 |
| No failing feed | failures part omitted | 8.3 |
| Post has no matched technology | meta shows the date only | — |
| Post has no feed date | `Found` form of the date | 5.7 |
| Post has an empty title | link text `C-SP-UNTITLED-POST` / `-ARTICLE` | 5.5 |
| Which posts are "new" | first seen after the last summary actually sent, else the 24 hours before render (D-E5-3). Backend computes it; the email never names the window, because it moves | 8.2 |

- Titles, labels and reasons go through `untrusted()` and the caps (AC 8.4). Snippets are not in email (D-E5-4). Full feed URLs never appear; a failing feed shows its display name and mask (AC 7.4, Gherkin "The email shows only a failing feed's label and last 6 digits, never its full URL"). The mask is in every failure line, labelled or not, because two feeds may share a label.
- LinkedIn and Google `<a>` tags carry `target="_blank" rel="noopener noreferrer"` (AC 1.4). Eve links keep the existing style.
- The plain-text summary line gains `C-SP-EMAIL-SUMMARY-COUNT` (AC 8.5).

### Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| Sidebar item (edit `app-sidebar.tsx`) | Navigation | `NavItem` `/stack-posts`, `Newspaper` | Work group after Documents; away from Job Sources (AC 9.2) |
| `StackPostsPage` (new `pages/stack-posts`) | Page | `AppShell`, `SectionStack`, three sections | Route in `routes.tsx` under `RequireSession`; page loader in `pages` map |
| `SearchLinksSection` | Part 1 | `Section`, group `ul`, `ExternalButton` ×3, `Collapsible`, query blocks, `CopyButton`, `QuietEmpty` | `ExternalButton` is in `features/resolve-submission`; Frontend may move it to `shared/ui` without visual change |
| `CopyButton` (feature-local) | Copy a query | outline `Button sm`, `Copy`/`Check`, writes to a polite live region | Label swap 2 s; no toast |
| `AlertFeedsSection` | Part 2 setup | `Section`, pause `SectionNote`, verification row, feed `ul`, form | `id="alert-feeds"` |
| Verification row | Permitted use | `Badge outline` + `ShieldQuestionMark` / `Badge success` + `ShieldCheck`, record text, button | Mirrors `RemoteBoardsTable` `Verification` |
| `VerifyAlertSourceDialog` | Record/update | `Dialog`, `DialogHeader` (title only, divider), date `Input`, `Textarea`, counter, `FieldError`, `Alert`, footer | `MarkVerifiedDialog` layout; basis 500 (not 2,000); future-date rule; pre-fill on update. r2: panel capped at `100dvh - 2rem`, pinned title and actions, scrolling body, textarea capped at 192px (Revision r2 item 1) |
| Feed row | Status, remove | name, masked URL (API-supplied), status line (`Clock`) or `Badge destructive` + reason, ghost Remove (`Trash2`) | `li aria-label={name} {mask}`; no edit, reveal or copy-URL control (D-E5-5) |
| Change-URL helper | How to change a URL | `Info` icon + 13px muted text under "Your feeds" | Only when ≥ 1 feed |
| Registration form | Add feed | `FieldLabel`, `Input` ×2, `FieldDescription`, `FieldError`, `Alert`, filled `Button` + `ButtonSpinner` | Never disabled at 10 |
| `ConfirmDialog` (built) | Remove feed | title, body, destructive confirm, Cancel | — |
| `PostsSection` | Part 2 output | `Section`, `ol`, `Badge outline`, `Badge secondary`, `CalendarDays` / `Rss` meta icons, untitled fallback, pagination, `QuietEmpty` ×3 | `id="posts"` |
| Pagination bar | Paging | outline `ButtonLink`s to `?page=n`, `aria-disabled` at ends, status text | Links, so Back and middle-click work |
| `StackPostsSkeleton` (`page-skeletons`) | Loading | `SkeletonSection` ×3: 2 group rows; verification row + 1 feed row + form; 5 post rows | Heights match loaded rows |
| Section load error | Query failure | built `LoadErrorAlert` inside that section | Each section retries its own query |
| Toasts | Write success | built `toast` | Verification saved, feed added, feed removed only |
| Email section | Daily summary | heading, p, link, lines + new label-and-inline-links block | `renderDailySummary` |

No new `shared/ui` components. Icons (Lucide, every name checked against the installed `lucide-react` 1.58 exports): `Newspaper`, `ExternalLink`, `ChevronDown`, `Copy`, `Check`, `ShieldQuestionMark`, `ShieldCheck`, `CircleX`, `CircleAlert`, `CirclePause`, `MessageSquare`, `FileText`, `ListChecks`, `Rss`, `Clock`, `CalendarDays`, `Info`, `Trash2`, `ChevronLeft`, `ChevronRight`.

Icon rule for this page (Candidate request, "use icons where they aid scanning"): an icon goes where the eye hunts for one kind of fact across many rows (date, source, last read, the Remove action) or where it carries status (badges, empty states). Section titles, field labels, helper text and toasts get none; DESIGN.md keeps those plain, and icons on every line would stop meaning anything. All icons are `aria-hidden`; the text beside each one carries the meaning.

### Feedback matrix

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Page loading | skeleton per section | neutral | — | — | — | wait |
| A section fails to load | alert panel in that section | destructive | strong | `CircleAlert` | existing C-ERR-1 | Try again |
| Empty Job criteria | empty state | neutral | plain | `ListChecks` | C-SP-LINKS-EMPTY-* | Add job criteria |
| Query copied | button label swap + polite live text | success | plain | `Check` | C-SP-COPIED, C-SP-LIVE-COPIED | — |
| Copy refused | inline under block, text selected | destructive | strong | `CircleAlert` | C-SP-COPY-ERR | Ctrl/Cmd+C |
| Source unverified | status label + text | neutral | outline | `ShieldQuestionMark` | C-SP-VERIFY-NONE, C-SP-VERIFY-WHY | Record verification |
| Date missing/invalid | inline, focus | destructive | strong | `CircleAlert` | C-SP-VERIFY-DATE-ERR | fix date |
| Date in the future | inline, focus | destructive | strong | `CircleAlert` | C-SP-VERIFY-DATE-FUTURE | fix date |
| Basis blank | inline, focus | destructive | strong | `CircleAlert` | C-SP-VERIFY-BASIS-ERR | enter basis |
| Basis over 500 | inline; counter in destructive text | destructive | strong | `CircleAlert` | C-SP-VERIFY-BASIS-LONG | shorten |
| C-SP-VERIFY-BASIS-ERR-CHARS | Field error | r2: client or server `invalid_characters` (a C0 control other than tab, LF or CR; DEL; C1; bidi control; U+200B, U+2060, U+FEFF) | — | The basis holds a hidden character Eve can't save; retype it or paste as plain text. Names no code point. Shown after the blank error, before the length error | 18 | — (architecture r1 item 4 and r4; no scenario yet) |
| Basis has a disallowed character (r2) | inline, focus | destructive | strong | `CircleAlert` | C-SP-VERIFY-BASIS-ERR-CHARS | retype or paste as plain text |
| Verification saving | button spinner, inputs read-only | neutral | outline | spinner | C-SP-SAVING | wait |
| Verification saved | toast; row shows record | success | plain | toast | C-SP-VERIFY-SAVED | — |
| Verification other 4xx | alert in dialog | destructive | strong | `CircleAlert` | C-SP-ERR-API | act, resubmit |
| Verification 5xx/network/4xx without message | alert in dialog | destructive | strong | `CircleAlert` | C-SP-VERIFY-ERR-NET | resubmit |
| Feed limit reached (11th) | inline under URL | destructive | strong | `CircleAlert` | C-SP-FEED-ERR-LIMIT | remove one |
| Feed URL wrong format | inline under URL, focus | destructive | strong | `CircleAlert` | C-SP-FEED-URL-ERR-FORMAT | paste RSS URL |
| Feed already registered | inline under URL | destructive | strong | `CircleAlert` | C-SP-FEED-URL-ERR-DUP | — |
| Label over 60 | inline under label | destructive | strong | `CircleAlert` | C-SP-FEED-LABEL-ERR-LONG | shorten |
| C-SP-FEED-LABEL-ERR-CHARS | Field error | r2: client or server `invalid_characters` (any C0 control, tab included; DEL; C1; bidi control; U+200B, U+2060, U+FEFF) | — | The label holds a tab or hidden character; retype it. Names no code point. Shown before the length error | 12 | — (architecture r1 item 4 and r4; no scenario yet) |
| Label has a disallowed character (r2) | inline under label, focus | destructive | strong | `CircleAlert` | C-SP-FEED-LABEL-ERR-CHARS | retype |
| Registration fetch running | button spinner + label, form read-only | neutral | outline | spinner | C-SP-FEED-CHECKING | wait |
| Fetch: not reachable / unexpected response (non-200, incl. Google 404/500) / not a feed / too large / timed out | inline under URL, focus | destructive | strong | `CircleAlert` | C-SP-FEED-ERR-UNREACHABLE / -UNEXPECTED / -NOTFEED / -TOOLARGE / -TIMEOUT | check the alert's RSS link, retry |
| Fetch: redirected (3xx, not followed) | inline under URL, focus | destructive | strong | `CircleAlert` | C-SP-FEED-ERR-REDIRECT | copy the RSS link again from Google Alerts |
| Register refused: not verified | form alert | destructive | strong | `CircleAlert` | C-SP-ERR-API | record verification |
| Register other 4xx (CSRF) | form alert | destructive | strong | `CircleAlert` | C-SP-ERR-API | act, retry |
| Register Eve 503 `service_unavailable`, lock timeout (r2) | form alert | destructive | strong | `CircleAlert` | C-SP-FEED-ERR-BUSY | press Add again in a few seconds |
| Register Eve 5xx/network/4xx without message | form alert | destructive | strong | `CircleAlert` | C-SP-FEED-ERR-NET | retry |
| C-SP-FEED-ERR-BUSY | Form alert | r2: `POST /alert-feeds` answers 503 `service_unavailable` (lock timeout, `Retry-After: 5`) | — | Eve was busy for a moment; nothing saved; try again in a few seconds. No countdown, no number of seconds | 14 | — (architecture r4 item 3; no scenario yet) |
| Feed added | toast; row appears; Posts refetch | success | plain | toast | C-SP-FEED-ADDED | — |
| Feed reading normally | status line | neutral | plain | `Clock` muted | C-SP-FEED-LASTREAD | — |
| Feed error (last read failed), any of 6 reasons | status label + reason line | destructive | strong | `CircleX` | C-SP-FEED-FAILING, C-SP-FEED-FAIL-REASON, C-SP-FAIL-* | check the alert in Google, or remove and re-add with a fresh RSS link; clears on next good read |
| Paused (global) | note in Alert feeds | neutral | outline | `CirclePause` | C-SP-PAUSED | Resume in the existing banner |
| Remove requested | confirmation dialog | destructive | strong | — | C-SP-REMOVE-TITLE/-BODY/-CONFIRM | Cancel |
| Feed removed | toast; row leaves | success | plain | toast | C-SP-REMOVE-DONE | — |
| Remove failed | alert in dialog; row stays | destructive | strong | `CircleAlert` | C-SP-ERR-API / C-SP-REMOVE-ERR-NET | retry |
| Post from removed feed | meta text | neutral | plain | — | C-SP-SOURCE-REMOVED | — |
| Post with no matched technology | meta text | neutral | plain | — | C-SP-NO-TECH | — |
| Post with empty title | muted link text | neutral | plain | `ExternalLink` (as any title) | C-SP-UNTITLED-POST / -ARTICLE | — |
| List empty: not verified | empty state | neutral | plain | `ShieldQuestionMark` | C-SP-POSTS-EMPTY-UNVERIFIED-* | go to verification |
| List empty: no feeds | empty state | neutral | plain | `Rss` | C-SP-POSTS-EMPTY-NOFEEDS-* | add a feed |
| List empty: waiting | empty state | neutral | plain | `Clock` | C-SP-POSTS-EMPTY-WAITING-* | — |
| Page change | old rows stay `aria-busy`, then replace; focus to Posts heading | neutral | — | — | C-SP-PAGE-STATUS | — |
| Page load fails | alert in Posts | destructive | strong | `CircleAlert` | existing C-ERR-1 | Try again |
| 401 | redirect to sign-in | — | — | — | existing C-AUTH-2 | sign in |

Error routing (EPIC-0004 r1, every write here; decided for this page, no exception): 400 with a field error → that field; other 4xx with `error.message` → verbatim (`C-SP-ERR-API`); 4xx without a message, any Eve 5xx, any network failure → the write's `*-ERR-NET` slot. A 5xx server message is never shown. One r2 refinement for registration only: a `503 service_unavailable` shows `C-SP-FEED-ERR-BUSY` instead of `C-SP-FEED-ERR-NET` (architecture r4). This reads AC 1.2 "shows the API's error" as "for 4xx", which is what the Gherkin asserts (`stack-posts-page.feature` sad-path scenarios use a duplicate 4xx, a field-level 400, and an unspecified removal error; the last is satisfied by either slot because both name the failure and keep the feed listed). Registration fetch failures need a machine-readable reason code in the 400 body (six codes) so each maps to its own slot (BLOCKER below).

### Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Not verified | outline | neutral | `ShieldQuestionMark` | Optional setup step; part 1 works without it. Matches Job Sources |
| Verified | plain | success | `ShieldCheck` | Settled; matches Job Sources |
| Feed reading normally | plain | neutral | `Clock` | Healthy default; no badge so failing rows stand out. `Clock` because the line states a time; a check mark would claim more than "last read at" |
| Feed failing | strong | destructive | `CircleX` | The only state asking the Candidate to check something (their Google alert) |
| Reads paused | outline | neutral | `CirclePause` | Temporary, the Candidate's own pause; the banner owns Resume |
| Post / Article | plain | neutral outline badge | `MessageSquare` / `FileText` | Classification, not status |
| Matched technology | plain | neutral secondary chip | — | Description; success tone would imply judgement |
| Removed feed | plain | muted text | — | History fact |

### Copy slots

Budgets in words unless stated. "Fixed" = the PRD or Gherkin sets the text; keep it exactly. `{}` are variables. `{mask}` is the API-supplied masked URL ("…142", D-E5-2).

The Gherkin column cites `file: "scenario title"`, with file abbreviations: **SPP** `stack-posts-page.feature`, **SL** `search-links.feature`, **AFV** `alert-feed-verification.feature`, **AF** `alert-feeds.feature`, **ING** `stack-post-ingestion.feature`, **PL** `posts-list.feature`, **DS** `daily-summary.feature`, **DSN** `daily-summary-new-posts.feature`. Scenarios assert meaning, not words, except the fixed strings; the Copywriter's deck may then replace those meaning steps with these keys (Gherkin README conventions). "—" means no scenario checks the string; the slot comes from the design (labels, helpers).

| ID | Screen/Component | Situation | Condition | Intent | Budget | Gherkin |
|---|---|---|---|---|---|---|
| C-SP-NAV | Sidebar | always | — | Fixed: "Stack posts". `Newspaper` icon, Work group after Documents (D-E5-6) | fixed | SPP: "The sidebar has a "Stack posts" entry in the Work group after Documents that opens the Stack posts page"; "The "Stack posts" entry is not in the same group as Job Sources" |
| C-SP-PAGE-TITLE | Page + document title | always | — | Fixed: "Stack posts" | fixed | SPP: "The Stack posts page shows its three sections in order" |
| C-SP-LINKS-TITLE | Section heading | always | — | Fixed: "Search links" | fixed | SPP: "The Stack posts page shows its three sections in order"; "The three sections are shown even on a new installation" |
| C-SP-LINKS-DESC | Section description | criteria present | — | Past-week, newest-first searches from job criteria; excluding hiring posts is a hint to LinkedIn and Google, so some results will still be hiring posts or job ads | 25 | SL: "The page says excluding hiring posts is a hint, not a guarantee" |
| C-SP-LINKS-EDIT | Section action | criteria present | — | Go to Job criteria in Settings | 3 | — |
| C-SP-GROUP-N | Meta label | ≥ 2 groups | {i}, {n} | "Group {i} of {n}" | 4 | SL: "Terms are split in order into groups of up to 8" |
| C-SP-GROUP-LABEL | Group label (page + email) | per group | {terms} | Terms joined by ", " in saved order and entered form; nothing added | — | SL: "A group is labelled by its terms"; "Terms keep the saved order and the entered form" |
| C-SP-LINK-LI | Link button | per group | — | LinkedIn post search | 2 | SL: "The LinkedIn content search link for a group" |
| C-SP-LINK-G-POSTS | Link button | per group | — | Google search of LinkedIn posts | 2 | SL: "The Google posts search link for a group" |
| C-SP-LINK-G-ARTICLES | Link button | per group | — | Google search of LinkedIn articles | 2 | SL: "The Google articles search link for a group" |
| C-SP-LINK-LI-SR, C-SP-LINK-G-POSTS-SR, C-SP-LINK-G-ARTICLES-SR | Accessible names | per link | {group label} | Link kind + group + opens in a new tab | 12 | SPP: "Every control on the page has an accessible name"; "Every LinkedIn and Google link on the page opens in a new tab without referrer or opener" |
| C-SP-NEWTAB | sr-only suffix | every external link | — | Reuse built "(opens in a new tab)" | 5 | SPP: "Every LinkedIn and Google link on the page opens in a new tab without referrer or opener" |
| C-SP-ALERTQ-TOGGLE | Disclosure | per group | — | Google Alerts queries | 3 | SL: "Two copyable Google Alerts query strings per group, without URL or time filter" |
| C-SP-ALERTQ-TOGGLE-SR | Accessible name | per group | {group label} | Adds the group so toggles differ | 8 | SPP: "Every control on the page has an accessible name" |
| C-SP-ALERTQ-HOWTO | Disclosure body | expanded | — | Create an alert with a query, set "Deliver to" to "RSS feed", then paste the feed URL under Alert feeds. Keep Google's two UI terms and "Alert feeds" exactly | 25 | SL: "The page links to Google Alerts and explains how to create an RSS alert" |
| C-SP-ALERTQ-OPEN | External link | expanded | — | Open Google Alerts | 3 | SL: "The page links to Google Alerts and explains how to create an RSS alert" |
| C-SP-ALERTQ-POSTS-LABEL | Block label | expanded | — | Posts query | 2 | SL: "Two copyable Google Alerts query strings per group, without URL or time filter" |
| C-SP-ALERTQ-ARTICLES-LABEL | Block label | expanded | — | Articles query | 2 | same |
| C-SP-COPY | Button | idle | — | Copy | 1 | SL: "Copying a Google Alerts query string puts exactly that string on the clipboard" |
| C-SP-COPY-SR | Accessible name | per button | {kind}, {group label} | Copy {kind} query for {group} | 10 | SPP: "Every control on the page has an accessible name" (copy button names identify the query string) |
| C-SP-COPIED | Button | 2 s after copy | — | Copied | 1 | SPP: "A copy button announces success to screen readers" |
| C-SP-LIVE-COPIED | Live region | after copy | {kind} | Query copied to clipboard | 6 | SPP: "A copy button announces success to screen readers" |
| C-SP-COPY-ERR | Under block + live region (assertive via `role="alert"`) | clipboard refused | — | Couldn't copy; the text is selected; use Ctrl or Cmd+C. Never the success words | 12 | SPP: "A copy that the browser refuses is announced as failed, not as copied" |
| C-SP-LINKS-EMPTY-TITLE | Empty state | both lists empty | — | No stack saved, so no links | 8 | SL: "With no frameworks and no technologies the section explains why and links to Settings" |
| C-SP-LINKS-EMPTY-BODY | Empty state | same | — | Links come from Frameworks and Technologies in Job criteria | 15 | same; SL: "Clearing every term turns the links into the empty state on the next load" |
| C-SP-LINKS-EMPTY-ACTION | Empty state link | same | — | Add job criteria | 3 | SL: "The empty-state link opens the Job criteria section in Settings" |
| C-SP-FEEDS-SEC-TITLE | Section heading | always | — | Fixed: "Alert feeds" | fixed | SPP: "The Stack posts page shows its three sections in order" |
| C-SP-FEEDS-DESC | Description | always | — | Eve reads registered Google Alerts feeds at 02:00, 08:00, 14:00 and 20:00 WAT (D-E5-8) and never visits LinkedIn | 20 | AF: "Runs start at 02:00, 08:00, 14:00 and 20:00 WAT" |
| C-SP-PAUSED | Note | global pause | — | Scheduled reads are paused; adding a feed still works; reads resume at the next scheduled time after you resume (name no single time; the four times are in the description) | 22 | AF: "A scheduled run during the global pause reads nothing and records that it was skipped"; "After resume, reading continues at the next 6-hour run, not at once"; "Registration still runs during a global pause" |
| C-SP-VERIFY-SOURCE | Row name | always | — | Google Alerts feeds | 3 | AFV: "The Alert feeds section starts with the verification record" |
| C-SP-VERIFY-NONE | Badge | unverified | — | Reuse "Not verified" | 2 | AFV: "Until verification is recorded the page explains that it is required and why" |
| C-SP-VERIFY-WHY | Row text | unverified | — | Eve reads no Alert feed until permitted use is recorded, the same rule as every Job Source; search links work without it. Also the reason the form is not shown | 25 | AFV: "Until verification is recorded the page explains that it is required and why"; "The registration form is unavailable until verification is recorded" |
| C-SP-VERIFY-ACTION | Filled button | unverified | — | Record verification | 2 | AFV: "The Candidate records a verification" |
| C-SP-VERIFY-DONE | Badge | verified | — | Reuse "Verified" | 1 | AFV: "A recorded verification is shown after reload" |
| C-SP-VERIFY-RECORD | Row text | verified | {date}, {basis} | Reuse C-SRC-2 form "Verified {date}: {basis}"; date in WAT | — | AFV: "The Candidate records a verification"; "A recorded verification is shown after reload" |
| C-SP-VERIFY-UPDATE | Outline button | verified | — | Update verification. No remove action exists | 2 | AFV: "The Candidate updates the date and basis of a recorded verification"; "The Candidate has no action to remove a recorded verification" |
| C-SP-VERIFY-DIALOG-TITLE | Dialog title | open | — | Verify Google Alerts feeds | 6 | — |
| C-SP-VERIFY-DATE-LABEL | Label | dialog | — | Reuse "Verification date" + "(Required)" | 3 | AFV: "The Alert feeds section starts with the verification record" |
| C-SP-VERIFY-BASIS-LABEL | Label | dialog | — | Reuse "Basis for permitted use" + "(Required)" | 5 | same |
| C-SP-VERIFY-BASIS-HELP | Helper | dialog | — | What a basis is, e.g. which terms you reviewed | 15 | — |
| C-SP-VERIFY-BASIS-COUNT | Counter | dialog | {n} | "{n} of 500" (trimmed length) | 3 | AFV: "Basis length limits are measured after trimming" |
| C-SP-VERIFY-DATE-ERR | Field error | missing/unreal, or a server field error with no message | — | Reuse C-VAL-SRC-1 "Enter the verification date." A server field error with a message shows that message | 6 | AFV: "The date must be a real calendar date"; "The date and basis must be set together"; SPP: "A refused verification shows the API's error and keeps the typed date and basis" |
| C-SP-VERIFY-DATE-FUTURE | Field error | after today WAT | — | The date can't be after today | 8 | AFV: "The date may be today in WAT but not tomorrow in WAT"; SPP: "A field validation error is linked to its field and announced" |
| C-SP-VERIFY-BASIS-ERR | Field error | blank after trim | — | Reuse "Enter the basis for permitted use." | 7 | AFV: "A basis that is empty after trimming is refused"; SPP: "A field validation error is linked to its field and announced" |
| C-SP-VERIFY-BASIS-LONG | Field error | > 500 after trim | — | Keep it to 500 characters | 8 | AFV: "Basis length limits are measured after trimming" |
| C-SP-VERIFY-SUBMIT | Submit | idle | — | Save verification | 2 | AFV: "The Candidate records a verification" |
| C-SP-SAVING | Submit | pending | — | Reuse "Saving…" | 1 | — |
| C-SP-CANCEL | Dialog cancel | always | — | Reuse "Cancel" | 1 | — |
| C-SP-VERIFY-SAVED | Toast | success | — | Verification saved | 4 | SPP: "A successful write on the page shows a success toast" (rows 1, 2); AFV: "The Candidate records a verification" |
| C-SP-VERIFY-ERR-NET | Dialog alert | Eve 5xx, network, 4xx without message | — | C-ERR-2 form: couldn't save, nothing changed, try again | 10 | — (EPIC-0004 r1 routing; see Error routing) |
| C-SP-ERR-API | Alerts | 4xx with message, no field mapping | — | API message verbatim, no wrapper | — | SPP: "A failed feed removal shows the API's error and keeps the feed listed"; "A write without a valid CSRF token is refused and changes nothing"; AFV: "Registering an Alert feed before verification is refused and nothing is fetched" |
| C-SP-FEEDS-TITLE | Subsection h3 | verified | — | Your feeds | 3 | AF: "Each feed shows its label, masked URL and last successful read" |
| C-SP-FEEDS-COUNT | Counter | verified | {n} | "{n} of 10" | 3 | AF: "The 10th feed is accepted" |
| C-SP-FEEDS-CHANGE-HELP | Helper | verified, ≥ 1 feed | — | To change a feed's URL, remove it and add the new one (the URL is never shown again) (D-E5-5) | 15 | AF: "The Candidate changes a feed URL by removing the feed and registering the new URL" |
| C-SP-FEEDS-NONE | Line | verified, 0 feeds | — | None added yet; create an alert from a query in Search links | 10 | AF: "Verified with no feeds, the page invites the Candidate to create and register one" |
| C-SP-FEED-URL-LABEL | Label | form | — | Feed URL | 2 | AF: "The Candidate registers an Alert feed with a label" |
| C-SP-FEED-URL-PLACEHOLDER | Placeholder | empty | — | URL shape `https://www.google.com/alerts/feeds/…`; never replaces the label; no example digits | — | — |
| C-SP-FEED-URL-HELP | Helper | form | — | The RSS link from a Google alert; queries are in Search links | 15 | AF: "Verified with no feeds, the page invites the Candidate to create and register one" |
| C-SP-FEED-LABEL-LABEL | Label | form | — | Label | 1 | AF: "The Candidate registers an Alert feed with a label" |
| C-SP-OPTIONAL | Marker | label field | — | "(optional)" | 1 | AF: "A feed with no label is shown as "Alert feed" with the last 6 digits of its URL" |
| C-SP-FEED-LABEL-HELP | Helper | form | — | Shown in the list and email; up to 60 characters | 12 | AF: "Label length is measured after trimming" |
| C-SP-FEED-ADD | Filled button | idle | — | Add feed | 2 | AF: "The Candidate registers an Alert feed with a label" |
| C-SP-FEED-CHECKING | Button | pending | — | Checking feed… | 3 | AF: "Double-submitting a registration stores one feed" (button busy) |
| C-SP-FEED-URL-ERR-FORMAT | Field error | pattern fails | — | Not a Google Alerts feed URL; name the expected start | 15 | AF: "A URL that does not match the Alert feed pattern exactly is refused before any request"; SPP: "A field validation error is linked to its field and announced" |
| C-SP-FEED-URL-ERR-DUP | Field error | duplicate | — | Fixed: "This feed is already registered." | fixed | AF: "A URL already registered is refused"; SPP: "A refused feed registration shows the API's error and keeps the typed URL and label" |
| C-SP-FEED-ERR-LIMIT | Field error | 11th feed | — | Names the limit of 10; remove one to add another | 14 | AF: "An 11th feed is refused with a message naming the limit of 10" |
| C-SP-FEED-LABEL-ERR-LONG | Field error | > 60 after trim | — | Keep it to 60 characters | 8 | AF: "A label longer than 60 characters after trimming is refused"; SPP: "A field validation error is linked to its field and announced" |
| C-SP-FEED-ERR-UNREACHABLE | Field error | reason `not reachable` | — | Starts with C-SP-FAIL-UNREACHABLE; nothing saved; check the connection and try again | 14 | AF: "A registration fetch that fails stores nothing and gives a plain reason" |
| C-SP-FEED-ERR-UNEXPECTED | Field error | reason `unexpected response` (non-200, non-redirect) | — | Starts with fixed "Unexpected response"; Google didn't return the feed; check you pasted the RSS link; nothing saved | 15 | AF: "A registration fetch that fails stores nothing and gives a plain reason" (404, 500, 403, 204 rows); "Registration and a scheduled read report the same reason for the same response" |
| C-SP-FEED-ERR-REDIRECT | Field error | reason `redirected` (3xx) | — | Starts with fixed "Redirected (not followed)"; Google sent Eve elsewhere and Eve doesn't follow; copy the RSS link again from Google Alerts; nothing saved. New in r1 | 18 | AF: "A registration fetch that gets a redirect is not followed and stores nothing"; "Registration and a scheduled read report the same reason for the same response" |
| C-SP-FEED-ERR-NOTFEED | Field error | reason `not a feed` | — | Starts with C-SP-FAIL-NOTFEED; the URL answered but not with a feed; check it's the RSS link | 15 | AF: "A registration fetch that fails stores nothing and gives a plain reason" |
| C-SP-FEED-ERR-TOOLARGE | Field error | reason `too large` | — | Starts with C-SP-FAIL-TOOLARGE; the feed is bigger than Eve reads | 12 | same |
| C-SP-FEED-ERR-TIMEOUT | Field error | reason `timed out` | — | Starts with C-SP-FAIL-TIMEOUT; try again | 10 | same |
| C-SP-FEED-ERR-NET | Form alert | Eve 5xx, network, 4xx without message | — | Couldn't add the feed; nothing saved; try again | 10 | — (EPIC-0004 r1 routing) |
| C-SP-FEED-ADDED | Toast | success | — | Feed added. Never the URL | 3 | SPP: "A successful write on the page shows a success toast" (row 3) |
| C-SP-FEED-FALLBACK-NAME | Row name, post source, email | no label | — | Fixed: "Alert feed"; `{mask}` follows as its own element | fixed | AF: "A feed with no label is shown as "Alert feed" with the last 6 digits of its URL"; "A short final digit run is masked with digits from across the slash" |
| C-SP-FEED-MASKED | Row meta | always | {mask} | "…{last6}" (no slash); sr text "feed ending {digits}" read digit by digit | 4 | AF: "The Alert feeds list on the page shows only the label and the last 6 digits"; "A short final digit run is masked with digits from across the slash" |
| C-SP-FEED-LASTREAD | Row status | ≥ 1 good read | {datetime} | "Last read {date, time WAT}" | 6 | AF: "Each feed shows its label, masked URL and last successful read"; "A newly registered feed shows the registration fetch as its last successful read" |
| C-SP-FEED-FAILING | Badge | last read failed | — | Failing | 1 | AF: "A failed read marks the feed failing with reason and time"; "A failing feed becomes healthy after a later successful read" |
| C-SP-FEED-FAIL-REASON | Row line | failing | {reason}, {datetime} | "{reason} · {date, time WAT}" with C-SP-FAIL-* | 10 | AF: "A failed read marks the feed failing with reason and time"; "A feed stays failing across repeated failed runs until a read succeeds" |
| C-SP-FAIL-UNREACHABLE | Reason phrase (row, email, start of field error) | code `not reachable` | — | Noun phrase: not reachable | 2 | AF: "A failed read marks the feed failing with reason and time" |
| C-SP-FAIL-UNEXPECTED | same | code `unexpected response`; also any unknown code | — | Fixed: "Unexpected response" | fixed | AF: "A failed read marks the feed failing with reason and time" (500, 404 rows) |
| C-SP-FAIL-REDIRECT | same | code `redirected` | — | Fixed: "Redirected (not followed)". New in r1 | fixed | AF: "A redirect during a scheduled read is not followed"; "A failed read marks the feed failing with reason and time" (301 row) |
| C-SP-FAIL-NOTFEED | same | code `not a feed` | — | Noun phrase: not a feed | 3 | AF: "A feed that returns unparseable content does not stop the others" |
| C-SP-FAIL-TOOLARGE | same | code `too large` | — | Noun phrase: too large | 2 | AF: "A scheduled read that streams past the size cap is stopped and recorded as too large" |
| C-SP-FAIL-TIMEOUT | same | code `timed out` | — | Noun phrase: timed out | 2 | AF: "Logs and error messages show only the label and last 6 digits" (timeout row) |
| C-SP-FEED-REMOVE | Ghost button (`Trash2`) | per row | — | Remove | 1 | AF: "Removing a feed stops reading it at once" |
| C-SP-FEED-REMOVE-SR | Accessible name | per row | {name}, {mask} | "Remove {name} {mask}" (mask disambiguates same labels) | 6 | SPP: "Every control on the page has an accessible name" (remove names identify the feed) |
| C-SP-REMOVE-TITLE | Confirm title | open | — | Remove this feed? | 6 | — |
| C-SP-REMOVE-BODY | Confirm body | open | {name}, {mask} | Names the feed; Eve stops reading it now; its posts stay until they age out; re-adding needs the URL from Google Alerts, because Eve can't show it | 25 | AF: "Stack posts from a removed feed stay and show "Removed feed" as their source"; "The Candidate changes a feed URL by removing the feed and registering the new URL" |
| C-SP-REMOVE-CONFIRM | Confirm button | open | — | Remove feed | 2 | — |
| C-SP-REMOVE-DONE | Toast | success | — | Feed removed | 3 | SPP: "A successful write on the page shows a success toast" (row 4) |
| C-SP-REMOVE-ERR-NET | Dialog alert | Eve 5xx, network, 4xx without message | — | Couldn't remove; Eve still reads it; try again | 12 | SPP: "A failed feed removal shows the API's error and keeps the feed listed" |
| C-SP-POSTS-TITLE | Section heading | always | — | Fixed: "Posts" | fixed | SPP: "The Stack posts page shows its three sections in order" |
| C-SP-POSTS-DESC | Description | ≥ 1 post | — | LinkedIn posts and articles from your feeds, newest first | 15 | PL: "Stack posts are listed newest first by published date" |
| C-SP-KIND-POST | Badge | post | — | Post | 1 | PL: "A row shows title link, kind, snippet, WAT date, matched technologies and source label" |
| C-SP-KIND-ARTICLE | Badge | article | — | Article | 1 | PL: "An article row shows the kind "article"" |
| C-SP-UNTITLED-POST | Title link text (page + email) | empty title, kind post | — | Says it is an untitled LinkedIn post; muted on the page. Also the accessible name before C-SP-NEWTAB. New in r1 | 4 | ING: "An entry with an empty title and snippet is still kept if its target is a LinkedIn post"; SPP: "Every control on the page has an accessible name" |
| C-SP-UNTITLED-ARTICLE | same | empty title, kind article | — | Same for an article. New in r1 | 4 | same |
| C-SP-POSTED | Meta | date known | {date} | Fixed verb: "Posted {date}" | 3 | PL: "A row shows title link, kind, snippet, WAT date, matched technologies and source label" |
| C-SP-FOUND | Meta | no feed date | {date} | Fixed verb: "Found {date}" | 3 | PL: "A post whose date fell back to first-seen says "Found"" |
| C-SP-TECH-SR | sr-only prefix | chips shown | — | "Mentions:" | 1 | PL: "A row shows title link, kind, snippet, WAT date, matched technologies and source label" |
| C-SP-TECH-MORE | Chip | > 4 matched | {n} | "+{n}"; sr "and {n} more" | 3 | — |
| C-SP-NO-TECH | Meta | no match | — | Fixed: "No listed technology in the snippet" | fixed | PL: "A row with no matched technology says so" |
| C-SP-SOURCE | Meta (`Rss` icon) | feed exists | {name}, {mask} when unlabelled | "from {name}"; unlabelled: "from Alert feed {mask}" | 5 | PL: "A row from an unlabelled feed shows "Alert feed" with the last 6 digits as its source" |
| C-SP-SOURCE-REMOVED | Meta (`Rss` icon) | feed removed | — | Fixed: "Removed feed" | fixed | PL: "A row from a removed feed shows "Removed feed" as its source" |
| C-SP-PAGE-PREV | Pagination | > 1 page | — | Previous | 1 | PL: "The list shows 50 posts per page with next and previous controls" |
| C-SP-PAGE-NEXT | Pagination | > 1 page | — | Next | 1 | same |
| C-SP-PAGE-STATUS | Pagination | > 1 page | {page}, {pages} | "Page {page} of {pages}" ("Page {page}" if no total) | 5 | PL: "The last of 2,000 posts is reachable on page 40" |
| C-SP-PAGE-NAV-SR | `nav` label | > 1 page | — | "Posts pages" | 2 | SPP: "Every control on the page has an accessible name" |
| C-SP-POSTS-EMPTY-UNVERIFIED-TITLE | Empty | unverified | — | Posts start after verification | 8 | PL: "No verification yet points to the verification step"; AFV: "Before verification the Posts section points to the verification step" |
| C-SP-POSTS-EMPTY-UNVERIFIED-BODY | Empty | same | — | Record permitted use under Alert feeds, then add a feed | 15 | same |
| C-SP-POSTS-EMPTY-UNVERIFIED-ACTION | Empty link | same | — | Go to Alert feeds | 4 | same |
| C-SP-POSTS-EMPTY-NOFEEDS-TITLE | Empty | verified, 0 feeds, 0 posts | — | No feeds yet | 6 | PL: "Verified with no feeds points to the Alert query strings and feed registration" |
| C-SP-POSTS-EMPTY-NOFEEDS-BODY | Empty | same | — | Create an alert from a query in Search links, then add its feed URL under Alert feeds | 18 | same |
| C-SP-POSTS-EMPTY-WAITING-TITLE | Empty | feeds, 0 posts | — | No posts yet | 4 | PL: "Feeds registered but no posts yet" |
| C-SP-POSTS-EMPTY-WAITING-BODY | Empty | same | — | Eve reads feeds at 02:00, 08:00, 14:00 and 20:00 WAT and keeps only LinkedIn posts and articles | 18 | same; ING: "A feed whose entries are all ignored stores nothing and is not failing" |
| C-SP-EMAIL-HEADING | Email heading | summary sent | — | Fixed: "Stack posts" | fixed | DS: "The Stack posts section comes after the existing sections and before Spend" |
| C-SP-EMAIL-LINKS-INTRO | Email p | criteria present | — | Same meaning as C-SP-LINKS-DESC | 15 | DS: "The section starts with each group's LinkedIn, Google posts and Google articles links" |
| C-SP-EMAIL-LINK-LI, -G-POSTS, -G-ARTICLES | Email links | per group | — | Same words as the page buttons | 2 each | DS: "The section starts with each group's LinkedIn, Google posts and Google articles links"; "At 40 terms the section carries all 15 search links"; "Every LinkedIn and Google link in the email opens in a new tab without opener or referrer" |
| C-SP-EMAIL-LINKS-EMPTY | Email p | criteria empty | — | Same meaning as C-SP-LINKS-EMPTY-BODY | 15 | DS: "With empty Job criteria the section explains why there are no links"; "Empty criteria, no verification: the section holds only the empty-criteria explanation" |
| C-SP-EMAIL-LINKS-EMPTY-LINK | Email link | criteria empty | — | Add job criteria | 3 | same |
| C-SP-EMAIL-NEW-TITLE | Email p | verified, ≥ 1 new | {n} | "New posts ({n})", {n} = all new, not the 10 listed. Names no time window (D-E5-3: the window moves) | 3 | DS: "The section lists new Stack posts, newest first, with title link, date and matched technologies"; DSN: "The first summary ever lists posts first seen in the past 24 hours" |
| C-SP-EMAIL-POST-META | Email line | per post | {date}, {techs} | "Posted {date} · {techs}"; date only when no match; Found form when no date. No snippet line (D-E5-4) | — | DS: "A new post in the email shows title, date and technologies but no snippet" |
| C-SP-EMAIL-MORE | Email link | > 10 new | {n} | "{n} more on your Stack posts page" | 8 | DS: "Up to 10 new posts are listed, with a remaining-count line beyond 10" |
| C-SP-EMAIL-NONE-NEW | Email p | verified, 0 new | — | No new Stack posts (no "since…" phrase; the window differs on the first summary) | 6 | DS: "With no new posts the section says so" |
| C-SP-EMAIL-FAIL-TITLE | Email p | verified, ≥ 1 failing | — | Alert feeds that failed | 5 | DS: "Failing feeds are listed with label and reason" |
| C-SP-EMAIL-FAIL-LINE | Email line | per failing feed | {name}, {mask}, {reason} | "{name} ({mask}): {reason}" with C-SP-FAIL-* | — | DS: "Failing feeds are listed with label and reason"; "The email shows only a failing feed's label and last 6 digits, never its full URL" |
| C-SP-EMAIL-SUMMARY-COUNT | Plain-text summary line | verified only | {n} | "{n} new Stack posts", in the existing count list; {n} = all new; omitted when unverified | 4 | DS: "The plain-text summary line adds the count of new Stack posts"; "The plain-text count is the full number of new posts, not the 10 listed"; "Without a verification the plain-text line shows no Stack posts count" |
| C-SP-EMAIL-TEXT-SUMMARY | Last line of the text/plain part | every summary | {skipped}, {failed}, {uncertain}, {count} | Byte for byte the HTML preheader: the existing count list plus C-SP-EMAIL-SUMMARY-COUNT when verified. After "Open your dashboard: {url}" and a blank line, so it is the final line. Text part only; no visible HTML copy | fixed by preheader | DS: "The plain-text summary line adds the count of new Stack posts"; "The plain-text count is the full number of new posts, not the 10 listed"; "Without a verification the plain-text line shows no Stack posts count" |

Slots removed in r2: none. Added in r2: `C-SP-FEED-LABEL-ERR-CHARS`, `C-SP-VERIFY-BASIS-ERR-CHARS`, `C-SP-EMAIL-TEXT-SUMMARY` (keys from copy deck r1, N-9), `C-SP-FEED-ERR-BUSY` (architecture r4). Changed in r2: none.

Slots removed in r1: none. Changed in r1: `C-SP-FEED-FALLBACK-NAME` (no digits; mask is separate), `C-SP-FEED-MASKED` (no slash, D-E5-2), `C-SP-FEED-ERR-UNEXPECTED` and `C-SP-FAIL-UNEXPECTED` (non-redirect only, fixed phrase), `C-SP-FEEDS-DESC`, `C-SP-PAUSED`, `C-SP-POSTS-EMPTY-WAITING-BODY` (read times), `C-SP-VERIFY-WHY` (same rule as Job Sources), `C-SP-SOURCE`, `C-SP-EMAIL-FAIL-LINE`, `C-SP-FEED-REMOVE-SR` (mask), `C-SP-EMAIL-NONE-NEW`, `C-SP-EMAIL-SUMMARY-COUNT` (verified only). Added: `C-SP-FEED-ERR-REDIRECT`, `C-SP-FAIL-REDIRECT`, `C-SP-FEEDS-CHANGE-HELP`, `C-SP-UNTITLED-POST`, `C-SP-UNTITLED-ARTICLE`, `C-SP-PAGE-NAV-SR`. `C-SP-FAIL-*` is now six separate rows instead of one combined row.

### Interaction patterns

- **Loading.** Each section has its own query and skeleton, so a slow Posts query never hides the links. Page change uses placeholder data with `aria-busy`, no skeleton flash.
- **Empty.** First run: Search links empty (if no criteria), Alert feeds unverified, Posts "not verified" state. Each names one next step. There are no filters, so no zero-results state.
- **Disclosure.** `Collapsible` per group; not persisted; independent.
- **Copy.** Label and icon swap, polite announcement. No toast, no tooltip.
- **Motion.** Disclosure height + opacity 180ms `cubic-bezier(0.25,1,0.5,1)`, chevron rotates with it. New feed row fades in 150ms; removed row fades out 120ms, siblings reflow without animation. Copy icon crossfade 120ms. Toasts and button press: built. All off under reduced motion.
- **Real-time.** None. Status and posts refresh on load or window focus (query defaults). Adding or removing a feed invalidates Alert feeds and Posts.
- **Destructive confirmation.** Remove feed only: Eve never shows the URL again (D-E5-5), so re-adding needs the RSS link from Google Alerts. The dialog body says so. Updating verification needs none.
- **Unsaved changes.** No navigate-away prompt, as in Settings.

### Style decisions

**Per DESIGN.md.** No new tokens, components or icons outside Lucide. Hairline sections; rows not cards; one filled button per view; icon-plus-text badges; mono 12.5px for masked URLs and queries; WAT dates with tabular figures.

### Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Group label | 8 × 40-char terms | criteria empty → empty state | 40 terms → 5 groups | — | Wraps fully, never truncated; `[overflow-wrap:anywhere]` |
| Terms `C#`, `C++`, `CI/CD` | — | — | — | — | Shown as entered; URL builder encodes |
| Query block | ~450 chars | — | — | — | Wraps inside the block; no horizontal scroll |
| Link buttons | — | — | 15 links | — | Wrap per group; hairlines keep groups apart |
| Feed name | 60 chars, unbroken | no label → "Alert feed" + mask | 10 feeds | — | Wraps; Remove stays top-right, 40–44px on coarse pointers |
| Masked URL | — | URL with fewer than 6 digits (`/1/2`) → `…12` | — | — | Fixed-width mono; never wraps |
| Two feeds, same label | — | — | — | — | The mask tells them apart in row, Remove name, confirm body and email |
| Failure reason | "Redirected (not followed)" + datetime | — | — | unknown code → C-SP-FAIL-UNEXPECTED | Wraps under the badge |
| Verification basis | 500 chars, unbroken URL | — | — | — | `max-w-[72ch]`, `[overflow-wrap:anywhere]` |
| Post title | 300 chars, caps, emoji, RTL/CJK | empty → C-SP-UNTITLED-POST / -ARTICLE, muted (page and email) | — | — | Clamp 2, `dir="auto"`, wraps anywhere |
| Snippet | 1,000 chars | empty → line omitted | — | — | Clamp 2 at 375 and 1280 (D-E5-7), `dir="auto"` |
| Post source | 60-char label | unlabelled → "Alert feed" + mask; removed → "Removed feed" | — | — | Meta wraps; `Rss` icon stays with its text (`whitespace-nowrap` on icon + first word) |
| Tech chips | 40-char name | none → C-SP-NO-TECH | 40 matched | — | 4 chips then "+{n}"; full list in sr text |
| Posts list | — | three empty states | 2,000 posts = 40 pages | — | 50 per page |
| `?page=` | `999`, `abc`, `-1` | — | — | — | Last page / page 1 / page 1 |

### Accessibility requirements

- **Landmarks.** Three `section` regions labelled by their h2. Alert feeds and Posts headings are focus targets (`tabIndex=-1`).
- **Tab order.** Search links: Change stack → per group: LinkedIn, Google posts, Google articles, Alerts toggle → (expanded) Open Google Alerts, Copy posts, Copy articles. Alert feeds: Record/Update verification → each Remove → URL → Label → Add feed. Posts: each title link → Previous → Next.
- **External links.** Every linkedin.com and google.com link (link buttons, Open Google Alerts, post titles; and in email) has `target="_blank" rel="noopener noreferrer"`, a visible `ExternalLink` icon (`aria-hidden`) and sr-only `C-SP-NEWTAB`. Internal links have neither.
- **Names.** Link buttons, Copy buttons and toggles include their group; Remove includes the feed name and mask. A post with an empty title takes its link name from `C-SP-UNTITLED-POST` / `-ARTICLE` + `C-SP-NEWTAB`, so no link is nameless. Disclosure uses `aria-expanded` and `aria-controls`. Query blocks have `aria-label` = block label + group.
- **Copy announcements.** One visually hidden `role="status" aria-live="polite"` region for the page. Copy writes `C-SP-LIVE-COPIED`, clears after 2 s. A refused copy writes nothing to that region and shows `C-SP-COPY-ERR` with `role="alert"`, so the failure is announced and the success words are not (SPP "A copy that the browser refuses is announced as failed, not as copied"). Other errors use `FieldError`/`role="alert"`.
- **Forms.** Labels with `for`; helpers, counters and errors linked by `aria-describedby`; `aria-invalid` on invalid fields; errors announced (`role="alert"`). Focus: first invalid field after client or server field errors; the alert (`tabIndex=-1`) after non-field failures; URL input after success.
- **Dialogs.** Verification dialog and `ConfirmDialog` trap focus; initial focus on the date field (verification) or Cancel (remove); Escape closes; focus returns to the opener, or per F5 step 4 after removal. Title only in the header, divider below.
- **Pending.** Submit buttons `aria-busy`; read-only inputs during requests.
- **Status.** Badges carry text; icons `aria-hidden`. Masked URL has sr text "feed ending" + digits read one by one (`aria-label` with spaces between digits; the visible "…" is `aria-hidden`). Dates as text with WAT.
- **Posts.** `ol` with each `li` labelled by its title (or the untitled slot); tech chips preceded by sr-only "Mentions:". Pagination in a `nav aria-label` = "Posts pages"; current status text is plain; disabled ends use `aria-disabled` and are not removed.
- **Contrast, targets, motion.** Built tokens (≥ 5.3:1). 24×24 minimum on fine pointers, 40–44px on coarse. Colour is never the only signal. Reduced motion removes animations.

### Responsive behavior

Tailwind sm 640, md 768, lg 1024. Checked at 375 and 1280 (and 360, 768, 1024).

| Surface | < 640 (375) | 640–1023 | ≥ 1024 (1280) |
|---|---|---|---|
| Page | Gutter 16px, sections stacked | Same | Gutter 24px, column max 1120px |
| Group row | Label, links (wrap 2+1), toggle stacked; query blocks stacked | From md: label column 20rem + links column | Query blocks side by side |
| Verification row | Name, badge, text, button stacked; button full width | Button auto width at end | One line where it fits; text wraps |
| Feed rows | Name/URL, status, Remove top-right | Same | Three-column grid |
| Registration form | Fields stacked; Add full width | Add auto width | URL, Label and Add in one row |
| Posts rows | Clamp 2 + 2 (snippet stays 2 lines, D-E5-7), meta wraps | Same | Meta on one line; snippet `max-w-[80ch]` |
| Pagination | Status above, buttons spread | Status left, buttons right | Same |
| Dialogs | Built `Dialog` mobile behaviour; footer buttons stack. r2: the verification dialog caps at `100dvh - 2rem` with pinned title and actions and a scrolling body (Revision r2 item 1) | Centred `sm:max-w-lg` (as `MarkVerifiedDialog`); same cap | Same; content fits, no visible change |
| Email | One column, 600px max; group links wrap | — | — |

### Open design questions

Closed in r1: sidebar placement (D-E5-6: Work group after Documents, `Newspaper`) and the 5-line post row (D-E5-7: 2-line snippet kept at 375px).

1. **Email block kind.** Group links in one line need a new label-plus-inline-links block in `email-content.ts` (text form stays one `label: url` per line). Backend owns it; not a product decision.
2. **Pagination total.** `C-SP-PAGE-STATUS` prefers "Page {page} of {pages}"; it needs a total count from the API, or it falls back to "Page {page}". Architect decides.
3. **Mask in the email failure line.** This spec adds `({mask})` after every failing feed's name, labelled or not, so two feeds with one label can be told apart. AC 7.4 allows label plus mask; Gherkin asserts the mask only for an unlabelled feed. Product owner may prefer the label alone when one exists.

### Blockers

- BLOCKER[architect]: The registration endpoint must return each AC 4.4/6.2 refusal as a 400 with a machine-readable reason code on the URL field, from a set of six (not reachable, unexpected response, redirected, not a feed, too large, timed out), and scheduled-read failures must store the same six codes. Without it the UI cannot show the per-reason slots or the email reason phrases. Also: the feed list and registration response must carry the masked URL computed server-side (D-E5-2), name the not-verified refusal code (AC 3.3), and say whether the posts list returns a total count (Open question 2). Carried from `design-spec.md`, updated from five codes to six; it stops only the Frontend error mapping, not Copywriter or Backend work.

### TL;DR for downstream agents

- r2: the verification dialog never exceeds the viewport (`100dvh - 2rem`): title and actions pinned, the fields scroll between them, basis textarea capped at 192px with inner scroll. Slots added: `C-SP-FEED-LABEL-ERR-CHARS`, `C-SP-VERIFY-BASIS-ERR-CHARS`, `C-SP-EMAIL-TEXT-SUMMARY` (from copy deck r1) and `C-SP-FEED-ERR-BUSY` for a registration `503 service_unavailable`.
- New `/stack-posts` page (sidebar Work group after Documents, `Newspaper`) with three stacked sections: Search links (per group of ≤ 8 terms: LinkedIn, Google posts, Google articles as new-tab links, plus a collapsed Google Alerts queries panel with Copy buttons), Alert feeds (verification row and dialog modelled on Job Sources; then feed rows and a URL + label form, limit 10), Posts (50 per page, text-only rows, 2-line snippet at every width, real `?page=` links).
- One filled button per view: Record verification until verified, then Add feed. Copy success is a label swap plus a polite announcement; a refused copy is announced as failed. Toasts only for verification saved, feed added, feed removed.
- Errors follow EPIC-0004 r1 with no exception: field errors inline, 4xx messages verbatim, Eve 5xx/network/4xx-without-message to fixed retry slots. Six registration and read reasons, each with its own slot; "Unexpected response" and "Redirected (not followed)" are fixed text and read the same at registration, on the row and in email.
- Feed URLs: rows, posts and email show only the label (or "Alert feed") plus the API-supplied mask `…142`; no reveal or edit control; a helper says to remove and re-add to change a URL. Read times shown as 02:00, 08:00, 14:00 and 20:00 WAT. Empty titles get `C-SP-UNTITLED-*`. Icons added where they aid scanning: `Clock`, `CalendarDays`, `Rss`, `Trash2`, `Info`.
- Daily summary: "Stack posts" section before Spend: one compact block per group, up to 10 new posts (title link, date, technologies, no snippet, no time-window wording), "{n} more" link, failing feeds as "{name} ({mask}): {reason}". Open: email block kind, pagination total, mask on labelled failure lines. BLOCKER[architect] for six reason codes and server-side mask.
