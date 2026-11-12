# EPIC-0008 overnight decisions (2026-10-27 22:15 UTC)

The owner was asleep and could not be asked. Each open question in `prd.md` took its recommended default. All rows are **provisional** until the owner confirms or overturns them.

Binding input: EPIC-0007 D12 ("There is no operator to validate anything") and D15 (move Stack posts Alert feeds to a per-user permitted-use record), confirmed by the owner 2026-10-27 22:11Z.

| ID | Question | Provisional decision | Why |
|---|---|---|---|
| OD-1 | Copy the Operator's existing shared `alert_feed_verification` row into the Operator's per-Candidate row? | Yes. Copy `verified_on`, `verification_basis` and `updated_at` when the shared row exists and exactly one Candidate is the Operator; otherwise copy nothing. | The owner's live Stack posts feeds keep being read with no action. The record was always the Operator's own check of their own feeds. Differs from EPIC-0007 D16 because Hiring had no live feeds to break. |
| OD-2 | Copy the shared record to invitees? | No. | One person's check must not stand in for another's (D12). Invitees' feeds were never read, so nothing stops working. |
| OD-3 | Drop the shared `alert_feed_verification` table now? | No. Keep it unchanged, read-only and unread for one release; drop it later (backlog). The Architect decides whether to revoke the runtime write grant. | Safe rollback of the code change. |
| OD-4 | Merge the Stack posts and Hiring permitted-use records into one? | No. Keep two separate per-Candidate records. | Matches EPIC-0007 D14 and D16 and leaves EPIC-0007 untouched. "One check for both lists" is in the backlog. |
| OD-5 | Keep `PUT /v1/stack-posts/alert-feeds/verification` and `alertFeedsResponseSchema`? | Yes. Only who may save, and which row is read, change. | The web already shows Record and Update to everyone; smallest contract change. |
| OD-6 | Read order inside one scheduled run | Stack posts loop over active Candidates, then the Hiring loop, each Candidate isolated. Architect may interleave per Candidate if AC 3.3 holds. | Mirrors the existing Hiring loop. |
| OD-7 | Keep invitees' Stack posts feeds registered before the migration? | Yes. They wait for that invitee's own record. | No data loss; no change from today, where they were never read. |

## Designer additions (2026-10-27 22:40 UTC, provisional)

Added by the Product Designer while writing `design-spec.md`. The owner was asleep. Each row is provisional.

| ID | Question | Provisional decision | Why |
|---|---|---|---|
| OD-D1 | Is the Stack posts Record button filled or outline? | Filled. | The Stack posts view's one filled button is Add feed, which is absent until a record exists, so Record is the view's only primary. Hiring uses outline only because Check this job keeps its filled button. |
| OD-D2 | Keep printing "Verified {date}: {basis}" on the Stack posts page? | No. Show "Permitted use recorded {date}" plus Update; the basis shows only in the dialog. | Matches Hiring and AC 1.6; keeps the section short with a 500-character basis. The Operator sees the date only after deploy. |
| OD-D3 | What does an invitee with feeds from before the migration see with no record? | The not-recorded panel with a "{n} saved feeds" body, plus a read-only feed list (Remove only, no form). | Hiding the feeds would read as data loss. A list without a form makes Record the next step. |
| OD-D4 | Posts exist but there is no record | A note above the list with a link to Alert feeds. | A list that never grows otherwise looks broken. |
| OD-D5 | Vocabulary on the Stack posts view | "Permitted use" replaces "verification" in titles, buttons and toasts; the field labels keep "Verification date" (shared with Hiring). | One vocabulary across both views. |
| OD-D6 | Change C-SP-PAUSED? | Yes, to match C-HP-PAUSED ("after automation resumes"). | An invitee can't lift the global pause. |
| OD-D7 | Reword the `alert_feeds_not_verified` server message? | Only in a list-neutral way, because the Hiring endpoint returns the same text; otherwise leave it as it is. | The PRD leaves Hiring unchanged. |
| OD-D8 | Retire the EPIC-0005 verification row slots (C-SP-VERIFY-SOURCE, -NONE, -DONE, -WHY, -RECORD, -ACTION)? | Yes. | They're replaced by the Hiring pattern. "Same rule as every Job Source" implies a shared catalog owner. |

