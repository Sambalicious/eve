# EPIC-0008 Stack posts Alert feeds per Candidate: PRD

Inputs: owner decisions EPIC-0007 D12 and D15 (D15 confirmed by the owner 2026-10-27 22:11Z), EPIC-0007 `owner-decisions.md`, `prd.r2.md` AC 6.3 and 6.6, `architecture.r2.md` (OQ-R2-1, "Hiring feed verification (r2)"), `api-contract.r1.md` Phase 3, EPIC-0005 `prd.r1.md`, and code on `origin/main` at `d0ac0b4`. Decisions the owner has not seen are recorded as provisional in `overnight-decisions.md` (OD-1 to OD-7).

Code facts on `d0ac0b4` that this PRD changes:

| Fact | Where |
|---|---|
| `alert_feed_verification` is one installation row (`singleton` primary key), not Candidate data, no RLS. | `apps/api/src/db/migrations/0013-stack-posts.ts`; `0016-multi-candidate.ts` (r5 K6 comment); `0017-row-level-security.ts` |
| `PUT /v1/stack-posts/alert-feeds/verification` answers `404 not_found` for every Candidate who is not the Operator (`isOperator()`, checked in the controller and again in the service and repository). | `stack-posts.controller.ts` line 53; `stack-posts.service.ts` lines 86 to 89; `stack-posts.repository.ts` lines 94, 109 to 122 |
| `GET /v1/stack-posts/alert-feeds`, registration (`409 alert_feeds_not_verified`, then the locked re-check with `alert_feed_verification FOR UPDATE`) and the reader (`skipped_unverified`) all read the shared row. | `stack-posts.service.ts` lines 63, 100, 132; `stack-posts.repository.ts` lines 186, 323 to 329; `stack-posts-reader.ts` line 43 |
| The scheduled Stack posts read runs only in the Operator's scope (`tenant.asOperator`), "until invitees can register feeds (slice C)". The Hiring read already runs once per active Candidate (`tenant.eachCandidate`). | `apps/api/src/worker/stack-posts-jobs.ts` lines 20 to 21, 71, 85 |
| The daily summary gates its Stack posts parts on the shared row and its Hiring posts part on the summary Candidate's own `hiring_feed_verification` row. | `stack-posts-summary.ts` lines 128 to 131 |
| `hiring_feed_verification` (EPIC-0007 Phase 3, migration `0021`) is one row per Candidate, keyed by `candidate_id`, forced RLS, written only by `PUT /v1/stack-posts/hiring-feeds/verification` for the session Candidate. | `0021-hiring-posts.ts`; `hiring-posts.repository.ts` |
| Invitees can already register Stack posts Alert feeds whenever the shared row exists, but their feeds are never read, because the read runs in the Operator's scope only. | `stack-posts.service.ts` `register`; `stack-posts-jobs.ts` |

### Problem statement

Stack posts Alert feeds (EPIC-0005) depend on one permitted-use record that only the Operator can write. An invitee who opens Stack posts sees "Record verification", gets a not-found error when they save it, and then waits on another person's choice before Eve will register or read their own feeds. Even when the Operator has recorded it, an invitee's feeds are never read, because the scheduled read runs only for the Operator. The owner's rule is plain: "There is no operator to validate anything" (D12). Each Candidate's feeds are theirs alone. EPIC-0007 Phase 3 already gives every Candidate their own permitted-use record for Hiring Alert feeds, so the two feed lists on the same page now follow two different models. This epic moves Stack posts Alert feeds onto the same per-Candidate model: each Candidate records and updates their own Stack posts permitted-use check, and Eve registers, reads and summarises that Candidate's feeds only on their own record. The Operator's live feeds must keep working through the change.

### Goals

- Every Candidate, Operator or invitee, can record and update their own Stack posts permitted-use check, with no role check and no not-found response.
- A Candidate's Stack posts Alert feed registration, scheduled reads and daily-summary Stack posts parts depend only on that Candidate's own record.
- The scheduled Stack posts read covers every active Candidate with a record, each in their own scope, so an invitee's verified feeds are read.
- The Operator's existing record carries over during the migration, so the Operator's feeds are read at the next scheduled run with no action from them.
- No Stack posts screen, error or email names the Operator or implies that someone else confirms, approves or validates a Candidate's feeds.

