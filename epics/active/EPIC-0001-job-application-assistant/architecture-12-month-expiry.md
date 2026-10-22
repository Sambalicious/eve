# Architecture addendum: automatic 12-month expiry

EPIC-0001. Addendum to `architecture.r1.md`. Input: `prd-12-month-expiry.md` (sha256 0142c95c6d12…ae81). Specs only, no code.

Grounded in `origin/main` 5988fa7 (the PRD cites 71a100d; nothing under `apps/api/src/records`, `documents/document-storage.ts` or `packages/contracts/src/records.ts` changed between them). Files read:

- `apps/api/src/records/records.service.ts` (`deleteDetails`, `removeDocumentFiles`, `minimalRecords`) and `apps/api/test/records.int-spec.ts`
- `apps/api/src/worker/worker.module.ts`, `discovery-jobs.ts`, `notification-jobs.ts`
- `apps/api/src/db/create-database.ts` (`WORKER_STATEMENT_TIMEOUT_MS = 60_000`), `transaction-timeouts.ts`, `migrator.ts`, `migrations/index.ts` (0001 to 0012)
- `apps/api/src/notification/notification.repository.ts` (`dailySummaryFacts`), `discovery/discovery-pipeline.ts` (global pause check)
- `apps/api/src/documents/document-storage.ts`, `documents.service.ts`, `docker-compose.yml`

### TL;DR for downstream agents

A new pg-boss job, `retention.daily`, runs in the existing worker at 03:00 `Africa/Lagos` with the singleton policy and `retryLimit: 0`, exactly like `discovery.daily`. Each run computes one creation-time bound from the run's WAT date, then deletes every due Application in transactions of at most 100. Each batch selects its rows with `FOR UPDATE SKIP LOCKED`, filters out in-flight and pending-decision rows in the same query, and calls one shared function, `deleteDetailsLocked`. That function is extracted from `RecordsService.deleteDetails`, so the manual endpoint and the job run the same deletes and the same column clears. They differ only in how they pick and refuse rows. Migration 0013 adds a nullable `application.details_deleted_by`, the `retention_run` table and one partial index. The number 0013 is already used on two unmerged branches, so the file is renamed to the next free number at merge time.

The one surprise in the code: the worker mounts the document volume **read-only** (`document-data:/data/documents:ro`, "the api writes them"). The worker therefore cannot delete files. This design keeps that boundary. The job deletes rows, and an hourly orphan-file sweep in the **api** process removes every file that no row references and that is older than 24 hours. Expired files are months old, so they go on the next sweep. The same sweep also covers PROPOSAL-4. Mounting the volume read-write in the worker is the documented fallback, if Security prefers it.

The API surface is additive: `MinimalRecord.deletedBy`, `ApplicationSummary.expiresOn` and a new `GET /v1/retention`. Logs and `retention_run` hold counts only.

- **Backend:** never write a second copy of the deletes. Both paths call `deleteDetailsLocked`.
- **DevOps:** the worker volume stays `:ro`. The api gets the sweep, and the migration name may change at merge.
- **Security:** review the sweep's path rules (it reuses `STORAGE_NAME` and `pathOf`) and the choice to keep the worker volume read-only.

### Core technical problem

The deletion already exists and is correct. The hard part is running an irreversible delete unattended, without ever being wrong about three things:

1. **Which rows are due.** The rule is a WAT calendar date with a 29 February rule. A UTC-versus-WAT or off-by-one-day mistake deletes a record a day early, and nobody can undo that.
2. **Which rows are busy.** A browser attempt, a document generation, a pending Candidate decision, or a concurrent manual delete may hold an Application.
3. **Whether manual and automatic deletion stay identical.** They must, today and after every future change to either path.

Everything else is plumbing: scheduling, counts, copy. The design therefore puts the date rule in one pure, exhaustively tested function pair, puts the busy rules in one shared constant set, and puts the deletes in one shared function.

### Architecture decision

**One more job in the existing modular monolith worker.** It uses one shared deletion module in `apps/api/src/records/` and one shared date module. This needs no new service, queue system or process. The worker already runs every scheduled job through pg-boss in `Africa/Lagos` with singleton queues, and `discovery.daily` is the template.

Alternatives ruled out:

- **Database-side `pg_cron` or a trigger.** It would duplicate the deletion in SQL and drift from `deleteDetails`. It also cannot reach files.
- **Running the job in the api process.** The api has no scheduler today, and the worker owns schedules.
- **A separate retention container.** One more thing to deploy and monitor, for a job that runs a few seconds a day.

The single exception to "worker only" is file removal. It stays in the api, the only process with write access to the document volume (see Files and orphan sweep).

### System context diagram

