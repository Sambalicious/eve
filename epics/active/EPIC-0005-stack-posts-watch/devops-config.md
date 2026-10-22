# DevOps config: EPIC-0005 Stack posts watch

Author: DevOps Engineer. Docs only: no source, Compose, Dockerfile, `.env.example` or CI file was changed. Proposed changes are recorded inline and marked **Proposed**.

Candidate: `feat/epic-0005-stack-posts` at `91ce7e6` (worktree `job-assistant-e5`). Migration `apps/api/src/db/migrations/0013-stack-posts.ts`, sha256 prefix `5112b3358f86`.

Inputs: `backend-spec.md`, `architecture.md`, `api-contract.md` (v1.14.0; labelled v1.13.0 when this config was written), `seo-plan.md` (crawl configuration), `docs/adr/0012-path-restricted-alert-feed-client.md`. Format reference: EPIC-0004 `devops-config.r1.md`. Checked against `docker-compose.yml`, `apps/api/Dockerfile`, `.env.example`, `apps/api/src/db/*`, `apps/api/src/stack-posts/*` and `apps/api/src/worker/stack-posts-jobs.ts`.

Cost reporting (`reporting_only`): Estimate unavailable. No shared whole-feature estimate was handed in, and this role has no price or token telemetry. Actual cost unavailable. The monthly infrastructure estimate below is separate. This epic does not change it.

## Verification performed by DevOps

All steps ran on 2026-10-22 on macOS with Docker 28.3.2 and `postgres:17-alpine`. Each scratch container (`e5-devops-pg`) was removed by an `EXIT` trap, and none was left afterwards. Scripts: `$TMPDIR/kilo/e5-devops/rb.mjs`, `ord.mjs`.

| Step | Command or method | Result |
|---|---|---|
| Build | `pnpm --filter @eve/contracts build && pnpm --filter @eve/api build` | exit 0 |
| Image | `docker build -f apps/api/Dockerfile .` → in-image `import("saxes")` and the migration list | `saxes ok`; list ends `0012-job-criteria,0013-stack-posts`; exit 0. Image removed afterwards. |
| 1. Fresh up | compiled `migrateToLatest` (the code `migrate.cli.js` runs) | 0001–0013 `Success` |
| 2. Seed | one row in each of the four tables, including `stack_post.source_feed_id` → `alert_feed` | OK |
| 3. Previous image (migration list without 0013) before any rollback step | `migrateToLatest` | `corrupted migrations: previously executed migration 0013-stack-posts is missing`. A pure image retag is refused. |
| 4. Rollback A: `delete from kysely_migration where name = '0013-stack-posts'`, then previous image | `migrateToLatest` | no pending migrations, no error. The four tables and their rows are kept. |
| 5. Roll forward A: re-insert the marker, then new image | `migrateToLatest` | no pending migrations. Rows intact (1 post, 1 feed). |
| 6. Rollback B: new image `migrator.migrateDown()` with data present | Kysely | `0013-stack-posts` Down `Success`. All four tables are dropped (FK order holds). The previous image then migrates cleanly, and the new image re-applies 0013. |
| 7. Unsafe path: marker deleted while the tables exist, then **new** image migrate | `migrateToLatest` | `relation "alert_feed_verification" already exists`. The transaction rolled back, the tables were untouched, the marker was still absent and migrate failed. This is safe but noisy. |
| 8. Down path via a standalone `Migrator` on a fresh DB (as an operator would run it) | `node --input-type=module -e …migrateDown()` | exit 0. `max(name)` = `0012-job-criteria`, 0 Stack posts tables |
| 9. Ordering: after 0013 is applied, add `0012-access-request` (EPIC-0003) | Kysely | `corrupted migrations: expected previously executed migration 0012-job-criteria to be at index 11 but 0012-access-request was found…`. Renamed to `0014-access-request`, it applies. |
| Live stack (read-only) | `select name from kysely_migration` on `eve-postgres-1` | ends at `0011-postings-paging-filter`. Neither 0012 nor 0013 is applied yet, and no `0011-job-criteria` row exists, so EPIC-0004's renumbering is safe on this database. |

