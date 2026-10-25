# EPIC-0006 Role relevance, posting age, and evaluation repair: architecture (r1)

Inputs:

- `prd.r1.md`, the current PRD, with P1 to P15 applied as written.
- `overnight-decisions.md`, D1 to D12.
- `architecture.md`, the r0 of this note, written against the old `main` b17e786.
- From EPIC-0002: `prd.r6.md`, `architecture.r6.md`, `design-spec.r6.md`, `copy-deck.r6.md` and `architecture.r4.md`.
- ADR 0009 and ADR 0011.

Code was read at `origin/main` **a841b5b**, in worktree `epic-0006/role-relevance`. The live database `eve-postgres-1` was read with `select` only.

### Revision r1

This is round 1 of 3. It resolves `BLOCKER[architect]`: the base moved. Commit `a841b5b` merged EPIC-0002 A0 and A1:

- Migrations `0016-multi-candidate`, `0017-row-level-security`, `0018-owner-preferences` and `0019-candidate-posting`, after `0015-retention`.
- Forced RLS and `TenantDatabase.run`.
- Per-Candidate posting state in `candidate_posting`, with the pre-filter skip held as the shared fact `job_posting.prefilter_skip`.

Changes from r0:

- **Migration `0020-role-relevance`** replaces `0016`. Like every migration since `0016`, it records a schema marker.
- **Shared facts on `job_posting`:** `posted_at`, `posted_date_kind`, `seniority_marker`, and `role_family` set when the posting is stored. **Per-Candidate data:** the `not_checked` status on `candidate_posting`, and `target_role_families` and `seniority_floor` on each Candidate's `job_criteria` row.
- **Settings stay on `job_criteria`, not in `job_preferences.values`.** EPIC-0002 r6 D22 drops `job_criteria` in slice **B2**, not B1, so the columns survive B1. B2 must carry them over; this note specifies how.
- **The visibility predicate runs inside `tenant.run`.** Off-target reads the shared `prefilter_skip`, not the per-Candidate `skip_reason`.
- **Check again is per Candidate.** Jobs carry `candidateId`. Before EPIC-0002 slice D, only the Operator's postings are evaluated (EPIC-0002 D13), under the one installation-wide spend ceiling.
- **Contracts go to v1.18.0.** `main` is at v1.17.0.
- **Some existing tests break by design.** The section "Migration interplay" lists them.
- **New ops constraint:** the live database is at `0015-retention`, so applying `0020` also means running EPIC-0002 `0016` to `0019`.
- **The source date-field evidence from r0 is kept unchanged.**

### Core technical problem

Whether a posting is "hidden" depends on three things that change on their own schedules:

- Facts shared by every Candidate: the title's role family, the seniority marker and the posted date.
- Each Candidate's own Job criteria: target families and seniority floor.
- The calendar day in WAT.

The same answer must come out of about a dozen places, all of which now run in per-Candidate RLS transactions:

- the list queries and the rank
- three counts
- the evaluator's gate before the model call
- the spend-tick release
- Check again
- document creation and sample selection
- the drop check before automatic submission
- the daily summary
- the detail and paste-link responses

If one place applies a different rule, a hidden posting gets ranked, spends money, or makes a rank skip a number. With tenancy, a fourth failure is possible: one Candidate's settings leak into another Candidate's board.

The hard part is a single definition of visibility, parameterised by the Candidate, cheap enough to run on every read, with no stored flag that goes stale when settings change or a day passes.

### Architecture decision

The pattern does not change. The system stays a modular monolith (ADR 0004) with per-Candidate transactions under `TenantDatabase.run` (ADR 0009). There is no new service, queue type or store.

Visibility is a **predicate evaluated at read time**. One module, `apps/api/src/discovery/visibility.ts`, provides it in two forms: a parameterised SQL fragment and a pure TypeScript function. A spec checks that the two agree, the way `TIER` and `tierSql` agree today. The predicate's parameters come from the scope Candidate's `job_criteria` row, read in the same transaction.

Two alternatives were ruled out:

- **A stored `hidden` flag on `candidate_posting`.** Every save would have to rewrite the Candidate's rows, and a midnight job would have to flip rows as they turn 61 days old. AC-6.5 forbids that job, and AC-4.1 says a save costs nothing.
- **Deriving the family or seniority at read time.** The classifier is a set of JavaScript regexes, and Postgres cannot run them identically.

So the family and the seniority marker are stored once per posting on `job_posting`. Only the comparison with the Candidate's criteria and the date cutoff happen at read time.

### System context diagram

```mermaid
flowchart LR
  subgraph External
    SRC[Greenhouse, Lever, Ashby, Himalayas,\nRemote OK, WWR RSS, Remotive-unread]
    ANT[Anthropic via ModelGateway]
    C((Candidate browser))
  end
  subgraph api[apps/api api process]
    JPC[JobPostingsController\nlist, detail, links,\nPOST check-again]
    JCC[JobCriteriaController\nGET/PUT job-criteria]
    VIS[visibility.ts]
    EQ[EvaluationQueue producer\npostingId + candidateId]
    DOC[Documents / Submission / Sample\nranked AND visible]
  end
  subgraph worker[apps/api worker process]
    DP[DiscoveryPipeline\nas Operator until EPIC-0002 C]
    EV[PostingEvaluator\nscope = job.candidateId\nvisibility gate first]
    ST[spend.tick\nOperator, visible waiting only]
  end
  subgraph pg[Postgres]
    JP[(job_posting - shared, no RLS\n+posted_at, posted_date_kind,\n+seniority_marker; role_family at store)]
    CP[(candidate_posting - RLS\nstatus + not_checked)]
    JCR[(job_criteria - RLS, per Candidate\n+target_role_families, seniority_floor)]
    BOSS[(pgboss evaluate.posting)]
    LED[(spend ledger - installation-wide until D)]
  end
  C --> JPC & JCC
  JPC --> VIS --> JP & CP & JCR
  JPC --> EQ --> BOSS
  JCC --> JCR
  DOC --> VIS
  SRC --> DP --> JP & CP
  DP --> BOSS --> EV --> VIS
  EV --> ANT & LED
  ST --> BOSS
```

