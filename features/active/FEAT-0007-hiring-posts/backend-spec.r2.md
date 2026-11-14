# EPIC-0007 Phase 3: Backend implementation report (backend-spec r2)

Task: `implementation`, Phase 3 only. Author: Backend Engineer session (not independent QA or review).
Workspace: `job-assistant-worktrees/epic-0007-p3-be`, branch `feat/epic-0007-phase3-be`, base `412ee14`.
**Candidate HEAD: `b7531d8620ea81ff78d04857f2c1f728b6e16ea8`** (clean tree, not pushed).

## TL;DR

Phase 3 backend is built as `api-contract.r1.md` states, with no contract change.

- **Contracts v1.20.0** (first commit, `61b01f7`): `HIRING_ALERT_FEEDS_PATH`, `HIRING_FEED_VERIFICATION_PATH`, `HIRING_POSTS_PATH`, `HIRING_ALERT_FEED_LIMIT = 10`, `hiringAlertFeedsResponseSchema` (`verification | null`, `feeds`, `limit`), `hiringPostsResponseSchema`, and field problem `in_other_list`. There is no `canRecordVerification`.
- **Migration `0021-hiring-posts`** adds four tables: `hiring_alert_feed`, `hiring_post`, `hiring_post_run`, `hiring_feed_verification`. Each has forced RLS and one `<table>_candidate` policy, byte-equal to `stack_post_candidate`. Deletes cascade from `candidate`. There is no backfill. `down` drops only these four. Schema marker, migration index and number tests are updated.
- **Routes:**
  - `GET` and `POST /v1/stack-posts/hiring-feeds`, `PUT …/hiring-feeds/verification`, `DELETE …/hiring-feeds/:id` and `GET /v1/stack-posts/hiring-posts`.
  - All five send `no-store`. None has a role check.
  - Registration order: body → 409 when the caller has no own record → `limit_reached` → `duplicate` → `in_other_list` → fetch. The locked insert then takes `pg_advisory_xact_lock(FEED_REGISTRATION_LOCK_CLASS, hashtext(candidate_id))` first and re-checks in the same order. A lock wait over 3 s answers 503 with `Retry-After: 5`.
- **EPIC-0005 changes** (only these three):
  - The Stack posts registration gains `in_other_list` plus the same advisory lock, which it takes before `alert_feed_verification FOR UPDATE`.
  - The summary reader gains a second gate.
  - The Operator-only verification route is untouched (D15).
- **Scheduled read:** the Stack posts read runs first in the Operator scope. In its own try/catch, `tenant.eachCandidate` then runs `HiringPostsReader.runRead()` for each Candidate whose state is `active`. Each Candidate runs in their own scope with their own try/catch and their own record gate (`skipped_unverified` otherwise). Retention is 90 days and 2,000 posts.
- **Daily summary:** the "Hiring posts" part and the plain-text count follow the summary Candidate's own record only. Stack posts output is byte-identical for a given shared-record state.
- **Fast checks on HEAD:** `turbo typecheck lint test` exit 0. Contracts: 828 passed. Api: 6,710 passed in 204 files.
- **Owner split of the 202 @phase3 scenarios (Gherkin r5):** 105 BE, 49 Both, 42 FE, 6 suite-level or FE.
- **Blockers:** none. There are two notes for other roles (see "Blockers and notes").

## Inputs and identity

- Contract and design: `api-contract.r1.md` (sha256 `e7538a168c48…`), `architecture.r2.md` (`4dee8dc2b2e5…`), `threat-model.r1.md` (`5b0dd3039673…`), `prd.r2.md`, `owner-decisions.md` D1 to D16, `copy-deck.r2.md` (email strings), `backend-spec.r1.md`.
- **Gherkin r5, not r4.** QA revised the files to r5 during this session (README r5, 17:29 local; QA-P3-T-01 and T-02). Phase 3 behaviour is unchanged except two points:
  - HAF:942: a stored non-feed URL is now impossible, because the table check refuses it.
  - OUT:75 is new.

  I built against r4, then re-labelled the tests to r5 line numbers with a committed script and adapted HAF:942 and OUT:75. SHA-256 prefixes at the final run: check-this-job `c21f200b26dd`, daily-summary-hiring `2de6201e7bb6`, hiring-alert-feeds `ae0e5655ce3e`, hiring-posts `bc25f8b20b9c`, hiring-search-links `110e524dfde5`, hiring-view `954dc0f322e6`, outbound-and-separation `1fc87c341563`.
- Migration number: **0021** (next free after `0020-role-relevance` on this branch). Contract version: **v1.20.0**.

## Implementation and tests (files)

| File | Change |
|---|---|
| `packages/contracts/src/stack-posts.ts` | v1.20.0 paths, limit, `in_other_list`, the two response schemas |
| `packages/contracts/src/hiring-posts.spec.ts` | Paths, limit, problem order, strict response shapes (no `canRecordVerification`) |
| `apps/api/src/db/migrations/0021-hiring-posts.ts` | Four tables, indexes, composite FK, checks, forced RLS and policies, marker. Pure SQL. `HIRING_TABLES` export |
| `migrations/index.ts`, `schema-markers.ts`, `index.spec.ts`, `qa-migration-numbers.spec.ts`, `db/schema.ts` | Register 0021 and add the table types |
| `stack-posts/hiring-posts.repository.ts` | The only writer of the four tables. Own-record read with an explicit `candidate_id` filter. Scope-only upsert. Locked insert. Posts, retention, runs and page |
| `stack-posts/hiring-posts.service.ts` | Check order, fetch through `ALERT_FEED_HTTP` (`retries: false`), the field-by-field `verification` mapper. The log never holds the basis; it records "saved for Candidate {id}" |
| `stack-posts/hiring-posts.controller.ts` | The five routes. JSON-only writes (P3-12c). Plain 400 for an unknown key or a non-UUID id |
| `stack-posts/hiring-posts-reader.ts` | Per-Candidate run: pause, own record, per-feed try/catch, retention. No instance state |
| `stack-posts/stack-posts.repository.ts` | `FEED_REGISTRATION_LOCK_CLASS = 72_007_001`, `takeFeedRegistrationLock` (first statement after the timeouts), `feedUrlInHiringList`, locked `in_other_list` re-check |
| `stack-posts/stack-posts.service.ts` | `in_other_list` pre-check after `duplicate` |
| `stack-posts/stack-posts-summary.ts` | `hiringVerified` from the summary Candidate's own row. One window and one exclusive lock. `windowRead` for each list |
| `notification/email-content.ts` | Hiring posts part after the Stack posts parts (design B5). `C-HP-EMAIL-*` copy from copy-deck r2. Summary-line count |
| `worker/stack-posts-jobs.ts` | `runScheduled` (Stack read, then Hiring reads; neither stops the other) and `runHiringReads` (active only, own try/catch) |
| `stack-posts/stack-posts.module.ts` | Wiring for the api and worker modules |
| Tests (new) | `test/hiring-posts.int-spec.ts` (routes), `hiring-posts-reader.int-spec.ts` (scheduled read, reading rules, retention), `hiring-posts-security.int-spec.ts` (RLS, migration, locks, races), `hiring-posts-summary.int-spec.ts` (gates, window, sent email, exactly-one race), `src/notification/email-hiring-posts.spec.ts`, `test/support/hiring-fixtures.ts` |
| Tests (extended) | `cross-candidate.cases.ts` and `.int-spec.ts` (5 registry entries), `stack-posts-lint-guard.spec.ts` (probes for the 4 hiring files), `stack-posts-separation.spec.ts` (wider pattern, import, `alert_feed_verification` and `isOperator` bans, single writer), `row-level-security.int-spec.ts` (catalog includes `HIRING_TABLES`), `boot-marker`, `database`, `slice1-upgrade` (0021 in the expected lists), `role-relevance-migration` (scoped to migrations through 0020, the same pattern as the 0013 test) |

