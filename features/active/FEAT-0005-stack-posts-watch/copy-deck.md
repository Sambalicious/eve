# EPIC-0005 Copy deck: Stack posts

Inputs: `prd.r1.md` (D-E5-1 to D-E5-8), `gherkin/*.feature` r1 and `gherkin/README.md`, `design-spec.r1.md` (copy slots `C-SP-*`), EPIC-0004 `copy-deck.md` (voice), built copy in `entities/job-source/model/copy.ts`, `features/edit-job-criteria/model/copy.ts`, `shared/ui/load-error-alert.tsx`, `features/resolve-submission/ui/external-button.tsx`, `shared/lib/format-wat.ts`, and `renderDailySummary` in `apps/api/src/notification/email-content.ts`.

Every design-spec r1 slot has a row below. No slot was added and none was dropped. Strings marked PENDING are proposals waiting for the Candidate; build them as written until a decision changes them.

**Revision r1 (run epic-0005-f, follow-ups).** Inputs added: `architecture.r1.md` "Revision r1 (follow-ups)" and Candidate decisions D-E5-10, D-E5-11 and D-E5-14. Edited in place; no string outside this list changed.

- C-SP-UNTITLED-POST and C-SP-UNTITLED-ARTICLE are final (D-E5-10 gave the call to the Copywriter). The proposed text stands, so nothing in the built code changes except the PENDING comments.
- C-SP-EMAIL-FAIL-LINE is approved as "{name} ({mask}): {reason}" on every line, labelled or not (D-E5-11).
- New C-SP-EMAIL-TEXT-SUMMARY: the count list also ends the text/plain part (D-E5-14, AC 8.5). C-SP-EMAIL-SUMMARY-COUNT is unchanged and now feeds both places.
- New C-SP-FEED-LABEL-ERR-CHARS and C-SP-VERIFY-BASIS-ERR-CHARS for the new `invalid_characters` field problem (architecture r1, item 4).
- No new reason phrase. Architecture r1 decided that an internal error during a scheduled read leaves the feed's state alone and is only logged, so the six C-SP-FAIL-* phrases stay the complete set.
- "Up to 60 characters" (C-SP-FEED-LABEL-HELP), "{n} of 500" (C-SP-VERIFY-BASIS-COUNT) and the two "Use N characters or fewer." lines count Unicode code points after trimming. The words stay "characters": that is what the Candidate thinks they are typing.

No string is PENDING after r1.

**Revision r2 (run epic-0005-g, follow-ups batch 2).** Inputs added: `architecture.r1.md` "Revision r4" and `design-spec.r2.md` "Revision r2". Edited in place; no string outside this list changed.

- New C-SP-FEED-ERR-BUSY: "Eve was busy for a moment. Nothing was saved. Try again in a few seconds." It is shown when `POST /alert-feeds` answers 503 `service_unavailable` after a database lock wait timed out (architecture r4 item 3). Every other Eve 5xx keeps C-SP-FEED-ERR-NET. The API sends `Retry-After: 5`, but the line gives no number. "A few seconds" stays true if the value changes, and the button has no countdown.
- C-SP-FEED-LABEL-ERR-CHARS and C-SP-VERIFY-BASIS-ERR-CHARS are unchanged. Architecture r4 adds C1 controls, bidi controls, U+200B, U+2060 and U+FEFF to `invalid_characters`. All of them are invisible, so "hidden character" already describes them. The Notes column is updated.
- Design-spec r2 now has slot rows for C-SP-FEED-LABEL-ERR-CHARS, C-SP-VERIFY-BASIS-ERR-CHARS and C-SP-EMAIL-TEXT-SUMMARY under the same keys (N-9). The r1 note to the Designer is closed.
- N-7 (dialog layout) adds no copy.

No string is PENDING after r2.

### Voice and tone

Eve's built copy is short, literal and second person. It names the cause, then the next step, and never apologises. This deck keeps that voice and adds one rule for this page: say only what Eve actually does. Eve builds links and reads Google Alerts feeds. It never opens LinkedIn, and it can't stop hiring posts from showing up.

| Adjective | Do | Don't |
|---|---|---|
| Plain | "Use 60 characters or fewer." | "Label exceeds the maximum permitted length." |
| Exact | "Eve reads your Google Alerts feeds at 02:00, 08:00, 14:00 and 20:00 WAT." | "Eve keeps an eye on LinkedIn for you." |
| Honest | "Excluding hiring posts is a hint to LinkedIn and Google, so some results will still be hiring posts or job ads." | "Hiring posts filtered out." |

Tone by context:

- **Success.** A short fact with a full stop. "Alert feed added." No exclamation marks.
- **Error.** Cause, then the fix. Fetch failures also say "Nothing was saved." so the Candidate knows the form still holds their input and no feed exists. Never blame the Candidate.
- **Empty.** State why the list is empty and the one next step. No encouragement copy.
- **Destructive confirmation.** Removing an Alert feed is the only one. Name the feed, say what stops now, say what stays, and say what re-adding needs (the RSS link from Google Alerts, because Eve never shows the URL again).

Mechanics, matching built copy: sentence case; straight quotes; no em dashes or en dashes; no parentheses in new UI strings except the PRD-fixed "Redirected (not followed)", the built "(opens in a new tab)", "(optional)" and "(Required)" markers, and the email failure line; full stop on sentences, none on labels, buttons, badges and reason phrases; "WAT" after every clock time; dates through `formatWatDate` ("21 Oct 2026") and `formatWatDateTime` ("21 Oct 2026, 14:00 WAT"); "…" is the single ellipsis character.

### Glossary

