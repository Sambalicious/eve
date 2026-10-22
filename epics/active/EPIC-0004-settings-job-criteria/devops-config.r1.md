# DevOps config: EPIC-0004 Settings job criteria (r1)

> **Revision r1, repair wave 1 of 3 (finding-rollback).** This file is a copy of `devops-config.md` plus the "r1 re-verification" section below. The sections marked (r1) are updated: Database migration deploy, Rollback procedure, TL;DR and Blockers. Where r0 text conflicts with r1, r1 wins.

## r1 re-verification

New inputs: `backend-spec.r1.md` (r1 changes) and `architecture.r1.md` "Rollback (r1)". Candidate: base `14e50c4` plus the uncommitted tree. Migration `0011-job-criteria.ts` sha256 prefix `8eb767c51051`, matching backend-spec.r1. No source, infra or CI file was changed by DevOps.

**Change under test:** `match_evidence.criteria_version` is now `integer not null default 0 check (criteria_version >= 0)`. The rollback is a single `delete from kysely_migration where name = '0011-job-criteria'`.

**Method:** a scratch `postgres:17-alpine` container (`ja-r1-scratch`, removed by an `EXIT` trap, 0 left afterwards) and two compiled images:
- **New:** `apps/api/dist`, built from the working tree.
- **Old:** `git archive HEAD` extracted to `$TMPDIR/kilo/old-image`, installed with `--frozen-lockfile --offline`, and built with the same `pnpm --filter @eve/contracts build && pnpm --filter @eve/api build` as the Dockerfile. Its `dist/db/migrations` ends at `0010-cost-ceiling`.

Each migrate step calls the image's own compiled `migrateAndGrant` (the code `migrate.cli.js` runs) as the owner role. The old-code write is not hand-written SQL: it calls the **previous image's compiled** `DiscoveryRepository.recordEvaluation` as the runtime role `rt`, once for the insert path and once for the `on conflict do update` path. Script: `$TMPDIR/kilo/r1-rollback.sh`.

| Step | Result |
|---|---|
| `pnpm --filter @eve/api build` (after `@eve/contracts` build) | exit 0 |
| 1. New image migrate, 0001–0011 | Printed `{"migration":"0011-job-criteria","storedThreshold":"0.700","minCoreMatchPercent":70,"changedPostings":0}` and `Applied migrations: 0001-…, 0011-job-criteria`; exit 0. `\d match_evidence` shows `criteria_version integer not null default 0`, `CHECK (criteria_version >= 0)`. |
| 2. Old image migrate, **before** the rollback step | `corrupted migrations: previously executed migration 0011-job-criteria is missing`; exit 1. This is expected and confirms a pure image rollback is unsupported. |
| 3. Documented step: `delete from kysely_migration where name = '0011-job-criteria';` | `DELETE 1` |
| 4. Old image migrate, after step 3 | `No pending migrations`; exit 0. The old api and worker would now start (Compose `service_completed_successfully`). |
| 5. Old compiled `recordEvaluation`, insert then upsert, as `rt` | Both succeeded. Row: `criteria_version 0`, `criteria_technologies {}`, `covered_count 9`, `status ranked`, `technologies` null. The r0 not-null failure is gone. |
| 6. Roll forward: `insert into kysely_migration (name, timestamp) values ('0011-job-criteria', now()::text);`, then new image migrate | `No pending migrations`; exit 0. 11 executed migrations; `job_criteria` intact (70, version 1). 0011 was not re-run. |
| `vitest run --project integration test/job-criteria-migration.int-spec.ts` | 26 passed, including the two new rollback tests. |

**Verdict: procedure acknowledged.** The single-statement rollback and the marker-restore roll-forward in `architecture.r1.md` work as written against the real previous build. r0 needed two more steps, the `drop not null` on rollback and the restamp plus `set not null` on roll-forward. Both are now unnecessary and have been removed from the runbook below. Postings decided while rolled back carry `criteria_version 0`. The first criteria save after rolling forward restamps them (`architecture.r1.md:358`), and the runbook keeps that step.

