# EPIC-0005 API contract handoff: Stack posts

Owner: Backend Engineer. Contract version `v1.15.2`, a patch over `v1.15.1` (EPIC-0005 follow-ups batch 2, run `epic-0005-g`, architecture.r1.md "Revision r4"). `v1.15.1` was a patch over `v1.14.0` (EPIC-0005 follow-ups, run `epic-0005-f`; developed as `v1.14.1` and renumbered at the merge with EPIC-0004 SEC-006 `v1.15.0`, which changes no Stack posts route). `v1.14.0` was additive over EPIC-0004 `v1.13.0` (EPIC-0004 was developed as `v1.12.0` and this contract as `v1.13.0`; both were renumbered at the merge, see the EPIC-0001 `api-contract.md` changelog). Derived from the code at branch `feat/epic-0005-follow-ups` (controller `apps/api/src/stack-posts/stack-posts.controller.ts`, service `stack-posts.service.ts`, field errors `field-errors.ts`, schemas `packages/contracts/src/stack-posts.ts`, links `packages/contracts/src/stack-search-links.ts`). Integration tests that exercise every rule below: `apps/api/test/stack-posts.int-spec.ts`.

Source of truth for types: `@eve/contracts`. Import the constants, schemas and helpers. Do not retype them.

New exports:

- Paths: `STACK_POSTS_PATH` (`/v1/stack-posts`), `ALERT_FEEDS_PATH` (`/v1/stack-posts/alert-feeds`), `ALERT_FEED_VERIFICATION_PATH` (`/v1/stack-posts/alert-feeds/verification`).
- Limits: `ALERT_FEED_LIMIT` (10), `ALERT_FEED_LABEL_MAX` (60), `VERIFICATION_BASIS_MAX` (500), `ALERT_FEED_URL_MAX_LENGTH` (512), `STACK_POSTS_PAGE_SIZE` (50), `STACK_POST_TITLE_MAX` (300), `STACK_POST_SNIPPET_MAX` (1000).
- Validation helpers: `ALERT_FEED_URL_PATTERN`, `isAlertFeedUrl(trimmed)`, `isCalendarDate(value)`, `STACK_POSTS_PAGE_PATTERN`.
- v1.15.1 text helpers: `codePointLength(text)` and `hasDisallowedControlCharacters(text, { allowLineBreaks })`. The web form, the API and the zod schemas all use these two, so the client and the server agree on every label and basis. v1.15.2 widens `hasDisallowedControlCharacters` (see "Text rules"); the signature is unchanged.
- Display helpers: `maskAlertFeedUrl(url)`, `alertFeedFailureReasonSchema`, `AlertFeedFailureReason`, `ALERT_FEED_FAILURE_PHRASES`, `alertFeedFailurePhrase(code)`.
- Schemas and types: `alertFeedVerificationRequestSchema`, `alertFeedVerificationSchema`, `registerAlertFeedRequestSchema`, `alertFeedSchema`, `alertFeedsResponseSchema`, `registerAlertFeedResponseSchema`, `stackPostKindSchema`, `stackPostSchema`, `stackPostsResponseSchema`, `stackPostsFieldSchema`, `stackPostsFieldProblemSchema`, `stackPostsFieldErrorSchema`, plus the inferred types (`AlertFeed`, `AlertFeedsResponse`, `RegisterAlertFeedResponse`, `StackPost`, `StackPostsResponse`, `StackPostsFieldError`, …).
- Search links: `buildStackSearchGroups(frameworks, technologies)`, `StackSearchGroup`, `STACK_SEARCH_GROUP_SIZE` (8), `LINKEDIN_CONTENT_SEARCH_BASE`, `GOOGLE_SEARCH_BASE`, `GOOGLE_ALERTS_URL`.
- Error code: `alert_feeds_not_verified` in `apiErrorCodeSchema`.

## Base URL

Unchanged. Local api is `http://127.0.0.1:3000` behind the Vite dev proxy. Production is the same origin as the dashboard. Every path is under `/v1`.

## Authentication

Unchanged (EPIC-0001 "Authentication"). Every route below needs the Candidate's session cookie. `PUT`, `POST` and `DELETE` also need the `x-csrf-token` header (`CSRF_HEADER`) with the token from `GET /v1/session`. The installation has one user, the Candidate; no other role exists.

