# EPIC-0009 DevOps handoff

Author: DevOps. Basis: the worktree at `origin/main` `3d36603b`, plus the contract additions already in `packages/contracts/src/documents.ts` and `blocked-claim.spec.ts`. Nothing was built, run or deployed. `origin/main` is now `77ddea5b`; its highest migration is still `0038-lead-pipeline`, so 0039 is still free (checked with `git ls-tree`).

## Verdict

**The only operational change is the migration `0039-blocked-claim-cause`.** There is no new service, secret, endpoint, env var, volume, compose entry, CI job or health check. `docker-compose.yml`, `.github/workflows/ci.yml`, the Dockerfile and `scripts/ci/api-image-smoke.sh` stay as they are. This brief changes none of them.

## What changes in the repo (for the orchestrator's pipeline-adjacent files)

All of these are product-code edits from the architecture (D3). They are listed here because each is a deploy gate: one missed edit makes boot or CI fail.

| File | Edit | What fails if missed |
|---|---|---|
| `apps/api/src/db/migrations/0039-blocked-claim-cause.ts` | New. Frozen, pure SQL. Ends with `recordSchemaMarker(db, "0039-blocked-claim-cause")`, as 0025 and 0038 do. | The new api refuses to boot. |
| `apps/api/src/db/migrations/schema-markers.ts` | Append `"0039-blocked-claim-cause"` to `SCHEMA_MARKERS`. | `recordSchemaMarker` throws `Unknown schema marker` and `migrate` fails. |
| `apps/api/src/db/migrations/index.ts` | Import it and add it to `migrationsFor`. | The migration never runs. |
| `apps/api/src/db/migrations/qa-migration-numbers.spec.ts` | Change `0001 to 0038` and `.toBe("0038-lead-pipeline")` to 0039 / `"0039-blocked-claim-cause"`. | The migration-number guard fails in the `checks` job. |
| `ApplicationTable` (Kysely types) | Three new columns. | Typecheck fails. |

If another migration takes 0039 before this one merges, renumber all five places together (file name, marker string, `SCHEMA_MARKERS`, `migrationsFor` key, the spec). Re-check before merge with `git fetch origin && git ls-tree --name-only origin/main apps/api/src/db/migrations/`.

## Deploy order: confirmed, with two corrections to how it is worded

Architecture order: web, then `migrate` (0039), then api and worker. I confirm it. I would add the following.

1. **What really binds the order.** One rule: the new web must be live before the new api starts answering. The reason is that the six embedding schemas are `.strict()`, so an old web fails to parse a response that carries `blockedClaimCause`. The migration alone is safe at any point. The old api never reads the new columns, and no new constraint can reject an old-image write (see "Old image on the new schema" below). So web and migrate may swap, but the api and worker restart must come last.
2. **Where the web is published is not in the repo, and I cannot fill that in.** The api image (`apps/api/Dockerfile`) copies only `apps/api/dist`, with no web bundle. `docker-compose.yml` has no web service. ADR 0004 says the api serves the dashboard's static files, but the Dockerfile does not do that. I found no Vercel, Netlify, Cloudflare, Caddy or similar config in the repo. **So step 1 is a step outside this repo, and I will not invent a command for it.** The carried-over `QUESTION[devops]` stays open and goes to the owner: where is the bundle published, and how does the owner confirm it is live (for example, the new `index-*.js` hash is served) before step 3?

### Steps

Run from the repository folder on the server, as `docs/ops/deploy.md` says. Do not continue after a failed step.

1. **Publish the web bundle** (outside the repo; see above). Build command from the repo: `pnpm turbo run build --filter=@eve/web` (the `build` script ends with `check-public-output.mjs`).
2. **Optional but cheap: stop the worker.** `docker compose stop worker`. Reason: the migration takes a short exclusive lock on `application` (below). `deploy.md` stops the worker before its data-moving deploys for the same reason. Skip it if you accept a wait of a few seconds.
3. **Backup.** `scripts/backup/backup.sh --on-demand && echo BACKUP_OK`. The change is additive, so this is not required to roll back, but `deploy.md` makes an on-demand backup the rule before any migration that touches live data. Use judgement; the database holds the owner's own data and the command is one line.
4. **Build and migrate.** `docker compose build && docker compose up migrate`. `migrate` must exit 0 and print `Applied migrations: 0039-blocked-claim-cause`. A rerun prints `No pending migrations`. `migrate` depends on `provision-roles`, which compose runs first. `build` does not restart running containers, so a still-running old api and worker keep serving on the old image during the migration.
5. **Start the api and worker on the new image.** `docker compose up -d api worker`. Compose starts them only after `migrate` has completed. Both must reach `healthy` in `docker compose ps`. The api health check is `GET /v1/health` (already in compose); the worker's is `dist/worker/worker-healthcheck.cli.js`. Neither needs a change.
6. **Tell the owner:** "reload open Eve tabs". A tab on the old bundle breaks only on an Application the new api blocks after the deploy, because null keys are omitted.

