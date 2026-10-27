# EPIC-0007 Phase 3: Security candidate review

- **Pass:** candidate verdict. I did not write `threat-model.r1.md` and wrote no product or test code in this run.
- **Candidate:** `feat/epic-0007-phase3` at `186ae68de2b042838ba8a98d6967117795307777`, worktree `job-assistant-worktrees/epic-0007-p3`. Delta reviewed: `git diff 412ee14..186ae68` (95 files). The candidate tree was clean before and after (`git status --short`: 0 lines). HEAD did not change.
- **Scratch:** a detached worktree at `186ae68` under `$TMPDIR/kilo/sec-p3`, used for two probe specs and the suite runs below, then removed (`git worktree list` shows no `sec-p3`). Nothing was pushed.
- **Inputs:** `threat-model.r1.md`, `api-contract.r1.md`, `architecture.r2.md`, `owner-decisions.md` (D12 to D16), `.runs/epic-0007-p3b/reports/qa-gate.md` (r3, Pass), `.runs/epic-0007-p3/reports/qa-gate.r2.md`.
- **Evidence logs:** `.runs/epic-0007-p3b/reports/security-logs/` (SHA-256 prefixes: `catalog-probe.json` 3c30eced5ee9, `ssrf-parser-target-probe.json` f69acb5aeb7c, `api-security-suites.log` edaed7e2cadd, `web-security-suites.log` ed182e08a79f, probe sources `zz-secprobe.int-spec.ts` 11104ac2b0cc and `zz-secprobe.spec.ts` 5cd8b1793196).

## TL;DR

**Verdict: PASS. No blockers.** All 9 Phase 3 required checks hold on `186ae68`, verified against the code, a fresh migration's catalog and test runs I executed myself. Forced RLS and the exact `stack_post_candidate` policy are on all four new tables. The runtime role reads nothing and writes nothing without the tenant setting, and a cross-Candidate upsert is refused by the policy. Each Candidate's own record gates their registration, scheduled reads and summary part. The shared EPIC-0005 row has no effect on Hiring, and its write still answers `404` to non-Operators. The advisory lock is transaction-scoped, taken first and keyed by the scope id. The feed client, parser and target builder are unchanged from EPIC-0005 and hold against my SSRF, XXE and billion-laughs probes. Three Low findings remain: one carried design item and two small hardening gaps. None blocks Phase 3.

## Verdict

| Item | Result |
|---|---|
| Phase 3 required checks 1 to 9 | **All pass** |
| P3-1 to P3-17 rows | Pass, with Low findings SEC-P3-01 (P3-2 defence in depth, was SEC-E7-05) and SEC-P3-02 (P3-11 run-time log line) |
| Extra checks in the brief | All pass (see "Extra checks") |
| Blockers | **None** |
| Overall risk rating | **Low** for Phase 3 as built (Medium before verification, per the threat model) |

This verdict does not authorize merge or deployment.

## Commands I ran (scratch worktree at `186ae68`)

| Command (cwd) | Exit | Result | Log |
|---|---|---|---|
| `npx vitest run --project integration test/zz-secprobe.int-spec.ts` (apps/api): fresh template DB from every migration through 0021, then catalog queries and runtime-role probes | 0 | 1/1, output in JSON | catalog-probe.json |
| `npx vitest run --project unit src/zz-secprobe.spec.ts` (apps/api): allowlist, target, parser and test-origin probes against the real functions | 0 | 1/1, output in JSON | ssrf-parser-target-probe.json |
| `npx vitest run --project integration --project unit` on 17 files: `hiring-posts-security`, `qa-hiring-isolation`, `qa-hiring-verification`, `qa-hiring-registration`, `qa-hiring-scheduled-read`, `hiring-posts`, `hiring-posts-reader`, `hiring-posts-summary`, `cross-candidate`, `row-level-security`, `stack-posts`, `stack-posts-isolation` int specs; `stack-posts-lint-guard`, `stack-posts-separation`, `email-hiring-posts`, `qa-migration-numbers`, `migrations/index` unit specs | 0 | **17 files, 716/716** | api-security-suites.log |
| `npx vitest run --maxWorkers=2` on `hiring-alert-feeds`, `hiring-posts`, `stack-posts-alert-feeds`, `hiring-phase3-gate` (apps/web) | 0 | **4 files, 204/204** | web-security-suites.log |

