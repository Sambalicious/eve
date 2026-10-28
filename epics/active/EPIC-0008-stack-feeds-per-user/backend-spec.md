# EPIC-0008 Backend spec: Stack posts Alert feeds per Candidate (contract task)

Task: `contract`. Author: Backend Engineer session (not QA or review). No implementation code was written. Branch `feat/epic-0008-stack-feeds-per-user`, base `8d01aba` (merge of `origin/main` `d5dbf1b`). The API contract handoff is `api-contract.md` (sha256 `4c1be416b44e`, before this file's commit), v1.21.0.

## TL;DR

The contract is final for Frontend, DevOps, Security and QA. v1.21.0 changes behaviour, not schemas:

- `PUT /v1/stack-posts/alert-feeds/verification`: same strict body, same field errors, same `200 AlertFeedsResponse`; no role check; upserts the caller's own row in the new `alert_feed_candidate_verification`; never `404`.
- `GET /v1/stack-posts/alert-feeds`: `verification` is the caller's own row or `null`; `feeds` may be non-empty while `null` (legacy invitee feeds).
- `POST /v1/stack-posts/alert-feeds`: check order unchanged, step 4 reads the caller's own row (409 `alert_feeds_not_verified`, message unchanged); the locked re-check keeps only the per-Candidate advisory lock and drops `alert_feed_verification FOR UPDATE`.
- Worker: Stack posts read per active Candidate (`eachCandidate`, own scope, own try/catch, `"not_active"`/`"failed"` entries), then the unchanged Hiring loop; only a whole-loop failure is rethrown.
- Summary: Stack posts parts gated on the summary Candidate's own row; `verified` field name kept.
- Migration `0022-alert-feed-candidate-verification`: table mirrors `hiring_feed_verification` (forced RLS, policy copied from 0021); copies the legacy row to the Operator only when exactly one Operator and one legacy row exist; legacy table kept, unread, removed from the Kysely type.
- Registry: three `cross-candidate.cases.ts` entries replaced (exact text in the contract).
- Gherkin map: 173 scenarios; Backend 127, Frontend 19, Both 27. Test columns are `pending`.
- Blocker: `BLOCKER[gherkin]` G-1, two scenarios expect `unauthenticated` where the guard answers `session_expired`.
- New provisional decisions BE-1 to BE-8 appended to `overnight-decisions.md`.

## Technology choices

Unchanged from the existing API. Nothing new is introduced.

| Layer | Choice | Rationale |
|---|---|---|
| Language | TypeScript (strict) | Existing monorepo. |
| Framework | NestJS on Fastify | Existing `apps/api`. |
| Database | PostgreSQL, forced RLS | Single store; ADR 0009 tenancy. |
| Query builder | Kysely; raw `sql` in migrations | Existing; migrations stay pure SQL. |
| Authentication | Session cookie + CSRF header, global `AuthGuard` | Existing (ADR 0010); no new auth surface. |
| Caching | None (`no-store`) | Basis is private; responses are small. |
| Background jobs | pg-boss singleton queue `stack-posts.read` | Existing; duplicate-fire guard already in place. |
| Hosting | Docker Compose, migrate-first | Existing deploy order is the overlap control. |
| Testing | Vitest, Supertest, real Postgres (`*.int-spec.ts`) | Existing suites; rewrites listed in architecture "Tests to change". |

## Data model

**`alert_feed_candidate_verification`** (new, Candidate data):

| Column | Type | Constraints |
|---|---|---|
| `candidate_id` | uuid | primary key; FK `candidate(id)` `on delete cascade` |
| `verified_on` | date | not null |
| `verification_basis` | text | not null; `char_length` between 1 and 500 |
| `updated_at` | timestamptz | not null; no default (server clock writes it) |

Forced RLS, one policy `alert_feed_candidate_verification_candidate` (`using` and `with check` on `eve.candidate_id`). No soft delete; no delete route. Small table (at most one row per Candidate); nothing expensive to add later.

**`alert_feed_verification`** (legacy, `singleton boolean` key): unchanged rows and grants, unread and unwritten by app code, removed from the Kysely `Database` type. Dropped in a later release.

## Backend architecture overview

A request enters through Fastify, passes the global `AuthGuard` (session, then CSRF for writes), and reaches `StackPostsController`. The controller validates the body (all field errors at once, then the strict zod schema) and calls `StackPostsService`. The service holds the business rules (WAT `future_date`, registration check order, the one outbound fetch). `StackPostsRepository` is the only writer of Stack posts tables; every method runs in a `CandidateTx` that sets `eve.candidate_id` to the session Candidate, so RLS and the explicit `candidate_id` filter both apply.

The one new read helper is `ownStackRecordIn(trx, candidateId)`. It replaces `verificationIn(trx)` (the legacy-row read) at every call site: `GET alert-feeds`, the PUT read-back, the registration pre-check and locked re-check, `StackPostsReader` and the summary.

The background job is the existing `stack-posts.read` cron (02/08/14/20 WAT). It now loops over every Candidate for Stack posts exactly as it already does for Hiring, then runs the Hiring loop. Each Candidate's read is isolated in scope and error handling.

```
apps/api/src/
├── db/
│   ├── schema.ts                                   # + AlertFeedCandidateVerificationTable; − AlertFeedVerificationTable
│   └── migrations/
│       ├── 0022-alert-feed-candidate-verification.ts   # new
│       ├── index.ts, schema-markers.ts             # register 0022
│       └── index.spec.ts, qa-migration-numbers.spec.ts
├── stack-posts/
│   ├── stack-posts.controller.ts                   # drop isOperator 404
│   ├── stack-posts.service.ts                      # drop isOperator; PUT returns repo read-back
│   ├── stack-posts.repository.ts                   # ownStackRecordIn; upsert by candidate_id; no FOR UPDATE
│   ├── stack-posts-reader.ts                       # doc comment only
│   ├── stack-posts-summary.ts                      # verified = own row
│   └── stack-posts-separation.spec.ts              # guards (a)-(d)
└── worker/stack-posts-jobs.ts                      # runStackReads per Candidate
```

## Authentication and authorization model

Sessions are issued at Google sign-in and validated by `AuthGuard` on every route (`SessionService.resume`: missing cookie → `unauthenticated`; cookie without a live row → `session_expired`). Writes need `x-csrf-token` equal to the session's token (timing-safe compare). Authorization is tenancy only: the session's `candidate_id` sets the `CandidateTx` scope.

| Caller | `GET alert-feeds` | `PUT …/verification` | `POST alert-feeds` | `DELETE alert-feeds/:id` |
|---|---|---|---|---|
| Operator | own | own row (v1.21.0) | with own row | own feeds |
| Invited Candidate | own | own row (v1.21.0; was 404) | with own row | own feeds |
| No session | 401 | 401 | 401 | 401 |

No role is checked on any Stack posts route after EPIC-0008.

## API contract

See `api-contract.md`. It is the complete handoff: endpoints, exact bodies and errors, check order, locking change, scheduled read, summary gate, migration, registry entries and version.

## Implementation and tests

Not started (contract task). The implementation task follows `api-contract.md` exactly and the file list in architecture "Route and module changes" and "Tests to change".

## Verification evidence

None. Contract task: no code was run. The only commands were `git merge origin/main` (clean, merge commit `8d01aba`) and reads.

## Gherkin scenario coverage

IDs are `file:line` of the `Scenario` line on `8d01aba`. Input hashes (sha256, first 12): `daily-summary-stack-gate` `6ac47d3d3e7f`, `stack-feed-copy-and-unchanged` `504355b21b67`, `stack-feed-isolation` `33f04beaa6e5`, `stack-feed-migration` `2ab0d039d225`, `stack-feed-own-record` `b7cf5da63a27`, `stack-feed-registration-gate` `a1f3ddf7be26`, `stack-feed-scheduled-reads` `dedfdd091c86`.

Every backend scenario has an endpoint or internal handler. No gap.

| Acceptance ID | Scenario tag | Scenario name | Responsibility | Handling | Test path and case | Observed result |
|---|---|---|---|---|---|---|
| 1.1, 1.3 | `stack-feed-own-record:35` @happy | Any Candidate records her own Stack posts check from the Alert feeds section | Both | PUT verification 200 (no role); web S1/S2 flow, toast, recorded line | pending | pending |
| 1.1 | `stack-feed-own-record:52` @happy | "Record permitted use" opens the EPIC-0005 dialog with an empty basis | Frontend | S2 dialog, empty basis, today in WAT | pending | pending |
| 1.3 | `stack-feed-own-record:65` @happy | The basis is stored trimmed | Backend | PUT stores trimmed basis | pending | pending |
| 1.1 | `stack-feed-own-record:73` @happy | With her own record the section shows her date and an Update button, and not the basis | Frontend | recorded line from GET `verification`; basis not printed | pending | pending |
| 1.1 | `stack-feed-own-record:82` @happy | "Update" opens the dialog pre-filled with her own record | Frontend | dialog pre-fill from GET `verification` | pending | pending |
| 1.3 | `stack-feed-own-record:90` @happy | A save from "Update" replaces her earlier record | Both | PUT upsert (one row, last save wins); web toast and line | pending | pending |
| 1.3 | `stack-feed-own-record:104` @happy | Updating her record keeps her Stack posts Alert feeds and Stack posts | Backend | PUT response carries caller's feeds (masked); feeds/posts untouched | pending | pending |
| 1.1 | `stack-feed-own-record:113` @happy | Cancel discards edits in the dialog | Frontend | Cancel sends no request | pending | pending |
| 1.5 | `stack-feed-own-record:123` @happy | The Alert feeds list returns her own record as verification | Backend | GET `verification` = caller's own row, ISO `updatedAt` | pending | pending |
| 1.5 | `stack-feed-own-record:129` @empty-state | The Alert feeds list returns verification null when she has no record, whatever other records exist | Both | GET `verification: null` from own row only; web not-recorded panel, no form | pending | pending |
| 1.5, 6.2 | `stack-feed-own-record:146` @happy | The Alert feeds list has exactly the fields verification, feeds and limit and no role field | Backend | GET strict shape `{verification, feeds, limit}` | pending | pending |
| 1.5 | `stack-feed-own-record:153` @happy | Another Candidate's update never changes her Alert feeds list | Backend | PUT writes only the caller's row (RLS + explicit candidate_id) | pending | pending |
| 1.4 | `stack-feed-own-record:162` @permission | The Stack posts permitted-use save has no role check | Backend | PUT has no role check; 200 for every Candidate | pending | pending |
| 1.4 | `stack-feed-own-record:169` @permission | An invited Candidate who saves a valid record is not told the record was not found | Both | PUT 200 for invitee; web shows no not-found text | pending | pending |
| 1.2, 1.4 | `stack-feed-own-record:177` @validation | Field errors are returned to every Candidate, Operator or invitee | Backend | PUT 400 field errors, all at once, never 404 | pending | pending |
| 1.2 | `stack-feed-own-record:201` @validation | A refused field shows its error in the dialog, keeps the input and saves nothing | Both | PUT 400 problems; web maps problem → copy key, keeps input | pending | pending |
| 1.2 | `stack-feed-own-record:220` @validation | Every field error is shown at once after one submit | Both | PUT returns both field errors; web renders both | pending | pending |
| 1.2, 1.3 | `stack-feed-own-record:229` @validation | An invalid update keeps her earlier record | Both | PUT 400 `verifiedOn/invalid`, row unchanged; web keeps input | pending | pending |
| 1.2 | `stack-feed-own-record:237` @validation | A malformed save body is refused as a plain bad request | Backend | PUT plain 400 (no fieldErrors) for non-object or unknown key | pending | pending |
| 1.2 | `stack-feed-own-record:254` @boundary | The date may be today in WAT but not tomorrow in WAT | Backend | PUT `future_date` against WAT calendar day | pending | pending |
| 1.2 | `stack-feed-own-record:269` @boundary | Basis length is measured in code points after trimming | Backend | PUT code-point length after trim; TAB/LF kept | pending | pending |
| 1.2 | `stack-feed-own-record:287` @sad | A failed save shows the right message, keeps the input and changes nothing | Frontend | dialog failure branches (C-SP-VERIFY-ERR-NET, C-SP-ERR-API) | pending | pending |
| 1.3 | `stack-feed-own-record:305` @permission | A save without a session or a valid CSRF token is refused and records nothing | Backend | global AuthGuard: 401 `unauthenticated`, 403 `csrf_invalid` | pending | pending |
| 1.3 | `stack-feed-own-record:318` @permission | A save with an expired session is refused and records nothing | Backend | global AuthGuard: 401 `session_expired` (see BLOCKER[gherkin] G-1) | pending | pending |
| 1.3 | `stack-feed-own-record:326` @permission | A Candidate whose access is revoked cannot save a Stack posts record | Backend | no session after EPIC-0002 revocation: 401 (see BLOCKER[gherkin] G-1) | pending | pending |
| 1.5 | `stack-feed-own-record:334` @permission | The Stack posts Alert feeds list without a session is refused | Backend | GET 401 `unauthenticated` | pending | pending |
| 1.3 | `stack-feed-own-record:342` @boundary | Her recorded Stack posts check cannot be deleted | Both | no delete route (404 `not_found`); PUT without fields 400; web offers no delete | pending | pending |
| 1.3 | `stack-feed-own-record:352` @happy | The Stack posts permitted-use save works during both pauses | Both | PUT allowed under both pauses; web toast | pending | pending |
| 1.3, 8.1 | `stack-feed-own-record:364` @happy | Recording or updating the check makes no outbound request, calls no AI and spends nothing | Backend | PUT makes no outbound request, no AI, no spend | pending | pending |
| 1.6 | `stack-feed-own-record:375` @permission | The basis is never logged | Backend | log line names Candidate id, never the basis | pending | pending |
| 1.6, 6.1 | `stack-feed-own-record:384` @permission | The basis is returned only to its author | Backend | basis only in caller's GET/PUT; never in posts list or summary | pending | pending |
| 1.6 | `stack-feed-own-record:393` @permission | The success toast does not contain the basis | Frontend | toast text fixed, no basis | pending | pending |
| 6.2 | `stack-feed-own-record:401` @happy | Saving her Stack posts record never creates or changes her Hiring record | Both | Stack PUT never touches `hiring_feed_verification`; web Hiring panel unchanged | pending | pending |
| 6.2 | `stack-feed-own-record:409` @happy | Updating her Stack posts record leaves her Hiring record unchanged | Both | Stack PUT leaves Hiring row; web Hiring line unchanged | pending | pending |
| 6.2 | `stack-feed-own-record:416` @happy | Saving her Hiring record never creates or changes her Stack posts record | Both | Hiring PUT never touches the new table; web Stack panel unchanged | pending | pending |
| 6.2 | `stack-feed-own-record:424` @happy | Updating her Hiring record leaves her Stack posts record unchanged | Backend | Hiring PUT leaves the Stack row byte-equal | pending | pending |
| 6.2 | `stack-feed-own-record:430` @happy | Each list's section state follows only its own record | Frontend | each section keyed on its own GET `verification` | pending | pending |
| 1.3 | `stack-feed-own-record:446` @duplicate | Saving the same record twice leaves one record with a newer update time | Backend | PUT upsert: one row, newer `updated_at` | pending | pending |
| 1.3 | `stack-feed-own-record:453` @duplicate | Double-activating "Save permitted use" leaves one record | Both | web disables submit while pending; PUT idempotent upsert | pending | pending |
| 1.3 | `stack-feed-own-record:463` @concurrent | When two saves of her record race, the last successful save wins with no conflict prompt | Both | PUT last write wins, no conflict code; web no prompt | pending | pending |
| 1.3, 6.1 | `stack-feed-own-record:471` @concurrent | Two Candidates saving at the same moment each get only their own record | Backend | per-Candidate rows; upsert takes no installation-wide lock | pending | pending |
| 2.1 | `stack-feed-registration-gate:27` @happy | A Candidate with her own Stack posts record registers a Stack posts Alert feed | Both | POST 201 after own record; web toast and list | pending | pending |
| 2.1, 2.3 | `stack-feed-registration-gate:42` @happy | An invited Candidate registers with her own record while the legacy shared record does not exist | Backend | POST gate reads own row only, legacy row irrelevant | pending | pending |
| 2.1 | `stack-feed-registration-gate:50` @happy | Recording her own check unlocks registration without a reload | Frontend | refetch GET after PUT; form appears, focus Feed URL | pending | pending |
| 2.1 | `stack-feed-registration-gate:60` @sad | Registering without her own record is refused with 409 and nothing is fetched | Backend | POST 409 `alert_feeds_not_verified` before any fetch | pending | pending |
| 2.1, 7.2 | `stack-feed-registration-gate:68` @sad | Without her own record the registration form is unavailable and the section offers the record action | Frontend | no form while `verification === null`; C-SP-VERIFY-MISSING-BODY | pending | pending |
| 2.1 | `stack-feed-registration-gate:76` @sad | A registration refused for no own record from a stale page shows the API message and re-reads the list | Both | POST 409 with fixed message; web C-SP-ERR-API, refetch GET | pending | pending |
| 2.3, 6.1 | `stack-feed-registration-gate:86` @sad | No record other than her own enables her registration | Backend | POST 409 regardless of other records | pending | pending |
| 2.3 | `stack-feed-registration-gate:103` @sad | The Operator is refused like anyone else when she has no Stack posts record of her own | Backend | POST 409 for Operator without own row | pending | pending |
| 2.1 | `stack-feed-registration-gate:113` @validation | When several refusals apply, the own-record 409 comes before limit, duplicate and in_other_list | Backend | POST check order: 409 → limit → duplicate → in_other_list → fetch | pending | pending |
| 2.1 | `stack-feed-registration-gate:130` @validation | A registration with both a field error and no own record is refused for the field error first | Backend | POST field errors (step 3) before 409 (step 4) | pending | pending |
| 2.1 | `stack-feed-registration-gate:137` @permission | Session and CSRF refusals come before the own-record refusal | Backend | AuthGuard before 409 | pending | pending |
| 2.1 | `stack-feed-registration-gate:151` @boundary | An invited Candidate with her own record reaches the 10th feed and is refused the 11th | Backend | POST `url/limit_reached` at 11th | pending | pending |
| 2.1, 6.1 | `stack-feed-registration-gate:158` @boundary | Another Candidate's 10 feeds do not count toward her limit | Backend | limit counts caller's feeds only | pending | pending |
| 2.2 | `stack-feed-registration-gate:168` @concurrent | A registration racing her first Stack posts save never stores a feed without her record | Backend | locked plain re-read of own row after advisory lock | pending | pending |
| 2.2 | `stack-feed-registration-gate:177` @concurrent | Over 20 simultaneous save-and-register pairs, a feed is never half-stored | Backend | same, 20 concurrent pairs | pending | pending |
| 2.2 | `stack-feed-registration-gate:184` @concurrent | Registrations of different Candidates never wait on each other | Backend | lock is per-Candidate advisory lock only | pending | pending |
| 2.2 | `stack-feed-registration-gate:193` @concurrent | The registration no longer locks the legacy shared record | Backend | no `FOR UPDATE` on `alert_feed_verification` | pending | pending |
| 2.2 | `stack-feed-registration-gate:202` @concurrent | The cross-list race between Stack posts and Hiring registration stays closed | Backend | shared advisory lock with Hiring; `in_other_list` re-check | pending | pending |
| 2.2 | `stack-feed-registration-gate:211` @concurrent | Two registrations competing for her 10th slot leave at most 10 Alert feeds | Backend | limit re-check under lock | pending | pending |
| 2.1 | `stack-feed-registration-gate:220` @duplicate | Double-submitting a registration with her own record stores one feed | Both | web disables Add while pending; POST `url/duplicate` under lock | pending | pending |
| 2.1, 6.1 | `stack-feed-registration-gate:227` @duplicate | The same feed URL registered by two Candidates on their own records is stored for each | Backend | same URL stored per Candidate | pending | pending |
| 3.1, 6.4 | `stack-feed-scheduled-reads:26` @happy | An invited Candidate's verified feeds are read in the same run as the Operator's, each into her own posts | Backend | worker Stack loop over active Candidates, own scope | pending | pending |
| 3.1 | `stack-feed-scheduled-reads:36` @happy | Reads run at 02:00, 08:00, 14:00 and 20:00 WAT for every verified Candidate, one GET per feed per run | Backend | cron unchanged; one GET per feed per run | pending | pending |
| 3.1 | `stack-feed-scheduled-reads:44` @happy | Candidates' Stack posts reads run one after another, not in parallel | Backend | sequential `eachCandidate` | pending | pending |
| 3.1, 3.2 | `stack-feed-scheduled-reads:51` @happy | Within a Candidate's run the feeds are read with the EPIC-0005 order and finish | Backend | `StackPostsReader.runRead` order unchanged | pending | pending |
| 3.2 | `stack-feed-scheduled-reads:63` @sad | A Candidate without her own record is skipped_unverified with no request | Backend | `skipped_unverified` from own row, no request | pending | pending |
| 3.4, 6.1 | `stack-feed-scheduled-reads:72` @sad | No record other than her own lets Eve read her feeds | Backend | reader reads own row only | pending | pending |
| 3.4 | `stack-feed-scheduled-reads:88` @sad | The Operator's feeds are not read on the legacy shared record alone | Backend | legacy row never read | pending | pending |
| 3.1, 3.2 | `stack-feed-scheduled-reads:96` @happy | Her feeds are read from the first scheduled run after she records her check | Backend | own row read at run start | pending | pending |
| 3.2 | `stack-feed-scheduled-reads:105` @happy | Updating her record keeps her feeds read on schedule | Backend | update keeps row present | pending | pending |
| 3.1, 3.2 | `stack-feed-scheduled-reads:112` @empty-state | A Candidate with her own record and no feeds gets a completed run and no request | Backend | `completed`, 0 feeds | pending | pending |
| 3.1 | `stack-feed-scheduled-reads:119` @empty-state | A run where no Candidate has her own record makes no request | Backend | every active Candidate `skipped_unverified` | pending | pending |
| 3.1 | `stack-feed-scheduled-reads:129` @permission | A Candidate who is not active is skipped with no run row and no request | Backend | `not_active`: no run row, no request | pending | pending |
| 3.1 | `stack-feed-scheduled-reads:144` @happy | A Candidate restored to active is read again at the next run | Backend | state re-checked each run | pending | pending |
| 3.2 | `stack-feed-scheduled-reads:154` @happy | During the global pause each active Candidate's run is skipped_global_pause before her record is checked | Backend | `skipped_global_pause` before record check | pending | pending |
| 3.2 | `stack-feed-scheduled-reads:163` @happy | A cost-ceiling pause does not stop per-Candidate Stack posts reads | Backend | cost pause not checked by reader | pending | pending |
| 3.3 | `stack-feed-scheduled-reads:173` @sad | One Candidate's Stack posts read failure does not stop another Candidate's Stack posts read | Backend | per-Candidate try/catch → `failed`, loop continues | pending | pending |
| 3.3 | `stack-feed-scheduled-reads:188` @sad | Stack posts read failures and Hiring read failures never stop each other | Backend | Stack loop and Hiring loop isolated | pending | pending |
| 3.3 | `stack-feed-scheduled-reads:203` @sad | Listing the active Candidates for the Stack posts loop fails, and the Hiring reads still run | Backend | whole-loop failure: Hiring still runs, error rethrown after | pending | pending |
| 3.3 | `stack-feed-scheduled-reads:211` @sad | A Candidate's failed read is logged with her Candidate id and no feed URL or basis | Backend | log `Stack posts read for Candidate {id} failed: {safeErrorSummary}` | pending | pending |
| 3.3 | `stack-feed-scheduled-reads:221` @sad | A failing feed of one Candidate is marked failing for her only and the others continue | Backend | `recordFailure` per feed per Candidate | pending | pending |
| 3.3 | `stack-feed-scheduled-reads:230` @sad | A Candidate whose read failed is read again at the next run | Backend | retryLimit 0; next cron run reads | pending | pending |
| 6.1, 6.4 | `stack-feed-scheduled-reads:239` @permission | The same feed URL registered by two Candidates is read once for each, into separate posts and state | Backend | per-Candidate feed rows and posts | pending | pending |
| 6.1 | `stack-feed-scheduled-reads:249` @permission | A Candidate's run reads and writes only her own scope | Backend | CandidateTx per Candidate (RLS) | pending | pending |
| 8.1 | `stack-feed-scheduled-reads:258` @happy | Per-Candidate reads request only the allowed Google Alerts feed host | Backend | ADR 0012 client unchanged | pending | pending |
| 3.5 | `stack-feed-scheduled-reads:270` @happy | No code comment or document says the Stack posts read is Operator-only | Backend | comment in `stack-posts-jobs.ts` replaced | pending | pending |
| 3.1 | `stack-feed-scheduled-reads:279` @duplicate | A scheduled time that fires twice does not read a Candidate's feeds twice in one window | Backend | pg-boss cron slot + singleton queue; no `send` | pending | pending |
| 3.2 | `stack-feed-scheduled-reads:288` @concurrent | A record saved while the run is reading another Candidate takes effect in the same run or the next, never half | Backend | own row read once at run start | pending | pending |
| 3.2 | `stack-feed-scheduled-reads:296` @concurrent | A feed removed during her run is not read after its removal | Backend | EPIC-0005 removal handling unchanged | pending | pending |
| 4.1 | `daily-summary-stack-gate:25` @happy | With her own Stack posts record the summary shows her new posts and failing feeds | Backend | summary `verified` from summary Candidate's own row | pending | pending |
| 4.1 | `daily-summary-stack-gate:34` @happy | With her own Stack posts record and no new posts the part says so | Backend | same, empty part | pending | pending |
| 4.1 | `daily-summary-stack-gate:41` @happy | An invited Candidate's summary shows her Stack posts parts on her own record | Backend | same, invitee rendered directly | pending | pending |
| 4.1, 4.2 | `daily-summary-stack-gate:51` @sad | Without her own Stack posts record the Stack posts parts are left out, whatever other records exist | Backend | `verified = false` without own row | pending | pending |
| 4.2 | `daily-summary-stack-gate:68` @sad | The summary reads no shared verification row | Backend | no statement on `alert_feed_verification` | pending | pending |
| 4.2 | `daily-summary-stack-gate:77` @sad | The summary renders when the legacy shared record is unreadable | Backend | summary never reads legacy table | pending | pending |
| 4.1 | `daily-summary-stack-gate:86` @happy | The search links are built whatever the records say | Backend | links built before the gate | pending | pending |
| 4.1, 6.2 | `daily-summary-stack-gate:102` @happy | The Stack posts parts follow only her Stack posts record and the Hiring posts part only her Hiring record | Backend | `verified` and `hiringVerified` independent | pending | pending |
| 4.1 | `daily-summary-stack-gate:118` @happy | With her own Stack posts record the Stack posts parts are byte-identical to EPIC-0005's verified output | Backend | email output unchanged for `verified = true` | pending | pending |
| 4.1 | `daily-summary-stack-gate:125` @happy | Without her own Stack posts record the summary is byte-identical to EPIC-0005's unverified output | Backend | email output unchanged for `verified = false` | pending | pending |
| 4.1, 6.1 | `daily-summary-stack-gate:134` @permission | Another Candidate's Stack posts record does not add Stack posts parts to her summary | Backend | other Candidate's row ignored | pending | pending |
| 4.1, 6.1 | `daily-summary-stack-gate:142` @permission | Her missing record does not remove the Stack posts parts from another Candidate's summary | Backend | other Candidate's missing row ignored | pending | pending |
| 6.1 | `daily-summary-stack-gate:149` @permission | Each Candidate's summary lists only her own Stack posts and failing feeds | Backend | summary reads in summary Candidate's scope | pending | pending |
| 1.6 | `daily-summary-stack-gate:159` @permission | No summary contains a permitted-use basis | Backend | basis never selected for summary | pending | pending |
| 4.1 | `daily-summary-stack-gate:167` @boundary | A record saved just before the summary is built gates that summary | Backend | row read inside summary CandidateTx | pending | pending |
| 4.1 | `daily-summary-stack-gate:176` @concurrent | A Stack post stored by her own read while her summary renders appears in exactly one summary | Backend | summary window lock unchanged | pending | pending |
| 5.2 | `stack-feed-migration:21` @happy | The legacy row is copied unchanged into the single Operator's own record | Backend | 0022 in-database copy to the one Operator | pending | pending |
| 5.2 | `stack-feed-migration:30` @happy | No invited Candidate gets a copied record | Backend | 0022 copies to Operator only | pending | pending |
| 5.3 | `stack-feed-migration:43` @happy | After the migration the Operator's section shows her original date and basis | Both | GET returns copied row; web recorded line 30 Sep 2026 | pending | pending |
| 5.3 | `stack-feed-migration:53` @happy | The Operator's live feeds are read at the next scheduled run with no action from her | Backend | reader finds copied row | pending | pending |
| 5.3 | `stack-feed-migration:63` @happy | The Operator can still register a new feed after the migration with no new record | Backend | POST gate finds copied row | pending | pending |
| 5.2, 5.3 | `stack-feed-migration:72` @happy | The Operator's copied record does not touch her Hiring record | Backend | 0022 touches no Hiring table | pending | pending |
| 5.2, 5.7 | `stack-feed-migration:82` @sad | With no legacy row the migration creates no record | Both | 0022 no copy without legacy row; web not-recorded panel | pending | pending |
| 5.2 | `stack-feed-migration:90` @sad | With other than exactly one Operator the migration copies nothing | Backend | 0022 copies only when Operator count = 1 | pending | pending |
| 5.2 | `stack-feed-migration:104` @sad | Without a copied record the Operator records her check once, like everyone else | Backend | no later backfill; own record then read | pending | pending |
| 5.2 | `stack-feed-migration:113` @sad | An Operator whose identity state is not active still gets the copy | Backend | 0022 ignores Operator state | pending | pending |
| 5.4 | `stack-feed-migration:122` @happy | An invitee's feeds registered before the migration are kept and are not read | Backend | legacy feeds kept; `skipped_unverified` | pending | pending |
| 5.4, 7.2 | `stack-feed-migration:133` @happy | An invitee with legacy feeds sees the saved-feeds panel and a read-only feed list | Both | GET returns feeds with `verification: null`; web read-only list | pending | pending |
| 5.4 | `stack-feed-migration:143` @happy | The saved-feeds panel body counts her feeds, singular and plural | Frontend | C-SP-VERIFY-MISSING-BODY-HASFEEDS singular/plural | pending | pending |
| 5.4 | `stack-feed-migration:155` @happy | Removing a legacy feed without a record works, and removing the last one switches the panel body | Both | DELETE 204 without a record; web panel body switch | pending | pending |
| 5.4 | `stack-feed-migration:163` @happy | After she records her check, the read-only list gains the form | Frontend | form appears after PUT + refetch | pending | pending |
| 5.4 | `stack-feed-migration:170` @happy | Legacy Stack posts without a record show a note above the list on every page | Both | GET /v1/stack-posts not gated by record; web note on every page | pending | pending |
| 5.4 | `stack-feed-migration:177` @happy | With her own record the Posts note is not shown | Frontend | note hidden with record | pending | pending |
| 5.4 | `stack-feed-migration:183` @happy | After the invitee records her own check, the next scheduled run reads her legacy feeds | Backend | reader reads after own row exists | pending | pending |
| 5.4 | `stack-feed-migration:193` @happy | An invitee's legacy feeds count toward her limit of 10 | Backend | limit counts legacy feeds | pending | pending |
| 5.4 | `stack-feed-migration:201` @happy | The migration deletes no Alert feed, Stack post or read run | Backend | 0022 deletes nothing | pending | pending |
| 5.5 | `stack-feed-migration:211` @happy | The legacy shared row is left unchanged by the migration | Backend | 0022 never writes legacy table | pending | pending |
| 5.5 | `stack-feed-migration:217` @happy | No application request or job reads or writes the legacy shared record after EPIC-0008 | Backend | no app statement names legacy table (type + source guard) | pending | pending |
| 5.5 | `stack-feed-migration:226` @happy | A save of her own record never changes the legacy shared row | Backend | PUT writes new table only | pending | pending |
| 5.5 | `stack-feed-migration:233` @happy | Deleting the legacy shared row has no effect on any Candidate after EPIC-0008 | Both | legacy row irrelevant to reads and GET; web line unchanged | pending | pending |
| 5.6 | `stack-feed-migration:244` @happy | The down migration drops the new table and leaves the legacy row as it was | Backend | 0022 `down` drops new table only | pending | pending |
| 5.6 | `stack-feed-migration:252` @happy | Up, down, up leaves the same copied record | Backend | up/down/up deterministic copy | pending | pending |
| 5.1 | `stack-feed-migration:261` @validation | The per-Candidate table enforces the EPIC-0005 column rules | Backend | column checks, FK (see note N-2) | pending | pending |
| 5.1 | `stack-feed-migration:276` @duplicate | The table holds at most one row per Candidate | Backend | primary key `candidate_id` | pending | pending |
| 5.1, 6.3 | `stack-feed-migration:284` @happy | Deleting a Candidate deletes her Stack posts record | Backend | `on delete cascade` | pending | pending |
| 5.1, 6.1 | `stack-feed-migration:291` @permission | The per-Candidate table has forced row-level security with one Candidate policy | Backend | forced RLS, one policy, grants from migrate-and-grant | pending | pending |
| 5.7 | `stack-feed-migration:301` @happy | The migration runs in the normal deploy with no manual step | Backend | 0022 in `migrationsFor`; compose migrate-first (DevOps) | pending | pending |
| 5.7 | `stack-feed-migration:309` @duplicate | Running migrations again after EPIC-0008 changes nothing | Backend | Kysely runs 0022 once | pending | pending |
| 5.3 | `stack-feed-migration:319` @concurrent | A scheduled run that starts while the deploy migrates reads the Operator either on the old rule or the new, never neither | Backend | migrate-first order + marker check + singleton queue (DevOps) | pending | pending |
| 6.1 | `stack-feed-isolation:18` @permission | A Candidate-scoped database session sees only her own Stack posts record | Backend | RLS policy | pending | pending |
| 6.1 | `stack-feed-isolation:25` @permission | A database session with no Candidate scope reads no Stack posts record | Backend | RLS with empty `eve.candidate_id` | pending | pending |
| 6.1 | `stack-feed-isolation:31` @permission | A write in her scope that names another Candidate is refused | Backend | RLS `with check` | pending | pending |
| 6.1 | `stack-feed-isolation:45` @permission | The table owner role is not used at runtime to bypass the policy | Backend | runtime role not owner, no BYPASSRLS (existing) | pending | pending |
| 6.3 | `stack-feed-isolation:53` @permission | The save takes no id and writes only the caller's row | Backend | PUT keyed by session only | pending | pending |
| 6.3 | `stack-feed-isolation:62` @permission | An attempt to aim the save at another Candidate is refused and changes nothing | Backend | strict body 400; query and headers ignored | pending | pending |
| 6.1 | `stack-feed-isolation:76` @permission | The Alert feeds list never shows or counts another Candidate's record | Backend | GET reveals nothing about others | pending | pending |
| 6.2 | `stack-feed-isolation:85` @permission | The Stack posts and Hiring records are stored separately per Candidate | Backend | two tables, two GETs | pending | pending |
| 6.2 | `stack-feed-isolation:92` @permission | A save of either record reads nothing from the other | Backend | Stack PUT never names Hiring table | pending | pending |
| 6.3 | `stack-feed-isolation:101` @permission | The RLS coverage test lists the per-Candidate Stack posts verification table | Backend | `STACK_FEED_VERIFICATION_TABLES` in RLS catalog test | pending | pending |
| 6.3 | `stack-feed-isolation:107` @permission | The cross-Candidate isolation suite includes the Stack posts save and list | Backend | registry entries updated (this contract) | pending | pending |
| 6.3 | `stack-feed-isolation:114` @permission | EPIC-0002 Candidate deletion removes her Stack posts record with her other data | Backend | cascade on Candidate deletion | pending | pending |
| 6.4 | `stack-feed-isolation:123` @permission | A records and B is still refused and not read on A's record | Backend | A's row never gates B (POST 409, reader skip) | pending | pending |
| 6.4 | `stack-feed-isolation:134` @permission | B records and both are read in the same scheduled run, each into her own Stack posts | Backend | both read in one run into own posts | pending | pending |
| 6.1, 6.4 | `stack-feed-isolation:144` @permission | A Candidate never sees another Candidate's Stack posts or Alert feeds | Both | GETs return own data; web lists it | pending | pending |
| 8.2 | `stack-feed-isolation:155` @happy | Tests that asserted the Operator-only save or the shared row now assert the per-Candidate rule | Backend | test rewrites (QA lists them) | pending | pending |
| 8.2 | `stack-feed-isolation:164` @happy | Every EPIC-0005 and EPIC-0007 test that does not depend on the shared row or the Operator-only save passes unchanged | Backend | unchanged suites pass | pending | pending |
| 7.1, 7.3 | `stack-feed-copy-and-unchanged:28` @permission | No Stack posts surface names another person or a shared record | Frontend | banned-wording test on Stack posts surfaces | pending | pending |
| 7.1 | `stack-feed-copy-and-unchanged:46` @permission | The 409 alert_feeds_not_verified message names no other person or shared record | Backend | 409 message unchanged, list-neutral | pending | pending |
| 7.1 | `stack-feed-copy-and-unchanged:54` @permission | The Stack posts parts of the daily summary name no other person or shared record | Backend | `STACK_COPY` unchanged; banned-word test | pending | pending |
| 7.1 | `stack-feed-copy-and-unchanged:66` @permission | The Stack posts copy object holds no banned wording | Frontend | `stackPostsCopy` banned-word unit test | pending | pending |
| 7.1 | `stack-feed-copy-and-unchanged:72` @permission | The Stack posts Alert feeds section has no control or link that points to another person or the Hiring record | Frontend | no Hiring/other-person control in section | pending | pending |
| 7.2 | `stack-feed-copy-and-unchanged:81` @empty-state | The not-recorded state says she has not recorded her own check and offers the record action | Frontend | not-recorded panel copy | pending | pending |
| 7.2 | `stack-feed-copy-and-unchanged:91` @empty-state | The Posts empty state before her own record points to her own record action | Frontend | Posts empty state copy and link | pending | pending |
| 7.1 | `stack-feed-copy-and-unchanged:101` @permission | The global pause note does not tell an invitee to resume automation | Frontend | C-SP-PAUSED text | pending | pending |
| 7.2 | `stack-feed-copy-and-unchanged:110` @permission | The Operator and an invited Candidate without a record see the same not-recorded text and action | Frontend | no role branch in UI | pending | pending |
| 8.1 | `stack-feed-copy-and-unchanged:119` @happy | Across every Stack posts action the only outbound host is the Google Alerts feed host | Both | PUT/POST/reader outbound only to feed host; web search links make no request | pending | pending |
| 8.1 | `stack-feed-copy-and-unchanged:134` @happy | The EPIC-0008 changes call no AI and record no spend | Backend | no AI client, no spend rows | pending | pending |
| 8.1 | `stack-feed-copy-and-unchanged:141` @happy | The outbound allowlist and separation tests pass unchanged | Backend | allowlist and separation suites pass | pending | pending |
| 6.2 | `stack-feed-copy-and-unchanged:149` @happy | Hiring Alert feed registration still follows only her own Hiring record | Backend | Hiring POST unchanged | pending | pending |
| 6.2 | `stack-feed-copy-and-unchanged:156` @happy | Hiring reads still follow only her own Hiring record | Backend | Hiring reader unchanged | pending | pending |
| 6.2 | `stack-feed-copy-and-unchanged:163` @happy | The Hiring permitted-use panel, save and response are unchanged | Both | Hiring PUT/GET unchanged; Hiring panel unchanged | pending | pending |
| 6.2 | `stack-feed-copy-and-unchanged:171` @happy | The EPIC-0008 migration changes no Hiring record, Hiring Alert feed or Hiring post | Backend | 0022 touches no Hiring table | pending | pending |
| 6.2 | `stack-feed-copy-and-unchanged:178` @happy | The EPIC-0007 Hiring suites pass unchanged except the shared-record scenarios EPIC-0008 supersedes | Both | EPIC-0007 suites pass except listed rewrites | pending | pending |

## Known risks and trade-offs

- Sequential per-Candidate reads: worst case about 43 Candidates fit the 6-hour gap; bounded concurrency is deferred to EPIC-0002 slice C.
- The legacy table keeps its runtime write grant for one release; the source guard and removed type are the only controls.
- Per-Candidate read failures no longer fail the pg-boss job; operators see them only in logs and `stack_post_run`.
- The PUT still accepts any `content-type` that Fastify parses as JSON (Hiring requires `application/json`); tightening is deferred.
- One `hashtext` collision can delay two Candidates' registrations; it never changes a result.

## Blockers and repair handoff

- `BLOCKER[gherkin]`: G-1, `stack-feed-own-record:318` and `:326` expect `unauthenticated`.
  - Owner: Gherkin Spec Writer. Classification: spec error.
  - Expected behaviour and authority: existing `AuthGuard` (`apps/api/src/auth/auth.guard.ts:48-49`, `session.service.ts:42-50`) answers 401 `session_expired` when a cookie is present but no live session row exists; EPIC-0005 `stack-posts-page.feature:134` asserts `session_expired`. PRD AC 1.3 says only "needs the session".
  - Actual: the scenarios say `"unauthenticated"`.
  - Candidate: `8d01aba`. Reproduction, exit code, evidence: none run (contract task); code reading only.
  - Required correction: change both `Then` steps to `session_expired`, or to "401". Route: controller → Gherkin owner. Frontend and implementation are not blocked.

## Development setup

Unchanged (`README.md`): `pnpm install`, then `pnpm turbo run typecheck lint test build`; the full stack with `docker compose up --build` (Postgres, role provisioning, migrations, then `api` and `worker`). API unit tests: `pnpm --filter @eve/api test:unit`; integration tests (Docker): `pnpm --filter @eve/api test:int`. No new environment variables.

## Cost reporting

Mode: `reporting_only`. Estimate: **Estimate unavailable** (no pricing or token telemetry). Actual: **Actual cost unavailable**.
