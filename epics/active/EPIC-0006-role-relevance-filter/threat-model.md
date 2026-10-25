# EPIC-0006 threat model (design-time)

**Pass:** threat model only. A different Security session gives the candidate verdict in `security-review.md`; this session must not.
**Inputs:** `prd.r2.md`, `architecture.r1.md`, `api-contract.r1.md` (v1.18.0 r1), `EPIC-0004 security-review.r1.md`, EPIC-0002 A1 tenancy code. Code read at `807f986` on `epic-0006/role-relevance` (base `a841b5b`). Read only; no product code changed.
**Probes run here (scratch, not committed):** Node `Date` parsing of edge-case strings, and a zod `__proto__` probe. Results are quoted where used.

### Threat model

| Actor | Attack vector | Potential impact | Likelihood |
|---|---|---|---|
| Thief of the Operator's session (stolen cookie plus CSRF token, or a malicious local extension) | Presses Check again repeatedly after provider errors or timeouts, each press re-queueing up to ~929 jobs | Burns the installation-wide USD 50 monthly ceiling. Paid automation pauses for the month. | Low |
| Signed-in non-Operator Candidate (curious or malicious invitee) | Crafts `POST /v1/job-postings/check-again`, `PUT job-criteria`, `POST /v1/applications` or `…/sample` bodies naming another Candidate or posting. Or pastes links so the api evaluates for them before EPIC-0002 slice D. | Cross-tenant read or write. Model spend on the Operator's ledger that D13 forbids. | Med (latent until non-Operators exist) |
| Hostile job board or ATS tenant (posting author, or a compromised feed) | Crafted posted-date values: epoch in the wrong unit, overflowing numbers, `24:00`, Feb 30, offset-less, RFC 822 with zone names, very long strings, `__proto__` keys | Wrong visibility (hide or surface postings). A thrown `RangeError` aborts a whole source read. Postgres rejects an out-of-range `timestamptz`. ReDoS in the RFC 822 regex. | Med |
| Compromised api process or SQL-injection foothold using the runtime role (DML on `pgboss.*`) | Inserts `evaluate.posting` jobs with an arbitrary `candidateId` | Worker evaluates as any Candidate: spend, and writes in that Candidate's tenant scope | Low |
| Operator running the cutover, or a careless migration author | `0020` runs as the owner role in one transaction. A leftover `eve.candidate_id`, `no force row level security`, a `SECURITY DEFINER` helper, or a wrongly looked-up constraint name | RLS silently weakened for every later query. The wrong check constraint dropped. | Low |

### STRIDE per new surface

Each control is binding. The candidate pass must run each **CHK-n** listed after it and record its evidence (file:line, test name and result, or probe output) against the candidate SHA.

#### S1. `POST /v1/job-postings/check-again`

| STRIDE | Threat | Required control |
|---|---|---|
| Spoofing / CSRF | A cross-site page triggers a bulk paid action | The global `AuthGuard` (`auth/auth.guard.ts:47-53`) applies: session plus `x-csrf-token` compared with `timingSafeEqual`. The route has no `@Public()` and no `@PublicWrite()`, and there is no GET alias. The cookie is `SameSite=Lax` (`auth/cookies.ts:9-14`), so the header is the real defence. |
| Tampering / Elevation (cross-tenant claim) | Body or query names another Candidate or postings | Strict empty body (`checkAgainRequestSchema = z.object({}).strict()`). Query is not read. `candidateId` comes only from `CandidateScope` (the session interceptor). The claim `UPDATE` binds `cp.candidate_id = $c` **and** runs inside `tenant.run`, so the `candidate_posting_candidate` RLS policy backs it (`0017:62-69`, `0019:81-83`). Job payloads take `candidateId` from the same `$c`, never from the request. |
| Elevation (D13 bypass) | A non-Operator's press queues paid jobs | The api decides `movedTo` from the identity table (`candidate.role = 'operator'`), not from the client, and inserts no job for a non-Operator. **The worker also enforces it (TM-01):** `evaluationAllowed(candidateId)` runs in the worker before any reservation, and a non-Operator job before slice D moves the row to `waiting_to_be_checked` or drops, with no model call. |
| Denial of service / spend amplification | Repeated presses; ~929 jobs per press; presses racing jobs | The claim is a compare-and-set on `status IN ('evaluation_failed','not_checked') AND visible`, so it never re-claims `checking` or `waiting_to_be_checked` rows. Jobs per press ≤ the Candidate's held eligible rows. Every job reserves through `ModelGateway` → `SpendLedger.reserve`, and the ceiling stops spend. The claim and `boss.insert` share **one** transaction (`fromKysely(trx)` as in `submission/sample-submission-queue.ts:47`), so a rollback leaves no orphan job and no row stuck in `checking`. `applyTransactionTimeouts` sets `lock_timeout` shorter than `statement_timeout` (api 5 s). Any failure is a 500 that rolls back. Residual: after provider errors, each press re-spends on the same rows. The ceiling bounds it (TM-03). |
| Repudiation | No trace of who spent | One log line per press: `{ event, candidateId, queued, movedTo }`. Ids and counts only. |
| Information disclosure | Counts or ids leak across tenants | The response is `{ queued, movedTo }`. `queued` counts the session Candidate's rows only. No posting ids are returned. |

