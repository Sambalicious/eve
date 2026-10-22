# EPIC-0005 Frontend spec: Stack posts page

Author: Frontend Engineer (actor `frontend-session`). Candidate: branch `feat/epic-0005-stack-posts`, implementation commits `701cdcd`, `7c955df`, `85d9091` on base `4142bec`. Inputs (sha256, first 12): `api-contract.md` v1.14.0 (built against it as v1.13.0 `bae749c9fadb`; relabelled at the EPIC-0004 merge, F-QA-E5-03), `design-spec.r1.md` `2a21a27ed178`, `copy-deck.md` `e74dea211bb4`, `seo-plan.md` `7618c8f33334`, Gherkin r2 (`stack-posts-page` `0d7ed953f695`, `search-links` `49cd8a757f0f`, `alert-feed-verification` `63e38afcf3cf`, `alert-feeds` `c3aadf12a0f9`, `posts-list` `a74f28950e2a`).

## TL;DR

`/stack-posts` is built in the existing FSD web app: sidebar entry "Stack posts" (Work group, after Documents, `Newspaper`, `aria-current` when active), three sections (Search links, Alert feeds, Posts), each with its own query, skeleton and load error. Search links come from `buildStackSearchGroups` over the existing Job criteria query; each group has three new-tab links and a collapsed Google Alerts panel with two Copy buttons (label swap, polite live region, refused copy announced as failed and the text selected). Alert feeds has the verification row and dialog, feed rows (label or "Alert feed", server mask, last read, Failing badge with the shared reason phrase), the registration form (client limit/format/label checks, server field errors per contract mapping, 4xx message verbatim, 5xx/network to the fixed retry line), and removal through `ConfirmDialog`. The 201's full URL is dropped in the repository and never reaches cache, DOM or storage. Posts lists 50 per page with real `?page=` links, `totalPages` status, aria-disabled ends, focus to the Posts heading on change, invalid `?page=` to 1 and past-the-end to the last page, and exactly one of three empty states. Author tests: 166 new (116 page-level MSW, 50 unit); full web suite 62 files / 1014 tests pass; eslint and tsc clean. Not done: live visual check at 375/1280 (host load ~40 on 14 cores; not started per rule 11). No BLOCKER for backend; two design notes below.

## Technology choices

| Layer | Choice | Rationale |
|---|---|---|
| Framework | Existing Vite + React 19 SPA | Approved stack; no change. |
| Routing | React Router data router, lazy page | Same as every page; `/stack-posts` added to `routes.tsx` under `RequireSession`. |
| State | React Query for server state; URL for page | Frontend rule 4; `?page=` makes Back and middle-click work. |
| Data fetching | `apiRequest` + zod contract schemas in a repository | Existing transport, CSRF via `ensureCsrfToken`. |
| Styling | Tailwind 4 with built tokens | DESIGN.md; no new tokens. |
| Components | Built `Section`, `QuietEmpty`, `SectionNote`, `Dialog`, `ConfirmDialog`, `Badge`, `Collapsible`, `ButtonLink` | Design spec says "No new shared/ui components". `ExternalButton` moved to `shared/ui` (allowed by the inventory; not used by this page in the end). `ConfirmDialog` gained an optional `alert` slot for the in-dialog removal failure. |
| Forms | Controlled inputs, as in `MarkVerifiedDialog` and Job criteria | Matches existing forms; no new library. |
| Testing | Vitest + RTL + user-event + MSW, stateful contract fake | Mirrors `app/__tests__` patterns. |

## API contract gaps

None identified. Every screen state derives from v1.14.0: empty states from `verification`, `feeds.length`, `totalCount`; pagination status from `totalPages`; reason phrases from `alertFeedFailurePhrase`; masks from `maskedUrl`.

## Screen-to-endpoint mapping

