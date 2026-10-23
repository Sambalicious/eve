# EPIC-0002 r5 addendum: job criteria and Stack posts under tenancy

Revision round 5. This note amends `prd.r4.md` and `architecture.r4.md`; it does not replace them. Where this note and r4 disagree, this note wins. Inputs: owner decisions D18 and D19 (2026-10-22); `main` at `86b4812` (migrations `0012-job-criteria` and `0013-stack-posts`, `schema.ts`); EPIC-0004 `prd.r4.md` and `architecture.r1.md`; EPIC-0005 `prd.r1.md` and `architecture.r1.md`; branch `epic-0002/slice-a0-a1` at `37b057a`, in particular commit `11737cd` and migrations `0015` to `0018`. Written by the PM, then the Architect, in one pass. Gherkin: `gherkin/r5-new-tables-isolation.feature`.

### Decisions (r5)

Owner decisions, 2026-10-22 (binding):

- D18 EPIC-0004 (Job criteria, migration `0012-job-criteria`) and EPIC-0005 (Stack posts, migration `0013-stack-posts`) merged after r4 was written. Their tables hold per-Candidate data under EPIC-0002.
- D19 Migration numbers follow merge order. The branch that merges later renumbers its migrations. No number is reserved in advance.

PM decisions in r5 (the owner can overturn any of them):

- R5-1 A new Candidate's Job criteria start at a minimum core Match of 70% with empty Frameworks and Technologies, version 1. That is what EPIC-0004 gives an installation with no stored threshold, and with empty lists the technology rule is off.
- R5-2 Removing another Candidate's Alert feed by its ID gets the same response as removing an ID that never existed, and changes nothing. EPIC-0005 built that response as 204, because removal is idempotent. PRD AC 6.2 says "404"; its purpose is that the response reveals nothing, and an identical 204 meets that purpose. This is the one route in the registry whose foreign-ID case is not 404.
- R5-3 Only the global pause and revocation stop a Candidate's scheduled feed reads. A Candidate's own automation pause (slice D) and a cost pause do not, because reading feeds costs nothing and submits nothing (EPIC-0005 AC 6.5).
- R5-4 The data export (slice G) holds each Alert feed's label, masked URL, dates and last failure, not the full URL. EPIC-0005 D-E5-5 shows the full URL only in the registration response, and the export does not reopen that.

### Table classification (r5)

Added to the r4 table "Table classification". Per-Candidate tables get `candidate_id uuid not null references candidate(id) on delete cascade`, a leading index, RLS enabled and forced, and the policy `<table>_candidate`, as `0016-row-level-security` does for every other per-Candidate table. Shared tables have no `candidate_id` and no RLS.

| Table or column (built in) | Class | Per-Candidate keys after A1 | Owner backfill |
|---|---|---|---|
| `job_criteria` (0012) | Per-Candidate | pk `candidate_id`; `singleton` dropped | The one existing row becomes the owner's. Percent, both lists and `version` copied byte-equal. `0012` always inserts a row, so the owner always has one. |
| `job_posting.technologies` (0012) | Shared posting fact | none (stays on `job_posting`) | Copied as stored. `null` (not checked) and `[]` (checked, none) keep their different meanings. |
| `match_evidence.criteria_version`, `criteria_technologies` (0012) | Per-Candidate, with the row | pk `(candidate_id, job_posting_id)`, as r4 | Copied byte-equal with the row. |
| `evaluation_setting.match_threshold` | Shared, read by no code since `0012` | none | Untouched. The r4 lines "evaluation_setting keeps only match_threshold" now mean it keeps a dead column. Slice B drops it, as EPIC-0004 planned. |
| `alert_feed` (0013) | Per-Candidate | unique `(candidate_id, url)` replaces unique `url`; new unique `(candidate_id, id)` for the foreign key below; index `(candidate_id, created_at, id)` | Every row becomes the owner's. |
| `stack_post` (0013) | Per-Candidate | unique `(candidate_id, canonical_url)` replaces unique `canonical_url`; foreign key `(candidate_id, source_feed_id)` references `alert_feed (candidate_id, id)` `on delete set null (source_feed_id)`; list, first-seen and source indexes lead with `candidate_id` | Every row becomes the owner's. |
| `stack_post_run` (0013) | Per-Candidate | index `(candidate_id, started_at)` | Every row becomes the owner's. |
| `alert_feed_verification` (0013) | Shared, written by the Operator only | none: stays the singleton | Untouched. |