**Finding status from DevOps: resolved.** Part (2), old-code writes, is fixed in code. Part (1), the old migrator, is accepted as a documented one-statement operator step. A pure image retag is still not a rollback, and the runbook says so. There are three residual notes, none blocking:
- `backend-spec.r1.md:362` still says "image rollback is safe" in the r0 handoff list. This contradicts its own r1 section and `architecture.r1.md:360`. The r1 text supersedes it. It should be corrected at the next backend revision.
- Architect sign-off on `architecture.r1.md` is pending with the controller, as backend-spec.r1 notes.
- The old web build shows no skip line for `technology_mismatch` postings while rolled back, and the old daily summary omits them. Both effects are cosmetic, as in r0.

Inputs: `backend-spec.md`, `architecture.md` (storage 0011, observability, deploy flow), `seo-plan.md` (crawl configuration), `frontend-spec.md` TL;DR. Candidate: base `14e50c4` plus the uncommitted EPIC-0004 tree on `epic-0004/job-criteria`.

Cost reporting (`reporting_only`): Estimate unavailable. No shared whole-feature estimate was handed in, and this role has no price or token telemetry. Actual cost unavailable. The monthly infrastructure estimate below is separate and unchanged by this epic.

Infra and CI files changed by this epic: **none**. Nothing in the epic needs a new service, variable, volume, image or workflow. Every claim below was checked against the files or by running the command named.

### Infrastructure overview

The target is unchanged: the single-host Docker Compose stack in `docker-compose.yml` (ADR 0004). It runs `postgres:17-alpine`, `provision-roles`, `migrate`, `api`, `worker`, `submission-volumes`, `browser` and `egress`. One image (`apps/api/Dockerfile`, tag `eve-api:local`) serves `provision-roles`, `migrate`, `api` and `worker`.

- Hosting: unchanged. No managed services were added; the epic uses the existing Postgres only. It adds the table `job_criteria` and columns on `job_posting` and `match_evidence`.
- Monthly cost: unchanged at the existing `SPEND_HOSTING_MONTHLY_USD` default of USD 24 (`apps/api/src/spend/spend-math.ts:39`). The only cost change is AI output tokens per posting evaluation. "Observability" below covers it.
- Why no change: the architecture's deployment-unit decision is "unchanged api and worker images; 0011 runs in the `migrate` Compose service" (`architecture.md:67`). The api and worker services keep `depends_on: migrate: service_completed_successfully`, so neither process starts on a schema that is not migrated.

### Dockerfile

Unchanged. `apps/api/Dockerfile` already builds `@eve/contracts` before `@eve/api`. The epic's new shared module (`packages/contracts/src/technology-names.ts`, `job-criteria.ts`) is inside `packages/contracts`, which the build stage already copies. The new migration is TypeScript under `apps/api/src/db/migrations/`. `tsc` compiles it into `dist/`, and `migrate.cli.js` loads it through `migrations/index.ts` (it is registered at line 30).

Verified locally:

```
pnpm --filter @eve/contracts build   # exit 0
pnpm --filter @eve/api build         # tsc -p tsconfig.build.json, exit 0
pnpm --filter @eve/api typecheck     # exit 0
```

`node apps/api/dist/db/migrate.cli.js` against a fresh `postgres:17-alpine` applied 0001 to 0011. It printed the 0011 JSON line, shown under "Observability".

### CI/CD pipeline

The repository has no `.github/` directory and no hosted CI. Verification runs locally through `turbo run build|typecheck|lint|test` (root `package.json`, `turbo.json`). This epic does not add a workflow: a hosted pipeline is not in the engineering spec, so adding one would break rule 05. No `turbo.json` change is needed. `test` already depends on `^build`, so the contracts package is built before api tests import the normaliser.

