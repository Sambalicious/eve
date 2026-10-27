# EPIC-0007 Hiring posts: architecture (r2)

Inputs: `prd.md` (approved, D1), `owner-decisions.md` (D1 to D14, binding; D14 supersedes D2's shared Operator record for Hiring Alert feeds) and `design-spec.md`. r0 and r1 code facts were read from `origin/main` at `c01f56b` with `git show`, and from `epic-0006/role-relevance` at `b6d57e9` for the 13 Role family keys. r2 code facts were re-read from `origin/main` at `6ce2123` (EPIC-0006 merged, PR #45).

## r2 changes

This revision applies owner decisions **D12** ("There is no operator to validate anything") and **D14** (each user records their own permitted-use check before adding their own Hiring Alert feeds). It changes Phase 3 only. Phases 1 and 2 are unchanged. `architecture.r1.md` is unchanged; everything not listed here stands as written there. Where r1 text below conflicts with this list, this list wins, and the affected sections are rewritten in place and marked (r2).

1. **Per-Candidate Hiring feed verification.** A new Candidate table, `hiring_feed_verification`, has one row per Candidate, keyed by `candidate_id`, under forced RLS. A row means "this Candidate recorded that reading their own Hiring Alert feeds is permitted". No row means not verified. It replaces "Hiring Alert feeds read the one shared `alert_feed_verification` row" (r0 Phase 3, r1 item 1, PRD AC 6.3 and Decision 9, D2). See "Hiring feed verification (r2)".
2. **New write route.** `PUT /v1/stack-posts/hiring-feeds/verification` takes the session, the CSRF header and the unchanged EPIC-0005 `alertFeedVerificationRequestSchema` (both fields required, no future date). It is an upsert of the caller's own row, and any Candidate may call it. It returns the Hiring feeds list response. There is no delete route, matching EPIC-0005: neither EPIC has a way to clear a recorded verification, and the strict request body cannot clear one.
3. **`canRecordVerification` is removed.** Every Candidate can record their own verification, so the flag carries no information. r1 item 2 and the "Operator-only link (r1)" decision row are withdrawn. `GET /v1/stack-posts/hiring-feeds` returns `verification` as the caller's full own record (`verifiedOn`, `verificationBasis`, `updatedAt`) or `null`. The basis is returned because it is the caller's own text, and the Update dialog pre-fills it, as EPIC-0005's dialog does.
4. **Ingestion is gated per Candidate.** `HiringPostsReader.runRead` reads a Candidate's Hiring Alert feeds only when that Candidate has a `hiring_feed_verification` row. Otherwise it records `skipped_unverified` for that Candidate and makes no request. The scheduled job runs the Hiring read once for each active Candidate, each in that Candidate's own scope. It no longer follows the Stack posts read's Operator-only scope, because any Candidate can now hold verified Hiring Alert feeds. The daily summary's "Hiring posts" part is gated by the summary Candidate's own row.
5. **Registration check order** on `POST /v1/stack-posts/hiring-feeds`: body → `409 alert_feeds_not_verified` (the caller has no Hiring feed verification) → `400 url/limit_reached` → `400 url/duplicate` → `400 url/in_other_list` → fetch refusals → the locked re-check in the same order. The error code and its message are unchanged. No new error code.
6. **Registration lock.** Hiring registration no longer locks `alert_feed_verification`. Both registration routes now first take a per-Candidate transaction advisory lock, `pg_advisory_xact_lock(FEED_REGISTRATION_LOCK_CLASS, hashtext(candidate_id::text))`. Then the Stack posts route locks `alert_feed_verification FOR UPDATE` as it does today, and the Hiring route reads the caller's own verification row. The cross-list race (one URL sent to both lists at once) stays closed, and Hiring registrations of different Candidates no longer serialize on a shared row. This changes one internal statement in EPIC-0005 registration. Its responses and existing tests are unchanged.
7. **Migration.** `NNNN-hiring-posts` adds a fourth table, `hiring_feed_verification`. No backfill: the Operator's EPIC-0005 record is not copied, because D14 requires each user's own check for this list. On `origin/main` `6ce2123` the last migration is `0020-role-relevance`, so Phase 3 expects `0021` unless another migration merges first (D19).
8. **EPIC-0005 is out of scope and unchanged.** Practitioner Alert feeds keep the shared, Operator-written `alert_feed_verification`, the Operator-only `PUT /v1/stack-posts/alert-feeds/verification`, and its 404 for other Candidates. That model conflicts with D12's "no operator to validate anything" for invitees' Stack posts Alert feeds. This revision does not change EPIC-0005. The conflict is raised as Open question OQ-R2-1 for the owner.

### Code facts checked for r2 (`origin/main` `6ce2123`)

| Fact | Source |
|---|---|
| `alert_feed_verification` is one installation row (`singleton boolean primary key default true check (singleton)`, `verified_on date`, `verification_basis text` 1 to 500, `updated_at`). | `apps/api/src/db/migrations/0013-stack-posts.ts` |
| It has no `candidate_id` and no RLS ("r5 K6: shared"). | `0016-multi-candidate.ts` lines 37 to 39; `0017-row-level-security.ts` line 14 |
| `StackPostsRepository.isOperator()` reads `candidate.role` for the scope Candidate. `saveVerification` re-checks the role and returns `null` for non-Operators. `verificationIn(trx)` reads the shared row. | `apps/api/src/stack-posts/stack-posts.repository.ts` lines 75 to 100, 288 |
| `PUT alert-feeds/verification` answers `404 not_found` before validation for non-Operators. | `stack-posts.controller.ts` line 45; `stack-posts.service.ts` line 78 |
| Stack posts registration checks the shared row (409), then the limit, then duplicates. The locked insert takes `alert_feed_verification FOR UPDATE` and re-checks. | `stack-posts.service.ts` `register`; `stack-posts.repository.ts` line 151 |
| `StackPostsReader.runRead` records `skipped_unverified` from the shared row. | `stack-posts-reader.ts` line 43 |
| The summary reads the shared row and returns early when it is absent. | `stack-posts-summary.ts` lines 59 to 60 |
| The read job runs in the Operator's scope only (`tenant.asOperator`), "until invitees can register feeds (slice C)". | `apps/api/src/worker/stack-posts-jobs.ts` lines 18 to 20, 43 |
| `TenantDatabase.eachCandidate` runs work once per Candidate in that Candidate's scope. `candidateIdentity` returns `role` and `state`. | `apps/api/src/db/tenant-database.ts` lines 105, 130 |
| Other `isOperator` users, not touched by this epic: `NotificationStatusService` (access-request counts), `discovery.repository.ts` `isOperatorIn` (EPIC-0006 paste wait). | `notification-status.service.ts` line 34; `discovery.repository.ts` line 753 |
| The Candidate RLS policy expression is `candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid`, for `using` and `with check`. | `0017-row-level-security.ts` lines 53, 67 to 68 |
| `SUMMARY_WINDOW_LOCK_KEY = 72_005_100` uses the single-bigint advisory form. | `stack-posts.repository.ts` line 52 |

## r1 changes

Items 1 (shared verification read) and 2 (`canRecordVerification`) are superseded by r2 items 1 to 3. Items 3 to 6 stand.

This revision resolves the Designer's `BLOCKER[architect]` (design-spec.md "Blockers", Open questions 3 and 4) and folds in SA-1 and SA-4. `architecture.md` is unchanged. Everything not listed here stands as written there.

1. **(a) Verification state in the Hiring Alert feeds list.** `GET /v1/stack-posts/hiring-feeds` returns `verification: { verifiedOn } | null`, read from the one shared `alert_feed_verification` row. It carries the date only, not the basis or `updatedAt`, because the Hiring view shows "recorded on {date}" and offers no edit (design-spec H6 step 4). See "Phase 3 contract fields (r1)".
2. **(b) Operator flag.** The session contract on `origin/main` does not expose it: `sessionResponseSchema` in `packages/contracts/src/session.ts` is `{ csrfToken }` only, and `auth.ts` holds paths and sign-in query schemas only. No `/me` route exists on `main` (EPIC-0002 plans one with `isOperator`, not built). The existing pattern on `main` is a per-feature server check: `StackPostsRepository.isOperator()` (`candidate.role = 'operator'`) guards `PUT alert-feeds/verification`, and `NotificationStatusService` uses `isOperator` to decide whether to include the Operator-only `accessRequests` counts. r1 follows that pattern: the Hiring feeds list response gains `canRecordVerification: boolean`, computed by the existing `isOperator()`. The session contract is not changed. See decision row "Operator-only link".
3. **(c) Total count on Hiring posts.** EPIC-0005's `stackPostsResponseSchema` returns `items`, `page`, `pageSize`, `totalCount` and `totalPages`. `hiringPostsResponseSchema` has the same five fields with the same meaning and the same page size (`STACK_POSTS_PAGE_SIZE`, 50). The web renders `C-SP-PAGE-STATUS` from `totalCount` and `totalPages`. There is no "Page {page}" fallback.
4. **(d) `in_other_list` confirmed.** It is a distinct `stackPostsFieldProblemSchema` value, returned as `400 bad_request` with `fieldErrors: [{ field: "url", position: null, problem: "in_other_list" }]`. It differs from `duplicate` (same URL already in the same list) and is checked both before the fetch and again inside the locked transaction. Both registration endpoints can return it. The web names the other list from which endpoint answered.
5. **SA-1 is now a stated fact.** Hiring links use groups of 4 technologies (D4), so the 40-term maximum gives 10 hiring groups. Practitioner groups stay 8, so 5 groups. AC 3.9's "(5 groups)", PRD Decision 2's "at most 5" and the backlog's "45 link rows" are superseded for hiring links.
6. **SA-4 resolved with one open dependency.** Phase 1 reads exactly three keys of `job_preferences.values`: `remoteAccepted`, `relocationAccepted` and `sponsorshipNeededForRelocation`, all booleans. Source: `origin/main:apps/api/src/db/migrations/0018-owner-preferences.ts` (`ownerValues`, written for the Operator as `true`, `true`, `true`) and the column shape in `origin/main:apps/api/src/db/schema.ts` (`JobPreferencesTable.values: Record<string, unknown>`). The open dependency is that 0018 calls the value shape "provisional until B". EPIC-0002 slice B1 owns these keys. B2 (architecture r6) only adds `minCoreMatchPercent`, `frameworks` and `technologies` and does not rename these three. See "Job Preferences fields read by Phase 1 (r1)".

### Core technical problem

The feature has two hard parts. Everything else reuses code that already ships.

1. **Keeping a hard network boundary while adding a feature about LinkedIn.** Every phase handles LinkedIn and Google URLs: Phase 1 builds them, Phase 2 accepts them as pasted input, and Phase 3 parses them out of feed entries. Eve must never request any of them. Requests may go only to the path-restricted Google Alerts feed client (ADR 0012), the existing ATS public APIs (paste only), and the notification sender. This boundary must be enforced structurally, by lint, an exact URL pattern and module separation, and proven by tests.
2. **Adding a second feed list next to EPIC-0005 without touching it.** Hiring Alert feeds and Hiring posts need their own cap, de-duplication, retention, summary window and list. They must still share the read schedule, the HTTP client, the parser and the target rule, and the practitioner tables, queries and tests must not change. (r2) Each Candidate's Hiring Alert feeds are gated by that Candidate's own permitted-use record (D14), not by the shared EPIC-0005 record.

A smaller problem is query length. A hiring query has four clauses, and the D4 measurement below sets its group size.

### Architecture decision

**This stays inside the modular monolith (ADR 0004).** Phase 3 lives inside the existing `src/stack-posts/` module, in its own files and tables. Putting it in that directory brings the Hiring reader under the ADR 0012 lint guard, which is scoped to `src/stack-posts/**`. The reader then reuses the one allowed client through `./alert-feed-http.js`. The guard config, the client, its allowlist and ADR 0012 stay unchanged.

Rejected alternatives:

- **A new `src/hiring-posts/` module.** It would sit outside the guard. It would need a second guard block, and it would have to import `../stack-posts/alert-feed-http.js`, which the guard forbids by design.
- **A `kind` column on `alert_feed` and `stack_post`.** It would rewrite EPIC-0005's unique indexes and add `where kind = …` to every practitioner query, retention step and summary read. AC 10.4 forbids that risk.
- **A new service, queue or AI step.** None is needed.

Phases 1 and 2 add no backend module. Phase 1 adds a pure function in `@eve/contracts` and one read route. Phase 2 is web only.

### System context diagram

```mermaid
flowchart LR
  subgraph Browser["Candidate browser (signed-in dashboard)"]
    Page["/stack-posts?view=hiring&family=…<br/>(StackPostsPage, Hiring view)"]
  end
  LI[(linkedin.com)]
  GS[(google.com/search)]
  GA[(www.google.com/alerts/feeds/{d}/{d})]
  ATS[(Greenhouse / Lever / Ashby public APIs)]
  Mail[(Gmail sender)]

  subgraph API["apps/api (NestJS, one deployable)"]
    SPC["StackPostsController<br/>+ HiringPostsController (P1 hints, P3 feeds/posts)<br/>prefix /v1/stack-posts"]
    DISC["Discovery: POST /v1/job-postings/links<br/>(unchanged, P2)"]
    subgraph SP["src/stack-posts/ (ADR 0012 lint guard)"]
      HTTP["alert-feed-http.ts<br/>(only fetch; exact pattern; no redirects)"]
      SR["StackPostsReader (unchanged)"]
      HR["HiringPostsReader (P3)"]
      PURE["parser · target · builder (shared, pure)"]
      SUM["StackPostsSummaryReader<br/>(+ hiring links P1, + hiring posts P3)"]
    end
    NOTIF["notification/email-content.ts<br/>Stack posts section (+ Hiring parts)"]
  end
  subgraph W["apps/api worker"]
    JOB["stack-posts.read cron 02,08,14,20 WAT<br/>runs SR (Operator scope), then HR once per active Candidate (P3, r2)"]
  end
  subgraph PG["Postgres (forced RLS per Candidate)"]
    JC[(job_criteria: lists, target families)]
    JP[(job_preferences: remote/relocation/sponsorship)]
    AFV[(alert_feed_verification: shared, Operator writes; EPIC-0005 only)]
    HFV[(hiring_feed_verification: one row per Candidate, r2)]
    AF[(alert_feed / stack_post / stack_post_run)]
    HF[(hiring_alert_feed / hiring_post / hiring_post_run: P3)]
  end
  C["@eve/contracts buildHiringSearchGroups (pure)"]

  Page -- "opens links in a new tab (Candidate's browser only)" --> LI
  Page -- "opens links" --> GS
  Page -- "/v1 JSON only" --> SPC
  Page -- "paste {url}" --> DISC
  Page -. "imports" .-> C
  SUM -. "imports" .-> C
  DISC -- "ATS URLs only" --> ATS
  HTTP -- "GET path only" --> GA
  SR --> HTTP
  HR --> HTTP
  SR & HR --> PURE
  SPC --> JC & JP & AFV & HFV & HF
  SR --> AF
  HR --> HF & HFV
  SUM --> JC & JP & AFV & HFV & AF & HF
  NOTIF --> SUM
  NOTIF --> Mail
  JOB --> SR & HR
```

The browser is the only component that ever loads linkedin.com or google.com/search, and only when the Candidate clicks a link. No server component has a code path to either host.

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Deployment unit | Same api and worker deployables. No new service, queue or env var. | Feature is small. ADR 0004. | Easy |
| Data store | Postgres. Phase 3 adds three Candidate tables. Phases 1 and 2 add none. | Same store and RLS as EPIC-0005. | Hard (Phase 3 tables) |
| Phase 3 separation | Separate tables `hiring_alert_feed`, `hiring_post`, `hiring_post_run`. EPIC-0005 tables untouched. | Own cap, own de-dup (the same LinkedIn URL may be both a Stack post and a Hiring post), own retention. Zero edits to practitioner queries. | Hard |
| Code location | Phase 3 files in `src/stack-posts/` (`hiring-posts.*.ts`), one Nest module | Inherits the ADR 0012 guard. Reuses the client, parser and builder through `./` imports. | Easy |
| Hiring query builder | `buildHiringSearchGroups` in `packages/contracts/src/stack-search-links.ts`, pure, shared by web and email | AC 3.1. Equal links in both places. | Easy |
| Hiring group size | `HIRING_SEARCH_GROUP_SIZE = 4`. `STACK_SEARCH_GROUP_SIZE` stays 8. | D4 measurement below. | Easy (one constant) |
| Role phrases | `ROLE_FAMILY_HIRING_PHRASES: Record<RoleFamilyValue, readonly string[]>` in contracts, keyed by the 13 EPIC-0006 keys (verified identical to PRD AC 2.1; no rename) | Fixed, shared, no storage (AC 2.1). Typed by the enum, so a 14th family fails to compile until it is mapped. | Easy |
| Hint terms source | `job_preferences.values` booleans `remoteAccepted`, `relocationAccepted` and `sponsorshipNeededForRelocation` (keys as written by `0018-owner-preferences.ts` `ownerValues` on `origin/main`), parsed by one zod schema in one repository function. A missing row or invalid shape gives no hint terms. | First reader of `job_preferences` (0018 says no code reads it before slice B). Isolating the read means a slice B rename changes one function. (r1) | Easy |
| ~~Operator-only link (r1)~~ | **Withdrawn (r2).** No `canRecordVerification` field. | D12, D14: every Candidate records their own Hiring feed verification, so no Candidate needs a role-dependent link. | — |
| Hiring feed verification (r2) | New Candidate table `hiring_feed_verification`, primary key `candidate_id`, forced RLS. Written only by `PUT /v1/stack-posts/hiring-feeds/verification` for the session Candidate. | D14. A separate table, not columns on `job_criteria` or `candidate`: `candidate` is the identity table without RLS, and `job_criteria` is Job criteria with its own owner and versioning (EPIC-0004, EPIC-0002 B2). A table mirrors the `alert_feed_verification` shape, so the same request schema, field rules and dialog apply. | Hard (table and RLS) |
| Phase 1 data to the web | New `GET /v1/stack-posts/hiring-search-inputs` → `{ hintTerms }`. Target families come from the existing `GET` Job criteria response (EPIC-0006 adds `targetRoleFamilies`). | No preferences endpoint exists on `main`. One read-only route. The family switch makes no request (AC 2.2). | Easy |
| Sync vs async | Phase 1 and 2 synchronous HTTP. Phase 3 reads run inside the existing `stack-posts.read` pg-boss job, after the Stack posts read, with separate try/catch and run rows. | Same fixed read times (AC 6.4). No second queue or cron. A failure in one list never stops the other. | Easy |
| Auth / tenancy | Existing Google session, CSRF on writes, `TenantDatabase` `CandidateTx`, forced RLS. (r2) Hiring feed verification is Candidate data, written by its own Candidate. The EPIC-0005 Alert feed verification stays shared and Operator-written (A1 r5 K6), unchanged. | Matches EPIC-0002 A1 and EPIC-0005. D14. | Hard (RLS model is inherited, not new) |
| Cross-list feed uniqueness (r2) | Both registration transactions first take `pg_advisory_xact_lock(FEED_REGISTRATION_LOCK_CLASS, hashtext(candidate_id::text))`, then re-check limit, duplicate and the other list. The Stack posts route still also locks `alert_feed_verification FOR UPDATE` after it. | The shared row no longer serializes Hiring registrations, so a per-Candidate lock closes the cross-list race. It is per Candidate, so different Candidates never wait on each other. No cross-table constraint is needed. | Easy |
| Summary window | Hiring post writers take the existing `SUMMARY_WINDOW_LOCK_KEY` shared. The summary takes it exclusively once and reads both lists. | Each post lands in exactly one window (F-QA-E5F-01). | Easy |
| Caching | None. Links are computed per page load and per email render (AC 3.8). | Pure and cheap. | Easy |
| Outbound boundary | Unchanged allowlist. ADR 0012 guard covers the Hiring files by directory. New probes, pattern cases, separation patterns and OutboundRecorder assertions are listed under "Outbound boundary enforcement". | AC 10.3. | Easy |

### D4 measurement: hiring query length

**Method.** A node script reproduced the AC 3.2 expression exactly: quoted terms joined with ` OR ` in parentheses; clauses in the order hiring, role, technology, hint; ` AND ` for LinkedIn and a space for Google; the Google `q` prefixed with `site:linkedin.com/posts `; every value encoded with `encodeURIComponent`, as `stack-search-links.ts` does. Google's limit is about 32 words, and Google does not say whether `OR` and `site:` count. Both counts are reported: **all tokens** (operators included, conservative) and **terms only** (no `OR`/`AND`). Inputs were the hiring clause (4 phrases), the hint clause (all 3 terms, or none), and three families: `senior_frontend` with 3 two-word phrases, `devops_platform` with 3 phrases of mixed length, and `product_engineering` with 1 phrase.

Technology lists:

- **Operator, 8 terms:** React, Next.js, NestJS, TypeScript, JavaScript, Node.js, GraphQL, PostgreSQL.
- **Operator, 4 terms:** the first 4 of the above.
- **Worst case, multi-word, 8 terms:** React Native, Ruby on Rails, Google Cloud Platform, Spring Boot, Amazon Web Services, Microsoft SQL Server, Apache Kafka, Tailwind CSS.
- **Worst case, multi-word, 4 terms:** the first 4 of the above.

**Results.** Google `q` words are given as all tokens / terms only. URL lengths are in characters.

| Family | Technologies | Hints | Google words | Google URL | LinkedIn words | LinkedIn URL |
|---|---|---|---|---|---|---|
| senior_frontend | Operator, 8 | 3 | **43 / 29** | 526 | 45 / 28 | 580 |
| senior_frontend | Operator, 4 | 3 | **35 / 25** | 436 | 37 / 24 | 490 |
| senior_frontend | Operator, 4 | none | 29 / 21 | 363 | 30 / 20 | 411 |
| senior_frontend | Worst, 8 | 3 | **55 / 41** | 608 | 57 / 40 | 662 |
| senior_frontend | Worst, 4 | 3 | **42 / 32** | 487 | 44 / 31 | 541 |
| devops_platform | Operator, 8 | 3 | 43 / 29 | 516 | 45 / 28 | 570 |
| devops_platform | Operator, 4 | 3 | 35 / 25 | 426 | 37 / 24 | 480 |
| product_engineering | Operator, 8 | 3 | 37 / 25 | 457 | 39 / 24 | 511 |
| product_engineering | Operator, 4 | 3 | 29 / 21 | 367 | 31 / 20 | 421 |
| any | none ("Any technology") | 3 | 28 / 21 | ≤ 355 | 29 / 20 | ≤ 403 |

The practitioner baseline (EPIC-0005, Operator, 8 terms, `-hiring -job`) is 18 / 11 words.

**Clause end positions** in the Google `q`, counting all tokens / terms only, for `senior_frontend` with 3 hint terms:

- `site:` ends at 1 / 1.
- The hiring clause ends at 14 / 11.
- The role clause ends at 22 / 17.
- The technology clause ends at 37 / 25 with 8 Operator terms, 29 / 21 with 4 Operator terms, 49 / 37 with 8 worst-case terms, and 36 / 28 with 4 worst-case terms.
- The hint clause ends at 43 / 29, 35 / 25, 55 / 41 and 42 / 32 respectively.

**Decision: hiring links use groups of 4 technologies** (`HIRING_SEARCH_GROUP_SIZE = 4`). Practitioner links keep 8 (D4).

- With 8 terms, the query exceeds 32 words for the Operator under the conservative count (43), and for multi-word stacks under both counts (55 / 41). With 8 worst-case terms, Google could silently drop part of the technology clause, not just the hints. D4's trigger ("over about 32 words") is met.
- With 4 terms, the hiring, role and technology clauses fit within 32 words under both counts for the Operator's real stack (29 / 21). Under terms only, they fit for every measured case. For the worst-case multi-word stack under the conservative count, the technology clause reaches word 36. At most the tail of the technology clause and the hint clause are dropped. This is the PRD's accepted mitigation: the hint clause is last, so it is dropped first.
- Going below 4 doubles the link rows again for little gain. With 4 terms the role and technology clauses fit for typical stacks.
- **URL length is not a constraint.** The longest URL measured is 662 characters, far below browser and email limits. This holds at any group size.
- **LinkedIn** publishes no word limit. Its counts track Google's to within ±2. The same groups are used for both, so a group's three outputs stay equal (AC 3.1, 3.6).

**Consequence for the spec.** Twenty Frameworks plus twenty Technologies (40 terms) now give **10 hiring groups**, not 5. That is up to 10 rows of LinkedIn and Google links for one family in the daily summary. AC 3.9's "(5 groups)", Decision 2's "at most 5" and the backlog's "45 link rows" assumed 8 per group. D4 supersedes them. Gherkin and QA should expect 10 groups at the 40-term maximum (SA-1 below).

**Script.** It is retained at `/var/folders/…/T/kilo/d4.mjs` for this run. QA's unit test re-derives the Operator and worst-case rows from `buildHiringSearchGroups` once it exists.

### Phase slicing

Ship order per D3: **Phase 2, then Phase 1 (after EPIC-0006 merges), then Phase 3.** Each phase is one shippable slice that passes QA, Security and independent review on its own.

#### Phase 2: Check this job (ships first)

- **Scope:** AC 1.1 to 1.3, the frame of the Hiring view; AC 1.4, with copy that fits a view without links yet; AC 5; AC 10.
- **Modules (web only):**
  - `pages/stack-posts`: a view switch read from `?view=` (`hiring` or `stack`; anything else means `stack`), with no new route. The Stack posts view renders exactly as today.
  - `features/paste-job-link`: a second UI export, `CheckThisJobForm`, built on the existing `usePasteJobLink` and `jobLinkProblem`, plus a pure `isLinkedInHost(trimmedUrl)` (host `linkedin.com` or `*.linkedin.com`). It drives the client-side warning (D7: warn and allow). `AddJobLink` and its copy are unchanged. FSD (ADR 0003) is kept because both UIs live in one feature.
- **Contract additions:** none. `POST /v1/job-postings/links` and `pasteJobLinkRequestSchema` are used unchanged.
- **Migration:** none.
- **Tenancy:** no new data. A paste creates or links shared `job_posting` facts and the Candidate's `candidate_posting` row exactly as today (0019), under every guard on `main` at build time (EPIC-0002 per-Candidate guards; EPIC-0006 non-Operator paste wait if merged).
- **Tests:**
  - A web test submits the same URL through `AddJobLink` and `CheckThisJobForm` and asserts identical request bodies and headers (AC 5.6 client side).
  - An api int test pastes the same URL twice through the service and compares the stored rows.
  - An api int test pastes `https://www.linkedin.com/posts/x` and `https://uk.linkedin.com/jobs/view/1`. It asserts origin `pasted_link`, skip `unsupported_application_system`, and an empty `OutboundRecorder.urls` (AC 5.4, 5.7).

#### Phase 1: Hiring links (after EPIC-0006 merges)

- **Scope:** AC 1.2 (links section), 1.4, 2, 3, 4 and 10.
- **Modules:**
  - `packages/contracts/src/stack-search-links.ts`. `group()` and the loop are refactored to take a size and a clause list. `buildStackSearchGroups` output is byte-identical: the existing spec and the EPIC-0005 golden snapshot must pass unchanged. New exports:
    - `HIRING_SEARCH_GROUP_SIZE = 4`
    - `HIRING_PHRASES` (AC 2.4, fixed order)
    - `ROLE_FAMILY_HIRING_PHRASES` (AC 2.1)
    - `hiringHintTerms(prefs | null)`: returns `"remote"`, `"relocation"` and `"visa sponsorship"` by the AC 2.5 rules, in that order. `null` gives `[]`.
    - `hiringFamilies(targets)`: target families that have phrases, in catalog (display) order.
    - `resolveHiringFamily(targets, requested)`: the requested family if valid, else the first of `hiringFamilies`, else `null` (AC 3.7).
    - `buildHiringSearchGroups({ family, frameworks, technologies, hintTerms })`: returns `HiringSearchGroup[]` with `label`, `terms`, `linkedinExpression`, `googleExpression`, `linkedin`, `google`, and `alertsQuery` (equal to the Google `q`). Empty technology lists give exactly one group with `terms: []` (AC 3.3).
  - `apps/api/src/stack-posts`:
    - Controller: `GET hiring-search-inputs`.
    - Repository: `hiringHints()`, which reads `job_preferences.values` in the `CandidateTx` and parses it with a strict zod pick of the three booleans. A missing row or a parse failure gives `null`, and the failure is logged without values.
    - `StackPostsSummaryReader`: also reads `job_criteria.target_role_families` and the hints in the same transaction, and returns `hiring: { family, groups } | { family: null }` (AC 4.1, 4.2).
  - `apps/api/src/notification/email-content.ts`: a "Hiring search links" part inside the Stack posts section, after the search links. It has family label copy from the Copywriter, LinkedIn and Google links per group, and a link to `/stack-posts?view=hiring`. Family display labels for email live in the email copy map, because no server-side label map exists on `main`.
  - `apps/web`:
    - The Hiring links section in `pages/stack-posts`, rendered by the existing `components/stack-search-links` generalized with a hiring variant (copy buttons, new-tab `rel="noopener noreferrer"`).
    - A family single-choice bound to `?family=`.
    - An `entities/stack-post` query for `hiring-search-inputs`.
- **Contract additions:**
  - `HIRING_SEARCH_INPUTS_PATH = "/v1/stack-posts/hiring-search-inputs"`.
  - `hiringSearchInputsResponseSchema = z.object({ hintTerms: z.array(hiringHintTermSchema).max(3) }).strict()`.
  - The builder exports above.
  - Contract minor version: next at merge.
- **Migration:** none. Reads `job_criteria.target_role_families` (EPIC-0006 `0020-role-relevance`) and `job_preferences` (`0018`).
- **Job Preferences fields read by Phase 1 (r1, SA-4).**

  | Key in `job_preferences.values` | Type | AC 2.5 use | Operator value |
  |---|---|---|---|
  | `remoteAccepted` | boolean | `"remote"` when true | `true` |
  | `relocationAccepted` | boolean | `"relocation"` when true | `true` |
  | `sponsorshipNeededForRelocation` | boolean | `"visa sponsorship"` when this and `relocationAccepted` are true | `true` |

  - **Source.** `origin/main:apps/api/src/db/migrations/0018-owner-preferences.ts`, `ownerValues()`, which writes these keys for the Operator as version 1. `origin/main:apps/api/src/db/schema.ts` types the column as `values: Record<string, unknown>`, so the keys are not typed anywhere in code yet. `apps/api/test/multi-candidate-migration.int-spec.ts` on `origin/main` asserts the same three keys. No other key is read: pay, hours, excluded countries, industries and employment types add no terms (AC 2.6).
  - **Parse.** `hiringHints()` selects `values` for the session Candidate and parses it with `z.object({ remoteAccepted: z.boolean(), relocationAccepted: z.boolean(), sponsorshipNeededForRelocation: z.boolean() })` (non-strict: other keys are ignored). No row (an invitee before onboarding step 3) or a failed parse returns `null`, so no hint terms. A failure logs `hiring.preferences_parse_failed` with no values.
  - **Open dependency (EPIC-0002 slice B1).** 0018 calls the shape "provisional until B". B1 is the first slice that defines `preferencesRequestSchema`. EPIC-0002 architecture r6 (B2 fold) adds only `minCoreMatchPercent`, `frameworks` and `technologies` and renames none of the three. r2 to r4 use `sponsorshipNeeded` as the name of a `WorkContext` field built from preferences, not as a stored key. **Rule:** if B1 merges before Phase 1 and names these keys differently, Phase 1 reads B1's names, and `hiringHints()` reads them through B1's exported schema instead of its own. If Phase 1 merges first, B1 must update `hiringHints()` in its own PR. A contract test (`hiring-hints.spec.ts`) seeds the 0018 owner values and expects all three hint terms, so a rename fails CI rather than silently dropping hints. This is a coordination item, not a blocker: Phase 1 can be built against the 0018 keys today.
- **Tenancy:** reads only the session Candidate's `job_criteria` and `job_preferences` under forced RLS. The phrase table and hiring phrases are shared constants in code. Writes nothing (AC 3.9). The new route joins the EPIC-0002 cross-Candidate registry: it has no ID parameter, so the registry entry asserts the response reflects only the caller's preferences.

#### Phase 3: Hiring Alert feeds (last)

- **Scope:** AC 6 to 9 and 10.
- **Modules** (all in `apps/api/src/stack-posts/`, under the ADR 0012 guard):
  - `hiring-posts.controller.ts`: `GET` and `POST hiring-feeds`, `PUT hiring-feeds/verification` (r2), `DELETE hiring-feeds/:id`, `GET hiring-posts?page=`.
  - `hiring-posts.service.ts`: the same validation path as `StackPostsService`. It reuses `registerAlertFeedRequestSchema`, `alertFeedVerificationRequestSchema` (r2), `field-errors.ts` (`registrationFieldErrors`, `verificationFieldErrors`) and the registration fetch through `ALERT_FEED_HTTP` with `retries: false`. It never calls `isOperator()` (r2).
  - `hiring-posts.repository.ts`: the only writer of the four hiring tables (r2: including `hiring_feed_verification`). It mirrors the `StackPostsRepository` methods, but its count limit is `HIRING_ALERT_FEED_LIMIT`, its tables are the hiring ones, and its verification is the caller's own row.
  - `hiring-posts-reader.ts`: the same algorithm as `StackPostsReader`, reusing `parseAlertFeed`, `toStackPosts` (the AC 7.1 target rule, unchanged, so `/posts/` and `/pulse/` are kept) and `safeErrorSummary`. Its verification check reads the scope Candidate's `hiring_feed_verification` row (r2).
  - Worker (r2): `stack-posts-jobs.ts` runs `reader.runRead()` in the Operator's scope, unchanged. Then, in its own try/catch, it runs `hiringReader.runRead()` once for each Candidate through `tenant.eachCandidate`. It skips a Candidate whose `candidateIdentity` state is not `active`, and gives each Candidate its own try/catch, so one Candidate's failure never stops the others or the Stack posts read. See "Hiring feed verification (r2)", Ingestion.
  - `StackPostsSummaryReader` (r2): reads the shared Alert feed verification (Stack posts parts, unchanged) and the summary Candidate's own Hiring feed verification (Hiring posts part) separately. When the Candidate has a Hiring feed verification, it also returns `hiringPosts`, `hiringNewCount` and `failingHiringFeeds`, read under the same exclusive window lock.
  - `email-content.ts`: the "Hiring posts" part and a separate plain-text count (AC 9).
  - Web:
    - `features/manage-alert-feeds` is parameterized with a `list: "stack" | "hiring"` choice. It selects the repository functions, limit and copy, and the Stack defaults keep current tests unchanged. (r2) `VerifyAlertSourceDialog` and `useSaveVerification` take the same choice: `hiring` saves to `PUT /v1/stack-posts/hiring-feeds/verification` and updates the Hiring feeds query. The Hiring view shows Record (no record) or Update (record exists) to every Candidate.
    - `components/stack-post-list` gets an optional "not checked" label slot and a per-row "Check this job" slot that renders `CheckThisJobForm` empty (AC 8.1).
    - `entities/stack-post` gets hiring queries and the hiring verification write.
- **Cross-list refusal (AC 6.1):** inside each registration transaction, after the per-Candidate registration lock (r2), check whether the URL is in the other list's table for this Candidate. If so, refuse with the new problem `in_other_list`. This adds one refusal case to EPIC-0005 registration. It is observable only when the same URL is already a Hiring Alert feed, so existing Stack posts tests pass unchanged.
- **Ingestion off until each Candidate's verification (r2, D14):**
  - Registration refuses with `409 alert_feeds_not_verified` when the caller has no `hiring_feed_verification` row, and makes no fetch.
  - `HiringPostsReader.runRead`, in a Candidate's scope, records `skipped_unverified` for that Candidate before reading any of their feeds.
  - The shared `alert_feed_verification` row is never read by Hiring code. A Candidate's Hiring Alert feeds are never read on another Candidate's verification.
  - Code can merge and deploy while it reads nothing: no Candidate has a row after the migration.
- **Contract additions** (`stack-posts.ts`, next minor at merge):
  - `HIRING_ALERT_FEEDS_PATH = "/v1/stack-posts/hiring-feeds"`, `HIRING_FEED_VERIFICATION_PATH = "/v1/stack-posts/hiring-feeds/verification"` (r2), `HIRING_POSTS_PATH = "/v1/stack-posts/hiring-posts"`, `HIRING_ALERT_FEED_LIMIT = 10` (D5).
  - `hiringAlertFeedsResponseSchema` (r2): see "Phase 3 contract fields (r2)" below.
  - Registration reuses `registerAlertFeedRequestSchema` and the `registerAlertFeedResponseSchema` shape.
  - The verification write reuses `alertFeedVerificationRequestSchema` and `alertFeedVerificationSchema` unchanged (r2).
  - `hiringPostsResponseSchema` (r1): `items` reuse `stackPostSchema`; plus `page`, `pageSize`, `totalCount`, `totalPages`, matching `stackPostsResponseSchema`.
  - `stackPostsFieldProblemSchema` gains `"in_other_list"`. The web names the other list from which endpoint answered.
  - Every route needs the session; writes need CSRF. (r2) `PUT /v1/stack-posts/hiring-feeds/verification` is open to every Candidate for their own row. The EPIC-0005 `PUT /v1/stack-posts/alert-feeds/verification` is unchanged and still Operator-only.

- **Phase 3 contract fields (r2).** These replace the r1 fields. All go in `packages/contracts/src/stack-posts.ts` at the Phase 3 minor version.

  ```ts
  export const HIRING_FEED_VERIFICATION_PATH = "/v1/stack-posts/hiring-feeds/verification"

  export const hiringAlertFeedsResponseSchema = z
    .object({
      /** r2: the session Candidate's own Hiring feed verification, or null until they record it (D14). Same shape as the EPIC-0005 record. */
      verification: alertFeedVerificationSchema.nullable(),
      /** Oldest first. Never a full URL (D-E5-5). Empty while verification is null. */
      feeds: z.array(alertFeedSchema),
      limit: z.literal(HIRING_ALERT_FEED_LIMIT),
    })
    .strict()

  /** r1 (c): same fields and meaning as stackPostsResponseSchema. */
  export const hiringPostsResponseSchema = z
    .object({
      items: z.array(stackPostSchema),
      page: z.int().positive(),
      pageSize: z.literal(STACK_POSTS_PAGE_SIZE),
      totalCount: z.int().min(0),
      /** 0 when there are no posts. */
      totalPages: z.int().min(0),
    })
    .strict()
  ```

  - **(a, r2)** The service reads the caller's `hiring_feed_verification` row and the feed list in one `CandidateTx`, so one response is consistent. `verification` is `{ verifiedOn, verificationBasis, updatedAt }`, mapped field by field (never a row spread): `verifiedOn` is a calendar date (`YYYY-MM-DD`) that the web formats in WAT; `verificationBasis` is the caller's own text and pre-fills the Update dialog; `updatedAt` is ISO date-time. r1's date-only `hiringFeedsVerificationSchema` is withdrawn: it hid the basis because the basis belonged to the Operator, and now it belongs to the caller.
  - **(b, r2)** `canRecordVerification` is removed. Every Candidate may record and update their own verification.
  - **(c)** `totalCount` counts the session Candidate's `hiring_post` rows; `totalPages = ceil(totalCount / 50)`. A `?page=` past the last page returns an empty `items` with the true totals, as `GET /v1/stack-posts` does. `?page=` uses `STACK_POSTS_PAGE_PATTERN` and the `page` field error.
  - **(d, r2)** Refusal codes on `POST /v1/stack-posts/hiring-feeds`, in check order: `409 alert_feeds_not_verified` (the caller has no Hiring feed verification); `400 url/limit_reached`; `400 url/duplicate` (already a Hiring Alert feed); `400 url/in_other_list` (already a Stack posts Alert feed); then the fetch refusals. `POST /v1/stack-posts/alert-feeds` gains `in_other_list` after its own `duplicate` check, and its own 409 still reads the shared record. Both checks run again inside the locked insert and the insert returns the same code. The repository adds `feedUrlExistsInOtherList(url)` to each side; the existing `feedUrlExists` is unchanged.

- **Hiring feed verification (r2).**
  - **Table.**

    ```sql
    create table hiring_feed_verification (
      candidate_id uuid primary key references candidate(id) on delete cascade,
      verified_on date not null,
      verification_basis text not null check (char_length(verification_basis) between 1 and 500),
      updated_at timestamptz not null
    )
    ```

    One row per Candidate at most (the primary key). It has the same columns and checks as `alert_feed_verification` in `0013`, with `candidate_id` in place of `singleton`. RLS is enabled and forced, with one `hiring_feed_verification_candidate` policy copied from `stack_post`'s Candidate policy as it stands on `main` at merge time (on `6ce2123`: `candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid` for `using` and `with check`). Grants come from migrate-and-grant. It is Candidate data: EPIC-0002 Candidate deletion and the cross-Candidate test lists must include it, and `on delete cascade` removes it with the Candidate.
  - **Why a table, not columns on an existing row.** `candidate` is the identity table and has no RLS, so a Candidate-written column there would bypass the tenancy model. `job_criteria` is Job criteria, versioned and owned by EPIC-0004 and EPIC-0002 B2, and a permitted-use record is not a matching criterion. A separate table keeps one writer (`HiringPostsRepository`) and mirrors the EPIC-0005 record, so the request schema, field rules and dialog are reused unchanged.
  - **Write: `PUT /v1/stack-posts/hiring-feeds/verification`.** Session and CSRF are required. The body is `alertFeedVerificationRequestSchema` (strict, both fields required). The same `verificationFieldErrors(body, today)` returns every field error at once (`verifiedOn/invalid`, `verifiedOn/future_date` for a date after today in WAT, `verificationBasis/missing`, `too_long`, `invalid_characters`). There is no role check. It is an upsert keyed by the session `candidate_id`, `on conflict (candidate_id) do update`, so the last successful save wins (as EPIC-0005 AC 3.4). It answers `200` with `HiringAlertFeedsResponse`. It is allowed during the global pause and the cost pause, makes no outbound request, calls no AI and spends nothing. Logs never contain the basis.
  - **No delete.** EPIC-0005 has no route that clears a verification, and its strict body cannot clear one. Hiring follows that rule. A Candidate who wants to stop reading removes their Hiring Alert feeds. Adding a clear route later is easy and needs no migration.
  - **Read.** `GET /v1/stack-posts/hiring-feeds` returns the caller's row as `verification`, or `null`.
  - **Ingestion (scheduled read).** After the Stack posts read, the job calls `tenant.eachCandidate(id => …)`. For each Candidate whose state is `active`, `HiringPostsReader.runRead()` runs in that Candidate's scope:
    1. insert a `hiring_post_run` row;
    2. global pause → `skipped_global_pause` (the cost pause never stops it);
    3. no `hiring_feed_verification` row for this Candidate → `skipped_unverified`, no request;
    4. otherwise one GET per Hiring Alert feed of this Candidate, `recordRead` or `recordFailure`, `applyRetention`, `finishRun`.

    A Candidate with no row never has a feed read. In practice they also have no feeds, because registration needs the row.
  - **Registration lock.** `insertFeedWithPosts` in both repositories begins with `applyTransactionTimeouts(trx, REGISTER_FEED_TIMEOUTS)` and then `select pg_advisory_xact_lock(${FEED_REGISTRATION_LOCK_CLASS}, hashtext(${candidateId}::text))`. `FEED_REGISTRATION_LOCK_CLASS` is a new int4 constant in `stack-posts.repository.ts`. The two-key form cannot collide with the single-key `SUMMARY_WINDOW_LOCK_KEY`. The Hiring side then reads the caller's verification row, the count, `duplicate` and `in_other_list`. The Stack posts side keeps `alert_feed_verification FOR UPDATE` and its re-checks, and adds `in_other_list`. Every registration takes the advisory lock first, so the lock order is fixed and cannot deadlock. A wait over the 3 s lock timeout still gives `503 service_unavailable` with `Retry-After: 5`. Hash collisions between Candidates only make them wait for each other briefly; they never change a result.
  - **Summary.** `StackPostsSummaryReader.read` computes `stackVerified` (shared row, as today) and `hiringVerified` (the Candidate's own row). If neither exists it returns the links only. Otherwise it computes the window bounds once, takes the exclusive window lock once, reads new `stack_post` rows only when `stackVerified`, and new `hiring_post` rows and failing Hiring feeds only when `hiringVerified`. The Stack posts output for a given shared-record state is byte-identical to today, so EPIC-0005 summary tests pass unchanged (AC 10.4).
  - **No backfill.** The migration does not copy the Operator's EPIC-0005 record into `hiring_feed_verification`. D14 says each user records their own check for this list, the Operator included. The Operator records it once in the Hiring view. If the owner prefers a backfill, it is one `insert … select` in the same migration.
- **Migration (r2):** `NNNN-hiring-posts`, written as pure SQL that imports nothing from the app. Ordering rule (D19, `migrations/index.ts`): `NNNN` is the next free number on `origin/main` when the Phase 3 branch merges. No number is reserved, the later-merging branch renumbers, and a migration that ran on production is never renamed. On `origin/main` `6ce2123` the last migration is `0020-role-relevance` (EPIC-0006 merged). EPIC-0002 A2's `0020-candidate-binding` has not merged and will renumber. Phase 3 therefore expects `0021`, or `0022` if A2 merges first. The migration must:
  - add an entry to `migrationsFor` and its name to `SCHEMA_MARKERS`;
  - call `recordSchemaMarker` as its last statement;
  - update `qa-migration-numbers.spec.ts` (last name, no gap).

  Tables, mirroring 0013 as amended by 0016 and 0017:

  - `hiring_alert_feed`:
    - `candidate_id uuid not null references candidate(id) on delete cascade`, `id uuid`;
    - `url text not null`, with the same pattern and length checks;
    - `label`, `created_at`, `last_read_at`, `last_failure_reason`, `last_failed_at`, with the same checks;
    - `primary key (id)`, `unique (candidate_id, url)`, `unique (candidate_id, id)`;
    - an index on `(candidate_id, created_at, id)`.
  - `hiring_post`:
    - `candidate_id`, `id`, `canonical_url`, `kind`, `title`, `snippet`, `published_at`, `matched_technologies`, `first_seen_at`, with the same checks;
    - `source_feed_id uuid`, with `foreign key (candidate_id, source_feed_id) references hiring_alert_feed(candidate_id, id) on delete set null (source_feed_id)`;
    - `unique (candidate_id, canonical_url)`;
    - list, first-seen and source indexes led by `candidate_id`.
  - `hiring_post_run`: the same columns and outcome check as `stack_post_run`, plus `candidate_id`, and an index on `(candidate_id, started_at)`.
  - `hiring_feed_verification` (r2): as defined in "Hiring feed verification (r2)". No backfill.

  For RLS, enable and force it on all four tables, with one `<table>_candidate` policy. The policy expression is copied from `stack_post`'s Candidate policy as it stands on `main` at merge time. If A2's `0020-candidate-binding` has merged, that includes the binding requirement. Grants come from migrate-and-grant. `down` drops the four tables (development only). No change to `alert_feed`, `stack_post`, `stack_post_run` or `alert_feed_verification`.
- **Tenancy (r2):** the four hiring tables are Candidate data under forced RLS, keyed per `candidate_id` (A1 rule, AC 6.5). `control_state` is a shared read. Hiring code never reads `alert_feed_verification`. Five routes join the cross-Candidate 404 registry. `DELETE` of another Candidate's feed returns the same `204` as an unknown ID (r5-addendum rule). `PUT hiring-feeds/verification` takes no ID, so its registry entry asserts it writes only the caller's row and leaves another Candidate's row and gate unchanged. `apps/api/test/stack-posts-isolation.int-spec.ts` gains hiring cases: two Candidates, list, count, cap, delete, summary, and verification. In the verification case, A records and B is still refused `409`, and B's feeds are not read on A's record.
- **Retention (AC 7.3):** `HiringPostsRepository.applyRetention` deletes only from `hiring_post` and `hiring_post_run`, reusing `RETENTION_DAYS` and `RETENTION_MAX_POSTS`. The Stack posts retention code is untouched. The privacy page's retention list should name Hiring posts. That is a Copywriter and Frontend item, not a schema item.

### Data flow

**1. Hiring links on page load (Phase 1).**

1. The browser loads `/stack-posts?view=hiring&family=fullstack`.
2. It reads `GET /v1/candidate-settings/job-criteria` (existing; `frameworks`, `technologies`, `targetRoleFamilies`) and `GET /v1/stack-posts/hiring-search-inputs`. The server reads the session Candidate's `job_preferences` in a `CandidateTx`, parses the three booleans, calls `hiringHintTerms` and returns `{ hintTerms }`. It writes nothing.
3. The client calls `resolveHiringFamily(targets, "fullstack")` and then `buildHiringSearchGroups(...)`. It renders, per group, the LinkedIn link, the Google link and the query string with a copy button.
4. Changing `family` updates the URL only. The memoized builder reruns locally with no request.
5. The links open in a new tab. Only the Candidate's browser contacts linkedin.com or google.com.

**2. Daily summary with hiring parts (Phases 1 and 3).** The notification sender claims the `daily_summary` row in the Candidate's scope. `StackPostsSummaryReader` opens one `CandidateTx` with bounded timeouts and reads:

1. `job_criteria`: lists and target families.
2. `job_preferences`: hints.
3. It builds the practitioner groups (unchanged) and the hiring groups for the first family from `hiringFamilies`, or marks the AC 4.2 empty case.
4. (r2) Two verifications: the shared Alert feed row (Stack posts parts) and this Candidate's own `hiring_feed_verification` row (Hiring posts part). If both are absent, the post parts are left out.
5. If either exists, it takes the window lock exclusively once and reads, in the same window bounds, new `stack_post` rows and failing Alert feeds when the shared row exists, and new `hiring_post` rows and failing Hiring Alert feeds when the Candidate's own row exists.

`email-content.ts` then renders the blocks with untrusted-text escaping and caps (`untrusted()`). No AI call, no spend, and no network request other than the Gmail send.

**3. Hiring Alert feed registration and scheduled read (Phase 3).**

0. (r2) Once per Candidate: `PUT /v1/stack-posts/hiring-feeds/verification {verifiedOn, verificationBasis}` with CSRF. The field rules run, then the upsert of the caller's own `hiring_feed_verification` row. It returns the Hiring feeds list with `verification` set.
1. `POST /v1/stack-posts/hiring-feeds {url, label}` with CSRF.
2. The service runs the zod checks, then the check that the caller's own Hiring feed verification exists (no fetch if absent), then the count, `duplicate` and `in_other_list` pre-checks (r1), then one `ALERT_FEED_HTTP.get(url, { retries: false })`. The client accepts only `https://www.google.com/alerts/feeds/{d}/{d}`, requests the constant origin plus the parsed path, follows no redirect, and stops at 10 s and 1 MiB.
3. `parseAlertFeed`, then `toStackPosts`: it unwraps `google.com/url?url=` without a request and keeps only LinkedIn `/posts/` and `/pulse/`.
4. One transaction: take the per-Candidate registration advisory lock (r2); re-check the caller's verification, count < 10, no duplicate in `hiring_alert_feed` and absence from `alert_feed` (`in_other_list`); insert the feed and posts; settle `first_seen_at` under the shared window lock.
5. The scheduled read at 02:00, 08:00, 14:00 and 20:00 WAT runs the Stack posts read (Operator scope, unchanged), then `HiringPostsReader.runRead` once per active Candidate in that Candidate's scope (r2): run row; global pause check (never the cost pause); that Candidate's own verification check; one GET per hiring feed with board retries; `recordRead` or `recordFailure`; `applyRetention`; `finishRun`.

### Outbound boundary enforcement

"Eve never requests linkedin.com or Google search, results or redirect pages" (AC 10.3) is enforced in layers. Each layer has a test.

1. **Phase 1 builder (contracts).**
   - Add `no-restricted-globals` (`fetch`, `XMLHttpRequest`, `WebSocket`, `EventSource`) and `no-restricted-imports` (`node:http`, `node:https`, `undici`) for `src/stack-search-links.ts` in `packages/contracts/eslint.config.js`, with an ADR 0012 message.
   - Unit test: stub `globalThis.fetch` to throw, call `buildHiringSearchGroups` across the AC 3.9 cases, and assert the stub was never called.
2. **Web.**
   - Links are plain `<a target="_blank" rel="noopener noreferrer">`. Nothing prefetches them: no `<link rel="prefetch">` and no `fetch`.
   - Page tests run MSW with `onUnhandledRequest: "error"` and assert that every request the Hiring view makes is a `/v1/` path. This covers page load, family switch, copy and paste.
   - The `isLinkedInHost` warning is client-side string parsing only (D7).
3. **API, Phase 3 code.**
   - It lives under `src/stack-posts/`, so the ADR 0012 guard applies with no config change.
   - `stack-posts-lint-guard.spec.ts` gains probes linted as `src/stack-posts/hiring-posts-reader.ts` and `hiring-posts.service.ts`: global `fetch`, `import("node:https")` and an import of `../discovery/sources/board-http.js` are each refused.
   - The "current sources lint clean" test then covers the new files automatically.
4. **Client pattern.** `alert-feed-http.spec.ts` gains `assertAlertFeedUrl` cases that must throw `url_not_allowed` before any I/O:
   - `https://www.google.com/search?q=x`
   - `https://www.google.com/url?url=https://www.linkedin.com/posts/x`
   - `https://www.linkedin.com/posts/x`
   - `https://linkedin.com/feed/`
   - `https://www.google.com/alerts/feeds/1/2?x=1`
   - `https://www.google.com/alerts`

   The client and its pattern are not modified.
5. **Separation.**
   - `stack-posts-separation.spec.ts` widens its pattern to `/stack-posts\/|stack_post|alert_feed|hiring_post|hiring_alert_feed/` for `discovery`, `submission`, `ai`, `job-criteria`, `documents`, `records` and `spend` (AC 10.1).
   - A new case asserts that no `src/stack-posts/hiring-*` file imports `../discovery/`, `../submission/`, `../ai/` or `../spend/`. The Hiring code never calls `ingestPastedLink`; only the browser's paste does.
6. **Integration (OutboundRecorder, existing helper).** One api int spec, `hiring-posts-outbound.int-spec.ts`, covers each step and asserts `outbound.urls` is empty. The fake Google Alerts server runs on loopback through `ALERT_FEED_TEST_ORIGIN`, and its own request log must show only `/alerts/feeds/{d}/{d}` paths. Steps:
   - `hiring-search-inputs`;
   - summary render with hiring links;
   - Hiring feed verification write (r2), and Hiring feed registration with and without the caller's verification;
   - a scheduled read whose fixture entries link to LinkedIn posts, `google.com/url` wrappers and a `google.com/search` link;
   - a paste of a linkedin.com URL;
   - the summary with Hiring posts.

   A host assertion records every MSW-intercepted hostname across the spec and checks it against `{loopback, ATS fixture hosts (paste case only), notification sender stub}`.
7. **No live calls in tests** (AC 10.5): existing MSW and fixture setup. No env var enables a real Google or LinkedIn host.

### Scalability and constraints

- **Feed reads.** Feeds per Candidate go to at most 20 (10 + 10). At 4 runs a day that is ≤ 80 GETs per Candidate per day, from one IP, sequentially. At 50 Candidates that is about 4,000 GETs a day to `www.google.com/alerts/feeds`, and **Google rate limiting (429) is the first bottleneck**. Board retries absorb short bursts. Sustained 429s show as `unexpected_response` per feed. At 10× that load, you would need jittered per-Candidate scheduling or fewer reads, and the permitted-use review would need to be redone.
- **Read run time (r2).** It grows linearly with feeds: worst case 20 feeds × (10 s + retries) per Candidate per run, inside a singleton job. The Hiring read now loops over every active Candidate sequentially, while the Stack posts read stays Operator-only. With 10 Hiring feeds × ~25 s worst case (10 s timeout plus 1 s and 4 s retries) per Candidate, a 6-hour gap between runs fits about 85 Candidates at the worst case. Real reads take well under a second, so the practical limit is far higher. Bounded concurrency is still EPIC-0002 slice C's item; until then the loop is sequential, which also keeps the Google request rate low.
- **Registration lock (r2).** Per Candidate, so registrations of different Candidates no longer serialize on the shared `alert_feed_verification` row in the Hiring route.
- **Summary window lock.** It is installation-wide, so summaries of different Candidates serialize. That is fine at tens of Candidates and is already accepted by EPIC-0005.
- **Hiring links.** 10 groups for one family at the 40-term maximum, rendered client-side. The email grows by ≤ 20 links. Not a load concern.
- **`job_preferences` shape.** It is provisional until EPIC-0002 slice B1 (r1: B1 owns the schema; B2 adds only the criteria keys). If B1 renames the three booleans, `hiringHints()` changes in the same PR, and `hiring-hints.spec.ts` pins the names.

### Hard-to-reverse decisions

1. **Separate Phase 3 tables instead of a `kind` column.** Merging them later means a data migration. Accepted: separation is the product rule (AC 6.1, 7.1, 7.3), and it keeps EPIC-0005 untouched.
2. **The hiring tables are Candidate data under forced RLS.** This is a tenancy commitment. Accepted: it matches A1 and EPIC-0005, so there is nothing new to reverse.
3. **(r2) A per-Candidate Hiring feed verification, separate from the shared EPIC-0005 record.** Merging them later, or moving EPIC-0005 onto per-Candidate rows, needs a data migration. Accepted: D14 requires it, and the table mirrors the EPIC-0005 shape, so if the owner later moves Stack posts onto per-Candidate records (OQ-R2-1), both lists can share one per-Candidate table with a `list` column. That would be a migration in that later epic, not here.
4. **(r2) Hiring reads run for every active Candidate.** This is the first worker job in this module that leaves the Operator-only scope. Reverting means invitees' verified feeds stop being read. Accepted: D12 and D14 give invitees their own Hiring feeds, and `TenantDatabase.eachCandidate` already exists for this.
5. **The cross-list uniqueness rule adds one refusal and (r2) one advisory lock statement to EPIC-0005 registration.** Removing it later is easy. Data registered under the rule is never in both lists, so nothing needs cleanup either way.

The phrase table, group size and hint derivation are constants and stay easy to change.

### What this design defers

- Editable role phrases, seniority exclusion terms, curly-apostrophe variants (one-line change), and links for every family in email (PRD backlog).
- Recording which Hiring post produced a pasted posting. No column or join table.
- Hide, save and read state on Hiring posts.
- (r2) Concurrency of the read job. The Hiring read loops over Candidates sequentially (r2). Bounded parallel fan-out, and moving the Stack posts read off the Operator-only scope, belong to EPIC-0002 slice C.
- (r2) A route to clear a Hiring feed verification. EPIC-0005 has none either.
- (r2) Any change to EPIC-0005's shared, Operator-written Alert feed verification (OQ-R2-1).
- A server-side Role family label map. Email keeps its own copy map until a shared one exists.
- A second ADR. ADR 0012 already covers the new files by directory, and the allowlist does not change.

### Spec alignment notes (non-blocking)

- **SA-1 (fact, r1).** Hiring links use groups of 4 technologies (D4). Twenty Frameworks plus twenty Technologies give 10 hiring groups, so up to 10 rows of LinkedIn and Google links for one family on the page and in the daily summary. Practitioner links keep groups of 8, so 5 groups. AC 3.9's "(5 groups)", PRD Decision 2's "at most 5" and the backlog's "45 link rows" are superseded for hiring links. Gherkin and QA assert 10.
- **SA-2 (Copywriter).** Phase 2 ships first, so the AC 1.4 statement needs a variant for a Hiring view with no links yet. AC 1.2 says unshipped sections show nothing.
- **SA-3 (Copywriter, Frontend).** The `in_other_list` refusal needs copy in both lists, and the privacy retention section should name Hiring posts (Phase 3).
- **SA-4 (resolved, r1).** Phase 1 reads `remoteAccepted`, `relocationAccepted` and `sponsorshipNeededForRelocation` from `job_preferences.values`, as written by `0018-owner-preferences.ts` on `origin/main`. Open dependency: EPIC-0002 slice B1 may rename them (see "Job Preferences fields read by Phase 1 (r1)").
- ~~**SA-5 (Frontend, r1).**~~ Withdrawn (r2). There is no `canRecordVerification`. Every Candidate sees Record or Update for their own Hiring feed verification in the Hiring view. Stack posts keeps its current record button for every Candidate, with 404 for non-Operators on save (EPIC-0005, unchanged; see OQ-R2-1).
- **SA-6 (r2, PRD, Copywriter, Designer, Gherkin).** "Verification" in the Hiring view now means the Candidate's own Hiring feed verification. Copy must not say it is shared with Stack posts, must not refer to "the person who runs your Eve", and the Hiring view now has a Record and Update dialog. See "Downstream revisions required (r2)".

### Public routes changed

**no.** The Hiring view is a query-parameter view of the signed-in `/stack-posts` route, rendered client-side behind `RequireSession`. No public route is added or changed. The new `/v1/stack-posts/*` API routes are session-only.

### Cost reporting

Mode: `reporting_only`.

- Estimate: **Estimate unavailable**. No model pricing or token telemetry is available in this environment.
- Actual: **Actual cost unavailable**.
- Shipped feature: Phases 1 and 3 have zero AI spend. Phase 2 spends only what an existing pasted-link evaluation spends.

### TL;DR for downstream agents

EPIC-0007 ships in three slices: Phase 2, then Phase 1 after EPIC-0006 merges, then Phase 3.

- **Phase 2** is web only. It adds a `?view=hiring` frame on `/stack-posts`, plus a `CheckThisJobForm` in `features/paste-job-link` that posts unchanged to `POST /v1/job-postings/links`, with a client-side linkedin.com warning.
- **Phase 1** adds `buildHiringSearchGroups` and its constants to `packages/contracts/src/stack-search-links.ts`, leaving `buildStackSearchGroups` byte-identical.
  - Each query has four clauses: hiring, role phrases of one family, technologies, hints.
  - Technologies are in **groups of 4** (D4: 8 exceeded 32 words in measurement). There are 10 groups at the 40-term maximum.
  - A read-only `GET /v1/stack-posts/hiring-search-inputs` returns the hint terms derived from `job_preferences`.
  - The daily summary adds hiring links for the first target family.
- **Phase 3** adds Hiring Alert feeds and Hiring posts in `src/stack-posts/hiring-*` files.
  - (r2) Four new Candidate tables under forced RLS, including `hiring_feed_verification` (one row per Candidate), in migration `NNNN-hiring-posts` (expect `0021`), numbered next-free at merge (D19). No backfill.
  - Its own cap of 10, cross-list URL refusal (`400 url/in_other_list`, distinct from `duplicate`) and its own retention.
  - (r2, D12, D14) Each Candidate records their own permitted-use check with `PUT /v1/stack-posts/hiring-feeds/verification` (CSRF, the EPIC-0005 request schema, upsert, no delete, no role check). Registration answers `409 alert_feeds_not_verified` until the caller has one. Order: 409, `limit_reached`, `duplicate`, `in_other_list`, fetch.
  - (r2) `GET hiring-feeds` returns `{ verification: { verifiedOn, verificationBasis, updatedAt } | null, feeds, limit }` for the caller. `canRecordVerification` is removed. `GET hiring-posts` returns `totalCount` and `totalPages` like the Stack posts list. The session contract is unchanged.
  - (r2) The scheduled read runs inside the existing job after the Stack posts read, once per active Candidate in their own scope, reading only Candidates with their own verification, through the one ADR 0012 client.
  - EPIC-0005's shared, Operator-written Alert feed verification is unchanged (OQ-R2-1).

Rules for each role:

- **Backend:** never touch EPIC-0005 tables or the `alert-feed-http.ts` allowlist, and keep every Phase 3 file inside `src/stack-posts/` so the lint guard applies. The only EPIC-0005 code changes are the `in_other_list` refusal, (r2) the per-Candidate advisory lock at the start of the Stack posts locked insert, and (r2) the split verification gate in `StackPostsSummaryReader`. Hiring code never reads `alert_feed_verification` and never calls `isOperator()`.
- **DevOps:** there is nothing new to deploy: no env var, queue, cron or host. The only infra-visible change is one migration whose number is assigned at merge time. (r2) The read job's run time now grows with the number of active Candidates who have Hiring feeds.
- **Security:** verify the outbound layers (contracts lint and stub test, MSW strictness, guard probes, pattern cases, separation spec, OutboundRecorder host assertion). Also verify the new routes in the cross-Candidate 404 registry and that the hiring table policies copy the current `stack_post` Candidate policy. (r2) `PUT hiring-feeds/verification` writes only the caller's row, under RLS with no ID parameter. One Candidate's record never enables another's registration or reads. The basis is returned only to its author and never logged. The EPIC-0005 verification write stays Operator-only.

### Open questions (r2)

- **OQ-R2-1 (owner): EPIC-0005's shared Operator verification versus D12.** EPIC-0005 practitioner Alert feeds still use one installation record that only the Operator writes (`alert_feed_verification`, A1 r5 K6). Invitees get `404` when they try to record it, and their Stack posts Alert feeds are blocked or enabled by the Operator's choice. D12 says "There is no operator to validate anything", which conflicts with this. D14 covers Hiring Alert feeds only, so this revision leaves EPIC-0005 unchanged. Options: (a) keep EPIC-0005 as built (Operator-written record) and accept the inconsistency; (b) open a follow-up to move Stack posts onto per-Candidate records, reusing this table's shape (likely `hiring_feed_verification` becomes `feed_verification` with a `list` column, or a sibling `alert_feed_candidate_verification`). Recommended: (b) as a separate follow-up. It needs no EPIC-0007 change, and EPIC-0007 code does not depend on the answer.
- **OQ-R2-2 (owner, non-blocking): backfill.** Should the migration copy the Operator's existing EPIC-0005 record into the Operator's `hiring_feed_verification` row? Recommended: no. D14 says each user records their own check for this list, and the Operator records it once in the Hiring view.

### Downstream revisions required (r2)

Each document below needs an r-suffixed revision before the Phase 3 build. Phases 1 and 2 are unaffected.

| Document | Sections to revise | Change |
|---|---|---|
| `prd.r1.md` → `prd.r2.md` | "Context" bullet on A1 tenancy (line 26); Goals Phase 3 bullet; AC **6.3**; AC **7.5** (first empty state); AC **9.1** ("When the verification exists"); Phase ordering "Phase 3" bullet; Decisions made **9**; Assumptions; Risks "Permitted use is unconfirmed"; Open question **1** recommended answer; Orchestrator notes Copywriter list (verification-missing explanation); TL;DR Phase 3 sentences | AC 6.3: each Candidate records their own permitted-use check (date and basis) in the Hiring view before adding Hiring Alert feeds; registration and reads for that Candidate need their own record; nobody else's record counts; EPIC-0005 stays shared. Decision 9 is replaced by D14. Add a story or AC for recording and updating the check. |
| `api-contract.md` → `api-contract.r1.md` | Phase 3 "Contract additions"; `GET /v1/stack-posts/hiring-feeds` (example, field notes, consistency, tenancy); new section `PUT /v1/stack-posts/hiring-feeds/verification`; `POST /v1/stack-posts/hiring-feeds` check-order table rows 4 and 9, the 409 message and the concurrency note; "Change to `POST /v1/stack-posts/alert-feeds`" (advisory lock); "Behaviour without an endpoint" (scheduled read per Candidate); Daily summary Phase 3 (per-Candidate gate); Migration (fourth table, `0021`, no backfill); Authorization summary (new row; `POST` row "after the caller's own verification"; drop the `canRecordVerification` sentence); Backend risks; Contract version; Changelog; Gherkin responsibility map (HAF verification rows); TL;DR | Remove `hiringFeedsVerificationSchema` and `canRecordVerification`; `verification: alertFeedVerificationSchema.nullable()`; add `HIRING_FEED_VERIFICATION_PATH`. The 409 message may stay byte-identical ("Record the permitted-use verification for Google Alerts feeds before registering a feed."). |
| `design-spec.r1.md` → `design-spec.r2.md` | Prerequisites (line 32); **H6** steps 3 and 4 (no-record panel now offers Record; verified line offers Update); new flow for the Hiring verification dialog (reuse EPIC-0005 F3 `VerifyAlertSourceDialog`, parametrised by list); **H7** step 7 first empty state; Most common failure paths; **B3** reading order and the three wireframes (remove the "other Candidate" and "Operator" variants, add "no record" with a Record button and "verified" with Update); Screen and component inventory (verification-missing panel, dialog reuse); Feedback matrix rows 617 and 618 (one "not recorded" row, plus save success and failure rows for the dialog); Status map row 652; Copy slots (C-HP-VERIFY-*); Display rules line 664; TL;DR | Every Candidate sees their own Record or Update action. No Operator or invitee split. |
| `copy-deck.r1.md` → `copy-deck.r2.md` | Intro bullets (C-HP-VERIFY-MISSING-BODY-OPERATOR note); Glossary rows "permitted use" (now the Candidate's own record for Hiring Alert feeds) and "the person who runs your Eve" (no longer used in the Hiring view); Hiring Alert feeds table: **C-HP-VERIFY-MISSING-TITLE**, **-BODY**, **-BODY-OPERATOR** (remove), **-ACTION** (now opens the dialog, e.g. "Record permitted use"), **C-HP-VERIFY-DONE** (drop "shared with Stack posts"), new Update button and dialog title, help, success toast and network-error slots for the Hiring view; Hiring posts table **C-HP-POSTS-EMPTY-UNVERIFIED-TITLE/-BODY**; Accessibility text "Verification states"; Conflicts; TL;DR | No copy may imply someone else validates the Candidate's feeds (D12). |
| `gherkin/hiring-alert-feeds.feature` (r2) | Header comments lines 2 to 3, 12 to 18; check-order Outline rows ("no Alert feed verification is recorded" → "she has not recorded her Hiring feed verification"); every `Given the Alert feed verification is recorded` in Hiring scenarios → her own record; section "Verification gate (AC 6.3, D2)": rewrite HAF:254, :264, :275, :289, :299, the not-verified registration and read scenarios, "The one shared verification record enables both…" (replace with: A's record enables only A), "A non-Operator Candidate cannot record the verification from the Hiring view" (replace with: any Candidate records and updates their own), "The Hiring view adds no second verification record" (replace with: a per-Candidate record separate from the EPIC-0005 one); add scenarios for the PUT field errors, future date, CSRF, upsert last-write-wins, and cross-Candidate isolation of the record and of the read gate. The Stack posts check-order Outline keeps the shared record. | |
| `gherkin/hiring-posts.feature` | Background line 24; "No verification yet" (line 353); the exactly-one-empty-state scenario (line 384) | Per-Candidate record. |
| `gherkin/daily-summary-hiring.feature` | Every Phase 3 `Given … the Alert feed verification is recorded`; "Without the verification the "Hiring posts" part is left out" (216); "Without the verification the plain-text line…" (264); add: the Hiring posts part follows the summary Candidate's own record, independent of the shared Stack posts record | |
| `gherkin/outbound-and-separation.feature` | Givens at lines 23, 47, 71, 78, 98, 143 | Name the Candidate's own Hiring feed verification. |
| `gherkin/README.md` | Point 5 (`canRecordVerification`); feature table row for `hiring-alert-feeds.feature`; copy slot table (C-HP-FEEDS-NOVERIFY) | |

Also affected, for the owning roles after the documents above: `backend-spec.md` (HAF rows 184 to 192, line 17), `threat-model.md` (P3-4 lock, P3-5, P3-6 and the authorization review line 114) and `frontend-spec.md` Phase 3 when written. `test-plan*.md` are Phase 1 and 2 and need no change.

### Blockers (r2)

- BLOCKER[product-manager]: `prd.r1.md` AC 6.3, Decision 9 and Open question 1 still describe one shared Operator-written verification. They need `prd.r2.md` per D14 before the Phase 3 contract.
- BLOCKER[backend-engineer]: `api-contract.md` Phase 3 still has `canRecordVerification`, the date-only verification and the shared-row lock. It needs `api-contract.r1.md` from this revision.
- BLOCKER[designer]: H6, B3, the feedback matrix and the copy slots split Operator and invitee and offer no Record action in the Hiring view.
- BLOCKER[copywriter]: C-HP-VERIFY-* and C-HP-POSTS-EMPTY-UNVERIFIED-* name a third party or a shared record. New dialog slots are needed for the Hiring view.
- BLOCKER[gherkin]: `hiring-alert-feeds.feature` verification-gate scenarios, and the verification Givens in `hiring-posts`, `daily-summary-hiring` and `outbound-and-separation`, assume the shared record.

None of these blocks Phase 1 or Phase 2.
