# Security candidate review r2: EPIC-0010 (SEC-R-02 fix, stuck `checking` recovery)

Candidate: `b3a9b7d69906a0b85889e32bd9a3cda863bdb2ef` (branch `fix/sec-r-02-stuck-checking`), diff `git diff origin/main...HEAD`. Product code changed: 12 files under `apps/api/src` (+177/−22). QA evidence: `test-plan.r3.md`, bound to the same SHA (unit 5767, integration 4721, PASS). Reviewer: fresh security session. I did not write the threat model, and I did not author this candidate. I reviewed the code read-only and ran no tests myself, so the test results cited here come from QA.

## Verdict

**PASS WITH NOTES. No blockers.** SEC-R-02 is **RESOLVED, with an accepted remaining gap**: the scheduled run recovers only the Operator, and recovery does not run at boot. Cross-Candidate isolation, the spend gates and manual-only still hold. The `pg_locks` probe reveals nothing across tenants. It only reads lock state, so it cannot cause DoS or lock fighting. Three Low notes follow. SEC-R-01, -03, -04 and -05 carry over unchanged.

## Threat model

| Actor | Attack vector | Potential impact | Likelihood |
|---|---|---|---|
| Malicious invited Candidate | Presses Check again so recovery claims, re-queues or reveals another Candidate's private stuck pasted row | Exposure of another Candidate's posting, or spend on it | Low (every predicate is pinned to the scope Candidate and RLS backs it up) |
| Malicious invited Candidate | Uses the lock probe as a cross-tenant oracle, or holds or collides advisory keys to freeze or steal another Candidate's evaluation | Learns that another Candidate is evaluating; their rows are blocked | Low (the probe's result never leaves the predicate, and the runtime role cannot hold another Candidate's key) |
| Malicious invited Candidate | Presses Check again repeatedly to re-queue stuck rows in a loop | Spend and evaluation-slot burn | Low (the 15-minute clock restarts, D13 applies, every call goes through SpendLedger) |
| Operator-side crash loop (poison posting) | A posting that crashes the api during evaluation is reclaimed after each restart | Repeated paid calls | Low (at most one claim per row per 15 minutes, and per-Candidate and global ceilings apply) |

## Threat-model checks on this diff

### (1) Cross-Candidate isolation: holds

- `checkAgain` (`apps/api/src/discovery/discovery.repository.ts:342-356`) runs in `this.tenant.run`. Its UPDATE is pinned by `cp.candidate_id = ${candidateId}::uuid`, and it adds `or stuckSql("cp", now)` only inside that pin and inside `visibleSql`. `requeueStuck` (`:368-384`) also uses `tenant.run`, and both of its UPDATEs carry the same `cp.candidate_id` pin. `candidate_posting` RLS (0017) and the `job_posting_owner` policy with `bound_candidate()` (0031 plus the 0022 binding, `architecture.r2.md`) are untouched, so a missing pin would still be filtered. `tenant.run` binds the scope, as verified in r1.
- `stuckSql` (`apps/api/src/discovery/stuck.ts:34-37`) is a pure predicate on the caller's alias. It returns a boolean that only filters the caller's own rows and adds no join to other tenants' rows.
- `requeueStuck` is only reached from `DiscoveryJobs.discover` under `asOperator` (`apps/api/src/worker/discovery-jobs.ts:134-153`). Jobs go out through `sendForCandidate(EVALUATE_POSTING, candidateId, { postingId })` (`:137`), with ids only (C-11 holds).
- `CandidatePostingView` omits `checking_since` (`apps/api/src/discovery/job-postings-query.ts:58`), so the new column never reaches a response.
- Evidence: the test `stuck-checking-pasted.int-spec.ts:282` ("Kofi's stranded private pasted description stays checking after Ada's Check again and the scheduled run") creates no job for Kofi, leaves his status and `checking_since` unchanged, and runs on a real DB.

### (2) `pg_locks` probe: no leak, no DoS or lock fighting