Boundary rule: only `visibility.ts` knows the hidden rule. Every other module imports it. No module writes visibility.

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Data store | Existing Postgres. Add columns on `job_posting` (shared) and `job_criteria` (per Candidate), and one status value on `candidate_posting`. No new table. | Follows A1: facts are shared, decisions are per Candidate. | Easy |
| Shared or per Candidate | **Shared** (`job_posting`): `posted_at`, `posted_date_kind`, `seniority_marker`, `role_family` (now set at store), existing `prefilter_skip`. **Per Candidate:** `candidate_posting.status` gains `not_checked`; `job_criteria.target_role_families` and `.seniority_floor`. | A posting's date, title family and seniority are the same for everyone (A1 r4, "shared posting facts"). Whether a posting was checked, and what is on target, belongs to one Candidate. | Easy |
| Where hidden is computed | A read-time predicate in `visibility.ts`. It takes the shared facts, the scope Candidate's `job_criteria` (read in the same `tenant.run` transaction) and the WAT cutoff. SQL and TS twins with an agreement spec. | Required by AC-3.1, AC-4.1 and AC-6.5. RLS already scopes `cp` and `job_criteria`. `job_posting` has no RLS and needs none. | Easy |
| Where target families and floor are stored | Typed, CHECK-constrained columns on `job_criteria`. EPIC-0002 B2 carries them into `job_preferences.values`. | They survive B1, reuse the row lock that all five consumers already take, define no B-owned jsonb keys early, and keep the UI in Settings > Job criteria (D3). See the next section. | Easy (B2 copies byte-equal) |
| Role family timing | Classified from the title once, when the shared row is first inserted (`classifyTitle`, no duties). Rows with `prefilter_skip` keep `null`. Evaluation may only flip `technical_lead` ↔ `people_management` (AC-1.8). | The family decides whether evaluation happens, so it must exist before evaluation. | Easy |
| Seniority | `job_posting.seniority_marker` is `entry`, `mid_plus` or `none` (null when the posting has no title). Each Candidate's floor is compared at read time. | Leaves room for a "Senior and above" floor without a backfill. | Easy |
| Posted date | `posted_at timestamptz null` and `posted_date_kind text null check in ('published','updated')`, both null or both set. The AC-5.4 bounds are applied against the moment of the read. | Field shapes differ by source (evidence below). One shared value per posting. | Hard (its meaning becomes history) |
| Postings never evaluated | `candidate_posting.status = 'not_checked'`, per Candidate. The same posting can be `checking` for one Candidate and `not_checked` for another, because targets differ. | AC-4.3, AC-7.10. | Hard (status enum and copy) |
| Backfill | The shared guarded `UPDATE job_posting … WHERE id = $ AND posted_at IS NULL` runs when a read finds an existing undated row, whoever's run it is. Only for the run's Candidate: a `not_checked` row that is now visible is claimed to `checking` and queued (AC-5.8). | One backfill serves every Candidate. Queueing spends money, so it stays per Candidate. | Easy |
| Re-filter of existing rows | In `0020`, a frozen copy of the new classifier reclassifies `job_posting.role_family` for every titled row without `prefilter_skip`, and writes `seniority_marker` for every titled row. It logs counts per family and the hidden count per reason **per Candidate**. | D5. One transaction, no network, no AI. Follows the 0011 frozen-copy convention (8d.18). | Hard (`down` loses data) |
| Check again | `POST /v1/job-postings/check-again` runs in `tenant.run`, in one transaction: lock the Candidate's `job_criteria` FOR SHARE, claim their visible `evaluation_failed` and `not_checked` rows with `UPDATE candidate_posting … RETURNING`, then `boss.insert` the jobs `{ postingId, candidateId }` in the same transaction. Before slice D, a non-Operator's rows move to `waiting_to_be_checked` and no job is queued (D13). | The database claim is the only dedupe, because pg-boss `standard` queues ignore `singletonKey`. Transactional enqueue follows `SampleSubmissionQueue`. | Easy |
| Evaluation job payload | `{ postingId, candidateId? }`. The worker uses `CandidateScope.run(candidateId ?? operatorId)`. Discovery and spend-tick jobs omit it and run as the Operator, as in A1. | A1 notes that the payload "keeps `{ postingId }` until B adds `candidateId`". The field is optional, so jobs already in the queue at deploy still run. | Easy |
| Failure kind across a retry | Check again keeps `evaluation_failure`. The evaluator clears it when it claims the row, unchanged. If the gate finds the posting hidden, the row returns to `evaluation_failed` when a failure kind is set, else to `not_checked`. | AC-7.1. | Easy |
| Spend | No new reservation path. Each evaluation reserves at model-call time through `ModelGateway` on the installation-wide ledger (`SpendLedger.reserve` under `forShared`). A cost pause leads to `waiting_to_be_checked`. `spend.tick` runs as the Operator and releases only the Operator's visible waiting rows. | Per-Candidate ceilings arrive in EPIC-0002 slice D (ADR 0011). Until then, only the Operator spends (D12, D13). | Easy |
| Authentication | Existing session and CSRF guard on the new POST (ADR 0007). The route joins the cross-Candidate 404 registry, because `/v1/job-postings` is a covered prefix. | Same as other dashboard writes. The registry test fails when a route is unregistered. | Easy |
| Deployment unit | Same images. Compose gives the worker `ANTHROPIC_API_KEY` and `ANTHROPIC_MODEL` (AC-7.2). On `a841b5b` the worker still lacks both, and `worker.config.ts` already parses them. | Smallest change. | Easy |
| Contract version | `@eve/contracts` **v1.18.0**. `main` is at v1.17.0 (slice 9 retention); A1 added no contract version. | Next minor. | Easy |
| Public routes | None changed. | All behind the session. | Easy |

### Where target families and the floor are stored

**Decision:** two new columns on each Candidate's `job_criteria` row. The UI stays in Settings > Job criteria (D3). EPIC-0002 slice B2 copies the columns into Job Preferences when it folds `job_criteria` away.

Facts behind the decision:

1. `job_preferences` exists (`0018`): `(candidate_id pk, version, values jsonb)`, plus the immutable history in `job_preferences_version`. No code reads it yet; its comment says "value shape is provisional until B". The owner's values already hold `excludedRoleFamilies: []`, `seniorityLevels: "all"` and a 9-key `roleFamilyTiers`. B1 owns what those mean.
2. r6 D22 splits the work: B1 makes the rules read Job Preferences, and B2 folds `job_criteria` in and drops the table. `job_criteria` therefore survives B1. The brief says "B1 drops `job_criteria`"; in r6 that is B2.
3. Every consumer that must not race a save already locks the Candidate's `job_criteria` row:
   - `recordEvaluationOnce` (FOR SHARE)
   - `SubmissionRepository.shareCriteria`, called from claim, `dropQueuedUnlessRanked` and `markSubmitting`
   - `SampleRepository.shareCriteria`
   - `DocumentsRepository.createIfRanked`
   - `saveAndRedecide` (FOR UPDATE)

   Reading the targets and floor from that same row gives AC-3.9 its serialisation at no extra cost.

Why not `job_preferences.values` now:

- **The wizard has no row yet.** A Candidate who has not finished wizard step 3 has no `job_preferences` row. Under r6, a read writes nothing, and the first PUT sends `baseVersion: null`. A Job criteria save would have to create the row or be refused, and either breaks the wizard contract.
- **Unrelated stale errors.** Each Job criteria save would mint a preferences version, so B1's `/me/preferences` would return 409 `preferences_stale` after a save that changed none of its fields.
- **A second exclusion key.** It would add a second family-exclusion key beside `excludedRoleFamilies`, whose B1 behaviour is the opposite of D1: B1 shows excluded families on a Skipped tab, while D1 hides them. Adding it now would decide an EPIC-0002 product question from inside this epic.
- **Partial lock move.** All five lock sites would have to move to `job_preferences` now. That is B2's R6-4 work, done early and only in part.

**B2 carry-over (an obligation on EPIC-0002 B2):**

- The fold migration copies `target_role_families` (order kept) and `seniority_floor` byte-equal into the N+1 `values`, as `targetRoleFamilies` and `seniorityFloor`, next to the three criteria fields r6 already copies.
- The B2 preflight counts a non-default value of either field as "non-default criteria". The defaults are the AC-1.6 set and `hide_entry_level`.
- `STEP3_DEFAULTS` gains the same defaults.
- The B2 form keeps both fields in its Job criteria group (`prefs.criteria.*`).
- `visibilityContext` then reads from preferences; it is the only reader on this side.

How these fields relate to `excludedRoleFamilies` and `seniorityLevels` is an EPIC-0002 PM decision, due **before B1**. See the cross-epic notes.

### Verified source fields (live evidence, unchanged from r0)

Fetched with `curl` on 2026-10-24 at about 00:34Z. Board tokens come from `0004-discovery.seed.ts`; URLs come from `boardUrl` and `REMOTE_BOARD_URLS`.

| Source | Sample | Field and observed format | Coverage | Basis | Notes vs PRD AC-5.2 |
|---|---|---|---|---|---|
| Greenhouse list `…/boards/gitlab/jobs?content=true` | 239 | `first_published: "2026-10-02T11:31:50-04:00"`, `updated_at: "2026-10-15T15:24:46-04:00"` (ISO-8601 with offset) | 239/239 `first_published`; `moniepoint` 142/142 | `published`; `updated_at` fallback gives `updated` | Confirmed. |
| Greenhouse single `…/jobs/{id}?pay_transparency=true` (pasted link, ATS resolve) | 1 | same two fields | present | same | Confirmed. |
| Lever list `…/postings/metabase?mode=json` | 19 | `createdAt: 1605753685375` (number, epoch **ms**). No `updatedAt`. | 19/19; 2020-05-11 to 2026-10-16 | `published` | Confirmed. `createdAt` is the creation time, so evergreen Lever postings look old and hide (16/19 over 60 days). Accepted under D7 and D9. |
| Lever single `…/postings/metabase/{id}?mode=json` | 1 | `createdAt` number | present | `published` | Confirmed. |
| Ashby `…/job-board/linear?includeCompensation=true` | 34 | `publishedAt: "2021-04-27T20:13:45.158+00:00"`. **No `updatedAt` key.** `posthog`: 10/10, none. | 34/34 | `published` | The `updatedAt` fallback in the PRD does not exist. The reader still accepts an optional `updatedAt`, which never fires today. |
| Himalayas `/jobs/api?limit=20` | 20 | `pubDate: 1792800856` (epoch **seconds**); `expiryDate` (seconds) | 20/20 | `published` | `expiryDate` is ignored. |
| Remote OK `/api` | 99 (plus a legal notice) | `date: "2026-10-23T00:00:05+00:00"`, `epoch: 1792713605` (seconds) | 99/99 | `published` | `date` first, then `epoch`. |
| We Work Remotely RSS (front-end) | 8 | `<pubDate>Fri, 23 Oct 2026 07:31:21 +0000</pubDate>` (RFC 822) | 8/8 | `published` | `rssItems` gains `pubDate`. Parse with an explicit RFC 822 regex, not `Date.parse`. |
| Remotive `/api/remote-jobs?category=software-dev` | 5 | `publication_date: "2026-10-17T16:04:29"`, **no offset** | 5/5 | `published` | Read as UTC: at most 1 h off, which matters only at a boundary. Not read until written permission exists. |

Age profile of the samples on 2026-10-24, as counts over 60 days old and counts 31 to 60 days old:

| Board | Over 60 days | 31 to 60 days |
|---|---|---|
| GitLab | 61/239 | 47 |
| Moniepoint | 59/142 | 44 |
| Linear | 23/34 | 1 |
| Lever Metabase | 16/19 | 1 |
| Remote OK | 18/99 | 20 |
| Himalayas | 0/20 | not recorded |

Live database today (`select` only):

- `kysely_migration` ends at `0015-retention`.
- `job_posting` holds 929 `evaluation_failed` and 1,293 `skipped` rows, 2,222 in total.
- There is no `candidate_posting` table yet.

### Schema: migration `0020-role-relevance`