**Down-path reasoning (verified against the code).** `down()` drops `stack_post_run`, then `stack_post` (which holds the FK to `alert_feed`), then `alert_feed`, then `alert_feed_verification`. The order is correct, because no table is dropped while another still references it. No existing table is altered by `up()`, so `down()` restores the 0012 schema exactly. Grants need no undo: they attach to the dropped tables. `down()` is **destructive**: it deletes the registered feed URLs (capability URLs), the verification record, every stored post and the run history. Use it only to remove the feature for good. For an image rollback use path A, which keeps the data and is reversible.

## Infrastructure overview

The target is unchanged: the single-host Docker Compose stack (`docker-compose.yml`, ADR 0004). Its services are `postgres:17-alpine`, `provision-roles`, `migrate`, `api`, `worker`, `submission-volumes`, `browser` (Playwright MCP) and `egress` (Squid). One image (`apps/api/Dockerfile`, tag `eve-api:local`) serves `provision-roles`, `migrate`, `api` and `worker`.

- New services, ports, volumes, images or managed services: **none**. The epic adds four tables in the existing Postgres and one pg-boss queue (`stack-posts.read`) in the existing `pgboss` schema.
- New dependency: `saxes` 6.0.0 (`apps/api/package.json:41`). It is a runtime dependency and was verified present in the built image.
- Monthly cost: unchanged. The default is still USD 24 (`SPEND_HOSTING_MONTHLY_USD`). The feature adds at most about 40 GETs a day to `www.google.com` (10 feeds × 4 runs, plus up to 2 retries each), with no AI call and no spend entry (AC 6.5).
- Why no change: `architecture.md:13` says one new module in the existing modular monolith, with no new process, store, queue or third-party service.

## Dockerfile

Unchanged. The build stage already copies `packages/contracts` (new `stack-posts.ts`, `stack-search-links.ts`) and `apps/api`. `pnpm --filter @eve/api deploy --legacy --prod` carries `saxes` into `/out/node_modules`. The migration compiles into `dist/db/migrations/` and is registered in `migrations/index.ts`. Verified by the image build in the table above.

## CI/CD pipeline

The repository has no `.github/` directory and no hosted CI. Verification runs locally through `turbo run build|typecheck|lint|test`. This epic adds no workflow: a hosted pipeline is not in the engineering spec (rule 05). The epic's integration files (`test/stack-posts.int-spec.ts`, `test/stack-posts-summary.int-spec.ts`) use the existing single Testcontainers Postgres and a local `FakeFeedServer` on 127.0.0.1. They need no network access to Google or LinkedIn, so a future CI runner needs only Docker, as before.

## Environment variables

**No new required variable.** `.env.example` and the Compose `environment:` blocks need no change.

| Name | Description | Example value | Secret? |
|---|---|---|---|
| `ALERT_FEED_TEST_ORIGIN` (optional, **not** in Compose) | Browser-QA-only replacement for the `https://www.google.com` origin. It is applied **after** the allowlist check passes on the real URL. Repair wave 1 (SEC-E5-04): `alertFeedTestOriginFromEnv` (`alert-feed-http.ts`) makes the api and the worker refuse to start when it is set and (a) `NODE_ENV=production`, (b) `ALERT_FEED_TEST_ORIGIN_ENABLED` is not exactly `1`, or (c) the value is not `http://127.0.0.1:<port>` or `http://localhost:<port>` with no path, query or credentials. `createAlertFeedHttp` repeats the production and loopback checks. The provider runs at module init in both processes (`stack-posts.module.ts`) and logs a warning that names the variable, never its value, while it is active. | `http://127.0.0.1:8080` | No |
| `ALERT_FEED_TEST_ORIGIN_ENABLED` (optional, **not** in Compose) | Explicit opt-in for `ALERT_FEED_TEST_ORIGIN` (SEC-E5-04). Only the exact value `1` enables it. Has no effect on its own. | `1` | No |