- **CHK-1** The route is not `@Public`/`@PublicWrite`. Integration tests: no cookie → 401; no or foreign CSRF token → 403 `csrf_invalid`; nothing claimed and no job row in `pgboss.job`.
- **CHK-2** A body with any key (`candidateId`, `postingIds`, `ids`) or a non-object (`[]`, `null`, `"x"`) → 400 with no `fieldErrors`. Assert `candidate_posting` and `pgboss.job` are unchanged. `?candidateId=` in the query is ignored.
- **CHK-3** Cross-Candidate registry (`test/cross-candidate.cases.ts`) has the new row, and its test passes. B's press claims and queues only B's rows. A's statuses, `evaluation_failure` and jobs are byte-equal. Every inserted job's `data.candidateId` equals B.
- **CHK-4** Read the claim SQL. `candidate_id` is a bound parameter from scope. `visibleSql` is ANDed in. The status set is exactly `('evaluation_failed','not_checked')`. A second press → `queued: 0` and no new job.
- **CHK-5** Atomicity. Force a failure after the `UPDATE`, for example by making `boss.insert` throw. Assert no status changed and no job exists. Assert `boss.insert` receives the same transaction (grep for `db: fromKysely(trx)` or the equivalent adapter).
- **CHK-6** Non-Operator press → `movedTo: "waiting_to_be_checked"`, zero `pgboss.job` rows, zero `spend_reservation` or ledger rows, and the ModelGateway fake is never called.
- **CHK-7** A ~929-row claim on a test DB finishes inside the api `statement_timeout`. A lock timeout returns 500 with full rollback.
- **CHK-8** Concurrent presses (two parallel requests) → the `queued` values sum to the eligible total, and no posting has two pending jobs.

#### S2. Worker `evaluate.posting` with `candidateId`, and the evaluator gate

| STRIDE | Threat | Required control |
|---|---|---|
| Spoofing / Elevation | A job row naming an arbitrary Candidate. The runtime role has DML on `pgboss` (`db/database-roles.ts:92-101`). | The worker validates `candidateId` as a UUID (`assertCandidateId`), checks it exists **and is `active`** (not `revoked` or `deleting`), and checks `evaluationAllowed`. Otherwise it drops the job with one ids-only log line. `{ postingId }` without a `candidateId` runs as the Operator (back-compat). |
| Tampering | Evaluating a hidden posting | The gate is the first step, before the cost-pause check. It computes `hiddenReason` with the **job's** Candidate's `ctx`. Hidden → no reservation and no model call, and the status follows the contract table. |
| DoS / spend | Two executions of one posting double-spend | `moveToChecking` today admits `checking → checking` (`discovery/discovery.repository.ts:273-284`, `posting-evaluator.ts:48`), so it is not an exclusive claim. The candidate must show two concurrent jobs for one (Candidate, posting) produce at most one reservation, or accept the risk explicitly (TM-04). |
| Information disclosure | Job data leaks titles or criteria | Job data is `{ postingId, candidateId? }` only. |

- **CHK-9** Worker handler: a job with an unknown, malformed, revoked or deleting `candidateId` → dropped, no gateway call, no DB write in any tenant. A job with a non-Operator `candidateId` before slice D → no reservation and no model call (TM-01).
- **CHK-10** Evaluator unit tests: the gate runs before `readControl()` and before `ModelGateway.generateObject`. A hidden posting → the gateway fake call count is 0 and the ledger is unchanged, for each prior status (`checking` with and without a failure kind, `waiting_to_be_checked`, `evaluation_failed`).
- **CHK-11** Duplicate execution: two jobs for the same posting run concurrently → at most one ledger reservation, or a documented accepted residual (TM-04).
- **CHK-12** `spend.tick` releases only the Operator's visible `waiting_to_be_checked` rows (`waitingIds` under the visibility predicate). Non-Operator waiting rows are never sent.

