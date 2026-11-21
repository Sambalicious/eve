# FEAT-0017 DevOps handoff

r1: SEC-001 runbook step; supersedes devops-config.md.

Author: DevOps. Basis: branch `feat-0017/job-added-skills` at `5b9e98db`, `architecture.md` (Deploy order, Data model), `api-contract.md` v1.32.0 (A-1, A-6, A-8, A-11 as amended by r1/SEC-001, Flag behaviour), and the real setup: `docker-compose.yml`, `.env.example`, `.github/workflows/ci.yml`, `scripts/ci/changes.mjs`, `apps/api/src/config/env.ts`, `apps/api/src/worker/worker.config.ts`, `apps/api/src/db/migrations/`, `apps/e2e/support/global-setup.ts`, `docs/ops/deploy.md`. Nothing was built, run or deployed; every SQL line below is untested and must be confirmed by QA against a testcontainers database with two Candidates before the runbook is relied on. Highest migration on the branch is `0041-lead-policy-binding`, so 0042 is free.

## Verdict

Operational surface: **one migration (`0042-added-facts`), one env flag (`ADDED_FACTS_ENABLED`, api and worker, not web), no new service, secret, volume, endpoint, health check, Dockerfile or CI job.** `Public routes changed: no`, so there is no SEO or crawl change (see the last section). A worker makes the repo edits in the next section; this file changes none of them.

## Repo edits to specify (worker applies; each is a deploy or CI gate)

| File | Edit | What fails if missed |
|---|---|---|
| `apps/api/src/config/env.ts` | Add `ADDED_FACTS_ENABLED: z.string().optional()` to the schema (next to `DOCUMENT_BRIDGES_ENABLED`, line 92). Add `addedFactsEnabled: boolean` to `AppConfig` and `addedFactsEnabled: parsed.ADDED_FACTS_ENABLED === "1"` to the parsed config (line 198). Add `addedFactsEnabled?: boolean` to `SharedRuntimeConfig` (line 140). | Api cannot read the flag. |
| `apps/api/src/config/env.spec.ts` | Copy the `DOCUMENT_BRIDGES_ENABLED` table (line 93): `it.each([[undefined], ["0"], [""], ["true"], ["yes"], [" 1"]])` leaves it `false`; `"1"` gives `true`. | No guard on "on only for exactly 1". |
| `apps/api/src/worker/worker.config.ts` | Same: schema key (line 24), type (line 54), `addedFactsEnabled: result.data.ADDED_FACTS_ENABLED === "1"` (line 89). Add a case to its spec beside the bridges one. | Worker reads the flag as off while the api reads it on, so the submit-time gate is absent in the worker (the worst split, see "Split-flag hazard"). |
| `apps/api/src/worker/worker.module.ts` | Add `addedFactsEnabled: config.addedFactsEnabled === true` to the `SharedRuntimeConfig` object at line 32. | Same split. |
| `docker-compose.yml` | In the `api` environment (after line 95) **and** the `worker` environment (after line 143) add `# FEAT-0017: off unless exactly "1".` and `ADDED_FACTS_ENABLED: ${ADDED_FACTS_ENABLED:-0}`. One `.env` key feeds both, so they cannot differ by config. | Flag never reaches a container. |
| `.env.example` | After `DOCUMENT_DIRECTION_ENABLED=0` (line 62): comment `# FEAT-0017: Application added skills (tick a gap term, write a one-liner). Off (0) unless exactly 1. Needs migration 0042; see docs/ops/deploy.md "FEAT-0017".` and `ADDED_FACTS_ENABLED=0`. | Owners never see the key. |
| `apps/api/src/db/migrations/0042-added-facts.ts` | New, frozen, pure SQL; ends with `recordSchemaMarker(db, "0042-added-facts")`. `up` per `architecture.md` plus A-7 and A-8. `down` below. | Api and worker refuse to boot. |
| `apps/api/src/db/migrations/schema-markers.ts` | Append `"0042-added-facts"` to `SCHEMA_MARKERS`. | `recordSchemaMarker` throws `Unknown schema marker`; `migrate` fails. |
| `apps/api/src/db/migrations/index.ts` | Import, add to `migrationsFor` (line 92 map), add header line `FEAT-0017 Application added facts is 0042.` | Migration never runs. |
| `apps/api/src/db/migrations/qa-migration-numbers.spec.ts` | Line 30: `0001 to 0042`, line 32: `.toBe("0042-added-facts")`. | `checks` job fails. |
| `apps/api/src/db/schema.ts` | `ApplicationAddedFactTable` and the new columns; add `application_added_fact: ApplicationAddedFactTable` next to `outreach_message` (line 825). | Typecheck fails. |
| `apps/e2e/support/global-setup.ts` | In the api `env` block (the one holding `ALERT_FEED_TEST_ORIGIN_ENABLED: "1"`, line 143) add `ADDED_FACTS_ENABLED: "1"`. See CI section for the trade-off. | New e2e specs see 404 on every route. |
| `docs/ops/deploy.md` | Add the section "FEAT-0017 deploy" (runbook below, copy it), as the architecture's path table already lists. | Owner has no runbook. |

