# EPIC-0007 Design Spec: Hiring posts

Input: `prd.md` (EPIC-0007), `owner-decisions.md` (D1 to D7, 2026-10-24), `DESIGN.md`, EPIC-0005 `design-spec.r2.md` (Stack posts page, format, error routing, feed rules), EPIC-0006 `design-spec.r1.md` (Role family labels, "Not checked yet" badge), EPIC-0001 `design-spec.r4.md` (`C-LINK-*`, `C-VAL-LINK-*`, `C-ERR-2`). Grounded in the built web app on `main` (`b17e786`): `pages/stack-posts/ui/stack-posts-page.tsx`, `components/stack-search-links` (`SearchLinksSection`), `components/stack-post-list` (`StackPostList`, `StackPostPagination`), `features/manage-alert-feeds` (`AlertFeedsSection`, `FeedRow`, `RegisterFeedForm`), `features/paste-job-link` (`AddJobLink`, `usePasteJobLink`, `jobLinkProblem`), `entities/job-posting` (`PostingStatusBadge`, `roleFamilyLabel`), `shared/ui` (`Tabs` line variant as on `/postings`, `NativeSelect`, `Section`, `SectionNote`, `QuietEmpty`, `Alert`, `Badge`, `ConfirmDialog`, `OverlayHeader`, `ExternalButton`, `LoadErrorAlert`), and `apps/api/src/notification/email-content.ts`.

The app shell, the 1120px list column, the sidebar, breakpoints, the line `Tabs` used on `/postings`, and rows-not-cards are approved. This spec composes inside them and changes no layout or breakpoint. Gherkin and architecture are being written in parallel, so slot rows cite PRD AC numbers; a later revision maps them to scenario IDs.

Copy slot IDs use `C-HP-*` (Hiring posts). Rows marked "reuse" name an existing key whose text stays as it is; they are listed so the engineer knows the source of every string.

Ship order (D3): Phase 2, then Phase 1, then Phase 3. Each part below names the phase that adds it. A part that has not shipped renders nothing (AC 1.2).

### UX flows

#### Prerequisites

Signed-in dashboard session (`RequireSession`). Unauthenticated visits go to sign-in; an expired session on a write goes to sign-in with `C-AUTH-2`. Every write (paste, register feed, remove feed) sends the CSRF header (AC 1.3). The Hiring view offers no verification write: the record is shared and Operator-only (AC 6.3, A1 r5 K6).

#### H1. Switch to the Hiring view (stories 1, 2; AC 1.1, 1.2)

1. Candidate opens Stack posts from the sidebar (entry unchanged). Page title stays `C-SP-PAGE-TITLE`.
2. Directly under the page title, a line tab list (`Tabs variant="line"`, as `/postings`) shows `C-HP-VIEW-STACK` and `C-HP-VIEW-HIRING`. Tablist name `C-HP-VIEWS-SR`.
3. Activating Hiring sets `?view=hiring` (history push, so Back returns to Stack posts) and drops `page` and `family`. Activating Stack posts removes `view`, `page` and `family`. No request beyond the page's normal queries.
4. `view` missing or unknown → Stack posts tab, the EPIC-0005 page unchanged. An unknown value is left in the URL.
5. Document title: `C-SP-PAGE-TITLE` on Stack posts; `C-HP-DOC-TITLE` on Hiring.
6. The Hiring panel shows its shipped sections in order: Hiring search links (Phase 1), Check this job (Phase 2), Hiring Alert feeds and Hiring posts (Phase 3). Section ids: `hiring-search-links`, `check-this-job`, `hiring-alert-feeds`, `hiring-posts`.
7. Queries load per view: the Hiring panel's queries (job criteria, target families, job preferences, hiring feeds, hiring posts) start only when the Hiring tab is shown; the Stack posts panel keeps its current queries.

#### H2. Open a hiring search for one Role family (stories 1, 2, 5; AC 1.4, 2.1 to 2.5, 3.2 to 3.5, 3.8) — Phase 1

1. The section opens with the search-hint statement (`SectionNote`, `Info` icon, `C-HP-HINT`), its first child, above the picker and every link. It ends with the in-page link `C-HP-HINT-LINK` → `#check-this-job`, which scrolls to and focuses that heading (Check this job ships before Phase 1, D3).
2. Role family picker: `NativeSelect` labelled `C-HP-FAMILY-LABEL`. Options: the Candidate's target families that have phrases, in EPIC-0006 AC-1.2 order, labelled with the existing EPIC-0006 display labels (`roleFamilyLabel`). Selected: the `family` param when it is a current target family with phrases, else the first option.
   - Exactly one eligible family: no select; a static line `C-HP-FAMILY-SINGLE` names it.
