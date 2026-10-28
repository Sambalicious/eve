# EPIC-0008 Design Spec: Stack posts Alert feeds per Candidate

Inputs: `prd.md`, `overnight-decisions.md` (OD-1 to OD-7, plus the design rows OD-D1 to OD-D8 that this spec adds), `DESIGN.md`, EPIC-0007 `design-spec.r3.md` (H6, H6b, B3, B4 and the built components), EPIC-0005 `design-spec.r2.md` (F3, F6, B2, B3, B4), and the web code on `d0ac0b4` (`alert-feeds-section.tsx`, `hiring-alert-feeds-section.tsx`, `verify-alert-source-dialog.tsx`, `feed-list.ts`, `stack-posts-page.tsx`, `copy.ts`, `hiring-copy.ts`).

Scope: the Stack posts view of `/stack-posts` only: the `#alert-feeds` section, the permitted-use dialog with `list="stack"`, the `#posts` empty states and one new Posts note. The Hiring view, the Hiring dialog copy and every Hiring string are unchanged (PRD non-goal). The daily summary email has no copy change.

What changes, in one paragraph: the Stack posts Alert feeds section stops using the EPIC-0005 Job Sources "verification row" (source name, Verified badge, "Verified {date}: {basis}", filled Record verification button) and takes the EPIC-0007 Hiring pattern: a not-recorded panel with a Record action, or one recorded line with an Update button. The pattern is the same for every Candidate. No string names the Operator, an admin, another person, a shared record, or the Hiring list. One case is new to this epic: an invitee who registered feeds before the migration and has no record yet. They see the not-recorded panel and their saved feeds, which they can remove but not add to.

### UX flows

#### Prerequisites

- Signed in as any active Candidate, Operator or invitee. The page asks no role question, and nothing on it changes by role (D12, AC 1.1, 1.4).
- `GET /v1/stack-posts/alert-feeds` returns the session Candidate's own record as `verification`, or `null` (AC 1.5). The response shape is unchanged (OD-5).
- After the migration, the Operator has their copied record (OD-1). Every invitee starts with `verification === null` (OD-2). Some invitees may already have feeds (OD-7).

#### S1. Alert feeds section states (stories 1, 2; AC 1.1, 5.3, 5.4, 7.2)