Real boundaries in the integration tests:

- Postgres (Testcontainers cluster): the runtime role with forced RLS, and a superuser only for fixtures and catalog reads.
- The real Nest api over Fastify and supertest, with Google sign-in sessions and CSRF.
- The real worker module (`WorkerModule.forRoot`).
- The production `createAlertFeedHttp`, through its loopback `testOrigin` seam, against `FakeFeedServer`.
- The production sender against `FakeSmtp`.

Mocks and overrides:

- `CLOCK`.
- The HTTP client wrapper in the reader spec, which delegates to the real client.
- Two `runRead` overrides that inject internal errors (P3-14b and HAF:788).
- A swapped `candidateIds` order (P3-14c).

No live network: `OutboundRecorder` asserts nothing leaves 127.0.0.1.

## Threat model r1 Phase 3 required checks → tests

| Check | Tests (all passing on HEAD) |
|---|---|
| 1. Forced RLS and the copied `stack_post` policy on all 4 tables (P3-3a/c, P3-16b) | `hiring-posts-security.int-spec.ts` "check 1": `pg_class` and `pg_policy` show forced RLS and a policy text equal to `stack_post_candidate`. Unscoped runtime reads 0 rows. Scoped reads own rows only. An insert without the setting, or naming another Candidate, is refused. A cross-scope update touches 0 rows. Composite FK and URL checks. `row-level-security.int-spec.ts` catalog |
| 2. Registry entries for all 5 routes, including the PUT "writes only the caller's row" case (P3-3b, P3-13e) | `cross-candidate.cases.ts` (5 entries) and `cross-candidate.int-spec.ts` (route-table coverage test plus 5 cases) |
| 3. A's record never enables B's registration, reads or summary, and the reverse (P3-5b, P3-14a, P3-15b) | `hiring-posts.int-spec.ts` HAF:635 and HAF:653. `hiring-posts-reader.int-spec.ts` HAF:761 and the "P3-5b the reverse" case. `hiring-posts-summary.int-spec.ts` DSH:250, DSH:259, DSH:280. `cross-candidate` POST case |
| 4. The shared EPIC-0005 row neither enables nor blocks Hiring (P3-5c, P3-15a). The EPIC-0005 write still answers 404 to others (P3-17a) | HAF:678, HAF:686, HAF:697, HAF:706, HAF:715, HAF:751. Summary matrix of shared × own (4 cases). The existing EPIC-0005 tests pass unchanged |
| 5. PUT session, CSRF and strict-body refusals with no write (P3-12a/c/e). Scope-only upsert, where a body `candidateId` gives 400 (P3-13a/b) | `hiring-posts.int-spec.ts` "HAF:550, HV:135, HV:150, P3-12a/c" block (401, 403, wrong token, text/plain, form encoding). HAF:447, HAF:472, HAF:482 including `candidateId`. HAF:495, HAF:510, HAF:400, HAF:570, HAF:661 |
| 6. The basis is never logged or echoed, and only its author sees it (P3-6c/d/f) | HAF:615 (captured logger and error body; marker absent; save line present). HAF:624. Sent email test (`SUMMARY-BASIS-MARKER` absent). Separation spec (no `alert_feed_verification` or `isOperator` in hiring files) |
| 7. Per-Candidate loop: active only, own-row gate, failure isolation, no carried state (P3-14a/b/c) | `hiring-posts-reader.int-spec.ts` HAF:761 and HAF:802 (revoked, so no run row), HAF:779 (internal error in one Candidate), HAF:788 (both directions), P3-14c (reversed iteration gives equal results), P3-14d (no instance fields) |
| 8. Advisory lock is transaction-scoped, first, keyed by scope id; the cross-list race passes (P3-4b/c/d) | `hiring-posts-security.int-spec.ts` check 8: 50-round race, a barrier race (both requests held at the lock, then one wins), the 10th-slot race, double submit, different Candidates do not wait (HAF:738), 503 with `Retry-After: 5` (HAF:191), no advisory lock left after commit (`pg_locks`), and a class constant distinct from the other keys. Code: the lock is the statement after `applyTransactionTimeouts` in both `insertFeedWithPosts` |
| 9. No backfill from `alert_feed_verification` (P3-16c) | `hiring-posts-security.int-spec.ts` HAF:722: migrate to 0020, insert a shared row, migrate 0021, and `hiring_feed_verification` is empty. `down` leaves the EPIC-0005 tables. Cascade test (P3-16d) |
| P3-1 SSRF | Client unchanged. Lint probes for the 4 files. HAF:811 (9 URLs including `google.com/search`, no request). HAF:942 and OUT:75 (table check). A defence-in-depth test with the check dropped shows the client refuses the URL before I/O and leaves the state unchanged. HAF:933 (redirect not followed). OUT:54 (20 redirect entries give 1 request) |
| P3-2 Content | HP:41 (11 targets, including `javascript:` and `linkedin.com.evil.example`), HP:59, HP:66 (a script title stored as text, caps), DSH:214 (escaped and capped in email) |
| P3-7 URL secrecy | The full URL appears only in the 201. Mask in GET, PUT, posts and summary. Every spec's `afterEach` asserts the URL digits appear in no log line. `no-store` on all 5 routes |
| P3-8, P3-9, P3-10 | HAF:1006 and HAF:925. HP:170, HP:177, HP:184, HP:191, HP:198, HP:205, HP:212, plus run-row pruning. Separation spec and OUT:115 |

