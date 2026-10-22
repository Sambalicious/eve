# PRD addendum: automatic 12-month expiry

EPIC-0001. Addendum to `prd.r4.md`, picking up the Future backlog item "Automatic 12-month expiry" and the criterion moved there from r3 AC 10.3. Specs only, approved as overnight decision N7 on 2026-10-22. No code is part of this work.

Grounded in the slice 7 code on `origin/main` 71a100d: `apps/api/src/records/records.service.ts` (`deleteDetails`, `minimalRecords`, `clearMinimalRecord`), `apps/api/src/worker/*-jobs.ts` (pg-boss schedules in `Africa/Lagos`), and the slice 7 section of `api-contract.md` (v1.11.0).

(r1) Revision 1, 2026-10-22. The Candidate answered every open question at 16:20Z. The PENDING and PROPOSAL items are now Decisions D-E1 to D-E10. The revision also accepts the architect's deviations in `architecture-12-month-expiry.md` and the designer's "Expires" column and retention filter from `design-spec-12-month-expiry.md`. Every changed line is marked "(r1)".

### Problem statement

Detailed Application records hold career data: Tailored Documents, the form questions behind the answers, Outcomes, evidence notes and blocked details. Since r4 they stay until the Candidate deletes them by hand. Nobody remembers to do that, so the stored data only grows. The r3 rule was that detailed records go 12 months after creation. This addendum makes that rule exact and has the worker apply it, using the same deletion the Candidate already has.

### Goals

- Every Application's detailed records are gone on its expiry date, or on the first run after it, with no Candidate action.
- Automatic deletion removes exactly what manual deletion removes, and leaves the same minimal requisition record, which keeps blocking duplicates.
- Deletion never touches an Application that a browser attempt or document generation is using, and never loses a pending Candidate decision without the Candidate seeing it.
- The Candidate can see what was deleted automatically and what is due soon.

### Non-goals

- Minimal requisition records never expire. Clearing one stays a manual action (AC 10.4).
- No change to what manual deletion removes. Job Posting rows, posting text, Eligibility results, Match evidence, AI call rows and spend entries stay, as they do after manual deletion today. (r1) Decided in D-E10.
- No expiry of the Career Profile, its versions, Approved Answers, the uploaded resume, or recorded existing applications (`existing_application`).
- No configurable retention period, no per-Application "keep" flag, no undo.
- (r1) No Candidate setting to turn expiry off (D-E8). The operator-only switch in E3.8 is not a Candidate control.
- Gmail email excerpts. The MVP stores none. `outcome.excerpt` goes with its Outcome, so excerpts are covered if Gmail Outcome tracking returns.

### User stories

1. As the Candidate, I want detailed records deleted automatically 12 months after creation so that my stored career data stays bounded without me remembering.
2. As the Candidate, I want automatic deletion to keep the minimal requisition record so that Eve still never applies to the same requisition twice.
3. As the Candidate, I want to see what was deleted automatically and what is due next so that nothing disappears without warning.
4. As the Candidate, I want a pending decision (an Uncertain Submission, a Blocked Application, a queued submission) left alone until I act on it, so that deletion never decides for me.

### Acceptance criteria

**E1. Expiry date**

- [ ] E1.1 The creation instant is `application.created_at`. The creation date is that instant's calendar date in WAT (`Africa/Lagos`, UTC+1, no daylight saving).
- [ ] E1.2 The expiry date is the creation date with the year increased by one. Example: created 2025-10-20 → expiry 2026-10-20.
- [ ] E1.3 A creation date of 29 February expires on 28 February of the next year (r1: D-E1).
- [ ] E1.4 The WAT date governs, not the UTC date. Example: created `2025-10-19T23:30:00Z` (00:30 WAT on 20 Oct) → creation date 2025-10-20 → expiry 2026-10-20.
- [ ] E1.5 An Application is due from 00:00:00 WAT on its expiry date. On the WAT day before, it is not due. This matches the post-MVP Gherkin outline: created 2025-10-20 is kept on 2026-10-19 and deleted on 2026-10-20 and 2026-10-21.
- [ ] E1.6 An Application whose details are already deleted (`details_deleted_at` set) is never due.
- [ ] E1.7 Date arithmetic is a pure function of the creation instant and the clock (`CLOCK`), with unit tests for E1.2 to E1.5, 29 Feb in a leap and a non-leap following year, and 31 Dec 23:30 UTC.

