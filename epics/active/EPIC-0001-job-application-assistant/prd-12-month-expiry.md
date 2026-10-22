# PRD addendum: automatic 12-month expiry

EPIC-0001. Addendum to `prd.r4.md`, picking up the Future backlog item "Automatic 12-month expiry" and the criterion moved there from r3 AC 10.3. Specs only, approved as overnight decision N7 on 2026-10-22. No code is part of this work.

Grounded in the slice 7 code on `origin/main` 71a100d: `apps/api/src/records/records.service.ts` (`deleteDetails`, `minimalRecords`, `clearMinimalRecord`), `apps/api/src/worker/*-jobs.ts` (pg-boss schedules in `Africa/Lagos`), and the slice 7 section of `api-contract.md` (v1.11.0).

### Problem statement

Detailed Application records hold career data: Tailored Documents, the form questions behind the answers, Outcomes, evidence notes and blocked details. Since r4 they stay until the Candidate deletes them by hand. Nobody remembers to do that, so the stored data only grows. The r3 rule was that detailed records go 12 months after creation. This addendum makes that rule exact and has the worker apply it, using the same deletion the Candidate already has.

### Goals

- Every Application's detailed records are gone on its expiry date, or on the first run after it, with no Candidate action.
- Automatic deletion removes exactly what manual deletion removes, and leaves the same minimal requisition record, which keeps blocking duplicates.
- Deletion never touches an Application that a browser attempt or document generation is using, and never loses a pending Candidate decision without the Candidate seeing it.
- The Candidate can see what was deleted automatically and what is due soon.

### Non-goals

- Minimal requisition records never expire. Clearing one stays a manual action (AC 10.4).
- No change to what manual deletion removes. Job Posting rows, posting text, Eligibility results, Match evidence, AI call rows and spend entries stay, as they do after manual deletion today.
- No expiry of the Career Profile, its versions, Approved Answers, the uploaded resume, or recorded existing applications (`existing_application`).
- No configurable retention period, no per-Application "keep" flag, no undo.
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
- [ ] E1.3 A creation date of 29 February expires on 28 February of the next year (PROPOSAL-1).
- [ ] E1.4 The WAT date governs, not the UTC date. Example: created `2025-10-19T23:30:00Z` (00:30 WAT on 20 Oct) → creation date 2025-10-20 → expiry 2026-10-20.
- [ ] E1.5 An Application is due from 00:00:00 WAT on its expiry date. On the WAT day before, it is not due. This matches the post-MVP Gherkin outline: created 2025-10-20 is kept on 2026-10-19 and deleted on 2026-10-20 and 2026-10-21.
- [ ] E1.6 An Application whose details are already deleted (`details_deleted_at` set) is never due.
- [ ] E1.7 Date arithmetic is a pure function of the creation instant and the clock (`CLOCK`), with unit tests for E1.2 to E1.5, 29 Feb in a leap and a non-leap following year, and 31 Dec 23:30 UTC.

**E2. What is deleted and what stays**

- [ ] E2.1 Automatic deletion runs the same deletion as `RecordsService.deleteDetails`, through one shared code path, so the two cannot drift. It deletes `tailored_document` rows and their PDF and DOCX files, `application_form_read`, `outcome` (with any excerpt), `notification_outbox` rows and `submission_event` rows for the Application.
- [ ] E2.2 It clears the same detailed columns on the `application` row: `role_title`, `blocked_claim`, `blocked_detail`, `blocked_question`, `evidence_text`, `sample_reject_reason`, `declined_reason`, `failure`.
- [ ] E2.3 It sets `final_status` by the existing rule (latest Outcome type, else `submission_state`, else `state`) and sets `details_deleted_at` to the run time.
- [ ] E2.4 The `application` row stays as the minimal requisition record (company, employer application URL, requisition ID, creation date, final status). Its unique requisition key keeps refusing a second Application. `GET /v1/minimal-records` lists it like a manually deleted one.
- [ ] E2.5 After automatic deletion, the Application behaves as after manual deletion: documents can't be generated, it can't be submitted, and recording an Outcome returns `409 application_state_conflict`.
- [ ] E2.6 A test runs manual and automatic deletion on two identical fixture Applications and asserts that the resulting rows and files are identical apart from `details_deleted_at` and the new `details_deleted_by` (E6.1).

**E3. When it runs and what it skips**