| Term | Use | Avoid | Notes |
|---|---|---|---|
| Stack post | One stored LinkedIn post or article found through an Alert feed; "Stack posts" is the page, nav item and email heading | Article (for both kinds), item, result, entry, story | Proposed CONTEXT.md term (PRD). Inside the Posts section, "post" alone is fine because the heading sets the context. |
| Alert feed | A Google Alerts RSS feed the Candidate registered | Feed (alone, in toasts, email or text outside the Alert feeds section), RSS feed (for the registered thing), Job Source, source | PRD glossary note: "feed" alone is ambiguous. Inside the Alert feeds section, where the heading names the term, buttons may say "Add feed", "Remove feed" and "Your feeds" to fit their 2-word budget. Toasts, errors and email use "Alert feed". |
| RSS link | The URL Google Alerts gives for an alert delivered to "RSS feed" | Feed URL (in instructions), XML link | "Feed URL" stays the field label because that is what the Candidate pastes into. Instructions say "RSS link" because that is what Google's UI shows. |
| Search links | The section of built LinkedIn and Google links | Saved searches, queries | Eve never requests them. |
| Google Alerts query | The copyable query text per group | Search string, filter, keywords | "Posts query", "Articles query". |
| group | Up to 8 terms that share one set of links | Batch, chunk, set | Labelled by its terms. |
| post / article | The two kinds of Stack post | Pulse, update, blog | Badge text "Post", "Article". |
| verification | The recorded date and basis for permitted use | Approval, consent, licence | Same word as Job Sources ("Verified", "Not verified"). |
| permitted use | What the verification records | Allowed, legal, compliant | Matches built "Basis for permitted use". |
| reads / read | Eve fetching an Alert feed | Scrapes, crawls, syncs, checks | "Last read", "Scheduled reads". |
| Failing | Badge for an Alert feed whose last read failed | Broken, error, down | Clears after the next good read. |
| Removed feed | Source of a Stack post whose Alert feed was removed | Deleted feed, unknown source | PRD-fixed. |
| job criteria | Lower case mid-sentence; "Job criteria" as the Settings section title | Filters, preferences, stack | EPIC-0004 glossary. "Stack" appears only in the fixed "Stack posts". |
| Frameworks, Technologies | The two job criteria lists, capitalised as their labels | Skills, tags | |
| Eve | The product as actor | The assistant, the system, we | |
| Add / Remove | Register / unregister an Alert feed | Create, delete, connect, disconnect | |
| Copy | Put a query on the clipboard | Grab, duplicate | |

### Copy deck

Char limits are hard maximums for the rendered string with typical variable values (60-character label, 6-digit mask, 8 × 40-character terms where noted). "Fixed" means the PRD or Gherkin sets the text and it must match byte for byte. `{mask}` is the API-supplied "…654321". `{datetime}` is `formatWatDateTime` output; `{date}` is `formatWatDate` output. Gherkin abbreviations follow the design spec: SPP, SL, AFV, AF, ING, PL, DS, DSN.

#### Page frame and Search links

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| C-SP-NAV | Sidebar item | always | Stack posts | 11, fixed | SPP: "The sidebar has a "Stack posts" entry in the Work group after Documents…" | |
| C-SP-PAGE-TITLE | Page heading and document title | always | Stack posts | 11, fixed | SPP: "The Stack posts page shows its three sections in order" | Document title follows the app pattern, e.g. "Stack posts · Eve" if the shell adds a suffix. |
| C-SP-LINKS-TITLE | Section heading | always | Search links | 12, fixed | SPP: "The Stack posts page shows its three sections in order" | |
| C-SP-LINKS-DESC | Section description | criteria present | Past-week searches from your job criteria. Excluding hiring posts is a hint to LinkedIn and Google, so some results will still be hiring posts or job ads. | 145 | SL: "The page says excluding hiring posts is a hint, not a guarantee" | 25 words. Carries both Gherkin assertions. Must not be shortened to drop "some results will still be hiring posts or job ads". |
| C-SP-LINKS-EDIT | Section action link | criteria present | Change job criteria | 19 | — | Same text as EPIC-0004 C-JC-EMPTY-ACTION and C-JC-TECH-EDIT: one destination, one name. Replaces the wireframe placeholder "Change stack". Links to `/settings#job-criteria`. |
| C-SP-GROUP-N | Meta label | ≥ 2 groups | Group {i} of {n} | 12 | SL: "Terms are split in order into groups of up to 8" | Rendered uppercase by CSS; the string stays sentence case. |
| C-SP-GROUP-LABEL | Group label, page and email | per group | {terms} | — | SL: "A group is labelled by its terms"; "Terms keep the saved order and the entered form" | Terms joined by ", " exactly as saved. No "and", no full stop, no quotes. Up to 8 × 40 characters plus separators; never truncated. |
| C-SP-LINK-LI | Link button | per group | LinkedIn posts | 14 | SL: "The LinkedIn content search link for a group" | |
| C-SP-LINK-G-POSTS | Link button | per group | Google posts | 12 | SL: "The Google posts search link for a group" | |
| C-SP-LINK-G-ARTICLES | Link button | per group | Google articles | 15 | SL: "The Google articles search link for a group" | |
| C-SP-LINK-LI-SR | Accessible name | per link | LinkedIn posts for {group label} (opens in a new tab) | — | SPP: "Every control on the page has an accessible name"; "Every LinkedIn and Google link on the page opens in a new tab…" | Starts with the visible label (WCAG 2.5.3). The suffix is C-SP-NEWTAB. |
| C-SP-LINK-G-POSTS-SR | Accessible name | per link | Google posts for {group label} (opens in a new tab) | — | same | |
| C-SP-LINK-G-ARTICLES-SR | Accessible name | per link | Google articles for {group label} (opens in a new tab) | — | same | |
| C-SP-NEWTAB | sr-only suffix | every external link | (opens in a new tab) | 20, built | SPP: "Every LinkedIn and Google link on the page opens in a new tab…" | Reuse the built string from `ExternalButton`. |
| C-SP-ALERTQ-TOGGLE | Disclosure button | per group | Google Alerts queries | 21 | SL: "Two copyable Google Alerts query strings per group…" | |
| C-SP-ALERTQ-TOGGLE-SR | Accessible name | per group | Google Alerts queries for {group label} | — | SPP: "Every control on the page has an accessible name" | State comes from `aria-expanded`, not from the name. |
| C-SP-ALERTQ-HOWTO | Disclosure body | expanded | Create an alert with a query, set "Deliver to" to "RSS feed", then paste the feed URL under Alert feeds. | 105 | SL: "The page links to Google Alerts and explains how to create an RSS alert" | 20 words. Google's two UI terms in straight quotes, exactly as Google shows them. |
| C-SP-ALERTQ-OPEN | External link | expanded | Open Google Alerts | 18 | same | Followed by C-SP-NEWTAB for screen readers. |
| C-SP-ALERTQ-POSTS-LABEL | Block label | expanded | Posts query | 11 | SL: "Two copyable Google Alerts query strings per group…" | Block `aria-label`: "Posts query for {group label}". |
| C-SP-ALERTQ-ARTICLES-LABEL | Block label | expanded | Articles query | 14 | same | Block `aria-label`: "Articles query for {group label}". |
| C-SP-COPY | Button | idle | Copy | 4 | SL: "Copying a Google Alerts query string puts exactly that string on the clipboard" | |
| C-SP-COPY-SR | Accessible name | per button | Copy posts query for {group label} / Copy articles query for {group label} | — | SPP: "Every control on the page has an accessible name" | |
| C-SP-COPIED | Button | 2 s after copy | Copied | 6 | SPP: "A copy button announces success to screen readers" | Same width as "Copy" plus icon; no layout shift. |
| C-SP-LIVE-COPIED | Polite live region | after copy | Posts query copied. / Articles query copied. | 22 | SPP: "A copy button announces success to screen readers" | Cleared after 2 s. |
| C-SP-COPY-ERR | Inline under block, `role="alert"` | clipboard refused | Couldn't copy. The query is selected, so press Ctrl+C or Cmd+C. | 64 | SPP: "A copy that the browser refuses is announced as failed, not as copied" | Never contains "copied". Nothing goes to the polite region. |
| C-SP-LINKS-EMPTY-TITLE | Empty state title | both lists empty | No frameworks or technologies saved | 35 | SL: "With no frameworks and no technologies the section explains why and links to Settings" | Avoids "stack" (EPIC-0004 glossary). |
| C-SP-LINKS-EMPTY-BODY | Empty state body | same | Search links are built from the Frameworks and Technologies in your job criteria. | 82 | same; SL: "Clearing every term turns the links into the empty state on the next load" | 13 words. |
| C-SP-LINKS-EMPTY-ACTION | Empty state link | same | Add job criteria | 16 | SL: "The empty-state link opens the Job criteria section in Settings" | Links to `/settings#job-criteria`. |

