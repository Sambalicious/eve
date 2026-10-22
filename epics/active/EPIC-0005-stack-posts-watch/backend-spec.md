# EPIC-0005 Stack posts watch: Backend spec

Author: Backend Engineer (implementation author; not QA or reviewer). Branch `feat/epic-0005-stack-posts` in worktree `job-assistant-e5`. Inputs: `prd.r1.md`, `gherkin/*.feature` (r2), `architecture.md`, `docs/adr/0012-*.md`, `design-spec.r1.md`, `copy-deck.md`, run decisions D-E5-1 to D-E5-9. Full Frontend handoff: [`api-contract.md`](./api-contract.md) (v1.14.1 after the follow-ups run; see "Follow-ups r1"). Execution evidence: `RUN_ROOT/reports/backend-report.md`.

## Technology choices

| Layer | Choice | Rationale |
|---|---|---|
| Language | TypeScript (strict) | Same as the rest of the monorepo; shared types through `@eve/contracts`. |
| Framework | NestJS 12 on Fastify | Existing api and worker; one more module, no new runtime. |
| Database | PostgreSQL | Existing; four new tables in migration `0013-stack-posts`. |
| Query builder | Kysely | Existing; raw `sql` only for the one-statement page query and the retention cap. |
| Authentication | Existing Google sign-in session cookie plus CSRF header (global guard) | No new auth surface; every route is the Candidate's only. |
| Caching | None; responses are `no-store` | The registration response carries the full feed URL once (D-E5-5). |
| Background jobs | pg-boss queue `stack-posts.read`, fixed cron in Africa/Lagos | Existing queue infrastructure; singleton and no retry match AC 4.5 and 4.7. |
| Feed fetching | Node `fetch` behind one path-restricted client (`alert-feed-http.ts`) | ADR 0012: constant origin plus parsed path, no redirects, 10 s, 1 MiB. |
| XML parsing | `saxes` (streaming, no DTD) | Rejects DOCTYPE and entities; no XXE surface; small dependency. |
| Hosting | Existing compose api and worker | No new service. |
| Testing | Vitest; Testcontainers Postgres for `*.int-spec.ts`; local `FakeFeedServer`; `FakeSmtp`; MSW `OutboundRecorder` | Real persistence and HTTP, no live Google, LinkedIn, Gmail or Anthropic. |

## Data model

Migration `apps/api/src/db/migrations/0013-stack-posts.ts`, numbered after both `0011` migrations (D-E5-9). Additive only. No candidate identifier (AC 4.9). Runtime grants come from `migrate-and-grant`.

**`alert_feed_verification`** (one installation-wide row; no row = not verified)
- `singleton boolean` PK, default true, check true
- `verified_on date` not null
- `verification_basis text` not null, 1–500 characters
- `updated_at timestamptz` not null

**`alert_feed`**
- `id uuid` PK
- `url text` not null unique; check length ≤ 512 and the Alert feed pattern
- `label text` null, 1–60 characters when set
- `created_at timestamptz` not null; index `(created_at, id)`
- `last_read_at timestamptz` null (registration counts as a read)
- `last_failure_reason text` null, one of the six codes
- `last_failed_at timestamptz` null; check that reason and time are both null or both set

**`stack_post`**
- `id uuid` PK
- `canonical_url text` not null unique; check ≤ 2048 and `https://www.linkedin.com/%`
- `kind text` `post` | `article`
- `title text` ≤ 300, `snippet text` ≤ 1000 (plain text)
- `published_at timestamptz` null (null = "Found")
- `matched_technologies text[]` ≤ 40
- `source_feed_id uuid` FK `alert_feed(id)` on delete set null; index
- `first_seen_at timestamptz` not null; index
- List index on `(coalesce(published_at, first_seen_at) desc, first_seen_at desc, id desc)`

**`stack_post_run`** (operability, AC 6.6)
- `id uuid` PK, `started_at`, `finished_at`, `outcome` (`running`, `completed`, `skipped_global_pause`, `skipped_unverified`), four counters; index on `started_at`. Rows older than 90 days are pruned with retention.

Expensive to change later: `stack_post.canonical_url` uniqueness is the dedupe rule (AC 5.3); a different identity rule needs a data migration. The table is capped at 2,000 rows, so any migration stays small.

## Backend architecture overview

A request enters Fastify, passes the global session guard (and the CSRF check on writes), then reaches `StackPostsController`. The controller validates the body with the `@eve/contracts` schema. On failure it computes all field errors from the raw body (`field-errors.ts`) and throws `ApiException.badRequestWithFieldErrors`, which the existing filter renders in the standard envelope. The service holds the business rules and calls the repository for data and `AlertFeedHttp` for the single outbound call.

