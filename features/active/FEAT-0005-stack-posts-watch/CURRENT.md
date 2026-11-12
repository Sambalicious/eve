# EPIC-0005 current digest

Status: built and QA-verified. test-plan.md: QA verdict PASS on `feat/epic-0005-stack-posts` @ 91ce7e6 (5471/5471 checks, real-stack HTTP 78/78, UI 38/38, SEO E1-E10); 9 `@manual` race scenarios pending a named executor (later Gherkin r4 says they now cite `apps/api/test/stack-posts-races.int-spec.ts`). Contract v1.15.2 (follow-ups batch 2, run epic-0005-g). QA is not merge/deploy approval. No security-review or code-review file exists in this folder. Newest file: 2026-10-23 (mtime).

## Latest files
Paths relative to this folder. "superseded": read only if a task names it.

| Artifact | Latest path | Lines | Contains |
|---|---|---|---|
| prd | prd.r1.md | 249 | Stack posts watch PRD; ACs 1.1-9.3 (:82); decisions D-E5-1..21 (:175) |
| architecture | architecture.r1.md | 646 | Base design (:1-430) + Revision r1-r4 appended (:433+), binding shapes |
| design-spec | design-spec.r2.md | 769 | Flows F1-F7, blueprints B1-B4, copy slots; r2 adds N-7 scrollable verification dialog |
| api-contract | api-contract.md | 310 | Contract v1.15.2, 5 endpoints, error format, changelog |
| copy-deck | copy-deck.md | 279 | `C-SP-*` keys, includes revisions r1-r2 |
| seo-plan | seo-plan.md | 118 | `/stack-posts` not indexed (authenticated CSR), crawl config, `rel` attributes |
| backend-spec | backend-spec.md | 329 | Implementation, per-feature Gherkin coverage, repair waves, follow-ups r1 |
| frontend-spec | frontend-spec.md | 379 | Page components, state, Gherkin r3/r4 UI coverage, repair waves |
| devops-config | devops-config.md | 316 | Migration 0013 deploy, rollback, egress, pg-boss schedule, observability |
| test-plan | test-plan.md | 328 | QA report: PASS, execution evidence, coverage, findings (Low/Info) |
| gherkin | gherkin/README.md | 177 | Index at r4; 308 scenarios; AC map and revision notes |
| gherkin features | gherkin/*.feature: alert-feed-verification 487, alert-feeds 936, daily-summary 432, daily-summary-new-posts 120, outbound-and-separation 179, posts-list 310, search-links 330, stack-post-ingestion 498, stack-posts-page 314 | n/a | One file per area; open only the one a task names |

Superseded: prd.md; architecture.md; design-spec.md; design-spec.r1.md. (No threat-model, security-review or code-review file here.)

## Key decisions
- Build search links, never fetch them; Google Alerts RSS feeds are the only ingestion path. (source: prd.r1.md#Decisions made, items 1, 5)
- Groups of up to 8 terms; entered form, no alias expansion; LinkedIn `NOT hiring`, Google `-hiring -job`, past week. (source: prd.r1.md#Decisions made, items 2-4)
- Strict feed URL pattern with path-restricted allowlist; read target from redirect parameter, never follow. (source: prd.r1.md#Decisions made, items 6-7)
- Store only six fields plus first-seen time, plain text; technologies matched once at fetch time. (source: prd.r1.md#Decisions made, items 8-9)
- Reads every 6 hours (02:00, 08:00, 14:00, 20:00 WAT), max 10 feeds, retention 90 days or 2,000 posts. (source: prd.r1.md#Decisions made, items 10, 21)
- Verification of permitted use is per source, before any read; registration fetch allowed during a global pause, scheduled reads stop. (source: prd.r1.md#Decisions made, items 11-12)
- D-E5-1: registration and reads share failure reasons; non-200 is "Unexpected response", redirect is "Redirected (not followed)". (source: prd.r1.md#Revision r1)
- D-E5-2 / D-E5-5: masked URL = last 6 digits of whole URL; full URL returned only at registration. (source: prd.r1.md#Revision r1)
- D-E5-3 / D-E5-4: "new" = first seen after last summary actually sent, else past 24 hours; no snippets in email. (source: prd.r1.md#Revision r1)
- Singleton rows with no candidate identifier (ADR 0009 Proposed); later made per-Candidate by EPIC-0002 r5 (see ../EPIC-0002-multi-user-onboarding/r5-addendum.md). (source: prd.r1.md#Decisions made, item 14)
- Label (60) and basis (500) count Unicode code points; C0/C1/bidi/zero-width controls refused as `invalid_characters`. (source: api-contract.md#Changelog v1.15.1, v1.15.2)
- Internal error during a scheduled read leaves feed state unchanged (no seventh reason code); lock waits over 3 s give 503 `service_unavailable`. (source: architecture.r1.md#Revision r1 Item 2; #Revision r4 Item 3)

## Contract / spec index
api-contract.md (310 lines): 1 title and new exports | 18 Base URL | 22 Authentication | 34 Common response envelope | 38 Error format | 107 Endpoints | 109 GET /v1/stack-posts/alert-feeds | 147 PUT .../alert-feeds/verification | 181 POST .../alert-feeds | 250 DELETE .../alert-feeds/{id} | 258 GET /v1/stack-posts?page=n | 290 Data the page builds itself | 295 Behaviour without an endpoint | 304 Changelog

design-spec.r2.md (769 lines): 3 Revision r2 | 35 Revision r1 | 56 UX flows | 62 F1 stack search | 73 F2 copy Alerts query | 81 F3 permitted use | 91 F4 register feed | 102 F5 feed health/remove | 114 F6 read posts | 128 F7 daily summary email | 150 Screen blueprints | 159 B1 Search links | 243 B2 Alert feeds | 333 B3 Posts | 403 B4 email section | 450 Inventory | 476 Feedback matrix | 529 Status map | 542 Copy slots | 685 Interaction patterns | 700 Worst-case data | 720 Accessibility | 734 Responsive | 750 Open design questions | 762 TL;DR

architecture.r1.md useful sections: 79 Data model (migration 0013) | 141 Outbound client | 172 Feed parser | 210 Matching | 214 Link builder | 244 Error codes | 281 API sketch | 317 Registration flow | 325 Scheduled read flow | 338 Daily summary integration | 357 Security | 433 Revision r1 | 505 Revision r2 | 542 Revision r3 | 557 Revision r4 | 644 TL;DR (r4)

## Open blockers / follow-ups
- No open BLOCKER lines. Earlier BLOCKER[architect], BLOCKER[gherkin] and BLOCKER[product-manager] items are marked resolved (architecture.r1.md:421; prd.r1.md:232; copy-deck.md:271-272). frontend-spec.md:275 records "No BLOCKER" with non-blocking Designer findings.
- 9 `@manual` race scenarios were pending a named executor at QA time (test-plan.md#Definition of done); gherkin README r4 says they were since automated in `stack-posts-races.int-spec.ts`. Treat current state as unknown.
- Low test gaps routed to backend/frontend engineers; Info items to docs owner and PM (test-plan.md TL;DR).

## How to read
Read this digest first, then open only the section needed (use offset/limit with the line numbers above); architecture.r1.md and design-spec.r2.md contain revision sections after the base text.
The API contract (api-contract.md) must still be passed WHOLE to Backend/Frontend implementers.
