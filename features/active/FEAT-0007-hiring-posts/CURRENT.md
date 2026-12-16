# EPIC-0007 current digest

Status: all three phases passed their gates (QA, Security, independent code review: Phase 2 PASS at 40771bf, Phase 1 PASS at 412ee14, Phase 3 PASS at 186ae68, hardening batch PASS at 3724811 on chore/epic-0007-hardening, not pushed). Merge/deploy state: unknown (no file records a merge). Newest file date: 2026-12-02 (D17-D20 and the v1.34.0 contract delta are uncommitted; the gate files date from 2026-10-28).

Scope: hiring-focused search links (Phase 1), "Check this job" paste (Phase 2, ships first), per-user Hiring Alert feeds and Hiring posts (Phase 3, last). Ship order: Phase 2, 1, 3 (owner-decisions.md D3).

## Latest files

Older revisions are "superseded: read only if a task names it". Paths relative to the epic folder.

| Artifact | LATEST path | Lines | Contains |
|---|---|---|---|
| owner decisions | owner-decisions.md | 90 | D1-D20, binding (D12-D16 make verification per user; D17-D20 retarget the hiring links, contract v1.34.0) |
| follow-ups | follow-ups.md | 53 | Pre-existing bugs and Low/Info findings from all gates |
| prd | prd.r2.md | 335 | PRD with D10-D16 applied (supersedes prd.md, prd.r1.md) |
| architecture | architecture.r2.md | 545 | Phase 3 per-Candidate verification, D4 measurement, boundaries |
| design-spec | design-spec.r3.md | 992 | Flows H1-H8, blueprints B1-B5, copy slots (r3 = B-3 row meta clamp only) |
| api-contract | api-contract.r1.md | 681 | Phase 1/2/3 contract; Phase 3 per-Candidate verification route |
| copy-deck | copy-deck.r3.md | 338 | Keyed strings (r3 = C-DATA-1 privacy retention line only) |
| gherkin | gherkin/README.md (r6) | 248 | Index; features: check-this-job (413), daily-summary-hiring (343), hiring-alert-feeds (1065), hiring-posts (462), hiring-search-links (655), hiring-view (338), outbound-and-separation (209), all in gherkin/ |
| backend-spec (contract task) | backend-spec.r1.md | 376 | Contract-task spec (r1) |
| backend-spec (Phase 3 impl) | backend-spec.r2.md | 367 | Phase 3 backend implementation report, HEAD b7531d8 |
| frontend-spec | frontend-spec.md | 202 | Phase 2 frontend handoff (Hiring view, Check this job); no later frontend-spec file |
| threat-model | threat-model.r1.md | 250 | Design-time threat model, Phase 3 revised (diffs vs threat-model.md) |
| test-plan Phase 2 | test-plan.r2.md | 197 | QA gate r2, candidate 40771bf |
| test-plan Phase 1 | test-plan-phase1.r1.md | 284 | QA gate recheck, candidate 412ee14 |
| test-plan Phase 3 | test-plan-phase3.r3.md | 101 | QA gate r3, candidate 186ae68: definition of done met |
| security Phase 2 / 1 / 3 | security-review.md (156) / security-review-phase1.md (131) / security-review-phase3.md (212) | | All PASS, no blockers |
| code-review Phase 2 / 1 / 3 | code-review.md (195) / code-review-phase1.md (166) / code-review-phase3.md (93) | | All PASS (approve) |
| design-review Phase 2 / 1 / 3 | design-review.md (47) / design-review-phase1.md (57) / design-review-phase3.md (257) | | Phase 3 had B-1, B-3 resolved via re-check; design-spec r3 |
| hardening batch | hardening/implementation.md (52), hardening/qa-gate.md (105), hardening/security-review.md (160), hardening/code-review.md (87) | | 10 follow-up fixes; QA PASS, Security PASS, review PASS |

Superseded: prd.md, prd.r1.md, architecture.md, architecture.r1.md, api-contract.md, design-spec.md, design-spec.r1.md, design-spec.r2.md, copy-deck.md, copy-deck.r1.md, copy-deck.r2.md, backend-spec.md, test-plan.md, test-plan.r1.md, test-plan-phase1.md, test-plan-phase3.md, test-plan-phase3.r1.md, test-plan-phase3.r2.md, threat-model.md.

## 2026-12-02 delta (uncommitted)

- **D17/D18:** the LinkedIn hiring link drops the hint clause, and once technologies are saved it drops the role clause too; the technologies carry the role. `linkedinExpression` is roughly five to seven operators instead of thirteen.
- **D19:** the Google `q` and the Alerts query end with one negation group of the Candidate's excluded relocation countries, `-("Oman" OR ... OR "Pakistan")`. LinkedIn never carries it. `GET /v1/stack-posts/hiring-search-inputs` gains `excludedCountryTerms` (contract v1.33.0).
- **D20:** Job Preferences gains `targetCountries`, a search-country list (EPIC-0002 D22 is the form side). When set, Google and Alerts gain the country names plus their main cities plus `remote`; LinkedIn carries no country group at all: it keeps the D17/D18 hiring phrases and technologies (revised 2026-12-10: every country variant returned no results). `hiring-search-inputs` returns the groups as `targetCountries` (contract v1.34.0). Empty means no filter, which is every row saved before v1.34.0.
- Docs, oracles and both suites were updated; no gate has re-run on this delta yet, so treat it as **unreviewed** until QA, Security and a fresh code review cover it.

