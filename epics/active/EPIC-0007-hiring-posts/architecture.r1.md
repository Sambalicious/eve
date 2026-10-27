# EPIC-0007 Hiring posts: architecture (r1)

Inputs: `prd.md` (approved, D1), `owner-decisions.md` (D1 to D9, binding) and `design-spec.md`. Code facts were read from `origin/main` at `c01f56b` with `git show`, and from `epic-0006/role-relevance` at `b6d57e9` for the 13 Role family keys. Local `main` (`b17e786`) is behind `origin/main` and was not used.

## r1 changes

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
2. **Adding a second feed list next to EPIC-0005 without touching it.** Hiring Alert feeds and Hiring posts need their own cap, de-duplication, retention, summary window and list. They must still share the verification record, the read schedule, the HTTP client, the parser and the target rule, and the practitioner tables, queries and tests must not change.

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
    JOB["stack-posts.read cron 02,08,14,20 WAT<br/>runs SR then HR (P3)"]
  end
  subgraph PG["Postgres (forced RLS per Candidate)"]
    JC[(job_criteria: lists, target families)]
    JP[(job_preferences: remote/relocation/sponsorship)]
    AFV[(alert_feed_verification: shared, Operator writes)]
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
  SPC --> JC & JP & AFV & HF
  SR --> AF
  HR --> HF
  SUM --> JC & JP & AFV & AF & HF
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
| Operator-only link (r1) | `canRecordVerification: boolean` on the Hiring feeds list response, from the existing `StackPostsRepository.isOperator()`. No session or `/me` change. | `GET /v1/session` on `main` returns `{ csrfToken }` only and no `/me` exists. Per-feature server flags are the pattern on `main` (`NotificationStatusService` gates `accessRequests` the same way). Named for the capability, so EPIC-0002's later `isOperator` on `/me` can replace it without a UI rule change. The write route stays guarded server-side; the flag only hides a link. | Easy |
| Phase 1 data to the web | New `GET /v1/stack-posts/hiring-search-inputs` → `{ hintTerms }`. Target families come from the existing `GET` Job criteria response (EPIC-0006 adds `targetRoleFamilies`). | No preferences endpoint exists on `main`. One read-only route. The family switch makes no request (AC 2.2). | Easy |
| Sync vs async | Phase 1 and 2 synchronous HTTP. Phase 3 reads run inside the existing `stack-posts.read` pg-boss job, after the Stack posts read, with separate try/catch and run rows. | Same fixed read times (AC 6.4). No second queue or cron. A failure in one list never stops the other. | Easy |
| Auth / tenancy | Existing Google session, CSRF on writes, `TenantDatabase` `CandidateTx`, forced RLS. Verification stays shared and writable by the Operator only (A1 r5 K6). | Matches EPIC-0002 A1 and EPIC-0005. | Hard (RLS model is inherited, not new) |
| Cross-list feed uniqueness | Checked inside the registration transaction while it holds `alert_feed_verification FOR UPDATE`. Both lists' registrations already take that lock, so the check is race-free. | No cross-table constraint is needed. | Easy |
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
  - `hiring-posts.controller.ts`: `GET` and `POST hiring-feeds`, `DELETE hiring-feeds/:id`, `GET hiring-posts?page=`.
  - `hiring-posts.service.ts`: the same validation path as `StackPostsService`. It reuses `registerAlertFeedRequestSchema`, `field-errors.ts` and the registration fetch through `ALERT_FEED_HTTP` with `retries: false`.
  - `hiring-posts.repository.ts`: the only writer of the three hiring tables. It mirrors the `StackPostsRepository` methods, but its count limit is `HIRING_ALERT_FEED_LIMIT` and its tables are the hiring ones.
  - `hiring-posts-reader.ts`: the same algorithm as `StackPostsReader`, reusing `parseAlertFeed`, `toStackPosts` (the AC 7.1 target rule, unchanged, so `/posts/` and `/pulse/` are kept) and `safeErrorSummary`.
  - Worker: `stack-posts-jobs.ts` runs `reader.runRead()` and then `hiringReader.runRead()`, each in its own try/catch, in the same scope loop the Stack posts read uses. That loop is the Operator scope today; after EPIC-0002 slice C it is per Candidate, and the hiring read follows whatever that loop does.
  - `StackPostsSummaryReader`: when verified, also returns `hiringPosts`, `hiringNewCount` and `failingHiringFeeds`, read under the same exclusive window lock.
  - `email-content.ts`: the "Hiring posts" part and a separate plain-text count (AC 9).
  - Web:
    - `features/manage-alert-feeds` is parameterized with a `list: "stack" | "hiring"` choice. It selects the repository functions, limit and copy, and the Stack defaults keep current tests unchanged.
    - `components/stack-post-list` gets an optional "not checked" label slot and a per-row "Check this job" slot that renders `CheckThisJobForm` empty (AC 8.1).
    - `entities/stack-post` gets hiring queries.