## Gherkin pass (2026-10-27 22:45 UTC, provisional)

Assumptions the Gherkin Spec Writer made without the owner. All **provisional**.

| ID | Question | Provisional decision | Why |
|---|---|---|---|
| GH-1 | Which strings do scenarios quote before the EPIC-0008 Copywriter pass? | The design-spec slot keys. New and changed slots quote the design spec's placeholder intent (mirroring built Hiring text, e.g. "Record permitted use", "Permitted use saved."); reused slots quote built EPIC-0005 text. The EPIC-0008 copy deck wins for text; the key stays the assertion. | Keeps scenarios valid whatever the final wording. |
| GH-2 | Exact banned wording for AC 7.1 | Case-insensitive: "Operator", "the person who runs your Eve", "the person who runs Eve", "admin", "administrator", "shared record", "shared verification", "shared with Hiring", "on behalf of", "owner", "team", "installation", "Job Source" (from the design spec banned list and OD-D8), and "confirm/approve/validate/enable" only where the subject is someone other than the Candidate. | Mirrors the EPIC-0007 Hiring banned list and AC 7.1's wording. |
| GH-3 | Does the migration copy to an Operator whose identity state is not active? | Yes. OD-1 says "exactly one Candidate has role = 'operator'" and names no state; the reader's active check still decides reads. | Follows the PRD text literally; no read happens while not active. |
| GH-4 | Does an unknown `candidateId` key in the save body refuse? | Yes, 400 `bad_request` (the request schema is strict, as today). Query parameters and headers are ignored. | Matches EPIC-0007 Hiring save scenarios and the existing strict schema. |
| GH-5 | Revoked or deleting Candidates in the per-Candidate read | Skipped with no run row and no request, as the Hiring read does (AC 3.1). | AC 3.1. |
| GH-6 | EPIC-0005 and EPIC-0007 scenarios that assert the shared record | Not edited; listed in `gherkin/README.md` as superseded, and QA rewrites the matching tests (AC 8.2). | Keeps completed epics' specs stable; one place lists the changes. |

## Copywriter additions (2026-10-27 22:34 UTC, provisional)

Added by the Copywriter while writing `copy-deck.md`. The owner was asleep. Each row is provisional.

| ID | Question | Provisional decision | Why |
|---|---|---|---|
| OD-C1 | Reword the `409 alert_feeds_not_verified` message? | No. Keep "Record the permitted-use verification for Google Alerts feeds before registering a feed." | It names no one and neither list, so it already passes AC 7.1. The Hiring endpoint returns the same text, and EPIC-0007 tests assert it. A list-neutral alternative is in the deck if wanted later. |
| OD-C2 | C-SP-PAUSED middle sentence | "Your changes here still save." instead of C-HP-PAUSED's "You can still add feeds." | On Stack posts the note also shows to a Candidate with no record, who can't add feeds but can record and remove. |
| OD-C3 | Wording for an invitee with saved feeds and no record | "Your {n} saved feeds are kept, but Eve doesn't read them until you record that reading them is permitted. Search links still work.", with a singular form for n = 1. | "Kept" answers the data-loss worry; nothing explains the past, because nothing changed for them. |
| OD-C4 | Remove dialog strings say "Eve stops reading" / "Eve still reads it" for feeds that were never read | Reuse unchanged; exact alternatives offered to the Designer. | Not an AC 7.1 issue; the removal outcome is the same. |
| OD-C5 | Dialog help scope wording | "covers only your Stack posts Alert feeds" | Bounds the record to this list without naming the Hiring list (AC 6.2). |
| OD-C6 | Update button accessible name | "Update permitted use for your Alert feeds" | Matches the dialog title; distinct from the Hiring name without naming Hiring. |

## Architect additions (2026-10-27 23:00 UTC, provisional)

Decisions the Architect made without the owner (`architecture.md`). All **provisional**.

