# EPIC-0005 Stack posts watch: Architecture

Inputs: `prd.md`, `prd.r1.md` (read only; another worker edits it), `design-spec.md` and `design-spec.r1.md`, `gherkin/` (r1), and the Candidate decisions D-E5-1 to D-E5-9 (`.runs/epic-0005/decisions-2026-10-21.md`). Where the PRD and the decisions differ, the decisions apply. Grounded in the code at `b016f0a` plus `9250afc`/`bf089ba`: `discovery/sources/board-http.ts`, `remote-boards.ts` (`rssItems`), `discovery.service.ts` (verification), migration `0004-discovery.ts`, `job-criteria/`, `worker/discovery-jobs.ts`, `worker/notification-jobs.ts`, `notification/email-content.ts` and `notification-sender.ts`, `packages/contracts` (`technology-names.ts`, `errors.ts`), and `discovery/technology-extraction.ts` (`nameAppearsInQuote`).

This document resolves the Designer's `BLOCKER[architect]` (see "Error codes" and "API sketch"). The Backend Engineer owns the final contract. Names here are binding where marked **binding**. Everything else is a sketch.

r1 (run epic-0005-f): see "Revision r1 (follow-ups)" at the end. It decides internal read errors (item 2), the label and basis character rules (item 4) and the matching approach (item 1), and lists the v1.15.1 contract change. r2 (repair wave 2): see "Revision r2" at the end; it closes the daily-summary race F-QA-E5F-01.

### Core technical problem

The hard part is the outbound boundary, not the list. Eve must read a URL the Candidate pastes, on a schedule, from a host (`www.google.com`) whose other paths are exactly what the scope forbids: search, results and `google.com/url` redirect pages. Every feed entry carries a link to such a redirect, and the redirect wraps a LinkedIn URL. One code path that follows a redirect, fetches an entry link, or accepts a loosely parsed URL breaks the epic's main promise ("zero requests to linkedin.com or Google search"). The design therefore makes the network edge a separate, tiny client. It accepts only one exact URL shape, rebuilds the request URL from a constant origin, never follows a redirect, and is the only code in the Stack posts module that can make a request. Everything after the response (parsing, target extraction, canonicalisation, matching) is pure functions over untrusted text with no network access, which tests can prove with MSW in `onUnhandledRequest: "error"` mode. The second hard part is that the feed format is not confirmed (PRD open question 2). The parser is tolerant (Atom first, RSS 2.0 accepted), fails closed to `not_a_feed`, and its fixture is marked to-confirm.

### Architecture decision

**One new module in the existing modular monolith** (ADR 0004): `apps/api/src/stack-posts/`, with an API part (controller, service, repository) and a worker part (one pg-boss cron job), plus pure helpers in `packages/contracts` for the parts the web app and the email both need (link builder, URL pattern, mask). No new process, store, queue technology or third-party service. A separate microservice or a serverless function for feed reading would add deployment and a second network identity for 40 GETs a day. Reusing the discovery pipeline is ruled out too: AC 9.1 forbids discovery code from reading Stack posts, and discovery's spend reservation and employer-list approval gates do not apply here (AC 6.5). Extending `board-http.ts` with `www.google.com` is ruled out by AC 6.1. The module reads two things it does not own, both read-only: `job_criteria` (for matching and link terms) and `control_state.global_paused`. Notification reads one view from this module for the daily summary.

### System context diagram

```
 Candidate (browser; session cookie + x-csrf-token on writes)
   │  GET  /v1/candidate-settings/job-criteria   (existing; web builds search links locally)
   │  GET  /v1/stack-posts/alert-feeds           PUT .../alert-feeds/verification
   │  POST /v1/stack-posts/alert-feeds           DELETE .../alert-feeds/:id
   │  GET  /v1/stack-posts?page=N
   │  opens linkedin.com / google.com links itself (new tab, noopener noreferrer)
   ▼
┌──────────────────────────── api (NestJS 12 + Fastify) ─────────────────────────────┐
│ StackPostsController → StackPostsService                                            │
│   verification upsert │ register: validate → pre-check → AlertFeedReader.fetchOnce  │
│   → parseAlertFeed → toStackPosts → tx(lock, recheck, insert feed + posts)          │
│ (no other new outbound code)                                                        │
└───────────────┬─────────────────────────────────────────────────────────────────────┘
                │ AlertFeedHttp (ALERT_FEED_HTTP token)  ── only GET https://www.google.com/alerts/feeds/{d}/{d}
                │   redirect: "manual" (3xx = failure, Location never read), 10 s, 1 MiB streamed cap
                ▼
        www.google.com/alerts/feeds/…   (Google Alerts; Candidate-owned feeds)
                ▲
┌───────────────┴──────────────── worker (pg-boss) ──────────────────────────────────┐
│ stack-posts.read  cron "0 2,8,14,20 * * *" tz Africa/Lagos, singleton, retryLimit 0 │
│   global pause? → run 'skipped_global_pause'   not verified? → 'skipped_unverified' │
│   per feed: AlertFeedReader.read (retries 1 s, 4 s on 429/5xx) → parse → store      │
│   → record success / failure code → retention (90 days, then 2,000) → run row       │
│ notification.daily-summary (existing 21:00) → NotificationSender.summaryInput       │
│   + StackPostsSummaryReader (links via contracts builder, new posts, failing feeds) │
└───────────────┬─────────────────────────────────────────────────────────────────────┘
                ▼
┌──────────────────────────────────── Postgres ──────────────────────────────────────┐
│ NEW: alert_feed_verification (singleton) │ alert_feed │ stack_post │ stack_post_run │
│ READ: job_criteria (EPIC-0004) │ control_state.global_paused │ notification_outbox  │
└────────────────────────────────────────────────────────────────────────────────────┘
 packages/contracts/src/stack-posts.ts: schemas, ALERT_FEED_URL_PATTERN, maskAlertFeedUrl,
   buildStackSearchGroups (used by web page AND email renderer), reason codes.
 Never contacted: linkedin.com, google.com/search, google.com/url, Anthropic (no AI), spend ledger.
```

The boundary between this module and discovery is total: no shared table, no shared queue, no import from `discovery/` except the pure `nameAppearsInQuote` function (see "Matching").

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Data store | Existing Postgres; four new tables in migration `0013-stack-posts` | Singleton pattern as EPIC-0004; small volumes (≤ 10 feeds, ≤ 2,000 posts) | Medium |
| Deployment unit | Same `api` and `worker` images; new `StackPostsModule` and `StackPostsWorkerModule` | Modular monolith (ADR 0004) | Easy |
| Sync vs async | Registration fetch is synchronous inside the POST (one GET, ≤ 10 s). Scheduled reads are a pg-boss cron job | AC 4.4 needs the outcome in the response; reads are automation | Easy |
| Schedule | `stack-posts.read`, cron `0 2,8,14,20 * * *`, `tz: "Africa/Lagos"`, `policy: "singleton"`, `retryLimit: 0` (**binding**) | D-E5-8; the 20:00 run precedes the 21:00 summary; a failed run never re-runs early (AC 4.7) | Easy |
| Outbound client | New `alert-feed-http.ts`, separate from `board-http.ts`; exact-pattern allowlist; request URL rebuilt from constant origin; `redirect: "manual"`; 10 s timeout; 1 MiB cap read as a stream (**binding**) | AC 6.1–6.3. Separate client keeps `www.google.com` out of `BOARD_API_HOSTS` | Medium (ADR 0012) |
| Retries | Scheduled read: same delays as board readers (`[1_000, 4_000]` ms, so at most 3 attempts) on 429 and 5xx only. Registration: exactly one attempt | AC 4.7 reuses board backoff; AC 4.4 "fetches the URL once" | Easy |
| XML parsing | `saxes` (strict, non-validating, pure JS) as a direct `apps/api` dependency; DOCTYPE refused | Malformed XML must be `not_a_feed` (Gherkin); regex extraction (`rssItems`) cannot detect it. `saxes` is already in the lockfile (via jsdom); it never resolves external entities | Easy |
| Target extraction | Read the `url` query parameter of `https://www.google.com/url` links with `URL`/`URLSearchParams`; never request it | AC 5.1 | Easy |
| Link builder | Pure `buildStackSearchGroups` in `packages/contracts`; web builds links in the browser from the existing Job criteria GET; email builds them server-side with the same function | AC 2.8, 2.10: no request, no write, one implementation for page and email | Easy |
| Matching | `nameAppearsInQuote` (EPIC-0004, built on `normaliseTechnologyName`) over title + snippet, at store time only | AC 5.6: same whole-token, alias-aware rule as posting technologies | Easy |
| Auth / CSRF | Existing session guard and CSRF check on every route; writes need `x-csrf-token` | AC 1.2; no new auth | Easy |
| Caching | None. Pages read Postgres directly | Tiny tables | Easy |
| Feed URL storage | Plain text in `alert_feed.url`; never returned after the registration response; never logged | D-E5-5; DB compromise is already total compromise (Gmail app password, session secrets live beside it) | Medium |
| Removed feeds | Hard delete; `stack_post.source_feed_id` `on delete set null` → "Removed feed" | Removes the capability URL from the DB at once; re-registration of the same URL just works | Hard (history lost by design) |
| Not-verified refusal | New code `alert_feeds_not_verified`, 409 (**binding**) | `job_source_not_verified`'s message names Job Sources, which AC 9.2 keeps apart | Easy |
| Posts list total | The list returns `totalCount` and `totalPages` (**binding**) | Design open question: "Page {page} of {pages}"; `count(*)` over ≤ 2,000 rows is free | Easy |