Impact of the epic's tests (measured on this laptop with Docker 28.3.2):

| Run | Files | Tests | Wall time |
|---|---|---|---|
| New EPIC-0004 integration files only (`job-criteria`, `criteria-evaluation`, `job-criteria-migration`) | 3 | 180 | 6.9 s |
| Full api integration project (`vitest run --project integration`) | 32 | 813 | 23.8 s |

- Testcontainers: there is still one Postgres container per run (`test/support/postgres.global-setup.ts`), and each file gets its own database from a migrated template. The new files add no container and no image. The 0011 tests run the real Kysely `Migrator` on fresh databases migrated to 0010.
- Timeouts: the integration project keeps `testTimeout`/`hookTimeout` at 120 s (`apps/api/vitest.config.ts:3`). The slowest new case, the 5,000-posting save, measured 223 ms against its 5 s assertion (backend-spec line 156). This leaves a wide margin on slower CI hardware.
- Requirement unchanged: any future CI runner needs a Docker daemon for Testcontainers, as before this epic.

### Environment variables

No new, renamed or removed variables. `.env.example` and the `environment:` blocks in `docker-compose.yml` need no change.

| Name | Description | Example value | Secret? |
|---|---|---|---|
| (none added) | The criteria live in the `job_criteria` table, not the environment. `POSTING_EXTRACTION_MAX_OUTPUT_TOKENS` (4,000) is a code constant (`posting-extraction.ts:16`), not a variable. | n/a | n/a |

Relevant existing variables: `ANTHROPIC_MODEL` and `SPEND_AI_INPUT_USD_PER_MTOK` / `SPEND_AI_OUTPUT_USD_PER_MTOK`. The two price variables are optional and default to USD 0.10 / 0.50 per MTok (`spend-math.ts:40`). They price the larger output reservation.

### Secrets management

Unchanged. Secrets stay in `.env` (never committed) and are injected through Compose `environment:`. The epic adds no secret. `job_criteria.saved` logs never contain the Candidate's entries (`architecture.md:284`).

### Deployment runbook

#### 1. First-time deployment

Unchanged: `cp .env.example .env`, fill it in, then `docker compose up --build`. On an empty database, 0011 seeds `min_core_match_percent = 70` (from the 0004 seed of 0.700). With no stored row the value is also 70.

#### 2. Rolling update (normal deploy)

```
docker compose build                 # one image for migrate, api, worker
docker compose up -d                 # provision-roles -> migrate -> api + worker
docker compose logs migrate          # read the 0011 line (see Observability)
docker compose ps                    # api and worker healthy
```

The stack is single-host, so a brief restart of api and worker is expected. The `migrate` service must exit 0 before api and worker start (Compose `depends_on`).

#### 3. Database migration deploy (0011) (r1)

Order, enforced by Compose:

1. `provision-roles` (idempotent).
2. `migrate` runs `migrateAndGrant` as the owner role (`apps/api/src/db/migrate-and-grant.ts`):
   1. Kysely runs pending migrations. 0011 runs in one transaction, because Postgres supports transactional DDL. In that transaction it:
      - creates and seeds `job_criteria`;
      - adds `job_posting.technologies`, plus `match_evidence.criteria_version integer not null default 0 check (>= 0)` and `criteria_technologies text[] not null default '{}'`;
      - re-decides step 4 from stored counts, with no AI call;
      - stamps `criteria_version = 1` and the threshold on existing evidence;
      - comments the superseded `evaluation_setting.match_threshold`;
      - prints the JSON line.
   2. The pg-boss schema install.
   3. DML grants to the runtime role on every table, which picks up `job_criteria`.
3. `api` and `worker` start on code that no longer types `match_threshold`. New code always writes `criteria_version >= 1`; the value 0 appears only on rows written by pre-epic code during a rollback.