- **Cross-list refusal (AC 6.1):** inside each registration transaction, after `alert_feed_verification FOR UPDATE`, check whether the URL is in the other list's table for this Candidate. If so, refuse with the new problem `in_other_list`. This adds one refusal case to EPIC-0005 registration. It is observable only when the same URL is already a Hiring Alert feed, so existing Stack posts tests pass unchanged.
- **Ingestion off until verification (D2):**
  - Registration refuses with `409 alert_feeds_not_verified` and makes no fetch.
  - `HiringPostsReader.runRead` records `skipped_unverified` before reading any feed.
  - Both read the one shared `alert_feed_verification` row. No second record and no new flag.
  - Code can merge and deploy while it reads nothing in production.
- **Contract additions** (`stack-posts.ts`, next minor at merge):
  - `HIRING_ALERT_FEEDS_PATH = "/v1/stack-posts/hiring-feeds"`, `HIRING_POSTS_PATH = "/v1/stack-posts/hiring-posts"`, `HIRING_ALERT_FEED_LIMIT = 10` (D5).
  - `hiringAlertFeedsResponseSchema` (r1, replaces "same shape as `alertFeedsResponseSchema`"): see "Phase 3 contract fields (r1)" below.
  - Registration reuses `registerAlertFeedRequestSchema` and the `registerAlertFeedResponseSchema` shape.
  - `hiringPostsResponseSchema` (r1): `items` reuse `stackPostSchema`; plus `page`, `pageSize`, `totalCount`, `totalPages`, matching `stackPostsResponseSchema`.
  - `stackPostsFieldProblemSchema` gains `"in_other_list"`. The web names the other list from which endpoint answered.
  - Every route needs the session; writes need CSRF; the verification route is unchanged and still Operator-only.

