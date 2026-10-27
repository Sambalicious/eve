# EPIC-0007 Backend spec (contract task) (r1)

Task: `contract` only. No code, migration or git state was changed. The complete API contract handoff is `api-contract.r1.md` in this folder. This revision changes the TL;DR, the data model, the planned directory, risks and blockers for Phase 3 per `architecture.r2.md`, `prd.r2.md` and owner decisions D12 to D16, and records CR-P1-03. The Gherkin coverage table below is the r0 table, kept for reference: its Phase 1 and 2 rows are superseded by the built tests and `test-plan-phase1.r1.md`, and its Phase 3 rows are **pending Gherkin r4** (regenerated in `backend-spec.r2.md`).

## r1 changes

1. TL;DR Phase 1: built at `412ee14` as v1.19.0; CR-P1-03 quote stripping recorded.
2. TL;DR Phase 3: per-Candidate `hiring_feed_verification`; `GET hiring-feeds` without `canRecordVerification`; new `PUT hiring-feeds/verification`; registration order with the caller's own record and a per-Candidate advisory lock; per-Candidate scheduled read and summary gate; four tables, expect `0021`; expect v1.20.0.
3. Data model, directory and risks updated. The two r0 Gherkin blockers (HAF:537 and CTJ:89) were resolved in Gherkin r2 (`hiring-alert-feeds.feature` line 544 asserts `204`; `check-this-job.feature` header r2 asserts the plain `400`) and are closed.

## TL;DR for downstream agents

