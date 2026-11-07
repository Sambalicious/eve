# Architecture: stuck `checking` recovery (EPIC-0006 PRD r4, Open question 22)

Scope: AC-7.3 (widened), AC-7.10 (stuck row), AC-7.11 to AC-7.17, PROPOSAL P18 to P20. Inputs: `prd.r4.md`,
`gherkin/stuck-checking-recovery.feature`, `gherkin/posted-date.feature` (@r4), `architecture.r1.md`, `threat-model.md`
(TM-04). This document answers PRD Open question 22 and is binding for the Backend implementation.

### Core technical problem

A `candidate_posting` row in `checking` has no record of when it got there, and "no evaluation running" has no stored
form either: it lives only as a session advisory lock held by whichever process runs the evaluator. The hard part is
deriving "stuck" (AC-7.11) correctly and cheaply at read time, from one timestamp and the live lock table, without
creating a second claim mechanism that could start a second evaluation. Every re-queue path must stay safe against a
lost race with an evaluator that takes the lock a moment later (AC-7.16).

### Architecture decision

Stay in the modular monolith. Stuck is a SQL predicate in the discovery module (`discovery/stuck.ts`), used by the list
aggregate, by Check again's claim, and by a new repository method the 08:00 discovery job calls. There is no new
status, queue, table, scheduler or background sweeper. A sweeper (a periodic job that resets stuck rows) is ruled out:
AC-7.11 says stuck is derived on read and the row keeps `checking`, and AC-7.14 names the existing 08:00 run as the
only automatic recovery. A database trigger to maintain the timestamp is ruled out: it would use the database clock,
could not tell the evaluator's deliberate `checking -> checking` move from an unrelated update, and the codebase keeps
writes in the repository.

### System context diagram

```
 Candidate (browser)                         pg-boss (evaluate.posting)        Worker
   │ GET /v1/job-postings                         ▲            │                  │ 08:00 WAT discovery.daily
   │ POST /v1/job-postings/check-again            │ insert     │ run              ▼
   ▼                                              │            ▼           DiscoveryJobs.discover
 api: DiscoveryService ── DiscoveryRepository ────┘     PostingEvaluator     ├─ requeueStuck (NEW, before the source read)
          │   listPage: recheckable += stuck              │ exclusiveEvaluation  └─ runDaily (unchanged)
          │   checkAgain: claims stuck too                │ (session advisory lock, key = evaluationLockKey)
          ▼                                               ▼
 Postgres: candidate_posting(status, checking_since NEW)   pg_locks (advisory, read-only lookup)
```

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Timestamp column (Q22) | `candidate_posting.checking_since timestamptz not null default now()`, migration `0026-stuck-checking` (0025 is the latest on main) | One column on the per-Candidate row, where status lives. Meaning: "the last time this row moved into `checking`"; it is read only together with `status = 'checking'`. | Hard (column on a large table; dropping is easy, renaming is not) |
| Not null, never cleared | The column is not cleared when the row leaves `checking`; non-`checking` rows hold a stale or insert-time value that nothing reads | Avoids a nullable column whose null would mean "never stuck" (a row nobody can recover) or "always stuck". Every read ANDs `status = 'checking'`. Deviation from the brief's "cleared when leaving checking", recorded here. | Easy |
| Value for existing rows (AC-7.12) | `ADD COLUMN ... DEFAULT now()`: every existing row gets the migration transaction's start time (Postgres fast default, no table rewrite, no RLS involved because it is DDL) | Rows already `checking` at ship become stuck at ship + 15 min 0.000001 s if no lock is held, the earliest moment the strict rule allows, and the Gherkin assertion at ship + 15:01 holds. No per-Candidate data step is needed; after 0022 a migration cannot bind several Candidates in one transaction. | Irreversible once shipped (the original entry times are unknowable anyway) |
| Clock for writes and reads | Every write point sets `checking_since` from the app `Clock`; the stuck predicate compares with the request's `now` from the same clock | Same clock on both sides, testable with `TestClock`. The column default (`now()`, database clock) only serves inserts that do not name the column (fixtures, an old image during the deploy window). | Easy |
| Threshold | `checking_since < now - 15 minutes` (strict) | AC-7.11: exactly 15 min 0 s is not stuck. Constant `STUCK_AFTER_MS = 900_000`. | Easy |
| "No evaluation running" probe | `pg_locks` lookup, not `pg_try_advisory_lock` + unlock | A try-lock probe holds the lock for a moment; an evaluator starting in that moment gets "locked" and returns `not_claimed`, silently dropping a real evaluation. The `pg_locks` read has no side effect and is set-based, so it works inside `count(*)` and `UPDATE ... RETURNING`. `pg_locks` is readable by every role. | Easy |
| Lock key in SQL | The evaluator's key is `sha256("eve/evaluate/{candidateId}/{postingId}")`, first 6 bytes big-endian (`evaluationLockKey`, 48 bits, so `% 2^52` is a no-op). SQL: `('x' \|\| left(encode(sha256(convert_to(...)), 'hex'), 12))::bit(48)::bigint`. A single-bigint advisory lock shows in `pg_locks` as `classid = key >> 32`, `objid = key & 0xffffffff`, `objsubid = 1`, current database, `granted`. | One key definition in two forms, like `visibleSql`/`hiddenReason`; an integration test asserts they agree and that a held lock is seen. The held set is an uncorrelated `not in (select ... from pg_locks ...)`, a hashed subplan evaluated once per statement. | Easy (a key change must change both forms; the agreement test catches drift) |
| Idempotency | No new mechanism. The existing claim is a conditional `UPDATE ... RETURNING` (only rows that are stuck at that statement are claimed), and the existing per-pair session lock plus the evaluator's status check stop a second job (AC-7.16) | One dedupe rule for every path. | Easy |
| Discovery-run recovery placement | `DiscoveryJobs.discover` calls `repository.requeueStuck(now)` in the Operator's scope before `pipeline.runDaily()` | P18: recovery runs even when the source read does not start (global pause, list not approved). The spend tick does not call it (AC-7.14). | Easy |
| Sync vs async | Check again: claim and jobs in one transaction (unchanged). Discovery run: claim in one transaction, then one `sendForCandidate` per id with no `singletonKey` | The worker's `JobQueue` sends outside the claim transaction. If a send fails after the claim commits, the row's timer has restarted and it is stuck again 15 minutes later, recoverable by Check again or the next run. No `singletonKey`: a lost job that still sits in pg-boss must not swallow the re-queue; duplicates are harmless (lock + status). | Easy |
| Auth, RLS, caching | Unchanged. The `candidate_posting_candidate` policy covers the new column; every statement runs in the scope Candidate's `CandidateTx`. No cache. | No new surface. | n/a |
| Deployment unit | Same api and worker images; new schema marker `0026-stuck-checking` so neither boots without the column. | Matches every migration since 0017. | Easy |

