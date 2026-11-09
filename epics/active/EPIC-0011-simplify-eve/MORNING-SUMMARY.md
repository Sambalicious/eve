# EPIC-0011 Simplify Eve: morning summary

Status: gates passed on the final candidate (QA r4 VERIFIED, Security PASS plus delta check, code review APPROVE plus delta check). Nothing is merged or deployed. A PR to `main` is open for your review (link in the chat message that carried this file).

Branch: `epic-0011/simplify-eve`. Candidate history was rebuilt once (B-02, see below); backups: `backup/be-pre-split`, `backup/simplify-eve-pre-rewrite`.

## What was built
- Per-user Advanced switch (server stored, table `candidate_view_setting`, migration `0033-simplify-eve`); invitees start with it off, the Operator on; automatic submission implies Advanced and locks it on.
- Front door: paste a job, get a match and documents; two-step onboarding; "Improve your results" list.
- Plain status words (5 for postings, 5 board columns); Applications board with Move to, "I applied" (manual-complete from a Draft), Undo, List view.
- Find jobs screen (search links, Hiring posts first; "Set up alerts" below with one "Confirm you may use these feeds" step); old Stack posts and Sources paths redirect.
- Navigation: Home, Jobs, Find jobs, Applications, Profile, Settings; Automatic applying group only with Advanced on.
- Contract v1.28.0 (four additive changes), ADRs 0014 and 0015.

## Gate results
- QA r4 (targeted): contracts, typecheck, lint, API unit 5770, web unit 3273, build, check:budget (Home chunk 3,879 B vs 3,790 B baseline, was 7,514 B), 163 selected e2e pass. QA r3 (full): API integration 4870, e2e 624 pass, 0 fail, 8 skipped (5 wizard tests also skipped on main, 3 superseded).
- Security: PASS (RLS, migration RLS lift, routes, lock order, manual-complete, list fields). Four Low items below.
- Code review: APPROVE after CR-01 (viewer not refreshed after enabling automatic; fixed in 9b0427d6).
- Designer: pass 3 PASS, six optional proposals.
- Post-sign-off delta (2026-11-08): the changes are the ADV:141 Gherkin, three superseded scenarios removed (Gherkin and skipped tests), and the copy changes listed in item 1 of "Needs your decision". Reruns, final: API unit, full (5770 pass); web unit, full (3272 pass); API integration `notifications.int-spec.ts`, `qa-apply-anyway-bounds.int-spec.ts` (240 pass, including the new Advanced-off test apply-anyway:844b); e2e `simplify-eve.board.e11`, `apply-anyway` and `hiring-posts.phase3` (63 pass, 0 fail); copy audit (6 pass); typecheck and lint for the API, web and e2e workspaces. The golden snapshot change is its own commit (c6cec4f5). Before the final commit the new Advanced-off test left Ada's Advanced flag off and broke the later test apply-anyway:857; it now restores the flag in a finally block (found by running the whole file, not just the filtered test). Not re-reviewed: this post-sign-off delta, including the new tenant-scoped read of `candidate_view_setting` in the notification sender (a missing row reads as off), had no Security or code-review pass; it is small and read-only, but the reviewers have not seen it. Gherkin files are not read by any test. The full e2e suite and the full QA gate were not rerun.
- Not controller-recorded: the run was never initialised in `factory/cli.mjs` (spec and build were done before it). Gates were run and recorded as files.

## Repairs and process notes
- Repair waves used: 3 (designer F1 to F3; QA gate findings; designer F4 to F8). Two things were handled outside the count, and you accepted both: AC-4.6 (daily summary email wording, found while authoring tests, fixed by Backend) and CR-01 (the one corrected run you authorised, limited to that finding).
- B-02: the snapshot guard rejected a commit that bundled the Stack posts golden snapshot with 13 other files. I split that commit on the local, unpushed branch and rebuilt the candidate around it (tree identical); no guard exception was used.
- The architecture doc is stale against contract v1.28.0 in two places (list-row schema name; placement order puts the safety override first). The contract wins. Fix the architecture doc when convenient.

