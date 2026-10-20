# EPIC-0002 Architecture: multi-Candidate tenancy and onboarding

### Core technical problem

Retrofitting tenant isolation into a working single-Candidate system without changing the owner's results. Eve's schema (`apps/api/src/db/schema.ts`, 21 tables) assumes one Candidate: seven singleton tables, global unique keys on answers and requisitions, a `job_posting` row that mixes shared posting facts with one Candidate's verdict, and rule code with the owner's values compiled in (`eligibility.ts` Nigeria regexes, `locations.ts` excluded countries, `pay.ts` USD 2,000 floor, `ranking.ts` tiers). The hard part is making every query, job, file and AI prompt carry exactly one Candidate, in a way a missed predicate cannot break, while proving with a frozen golden set that the owner's verdicts and ranking are byte-identical after their values move into Job Preferences. Concurrent spend reservation, per-zone caps and email limits are plumbing on top of that.

### Architecture decision

Keep the modular monolith from ADR 0004: one NestJS api, one worker, one Postgres, pg-boss, Docker Compose on the existing VPS. Tenancy is a shared-schema, `candidate_id`-per-row model with Postgres row-level security enforcing a transaction-local `eve.candidate_id` setting, under explicit app-level scoping. Ruled out: separate deployments or databases per Candidate (10 stacks on one VPS, shared posting extraction and the global ledger become cross-database), schema-per-tenant (N migration runs, cross-schema joins for shared facts), and app-only scoping (one forgotten `where` leaks a resume). At ≤10 Candidates on one box the cost of RLS is a session setting per transaction; its benefit is that isolation is a database property tests can enumerate.

### System context diagram

```
  Operator (also a Candidate)        Invitee Candidates (≤9)
          │  browser                          │  browser
          ▼                                   ▼
 ┌─────────────────────── VPS (Docker Compose) ────────────────────────┐
 │  Dashboard (Vite SPA, static)                                        │
 │      │ HTTPS, session cookie + CSRF                                  │
 │      ▼                                                               │
 │  api (NestJS/Fastify)                                                │
 │   ├─ auth: OIDC, invite decision, sessions → candidate_id, role      │
 │   ├─ operator console (OperatorGuard → 404 for others; definer fns)  │
 │   ├─ candidate modules (onboarding, preferences, profile, answers,   │
 │   │   postings, applications, export, delete) — CandidateTx only     │
 │   └─ TenantDatabase.forCandidate(id) → set_config('eve.candidate_id')│
 │                                                                      │
 │  worker (NestJS + pg-boss)                                           │
 │   ├─ shared jobs: discovery.fetch, posting.extract                   │
 │   ├─ CandidateJobRunner: candidate.evaluate/documents/submit/        │
 │   │   daily-summary/export/delete/stop  (payload.candidateId)        │
 │   ├─ spend reserve/settle (SQL fns, row locks)                       │
 │   └─ Mailer (400/24h advisory-locked log)                            │
 │                                                                      │
 │  Postgres: shared tables │ RLS tables (candidate_id) │ pgboss        │
 │  /data/candidates/<candidate_id>/{resumes,documents,exports,...}     │
 └───────┬──────────────┬────────────────┬──────────────┬──────────────┘
         ▼              ▼                ▼              ▼
   Google OIDC    Anthropic (via     Gmail SMTP     Job boards / ATS
                  model gateway,     (Operator's    (shared fetch)
                  Operator's key)    account)
```
Boundaries: shared posting facts vs per-Candidate evaluation; identity/Operator code vs Candidate code (different DB handles); api vs worker share only Postgres and the file root.

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Data store | Single Postgres, shared schema, `candidate_id` on every Candidate-data table | ≤10 tenants; shared facts and global ledger need joins | Hard |
| Isolation enforcement | RLS on transaction-local `eve.candidate_id` + app scoping + catalog and 404-registry tests | Fails closed; testable by enumeration; runtime role already `nobypassrls` and non-owner | Hard |
| Cross-Candidate response | 404 identical to unknown ID | RLS makes rows invisible; no existence oracle | Easy |
| Auth | Google OIDC unchanged; invite allowlist by verified email on first sign-in, then bind to `sub` | No new IdP, no invite tokens, email change cannot hijack | Hard (bound subs) |
| Roles | `operator` / `candidate` column, one Operator; OperatorGuard returns 404 | Smallest model that meets AC 7 | Easy |
| Sync vs async | Same as today: HTTP sync, all automation via pg-boss; Candidate jobs carry `candidateId` | Existing pattern; one runner enforces scoping | Easy |
| Posting facts | Extracted once per shared posting, evaluation per Candidate | Cost; facts contain no Candidate data | Hard (table split) |
| Rules config | Pure rule functions over `EvaluationPreferences`; golden snapshot for owner | No Candidate values in code; regression-proof | Medium |
| Spend | Global + per-Candidate month counters, reserve/settle SQL functions with fixed lock order | Concurrency-safe in Postgres; no new infra | Medium |
| Daily cap | Derived count by stored `local_day`, checked under per-Candidate row lock | Correct across zones and zone changes | Easy |
| Email | Operator Gmail SMTP, 400/24h via advisory-locked send log, minimal invitee templates | Reuses EPIC-0001 transport; under reported (unverified) ~500/day limit | Easy |
| Files | `/data/candidates/<id>/<area>/<server-name>`, DB lookup before path | Deletion = one `rm -r`; no path guessing | Medium |
| Caching | None beyond memoised compiled location regexes per country set | Load is tiny; caches are an isolation risk | Easy |
| Deployment unit | Unchanged modular monolith (api + worker containers) | ADR 0004 | Easy |

### Data flow

**1. Invite → first sign-in → onboarding.** Operator `POST /operator/invites {email}` → seat check (`count active candidates + pending invites < seat_setting.limit`) and duplicate check in one transaction → `invite` row, audit row → console shows dashboard URL. Invitee signs in with Google → callback verifies ID token → `decide()` finds no Candidate for `sub`, verified email matches a pending unexpired invite → transaction: lock invite, insert `candidate(sub, email, role candidate)`, consume invite, insert `onboarding_progress(step 1)`, insert `dashboard_session(candidate_id)` → SPA reads `/me` → wizard. Each step `PUT /me/onboarding/<step>` writes its rows through `forCandidate` and advances `onboarding_progress`; step 2 writes `ai_terms_approval(candidate_id, terms_version)`; step 3 writes `job_preferences` + history row. Until step 7 completes, `CandidateJobRunner` skips this Candidate.