`0020` is the next free number after `0019-candidate-posting`. The migration is pure SQL plus frozen copies of the fold, the new title classifier and the seniority marker, as `0011` does it. It imports nothing from the app. It runs in the migrator's single transaction as the owner role, through `migrate-and-grant.ts`. Under D19 no number is reserved. If EPIC-0002 B1 merges first (r6's example is `0020-preferences-version`), rename this migration before it runs anywhere.

```sql
-- job_posting holds shared facts (no RLS; A1: shared, no candidate_id).
alter table job_posting
  add column posted_at timestamptz,
  add column posted_date_kind text check (posted_date_kind in ('published','updated')),
  add column seniority_marker text check (seniority_marker in ('entry','mid_plus','none')),
  add constraint job_posting_posted_pair check ((posted_at is null) = (posted_date_kind is null));

-- candidate_posting is per Candidate. 0019 created the status check inline, so it has a
-- system-generated name. Look it up in pg_constraint (contype 'c' on candidate_posting,
-- definition mentions status) and refuse unless exactly one constraint matches.
alter table candidate_posting drop constraint <looked-up name>,
  add constraint candidate_posting_status_check check (status in
    ('checking','waiting_to_be_checked','not_checked','ranked','excluded','skipped','evaluation_failed'));

-- job_criteria is per Candidate, with RLS forced since 0017. ADD COLUMN ... DEFAULT is DDL:
-- every Candidate's existing row gets the defaults without a row-level write, so RLS does not apply.
alter table job_criteria
  add column target_role_families text[] not null default array[
    'senior_frontend','technical_lead','fullstack','product_engineering','software_engineering',
    'backend','mobile','platform_engineering','people_management']::text[]
    check (cardinality(target_role_families) between 1 and 13
       and target_role_families <@ array['senior_frontend','technical_lead','fullstack','product_engineering',
         'software_engineering','backend','mobile','platform_engineering','devops_platform','people_management',
         'data_ml','solutions_customer','other']::text[]),
  add column seniority_floor text not null default 'hide_entry_level'
    check (seniority_floor in ('all_levels','hide_entry_level'));
```

The deprecated `job_posting.status` column and its check stay as they are. `0019` stopped writing that column, and a later migration drops it. No code writes `not_checked` to it.

The API refuses duplicate entries in `target_role_families` (AC-1.9). The database cannot, because a CHECK cannot contain a subquery.

Data steps, in the same transaction:

1. Log the counts per `job_posting.role_family`.
2. Set `eve.candidate_id` to the Operator with `set_config(..., true)`. RLS is forced on `match_evidence`, so this is the only way to read the Operator's core items for the duty rule. Before slice D, only the Operator has evaluations; the live DB has none. Reset the setting afterwards.
3. Reclassify every row that has a non-blank title and `prefilter_skip is null` with `frozenClassifyTitle(title)`:
   - When the result is `technical_lead` and the Operator has core items for that posting, apply the frozen duty rule. It may only change the result to `people_management` (AC-1.8, AC-8.2).
   - Write all results in one batch update using `unnest`.
   - Rows with `prefilter_skip` set get `role_family = null`. On the live data these are null already.
4. Set `seniority_marker = frozenSeniority(title)` on every titled row.
5. Change nothing else: no `candidate_posting` status or skip reason, no match evidence, no technologies, no deleted rows (AC-8.3).
6. For each Candidate, in id order: set `eve.candidate_id` to that Candidate, count their rows hidden per first reason under their newly defaulted `job_criteria`, and reset. Then emit one JSON line, as `0012` does. It holds the family counts before and after, plus `{ candidateId, hidden: { offTarget, belowSeniorityFloor, undated, olderThan60Days } }` for each Candidate. On the owner's data every row is undated, so the Operator's total is 2,222 (AC-8.4).
7. As the last statement, call `recordSchemaMarker(db, "0020-role-relevance")`. `SCHEMA_MARKERS` gains that name, so the api and the worker refuse to boot on a database without `0020` (the F-CR-05 pattern).

**Indexes.** None are added. Each Candidate's list walks `candidate_posting_newest_idx` or `candidate_posting_status_newest_idx`, joins `job_posting` by primary key, and filters with the predicate. At 5,000 held rows that takes single-digit milliseconds. Revisit at about 50k rows, with an index on `job_posting(posted_at)`.

**`down`.** This is for development only. In production, roll back by restoring a backup. `down` does the following:

- Drops the new columns, the new constraints and the marker row.
- Sets `not_checked` rows to `checking`. No job exists for them, so they show "Checking" in the older image.
- Maps `platform_engineering` back to `devops_platform`, and the other three new families to `other`.
- Restores the `0019` status check.

This loses data, and the migration documents that. `0020-frozen.spec.ts` checks that the frozen copies agree with the live functions on the AC-1.3 and AC-2.3 fixtures, the RF and PRE feature titles, and generated titles.

### Migration interplay

These existing tests break by design. Each needs the change described here; none is deleted.

- **`multi-candidate-migration.int-spec.ts`.** `0020` depends on `0019`. The test asserts that `0019` is the last applied migration, that `Object.keys(ALL).slice(-8)` ends at `0019`, and that there are exactly four markers. All three become false. Backend either migrates that database to `0019` only (`migrateTo("0019-candidate-posting")`) or changes the assertions to "contains, in order".
- **`0011-frozen.spec.ts` RF-33.** RF-33 asserts that `0011`'s frozen classifier equals the live `classifyRoleFamily`. The new classifier breaks that on purpose. RF-33 changes to compare `0011` with a fixture snapshot of its own outputs. RF-32 (the migration imports nothing from the app) stays. `0020-frozen.spec.ts` takes over the comparison with the live classifier.
- **`0018-owner-preferences.spec.ts`.** It asserts that `roleFamilyTiers` covers every key of `roleFamilySchema` and equals `TIER + 1`. With 13 families, both assertions fail.
  - `0018` is frozen and its values are history, so `0020` does **not** rewrite `job_preferences`. Rewriting it would break the immutable versions.
  - The spec changes to read a frozen 9-key catalog defined locally.
  - B1 must rank any family missing from `roleFamilyTiers` in the last tier. That matches today's `TIER` for the four new families and the narrowed `devops_platform`.