### Non-goals

- Merging the Stack posts and Hiring permitted-use records into one record or one table (OD-4).
- Changing Hiring Alert feeds, Hiring posts or `hiring_feed_verification` in any way.
- Changing the feed rules: URL pattern, limit of 10, de-duplication, retention, read times, allowlist, masking, global pause behaviour, the target rule or matching.
- Parallel or jittered per-Candidate read scheduling, and the remaining EPIC-0002 slice C work. The read stays sequential, like the Hiring read.
- Sending daily summaries to invitees. Who receives a summary is unchanged; this epic only changes which record gates the Stack posts parts of a summary that is built.

### Future backlog

- **Drop the shared table** — A later migration drops `alert_feed_verification` and its type from `schema.ts`.
  - *Why it was deferred*: OD-3 keeps it read-only for one release, so a rollback of this epic still finds the Operator's record.
  - *Why it's worth picking up*: a dead table invites a future reader to trust it again, and it is the last installation-wide verification row.
  - *Rough prerequisite*: this epic released and stable for one release.
- **One feed verification table** — Fold `hiring_feed_verification` and the new Stack posts record into one table with a `list` column.
  - *Why it was deferred*: OD-4. It would change EPIC-0007 code and migrations for no user-visible gain.
  - *Why it's worth picking up*: one writer and one set of RLS tests for both lists.
  - *Rough prerequisite*: both per-Candidate tables live, and a third feed list planned.
- **One check for both lists** — Let a Candidate record one check that covers Stack posts and Hiring Alert feeds at once.
  - *Why it was deferred*: both lists read the same Google service under the same terms, but EPIC-0007 deliberately made the Hiring record separate (D14, D16). Changing that is a product decision for the owner.
  - *Why it's worth picking up*: removes a second, identical dialog for every Candidate.
  - *Rough prerequisite*: owner decision; this epic shipped.
- **Bounded parallel reads** — Read Candidates' feeds with bounded concurrency and jitter.
  - *Why it was deferred*: EPIC-0002 slice C owns concurrency; the sequential loop fits the current Candidate count (EPIC-0007 architecture.r2 scaling note: about 85 Candidates at worst case per 6-hour gap for 10 feeds; this epic doubles the per-Candidate worst case to 20 feeds).
  - *Why it's worth picking up*: keeps the run inside its 6-hour gap and spreads Google requests as Candidates grow.
  - *Rough prerequisite*: EPIC-0002 slice C.
- **Daily summaries for invitees** — Build and send the daily summary for every active Candidate, not only the Operator.
  - *Why it was deferred*: outside this epic; the daily summary job still runs in the Operator's scope.
  - *Why it's worth picking up*: an invitee's Stack posts and Hiring posts only reach them through the dashboard today.
  - *Rough prerequisite*: EPIC-0002 per-Candidate notification work.

### Target users

Every Candidate on the installation, each with their own data (EPIC-0002 A1, EPIC-0007 D12). The primary persona is an invitee: a software engineer the owner invited, who follows practitioner posts about their own stack and expects their Alert feeds to work as soon as they set them up, without asking anyone. The second persona is the Operator, who already has a recorded check and live feeds and expects them to keep working with no action through this change.

### User stories

1. As a Candidate, I want to record my own check that reading Google Alerts feeds is permitted for my Stack posts Alert feeds so that I can add my feeds without waiting for anyone else.
2. As a Candidate, I want to see when I recorded my check and update the date and basis later so that my record stays accurate.
3. As a Candidate, I want Eve to register and read my Stack posts Alert feeds only on my own record so that nobody else's choice turns my feeds on or off.
4. As a Candidate, I want my verified feeds read on the normal schedule even though I am not the Operator so that my Stack posts list fills without me doing anything.
5. As a Candidate, I want the Stack posts parts of my daily summary to follow my own record so that the email matches my dashboard.
6. As the Operator, I want my existing record and feeds to keep working after the change so that I don't lose a read or have to record my check again.
7. As a Candidate, I want my record kept private to me and separate from my Hiring Alert feeds record so that each list behaves as the page says.

