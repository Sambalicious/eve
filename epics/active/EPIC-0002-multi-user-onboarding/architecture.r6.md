# EPIC-0002 Architecture r6 addendum: Job criteria fold into Job Preferences

This amends `architecture.r4.md` and `r5-addendum.md`. Where they disagree, this note wins. Inputs: `prd.r6.md` (authoritative for D20, R6-1 to R6-5), `owner-decision-d20.md`, `prd.r4.md`, `r5-addendum.md`, `design-spec.r6.md` (Open design question 2), `main` at `86637ae`, branch `epic-0002/slice-a0-a1` at `872ce17` (read only).

Code facts this note relies on, checked today:

- `main` ends at `0015-retention`. The A1 branch has not merged `main` yet and still holds `0015` to `0018`. Under D19 it renumbers when it merges. If it merges next, it becomes `0016` to `0019`.
- A1 stores Job Preferences as `job_preferences (candidate_id pk, version, values jsonb)` plus `job_preferences_version (candidate_id, version, values, saved_at)` (`0017-owner-preferences.ts`). The values are jsonb keys, not columns. r4's "`job_preferences.title_keyword` column" is already `values.titleKeyword`. This note keeps that shape: the three criteria fields become keys in `values`.
- The `job_criteria` row lock is taken in five places on the A1 branch at `872ce17` (one FOR UPDATE, four FOR SHARE; `shareCriteria` in `submission.repository.ts` is one site with three callers): `JobCriteriaRepository.saveAndRedecide` (FOR UPDATE); `DiscoveryRepository.recordEvaluationOnce` (FOR SHARE, `discovery.repository.ts:325`); `SubmissionRepository.shareCriteria` (`submission.repository.ts:322`, used by `claim`, `dropQueuedUnlessRanked` and `markSubmitting`); `SampleRepository.shareCriteria` (`sample.repository.ts:49`); `DocumentsRepository.createIfRanked` (`documents.repository.ts:63`).
- `submission_event.kind` is free text with no CHECK constraint (`0006-submission.ts:83`). No contract enum carries event kinds, and the web reads none. The only reader of a drop kind is `dailySummaryFacts` (`notification.repository.ts:312`), which selects `queued_posting_dropped` for the summary's Dropped list.
- The current contract on `main` is v1.17.0. On the A1 branch it is v1.16.0.

### Core technical problem

One save now changes three kinds of rule (title keyword, excluded families, Match line plus technology lists) that today follow two different re-decision behaviours under two different locks. The save has to settle in one transaction everything that stored data can settle, send to waiting only what needs a paid Match, and never let an automatic claim act on a decision the save is about to change. The migration has to do all of this to live data with zero verdict changes: copy the row, map the version stamp, drop the old table.

### Architecture decision

No change of pattern. It stays the modular monolith with per-Candidate transactions under `TenantDatabase.run`. The fold removes a module (`job-criteria`). It adds none. The re-decision stays a pure function over stored rows, called inside the repository transaction, which is the pattern EPIC-0004 built and tested. I rejected a queue-based re-decision (save writes, worker re-decides later). It would bring back the "two behaviours" problem D20 exists to remove, and the page would show stale statuses between save and worker.

### Slice split (new)

r4 sized B as L before the fold. With the fold it comes to about 12 to 14 days, over the L ceiling. I split it into two slices. Each ends green and deployable.

- **B1 Job Preferences in rules** (r4 B as written, minus anything that touches `job_criteria`). Eligibility, tiers, keyword, families, four tabs, "Frontend" label, `/me/preferences` without the criteria fields. The keyword and family part of R6-3 (skip at save, return to waiting) is built here.
- **B2 Fold** (everything in this note that touches `job_criteria`). Migration, criteria fields in `/me/preferences`, steps 7 and 8 joined into the save's re-decision, lock moved, routes removed, Stack posts readers, the form group.

Between B1 and B2, a Candidate still has two saves. That is the state `main` has today, so B1 introduces no new inconsistency.

### Migration (B2, "fold")

Number: the next free number on `main` when B2 merges (D19). Example: if A1 merges as `0016` to `0019` and B1 adds `0020-preferences-version`, B2 is `0021-fold-job-criteria`. Pure SQL, no app imports. It runs in the migrator's one transaction. RLS is forced, so the migration sets `eve.candidate_id` for each Candidate in turn, as `0017` does for the owner.

1. **Preflight (refuse, change nothing).** Count Candidates with a `job_criteria` row and no `job_preferences` row whose values differ from the R5-1 defaults (70, `[]`, `[]`). If the count is not zero, throw `fold_preflight_unfinished_wizard`. Such a row exists only if C merged before B2 and an invitee changed criteria before finishing step 3. Default rows need nothing: they gain no Job Preferences, and the migration does not copy or keep them (D23, R6-AC2). There is no carry-over in any case. An invitee's step 3 starts at whatever `GET /me/preferences` returns, and for a Candidate with no record that is always 70 with empty lists (see API contract). The one non-default case is refused loudly, and the operator resolves it before B2 deploys.
2. **Copy.** For each Candidate with both rows, let N be `job_preferences.version`. Build `values || jsonb_build_object('minCoreMatchPercent', jc.min_core_match_percent, 'frameworks', to_jsonb(jc.frameworks), 'technologies', to_jsonb(jc.technologies))`. `to_jsonb(text[])` keeps order and bytes. Insert `job_preferences_version` (N+1) with those values. Update `job_preferences` to version N+1 with the same values. The owner goes from 1 to 2. Version 1's row is untouched.
3. **Audit column.** Add `job_preferences_version.migrated_criteria_version integer null`. Set it on the N+1 row to `jc.version`. Null on every other row, forever.
4. **Stamp.** Rename `match_evidence.criteria_version` to `preferences_version`. For each Candidate: rows stamped `jc.version` get N+1; every other row gets 0 ("decided before the fold"). `threshold` and `criteria_technologies` are not touched. `candidate_posting.preferences_version` (added in B1, default 0) is set to the evidence stamp where evidence exists, else left alone.
5. **Drop.** Drop the `job_criteria` table, its policy and its index. Drop the dead `evaluation_setting.match_threshold` (r5).
6. **No other write.** No `candidate_posting.status` or `skip_reason`, no Application, no outbox row, no spend row.

`down` exists for development only. It recreates `job_criteria` from each Candidate's current preferences values, with `version` taken from `migrated_criteria_version` when the current version is still N+1, else 1. It reverses the rename and drops the audit column. A production rollback is a backup restore (DevOps below).

Classification lists: `CANDIDATE_TABLES` lives in the frozen `0015-multi-candidate.ts`. The RLS catalog test must stop treating it as the live list. B2 adds `db/candidate-tables.ts` (the live list, without `job_criteria`). The catalog test reads that file. The A1 migration test keeps importing the frozen one.