### Data model: migration `0013-stack-posts` (**binding shape**, Backend may add indexes)

Number: after origin/main `0011-postings-paging-filter` and this branch's `0011-job-criteria` (which D-E5-9 renumbers to `0012` on this branch before QA). If either renumbering changes, EPIC-0005 takes the next free number after both. Key in `migrations/index.ts`: `"0013-stack-posts"`. Pure SQL, no app imports, one transaction, additive only (no existing table changes), so a rollback of the app image needs only the manual Kysely history step EPIC-0004 r1 documents.

```sql
create table alert_feed_verification (
  singleton boolean primary key default true check (singleton),
  verified_on date not null,
  verification_basis text not null check (char_length(verification_basis) between 1 and 500),
  updated_at timestamptz not null default now()
);
-- No row = not verified. Both fields are not null, so "both or neither" (AC 3.1) holds by construction.
-- No delete path exists in the API (AC 3.4).

create table alert_feed (
  id uuid primary key,
  url text not null unique
    check (char_length(url) <= 512 and url ~ '^https://www\.google\.com/alerts/feeds/[0-9]+/[0-9]+$'),
  label text check (label is null or char_length(label) between 1 and 60),
  created_at timestamptz not null,
  last_read_at timestamptz,            -- last successful read (registration fetch counts)
  last_failure_reason text check (last_failure_reason in
    ('not_reachable','unexpected_response','redirected','not_a_feed','too_large','timed_out')),
  last_failed_at timestamptz,
  check ((last_failure_reason is null) = (last_failed_at is null))
);
-- Limit 10 is enforced in the service under a lock (below), not by a constraint.

create table stack_post (
  id uuid primary key,
  canonical_url text not null unique
    check (char_length(canonical_url) <= 2048 and canonical_url like 'https://www.linkedin.com/%'),
  kind text not null check (kind in ('post','article')),
  title text not null default '' check (char_length(title) <= 300),
  snippet text not null default '' check (char_length(snippet) <= 1000),
  published_at timestamptz,            -- null = no readable date: list shows "Found" and sorts by first_seen_at
  matched_technologies text[] not null default '{}' check (cardinality(matched_technologies) <= 40),
  source_feed_id uuid references alert_feed(id) on delete set null,
  first_seen_at timestamptz not null
);
create index stack_post_list_idx on stack_post ((coalesce(published_at, first_seen_at)) desc, first_seen_at desc, id desc);
create index stack_post_first_seen_idx on stack_post (first_seen_at);

create table stack_post_run (
  id uuid primary key,
  started_at timestamptz not null,
  finished_at timestamptz,
  outcome text not null check (outcome in ('running','completed','skipped_global_pause','skipped_unverified')),
  feeds_read integer not null default 0,
  feeds_failed integer not null default 0,
  posts_stored integer not null default 0,
  posts_deleted integer not null default 0
);
```

Field notes:
- `stack_post` holds exactly the eight AC 5.4 fields. The PRD's "Posted / Found" distinction (AC 5.7) is `published_at is null`, so no ninth column is needed.
- `matched_technologies` stores the Job criteria entries in the Candidate's entered form at match time (Gherkin "shown in the Candidate's entered form"), deduplicated by normalised form, Frameworks then Technologies order.
- `stack_post_run` exists for AC 6.6 ("records that it was skipped") and operability. The retention step deletes run rows older than 90 days.
- No `candidate_id` anywhere (AC 4.9). EPIC-0002 adds it later with the other singleton tables.
- Grants: none in the migration. `migrate-and-grant.ts` (`grantRuntimeAccess`) grants the runtime role DML on every table after migrating.

### Outbound client: `stack-posts/alert-feed-http.ts` (**binding behaviour**)

```ts
export const ALERT_FEED_ORIGIN = "https://www.google.com"
export const ALERT_FEED_TIMEOUT_MS = 10_000          // ≤ board 15_000
export const ALERT_FEED_MAX_BYTES = 1024 * 1024      // ≤ board 10 MiB; Alerts feeds are ~20 entries
export const ALERT_FEED_RETRY_DELAYS_MS = BOARD_RETRY_DELAYS_MS  // export from board-http.ts, [1_000, 4_000]
export type AlertFeedFailure = "not_reachable" | "unexpected_response" | "redirected" | "not_a_feed" | "too_large" | "timed_out"
export class AlertFeedError extends Error { constructor(readonly reason: AlertFeedFailure | "url_not_allowed") }
export type AlertFeedHttp = { get(url: string, opts: { retries: boolean }): Promise<string> }
```

1. **Allowlist (AC 6.1).** `assertAlertFeedUrl(url)` runs before any request: the string must match `ALERT_FEED_URL_PATTERN` (`/^https:\/\/www\.google\.com\/alerts\/feeds\/[0-9]+\/[0-9]+$/`, from contracts), and `new URL(url)` must give protocol `https:`, hostname `www.google.com`, empty port, username, password, search and hash. Otherwise `AlertFeedError("url_not_allowed")` with no request. This is stricter than "path starts `/alerts/feeds/`", so it satisfies AC 6.1 and every Gherkin allowlist row.
2. **Request URL.** `ALERT_FEED_ORIGIN + parsed.pathname`. The raw input string is never passed to `fetch`, so a URL-parser differential cannot change the host.
3. **Fetch.** `fetch(requestUrl, { redirect: "manual", signal: AbortSignal.timeout(ALERT_FEED_TIMEOUT_MS), headers: { accept: "application/atom+xml, application/rss+xml, application/xml, text/xml", "user-agent": "eve/0.1 (personal alert reader; 4 reads per day)" } })`. Node's fetch with `redirect: "manual"` returns the 3xx response; the client never reads `Location`.
4. **Classification (one place, binding):**

| Outcome | Code |
|---|---|
| DNS failure, refused or reset connection, TLS failure, any other `fetch` rejection except timeout | `not_reachable` |
| Timeout before the body is complete (headers or body) | `timed_out` |
| Status 300–399 | `redirected` (D-E5-1, AC 6.2) |
| Any other status ≠ 200 (404, 429 and 5xx after retries) | `unexpected_response` (D-E5-1) |
| `content-length` > cap, or streamed bytes pass the cap (reader cancelled at the cap) | `too_large` |
| 200, within cap, but `parseAlertFeed` fails (empty body, HTML, malformed XML, non-feed XML, DOCTYPE present) | `not_a_feed` |

A body of exactly `ALERT_FEED_MAX_BYTES` is accepted (Gherkin boundary). The body is read from `response.body` chunk by chunk and the reader is cancelled at cap + 1 byte, so a stream with no length header stops at the cap (Gherkin "streams past the size cap").
5. **Retries.** With `retries: true` (scheduled read), retry only on 429 and 5xx, with the board delays, then classify the last response. Before each retry the caller checks that the feed still exists (AC 4.8 "stops reading it at once"). With `retries: false` (registration), one attempt.
6. **Never log the URL.** Errors carry only the reason code. The client catches every `fetch` rejection and never forwards `error.message` or `error.cause` (undici messages can include the host and path). Logs name the feed id and mask: `Alert feed 3f2c… (…654321) read failed: timed_out`.
7. **Test seam.** Injected through `ALERT_FEED_HTTP` (like `BOARD_HTTP`). Int-specs use the real client against MSW. Optional, for browser QA only: `ALERT_FEED_TEST_ORIGIN` (for example `http://fake-feeds:8080`) replaces `ALERT_FEED_ORIGIN` in step 2 after step 1 has passed on the original URL. Config parsing refuses to start when it is set and `NODE_ENV=production`. Repair wave 1 (SEC-E5-04) narrows the seam: it also needs `ALERT_FEED_TEST_ORIGIN_ENABLED=1` and accepts only `http://127.0.0.1:<port>` or `http://localhost:<port>`, so the `fake-feeds` example above is no longer accepted. If DevOps does not add a fake feed container, browser QA uses seeded rows and the registration paths are covered by int-specs.

### Feed parser: `stack-posts/alert-feed-parser.ts` (pure)

`parseAlertFeed(xml: string): { entries: RawEntry[] }` or throws `not_a_feed`.
- Uses `saxes` in strict mode with namespace support. A `doctype` event, a parse error, or a root element other than Atom `feed` (namespace `http://www.w3.org/2005/Atom`) or `rss` with a `channel` child is `not_a_feed`. An empty valid feed (no entries) is valid and stores nothing (Gherkin).
- Atom entry: `title`, `link` (first `link` with `rel` absent or `alternate`, attribute `href`), `published`, `updated`, `content` or else `summary`. RSS 2.0 item: `title`, `link` text, `pubDate` (RFC 822), `description`. At most 100 entries are processed; the rest are ignored (defence against a hostile but small feed).
- Text with `type="html"` (Atom) or RSS `description` is decoded XML text that itself contains HTML. Plain text = strip tags, decode entities (reuse `htmlToText` and `decodeEntities` from `discovered-posting.ts`, both pure), collapse whitespace, then cap at 300 (title) and 1,000 (snippet) code points after cleaning (AC 5.5). `type="text"` skips the tag strip.
- Dates: parse with `Date.parse`; reject results that are not finite or are before 2000-01-01 or more than 1 day in the future; then `published ?? updated ?? null` (AC 5.7).