#### Alert feeds: section, verification and dialog

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| C-SP-FEEDS-SEC-TITLE | Section heading | always | Alert feeds | 11, fixed | SPP: "The Stack posts page shows its three sections in order" | |
| C-SP-FEEDS-DESC | Section description | always | Eve reads your Google Alerts feeds at 02:00, 08:00, 14:00 and 20:00 WAT. It never opens LinkedIn. | 100 | AF: "Runs start at 02:00, 08:00, 14:00 and 20:00 WAT" | 17 words. "Never opens LinkedIn" is true: reads go only to `www.google.com/alerts/feeds/`, and post links are taken from the redirect parameter without a request (AC 1.4, 5.2, 6.1). |
| C-SP-PAUSED | Section note | global pause | Scheduled reads are paused. You can still add feeds. Reads restart at the next scheduled time after you resume automation. | 125 | AF: "A scheduled run during the global pause reads nothing…"; "After resume, reading continues at the next 6-hour run, not at once"; "Registration still runs during a global pause" | 20 words. Names no single time; the description has the four. |
| C-SP-VERIFY-SOURCE | Verification row name | always | Google Alerts feeds | 19 | AFV: "The Alert feeds section starts with the verification record" | |
| C-SP-VERIFY-NONE | Badge | not verified | Not verified | 12, built | AFV: "Until verification is recorded the page explains that it is required and why" | Reuse `jobSourceCopy.notVerified`. |
| C-SP-VERIFY-WHY | Row text | not verified | Eve reads no Alert feed until you record that reading them is permitted, the same rule as every Job Source. Search links work without it. | 140 | AFV: "Until verification is recorded the page explains that it is required and why"; "The registration form is unavailable until verification is recorded" | 25 words. Carries "required before Eve reads any Alert feed" and "same rule as every Job Source". |
| C-SP-VERIFY-ACTION | Filled button | not verified | Record verification | 19 | AFV: "The Candidate records a verification" | |
| C-SP-VERIFY-DONE | Badge | verified | Verified | 8, built | AFV: "A recorded verification is shown after reload" | |
| C-SP-VERIFY-RECORD | Row text | verified | Verified {date}: {basis} | 520 | AFV: "The Candidate records a verification"; "A recorded verification is shown after reload" | Reuse `jobSourceCopy.verified`. {basis} up to 500 characters, rendered as text. |
| C-SP-VERIFY-UPDATE | Outline button | verified | Update verification | 19 | AFV: "The Candidate updates the date and basis…"; "The Candidate has no action to remove a recorded verification" | |
| C-SP-VERIFY-DIALOG-TITLE | Dialog title | open | Verify Google Alerts feeds | 26 | — | Same title for record and update. |
| C-SP-VERIFY-DATE-LABEL | Field label | dialog | Verification date (Required) | 28, built | AFV: "The Alert feeds section starts with the verification record" | Reuse `jobSourceCopy.verifyDialog.date` plus the built "(Required)" marker. |
| C-SP-VERIFY-BASIS-LABEL | Field label | dialog | Basis for permitted use (Required) | 34, built | same | Reuse `jobSourceCopy.verifyDialog.basis`. |
| C-SP-VERIFY-BASIS-HELP | Helper | dialog | What you checked and where, for example the Google Alerts terms you reviewed. | 78 | — | 13 words. |
| C-SP-VERIFY-BASIS-COUNT | Counter | dialog | {n} of 500 | 10 | AFV: "Basis length limits are measured after trimming" | {n} is the trimmed length. Destructive text colour above 500. |
| C-SP-VERIFY-DATE-ERR | Field error | date missing or not a real date; server field error with no message | Enter the verification date. | 28, built | AFV: "The date must be a real calendar date"; "The date and basis must be set together"; SPP: "A refused verification shows the API's error and keeps the typed date and basis" | Reuse C-VAL-SRC-1. A server field error that carries a message shows that message instead. |
| C-SP-VERIFY-DATE-FUTURE | Field error | after today in WAT | Enter today or an earlier date. | 31 | AFV: "The date may be today in WAT but not tomorrow in WAT"; SPP: "A field validation error is linked to its field and announced" | Says what is allowed. "Today" is the WAT date, which is also the input's `max`. |
| C-SP-VERIFY-BASIS-ERR | Field error | blank after trimming | Enter the basis for permitted use. | 34, built | AFV: "A basis that is empty after trimming is refused" | Reuse `jobSourceCopy.verifyDialog.basisMissing`. |
| C-SP-VERIFY-BASIS-LONG | Field error | over 500 after trimming | Use 500 characters or fewer. | 28 | AFV: "Basis length limits are measured after trimming" | Built "Use N characters or fewer" form. r1: counts code points. |
| C-SP-VERIFY-BASIS-ERR-CHARS | Field error | r1: server or client `invalid_characters` (a control character other than tab or line break) | The basis has hidden characters Eve can't save. Type it again or paste it as plain text. | 88 | — (architecture r1 item 4; no scenario yet) | New in r1. Names no code point: the Candidate can't see the character and "U+0000" would mean nothing. r2: also covers C1 controls, bidi controls, U+200B, U+2060 and U+FEFF, all invisible, so the text stands. Line breaks are allowed, so the line doesn't mention them. Shown after a blank-basis error would be, before the length error. |
| C-SP-VERIFY-SUBMIT | Dialog submit | idle | Save verification | 17 | AFV: "The Candidate records a verification" | |
| C-SP-SAVING | Dialog submit | pending | Saving… | 7, built | — | |
| C-SP-CANCEL | Dialog cancel | always | Cancel | 6, built | — | Used by both dialogs. |
| C-SP-VERIFY-SAVED | Toast | success | Verification saved. | 19 | SPP: "A successful write on the page shows a success toast"; AFV: "The Candidate records a verification" | Same text after an update. |
| C-SP-VERIFY-ERR-NET | Dialog alert | Eve 5xx, network failure, 4xx without message | Couldn't save the verification. Nothing changed. Try again. | 60 | — | C-ERR-2 form. |
| C-SP-ERR-API | Alerts on this page | 4xx with `error.message`, no field mapping | {error.message} | — | SPP: "A failed feed removal shows the API's error and keeps the feed listed"; "A write without a valid CSRF token is refused and changes nothing"; AFV: "Registering an Alert feed before verification is refused and nothing is fetched" | Verbatim as the `AlertTitle`. No prefix, wrapper or title of our own. Never used for a 5xx message. |