## Key decisions

- Phase 2 first, Phase 1 after EPIC-0006 merges, Phase 3 last. (source: owner-decisions.md D3, "Ship order")
- Hiring query groups of 4 technologies (`HIRING_SEARCH_GROUP_SIZE = 4`); practitioner links keep 8. (source: architecture.r2.md#Key design decisions; owner-decisions.md D4)
- Each Candidate has up to 10 Hiring Alert feeds, separate from the 10 practitioner feeds. (source: owner-decisions.md D5)
- Daily summary shows the first target Role family in display order. (source: owner-decisions.md D6)
- linkedin.com URL in Check this job: warn and allow ("Save it anyway"). (source: owner-decisions.md D7)
- Only Check this job is the filled button in the Hiring view; rows may use up to 7 lines at 375px. (source: owner-decisions.md D8, D9)
- Pasted links follow EPIC-0006 hide rules; hidden result shows "Saved, but hidden: {reason}". (source: owner-decisions.md D10)
- No operator: every pasted link, feed and Hiring post belongs to one Candidate; an invitee's pasted link is saved and shown "Waiting to be checked" until EPIC-0002 slice D. (source: owner-decisions.md D12, D13, D11)
- Each user records their own permitted-use check before adding Hiring Alert feeds: new table `hiring_feed_verification` (forced RLS), `PUT /v1/stack-posts/hiring-feeds/verification`, `canRecordVerification` removed, no backfill. (source: owner-decisions.md D14, D16; architecture.r2.md#r2 changes; api-contract.r1.md#TL;DR for downstream agents)
- Registration check order: body, 409 alert_feeds_not_verified, limit_reached, duplicate, in_other_list, fetch refusals, locked re-check under a per-Candidate advisory lock. (source: architecture.r2.md#r2 changes item 5-6)
- Phase 3 tables separate from EPIC-0005 (hiring_alert_feed, hiring_post, hiring_post_run, hiring_feed_verification); migration expected 0021, contract v1.20.0. (source: architecture.r2.md#Key design decisions; api-contract.r1.md TL;DR)
- EPIC-0005 Stack posts shared Operator record stays as built; per-user move is EPIC-0008. (source: owner-decisions.md D15 and confirmation line)

## Contract / spec index

api-contract.r1.md (681 lines):
- 5 r1 changes; 39 Base URL; 43 Authentication; 55 Common envelope; 59 Error format
- 73 Phase 2 Check this job; 79 POST /v1/job-postings/links (reused unchanged)
- 138 Phase 1 Hiring links; 150 New exports in stack-search-links.ts; 236 Query construction; 269 GET hiring-search-inputs; 305 Daily summary
- 333 Phase 3 Hiring Alert feeds and posts; 337 Contract additions; 379 GET hiring-feeds; 406 PUT hiring-feeds/verification; 456 POST hiring-feeds
- 521 Change to POST alert-feeds; 527 DELETE hiring-feeds/{id}; 535 GET hiring-posts?page=; 556 Behaviour without an endpoint; 569 Daily summary Phase 3 additions
- 592 Migration; 607 Authorization summary; 622 Backend risks; 632 Contract version; 651 Gherkin responsibility map; 663 TL;DR; 678 Blockers

design-spec.r3.md (992 lines; r3 delta at 3-19, r2 history 20, r1 history 38; full body is cumulative):
- 63 UX flows; 69 H1 Hiring view; 79 H2 hiring search; 96 H3 copy query; 102 H4 Check this job; 121 H5 linkedin warning; 129 H6 Hiring Alert feeds; 143 H6b permitted-use record; 163 H7 Hiring posts; 180 H8 daily summary
- 209 Screen blueprints; 229 B1 search links; 338 B2 Check this job; 421 B3 Hiring Alert feeds; 516 B4 Hiring posts; 599 B5 summary email
- 642 Inventory; 673 Feedback matrix; 730 Status map; 742 Copy slots; 885 Interaction patterns; 900 Worst-case data; 924 Accessibility; 941 Responsive; 960 Open design questions; 975 Blockers; 984 TL;DR

## Open blockers / follow-ups

- api-contract.r1.md:678 lists BLOCKER[gherkin] (Phase 3 scenarios assume shared record) and BLOCKER[copywriter] (verification dialog copy). Later files (gherkin README r6 "None open", copy-deck r3) supersede these; explicit closure of the copywriter blocker is not recorded.
- follow-ups.md FU-1 (expired-session redirect drops reason=expired, pre-existing), FU-2 (500 on paste when no job_criteria row, EPIC-0002 slice C), FU-3 (full-repo turbo run times out on loaded host).
- Low/Info findings from gates (SEC-P1-01/02, SEC-P2-01..03, SEC-P3-01..03, CR-*): none blocking; listed in follow-ups.md. SEC-P3-01 (canonicalUrl used as href) is still open.
- Hiring pause note for invitees was done in EPIC-0008 (follow-ups.md, "Done in EPIC-0008").

## How to read

Read this digest first, then open only the section needed (use offset/limit with the line numbers above).
The API contract (api-contract.r1.md) must still be passed WHOLE to Backend/Frontend implementers.