```mermaid
flowchart LR
  C[Candidate browser] -->|"GET /v1/retention, /v1/minimal-records, applications"| API
  C -->|"POST /v1/applications/delete-details"| API
  subgraph api[api process]
    API[RecordsService / RetentionController]
    SWEEP[DocumentSweep, hourly, advisory lock]
  end
  subgraph worker[worker process]
    RJ[RetentionJobs: retention.daily 03:00 WAT, singleton]
    NS[notification.daily-summary 21:00 WAT]
  end
  subgraph shared[shared modules, apps/api/src]
    DEL[records/details-deletion.ts: deleteDetailsLocked, BUSY rules]
    DATE[records/expiry-date.ts: expiryDate, dueCreatedBefore]
  end
  API --> DEL
  RJ --> DEL
  API --> DATE
  RJ --> DATE
  DEL --> PG[(Postgres: application, tailored_document, outcome, application_form_read, notification_outbox, submission_event, retention_run)]
  RJ -->|"insert/update retention_run"| PG
  NS -->|"read retention_run deleted_count for the day"| PG
  SWEEP -->|"read referenced names"| PG
  SWEEP -->|unlink| FS[(document-data volume: rw in api, ro in worker)]
  API -->|"manual delete: unlink after commit (unchanged)"| FS
  PGB[(pg-boss schema)] --- RJ
```

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Data store | Existing Postgres. New `retention_run` table and nullable `application.details_deleted_by` | Same database, same roles, same migrator | Easy (down migration) |
| Scheduling | pg-boss `retention.daily`, cron `0 3 * * *`, `tz: Africa/Lagos`, `policy: "singleton"`, `retryLimit: 0` | Same as `discovery.daily`. Singleton means one active run. No retry, because catch-up happens on the next run anyway | Easy |
| Sync vs async | Async worker job. The manual endpoint stays synchronous | Unattended rule versus a Candidate action | Easy |
| Shared deletion | Extract `deleteDetailsLocked(trx, rows, now, by)` from `deleteDetails`. Both callers lock first, then call it | E2.1: one code path. Callers keep their own refusal rules (409 versus skip) | Easy |
| Shared busy rules | `IN_FLIGHT`, `GENERATING` and a new `PENDING_DECISION` exported from `details-deletion.ts` | E3.5: the skip set equals the manual 409 set by construction. PENDING-2 toggles one constant | Easy |
| Date rule | Pure functions `expiryDate(createdAt)` and `dueCreatedBefore(runWatDate)` in `records/expiry-date.ts`. SQL compares `created_at < bound`, with no date maths in SQL | One implementation, property-tested. Not a stored generated column, so a PROPOSAL-1 change needs no migration | Easy |
| Locking | `FOR UPDATE SKIP LOCKED` on `application`, batch ≤ 100. Each batch transaction sets `transactionTimeouts(5_000, 30_000)` | E4.2 and E4.3. The lock bound stays under the statement bound, per QA-G5-2 | Easy |
| File removal | Hourly orphan sweep in the **api**: files matching `STORAGE_NAME`, not referenced by any `tailored_document`, mtime older than 24 h | The worker volume is `:ro` on purpose. One mechanism covers expiry files and PROPOSAL-4 orphans | Medium (moving file removal later is easy, but changing the worker mount needs Security) |
| Grace (PROPOSAL-5) | Grace end = date of the first `retention_run` row + 30 days. No config | Self-starting. It survives restarts, and dropping the table on rollback restarts the grace, which errs safe | Easy |
| Kill switch | Operator env `RETENTION_JOB_DISABLED=1` unschedules the job, like `DAILY_SUMMARY_ENABLED`. It is not a Candidate setting | An irreversible job needs an operator stop that does not need a deploy. PENDING-1 is about a Candidate setting, which is separate | Easy |
| Auth | Unchanged dashboard session for the new GET. The job has no HTTP surface | No new attack surface | Easy |
| Caching | None. `/v1/retention` is a handful of `count(*)` queries on an indexed column | Single-Candidate volume | Easy |
| Deployment unit | Same api and worker images. No new container | Operational simplicity | Easy |

### Data flow

**1. Daily run (worker, 03:00 WAT)**

1. pg-boss fires `retention.daily`. The singleton policy means a second fire while a run is active is dropped.
2. Read `control_state.global_paused`. If it is true, insert a `retention_run` row with outcome `skipped_global_paused`, log the counts line, and return (E3.3).
3. Compute `runDate` = today's WAT date from `CLOCK`. Compute grace end = (earliest `retention_run.wat_date`, or `runDate` if there is none) + 30 days. If `runDate < graceEnd`, insert a row with outcome `skipped_launch_grace` and the would-be-due count, then return (E4.6).
4. Insert a `retention_run` row with outcome `running` and `started_at`.
5. Compute `bound = dueCreatedBefore(runDate)`, an instant (see Job design). Run three unlocked counts for the report: due, in flight, and pending decision.
6. Batch loop (see Job design). Each batch selects ≤ 100 eligible ids `FOR UPDATE SKIP LOCKED`, calls `deleteDetailsLocked(trx, rows, now, "expiry")`, and commits. The file names it returns are counted as `files_released` and not unlinked, because the worker volume is read-only.
7. Update the `retention_run` row with `finished_at`, the outcome (`completed`, or `failed` when any batch failed or an unexpected error escaped) and all counts. Log one line of counts.

