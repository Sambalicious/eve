# EPIC-0006 current digest

Status: VERIFIED (local controller verdict; PR #45 open, not merged; live DB cutover and owner decisions pending) per MORNING-SUMMARY.md. Newest file date: 2026-10-28 (all files share this mtime; MORNING-SUMMARY says final 2026-10-24).

Scope: hide off-target Role families and entry-level titles, parse a posted date per source, label postings older than 1 month, hide older than 2 months, give the worker the API key, add "Check again".

## Latest files

Older revisions are "superseded: read only if a task names it". Paths relative to the epic folder.

| Artifact | LATEST path | Lines | Contains |
|---|---|---|---|
| summary | MORNING-SUMMARY.md | 103 | Final status, gates, defects fixed, owner decisions waiting |
| decisions | overnight-decisions.md | 63 | Owner decisions D1-D12, granted authority, role selection |
| plan | OVERNIGHT-PLAN.md | 36 | Overnight run plan |
| prd | prd.r3.md | 313 | PRD with ACs, PROPOSAL defaults P1-P17 (r3 supersedes prd, r1, r2) |
| architecture | architecture.r1.md | 535 | Per-Candidate re-base on main a841b5b; migration 0020; visibility module |
| design-spec | design-spec.r2.md | 568 | UX flows J1-J8, blueprints B1-B7, copy slots (r2 header adds DP-4 decision; body is r1) |
| design-preview | design-preview.md | 62 | Designer preview findings (untracked file; do not edit) |
| design-review | design-review.md | 89 | Real-stack review at 375/1280px: pass with nits |
| api-contract | api-contract.r1.md | 670 | @eve/contracts v1.18.0 handoff (supersedes api-contract.md) |
| copy-deck | copy-deck.r1.md | 270 | Keyed strings, waiting variants, posting_hidden message |
| gherkin | gherkin/gherkin-index.md (r6) | 209 | Index; 13 `.feature` files in gherkin/ (see below) |
| backend-spec | backend-spec.md | 271 | Backend implementation report (branch epic-0006/be) |
| frontend-spec | frontend-spec.md | 189 | Web implementation vs contract v1.18.0, MSW fakes |
| devops-config | devops-config.md | 108 | Compose worker key change, cutover runbook |
| qa-tests | qa-tests.md | 238 | QA test authoring report (step 5e) |
| test-plan | test-plan.r3.md | 363 | QA gate r3: PASS on candidate 8e9c258 |
| threat-model | threat-model.md | 244 | Design-time threat model |
| security-review | security-review.r1.md | 173 | PASS WITH NOTES, 38 checks |
| code-review | code-review.r1.md | 136 | Independent review: PASS |

Gherkin features (all under gherkin/): check-again-and-worker-key (604), evaluation-failure-lines (92), evaluation-of-hidden-postings (185), hidden-postings-applications-and-links (236), hidden-postings-board (547), migration-and-performance (318), per-candidate-tenancy (425), posted-date (568), posting-age (246), role-family-catalog (378), seniority-floor (237), settings-apply-to-stored-postings (241), target-families-and-seniority-settings (350).

Superseded: prd.md, prd.r1.md, prd.r2.md, architecture.md, api-contract.md, copy-deck.md, design-spec.md, design-spec.r1.md, test-plan.md, test-plan.r1.md, test-plan.r2.md, security-review.md, code-review.md.

## Key decisions

- Hide off-target roles (keep a minimal tombstone row so discovery does not re-store); never delete. (source: overnight-decisions.md#Decisions D1)
- Default families: IC software, Staff/Principal/Lead, Engineering manager; 13 family checkboxes in Settings > Job criteria; Solutions/TAM, DevOps/SRE, Data/ML excluded unless selected. (source: overnight-decisions.md D2, D3; MORNING-SUMMARY.md)
- Seniority: hide intern, junior, graduate, entry-level titles; keep mid and unmarked. (source: overnight-decisions.md D4)
- Posted date parsed per source; undated postings hidden; older than 2 months hidden from every tab and evaluation (rows linked to an Application stay reachable); label from 31 days. (source: overnight-decisions.md D6-D10)
- Hidden is computed at read time per Candidate from shared posting facts plus that Candidate's Job criteria, in SQL and TS twins with an agreement test. (source: architecture.r1.md#Key design decisions)
- Shared facts on job_posting (posted_at, posted_date_kind, seniority_marker, role_family); per-Candidate target families and floor stay on job_criteria; new status `not_checked` on candidate_posting. (source: architecture.r1.md#Key design decisions)
- Migration `0020-role-relevance` re-filters existing rows with a frozen classifier; live DB is at 0015 and needs EPIC-0002 0016-0019 owner cutover first. (source: architecture.r1.md:493; devops-config.md)
- Check again: `POST /v1/job-postings/check-again` re-queues visible failed and not-checked rows under the existing spend ceiling; worker gets ANTHROPIC_API_KEY in compose. (source: api-contract.r1.md#`POST /v1/job-postings/check-again` (new); devops-config.md)
- Evaluation may only flip role family technical_lead <-> people_management (fix for CR-1). (source: architecture.r1.md#Key design decisions; MORNING-SUMMARY.md)
- At most 4 concurrent evaluations per process, 10 s pool wait (fix for SEC-601). (source: MORNING-SUMMARY.md#Verification)
- Pre-filter unchanged: pre-filter-skipped titles are off-target with no family (P17); undated remote-board postings keep `unsupported_application_system` (P16). (source: prd.r3.md#Revision r3)
- Contract version v1.18.0; no public routes changed, so SEO skipped. (source: architecture.r1.md#Public routes changed; overnight-decisions.md#Role selection)

## Contract / spec index

api-contract.r1.md (670 lines):
- 3 r1 changelog; 19 Base URL; 23 Authentication; 33 Common response envelope; 37 Error format
- 41 New error code (v1.18.0); 49 Changed fieldErrors; 76 Shared schemas
- 78 Role families (13 keys); 110 Status, reasons, dates; 144 Visibility rule
- 165 GET /v1/job-postings (changed); 223 JobPostingSummary; 255 GET /v1/job-postings/{id}
- 269 POST /v1/job-postings/links; 286 POST /v1/job-postings/check-again (new)
- 342 GET job-criteria; 369 PUT job-criteria; 409 POST /v1/applications (hidden refusal); 419 POST applications/{id}/sample
- 429 Backend-only behaviour; 431 Worker job payloads; 450 Ingestion; 463 Migration 0020
- 521 Extra-fields policy; 526 Gherkin responsibility map; 609 Known risks; 630 Blockers; 645 TL;DR

design-spec.r2.md (568 lines):
- 3 Revision r2 (DP-4); 27 UX flows; 33 J1 families and floor; 51 J3 posting age; 57 J4 hidden postings; 63 J5 all hidden; 70 J6 Check again; 82 J7 hidden posting from Application
- 113 Screen blueprints; 115 B1 Settings Role families; 192 B2 age label; 227 B3 hidden-counts line; 250 B4 all-hidden empty state; 281 B5 Check again; 328 B6 hidden detail; 362 B7 link result
- 375 Inventory; 397 Feedback matrix; 425 Status map; 436 Copy slots; 503 Interaction patterns; 531 Accessibility; 546 Responsive; 554 Open design questions; 562 TL;DR

## Open blockers / follow-ups

Stated in MORNING-SUMMARY.md (none are code gates; status is VERIFIED):
- BLOCKER[devops] carried: live DB at 0015; 0020 needs EPIC-0002 0016-0019 cutover with CANDIDATE_GOOGLE_SUB (architecture.r1.md:493).
- Merge PR #45 after pending EPIC-0002 PRs; trigger a discovery read after migrating (existing postings have no date); press Check again after restart (worst case about $6).
- SEC-604 (Low): pasted posting can stick on "Checking"; needs backend follow-up approval. SEC-602 (Low): no rate limit on Check again/paste (accepted risk).
- Review PROPOSAL defaults P1-P18 (prd.r3.md); manual sign-offs AC-8.6, AC-9.1, hidden-postings-board:534.
- Backlog: widen pre-filter for opted-in families; DR-2, DR-4; code-review advisories A-1, A-2; stale "expected red" test labels; EPIC-0002 B1/B2 must reconcile targetRoleFamilies/seniorityFloor with excludedRoleFamilies/seniorityLevels.

## How to read

Read this digest first, then open only the section needed (use offset/limit with the line numbers above).
The API contract (api-contract.r1.md) must still be passed WHOLE to Backend/Frontend implementers.