Business rules live in `StackPostsService` (registration order, WAT date rule), `StackPostsReader` (the scheduled run) and `StackPostsSummaryReader` (the D-E5-3 window). Pure code holds parsing and shaping: `alert-feed-parser.ts`, `stack-post-target.ts` and `stack-post-builder.ts`, which covers plain text, caps, date fallback and matching through the EPIC-0004 alias table. `StackPostsRepository` is the only writer of the four tables. Registration does its 10 s fetch outside any transaction. It then inserts the feed and its posts in one transaction that locks the verification row and re-checks verification, limit and duplicate.

Background work: `StackPostsJobs` registers `stack-posts.read` (singleton, `retryLimit: 0`) on cron `0 2,8,14,20 * * *` in Africa/Lagos and calls `StackPostsReader.runRead()`. Each run checks the global pause and then the verification, recording a skipped run if either applies. It reads each feed in turn, each in its own try/catch. 429 and 5xx get retries at 1 s and 4 s, and a removed feed is skipped. Retention runs at the end of every run. The daily summary reuses the existing notification sender: `NotificationSender` passes the claimed row's id and `claimedAt` to `StackPostsSummaryReader`, and `renderDailySummary` adds the section after "Skipped" and before "Spend".

```
apps/api/src/
├── stack-posts/
│   ├── alert-feed-http.ts            # path-restricted client (ADR 0012), six failure codes
│   ├── alert-feed-http.provider.ts   # DI token
│   ├── alert-feed-parser.ts          # saxes Atom/RSS parser, ≤ 100 entries, no DTD
│   ├── stack-post-target.ts          # Google redirect → LinkedIn canonical URL and kind
│   ├── stack-post-builder.ts         # plain text, caps, dates, matching → CandidateStackPost
│   ├── field-errors.ts               # all-at-once field errors; page parser
│   ├── stack-posts.controller.ts     # 5 routes, no-store
│   ├── stack-posts.service.ts        # registration order, verification, list mapping
│   ├── stack-posts.repository.ts     # the only writer; locked insert; retention; page query
│   ├── stack-posts-reader.ts         # one scheduled run
│   ├── stack-posts-summary.ts        # daily summary view (D-E5-3, D-E5-4)
│   └── stack-posts.module.ts         # api module and worker module
├── worker/stack-posts-jobs.ts        # pg-boss schedule and handler
├── notification/email-content.ts     # "Stack posts" section, inline-links block
└── db/migrations/0013-stack-posts.ts
packages/contracts/src/stack-posts.ts, stack-search-links.ts
```

## Authentication and authorization model

Unchanged from EPIC-0001. Google sign-in issues an opaque session cookie. The global guard validates it on every `/v1` route and checks `x-csrf-token` on `PUT`, `POST`, `DELETE`.

| Role | Access |
|---|---|
| Candidate (the one bound Google account) | All five Stack posts routes |
| Anyone else / no session | `401 unauthenticated` (or `session_expired`); writes without CSRF `403 csrf_invalid` |
| Worker process | No HTTP; reads and writes the four tables through the least-privilege runtime role |

## API contract

See [`api-contract.md`](./api-contract.md) for every endpoint, field, error and example. Summary:

| Method and path | Success | Refusals |
|---|---|---|
| `GET /v1/stack-posts/alert-feeds` | 200 verification, feeds (masked), limit | session |
| `PUT /v1/stack-posts/alert-feeds/verification` | 200 same as GET | 400 `verifiedOn`/`verificationBasis` field errors |
| `POST /v1/stack-posts/alert-feeds` | 201 feed with full `url` (only here), `storedPosts` | 400 `url`/`label` field errors (format, duplicate, limit, six fetch reasons); 409 `alert_feeds_not_verified` |
| `DELETE /v1/stack-posts/alert-feeds/{id}` | 204 (idempotent) | 400 non-UUID |
| `GET /v1/stack-posts?page=` | 200 page of 50, `totalCount`, `totalPages` | 400 `page`/`invalid` |

Each error traces to a Gherkin step. `alert_feeds_not_verified` comes from AFV "Registering an Alert feed before verification is refused". The `limit_reached` and `duplicate` refusals come from AF "An 11th feed is refused…" and "A URL already registered is refused" (message "This feed is already registered." is copy key C-SP-FEED-URL-ERR-DUP, rendered by the web app from `problem`). The six reasons come from the AF registration Outline (D-E5-1), and `page`/`invalid` from PL "An invalid page request is refused".

## Implementation and tests

