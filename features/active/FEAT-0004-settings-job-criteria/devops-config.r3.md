# DevOps config: EPIC-0004 Settings job criteria (r3)

> **Revision r3, run 3 (unattended).** This file is a copy of `devops-config.r2.md` plus the "r3 re-verification" section below. `origin/main` (slice 8) is merged, and the job-criteria migration is renumbered **`0012-job-criteria`** (`backend-spec.r4.md` lines 77-110). Sections updated in r3:
> - "Database migration deploy (0012) (r3)";
> - "Rollback procedure (r3)", where the marker, the log line and the `pre-0012` tag label are renamed;
> - Observability log lines;
> - TL;DR and Blockers.
>
> The r0, r1 and r2 history sections below keep the names they were verified with (`0011-job-criteria`, previous image = HEAD `14e50c4`). Read them with the r3 mapping in this section. Where older text conflicts with r3, r3 wins.

## r3 re-verification

**Inputs:**
- `backend-spec.r4.md`: renumber notes; SEC-005, SEC-008 and the perf fix are in.
- Candidate: `epic-0004/job-criteria` at `ec05507`, including merge `8091a1a` of `origin/main`.
- `0012-job-criteria.ts`: sha256 prefix `e481022f634c`, matching backend-spec.r4. The SQL is unchanged from r2 except the log name.
- No source, infra or CI file was changed by DevOps. This file is the only commit.

**Previous image redefined.** It is now `origin/main` = `ec13181` (slice 8; `121802c` is an ancestor). Its migrations end at `0011-postings-paging-filter`. I re-read the facts the rollback depends on at `origin/main`:
- `skipReasonSchema` is still a closed six-value `z.enum` without `technology_mismatch` (`packages/contracts/src/discovery.ts:93-100`).
- The old web still `.parse`s the list, the detail and paste-link responses (`apps/web/src/entities/job-posting/api/job-posting-repository.ts:26,37,46`).
- The old API still casts `skip_reason` without validating it (`discovery.service.ts:266`).
- The old match rule is unchanged (`rules/match.ts:62-63`).
- The old daily summary still filters `in SKIP_LABEL` (`notification-sender.ts:136`).
- Slice 8's 0011 adds `title_folded` and indexes only. It adds no `skip_reason` constraint.

So SEC-007 and the r2 mitigation apply unchanged.

**Method.**
- Old build: `git archive origin/main` extracted to `$TMPDIR/kilo/old-main`, installed with `--frozen-lockfile --offline`, and built with the Dockerfile's `pnpm --filter @eve/contracts build && pnpm --filter @eve/api build`. Its `dist/db/migrations` ends at `0011-postings-paging-filter`.
- Scratch database: `postgres:17-alpine` container `ja-r3-scratch`, removed by an `EXIT` trap; 0 left afterwards.
- Every migrate step calls that image's compiled `migrateAndGrant`.
- Old reads use the old compiled `DiscoveryService.listPostings` (slice 8 paged query) and `posting(id)`, then the old contracts' `safeParse`.
- Old writes use the old compiled `DiscoveryRepository.recordEvaluation`, as the runtime role.
- Scripts: `$TMPDIR/kilo/r3-rollback.sh` and `$TMPDIR/kilo/rollback-r3.sql`. The SQL is the r2 SQL with the marker renamed.
- Seeds, under a saved 60% criteria with an old setting of 0.700: `ranked8` (8/10 ranked), `tm8` (8/10) and `tm6` (6/10) with `technology_mismatch`, and `weak5` (5/10 `weak_core_match`).

