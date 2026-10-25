# EPIC-0006 security review (candidate pass, step [7])

**Verdict: FAIL.** One High finding (SEC-601) must be fixed. Every other threat-model check passes, or passes with a note.

- **Reviewer:** a fresh Security session. I did not write the threat model, any product code or any test. I made no product change.
- **Candidate:** branch `epic-0006/role-relevance` at `bb4d6f9` (tree `38be562`). Base `origin/main` `c01f56b`. Epic diff: `git diff c01f56b...bb4d6f9`. While this review ran, HEAD moved to `e3e19f8` (`test-plan.r2.md`) and then to `9d82aa8` (`code-review.md`). Both commits change documents only; `git diff --stat bb4d6f9..HEAD -- apps packages docker-compose.yml` is empty.
- **Inputs:** `threat-model.md` (TM-01..07, CHK-1..38), `architecture.r1.md`, `api-contract.r1.md`, `prd.r3.md`, `devops-config.md`, `backend-spec.md`, `test-plan.r2.md` (QA gate: all required checks pass), `design-review.md`.
- **Method:** I read the code for every CHK and cite the tests that cover it. I ran four extra checks:
  - Scratch integration probes on Testcontainers Postgres as the runtime role (`vitest --project integration --maxWorkers=4`): `test/zz-secprobe*.int-spec.ts`, deleted afterwards and not committed.
  - A Node probe of the date parsers under three `TZ` values.
  - A contracts probe of the criteria schema.
  - A secret scan of the full epic diff.
  
  I used no `eve-*` container and not the live DB.

### Threat model

| Actor | Attack vector | Potential impact | Likelihood |
|---|---|---|---|
| Signed-in Candidate: the Operator in normal use, or a malicious invitee | About 10 `POST /v1/job-postings/links` with new, visible ATS links inside one model-call window (≤ 60 s), or concurrently | The api's database pool deadlocks for good (SEC-601). Every route that touches Postgres hangs, including `/v1/health`, until the api restarts. | Med |
| Thief of the Operator's session | Repeated Check again after provider errors | Re-spends up to the USD 50 monthly ceiling, which bounds it (TM-03) | Low |
| Hostile job board or ATS tenant | Crafted posted-date values in feeds | Wrong visibility, or a source read aborting. Mitigated: the parsers are strict and never throw (CHK-17..22). | Low |
| Compromised api process or SQL foothold with the runtime role's DML on `pgboss` | Forged `evaluate.posting` job naming another Candidate | Spend or writes as that Candidate. Mitigated: the worker gate drops the job before spend (TM-01, CHK-9). | Low |
| Careless migration author | `0020` weakening RLS, or dropping the wrong constraint | Mitigated: no policy, grant or function changes, and the constraint lookup refuses unless exactly one matches (CHK-28..32) | Low |

### Vulnerability findings