### Acceptance criteria

Every AC is scoped to the session Candidate (or, for scheduled work, the Candidate whose scope the work runs in) unless it says "shared". "Record" below means the Candidate's own Stack posts permitted-use record.

**1. Recording and updating the record (stories 1, 2)**

- [ ] 1.1 Every Candidate, with no role check, can record their own Stack posts permitted-use check from the "Alert feeds" section of Stack posts: a record action when they have none, and an update action that shows their recorded date and basis when they have one. The design and dialog are the EPIC-0005 ones (F3 `VerifyAlertSourceDialog`); this epic changes who may save, not the dialog.
- [ ] 1.2 The record has the EPIC-0005 fields and rules unchanged (EPIC-0005 AC 3.1, 3.2 and the r1 to r4 field rules): a date that is a real calendar date not after today in WAT, and a basis of 1 to 500 code points after trimming with the existing `invalid_characters` refusals. Both are required. Every field error is returned at once and shown at once, and the dialog keeps the input on failure.
- [ ] 1.3 Saving replaces the Candidate's earlier record; the last successful save wins. It needs the session and CSRF, is allowed during the global pause and the cost-ceiling pause, makes no outbound request, calls no AI and records no spend. A success shows a toast. There is no delete; the Candidate stops reads by removing feeds (EPIC-0005 AC 3.4, 4.8).
- [ ] 1.4 No Candidate gets `404 not_found` (or any role-based refusal) for saving their own record. Field errors are returned to every Candidate. The `isOperator()` checks in the Stack posts controller, service and repository verification path are removed; `isOperator()` stays only where other code still needs it.
- [ ] 1.5 `GET /v1/stack-posts/alert-feeds` returns the session Candidate's own record as `verification` (`verifiedOn`, `verificationBasis`, `updatedAt`) or `null` when they have none. The response shape (`alertFeedsResponseSchema`) is unchanged. Another Candidate's record never affects it, and neither does the Candidate's Hiring record.
- [ ] 1.6 The basis is returned only to its author and is never logged, emailed or shown to another Candidate.

**2. Registration gated by the Candidate's own record (story 3)**

- [ ] 2.1 `POST /v1/stack-posts/alert-feeds` refuses with the existing `409 alert_feeds_not_verified` and the existing message when the caller has no record of their own, before the limit, duplicate and `in_other_list` checks, and makes no fetch. The check order and every other response are unchanged.
- [ ] 2.2 The locked re-check in the registration transaction reads the caller's own record after the per-Candidate advisory lock (`FEED_REGISTRATION_LOCK_CLASS`, EPIC-0007). It no longer locks or reads the shared row, so registrations of different Candidates never wait on each other. The cross-list race between Stack posts and Hiring registration stays closed.
- [ ] 2.3 No other record enables registration: not another Candidate's Stack posts record, not the Candidate's own Hiring record, and not the shared `alert_feed_verification` row.

**3. Scheduled reads per Candidate (stories 3, 4)**

- [ ] 3.1 Each scheduled run (02:00, 08:00, 14:00, 20:00 WAT, unchanged) runs the Stack posts read once for each Candidate whose identity state is `active`, each in that Candidate's own scope, one after another. A Candidate who is not `active` is skipped with no run row and no request, as the Hiring read does.
- [ ] 3.2 Within a Candidate's run the existing order holds: run row, global pause check (`skipped_global_pause`), then that Candidate's own record (`skipped_unverified` with no request when absent), then one GET per feed with the existing retries, then retention and run finish.
- [ ] 3.3 Each Candidate's Stack posts read has its own error handling. One Candidate's failure never stops another Candidate's Stack posts read or any Hiring read, and the Hiring reads never stop the Stack posts reads. A run where one Candidate's Stack posts read failed still reports that failure in the logs, without the feed URL or the basis.
- [ ] 3.4 A Candidate's feeds are never read on another Candidate's record, on their own Hiring record, or on the shared row.
- [ ] 3.5 The scheduled job's code comment and any documentation that say the Stack posts read is Operator-only are updated.