Why `stack_post` needs the two-column foreign key. A foreign key check ignores RLS. With the built one-column key, a `stack_post` row of Candidate B can name Candidate A's feed, and the insert passes. The two-column key makes the database refuse it. Postgres 15 and later accept `set null (source_feed_id)`, which nulls only the feed column when a feed is removed (EPIC-0005 AC 4.8, "Removed feed"); the stack runs `postgres:17-alpine`. `0018-candidate-posting` already uses the same pattern for `match_evidence`.

Why `alert_feed_verification` is shared. It records that reading Google Alerts feeds is a permitted use of that source. EPIC-0005 AC 11 makes it one record per source "because every feed comes from the same service under the same terms". Every feed read leaves the Operator's server, so the Operator carries the risk, and the r4 classification already puts the Job Source verification (`remote_board.verified_on`) in the shared Operator catalog. A per-Candidate record would let an invitee certify a legal judgement for the Operator's installation. So: one row, readable by every Candidate path, written only through an Operator-only route. An invitee sees "Verified" or "Not verified"; the Designer and Copywriter add an invitee variant of `C-SP-VERIFY-WHY` that does not offer the record action (slice C).

### Disagreements with the build

Each line names what `epic-0002/slice-a0-a1` does, then the r5 position.

- K6 `alert_feed_verification`. The branch makes it per-Candidate (pk `candidate_id`, policy `alert_feed_verification_candidate`) and marks the choice `OPEN[architect]` in `0015-multi-candidate.ts`. r5 answers: shared, Operator-written (reason above). A1 removes it from `CANDIDATE_TABLES` and from the singleton re-key loop, keeps the singleton, and puts `@OperatorOnly` on the verification write. A1 has only the Operator as a Candidate, so the owner sees no change. Fixing it before A1 merges avoids a second migration later.
- K7 Migration `0014`. The branch skips `0014` as "reserved for EPIC-0003" (comments in `0015`, `0016`, `0017` and `migrations/index.ts`). D19 rules out reservation. See "Migration numbering (D19)".
- K8 `stack_post.source_feed_id`. The branch keeps the one-column foreign key from `0013`. r5 requires the two-column key above, in the A1 migration.
- K9 Job criteria for a new Candidate. The branch reads the row with `executeTakeFirstOrThrow` (`criteriaRow`, `discovery.repository.ts`), so a Candidate without a row fails every evaluation and every Job criteria read. A1 is unaffected (only the owner exists). Slice C creates the R5-1 row in the accept-invite transaction, and the Candidate catalog test asserts that every Candidate has exactly one `job_criteria` row.
- K10 A0 on the branch holds items 1 to 3 of the r4 definition (`owner-regression.snap.json`, `work-question-regression.snap.json`). It has no `job-postings-page.snap.json` (item 4) and no `controls.snap.json` (item 5). A1's exit proof names both, so A0 is not done until they exist.

Agreed with the build, and sound: `job_criteria` per-Candidate with pk `candidate_id`; the criteria save re-deciding only the Candidate's own `candidate_posting` rows; `alert_feed`, `stack_post` and `stack_post_run` per-Candidate with per-Candidate URL uniques and Candidate-led indexes; forced RLS on all of them; retention per Candidate; the scheduled read in the Operator's scope until invitees exist; the summary reader naming `candidate_id`.

### Stack posts discovery: shared extraction or per-Candidate evaluation

Decision: per-Candidate end to end, as built. No shared `stack_post` facts table.

Job Postings split into shared facts and per-Candidate state because the source is shared: one board fetch serves every Candidate, and extraction is a paid AI call worth doing once. Stack posts have neither property. Each Alert feed is a private Google Alerts URL that one Candidate created and registered, so the input is already per Candidate. Parsing a feed body and canonicalising its links is a pure function with no AI call and no spend. Two Candidates find the same LinkedIn post only if both of their alerts match it, and then each stores a row of at most about 3.6 KB. At 10 Candidates and the 2,000-post cap each, that is at most 20,000 rows. A shared table would add a join, a second retention rule (delete a fact only when no Candidate holds it), and a place where one Candidate's "first seen" or source could reach another. It saves nothing that matters at this size.

So each scheduled read, for one Candidate: reads that Candidate's feeds, parses them, matches each new post against that Candidate's Job criteria at first store (EPIC-0005 AC 5.6), and stores rows with that Candidate's ID. The same post for two Candidates is two rows, each with its own `matched_technologies`. Revisit only if feeds ever become shared between Candidates.

Worker. From the slice that first admits an invitee (C, or C1 if C splits), the `stack-posts.read` cron (`0 2,8,14,20 * * *`, Africa/Lagos) fans out: it reads active Candidate IDs from `candidate`, then runs each Candidate's read in its own `forCandidate`, writing one `stack_post_run` row per Candidate per run. A revoked Candidate is skipped. Under the global pause, or with no verification recorded, each Candidate with at least one feed gets a run row with outcome `skipped_global_pause` or `skipped_unverified` and nothing is read. Until then the branch's Operator-scope run stands. Request volume at 10 Candidates is at most 400 GETs a day to Google (EPIC-0005 architecture "Scaling").