| ID | Severity | Component | Description | Recommended fix |
|---|---|---|---|---|
| SEC-601 | **High** | backend: `discovery.repository.ts:255` `exclusiveEvaluation` → `tenant-database.ts:117-127` `tryWithSessionLock`; `posting-evaluator.ts:49-51`; api pool `create-database.ts:46` (`max: 10`, no `connectionTimeoutMillis`) | **The TM-04 lock can starve the api pool, so the api deadlocks for good.**<br>Mechanism:<br>1. Each evaluation checks out one pooled connection to hold `pg_try_advisory_lock`.<br>2. Its body (`deferIfNotAllowed`, `hideIfHidden`, `readControl`, ledger reserve and settle) then needs a **second** connection from the same 10-connection pool.<br>3. The api runs pasted-link evaluations in the background with no concurrency bound (`discovery.service.ts:233-245`).<br>4. Once ten evaluations overlap, all ten connections are lock holders, each waiting for a connection that never frees. pg-pool waits with no timeout.<br>Evidence:<br>- Probe A: 12 concurrent `PostingEvaluator.evaluate` calls on hidden postings (no model call) gave `TIMEOUT` after 30 s, and `app.close()` then hung. With 9 they finished in 31 ms.<br>- Probe B, over real HTTP as the Operator: 12 parallel pastes of new visible Lever links, model replies held. The paste responses never returned, and teardown failed with `55006 There are 10 other sessions using the database`. With 8, the pastes returned 201, and `GET /v1/job-postings` answered 200 in 13 ms.<br>Any signed-in Candidate can trigger it. A non-Operator's evaluation also takes the lock before `deferIfNotAllowed`. Recovery needs an api restart, and compose does not restart unhealthy containers (`docker-compose.yml:101` comment). The worker is unaffected: pg-boss defaults to `batchSize 1`, `localConcurrency 1`. No test runs more than about two concurrent evaluations, so QA could not catch this. | **BLOCKER[backend-engineer].** Make the exclusive claim hold no pooled connection while it waits for other connections. Preferred: a compare-and-set claim row or token in a short transaction (for example `checking` → claimed by `attempt_id`, released at the verdict), or `pg_try_advisory_xact_lock` inside each short transaction plus a claim column. Alternatives: hold the lock on a dedicated client outside the request pool, or bound background evaluations in the api below `max - 2` with a semaphore. Also set `connectionTimeoutMillis` so starvation fails fast instead of hanging. Add a regression test: ≥ 12 concurrent evaluations (and ≥ 12 concurrent pastes) all finish, and `/v1/health` still answers. Re-verify CHK-11 after the change. |
| SEC-602 | Low | backend: `check-again` route (TM-03); `links` route (pre-existing) | Neither route has a rate limit. Check again re-spends on `provider_error`/`timed_out` rows on each press, and the USD 50 ceiling bounds that. I found no abuse beyond the ceiling on the Check again path itself. It runs no evaluation in the api, so it does not reach SEC-601: 15 parallel presses returned 200 with a total of 5 for 5 rows. Paste is the path that reaches SEC-601. | **Accepted risk** for Check again (owner decision TM-03). Recommendation: reuse `SlidingWindowLimiter` on both routes, for example 6 per 10 minutes per session → `429`. A paste limit also narrows SEC-601, but does not fix it. |
| SEC-603 | Low | backend tests | Some controls are proven only by my scratch probes or by inspection, with no committed test:<br>- CHK-5: claim plus enqueue rollback when `enqueue` throws.<br>- CHK-21: `__proto__` fixture.<br>- CHK-19: one bad date within a 100-posting source.<br>- CHK-30: the constraint lookup refusing on 0 or 2 matches.<br>- CHK-7: a ~929-row claim under the 5 s timeout. | Add these as regression tests, so a later refactor cannot silently undo them. |
| SEC-604 | Info | `posted-date.ts:43-58` | Offset-less ISO date-times are read as UTC for **every** source, not only Remotive as the threat model asked. This follows `prd.r3` AC-5.4 ("a date-time with no offset is UTC"). The parser never reads the process TZ: the probe output is identical under `Africa/Lagos`, `America/Los_Angeles` and `Pacific/Kiritimati`. The parser also accepts `+hhmm`. | None. Recorded as a deliberate PRD decision. |

### CHK table (candidate `bb4d6f9`)

