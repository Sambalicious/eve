# EPIC-0002 current digest

Status: planning docs through r6 approved (r6-review.r3: APPROVE, docs only, not a merge/deploy approval; next step is the docs PR under D26). Slices A0/A1 exist on branch `epic-0002/slice-a0-a1`; B1/B2/C onward not built per r6 text. Newest file: 2026-10-28 (mtime). No api-contract.md or test-plan.md exist in this epic; the API shape lives in architecture.r6.md "API contract (B1 and B2)".
Revisions are ADDENDA: r6 amends r4 and r5-addendum (where they disagree, r6 wins). r4 is still the base for everything r6 does not touch.

## Latest files
Paths relative to this folder. "superseded": read only if a task names it.

| Artifact | Latest path | Lines | Contains |
|---|---|---|---|
| prd (base) | prd.r4.md | 657 | Full PRD, 172 ACs (section 120-330), decisions D1-D17, TL;DR at :655 |
| prd (addendum) | prd.r6.md | 136 | Job criteria fold into Job Preferences; R6-1..5, R6-AC1..18, D20-D25 |
| r5 addendum | r5-addendum.md | 124 | Job criteria and Stack posts under tenancy (D18, D19, R5-1..4, table classification) |
| architecture (base) | architecture.r4.md | 701 | Tenancy, migration of owner, spend ledger, slice plan (:551), TL;DR :697 |
| architecture (addendum) | architecture.r6.md | 208 | B1/B2 split, fold migration, save + re-decision, lock order, API contract, slice rows |
| design-spec (base) | design-spec.r4.md | 1530 | All screens/flows/copy slots for slices A-G |
| design-spec (addendum) | design-spec.r6.md | 405 | F22-F24, B-PREF-2/3, B-SP-1: Job criteria group inside Job Preferences |
| copy-deck (base) | copy-deck.r4.md | 158 | Deck for r4 slots |
| copy-deck (addendum) | copy-deck.r6.md | 150 | `prefs.criteria.*`, `prefs.save.*` (39/39 keys, 0 PENDING) |
| owner decision | owner-decision-d20.md | 15 | D20 binding: criteria fold into Job Preferences |
| gherkin | gherkin/SUMMARY.md | 308 | Index, conventions, slice tags, r6 changes (1291 scenarios total at r6) |
| gherkin (r6 new) | gherkin/job-criteria-in-preferences.feature | 887 | New r6 file, 96 scenarios incl. no-record contract |
| gherkin (r6 edited) | gherkin/eligibility-under-job-preferences.feature (814), job-postings-per-candidate.feature (1053), job-preferences.feature (719), r5-new-tables-isolation.feature (282) | n/a | Edited in r6 |
| gherkin (r4 others) | gherkin/*.feature: ai-provider-approval-per-candidate 409, data-isolation 940, export-deletion-and-revocation 782, golden-capture 389, invitee-end-to-end 468, invites-and-sign-in 700, migration-and-operator-bootstrap 1197, notification-emails-per-candidate 934, onboarding-wizard 810, operator-console-and-privacy 760, pauses-caps-and-activation-gate 1013, spend-ceilings 1063 | n/a | One file per feature area; open only the one a task names |
| reviews | reviews/r6-review.r3.md | 62 | Final planning review: APPROVE (r1 CHANGES_REQUIRED and r2 fixes: reviews/r6-review.r1.md 38, r6-review.r2.md 22; superseded) |
| inputs | revision-r1-inputs.md | 101 | r1 revision inputs (history) |

Superseded (read only if a task names it): prd.md, prd.r1-r3, architecture.md, architecture.r1-r3, design-spec.md, design-spec.r1-r3. Note there is no `*.r5.md` except r5-addendum.md.

## Key decisions
- D20 (owner, binding): Job criteria fold into Job Preferences: one record, one version, one save, shown in wizard step 3. (source: owner-decision-d20.md:5)
- D21: an Eligibility-field change does not re-decide stored postings at save; r4 AC 4.23 stands. (source: prd.r6.md#Decisions (owner, 2026-10-23))
- D22: slice B splits into B1 (rules read Job Preferences; keyword and family skip at save; L) and B2 (fold; M). (source: prd.r6.md#Decisions (owner, 2026-10-23))
- D23: fold migration refuses with `fold_preflight_unfinished_wizard` if a Candidate with no Job Preferences has non-default criteria. (source: prd.r6.md#Decisions (owner, 2026-10-23))
- D24 / D25: from slice C only the Operator gets `verificationBasis`; after-save copy line at most 25 words, may split in two. (source: prd.r6.md#Decisions (owner, 2026-10-23))
- R6-1: both the saved title keyword and the technology lists stay. (source: prd.r6.md#Decisions (r6))
- R6-2 evaluation order: pre-filter, excluded family, keyword, Eligibility, mandatory prerequisite, no core responsibilities, min core Match, technology rule, ranked; `technology_mismatch` shows on Skipped by rules. (source: prd.r6.md#Decisions (r6))
- R6-3: a save decides at once what stored data can decide (keyword/family skip, Match line and lists from evidence); only postings needing a new Match go to waiting; no AI call. (source: prd.r6.md#Decisions (r6))
- R6-4: queued Applications that no longer pass are dropped at claim time under a share lock on the Candidate's `job_preferences` row, logging `queued_posting_preferences_changed`. (source: prd.r6.md#Decisions (r6); architecture.r6.md#Lock order and SEC-014)
- R6-5 / B2 migration: copy `job_criteria` byte-equal as preferences version N+1 (owner: 2), map the criteria stamp, drop `job_criteria`, `match_threshold` and `/v1/candidate-settings/job-criteria`; invitees start at 70% with empty lists. (source: prd.r6.md#Decisions (r6); architecture.r6.md#Migration (B2, "fold"))
- Lock order: preferences -> application -> posting -> submission_day -> controls. (source: architecture.r6.md#TL;DR for downstream agents)
- Base (r4): invite-only multi-Candidate on one VPS; slice order A0, A, B, C, D, E, F, G; global spend ceiling USD 50, per-Candidate USD 5; invitee data isolated by RLS. (source: prd.r4.md#TL;DR for downstream agents, :655)

## Contract / spec index
No api-contract.md exists. API contract = architecture.r6.md "API contract (B1 and B2)" at :97; base routes in architecture.r4.md "API fields the dashboard needs" at :397.

architecture.r6.md (208 lines): 13 Core technical problem | 17 Architecture decision | 21 Slice split | 30 Migration (B2) | 47 Save and re-decision (R6-3) | 74 Lock order and SEC-014 (R6-4) | 97 API contract (B1 and B2) | 112 Stack posts readers | 118 r5 K9 updated | 122 Alert feeds verification basis (slice C) | 128 Assumptions checked | 135 Files and modules | 158 Slice plan rows | 172 Hard-to-reverse | 177 Defers | 183 Public routes changed | 191 Blockers | 200 TL;DR

architecture.r4.md key sections: 109 Tenancy and isolation | 177 Migration of the owner | 242 Moving hardcoded rules into Job Preferences | 312 Slice A0 | 330 Job Postings per Candidate | 389 Auth: invites, Operator | 397 API fields dashboard needs | 424 Preferences versioning | 432 Spend ledger | 491 Daily cap, notifications, export, deletion | 551 Slice plan | 607 Hard-to-reverse | 697 TL;DR

design-spec.r6.md (405 lines): 17 UX flows | 19 F22 Job criteria group | 51 F23 Settings without Job criteria | 57 F24 Alert feeds verification invitee | 81 Screen blueprints | 83 B-PREF-2 | 190 B-PREF-3 Form-level save | 218 B-SP-1 | 246 Inventory | 258 Feedback matrix | 287 Status map | 297 Copy slots | 345 Interaction patterns | 358 Worst-case data | 369 Accessibility | 379 Responsive | 388 Open design questions | 393 Blockers | 399 TL;DR

design-spec.r4.md key sections: 46 Screen list | 77 UX flows | 593 Screen blueprints | 754 Feedback matrix | 791 Inventory | 847 Exact copy | 1072 Email templates | 1303 Copy slots | 1377 Accessibility | 1409 Responsive | 1438 Blockers | 1495 TL;DR

## Open blockers / follow-ups
- BLOCKER[backend-engineer] (open, branch `epic-0002/a0-gap`): capture r5 A0 additions (technology fixtures/verdicts under 80% / ["React"] / ["TypeScript"], `stack-posts.snap.json`) before A1 merges; R6-AC15 depends on it. (architecture.r6.md:194)
- BLOCKER[devops] (open): verified backup before the B2 drop-table migration. (architecture.r6.md#Blockers, :191-198; r6-review.r3.md)
- Info (non-blocking): stale gherkin line citations in copy-deck.r6, architecture.r6:197, design-spec.r6:397; refresh when the docs PR is cut. (reviews/r6-review.r3.md)
- Proposals for owner (not decided): extra C-PREF-CONFLICT sentence. (copy-deck.r6.md:136)
- Other r6 BLOCKER lines in prd.r6.md:129-132 are addressed by architecture/gherkin/design/copy r6 per r6-review.r3; the review lists none left except the two above.

## How to read
Read this digest first, then open only the section needed (use offset/limit with the line numbers above); r6 files are addenda, so check r6 first and fall back to r4 for anything it does not cover.
There is no separate API contract file; architecture.r6.md "API contract" plus the contract package must still be passed WHOLE to Backend/Frontend implementers.