#### S3. Job criteria fields (`targetRoleFamilies`, `seniorityFloor`)

| STRIDE | Threat | Required control |
|---|---|---|
| Tampering | Unknown keys, duplicates, empty, oversized arrays, a `candidateId` in the body | Strict schema. Exact enum membership via `z.enum` or a `Set`, **never** a plain-object lookup: `KNOWN["__proto__"]`, `KNOWN["constructor"]` and `TIER["toString"]` are truthy on `{}`. Length > 13 → `too_many_entries` with no per-position items, checked **before** any per-element work, so a 1 MiB array of 100k entries costs O(1) errors. DB CHECK backs cardinality and the allowed set. Stored in catalog order. |
| Elevation | A save changes another Candidate's row | `saveAndRedecide` stays under `tenant.run` with `FOR UPDATE` on the session Candidate's row. The registry PUT proof extends to both fields. |
| DoS | Save storms | The SEC-006 limit of 10 per minute per session is unchanged. A families- or floor-only save writes no posting rows except the `match_evidence` restamp. |
| Information disclosure | Errors echo input | `fieldErrors` carry field, position and problem only. The message is fixed. |

- **CHK-13** Contract tests: every row of the v1.18.0 `fieldErrors` table, plus the entries `"__proto__"`, `"constructor"`, `"toString"` and `"hasOwnProperty"` → `unknown_entry`. 14 entries → a single `too_many_entries`. A 100k-element array → 400 in under 100 ms with ≤ 1 field error per field.
- **CHK-14** Grep the candidate for lookups by family key into plain objects (`TIER[`, `LABEL[`, `in TIER`) reached by request input. Each must be guarded by prior enum parsing or `Object.hasOwn`.
- **CHK-15** A direct SQL insert of an unknown family or 14 entries into `job_criteria` fails the CHECK (migration int-spec).
- **CHK-16** A PUT naming `candidateId` → 400 with no `fieldErrors`, and both Candidates' rows and versions are unchanged.

#### S4. Source posted-date parsing (untrusted feeds)

Probe of Node `Date` on this machine:

| Input | `new Date()` gives | Risk |
|---|---|---|
| `2026-02-30T00:00:00Z` | 2026-03-02 | Silent rollover, so a real-looking but wrong date |
| `2026-10-24T24:00:00Z` | 2026-10-25 | Accepted |
| `2026-10-24T10:00:00` (no offset) | Local time of the process (here UTC+1) | Depends on the container TZ |
| `"1"`, `"2026"`, `"Oct 2026"` | 2001-01-01, 2026-01-01, 2026-10-01 | Loose formats accepted |
| `Fri, 23 Oct 26 07:31:21 EST` | 2026 with an EST zone | Two-digit years and zone names accepted |
| `+275760-09-13T00:00:00Z` | Valid JS date (the JS maximum) | Fits Postgres `timestamptz` (max 294276 AD), so only the AC-5.4 far-future bound stops it. A six-digit year is non-standard and the strict regex must reject it. |
| epoch `1792800856` read as ms | 1970-01-21 | Fails safe (< 2000 → undated) |
| epoch `1605753685375` read as s | `getTime()` = 1.6e15 ms, valid | Far future → undated, if the bound runs |
| epoch > 8.64e15 ms, `1e308`, `NaN`, `Infinity` | `Invalid Date`; `.toISOString()` throws `RangeError` | Can abort the whole source loop |