#### Alert feeds: list, form and removal

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| C-SP-FEEDS-TITLE | Subsection heading | verified | Your feeds | 10 | AF: "Each feed shows its label, masked URL and last successful read" | |
| C-SP-FEEDS-COUNT | Counter | verified | {n} of 10 | 8 | AF: "The 10th feed is accepted" | Tabular figures. |
| C-SP-FEEDS-CHANGE-HELP | Helper with `Info` icon | verified, ≥ 1 feed | Saved URLs stay hidden. To change one, remove the feed and add the new URL. | 76 | AF: "The Candidate changes a feed URL by removing the feed and registering the new URL" | 15 words. |
| C-SP-FEEDS-NONE | Line in place of rows | verified, 0 feeds | None added yet. Create an alert from a query in Search links. | 61 | AF: "Verified with no feeds, the page invites the Candidate to create and register one" | 12 words. |
| C-SP-FEED-URL-LABEL | Field label | form | Feed URL | 8 | AF: "The Candidate registers an Alert feed with a label" | |
| C-SP-FEED-URL-PLACEHOLDER | Placeholder | empty input | https://www.google.com/alerts/feeds/… | 37 | — | No example digits. Never replaces the label. |
| C-SP-FEED-URL-HELP | Helper | form | The RSS link from your Google alert. The queries are in Search links. | 70 | AF: "Verified with no feeds, the page invites the Candidate to create and register one" | 13 words. |
| C-SP-FEED-LABEL-LABEL | Field label | form | Label | 5 | AF: "The Candidate registers an Alert feed with a label" | Followed by C-SP-OPTIONAL. Accessible name "Label (optional)". |
| C-SP-OPTIONAL | Marker | label field | (optional) | 10 | AF: "A feed with no label is shown as "Alert feed"…" | Lower case, matching the built "(Required)" position and style. |
| C-SP-FEED-LABEL-HELP | Helper | form | Shown in the list and the daily email. Up to 60 characters. | 60 | AF: "Label length is measured after trimming" | 12 words. |
| C-SP-FEED-ADD | Filled button | idle | Add feed | 8 | AF: "The Candidate registers an Alert feed with a label" | "feed" alone is allowed here; see glossary. |
| C-SP-FEED-CHECKING | Button | pending | Checking feed… | 14 | AF: "Double-submitting a registration stores one feed" | Shown while Eve makes its one registration fetch. |
| C-SP-FEED-URL-ERR-FORMAT | Field error under URL | AC 4.2 pattern fails | This isn't a Google Alerts feed URL. Those start with https://www.google.com/alerts/feeds/ | 90 | AF: "A URL that does not match the Alert feed pattern exactly is refused before any request"; SPP: "A field validation error is linked to its field and announced" | 14 words. No final full stop: it would read as part of the URL. Same string for the client check and the server field error. |
| C-SP-FEED-URL-ERR-DUP | Field error under URL | already registered | This feed is already registered. | 32, fixed | AF: "A URL already registered is refused"; SPP: "A refused feed registration shows the API's error and keeps the typed URL and label" | PRD AC 4.3. |
| C-SP-FEED-ERR-LIMIT | Field error under URL | 11th feed | The limit is 10 Alert feeds. Remove one to add another. | 55 | AF: "An 11th feed is refused with a message naming the limit of 10" | Names the limit as a numeral, so "10" is assertable. |
| C-SP-FEED-LABEL-ERR-LONG | Field error under Label | over 60 after trimming | Use 60 characters or fewer. | 27 | AF: "A label longer than 60 characters after trimming is refused"; SPP: "A field validation error is linked to its field and announced" | r1: counts code points. |
| C-SP-FEED-LABEL-ERR-CHARS | Field error under Label | r1: server or client `invalid_characters` (any control character, tab included) | The label has a tab or hidden character. Type it again. | 55 | — (architecture r1 item 4; no scenario yet) | New in r1; r2 adds C1, bidi, U+200B, U+2060 and U+FEFF with no text change. "Tab" is named because it is the one a Candidate can actually paste into a one-line field. Shown before the length error. |
| C-SP-FEED-ERR-UNREACHABLE | Field error under URL | reason `not reachable` | Not reachable. Eve couldn't connect to Google. Nothing was saved. Try again shortly. | 85 | AF: "A registration fetch that fails stores nothing and gives a plain reason" | Starts with C-SP-FAIL-UNREACHABLE. |
| C-SP-FEED-ERR-UNEXPECTED | Field error under URL | reason `unexpected response` | Unexpected response. Google didn't send the feed. Nothing was saved. Check the alert's RSS link. | 96 | AF: "A registration fetch that fails stores nothing and gives a plain reason"; "Registration and a scheduled read report the same reason for the same response" | Starts with the fixed phrase. Covers Google's 404, 500, 403, 204. |
| C-SP-FEED-ERR-REDIRECT | Field error under URL | reason `redirected` | Redirected (not followed). Google pointed Eve elsewhere. Nothing was saved. Copy the RSS link again from Google Alerts. | 120 | AF: "A registration fetch that gets a redirect is not followed and stores nothing"; "Registration and a scheduled read report the same reason for the same response" | Starts with the fixed phrase. 18 words. |
| C-SP-FEED-ERR-NOTFEED | Field error under URL | reason `not a feed` | Not a feed. Google sent back a page, not a feed. Nothing was saved. Check the RSS link. | 88 | AF: "A registration fetch that fails stores nothing and gives a plain reason" | Starts with C-SP-FAIL-NOTFEED. |
| C-SP-FEED-ERR-TOOLARGE | Field error under URL | reason `too large` | Too large. The feed is over Eve's size limit. Nothing was saved. | 64 | same | Starts with C-SP-FAIL-TOOLARGE. No fix offered because the Candidate can't shrink a Google feed; the sentence says nothing was saved so they know where they stand. |
| C-SP-FEED-ERR-TIMEOUT | Field error under URL | reason `timed out` | Timed out. Google didn't answer in time. Nothing was saved. Try again. | 70 | same | Starts with C-SP-FAIL-TIMEOUT. |
| C-SP-FEED-ERR-NET | Form alert | Eve 5xx, network failure, 4xx without message | Couldn't add the Alert feed. Nothing was saved. Try again. | 58 | — | C-ERR-2 form. A Google 5xx during the registration fetch is C-SP-FEED-ERR-UNEXPECTED, not this. |
| C-SP-FEED-ERR-BUSY | Form alert | r2: Eve 503 `service_unavailable` on registration (a lock wait timed out) | Eve was busy for a moment. Nothing was saved. Try again in a few seconds. | 73 | — (architecture r4 item 3; no scenario yet) | New in r2. 14-word budget. The alert sits above Add in the registration form, so it does not need to name the Alert feed. The cause is "busy for a moment" because that is true and needs no action beyond waiting. "Nothing was saved." matches the fetch-failure lines, so the Candidate knows no feed exists and the form still holds their input. No number of seconds and no countdown (design r2). |
| C-SP-FEED-ADDED | Toast | success | Alert feed added. | 17 | SPP: "A successful write on the page shows a success toast" | Never the URL or label. |
| C-SP-FEED-FALLBACK-NAME | Row name, post source, email | no label | Alert feed | 10, fixed | AF: "A feed with no label is shown as "Alert feed" with the last 6 digits of its URL"; "A short final digit run is masked with digits from across the slash" | The mask follows as its own element. |
| C-SP-FEED-MASKED | Row meta | always | {mask} | 7 | AF: "The Alert feeds list on the page shows only the label and the last 6 digits"; "A short final digit run is masked…" | Visible "…654321" (no slash); "…12" when the URL has 2 digits. The "…" is `aria-hidden`; sr text in Accessibility text. |
| C-SP-FEED-LASTREAD | Row status | ≥ 1 good read | Last read {datetime} | 32 | AF: "Each feed shows its label, masked URL and last successful read"; "A newly registered feed shows the registration fetch as its last successful read" | "Last read 21 Oct 2026, 14:00 WAT". |
| C-SP-FEED-FAILING | Badge | last read failed | Failing | 7 | AF: "A failed read marks the feed failing with reason and time"; "A failing feed becomes healthy after a later successful read" | |
| C-SP-FEED-FAIL-REASON | Row line | failing | {reason} · {datetime} | 60 | AF: "A failed read marks the feed failing with reason and time"; "A feed stays failing across repeated failed runs until a read succeeds" | "Timed out · 21 Oct 2026, 14:00 WAT". {reason} from C-SP-FAIL-*. |
| C-SP-FAIL-UNREACHABLE | Reason phrase: row, email, start of field error | code `not reachable` | Not reachable | 13 | AF: "A failed read marks the feed failing with reason and time" | No full stop when used as a phrase. See BLOCKER[gherkin] on case. |
| C-SP-FAIL-UNEXPECTED | same | code `unexpected response`, and any unknown code | Unexpected response | 19, fixed | AF: "A failed read marks the feed failing with reason and time" (500, 404 rows) | PRD D-E5-1. |
| C-SP-FAIL-REDIRECT | same | code `redirected` | Redirected (not followed) | 25, fixed | AF: "A redirect during a scheduled read is not followed"; "A failed read marks the feed failing with reason and time" (301 row) | PRD D-E5-1. |
| C-SP-FAIL-NOTFEED | same | code `not a feed` | Not a feed | 10 | AF: "A feed that returns unparseable content does not stop the others" | |
| C-SP-FAIL-TOOLARGE | same | code `too large` | Too large | 9 | AF: "A scheduled read that streams past the size cap is stopped and recorded as too large" | |
| C-SP-FAIL-TIMEOUT | same | code `timed out` | Timed out | 9 | AF: "Logs and error messages show only the label and last 6 digits" (timeout row) | |
| C-SP-FEED-REMOVE | Ghost button with `Trash2` | per row | Remove | 6 | AF: "Removing a feed stops reading it at once" | |
| C-SP-FEED-REMOVE-SR | Accessible name | per row | Remove {name}, feed ending {digits} | — | SPP: "Every control on the page has an accessible name" | Starts with the visible "Remove". {digits} separated by spaces so each is read alone ("6 5 4 3 2 1"). Unlabelled: "Remove Alert feed, feed ending 6 5 4 3 2 1". |
| C-SP-REMOVE-TITLE | Confirm dialog title | open | Remove this Alert feed? | 23 | — | |
| C-SP-REMOVE-BODY | Confirm dialog body | open | Eve stops reading {name} {mask} now. Its posts stay until they age out. Adding it back needs its RSS link from Google Alerts, because Eve can't show the URL again. | 180 | AF: "Stack posts from a removed feed stay and show "Removed feed" as their source"; "The Candidate changes a feed URL by removing the feed and registering the new URL" | 30 words with a 2-word name, over the design's 25. Every clause is required by the slot intent, so I kept them; see Conflicts for the shorter fallback. {name} is the label or "Alert feed". |
| C-SP-REMOVE-CONFIRM | Destructive button | open | Remove feed | 11 | — | |
| C-SP-REMOVE-DONE | Toast | success | Alert feed removed. | 19 | SPP: "A successful write on the page shows a success toast" | |
| C-SP-REMOVE-ERR-NET | Dialog alert | Eve 5xx, network failure, 4xx without message | Couldn't remove the Alert feed. Eve still reads it. Try again. | 62 | SPP: "A failed feed removal shows the API's error and keeps the feed listed" | |