Notes:
- Deploy assertion (SEC-E5-04): production and staging environments must leave `ALERT_FEED_TEST_ORIGIN` and `ALERT_FEED_TEST_ORIGIN_ENABLED` unset. If either is set by mistake, the loopback-only and opt-in checks still keep reads off any non-local host, and `NODE_ENV=production` stops the process. Browser QA on the host sets both, for example `ALERT_FEED_TEST_ORIGIN_ENABLED=1 ALERT_FEED_TEST_ORIGIN=http://127.0.0.1:8099`.
- The runtime image sets `ENV NODE_ENV=production` (Dockerfile), and Compose does not pass `ALERT_FEED_TEST_ORIGIN` through. So it cannot reach the containers by accident. Do **not** add it to `docker-compose.yml` or `.env.example`. A browser-QA fake feed container is not provided. Per `architecture.md:168`, browser QA uses seeded rows, and the int-specs cover registration.
- Schedule, retries, timeout, size cap, limit and retention are code constants, not variables: `STACK_POSTS_READ_CRON`, `ALERT_FEED_RETRY_DELAYS_MS`, a 10 s timeout, 1 MiB, 10 feeds, and `RETENTION_DAYS = 90` with 2,000 posts.

## Secrets management

Unchanged. The epic adds no secret to `.env`. One new piece of sensitive **data** exists. An Alert feed URL is a capability URL (whoever has it can read the feed), so treat `alert_feed.url` like a credential:
- It is stored in plain text in Postgres by design (`architecture.md:72`, D-E5-5). Database access is already full compromise (the Gmail app password and session secrets live beside it).
- It is returned only in the `POST /v1/stack-posts/alert-feeds` 201 with `cache-control: no-store`. It never appears in logs, errors, email or run rows.
- Backups and `pg_dump` files therefore contain feed URLs. Handle them as secrets (see Backup).

## Egress

| Process | Destination | Why | Path |
|---|---|---|---|
| **worker** | `https://www.google.com/alerts/feeds/{digits}/{digits}` only | Scheduled reads (`StackPostsReader`) | Direct Node `fetch` from `alert-feed-http.ts`, over the `eve_default` network |
| **api** | the same, one GET per registration | The registration fetch is synchronous inside `POST /v1/stack-posts/alert-feeds` (AC 4.4, `stack-posts.service.ts`) | Direct Node `fetch`, over `default` |

Correction to the brief: the egress is **not worker-only**. The api process also makes the registration GET. Both processes use the same client and the same allowlist.

- **Allowlist is in code, not in the network.** `alert-feed-http.ts` accepts only the exact pattern (`https:`, host `www.google.com`, no port, no credentials, no query, no fragment, path `^/alerts/feeds/[0-9]+/[0-9]+$`). It rebuilds the request from the constant origin plus the parsed path. It uses `redirect: "manual"`: any 3xx becomes `redirected`, and `Location` is never read. Entry links are never requested. linkedin.com is never contacted. The DB `check` on `alert_feed.url` repeats the pattern.
- **Squid `egress` proxy (ADR 0008): no change.** It is the browser's only route out on the internal `browser-net`. Its allowlist is the per-attempt file the worker writes for submissions (`SUBMISSION_EGRESS_ALLOWLIST_FILE`). Feed reads do not go through it. ADR 0012 rejects routing them there, because Squid filters by host only and would add no path control. Do **not** add `www.google.com` to that allowlist. Adding it would let the submission browser reach Google search, which AC 6.1 forbids.
- `www.google.com` is not added to `BOARD_API_HOSTS` (unit test "does not add www.google.com…").
- The `api` and `worker` containers already have unrestricted outbound access on `default` (board readers, Anthropic, Gmail SMTP). The feature needs DNS resolution and TCP 443 to `www.google.com`. **Proposed, only if a host or cloud firewall is introduced later:** allow `www.google.com:443` from api and worker. Path restriction stays in code, because a firewall cannot see the TLS path.

## pg-boss schedule