| STRIDE | Threat | Required control |
|---|---|---|
| Tampering | Crafted dates make postings look fresh, or hide them | Strict per-source parsers, not bare `Date.parse`. ISO: an anchored regex `^\d{4}-\d{2}-\d{2}(T\d{2}:\d{2}(:\d{2}(\.\d{1,9})?)?(Z\|[+-]\d{2}:\d{2}))?$`. Round-trip check that Y-M-D (and h:m:s) survive, which rejects Feb 30 and `24:00`. Offset required, except Remotive, where the parser appends `Z` explicitly and never relies on process TZ. Date-only → 00:00 WAT. RFC 822 (WWR): an anchored, linear regex with four-digit years and numeric offset or `GMT`/`UT`/`Z` only. Epoch: `Number.isSafeInteger`, a source-specific unit, non-negative. All results pass AC-5.4: before 2000-01-01 → null; more than 24 h ahead → null; ≤ 24 h ahead → read moment. Inputs over 64 chars → null before any regex. |
| DoS | ReDoS, exceptions | Regexes with no nested quantifiers. Parsing is total (returns `Date \| null`, never throws). Each posting is parsed in isolation, so one bad value nulls one posting, not the source. Existing 10 MB board cap and 15 s timeout unchanged (`sources/board-http.ts:17-18`). |
| Tampering (prototype pollution) | `{"__proto__": {"date": …}}` in a feed | Readers read date fields only from zod-parsed objects (`z.object` strips unknown keys). Probe: `z.record(z.string(), z.unknown())` on `[{"__proto__":{"date":…}}]` (the Remote OK schema, `remote-boards.ts:81`) leaves own keys `['id']`, the `date` lookup `undefined`, and `Object.prototype` clean. No `Object.assign`, spread or merge of raw feed objects into objects that are later read by key. |
| Information disclosure / log injection | Raw values echoed | The API sends only the parsed instant (`postedAt`, `postedOn`, `ageDays`). Logs never include the raw value; a parse failure counts as undated, silently or as a count. |
| Integrity across tenants | Any Candidate's pasted ATS link, or the Operator's discovery, sets the shared `posted_at` on an undated shared row others hold | Accepted design (A1 shared facts, AC-5.6). Data comes only from allowlisted ATS APIs (`BOARD_API_HOSTS`). The guarded `UPDATE … WHERE posted_at IS NULL` never overwrites. It queues no other Candidate's work (TM-06). |

- **CHK-17** Parser unit tests per source, including every row of the probe table above, plus `""`, `null`, booleans, objects, arrays, numeric strings in epoch fields, negative and float epochs, `-0`, `1e308`, `"2026-10-24T10:00:00+24:00"`, lower-case `t`/`z`, and leap-day 2028-02-29 valid against 2027-02-29 invalid. Each → the expected `Date` or `null`, and no throw.
- **CHK-18** The Remotive parser yields the same instant with `TZ=Africa/Lagos` and `TZ=America/Los_Angeles` (run the spec under both, or assert the code appends `Z`).
- **CHK-19** One posting with a throwing or invalid date inside a 100-posting fixture → 99 dated plus 1 undated, and `sourcesFailed` unchanged.
- **CHK-20** ReDoS: the RFC 822 and ISO regexes on a 10,000-character adversarial string (`"Fri, " + "1".repeat(9995)` and similar) finish under 5 ms, or the length cap rejects first.
- **CHK-21** Prototype-pollution fixture: a feed item with `__proto__`, `constructor` and `prototype` keys carrying date fields → undated, and `({}).date === undefined` afterwards.
- **CHK-22** Grep: no `new Date(<raw>)` or `Date.parse(<raw>)` on source values outside the strict parsers. Response mappers read `posted_at` from the DB row only.

#### S5. Visibility predicate under RLS

| STRIDE | Threat | Required control |
|---|---|---|
| Information disclosure (cross-tenant) | `ctx` built from the wrong Candidate's criteria; a predicate run outside `tenant.run` | `visibilityContext(tx: CandidateTx, candidateId)` reads `job_criteria WHERE candidate_id = $c` in the **same** `tenant.run` transaction. A missing row **throws** (fails closed); it never falls back to an unscoped read or to all families. The type `CandidateTx` (`db/tenant-database.ts:13`) stops a raw `Kysely` from being passed. |
| Tampering (SQL injection) | Targets or cutoff interpolated | Every value is bound: `= any(${targets}::text[])`, `${cutoff}::timestamptz`, `${hideEntryLevel}::boolean`. No `sql.raw` or `sql.lit` on criteria values (`sql.lit` stays limited to code constants, as in EPIC-0004 SEC-010). |
| Elevation (RLS bypass) | `SECURITY DEFINER` functions, views, policy edits | The design adds **no** SQL function, view or policy. Default privileges grant `execute` on any new owner function to the runtime role (`database-roles.ts:53`), so any function in `0020` is a new attack surface and is refused. `job_posting` has no RLS by design (shared facts); every consumer starts from `candidate_posting cp` scoped by `cp.candidate_id = $c`. |
| Tampering (fail-open drift) | The SQL and TS twins disagree, so a hidden posting ranks or spends | Agreement spec over generated rows, including boundary ages 60 and 61 days at WAT midnight ± 1 s, null family, untitled rows, and every `seniority_marker`. |
| Information disclosure | 409 or count oracles | See S7. |