#### Posts

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| C-SP-POSTS-TITLE | Section heading | always | Posts | 5, fixed | SPP: "The Stack posts page shows its three sections in order" | |
| C-SP-POSTS-DESC | Section description | ≥ 1 post | LinkedIn posts and articles from your Alert feeds, newest first. | 64 | PL: "Stack posts are listed newest first by published date" | |
| C-SP-KIND-POST | Badge | kind post | Post | 4 | PL: "A row shows title link, kind, snippet, WAT date, matched technologies and source label" | |
| C-SP-KIND-ARTICLE | Badge | kind article | Article | 7 | PL: "An article row shows the kind "article"" | Gherkin quotes lower case; see BLOCKER[gherkin]. |
| C-SP-UNTITLED-POST | Title link text, page and email | empty title, kind post | Untitled LinkedIn post | 22 | ING: "An entry with an empty title and snippet is still kept if its target is a LinkedIn post"; SPP: "Every control on the page has an accessible name" | Final in r1 (D-E5-10). Muted on the page. Accessible name adds C-SP-NEWTAB. It says what the link opens, which is all the Candidate needs to decide whether to click a post with no text. "Untitled" alone would hide that the link leaves Eve for LinkedIn. |
| C-SP-UNTITLED-ARTICLE | same | empty title, kind article | Untitled LinkedIn article | 25 | same | Final in r1 (D-E5-10), as above. |
| C-SP-POSTED | Meta date | feed date known | Posted {date} | 18, fixed verb | PL: "A row shows title link, kind, snippet, WAT date…" | "Posted 21 Oct 2026". |
| C-SP-FOUND | Meta date | no feed date | Found {date} | 17, fixed verb | PL: "A post whose date fell back to first-seen says "Found"" | "Found 21 Oct 2026". |
| C-SP-TECH-SR | sr-only prefix | chips shown | Mentions: | 9 | PL: "A row shows title link, kind, snippet, WAT date, matched technologies and source label" | |
| C-SP-TECH-MORE | Chip | > 4 matched | +{n} | 4 | — | sr text "and {n} more". |
| C-SP-NO-TECH | Meta | no matched technology | No listed technology in the snippet | 35, fixed | PL: "A row with no matched technology says so" | Kept although the title also counts for matching (AC 5.6); the PRD and Gherkin fix it. |
| C-SP-SOURCE | Meta with `Rss` icon | feed exists | from {name} | 68 | PL: "A row from an unlabelled feed shows "Alert feed" with the last 6 digits as its source" | Labelled: "from React posts". Unlabelled: "from Alert feed …654321". Lower-case "from" because it follows the date and chips in one meta line. |
| C-SP-SOURCE-REMOVED | Meta with `Rss` icon | feed removed | Removed feed | 12, fixed | PL: "A row from a removed feed shows "Removed feed" as its source" | No "from". |
| C-SP-PAGE-PREV | Pagination | > 1 page | Previous | 8 | PL: "The list shows 50 posts per page with next and previous controls" | |
| C-SP-PAGE-NEXT | Pagination | > 1 page | Next | 4 | same | |
| C-SP-PAGE-STATUS | Pagination | > 1 page | Page {page} of {pages} | 16 | PL: "The last of 2,000 posts is reachable on page 40" | "Page {page}" when the API gives no total (design open question 2). |
| C-SP-PAGE-NAV-SR | `nav` label | > 1 page | Posts pages | 11 | SPP: "Every control on the page has an accessible name" | |
| C-SP-POSTS-EMPTY-UNVERIFIED-TITLE | Empty state title | not verified | Posts start after verification | 30 | PL: "No verification yet points to the verification step"; AFV: "Before verification the Posts section points to the verification step" | |
| C-SP-POSTS-EMPTY-UNVERIFIED-BODY | Empty state body | same | Record permitted use under Alert feeds, then add a feed. | 56 | same | |
| C-SP-POSTS-EMPTY-UNVERIFIED-ACTION | Empty state link | same | Go to Alert feeds | 17 | same | Links to `#alert-feeds`. |
| C-SP-POSTS-EMPTY-NOFEEDS-TITLE | Empty state title | verified, 0 feeds, 0 posts | No Alert feeds yet | 18 | PL: "Verified with no feeds points to the Alert query strings and feed registration" | |
| C-SP-POSTS-EMPTY-NOFEEDS-BODY | Empty state body | same | Create an alert from a query in Search links, then add its feed URL under Alert feeds. | 86 | same | 17 words. |
| C-SP-POSTS-EMPTY-WAITING-TITLE | Empty state title | feeds registered, 0 posts | No posts yet | 12 | PL: "Feeds registered but no posts yet" | |
| C-SP-POSTS-EMPTY-WAITING-BODY | Empty state body | same | Eve reads your feeds at 02:00, 08:00, 14:00 and 20:00 WAT and keeps only LinkedIn posts and articles. | 101 | same; ING: "A feed whose entries are all ignored stores nothing and is not failing" | 18 words. Explains why a healthy feed can still add nothing. |