| Commit | Files | Behaviour |
|---|---|---|
| ca8487c | `packages/contracts/src/stack-posts.ts`, `stack-search-links.ts`, `errors.ts`, `index.ts`, `stack-posts.spec.ts`; `apps/api/src/http/api-exception.ts`; web `http-client.ts`, `contract-handlers.ts`, `use-save-job-criteria.ts`; EPIC-0001 `api-contract.md` error row and changelog | Schemas, URL pattern, mask, reason phrases, link builder, new error code, widened `fieldErrors` |
| 7902820 | `0013-stack-posts.ts`, `migrations/index.ts`, `schema.ts`, `alert-feed-http.ts`, `alert-feed-parser.ts`, `stack-post-target.ts`, `stack-post-builder.ts`, `discovery/sources/board-http.ts` (exported limits), unit specs, fixtures, `fake-feed-server.ts`, `alert-feed-fixtures.ts` | Migration, outbound client, parser, target, shaping, matching |
| 25565fa | `stack-posts.{controller,service,repository,module}.ts`, `field-errors.ts`, `stack-posts-reader.ts`, `stack-posts-summary.ts`, `worker/stack-posts-jobs.ts`, `worker.module.ts`, `app.module.ts`, `notification/{email-content,notification-sender,notification.module,notification.repository}.ts`, `email-stack-posts.spec.ts` | Routes, registration, scheduled read, retention, summary section |
| a80254b | `test/stack-posts.int-spec.ts`, `test/stack-posts-summary.int-spec.ts`, `test/support/test-app.ts` (optional `alertFeedHttp` override); `database`, `slice1-upgrade`, `job-criteria-migration` int-specs updated for 0013 | Integration tests (real api, Postgres, feed server, SMTP) |
| (this commit) | `src/stack-posts/stack-posts-separation.spec.ts`, this spec | Static separation check (AC 9.1) |

Boundaries in the integration tests are all real: the Nest api on Fastify via Supertest with a real signed-in session and CSRF, Postgres via Testcontainers using the runtime role, and the production `createAlertFeedHttp` pointed at a local `FakeFeedServer` through its `testOrigin` seam (allowlist checked on the real Google URL first). The production `GmailSmtpMailer` sends to an in-process `FakeSmtp`, and pg-boss scheduling is the real thing. The doubles: the clock (`TestClock`), the client's timeout (300 ms instead of 10 s) and its retry `sleep` (recorded, not waited), and Google sign-in (MSW `FakeGoogle`, as in every existing int-spec). No repository or first-party service is mocked.

Incomplete scope: none on the backend for the automated scenarios. The `@manual` scenarios stay manual.

## Verification evidence

Candidate: `feat/epic-0005-stack-posts`; tests run at a80254b with a clean tree. Commands run in `apps/api`; logs in `RUN_ROOT/logs/`. Environment: macOS, Docker 28.3.2, Node per repo, Testcontainers Postgres. Full table with timestamps and exit codes: `RUN_ROOT/reports/backend-report.md`.

| Check | Command | Result | Log |
|---|---|---|---|
| Stack posts integration (×3) | `npx vitest run --project integration test/stack-posts.int-spec.ts test/stack-posts-summary.int-spec.ts` | 85/85 pass, three consecutive runs, exit 0 | `be-int-stack-posts-{1,2,3}.log` |
| Full integration suite | `npx vitest run --project integration` | 906/907 pass, exit 1; the one failure is pre-existing (below) | `be-int-full.log` |
| Pre-existing failure at base 0b9ad46 | same file at the pre-EPIC-0005 commit | fails identically, exit 1 | `be-int-submission-base.log` |
| Full unit suite | `npx vitest run --project unit` | 2576/2576, exit 0 | `be-unit-full.log` |
| Separation unit | `npx vitest run --project unit src/stack-posts/stack-posts-separation.spec.ts` | 7/7, exit 0 | `be-unit-sep.log` |
| Typecheck, lint | `npx tsc -p tsconfig.json --noEmit`; `npx eslint test/` | exit 0, exit 0 | `be-tsc.log`, `be-lint.log` |

Independent QA, Security and code review have not run. This spec is author evidence only.

## Gherkin scenario coverage

Backend-relevant scenarios only. UI-only scenarios are the Frontend's (listed at the end). Int = `apps/api/test/stack-posts.int-spec.ts`; Sum = `apps/api/test/stack-posts-summary.int-spec.ts`; Pure = `src/stack-posts/stack-posts-pure.spec.ts`; Http = `src/stack-posts/alert-feed-http.spec.ts`; Email = `src/notification/email-stack-posts.spec.ts`; Ctr = `packages/contracts/src/stack-posts.spec.ts`. Observed result for every row: pass in the runs above.

### alert-feed-verification.feature