- It reads lock state without acquiring anything. `HELD_LOCKS` (`stuck.ts:30-31`) is a plain `select` from `pg_locks`, with no try-lock, so a starting evaluation is never pre-empted. `pg_locks` and `pg_database` are already readable by PUBLIC by default, so the runtime role gains no privilege. The probe is scoped to `current_database()`, which `qa-stuck-checking-gaps.int-spec.ts:121` tests.
- Its output never leaves the predicate. Lock keys are sha256 over `eve/evaluate/{candidate}/{posting}`. A Candidate can only observe stuck or not-stuck on their own rows, which is the intended behaviour.
- The key is the same in SQL and TS. In TS, `readUIntBE(0, 6)` gives 48 bits, and `% 2**52` changes nothing (`discovery.repository.ts:939-941`). In SQL, the first 12 hex characters are cast through `::bit(48)::bigint` (`stuck.ts:23-27`). A bigint lock shows as classid = high 32 bits, objid = low 32 bits, objsubid = 1, and `stuck.ts:31` decodes exactly that. The integration test `stuck-checking.int-spec.ts:287` asserts the two derivations are equal.
- Collision or squatting can only make a row look busy and stay `checking`, never make it stuck early. The evaluator lock is a session `pg_try_advisory_lock` on its own connection (`apps/api/src/db/tenant-database.ts:424-434`). A crash ends the session and frees the lock, which is the recovery trigger. A collision with an unrelated bigint advisory key, such as the paste xact lock, sweep, browser mutex or another Candidate's evaluation key, can only keep a row from counting as stuck while that lock is held. That failure is safe, and the odds are about 2⁻⁴⁸ per pair. Runtime SQL cannot take arbitrary session locks (`scoped-statement.ts:121-122` denies session advisory functions in scoped statements), so a Candidate cannot hold another Candidate's key.
- The probe adds load on every list request (Low). `listAggregate` now evaluates `stuckSql` on every row the Candidate holds (`job-postings-query.ts:255`). The `not in (subquery)` is uncorrelated, so Postgres plans it once as a hashed subplan. The sha256 is computed per row and short-circuits only if the planner orders `status = 'checking'` first. See SEC-R2-01.

### (3) Migration 0032: safe

- `apps/api/src/db/migrations/0032-stuck-checking.ts:24-31` adds `checking_since timestamptz not null default now()`. Adding a column with a constant default does not rewrite the table and does not touch RLS, policies or `force row level security`. Runtime DML comes from table-level default privileges (`migrate-and-grant`, and the note in `0022-candidate-binding.ts:39`), so the new column is covered with no new grant. It adds no role, function or `SECURITY DEFINER`.
- `down` deletes the marker and drops the column. That is lossless for every pre-existing column; only the recovery timestamp is lost, which is intended. Down then up is covered by `stuck-checking-migration.int-spec.ts`. `SCHEMA_MARKERS` gates boot (`boot-marker.int-spec.ts`, QA PASS).
- Rows already `checking` at ship get the migration's `now()` and become recoverable 15 minutes later. The migration changes no status and queues no job (`stuck-checking-migration.int-spec.ts:86`).

### (4) Spend, D13, loops and manual-only: hold

- D13: `checkAgain` moves rows to `waiting_to_be_checked` and enqueues nothing unless `evaluationAllowed` (`discovery.repository.ts:345, 352`). `requeueStuck` returns nothing for a non-allowed scope (`:370`). The evaluator still runs `deferIfNotAllowed` before anything that can spend (`posting-evaluator.ts:66`). Every paid call still reserves through `SpendLedger` inside `gateway.generateObject`, and recovery adds no other path to the model.
- Cost pause: `markWaitingIfClaimable` (`discovery.repository.ts:567-577`) only moves rows that are in a claimable state, so a duplicate job cannot regress a verdict.
- No loops. Each claim sets `checking_since = now` (`:347`, `:378`), so a row is not stuck again for 15 minutes. `requeueStuck` sends one job per claimed row per daily run. A duplicate job (no singletonKey) gets `"locked"` from `exclusiveEvaluation` (`:328-330`) or fails `moveToChecking`'s status gate (`:531-541`), so it reaches no reservation. The probe runs before the UPDATE, and an evaluation could start in between. Even then, the evaluator holds the lock before `moveToChecking`, and the second job gets `"locked"`. That race cannot cause a double spend.
- Manual-only: recovery writes only `candidate_posting.status` and `checking_since`. It never touches `job_posting.apply_mode`, `origin` or `application`. The `job_posting_pasted_manual_check` CHECK and the `409 manual_application_only` guards (C-17 to C-21) are untouched by this diff.
- `pasted-description-store.ts:136, 216` set `checking_since` on insert and replace. The replace stays refused while the row is `checking` (`:100, :120`), so C-37 still holds: a verdict for old text cannot land after a replace. After recovery, a re-paste is accepted again, as intended (`stuck-checking-pasted.int-spec.ts:241`).

### (5) Logs and errors: clean

- New log lines carry counts only (`discovery-jobs.ts:138`) or `error.name` only (`:152`). Recovery logs no posting text, title, company or id list. Job payloads carry ids only. C-31 holds for this diff.

## Vulnerability findings