- **Phase 3 contract fields (r1).** These close the Designer's blocker. All go in `packages/contracts/src/stack-posts.ts` at the Phase 3 minor version.

  ```ts
  /** r1 (a): the shared record as the Hiring view needs it. Date only: the Hiring view never edits or shows the basis. */
  export const hiringFeedsVerificationSchema = z.object({ verifiedOn: z.string().regex(isoDate) }).strict()

  export const hiringAlertFeedsResponseSchema = z
    .object({
      /** r1 (a): null until the Operator records the shared verification (AC 6.3, D2). */
      verification: hiringFeedsVerificationSchema.nullable(),
      /** r1 (b): true only for the Operator. Shows the "Record it under Stack posts" link. Never grants a write. */
      canRecordVerification: z.boolean(),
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

  - **(a)** The service reads `verificationIn(trx)` and `isOperator()` in the same `CandidateTx` as the feed list, so one response is consistent. The date is a calendar date; the web formats it in WAT for `C-HP-VERIFY-DONE`. The Stack posts response keeps its full `alertFeedVerificationSchema`; only the Operator edits there.
  - **(b)** `canRecordVerification` is `candidate.role = 'operator'` for the session Candidate. It is true whether or not a record exists. The web shows `C-HP-VERIFY-MISSING-ACTION` only when `verification === null && canRecordVerification`. A non-Operator's response is otherwise identical, so the flag leaks only the caller's own role. A cross-Candidate test asserts a non-Operator sees `false` and the Operator `true`. The flag is not added to `GET /v1/session` or to the Stack posts list: the Stack posts page already shows the record action to everyone and gets 404 on save, and changing that is out of scope (EPIC-0005 behaviour, AC 10.4).
  - **(c)** `totalCount` counts the session Candidate's `hiring_post` rows; `totalPages = ceil(totalCount / 50)`. A `?page=` past the last page returns an empty `items` with the true totals, as `GET /v1/stack-posts` does. `?page=` uses `STACK_POSTS_PAGE_PATTERN` and the `page` field error.
  - **(d)** Refusal codes on `POST /v1/stack-posts/hiring-feeds`, in check order: `409 alert_feeds_not_verified`; `400 url/limit_reached`; `400 url/duplicate` (already a Hiring Alert feed); `400 url/in_other_list` (already a Stack posts Alert feed); then the fetch refusals. `POST /v1/stack-posts/alert-feeds` gains `in_other_list` after its own `duplicate` check. Both checks run again inside the locked insert and the insert returns the same code. The repository adds `feedUrlExistsInOtherList(url)` to each side; the existing `feedUrlExists` is unchanged.
- **Migration:** `NNNN-hiring-posts`, written as pure SQL that imports nothing from the app. Ordering rule (D19, `migrations/index.ts`): `NNNN` is the next free number on `origin/main` when the Phase 3 branch merges. No number is reserved, the later-merging branch renumbers, and a migration that ran on production is never renamed. At the time of writing, `main` ends at `0019-candidate-posting`. `epic-0006/role-relevance` adds `0020-role-relevance` and `epic-0002/slice-a2` adds `0020-candidate-binding`; one of those will renumber. Phase 3 therefore expects `0021` or `0022`. The migration must:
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

  For RLS, enable and force it on all three tables, with one `<table>_candidate` policy. The policy expression is copied from `stack_post`'s Candidate policy as it stands on `main` at merge time. If A2's `0020-candidate-binding` has merged, that includes the binding requirement. Grants come from migrate-and-grant. `down` drops the three tables (development only).
- **Tenancy:** the three hiring tables are Candidate data under forced RLS, keyed per `(candidate_id, …)` (A1 rule, AC 6.5). `alert_feed_verification` and `control_state` are shared reads only. Four routes join the cross-Candidate 404 registry; `DELETE` of another Candidate's feed returns the same `204` as an unknown ID (r5-addendum rule). `apps/api/test/stack-posts-isolation.int-spec.ts` gains hiring cases: two Candidates, list, count, cap, delete, summary.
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
4. The shared verification row. If it is absent, the post parts are left out.
5. If verified, it takes the window lock exclusively and reads new `stack_post` rows and then new `hiring_post` rows in the same window bounds, plus the failing feeds of both lists.

`email-content.ts` then renders the blocks with untrusted-text escaping and caps (`untrusted()`). No AI call, no spend, and no network request other than the Gmail send.

**3. Hiring Alert feed registration and scheduled read (Phase 3).**

1. `POST /v1/stack-posts/hiring-feeds {url, label}` with CSRF.
2. The service runs the zod checks, then the verification exists check (no fetch if absent), then the count, `duplicate` and `in_other_list` pre-checks (r1), then one `ALERT_FEED_HTTP.get(url, { retries: false })`. The client accepts only `https://www.google.com/alerts/feeds/{d}/{d}`, requests the constant origin plus the parsed path, follows no redirect, and stops at 10 s and 1 MiB.
3. `parseAlertFeed`, then `toStackPosts`: it unwraps `google.com/url?url=` without a request and keeps only LinkedIn `/posts/` and `/pulse/`.
4. One transaction: lock the verification row `FOR UPDATE`; re-check verification, count < 10, no duplicate in `hiring_alert_feed` and absence from `alert_feed` (`in_other_list`); insert the feed and posts; settle `first_seen_at` under the shared window lock.
5. The scheduled read at 02:00, 08:00, 14:00 and 20:00 WAT runs the Stack posts read, then `HiringPostsReader.runRead`: run row; global pause check (never the cost pause); verification check; one GET per hiring feed with board retries; `recordRead` or `recordFailure`; `applyRetention`; `finishRun`.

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
   - Hiring feed registration with and without verification;
   - a scheduled read whose fixture entries link to LinkedIn posts, `google.com/url` wrappers and a `google.com/search` link;
   - a paste of a linkedin.com URL;
   - the summary with Hiring posts.

   A host assertion records every MSW-intercepted hostname across the spec and checks it against `{loopback, ATS fixture hosts (paste case only), notification sender stub}`.
7. **No live calls in tests** (AC 10.5): existing MSW and fixture setup. No env var enables a real Google or LinkedIn host.

### Scalability and constraints

- **Feed reads.** Feeds per Candidate go to at most 20 (10 + 10). At 4 runs a day that is ≤ 80 GETs per Candidate per day, from one IP, sequentially. At 50 Candidates that is about 4,000 GETs a day to `www.google.com/alerts/feeds`, and **Google rate limiting (429) is the first bottleneck**. Board retries absorb short bursts. Sustained 429s show as `unexpected_response` per feed. At 10× that load, you would need jittered per-Candidate scheduling or fewer reads, and the permitted-use review would need to be redone.
- **Read run time.** It grows linearly with feeds: worst case 20 feeds × (10 s + retries) per Candidate per run, inside a singleton job. Slice C's per-Candidate fan-out is where concurrency must be bounded. That is a DevOps item for EPIC-0002 C, and nothing changes here.
- **Summary window lock.** It is installation-wide, so summaries of different Candidates serialize. That is fine at tens of Candidates and is already accepted by EPIC-0005.
- **Hiring links.** 10 groups for one family at the 40-term maximum, rendered client-side. The email grows by ≤ 20 links. Not a load concern.
- **`job_preferences` shape.** It is provisional until EPIC-0002 slice B1 (r1: B1 owns the schema; B2 adds only the criteria keys). If B1 renames the three booleans, `hiringHints()` changes in the same PR, and `hiring-hints.spec.ts` pins the names.