| AC | Tag | Scenario | Endpoint | Test |
|---|---|---|---|---|
| 3.1, 3.4 | @happy | Records a verification; shown after reload; update; stored trimmed | `PUT …/verification`, `GET …/alert-feeds` | Int "records, returns trimmed and upserts…" |
| 3.4 | @happy | Updating keeps feeds and posts | `PUT` touches only the singleton | Int upsert test; repository `saveVerification` |
| 3.3 | @sad | Registering before verification is refused, nothing fetched | `POST` → 409 | Int "before verification: 409…" |
| 3.3 | @sad | Eve reads no feed with no verification | reader | Int "skips without a verification…" |
| 3.1, 3.4 | @sad | API refuses to clear a verification | `PUT` both fields required | Int field-error table (null/null); Ctr "refuses a body that would clear…" |
| 3.1 | @validation | Date and basis set together / API refuses one without the other | `PUT` | Int field-error table |
| 3.1 | @validation | Basis empty after trimming | `PUT` | Int `"   "` row; Ctr blank basis |
| 3.2 | @validation | Real calendar date / API refuses invalid date | `PUT` | Int `2026-02-30`; Ctr date list |
| 3.1 | @validation | Basis over 500 refused | `PUT` | Int 501 row |
| 3.2, 3.4 | @validation | Invalid update keeps the previous record | `PUT` | Int field-error table asserts `GET` after |
| 3.1 | @boundary | Basis length after trimming | `PUT` | Int "exactly 500 after trimming" |
| 3.2 | @boundary | Today in WAT allowed, tomorrow not | `PUT` | Int "accepts today in WAT and refuses tomorrow" |
| 3.2 | @boundary | Far past date; leap day | `PUT` | Int upsert test (`2024-02-29`); Ctr accepted dates |
| 3.4, 4.9 | @duplicate | Same save twice leaves one record; installation-wide, no candidate id | singleton PK | Int upsert test (one row); migration schema |
| 3.1, 9.2 | @happy | Verification changes no Job Source | separate table | Separation spec; repository writes only its tables |
| 3.4 | @concurrent | Two tabs: last successful save wins | upsert | Int "two tabs: both saves succeed and the last one is stored" and "two tabs saving at the same moment…" (repair wave 1, F-QA-E5-01) |
| 3.3 | @concurrent @manual | Registration racing first verification | locked insert re-checks verification | manual |
| 3.3 | @sad, @empty-state | Form unavailable / Posts points to verification / page explains why | — | Frontend (from `verification: null`) |

### alert-feeds.feature

| AC | Tag | Scenario | Endpoint | Test |
|---|---|---|---|---|
| 4.1, 4.4 | @happy | Register with a label; label trimmed; blank label = none; URL trimmed | `POST` | Int "201 carries the full URL once…", "a label blank after trimming…" |
| 4.1 | @happy | No label shows "Alert feed" + last 6 digits | `label: null`, `maskedUrl` | Int (label null, `…222333`); Frontend renders the name |
| 4.4 | @happy | Items from the registration fetch stored without a second request | `POST` | Int (`requestsTo === 1`, `storedPosts 2`) |
| 4.4 | @happy | RSS 2.0 accepted; empty feed registers with no post | `POST` | Int RSS and empty-feed test |
| 4.4, 6.6 | @happy | Registration runs during global pause | `POST` | Int "registration still runs during the global pause" |
| 4.5 | @happy | Every feed read once per run; runs at 02/08/14/20 WAT; times do not shift | pg-boss cron | Int "schedules stack-posts.read…", reader tests |
| 4.5, 8.2 | @happy | 20:00 run's posts are new at 21:00 | window `<= claimedAt` | Sum window tests |
| 4.6 | @happy | Label, masked URL, last read; new feed shows registration read; failing → healthy | `GET …/alert-feeds` | Int "one feed failing…", dedupe test (failure cleared) |
| 4.8 | @happy | Removing stops reading at once; posts stay as "Removed feed" | `DELETE` | Int "removing a feed during its retry wait…", "removal is idempotent…" |
| 4.9 | @happy | Feeds installation-wide, no candidate id | schema | migration (no candidate column) |
| 4.4 | @sad | Registration fetch failure Outline (12 rows) | `POST` 400 `url`/reason | Int "the six fetch failure reasons" (14 cases + refused connection); field text is Frontend copy |
| 4.4, 6.2 | @sad | Redirect not followed | `POST` | Int 301/302 rows; Http 301/302/307/308 |
| 4.4, 4.6 | @sad | Registration and scheduled read report the same reason | shared client | Int reader `it.each` (timed_out, redirected, too_large) + registration table |
| 4.5 | @sad | One failure never stops others; unparseable content | reader | Int "one feed failing never stops the others" |
| 4.6 | @sad | Failed read marks failing with reason and time; stays failing until success | reader | Int failing-feed and retry tests |
| 4.7 | @sad | Retry with bounded backoff; success on retry not a failure | reader | Int "retries 5xx with the board delays…"; Http retry tests |
| 4.7 | @sad | A failed run does not re-run early | `retryLimit: 0` | Int queue row `retry_limit 0` |
| 4.6, 6.2 | @sad | Redirect during scheduled read not followed | reader | Int `redirected` row |
| 4.2 | @validation | Non-matching URL refused before any request (UI and API) | `POST` | Int 7-row `invalid_format` table; Ctr pattern table |
| 4.1 | @validation, @boundary | Label over 60 refused; length after trimming | `POST` | Int "a label over 60…; 60 is accepted" |
| 4.2 | @boundary | Digit runs of one or more digits | pattern | Ctr pattern table |
| 4.1, 7.4 | @boundary | Short final run masked across the slash | `maskAlertFeedUrl` | Ctr mask tests |
| 4.3 | @boundary | 10th accepted, 11th refused naming 10, removal frees a slot | `POST`, `DELETE` | Int "the 10th feed is accepted…" |
| 4.4, 6.3 | @boundary | Exactly the cap accepted; stream past cap stopped; caps no looser than boards | client | Int cap test, `too_large` stream row; Pure "is no looser than the board readers" |
| 6.1 | @validation | Allowlist refuses any other URL before a request | client | Http "refuses a URL outside the allowlist…"; Pure allowlist |
| 6.1 | @validation | Board allowlist does not gain www.google.com | — | Pure "does not add www.google.com…" |
| 6.6 | @sad | Scheduled run during pause reads nothing, run recorded skipped | reader | Int "skips during the global pause…" |
| 6.6 | @sad | After resume, reading continues at the next run | fixed cron, no catch-up | Int schedule test (no catch-up job exists) |
| 6.5 | @sad | Cost pause does not stop reads | reader reads only `global_paused` | Int "a cost pause does not stop reads" |
| 7.4 | @permission | Full URL only in the registration response; never again | `POST` 201 vs `GET`s | Int "201 carries the full URL once…" (JSON of GETs lacks the digits) |
| 7.4 | @permission | Change URL by remove and re-register | `DELETE` + `POST` | Int "removal is idempotent… registered again" |
| 7.4 | @permission | Logs and errors show only label and last 6 digits; refused registration does not log URL | logger | Int `afterEach` asserts no log line contains the URL digits |
| 4.3 | @duplicate | URL already registered; matches after trimming; duplicate at limit; API duplicate | `POST` | Int duplicate test; limit test (duplicate at 10 → `limit_reached`, per architecture order) |
| 4.8 | @duplicate | Removing twice; removed URL re-registered | `DELETE` | Int removal test |
| 4.4 | @duplicate | Double submit stores one | locked insert | Int concurrent test |
| 4.5 | @empty-state | Run with no feed makes no request | reader | Int "with no feed registered…" |
| 4.3 | @concurrent | Same URL at once → one; tenth-slot race → 10 | locked insert | Int "concurrent: two identical… two for the 10th slot" |
| 4.8 | @concurrent | Removing during a read makes no further request | `stillWanted` + `for share` | Int retry-wait removal test |
| — | @concurrent @manual | Scheduled run and registration do not block each other | fetch outside transaction | manual |
| 4.x | @happy (page) | Page lists, form states, toasts | — | Frontend |