The QA gate r3 independently ran the full suites on the same SHA: api 6885/6885, contracts 828/828, web 2571/2571 (alone), E2E 236/236.

## Per-check evidence: Phase 3 required checks

### 1. Forced RLS and the copied `stack_post` policy on all four tables (P3-3a/c, P3-16b): PASS

- **SQL.** `apps/api/src/db/migrations/0021-hiring-posts.ts:93-99` loops over `HIRING_TABLES` (`:28`, the four tables): `enable row level security`, `force row level security`, and one `<table>_candidate` policy `for all using (…) with check (…)`, where `CURRENT_CANDIDATE` (`:31`) is `nullif(current_setting('eve.candidate_id', true), '')::uuid`, the 0017 text.
- **Catalog after a fresh migrate** (catalog-probe.json):
  - `pg_class`: `relrowsecurity = true` and `relforcerowsecurity = true` for `hiring_alert_feed`, `hiring_post`, `hiring_post_run`, `hiring_feed_verification` (and `stack_post` for comparison).
  - `pg_policies`: exactly one policy per table, `cmd = ALL`, `roles = {public}`. `qual` and `with_check` are both `(candidate_id = (NULLIF(current_setting('eve.candidate_id'::text, true), ''::text))::uuid)`, byte-identical to `stack_post_candidate`.
  - Grants: `ja_runtime` has `DELETE,INSERT,SELECT,UPDATE` only (no `TRUNCATE`, `REFERENCES` or `TRIGGER`). The owner role has the full set. Neither role appears with `rolbypassrls` (the query returned no row with the flag set).
- **Runtime role with no tenant setting:** `select count(*)` returns `0` from each of the four tables after a row was seeded by the superuser. `insert into hiring_feed_verification` fails with `new row violates row-level security policy`.
- **Wrong scope:** scoped to a random Candidate id, `update hiring_feed_verification` affects 0 rows, and `insert … on conflict (candidate_id) do update` naming the Operator's id fails with the same policy error.
- Repo tests also cover this: `hiring-posts-security.int-spec.ts:73-140` (policy text equality, zero rows unscoped, refused insert, composite FK refusal, `url` and `canonical_url` checks), `qa-hiring-isolation.int-spec.ts:90-155`. `row-level-security.int-spec.ts` adds `HIRING_TABLES` to its RLS table list (`:12-15`), so the catalog test fails on any future unclassified table.

### 2. Cross-Candidate registry entries for all five routes (P3-3b, P3-13e): PASS

- `apps/api/test/cross-candidate.cases.ts:25-29` adds five entries: `GET hiring-feeds`, `PUT hiring-feeds/verification` (proof: "writes only the caller's row; another Candidate's row, their registration gate and their reads are unchanged"), `POST hiring-feeds`, `DELETE hiring-feeds/:id`, `GET hiring-posts`.
- `cross-candidate.int-spec.ts:196-238` implements each one. The `PUT` case (`:204-215`) compares the other Candidate's row before and after with `toEqual(before)`. Seeded markers (`OWNER-BASIS-MARKER`, `OWNER-HIRING-LABEL`, `OWNER-HIRING-POST`) never reach B's responses. Passed in my run.

### 3. Cross-Candidate gate test (P3-5b, P3-14a, P3-15b): PASS

- **Code.** Registration: `hiring-posts.service.ts:79` (pre-check) and `hiring-posts.repository.ts:117` (locked re-check) both call `ownHiringRecordIn(trx, candidateId)` (`:245-252`), which filters `where candidate_id = <scope id>` inside the passed `CandidateTx`. Reader: `hiring-posts-reader.ts:44` returns `skipped_unverified` before `feeds()` or any `http.get`. Summary: `stack-posts-summary.ts` computes `hiringVerified` from `hiring_feed_verification where candidate_id = <summary Candidate>` in the same `CandidateTx` and reads `hiring_post` only when it is true.
- **Tests (passed in my run):** `hiring-posts-reader.int-spec.ts` (P3-5b both directions, `:166` the reverse), `qa-hiring-scheduled-read.int-spec.ts:136-198` (HAF:746, :756, :765, :797), `qa-hiring-isolation.int-spec.ts:269-292` (DSH:249, :258: A's record never adds the Hiring part to B's summary, and B's unique titles never reach A's), `cross-candidate.int-spec.ts:217` (A's record never lifts B's `409`).

