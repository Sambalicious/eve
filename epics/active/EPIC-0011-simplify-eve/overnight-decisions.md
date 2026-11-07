# EPIC-0011 overnight decisions (owner, 2026-11-07)

Run root: this epic folder. Worktree: /Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0011, branch epic-0011/simplify-eve (from main 5c24f151). Approved scope: prd.r1.md (approved by the owner in chat, 2026-11-07, including the NQ-2 working default).

## Product decisions
- Follow-up work tonight: none. EPIC-0011 only. Chrome extension, EPIC-0002 slices C and D, Job Sources removal and public sign-up go on the backlog list in MORNING-SUMMARY.md.
- Copy: the Copywriter's wording ships as PROPOSAL. It is listed in the morning summary as pending the owner's copy review. Build and gates do not wait on it.
- All PRD decisions (OQ-1 to OQ-8, NQ-1, NQ-3) are DECIDED in prd.r1.md. NQ-2 works as option (c), confirmed by approving the PRD.

## Authority granted without asking
- Open a PR when the run reaches VERIFIED (push epic-0011/simplify-eve, PR to main, gate evidence in the body). Do NOT merge.
- Merge origin/main into the branch before QA and apply mechanical fixes (e.g. renumber a clashing migration number).
- Start a corrected run with the same scope once, if a run is blocked or out of its three repair waves.
- Resume or restart workers after provider/connection crashes and after usage-limit resets.

## Never without the owner
Merging to main, deploying, running migrations on any real database, live keys, real money, changes to the factory's own rules, widening scope beyond prd.r1.md.

## Cost (AGENTS.md policy)
Mode: reporting_only. Estimate unavailable: no per-role token telemetry or defensible price/workload data for a whole-feature run of this size. Actual cost will be reported only from attributable sources; otherwise "Actual cost unavailable". Known so far (partial, PM only): ~4 PM agent runs, about 450k subagent tokens in total.

## Model tiers (owner, 2026-11-07, overrides AGENTS.md advisor-tier list for this run)
Main session: Sonnet. Opus only for: Architect, API contract, QA gate, Security, independent code review (gates stay on Opus, never weakened). Sonnet for: Gherkin, Designer spec/preview/review, Copywriter, all builders, repair waves. Haiku for read-only sweeps. Fewest Opus agents at once.

## Decisions made during the run (owner, 2026-11-07)
- API-C4 APPROVED: read-only additive fields on GET /v1/applications (submission state, latest Outcome, needs-your-action flag), so the board can place cards. Contract v1.28.0 carries C1 to C4, all additive.
- Needs-you strip (Advanced off) opens the real automation page; a direct visit to a hidden page still shows the note with "Turn on Advanced".
- Moving a card to Closed from Interview or Offer records a `rejection` Outcome.
- Architect flag for Security: under C3 the Draft path of manual-complete is open to every invited user (not Operator-only); the blocked path stays Operator-only.