- **CHK-23** Grep every `status = 'ranked'` and `"ranked"` gate (documents, submission claim, `dropQueuedUnlessRanked`, `markSubmitting`, sample selection, daily summary, `waitingIds`, `countWaiting`, rank window). Each also ANDs `visibleSql`, or calls `hiddenReason`, with `ctx` from the same transaction's locked criteria row.
- **CHK-24** `visibilityContext` uses `executeTakeFirstOrThrow` (or the equivalent) on a `CandidateTx`. A test with the criteria row deleted under the Candidate's scope → error, not a default context.
- **CHK-25** Grep `visibility.ts` and its consumers for `sql.raw` and `sql.lit`. Only constants are allowed.
- **CHK-26** The per-candidate tenancy feature: A targets `data_ml`, B does not → B's list, counts, `hiddenCounts`, rank and detail `hiddenReason` reflect B's criteria only. Run with RLS forced, as the runtime role.
- **CHK-27** The agreement spec exists and covers the boundary set above.

#### S6. Migration `0020-role-relevance` (owner role, single transaction)

| STRIDE | Threat | Required control |
|---|---|---|
| Elevation | RLS weakened | `0020` contains no `disable row level security`, `no force row level security`, `drop policy`, `create policy`, `create function`, `security definer`, `set role`, `set session authorization`, or `grant`/`revoke`. Runtime grants come only from the existing `grantRuntimeAccess`. |
| Elevation / cross-tenant | A leftover `eve.candidate_id` in the shared migration transaction | Each `set_config('eve.candidate_id', $id, true)` binds its value. It is reset to `''` after the Operator step and after each per-Candidate count, in success paths. A failure rolls back the whole transaction. The final statement runs with the setting empty. |
| Tampering | The wrong constraint dropped | The constraint name is looked up from `pg_constraint` (`conrelid = 'candidate_posting'::regclass`, `contype = 'c'`, `pg_get_constraintdef` mentions `status`). The migration refuses unless exactly one row matches, and drops by quoted identifier (`sql.id`), not string concatenation. |
| Tampering | Data change beyond scope | Only `role_family` and `seniority_marker` on `job_posting` change. Titles go into the batch `UPDATE … FROM unnest($ids, $families)` as bound arrays. |
| Information disclosure | Migration logs | The JSON line holds family counts and `{ candidateId, hidden counts }` only. No titles, emails or criteria. |
| DoS | Lock time during the cutover | `ALTER TABLE` takes ACCESS EXCLUSIVE on three tables. The worker is stopped (cutover runbook). Noted for DevOps; not a code control. |

- **CHK-28** Grep the `0020` file for each forbidden token above. Expect none.
- **CHK-29** Migration int-spec, after `0020` in the same connection: `current_setting('eve.candidate_id', true)` is `''` or null. As the runtime role with no scope, `select count(*) from candidate_posting` and `from job_criteria` → 0. `pg_class.relforcerowsecurity` is still true for every RLS table. `pg_policies` is unchanged from `0019`, compared as a snapshot.
- **CHK-30** The constraint lookup refuses when zero or two status checks match (unit test with a fixture schema). Only `candidate_posting_status_check` changed (compare `pg_constraint` before and after).
- **CHK-31** No `sql.raw` in `0020` interpolates data (titles, ids, names). `0020` imports nothing from the app (an RF-32-style test).
- **CHK-32** The migration log line matches a schema with only ids and integers.

#### S7. `409 posting_hidden` and other error paths

| STRIDE | Threat | Required control |
|---|---|---|
| Information disclosure | A 409 against a 404 reveals another tenant's posting or Application exists, or is hidden | Order: ownership (404) **before** the hidden check, on both routes. For `POST /v1/applications/{id}/sample`, the Application lookup under `tenant.run` returning nothing → 404 before any visibility work (TM-02). The message is the fixed copy-deck text, with no reason, title or date. |
| Information disclosure | `waitingReason` reveals roles | It reveals only the caller's own role, and was accepted in the contract. No `isOperator` flag. |

- **CHK-33** B posts A's posting id to `POST /v1/applications` → 404 (not 409), and B posts A's Application id to `…/sample` → 404, both while the posting is hidden for A and for B. The body equals the generic `not_found` body byte for byte.
- **CHK-34** A `posting_hidden` body equals the contract message exactly and holds no other keys (strict envelope).

#### S8. Worker gets `ANTHROPIC_API_KEY`