**4. Daily summary (story 5)**

- [ ] 4.1 When a daily summary is built for a Candidate, its Stack posts parts (new posts and failing feeds) are gated by that Candidate's own record, and its Hiring posts part stays gated by their own Hiring record. Without either record the post parts are left out, as today. The search links are always built (EPIC-0005 AC 8.3, EPIC-0007 AC 4.1).
- [ ] 4.2 The summary reads no shared verification row.

**5. Migration of the existing record (story 6)**

- [ ] 5.1 A new migration, numbered next-free at merge (expect `0022`), creates a per-Candidate Stack posts verification table: one row per Candidate at most, primary key `candidate_id` referencing `candidate (id) on delete cascade`, the same columns and checks as `alert_feed_verification` with `candidate_id` in place of `singleton`, RLS enabled and forced with one Candidate policy copied from `stack_post`'s policy as it stands on `main` at merge time. Grants come from migrate-and-grant. The Architect names the table (recommended: `alert_feed_candidate_verification`, mirroring `hiring_feed_verification`).
- [ ] 5.2 **(OD-1, provisional)** If the shared `alert_feed_verification` row exists and exactly one Candidate has `role = 'operator'`, the migration copies `verified_on`, `verification_basis` and `updated_at` into that Candidate's row, unchanged. Otherwise it copies nothing. No row is created for any other Candidate (OD-2).
- [ ] 5.3 After the migration, the Operator's Stack posts Alert feeds are read at the next scheduled run with no action from them, and the Operator's Stack posts section shows their record with its original date and basis.
- [ ] 5.4 An invitee who registered Stack posts Alert feeds before the migration keeps those feeds. They are not read until that invitee records their own check, which is no change from today (their feeds were never read). After they record it, the next scheduled run reads them.
- [ ] 5.5 **(OD-3, provisional)** The shared `alert_feed_verification` table is kept, unchanged and unread, for one release. No application code reads or writes it after this epic. The Architect decides whether to revoke the runtime role's write grant on it. Dropping it is a backlog item.
- [ ] 5.6 The migration's `down` drops the new table (development only) and leaves the shared row as it was.
- [ ] 5.7 The migration runs on the live database inside the normal deploy, with no manual step. A migration test seeds the shared row and one Operator and asserts the copied row; a second case with no shared row asserts no row is created.

**6. Privacy and tenancy (story 7)**

- [ ] 6.1 Each Candidate's Stack posts record is Candidate data under the same forced RLS as `alert_feed` and `stack_post` (EPIC-0002 A1). A Candidate never sees, reads, changes or counts another Candidate's record, and one Candidate's record never enables another Candidate's registration, reads or summary parts.
- [ ] 6.2 The record is separate from the Candidate's Hiring record (OD-4). Saving one never creates, changes or reads the other, and the Hiring section's states never depend on the Stack posts record, nor the reverse.
- [ ] 6.3 The new table joins the Candidate-data lists: EPIC-0002 Candidate deletion (cascade), the cross-Candidate isolation tests, and the RLS coverage test. `PUT alert-feeds/verification` takes no ID; its isolation registry entry asserts it writes only the caller's row and leaves another Candidate's row and gate unchanged.
- [ ] 6.4 `apps/api/test/stack-posts-isolation.int-spec.ts` (or its successor) covers two Candidates: A records and B is still refused `409` and B's feeds are not read on A's record; B records and both are read in the same scheduled run, each into their own `stack_post` rows.

**7. Copy (story 1, D12)**