| Step | Result |
|---|---|
| `pnpm --filter @eve/contracts build`, `pnpm --filter @eve/api build` (working tree) | exit 0; `dist/db/migrations/index.js` imports `0012-job-criteria.js` |
| 1. New image migrate 0001→0012 | `{"migration":"0012-job-criteria","storedThreshold":"0.700","minCoreMatchPercent":70,"changedPostings":0}`; applied the 12 migrations in order, `0011-postings-paging-filter` then `0012-job-criteria`; exit 0. `criteria_version integer not null default 0`, `CHECK (criteria_version >= 0)`. |
| 2. Old main migrate, no rollback step | `corrupted migrations: previously executed migration 0012-job-criteria is missing`; exit 1 (expected) |
| 3. Marker delete only (r1-style), then old main | Migrate passes, but the old web parse **THROWS** on skipped and all (`postings.1.skipReason invalid_value; postings.2.skipReason invalid_value`) and on the `tm8` detail. The old API returns 200. SEC-007 is reproduced on slice 8. |
| 4. r3 rollback SQL (re-decide plus guard plus `delete … '0012-job-criteria'`) | `UPDATE 2`, `DELETE 1`, `COMMIT`. `tm8` became `ranked`/`strong`; `tm6` became `skipped`/`weak_core_match`/`coverage_below_threshold`. `ranked8` and `weak5` were untouched. |
| 5. Old main migrate after step 4 | `No pending migrations`; exit 0. The old web parse succeeds on ranked, skipped, all and the `tm8` detail. |
| 6. Old main `recordEvaluation`, insert then upsert, as `rt` | OK; row `criteria_version 0`, `criteria_technologies {}` |
| 7. Fail-closed: a leftover `technology_mismatch` row with `total_count 0` | `ERROR: technology_mismatch rows remain; rollback aborted`; the marker stayed (count 1) |
| 8. Roll forward: marker present, then new image migrate | `No pending migrations`; exit 0; 12 executed; `job_criteria` intact (70, version 1) |
| `vitest run --project integration test/job-criteria-migration.int-spec.ts` | 28 passed |

**Verdict: the r2 procedure holds with the renumber.** The rollback is unchanged except for the marker name `'0012-job-criteria'` and the meaning of "previous image", which is now slice 8 main. The runbook below has been updated.

**Notes for r3:**
- **Pre-merge development databases** (from backend-spec.r4:108). A database that ran this branch before the merge holds the marker `0011-job-criteria` and has no `0011-postings-paging-filter`. Both the new image and main refuse it. Nothing has launched, so recreate such a database. Only a throwaway dev database qualifies: `docker compose down -v` deletes the pinned volumes that hold the **live** database and files (see the `docker-compose.yml` header). Back up first, or use a separate Compose project. Do not run this against the Candidate's real data.
- **Stale build output.** An incremental `tsc` leaves `apps/api/dist/db/migrations/0011-job-criteria.js` in a local `dist/` that was built before the rename. It is inert, because `index.js` registers only `0012-job-criteria`. The Docker image builds from a clean stage and does not contain it.
- **Rollback tag label.** The runbook now says `eve-api:pre-0012`. It means "the slice 8 main image", and any tag name works if it is used consistently.


> **Revision r2, repair wave 3 (SEC-007).** This file is a copy of `devops-config.r1.md` plus the "r2 correction (SEC-007)" section below. The r2 rollback procedure replaces "Rollback procedure (r1)". The two r1 sentences that called the old web's `technology_mismatch` handling "cosmetic" were wrong and are struck through. Where r1 text conflicts with r2, r2 wins.

## r2 correction (SEC-007)

**Finding (accepted).** `devops-config.r1.md` said the previous web build's handling of `technology_mismatch` postings was cosmetic. It is not: after a rollback, any Postings list that contains such a posting fails to load.

**Verified by reading HEAD code:**

- **Old web: fails closed.**
  - `skipReasonSchema` is a closed `z.enum` of six values without `technology_mismatch` (HEAD `packages/contracts/src/discovery.ts:93-100`).
  - `jobPostingSummarySchema` uses it with `.strict()` (lines 124-155). `jobPostingDetailSchema` extends it (line 200), and so does `pasteJobLinkResponseSchema.posting` (line 229).
  - `fetchJobPostings` calls `jobPostingsResponseSchema.parse` (HEAD `apps/web/src/entities/job-posting/api/job-posting-repository.ts:16`), and `fetchJobPosting` calls `jobPostingDetailSchema.parse` (line 22). Both throw a ZodError.
  - Result: the Skipped and All tabs fail to load whenever they contain one such posting. The detail page of that posting fails too, and so would a pasted link that resolves to it. The Ranked tab is unaffected, because ranked rows have `skipReason: null`.
- **Old API: does not validate, so it returns 200 with the unknown value.**
  - `JobPostingsController` returns the service result directly (HEAD `discovery.controller.ts:58-68`). There is no response schema, serializer compiler or interceptor in `apps/api/src`.
  - `DiscoveryService.summaries` only casts: `skipReason: row.skip_reason as JobPostingSummary["skipReason"]` (HEAD `discovery.service.ts:231`). `job_posting.skip_reason` is plain `text` with no check constraint (0004).
  - The API itself does not fail. It passes the value through, and the old web rejects it.
