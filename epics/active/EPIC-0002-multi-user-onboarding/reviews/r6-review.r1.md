# EPIC-0002 r6 planning review (independent, docs only)

Verdict: **CHANGES_REQUIRED**

Scope: uncommitted working tree of `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/plan-r6` against HEAD: `owner-decision-d20.md`, `prd.r6.md`, `architecture.r6.md`, `design-spec.r6.md`, `copy-deck.r6.md`, `gherkin/job-criteria-in-preferences.feature` (new); diffs to `eligibility-under-job-preferences.feature`, `job-postings-per-candidate.feature`, `job-preferences.feature`, `r5-new-tables-isolation.feature`, `SUMMARY.md`. Authority: `overnight-decisions.md` D20–D26, `prd.r4.md`, `architecture.r4.md`, `r5-addendum.md`, `design-spec.r4.md`, `copy-deck.r4.md`. Reviewer authored none of these.

Verification: no `lint.py` exists in the gherkin folder, the epic, the worktree, or the main checkout (searched; `summary.py` named in SUMMARY.md is also absent). Lint unrun. Ad-hoc python check run instead: every scenario in the new file carries `@r6` and a slice tag (90 scenarios: 24 B1, 61 B2, 10 C, 5 B2+C, matching SUMMARY); all Examples tables have consistent column counts; R6-AC1..18 each have ≥1 scenario; no `@ac-R6-N` cites a missing AC. Design-spec slot IDs (39) and copy-deck keys (39) match one-to-one. Word counts of the new 25-word strings re-counted: all within limits (applies 24, appliesLater 25, save.help 24, criteria.help 24, frameworks.help 25).

Agreement confirmed: evaluation order (R6-2) in PRD, architecture, gherkin outline; re-decision at save (R6-3) incl. Eligibility untouched (D21); `baseVersion`/409 and FOR UPDATE/FOR SHARE lock order; migration N+1, stamp map current→N+1/other→0, preflight `fold_preflight_unfinished_wizard` (D23); routes and Settings section removed; invitee 70/empty; `verificationBasis` null for non-Operators (D24) in PRD, architecture, gherkin; B1/B2 split (D22).

## Findings

F-R6-01 | Medium | product-manager (or architect) | prd.r6.md:94 | R6-AC13 slice tag matches where the behaviour is built; architecture.r6.md:155 puts the preferences share lock and the split drop event in B1, and gherkin tags 9 of 11 @ac-R6-13 scenarios @slice-B1 | AC13 tagged [B2] only | Retag R6-AC13 [B1, B2] (and list AC13 in the B1 exit proof), or move the drop-event split to B2 and retag the gherkin.

F-R6-02 | Medium | architect | architecture.r6.md:132 vs :156 | One slice owns the evaluator AC 5.10 widening (R6-AC4, keyword/family before record) | B1 file list says `discovery.repository.ts` "evaluator lock and AC 5.10 widening"; B2 row says "evaluator AC 5.10 widened"; gherkin (job-postings-per-candidate.feature:1032, job-criteria-in-preferences.feature:622) tags the keyword case B2, leaving B1 with neither the r4 "applies from next run" behaviour nor the new one | State that B1 widens for steps 2–3 and B2 for 7–8 (then retag :1032 and :622 @slice-B1 and PRD R6-AC4 [B1, B2]), or move it wholly to B2 and keep an r4 scenario for B1.

F-R6-03 | Medium | gherkin-spec-writer | gherkin/job-preferences.feature:204 | Tag cites the AC the scenario proves: Eligibility not re-decided at save is R6-AC10 (pay-floor case) / D21 | `@ac-R6-3`, which is the migration-no-change AC; the tag refers to decision R6-3, not R6-AC3 | Replace `@ac-R6-3` with `@ac-R6-10`.

F-R6-04 | Medium | gherkin-spec-writer | gherkin/job-criteria-in-preferences.feature:785 | R6-AC17 is [G] (prd.r6.md:98); slice tag should match | `@slice-B2` | Tag `@slice-G` (or have the PM retag AC17 if B2 must ship the export change).

F-R6-05 | Medium | copywriter + designer (owner decision) | copy-deck.r6.md:80, :132, :138 | `C-PREF-CONFLICT` conveys the slot intent "your edits here aren't saved" (design-spec.r6.md:336), or the slot intent is relaxed; no open BLOCKER in an approved deck | r4 text kept, marked PENDING with open BLOCKER[gherkin] | Decide: adopt the proposed 16-word text and update job-preferences.feature:667 and onboarding-wizard.feature:773, or the designer drops that intent from the slot. Close the blocker.

F-R6-06 | Low | copywriter | copy-deck.r6.md:49, :94, :133, :139 | Budget for `prefs.criteria.list.count` matches design-spec.r6.md:315 (8 chars, reasons given); counts match 39 slots | Deck still says limit 6 chars, PENDING, open BLOCKER[designer]; says design has 38 slots | Mark resolved: 8/8 chars; counts 39/39; remove the designer blockers.

F-R6-07 | Low | designer | design-spec.r6.md:391, :405 | Open question 2 resolved by D24 (API returns null basis), as architecture.r6.md:117 records | Still open, "Architect and Security to decide" | Mark resolved by D24.

F-R6-08 | Low | designer + architect | design-spec.r6.md:37; architecture.r6.md:34 | Text reflects D23 (no carry-over; non-default rows refused; default rows start at 70/empty) | Design says a migrated non-default row seeds step 3 "(R6-5)"; architecture quotes an R6-5 sentence ("those values become the step 3 starting values") that prd.r6.md no longer contains | Reword to "step 3 starts at whatever `GET /me/preferences` returns; under D23 that is always 70 with empty lists". Architecture to state what `GET /me/preferences` returns for a Candidate with no record.

F-R6-09 | Low | gherkin-spec-writer | job-criteria-in-preferences.feature:2, :9, :839; SUMMARY.md:55; design-spec.r6.md:5 | Headers cite R6-AC1 to R6-AC18 and D22 B1/B2 | "R6-AC1 to R6-AC17"; ":9 prd.r6 asked for @slice-B" | Update the ranges and drop the stale note.

F-R6-10 | Low | architect | architecture.r6.md:9 | Count matches the list | "six places", five listed | Fix count or add the missing site.

F-R6-11 | Low | designer | design-spec.r6.md:55 vs :343 | Retired lists agree with the deck (`C-JC-SAVING` carried as `prefs.save.saving`) | F23 says `C-JC-SAVING` is retired; retired list and deck keep it | Remove `C-JC-SAVING` from F23 step 3.

No owner decision is violated. No invented scope found beyond the slice-C invitee row, which traces to r5 BLOCKER[designer] and K6. Contradictions with r4/r5 are declared in the Supersessions sections and feature headers.

## TL;DR
CHANGES_REQUIRED. AC-to-slice tags disagree for R6-AC13, R6-AC4 and R6-AC17. One scenario carries the wrong AC tag (job-preferences.feature:204). `C-PREF-CONFLICT` still has an open copy blocker. Everything else is consistent; the rest are stale-text fixes. Gherkin lint was not run because no lint.py exists.