| Failure | Status | `code` |
|---|---|---|
| No session cookie | 401 | `unauthenticated` |
| Session expired | 401 | `session_expired` |
| Write without a valid CSRF token (session present) | 403 | `csrf_invalid` |

The session check runs before the CSRF check. A refused write changes nothing and makes no feed request.

## Common response envelope

None. Success bodies are the resource itself. Every Stack posts response carries `cache-control: no-store`.

## Error format

The envelope is unchanged: `{ "error": { "code", "message", "fieldErrors"? } }` (`apiErrorResponseSchema`, strict).

**`fieldErrors` (v1.14.0, `invalid_characters` added in v1.15.1, widened in v1.15.2).** On `400 bad_request` from a Stack posts route, `error` may carry `fieldErrors` with the `stackPostsFieldErrorSchema` shape. They never echo a submitted value.

```ts
fieldErrors?: Array<{
  field: "url" | "label" | "verifiedOn" | "verificationBasis" | "page"
  position: null
  problem:
    | "invalid" | "missing" | "too_long" | "future_date"         // verification, label, page
    | "invalid_characters"                                         // v1.15.1: label, verificationBasis
    | "invalid_format" | "duplicate" | "limit_reached"           // url, before any fetch
    | "not_reachable" | "unexpected_response" | "redirected"     // url, after the one fetch
    | "not_a_feed" | "too_large" | "timed_out"
}>  // at least 1 item when present
```

A `400 bad_request` with `fieldErrors` lists **every** bad field of the body in one response (v1.15.1, CR-E5-01). Each field appears at most once.

A `400 bad_request` **without** `fieldErrors` means the body cannot be named by field: it is not a JSON object, or it has a key the schema does not allow. Show the generic form error in that case.

**New error code.**

| `code` | HTTP | `message` | When |
|---|---|---|---|
| `alert_feeds_not_verified` | 409 | `Record the permitted-use verification for Google Alerts feeds before registering a feed.` | `POST /v1/stack-posts/alert-feeds` when no Alert feed verification is recorded. Nothing is fetched or stored. |

**Mapping to copy.** The UI shows copy deck text keyed by `problem`. It does not show `message` for field errors.

| `field` / `problem` | Copy key |
|---|---|
| `url` / `invalid_format` | C-SP-FEED-URL-ERR-FORMAT |
| `url` / `duplicate` | C-SP-FEED-URL-ERR-DUP ("This feed is already registered.") |
| `url` / `limit_reached` | C-SP-FEED-ERR-LIMIT ("The limit is 10 Alert feeds. Remove one to add another.") |
| `url` / `not_reachable` | C-SP-FEED-ERR-UNREACHABLE |
| `url` / `unexpected_response` | C-SP-FEED-ERR-UNEXPECTED |
| `url` / `redirected` | C-SP-FEED-ERR-REDIRECT |
| `url` / `not_a_feed` | C-SP-FEED-ERR-NOTFEED |
| `url` / `too_large` | C-SP-FEED-ERR-TOOLARGE |
| `url` / `timed_out` | C-SP-FEED-ERR-TIMEOUT |
| `label` / `too_long`, `label` / `invalid` | C-SP-FEED-LABEL-ERR-LONG |
| `label` / `invalid_characters` | C-SP-FEED-LABEL-ERR-CHARS ("The label has a tab or hidden character. Type it again.") |
| `verifiedOn` / `missing`, `invalid` | C-SP-VERIFY-DATE-ERR |
| `verifiedOn` / `future_date` | C-SP-VERIFY-DATE-FUTURE |
| `verificationBasis` / `missing`, `invalid` | C-SP-VERIFY-BASIS-ERR |
| `verificationBasis` / `too_long` | C-SP-VERIFY-BASIS-LONG |
| `verificationBasis` / `invalid_characters` | C-SP-VERIFY-BASIS-ERR-CHARS ("The basis has hidden characters Eve can't save. Type it again or paste it as plain text.") |
| `page` / `invalid` | none; the page normalises `?page=` before calling (design) |

Use `alertFeedFailurePhrase(code)` for the reason phrase on a failing feed row. An unknown code reads as "Unexpected response". An unknown `problem` falls back to the field's general error line.