- **Other old readers are safe.**
  - The daily summary filters with `row.skip_reason in SKIP_LABEL`, so `technology_mismatch` rows are silently omitted (HEAD `notification-sender.ts:136`).
  - Application, sample and submission gates read `status = 'ranked'` only (`documents.service.ts:80`, `sample.repository.ts:73`, `submission.service.ts:160`). A skipped row is never acted on.

**Reproduced end to end** (script `$TMPDIR/kilo/r2-rollback.sh`; scratch `postgres:17-alpine` `ja-r2-scratch`, removed by an `EXIT` trap, 0 left):
- The old build was rebuilt from `git archive HEAD`. The run calls the **old compiled** `DiscoveryService.listPostings` as the runtime role, then the **old** `jobPostingsResponseSchema.safeParse` on the JSON.
- Seeds: `ranked8` (8/10 ranked), `tm8` and `tm6` (8/10 and 6/10, `technology_mismatch`, saved under a 60% criteria version), and `weak5`. The old setting is 0.700.

| State | Old API | Old web parse |
|---|---|---|
| r1 step only (marker deleted) | 200 on all tabs; skipped/all contain `technology_mismatch` | ranked OK; **skipped and all THROW** (`postings.1.skipReason invalid_value; postings.2.skipReason invalid_value`) |
| After the r2 SQL below | 200; skipped/all contain only `weak_core_match` | **OK on all three tabs** |

**Mitigation chosen: re-decide, not blind-rank.** Security suggested `set status='ranked'` because step 4 already passed. That holds only under the **current** criteria percent. The old code ranks with `evaluation_setting.match_threshold`, which 0011 never changed. If the Candidate lowered the percent, for example to 60, a 6/10 `technology_mismatch` posting would appear in the old Ranked tab even though the old rule calls it weak. The r2 step therefore re-decides each `technology_mismatch` row with the old rule (HEAD `rules/match.ts:58-64`: `covered*10000 >= round(match_threshold*10000)*total`). It runs in the same transaction as the marker delete and fails closed. The scratch run showed the difference: `tm8` became `ranked`, and `tm6` became `weak_core_match` rather than ranked.

**Consequences of the r2 step (state them to the Candidate before rolling back):**
- Postings that the technology criterion skipped come back into the old Ranked tab when they meet the old threshold. Otherwise they become `weak_core_match`. The technology criterion does not exist in the old code, so this matches what the old code would decide.
- These postings are now `ranked`. The old code can prepare samples from them (`sample.repository.ts:73`, `verdict = 'strong'`, `status = 'ranked'`), and the Candidate can create Applications for them. If automatic submission is on, consider turning it off for the rollback window.
- It is lossy for roll-forward: the rows no longer say `technology_mismatch`. The first criteria save after rolling forward re-decides every ranked or skipped posting with the current criteria and technology list (`redecide.ts:27`), which restores the skip. The runbook already requires that save. Postings with `job_posting.technologies` null remain not checked, as before.
- Postings re-decided by the r2 step keep their `match_evidence.criteria_version` stamp. The save restamps them.
- It does not touch `excluded`, `checking`, `waiting_to_be_checked` or `evaluation_failed` rows, and it does not touch Applications.

**Fail-closed guard (verified).** If any `technology_mismatch` row is left, the step raises `technology_mismatch rows remain; rollback aborted`. This happens, for example, for a row whose evidence has `total_count = 0`, which the new code cannot produce. The transaction rolls back, including the marker delete. The scratch run confirmed this: the marker count stayed at 1. Investigate before retrying. Do not start the old image while the marker is present.

**Roll forward after the r2 step:** unchanged from r1. Re-insert the marker, start the new image (`No pending migrations`, verified), then save the criteria once.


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
- ~~The old web build shows no skip line for `technology_mismatch` postings while rolled back, and the old daily summary omits them. Both effects are cosmetic, as in r0.~~ **Wrong; corrected in r2 (SEC-007):** the old web's list and detail parses throw on that value.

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

#### 3. Database migration deploy (0012) (r3)

Order, enforced by Compose:

1. `provision-roles` (idempotent).
2. `migrate` runs `migrateAndGrant` as the owner role (`apps/api/src/db/migrate-and-grant.ts`):
   1. Kysely runs pending migrations. 0012 runs in one transaction, because Postgres supports transactional DDL. In that transaction it:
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
- Take the backup described under "Backup and disaster recovery". 0012 rewrites `job_posting.status` for any posting whose stored threshold rounds differently (AC 7.4). For a stored 0.700 it changes nothing (r1 run: `changedPostings: 0`).
- Keep the previous image available locally (e.g. `docker tag eve-api:local eve-api:pre-0012` before `docker compose build`). The rollback below needs it, and the Compose file builds a single `eve-api:local` tag.