**2. File removal (api, hourly and at api start)**

`DocumentSweep` takes `pg_try_advisory_lock(<const>)`. It lists `documentStorageDir`, keeps names matching `STORAGE_NAME` with mtime older than 24 h, and removes each one that is not in `select pdf_storage_name, docx_storage_name from tailored_document`. A name is re-checked against the database right before its unlink, which closes the race with an in-progress generation. It logs counts only.

**3. Candidate reads (api)**

- `GET /v1/applications` and the Application detail endpoint: `expiresOn = effectiveExpiry(created_at, graceEnd)` while details exist, otherwise `null`.
- `GET /v1/minimal-records`: `deletedBy = details_deleted_by ?? "candidate"`.
- `GET /v1/retention`: due-in-30-days count and earliest date, waiting-for-decision count (E5.5), and the latest run's date, outcome and deleted count.
- Daily summary (21:00 WAT): `dailySummaryFacts(day)` adds `sum(deleted_count) from retention_run where wat_date = day`. The line renders only when the sum is greater than 0 (E5.4). The summary renders at send time, so a 03:00 run is always before that day's 21:00 summary.

### Job design

**Module.** New `apps/api/src/worker/retention-jobs.ts` (`RetentionJobs`, `OnApplicationBootstrap`), registered in `WorkerModule.providers` after `JobQueue`. Bootstrap does three things:

- `createQueue("retention.daily", { policy: "singleton", retryLimit: 0 })`
- if `RETENTION_JOB_DISABLED === "1"`, `unschedule`; otherwise `schedule("retention.daily", "0 3 * * *", null, { tz: "Africa/Lagos" })`
- `work(..., { batchSize: 1 }, ...)`

The run logic lives in `apps/api/src/records/retention-run.ts` (`RetentionRunner`). It injects `DATABASE` and `CLOCK` and has no Nest HTTP dependency, so integration tests drive it directly, as they drive `DiscoveryJobs.runDiscovery`.

**Date rule (E1).** `records/expiry-date.ts` exports:

- `watDate(instant): LocalDate`, which is UTC+1, fixed.
- `expiryDate(createdAt): LocalDate`, the WAT creation date with the year + 1. If the result does not exist (29 Feb into a non-leap year), it becomes 28 Feb under PROPOSAL-1. The alternative is a one-line switch to 1 Mar.
- `isDue(createdAt, runDate)`, which is `expiryDate(createdAt) <= runDate`.
- `dueCreatedBefore(runDate): Instant`. This is the exclusive upper bound on `created_at`: 00:00 WAT of the day after the latest creation date that is due on `runDate`. Under PROPOSAL-1, when `runDate` is 28 Feb and the previous year is a leap year, the latest due creation date is 29 Feb of the previous year. Otherwise it is `runDate` with year − 1 (clamped to 28 Feb). Under the 1 March alternative, the clamp is the only change.
- `effectiveExpiry(createdAt, graceEnd) = max(expiryDate(createdAt), graceEnd)`, for display and for the 30-day window.

A property test asserts `isDue(c, d) === (c < dueCreatedBefore(d))` for every 30-minute instant `c` across 2023 to 2029 and every run date `d` across the same range. This is the guard against a day-early delete. SQL never does date maths. It compares `created_at` to one bound parameter.

**Batch loop (E3.2, E3.5 to E3.7, E4.1 to E4.5).** Each iteration is one transaction:

```sql
-- after: set local lock_timeout = 5000, statement_timeout = 30000 (transactionTimeouts helper)
select id, state, submission_state
from application
where details_deleted_at is null
  and created_at < $bound
  and state <> 'generating'
  and (submission_state is null or submission_state not in ('submit_claimed','submitting'))
  and (submission_state is null or submission_state not in ($PENDING_DECISION))   -- omitted if PENDING-2 = delete anyway
  and (sample_state is distinct from 'awaiting_review')                            -- likewise
  and id <> all($failedThisRun)
order by created_at, id
limit 100
for update skip locked
```

Postgres re-evaluates the `WHERE` clause on the locked row version (READ COMMITTED), so a row that changed state after the snapshot is not returned. `deleteDetailsLocked` asserts the busy rules again anyway. A violation throws, and the batch fails and rolls back.