#### Daily summary email: Stack posts section

HTML and plain text carry the same strings. Titles, labels and reasons pass through `untrusted()`. No snippet, no full feed URL, no time-window wording.

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| C-SP-EMAIL-HEADING | Email heading | summary sent | Stack posts | 11, fixed | DS: "The Stack posts section comes after the existing sections and before Spend" | |
| C-SP-EMAIL-LINKS-INTRO | Email p | criteria present | Past-week searches from your job criteria. Some results will still be hiring posts or job ads. | 95 | DS: "The section starts with each group's LinkedIn, Google posts and Google articles links" | 16 words. Same meaning as C-SP-LINKS-DESC: the exclusion is not promised. |
| C-SP-EMAIL-LINK-LI | Email link | per group | LinkedIn posts | 14 | DS: "The section starts with each group's…links"; "At 40 terms the section carries all 15 search links"; "Every LinkedIn and Google link in the email opens in a new tab…" | Plain text: "LinkedIn posts: {url}". |
| C-SP-EMAIL-LINK-G-POSTS | Email link | per group | Google posts | 12 | same | Plain text: "Google posts: {url}". |
| C-SP-EMAIL-LINK-G-ARTICLES | Email link | per group | Google articles | 15 | same | Plain text: "Google articles: {url}". |
| C-SP-EMAIL-LINKS-EMPTY | Email p | criteria empty | Search links need Frameworks or Technologies in your job criteria. Both lists are empty. | 88 | DS: "With empty Job criteria the section explains why there are no links"; "Empty criteria, no verification: the section holds only the empty-criteria explanation" | 14 words. |
| C-SP-EMAIL-LINKS-EMPTY-LINK | Email link | criteria empty | Add job criteria | 16 | same | To `{base}/settings#job-criteria`. Plain text: "Add job criteria: {url}". |
| C-SP-EMAIL-NEW-TITLE | Email p | verified, ≥ 1 new | New Stack posts: {n} | 24 | DS: "The section lists new Stack posts, newest first…"; DSN: "The first summary ever lists posts first seen in the past 24 hours" | {n} counts all new posts, not the 10 listed. Uses the built "Label: n" count style ("Blocked Applications: 3") in place of the design's "New posts ({n})". No time window. |
| C-SP-EMAIL-POST-META | Email line under each title | per post | Posted {date} · {techs} | 120 | DS: "A new post in the email shows title, date and technologies but no snippet" | {techs} joined by ", ". No match: "Posted {date}". No feed date: "Found {date}". Title link text is the post title, or C-SP-UNTITLED-* when empty. |
| C-SP-EMAIL-MORE | Email link | > 10 new | {n} more on your Stack posts page | 36 | DS: "Up to 10 new posts are listed, with a remaining-count line beyond 10" | To `{base}/stack-posts`. Reads correctly for n = 1. |
| C-SP-EMAIL-NONE-NEW | Email p | verified, 0 new | No new Stack posts. | 19 | DS: "With no new posts the section says so" | Gherkin quotes "no new Stack posts" in a negative step; this string contains it. |
| C-SP-EMAIL-FAIL-TITLE | Email p | verified, ≥ 1 failing | Failing Alert feeds | 19 | DS: "Failing feeds are listed with label and reason" | Same word as the page badge. |
| C-SP-EMAIL-FAIL-LINE | Email line | per failing feed | {name} ({mask}): {reason} | 100 | DS: "Failing feeds are listed with label and reason"; "The email shows only a failing feed's label and last 6 digits, never its full URL" | "React posts (…482913): Timed out"; "Alert feed (…654321): Not reachable". Approved in r1 (D-E5-11): the mask shows on every line, labelled or not, so two feeds with the same label stay distinguishable. This is the deck's one allowed use of parentheses in email. |
| C-SP-EMAIL-SUMMARY-COUNT | Plain-text summary count list | verified only | {n} new Stack posts | 22 | DS: "The plain-text summary line adds the count of new Stack posts"; "The plain-text count is the full number of new posts, not the 10 listed"; "Without a verification the plain-text line shows no Stack posts count" | n = 1: "1 new Stack post". Appended to the existing comma list, e.g. "3 skipped, 0 failed, 1 uncertain, 14 new Stack posts." Omitted when not verified. r1: used in the HTML preheader and in C-SP-EMAIL-TEXT-SUMMARY. |
| C-SP-EMAIL-TEXT-SUMMARY | Last line of the text/plain part | every summary | {skipped} skipped, {failed} failed, {uncertain} uncertain, {count}. | 80 | DS: "The plain-text summary line adds the count of new Stack posts"; "The plain-text count is the full number of new posts, not the 10 listed"; "Without a verification the plain-text line shows no Stack posts count"; DSN: "The first summary ever lists posts first seen in the past 24 hours" | New in r1 (D-E5-14, AC 8.5 "the plain-text summary line at the end"). Byte for byte the same string as the preheader. {count} is C-SP-EMAIL-SUMMARY-COUNT. Not verified: ", {count}" is left out, e.g. "3 skipped, 0 failed, 1 uncertain." Placed after "Open your dashboard: {url}", separated by a blank line, so it is the final line. Text part only; the HTML part keeps it in the hidden preheader and gets no visible copy. It adds a line to every summary's text part, an AC 8 addition under AC 9.3. |