Daily summary. The Stack posts section is per Candidate: search links from that Candidate's Job criteria, their new posts since their last summary sent, their failing feeds. In slice F, `SUMMARY_WINDOW_LOCK_KEY` (one installation-wide advisory key today) becomes the two-key form `pg_advisory_xact_lock(72005100, hashtext(candidate_id))` and the shared form to match, so one Candidate's summary no longer waits on another's feed write. Before F only the Operator has summaries, so the single key is correct.

### Routes added to the 404 registry

All seven are authenticated, so each needs a case in `cross-candidate.cases.ts` or the registry test fails the build. None is behind `ConvertedFeatureGuard`: none costs money or submits anything, so all serve invitees from slice C.

| Route | Kind | Cross-Candidate case |
|---|---|---|
| `GET /v1/candidate-settings/job-criteria` | own record, no ID | Signed in as B, the body holds B's values and none of A's. |
| `PUT /v1/candidate-settings/job-criteria` | own record, no ID | A save by B changes B's row and re-decides B's postings only; A's row, version and posting statuses are byte-equal afterwards. The 10-a-minute limit (SEC-006) is per session, so B's 429 never limits A. |
| `GET /v1/stack-posts` | own list | B's page and `totalCount` count B's posts only. |
| `GET /v1/stack-posts/alert-feeds` | own list plus the shared verification | B sees B's feeds only. The verification is the installation record, the same for every Candidate. |
| `PUT /v1/stack-posts/alert-feeds/verification` | Operator only (K6) | A non-Operator gets 404, as the Operator console does. |
| `POST /v1/stack-posts/alert-feeds` | create for the session Candidate | The 10-feed limit and the duplicate check count B's feeds only. A URL that A registered is accepted for B and reveals nothing. |
| `DELETE /v1/stack-posts/alert-feeds/:id` | own record by ID | A's feed ID sent by B gets the same 204 as an unknown ID, and A's feed stays (R5-2). |

### Open question for the PM (r5)

11. (r5) **How do Job criteria and the r4 saved role preferences fit together?** Both now say which postings a Candidate wants, and they overlap in at least these places:
    - Two "must contain" rules. The saved title keyword (D15, `keyword_mismatch`) tests the folded title. The technology rule (EPIC-0004 AC 5.1 step 5, `technology_mismatch`) tests the posting's verified technologies against Frameworks and Technologies. A Candidate who lists "React" in Technologies and also saves the keyword "react" has two rules that mostly agree and sometimes don't.
    - Evaluation order and tabs. r4 orders pre-filter, excluded family, keyword, Eligibility, Match. EPIC-0004 adds the technology rule after the Match line. D17 does not say which tab `technology_mismatch` belongs on.
    - Re-decision. A Job criteria save re-decides stored postings at once from stored evidence. A keyword or family change resets rows to waiting and re-evaluates them later. A Candidate changing both in one sitting sees two behaviours.
    - Queued Applications. A preference change drops queued Applications that no longer pass (`queued_posting_preferences_changed`). EPIC-0004 re-checks Ranked when an automatic claim starts (SEC-014). Whether a criteria save drops a queued Application is not written down.
    - Versions and screens. Job criteria have their own `version` and `criteria_version` stamp, their own Settings section and endpoint, and no wizard step. Job Preferences have `preferences_version`, `baseVersion`, wizard step 3 and `/me/preferences`.

    The PM has to decide whether Job criteria become part of Job Preferences (one record, one version, one save, a wizard step) or stay a separate section, and whether the keyword and the technology lists both stay. **Blocking for slice B only.** Until it is answered, `job_criteria` stays its own per-Candidate table with its built endpoint, and A0, A1, A2 and C proceed. The Architect can build either answer; folding is a column copy plus one version stamp, keeping them apart is no work.

### Should A0 cover job criteria and Stack posts?

Yes, for both, in narrow form. Both are on `main` now, and A1 moves their reads and writes, so A0 must pin what they do for the owner before A1 changes them.

Job criteria. The branch's `owner-regression` fixtures run with `OWNER_CRITERIA` (70%, empty lists), so step 5 never runs. Yet the owner may have saved lists and a percent in production since EPIC-0004 merged. A0 adds to `owner-postings` at least 6 fixtures carrying `technologies` as `null`, `[]` and a verified list, and records the verdict of every fixture under a second fixed criteria set: 80% with Frameworks `["React"]` and Technologies `["TypeScript"]`. That pins step 4 at a non-default percent and step 5 (`technology_mismatch`, pass, and "not checked") for every later slice. The page snapshot (item 4) seeds the owner's criteria at 70% with empty lists, as before.