Before the deploy:
- Take the backup described under "Backup and disaster recovery". 0011 rewrites `job_posting.status` for any posting whose stored threshold rounds differently (AC 7.4). For a stored 0.700 it changes nothing (r1 run: `changedPostings: 0`).
- Keep the previous image available locally (e.g. `docker tag eve-api:local eve-api:pre-0011` before `docker compose build`). The rollback below needs it, and the Compose file builds a single `eve-api:local` tag.

Duration: one sequential pass over `job_posting ⋈ match_evidence` plus one full `update match_evidence`. At the PRD scale (≤5,000 postings) this is sub-second; the save-path equivalent measured 223 ms. On Postgres 17, `ADD COLUMN ... NOT NULL DEFAULT <constant>` is metadata-only, so r1 also removed r0's separate `set not null` scan.

Failure: the 0011 transaction rolls back completely (tested: "a failure during the re-decision rolls back the whole migration"). `migrate` exits 1. The api and worker do not start, and the database stays at 0010. Rerun after fixing the cause. 0011 is idempotent (tested).

#### 4. Rollback procedure (r1)

A pure image retag is **not** a rollback. 0011 has no `down()`. The previous image's `migrate` refuses a database that has run a migration it does not ship (Kysely 0.29.6 `#ensureNoMissingMigrations`, `migrator.js:496-502`; observed in r1 step 2). Its api and worker then never start. The supported procedure is `architecture.r1.md` "Rollback (r1)". DevOps re-verified it on 2026-10-21 against the real previous build (see "r1 re-verification"). Run it with the owner role, with api and worker stopped:

```
docker compose stop api worker
docker compose exec postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 -c \
  "delete from kysely_migration where name = '0011-job-criteria';"
docker tag eve-api:pre-0011 eve-api:local    # or check out the previous commit and build
docker compose up -d --no-build              # old migrate prints "No pending migrations"
```

Run the delete only immediately before starting the previous image. If the current image's `migrate` runs while the marker is missing, it re-runs 0011, and 0011 fails on `create table job_criteria`. That failure is safe, because the transaction rolls back and api and worker stay down, but it is noisy.

What stays behind is ignored by the old code and safe for it:
- `job_criteria`;
- `job_posting.technologies` (nullable);
- `match_evidence.criteria_version` (default 0) and `criteria_technologies` (default `{}`).

The old code reads `evaluation_setting.match_threshold`, which 0011 never changed. While rolled back:
- criteria saved after the deploy are not applied;
- postings the old code evaluates get `criteria_version 0`;
- `technology_mismatch` postings stay skipped. The old web build shows no skip line for them, and the old daily summary omits them. Both effects are cosmetic.

Roll forward. Do **not** rerun 0011: its `create table job_criteria` would fail. Restore the marker, then start the new image:

```
docker compose stop api worker
docker compose exec postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 -c \
  "insert into kysely_migration (name, timestamp) values ('0011-job-criteria', now()::text);"
docker compose up -d --build          # migrate prints "No pending migrations"
```

Then save the current Job criteria once in Settings. The save re-decides and restamps every ranked or skipped posting, including those decided at version 0 during the rollback. Verified in r1: after the restore, the new image's migrate printed `No pending migrations` and `job_criteria` was intact.

If the deploy itself failed (0011 rolled back, `migrate` exit 1), no rollback step is needed. The marker was never written, so the previous image starts as is.

### Observability

#### Logs (stdout; read with `docker compose logs <service>`)

The Compose json-file driver is unchanged. No log rotation is configured (`docker-compose.yml` has no `logging:` block), so retention is whatever the Docker daemon default is, as before this epic.

