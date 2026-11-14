# EPIC-0008 Security candidate review

**Verdict: PASS. No blockers.** I verified all nine required checks (T8-1 to T8-9, T8-11) on candidate `0606f05877279578153d6d624aa4c254ec1bd9a1` against base `d5dbf1b`. The verdict rests on code reading, fresh-migrate catalog queries, a full statement log and command output. There is no Critical, High or Medium finding. The open items are Low or Info follow-ups, and none is a required check. This verdict does not approve merge or deployment.

## Identity, independence and method

- I am a fresh Security session. I did not write the threat model, the contract or any candidate code.
- I made no change to the candidate. Its `git status --porcelain` showed 0 lines at the start and at the end, and HEAD did not move.
- All probes ran in a detached throwaway worktree at `0606f05` under `/var/folders/85/_62w7s6936v3_66s0tjcs_kr0000gn/T/kilo/sec-e8`. I removed that worktree afterwards and confirmed with `git worktree list`.
- The probes ran against a Testcontainers `postgres:17-alpine` with `log_statement=all`, migrated by the production `migrateAndGrant` path.
- Retained evidence is in `.runs/epic-0008/security-review/`:
  - `sec-e8-int.log`: 15 files, 510/510 tests passed.
  - `sec-e8-int2.log`: 12 files, 535/535 tests passed.
  - `statement-log-summary.txt`.
  - The raw statement log was not retained (see the T8-5 row).
- I also used QA evidence from `qa-gate.r2.md`: 7,322 api, 2,633 web and 857 contracts tests passed, and e2e passed 276/276 twice.
- Product code is unchanged from `9db7488` to `0606f05` (`qa-gate.r2.md`, check B). This review applies to the `0606f05` tree.

## Per-check evidence (required checks)

