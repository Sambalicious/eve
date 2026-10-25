# EPIC-0006 DevOps config

## TL;DR

The compose `worker` service now gets `ANTHROPIC_API_KEY: ${ANTHROPIC_API_KEY:-}` and `ANTHROPIC_MODEL: ${ANTHROPIC_MODEL:-claude-haiku-5-5}`, the same expressions as `api` (AC-7.2). No other worker setting changed: the resolved config adds exactly those two keys. `apps/api/test/env-isolation.spec.ts` now fails if either expression drifts from the api's or disappears from the worker. Nothing was applied to the live stack (AC-8.6). The live database is at `0015-retention`. Applying `0020-role-relevance` therefore needs EPIC-0002's `0016` to `0019` owner cutover first, in the same `migrate` run. That is the owner's morning decision. The runbook is below. Infrastructure is unchanged: one Docker Compose host, with no new service, volume, port or monthly cost.

## Changes

| File | Change |
|---|---|
| `docker-compose.yml` | `worker.environment` gains `ANTHROPIC_API_KEY` and `ANTHROPIC_MODEL`, with a comment citing AC-7.2 and ADR 0006 (env only, never stored, logged or returned). |
| `apps/api/test/env-isolation.spec.ts` | New `compose worker Anthropic env (EPIC-0006 AC-7.2)` block. It asserts that the worker and the api both set each key to the exact expected expression. |

Other files checked:

- `docker/test/compose.submission-test.yml` and `docker/test/compose.notifications-test.yml` merge into the base `worker.environment` and neither sets the key. Both resolve to an empty key and the default model, because `docker/test/submission-test.env` sets `ANTHROPIC_API_KEY=` empty. So the test stacks still cannot reach Anthropic. No change.
- `scripts/backup/drill.compose.yml` has no api or worker. No change.
- `.env.example` already documents `ANTHROPIC_API_KEY` and `ANTHROPIC_MODEL`, and the worker now reads the same names. No change.
- There is no `.github/` directory and no other deploy file defines worker env.
- `apps/api/src/worker/worker.config.ts` already parses both variables, and treats a blank key as unset (F-QA5-02). No code change.

### Environment variables (worker, added)

| Name | Description | Example value | Secret? |
|---|---|---|---|
| `ANTHROPIC_API_KEY` | Key for Job Posting evaluation. Empty: each evaluation fails as `not_configured`, with no spend. | `sk-ant-…` (never committed) | Yes |
| `ANTHROPIC_MODEL` | Model id; same default as the api. | `claude-haiku-5-5` | No |

The key stays in the host `.env` only, readable by the owner account. It reaches the container only through compose interpolation.

## Checks run

| Check | Result |
|---|---|
| `docker compose config --quiet` with a temporary dummy env file outside the repo and the key unset | exit 0 |
| Resolved config, key unset | api and worker: key `""`, model `claude-haiku-5-5` (Gherkin AC-7.2 "unset" scenario) |
| Resolved config, `ANTHROPIC_API_KEY=sk-ant-test-0000` in the shell, model unset | api and worker: key `sk-ant-test-0000`, model `claude-haiku-5-5` (Gherkin AC-7.2 "set" scenario) |
| Worker diff, HEAD compose vs this compose, resolved | Added `ANTHROPIC_API_KEY` and `ANTHROPIC_MODEL`. Nothing removed. Command, volumes, networks, restart, healthcheck and depends_on are identical (Gherkin "No other worker setting changes") |
| Both test overlays resolved with their own env file | worker key empty, model default |
| `vitest run --project unit test/env-isolation.spec.ts` | 8/8 pass |
| Same test against the HEAD compose (mutation check) | Both new tests fail, as intended |

No `docker compose up`, `restart` or `down` was run, and no `eve-*` container was touched.

## Owner's morning runbook

Times: the daily discovery read runs at **08:00 WAT (07:00 UTC)**. Finish steps 1 to 8 before then. An old worker image at 08:00 uses each board's daily read claim without backfilling posted dates. Every existing posting is undated after `0020`, so it stays hidden until a read backfills it (AC-8.4). The `0020` schema marker makes the api and the worker refuse to boot on a database without it. So the old and new images cannot run against one database at the same time: restart them together.

Run the steps from the repo checkout on the host (e.g. `/srv/eve`), at a commit with both EPIC-0002 A1 (`0016` to `0019`) and EPIC-0006 merged. No command below prints a secret.

1. **Decide.** Approve the EPIC-0002 owner cutover (PRD r2 open question 16). If you do not approve it, stop here. The compose change alone is harmless on the old images, but the board shows none of this epic.
2. **Backup and verify** (`docs/ops/backups.md`):
   ```sh
   scripts/backup/backup.sh --on-demand      # must end with status=ok
   scripts/backup/backup-status.sh
   ```
   If time allows, run `scripts/backup/restore-drill.sh --identity <identity file>` and expect `eve-drill status=ok`. Then remove the identity file from the host.