## What to watch after the migration

- **Lock time.** The three `add column` statements (nullable, no default) are metadata-only. The five `add constraint ... check` statements, if not written `not valid`, take `ACCESS EXCLUSIVE` on `application` and scan the table once. `application` is small (one owner, a handful of Candidates), so expect well under a second. All existing rows pass (new columns are null; `terms_pair` and `terms_kind` both evaluate true for null/null). The one real risk is a **wait**: DDL queues behind any open transaction on `application`, and new queries queue behind the DDL. Stopping the worker (step 2) removes the main source. `migrate` runs all pending migrations in one transaction (`migrator.ts`, per `deploy.md`), so with only 0039 pending nothing else holds the lock. If `migrate` seems stuck, run `docker compose logs migrate` and look for the blocking session in `pg_stat_activity`; do not kill `migrate` mid-way (the transaction rolls back cleanly if you do).
- **FORCE RLS.** DDL runs as the owner role (`MIGRATION_DATABASE_URL`) and is not filtered by row policies. The migration must be DDL only (the architecture says so). No new grants are needed; `migrate` re-applies the runtime role's table grants on every run, and column-level additions are covered by the existing table-level grants.
- **The new checks.** Constraints: `application_blocked_claim_cause_check`, `application_blocked_claim_more_terms_check`, `application_blocked_claim_terms_pair`, `application_blocked_claim_terms_kind`, `application_blocked_claim_cause_blocked`, `application_blocked_claim_terms_bound`. After the deploy, watch the api logs (`docker compose logs api`) for SQLSTATE `23514` naming any of them. A `23514` there means a write path was missed (a writer sets a cause without `blocked_document`, or sets terms for a no-terms cause). It rolls back that one transaction and does not take the api down. `application_blocked_pair` (the 0005 constraint) raising `23514` on Generate again is the **old** defect (OD-2); after this release it must no longer appear.
- **The schema marker.** The api and worker refuse to boot unless every name in `SCHEMA_MARKERS` is in `migration_marker`. If either container exits with `SchemaVersionMismatchError ... missing 0039-blocked-claim-cause`, step 4 did not finish. Do not work around it; rerun `docker compose up migrate`. Checks, in the shape `deploy.md` uses (adapted, not copied; I have not run these):
  - `docker compose exec postgres psql -U "$DB_OWNER_ROLE" -d "$POSTGRES_DB" -tAc "select name from kysely_migration order by name desc limit 1"` prints `0039-blocked-claim-cause`.
  - `docker compose exec postgres psql -U "$DB_OWNER_ROLE" -d "$POSTGRES_DB" -tAc "select name from migration_marker where name = '0039-blocked-claim-cause'"` prints that name.
- **The migration-number guard.** `qa-migration-numbers.spec.ts` (in the `checks` job via `pnpm --filter @eve/api test:unit`) hard-codes the last migration. It is the first thing to fail if the file is named wrong, misnumbered or missing from `migrationsFor`. It is not a deploy step; it protects the merge.

## Old image on the new schema (why rollback and a half-finished deploy are safe)

I read `database.module.ts`: `missing = SCHEMA_MARKERS.filter(name => !present.has(name))`. The check only asks whether every marker **this build** lists is present, so an older image boots on a database with extra markers. A **newer** image on an older schema refuses to boot. Both directions are safe: the second is why a skipped `migrate` can never start a new api.