3. Changing the select sets `family=<key>` with history replace (family switches do not fill Back), keeps `view=hiring`, and re-renders the groups from loaded data. No request (AC 2.2). Focus stays on the select; the polite live region says `C-HP-LIVE-FAMILY`.
4. Under the picker, a fact list (`dl`, 13px muted) shows the words every link in this family adds:
   - `C-HP-TITLES-LABEL` → `C-HP-TITLES-VALUE` (the family's phrases, quoted, joined by ", ").
   - `C-HP-HINTS-LABEL` → `C-HP-HINTS-VALUE` (hint terms). Omitted when the Candidate has none (no Job Preferences, AC 2.5).
   Reason: link labels show only technologies; this tells the Candidate which role and eligibility words the search adds, without showing operators.
5. Group rows, as EPIC-0005 B1: `C-SP-GROUP-N` (2+ groups), `C-SP-GROUP-LABEL`, then two `ExternalButton`s, `C-HP-LINK-LI` and `C-HP-LINK-G` (no articles link, AC 3.5). New tab, `rel="noopener noreferrer"`. Eve makes no request.
6. Both technology lists empty: a `SectionNote` (`C-HP-ANYTECH-NOTE`, link `C-HP-ANYTECH-NOTE-LINK` → `/settings#job-criteria`) above exactly one row labelled `C-HP-GROUP-ANY` (AC 3.3).
7. Section action (ghost link): `C-HP-LINKS-EDIT` → `/settings#job-criteria`. Hidden in the no-family empty state, which has its own action.
8. After a save in Settings, the next load uses the new values (AC 3.8). No live update.

**No family with phrases (AC 3.7).** The section shows only `QuietEmpty` (`BriefcaseBusiness`): `C-HP-NOFAMILY-TITLE`, `C-HP-NOFAMILY-BODY`, outline link `C-HP-NOFAMILY-ACTION` → `/settings#job-criteria`. No hint statement, picker, links or queries: nothing is left to qualify, and the empty state must be the one next step.

#### H3. Copy a hiring Google Alerts query (story 3; AC 3.6) — Phase 1

1. Under each group row, ghost disclosure `C-HP-ALERTQ-TOGGLE` (collapsed, not persisted).
2. Expanded: setup line `C-HP-ALERTQ-HOWTO` (before Phase 3) or `C-HP-ALERTQ-HOWTO-FEEDS` (from Phase 3; names Hiring Alert feeds, with an in-page link to `#hiring-alert-feeds`); reuse `C-SP-ALERTQ-OPEN` → `https://www.google.com/alerts`; one mono query block labelled `C-HP-ALERTQ-LABEL`, with an outline Copy (reuse `C-SP-COPY`).
3. Copy: label swaps to reuse `C-SP-COPIED` with `Check` for 2 s; live text `C-HP-LIVE-COPIED`. Refused: reuse `C-SP-COPY-ERR` under the block (`role="alert"`), text selected. Same as EPIC-0005 F2.

#### H4. Check this job (story 6; AC 5.1 to 5.7, D7) — Phase 2

1. Section `#check-this-job`: heading `C-HP-CHECK-TITLE` (h2, `tabIndex=-1`), description `C-HP-CHECK-HELP`.
2. Field: the existing paste input group (`Link2` addon, `type="url"`, `inputmode="url"`, placeholder `https://`, sr-only label `C-HP-CHECK-URL-LABEL`), submit `C-HP-CHECK-SUBMIT` (reuse "Check link"), filled. The pause help lines `C-LINK-9` / `C-LINK-9a` (reuse) show under the field whenever the shared form shows them on `/postings`. The `AddJobLink` default help string is not shown here; `C-HP-CHECK-HELP` replaces it.
3. Submit, client checks in order:
   a. `jobLinkProblem`: empty → reuse `C-VAL-LINK-1`; invalid → reuse `C-VAL-LINK-2`. Field error, focus to the field.
   b. Trimmed URL's host is `linkedin.com` or ends with `.linkedin.com`, and this exact trimmed value is not yet confirmed: nothing is sent; the warning panel appears (H5).
   c. Otherwise `POST /v1/job-postings/links` `{ url }` with CSRF through the shared `usePasteJobLink`. Spinner + reuse "Checking…" (`C-HP-CHECK-PENDING`); field read-only; form `aria-busy`.
4. Outcomes (existing behaviour, AC 5.3):
   - `created: true`: field clears; the existing toast (`C-LINK-1`, or `C-LINK-5` to `C-LINK-7` wherever the shared hook renders pause variants); plus a result line under the field (`role="status"`): `C-HP-CHECK-CREATED`, the posting's current status as the built `PostingStatusBadge` ("Checking", "Waiting to be checked" and so on), and link `C-HP-CHECK-VIEW` → `/postings/:id`. Focus stays on the field.
   - `created: false`: reuse `C-LINK-2` with "View it" → `/postings/:id`. Input kept.
   - Server `job_link_empty` / `job_link_invalid`: the 3a field errors.
   - Any other failure: the existing `C-ERR-2` toast (`toastActionFailed("check the link")`), input kept. Any per-Candidate guard on `main` at build time (for example EPIC-0006's non-Operator paste wait) renders exactly as the shared hook renders it on `/postings` (AC 5.6).
   - Host not Greenhouse, Lever or Ashby: a normal `created` result. Manual Application and `unsupported_application_system` copy appear on the posting detail and Postings list as today (AC 5.4). The Hiring view adds nothing.
5. The result line is replaced by the next outcome and cleared when the field is edited.

#### H5. linkedin.com warning: warn and allow (AC 5.5, D7) — Phase 2

1. Panel under the field, above the help line: `Alert` default (muted fill), `TriangleAlert` in `--warning-text`, body `C-HP-LI-WARN`, outline `sm` button `C-HP-LI-WARN-SEND` inside the panel. The field is not `aria-invalid`: the link is valid, probably just the wrong one.
2. The panel is `role="alert"`, so it is announced; focus stays in the field so the Candidate can replace the link at once.
3. `C-HP-LI-WARN-SEND` sends the current value unchanged (H4 3c). Pressing Check link again with the same value also sends it, so a keyboard user is never stuck in a loop.
4. Editing the field removes the panel and the confirmation; a LinkedIn value shows it again on the next submit.
5. The server result equals any other unsupported host (stored, no fetch). Eve makes no request to LinkedIn (AC 5.7).

#### H6. Hiring Alert feeds (story 7; AC 6.1 to 6.4, D5) — Phase 3

1. Section `#hiring-alert-feeds`: heading `C-HP-FEEDS-SEC-TITLE` (h2, `tabIndex=-1`), description `C-HP-FEEDS-DESC`.
2. Global pause on: `SectionNote` with `CirclePause`, `C-HP-PAUSED`. Cost-ceiling pause: nothing (AC 10.2).
3. **Verification not recorded (AC 6.3):** `QuietEmpty` (`ShieldQuestionMark`), `C-HP-VERIFY-MISSING-TITLE`, `C-HP-VERIFY-MISSING-BODY`. Operator only: outline link `C-HP-VERIFY-MISSING-ACTION` → `/stack-posts#alert-feeds` (the Stack posts view, where the one shared record is written). Other Candidates get no action; they cannot write the record. No form, no list.
4. **Verified:** one plain line, `ShieldCheck` in `--success-text`, `C-HP-VERIFY-DONE` with the date in WAT. No Update button: the record is edited in one place only (Stack posts).
5. Subsection `C-HP-FEEDS-TITLE` (h3) with `C-HP-FEEDS-COUNT` ("{n} of 10", own limit, D5); reuse `C-SP-FEEDS-CHANGE-HELP` when ≥ 1 feed; rows or `C-HP-FEEDS-NONE`; then the form.
6. Rows: the built `FeedRow` (name or `C-HP-FEED-FALLBACK-NAME`, API mask, `Clock` last-read line or `Failing` badge + reason, ghost Remove with reuse `C-SP-FEED-REMOVE-SR`).
7. Form: built `RegisterFeedForm` fields and order (reuse `C-SP-FEED-URL-LABEL`, `-PLACEHOLDER`, `C-SP-FEED-LABEL-LABEL`, `C-SP-OPTIONAL`, `C-SP-FEED-LABEL-HELP`); URL helper `C-HP-FEED-URL-HELP`; submit `C-HP-FEED-ADD`, **outline** (Frame rule: Check this job holds the view's filled button).
8. Validation, first failure shown: 10 already → `C-HP-FEED-ERR-LIMIT` under URL (form never disabled at 10); pattern → reuse `C-SP-FEED-URL-ERR-FORMAT`; already in this list → reuse `C-SP-FEED-URL-ERR-DUP`; already a Stack posts Alert feed → `C-HP-FEED-ERR-OTHER-LIST` (server only, the client does not load that list); label characters → reuse `C-SP-FEED-LABEL-ERR-CHARS`; label length → reuse `C-SP-FEED-LABEL-ERR-LONG`.
9. Registration fetch: reuse `C-SP-FEED-CHECKING`; refusals → the six reuse `C-SP-FEED-ERR-*` reason slots; `503 service_unavailable` → reuse `C-SP-FEED-ERR-BUSY`; other 4xx with message → reuse `C-SP-ERR-API`; other 5xx, network, 4xx without message → reuse `C-SP-FEED-ERR-NET`. Placement and focus as EPIC-0005 F4.
10. Success: toast `C-HP-FEED-ADDED`, form clears, row appended, Hiring posts refetch, counter updates, focus to URL. The full URL never renders (AC 6.4).
11. Remove: built `ConfirmDialog`, header via `OverlayHeader` (title only, close on the same row, divider; EPIC-0001 D13). Title `C-HP-REMOVE-TITLE`, body `C-HP-REMOVE-BODY`, destructive reuse `C-SP-REMOVE-CONFIRM`, reuse `C-SP-CANCEL`. Success toast `C-HP-REMOVE-DONE`, focus as EPIC-0005 F5 step 4. Failure: alert in the dialog (reuse `C-SP-ERR-API` / `C-SP-REMOVE-ERR-NET`), row stays.

#### H7. Read Hiring posts and check one (stories 8, 9; AC 7.4, 7.5, 8.1, 8.2) — Phase 3

1. Section `#hiring-posts`: heading `C-HP-POSTS-TITLE` (h2, `tabIndex=-1`), description `C-HP-POSTS-DESC` when posts exist.
2. Rows, newest first, 50 per page. Anatomy = the built `StackPostList` row (title link + kind badge; 2-line snippet; meta: date, chips or reuse `C-SP-NO-TECH`, source) plus:
   - not-checked label `C-HP-NOTCHECKED`: `Badge variant="outline"` + `MessageSquareDashed`, after the kind badge;
   - row action `C-HP-ROW-CHECK`: outline `sm` button, `ClipboardCheck`, `aria-expanded`, `aria-controls`, name `C-HP-ROW-CHECK-SR`. From 1024px it sits in a right column, top-aligned; below that, on its own line after the meta.
3. `C-HP-ROW-CHECK` opens an inline panel under that row (inset `SectionNote` fill): helper `C-HP-ROW-HELP`, the paste field from H4, empty (never pre-filled with the LinkedIn URL, AC 8.1), sr-only label `C-HP-ROW-URL-LABEL`, submit reuse "Check link" as **outline**, ghost `C-HP-ROW-CLOSE`. Focus moves to the field. Opening another row's panel closes this one and discards its value (no prompt, as in Settings).
4. Submit follows H4 steps 3 to 5 and H5 exactly (AC 8.2); the result line sits inside the panel. The Hiring post row does not change; no link to the posting is stored.
5. `C-HP-ROW-CLOSE`, or Escape with focus in the panel, closes it and returns focus to the row's `C-HP-ROW-CHECK`.
6. Pagination: built `StackPostPagination`, links `?view=hiring&page=n`, `nav` name `C-HP-PAGE-NAV-SR`, reuse `C-SP-PAGE-PREV/-NEXT/-STATUS`. On change, old rows stay `aria-busy`, then the view scrolls and focus moves to the Hiring posts heading; an open panel closes. `page` past the last → last; non-numeric → 1.
7. Empty states, one `QuietEmpty`, in this order (AC 7.5):
   - Not verified: `ShieldQuestionMark`, `C-HP-POSTS-EMPTY-UNVERIFIED-TITLE`, `-BODY`. No action (the feeds section above explains and, for the Operator, links).
   - Verified, no feeds, no posts: `Rss`, `C-HP-POSTS-EMPTY-NOFEEDS-TITLE`, `-BODY`, link `C-HP-POSTS-EMPTY-NOFEEDS-ACTION` → `#hiring-search-links` (the query strings, AC 3.6).
   - Feeds, no posts: `Clock`, `C-HP-POSTS-EMPTY-WAITING-TITLE`, `-BODY`.
   - No feeds but posts remain: the list shows normally.
8. No hide, save, search, sort or ranking. Chips are read-only (AC 7.2).

#### H8. Daily summary email (story 4; AC 4.1, 4.2, 9.1, 9.2, D6)

See B5.

#### Most common failure paths

- Pasting the LinkedIn post link instead of the application link → H5 warning; sent anyway, the posting shows as unsupported on its detail page.
- Operator has not recorded verification → H6 step 3 and H7 not-verified empty state.
- Only Other targeted → H2 no-family empty state.

### References

Mobbin searches (web): view tabs with a category dropdown; paste-URL field with an inline warning; leads list with an unverified label and a per-row action. Stack posts parts keep the EPIC-0005 references (Plain, Gumloop, Delphi, Square, NYT, Buffer).

| Screen | Reference | Adopt | Reject |
|---|---|---|---|
| View switch | [Klaviyo, Lists & segments](https://mobbin.com/screens/c4857cd8-897f-49b2-b319-d4f934e7bfaf) | Line tabs under the page title switching two views of one page; filters live inside the view | Table with checkboxes and overflow menus |
| View switch | [Microsoft Copilot, Library](https://mobbin.com/screens/3f2164c0-8e73-4eef-84a8-c34726d83d5d) | Few top-level views as tabs | Pill tabs and an overflow chevron (approved line tabs win; two views) |
| Family picker | [Klaviyo, Type dropdown](https://mobbin.com/screens/c4857cd8-897f-49b2-b319-d4f934e7bfaf) | Labelled compact select scoping the list below | Multi-select; one family per query (PRD decision 2) |
| Family picker | [Basecamp, search refine](https://mobbin.com/screens/44363903-807a-44f6-9f6a-fe6a959decc3) | Scope control placed before results; results update in place | Left filter column; the list page keeps one column |
| Check this job | [Klaviyo, Testing instructions](https://mobbin.com/screens/3c61758c-5cbd-4382-afd5-fdf757391f53) | Warning panel with triangle icon and one plain sentence next to the URL field | Yellow filled panel shown before any input (we warn only when the host is LinkedIn) |
| Check this job | [Mistral AI, Index a webpage](https://mobbin.com/screens/ae3f2b3f-78ff-42ed-bcbd-a2671ab32f56) | Short inline note directly under the URL field | Modal container |
| Check this job | [Bloom, Add your brand](https://mobbin.com/screens/0e7ef039-da38-4538-8a62-d5f64589367d) | One URL field with the submit inside the group, one line of help above | Centred hero layout |
| Hiring posts | [AirOps, Opportunities](https://mobbin.com/screens/17f662a0-af51-4281-943d-897d290f881f) | Text row: title, 2-line description, small meta chips, one action at row end | Bordered cards, multi-select, bulk bar |
| Hiring posts | [Mercor, Explore opportunities](https://mobbin.com/screens/dd6e9729-c401-4aa8-b1a0-214a6a942ee8) | A small neutral label on every opportunity row | Split detail pane; pay chips (Eve cannot know pay, AC 1.4) |
| Hiring posts | [Cofounder, Gather prospects](https://mobbin.com/screens/08e66bb0-ee01-4dbf-8b2d-f4595c2735ad) | "Sourced, not verified, review first" framing for found leads | Chat-driven layout |

### Screen blueprints

#### Frame: Stack posts page with two views

- `AppShell title={C-SP-PAGE-TITLE}`, column `max-w-[1120px] px-4 lg:px-6`.
- Under the title block: `Tabs variant="line"` (`TabsList` full width, `justify-start`, `overflow-x-auto`, as `/postings`), 24px, then the active panel's `SectionStack` in its `TabsContent`.
- Stack posts panel: the EPIC-0005 page, same sections and behaviour.
- **One filled button per view.** Hiring view: Check this job's submit is the only filled button; Add hiring feed and row-panel submits are outline. Reason: in this view the Candidate comes to get a real job checked; feed registration is one-off setup. The Stack posts view keeps Add feed filled. This is per view and deliberate.
- Phase 2 alone (D3): the Hiring panel holds only Check this job.

```
┌───────────────────────────────────────┐
│ Stack posts                           │ C-SP-PAGE-TITLE
│ Stack posts   Hiring                  │ C-HP-VIEW-STACK, C-HP-VIEW-HIRING
│               ‾‾‾‾‾‾                  │ line tab, active
│ ───────────────────────────────────── │
```

At 1280 the tabs sit left-aligned under the title; nothing else changes.

#### B1. Hiring search links (`#hiring-search-links`) — Phase 1

- **Goal**: open a past-week LinkedIn or Google search for hiring posts that fit one Role family.
- **Primary action**: none filled; links are links.
- **Reading order**:
  1. `C-HP-LINKS-TITLE` (h2); action `C-HP-LINKS-EDIT`.
  2. Hint `SectionNote` (`Info`): `C-HP-HINT` + `C-HP-HINT-LINK`. First child, so it shows above every link at 375 and 1280 (AC 1.4).
  3. `C-HP-FAMILY-LABEL` + select, or `C-HP-FAMILY-SINGLE`.
  4. Facts: `C-HP-TITLES-LABEL`/`-VALUE`; `C-HP-HINTS-LABEL`/`-VALUE`.
  5. `C-HP-ANYTECH-NOTE` when both lists are empty.
  6. Group rows (`ul`, hairlines): `C-SP-GROUP-N`, `C-SP-GROUP-LABEL` or `C-HP-GROUP-ANY`, `C-HP-LINK-LI`, `C-HP-LINK-G`, `C-HP-ALERTQ-TOGGLE` → panel.
  7. Or the no-family empty state.
- **Disclosure**: the Alerts query per group, collapsed. Operators never appear in labels.
- **Wireframe, 375px**:

```
┌───────────────────────────────────────┐
│ Hiring search links    Change criteria│ C-HP-LINKS-TITLE, C-HP-LINKS-EDIT
│ ┌ ⓘ Search hints for LinkedIn and ──┐ │ C-HP-HINT (SectionNote)
│ │ Google. Results include posts that│ │
│ │ don't fit, and Eve can't check    │ │
│ │ pay, hours or sponsorship.        │ │
│ │ Have Eve check a real job         │ │ C-HP-HINT-LINK → #check-this-job
│ └───────────────────────────────────┘ │
│ Role family                           │ C-HP-FAMILY-LABEL
│ [ Frontend                       ▾ ]  │ NativeSelect, full width <640
│ Titles   "frontend engineer",         │ C-HP-TITLES-LABEL / -VALUE
│          "frontend developer",        │
│          "front-end engineer"         │
│ Any of   remote, relocation,          │ C-HP-HINTS-LABEL / -VALUE
│          visa sponsorship             │
│ ───────────────────────────────────── │
│ GROUP 1 OF 2                          │ C-SP-GROUP-N
│ React, TypeScript, Next.js, NestJS,   │ C-SP-GROUP-LABEL
│ Node.js, GraphQL, Tailwind CSS, Vite  │
│ [LinkedIn posts ↗] [Google posts ↗]   │ C-HP-LINK-LI, C-HP-LINK-G
│ ▸ Google Alerts query                 │ C-HP-ALERTQ-TOGGLE
│ ───────────────────────────────────── │
│ GROUP 2 OF 2                          │
│ Playwright, AWS                       │
│ [LinkedIn posts ↗] [Google posts ↗]   │
│ ▾ Google Alerts query                 │
│ Create an alert with this query and   │ C-HP-ALERTQ-HOWTO(-FEEDS)
│ set "Deliver to" to "RSS feed", then  │
│ add it under Hiring Alert feeds.      │
│ Open Google Alerts ↗                  │ C-SP-ALERTQ-OPEN
│ HIRING QUERY                 [⧉ Copy] │ C-HP-ALERTQ-LABEL, C-SP-COPY
│ ┌───────────────────────────────────┐ │
│ │ site:linkedin.com/posts ("we're   │ │ mono 12.5px, select-all,
│ │ hiring" OR "we are hiring" OR …)  │ │ overflow-wrap:anywhere
│ │ ("frontend engineer" OR …) …      │ │
│ └───────────────────────────────────┘ │
└───────────────────────────────────────┘
```

- **Wireframe, 1280px** (from lg the picker (`w-64`) and the fact list share a row; group rows use the EPIC-0005 md grid, label column `minmax(0,20rem)` + links column; the query block spans the row):

```
Hiring search links                                                             Change criteria
┌ ⓘ Search hints for LinkedIn and Google. Results include posts that don't fit, and Eve can't  ┐
│   check pay, hours or sponsorship. Have Eve check a real job                                 │
└──────────────────────────────────────────────────────────────────────────────────────────────┘
Role family                     Titles   "frontend engineer", "frontend developer", "front-end engineer"
[ Frontend             ▾ ]      Any of   remote, relocation, visa sponsorship
───────────────────────────────────────────────────────────────────────────────────────────────
GROUP 1 OF 2
React, TypeScript, Next.js, NestJS,    [LinkedIn posts ↗] [Google posts ↗]
Node.js, GraphQL, Tailwind CSS, Vite   ▸ Google Alerts query
───────────────────────────────────────────────────────────────────────────────────────────────
```

No technologies (AC 3.3), 375px:

```
│ ┌ ⓘ No frameworks or technologies ──┐ │ C-HP-ANYTECH-NOTE
│ │ saved, so links match any stack.  │ │
│ │ Add job criteria                  │ │ C-HP-ANYTECH-NOTE-LINK
│ └───────────────────────────────────┘ │
│ Any technology                        │ C-HP-GROUP-ANY
│ [LinkedIn posts ↗] [Google posts ↗]   │
│ ▸ Google Alerts query                 │
```

No family with phrases (AC 3.7), 375px (from sm the `QuietEmpty` is a row: icon, text, action):

```
┌───────────────────────────────────────┐
│ Hiring search links                   │
│ ┌───────────────────────────────────┐ │
│ │ (💼)                              │ │ BriefcaseBusiness
│ │ No role family to search for      │ │ C-HP-NOFAMILY-TITLE
│ │ Choose a target Role family other │ │ C-HP-NOFAMILY-BODY
│ │ than Other in your job criteria.  │ │
│ │ [ Choose role families ]          │ │ C-HP-NOFAMILY-ACTION (outline)
│ └───────────────────────────────────┘ │
└───────────────────────────────────────┘
```

(Strings in wireframes are placeholders; the copy deck is authoritative.)

#### B2. Check this job (`#check-this-job`) — Phase 2

- **Goal**: have Eve check a real job found through a hiring post.
- **Primary action**: `C-HP-CHECK-SUBMIT`, filled (the view's one primary).
- **Reading order**: `C-HP-CHECK-TITLE`; `C-HP-CHECK-HELP`; field + submit; then one of: field error, LinkedIn warning (`C-HP-LI-WARN`, `C-HP-LI-WARN-SEND`), result line (`C-HP-CHECK-CREATED` + status badge + `C-HP-CHECK-VIEW`), or `C-LINK-2` + "View it"; pause help line when shown.
- **Disclosure**: none. Rules and pauses are explained where they already live (posting detail, pause banner).
- **Width**: form column `max-w-xl`, as `AddJobLink`, at every width.
- **Wireframe, 375px, idle**:

```
┌───────────────────────────────────────┐
│ Check this job                        │ C-HP-CHECK-TITLE
│ Paste the employer's application link │ C-HP-CHECK-HELP
│ from the post, not the LinkedIn link. │
│ Eve checks it with your usual rules.  │
│ ┌───────────────────────────────────┐ │
│ │ 🔗 https://          [Check link] │ │ C-HP-CHECK-SUBMIT (filled)
│ └───────────────────────────────────┘ │
└───────────────────────────────────────┘
```

LinkedIn warning:

```
│ ┌───────────────────────────────────┐ │
│ │ 🔗 https://www.linkedin.com/posts…│ │ value kept, not aria-invalid
│ │                      [Check link] │ │
│ └───────────────────────────────────┘ │
│ ┌ ⚠ Eve can't read LinkedIn, so this ┐ │ C-HP-LI-WARN
│ │ link is saved as not supported.   │ │ (Alert default, TriangleAlert)
│ │ Paste the employer's application  │ │
│ │ link if the post has one.         │ │
│ │ [ Check it anyway ]               │ │ C-HP-LI-WARN-SEND (outline sm)
│ └───────────────────────────────────┘ │
```

Created:

```
│ ┌───────────────────────────────────┐ │
│ │ 🔗 https://          [Check link] │ │ cleared
│ └───────────────────────────────────┘ │
│ Job saved. (◌ Checking) View posting  │ C-HP-CHECK-CREATED, PostingStatusBadge, C-HP-CHECK-VIEW
```

- **1280px**: same; the column stays 576px wide at the left of the content column.

#### B3. Hiring Alert feeds (`#hiring-alert-feeds`) — Phase 3

- **Goal**: let Eve collect hiring posts from the Candidate's Google Alerts feeds.
- **Primary action**: none filled; `C-HP-FEED-ADD` is outline (Frame rule).
- **Reading order**: `C-HP-FEEDS-SEC-TITLE`; `C-HP-FEEDS-DESC`; `C-HP-PAUSED` when paused; verification-missing panel or `C-HP-VERIFY-DONE`; when verified: `C-HP-FEEDS-TITLE` + `C-HP-FEEDS-COUNT`, `C-SP-FEEDS-CHANGE-HELP`, rows or `C-HP-FEEDS-NONE`, form.
- **Disclosure**: query strings live in Hiring search links; `C-HP-FEED-URL-HELP` points there.
- **Wireframe, 375px, verification not recorded**:

```
┌───────────────────────────────────────┐
│ Hiring Alert feeds                    │ C-HP-FEEDS-SEC-TITLE
│ Eve reads these feeds at 02:00, 08:00,│ C-HP-FEEDS-DESC
│ 14:00 and 20:00 WAT, apart from your  │
│ Stack posts feeds.                    │
│ ┌───────────────────────────────────┐ │
│ │ (🛡?)                              │ │ ShieldQuestionMark
│ │ Not available yet                 │ │ C-HP-VERIFY-MISSING-TITLE
│ │ The Operator hasn't confirmed that│ │ C-HP-VERIFY-MISSING-BODY
│ │ Eve may read Google Alerts feeds. │ │
│ │ [ Record it under Stack posts ]   │ │ C-HP-VERIFY-MISSING-ACTION (Operator only)
│ └───────────────────────────────────┘ │
└───────────────────────────────────────┘
```

- **Wireframe, 375px, verified, at the limit**:

```
┌───────────────────────────────────────┐
│ Hiring Alert feeds                    │
│ Eve reads these feeds at 02:00, …     │
│ 🛡✓ Permitted use recorded 21 Oct 2026 │ C-HP-VERIFY-DONE
│ ───────────────────────────────────── │
│ Your hiring feeds            10 of 10 │ C-HP-FEEDS-TITLE, C-HP-FEEDS-COUNT
│ ⓘ To change a feed's URL, remove it   │ C-SP-FEEDS-CHANGE-HELP (reuse)
│ and add the new one.                  │
│ ───────────────────────────────────── │
│ Frontend hiring           [🗑 Remove] │ FeedRow
│ …482913                               │
│ 🕓 Last read 24 Oct 2026, 14:00 WAT   │
│ ───────────────────────────────────── │
│ … 9 more rows                         │
│ ───────────────────────────────────── │
│ Feed URL                              │
│ [ https://www.google.com/alerts/fe… ] │
│ (!) You can have 10 hiring feeds.     │ C-HP-FEED-ERR-LIMIT
│ Remove one to add another.            │
│ The RSS link of an alert made from a  │ C-HP-FEED-URL-HELP
│ hiring query above.                   │
│ Label (optional)                      │
│ [                                   ] │
│ Shown in the list and email.          │
│ [          Add hiring feed          ] │ C-HP-FEED-ADD (outline, full width <640)
└───────────────────────────────────────┘
```

- **1280px**: as EPIC-0005 B2 at 1280: rows in a three-column grid; URL, Label and Add on one row; the verified line on one line; the missing panel as a `QuietEmpty` row.

#### B4. Hiring posts (`#hiring-posts`) — Phase 3

- **Goal**: choose which hiring post to follow up, knowing Eve has not checked it.
- **Primary action**: none filled; per-row `C-HP-ROW-CHECK` (outline).
- **Reading order**: `C-HP-POSTS-TITLE`; `C-HP-POSTS-DESC`; rows (title + kind + `C-HP-NOTCHECKED`; snippet; meta; `C-HP-ROW-CHECK`; panel when open); pagination; or an empty state.
- **Row line exception** (budget 3): at 375 a row reaches title 2 + snippet 2 + meta 1–2 + action 1 = up to 7 lines; at 1280 the action moves to the right column, so 4–5. Reason: AC 7.4 requires title, date, technologies, a 2-line snippet at 375px, source and the not-checked label, and AC 8.1 the row action. EPIC-0005 D-E5-7 approved the same snippet rule. Clamps cap each part. Product-owner confirmation asked in Open question 1.
- **Wireframe, 375px**:

```
┌───────────────────────────────────────┐
│ Hiring posts                          │ C-HP-POSTS-TITLE
│ LinkedIn posts from your hiring feeds,│ C-HP-POSTS-DESC
│ newest first. Eve hasn't checked them.│
│ ───────────────────────────────────── │
│ We're hiring a Senior Frontend        │ title link, clamp 2
│ Engineer (remote, EU) ↗               │
│ (◻ Post) (⬚ Unchecked lead)           │ C-SP-KIND-POST, C-HP-NOTCHECKED
│ Join our team building React and      │ snippet, clamp 2
│ TypeScript tools for logistics…       │
│ 📅 Posted 24 Oct 2026 · (React)       │ C-SP-POSTED, chips
│ (TypeScript) · ⌁ from Frontend hiring │ C-SP-SOURCE
│ [☑ Check this job]                    │ C-HP-ROW-CHECK (outline sm)
│ ───────────────────────────────────── │
│ Now hiring: tech lead ↗               │
│ (◻ Post) (⬚ Unchecked lead)           │
│ …                                     │
│ [☑ Check this job]          expanded  │
│ ┌───────────────────────────────────┐ │ panel, SectionNote inset
│ │ Paste the application link from   │ │ C-HP-ROW-HELP
│ │ this post.                        │ │
│ │ [🔗 https://        ][Check link] │ │ outline submit
│ │                          [Close]  │ │ C-HP-ROW-CLOSE (ghost)
│ └───────────────────────────────────┘ │
│ ───────────────────────────────────── │
│ Page 1 of 3                           │
│ [‹ Previous]            [Next ›]      │
└───────────────────────────────────────┘
```

- **Wireframe, 1280px** (row grid `minmax(0,1fr) auto`; action top-aligned on the right; an open panel spans both columns under the row, field column `max-w-xl`):

```
Hiring posts
LinkedIn posts from your hiring feeds, newest first. Eve hasn't checked them.
───────────────────────────────────────────────────────────────────────────────────────────────
We're hiring a Senior Frontend Engineer (remote, EU) ↗ (◻ Post) (⬚ Unchecked lead)  [☑ Check this job]
Join our team building React and TypeScript tools for logistics teams across…
📅 Posted 24 Oct 2026 · (React) (TypeScript) · ⌁ from Frontend hiring
───────────────────────────────────────────────────────────────────────────────────────────────
Page 1 of 3                                                             [‹ Previous] [Next ›]
```

Empty, feeds registered:

```
│ ┌───────────────────────────────────┐ │
│ │ (🕓)                              │ │ Clock
│ │ No hiring posts yet               │ │ C-HP-POSTS-EMPTY-WAITING-TITLE
│ │ Eve reads your hiring feeds at    │ │ C-HP-POSTS-EMPTY-WAITING-BODY
│ │ 02:00, 08:00, 14:00 and 20:00 WAT.│ │
│ └───────────────────────────────────┘ │
```

#### B5. Daily summary email: hiring parts of the Stack posts section

Existing block model and the EPIC-0005 label-plus-inline-links block; no new email kind or schedule (AC 4.1). One column, 600px; HTML and text carry the same content.

```
Stack posts                                          existing heading
… existing search links (EPIC-0005) …
Hiring search links                                  p, strong    C-HP-EMAIL-LINKS-TITLE
For Frontend roles. Search hints only: Eve can't     p            C-HP-EMAIL-LINKS-INTRO {family}
check pay, hours or sponsorship.
React, TypeScript, Next.js, NestJS, …                group label  C-SP-GROUP-LABEL / C-HP-GROUP-ANY
LinkedIn posts · Google posts                        inline links C-HP-LINK-LI, C-HP-LINK-G
Playwright, AWS
LinkedIn posts · Google posts
Other role families                                  link → {base}/stack-posts?view=hiring  C-HP-EMAIL-OTHER
… existing new posts and failed feeds (EPIC-0005) …
New hiring posts (12)                                p            C-HP-EMAIL-POSTS-TITLE
We're hiring a Senior Frontend Engineer…             link → canonical URL
Posted 24 Oct 2026 · React, TypeScript · Unchecked   line         C-HP-EMAIL-POST-META (C-HP-NOTCHECKED)
… up to 10, newest first, no snippet
2 more on the Hiring view                            link → {base}/stack-posts?view=hiring#hiring-posts  C-HP-EMAIL-MORE
Hiring Alert feeds that failed                       p            C-HP-EMAIL-FAIL-TITLE
Frontend hiring (…482913): Not a feed                line         C-HP-EMAIL-FAIL-LINE (C-SP-FAIL-*)
```

| Condition | Part shows | AC |
|---|---|---|
| No target family with phrases | `C-HP-EMAIL-NOFAMILY` + link `C-HP-EMAIL-NOFAMILY-LINK` → `{base}/settings#job-criteria`, instead of intro and groups | 4.2 |
| Exactly one eligible family | `C-HP-EMAIL-OTHER` omitted | 4.1 |
| Both technology lists empty | One group labelled `C-HP-GROUP-ANY` | 3.3 |
| Not verified | Hiring links part only; no hiring posts part, no hiring count | 9.1, 9.2 |
| Verified, 0 new hiring posts | `C-HP-EMAIL-NONE-NEW` | 9.1 |
| More than 10 new | 10 posts, then `C-HP-EMAIL-MORE` with the remaining count | 9.1 |
| No failing hiring feed | failures part omitted | 9.1 |
| Empty title | reuse `C-SP-UNTITLED-POST` / `-ARTICLE` | 7.1 |

- The family named is the first target family with phrases in EPIC-0006 order (D6).
- No query strings in email (AC 4.1). LinkedIn and Google links carry `target="_blank" rel="noopener noreferrer"`.
- Titles, labels and reasons go through `untrusted()` and caps. Failing feeds show name and mask, never the URL.
- Plain-text summary line adds `C-HP-EMAIL-SUMMARY-COUNT` after the Stack posts count, verified only (AC 9.2); the text part's last line (`C-SP-EMAIL-TEXT-SUMMARY`) matches it.

### Screen and component inventory

| Screen/Component | Purpose | Key elements | Reuse |
|---|---|---|---|
| `StackPostsPage` (edit) | Page with two views | `Tabs variant="line"`, two `TabsContent`, `view`/`family`/`page` params | Extended; Stack posts panel unchanged |
| View tabs | Switch views | `TabsList`, `TabsTrigger` | Reused (`/postings` pattern) |
| `HiringSearchLinksSection` (new, `components/stack-search-links`) | Phase 1 links | `Section`, hint `SectionNote`, picker, fact `dl`, group rows, `QuietEmpty` | New |
| Search group row, query block, `CopyButton` | One group | label, `ExternalButton`s, `Collapsible`, mono block, Copy | Reused by extraction from `SearchLinksSection` (takes a list of links and of queries: EPIC-0005 3 + 2, Hiring 2 + 1). No visual change to Stack posts |
| Role family picker | One family | `FieldLabel`, `NativeSelect`, or static line | Reused (`NativeSelect`, `roleFamilyLabel`) |
| Search-hint statement | AC 1.4 | `SectionNote` + `Info` + in-page link | Reused (`SectionNote`) |
| `PasteJobLinkForm` (extracted from `AddJobLink`) | Shared paste field and outcomes | `InputGroup`, `FieldError`, existing-posting line, help line, `usePasteJobLink` | Reused by extraction. `AddJobLink` = `Section` + this form with today's title and help, so Home and `/postings` render unchanged. Options: help text, LinkedIn warning (off by default), created result line (off by default), submit variant |
| LinkedIn warning panel | D7 | `Alert` default, `TriangleAlert`, outline button | New composition of built parts |
| Created result line | AC 5.3 | text, `PostingStatusBadge`, `Link` | New composition; badge reused |
| `CheckThisJobSection` (new, `features/paste-job-link`) | Phase 2 | `Section` + `PasteJobLinkForm` | New, thin |
| `HiringAlertFeedsSection` (new, `features/manage-alert-feeds`) | Phase 3 setup | description, pause note, verification state, rows, form | New section; `FeedRow`, `RegisterFeedForm`, `ConfirmDialog` reused, parametrised by feed kind, copy and submit variant |
| Verification-missing panel | AC 6.3 | `QuietEmpty`, Operator-only link | Reused (`QuietEmpty`) |
| Verification-recorded line | AC 6.3 | `ShieldCheck` + text | New, one line |
| `HiringPostList` (new, `components/stack-post-list`) | Phase 3 list | row parts + not-checked badge + action + panel | New; Frontend adds `badges` and `action` slots to the built row rather than copying it |
| Not-checked badge | AC 7.4 | `Badge outline` + `MessageSquareDashed` | New use; differs in words and icon from EPIC-0006 "Not checked yet" (`CircleDotDashed`) and `TechnologiesNotCheckedBadge` |
| Row Check panel | AC 8.1 | inset fill, helper, `PasteJobLinkForm`, Close | New composition |
| Pagination | Paging | `StackPostPagination` with `view=hiring` | Reused |
| `ConfirmDialog` | Remove hiring feed | `OverlayHeader` title + close, divider, body, actions | Reused (EPIC-0001 D13) |
| `HiringSkeleton` (`page-skeletons`) | Loading | per shipped section | New; reuses `SearchLinksBodySkeleton`, `AlertFeedsBodySkeleton`, `PostsBodySkeleton` shapes |
| Section load error | Query failure | `LoadErrorAlert` per section | Reused |
| Email parts | Daily summary | p, label-plus-inline-links, link, lines | Reused blocks |

No new `shared/ui` primitive, token, colour or typeface. Counts: reused as built 10 (`Tabs`, `NativeSelect`, `SectionNote`, `QuietEmpty`, `PostingStatusBadge`, `StackPostPagination`, `ConfirmDialog` + `OverlayHeader`, `LoadErrorAlert`, `ExternalButton`, email blocks); reused by extraction or parametrisation 5 (search group row with `CopyButton`, `PasteJobLinkForm`, `FeedRow`, `RegisterFeedForm`, Stack post row); new compositions 10 (`HiringSearchLinksSection`, `CheckThisJobSection`, LinkedIn warning, created result line, `HiringAlertFeedsSection`, verification-recorded line, `HiringPostList`, not-checked badge, row Check panel, `HiringSkeleton`).

Icons (Lucide 1.58, each confirmed in the installed exports): reused `Info`, `ExternalLink`, `ChevronDown`, `Copy`, `Check`, `CircleAlert`, `CirclePause`, `ShieldQuestionMark`, `ShieldCheck`, `CircleX`, `Clock`, `Rss`, `CalendarDays`, `MessageSquare`, `FileText`, `Trash2`, `Link2`, `ChevronLeft`, `ChevronRight`; new here `BriefcaseBusiness`, `TriangleAlert`, `MessageSquareDashed`, `ClipboardCheck`. Rule as EPIC-0005: icons on status, empty states and row-repeating facts and actions; none on section titles, labels or helpers. All `aria-hidden`.

### Feedback matrix

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Hiring view loading | skeleton per section | neutral | — | — | — | wait |
| A section fails to load | alert panel in that section | destructive | strong | `CircleAlert` | reuse C-ERR-1 | Try again |
| Family switched | groups re-render; polite live text | neutral | plain | — | C-HP-LIVE-FAMILY | — |
| No family with phrases | empty state | neutral | plain | `BriefcaseBusiness` | C-HP-NOFAMILY-* | Choose role families |
| No technologies | note + one any-technology group | neutral | plain | `Info` | C-HP-ANYTECH-NOTE, C-HP-GROUP-ANY | Add job criteria |
| No hint terms | hint fact omitted | — | — | — | — | — |
| Query copied | label swap + polite text | success | plain | `Check` | C-SP-COPIED, C-HP-LIVE-COPIED | — |
| Copy refused | inline under block, text selected | destructive | strong | `CircleAlert` | reuse C-SP-COPY-ERR | Ctrl/Cmd+C |
| Paste empty | inline field error, focus | destructive | strong | `CircleAlert` | reuse C-VAL-LINK-1 | paste a link |
| Paste invalid | inline field error, focus | destructive | strong | `CircleAlert` | reuse C-VAL-LINK-2 | fix the link |
| Paste linkedin.com host | inline warning panel, not sent | warning | outline | `TriangleAlert` | C-HP-LI-WARN | paste the application link, or C-HP-LI-WARN-SEND |
| Paste sending | spinner, read-only | neutral | outline | spinner | reuse "Checking…" | wait |
| Paste: new posting | toast + result line with status and link | success | plain | toast; status badge | reuse C-LINK-1 (C-LINK-5 to 7 where built); C-HP-CHECK-CREATED, C-HP-CHECK-VIEW | View posting |
| Paste: already stored | inline line + link | neutral | plain | — | reuse C-LINK-2 | View it |
| Paste: 5xx, network, other refusal | toast, input kept | destructive | strong | toast | reuse C-ERR-2 | try again |
| Paste during a pause | help line + toast variants | neutral | outline | — | reuse C-LINK-5 to 7, 9, 9a | — |
| Verification not recorded | empty state (feeds and posts) | neutral | plain | `ShieldQuestionMark` | C-HP-VERIFY-MISSING-*, C-HP-POSTS-EMPTY-UNVERIFIED-* | Operator: record under Stack posts; others: none |
| Verification recorded | plain line | success | plain | `ShieldCheck` | C-HP-VERIFY-DONE | — |
| Global pause | note | neutral | outline | `CirclePause` | C-HP-PAUSED | Resume in the banner |
| 11th hiring feed | inline under URL | destructive | strong | `CircleAlert` | C-HP-FEED-ERR-LIMIT | remove one |
| Wrong URL format | inline, focus | destructive | strong | `CircleAlert` | reuse C-SP-FEED-URL-ERR-FORMAT | paste the RSS link |
| Duplicate in hiring list | inline | destructive | strong | `CircleAlert` | reuse C-SP-FEED-URL-ERR-DUP | — |
| Already a Stack posts feed | inline under URL | destructive | strong | `CircleAlert` | C-HP-FEED-ERR-OTHER-LIST | use another alert, or remove it from Stack posts |
| Label characters / length | inline under label | destructive | strong | `CircleAlert` | reuse C-SP-FEED-LABEL-ERR-CHARS / -LONG | retype / shorten |
| Registration fetch running | spinner, read-only | neutral | outline | spinner | reuse C-SP-FEED-CHECKING | wait |
| Fetch refused, 6 reasons | inline under URL, focus | destructive | strong | `CircleAlert` | reuse C-SP-FEED-ERR-* | per reason |
| Register 503 lock timeout | form alert | destructive | strong | `CircleAlert` | reuse C-SP-FEED-ERR-BUSY | press Add again |
| Register other 4xx | form alert | destructive | strong | `CircleAlert` | reuse C-SP-ERR-API | act, retry |
| Register 5xx / network | form alert | destructive | strong | `CircleAlert` | reuse C-SP-FEED-ERR-NET | retry |
| Hiring feed added | toast; row appears | success | plain | toast | C-HP-FEED-ADDED | — |
| Feed reading / failing | line / badge + reason | neutral / destructive | plain / strong | `Clock` / `CircleX` | reuse C-SP-FEED-LASTREAD, C-SP-FEED-FAILING, C-SP-FAIL-* | check the alert in Google |
| Remove requested | confirmation dialog | destructive | strong | — | C-HP-REMOVE-TITLE, C-HP-REMOVE-BODY | Cancel |
| Hiring feed removed | toast; row leaves | success | plain | toast | C-HP-REMOVE-DONE | — |
| Remove failed | alert in dialog | destructive | strong | `CircleAlert` | reuse C-SP-ERR-API / C-SP-REMOVE-ERR-NET | retry |
| Every Hiring post | status label | neutral | outline | `MessageSquareDashed` | C-HP-NOTCHECKED | Check this job |
| Row panel opened | inline disclosure, focus to field | neutral | — | — | C-HP-ROW-HELP | — |
| Row panel outcomes | as the paste rows above, inside the panel | — | — | — | same | same |
| Posts empty: no feeds / waiting | empty state | neutral | plain | `Rss` / `Clock` | C-HP-POSTS-EMPTY-NOFEEDS-*, -WAITING-* | go to hiring queries / — |
| Page change | old rows `aria-busy`, focus to heading | neutral | — | — | reuse C-SP-PAGE-STATUS | — |
| 401 | redirect to sign-in | — | — | — | reuse C-AUTH-2 | sign in |

Error routing: EPIC-0004 r1, as EPIC-0005 (400 with field → field; other 4xx message verbatim; 5xx, network or 4xx without message → the fixed retry slot; 5xx text never shown). The paste form keeps its existing routing, so both paste forms behave the same (AC 5.6).

### Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Hiring post not checked | outline | neutral | `MessageSquareDashed` | On every row; a caveat, not a failure. Outline rather than plain so it is not overlooked (PRD risk "false sense of vetting"). Dashed glyph reads "not verified" and differs from EPIC-0006 `CircleDotDashed` |
| LinkedIn link warning | outline | warning | `TriangleAlert` | Probably the wrong link, but allowed (D7); nothing fails, so not destructive |
| Verification missing (Hiring view) | plain | neutral | `ShieldQuestionMark` | Only the Operator can act; plain avoids asking the Candidate to do something they cannot |
| Verification recorded | plain | success | `ShieldCheck` | Settled fact |
| Hiring feed reading / failing / paused | as EPIC-0005 | | | Same feed model |
| Posting status after paste | per `PostingStatusBadge` | | | Existing posting statuses |
| Kind (Post / Article) | plain | neutral outline | `MessageSquare` / `FileText` | Classification (reuse) |

### Copy slots

**Copywriter runs: yes.** This change adds user-visible strings: 87 new `C-HP-*` slots below. Rows under "Reused keys" are existing strings that keep their text.

Budgets are in words unless "ch" (characters). `{}` are variables. Last column: PRD AC (Gherkin not yet written). Hard rule from AC 7.4: `C-HP-NOTCHECKED` must not reuse EPIC-0006's "Not checked yet" wording, nor the "Not checked" technologies badge.

| ID | Screen/Component | Situation | Condition | Intent | Budget | PRD AC |
|---|---|---|---|---|---|---|
| C-HP-VIEW-STACK | View tab | always | — | Names the practitioner view, matching the page name | 2 / 16 ch | 1.1 |
| C-HP-VIEW-HIRING | View tab | always | — | Names the hiring view | 1 / 12 ch | 1.1 |
| C-HP-VIEWS-SR | Tablist name | always | — | What the tabs switch between | 3 | 1.3 |
| C-HP-DOC-TITLE | Document title | `view=hiring` | — | Hiring view of Stack posts, distinct in browser tabs | 4 / 32 ch | 1.1 |
| C-HP-LINKS-TITLE | Section h2 | Phase 1 | — | Hiring search links | 3 | 1.2 |
| C-HP-LINKS-EDIT | Section action | ≥ 1 family | — | Go to Job criteria, where families and stack are set | 2 / 20 ch | 3.8 |
| C-HP-HINT | Hint note | ≥ 1 family | — | Search hints for LinkedIn and Google; results include posts that don't fit; Eve can't check pay, hours or sponsorship from a search or post | 25 | 1.4 |
| C-HP-HINT-LINK | Link ending the hint | Phase 2 shipped | — | Have Eve check a real job (jumps to Check this job) | 6 | 1.4 |
| C-HP-FAMILY-LABEL | Select label | ≥ 2 families | — | Role family | 2 | 2.2 |
| C-HP-FAMILY-SINGLE | Static line | 1 family | {family} | Names the one family searched | 5 | 2.2 |
| C-HP-LIVE-FAMILY | Live region | family changed | {family} | Links now search for {family} roles | 7 | 1.3 |
| C-HP-TITLES-LABEL | Fact label | ≥ 1 family | — | Job titles the search looks for | 2 / 14 ch | 2.1 |
| C-HP-TITLES-VALUE | Fact value | ≥ 1 family | {phrases} | Fixed form: the family's phrases, each quoted, joined by ", "; nothing added | — | 2.1 |
| C-HP-HINTS-LABEL | Fact label | ≥ 1 hint term | — | The search also asks for any one of these words | 3 / 14 ch | 2.5 |
| C-HP-HINTS-VALUE | Fact value | ≥ 1 hint term | {terms} | Fixed form: hint terms in AC 2.5 order, joined by ", " | — | 2.5 |
| C-HP-GROUP-ANY | Group label (page, email) | both lists empty | — | This group has no technology filter | 2 | 3.3 |
| C-HP-ANYTECH-NOTE | Note | both lists empty | — | No frameworks or technologies saved, so links match any stack | 15 | 3.3 |
| C-HP-ANYTECH-NOTE-LINK | Note link | both lists empty | — | Add job criteria | 3 | 3.3 |
| C-HP-LINK-LI | Link (page, email) | per group | — | LinkedIn post search | 2 | 3.4, 4.1 |
| C-HP-LINK-G | Link (page, email) | per group | — | Google search of LinkedIn posts | 2 | 3.5, 4.1 |
| C-HP-LINK-LI-SR | Accessible name | per group | {family}, {group} | LinkedIn search + family + group + reuse C-SP-NEWTAB | 14 | 1.3 |
| C-HP-LINK-G-SR | Accessible name | per group | {family}, {group} | Google search + family + group + reuse C-SP-NEWTAB | 14 | 1.3 |
| C-HP-ALERTQ-TOGGLE | Disclosure | per group | — | Google Alerts query (one query) | 3 | 3.6 |
| C-HP-ALERTQ-TOGGLE-SR | Accessible name | per group | {group} | Adds the group so toggles differ | 8 | 1.3 |
| C-HP-ALERTQ-HOWTO | Disclosure body | before Phase 3 | — | Create an alert with this query and set "Deliver to" to "RSS feed". Keep Google's UI terms exact; promise nothing about Eve reading it | 20 | 3.6 |
| C-HP-ALERTQ-HOWTO-FEEDS | Disclosure body | Phase 3 shipped | — | As above, then add its feed URL under "Hiring Alert feeds" (exact section name, linked) | 25 | 3.6 |
| C-HP-ALERTQ-LABEL | Block label | expanded | — | Hiring query | 2 | 3.6 |
| C-HP-ALERTQ-BLOCK-SR | Block `aria-label` | expanded | {group} | Hiring query for {group} | 6 | 1.3 |
| C-HP-COPY-SR | Copy accessible name | per block | {group} | Copy hiring query for {group} | 8 | 1.3 |
| C-HP-LIVE-COPIED | Live region | after copy | — | Hiring query copied | 4 | 1.3 |
| C-HP-NOFAMILY-TITLE | Empty state | no family with phrases | — | No role family Eve can search for | 8 | 3.7 |
| C-HP-NOFAMILY-BODY | Empty state | same | — | Why: Other has no job titles; choose another target family in Job criteria | 18 | 3.7 |
| C-HP-NOFAMILY-ACTION | Empty link | same | — | Choose role families | 3 | 3.7 |
| C-HP-CHECK-TITLE | Section h2 | Phase 2 | — | Check this job (PRD name; keep it, the row action matches) | 4 | 5.1 |
| C-HP-CHECK-HELP | Description | Phase 2 | — | Paste the employer's application link from the post, not the LinkedIn post link; Eve checks it with your usual rules | 25 | 5.1 |
| C-HP-CHECK-URL-LABEL | sr-only label | field | — | Application link | 2 | 1.3 |
| C-HP-CHECK-CREATED | Result line | `created: true` | — | Job saved; its current status follows as a badge; no promise of eligibility | 5 | 5.3 |
| C-HP-CHECK-VIEW | Result link | `created: true` | — | Open the posting's detail page | 2 | 5.3 |
| C-HP-LI-WARN | Warning panel | linkedin.com host, unconfirmed | — | Eve can't read LinkedIn, so this link is saved as not supported; paste the employer's application link if the post has one | 25 | 5.5 |
| C-HP-LI-WARN-SEND | Outline button | warning shown | — | Send this link anyway | 3 | 5.5 |
| C-HP-FEEDS-SEC-TITLE | Section h2 | Phase 3 | — | Hiring Alert feeds (glossary term, exact) | fixed | 6.1 |
| C-HP-FEEDS-DESC | Description | Phase 3 | — | Eve reads these feeds at 02:00, 08:00, 14:00 and 20:00 WAT, never visits LinkedIn, and keeps them apart from Stack posts feeds | 25 | 6.1, 6.4 |
| C-HP-PAUSED | Note | global pause | — | Scheduled reads are paused; adding a feed still works; reads resume at the next scheduled time after you resume | 22 | 6.4 |
| C-HP-VERIFY-MISSING-TITLE | Empty state | no verification | — | Hiring feeds aren't available yet | 6 | 6.3 |
| C-HP-VERIFY-MISSING-BODY | Empty state | same | — | The Operator hasn't confirmed reading Google Alerts feeds is permitted; until then Eve reads none. Search links and Check this job still work | 25 | 6.3 |
| C-HP-VERIFY-MISSING-ACTION | Empty link | same, Operator only | — | Record it under Stack posts (goes to the verification row) | 5 | 6.3 |
| C-HP-VERIFY-DONE | Plain line | verified | {date} | Permitted use recorded on {date} (WAT); covers both feed lists | 8 | 6.3 |
| C-HP-FEEDS-TITLE | Subsection h3 | verified | — | Your hiring feeds | 3 | 6.1 |
| C-HP-FEEDS-COUNT | Counter | verified | {n} | "{n} of 10" | 3 | 6.2 |
| C-HP-FEEDS-NONE | Line | verified, 0 feeds | — | None added yet; create an alert from a hiring query above | 12 | 7.5 |
| C-HP-FEED-URL-HELP | Helper | form | — | The RSS link of an alert made from a hiring query in Hiring search links | 15 | 6.1 |
| C-HP-FEED-ADD | Outline button | form idle | — | Add hiring feed | 3 | 6.1 |
| C-HP-FEED-ERR-LIMIT | Field error | 11th feed | — | Names the limit of 10 hiring feeds; remove one to add another | 14 | 6.2 |
| C-HP-FEED-ERR-OTHER-LIST | Field error | URL is a Stack posts Alert feed | — | This feed is already under Stack posts Alert feeds (name that list); a feed can be in one list only | 18 | 6.1 |
| C-HP-FEED-FALLBACK-NAME | Row name, post source, email | no label | — | Fixed: "Hiring Alert feed"; mask follows as its own element | fixed | 6.4 |
| C-HP-FEED-ADDED | Toast | success | — | Hiring feed added; never the URL | 4 | 1.3 |
| C-HP-REMOVE-TITLE | Confirm title | open | — | Remove this hiring feed? | 6 | 6.4 |
| C-HP-REMOVE-BODY | Confirm body | open | {name}, {mask} | Names the feed; Eve stops reading it now; its posts stay until they age out; re-adding needs the RSS link from Google Alerts | 25 | 6.4 |
| C-HP-REMOVE-DONE | Toast | success | — | Hiring feed removed | 4 | 1.3 |
| C-HP-POSTS-TITLE | Section h2 | Phase 3 | — | Hiring posts (glossary term, exact) | fixed | 7.4 |
| C-HP-POSTS-DESC | Description | ≥ 1 post | — | LinkedIn posts from your hiring feeds, newest first; Eve hasn't checked them; use Check this job on one to have it checked | 25 | 7.4 |
| C-HP-NOTCHECKED | Row badge, email meta | every Hiring post | — | Eve has not checked this post against any rule. Must not be "Not checked yet" or "Not checked" | 2 / 16 ch | 7.4, 9.1 |
| C-HP-ROW-CHECK | Row button | every row | — | Check this job (same words as the section) | 3 | 8.1 |
| C-HP-ROW-CHECK-SR | Accessible name | every row | {title} | Check this job from {title} (untitled → reuse C-SP-UNTITLED-*) | 10 | 1.3 |
| C-HP-ROW-HELP | Panel helper | panel open | — | Paste the employer's application link from this post; Eve doesn't open the post | 15 | 8.1 |
| C-HP-ROW-URL-LABEL | sr-only label | panel open | {title} | Application link for {title} | 6 | 1.3 |
| C-HP-ROW-CLOSE | Ghost button | panel open | — | Close | 1 | 8.1 |
| C-HP-PAGE-NAV-SR | `nav` label | > 1 page | — | Hiring posts pages | 3 | 1.3 |
| C-HP-POSTS-EMPTY-UNVERIFIED-TITLE | Empty | no verification | — | Hiring posts start after the Operator confirms | 8 | 7.5 |
| C-HP-POSTS-EMPTY-UNVERIFIED-BODY | Empty | same | — | Until then Eve reads no hiring feeds; search links still work | 15 | 7.5 |
| C-HP-POSTS-EMPTY-NOFEEDS-TITLE | Empty | verified, 0 feeds, 0 posts | — | No hiring feeds yet | 6 | 7.5 |
| C-HP-POSTS-EMPTY-NOFEEDS-BODY | Empty | same | — | Create an alert from a hiring query, then add its feed URL under Hiring Alert feeds | 18 | 7.5 |
| C-HP-POSTS-EMPTY-NOFEEDS-ACTION | Empty link | same | — | Go to hiring queries | 4 | 3.6, 7.5 |
| C-HP-POSTS-EMPTY-WAITING-TITLE | Empty | feeds, 0 posts | — | No hiring posts yet | 5 | 7.5 |
| C-HP-POSTS-EMPTY-WAITING-BODY | Empty | same | — | Eve reads your hiring feeds at 02:00, 08:00, 14:00 and 20:00 WAT and keeps only LinkedIn posts and articles | 20 | 7.5 |
| C-HP-EMAIL-LINKS-TITLE | Email p | summary | — | Hiring search links | 3 | 4.1 |
| C-HP-EMAIL-LINKS-INTRO | Email p | ≥ 1 family | {family} | Names the family; search hints only; Eve can't check pay, hours or sponsorship | 20 | 4.1, 1.4 |
| C-HP-EMAIL-OTHER | Email link | ≥ 2 families | — | Other role families are on the Hiring view | 6 | 4.1 |
| C-HP-EMAIL-NOFAMILY | Email p | no family with phrases | — | Same meaning as C-HP-NOFAMILY-BODY | 18 | 4.2 |
| C-HP-EMAIL-NOFAMILY-LINK | Email link | same | — | Choose role families | 3 | 4.2 |
| C-HP-EMAIL-POSTS-TITLE | Email p | verified, ≥ 1 new | {n} | "New hiring posts ({n})", {n} = all new; no time window | 4 | 9.1 |
| C-HP-EMAIL-POST-META | Email line | per post | {date}, {techs} | "Posted {date} · {techs} · " + C-HP-NOTCHECKED; Found form when no date; date only when no tech | — | 9.1 |
| C-HP-EMAIL-MORE | Email link | > 10 new | {n} | "{n} more on the Hiring view" | 8 | 9.1 |
| C-HP-EMAIL-NONE-NEW | Email p | verified, 0 new | — | No new hiring posts; no time phrase | 5 | 9.1 |
| C-HP-EMAIL-FAIL-TITLE | Email p | ≥ 1 failing | — | Hiring Alert feeds that failed | 5 | 9.1 |
| C-HP-EMAIL-FAIL-LINE | Email line | per failing feed | {name}, {mask}, {reason} | "{name} ({mask}): {reason}" with reuse C-SP-FAIL-* | — | 9.1 |
| C-HP-EMAIL-SUMMARY-COUNT | Plain-text summary | verified | {n} | "{n} new hiring posts" after the Stack posts count; omitted when unverified | 4 | 9.2 |

Count check: 87 rows above, of which 11 are fixed or computed forms (`C-HP-TITLES-VALUE`, `C-HP-HINTS-VALUE`, `C-HP-FEEDS-SEC-TITLE`, `C-HP-POSTS-TITLE`, `C-HP-FEED-FALLBACK-NAME`, `C-HP-FEEDS-COUNT`, `C-HP-EMAIL-POSTS-TITLE`, `C-HP-EMAIL-POST-META`, `C-HP-EMAIL-MORE`, `C-HP-EMAIL-FAIL-LINE`, `C-HP-EMAIL-SUMMARY-COUNT`) that the Copywriter confirms rather than writes; 76 need words.

**Reused keys (text unchanged, no Copywriter work):** `C-SP-PAGE-TITLE`, `C-SP-NEWTAB`, `C-SP-GROUP-N`, `C-SP-GROUP-LABEL`, `C-SP-ALERTQ-OPEN`, `C-SP-COPY`, `C-SP-COPIED`, `C-SP-COPY-ERR`, `C-SP-FEEDS-CHANGE-HELP`, `C-SP-FEED-URL-LABEL`, `C-SP-FEED-URL-PLACEHOLDER`, `C-SP-FEED-LABEL-LABEL`, `C-SP-OPTIONAL`, `C-SP-FEED-LABEL-HELP`, `C-SP-FEED-CHECKING`, `C-SP-FEED-URL-ERR-FORMAT`, `C-SP-FEED-URL-ERR-DUP`, `C-SP-FEED-LABEL-ERR-CHARS`, `C-SP-FEED-LABEL-ERR-LONG`, `C-SP-FEED-ERR-*` (6 reasons, BUSY, NET), `C-SP-ERR-API`, `C-SP-FEED-MASKED`, `C-SP-FEED-LASTREAD`, `C-SP-FEED-FAILING`, `C-SP-FEED-FAIL-REASON`, `C-SP-FAIL-*`, `C-SP-FEED-REMOVE`, `C-SP-FEED-REMOVE-SR`, `C-SP-REMOVE-CONFIRM`, `C-SP-CANCEL`, `C-SP-REMOVE-ERR-NET`, `C-SP-KIND-POST`, `C-SP-KIND-ARTICLE`, `C-SP-UNTITLED-POST`, `C-SP-UNTITLED-ARTICLE`, `C-SP-POSTED`, `C-SP-FOUND`, `C-SP-TECH-SR`, `C-SP-TECH-MORE`, `C-SP-NO-TECH`, `C-SP-SOURCE`, `C-SP-SOURCE-REMOVED`, `C-SP-PAGE-PREV`, `C-SP-PAGE-NEXT`, `C-SP-PAGE-STATUS`, `C-SP-EMAIL-TEXT-SUMMARY`, `C-VAL-LINK-1`, `C-VAL-LINK-2`, `C-LINK-1`, `C-LINK-2` (+ "View it"), `C-LINK-5` to `C-LINK-7`, `C-LINK-9`, `C-LINK-9a`, "Check link" (aliased here as `C-HP-CHECK-SUBMIT`), "Checking…" (aliased as `C-HP-CHECK-PENDING`), `C-ERR-1`, `C-ERR-2`, `C-AUTH-2`, EPIC-0006 Role family labels and posting status badges.

### Interaction patterns

- **Loading.** Each Hiring section has its own query, skeleton and `LoadErrorAlert`; a slow posts query never hides the links or the paste field. Check this job needs no data and renders at once. The family picker renders with the links (both come from the same settings queries).
- **Empty.** First run for a typical Candidate: links with hints; Check this job ready; feeds "not available yet" until the Operator records verification; posts empty to match. Each empty state names one next step or says none is needed. No filters, so no zero-results state.
- **URL state.** `view` push; `family` replace; `page` push (links). Changing view drops `family` and `page`. Reload keeps all three.
- **Motion.** Tabs: built indicator, no panel animation (instant swap; content height differs a lot). Disclosure and row panel: height + opacity 180ms `cubic-bezier(0.25,1,0.5,1)`; chevron rotates with the disclosure. LinkedIn warning and result line: opacity 150ms in, none out. Feed rows: EPIC-0005 values. Button press and toasts: built. All off under reduced motion.
- **Real-time.** None. Refresh on load or window focus. Adding or removing a hiring feed invalidates hiring feeds and Hiring posts; a paste invalidates job postings (existing).
- **Destructive confirmation.** Remove hiring feed only (the URL cannot be shown again). Paste needs no confirmation; the LinkedIn warning is a one-step "send anyway", not a dialog, because the result is harmless and visible (PRD risk).
- **Unsaved input.** Switching views, families or pages discards a typed paste value without a prompt, as in Settings.

### Style decisions

**Per DESIGN.md.** No new tokens, colours, typefaces or `shared/ui` primitives. Hairline sections; rows not cards; one filled button per view; icon-plus-text badges; mono 12.5px for queries and masks; WAT dates with tabular figures; warning tone only on the LinkedIn panel icon (`--warning-text`), on the default muted `Alert` fill.

### Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Tabs | — | — | 2 tabs | unknown `view` | Stack posts selected; list scrolls horizontally if ever wider than 375 |
| Family select | "Solutions and customer engineering" (34 ch) | only Other → empty state | 12 families with phrases | stale `family=other` or removed family | Native select truncates in the closed control, full text in the list; stale value → first family |
| Titles fact | 3 phrases, ~60 ch | — | — | — | Wraps under its label; `dl` grid label column `auto` |
| Hints fact | 3 terms | no Job Preferences → row omitted | — | — | Wraps |
| Group label | 8 × 40-char terms | both lists empty → "any technology" group | 40 terms → 5 groups (or 10 at group size 4, D4) | — | Wraps fully; never truncated; 10 groups stay rows with hairlines |
| Terms `C#`, `C++`, `CI/CD` | — | — | — | — | Shown as entered; the builder encodes |
| Hiring query block | ~600 ch | — | — | — | Wraps inside the block; no horizontal scroll |
| Paste field | 2,048-ch URL | empty → C-VAL-LINK-1 | — | — | Input scrolls horizontally inside the field (native); warning and errors wrap |
| LinkedIn host detection | `https://LinkedIn.com/…`, `uk.linkedin.com`, `linkedin.com.evil.io` | — | — | — | Case-insensitive; host equals `linkedin.com` or ends with `.linkedin.com`; `linkedin.com.evil.io` gets no warning |
| Created result line | long status label | — | — | posting without status | Wraps; falls back to the link alone |
| Hiring feed name | 60 ch unbroken | no label → "Hiring Alert feed" + mask | 10 feeds | — | As EPIC-0005 feed row |
| Hiring post title | 300 ch, emoji, RTL | empty → C-SP-UNTITLED-* | — | — | Clamp 2, `dir="auto"`, wraps anywhere; badges wrap to the next line |
| Snippet | 1,000 ch | empty → line omitted | — | — | Clamp 2 at every width |
| Chips | 40-ch name | none → C-SP-NO-TECH | 40 matched | — | 4 chips then "+{n}" |
| Hiring posts list | — | three empty states | 2,000 posts = 40 pages | — | 50 per page |
| Row panel | — | — | 50 rows | — | One panel open at a time |
| Email | 10 groups (group size 4) | no family → explanation | 10 posts + "{n} more" | — | Same compact block per group |

### Accessibility requirements

- **Tabs.** `role="tablist"` named `C-HP-VIEWS-SR`; arrow keys move between tabs, activation selects (built `Tabs`, automatic activation as `/postings`). Each panel is `role="tabpanel"` labelled by its tab. On view change, focus stays on the tab.
- **Landmarks.** Each Hiring section is a `region` labelled by its h2. Check this job, Hiring Alert feeds and Hiring posts headings are focus targets (`tabIndex=-1`) for in-page links and page changes.
- **Tab order (Hiring view, all phases).** Tabs → Change criteria → hint link → family select → per group: LinkedIn, Google, Alerts toggle → (expanded) Open Google Alerts, Copy → paste field → Check link → (warning) Send anyway → (result) View posting → each feed Remove → feed URL → Label → Add hiring feed → per post: title link, Check this job → (panel) field, Check link, Close → Previous → Next.
- **Hint visibility.** The hint is the first content of its section, before the picker, so screen-reader and visual order both meet it before any link (AC 1.4).
- **Picker.** Native `select` with a visible `label for`; change announces via the polite region (`C-HP-LIVE-FAMILY`); no focus move.
- **External links.** LinkedIn and Google links have `target="_blank" rel="noopener noreferrer"`, visible `ExternalLink` icon (`aria-hidden`), sr-only `C-SP-NEWTAB`, and names that include family and group.
- **Paste form.** Label linked; help, error, warning and result linked by `aria-describedby`; `aria-invalid` only for real field errors (not the LinkedIn warning). Errors `role="alert"` with focus to the field; the LinkedIn panel `role="alert"` with focus kept in the field; result line `role="status"`. Submit `aria-busy` while sending.
- **Row panel.** Toggle has `aria-expanded` and `aria-controls`; opening moves focus to the field; Close and Escape return focus to the toggle. Panel field label names the post.
- **Not-checked label.** Text, not icon; read as part of the row (`li` name = title; the badge text follows in reading order).
- **Verification states.** Text carries the meaning; icons `aria-hidden`. Non-Operators get no inert control.
- **Dialogs.** `ConfirmDialog` with `OverlayHeader` (title only, close on the same row, divider); focus trapped; initial focus Cancel; Escape closes; focus returns per EPIC-0005 F5.
- **Contrast, targets, motion.** Built tokens (text ≥ 4.5:1); `--warning-text` on muted fill is AA per DESIGN.md. 24×24 minimum on fine pointers, 40–44px on coarse (paste field grows to 48px as built). Colour is never the only signal. Reduced motion removes animations.

### Responsive behavior

Tailwind sm 640, md 768, lg 1024; checked at 375 and 1280 (and 360, 768, 1024).

| Surface | < 640 (375) | 640–1023 | ≥ 1024 (1280) |
|---|---|---|---|
| Tabs | Full-width line list, left-aligned | Same | Same |
| Hint note | Full width, first in section | Same | Same |
| Picker + facts | Stacked; select full width | Select `w-64`, facts below | Select and facts side by side |
| Group rows | Label, links (wrap), toggle stacked | From md: label column 20rem + links column | Same; query block full row |
| Check this job | Field full width, button inside the group | `max-w-xl` | `max-w-xl`, left |
| Hiring feeds | As EPIC-0005 B2 at 375 (Add full width, outline) | Add auto width | Rows grid; one-row form |
| Hiring post rows | Clamp 2 + 2, meta wraps, action on its own line | Same | Action in right column; meta one line |
| Row panel | Full row width; field + Close stacked | Same | Spans row; field column `max-w-xl`; Close beside submit |
| Pagination | Status above, buttons spread | Status left, buttons right | Same |
| Email | One column, 600px; links wrap | — | — |

### Open design questions

1. **Hiring post row height.** Up to 7 lines at 375px (title 2, snippet 2, meta 1–2, action 1). EPIC-0005 D-E5-7 approved 5–6 for Stack posts; this adds the action line. Alternative: put Check this job as a ghost icon button at the end of the meta line (saves a line, but a weaker, icon-only target). Recommended: keep the visible outline button. Product owner to confirm.
2. **Filled button in the Hiring view.** This spec gives Check this job the only filled button and makes Add hiring feed outline, unlike Stack posts where Add feed is filled. Consistent across views would mean no filled button in Hiring Alert feeds anyway, so the only open point is whether the product owner wants Add hiring feed filled when Check this job is not on screen. Recommended: no; keep one rule per view.
3. **Pagination total.** Same as EPIC-0005 OQ2: `C-SP-PAGE-STATUS` needs a total count from the hiring posts endpoint, or falls back to "Page {page}". Architect decides.
4. **Who is "the Operator" in the UI.** `C-HP-VERIFY-MISSING-ACTION` is shown only to the Operator. The client needs a session field saying so. Architect confirms the field (the A1 session model).

### Blockers

- BLOCKER[architect]: Phase 3 needs (a) a machine-readable refusal code for "URL already registered as a Stack posts Alert feed" on the hiring-feed registration endpoint, distinct from the in-list duplicate, so the UI can show `C-HP-FEED-ERR-OTHER-LIST`; (b) the hiring-feed list response to carry the shared verification state and date (or the client reads the existing alert-feed verification endpoint); (c) an "is Operator" flag on the session for the Operator-only link (Open question 4); (d) total count on the hiring posts page (Open question 3). It blocks only Phase 3 Frontend wiring, not Copywriter, Phase 1 or Phase 2.

### TL;DR for downstream agents

- Stack posts gets line tabs "Stack posts" | "Hiring" (`?view=hiring`, push); the practitioner view is unchanged. Hiring sections in order: Hiring search links (Phase 1), Check this job (Phase 2, ships first per D3), Hiring Alert feeds and Hiring posts (Phase 3); unshipped parts render nothing.
- Phase 1: search-hint note first in the section (above every link at both widths), a native Role family select (`&family=`, replace, no request), a fact list showing the title phrases and hint terms the search adds, then EPIC-0005-style group rows with LinkedIn and Google links and one copyable Alerts query. Empty states for no family (only Other) and no technologies ("any technology" group).
- Phase 2: Check this job reuses an extracted `PasteJobLinkForm` (same endpoint, validation, toasts, `C-LINK-2`, pause help) and is the view's only filled button. linkedin.com hosts get an inline warning with "send anyway" (D7). A created posting shows a result line with its status badge and a link to the detail page.
- Phase 3: Hiring Alert feeds reuse `FeedRow` and `RegisterFeedForm` with their own "{n} of 10" (D5), outline Add, an "already under Stack posts" refusal, and a plain "not available yet" state when the Operator has not recorded the shared verification (Operator-only link to Stack posts). Hiring posts reuse the Stack post row plus an outline "not checked" badge (not EPIC-0006's wording) and a per-row Check this job that opens an empty inline paste panel. Email adds hiring links for the first target family (D6) and up to 10 new hiring posts.
- 87 new copy slots (`C-HP-*`): 76 for the Copywriter to write, 11 fixed or computed forms to confirm; many existing keys reused unchanged. Open: row height, filled-button rule, pagination total, Operator flag. BLOCKER[architect] for Phase 3 contract fields only.
