# DevOps config: EPIC-0004 Settings job criteria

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

#### 3. Database migration deploy (0011)

Order, enforced by Compose:

1. `provision-roles` (idempotent).
2. `migrate` runs `migrateAndGrant` as the owner role (`apps/api/src/db/migrate-and-grant.ts`):
   1. Kysely runs pending migrations. 0011 runs in one transaction, because Postgres supports transactional DDL. In that transaction it creates and seeds `job_criteria`, adds `job_posting.technologies` and the `match_evidence` stamp columns, and re-decides step 4 from stored counts with no AI call. It then stamps `criteria_version = 1` and the threshold, comments the superseded `evaluation_setting.match_threshold`, and prints the JSON line.
   2. The pg-boss schema install.
   3. DML grants to the runtime role on every table, which picks up `job_criteria`. The runtime role needs `UPDATE` for the evaluator's `FOR SHARE` read and for the save. Integration tests run the app as the runtime role, and they pass.
3. `api` and `worker` start on code that no longer types `match_threshold`.

Before the deploy, take the backup described under "Backup and disaster recovery". 0011 rewrites `job_posting.status` for any posting whose stored threshold rounds differently (AC 7.4). For a stored 0.700 it changes nothing.

Duration: one sequential pass over `job_posting ⋈ match_evidence` plus one full `update match_evidence`. At the PRD scale (≤5,000 postings) this is sub-second; the save-path equivalent measured 223 ms. `ALTER TABLE ... ADD COLUMN` with a constant default is metadata-only on Postgres 17. The `set not null` scan runs while api and worker are stopped, because they wait for `migrate`.

Failure: the 0011 transaction rolls back completely (tested: "a failure during the re-decision rolls back the whole migration"). `migrate` exits 1. The api and worker do not start, and the database stays at 0010. Rerun after fixing the cause. 0011 is idempotent (tested).

#### 4. Rollback procedure

0011 has no `down()`, and only 0001 does. The architecture's rollback plan is "redeploy the previous image; `match_threshold` is kept, so old code still reads it" (`architecture.md:55`). I tested that plan, and **it does not work as written**:

- **The old `migrate` service fails, so old api and worker never start.** Kysely 0.29.6 `#ensureNoMissingMigrations` throws `corrupted migrations: previously executed migration 0011-job-criteria is missing` when the database has run a migration the image does not ship (`node_modules/.pnpm/kysely@0.29.6/.../migrator.js:496-502`). `migrate` exits 1, and `api` and `worker` wait on `service_completed_successfully`.
- **Old evaluator writes fail.** Even if the migrate step is bypassed, `match_evidence.criteria_version` is `integer not null` with no default. The previous image's `recordEvaluation` upserts `match_evidence` without that column (HEAD `discovery.repository.ts:227-241`). I reproduced this on `postgres:17-alpine` with the same DDL: both the insert and the `on conflict do update` path fail with `null value in column "criteria_version" ... violates not-null constraint`. Every evaluation after a rollback would then end as `evaluation_failed`.

Keeping the `match_threshold` column does keep old code from reading `undefined`. The schema 0011 adds still blocks the previous image. This is raised as a blocker below.

Until the blocker is resolved, use this procedure, which I verified end to end on a scratch database. Run it with the owner role, with api and worker stopped:

```
docker compose stop api worker
# Make the database look like "0010 plus harmless extra columns" to the old image.
docker compose exec postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 -c "
  begin;
  alter table match_evidence alter column criteria_version drop not null;
  delete from kysely_migration where name = '0011-job-criteria';
  commit;"
# Check out / retag the previous image, then:
docker compose up -d
```

What it leaves behind, all ignored by the old code: `job_criteria`, `job_posting.technologies`, and both stamp columns. The old code reads `evaluation_setting.match_threshold`, which 0011 never changed. Criteria the Candidate saved after the deploy are therefore not applied while rolled back. Postings with `skip_reason = 'technology_mismatch'` stay skipped. The old web build shows no skip line for them (unknown reason), and the old daily summary omits them (old `SKIP_LABEL` has no entry). Both effects are cosmetic.

Roll forward after a rollback. Do **not** rerun 0011: its `create table job_criteria` would fail on the existing table. Restore the marker instead:

```
docker compose exec postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 -c "
  begin;
  update match_evidence m set criteria_version = c.version from job_criteria c where m.criteria_version is null;
  alter table match_evidence alter column criteria_version set not null;
  insert into kysely_migration (name, timestamp) values ('0011-job-criteria', now()::text);
  commit;"
docker compose up -d --build          # migrate prints "No pending migrations"
```

Verified: after these steps, the new image's `migrate.cli.js` printed `No pending migrations`. Postings evaluated by the old image while rolled back carry `threshold` from the old setting and get the current `criteria_version`. The next criteria save re-decides and restamps them. Save the current criteria once after rolling forward.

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

### TL;DR for downstream agents

EPIC-0004 changes no infrastructure: there are no new services, ports, volumes, environment variables, secrets, images or CI files. The api build, contracts build and typecheck pass, and the full api integration suite passes (32 files, 813 tests, 23.8 s; the new files take 6.9 s on the existing single Testcontainers Postgres). Migration 0011 runs in the existing `migrate` service as the owner role, before api and worker start. It is transactional and idempotent, and it logs one JSON line to stdout (`docker compose logs migrate`). Afterwards the runtime role gets DML grants on the new `job_criteria` table. For the security reviewer: the new surface is `GET`/`PUT /v1/candidate-settings/job-criteria` behind the existing session and CSRF guard. Logs carry counts and durations only, never the Candidate's entries. The AI output reservation per posting rises from 2,500 to 4,000 tokens, which the existing spend ledger and ceiling cover. The pages stay noindex through `apps/web/index.html`. Rollback to the previous image is **not** safe as designed: the old `migrate` fails on the unknown 0011, and the old evaluator cannot insert `match_evidence` without `criteria_version`. A verified manual procedure is documented above, and the fix is a blocker to backend-engineer.

### Blockers

- **BLOCKER[backend-engineer]: rollback to the previous image is unsafe, contradicting `architecture.md:55` ("keeping the column keeps a rollback to the previous image safe").**
  - (1) `match_evidence.criteria_version` is `integer not null` with no default. The previous image's `recordEvaluation` (HEAD `discovery.repository.ts:227-241`) omits it, so every evaluation after a rollback fails with a not-null violation. I reproduced this on `postgres:17-alpine`.
  - (2) The previous image's `migrate` service exits 1 with `corrupted migrations: previously executed migration 0011-job-criteria is missing` (kysely 0.29.6 `migrator.js:496-502`). api and worker then never start.
  - Suggested fix for (1), within 0011 and before release: give `criteria_version` a default (e.g. `default 1`, or keep it nullable and have readers treat null as "stale").
  - (2) needs either the manual `kysely_migration` step documented above or an explicit decision. One option: the architect accepts "roll back = run the documented SQL, then the old image", and updates `architecture.md`. Another option is `allowUnorderedMigrations`, which does not help with a missing migration.
  - Until resolved, the manual procedure under "Rollback procedure" is the only verified path.