While the old api and worker run on the 0039 schema (between steps 4 and 5, or after a rollback), no write fails because of the new constraints: the old `markBlocked` writes `blocked_claim` only, leaving the three new columns null, which satisfies every new check. The old `deleteDetailsLocked` nulls `blocked_claim` and leaves `blocked_document` alone, so `cause_blocked` still holds. The old `startGenerating` fails on a blocked row exactly as before, from `application_blocked_pair`; the new constraints add nothing to that.

## Rollback

There is no `down` in production (Kysely `down` is development only; `deploy.md`: "The migrations have no down step"). **Roll back the images, not the schema.** Leave 0039 and its columns in place; they are inert to an older image.

1. Roll the **api and worker** back to the **epic's previous good image** (the last build of this branch or a later release that already included 0039-aware code). `docker compose stop api worker`, check out that commit, `docker compose build && docker compose up -d api worker`. The old image ignores the extra marker and columns.
2. Then roll the **web** back to the previous bundle (outside the repo, as in deploy step 1). Roll back the api first so nothing that sends the new keys is live while an older web is.
3. Do **not** run a `down`, and do not drop the columns. Dropping them while any image that knows them is live breaks that image. If a fix is needed, ship a fix release.
3a. **Rollback cleanup (OD-7, closes TM-0009-16): clear the three columns on rows whose details were deleted.** A pre-epic image does not know the new columns, so its `deleteDetailsLocked` nulls `blocked_claim` but leaves the cause and terms behind. Rows deleted by the epic's api before the rollback already have them cleared; rows with `details_deleted_at` set that still carry a cause or terms must be cleaned or the deleted Application keeps text from its paragraph.
   - **Target:** every row with `details_deleted_at is not null`, not only blocked rows.
   - **When:** during a rollback to a pre-epic image, in step 1 after `docker compose stop api worker` and before the old image is started (nothing writes `application` meanwhile). Repeat it after any details deletion made while the old image runs, and before any later roll-forward: every deletion on a pre-epic image leaves new residue for as long as that image is live. It is a runbook step, not a migration, and needs no new schema.
   - **Why once per Candidate:** `docs/ops/deploy.md` "Running SQL by hand against Candidate tables (after 0022)" says every Candidate table has forced row security, a transaction binds to exactly one Candidate (a second binding fails with `Refused: this transaction is bound to another Candidate`), and an unbound or wrongly bound statement sees 0 rows and raises no error. So a single `update` cleans only the bound Candidate's rows and still reports success. The bootstrap superuser sees every row but must never write Candidate rows. Run the statement once for each Candidate, each in its own bound transaction.
   - **SQL, per Candidate** (the same three columns as the hotfix clearing statement below). List the IDs with `select id from candidate` (that table has no row security). For each ID, open a new transaction as the owner role (`deploy.md` recommends the runtime role, `DATABASE_URL`, for hand-run statements; the owner role is the alternative and works):
     ```sql
     begin;
     select set_config('eve.candidate_id', '<candidate_id>', true);
     select public.bind_candidate('<candidate_id>');
     update application set blocked_claim_cause = null, blocked_claim_terms = null, blocked_claim_more_terms = null where details_deleted_at is not null;
     commit;
     ```
     A shell loop over the IDs, one `psql` call per ID, does this. Run `terms` and `cause` in the same statement, because `terms_kind` ties them. It is idempotent.
   - **Check (must be 0)**, read-only, as the bootstrap superuser (it bypasses row security, so the count covers every Candidate): `select count(*) from application where details_deleted_at is not null and (blocked_claim_cause is not null or blocked_claim_terms is not null or blocked_claim_more_terms is not null)`. If it is not 0, a Candidate was missed or a row was written since; repeat the loop. Do not start the old image until it prints 0.
   - Not run in this repair; confirm it in a testcontainers or staging database with at least two Candidates before relying on it. Treat it as untested SQL.
4. A database restore is needed only if data was damaged, not for this change. If it is: `deploy.md` "Rolling back the database migrations" and `backups.md` "Real disaster: restoring over the live stack", then `provision-roles` and `migrate` before the api starts (`migrate` must print `No pending migrations`; after a restore to a step-3 set it will apply 0039 again, which is fine).