### Launch copy

**Not in scope**

### Accessibility text

| Element | Accessible text | Notes |
|---|---|---|
| Sidebar `Newspaper` icon | `aria-hidden` | Text "Stack posts" names the item. |
| Search link buttons | C-SP-LINK-*-SR, e.g. "LinkedIn posts for React, TypeScript (opens in a new tab)" | `ExternalLink` icon `aria-hidden`. |
| Alerts disclosure | C-SP-ALERTQ-TOGGLE-SR with `aria-expanded` and `aria-controls` | `ChevronDown` `aria-hidden`. |
| Query blocks | `aria-label` "Posts query for {group label}" / "Articles query for {group label}" | |
| Copy buttons | C-SP-COPY-SR; label becomes "Copied" for 2 s | `Copy` / `Check` icons `aria-hidden`. |
| Page live region | C-SP-LIVE-COPIED (polite) | A refused copy writes nothing here; C-SP-COPY-ERR is `role="alert"`. |
| Verification badges | Text "Not verified" / "Verified" | `ShieldQuestionMark` / `ShieldCheck` `aria-hidden`. |
| Verification dialog fields | Names C-SP-VERIFY-DATE-LABEL and C-SP-VERIFY-BASIS-LABEL; basis described by C-SP-VERIFY-BASIS-HELP, C-SP-VERIFY-BASIS-COUNT and any error | |
| Feed row `li` | `aria-label` "{name}, feed ending {digits}" | Same digit spacing as Remove. |
| Masked URL | sr text "feed ending 6 5 4 3 2 1"; visible "…" `aria-hidden` | |
| Last-read line | Text C-SP-FEED-LASTREAD | `Clock` `aria-hidden`. |
| Failing badge | Text "Failing" | `CircleX` `aria-hidden`. |
| Change-URL helper | Text C-SP-FEEDS-CHANGE-HELP | `Info` `aria-hidden`. |
| Remove buttons | C-SP-FEED-REMOVE-SR | `Trash2` `aria-hidden`. |
| Feed URL input | Name "Feed URL"; described by C-SP-FEED-URL-HELP and any error | |
| Label input | Name "Label (optional)"; described by C-SP-FEED-LABEL-HELP and any error | |
| Add feed while pending | "Checking feed…" with `aria-busy` | |
| Pause note | Text C-SP-PAUSED | `CirclePause` `aria-hidden`. |
| Post title link | Title text, or C-SP-UNTITLED-*, plus C-SP-NEWTAB | `dir="auto"`. |
| Kind badge | "Post" / "Article" | `MessageSquare` / `FileText` `aria-hidden`. |
| Tech chips | Preceded by sr-only "Mentions:"; overflow chip read as "and {n} more" | |
| Date and source icons | `CalendarDays`, `Rss` `aria-hidden` | Text carries the meaning. |
| Pagination | `nav` "Posts pages"; disabled end has `aria-disabled` | `ChevronLeft` / `ChevronRight` `aria-hidden`. |
| Empty-state icons | `ListChecks`, `ShieldQuestionMark`, `Rss`, `Clock` `aria-hidden` | Decorative. |