**E2. What is deleted and what stays**

- [ ] E2.1 Automatic deletion runs the same deletion as `RecordsService.deleteDetails`, through one shared code path, so the two cannot drift. It deletes `tailored_document` rows, `application_form_read`, `outcome` (with any excerpt), `notification_outbox` rows and `submission_event` rows for the Application. (r1) The PDF and DOCX files of the deleted documents are released and removed by the api sweep under E4.4.
- [ ] E2.2 It clears the same detailed columns on the `application` row: `role_title`, `blocked_claim`, `blocked_detail`, `blocked_question`, `evidence_text`, `sample_reject_reason`, `declined_reason`, `failure`.
- [ ] E2.3 It sets `final_status` by the existing rule (latest Outcome type, else `submission_state`, else `state`) and sets `details_deleted_at` to the run time.
- [ ] E2.4 The `application` row stays as the minimal requisition record (company, employer application URL, requisition ID, creation date, final status). Its unique requisition key keeps refusing a second Application. `GET /v1/minimal-records` lists it like a manually deleted one.
- [ ] E2.5 After automatic deletion, the Application behaves as after manual deletion: documents can't be generated, it can't be submitted, and recording an Outcome returns `409 application_state_conflict`.
- [ ] E2.6 A test runs manual and automatic deletion on two identical fixture Applications and asserts that the resulting rows are identical apart from `details_deleted_at` and the new `details_deleted_by` (E6.1). (r1) Files are compared after the api sweep has run.

**E3. When it runs and what it skips**

- [ ] E3.1 A worker job `retention.daily` runs once a day at 03:00 WAT (cron `0 3 * * *`, `tz: Africa/Lagos`), singleton policy, `retryLimit: 0`, like `discovery.daily` (r1: D-E2). 03:00 sits after the 21:00 daily summary and the 00:00 cost rollover and before 08:00 discovery and 09:00 submission.
- [ ] E3.2 Each run deletes every Application due on the run's WAT date, including any missed by earlier runs (catch-up). A missed day leaves nothing behind permanently.
- [ ] E3.3 Global pause: while `control_state.global_paused` is true the run deletes nothing and records outcome `skipped_global_paused` (r1: D-E3). The first run after unpause catches up under E3.2.
- [ ] E3.4 Cost ceiling: the run makes no AI, browser, discovery or email call and reserves no spend, so a cost pause does not stop it.
- [ ] E3.5 In flight: an Application with `state = 'generating'` or `submission_state` in (`submit_claimed`, `submitting`) is skipped, the same set manual deletion refuses with `409`. It stays due and the next run retries it.
- [ ] E3.6 Pending Candidate decisions: an Application with `submission_state` in (`uncertain`, `blocked`, `queued`), or `sample_state = 'awaiting_review'`, is skipped while in that state (r1: D-E9). It is deleted on the first run after it leaves that state. Manual deletion does not apply this skip: the Candidate deleting by hand is the decision.
- [ ] E3.7 A skipped Application never stops the others in the run. Unlike the manual endpoint, which refuses the whole batch with `409`, the job deletes every eligible Application and counts the rest by skip reason.
- [ ] E3.8 (r1) Operator switch: when the worker's environment has `RETENTION_JOB_DISABLED=1`, the worker unschedules `retention.daily` at start and no run happens. Any other value, or no value, schedules it. The switch is for the operator to stop an irreversible job without a deploy. It is not a Candidate setting: the dashboard shows no control for it and no API changes it (D-E8).

**E4. Idempotency, concurrency and failure**

