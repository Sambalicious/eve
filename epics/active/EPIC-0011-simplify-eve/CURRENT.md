# EPIC-0011 current digest (Simplify Eve)

Status: PRD approved (prd.r1.md, owner, 2026-11-07, incl. NQ-2 working default (c)). Spec stage complete: Gherkin r1, architecture, design spec r1, copy deck (PROPOSAL), API contract v1.28.0. Builders not started. No controller run yet. Branch epic-0011/simplify-eve, worktree /Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0011 (from main 5c24f151). Cost: reporting_only, estimate unavailable.

## Latest files
Paths relative to the epic folder. Superseded files: open only when a task names them (run records pin old paths).

| Artifact | LATEST path | Lines | Contains |
|---|---|---|---|
| prd | prd.r1.md | 288 | Supersedes prd.md (243). TL;DR line 277 |
| gherkin index | gherkin/gherkin-index.r1.md | 98 | Latest file per feature, r1 changes, AC map; supersedes gherkin-index.md |
| gherkin NAV | gherkin/navigation.r1.feature | 16 scenarios | Copy-deck labels; Needs-you-opens-real-page |
| gherkin ADV | gherkin/advanced-switch.r1.feature | 23 | backend-seeded locked state; 409 advanced_locked |
| gherkin ST | gherkin/status-words.r1.feature | 26 | submissionState manual |
| gherkin BRD | gherkin/applications-board.r1.feature | 32 | Edit-back, 201, C3 refusals, C4 list-only |
| gherkin UPG | gherkin/upgrade-and-compat.r1.feature | 19 | backend-seeded locked state |
| gherkin unchanged | gherkin/paste-front-door.feature (FD 19), onboarding.feature (ONB 22), find-jobs.feature (FJ 20), self-explaining-screens.feature (EXP 8) | | Still latest. Total 185 scenarios. Pass the feature files whole |
| architecture | architecture.md | 305 | TL;DR line 294 |
| design-spec | design-spec.r1.md | 723 | Supersedes design-spec.md (696). Changes in r1 at line 9 |
| copy-deck | copy-deck.md | 373 | Keys authoritative; all non-EXACT strings are PROPOSAL pending owner copy review; TL;DR line 371 |
| api-contract | api-contract.md | 658 | v1.28.0 (C1 to C4); the authority. TL;DR line 645 |
| decisions | overnight-decisions.md (29), OVERNIGHT-PLAN.md (20), idea.md (28) | | |
| not present yet | threat-model, test-plan, security-review, code-review, design-preview, design-review, devops-config | | SEO skipped (no public route changes); Copywriter ran |

## Key decisions
- Scope: prd.r1.md only. Backlog (not tonight): Chrome extension, EPIC-0002 slices C and D, Job Sources removal, public sign-up.
- PRD OQ-1: Advanced on for the Operator only at upgrade, no per-user detection. OQ-2: five columns, C1 offer Outcome, C3 manual-complete from Draft. OQ-3: Approved Answers only behind Advanced as "Form answers". OQ-4: Job Sources hidden under Set up alerts, Operator-only. OQ-5: consent line and "Use this profile" stay on Upload. OQ-6: flag stored per user on the server. OQ-7: Advanced locked on while automatic is on. OQ-8: six-item nav, "Automatic applying" group with five items.
- Owner, overnight: API-C4 approved (read-only list fields on GET /v1/applications only, not detail). Needs-you strip opens the real automation page; a direct visit to a hidden page shows the note with "Turn on Advanced". Closed from Interview or Offer records a `rejection` Outcome. Pause and cost route is /pause-and-cost.
- Contract choices: no Outcome delete endpoint, backward moves PATCH the placing Outcome; POST outcomes returns 201; manual-complete Draft path open to every user, refuses minimal records and any sample state (409 application_state_conflict), blocked path Operator-only (409 feature_not_yet_available), another user's Application is 404; PUT /v1/me/advanced extra key is 400, lock is 409 advanced_locked; migration 0033 (renumber at merge if clashing).
- Copy: Copywriter wording ships as PROPOSAL; labels are Check first sends, Blocked, Unsure sends, Form answers, Pause and cost. Build and gates do not wait on it.
- Authority: open a PR at VERIFIED, do not merge; merge origin/main before QA; one corrected run if blocked. Model tiers: Sonnet builds and Gherkin/Designer/Copywriter, Opus for Architect, contract, QA gate, Security, code review, Haiku sweeps.
- Flag for Security: C3 guard split (Draft path open to all, blocked path capability check in the service).

## Heading index (line numbers, verified with grep -n)
prd.r1.md: 7 Changes from prd.md; 15 Problem; 19 Goals; 28 Success metrics; 43 Non-goals; 54 Backlog; 74 User stories; 86 Requirements (R1 90, R2 101, R3 117, R4 130, R5 140, R6 151, R7 162, R8 171); 178 Map navigation; 199 Map posting words; 213 Map application words; 229 API contract flags; 258 Owner decisions; 273 Remaining question; 277 TL;DR.

architecture.md (###): 5 Core problem; 9 Decision; 13 Diagram; 51 Key design decisions (D1 to D9); 69 API changes; 98 Migration 0033; 116 Data flow; 173 Routes and redirects; 192 FSD placement; 212 Test strategy; 241 Slice order; 251 Scalability; 258 Hard-to-reverse; 265 Defers; 276 Public routes changed (no); 287 Flags and blockers; 294 TL;DR.

design-spec.r1.md: 9 Changes in r1; 23 UX flows; 66 References; 81 Screen blueprints (83 shell/nav, 116 Upload, 145 Home, 222 Settings, 250 Automatic applying, 258 Find jobs, 292 Jobs, 300 Applications board, 340 Application detail); 346 Inventory; 371 Feedback matrix; 411 Status map; 432 Copy slots (436 nav, 450 needs.* rows, 459 Upload, 487 Home, 536 Settings, 554 Find jobs, 575 Status words, 585 board); 618 Interaction patterns; 650 Style; 656 Worst-case data; 673 Accessibility; 690 Responsive; 704 Open design questions; 717 TL;DR.

copy-deck.md: 1 Voice and tone; 21 Glossary; 47 Copy deck (tables per surface); 345 Launch copy; 349 Accessibility text; 363 Conflicts; 371 TL;DR.

api-contract.md: 1 title; 9 Version; 17 Authentication; 35 Error format; 55 Endpoints (57 C1, 107 C2, 218 C3, 264 C4, placement table ~293); 335 Migration 0033; 368 MSW handlers; 380 Compatibility; 389 Risks; 397 Changelog; 406 Gherkin coverage (map is for the original files; use gherkin-index.r1.md for line numbers); 636 Blockers; 645 TL;DR.

gherkin-index.r1.md: 6 Latest file per feature; 23 Changes in r1; 32 AC to scenario map.

## Open items
- Owner copy review of all PROPOSAL strings (PENDING-COPY markers stay in Gherkin).
- api-contract.md Blockers (line 636) are closed by the r1 Gherkin; the contract's coverage map (line 406) still cites original line numbers.
- Copy deck Conflicts (line 363): slots now present in design-spec.r1.md; deck text for drag.invalid should shorten to "Can't move there. Use Move to…" and the deck needs the needs.* rows kept (Copywriter touch-up, not blocking).
- Next: controller init, then Backend, Frontend (MSW), Security threat model, QA test authoring in parallel (OVERNIGHT-PLAN.md step 4).