**Text rules for `label` and `verificationBasis` (v1.15.1, widened in v1.15.2; architecture.r1.md item 4 and "Revision r4" item 4).** The same rules apply in the form, the API and the database:

1. Trim with `String.prototype.trim()`.
2. Count Unicode code points (`codePointLength`). "😀" counts 1, the flag "🇳🇬" counts 2, a ZWJ family emoji counts each of its code points, CRLF counts 2. Postgres `char_length` gives the same count, so a value the API accepts always fits the column.
3. Disallowed characters (`hasDisallowedControlCharacters`), checked after trimming:

   | Set | Code points | `label` | `verificationBasis` |
   |---|---|---|---|
   | C0 and DEL (v1.15.1) | U+0000 to U+001F, U+007F | refused | refused, except TAB (U+0009), LF (U+000A), CR (U+000D) |
   | C1 controls (v1.15.2) | U+0080 to U+009F, NEL U+0085 included | refused | refused |
   | Bidi controls (v1.15.2) | U+061C, U+200E, U+200F, U+202A to U+202E, U+2066 to U+2069 | refused | refused |
   | Invisible format characters (v1.15.2) | U+200B, U+2060, U+FEFF | refused | refused |

   Allowed: ZWNJ (U+200C), ZWJ (U+200D), U+00A0, emoji, accents and every other printable character. A U+FEFF at either end is removed by `trim()` first. Values stored before v1.15.2 are not rewritten; saving one again gives the field error.
4. Per field the server reports the first that applies: `missing` (basis blank after trimming), then `invalid_characters`, then `too_long`. A value with a raw U+0000 is now a `400` field error. In v1.14.0 it gave `500 internal_error`.

## Endpoints

### `GET /v1/stack-posts/alert-feeds`

- **Auth required:** Candidate session.
- **Query / body:** none.
- **Success:** `200` `AlertFeedsResponse`:

```ts
{
  verification: { verifiedOn: "YYYY-MM-DD", verificationBasis: string, updatedAt: ISO-8601 } | null,  // null = not verified
  feeds: AlertFeed[],   // oldest first (created_at, id); at most 10
  limit: 10,
}
AlertFeed = {
  id: uuid,
  label: string | null,          // null = show "Alert feed"
  maskedUrl: string,             // "…" + last 6 digits of the whole URL, slashes ignored (D-E5-2), e.g. "…654321"
  createdAt: ISO-8601,
  lastReadAt: ISO-8601 | null,   // last successful read; the registration fetch counts
  failure: { reason: AlertFeedFailureReason, at: ISO-8601 } | null,  // null = healthy
}
```

- **Errors:** session errors only.
- **Notes:** never contains a full feed URL (D-E5-5). A feed that failed keeps its previous `lastReadAt`. A later successful read clears `failure`.

Example:

```json
{
  "verification": { "verifiedOn": "2026-10-20", "verificationBasis": "Reviewed Google Alerts terms.", "updatedAt": "2026-10-21T09:00:00.000Z" },
  "feeds": [
    { "id": "0b6c…", "label": "React posts", "maskedUrl": "…654321", "createdAt": "2026-10-21T09:00:00.000Z",
      "lastReadAt": "2026-10-21T09:00:00.000Z", "failure": { "reason": "not_a_feed", "at": "2026-10-21T13:00:00.000Z" } }
  ],
  "limit": 10
}
```

### `PUT /v1/stack-posts/alert-feeds/verification`

- **Auth required:** Candidate session and CSRF header.
- **Request body** (`alertFeedVerificationRequestSchema`, strict):

| Field | Type | Rules |
|---|---|---|
| `verifiedOn` | string | Required. A real calendar date `YYYY-MM-DD`. Not after today in WAT (Africa/Lagos). |
| `verificationBasis` | string | Required. Trimmed; 1 to 500 code points after trimming; no control character except TAB, LF and CR (see "Text rules"). |

- **Success:** `200`, the same `AlertFeedsResponse` as the `GET`. The basis is stored trimmed.
- **Errors:**