**Expected Google Alerts Atom shape (to-confirm; PRD open question 2).** The fixture `apps/api/test/fixtures/alert-feeds/google-alerts.atom.xml` follows the shape Google Alerts has served publicly. Its header comment says `TO CONFIRM against a saved, sanitised real feed before release`:

```xml
<?xml version="1.0" encoding="utf-8"?>
<feed xmlns="http://www.w3.org/2005/Atom" xmlns:idx="urn:atom-extension:indexing">
  <id>tag:google.com,2005:reader/user/01234567890123456789/state/com.google/alerts/9876543210987654321</id>
  <title>Google Alert - site:linkedin.com/posts ("React" OR "NestJS") -hiring -job</title>
  <link href="https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321" rel="self"/>
  <updated>2026-10-21T07:00:00Z</updated>
  <entry>
    <id>tag:google.com,2013:googlealerts/feed:1111111111111111111</id>
    <title type="html">Why we moved to &lt;b&gt;React&lt;/b&gt; Server Components</title>
    <link href="https://www.google.com/url?rct=j&amp;sa=t&amp;url=https://www.linkedin.com/posts/ada-obi_react-activity-7254-abcd&amp;ct=ga&amp;cd=CAIyGg&amp;usg=AOvVaw0"/>
    <published>2026-10-21T06:12:00Z</published>
    <updated>2026-10-21T06:12:00Z</updated>
    <content type="html">Ada Obi on &lt;b&gt;React&lt;/b&gt; and &lt;b&gt;NestJS&lt;/b&gt; in production …</content>
    <author><name/></author>
  </entry>
</feed>
```

Companion fixtures: `google-alerts.rss2.xml` (the AC 4.4 RSS variant), `mixed-targets.atom.xml` (Gherkin ignore cases), `html-page.html`, `malformed.xml`, `doctype-entity.xml`. Confirming the real shape is a pre-release task for the Candidate or QA with a real feed they own. Eve never fetches it in tests. If the real feed differs, only the parser and the fixture change.

### Target, canonical URL, kind (pure; `stack-posts/stack-post-target.ts`)

1. `link` is parsed with `new URL`. If it has protocol `https:`, hostname `www.google.com` and pathname `/url`, the target is `searchParams.get("url")` (already percent-decoded once by `URLSearchParams`). If that parameter is missing or not an absolute URL, the entry is ignored. Otherwise the target is `link` itself (AC 5.1). Neither is ever requested.
2. Keep only when the target has protocol `https:`, hostname `linkedin.com` or ending in `.linkedin.com` (exact suffix; `evillinkedin.com` fails), no port or credentials, and pathname starting `/posts/` (kind `post`) or `/pulse/` (kind `article`) with at least one character after the second slash (AC 5.2).
3. Canonical URL = `https://www.linkedin.com` + `URL.pathname` (dot segments already resolved, percent-encoding kept), with trailing slashes removed, no search or hash (AC 5.3). Over 2,048 characters: ignored.
4. Duplicates within one response collapse to the first occurrence; across feeds `insert … on conflict (canonical_url) do nothing` keeps the first source and the original matches (AC 5.3, 5.6).

### Matching (pure; `stack-posts/stack-post-match.ts`)

`matchTechnologies(criteria, title, snippet)`: for each entry of `frameworks` then `technologies` (read once per run or registration from `job_criteria`), keep it when `nameAppearsInQuote(entry, title + " \n " + snippet)` is true. Deduplicate by `normaliseTechnologyName`. The result is entered forms in criteria order. `nameAppearsInQuote` is imported from `discovery/technology-extraction.ts` as a pure function. Moving it would touch discovery files that AC 9.3 wants unchanged. It gives whole-token matching ("Java" ≠ "JavaScript", "Preact" ≠ "React"), the alias table ("ReactJS" → React), `/`-joined parts, and the "React Native" ≠ "React" span rule. It makes no AI call (AC 6.5).

### Link builder: `packages/contracts/src/stack-search-links.ts` (pure, shared)

```ts
export const STACK_SEARCH_GROUP_SIZE = 8
export type StackSearchGroup = Readonly<{
  label: string               // terms joined ", " (AC 2.2)
  terms: readonly string[]
  linkedin: string            // https://www.linkedin.com/search/results/content/?keywords=…&sortBy=%22date_posted%22&datePosted=%22past-week%22
  googlePosts: string         // https://www.google.com/search?q=…&tbs=qdr%3Aw
  googleArticles: string
  alertsPostsQuery: string    // site:linkedin.com/posts ("A" OR "B") -hiring -job   (unencoded, AC 2.6)
  alertsArticlesQuery: string // site:linkedin.com/pulse ("A" OR "B") -hiring -job
}>
export function buildStackSearchGroups(frameworks: readonly string[], technologies: readonly string[]): StackSearchGroup[]
```

- Terms are `[...frameworks, ...technologies]` in saved order and entered form, chunked by 8. Each term is wrapped in `"…"` and the terms are joined with ` OR ` inside `( )` (AC 2.1–2.3). No quote escaping is needed because EPIC-0004's entry pattern forbids `"`.
- Every parameter value goes through `encodeURIComponent` (space becomes `%20`; Gherkin accepts either form). Parameter order is fixed: `keywords, sortBy, datePosted` and `q, tbs`.
- An empty input returns `[]`. The UI and email show the AC 2.9 empty state.
- The web page calls it with the response of the existing `GET /v1/candidate-settings/job-criteria`. No new endpoint, no request to LinkedIn or Google, and no write (AC 2.10). The email renderer calls it with `job_criteria` read at render time (AC 2.8).

`packages/contracts/src/stack-posts.ts` also exports `ALERT_FEED_URL_PATTERN`, `ALERT_FEED_LIMIT = 10`, `ALERT_FEED_LABEL_MAX = 60`, `VERIFICATION_BASIS_MAX = 500`, `STACK_POSTS_PAGE_SIZE = 50`, the reason enum, and:

```ts
/** D-E5-2: last 6 digits of the whole URL, slashes ignored, prefixed "…". "/alerts/feeds/1/42" → "…142". */
export function maskAlertFeedUrl(url: string): string { return "…" + url.replace(/[^0-9]/g, "").slice(-6) }
```

The server computes the mask and returns it. The web app never computes it from a full URL, because after registration it has none (D-E5-5).

### Error codes (resolves `BLOCKER[architect]`; **binding**)

Envelope: the existing `apiErrorResponseSchema`. `fieldErrors` widens from the Job criteria field error to a union with a Stack posts field error. `message` stays a plain sentence, which the UI shows only for non-field 4xx.

```ts
export const alertFeedFailureReasonSchema = z.enum(
  ["not_reachable", "unexpected_response", "redirected", "not_a_feed", "too_large", "timed_out"])
export const stackPostsFieldErrorSchema = z.object({
  field: z.enum(["url", "label", "verifiedOn", "verificationBasis", "page"]),
  position: z.null(),
  problem: z.enum([
    "invalid", "missing", "too_long", "future_date",      // verification, label, page
    "invalid_format", "duplicate", "limit_reached",        // url, before any fetch
    ...alertFeedFailureReasonSchema.options,               // url, after the one fetch
  ]),
}).strict()
```

| Situation | Status | `code` | `fieldErrors` | Fetch made? |
|---|---|---|---|---|
| URL fails AC 4.2 after trim | 400 | `bad_request` | `url` / `invalid_format` | No |
| Label over 60 after trim | 400 | `bad_request` | `label` / `too_long` | No |
| Not verified (AC 3.3) | **409** | **`alert_feeds_not_verified`** | — (message: "Record the permitted-use verification for Google Alerts feeds before registering a feed.") | No |
| 10 feeds already | 400 | `bad_request` | `url` / `limit_reached` (message names 10) | No |
| URL already registered | 400 | `bad_request` | `url` / `duplicate` (message "This feed is already registered.") | No |
| Fetch failed | 400 | `bad_request` | `url` / one of the six reasons | Yes, once |
| Verification date missing or not a real date | 400 | `bad_request` | `verifiedOn` / `missing` or `invalid` | — |
| Verification date after today WAT | 400 | `bad_request` | `verifiedOn` / `future_date` | — |
| Basis missing, blank after trim, over 500 | 400 | `bad_request` | `verificationBasis` / `missing`, `missing`, `too_long` | — |
| `page` not an integer ≥ 1 (`0`, `-1`, `abc`, `1.5`) | 400 | `bad_request` | `page` / `invalid` | — |

Server check order for `POST /alert-feeds` (binding, because Gherkin asserts "no request is made" in each refusal): (1) session, (2) CSRF, (3) body shape, URL format, label length (all field errors at once), (4) verification → 409, (5) limit, (6) duplicate, (7) fetch. When both limit and duplicate apply, limit is reported. This matches the design's client order (limit, format, duplicate, label) for the cases that reach the server.

Scheduled reads store the same six codes in `alert_feed.last_failure_reason`. The UI and email map code → `C-SP-FAIL-*` and `C-SP-FEED-ERR-*`. An unknown code falls back to `C-SP-FAIL-UNEXPECTED` (design).

Gherkin naming note (not a blocker): `alert-feed-verification.feature` asserts field-level errors on `"verified_on"` and `"verification_basis"`. The API field ids are `verifiedOn` and `verificationBasis`, the camelCase used by every `/v1` body (`verifyJobSourceRequestSchema`). The Gherkin names read as these fields. The Gherkin writer may align the strings in its next revision.

