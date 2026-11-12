# EPIC-0002 r6 planning review, round 3 (final; independent, docs only)

Verdict: **APPROVE**. This approves the specifications only. It is not a merge, deploy or release approval.

Scope: the uncommitted working tree of `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/plan-r6` against HEAD `86637ae`, reviewed 2026-10-23 ~22:20Z.
- Untracked files: `prd.r6.md`, `architecture.r6.md`, `design-spec.r6.md`, `copy-deck.r6.md`, `owner-decision-d20.md`, `gherkin/job-criteria-in-preferences.feature`.
- Modified files: `SUMMARY.md`, `eligibility-under-job-preferences.feature`, `job-postings-per-candidate.feature`, `job-preferences.feature`, `r5-new-tables-isolation.feature`.

Authority: `overnight-decisions.md` D20–D26, `r6-review.md`, `r6-review.r2.md`. I wrote none of these documents and did neither earlier review.

## Round-2 findings

- **F-R6-12 fixed.** `job-preferences.feature:204-211`: the second posting is now "Betway React Engineer" (:207). A new step says it passes the keyword (:210). It stays ranked with industry "met" (:211), which matches R6-3, D21 and r4 AC 4.23. The scenario is tagged `@ac-R6-10 @slice-B1`.
- **F-R6-13 fixed.** `job-criteria-in-preferences.feature:747-791` has 6 scenarios, all tagged `@ac-R6-14 @slice-B2 @slice-C`. They match `architecture.r6.md:105` case by case:
  - :750 – read with no record returns 200, version null and 70/[]/[], and writes nothing.
  - :758 – first save with null creates v1.
  - :764 – non-null baseVersion with no record gets 409.
  - :771 – null baseVersion with a record gets 409.
  - :778 – omitted baseVersion gets 400 and is not treated as null.
  - :785 – racing first saves give one v1 and one 409, and the loser writes nothing.
- **F-R6-14 fixed.** The intent of `design-spec.r6.md:336` now matches `copy-deck.r6.md:80`. The proposed sentence is an owner PROPOSAL only (`copy-deck.r6.md:138`).
- **F-R6-15 fixed.** No "AC17" range and no bare "slice B" remains, except the PRD's generic `prd.r6.md:3,10` and r4 history lines in SUMMARY. `design-spec.r6.md:5,19,21` and its blockers at :395-397 are updated. `copy-deck.r6.md:22,144` are updated. `architecture.r6.md:194-198` marks resolved blockers RESOLVED and labels the two open ones (backend A0 gap, devops backup).
- **F-R6-16 fixed.** `SUMMARY.md:56-62` says the 91 r4 `@slice-B` scenarios run in B1, with reasons.

## Round-1 regression check

None of F-R6-01 to F-R6-11 regressed:
- AC13 is [B1, B2] at `prd.r6.md:94`.
- AC4 is [B1, B2] at `prd.r6.md:85`. The evaluator owner is B1 at `architecture.r6.md:66-72`, and the scenarios at `job-postings-per-candidate.feature:1032` and `job-criteria-in-preferences.feature:622` are `@slice-B1`.
- The pay-floor scenario is `@ac-R6-10`.
- AC17 is `@slice-G` (:832).
- The deck has 39/39 keys and 0 PENDING.
- Open question 2 is resolved by D24.
- The D23 wording is in place at `design-spec.r6.md:37` and `architecture.r6.md:34`.
- The lock-site count is "five" at `architecture.r6.md:9`.
- `C-JC-SAVING` is carried, at `design-spec.r6.md:55`.

## Consistency checks (script and reading)

- **AC coverage and slices.** 109 `@r6` scenarios. Every R6-AC1 to R6-AC18 has at least one scenario: 6, 6, 3, 4, 8, 4, 5, 7, 2, 24, 2, 3, 11, 11, 5, 3, 1, 2. Every `@ac-R6-N` slice tag (ignoring `@slice-E` overlap and the r4 `@slice-B`) is inside that AC's PRD slice list, with zero mismatches. Every `@r6` scenario has a slice tag.
- **Copy.** Slots and keys match 39/39 with no difference. The quoted `C-PREF-CONFLICT` text at `job-preferences.feature:668` and `onboarding-wizard.feature:773` equals the deck. The labels quoted at :272/:278 equal the deck.
- **No-record contract.** It agrees with the PRD (R6-AC14, R6-5), the design (step 3 starts at whatever GET returns, `design-spec.r6.md:37`), K9 (`architecture.r6.md:120`) and r4's baseVersion/409 scenarios (`job-preferences.feature:608-669`).
- **Owner decisions.** No violation of D20–D25 found. Contradictions with r4 and r5 are declared in the Supersessions sections (`prd.r6.md:70-76`) and in the feature headers.

## Findings

None blocking, and no new F-R6-NN is raised.

## Info (non-blocking, style)

- **Stale gherkin line citations.** Six scenarios were inserted at :747-791 and four header lines were added to `job-preferences.feature`. These citations now point at the wrong lines:
  - `copy-deck.r6.md:88,89,143` cite :819/:823, :820/:799 and :796. The current lines are :866, :870, :867 and :844-847.
  - `architecture.r6.md:197` cites :797; it is now :844.
  - `design-spec.r6.md:397` cites :811; it is now :857.
  - `copy-deck.r6.md:80,134,138,150` cite `job-preferences.feature:667`; it is now :668.

  The scenario names next to each citation identify the target, so this does not mislead. Refresh the citations when the docs PR is cut.
- **Lint unrun.** No gherkin lint exists. I used ad-hoc python checks instead.
- **Open blockers outside this docs review.** BLOCKER[backend-engineer] (A0 gap, R6-AC15 depends on it) and BLOCKER[devops] (backup before B2) remain open by design.

## TL;DR
APPROVE. F-R6-12 to F-R6-16 are fixed, no round-1 fix regressed, AC↔slice and slot↔key checks are clean, and the no-record contract matches its 6 scenarios. The only residue is stale line citations (Info). The next step is the docs PR under D26. This verdict does not authorize a merge.