| Situation | Status | `fieldErrors` |
|---|---|---|
| `verifiedOn` missing, `null` or `""` | 400 `bad_request` | `verifiedOn` / `missing` |
| `verifiedOn` not a string or not a real date (`2026-02-30`, `20-10-2026`) | 400 | `verifiedOn` / `invalid` |
| `verifiedOn` after today in WAT | 400 | `verifiedOn` / `future_date` |
| `verificationBasis` missing, `null`, or blank after trimming | 400 | `verificationBasis` / `missing` |
| `verificationBasis` not a string | 400 | `verificationBasis` / `invalid` |
| `verificationBasis` holds a control character other than TAB, LF or CR (v1.15.1), or a C1, bidi or invisible character (v1.15.2) | 400 | `verificationBasis` / `invalid_characters` |
| `verificationBasis` over 500 code points after trimming | 400 | `verificationBasis` / `too_long` |
| Unknown key, or body not an object | 400 | none |

All field errors in one body are reported together, `verifiedOn` first. v1.15.1 (CR-E5-01): this now includes `future_date`. For example, `{ "verifiedOn": "<tomorrow in WAT>", "verificationBasis": "   " }` gives:

```json
{ "error": { "code": "bad_request", "message": "The request is not valid.",
             "fieldErrors": [{ "field": "verifiedOn", "position": null, "problem": "future_date" },
                             { "field": "verificationBasis", "position": null, "problem": "missing" }] } }
```

- **Notes:** upsert of one installation-wide record; the last successful save wins. Both fields are required, so no body can clear a recorded verification, and no route deletes it. An invalid save keeps the previous record. Saving changes no feed, post or Job Source.

### `POST /v1/stack-posts/alert-feeds`

- **Auth required:** Candidate session and CSRF header.
- **Request body** (`registerAlertFeedRequestSchema`, strict):

| Field | Type | Rules |
|---|---|---|
| `url` | string | Required. Trimmed, then must match `^https://www\.google\.com/alerts/feeds/[0-9]+/[0-9]+$` exactly and be at most 512 characters. |
| `label` | string \| null | Optional. Trimmed; blank after trimming means no label; at most 60 code points after trimming; no control character, tab and line breaks included (see "Text rules"). |

- **Success:** `201` `RegisterAlertFeedResponse`:

```ts
{ feed: AlertFeed & { url: string /* the full, trimmed URL: ONLY in this response (D-E5-5) */ }, storedPosts: number }
```

`feed.lastReadAt` is the registration time. `storedPosts` counts the new Stack posts stored from the registration fetch; posts already stored from another feed are not counted.

- **Server check order (binding):** (1) session, (2) CSRF, (3) body shape, URL format and the label rules, all field errors at once (a bad URL and a bad label give both errors in one response), (4) verification, (5) the 10-feed limit, (6) duplicate URL, (7) one fetch of the feed, with no retry and no redirect followed. Steps 1 to 6 make no request to Google. When limit and duplicate both apply, `limit_reached` is reported.
- **Errors:**

| Situation | Status | `code` | `fieldErrors` | Fetch made? |
|---|---|---|---|---|
| URL fails the pattern after trimming (http, other host, port, user info, query, fragment, trailing slash, non-digits, over 512) | 400 | `bad_request` | `url` / `invalid_format` | No |
| `url` missing or not a string | 400 | `bad_request` | `url` / `invalid_format` | No |
| Label holds a control character, tab or line break included (v1.15.1), or a C1, bidi or invisible character (v1.15.2) | 400 | `bad_request` | `label` / `invalid_characters` | No |
| Label over 60 code points after trimming | 400 | `bad_request` | `label` / `too_long` | No |
| Label not a string or null | 400 | `bad_request` | `label` / `invalid` | No |
| Unknown key, or body not an object | 400 | `bad_request` | none | No |
| No verification recorded | 409 | `alert_feeds_not_verified` | none | No |
| 10 feeds already registered | 400 | `bad_request` | `url` / `limit_reached` | No |
| URL already registered (compared after trimming) | 400 | `bad_request` | `url` / `duplicate` | No |
| Connection refused, DNS or socket failure | 400 | `bad_request` | `url` / `not_reachable` | Yes, once |
| Any non-200 status (403, 404, 429, 5xx, 204) | 400 | `bad_request` | `url` / `unexpected_response` | Yes, once |
| Any 3xx | 400 | `bad_request` | `url` / `redirected` | Yes, once |
| 200 with HTML, malformed XML, a DOCTYPE, XML that is not RSS or Atom, or an empty body | 400 | `bad_request` | `url` / `not_a_feed` | Yes, once |
| Body over 1 MiB (declared or streamed) | 400 | `bad_request` | `url` / `too_large` | Yes, once |
| No complete answer within 10 s | 400 | `bad_request` | `url` / `timed_out` | Yes, once |
| The storing transaction waited more than 3 s for a database lock (v1.15.2) | 503 | `service_unavailable`, header `Retry-After: 5` | none | Yes, once; not retried by the server |