| ID | Question | Provisional decision | Why |
|---|---|---|---|
| AR-1 | Table name | `alert_feed_candidate_verification`, same columns, checks and policy as `hiring_feed_verification`. | PRD recommendation; sits next to `alert_feed`; mirrors the live Hiring table. |
| AR-2 | Migration number and copy mechanics | `0022-alert-feed-candidate-verification` (next free at merge; renumber per D19 if another lands first). Copy runs in-database (`insert … select`) under `set_config('eve.candidate_id', operator, true)`, only when exactly one Operator and exactly one shared row exist; Operator state is not checked (GH-3). | Byte-identical values; FORCE RLS binds the owner role (0018 pattern). |
| AR-3 | Role checks on the Stack posts PUT | Remove all three `isOperator` checks (controller, service, repository) and `StackPostsRepository.isOperator`. No `content-type` check added. | D12/D15; no contract tightening in this epic. |
| AR-4 | Registration lock | Keep only the per-Candidate advisory lock; drop `alert_feed_verification FOR UPDATE`; re-check the caller's own row with a plain read. | Same as Hiring; no route deletes a record, so a plain read is enough; different Candidates stop serialising. |
| AR-5 | Legacy shared table | Keep table and runtime grant unchanged for one release; remove it from the Kysely `Database` type; source-scan guard forbids naming it outside migrations. | Rollback path A needs the old code to read and write it; migrate-and-grant re-grants every table each run, so a revoke would not stick. |
| AR-6 | Scheduled read order | Stack posts loop over every active Candidate, then the Hiring loop (OD-6 default, no interleave). Singleton queue stays the duplicate guard. | Mirrors the existing Hiring loop; Gherkin asserts counts and isolation only. |
| AR-7 | Summary gate | Summary Candidate's own Stack posts row, same `CandidateTx`; the `verified` field name kept so email code is unchanged. | AC 4; smallest change. |
| AR-8 | Rollback | Path A: delete the 0022 `kysely_migration` row, start the previous image; shared row untouched so the Operator keeps being read. `down` is development only. | Matches earlier epics' DevOps practice. |
| AR-9 | Contract version | v1.21.0, documentation-only (no schema change). | The behaviour of a documented route changes. |
| AR-10 | Job failure semantics | A per-Candidate Stack posts failure is logged and recorded as `"failed"` in the run result, not rethrown; only a whole-loop failure (e.g. the Candidate list query) is rethrown after the Hiring loop. `runScheduled` returns `{ stack: StackRunEntry[], hiring: HiringRunEntry[] }`. | One Candidate's error must not mark every run failed; matches the Hiring loop. EPIC-0007 HAF:783/788 tests change accordingly. |
| AR-11 | Gherkin README (a): how a scheduled time that fires twice reads each feed once | Existing guard, no new code: pg-boss cron files one job per occurrence (60 s `singleton_on` slot + occurrence `singletonKey`, unique `job_i4`), the `singleton` queue allows one active job (`job_i2`), `retryLimit: 0`, `batchSize: 1`. No code may `send` to `stack-posts.read`. QA tests through the scheduling path, not by calling `runScheduled()` twice. | Grounded in `origin/main` `d5dbf1b` and pg-boss 12.38 source. |
| AR-12 | Gherkin README (b): migrate before the new worker during deploy | Confirmed: compose `depends_on: migrate: service_completed_successfully` plus the `SCHEMA_MARKERS` start-up refusal. The old worker may run during migrate on the old rule; 0022 is one transaction; a worker killed mid-run is not retried and the singleton blocks a second job for the slot. Never recreate `worker` with `--no-deps`. | At most one request per feed per scheduled time across the deploy. |

## Backend contract additions (2026-10-28 02:30 UTC, provisional)

Decisions the Backend Engineer made in contract mode (`api-contract.md`, v1.21.0) without the owner. All **provisional**.

