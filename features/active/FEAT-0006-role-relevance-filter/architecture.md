# EPIC-0006 Role relevance, posting age, and evaluation repair: architecture

Inputs: `prd.md` (P1 to P9 applied as written), `overnight-decisions.md` (D1 to D12). Codebase read at `main` b17e786. Live source responses fetched 2026-10-24 00:34Z (read-only GETs; evidence below).

### Core technical problem

"Hidden" depends on three things that change on their own schedules: stored posting facts (title family, seniority marker, posted date), the Candidate's Job criteria (target families, floor), and the WAT calendar day. It must be applied with the same answer in a dozen places: four list queries, the global rank, three counts, the evaluator's pre-call gate, the spend-tick release, Check again, document creation, sample selection, the automatic-submission drop check, the daily summary, and the detail and paste-link responses. If any one place uses a different rule, the result is a hidden posting that gets ranked, a hidden posting that spends money, or a rank that skips a number. The hard part is one definition of visibility that is cheap enough to run on every read, with no stored flag that can go stale when settings change or a day passes. The rest is plumbing: a migration, date parsers for seven sources, a backfill path, and one bulk re-queue endpoint.

### Architecture decision

This stays inside the existing modular monolith (ADR 0004): the NestJS api, the pg-boss worker, and one Postgres. No new service, queue type, or store. Visibility is a **read-time predicate**. One module, `apps/api/src/discovery/visibility.ts`, builds it as a parameterised SQL fragment and as a pure TypeScript function. A spec checks that both agree on a fixture matrix, as `TIER` and `tierSql` agree today. I rule out stored `hidden` flags or a materialised view. Every criteria save would have to rewrite thousands of rows, and a midnight job would have to flip rows at age 61. AC-6.5 forbids that job, and AC-4.1 wants a save to cost nothing. With ≤ 5,000 rows, a predicate over indexed columns plus one aggregate scan costs a few milliseconds. I also rule out deriving family or seniority at read time from `title_folded`. The classifier is a list of JavaScript regexes that Postgres cannot run identically. So family and seniority marker are stored at ingestion (and by the migration for existing rows), and only the *comparison* with criteria and the date cutoff happen at read time.

### System context diagram

```mermaid
flowchart LR
  subgraph External
    GH[Greenhouse boards-api]
    LV[Lever postings API]
    AS[Ashby posting-api]
    HI[Himalayas API]
    RO[Remote OK API]
    WWR[We Work Remotely RSS]
    RM[Remotive API - disabled until permission]
    ANT[Anthropic via ModelGateway]
    C((Candidate browser))
  end
  subgraph api[apps/api - api process]
    JPC[JobPostingsController\nGET list/detail, POST links,\nPOST check-again]
    JCC[JobCriteriaController\nGET/PUT job-criteria]
    VIS[visibility.ts\nvisibleSql / hiddenReasonSql /\nhiddenReason]
    EQ[EvaluationQueue\npg-boss producer]
    DOC[Documents / Submission / Sample\nranked AND visible]
  end
  subgraph worker[apps/api - worker process]
    DP[DiscoveryPipeline\nread, parse posted date,\nstore or backfill]
    EV[PostingEvaluator\nvisibility gate before model call]
    ST[spend.tick\nreleases visible waiting only]
    NS[Daily summary]
  end
  subgraph pg[Postgres]
    JP[(job_posting\n+posted_at, posted_date_kind,\nseniority_marker, status not_checked)]
    JCR[(job_criteria\n+target_role_families,\nseniority_floor)]
    BOSS[(pgboss evaluate.posting)]
    LED[(spend ledger)]
  end
  C --> JPC & JCC
  JPC --> VIS --> JP
  JPC --> EQ --> BOSS
  JCC --> JCR
  DOC --> VIS
  GH & LV & AS & HI & RO & WWR & RM --> DP --> JP
  DP --> BOSS --> EV
  EV --> VIS
  EV --> ANT
  EV --> LED
  ST --> BOSS
  NS --> VIS
  VIS -.reads.-> JCR
```