| Check | Result | Evidence |
|---|---|---|
| **T8-1 (a)** The write takes no client-supplied id. | Pass | `stack-posts.repository.ts:117-127`: `saveVerification` gets `candidate_id` only from the `tenant.run((trx, candidateId) …)` callback. The upsert is `onConflict(candidate_id).doUpdateSet({verified_on, verification_basis, updated_at})`. `at` is `this.clock.now()` (`stack-posts.service.ts:91`). The response is rebuilt through `toFeedsResponse`, with no `returning *` spread. The controller (`stack-posts.controller.ts:50-58`) passes only `parsed.data` from the strict schema (`packages/contracts/src/stack-posts.ts:161-171`, `.strict()`). |
| **T8-1 (b)** Body, query and header ids from another Candidate | Pass | `qa-stack-feed-own-record.int-spec.ts:242` (body `candidateId` or `singleton` returns 400). `:536` and `stack-feed-own-record.int-spec.ts:510-511` (`?candidateId=` and `X-Candidate-Id` return 200; only the caller's row changes). Both files passed in both of my runs. |
| **T8-1 (c)** RLS stops a write to another Candidate's row. | Pass | My probe ran as `ja_runtime` with `eve.candidate_id = A`. `insert … (B) … on conflict do update` failed with `new row violates row-level security policy for table "alert_feed_candidate_verification"`, and B's row was unchanged (`"B basis"`). `stack-feed-isolation.int-spec.ts` ISO:31 covers insert, update, delete and re-key. |
| **T8-1 (d)** No `isOperator` in `stack-posts/` | Pass | `grep -rn isOperator apps/api/src/stack-posts` matches only the guard spec itself (`stack-posts-separation.spec.ts:69, :94-95`). All three checks and both methods are deleted (diff of the controller, service and repository). |
| **T8-1 (e)** Who names the new table | Pass | `grep -rln alert_feed_candidate_verification apps/api/src` lists only `0022-…ts`, `db/schema.ts`, `stack-posts.repository.ts`, `stack-posts-summary.ts`, and the guard spec. Guard (c) (`stack-posts-separation.spec.ts`) asserts that the repository is the only writer, and it passes. |
| **T8-4 (a)** Forced RLS and the policy text after a fresh migrate | Pass | `pg_class`: `alert_feed_candidate_verification` has `relrowsecurity=true` and `relforcerowsecurity=true`. `pg_policies` has exactly one policy, `alert_feed_candidate_verification_candidate`: `cmd=ALL`, `roles={public}`, `PERMISSIVE`, `qual = with_check = (candidate_id = (NULLIF(current_setting('eve.candidate_id'::text, true), ''::text))::uuid)`. This is byte-equal to `hiring_feed_verification_candidate` and `stack_post_candidate`, and my probe asserted the equality. The constraints are `PRIMARY KEY (candidate_id)`, `FOREIGN KEY (candidate_id) REFERENCES candidate(id) ON DELETE CASCADE`, and the 1–500 `char_length` check. |
| **T8-4 (b)** No scope means no rows | Pass | As `ja_runtime` with no scope, with rows present: `select count(*)` returned 0, an insert failed the RLS policy, and `current_setting('eve.candidate_id', true)` was `''`. |
| **T8-4 (c)** Classified as RLS | Pass | `row-level-security.int-spec.ts` puts `STACK_FEED_VERIFICATION_TABLES` in `RLS_TABLES` and in the classified list (diff). It passed. |
| **T8-4 (d)** Deleting a Candidate removes the row. | Pass | `stack-feed-isolation.int-spec.ts` ISO:114 passed: the row, feeds and posts cascade, and the other Candidate's rows stay byte-equal. |
| **T8-4 (e)** `ownStackRecordIn` filters explicitly. | Pass | `stack-posts.repository.ts:322-329`: `.where("candidate_id", "=", candidateId)` on the transaction it is given. The statement log shows `… from "alert_feed_candidate_verification" where "candidate_id" = $1` on every runtime read. |
| **T8-3 (a)** Migration guard, binding and scope | Pass | `0022-…ts:49-56`: `operators.rows.length === 1` and `legacy.rows[0]?.n === 1`. The id goes through the `sql` template, not `sql.raw`; the only `sql.raw` is the constant policy expression. The statement log shows `select $1::uuid, verified_on, verification_basis, updated_at from alert_feed_verification` with `$1` bound. `set_config(…, $1, true)` comes before the insert, and `set_config('eve.candidate_id', '', true)` comes after it. In the template, the whole migration ran between one `begin` and one `commit`. |
| **T8-3 (b)** Migration test matrix | Pass | `stack-feed-migration.int-spec.ts` covers MIG:21 (copy is byte-equal, legacy row unchanged), MIG:30 (no row for an active or revoked invitee), MIG:82 (no legacy row means an empty table), and MIG:113 (a revoked Operator still gets the copy). `qa-stack-feed-migration.int-spec.ts:97-176` mirrors these. Both files passed. |
| **T8-3 (c)** Zero or two Operators | Pass | `qa-stack-feed-migration.int-spec.ts:152` (Operator demoted), `:160` (drops `candidate_one_operator` and seeds two Operators), and `:170` (no Candidate). Each copies nothing and does not error. All passed. The (d) and (f) checks are also met: `current_setting` is `''` in a new transaction, and the migrate output contains no basis text (`grep -c "Reviewed Google Alerts terms"` on both logs returned 0). |
| **T8-7 (a)** Only active Candidates, each gated on their own record | Pass | `worker/stack-posts-jobs.ts:104-115`: `eachCandidate` → `candidateIdentity` → `not_active` (no run row) → `reader.runRead()`. The try/catch is **inside** the callback. `stack-feed-scheduled-reads.int-spec.ts` passed: SFS:26 (every request runs in its owner's `CandidateScope`), SFS:63 and SFS:72 (`skipped_unverified`, no request), SFS:88 (the legacy row alone reads nothing), and SFS:129 (revoked and deleting give `not_active`, no run row, no request). |
| **T8-7 (b)** One Candidate's error stays isolated. | Pass | SFS:173 (each of three Candidates failing in turn: the others complete), SFS:188 (Stack and Hiring failures in each combination), SFS:203 (a failure listing Candidates: Hiring still runs, then the job rethrows), and the unit spec `stack-posts-jobs.spec.ts`. All passed. |
| **T8-7 (c)** No state carries between Candidates. | Pass | My probe overrode `TenantDatabase.candidateIds` to give forward and reversed order. Both orders gave the same results: ada `completed`, bola `skipped_unverified`, chidi `not_active` with no run row. The only request was `[SFEED_A, scope=ada]`. (d) `StackPostsReader` has only constructor-injected `repository`, `http`, `clock` and `logger` (`stack-posts-reader.ts:28-34`). (e) `grep asOperator apps/api/src/worker/stack-posts-jobs.ts` is empty. |
| **T8-6 (a)** Advisory lock first, no `FOR UPDATE` | Pass | `stack-posts.repository.ts:181-185`: `applyTransactionTimeouts`, then `takeFeedRegistrationLock` (`pg_advisory_xact_lock(72_007_001, hashtext(<scope id>))`, `:78-80`), then a plain `ownStackRecordIn`. There is no `forUpdate()` and no reference to the legacy table. The runtime statement log shows `pg_advisory_xact_lock($1::int, hashtext($2::text))` 249 times and no session-level `pg_advisory_lock` on this path. |
| **T8-6 (b)** Save-and-register race | Pass | SRG:168 and SRG:177 (20 fresh invitees racing save and register: either 409 with nothing stored, or 201 with the record present) passed. |
| **T8-6 (c)** Different Candidates do not wait on each other. | Pass | SRG:184: with Ada's lock held, Bola gets 201 in under 2 s. The QA control in `qa-stack-feed-registration.int-spec.ts:432` (Bola's own lock makes her wait) passed. A further probe held Bola's own lock past the 3 s bound: 503, `Retry-After: 5`, nothing stored. SRG:193 (a legacy row held `FOR UPDATE` does not delay registration) passed. |
| **T8-6 (f)** Unrecorded Candidate gets 409 with no fetch. | Pass | `stack-posts.service.ts:103` is the pre-check, which runs before `http.get` at `:110`. SRG:60/76 asserts `feeds.requests` is `[]`. Passed. |
| **T8-9 (a)** Summary uses the Candidate's own row. | Pass | `stack-posts-summary.ts:129`: `verified = (await ownStackRecordIn(db, candidateId)) !== null`, inside the summary's `CandidateTx`. `daily-summary-stack-gate.int-spec.ts` (DSS:25–:161, the legacy and record matrix) and `qa-stack-feed-summary.int-spec.ts` passed. |
| **T8-9 (b)** No cross-Candidate content | Pass | DSS:136 and DSS:151 (Bola's summary never contains Ada's titles) and DSS:68 and DSS:77 (renders with `ja_runtime` locked out of the legacy table) passed. |
| **T8-5 (a)** The source guard fails on a probe file. | Pass | In the probe worktree, adding `src/stack-posts/zz-probe.ts` naming `alert_feed_verification` made guard (a) fail: `expected [ 'stack-posts/zz-probe.ts' ] to deeply equal []`. With the probe removed, it passed. |
| **T8-5 (b)** No code outside migrations names the legacy table. | Pass | `grep -rn alert_feed_verification apps/api/src --exclude-dir=migrations` matches only the guard spec's own assertions. (c) `schema.ts` has neither `AlertFeedVerificationTable` nor `alert_feed_verification`. |
| **T8-5 (d)** No runtime read or write of the legacy table | Pass | The statement log covered 12 files exercising GET, PUT, POST, `runScheduled` and the summary build (535/535 passed). Of 45,921 `ja_runtime` statements, **0** named `alert_feed_verification` and 1,382 named the new table. The only roles touching the legacy table were the superuser test fixtures and `ja_owner` running the 0022 count. The container log was overwritten by later runs, so `statement-log-summary.txt` keeps the in-session grep counts but not the raw log. |
| **T8-8 (a)** The ADR 0012 client is unchanged. | Pass | `git diff --quiet d5dbf1b..0606f05 -- apps/api/src/stack-posts/alert-feed-http.ts …alert-feed-http.provider.ts apps/api/eslint.config.js apps/api/src/auth apps/api/src/http docker-compose.yml` exited 0. `ALERT_FEED_URL_PATTERN` is unchanged (0 diff lines). `grep -rn 'boss.send\|.send(STACK_POSTS_READ_QUEUE'` finds only discovery and submission queues. |
| **T8-8 (c)** The failure log carries no URL, message or basis. | Pass | `stack-posts-jobs.ts:111` logs `Stack posts read for Candidate ${candidateId} failed: ${safeErrorSummary(error)}`. SFS:211 throws an error whose message contains the feed URL and `Basis-marker-4f2e`, and the record's basis carries the same marker. The log contains `Stack posts read for Candidate <uuid> failed: Error at ` and neither marker. The `afterEach` in that file forbids any full feed URL in any log line. Passed. |
| **T8-2 (a)** Session and CSRF are refused with no write. | Pass | `stack-feed-own-record.int-spec.ts:317-331` covers no session (401 `unauthenticated`), no CSRF token or another session's token (403 `csrf_invalid`), and an expired session (401 `session_expired`, BE-4). It then reads back and finds nothing recorded. My probe confirms that a form-encoded PUT with a session but no CSRF token gets 403 `csrf_invalid` and no row. No `@Public()` is on the controller (`grep` is empty). The web has one caller, `entities/stack-post/api/stack-post-repository.ts:25`. |
| **T8-11 (b)** Registry proofs | Pass | `cross-candidate.cases.ts` has the three contract strings (diff). `cross-candidate.int-spec.ts` implements the GET, PUT and POST proofs; it passed. |

Non-required rows:
- **T8-10** passed. `qa-stack-feed-registration.int-spec.ts` covers rows 2–5 and `:305`; `qa-stack-feed-own-record.int-spec.ts:148` asserts exact key sets.
- **T8-12** is partial:
  - (a) Compose keeps `depends_on: migrate: service_completed_successfully` on api (`docker-compose.yml:103-105`) and worker (`:157-159`).
  - (b) `SCHEMA_MARKERS` has `0022-alert-feed-candidate-verification` (`schema-markers.ts:14`), and `boot-marker.int-spec.ts` passed.
  - (d) The migration lists run 0001–0022.
  - (c) The DevOps release note is absent. DevOps was omitted in `scope.md` (see SEC-E8-C01).

## Threat model

| Actor | Attack vector | Potential impact | Likelihood (High/Med/Low) |
|---|---|---|---|
| Malicious invited Candidate | Forge another Candidate's permitted-use record through the now-open PUT, using a body, query or header id, or an upsert or RLS gap | Another Candidate's feeds are read without their decision | Low (verified T8-1, T8-4) |
| Malicious invited Candidate | A scope leak in the per-Candidate Stack posts loop | Cross-tenant reads into another Candidate's `stack_post` | Low (verified T8-7, including order reversal) |
| Cross-site attacker | CSRF on the PUT using a form-encoded body (accepted, SEC-E8-02) | Consent forgery | Low (the custom `x-csrf-token` header and session-bound token block it; probe: 403) |
| Malicious invited Candidate | Self-enable outbound Google GETs: register and remove in a loop, 20 feeds read 4 times a day | The single egress IP is throttled, and every Candidate's reads fail | Low–Med (SEC-E8-03, unchanged) |
| Deployer (mistake) | Deploy out of order, or roll back without the documented path A | Operator's reads stop (availability only) | Low (compose order and marker refusal verified; release note missing, SEC-E8-C01) |

## Vulnerability findings

| ID | Severity | Component | Description | Recommended fix |
|---|---|---|---|---|
| SEC-E8-01 | Low (accepted, AR-5) | `alert_feed_verification` (legacy) | **Confirmed in the build.** `ja_runtime` still holds `DELETE,INSERT,SELECT,UPDATE` on the RLS-free legacy table (`information_schema.role_table_grants` after a fresh migrate). It holds a second copy of the Operator's basis, and it is the live gate again after rollback path A. No runtime code reads or writes it (T8-5 (d)). | Drop it next release (backlog: `architecture.md:235`, `prd.md:37-39`). Optionally revoke `insert, update, delete` in `database-roles.ts` after the grant loop now. |
| SEC-E8-02 | Low | `PUT /v1/stack-posts/alert-feeds/verification` | **Confirmed, not fixed.** No `requireJson` guard, unlike `hiring-posts.controller.ts:22-24`. Probe with a valid session and CSRF token: `content-type: application/x-www-form-urlencoded` body `verifiedOn=…&verificationBasis=FormBodyMarker` got **200 and a row was written** with `FormBodyMarker`. `text/plain` got 400. Without the CSRF header the same form got 403 `csrf_invalid` and no row, so cross-site exploitation stays closed. This is defence in depth, deferred by AR-3. | Next contract minor: call `requireJson` on this PUT (and on the Stack posts POST), mirroring Hiring. Plain 400, no write. |
| SEC-E8-03 | Low | Registration fetch and scheduled reads | Unchanged by the build: there is no per-Candidate registration rate limit, and every recorded invitee now adds up to 10 feeds read 4 times a day from one egress IP. | Backlog before widening invitations: a per-Candidate registration rate limit (the `access-request/rate-limit.ts` pattern) and read jitter. |
| SEC-E8-04 | Low | Migration 0022 | **Not added.** `0022-…ts:50-55` runs the count and the `insert … select` as separate read-committed statements, with no `lock table alert_feed_verification in share mode` and no `for share`. An old-api Operator save that commits between them gives no copy or a stale copy: one person's availability or freshness, no exposure. The window is milliseconds inside one transaction during a deploy. | Optional: `lock table alert_feed_verification in share mode` before the count. |
| SEC-E8-05 | Low | Worker job status | **Confirmed.** Per-Candidate failures return `"failed"` and are not rethrown (`stack-posts-jobs.ts:110-113`), so pg-boss job status no longer signals a broken Stack posts read. No DevOps config was produced for this run. | DevOps: alert on the `Stack posts read for Candidate … failed` error line. |
| SEC-E8-C01 | Low (process) | Release documentation | T8-8 (f) and T8-12 (c) expected DevOps config and a release note covering rollback path A, the roll-forward `kysely_migration` re-insert, never using `--no-deps`, the worst case of about 43 Candidates, and the SEC-E8-05 alert. DevOps is omitted in `scope.md`. Only `architecture.md:179, :203` documents these. Neither is a required check. | Before deploy, the owner or DevOps carries `architecture.md` "Rollback (AR-8)" and the deploy rules into the release note. This is a user decision, because the DevOps role is disabled for this run. |
| SEC-E8-C02 | Info | `stack-posts-summary.ts:129` | The summary gate reuses `ownStackRecordIn`, which selects `verification_basis` even though only `!== null` is used. T8-9 asked that the summary never select the basis. The value never leaves the function, and DSS:161 proves the payload has no basis. | Optional: an existence-only query (`select candidate_id`), as the Hiring gate on the next line does. |

Areas checked with no finding:
- **Authentication:** the global guard is unchanged (diff of `src/auth` and `src/http` is empty).
- **Secrets:** none added.
- **Dependencies:** none added; no `package.json` or lockfile change.
- **Infrastructure exposure:** no compose change.
- **Frontend:** no `innerHTML`, `dangerouslySetInnerHTML`, `location` or storage writes added.
- **Logging:** the save log line names the Candidate UUID only (`stack-posts.service.ts:92`). The reader keeps feed id plus masked URL. A new per-feed `feedExists` check before the first GET (BE-9) only reduces requests.

## Authentication and authorization review

- **Sessions:** unchanged. The global `AuthGuard` checks the session cookie first. An expired session gets 401 `session_expired`, and a missing cookie gets `unauthenticated` (verified, SOR:318).
- **CSRF:** `x-csrf-token` is required on PUT, POST and DELETE and compared after the session check. A form-encoded body is accepted only with that header (SEC-E8-02), so a cross-site form cannot reach the write.
- **Credentials:** no passwords; nothing new.
- **Authorization:** the Operator role check is removed by design (D12, D15). Ownership of the record rests on four controls, all verified:
  1. The `CandidateTx` scope comes from the session.
  2. Forced RLS uses a `with check` policy byte-equal to Hiring's.
  3. Every statement filters explicitly on `candidate_id`.
  4. No request field reaches the write.

  The remaining bypass would be a future statement outside `tenant.run` or the legacy table being read again. Guard (a) and the type removal cover the second.
- **Elevated flows:** none added. `asOperator` is gone from the Stack posts read, and the daily summary still runs in the Operator's scope, gated on that scope's own row. 0022 runs as `ja_owner` under FORCE RLS and sets `eve.candidate_id` for that transaction only.

## Secrets and credentials review

| Item | Handling | Acceptable | Change needed |
|---|---|---|---|
| Session cookie and CSRF token | Existing | Yes | None |
| Feed URLs (bearer capabilities) | Per-Candidate under RLS. Masked in lists, logs and summaries. Full URL only in the 201 response. Verified absent from failure logs (SFS:211, file-level `afterEach`). | Yes | None |
| Verification basis | New table under forced RLS, returned only to its author, never logged (SFS:211, DSS:161). A second copy sits in the legacy RLS-free table. | Yes; legacy copy residual | SEC-E8-01 drop |
| Database roles | `ja_runtime` gets DML on the new table via `migrate-and-grant`. It is not the owner and has neither BYPASSRLS nor superuser (ISO:45). | Yes | None |
| `ALERT_FEED_TEST_ORIGIN` | Unchanged; loopback only | Yes | None |

No env var, key or secret was added.

## Dependency and supply chain risks

No new dependency, and no `package.json` or lockfile change. The duplicate-fire guard still depends on pg-boss 12.38 singleton and cron semantics (`stack-posts-jobs.spec.ts` asserts `policy: singleton, retryLimit: 0`, `batchSize: 1`). A pg-boss major upgrade must re-verify T8-8 (e).

## Data handling and privacy

- **New data:** at most one row per Candidate: a date, a basis of up to 500 characters, and a server timestamp. Deleting the Candidate deletes it by cascade. No route clears it.
- **Copied data:** the Operator's basis goes into the Operator's own row only, and only with exactly one Operator and one legacy row. This was verified, including the zero-Operator and two-Operator cases.
- **Newly processed data:** recorded invitees' feeds are now read, so third parties' public post titles and snippets are stored per Candidate under the existing retention and RLS.
- **Access:** each Candidate reaches only their own row and posts. The backup role (BYPASSRLS, read-only) reads everything. `ja_runtime` can still read and write the legacy row from any scope (SEC-E8-01).
- **Most harmful to leak:** feed URLs and cross-Candidate rows. Both are controlled and verified.

## Security checklist

- [x] PUT writes only the caller's row; no client-supplied id; strict body; server `updated_at`; repository is the only writer (T8-1)
- [x] No `isOperator` in `stack-posts/`; separation guards (a)–(d) present and passing (T8-1, T8-5)
- [x] Session and CSRF refusals write nothing; route is not public (T8-2)
- [ ] Non-JSON `content-type` refused on the Stack posts PUT (SEC-E8-02, deferred)
- [x] 0022 copies only with exactly one Operator and one legacy row; parameterised; transaction-local `set_config`; matrix test (T8-3)
- [ ] 0022 takes a share lock on the legacy table before the count (SEC-E8-04, optional)
- [x] Forced RLS and byte-equal policy; in `RLS_TABLES`, cascade and isolation lists (T8-4)
- [x] No runtime read or write of `alert_feed_verification`; type removed (T8-5)
- [ ] Legacy table dropped or write grant revoked (SEC-E8-01, next release)
- [x] Registration: transaction advisory lock first, scope-keyed, no `FOR UPDATE`; races pass; no fetch before the record check (T8-6)
- [x] Per-Candidate loop: active only, own record, try/catch inside, no carried state, no `asOperator` (T8-7)
- [x] ADR 0012 client unchanged; no `send` on the read queue; failure log free of URL, message and basis (T8-8)
- [x] Summary Stack parts gated on the Candidate's own row; legacy not read (T8-9)
- [x] Oracle and registry tests pass (T8-10, T8-11)
- [x] Compose migrate-first order and the 0022 schema marker (T8-12 a, b)
- [ ] Release note: rollback path A, roll-forward, no `--no-deps`, alert on the per-Candidate failure line (SEC-E8-C01, SEC-E8-05)
- [ ] Per-Candidate registration rate limit (SEC-E8-03, backlog)
- [x] TLS, env-only secrets, dependency scanning: unchanged
- [x] Backups: the new table is covered by the existing backup role's select

## Overall risk rating

**Low** (the design-time rating was Medium on impact). The three high-impact surfaces are each verified at code, catalog and test level on the candidate: the opened consent write, the per-Candidate scheduled read, and the RLS-scoped migration copy. A scope bug in any of them would leak data across Candidates.
- The PUT cannot reach another row through the request or past RLS.
- The read loop is order-independent and isolates errors.
- The migration copies only in the exact-one case, with bound parameters.
- No runtime statement touches the legacy table.

What remains is residual or defence in depth: the legacy table's grant for one release, the missing JSON content-type guard (CSRF still holds), the narrow migration race, and the self-service growth in Google traffic.

## TL;DR for the engineering manager

The EPIC-0008 candidate passes security review with no blockers.
- **Ownership:** each person's permitted-use record can only be written by that person. The database enforces it: forced row-level security refused a forged write in my probe.
- **Migration:** it copies the old shared record into the Operator's own row only when there is exactly one Operator and one old record.
- **Scheduled reads:** they run per person, skip inactive people, and survive one person's failure. Reversing the order changes nothing.
- **Legacy table:** across about 46,000 runtime statements, no application code touched it.

Follow-ups, all Low:
- Add the JSON content-type check to the Stack posts save. My probe showed a form-encoded body is accepted when the CSRF header is present, so cross-site use is still blocked.
- Drop the old shared table next release.
- Optionally add the share lock to migration 0022.
- Before deploy, write the release note for rollback path A and an alert on per-person read failures, because DevOps was not run for this epic.

Recommendation: the candidate is fit to proceed to the remaining gates; merge and deploy are the owner's decision.

### Blockers

None.

Non-blocking owners for follow-ups:
- `backend-engineer`: SEC-E8-02 (next contract minor), SEC-E8-04 (optional), SEC-E8-C02 (optional).
- `devops`: SEC-E8-05 and SEC-E8-C01. DevOps is disabled for this run, so this is surfaced for a user decision, not routed.
- Product backlog: SEC-E8-01 (drop), SEC-E8-03.

### Cost reporting

Mode `reporting_only`. Estimate: **Estimate unavailable** (no pricing or token telemetry in this environment). Actual cost: **Actual cost unavailable** for this session.