- [ ] 7.1 No Stack posts string on the page, in a dialog, toast, error, empty state or email names the Operator, "the person who runs your Eve", an admin, or a shared record, or implies that anyone else confirms, approves, validates or enables the Candidate's feeds. The Copywriter reviews every C-SP-VERIFY-* and C-SP-POSTS-EMPTY-UNVERIFIED-* slot and the 409 message for this.
- [ ] 7.2 The not-recorded state says, in the Copywriter's words, that the Candidate has not yet recorded their own check, and offers the record action (EPIC-0005 AC 3.3, 7.3).
- [ ] 7.3 A web test asserts the banned wording on the Stack posts section, as `hiring-alert-feeds.test.tsx` does for the Hiring section.

**8. Unchanged behaviour**

- [ ] 8.1 Eve makes no request to linkedin.com or Google results pages, calls no AI and records no spend for this feature (EPIC-0005 AC 10, unchanged). The outbound allowlist and separation tests pass unchanged.
- [ ] 8.2 Every EPIC-0005 and EPIC-0007 test that does not depend on the shared row or the Operator-only route passes unchanged. Tests that assert the Operator-only route or the shared row are rewritten to the per-Candidate rule, and the changes are listed in the test plan.

### Assumptions

- Exactly one Candidate has `role = 'operator'` on the live installation (EPIC-0002 A1). If not, OD-1 copies nothing and the Operator records their check once, like everyone else.
- The Operator's existing record was a real check by the person who owns those feeds. Copying it into the Operator's own row matches its meaning; it does not stand in for anyone else.
- The existing route path `PUT /v1/stack-posts/alert-feeds/verification` and `alertFeedsResponseSchema` are kept, so the web needs no contract change beyond behaviour (OD-5).
- Google rate limits are the first scaling limit (EPIC-0007 architecture.r2). The Candidate count is small enough for sequential reads.
- The daily summary job still runs in the Operator's scope; AC 4 applies to whichever summaries are built.

### Risks

- **The Operator's reads stop after deploy.** If the copy fails or is skipped, the Operator's feeds show `skipped_unverified` until they record again. *Mitigation*: AC 5.2, 5.3; a migration test seeds the shared row and an Operator and asserts the copy; the release note tells the owner to check the Stack posts section after deploy.
- **More Google requests.** Invitees' feeds start being read for the first time: up to 10 more GETs per verified Candidate per run. *Mitigation*: the same allowlist, retries and sequential loop; reads only for Candidates who recorded their own check.
- **Two dialogs for one service.** A Candidate records the same Google Alerts check twice, once per list. *Mitigation*: accepted (OD-4); "One check for both lists" is in the backlog.
- **Rollback.** Reverting the code while the shared row is kept restores the old behaviour. Reverting after the shared table is dropped would not; hence OD-3.
- **Lock change.** Removing `alert_feed_verification FOR UPDATE` from registration changes the serialization point. *Mitigation*: the per-Candidate advisory lock already runs first (EPIC-0007); `stack-posts-races.int-spec.ts` is updated, not deleted.

### Open questions

All are non-blocking. Each has a chosen default, applied now and recorded as provisional in `overnight-decisions.md`. The owner can overturn any of them.

1. **OD-1: Copy the Operator's existing shared record into the Operator's per-Candidate row?** *Non-blocking.* Default: **yes**, so the owner's live feeds keep working. This differs from EPIC-0007 D16 (no copy for Hiring) because the Hiring list had no live feeds to break, and this record was always the Operator's own check of their own feeds.
2. **OD-2: Copy the shared record to invitees too?** *Non-blocking.* Default: **no**. Copying would make one person's check stand in for others, which D12 rules out. Invitees' feeds were never read, so nothing they have stops working.
3. **OD-3: Drop the shared `alert_feed_verification` table now?** *Non-blocking.* Default: **keep it read-only and unread for one release**, then drop it in a later migration (backlog).
4. **OD-4: Merge the Stack posts and Hiring records into one?** *Non-blocking.* Default: **keep them separate**, matching EPIC-0007's design (D14, D16) and leaving EPIC-0007 code untouched.
5. **OD-5: Keep the route path and response shape?** *Non-blocking.* Default: **yes**. `PUT /v1/stack-posts/alert-feeds/verification` and `alertFeedsResponseSchema` stay; only who may save, and which row is read, change. The Architect may bump the contract version.
6. **OD-6: Read order inside one scheduled run.** *Non-blocking.* Default: the Stack posts loop over all active Candidates, then the Hiring loop, each Candidate isolated (AC 3.3). The Architect may choose a per-Candidate interleave if it is simpler, as long as AC 3.3 holds.
7. **OD-7: Should an invitee's pre-existing Stack posts feeds, registered under the Operator's shared record, be kept?** *Non-blocking.* Default: **keep them** (AC 5.4); they wait for the invitee's own record.

