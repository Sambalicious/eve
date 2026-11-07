# EPIC-0010 current digest (pasted job description)

Status: built (candidate 1da2c24d). QA gate FAILED on 1da2c24d (test-plan.md, git 08ee3a13). Run epic-0010-c is repairing: RP:96 backend defect, 2 regression tests (migration 0031, forced RLS on job_posting), PD:124/CTJ-01 gherkin amendment, 6 QA-authored test defects, 29 scenarios without tests. Then: fresh QA gate, Security candidate review, fresh independent code review.

## Latest files
Paths relative to the epic folder. Superseded revisions: read only if a task names them.

| Artifact | LATEST path | Lines | Contains |
|---|---|---|---|
| prd | prd.md | 143 | PRD, OQ-1..OQ-7; TL;DR at line 141 |
| gherkin | gherkin/*.feature (6 files) + gherkin/SUMMARY.md | 211-348 each; SUMMARY 137 | manual-only, paste-description, pasted-description-documents, pasted-description-evaluation, pasted-description-safety, re-paste-and-duplicates. r1 retention rewrite; r2 PD:124 being edited now. Pass whole, do not summarise |
| gherkin responsibility | gherkin-responsibility.md | 163 | Scenario to owner map |
| architecture | architecture.r1.md | 370 | Supersedes architecture.md (357). r1 = text fixes TM-01 |
| design-spec | design-spec.r2.md | 442 | Supersedes r1 (431) and r0 (376) |
| copy-deck | copy-deck.r1.md | 119 | Supersedes copy-deck.md (115); 40 slots |
| api-contract | api-contract.r1.md | 323 | Supersedes api-contract.md (306); v1.27.0, changelog line 309 |
| threat-model | threat-model.md | 130 | Design-time; required checks line 59 |
| design-review | design-review.md (101) then design-review.r1.md (57) | | r1 is the pass |
| test-plan | test-plan.md | 292 | QA gate FAIL on 1da2c24d; TL;DR line 290 |
| not present | security-review, code-review, seo-plan, devops-config | | SEO and DevOps skipped by scope |

## Key owner decisions
Sources: /Users/sambalicious/Desktop/codes/job-assistant/.runs/epic-0010/scope.md and .runs/epic-0010-c/scope.md.
- OQ-1: Job title and Company are Candidate-typed, required for a description-only paste (and link+description with a non-ATS link); Eve does not extract them.
- OQ-2: 200-30,000 chars; refuse over the limit (PRD default).
- OQ-3: a readable Greenhouse/Lever/Ashby link wins; pasted text not stored; result says employer's page used; lookup failure falls back to pasted text, manual-only.
- OQ-4: update unless applied (PRD default (a)-(d)); outcomes attached/replaced/stored/stored_lookup_failed.
- OQ-5: pasted postings are exempt from EPIC-0006 hiding; shown under their decision with a Pasted mark.
- OQ-6: no confirmation for ineligible jobs (warning only, never auto-submitted).
- OQ-7: mark-as-applied deferred to backlog.
- I-6: ATS link + description with no title/company whose lookup fails is refused, stores nothing, asks for title and company, typed text stays in the form.
- PD-6.5 parity: no posting delete route exists; pasted text is kept while held and removed via clearMinimalRecord, same rules as other Job Posting text. Gherkin SAFE:231/237/243 rewritten to this (no owner decision needed).
- PD:124 narrow CTJ-01 update: amend PD:124 to allow editing apps/e2e/tests/check-this-job.phase2.spec.ts:48 to expect the link button plus the C-PD-1 description toggle; toggle stays in the Check this job region.
- Truthfulness unchanged; pasted postings never auto-submitted; no linkedin.com or Google requests; text bounded and untrusted.

## Heading index (line numbers)
api-contract.r1.md: 1 title; 3 Changes in r1; 21 Version; 25 Base URL; 29 Authentication; 33 Common response envelope; 37 Error format; 67 Endpoints; 275 MSW handlers (Frontend); 294 Compatibility and breaking changes; 301 Known risks and trade-offs; 309 Changelog; 317 Gherkin scenario coverage; 321 TL;DR.

architecture.r1.md (mostly ### level): 1 title; 3 Changes in r1; 16 Core technical problem; 20 Architecture decision; 24 System context diagram; 60 Key design decisions (78 data model 0031, 106 storage, 149 re-paste/duplicates, 180 Gherkin interpretations I-1..I-7, 192 manual-only enforcement, 209 visibility exemption, 217 evaluation reuse, 230 untrusted text and size bounds, 243 spend and pause, 254 API outline, 278 frontend touch points); 300 Data flow; 327 Scalability; 333 Hard-to-reverse decisions; 341 Defers; 351 Risks; 361 Public routes changed (no); 368 TL;DR.

design-spec.r2.md: 1 title; 3 Changes in r2; 12 Changes in r1; 32 UX flows; 68 References; 81 Screen blueprints; 240 Screen and component inventory; 256 Feedback matrix; 285 Status map; 297 Copy slots; 346 Interaction patterns; 374 Style decisions; 378 Worst-case data; 393 Accessibility; 407 Responsive behavior; 415 Contract mapping; 430 Open design questions; 436 TL;DR.

threat-model.md: 1 title; 28 Threat model (###); 38 Threats, controls and candidate-review checks; 59 Required checks (###); 63 Vulnerability findings; 75 Auth review; 82 Secrets review; 86 Dependency risks; 90 Data handling and privacy; 99 Security checklist.

## Open blockers
- BLOCKER[gherkin] PD:124 vs PD:44: owner chose narrow CTJ-01 update; the gherkin edit is in flight.
- QA gate failures on 1da2c24d: RP:96 product defect (ATS "no job content" judged on composed text; fix: judge the description body); database.int-spec.ts:111 inventory lacks 0031; row-level-security.int-spec.ts:219 does not classify job_posting; QA test defects (e2e openPanel helper, RP:46/PD:284, RP:172, RP:260 oracles); 29 scenarios without tests (DOC:76..193, MO:83/103/111, SAFE list in test-plan.md); EV:125/EV:139/DOC:155/DOC:175 rely on mocks.
- Doc note MO:207: invitee gets 409 feature_not_yet_available (ConvertedFeatureGuard first); contract r1 already documents it (CT-01).

## Runs (under /Users/sambalicious/Desktop/codes/job-assistant/.runs/)
- epic-0010: STOPPED (budget).
- epic-0010-b: BLOCKED after the QA gate failure (graph lacked backend, gherkin and QA-authoring tasks); kept as evidence.
- epic-0010-c: active, base 08ee3a13. Tasks: gherkin, backend, qa-tests; then QA gate, Security, code review. Cost reporting_only; about USD 61 spent so far, 30-45 more estimated.
Branch feat/epic-0010-pasted-description; worktree /Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0010.