#### Write points of `checking_since` (AC-7.12)

Every move into `checking` sets `checking_since = clock.now()`:

1. `storeOnce` insert of a new row (discovery or paste): `checking_since = discoveredAt` (the read moment). Set on every insert, whatever the starting status.
2. `storeOnce` backfill claim (`claimNotChecked`, AC-5.8, discovery run and paste): set when the claim moves the row to `checking`.
3. Check again claim (`checkAgain`): set on every claimed row. For a non-Operator the rows go to `waiting_to_be_checked`; the value is set too and never read.
4. Discovery-run stuck re-queue (`requeueStuck`): set on every re-queued row (restarts the 15 minutes).
5. The evaluator's own move (`moveToChecking`, including `checking -> checking` and the cost-pause release `waiting -> checking`): set. The evaluator holds the lock then, so the row is not stuck while it runs.

No other code path moves a row into `checking` (searched: `discovery.repository.ts`, `job-criteria.repository.ts`,
`records.service.ts`, `submission/*`; migration 0020's `down` is development only).

#### Stuck predicate

```
cp.status = 'checking'
and cp.checking_since < :now - interval '15 minutes'
and evaluation_lock_key(cp.candidate_id, cp.job_posting_id) not in (held advisory locks in this database)
```

Used by: `listAggregate.recheckable` (AND visible), `checkAgain` (AND visible), `requeueStuck` (visible -> claim;
hidden -> revert). Hidden stuck rows are never claimed (AC-7.15, AC-3.2).

#### Hidden stuck rows (P19)

`requeueStuck` returns a stuck row that is hidden for the run's Candidate to `evaluation_failed` when it has a stored
failure kind, else `not_checked`, in the same statement form `hideIfHidden` uses. No job, no model call, no spend.
Check again leaves hidden stuck rows alone. An invitee's hidden stuck row stays `checking` until slice C (accepted by
the PRD, Gherkin TL;DR assumption 4).

#### Contract impact