Error handling:

- **Batch fails.** Any error rolls back that batch only: a timeout, a 55P03 lock wait on a child table such as an outbox row held by the sender, or a 57014. Its ids go into `failedThisRun` and `failed_count` is incremented. The ids are logged at warn level (E6.3, the only place UUIDs appear), and the loop continues.
- **Loop end.** The loop ends when a batch returns fewer than 100 rows. A hard cap of 200 iterations (20,000 Applications) stops a runaway loop, and the run is then marked `failed`.
- **Locked rows.** After the loop, `skipped_locked` = (eligible-and-due count now) − `failed_count`. These are rows another transaction held. They stay due for tomorrow.

**Statement timeout.** The worker pool sets 60 s per statement. Each batch statement is an `IN` list of ≤ 100 ids against `application_id` columns, at single-Candidate volume (hundreds of Applications a year). The tighter local 30 s / 5 s bounds keep the QA-G5-2 invariant (lock < statement) and are checked by the existing `transaction-timeouts.spec.ts` rule, because the job sets them only through `transactionTimeouts`. Backend must confirm that `submission_event.application_id` and `application_form_read.application_id` are indexed. Only `tailored_document`, `notification_outbox` (partial) and `outcome` have an index visible in 0001 to 0012. If they are not indexed, 0013 adds `submission_event (application_id)` and `application_form_read (application_id)`, unless they are primary keys.

**Catch-up.** pg-boss does not replay missed cron fires. It does not need to: every run deletes everything with `created_at < bound`, so the first run after downtime, a pause or a skip clears the backlog (E3.2, E3.3). No run at worker bootstrap is needed. One is deferred.

**Idempotency.** Every query is guarded by `details_deleted_at is null`, so a second run on the same day deletes nothing and records `due 0`. `retention_run` has no unique key on `wat_date`, so each run gets its own row (E6.2).

**Interaction with other jobs.** 03:00 does not overlap the 08:00 discovery, the 09:00 submission or the 21:00 summary. `notification.send` and `spend.tick` run every minute. The sender may hold an outbox row lock, and that shows up as a failed batch retried tomorrow. A submission claim on a due-but-queued Application is excluded by `PENDING_DECISION`, or, if PENDING-2 is "delete anyway", by the claim's own check of `details_deleted_at`, which already guards against manual deletes.

### Shared deletion code path

New file `apps/api/src/records/details-deletion.ts`:

```ts
export const IN_FLIGHT = ["submit_claimed", "submitting"] as const      // moved from records.service.ts
export const GENERATING = "generating"                                   // moved
export const PENDING_DECISION = ["uncertain", "blocked", "queued"] as const   // PENDING-2 = skip; [] if delete anyway
export const PENDING_SAMPLE = "awaiting_review"                          // PENDING-2 likewise
export type DeletedBy = "candidate" | "expiry"
export type LockedRow = { id: string; state: string; submission_state: string | null }
export function isBusy(row: LockedRow): boolean                          // GENERATING or IN_FLIGHT
/** Rows MUST already be locked FOR UPDATE by the caller in `trx` and have details_deleted_at null. */
export async function deleteDetailsLocked(trx, rows: LockedRow[], now: Date, by: DeletedBy): Promise<{ deletedIds: string[]; fileNames: string[] }>
```

The body is lines 89 to 125 of today's `deleteDetails`, moved verbatim: latest Outcome, the five deletes, and the per-row update. It adds `details_deleted_by: by` to the update and keeps the busy assertion.

`RecordsService.deleteDetails` keeps its contract unchanged: dedupe, lock all `FOR UPDATE`, 404 on unknown ids, 409 if any live row `isBusy`, filter live rows, then `deleteDetailsLocked(..., "candidate")`, then `removeDocumentFiles` after commit. Its existing tests in `records.int-spec.ts` must pass untouched, apart from retiring the `@r5` "kept until the Candidate deletes them" test, which the Gherkin handoff covers.

Manual deletion does **not** skip `PENDING_DECISION` states today, and it keeps that behaviour. The Candidate deciding to delete is a decision. The pending-decision filter belongs to the job's selection query only.

**Guard against drift.** A unit test asserts that `records.service.ts` and `retention-run.ts` contain no `deleteFrom(` on the five detail tables and no `.set({ ... role_title: null` (a source scan, like `transaction-timeouts.spec.ts`). E2.6 adds the behavioural equivalence test.

### Migration 0013

Provisional file `apps/api/src/db/migrations/0013-retention.ts`.