### API sketch (Backend owns the final contract)

All under the existing session guard. Writes need `x-csrf-token`. Responses never contain `url` except where marked.

```
GET  /v1/stack-posts/alert-feeds
  200 { verification: { verifiedOn: "YYYY-MM-DD", verificationBasis: string, updatedAt } | null,
        feeds: AlertFeed[], limit: 10 }
  AlertFeed = { id, label: string|null, maskedUrl: "…654321", createdAt,
                lastReadAt: iso|null, failure: { reason: AlertFeedFailureReason, at: iso } | null }
        (feeds in created_at, id order)

PUT  /v1/stack-posts/alert-feeds/verification   { verifiedOn, verificationBasis }
  200 same body as GET. Upsert of the singleton (last write wins, Gherkin two-tab case).
  No route deletes it; a body that would clear it is a 400 (AC 3.4).

POST /v1/stack-posts/alert-feeds                { url, label?: string|null }
  201 { feed: AlertFeed & { url: string /* full URL: ONLY here, D-E5-5 */ }, storedPosts: number }
  Refusals: table above. Allowed during the global pause (AC 6.6).

DELETE /v1/stack-posts/alert-feeds/:id
  204, also when already removed (idempotent, Gherkin). 400 when :id is not a UUID.

GET  /v1/stack-posts?page=1
  200 { items: StackPost[], page, pageSize: 50, totalCount, totalPages }
  StackPost = { id, canonicalUrl, kind: "post"|"article", title, snippet,
                date: iso, dateKind: "posted"|"found", matchedTechnologies: string[],
                source: { label: string|null, maskedUrl: string } | null /* null = "Removed feed" */,
                firstSeenAt }
  Order: coalesce(published_at, first_seen_at) desc, first_seen_at desc, id desc; offset (page-1)*50.
  A page past the last returns items: [] with the real totals (Gherkin). One SQL statement
  per page, so retention running at the same moment cannot repeat a row within a page.
```

The empty states (AC 7.3) are derived in the web app from `verification`, `feeds.length` and `totalCount`. No extra field is needed.

### Registration flow (AC 3.3, 4.2–4.4, 5)

1. Validate the body (contracts schema). Read the verification and the feed count and duplicate state without locks. Refuse as in the table, with no request.
2. `AlertFeedHttp.get(url, { retries: false })`, then `parseAlertFeed`, then `toStackPosts` (target, canonical URL, plain text, dates, `matchTechnologies` with `job_criteria` read now). Any failure → 400 with the reason. Nothing is stored.
3. One transaction: `select … from alert_feed_verification for update` (the singleton serialises concurrent registrations). Re-check verified, count < 10 and URL not present (a race loser gets the same 400 `limit_reached` or `duplicate`). Insert `alert_feed` with `last_read_at = now`, then `insert into stack_post … on conflict (canonical_url) do nothing`. Commit.

The 10 s fetch runs outside the transaction, so no lock is held across the network. Gherkin concurrency: two identical registrations give one feed; two registrations for the tenth slot leave at most 10; a registration racing the first verification either sees no verification (refused, no fetch) or fetches after the verification committed.

### Scheduled read flow (AC 4.5–4.8, 5.8, 6.6)

1. Insert a `stack_post_run` row (`running`). If `control_state.global_paused` → outcome `skipped_global_pause`, no request, feeds untouched (AC 6.6). If there is no verification → `skipped_unverified`. The cost pause is not read (AC 6.5).
2. Read the feeds (id, url) and `job_criteria` once. For each feed, sequentially (≤ 10 feeds × ≤ 3 attempts × 10 s fits well inside 6 h):
   - `get(url, { retries: true, stillExists: () => feedExists(id) })`. If the feed is gone, skip it with no failure.
   - Success: parse and build posts, then one transaction: `select id from alert_feed where id = $1 for share` (gone → discard), insert posts with `on conflict do nothing`, set `last_read_at = now`, clear the failure fields.
   - Failure: `update alert_feed set last_failure_reason, last_failed_at = now where id = $1` (no-op if removed). `last_read_at` is kept (Gherkin "last successful read still shows").
   - Each feed sits in its own `try/catch`, so one feed never stops the others (AC 4.5).
3. Retention, always, including when every feed failed: `delete from stack_post where first_seen_at < now - interval '90 days'`, then `delete from stack_post where id in (select id from stack_post order by first_seen_at desc, id desc offset 2000)`. Then delete `stack_post_run` rows older than 90 days.
4. Finish the run row (`completed`, counts). One log line with counts, no URLs.

Removing a feed (`DELETE`) deletes the row at once. The next cron tick and any retry in flight see it gone (AC 4.8). Its posts keep `source_feed_id = null` and show "Removed feed".

### Daily summary integration (AC 8; D-E5-3, D-E5-4)

- No new kind, schedule or queue (AC 8.1). `DailySummaryInput` gains `stackPosts: StackPostsSummary`. `renderDailySummary` renders a "Stack posts" section after "Skipped" and before "Spend".
- `StackPostsSummaryReader` (exported by `StackPostsModule`, imported by `NotificationWorkerModule`) returns `{ groups: StackSearchGroup[], verified: boolean, newPosts: { title, canonicalUrl, date, dateKind, matchedTechnologies }[] /* ≤ 10 */, newCount, failingFeeds: { label, maskedUrl, reason }[] }`. `NotificationSender.summaryInput(day)` calls it with the claimed row's `claimedAt`.
- **"New" window (D-E5-3), binding:** `first_seen_at > lower and first_seen_at <= upper`, where `upper` is this outbox row's `claimed_at` (set when the sender claims it for this attempt) and `lower` is the `claimed_at` of the latest `daily_summary` row with `status = 'sent'`, other than this one. With no sent row, `lower = upper − 24 h`. Using the claim time rather than `sent_at` makes the windows of consecutive sent summaries meet exactly, so a post stored while a summary renders falls in exactly one email (Gherkin concurrency). A disabled, skipped or failed summary never becomes `status = 'sent'`, so it does not move `lower`. For the Gherkin boundary rows, the claim time equals the stated send time to the second.
- Order: newest first by `coalesce(published_at, first_seen_at)`, at most 10; `newCount` drives "{n} more" and the AC 8.5 plain-text summary count.
- Not verified: `newPosts`, `newCount` and `failingFeeds` are left out, and the summary line omits the count (AC 8.3). Empty criteria: `groups = []`, so the empty-criteria explanation shows.
- Titles go through `untrusted(title, 300)`. Labels go through `untrusted()`. No snippet is passed to the renderer at all (D-E5-4). Every href is a builder output or a canonical `https://www.linkedin.com/…` URL, escaped by the existing `escapeHtml`. The email shows failing feeds as label plus mask, never the URL (AC 7.4).
- New `Block` kind `inline-links` (`{ label, links: {label, href}[] }`) for the per-group line (design open question 1). Its text form is one `label: href` per line. The html form renders links with `target="_blank" rel="noopener noreferrer"` (AC 1.4). Backend owns the exact markup.

### Global pause, spend, AI

- Scheduled reads check `control_state.global_paused` at run start only. A run already in progress when the pause starts finishes. That is at most 10 GETs and matches how discovery treats a run in flight. Registration ignores the pause (AC 6.6).
- No `ModelGateway` import, no `SpendLedger` import, no `ai_call` or `spend_entry` rows (AC 6.5). A unit test asserts the module's import graph contains neither; an int-spec asserts the row counts are unchanged.

### Permitted-use verification record

`alert_feed_verification` is one installation-wide row, separate from `remote_board.verified_on` (Gherkin "changes no Job Source verification"). The date rule (`verifiedOn ≤ today in WAT`) uses `watDay(clock.now())` from `submission/wat-day.ts` through the injected `CLOCK`, so tests can pin it. Recording the verification enables nothing by itself until a feed is registered, and part 1 never depends on it. Until the Candidate records the real basis after reviewing Google's terms (PRD open question 1), no feed is read in production. Build and tests use fixtures.

### Security

| Threat | Control |
|---|---|
| SSRF through the feed URL | Exact regex plus `URL` re-check before any I/O; request URL rebuilt from the constant origin; DB `check` repeats the pattern; separate client with no other host (ADR 0012) |
| Redirect to another host or to a Google results page | `redirect: "manual"`; any 3xx is a failure (`redirected`); `Location` is never read |
| Fetching LinkedIn or `google.com/url` through entry links | Entry links are parsed, never requested. No code in the module except `AlertFeedHttp` calls `fetch`; an ESLint `no-restricted-globals` rule for `fetch` in `stack-posts/**` (except `alert-feed-http.ts`) enforces it |
| Resource exhaustion | 10 s timeout, streamed 1 MiB cap, ≤ 100 entries per feed, ≤ 10 feeds, `saxes` with DOCTYPE refused (no entity expansion) |
| Stored or reflected XSS from feed text | Plain text only (tags stripped, entities decoded); React renders text; email escapes; `dir="auto"` in the UI; caps 300 and 1,000 |
| Malicious target URLs (`javascript:`, look-alike hosts) | Target must be `https:` on `linkedin.com` or `*.linkedin.com`; the stored href is always `https://www.linkedin.com` + path |
| Prompt injection in snippets | No AI reads them (AC 5.5, 6.5) |
| Feed URL disclosure (capability URL) | Returned only in the 201 body; masked everywhere else; never in logs, errors, email or run rows; hard delete on removal; the 201 response sets `cache-control: no-store` (Backend adds it if no global header exists) |
| CSRF and auth | Existing guards on all five routes |
| Verification bypass | Checked before the fetch and again inside the insert transaction; scheduled runs check it too |