If another migration takes 0042 before merge, renumber the file name, marker, `SCHEMA_MARKERS`, `migrationsFor` key and the spec together. Re-check with `git fetch origin && git ls-tree --name-only origin/main apps/api/src/db/migrations/`.

## Env var: `ADDED_FACTS_ENABLED`

| Name | Process | Description | Default | Secret? |
|---|---|---|---|---|
| `ADDED_FACTS_ENABLED` | api, worker | Application added facts. On only for the exact string `1`. Any other value (unset, `0`, empty, `true`, `yes`, ` 1`) is off, never an error. | off | No |

- **Declaration and validation:** `z.string().optional()` plus `=== "1"`, exactly as `DOCUMENT_BRIDGES_ENABLED` and `DOCUMENT_DIRECTION_ENABLED`. Deliberately not a strict enum: a typo must fail safe (off), and a boot failure on a flag typo would take the whole api down. There is nothing to validate beyond equality.
- **Web:** no env var. The web is a static bundle with no runtime env, and the contract already makes the flag visible to it by shape: `ApplicationDetail.addedFacts` and `TailoredDocument.addedFactsUsed` are present only when the flag is on (contract, Flag behaviour). The web renders the feature only when `addedFacts` is present, so there is **no `VITE_*` flag and no build-time switch**. Specified here so no one adds one: a build-time flag would make web and api disagree after a flip.
- **Where it is set, per environment:**
  - **Production (compose host):** the server's `.env` file, one line, read by `api` and `worker` through compose interpolation. Flip with `docker compose up -d api worker` (recreates both with the new value). Not in git; not a secret.
  - **Local development:** the developer's `.env` (copy of `.env.example`, default `0`). Set `1` to work on the feature.
  - **CI unit and integration (`checks`, `api-integration`):** not set. Specs that need it on pass the config object directly (`addedFactsEnabled: true`), as the bridges specs do. No CI environment variable.
  - **e2e:** set by `apps/e2e/support/global-setup.ts` for the api it spawns (see CI section). The worker is not part of the e2e stack as far as `global-setup.ts` shows; if QA starts one, give it the same value.
- **Both processes, always the same value** (Split-flag hazard below).

### Split-flag hazard (why one `.env` key and one `up -d api worker`)

The submit-time locked check lives in `SubmissionRepository.dropDetail`, used by the worker; `queue`, `confirm` and generation live in the api. Flag on in the api and off in the worker means a lifted, confirmed Application is dropped by nothing in the worker, and the worker's `dropDetail` treats the confirmed lift as no basis, so a confirmed lift is dropped as `not_ranked` (fail closed, harmless). The opposite split, worker on and api off, enforces the new gate on rows the api cannot create: also harmless. The dangerous case is a **rollback to a pre-feature image** (below), not a flag split. Still, flip both with one command and verify both (checklist step 3).

## Migration 0042: order, down, rollback

**Order (cross-checked with `architecture.md` "Deploy order" and the FEAT-0009 precedent): migrate, then api and worker with flag off, then web, then flag on.**