3. **Build the new image** while the old stack still runs:
   ```sh
   docker compose build api        # api, worker and migrate share eve-api:local
   ```
4. **Stop the api and the worker** (the cutover requires the worker stopped):
   ```sh
   docker compose stop worker api
   ```
5. **Set the cutover variable for `migrate` only.** In `.env`, set `CANDIDATE_GOOGLE_SUB` to your Google account's `sub`. Make sure `ANTHROPIC_API_KEY` is set to the real key. Do not echo either value.
6. **Run `0016` to `0020` in one migrate run:**
   ```sh
   docker compose run --rm migrate
   docker compose exec postgres sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -tAc "select name from kysely_migration order by name desc limit 6"'
   ```
   Expect `0020-role-relevance` at the top, then `0019` to `0016`. The `migrate` log prints the per-family counts and the hidden counts per Candidate (AC-8.x).
7. **Unset `CANDIDATE_GOOGLE_SUB`.** Delete the line from `.env`. The api refuses to start while it is set (EPIC-0002 A1).
8. **Start the api and the worker together:**
   ```sh
   docker compose up -d api worker
   docker compose ps api worker                                     # both healthy
   docker compose exec worker sh -c 'test -n "$ANTHROPIC_API_KEY" && echo key-present || echo key-missing'
   ```
   Restart the web too if it is served from a separate container or build.
9. **Check the evaluation preconditions** in the dashboard: Anthropic approved (Data and privacy), and an approved Career Profile. If either is missing, Check again only fails each posting again with no spend (AC-7.6).
10. **Wait for the 08:00 WAT discovery read** to finish (or trigger a discovery read yourself). Until it backfills posted dates, every posting is hidden, so the Check again count is 0.
11. **Press "Check again"** on Job Postings, above the tabs, and confirm. It queues your visible `evaluation_failed` and `not_checked` postings once each. Check the worker logs for evaluations: `docker compose logs -f worker`.

**Spend expectation:** about **USD 6 worst case** (OVERNIGHT-PLAN), for at most the 929 previously failed postings. After hiding, far fewer are visible. Every call reserves against the installation-wide USD 50 monthly ceiling, so the cost pause stops evaluation before the ceiling is crossed. Postings it stops become `waiting_to_be_checked` (AC-7.4). To stop spend at once, see "Kill spend" below.

If you skip the cutover but still want evaluations on the current images, only steps 2 and 8 apply: `docker compose up -d worker`. The worker gets the key, and pasted links and discovery evaluate again. There is no Check again on the old image, and the 929 failures stay failed.

## Rollback

- **Something is on fire after step 8:** `docker compose stop api worker`, then restore the step 2 backup with the disaster runbook in `docs/ops/backups.md` ("Restore", real disaster path: `provision-roles`, restore as `DB_OWNER_ROLE`, `migrate` re-grants). Then check out the previous commit and run `docker compose up -d --build`. `0020`'s `down` loses data (stored family, seniority marker, `not_checked`), and running `down` back through the `0016` to `0019` cutover is untested here. **Restoring the backup is the only supported rollback.** The `0020` marker stops the old images from booting on a migrated database.
- **Migrate fails in step 6:** the migrator runs in one transaction, so the database stays at `0015`. Remove `CANDIDATE_GOOGLE_SUB`, start the old images (`git checkout <previous>`, `docker compose up -d --build`), and keep the log for Backend.
- **Kill spend:** clear `ANTHROPIC_API_KEY` in `.env`, then `docker compose up -d worker`. That recreates the worker only, on the same image. New evaluations then fail as `not_configured` and spend nothing. A call already in flight finishes.
- **Compose change only:** reverting the two worker lines restores the previous behaviour, where every evaluation fails as `not_configured`.

## Observability

- Worker logs: evaluation outcomes and failure kinds. Watch for a run of `not_configured` after step 8, which means the key did not reach the worker.
- The dashboard spend view shows the month's reserved and actual AI spend against USD 50.
- The `migrate` output records the hidden counts per Candidate and per reason. Keep it with the backup log.

## Cost report

Mode: reporting_only. Infrastructure monthly cost: unchanged. Agent cost for this DevOps task: Estimate unavailable (no pricing or token telemetry). Actual cost unavailable. Live AI spend for Check again (≈USD 6 worst case, ceiling USD 50) is owner-triggered and excluded (D12).

## TL;DR for downstream agents

Security surface change: the worker container now holds `ANTHROPIC_API_KEY` from host `.env` interpolation. The api already held it. It is env only (ADR 0006), never in the database, logs or responses. The test overlays resolve it to empty. A static test pins the worker and api expressions. Nothing was applied live. The live cutover (`0016` to `0020`) needs the owner, a verified backup, and the worker stopped. `CANDIDATE_GOOGLE_SUB` is set for `migrate` only and unset before the api starts. The api and the worker restart together before 08:00 WAT.