Boundary rule: only `visibility.ts` knows the hidden rule. Every other module imports it. No module writes visibility.

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Data store | Existing Postgres. New columns on `job_posting` and `job_criteria`; no new table. | One Candidate, singleton criteria (ADR 0004). | Easy |
| Where hidden is computed | Read-time predicate from stored facts + current `job_criteria` + WAT cutoff instant, in one module (`visibility.ts`), SQL and TS twins with an agreement spec. | AC-3.1, AC-4.1, AC-6.5: no stored flag to go stale, no midnight job, saves cost nothing. | Easy |
| Role family timing | Classified from the title **at store time** (`classifyTitle`, no duties) and written to `role_family`. Evaluation may only flip `technical_lead` ↔ `people_management` (AC-1.8). `not_software_role` skips keep `null`. Untitled keeps `null` until evaluation, as today. | Family must exist before evaluation, because it decides whether evaluation happens. | Easy |
| Seniority | Stored `seniority_marker` ∈ `entry` / `mid_plus` / `none` (null when untitled), computed from the title at store time. Floor compares at read time. | The PRD defines the floor as a title test. Keeping `mid_plus` separate leaves room for the "Senior and above" backlog item without a backfill. | Easy |
| Posted date | `posted_at timestamptz null` + `posted_date_kind text null check in ('published','updated')`, both null or both set. Readers parse to an instant. The pipeline applies the AC-5.4 bounds against the read moment. | Verified field shapes differ per source (table below). Validation lives in one place with the clock. | Hard (column semantics become history) |
| Never-evaluated postings | New status `not_checked`: stored and on target for nothing yet, because it was hidden at store time, or a queued check found it hidden. | AC-4.3 needs a "Not checked yet" state. Overloading `checking` would leave rows "Checking" forever with no job. | Hard (status enum and copy) |
| Backfill | On a discovery read, an existing row is updated **only** when `posted_at is null` and the parsed date is valid: `posted_at`, `posted_date_kind`, nothing else. If the row is `not_checked` and now visible, it is claimed to `checking` and queued (AC-5.8). | `storeOnce` keeps insert-or-skip semantics; a separate guarded `UPDATE … WHERE posted_at IS NULL` is explicit and idempotent. | Easy |
| Re-filter of existing rows | In migration **0016**: reclassify `role_family` for every titled, non-`not_software_role` row with a frozen copy of the new classifier. Write `seniority_marker` for every titled row. Log counts. | D5. One transaction, deterministic, no network, no AI. Follows the 0011 frozen-copy pattern (8d.18). | Hard (in practice one-way; `down` is lossy) |
| Retry ("Check again") | `POST /v1/job-postings/check-again` in the api. One transaction: `UPDATE job_posting SET status='checking' WHERE <visible> AND status IN ('evaluation_failed','not_checked') RETURNING id`, then `boss.insert('evaluate.posting', …, { db: fromKysely(trx) })`. Response `{ queued }`. | The idempotence is the DB claim. pg-boss `standard` queues have no singleton index, so `singletonKey` dedupes nothing today. Transactional enqueue follows `SampleSubmissionQueue`. | Easy |
| Failure kind across a retry | Check again keeps `evaluation_failure` when it moves a row to `checking`. The evaluator clears it at its claim (`moveToChecking`, unchanged). If the pre-call gate finds the row hidden, it reverts to `evaluation_failed` when `evaluation_failure` is set, else `not_checked`. | AC-7.1: a posting found hidden is left exactly as before the attempt. | Easy |
| Sync vs async | Settings save and list reads are synchronous. Evaluation stays async through `evaluate.posting`. | Unchanged pattern. | Easy |
| Spend | No new reservation path. Each queued posting reserves at model-call time through `ModelGateway` (slice 7). Cost pause → `waiting_to_be_checked`. `spend.tick` releases only **visible** waiting rows. | AC-7.4, D12. Without the visible filter, 50 hidden waiting rows would be re-sent every minute, forever, ahead of visible ones. | Easy |
| Authentication | Existing Google OIDC session + CSRF guard on the new POST (ADR 0007). | Same as other dashboard writes. | Easy |
| Caching | None. | 5,000 rows; derived per request. | Easy |
| Deployment unit | Same api and worker images; compose gives the worker `ANTHROPIC_API_KEY` and `ANTHROPIC_MODEL` (AC-7.2). `worker.config.ts` already parses both. | Smallest change. | Easy |
| Contract version | `@eve/contracts` **v1.18.0**. Main is v1.16.0; `slice/09-12-month-expiry` claims v1.17.0. Skipping a number is harmless; colliding is not. | Avoids a merge clash. | Easy |
| Public routes | None changed. | `/postings`, `/postings/:id`, `/settings` are behind the session. | Easy |