No schema or endpoint change. `jobPostingStatusSchema` is unchanged (stuck is not a status). Semantics only, already
stated by AC-7.10 and AC-7.13: `recheckableCount` now includes visible stuck postings, and Check again's `queued`
includes the stuck postings it claimed (for an invitee, the ones moved to `waiting_to_be_checked`). The web client
needs no change (AC-7.17).

### Data flow

1. **List** (`GET /v1/job-postings`): one transaction; `listAggregate` counts
   `recheckable = visible and (status in ('evaluation_failed','not_checked') or stuck)`. Status in each summary stays
   `checking`.
2. **Check again**: one transaction; lock criteria FOR SHARE; `UPDATE candidate_posting SET status = :movedTo,
   checking_since = :now WHERE visible AND (status in (failed, not_checked) OR stuck) RETURNING id`; Operator: one
   `evaluate.posting` job per id in the same transaction. A row whose evaluation takes the lock before the UPDATE is
   not claimed (AC-7.16 race).
3. **08:00 run**: Operator scope. Transaction A: revert hidden stuck rows (P19); claim visible stuck rows
   (`checking_since = now`), returning ids; skip both when `evaluationAllowed` is false. Then one job per id, log
   `{"event":"discovery.stuck_requeued","requeued":n,"returnedHidden":m}`, then `runDaily()` as today. Each job goes
   through `PostingEvaluator`: lock, D13 check, visibility gate, cost pause -> `waiting_to_be_checked`, reservation
   against the installation ceiling, one model call.

### Scalability and constraints

The predicate adds one `pg_locks` scan per statement (hashed subplan) plus a SHA-256 per `checking` row older than 15
minutes. `pg_locks` holds a few hundred rows on this cluster; the stuck candidates per Candidate are expected in the
tens. The existing `candidate_posting_status_newest_idx (candidate_id, status, ...)` serves the `status = 'checking'`
filter; no new index. This breaks first if a Candidate has tens of thousands of `checking` rows at once (the SHA-256
per row becomes visible in list latency), which only happens if the worker is down for weeks; 10x users does not
change per-Candidate cost.

`pg_locks` is cluster-wide; the lookup filters on the current database, so another database on the shared test cluster
holding the same key does not count.

### Hard-to-reverse decisions

- **`checking_since` not null, meaning "last move into checking".** Renaming or making it nullable later is a table
  rewrite. Made anyway: it removes the "null forever" failure mode.
- **Existing rows backfilled to the migration time.** The real entry times are lost for good; they were never stored.
- **The lock key is now read by SQL.** Changing `evaluationLockKey` without changing `stuck.ts` would make every running
  evaluation look stuck. The agreement test guards it.

### What this design defers

- No sweeper and no per-minute recovery (AC-7.14: only the 08:00 run and Check again).
- No recovery of invitees' stuck postings by the scheduled run (slice C).
- No detail-page or label change (P20, AC-7.17).
- Old-image writes during the deploy window: an old api or worker that moves a row into `checking` between the
  migration and its restart does not write `checking_since`, so the row keeps an older value and may count as stuck
  early. A re-queue of such a row is safe (lock + status give one evaluation).
- `moveToChecking` still accepts `evaluation_failed` (slice 3). A leftover job for a row that failed after a re-queue
  could evaluate it again; this predates r4 (TM-04 residual) and is not widened by this design.

### Public routes changed

`no`. No public route is added or changed; the two affected endpoints are authenticated dashboard API routes.

### TL;DR for downstream agents

Migration `0026-stuck-checking` adds `candidate_posting.checking_since timestamptz not null default now()`; existing rows
get the ship time, so rows `checking` at ship become stuck 15 minutes later. Every move into `checking` (new row,
backfill claim, Check again, discovery re-queue, evaluator move) writes it from the app clock. Stuck = `checking`,
`checking_since` more than 15 minutes before `now`, and the evaluator's per-pair advisory lock absent from `pg_locks`
(no try-lock probe). `recheckableCount` and Check again include visible stuck rows; the 08:00 job re-queues the
Operator's visible stuck rows before the source read and reverts hidden ones (P19). No contract shape changes.
**Engineer:** set `checking_since` at all five write points and keep the SQL lock key equal to `evaluationLockKey`.
**DevOps:** one additive, no-rewrite migration plus a new boot marker; restart api and worker together.
**Security:** no new surface; the only new read is `pg_locks`, filtered to the current database, inside the scope
Candidate's RLS-bound transaction.