| Source | Line | Use |
|---|---|---|
| `migrate` | `{"migration":"0011-job-criteria","storedThreshold":"0.700","minCoreMatchPercent":70,"changedPostings":0}` | This is "the migration log" (AC 7.1, 7.4). Seen on a real run. Check that `minCoreMatchPercent` equals `round(storedThreshold*100)` and that `changedPostings` is the expected count (0 for 0.700). |
| `migrate` | `Applied migrations: …, 0011-job-criteria` and exit 0 | The authoritative success signal. The JSON line prints **inside** the migration transaction, before the grants step. A line followed by a non-zero exit means nothing committed or the grants failed. Always check the exit code (`docker compose ps -a migrate`). |
| `api` | `job_criteria.saved` (info): `version`, `minCoreMatchPercent`, list sizes, `considered`, `changed`, `changedToRanked`, `changedToSkipped`, `durationMs` | Re-decision latency and blast radius per save. Entries are never logged. |
| `api` | `job_criteria.save_slow` (warn): same fields, emitted when `durationMs > 2000` (`job-criteria.service.ts:10,50`) | Early warning before the 5 s AC budget. The transaction has `statement_timeout 10s` and `lock_timeout 3s`. |
| `api` | `job_criteria.save_failed` (error, error class only) and the `ApiExceptionFilter` 500 line | Failed save: nothing changed (transactional). |
| `worker` / `api` | `posting.evaluated`: `criteriaVersion`, `technologies` (null or count), `droppedQuoteCount`, `technologyItemsDropped` (`posting-evaluator.ts:132-141`) | Extraction quality. Track the rate of `technologies: null`, which can mean the provider rejected or omitted the field (see the backend-spec risk on the tolerant schema). Track `technologyItemsDropped` for the recall and precision review (Open question 3). |

Useful filters:

```
docker compose logs migrate | grep '"migration":"0011-job-criteria"'
docker compose logs api | grep -E 'job_criteria\.(saved|save_slow|save_failed)'
docker compose logs worker api | grep '"event":"posting.evaluated"' | grep -c '"technologies":null'
```

#### AI cost per posting (PRD risk 1: the +15% bar)

The one cost change is that `POSTING_EXTRACTION_MAX_OUTPUT_TOKENS` rose from 2,500 to 4,000. This raises the **reservation** per evaluation by 1,500 × USD 0.50/MTok = USD 0.00075 at default prices. The settled cost follows actual usage (`aiActualMicros`). Near the monthly ceiling, the larger reservation can start a cost pause slightly earlier. The pause clears on its own when the reservation settles lower.

Measure with the existing `ai_call` table: purpose `job_posting_evaluation`, columns `input_tokens`, `output_tokens`, `started_at`, `status`. Run it read-only:

```sql
-- Mean tokens per succeeded posting evaluation: 30 days before the deploy vs since.
select case when started_at < :deployed_at then 'before' else 'after' end as period,
       count(*) as calls,
       round(avg(output_tokens)) as mean_output,
       round(avg(input_tokens))  as mean_input,
       round(100.0 * count(*) filter (where status = 'invalid_output') / nullif(count(*), 0), 1) as invalid_pct
from ai_call
where purpose = 'job_posting_evaluation'
  and started_at >= :deployed_at - interval '30 days'
group by 1;
```

Pass if `after.mean_output × out_price + after.mean_input × in_price` is ≤ 1.15 × the same for `before`. The before-merge gate (20 real postings, `architecture.md:288`; Gherkin @manual 4.1/4.2) is owned by QA/Architect. This query is the post-deploy check. Settled money per posting is also in `spend_entry` (`category = 'ai'`, `purpose = 'job_posting_evaluation'`, `actual_micros`).

#### Alerts

This single-Candidate local stack has no pager. Like the rest of the stack, "alerts" are checks the operator runs or a cron greps for. Set these thresholds:

| Signal | Threshold | Action |
|---|---|---|
| `migrate` exit code | ≠ 0 | Stack does not start. Read `docker compose logs migrate`; 0011 rolled back. |
| `job_criteria.save_slow` | Any occurrence | Investigate the posting count or lock contention with a running evaluation. |
| `job_criteria.saved.durationMs` | > 5,000 | Breaches the AC budget. Raise to backend-engineer. |
| AI cost per posting (query above) | > +15% vs the 30-day baseline | Raise to architect (PRD risk 1). Consider lowering the 40-item cap or the token budget. |
| `invalid_output` rate on `job_posting_evaluation` | Rises vs baseline | The tolerant `technologies` field may be rejected by real structured output. Use the architecture fallback `z.unknown().optional()`. |
| `posting.evaluated` with `technologies: null` on postings that have text | Persistently > 0 after deploy | The provider omitted the field. Same follow-up as above. |