- [ ] E4.1 The job selects candidates with `details_deleted_at is null` and re-checks state under the row lock (`FOR UPDATE`, as `deleteDetails` does) before deleting. Running twice on the same day deletes nothing the second time.
- [ ] E4.2 Rows locked by a concurrent manual deletion, Outcome insert or submission claim are skipped (`FOR UPDATE SKIP LOCKED`) and retried next run. An Application deleted manually in the meantime is not counted.
- [ ] E4.3 Deletion commits in batches of at most 100 Applications, one transaction per batch, matching the manual limit. A failed batch rolls back on its own. Earlier batches stay committed, later batches still run, and the run records the failed count.
- [ ] E4.4 (r1) Files. The worker mounts the document volume read-only, so the job does not unlink files. Each batch counts the PDF and DOCX file names whose rows it deleted as `files_released`. An hourly sweep in the **api** process, also run 60 seconds after api start, removes every file in the document directory that matches the storage name pattern, that no `tailored_document` row references, and whose modification time is older than 24 hours. Each name is re-checked against the database just before its unlink. Expired files are months old, so they go within an hour of the run. The same sweep covers orphan files left by a failed manual unlink (D-E4). The manual path still unlinks right after its commit. A sweep failure is logged with counts only and never touches the database.
- [ ] E4.5 A crash mid-run leaves each Application fully deleted or untouched. The next run picks up the rest. (r1) A `retention_run` row left with outcome `running` for more than 1 hour counts as failed for E6.4.
- [ ] E4.6 Launch grace: no record is deleted during the first 30 days after the job first runs (r1: D-E5). (r1) The grace ends 30 days after the WAT date of the earliest `retention_run` row. Until then each run records outcome `skipped_launch_grace` with the would-be-due count and deletes nothing. Applications whose expiry date falls inside the grace are due on the grace end date.

**E5. What the Candidate sees**

- [ ] E5.1 The Retention section on Data and privacy (`/privacy`) replaces `C-DATA-1` ("Nothing is deleted automatically.") with text saying detailed records are deleted automatically 12 months after creation, on the same date one year later, and minimal records stay. Copywriter owns the wording.
- [ ] E5.2 The same section shows how many Applications are due in the next 30 days and the earliest expiry date, or a no-records line when there are none (r1: D-E6). Each Application record shows its expiry date while its details exist. No warning email.
- [ ] E5.3 The minimal records table shows who deleted each record: "You" or "Automatic, 12 months" (from `details_deleted_by`).
- [ ] E5.4 When a run deletes one or more Applications, that day's daily summary adds one line with the count (r1: D-E7). No separate email. No line when the count is zero.
- [ ] E5.5 Applications skipped under E3.6 for 30 days or more past their expiry date are counted in the Retention section, with a link to the filtered list in E5.7. (r1) Copy: n = 1 reads "1 record is past 12 months and waits for your decision"; n ≥ 2 reads "{n} records are past 12 months and wait for your decision". The row is not shown when the count is zero.
- [ ] E5.6 Contract changes are additive: `MinimalRecord.deletedBy: "candidate" | "expiry"` and `ApplicationSummary.expiresOn` (WAT date, null once deleted). (r1) The retention block is a new `GET /v1/retention` with `dueNext30Days { count, earliestOn }`, `overdueDue { count }` (live, not busy, past its date: normally 0, above 0 when a run is behind or rows are locked), `waitingForDecision { count }` (the E5.5 set), `graceEndsOn` (set while the launch grace lasts, else null), `lastRun` and `lastFailure`. No new `ApiErrorCode`. Backend owns the final contract.
- [ ] E5.7 (r1) The Applications list (`/applications`) has an "Expires" column after "Created" showing `expiresOn` as a WAT date. Below 768px the row's meta line adds "Expires {date}". `?retention=due` lists exactly the Applications counted in `dueNext30Days`. `?retention=waiting` lists exactly the Applications counted in `waitingForDecision`. A filtered list is sorted by expiry date, earliest first, shows a notice line with a "Show all Applications" link that removes the parameter, keeps bulk delete working, and shows an empty line when nothing matches. An unknown `retention` value shows the full list with no error (D-E11).
- [ ] E5.8 (r1) An Application that waits for a decision and is 1 to 29 days past its expiry date is in neither Retention count and in neither filter. Its own record still shows the expiry date with the "Kept until you decide" note. This gap is intended (D-E12).