1. Section `#alert-feeds`: heading reuse `C-SP-FEEDS-SEC-TITLE` (h2, `tabIndex=-1`), description reuse `C-SP-FEEDS-DESC`.
2. Global pause on: `SectionNote` with `CirclePause`, `C-SP-PAUSED` (changed: an invitee can't lift the global pause, so the note no longer says "after you resume automation"; mirrors `C-HP-PAUSED`). Cost-ceiling pause: nothing, as today.
3. While the feeds load, the built section skeleton holds the place. The not-recorded panel never flashes before the recorded line. On a load failure, the built `LoadErrorAlert` with Try again.
4. **Not recorded, no feeds** (`verification === null`, `feeds.length === 0`). This is every new invitee. `QuietEmpty` (`ShieldQuestionMark`, title `h3`): title `C-SP-VERIFY-MISSING-TITLE`, body `C-SP-VERIFY-MISSING-BODY`, and a **filled** button `C-SP-VERIFY-MISSING-ACTION` that opens S2 empty. No "Your feeds", no form: registration would only answer `409` (AC 2.1). The button is filled because the Stack posts view's one filled button is Add feed, and Add feed is absent in this state (EPIC-0005 frame rule; see OD-D1).
5. **Not recorded, with saved feeds** (`verification === null`, `feeds.length > 0`). This is an invitee who registered feeds before the migration (AC 5.4, OD-7). It shows the same panel, but with body `C-SP-VERIFY-MISSING-BODY-HASFEEDS` ({n} saved feeds, Eve doesn't read them until you record). Below a hairline comes "Your feeds" in a **read-only variant**: reuse `C-SP-FEEDS-TITLE` + reuse `C-SP-FEEDS-COUNT`, then the built `FeedRow`s with their Remove buttons. There is no `C-SP-FEEDS-CHANGE-HELP` and no `RegisterFeedForm`. Remove works as EPIC-0005 F5, because removal is allowed without a record. Rows show the built last-read line from registration time, and that is true. Rows never show Failing, because these feeds were never read. Reason for showing the feeds: hiding them would read as data loss. Showing them with no form makes it plain that recording is the step that turns them on (OD-D3).
6. **Recorded** (`verification !== null`; the Operator after migration, or anyone after S2). One plain line: `ShieldCheck` in `--success-text`, then `C-SP-VERIFY-RECORDED` ("…recorded {date}", from `verification.verifiedOn` through `formatWatDate`). On the same line follows an outline `sm` button `C-SP-VERIFY-UPDATE` (accessible name `C-SP-VERIFY-UPDATE-SR`) that opens S2 pre-filled. The basis is **not printed on the page**. It shows only in the dialog, to its author (AC 1.6). The section stays short, and it matches Hiring (OD-D2). Then the built "Your feeds" block, unchanged: count, `C-SP-FEEDS-CHANGE-HELP` when there is at least 1 feed, rows or `C-SP-FEEDS-NONE`, and the form with the **filled** `C-SP-FEED-ADD` (EPIC-0005 F4, F5 unchanged).
7. No state links to, or names, the Hiring view or its record. The two records are independent (OD-4, AC 6.2). The existing `C-SP-FEED-ERR-OTHER-LIST` field error (EPIC-0007 H6a) is a feed-URL clash, not a record dependency, and it stays.

#### S2. Record or update your permitted-use check (stories 1, 2; AC 1.1 to 1.4, 1.6)

1. Opened by `C-SP-VERIFY-MISSING-ACTION` (empty: date today in WAT, basis empty) or `C-SP-VERIFY-UPDATE` (pre-filled with `verifiedOn` and the stored basis).
2. Component: the built `VerifyAlertSourceDialog` with `list="stack"`. Layout, fields, validation, counter, initial focus on the date field, `OverlayHeader` and the N-7 layout are unchanged (EPIC-0007 H6b steps 1 to 5, 7 to 9). Only the `stack` entry of `FEED_LIST_COPY` changes: the title, a help line (it was `null`), the submit, the toast and the network error.
3. Header: `OverlayHeader`, title `C-SP-VERIFY-DIALOG-TITLE`, sr-only close "Close" (built `c.close`), divider, no description in the header.
4. Body: help line `C-SP-VERIFY-DIALOG-HELP` (new for Stack posts). It says this record is yours, it covers your Alert feeds on this view, Eve reads them only after it's saved, and only you see the basis. It names no one else and no other list. The help line is the dialog's `aria-describedby`. Then reuse `C-SP-VERIFY-DATE-LABEL` + `C-SP-REQUIRED`, reuse `C-SP-VERIFY-BASIS-LABEL`, `C-SP-VERIFY-BASIS-HELP`, `C-SP-VERIFY-BASIS-COUNT`. Footer: reuse `C-SP-CANCEL`, submit `C-SP-VERIFY-SUBMIT` (filled; the dialog is its own view), pending reuse `C-SP-SAVING`.
5. Validation: unchanged. All errors show at once and focus goes to the first invalid field: reuse `C-SP-VERIFY-DATE-ERR`, `-DATE-FUTURE`, `-BASIS-ERR`, `-BASIS-ERR-CHARS`, `-BASIS-LONG`. These now reach invitees too, because the 404 is gone (AC 1.4).
6. Success: the dialog closes, the toast `C-SP-VERIFY-SAVED` shows (same text for record and update), and the section re-reads `GET alert-feeds`. Posts refetches, so its empty state or note updates. Focus: after a first record, it goes to Feed URL (the next step). Use the built Hiring pattern: wait for the render that mounts the form, not a frame (P3-G-06). After an update, Cancel, Escape or close, focus returns to the opener. Last save wins.
7. Failure: a destructive `Alert` in the body above the footer. The input stays and focus moves to the alert. A 4xx with a message shows reuse `C-SP-ERR-API` verbatim. A 5xx, a network failure or a 4xx without a message shows `C-SP-VERIFY-ERR-NET`. A `401` goes to sign-in, as every write does. A `404 not_found` no longer occurs for any Candidate. If a stale server sends one, it falls into the 4xx-with-message branch, and nothing in the UI mentions roles.
8. The dialog is allowed during both pauses and shows no pause note. It has no delete control.
9. Defensive: if registration answers `409 alert_feeds_not_verified` (stale cache), the form alert shows the message (reuse `C-SP-ERR-API`), the input stays, and the feeds refetch. With no record, S1 step 4 or 5 replaces the form.

#### S3. Posts section (story 4; AC 5.4, 7.2)

1. Section `#posts`, unchanged rows and pagination (EPIC-0005 F6).
2. **Not recorded, posts exist** (new; only an invitee whose registration-time posts are still within retention). The list renders as today. Above the first row is a `SectionNote` with `ShieldQuestionMark`, `C-SP-POSTS-UNVERIFIED-NOTE`, and a ghost link reuse `C-SP-POSTS-EMPTY-UNVERIFIED-ACTION` → `#alert-feeds` (scrolls to the heading and focuses it). The note shows on every page of the list. Without it, a list that never grows looks broken (OD-D4).
3. Empty states, one `QuietEmpty`, in this order (built `PostsEmptyState`):
   - Not recorded (with or without saved feeds): `ShieldQuestionMark`, `C-SP-POSTS-EMPTY-UNVERIFIED-TITLE` (changed), `C-SP-POSTS-EMPTY-UNVERIFIED-BODY` (changed: no longer "then add a feed", which is wrong for an invitee who already has feeds; says Search links still work), and the link reuse `C-SP-POSTS-EMPTY-UNVERIFIED-ACTION` → `#alert-feeds`. A link, not a second Record button, keeps one Record control on the page.
   - Recorded, no feeds: `Rss`, reuse `C-SP-POSTS-EMPTY-NOFEEDS-TITLE`, `-BODY`.
   - Feeds, no posts: `Clock`, reuse `C-SP-POSTS-EMPTY-WAITING-TITLE`, `-BODY`.

#### S4. Daily summary email (story 5; AC 4.1, 4.2)

No layout or copy change. EPIC-0005 B4 and EPIC-0007 B5 stand. Implications for the builder and QA:

1. The Stack posts parts ("New Stack posts: {n}", "Failing Alert feeds", and the "{n} new Stack posts" count in the summary line) render when the **summary Candidate's own** Stack posts record exists. The Hiring parts render when their own Hiring record exists. The two are independent, so all four combinations are valid layouts and none needs new copy.
2. Without the Stack posts record, the parts are left out silently, as today. No "record your check" line is added to the email: the summary goes to the Operator only (PRD non-goal), and the dashboard carries the prompt.
3. After the migration, the Operator's email is identical to the one before it (OD-1). If the copy step found no Operator, the Stack posts parts disappear until they record. That is the PRD risk, and the release note covers it, not the email.
4. Search links are always built. No email string names the Operator or a shared record. Checked on `d0ac0b4`: `STACK_COPY` in `apps/api/src/notification/email-content.ts`. The Copywriter confirms this under AC 7.1. The code comment "shown only with the shared record" (line 386) is a code comment, not copy. The Backend updates it.

#### Most common failure paths

- An invitee opens Stack posts with feeds from before the migration → S1 step 5: the panel plus a read-only feed list, then Record and the next read picks them up (AC 5.4).
- The dialog refuses input (future date, blank or long basis, hidden characters) → field errors, input kept (S2 step 5).
- A network failure on save → alert in the dialog, Try again by resubmitting (S2 step 7).

### References

Mobbin MCP (web, standard mode) searched for a settings section that asks for a confirmation before a feed or connection is used. Results reviewed: Plane Connections, Replit Integrations, AirOps Integrations, Base Connected Apps, Dropbox Dash Connect, v0 GitHub settings. The Hiring section (EPIC-0007 B3) is the primary reference and is already built and verified.

| Screen | Reference | Adopt | Reject |
|---|---|---|---|
| Not-recorded panel | [v0 GitHub settings](https://mobbin.com/screens/5e93f06e-e846-4fa1-84bd-ef7c57b7a11f) | Icon, title, one-line reason and the action at the row end, inside the section | Bordered card (DESIGN.md: soft muted fill, no box) |
| Not-recorded panel | [Plane Connections](https://mobbin.com/screens/a3efaf75-6588-45ce-aedf-6c0db6b0936e) | Quiet one-row state inside the page column, no illustration | No action on the empty row |
| Not-recorded panel | [AirOps Integrations](https://mobbin.com/screens/30f97405-fbe7-477e-a1bc-6466b24818c1) | — | Large centred card with a duplicate "Add New" in the header: two primaries |
| Dialog | [Dropbox Dash Connect](https://mobbin.com/screens/37cf34e7-e798-403d-a8a3-e91bdebe7321) | Short "what this covers / who sees it" line before the action | Centred marketing layout, header description |
| Whole section | EPIC-0007 B3 Hiring Alert feeds (built) | Panel, recorded line + Update, dialog with `OverlayHeader`, focus rules | Outline Record (Hiring's filled button is Check this job; Stack posts has none in this state) |

### Screen blueprints

#### Frame

Unchanged: `/stack-posts`, Stack posts tab, `max-w-[1120px]`. **One filled button per view, Stack posts view:** `C-SP-VERIFY-MISSING-ACTION` when there is no record (no form exists), `C-SP-FEED-ADD` when recorded. Never both, because they never render together.

#### B1. Alert feeds (`#alert-feeds`)

- **Goal**: get Eve reading the Candidate's own Alert feeds.
- **Primary action**: `C-SP-VERIFY-MISSING-ACTION` (not recorded) or `C-SP-FEED-ADD` (recorded).
- **Reading order**: `C-SP-FEEDS-SEC-TITLE`; `C-SP-FEEDS-DESC`; `C-SP-PAUSED` when paused; then one of:
  - not recorded, no feeds: `C-SP-VERIFY-MISSING-TITLE`, `C-SP-VERIFY-MISSING-BODY`, `C-SP-VERIFY-MISSING-ACTION`;
  - not recorded, with feeds: `C-SP-VERIFY-MISSING-TITLE`, `C-SP-VERIFY-MISSING-BODY-HASFEEDS`, `C-SP-VERIFY-MISSING-ACTION`, then `C-SP-FEEDS-TITLE` + `C-SP-FEEDS-COUNT`, then rows (name, mask, last read, Remove);
  - recorded: `C-SP-VERIFY-RECORDED` + `C-SP-VERIFY-UPDATE`, then `C-SP-FEEDS-TITLE` + `C-SP-FEEDS-COUNT`, `C-SP-FEEDS-CHANGE-HELP`, rows or `C-SP-FEEDS-NONE`, then the form.
- **Disclosure**: the basis lives in the dialog behind Update. Query strings stay in Search links.
- **Wireframe, 375px, not recorded, no feeds** (every new invitee). Text in `{braces}` is placeholder wording for the deck. The deck wins.

```
┌───────────────────────────────────────┐
│ Alert feeds                           │ C-SP-FEEDS-SEC-TITLE (reuse)
│ Eve reads your Google Alerts feeds at │ C-SP-FEEDS-DESC (reuse)
│ 02:00, 08:00, 14:00 and 20:00 WAT. It │
│ never opens LinkedIn.                 │
│ ┌───────────────────────────────────┐ │ QuietEmpty (muted fill, no border)
│ │ (🛡?)                              │ │ ShieldQuestionMark
│ │ {You haven't recorded permitted   │ │ C-SP-VERIFY-MISSING-TITLE (h3)
│ │ use}                              │ │
│ │ {Eve reads your Alert feeds only  │ │ C-SP-VERIFY-MISSING-BODY
│ │ after you record that reading     │ │
│ │ them is permitted. Search links   │ │
│ │ still work.}                      │ │
│ │ [     {Record permitted use}    ] │ │ C-SP-VERIFY-MISSING-ACTION (filled,
│ └───────────────────────────────────┘ │  full width < 640px) → S2 empty
└───────────────────────────────────────┘
```

- **Wireframe, 375px, not recorded, with saved feeds** (invitee with feeds from before the migration):

```
┌───────────────────────────────────────┐
│ Alert feeds                           │
│ Eve reads your Google Alerts feeds …  │
│ ┌───────────────────────────────────┐ │
│ │ (🛡?)                              │ │
│ │ {You haven't recorded permitted   │ │ C-SP-VERIFY-MISSING-TITLE
│ │ use}                              │ │
│ │ {You have 3 saved feeds. Eve      │ │ C-SP-VERIFY-MISSING-BODY-HASFEEDS
│ │ doesn't read them until you record│ │  ({n} = feeds.length, 1 to 10)
│ │ that reading them is permitted.}  │ │
│ │ [     {Record permitted use}    ] │ │ C-SP-VERIFY-MISSING-ACTION (filled)
│ └───────────────────────────────────┘ │
│ ───────────────────────────────────── │
│ Your feeds                     3 of 10│ C-SP-FEEDS-TITLE, C-SP-FEEDS-COUNT (reuse)
│ ───────────────────────────────────── │ (no change help, no form)
│ React and TypeScript      [🗑 Remove] │ FeedRow (built)
│ …482913                               │
│ 🕓 Last read 18 Oct 2026, 11:42 WAT   │ registration-time read
│ ───────────────────────────────────── │
│ … 2 more rows                         │
└───────────────────────────────────────┘
```

- **Wireframe, 375px, recorded** (the Operator after migration, anyone after S2):

```
┌───────────────────────────────────────┐
│ Alert feeds                           │
│ Eve reads your Google Alerts feeds …  │
│ 🛡✓ {Permitted use recorded 21 Oct     │ C-SP-VERIFY-RECORDED ({date} = verifiedOn)
│ 2026}                     [ Update ]  │ C-SP-VERIFY-UPDATE (outline sm → S2 pre-filled;
│                                       │  wraps under the text when the line is full)
│ ───────────────────────────────────── │
│ Your feeds                     2 of 10│
│ ⓘ Saved URLs stay hidden. To change   │ C-SP-FEEDS-CHANGE-HELP (reuse)
│ one, remove the feed and add the new  │
│ URL.                                  │
│ ───────────────────────────────────── │
│ React and TypeScript      [🗑 Remove] │
│ …482913                               │
│ 🕓 Last read 27 Oct 2026, 20:00 WAT   │
│ ───────────────────────────────────── │
│ Feed URL                              │ built RegisterFeedForm, unchanged
│ [ https://www.google.com/alerts/fe… ] │
│ The RSS link from your Google alert.  │
│ Label (optional)                      │
│ [                                   ] │
│ [             Add feed              ] │ C-SP-FEED-ADD (filled)
└───────────────────────────────────────┘
```

- **Wireframe, 375px, S2 dialog, recording** (`OverlayHeader`; N-7 layout):

```
┌───────────────────────────────────────┐
│ {Permitted use for Alert feeds}  [×]  │ C-SP-VERIFY-DIALOG-TITLE (≤ 6 words); close sr "Close"
│ ───────────────────────────────────── │ divider
│ {This record is yours and covers only │ C-SP-VERIFY-DIALOG-HELP (new for Stack posts)
│ your Alert feeds here. Eve reads them │
│ only after it's saved. Only you see   │
│ the basis.}                           │
│ Verification date (Required)          │ C-SP-VERIFY-DATE-LABEL, C-SP-REQUIRED (reuse)
│ [ 2026-10-27                     📅 ] │ initial focus; default today WAT; max today WAT
│ Basis for permitted use (Required)    │ C-SP-VERIFY-BASIS-LABEL (reuse)
│ ┌───────────────────────────────────┐ │
│ │                                   │ │ grows to 192px, then scrolls
│ └───────────────────────────────────┘ │
│ What you checked and where, …  0 of 500│ C-SP-VERIFY-BASIS-HELP, -COUNT (reuse)
│ ───────────────────────────────────── │
│        [ Cancel ] [{Save permitted use}]│ C-SP-CANCEL (reuse); C-SP-VERIFY-SUBMIT (filled)
└───────────────────────────────────────┘
```

- **1280px**: the not-recorded panel is a `QuietEmpty` row: icon, title and body, then the filled Record button at the row end. The recorded line and Update sit on one line, with Update right after the text, not pushed to the far edge. Feed rows use the built three-column grid. The form puts URL, Label and Add feed on one row. The dialog is `sm:max-w-lg`, centred. Nothing else changes.

```
Alert feeds
Eve reads your Google Alerts feeds at 02:00, 08:00, 14:00 and 20:00 WAT. It never opens LinkedIn.
┌──────────────────────────────────────────────────────────────────────────────────────────────┐
│ (🛡?)  {You haven't recorded permitted use}                         [ {Record permitted use} ] │
│        {Eve reads your Alert feeds only after you record that reading them is permitted.     │
│        Search links still work.}                                                             │
└──────────────────────────────────────────────────────────────────────────────────────────────┘

Recorded:
🛡✓ {Permitted use recorded 21 Oct 2026}  [ Update ]
───────────────────────────────────────────────────────────────────────────────────────────────
Your feeds                                                                            2 of 10
```

#### B2. Posts (`#posts`)

- **Goal**: read new practitioner posts. Unchanged.
- **Primary action**: none (row links).
- **Reading order**: `C-SP-POSTS-TITLE`; `C-SP-POSTS-DESC` when posts exist; `C-SP-POSTS-UNVERIFIED-NOTE` + link when posts exist and there is no record; rows; pagination; or exactly one empty state.
- **Disclosure**: none new.
- **Wireframe, 375px, not recorded, posts exist** (new note):

```
┌───────────────────────────────────────┐
│ Posts                                 │ C-SP-POSTS-TITLE
│ LinkedIn posts and articles from your │ C-SP-POSTS-DESC
│ Alert feeds, newest first.            │
│ ┌───────────────────────────────────┐ │ SectionNote (inset fill)
│ │ 🛡? {No new posts arrive until you │ │ C-SP-POSTS-UNVERIFIED-NOTE
│ │ record permitted use.}            │ │
│ │ Go to Alert feeds                 │ │ C-SP-POSTS-EMPTY-UNVERIFIED-ACTION (reuse, ghost link)
│ └───────────────────────────────────┘ │
│ ───────────────────────────────────── │
│ Shipping React Server Components … ↗  │ built row
│ …                                     │
└───────────────────────────────────────┘
```

- **Wireframe, 375px, not recorded, no posts**:

```
┌───────────────────────────────────────┐
│ Posts                                 │
│ ┌───────────────────────────────────┐ │
│ │ (🛡?)                              │ │
│ │ {Posts start after you record     │ │ C-SP-POSTS-EMPTY-UNVERIFIED-TITLE (changed)
│ │ permitted use}                    │ │
│ │ {Eve reads no Alert feed until    │ │ C-SP-POSTS-EMPTY-UNVERIFIED-BODY (changed)
│ │ then. Search links still work.}   │ │
│ │ Go to Alert feeds                 │ │ C-SP-POSTS-EMPTY-UNVERIFIED-ACTION (reuse)
│ └───────────────────────────────────┘ │
└───────────────────────────────────────┘
```

- **1280px**: the note spans the list width, with the link inline after the text. The empty states are `QuietEmpty` rows. Otherwise unchanged.

### Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| `AlertFeedsSection` (changed) | Stack posts feeds and the Candidate's own record | Pause note; not-recorded `QuietEmpty` or recorded line + Update; `FeedsList` | Same structure as `HiringAlertFeedsSection`. Drops the EPIC-0005 verification row: source name, two badges, "Verified {date}: {basis}" and the full-width row button. Adopts the Hiring focus logic (first record → Feed URL, waiting for the mounting render) |
| Not-recorded panel (new in Stack posts) | Explain and offer Record | `ShieldQuestionMark`, h3 title, body (two variants by `feeds.length`), filled button | `QuietEmpty`; button `w-full sm:w-auto` |
| Recorded line (new in Stack posts) | Show the record date; open Update | `ShieldCheck` success-text, date text, outline `sm` Update with sr name | Basis not shown |
| `FeedsList` read-only variant (new prop) | Show saved feeds while not recorded | Title, count, rows with Remove | New prop (for example `canAdd={false}`) hides `C-SP-FEEDS-CHANGE-HELP` and `RegisterFeedForm`. Remove `ConfirmDialog` unchanged. After the last removal, the list goes and the panel body switches to `C-SP-VERIFY-MISSING-BODY`; focus goes to the Record button |
| `VerifyAlertSourceDialog` `list="stack"` | Record or update | Unchanged component | `FEED_LIST_COPY.stack` gets `verifyDialogHelp` and new title, submit, toast and net-error strings |
| `PostsEmptyState` (changed copy) | One empty state | Not-recorded, no-feeds, waiting | Not-recorded body no longer assumes zero feeds |
| Posts unverified note (new) | Explain a list that won't grow | `SectionNote`, `ShieldQuestionMark`, text, link to `#alert-feeds` | Only when `verification === null && totalCount > 0` |
| Daily summary email | — | Unchanged | Gating source changes server-side only |

### Feedback matrix

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Own check not recorded, no feeds | empty state | neutral | plain | `ShieldQuestionMark` | C-SP-VERIFY-MISSING-TITLE, -BODY, -ACTION | Record permitted use (S2) |
| Own check not recorded, saved feeds | empty state + read-only list | neutral | plain | `ShieldQuestionMark` | C-SP-VERIFY-MISSING-TITLE, -BODY-HASFEEDS, -ACTION | Record permitted use, or Remove a feed |
| Own check recorded | plain line + outline Update | success | plain | `ShieldCheck` | C-SP-VERIFY-RECORDED, C-SP-VERIFY-UPDATE | Update (S2 pre-filled) |
| Global pause | note | neutral | outline | `CirclePause` | C-SP-PAUSED | none for an invitee; reads restart automatically |
| Date missing or unreal | inline, focus | destructive | strong | `CircleAlert` | C-SP-VERIFY-DATE-ERR | fix date |
| Date after today WAT | inline, focus | destructive | strong | `CircleAlert` | C-SP-VERIFY-DATE-FUTURE | fix date |
| Basis blank | inline, focus | destructive | strong | `CircleAlert` | C-SP-VERIFY-BASIS-ERR | enter basis |
| Basis has hidden characters | inline, focus | destructive | strong | `CircleAlert` | C-SP-VERIFY-BASIS-ERR-CHARS | retype or paste as plain text |
| Basis over 500 | inline; counter destructive | destructive | strong | `CircleAlert` | C-SP-VERIFY-BASIS-LONG | shorten |
| Record or update saved | toast; section shows line | success | plain | toast | C-SP-VERIFY-SAVED | — |
| Save 4xx with message | alert in dialog, focus | destructive | strong | `CircleAlert` | C-SP-ERR-API | edit and resubmit |
| Save 5xx, network, 4xx without message | alert in dialog, focus | destructive | strong | `CircleAlert` | C-SP-VERIFY-ERR-NET | resubmit |
| Registration `409 alert_feeds_not_verified` (stale) | alert in form; feeds refetch | destructive | strong | `CircleAlert` | C-SP-ERR-API (server text C-SP-ERR-NOT-VERIFIED) | Record (panel replaces form) |
| Feed removed while not recorded | toast | success | plain | toast | C-SP-REMOVE-DONE (reuse) | — |
| Posts exist, not recorded | note above list | neutral | outline | `ShieldQuestionMark` | C-SP-POSTS-UNVERIFIED-NOTE, C-SP-POSTS-EMPTY-UNVERIFIED-ACTION | Go to Alert feeds |
| Posts empty, not recorded | empty state | neutral | plain | `ShieldQuestionMark` | C-SP-POSTS-EMPTY-UNVERIFIED-TITLE, -BODY, -ACTION | Go to Alert feeds |
| Posts empty, no feeds | empty state | neutral | plain | `Rss` | C-SP-POSTS-EMPTY-NOFEEDS-* (reuse) | — |
| Posts empty, waiting | empty state | neutral | plain | `Clock` | C-SP-POSTS-EMPTY-WAITING-* (reuse) | — |

Every other EPIC-0005 F4 and F5 row (registration errors, remove dialog) is unchanged. Gherkin for EPIC-0008 does not exist yet. The Gherkin writer should cover every row above. Each row maps to the PRD AC cited in its flow step.

### Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Not recorded | plain (panel) | neutral | `ShieldQuestionMark` | Nothing failed and nothing is lost. It is the Candidate's own next step, and the filled Record button carries the urgency. Matches Hiring |
| Not recorded, feeds saved | plain (panel) | neutral | `ShieldQuestionMark` | Same: the feeds were never read, so nothing changed for this Candidate (AC 5.4). Warning tone would suggest a breakage this epic didn't cause |
| Recorded | plain | success | `ShieldCheck` | Settled fact; the date is all the Candidate needs at a glance |
| Posts list frozen (not recorded) | outline note | neutral | `ShieldQuestionMark` | Context for the list, not an error |

### Copy slots

Budget = words / characters (including spaces, after placeholder fill with worst-case values: `{date}` = "30 Sept 2026", `{n}` = 10). **Status** says whether the key and text are reused from the EPIC-0005 deck (`C-SP-*`), changed under the same key, new, or retired. The Copywriter reviews every reused key against AC 7.1 too. "Reuse" means no change is proposed, not that the review is skipped.

**Display rules owned here:** `verification === null` → `C-SP-VERIFY-MISSING-TITLE`, then exactly one of `-BODY` (0 feeds) or `-BODY-HASFEEDS` (1 or more feeds), then `-ACTION`. Otherwise `C-SP-VERIFY-RECORDED` + `C-SP-VERIFY-UPDATE`. Nothing is chosen by role. `C-SP-POSTS-UNVERIFIED-NOTE` renders only with `verification === null` and at least 1 post. **Banned in every slot below** (AC 7.1, D12): the Operator, "the person who runs your Eve", admin, owner, team, shared, installation, approve, confirm (as in someone else confirming), validate, enable (as in someone else enabling), and any name of, or link to, the Hiring list or its record.

| ID | Screen/Component | Situation | Condition | Intent | Budget (words / chars) | Status | Gherkin ID |
|---|---|---|---|---|---|---|---|
| C-SP-FEEDS-SEC-TITLE | Alert feeds h2 | always | — | "Alert feeds" | 2 / 15 | Reuse | — (AC 1.1) |
| C-SP-FEEDS-DESC | Section description | always | — | When Eve reads; never opens LinkedIn | 20 / 120 | Reuse | — |
| C-SP-PAUSED | Section note | global pause | — | Reads paused; adding feeds still works; reads restart at the next scheduled time after automation resumes. Must not say "you resume": an invitee can't | 20 / 125 | **Changed** (mirror C-HP-PAUSED) | — (AC 7.1) |
| C-SP-VERIFY-MISSING-TITLE | Panel h3 | not recorded | — | You haven't recorded your own permitted use yet | 6 / 40 | **New** | — (AC 7.2) |
| C-SP-VERIFY-MISSING-BODY | Panel body | not recorded, 0 feeds | — | Eve reads your Alert feeds only after you record that reading them is permitted; Search links work without it. Also why there is no form | 25 / 150 | **New** (replaces C-SP-VERIFY-WHY) | — (AC 7.2) |
| C-SP-VERIFY-MISSING-BODY-HASFEEDS | Panel body | not recorded, 1 to 10 feeds | {n} | Your {n} saved feeds are kept, but Eve doesn't read them until you record permitted use. Plural-safe for n = 1 | 25 / 150 | **New** | — (AC 5.4, OD-7) |
| C-SP-VERIFY-MISSING-ACTION | Filled button | not recorded | — | Record permitted use (opens the dialog empty) | 3 / 24 | **New** (replaces C-SP-VERIFY-ACTION) | — (AC 1.1) |
| C-SP-VERIFY-RECORDED | Recorded line | recorded | {date} | Permitted use recorded {date}; date only, never the basis | 6 / 40 | **New** (replaces C-SP-VERIFY-DONE, -RECORD) | — (AC 1.1, 5.3) |
| C-SP-VERIFY-UPDATE | Outline sm button | recorded | — | "Update" | 1 / 10 | **Changed** (was "Update verification") | — (AC 1.1) |
| C-SP-VERIFY-UPDATE-SR | Accessible name | recorded | — | Update permitted use for your Alert feeds | 7 / 50 | **New** | — |
| C-SP-VERIFY-DIALOG-TITLE | Dialog title | open | — | Permitted use for your Alert feeds | 6 / 40 | **Changed** (was "Verify Google Alerts feeds") | — |
| C-SP-VERIFY-DIALOG-HELP | Dialog help line | open | — | The record is yours and covers only your Alert feeds on this view; Eve reads them only after it's saved; only you see the basis. No other list named | 25 / 150 | **New** (was `null`) | — (AC 1.6, 6.2) |
| C-SP-VERIFY-DATE-LABEL | Label | dialog | — | "Verification date" | 2 / 20 | Reuse (shared with Hiring) | — |
| C-SP-REQUIRED | Marker | dialog | — | "(Required)" | 1 / 10 | Reuse | — |
| C-SP-VERIFY-BASIS-LABEL | Label | dialog | — | "Basis for permitted use" | 4 / 25 | Reuse (shared with Hiring) | — |
| C-SP-VERIFY-BASIS-HELP | Helper | dialog | — | What you checked and where | 15 / 90 | Reuse | — |
| C-SP-VERIFY-BASIS-COUNT | Counter | dialog | {n} | "{n} of 500" | 3 / 10 | Reuse | — (AC 1.2) |
| C-SP-VERIFY-DATE-ERR | Field error | missing or unreal | — | Enter the date | 6 / 40 | Reuse | — (AC 1.2) |
| C-SP-VERIFY-DATE-FUTURE | Field error | after today WAT | — | Today or earlier | 6 / 40 | Reuse | — (AC 1.2) |
| C-SP-VERIFY-BASIS-ERR | Field error | blank | — | Enter the basis | 7 / 45 | Reuse | — (AC 1.2) |
| C-SP-VERIFY-BASIS-ERR-CHARS | Field error | `invalid_characters` | — | Hidden characters; retype or paste as plain text | 18 / 100 | Reuse | — (AC 1.2) |
| C-SP-VERIFY-BASIS-LONG | Field error | > 500 | — | 500 or fewer | 6 / 35 | Reuse | — (AC 1.2) |
| C-SP-VERIFY-SUBMIT | Submit | idle | — | Save permitted use | 3 / 24 | **Changed** (was "Save verification") | — |
| C-SP-SAVING | Submit pending | saving | — | "Saving…" | 1 / 10 | Reuse | — |
| C-SP-CANCEL | Button | dialog | — | "Cancel" | 1 / 10 | Reuse | — |
| C-SP-VERIFY-SAVED | Toast | success | — | Permitted use saved (record and update) | 3 / 30 | **Changed** (was "Verification saved.") | — (AC 1.3) |
| C-SP-VERIFY-ERR-NET | Dialog alert | 5xx, network, 4xx without message | — | Couldn't save; nothing changed; try again | 10 / 70 | **Changed** (wording aligned to "permitted use") | — |
| C-SP-ERR-API | Dialog / form alert | 4xx with message | {message} | Server message verbatim | — | Reuse | — |
| C-SP-ERR-NOT-VERIFIED | Server message for `409 alert_feeds_not_verified` | stale registration | — | Record your own permitted use before adding a feed. Currently "Record the permitted-use verification for Google Alerts feeds before registering a feed." Names no one. The same server string is returned by the Hiring endpoint, so it must stay list-neutral or the Architect splits it (Open question 2) | 15 / 100 | Review (key named here; server-owned) | — (AC 2.1, 7.1) |
| C-SP-FEEDS-TITLE, C-SP-FEEDS-COUNT, C-SP-FEEDS-CHANGE-HELP, C-SP-FEEDS-NONE | Your feeds | as EPIC-0005 | — | Unchanged; CHANGE-HELP and the form hidden while not recorded | as EPIC-0005 | Reuse | — |
| C-SP-FEED-*, C-SP-REMOVE-* | Form, rows, remove dialog | as EPIC-0005 / EPIC-0007 H6a | — | Unchanged | as deck | Reuse | — |
| C-SP-POSTS-UNVERIFIED-NOTE | Posts note | not recorded, ≥ 1 post | — | No new posts arrive until you record permitted use; existing posts stay until they age out | 15 / 90 | **New** | — (AC 5.4) |
| C-SP-POSTS-EMPTY-UNVERIFIED-TITLE | Posts empty h3 | not recorded, 0 posts | — | Posts start after you record permitted use (active voice; says who records) | 8 / 50 | **Changed** (was "Posts start after verification") | — (AC 7.2) |
| C-SP-POSTS-EMPTY-UNVERIFIED-BODY | Posts empty body | same | — | Eve reads no Alert feed until then; Search links still work. Must not say "then add a feed" (wrong when feeds exist) | 15 / 90 | **Changed** | — (AC 5.4, 7.2) |
| C-SP-POSTS-EMPTY-UNVERIFIED-ACTION | Link | same, and the note | — | "Go to Alert feeds" | 4 / 20 | Reuse | — |
| C-SP-POSTS-EMPTY-NOFEEDS-*, C-SP-POSTS-EMPTY-WAITING-* | Posts empty | as EPIC-0005 | — | Unchanged | as deck | Reuse | — |
| C-SP-EMAIL-* | Daily summary | as EPIC-0005 B4 | — | Unchanged; Copywriter confirms no Operator or shared wording (AC 7.1) | as deck | Reuse | — (AC 4.1) |

**Retired** (no longer rendered; remove from `copy.ts` and its tests): `C-SP-VERIFY-SOURCE` ("Google Alerts feeds"), `C-SP-VERIFY-NONE` ("Not verified"), `C-SP-VERIFY-DONE` ("Verified" badge), `C-SP-VERIFY-WHY` ("…the same rule as every Job Source…": Job Sources are a shared catalog, so the comparison implies a shared rule-holder), `C-SP-VERIFY-RECORD` ("Verified {date}: {basis}"), `C-SP-VERIFY-ACTION` ("Record verification").

**Count:** 37 rows above: 8 new, 8 changed, 1 review, 20 reuse (4 of the reuse rows are groups); 6 slots retired. Slots that need Copywriter wording: 8 new + 8 changed + 1 review = **17**.

### Interaction patterns

- **Loading**: the built section skeletons. No spinner inside the panel. The Record button never shows before the response.
- **Empty**: first run for an invitee = the not-recorded panel (S1 step 4). Zero results after recording = `C-SP-FEEDS-NONE` and the Posts no-feeds state.
- **Transitions**: none new. Not recorded → recorded swaps the panel for the line and the form with no animation (structural change; the toast and the focus move announce it). Feed row fade-in and fade-out are unchanged (150ms / 120ms, DESIGN.md ease-out, off under reduced motion). Button press feedback per DESIGN.md.
- **Real-time**: none. A scheduled read updates the page on next load or refetch only.
- **Destructive**: Remove keeps the shared `ConfirmDialog` (alert dialog, no `OverlayHeader`), also in the read-only variant. The record has no delete.

### Style decisions

**Per DESIGN.md.**

### Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Recorded line | Date is fixed length | — | — | `updatedAt` unused | Update wraps under the text below 640px |
| Not-recorded panel body (HASFEEDS) | n = 10 is the longest | n = 0 uses the other body | n capped at 10 by the limit | — | Body wraps; button full width below 640px |
| Read-only feed list | 60-char label wraps (`overflow-wrap:anywhere`) | not rendered | 10 rows | No label → `C-SP-FEED-FALLBACK-NAME` | As the built `FeedRow` |
| Dialog basis | 500-char pre-filled basis | empty on Record | — | — | Grows to 192px, then scrolls; header and actions pinned at 375 × 667 (N-7) |
| Posts note | — | — | Shows on every page of up to 50 rows | — | One note per page, above the first row |
| Operator with no copied record (OD-1 skipped) | — | — | — | `verification === null` | Sees the not-recorded panel with HASFEEDS, the same as any invitee; no role wording |

### Accessibility requirements

- The section stays a labelled `region` (built `Section`). The panel title is `h3` under the section's h2.
- Tab order, not recorded with feeds: Record button → each row's Remove. Recorded: Update → rows' Remove → Feed URL → Label → Add feed.
- The Update accessible name `C-SP-VERIFY-UPDATE-SR` says what is updated. Visible text is "Update" (WCAG 2.5.3: the accessible name starts with the visible label).
- `ShieldCheck` and `ShieldQuestionMark` are `aria-hidden`; the text carries the meaning. Success text meets 4.5:1 (DESIGN.md).
- Dialog: `OverlayHeader` title = accessible name. `C-SP-VERIFY-DIALOG-HELP` = `aria-describedby`. Initial focus is the date field (built `initialFocus`). Field errors use `role="alert"`, all at once, with focus to the first invalid field. The save alert takes focus. Escape, Cancel and close discard and return focus to the opener.
- Focus after save: first record → Feed URL; update → Update. After the last feed is removed in the read-only variant → the Record button.
- Links to `#alert-feeds` (empty state and note) scroll to the heading and focus it (`tabIndex=-1`, built).
- Touch targets 40 to 44px on coarse pointers; the outline `sm` Update grows per DESIGN.md.
- The AC 7.3 web test asserts the banned wording on the rendered Stack posts section, dialog, Posts empty state and note, as `hiring-alert-feeds.test.tsx` does.

### Responsive behavior

Mobile-first, unchanged breakpoints. Below 640px: panel stacks icon, text and a full-width button; Update wraps under the recorded text when needed; the form stacks; the dialog is full width minus 32px. From 640px: panel is a row with the button at the end; Update sits inline. From 1024px: feed rows use the three-column grid and the form is one row. Verify at 375 and 1280.

### Open design questions

All are non-blocking. Provisional defaults are recorded in `overnight-decisions.md` (OD-D1 to OD-D8).

1. **Basis no longer printed on the page (OD-D2).** EPIC-0005 showed "Verified {date}: {basis}". The Operator will see only the date after the migration, and the basis stays one click away in Update. Default: date only, matching Hiring and AC 1.6.
2. **`C-SP-ERR-NOT-VERIFIED` is shared with the Hiring endpoint (OD-D7).** Both services throw the same `alert_feeds_not_verified` code with one server message. Editing it changes the Hiring response text, which the PRD keeps unchanged. Default: the Copywriter may reword it only list-neutrally; otherwise it stays. The web shows it only in the stale-cache case.
3. **Vocabulary: "verification" → "permitted use" on Stack posts (OD-D5).** This aligns the two views. Date and basis labels keep "Verification date" because both lists reuse them.
4. **`C-SP-PAUSED` changed (OD-D6).** This fixes an invitee-incorrect instruction, as Hiring already did. It is outside the verification strings but inside AC 7.1's spirit.

### Blockers

None.

### TL;DR for downstream agents

- Surfaces: the Stack posts view's `#alert-feeds` section, the `list="stack"` permitted-use dialog, and `#posts` empty states plus one new note. The Hiring view and the daily summary email are unchanged (email gating changes server-side only).
- The Stack posts feeds section takes the built Hiring pattern for every Candidate. With no record: a not-recorded panel and a **filled** Record button (the Stack posts view has no other filled button in that state). With a record: "Permitted use recorded {date}" plus an outline Update. The basis is shown only in the dialog. No role branch, no Operator wording, no link to or mention of the Hiring list.
- A new state for invitees with feeds from before the migration: the panel (body with {n} saved feeds) plus a read-only "Your feeds" list (Remove only, no form, no change help). Posts shows a note when old posts exist, and the not-recorded empty state no longer says "then add a feed".
- The dialog is unchanged except the `stack` copy: title, a new help line, submit, toast and network error. First record moves focus to Feed URL, using the Hiring render-wait logic.
- Copy: 17 slots need Copywriter wording (8 new, 8 changed, 1 server-message review); 6 EPIC-0005 slots retired; the rest reused. Open questions: basis off the page, the 409 message shared with Hiring, vocabulary, the pause note.