### Conflicts

- BLOCKER[gherkin]: AF "A failed read marks the feed failing with reason and time" (and AF lines 147, 252, 277, 281, 456; DS "Failing feeds are listed with label and reason", DS line 271) quote reasons in lower case ("not reachable", "not a feed", "too large", "timed out"); the deck shows them in sentence case ("Not reachable", "Not a feed", "Too large", "Timed out") because each one leads a row line, an email line after a colon, and a field error sentence. Proposed: state in the Gherkin README that reason values in steps are the stored reason codes and UI and email text is compared case-insensitively, or quote the sentence-case phrases. The same applies to PL "An article row shows the kind "article"" against the badge "Article". Non-blocking for Frontend and Backend: build the deck text; QA compares case-insensitively until the Gherkin owner decides.
- BLOCKER[gherkin]: Gherkin README asks the Copywriter's round to replace meaning steps ("a success toast is shown", "the no-verification empty state", "a message that names the limit of 10", "the screen reader announces that the copy failed") with deck keys, as EPIC-0004 r3 did. That edit belongs to the Gherkin owner; the keys to cite are C-SP-VERIFY-SAVED, C-SP-FEED-ADDED, C-SP-REMOVE-DONE, C-SP-POSTS-EMPTY-*, C-SP-FEED-ERR-LIMIT, C-SP-COPY-ERR, C-SP-LINKS-DESC, C-SP-VERIFY-WHY, C-SP-EMAIL-NONE-NEW, C-SP-EMAIL-LINKS-EMPTY. Non-blocking.
- Note for Designer, not a blocker: C-SP-REMOVE-BODY runs 30 words against a 25-word budget because the slot intent requires four facts. The dialog body has room. If the Designer holds the budget, the fallback is "Eve stops reading {name} {mask} now. Its posts stay. To add it back, copy its RSS link from Google Alerts again." (22 words), which drops "until they age out" and "Eve can't show the URL again" (the second is already said by C-SP-FEEDS-CHANGE-HELP).
- Closed in r2 (design-spec r2 added the slots under these keys). Was: Note for Designer, not a blocker (r1): C-SP-EMAIL-TEXT-SUMMARY, C-SP-FEED-LABEL-ERR-CHARS and C-SP-VERIFY-BASIS-ERR-CHARS have no design-spec slot ID. Each sits in a place the design already defines (design-spec r1 "The plain-text summary line gains C-SP-EMAIL-SUMMARY-COUNT"; the label and basis field-error positions), so I keyed them in the slot pattern rather than raising a BLOCKER. Design review may rename the keys.
- Note for Designer, not a blocker: wireframe placeholders "Change stack", "No stack saved yet" and "New posts (14)" are replaced by "Change job criteria", "No frameworks or technologies saved" and "New Stack posts: {n}" (glossary and built email count style).

### TL;DR for downstream agents

The deck lives at `epics/active/EPIC-0005-stack-posts-watch/copy-deck.md`; slot keys are authoritative. Frontend puts the web strings in a `stackPostsCopy` object keyed by slot under the new page or feature `model/copy.ts`, reusing built strings where the deck says "built" (`jobSourceCopy.notVerified`, `verified`, `verifyDialog.*`, "(opens in a new tab)", "Saving…", "Cancel"). Backend puts the email strings in `renderDailySummary`, including the six reason phrases, which must be one shared map used by the page row, the registration field error and the email. Fixed strings must match byte for byte: "Stack posts", "Search links", "Alert feeds", "Posts", "This feed is already registered.", "Alert feed", "Removed feed", "Posted", "Found", "No listed technology in the snippet", "Unexpected response", "Redirected (not followed)". Truthfulness lines that must not be shortened away: C-SP-LINKS-DESC and C-SP-EMAIL-LINKS-INTRO (excluding hiring posts is a hint, some results will still be hiring posts or job ads) and C-SP-FEEDS-DESC (Eve never opens LinkedIn). API 4xx messages render verbatim with no wrapper; Eve 5xx, network failures and 4xx without a message use the `*-ERR-NET` lines; a Google 5xx at registration is "Unexpected response". No string ever shows a full feed URL. r1: nothing is PENDING. C-SP-UNTITLED-* are final, C-SP-EMAIL-FAIL-LINE always shows the mask, the count list also ends the text/plain part (C-SP-EMAIL-TEXT-SUMMARY), and `invalid_characters` maps to C-SP-FEED-LABEL-ERR-CHARS on `label` and C-SP-VERIFY-BASIS-ERR-CHARS on `verificationBasis`. There is no copy for internal read errors because the feed shows none. r2: a registration 503 `service_unavailable` shows C-SP-FEED-ERR-BUSY instead of C-SP-FEED-ERR-NET. QA compares reason phrases and the kind badge case-insensitively until the Gherkin owner settles the two non-blocking BLOCKER[gherkin] items.
