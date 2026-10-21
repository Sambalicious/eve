# EPIC-0002 Architecture: multi-Candidate tenancy and onboarding (r3)

(r3) Revision round 3. Inputs: `prd.r3.md` (D10, D11, R3-1 to R3-5, C13 to C26), `architecture.r2.md`, and the code at `main` `dca919c` (slice 6 merged) plus `slice/07-cost-ceiling` `26c498c` (slice 7, assumed merged as is, D10). Paragraphs changed in r3 carry "(r3)". Paragraphs marked "(r2)" and unmarked paragraphs are carried over from r2. Line numbers below refer to `26c498c` unless a paragraph says otherwise; slice 7 moved several slice 5 lines, and the r2 line numbers in carried-over paragraphs may be a few lines off.

(r2) Revision round 2. Inputs: `prd.r2.md` (D7 to D9, R2-1 to R2-7, C1 to C12), `architecture.r1.md`, ADRs 0009 to 0011, the Designer's two board notes, the Gherkin writer's two questions, and the code at `main` `fbe2b50` plus `slice/06-notifications` `f086dc9` (assumed merged as-is, D7). Paragraphs changed from r1 carry "(r2)". Unmarked paragraphs are carried over from r1.

### Core technical problem

(r2) Retrofitting tenant isolation into a working single-Candidate system that already submits real job applications and sends real email, without changing a single result for the owner. The schema on `slice/06-notifications` has 29 tables (`apps/api/src/db/schema.ts`). Eleven assume one Candidate through a `singleton` key or a global unique index, including the slice 5 and 6 tables the owner uses live: `activation_state`, `submission_day`, `existing_application_key_idx`, `notification_outbox_summary_once`. `job_posting` mixes shared posting facts with one Candidate's verdict. Rule code compiles in the owner's values (`eligibility.ts:106-115` Nigeria regexes, `locations.ts:2`, `pay.ts:5`, `ranking.ts:10`), and the slice 5 work-question classifier compiles in Nigeria (`answer-assignment.ts:416-486`). The hard part is re-keying those tables in one transaction while the owner's 09:00 WAT run, sample queue, every-minute sender and 21:00 WAT summary keep their state, then making every query, job, file, prompt and email carry exactly one Candidate so a missed predicate cannot leak. Golden snapshots for Eligibility and for work-question answers prove the owner sees no change. Spend reservation, per-zone caps, fair dispatch and email bands are plumbing on top.

(r3) Slice 7 adds three tables (`spend_month`, `spend_entry`, `outcome`; 31 in the `Database` interface at `26c498c`), six columns on `control_state`, a `payload` column and kind on `notification_outbox`, and two columns on `application`. It also adds the one piece of live state whose meaning EPIC-0002 must change, not just re-key: the spend month. The built ledger buckets every entry into a WAT calendar month (`spend-math.ts:68` `watMonth`). D11 moves that to UTC months without moving any entry, losing any amount, or ending a raise or cost pause early. That cutover is the only slice 7 problem that is more than re-keying.

### Architecture decision

Keep the modular monolith from ADR 0004: one NestJS api, one worker, one Postgres, pg-boss, Docker Compose on the existing VPS. Tenancy is a shared-schema, `candidate_id`-per-row model with Postgres row-level security enforcing a transaction-local `eve.candidate_id` setting, under explicit app-level scoping. Ruled out: separate deployments or databases per Candidate (10 stacks on one VPS, shared posting extraction and the global ledger become cross-database), schema-per-tenant (N migration runs, cross-schema joins for shared facts), and app-only scoping (one forgotten `where` leaks a resume). At 10 Candidates or fewer on one box the cost of RLS is a session setting per transaction; its benefit is that isolation is a database property tests can enumerate.

(r2) Built single-Candidate code is not rewritten in one go. Slice A re-keys its tables and runs it for the Operator only. Each later slice converts one built path to per-Candidate behaviour and switches it on for invitees. Until then that path refuses non-Operators with one fixed error and one capability flag (see "Fail closed before conversion").

(r3) Slice 7 follows the same rule. Slice D converts the built ledger; it does not build a second one. The built `SpendLedger` (sum of entries under a `spend_month` row lock) is kept and extended with a nullable `candidate_id` and per-Candidate checks inside the same lock. ADR 0011's counter tables and definer reserve functions are dropped (see "ADR changes (r3)").

### System context diagram

```
  Operator (also a Candidate)        Invitee Candidates (<=9)
          |  browser                          |  browser
          v                                   v
 +----------------------- VPS (Docker Compose) -------------------------+
 |  Dashboard (Vite SPA, static)                                         |
 |      | HTTPS, session cookie + CSRF                                   |
 |      v                                                                |
 |  api (NestJS/Fastify)                                                 |
 |   +- auth: OIDC, invite decision, sessions -> candidate_id, role      |
 |   +- operator console (OperatorGuard -> 404; definer fns)             |
 |   +- candidate modules: onboarding, preferences, profile, answers,    |
 |   |   postings, applications, submission*, notifications*,            |
 |   |   controls*, outcomes, records, export, delete                     |
 |   |   (* ConvertedFeatureGuard until E / F / D)  (r3: controls)        |
 |   +- TenantDatabase.forCandidate(id) -> set_config('eve.candidate_id')|
 |                                                                       |
 |  worker (NestJS + pg-boss)                                            |
 |   +- shared jobs: discovery.fetch, posting.extract (forShared)        |
 |   +- CandidateJobRunner: evaluate, documents, export, delete, stop    |
 |   +- submission dispatcher (A-D: Operator only; E: round-robin)       |
 |   +- notification sender (A-E: Operator only; F: per Candidate,       |
 |   |   banded admission under 400/24h)                                 |
 |   +- SpendLedger reserve/settle (built s7; per Cand. D) (r3)         |
 |   +- browser lease (BrowserMutex, unchanged)                          |
 |                                                                       |
 |  Postgres: shared tables | RLS tables (candidate_id) | pgboss         |
 |  /data/candidates/<candidate_id>/{resumes,documents,exports}          |
 |  browser container: Playwright MCP, evidence on tmpfs (see Files)     |
 +-------+--------------+----------------+--------------+----------------+
         v              v                v              v
   Google OIDC    Anthropic (gateway, Gmail SMTP     Job boards / ATS
                  Operator's key)    (Operator's     (shared fetch)
                                     account)
```
Boundaries: shared posting facts vs per-Candidate evaluation; identity and Operator code vs Candidate code (different DB handles); api and worker share only Postgres and the file root.

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Data store | Single Postgres, shared schema, `candidate_id` on every Candidate-data table | 10 tenants or fewer; shared facts and global ledger need joins | Hard |
| Isolation enforcement | RLS on transaction-local `eve.candidate_id` + app scoping + catalog and 404-registry tests | Fails closed; testable by enumeration; runtime role already `nobypassrls` and non-owner | Hard |
| (r2) Shared rows in a mixed table | `candidate_id` nullable only on `ai_call`; a second policy admits `candidate_id is null` only when `eve.scope = 'shared'` | Shared extraction calls belong to no Candidate | Medium |
| Cross-Candidate response | 404 identical to unknown ID | RLS makes rows invisible; no existence oracle | Easy |
| Auth | Google OIDC unchanged; invite allowlist by verified email on first sign-in, then bind to `sub` | No new IdP, no invite tokens, email change cannot hijack | Hard (bound subs) |
| Roles | `operator` / `candidate` column, one Operator; OperatorGuard returns 404 | Smallest model that meets AC 7 | Easy |
| (r2) Unconverted built code | Operator-only, enforced by `ConvertedFeatureGuard` (api, 409 `feature_not_yet_available`) and by Operator-only job fan-out (worker); `/me.capabilities` tells the UI | One mechanism for R2-7; each slice flips one constant | Easy |
| Sync vs async | Same as today: HTTP sync, all automation via pg-boss; Candidate jobs carry `candidateId` | Existing pattern; one runner enforces scoping | Easy |
| Posting facts | (r2) Extracted once per shared posting with no Career Profile in the prompt; Match is a separate per-Candidate call | Today one call does both (`posting-extraction.ts:52` sends career facts), so sharing needs the split | Hard (table and prompt split) |
| Rules config | Pure rule functions over `EvaluationPreferences`; golden snapshot for owner | No Candidate values in code; regression-proof | Medium |
| (r2) Work-question answers | Classifier takes a `WorkContext` built from Job Preferences; regexes compiled per country set; second golden snapshot over labels | Converts slice 5 without loosening SEC-509 to SEC-515 | Medium |
| (r3) Spend | The built slice 7 ledger: append-only `spend_entry` in micro-USD summed under a `spend_month` row lock (`FOR UPDATE`). D adds nullable `spend_entry.candidate_id`, `candidate_spend_month` (ceiling and cost-pause state per Candidate and month) locked second, and the per-Candidate check in the same transaction | Keeps the built, tested ledger; one lock order; no counters to drift | Medium |
| (r3) Spend month | UTC calendar month from D on. The current WAT month at cutover keeps its key and ends at 00:00 UTC (see "Spend month cutover") | D11; no entry moves | Hard (month keys are written into entries) |
| (r3) Outcomes and minimal records | Candidate data with RLS; minimal record uniqueness per Candidate; clearing never deletes a shared `job_posting` | Built slice 7 behaviour, per Candidate | Easy |
| Daily cap | Derived count by stored local day, checked under per-Candidate row lock | Correct across zones and zone changes | Easy |
| (r2) Email | Built slice 6 outbox and sender kept; F adds `candidate_id`, `band`, statuses `dropped` and `discarded`, and an append-only shared `email_send_attempt` log (band and time only) counted under an advisory lock at claim time | Cap is checked before every attempt and survives crashes | Easy |
| Files | `/data/candidates/<id>/<area>/<server-name>`, DB lookup before path | Deletion is one `rm -r`; no path guessing | Medium |
| Caching | None beyond memoised compiled regexes per country set | Load is tiny; caches are an isolation risk | Easy |
| Deployment unit | Unchanged modular monolith (api + worker containers) | ADR 0004 | Easy |

### Data flow

**1. Invite, first sign-in, onboarding.** Operator `POST /operator/invites {email}` → seat check (`count active candidates + pending invites < seat_setting.limit`) and duplicate check in one transaction → `invite` row, audit row → console shows dashboard URL. Invitee signs in with Google → callback verifies ID token → `decide()` finds no Candidate for `sub`, verified email matches a pending unexpired invite → transaction: lock invite, insert `candidate(sub, email, role candidate)`, consume invite, insert `onboarding_progress(step 1)`, insert `activation_state(candidate_id)` with nulls (r2), insert `dashboard_session(candidate_id)` → SPA reads `/me` → wizard. Each step writes through `forCandidate` and advances `onboarding_progress`; step 2 writes `ai_terms_approval`; step 3 writes `job_preferences` and a version row; step 6 calls the converted existing-applications routes (r2). Until the wizard ends, evaluation fan-out skips this Candidate.

**2. Discovery, shared extraction, per-Candidate evaluation.** (r2) Cron `discovery.fetch` reads the union of enabled sources → upserts shared `job_posting` (unique on URL + requisition) → `posting.extract` runs in `forShared`, reserves shared spend (from D), sends posting text only, stores facts on `job_posting` → fan-out `candidate.evaluate {candidateId, postingId}` for each Candidate whose wizard has ended and whose Job Sources include the posting's source → runner opens `forCandidate`, reads one `job_preferences` version, approved Career Profile, FX table → pure rules produce Eligibility → if eligible, reserve Candidate spend (from D), run the per-Candidate Match call → write `candidate_posting`, `eligibility_result`, `match_evidence` with `candidate_id` and `preferences_version` → rank with the Candidate's tiers. Until D, the 08:00 job stays off (SEC-306) and pasted links are the live path.

