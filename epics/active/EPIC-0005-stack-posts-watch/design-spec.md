# EPIC-0005 Design Spec: Stack posts

Input: `prd.md` (EPIC-0005), `DESIGN.md`, EPIC-0004 `design-spec.r1.md` (format, Job criteria anchor), EPIC-0001 `design-spec.r4.md` (status vocabulary, email content rules). Grounded in the built web app: `AppShell`, `app-sidebar.tsx` nav groups, `Section` / `SectionNote` / `QuietEmpty` / `SectionStack`, `LoadErrorAlert`, the Job Sources page (`RemoteBoardsTable`, `MarkVerifiedDialog`), `ExternalButton`, `PostingList` row rhythm, `formatWatDate` / `formatWatDateTime`, and `renderDailySummary` in `apps/api/src/notification/email-content.ts`. The app shell, 1120px list column, sidebar, breakpoints and list-as-rows rule are approved; this spec composes inside them and changes no layout or breakpoint. No Gherkin existed when this spec was written; slots cite PRD AC numbers so the Gherkin writer and Copywriter can map scenarios to slots.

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
4. Validation on submit (client) and API 400 field errors (server) map to the field: date missing or not a real date `C-SP-VERIFY-DATE-ERR`; date after today WAT `C-SP-VERIFY-DATE-FUTURE`; basis blank after trim `C-SP-VERIFY-BASIS-ERR`; basis over 500 after trim `C-SP-VERIFY-BASIS-LONG`. Focus goes to the first invalid field. The textarea has no `maxLength` (a paste must reach the 500 check and its message, same reason as EPIC-0004's Match input).
5. Success: dialog closes, toast `C-SP-VERIFY-SAVED`, focus returns to the row button (now `C-SP-VERIFY-UPDATE`). The feed list and form (F4) appear.
6. Other failure: destructive `Alert` inside the dialog above the footer: 4xx API message verbatim (`C-SP-ERR-API`), or `C-SP-VERIFY-ERR-NET` for 5xx and network (EPIC-0004 r1 rule: a 5xx server message is never shown). Input stays. Focus moves to the alert.
7. No "remove verification" control (AC 3.4).

#### F4. Register an Alert feed (user story 4, AC 4.1 to 4.4)

1. Verified only. Below the verification row: subsection title `C-SP-FEEDS-TITLE` with counter `C-SP-FEEDS-COUNT`, the feed rows (F5), then the registration form.
2. Form: URL field `C-SP-FEED-URL-LABEL` (`type="url"`, `inputmode="url"`, `autocomplete="off"`, `spellcheck="false"`, placeholder `C-SP-FEED-URL-PLACEHOLDER`, helper `C-SP-FEED-URL-HELP`); label field `C-SP-FEED-LABEL-LABEL` + `C-SP-OPTIONAL`, helper `C-SP-FEED-LABEL-HELP`; filled button `C-SP-FEED-ADD` (the page's one primary in the verified state). No `maxLength` on either input (messages must be reachable).
3. Client validation on submit, then on every change once an error shows (EPIC-0004 rule). Trim, then check in order and show the first failure: list already holds 10 → `C-SP-FEED-ERR-LIMIT` (under URL); URL fails AC 4.2 → `C-SP-FEED-URL-ERR-FORMAT`; URL already registered → `C-SP-FEED-URL-ERR-DUP`; label over 60 → `C-SP-FEED-LABEL-ERR-LONG`. The form is never disabled at 10, so the limit message is reachable (AC 4.3).
4. Pass: POST with CSRF. Button shows spinner and `C-SP-FEED-CHECKING` (Eve fetches the feed once). Inputs read-only, form `aria-busy`.
5. Success: toast `C-SP-FEED-ADDED`. Form clears. The new row appears at the end of the list with its last read time. Posts refetches, so items from that fetch appear. Counter updates. Focus stays on the URL input.
6. Fetch refused (AC 4.4, 6.2): nothing stored, input kept, reason under the URL field with `aria-invalid`: `C-SP-FEED-ERR-UNREACHABLE`, `-NOTFEED`, `-TOOLARGE`, `-TIMEOUT`, `-UNEXPECTED`. Server-side format, duplicate and limit refusals map to the step 3 slots. Focus moves to the URL input.
7. Other 4xx (CSRF, `job_source_not_verified` or the Architect's equivalent): destructive `Alert` above Add with the message verbatim (`C-SP-ERR-API`). 5xx or network: `C-SP-FEED-ERR-NET`. Input kept; focus to the alert.
8. Global pause: registration still works (AC 6.6). The only pause UI is the section note (F5 step 4).

#### F5. Watch feed health and remove a feed (AC 4.5 to 4.8, 6.6, 7.4)

1. Each feed row: display name (label, or `C-SP-FEED-FALLBACK-NAME` "Alert feed {last6}"), masked URL in mono `C-SP-FEED-MASKED`, status.
2. Status:
   - **Reading**: plain line, muted `Check` icon, `C-SP-FEED-LASTREAD`. No badge: it is the common, healthy case, and a badge on every row would hide the failing ones.
   - **Failing**: destructive badge `C-SP-FEED-FAILING` (`CircleX`), then `C-SP-FEED-FAIL-REASON` with the reason phrase from `C-SP-FAIL-*` (keyed by stored reason code) and time, then `C-SP-FEED-LASTREAD` when a good read exists.
   - **Never read** cannot occur: registration requires one good fetch.
3. Remove: ghost button `C-SP-FEED-REMOVE`, accessible name `C-SP-FEED-REMOVE-SR`. Opens the built `ConfirmDialog`: title `C-SP-REMOVE-TITLE`, body `C-SP-REMOVE-BODY`, destructive confirm `C-SP-REMOVE-CONFIRM`, `C-SP-CANCEL`. Success: toast `C-SP-REMOVE-DONE`, row leaves, counter updates; focus to the next row's Remove, else the previous row's, else the URL input. Its posts now show `C-SP-SOURCE-REMOVED`. Failure: `Alert` in the dialog (`C-SP-ERR-API` / `C-SP-REMOVE-ERR-NET`); dialog stays open.
4. Global pause on: `SectionNote` under the section header, `CirclePause`, `C-SP-PAUSED`. No action: the global automation banner owns Resume. A cost-ceiling pause shows nothing here (AC 6.5).
5. Full feed URLs never render after registration (AC 7.4): not in rows, toasts, errors or dialogs. The registration input clears on success.

#### F6. Read Stack posts (user story 5, AC 7.1 to 7.3, 5.6, 5.7)

1. Posts lists 50 per page, newest first.
2. Row: title as external link, kind badge (`C-SP-KIND-POST` / `C-SP-KIND-ARTICLE`), snippet, meta line: date (`C-SP-POSTED` or `C-SP-FOUND`), matched technology chips or `C-SP-NO-TECH`, source (`C-SP-SOURCE` or `C-SP-SOURCE-REMOVED`).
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
  5. Verified: `C-SP-FEEDS-TITLE` (h3) with `C-SP-FEEDS-COUNT` right-aligned; feed rows or `C-SP-FEEDS-NONE`; registration form with its alert slot and `C-SP-FEED-ADD`.
- **Disclosure**: Google Alerts setup lives in Search links; `C-SP-FEED-URL-HELP` points there.
- **Feed row**: line 1 name (14px medium, wraps) + masked URL (mono 12.5px muted); line 2 status; line 3 failure detail when failing. Remove top-aligned at row end. Max 3 lines.
- **Wireframe, 375px (verified, one healthy feed, one failing)**:

```
┌───────────────────────────────────────┐
│ Alert feeds                           │ C-SP-FEEDS-SEC-TITLE
│ Eve reads your Google Alerts feeds    │ C-SP-FEEDS-DESC
│ every 6 hours.                        │
│ ┌ (⏸) Scheduled reads are paused… ──┐ │ C-SP-PAUSED (only when paused)
│ └───────────────────────────────────┘ │
│ Google Alerts feeds                   │ C-SP-VERIFY-SOURCE
│ (🛡✓ Verified)                         │ C-SP-VERIFY-DONE
│ Verified 21 Oct 2026: Reviewed Google │ C-SP-VERIFY-RECORD
│ Alerts help on RSS delivery…          │
│ [ Update verification ]               │ C-SP-VERIFY-UPDATE (outline)
│ ───────────────────────────────────── │
│ Your feeds                    2 of 10 │ C-SP-FEEDS-TITLE, C-SP-FEEDS-COUNT
│ ───────────────────────────────────── │
│ React and TypeScript         [Remove] │ name, C-SP-FEED-REMOVE
│ …/482913                              │ C-SP-FEED-MASKED
│ ✓ Last read 21 Oct 2026, 20:00 WAT    │ C-SP-FEED-LASTREAD
│ ───────────────────────────────────── │
│ Alert feed 771204            [Remove] │ C-SP-FEED-FALLBACK-NAME
│ …/771204                              │
│ (⊗ Failing) Not a feed · 21 Oct 2026, │ C-SP-FEED-FAILING, C-SP-FEED-FAIL-REASON
│ 14:00 WAT                             │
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
│ Eve reads your Google Alerts feeds…   │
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
Eve reads your Google Alerts feeds every 6 hours.

Google Alerts feeds  (🛡✓ Verified)  Verified 21 Oct 2026: Reviewed Google Alerts help…   [ Update verification ]
───────────────────────────────────────────────────────────────────────────────────────────────────
Your feeds                                                                                   2 of 10
───────────────────────────────────────────────────────────────────────────────────────────────────
React and TypeScript   …/482913    ✓ Last read 21 Oct 2026, 20:00 WAT                       [Remove]
Alert feed 771204      …/771204    (⊗ Failing) Not a feed · 21 Oct 2026, 14:00 WAT          [Remove]
                                   Last read 20 Oct 2026, 20:00 WAT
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
     b. Snippet (13px muted, clamp 2 lines, `max-w-[80ch]`).
     c. Meta (12.5px muted, wraps, separated by " · "): date (`C-SP-POSTED` / `C-SP-FOUND`, tabular figures); sr-only `C-SP-TECH-SR` + up to 4 `Badge variant="secondary"` chips then `C-SP-TECH-MORE`, or `C-SP-NO-TECH`; `C-SP-SOURCE` / `C-SP-SOURCE-REMOVED`.
  3. Pagination bar (more than one page).
  4. Or an empty state (F6 step 4). Icons: not verified `ShieldQuestionMark`, no feeds `Rss`, waiting `Clock`.
- **Row line exception (budget is 3 lines; rows here reach 5 at 375px)**: title 2 + snippet 2 + meta 1. Reason: this is a reading list; the snippet is the only evidence the Candidate uses to decide what to open, and LinkedIn snippets lead with hook text, so one line says almost nothing. Clamps cap each row; the full text stays in the DOM.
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
│ Posted 21 Oct 2026 · (React)          │ C-SP-POSTED, chips
│ (Tailwind CSS) · from React and TS    │ C-SP-SOURCE
│ ───────────────────────────────────── │
│ NestJS modules at scale ↗ (▤ Article) │ C-SP-KIND-ARTICLE
│ Lessons from splitting a monolith…    │
│ Found 20 Oct 2026 · No listed         │ C-SP-FOUND, C-SP-NO-TECH
│ technology in the snippet · Removed   │ C-SP-SOURCE-REMOVED
│ feed                                  │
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
Posted 21 Oct 2026 · (React) (Tailwind CSS) · from React and TypeScript
──────────────────────────────────────────────────────────────────────────────────
Page 2 of 5                                                 [‹ Previous] [Next ›]
```

Empty state example (feeds registered, no posts yet):

```
┌───────────────────────────────────────┐
│ (🕓)                                  │
│ No posts yet                          │ C-SP-POSTS-EMPTY-WAITING-TITLE
│ Eve reads your feeds every 6 hours    │ C-SP-POSTS-EMPTY-WAITING-BODY
│ and keeps LinkedIn posts and articles.│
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
… up to 10 posts, newest first
4 more on your Stack posts page                    link → {base}/stack-posts  C-SP-EMAIL-MORE

Alert feeds that failed                            p        C-SP-EMAIL-FAIL-TITLE
React and TypeScript: Not a feed                   lines    C-SP-EMAIL-FAIL-LINE
Alert feed 771204: Timed out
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

- Titles, labels and reasons go through `untrusted()` and the caps (AC 8.4). Snippets are not in email. Feed URLs never appear (AC 7.4).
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
| `VerifyAlertSourceDialog` | Record/update | `Dialog`, `DialogHeader` (title only, divider), date `Input`, `Textarea`, counter, `FieldError`, `Alert`, footer | `MarkVerifiedDialog` layout; basis 500 (not 2,000); future-date rule; pre-fill on update |
| Feed row | Status, remove | name, masked URL, status line or `Badge destructive` + reason, ghost Remove | `li aria-label={name}` |
| Registration form | Add feed | `FieldLabel`, `Input` ×2, `FieldDescription`, `FieldError`, `Alert`, filled `Button` + `ButtonSpinner` | Never disabled at 10 |
| `ConfirmDialog` (built) | Remove feed | title, body, destructive confirm, Cancel | — |
| `PostsSection` | Part 2 output | `Section`, `ol`, `Badge outline`, `Badge secondary`, pagination, `QuietEmpty` ×3 | `id="posts"` |
| Pagination bar | Paging | outline `ButtonLink`s to `?page=n`, `aria-disabled` at ends, status text | Links, so Back and middle-click work |
| `StackPostsSkeleton` (`page-skeletons`) | Loading | `SkeletonSection` ×3: 2 group rows; verification row + 1 feed row + form; 5 post rows | Heights match loaded rows |
| Section load error | Query failure | built `LoadErrorAlert` inside that section | Each section retries its own query |
| Toasts | Write success | built `toast` | Verification saved, feed added, feed removed only |
| Email section | Daily summary | heading, p, link, lines + new label-and-inline-links block | `renderDailySummary` |

No new `shared/ui` components. Icons (Lucide): `Newspaper`, `ExternalLink`, `ChevronDown`, `Copy`, `Check`, `ShieldQuestionMark`, `ShieldCheck`, `CircleX`, `CircleAlert`, `CirclePause`, `MessageSquare`, `FileText`, `ListChecks`, `Rss`, `Clock`, `ChevronLeft`, `ChevronRight`.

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
| Verification saving | button spinner, inputs read-only | neutral | outline | spinner | C-SP-SAVING | wait |
| Verification saved | toast; row shows record | success | plain | toast | C-SP-VERIFY-SAVED | — |
| Verification other 4xx | alert in dialog | destructive | strong | `CircleAlert` | C-SP-ERR-API | act, resubmit |
| Verification 5xx/network | alert in dialog | destructive | strong | `CircleAlert` | C-SP-VERIFY-ERR-NET | resubmit |
| Feed limit reached (11th) | inline under URL | destructive | strong | `CircleAlert` | C-SP-FEED-ERR-LIMIT | remove one |
| Feed URL wrong format | inline under URL, focus | destructive | strong | `CircleAlert` | C-SP-FEED-URL-ERR-FORMAT | paste RSS URL |
| Feed already registered | inline under URL | destructive | strong | `CircleAlert` | C-SP-FEED-URL-ERR-DUP | — |
| Label over 60 | inline under label | destructive | strong | `CircleAlert` | C-SP-FEED-LABEL-ERR-LONG | shorten |
| Registration fetch running | button spinner + label, form read-only | neutral | outline | spinner | C-SP-FEED-CHECKING | wait |
| Fetch: unreachable / not a feed / too large / timed out / unexpected response | inline under URL, focus | destructive | strong | `CircleAlert` | C-SP-FEED-ERR-UNREACHABLE / -NOTFEED / -TOOLARGE / -TIMEOUT / -UNEXPECTED | check the alert's RSS link, retry |
| Register refused: not verified | form alert | destructive | strong | `CircleAlert` | C-SP-ERR-API | record verification |
| Register other 4xx (CSRF) | form alert | destructive | strong | `CircleAlert` | C-SP-ERR-API | act, retry |
| Register 5xx/network | form alert | destructive | strong | `CircleAlert` | C-SP-FEED-ERR-NET | retry |
| Feed added | toast; row appears; Posts refetch | success | plain | toast | C-SP-FEED-ADDED | — |
| Feed reading normally | status line | neutral | plain | `Check` muted | C-SP-FEED-LASTREAD | — |
| Feed error (last read failed) | status label + reason line | destructive | strong | `CircleX` | C-SP-FEED-FAILING, C-SP-FEED-FAIL-REASON, C-SP-FAIL-* | check the alert in Google; clears on next good read |
| Paused (global) | note in Alert feeds | neutral | outline | `CirclePause` | C-SP-PAUSED | Resume in the existing banner |
| Remove requested | confirmation dialog | destructive | strong | — | C-SP-REMOVE-TITLE/-BODY/-CONFIRM | Cancel |
| Feed removed | toast; row leaves | success | plain | toast | C-SP-REMOVE-DONE | — |
| Remove failed | alert in dialog | destructive | strong | `CircleAlert` | C-SP-ERR-API / C-SP-REMOVE-ERR-NET | retry |
| Post from removed feed | meta text | neutral | plain | — | C-SP-SOURCE-REMOVED | — |
| Post with no matched technology | meta text | neutral | plain | — | C-SP-NO-TECH | — |
| List empty: not verified | empty state | neutral | plain | `ShieldQuestionMark` | C-SP-POSTS-EMPTY-UNVERIFIED-* | go to verification |
| List empty: no feeds | empty state | neutral | plain | `Rss` | C-SP-POSTS-EMPTY-NOFEEDS-* | add a feed |
| List empty: waiting | empty state | neutral | plain | `Clock` | C-SP-POSTS-EMPTY-WAITING-* | — |
| Page change | old rows stay `aria-busy`, then replace; focus to Posts heading | neutral | — | — | C-SP-PAGE-STATUS | — |
| Page load fails | alert in Posts | destructive | strong | `CircleAlert` | existing C-ERR-1 | Try again |
| 401 | redirect to sign-in | — | — | — | existing C-AUTH-2 | sign in |

Error routing (EPIC-0004 r1, every write here): 400 with a field error → that field; other 4xx with `error.message` → verbatim (`C-SP-ERR-API`); 4xx without a message, any 5xx, any network failure → the write's `*-ERR-NET` slot. A 5xx server message is never shown. Registration fetch failures need a machine-readable reason code in the 400 body so each maps to its own slot (BLOCKER below).

### Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Not verified | outline | neutral | `ShieldQuestionMark` | Optional setup step; part 1 works without it. Matches Job Sources |
| Verified | plain | success | `ShieldCheck` | Settled; matches Job Sources |
| Feed reading normally | plain | neutral | `Check` | Healthy default; no badge so failing rows stand out |
| Feed failing | strong | destructive | `CircleX` | The only state asking the Candidate to check something (their Google alert) |
| Reads paused | outline | neutral | `CirclePause` | Temporary, the Candidate's own pause; the banner owns Resume |
| Post / Article | plain | neutral outline badge | `MessageSquare` / `FileText` | Classification, not status |
| Matched technology | plain | neutral secondary chip | — | Description; success tone would imply judgement |
| Removed feed | plain | muted text | — | History fact |

### Copy slots

Budgets in words unless stated. "Fixed" = the PRD sets the text; keep it. `{}` are variables.

| ID | Screen/Component | Situation | Condition | Intent | Budget | PRD AC |
|---|---|---|---|---|---|---|
| C-SP-NAV | Sidebar | always | — | Fixed: "Stack posts" | fixed | 1.1 |
| C-SP-PAGE-TITLE | Page + document title | always | — | Fixed: "Stack posts" | fixed | 1.1 |
| C-SP-LINKS-TITLE | Section heading | always | — | Fixed: "Search links" | fixed | 1.1 |
| C-SP-LINKS-DESC | Section description | criteria present | — | Past-week, newest-first searches from job criteria; excluding hiring is a hint, some results will be job ads | 25 | 2.7, 2.8 |
| C-SP-LINKS-EDIT | Section action | criteria present | — | Go to Job criteria in Settings | 3 | 2.8 |
| C-SP-GROUP-N | Meta label | ≥ 2 groups | {i}, {n} | "Group {i} of {n}" | 4 | 2.2 |
| C-SP-GROUP-LABEL | Group label | per group | {terms} | Terms joined by ", " in saved order; nothing added | — | 2.2 |
| C-SP-LINK-LI | Link button | per group | — | LinkedIn post search | 2 | 2.4 |
| C-SP-LINK-G-POSTS | Link button | per group | — | Google search of LinkedIn posts | 2 | 2.5 |
| C-SP-LINK-G-ARTICLES | Link button | per group | — | Google search of LinkedIn articles | 2 | 2.5 |
| C-SP-LINK-LI-SR, C-SP-LINK-G-POSTS-SR, C-SP-LINK-G-ARTICLES-SR | Accessible names | per link | {group label} | Link kind + group + opens in a new tab | 12 | 1.3, 1.4 |
| C-SP-NEWTAB | sr-only suffix | every external link | — | Reuse built "(opens in a new tab)" | 5 | 1.4 |
| C-SP-ALERTQ-TOGGLE | Disclosure | per group | — | Google Alerts queries | 3 | 2.6 |
| C-SP-ALERTQ-TOGGLE-SR | Accessible name | per group | {group label} | Adds the group so toggles differ | 8 | 1.3 |
| C-SP-ALERTQ-HOWTO | Disclosure body | expanded | — | Create an alert with a query, set "Deliver to" to "RSS feed", paste the feed URL under Alert feeds. Keep Google's two UI terms exactly | 25 | 2.6 |
| C-SP-ALERTQ-OPEN | External link | expanded | — | Open Google Alerts | 3 | 2.6 |
| C-SP-ALERTQ-POSTS-LABEL | Block label | expanded | — | Posts query | 2 | 2.6 |
| C-SP-ALERTQ-ARTICLES-LABEL | Block label | expanded | — | Articles query | 2 | 2.6 |
| C-SP-COPY | Button | idle | — | Copy | 1 | 2.6 |
| C-SP-COPY-SR | Accessible name | per button | {kind}, {group label} | Copy {kind} query for {group} | 10 | 1.3 |
| C-SP-COPIED | Button | 2 s after copy | — | Copied | 1 | 1.3 |
| C-SP-LIVE-COPIED | Live region | after copy | {kind} | Query copied to clipboard | 6 | 1.3 |
| C-SP-COPY-ERR | Under block | clipboard refused | — | Couldn't copy; text is selected; use Ctrl or Cmd+C | 12 | — |
| C-SP-LINKS-EMPTY-TITLE | Empty state | both lists empty | — | No stack saved, so no links | 8 | 2.9 |
| C-SP-LINKS-EMPTY-BODY | Empty state | same | — | Links come from Frameworks and Technologies in Job criteria | 15 | 2.9 |
| C-SP-LINKS-EMPTY-ACTION | Empty state link | same | — | Add job criteria | 3 | 2.9 |
| C-SP-FEEDS-SEC-TITLE | Section heading | always | — | Fixed: "Alert feeds" | fixed | 1.1 |
| C-SP-FEEDS-DESC | Description | always | — | Eve reads registered Google Alerts feeds every 6 hours and never visits LinkedIn | 20 | 4.5, 6.4 |
| C-SP-PAUSED | Note | global pause | — | Scheduled reads paused; adding a feed still works; reads resume at the next 6-hour run after you resume | 22 | 6.6 |
| C-SP-VERIFY-SOURCE | Row name | always | — | Google Alerts feeds | 3 | 3.1 |
| C-SP-VERIFY-NONE | Badge | unverified | — | Reuse "Not verified" | 2 | 3.3 |
| C-SP-VERIFY-WHY | Row text | unverified | — | Record that reading these feeds is permitted before Eve reads any; search links work without it | 22 | 3.3 |
| C-SP-VERIFY-ACTION | Filled button | unverified | — | Record verification | 2 | 3.1 |
| C-SP-VERIFY-DONE | Badge | verified | — | Reuse "Verified" | 1 | 3.4 |
| C-SP-VERIFY-RECORD | Row text | verified | {date}, {basis} | Reuse C-SRC-2 form "Verified {date}: {basis}" | — | 3.4 |
| C-SP-VERIFY-UPDATE | Outline button | verified | — | Update verification | 2 | 3.4 |
| C-SP-VERIFY-DIALOG-TITLE | Dialog title | open | — | Verify Google Alerts feeds | 6 | 3.1 |
| C-SP-VERIFY-DATE-LABEL | Label | dialog | — | Reuse "Verification date" + "(Required)" | 3 | 3.1 |
| C-SP-VERIFY-BASIS-LABEL | Label | dialog | — | Reuse "Basis for permitted use" + "(Required)" | 5 | 3.1 |
| C-SP-VERIFY-BASIS-HELP | Helper | dialog | — | What a basis is, e.g. which terms you reviewed | 15 | 3.1 |
| C-SP-VERIFY-BASIS-COUNT | Counter | dialog | {n} | "{n} of 500" | 3 | 3.1 |
| C-SP-VERIFY-DATE-ERR | Field error | missing/unreal | — | Reuse C-VAL-SRC-1 "Enter the verification date." | 6 | 3.2 |
| C-SP-VERIFY-DATE-FUTURE | Field error | after today WAT | — | The date can't be after today | 8 | 3.2 |
| C-SP-VERIFY-BASIS-ERR | Field error | blank | — | Reuse "Enter the basis for permitted use." | 7 | 3.1 |
| C-SP-VERIFY-BASIS-LONG | Field error | > 500 | — | Keep it to 500 characters | 8 | 3.1 |
| C-SP-VERIFY-SUBMIT | Submit | idle | — | Save verification | 2 | 3.1 |
| C-SP-SAVING | Submit | pending | — | Reuse "Saving…" | 1 | — |
| C-SP-CANCEL | Dialog cancel | always | — | Reuse "Cancel" | 1 | — |
| C-SP-VERIFY-SAVED | Toast | success | — | Verification saved | 4 | 1.2 |
| C-SP-VERIFY-ERR-NET | Dialog alert | 5xx/network | — | C-ERR-2 form: couldn't save, nothing changed, try again | 10 | 1.2 |
| C-SP-ERR-API | Alerts | 4xx with message | — | API message verbatim, no wrapper | — | 1.2 |
| C-SP-FEEDS-TITLE | Subsection h3 | verified | — | Your feeds | 3 | 4.1 |
| C-SP-FEEDS-COUNT | Counter | verified | {n} | "{n} of 10" | 3 | 4.1 |
| C-SP-FEEDS-NONE | Line | verified, 0 feeds | — | None added yet | 4 | 7.3 |
| C-SP-FEED-URL-LABEL | Label | form | — | Feed URL | 2 | 4.2 |
| C-SP-FEED-URL-PLACEHOLDER | Placeholder | empty | — | URL shape `https://www.google.com/alerts/feeds/…`; never replaces the label | — | 4.2 |
| C-SP-FEED-URL-HELP | Helper | form | — | The RSS link from a Google alert; queries are in Search links | 15 | 2.6, 4.2 |
| C-SP-FEED-LABEL-LABEL | Label | form | — | Label | 1 | 4.1 |
| C-SP-OPTIONAL | Marker | label field | — | "(optional)" | 1 | 4.1 |
| C-SP-FEED-LABEL-HELP | Helper | form | — | Shown in the list and email; up to 60 characters | 12 | 4.1 |
| C-SP-FEED-ADD | Filled button | idle | — | Add feed | 2 | 4.1 |
| C-SP-FEED-CHECKING | Button | pending | — | Checking feed… | 3 | 4.4 |
| C-SP-FEED-URL-ERR-FORMAT | Field error | pattern fails | — | Not a Google Alerts feed URL; name the expected start | 15 | 4.2 |
| C-SP-FEED-URL-ERR-DUP | Field error | duplicate | — | Fixed: "This feed is already registered." | fixed | 4.3 |
| C-SP-FEED-ERR-LIMIT | Field error | 11th feed | — | Names the limit of 10; remove one to add another | 14 | 4.3 |
| C-SP-FEED-LABEL-ERR-LONG | Field error | > 60 | — | Keep it to 60 characters | 8 | 4.1 |
| C-SP-FEED-ERR-UNREACHABLE | Field error | not reachable | — | Couldn't reach the feed; nothing saved | 12 | 4.4 |
| C-SP-FEED-ERR-NOTFEED | Field error | not a feed | — | The URL didn't return a feed; check it's the RSS link | 14 | 4.4 |
| C-SP-FEED-ERR-TOOLARGE | Field error | too large | — | The feed is too large to read | 10 | 4.4 |
| C-SP-FEED-ERR-TIMEOUT | Field error | timed out | — | The feed took too long to answer; try again | 10 | 4.4 |
| C-SP-FEED-ERR-UNEXPECTED | Field error | redirect / non-200 | — | Google sent an unexpected response; check the URL | 12 | 6.2 |
| C-SP-FEED-ERR-NET | Form alert | 5xx/network | — | Couldn't add the feed; nothing saved; try again | 10 | 1.2 |
| C-SP-FEED-ADDED | Toast | success | — | Feed added | 3 | 1.2 |
| C-SP-FEED-FALLBACK-NAME | Row name | no label | {last6} | Fixed: "Alert feed {last6}" | fixed | 4.1 |
| C-SP-FEED-MASKED | Row meta | always | {last6} | "…/{last6}"; sr text "feed ending {last6}" | 4 | 7.4 |
| C-SP-FEED-LASTREAD | Row status | ≥ 1 good read | {datetime} | "Last read {date, time WAT}" | 6 | 4.6 |
| C-SP-FEED-FAILING | Badge | last read failed | — | Failing | 1 | 4.6 |
| C-SP-FEED-FAIL-REASON | Row line | failing | {reason}, {datetime} | Reason and time | 10 | 4.6 |
| C-SP-FAIL-UNREACHABLE, -NOTFEED, -TOOLARGE, -TIMEOUT, -UNEXPECTED | Reason phrases (page + email) | per code | — | Noun phrases: not reachable, not a feed, too large, timed out, unexpected response | 3 each | 4.4, 6.2 |
| C-SP-FEED-REMOVE | Ghost button | per row | — | Remove | 1 | 4.8 |
| C-SP-FEED-REMOVE-SR | Accessible name | per row | {name} | "Remove {name}" | 4 | 1.3 |
| C-SP-REMOVE-TITLE | Confirm title | open | — | Remove this feed? | 6 | 4.8 |
| C-SP-REMOVE-BODY | Confirm body | open | — | Eve stops reading it now; its posts stay until they age out; re-adding needs the URL from Google Alerts | 25 | 4.8 |
| C-SP-REMOVE-CONFIRM | Confirm button | open | — | Remove feed | 2 | 4.8 |
| C-SP-REMOVE-DONE | Toast | success | — | Feed removed | 3 | 1.2 |
| C-SP-REMOVE-ERR-NET | Dialog alert | 5xx/network | — | Couldn't remove; Eve still reads it; try again | 12 | 1.2 |
| C-SP-POSTS-TITLE | Section heading | always | — | Fixed: "Posts" | fixed | 1.1 |
| C-SP-POSTS-DESC | Description | ≥ 1 post | — | LinkedIn posts and articles from your feeds, newest first | 15 | 7.1 |
| C-SP-KIND-POST | Badge | post | — | Post | 1 | 7.2 |
| C-SP-KIND-ARTICLE | Badge | article | — | Article | 1 | 7.2 |
| C-SP-POSTED | Meta | date known | {date} | "Posted {date}" | 3 | 5.7 |
| C-SP-FOUND | Meta | no feed date | {date} | Fixed verb: "Found {date}" | 3 | 5.7 |
| C-SP-TECH-SR | sr-only prefix | chips shown | — | "Mentions:" | 1 | 7.2 |
| C-SP-TECH-MORE | Chip | > 4 matched | {n} | "+{n}"; sr "and {n} more" | 3 | — |
| C-SP-NO-TECH | Meta | no match | — | PRD wording "No listed technology in the snippet" | 7 | 5.6 |
| C-SP-SOURCE | Meta | feed exists | {name} | "from {name}" | 3 | 7.2 |
| C-SP-SOURCE-REMOVED | Meta | feed removed | — | Fixed: "Removed feed" | fixed | 4.8 |
| C-SP-PAGE-PREV | Pagination | > 1 page | — | Previous | 1 | 7.1 |
| C-SP-PAGE-NEXT | Pagination | > 1 page | — | Next | 1 | 7.1 |
| C-SP-PAGE-STATUS | Pagination | > 1 page | {page}, {pages} | "Page {page} of {pages}" ("Page {page}" if no total) | 5 | 7.1 |
| C-SP-POSTS-EMPTY-UNVERIFIED-TITLE | Empty | unverified | — | Posts start after verification | 8 | 7.3 |
| C-SP-POSTS-EMPTY-UNVERIFIED-BODY | Empty | same | — | Record permitted use under Alert feeds, then add a feed | 15 | 7.3 |
| C-SP-POSTS-EMPTY-UNVERIFIED-ACTION | Empty link | same | — | Go to Alert feeds | 4 | 7.3 |
| C-SP-POSTS-EMPTY-NOFEEDS-TITLE | Empty | verified, 0 feeds | — | No feeds yet | 6 | 7.3 |
| C-SP-POSTS-EMPTY-NOFEEDS-BODY | Empty | same | — | Create an alert from a query in Search links, then add its feed URL | 18 | 7.3, 2.6 |
| C-SP-POSTS-EMPTY-WAITING-TITLE | Empty | feeds, 0 posts | — | No posts yet | 4 | 7.3 |
| C-SP-POSTS-EMPTY-WAITING-BODY | Empty | same | — | Eve reads feeds every 6 hours and keeps only LinkedIn posts and articles | 16 | 7.3, 5.2 |
| C-SP-EMAIL-HEADING | Email heading | summary sent | — | Fixed: "Stack posts" | fixed | 8.1 |
| C-SP-EMAIL-LINKS-INTRO | Email p | criteria present | — | Same meaning as C-SP-LINKS-DESC | 15 | 8.2, 2.7 |
| C-SP-EMAIL-LINK-LI, -G-POSTS, -G-ARTICLES | Email links | per group | — | Same words as the page buttons | 2 each | 8.2 |
| C-SP-EMAIL-LINKS-EMPTY | Email p | criteria empty | — | Same meaning as C-SP-LINKS-EMPTY-BODY | 15 | 8.3 |
| C-SP-EMAIL-LINKS-EMPTY-LINK | Email link | criteria empty | — | Add job criteria | 3 | 8.3 |
| C-SP-EMAIL-NEW-TITLE | Email p | ≥ 1 new | {n} | "New posts ({n})" | 3 | 8.2 |
| C-SP-EMAIL-POST-META | Email line | per post | {date}, {techs} | "Posted {date} · {techs}"; date only when no match; Found form when no date | — | 8.2 |
| C-SP-EMAIL-MORE | Email link | > 10 new | {n} | "{n} more on your Stack posts page" | 8 | 8.2 |
| C-SP-EMAIL-NONE-NEW | Email p | verified, 0 new | — | No new Stack posts since the last summary | 8 | 8.3 |
| C-SP-EMAIL-FAIL-TITLE | Email p | ≥ 1 failing | — | Alert feeds that failed | 5 | 8.2 |
| C-SP-EMAIL-FAIL-LINE | Email line | per failing feed | {name}, {reason} | "{name}: {reason}" with C-SP-FAIL-* | — | 8.2 |
| C-SP-EMAIL-SUMMARY-COUNT | Summary line | always | {n} | "{n} new Stack posts", in the existing count list | 4 | 8.5 |

### Interaction patterns

- **Loading.** Each section has its own query and skeleton, so a slow Posts query never hides the links. Page change uses placeholder data with `aria-busy`, no skeleton flash.
- **Empty.** First run: Search links empty (if no criteria), Alert feeds unverified, Posts "not verified" state. Each names one next step. There are no filters, so no zero-results state.
- **Disclosure.** `Collapsible` per group; not persisted; independent.
- **Copy.** Label and icon swap, polite announcement. No toast, no tooltip.
- **Motion.** Disclosure height + opacity 180ms `cubic-bezier(0.25,1,0.5,1)`, chevron rotates with it. New feed row fades in 150ms; removed row fades out 120ms, siblings reflow without animation. Copy icon crossfade 120ms. Toasts and button press: built. All off under reduced motion.
- **Real-time.** None. Status and posts refresh on load or window focus (query defaults). Adding or removing a feed invalidates Alert feeds and Posts.
- **Destructive confirmation.** Remove feed only: the URL is private and may not be at hand to re-add. Updating verification needs none.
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
| Feed name | 60 chars, unbroken | no label → fallback name | 10 feeds | — | Wraps; Remove stays top-right, 40–44px on coarse pointers |
| Failure reason | longest phrase + datetime | — | — | unknown code → C-SP-FAIL-UNEXPECTED | Wraps under the badge |
| Verification basis | 500 chars, unbroken URL | — | — | — | `max-w-[72ch]`, `[overflow-wrap:anywhere]` |
| Post title | 300 chars, caps, emoji, RTL/CJK | empty → canonical URL path as link text | — | — | Clamp 2, `dir="auto"`, wraps anywhere |
| Snippet | 1,000 chars | empty → line omitted | — | — | Clamp 2, `dir="auto"` |
| Tech chips | 40-char name | none → C-SP-NO-TECH | 40 matched | — | 4 chips then "+{n}"; full list in sr text |
| Posts list | — | three empty states | 2,000 posts = 40 pages | — | 50 per page |
| `?page=` | `999`, `abc`, `-1` | — | — | — | Last page / page 1 / page 1 |

### Accessibility requirements

- **Landmarks.** Three `section` regions labelled by their h2. Alert feeds and Posts headings are focus targets (`tabIndex=-1`).
- **Tab order.** Search links: Change stack → per group: LinkedIn, Google posts, Google articles, Alerts toggle → (expanded) Open Google Alerts, Copy posts, Copy articles. Alert feeds: Record/Update verification → each Remove → URL → Label → Add feed. Posts: each title link → Previous → Next.
- **External links.** Every linkedin.com and google.com link (link buttons, Open Google Alerts, post titles; and in email) has `target="_blank" rel="noopener noreferrer"`, a visible `ExternalLink` icon (`aria-hidden`) and sr-only `C-SP-NEWTAB`. Internal links have neither.
- **Names.** Link buttons, Copy buttons and toggles include their group; Remove includes the feed name. Disclosure uses `aria-expanded` and `aria-controls`. Query blocks have `aria-label` = block label + group.
- **Copy announcements.** One visually hidden `role="status" aria-live="polite"` region for the page. Copy writes `C-SP-LIVE-COPIED`, clears after 2 s. Errors use `FieldError`/`role="alert"`.
- **Forms.** Labels with `for`; helpers, counters and errors linked by `aria-describedby`; `aria-invalid` on invalid fields; errors announced (`role="alert"`). Focus: first invalid field after client or server field errors; the alert (`tabIndex=-1`) after non-field failures; URL input after success.
- **Dialogs.** Verification dialog and `ConfirmDialog` trap focus; initial focus on the date field (verification) or Cancel (remove); Escape closes; focus returns to the opener, or per F5 step 3 after removal. Title only in the header, divider below.
- **Pending.** Submit buttons `aria-busy`; read-only inputs during requests.
- **Status.** Badges carry text; icons `aria-hidden`. Masked URL has sr text "feed ending {last6}". Dates as text with WAT.
- **Posts.** `ol` with each `li` labelled by its title; tech chips preceded by sr-only "Mentions:". Pagination in a `nav aria-label` = "Posts pages"; current status text is plain; disabled ends use `aria-disabled` and are not removed.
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
| Posts rows | Clamp 2 + 2, meta wraps | Same | Meta on one line; snippet `max-w-[80ch]` |
| Pagination | Status above, buttons spread | Status left, buttons right | Same |
| Dialogs | Built `Dialog` mobile behaviour, unchanged; footer buttons stack | Centred `sm:max-w-lg` (as `MarkVerifiedDialog`) | Same |
| Email | One column, 600px max; group links wrap | — | — |

### Open design questions

1. **Sidebar placement.** Spec puts Stack posts in the Work group after Documents. Setup is for configuration, and placing it near Job Sources would invite the confusion AC 9.2 forbids. Product owner may prefer a new "Reading" group; no layout change either way.
2. **Row line budget.** Post rows run to 5 lines at 375px (reason in B3). Product owner confirms the exception.
3. **Email block kind.** Group links in one line need a new label-plus-inline-links block in `email-content.ts` (text form stays one `label: url` per line).
4. **Pagination total.** `C-SP-PAGE-STATUS` prefers "Page {page} of {pages}"; it needs a total count from the API, or it falls back to "Page {page}".

### Blockers

- BLOCKER[architect]: The registration endpoint must return each AC 4.4/6.2 refusal (not reachable, not a feed, too large, timed out, unexpected response) as a 400 with a machine-readable reason code mapped to the URL field, and scheduled-read failures must store the same code set. Without it the UI cannot show the per-reason slots or the email reason phrases. Also name the not-verified refusal code (AC 3.3) and say whether the posts list returns a total count (Open question 4).

### TL;DR for downstream agents

- New `/stack-posts` page (sidebar Work group, `Newspaper`) with three stacked sections: Search links (per group of ≤ 8 terms: LinkedIn, Google posts, Google articles as new-tab `ExternalButton`s, plus a collapsed Google Alerts queries panel with Copy buttons), Alert feeds (verification row and dialog modelled on Job Sources; then feed rows and a URL + label form, limit 10), Posts (50 per page, text-only rows, real `?page=` links).
- One filled button per view: Record verification until verified, then Add feed. Copy success is a label swap plus a polite announcement, never a toast; toasts only for verification saved, feed added, feed removed.
- Errors follow EPIC-0004 r1: field errors inline, 4xx messages verbatim, 5xx/network to fixed slots. Failing feeds get a destructive Failing badge with reason and time; healthy feeds a plain "Last read" line; global pause shows a note in Alert feeds; removed feeds show "Removed feed" on their posts.
- Daily summary: "Stack posts" section before Spend with one compact block per group (label + three inline links), up to 10 new posts (title link, date, technologies), "{n} more" link, failing feeds; states per AC 8.3.
- Open: sidebar group, 5-line post rows, new email block kind, pagination total. BLOCKER[architect] for registration failure reason codes.