| ID | Question | Provisional decision | Why |
|---|---|---|---|
| BE-1 | Log line for a Stack posts record save | `Stack posts feed verification saved for Candidate <candidateId>`; the basis is never logged. | Gherkin `stack-feed-own-record:375` needs a save log with the Candidate id; mirrors the Hiring line. |
| BE-2 | What the PUT returns | The caller's row and feeds read back in the same `CandidateTx` as the upsert (one snapshot), not a second transaction. | Mirrors `HiringPostsRepository.saveVerification`; `updatedAt` in the response is this save's. |
| BE-3 | Answer to `DELETE /v1/stack-posts/alert-feeds/verification` | 400 `bad_request` (it matches the existing `DELETE alert-feeds/:id` route and is not a UUID); no new route. `POST`/`PATCH` on the path are 404. | No route clears a record; reuses existing routing, no contract addition. |
| BE-4 | Code for an expired or revoked session on the PUT (Gherkin says `unauthenticated`) | Keep the existing guard: 401 `session_expired` when a cookie is present but the session row is gone; 401 `unauthenticated` only with no cookie. Raised as BLOCKER[gherkin] G-1. | Changing the global guard is out of scope; EPIC-0005 Gherkin already asserts `session_expired`. |
| BE-5 | Cross-Candidate registry text | GET: "own list + own verification (EPIC-0008)"; PUT: "own record, no ID (EPIC-0008)"; POST proof adds "A's record never lifts B's 409". Exact strings in `api-contract.md`. | AC 6.3; mirrors the Hiring entries. |
| BE-6 | A query parameter or header naming another Candidate on the PUT | Ignored; 200 with the caller's own record. A body key is a strict-schema 400. | Gherkin `stack-feed-isolation:62`; the row is keyed by session only. |
| BE-7 | Whitespace-only basis inserted directly into the new table | The table refuses only `""` and over 500 (same check as `hiring_feed_verification` and the legacy table); the API trims first. QA uses `""` for the "blank after trimming" row of `stack-feed-migration:261`. | Copying the 0021 check verbatim (AR-1); a trim check would diverge from Hiring. |
| BE-8 | v1.21.0 doc-comment edits in `packages/contracts/src/stack-posts.ts` | Header line, v1.20.0 block wording, comments on `ALERT_FEED_VERIFICATION_PATH` and `alertFeedsResponseSchema.verification`; no code change. Exact text in `api-contract.md`. | AR-9: the version must show in the source history. |

## Backend implementation (2026-10-28 04:40 UTC, provisional)

Decisions the Backend Engineer made in implementation mode without the owner. All **provisional**.

| ID | Question | Provisional decision | Why |
|---|---|---|---|
| BE-9 | `stack-feed-scheduled-reads:296` (a feed removed during her run is not read after its removal) | The Stack posts reader checks `feedExists` before each feed's first request, not only between retries. One extra indexed read per feed per run. Hiring reader untouched (Hiring `src/` is out of scope). | The feed list is read once at the start of her run; without the check a feed removed while an earlier feed was being read still got one request. The contract map row said "EPIC-0005 removal handling unchanged", which did not satisfy the scenario's "no request after removal". |
| BE-10 | Overrun warning count with two loops | `warnIfOverrun` reports `max(stack Candidates, hiring Candidates)` as "Candidates" and the elapsed time of both loops. | The run now has two per-Candidate loops; the time already covered both. |
| BE-11 | Whole-loop Stack posts failure log line | `Stack posts reads failed: <safeErrorSummary>`, then rethrown after the Hiring loop. Per-Candidate failure: `Stack posts read for Candidate <id> failed: <safeErrorSummary>`. | SFS:203/:211; mirrors the Hiring lines; never a message or URL. |
| BE-12 | EPIC-0002 Candidate deletion (`stack-feed-isolation:114`, `stack-feed-migration:284`) | No deletion service exists yet on `origin/main`; tests prove the `on delete cascade` the deletion relies on by deleting the `candidate` row. | Schema behaviour is what the scenario needs; the service is EPIC-0002 slice F. |
| BE-13 | 0021-only historical migration tests (`hiring-posts-security` P3-17 and `qa-hiring-isolation` 0021 copy test) | Scoped to migrations `<= 0021-hiring-posts`, like the existing 0020 test; they still prove 0021 alone. | Running 0022 there would copy the shared row into a new table those tests do not assert on. |
| BE-14 | `api-contract.md` map row `stack-feed-own-record:342` | Corrected to the contract's own "Record cannot be deleted" table (DELETE 400, POST/PATCH 404, PUT missing/null 400). | Gherkin r1 README noted the mismatch; the orchestrator asked for this one fix. |