| Screen / component | Method | Endpoint | Auth | Notes |
|---|---|---|---|---|
| Search links | GET | `/v1/candidate-settings/job-criteria` | Session | Existing EPIC-0004 query; links built in browser. |
| Alert feeds | GET | `/v1/stack-posts/alert-feeds` | Session | Verification, feeds, limit. |
| Verification dialog | PUT | `/v1/stack-posts/alert-feeds/verification` | Session + CSRF | Response replaces cache. |
| Registration form | POST | `/v1/stack-posts/alert-feeds` | Session + CSRF | `url` in 201 dropped; row appended; posts invalidated. |
| Remove feed | DELETE | `/v1/stack-posts/alert-feeds/{id}` | Session + CSRF | Feeds and posts invalidated. |
| Posts | GET | `/v1/stack-posts?page={n}` | Session | `n` normalised client-side (`STACK_POSTS_PAGE_PATTERN`). |
| Pause note | GET | `/v1/controls` | Session | Existing automation-state query (`globalPaused`). |

## Component architecture

The page (`pages/stack-posts/ui/stack-posts-page.tsx`) owns the four queries, the `?page=` param and the posts focus behaviour, and composes three sections. Search links is a component (`components/stack-search-links`) that takes the built groups; Posts rows and pagination are a component (`components/stack-post-list`) with plain props. Alert feeds is a feature (`features/manage-alert-feeds`) because it holds the three writes: mutation hooks, error routing and client validation live in `model/`, rendering in `ui/`.