| Item | Value | Source |
|---|---|---|
| Queue | `stack-posts.read`, `policy: "singleton"`, `retryLimit: 0` | `stack-posts-jobs.ts:29` |
| Schedule | cron `0 2,8,14,20 * * *`, `tz: "Africa/Lagos"` (02:00, 08:00, 14:00, 20:00 WAT). The 20:00 run precedes the 21:00 daily summary. | `stack-posts-jobs.ts:6-9,30`; D-E5-8 |
| Registration | `createQueue` and `schedule` run on every worker boot (`onApplicationBootstrap`). Both are idempotent, so a restart never shifts the times. | `stack-posts-jobs.ts:27-34` |
| Missed runs | pg-boss default missed policy `skip`: a worker that is down at 08:00 does not catch up. Reading continues at the next tick (Gherkin "After resume, reading continues at the next run"). | pg-boss 12.38.0 `plans.js` `SCHEDULE_MISSED_POLICIES` |
| Schema | Installed by `migrate` as the owner role (`installJobQueueSchema`). The worker runs pg-boss with `migrate: false`. No new grants are needed beyond `grantRuntimeAccess` on `pgboss`. | `job-queue-schema.ts`, `migrate-and-grant.ts` |

Check after deploy, read-only:

```
docker compose exec postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c \
  "select name, cron, timezone from pgboss.schedule where name = 'stack-posts.read';"
```

The expected result is one row: `0 2,8,14,20 * * *`, `Africa/Lagos`.

## Deployment runbook

### 1. First-time deployment

Unchanged: `cp .env.example .env`, fill it in, then `docker compose up --build`. On an empty database `migrate` applies 0001–0013. The feature is inert until the Candidate records a verification (see "Rollout and feature-off").

### 2. Rolling update (normal deploy)

```
docker tag eve-api:local eve-api:pre-0013          # keep the previous image for rollback
docker compose exec -T postgres pg_dump -U "$POSTGRES_USER" -Fc "$POSTGRES_DB" > backup-pre-0013-$(date +%F).dump
docker compose build
docker compose up -d                                 # provision-roles -> migrate -> api + worker
docker compose ps -a migrate                         # must show exit 0
docker compose logs migrate | tail -2                # "Applied migrations: …, 0013-stack-posts"
docker compose ps                                    # api and worker healthy
```

The stack runs on a single host, so api and worker restart briefly. Compose `depends_on: migrate: service_completed_successfully` keeps both down until the schema is migrated.

### 3. Database migration deploy (0013)

Order, enforced by Compose:
1. `provision-roles` (idempotent).
2. `migrate` runs `migrateAndGrant` as the owner role:
   1. Kysely applies pending migrations in name order, each in a transaction (Postgres supports transactional DDL). `0013-stack-posts` creates `alert_feed_verification`, `alert_feed`, `stack_post` and `stack_post_run`, plus five indexes. It alters no existing table and copies no data.
   2. It installs the pg-boss schema.
   3. It grants DML on every table, including the four new ones, to the runtime role. The int-spec "the runtime role can read and write the four tables but not alter them" covers this.
3. The api and worker start. On boot the worker registers `stack-posts.read`.

**Migration order.**
- On this branch the chain is `0011-postings-paging-filter` (origin/main), then `0012-job-criteria` (EPIC-0004, renumbered from `0011-job-criteria` on this branch per D-E5-9), then `0013-stack-posts`. The live database is at `0011-postings-paging-filter`, so this deploy applies **0012 and 0013 together**. Follow the EPIC-0004 pre-deploy steps for 0012 as well (`devops-config.r1.md` "Database migration deploy"). Its JSON line now reads `"migration":"0012-job-criteria"`.
- Kysely refuses a migration whose name sorts before an already-applied one (verification step 9). So:
  - EPIC-0003's `0012-access-request` (branch `feat/epic-0003-landing`) collides with `0012-job-criteria`. If EPIC-0003 merges after EPIC-0004/0005, it must take the next free number (`0014-…`, or later if another lands first). If EPIC-0003 merges first, EPIC-0004 and EPIC-0005 must renumber after it before deploy. Either way, the number must be fixed before the first database runs either migration. Renaming an applied migration needs a manual `kysely_migration` edit.
  - EPIC-0002 `epic-0002/slice-a0-a1` already uses `0013-multi-candidate`, which collides with `0013-stack-posts`. Its `architecture.r4.md:5` rule ("next free number after `main`") resolves the collision, but only if whichever epic merges second renumbers. EPIC-0002's tenancy migration must also classify the four new tables. All four are installation-wide with no `candidate_id` (AC 4.9). This is a merge-coordination item, not an EPIC-0005 defect.
  - The existing guards are `test/database.int-spec.ts` and `test/slice1-upgrade.int-spec.ts`, which assert the exact list, and the stack-posts migration-chain test, which asserts the last three names. Re-run them after every rebase.