Duration: one sequential pass over `job_posting ⋈ match_evidence` plus one full `update match_evidence`. At the PRD scale (≤5,000 postings) this is sub-second; the save-path equivalent measured 223 ms. On Postgres 17, `ADD COLUMN ... NOT NULL DEFAULT <constant>` is metadata-only, so r1 also removed r0's separate `set not null` scan.

Failure: the 0012 transaction rolls back completely (tested: "a failure during the re-decision rolls back the whole migration"). `migrate` exits 1. The api and worker do not start, and the database stays at 0011 (`0011-postings-paging-filter`, slice 8). Rerun after fixing the cause. 0012 is idempotent (tested).

#### 4. Rollback procedure (r3)

A pure image retag is **not** a rollback. 0012 has no `down()`, and the previous image's `migrate` refuses a database that has run a migration it does not ship. Also, the previous web cannot parse `technology_mismatch` (SEC-007), so those rows must be re-decided first. Both steps are in one SQL transaction. Run it as the owner role, with api and worker stopped, immediately before starting the previous image:

```
docker compose stop api worker
docker compose exec -T postgres pg_dump -U "$POSTGRES_USER" -Fc "$POSTGRES_DB" > backup-pre-rollback-$(date +%F).dump
docker compose exec -T postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 <<'SQL'
begin;
-- 1. Re-decide technology_mismatch postings with the previous image's rule and threshold.
with old as (
  select round(match_threshold * 10000)::bigint as bp from evaluation_setting limit 1
), decided as (
  select p.id, (m.covered_count::bigint * 10000 >= coalesce((select bp from old), 7000) * m.total_count) as strong
  from job_posting p join match_evidence m on m.job_posting_id = p.id
  where p.status = 'skipped' and p.skip_reason = 'technology_mismatch' and m.total_count > 0
), evidence as (
  update match_evidence m
  set verdict = case when d.strong then 'strong' else 'weak' end,
      weak_reason = case when d.strong then null else 'coverage_below_threshold' end
  from decided d where m.job_posting_id = d.id
  returning m.job_posting_id
)
update job_posting p
set status = case when d.strong then 'ranked' else 'skipped' end,
    skip_reason = case when d.strong then null else 'weak_core_match' end,
    skip_detail = null
from decided d where p.id = d.id;
-- 2. Fail closed if any value the previous web cannot parse remains.
do $$ begin
  if exists (select 1 from job_posting where skip_reason = 'technology_mismatch') then
    raise exception 'technology_mismatch rows remain; rollback aborted';
  end if;
end $$;
-- 3. Let the previous image's migrator run.
delete from kysely_migration where name = '0012-job-criteria';
commit;
SQL
docker tag eve-api:pre-0012 eve-api:local    # or check out the previous commit and build
docker compose up -d --no-build              # old migrate prints "No pending migrations"
```

Verified in r2: the old API returned 200 on all tabs, the old web parse succeeded on ranked, skipped and all, and the old migrate printed `No pending migrations`. The consequences are listed under "r2 correction (SEC-007)". Postings that the technology criterion skipped return to the old Ranked tab when they meet the old threshold, which also makes them eligible for samples and Applications.

What stays behind is ignored by the old code and safe for it:
- `job_criteria`;
- `job_posting.technologies` (nullable);
- `match_evidence.criteria_version` (default 0) and `criteria_technologies` (default `{}`).

While rolled back:
- the old code applies `evaluation_setting.match_threshold`, which 0012 never changed, not saved criteria;
- postings it evaluates get `criteria_version 0`;
- no technology criterion applies.

If the current image's `migrate` runs while the marker is missing, it re-runs 0012, and 0012 fails on `create table job_criteria`. That failure is safe (rolled back, api and worker stay down) but noisy. To abandon the rollback before starting the previous image, re-insert the marker; the re-decided rows are fixed by the next save.

Roll forward. Do **not** rerun 0012. Restore the marker, start the new image, then save the criteria once:

```
docker compose stop api worker
docker compose exec postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 -c \
  "insert into kysely_migration (name, timestamp) values ('0012-job-criteria', now()::text);"
docker compose up -d --build          # migrate prints "No pending migrations"
```

Then save the current Job criteria once in Settings. The save re-decides and restamps every ranked or skipped posting with the current percent and technology list. This restores the `technology_mismatch` skips that the rollback step converted, and it restamps postings decided at version 0.