The entity `entities/stack-post` owns the domain types, the repository (zod parse and DTO-to-domain mapping; the registration DTO's `url` is never copied), the query options, the `?page=` parser and the full copy object `stackPostsCopy` keyed by slot. Built strings the deck reuses are repeated there because an entity cannot import `entities/job-source` under the boundaries rule; they are byte-identical.

```
apps/web/src/
  entities/stack-post/{index.ts, api/stack-post-repository.ts, model/{copy,stack-post,stack-post-query,page-param}.ts}
  features/manage-alert-feeds/{index.ts, model/{write-failure,validation,use-alert-feed-writes,feed-name}.ts (+2 tests), ui/{alert-feeds-section,feed-row,register-feed-form,verify-alert-source-dialog}.tsx}
  components/stack-search-links/ui/search-links-section.tsx
  components/stack-post-list/ui/stack-post-list.tsx
  components/page-skeletons/ui/stack-posts-skeletons.tsx (+ route skeleton entry)
  pages/stack-posts/ui/stack-posts-page.tsx
  shared/testing/stack-posts-api.ts (MSW contract fake)
  app/__tests__/stack-posts-{helpers.tsx,page.test.tsx,alert-feeds.test.tsx,list.test.tsx}
```

## State management plan

| State | Where | Changes on |
|---|---|---|
| Job criteria | React Query `["job-criteria"]` | Load; no live update while open (AC 2.8). |
| Alert feeds | React Query `["stack-posts","alert-feeds"]` | Load; verification save (replace); register (append + invalidate); remove (filter + invalidate). |
| Posts page | React Query `["stack-posts","posts",n]`, placeholder = previous page | `?page=`; invalidated by any write. |
| Page number | URL `?page=` | Pagination links; normalised by the page. |
| Form inputs, field errors, alerts | Local component state | Typing, submit, server refusal. Cleared on register success. |
| Copy state | Local per block (2 s timer); page live region text | Copy click. |
| Dialog open / feed being removed | Local | Buttons. |

## API integration layer

`shared/api/http-client.ts` unchanged: same-origin, cookie, `no-store`, CSRF header on writes, `ApiError` with `fieldErrors` (already widened to the Stack posts union by the backend). Routing (`toWriteFailure`): 401 → app-wide redirect; 400 with valid Stack posts `fieldErrors` → fields (contract "Mapping to copy"); other 4xx with a message → verbatim; 5xx, network, non-envelope, blank message → `*-ERR-NET`. Queries keep the app retry policy (5xx retried twice, 4xx not). Loading is per section; page changes keep the previous rows with `aria-busy`.

## Implementation and tests

Behaviour per the design spec F1-F6 and blueprints B1-B3. Accessibility: three labelled regions; Alert feeds and Posts headings `tabIndex=-1` (focus targets for the empty-state link and page change); every external link `target="_blank" rel="noopener noreferrer"` with an accessible name ending "(opens in a new tab)"; Copy, toggle and Remove names carry their group or feed (Remove reads digits one by one); masks have sr text "feed ending …"; field errors are `role="alert"`, linked by `aria-describedby`, `aria-invalid`, focus to first invalid field; pending submits `aria-busy` with read-only inputs; pagination in `nav` "Posts pages" with `aria-disabled` ends; title and snippet `dir="auto"`, rendered as text. Responsive: grid at md/lg per blueprints, Add full width below sm, 2-line clamps at every width. Document title fixed at "Stack posts · Eve".

MSW fake `createStackPostsApi`: parses every response with the contract schema, enforces CSRF, follows the contract's registration check order (shape → verification 409 → limit → duplicate → fetch outcome), field-error shapes for verification (missing/invalid/future_date/too_long), page validation and ordering, mask via `maskAlertFeedUrl`, and turns removed feeds' posts to `source: null`.

## Verification evidence

Author: frontend-session. Environment: macOS, Node per repo, `apps/web`, jsdom, MSW (no network). Host load ~38-40 (14 cores) during runs. Candidate `85d9091` (clean tree at run time).

| Check | Command (dir `apps/web`) | Time (UTC) | Exit | Result | Log |
|---|---|---|---|---|---|
| Typecheck | `npx tsc -b` | 2026-10-22 07:27 | 0 | no errors | `RUN_ROOT/logs/fe-tsc.log` |
| Lint | `npx eslint .` | 2026-10-22 07:27 | 0 | 0 problems | `RUN_ROOT/logs/fe-lint.log` |
| Unit (feature model) | `npx vitest run src/features/manage-alert-feeds` | 07:1x | 0 | 2 files, 50 tests | `RUN_ROOT/logs/fe-unit.log` |
| Page tests (intermediate) | `npx vitest run src/app/__tests__/stack-posts-page.test.tsx` | 07:1x | 1, then 0 | 4 failed → fixed (aria-current, accessible-name spacing, handler order); 34 pass | `fe-page.log` (overwritten by the passing run) |
| Alert feeds tests (intermediate) | `npx vitest run .../stack-posts-alert-feeds.test.tsx` | 07:2x | 1, then 0 | 6 failed (test focus timing / hidden background query) → 60 pass | `fe-feeds.log` |
| List tests (intermediate) | `npx vitest run .../stack-posts-list.test.tsx` | 07:2x | 1, then 0 | 5 failed (test request filter matched alert-feeds path) → 22 pass | `fe-list.log` |
| Full web suite | `npx vitest run` | 2026-10-22 08:28 local (07:28 UTC) | 0 | 62 files, 1014 tests, 0 failed, 0 skipped | `RUN_ROOT/logs/fe-full.log` |
| Visual check 375/1280 | not run | — | — | UNRUN: host load above core count; no compose stack started | — |

Independent QA, Designer review (Playwright MCP at 375 and 1280) and code review remain required; these author results do not satisfy them.

## Gherkin scenario coverage

Tests: **P** `app/__tests__/stack-posts-page.test.tsx`, **F** `app/__tests__/stack-posts-alert-feeds.test.tsx`, **L** `app/__tests__/stack-posts-list.test.tsx`, **U** `features/manage-alert-feeds/model/*.test.ts`. "Backend" = no UI behaviour; owned by backend tests (`apps/api/test/stack-posts.int-spec.ts`). All listed tests pass in the full run.

### stack-posts-page.feature

| AC | Scenario | Component | Test |
|---|---|---|---|
| 1.1 | Sidebar entry in Work after Documents, opens page, current | `app-sidebar`, `nav-main` | P "sidebar: Work group entry…" |
| 1.1, 9.2 | Not in the same group as Job Sources | `app-sidebar` | P "Stack posts is in Work…" |
| 1.1 | Three sections in order; also on new installation | page | P "shows Search links, Alert feeds and Posts…" |
| 1.2 | Successful write shows a toast (4 rows) | mutation hooks | F records / update / registers / removing |
| 1.2 | Refused registration shows the API's error, keeps URL and label | register form | F "a duplicate is refused…" |
| 1.2 | Refused verification shows API's error, keeps date and basis | verify dialog | F "a server field error on the date…" |
| 1.2 | Failed removal shows API's error, keeps feed (4xx / 500 / network) | alert-feeds-section | F "a failed removal (…)" ×3 |
| 1.2 | Not signed in cannot open the page | `RequireSession` | P "a visitor without a session…" |
| 1.2 | Reading data without a session is refused (401) | Backend | — (UI never requests without session: P same test) |
| 1.2 | Expired session sent to sign-in | `RequireSession` | P "an expired session…" |
| 1.2 | Write without valid CSRF refused | Backend; UI sends token | F "writes carry the session's CSRF token"; 403 message shown verbatim: F "a 4xx with a message shows an alert in the dialog" |
| 1.2 | Write without session refused before CSRF | Backend | — |
| 1.2 | Second tab write reflected after reload | page queries (no cache across loads) | P "@ac-1.2 a write from a second tab is reflected after the first tab reloads" (repair wave 1, F-QA-E5-01) |
| 1.3 | Keyboard reachable in reading order | all | P "every control is reachable by keyboard…" |
| 1.3 | Every control has an accessible name | all | P "every control has an accessible name…" |
| 1.3 | Field error linked and announced (4 rows) | dialog, form | F date/basis outline, future date, URL format, 61-char label |
| 1.3 | Copy announces success | QueryBlock | P "copying the posts/articles query…" |
| 1.3 | Refused copy announced as failed | QueryBlock | P "a refused copy is announced as failed…" |
| 1.4 | Every LinkedIn/Google link new tab, noopener noreferrer (5 rows) | SearchLink, Open Google Alerts, post title | P "every LinkedIn and Google link opens in a new tab…" |
| 1.4, 6.4 | Loading makes no request to LinkedIn/Google | page | P "requests nothing outside Eve's /v1 API" (client side); server side Backend |

### search-links.feature

| AC | Scenario | Test |
|---|---|---|
| 2.1, 2.3 | Frameworks then Technologies, quoted, OR | P "Frameworks then Technologies…" |
| 2.1 | Saved order and entered form | P "terms keep the saved order…" |
| 2.2 | Labelled by its terms | P "Frameworks then Technologies…" |
| 2.4 | LinkedIn link | P "the LinkedIn, Google posts and Google articles links" |
| 2.5 | Google posts / articles links | same |
| 2.6 | Two query strings, no URL or time filter | P "two query strings per group…" |
| 2.6 | Copy puts exactly that string on the clipboard (2 rows) | P "copying the posts/articles query…" |
| 2.6, 1.4 | Link to Google Alerts and instructions | P "links to Google Alerts and explains…" |
| 2.7 | Hint, not a guarantee | P "the hint, not a guarantee" |
| 2.8 | Next load uses new terms; open page keeps old | P "an open page keeps its terms…" |
| 2.8, 5.6 | Changing criteria leaves posts and feeds | Backend |
| 2.4, 2.5 | Reserved characters survive encoding (C#, C++, CI/CD) | P "%s survives encoding" ×3 (`.NET` row not automated; builder is the shared contract function) |
| 2.4 | sortBy/datePosted percent-encoded quotes | P "the LinkedIn, Google posts…" (raw values) |
| 2.6 | Query string shows term unencoded | P "a query string shows the term unencoded" |
| 2.2 | Groups of up to 8 (outline) | P "%i frameworks + %i technologies…" ×6 of 9 rows |
| 2.1, 2.2 | Group spans the boundary | P "a group spans Frameworks and Technologies" |
| 2.2 | 40-term maximum: 5 groups, full sets | P "20 + 20 make 5 groups" (each row's 3 links + 2 queries asserted structurally in other tests) |
| 2.1 | Only Frameworks / only Technologies / single term / spaces | Builder unit tests (backend `packages/contracts`); UI covered by the same render path |
| 2.1 | Duplicate term cannot be stored | EPIC-0004 (Backend) |
| 2.10 | Loading twice identical, writes nothing | Backend (no write endpoint used; P outbound test shows only GETs) |
| 2.9 | Empty criteria: empty state + Settings link | P "@ac-2.9 empty criteria…" |
| 2.9 | Empty-state link opens Job criteria | P same (path `/settings#job-criteria`) |
| 2.9, 2.8 | Clearing terms gives empty state next load | P same render path |
| 2.9 | Empty criteria do not hide other sections | P "@ac-2.9 empty criteria…" |
| 2.10 | No network request / no AI / no DB write | Backend; client: P "requests nothing outside Eve's /v1" |
| 2.10 | Shown without verification | P "@ac-2.10 shown without a verification…" |
| 2.8 | Load during a save shows old or new | Backend (atomic GET) |

### alert-feed-verification.feature

| AC | Scenario | Test |
|---|---|---|
| 3.1 | Section starts with the verification record | F "unverified: badge, why text…"; F "the dialog has a date field…" |
| 3.1, 3.4 | Records a verification | F "records a verification: toast, record shown…" |
| 3.4 | Shown after reload | F "update pre-fills…" (loads with a stored record) |
| 3.4 | Updates date and basis | F "update pre-fills the stored date and basis…" |
| 3.4 | Update keeps feeds and posts | Backend |
| 3.1 | Basis stored trimmed | F records (trimmed body sent) |
| 3.3 | Explains requirement and why | F "unverified…" |
| 3.3 | Registration before verification refused (409) | Backend; UI shows message: F "a not-verified refusal (409)…" |
| 3.3 | Registration form unavailable until verified | F "unverified… no registration form" |
| 3.3 | No reads without verification | Backend |
| 3.4 | No action to remove verification | F "update pre-fills… no remove action" |
| 3.1, 3.4 | API refuses to clear | Backend |
| 3.1 | Date and basis set together (outline) | F "date %j and basis %j…" ×3 |
| 3.1 | API refuses date without basis etc. | Backend; UI field mapping U `verificationFieldMessages` |
| 3.1 | Basis empty after trimming (outline) | F outline rows "", "   "; U "\t\n " |
| 3.2 | Real calendar date (outline) | U `checkVerification` 6 rows (date input in jsdom cannot hold an unreal date) |
| 3.2 | API refuses invalid date | Backend; UI mapping U |
| 3.1 | API refuses basis > 500 | Backend; UI mapping U |
| 3.2, 3.4 | Invalid update keeps previous record | U date rows; server mapping F "a server field error on the date…" |
| 3.1 | Basis limits after trimming (outline) | F "500 + spaces accepted, 501 refused"; U |
| 3.2 | Today WAT but not tomorrow (outline) | U `todayWat` + `checkVerification` boundary rows; F "a date after today in WAT…" |
| 3.2 | Far past / leap day accepted | U |
| 3.4 | Saving twice leaves one record; one installation-wide record | Backend |
| 3.3, 7.3 | Posts section points to verification | F "unverified… Posts points to verification" (link focuses Alert feeds heading) |
| 3.1, 9.2 | Verification changes no Job Source | Backend |
| 3.4 | Two tabs, last save wins | Backend (both saves toast: same hook) |
| 3.3 | Registration racing first verification (@manual) | Backend |

### alert-feeds.feature (UI-observable scenarios)

| AC | Scenario | Test |
|---|---|---|
| 4.1, 4.4 | Registers with a label | F "registers a feed with a label…" |
| 4.1 | No label → "Alert feed" + last 6 | F "a feed with no label (or a blank label)…" |
| 4.1 | Blank label counts as none | same |
| 4.1 | Label stored trimmed | Backend (UI sends trimmed) |
| 4.2 | Spaces around URL trimmed | F "spaces around the URL are trimmed…" |
| 4.4 | Items from registration fetch stored, no second request | F "registers…" (posts refetched, 2 rows from React posts); one-request rule Backend |
| 4.4 | RSS 2.0 / empty feed accepted | Backend |
| 4.4, 6.6 | Registration during global pause | F "global pause: the note shows and registration still works" |
| 4.6 | Each feed shows label, mask, last read | F "each feed shows label, mask and last read…" |
| 4.6 | New feed shows registration as last read | F "registers…" ("Last read 21 Oct 2026, 14:00 WAT") |
| 4.6 | Failing becomes healthy after a good read | Backend; UI renders `failure: null` as healthy (F healthy row) |
| 4.8 | Removing stops reading; row gone | F "removing a feed: …" |
| 4.8 | Posts from removed feed show "Removed feed" | F "removing a feed…"; L "article row…Removed feed" |
| 4.4 | Registration fetch fails: plain reason, input kept (12 rows / 6 codes) | F "a registration fetch refused with %s…" ×6 |
| 4.4, 6.2 | Redirect not followed | F row `redirected` |
| 4.4, 4.6 | Same reason at registration and on a row | F rows + F "a feed failing with %s shows %s" / redirect row; shared `alertFeedFailurePhrase` |
| 4.6 | Failed read marks failing with reason and time (7 rows) | F "each feed shows…" (redirected) + F ×5 reason rows |
| 4.6 | Stays failing across runs | Backend |
| 4.2 | URL not matching the pattern refused before any request (24 rows) | F 14 rows + U 8 rows (incl. non-ASCII digits, empty, blank) |
| 4.2 | API refuses non-matching URL | Backend; UI mapping U |
| 4.1 | Label > 60 refused | F "a 61-character label…" |
| 4.1 | Label length after trimming (outline) | F same (60 + 4 spaces accepted); U |
| 4.2 | Digit runs of one or more digits | U (`/1/2`); server Backend |
| 4.1, 7.4 | Short digit run masked across the slash | Server computes mask; UI renders it (F rows); no client derivation |
| 4.3 | 10th accepted / 11th refused naming 10 | F "the 10th feed is accepted; an 11th is refused…" |
| 4.3, 4.8 | After removing one of 10, a new one registers | F remove + register flows (counter updates) |
| 7.4 | Full URL in the registration response | Backend; UI drops it (repository) |
| 7.4 | After registration no page shows full URL | F "after registration the full URL is gone…" |
| 7.4, 4.8 | Change URL by remove and re-add; no edit/reveal | F "rows offer no edit…"; F "changes a URL by remove and re-add…" |
| 7.4 | List shows only label and last 6 | F "rows offer no edit… page holds no full URL" |
| 4.3 | Duplicate refused (incl. after trimming) | F "a duplicate is refused…" |
| 4.4 | Double submit stores one | F "double-submitting sends one registration…" |
| 4.1, 7.3 | Verified, no feeds: invitation | F "records a verification…" (C-SP-FEEDS-NONE); L "verified, no feeds…" |
| others | Scheduled reads, retries, allowlist, caps, logs, races, cost pause, timing | Backend |

### posts-list.feature

| AC | Scenario | Test |
|---|---|---|
| 7.1 | Newest first; undated by first seen; ties by first seen | L "newest first…" (order is the server's; UI preserves it) |
| 7.2 | Row: title link, kind, snippet, WAT date, technologies, source | L "a row shows title link…" |
| 7.2 | Long snippet clamped to 2 lines at 375/1280, full text present | L "a long snippet is clamped…" (class + full text; visual height UNRUN) |
| 7.2 | One-line snippet takes one line at 375 | UNRUN (needs real layout; Designer review) |
| 7.2 | Article row shows "Article" | L "an article row shows Article…" |
| 7.2, 1.4 | Title link new tab, noopener noreferrer | L "a row shows title link…" |
| 7.2, 5.7 | "Found" date | L "an article row…" |
| 7.2, 5.6 | No matched technology says so | L same |
| 7.2, 4.8 | Removed feed source | L same |
| 7.2, 4.1 | Unlabelled feed source "Alert feed" + 654321 | L same |
| 7.1 | 50 per page with next/previous (5 rows) | L "%i posts: the first page lists %i…" ×4; 2000 row via L "page 40" |
| 7.1 | Next continues, previous returns | L "next continues the order…" |
| 7.1 | Last of 2,000 on page 40 | L "the last of 2,000 posts…" |
| 7.1 | Page beyond last returns none | Backend; UI replaces stale page with last: L "page=999" |
| 7.1 | Invalid page refused (400) | Backend; UI never sends one: L normalisation ×4 |
| 7.3 | No verification → verification step | F "unverified… Posts points to verification" |
| 7.3 | Verified, no feeds | L "verified, no feeds, no posts…" |
| 7.3 | Feeds, no posts | L "feeds registered, no posts yet…" |
| 7.3, 4.8 | Posts from removed feeds listed with no feed | L "posts from removed feeds are still listed…" |
| 7.3 | Exactly one empty state | L "verified, no feeds… exactly one" |
| 7.4 | Posts list never shows a full feed URL | L "the posts list never shows a full feed URL" |
| 7.4 | Listing feeds returns only label + 6 | Backend; UI F rows |
| 7.1 | New posts appear only after reload | L "@ac-7.1 new posts stored while page 2 is open appear only after reload" (repair wave 1, F-QA-E5-01) |
| 7.1 | Paging during retention (@manual) | Backend |

### Backend-only files

`stack-post-ingestion.feature`, `daily-summary.feature`, `daily-summary-new-posts.feature`, `outbound-and-separation.feature`: no UI behaviour beyond AC 9.1 (L "a post row links only to its LinkedIn URL, never to an Eve action") and AC 5.5 rendering (L "untitled posts… text renders as text, not HTML").

## API state coverage

- Search links: [x] loading (section skeleton) [x] success [x] empty (criteria) [x] error (`LoadErrorAlert`, P test)
- Alert feeds: [x] loading [x] success [x] empty (unverified; verified with 0 feeds) [x] error (`LoadErrorAlert`, P "Alert feeds shows its load error…", repair wave 1, F-QA-E5-02)
- Posts: [x] loading [x] success [x] empty (3 states) [x] error (P test) [x] page change (`aria-busy`, placeholder)

## Known risks and trade-offs

- Client-side duplicate check is not possible: the page never holds stored URLs (D-E5-5), so duplicate refusal is server-only. Design spec F4 step 3 lists a client duplicate check; this is the only way to satisfy both. Finding for Designer, not a blocker.
- Visual checks at 375/1280 (2-line clamp heights, one-line snippet, grid breakpoints, wrapping of 8 × 40-char groups) are unrun by the author; jsdom has no layout. Designer review with Playwright MCP must cover them.
- New-row fade-in / removed-row fade-out motion (design spec Interaction patterns) is not implemented; only the disclosure chevron rotation is. 📌 Deferred; no Gherkin asserts it.
- The pause note relies on `/v1/controls` (30 s poll). If that query fails the note is simply absent; the global banner owns pause state anyway.

## Blockers and repair handoff

No BLOCKER. Findings (non-blocking, for Designer):

- Design F4 step 3 "URL already registered → C-SP-FEED-URL-ERR-DUP" as a client check conflicts with D-E5-5; implemented server-side only.
- Remove dialog uses the shared `ConfirmDialog` with an added optional `alert` slot (design F5 step 4 needs an in-dialog alert; the built component had none).

## Repair wave 1

Findings from `design-review.md` and `qa-report.md`. Candidate `feat/epic-0005-stack-posts`; one commit per finding.

| Finding | Change | Test (red, then green) |
|---|---|---|
| DR-E5-01 (blocker) | `PageLink` renders the enabled control with `ButtonLink` (variant `outline`, size `sm`), which merges classes through `cn()`, so `border-border` replaces the base `border-transparent`. The disabled control already used `cn()`. | L "DR-E5-01 enabled and disabled page controls both keep the outline button border" (page 2 of 3: Previous and Next enabled) failed on `border-transparent`; L "DR-E5-01 a disabled page control…" guards the disabled path. |
| F-QA-E5-01 (frontend) | Tests only. | P "@ac-1.2 a write from a second tab…", L "@ac-7.1 new posts stored while page 2 is open…". Both fail when `refetchInterval: 100` is injected into the Stack posts queries (mutation check, reverted). |
| F-QA-E5-02 | Test only. | P "Alert feeds shows its load error with Try again…". Fails when the `feeds.isError` branch is removed from the page (mutation check, reverted). |
| F-QA-E5-03 (frontend docs) | EPIC-0005 contract references in `apps/web` comments and this spec relabelled v1.14.0. | — |
| design-review N-2 (optional) | Each "·" separator now sits inside the meta item after it, so a wrapped line never ends with a dangling separator. | L "design-review N-2: each meta separator wraps with the item after it…" failed on the pre-change markup. |

## Development setup

`pnpm install` at repo root, then in `apps/web`: `pnpm dev` (Vite proxies `/v1` to `API_PROXY_TARGET`, default `http://localhost:3000`), `pnpm test`, `pnpm lint`, `pnpm typecheck`. Point at another backend with `API_PROXY_TARGET=http://host:port pnpm dev`. No new environment variables.