- Duration: four `create table` and five `create index` statements on empty tables. This is sub-second.
- Failure: the transaction rolls back and `migrate` exits 1. The api and worker do not start, and the database stays at the previous level. Fix the cause and rerun.

### 4. Rollback procedure

A pure image retag is **not** a rollback. The previous image's `migrate` refuses a database with `0013-stack-posts` applied (step 3 above). Its api and worker then never start. Choose one path.

**A. Keep the data (default, reversible).** The four tables are new and unreferenced by older code, so the previous image ignores them. Verified in steps 4 and 5. Run as the owner role, with api and worker stopped:

```
docker compose stop api worker
docker compose exec postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 -c \
  "delete from kysely_migration where name = '0013-stack-posts';"
docker tag eve-api:pre-0013 eve-api:local
docker compose up -d --no-build        # old migrate: "No pending migrations"
```

- Rolling back to an image before EPIC-0004 (origin/main, last `0011-postings-paging-filter`): also apply the EPIC-0004 marker step, with the renumbered name `delete from kysely_migration where name = '0012-job-criteria';`, and read its caveats in EPIC-0004 `devops-config.r1.md` "Rollback procedure (r1)".
- Run the delete only immediately before starting the previous image. If the **current** image's `migrate` runs while the marker is missing, it re-runs 0013 and fails on `create table` (step 7). That failure is safe but blocks startup.
- **Leftover pg-boss schedule.** The `stack-posts.read` row stays in `pgboss.schedule`. The previous worker never calls `unschedule` for it. Because of the default `skip` policy, a stale schedule makes the cron pass enqueue a job each tick with no handler: 4 queued jobs a day, which do nothing and are harmless. **Proposed** cleanup during a rollback longer than a day, as the owner role (this is what `boss.unschedule()` does; not executed in this verification):
  ```
  delete from pgboss.schedule where name = 'stack-posts.read';
  ```
  A worker built from this epic re-creates the row on boot.

Roll forward from A: do **not** rerun 0013. Restore the marker, then start the new image:

```
docker compose stop api worker
docker compose exec postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 -c \
  "insert into kysely_migration (name, timestamp) values ('0013-stack-posts', now()::text);"
docker compose up -d --build           # migrate: "No pending migrations"
```

Feeds, verification and posts survive (step 5). Reads resume at the next cron tick. There is no catch-up.

**B. Remove the feature and its data (destructive, irreversible without a backup).** Use this only when Stack posts must be removed entirely, for example because a feed URL leaked and the stored data must go. With api and worker stopped, run the new image's down step once as the owner role, then deploy the previous image:

```
docker compose stop api worker
docker compose run --rm --no-deps -e DATABASE_URL="$MIGRATION_DATABASE_URL" migrate \
  node --input-type=module -e 'import { Migrator } from "kysely/migration"; import { migrations } from "./dist/db/migrations/index.js"; import { createDatabase } from "./dist/db/create-database.js"; const db = createDatabase(process.env.DATABASE_URL); const r = await new Migrator({ db, provider: { getMigrations: async () => migrations } }).migrateDown(); console.log(JSON.stringify(r.results)); await db.destroy(); if (r.error) { console.error(r.error.message); process.exitCode = 1 }'
docker tag eve-api:pre-0013 eve-api:local
docker compose up -d --no-build
```