| CHK | Result | Evidence |
|---|---|---|
| 1 | PASS | `discovery.controller.ts:65-76`: no `@Public`/`@PublicWrite`, POST only, global `AuthGuard`. Tests: `role-relevance-board.int-spec.ts:242` (401, and 403 on a wrong CSRF token, nothing claimed, no job); `check-again-and-criteria.epic-0006.int-spec.ts:237,243`. |
| 2 | PASS | `checkAgainRequestSchema = z.object({}).strict()` (`contracts/discovery.ts:461`). The controller maps only an absent body to `{}` (`:75`). `role-relevance-board.int-spec.ts:233` (`{postingIds}`, `{candidateId}`, `[]`, `null`, `"x"`, `{"":1}` → plain 400, nothing claimed, no job). `check-again…:292` (the `?candidateId=` query is ignored). |
| 3 | PASS | `cross-candidate.cases.ts` row plus `cross-candidate.int-spec.ts:192`. `check-again…:327` ("every queued job's `candidateId` = Ada; Kofi's rows unchanged"). |
| 4 | PASS | `discovery.repository.ts:272-277`: `cp.candidate_id = ${candidateId}::uuid`, status `in ('evaluation_failed','not_checked')`, `and ${visibleSql("p", ctx)}`, under `tenant.run` (RLS). Second press → 0: `role-relevance-board…:213`, `check-again…:175`. |
| 5 | PASS (probe) | `evaluation-queue.ts:37-44` inserts with `{ db: fromKysely(trx) }` inside the `checkAgain` transaction. Probe: `enqueue` made to throw → 500, the row stays `evaluation_failed/provider_error`, 0 `evaluate.posting` jobs. No committed test (SEC-603). |
| 6 | PASS | `evaluationAllowed` (`evaluation-allowed.ts:7-9`) sets `movedTo`, and no enqueue happens for non-Operators (`discovery.repository.ts:279`). `check-again…:338`: 0 jobs, 0 Anthropic requests, 0 spend rows. |
| 7 | NOT RUN (low risk) | One `UPDATE … FROM … RETURNING` over the Candidate's rows. No ~929-row timing test exists (SEC-603). If the transaction fails, it rolls back as one unit (CHK-5 probe). |
| 8 | PASS | `role-relevance-board…:221` (12 rows, two parallel presses, disjoint) and `check-again…:207` (50). Probe: 15 parallel presses, 5 rows, total 5. |
| 9 | PASS | `worker/discovery-jobs.ts:87-99`: UUID check on both IDs, then `candidateIdentity` (`tenant-database.ts:130`), then `evaluationAllowed` (role `operator` **and** state `active`), then drop with an IDs-only log, all before `CandidateScope.run` → evaluator. Tests: `discovery-worker.int-spec.ts:127-160` (unknown, malformed, active non-Operator, revoked Operator): no outbound request, no write, no spend. `deleting` is covered by the `state === "active"` rule (not tested separately). |
| 10 | PASS | `posting-evaluator.ts:54-62`: `deferIfNotAllowed` and `hideIfHidden` run before `readControl()` and `gateway.generateObject`. Tests: `role-relevance-board…:264` (4 prior states → `hidden`, spend unchanged, 0 requests); `ingestion-and-evaluation…:732`. |
| 11 | PASS (but see SEC-601) | `pg_try_advisory_lock` is database-wide, so it covers api and worker. Probe: while one evaluation held the lock, a second for the same pair returned `not_claimed`. The same mechanism causes SEC-601, so this check must be re-run after the fix. |
| 12 | PASS | `discovery.repository.ts:303-321` (`waitingIds` ANDs `visibleSql`); `spendTick` runs `asOperator` (`discovery-jobs.ts:101-112`). `discovery-worker.int-spec.ts:116`. |
| 13 | PASS | Contracts probe: `__proto__`, `constructor`, `toString`, `hasOwnProperty`, `valueOf` → `unknown_entry` (`roleFamilySchema.safeParse`, not an object lookup). A 100k-element array gives 1 issue (`too_big`) in 0.2 ms. `role-relevance.spec.ts:179-180` (14 entries → one `too_many_entries`); `check-again…:463`. |
| 14 | PASS | The only family-keyed plain-object lookup is `TIER[a.family]` (`rules/ranking.ts:140`), and the family comes from `classifyTitle` (code), not from the request. Request families are parsed by `z.enum`. |
| 15 | PASS | `0020-role-relevance.ts:73-75` CHECKs (cardinality 1..13, `<@` the allowed set). `role-relevance-migration.epic-0006.int-spec.ts:197`. |
| 16 | PASS | `.strict()` request schema; probe `candidateId` → fails. `check-again…:503` (400, neither Candidate changes). |
| 17 | PASS | `posted-date.ts`: anchored ISO and RFC 822 regexes, round-trip `calendarInstant`, `Number.isSafeInteger` epochs, AC-5.4 bounds, `Number.isFinite` before any `toISOString`. Probe, every threat-model row: Feb 30, `24:00`, `"1"`, `"2026"`, `"Oct 2026"`, `+275760…`, `+24:00`, lower-case `t`/`z`, two-digit year with `EST`, `1e308`, `NaN`, `Infinity`, `-0`, negatives, floats, a numeric string in an epoch field, non-strings → `null`. 2024-02-29 is valid and 2023-02-29 is null. No throws. `posted-date.spec.ts` covers the same. |
| 18 | PASS | The probe's full output hash is identical under `TZ=Africa/Lagos`, `America/Los_Angeles` and `Pacific/Kiritimati`. The code uses only `Date.UTC` and explicit offsets. |
| 19 | PASS (inspection + probe) | Parsing is total, so it cannot throw. Each posting resolves on its own in `discovery-pipeline.ts:203` (`resolvePostedDate(posting.postedDate, now)`). No 100-posting fixture test (SEC-603). |
| 20 | PASS | Probe: 10,000-character adversarial strings for RFC 822 and ISO take ≤ 0.014 ms; 200k whitespace takes 0.29 ms. Both regexes are linear, with no nested quantifiers. There is no 64-character cap, and none is needed. |
| 21 | PASS (probe) | Date fields are read from `z.object` keys (`z.unknown().optional()`). `JSON.parse` makes `__proto__` an own key, so `item.date` stays `undefined` and `({}).date` stays `undefined`. No committed fixture (SEC-603). |
| 22 | PASS | Grep of the epic diff: no `Date.parse`/`new Date(` on raw source values outside `posted-date.ts`. `visibility.ts:57` parses a self-built `YYYY-MM-DDT00:00:00Z`. Response mappers read `posted_at` from the DB row (`discovery.service.ts:356-359`). |
| 23 | PASS | Each gate ANDs `visibleSql` or calls `hiddenReason`, with `ctx` from the same transaction's criteria row:<br>- `documents.repository.ts:66-78,100`<br>- `submission.repository.ts:347-358` (`isRanked`, used by `dropUnlessRanked` and `markSubmitting`)<br>- `submission-state.service.ts:126`<br>- `sample.repository.ts:116`<br>- `notification.repository.ts:286-306`<br>- `waitingIds`, `listAggregate` and `rankedRows` (`job-postings-query.ts:110,221-233`)<br>`submission.service.ts:170` is an early status pre-check; the locked claim then re-checks visibility. |
| 24 | PASS | `visibility.ts:80-86` takes a `CandidateTx` and uses `executeTakeFirstOrThrow`. Probe as the runtime role: a scope with no criteria row throws, and the Operator's ID under another scope throws (RLS). There is no fallback. |
| 25 | PASS | `sql.lit` only on constants: `visibility.ts:119` (reason names), `job-postings-query.ts:79-80,122` (TIER, statuses). Targets, cutoff and floor are bound (`visibility.ts:101-110`). No `sql.raw` in the discovery code. |
| 26 | PASS | `job-postings-visibility.epic-0006.int-spec.ts:620-735` (per-candidate block) over HTTP. `createTestApp` uses `database.url`, the runtime role, with forced RLS. |
| 27 | PASS | `visibility-agreement.int-spec.ts:25-60`: null and real titles × pre-filter × families (including null) × every marker × dates (null, age 60 at `2026-08-24T23:00Z`, age 61 at `22:59:59.999Z`, the near future) × contexts (defaults, data-only, just before WAT midnight). |
| 28 | PASS | Grep of `0020-role-relevance.ts` for `disable row level`, `no force`, `drop/create policy`, `create function`, `security definer`, `set role`, `session authorization`, `grant`, `revoke`, `create view`: none. |
| 29 | PASS | `set_config('eve.candidate_id', '', true)` after the Operator read (`:135`) and after the per-Candidate loop (`:189`). The settings are transaction-local, and a failure rolls back. Probe as runtime after migration: an unscoped count of `candidate_posting` + `job_criteria` = 0; `relforcerowsecurity` is true on the RLS tables; 0 `prosecdef` functions in `public`. `row-level-security.int-spec.ts:175` (policy and force snapshot) passes in the QA full run. |
| 30 | PASS (inspection) | `0020-role-relevance.ts:103-108`: a `pg_constraint` lookup by `conrelid`, `contype='c'` and a definition mentioning `status`; it throws unless exactly 1 row matches; it drops by `sql.id`. `role-relevance-migration.int-spec.ts:131` checks the resulting definition. No 0- or 2-match unit test (SEC-603). |
| 31 | PASS | `sql.raw` only in `textArray`/`inList` (`:56-57`), over code-constant arrays. Titles, IDs and families go in bound `unnest(${ids}::uuid[], ${families}::text[])` (`:140-142,149-151`). `0020-frozen.spec.ts:78` checks that the file imports no app code. |
| 32 | PASS | `:81` writes `{ migration, familiesBefore, familiesAfter, hidden: [{ candidateId, hidden: {4 ints} }] }`. It is parsed in `role-relevance-migration.int-spec.ts:184` and `…epic-0006…:353`. No titles, emails or criteria. |
| 33 | PASS | `documents.repository.ts:74-76`: not held → `not_found` before the hidden check. `submission-state.service.ts:122-126`: the Application lookup under RLS → 404 before `postingHiddenFor`. Tests: `role-relevance-board…:347,361` (a random Application ID's `/sample` → 404); `job-postings-visibility…:608`. |
| 34 | PASS | `api-exception.ts:100-101` holds the fixed copy-deck text. `toEqual({ error: { code: "posting_hidden", message } })` with no other keys (`role-relevance-board…:343`, `job-postings-visibility…:583,601`). |
| 35 | PASS | `docker-compose.yml:117-121`: the worker gains exactly `ANTHROPIC_API_KEY: ${ANTHROPIC_API_KEY:-}` and `ANTHROPIC_MODEL: ${ANTHROPIC_MODEL:-claude-haiku-5-5}`, with no literal value. `browser` and `egress` are unchanged. `SUBMISSION_FORM_AGENT_ENABLED` defaults to `0` (`:82,:125`). `.env*` is git-ignored (`.gitignore:91`). `env-isolation.spec.ts:69-84`. |
| 36 | PASS | Grep of the epic diff for logs of `readApiKey`, `apiKey`, `process.env.ANTHROPIC`, `config.anthropic` or `JSON.stringify(config)`: only a test assertion that sent keys are not real (`:7586` in the diff) and documentation. The new log lines hold IDs and counts only: `discovery.service.ts:256`, `discovery-jobs.ts:90,95`, `posting-evaluator.ts:59`. |
| 37 | PASS | Full diff scan (28,767 lines) for `sk-ant-`, `-----BEGIN`, `password=`, `AKIA…`, `ghp_`, `xox[bp]-`, `AIza…` and high-entropy tokens: only the synthetic `sk-ant-test-0000` in the Gherkin and DevOps docs. No real secret. |
| 38 | PASS | `posting-evaluator.ts:56` calls `deferIfNotAllowed` (the same `evaluationAllowed`) first, so a non-Operator's `checking` row → `waiting_to_be_checked`. `role-relevance-board…:279`: 0 model requests. (SEC-601 still affects this path, because the lock is taken first.) |

### Authentication and authorization review

- **Sessions:** unchanged. Server-side session with `__Host-` HttpOnly/Secure/SameSite=Lax cookie. The global `AuthGuard` checks the session and `x-csrf-token`. The new route is not public and has no GET alias.
- **Credentials:** no new ones.
- **Authorization:**
  - Every new query runs in `TenantDatabase.run` with forced RLS and names `candidate_id` from `CandidateScope`. Bodies are strict.
  - The worker no longer trusts the job payload's `candidateId` (TM-01 closed).
  - The paste path applies the D13 rule (TM-05 closed).
  - Ownership 404 comes before the hidden 409 (TM-02 closed).
  - `candidateIdentity` reads the identity table without scope. That is acceptable: it returns role and state only, and the worker gate uses it before any scoped work.
- **Elevated flows:** the Operator role is read from the identity table only. `0020` runs as the owner, resets its scope setting, and changes no policy, grant or function.
- **Bypass found:** none. The open issue is availability (SEC-601), not authorization.

### Secrets and credentials review

| Secret | Where | Handling | Acceptable | Change needed |
|---|---|---|---|---|
| `ANTHROPIC_API_KEY` | `.env` → compose → api and **worker** | Env only, `${…:-}` default, read through the config; not logged, not in job data; not passed to `browser` or `egress` | Yes | None |
| `ANTHROPIC_MODEL` | compose | Not secret | Yes | Ops: keep the `SPEND_*` prices in step with the model |
| `DATABASE_URL` / owner URL | compose | Runtime and owner roles separate; `0020` adds no grants | Yes | None |
| Test keys | `test-app.ts` | Synthetic sentinels | Yes | None |

### Dependency and supply chain risks

- `git diff c01f56b...bb4d6f9 -- '**/package.json' pnpm-lock.yaml` is empty, so there are no new dependencies. The date parsing is hand-written; there is no date library.
- `pg-boss` is now also used as a send-only producer in the api (`EvaluationQueue`, its own pool `max: 2`, `migrate: false`). That is acceptable.
- The Vite `contractPreview` plugin applies only to the dev server (`apply: "serve"`) behind `EVE_PREVIEW=1`. `preview.html` is not a build input, so nothing reaches the production bundle.

### Data handling and privacy

New data:
- Shared public job facts: `posted_at`, `posted_date_kind`, `seniority_marker`, reclassified `role_family`.
- Per-Candidate preferences under forced RLS: `target_role_families`, `seniority_floor`.

Responses expose only parsed date fields; raw feed values are never stored or echoed. The cross-tenant leak risk is low, and the tests confirm per-Candidate counts, ranks and reasons. No new PII.

### Security checklist

- [x] TLS unchanged; no new public route.
- [x] Secrets only in env; worker key per CHK-35..37.
- [x] Dependency scan: no new packages.
- [x] Input validation: CHK-2, CHK-13..22.
- [ ] Rate limiting: none on Check again or paste (SEC-602; Check again accepted as TM-03). The criteria save limit (SEC-006) is unchanged.
- [x] Access control and tenancy: CHK-1, 3, 9, 23..26, 33, 38.
- [x] RLS integrity after migration: CHK-28..32.
- [x] Spend safety: CHK-6, 10..12; TM-01 and TM-05 fixed.
- [ ] **Availability: the api database pool must not deadlock under concurrent evaluations (SEC-601).**
- [x] Logging: IDs and counts only.
- [ ] Backups: a verified backup before `0016`→`0020` is a DevOps runbook step (`devops-config.md`), not verifiable in code.
- [x] Transactions: claim plus enqueue are atomic (CHK-5). The CHK-7 timing was not run.

### Overall risk rating

**Medium.** Confidentiality and integrity controls are solid:
- Every new path is tenant-scoped under forced RLS.
- Spend is gated in three places by one `evaluationAllowed` rule.
- The parsers are strict and total.
- The migration leaves RLS untouched.
- No secrets leak.

The rating is not Low because of SEC-601. Ten overlapping evaluations, which any signed-in Candidate or the Operator's normal pasting can produce, deadlock the api's connection pool for good. That takes down the dashboard and health checks until a manual restart. It is a self-inflicted denial of service introduced by this epic's TM-04 fix.

### TL;DR for the engineering manager

The role-relevance work handles tenant data and spend correctly:
- Check again is CSRF-protected and claims only the caller's rows.
- The worker refuses jobs for any Candidate other than the active Operator.
- Pasting no longer spends for non-Operators.
- Date parsing is strict, and the migration leaves row-level security untouched.
- No secret is committed or logged.

One issue must be fixed before release. The new "only one evaluation at a time per posting" lock holds a database connection while it waits for another. Ten overlapping evaluations, such as ten links pasted within a minute, use up all ten api connections, and the api hangs until someone restarts it. I reproduced this with 12 concurrent evaluations and with 12 real paste requests; with 8 or 9 everything works.

The fix is small and local to the backend: make the claim hold no connection, or bound concurrency, and add a fail-fast pool timeout. The missing rate limit on Check again is an accepted risk, bounded by the monthly spend ceiling.

Recommendation: **do not release** until SEC-601 is fixed and re-verified. Everything else may proceed.

### Cost reporting

Mode: reporting_only. Estimate unavailable: this session has no pricing or attempt telemetry. Actual cost unavailable.

### Blockers

- BLOCKER[backend-engineer]: SEC-601 (High). The TM-04 advisory lock (`discovery.repository.ts:255` → `tenant-database.ts:117-127`) holds one pooled connection while the evaluation body needs another from the same `max: 10` pool (`create-database.ts:46`, no `connectionTimeoutMillis`). Unbounded background paste evaluations in the api (`discovery.service.ts:233-245`) therefore deadlock the pool at ≥ 10 overlapping evaluations.
  - Expected: concurrent evaluations and pastes all finish, and the api stays responsive.
  - Actual: 12 concurrent evaluations never finish, and 12 parallel pastes never get a response (`55006 … 10 other sessions`). 8 or 9 succeed.
  - Repair: an exclusive claim that holds no connection while waiting (a CAS claim token or a transaction-scoped lock), or a dedicated lock client or a bounded semaphore; plus a pool `connectionTimeoutMillis`; plus a regression test with ≥ 12 concurrent evaluations and pastes. Re-verify CHK-11 and CHK-38.