- **Golden snapshots.** Each snapshot change is its own commit with a stated reason, as `snapshot-guard.ts` requires.
  - `owner-regression.snap.json`: `roleFamily` changes for Platform Engineer, Machine Learning Engineer, Data Analyst, Solutions Engineer and Customer Engineer.
  - `job-postings-page.snap.json`: the response gains new fields. The seed has no posted dates, so every row would be hidden. The seed gains posted dates inside 30 days, so the visible rows and ranks stay as captured, and the snapshot is re-captured.
  - `controls` and `work-question-regression` do not change.
- **Cursor.** `TIER` gains four keys, so `TIER_HASH` changes. Every v2 cursor issued before the deploy decodes as 400 once. That is accepted.
- **Cross-Candidate registry.** `cross-candidate.cases.ts` gains `POST /v1/job-postings/check-again`, of kind "create for session Candidate". Proof: when B presses it, only B's rows are claimed and queued, and A's rows and A's jobs are unchanged. The proof for `PUT /v1/candidate-settings/job-criteria` extends to the two new fields.
- **Test fixtures.** Fixtures that insert `job_criteria` with only `min_core_match_percent` (`cross-candidate`, `candidate-posting-isolation`, `qa-two-candidate-postings`, `shared-prefilter`) keep working, because the new columns have defaults.

### Classifier (live `ranking.ts`, frozen copy in 0020)

`RoleFamily` grows to 13 families. `TIER` gains `software_engineering: 2, platform_engineering: 2, data_ml: 2, solutions_customer: 2` (AC-1.4), and `tierSql` follows automatically. Patterns match whole words after `foldForKeywords`. The classifier tries the families in this order:

1. **`solutions_customer`:** `solutions? architect(ure)?`, `sales architect`, `pre-?sales architect`, `customer architect`, `technical account manag(er|ement)`, `tam`, `solutions? engineer(ing)?`, `customer engineer(ing)?`.
2. **`data_ml`:** `data engineer(ing)?`, `data scien(ce|tist)`, `data analyst`, `analytics engineer`, `machine learning`, `ml`, `mlops`, `ai engineer`, `ai/ml`, `ai ml`, `deep learning`, `applied scientist`, `business intelligence`, `bi engineer`.
3. **The existing rules, order unchanged:** people management, technical lead, fullstack, product engineering, frontend, mobile, backend.
4. **`platform_engineering`:** `platform engineer(ing)?`. This moves out of the DevOps list (P8).
5. **`devops_platform`:** `devops`, `dev ops`, `site reliability`, `sre`, `reliability engineer`, `infrastructure`, `infra engineer`, `cloud engineer`, `cloud infrastructure`.
6. **Not software engineering, classified as `other`:** `qa`, `quality assurance`, `sdet`, `in test`, `test engineer`, `test automation`, `developer relations`, `developer advocate`, `devrel`.
7. **`software_engineering`:** `software`, `developer`, `programmer`, `sde`, `staff engineer`, `principal engineer`, `member of technical staff`, `mts`, plus the pre-filter's 8D developer words in French, Spanish, Portuguese and German.
8. **`other`:** everything else.

Results under P9: "Data Engineering Lead" goes to `data_ml`, "Director of Solutions Architecture" to `solutions_customer`, and "Embedded Software Engineer" to `software_engineering`. Every AC-1.3 fixture gets its expected family.

**Seniority (`seniority.ts`).**

- `mid_plus` when the title contains any of `mid, mid-level, intermediate, senior, sr, staff, principal, lead`.
- Otherwise, `entry` when it contains an AC-2.2 word.
- Otherwise, `none`.

The AC-2.3 cases hold:

- `\bintern\b` does not match "Internal" or "International".
- "Jr." folds to `jr.`, which matches `\bjr\b`.
- "Senior/Junior" is `mid_plus`.

**Reconciling at evaluation (`posting-verdict.ts`).** `final = (stored ∈ {technical_lead, people_management} && computed ∈ same) ? computed : (stored ?? computed)`. `stored` is null only for untitled rows. `role_family` is shared, so `recordEvaluationOnce` writes it in the evaluating Candidate's transaction, as it does today. A flip between lead and management then applies to every Candidate who holds the posting. That is correct, because the duty rule reads core items extracted from the posting itself. Before slice D, only the Operator evaluates.

### Visibility module (`apps/api/src/discovery/visibility.ts`)

```ts
type VisibilityContext = { candidateId: string; targets: RoleFamily[]; hideEntryLevel: boolean; cutoff: Date } // cutoff = startOfDay(now, Africa/Lagos) - 60 days
type HiddenReason = "off_target" | "below_seniority_floor" | "undated" | "older_than_60_days"
visibilityContext(tx: CandidateTx, candidateId: string, now: Date, lock?: "share"): Promise<VisibilityContext> // that Candidate's job_criteria
visibleSql(p, ctx): RawBuilder<boolean>                // p = job_posting alias
hiddenReasonSql(p, ctx): RawBuilder<HiddenReason | null> // first reason, AC-3.4 order
hiddenReason(row, ctx): HiddenReason | null              // TS twin + agreement spec
```

Each reason reads only shared `job_posting` columns. A posting is **titled** when `p.title_folded is not null`.

| Reason | Condition |
|---|---|
| off-target | `titled and (p.prefilter_skip = 'not_software_role' or p.role_family is null or not p.role_family = any($targets))` |
| below floor | `titled and $hideEntryLevel and p.seniority_marker = 'entry'` |
| undated | `p.posted_at is null` |
| older than 60 days | `p.posted_at < $cutoff`, where `cutoff` is 00:00 WAT today minus 60 × 86,400 s. Africa/Lagos is UTC+1 with no DST. A posting aged 60 days passes; one aged 61 fails (AC-6.2, AC-6.6). |

**How the predicate works under RLS.** The predicate never names a Candidate; the row source scopes it. Every consumer does this:

1. Reads `candidate_posting cp` with `cp.candidate_id = $c`. This is app scoping, backed by the `candidate_posting_candidate` RLS policy.
2. Joins `job_posting p` on `p.id = cp.job_posting_id`.
3. ANDs in `visibleSql('p', ctx)`.

