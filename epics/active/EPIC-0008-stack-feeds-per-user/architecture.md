# EPIC-0008 Stack posts Alert feeds per Candidate: architecture

> **r1 (merge of `origin/main` `a16ccdc`, 2026-10-28).** EPIC-0002 A2 merged first (migrations 0022 and 0023, contract v1.21.0). Renumbered per D19: migration **0024**, contract **v1.22.0**; all references below updated (the original numbering was 0022 / v1.21.0). As this document anticipated, the policy now copies `stack_post`'s as it stands on `main` after A2's `0022-candidate-binding`: `candidate_id = (select public.bound_candidate()) and candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid`, and the copy step calls `public.bind_candidate(operator)` alongside the `set_config`. The SQL block below shows the pre-A2 text.

Inputs: `prd.md`, `overnight-decisions.md` (OD-1 to OD-7, OD-D1 to OD-D8, GH-1 to GH-6, OD-C1 to OD-C6), `gherkin/` (all seven features and the README's Architect notes), `design-spec.md` (S1 to S4, read-only feed list for Candidates with legacy feeds), `copy-deck.md`, EPIC-0007 `architecture.r2.md` ("Hiring feed verification (r2)"), ADR 0009 (tenancy) and ADR 0012 (path-restricted Alert feed client). The design mirrors EPIC-0007 Phase 3 wherever it can. New architect decisions are AR-1 to AR-10, appended as provisional to `overnight-decisions.md`.

### Code facts checked (`origin/main` `d5dbf1b`)

Since `d0ac0b4`, `d5dbf1b` (EPIC-0007 hardening, contracts v1.20.1, CI) changed nothing under `apps/api/src/stack-posts/`, `apps/api/src/db/` or the notification repository (`git diff --quiet`). It changed `worker/stack-posts-jobs.ts` (a `CLOCK` and `SCHEDULED_READ_WARN_AFTER_MS` overrun warning, SEC-P3-02), `email-content.ts` (the Hiring fields of `StackPostsSection` are now required) and `stackPostSchema.canonicalUrl` (LinkedIn prefix). All three are compatible with this design. Line numbers below are on `d5dbf1b`.

| Fact | Where |
|---|---|
| `alert_feed_verification` is a `singleton boolean` primary-key table with no `candidate_id` and no RLS. It is listed in `SHARED_TABLES` in the RLS catalog test. | `0013-stack-posts.ts:20`; `test/row-level-security.int-spec.ts:36` |
| The app reads it in four places: `verificationIn()` (used by `GET alert-feeds`, the registration pre-check and the reader), the `FOR UPDATE` re-check in `insertFeedWithPosts`, the upsert in `saveVerification`, and the summary gate. | `stack-posts.repository.ts:104, 109-122, 186, 323-329`; `stack-posts-summary.ts:129` |
| `isOperator()` is checked three times on the PUT path: controller (before validation), service, and repository (inside the write transaction). No other module calls `StackPostsRepository.isOperator`. `discovery.repository.ts` and `notification.repository.ts` have their own Operator checks. | `stack-posts.controller.ts:53`; `stack-posts.service.ts:80-89`; `stack-posts.repository.ts:94-97, 115-116` |
| Registration already takes `takeFeedRegistrationLock` (`pg_advisory_xact_lock(72_007_001, hashtext(candidate_id))`) first, then `alert_feed_verification FOR UPDATE`. Hiring takes the same advisory lock, then a plain read of its own row. | `stack-posts.repository.ts:74-79, 183-186`; `hiring-posts.repository.ts:113-117` |
| The scheduled Stack posts read runs in `tenant.asOperator`. The Hiring read runs in `tenant.eachCandidate`, skips non-`active` Candidates, and gives each Candidate its own try/catch. A Stack posts failure is rethrown to pg-boss after the Hiring reads. A run longer than 6 hours logs one warning with the elapsed minutes and `hiring.length` as the Candidate count. | `worker/stack-posts-jobs.ts:61-118` |
| The queue is `createQueue(…, { policy: "singleton", retryLimit: 0 })` with `boss.schedule(cron, tz)` and `work({ batchSize: 1 })`. No application code calls `boss.send` on it. pg-boss 12.38's cron timekeeper files each occurrence with `singletonKey = occurrenceKey(name, key)` and a 60 s `singleton_on` slot, under the unique index `job_i4 (name, singleton_on, singleton_key)`. The singleton policy's unique index `job_i2` allows at most one `active` job per queue. | `stack-posts-jobs.ts:53-56`; `pg-boss/dist/timekeeper.js:46, 487-520`; `plans.js:1242, 1248` |
| The summary computes `verified` from the shared row and `hiringVerified` from the summary Candidate's own row, in one `CandidateTx` under the window lock. | `stack-posts-summary.ts:128-133` |
| `hiring_feed_verification` columns: `candidate_id uuid primary key references candidate(id) on delete cascade`, `verified_on date not null`, `verification_basis text not null check (char_length between 1 and 500)`, `updated_at timestamptz not null`. Policy text: `candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid` for `using` and `with check`, copied from 0017's `stack_post_candidate`. No later migration changed that policy. | `0021-hiring-posts.ts:30, 86-99` |
| `migrate-and-grant` grants `select, insert, update, delete on all tables in schema public` to the runtime role on every migrate run. It revokes only the Kysely bookkeeping tables. | `database-roles.ts:112-124` |
| Compose starts `api` and `worker` only after `migrate` completes (`service_completed_successfully`). Both refuse to start unless every name in `SCHEMA_MARKERS` is in `migration_marker`. The README deploy is `docker compose up --build`. | `docker-compose.yml:56-70, 103-105, 157-159`; `database.module.ts:47-56`; `README.md:19-22` |
| The e2e support helpers seed and delete the shared row directly (`setSharedVerification`, `sharedVerificationExists`, `clearAlertFeedVerification`), and three Hiring e2e specs use them. | `apps/e2e/support/hiring-feeds-db.ts:35, 70-78`; `apps/e2e/support/hiring-db.ts:90-91` |
| The FORCE RLS policy binds the migration owner role too. 0018 writes the owner's rows by setting `eve.candidate_id` to the Operator for one transaction. | `0018-owner-preferences.ts:23-25, 100-118` |
| `candidate_one_operator` is a unique partial index, so there is at most one Operator. 0016 always inserts one. | `0016-multi-candidate.ts:154, 163-171` |

### Core technical problem

The data change is small: one shared row becomes one row per Candidate. The real risk is in the cut-over and the scheduler. (1) The Operator's live feeds must keep being read across a deploy that changes which row gates them. The deploy may overlap a scheduled run, and a code rollback must still find a usable record. (2) The Stack posts read moves from one scope to a loop over every active Candidate. One Candidate's failure must never stop another Candidate's read or any Hiring read, and the loop must not double a scheduled read during the deploy. Everything else, meaning the route, the summary gate and the lock, is the EPIC-0007 Phase 3 pattern applied to a second list.

### Architecture decision

This stays inside the existing modular monolith (ADR 0004): one new Candidate-data table under forced RLS (ADR 0009), and changes only inside `apps/api/src/stack-posts/` and `apps/api/src/worker/stack-posts-jobs.ts`. The Stack posts module stays the only writer of its tables, behind the ADR 0012 path-restricted client. I mirror `hiring_feed_verification` exactly instead of generalising. One `feed_verification(candidate_id, list)` table is ruled out (OD-4): it would rewrite EPIC-0007's migration, repository and tests for no user-visible gain. Columns on `candidate` (identity table, no RLS) or on `job_criteria` (versioned matching criteria) are ruled out for the reasons in EPIC-0007 architecture.r2. Dropping the shared table now is ruled out (OD-3), because it would make a code rollback lose the Operator's record.

### System context diagram

```
            Candidate (Operator or invitee), signed-in dashboard
                         │  session + CSRF
                         ▼
┌──────────────────────── apps/api (NestJS/Fastify) ───────────────────────────┐
│ StackPostsController                                                         │
│   GET  /v1/stack-posts/alert-feeds          ─┐                               │
│   PUT  /v1/stack-posts/alert-feeds/verification  (no role check, AR-3)       │
│   POST /v1/stack-posts/alert-feeds          ─┤                               │
│   DELETE /v1/stack-posts/alert-feeds/:id    ─┤                               │
│ StackPostsService ── StackPostsRepository (only writer) ─────────────┐       │
│                         │ CandidateTx (eve.candidate_id = session)   │       │
└─────────────────────────┼────────────────────────────────────────────┼───────┘
                          ▼                                            │
┌──────────────────────── Postgres (single store) ─────────────────────┼───────┐
│ alert_feed_candidate_verification  (NEW, Candidate data, forced RLS) ◄┘       │
│ alert_feed / stack_post / stack_post_run  (Candidate data, unchanged)         │
│ hiring_feed_verification / hiring_*  (EPIC-0007, unchanged)                   │
│ alert_feed_verification  (legacy shared row: kept, unread, unwritten, AR-5)   │
│ control_state (global pause, shared read)                                     │
└───────────────────────────────▲───────────────────────────────────────────────┘
                                │ CandidateTx per Candidate
┌──────────────────────── apps/worker (pg-boss) ────────────────────────────────┐
│ stack-posts.read  (singleton, retryLimit 0, cron 02/08/14/20 WAT)             │
│   1. tenant.eachCandidate → active? → StackPostsReader.runRead()   (AR-6)     │
│   2. tenant.eachCandidate → active? → HiringPostsReader.runRead()  (unchanged)│
│ notification jobs (Operator scope) → StackPostsSummaryReader       (AR-7)     │
└──────────────┬────────────────────────────────────────────────────────────────┘
               │ GET only, ADR 0012 allowlist
               ▼
     https://www.google.com/alerts/feeds/{n}/{n}
```

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Data store | One new table `alert_feed_candidate_verification` in the existing Postgres (AR-1) | Same columns and checks as `hiring_feed_verification`. One writer, forced RLS, cascade on Candidate deletion. | Hard (schema in production) |
| Migration | `0024-alert-feed-candidate-verification`: create, enable and force RLS, add a policy, and copy the shared row into the Operator's row only when exactly one Operator and the shared row exist (OD-1, AR-2) | Keeps the owner's live feeds read with no action from them. No invitee gets a copy (OD-2). | Easy before release (`down`); hard after Candidates save rows |
| Legacy shared table | Kept unchanged. No app code reads or writes it. Removed from the Kysely `Database` type. The runtime grant is **not** revoked (AR-5). | Rollback path A needs the old code to read and write it. `migrate-and-grant` re-grants every table on each run, so a revoke in a migration would be undone anyway. | Easy |
| Route | Same path and body. Every Candidate may save their own row. 200 `AlertFeedsResponse`. All three `isOperator` checks are removed (AR-3). | D12 and D15. The web already renders Record and Update. No contract shape change (OD-5). | Easy |
| Contract version | v1.22.0, doc-only (no schema change): `PUT alert-feeds/verification` opens to every Candidate for their own row, and `GET alert-feeds` `verification` is the caller's own row (AR-9) | Behaviour of a documented route changes, so the change is visible in the version history. | Easy |
| Registration lock | Keep the per-Candidate advisory lock as the only lock. Drop `alert_feed_verification FOR UPDATE`. Re-check by a plain read of the caller's own row (AR-4). | Same as Hiring. Registrations of different Candidates stop serialising. No route deletes a record, so a plain read is enough. | Easy |
| Sync vs async | Unchanged: request/response for routes, one pg-boss singleton job for reads | No new moving parts | Easy |
| Scheduled read | Stack posts loop over `eachCandidate`, then the Hiring loop. Each Candidate has its own try/catch. Non-`active` Candidates are skipped with no run row (AR-6, OD-6). | Mirrors the existing Hiring loop. Keeps Stack posts before Hiring, as today. | Easy |
| Summary gate | Stack posts parts gated on the summary Candidate's own row, in the same `CandidateTx` (AR-7) | AC 4. The output shape is unchanged. | Easy |
| Authentication | Unchanged: session plus CSRF (ADR 0010, global guard) | No new auth surface | n/a |
| Caching | None. Responses stay `no-store`. | The basis is private, and responses are small | Easy |
| Deployment unit | Same api and worker images, migrate-first compose order | Overlap safety comes from the existing order (see Data flow 4) | Easy |

### Data model

**Table (AR-1).** The name follows the PRD recommendation, so it reads next to `alert_feed`, and it says "per Candidate" where the legacy table does not.

```sql
create table alert_feed_candidate_verification (
  candidate_id uuid primary key references candidate(id) on delete cascade,
  verified_on date not null,
  verification_basis text not null check (char_length(verification_basis) between 1 and 500),
  updated_at timestamptz not null
);
alter table alert_feed_candidate_verification enable row level security;
alter table alert_feed_candidate_verification force row level security;
create policy alert_feed_candidate_verification_candidate on alert_feed_candidate_verification for all
  using (candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid)
  with check (candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid);
```

- The policy text is copied verbatim from 0021, which copied it from 0017 `stack_post_candidate`. If EPIC-0002 A2's binding migration merges first, copy `stack_post`'s policy as it stands on `main` at merge time, and renumber (D19).
- `updated_at` has no default, as in `hiring_feed_verification`. The server clock writes it.
- Grants come from `migrate-and-grant`. Backup-role SELECT comes from `grantBackupAccess`.
- Export `STACK_FEED_VERIFICATION_TABLES = ["alert_feed_candidate_verification"] as const` from the migration, so the RLS catalog test and the deletion and isolation lists import it, as they do `HIRING_TABLES`.

**Migration `0024-alert-feed-candidate-verification` (AR-2).** Pure SQL that imports nothing from the app. The marker is `ALERT_FEED_CANDIDATE_VERIFICATION_MARKER = "0024-alert-feed-candidate-verification"`. `up`, in Kysely's single migration transaction:

1. Create the table, enable and force RLS, and add the policy (as above).
2. `select id from candidate where role = 'operator'` and `select count(*) from alert_feed_verification`.
3. Only if exactly one Operator row **and** exactly one shared row exist:
   ```sql
   select set_config('eve.candidate_id', :operatorId, true);
   insert into alert_feed_candidate_verification (candidate_id, verified_on, verification_basis, updated_at)
     select :operatorId::uuid, verified_on, verification_basis, updated_at from alert_feed_verification;
   select set_config('eve.candidate_id', '', true);
   ```
   The values are copied in-database, with no text round trip, so the date, basis and `updated_at` are byte-identical. `set_config` is needed because FORCE RLS binds the owner role (the 0018 pattern). The Operator's identity state is not checked (GH-3). The reader's `active` check still decides reads.
4. `recordSchemaMarker(db, marker)` is the last statement.

Also add the entry to `migrationsFor`, the name to `SCHEMA_MARKERS`, update the `index.ts` header comment, and bump the last name in `index.spec.ts` and `qa-migration-numbers.spec.ts`.

`down` (development only): delete the marker row, then `drop table alert_feed_candidate_verification`. It never touches `alert_feed_verification`. Up, down, up gives the same copied row, because the shared row is unchanged.

The migration does not change `alert_feed`, `stack_post`, `stack_post_run`, `alert_feed_verification` or any EPIC-0007 table. It deletes nothing (AC 5.4, OD-7).

**`schema.ts` (AR-5).** Add `AlertFeedCandidateVerificationTable` and `alert_feed_candidate_verification` to `Database`. **Remove** `alert_feed_verification` and `AlertFeedVerificationTable` from `Database`. Typed app code can then no longer name the legacy table: a compile-time guard on top of the source-scan test. The table itself stays in the database. Tests that seed or inspect it use raw `sql`.

### Route and module changes

All paths are in `apps/api/src/stack-posts/` unless noted.

- **`stack-posts.controller.ts` `saveVerification`.** Delete the `isOperator()` 404 line and its comment. The order becomes: `verificationFieldErrors(body, today)`, then the strict schema, then 400 with every field error, then `service.saveVerification`. No `content-type` check is added (the Hiring controller has one; adding it here would be a contract change, so it is deferred). Update the class comment to say v1.22.0 and per Candidate.
- **`stack-posts.service.ts`.**
  - Delete `isOperator()`. In `saveVerification`, delete the role check and the `=== null → not_found` branch. Keep the `future_date` guard. Return the repository's `{ verification, feeds }` read back in the write transaction (mirroring `HiringPostsRepository.saveVerification`).
  - `feeds()` uses a new `repository.feedsWithVerification()`, so one `CandidateTx` gives a consistent pair.
  - The `register` pre-check is unchanged in shape (`repository.verification()`), but it now reads the caller's own row.
- **`stack-posts.repository.ts`.**
  - Delete `isOperator()`.
  - Replace `verificationIn(trx)` with exported `ownStackRecordIn(trx, candidateId)`, which selects from `alert_feed_candidate_verification` with an explicit `where candidate_id = :candidateId` (as `ownHiringRecordIn` does; RLS backs it up).
  - `saveVerification(verifiedOn, basis, at)`: upsert `values({ candidate_id, … }).onConflict(oc => oc.column("candidate_id").doUpdateSet(...))`, then read back the verification and feeds in the same transaction. It never returns null.
  - `insertFeedWithPosts`: after `applyTransactionTimeouts` and `takeFeedRegistrationLock`, run `if (!(await ownStackRecordIn(trx, candidateId))) return refused("not_verified")`. **Remove `.forUpdate()` and the shared-table read** (AR-4). The rest is unchanged: count, `duplicate`, `in_other_list`, insert, posts and `settleFirstSeen`.
  - Update the class doc: the verification is Candidate data, and `control_state` is the only shared read.
- **`stack-posts-reader.ts`.** No code change: `repository.verification()` now returns the scope Candidate's own row. Update the doc comment.
- **`stack-posts-summary.ts`** (AR-7). Replace line 129 with `ownStackRecordIn(db, candidateId) !== null`, imported from the repository, inside the existing `CandidateTx` and before the window lock, where the current read is. Keep the field name `verified` in `StackPostsSummary`, so `email-content.ts` and its tests stay unchanged. Update the comment ("the summary Candidate's own Stack posts record; Stack posts parts only").
- **`worker/stack-posts-jobs.ts`** (AR-6).
  - `runScheduled()` returns `{ stack: readonly StackRunEntry[]; hiring: readonly HiringRunEntry[] }`, where `StackRunEntry = { candidateId; result: ReadRunResult | "not_active" | "failed" }`.
  - Replace `runRead()` (the `asOperator` call) with `runStackReads()`. It has the same shape as `runHiringReads()`: `eachCandidate` → `candidateIdentity(id)?.state !== "active"` → `"not_active"` (no run row, no request) → `reader.runRead()` in its own try/catch → on error, log `Stack posts read for Candidate ${id} failed: ${safeErrorSummary(error)}` and return `"failed"`.
  - Order: the Stack posts loop over all Candidates first, then the Hiring loop (OD-6 default; no interleave).
  - The overrun warning stays. Its Candidate count becomes `Math.max(stack.length, hiring.length)`, and update the `SCHEDULED_READ_WARN_AFTER_MS` doc comment: about 43 Candidates at the worst case (see Scalability), no longer 85.
  - Each loop is also wrapped as a whole, for a failure of the Candidate list query. If the Stack posts loop as a whole threw, the Hiring loop still runs and the Stack posts error is then rethrown, so pg-boss records the job as failed (today's behaviour for the shared path). Per-Candidate failures are logged and **not** rethrown. They no longer fail the job, because a single Candidate's bad feed would otherwise mark every run failed. Retry is off either way.
  - Replace the "Operator's scope … until invitees can register feeds (slice C)" comment (AC 3.5).
- **Web** (`apps/web/src/features/manage-alert-feeds`, `entities/stack-post`). No API-driven change: the shape and path are unchanged, and the web never special-cased a 404 here. The section states and copy change per `design-spec.md` and `copy-deck.md` (Frontend's scope). `VerifyAlertSourceDialog` keeps its `list` parameter and its save path.
- **Not changed:** `hiring-posts.*` (all four files), `hiring-posts-reader.ts`, `0021-hiring-posts.ts`, `FEED_REGISTRATION_LOCK_CLASS`, `SUMMARY_WINDOW_LOCK_KEY`, `alert-feed-http*`, the parser, the builder, the target rule, retention, the 409 message text (`api-exception.ts`, OD-C1), `alertFeedsResponseSchema`, `alertFeedVerificationRequestSchema`, and `ALERT_FEED_VERIFICATION_PATH`.
- **Optional comment touch:** `discovery.repository.ts:761` says "StackPostsRepository.isOperator pattern". Reword it to name its own function, so no comment points at deleted code.

### Effects on EPIC-0007 Hiring code

None in `src/`. The Hiring repository, service, controller and reader never read the shared row, and the separation spec forbids them to. Nothing they import changes: `takeFeedRegistrationLock`, `FeedRow`, `VerificationRow`, `ALERT_FEED_LIMIT` and `SUMMARY_WINDOW_LOCK_KEY` stay as they are. `in_other_list` stays symmetric: both sides check under the same per-Candidate advisory lock, and that lock was already the first lock on both sides, so the lock order is still fixed and still deadlock-free. The only EPIC-0007 changes are in tests that used the shared row as the Stack posts gate (listed below).

### Data flow

**1. A Candidate records or updates their own check.** `PUT /v1/stack-posts/alert-feeds/verification` (session and CSRF). The controller runs `verificationFieldErrors` (all errors at once) and then the strict schema. The service runs the `future_date` guard. The repository opens one `CandidateTx` (`eve.candidate_id` = session), runs `insert … on conflict (candidate_id) do update` with `updated_at = clock.now()`, then reads back `ownStackRecordIn` and the feeds. The response is 200 `AlertFeedsResponse`. The basis is returned only to its author. No outbound request, no AI, no spend. Allowed during both pauses. Nothing is logged with the basis.

**2. Registration.** `POST alert-feeds`. Pre-checks run in the same order as today: own record (409 `alert_feeds_not_verified`, no fetch), limit, `duplicate`, `in_other_list`. Then one fetch. Then one `CandidateTx` with transaction timeouts: advisory lock (Candidate-keyed) → own record → count → duplicate → `in_other_list` → insert the feed and posts → `settleFirstSeen` under the summary window lock. A lock wait over 3 s gives 503 with `Retry-After: 5`. A registration racing a first save: if the save has not committed when the locked re-check runs, the request gets 409 and nothing is stored; if it has, the request stores. Records are never deleted, so the result is never half-stored. Different Candidates never wait on each other except through a rare `hashtext` collision.

**3. Scheduled read (each of 02/08/14/20 WAT).** pg-boss gives one singleton job. Stack posts loop: for each Candidate id (identity table, ordered by id), check that the state is `active`, then in that Candidate's scope run `StackPostsReader.runRead()`. It inserts `stack_post_run`, then checks the global pause (`skipped_global_pause`), then the own record (`skipped_unverified`, no request), then GETs each feed with retries, then `recordRead`/`recordFailure`, then retention, then `finishRun`. Each Candidate is isolated. Then the Hiring loop runs, unchanged. The 20:00 run still precedes the 21:00 summary.

**4. Deploy overlap.** Compose runs `migrate` (0024, one transaction) and starts the new `api`/`worker` only after it succeeds. The new processes refuse to start without the 0024 marker.
- An old worker still running reads the unchanged shared row, so the Operator is read on the old rule.
- The new worker reads the copied own row, so the Operator is read on the new rule.
- The job is a pg-boss singleton with retries off, so a scheduled slot that the old worker claimed is not run again by the new one.

So the Operator's feed gets at most one request per scheduled time, on the old rule or the new one, and never zero across the two runs (Gherkin `stack-feed-migration.feature` overlap scenario). See "Answers to the Gherkin README" for the full argument.

**5. Daily summary.** The notification job, still in the Operator's scope, builds the summary. In one `CandidateTx`: the criteria and links are always built; `verified` comes from the Candidate's own Stack posts row and `hiringVerified` from their own Hiring row; if neither exists, the summary returns links only; otherwise the window lock is taken and only the gated parts are read.

**6. Rollback (AR-8).** Path A, which keeps data, is the supported one. Run `delete from kysely_migration where name = '0024-alert-feed-candidate-verification'`, then start the previous image. The previous image's `SCHEMA_MARKERS` does not include 0024, so the extra marker row is harmless. The old code reads and writes the untouched shared row, so the Operator's feeds keep being read. Records saved during the new release stay in the new table, unread, until a roll-forward (re-insert the `kysely_migration` row, new image). A pure image retag without step one is refused by Kysely ("previously executed migration … is missing"), as for every earlier migration. `down` is development only. DevOps documents this in the release note.

### Answers to the Gherkin README (Architect items)

**(a) A scheduled time that fires twice reads each feed once** (`stack-feed-scheduled-reads.feature` duplicate scenario). Confirmed. The guard is EPIC-0005's, unchanged, with no new code:

1. **One job per occurrence.** pg-boss's cron timekeeper files each occurrence with the same `singletonKey` and a 60 s `singleton_on` slot taken from the occurrence time, not the insert time. The unique index `job_i4 (name, singleton_on, singleton_key)` collapses two passes, or two worker instances, over the same 08:00 occurrence into one job.
2. **One active job per queue.** The `singleton` policy's unique index `job_i2` keeps any second job in `created` until the first finishes. With `work({ batchSize: 1 })`, one worker never runs two handlers at once.
3. **No retry.** `retryLimit: 0`, so a failed or expired run is never re-run in the same window.
4. **One request per feed per run.** Inside a run, `eachCandidate` visits each Candidate id once, and `StackPostsReader` GETs each of that Candidate's feeds once, plus the EPIC-0005 transport retries for that one read.

The one path that could read twice is a manual `boss.send(STACK_POSTS_READ_QUEUE)` with no singleton key: it would queue a second job that runs after the first. No code does that, and none may: Backend adds no `send` on this queue. QA tests the scenario through the scheduling path. Either run the timekeeper or insert two jobs with the cron path's `singletonKey` and slot, and assert one job and one request per feed. Calling `runScheduled()` twice directly is not the scenario: it bypasses the queue and would read twice by design.

**(b) The deploy runs migrate before the new worker starts** (`stack-feed-migration.feature` overlap scenario). Confirmed, by two independent controls:

1. **Compose order.** `api` and `worker` depend on `migrate` with `condition: service_completed_successfully`. `docker compose up --build` runs `provision-roles`, then `migrate`, and only then recreates `api` and `worker`.
2. **Start-up refusal.** `assertMigrationMarker` refuses to start the api or worker unless every `SCHEMA_MARKERS` name is present, so the new image cannot run against a database without 0024.

What can overlap, and why it is safe:

- **The old worker keeps running while `migrate` runs.** Compose replaces a service only when its turn comes. During that window the old code reads the untouched shared row, so the Operator is read on the old rule. 0024 runs in one transaction (Kysely, transactional DDL), so the old worker never sees a half-created table, and it never reads the new table anyway.
- **The old worker is stopped mid-run when the new one replaces it.** Its job stays `active` until pg-boss expires it. `retryLimit: 0`, so it is never re-run, and the singleton index stops the new worker starting a second job for the same slot. A feed already requested got its one request in that slot. A feed not yet reached is read at the next scheduled time on the new rule (copied row). That gives at most 1 request per scheduled time and exactly 1 across the slot and the next run, as the scenario says.
- **A migration failure.** The transaction rolls back, `migrate` exits non-zero, compose does not start the new `api`/`worker`, and the old worker goes on reading on the old rule.

DevOps: keep `depends_on: migrate: service_completed_successfully` on both services. Never deploy by recreating `worker` alone (`docker compose up worker --no-deps`); the marker check would refuse to start it, but that is an outage, not a safe path.

### Tenancy and privacy

- The new table is Candidate data (ADR 0009, EPIC-0002 A1). FORCE RLS with one policy. Every statement names `candidate_id`. It joins: `RLS_TABLES` in `row-level-security.int-spec.ts` (and leaves the "unclassified table" catalog failure), the Candidate-deletion cascade test, and the cross-Candidate registry.
- `alert_feed_verification` stays in `SHARED_TABLES`, with the comment changed to "legacy, unread since EPIC-0008, dropped later".
- Source guards in `stack-posts-separation.spec.ts`:
  - (a) no file under `src/` outside `db/migrations/` names `alert_feed_verification`;
  - (b) no `stack-posts/*.ts` file names `isOperator`;
  - (c) only `db/schema.ts`, `stack-posts/stack-posts.repository.ts` and `stack-posts/stack-posts-summary.ts` name `alert_feed_candidate_verification`, and only the repository writes it;
  - (d) the Hiring files still never name either Stack posts verification table.
- Cross-Candidate registry:
  - `GET alert-feeds`: "own list + own verification: B gets null while A has a record".
  - `PUT alert-feeds/verification`: "own record, no ID: writes only the caller's row; another Candidate's row, registration gate and reads are unchanged".

### Scalability and constraints

- **Read time is the first internal limit.** `SCHEDULED_READ_WARN_AFTER_MS` (6 h) already warns when a run overruns. Each active, verified Candidate now has up to 20 feeds read per run (10 Stack posts + 10 Hiring), sequentially. At the worst case (~25 s per feed: 10 s timeout plus 1 s and 4 s retries) that is about 500 s per Candidate. A 6-hour gap therefore fits about **43 Candidates at the worst case**, down from EPIC-0007's ~85 (Hiring only). Real reads take well under a second, so the practical limit is far higher. When worst-case run time nears the gap, EPIC-0002 slice C's bounded concurrency is the fix (backlog "Bounded parallel reads"). Until then, a run that overruns makes pg-boss's singleton skip the next slot, which degrades gracefully.
- **Google rate limiting is the first external limit:** up to 80 GETs per Candidate per day, from one IP. Sustained 429s show as `unexpected_response` per feed. At 10× Candidates you need jittered per-Candidate scheduling and a fresh permitted-use review.
- **Registration** no longer serialises installation-wide (AR-4). This removes the one installation-wide lock in this module apart from the summary window lock, which stays and is acceptable at tens of Candidates.
- **The summary** still runs only for the Operator. Per-Candidate summaries belong to EPIC-0002.

### Hard-to-reverse decisions

- **The per-Candidate table and its name.** Once Candidates save rows, renaming or merging it (backlog "One feed verification table") needs a data migration. It is still worth doing now: it mirrors the live Hiring table, so the merge later is mechanical.
- **Copying the shared row to the Operator (OD-1).** After deploy, the Operator's row exists and can be updated. Undoing the copy means deleting a row the owner may since have edited. It is still the right call: the record was always the Operator's own check of their own feeds, and without the copy their live reads stop.
- **Opening the route to every Candidate.** After invitees save records, closing the route again would strand their feeds. This is D12/D15, confirmed by the owner.

The legacy table's drop is deliberately **not** made here (AR-5), so it is not on this list.

### What this design defers

- Dropping `alert_feed_verification` and revoking its grant (next release, backlog). When it is dropped, remove it from `SHARED_TABLES` and `qa-migration-seed`'s comparison, and add a revoke-free cleanup migration.
- One shared table or one check for both lists (OD-4, backlog).
- Bounded or parallel per-Candidate reads and jitter (EPIC-0002 slice C).
- Per-Candidate daily summaries (EPIC-0002).
- A `content-type: application/json` requirement on the Stack posts PUT, to match Hiring (a contract tightening; Security may raise it separately).
- A list-specific 409 message (OD-C1 keeps the shared, list-neutral text).
- A route to clear a record (none exists for either list).

### Tests to change

AC 8.2: these are rewrites to the per-Candidate rule. None of them is deleted.

**EPIC-0005 tests that assert Operator-only or the shared row (D12/D15):**

| File | Lines (at `d5dbf1b`) | Change |
|---|---|---|
| `apps/api/test/stack-posts-isolation.int-spec.ts` | 47, 80-86 ("r5 K6 … one installation record, and every Candidate reads it"), 88-93 ("another Candidate's verification write is refused as not found"), 107 | Rewrite to AC 6.4: A records, B is still refused 409 and B's feeds are not read; B records, and both are read in one `runScheduled`, each into their own `stack_post`. The invitee's save returns 200 with their own record. Cleanup lists use the new table. |
| `apps/api/test/cross-candidate.cases.ts` | 21, 22 | New `kind`/`proof` text as in "Tenancy and privacy". |
| `apps/api/test/cross-candidate.int-spec.ts` | 102, 169-185 | GET: B's `verification` is null while A has a record. PUT: B's save writes only B's row, and A's row and gate are unchanged. POST setup records B's own row. |
| `apps/api/test/stack-posts.int-spec.ts` | 107, 170-291 (171 "upserts the single installation-wide row"; 176, 207, 218, 233, 261, 271, 286 read the shared table), 590, 940-950 (`jobs.runRead()`) | Read and write the caller's row by `candidate_id`. Rename 171 to "upserts the caller's own row". Replace `runRead()` with `runScheduled()` and `stack.find(entry => entry.candidateId === operatorId)`. |
| `apps/api/test/stack-posts-races.int-spec.ts` | 111 (probe reads the shared row), 194, 236-286 (verification vs registration), 737-750 (holding the shared row `FOR UPDATE` → 503) | The probe reads the Operator's own row. The uncommitted-save case inserts into the new table on an owner connection after `set_config('eve.candidate_id', operatorId, true)`. Replace the `holdVerificationRow` case with two cases: holding the per-Candidate advisory lock → 503 with `Retry-After: 5`, and holding the legacy row `FOR UPDATE` → registration 201, not blocked (Gherkin "no longer locks the legacy shared record"). |
| `apps/api/test/stack-posts-summary.int-spec.ts` | 79-82, 193 | Seed and delete the Operator's own row. 318-330 (the through-0013 migration test) is unchanged. |
| `apps/api/test/row-level-security.int-spec.ts` | 15, 36-38 | Add `STACK_FEED_VERIFICATION_TABLES` to `RLS_TABLES` and the classified list. Reword the `SHARED_TABLES` comment for the legacy table. |
| `apps/api/src/db/migrations/index.spec.ts`, `qa-migration-numbers.spec.ts` | last name and count | `0024-alert-feed-candidate-verification`, 0001-0024. |
| `apps/api/src/stack-posts/stack-posts-separation.spec.ts` | 55-75 | Add guards (a) to (d). |
| `apps/api/src/worker/stack-posts-jobs.spec.ts` (added on `d5dbf1b`) | `jobs()` stub, warning text | The stub's `reader.runRead` now runs once per Candidate. Assert the warning uses the larger loop's count. The 6-hour limit is unchanged. |
| `apps/web/src/app/__tests__/stack-posts-alert-feeds.test.tsx` | copy assertions | Per the copy deck. Add the AC 7.3 banned-wording test (GH-2 list) for the Stack posts section, as `hiring-alert-feeds.test.tsx:122` does. |

**EPIC-0007 tests that used the shared row as the Stack posts gate (test-only; no Hiring `src/` change):**

| File | Lines | Change |
|---|---|---|
| `apps/api/test/hiring-posts.int-spec.ts` | 421-425 (HAF:697), 428-434 (HAF:706), 436-440 (HAF:715) | HAF:697 still holds (saving the Hiring record leaves the Stack posts gate at 409), but query via the new table or raw SQL. Rewrite HAF:706 and HAF:715: an invitee's Stack posts save is 200, writes only their own Stack posts row, and creates no Hiring record (superseded per `gherkin/README.md`). |
| `apps/api/test/qa-hiring-verification.int-spec.ts` | 355-372 (HAF:701, HAF:710) | Same rewrite as HAF:706 and HAF:715. |
| `apps/api/test/hiring-posts-reader.int-spec.ts` | 240-268 (HAF:788) | A per-Candidate Stack posts failure no longer rejects `runScheduled`. Assert it resolves, `stack` has `"failed"` for that Candidate, and the other reads made their requests. `recordShared` becomes a per-Candidate Stack posts record. |
| `apps/api/test/qa-hiring-scheduled-read.int-spec.ts` | 137, 191, 217-266 | `setSharedVerification` → the Candidate's own Stack posts row. Row 1 (HAF:783): the Stack posts failure is now per Candidate. |
| `apps/api/test/qa-hiring-registration.int-spec.ts` | 16 uses of the shared-row helper | Use the caller's own Stack posts row. HAF:251 row 1 reads "no Stack posts record of her own". |
| `apps/api/test/hiring-posts-summary.int-spec.ts` | 126, 186, 207 | `recordShared` → the summary Candidate's own Stack posts row. |
| `apps/api/test/qa-daily-summary-hiring.int-spec.ts` | 88 | Cleanup list; gate seeding as above (DSH:222, 239, 267, 319). |
| `apps/api/test/hiring-links.int-spec.ts` | 100, 222 | Seed the Operator's own Stack posts row. |
| `apps/api/test/qa-hiring-search-inputs.int-spec.ts` | 188 | Cleanup or seed via the new table. |
| `apps/api/test/hiring-posts-security.int-spec.ts` | 148-166 (0021 migration test) | Filter its migration set to names ≤ `0021-hiring-posts`, so `results` and `down` still test 0021 alone. Otherwise 0024 now runs and copies the seeded shared row. |
| `apps/api/test/qa-hiring-isolation.int-spec.ts` | 340-356 | Filter `ALL` to ≤ 0021, for the same reason. |
| `apps/api/test/support/hiring-fixtures.ts` | 47-48, 92 | Replace `recordShared` with `recordOwnStack(db, candidateId, …)`. Swap the table list entry. |
| `apps/e2e/support/hiring-feeds-db.ts`, `apps/e2e/support/hiring-db.ts`; specs `hiring-alert-feeds.phase3`, `hiring-posts.phase3`, `hiring-search-links.phase1` | 35, 70-78; 90-91; 13 call sites | `setSharedVerification(true)` used as the Stack posts gate becomes an own-Stack-record setter by email. `sharedVerificationExists` stays only for "legacy row unchanged" assertions. Cleanup lists add the new table. |
| `apps/api/test/support/qa-hiring-feeds.ts` | 41, 80-87 | `setSharedVerification` and `sharedVerificationRows` become an own-Stack-record setter plus a raw-SQL legacy-row reader (for "legacy row unchanged" assertions). |

**Design-spec alignment:** `GET alert-feeds` keeps returning the Candidate's feeds when `verification` is null. The service already reads both independently, so the read-only list for Candidates with legacy feeds (S1 step 5, OD-D3) needs no API change. `DELETE alert-feeds/:id` needs no record, as today. The 409 text is unchanged (OD-C1, OD-D7).

**Unaffected, confirmed:** `multi-candidate-migration.int-spec.ts` and `qa-migration-seed.int-spec.ts` filter migrations to names below `0020`, so 0024 never runs there and their `alert_feed_verification` comparisons stay valid. `hiring-posts.controller.ts` imports only the request schema.

**New tests:** the migration test (AC 5.7): copy with one Operator and the shared row, including a non-`active` Operator; no shared row gives no row; byte-equal values; shared row unchanged; up/down/up; `down` leaves the shared row. A worker test for `not_active` skip and per-Candidate isolation in the Stack posts loop. The cascade test for the new table.

### Public routes changed

`no`. Every changed route is under the signed-in dashboard API (`/v1/stack-posts/*`), behind the session guard. No public page, metadata or crawl configuration changes. SEO skips.

### Cost reporting

Mode: `reporting_only`. Estimate: **Estimate unavailable**. No model pricing or token telemetry is available in this environment. Actual: **Actual cost unavailable**. The shipped feature has zero AI spend. The only new running cost is Google Alerts GETs for invitees who record their own check.

### TL;DR for downstream agents

EPIC-0008 replaces the one shared, Operator-only `alert_feed_verification` row with a per-Candidate table, `alert_feed_candidate_verification`. It is a column-for-column copy of `hiring_feed_verification`: `candidate_id` primary key, cascade on delete, forced RLS, and one `_candidate` policy copied from 0021/0017. It is created by migration `0024-alert-feed-candidate-verification`. In the same transaction, under `set_config('eve.candidate_id', operator)`, the migration copies the shared row into the Operator's row, only when exactly one Operator and the shared row exist. It copies nothing to invitees and leaves the shared table unchanged. That table stays in the database, removed from the Kysely type, with its grant kept for rollback, and no code reads it. `PUT /v1/stack-posts/alert-feeds/verification` keeps its path, body and response but drops all three `isOperator` checks: every Candidate upserts their own row. `GET alert-feeds`, the registration 409 and its locked re-check, the reader's `skipped_unverified` and the summary's Stack posts parts all read the caller's own row. Registration keeps the per-Candidate advisory lock as its only lock and drops the shared-row `FOR UPDATE`. The worker runs the Stack posts read per active Candidate through `eachCandidate`, each in its own try/catch, before the unchanged Hiring loop. Hiring `src/` is untouched. The duplicate-fire guard (pg-boss cron slot plus singleton queue) and the migrate-before-worker order (compose `service_completed_successfully` plus the schema-marker check) are existing controls, confirmed. **Backend:** a Candidate's Stack posts failure must never throw out of the loop, and `ownStackRecordIn` always filters by `candidate_id` explicitly. **DevOps:** migrate must finish before the api and worker start (it already does; never recreate `worker` with `--no-deps`), and the rollback is path A (delete the 0024 `kysely_migration` row, previous image), not `down`. **Security:** the new table is Candidate data under forced RLS; the legacy table keeps its runtime grant on purpose for one release (AR-5), so the source-scan guard and the removed Kysely type are the controls that keep it unread.

### Blockers

None.