## Frontend decisions (2026-10-28 03:50 UTC, provisional)

Made by the Frontend Engineer on `feat/epic-0008-fe` without the owner. All **provisional**.

| ID | Question | Provisional decision | Why |
|---|---|---|---|
| FE-1 | Where the shared dialog focus logic lives | Extracted the EPIC-0007 Hiring open state and first-record pending-focus logic into `features/manage-alert-feeds/model/use-permitted-use-dialog.ts`; both sections use it. Hiring behaviour is unchanged and its suite passes. | The task says reuse the built Hiring pending-focus logic (P3-G-06); one copy keeps both views in step. |
| FE-2 | Focus after removing the last saved feed in the read-only variant | The section watches the saved-feed count while `verification === null` and focuses the Record button when it drops to 0. `FeedsList` and its confirm dialog unmount with the last feed, so they can't move focus there. | Design-spec component inventory and SFM:155: "focus goes to the Record button". |
| FE-3 | Stale `409 alert_feeds_not_verified` on Stack posts registration | The feeds list now refetches for both lists (was Hiring only), so the panel replaces the form. | Design-spec S2 step 9; SFRG:76. |
| FE-4 | Posts note placement | `SectionNote` above the first row inside `#posts` on every page, with the ghost link "Go to Alert feeds" that scrolls to and focuses the heading. It shows only when `verification === null` and the page has rows. | Design-spec S3 step 2, B2 wireframe; SFM:170. |
| FE-5 | EPIC-0005/0007 tests that asserted retired Stack posts strings | Rewrote only the assertions the EPIC-0008 specs change: the not-recorded panel and Posts empty state copy, the recorded line (date only), focus after a first record (Feed URL, not Update), the dialog strings, the pause note, and HAF:697's Stack posts side. Each rewritten assertion has an `EPIC-0008 rewrite` comment that cites its scenario. | Role rule: change existing tests only where the approved specs require it. |

## Merge note: `origin/main` `a16ccdc` (EPIC-0002 A2, PR #51; FU-1, PR #52), 2026-10-28

Made by the Backend Engineer as integration owner. Provisional, like the rest of this file.