`migrateDown` steps back exactly one migration, the last applied. Confirm the output is `0013-stack-posts` Down `Success` before continuing. Verified in steps 6 and 8 (on the host against the compiled `dist`; the in-container invocation above uses the same code from `/app`). Then delete the pg-boss schedule row as in A. Revoking the URL on the Google side (deleting the alert) is the Candidate's step; Eve cannot do it.

If the deploy itself failed (0013 rolled back, `migrate` exit 1), no rollback step is needed. The marker was never written.

## Rollout and feature-off

The feature ships **off by data, not by flag**. No new environment flag exists. Turning it on is the Candidate's own verification step, and turning it off uses existing controls.

| State | Behaviour | Evidence |
|---|---|---|
| After deploy, no verification row (`alert_feed_verification` empty) | Every scheduled run records `outcome = 'skipped_unverified'` and makes **zero** requests. Registration returns `409 alert_feeds_not_verified` before any fetch. The page shows the verification form, and search links still work (built client-side, no request). | `stack-posts-reader.ts:43`; Int "skips without a verification…", "before verification: 409…" |
| Verified, no feeds | Runs make no request (`with no feed registered…`) and record `completed` with zeros. | Int test |
| Verified with feeds | Reads at 02/08/14/20 WAT. | — |

Rollout steps:
1. Deploy (runbook §2). Confirm `migrate` exit 0, the `pgboss.schedule` row, and api and worker healthy.
2. At the next tick, confirm one `stack_post_run` row with `skipped_unverified` and the worker log line `Stack posts read skipped: skipped_unverified`. No outbound request is made.
3. Before the Candidate records a verification, confirm PRD open question 2 (a saved, sanitised real Google Alerts feed parses). The synthetic fixtures are not proof of Google's live format. This is a release item for the PM and QA, not a DevOps gate.
4. The Candidate verifies, then registers one feed. Watch the next run's log line and its `stack_post_run` counters.

Feature-off options, from least to most invasive:
1. **Remove every feed** (Candidate, through the page). Runs make no request. Posts stay until retention removes them.
2. **Clear the verification** (operator, as owner or runtime role). Runs skip as `skipped_unverified` and registration is refused. Feeds and posts are kept. The API has no route to clear it, by design (AC 3.1/3.4):
   ```
   delete from alert_feed_verification;
   ```
3. **Global pause** (existing control). It stops scheduled reads (`skipped_global_pause`), but it also pauses all other automation. It is not specific to this feature. Registration still runs during a pause (AC 6.6).
4. **Rollback path A or B** above.

A cost pause does **not** stop reads (AC 6.5): the feature spends nothing.

## Observability

### Logs (stdout; `docker compose logs api|worker`)

Fastify request logging is off (`create-http-app.ts:9`). Lines come from Nest `Logger`. No log rotation is configured (no `logging:` block), so retention is the Docker daemon default, as before.

| Process | Line | Fields | Use |
|---|---|---|---|
| worker | `Stack posts read: {n} feeds read, {n} failed, {n} new, {n} deleted` | counts only | Run summary, one line per completed run |
| worker | `Stack posts read skipped: skipped_global_pause \| skipped_unverified` | outcome | Skipped run |
| worker | `Alert feed {id} ({mask}) read failed: {reason}` (warn) | feed UUID, `…NNNNNN` mask, one of six codes | Per-feed failure |
| worker | `Alert feed {id} ({mask}) read failed: {ErrorName}` (error) | error **class name** only | Unexpected failure, stored as `unexpected_response` |
| worker | `Stack posts read failed: {ErrorName}` (error) | error class only | Whole run threw (e.g. DB down). The job fails, with no retry (`retryLimit 0`). |
| api | `Alert feed {id} ({mask}) registered, {n} posts stored` | id, mask, count | Registration success |
| api | `Alert feed registration ({mask}) refused: {reason}` (warn) | mask, reason | Registration fetch failure |
| api | existing `ApiExceptionFilter` 500 line `{name}: {message}` | — | Unexpected server error |

