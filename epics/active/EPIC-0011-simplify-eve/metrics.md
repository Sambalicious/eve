# Worker metrics (tracking starts 2026-11-08, after PR #78 worker tier)

Counts cover work routed after the worker tier existed. Earlier EPIC-0011 work ran on Sonnet and Opus builders and is not counted.

| metric | value |
|---|---|
| worker_tasks | 8 (all reviewed) |
| rewrites | 0 |
| self_fixes | 3 (ADR 0014, ADR 0015, alert-role comment) |
| advisor_calls | 6 (QA gate x3, Security, code review, code review delta; all Opus, mandatory gates) |
| advisor_share | 6 / (8 + 3 + 6) = 0.35 |
| rewrite_rate | 0 / 8 = 0.00 |

## Log
1. Worker task: read-only audit for leftover old copy in apps/web/src (opencode-go/deepseek-v4.1-flash). Reviewed by the lead: hit counts re-checked by grep (Stack posts 39, Hiring Alert feeds 26, Record permitted use 2, Manual Applications 2, Prepared for you 4: all match), and the "AddJobLink is rendered" classification checked (used on the Postings page). One sloppy row (#84, a pointer to other rows, not a hit). Accepted, no rewrite. Two earlier one-line connectivity tests are not counted.
2. ADR 0014 draft: accurate against architecture.md except three small embellishments ("active" lost, "most Candidates", down omitted the check restore); lead corrected them, counted as a self-fix, not a rewrite.
3. ADR 0015 draft: followed architecture.md faithfully, but architecture.md is stale against contract v1.28.0 (it said applicationSummarySchema gains the fields and put Outcome before the safety override). Lead aligned the draft to the contract. This is a source defect, not a Flash defect; counted as a self-fix, no rewrite.
4. Worktree inventory: spot-checked 5 rows (merged state, dirty count, commits ahead of origin/main) against git: all match. It correctly flagged epic-0011-qagate (the QA gate branch). Accepted, no rewrite.
5. Digest draft: spot-checked heading line numbers (architecture.md) and the ls of listed paths: correct. Accepted. It reflects the pre-repair state (F1 to F3 open); it needs one pass after repair wave 1 before it is committed.
6. Status-word audit: re-read three key lines in the code (job-posting/model/copy.ts:162 and :134, edit-job-preferences/model/copy.ts:80): all three exist as Flash quoted them. Accepted, no rewrite. Useful result: it found stale tab names no longer in the product.
7. Stale-tab copy fix (first implementation task, decision 4): re-read the full diff of dec7c41d: 8 files, matches the brief, no scope creep, left the approved Tier-1 help line alone and said so. Tests: web 3262 pass, typecheck and lint clean. Accepted, no rewrite. Minor: unused status.waiting entry still in job-posting copy (not in brief).
8. Comment cleanup and alert role (Flash, d0f6f8e4): re-read the diff. Matches the brief; one extra test file touched and justified. One flaw: the rewritten rationale comment cited design-spec.r4 for role=alert but that spec says role=status; the lead corrected the comment (self-fix) and flagged the override for the owner. Accepted, no rewrite.
9. CR-01 fix (Flash, 9b0427d6): re-read the diff; matches the brief (one-line invalidate, fake linked to /v1/me state, new in-session test, verified to fail without the fix). Web 3273 pass, typecheck/lint/check:budget clean. Accepted, no rewrite. Note: advisor share rose because gates and reviews are all Opus by rule (not escalations).