| STRIDE | Threat | Required control |
|---|---|---|
| Information disclosure | The key in logs, errors, job data, the browser container | The key is read only through `AnthropicConfig.readApiKey()` (`config/env.ts:124-129`). Compose passes `${ANTHROPIC_API_KEY:-}` to the **worker only**, and not to `browser` or `egress`. The Mastra logger is silenced. Provider errors are dropped, never logged (`ai/model-gateway.ts`). The base URL is pinned (`ai/mastra-model-client.ts:40`), so `ANTHROPIC_BASE_URL` cannot redirect the key. Start-up errors print key names only (`invalidKeysMessage`). |
| Elevation (blast radius) | The key widens what the worker can spend on | With the key present, the form agent becomes able to call the model if `SUBMISSION_FORM_AGENT_ENABLED=1` (`submission/form-agent/form-agent-runner.ts:29-30`). Compose keeps its default `0`, and AC-7.2 changes no other worker setting. Every paid call still goes through the ledger. |
| Tampering (cost) | `ANTHROPIC_MODEL` set to a pricier model | Spend prices come from `SPEND_*`, not the model id. A pricier model under-reserves. Ops note: change `SPEND_*` with the model. Not a code control. |

- **CHK-35** `docker-compose.yml` worker env gains exactly `ANTHROPIC_API_KEY: ${ANTHROPIC_API_KEY:-}` and `ANTHROPIC_MODEL: ${ANTHROPIC_MODEL:-claude-haiku-5-5}`. No literal key. `browser` and `egress` gain nothing. `SUBMISSION_FORM_AGENT_ENABLED` still defaults to `0`. `.env` is still git-ignored.
- **CHK-36** Grep the diff for any log of `readApiKey()`, `apiKey`, `process.env.ANTHROPIC` or `config.anthropic` objects (for example `JSON.stringify(config)`). Expect none. `env-isolation.spec.ts` (or an equivalent) still passes for the worker config.
- **CHK-37** Secret scan of the full branch diff (high-entropy strings, `sk-ant-`, `-----BEGIN`, `password=`). Expect zero hits.

#### S9. Paste link and evaluation for non-Operators (pre-existing path, contract-relevant)

`DiscoveryService.pasteLink` (`discovery/discovery.service.ts:219-227`) calls `PostingEvaluator.evaluate` in the api, in the session Candidate's scope, for any Candidate. `ModelGateway` checks the installation approval and the key, then reserves on the installation ledger. On `a841b5b` nothing in this path checks the Operator role (grep finds no `D13` or `evaluationAllowed` in `apps/api/src`). A non-Operator with an approved Career Profile who pastes a visible link would cause a model call, against AC-7.4 and EPIC-0002 D13 (TM-05).