```sql
alter table application add column details_deleted_by text
  check (details_deleted_by in ('candidate', 'expiry'));
update application set details_deleted_by = 'candidate' where details_deleted_at is not null;

create table retention_run (
  id uuid primary key,
  wat_date date not null,
  started_at timestamptz not null,
  finished_at timestamptz,
  outcome text not null check (outcome in ('running','completed','skipped_global_paused','skipped_launch_grace','failed')),
  due_count integer not null default 0 check (due_count >= 0),
  deleted_count integer not null default 0 check (deleted_count >= 0),
  skipped_in_flight integer not null default 0,
  skipped_pending_decision integer not null default 0,
  skipped_locked integer not null default 0,
  failed_count integer not null default 0,
  files_released integer not null default 0
);
create index retention_run_wat_date_idx on retention_run (wat_date desc, started_at desc);
create index application_live_created_idx on application (created_at) where details_deleted_at is null;
-- plus application_id indexes on submission_event / application_form_read if Backend finds them missing
```

Down: drop the indexes, the table and the column.

- **No pairing constraint** (`details_deleted_at is null) = (details_deleted_by is null)`) on purpose. During a rollback, or the short window between the migration and the new api starting, the old `deleteDetails` sets `details_deleted_at` without `_by`. A constraint would turn those manual deletes into 500s. Readers map `null` to `"candidate"`, which is true for every writer except the new job.
- `retention_run` has no career-data column by construction (E6.2). The runtime role gets its privileges from the existing default privileges in `database-roles.ts`.
- Add `RetentionRunTable` to `schema.ts` and `details_deleted_by` to `ApplicationTable`.

**Renumbering risk (HARD, process).** `migrations/index.ts` on main ends at `0012-job-criteria`. Unmerged branches already use the next numbers:

- `feat/epic-0003-landing`: `0013-access-request`
- `feat/epic-0005-stack-posts` and `feat/epic-0005-follow-ups`: `0013-stack-posts`
- `epic-0002/slice-a0-a1`: `0014-multi-candidate`, `0015-row-level-security`, `0016-owner-preferences`

The Kysely `Migrator` runs with the default `allowUnorderedMigrations: false`. If a database has applied a later-sorting name, a new name that sorts before it makes `migrateToLatest` fail ("corrupted migrations"). For example, `0013-retention` sorts before an applied `0013-stack-posts`. The api and worker then refuse to start. Rules:

1. Whichever branch merges second renames its migration to the next free number at merge time. Update the key in `index.ts` and the filename together.
2. Never apply a branch migration to the shared live `eve` database before it is on main.
3. Add a guard test, if none exists, that `index.ts` keys have strictly increasing, unique four-digit prefixes.
4. The migration has no hard-coded self-references, so a rename is mechanical. The Backend report must state the final number.

### Files and orphan sweep

**Finding.** `docker-compose.yml` mounts `document-data:/data/documents:ro` in the worker ("Tailored Documents to upload (read-only here; the api writes them)"). `rm` from the worker fails with `EROFS`. Calling `removeDocumentFiles` from the job would log a warning for every file and leave every file behind.

**Decision (HARD, Security sign-off).** Keep the worker read-only. File removal for expiry happens in the api:

- `apps/api/src/documents/document-sweep.ts`, `DocumentSweep` (`OnApplicationBootstrap` + `setInterval` hourly, `unref()`), registered in `DocumentsModule` in the api only. It runs once 60 s after api start, then hourly.
- Single-flight across api instances with `pg_try_advisory_lock`. Only one api runs today.
- Algorithm: `readdir(documentStorageDir)`. Keep entries that match `STORAGE_NAME`, are regular files (`lstat`, never follow symlinks) and have `mtime < now − 24h`. Read the referenced set from `tailored_document`. For each unreferenced name, run a single-name `exists` re-check, then `removeDocumentFile` (the existing `pathOf` root check). Names that do not match `STORAGE_NAME` are counted and left alone, never deleted.
- The 24-hour age protects a generation that has written files but not yet committed its rows (`documents.service.ts` writes files before `recordDocuments`). Expiry files are as old as their Application (≥ 12 months), so they are removed on the first sweep after the run, normally before 04:00 WAT.
- Logs carry counts only (`scanned`, `removed`, `failed`, `ignored`) and an error `code` on failure. They carry no names.

**Effect on PRD E4.4 and E6.2.** "Files removed after the batch commits" becomes "files released by the batch, removed by the next api sweep, within an hour". The `retention_run` count "files not removed" becomes `files_released`, the number of file names whose rows the run deleted. Sweep failures appear in api logs. This is a non-blocking deviation for the PM to confirm, routed to Backend and Gherkin.

The manual path is unchanged: the api still unlinks right after commit. The sweep is the safety net for its failures too.