Migration test (`test/fold-job-criteria-migration.int-spec.ts`). It seeds at the migration before B2 with: owner preferences v1; `job_criteria` 85 / `["React","Next.js"]` / `["TypeScript"]` / version 3; evidence stamped 3 and 0; postings with `technologies` `null`, `[]` and a list in every status; one queued automatic Application. It also adds a second Candidate with preferences and default criteria, and a second Candidate with default criteria and no preferences (preflight passes). A separate test uses a non-default no-preferences row, and the preflight refuses with the schema unchanged. Assertions: R6-AC2 to R6-AC4 byte-equal; `job_criteria` absent; `match_threshold` absent; a rollback test with an injected failure at step 5.

### Save and re-decision (R6-3)

`PUT /me/preferences` runs `PreferencesRepository.saveAndRedecide(baseVersion, values)` in one `CandidateTx`, with the built `SAVE_TIMEOUTS` (lock 3 s, statement 10 s):

1. `select version from job_preferences where candidate_id = $c for update`. If version ≠ `baseVersion`: 409 `preferences_stale`, roll back, nothing written, nothing re-decided (R6-AC7).
2. Insert `job_preferences_version` (V = version + 1). Update `job_preferences`.
3. Read this Candidate's `candidate_posting` rows with `status in ('ranked','skipped','excluded')`. Exclude rows whose `job_posting.prefilter_skip` is set and rows with `skip_reason = 'unsupported_application_system'` (stored at first store, never evaluated, so treated as a pre-filter). Join `job_posting.role_family`, `title_folded`, the string technology names (the SEC-008 SQL as built). Left join `match_evidence`. `waiting_to_be_checked`, `checking` and `evaluation_failed` are never read.
4. Pure `redecideForSave(rows, preferences)` in `apps/api/src/preferences/redecide.ts`. It replaces `job-criteria/redecide.ts` and calls the existing `decideJobCriteria`. For each row:
   - Fails step 2 (`role_family` excluded) → `skipped` / `excluded_role_family`. Else fails step 3 (`keywordRule`) → `skipped` / `keyword_mismatch`. This applies to any status, including `excluded`, because step 2 and step 3 come first in R6-2.
   - Was `excluded_role_family` or `keyword_mismatch` and now passes both → `waiting_to_be_checked`, `skip_reason` null. The next `spend.tick` release evaluates it under `paidAllowed`.
   - Passes both and `isRedecidable` (as built: ranked, or `weak_core_match` / `technology_mismatch`, with `total_count > 0`) → steps 7 and 8 from stored counts and names.
   - Anything else keeps its row.
5. Write only changed rows (`status`, `skip_reason`, `skip_detail = null`, `preferences_version = V`) and changed `match_evidence` verdicts. Stamp `threshold`, `preferences_version = V` and `criteria_technologies` on every ranked or skipped row with evidence, as built.
6. No Application row, no AI call, no fetch, no spend entry. Queued Applications are dropped at claim time (R6-4), never here (EPIC-0004 AC 5.8 stands).

A save that fails anywhere rolls back everything (R6-AC11). Every statement names `candidate_id` and runs under forced RLS (R6-AC12). Budget: one indexed scan of one Candidate's postings plus two `unnest` updates. That is the same cost as the built criteria save, with two more stored columns read. It stays inside EPIC-0004's 5-second save budget at the 20,000-posting design ceiling.

B1 builds steps 1 to 5 without the step 7 and 8 branch. B2 adds that branch and deletes `JobCriteriaRepository.saveAndRedecide`.

**Evaluator (R6-AC4, AC 5.10 widening). Owner: B1.** The widening to the keyword and family ships in B1, because B1's save already skips by keyword and family (R6-3). Without the widening, B1 would open a race: a save skips a posting, then an evaluation that read the older version records it as ranked. A slice must not ship a race its own save creates. B2 changes only which version the check reads.

- B1: `recordEvaluationOnce` takes `job_preferences` FOR SHARE, then `criteriaRow(...).forShare()` (lock order below). If the preferences version read at the start of the evaluation is older than the current one, it re-decides steps 2 and 3 under the current preferences before writing. If the criteria version moved, the built AC 5.10 re-decides steps 7 and 8, as today. It stamps `candidate_posting.preferences_version` with the current preferences version and `match_evidence.criteria_version` with the current criteria version.
- B2: one lock (`job_preferences` FOR SHARE) and one version. If the version read at the start is older than the current one, it re-decides steps 2, 3, 7 and 8 under the current version, and stamps the current version on both. The stamp mapping of R6-AC4 (current stamp to N+1, others to 0) is the B2 migration.
- Both: the Eligibility verdict computed at the start stands (r4 AC 4.23).

For the Gherkin writer: the keyword and family race scenarios (`job-postings-per-candidate.feature` "A keyword saved during an evaluation run applies before the run records its verdicts", `job-criteria-in-preferences.feature` "An evaluation that read an older version applies a keyword saved before it records") are `@slice-B1`. Scenarios on the single-version stamp, the migrated stamp and a Match line or list saved mid-run under the folded record are `@slice-B2`.

### Lock order and SEC-014 (R6-4)

One order for every Candidate transaction:

1. `job_preferences` row: FOR UPDATE by the save; FOR SHARE by the evaluator record, `claim` (automatic), `dropQueuedUnlessRanked`, `markSubmitting`, `createIfRanked` and the sample path (`SampleRepository.sharePreferences`).
2. `application` row (FOR UPDATE).
3. `candidate_posting`, `match_evidence`.
4. `submission_day`.
5. `control_state` FOR SHARE, then spend rows (the ledger's own order, unchanged).

The save takes only step 1 and step 3, so it cannot deadlock with a claim. One helper, `sharePreferences(trx)` in `apps/api/src/preferences/preferences-lock.ts`, replaces both `shareCriteria` copies. It uses `executeTakeFirstOrThrow`. A Candidate with no Job Preferences (an invitee before step 3) has no queued Applications, so a throw there means corrupt state and is right to fail closed.

In B1 (before the fold), claims take `job_preferences` FOR SHARE, then `job_criteria` FOR SHARE. Each save takes only its own row FOR UPDATE, so no cycle exists. B2 removes the second lock.

Drop event. In `dropUnlessRanked`, `dropClaimed` and the unlocked check in `SubmissionService.submit`, the event kind is decided by why the posting is not ranked:

- `queued_posting_preferences_changed`: `skip_reason` in (`excluded_role_family`, `keyword_mismatch`, `weak_core_match`, `technology_mismatch`), or status `excluded`, or the r4 Eligibility re-check against the current version fails.
- `queued_posting_dropped`: every other non-ranked state.

> **D47 (owner decision, 2026-10-31).** Narrows the first bullet after the merge with `main` at `0422b14` (apply anyway bounds, contract v1.24.0 and `apply-anyway.feature` :418 log `queued_posting_dropped` for every drop). `queued_posting_preferences_changed` is logged only for the causes B1 added: `skip_reason` `keyword_mismatch`, `skip_reason` `excluded_role_family`, and a failed r4 Eligibility re-check against the current version. A drop caused by `weak_core_match`, `technology_mismatch` or status `excluded` logs `queued_posting_dropped`, as do closed, hidden and override-mismatch drops. Every drop carries the v1.24.0 `detail`. The "Known limit" below no longer applies, because `weak_core_match` is not in the list.

Known limit: a `weak_core_match` produced by re-evaluating after a Career Profile change also logs `queued_posting_preferences_changed`. I accept that. Both kinds mean "no longer passes your rules", and telling them apart needs a per-Application verdict snapshot, which Owner question 1 already defers.

`dailySummaryFacts` selects `kind in ('queued_posting_dropped', 'queued_posting_preferences_changed')`, so the owner's Dropped list does not lose criteria-caused drops. No migration is needed, because the column has no CHECK. The SEC-014 and SEC-017 tests in `test/submission.int-spec.ts` (the criteria-caused drops at about lines 1437, 1476, 1502 and 1628) move to the `job_preferences` lock. Under D47 they expect `queued_posting_dropped`, because their drops are Job criteria skips (`weak_core_match` or `technology_mismatch`) (2026-11-01, N-01).

#### B1 amendment (threat model F-TM-03), 2026-10-28

This amendment replaces the paragraph "In B1 (before the fold) ..." above. That paragraph was wrong: it counted only row locks on `job_preferences` and `job_criteria`. It missed that both saves also update the same `candidate_posting` rows.

Gap, checked against `cd108b0`:

- `JobCriteriaRepository.saveAndRedecide` locks only `job_criteria` FOR UPDATE (`apps/api/src/job-criteria/job-criteria.repository.ts:62`). It reads ranked and skipped rows (`:117-126`). It then writes `status` and `skip_reason` by `(candidate_id, job_posting_id)` alone (`:87-91`), with no check on the status it read.
- The B1 preferences save locks only `job_preferences` FOR UPDATE and writes the same rows (step 1 and step 5 above).
- Neither save waits for the other. Suppose the criteria save reads row X as `skipped` / `weak_core_match`, and a preferences save then commits X as `keyword_mismatch`. The criteria save's update waits on X's row lock, then writes `ranked` over the keyword skip. An automatic claim can then submit a title without the saved keyword (D15). If the two saves update overlapping rows in different orders, they deadlock (40P01, a 500).

B1 lock order. It applies to every Candidate transaction that writes a `candidate_posting` decision or reads both rows:

1. `job_preferences` row. FOR UPDATE: the preferences save only. FOR SHARE: the Job criteria save (new), `recordEvaluationOnce`, `claim` (automatic), `dropQueuedUnlessRanked`, `markSubmitting`, `createIfRanked`, `SampleRepository` prepare, and `checkAgain`. Every path that takes the `job_criteria` lock also takes this row first.
2. `job_criteria` row. FOR UPDATE: the Job criteria save only. FOR SHARE: the same paths as step 1, except the preferences save, which never takes it.
3. `application` row, FOR UPDATE.
4. `candidate_posting` and `match_evidence` rows. Then `job_posting` FOR UPDATE: evaluator only, as built (`discovery.repository.ts:520`).
5. `submission_day`.
6. `control_state` FOR SHARE, then spend rows (the ledger's own order, unchanged).

Rule: no transaction takes a `job_criteria` lock without first holding `job_preferences` FOR SHARE in the same transaction. A source test checks this. Every `job_criteria` lock in `src/`, including `forShare()`, `forUpdate()` and `visibilityContext(..., "share")`, must follow `sharePreferences` in the same transaction. Paths that write `candidate_posting` without either lock (`hideIfHidden`, `deferIfNotAllowed`, `moveToChecking`, `markFailed`, `markWaiting`, `claimNotChecked`) touch only `checking`, `not_checked`, `waiting_to_be_checked` and `evaluation_failed` rows. Neither save reads or writes those statuses, so they stay as built.

Why this order has no cycle:

- The preferences save takes step 1 FOR UPDATE, then step 4. It takes no other lock.
- The criteria save takes step 1 FOR SHARE, step 2 FOR UPDATE, then step 4.
- The two saves conflict at step 1, before either touches a posting row, so they run one after the other. The second save reads postings only after the first has committed, so it sees the first save's decisions. Under READ COMMITTED, each statement reads the latest committed data.
- Claims, the evaluator, create, sample and check-again take steps 1 and 2 FOR SHARE in the same order. A criteria save that holds step 2 FOR UPDATE makes them wait at step 2. It never waits on a lock they hold at steps 3 to 6.
- `SAVE_TIMEOUTS` (3 s lock wait) stays shorter than `CLAIM_TIMEOUTS` (5 s). SEC-014 and SEC-017 are unchanged: a claim still reads the posting only after both saves have committed, and drops the Application by the drop-event rules above.

B2 removes step 2, the Job criteria save, its route and every `job_criteria` lock. The order becomes the five steps listed at the top of this section.

Job criteria save rule (B1 only). The lock order alone stops the overwrite. It does not stop a criteria save from ranking a row that fails the current keyword or family rule, for example a row decided before B1 deployed. So `JobCriteriaRepository.saveAndRedecide` changes as follows:

1. Call `sharePreferences(trx)`, then lock `job_criteria` FOR UPDATE. Parse the current preferences with `preferencesValuesSchema`. If the parse fails, refuse the save and write nothing (fail closed, TM-B1-14).
2. Rows already skipped as `keyword_mismatch` or `excluded_role_family` are never re-decided, written or restamped by this save. They stay skipped with the same reason. Only the preferences save returns them to waiting. The criteria save never sends a row to `waiting_to_be_checked`.
3. Rows that `isRedecidable` selects (ranked, `weak_core_match`, `technology_mismatch`) run R6-2 step 2 and then step 3 under the current preferences before steps 7 and 8, as the preferences save does. A row whose family is `excluded` becomes `skipped` / `excluded_role_family`. Otherwise a row that fails `keywordRule` becomes `skipped` / `keyword_mismatch`. Only rows that pass both go on to `decideJobCriteria`. Each row this step re-skips also gets `candidate_posting.preferences_version` set to the current version. The save never writes `ranked` for a row that fails step 2 or step 3.
4. Eligibility (status `excluded`) and every pre-filter skip are not re-decided, as built. `isRedecidable` already leaves them out.
5. Add a guard to the `candidate_posting` update: `and cp.status = c.old_status and cp.skip_reason is not distinct from c.old_reason`. With the lock order this never matches zero rows. If it does, that shows a lock-order bug. The save then throws `job_criteria_save_conflict` and rolls back. It never writes over a newer decision.
6. Steps 2 and 3 use the same pure functions as `redecideForSave` (`apps/api/src/preferences/redecide.ts`). There is one implementation and no copy.

Race tests, B1 (`apps/api/test/preferences-criteria-race.int-spec.ts`):

- (a) Hold a preferences save open after its posting update. It sets keyword "react", so X "Senior Vue Engineer" (stored 7 of 10, `weak_core_match`) moves to `keyword_mismatch`. Start a criteria save that lowers the minimum to 60, which on its own would rank X. Release. X ends `skipped` / `keyword_mismatch`. The criteria save waited on `job_preferences`.
- (b) The reverse order: the criteria save holds first, then the preferences save runs. Same final state.
- (c) Family variant: "mobile" set to `excluded`. X ends `excluded_role_family`.
- (d) 50 random interleavings of both saves over 200 overlapping postings. No 40P01, no 500, and every posting's final state equals running the two saves one after the other in commit order.
- (e) Pre-B1 stale row: X is `weak_core_match` with a saved keyword it fails, and no preferences save runs. A criteria save that would rank X writes `keyword_mismatch` instead.
- (f) A source test: every `job_criteria` lock follows `sharePreferences`.

BLOCKER[gherkin] (open). No scenario covers a Job criteria save racing a preferences save. The only concurrent save scenario, `job-criteria-in-preferences.feature:841`, covers two first saves. Add the following to `job-criteria-in-preferences.feature` under "Re-decision at save":

```gherkin
  @concurrent @r6 @ac-R6-10 @slice-B1
  Scenario Outline: A Job criteria save at the same time as a preferences save never ranks a posting the preferences skip
    Given "<posting>" classified "<family>" is skipped for Kofi as "weak_core_match" with stored core Match 7 of 10
    And Kofi's minimum core Match is 80
    When Kofi saves <preferences change> in Job Preferences and minimum core Match 60 in Job criteria at the same time
    Then both saves are applied
    And "<posting>" is skipped for Kofi as "<reason>"
    And neither save fails with a server error

    Examples:
      | posting                 | family   | preferences change                    | reason               |
      | Senior Vue Engineer     | senior_frontend | the title keyword "react"             | keyword_mismatch     |
      | Senior Android Engineer | mobile          | tiers with "mobile" set to "excluded" | excluded_role_family |

  @happy @r6 @ac-R6-10 @slice-B1
  Scenario: A Job criteria save never ranks a posting that fails the saved keyword
    Given Kofi's saved title keyword is "react"
    And "Senior Vue Engineer" is skipped for Kofi as "weak_core_match" with stored core Match 7 of 10
    When Kofi saves minimum core Match 60 in Job criteria
    Then "Senior Vue Engineer" is skipped for Kofi as "keyword_mismatch"
    And it is not "waiting_to_be_checked"
```

#### B1 amendment (threat model F-TM-04): migration 0025, 2026-10-28

Note for the backend engineer, who owns the contract and the migration. Update the "Owner migration value shape" section of `api-contract-b1.md` to match.

Facts checked at `cd108b0`:

- `ownerValues` (`0018-owner-preferences.ts:32-56`) stores `excludedRoleFamilies: []`. That key is not in the strict 17-key `preferencesValuesSchema` (`packages/contracts/src/preferences.ts:179-207`).
- `preferredPay.currency` comes from `preferred_net_pay.currency` (`:104`). That column is checked only against `^[A-Z]{3}$` (`0002-career-profile.ts:110`), not against `PAY_CURRENCIES` (20 codes). The amount is `numeric(12,2)`, which allows 10 integer digits. The schema allows 9.
- `timeZone` and `latestWorkHour` come from `evaluation_setting` (`:102-103`). `hours_time_zone` has no CHECK (`0004-discovery.ts:28`). `hours_cutoff` allows `00:00` to `00:59`. `isLatestWorkHour` refuses those (`preferences.ts:125-127`, hours 01 to 23 only).

Decision. Migration 0025 rewrites the Operator's current value to version 2. It is pure SQL, with no app imports, and runs in the migrator's one transaction.

1. Rewrite. Set `seniorityLevels` to `["junior","mid","senior","staff","principal"]`. Add `software_engineering`, `platform_engineering`, `data_ml` and `solutions_customer` at tier 3. Remove `excludedRoleFamilies`. Keep every other key byte-equal, including `timeZone`, `latestWorkHour`, both pay objects and `titleKeyword`. A byte-equal time zone means v2 does not count as a D41 change.
2. Preflight on the rewritten value, before any write. Refuse unless all of these hold:
   - The key set is exactly the 17 v1.23.0 keys.
   - `roleFamilyTiers` holds exactly the 13 catalog keys, each 1, 2, 3 or `"excluded"`, and at least one is not `"excluded"`.
   - Both `payFloor.currency` and `preferredPay.currency` are in the 20 codes, frozen as a literal list in the migration.
   - Both amounts match `^\d{1,9}\.\d{2}$`.
   - `latestWorkHour` matches `^(0[1-9]|1\d|2[0-3]):[0-5]\d$`.
   - `timeZone` is `UTC` or in a frozen literal list of zone names. Copy that list from `Intl.supportedValuesOf("timeZone")` on the repo's pinned Node when you write the migration. Do not use `pg_timezone_names`, which differs from ICU.
3. Fail closed. A refusal throws `owner_preferences_migration_refused: <field>`. The message names the field, never the value. Nothing is written, and the schema stays at 0024. The Operator fixes the source row (`preferred_net_pay` or `evaluation_setting`) and runs it again. The migration never coerces a value, for example by mapping NGN to USD or `00:30` to `01:00`. Coercion would change a verdict without notice.
4. Write. Insert `job_preferences_version` v2, then update `job_preferences` to v2. Leave v1 untouched. Set `eve.candidate_id` to the Operator only, and reset it to `''` before the marker, as `0018` does. Add `candidate_posting.preferences_version integer not null default 0`. Write nothing else: no other Candidate, no posting status, no Application, outbox row or spend row.
5. Tests, extending TM-B1-15:
   - After 0025, v2 parses with `preferencesValuesSchema`.
   - The only diffs from v1 are the two changed keys and the removed key.
   - One refusal case each for currency `NGN`, amount `1234567890.00`, latest hour `00:30`, an unknown zone `Mars/Base`, and a leftover extra key. Each leaves the schema at 0024 and writes no row.
   - A test that the frozen currency list equals `PAY_CURRENCIES`. When the contract adds a currency, a later migration copies the list. 0025 stays frozen.

F-TM-01, F-TM-02 and F-TM-05 stay with the implementer, as the threat model assigns them.

### API contract (B1 and B2)

Contract version: one minor bump per slice, numbered from `main` at merge time, like migrations. Today that makes B1 v1.18.0 and B2 v1.19.0. The r4 text "expected v1.13" is stale. `@eve/contracts` is internal, and the API and the web ship in one deploy, so removed schemas are deleted, not deprecated.

B2 changes:

- **Removed:** `GET` and `PUT /v1/candidate-settings/job-criteria`, with `JOB_CRITERIA_PATH`, `jobCriteriaResponseSchema` and the `JobCriteriaController`, `JobCriteriaService`, `JobCriteriaRepository`, `JobCriteriaModule` (and its import in `app.module.ts`). A request gets the framework's 404, like any unknown route. An old browser tab gets 404 on its next criteria read and recovers on reload.
- **`GET /me/preferences`** adds `minCoreMatchPercent` (int 1 to 100), `frameworks` and `technologies` (string arrays, trimmed as typed, saved order). Always present.
- **`GET /me/preferences` with no record** (an invitee before step 3): 200 with `version: null` and the step 3 defaults, which from B2 include `minCoreMatchPercent: 70`, `frameworks: []` and `technologies: []` (R5-1, R6-AC14). Nothing is written by the read. The values come from one server constant, `STEP3_DEFAULTS` in `apps/api/src/preferences/preferences-defaults.ts`, never from a leftover `job_criteria` row; the client does not hard-code them. The first `PUT` sends `baseVersion: null` and creates version 1; a non-null `baseVersion` with no record, or `null` with a record, gets 409 `preferences_stale`. A request that omits `baseVersion` is a 400 validation error (the field is required and nullable), never treated as `null`. Two first saves racing: the insert relies on the `job_preferences` primary key `candidate_id`; the loser's unique violation is mapped to 409 `preferences_stale`, nothing written.
- **`PUT /me/preferences`** requires all three, with the rest of the record and `baseVersion`. The rules are EPIC-0004 AC 2.2, 2.3, 2.7, 3.1 to 3.3 and 3.7, built from the existing `isAllowedJobCriteriaEntry`, list schema and `findDuplicateEntries`, which stay in `packages/contracts/src/job-criteria.ts` and are composed into `preferencesRequestSchema`. Field errors: the preferences `fieldErrors` field enum gains the three names, and the problem enum gains the six built values. Both are produced by the built `jobCriteriaFieldErrors` logic, renamed `criteriaFieldErrors`. API and MSW keep calling one function (CR-07). Any error refuses the whole save.
- **Rate limit:** `JobCriteriaSaveLimiter` and its guard become `PreferencesSaveLimiter` / `PreferencesSaveLimitGuard` on `PUT /me/preferences`: 10 per minute per session, 429 with the built code, nothing written (R6-AC6). This applies from B1, because B1 saves already re-decide.
- **`GET /me`:** `preferencesVersion` for the owner reads 2 after B2.

**404 registry** (`test/cross-candidate.cases.ts`): B2 removes both job-criteria cases and the `/v1/candidate-settings/job-criteria` entry in `COVERED_PREFIXES`. It adds a case to the `/me/preferences` PUT case (written in B1): "B's save re-decides only B's postings; A's record, version, posting statuses and queued Applications are byte-equal". New test: both removed routes return 404 for a signed-in Candidate, and neither appears in the registry.

### Stack posts readers (B2)

`StackPostsRepository.criteria()` (`stack-posts.repository.ts:132`) and `StackPostsSummaryReader.read` (`stack-posts-summary.ts:56`) read the lists through one exported helper, `readCriteriaLists(tx, candidateId)` in `apps/api/src/preferences/preferences-read.ts`. The helper parses `values->'frameworks'` and `values->'technologies'` with the contract list schema. No row returns `[]` and `[]`, which is today's fallback and the R5-1 empty state. A stored value that fails the parse also returns empty lists and logs `preferences.parse_failed`. It fails closed to no search links and never throws inside the summary.

The summary's "Add job criteria" link stays `/settings#job-criteria`, because the design spec gives the group `id="job-criteria"`. No email copy changes. In `stack-posts-separation.spec.ts`, `SEPARATED` replaces `"job-criteria"` with `"preferences"`.

### r5 K9 updated

With B2 merged before C, accept-invite creates no `job_criteria` row and no Job Preferences. Step 3 creates the record (version 1) with the criteria group at 70, `[]`, `[]` (R6-AC14). The Candidate catalog assertion becomes: "every Candidate whose step 3 is complete has exactly one `job_preferences` row; no `job_criteria` table exists". If C merges first, K9 stands as r5 wrote it, and the B2 preflight covers the leftovers.

### Alert feeds verification basis for non-Operators (new, slice C)

Decision: the API withholds it. Owner decision D24 (2026-10-23) confirmed this as decided. In `GET /v1/stack-posts/alert-feeds`, `verification.verificationBasis` becomes `string | null`. It is the stored text for the Operator and `null` for every other Candidate. `verifiedOn` and `updatedAt` stay. `StackPostsService.feeds` gets the session's role and maps the field there.

Why: the basis is free text the Operator wrote for their own record, and it can name people or sources. Hiding it only in the UI leaves it in every invitee response, readable in devtools. Before C, the Operator is the only Candidate, so the change lands in C with that slice's contract bump. The r5 registry row for `GET /v1/stack-posts/alert-feeds` gains: "B's response has `verificationBasis: null`; the Operator's has the text". The export (G) never includes the record, because it is shared.

### B1 amendment (code review CR-B1-01): work-question step 6, 2026-10-31

This amendment replaces step 6 of the decision order and the "Fail-safe property" in `architecture.r4.md` ("Work-authorization and sponsorship answers under Job Preferences", :290-305). Steps 1 to 5, the answer values, the place sets and the A0 label set do not change.

The fault was in r4. Step 6 answered `not_authorized` whenever an exclusion prefix applied. For a Candidate authorized in more than one country, "Are you authorized to work outside Nigeria?" with `[NG, GB]` answered "No", which is false. The code followed r4 exactly. Slice 5 could not produce this answer, because `onlyNigeria` sent every setting other than Nigeria alone to `unclear`. A second path has the same root: an `OTHER_PLACES` entry with no country code. "In any other country?" with `[NG, GB]`, or "in the EU?" with `[NG, DE]`, also answered "No".

**Step 6 (replaces r4 step 6).** Here "excluded" and "remainder" are the same values steps 3 to 5 use.
- 6a. An exclusion prefix applies. The answer is `not_authorized` only when the Candidate has exactly one authorized country (`ctx.authorized.length === 1`). That country is then the excluded one, because `EXCLUDED_FROM_AUTH` holds authorized formal names only. Otherwise the answer is `unclear`.
- 6b. No exclusion prefix applies and the remainder names an `OTHER_PLACES` entry. The answer is `not_authorized` only when no matched entry covers an authorized country. Otherwise it is `unclear`. The places each entry covers:
  - An entry naming a country covers that country. Entries for authorized countries are already removed from `OTHER_PLACES(ctx)`, so these entries never cover one.
  - `europe`, `european union`, `eea`, `schengen` and the short form `eu` cover `REGION_MEMBERS.europe`. That list is wider than the EU, which is the safe direction.
  - `any (other )?country` covers every country except `ctx.home`. It therefore covers an authorized country exactly when `ctx.authorized.length > 1`.
  - **Qualified-name guard (SEC-B1-2-01, 2026-11-01).** This check runs before the coverage check. The remainder is scanned for every `OTHER_PLACES` match, left to right, as the regex finds them. A match counts only as a whole place name. If any match is immediately preceded by a place qualifier, the answer is `unclear`. A place qualifier is one of `new`, `north`, `northern`, `south`, `southern`, `east`, `eastern`, `west`, `western`, `upper`, `lower`, `central`, `greater`, `little`, followed by whitespace or a hyphen. The qualifier is checked against the text just before the match, so it is never part of the match. A match that already includes such a word, such as `northern ireland`, `south africa` or `new zealand` while that entry is in the context, is preceded by its own context word ("in", "the") and is unaffected. The guard applies in every context, `[NG]` included.
- 6c. Otherwise → `unclear`.

**Why the guard, not a list of sub-national names (SEC-B1-2-01).** The fault: 6b judged coverage from the matched entry alone. A longer place name inside an authorized country can contain another listed country's name. Examples: GB authorized and "Northern Ireland" (matches `ireland`, because the GB entry holding `northern ireland` is removed for GB), `[NG, US]` and "New Mexico" (`mexico`) or "New England" (`england`), AU authorized and "New South Wales" (`wales`). Each gave a new false "No". Option (a), stripping the authorized countries' compound names, needs a list of every such name for every country and fails open on any name the list misses. The guard needs no per-country list and fails closed to `unclear`. Its cost is that a few true "No" answers become `unclear`. For example, `[NG]` "Are you authorized to work in New Mexico?" was "No" in slice 5 and is now `unclear`. `unclear` is never a false statement, and it keeps today's path: an exact custom Approved Answer, or a hard block. `[NG]` "Northern Ireland" still gives "No", because with GB not authorized the GB entry matches the whole name `northern ireland`, preceded by "in".

**A0 golden.** I scanned all 123 labels in `apps/api/src/submission/__golden__/work-labels.json` for an `OTHER_PLACES` match preceded by a place qualifier. None has one. The only label with a qualifier word is "Are you authorized to work in West Africa (e.g. Nigeria)?". There, `africa` is not an `OTHER_PLACES` entry, and step 5 decides the label (`unclear`) before step 6. So the work-question snapshot under `OWNER_WORK_CONTEXT` stays byte-equal.

**Residual limit (not this finding's class).** A place spelled exactly as a listed country, with no qualifier, is still read as that country. An example is "Denmark, South Carolina" for `[NG, US]`. Slice 5 read such labels the same way for `[NG]`. Telling them apart needs a gazetteer of town names, which this classifier deliberately does not hold. I record it here and do not count it as covered by the fail-safe property below.

Step 6 never answers `authorized`. Under the existing rules, a positive answer comes only from step 5, through the whole-label `PURELY_AUTH` shape with no exclusion prefix. An exclusion label can never match that shape. So when an authorized country falls outside the excluded set, the answer is `unclear`. `unclear` keeps today's path: an exact custom Approved Answer, or a hard block.

**Several exclusions in one label.** Example: `[KE, ZA]` with "outside Kenya or apart from South Africa". The answer is `unclear`, not `not_authorized`. This is stricter than "every authorized country excluded". The label is unusual and `unclear` is never a false statement, so I keep the simpler rule.

**F-02 decision: strip only the first exclusion match, as slice 5 did.** The remainder is `label.replace(excluded, " ")` without the `g` flag. The candidate's `new RegExp(source, "g")` is a departure from slice 5, and the "same as `classifyFolded`" decision order does not allow it. With first-only stripping, any later exclusion still names an authorized formal name in the remainder. Step 5 then sends that label to `unclear`. That makes 6a safe to decide on one excluded country. A global strip would hide the second country and invite a guess. This restores slice 5 for `[NG]`: "are you authorized to work outside nigeria, apart from nigeria?" goes back to `unclear`. That label is not in the A0 set, and the reviewer's probe showed the A0 golden is byte-equal under either stripping. So the A0 work-question snapshot stays byte-equal under `OWNER_WORK_CONTEXT`.

**Equivalence for `[NG]`.** With `[NG]`, 6a is the slice 5 rule. In 6b, no entry covers NG: NG is not in `REGION_MEMBERS.europe`, and `any (other )?country` excludes the home country. So 6b is slice 5's `OTHER_PLACES` rule, except that the qualified-name guard turns a qualified match ("New Mexico") from "No" into `unclear`. No A0 label has a qualified match, so the A0 golden does not move.

**Fail-safe property (replaces r4's).** The property is measured against slice 5, in both directions:
- **No new false "Yes".** Every change only swaps which country names count as "authorized". A context with more authorized countries can turn an `unclear` into `authorized` only when the whole label is one authorized country in the fixed `PURELY_AUTH` shape.
- **No new false "No".** `not_authorized` comes only from step 6. Step 6 gives it only when the places the label names (excluded or in `OTHER_PLACES`, each read as a whole place name with no place qualifier before it) provably include none of the Candidate's authorized countries. Any doubt gives `unclear`.

SEC-513 and SEC-514 call the same classifier, so they inherit this change unchanged.

**Required unit fixtures (`work-context.spec.ts` or `answer-assignment.spec.ts`; not snapshots).** The three phrasings are:
- P1: "Are you authorized to work outside <X>?"
- P2: "Are you authorized to work in any country other than <X>?"
- P3: "Are you authorized to work apart from <X>?"

| Context (home first) | Label | Expected |
|---|---|---|
| `[NG]` | the A0 work-question snapshot under `OWNER_WORK_CONTEXT` | byte-equal, no snapshot commit |
| `[NG]` | P1, P2, P3 with X = Nigeria | `not_authorized` |
| `[NG, GB]` | P1, P2, P3 with X = Nigeria | `unclear` |
| `[KE, ZA]` | P1, P2, P3 with X = Kenya | `unclear` |
| `[KE, ZA]` | P1 with X = South Africa | `unclear` |
| `[KE]` (all authorized countries excluded) | P1, P2, P3 with X = Kenya | `not_authorized` |
| `[KE, ZA]` | "Are you authorized to work outside Kenya or apart from South Africa?" | `unclear` |
| `[NG]` | "Are you authorized to work outside Nigeria, apart from Nigeria?" (F-02) | `unclear` |
| `[NG]` / `[NG, GB]` | "Are you authorized to work in any other country?" | `not_authorized` / `unclear` |
| `[NG]` / `[NG, DE]` | "Are you authorized to work in the EU?" and "…in Europe?" | `not_authorized` / `unclear` |
| `[NG, GB]` | "Are you authorized to work in the United States?" | `not_authorized` (country entry, unchanged) |
| `[KE, ZA]` | "Are you legally authorized to work in Germany?" | `not_authorized` (country entry, unchanged) |
| `[GB]` / `[NG, GB]` | "Are you authorized to work in Northern Ireland?" (SEC-B1-2-01) | `unclear` |
| `[NG, IE]` | "Are you authorized to work in Northern Ireland?" | `unclear` |
| `[NG]` | "Are you authorized to work in Northern Ireland?" | `not_authorized` (whole GB entry `northern ireland`, unchanged) |
| `[NG, US]` | "Are you authorized to work in New Mexico?" and "…in New England?" | `unclear` |
| `[NG]` | "Are you authorized to work in New Mexico?" | `unclear` (guard; was `not_authorized` in slice 5, never a false answer) |
| `[AU]` / `[NG, AU]` | "Are you authorized to work in New South Wales?" | `unclear` |
| `[NG]` | "Are you authorized to work in New Zealand?" and "…in South Africa?" | `not_authorized` (the qualifier is part of the entry, unchanged) |
| `[NG, US]` | "Are you authorized to work in north-western Canada?" | `unclear` (hyphenated qualifier before `canada`) |

QA adds one integration case through the real answer path (as `qa-b1-work-multi-country`): `[NG, GB]` with "Are you authorized to work in Northern Ireland?" must take the `unclear` path, never "No".

For one `[NG, GB]` P1 label, a schema-matched `answerFor` must give the `unclear` path: an exact custom Approved Answer when one exists, and a hard block otherwise. It must never give "No".

### B1 amendment (code review CR-B1-02): Eligibility re-check and Apply anyway, 2026-11-01

This amendment settles how the r4 Eligibility re-check ("Preferences versioning", `architecture.r4.md`:428; R6-AC13; `job-criteria-in-preferences.feature`:716) meets main's Apply anyway override (contract v1.24.0). No owner decision is needed. The approved specs have no override exception, and v1.24.0 already rules out an override of an Eligibility violation.

**Rule.** The Eligibility re-check runs for every queued Application whose drop detail is `null`, which means the stored-decision check found it submittable. That includes an Application with an Apply anyway override recorded, and a ranked posting that carries a legacy `candidate_override_at`. It runs at each place the re-check runs today: the claim (`dropOf`), the unlocked check and its locked repeat in `SubmissionService.submit`, and `markSubmitting`. A recorded override never skips it. When the stored posting facts, checked against the current preferences version, violate a rule that the stored Eligibility result had not violated, the Application is dropped. As today, a rule that becomes Unverified does not drop it. Under D47 this logs `queued_posting_preferences_changed` with detail `not_ranked`, and follows v1.24.0's Drop rule (back to documents ready).

**Why.** Since v1.24.0 an override covers only a `weak_core_match` skip with no violated rules (AA-1.1, `OVERRIDABLE_SKIP_REASONS`, `isOverridableDecision`, TM-F-03). It applies only while the stored decision equals the current one (AA-2.3). B1 does not re-decide stored postings when Eligibility fields change (D21). The claim-time re-check is therefore the only thing that applies a new Eligibility rule to a queued Application. Skipping it for overridden Applications would let an override cover an Eligibility violation, which v1.24.0 says can never be overridden. The result would be an irreversible automatic submission to a role the Candidate's current preferences exclude. The pre-merge exemption came from v1.23, when an override covered skipped and excluded postings. It does not survive the merge.

**Corrections owed (BLOCKER[backend-engineer] in the code review):**
- `submission.repository.ts` `dropOf` (~:427-431) and `eligibilityNewlyViolated` (~:459): remove the `overrideRecorded(posting)` exemption and the doc comment sentence that justifies it. A missing posting still returns `false`, because the status check already drops that case.
- `epics/active/EPIC-0001-job-application-assistant/api-contract.md` ~:966: the sentence "A Candidate's own re-check runs only when the check finds the Application submittable and no override is recorded" is wrong. The backend engineer, as the contract's single writer, corrects it to "runs whenever the check finds the Application submittable, whether or not an override is recorded" in a contract patch bump.
- `apps/api/test/preferences-redecision.int-spec.ts` ~:385-397 asserts the opposite and must be inverted. Add a case for a v1.24.0 override of a `weak_core_match` posting followed by an Eligibility change (for example, accepted employment types narrowed to `direct` against a `contract` posting): the claim drops it with `queued_posting_preferences_changed` / `not_ranked`. QA reruns the preferences-redecision, submission and apply-anyway-bounds int-specs.

### Assumptions checked

1. **"No A0 golden snapshot records the preferences version or submission event names": confirmed, with one caveat.** The four snapshots in `GOLDEN_SNAPSHOTS` (`owner-regression`, `work-question-regression`, `job-postings-page`, `controls`) contain no event kind, no `criteria_version` and no version field. The caveat is the page seed, not a snapshot. `test/__golden__/job-postings-page.seed.ts:60` reads `select version from job_criteria` to stamp seeded evidence. B2 changes the seed to read `job_preferences.version`. That is a seed-only commit with the snapshot unchanged, which the snapshot-guard rule allows.
2. **Drop event name `queued_posting_preferences_changed`: confirmed.** It is r4's name. `submission_event.kind` has no CHECK, no contract enum and no web reader. The one reader is updated above.

Gap found: r5's A0 additions are not on the A1 branch. No `owner-postings` fixture carries `technologies`, no verdicts are recorded under the 80% / `["React"]` / `["TypeScript"]` set, and `apps/api/src/stack-posts/__golden__/stack-posts.snap.json` does not exist. R6-AC15 cannot be proven until they do. r5 already requires them before A1 merges. See Blockers.

### Files and modules

Backend (`apps/api`):

- B1: `src/preferences/` (new module: controller, service, repository with `saveAndRedecide`, `redecide.ts`, `preferences-lock.ts`, save limiter); `discovery/rules/*` (`keywordRule`, tiers, families); `discovery/discovery.repository.ts` (evaluator preferences lock and AC 5.10 widening to steps 2 and 3, the slice that owns it); `submission/submission.repository.ts`, `submission.service.ts`, `sample.repository.ts`, `documents/documents.repository.ts` (add the preferences share lock first); `notification/notification.repository.ts` (both drop kinds); `job-postings-query.ts` (tabs, tiers); a migration adding `candidate_posting.preferences_version`; `test/cross-candidate.cases.ts`.
- B2: the fold migration plus `migrations/index.ts`; `db/candidate-tables.ts`; `db/schema.ts` (drop `job_criteria`, rename the stamp, audit column); delete `src/job-criteria/` (move `redecide` tests into `preferences`); `app.module.ts`; `discovery/discovery.repository.ts` (`criteriaRow` and `criteriaOf` read preferences); `discovery/posting-evaluator.ts` (log field `preferencesVersion`); `stack-posts/stack-posts.repository.ts`, `stack-posts-summary.ts`, `stack-posts-separation.spec.ts`; `test/__golden__/job-postings-page.seed.ts`; `test/cross-candidate.int-spec.ts` (seeds via `job_preferences`); `test/submission.int-spec.ts`; the new migration test.
- C: `stack-posts/stack-posts.service.ts` (basis by role).

Contracts (`packages/contracts/src`): `preferences.ts` (three fields, field errors); `job-criteria.ts` (keep the validators, delete the path and response); `discovery.ts` (skip reasons and tab in B1); `stack-posts.ts` (nullable basis in C).

Frontend (`apps/web/src`), B2:

- Delete `features/edit-job-criteria/*` after moving `JobCriteriaForm` fields and `criteria-list-field.tsx` into the Job Preferences form feature from B1, as the "Job criteria" group (`id="job-criteria"`).
- Delete `entities/candidate-settings/api/job-criteria-repository.ts`, `model/job-criteria-query.ts`, and `model/job-criteria.ts`. Keep `isTechnologyCriterionOn`, moved to the preferences entity. Update `entities/candidate-settings/index.ts`.
- Re-point `pages/posting-detail/ui/posting-detail-page.tsx`, `pages/stack-posts/ui/stack-posts-page.tsx` and `components/stack-search-links/ui/search-links-section.tsx` to the preferences query.
- Remove the section from `pages/settings/ui/settings-page.tsx`.
- Update the MSW handlers in `shared/testing/career-setup-api.ts`.
- On a preferences save, invalidate preferences, postings lists, posting detail and Stack posts.
- Rewrite the tests `app/__tests__/job-criteria-*.test.tsx`, `sample-criteria-note.test.tsx` and `settings-save-focus.test.tsx`.
- `entities/job-posting/model/copy.ts` `settingsHref` and `shared/lib/use-scroll-to-hash.ts` are unchanged.

C: the invitee verification row reads `verificationBasis === null` and never parses `undefined`.

### Slice plan rows (replace r4 "B")

| # | Slice | Size | Contents | Exit proof |
|---|---|---|---|---|
| B1 | Job Preferences in rules | L | r4 row B minus `job_criteria`: rules read preferences; tiers, `tierSql(tiers)`, cursor `tierHash`; `keywordRule`, `excluded_role_family`, `keyword_mismatch`; R6-2 steps 1 to 6 order; save re-decides steps 2 and 3 (R6-3 first bullets); four tabs; "Frontend" label; `candidate_posting.preferences_version`; preferences share lock before the criteria lock; split drop event; save limit on `PUT /me/preferences`; contract next minor | r4 B proofs; R6-AC8 (family and keyword cases), R6-AC10 (keyword, family, pay-floor cases), R6-AC11, R6-AC12; R6-AC4 evaluator race for keyword and family; claim waits on a preferences save; owner A0 items 2 to 4 equal |
| B2 | Fold Job criteria | M | Fold migration (preflight, copy to N+1, audit column, stamp rename and map, drop `job_criteria` and `match_threshold`); criteria fields in `/me/preferences`; steps 7 and 8 in the save; evaluator reads one version for steps 2, 3, 7 and 8 (widening itself is B1); `job_criteria` lock removed; routes, module and registry cases removed; Stack posts readers; Job criteria group in the form; section removed from Settings; contract next minor | Migration test incl. preflight refusal and rollback; R6-AC1 to AC7, AC9, AC13 to AC16; SEC-014 suite on the preferences lock; owner A0 items 2 to 4, r5 criteria fixtures and item 9 byte-equal |

Roles per slice (replaces r4 row B):

| Slice | UI change | Designer | Copywriter | SEO | Frontend | DevOps |
|---|---|---|---|---|---|---|
| B1 | Preferences in Settings and step 3, keyword, families, four tabs, label | spec + review at 375 and 1280 | yes | no (no public route) | yes | no |
| B2 | Job criteria group in the form, section removed, R6-AC16 link | review at 375 and 1280 (spec in `design-spec.r6.md`) | yes (`prefs.criteria.*`, `prefs.save.*`) | no (no public route) | yes | yes (verified backup before the drop-table migration) |

### Hard-to-reverse decisions

- **Dropping `job_criteria` in the same migration as the copy.** After deploy, rollback means restoring a backup. I'm still making the call: keeping the table would leave two sources for the same three values, and D20 exists to remove that. The copy is byte-checked by the migration test, and the preflight refuses the one case it cannot handle.
- **Renaming `match_evidence.criteria_version`.** Old code cannot run against the new schema. The api and the worker deploy together, so this costs nothing extra.

### What this design defers

- Eligibility re-decided at save (Owner question 1).
- Technology rule before Match (r6 backlog).
- A per-Application verdict snapshot that would tell a profile-caused drop from a preferences-caused one.

### Public routes changed

`no`. Removed: two authenticated API routes. Changed: authenticated `/me/preferences` and, in C, `/v1/stack-posts/alert-feeds`. No page route, rendering or metadata changes.

### Cost reporting (r6)

Mode `reporting_only`. Estimate unavailable: no model or pricing assumptions were given for B1 and B2. Actual cost unavailable for this pass.

### Blockers

- RESOLVED: BLOCKER[architect] in `prd.r6.md` (all seven items above).
- BLOCKER[backend-engineer] (open; in progress on branch `epic-0002/a0-gap`): before A1 merges, capture r5's A0 additions on `epic-0002/slice-a0-a1`: technology fixtures and verdicts under the 80% / `["React"]` / `["TypeScript"]` set, and `stack-posts.snap.json` (item 9). R6-AC15 depends on them.
- RESOLVED: BLOCKER[product-manager] split of B into B1 (L) and B2 (M), and R6-5's carry-over narrowed to a migration refusal: approved by owner decisions D22 and D23 (2026-10-23); `prd.r6.md` updated.
- RESOLVED: BLOCKER[product-manager], by `prd.r6.md:85` (R6-AC4 now `[B1, B2]` with the split sentence). Original ask: R6-AC4 becomes [B1, B2]: B1 owns the evaluator re-decision of the keyword and family (AC 5.10 widening), B2 owns the stamp mapping and the single-version check (see Evaluator).
- RESOLVED: BLOCKER[gherkin-spec-writer], by the r6 Gherkin: every r6 scenario carries `@slice-B1`, `@slice-B2`, `@slice-C` or `@slice-G`; `job-postings-per-candidate.feature:1032` and `job-criteria-in-preferences.feature:622` are `@slice-B1`; fold preflight refusal at `job-criteria-in-preferences.feature:140`; null `verificationBasis` for a non-Operator at `job-criteria-in-preferences.feature:797` (`@slice-C`). Original ask: tag the r6 scenarios `@slice-B1` or `@slice-B2` per the rows above; retag `job-postings-per-candidate.feature:1032` and `job-criteria-in-preferences.feature:622` from `@slice-B2` to `@slice-B1`; add the fold preflight refusal and the null `verificationBasis` for an invitee (`@slice-C`).
- BLOCKER[devops] (open): a verified Postgres backup before the B2 deploy.
- RESOLVED: BLOCKER[architect] from the B1 threat model (F-TM-03, TM-B1-05), by the "B1 amendment (threat model F-TM-03)" under "Lock order and SEC-014". F-TM-04 is decided in the "B1 amendment (threat model F-TM-04)".
- RESOLVED: BLOCKER[architect] from code review CR-B1-01 (run epic-0002-b1, review-1 F-01, F-02), by "B1 amendment (code review CR-B1-01)". Open next: BLOCKER[backend-engineer] implements step 6, the first-only strip and the listed fixtures.
- BLOCKER[gherkin] (open): add the two `@slice-B1` save-race scenarios given in the F-TM-03 amendment to `job-criteria-in-preferences.feature`.

### TL;DR for downstream agents

B splits into B1 (rules read Job Preferences; keyword and family skip at save; L) and B2 (fold; M). The B2 migration takes the next free number at merge. It copies each `job_criteria` row into `job_preferences.values` as version N+1 (owner: 2), records the old version in `migrated_criteria_version`, renames `match_evidence.criteria_version` to `preferences_version` (current stamp → N+1, others → 0), and drops `job_criteria` and `match_threshold`. A save is one transaction: lock the preferences row FOR UPDATE, check `baseVersion`, then re-decide stored rows with a pure function. Family and keyword skip at once, un-skipped rows go to waiting, and the Match line and lists re-decide from evidence. No AI, no spend, no Application touched. Every claim, create, sample and evaluator write takes the preferences row FOR SHARE first.

- **Backend:** keep the lock order (preferences → application → posting → submission_day → controls), and pick the drop kind from the skip reason.
- **Frontend:** the criteria group lives inside the preferences form with `id="job-criteria"`, and every criteria read moves to the preferences query.
- **QA:** prove the migration byte-equal, prove the preflight refusal and rollback, and port SEC-014 to the new lock.
- **Security:** check that the save re-decides only the session's Candidate, that the limiter covers `PUT /me/preferences`, and that from C invitees get `verificationBasis: null`.
- **DevOps:** a verified backup before B2, because the drop is one-way.