If the deploy itself failed (0012 rolled back, `migrate` exit 1), no rollback step is needed. The marker was never written and no `technology_mismatch` row exists, so the previous image starts as is.

### Observability

#### Logs (stdout; read with `docker compose logs <service>`)

The Compose json-file driver is unchanged. No log rotation is configured (`docker-compose.yml` has no `logging:` block), so retention is whatever the Docker daemon default is, as before this epic.

| Source | Line | Use |
|---|---|---|
| `migrate` | `{"migration":"0012-job-criteria","storedThreshold":"0.700","minCoreMatchPercent":70,"changedPostings":0}` | This is "the migration log" (AC 7.1, 7.4). Seen on a real run. Check that `minCoreMatchPercent` equals `round(storedThreshold*100)` and that `changedPostings` is the expected count (0 for 0.700). |
| `migrate` | `Applied migrations: …, 0012-job-criteria` and exit 0 | The authoritative success signal. The JSON line prints **inside** the migration transaction, before the grants step. A line followed by a non-zero exit means nothing committed or the grants failed. Always check the exit code (`docker compose ps -a migrate`). |
| `api` | `job_criteria.saved` (info): `version`, `minCoreMatchPercent`, list sizes, `considered`, `changed`, `changedToRanked`, `changedToSkipped`, `durationMs` | Re-decision latency and blast radius per save. Entries are never logged. |
| `api` | `job_criteria.save_slow` (warn): same fields, emitted when `durationMs > 2000` (`job-criteria.service.ts:10,50`) | Early warning before the 5 s AC budget. The transaction has `statement_timeout 10s` and `lock_timeout 3s`. |
| `api` | `job_criteria.save_failed` (error, error class only) and the `ApiExceptionFilter` 500 line | Failed save: nothing changed (transactional). |
| `worker` / `api` | `posting.evaluated`: `criteriaVersion`, `technologies` (null or count), `droppedQuoteCount`, `technologyItemsDropped` (`posting-evaluator.ts:132-141`) | Extraction quality. Track the rate of `technologies: null`, which can mean the provider rejected or omitted the field (see the backend-spec risk on the tolerant schema). Track `technologyItemsDropped` for the recall and precision review (Open question 3). |

Useful filters:

```
docker compose logs migrate | grep '"migration":"0012-job-criteria"'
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
| `migrate` exit code | ≠ 0 | Stack does not start. Read `docker compose logs migrate`; 0012 rolled back. |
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

### TL;DR for downstream agents (r3)

EPIC-0004 changes no infrastructure: there are no new services, ports, volumes, environment variables, secrets, images or CI files.

Migration:
- The job-criteria migration is now **`0012-job-criteria`**. It runs after slice 8's `0011-postings-paging-filter`, in the existing `migrate` service as the owner role, before api and worker start.
- It is transactional and idempotent, and it logs `{"migration":"0012-job-criteria",…}` to stdout.

For the security reviewer:
- The new surface is `GET`/`PUT /v1/candidate-settings/job-criteria`, behind the existing session and CSRF guard.
- Logs carry counts only.
- The AI output reservation per posting is 4,000 tokens, covered by the existing ledger.
- The pages stay noindex.

Rollback (r3): the previous image is slice 8 main (`ec13181`). It still has the closed `skipReasonSchema` and the unvalidated API cast, so the SEC-007 step stays. The rollback is one owner-role transaction:
1. Re-decide `technology_mismatch` rows with the old rule and `evaluation_setting.match_threshold`.
2. Abort if any such row remains.
3. `delete from kysely_migration where name = '0012-job-criteria'`.
4. Start the previous image.

Roll forward re-inserts the `'0012-job-criteria'` marker, then one criteria save restores the technology skips.

Re-verified in r3 on a scratch Postgres against a build of `git archive origin/main`:
- new migrate 0001→0012 passes;
- old migrate is refused before the step and passes after it;
- old web parses all tabs and the detail after the step;
- old writes succeed;
- the fail-closed guard aborts on a leftover row;
- roll forward passes.

### Blockers (r3)

None from DevOps.

- SEC-007 stays resolved in the runbook; re-verified on slice 8 main.
- Carried, non-blocking:
  - Architect sign-off on the rollback section in `architecture.r1.md`, which names `0011-job-criteria` and lacks the SEC-007 step. This file is authoritative for the runbook.
  - `backend-spec.r1.md:362` ("image rollback is safe") is superseded.
  - Security has still to confirm re-decide over blind-rank (r2).