### Hard-to-reverse decisions

1. **Separate Phase 3 tables instead of a `kind` column.** Merging them later means a data migration. Accepted: separation is the product rule (AC 6.1, 7.1, 7.3), and it keeps EPIC-0005 untouched.
2. **The hiring tables are Candidate data under forced RLS.** This is a tenancy commitment. Accepted: it matches A1 and EPIC-0005, so there is nothing new to reverse.
3. **One shared verification record for both lists.** Splitting it later would need a migration and a second Operator flow. Accepted: the same service and terms apply (PRD Decision 9).
4. **The cross-list uniqueness rule adds one refusal to EPIC-0005 registration.** Removing it later is easy. Data registered under the rule is never in both lists, so nothing needs cleanup either way.

The phrase table, group size and hint derivation are constants and stay easy to change.

### What this design defers

- Editable role phrases, seniority exclusion terms, curly-apostrophe variants (one-line change), and links for every family in email (PRD backlog).
- Recording which Hiring post produced a pasted posting. No column or join table.
- Hide, save and read state on Hiring posts.
- Per-Candidate fan-out and concurrency of the read job. That belongs to EPIC-0002 slice C; the Hiring read rides on whatever loop the Stack posts read uses.
- A server-side Role family label map. Email keeps its own copy map until a shared one exists.
- A second ADR. ADR 0012 already covers the new files by directory, and the allowlist does not change.

### Spec alignment notes (non-blocking)

- **SA-1 (fact, r1).** Hiring links use groups of 4 technologies (D4). Twenty Frameworks plus twenty Technologies give 10 hiring groups, so up to 10 rows of LinkedIn and Google links for one family on the page and in the daily summary. Practitioner links keep groups of 8, so 5 groups. AC 3.9's "(5 groups)", PRD Decision 2's "at most 5" and the backlog's "45 link rows" are superseded for hiring links. Gherkin and QA assert 10.
- **SA-2 (Copywriter).** Phase 2 ships first, so the AC 1.4 statement needs a variant for a Hiring view with no links yet. AC 1.2 says unshipped sections show nothing.
- **SA-3 (Copywriter, Frontend).** The `in_other_list` refusal needs copy in both lists, and the privacy retention section should name Hiring posts (Phase 3).
- **SA-4 (resolved, r1).** Phase 1 reads `remoteAccepted`, `relocationAccepted` and `sponsorshipNeededForRelocation` from `job_preferences.values`, as written by `0018-owner-preferences.ts` on `origin/main`. Open dependency: EPIC-0002 slice B1 may rename them (see "Job Preferences fields read by Phase 1 (r1)").
- **SA-5 (Frontend, r1).** The Hiring view takes the Operator-only link rule from `canRecordVerification` on the Hiring feeds response, not from the session. Stack posts keeps its current record button for every Candidate (EPIC-0005, unchanged).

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
  - Three new Candidate tables under forced RLS, in migration `NNNN-hiring-posts`, numbered next-free at merge (D19).
  - Its own cap of 10, cross-list URL refusal (`400 url/in_other_list`, distinct from `duplicate`) and its own retention.
  - It shares the Operator-only verification and reads nothing until that verification exists.
  - (r1) `GET hiring-feeds` returns `verification: { verifiedOn } | null` and `canRecordVerification` (Operator only). `GET hiring-posts` returns `totalCount` and `totalPages` like the Stack posts list. The session contract is unchanged.
  - The scheduled read runs inside the existing job after the Stack posts read, through the one ADR 0012 client.

Rules for each role:

- **Backend:** never touch EPIC-0005 tables, queries or the `alert-feed-http.ts` allowlist, and keep every Phase 3 file inside `src/stack-posts/` so the lint guard applies.
- **DevOps:** there is nothing new to deploy: no env var, queue, cron or host. The only infra-visible change is one migration whose number is assigned at merge time.
- **Security:** verify the outbound layers (contracts lint and stub test, MSW strictness, guard probes, pattern cases, separation spec, OutboundRecorder host assertion). Also verify the new routes in the cross-Candidate 404 registry and that the hiring table policies copy the current `stack_post` Candidate policy. (r1) `canRecordVerification` only hides a link; the verification write stays guarded server-side by `isOperator()`.