### 4. Shared-record independence and EPIC-0005 Operator-only write (P3-5c, P3-15a, P3-17a): PASS

- No Hiring file names `alert_feed_verification`, `isOperator` or `verificationIn(` (grep over `apps/api/src/stack-posts/hiring-*`: no match). `stack-posts-separation.spec.ts` enforces this as a test (`:66-68` in the diff).
- `stack-posts.controller.ts` is unchanged in the delta. `:53` still has `if (!(await this.service.isOperator())) throw new ApiException("not_found")`. The `stack-posts.service.ts` diff touches only `register` (adds the `in_other_list` pre-check).
- The summary keeps `verified` from the shared row for the Stack posts parts only and `hiringVerified` from the own row for the Hiring part only. The `stackPostsReadBlocks` split in `email-content.ts` leaves the Stack posts output path unchanged.
- **Tests (passed):** `qa-hiring-verification.int-spec.ts:353-372` (HAF:692 the Operator's Hiring save never writes the shared row; HAF:701 Bola gets `404 not_found` on the EPIC-0005 `PUT` and nothing is written; HAF:710), `qa-hiring-scheduled-read.int-spec.ts:136` (shared row present, no own record → no request) and `:190` (shared row absent does not stop the Hiring read), `qa-hiring-isolation.int-spec.ts:293-305` (DSH:222, :238 matrix), `hiring-posts-security.int-spec.ts:143` (shared row present, 0021 leaves `hiring_feed_verification` empty).

### 5. `PUT` CSRF, session and strict-body refusals; scope-only upsert (P3-12a/c/e, P3-13a/b): PASS

- **Route.** `hiring-posts.controller.ts:44-52`: `@Put`, no path or query parameter, no `@Public()` and no CSRF exemption (grep for `Public|SkipCsrf|csrfExempt` in `src/stack-posts/`: none). The global guard and its CSRF check are unchanged in the delta (`src/auth`, `src/http` have no diff).
- **JSON only.** `requireJson` (`:22-24`) refuses anything but `application/json` with a plain `400` before validation, on the `PUT` and the `POST`.
- **Strict body.** `alertFeedVerificationRequestSchema` (strict) plus `verificationFieldErrors` (all field errors at once). Future dates are refused against the server's WAT day (`hiring-posts.service.ts:67`).
- **Upsert.** `hiring-posts.repository.ts:59-67`: `candidate_id` comes from `tenant.run`'s scope. `on conflict (candidate_id) do update set verified_on, verification_basis, updated_at = at`, where `at` is the server clock (`this.clock.now()`, service `:68`). No `returning *`. The response is read back with `ownHiringRecordIn`, and `toVerification` (service `:31-33`) maps three fields with no spread.
- **Tests (passed):** `qa-hiring-verification.int-spec.ts:264-285` (no session `401`, no token `403 csrf_invalid`, wrong session's token `403`, invalid body without session still `401`; no row in each case), `hiring-posts.int-spec.ts:277-281` (`text/plain` and form encoding refused, no write), `qa-hiring-verification.int-spec.ts:177-262` (future date, missing fields, 501 characters, control characters, each with all field errors and no write), `:218` and `:225` (`candidateId` in the body → `400`, and no row for the named Candidate), `:124-165` (one row, last write wins, `updated_at` advances, concurrent saves never mix), `:343` (HAF:656: Bola's save leaves Ada's row identical, update time included).

### 6. The basis is never logged or echoed, and comes back only to its author (P3-6c/d/f): PASS

- Hiring logger calls (grep): the only verification log line is `Hiring feed verification saved for Candidate ${id}` (service `:69`). No logger call names `basis` or `verification_basis`. Field errors carry codes only (`ApiException.badRequestWithFieldErrors`).
- The basis is read only by `ownHiringRecordIn` (own row) and returned only in `GET hiring-feeds` and the `PUT` response. The summary reads only `candidate_id` from the table.
- Web: the basis appears only as the dialog textarea's `value` (`verify-alert-source-dialog.tsx:79, :149`). No `dangerouslySetInnerHTML` in `features/manage-alert-feeds`, `components/stack-post-list` or `pages/stack-posts`.
- **Tests (passed):** `hiring-posts.int-spec.ts:330` (HAF:615, P3-6c/d: marker not in any log line or error body), `qa-hiring-verification.int-spec.ts:315` (HAF:610) and `:325` (HAF:619: each Candidate's feeds response holds only her own basis), `qa-hiring-isolation.int-spec.ts:306` (no basis in the summary), `qa-hiring-verification.int-spec.ts:101` (exact key set; no `canRecordVerification`). Grep for `canRecordVerification|hiringFeedsVerificationSchema` in `packages/contracts/src`, `apps/api/src` and `apps/web/src` (non-test): none.

### 7. Per-Candidate loop: active only, own-row gate, failure isolation, no carried state (P3-14a/b/c): PASS

- **Code.** `apps/api/src/worker/stack-posts-jobs.ts:51-67`: `runScheduled` runs the Stack posts read (Operator scope, unchanged) and then `runHiringReads` in separate try/catch blocks. Neither stops the other. `:84-96`: `tenant.eachCandidate(...)`, which runs each id in its own `CandidateScope.run` (`tenant-database.ts:105-109`, AsyncLocalStorage). Each iteration skips unless `candidateIdentity(id).state === "active"` and has its own try/catch. The log line holds the Candidate id and a class name only.
- Every repository call opens its own `forCandidate` transaction with `set_config('eve.candidate_id', id, true)` (`tenant-database.ts:35`, transaction-local). `HiringPostsReader` has no instance fields other than its injected repository, HTTP client, clock and logger. Verification, feeds and criteria are read inside each call.
- **Tests (passed):** `qa-hiring-scheduled-read.int-spec.ts:178` (HAF:797 non-active not read even with a record), `:201-245` (HAF:774, :783: one Candidate's failure, or the Stack posts read failing, stops neither the other Candidate nor the other read), `hiring-posts-reader.int-spec.ts:177` (P3-14c: same results in either iteration order).

### 8. Advisory lock: transaction-scoped, first, keyed by the scope id; cross-list race (P3-4b/c/d): PASS

- `stack-posts.repository.ts` (diff): `FEED_REGISTRATION_LOCK_CLASS = 72_007_001` and `takeFeedRegistrationLock` = `pg_advisory_xact_lock(class::int, hashtext(candidateId::text))`. Both `insertFeedWithPosts` implementations call `applyTransactionTimeouts(trx, REGISTER_FEED_TIMEOUTS)` and then the lock as the first statement (Stack posts: `+takeFeedRegistrationLock(trx, candidateId)` before the `alert_feed_verification FOR UPDATE`; Hiring: `hiring-posts.repository.ts:115-116`). The id is `tenant.run`'s scope id and never a parameter from the request. Lock order is the same in both routes, so they cannot deadlock.
- **Tests (passed):** `hiring-posts-security.int-spec.ts:186` (class distinct from every other advisory key), `:193` (one URL to both lists at once, 50 rounds, exactly one list each time), `:216` (barrier variant), `:255` (P3-4c: two Candidates do not wait on each other), `:275` (lock wait over 3 s → `503` with `Retry-After: 5`, nothing stored), `:294` (P3-4d: no lock held after the transaction; the QA r3 database-scoped query), `:304` (HAF:730 registration racing the first save never stores a feed without the record).

### 9. No backfill from `alert_feed_verification` (P3-16c): PASS

- `0021-hiring-posts.ts` has no `insert` and no reference to `alert_feed_verification` (read in full, `:33-101`). `down` (`:103-106`) drops only the four hiring tables.
- Catalog probe: `select count(*) from hiring_feed_verification` = `0` after migrate.
- **Tests (passed):** `hiring-posts-security.int-spec.ts:143` (shared row seeded before 0021 → table empty after), `qa-hiring-isolation.int-spec.ts:335`, `:174` cascade on Candidate deletion (P3-16d), `qa-migration-numbers.spec.ts` and `migrations/index.spec.ts` (0021 last, in `migrationsFor` and `SCHEMA_MARKERS`).

## Other P3 rows

| Row | Result | Evidence |
|---|---|---|
| P3-1 SSRF | Pass | `alert-feed-http.ts`, `alert-feed-http.provider.ts` and the contracts pattern have no diff. Lint-guard probes for the four hiring files (`fetch`, `import("node:https")`, `board-http.js`) were added and pass (`stack-posts-lint-guard.spec.ts`, diff `+124-133`). The DB check equals the pattern plus 512 (catalog-probe.json `hiring_alert_feed_url_check`). See "Extra checks" for my probes. |
| P3-2 Content | Pass, Low SEC-P3-01 | The reader uses `parseAlertFeed` and `toStackPosts` only (`hiring-posts-reader.ts:84-91`). DB checks on `canonical_url`, `title`, `snippet` are present. The web renders title and snippet as React text. Email uses `untrusted()` and `escapeHtml` (`email-content.ts` `hiringPostsBlocks`, `:648`, `:667`). `email-hiring-posts.spec.ts:111` asserts `&lt;script&gt;`. The web title test is `hiring-posts.test.tsx:106-108`. The web prefix check recommended as SEC-E7-05 was not added (SEC-P3-01). |
| P3-7 Feed URL secrecy | Pass | See "Extra checks". |
| P3-8 Foreign delete | Pass | `hiring-posts.repository.ts:133-135` deletes `where candidate_id = scope and id = $1`. The controller checks the UUID first (`:68`). Tested in `cross-candidate.int-spec.ts:228`. |
| P3-9 Retention | Pass | `applyRetention` (`:162-173`) is scoped by `candidate_id` and touches `hiring_post` and `hiring_post_run` only. `qa-hiring-scheduled-read.int-spec.ts:407`. The privacy page adds the posts retention sentence (`retention-section.tsx`, `hiringCopy.dataRetentionPosts`). |
| P3-10 Separation | Pass | The widened separation pattern and the hiring import test are in `stack-posts-separation.spec.ts`. The only cross-module import is `../submission/wat-day.js`, a pure date helper explicitly allowed by the test. No `ingestPastedLink`. Row "Check this job" opens an empty field and sends nothing (`hiring-posts.test.tsx:381-403`). |
| P3-11 Exhaustion | Pass, Low SEC-P3-02 | Limits and paging are server-side (11th feed → `limit_reached`; `?page` pattern, `qa-hiring-isolation.int-spec.ts:239`). Sequential loop with per-Candidate try/catch. No log line or alert when one job run passes 6 hours, and the threat model asked for one. |
| P3-12d | Pass | The only web caller of `HIRING_FEED_VERIFICATION_PATH` is `saveHiringFeedVerification` (`hiring-repository.ts:32`), reached only from the dialog's `submit` (`verify-alert-source-dialog.tsx:90-97`) through `useSaveVerification`. Nothing reads the URL to call it. Cancel, Escape and refused fields send no `PUT` (`hiring-alert-feeds.test.tsx:272, :286, :317`). |
| P3-13d | Pass | `hiring_feed_verification` appears in `src` only in the migration, `schema.ts`, `hiring-posts.repository.ts` (the only writer) and `stack-posts-summary.ts` (reads `candidate_id`). Enforced by a test in `stack-posts-separation.spec.ts`. |
| P3-17d | Pass | `feed-list.ts:95` maps `hiring` to `saveHiringFeedVerification` and `stack` to `saveAlertFeedVerification`. The test asserts that the Hiring save leaves the shared record null (`hiring-alert-feeds.test.tsx:191`). |

## Extra checks requested in the brief

| Check | Result | Evidence |
|---|---|---|
| Feed fetch allowlist `google.com/alerts/feeds/{digits}/{digits}` only | Pass | `assertAlertFeedUrl` (`alert-feed-http.ts:54-75`): pattern, then a `URL` re-check of protocol, host, port, credentials, query, hash and path. The request is the constant origin plus the parsed path (`:119`). Probe: only `https://www.google.com/alerts/feeds/1/2` is accepted. Trailing slash, `?x=1`, `#a`, `.evil.example` suffix, `@evil.example` userinfo, `%2e%2e`, `:443`, `http:`, trailing `\n`, Arabic-Indic digits and a `google.com/url` link all throw `url_not_allowed`. |
| No redirects | Pass | `redirect: "manual"` (`:139`); any 3xx → `redirected` (`:125`). Tested at HAF:927. |
| Size and time limits | Pass | `AbortSignal.timeout(10_000)`; `content-length` above 1 MiB is refused, and the streamed body is cancelled at cap + 1 (`:157-189`). Unchanged from EPIC-0005. |
| Parsing safety and entity expansion | Pass | `parseAlertFeed`: saxes non-validating, `doctype` handler throws, depth cap 16, entry cap 100. Probe: billion laughs, external `SYSTEM` entity, undeclared entity and 5,000-deep nesting each → `NotAFeedError`. |
| Only LinkedIn `/posts/` and `/pulse/` stored from the `url` param, never requested | Pass | `stack-post-target.ts:20-45` parses the `url` parameter of `https://www.google.com/url` and never requests it. It requires https, no port, no credentials and a `linkedin.com` host, and rebuilds the URL as `https://www.linkedin.com` + path. Probe: `.linkedin.com.evil.example`, `javascript:`, `evil.example`, credentials, `/jobs/view/1`, `http:` and `google.com/search` → `null`. A query string such as `?x="><script>` is dropped (only the path is kept). Outbound tests: `qa-hiring-scheduled-read.int-spec.ts:347` (OUT:49: 20 entries behind Google redirect links, exactly one outbound request, to the feed) and E2E OUT3-03 to OUT3-05 (QA r3 full E2E pass). |
| Title and snippet rendered as text (web and email) | Pass | Web: `StackPostRowBody` puts title and snippet in React children; `href={post.canonicalUrl}` with `rel="noopener noreferrer"` and `target="_blank"`. Email: `untrusted()` plus `escapeHtml` on title, label and href. Tests: `hiring-posts.test.tsx:106`, `email-hiring-posts.spec.ts:111`. The parser can yield `<script>` as a title string (probe `scriptTitle`), so this holds only because every sink treats it as text. Both current sinks do. |
| Feed URL masked everywhere except the registration response | Pass | `toAlertFeed` (`stack-posts.service.ts:32-41`) emits `maskedUrl` only, and `hiringAlertFeedsResponseSchema` is strict with `alertFeedSchema` (no `url`). Posts use `source.maskedUrl` (`hiring-posts.service.ts:137`), the summary uses `maskAlertFeedUrl` (`stack-posts-summary.ts`), and logs use the mask and feed id. Only `register` returns `url: result.feed.url` (`hiring-posts.service.ts:114`), with `no-store`. The web drops it at once (`hiring-repository.ts:44-46` keeps `toAlertFeed(body.feed)`, which has no `url`). Tests assert that no digits of the feed id reach lists, the `PUT` response, the summary or logs (`hiring-posts.int-spec.ts:94, :192, :376`; `qa-hiring-registration.int-spec.ts:102, :134`; `hiring-posts-summary.int-spec.ts:202`). `no-store` is asserted on all five routes. |
| JSON-only guard on hiring writes | Pass | `requireJson` on `PUT` and `POST`. `DELETE` has no body. Tested in `hiring-posts.int-spec.ts:277, :294`. |
| `in_other_list` and `duplicate` oracle limited to the caller's own lists | Pass | `hiringFeedUrlExists`, `stackFeedUrlExists` (`hiring-posts.repository.ts:264-270`) and the Stack-side `feedUrlInHiringList` and locked re-check all filter `candidate_id = scope` under forced RLS. Test: `cross-candidate.int-spec.ts:217` (A's URLs in either list never refuse B), `qa-hiring-isolation.int-spec.ts:171` (HAF:1022 same URL for two Candidates gives two rows). |
| E2E feed stand-in cannot leak into production config | Pass | `ALERT_FEED_TEST_ORIGIN` and `…_ENABLED` are set only in `apps/e2e/support/global-setup.ts:105-106`, in the child env of the E2E api (`NODE_ENV: "test"`). No Compose file, Dockerfile, script or CI file in the delta (`git diff --stat` over `docker docker-compose.yml scripts`: empty). The seam is unchanged and refuses production. Probe: `NODE_ENV=production` → throws; flag missing → throws; `http://169.254.169.254:80` → throws (not loopback); `createAlertFeedHttp({ testOrigin, production: true })` → throws. The stand-in's `/__control/*` paths are unreachable from the api because the allowlist admits only `/alerts/feeds/{d}/{d}`. |
| EPIC-0005 verification still Operator-only | Pass | Check 4 above. |

## Threat model

| Actor | Attack vector | Potential impact | Likelihood (as built) |
|---|---|---|---|
| Another Candidate | Reads or writes hiring rows or the verification record through a missing filter or policy, or probes `duplicate`/`in_other_list` with a victim's URL | Cross-tenant leak of feed URLs (bearer capabilities), posts or basis text; forged consent | Low: forced RLS with the exact policy, explicit filters, cross-Candidate tests on all five routes |
| External site visited by a signed-in Candidate | Cross-site `PUT`/`POST` to record consent or register a feed | Feeds read without the Candidate's decision (D14) | Low: session plus `x-csrf-token`, JSON-only, `sameSite: lax` |
| Hostile feed content | Script, `javascript:` or look-alike hosts in entries; XML entity bombs | Stored XSS, phishing link, worker DoS | Low: unchanged parser and target builder, text-only sinks, DB checks |
| Hostile feed host or misconfiguration | Redirect, large or slow body, test origin left on in production | SSRF, resource exhaustion | Low: fixed origin and path, no redirects, 10 s and 1 MiB, production-refused test origin |
| Scheduler scope bug | State carried between Candidates in the per-Candidate loop | Cross-tenant reads, consent bypass | Low: AsyncLocalStorage scope, transaction-local setting, stateless reader, order test |

## Vulnerability findings

| ID | Severity | Component | Description | Recommended fix |
|---|---|---|---|---|
| SEC-P3-01 | Low | `packages/contracts` `stackPostSchema.canonicalUrl`; `components/stack-post-list/ui/stack-post-list.tsx:80` | SEC-E7-05, still open. `canonicalUrl` is `z.string()`, and the shared row uses it as `href` with no prefix check. Today only `stackPostTarget` and the DB check (`like 'https://www.linkedin.com/%'`) stop a `javascript:` URL. Both hold, so this is not exploitable now. A future server path that skipped them would reach the dashboard and email unfiltered. | Tighten `canonicalUrl` in contracts to `z.string().startsWith("https://www.linkedin.com/")` (a minor version), or render the anchor only when the value has that prefix. Owner: backend-engineer (contracts) or frontend-engineer. Backlog; not a blocker. |
| SEC-P3-02 | Low | `apps/api/src/worker/stack-posts-jobs.ts` `runHiringReads` | Threat-model P3-11 asked for a log line or alert when one job run passes 6 hours (the sequential loop's worst case is about 85 Candidates). There is none, and the EPIC-0007 folder has no DevOps config noting the per-Candidate run-time bound. A long run is a singleton job, so the next cron tick is skipped silently and no data is exposed. | Record the run's start time and log a `warn` with the elapsed time and Candidate count when it passes 6 h. Note the bound in DevOps config with EPIC-0002 slice C. Owner: backend-engineer / devops. Backlog; not a blocker. |
| SEC-P3-03 | Low | `hiring_feed_verification`; privacy page | SEC-E7-06, carried and accepted for Phase 3 in the architecture. No route clears a recorded verification. The basis text stays until account deletion, and the privacy page does not say so (the Hiring copy says "Only you see the basis"). | Backlog as in SEC-E7-06: `DELETE …/hiring-feeds/verification` (own row, CSRF) and one privacy sentence. Owner: backend-engineer / copywriter. Not a blocker. |

Areas checked with no finding: authentication (global guard unchanged), authorization (no role check by design; scope from session only), input validation (strict schemas, JSON-only, server date rule), secrets (no new secret or env var; the test origin is E2E-only and production-refused), dependencies (no package added; `saxes` unchanged), infrastructure (no new deployable, Compose or CI change), logging (masks, ids and class names only).

## Authentication and authorization review

- **Sessions and CSRF:** unchanged. All five routes sit behind the global `AuthGuard`. Writes need `x-csrf-token`, and the session check comes first (tested: invalid body without a session is still `401`).
- **Credentials:** none stored. No passwords.
- **Authorization:** tenancy comes from `CandidateScope` (session interceptor, or `eachCandidate` in the worker), never from request input. Every hiring statement runs in `forCandidate` with a transaction-local `eve.candidate_id`, under forced RLS, and names `candidate_id`. The bypass paths (a superuser or an RLS-bypassing role) are not used by the runtime role (no `rolbypassrls`).
- **Elevated flows:** none added. The EPIC-0005 Operator-only write is unchanged and still `404`s for others before validation.

## Secrets and credentials review

| Item | Handling | Acceptable | Change |
|---|---|---|---|
| Hiring Alert feed URLs (bearer capabilities) | Plain text in `hiring_alert_feed.url` under forced RLS; full value only in the `201` (`no-store`), dropped by the web client; masked in lists, posts, summary and logs | Yes (matches EPIC-0005) | None |
| Verification basis | Per Candidate under RLS; returned only to its author; never logged | Yes | SEC-P3-03 (retention wording) |
| `ALERT_FEED_TEST_ORIGIN` | Set only in the E2E harness child env; loopback-only; needs the enable flag; refused when `NODE_ENV=production` | Yes | Keep the SEC-E5-04 deploy assertion |
| Session cookie and CSRF token | Unchanged | Yes | None |

## Dependency and supply chain risks

No dependency added or upgraded in the delta. `saxes` 6.0.0 is reused (non-validating; DOCTYPE refused). The E2E stand-in is a plain `node:http` script with no dependencies.

## Data handling and privacy

Phase 3 stores, per Candidate: up to 10 Hiring feed URLs, LinkedIn post titles and snippets (public third-party text, may name people; at most 90 days and 2,000 rows), run rows, and one permitted-use record (a date and up to 500 characters). All of it is readable only by that Candidate under forced RLS (D12). Deletion of a Candidate cascades to all four tables (tested). A leak of feed URLs or cross-Candidate rows would hurt most. Both are covered above.

## Security checklist

Phase 3:

- [x] Forced RLS with the copied `stack_post` policy on all four hiring tables; four tables only; no EPIC-0005 table changed; no backfill
- [x] All five routes in the cross-Candidate registry; `no-store` on all five
- [x] `PUT hiring-feeds/verification`: session, CSRF, JSON-only strict body, no id input, scope-only upsert, server `updated_at`, the only writer of the table
- [x] No `canRecordVerification`; `verification` mapped field by field; the basis only to its author and never logged
- [x] Registration, reads and the summary part gated by the Candidate's own record; the shared row never read by Hiring code
- [x] Per-Candidate transaction advisory lock first in both registration routes; cross-list race tests pass
- [x] Per-Candidate scheduled read: active only, own scope, own try/catch, no carried state
- [x] EPIC-0005 Operator-only verification write unchanged
- [x] SSRF, content, separation and retention rows as specified
- [ ] Run-time warning past 6 hours (SEC-P3-02, Low, backlog)
- [ ] `canonicalUrl` prefix enforced at the contract or render (SEC-P3-01, Low, backlog)

General:

- [x] TLS, secrets in env vars, dependency scanning: unchanged; no new package or secret
- [x] Input validation at the boundary; server re-checks
- [x] Rate limiting: per-Candidate feed limit, paging, retention caps (paste limit still backlog SEC-E7-03)
- [x] Logging: masks and ids only; no basis, no feed URL
- [x] Backups: new tables covered by the existing database backup
- [x] Access control: forced RLS and `candidate_id` filters on every new table and query

## Overall risk rating

**Low.** Phase 3 adds four tenant tables, five routes and a per-Candidate scheduled reader of external content. Each tenancy surface is closed by forced RLS with a policy I confirmed in the live catalog, explicit scope filters, and cross-Candidate tests that I ran. The external-content path reuses EPIC-0005's unchanged, probe-tested client, parser and target builder. The three remaining items are hardening and data-minimisation gaps with no current exploit path.

## TL;DR for the engineering manager

Phase 3 is ready from a security standpoint. Each person's feeds, posts and permitted-use record are walled off at the database level, and I confirmed this against a freshly migrated database. One person's record never turns on reads for anyone else. The older Stack posts record has no effect on Hiring feeds, and only the Operator can still write that older record. Feed fetching stays locked to Google Alerts feed URLs, follows no redirects, and refuses malicious XML. The LinkedIn links in entries are stored, never fetched. Three Low items go to the backlog: tighten the stored-link type, log a warning if the scheduled read runs over 6 hours, and add a way to clear the permitted-use record. Recommendation: Phase 3 passes the security gate. This is not a merge or deployment approval.

## Cost reporting

Mode `reporting_only`. Whole-feature estimate: **Estimate unavailable** (no pricing or token telemetry in this environment). Actual cost: **Actual cost unavailable** for this session.

## Blockers

None. SEC-P3-01 to SEC-P3-03 are Low backlog items, not `BLOCKER`s.