**E6. Audit and logging**

- [ ] E6.1 A new column `application.details_deleted_by` (`'candidate' | 'expiry'`) is set by both paths. Rows deleted before the migration are backfilled as `'candidate'`. (r1) Readers map a null value to `'candidate'`. The migration is numbered 0014 or later, because main now has `0013-stack-posts`. Backend sets the final number at merge.
- [ ] E6.2 A new table `retention_run` records one row per run: id, WAT date, started and finished times, outcome (r1: `running`, `completed`, `skipped_global_paused`, `skipped_launch_grace`, `failed`), and counts for due, deleted, skipped by reason (in flight, pending decision, locked), failed, and (r1) `files_released`. It stores no company, role, URL, requisition ID or other career data.
- [ ] E6.3 Logs carry the same counts only. No company, role, URL, document name, answer or Outcome text is logged. Application UUIDs appear only on failure, at warn level. (r1) The api sweep logs one counts line per sweep that removed or failed to remove a file.
- [ ] E6.4 A failed run (outcome `failed`) is visible in the Retention section as "Automatic deletion failed on {date}. It will try again tomorrow." until a later run completes.

### Assumptions

- WAT is UTC+1 with no daylight saving, as in `prd.r4.md`. The worker already schedules in `Africa/Lagos`.
- "12 months after creation" counts from the Application row's creation, not from submission, confirmation or the last Outcome. That is the r3 text and the backlog wording.
- The data covered is exactly what AC 10.3 manual deletion removes in the built code. The backlog line lists "documents, answers, Outcomes, and email excerpts". Answers are covered by the stored form read, and Approved Answers are Candidate settings, not Application data.
- Submission evidence files (snapshot, screenshot) are written to the browser container's `tmpfs` (`/work/out`) and do not survive a restart. Only their names live in `submission_event`, which deletion removes. If evidence files are ever persisted, the expiry must cover them too.
- (r1) The job is always on for the Candidate (D-E8). Only the operator switch in E3.8 stops it.
- If EPIC-0002 multi-Candidate tenancy (ADR 0009, proposed) lands first, the job runs once per Candidate through `CandidateJobRunner`, and deletion uses the scoped path ADR 0009 names. The rules above do not change.

### Decisions

(r1) All decided by the Candidate on 2026-10-22 at 16:20Z.

| ID | Was | Decision |
|---|---|---|
| D-E1 | PROPOSAL-1 | A 29 February creation date expires on 28 February of the next year (E1.3). |
| D-E2 | PROPOSAL-2 | The job runs daily at 03:00 WAT and catches up on missed days (E3.1, E3.2). |
| D-E3 | PROPOSAL-3 | The global pause stops expiry. Records can stay past 12 months while paused, and the first run after unpause catches up (E3.3). |
| D-E4 | PROPOSAL-4 | Orphan document files are swept: unreferenced, older than 24 hours. The sweep runs hourly in the api, because the worker's document volume is read-only. It also removes expired files (E4.4). |
| D-E5 | PROPOSAL-5 | 30-day launch grace from the first run, with run outcome `skipped_launch_grace` and `graceEndsOn` in the API (E4.6, E5.6). |
| D-E6 | PROPOSAL-6 | Due-in-30-days count and earliest date on `/privacy`, and an expiry date on each Application. No warning email (E5.2). |
| D-E7 | PROPOSAL-7 | One count line in the daily summary when the run deleted at least one Application (E5.4). |
| D-E8 | PENDING-1 | Always on. No Candidate setting. The operator-only env switch `RETENTION_JOB_DISABLED` is accepted (E3.8). |
| D-E9 | PENDING-2 | Uncertain, Blocked and queued Applications, and samples awaiting review, are skipped until resolved. The waiting count shows on `/privacy` (E3.6, E5.5). |
| D-E10 | PENDING-3 | No. Expiry matches manual deletion. Posting text, Eligibility results and Match evidence stay. |
| D-E11 | Designer OQ-R6 | Keep the "Expires" column on `/applications` and the `?retention=due` and `?retention=waiting` filters (E5.7). |
| D-E12 | Designer OQ-R4 | A waiting record 1 to 29 days past its date is in neither count, because E5.5 starts at 30 days (E5.8). I agree this is right. In that window the record is already in the dashboard's Blocked or Uncertain list, or in the queue, and its own page shows "Kept until you decide". The 30-day line keeps the Retention warning for records that have truly been left. |
| D-E13 | Architect deviations | Files are released by the job and removed by the api sweep within the hour (`files_released`). Run outcomes add `running` and `skipped_launch_grace`. The API adds `overdueDue` and `graceEndsOn` (E4.4, E4.5, E6.2, E5.6). |
| D-E14 | Migration number | 0014 or later. Backend sets the final number at merge (E6.1). |