- **CHK-38** A non-Operator pastes a visible, new ATS link → no gateway call, no reservation, and the row is `waiting_to_be_checked` (or the contract's documented status). It uses the same `evaluationAllowed` function as Check again and the worker. If the candidate leaves this out of scope, the candidate review records it as an open Medium against `backend-engineer`, to close before any non-Operator Candidate exists.

### Vulnerability findings (design-time, against the contract and architecture)

| ID | Severity | Component | Description | Recommended fix |
|---|---|---|---|---|
| TM-01 | Medium | `api-contract.r1.md` "Worker job payloads"; `worker/discovery-jobs.ts:52-53` | D13 ("only the Operator's postings are evaluated before slice D") is enforced only by the api producer (`movedTo`). The worker runs `CandidateScope.run(candidateId ?? operatorId)` and evaluates any `candidateId` it is given. The runtime DB role can insert `pgboss.job` rows, so an api bug or SQL injection could make the worker spend on the installation ledger as any Candidate. The contract also only drops **unknown** Candidates, not `revoked` or `deleting` ones. | The worker calls `evaluationAllowed(candidateId)` before any reservation and drops jobs for unknown or non-`active` Candidates. **BLOCKER[backend-engineer]** (contract amendment, one line in "Worker job payloads"); verify with CHK-9. |
| TM-02 | Low | Contract `POST /v1/applications/{id}/sample` ("Before the existing checks pass…") | The wording allows the hidden check to run before the Application ownership check. That would turn `409` against `404` into an existence oracle for another tenant's Application ids. UUIDv4 ids make this hard to exploit. | State the order: 404 for an Application the session Candidate does not hold, then `409 posting_hidden`. Verify with CHK-33. |
| TM-03 | Low | Check again, no rate limit (contract "Known risks") | The idempotent claim bounds the number of jobs per press, but after a wave of `provider_error` or `timed_out` results (which settle the full reservation), each press re-spends on the same rows. A stolen Operator session can drain the USD 50 ceiling faster. The ceiling bounds the damage. | Non-blocking. Optional: reuse `SlidingWindowLimiter` (for example 6 presses per 10 minutes per session) → `429 too_many_requests`, which is a contract change for the owner to decide. Required now: CHK-4, CHK-6 and CHK-8. |
| TM-04 | Low | `posting-evaluator.ts:48`, `discovery.repository.ts:273-284` | `moveToChecking` admits `checking → checking`, so two jobs for the same posting can both reach the model. Check again only claims non-`checking` rows, so it should not create duplicates by itself. Leftover jobs from before the deploy and pg-boss expiry retries still can. | Make the evaluator's claim exclusive, for example a per-job claim token, or `checking` claimed once per job id. Or prove with CHK-11 that it cannot double-reserve. |
| TM-05 | Medium (latent) | `discovery.service.ts:219-227` (pre-existing) | The paste-link path evaluates for any session Candidate in the api, with no D13 gate (S9). Latent while only the Operator can sign in. | Gate it with `evaluationAllowed`. CHK-38. **BLOCKER[backend-engineer]** if non-Operator Candidates can exist on the candidate base; otherwise track as open. |
| TM-06 | Info | Shared `posted_at` backfill | Any Candidate's paste of an ATS link can set the shared date on an undated shared row others hold. The value comes from allowlisted ATS APIs and is never overwritten. | Accepted (AC-5.6). No change. |
| TM-07 | Info | `rssItems` (`remote-boards.ts:202-215`) | The existing per-field `RegExp` built from a constant name stays linear. Adding `pubDate` is safe if the name stays a code constant. | None. |

### Authentication and authorization review

- **Sessions:** unchanged. Server-side session behind `__Host-ja_session` (HttpOnly, Secure, SameSite=Lax), resumed by the global `AuthGuard`. CSRF is a per-session token in `x-csrf-token`, compared in constant time.
- **Credentials:** no new credentials. Google OIDC sign-in is bound to `candidate.google_sub` (`auth/sign-in-decision.ts`).
- **Authorization decisions:** every new and changed route acts for `CandidateScope.require()`, set only by the session interceptor. Data access runs in `TenantDatabase.run` with forced RLS. Bodies are strict, so no client field can name a Candidate. Bypass points to watch:
  1. Any helper taking a raw `Kysely` instead of `CandidateTx` (CHK-24).
  2. The worker trusting `candidateId` (TM-01).
  3. The api paste path evaluating for non-Operators (TM-05).
  4. Ordering of 404 against 409 (TM-02).
- **Elevated flows:** the Operator role changes two outputs (`movedTo`, `waitingReason`). It is read from the identity table in the session's scope, never from the client. The migration runs as the owner role, which still obeys forced RLS (`0017` header). The owner sets `eve.candidate_id` itself and must reset it (CHK-29).

### Secrets and credentials review

| Secret | Where | Handling | Acceptable | Change needed |
|---|---|---|---|---|
| `ANTHROPIC_API_KEY` | `.env` → compose → api (existing) and **worker (new)** | Optional zod key; read through `readApiKey()`; pinned base URL; provider errors not logged | Yes | Worker only, not browser or egress. Verify with CHK-35 to CHK-37. |
| `ANTHROPIC_MODEL` | compose env | Not secret | Yes | Ops note on `SPEND_*` prices. |
| `DATABASE_URL` / `MIGRATION_DATABASE_URL` | compose env | Runtime and owner roles separated (SEC-001) | Yes | None. `0020` must not add grants. |
| Cursor HMAC key | derived from `GOOGLE_CLIENT_SECRET` | Unchanged; `TIER_HASH` changes, so old cursors 400 once | Yes | None. |
| `CANDIDATE_GOOGLE_SUB` (cutover only) | `migrate` env during the EPIC-0002 cutover | Refused by api and worker when set | Yes | DevOps runbook: unset after `migrate`. |

### Dependency and supply chain risks

- No new dependency is expected. Date parsing must use hand-written strict parsers (S4), not a new date library. A new entry in `apps/api/package.json` or `pnpm-lock.yaml` needs a review note. Verify with `git diff origin/main -- '**/package.json' pnpm-lock.yaml`.
- `pg-boss@12.38.0` `insert(name, jobs, { db })` already exists. It ends in `ON CONFLICT DO NOTHING` and runs on the caller's adapter. Its transactional use must pass the Kysely transaction (CHK-5).
- `@ai-sdk/anthropic` and `@mastra/core` are now loaded with a live key in the worker as well. They are pinned exactly in `package.json`. Keep them pinned.

### Data handling and privacy

- **New data:** shared `posted_at`, `posted_date_kind`, `seniority_marker` and reclassified `role_family` (public job facts). Per-Candidate `target_role_families` and `seniority_floor` (job-search preferences: low sensitivity, but they reveal career intent, so they stay under RLS). Per-Candidate status `not_checked`.
- **Where:** Postgres. `job_posting` has no RLS (shared). `job_criteria` and `candidate_posting` have forced RLS.
- **Access:** the session Candidate, through the api. The worker, per job Candidate. The owner role during migration.
- **Leak harm:** low. The worst cross-tenant leak is another Candidate's targets or seniority floor (career intent). No new PII, documents or credentials.
- **Retention:** unchanged. EPIC-0002 B2 must copy the two `job_criteria` columns before dropping the table (architecture r1 "B2 carry-over"); otherwise they are lost. That is data loss, not exposure.

### Security checklist (candidate pass verifies each, with evidence)

- [ ] TLS: unchanged (Caddy in front). No new public route (`Public routes changed: no`).
- [ ] Secrets only in env; worker key per CHK-35 to CHK-37.
- [ ] Dependency scan: no new packages, or reviewed (see above).
- [ ] Input validation: CHK-2, CHK-13 to CHK-16, CHK-17 to CHK-22.
- [ ] Rate limiting: SEC-006 on the Job criteria PUT unchanged; Check again bounded by claim and ceiling (CHK-4, CHK-6, CHK-8); TM-03 decision recorded.
- [ ] Access control and tenancy: CHK-1, CHK-3, CHK-9, CHK-23 to CHK-26, CHK-33, CHK-38.
- [ ] RLS integrity after migration: CHK-28 to CHK-32.
- [ ] Spend safety: CHK-6, CHK-10 to CHK-12; TM-01 fixed.
- [ ] Logging: ids and counts only (S1 repudiation line, CHK-32, CHK-36).
- [ ] Backups: the cutover requires a verified backup before `0016`→`0020` (DevOps, architecture r1). Roll back by restore, not `down`.
- [ ] Transactions: claim plus enqueue atomic with timeouts (CHK-5, CHK-7).

### Overall risk rating

**Medium.** The new surface is small: one authenticated, CSRF-protected bulk POST, two validated settings fields, a read-time predicate under existing forced RLS, and a migration with no policy changes. The tenancy foundations from EPIC-0002 A1 are sound: transaction-local scope, a forced-RLS owner role, and runtime roles without BYPASSRLS. The rating is Medium rather than Low for two reasons. First, the epic connects a live Anthropic key to a worker that trusts a job-payload `candidateId`. Second, the paste path already evaluates for any Candidate. Together these make D13 an api-only promise until TM-01 and TM-05 are closed. Untrusted date parsing is the main robustness risk. JavaScript's lenient `Date` makes "looks right, is wrong" values likely unless the parsers are strict.

### TL;DR for the engineering manager

The role-relevance work is low-risk for data exposure: settings stay per Candidate under forced RLS, and Check again is a CSRF-protected write that can only claim the caller's own rows. Fix before launch:

1. **TM-01 (Medium, contract):** the worker must refuse to evaluate for a Candidate that is unknown, not active, or not allowed paid checks. Today only the api enforces "Operator only", and the worker gains a live API key in this epic.
2. **TM-05 (Medium, latent):** pasting a link evaluates for any Candidate. Gate it with the same rule before any non-Operator can sign in.
3. **Strict date parsing (S4):** never rely on `Date.parse` for feed values. Bound and round-trip every value, and keep one bad date from aborting a source.

Everything else is Low or Info. Recommendation: proceed with implementation. The candidate pass must run CHK-1 to CHK-38 against the candidate SHA.

### Cost reporting

Mode: reporting_only. Estimate unavailable: no pricing or attempt telemetry in this session. Actual cost unavailable for this session.

### Blockers

- BLOCKER[backend-engineer]: TM-01. Amend the contract's "Worker job payloads" row: the worker checks `evaluationAllowed(candidateId)` and `candidate.state = 'active'` before any reservation, and otherwise drops the job (ids-only log) or moves the row to `waiting_to_be_checked`. Evidence: `worker/discovery-jobs.ts:52-53`; runtime DML on `pgboss` in `db/database-roles.ts:92-101`.
- BLOCKER[backend-engineer] (conditional): TM-05. Gate `pasteLink` evaluation with `evaluationAllowed`, or record it as open with an owner if no non-Operator Candidate can exist on this base. Evidence: `discovery/discovery.service.ts:219-227`.
- Non-blocking, for contract wording: TM-02 (404 before 409 on `…/sample`), TM-03 (rate-limit decision), TM-04 (exclusive evaluator claim or proof).