`visibilityContext` builds `ctx` from `job_criteria where candidate_id = $c`, in the **same** `tenant.run` transaction. RLS hides other Candidates' criteria rows, so a wrong ID throws "not found" instead of returning someone else's settings. Every value is bound as a parameter. `ageDays` is computed in TypeScript as the whole days between `startOfDay(posted_at)` and `startOfDay(now)` in Africa/Lagos.

**Consumers.** QA greps for `status = 'ranked'` checks that skip the module.

| Consumer | Change |
|---|---|
| `job-postings-query.ts`: `rankedRows`, `readPage`, `countMatching`, `ranksOf` | Add `and visibleSql('p', ctx)` before `row_number()`, so ranks count only the Candidate's visible ranked rows (AC-3.3). The v2 cursor binding (C30) does not change: a cursor issued before a save still decodes, and rows hidden since then drop out (AC-3.7). |
| `DiscoveryService.listPostings` | Build `ctx` first. Then run three things in parallel: the page, `countMatching`, and one aggregate over the Candidate's `cp ⋈ p`. The aggregate returns `hiddenCounts` by first reason, the visible `waitingToBeCheckedCount`, the visible `recheckableCount`, and the visible ranked and criteria-skipped counts for `criteriaEmptyState`. |
| `DiscoveryService.posting`, `pasteLink` | Return `hiddenReason`. `rank` is null when the posting is hidden (AC-3.8, AC-5.7). |
| `PostingEvaluator.evaluate` | First step, before the cost-pause check: compute `hiddenReason` with the scope Candidate's `ctx`. If the posting is hidden, reserve nothing and call no model, then: `checking` becomes `evaluation_failed` when `evaluation_failure` is set, else `not_checked`; `waiting_to_be_checked` and `evaluation_failed` stay as they are. Return `"hidden"` (AC-7.1). A model call already in flight finishes normally. |
| `DiscoveryRepository.waitingIds`, `countWaiting` | Count only the scope Candidate's visible rows. |
| `DocumentsRepository.createIfRanked`; `SubmissionRepository` claim, `dropQueuedUnlessRanked` and `markSubmitting` (through `shareCriteria`); `SampleRepository` selection | Require `cp.status = 'ranked'` and visible. `ctx` comes from the row that `shareCriteria` already locks FOR SHARE, so these serialise against a save that holds FOR UPDATE (AC-3.9). |
| `NotificationRepository.dailySummaryFacts` | The skipped list adds `and visible` (AC-3.10). In A1 this runs as the Operator. |

### Ingestion and backfill

Readers:

- `DiscoveredPosting` gains `postedAt: Date | null` and `postedDateKind: 'published' | 'updated' | null`.
- Each reader parses its source's field strictly. ISO-8601 values must carry an offset or `Z`; the one exception is Remotive's offset-less value, which is read as UTC. A date-only value means 00:00 WAT. Epoch values must be finite integers, in seconds or milliseconds depending on the source. Anything else parses to null.
- `resolveThroughAts` uses the board's date when the board has one, and otherwise the ATS posting's date (AC-5.2).

`DiscoveryPipeline.store` applies AC-5.4 against `clock.now()`:

- A calendar date before 2000-01-01: undated.
- More than 24 hours in the future: undated.
- Up to 24 hours in the future: stored as the read moment.

`insertPostingOnce` (the shared row) changes as follows:

- On insert, it also writes `posted_at`, `posted_date_kind` and `seniority_marker`.
- It writes `role_family = classifyTitle(title)` when the posting is titled and passed the pre-filter. Otherwise it writes null, as today.
- When the row already exists (a `findSharedFacts` hit or a lost race) and `postedAt` is not null, it runs `UPDATE job_posting SET posted_at=$1, posted_date_kind=$2 WHERE id=$3 AND posted_at IS NULL`. This changes nothing else (AC-5.6). The facts it returns include the result.