- [ ] E3.1 A worker job `retention.daily` runs once a day at 03:00 WAT (cron `0 3 * * *`, `tz: Africa/Lagos`), singleton policy, `retryLimit: 0`, like `discovery.daily` (PROPOSAL-2). 03:00 sits after the 21:00 daily summary and the 00:00 cost rollover and before 08:00 discovery and 09:00 submission.
- [ ] E3.2 Each run deletes every Application due on the run's WAT date, including any missed by earlier runs (catch-up). A missed day leaves nothing behind permanently.
- [ ] E3.3 Global pause: while `control_state.global_paused` is true the run deletes nothing and records `skipped: global_paused` (PROPOSAL-3). The first run after unpause catches up under E3.2.
- [ ] E3.4 Cost ceiling: the run makes no AI, browser, discovery or email call and reserves no spend, so a cost pause does not stop it.
- [ ] E3.5 In flight: an Application with `state = 'generating'` or `submission_state` in (`submit_claimed`, `submitting`) is skipped, the same set manual deletion refuses with `409`. It stays due and the next run retries it.
- [ ] E3.6 Pending Candidate decisions: an Application with `submission_state` in (`uncertain`, `blocked`, `queued`), or `sample_state = 'awaiting_review'`, is skipped while in that state (PENDING-2). It is deleted on the first run after it leaves that state.
- [ ] E3.7 A skipped Application never stops the others in the run. Unlike the manual endpoint, which refuses the whole batch with `409`, the job deletes every eligible Application and counts the rest by skip reason.

**E4. Idempotency, concurrency and failure**

- [ ] E4.1 The job selects candidates with `details_deleted_at is null` and re-checks state under the row lock (`FOR UPDATE`, as `deleteDetails` does) before deleting. Running twice on the same day deletes nothing the second time.
- [ ] E4.2 Rows locked by a concurrent manual deletion, Outcome insert or submission claim are skipped (`FOR UPDATE SKIP LOCKED`) and retried next run. An Application deleted manually in the meantime is not counted.
- [ ] E4.3 Deletion commits in batches of at most 100 Applications, one transaction per batch, matching the manual limit. A failed batch rolls back on its own. Earlier batches stay committed, later batches still run, and the run records the failed count.
- [ ] E4.4 Document files are removed after the batch commits, as in `removeDocumentFiles`. A failed file removal is logged and never rolls back the database. The run then removes any file in the document directory that no `tailored_document` row references and that is older than 24 hours (PROPOSAL-4).
- [ ] E4.5 A crash mid-run leaves each Application fully deleted or untouched. The next run picks up the rest.
- [ ] E4.6 Launch grace: Applications whose expiry date falls before the release date plus 30 days are treated as due on release date plus 30 days (PROPOSAL-5). No record is deleted during the first 30 days after the job is enabled.

**E5. What the Candidate sees**

- [ ] E5.1 The Retention section on Data and privacy (`/privacy`) replaces `C-DATA-1` ("Nothing is deleted automatically.") with text saying detailed records are deleted automatically 12 months after creation, on the same date one year later, and minimal records stay. Copywriter owns the wording.
- [ ] E5.2 The same section shows how many Applications are due in the next 30 days and the earliest expiry date, or a no-records line when there are none (PROPOSAL-6). Each Application record shows its expiry date while its details exist.
- [ ] E5.3 The minimal records table shows who deleted each record: "You" or "Automatic, 12 months" (from `details_deleted_by`).
- [ ] E5.4 When a run deletes one or more Applications, that day's daily summary adds one line with the count (PROPOSAL-7). No separate email. No line when the count is zero.
- [ ] E5.5 Applications skipped under E3.6 for 30 days or more past their expiry date are counted in the Retention section ("{n} records are past 12 months and wait for your decision") with a link to the filtered list.
- [ ] E5.6 Contract changes are additive: `MinimalRecord.deletedBy: "candidate" | "expiry"`, `ApplicationSummary.expiresOn` (WAT date, nullable once deleted) and a retention block in an existing privacy response or a new `GET /v1/retention` (Architect decides). No new `ApiErrorCode`.

**E6. Audit and logging**

- [ ] E6.1 A new column `application.details_deleted_by` (`'candidate' | 'expiry'`) is set by both paths. Rows deleted before the migration are backfilled as `'candidate'`.
- [ ] E6.2 A new table `retention_run` records one row per run: id, WAT date, started and finished times, outcome (`completed`, `skipped_global_paused`, `failed`), and counts for due, deleted, skipped by reason (in flight, pending decision, locked), failed, and files not removed. It stores no company, role, URL, requisition ID or other career data.
- [ ] E6.3 Logs carry the same counts only. No company, role, URL, document name, answer or Outcome text is logged. Application UUIDs appear only on failure, at warn level.
- [ ] E6.4 A failed run (outcome `failed`) is visible in the Retention section as "Automatic deletion failed on {date}. It will try again tomorrow." until a later run completes.