### Verified source fields (live evidence)

Fetched with `curl` on 2026-10-24 ~00:34Z. Tokens are from `0004-discovery.seed.ts`; URLs from `boardUrl` and `REMOTE_BOARD_URLS`.

| Source | Sample | Field and observed format | Coverage in sample | Basis | Notes vs PRD AC-5.2 |
|---|---|---|---|---|---|
| Greenhouse list `…/boards/gitlab/jobs?content=true` | 239 jobs | `first_published: "2026-10-02T11:31:50-04:00"`, `updated_at: "2026-10-15T15:24:46-04:00"` (ISO-8601 with offset) | 239/239 have `first_published`. `moniepoint`: 142/142. | `published`; `updated_at` fallback → `updated` | Confirmed. |
| Greenhouse single `…/jobs/{id}?pay_transparency=true` (pasted link, ATS resolve) | 1 | same two fields, same values | present | same | Confirmed. |
| Lever list `…/postings/metabase?mode=json` | 19 | `createdAt: 1605753685375` (number, epoch **ms**). No `updatedAt`. | 19/19; range 2020-05-11 to 2026-10-16 | `published` | Confirmed. `createdAt` is the posting's creation time, so long-open "evergreen" Lever postings read as old and hide (16/19 > 60 days). Accepted under D7/D9. |
| Lever single `…/postings/metabase/{id}?mode=json` | 1 | `createdAt` number | present | `published` | Confirmed. |
| Ashby `…/job-board/linear?includeCompensation=true` | 34 | `publishedAt: "2021-04-27T20:13:45.158+00:00"` (ISO with ms and offset). **No `updatedAt` key.** `posthog`: 10/10, no `updatedAt`. | 34/34 | `published` | PRD fallback `updatedAt` does not exist. The reader keeps a tolerant optional `updatedAt` and today it never fires. |
| Himalayas `/jobs/api?limit=20` | 20 | `pubDate: 1792800856` (number, epoch **seconds**), also `expiryDate` (seconds) | 20/20 | `published` | PRD implied a date string; it is epoch seconds. `expiryDate` is ignored (out of scope). |
| Remote OK `/api` | 99 (+ legal notice) | `date: "2026-10-23T00:00:05+00:00"` and `epoch: 1792713605` (seconds) | 99/99 | `published` | `date` first, then `epoch` (seconds). |
| We Work Remotely RSS (front-end category) | 8 items | `<pubDate>Fri, 23 Oct 2026 07:31:21 +0000</pubDate>` (RFC 822) | 8/8 | `published` | `rssItems` gains `pubDate`. Parse with an explicit RFC 822 regex, not `Date.parse`. |
| Remotive `/api/remote-jobs?category=software-dev` | 5 | `publication_date: "2026-10-17T16:04:29"`: **no offset** | 5/5 | `published` | Interpreted as UTC (decision; error ≤ 1 h, at the boundary only). Remotive stays unread until the Candidate has written permission. |

Age profile of the live samples, measured against 2026-10-24: GitLab 61/239 postings over 60 days and 47 between 31 and 60; Moniepoint 59/142 and 44; Linear 23/34 and 1; Lever Metabase 16/19 and 1; Remote OK 18/99 and 20; Himalayas 0/20. Expect the visible board to shrink by about a quarter to a half on employer boards, before family filtering.

### Schema: migration `0016-role-relevance`

Numbered 0016 because `slice/09-12-month-expiry` adds `0015-retention`, and the local `eve-postgres-1` already has `0015-retention` applied (checked in `kysely_migration`). Pure SQL plus frozen copies of the fold, the new title classifier, and the seniority marker, like 0011. No imports from app code.

