# EPIC-0006 summary (FINAL, 2026-10-24 21:40 UTC)

**Status: VERIFIED.** PR: https://github.com/Sambalicious/eve/pull/45 (draft off; not merged).
VERIFIED is a local controller verdict, not approval to merge or deploy.

## What you asked for

1. Hide roles that are not similar to the one you want (paralegal, marketing, etc.).
2. Label postings older than 1 month, hide postings older than 2 months, and give
   every posting a posted date.

## Why it happened

- The paralegal and marketing rows were already skipped as `not_software_role`, but the
  **All** and **Skipped and excluded** tabs listed skipped rows.
- No source date was parsed; only the date Eve first saw a posting existed.
- **0 of 2,222 postings were ranked.** All 929 failures were `not_configured`, because
  the worker container never got `ANTHROPIC_API_KEY`.

## What is built (branch `epic-0006/role-relevance`, candidate `8e9c258`)

- **Role families:** Settings > Job criteria has 13 family checkboxes (defaults: IC
  software, Staff/Principal/Lead, engineering management) and a seniority setting that
  hides intern, junior, graduate and entry-level titles.
- **Hidden postings:** off-target, entry-level, undated, and older than 60 days (WAT)
  postings are hidden from every tab and count, and never sent to the AI. Nothing is
  deleted. A line shows hidden counts by reason. A settings change re-shows postings
  with no AI call.
- **Posted date:** read from each of the 7 sources (live field names verified). Rows
  and cards show "Posted/Updated N days ago" from 31 days.
- **Worker key and Check again:** compose gives the worker the key. Check again
  re-queues failed and not-checked postings under the existing spend ceiling.
- **Per Candidate:** consistent with the EPIC-0002 tenancy on main.

## Verification

| Gate | Result |
|---|---|
| QA (`test-plan.r3.md`) | PASS. Unit api 3941, web 2295, contracts 730; integration 2353/2353; e2e 52/52, worker drain, 12 parallel pastes with health answering, daily summary via real sender; all 59 ACs; merge with main clean |
| Security (`security-review.r1.md`) | PASS WITH NOTES. All 38 threat-model checks |
| Independent code review (`code-review.r1.md`) | PASS |
| Design review on the real stack (`design-review.md`) | pass with nits |

**Defects found and fixed before VERIFIED** (each with a regression test that fails
without the fix):
- **Daily summary (Q3-2):** the summary listed failures for hidden postings.
- **Role family overwrite (CR-1, High):** evaluation could change a posting's role
  family to anything, hiding or demoting senior frontend postings for everyone.
- **Pool deadlock (SEC-601, High):** 10+ concurrent evaluations deadlocked the api.
  The fix allows at most 4 evaluations at a time per process and adds a 10 s pool wait.

**Run history:** 2 of 3 repair waves used. The first controller run stopped for an
ownership decision; the corrected run supersedes it and keeps it as evidence. QA gate
attempts were lost to hangs or a client restart and were recorded as environment
failures.

## Decisions waiting for you

1. **Merge PR #45.** Merge it after any pending EPIC-0002 PRs; it already contains main
   `c01f56b`.
2. **Live DB cutover.** `eve-postgres-1` is at `0015`. Migration `0020` needs EPIC-0002's
   `0016`–`0019` owner cutover first. The runbook is in `devops-config.md`: back up,
   set `CANDIDATE_GOOGLE_SUB` for migrate only, run `0016`–`0020`, unset it, then
   restart the api and worker together before 08:00 WAT.
3. **Empty board after migrating.** Existing postings have no date until the next
   discovery read. Trigger one right after migrating.
4. **Real spend.** After the restart, press Check again (worst case about $6, under the
   $50 ceiling).
5. **SEC-604 (Low).** A pasted posting can get stuck on "Checking" after a DB error or
   an api restart, and Check again can't retry it. No spend, no data loss. Approve a
   backend follow-up. Until then, set a stuck row to `evaluation_failed` by hand.
6. **SEC-602 (Low).** There is no rate limit on Check again or paste. It is accepted
   risk; your call whether to add one.
7. **PROPOSAL defaults P1–P18** in `prd.r3.md` (e.g. P17: "Data Scientist" and "TAM"
   titles stay off-target even if you tick Data/ML or Solutions). Change any you
   disagree with.
8. **Manual sign-offs:** AC-8.6 (cutover), AC-9.1 (list p95 on the VPS) and
   `hidden-postings-board:534`.
9. **Backlog:**
   - Widen the pre-filter for opted-in families.
   - DR-2 (focus after "Check link") and DR-4 (detail layout), both pre-existing.
   - Code-review advisories A-1 and A-2.
   - Stale "expected red" labels in tests.
   - EPIC-0002 B1/B2 must reconcile `targetRoleFamilies`/`seniorityFloor` with
     `excludedRoleFamilies`/`seniorityLevels`.

## Authority used

- Worktrees, branches and commits.
- A corrected controller run with the same scope.
- Restarts of hung or crashed workers.
- Merging origin/main into the branch.
- Pushed `epic-0006/role-relevance` and opened PR #45.

Not used: merge to main, deploy, live keys, live DB, real spend.

## Cost

Mode: reporting_only. Estimate unavailable (no token or pricing telemetry in this
client). **Actual cost unavailable.** No known subtotal: no attempt recorded usage.
Missing coverage: all planning, spec, implementation, gate and review sessions.
Controller timing for the corrected run: about 9.1 h wall clock, about 15.2 h total
agent time.