## Gherkin r5 @phase3 responsibility map (regenerated)

Generator: `.runs/epic-0007-p3/reports/tools/be-map.mjs` (finds each `@phase3` scenario by `FILE:line` and searches the backend test files for that id).

- An "FE" row has no backend test and asserts only UI.
- "Both" means a backend test exists and the scenario also has UI assertions.
- Every BE and Both row has at least one passing backend test that names the id.

The full table, all 202 rows, is in `.runs/epic-0007-p3/reports/tools/be-map.md` and is reproduced in the Appendix. Summary:

| File (@phase3 count) | BE | Both | FE | Suite/FE |
|---|---|---|---|---|
| hiring-alert-feeds (97) | 55 | 33 | 9 | 0 |
| hiring-posts (48) | 25 | 5 | 18 | 0 |
| daily-summary-hiring (20) | 10 | 10 | 0 | 0 |
| outbound-and-separation (17) | 12 | 1 | 1 | 3 |
| check-this-job (8) | 0 | 0 | 7 | 1 |
| hiring-search-links (2) | 1 | 0 | 1 | 0 |
| hiring-view (10) | 2 | 0 | 6 | 2 |
| **Total (202)** | 105 | 49 | 42 | 6 |

The 6 Suite/FE rows:

- OUT:29: the FE rows are FE work. The BE rows are covered by the OutboundRecorder assertions in every backend spec.
- OUT:174 and OUT:197: suite-level properties, shown by fast-check run 3.
- CTJ:352, HV:201, HV:231: FE.

The QA author's tests (`.runs/epic-0007-p3/reports/qa-tests.md`) are independent of these.

## Verification evidence

Environment: macOS arm64, Node per repo, pnpm, turbo, Docker Testcontainers Postgres. Shared host. Directory: the worktree root. Log directory: `job-assistant/.runs/epic-0007-p3/reports/logs/`.

| Run | Command | Candidate | Start → end (UTC) | Exit | Result | Log |
|---|---|---|---|---|---|---|
| 1 | `pnpm turbo run typecheck lint test --filter=@eve/contracts --filter=@eve/api --concurrency=1` | `e8b7e04` | 16:23:24 → 16:26:24 | 1 (turbo; my wrapper printed 0 for `echo`) | Contracts 828 passed. Api 1 failed, 6,706 passed: `role-relevance-migration.int-spec.ts` "down … maps new families back". Its single `migrateDown()` now undid 0021 instead of 0020. Not a timeout and not flaky. Fixed in `59dee7e` by scoping the file to migrations through 0020, with assertions unchanged | `be-fast-checks-1.log` |
| 2 | same | `59dee7e` | 16:27:30 → 16:30:58 | 0 | 7/7 tasks. Contracts 828 passed. Api 6,707 passed in 204 files | `be-fast-checks-2.log` |
| 3 | same | **`b7531d8`** (HEAD, clean) | 16:37:45 → 16:40:48 | 0 (`TURBO_EXIT=0` in the log) | 7/7 tasks. Contracts 16 files, 828 passed. Api 204 files, 6,710 passed, 0 failed, 0 skipped | `be-fast-checks-3.log` |

There were no timeouts on the shared host, so no isolated reruns were needed. Commits after run 2 changed test labels and added one test (HV:135/150). Run 3 covers them. Hashes of the input contracts are above. The tree was clean at run 3 (`git status` showed 0 entries).

## Known risks and trade-offs

- **The Hiring read loops over Candidates sequentially.** At the architecture's worst case, about 85 Candidates with 10 failing feeds each, the loop fits a 6-hour gap. There is no run-time alert in the job. Per P3-11, the alert belongs in DevOps config.
- **EPIC-0005 routes still accept form-encoded bodies.** The Fastify adapter parses `application/x-www-form-urlencoded`. I made only the Hiring writes JSON-only (P3-12c). I did not change the EPIC-0005 routes, so that their behaviour stays as is (P3-17 / AC 10.4). The risk is low: CSRF is a header and SameSite is Lax.
- **The registration lock key uses `hashtext`.** A collision between two Candidates delays one registration up to the 3 s bound and can give a 503. It never changes a result.
- **The summary window lock is installation-wide (EPIC-0005).** The Hiring writers now also take it shared.
- **No route clears a recorded verification (SEC-E7-06, accepted).** The basis stays stored until the Candidate is deleted.

## Blockers and notes

- No `BLOCKER`.
- **Note for QA and the controller: Gherkin r5 landed during this build.** The tests are labelled with r5 ids. Two scripts are committed outside the repo:
  - `.runs/epic-0007-p3/reports/tools/relabel-r4-r5.mjs`
  - `.runs/epic-0007-p3/reports/tools/expand-shorthand.mjs`

  They are kept as evidence of the mechanical relabel.
- **Note for Frontend and Copywriter:** the privacy retention copy C-DATA-1 is web-only. No api string serves it, so there is no backend change.
- **Note for Security:** Hiring writes reject non-JSON media types with a plain `400 bad_request` (no `fieldErrors`). The contract did not specify a media-type refusal code. This adds no new error code.

## Development setup

No new env var, dependency, queue or cron. `pnpm install`, then `pnpm --filter @eve/contracts build` (the api resolves `@eve/contracts` from `dist`), then `pnpm turbo run typecheck lint test --filter=@eve/contracts --filter=@eve/api --concurrency=1`. Docker is required for the integration project.

## Cost reporting

Mode `reporting_only`. Whole-feature estimate: **Estimate unavailable** (no pricing or token telemetry in this environment; the upstream shared estimate is also unavailable). Actual cost: **Actual cost unavailable** for this implementation session.