**Confirming the architecture's rollback statement: correct, with one sharpening.** It says rolling back to the **two-column hotfix** image (the one that fixes Generate again by clearing only `blocked_document` and `blocked_claim`) stops working **once a cause is stored**. That is true and the reason is exact: `application_blocked_claim_cause_blocked` is `blocked_claim_cause is null or blocked_document is not null`. The hotfix's `startGenerating` nulls `blocked_document` but not the cause, so for every row the epic's api blocked, the UPDATE fails with `23514` on that constraint, and Generate again is broken for those rows. Rows blocked **before** the epic (cause null) are unaffected. A rollback to a **pre-epic** image restores the original Generate-again defect on every blocked row (it hits `application_blocked_pair`). Therefore:

- The rollback target after the epic ships is the epic's previous good image, never the hotfix.
- If the hotfix must be used, first clear the new columns for blocked rows. Exact SQL: run `update application set blocked_claim_cause = null, blocked_claim_terms = null, blocked_claim_more_terms = null where blocked_claim_cause is not null` **once per Candidate**, as the owner role, each in its own bound transaction (`begin; select set_config('eve.candidate_id', '<id>', true); select public.bind_candidate('<id>'); update …; commit;`, IDs from `select id from candidate`), per `deploy.md` "Running SQL by hand against Candidate tables (after 0022)". A transaction binds to one Candidate and sees only its rows, so a single unbound or one-Candidate run silently skips the rest. Then, read-only as the bootstrap superuser, `select count(*) from application where blocked_claim_cause is not null or blocked_claim_terms is not null or blocked_claim_more_terms is not null` must return 0 before the hotfix image starts. Run `terms` and `cause` in the same statement, because `terms_kind` ties them. This loses the stored cause (those rows show the fallback), which is the behavior the architecture already accepts. I have not run it; the orchestrator should treat it as a runbook line to confirm in the integration test (QA), not a tested command.

## CI/CD: nothing to change

| Job in `ci.yml` | Needs a change? | What it already covers for this epic |
|---|---|---|
| `checks` (typecheck, lint, test) | No | `packages/contracts` spec, `qa-migration-numbers.spec.ts` (after the edit above), web and api unit tests. |
| `api-integration` | No | Testcontainers `postgres:17-alpine` migrates a template through every migration, so 0039 and its six constraints run on real Postgres 17. This is where QA's constraint tests (23514 cases) belong. |
| `e2e` | No | Builds and starts the api against a migrated database. |
| `api-image` (`scripts/ci/api-image-smoke.sh`) | No | Builds the shipped image on node:22, provisions, migrates, boots, expects `/v1/health` 200. A missing `SCHEMA_MARKERS` entry or migration breaks it, which makes it the best end-to-end guard for the marker list. |

Health checks: none to add or change. The api `/v1/health` and the worker heartbeat do not read the new columns.

**Bundle budget.** `check:budget` (`apps/web/scripts/check-bundle-budget.mjs`) is **not** run by CI: it appears only in `apps/web/package.json`. Its dashboard-chunk limit is 0.5 KB from baseline, and the new alert pieces (list, overflow line, seven reason strings) are likely to land in or near that chunk. So the claim "no meaningful bundle-budget change" is **unverified and no pipeline would catch it**. Ask the frontend step to run `pnpm turbo run build --filter=@eve/web` then `pnpm --filter @eve/web check:budget` once and record the output. If it fails, that is a product decision about the baseline, not a pipeline change. I have not built anything.

## Open items for the owner

1. **Where the web bundle is published, and how to confirm it is live before step 5** (carried over; not answerable from the repo).
2. Whether to take the on-demand backup (step 3) for this additive change. Recommended: yes, it is one line.

## TL;DR

- Order: web bundle first (outside the repo; location unknown), then `docker compose build && docker compose up migrate` (0039), then `docker compose up -d api worker`. The binding rule is only: new web live before the new api starts. Optionally `docker compose stop worker` first to avoid a lock wait.
- Rollback: images only, no `down`. Api and worker first, then web, to the epic's previous good image. Leave 0039 in place. The hotfix image breaks Generate again on rows with a stored cause (`application_blocked_claim_cause_blocked` → `23514`); clear the three columns first if it must be used.
- Watch: `Applied migrations: 0039-blocked-claim-cause`, lock wait on `application`, any `23514` in api logs, `SchemaVersionMismatchError` on boot, and `qa-migration-numbers.spec.ts` (edit it to 0039).
- Pipeline change needed: none. No CI job, health check, compose or Dockerfile change. Only caveat: `check:budget` is not in CI, so run it by hand once.