(r3) Slice 7 closed SEC-306: `DiscoveryPipeline.runDaily` reserves a `discovery` entry before reading any source (`discovery-pipeline.ts:70`) and every evaluation reserves through `ModelGateway`. Once slice 7 merges the Operator may approve the employer list and run the 08:00 WAT job; from B it is the 07:00 UTC shared fetch. Shared extraction reserves a shared entry (no `candidate_id`) from B. Before D, `candidate.evaluate` fan-out includes the Operator only (see "Fail closed before conversion"). From D, each Candidate's Match reserves against their own ceiling and the global one.

**3. Paid action, submission under cap, notification.** (r2) The dispatcher (E) picks the next Candidate and ticket. `SubmissionService.submit` runs in that Candidate's `forCandidate`: pause check (`automationAllowed`, D), `BrowserMutex.withLock`, form read, `planAnswers` with that Candidate's `AnswerSources` (incl. `WorkContext`), claim (locks the Candidate's `submission_day` row, counts by local day against their cap), (r3) browser reservation right after the claim as built (`submission.service.ts:214`), form-agent steps each with a reservation under the attempt ID, `markSubmitting`, single click, `finish` writes the Application and an outbox row with `candidate_id` and `band` in the same transaction. The sender (F) claims due rows under the email advisory lock, admits by band against the rolling 24-hour count, renders the Operator or invitee template, resolves the recipient, sends, and records the attempt.

### Tenancy and isolation enforcement

**Decision: `candidate_id` on every Candidate-data table, enforced twice: explicit app-level scoping in every repository query, and Postgres row-level security (RLS) keyed by a per-transaction setting.** RLS is the enforcement; app scoping is what makes queries use indexes and read clearly. Either alone fails open on one bug; together a missed `where candidate_id = ?` returns no rows (and therefore 404) instead of another Candidate's row.

Why RLS is cheap here (checked in code):
- `apps/api/src/db/database-roles.ts:111` creates both roles `nobypassrls`, and the runtime role is not the table owner (owner role runs migrations, `grantDatabaseAccess` gives runtime DML only). Postgres applies RLS policies to non-owner roles without `FORCE`.
- (r2) Repositories still take the raw `DATABASE` handle everywhere, including the slice 5 and 6 ones (`submission.repository.ts:23`, `sample.repository.ts`, `notification.repository.ts`, `browser-mutex.ts:21`). Slice A moves all of them onto `CandidateTx`. `BrowserMutex` keeps a raw connection because it only takes an advisory lock.

Rejected: app-level scoping only. Rejected: schema-per-Candidate or database-per-Candidate. Reasons as r1.

**Mechanism**
1. Every Candidate-data table gets `candidate_id uuid not null references candidate(id) on delete cascade`, a leading index, RLS enabled, and policy `<table>_candidate` with `using` and `with check` both `candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid`. An unset setting yields `null`, which matches nothing.
2. (r2) The one mixed table, `ai_call`, has nullable `candidate_id` and a second policy `<table>_shared`: `candidate_id is null and current_setting('eve.scope', true) = 'shared'`. Only `TenantDatabase.forShared(fn)` sets `eve.scope`; it never sets `eve.candidate_id`, so shared code sees no Candidate row. (r3) `spend_entry` is the second mixed table with the same two policies. The ledger's total for the global check must sum every row, Candidate and shared, so `SpendLedger` does not read `spend_entry` through RLS for that sum. It calls an owner-defined `security definer` function `spend_month_total(month) returns bigint` that returns one number and no rows. Candidate reads of their own entries (their spend view, export) go through RLS.
3. `TenantDatabase.forCandidate(candidateId, fn)` opens a Kysely transaction, runs `select set_config('eve.candidate_id', $1, true)` and passes a branded `CandidateTx`. Candidate repositories accept only `CandidateTx`. ESLint `no-restricted-imports` forbids `DATABASE` outside `db/`, shared-data repositories, auth, the Operator module and `BrowserMutex`.
4. The api resolves `candidateId` from the session (`AuthGuard` → `@CurrentCandidate()`). The worker resolves it from the job payload or from an Operator-only or per-Candidate fan-out (see Worker job scoping). There is no third source.
5. (r2) Cross-Candidate system work (boot recovery, sender fan-out, summary scheduling, dispatcher selection) reads the identity table `candidate` for IDs, then does each Candidate's work in its own `forCandidate`. The dispatcher's selection and the console use owner-defined `security definer` functions that return IDs and counts only.

**Table classification (r2: checked against `schema.ts` on `f086dc9`, 29 tables, plus new ones)**

| Class | Tables | RLS |
|---|---|---|
| Candidate data, existing | `resume_upload`, `career_profile_version`, `approved_answer`, `gross_salary_answer`, `preferred_net_pay`, `candidate_contact`, `candidate_setting` (until B folds it into preferences), `eligibility_result`, `match_evidence`, `application`, `application_form_read`, `tailored_document`, `submission_day`, `existing_application`, `activation_state`, `submission_event`, `notification_outbox`, (r3) `outcome` | yes |
| Candidate data, new | `candidate_posting`, `job_preferences`, `job_preferences_version`, `ai_terms_approval` (A); `onboarding_progress`, `consent_acceptance`, `candidate_job_source` (C); `candidate_control`, `candidate_spend_month` (D); `data_export` (G). (r2) No ticket table in E: the dispatcher's ticket is a queued `application` row (see Fair dispatcher) | yes |
| Mixed | `ai_call` (Candidate calls and shared extraction calls), (r3) `spend_entry` (Candidate entries: `ai`, `browser`; shared entries: `hosting`, `discovery`, `email`, and shared extraction `ai` from B) | yes, two policies |
| Shared | `job_posting` (facts only), `employer_board`, `remote_board` (catalog; `enabled` moves to `candidate_job_source` in C), `employer_list_state` (Operator's catalog approval), `evaluation_setting` (`match_threshold`; hours columns dropped in B), `control_state` (global pause, global cost pause, and (r3) the six slice 7 bookkeeping columns, which describe the global cost pause from D), (r3) `spend_month` (built in slice 7: global ceiling per month; D adds `starts_at` and `ends_at`), `notification_sender_state` (one sender; gains `notify_to_set` and `daily_summary_enabled` in F), `ai_terms_record` (A), `consent_text`, `invite`, `seat_setting` (C), `email_send_attempt` (F: band and time only, no Candidate data) | no |
| Identity / audit | `candidate`, `dashboard_session`, `sign_in_attempt`, `operator_audit_log` (C), `deletion_job` (G), `migration_marker` | no; auth, Operator and system modules only |

**Shared posting split.** `job_posting` keeps facts and stays unique on `(application_url, requisition_id)`; `candidate_posting (candidate_id, job_posting_id, origin, status, skip_reason, skip_detail, evaluation_failure, discovered_at, evaluated_at, preferences_version)` holds per-Candidate state, unique on `(candidate_id, job_posting_id)`. `eligibility_result` and `match_evidence` re-key to `(candidate_id, job_posting_id)`. `role_family` is a posting fact; the tier is read from preferences at ranking time. A pasted link creates or reuses the shared posting and creates a `candidate_posting` with `origin = pasted_link` for that Candidate only. (r2) Readers that select `job_posting.status`, `skip_reason` or `discovered_at` move to `candidate_posting`: `submission.repository.ts:38,209`, `submission.service.ts:155`, `submission-state.service.ts:146`, `notification.repository.ts` `dailySummaryFacts` (skipped list).

**Operator console reads** cross Candidates, so they never use `forCandidate`. They call owner-defined `security definer` SQL functions that return only the metadata columns of PRD AC 7. The console's response DTOs are a closed schema; a test asserts no other keys.

**Proof (tests that fail the build)**
- Catalog test: every table with a `candidate_id` column has `relrowsecurity = true` and a policy `<table>_candidate`; only the mixed tables (r3: `ai_call`, `spend_entry`) may also have `<table>_shared`; every table appears in the classification list in code.
- Endpoint 404 registry: an e2e test enumerates Nest's route table at boot. Each authenticated route must be registered in `cross-candidate.cases.ts`. (r2) The registry covers every route in the code today, including the 20 slice 5 routes (`submission.controller.ts`, `sample.controller.ts`) and `GET /v1/notifications/status`. (r3) It also covers the 9 slice 7 routes: `GET /v1/controls`, `PUT /v1/controls/global-pause`, `PUT /v1/controls/ceiling`, `GET` and `POST /v1/applications/:id/outcomes`, `PATCH /v1/outcomes/:id`, `POST /v1/applications/delete-details`, `GET /v1/minimal-records`, `DELETE /v1/minimal-records/:id`. `PATCH /v1/outcomes/:id` and `delete-details` take IDs that are not under an Application path, so their 404 case must use another Candidate's Outcome and Application IDs. Routes behind `ConvertedFeatureGuard` register a second case: a non-Operator gets 409 `feature_not_yet_available` until the converting slice flips its constant.
- Fail-closed test: a repository call through a raw transaction without `set_config` returns zero rows for every RLS table.
- Not-found mapping: repositories return `null`; controllers map `null` to `NotFoundException`.

### Fail closed before conversion (r2, R2-7, AC 6)

(r3) `ConvertedFeature = "submission" | "notifications" | "spend"`. A constant `CONVERTED: Record<ConvertedFeature, boolean>` lives in `apps/api/src/shared/converted-features.ts`. Slice A sets all three false. Slice D sets `spend` true; slice E sets `submission` true; slice F sets `notifications` true. Tests read the constant, so each converting slice must update the expected cases.

**api.** `@ConvertedFeature("submission")` with `ConvertedFeatureGuard` on every route below. For the Operator the guard passes. For anyone else, while the constant is false, it returns 409 `feature_not_yet_available` with `{ feature }`. 409 is correct here: the resource, if any, is the caller's own, so nothing leaks.
- `submission`: `GET /v1/submission/status`, `PUT /v1/submission/automatic`, `GET /v1/submissions`, `GET /v1/submissions/summary`, `GET /v1/samples`, `POST /v1/samples/prepare`, and every `/v1/applications/:id/{submission,sample,sample/approve,sample/reject,queue,mark-confirmed,mark-not-submitted,manual-complete,same-company/approve,same-company/decline,form-answers}`.
- `notifications`: `GET /v1/notifications/status`.
- (r3) `spend`: `GET /v1/controls`, `PUT /v1/controls/global-pause`, `PUT /v1/controls/ceiling`. These read and change installation-wide spend and pauses, so they stay Operator-only even after D: slice D moves them to `@OperatorOnly` (404 for others, as the console) and adds per-Candidate routes `GET /me/spend` and `PUT /me/automation/pause` (see Spend ledger). Before D a non-Operator gets 409 `feature_not_yet_available` with `feature: "spend"`; after D they get 404, because the routes are the Operator's.
- (r3) Not guarded: the slice 7 records routes (`/v1/applications/:id/outcomes`, `/v1/outcomes/:id`, `/v1/applications/delete-details`, `/v1/minimal-records`). Slice A scopes them by RLS. They cost nothing and touch only the caller's Applications, so they serve invitees from C.
- Not guarded: `GET/POST /v1/existing-applications` and `POST /v1/existing-applications/complete`. Slice A scopes them per Candidate (they are records, cost nothing and submit nothing), so invitees use them from their first sign-in. Completing them can call `passGateIfReady`, which cannot pass for an invitee because samples are refused. This answers the Gherkin writer: they serve invitees from slice C, and the Designer's working variant of step 6 applies.

**worker.**
- `submission.daily` (09:00 Africa/Lagos, `submission-jobs.ts:15`) keeps its cron through D. Its handler loads the Operator's ID and runs `runSamples` and `runDaily` inside `forCandidate(operatorId)`. No other Candidate is read.
- `submission.sample`: job payload gains `candidateId`. Jobs queued before migration 0010 have no `candidateId`; the runner treats a missing value as the Operator (all pre-0010 rows are the Operator's) and refuses any non-Operator ID while `submission` is false.
- `recoverInterrupted` and `returnLostSamplesToReview` run per Candidate (identity table → `forCandidate`), so they cover every Candidate's rows when E turns invitees on, and only the Operator has rows before.
- `notification.send` (every minute) runs `claimDue` inside `forCandidate(operatorId)` until F. `failInterrupted` runs the same way. `notification.daily-summary` (21:00 Africa/Lagos, only when `NOTIFY_DAILY_SUMMARY_ENABLED=1`) enqueues the Operator's row only.
- (r3) Paid work for invitees before D. Slice 7 reserves on every paid path, but the only ceiling before D is the installation's. So:
  - `candidate.evaluate` (B) fans out for the Operator only until `CONVERTED.spend`. A pasted link from an invitee is stored as their `candidate_posting` with status `waiting_to_be_checked` and the API returns it as saved, the same path a cost pause takes (`posting-evaluator.ts:42-45`). D's first `spend.tick` releases them per Candidate.
  - Career Profile drafting (onboarding step 4, `career-profile.service.ts:180`) runs for invitees from C. It reserves an `ai` entry with the invitee's `candidate_id` against the installation ceiling as built. One drafting call is bounded by `EXTRACTION_MAX_OUTPUT_TOKENS` and one draft per Candidate (W4), so the exposure is a few cents per invitee. This is how invitees are metered from slice C (R3-3). (r3, owner 2026-10-21) PRD D13 confirms that invitee postings wait unevaluated between C and D; no temporary cap is built.
  - Document generation and the form agent need an Application, which needs an evaluated posting, so invitees cannot reach them before D.
- `spend.tick` (built, every minute): until D it calls the built `rollover()` (WAT) and releases waiting postings for the Operator only.
- Nothing writes an outbox row for an invitee before F: outbox rows come only from submission code (`submission.repository.ts:380`, `submission-state.service.ts:205`), which invitees cannot reach before E, and slice D sends invitee band-1 notices only from F (see Notifications).

**UI.** `/me.capabilities` (see API fields) tells the dashboard which locked state to show. The capability is computed as `isOperator || CONVERTED[feature]`.

**Proof.** A two-Candidate integration test at the end of A, C and D: the invitee gets 409 on every guarded route (r3: including the three `/v1/controls` routes before D, 404 after); (r3) an invitee's pasted link before D is saved as waiting and makes zero provider requests; an invitee's drafting writes one `spend_entry` with their `candidate_id`; a sample job with the invitee's ID is refused; the daily run and the sender touch only Operator rows (checked through the repository-call recorder from Worker job scoping); and the Operator's run, sample, send and summary still pass the slice 5 and 6 suites.

### Migration of the owner

(r3) **Database migration `0011-multi-candidate.ts`** (next free number after slice 7's `0010-cost-ceiling`; one Kysely migration is one transaction, run by the owner role through `migrate-and-grant.ts`). All slice A database steps are in `0011`, shipped in slice A1. Slice A2 adds no migration. Slice D adds `0012-spend-per-candidate` for the month cutover and per-Candidate spend (see Spend ledger). Every "`0009`" and "`0010`" below in r2 text means the schema before this migration, now `0010`.

1. Create `candidate (id uuid pk, email citext null, google_sub text unique null, role text check in ('operator','candidate'), state text check in ('active','revoked','deleting'), created_at, revoked_at)` with a partial unique index `where role = 'operator'`.
2. Preflight (R2-6, AC 1). Before any write: read `evaluation_setting.hours_cutoff` and `candidate_setting.work_authorization`. Refuse with `raise exception` naming the setting if `hours_cutoff = '00:00'` or if `work_authorization`, normalised as `onlyNigeria` does (`answer-assignment.ts:483-486`: NFKC, lower case, spaces collapsed, trailing `.` or `!` removed), is not one of `''`, `none outside nigeria`, `nigeria`, `nigeria only`, `only nigeria`. Nothing is written, so the database stays at `0010`.
3. Insert the owner with `role = 'operator'`, `email = null` (captured at their first sign-in after migration, AC 1), `google_sub` = `CANDIDATE_GOOGLE_SUB`, passed by `migrate.cli.ts`. The migration fails if the value is absent and any Candidate data exists.
4. For each Candidate-data table in the classification: add `candidate_id` nullable, `update ... set candidate_id = <owner>`, set `not null`, add FK and leading index, enable RLS, create the policy. Then the key changes, exactly:

| Table (built in) | Today | After |
|---|---|---|
| `activation_state` (0006) | pk `singleton`, check `singleton` | pk `candidate_id`; drop `singleton`; keep check `activation_enabled_after_gate`. Values copied as they are. |
| `submission_day` (0006) | pk `wat_day` | pk `(candidate_id, day)`; rename `wat_day` → `day` (a local date in the Candidate's zone; for the Operator, the WAT date, so rows keep their meaning) |
| `existing_application` (0006, 0008) | unique `existing_application_key_idx (application_url, coalesce(requisition_id,''))` | unique `(candidate_id, application_url, coalesce(requisition_id,''))`. URLs stay as `0008` normalised them. |
| `submission_event` (0006) | no key besides `id` | `candidate_id not null`; rows with `application_id` null (none written today, but allowed) get the owner |
| `application_form_read` (0007) | pk `application_id` | pk stays; `candidate_id` added; policy |
| `notification_outbox` (0006, 0009) | `notification_outbox_confirmed_once (application_id) where kind='confirmed'`; `notification_outbox_summary_once (wat_day) where kind='daily_summary'` | confirmed index unchanged (an Application belongs to one Candidate); summary index becomes `(candidate_id, local_day) where kind='daily_summary'`; rename `wat_day` → `local_day`; check `notification_outbox_summary_day` follows the rename. `status`, `attempts`, `next_attempt_at`, `claimed_at`, `last_error`, `last_failed_at` untouched. `notification_outbox_due` and `_last_failed` gain a leading `candidate_id` column. |
| `application` (0005 to 0008) | unique `application_requisition_key_idx (application_url, requisition_id)`; indexes on `submission_state`, `lower(company)`, `sample_state` | unique `(candidate_id, application_url, requisition_id)`; the three indexes gain a leading `candidate_id`. Rename `submitted_wat_day` → `submitted_local_day` and `queued_for_wat_day` → `queued_for_local_day` and add `submitted_local_day_zone text` (set to `Africa/Lagos` for existing rows). All other submission columns copied as they are. |
| `approved_answer` (0002) | unique `answer_key` | unique `(candidate_id, answer_key)` |
| `career_profile_version` (0002) | pk `version`; partial uniques `one_draft`, `one_approved` on `((true))` | pk `(candidate_id, version)`; partial uniques on `candidate_id` |
| `resume_upload` (0002) | unique `storage_name`; `resume_upload_one_drafting_idx ((true))` | `storage_name` stays globally unique (server UUIDs); drafting index on `candidate_id` |
| `gross_salary_answer` (0002) | pk `kind` | pk `(candidate_id, kind)` |
| `preferred_net_pay`, `candidate_contact`, `candidate_setting` (0002, 0005) | pk `singleton` | pk `candidate_id` |
| `tailored_document` (0005) | unique `(application_id, kind)` | unchanged; `candidate_id` added |
| `eligibility_result`, `match_evidence` (0004) | pk `job_posting_id` | pk `(candidate_id, job_posting_id)` |
| `ai_call` (0002) | none | `candidate_id` nullable: owner for rows with `resume_upload_id` or `application_id` or purpose `form_agent`; for `job_posting_evaluation` rows, owner as well (that call carried the owner's Career Profile, so it is the owner's) |
| `dashboard_session` (0001) | `google_sub` | add `candidate_id not null` = owner for rows whose `google_sub` equals the bound sub; delete any other row (none can exist under ADR 0007) |
| (r3) `application` slice 7 columns (0010) | `details_deleted_at`, `final_status`, check `application_deleted_has_final_status` | copied as they are. A minimal record keeps blocking re-application through the re-keyed unique `(candidate_id, application_url, requisition_id)`, so it now blocks per Candidate (PRD AC 6). |
| (r3) `outcome` (0010) | pk `id`; FK `application_id` cascade; index `outcome_application_idx (application_id, created_at)`; checks on `type`, `source` | `candidate_id not null` = owner; index becomes `(candidate_id, application_id, created_at)`; RLS; all columns copied |
| (r3) `spend_entry` (0010) | pk `id`; FK `month` → `spend_month`; FK `application_id` set null; indexes `spend_entry_month_idx (month, category)`, `spend_entry_attempt_idx (attempt_id) where attempt_id is not null`, unique `spend_entry_hosting_once (month) where category = 'hosting'`; checks on category, sub_budget, status, amounts, `spend_entry_settled_has_actual` | add `candidate_id uuid null` FK cascade-to-null (see deletion). Owner for `category in ('ai','browser')` (the built posting evaluation carries the owner's Career Profile, so its `ai` rows are the owner's, as for `ai_call`); null for `hosting`, `discovery`, `email`. New index `spend_entry_candidate_month_idx (candidate_id, month, sub_budget) where candidate_id is not null`. Existing indexes, the hosting unique index and every check unchanged. Mixed-table RLS (two policies). No amount, status, month or timestamp changes. |
| (r3) `spend_month` (0010) | pk `month` (first day of a WAT month), check day = 1, `ceiling_micros` 1..100,000,000, `raised_at`, `created_at` | unchanged in A (shared, no RLS). D adds `starts_at` and `ends_at` (see Spend month cutover). |
| (r3) `control_state` slice 7 columns (0010) | `cost_paused_at`, `cost_paused_month`, `cost_pause_action`, `cost_pause_estimate_micros`, `cost_pause_cleared_at`, `global_paused_at` | unchanged in A (shared singleton). From D they describe the global cost pause and the Operator's global pause. |
| (r3) `notification_outbox` slice 7 columns (0010) | kind check adds `cost_pause`; `payload jsonb`; check `notification_outbox_cost_pause_payload` | `cost_pause` rows get the owner's `candidate_id` (the built E4 goes to the Operator); `payload` copied byte-equal; checks unchanged. F adds `global_cost_pause`. |

5. Split `job_posting` into shared facts and `candidate_posting` (copy `origin`, `status`, `skip_reason`, `skip_detail`, `evaluation_failure`, `discovered_at`, `evaluated_at` for the owner). `job_posting.origin` stays as "how first found"; `application.job_posting_id` still references `job_posting`.
6. Create `job_preferences` version 1 for the owner from PRD AC 1, with `time_zone` and `latest_work_hour` read from `evaluation_setting.hours_time_zone` and `hours_cutoff`, and work authorization `[NG]` (the preflight proved the text means Nigeria only). Create `ai_terms_record` version 1 from the `ai_provider_approval` row and an owner `ai_terms_approval` for it, if that row exists. Mark onboarding complete and consent "migrated owner" (C tables are created in C; A writes `candidate.onboarded_at` and C backfills from it).
7. `control_state` keeps `global_paused` and `cost_paused` as the global pause and global cost pause. `notification_sender_state` stays a shared singleton. (r3) `spend_month`, the slice 7 `control_state` columns and the WAT month keys are not touched in A. The built `SpendLedger`, `ControlsService` and `spend.tick` keep working on them as built, with `SpendLedger` moved onto `forCandidate` for writes of Candidate entries and `forShared` for shared entries, and `monthSpent` replaced by `spend_month_total(month)` so the sum still covers every row.
8. Insert `migration_marker('multi_candidate')`. Any failure rolls back everything. `main.api.ts` and `main.worker.ts` refuse to start unless the marker exists and the schema version matches.

What carries over unchanged, and why (AC 1 r2 bullets): the claim counts `submit_claimed`, `submitting` and `confirmed` automatic Applications by `submitted_local_day` (renamed, same values), so today's count is identical; `submission_day` rows keep their dates; outbox rows keep every sender column, so pending rows send once, retries keep `next_attempt_at`, and `sent`, `failed`, `skipped` rows are never claimed (`claimDue` selects `pending` only); the summary row for a day still blocks a second one through the re-keyed index. (r3) Slice 7: the month's spend is `sum` over every `spend_entry` of the month, now through `spend_month_total`, so it is identical; the ceiling, raise and pause state are in shared rows that A does not change; form-agent use is `sum` over `sub_budget = 'form_agent'` rows, which are all the owner's; Outcomes and minimal records keep every column and their uniqueness is now per Candidate with one Candidate.

**Migration test (AC 1).** (r3) Seeds a database at `0010` with rows in every table, including every slice 7 seed in PRD AC 1 (spend entries in every category and status, a `reserved` row under 30 minutes old, form-agent rows, a raised current month and an earlier month, cost pause on and off, global pause on and off, a pending and a sent `cost_pause` row, Outcomes of each type, a minimal record), and asserts each month's `spend_month_total` equal before and after, Candidate rows owned by the owner and shared spend rows with null `candidate_id`. r2 text: an Application in each of the nine `submission_state` values plus `null`, two seeds for the gate (passed and unpassed), outbox rows in every status and kind, a `daily_summary` row, `submission_day` rows, `existing_application` rows, `application_form_read` and `submission_event` rows. Asserts per table: equal counts, every row has the owner's ID, and the listed columns are byte-equal before and after (compared through a column map that applies the three renames). A second test runs the preflight refusals (`00:00`, and `"Nigeria and Ghana"`) and asserts schema version `0009` and no row change. A third injects a failure at the last step and asserts rollback.

**`CANDIDATE_GOOGLE_SUB` retirement.** After the marker exists, `env.ts` fails validation if `CANDIDATE_GOOGLE_SUB` is set, with "CANDIDATE_GOOGLE_SUB must be removed after the multi-candidate migration". Before the marker, only `migrate.cli.ts` reads it. A host-only CLI `pnpm --filter api operator:rebind-sub <google-sub>` (owner DB role) replaces the ADR 0007 recovery; no HTTP route exists.

**Owner email capture (r2, AC 1).** On the Operator's first sign-in after migration, `SignInService.complete` writes `candidate.email` from the verified ID token if it is null. The console shows "not recorded yet" until then.

**Files.** An idempotent host step `storage:migrate` runs after the DB transaction commits and before the api starts. It copies each resume and Tailored Document into the per-Candidate layout, verifies SHA-256 against the DB row, then deletes the originals only after every copy verifies. Boot refuses until it has completed. (r2) Worker document paths move from `DOCUMENT_STORAGE_DIR` (`submission.service.ts:432`) to `CandidateFiles.path(candidateId, "documents", name)`; the worker's read-only mount follows the new root.

**Submission evidence files (r2, PRD Open question 3; final per D14, r3, owner 2026-10-21).** Checked in code: `PlaywrightFormSession.saveEvidence` (`playwright-form-session.ts:141-147`) asks the browser to write `<attemptId>-<stage>.yml` and `.png` under `--output-dir=/work/out`, and `docker-compose.yml` mounts `/work/out` as tmpfs on the browser container. The files live in browser memory, are lost on every browser restart, and are never copied to a volume. Only their names reach `submission_event`. So today there are no owner evidence files to migrate. Decision for this epic: keep them where they are. They are scratch, they never leave the browser container, and attempt UUIDs give no Candidate a path to another's file because no API serves them. AC 1 (owner files), AC 6 (per-Candidate files) and AC 12 (export and deletion) then cover the names in `submission_event` only: export includes the event rows, deletion removes them, and a browser restart erases the files. (r3, owner 2026-10-21) Final: the owner chose names only (PRD D14). No evidence volume, copy or retention rule is added. Export lists the evidence file names from `submission_event`, deletion removes those rows, and the files stay on the browser tmpfs and are lost on restart.

### Moving hardcoded rules into Job Preferences

Rule code becomes pure functions of `(posting facts, structured fields, preferences, rates, date)`.

| Today | Becomes |
|---|---|
| `eligibility.ts:106-115` `NIGERIA`, `NIGERIA_REFUSED`, `NIGERIA_NEGATION`, `NIGERIA_INCLUSION` | Built per evaluation from the home country's names and cities in the supported-country table (extends `locations.ts` `PLACES`), plus each work-authorized country for the inclusion test. Memoised by country set. |
| `locations.ts:2` `EXCLUDED_RELOCATION_COUNTRIES` | `preferences.excludedRelocationCountries` |
| `pay.ts:5` `PAY_FLOOR_MONTHLY_USD_CENTS` | `preferences.payFloor` with the same FX table |
| `evaluation_setting.hours_cutoff/hours_time_zone` (`discovery.repository.ts:257`) | `preferences.latestWorkHour`, `preferences.timeZone`; `evaluation_setting` keeps only `match_threshold`. (r2) `PUT /v1/eligibility-settings` becomes a preferences write for the session's Candidate. |
| `industry.ts:9` `EXCLUDED_BUSINESS` | `INDUSTRY_KEYWORDS` catalog; the rule tests the Candidate's keys |
| `ranking.ts:10` `TIER` | `preferences.roleFamilyTiers`; (r2) `RoleFamily` gains `backend` and `mobile`; `senior_frontend` maps to the catalog key `frontend` |
| Sponsorship always required for relocation | Not applicable when the destination is work-authorized or `sponsorshipNeeded = false` |
| (r2) `document-generation.ts:70-74` `THEMES` | `preferences.emphasisThemes`; the owner's three migrated themes keep today's regexes as their matchers; a new theme matches by its own words |
| (r2) `DAILY_CAP` (`submission.repository.ts:12`), `DAILY_AUTOMATIC_CAP` (contract), `DAILY_CAP` (`email-content.ts:20`) | `preferences.dailyCap` (slice E for submission; F for invitee templates; the Operator templates keep "of 5" via their own value, which equals the migrated cap) |
| (r2) `watDay`/`nextWatDay` (`wat-day.ts`) | `localDay(at, zone)`/`nextLocalDay` (E); `watDay` stays as `localDay(at, "Africa/Lagos")` for the Operator templates |

`EligibilityInput.settings: HoursSettings` is replaced by `preferences: EvaluationPreferences`, a narrow read-only type with rule inputs only.

**Regression proof (AC 1, gate for slice B).**
- A0 adds `discovery/rules/__golden__/owner-regression.spec.ts`: at least 30 fixture postings run through the current code; verdicts, Unverified labels, Match results, role family and `rankPostings` order go to a checked-in JSON snapshot. After B, the same spec runs with `OWNER_PREFERENCES` and must be byte-equal. Changing the snapshot needs its own commit with a reason.
- (r2) A0 also adds `submission/__golden__/work-question-regression.spec.ts` (definition below). After B it runs with `OWNER_WORK_CONTEXT` and must be byte-equal.
- Existing rule and answer specs pass unchanged with the owner values.
- A two-Candidate test evaluates one posting under owner preferences and opposite preferences and asserts opposite verdicts.

### Work-authorization and sponsorship answers under Job Preferences (r2, AC 5, SEC-509 to SEC-515)

**What stays exactly as built.** The routing in `answerFor` (`answer-assignment.ts:288-306`) does not change: a work question is answered by code only when the field is matched to the Greenhouse schema; a page-read work question uses only an exact custom Approved Answer and only if `labelTampered` is false, else `manualWork()` blocks; Lever, Ashby and unmatched work questions block. `isWorkAnswer` keeps work answers out of the agent catalog (SEC-515). `stripIgnorable`, the look-alike fold, the non-ASCII rule (`classifyWorkQuestion:442`), `NEGATION`, `SECOND_QUESTION`, `nearEmptyLabel`, `isFreeTextField`, `labelTampered` and `verifyWorkFields` (SEC-514 identity re-read before the click) stay byte-identical. Only the place tests change.

**New input.** `classifyWorkQuestion(label, ctx: WorkContext)` replaces the `workAuthorization: string` parameter. `AnswerSources.workAuthorization` becomes `AnswerSources.work: WorkContext`:
```
WorkContext = {
  home: CountryCode
  authorized: readonly CountryCode[]    // includes home (AC 4)
  sponsorshipNeeded: boolean
}
```
built from the Candidate's preferences version, never from free text. `candidate_setting.work_authorization` stops being read once B lands; `onlyNigeria` is deleted, because a structured list is never "unreadable".

**Place sets, compiled per context and memoised by `(home, authorized)`.** Each supported country entry carries three fixed lists in code, because today's classifier uses three different Nigeria lists and the golden set must stay byte-equal: `formalNames` (for NG: `nigeria`, `the federal republic of nigeria`), `workPlaces` (for NG exactly today's city set in `NIGERIA_OR_WIDER`: lagos, abuja, port harcourt, ibadan, kano) and `sponsorshipPlaces` (for NG exactly today's `NIGERIAN_PLACE`, `:435`, including `nigerian`).
- `SPONSOR_PLACE(ctx)` = `sponsorshipPlaces` of every authorized country.
- `AUTH_OR_WIDER(ctx)` = `formalNames` and `workPlaces` of every authorized country, every region alias in `regions.ts` that contains an authorized country, and `worldwide|anywhere|globally`. For `[NG]` this must equal `NIGERIA_OR_WIDER` (`:427`): africa, african, emea, ecowas. ECOWAS is added to `regions.ts` as an alias for this classifier only; the Eligibility region table (PRD AC 5) does not read it.
- `EXCLUDED_FROM_AUTH(ctx)` = today's `NIGERIA_EXCLUDED` prefixes followed by `formalNames` only (never cities, as today).
- `OTHER_PLACES(ctx)` = today's `OTHER_PLACES` list (`:417`) minus entries naming an authorized country. For `[NG]` it is today's list.
- `PURELY_AUTH(ctx)` = today's `PURELY_NIGERIA` shape with the place group replaced by the alternation of authorized `formalNames`, one country per label.

**Decision order (same as `classifyFolded:445-460`, places swapped):**
1. Neither authorization nor sponsorship wording → `null`.
2. Negation or a second question → `unclear`.
3. Sponsorship only: if the remainder names a `SPONSOR_PLACE` → `unclear` (SEC-512 kept: asking whether you need sponsorship *for an authorized country* is ambiguous). Otherwise → `sponsorship`.
4. Authorization with sponsorship wording but not "without sponsorship" → `unclear`.
5. Remainder names an `AUTH_OR_WIDER` place → `authorized` only if no exclusion prefix applies and the whole label matches `PURELY_AUTH`; else `unclear` (SEC-509 kept: a label naming an authorized country plus anything else blocks).
6. Exclusion prefix or an `OTHER_PLACES` name → `not_authorized`; else `unclear`.

**Answer values.** `authorized` → "Yes", `not_authorized` → "No" (both source `settings_work_authorization`). (r2, PRD AC 5 E5) `sponsorship` is answered from the role's location, not the label, because step 3 already blocks any label that names an authorized place. `AnswerSources.roleLocation` comes from the posting facts the Eligibility location rule already resolved: `{ kind: "countries", codes }` (the relocation destination, or the countries a remote posting names) or `{ kind: "unclear" }`. Three cases, source `rule_sponsorship`:
- `codes` is non-empty and every country in it is in `ctx.authorized` → "No". The Candidate is already authorized there, whatever `sponsorshipNeeded` says.
- `codes` is non-empty and no country in it is in `ctx.authorized` → "Yes" when `ctx.sponsorshipNeeded`, "No" otherwise.
- `unclear`, `codes` empty, or `codes` mixing authorized and other countries → the label is treated as `unclear` (same rule as SEC-509: an authorized country plus anything else blocks). Code never guesses a location.

The classifier itself stays a function of `(label, ctx)`, so `classifyWorkQuestion` results in the golden set do not move. For the Operator (`authorized = [NG]`, `sponsorshipNeeded = true`) a role outside Nigeria still answers "Yes". A Nigeria-located role now answers "No", which is the change E5 asks for. `unclear` keeps today's path: exact custom Approved Answer or a hard block.

**Fail-safe property.** Every change only swaps which country names count as "authorized". A context with more authorized countries can turn an `unclear` into `authorized` only when the whole label is one authorized country in the fixed `PURELY_AUTH` shape. No other new "Yes" is possible. SEC-513 and SEC-514 call the same classifier, so they inherit the context with no change.

**A0 label regression set.** File `apps/api/src/submission/__golden__/work-labels.json`, snapshot `work-question-regression.snap.json`. Contents:
- Every label string already used with `classifyWorkQuestion`, `answerFor` or `labelTampered` in `answer-assignment.spec.ts` (the `it.each` tables at lines 28, 43, 77, 92, 131, 157, 165, 344, 353, 363, 384, 395, 454, 563) and in `docker/fake-ats/server.mjs` and `docker/test/submission-check.mjs` (the SEC-509, SEC-513, SEC-514 hostile labels). Extracted by a script checked in beside the file, so the set can be regenerated and reviewed.
- At least these new rows, so each outcome has five or more labels: authorized (five `PURELY_NIGERIA` shapes); not authorized (US, UK, EU, "outside Nigeria", "any other country"); sponsorship ("Will you require visa sponsorship?" and four variants); unclear (Nigeria plus Togo, a negation, two questions, a Cyrillic look-alike, a zero-width character, a sponsorship label naming Lagos, ECOWAS with "except Nigeria"); not a work question (salary, name, relocation willingness, "Do you have a visa card?"-style false friends from the spec).
- For each label, the snapshot records `classifyWorkQuestion(label, current setting)` for each of the five accepted owner texts, `answerFor` outcome kind and value for a schema-matched and a page-read field, and `labelTampered` for the spec's flag fixtures. After B the same file runs with `OWNER_WORK_CONTEXT` and must be byte-equal. (r2) The snapshot's `answerFor` calls use a role located outside Nigeria (`{ kind: "countries", codes: ["US"] }`), which reproduces today's fixed "Yes". A second fixture set (not a snapshot) asserts the new behaviour: a Kenya-home context authorized in KE and GB, and the three role-location cases above, including the Operator's "No" for a Nigeria-located role.

### Auth: invites, allowlist, Operator role

Unchanged from r1 (tables, decision function with D3 restore and D4 reasons, accept-invite transaction, session to Candidate, revocation, one Operator, OperatorGuard 404). r1 text applies. (r2) Additions:
- Revocation sets the Operator pause, marks the Candidate's unsent outbox rows `discarded` (F; before F an invitee has none), and leaves queued Applications `queued`. (r2) Before and after E the same row is the ticket, so revocation changes no submission state; the dispatcher skips the Candidate because `automationAllowed` is false.
- Config: remove `CANDIDATE_GOOGLE_SUB` after the marker. No `OPERATOR_GMAIL_ADDRESS` or `EMAIL_DAILY_LIMIT` key: the sender user stays `GMAIL_SMTP_USER` (slice 6) and the 400 limit is a code constant (AC 11).

This supersedes ADR 0007 (see ADR 0010 and "ADR changes (r2)").

### API fields the dashboard needs (r1, UI-API; r2 additions)

Field names are indicative; the Backend Engineer fixes exact names in the API contract. All are scoped to the session's Candidate unless marked Operator.

| Need | Endpoint | Fields |
|---|---|---|
| Sign-in refusal reason (D4) | redirect to `/signed-out?reason=` from `/auth/callback` | `reason: not_invited \| invite_expired \| email_mismatch \| revoked \| unverified_email \| cancelled \| failed`; `email` only when Google says verified and never for `unverified_email` |
| Who am I | `GET /me` | `candidateId`, `email \| null` (r2: null for the Operator until captured), `isOperator`, `state`, `onboarding: { complete, currentStep }`, `consent: { currentVersion, acceptedVersion \| null, mustAccept }`, `aiTerms: { currentVersion \| null, approvedVersion \| null, state }`, `preferencesVersion`. (r2) Adds `timeZone` (IANA, from the current preferences version), `dailyCap` (1 to 5), and `capabilities: { submission: "available" \| "not_yet", notifications: "available" \| "not_yet" }`, computed as `isOperator \|\| CONVERTED[feature]`. (r3) `capabilities` also has `spend: "available" \| "not_yet"`, computed the same way (A2 guard list); before slice D it is `available` only for the Operator. The zone label ("WAT", "UTC", "UTC+3") is the client's rule, as the design spec defines. |
| (r2) Refusal before conversion | every route in "Fail closed before conversion" | 409 `feature_not_yet_available`, body `{ code, feature: "submission" \| "notifications" }`. There is no `/v1/activation` route: gate state is in `GET /v1/submission/status`, which is guarded. `/v1/existing-applications` is not guarded. |
| Wizard step states | `GET /me/onboarding`, `POST /me/onboarding/{step}/skip` | as r1 |
| Pauses that apply (O6/P4) | `GET /me/automation` | as r1 |
| Terms and consent diff | `GET /me/ai-terms`, `GET /me/consent` | as r1 |
| Export status | `POST /me/exports`, `GET /me/exports/{id}` | as r1 |
| Preferences versioning | `GET/PUT /me/preferences` | as r1 (`version`, `baseVersion`, 409 `preferences_stale`). (r2) `PUT /v1/eligibility-settings` is removed in B; its fields live here. |
| Dropped-email notice (N1) | in `GET /me` | `emailShortfall: { count, byKind } \| null`; `POST /me/email-shortfall/dismiss` (F) |
| (r2) Settings > Notifications | `GET /me/notification-settings` (F) | `senderConfigured`, `dailySummaryEnabled` (installation switch), `notifyToSet` (true only for the Operator when `NOTIFY_TO` is set; always false for invitees), `email` (invitee: the address captured at first sign-in; Operator: the captured sign-in email only when `notifyToSet` is false, else null). The `NOTIFY_TO` value is never returned. The worker writes `notify_to_set` and `daily_summary_enabled` into `notification_sender_state` at start, beside `configured`, so the api never reads mail env keys. |
| (r2) Send status | `GET /v1/notifications/status` | Built shape (`senderConfigured`, `pendingCount`, `latestFailure`), counted over the session's Candidate's rows only. `latestFailure.watDay` is renamed `localDay`. `emailType` adds `cost_pause`, `global_cost_pause`, `consent_update`, `terms_update`, `email_limit_alert` (Operator only). `account_deleted` never appears: the recipient has no dashboard. A `dropped` row is not a failure and never appears here; it feeds `emailShortfall`. |
| Operator console (Operator only) | `GET /operator/candidates`, `GET /operator/email-budget` | as r1, plus (r2) `gatePassedAt \| null` (real value from `activation_state`, C10), `email \| null` (null shows "not recorded yet"). Email: `rolling24hCount` (attempts counted toward the 400), `droppedByBand: {1,2,3,4}`. |
| Reference lists (round 1 outcome) | `GET /reference/currencies`, `matchedRegions` on preferences and eligibility results | as recorded in `revision-r1-inputs.md` |

New error codes: `preferences_stale`, `step_not_skippable`, `consent_required`, `timezone_change_rate_limited`, `export_in_progress`, (r2) `feature_not_yet_available`.

**Email kinds and bands (r2, answers the Designer).** Band 1: E4-I (own cost pause, invitee), E4-G (global cost pause, invitee), E4-O (Operator cost pause, own or global; keeps "or sooner if you raise this month's ceiling"), E6 consent update, E7 AI terms update, E8 deletion confirmation, E9 Operator 300-a-day alert. The PRD's "global-pause notices" means the global cost pause (E4-G, E4-O); a manual global pause sends no email, because no AC asks for one and the Operator set it. Band 2: E2 and E2-I. Band 3: E1 and E1-I. Band 4: E3 and E3-I. For an invitee nothing is sent while `notifications` is `not_yet`, band 1 included; slice D shows those notices as dashboard banners only and writes no invitee outbox row, so nothing stale is sent when F lands. E8 does not use the outbox (its Candidate row is gone, and outbox rows cascade with it). The deletion job (G) sends it through the slice 6 `Mailer` port after taking a band-1 admission from F's `admit_email(band)` function, so it needs F and ships in G, after F.

### Preferences versioning (r1, P1-pref, P5-pref)

As r1. (r2) The owner's version 1 is written by migration `0010`. Evaluation, ranking and Applications store `preferences_version`. Before each automatic submission attempt (`SubmissionService.submit`, beside the posting-status re-check at `submission.service.ts:155`), Eligibility is re-run from the stored posting facts against the current version; a newly violated rule drops the queued Application the way `dropQueued` does today, with event `queued_posting_preferences_changed`.

### Region table (r1, E1)

As r1: `apps/api/src/discovery/rules/regions.ts`, pinned by the golden test. (r2) It also holds the ECOWAS alias used only by the work-question classifier (see above).

### Spend ledger and ceilings (r3: slice D converts EPIC-0001 slice 7, D10)

(r3) The r2 section planned to build the ledger in D. Slice 7 built it single-Candidate (`apps/api/src/spend`, migration `0010`), so D converts it. What stays as built: integer micro-USD; append-only `spend_entry` rows `reserved` → `settled` or `released`; month spend = settled actual plus open reservations; reserve inside one transaction that locks the month's `spend_month` row and then `control_state` `FOR UPDATE`; `wouldCross` (a total exactly at the ceiling proceeds); hosting accrued once on a month's first use (`spend-ledger.ts:192-209`); email recorded and never refused; the cost pause and its one E4 written in the reserving transaction (`startCostPause`, `:250-275`); the settle-time overrun pause (`:96-109`); the raise rules (`ceiling-rules.ts`); the form-agent caps checked in the ledger (`:236-246`).

**Reservation call sites as built (r3, verified at `26c498c`; corrects the r2 list).** There is no reservation argument to add: `ModelGateway.generateObject` reserves on every call itself (`model-gateway.ts:87`), before the `ai_call` row and before the provider request, from `request.cost` (action label, `haltOnGlobalPause`, `formAgentAttemptId`). The paid paths are:

| # | Path | Where it reserves | Category / purpose | Kind after D |
|---|---|---|---|---|
| 1 | Resume drafting | `career-profile.service.ts:180` → gateway `:87`; action "Career Profile drafting" | `ai` / `career_profile_extraction` | Candidate |
| 2 | Posting evaluation (extraction + Match in one call today) | `posting-evaluator.ts:59` → gateway; action "Eligibility and Match check"; a `cost_paused` refusal marks the posting waiting (`:69-73`) | `ai` / `job_posting_evaluation` | Candidate until B; B splits it into shared extraction (shared) and Match (Candidate) |
| 3 | Tailored Documents | `documents.service.ts:170` → gateway; `haltOnGlobalPause` | `ai` / tailored documents purpose | Candidate |
| 4 | Form agent, per step | `form-agent-runner.ts:42` → gateway; `formAgentAttemptId` = the attempt ID, `haltOnGlobalPause` | `ai`, `sub_budget = form_agent` / `form_agent` | Candidate |
| 5 | Browser attempt (automatic and sample submissions) | `submission.service.ts:214`, after the claim and before any fill, inside `withLock`; settled in `finally` (`:292`) | `browser` / `browser_attempt` | Candidate |
| 6 | Discovery run | `discovery-pipeline.ts:70`, before any source is read | `discovery` / `discovery_run` | shared |
| 7 | Email sent | `notification-sender.ts:76` `recordEmail` (tracked, never refused) | `email` / `notification_email` | shared |
| 8 | Hosting | `SpendLedger.lockMonth` on a month's first use | `hosting` / `hosting` | shared |

r2 errors corrected: the browser reservation is at `:214` after the claim, not at `:167` before `withLock`; sample form reads (`readForm`, `:300-307`) reserve nothing as built, and D adds no reservation there (the browser estimate defaults to USD 0; a form read is bounded by the browser lease, not money). This is recorded, not changed: adding a paid path is outside slice D's conversion scope.

**What D changes in the ledger.**
1. `GatewayRequest` gains a required `spendScope: { candidateId: string } | "shared"`, so every call site fails to compile until it states whose spend it is. `ReserveRequest` gains the same field. Shared callers (6, 7, 8, and B's extraction) run in `forShared`; Candidate callers pass the `CandidateTx` Candidate.
2. Migration `0012-spend-per-candidate` creates `candidate_spend_month (candidate_id, month → spend_month, ceiling_micros bigint not null, cost_paused bool, cost_paused_at, cost_pause_action, cost_pause_estimate_micros, cost_pause_cleared_at, pk (candidate_id, month))` with RLS for reads, and `candidate_control.monthly_ceiling_micros bigint null` (null = follow the global ceiling; R3-1, confirmed by PRD D12 (r3, owner 2026-10-21): null for the Operator, 5,000,000 default for every other Candidate). A month row for a Candidate is created on first use with `ceiling_micros = coalesce(monthly_ceiling_micros, spend_month.ceiling_micros)` capped at the global ceiling (S2).
3. `reserve` (same transaction): lock `spend_month` → lock `control_state` → for Candidate scope, lock that Candidate's `candidate_spend_month`. One fixed order, no deadlock. Then, in order: global pause (when `haltOnPause`) or the Candidate's own, Operator or consent pause → `paused`; global cost pause or the Candidate's cost pause → `cost_paused`; `wouldCross(spend_month_total, estimate, global ceiling)` → start the global cost pause (built `startCostPause`, Operator E4) → `cost_paused`; for Candidate scope, `wouldCross(candidate month sum, estimate, candidate ceiling)` → start that Candidate's cost pause on their month row → `cost_paused`; form-agent room computed over that Candidate's `form_agent` rows (R3-2: USD 0.03 per attempt, USD 5 per month per Candidate) → `budget_exhausted`. The global check runs first, so the Operator, whose ceiling equals the global one, is paused by the global pause exactly as built.
4. `settle` re-checks both ceilings after recording the actual and starts whichever pause the overrun crossed, as built.
5. `raiseCeiling` stays the Operator's raise of the global ceiling. If the raise clears the global cost pause, Candidate month rows whose ceiling was capped at the old global ceiling are raised to `min(monthly_ceiling_micros or global, new global)`. Operator sets a Candidate's ceiling through the console (`PUT /operator/candidates/:id/ceiling`, S3 refusal below spend, audited); a raise that leaves room clears that Candidate's cost pause the way the built raise does.
6. A stale-reservation sweep (`spend.sweep`, every 10 minutes) settles any `reserved` row older than 30 minutes at its reserved amount. It changes no total (an open reservation already counts at its estimate) and stops a crashed call from holding a reservation open forever. The r2 reconciliation from `ai_call` tokens is dropped: the gateway already settles from usage, and a row it never settled has no usage.

**Spend month cutover (r3, D11).** Owned by slice D, in migration `0012`, because A to C must run the built WAT ledger unchanged and the audit log exists only from C.
- `spend_month` gains `starts_at timestamptz not null` and `ends_at timestamptz not null`. Backfill for every existing row: `starts_at` = 00:00 WAT on its `month` (23:00 UTC the day before), `ends_at` = 00:00 WAT on the next month. Then the row whose interval contains `now()` (the current month) gets `ends_at` = 00:00 UTC on the 1st of the next month. That month is one hour longer. Every later row is created with UTC bounds: `month` = first day of the UTC month, `starts_at` = 00:00 UTC on it, `ends_at` = 00:00 UTC on the next 1st. Intervals stay contiguous: the extended row ends exactly where the first UTC row starts.
- Bucketing: no existing `spend_entry` changes `month`. An entry belongs to the month whose `[starts_at, ends_at)` contains its reservation time, which for every existing entry is the WAT month it already has. Entries reserved in the extra hour (23:00 to 24:00 UTC on the last day) go to the extended month. `watMonth(now)` in `lockMonth`, `settle` and `controls.service.ts` is replaced by `ledgerMonth(now)` = the row containing `now`, else create the UTC month for `now`. So month totals before and after the migration are equal by construction, and the migration test asserts it.
- Guard: `0012` refuses to run between 22:00 UTC on a month's last day and 01:00 UTC on the 1st. In that window the WAT month may already have rolled while the UTC month has not, and backfilling the current row would be ambiguous. The deploy is retried outside the window. Nothing is written.
- Raise at cutover: the raise is the extended row's `ceiling_micros` and `raised_at`, so it stays in force until the new `ends_at` (one hour longer) and expires with the month, as built.
- Cost pause at cutover: `rollover()` and `lockControl` stop comparing `cost_paused_month < current month key` and instead clear the global cost pause when `now() >= ends_at` of the month in `cost_paused_month`. A pause active at cutover keeps its month key and lifts at 00:00 UTC on the 1st. Candidate cost pauses use the same rule on their own month rows. `ControlsService.resumesAt` and E4's "resumes" date read `ends_at`.
- The `spend.tick` cron moves from `tz: Africa/Lagos` to UTC; it runs every minute either way, so only the rollover predicate matters.
- Global pause: unaffected (it never lifts on its own).
- Audit: `0012` writes one `operator_audit_log` row, actor `system`, action `spend_month_cutover`, values `{ month, old_ends_at, new_ends_at, raised: bool, cost_paused: bool }`. Copy that printed "00:00 WAT" (E4, the E3 status line, `C-COST-1`, the web `automationCopy` and `monthLabel` in `month.ts`) changes in D to the UTC time with the WAT equivalent (Designer).
- Test: seed WAT months, a raised current month, an active cost pause, entries at 22:59 and 23:30 UTC on the last day; run `0012` at 21:00 UTC; assert equal totals, raise still in force at 23:30 UTC, the 23:30 entry in the current month, the pause lifting at 00:00 UTC and not at 23:00 UTC, one audit row, and refusal at 22:30 UTC with no change.

**Pauses (r3, consolidation against the built checks).** `candidate_control (candidate_id pk, own_paused, operator_paused, monthly_ceiling_micros, last_served_at)`; consent pause derived as r1; Candidate cost pause on `candidate_spend_month`. One function `pausesFor(tx, candidateId)` returns `{ global, globalCost, own, operator, consent, candidateCost }` and two predicates replace every built read of `control_state.global_paused` / `cost_paused`:
- `paidAllowed` = no `globalCost` and no `candidateCost`. Used where the built code checks the cost pause only: `posting-evaluator.ts:42-43` (evaluation still runs under the global pause and under a Candidate or Operator pause, as built and per PRD P5), `spend.tick` release (`discovery-jobs.ts:64`, now per Candidate).
- `automationAllowed` = `paidAllowed` and no `global`, `own`, `operator` or `consent`. Used where the built code checks both: the claim (`submission.repository.ts:120-121`), before the lock (`submission.service.ts:165-166`), the form-agent `isPaused` (`:231-233`), the form read (`:305-306`), every pre-click checkpoint (`checkpointPause`, `:386-387`), sample approval (`submission-state.service.ts:143-144`), sample preparation (`sample.service.ts:41-42`), the ledger's `haltOnGlobalPause` refusal (`spend-ledger.ts:59`, renamed `haltOnPause`) and the gateway watcher (`model-gateway.ts:153`, which polls `automationAllowed` for the call's Candidate every 5 s).
- Shared work keeps installation checks only: discovery start and each source (`discovery-pipeline.ts:64-65`, `:112-113`) check `global` and `globalCost`; per-Candidate fan-out after the fetch skips nobody (evaluation follows `paidAllowed` per Candidate).
- Display reads (`submission-state.service.ts:49,71`, the daily summary `notification.repository.ts:225` and E4's global line `:65`) read `pausesFor` for their Candidate. For the Operator, with no own or Operator pause, every value equals the built one.
The built `PUT /v1/controls/global-pause` sets `control_state.global_paused` as built and becomes Operator-only. `PUT /me/automation/pause` sets `own_paused`; the Operator's console sets `operator_paused`.

**APIs in D.** `GET /v1/controls` and the two PUTs stay the Operator's (installation total, category breakdown, global ceiling). New for every Candidate: `GET /me/spend` (`month`, `spent`, `ceiling`, `costPause: { kind: "own" | "global", pausedAt, resumesAt } | null`; never the global total, S4) and `PUT /me/automation/pause`. Contract bump is the Backend Engineer's.

**Emails in D.** The built `cost_pause` outbox kind and E4 stay the Operator's, for the global cost pause. If the Operator lowers their own ceiling below the global one, their Candidate cost pause also writes a `cost_pause` row with own-ceiling figures (Designer: copy). Invitees see banners only until F; F adds `global_cost_pause` and invitee cost-pause rows.

**Waiting postings per Candidate.** Slice A moves `markWaiting` and `waitingIds` (`discovery.repository.ts:205`, `:134`) from `job_posting.status` to `candidate_posting.status`. D's `spend.tick` loops Candidates with `paidAllowed` and releases up to 50 of each Candidate's waiting postings, round-robin.

**What slice 7 already unlocked.** SEC-306 is closed by the built reservations; the Operator may approve the employer list and run discovery once slice 7 merges. D unlocks evaluation for invitees.

### Daily cap, dispatcher, notifications, export and deletion

**Daily cap (per Candidate, own time zone, slice E).** (r2) Built rule kept, keys changed. The claim (`submission.repository.ts:113`) locks `submission_day (candidate_id, day)` with `day = localDay(now, prefs.timeZone)`, counts that Candidate's automatic `submit_claimed`, `submitting` and `confirmed` Applications with `submitted_local_day = day`, and compares with `prefs.dailyCap`. It stores `submitted_local_day` and `submitted_local_day_zone` once and never recomputes them. Later checks compute "today" in the current zone (P3 rule from r1, including one time-zone change per 24 hours, rate limit not started by onboarding step 3, GAP-P7). For the Operator (Africa/Lagos, cap 5) every value equals the built WAT rule. Lowering the cap below today's count makes the next claim refuse.

**Fair dispatcher (slice E, replaces `runDaily`).** (r2) No ticket table: a queued Application (`submission_state = 'queued'`, `queued_for_local_day` null or not after today) is the ticket. `submission.daily` is replaced by `submission.dispatch` (pg-boss singleton, cron every minute, retries off). Each tick, under `pg_advisory_xact_lock(hashtext('submission.dispatch'))`, a definer function `next_submission(now)` returns one `(candidate_id, application_id)` or nothing:
1. Candidates that are active, wizard ended, gate passed, automatic submission on, `automationAllowed`, AI terms approved, local time at or after 09:00 on their current local day (R2-4), today's count below their cap, and holding a ticket.
2. Pick the oldest `candidate_control.last_served_at` (nulls first, then `candidate_id`).
3. Within that Candidate, rank tickets with `rankPostings` under their tiers.
4. Set `last_served_at = now()`.
The worker then runs `SubmissionService.submit(applicationId, "automatic")` in `forCandidate(candidateId)` and loops until `next_submission` returns nothing. When a claim refuses for the cap, that Candidate's remaining tickets get `queued_for_local_day = next local day` (the built carry-over, so `queuedForTomorrow` keeps its meaning) and they drop out until their day rolls over, keeping their `last_served_at`. Samples keep their own `submission.sample` queue and are submitted on approval; both paths take `BrowserMutex`, whose Postgres waiters are granted in arrival order, so a sample waits behind at most the one submission in progress. Guarantee and tests as r1 (A, B, C service order; a capped Candidate yields). For the Operator alone the order equals the built run: same ranking, same cap, same carry-over, starting at 09:00 WAT.

**Other slice 5 rules per Candidate (slice E).** `isExistingApplication` and `hasOtherActiveAtCompany` run under RLS, so they see one Candidate's rows. The SEC-503 company lock key becomes `companyLockKey(candidateId + ":" + company)`, so two Candidates at one company do not serialise each other and one Candidate's claims still do. `passGateIfReady`, `countingSamples`, `setAutomatic`, `makeSample`, `prepare` and existing-application completion lock that Candidate's `activation_state` row. `recoverInterrupted` and `returnLostSamplesToReview` iterate Candidates, each in `forCandidate`, under the browser lease as built (SEC-508). Contract: `submissionStatusSchema.cap` changes from `z.literal(5)` to `z.int().min(1).max(5)` and `todayWatDay` becomes `todayLocalDay` plus `timeZone`.

**Notifications (slice F, converts slice 6).** (r2) The built outbox, sender, Mailer port and templates stay. Changes:
- Columns on `notification_outbox` (F migration): `band smallint not null` (backfilled from kind: blocked 2, confirmed 3, daily_summary 4, uncertain 4), `dropped_at`, statuses extended to `pending | sending | sent | failed | skipped | dropped | discarded`. `dropped` = refused by the 400-a-day bands, never resent (answers the Gherkin writer). `discarded` = cancelled by revocation or deletion before any attempt, never sent. Kinds add `cost_pause`, `global_cost_pause`, `consent_update`, `terms_update`, `email_limit_alert`.
- `email_send_attempt (id, band, attempted_at, outcome in_flight | sent | failed_reached | not_reached)`, shared, no Candidate data. The rolling count is `count(*) where attempted_at > now() - 24h and outcome <> 'not_reached'`.
- Admission sits inside claiming. `claim_due_notifications(now, limit)` (definer function, replaces `claimDue`) takes `pg_advisory_xact_lock(hashtext('email'))`, computes the count, then walks due `pending` rows across Candidates ordered by `band`, `created_at`. A row whose band is admitted at the current count (under 360 all; 360 to 389 bands 1 and 2; 390 to 399 band 1; 400 or more none) becomes `sending`, `attempts + 1`, and gets an `email_send_attempt` row `in_flight`; the count goes up by one before the next row is judged. A row not admitted becomes `dropped` with `dropped_at`. Retries are ordinary `pending` rows with `next_attempt_at`, so a retry the cap refuses is dropped (R2-5).
- After the SMTP call: success sets the attempt `sent`; a failure with code `auth_failed` or `connection_failed` sets it `not_reached` (Gmail never accepted the message, so it is not counted); `send_refused`, `timeout`, `unknown` set `failed_reached` (counted). The built retry schedule (1, 5, 15, 60 minutes, 5 attempts) is unchanged.
- `failInterrupted` is unchanged (a `sending` row becomes `failed`, `interrupted`, never resent). Its attempt row stays `in_flight` and keeps counting, because the send may have reached Gmail.
- `skipped` (Uncertain) rows are never claimed and write no attempt row, so they count for nothing.
- Sends are at least 2 s apart. Crossing 300 enqueues one E9 per UTC day (`email_limit_alert`, unique per day).
- Recipient: invitee → `candidate.email` captured at first sign-in; Operator → `NOTIFY_TO` if set, else the Operator's captured email, else the row is not claimed and stays `pending` (as slice 6 rows wait without a sender). `parseMailerEnv` makes `NOTIFY_TO` optional. `NOTIFY_TO` is never used for any other Candidate.
- Templates: the Operator keeps `renderConfirmed`, `renderBlocked`, `renderDailySummary` unchanged (snapshot test before and after F). Invitees get new `renderConfirmedInvitee`, `renderBlockedInvitee`, `renderDailySummaryInvitee` and the band-1 templates, fed by counts, reasons, their zone and cap only; `emailFacts` for invitees selects no company, role, requisition or evidence. A leak test renders every invitee template with fixtures carrying company and role.
- Daily summary per zone: when `NOTIFY_DAILY_SUMMARY_ENABLED=1`, `notification.daily-summary` runs every 15 minutes; for each active Candidate whose local time is at or after 21:00 and who has no summary row for that local day, it inserts one (unique `(candidate_id, local_day)`). The Operator's fires at 21:00 WAT as built. Facts are read in that Candidate's `forCandidate` over their local day bounds (replacing `watDayBounds`). The summary opens with the dropped notice when that Candidate has `dropped` rows since their last sent summary.
- Status: `GET /v1/notifications/status` and `latestFailure` read the session's Candidate's rows (RLS).

**Export and deletion (slice G).** As r1 with X1. (r2) Export adds each Application's submission columns, `submission_event` rows (including evidence file names; names only per PRD D14, r3, owner 2026-10-21) and existing applications; outbox rows are not exported. Deletion removes `submission_day`, `submission_event`, `application_form_read`, outbox rows and `activation_state` through the cascade, and marks unsent outbox rows `discarded` at request time. `email_send_attempt` holds no Candidate ID, so nothing to anonymise. E8 is sent as described in UI-API.

(r3) Slice 7 data in G. Export adds `outcomes.json` (every Outcome), `minimal-records.json` (the built `minimalRecords` fields) and `spend.json` (the Candidate's own `spend_entry` rows grouped by month and category, read through RLS). Account deletion: `outcome` rows and minimal records go with the cascade; `spend_entry.candidate_id` is set to null and `deleted_candidate = true` (new column in G) so month totals stay correct; `candidate_spend_month` rows are deleted after their amounts are already in `spend_entry`. The built per-Application deletion (`RecordsService.deleteDetails`) stays for every Candidate under RLS. Its `clearMinimalRecord` (`records.service.ts`, the `delete from job_posting ... not exists` statement) changes in A: after the split it deletes that Candidate's `candidate_posting`, `eligibility_result` and `match_evidence` for the posting, and deletes the shared `job_posting` only through a definer function that checks no `candidate_posting` and no `application` of any Candidate references it (PRD AC 6, C24). `removeDocumentFiles` moves onto `CandidateFiles`.

**Consent version and pauses.** As r1.

### File storage layout

As r1: `/data/candidates/<candidate_id>/{resumes,documents,exports}/<storage_name>`, `CandidateFiles` as the only file API, DB lookup first, `0700`/`0600`, old env keys read only by `storage:migrate`. (r2) The r1 line `submissions/<application_id>/` is removed: evidence stays on the browser's tmpfs (see Migration). The worker's `document-data` mount becomes the candidate root, read-only, and the upload staging copy (`SUBMISSION_UPLOAD_DIR`) keeps its per-attempt directory, removed in `close()` as built.

### Worker job scoping

Rule as r1: every job is shared or Candidate, decided by queue; `JobQueue.sendShared` and `sendForCandidate`; `CandidateJobRunner` is the only way to register a Candidate handler and passes only `CandidateTx`.

(r2, r3) Queues as built on `26c498c` and what each becomes:

| Queue (file) | Today | A to D | After |
|---|---|---|---|
| `discovery.daily` (`discovery-jobs.ts`, 08:00 Africa/Lagos) | fetch + evaluate for the one Candidate; off until employer list approved | owner-only fan-out | B: shared fetch at 07:00 UTC (= 08:00 WAT); fan-out per Candidate after C |
| `evaluate.posting` (`{ postingId }`) | extraction + Match + rules | payload gains `candidateId` (owner) | B: `posting.extract` (shared) + `candidate.evaluate` |
| `submission.daily` (`submission-jobs.ts`, 09:00 Africa/Lagos) | samples + `runDaily` | Operator only, in `forCandidate(operator)` | E: `submission.dispatch`, every minute; sample preparation and form reads per Candidate before their gate |
| `submission.sample` (`{ applicationId }`) | one approved sample | payload gains `candidateId`; missing = Operator; non-Operator refused | E: any Candidate |
| `notification.send` (every minute) | claim, send, retry | Operator rows only | F: banded admission across Candidates |
| `notification.daily-summary` (21:00 Africa/Lagos, opt-in) | one summary per WAT day | Operator only | F: every 15 min, 21:00 local per Candidate |
| (r3) `spend.tick` (`discovery-jobs.ts:50`, every minute, tz Africa/Lagos) | WAT rollover; release up to 50 waiting postings | built rollover; releases Operator postings only | D: UTC-bounded rollover per month row; release per Candidate with `paidAllowed`, round-robin |
| new: `candidate.documents`, `candidate.export`, `candidate.delete`, `candidate.stop`, `spend.sweep` | | C, D, G | (r3: `spend.reset` dropped; `spend.tick` does it) |

Boot hooks stay in their order: `recoverInterrupted` and `recoverLostSamples` before submission jobs, `failInterrupted` before the sender; each iterates Candidates.

**Test (AC 6.3).** As r1: two Candidates with distinct fixtures, concurrent discovery, evaluation, documents and (from E) submission; a test-build recorder logs `(current_setting('eve.candidate_id'), table, candidate_id of rows)` and asserts no mismatch; an AI gateway test asserts A's prompt contains none of B's strings.

### Slice plan (r3, final)

(r3) D10 replaces D9: slices 5, 6 and 7 are built single-Candidate, slice 7 merges before A0, and EPIC-0002 builds no EPIC-0001 feature, it converts them. Every slice ends green and deployable, and the owner's live submission, email, spend ceiling and pauses keep working throughout. Sizes: S about 1 to 2 days of agent work plus review, M about 3 to 5, L about 6 to 10.

| # | Slice | Size | Contents | Exit proof |
|---|---|---|---|---|
| A0 | Golden capture | S | Owner Eligibility snapshot (30+ postings) and work-question snapshot, both against current code. (r3) Also a slice 7 snapshot: the Operator's `GET /v1/controls` body and E4 render for a seeded month. No behaviour change. | Snapshots committed with their extraction scripts; full suite green incl. slices 5, 6 and 7 |
| A1 | Tenancy schema and owner migration | L | `candidate` table; migration `0011` (preflight R2-6; `candidate_id` on every Candidate table incl. the slice 5 and 6 tables, (r3) `outcome`, and mixed `spend_entry`; every key change in the column map; `job_posting` / `candidate_posting` split incl. `waiting_to_be_checked`; owner `job_preferences` v1 and `ai_terms_record`; RLS; marker; `spend_month_total`); `TenantDatabase`, `CandidateTx`; every repository moved, incl. (r3) `SpendLedger`, `ControlsService`, `RecordsService`; `clearMinimalRecord` made posting-safe; session → `candidate_id`; owner email capture; `CANDIDATE_GOOGLE_SUB` retired; Operator-only fan-out for submission, notification and (r3) `spend.tick` | Migration test at `0010` (every slice 5, 6 and 7 table and seed: counts, values and each month's total equal); preflight refusal; rollback; RLS catalog and fail-closed tests; goldens equal; slice 5, 6, 7 suites green; owner smoke on a staging copy incl. a cost pause and a raise |
| A2 | Tenancy plumbing | M | Per-Candidate files and `storage:migrate`; `CandidateJobRunner`, `JobQueue` split, lint rules; `ConvertedFeatureGuard` with (r3) `spend` added (all three false), `/me.capabilities`; 404 registry over every route incl. the 9 slice 7 routes | File SHA-256 test; registry green; guard cases green; goldens equal |
| B | Job Preferences in rules | L | As r2, plus (r3) shared extraction reserves a shared entry and Match a Candidate entry; `spendScope` on `GatewayRequest` | As r2; (r3) controls snapshot equal for the Operator |
| C | Invites, Operator, Onboarding | L (may split C1, C2) | As r2. (r3) Invitee drafting metered as their `spend_entry`; invitee pasted links saved as waiting; `/v1/controls` 409 for invitees; records routes open to invitees | As r2, plus: invitee drafting writes one Candidate entry; invitee link makes zero provider calls |
| D | Convert spend ceilings and pauses (EPIC-0001 slice 7) | M (r2: M as a build; now smaller in code, but the cutover carries risk) | `CONVERTED.spend = true`; migration `0012` (month `starts_at`/`ends_at` and cutover with window guard and audit row; `candidate_spend_month`; `candidate_control` incl. `monthly_ceiling_micros`); `reserve`/`settle` per Candidate under the fixed lock order; per-Candidate form-agent caps; `pausesFor`, `paidAllowed`, `automationAllowed` at every built check; own and Operator pauses; Operator ceiling follows global (R3-1); `/v1/controls` Operator-only, `GET /me/spend`, `PUT /me/automation/pause`, console ceiling route; `spend.sweep`; per-Candidate release in `spend.tick`; UTC copy | Cutover test (totals equal, raise and pause end at 00:00 UTC, window refusal, audit row); concurrency test across 3 Candidates within one estimate of either ceiling; per-Candidate form-agent cap test; pause within 1 minute at every check point; Operator controls snapshot equal except the UTC times |
| E | Submission and Activation Gate per Candidate | L | As r2 | As r2 |
| F | Notification emails per Candidate | M | As r2, plus (r3) `global_cost_pause` kind and invitee cost-pause templates; Operator E4 in the snapshot | As r2, plus Operator E4 snapshot equal except the UTC line |
| G | Export, deletion, end-to-end | M | As r2, plus (r3) Outcomes, minimal records and own spend in the export; spend anonymised on deletion | As r2 |

Order: A0, A1, A2, B, C, D, E, F, G. A1, B and D carry owner-regression risk and are not merged with other slices. Between C and D, invitees onboard and have a Career Profile but no evaluated postings; between D and E they are evaluated but cannot submit; the dashboard says so through `capabilities`.

### Scalability and constraints

- **Seats:** 10 Candidates or fewer. First bottleneck: the single browser (`BrowserMutex`). 10 × cap 5 = 50 submissions a day at several minutes each is a few hours of serial browser time.
- **Spend:** USD 50 a month global is the real limit. (r3) Every reservation locks the one `spend_month` row, so paid actions across all Candidates serialise on it for a few milliseconds each; fine at 10 Candidates. Expect Candidate cost pauses before any technical limit. (r2) Splitting extraction from Match adds one small call per eligible posting per Candidate; shared extraction removes one large call per posting per extra Candidate.
- **Email:** 400 per rolling 24 hours, self-imposed; Gmail's consumer limit is unverified.
- **Postgres:** low hundreds of thousands of rows; RLS adds one predicate per query, covered by leading `candidate_id` indexes.
- **10x:** browser pool, transactional email provider, more budget, a separate worker host. The tenancy model survives unchanged.

### Hard-to-reverse decisions

1. **Shared schema + RLS.** As r1.
2. **`job_posting` split and (r2) the extraction/Match prompt split.** Un-sharing duplicates rows; the split prompt changes what the model sees. Made anyway: extraction once per posting needs a prompt without career data.
3. **Binding to Google `sub` at first sign-in.** As r1.
4. **(r2, r3) Owner migration `0011` in place over live submission, email and spend state.** Rollback means restoring a backup. Made anyway: one transaction, preflight refusal, a migration test over every slice 5 and 6 table, and a verified backup first.
5. **Per-Candidate file paths.** As r1.
6. **(r2) Renaming `wat_day` columns to local-day columns.** Every reader changes once in A1. Made anyway: keeping "wat" names on per-zone data would mislead every future reader.
7. **(r3) The D11 month cutover.** Month keys are written into every `spend_entry`; once UTC months exist, going back to WAT months would need a second cutover. Made anyway: D5 and D11 are owner decisions, and bounds on `spend_month` make the cutover a one-row change.
8. **(r3) Extending the built ledger instead of ADR 0011's counters.** Made because the built ledger is tested and sums entries, so totals cannot drift from entries.

### What this design defers

- Invite emails sent by Eve; detailed invitee emails; multiple Operators; per-Candidate encryption; a transactional email provider; a browser pool; per-Candidate AI keys; data residency; per-Candidate Postgres roles.
- (r2) Persistent submission evidence files (they stay on the browser's tmpfs as built). (r3, owner 2026-10-21) Not deferred but declined: PRD D14 chose names only.
- (r2) A per-Candidate daily summary switch (Future backlog, R2-3).
- (r2) Per-Candidate discovery time (Future backlog).
- (r3) A reservation on sample form reads, and reconciliation of estimates against provider billing (slice 7 backend OPEN[architect]): the prices stay environment estimates.

### ADR changes (r3)

Descriptions only; ADR files are not edited here.
- 0009: the tenancy migration is `0011`; add `outcome` to the Candidate tables and `spend_entry` as the second mixed table; minimal records block per Candidate.
- 0011 is rewritten, not amended: replace the counter tables, cents and definer `reserve` functions with the built slice 7 ledger (micro-USD entries, `spend_month` row lock) plus nullable `spend_entry.candidate_id`, `candidate_spend_month` locked second, `spend_month_total`, per-Candidate form-agent caps, the Operator ceiling following the global one, and the D11 cutover through `starts_at`/`ends_at`. The model gateway reserves internally and requires `spendScope`, not a reservation argument.
- 0012 (notifications): add the built `cost_pause` kind and E4 as the Operator's global cost-pause email.
- 0010, 0008: no r3 change.

### ADR changes (r2)

Descriptions only; the ADR files are not edited in this pass.

**0009 Multi-Candidate tenancy.**
- Context: the schema is 29 tables, not 21, and includes the built slice 5 and 6 tables. Replace "before EPIC-0001 slices 5–7 add more tables" in Consequences with "slices 5 and 6 are built; slice A re-keys their tables in migration `0010`".
- Decision: add the mixed-table rule (`ai_call` nullable `candidate_id`, second policy on `eve.scope = 'shared'`, set only by `forShared`). Add "built single-Candidate paths serve the Operator only until converted (`ConvertedFeatureGuard`, Operator-only job fan-out)". Add the re-keyed uniques for `existing_application`, `submission_day`, `activation_state` and the summary index.
- Decision: files no longer include `submissions/`; evidence stays on browser tmpfs.

**0010 Invite allowlist.** Add: the Operator's `candidate.email` is null after migration and is captured from the verified ID token at their first sign-in. No other change.

**0011 Spend ledger.** Context: the ledger is EPIC-0001 slice 7 built per Candidate (D9). Decision: list the paid call sites incl. form agent per step and browser time per attempt (submission and sample form read), and state that ADR 0008's USD 5 monthly form-agent budget becomes per Candidate under their ceiling. Add the shared zero-cost email and board entries.

**New ADR 0012 (proposed): per-Candidate notifications through one Gmail sender.** Records: one sender from the worker environment; recipient rules (Operator `NOTIFY_TO`, invitee captured email); Operator templates unchanged and invitee minimal templates; outbox statuses `dropped` and `discarded`; the 400-per-24-hours banded admission inside the claim with the `email_send_attempt` log; crash-interrupted sends counted; Uncertain rows never counted; daily summary at 21:00 local behind the installation switch. Amends the slice 6 design in EPIC-0001 `architecture.r1.md`.

**ADR 0008 note.** The work-question classifier reads a `WorkContext` from Job Preferences; the fail-safe rules (schema-only answers, block on unclear) are unchanged.

### Blockers

(r3) The PRD's BLOCKER[architect] for r3 is resolved: slice D as a conversion with the verified call sites (Spend ledger), the `0011` column map (Migration), the D11 cutover (Spend month cutover), slice 7 fail-closed and invitee metering from C (Fail closed before conversion), `automationAllowed` consolidation (Pauses). Open items:

- BLOCKER[designer]: Operator-only spend card, cost section, raise dialog and global pause (R3-5); the invitee spend view (`GET /me/spend`) and own pause control; the invitee "saved, waiting" state for pasted links before D; the Operator's own-ceiling cost pause E4 variant; replacing "00:00 WAT" with UTC plus WAT in E4, the E3 status line, `C-COST-1` and the web `automationCopy`; the backend's two slice 7 OPEN[designer] items (generation stopped by a pause; cost pause at the browser reservation).
- BLOCKER[gherkin-spec-writer]: scenarios for the slice 7 migration seeds and equal month totals; the cutover (entry at 23:30 UTC on the last day, raise and pause ending at 00:00 UTC, window refusal, audit row); per-Candidate form-agent caps; the Operator ceiling following the global one (confirmed, PRD D12, r3, owner 2026-10-21); invitee drafting metered and pasted links waiting before D (confirmed, PRD D13, r3, owner 2026-10-21); `/v1/controls` 409 before D and 404 after for invitees; minimal records per Candidate and posting-safe clearing; records routes open to invitees from C.
- BLOCKER[devops]: as r2, plus: the `0011` deploy stops the worker first (no attempt in flight, no reservation open during the transaction); the `0012` deploy runs outside 22:00 to 01:00 UTC around a month end; confirm the `SPEND_*` price and hosting values against the real VPS and Anthropic bills.
- BLOCKER[security]: review the two definer functions added for spend (`spend_month_total`, the posting-safe `job_posting` delete) for argument injection and return shape; confirm that `/v1/controls` turning Operator-only in D leaks no global figure to invitees through `GET /me/spend`, E3 or banners (S4); confirm slice 7's pending security review does not change the ledger shape this design extends.
- RESOLVED (r3, owner 2026-10-21): BLOCKER[product-manager] on evidence files. The owner chose names only (PRD D14). Slice G exports evidence file names and deletes them with `submission_event`; no evidence storage is added.

(r2, history) The r2 blocker list follows.

(r2) All four architect blockers in `prd.r2.md` are resolved above: slice plan rewrite (Slice plan, Migration), fail-closed and Operator continuity (Fail closed before conversion, Worker job scoping), outbox fit to the bands (Notifications), classifier conversion and A0 label set (Work-authorization answers). The Designer's UI-API items and the Gherkin writer's two questions are answered in "API fields the dashboard needs" and Notifications.

- RESOLVED (r3, owner 2026-10-21, PRD D14: names only). (r2) BLOCKER[product-manager]: PRD AC 1 ("files from before the migration belong to the owner"), AC 12 ("submission evidence files go in the ZIP") and Open question 3 assume evidence files persist. They do not: they live on the browser's tmpfs (`docker-compose.yml` browser `/work/out`) and vanish on restart. This design keeps that and exports the file names only. Decide whether to accept this or to add persistent evidence storage (new volume, copy out of the browser, retention per ADR 0008). Not blocking A0 to F; blocking G's export scope.
- BLOCKER[devops]: before A1 deploys, a verified Postgres backup and file-root snapshot; deploy order `migrate` (with `CANDIDATE_GOOGLE_SUB` once) → `storage:migrate` (A2 ships the command, so A1 deploys with storage unchanged and A2's deploy runs the move) → remove `CANDIDATE_GOOGLE_SUB`, `RESUME_STORAGE_DIR`, `DOCUMENT_STORAGE_DIR` → start api and worker. Confirm the browser per-second rate for D. Confirm the Gmail daily limit and the 300 alert. Required ordering, not a design gap.
- RESOLVED (r2 alignment pass, design-spec.r2.md:13): BLOCKER[designer]: the design spec names `/v1/activation*` and a refusal on `/v1/existing-applications`. Neither applies: there is no activation route (gate state is in `/v1/submission/status`), existing applications work for invitees from C, and the refusal code is `feature_not_yet_available`. Drop the step 6 locked variant and map `C-PRE-E-5` to that code. Small copy update, not blocking A0 to B.
- BLOCKER[gherkin-spec-writer]: align with this doc: refusal code `feature_not_yet_available` (409); `wat_day` columns renamed to local-day names; a manual global pause sends no email (band 1 covers the global cost pause only); `auth_failed` and `connection_failed` attempts do not count toward the 400; the A0 work-label set definition. `dropped` and existing applications from C already match.

Non-blocking: Gmail's limit is unverified; ECOWAS joins `regions.ts` as a classifier-only alias.

### TL;DR for downstream agents

(r3) Slice 7 is built single-Candidate and merges first (D10), so the tenancy migration is `0011` and also re-keys `outcome`, makes `spend_entry` a mixed table (AI and browser rows the owner's, hosting, discovery and email shared) and leaves `spend_month` and the pause columns installation-wide. Before slice D, the spend controls are Operator-only, invitee drafting is metered against the one built ceiling, and invitee postings wait (confirmed by PRD D13, r3, owner 2026-10-21). Evidence is names only (PRD D14, r3, owner 2026-10-21). Slice D converts the built ledger: same entries and row lock, plus per-Candidate ceilings (USD 5; the Operator follows the global ceiling, confirmed by PRD D12, r3, owner 2026-10-21), cost pauses, form-agent caps, own and Operator pauses through `automationAllowed`/`paidAllowed`, and the D11 cutover, in which no entry moves, the current WAT month ends at 00:00 UTC, a raise and a cost pause last to that instant, and one audit row records it. **Backend:** pass `spendScope` on every gateway call. **DevOps:** stop the worker for `0011`; avoid month-end hours for `0012`. **Security:** review the two new definer functions and S4 after D. The full r2 TL;DR is in `architecture.r2.md`.