## Needs your decision
1. Copy: the Copywriter reviewed the owner's string groups (`copy-review.md`, then `copy-review-full.md`). Applied: the access request alert title (plural); the daily-summary reasons and the Manual Application sentence; the override reason lines on web and in the API (now "your profile backing too few of the core responsibilities" and "the posting not fitting your {rule} rule"); the email labels "Blocked: {n}", "Unsure sends: {n}" and heading "Unsure sends"; the override drop reason "the posting changed after you chose to prepare it anyway"; and the full-pass rows D1 to D2, D4 to D15 (for example Draft, "Profile version", feed empty states, and rule lines). The Needs-you sample link is now "Review applications", because two links named "See what needs you" collided. Kept as written: "Needs you", "Applied", the not-available note, "An email didn't send", and "Eve stopped and needs you.". Also applied, by owner decision: the detail badge is "Draft" for every document state (D3); the daily-summary preheader says "unsure" (B5), with the golden snapshot re-captured in its own commit; an override with an unknown reason gets no override line in the email (DEC-3); and with Advanced off the email has no "Override" wording or [Override] marker (DEC-5, a new per-candidate read in the notification sender). The Needs-you sample link reads "Review applications" (my choice, so it no longer shares a name with the blocked link). After sign-off, the owner asked for tooltips explaining the stage words: the List view Stage header and every board column heading now have a help button; the shared tooltip carries `role="tooltip"`, which all tooltips inherit. The owner also asked for a plain explanation of the gate: `/activation` now lists three "How this works" steps until the gate passes, the existing-applications row reads "Jobs you've already applied to", and while it is incomplete a line says an empty list still counts. The add-existing-application form now opens in a dialog at every width instead of sitting inline on the page; it closes on success and returns focus to the button. For the same reason the Find jobs "Check this job" section keeps its heading and help line but its form opens in a dialog from one button (owner decision, EPIC-0007 `check-this-job.feature` r4). Still open, not applied: DEC-1 (upload error copy on Welcome), DEC-2 (Jobs form names), DEC-4 (Advanced-off "Unsure sends" wording in email), DEC-6 (RSS wording in error lines), DEC-7 ("Application System"), DEC-8 (retired words outside the deck), in `copy-review-full.md`.
2. Decided: the Home email-failure alert keeps `role="alert"`, overriding design-spec r4 (`status`). It also applies with Advanced on and re-announces on every Home load (CR-07). Accepted deviation.
3. CR-02: Application detail still shows the old badge (such as "Prepared for you") after a non-Operator moves a card to Applied. Open.
4. CR-03: decided as a follow-up ticket. Nothing in the UI can turn automatic submission off, so once on, Advanced cannot be switched off (true on main too). No code change in this PR.
5. Done: ADV:141 is reworded in `gherkin/advanced-switch.r1.feature` (Operator sees the page; non-Operator sees the single not-available note). The superseded scenarios are removed: E8-27 and E8-28 from `stack-feed-own-record.feature`, HP-15 from `hiring-posts.feature`, and their skipped e2e tests. Replacements stay (E8-27r, E8-29, HP-15r).
6. Backup before deploying migration 0033 (C-42 has no named step; the change is additive). Noted in the PR body.
7. Whether `check:budget` baseline should be recorded (it passes now by lazy-loading the Advanced Home; no script edit was made).

## Open defects and Lows
- B-01 (predates this epic, real): invitees created outside the app have no `job_criteria`, `candidate_setting` or `candidate_contact` rows; Application detail returns 500, and pasting a job and the Jobs list also break for them. Fails closed (availability only). Fix as its own backend bug; any default must be the narrowest (AI approval off).
- SEC-C-01: `/find-jobs#%` (malformed hash) crashes the page (`find-jobs-page.tsx:105`; shared `use-scroll-to-hash.ts` too).
- SEC-C-02: Advanced switch looks changeable when `/v1/me` fails (server still refuses).
- SEC-C-03: a failed migration masks its real error message.
- SEC-C-04: some threat-model regression tests missing; race test runs 12 rounds, not 50.
- CR-04 recent applications include deleted-detail records; CR-05 manual-complete and the list open a second DB connection; CR-06 the Operator with Advanced off still sees "Raise this month's ceiling" in the cost banner; CR-08 one migration test asserts only that nothing throws.
- Designer proposals: touch targets 28 to 32 px; onboarding step 2 shows raw fact ids and loses focus; confirm dialogs lack a close control on the title line; the daily-summary dashboard "Skipped:" line for technology mismatch (C-JC-SKIP-TECH) may now differ from the email.
- Flaky: `stack-posts-alert-feeds.test.tsx` N-7 timed out once in a full web run; a longer timeout would stop it.
- UPG:60 cannot be automated in the test stack. Five scenarios were added as tests (NAV:129, BRD:273, ST:65, ST:202, ONB:144).
- Main CI: red before this epic. The latest main run (PR #79) fails in API integration: two `test/hostile-resume.int-spec.ts` zip-bomb tests (`resume_unreadable` assertion, 4719 of 4721 pass). Not caused by EPIC-0011; not fixed here.
- B-01 is filed as Sambalicious/eve#81 (separate backend bug).

## Backlog (not built)
Chrome extension epic; EPIC-0002 slices C and D (per-user AI consent, Matches for non-Operators); public sign-up; removing Job Sources; clean up about 45 stale worktrees (31 inventoried as merged and clean); deploy migrations 0031, 0032 and 0033 to the real stack; `/complete-epic` for EPIC-0010.

## Worker tier (PR #78 and #79)
DeepSeek V4.1 Flash worked 8 scoped tasks (ADR drafts, audits, inventory, digest, stale-tab copy, comment cleanup and alert role, CR-01 fix). Rewrites: 0. Lead self-fixes: 3 (two source documents were stale, one comment was inaccurate). Opus calls: 6, all mandatory gates or reviews. See `metrics.md`. Note the OpenCode region is Global, so Flash task text leaves EU/US hosting; no secrets were sent.

## Cost report
Mode: reporting_only. Estimate unavailable (no defensible token or price figures were produced before coding). Actual cost unavailable: no attributable per-run telemetry across the main session, builders and gates. Known partial: none. Usage limits stopped the run four times (resets 3:10, 11:20, 16:20 and 21:40 Lagos time). Among the subagent reports, the Sonnet Frontend and QA builder sessions show the largest token counts (for example about 934K and 599K in single reports); that is a hint, not an attributed total.
