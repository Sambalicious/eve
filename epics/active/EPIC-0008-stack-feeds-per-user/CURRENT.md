# EPIC-0008 current digest

Status: gates passed on candidate 0606f05 (QA gate r2 VERIFIED, Security PASS, independent code review no blockers, design review PASS). After the gates, the merge of origin/main a16ccdc (MG-1..6) and owner decision OWN-1 (`globalPaused` field, contract r2) were recorded; whether the gates were re-run on that final candidate is unknown. Merge: no epic file states it (repo git log shows "Merge pull request #54 ... feat/epic-0008" on main). Newest file date: 2026-10-28 (all files share this mtime).

Scope: Stack posts (EPIC-0005) Alert feeds move from one shared Operator-written permitted-use record to each Candidate's own record; scheduled reads, registration gate and daily summary gate follow the Candidate's own record.

## Latest files

No revisions exist except the QA gate; every other file has a single version. Paths relative to the epic folder.

| Artifact | LATEST path | Lines | Contains |
|---|---|---|---|
| prd | prd.md | 188 | PRD with ACs 1.1-8.x |
| decisions | overnight-decisions.md | 132 | Provisional decisions OD-*, OD-D*, GH-*, OD-C*, AR-*, BE-*, FE-*, MG-*, OWN-1 |
| architecture | architecture.md | 304 | Table, migration, route/module changes, tests to change |
| design-spec | design-spec.md | 401 | Flows S1-S4, blueprints B1-B2, copy slots |
| api-contract | api-contract.md | 623 | v1.22.0 contract (r2 OWN-1 note on top); migration 0024 |
| copy-deck | copy-deck.md | 169 | Keyed strings for the Stack posts view |
| gherkin | gherkin/README.md | 59 | Index; features: stack-feed-own-record (487), stack-feed-registration-gate (240), stack-feed-scheduled-reads (308), daily-summary-stack-gate (189), stack-feed-isolation (174), stack-feed-migration (331), stack-feed-copy-and-unchanged (190), all in gherkin/ |
| backend-spec | backend-spec.md | 306 | Contract task spec, BE-1..8, responsibility map |
| threat-model | threat-model.md | 147 | Design-time threat model T8-1..T8-11 |
| qa gate | gates/qa-gate.r2.md | 163 | VERIFIED on 0606f05 (supersedes gates/qa-gate.md FAIL, gates/qa-gate.r1.md NOT VERIFIED) |
| security | gates/security-review.md | 188 | PASS, 9 required checks |
| code review | gates/code-review.md | 100 | No blocking findings, advisories CR-E8-01..05 |
| design review | gates/design-review.md | 75 | PASS at 375/1280px, light and dark |

Superseded: gates/qa-gate.md, gates/qa-gate.r1.md (read only if a task names them).

## Key decisions

- Per-Candidate table `alert_feed_candidate_verification`, same columns, checks and policy as `hiring_feed_verification`. (source: overnight-decisions.md AR-1)
- Migration is `0024-alert-feed-candidate-verification` (renumbered from 0022 after EPIC-0002 A2 took 0022/0023); contract is v1.22.0 (was v1.21.0). (source: overnight-decisions.md#Merge note MG-1, MG-2)
- Copy the Operator's shared record into the Operator's own row only when exactly one Operator and one shared row exist; never copy to invitees. (source: overnight-decisions.md OD-1, OD-2, AR-2)
- Keep the legacy shared `alert_feed_verification` table for one release, unread and removed from the Kysely type; drop later. (source: overnight-decisions.md OD-3, AR-5)
- Two separate per-Candidate records (Stack posts and Hiring), not merged. (source: overnight-decisions.md OD-4)
- `PUT /v1/stack-posts/alert-feeds/verification` keeps its route and schema; all three `isOperator` checks removed; any Candidate saves own record, body key naming another Candidate is a 400. (source: overnight-decisions.md OD-5, AR-3, GH-4, BE-6)
- Registration keeps only the per-Candidate advisory lock and re-checks the caller's own row. (source: overnight-decisions.md AR-4)
- Scheduled read: Stack posts loop over active Candidates, then Hiring loop; per-Candidate failures are recorded and not rethrown. (source: overnight-decisions.md OD-6, AR-6, AR-10)
- Daily summary gate uses the summary Candidate's own Stack posts record. (source: overnight-decisions.md AR-7)
- Rollback path A: delete the 0024 `kysely_migration` row and start the previous image; shared row untouched. (source: overnight-decisions.md AR-8)
- Invitees with feeds from before migration see a not-recorded panel plus a read-only feed list; copy says "Permitted use" not "verification"; C-SP-PAUSED reworded. (source: overnight-decisions.md OD-D3, OD-D5, OD-D6)
- OWN-1: both `GET /v1/stack-posts/alert-feeds` and `GET /v1/stack-posts/hiring-feeds` gain required `globalPaused: boolean` because invitees get 409 from `GET /v1/controls`. (source: overnight-decisions.md#Owner decision after merging main; api-contract.md:1-3)
- Basis: EPIC-0007 D12/D15 supersede EPIC-0002 K6/D24 for Stack posts. (source: overnight-decisions.md MG-4)

## Contract / spec index

api-contract.md (623 lines):
- 13 What changes, in one paragraph; 17 Base URL; 21 Authentication; 33 Common envelope; 37 Error format
- 62 Endpoints; 64 GET alert-feeds (behaviour change); 110 GET hiring-feeds (r2 field added, OWN-1); 114 PUT alert-feeds/verification; 192 Record cannot be deleted (no endpoint)
- 204 POST alert-feeds (gate change); 242 DELETE alert-feeds/{id}; 246 GET /v1/stack-posts (unchanged)
- 252 Internal contracts; 254 Scheduled Stack posts read per Candidate; 280 Daily summary gate; 294 Repository helper
- 306 Migration 0024; 363 Authorization summary; 374 Cross-Candidate registry; 386 Tenancy and source guards
- 391 Backend risks; 399 Contract version; 410 Changelog; 417 Gherkin responsibility map; 613 Blockers; 621 TL;DR

design-spec.md (401 lines):
- 9 UX flows; 17 S1 Alert feeds section states; 27 S2 Record or update permitted-use; 39 S3 Posts section; 48 S4 Daily summary email; 57 Failure paths
- 75 Screen blueprints; 81 B1 Alert feeds; 204 B2 Posts
- 246 Inventory; 259 Feedback matrix; 284 Status map; 293 Copy slots; 343 Interaction patterns; 355 Worst-case data; 366 Accessibility; 378 Responsive; 382 Open design questions; 391 Blockers; 395 TL;DR

## Open blockers / follow-ups

- BLOCKER[gherkin] G-1 (api-contract.md:615, backend-spec.md:293): `stack-feed-own-record:318` and `:326` expect `unauthenticated`, the guard answers 401 `session_expired`; BE-4 keeps the guard. Closure not recorded in the files.
- QA gate blockers QG-1..QG-4 (gates/qa-gate.md) and QG-10 (gates/qa-gate.r1.md) are resolved per gates/qa-gate.r2.md.
- Code review advisories: CR-E8-01 (summary reads basis column, Low), CR-E8-02 (Candidates without a record never get retention, but copy says posts age out, Low); others in gates/code-review.md.
- Backlog stated in overnight-decisions.md: drop legacy `alert_feed_verification` later (OD-3); one check for both lists (OD-4). All OD/AR/BE/FE decisions are marked provisional until the owner confirms.

## How to read

Read this digest first, then open only the section needed (use offset/limit with the line numbers above).
The API contract (api-contract.md) must still be passed WHOLE to Backend/Frontend implementers.