### Data flow

1. **Open the page.** The web app loads `GET job-criteria` (existing), `GET /v1/stack-posts/alert-feeds` and `GET /v1/stack-posts?page=N` in parallel. Links are built in the browser with `buildStackSearchGroups`. Nothing is written and nothing leaves Eve's origin.
2. **Register a feed.** POST body → validation and pre-checks (no I/O) → one GET to `www.google.com/alerts/feeds/…` → parse, extract targets, canonicalise, clean, match against `job_criteria` → transaction writes one `alert_feed` row and up to 100 `stack_post` rows → 201 with the full URL once and the mask.
3. **02:00/08:00/14:00/20:00 WAT read.** `stack_post_run` row → pause and verification check → per feed: GET (≤ 3 attempts) → posts inserted with `on conflict do nothing` and feed status updated → retention → run row finished.
4. **21:00 WAT summary.** The sender claims the outbox row → `summaryInput` reads `job_criteria` (links), `stack_post` within (`lower`, `claimed_at`], failing `alert_feed` rows, and the verification → renders the section with no snippets and masked failures → SMTP (existing).

### Scalability and constraints

Designed for one Candidate, ≤ 10 feeds, ≤ 40 GETs a day, ≤ 2,000 rows. Every query is an index range or a full scan of ≤ 2,000 rows. The first limit is product, not load. Per-Candidate tenancy (EPIC-0002) needs `candidate_id` on all four tables, a per-Candidate verification, and per-Candidate retention. Then the feed limit times the Candidate count sets the request volume to Google (10 Candidates × 40 = 400 a day, still trivial). Google rate-limiting or format drift is the realistic risk. It shows up as `unexpected_response` or `not_a_feed` on the page and in the email, not as an outage. Offset paging is fine at 40 pages.

### Hard-to-reverse decisions

1. **Separate path-restricted outbound client instead of extending the board allowlist (`docs/adr/0012-path-restricted-alert-feed-client.md`).** Cheap now, and it keeps the "no Google search" promise structural. Reversing it would mean auditing every board reader against `www.google.com` paths.
2. **Hard delete of removed feeds.** The posts' source history is lost on removal. That is chosen on purpose, so the capability URL does not linger in the DB.
3. **Matches fixed at store time** (PRD decision 9). Changing this later means a backfill job over ≤ 2,000 rows, which is cheap. Listed because stored rows encode the criteria of their day.
4. **Error vocabulary of six reason codes in the contract and in a DB `check`.** Adding a seventh code is a migration plus copy, but clients fall back on unknown codes, so the change stays backward compatible.

### What this design defers

- Encrypting `alert_feed.url` at rest (application-level key management for one capability URL is not worth it while the same DB holds the Gmail app password).
- A fake Google Alerts container in `docker/`; it is optional (see the test seam).
- Per-Candidate tenancy, hide and save actions, relevance ranking, other alert sources, paid search APIs (PRD backlog).
- Conditional GET (`If-Modified-Since`/ETag): four reads a day do not need it.
- Live updates on the page; it loads on navigation (AC 2.8).

### Testing