Tools: Docker Compose logs, `psql`, and the existing `ai_call` / `spend_entry` tables. No new tool was added.

#### Crawl configuration (from `seo-plan.md`)

Confirmed, and no DevOps change is needed:

- `apps/web/index.html:10` ships `<meta name="robots" content="noindex, nofollow" />`, and every app route, including `/settings` and `/postings*`, is served from it.
- `apps/web/public/` contains only `favicon.svg`, so no `robots.txt` ships. `robots.txt` and the noindex `app.html` fallback stay EPIC-0003 deliverables.
- Do not add `Disallow: /settings` or `/postings`: a blocked crawler cannot read the noindex meta. The new `GET`/`PUT /v1/candidate-settings/job-criteria` endpoints sit under `/v1/`, which EPIC-0003's planned `robots.txt` covers. No sitemap entry is needed.

### Backup and disaster recovery

The process is unchanged; the volumes `job-assistant_postgres-data`, resumes and documents are pinned. 0011 rewrites stored decisions, so take a logical backup immediately before the deploy:

```
docker compose exec -T postgres pg_dump -U "$POSTGRES_USER" -Fc "$POSTGRES_DB" > backup-pre-0011-$(date +%F).dump
```

To restore, stop api and worker, then run `pg_restore --clean --if-exists -d "$POSTGRES_DB"` from the dump as the bootstrap user, then deploy the image matching the dump's migration level. Never run `docker compose down -v` (see the header of `docker-compose.yml`).

### TL;DR for downstream agents (r1)

EPIC-0004 changes no infrastructure: there are no new services, ports, volumes, environment variables, secrets, images or CI files. The api and contracts builds pass, re-run in r1. The full api integration suite passed in r0 (32 files, 813 tests, 23.8 s), and backend-spec.r1 reports 815 after the two rollback tests were added. The 0011 test file passes here (26 tests).

Migration 0011 runs in the existing `migrate` service as the owner role, before api and worker start. It is transactional and idempotent, and it logs one JSON line to stdout (`docker compose logs migrate`). Afterwards the runtime role gets DML grants on `job_criteria`.

For the security reviewer:
- The new surface is `GET`/`PUT /v1/candidate-settings/job-criteria`, behind the existing session and CSRF guard.
- Logs carry counts and durations only, never the Candidate's entries.
- The AI output reservation per posting rises from 2,500 to 4,000 tokens, which the existing spend ledger and ceiling cover.
- The pages stay noindex through `apps/web/index.html`.

Rollback (r1): `match_evidence.criteria_version` now defaults to 0, so the previous image's evaluator writes succeed. A pure image retag is still refused by Kysely. The supported rollback is one owner-role statement, `delete from kysely_migration where name = '0011-job-criteria'`, then the previous image. Roll forward re-inserts the marker, then the Candidate saves the criteria once. DevOps verified the procedure end to end against the compiled previous build and acknowledges it. The r0 rollback finding is resolved from DevOps' side.

### Blockers (r1)

None from DevOps.

- r0 `BLOCKER[backend-engineer]` (unsafe rollback): **resolved.** Old-code writes are fixed in code (`criteria_version default 0`). The old migrator is handled by the documented one-statement step, verified in r1 steps 2–6.
- Non-blocking, for the controller:
  - Architect sign-off on `architecture.r1.md` "Rollback (r1)" is still pending.
  - `backend-spec.r1.md:362` still says "image rollback is safe", which contradicts its own r1 section. Correct it at the next backend revision.
