# EPIC-0004 current digest

Status: built and verified on branch `epic-0004/job-criteria` (code review APPROVE, QA gate PASS, design review r2b passes, no blockers); base PR #11 merged to `main` per backend-spec.r5. Many bug-repair follow-ups (g1 to g10, h1) recorded after. No release approval. Newest file date: 2026-10-23 (all files share this mtime; file text dates run 2026-10-21 to 2026-10-22).

## Latest files

Rule: highest rN is latest. Everything listed under "superseded" is older: read only if a task names it.

| Artifact | Latest path | Lines | What it contains |
|---|---|---|---|
| prd | prd.r4.md | 201 | Goals, ACs 1-7, supersessions of EPIC-0001/0002, open questions, TL;DR (AC 4.12 wording added r4). Superseded: prd.md, r1, r2, r3 |
| architecture | architecture.r1.md | 430 | job_criteria table, migration, extraction, decision function, save/re-decision, rollback. Superseded: architecture.md |
| design-spec | design-spec.r2.md | 470 | Flows J1-J6, blueprints B1-B3, feedback matrix, copy slots, a11y. Superseded: design-spec.md, r1 |
| api-contract | api-contract.r3.md | 214 | v1.15.0: job-criteria GET/PUT, changed job-postings, 429 limit. Superseded: api-contract.md, r1, r2 |
| copy-deck | copy-deck.md | 163 | Keyed strings, decision r3 (AC 4.12 allowance), a11y text |
| seo-plan | seo-plan.md | 76 | No SEO work: authenticated CSR pages stay noindex |
| gherkin | gherkin/*.feature (6 files) | 600 job-criteria-settings, 483 criteria-decision, 440 technology-extraction, 292 re-decision-on-save, 233 migration-and-compatibility, 199 postings-page | Scenarios per area; read whole only when writing tests |
| backend-spec | backend-spec.r5.md | 63 | F3 delta (review nits). Base implementation report is backend-spec.r4.md (661); superseded: backend-spec.md, r1, r2, r3 |
| frontend-spec | frontend-spec.r4.md | 58 | F3 delta. Base is frontend-spec.r3.md (680); superseded: frontend-spec.md, r1, r2 |
| devops-config | devops-config.r3.md | 418 | Migration 0012 deploy, rollback, observability. Superseded: devops-config.md, r1, r2 |
| test-plan / QA | test-plan.r2.md | 170 | QA gate run 3 (candidate 8): all checks PASS. Superseded: test-plan.md, r1 |
| design-review | design-review.r2.md | 161 | Run 3; empty-state flash blocker resolved (r2b passes). Superseded: design-review.md, r1 |
| security-review | security-review.r1.md | 107 | Candidate 8 review; supersedes security-review.md (93) |
| code-review | code-review.md | 100 | CR-01 to CR-09, verdict APPROVE (nits only) |
| follow-up slices | g1-frontend-spec 92 (Save buttons keep focus), g2-gherkin-spec 65 (O3 rows, SEC-011), g4-backend-spec 94 + g4-qa2-spec 16 (SEC-009 comparison budget), g5-backend-spec 111 + g5-frontend-spec 47 (SEC-006 save limit), g6-backend-spec 178 (SEC-002/003 rechecks), g7-backend-spec 73 (lock vs statement timeout), g8-spec 67 (AC 4.12 allowance), g9-design-spec 267 + g9-frontend-spec 122 (criteria note on sample review), g10-backend-spec 98 (SEC-014), h1-backend-spec 116 (SEC-017) | n/a | Each is its own slice, no revisions |

## Key decisions

- Job criteria = min core Match (whole number 1 to 100, default 70) plus up to 20 frameworks and 20 technologies; empty lists mean no technology rule (source: prd.r4.md#TL;DR for downstream agents)
- New `technologies` array in the existing single model call, verified by quote; never sees the Candidate's lists; `null` = not checked, `[]` = none (source: architecture.r1.md#TL;DR for downstream agents)
- Failing postings go to Skipped as `weak_core_match` or new `technology_mismatch`; `technology_mismatch` keeps Match verdict `strong`, so gates must check `status = 'ranked'` (source: architecture.r1.md#TL;DR for downstream agents)
- Save re-decides stored ranked/skipped postings from stored evidence, no AI calls, under 5 s; evaluator takes `FOR SHARE`, save takes `FOR UPDATE` (source: architecture.r1.md#TL;DR for downstream agents)
- Endpoints GET/PUT `/v1/candidate-settings/job-criteria`, CSRF on PUT, no baseVersion (last save wins); errors 400 `bad_request` with `fieldErrors` (source: architecture.r1.md#TL;DR for downstream agents)
- Duplicates (case-insensitive, after aliases, within and across lists) and non-whole Match values are refused (source: prd.r4.md#TL;DR for downstream agents)
- Entry must keep a letter or digit after normalisation, else `entry_disallowed_characters` (decision O3) (source: api-contract.r3.md:5)
- PUT limited to 10 per 60 s per session; 11th gets 429 `too_many_requests` with Retry-After; contract v1.15.0 (SEC-006) (source: api-contract.r3.md:3)
- Slice 8 Postings role-family and title-keyword controls stay; Postings page gets no Job criteria controls (decision D1) (source: design-spec.r2.md:1-12)
- Older postings without technology data pass the technology criterion, labelled "Technologies not checked" (source: prd.r4.md#Open questions)
- Migration renumbered `0012-job-criteria`; pure image rollback is not supported, run the SQL step first (source: devops-config.r3.md:1-12; architecture.r1.md#TL;DR for downstream agents)
- Supersedes EPIC-0001 match-threshold-as-backend-setting scenarios and C-SKIP-4 for `weak_core_match` (source: prd.r4.md#Supersessions)

## Contract / spec index

api-contract.r3.md (214 lines):
- 1 title and r1-r3 notes; 13 Base URL; 17 Authentication; 21 Common response envelope; 25 Error format
- 62 Endpoints; 64 GET job-criteria; 79 PUT job-criteria; 121 Normalisation shared with the UI
- 125 Changed: GET /v1/job-postings; 177 Changed: GET /v1/job-postings/{id}; 202 Unchanged but relevant; 207 Changelog

design-spec.r2.md (470 lines):
- 12 UX flows; 18 J1 set criteria; 28 J2 save fails; 40 J3 validation; 48 J4 two tabs; 53 J5 effect on Postings; 61 J6 technologies of a posting
- 69 Decision: "Technologies not checked" placement; 77 References; 92 Screen blueprints
- 94 B1 Settings section; 166 B2 Postings list changes; 213 B3 Posting detail technologies
- 255 Inventory; 275 Feedback matrix; 315 Status map; 327 Copy slots; 386 Interaction patterns; 401 Worst-case data
- 417 Accessibility; 431 Responsive; 443 Open design questions; 452 Blockers; 463 TL;DR

## Open blockers / follow-ups

- No open BLOCKER recorded in the latest files. design-review.r2.md BLOCKER[frontend-engineer] (false empty state flash) is marked RESOLVED (design-review.r2.md:126).
- prd.r4.md open questions: re-extraction of older postings (non-blocking); extraction quality bar of 30 labelled postings, recall >= 90%, precision >= 95% (blocking for QA sign-off per PRD; whether it was run: unknown).
- test-plan.r2.md: AC 5.11 has no Gherkin scenario (QA-09); 9 scenarios @manual pending.
- code-review.md: nine advisory NITs; CR-01 needed a PM decision (later handled as O3).

## How to read

Read this digest first, then open only the section you need with offset/limit using the line numbers above.
The API contract (api-contract.r3.md) must still be passed WHOLE to Backend/Frontend implementers.