**2. Discovery → shared extraction → per-Candidate evaluation.** Cron `discovery.fetch` reads the union of enabled sources → upserts `job_posting` (facts, unique on URL + requisition) → `posting.extract` reserves shared spend, calls the model with posting text only (under the Operator's terms record), stores facts on `job_posting` → fan-out `candidate.evaluate {candidateId, postingId}` per eligible Candidate → runner opens `forCandidate` → reads `job_preferences`, approved Career Profile, FX table → pure rules produce Eligibility → if eligible, reserve Candidate spend, Match against that Candidate's Profile → write `candidate_posting`, `eligibility_result`, `match_evidence` (all with `candidate_id`) → rank with the Candidate's tiers.

**3. Paid action under ceilings → submission under cap → notification.** `candidate.documents` → `reserve(candidate, est)`; on `candidate_ceiling` set Candidate cost pause + email; on `global_ceiling` set global cost pause + email all → model gateway call with the reservation → `settle(actual)` → files to `/data/candidates/<id>/documents/`. `candidate.submit` → lock `candidate_control` → count today's automatic submissions by `local_day` in the Candidate's zone → below cap and gate passed → submit (ADR 0005/0008) → write Application with `local_day` → `Mailer.send(candidate, template by role)` → advisory lock, 24h count < 400 → SMTP send or `dropped`.

### Tenancy and isolation enforcement

**Decision: `candidate_id` on every Candidate-data table, enforced twice: explicit app-level scoping in every repository query, and Postgres row-level security (RLS) keyed by a per-transaction setting.** RLS is the enforcement; app scoping is what makes queries use indexes and read clearly. Either alone fails open on one bug; together a missed `where candidate_id = ?` returns no rows (and therefore 404) instead of another Candidate's row.

Why RLS is cheap here (checked in code):
- `apps/api/src/db/database-roles.ts:111` already creates both roles `nobypassrls`, and the runtime role is not the table owner (owner role runs migrations, `grantDatabaseAccess` gives runtime DML only). Postgres applies RLS policies to non-owner roles without `FORCE`, so the api and worker are subject to policies and migrations (owner) are not. No role changes are needed beyond what is listed below.
- `schema.ts` has 21 tables and only 4 repository transactions today (`discovery.repository.ts:205`, `documents.repository.ts:123,147`, `career-profile.repository.ts:38`), so routing all Candidate queries through one transaction helper is a contained change now and an expensive one after EPIC-0001 slices 5 to 7 add submission tables.

Rejected: app-level scoping only. It depends on every future query remembering a predicate; AC 6 asks for enforcement, not convention. Rejected: schema-per-Candidate or database-per-Candidate. Shared posting facts, the shared catalog and the global ledger need cross-tenant joins, and 10 schemas means 10 migration runs.

**Mechanism**
1. Every Candidate-data table gets `candidate_id uuid not null references candidate(id)`, a leading index, and:
   ```sql
   alter table t enable row level security;
   create policy t_candidate on t
     using (candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid)
     with check (candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid);
   ```
   An unset setting yields `null`, which matches nothing. Fail closed.
2. One helper, `TenantDatabase.forCandidate(candidateId, fn)`, opens a Kysely transaction, runs `select set_config('eve.candidate_id', $1, true)` (transaction-local, so a pooled connection never leaks the value), and passes the scoped `trx` to `fn`. Repositories for Candidate data accept only this scoped handle (a branded type `CandidateTx`), never the raw `DATABASE` Kysely. An ESLint `no-restricted-imports` rule forbids importing `DATABASE` outside `db/`, the shared-data repositories and the Operator module.
3. The api resolves `candidateId` from the session (`AuthGuard` → `CurrentCandidate` decorator). The worker resolves it from the job payload (see Worker job scoping). There is no third source.
4. Singleton tables (`candidate_setting`, `control_state` pause fields, `candidate_contact`, `employer_list_state`, `ai_provider_approval` approval part, `preferred_net_pay`, `gross_salary_answer`) become keyed by `candidate_id` (primary key `candidate_id` or `(candidate_id, kind)`). Global uniqueness constraints become per-Candidate: `approved_answer (candidate_id, answer_key)`, `application (candidate_id, application_url, requisition_id)`, the partial "one draft / one approved / one drafting" indexes gain `candidate_id`, `career_profile_version` primary key becomes `(candidate_id, version)`.

**Table classification**

| Class | Tables (existing + new) | RLS |
|---|---|---|
| Candidate data | resume_upload, career_profile_version, approved_answer, gross_salary_answer, preferred_net_pay, candidate_contact, candidate_setting → folded into job_preferences, job_preferences (+ job_preferences_history), candidate_posting (new, see below), eligibility_result, match_evidence, application, tailored_document, ai_call (Candidate-attributed rows), candidate_control (pause, cost pause), activation_gate, onboarding_progress, consent_acceptance, ai_terms_approval, candidate_job_source, existing_application, data_export, spend_entry (Candidate kind) | yes |
| Shared | job_posting (facts only), employer_board (catalog), remote_board, fx_rate, ai_terms_record, control_state (global pause), spend_global_month, email_send_log, invite, seat_setting | no; runtime role reads; writes only from Operator or shared-extraction code paths |
| Identity / audit | candidate, dashboard_session, sign_in_attempt, operator_audit_log | no RLS; accessed only by auth and Operator modules |

**Shared posting split.** `job_posting` today mixes posting facts (`structured`, `posting_text`, title, company, role_family) with Candidate outcomes (`status`, `skip_reason`, `evaluated_at`). Split: `job_posting` keeps facts and stays unique on `(application_url, requisition_id)`; a new `candidate_posting (candidate_id, job_posting_id, origin, status, skip_reason, skip_detail, discovered_at, evaluated_at)` holds per-Candidate state, unique on `(candidate_id, job_posting_id)`. `eligibility_result` and `match_evidence` re-key to `(candidate_id, job_posting_id)`. `role_family` classification is a posting fact (shared); the tier is read from preferences at ranking time. A pasted link creates or reuses the shared posting and creates a `candidate_posting` with `origin = pasted_link` for that Candidate only.

**Operator console reads** cross Candidates, so they never use `forCandidate`. They call owner-defined `security definer` SQL functions (`operator_candidate_summary()`, `operator_month_counts(month)`) that return only the metadata columns of PRD AC 7. The runtime role gets `execute` on those functions and nothing else that bypasses RLS. The console's response DTOs are a closed schema; a test asserts no other keys.

**Proof (tests that fail the build)**
- *Catalog test*: query `pg_class`/`pg_policy` after migrations; every table with a `candidate_id` column must have `relrowsecurity = true` and a policy named `<table>_candidate`. A new table without a policy fails CI.
- *Endpoint 404 registry*: an e2e test enumerates Nest's route table at boot. Each authenticated route must be registered in `cross-candidate.cases.ts` with a fixture that creates the resource as Candidate B and requests it as Candidate A, asserting 404 and a body identical to the not-found body for a random UUID. An unregistered route fails the test. Operator routes are asserted 404 for a non-Operator.
- *Fail-closed test*: a repository call through a raw transaction without `set_config` returns zero rows for every RLS table.
- *Not-found mapping*: repositories return `null` for missing rows; controllers map `null` to `NotFoundException`. Cross-Candidate never produces 403, because RLS makes the row invisible.

### Migration of the owner

**Database migration `0006-multi-candidate.ts`** (one Kysely migration = one transaction, run by the owner role via `migrate-and-grant.ts`):
1. Create `candidate (id uuid pk, email citext, google_sub text unique null, role text check in ('operator','candidate'), state text check in ('active','revoked'), time_zone text, created_at, revoked_at)`.
2. Insert the owner with `role = 'operator'`, `google_sub` = the value of `CANDIDATE_GOOGLE_SUB`, passed to the migration as a parameter by `migrate.cli.ts` (the migration fails if it is absent and any Candidate data exists, so it can never create an unbound owner).
3. For each Candidate-data table: add `candidate_id` nullable, `update ... set candidate_id = <owner>`, set `not null`, add FK and index, swap global unique indexes for per-Candidate ones, enable RLS and create the policy. Convert singletons to `candidate_id` keys.
4. Split `job_posting` into shared facts + `candidate_posting` (copy status columns for the owner).
5. Create `job_preferences` for the owner from the values in PRD AC 1 (see below), `onboarding_progress` marked complete, consent acceptance recorded as "migrated owner", AI terms record created from the current `ai_provider_approval` row and an owner approval of that version.
6. Seed the global ledger month and move existing `ai_call` rows into `spend_entry` attribution (Candidate kind for resume/match/documents; shared kind for posting extraction) so this month's totals are unchanged.
7. Insert a `migration_marker('multi_candidate')` row. Any failure rolls back everything; `main.api.ts` and `main.worker.ts` refuse to start unless the marker exists and the schema version matches (existing migrator check extended).

**`CANDIDATE_GOOGLE_SUB` retirement.** After the marker exists, `env.ts` fails validation if `CANDIDATE_GOOGLE_SUB` is set, with the message "CANDIDATE_GOOGLE_SUB must be removed after the multi-candidate migration". Before the marker, only `migrate.cli.ts` reads it. A new host-only CLI `pnpm --filter api operator:rebind-sub <google-sub>` (runs as the owner DB role, like `provision-roles.cli.ts`) replaces the ADR 0007 recovery; no HTTP route exists for it.

**Files.** A separate, idempotent step `storage:migrate` (host CLI run by the deploy script before the api starts) moves each file to the per-Candidate layout (see File storage layout), verifies SHA-256 against the DB row, then records completion. It runs after the DB transaction commits because file moves are not transactional; it copies first, verifies, updates nothing in the DB (storage names stay the same, only the directory changes), and deletes originals only after every copy verifies. Boot refuses if the step has not completed.

**Moving hardcoded rules into Job Preferences.** Rule code becomes pure functions of `(posting facts, structured fields, preferences, rates, date)`. Concrete changes:

| Today | Becomes |
|---|---|
| `eligibility.ts:88-97` `NIGERIA`, `NIGERIA_REFUSED`, `NIGERIA_NEGATION`, `NIGERIA_INCLUSION` regexes | Built per evaluation from the home country's names and cities in the supported-country table (extends `locations.ts` `PLACES`), plus each work-authorized country for the inclusion test. Compiled patterns are memoised by country set. |
| `locations.ts:2` `EXCLUDED_RELOCATION_COUNTRIES`, `isExcludedCountry` | `preferences.excludedRelocationCountries.includes(country)` |
| `pay.ts:5` `PAY_FLOOR_MONTHLY_USD_CENTS` | `preferences.payFloor` (amount, currency, period); comparison converts the posting max through USD to the floor's currency and period with the same FX table |
| `evaluation_setting.hours_cutoff/hours_time_zone` (`discovery.repository.ts:257`) | `preferences.latestWorkHour`, `preferences.timeZone`; `evaluation_setting` keeps only the shared `match_threshold` |
| `industry.ts:9` `EXCLUDED_BUSINESS` | A catalog `INDUSTRY_KEYWORDS: Record<IndustryKey, RegExp[]>` in code; the rule tests only the keys in `preferences.excludedIndustries` |
| `ranking.ts:10` `TIER` | `preferences.roleFamilyTiers`; `excluded` families produce skip reason "excluded role family" |
| Sponsorship always required for relocation | Not applicable when the destination is work-authorized or `sponsorshipNeeded = false` |
| (new) seniority, employment type rules | Not applicable when all values accepted, so the owner gains no new labels |

`EligibilityInput.settings: HoursSettings` is replaced by `preferences: EvaluationPreferences`, a narrow read-only type containing only rule inputs (no Candidate ID, no names), so a rule cannot reach other data.

**Regression proof (AC 1.4, gate for the slice).**
- Before any rule refactor, a *golden capture* commit adds `discovery/rules/__golden__/owner-regression.spec.ts`: ≥30 fixture postings (taken from existing `eligibility.spec.ts`, `boundaries.spec.ts`, `relocation.spec.ts`, `posting-verdict.spec.ts` cases plus new ones so every AC 4 outcome per rule appears at least once) run through the *current* code; verdicts, Unverified labels, Match results, role family and `rankPostings` order are written to a checked-in JSON snapshot.
- After the refactor, the same spec runs with `OWNER_PREFERENCES` (the migrated values) and must equal the snapshot byte for byte. The snapshot file is review-protected: changing it requires a separate commit explaining why.
- Existing rule specs keep their hardcoded "Nigeria / 23:00" inputs by passing `OWNER_PREFERENCES`; they must pass unchanged.
- A two-Candidate test (AC 5 last item) evaluates one posting under owner preferences and opposite preferences and asserts opposite verdicts.
- A migration test runs `0006` against a database seeded at schema `0005` with fixture rows in every table and asserts: every row has the owner's `candidate_id`, counts unchanged, preferences equal PRD AC 1, rollback on injected failure leaves `0005` schema intact.

### Auth: invites, allowlist, Operator role

Google OIDC with PKCE, `openid email`, and the existing session cookie + CSRF design (`auth.guard.ts`, `session.service.ts`) stay. What changes is the decision and what a session points at.

**Tables.** `invite (id, email citext, state pending|consumed|revoked, expires_at, created_by, consumed_by_candidate_id, created_at)` with a partial unique index on `email where state = 'pending'`. `seat_setting (singleton, limit int check 1..10 default 5)`. `dashboard_session` gains `candidate_id not null` (FK, cascade delete); `google_sub` stays for audit.

**Decision function** (`sign-in-decision.ts` replaces `decideSignIn(identity, boundSub)` with a pure function over looked-up rows):
```
decide(identity, candidateBySub, pendingInviteByEmail, now):
  candidateBySub exists and state = active   → accepted(candidateId)        # email ignored (AC 2.5)
  candidateBySub exists and state = revoked  → refused
  emailVerified and invite pending and now < expires_at
      and no candidate holds this sub         → accept-invite(inviteId)
  otherwise                                   → refused(displayEmail only if verified)
```
(r1, D3, D4) The decision now returns a specific refusal reason and handles restore:
```
decide(identity, candidateBySub, inviteByEmail, candidateByEmail, now):
  !emailVerified and no candidateBySub            → refused(unverified_email)   # email never shown
  candidateBySub active                           → accepted(candidateId)
  candidateBySub revoked and pending invite for candidate.email
                                                  → restore(candidateId, inviteId)
  candidateBySub revoked                          → refused(revoked)
  invite pending, unexpired, email matches:
      invite.restore_candidate_id set             → refused(email_mismatch)     # different sub; invite stays pending
      otherwise                                   → accept-invite(inviteId)
  invite for email exists but expired             → refused(invite_expired)
  revoked candidate holds this email, other sub   → refused(email_mismatch)
  otherwise                                       → refused(not_invited)
```
An invite created for the email of a revoked, undeleted Candidate records `restore_candidate_id`. `restore` (one transaction): lock invite, check `candidate.google_sub = identity.sub`, set `candidate.state = active`, consume invite, start session. Data, preferences, approvals and `onboarding_progress` are untouched. The Candidate's own and Operator pauses set at revocation stay set (revocation sets the Operator pause), so queued tickets do not submit until lifted (PRD r1 AC 2). Seats: a revoked Candidate holds no seat; the restore invite counts as a pending invite. Expiry is `now() >= expires_at` (exactly 14 days is expired).

`accept-invite` runs in one transaction in `SignInService.complete`: `select ... for update` the invite, re-check state and expiry, insert `candidate` with the `sub`, mark the invite consumed, insert `onboarding_progress` at step 1, start the session. The seat check runs at invite creation (seats = active Candidates + pending invites), not at acceptance, so acceptance cannot fail on seats. A second account with the same email cannot sign in because the invite is consumed and its `sub` is not bound (AC 2.5). Refusals log the reason code only, never tokens or the email.

**Session → Candidate.** `SessionService.resume` joins `candidate` and returns `{ candidateId, role, csrfToken }`; a revoked Candidate's sessions resolve as `missing`. `AuthGuard` sets `request.dashboardSession.candidateId`; a `@CurrentCandidate()` decorator is the only way controllers get it. Revocation deletes the Candidate's sessions in the same transaction and enqueues a `candidate.stop` job (see Worker job scoping), so both AC 2.8 one-minute bounds hold without polling. (r1, A1, G5) Revocation also sets the Operator pause, marks the Candidate's queued `email_outbox` rows `discarded`, and leaves `submission_ticket` rows `queued`. Running AI calls finish and store results; `CandidateJobRunner` refuses to start new work for a revoked Candidate.

**Operator role.** `candidate.role` is `operator` for exactly one row (partial unique index `where role = 'operator'`). An `@OperatorOnly()` decorator plus `OperatorGuard` returns 404 (not 403) for non-Operators, so console routes are indistinguishable from unknown routes. The Operator cannot revoke or delete themselves: enforced in the service and by a check in the deletion SQL function.

**Config (`config/env.ts`).** Remove `CANDIDATE_GOOGLE_SUB` from the runtime schema and `AppConfig.candidateGoogleSub`; add the post-migration refusal described in Migration. Add `OPERATOR_GMAIL_ADDRESS` (already implied by SMTP config) and `EMAIL_DAILY_LIMIT` default 400, max 450. No invite secret is needed: the invite is an allowlist row, not a link token, and the shared URL is the plain dashboard URL (AC 2.7).

This supersedes ADR 0007 (see `docs/adr/0010-invite-allowlist-google-auth.md`).

### API fields the dashboard needs (r1, UI-API)

Field names are indicative; the Backend Engineer fixes exact names in the API contract. All are read-scoped to the session's Candidate unless marked Operator.

| Need | Endpoint | Fields |
|---|---|---|
| Sign-in refusal reason (D4) | redirect to `/signed-out?reason=` from `/auth/callback` | `reason: not_invited \| invite_expired \| email_mismatch \| revoked \| unverified_email \| cancelled \| failed`; `email` present only when Google says verified and never for `unverified_email`. Reason is an enum code in the URL, not text, and carries no token. |
| Who am I | `GET /me` | `candidateId`, `email`, `isOperator: boolean`, `state: active`, `onboarding: { complete: boolean, currentStep: 1..7 }`, `consent: { currentVersion, acceptedVersion \| null, mustAccept: boolean }`, `aiTerms: { currentVersion \| null, approvedVersion \| null, state: approved \| lapsed \| never_approved \| none_recorded }`, `preferencesVersion` |
| Wizard step states | `GET /me/onboarding` | `steps: [{ step: 1..7, key, state: locked \| available \| completed \| skipped, skippable: boolean, completedAt \| null, skippedAt \| null }]`, `endedAt \| null`. Steps 1–4 are never `skipped`; `skippable` true only for 5–7. `POST /me/onboarding/{step}/skip` (5–7 only; 409 otherwise). |
| Pauses that apply, who lifts each (O6/P4) | `GET /me/automation` | `running: boolean`, `pauses: [{ kind: own \| operator \| consent \| candidate_cost \| global \| global_cost, since, liftableBy: candidate \| operator \| accept_consent \| month_reset_or_operator }]`, `costPauseResumesAt` (next 00:00 UTC, D5), `ownSpend: { monthToDateCents, ceilingCents }` (never global totals, S4) |
| Terms diff view | `GET /me/ai-terms` | `current: TermsRecord`, `approved: TermsRecord \| null` where `TermsRecord = { version, provider, checkedOn, trainingLine, retentionLine, whatsSentLine, recordedAt }`; the client diffs field by field. Old versions are immutable rows in `ai_terms_record`, so the diff is always reproducible. Same shape for consent: `GET /me/consent` → `{ current: { version, text }, accepted: { version, text, acceptedAt } \| null }`. |
| Export status | `POST /me/exports` → `{ id }`; `GET /me/exports/{id}` | `state: queued \| building \| ready \| failed \| expired`, `requestedAt`, `readyAt \| null`, `expiresAt \| null`, `byteSize \| null`, `downloadPath \| null` (present only when `ready`). One active export per Candidate (409 with the existing id). |
| Preferences versioning | `GET/PUT /me/preferences` | Response includes `version`. `PUT` requires `baseVersion`; mismatch → 409 `preferences_stale` (see Preferences versioning). |
| Dropped-email notice (N1) | in `GET /me` | `emailShortfall: { count, byKind: { kind: count } } \| null`; `POST /me/email-shortfall/dismiss` |
| Operator console (Operator only, 404 for others) | `GET /operator/candidates`, `GET /operator/email-budget` | Per Candidate: AC 7.2 fields plus `aiTermsState`, invite `createdAt/expiresAt/acceptedAt/revokedAt` (O5), `queuedSubmissions` (count), `pauses` (kinds only). Email: `rolling24hSent`, `droppedByBand: {1,2,3,4}`. No career fields; closed DTO schema test. |

Errors use the existing `ApiException` code set; new codes: `preferences_stale`, `step_not_skippable`, `consent_required` (any Candidate route except `/me`, consent, export, deletion and sign-out returns 409 `consent_required` while `mustAccept`), `timezone_change_rate_limited`, `export_in_progress`.

### Preferences versioning (r1, P1-pref, P5-pref)

`job_preferences (candidate_id pk, version int, ...current values)` plus immutable `job_preferences_version (candidate_id, version, values jsonb, saved_at)`. `PUT /me/preferences {baseVersion, ...}` runs `update job_preferences set ..., version = version + 1 where candidate_id = $c and version = $baseVersion`; zero rows updated → 409 `preferences_stale` with the current version, nothing merged. The same transaction inserts the version row. Each `candidate.evaluate` run reads one version at its start (snapshot passed to the pure rules); `eligibility_result`, `candidate_posting` (ranking) and `application` store `preferences_version`. Before each submission attempt, the dispatcher re-runs Eligibility for that ticket against the current version (AC 4.17); a newly violated rule moves the ticket to `held` with the reason.

### Region table (r1, E1)

The region-to-country table lives in backend code at `apps/api/src/discovery/rules/regions.ts`, next to the supported-country table in `locations.ts`, as `REGIONS: Readonly<Record<RegionName, readonly CountryCode[]>>` with ISO 3166-1 alpha-2 members exactly as PRD r1 AC 5 lists, plus alias spellings (e.g. "EMEA", "Europe, Middle East and Africa"). It is not a database table: it changes only with code review, and the golden test pins it. Names not in the table are not regions (location Unverified). Explicit home-country exclusion is evaluated before region inclusion.

### Spend ledger and ceilings

Today there is no ledger: `ai_call` meters tokens (`ai-call.repository.ts:21`) and `control_state.cost_paused` is a flag read by `posting-evaluator.ts:43`. EPIC-0002 builds the ledger once, multi-Candidate from the start.

**Tables**
- `spend_month (month date pk, global_ceiling_cents, raised_ceiling_cents null, reserved_cents, settled_cents)` — one row per UTC month; the global counter. Shared, no RLS, written only through the functions below.
- `candidate_spend_month (candidate_id, month, ceiling_cents, reserved_cents, settled_cents, pk (candidate_id, month))` — per-Candidate counter. RLS for reads; writes through the functions.
- `spend_entry (id, month, kind candidate|shared, candidate_id null, purpose, estimate_cents, actual_cents null, state reserved|settled|released, ai_call_id null, created_at, settled_at)` — the ledger line. `candidate_id` null for shared; on deletion it is set to null and `deleted_candidate = true` (AC 12.2), so totals stay correct.

**Reservation protocol (safe under concurrent jobs).** Every paid action calls `reserve(kind, candidateId, purpose, estimateCents)` before spending and `settle(entryId, actualCents)` or `release(entryId)` after. `reserve` is one owner-defined SQL function (`security definer`, called by the runtime role) running:
```sql
-- lock order is fixed: global row first, then candidate row → no deadlocks
select * from spend_month where month = $m for update;
select * from candidate_spend_month where candidate_id = $c and month = $m for update;  -- candidate kind only
if global.reserved + global.settled + $est > effective_global_ceiling → raise 'global_ceiling'
if cand.reserved + cand.settled + $est > cand.ceiling              → raise 'candidate_ceiling'
update both counters reserved += $est; insert spend_entry(state reserved)
```
`settle` moves the entry's estimate out of `reserved` and adds `actual` to `settled` under the same lock order. Row locks serialise concurrent reservations for the same month and Candidate, so two jobs cannot both see headroom that only one fits in. Overshoot is bounded by one action's `actual − estimate` (AC 9.7). Shared costs (hosting accrual, board fetching, shared extraction, email) reserve against the global row only.

**On refusal.** `global_ceiling` sets `control_state.cost_paused` (global) and emits one `spend.paused` notification per affected Candidate plus the Operator, deduplicated per month. `candidate_ceiling` sets `candidate_control.cost_paused` for that Candidate only and notifies them. Both clear automatically on the 1st (UTC) via a scheduled job, or when the Operator raises the ceiling. Every paid code path (resume drafting, Match, documents, form filling, browser time, extraction) must take a `SpendReservation` argument; the model gateway (ADR 0006) refuses to call the provider without one, so an unmetered call is a type error, not a convention.

**Stale reservations.** A reservation older than 30 minutes with no settle is released by a sweeper job and logged; the AI call row (if any) is reconciled into `settled` from its token counts.

**Test.** A concurrency test fires N parallel `reserve` calls across 3 Candidates against real Postgres and asserts neither counter exceeds its ceiling, and that totals equal the sum of settled entries.

Recorded in `docs/adr/0011-per-candidate-spend-ledger.md` (amends ADR 0004's single-Candidate cost assumption).

### Daily cap, notifications, export and deletion

**Daily cap (per Candidate, own time zone).** The cap counter is derived, not stored: `count(*) from application where candidate_id = $c and submitted_automatically and local_day = $d`, where `local_day date` is written at submission time as `(submitted_at at time zone preferences.time_zone)::date`. Storing the local day at write time means a later time-zone change does not rewrite history; "today" is computed with the Candidate's current zone. The submission job checks the cap inside the same `forCandidate` transaction that marks the Application `submitting`, after `select ... for update` on `candidate_control` (the per-Candidate row), so two submissions for one Candidate cannot both pass the check.

(r1, P3) **Cap day on a mid-day time zone change.** Each automatic submission stores `local_day` and `local_day_zone` once, at the moment it is counted, and they are never recomputed. Every later cap check computes `today = (now() at time zone current_preferences.time_zone)::date` and counts rows with `local_day = today`, whatever zone they were counted in. Consequences, accepted and tested: moving east (Lagos → Nairobi) at 23:30 Lagos makes "today" the next date in Nairobi, so the Candidate gets a fresh cap; moving west can make "today" equal to the day just counted, so earlier submissions still count. At most one extra cap's worth can be gained per zone change, and preference saves are rate-limited to one time-zone change per 24 hours to stop repeated gaming (refused with "You can change your time zone once a day"). Gherkin cases: east move, west move, change with zero submissions, change at local midnight.

(r1, P1) **Fair submission ordering, mechanically.** There is no pg-boss queue for submissions. Candidate state lives in tables, and one dispatcher picks the next submission:
- `submission_ticket (candidate_id, application_id, enqueued_at, state queued|running|done|held)` with RLS, one row per Application ready to submit.
- `candidate_control.last_served_at timestamptz null` per Candidate.
- A single worker loop (`submission.dispatch`, pg-boss `singleton` queue, one active job, re-enqueued every 30 s and after each submission finishes) runs one owner-defined function `next_submission()` under `pg_advisory_xact_lock(hashtext('submission'))`:
  1. Candidate set = active Candidates with at least one `queued` ticket, onboarding complete, Activation Gate passed, no pause of any kind applying (global, cost, own, Operator, consent), AI terms approved, and today's count (P3 rule) below their cap.
  2. Pick the Candidate with the oldest `last_served_at` (nulls first; tie broken by `candidate_id`).
  3. Within that Candidate, pick their ticket by their ranking (tier, Match coverage, discovery time) then `enqueued_at`.
  4. Mark it `running`, set `last_served_at = now()`, return `(candidate_id, application_id)`. The submission then runs through `CandidateJobRunner` with that `candidate_id`.
- Guarantee: a Candidate with queued, eligible work waits behind at most one submission from each other Candidate (the PRD's definition), because every other Candidate served after them moves behind them in `last_served_at` order.
- Per-Candidate cap: a Candidate at their cap drops out of step 1 until their local day rolls over; their tickets stay `queued` (carry-over per EPIC-0001) and they re-enter with their old `last_served_at`, so they are first in line, not penalised.
- Global throughput: one browser, serial. Throughput is `24h / mean submission duration` (about 150–300 a day at 5–10 min each), above the theoretical maximum of 10 Candidates × cap 5 = 50. There is no global daily submission cap; if demand ever exceeds capacity, round-robin degrades evenly (every Candidate falls behind by the same number of turns) and unserved tickets carry over. The console shows queue depth per Candidate (count only).
- A Candidate who becomes ineligible mid-turn (pause, revocation) keeps their ticket `queued`; a running submission past its submit click follows EPIC-0001 boot-recovery rules.
Test: three Candidates with 10, 1 and 1 queued tickets; the service order is A, B, C, A, A…; a fourth test caps A at 2 and asserts B and C are served before A's third. The daily summary is a per-Candidate scheduled job keyed `(candidate_id, local_day)` and fires after that Candidate's evaluation and submissions for the day are idle.

**Notifications.** Email is not built yet (EPIC-0001 later slice), so it is built per Candidate from the start:
- One `Mailer` module wraps Gmail SMTP with the Operator's app password (env only).
- Recipient is always `candidate.email` from the bound account; the API offers no recipient field.
- Two templates per event: `operator_detail` (EPIC-0001 content, used only when recipient Candidate is the Operator) and `invitee_minimal` (counts and a dashboard link, no company, role, requisition ID, Profile, answer or document; footer "sent through the Operator's Gmail account"). Template choice is by role in code; a test renders every invitee template with fixtures containing company and role and asserts none appear.
- **Rate cap: 400 per rolling 24h**, enforced by `email_send_log (id, candidate_id null, kind, band 1..4, sent_at, status sent|dropped|failed|discarded)` and a `send` function that, under `pg_advisory_xact_lock(hashtext('email'))`, counts `sent` in the last 24h before each send.
- (r1, N1) **Priority bands.** Each email kind maps to a band in code: 1 account and safety (deletion confirmation, cost-pause and global-pause notices, consent or AI-terms lapse, Operator 300/day alert); 2 Blocked Application; 3 Confirmed Submission; 4 daily summary. Admission: count < 360 → all bands; 360–389 → bands 1–2; 390–399 → band 1; ≥ 400 → none. A refused email is not queued; it is written `dropped` with band, Candidate ID and time, no content. Each Candidate's next sent daily summary opens with the dropped count by kind, read from their `dropped` rows since their last summary; `GET /me` exposes `emailShortfall` until dismissed. The console reads `rolling24hSent` and dropped counts by band. Crossing 300 sends one band-1 Operator alert per UTC day (deduplicated by a row keyed `(alert, date)`). Revocation and deletion mark that Candidate's unsent rows `discarded`. Sends are spaced at least 2 s apart. Gmail's consumer sending limit is *reportedly* about 500 recipients/day; this is **unverified** and Google may change it or apply a lower limit to new or app-password accounts. 400 leaves headroom; DevOps should confirm against the actual account and alert at 300/day. Email failures never touch Application state.
- Links are plain dashboard paths with no tokens; the target route's normal 404 check covers cross-Candidate opens.

**Export.** `POST /me/export` enqueues `candidate.export` (job carries `candidateId`). The job reads through `forCandidate`, writes `export.json` (Career Profile versions, answers, salary answers, preferences, contact, existing applications, Applications with Eligibility, Match evidence, Outcomes) and copies files into a ZIP under the Candidate's `exports/` directory, records `data_export (id, candidate_id, storage_name, expires_at = now + 24h)`, and a sweeper deletes expired exports. Download is `GET /me/export/:id`, 404 for others. The Operator cannot export (AC 12.1); a test asserts the export JSON for A contains no B fixture string.

(r1) **Export contents** add one JSON file per area for Job Source selections, consent acceptances, AI terms approvals, onboarding progress, Activation Gate state, preferences versions and audit entries about the Candidate, plus a `README.txt` naming each file.

(r1, X1) **Deletion, revised.** Supersedes the steps below where they differ:
1. Request (Candidate types their email, or the Operator types the revoked Candidate's email): one transaction revokes (if active), deletes sessions, sets `candidate.state = 'deleting'`, marks unsent email rows `discarded`, and inserts `deletion_job (id, notify_email, requested_at, requested_by candidate|operator, state, attempts)`. `deletion_job` has no `candidate_id` FK and no RLS. It holds only the address, the request time and the job ID, so it survives the cascade.
2. Job: cancel queued jobs and tickets, then `delete_candidate(id)`. That function nulls `candidate_id` and sets `deleted_candidate = true` on `spend_entry` and `operator_audit_log`, and limits audit values to console fields (they already are). It deletes the Candidate's minimal requisition records, outbox rows and every RLS row, then the `candidate` row, and removes `/data/candidates/<id>/`.
3. Send one band-1 confirmation to `deletion_job.notify_email`, saying who deleted the account. On success, null `notify_email`. On failure, retry with backoff for up to 24 h, then null it anyway and log the failure without the address.
A test asserts that after the job no row anywhere contains the email or the Candidate ID except `deleted_candidate` markers.

(r1, W2) **Consent version.** `consent_text (version, text, published_at)` is immutable. Publishing a new version makes `mustAccept` true for every non-Operator Candidate whose accepted version is older. The consent pause is derived, not stored: `CandidateJobRunner` and `next_submission()` treat `accepted_version < current_version` as a pause, so it applies the moment the version is published and lifts on acceptance with no extra write. While it applies, every Candidate route except `/me`, consent, export, deletion and sign-out returns 409 `consent_required`.

(r1, O6/P4) **Pauses.** `candidate_control` holds `own_paused`, `operator_paused` and `cost_paused`. Consent and the global pauses are derived as above. Lift endpoints check the owner: only the Candidate can clear `own_paused`, only the Operator can clear `operator_paused`, and cost pauses clear at 00:00 UTC (D5) or when the Operator raises a ceiling. Refused Operator actions are audited with the reason (O2).

**Deletion.** `POST /me/delete` (email typed to confirm) or Operator delete of a revoked Candidate:
1. One transaction: revoke (if active), delete sessions, set `candidate.state = 'deleting'`, enqueue `candidate.delete`.
2. The job cancels the Candidate's queued pg-boss jobs (by `candidate_id` in the payload index), then calls owner-defined `delete_candidate(id)`: nulls `spend_entry.candidate_id` and sets `deleted_candidate = true`, then deletes every Candidate-data row (all FKs to `candidate` are `on delete cascade`, triggered in step 4).
3. Removes `/data/candidates/<id>/` recursively.
4. Sends one confirmation email to the stored email captured before deletion, then deletes the `candidate` identity row. Seat freed.
A test deletes Candidate B and asserts zero rows with B's ID remain in every RLS table (driven by the same catalog query as the RLS test) and the directory is gone. Backups age out within 30 days (ADR 0004 unchanged).

### File storage layout

Replace the two flat directories (`RESUME_STORAGE_DIR`, `DOCUMENT_STORAGE_DIR` in `env.ts:24-26`) with one root `CANDIDATE_STORAGE_DIR` (default `/data/candidates`):
```
/data/candidates/<candidate_id>/resumes/<storage_name>
/data/candidates/<candidate_id>/documents/<storage_name>     # Tailored Document PDF/DOCX
/data/candidates/<candidate_id>/exports/<export_id>.zip
/data/candidates/<candidate_id>/submissions/<application_id>/  # EPIC-0001 slice 6/7 evidence
```
- A `CandidateFiles` service is the only file API: `path(candidateId, area, storageName)`. `candidateId` must be a UUID from the session or job; `storageName` must match `^[0-9a-f-]{36}\.(pdf|docx|zip|png)$` (server-generated, as today). The resolved path is checked to start with the Candidate's directory after `realpath`. Directories are `0700`, files `0600`, owned by the container user.
- File reads always go DB first: the row lookup through `forCandidate` returns 404 for another Candidate's file before any path is built, so a guessed name, ID or path cannot reach the disk.
- The old env keys are read only by `storage:migrate`; boot fails if they are set after the move.

### Worker job scoping

Today (`worker/discovery-jobs.ts`) there are two queues: `discovery.daily` (singleton, cron 08:00 Africa/Lagos) and `evaluate.posting` with payload `{ postingId }`, singleton-keyed by posting. All later queues go through `JobQueue` (`job-queue.ts`), which is the seam.

**Rule: every job is either a shared job or a Candidate job, decided by queue, and the payload type enforces it.**
- `JobQueue.sendShared(queue, payload)` for shared queues: `discovery.fetch` (read boards once for the union of all enabled sources), `posting.extract` (`{ postingId }`, extracts facts once; spend reserved as shared; prompt contains posting text only).
- `JobQueue.sendForCandidate(queue, candidateId, payload)` for Candidate queues: `candidate.evaluate` (`{ candidateId, postingId }`, singletonKey `${candidateId}:${postingId}`), `candidate.documents`, `candidate.submit`, `candidate.daily-summary`, `candidate.export`, `candidate.delete`, `candidate.stop`, `spend.reset`.
- A single `CandidateJobRunner.work(queue, handler)` wrapper is the only way to register a Candidate handler. Before calling the handler it: (1) validates `candidateId` is a UUID; (2) loads `candidate` and `candidate_control` and skips (completes the job with a logged reason) if the Candidate is revoked, deleting, onboarding incomplete, paused, cost paused, or the global pause is on; (3) opens `forCandidate(candidateId)` and passes only the scoped `CandidateTx` to the handler. Handlers never receive the raw database. A lint rule forbids `boss.work` outside `JobQueue`.
- Discovery fan-out: `discovery.daily` becomes a shared fetch on a UTC cron. For each newly stored or updated shared posting, it enqueues `posting.extract`; extraction completion fans out `candidate.evaluate` for every active Candidate whose enabled Job Sources include the posting's source (pasted links fan out to their one Candidate). Per-Candidate morning scheduling is not needed for evaluation; the per-Candidate *time zone* matters only for the cap and the daily summary.
- `candidate.stop` (from revocation or pause) cancels that Candidate's queued jobs (`delete from pgboss.job where name like 'candidate.%' and data->>'candidateId' = $1 and state in ('created','retry')`, via an owner function) and sets a flag the submission loop checks between steps; this meets the one-minute bound because the browser loop already checks pause between steps (ADR 0008).
- Logging: the runner adds `candidateId` to the log context; handlers log IDs and reason codes only (AC 6.7).

**Test (AC 6.3).** A worker integration test seeds Candidates A and B with distinct fixture facts, runs discovery, evaluation and document generation for both concurrently, and, in the test build, every repository call in the test build records `(current_setting('eve.candidate_id'), table, candidate_id of returned rows)`; the test asserts no mismatch. A second test calls a handler with Candidate A's job and asserts the AI gateway request body contains none of B's fixture strings (AC 6.6).

### Slice plan

Assumes PRD Open question 1 is answered "yes": EPIC-0002 slices A–C go before EPIC-0001 slice 5 (Submission and Activation Gate), 6 (Notification emails) and 7 (Cost ceiling and pauses), per `EPIC-0001 prd.r4.md:243`. Each slice ends green and deployable; the owner keeps working throughout.

| # | Slice | Contents | Exit proof |
|---|---|---|---|
| A0 | Golden capture | ≥30-posting owner regression snapshot against current code (no behaviour change) | Snapshot committed; existing suite green |
| A | Tenancy and migration | `candidate` table; migration `0006` (candidate_id everywhere, singletons re-keyed, per-Candidate uniques, `job_posting`/`candidate_posting` split, RLS policies, migration marker); `TenantDatabase.forCandidate` + `CandidateTx`; all repositories moved onto it; `CandidateJobRunner`; `JobQueue.sendShared/sendForCandidate`; per-Candidate file layout + `storage:migrate`; session → `candidate_id`; `CANDIDATE_GOOGLE_SUB` retired + `operator:rebind-sub` CLI | RLS catalog test; fail-closed test; 404 route registry (all current routes); migration rollback test; file SHA-256 test; golden snapshot still equal (preferences still hardcoded via an owner-only adapter) |
| B | Job Preferences in rules | `job_preferences` + history; supported-country table; industry catalog; pure rules over `EvaluationPreferences`; seniority and employment-type rules; role-family tiers/exclusion; sponsorship from preferences; re-check queued postings on change | Golden snapshot equal under `OWNER_PREFERENCES`; two-Candidate opposite-verdict test; EPIC-0001 suite green |
| C | Invites, Operator, Onboarding | `invite`, `seat_setting`, new sign-in decision, Operator role + guard, console (definer functions, closed DTOs), audit log, revoke + `candidate.stop`, AI terms record + per-Candidate approval, 7-step wizard API, per-Candidate Job Sources, consent text versioning, Privacy page facts | Sign-in decision table tests; console schema test; revoke ≤1 min test; zero provider calls without approval |
| D | EPIC-0001 slice 7 per Candidate: spend and pauses | Ledger tables, reserve/settle/release functions, gateway requires reservation, global + Candidate cost pause, Candidate pause, global pause, monthly reset | Concurrency ceiling test across 3 Candidates |
| E | EPIC-0001 slice 5 per Candidate: submission and Activation Gate | Per-Candidate gate, cap by `local_day`, fair round-robin submission queue, duplicate requisition per Candidate | Two-Candidate same-requisition test; cap-in-zone test; fairness test |
| F | EPIC-0001 slice 6 per Candidate: email | Mailer, operator vs invitee templates, 400/24h log, daily summary per zone | Invitee template leak test; rate-cap test |
| G | Export, deletion, end-to-end | Export ZIP job, deletion job + `delete_candidate`, re-invite after delete; AC 13 run with Kenya invitee | Deletion leaves zero rows/files; AC 13 e2e green; owner golden unchanged |

(r1, D1) The owner has decided the order: A0, A, B, C, then D (EPIC-0001 slice 7), E (slice 5), F (slice 6), then G. Slice C also covers the D3 restore, the D4 refusal reasons, the consent version and the UI-API fields. Slice D covers the three per-Candidate pauses. Slice E covers the `next_submission()` dispatcher and the P3 cap rule. Slice F covers the N1 bands.

Order note (r0, kept for history): D before E so submissions are metered from their first run (EPIC-0001 listed 7 after 5; the PRD build order allows either, and metering first is cheaper than retrofitting it). If the owner prefers the original 5-6-7 order, E and F must call a stub reservation that always succeeds and D replaces it; that adds rework, so D first is recommended. Slices A and B are the riskiest and must not be merged with C.

### Scalability and constraints

- **Seats:** designed for ≤10 Candidates (PRD hard limit). The first bottleneck is the **single submission browser**: one hosted-form submission at a time across the server (ADR 0008). At 10 Candidates × cap 5 = 50 submissions/day at several minutes each, that is several hours of serial browser time; fits a day, not much more.
- **Spend:** USD 50/month global is the real limit. Hosting takes a fixed share; 10 Candidates leave about USD 3.50 each (PRD Open question 2). Expect Candidate cost pauses before any technical limit.
- **Email:** 400/24h self-imposed; Gmail consumer limit reportedly ~500/day, unverified. 10 Candidates × (≤5 submission emails + summary + alerts) is well under 100/day.
- **Postgres:** row counts stay in the low hundreds of thousands; RLS adds one predicate per query, covered by leading `candidate_id` indexes.
- **10x (100 Candidates):** would need a browser pool and per-Candidate concurrency in submission, a transactional email provider (not personal Gmail), more AI budget, and probably a separate worker host. The tenancy model (RLS, `candidate_id`, per-Candidate files) survives unchanged; that is the point of choosing it now.

### Hard-to-reverse decisions

1. **Shared schema + RLS.** Changing to schema-per-tenant later means a data migration of every table. Made anyway: it fits ≤10 tenants and makes isolation enumerable.
2. **`job_posting` split into shared facts + `candidate_posting`.** Once Candidates share postings, un-sharing duplicates rows and history. Made anyway: extraction once per posting is required by the PRD and halves AI cost.
3. **Binding to Google `sub` at first sign-in.** Bound accounts cannot move to another IdP without a re-bind flow per Candidate. Made anyway: it prevents email-change takeover, and the host CLI covers recovery.
4. **Owner migration in place.** After `0006` runs, rollback means restoring a backup. Made anyway: the migration is one transaction, boot refuses on failure, and DevOps takes a pre-migration backup (requirement).
5. **Per-Candidate file paths.** Moving files again is costly but mechanical. Made anyway: deletion and export become directory operations.

### What this design defers

- Invite emails sent by Eve (Operator shares the URL; PRD AC 2.7).
- Detailed (opt-in) notification emails for invitees.
- Multiple Operators, delegated admin, or Candidate self-serve ceilings.
- Per-Candidate encryption keys / encryption at rest beyond the disk (Operator can read host data; disclosed in onboarding).
- A transactional email provider and verified Gmail limits.
- Browser pool / parallel submissions.
- Per-Candidate AI provider keys.
- Data residency or per-country legal handling (PRD Open question 3).
- Postgres-level separate role per Candidate.

### Blockers

(r1) The product-manager build-order blocker is resolved by D1. Architect blockers P1, P3 and UI-API are resolved above. No architect blocker remains.
- BLOCKER[devops]: Before slice A deploys, a verified pre-migration Postgres backup and file-root snapshot are required, and the deploy script must run `migrate` (with `CANDIDATE_GOOGLE_SUB` passed once), then `storage:migrate`, then remove `CANDIDATE_GOOGLE_SUB`, `RESUME_STORAGE_DIR` and `DOCUMENT_STORAGE_DIR` from the environment before starting api and worker. Not a design gap; a required ordering DevOps must own.

Non-blocking: Gmail's ~500/day consumer limit is unverified; the 400 cap and a 300/day alert should be confirmed against the real account.

### TL;DR for downstream agents

Eve stays a modular monolith (api + worker + Postgres + pg-boss on the VPS). Every Candidate-data table gets `candidate_id not null`, per-Candidate unique keys, and a Postgres RLS policy on the transaction-local setting `eve.candidate_id`; all Candidate repositories receive only a `CandidateTx` from `TenantDatabase.forCandidate(id)`, so a missed predicate returns nothing and the API returns 404 identical to an unknown ID. Tests enumerate the catalog (every `candidate_id` table has a policy) and the route table (every authenticated route has a cross-Candidate 404 case). `job_posting` keeps shared facts extracted once; `candidate_posting`, Eligibility and Match are per Candidate, computed by pure rules over the Candidate's Job Preferences; a 30-posting golden snapshot captured before the refactor must stay byte-identical for the migrated owner. Migration `0006` assigns all rows to the owner (Operator role) in one transaction; `CANDIDATE_GOOGLE_SUB` is retired and refused at boot afterwards. Sign-in: verified email must match a pending invite on first sign-in, then access binds to the Google `sub`. Spend: global and per-Candidate month counters with reserve/settle SQL functions locking global then Candidate rows. Cap counted by stored `local_day` in the Candidate's zone. Email via Operator Gmail with a 400/24h advisory-locked log. Files under `/data/candidates/<id>/`. (r1) Additions:
- Submissions are dispatched by `next_submission()`: round-robin by `last_served_at` across eligible Candidates, so no one waits behind more than one turn of each other Candidate. Candidates at their cap sit out without losing their place.
- Each submission keeps the cap day it was counted under, and checks use the current zone's date. Time-zone changes are limited to one per 24 h.
- Preference saves need `baseVersion`; a stale save gets 409. Each evaluation records the preferences version it used.
- Regions live in `rules/regions.ts`.
- Email admission is banded at 360, 390 and 400.
- Re-inviting a revoked Candidate restores the account for the same `sub` only.
- Deletion keeps only the notification address in `deletion_job` until the confirmation is sent. Audit and spend rows are anonymised.
- A new consent version derives a consent pause until the Candidate accepts.
- The API exposes refusal reasons, wizard step states, applicable pauses with who can lift each, the terms diff, export status and `isOperator`.

**Backend Engineer:** never import the raw `DATABASE` in Candidate code; register every new route in the 404 registry. **DevOps:** pre-migration backup and the migrate → storage:migrate → remove-env-keys order. **Security:** verify the runtime role stays non-owner and `nobypassrls`, and audit every `security definer` function (Operator console, spend, deletion) because those are the only RLS bypasses.