A refusal stores nothing. Keep the typed URL and label in the form. v1.15.2: on `503` with code `service_unavailable`, show C-SP-FEED-ERR-BUSY (not the 5xx message) and do not retry by yourself; the same request may be sent again. `Retry-After` is a header only, never in the body.
- **Notes:** allowed during the global pause. Concurrent registrations serialise on the verification row: two identical requests store one feed (the other gets `duplicate`), two requests for the tenth slot leave 10 feeds (the other gets `limit_reached`). Logs carry the feed id and mask only. No AI call, no spend entry.

Example request and response:

```http
POST /v1/stack-posts/alert-feeds
x-csrf-token: …
content-type: application/json

{ "url": "  https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321 ", "label": "React posts" }
```

```json
{
  "feed": { "id": "0b6c…", "label": "React posts", "maskedUrl": "…654321", "createdAt": "2026-10-21T09:00:00.000Z",
            "lastReadAt": "2026-10-21T09:00:00.000Z", "failure": null,
            "url": "https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321" },
  "storedPosts": 2
}
```

Example refusal:

```json
{ "error": { "code": "bad_request", "message": "The request is not valid.",
             "fieldErrors": [{ "field": "url", "position": null, "problem": "redirected" }] } }
```

### `DELETE /v1/stack-posts/alert-feeds/{id}`

- **Auth required:** Candidate session and CSRF header.
- **Path:** `id`, a UUID.
- **Success:** `204`, no body. Also `204` when the feed was already removed (idempotent).
- **Errors:** `400 bad_request` (no `fieldErrors`) when `id` is not a UUID; session and CSRF errors.
- **Notes:** a hard delete. Eve stops reading the feed at once, including a retry already waiting. Its Stack posts stay and list with `source: null` ("Removed feed"). The same URL can be registered again. To change a feed's URL, remove it and register the new URL.

### `GET /v1/stack-posts?page={n}`

- **Auth required:** Candidate session.
- **Query:** `page`, optional. Omitted means 1. Otherwise digits only, no leading zero, at most 9 digits (`STACK_POSTS_PAGE_PATTERN`).
- **Success:** `200` `StackPostsResponse`:

```ts
{
  items: StackPost[],       // at most 50
  page: number,             // the requested page
  pageSize: 50,
  totalCount: number,
  totalPages: number,       // ceil(totalCount / 50); 0 when there are no posts
}
StackPost = {
  id: uuid,
  canonicalUrl: string,     // "https://www.linkedin.com/posts/…" or "/pulse/…"; open in a new tab, rel="noopener noreferrer"
  kind: "post" | "article",
  title: string,            // plain text, may be "" (use the copy deck's untitled text)
  snippet: string,          // plain text, may be ""; render as text, never HTML
  date: ISO-8601,           // published, else updated, else first-seen
  dateKind: "posted" | "found",  // "found" = the feed had no usable date; show the first-seen time
  matchedTechnologies: string[], // Job criteria entries in the entered form, fixed when first stored; [] = no match
  source: { label: string | null, maskedUrl: string } | null,  // null = "Removed feed"
  firstSeenAt: ISO-8601,
}
```

- **Order:** `date` descending, then `firstSeenAt` descending, then `id` descending. Page *n* is offset `(n − 1) × 50`.
- **Errors:** `400 bad_request` with `fieldErrors: [{ field: "page", position: null, problem: "invalid" }]` for `0`, `-1`, `abc`, `1.5`, `01`, `1e3` or more than 9 digits.
- **Notes:** a page past the last returns `items: []` with the real totals. Each page is one SQL statement, so retention running at the same moment cannot repeat a row within a page. New posts appear only on the next request. Never contains a full feed URL. The list is available during the global pause.

## Data the page builds itself