**Never log a feed URL.** Logs carry only the feed id and `maskAlertFeedUrl` (label plus the last 6 digits).
- `alert-feed-http.ts` never forwards `error.message` or `error.cause` from `fetch`, because undici puts the host and path there.
- The int-spec `afterEach` asserts that no log line contains the feed's digits.
- Operator rule: do not raise log levels or add debug logging of request objects, `feed.url` or `fetch` errors in this module. Do not paste `alert_feed` rows into tickets.
- Residual for Security: the generic 500 path logs `exception.message`. Postgres puts the offending value in `detail`, not in `message`, for check and unique violations, so a constraint failure on `alert_feed` does not print the URL. This is noted, not changed.

Useful filters:

```
docker compose logs worker | grep -E 'Stack posts read'
docker compose logs worker api | grep -E 'Alert feed .* (read failed|refused)'
```

### Run health (Postgres, read-only)

`stack_post_run` is the operability record (AC 6.6). Runs older than 90 days are pruned by retention.

```sql
-- Last 8 runs (two days).
select started_at at time zone 'Africa/Lagos' as wat, outcome, feeds_read, feeds_failed, posts_stored, posts_deleted,
       finished_at - started_at as took
from stack_post_run order by started_at desc limit 8;

-- Feeds currently failing (masked by hand; never select url into a shared channel).
select id, label, last_failure_reason, last_failed_at, last_read_at from alert_feed where last_failure_reason is not null;
```

A `running` row with no `finished_at` that is older than about 10 minutes means the worker died mid-run. The worst case for a full run is 10 feeds × 3 attempts × 10 s plus about 5 s of backoff each, under 6 minutes. The row is not reused, and the next tick starts a new one.

### Alerts

This single-Candidate stack has no pager. As for the rest of the stack, alerts are checks the operator runs or a cron greps for.

| Signal | Threshold | Action |
|---|---|---|
| `migrate` exit code | ≠ 0 | Stack does not start. Read `docker compose logs migrate`. |
| No `stack_post_run` row | none in the last 7 h while the worker is healthy | Check the `pgboss.schedule` row and the worker log for pg-boss errors |
| `running` run older than 10 min | any | Worker crash or hang. Check worker health and restart. |
| Same feed failing | `last_failure_reason` set across ≥ 4 consecutive runs (one day) | `redirected` usually means Google answered with a consent or "sorry" page (ADR 0012 consequence). Eve does not work around it. The Candidate re-creates the alert or removes the feed. The daily summary already lists failing feeds. |
| `not_a_feed` on every feed | after the first real registration | The real feed format differs from the fixtures (PRD open question 2). Route to backend-engineer. |
| `Stack posts read failed:` | any | Whole-run failure. Usually the DB. There is no retry until the next tick. |
| Any log line containing `/alerts/feeds/` | any | Feed URL leak. Treat it as a security incident: rotate (re-create) the alert and route to security. |

Tools: Docker Compose logs, `psql`, the `stack_post_run` and `alert_feed` tables, and the daily summary email's "Stack posts" section. No new tool was added.

### Crawl configuration (from `seo-plan.md`)

Confirmed. No DevOps change is needed for crawlers in this epic.
- `apps/web/index.html:10` ships `<meta name="robots" content="noindex, nofollow" />`. `/stack-posts` is served from this SPA shell, so the noindex is present in the initial HTML.
- `apps/web/public/` contains only `favicon.svg`. No `robots.txt` or sitemap ships. EPIC-0003 owns `robots.txt` (`User-agent: *`, `Disallow: /v1/`, `Allow: /`) and the noindex `app.html` fallback. `Disallow: /v1/` also covers `/v1/stack-posts*`.
- Do **not** add `Disallow: /stack-posts`, because a blocked crawler cannot read the noindex meta. Never prerender `/stack-posts`, and never list it, a post URL or a feed URL in a sitemap.
- An `X-Robots-Tag: noindex` header is not required here. If EPIC-0003 adds one for the shell or `/v1/*`, it covers these routes too.
- `ALERT_FEED_TEST_ORIGIN` is a server-side fetch origin. It must never appear in served HTML, `robots.txt` or a sitemap, and production refuses it.
- The SEO exposure checks E1–E10 belong to QA and Security.