```sql
-- job_posting
alter table job_posting
  add column posted_at timestamptz,
  add column posted_date_kind text check (posted_date_kind in ('published','updated')),
  add column seniority_marker text check (seniority_marker in ('entry','mid_plus','none')),
  add constraint job_posting_posted_pair check ((posted_at is null) = (posted_date_kind is null));
alter table job_posting drop constraint job_posting_status_check,
  add constraint job_posting_status_check check (status in
    ('checking','waiting_to_be_checked','not_checked','ranked','excluded','skipped','evaluation_failed'));

-- job_criteria (singleton)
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

Duplicates in `target_role_families` are refused by the API (AC-1.9). A CHECK cannot hold a subquery, so the DB does not enforce uniqueness.

Data steps, in the same transaction:

1. Log the counts per `role_family` before the change.
2. For each row with a non-blank title and `skip_reason is distinct from 'not_software_role'`: `family = frozenClassifyTitle(title)`. If that gives `technical_lead` and the row has `match_evidence` with core items, apply the frozen lead/management duty rule. It may only turn the result into `people_management` (AC-1.8, AC-8.2). Write it with one `unnest` batch update.
3. `not_software_role` rows: `role_family = null`. They are null on the live DB already.
4. Every titled row: `seniority_marker = frozenSeniority(title)`.
5. Nothing else changes: no status, skip reason, match evidence, technologies, or deleted row (AC-8.3).
6. Log a JSON line, as 0012 does: per-family counts after, and hidden counts per first reason under the default criteria. Expected on the live DB: every row is undated, so the counts are off-target ≈ 1,135 + reclassified off-target, below floor = the remaining entry titles, undated = the rest. Total hidden = 2,222 (AC-8.4).

Indexes: none added. At 5,000 rows every visibility query is one sequential scan or a walk of `job_posting_newest_idx` / `job_posting_status_newest_idx` with a filter, in single-digit milliseconds. Revisit at ~50k rows with `(posted_at)` and partial indexes.

`down`: drop the new columns and constraints. Map `not_checked → checking` (no job exists, so an older image shows "Checking"). Map `platform_engineering → devops_platform` and the other new families → `other`. Restore the old status check. It loses data and is documented as such. `0016-frozen.spec.ts` checks the frozen copies against the live functions over the AC-1.3 and AC-2.3 fixtures plus generated titles.

### Classifier (live `ranking.ts`, copied frozen into 0016)

`RoleFamily` grows to 13. `TIER` gains `software_engineering: 2, platform_engineering: 2, data_ml: 2, solutions_customer: 2` (AC-1.4); `tierSql` follows automatically. Whole words after `foldForKeywords`. Order:

1. `solutions_customer`: `solutions? architect(ure)?`, `sales architect`, `pre-?sales architect`, `customer architect`, `technical account manag(er|ement)`, `tam`, `solutions? engineer(ing)?`, `customer engineer(ing)?`.
2. `data_ml`: `data engineer(ing)?`, `data scien(ce|tist)`, `data analyst`, `analytics engineer`, `machine learning`, `ml`, `mlops`, `ai engineer`, `ai/ml`, `ai ml`, `deep learning`, `applied scientist`, `business intelligence`, `bi engineer`.
3. Existing rules, order unchanged: people management (title, or duties without hands-on work), technical lead (lead title; duties can turn it into management), fullstack, product engineering, frontend, mobile, backend.
4. `platform_engineering`: `platform engineer(ing)?`. It moves out of the DevOps list (P8).
5. `devops_platform`: `devops`, `dev ops`, `site reliability`, `sre`, `reliability engineer`, `infrastructure`, `infra engineer`, `cloud engineer`, `cloud infrastructure`.
6. Not software engineering: `qa`, `quality assurance`, `sdet`, `in test`, `test engineer`, `test automation`, `developer relations`, `developer advocate`, `devrel` → `other`.
7. `software_engineering`: `software`, `developer`, `programmer`, `sde`, `staff engineer`, `principal engineer`, `member of technical staff`, `mts`, plus the pre-filter's 8D developer words in French, Spanish, Portuguese, and German (`developpeur`, `desarrollador`, `desenvolvedor`, `entwickler`, `softwareentwickler`, `programmierer`, `ingenieur logiciel`, …).
8. `other`.

Known consequences, under P9: "Data Engineering Lead" and "Engineering Manager, Data Platform" → `data_ml`. "Director of Solutions Architecture" → `solutions_customer`. "Embedded Software Engineer" → `software_engineering`. Every AC-1.3 fixture row passes this order (checked by hand against the regexes above; QA encodes the table).

Seniority (`seniority.ts`): `mid_plus` when any of `mid, mid-level, intermediate, senior, sr, staff, principal, lead` appears. Otherwise `entry` when any of the AC-2.2 entry words appears. Otherwise `none`. All AC-2.3 fixtures check out: `\bintern\b` misses "Internal" and "International"; "Jr." folds to `jr.` and matches `\bjr\b`; "Senior/Junior" → `mid_plus`.

Evaluation reconcile (`posting-verdict.ts`): `final = (stored ∈ {technical_lead, people_management} && computed ∈ {same}) ? computed : (stored ?? computed)`. `stored` is null only for untitled rows, which keep today's behaviour.

### Visibility module (`apps/api/src/discovery/visibility.ts`)

```ts
type VisibilityContext = { targets: RoleFamily[]; hideEntryLevel: boolean; cutoff: Date } // cutoff = startOfDay(now, Africa/Lagos) - 60 days
type HiddenReason = "off_target" | "below_seniority_floor" | "undated" | "older_than_60_days"
visibilityContext(criteria, now): VisibilityContext
visibleSql(alias, ctx): RawBuilder<boolean>
hiddenReasonSql(alias, ctx): RawBuilder<HiddenReason | null>   // first reason, AC-3.4 order
hiddenReason(row, ctx): HiddenReason | null                    // TS twin; agreement spec
```

Definitions (`titled` ⇔ `title_folded is not null`):

- off-target: `titled and (skip_reason = 'not_software_role' or role_family is null or not role_family = any($targets))`
- below floor: `titled and $hideEntryLevel and seniority_marker = 'entry'`
- undated: `posted_at is null`
- older than 60 days: `posted_at < $cutoff`. Africa/Lagos is fixed UTC+1 with no daylight saving, so `cutoff` = 00:00 WAT today − 60 × 86,400 s. Age 60 passes and age 61 fails (AC-6.2, AC-6.6). The query is sargable.

`ageDays` = whole days between `startOfDay(posted_at)` and `startOfDay(now)` in Africa/Lagos, computed in TS with the existing `startOfDay`. Every bound value is a query parameter; nothing is interpolated.

Consumers (each must use the module; QA greps for direct `status = 'ranked'` checks that lack it):

| Consumer | Change |
|---|---|
| `job-postings-query.ts` `rankedRows`, `readPage`, `countMatching`, `ranksOf` | `and visibleSql('p', ctx)` before `row_number()`, so ranks run over visible postings only (AC-3.3). The cursor binding is unchanged: a pre-save cursor still decodes, and hidden rows simply drop out (AC-3.7). |
| `DiscoveryService.listPostings` | Read criteria first, then run in parallel: page, `countMatching`, and **one** aggregate scan returning `hiddenCounts` per first reason, visible `waitingToBeCheckedCount`, visible `recheckableCount` (status `evaluation_failed` or `not_checked`), and the visible ranked / criteria-skipped counts for `criteriaEmptyState`. |
| `DiscoveryService.posting` and `pasteLink` | Return `hiddenReason`; `rank` is null when hidden (AC-3.8, AC-5.7). |
| `PostingEvaluator.evaluate` | **First step**, before the cost-pause check: read the posting and criteria, compute `hiddenReason`. If hidden: no reservation, no model call. Status `checking` → `evaluation_failed` when `evaluation_failure` is set, else `not_checked`; `waiting_to_be_checked` and `evaluation_failed` stay as they are. Return `"hidden"` (AC-7.1). A call already in flight finishes normally. |
| `DiscoveryRepository.waitingIds`, `countWaiting` | Visible only. |
| `DocumentsRepository.createIfRanked` / `insertOnce`, `SubmissionRepository.isRanked`, `SubmissionService` queued-drop check (l.160), `SampleRepository` selection (l.96) | `status = 'ranked' and visible`, evaluated under the existing `job_criteria FOR SHARE` lock, so a concurrent save serialises as it does today (AC-3.9). |
| `NotificationRepository` daily summary skipped list | `and visible` (AC-3.10). The failures list holds Applications and stays unchanged (AC-3.9). |

### Ingestion and backfill (`discovery-pipeline.ts`, readers)

- `DiscoveredPosting` gains `postedAt: Date | null` and `postedDateKind: 'published' | 'updated' | null`. Each reader parses its field from the table above with a strict parser: ISO-8601 with an offset or `Z`; Remotive's offset-less value is read as UTC; a date-only value is read as 00:00 WAT; epoch numbers must be finite integers, seconds or milliseconds by source. Unparseable → null.
- `resolveThroughAts` keeps the board's date when present, else the ATS posting's date (AC-5.2).
- `DiscoveryPipeline.store` applies the AC-5.4 bounds against `clock.now()` at the read: before 2000-01-01 → undated; more than 24 h ahead → undated; ahead by up to 24 h → stored as the read moment.
- New-row path: compute `role_family` (titled and not `not_software_role`) and `seniority_marker`. Pre-filter and unsupported-system skips are stored exactly as today. Otherwise compute `hiddenReason` with the run's criteria, read once per run, and `now`. Visible → `checking` and queued. Hidden → `not_checked`, not queued.
- Existing-row path (insert conflict): `UPDATE job_posting SET posted_at=$1, posted_date_kind=$2 WHERE application_url=$3 AND requisition_id=$4 AND posted_at IS NULL RETURNING id, status` (AC-5.6: nothing else changes, never overwrites). When it backfills a row whose status is `not_checked` and the row is now visible, claim it (`… SET status='checking' WHERE id=$ AND status='not_checked'`) and add it to `postingIdsToEvaluate` (AC-5.8). The evaluator's gate re-checks before any spend.
- Pasted links: `lookUpAtsPosting` carries the date. A known URL still triggers no fetch and no backfill. A non-ATS link stays undated and hidden (P2 default).

### Check again (`POST /v1/job-postings/check-again`)

- Session plus CSRF, like the other dashboard writes. Body `{}` (strict). Response `200 { queued: number }`, `cache-control: no-store`.
- `EvaluationQueue` in the api: a pg-boss producer modelled on `SampleSubmissionQueue` (`migrate:false, supervise:false, schedule:false`). It imports `EVALUATE_POSTING_QUEUE` and **the same queue options constant** as the worker, so `createQueue` never conflicts ("queue policy cannot be changed").
- One transaction: read criteria `FOR SHARE`, run the claiming `UPDATE … RETURNING id` (visible, status `evaluation_failed` or `not_checked`, `evaluation_failure` kept), then `boss.insert(EVALUATE_POSTING_QUEUE, ids.map(…), { db: fromKysely(trx) })`. Rows and jobs commit together. A second press finds the rows in `checking` and queues 0 (AC-7.5). With ~929 rows, one insert statement is enough. The number of rows bounds the work.
- No spend at press time. The worker drains the queue. Each job reserves through the gateway and either runs, waits (cost pause), or fails with the same kind and no spend when a precondition is missing (AC-7.4, AC-7.6).

### Contract changes (`@eve/contracts` v1.18.0)

- `roleFamilySchema`: 13 keys in AC-1.2 display order: `senior_frontend, technical_lead, fullstack, product_engineering, software_engineering, backend, mobile, platform_engineering, devops_platform, people_management, data_ml, solutions_customer, other`. A list cursor issued before the deploy with a family filter may decode as 400, because the normalised family order feeds the binding hash. This is a one-off, acceptable.
- `jobPostingStatusSchema` + `not_checked`.
- `jobPostingSummarySchema` + `postedAt` (ISO | null), `postedOn` (WAT `YYYY-MM-DD` | null), `postedDateKind` (`published|updated|null`), `ageDays` (int ≥ 0 | null), `hiddenReason` (enum | null; always null in list rows). `evaluationFailure` is sent only when the status is `evaluation_failed`.
- `jobPostingsResponseSchema` + `hiddenCounts { offTarget, belowSeniorityFloor, undated, olderThan60Days, total }`, `recheckableCount`, `targetRoleFamilies` (for the filter panel, P7).
- `JOB_POSTINGS_CHECK_AGAIN_PATH = "/v1/job-postings/check-again"`, `checkAgainResponseSchema { queued: int ≥ 0 }`.
- Job criteria request and response + `targetRoleFamilies: RoleFamily[]` (1..13, unique, known) and `seniorityFloor: 'all_levels' | 'hide_entry_level'`, both required in the PUT. `jobCriteriaFieldSchema` + those two. Problems + `too_few_entries` (empty) and `unknown_entry`; existing `duplicate_entry` and `invalid` (non-array) are reused. `DEFAULT_JOB_CRITERIA` gains the defaults.
- Save semantics: `version + 1` on every save, as now. When `minCoreMatchPercent`, `frameworks` and `technologies` are unchanged, the save skips the re-decision SELECT and the status updates (AC-4.2) and only restamps `match_evidence` (the existing single UPDATE). No AI, no fetch, no spend (AC-4.1).

### Data flow

**1. Candidate opens Job Postings (All tab, default criteria).**
GET `/v1/job-postings` → read `job_criteria` → build `ctx` (targets, floor, cutoff = 00:00 WAT − 60 d) → in parallel: the page query with `visibleSql` and ranks over visible ranked rows; the count; one aggregate (`count(*) filter` by `hiddenReasonSql`, visible waiting, visible recheckable, visible ranked and criteria-skipped). The response holds visible rows with `ageDays` and `postedOn`, `hiddenCounts`, `recheckableCount`, and `targetRoleFamilies`. Nothing is written.

**2. Discovery read after deploy (backfill).**
The worker's 08:00 WAT run (or the owner's dev run) reads a board → each posting parsed with `postedAt` → new key: insert with family, marker and status (`checking` + queued, or `not_checked`); existing undated key: guarded backfill UPDATE → if it was `not_checked` and is now visible, claim and queue. `evaluate.posting` → the evaluator's gate (visible?) → reserve → model call → `recordEvaluation` with the reconciled family.

**3. Owner presses Check again (morning, key in place).**
POST check-again → transaction: claim visible failed/not-checked rows → insert jobs → `{ queued: N }`. The worker evaluates each: gate → gateway reserves against the monthly ceiling → ranked/skipped/excluded, or `evaluation_failed` with a failure kind → when the ceiling is reached, the cost pause sets the remaining rows to `waiting_to_be_checked` → `spend.tick` releases only visible waiting rows once the pause ends.

**4. Candidate ticks Data and ML and saves.**
PUT job-criteria → transaction `FOR UPDATE` → families updated, version + 1, restamp only. The next GET's `ctx.targets` includes `data_ml`, so "Senior Data Engineer" appears with its stored status, or as "Not checked yet" if it is `not_checked`. Nothing is queued (AC-4.3).

### Scalability and constraints

- Read cost grows linearly: each list request runs one aggregate scan of `job_posting` plus the ranked window. That is fine to ~50k rows. The first bottleneck is the `row_number()` over visible ranked rows and the aggregate scan on every page load. Fix then: partial indexes on `(posted_at)` and `(status) where status in (...)`, and an aggregate cached per criteria version and WAT day.
- Check again queues every eligible row in one transaction. At 10× (~10k failures) it still fits one insert, but drains at model latency (hours). That is acceptable for one Candidate.
- Multi-Candidate (ADR 0009): criteria are a singleton. EPIC-0002 moves targets and floor per Candidate, and `ctx` becomes per request. Only `visibilityContext` changes.

### Hard-to-reverse decisions

- **Reclassifying existing rows in 0016.** After this, `role_family` reflects the new classifier and `down` cannot restore old values exactly. I keep it because the live rows were never evaluated (0 ranked, 0 match evidence), so nothing of value is lost, and D5 requires it.
- **`posted_at` semantics (published, else updated).** Once backfilled, a value is never overwritten. A later decision to prefer another field would need a re-read of every source. I keep it because AC-5.6 requires never-overwrite, and it is the only defensible stability rule.
- **New status `not_checked`.** It touches the DB check, contract, copy, and every status switch in the web. I keep it because the alternative (overloading `checking`) produces permanently "Checking" rows with no job, which is worse and harder to unwind.
- **Migration number 0016 and merge order.** Kysely refuses an earlier-numbered migration that arrives after a later one has run. If 0016 reaches `main` and runs in production before `0015-retention`, merging 0015 later fails `migrate`. **Merge `slice/09-12-month-expiry` first, or renumber the later-merged one before it runs anywhere.** Local `eve-postgres-1` already has 0015 applied, so 0016 is the only valid local number.
- **Store-time family.** Ranking and visibility now depend on a value fixed at ingestion. Future classifier changes need their own frozen migration (0011 convention). Accepted, and it is already the house pattern.

### Operational notes for DevOps (not deferrals)

- Apply 0016 and restart the worker **together**, before 07:00 UTC (08:00 WAT). The old worker image ignores dates. If it runs the day's discovery, it consumes each board's once-a-day read claim (`claimBoardRead`) without backfilling, and the board stays empty until the next day. The worker restart is reserved for the owner (D12), so the handoff must say this explicitly.
- Compose worker env: `ANTHROPIC_API_KEY: ${ANTHROPIC_API_KEY:-}` and `ANTHROPIC_MODEL: ${ANTHROPIC_MODEL:-claude-haiku-5-5}`. No other change.
- An old api or web image cannot parse `not_checked` or the new family keys. Roll api, web and worker together. A rollback needs `down` (lossy, above).

### What this design defers

- A "Show hidden postings" view (the reasons are derivable now through `hiddenReasonSql`).
- Per-posting Check again, and a cost estimate in the confirmation.
- An on-demand re-read of sources to backfill dates outside the daily read.
- Using Himalayas `expiryDate` or ATS closed signals as a visibility input.
- Indexes and aggregate caching for > 50k rows.
- Per-Candidate targets and floor (EPIC-0002), and the "Senior and above" floor.
- An exemption for pasted links (P2 default: none).

### Public routes changed

`no`. All changed routes are authenticated (`/postings`, `/postings/:id`, `/settings`) and client-rendered as today; one authenticated API route is added (`POST /v1/job-postings/check-again`). SEO stays skipped.

### Cost reporting

Mode: reporting_only. Whole-feature estimate: **Estimate unavailable**: this session has no model pricing or attempt telemetry for the planned roles. Actual cost unavailable. Live AI spend for Check again is excluded (D12). The existing USD 50 monthly ceiling bounds it.

### TL;DR for downstream agents

The epic stays in the modular monolith. Hidden is a read-time predicate from one module, `apps/api/src/discovery/visibility.ts`, with a SQL fragment and a TS twin plus an agreement spec. It compares stored facts (`role_family` and new `seniority_marker`, both from the title at store time; new `posted_at`/`posted_date_kind`) with the singleton `job_criteria` (new `target_role_families`, `seniority_floor`) and a WAT cutoff (00:00 WAT − 60 days). It is never stored. Migration `0016-role-relevance` adds the columns, adds status `not_checked`, reclassifies every titled row with a frozen copy of the 13-family classifier, writes seniority markers, logs counts, and leaves every row undated, so the board is empty until the next discovery read backfills dates through a guarded `UPDATE … WHERE posted_at IS NULL`. Verified live source fields: Greenhouse `first_published`/`updated_at` (ISO), Lever `createdAt` (epoch ms), Ashby `publishedAt` (ISO, no `updatedAt`), Himalayas `pubDate` (epoch **seconds**), Remote OK `date`/`epoch`, WWR RSS `pubDate` (RFC 822), Remotive `publication_date` (no offset, read as UTC). Check again is `POST /v1/job-postings/check-again`: one transaction claims visible failed and not-checked rows with an `UPDATE … RETURNING` and enqueues them transactionally into `evaluate.posting`. That claim is the only dedupe, because pg-boss `standard` queues ignore `singletonKey`. Contracts go to v1.18.0. No public route changes.
- **Engineer:** every path that ranks, counts, creates an Application, selects a sample, releases waiting postings, or calls the model must use `visibility.ts`. The evaluator checks visibility *first* and leaves a hidden posting's state as it was before the attempt.
- **DevOps:** add the two Anthropic env vars to the worker. Ship migration 0016 and the worker restart together, before 08:00 WAT, or that day's board reads are spent without backfill. Merge `0015-retention` before 0016 or renumber.
- **Security:** the new POST is a CSRF-protected bulk spend trigger bounded by the existing ceiling and by the DB claim. Posted dates are untrusted input, parsed strictly and bounded (2000-01-01 to read time + 24 h); they are never echoed raw.

No BLOCKER lines. Non-blocking notes for the PM and Gherkin: AC-5.2's Ashby `updatedAt` fallback does not exist in live data; Himalayas `pubDate` is epoch seconds; Remotive dates carry no offset and are read as UTC; Lever `createdAt` is the posting's creation time, so evergreen Lever postings hide as older than 60 days.