## Appendix: responsibility map (Gherkin r5, generated)

| ID | Tags | Scenario | Owner | Backend test files |
|---|---|---|---|---|
| HAF:52 | @happy @phase3 @ac-6.1 @ac-6.4 | A Candidate registers a Hiring Alert feed with a label | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:62 | @happy @phase3 @ac-6.1 | A Hiring Alert feed is listed only in the Hiring view | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:71 | @happy @phase3 @ac-6.1 | A Stack posts Alert feed is not listed under Hiring Alert feeds | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:79 | @happy @phase3 @ac-6.4 | A Hiring Alert feed with no label is shown as a feed with the last 6 digits of its URL | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:87 | @happy @phase3 @ac-6.4 | Items from the registration fetch are stored as Hiring posts without a second request | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:99 | @sad @phase3 @ac-6.1 | A URL registered as a Stack posts Alert feed is refused as a Hiring Alert feed with a message naming that list | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:110 | @sad @phase3 @ac-6.1 | A URL registered as a Hiring Alert feed is refused as a Stack posts Alert feed with a message naming that list | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:121 | @sad @phase3 @ac-6.1 | The Stack posts form shows the in_other_list error where it shows the duplicate error and keeps the input | FE | — |
| HAF:133 | @sad @phase3 @ac-6.1 @ac-6.4 | The Stack posts cross-list check compares the trimmed URL | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:142 | @happy @phase3 @ac-6.1 @ac-10.4 | A Stack posts Alert feed registration that is in no other list behaves exactly as in EPIC-0005 | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:152 | @sad @phase3 @ac-6.1 @ac-6.4 | The cross-list check compares the trimmed URL | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:160 | @happy @phase3 @ac-6.1 | After removing a Stack posts Alert feed its URL can be registered as a Hiring Alert feed | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:169 | @permission @phase3 @ac-6.1 @ac-6.5 | Another Candidate's Stack posts Alert feed URL does not block registration and is not revealed | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:180 | @concurrent @phase3 @ac-6.1 | Registering one URL in both lists at the same moment stores it in at most one list | Both | `apps/api/test/hiring-posts-security.int-spec.ts` |
| HAF:191 | @concurrent @phase3 @ac-6.1 | The cross-list race stays closed over many repeats, with no deadlock and no partial row | BE | `apps/api/test/hiring-posts-security.int-spec.ts` |
| HAF:203 | @validation @phase3 @ac-6.1 @ac-6.2 @ac-6.3 | When several refusals apply to a Hiring Alert feed registration, the first in check order wins | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:221 | @validation @phase3 @ac-6.3 | A Hiring Alert feed registration with both a field error and no own record is refused for the field error first | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:229 | @permission @phase3 @ac-6.3 | Session and CSRF refusals come before the own-record refusal | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:241 | @validation @phase3 @ac-6.1 @ac-6.2 @ac-6.3 | When several refusals apply to a Stack posts Alert feed registration, the first in check order wins | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:259 | @boundary @phase3 @ac-6.2 | The 10th Hiring Alert feed is accepted | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:266 | @boundary @phase3 @ac-6.2 | An 11th Hiring Alert feed is refused with a message naming the limit of 10 | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:275 | @boundary @phase3 @ac-6.2 | 10 Stack posts Alert feeds do not block Hiring Alert feeds | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:284 | @boundary @phase3 @ac-6.2 | 10 Hiring Alert feeds do not block Stack posts Alert feeds | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:292 | @boundary @phase3 @ac-6.2 @ac-6.4 | After removing one of 10 Hiring Alert feeds a new one can be registered | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:299 | @permission @phase3 @ac-6.2 @ac-6.5 | The cap counts only the session Candidate's Hiring Alert feeds | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:307 | @concurrent @phase3 @ac-6.2 | Two registrations competing for the 10th slot leave at most 10 Hiring Alert feeds | BE | `apps/api/test/hiring-posts-security.int-spec.ts` |
| HAF:319 | @sad @phase3 @ac-6.3 @ac-6.6 | A Candidate with no permitted-use record of her own sees the not-recorded panel, whatever the shared record says | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:338 | @sad @phase3 @ac-6.3 | The Hiring Alert feeds section names no other person and no shared record | FE | — |
| HAF:346 | @happy @phase3 @ac-6.6 | With her own record the section shows its date and an Update button, and the form | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:357 | @permission @phase3 @ac-6.3 @ac-6.6 | The Hiring Alert feeds response has no role field, and the Operator and an invited Candidate see the same panel | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:367 | @happy @phase3 @ac-6.6 | "Record permitted use" opens the permitted-use dialog empty | FE | — |
| HAF:379 | @happy @phase3 @ac-6.6 | Any Candidate records her own permitted use and the registration form appears | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:391 | @happy @phase3 @ac-6.6 | "Update" opens the dialog pre-filled with her own record | FE | — |
| HAF:400 | @happy @phase3 @ac-6.6 | A save from "Update" replaces her earlier record | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:411 | @happy @phase3 @ac-6.6 | Updating the record keeps her Hiring Alert feeds | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:418 | @happy @phase3 @ac-6.6 | Cancel discards edits in the permitted-use dialog | FE | — |
| HAF:427 | @validation @phase3 @ac-6.6 | A refused permitted-use field shows its error in the dialog, keeps the input and saves nothing | FE | — |
| HAF:447 | @validation @phase3 @ac-6.6 | The permitted-use save refuses each invalid field with its problem code and saves nothing | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:472 | @validation @phase3 @ac-6.6 | Every field error of a permitted-use save is returned and shown at once | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:482 | @validation @phase3 @ac-6.6 | A malformed permitted-use body is refused as a plain bad request | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:495 | @boundary @phase3 @ac-6.6 | The permitted-use date may be today in WAT but not tomorrow in WAT | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:510 | @boundary @phase3 @ac-6.6 | Basis length is measured in code points after trimming | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:525 | @sad @phase3 @ac-6.6 | A network failure while saving shows the retry error and keeps the input | FE | — |
| HAF:535 | @sad @phase3 @ac-6.6 | A failed save shows the right message and keeps the input | FE | — |
| HAF:550 | @permission @phase3 @ac-6.6 | A permitted-use save without a session or a valid CSRF token is refused and records nothing | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:563 | @permission @phase3 @ac-6.6 | The permitted-use save has no role check | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:570 | @duplicate @phase3 @ac-6.6 | Saving the same permitted use twice leaves one record with a newer update time | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:577 | @concurrent @phase3 @ac-6.6 | When two saves of her record race, the last successful save wins with no conflict prompt | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:585 | @boundary @phase3 @ac-6.6 | A recorded permitted use cannot be deleted | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:593 | @happy @phase3 @ac-6.6 @ac-10.2 | The permitted-use save works during both pauses | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:606 | @happy @phase3 @ac-6.6 @ac-10.2 @ac-10.3 | Recording or updating permitted use makes no outbound request, calls no AI and spends nothing | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:615 | @permission @phase3 @ac-6.6 | The basis is never logged | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:624 | @permission @phase3 @ac-6.5 @ac-6.6 | The basis is returned only to its author | BE | `apps/api/test/hiring-posts-summary.int-spec.ts`, `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:635 | @sad @phase3 @ac-6.3 | Registering a Hiring Alert feed without her own record is refused and nothing is fetched | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:643 | @sad @phase3 @ac-6.3 | A registration refused for no own record shows the not-recorded panel when the page was stale | FE | — |
| HAF:653 | @permission @phase3 @ac-6.3 @ac-6.5 | One Candidate's own record never enables another Candidate's registration | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:661 | @permission @phase3 @ac-6.5 @ac-6.6 | Saving one Candidate's record never changes another Candidate's record | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:670 | @permission @phase3 @ac-6.5 | Permitted-use records are protected by forced row-level security | BE | `apps/api/test/hiring-posts-security.int-spec.ts` |
| HAF:678 | @happy @phase3 @ac-6.3 | The shared EPIC-0005 record neither enables Hiring Alert feeds for the Operator nor for anyone else | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:686 | @happy @phase3 @ac-6.3 | The missing shared EPIC-0005 record does not block a Candidate's own Hiring Alert feeds | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:697 | @happy @phase3 @ac-6.3 @ac-6.6 | Recording her own permitted use never changes the shared EPIC-0005 record | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:706 | @permission @phase3 @ac-6.3 | The shared EPIC-0005 verification write stays Operator-only | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:715 | @happy @phase3 @ac-6.3 | The Operator's EPIC-0005 verification write is unchanged and leaves every Hiring record alone | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:722 | @happy @phase3 @ac-6.3 | The Operator's existing EPIC-0005 record is not copied into a Hiring record when Phase 3 ships | Both | `apps/api/test/hiring-posts-security.int-spec.ts` |
| HAF:730 | @concurrent @phase3 @ac-6.3 | A registration racing her first permitted-use save never stores a feed without her record | BE | `apps/api/test/hiring-posts-security.int-spec.ts` |
| HAF:738 | @concurrent @phase3 @ac-6.1 @ac-6.5 | Registrations of different Candidates do not change each other's result | BE | `apps/api/test/hiring-posts-security.int-spec.ts` |
| HAF:751 | @sad @phase3 @ac-6.3 | A scheduled run reads no Hiring Alert feed when no Candidate has her own record | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HAF:761 | @happy @phase3 @ac-6.3 @ac-6.5 | A scheduled run reads only the Hiring Alert feeds of Candidates with their own record | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HAF:770 | @happy @phase3 @ac-6.3 | A Candidate's Hiring Alert feeds are read from the first scheduled run after she records her check | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HAF:779 | @sad @phase3 @ac-6.3 @ac-6.4 | A failure in one Candidate's Hiring read does not stop another Candidate's read | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HAF:788 | @sad @phase3 @ac-6.4 | A failure in the Stack posts read does not stop Hiring reads, and a Hiring read failure does not stop the Stack posts read | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HAF:802 | @permission @phase3 @ac-6.3 | A Candidate whose account is not active is not read, even with her own record | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HAF:811 | @validation @phase3 @ac-6.4 | A URL that does not match the Alert feed pattern exactly is refused before any request | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:831 | @validation @phase3 @ac-6.4 | The label follows the EPIC-0005 rules | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:847 | @duplicate @phase3 @ac-6.4 | A URL already registered as a Hiring Alert feed is refused as a duplicate | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:855 | @duplicate @phase3 @ac-6.4 | Double-submitting a Hiring Alert feed registration stores one feed | BE | `apps/api/test/hiring-posts-security.int-spec.ts` |
| HAF:863 | @sad @phase3 @ac-6.4 | A failing registration fetch stores nothing and gives the EPIC-0005 reason | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:881 | @happy @phase3 @ac-6.4 | Hiring Alert feeds are read at 02:00, 08:00, 14:00 and 20:00 WAT, one GET per feed per run | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HAF:888 | @happy @phase3 @ac-6.4 | Stack posts Alert feeds and Hiring Alert feeds are read on the same schedule without double reads | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HAF:897 | @sad @phase3 @ac-6.4 | A failed read marks the Hiring Alert feed failing with reason and time, and the others continue | Both | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HAF:907 | @sad @phase3 @ac-6.4 | A failed Hiring Alert feed read is retried with the board readers' bounded backoff | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HAF:916 | @happy @phase3 @ac-6.4 | Removing a Hiring Alert feed stops reading it and keeps its Hiring posts | Both | `apps/api/test/hiring-posts-reader.int-spec.ts`, `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:925 | @duplicate @phase3 @ac-6.4 | Removing a Hiring Alert feed that was already removed changes nothing | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:933 | @sad @phase3 @ac-6.4 @ac-10.3 | A redirect during a scheduled read of a Hiring Alert feed is not followed | Both | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HAF:942 | @sad @phase3 @ac-6.4 @ac-10.3 | A Hiring Alert feed URL outside the Google Alerts feed path cannot be stored, so Eve never requests a Google search page | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HAF:952 | @happy @phase3 @ac-6.4 | A scheduled run during the global pause reads no Hiring Alert feed | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HAF:961 | @happy @phase3 @ac-6.4 | Hiring Alert feed registration follows the EPIC-0005 global pause rule | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:970 | @happy @phase3 @ac-6.4 @ac-10.2 | A cost-ceiling pause does not stop Hiring Alert feed reads | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HAF:979 | @happy @phase3 @ac-6.4 | After registration no response, page or log shows the full Hiring Alert feed URL again | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:987 | @happy @phase3 @ac-6.4 | The full Hiring Alert feed URL appears only in the response that registers it | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:998 | @permission @phase3 @ac-6.5 | A Candidate never sees another Candidate's Hiring Alert feeds | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:1006 | @permission @phase3 @ac-6.5 | A Candidate cannot remove another Candidate's Hiring Alert feed by its id | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:1015 | @permission @phase3 @ac-6.5 | Hiring Alert feed rows are protected by forced row-level security | BE | `apps/api/test/hiring-posts-security.int-spec.ts` |
| HAF:1023 | @permission @phase3 @ac-6.5 | One Candidate's failing Hiring Alert feed is never shown to another | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:1030 | @permission @phase3 @ac-6.5 | The same feed URL registered by two Candidates is stored and read for each separately | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HAF:1038 | @permission @phase3 @ac-6.5 | Hiring Alert feed data without a session is refused | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HAF:1046 | @happy @phase3 @ac-10.2 | Registration and scheduled reads make no AI call and record no spend | BE | `apps/api/test/hiring-posts-reader.int-spec.ts`, `apps/api/test/hiring-posts.int-spec.ts` |
| HP:33 | @happy @phase3 @ac-7.1 @ac-10.3 | The target of a Google redirect link is read from its url parameter without requesting it | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:41 | @happy @phase3 @ac-7.1 | Only https LinkedIn posts and articles are kept | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:59 | @happy @phase3 @ac-7.1 | The canonical URL is www.linkedin.com plus the path, without trailing slash, query or fragment | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:66 | @happy @phase3 @ac-7.1 | Title and snippet are stored as plain text with the EPIC-0005 caps | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:75 | @happy @phase3 @ac-7.1 | Untrusted title and snippet text is rendered as text, never as HTML | FE | — |
| HP:82 | @happy @phase3 @ac-7.1 | Instructions inside a snippet are never acted on | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:88 | @happy @phase3 @ac-7.1 | The published date falls back to updated, then to first-seen | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:99 | @duplicate @phase3 @ac-7.1 | The same post seen again in a later read stores nothing new | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:107 | @duplicate @phase3 @ac-7.1 | The same post in two of the Candidate's Hiring Alert feeds keeps the first source feed | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:115 | @duplicate @phase3 @ac-7.1 | The same LinkedIn URL may exist as a Stack post and as a Hiring post | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:123 | @duplicate @phase3 @ac-7.1 | Two entries in one response that share a canonical URL store one Hiring post | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:130 | @permission @phase3 @ac-7.1 @ac-6.5 | De-duplication is per Candidate | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:140 | @happy @phase3 @ac-7.2 | Matched technologies are computed as for Stack posts and fixed at first store | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:147 | @happy @phase3 @ac-7.2 @ac-3.8 | Later Job criteria edits do not re-match stored Hiring posts | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:154 | @happy @phase3 @ac-7.2 | Matched technologies never order, score or filter the list | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HP:162 | @empty-state @phase3 @ac-7.2 | A Hiring post with no matched technology is kept and says so | FE | — |
| HP:170 | @boundary @phase3 @ac-7.3 | After each read run Hiring posts first seen more than 90 days ago are deleted | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:177 | @boundary @phase3 @ac-7.3 | After age deletion only the newest 2,000 Hiring posts are kept | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:184 | @boundary @phase3 @ac-7.3 | Age deletion runs before the count cap | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:191 | @happy @phase3 @ac-7.3 | Hiring post retention never deletes Stack posts | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:198 | @happy @phase3 @ac-7.3 | Stack post retention never deletes Hiring posts | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:205 | @permission @phase3 @ac-7.3 @ac-6.5 | Retention counts each Candidate's Hiring posts separately | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:212 | @happy @phase3 @ac-7.3 | Retention also runs after a run in which every Hiring Alert feed failed | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HP:221 | @happy @phase3 @ac-7.4 | Hiring posts are listed newest first by published date | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HP:227 | @happy @phase3 @ac-7.4 | Ties on published date are broken by first-seen time, newest first | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HP:234 | @happy @phase3 @ac-7.4 | A row shows title link, WAT date, matched technologies, snippet, source label and the not-checked label | FE | — |
| HP:245 | @happy @phase3 @ac-7.4 | The not-checked label does not reuse EPIC-0006's posting status wording | FE | — |
| HP:253 | @happy @phase3 @ac-7.4 | The title link opens the canonical URL in a new tab without opener or referrer | FE | — |
| HP:259 | @boundary @phase3 @ac-7.4 | A long snippet is clamped to 2 lines at each width | FE | — |
| HP:271 | @happy @phase3 @ac-7.4 | A row from a removed Hiring Alert feed shows the removed-feed source label | FE | — |
| HP:277 | @boundary @phase3 @ac-7.4 | The list shows 50 Hiring posts per page with next and previous controls | FE | — |
| HP:289 | @boundary @phase3 @ac-7.4 | Exactly 50 Hiring posts fit on one page with no next control | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HP:296 | @boundary @phase3 @ac-7.4 | totalPages is the total count divided by 50, rounded up | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HP:309 | @permission @phase3 @ac-7.4 @ac-6.5 | totalCount counts only the session Candidate's Hiring posts | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HP:315 | @validation @phase3 @ac-7.4 | An invalid or out-of-range page request is handled safely | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HP:328 | @concurrent @phase3 @ac-7.4 | New Hiring posts stored while the Candidate is on page 2 appear only after reload | FE | — |
| HP:334 | @permission @phase3 @ac-7.4 @ac-6.5 | A Candidate's list shows only her own Hiring posts | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HP:341 | @permission @phase3 @ac-6.5 | Hiring post rows are protected by forced row-level security | BE | `apps/api/test/hiring-posts-security.int-spec.ts` |
| HP:348 | @happy @phase3 @ac-7.4 | Hiring posts never appear in the Stack posts list, and Stack posts never appear in the Hiring posts list | Both | `apps/api/test/hiring-posts.int-spec.ts` |
| HP:357 | @empty-state @phase3 @ac-7.5 @ac-6.3 | A Candidate with no permitted-use record of her own sees the not-recorded empty state | FE | — |
| HP:373 | @empty-state @phase3 @ac-7.5 @ac-6.6 | "Go to Hiring Alert feeds" moves focus to the section that holds "Record permitted use" | FE | — |
| HP:381 | @empty-state @phase3 @ac-7.5 @ac-6.6 | After her first permitted-use save the empty state moves from not recorded to no feeds | FE | — |
| HP:388 | @empty-state @phase3 @ac-7.5 @ac-6.5 | Another Candidate's record does not change which empty state a Candidate sees | FE | — |
| HP:395 | @empty-state @phase3 @ac-7.5 | With her own record but no Hiring Alert feeds the section points to the query strings | FE | — |
| HP:403 | @empty-state @phase3 @ac-7.5 | Feeds registered but no Hiring posts yet | FE | — |
| HP:410 | @empty-state @phase3 @ac-7.5 | Hiring posts from removed feeds are still listed when no feed is registered | FE | — |
| HP:417 | @empty-state @phase3 @ac-7.5 | Exactly one empty state is shown at a time | FE | — |
| HP:424 | @empty-state @phase3 @ac-7.5 @ac-3.7 | The recorded-no-feeds empty state still points to the links section when that section is empty | FE | — |
| DSH:142 | @happy @phase3 @ac-9.1 | With her own record the section gains a "Hiring posts" part after the hiring links part | Both | `apps/api/src/notification/email-hiring-posts.spec.ts`, `apps/api/test/hiring-posts-summary.int-spec.ts` |
| DSH:150 | @happy @phase3 @ac-9.1 | A new Hiring post shows title link, date, matched technologies and the not-checked label, with no snippet | Both | `apps/api/src/notification/email-hiring-posts.spec.ts` |
| DSH:159 | @boundary @phase3 @ac-9.1 | Up to 10 new Hiring posts are listed, newest first, with a remaining-count line beyond 10 | BE | `apps/api/src/notification/email-hiring-posts.spec.ts`, `apps/api/test/hiring-posts-summary.int-spec.ts` |
| DSH:174 | @empty-state @phase3 @ac-9.1 | With no new Hiring posts the part says so | Both | `apps/api/src/notification/email-hiring-posts.spec.ts` |
| DSH:181 | @happy @phase3 @ac-9.1 | "New" uses the EPIC-0005 boundary | BE | `apps/api/test/hiring-posts-summary.int-spec.ts` |
| DSH:189 | @happy @phase3 @ac-9.1 | A Hiring post listed in a sent summary is not listed again in the next one | BE | `apps/api/test/hiring-posts-summary.int-spec.ts` |
| DSH:196 | @happy @phase3 @ac-9.1 | Every Hiring Alert feed whose last read failed is listed with label and reason | BE | `apps/api/src/notification/email-hiring-posts.spec.ts` |
| DSH:205 | @happy @phase3 @ac-9.1 | Failing Stack posts feeds and failing Hiring Alert feeds are listed in their own parts | BE | `apps/api/src/notification/email-hiring-posts.spec.ts` |
| DSH:214 | @validation @phase3 @ac-9.1 | Hiring post titles in email are escaped and capped as untrusted text | Both | `apps/api/src/notification/email-hiring-posts.spec.ts` |
| DSH:222 | @sad @phase3 @ac-9.1 | Without her own record the "Hiring posts" part is left out, whatever the shared record says | Both | `apps/api/src/notification/email-hiring-posts.spec.ts`, `apps/api/test/hiring-posts-summary.int-spec.ts` |
| DSH:239 | @happy @phase3 @ac-9.1 | With her own record and no shared record the "Hiring posts" part is shown and the Stack posts parts are left out | Both | `apps/api/src/notification/email-hiring-posts.spec.ts`, `apps/api/test/hiring-posts-summary.int-spec.ts` |
| DSH:250 | @permission @phase3 @ac-9.1 @ac-6.5 | Another Candidate's record does not add the "Hiring posts" part to a Candidate's summary | BE | `apps/api/test/hiring-posts-summary.int-spec.ts` |
| DSH:259 | @permission @phase3 @ac-9.1 @ac-6.5 | A Candidate's missing record does not remove the "Hiring posts" part from another Candidate's summary | BE | `apps/api/test/hiring-posts-summary.int-spec.ts` |
| DSH:267 | @happy @phase3 @ac-9.1 @ac-10.4 | For a given shared-record state the Stack posts parts are byte-identical with or without her own record | Both | `apps/api/src/notification/email-hiring-posts.spec.ts` |
| DSH:280 | @permission @phase3 @ac-9.1 @ac-6.5 | Each Candidate's summary lists only her own Hiring posts and failing feeds | BE | `apps/api/test/hiring-posts-summary.int-spec.ts` |
| DSH:290 | @concurrent @phase3 @ac-9.1 | A Hiring post stored while the summary is rendering appears in exactly one summary | BE | `apps/api/test/hiring-posts-summary.int-spec.ts` |
| DSH:298 | @happy @phase3 @ac-9.2 | The plain-text summary line adds the count of new Hiring posts separately | Both | `apps/api/src/notification/email-hiring-posts.spec.ts` |
| DSH:306 | @boundary @phase3 @ac-9.2 | The plain-text Hiring posts count is shown for zero and uses the singular and plural forms | Both | `apps/api/src/notification/email-hiring-posts.spec.ts` |
| DSH:319 | @sad @phase3 @ac-9.2 | Without her own record the plain-text line shows no Hiring posts count, even with the shared record | Both | `apps/api/src/notification/email-hiring-posts.spec.ts`, `apps/api/test/hiring-posts-summary.int-spec.ts` |
| DSH:330 | @happy @phase1 @phase3 @ac-10.4 | The rest of the summary is unchanged apart from the hiring parts | BE | `apps/api/src/notification/email-hiring-posts.spec.ts` |
| OUT:29 | @happy @phase1 @phase2 @phase3 @ac-10.3 | Across every hiring action the only outbound hosts are the allowed ones | Suite/FE | Suite-level. BE rows covered: every BE spec asserts no outbound request off 127.0.0.1 (`OutboundRecorder` in hiring-posts.int-spec afterEach) and fake feed paths only; FE rows (view load, family switch, copy) are FE/QA. |
| OUT:54 | @happy @phase3 @ac-10.3 @ac-7.1 | A feed entry pointing at LinkedIn and a Google redirect is never requested | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| OUT:62 | @sad @phase1 @phase3 @ac-10.3 | A stored or fixture value that points at LinkedIn or Google results is never requested | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| OUT:75 | @sad @phase3 @ac-10.3 | A Google search URL never becomes a Hiring Alert feed, so Eve never requests it | BE | `apps/api/test/hiring-posts-reader.int-spec.ts`, `apps/api/test/hiring-posts.int-spec.ts` |
| OUT:88 | @happy @phase1 @phase3 @ac-10.2 | Phases 1 and 3 make no AI call and record no spend | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| OUT:95 | @happy @phase1 @phase3 @ac-10.2 | Hiring links and Hiring Alert feed reads continue while the cost ceiling has paused paid work | Both | `apps/api/test/hiring-posts-reader.int-spec.ts`, `apps/api/test/hiring-posts.int-spec.ts` |
| OUT:115 | @happy @phase3 @ac-10.1 | Stored Hiring posts never become Job Postings, Job Sources or Applications | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| OUT:122 | @happy @phase3 @ac-10.1 | Hiring posts are never Activation Gate samples | BE | `apps/api/src/stack-posts/stack-posts-separation.spec.ts` |
| OUT:128 | @happy @phase3 @ac-10.1 | Hiring posts do not count toward the daily cap | BE | `apps/api/src/stack-posts/stack-posts-separation.spec.ts` |
| OUT:134 | @happy @phase3 @ac-10.1 | Hiring posts are never ranked | FE | — |
| OUT:141 | @happy @phase3 @ac-10.1 | Discovery, evaluation, ranking and submission code reads neither Hiring posts nor Hiring Alert feeds | BE | `apps/api/src/stack-posts/stack-posts-separation.spec.ts` |
| OUT:147 | @happy @phase3 @ac-10.1 | Hiring Alert feeds do not appear as Job Sources | BE | `apps/api/src/stack-posts/stack-posts-separation.spec.ts` |
| OUT:153 | @happy @phase2 @phase3 @ac-10.1 | The only route from a hiring post to a Job Posting is the Candidate pasting a link | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| OUT:160 | @concurrent @phase3 @ac-10.1 | A Hiring Alert feed read running at the same time as discovery changes no discovery result | BE | `apps/api/src/stack-posts/stack-posts-separation.spec.ts`, `apps/api/test/hiring-posts-reader.int-spec.ts` |
| OUT:166 | @empty-state @phase3 @ac-10.1 | With no Hiring posts, Job Posting behaviour is unchanged | BE | `apps/api/src/stack-posts/stack-posts-separation.spec.ts` |
| OUT:174 | @happy @phase1 @phase2 @phase3 @ac-10.4 | EPIC-0005 Stack posts tests and existing discovery, ranking, submission and notification tests pass unchanged | Suite/FE | Suite-level: the full api suite passes unchanged except the listed migration-number and summary updates (run 3: 6,710 passed). |
| OUT:197 | @happy @phase1 @phase2 @phase3 @ac-10.5 | The EPIC-0007 test suite runs with every live network call blocked | Suite/FE | Suite-level: every api test uses local fakes (FakeFeedServer, FakeGoogle/MSW, FakeSmtp); OutboundRecorder asserts nothing leaves 127.0.0.1. |
| CTJ:342 | @happy @phase3 @ac-8.1 | A Hiring post row's "Check this job" control opens an empty URL field for that row | FE | — |
| CTJ:352 | @happy @phase3 @ac-8.1 @ac-10.3 | Opening the row field never fetches the LinkedIn post | Suite/FE | FE (row field opens with no request). |
| CTJ:360 | @happy @phase3 @ac-8.2 | Submitting from a row follows the same pasted-link flow | FE | — |
| CTJ:369 | @happy @phase3 @ac-8.2 | Submitting a hidden link from a row shows the EPIC-0006 hidden line in that row | FE | — |
| CTJ:377 | @sad @phase3 @ac-8.2 @ac-5.5 | A row field shows the LinkedIn warning for a linkedin.com URL | FE | — |
| CTJ:384 | @validation @phase3 @ac-8.2 @ac-5.3 | A row field shows the existing empty-link error | FE | — |
| CTJ:390 | @happy @phase3 @ac-8.2 | Submitting from a row changes nothing about the Hiring post and stores no link between them | FE | — |
| CTJ:398 | @happy @phase3 @ac-8.1 | Opening one row's field leaves the other rows' fields closed | FE | — |
| HSL:89 | @happy @phase1 @phase3 @ac-3.6 | Once Phase 3 ships the instruction names Hiring Alert feeds | FE | — |
| HSL:524 | @happy @phase1 @phase3 @ac-3.8 | Changing settings never changes registered Hiring Alert feeds or stored Hiring posts | BE | `apps/api/test/hiring-posts-reader.int-spec.ts` |
| HV:104 | @happy @phase1 @phase2 @phase3 @ac-1.2 | With all three phases shipped the Hiring view shows exactly four sections in order | FE | — |
| HV:135 | @permission @phase2 @phase3 @ac-1.3 @ac-6.6 | Every write from the Hiring view without a valid CSRF token is refused and changes nothing | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HV:150 | @permission @phase2 @phase3 @ac-1.3 | A write from the Hiring view without a session is refused before the CSRF check | BE | `apps/api/test/hiring-posts.int-spec.ts` |
| HV:159 | @happy @phase2 @phase3 @ac-1.3 | A successful write in the Hiring view shows a success toast | FE | — |
| HV:172 | @sad @phase2 @phase3 @ac-1.3 | A refused write shows the API error and keeps the input | FE | — |
| HV:185 | @sad @phase2 @phase3 @ac-1.3 | A network failure on a Hiring view write shows a retry error and keeps the input | FE | — |
| HV:194 | @happy @phase1 @phase2 @phase3 @ac-1.3 | Every control in the Hiring view is reachable and operable by keyboard alone | FE | — |
| HV:201 | @happy @phase1 @phase2 @phase3 @ac-1.3 | Every control in the Hiring view has an accessible name | Suite/FE | FE (accessible names). |
| HV:231 | @happy @phase1 @phase3 @ac-1.3 | Every linkedin.com or google.com link in the Hiring view opens in a new tab without opener or referrer | Suite/FE | FE (link attributes). |
| HV:291 | @boundary @phase1 @phase2 @phase3 @ac-1.4 | "Check this job" shows C-HP-CHECK-HELP-SOLO exactly when the C-HP-HINT note is not rendered | FE | — |