Stack posts. New A0 item 9, `apps/api/src/stack-posts/__golden__/stack-posts.snap.json`, written by a unit spec from a checked-in Atom fixture and the same second criteria set. It records the `toStackPosts` output (canonical URL, kind, title, snippet, matched technologies), the search links and Alerts query strings built from the criteria, and the rendered Stack posts section of the daily summary. All of it is pure code with no database and no AI call, so it costs one small spec. A1 (scope move), B (if the PM folds criteria into preferences) and F (per-Candidate summary) rerun it.

### Migration numbering (D19)

The rule, which replaces PRD AC 1.1, the architecture's "Migration numbers in this document" paragraph, and C27:

1. A migration's number is the next free number on `main` at the moment its branch merges.
2. The branch that merges later renumbers its migrations in its merge change: file name, the key in `migrations/index.ts`, and every comment or document that names the number. It also adds any tables it creates to the right classification list (`CANDIDATE_TABLES`, the installation list, or neither).
3. Nobody reserves a number. A gap in the list is a bug.
4. A number may change only while its migration has never run on production. Kysely stores applied names in `kysely_migration` and refuses a database where an applied name is missing. A merged migration is never renamed.
5. Numbers in EPIC-0002 documents are examples. The migration list test, which refuses a duplicate number, is the check.

Today. `main` ends at `0013-stack-posts`. The A1 branch holds four migrations, now named `0015` to `0018`; the EPIC-0003 branch holds `0011-access-request`. If A1 merges first, its migrations become `0014` to `0017` and EPIC-0003 takes `0018`. If EPIC-0003 merges first, it takes `0014` and A1 keeps `0015` to `0018`. Slice D's cutover takes the next free number when D merges. The A1 migration test seeds the schema at the last migration on `main` before A1 merges (today `0013`) and adds these seeds: a `job_criteria` row at 85% with non-empty lists and `version` 3; postings whose `technologies` are `null`, `[]` and a list; `match_evidence` rows with `criteria_version` 0 and 3; two feeds, one failing; posts with and without a source feed; a removed-feed post; run rows in each outcome; and the verification row. It asserts byte-equal values, owner IDs on every per-Candidate row, and the verification row unchanged.

### Slice impact

- A0: K10, plus the job criteria fixtures and item 9 above.
- A1: K6, K7 (renumber at merge), K8; the seeds above; registry cases for the seven routes.
- B: blocked on Open question 11 for anything that touches Job criteria. Drops `evaluation_setting.match_threshold`.
- C: K9; the per-Candidate feed read fan-out; the invitee verification copy; the Stack posts page for invitees, whose empty state follows from R5-1 (no lists, so no search links).
- F: per-Candidate Stack posts section and the two-key summary lock.
- G: export and deletion of `job_criteria`, `alert_feed` (R5-4), `stack_post` and `stack_post_run`. Deletion cascades from `candidate`; another Candidate's row with the same post URL stays.

### Blockers

- BLOCKER[product-manager]: Open question 11 (Job criteria versus saved role preferences). Blocks slice B only.
- BLOCKER[backend-engineer]: K6, K8 and the K7 comment cleanup on `epic-0002/slice-a0-a1` before it merges; K10 before A1's exit proof.
- BLOCKER[designer]: invitee variant of the Alert feeds verification row (no record action), slice C.

### TL;DR for downstream agents

D18 makes EPIC-0004's `job_criteria` and EPIC-0005's `alert_feed`, `stack_post` and `stack_post_run` per-Candidate tables with `candidate_id`, forced RLS and per-Candidate keys, as the A1 branch built. Two changes to the branch: `alert_feed_verification` stays a shared singleton that only the Operator writes, and `stack_post`'s source feed key gains `candidate_id` so a post cannot name another Candidate's feed. `job_posting.technologies` is a shared posting fact. Stack posts stay per-Candidate end to end: feeds are private, parsing is free, and a shared table would save nothing. Seven routes join the 404 registry; removing another Candidate's feed returns the same 204 as an unknown ID. A0 adds non-default criteria fixtures and a pure Stack posts snapshot, and still needs r4 items 4 and 5. D19: the branch that merges later renumbers, no reservation, never rename a migration production has run. Backend: fix K6, K7 and K8 before A1 merges. Security: check the two-column foreign key and the Operator-only verification route. DevOps: nothing new before C, when the feed read fans out per Candidate. Open question 11 blocks slice B.
