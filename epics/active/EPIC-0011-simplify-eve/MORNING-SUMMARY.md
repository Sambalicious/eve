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
- Not controller-recorded: the run was never initialised in `factory/cli.mjs` (spec and build were done before it). Gates were run and recorded as files.

## Repairs and process notes
- Repair waves used: 3 (designer F1 to F3; QA gate findings; designer F4 to F8). Two things were handled outside the count and are worth your eye: AC-4.6 (daily summary email wording, found while authoring tests, fixed by Backend) and CR-01 (the one corrected run you authorised, limited to that finding).
- B-02: the snapshot guard rejected a commit that bundled the Stack posts golden snapshot with 13 other files. I split that commit on the local, unpushed branch and rebuilt the candidate around it (tree identical); no guard exception was used.
- The architecture doc is stale against contract v1.28.0 in two places (list-row schema name; placement order puts the safety override first). The contract wins. Fix the architecture doc when convenient.

## Needs your decision
1. Copy: everything marked PROPOSAL needs the Copywriter or you: new plain words (Needs you, Applied, See what needs you, See what Eve is unsure about, See samples to review), "Eve stopped and needs you.", "Automatic applying isn't available on your account yet.", Jobs help line, the email-failure alert wording, daily summary strings (Not a match, No jobs were ruled out), the Settings contact helper, Profile description, applications.move.noReopen, two Not a match headings, the no-date pause banner. List is in `progress-fe.md`, `progress-be.md`, `design-review.r*.md`.
2. Home email-failure alert is now `role="alert"` (Designer proposal), overriding design-spec r4 (`status`); it also applies with Advanced on and re-announces on every Home load (CR-07).
3. CR-02: Application detail still shows the old badge (such as "Prepared for you") after a non-Operator moves a card to Applied.
4. CR-03: nothing in the UI can turn automatic submission off, so once on, Advanced cannot be switched off (true on main too).
5. Gherkin owner: reword ADV:141 (non-Operators see the "not available" note, not the page content); confirm the superseded old feeds scenarios in `superseded-scenarios.md` (E8-27, E8-28, HP-15 skipped); the Find jobs "I confirm" opens the date-and-basis dialog (kept per your decision).
6. Backup before deploying migration 0033 (C-42 has no named step; the change is additive).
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
- Main CI: PR #78's run failed in API integration and typecheck/lint/test and main was red before PR #79; I did not investigate it.

## Backlog (not built)
Chrome extension epic; EPIC-0002 slices C and D (per-user AI consent, Matches for non-Operators); public sign-up; removing Job Sources; clean up about 45 stale worktrees (31 inventoried as merged and clean); deploy migrations 0031, 0032 and 0033 to the real stack; `/complete-epic` for EPIC-0010.

## Worker tier (PR #78 and #79)
DeepSeek V4.1 Flash worked 8 scoped tasks (ADR drafts, audits, inventory, digest, stale-tab copy, comment cleanup and alert role, CR-01 fix). Rewrites: 0. Lead self-fixes: 3 (two source documents were stale, one comment was inaccurate). Opus calls: 6, all mandatory gates or reviews. See `metrics.md`. Note the OpenCode region is Global, so Flash task text leaves EU/US hosting; no secrets were sent.

## Cost report
Mode: reporting_only. Estimate unavailable (no defensible token or price figures were produced before coding). Actual cost unavailable: no attributable per-run telemetry across the main session, builders and gates. Known partial: none. Usage limits stopped the run four times (resets 3:10, 11:20, 16:20 and 21:40 Lagos time). Among the subagent reports, the Sonnet Frontend and QA builder sessions show the largest token counts (for example about 934K and 599K in single reports); that is a hint, not an attributed total.