**Fallback (if Security prefers).** Mount the volume `rw` in the worker and call the same `removeFiles` after each batch commit. The rest of the design is unchanged. The cost is that a compromised worker could replace a Tailored Document before upload. Stored `pdf_sha256` and `docx_sha256` would detect that only if the upload path checks them.

### API surface (proposed; Backend owns the final contract)

All changes are additive under `packages/contracts`, with no new `ApiErrorCode` (E5.6).

- `minimalRecordSchema` adds `deletedBy: z.enum(["candidate", "expiry"])`, mapped from `details_deleted_by ?? "candidate"`.
- `applicationSummarySchema` (and therefore `applicationDetailSchema`) adds `expiresOn: z.iso.date().nullable()`. This is `effectiveExpiry(created_at, graceEnd)` as `YYYY-MM-DD` while `details_deleted_at` is null, otherwise `null`. It is computed in TS in the existing mappers, not stored.
- New `GET /v1/retention` (`RETENTION_PATH`), `retentionResponseSchema`:

```ts
{
  rule: { months: 12 },                         // fixed; lets copy avoid hard-coding
  dueNext30Days: { count: number, earliestOn: string | null },   // live, not pending-decision, effectiveExpiry in [today, today+30]
  overdueDue: { count: number },                // live, not busy, effectiveExpiry < today (normally 0; >0 means a run is behind or locked)
  waitingForDecision: { count: number },        // E5.5: PENDING_DECISION/sample awaiting review and effectiveExpiry <= today-30; always 0 if PENDING-2 = delete anyway
  graceEndsOn: string | null,                   // set while today < graceEnd
  lastRun: { watDate: string, outcome: "completed" | "skipped_global_paused" | "skipped_launch_grace" | "failed", deletedCount: number } | null,
  lastFailure: { watDate: string } | null       // E6.4: the latest failed run with no later completed run; a 'running' row older than 1 h counts as failed
}
```

**Why a new endpoint.** `/v1/minimal-records` is a list capped at 500 that the page already paginates and invalidates on delete. `/v1/ai-provider` is another domain. A separate small resource keeps the privacy page queries independent. It is invalidated after `delete-details` so the counts move.

The E5.5 "filtered list" link needs a filter on the Applications list (for example `?waiting=retention`). Backend and Designer decide whether to reuse an existing state filter instead.

`dueNext30Days` uses the same `dueCreatedBefore` maths through `effectiveExpiry`, so the page and the job never disagree about a date.

### Observability

Without career data (E6.2, E6.3):

- **`retention_run`** is the audit record: counts, outcome and timestamps only. It holds no ids, so it has no foreign key to `application` and no stale reference after `clearMinimalRecord`.
- **Worker log, one line per run, info level:** `Retention 2026-10-22: completed, due 4, deleted 3, in flight 0, pending decision 1, locked 0, failed 0, files released 6`. A skipped run logs only its reason. On a failed batch, a warn line carries the batch's Application UUIDs and the error `code` or `name`, never the message (the message can carry SQL parameters). This matches `createDatabase` and `removeDocumentFiles`.
- **Api sweep log, one line per sweep that removed or failed anything:** counts only.
- **Candidate-visible:** `lastFailure` on `/privacy` (E6.4) and the daily summary count line (E5.4).
- **Health:** `WorkerHeartbeat` is unchanged. A missing run is visible because `lastRun.watDate` falls behind today. Alerting is deferred.

### Rollback

- **Code rollback (worker and api images).** The old worker does not know `retention.daily`. The pg-boss schedule row stays and fires daily into a queue with no worker, and pg-boss expires those jobs. That is harmless. Prefer `RETENTION_JOB_DISABLED=1` first. It unschedules without a deploy and is the first response to any doubt. The old api ignores `details_deleted_by` and the sweep stops. Old manual deletes write `details_deleted_by = null`, which readers show as "candidate" (true).
- **Schema rollback.** The down migration drops `retention_run`, the index and `details_deleted_by`. It loses only the "who deleted" marker and the run history. Dropping `retention_run` also resets the launch grace, so a later re-enable gets another 30 days, which errs safe.
- **Data rollback: none.** Deleted details and files cannot be restored by this system. The PRD makes "no undo" explicit. The mitigations are the 30-day grace with the due list visible, the kill switch, and the property-tested date bound. Whether Postgres volume backups exist is outside this repo. DevOps should state it in the release notes, because a backup restore is the only recovery from a wrong mass delete.
- **Rollout order.** Migrate, then api (sweep and fields), then worker (job). With the grace, the first real deletion happens 30 days after the first run.

### Test strategy

Test-first, per slice conventions. Integration tests run against real Postgres, as `records.int-spec.ts` does.