`storeOnce` (the run's Candidate) changes as follows:

- `startingState` stays the same for pre-filter skips and unsupported-system skips.
- A row that would start as `checking` goes through `hiddenReason` first, against the run's `ctx`. The run builds `ctx` once, in that Candidate's scope, with the run's `now`. A visible row starts as `checking` with `evaluate: true`. A hidden row starts as `not_checked` with `evaluate: false`.
- When the Candidate already holds the row (`created: false`), the date was just backfilled, the row is `not_checked`, and it is now visible, the run claims it: `UPDATE candidate_posting SET status='checking' WHERE candidate_id=$c AND job_posting_id=$id AND status='not_checked'`. It then returns `evaluate: true` and adds the row to `postingIdsToEvaluate` (AC-5.8). The evaluator's gate checks visibility again before any spend.
- Other Candidates who hold the same posting see the shared date at once. Their `not_checked` row shows "Not checked yet" and counts toward their own Check again, but this run does not queue it.

A pasted link takes its date from `lookUpAtsPosting`. A URL already stored triggers no fetch and no backfill. A link from a non-ATS site stays undated and hidden (P2 default).

### Check again (`POST /v1/job-postings/check-again`)

The route:

- Requires the session and CSRF.
- Takes a strict empty body `{}`.
- Returns `200 { queued }` with `cache-control: no-store`.
- Acts for the session Candidate, so it is in the 404 registry.

`EvaluationQueue` is a pg-boss producer in the api, modelled on `SampleSubmissionQueue` (`migrate:false, supervise:false, schedule:false`). It imports `EVALUATE_POSTING_QUEUE` and the same queue options constant the worker uses.

All of the work runs in one `tenant.run` transaction:

1. `select … from job_criteria where candidate_id = $c for share`, to build `ctx`.
2. Claim the rows:

   ```sql
   UPDATE candidate_posting cp SET status = $next
   FROM job_posting p
   WHERE cp.candidate_id = $c
     AND p.id = cp.job_posting_id
     AND cp.status IN ('evaluation_failed', 'not_checked')
     AND <visibleSql>
   RETURNING cp.job_posting_id
   ```

   `evaluation_failure` is left as it is. `$next` is `checking` for the Operator. Before slice D, it is `waiting_to_be_checked` for any other Candidate: under D13 their postings wait and make no provider call. Slice D flips one function, `evaluationAllowed(candidate)`.
3. For the Operator only: `boss.insert(EVALUATE_POSTING_QUEUE, ids.map(id => ({ data: { postingId: id, candidateId: c } })), { db: <trx adapter> })`, inside the same transaction.
4. Return `{ queued: ids.length }`.

A second press finds nothing left to claim and queues 0 (AC-7.5). About 929 rows fit in one insert.

The worker runs each job with `CandidateScope.run(job.data.candidateId ?? operatorId)`. If that Candidate no longer exists, the job is dropped with a log line.

Pressing the button spends nothing. Each job reserves on the ledger through the gateway, then either runs, waits under a cost pause, or fails with the same failure kind and no spend (AC-7.4, AC-7.6). The global pause does not stop evaluation (P10, AC-7.9).

**Spend ceiling per Candidate: none in this epic.** Until EPIC-0002 slice D, only the Operator spends, against the installation ceiling of USD 50 in `spend_month`, locked through `forShared`. A cost pause applies to the whole installation. Slice D adds `candidate_spend_month` (ADR 0011). After that, these jobs reserve against the session Candidate's ceiling through the same gateway call. The only change this epic needs then is to `evaluationAllowed`.

### Contract changes (`@eve/contracts` v1.18.0)

- **`roleFamilySchema`:** 13 keys, in AC-1.2 order: `senior_frontend, technical_lead, fullstack, product_engineering, software_engineering, backend, mobile, platform_engineering, devops_platform, people_management, data_ml, solutions_customer, other`.
- **`jobPostingStatusSchema`:** add `not_checked`.
- **`jobPostingSummarySchema`:** add `postedAt` (ISO or null), `postedOn` (WAT `YYYY-MM-DD` or null), `postedDateKind`, `ageDays` (integer ≥ 0 or null) and `hiddenReason` (always null in list rows). Send `evaluationFailure` only when the status is `evaluation_failed`.
- **`jobPostingsResponseSchema`:** add `hiddenCounts { offTarget, belowSeniorityFloor, undated, olderThan60Days, total }` over the session Candidate's postings, `recheckableCount`, and `targetRoleFamilies`.
- **Check again:** `JOB_POSTINGS_CHECK_AGAIN_PATH` and `checkAgainResponseSchema { queued: int ≥ 0 }`.
- **Job criteria request and response:** add `targetRoleFamilies` (1 to 13 entries, unique, known keys) and `seniorityFloor`. Both are required in the PUT. Field problems gain `too_few_entries` and `unknown_entry`; `duplicate_entry` and `invalid` are reused. `DEFAULT_JOB_CRITERIA` gains both defaults.

Save behaviour, per Candidate, under the existing FOR UPDATE: `version + 1`. When `minCoreMatchPercent`, `frameworks` and `technologies` are all unchanged, the save skips the re-decision and only restamps `match_evidence` (AC-4.2). There is no AI call, no fetch and no spend (AC-4.1). The SEC-006 limit of 10 saves per minute is unchanged.

### Data flow

1. **List.** `GET /v1/job-postings` opens a `tenant.run` transaction and builds `ctx` from the session Candidate's `job_criteria`. In parallel it runs the page over `cp ⋈ p` filtered by `visibleSql` (ranks count visible ranked rows only), the count, and one aggregate. Nothing is written.
2. **Discovery after deploy.** As the Operator, the run stores new shared keys with family, marker and date. The Operator's row starts as `checking` (queued) or `not_checked`. When the run finds an existing undated key, it backfills the shared date. If the Operator's row is `not_checked` and the posting is now visible, the run claims and queues it. Each job then passes the gate, reserves, calls the model, and records through `recordEvaluationOnce`.
3. **Check again.** The transaction locks the Operator's criteria row, claims their visible failed and not-checked rows, and inserts jobs carrying `candidateId`. When the ceiling is reached, the cost pause moves the remaining rows to `waiting_to_be_checked`. `spend.tick` later releases only visible waiting rows.
4. **Save with Data and ML ticked.** The save takes FOR UPDATE on that Candidate's row and writes version + 1, with a restamp only. Their next GET shows `data_ml` postings. Other Candidates are unaffected.

### Scalability and constraints

- Read cost per Candidate is one aggregate plus the ranked window over the rows they hold. That is fine up to about 50k held rows. Beyond that, add `job_posting(posted_at)`, partial `candidate_posting(candidate_id, status)` indexes, and an aggregate cached per (Candidate, criteria version, WAT day).
- Each posting is classified once, not once per Candidate.
- Check again drains at model latency. The installation ceiling bounds it until slice D, and per-Candidate ceilings after.

### Hard-to-reverse decisions

- **Reclassifying the shared `role_family`.** This changes what every Candidate sees, and `down` cannot restore the old values exactly. It is kept because no live row has been evaluated and D5 requires it.
- **A shared `posted_at` that is never overwritten.** Preferring a different source field later would mean re-reading every source. AC-5.6 requires the never-overwrite rule.
- **`not_checked` on `candidate_posting`.** It touches the DB check, the contract, the copy and the web's status switches. The alternative leaves rows marked "Checking" forever.
- **Storing targets and floor on `job_criteria`.** EPIC-0002 B2 must copy them, or the table drop loses every Candidate's choices. This is the one cross-epic obligation the design creates. It is written into B2's carry-over above.
- **Migration number `0020`.** It is renumbered if EPIC-0002 B1 takes `0020` first (D19).
- **Family fixed at store time.** A future classifier change needs its own frozen migration.

### Operational notes for DevOps (not deferrals)

**The live database is at `0015-retention`.** `0020` needs `0016` to `0019`, EPIC-0002's A1 owner cutover, which is not part of this epic. Applying `0020` to `eve-postgres-1` means running that cutover first, with its preconditions (architecture r4, "Migration of the owner", A1 row):

1. Take and verify a backup (`docs/ops/backups.md`).
2. Stop the worker.
3. Set `CANDIDATE_GOOGLE_SUB` for `migrate` only, and unset it afterwards. The api refuses to boot while it is set.
4. Run `0016` → `0020` in one `migrate` run.

OVERNIGHT-PLAN step 9 ("hide only") is therefore no longer hide-only.

Other notes:

- Apply the migrations and restart the worker together, before 07:00 UTC. An old worker image would use up each board's daily read claim without backfilling. The `0020` marker makes a mix of old and new images refuse to boot.
- Add `ANTHROPIC_API_KEY: ${ANTHROPIC_API_KEY:-}` and `ANTHROPIC_MODEL: ${ANTHROPIC_MODEL:-claude-haiku-5-5}` to the worker in compose.
- Roll api, web and worker together. Roll back by restoring a backup.

### What this design defers

- A "Show hidden postings" view. `hiddenReasonSql` already derives the reasons.
- Check again for a single posting, and a cost estimate before Check again.
- Re-reading sources on demand. Himalayas `expiryDate` and ATS closed signals are not used.
- Indexes and caching beyond 50k rows per Candidate.
- Evaluation for non-Operators and per-Candidate ceilings (EPIC-0002 slice D).
- Moving targets and floor into Job Preferences (EPIC-0002 B2). The "Senior and above" floor.
- Exempting pasted links (P2).

### Cross-epic notes (EPIC-0002)

- **Before B1: two kinds of family exclusion.** EPIC-0006 hides non-target families everywhere (D1). B1 shows `excludedRoleFamilies` postings as `skipped` / `excluded_role_family`. The supersession note in prd.r1 says EPIC-0002's PM reconciles these "before slice B". With r6's split, that means before **B1**. The same applies to `seniorityFloor` and `seniorityLevels`.
- **B1: tier default.** A family missing from the frozen 9-key `roleFamilyTiers` ranks in the last tier.
- **B2: carry-over.** Copy the two columns as specified above. Extend the preflight, `STEP3_DEFAULTS`, the form group and `prefs.criteria.*`.
- **B2: lock move.** When R6-4 moves the lock to `job_preferences`, `visibilityContext(…, "share")` moves with it.

### Public routes changed

`no`. All changed routes require authentication. One authenticated API route is added: `POST /v1/job-postings/check-again`.

### Cost reporting

Mode: reporting_only. Estimate unavailable: there is no pricing data or attempt telemetry. Actual cost unavailable. Live AI spend for Check again is excluded (D12) and bounded by the installation ceiling of USD 50 per month.

### Blockers

- BLOCKER[devops]: the live DB is at `0015-retention`. Applying `0020` first requires EPIC-0002's owner cutover, `0016` to `0019`: backup, worker stopped, `CANDIDATE_GOOGLE_SUB` set for `migrate` only and then unset. OVERNIGHT-PLAN step 9 cannot run as "hide only". The owner must approve the cutover, or step 9 is dropped.
- BLOCKER[product-manager]: prd.r1 wording assumes singleton settings. The ACs to revise are listed in the TL;DR.

### TL;DR for downstream agents

This note is re-based on `origin/main` a841b5b (EPIC-0002 A1: `0016` to `0019`, forced RLS, `candidate_posting`, `TenantDatabase.run`).

**Visibility.** Hidden is a predicate evaluated at read time, from `visibility.ts` (SQL fragment, TS twin, agreement spec). It compares two kinds of data:

- Shared `job_posting` facts: `role_family` (now set from the title at first insert), new `seniority_marker`, new `posted_at` / `posted_date_kind`, and the existing `prefilter_skip`.
- The scope Candidate's own `job_criteria`: new `target_role_families` and `seniority_floor`, read in the same `tenant.run` transaction.

The cutoff is 00:00 WAT minus 60 days. Hidden is never stored.

**Migration `0020-role-relevance`.**

- Adds the shared columns and `candidate_posting` status `not_checked`.
- Adds the two `job_criteria` columns with defaults.
- Reclassifies `role_family` with a frozen 13-family classifier and writes the markers.
- Logs hidden counts per Candidate.
- Records a schema marker.

Every live row stays undated until a discovery read backfills the shared date with `UPDATE … WHERE posted_at IS NULL`. Backfill queues work only for the run's Candidate.

**Check again.** `POST /v1/job-postings/check-again`, per session Candidate, in one transaction: share-lock the Candidate's criteria, claim with `UPDATE candidate_posting … RETURNING`, then a transactional `boss.insert` of `{ postingId, candidateId }`. Non-Operators wait without evaluation until EPIC-0002 slice D. The installation-wide ceiling applies; there is no per-Candidate ceiling until slice D.

**Settings storage.** Targets and floor live on `job_criteria`, because B1 keeps that table. EPIC-0002 **B2** must copy both into Job Preferences. The UI stays in Settings > Job criteria. Contracts go to v1.18.0. No public routes change. The source date evidence is unchanged from r0.

**Notes by role:**

- **Backend:** every path that ranks, counts, creates, samples, releases or calls the model uses `visibility.ts` under `tenant.run`. The evaluator checks visibility first. Fix the tests listed under "Migration interplay".
- **DevOps:** add the worker's Anthropic environment. The live DB needs the `0016` to `0019` cutover before `0020`.
- **Security:** the new POST is a CSRF-protected bulk trigger with a per-Candidate claim, in the 404 registry. Posted dates are untrusted input: parsed strictly, bounded, never echoed raw.

**PRD ACs whose wording conflicts with tenancy (BLOCKER[product-manager]):**

- **Non-goal "one Candidate with singleton settings rows", and the Assumption "One Candidate, singleton settings".** EPIC-0002 A1 is merged, so settings are per Candidate.
- **AC-3.4 "computed over all stored postings".** Counts cover the session Candidate's postings.
- **AC-8.1, AC-8.2.** Defaults land on every Candidate's `job_criteria` row. Hidden counts are logged per Candidate. Reclassification reads the Operator's core items only.
- **AC-1.8.** A lead/management flip on the shared family applies to every Candidate who holds the posting.
- **AC-5.8.** A backfill queues only the run's Candidate's row. Other holders see "Not checked yet".
- **AC-7.3, AC-7.4, AC-7.5.** Check again is per session Candidate. Before EPIC-0002 slice D, a non-Operator's rows move to waiting under D13 and spend nothing. The ceiling stays installation-wide until slice D.
- **Future backlog "Target families in EPIC-0002 Job Preferences".** The prerequisite is slice **B2** (the fold), not "slice B"; the carry-over is specified here. EPIC-0002 is partly built, so "planned, not built (D3)" is stale.
