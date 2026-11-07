# EPIC-0001 current digest

Status: MVP slices 1-9 built and merged per the contract changelog (latest contract v1.23.0, "Apply anyway"); no done/in-progress marker file exists in the folder, so overall epic status is unknown. Newest file: 2026-10-28 (api-contract.md, copy-deck-12-month-expiry.md, design-spec-12-month-expiry.md, SEO r1, two gherkin files).

## Latest files
Paths relative to the epic folder. Older revisions are "superseded: read only if a task names it".

| Artifact | LATEST path | Lines | Contains |
|---|---|---|---|
| prd (MVP) | prd.r4.md | 270 | Full MVP PRD, Candidate decisions r4 (Gmail Outcome tracking post-MVP); TL;DR at "### TL;DR for downstream agents" |
| prd slice 8 | prd-slice-08-postings-paging-filter.md | 359 | Keyset paging, Posting filter, role families, pre-filter (ACs 8P/8F/8M/8S) |
| prd slice 8d | prd-slice-08d-postings-follow-ups.md | 241 | Review follow-ups: pre-filter words, multilingual business-dev skip |
| prd slice 8e | prd-slice-08e-prefilter-follow-ups.md | 209 | Two pre-filter gaps (French "Ingenieur(e) logiciel", SEC-8D-06/07) |
| prd slice 9 | prd-12-month-expiry.md | 144 | Automatic 12-month expiry, decisions D-E1..D-E14 |
| architecture (MVP) | architecture.r1.md | 411 | Modular monolith; Playwright MCP + submit fence (r1 includes r0 content) |
| architecture slice 9 | architecture-12-month-expiry.md | 393 | `retention.daily` job, api orphan-file sweep, `GET /v1/retention` |
| design-spec (MVP) | design-spec.r4.md | 1469 | Whole dashboard UX: flows, inventory, patterns, style, a11y (r4 = Gmail removed) |
| design-spec slice 8 | design-spec-slice-08-postings-paging-filter.r4.md | 31 | DELTA on r3. r3 (201 lines) is a delta on r2 (689 lines, the full slice 8 spec). Read r2 for the base, then r3, r4 |
| design-spec slice 9 | design-spec-12-month-expiry.md | 379 | /privacy Retention section, Expires column, retention filters |
| api-contract | api-contract.md | 906 | Single contract, all slices, v1.23.0, changelog at end (EPIC-0006/0007/0008 contracts live in their own epic folders) |
| copy-deck slice 8 | copy-deck-slice-08-postings-paging-filter.r3.md | 34 | NO-CHANGE re-pin only. The deck itself is r2 (186 lines, 56 slots) |
| copy-deck slice 9 | copy-deck-12-month-expiry.md | 147 | 32 `C-RET-*` slots (r3, edited in place) |
| seo-plan slice 8 | seo-plan-slice-08-postings-paging-filter.r3.md | 30 | No change; r2 (28 lines) stands. Authenticated pages only |
| seo-plan slice 9 | seo-plan-12-month-expiry.r1.md | 5 | No change; base seo-plan-12-month-expiry.md (54 lines): nothing indexable, noindex |
| gherkin summary | gherkin/SUMMARY.md | 643 | Scenario counts per file, revision notes (r3 section) |
| gherkin (22 .feature) | gherkin/*.feature | 118-1211 each | Largest: postings-paging-and-filter 1211, automatic-expiry 1001. Newest 2026-10-28: discovery (431), postings-page-filter (639), data-retention-and-privacy (171) |
| test-plan, threat-model, reviews | none in this folder | - | Not present here (run reports live under `.runs/`, outside the epic folder) |

Gherkin files are passed whole to implementers; do not summarise them.

## Key decisions
- Single-Candidate self-hosted assistant; discovery daily 08:00 WAT; max 5 Applications per WAT day, only after Activation Gate passes (source: prd.r4.md#TL;DR for downstream agents)
- Submission only via Greenhouse, Lever, Ashby; nine Blocked reasons; only evidenced Confirmed Submissions count as applied (source: prd.r4.md#TL;DR for downstream agents)
- Gmail Outcome tracking is post-MVP: Outcomes recorded by hand, no Unmatched Messages; notifications via Candidate's Gmail SMTP app password (source: design-spec.r4.md#TL;DR for downstream agents)
- Modular monolith: NestJS-on-Fastify, `api` + `worker` processes, PostgreSQL 17 as store and queue, one VPS, Docker Compose (source: architecture.r1.md#TL;DR for downstream agents)
- r1: `browser` (Playwright MCP, internal network) and `egress` Squid proxy containers; deterministic-first fill, form agent has 7 wrapper tools only, backend clicks submit once after committing `submitting` (source: architecture.r1.md#Architecture decision)
- Typical cost about USD 28-29/month, caps at most about USD 34 (source: architecture.r1.md#TL;DR for downstream agents)
- Slice 8: keyset paging (`limit` 1-100, default 25, HMAC cursor bound to tab and filter), family any-of plus title keyword filter; filter never changes status or submission (source: prd-slice-08-postings-paging-filter.md:113 and api-contract.md:748)
- Pre-filter changes apply only to newly stored postings; stored postings keep status (source: prd-slice-08-postings-paging-filter.md:272)
- Slice 9: `retention.daily` at 03:00 WAT, singleton, `retryLimit: 0`, deletes via the shared `deleteDetails` path; expiry = creation date + 1 year, 29 Feb -> 28 Feb (source: prd-12-month-expiry.md:42,59)
- Expiry skips global pause, uncertain/blocked/queued/awaiting_review items, and has a 30-day launch grace; no Candidate on/off setting, operator switch `RETENTION_JOB_DISABLED=1` (source: prd-12-month-expiry.md:61,64,66,75)
- Worker document volume stays read-only; an hourly api sweep removes orphan files older than 24 h (source: architecture-12-month-expiry.md#TL;DR for downstream agents)
- Contract versioning: all versions renumber at merge; v1.23.0 apply-anyway lets `POST /v1/applications` accept `skipped` and `excluded` postings (source: api-contract.md#Changelog)

## Contract / spec index
api-contract.md (906 lines, v1.23.0):
- 1 title/scope; 7 Base URL; 14 Authentication; 35 Common response envelope; 39 Error format; 125 Endpoints
- 138 Google sign-in; 176 session; 196 ai-provider; 228 career-profile; 285 approved-answers; 308 salary; 324 candidate-settings
- 330 Slice 3 Job Sources/discovery; 384 `GET /v1/job-postings` (v1.12.0 paging/filter, to 512); 523 posting links; 533 eligibility-settings
- 546 Slice 4 Applications/documents; 556 `POST /v1/applications`; 563 `GET /v1/applications`; 583 documents generate; 595 documents
- 600 Slice 5 submission/Activation Gate; 604 submission status; 614 samples; 631 mark-confirmed; 643 existing-applications; 648 submissions views; 658 samples/dashboard counts (v1.7.0)
- 684 Slice 6 notifications; 714 Slice 7 cost ceiling/pauses/deletion; 748 Slice 8; 756 8d; 767 8e
- 775 Public request access (EPIC-0003); 808 Slice 9 12-month expiry (`GET /v1/retention`); 830 EPIC-0002 A2 (`GET /v1/me`)
- 845 Sign-in page query contract; 859 Notes for the Frontend Engineer; 872 Changelog

design-spec.r4.md (1469 lines, sections): 1 UX flows (83 F1 first run; 225 F4 postings/Eligibility/Match; 321 F7 notifications; 347 F10 controls/cost/data; 447 Gmail post-MVP appendix); 514 Screen and component inventory (569 Composite blocks); 816 Interaction patterns (835 Empty states; 853 Transitions); 1256 Style decisions (1279 Colour); 1381 Accessibility; 1442 Responsive; 1454 TL;DR.

design-spec-12-month-expiry.md (379): 5 TL;DR; 13 Scope and surfaces; 60 Blueprints; 244 Feedback matrix; 278 Copy slots; 324 Worst-case data; 338 Accessibility; 364 Open questions; 375 Blockers.

architecture.r1.md (411): 7 Core problem; 11 Architecture decision; 19 System diagram; 99 Key design decisions; 252 Data flow; 331 Scalability; 382 Hard-to-reverse; 392 Defers; 405 TL;DR.

## Open blockers / follow-ups
- BLOCKER[product-manager] OQ-A1 (no Blocked reason for "automation could not complete the form") at architecture.r1.md:316; prd.r4.md lists nine reasons including that one, so likely resolved, but not stated explicitly: unknown.
- prd-12-month-expiry.md Blockers: "No blocker"; build waits on two prerequisites under its Open questions (architecture migration name 0014 or later, D-E14).
- design-spec-12-month-expiry.md still carries stale PENDING-1/PENDING-2 markers; the PRD r1 and copy deck resolve them (D-E8, D-E9). Follow the PRD.
- design-spec.r4.md open, non-blocking: OQ-D13, D27, D29, D31, D32 (line 1454 area).
- Handoffs from prd-12-month-expiry.md (Gherkin/Copywriter edits): applied status unknown; gherkin/automatic-expiry.feature is dated 2026-10-23.

## How to read
Read this digest first, then open only the section needed using offset/limit from the indexes above.
The API contract (api-contract.md) must still be passed WHOLE to Backend/Frontend implementers; Gherkin files are also passed whole.