### Decisions made

1. **Per-Candidate record, mirroring `hiring_feed_verification`.** D12 and D15 (confirmed 2026-10-27 22:11Z). The same shape, rules and dialog, so the work is mostly deletion of role checks and a scope change.
2. **The scheduled Stack posts read leaves the Operator-only scope.** Without it, AC 1 would let invitees record a check that never results in a read.
3. **Existing contract kept** (OD-5): the web already renders Record and Update for every Candidate; only the 404 goes away.
4. **Copy reviewed, not redesigned.** The EPIC-0005 strings already address the Candidate ("Eve reads no Alert feed until you record…"). The Copywriter confirms them against AC 7.1 and changes only what implies a shared or Operator record.

### Proposed glossary terms

None. "Alert feed" and "Stack post" are already in CONTEXT.md. "Permitted-use record" is used in its plain sense.

### Orchestrator notes

- **Copywriter runs: yes.** Review all Stack posts verification strings (C-SP-VERIFY-*), the unverified empty state (C-SP-POSTS-EMPTY-UNVERIFIED-*), the `alert_feeds_not_verified` message and the daily-summary Stack posts lines against AC 7.1. Expected change is small or none, but the "no Operator named" rule is binding and needs an explicit pass.
- **Public routes changed: no.** Stack posts is inside the signed-in dashboard. SEO skips.
- **Designer:** small. Confirm the F3 dialog and the verified and not-verified states need no change; state copy slots or **None**.
- **Architect:** table name, migration copy SQL, grants on the shared table (OD-3), the lock change (AC 2.2), the job loop (OD-6), and the contract version.
- **Enabled roles:** defaults only. Growth, Data Analyst, Pentester and Release Manager are not requested.
- **Owner records:** `overnight-decisions.md` in this folder holds OD-1 to OD-7. EPIC-0007 `owner-decisions.md` records D15 and D16 as confirmed.

### Cost reporting

Mode: `reporting_only`. Whole-feature estimate: **Estimate unavailable**. No model pricing or token telemetry is available in this environment, and earlier epics recorded no actual costs to calibrate against. Run cost of the shipped feature: zero AI spend by design (AC 8.1); the only new running cost is Google Alerts GETs for invitees who record their own check.

### TL;DR for downstream agents

EPIC-0008 moves EPIC-0005 Stack posts Alert feeds from one shared, Operator-written permitted-use record (`alert_feed_verification`) to one record per Candidate, mirroring EPIC-0007 Phase 3's `hiring_feed_verification` (owner decisions D12 "There is no operator to validate anything" and D15, confirmed 2026-10-27). Every Candidate can record and update their own check through the existing `PUT /v1/stack-posts/alert-feeds/verification` (no more 404 for invitees, same body, field rules and response), and registration (`409 alert_feeds_not_verified`), the scheduled read (`skipped_unverified`) and the daily summary's Stack posts parts all read only the Candidate's own row. The scheduled Stack posts read stops running in the Operator's scope only and runs once per active Candidate, sequentially and isolated, like the Hiring read. A new migration (expect `0022`) creates the per-Candidate table under forced RLS and, provisionally (OD-1), copies the existing shared row into the Operator's row so the owner's live feeds keep working; no invitee gets a copy, and the shared table stays read-only and unread for one release (OD-3). Stack posts and Hiring records stay separate (OD-4), and no copy may name an Operator or imply anyone else validates a Candidate's feeds.