1. **Unit, `expiry-date.spec.ts`** (E1.7): the E1.2 to E1.5 examples; 29 Feb into a leap and a non-leap following year (2024-02-29 → 2025-02-28; 2028-02-29 → 2029-02-28); `2025-12-31T23:30Z` (WAT 1 Jan 2026 → 2027-01-01); a 00:00 WAT boundary instant; the property test `isDue ⇔ created_at < dueCreatedBefore` over 2023 to 2029; `effectiveExpiry` with grace.
2. **Unit, `details-deletion.spec.ts`:** a source scan proving no other file deletes the five detail tables or clears the detail columns. `isBusy` matches the old manual 409 set.
3. **Integration, `records.int-spec.ts` (existing):** all current deleteDetails tests pass unchanged. New: manual delete writes `details_deleted_by = 'candidate'`, and `GET /v1/minimal-records` returns `deletedBy`.
4. **Integration, `retention.int-spec.ts` (new)**, driving `RetentionRunner.run()` with a fixed `CLOCK`:
   - **E2.6 equivalence:** two identical fixture Applications (documents, form read, Outcomes with excerpt, outbox rows, submission events, every detail column set). Delete one manually and one by the job. Compare a full row dump of every table, excluding `id`, `details_deleted_at` and `details_deleted_by`, plus the sets of file names released.
   - Due and not-due on either side of the WAT boundary (2026-10-19 kept, 2026-10-20 deleted, 2026-10-21 deleted).
   - Catch-up after skipped days. Global pause: nothing deleted, a `skipped_global_paused` row, then catch-up after unpause. A cost pause does not stop the run.
   - In flight (`generating`, `submit_claimed`, `submitting`) skipped and counted. Each pending-decision state skipped and counted, deleted on the first run after it leaves the state. Parameterise over `PENDING_DECISION` so the "delete anyway" answer is one fixture change.
   - **SKIP LOCKED:** hold a row `FOR UPDATE` in another connection, run the job, and assert that row is skipped and counted `locked` while the rest are deleted. Reuse the `untilLockWait` helper pattern from CR7-02.
   - A concurrent manual delete is not double-counted.
   - **Batching:** 250 due, giving 3 batches and 250 deleted. A forced failure in batch 2 (for example, a trigger raising for one id) leaves batches 1 and 3 committed, batch 2 untouched, `failed_count = 100` and outcome `failed`.
   - Running twice on the same day deletes nothing the second time.
   - Launch grace: first run, then nothing deleted until +30 days, then the backlog goes.
   - After automatic deletion, recording an Outcome is 409, generation and submission are refused, and the requisition key still blocks a second Application (E2.4, E2.5).
   - **No career data:** a log capture asserts that no company, role, URL or requisition substring appears in info logs, and `retention_run` has no text columns other than `outcome`.
5. **Integration, `document-sweep.int-spec.ts` (new):** referenced files are kept. Unreferenced files older than 24 h are removed. Unreferenced files younger than 24 h are kept. Non-matching names and symlinks are left alone. A file that becomes referenced between the list and the unlink is kept. Two concurrent sweeps make one removal pass (advisory lock).
6. **Integration, daily summary:** a day with `deleted_count` 3 renders one count line; a day with 0 renders none.
7. **Contract tests** for `deletedBy`, `expiresOn` and `retentionResponseSchema`. **Web:** Frontend tests per the design spec.
8. **Migration test:** 0013 up then down then up on a database with manual-deleted rows (backfill gives `'candidate'`). The ordering guard test from the renumbering rules.

### Scalability and constraints

The design targets one Candidate, with hundreds of Applications a year and at most 2 files each. A run is a few batches and well under a second. It degrades in three places:

- **About 20,000 due rows in one run.** The iteration cap (200 × 100) marks the run failed and continues the next day. This is only plausible with multi-Candidate tenancy.
- **The sweep's `readdir` and full referenced-name set.** These are fine to about 100k files. Beyond that, compare in pages, or move to a removal-queue table.
- **The single 03:00 window across Candidates under EPIC-0002.** Run per Candidate through `CandidateJobRunner` (PRD assumption). The shared function takes a scoped `trx`, so ADR 0009's scoped path drops in.

At 10× there is no change. At 1,000× (multi-tenant), do per-tenant runs and the sweep change above.

### Hard-to-reverse decisions

1. **Turning the job on deletes data irreversibly.** This is the reason for the 30-day grace computed from the first run, the operator kill switch, and the property-tested bound. The PRD requires the job, so we still make the call.
2. **The 29 Feb rule (PROPOSAL-1).** Once a 29 Feb record is deleted on 28 Feb, a later switch to 1 Mar cannot bring it back. The code makes the switch one line, and the first real 29 Feb case is 2028-02-29 → 2029-02-28. There is time to change it before it matters.
3. **Keeping the worker volume read-only and putting file removal in the api.** This is easy to undo in code, but it sets a security boundary. Security must approve it, or approve the rw fallback, before build.
4. **`retention_run` as the grace anchor.** Deleting the table resets the grace. That is acceptable and errs safe.
5. **The migration number.** It is permanent once applied to `eve`. Renumber at merge, never after.