- **Phase 2 (built): no API change.** "Check this job" posts `{ url }` with `x-csrf-token` to the existing `POST /v1/job-postings/links` and handles `201`, `200`, `422 job_link_empty`, `422 job_link_invalid` and a plain `400 bad_request` exactly as `AddJobLink` does. (P1-B-01, D13: an invitee's new pasted row is stored and returned as `waiting_to_be_checked`.)
- **Phase 1 (built, v1.19.0 at `412ee14`):** `buildHiringSearchGroups` in `packages/contracts/src/stack-search-links.ts` (groups of 4, clauses hiring, role, technology, hint; `'` → `%27`), `GET /v1/stack-posts/hiring-search-inputs` → `{ hintTerms }`, and hiring links in the daily summary. **CR-P1-03:** the builder strips `"` from every term and phrase and drops a term left blank (SEC-E7-04), and reads only own keys of the frozen phrase table. Valid input gives byte-identical output; `api-contract.r1.md` "Query construction" now states the rule.
- **Phase 3 (r1, last): hiring feeds and posts with a per-Candidate verification (D12, D14, D16).**
  - New table `hiring_feed_verification` (`candidate_id` primary key, `verified_on`, `verification_basis` 1 to 500, `updated_at`), forced RLS, no backfill, no delete route. Hiring code never reads `alert_feed_verification` and never calls `isOperator()`.
  - `GET /v1/stack-posts/hiring-feeds` → `{ verification: alertFeedVerificationSchema | null, feeds, limit: 10 }` for the session Candidate. `canRecordVerification` and `hiringFeedsVerificationSchema` are withdrawn.
  - New `PUT /v1/stack-posts/hiring-feeds/verification` (`HIRING_FEED_VERIFICATION_PATH`): CSRF, any Candidate, `alertFeedVerificationRequestSchema`, every field error at once via `verificationFieldErrors(body, todayWAT)`, upsert of the caller's own row (last save wins), `200` with the Hiring feeds response. Allowed in both pauses; basis never logged.
  - `POST /v1/stack-posts/hiring-feeds`: body → `409 alert_feeds_not_verified` (caller has no own row) → `url/limit_reached` → `url/duplicate` → `url/in_other_list` → fetch → locked re-check in the same order. The locked insert takes `pg_advisory_xact_lock(FEED_REGISTRATION_LOCK_CLASS, hashtext(candidate_id::text))` first; lock wait over 3 s → `503` with `Retry-After: 5`.
  - `POST /v1/stack-posts/alert-feeds` (EPIC-0005) gains `url/in_other_list` after `duplicate` and takes the same advisory lock before its `alert_feed_verification FOR UPDATE`. Its 409 and the Operator-only verification route are unchanged (D15).
  - `DELETE /v1/stack-posts/hiring-feeds/{id}` always `204`; `GET /v1/stack-posts/hiring-posts?page=` 50 per page with `totalCount` and `totalPages`.
  - Scheduled read: after the Operator-scope Stack posts read, `tenant.eachCandidate` runs `HiringPostsReader.runRead()` for each active Candidate in their own scope, each gated by their own row (`skipped_unverified` otherwise). Daily summary: the Hiring posts part and count follow the summary Candidate's own row only.
  - Migration `NNNN-hiring-posts`: `hiring_alert_feed`, `hiring_post`, `hiring_post_run`, `hiring_feed_verification`; expect `0021` (after `0020-role-relevance` on `main` `6ce2123`).
  - No new error code, no session change.
- **Versions:** Phase 2 none; Phase 1 v1.19.0; Phase 3 the next minor at merge (expect v1.20.0).
- **Coverage:** Phase 3 responsibility map **pending Gherkin r4**. Phases 1 and 2 are built and verified.
- **Cost:** `reporting_only`. Estimate unavailable. Actual cost unavailable.

## Technology choices

Unchanged from `main`. No new layer, dependency, queue, cron, env var or host.

| Layer | Choice | Rationale |
|---|---|---|
| Language / framework | TypeScript, NestJS (Fastify) | Existing api; ADR 0004 modular monolith |
| Database / query | Postgres, Kysely, forced RLS via `TenantDatabase` | Same tenancy as EPIC-0005 tables |
| Auth | Existing Google session + `x-csrf-token` global guard | No new role; Hiring code has no role check (D12, D14) |
| Background jobs | Existing pg-boss `stack-posts.read` | Hiring read runs after the Stack posts read, once per active Candidate (`TenantDatabase.eachCandidate`) |
| Outbound | Existing `alert-feed-http.ts` (ADR 0012) | Phase 3 files sit in `src/stack-posts/` under the lint guard |
| Testing | Existing api runner and Testcontainers int specs; Vitest in contracts | Preserve established tools (bounded epic) |

## Data model (Phase 3 only)

Four new per-Candidate tables: `hiring_alert_feed`, `hiring_post` and `hiring_post_run` mirror the EPIC-0005 tables as amended by 0016 and 0017; (r1) `hiring_feed_verification` mirrors `alert_feed_verification` with `candidate_id` as the primary key in place of `singleton`. Columns, keys, indexes and RLS are in `api-contract.r1.md` → "Migration". Phases 1 and 2 add no storage. The tables are new and start empty (no backfill, D16), so adding a column later is cheap. The expensive choices are the separate-table decision (architecture "Hard-to-reverse decisions" 1) and the per-Candidate verification separate from the shared EPIC-0005 record (decision 3).

## Backend directory additions (planned, Phase 3)

```
packages/contracts/src/stack-posts.ts               P3 paths, limit, schemas, in_other_list
apps/api/src/stack-posts/
  stack-posts.repository.ts                         P3 FEED_REGISTRATION_LOCK_CLASS, advisory lock, feedUrlExistsInOtherList()
  stack-posts.service.ts                            P3 in_other_list pre-check
  stack-posts-summary.ts                            P3 hiringVerified gate, hiring posts + failing feeds
  hiring-posts.controller.ts                        GET/POST hiring-feeds, PUT hiring-feeds/verification, DELETE hiring-feeds/:id, GET hiring-posts
  hiring-posts.service.ts | .repository.ts | hiring-posts-reader.ts
apps/api/src/worker/stack-posts-jobs.ts             P3 per-Candidate hiring read after the Operator-scope read
apps/api/src/notification/email-content.ts          P3 Hiring posts part
apps/api/src/db/migrations/NNNN-hiring-posts.ts     P3 (expect 0021)
```

## Known risks and trade-offs

- `job_preferences` keys are provisional until EPIC-0002 B1. The read is isolated in one function and pinned by `hiring-hints.spec.ts`.
- Migration and version numbers are assigned at merge (D19). Expect `0021` and v1.20.0; an EPIC-0002 A2 merge first moves both.
- (r1) The Hiring read loops over every active Candidate sequentially; at the worst case about 85 Candidates fit a 6-hour gap. Bounded concurrency is EPIC-0002 slice C.
- (r1) Two verification models coexist: shared Operator-written for Stack posts (D15) and per-Candidate for Hiring. A follow-up epic may unify them.
- Google 429 rate limiting becomes the bottleneck at about 50 Candidates × 20 feeds × 4 runs a day.
- The summary window lock is installation-wide. Accepted by EPIC-0005.

## Blockers and repair handoff

- **BLOCKER[gherkin]:** Phase 3 scenarios in `hiring-alert-feeds.feature`, `hiring-posts.feature`, `daily-summary-hiring.feature` and `outbound-and-separation.feature` still assume the shared Operator record and `canRecordVerification`. Gherkin r4 is needed; the Phase 3 responsibility map is regenerated from it in `backend-spec.r2.md`. Not blocking Phases 1 and 2.
- **BLOCKER[copywriter]:** copy-deck r2 for the new and changed `C-HP-VERIFY-*` and `C-HP-POSTS-EMPTY-UNVERIFIED-*` slots (`design-spec.r2.md` "r2 copy slot changes"). The API codes are final.
- Closed from r0: HAF:537 (now `204`, HAF:544) and CTJ:89 (now plain `400`), fixed in Gherkin r2.

## Gherkin scenario coverage (r0, reference only)

Phase 1 and 2 rows: superseded by the built tests and `test-plan-phase1.r1.md` (line numbers moved in Gherkin r2 and r3). Phase 3 rows: **pending Gherkin r4**; the HAF verification rows below (HAF:252 to HAF:338) describe the withdrawn shared-record model and are not binding.


`Owner`: BE (backend handler and its tests), FE (UI only), Both (BE contract or handler plus FE rendering). Scenario IDs are `FILE:line` in the r1 Gherkin files hashed in `api-contract.md`. HV `hiring-view`, HSL `hiring-search-links`, CTJ `check-this-job`, HAF `hiring-alert-feeds`, HP `hiring-posts`, DSH `daily-summary-hiring`, OUT `outbound-and-separation`. The table was generated by a rule script over the feature files (run-local at `$TMPDIR/kilo/map.mjs`, rules by file and scenario name). Test columns are `pending` until the implementation task.

| File | BE | FE | Both | Total |
|---|---|---|---|---|
| HV | 3 | 26 | 5 | 34 |
| HSL | 12 | 21 | 33 | 66 |
| CTJ | 7 | 14 | 8 | 29 |
| HAF | 37 | 4 | 17 | 58 |
| HP | 29 | 10 | 6 | 45 |
| DSH | 30 | 0 | 0 | 30 |
| OUT | 15 | 0 | 3 | 18 |
| **Total** | **133** | **75** | **72** | **280** |

| Acceptance ID | Scenario tag | Scenario name | Owner | Endpoint or frontend responsibility | Test path and case | Observed result |
|---|---|---|---|---|---|---|
| CTJ:25 | @phase2 @ac-5.1 | The "Check this job" section has one URL field, one submit button and its help text | FE | `CheckThisJobForm` / row panel | pending | pending |
| CTJ:31 | @phase2 @ac-5.2 | Submitting a Greenhouse link uses the existing pasted-link flow and stores origin pasted_link | Both | existing `POST /v1/job-postings/links` (no change) | pending | pending |
| CTJ:40 | @phase2 @ac-5.2 | The request carries no new field | FE | `CheckThisJobForm` / row panel | pending | pending |
| CTJ:46 | @phase2 @ac-5.3 | A new posting is shown with its current status and a link to its detail page | FE | `CheckThisJobForm` / row panel | pending | pending |
| CTJ:55 | @phase2 @ac-5.3 | A link already stored is shown as an already-stored posting | FE | `CheckThisJobForm` / row panel | pending | pending |
| CTJ:65 | @phase2 @ac-5.3 | Double-submitting the same link stores one posting | Both | existing `POST /v1/job-postings/links` (no change): `storeOnce` on conflict do nothing; FE disables while pending | pending | pending |
| CTJ:74 | @phase2 @ac-5.3 | Empty and invalid links show the existing field errors and keep the input | FE | `CheckThisJobForm` / row panel | pending | pending |
| CTJ:89 | @phase2 @ac-5.2 @ac-5.3 | The existing 2,048-character limit applies unchanged | Both | existing `POST /v1/job-postings/links` (no change): `pasteJobLinkRequestSchema` max 2048 → 400 `bad_request` | pending | pending |
| CTJ:99 | @phase2 @ac-5.3 | Spaces around a pasted link are trimmed as the existing form trims them | BE | existing `POST /v1/job-postings/links` (no change): `checkPastedLink` trims | pending | pending |
| CTJ:106 | @phase2 @ac-5.4 | A host that is not Greenhouse, Lever or Ashby is stored with no fetch and skipped as unsupported | Both | existing `POST /v1/job-postings/links` (no change): stored, no fetch, `unsupported_application_system` | pending | pending |
| CTJ:116 | @phase2 @ac-5.5 | A linkedin.com URL shows a warning before anything is sent | FE | `CheckThisJobForm` / row panel | pending | pending |
| CTJ:130 | @phase2 @ac-5.5 @ac-5.4 | The Candidate can send a linkedin.com URL anyway and gets today's server result | Both | client warning (FE); existing `POST /v1/job-postings/links` (no change) unchanged | pending | pending |
| CTJ:138 | @phase2 @ac-5.5 | The Candidate can go back and replace the link instead of sending | FE | `CheckThisJobForm` / row panel | pending | pending |
| CTJ:145 | @phase2 @ac-5.5 | Hosts that only look like LinkedIn get no warning | FE | `CheckThisJobForm` / row panel | pending | pending |
| CTJ:158 | @phase2 @ac-5.5 | The warning is client-side only and the API treats a linkedin.com URL as today | Both | client warning (FE); existing `POST /v1/job-postings/links` (no change) unchanged | pending | pending |
| CTJ:164 | @phase2 @ac-5.7 @ac-10.3 | A pasted linkedin.com URL causes no request to any linkedin.com host | BE | api int test with `OutboundRecorder` | pending | pending |
| CTJ:173 | @phase2 @ac-5.6 | The same URL pasted through both forms gives the same stored result | Both | same body/headers (FE test); existing `POST /v1/job-postings/links` (no change) stored rows equal (BE int test) | pending | pending |
| CTJ:180 | @phase2 @ac-5.6 | Pasting from the Hiring view follows the existing rule for each guard | BE | existing `POST /v1/job-postings/links` (no change): existing pipeline, evaluator, ledger | pending | pending |
| CTJ:196 | @phase2 @ac-5.6 | A per-Candidate paste guard on main applies to the Hiring view too | BE | existing `POST /v1/job-postings/links` (no change): existing pipeline, evaluator, ledger | pending | pending |
| CTJ:202 | @phase2 @ac-5.6 @ac-10.2 | A paste from the Hiring view spends only what the existing evaluation spends | BE | existing `POST /v1/job-postings/links` (no change): existing pipeline, evaluator, ledger | pending | pending |
| CTJ:211 | @phase2 @ac-5.2 @ac-1.3 | A paste from the Hiring view is stored for the session Candidate only | BE | existing `POST /v1/job-postings/links` (no change): `candidate_posting` per Candidate, `findByUrl` scoped | pending | pending |
| CTJ:218 | @phase2 @ac-5.3 | Another Candidate's stored URL is not reported as already stored | BE | existing `POST /v1/job-postings/links` (no change): `candidate_posting` per Candidate, `findByUrl` scoped | pending | pending |
| CTJ:228 | @phase3 @ac-8.1 | A Hiring post row's "Check this job" control opens an empty URL field for that row | FE | `CheckThisJobForm` / row panel | pending | pending |
| CTJ:238 | @phase3 @ac-8.1 @ac-10.3 | Opening the row field never fetches the LinkedIn post | FE | `CheckThisJobForm` / row panel | pending | pending |
| CTJ:246 | @phase3 @ac-8.2 | Submitting from a row follows the same pasted-link flow | FE | `CheckThisJobForm` / row panel | pending | pending |
| CTJ:254 | @phase3 @ac-8.2 @ac-5.5 | A row field shows the LinkedIn warning for a linkedin.com URL | FE | `CheckThisJobForm` / row panel | pending | pending |
| CTJ:261 | @phase3 @ac-8.2 @ac-5.3 | A row field shows the existing empty-link error | FE | `CheckThisJobForm` / row panel | pending | pending |
| CTJ:267 | @phase3 @ac-8.2 | Submitting from a row changes nothing about the Hiring post and stores no link between them | Both | existing `POST /v1/job-postings/links` (no change); no hiring table written | pending | pending |
| CTJ:275 | @phase3 @ac-8.1 | Opening one row's field leaves the other rows' fields closed | FE | `CheckThisJobForm` / row panel | pending | pending |
| DSH:20 | @phase1 @ac-4.1 | The Stack posts section gains a "Hiring search links" part after its search links | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:28 | @phase1 @ac-4.1 | The part shows the first target family in display order and names it | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:36 | @phase1 @ac-4.1 | Each group shows its LinkedIn link and its Google link, and no query string | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:47 | @phase1 @ac-4.1 | A link to the Hiring view follows for other families | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:55 | @phase1 @ac-4.1 @ac-2.3 | At 40 terms the part carries one LinkedIn and one Google link per hiring group | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:63 | @phase1 @ac-4.1 @ac-3.3 | With empty technology lists the part shows the single no-technology group | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:71 | @phase1 @ac-4.1 @ac-1.3 | Every hiring link in the email opens in a new tab without opener or referrer | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:78 | @phase1 @ac-4.1 @ac-3.8 | The next summary after a settings save uses the new values | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:87 | @phase1 @ac-4.1 | No new email kind and no new schedule are added | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:93 | @phase1 @ac-4.1 @ac-10.2 | Rendering the hiring parts makes no AI call and adds no spend | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:102 | @phase1 @ac-4.2 @ac-3.7 | With no target family that has phrases the part shows the explanation instead of links | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:111 | @phase1 @ac-4.2 | Each Candidate's summary uses only her own settings | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:121 | @phase1 @ac-4.2 | A Candidate who does not receive the summary gets no hiring parts | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:128 | @phase1 @ac-4.2 | With the daily summary disabled no hiring parts are sent | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:137 | @phase3 @ac-9.1 | With the verification recorded the section gains a "Hiring posts" part after the hiring links part | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:145 | @phase3 @ac-9.1 | A new Hiring post shows title link, date, matched technologies and the not-checked label, with no snippet | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:154 | @phase3 @ac-9.1 | Up to 10 new Hiring posts are listed, newest first, with a remaining-count line beyond 10 | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:169 | @phase3 @ac-9.1 | With no new Hiring posts the part says so | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:176 | @phase3 @ac-9.1 | "New" uses the EPIC-0005 boundary | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:184 | @phase3 @ac-9.1 | A Hiring post listed in a sent summary is not listed again in the next one | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:191 | @phase3 @ac-9.1 | Every Hiring Alert feed whose last read failed is listed with label and reason | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:200 | @phase3 @ac-9.1 | Failing Stack posts feeds and failing Hiring Alert feeds are listed in their own parts | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:208 | @phase3 @ac-9.1 | Hiring post titles in email are escaped and capped as untrusted text | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:216 | @phase3 @ac-9.1 | Without the verification the "Hiring posts" part is left out | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:225 | @phase3 @ac-9.1 @ac-6.5 | Each Candidate's summary lists only her own Hiring posts and failing feeds | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:235 | @phase3 @ac-9.1 | A Hiring post stored while the summary is rendering appears in exactly one summary | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:243 | @phase3 @ac-9.2 | The plain-text summary line adds the count of new Hiring posts separately | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:251 | @phase3 @ac-9.2 | The plain-text Hiring posts count is shown for zero and uses the singular and plural forms | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:264 | @phase3 @ac-9.2 | Without the verification the plain-text line shows no Hiring posts count | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| DSH:273 | @phase1 @phase3 @ac-10.4 | The rest of the summary is unchanged apart from the hiring parts | BE | `StackPostsSummaryReader` + `email-content.ts` | pending | pending |
| HAF:31 | @phase3 @ac-6.1 @ac-6.4 | A Candidate registers a Hiring Alert feed with a label | Both | `POST /v1/stack-posts/hiring-feeds` 201; FE toast and row | pending | pending |
| HAF:41 | @phase3 @ac-6.1 | A Hiring Alert feed is listed only in the Hiring view | Both | `GET /v1/stack-posts/hiring-feeds` vs `GET alert-feeds` read separate tables | pending | pending |
| HAF:49 | @phase3 @ac-6.1 | A Stack posts Alert feed is not listed under Hiring Alert feeds | Both | `GET /v1/stack-posts/hiring-feeds` vs `GET alert-feeds` read separate tables | pending | pending |
| HAF:56 | @phase3 @ac-6.4 | A Hiring Alert feed with no label is shown as a feed with the last 6 digits of its URL | Both | `POST /v1/stack-posts/hiring-feeds` 201; FE toast and row | pending | pending |
| HAF:64 | @phase3 @ac-6.4 | Items from the registration fetch are stored as Hiring posts without a second request | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:76 | @phase3 @ac-6.1 | A URL registered as a Stack posts Alert feed is refused as a Hiring Alert feed with a message naming that list | Both | `POST /v1/stack-posts/hiring-feeds` (or `POST …/alert-feeds`) refusal: 409 or `fieldErrors` problem (BE); problem → copy, input kept (FE) | pending | pending |
| HAF:86 | @phase3 @ac-6.1 | A URL registered as a Hiring Alert feed is refused as a Stack posts Alert feed with a message naming that list | Both | `POST /v1/stack-posts/hiring-feeds` (or `POST …/alert-feeds`) refusal: 409 or `fieldErrors` problem (BE); problem → copy, input kept (FE) | pending | pending |
| HAF:96 | @phase3 @ac-6.1 | The Stack posts form shows the in_other_list error where it shows the duplicate error and keeps the input | FE | Stack posts form maps `in_other_list` → C-SP-FEED-ERR-OTHER-LIST | pending | pending |
| HAF:107 | @phase3 @ac-6.1 @ac-6.4 | The Stack posts cross-list check compares the trimmed URL | Both | `POST /v1/stack-posts/alert-feeds` `in_other_list`; FE copy | pending | pending |
| HAF:115 | @phase3 @ac-6.1 @ac-10.4 | A Stack posts Alert feed registration that is in no other list behaves exactly as in EPIC-0005 | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:124 | @phase3 @ac-6.1 @ac-6.4 | The cross-list check compares the trimmed URL | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:131 | @phase3 @ac-6.1 | After removing a Stack posts Alert feed its URL can be registered as a Hiring Alert feed | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:139 | @phase3 @ac-6.1 @ac-6.5 | Another Candidate's Stack posts Alert feed URL does not block registration and is not revealed | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:149 | @phase3 @ac-6.1 | Registering one URL in both lists at the same moment stores it in at most one list | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:161 | @phase3 @ac-6.1 @ac-6.2 @ac-6.3 | When several refusals apply to a Hiring Alert feed registration, the first in check order wins | Both | `POST /v1/stack-posts/hiring-feeds` (or `POST …/alert-feeds`) refusal: 409 or `fieldErrors` problem (BE); problem → copy, input kept (FE) | pending | pending |
| HAF:178 | @phase3 @ac-6.1 @ac-6.2 @ac-6.3 | When several refusals apply to a Stack posts Alert feed registration, the first in check order wins | Both | `POST /v1/stack-posts/hiring-feeds` (or `POST …/alert-feeds`) refusal: 409 or `fieldErrors` problem (BE); problem → copy, input kept (FE) | pending | pending |
| HAF:196 | @phase3 @ac-6.2 | The 10th Hiring Alert feed is accepted | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:203 | @phase3 @ac-6.2 | An 11th Hiring Alert feed is refused with a message naming the limit of 10 | Both | `POST /v1/stack-posts/hiring-feeds` (or `POST …/alert-feeds`) refusal: 409 or `fieldErrors` problem (BE); problem → copy, input kept (FE) | pending | pending |
| HAF:212 | @phase3 @ac-6.2 | 10 Stack posts Alert feeds do not block Hiring Alert feeds | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:220 | @phase3 @ac-6.2 | 10 Hiring Alert feeds do not block Stack posts Alert feeds | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:227 | @phase3 @ac-6.2 @ac-6.4 | After removing one of 10 Hiring Alert feeds a new one can be registered | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:234 | @phase3 @ac-6.2 @ac-6.5 | The cap counts only the session Candidate's Hiring Alert feeds | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:242 | @phase3 @ac-6.2 | Two registrations competing for the 10th slot leave at most 10 Hiring Alert feeds | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:252 | @phase3 @ac-6.3 | Without the verification an invited Candidate reads that the person who runs her Eve has not confirmed permitted use | FE | verification-missing copy from `GET /v1/stack-posts/hiring-feeds` `verification` + `canRecordVerification` | pending | pending |
| HAF:262 | @phase3 @ac-6.3 | Without the verification the Operator reads her own wording and a link to record it | FE | verification-missing copy from `GET /v1/stack-posts/hiring-feeds` `verification` + `canRecordVerification` | pending | pending |
| HAF:273 | @phase3 @ac-6.3 | The verification-missing text follows canRecordVerification, never the Candidate's email | FE | verification-missing copy from `GET /v1/stack-posts/hiring-feeds` `verification` + `canRecordVerification` | pending | pending |
| HAF:287 | @phase3 @ac-6.3 | With the verification recorded the section shows its date, shared with Stack posts, and no record action | Both | `GET /v1/stack-posts/hiring-feeds` `verification.verifiedOn`; FE formats in WAT | pending | pending |
| HAF:297 | @phase3 @ac-6.3 | canRecordVerification is true for the Operator and false for an invited Candidate, with or without a record | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:305 | @phase3 @ac-6.3 | Registering a Hiring Alert feed without the verification is refused and nothing is fetched | Both | `POST /v1/stack-posts/hiring-feeds` (or `POST …/alert-feeds`) refusal: 409 or `fieldErrors` problem (BE); problem → copy, input kept (FE) | pending | pending |
| HAF:314 | @phase3 @ac-6.3 | Eve reads no Hiring Alert feed when no verification is recorded | BE | `HiringPostsReader` in `stack-posts.read` job | pending | pending |
| HAF:322 | @phase3 @ac-6.3 | The one shared verification record enables both Alert feeds and Hiring Alert feeds | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:330 | @phase3 @ac-6.3 | A non-Operator Candidate cannot record the verification from the Hiring view | Both | `canRecordVerification: false`; `PUT …/verification` stays 404 for non-Operators | pending | pending |
| HAF:338 | @phase3 @ac-6.3 | The Hiring view adds no second verification record | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:346 | @phase3 @ac-6.4 | A URL that does not match the Alert feed pattern exactly is refused before any request | Both | `POST /v1/stack-posts/hiring-feeds` (or `POST …/alert-feeds`) refusal: 409 or `fieldErrors` problem (BE); problem → copy, input kept (FE) | pending | pending |
| HAF:365 | @phase3 @ac-6.4 | The label follows the EPIC-0005 rules | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:381 | @phase3 @ac-6.4 | A URL already registered as a Hiring Alert feed is refused as a duplicate | Both | `POST /v1/stack-posts/hiring-feeds` (or `POST …/alert-feeds`) refusal: 409 or `fieldErrors` problem (BE); problem → copy, input kept (FE) | pending | pending |
| HAF:389 | @phase3 @ac-6.4 | Double-submitting a Hiring Alert feed registration stores one feed | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:397 | @phase3 @ac-6.4 | A failing registration fetch stores nothing and gives the EPIC-0005 reason | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:415 | @phase3 @ac-6.4 | Hiring Alert feeds are read at 02:00, 08:00, 14:00 and 20:00 WAT, one GET per feed per run | BE | `HiringPostsReader` in `stack-posts.read` job | pending | pending |
| HAF:422 | @phase3 @ac-6.4 | Stack posts Alert feeds and Hiring Alert feeds are read on the same schedule without double reads | BE | `HiringPostsReader` in `stack-posts.read` job | pending | pending |
| HAF:430 | @phase3 @ac-6.4 | A failed read marks the Hiring Alert feed failing with reason and time, and the others continue | BE | `HiringPostsReader` in `stack-posts.read` job | pending | pending |
| HAF:440 | @phase3 @ac-6.4 | A failed Hiring Alert feed read is retried with the board readers' bounded backoff | BE | `HiringPostsReader` in `stack-posts.read` job | pending | pending |
| HAF:449 | @phase3 @ac-6.4 | Removing a Hiring Alert feed stops reading it and keeps its Hiring posts | Both | `DELETE /v1/stack-posts/hiring-feeds/{id}` 204; reader skips; posts keep `source: null` | pending | pending |
| HAF:458 | @phase3 @ac-6.4 | Removing a Hiring Alert feed that was already removed changes nothing | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:466 | @phase3 @ac-6.4 @ac-10.3 | A redirect during a scheduled read of a Hiring Alert feed is not followed | BE | `HiringPostsReader` in `stack-posts.read` job | pending | pending |
| HAF:475 | @phase3 @ac-6.4 @ac-10.3 | The outbound allowlist refuses any stored Hiring Alert feed URL outside the Google Alerts feed path | BE | `HiringPostsReader` in `stack-posts.read` job | pending | pending |
| HAF:483 | @phase3 @ac-6.4 | A scheduled run during the global pause reads no Hiring Alert feed | BE | `HiringPostsReader` in `stack-posts.read` job | pending | pending |
| HAF:492 | @phase3 @ac-6.4 | Hiring Alert feed registration follows the EPIC-0005 global pause rule | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:501 | @phase3 @ac-6.4 @ac-10.2 | A cost-ceiling pause does not stop Hiring Alert feed reads | BE | `HiringPostsReader` in `stack-posts.read` job | pending | pending |
| HAF:510 | @phase3 @ac-6.4 | After registration no response, page or log shows the full Hiring Alert feed URL again | BE | only the 201 carries `feed.url`; mask everywhere else | pending | pending |
| HAF:518 | @phase3 @ac-6.4 | The full Hiring Alert feed URL appears only in the response that registers it | BE | only the 201 carries `feed.url`; mask everywhere else | pending | pending |
| HAF:529 | @phase3 @ac-6.5 | A Candidate never sees another Candidate's Hiring Alert feeds | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:537 | @phase3 @ac-6.5 | A Candidate cannot remove another Candidate's Hiring Alert feed by its id | BE | `DELETE …/hiring-feeds/{id}` → 204, row kept (R5-2; see contract note) | pending | pending |
| HAF:546 | @phase3 @ac-6.5 | Hiring Alert feed rows are protected by forced row-level security | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:554 | @phase3 @ac-6.5 | One Candidate's failing Hiring Alert feed is never shown to another | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HAF:561 | @phase3 @ac-6.5 | The same feed URL registered by two Candidates is stored and read for each separately | BE | `HiringPostsReader` in `stack-posts.read` job | pending | pending |
| HAF:569 | @phase3 @ac-6.5 | Hiring Alert feed data without a session is refused | Both | `POST /v1/stack-posts/hiring-feeds` (or `POST …/alert-feeds`) refusal: 409 or `fieldErrors` problem (BE); problem → copy, input kept (FE) | pending | pending |
| HAF:577 | @phase3 @ac-10.2 | Registration and scheduled reads make no AI call and record no spend | BE | `POST /v1/stack-posts/hiring-feeds` / `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HP:29 | @phase3 @ac-7.1 @ac-10.3 | The target of a Google redirect link is read from its url parameter without requesting it | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:37 | @phase3 @ac-7.1 | Only https LinkedIn posts and articles are kept | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:55 | @phase3 @ac-7.1 | The canonical URL is www.linkedin.com plus the path, without trailing slash, query or fragment | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:62 | @phase3 @ac-7.1 | Title and snippet are stored as plain text with the EPIC-0005 caps | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:71 | @phase3 @ac-7.1 | Untrusted title and snippet text is rendered as text, never as HTML | FE | text rendering only | pending | pending |
| HP:78 | @phase3 @ac-7.1 | Instructions inside a snippet are never acted on | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:84 | @phase3 @ac-7.1 | The published date falls back to updated, then to first-seen | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:95 | @phase3 @ac-7.1 | The same post seen again in a later read stores nothing new | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:103 | @phase3 @ac-7.1 | The same post in two of the Candidate's Hiring Alert feeds keeps the first source feed | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:111 | @phase3 @ac-7.1 | The same LinkedIn URL may exist as a Stack post and as a Hiring post | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:119 | @phase3 @ac-7.1 | Two entries in one response that share a canonical URL store one Hiring post | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:126 | @phase3 @ac-7.1 @ac-6.5 | De-duplication is per Candidate | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:136 | @phase3 @ac-7.2 | Matched technologies are computed as for Stack posts and fixed at first store | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:143 | @phase3 @ac-7.2 @ac-3.8 | Later Job criteria edits do not re-match stored Hiring posts | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:150 | @phase3 @ac-7.2 | Matched technologies never order, score or filter the list | BE | `GET /v1/stack-posts/hiring-posts` | pending | pending |
| HP:158 | @phase3 @ac-7.2 | A Hiring post with no matched technology is kept and says so | Both | `matchedTechnologies: []` (BE); C-SP-NO-TECH (FE) | pending | pending |
| HP:166 | @phase3 @ac-7.3 | After each read run Hiring posts first seen more than 90 days ago are deleted | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:173 | @phase3 @ac-7.3 | After age deletion only the newest 2,000 Hiring posts are kept | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:180 | @phase3 @ac-7.3 | Age deletion runs before the count cap | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:187 | @phase3 @ac-7.3 | Hiring post retention never deletes Stack posts | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:194 | @phase3 @ac-7.3 | Stack post retention never deletes Hiring posts | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:201 | @phase3 @ac-7.3 @ac-6.5 | Retention counts each Candidate's Hiring posts separately | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:208 | @phase3 @ac-7.3 | Retention also runs after a run in which every Hiring Alert feed failed | BE | `HiringPostsReader` in `stack-posts.read` job + registration (shared builder/parser, `hiring-posts.repository.ts`) | pending | pending |
| HP:217 | @phase3 @ac-7.4 | Hiring posts are listed newest first by published date | BE | `GET /v1/stack-posts/hiring-posts` | pending | pending |
| HP:223 | @phase3 @ac-7.4 | Ties on published date are broken by first-seen time, newest first | BE | `GET /v1/stack-posts/hiring-posts` | pending | pending |
| HP:230 | @phase3 @ac-7.4 | A row shows title link, WAT date, matched technologies, snippet, source label and the not-checked label | FE | hiring post list from `GET /v1/stack-posts/hiring-posts` + `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HP:241 | @phase3 @ac-7.4 | The not-checked label does not reuse EPIC-0006's posting status wording | FE | hiring post list from `GET /v1/stack-posts/hiring-posts` + `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HP:249 | @phase3 @ac-7.4 | The title link opens the canonical URL in a new tab without opener or referrer | FE | hiring post list from `GET /v1/stack-posts/hiring-posts` + `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HP:255 | @phase3 @ac-7.4 | A long snippet is clamped to 2 lines at each width | FE | hiring post list from `GET /v1/stack-posts/hiring-posts` + `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HP:267 | @phase3 @ac-7.4 | A row from a removed Hiring Alert feed shows the removed-feed source label | Both | `GET /v1/stack-posts/hiring-posts` `source: null`; FE C-SP-SOURCE-REMOVED | pending | pending |
| HP:273 | @phase3 @ac-7.4 | The list shows 50 Hiring posts per page with next and previous controls | Both | `GET /v1/stack-posts/hiring-posts` paging; FE controls | pending | pending |
| HP:285 | @phase3 @ac-7.4 | Exactly 50 Hiring posts fit on one page with no next control | Both | `GET /v1/stack-posts/hiring-posts` paging; FE controls | pending | pending |
| HP:292 | @phase3 @ac-7.4 | totalPages is the total count divided by 50, rounded up | BE | `GET /v1/stack-posts/hiring-posts` | pending | pending |
| HP:305 | @phase3 @ac-7.4 @ac-6.5 | totalCount counts only the session Candidate's Hiring posts | BE | `GET /v1/stack-posts/hiring-posts` | pending | pending |
| HP:311 | @phase3 @ac-7.4 | An invalid or out-of-range page request is handled safely | BE | `GET /v1/stack-posts/hiring-posts` | pending | pending |
| HP:324 | @phase3 @ac-7.4 | New Hiring posts stored while the Candidate is on page 2 appear only after reload | Both | `GET /v1/stack-posts/hiring-posts` paging; FE controls | pending | pending |
| HP:330 | @phase3 @ac-7.4 @ac-6.5 | A Candidate's list shows only her own Hiring posts | BE | `GET /v1/stack-posts/hiring-posts` | pending | pending |
| HP:337 | @phase3 @ac-6.5 | Hiring post rows are protected by forced row-level security | BE | `GET /v1/stack-posts/hiring-posts` | pending | pending |
| HP:344 | @phase3 @ac-7.4 | Hiring posts never appear in the Stack posts list, and Stack posts never appear in the Hiring posts list | BE | `GET /v1/stack-posts/hiring-posts` | pending | pending |
| HP:353 | @phase3 @ac-7.5 @ac-6.3 | No verification yet | FE | hiring post list from `GET /v1/stack-posts/hiring-posts` + `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HP:361 | @phase3 @ac-7.5 | Verified but no Hiring Alert feeds points to the query strings | FE | hiring post list from `GET /v1/stack-posts/hiring-posts` + `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HP:369 | @phase3 @ac-7.5 | Feeds registered but no Hiring posts yet | FE | hiring post list from `GET /v1/stack-posts/hiring-posts` + `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HP:376 | @phase3 @ac-7.5 | Hiring posts from removed feeds are still listed when no feed is registered | Both | `GET /v1/stack-posts/hiring-posts` `source: null`; FE C-SP-SOURCE-REMOVED | pending | pending |
| HP:383 | @phase3 @ac-7.5 | Exactly one empty state is shown at a time | FE | hiring post list from `GET /v1/stack-posts/hiring-posts` + `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HP:390 | @phase3 @ac-7.5 @ac-3.7 | The verified-no-feeds empty state still points to the links section when that section is empty | FE | hiring post list from `GET /v1/stack-posts/hiring-posts` + `GET /v1/stack-posts/hiring-feeds` | pending | pending |
| HSL:29 | @phase1 @ac-3.2 @ac-3.4 | The LinkedIn content-search link for the PRD example | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:41 | @phase1 @ac-3.2 @ac-3.5 | The Google search link for the PRD example | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:51 | @phase1 @ac-3.5 | A hiring group has one Google link and no articles link | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:59 | @phase1 @ac-3.6 | Each hiring group has one copyable Google Alerts query string equal to the Google q value | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:70 | @phase1 @ac-3.6 @ac-1.3 | Copying a hiring query string puts exactly that string on the clipboard | FE | Hiring links section, copy button | pending | pending |
| HSL:78 | @phase1 @ac-3.6 | The section links to Google Alerts with the instruction to create an RSS alert | FE | Hiring links section, copy button | pending | pending |
| HSL:87 | @phase1 @phase3 @ac-3.6 | Once Phase 3 ships the instruction names Hiring Alert feeds | FE | Hiring links section, copy button | pending | pending |
| HSL:96 | @phase1 @ac-3.6 | Before Phase 3 ships the instruction does not point to a Hiring Alert feeds section | FE | Hiring links section, copy button | pending | pending |
| HSL:107 | @phase1 @ac-2.1 @ac-3.2 | Each Role family uses its fixed phrases as the role clause | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:130 | @phase1 @ac-2.1 | The phrase table is shared and identical for every Candidate | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:136 | @phase1 @ac-2.1 | No phrase carries a seniority word | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:141 | @phase1 @ac-2.1 | No phrase contains a double quote | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:146 | @phase1 @ac-2.1 | The phrase table cannot be edited in the product | Both | `ROLE_FAMILY_HIRING_PHRASES` constant; no route or setting | pending | pending |
| HSL:152 | @phase1 @ac-2.1 | Role phrases are not read from the Career Profile | Both | `ROLE_FAMILY_HIRING_PHRASES` constant; no route or setting | pending | pending |
| HSL:162 | @phase1 @ac-2.2 | The family choice lists target families that have phrases, in EPIC-0006 display order | FE | family select bound to `?family=`; `hiringFamilies`, `resolveHiringFamily` (contracts) | pending | pending |
| HSL:170 | @phase1 @ac-2.2 | With no family value the view uses the first family in display order | FE | family select bound to `?family=`; `hiringFamilies`, `resolveHiringFamily` (contracts) | pending | pending |
| HSL:178 | @phase1 @ac-2.2 | Choosing a family puts it in the page URL and rebuilds the groups for it | FE | family select bound to `?family=`; `hiringFamilies`, `resolveHiringFamily` (contracts) | pending | pending |
| HSL:187 | @phase1 @ac-2.2 | Opening the page URL with a valid family value shows that family | FE | family select bound to `?family=`; `hiringFamilies`, `resolveHiringFamily` (contracts) | pending | pending |
| HSL:195 | @phase1 @ac-2.2 | Switching family makes no request beyond the page's normal data load | FE | family select bound to `?family=`; `hiringFamilies`, `resolveHiringFamily` (contracts) | pending | pending |
| HSL:203 | @phase1 @ac-2.2 | The family choice is not saved | FE | family select bound to `?family=`; `hiringFamilies`, `resolveHiringFamily` (contracts) | pending | pending |
| HSL:211 | @phase1 @ac-2.2 | A family value that is not a current target family with phrases falls back to the first family | FE | family select bound to `?family=`; `hiringFamilies`, `resolveHiringFamily` (contracts) | pending | pending |
| HSL:229 | @phase1 @ac-2.2 | A single target family with phrases is shown as the only choice | FE | family select bound to `?family=`; `hiringFamilies`, `resolveHiringFamily` (contracts) | pending | pending |
| HSL:236 | @phase1 @ac-2.2 | All 12 families with phrases are offered when all 13 are targeted | FE | family select bound to `?family=`; `hiringFamilies`, `resolveHiringFamily` (contracts) | pending | pending |
| HSL:243 | @phase1 @ac-2.2 @ac-3.8 | A family value bookmarked before the family was untargeted falls back on the next load | FE | family select bound to `?family=`; `hiringFamilies`, `resolveHiringFamily` (contracts) | pending | pending |
| HSL:254 | @phase1 @ac-2.3 | Technology terms are Frameworks then Technologies in saved order and entered form | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:262 | @phase1 @ac-2.3 | A hiring group is labelled by its technology terms | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:269 | @phase1 @ac-2.3 | Hiring groups hold 4 terms while the Stack posts groups keep 8 | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:277 | @phase1 @ac-2.3 | Technology terms are split in order into groups of up to 4 | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:297 | @phase1 @ac-2.3 | A hiring group can span the boundary between Frameworks and Technologies | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:306 | @phase1 @ac-2.3 | Every hiring group repeats the same hiring, role and hint clauses | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:315 | @phase1 @ac-2.3 | A term containing spaces stays one quoted term | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:324 | @phase1 @ac-2.4 | Every hiring query starts with the fixed hiring clause in order | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:331 | @phase1 @ac-2.4 | No hiring query contains an exclusion of hiring posts | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:348 | @phase1 @ac-2.5 | Hint terms follow the Candidate's Job Preferences | BE | `GET /v1/stack-posts/hiring-search-inputs` → `hiringHints()` + `hiringHintTerms` | pending | pending |
| HSL:367 | @phase1 @ac-2.5 | The Operator's current Job Preferences give all three hint terms | BE | `GET /v1/stack-posts/hiring-search-inputs` → `hiringHints()` + `hiringHintTerms` | pending | pending |
| HSL:375 | @phase1 @ac-2.5 | A Candidate with no Job Preferences yet gets no hint clause | BE | `GET /v1/stack-posts/hiring-search-inputs` → `hiringHints()` + `hiringHintTerms` | pending | pending |
| HSL:384 | @phase1 @ac-2.5 | Hint terms are never shown or stored as an Eligibility result | Both | `GET /v1/stack-posts/hiring-search-inputs` writes nothing; page labels nothing | pending | pending |
| HSL:392 | @phase1 @ac-2.6 | Pay floor, hours, excluded countries, excluded industries, employment types and seniority floor add no terms | BE | `hiringHints()` reads only the three booleans | pending | pending |
| HSL:404 | @phase1 @ac-3.2 | Clauses appear in the order hiring, role, technology, hint | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:412 | @phase1 @ac-3.2 | A single-phrase family gives a single-term role clause that is still quoted and parenthesised | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:420 | @phase1 @ac-3.3 @ac-3.2 | With both technology lists empty the view shows exactly one group with no technology clause | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:431 | @phase1 @ac-3.3 | With both technology lists empty a note links to Settings Job criteria | FE | C-HP-ANYTECH-NOTE | pending | pending |
| HSL:439 | @phase1 @ac-3.3 @ac-2.5 | No technologies and no Job Preferences give hiring and role clauses only | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:448 | @phase1 @ac-3.4 @ac-3.5 @ac-3.9 | Terms with reserved URL characters survive encoding in every hiring link | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:465 | @phase1 @ac-3.4 | The apostrophe in "we're hiring" is encoded in the LinkedIn and Google links | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:473 | @phase1 @ac-3.4 | Every LinkedIn parameter value is percent-encoded, including the quotes in sortBy and datePosted | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:481 | @phase1 @ac-3.6 | A Google Alerts query string shows terms unencoded | Both | `buildHiringSearchGroups` (contracts, BE-owned); page renders | pending | pending |
| HSL:491 | @phase1 @ac-3.1 | Stack posts links are byte-for-byte unchanged | BE | `buildStackSearchGroups` unchanged; existing spec + golden snapshot | pending | pending |
| HSL:500 | @phase1 @ac-3.1 @ac-4.1 | The Hiring view and the daily summary build equal hiring links for the same inputs | Both | one builder called by page and summary | pending | pending |
| HSL:510 | @phase1 @ac-3.8 | After a settings save the next page load uses the new values | Both | job-criteria + `GET /v1/stack-posts/hiring-search-inputs` read per load | pending | pending |
| HSL:524 | @phase1 @ac-3.8 | An already-open Hiring view keeps the values it loaded with until reloaded | FE | no refetch until reload | pending | pending |
| HSL:531 | @phase1 @phase3 @ac-3.8 | Changing settings never changes registered Hiring Alert feeds or stored Hiring posts | BE | settings saves do not touch hiring tables | pending | pending |
| HSL:541 | @phase1 @ac-3.8 | A page load during a settings save shows either the old or the new values, never a mix | BE | each GET reads in one transaction | pending | pending |
| HSL:549 | @phase1 @ac-3.7 | With only Other targeted the section explains why and links to Settings Role families | FE | `hiringFamilies(targets) = []` empty state | pending | pending |
| HSL:559 | @phase1 @ac-3.7 | The empty-state link opens Settings at Role families | FE | `hiringFamilies(targets) = []` empty state | pending | pending |
| HSL:566 | @phase1 @ac-3.7 @ac-2.2 | A family value in the URL does not override the empty state | FE | family select bound to `?family=`; `hiringFamilies`, `resolveHiringFamily` (contracts) | pending | pending |
| HSL:573 | @phase1 @ac-3.7 @ac-3.3 | No target family and no technologies shows only the no-family empty state | FE | `hiringFamilies(targets) = []` empty state | pending | pending |
| HSL:581 | @phase1 @phase2 @ac-3.7 | The no-family empty state does not hide "Check this job" | FE | `hiringFamilies(targets) = []` empty state | pending | pending |
| HSL:591 | @phase1 @ac-3.9 @ac-10.3 | Building hiring links makes no network request | BE | contracts lint + fetch-stub test; `GET /v1/stack-posts/hiring-search-inputs` read-only | pending | pending |
| HSL:597 | @phase1 @ac-3.9 @ac-10.2 | Building hiring links makes no AI call and records no spend | BE | contracts lint + fetch-stub test; `GET /v1/stack-posts/hiring-search-inputs` read-only | pending | pending |
| HSL:604 | @phase1 @ac-3.9 | Building hiring links writes nothing to the database | BE | contracts lint + fetch-stub test; `GET /v1/stack-posts/hiring-search-inputs` read-only | pending | pending |
| HSL:610 | @phase1 @ac-3.9 | Loading the Hiring view twice builds identical links and writes nothing | BE | contracts lint + fetch-stub test; `GET /v1/stack-posts/hiring-search-inputs` read-only | pending | pending |
| HSL:617 | @phase1 @ac-3.9 | Hiring links are shown without a recorded Alert feed verification | Both | `GET /v1/stack-posts/hiring-search-inputs` ignores verification and pauses; page renders | pending | pending |
| HSL:624 | @phase1 @ac-3.9 @ac-10.2 | Hiring links are shown during a cost-ceiling pause | Both | `GET /v1/stack-posts/hiring-search-inputs` ignores verification and pauses; page renders | pending | pending |
| HSL:631 | @phase1 @ac-3.9 | Hiring links are shown during a global pause | Both | `GET /v1/stack-posts/hiring-search-inputs` ignores verification and pauses; page renders | pending | pending |
| HSL:640 | @phase1 @ac-3.9 | The hiring link builder unit test covers the PRD's required inputs | BE | `stack-search-links.spec.ts` | pending | pending |
| HV:18 | @phase1 @phase2 @ac-1.1 | The Stack posts page offers two views, "Stack posts" and "Hiring" | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:25 | @phase1 @phase2 @ac-1.1 | Choosing "Hiring" puts the view in the page URL | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:32 | @phase1 @phase2 @ac-1.1 | Opening the page URL with the hiring view shows the Hiring view directly | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:39 | @phase1 @phase2 @ac-1.1 | The view choice is not saved | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:47 | @phase1 @phase2 @ac-1.1 | The browser back control returns from the Hiring view to the Stack posts view | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:53 | @phase1 @phase2 @ac-1.1 | The sidebar entry is unchanged | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:60 | @phase1 @phase2 @ac-1.1 | The "Stack posts" view is unchanged by EPIC-0007 | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:71 | @phase1 @phase2 @ac-1.1 | A missing, empty or unknown view value shows the "Stack posts" view | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:90 | @phase1 @phase2 @phase3 @ac-1.2 | With all three phases shipped the Hiring view shows four sections in order | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:97 | @phase1 @phase2 @phase3 @ac-1.2 | A phase that has not shipped shows nothing, not a placeholder | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:113 | @phase1 @phase2 @ac-1.3 | A visitor who is not signed in cannot open the Hiring view | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:120 | @phase1 @phase2 @ac-1.3 | An expired session is sent to sign in again from the Hiring view | Both | 401 `session_expired` (BE); sign-in redirect (FE) | pending | pending |
| HV:127 | @phase1 @phase2 @ac-1.3 | Reading Hiring view data without a session is refused | BE | AuthGuard: 401 `unauthenticated` on `GET /v1/stack-posts/hiring-search-inputs`, `GET /v1/stack-posts/hiring-feeds`, `GET /v1/stack-posts/hiring-posts` | pending | pending |
| HV:134 | @phase2 @phase3 @ac-1.3 | Every write from the Hiring view without a valid CSRF token is refused and changes nothing | BE | AuthGuard: 403 `csrf_invalid` on paste, hiring-feed POST and DELETE | pending | pending |
| HV:148 | @phase2 @phase3 @ac-1.3 | A write from the Hiring view without a session is refused before the CSRF check | BE | AuthGuard: session check before CSRF | pending | pending |
| HV:157 | @phase2 @phase3 @ac-1.3 | A successful write in the Hiring view shows a success toast | Both | 201/200/204 responses (BE); toasts (FE) | pending | pending |
| HV:169 | @phase2 @phase3 @ac-1.3 | A refused write shows the API error and keeps the input | Both | error envelope + `fieldErrors` (BE); inline error, input kept (FE) | pending | pending |
| HV:182 | @phase2 @phase3 @ac-1.3 | A network failure on a Hiring view write shows a retry error and keeps the input | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:191 | @phase1 @phase2 @phase3 @ac-1.3 | Every control in the Hiring view is reachable and operable by keyboard alone | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:198 | @phase1 @phase2 @phase3 @ac-1.3 | Every control in the Hiring view has an accessible name | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:206 | @phase1 @ac-1.3 | A copy button announces success to screen readers | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:212 | @phase1 @ac-1.3 | A copy that the browser refuses is announced as failed, not as copied | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:219 | @phase2 @ac-1.3 | A field validation error is linked to its field and announced | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:228 | @phase1 @phase3 @ac-1.3 | Every linkedin.com or google.com link in the Hiring view opens in a new tab without opener or referrer | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:245 | @phase1 @ac-1.4 | The Hiring view says these are search hints that cannot check pay, hours or sponsorship | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:251 | @phase1 @phase2 @ac-1.4 | With Phase 2 shipped the statement points to "Check this job" | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:258 | @phase1 @phase2 @ac-1.4 @ac-5.1 | With the hint note on screen, "Check this job" shows the short help text | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:265 | @phase1 @ac-1.4 | The statement is visible without scrolling past the links | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:278 | @phase1 @phase2 @ac-1.4 @ac-3.7 | The pay, hours and sponsorship caveat is still shown when the links section shows its empty state | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:288 | @phase2 @ac-1.2 @ac-1.4 @ac-5.1 | With Phase 2 shipped alone the Hiring view shows the solo help text and no links section | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:297 | @phase1 @phase2 @ac-1.4 | "Check this job" shows C-HP-CHECK-HELP-SOLO exactly when the C-HP-HINT note is not rendered | FE | `pages/stack-posts` Hiring view | pending | pending |
| HV:316 | @phase1 @ac-1.1 @ac-2.2 | Each Candidate's Hiring view is built from their own settings | Both | `GET /v1/stack-posts/hiring-search-inputs` and job-criteria read in the session `CandidateTx`; page builds | pending | pending |
| HV:324 | @phase1 @ac-1.1 | A family value in the URL never reveals another Candidate's settings | Both | `family` never sent to the API; routes take no Candidate or family parameter | pending | pending |
| HV:334 | @phase1 @phase2 @ac-1.1 | Two tabs can show different views at the same time | FE | `pages/stack-posts` Hiring view | pending | pending |
| OUT:18 | @phase1 @phase2 @phase3 @ac-10.3 | Across every hiring action the only outbound hosts are the allowed ones | Both | BE OutboundRecorder int spec; FE MSW `onUnhandledRequest: "error"` | pending | pending |
| OUT:42 | @phase3 @ac-10.3 @ac-7.1 | A feed entry pointing at LinkedIn and a Google redirect is never requested | BE | separation spec, lint guard, `OutboundRecorder`, spend ledger assertions | pending | pending |
| OUT:50 | @phase1 @phase3 @ac-10.3 | A stored or fixture value that points at LinkedIn or Google results is never requested | BE | separation spec, lint guard, `OutboundRecorder`, spend ledger assertions | pending | pending |
| OUT:66 | @phase1 @phase3 @ac-10.2 | Phases 1 and 3 make no AI call and record no spend | BE | separation spec, lint guard, `OutboundRecorder`, spend ledger assertions | pending | pending |
| OUT:73 | @phase1 @phase3 @ac-10.2 | Hiring links and Hiring Alert feed reads continue while the cost ceiling has paused paid work | BE | separation spec, lint guard, `OutboundRecorder`, spend ledger assertions | pending | pending |
| OUT:81 | @phase2 @ac-10.2 | Phase 2 spends only what the existing pasted-link evaluation spends, under the existing ceilings | BE | separation spec, lint guard, `OutboundRecorder`, spend ledger assertions | pending | pending |
| OUT:91 | @phase3 @ac-10.1 | Stored Hiring posts never become Job Postings, Job Sources or Applications | BE | separation spec, lint guard, `OutboundRecorder`, spend ledger assertions | pending | pending |
| OUT:98 | @phase3 @ac-10.1 | Hiring posts are never Activation Gate samples | BE | separation spec, lint guard, `OutboundRecorder`, spend ledger assertions | pending | pending |
| OUT:104 | @phase3 @ac-10.1 | Hiring posts do not count toward the daily cap | BE | separation spec, lint guard, `OutboundRecorder`, spend ledger assertions | pending | pending |
| OUT:110 | @phase3 @ac-10.1 | Hiring posts are never ranked | BE | separation spec, lint guard, `OutboundRecorder`, spend ledger assertions | pending | pending |
| OUT:117 | @phase3 @ac-10.1 | Discovery, evaluation, ranking and submission code reads neither Hiring posts nor Hiring Alert feeds | BE | separation spec, lint guard, `OutboundRecorder`, spend ledger assertions | pending | pending |
| OUT:123 | @phase3 @ac-10.1 | Hiring Alert feeds do not appear as Job Sources | BE | separation spec, lint guard, `OutboundRecorder`, spend ledger assertions | pending | pending |
| OUT:129 | @phase2 @phase3 @ac-10.1 | The only route from a hiring post to a Job Posting is the Candidate pasting a link | BE | separation spec, lint guard, `OutboundRecorder`, spend ledger assertions | pending | pending |
| OUT:136 | @phase3 @ac-10.1 | A Hiring Alert feed read running at the same time as discovery changes no discovery result | BE | separation spec, lint guard, `OutboundRecorder`, spend ledger assertions | pending | pending |
| OUT:142 | @phase3 @ac-10.1 | With no Hiring posts, Job Posting behaviour is unchanged | BE | separation spec, lint guard, `OutboundRecorder`, spend ledger assertions | pending | pending |
| OUT:150 | @phase1 @phase2 @phase3 @ac-10.4 | EPIC-0005 Stack posts tests and existing discovery, ranking, submission and notification tests pass unchanged | BE | separation spec, lint guard, `OutboundRecorder`, spend ledger assertions | pending | pending |
| OUT:156 | @phase2 @ac-10.4 | The existing paste form behaves exactly as before | Both | BE OutboundRecorder int spec; FE MSW `onUnhandledRequest: "error"` | pending | pending |
| OUT:164 | @phase1 @phase2 @phase3 @ac-10.5 | The EPIC-0007 test suite runs with every live network call blocked | Both | BE OutboundRecorder int spec; FE MSW `onUnhandledRequest: "error"` | pending | pending |