| ID | Severity | Component | Description | Recommended fix |
|---|---|---|---|---|
| SEC-R-02 | Medium → **Resolved (accepted remaining gap)** | Discovery recovery | Pasted rows stranded in `checking` are now recovered by Check again after 15 minutes, by any Candidate allowed to evaluate, and by the 08:00 run for the Operator. Remaining gap: no recovery at boot, and the scheduled run is Operator-only (D13), so an invitee's row waits until they press Check again (`discovery-jobs.ts:146-149`). This is an availability issue only. | Already tracked: EPIC-0002 slice D must recover every Candidate (AC-7.14). Optional: run `requeueStuck` once at worker boot. |
| SEC-R2-01 | Low | `listAggregate` / `stuckSql` | Each list request scans `pg_locks`, which briefly takes the lock-manager partition locks, and may hash every row the Candidate holds. With no per-Candidate rate limit (SEC-R-04), heavy list polling adds contention on the shared lock manager. | Monitor it. If it shows up, compute `stuck` only for `status = 'checking'` rows (`case when cp.status = 'checking' then … end`) and add an index on `(candidate_id) where status = 'checking'`. |
| SEC-R2-02 | Low (informational) | Advisory key namespace | Evaluation keys are unsigned 48-bit values in the same single-bigint advisory namespace as other keys, such as the 52-bit paste lock (`pasted-description-store.ts:38`). A collision only makes a row look busy (fail-safe), never stuck early, and never grants a claim. | None needed. Optionally switch to the two-int form `(class, key)` with a dedicated class for evaluations. |
| SEC-R2-03 | Low (doc) | `discovery.repository.ts:932` | The comment says "52-bit", but the key is effectively 48-bit (`readUIntBE(0, 6)`). `stuck.ts:16` says 6 bytes. If someone later "fixes" the TS to 52 bits, the SQL twin would silently diverge and break recovery. That would be availability only, and `stuck-checking.int-spec.ts:287` would catch it. | Change the comment to 48-bit, or drop the no-op `% 2 ** 52`. |

Carried over unchanged: SEC-R-01 (Low), SEC-R-03 (Low), SEC-R-04 (Medium, accepted POST-LAUNCH; recovery adds at most one claim per stuck row per 15 minutes, still bounded by the ceilings), SEC-R-05 (Low).

## Authentication and authorization review

- This diff adds no new route. Check again keeps its existing session auth and runs in the session Candidate's scope. `requeueStuck` runs only in the Operator scope from the scheduler.
- Authorization comes from the explicit `candidate_id` pins plus RLS (0017 `candidate_posting`, and 0031 `job_posting_owner` with 0022 `bound_candidate()`). Nothing in this diff bypasses either.
- No admin flow and no elevated privilege are added. `pg_locks` is readable by PUBLIC by default, so this is not a new grant.

## Secrets and credentials review

No new secrets, configuration or environment variables. Not applicable to this diff.

## Dependency and supply chain risks

No new dependencies. The SQL `sha256()` and `convert_to()` are built into Postgres 11 and later, and the TS uses `node:crypto` `createHash`.

## Data handling and privacy

The one new field, `candidate_posting.checking_since`, is a timestamp. It is covered by the existing RLS and is never returned in a response. Recovery logs counts only. No posting text reaches logs, errors or job payloads.

## Blockers

None.

## TL;DR

**PASS WITH NOTES, no blockers** on candidate `b3a9b7d6`. SEC-R-02 is resolved, with the remaining gap accepted: recovery comes from Check again or the Operator-only 08:00 run, not at boot (EPIC-0002 slice D).

- **Isolation holds.** Recovery (`checkAgain`, `requeueStuck`, `stuckSql`) is pinned to the scope Candidate under `tenant.run`, with RLS (0017, 0031 and 0022) as backstop. The real-DB test shows an invitee's private pasted row is untouched by another Candidate's recovery.
- **The `pg_locks` probe** only reads lock state and never takes a lock. It is scoped to the current database and returns only a boolean about the caller's own rows. The SQL key and the TS key are byte-identical (48-bit, tested).
- **Migration 0032** adds one column with a constant default. RLS and grants are unaffected, and down is lossless.
- **Spend, D13 and manual-only hold.** Spend still reserves through SpendLedger, and D13 applies on every path. Claiming restarts the 15-minute clock, so there are no loops. Duplicate jobs stop at the evaluation lock or the status gate, and recovery never touches `apply_mode`.
- **Logs** carry counts and `error.name` only.
- **Low notes:**
  - SEC-R2-01: every list request scans `pg_locks`.
  - SEC-R2-02: a shared advisory key namespace can only make a row look busy, never stuck early.
  - SEC-R2-03: a "52-bit" comment on a 48-bit key.