- `up`: additive. New table `application_added_fact` (forced RLS, `_candidate` policy copied from 0040, so the 0022 binding applies); defaulted columns on `application` (`added_facts_version int not null default 0`, three nullable) and on `tailored_document` (`added_facts_version int not null default 0`, `added_facts jsonb not null default '{"available":[],"cited":[]}'`); the blocked-claim cause check widened to nine values (adds `skill_only_in_bullet`, `added_fact_hedge`, A-8). No backfill. DDL only: it runs as the owner role, which row security does not filter, and it must not write Candidate rows. Grants: `migrate` re-applies runtime and backup grants on every run, so the new table needs no hand grant.
- **Locks.** `add column ... not null default <constant>` is metadata-only on Postgres 11+ (this deploy uses `postgres:17-alpine` in CI). The widened cause check is `drop constraint` then `add constraint ... check`: write the new check **`not valid`** and then `validate constraint` in the same migration (or accept the table scan; `application` and `tailored_document` hold one owner's rows, well under a second). If `migrate` seems stuck, it is waiting behind an open transaction on `application`; stop the worker first (runbook step 3), then look in `pg_stat_activity`. Never kill `migrate` mid-way: the transaction rolls back cleanly.
- **Old image on the new schema is safe** (same proof as FEAT-0009; `database.module.ts` checks only that every marker the running build lists is present, so an old build boots on extra markers). Old writes still satisfy every new constraint: the new `application` and `tailored_document` columns have defaults or are nullable, and `application_added_fact` is never written by an old build. This is why migrate may run first with the old api and worker still serving.
- **New image on the old schema refuses to boot** (`SchemaVersionMismatchError ... missing 0042-added-facts`), so a skipped `migrate` can never start a new api.
- **Production has no `down`** (`deploy.md`: "The migrations have no down step"). `down` is development only, as in 0041. Specify it so a dev database can round-trip:
  1. `delete from migration_marker where name = '0042-added-facts'`.
  2. Clear the two new causes first, or the old 7-value check rejects them: `update application set blocked_claim_cause = null where blocked_claim_cause in ('skill_only_in_bullet','added_fact_hedge')` (the new causes are not terms causes, so `terms_kind` already holds). Run it as the owner against a development database with one Candidate; it is not part of the production runbook.
  3. Restore the 7-value cause check (drop, add).
  4. `drop table application_added_fact`; `alter table tailored_document drop column added_facts, drop column added_facts_version`; `alter table application drop column added_facts_match, drop column added_facts_confirmed_at, drop column added_facts_confirmed_version, drop column added_facts_version` (drop the `(confirmed_version is null) = (confirmed_at is null)` check with its columns).
  5. A test (QA's migration test) runs `up`, `down`, `up` and checks the second `up` succeeds.
- **Rollback means images and data, never the schema.** Leave 0042 and its columns in place after a rollback; they are inert to an older image. Dropping them while any image that knows them is live breaks that image. See "Rollback runbook".

## CI changes

| Job in `ci.yml` | Change? | Notes |
|---|---|---|
| `changes` (`scripts/ci/changes.mjs`) | None | `packages/contracts`, `apps/api`, `apps/web` changes mark those packages and widen to dependents; contract edits already trigger api and web. `e2e` runs when `needs.changes.outputs.e2e == 'true'`: confirm with `node scripts/ci/changes.mjs --base origin/main` on the branch that it prints `e2e=true` (the plan must include `apps/e2e` or `apps/web`/`apps/api`). If it prints false, widen the rule; that is a `scripts/ci/` edit and therefore runs everything once. |
| `checks` (typecheck, lint, test) | None | Runs `packages/contracts` specs (new `added-facts.ts`, errors, override), `qa-migration-numbers.spec.ts`, `env.spec.ts`, the worker config spec, the web specs, and `pnpm --filter @eve/api test:unit` (prompt byte-identity, `checkLine`, match table tests, `addedFactsEditable` truth table). |
| `api-integration` | None | Testcontainers Postgres migrates a template through every migration, so 0042 (and its up/down/up test, RLS isolation on the new table, the CAS in `recordDocuments`, `deleteDetailsLocked`) runs on real Postgres 17. QA's `[5e]` integration specs go here. `pnpm turbo run build --filter=@eve/contracts` already precedes it. |
| `e2e` | **Config edit, no job edit** | The existing job runs `pnpm turbo run e2e`. Two options for the flag in `global-setup.ts`; recommend option A. **A (recommended):** set `ADDED_FACTS_ENABLED: "1"` for the whole e2e api; the new specs run, and every existing spec still passes because the flag only adds a view and new refusals on Applications with added facts (QA reruns the full e2e suite once on the candidate to prove it; the flag-off byte-identity is covered by the unit and integration suites, not e2e). **B:** an `E2E_ADDED_FACTS=0` pass-through for a second off run: heavier, and `turbo.json` already passes `E2E_*`; use only if QA wants an e2e flag-off pass. Either way the e2e database is the disposable one `database-locality.ts` guards. |
| `api-image` (`scripts/ci/api-image-smoke.sh`) | None | Builds the shipped image, migrates, boots, expects `/v1/health` 200. A missing marker or migration breaks it: the best end-to-end guard for the marker list. Flag stays unset, which is the deploy-step-2 state. |
| `agents` | None | Unchanged. |

New specs to be run, by job: contract specs and env and worker-config specs (`checks`), api unit (`checks`), api integration (`api-integration`), web unit with MSW fixtures (`checks`), Playwright specs under `apps/e2e/tests/` (`e2e`, flag on). Bundle budget: `check:budget` (`apps/web`) is **not run by CI** (FEAT-0009 finding, still true); ask the frontend step to run `pnpm turbo run build --filter=@eve/web` then `pnpm --filter @eve/web check:budget` once and record the output.

Health checks, ports, Dockerfiles and `docker-compose.yml` services: no change. Neither the api `/v1/health` nor the worker heartbeat reads the new columns.

## Deploy runbook (production, compose host)

Run from the repository folder on the server, as `docs/ops/deploy.md` says. Stop at the first failed step.

Preconditions: CI green on the release commit; flag **unset or `0`** in `.env`; `ADDED_FACTS_ENABLED=0` line present after the `.env.example` edit.

1. **Backup.** `scripts/backup/backup.sh --on-demand && echo BACKUP_OK`. The change is additive and rolls back by images, but `deploy.md` makes an on-demand backup the rule before any migration that touches live data.
2. **Build.** `docker compose build`. Running containers keep serving on the old image.
3. **Stop the worker** (avoids a lock wait and a half-gated submit). `docker compose stop worker`.
4. **Migrate.** `docker compose up migrate`. Must exit 0 and print `Applied migrations: 0042-added-facts`. A rerun prints `No pending migrations`. Verify: `docker compose exec postgres psql -U "$DB_OWNER_ROLE" -d "$POSTGRES_DB" -tAc "select name from kysely_migration order by name desc limit 1"` prints `0042-added-facts`; `... "select name from migration_marker where name = '0042-added-facts'"` prints it. On failure: nothing is applied (single transaction); read `docker compose logs migrate`, fix, rerun. Do not start api or worker.
5. **Api and worker together, flag off.** `docker compose up -d api worker`. Both must reach `healthy` in `docker compose ps`. Confirm the flag is off in both: `docker compose exec api printenv ADDED_FACTS_ENABLED` and the same for `worker` print `0`. A `SchemaVersionMismatchError` on boot means step 4 did not finish.
6. **Smoke with the flag off.** Existing documents and submission paths behave as before, except that the stale check still runs (A-11 r1): open an Application, confirm the page loads and shows no "Added skills" section; `curl` the new read route with the owner session returns 404 `not_found` (flag off, A-1); run the existing documents and submission suites against a production-like database (architecture step 2). Watch `docker compose logs api worker` for SQLSTATE `23514` or `42703` (undefined column) for five minutes.
7. **Web.** Publish the new bundle. As in FEAT-0009 the repo does not say where the web is published (no web service in compose, no hosting config); the build is `pnpm turbo run build --filter=@eve/web`. **This step is outside the repo and I will not invent a command for it** (open question below). Confirm the new `index-*.js` hash is served. The web ships after the api because it parses strict schemas and the api's new keys are absent while the flag is off, so an old web is also safe now; it must be live **before** the flag flips.
8. **Flag flip**, per the checklist below.
9. **Tell the owner:** reload open Eve tabs.

Rolling update order is fixed: **migrate, api and worker (flag off), web, flag on.** Never flip the flag before the web is live (an old web would reject `addedFacts` and `addedFactsUsed` on strict schemas, breaking Application and document views for every Candidate, not only added-fact users).

## Flag-flip checklist (step 8)

Before:
- [ ] Steps 1 to 7 done; `docker compose ps` shows `api` and `worker` healthy on the new image.
- [ ] The new web bundle is live and reloaded in the owner's browser (hash checked).
- [ ] QA, Security and code review gates for this feature are closed (flag on is the first time the feature is reachable).
- [ ] No Application is currently `generating` or `submit_claimed`/`submitting` that the owner cares about (a flip does not break them, but flipping while idle keeps the first test clean).
- [ ] A rollback target is recorded: the previous good image commit hash, written in the handoff.

Flip:
1. Edit `.env`: `ADDED_FACTS_ENABLED=1` (one key, both processes read it).
2. `docker compose up -d api worker` (recreates both).
3. `docker compose exec api printenv ADDED_FACTS_ENABLED` and `docker compose exec worker printenv ADDED_FACTS_ENABLED` both print `1`. If they differ, set the flag back to `0`, recreate both, investigate.

After (owner walkthrough, five minutes, then a day of watching):
- [ ] Application detail loads; an Application with a gap term shows the "Not in your profile" ticks.
- [ ] Add one skill-only fact; the counter moves (`select added_facts_version from application where id = ...`, as the bound owner); regenerate shows the stale notice then clears.
- [ ] An existing Application with documents reads **not** stale (version 0 against 0; architecture deploy step 1).
- [ ] An Override Application lifted to strong shows "Submit with your added skills" and queues on one tap; any later fact change dequeues it with `queued_posting_dropped` detail `documents_stale`.
- [ ] Watch logs for `added_facts_*` event counts only. No fact text must appear in any log line (privacy, architecture 9.x); a log line with fact text is a rollback trigger.
- [ ] Watch SQLSTATE `23514` (check violations), `added_facts_conflict` rate (an unusually high rate means two tabs fighting or a client bug), and the generation `interrupted` rate (CAS mismatch).
- [ ] Spend: this feature adds **no** AI calls on its own (mutations make none; regeneration is a Candidate action), so the daily spend line should not move because of it. A rise is a bug.

Rollback triggers: any cross-Candidate fact visible (RLS failure), fact text in logs or any email other than the Confirmed Submission email (OD-18), a queued Application submitted with stale documents or an unconfirmed lift, `23514` on a write path, or the owner asks.

## Rollback runbook

Principle: **flag first, images second, schema never; clear data before any pre-feature image starts.**

### Level 1: flag off (preferred; reversible, no code change)

1. `.env`: `ADDED_FACTS_ENABLED=0`; `docker compose up -d api worker`; verify both print `0`.
2. Effect (contract A-11 r1, Flag behaviour): the five routes answer 404, `addedFacts` and `addedFactsUsed` are absent, generation reads no added facts and sends the byte-identical prompt and records counter 0 with an empty `cited` snapshot, and there is no confirmation gate and no lift basis. The stale check is **not** removed: `queue`, `sample`, `sample/approve`, `requeueAtsHeld` and the worker's submit-time check still refuse or drop a document whose `added_facts_version` differs from the Application counter and whose resume or cover-letter `cited` list is non-empty, with detail/error `documents_stale`. Rows stay in place; flipping back on shows documents generated meanwhile as stale where the counter is above 0, which is true. The web needs no change: it keys off the keys being absent.
3. **Leave a lifted Application queued?** With the flag off, a queued lifted Application has no confirmation gate and no lift basis, so the **worker's** submit-time check drops it as `not_ranked`/`override_mismatch` (fail closed). Nothing sends.
4. **Before any api or worker image rollback**, dequeue queued Applications whose documents are stale and cite added facts (`added_facts_version` ≠ Application counter and non-empty `cited`), and verify the count is 0. This is Level 2 step 2(c) plus its zero count in Level 2 step 3; the flag-off stale check already refuses or drops such a document with `documents_stale`, so the dequeue only clears the queue row the old image would otherwise submit.

### Level 2: rollback to a pre-feature image (api, worker, web)

Required only for a code defect, not a data one. The old build **does not enforce** stale documents or the confirmation for an Override Application, and its `deleteDetailsLocked` knows nothing of the new columns. So first (flag off, as Level 1, including the step 4 dequeue and its zero count), then:

1. `docker compose stop api worker` (nothing writes meanwhile).
2. **Clear the data (this is the OD-7-style step for this feature)**, once per Candidate, because every Candidate table has forced row security and a transaction binds to exactly one Candidate; one unbound or one-Candidate `update` reports success and skips the rest (`deploy.md` "Running SQL by hand against Candidate tables (after 0022)"). List ids with `select id from candidate` (no row security on that table). For each id, in its own transaction as the owner role (or runtime role):
   ```sql
   begin;
   select set_config('eve.candidate_id', '<candidate_id>', true);
   select public.bind_candidate('<candidate_id>');
   -- (a) rows whose details were deleted: the old deleteDetailsLocked never touches them
   delete from application_added_fact where application_id in (select id from application where details_deleted_at is not null);
   update application set added_facts_confirmed_version = null, added_facts_confirmed_at = null, added_facts_match = null where details_deleted_at is not null;
   -- (b) confirmations and lifts: the old build would not enforce them. Void every confirmation; the Candidate re-confirms after roll-forward
   update application set added_facts_confirmed_version = null, added_facts_confirmed_at = null where added_facts_confirmed_version is not null;
   -- (c) dequeue every queued Application whose documents may be stale or whose basis is a lift: the old gate cannot tell
   update application set submission_state = null where submission_state = 'queued' and added_facts_version > 0;
   -- (d) the two new blocked causes: the old api does not know them
   update application set blocked_claim_cause = null where blocked_claim_cause in ('skill_only_in_bullet', 'added_fact_hedge');
   commit;
   ```
   Idempotent. Add a `submission_event` `queued_posting_dropped` detail `documents_stale` per dequeued row only if the owner wants the history line; the contract's own dequeue writes it, a runbook `update` does not, and the old build's `latestDropReason` maps unknown details to `not_submittable` anyway. Statement (d) is safe because the new causes are not terms causes, so `application_blocked_claim_terms_kind` still holds; the old build's own `blocked_document` stays and shows the fallback. **Statement (c) assumes `submission_state = 'queued'` is the only queue marker: Backend confirms the exact column and value** (BLOCKER below).
3. **Checks, all must be 0** (read-only, as the bootstrap superuser, which bypasses row security and so counts every Candidate; it must never write Candidate rows):
   - `select count(*) from application_added_fact f join application a on a.id = f.application_id where a.details_deleted_at is not null`
   - `select count(*) from application where details_deleted_at is not null and (added_facts_confirmed_version is not null or added_facts_match is not null)`
   - `select count(*) from application where added_facts_confirmed_version is not null`
   - `select count(*) from application where submission_state = 'queued' and added_facts_version > 0`
   - `select count(*) from application where blocked_claim_cause in ('skill_only_in_bullet','added_fact_hedge')`
   Do not start the old image until every count is 0. A non-zero count means a Candidate was missed or a row was written since; repeat the loop.
4. Roll **api and worker** back first: check out the previous good commit, `docker compose build && docker compose up -d api worker`. The old build ignores the extra marker and columns.
5. Then the **web** back to the previous bundle (outside the repo). Api first, so nothing that sends the new keys is live under an older web; with the flag off the new keys are absent regardless.
6. **Do not run a `down` and do not drop columns or the table.** Keep 0042. If a fix is needed, ship a fix release.
7. **While the old image runs**, every details deletion it makes leaves new residue (it knows nothing of the new table). Repeat step 2(a) after any details deletion made under the old image, and **before any roll-forward** (re-enabling the flag or redeploying the feature image). It is a runbook step, not a migration.

### Level 3: data damage

Only if data was damaged: `deploy.md` "Rolling back the database migrations" and `backups.md` "Real disaster: restoring over the live stack", then `provision-roles` and `migrate` before the api starts (`migrate` applies 0042 again, which is fine).

## What to watch after the migration (also in the runbook above)

- `Applied migrations: 0042-added-facts`, the two marker queries, the `SchemaVersionMismatchError` boot message.
- Lock wait on `application` during step 4 (worker stopped to avoid it).
- SQLSTATE `23514` naming `application_added_fact_*` or the widened cause check: a missed write path. It rolls back that one transaction and does not take the api down.
- `42P01`/`42703` (relation or column missing): a new image ran before `migrate`; the marker check should have refused it, so this means the markers list is wrong. Stop and report.
- `qa-migration-numbers.spec.ts` protects the merge; it is not a deploy step.

## Public routes changed: no (consequences)

Per `architecture.md` "Public routes changed" and the contract: every new route is under authenticated `/v1/applications/:id/added-facts`, and the Application page sits behind auth and is not crawled. Therefore: **no `robots.txt`, sitemap, canonical, caching-header, prerender or crawl-config change; no SEO role run (SEO skipped, as `CURRENT.md` records); no CDN or Caddy rule change; no new public port or hostname.** The new routes must stay uncacheable: they inherit the existing `/v1` `Cache-Control: no-store` behaviour for authenticated JSON, which QA should assert once (the contract does not state it explicitly). If a later change makes any of this public, raise `BLOCKER[seo]`.

## Observability

No new service, metric or alert. Use the existing logs. Events carry **ids and counts only** (architecture): `added_facts.changed`, `documents.skill_only_stripped`, `documents.hard_fail` counts. Add to the monitoring page (`docs/ops/monitoring.md`) one line each: the three event names, and the `23514` and `added_facts_conflict` watches above. Never alert on text content; none is logged.

## Backup and disaster recovery

No change. `application_added_fact` is a Candidate table in the existing database, so `backup.sh` (read-only backup role, `BYPASSRLS`, `SELECT`) covers it once `migrate` has granted the backup role on it (`migrate` re-applies grants every run). Confirm after step 4: `docker compose exec postgres psql -U "$DB_OWNER_ROLE" -d "$POSTGRES_DB" -tAc "select has_table_privilege('$DB_BACKUP_ROLE','application_added_fact','SELECT')"` prints `t`. Restore drill: add one assertion that a restored database holds the table (`restore-drill.sh` needs no edit if it counts tables generically; QA checks).

## Cost

Monthly infrastructure: no change, no new resource. Whole-feature agent cost reporting is the orchestrator's (reporting-only mode); this role used no tool spend beyond reading. `Actual cost unavailable`.

## Open items

1. **Where the web bundle is published and how to confirm it is live before the flag flips** (carried over from FEAT-0009; not answerable from the repo). Owner.
2. Whether to take the on-demand backup (step 1) for an additive change. Recommended: yes.

## Blockers

- **BLOCKER[backend]:** confirm that `deleteDetailsLocked` deletes `application_added_fact` rows and nulls the three nullable `application` columns (`added_facts_confirmed_version`, `added_facts_confirmed_at`, `added_facts_match`) **regardless of the flag**; the counter `added_facts_version` is kept, monotonic (lead acceptance at Security [7]) (flag off must still delete, or flag-off-then-delete leaves added text behind). The architecture states the deletion without a flag condition; the contract's flag table does not mention it. Also confirm the exact queue marker for rollback statement (c) (`submission_state = 'queued'` per the architecture's mutation transaction) and that no other column holds a queued claim.
- **BLOCKER[qa]:** the rollback SQL (2a to 2d and the five counts) and the migration up/down/up test need a testcontainers run with two Candidates; both are untested here.

## TL;DR

- **Surface:** one migration `0042-added-facts` (additive, no backfill, no production `down`) and one flag `ADDED_FACTS_ENABLED` for api and worker only (`z.string().optional()`, on only for exactly `"1"`, in `env.ts` and `worker.config.ts`, `docker-compose.yml` both services, `.env.example`, default `0`). No web env var, no new service, secret, volume, Dockerfile or CI job. `Public routes changed: no`: no SEO, crawl or cache config change.
- **Deploy order:** backup, build, stop worker, `docker compose up migrate` (prints `Applied migrations: 0042-added-facts`), `docker compose up -d api worker` with the flag `0`, smoke, publish the web bundle (location outside the repo, still an owner question), then set `ADDED_FACTS_ENABLED=1` and `docker compose up -d api worker`, verifying both containers print `1`. Never flip before the web is live.
- **CI:** no workflow edit. New specs run in `checks`, `api-integration` and `e2e`; the only config edit is `ADDED_FACTS_ENABLED: "1"` in `apps/e2e/support/global-setup.ts`. `check:budget` is not in CI, so run it once by hand.
- **Rollback:** flag off first (not total under A-11 r1: a document that differs from the Application counter and cites added facts stays unsendable, `documents_stale`); rows are kept. Before any api or worker image rollback, dequeue queued Applications whose documents are stale and cite added facts and verify the count is 0. A pre-feature image needs a per-Candidate bound clear first (delete fact rows and null confirmations on deleted-detail rows, void every confirmation, dequeue queued Applications with added facts, null the two new causes) and five zero-counts before the old image starts; never drop 0042.
- **Blockers:** `BLOCKER[backend]` (deletion independent of the flag; the queue marker for rollback step c), `BLOCKER[qa]` (rollback SQL and up/down/up test untested).