## Backup and disaster recovery

The process is unchanged. The `job-assistant_postgres-data`, resume and document volumes are pinned. Never run `docker compose down -v` (see the `docker-compose.yml` header).

- Take a logical backup immediately before this deploy (runbook §2). It also covers 0012, which rewrites stored decisions.
- **Backup files now contain Alert feed URLs (capability URLs).** Store dumps with owner-only permissions (`chmod 600`), keep them off shared drives and out of git, and delete superseded dumps. Anyone holding a dump can read the Candidate's alert feeds until the alerts are re-created on Google.
- Restore: stop api and worker, run `pg_restore --clean --if-exists -d "$POSTGRES_DB"` from the dump as the bootstrap user, then deploy the image whose migration list matches the dump's `kysely_migration`. A dump taken before 0013 restored under the new image simply re-applies 0013, with empty tables.
- Data loss tolerance: `stack_post` is derived and capped (90 days, 2,000 rows), and the next runs refill it from the feeds. `alert_feed` and `alert_feed_verification` are Candidate input. Without a backup the Candidate re-enters them (re-registering needs the original feed URLs from Google Alerts).

## TL;DR for downstream agents

EPIC-0005 adds no infrastructure: no new service, port, volume, image, secret, required environment variable or CI file. The Dockerfile is unchanged, and the image builds with the new `saxes` dependency. Migration `0013-stack-posts` is additive: four new tables and no change to existing ones. It runs in the existing `migrate` service as the owner role, after `0012-job-criteria`, and the runtime role gets DML grants. The live database is at `0011-postings-paging-filter`, so this deploy applies 0012 and 0013 together.

Rollback: an image retag is refused by Kysely. Path A, which keeps the data, is one owner-role statement, `delete from kysely_migration where name = '0013-stack-posts'`, plus the previous image. Roll forward re-inserts the marker. Path B runs the verified `down()`, which drops all four tables and deletes feed URLs and posts permanently. DevOps verified A, B and the failure modes on scratch Postgres. A stale `pgboss.schedule` row after a rollback is harmless, and the cleanup SQL is listed.

Migration numbering collides with EPIC-0003 `0012-access-request` and EPIC-0002 `0013-multi-candidate`. Whichever epic merges later must renumber before any database runs it, because Kysely refuses out-of-order names (verified).

Egress: `api` (registration) and `worker` (scheduled reads) make direct HTTPS GETs to `www.google.com/alerts/feeds/{d}/{d}` only. The path allowlist lives in code (ADR 0012). The Squid `egress` proxy and its allowlist are unchanged and must not gain `www.google.com`. The pg-boss queue `stack-posts.read` is a singleton with no retry, on cron `0 2,8,14,20 * * *` Africa/Lagos, with missed runs skipped.

The feature is inert until the Candidate records a verification: runs log `skipped_unverified` and make zero requests. The off switches are removing the feeds, `delete from alert_feed_verification`, the global pause, or rollback. Logs carry the feed id, the 6-digit mask, reason codes and counts, never a feed URL. Backups now contain capability URLs and must be handled as secrets. Crawl: `/stack-posts` stays noindex through `apps/web/index.html`, and nothing changes for robots or sitemaps. The optional `ALERT_FEED_TEST_ORIGIN` needs `ALERT_FEED_TEST_ORIGIN_ENABLED=1` and a loopback origin, crashes startup under `NODE_ENV=production` (the image default), and is not wired into Compose.

## Blockers

None from DevOps.

Non-blocking, for the controller:
- Migration-number coordination across EPIC-0003 (`0012-access-request`) and EPIC-0002 (`0013-multi-candidate`). Verification step 9 shows that the epic merging later must renumber. EPIC-0002's tenancy migration must also list the four new installation-wide tables.
- PRD open question 2 (a real Google Alerts feed sample) is still open before the Candidate verifies in production.
- Rollback path A's pg-boss schedule cleanup SQL was not executed in this verification.