### Open questions

(r1) None.

Build prerequisites, not product questions:

- A database backup is in place on the live server before the job is enabled. Expiry is irreversible.
- Security approves the api orphan-file sweep (path rules, 24-hour age gate, read-only worker volume) at build time.

### TL;DR for downstream agents

(r1) A daily worker job at 03:00 WAT deletes the detailed records of every Application on or after its expiry date: the creation date in WAT plus one year, with 29 February going to 28 February. It reuses the slice 7 `deleteDetails` code path, so it removes the same rows and leaves the same minimal requisition record, which still blocks duplicates. An hourly api sweep removes the released files within the hour, because the worker's document volume is read-only. The job skips Applications in flight or generating, and Applications waiting on a Candidate decision until they are resolved. It does nothing during a global pause or the 30-day launch grace, ignores the cost pause because it spends nothing, and catches up on missed days. It is always on. Only the operator env switch `RETENTION_JOB_DISABLED=1` stops it. It is idempotent under row locks, commits in batches of 100, and records counts only in a new `retention_run` table and a new `details_deleted_by` column. The migration is 0014 or later. The Candidate sees new retention copy, a due-in-30-days count, a waiting count from 30 days past the date, an expiry date per Application, an "Expires" column with due and waiting filters on `/applications`, who deleted each minimal record, and a count line in the daily summary.

### Blockers

- (r1) No blocker for this spec. Every product question is decided. Build waits only on the two prerequisites under Open questions.
- (r1) Handoff for the Gherkin writer: in `gherkin/automatic-expiry.feature`, drop the `@pending-decision`, `@PENDING-1` and `@PENDING-2` tags, because D-E8 and D-E9 follow the recommended answers. Line 583: change "1 records are past 12 months and wait for your decision" to "1 record is past 12 months and waits for your decision". Add scenarios for E3.8, E4.4 (`files_released` and the api sweep), E4.6 (`skipped_launch_grace`), E5.7 and E5.8. In `data-retention-and-privacy.feature`, the `@retire-on-build` outline at line 148 still goes in the same change that builds the job.
- (r1) Handoff for the Copywriter: `C-RET-6` `one` form becomes "1 record is past 12 months and waits for your decision". Drop the PENDING and PROPOSAL markers from the deck.
- (r1) Handoff for the Designer: OQ-R1, OQ-R2, OQ-R4 and OQ-R6 are resolved by D-E8, D-E9, D-E3, D-E12 and D-E11. Keep `C-RET-10` (paused note). OQ-R3 is answered by `GET /v1/retention` in E5.6.
- (r1) Handoff for the Architect and Backend: the migration name is 0014 or later (D-E14). `PENDING_DECISION` stays `["uncertain", "blocked", "queued"]` with the `awaiting_review` sample filter.