- **Unit (Vitest):** `buildStackSearchGroups` (order, groups of 8, 40 terms → 5 groups, encoding of `C#`, `C++`, `CI/CD`, `.NET`, the `%22` in `sortBy`/`datePosted`, empty input); `maskAlertFeedUrl` (`/1/42` → `…142`, short runs); URL pattern table (every Gherkin row); `parseAlertFeed` (each fixture, DOCTYPE, malformed, empty body, HTML, RSS 2.0, 100-entry cap, date fallbacks); target extraction (redirect, encoded `url`, direct link, missing param, look-alike hosts, `http:`, `/feed/`, trailing slash, query, fragment); plain text and caps after cleaning; `matchTechnologies` (Java/JavaScript, ReactJS, React Native, entered form, dedupe); the classifier for each failure; the email section (order, ≤ 10 plus "more", no snippet, masked failures, unverified and empty-criteria states, escaping).
- **Int-spec (real Postgres via the existing testcontainers setup, `test/stack-posts*.int-spec.ts`):** routes with session and CSRF; verification rules with a pinned `CLOCK`; registration happy and every refusal with no request (MSW request log), with the six fetch reasons served by MSW handlers (DNS failure = `HttpResponse.error()`, timeouts with the client's timeout injected small, a streamed body past the cap, 3xx); concurrency (parallel identical registrations, the tenth slot); the worker job (`StackPostJobs.runRead()` called directly): pause skip with a run row, unverified skip, one feed failing and others reading, retry counts and delays with an injected `sleep`, removal mid-run, retention order, no spend or AI rows; the posts list (order, ties, 51/2,000 rows, page past the end, invalid page); the summary window (sent, failed and never-sent cases, claim boundary).
- **Outbound audit (AC 6.4, 6.7):** MSW `setupServer` with `onUnhandledRequest: "error"` across page APIs, registration, a scheduled run and summary render. A recorder on `globalThis.fetch` asserts that the only host is `www.google.com`, only on `/alerts/feeds/` paths. SMTP goes to the existing `fake-smtp` support, so no live Google, LinkedIn, Gmail or Anthropic.
- **Separation (AC 9):** the existing discovery, ranking, submission and notification suites run unchanged (apart from the new summary section). One test asserts `BOARD_API_HOSTS` lacks `www.google.com`. A static test asserts no file under `discovery/`, `submission/` or `ai/` imports `stack-posts/`.
- **Web (Vitest + Testing Library, as existing pages):** section order, empty states derived from the three queries, field-error mapping for every `problem`, `?page=` normalisation, external-link attributes, copy announcements. Designer review and QA use seeded rows (and the optional test origin if DevOps adds it).

### Impact on existing code

- `board-http.ts`: export `BOARD_RETRY_DELAYS_MS`, `BOARD_TIMEOUT_MS` and `BOARD_MAX_BYTES` (rename only, no behaviour change) so the "no looser" test compares real values.
- `packages/contracts/src/errors.ts`: add `alert_feeds_not_verified`; widen `fieldErrors`. `api-exception.ts`: map it to 409 with its message. Contract version: the next free minor after merging origin/main (origin/main slice 8 and EPIC-0004 both claim v1.12.0; EPIC-0005 takes v1.13.0 or later; final label after the rebase: v1.14.0). Update `api-contract.md` through the existing doc check (`api-contract-doc.spec.ts`).
- `notification/email-content.ts`, `notification-sender.ts`: summary input and section, new block kind. `notification.module.ts` imports the summary reader.
- `worker.module.ts`: import `StackPostsWorkerModule`; `app.module.ts`: import `StackPostsModule`.
- Web: `pages/stack-posts`, `entities/stack-post`, `entities/alert-feed`, `features/register-alert-feed`, `features/remove-alert-feed`, `features/verify-alert-feeds`, route `/stack-posts`, sidebar entry (Work group after Documents, `Newspaper`, D-E5-6), skeleton in `page-skeletons`.

### Risks

- **Real feed shape unconfirmed.** Mitigation: tolerant parser, to-confirm fixture, visible `not_a_feed`. Action before release: one real, sanitised feed saved as a fixture by a person, never fetched by CI.
- **Google may answer automated reads with a consent or "sorry" redirect.** That surfaces as `redirected`. No workaround is planned, because following it is forbidden.
- **Undici behaviour for `redirect: "manual"`** returns the 3xx response in Node 22+. An int-spec pins it so a runtime upgrade cannot silently start following redirects.
- **Migration number churn** (D-E5-9): Backend must re-check the number after each rebase or merge.

### Blockers

None. The Designer's `BLOCKER[architect]` is resolved here:
- The six reason codes (`not_reachable`, `unexpected_response`, `redirected`, `not_a_feed`, `too_large`, `timed_out`) are returned as 400 `bad_request` with `fieldErrors: [{ field: "url", position: null, problem: <code> }]`, and the same codes are stored by scheduled reads.
- The not-verified refusal is 409 `alert_feeds_not_verified`.
- The posts list returns `totalCount` and `totalPages`.
- The mask is computed server-side and returned as `maskedUrl`.

### TL;DR for downstream agents

EPIC-0005 is one new NestJS module, `apps/api/src/stack-posts/`, plus pure helpers in `packages/contracts`. Migration `0013-stack-posts` (numbered after both 0011s; re-check after rebase) adds `alert_feed_verification` (singleton), `alert_feed` (URL pattern `check`, label, last read, last failure code), `stack_post` (exactly eight fields; `published_at` null means "Found") and `stack_post_run`. A pg-boss job `stack-posts.read` runs at `0 2,8,14,20 * * *` Africa/Lagos as a singleton with no job retries. It skips (and records why) under the global pause or without verification, reads each feed with up to 3 attempts on 429/5xx, stores posts with `on conflict (canonical_url) do nothing`, and then applies retention (90 days, then the newest 2,000 by first seen). The only outbound code is `alert-feed-http.ts`. It accepts only `https://www.google.com/alerts/feeds/{digits}/{digits}`, rebuilds the URL from a constant origin, uses `redirect: "manual"`, a 10 s timeout and a streamed 1 MiB cap, and classifies every failure into six codes. Those codes are the registration's 400 `fieldErrors` on `url` and the stored scheduled-read failure. Feeds are parsed with `saxes` (DOCTYPE refused). Targets are read from the `google.com/url` `url` parameter and never requested. Only `https` `linkedin.com` `/posts/` and `/pulse/` are kept, canonicalised to `https://www.linkedin.com` + path. Matching reuses `nameAppearsInQuote` once at store time. Search links come from `buildStackSearchGroups` in contracts, built in the browser for the page and server-side for the email; there is no new endpoint for them. The daily summary gains a section whose "new" window runs from the last sent summary's claim time to this one's (else 24 h), with no snippets and masked failures. **Backend:** keep the registration check order (validate → 409 `alert_feeds_not_verified` → limit → duplicate → one fetch → locked insert) and never let a URL into a log or error. **Frontend:** map `fieldErrors.problem` to slots, derive empty states from `verification`, `feeds` and `totalCount`, and never expect a full feed URL after the 201. **DevOps:** no new service or secret; the optional `ALERT_FEED_TEST_ORIGIN` must be refused in production. **Security:** the boundary is ADR 0012: one exact-path client, no redirects, no fetch of entry links, plain-text storage.

### Revision r1 (follow-ups)

Run `epic-0005-f`, scope `.runs/epic-0005-f/scope.md`, Candidate decisions D-E5-10 to D-E5-16. Everything above is unchanged. This section decides items 1, 2 and 4 of the scope and is **binding** where it says so. The six Google-facing reason codes (`not_reachable`, `unexpected_response`, `redirected`, `not_a_feed`, `too_large`, `timed_out`) do not change.

#### Item 2 (CR-E5-03): an internal error during a scheduled read leaves the feed's state alone (**binding**)

Decision: when a scheduled read of one feed throws anything other than an `AlertFeedError` with one of the six codes (a database error in `recordRead`, a bug in `parseAlertFeed` or `toStackPosts`, `url_not_allowed` on a stored URL), the reader does not touch `alert_feed`. `last_read_at`, `last_failure_reason` and `last_failed_at` keep their values. The run records the failure instead:

- `feedsFailed` counts it, as today, so `stack_post_run.feeds_failed` and the run log line still show it.
- One `error` log line per feed: `Alert feed {id} ({mask}) read failed: internal error {error.name} at {frame}`, where `{frame}` is the first stack frame under `apps/api/src/` reduced to `file:line` (for example `stack-post-builder.ts:152`). Never `error.message`, never `error.cause`, never a feed URL. ADR 0012's rule for fetch errors applies to every error in this catch.
- The catch-all stays, so one feed still never stops the others (AC 4.5).

No seventh reason code. Rationale:

1. A reason code is something the Candidate reads as a fact about their feed. An internal error is a fact about Eve. "Unexpected response" blames Google and is false. A new phrase like "Eve couldn't process this feed" is true but gives the Candidate nothing to do: they cannot fix Eve, and removing and re-adding the feed would not help.
2. A seventh code needs a migration to widen the `alert_feed.last_failure_reason` check. D-E5-17 reserves migration `0014` for EPIC-0003, so this follow-up would push EPIC-0003 to `0015` for a code that only the operator acts on.
3. A seventh code also widens `alertFeedFailureReasonSchema`, which the registration field problems spread. Registration already turns an internal error into `500 internal_error` (copy `C-SP-FEED-ERR-NET`), so it does not need one.
4. The stale "Last read {datetime}" line already tells the Candidate that nothing new arrived. The operator finds the cause in the log line above. If an internal error repeats on one feed, that is a bug to fix, not a state to show.

Trade-off accepted: a feed that was failing with, say, `timed_out` and then hits an internal error keeps showing "Timed out" with its older time. That was true when recorded and the time says so.

Contract: no change.

#### Item 4 (CR-E5-04, SEC-E5-06): one length rule and a control-character rule for label and basis (**binding**)

**Length.** A label or basis is trimmed with `String.prototype.trim()` and then counted in Unicode code points (`[...text].length`). Limits: label 60, basis 500. This is the only rule, used in three places:

| Place | Today | After r1 |
|---|---|---|
| Web (`manage-alert-feeds/model/validation.ts`, basis counter) | code points | unchanged, but imports the shared helper |
| API helper (`stack-posts/field-errors.ts`) and the zod request schemas in `packages/contracts/src/stack-posts.ts` | UTF-16 code units (`.length`, zod `.max`) | code points, through the shared helper; zod `.max()` on these two fields becomes a `.refine` on the helper |
| Postgres (`char_length` in the `0013` checks) | code points (UTF-8 database) | unchanged, no migration |

Add to `packages/contracts/src/stack-posts.ts`: `codePointLength(text: string): number`. Consequences worth stating: an emoji built from several code points (a flag, a ZWJ family) counts as several; CRLF in a basis counts as 2. The helper text "Up to 60 characters" and the counter "{n} of 500" mean code points. Lone surrogates in JSON are replaced with U+FFFD by the UTF-8 encoder before Postgres sees them, so they count as one and cannot cause an error.

**Control characters.** After trimming:

- `label` must contain no character in U+0000 to U+001F or U+007F. A label is one line in the list, the email and the logs, so tabs and line breaks are refused too.
- `verificationBasis` must contain no character in U+0000 to U+001F or U+007F, except TAB (U+0009), LF (U+000A) and CR (U+000D). The basis is a textarea and line breaks are normal there.

A refused value is a `400 bad_request` with a field error, never a 500. Problem code: **`invalid_characters`**, new in `stackPostsFieldProblemSchema`. I checked the existing codes: `invalid` already means "not a string" and the web maps it to the length and missing lines, so reusing it would show the wrong copy; `entry_disallowed_characters` belongs to the Job criteria schema and its `entry_` prefix means a list position. Add `hasDisallowedControlCharacters(text: string, opts: { allowLineBreaks: boolean }): boolean` beside `codePointLength`, used by the web check, the API helper and the zod schemas.

Per field, the server reports the first that applies: `missing` (basis blank after trimming), then `invalid_characters`, then `too_long`. All fields are still reported together (CR-E5-01). The web runs the same checks on submit and shows the new copy (`C-SP-FEED-LABEL-ERR-CHARS`, `C-SP-VERIFY-BASIS-ERR-CHARS` in copy deck r1).

Tests: one int test per field with a raw U+0000 in the JSON body (`"lab\u0000el"`, `"basis\u0000x"`) expects 400 with `invalid_characters` and nothing stored; one with a tab in a label; one basis with line breaks that saves; unit rows for 60 and 61 code points of a 2-unit emoji on both client and server.

#### Item 1 (CR-E5-02): tokenise each entry once and look criteria up in an index (**binding approach**)

Today `matchTechnologies` calls `nameAppearsInQuote` once per criteria entry, and each call tokenises the whole title and snippet and recomputes the known multi-word spans. The cost is criteria × text, with a large constant: 40 entries × 100 entries × 1,000 characters took 8,185 ms in CR-E5-02.

Approach:

1. **Index the criteria once per run or registration.** Build `Map<normalisedName, enteredForm>` from Frameworks then Technologies, first entry wins (the existing dedupe). Record the largest token count among the keys as `maxTokens` (at most 12, `MAX_NGRAM`).
2. **Per feed entry, tokenise once.** Normalise and tokenise `title + " \n " + snippet` once, and compute the known spans once.
3. **Walk the token runs once.** For each run of 1 to `maxTokens` tokens, normalise it and look it up in the map. A hit counts unless the run lies inside a longer known span whose canonical form differs (the existing "React Native" is not "React" rule). For each token that contains `/`, look up each part (the existing "React/Redux" rule).
4. **Return matches in criteria order**, entered form, each once, as today.

Where it lives: a new exported function next to `nameAppearsInQuote` in `discovery/technology-extraction.ts` (for example `namesAppearingInText(index, text)`), reusing the private `tokenise`, `normaliseForQuote` and `knownSpans`. `nameAppearsInQuote` and every discovery test stay unchanged (AC 9.3 asks for unchanged tests, not unchanged files). Copying the rule into `stack-posts/` is ruled out: two implementations of the same matching rule would drift.

Equivalence: a unit test runs the old loop (`nameAppearsInQuote` per entry) and the new function over every existing `matchTechnologies` case plus a generated table (aliases, `/`-joined tokens, React Native, Java and JavaScript, Preact, repeated names, 40 criteria) and expects identical output.

Timing budget (**binding**): in `stack-posts-pure.spec.ts`, reuse `COST_BUDGET_MS = 1_000`. Input: 100 entries (`MAX_ENTRIES`), each with a 300-character title and a 1,000-character snippet of mixed words and technology names, against 40 criteria entries (20 Frameworks, 20 Technologies, up to 40 characters each, including multi-word names). `toStackPosts` over all of it must finish within 1,000 ms, measured once after one warm-up call. That is about 8 times under the old cost and well above the expected linear cost, so it does not flake. `MAX_ENTRIES` stays 100.

#### Contract handoff: v1.15.1

Patch release over v1.14.0, for the Backend Engineer's `api-contract.md` changelog and the EPIC-0001 index:

- `stackPostsFieldProblemSchema` gains `invalid_characters` (fields `label` and `verificationBasis` only). Clients with a non-exhaustive map fall back as they do today; the web adds the two new copy keys.
- `label` and `verificationBasis` lengths are counted in code points after trimming, and control characters are refused as above. A value the old schema refused with a 500 now gets a 400 field error.
- New shared helpers `codePointLength` and `hasDisallowedControlCharacters` in `packages/contracts`.
- No route, status, error code, response shape or migration changes. Item 2 and item 1 change no contract.

### Revision r2 (repair wave 2, F-QA-E5F-01)

**Problem.** A write (scheduled read or registration) stamps `first_seen_at` with the app clock before its transaction commits. A summary that claims after the stamp but reads before the commit cannot see the row, and the next summary's window starts at that claim, past the stamp. The post is in neither email, which breaks daily-summary.feature @ac-8.2.

**Options weighed.**

| Option | Race-free? | Schema change | Verdict |
|---|---|---|---|
| A. Stamp `clock_timestamp()` as the last statement before commit | No. Commit is not atomic with the statement, so a claim can still land between the stamp and the commit. Also drops the injected clock that tests and D-E5-3 boundaries rely on. | None | Rejected |
| B. Commit-ordered high-water mark (sequence, `xmin`, `pg_snapshot_xmin`) as the window bound | Yes, if done right. It needs a new column on `stack_post` and on `notification_outbox`, and snapshot arithmetic that is hard to review. | Migration | Rejected: more than needed |
| C. `summarised_by` marker: the summary takes every post not yet summarised | Yes. But a failed send must undo its marks, the first summary's 24 h rule (D-E5-3) needs a separate time bound, and retention interacts with unmarked rows. | Migration | Rejected: changes D-E5-3 semantics |
| **D. Advisory lock plus re-stamp past the latest claim** | Yes (argument below) | **None** | **Chosen** |

**Design (binding).** One transaction-scoped advisory lock, `SUMMARY_WINDOW_LOCK_KEY` (`stack-posts.repository.ts`).

- Every transaction that inserts posts ends with two statements, run only when it inserted rows. First, `pg_advisory_xact_lock_shared(key)`. Then `update stack_post set first_seen_at = greatest(first_seen_at, max(daily_summary claimed_at) + 1 ms)` for the rows it inserted.
- The summary reads its count and its rows in one transaction that first takes `pg_advisory_xact_lock(key)` exclusively.

**Why exactly one summary.** Let S be a summary claimed at C, and W a write whose final stamp is F.

- If W takes the shared lock before S's read: S waits for W's commit and sees the row. W's `max(claimed_at)` either saw C (then F > C, so S excludes the row and the next summary, whose window starts at C, lists it) or did not (then F is W's own stamp, and the row falls in S's window or the next by its time; the windows meet exactly).
- If W takes the shared lock after S's read: S's claim committed before S's read. W's update runs in a later statement snapshot under READ COMMITTED, so it sees C and sets F > C. S could not see the row; the next summary's window (C, C2] or a later one lists it.
- In no case is F ≤ C while S cannot see the row. That case is the old defect.

**Scope and limits.**

- The windows, `lower`/`upper`, the first summary's 24 h rule (D-E5-3) and the sent/failed rules are unchanged. A failed summary still moves no `lower`. A post raised past a failed claim falls in the retry's or the next summary's window, because both claim later.
- Writes wait at most for one summary's two short `stack_post` queries. A summary waits at most for the in-flight writes' last statement and commit. Both stay bounded by the existing per-process statement timeouts.
- "Found" times on the page can move forward by the gap between a write's stamp and a concurrent claim, normally milliseconds. Raising the time never hides a post from the page or from retention.
- No migration, contract or route change. Contract version stays v1.15.1.

**Tests.** Each half of the fix has its own guard in `stack-posts-races.int-spec.ts` @ac-8.2:

- Re-stamp: "first seen before this summary's claim but committed after it rendered" parks the writer after its insert, before `settleFirstSeen`. It was `it.fails` (red: `expected +0 to be 1`) and is now a normal `it`. It fails if the re-stamp is removed (QA mutation B). It does not exercise the lock.
- Window lock (repair wave 3, CR-E5F-01/02, F-QA-E5F-04): "first seen before this summary's claim, re-stamped but not committed when it claims and reads" parks the writer in an `after update` trigger, so after the re-stamp and before commit, while a summary claims and renders. It fails with `expected +0 to be 1` when the writer's shared lock is removed and when the summary's exclusive lock is removed (mutation runs recorded in `backend-report.md`, "Repair wave 3").
- The other two @ac-8.2 cases and `stack-posts-summary.int-spec.ts` guard the unchanged window semantics only. They do not guard this fix.

### Revision r3 (repair wave 3, CR-E5F-01, CR-E5F-03, CR-E5F-07)

**Matcher cost on text that expands under NFKC (CR-E5F-07).** The title and snippet caps (300 and 1,000 UTF-16 units, AC 5.5) apply before normalisation. NFKC can expand one character up to 18 times (U+FDFA gives 18 characters and 4 words), so 100 entries at the caps filled with U+FDFA took about 4.5 s of CPU against the 1,000 ms budget. `namesAppearingInText` now takes the title and snippet as separate fields and bounds each field's normalised form by the field's raw length:

- at most 4 times its length in characters, cut at a token boundary;
- at most `ceil(length / 2)` tokens.

Ordinary text never reaches either bound. A token needs a character and a separator, and the largest ordinary growth is "…" to "..." (3 times, one token). For that text the result is unchanged and equals the per-criterion `nameAppearsInQuote` rule; the generated 2,000-text table and the mixed-criteria rows (now including "…", "ﬁ", "½", "™", full-width and squared forms) still agree.

**Intentional divergence, pathological input only.** In a field whose characters expand into several words (U+FDFA, U+FDFB, "⑴", U+337F and the like) or grow over 4 times, names after the cut are not found. A cut never creates a match, and it never joins the end of the title to the start of the snippet. Measured worst cases (least of 5, CPU): plain caps 254 ms; U+FDFA 713 ms; U+FDFB 679 ms; U+337F plus space 576 ms (host load about 50).

**Budget measurement (CR-E5F-01).** The 1,000 ms budget is unchanged. The test now takes the least of 5 calls after a warm-up, measured as process CPU time, so other processes cannot push a fast matcher over the budget while a slow one is over it on every call. The random-table test and the lint guard have explicit timeouts; the lint guard warms ESLint in `beforeAll` (CR-E5F-03).

No migration, contract or route change. Contract version stays v1.15.1.

### Revision r4 (follow-ups batch 2)

Run `epic-0005-g`, scope `.runs/epic-0005-g/scope.md`, Candidate decisions D-E5-22 and D-E5-23. Everything above is unchanged except where this section says it replaces a sentence. Binding where it says so. Inputs: `security-review.md` and `security-review.r2.md` (run `epic-0005-f`), `security-review.md` (run `epic-0005-f2`, SEC-E5F-05), code reviews attempt 1 and 2 (CR-E5F-03 to 05), `design-review.md` (N-7, N-9), and the code at `3cd50ff`.

#### Item 3 (SEC-E5F-04, CR-E5F-03): bounded lock waits on registration and on the summary read (**binding**)

Both transactions call `applyTransactionTimeouts` (`apps/api/src/db/transaction-timeouts.ts`) as their first statement, with a constant built by `transactionTimeouts`, as every main-branch transaction that waits on a lock does (QA-G5-2).

| Path | Process (pool `statement_timeout`) | Constant, file | `lock_timeout` | `statement_timeout` (local) | Locks it waits on |
|---|---|---|---|---|---|
| Registration, `insertFeedWithPosts` | api (5 s) | `REGISTER_FEED_TIMEOUTS`, `stack-posts.repository.ts` | 3,000 ms | 10,000 ms | `alert_feed_verification` row `FOR UPDATE`; `pg_advisory_xact_lock_shared(SUMMARY_WINDOW_LOCK_KEY)` in `settleFirstSeen` |
| Summary read, `StackPostsSummaryReader.summary` window transaction | worker (60 s) | `SUMMARY_READ_TIMEOUTS`, `stack-posts-summary.ts` | 5,000 ms | 10,000 ms | `pg_advisory_xact_lock(SUMMARY_WINDOW_LOCK_KEY)` |

Why these values:

- Registration copies `SAVE_TIMEOUTS` (3 s / 10 s), the other api write a person waits for. The Candidate has already waited for the outbound fetch (up to 10 s), so the lock wait is the shorter of main's two lock bounds. The summary holds the exclusive lock for two indexed reads of at most 2,000 rows, normally milliseconds, so 3 s only fires when the database is in trouble.
- The summary copies main's worker default (5 s / 10 s, `CLAIM_TIMEOUTS`). It replaces the 60 s pool bound, so a stuck summary gives up in seconds and the sender's retry takes over.
- In both, the lock bound is strictly shorter than the local statement bound, so a timed-out wait ends with `55P03 lock_not_available`, never `57014`. `transactionTimeouts` enforces this at module load, and the guard spec `no source file sets lock_timeout except through the transaction-timeouts helper` keeps applying.

`recordRead` (scheduled read, worker) is not changed. Its waits are bounded by the 60 s worker pool, and either error code already takes the r1 item 2 path (feed state untouched, logged, the next read stores the posts). It is not in this scope.

**Registration on a lock timeout (binding).** `StackPostsService.register` catches an error from `insertFeedWithPosts` for which `isLockTimeout(error)` is true (reuse the exported helper in `discovery/discovery.repository.ts`, or move it to `db/transaction-timeouts.ts` and re-export; Backend chooses) and throws `503 service_unavailable` with header `Retry-After: 5`. Nothing was stored, because the transaction rolled back. The fetch is not retried by the server.

- Code: reuse the existing `service_unavailable` (503, message "The service is unavailable. Try again shortly."). No new `ApiErrorCode`. A new code would be a minor contract release for a state only the web acts on, and every existing client already treats a 503 as retryable.
- `Retry-After: 5` (seconds): 3 s of lock wait plus margin. `ApiException` gains `retryAfterSeconds` on `service_unavailable` too, and `ApiExceptionFilter` sends the header for either code. The body never carries it, as for `too_many_requests`.
- Any other error from the transaction keeps today's behaviour (`500 internal_error`).
- Web: `POST /alert-feeds` answering `503` with code `service_unavailable` shows the new slot `C-SP-FEED-ERR-BUSY` in the form alert instead of `C-SP-FEED-ERR-NET`. The 5xx message is still never shown (EPIC-0004 r1 rule). Input is kept and focus goes to the alert, as for `C-SP-FEED-ERR-NET`. The web does not retry by itself.
- The verification save (`PUT`) and feed removal set no timeouts and are not changed.

**Summary on a lock timeout (binding).** No special case. `summary()` throws, `NotificationSender.sendOne` catches it as a non-`MailerError` and records `last_error = 'unknown'` with the existing backoff (1, 5, 15, 60 minutes, `MAX_ATTEMPTS = 5`), then `failed`. Each retry claims at a later time, and r2 already covers a failed claim: it moves no window bound. No new `last_error` value, so no migration. The sender's existing warn line ("not sent (unknown), attempt n of 5") is the operator's signal.

Tests: an int test holds `pg_advisory_xact_lock(SUMMARY_WINDOW_LOCK_KEY)` in a second connection, registers a feed, and expects `503`, `service_unavailable`, `retry-after: 5` and no `alert_feed` row, within 3 to 5 s. A second holds the verification row `FOR UPDATE` and expects the same. A third holds the exclusive key from outside the summary and expects the summary send to be recorded as attempt 1 with `last_error = 'unknown'` and a `next_attempt_at` 1 minute later. A unit test asserts both constants (3,000 / 10,000 and 5,000 / 10,000).

#### Item 4: small text and log fixes (**binding**)

**SEC-E5F-02: refuse C1 controls, bidi controls and three invisible characters in label and basis.** `hasDisallowedControlCharacters` (`packages/contracts/src/stack-posts.ts`) widens. After trimming, both fields refuse:

| Set | Code points | Label | Basis |
|---|---|---|---|
| C0 and DEL (r1) | U+0000–U+001F, U+007F | refused | refused, except TAB, LF, CR |
| C1 controls | U+0080–U+009F (includes NEL U+0085) | refused | refused |
| Bidi controls (Unicode `Bidi_Control`) | U+061C, U+200E, U+200F, U+202A–U+202E, U+2066–U+2069 | refused | refused |
| Invisible format characters | U+200B (zero-width space), U+2060 (word joiner), U+FEFF (BOM) | refused | refused |

Allowed: U+200C (ZWNJ) and U+200D (ZWJ), which Persian and Indic text and emoji sequences need, U+00A0 (no-break space) and every other printable character.

Rationale: a label is shown on the page, in the daily email (where `untrusted()` defangs URLs but keeps bidi controls) and next to the feed mask. A bidi override can reorder its own line so the mask or the reason appears to say something else. C1 controls and the three invisible characters have no use in a typed label or basis and only show up from bad pastes. Refusing is the same code path and the same copy as r1. SEC-E5F-02 rated it Info because Eve has one Candidate, and that stays true. The fix costs almost nothing, closes the question if labels ever become shared, and keeps the rule "what you see is what Eve stores".

- Problem code: reuse `invalid_characters`, same fields, same order (`missing`, then `invalid_characters`, then `too_long`). The copy lines `C-SP-FEED-LABEL-ERR-CHARS` and `C-SP-VERIFY-BASIS-ERR-CHARS` already say "hidden character" and need no change.
- The existing tests that accept `"React\u0085posts"` (`field-errors.spec.ts`, `stack-posts.int-spec.ts`) flip to refused. `"React\u00a0posts"` stays accepted. Add one row per new set on both fields, plus a ZWJ emoji family accepted on the label.
- Values stored before this change are not rewritten. No migration: the `0013` checks stay length-only.

**SEC-E5F-03: take the frame from the stack frames, not from message lines.** `ownFrame` scans only the frames, found like this:

1. `header = Error.prototype.toString.call(error)` inside a `try` (a throwing `name` or `message` getter gives `unknown`).
2. If `error.stack` starts with `header + "\n"`, the frames are the rest. V8 formats `stack` as exactly that header, then one line per frame (checked on Node 26: multi-line messages and multi-line names both match).
3. Otherwise (the message or name changed after `stack` was first read, or the stack is not V8-shaped) return `unknown`. Never guess where the message ends.
4. In the frames, only lines that start with four spaces and `at ` count. The existing `node_modules` skip and the `OWN_FRAME` pattern stay.

Rejected: `Error.prepareStackTrace` or call-site objects. The hook is process-wide and would change every stack Nest and pg format.

Tests: the security probe (a multi-line message whose second line is `    at x (/src/www.google.com.ts:1:1)`) gives the real frame, never `www.google.com.ts`; a message changed after `stack` was read gives `unknown`; the existing CR-E5-03 cases are unchanged.

**SEC-E5F-05 and CR-E5F2-01: correct the r3 sentence and stop the cut from exposing a shorter name.** r3 says "A cut never creates a match". That was false: when the token cap ends a field inside a known multi-word name, the shorter name inside it is no longer masked (security probe: title `"\uFDFA\uFDFA React Native"` with criteria React and React Native gave `["React"]`; the uncut text gives `["React Native"]`).

Decision: resolve it, so the sentence becomes true. `fieldTokens` also returns up to 3 lookahead tokens (`MAX_KNOWN_SPAN - 1`) after the cut, taken from at most 160 normalised characters after it (4 × the 40-character criteria entry limit, more than any known multi-word form). `knownSpans` runs on kept tokens plus lookahead. The n-gram lookup still runs only on kept tokens. So a known name that crosses the cut masks the shorter names inside it, and is itself not found, because names past the cut are never found. The added cost is at most 3 tokens and 160 characters per field.

The r3 sentence "A cut never creates a match, and it never joins the end of the title to the start of the snippet." is replaced by: "A cut only removes matches: names after it, and names that cross it, are not found. A known multi-word name that crosses the cut still masks the shorter names inside it. A cut never joins the end of the title to the start of the snippet." The `fieldTokens` comment says the same.

The same mechanism as `rightContext` in `verifyTechnologies`, which CR-E5F2-01 (run `epic-0005-f2` code review) names as the required change. The test named "a cut never creates a match" in `stack-post-match.spec.ts` now tests that, and the title and snippet join check moves to its own test.

Tests: the security probe expects `[]` for criteria React and React Native, `[]` for React alone and `[]` for React Native alone; the CR-E5F2-01 probe (title `"\uFDFA\uFDFA\uFDFA React Native zzzz"`, snippet `"x"`, Frameworks `["React"]`) expects `[]`; a sweep over 1 to 40 leading U+FDFA characters before "React Native" never returns `["React"]`; the generated equivalence table still agrees on ordinary text.

**CR-E5F-05: locate the dashboard link by identity, not by position.** `renderDailySummary` keeps its dashboard link block in a constant and passes it to `render` as `{ textTail: { link: dashboardLink, summaryLine } }`, replacing `textSummaryLine`. `render` builds the text part as: every block except that object (compared with `!==`), the footer, the link, then the summary line. If the object is not in `blocks`, `render` throws (a programming error; the sender records it as an `unknown` failure and a unit test pins it). No match by `kind` or label: another link block may come last in a future change. The rendered output is byte for byte the same; the existing `dr2-summary-text` test guards it.

#### Item 2 (SEC-E5F-01, CR-E5F-04): lint guard target rule set

ADR 0012 now lists the target rule set and states that ESLint is defence in depth, not a sandbox. Backend implements it in `apps/api/eslint.config.js` and adds every probe from SEC-E5F-01 and CR-E5F-04 to `stack-posts-lint-guard.spec.ts`, each expecting its rule ID, plus one check that the current `src/stack-posts` sources lint clean.

#### Contract handoff: v1.15.2

Patch over v1.15.1:

- `invalid_characters` on `label` and `verificationBasis` also covers C1 controls, bidi controls, U+200B, U+2060 and U+FEFF. A value v1.15.1 stored is now a 400 field error.
- `POST /v1/stack-posts/alert-feeds` may answer `503 service_unavailable` with `Retry-After: 5` when a database lock wait times out. Nothing is stored. Retry the same request.
- No new error code, field problem, route, response shape or migration.

#### TL;DR for downstream agents (r4)

Registration and the summary read set `lock_timeout` 3 s / `statement_timeout` 10 s and 5 s / 10 s through `applyTransactionTimeouts`. A registration lock timeout returns `503 service_unavailable` with `Retry-After: 5`, and the web shows `C-SP-FEED-ERR-BUSY`. A summary lock timeout is an ordinary failed send, retried by the existing backoff. Label and basis also refuse C1, bidi and three invisible characters with the existing `invalid_characters`. The log frame comes from the frames after V8's header, or `unknown`. A cut never exposes a shorter name, using 3 lookahead tokens. The email reorder finds the dashboard link by identity. Contract v1.15.2.