### stack-post-ingestion.feature

| AC | Scenario group | Handler | Test |
|---|---|---|---|
| 5.1 | Redirect target from `url`, percent-decoded, direct link, unusable redirect ignored, no link ignored | `stack-post-target.ts` | Pure `stackPostTarget` table |
| 5.2 | Posts and articles on linkedin.com or a subdomain kept; others ignored; mixed feed; all ignored is not failing | target + builder | Pure; Int (fixture's job link ignored, `storedPosts 2`) |
| 5.3 | Canonical URL; same post again; other feed keeps first source; same URL twice in one response | `on conflict do nothing` | Pure canonical table, collapse test; Int dedupe test (`?utm=1#x/` and direct link → one row, first source) |
| 5.6 | Repeat sighting after criteria change keeps original matches | conflict keeps the row | Int dedupe test (criteria changed to Vue, matches stay React) |
| 5.8 | Retention-deleted post stored again as new | unique key gone | Int "a post deleted by retention is stored again as new on a later read" (repair wave 1, F-QA-E5-01) |
| 5.4, 4.9 | Only eight fields; first-seen is store time; no candidate id | schema | migration; Int first-seen assertion |
| 5.5 | Plain text; untrusted rendered as text; instructions never acted on; caps after cleaning; tags not counted; empty title kept | builder | Pure `plainText`, `toStackPosts`; web renders text (Frontend) |
| 5.6 | Matching via alias table, snippet-only, entered form, dedupe, no match kept, empty criteria, later edits do not re-match, no AI or spend | builder | Pure `matchTechnologies`; Int (no `ai_call`, `spend_entry`) |
| 5.7 | Published → updated → first-seen | `feedDate` | Pure `feedDate`; Int list `dateKind` |
| 5.8 | 90-day edges; 2,000 cap; age before count; first-seen not published; runs when every feed failed | `applyRetention` | Int two retention tests |
| 4.8, 5.8 | Removing a feed or changing criteria deletes no post | FK set null | Int removal test, dedupe test |
| 6.4 | Ingesting makes no request beyond the feed | client | Int `afterEach` outbound audit; Http single request |
| 5.3 | @manual registration and scheduled read storing the same post at once | unique key | manual |

### posts-list.feature

| AC | Scenario | Handler | Test |
|---|---|---|---|
| 7.1 | Newest first by published; no date sorts by first-seen; ties by first-seen | page SQL | Int paging and tie tests |
| 7.2 | Row fields: title link, kind, snippet, date, techs, source label; article kind; "Found"; no tech; removed feed; unlabelled feed | `StackPost` fields | Int registration test (kind, techs, source), paging test (`found`, `source: null`); rendering is Frontend |
| 7.1 | 50 per page; next continues order; last of 2,000 on page 40; past the end empty | `GET ?page=` | Int 51-post, 2,000-post tests |
| 7.1 | Invalid page refused | `parsePage` | Int 7-value table |
| 7.3 | Three empty states, one at a time | derived from three fields | Frontend (API supplies `verification`, `feeds`, `totalCount`) |
| 7.4 | List never shows a full URL; feed list only labels and masks | mapping | Int registration test |
| 7.1 | New posts appear only after reload | stateless page | by construction |
| 7.1 | @manual paging during retention | one statement per page | manual |
| 7.2 | 2-line clamp, 375px, link attributes | — | Frontend |

### daily-summary.feature and daily-summary-new-posts.feature

| AC | Scenario | Handler | Test |
|---|---|---|---|
| 8.1, 9.3 | Section after existing sections, before Spend; no new kind or schedule; existing sections unchanged | `renderDailySummary` | Email placement tests; Sum end-to-end (one email, existing kind) |
| 8.2, 2.8 | Group links; 15 links at 40 terms; new tab, no opener | email | Email search-link tests |
| 8.2, 8.4 | New posts newest first, title link, date, techs, no snippet | summary reader + email | Sum end-to-end (snippet sentinel absent); Email "never the snippet" |
| 8.2, 7.4 | Failing feeds with label and reason, mask only | summary reader | Sum end-to-end (`React posts (…654321): Redirected (not followed)`, URL digits absent) |
| 8.2 | Part order; up to 10 plus remaining count | email | Email order test; Sum backlog test (10 listed, count 15) |
| 8.5 | Plain-text summary line count; full count not 10 | preheader count list | Sum end-to-end (`0 skipped, 0 failed, 0 uncertain, 2 new Stack posts.`); Email preheader tests |
| 8.1, 6.5 | No AI call or spend; no LinkedIn or Google request | email | Sum (`ai_call` empty); render is pure |
| 8.4 | Titles escaped and capped in html and text | `untrusted()` | Email cap test |
| 2.9, 8.3 | Empty criteria explanation; no new posts; no failures; unverified leaves out posts, failures and count | email + reader | Email partial-state tests; Sum unverified test; Sum second-email "No new Stack posts." |
| 8.2 | Removed-feed posts still new; removed failing feed no longer listed | reader | Sum end-to-end ("From a removed feed"); failing list reads `alert_feed` only |
| 8.1 | Summary disabled → no email | existing schedule gate | existing notifications int-spec |
| 8.2 | D-E5-3 first summary 24 h, window edges, backlog, second summary, failed send, disabled period, failed first send, already-listed post | `StackPostsSummaryReader` | Sum 8 scenarios + 5 edge rows |
| 8.2 | @manual post stored while rendering | claim-time window `(lower, claimedAt]` | Sum boundary test (post at previous claim time not repeated) |

### outbound-and-separation.feature

| AC | Scenario | Handler | Test |
|---|---|---|---|
| 6.4, 6.7 | Only outbound hosts are the allowlist and the notification sender; stored LinkedIn/Google values never requested; suite runs with live network blocked | client | Int `afterEach` (MSW recorder empty; feed server on 127.0.0.1); Http origin test |
| 6.5 | No AI or spend for registration, reads, email | — | Int and Sum `ai_call`/`spend_entry` assertions |
| 6.5, 6.6 | Work continues under cost pause; global pause leaves links and list available | reader, `GET` | Int cost-pause test; `GET` routes have no pause check |
| 9.1 | Posts never become Job Postings or Applications; not counted in the cap; never samples; discovery, ranking and submission do not read them; a Stack post URL is not a pasted job link | separate tables | Separation spec (7 modules) |
| 9.2 | Alert feeds and Job Sources separate | separate tables and routes | Separation spec; Frontend for page placement |
| 9.3 | Existing suites pass unchanged | — | full int 906/907 (one pre-existing failure, see Blockers); unit 2576/2576 |
| 9.3 | With no Stack posts, Job Posting behaviour unchanged | — | existing discovery, submission int-specs |
| — | @manual feed read concurrent with discovery | no shared rows | manual |

### Frontend responsibilities (no backend handler needed)

`stack-posts-page.feature` (sidebar, sections, toasts, keyboard, accessible names, copy announcements, link attributes, page loads make no LinkedIn or Google request). The page's session and CSRF refusals use the existing guard (Int session/CSRF tests). `search-links.feature` is built client-side with `buildStackSearchGroups` (Ctr builder tests), with no endpoint and no write. Posts-list rendering and empty states, plus copy text for every field error, are also Frontend.

Backend gaps: none found for automated scenarios.

## Known risks and trade-offs

- **Feed format unconfirmed.** Fixtures are synthetic. PRD open question 2 asks for a saved, sanitised real Google Alerts feed before release. If Google's shape differs, registrations fail as `not_a_feed`, but nothing breaks silently.
- **Sequential reads.** A run reads at most 10 feeds one after another (≤ 10 × 3 attempts × 10 s). That is fine at this scale but would need concurrency at hundreds of feeds.
- **Registration holds the request for up to 10 s.** The fetch is synchronous by design (AC 4.4). The verification row lock is held only for the insert, not the fetch.
- **Retention cap query** sorts the whole table each run. It is cheap at a 2,000-row cap but would need a different plan if the cap rose a lot.
- **`stack_post_run` and logs** are the only operability signal. No metric or alert exists for repeated failing runs beyond the daily email's failing-feed list.

## Repair wave 1 (security hardening)

- **SEC-E5-01.** `parseAlertFeed` refuses XML nested deeper than `MAX_DEPTH = 16` as `not_a_feed` (Atom/RSS need at most 5) and keeps at most `FIELD_TEXT_MAX = 16 KiB` of raw text per field. `feedHtmlToText` keeps the output of the three earlier regexes exactly (a seeded 50,000-input differential test compares them) but runs each pass as one forward scan, so its cost is linear. 100k nested elements or 100k `<` now take milliseconds instead of a minute.
- **SEC-E5-02.** `apps/api/eslint.config.js` enforces ADR 0012: under `src/stack-posts/**`, only `alert-feed-http.ts` (and spec files) may use `fetch`, `globalThis.fetch`, `XMLHttpRequest`, `WebSocket` or import `undici`, `node:http(s)`, `http2`, `net`, `tls`, `axios`, `got` or `node-fetch`. Follow-ups r1 widen it (SEC-E5-07).
- **SEC-E5-03.** `plainText` removes C0 control characters (except tab, newline and carriage return) and DEL after decoding, so `&#0;` can no longer make Postgres reject an insert.
- **SEC-E5-04.** The test origin seam needs `ALERT_FEED_TEST_ORIGIN_ENABLED=1` and a loopback origin (see Development setup).

## Follow-ups r1 (run epic-0005-f, contract v1.14.1)

Inputs: `architecture.r1.md` "Revision r1" (binding), `copy-deck.md` r1, `gherkin/*.feature` r3. Branch `feat/epic-0005-follow-ups`. Evidence: `RUN_ROOT/reports/backend-report.md` (run `epic-0005-f`).

| Item | Change | Where | Gherkin r3 coverage (test) |
|---|---|---|---|
| CR-E5-02 | `buildTechnologyIndex` and `namesAppearingInText` beside `nameAppearsInQuote`. Each entry's text is tokenised once, known spans are computed once, and token runs are looked up in a `Set` of canonical forms. `toStackPosts` builds the index once per call. `nameAppearsInQuote` and the discovery tests are unchanged. | `discovery/technology-extraction.ts`, `stack-posts/stack-post-builder.ts` | ING "The faster matcher finds exactly what the per-criterion rule finds" (6 Gherkin rows, 20 mixed rows and 2,000 seeded random texts compared with the old per-criterion loop); ING "Matching 100 entries against 40 criteria completes within the budget" (`stack-post-match.spec.ts`: 100 × (300 + 1,000) characters × 40 criteria, measured once after one warm-up: 148 ms, was 3,995 ms) |
| CR-E5-03 | A non-`AlertFeedError` (or `url_not_allowed`) in a scheduled read leaves the feed's state alone. The run still counts it in `feeds_failed`. One `error` line: `Alert feed {id} ({mask}) read failed: internal error {Class} at {file}:{line}` (class name, first frame under `src/` or `dist/`; never the message or cause). If `recordFailure` itself throws after a real fetch failure, that is logged the same way. | `stack-posts/stack-posts-reader.ts` (`buildPosts`, `safeErrorSummary`) | AF "An internal error during a scheduled read leaves the feed's stored state unchanged…" (4 rows: DB trigger refuses the read write, builder throws on a healthy feed, builder throws on a `timed_out` feed, stored URL fails the allowlist); AF "An internal error does not hide a real fetch failure in the same run" (`stack-posts.int-spec.ts`); `stack-posts-reader.spec.ts` for the log summary |
| CR-E5-01 | `verificationFieldErrors(body, today)` checks the WAT future date with the other rules, so the controller returns every field error in one 400. The service keeps its own `future_date` check as a guard. | `stack-posts/field-errors.ts`, `stack-posts.controller.ts`, `stack-posts.service.ts` (`today()`) | AFV "The API returns every field error of a verification save together" (4 rows); AF "The API returns the URL and label errors of a registration together" |
| CR-E5-04, SEC-E5-06 | `codePointLength` and `hasDisallowedControlCharacters` in contracts. The zod schemas and `field-errors.ts` use them. Order per field: `missing`, `invalid_characters`, `too_long`. New problem `invalid_characters`. No migration (the DB already counts code points). | `packages/contracts/src/stack-posts.ts`, `stack-posts/field-errors.ts` | AFV "…refuses a basis that contains a control character…" (11 rows), "A basis with tabs and line breaks is saved as typed" (4), "Basis length is counted in code points…" (API rows); AF "…refuses a label that contains a control character" (6), "Characters outside the C0 range and DEL are allowed in a label" (4), "Label length is counted in code points…" (API rows, `char_length` checked) |
| SEC-E5-07 | The ADR 0012 lint block also refuses dynamic `import()` whose source is not a `./` or `../` string literal, `require(...)`, `node:module`/`module` (`createRequire`), every `<http module>/*` subpath, and `window.fetch`/`self.fetch`. | `apps/api/eslint.config.js` | `stack-posts-lint-guard.spec.ts`: 15 bypass probes fail the lint, 3 local-code probes and `alert-feed-http.ts` pass |
| D-E5-14 | `renderDailySummary` ends the text part with C-SP-EMAIL-TEXT-SUMMARY (the preheader string), after "Open your dashboard: {url}" and a blank line. In the text part the footer moves before that link; the HTML part is unchanged. | `notification/email-content.ts` | DS "The plain-text email ends with the summary line including the new-posts count" (5 rows, `email-stack-posts.spec.ts`; the sent MIME in `stack-posts-summary.int-spec.ts`) |

Test-harness fix found while adding CR-E5-03: compiling a Nest testing module replaces the static logger with `TestingLogger`. The `stack-posts.int-spec.ts` capture was therefore blind to every log line after the first `createTestApp`, and its `afterEach` URL-privacy assertion checked nothing. `beforeEach` now re-installs the capture, and the full file passes with the check active.

Frontend responsibilities from r3 (no backend change): the client-side `invalid_characters` checks and copy (C-SP-FEED-LABEL-ERR-CHARS, C-SP-VERIFY-BASIS-ERR-CHARS) through the shared helpers, both errors after one submit, the "via the form" rows of the code-point scenarios, untitled copy on the page, row motion (N-1), F-QA-E5-06.

## Blockers and repair handoff

None for the backend scope.

Pre-existing, outside EPIC-0005 scope, reported for routing (not a blocker of this unit): `test/submission.int-spec.ts` › "saving 80 skips a queued 7 of 10 posting as weak_core_match…" fails when the file runs in full. It finds `form_agent` `ai_call` rows left by earlier tests, because the file's `beforeEach` does not clear `ai_call`. It passes in isolation and fails identically at the pre-EPIC-0005 base 0b9ad46 (`be-int-submission-base.log`). No EPIC-0005 commit touches `src/submission`, `src/ai` or that test. Route: triage → EPIC-0004 test owner.

## Development setup

- Tools: Node and pnpm per the repo root, Docker running (Testcontainers starts one Postgres per integration run).
- Install: `pnpm install` at the repo root.
- Unit tests: `cd apps/api && npx vitest run --project unit` (no Docker).
- Integration tests: `cd apps/api && npx vitest run --project integration` (Docker). Stack posts only: add `test/stack-posts.int-spec.ts test/stack-posts-summary.int-spec.ts`.
- Migrations: `0013-stack-posts` runs with the existing migrator (`pnpm --filter api migrate` after build, or compose's migrate step).
- Environment: no new required variable. `ALERT_FEED_TEST_ORIGIN` (optional, browser QA only) points the Alert feed client at a local feed server after the allowlist check. Repair wave 1 (SEC-E5-04): it also needs `ALERT_FEED_TEST_ORIGIN_ENABLED=1` and must be `http://127.0.0.1:<port>` or `http://localhost:<port>`; the api and worker refuse to start otherwise, and always when `NODE_ENV=production`.
- Seed data: none needed. Register a feed through the page or the API against a local feed server, or insert `stack_post` rows directly for list QA.

## TL;DR for downstream agents

The backend for Stack posts is complete on `feat/epic-0005-stack-posts`, with five session-guarded `/v1/stack-posts` routes. They cover verification (upsert, WAT date rule), feed registration (strict Google Alerts URL, limit 10, duplicate, one fetch with six failure reasons, full URL only in the 201), idempotent removal, and a paged posts list (50 per page, `totalCount`, `totalPages`). A pg-boss read at 02/08/14/20 WAT skips during the global pause and without a verification. It retries 429/5xx twice, dedupes by canonical LinkedIn URL and applies 90-day/2,000-post retention. The daily summary gains a section with no snippets, masked failing feeds and the D-E5-3 window keyed on claim time. Author evidence: Stack posts integration 85/85 (three runs), full integration 906/907 (the one failure is pre-existing at base 0b9ad46, not EPIC-0005), unit 2576/2576, tsc and lint clean. No backend blockers. QA, Security and independent review have not run. Follow-ups r1 (v1.14.1): all field errors in one response, code-point lengths, `invalid_characters` for control characters in label and basis, internal read errors leave feed state alone, the matcher indexes criteria (148 ms worst case), a stricter ADR 0012 lint guard, and the text email ends with the count line. The Frontend builds against [`api-contract.md`](./api-contract.md) v1.14.1 and derives empty states from `verification`, `feeds.length` and `totalCount`.