- **Search links and Alert query strings:** call `buildStackSearchGroups(frameworks, technologies)` with the lists from the existing `GET /v1/candidate-settings/job-criteria` (EPIC-0004). No Stack posts endpoint returns links. An empty result is the "no Job criteria" empty state.
- **Empty states:** derive them from `verification` (null → verification step), `feeds.length` (0 → create and register a feed) and `totalCount` (0 → no posts yet). No extra field exists.

## Behaviour without an endpoint (for QA and the page copy)

- Scheduled reads run at 02:00, 08:00, 14:00 and 20:00 WAT (pg-boss queue `stack-posts.read`, singleton, no retry of a failed run). A run skips everything during the global pause or without a verification. The cost-ceiling pause does not stop reads.
- Each read retries 429 and 5xx twice (1 s, then 4 s) and then records `unexpected_response`. The other five reasons are recorded at once. One feed's failure never stops the others.
- v1.15.1 (CR-E5-03): an internal error while reading one feed (a database error, a bug in parsing or matching, a stored URL that fails the allowlist) changes nothing on that feed. `lastReadAt` and `failure` keep their previous values, so the page shows whatever it showed before. The run counts the feed as failed and the operator log names the feed id, the mask, the error class and a source `file:line`. There is no seventh reason code and no copy for it.
- After every run, posts first seen more than 90 days earlier are deleted, then all but the newest 2,000 by first-seen time.
- The daily summary email gains a "Stack posts" section (no new endpoint).
- v1.15.1 (D-E5-14, AC 8.5): the email's text/plain part ends with the count line `{k} skipped, {f} failed, {u} uncertain, {n} new Stack posts.` (C-SP-EMAIL-TEXT-SUMMARY), after "Open your dashboard: {url}" and a blank line. It is byte for byte the HTML preheader. Without a verification, `, {n} new Stack posts` is left out. In the text part the sign-in footer now comes before the dashboard link; the HTML part is unchanged.

## Changelog

| Version | Date | Changes |
|---|---|---|
| v1.15.2 | 2026-10-23 | EPIC-0005 follow-ups batch 2 (patch, run `epic-0005-g`, architecture.r1.md "Revision r4"). `invalid_characters` on `label` and `verificationBasis` also covers C1 controls, bidi controls, U+200B, U+2060 and U+FEFF (SEC-E5F-02); ZWNJ, ZWJ and U+00A0 stay allowed. A value v1.15.1 stored is now a 400 field error. `POST /v1/stack-posts/alert-feeds` may answer `503 service_unavailable` with `Retry-After: 5` when a database lock wait times out (SEC-E5F-04); nothing is stored; retry the same request. No new error code, field problem, route, response shape or migration. Index entry: EPIC-0001 `api-contract.md` changelog. |
| v1.15.1 | 2026-10-22 | EPIC-0005 follow-ups (patch; developed as v1.14.1, renumbered after EPIC-0004 SEC-006 v1.15.0). `stackPostsFieldProblemSchema` gains `invalid_characters` (fields `label` and `verificationBasis`). Label and basis lengths count code points after trimming, and control characters are refused (TAB, LF and CR allowed in the basis only); a raw U+0000 now gives a 400 field error, not a 500. `PUT …/verification` reports `future_date` together with the other field errors. New helpers `codePointLength` and `hasDisallowedControlCharacters`. No route, status, `ApiErrorCode`, response shape or migration changes. Clients with a non-exhaustive `problem` map keep working; the web adds C-SP-FEED-LABEL-ERR-CHARS and C-SP-VERIFY-BASIS-ERR-CHARS. Index entry: EPIC-0001 `api-contract.md` changelog. |
| v1.14.0 | 2026-10-21 | EPIC-0005 (developed as v1.13.0; renumbered at the rebase onto EPIC-0004). Added `GET /v1/stack-posts`, `GET` and `POST /v1/stack-posts/alert-feeds`, `PUT /v1/stack-posts/alert-feeds/verification`, `DELETE /v1/stack-posts/alert-feeds/{id}`. New `ApiErrorCode` `alert_feeds_not_verified` (409). `fieldErrors` widens to a union with `stackPostsFieldErrorSchema`. Shared `buildStackSearchGroups`, `maskAlertFeedUrl`, `ALERT_FEED_URL_PATTERN`, `alertFeedFailurePhrase`. Exhaustive maps over `ApiErrorCode` must add the new code. Index entry: EPIC-0001 `api-contract.md` changelog. |