### Assumptions

- WAT is UTC+1 with no daylight saving, as in `prd.r4.md`. The worker already schedules in `Africa/Lagos`.
- "12 months after creation" counts from the Application row's creation, not from submission, confirmation or the last Outcome. That is the r3 text and the backlog wording.
- The data covered is exactly what AC 10.3 manual deletion removes in the built code. The backlog line lists "documents, answers, Outcomes, and email excerpts". Answers are covered by the stored form read, and Approved Answers are Candidate settings, not Application data.
- Submission evidence files (snapshot, screenshot) are written to the browser container's `tmpfs` (`/work/out`) and do not survive a restart. Only their names live in `submission_event`, which deletion removes. If evidence files are ever persisted, the expiry must cover them too.
- The job is always on. There is no setting to turn it off (PENDING-1).
- If EPIC-0002 multi-Candidate tenancy (ADR 0009, proposed) lands first, the job runs once per Candidate through `CandidateJobRunner`, and deletion uses the scoped path ADR 0009 names. The rules above do not change.

### Open questions

| ID | Question | Status | Value |
|---|---|---|---|
| PROPOSAL-1 | Expiry date for a 29 February creation date | Non-blocking | 28 February of the next year. It keeps retention at 12 months or less. 1 March is the alternative. |
| PROPOSAL-2 | Time of day | Non-blocking | 03:00 WAT daily, catch-up on every run. |
| PROPOSAL-3 | Does the global pause stop expiry? | Non-blocking | Yes. `CONTEXT.md` says the global pause "stops all automation", while AC 10.1 lists only discovery, documents and submission. Holding an irreversible delete during a pause is the safer reading. Records then stay longer than 12 months while paused. |
| PROPOSAL-4 | Orphan document files | Non-blocking | Sweep files no row references and older than 24 hours during each run. The manual path leaves such files today. |
| PROPOSAL-5 | Records already past 12 months at launch | Non-blocking | 30-day grace from release. The Candidate sees the due list before anything goes. |
| PROPOSAL-6 | Candidate-visible warning | Non-blocking | Due-in-30-days count and earliest date on `/privacy`, expiry date on each Application. No warning email. |
| PROPOSAL-7 | Report of automatic deletions | Non-blocking | One count line in the daily summary when the count is above zero. |
| PENDING-1 | Always on, or a Candidate setting to turn expiry off? | Blocking for build | Recommend always on, as the r3 rule was. A switch makes the retention rule optional and adds a setting, copy and tests. |
| PENDING-2 | Unresolved Uncertain Submissions, Blocked Applications, queued submissions and samples awaiting review: skip until resolved, or delete on the date anyway? | Blocking for build | Recommend skip until resolved, surfaced by E5.5. Deleting a queued Application drops a submission silently, and deleting an Uncertain Submission removes the only record that the click may have happened. The cost is that such records can stay past 12 months. |
| PENDING-3 | Should the expiry also remove Job Posting text, Eligibility results and Match evidence for expired Applications? | Non-blocking | Recommend no, to match manual deletion, and revisit both paths together. These rows hold posting data, not career data, and `clearMinimalRecord` already removes an orphaned posting. |

### TL;DR for downstream agents

A daily worker job at 03:00 WAT deletes the detailed records of every Application on or after its expiry date: the creation date in WAT plus one year, with 29 February going to 28 February. It reuses the slice 7 `deleteDetails` code path, so it removes the same rows and files and leaves the same minimal requisition record, which still blocks duplicates. It skips Applications in flight or generating, and (pending the Candidate) Applications waiting on a Candidate decision. It does nothing during a global pause, ignores the cost pause because it spends nothing, and catches up on missed days. It is idempotent under row locks, commits in batches of 100, and records counts only in a new `retention_run` table and a new `details_deleted_by` column. The Candidate sees new retention copy, a due-in-30-days count, an expiry date per Application, who deleted each minimal record, and a count line in the daily summary. A 30-day grace after release protects records that are already old.

### Blockers

- No blocker for this spec.
- Implementation should not start until the Candidate answers PENDING-1 and PENDING-2.
- Handoff for the Gherkin writer: `gherkin/data-retention-and-privacy.feature` line 142, "Detailed records are kept until the Candidate deletes them" (`@r5`), contradicts this addendum for 2026-10-20 and 2027-10-21. Retire it when expiry is built, and remove `@post-mvp` from the outlines at lines 92 and 175. Line 94 says "email excerpts"; use "Outcomes".
- Handoff for the Copywriter: `C-DATA-1` ("Nothing is deleted automatically.") becomes false once expiry ships.