### Risks

| ID | Risk | Likelihood / impact | Mitigation |
|---|---|---|---|
| R1 | A WAT/UTC or leap-day error deletes a record a day early | Low / High, irreversible | Single pure bound function; property test over 6 years of 30-minute instants; no date maths in SQL |
| R2 | Manual and automatic paths drift | Medium / High | One `deleteDetailsLocked`; source-scan test; E2.6 equivalence test |
| R3 | The worker `:ro` mount means files are never removed if someone "fixes" the job to unlink | High if unnoticed / Medium (career data left on disk) | Api sweep; `files_released` count; DevOps note; sweep integration test |
| R4 | Migration 0013 name collides with 0013-access-request or 0013-stack-posts and blocks startup | High / High (api and worker refuse to start) | Renumber at merge; ordering guard test; never apply branch migrations to `eve` |
| R5 | An outbox row lock held by `notification.send` fails a batch nightly | Low / Low | Failed batch is isolated and retried tomorrow; `lock_timeout` 5 s |
| R6 | A pending-decision record waits forever (PENDING-2 = skip) | Medium / Medium (retention beyond 12 months) | `waitingForDecision` on `/privacy`; the E5.5 link |
| R7 | The sweep deletes a file a generation just wrote | Low / Medium | 24 h age gate; exists re-check before unlink |
| R8 | A long global pause holds records past 12 months (PROPOSAL-3) | Medium / Low | Expected; catch-up on unpause; `overdueDue` count visible |
| R9 | No database backup exists, so a wrong mass delete is unrecoverable | Unknown / High | Grace and kill switch; DevOps states the backup status in release notes |
| R10 | A crashed run leaves a `running` row | Low / Low | The read model treats a `running` row older than 1 h as failed; the next run proceeds (singleton is per active job, not per row) |

### What this design defers

- A run at worker bootstrap when today's run is missing. Catch-up the next day suffices.
- Alerting on missed or failed runs beyond `/privacy` and the logs.
- Pruning `retention_run`. It is about 365 tiny rows a year.
- A file-removal queue table, which the api sweep replaces at this scale.
- Persisted submission evidence files. They live on `tmpfs` today. If they are persisted, they must join `deleteDetailsLocked`'s file list and the sweep.
- Job Posting, Eligibility and Match rows (PENDING-3, recommended no). Revisit both paths together, in `deleteDetailsLocked`.
- Multi-Candidate scheduling (EPIC-0002), beyond keeping the function `trx`-scoped.

### Open items

The PRD's PENDING items stay open. The design is cheap for both answers:

- **PENDING-1 (always on, or a Candidate setting).** Built as always on. If the Candidate wants a setting: add `control_state.retention_enabled boolean not null default true` to 0013, check it in step 2 like the global pause with outcome `skipped_disabled`, and add a toggle endpoint plus copy. About half a day. The operator env kill switch exists either way and is not a Candidate setting.
- **PENDING-2 (skip pending decisions, or delete anyway).** `PENDING_DECISION` and `PENDING_SAMPLE` are constants used in one query and in the `/v1/retention` counts. "Delete anyway" sets them to empty. `waitingForDecision` is then always 0 and the E5.5 UI hides. The integration tests are parameterised over the constant.
- **PENDING-3.** Not built (matches manual deletion).
- **PROPOSAL-1 to PROPOSAL-7** are adopted as written. The deviations, for the PM to confirm (non-blocking):
  - E4.4 and E6.2: file removal moves to the api sweep, and "files not removed" becomes `files_released`.
  - New run outcome `skipped_launch_grace`, and run outcome `running` while in progress.
  - New `overdueDue` and `graceEndsOn` fields.

### Blockers

- No blocker for the spec.
- `BLOCKER[security]` (before build, not before Backend spec): approve keeping the worker document volume `:ro` with removal in an api sweep, or approve the `rw` fallback.
- Build stays blocked on the Candidate's PENDING-1 and PENDING-2 answers, per the PRD.
- Handoffs:
  - **PM:** confirm the E4.4 and E6.2 deviations above.
  - **Gherkin:** file removal is "within an hour after the run", not "after the batch commits". Add scenarios for `skipped_launch_grace` and the sweep's 24-hour rule.
  - **Backend:** final migration number at merge; verify `application_id` indexes on `submission_event` and `application_form_read`.
  - **DevOps:** worker mount unchanged; `RETENTION_JOB_DISABLED` env; backup status in the release notes.