| ID | Question | Decision | Why |
|---|---|---|---|
| MG-1 | Migration number | `0022-alert-feed-candidate-verification` becomes `0024-alert-feed-candidate-verification` (file, marker, `migrationsFor`, `SCHEMA_MARKERS`, every test and doc that named it). | D19: A2 merged first with `0022-candidate-binding` and `0023-runtime-no-temporary`. 0024 has never run on production. |
| MG-2 | Contract version | v1.21.0 becomes v1.22.0 (`packages/contracts/src/stack-posts.ts` comments, `api-contract.md`, `architecture.md`, code comments, EPIC-0001 changelog row). | D19 applied to the version: A2 took v1.21.0. No schema, field, code or message change. |
| MG-3 | 0024's policy and copy under A2's binding | The `<table>_candidate` policy is the one A2's 0022 gives every Candidate table (`candidate_id = (select public.bound_candidate()) and candidate_id = eve.candidate_id`), so it stays byte-equal to `stack_post`'s and `hiring_feed_verification`'s. The Operator copy calls `public.bind_candidate(operator)` with its `set_config`. | Architecture already said to copy `stack_post`'s policy as it stands on `main` if A2 merged first. With 0022's text the copy needs the binding, or forced RLS refuses the insert. |
| MG-4 | Shared-record design superseded | Owner decisions D12 and D15 (EPIC-0007, confirmed 2026-10-27) supersede EPIC-0002's r5-addendum K6 and D24 for Stack posts: there is no installation-wide Stack posts record, `PUT /v1/stack-posts/alert-feeds/verification` has no role check and no `@OperatorOnly()`, and D24's "withhold the basis from invitees" no longer applies because each Candidate sees only their own basis. In A2's 404 registry that route is `own-scope` (was `operator-only`) and runs the generic HTTP check against A's sentinel-marked own row. A2's five `@OperatorOnly()` shared catalog writes (D27) are untouched. | The owner's later decision replaces the earlier shared design. |
| MG-5 | Scheduled Stack posts read under A2's job rules | Kept as `tenant.eachCandidate` inside the shared singleton cron queue (`sharedQueue` + `workShared`, A2's API), the same fan-out the merged Hiring loop uses. `CandidateJobRunner` is not used. | `CandidateJobRunner` registers handlers for Candidate queues whose jobs carry a `candidateId`; the cron job carries none, and A2 kept the Hiring fan-out on `eachCandidate` in F-CR-06. One fan-out pattern for both loops. |
| MG-6 | Tests from both sides | Kept all. Numbering updated. Raw runtime-role scopes in EPIC-0008 tests now call `bind_candidate` with `set_config`, as A2 did for EPIC-0007's tests (F-CR-06). EPIC-0008's two scheduled-read specs take `candidateStorageDir`. A2's chain tests (`multi-candidate-migration`, `qa-migration-seed`) leave 0024 out with 0020 and 0021. `qa-hiring-isolation`'s 0021 test runs the full chain again (main's form) and lists 0024 after A2's two migrations. | Merge semantics only. |

## Owner decision after merging main (2026-10-28 ~10:40Z)

- **OWN-1 (confirmed by owner):** invitees learn the global pause from the feeds responses, not from `GET /v1/controls`. Since EPIC-0002 A2, that endpoint is behind the `spend` feature, so invitees get a 409 until slice D. `GET /v1/stack-posts/alert-feeds` and `GET /v1/stack-posts/hiring-feeds` both gain `globalPaused: boolean`. It is the pause flag only, with no spend data. The Alert feeds and Hiring feeds pause notes read it, which fixes E8-23 and the same gap in Hiring on main.

## Hardening batch (2026-10-29)

| ID | Question | Decision | Why |
|---|---|---|---|
| CR-E8-02 | Do a skipped Candidate's Stack posts age out? | Owner decision 2026-10-29: yes. `StackPostsReader` applies retention on both skip paths (`skipped_unverified` and `skipped_global_pause`) and records `posts_deleted` on the skipped run. Global pause: retention still runs (engineering decision under the owner's direction). It deletes only that Candidate's own posts and run rows past the EPIC-0005 caps, makes no request, calls no AI and spends nothing, so it is housekeeping, not automation. Not-active Candidates are unchanged (no run row, no retention). Hiring posts are not changed in this batch. | C-SP-POSTS-UNVERIFIED-NOTE says "These posts stay until they age out"; without this, an invitee without a record kept every post and every run row forever. The global pause stops reads and paid work (EPIC-0005 AC 6.x); keeping retention on during it keeps the 90-day / 2,000 promise and bounds the table. Tests: `stack-feed-scheduled-reads.int-spec.ts` "retention runs when her read is skipped". |

## Owner decisions 2026-10-29 17:29Z

| ID | Decision | Status |
|---|---|---|
| OWN-2 | Stack posts retention keeps running during the global pause (CR-E8-02 engineering decision above). | Confirmed by owner. |
| OWN-3 | Pending sign-in and request-access buttons keep dimming while pending (focusable disabled `Button` with `data-disabled`, commit e67c5e4). | Confirmed by owner. |
| OWN-4 | Hiring posts are pruned the same way as Stack posts when a Hiring read is skipped (no own record, or the global pause): `HiringPostsReader` applies Hiring retention (90 days, then the newest 2,000; run rows older than 90 days) for that active Candidate and records `posts_deleted` on the skipped run. Not-active Candidates are unchanged. | New. Supersedes "Hiring posts are not changed in this batch" in CR-E8-02. |
| OWN-5 | A Candidate record stuck in `checking` is recovered after 15 minutes. | New. Implemented in a separate PR. |
