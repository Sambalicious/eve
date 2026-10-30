# EPIC-0008 Stack posts Alert feeds per Candidate: Gherkin index (r3)

Inputs: `../prd.md`, `../design-spec.md` (S1 to S4, feedback matrix, copy slots), `../overnight-decisions.md` (OD-1 to OD-7, OD-D1 to OD-D8, plus GH-1 to GH-6 added by this pass), style from EPIC-0007 `gherkin/hiring-alert-feeds.feature` (r6) and EPIC-0005 `gherkin/alert-feed-verification.feature`.

Shared terms, people and the copy rule are defined once, in the header of `stack-feed-own-record.feature`. Every file uses them.

| File | Scenarios | Outlines | ACs |
|---|---|---|---|
| `stack-feed-own-record.feature` | 41 | 12 | 1.1-1.6, 6.2, 8.1 |
| `stack-feed-registration-gate.feature` | 21 | 4 | 2.1-2.3, 6.1, 7.2 |
| `stack-feed-scheduled-reads.feature` | 28 | 4 | 3.1-3.5, 6.1, 6.4, 8.1 |
| `daily-summary-stack-gate.feature` | 16 | 3 | 4.1-4.2, 6.1, 6.2, 1.6 |
| `stack-feed-migration.feature` | 33 | 4 | 5.1-5.7, 6.3 |
| `stack-feed-isolation.feature` | 17 | 2 | 6.1-6.4, 8.2 |
| `stack-feed-copy-and-unchanged.feature` | 17 | 3 | 7.1-7.3, 8.1, 6.2 (Hiring unaffected) |
| **Total** | **173** | **32** | every AC 1.1 to 8.2 has at least one scenario |

All 173 are automatable; none is `@manual`.

## Scenarios in earlier epics that EPIC-0008 supersedes

These assert the shared record or the Operator-only save. EPIC-0008 does not edit EPIC-0005 or EPIC-0007 files; QA rewrites the matching tests to the per-Candidate rule and lists them in the EPIC-0008 test plan (AC 8.2).

- EPIC-0005 `alert-feed-verification.feature`: "The verification is one installation-wide record with no candidate identifier" is superseded by `stack-feed-migration.feature` "The table holds at most one row per Candidate" and `stack-feed-isolation.feature`. Every other scenario in that file still holds, read per Candidate: "the Alert feed verification is recorded" means the signed-in Candidate's own Stack posts record.
- EPIC-0005 `alert-feeds.feature`, `daily-summary*.feature`, `posts-list.feature`: "the Alert feed verification is recorded" now means the Candidate's own Stack posts record.
- EPIC-0007 `hiring-alert-feeds.feature`:
  - HAF:706 "The shared EPIC-0005 verification write stays Operator-only": superseded by `stack-feed-own-record.feature` "The Stack posts permitted-use save has no role check".
  - HAF:715 "The Operator's EPIC-0005 verification write is unchanged…": superseded; the save is per Candidate.
  - HAF:686 and HAF:697: their Stack posts steps ("refused … as in EPIC-0005", "still shows … Record verification") now depend on her own Stack posts record, not the shared record. The Hiring halves still hold and are restated in `stack-feed-own-record.feature` (separation section).
  - HAF:678 and HAF:722 still hold (the legacy shared record never enables Hiring, and Hiring got no copy).
  - Every Given "the shared EPIC-0005 Alert feed verification is recorded" used to enable a Stack posts registration (cross-list, cap and race scenarios) now reads "she has her own Stack posts record". HAF:251 (the Stack posts check-order Outline, row 1) reads "she has no Stack posts record of her own".
  - HAF:788 Outline: "the Stack posts read" becomes "a Candidate's Stack posts read"; restated with per-Candidate rows in `stack-feed-scheduled-reads.feature`.
  - HAF:319 Outline: the `shared` column has no effect on the Hiring panel and still holds.
- EPIC-0007 `daily-summary-hiring.feature`: DSH:222, DSH:239, DSH:267 and DSH:319 use the shared record to gate the Stack posts parts; that column now means her own Stack posts record. Restated in `daily-summary-stack-gate.feature` "The Stack posts parts follow only her Stack posts record…".

## Design-spec feedback matrix coverage

Every row of `../design-spec.md` "Feedback matrix" has a scenario: not recorded with no feeds (own-record, empty-state Outline), not recorded with saved feeds, removing the last legacy feed, Posts note (migration), recorded line and Update (own-record), global pause note (copy), every dialog field error, save success, 4xx and 5xx failures (own-record), stale 409 (registration-gate), Posts empty not-recorded (copy). The no-feeds and waiting Posts empty states are unchanged EPIC-0005 behaviour.

## Notes for downstream roles

- **Copywriter:** scenarios use the design-spec slot keys. New and changed slots quote the design spec's placeholder intent, mirrored from the built Hiring strings; reused slots quote built EPIC-0005 text. The deck wins for text; the key stays the assertion (GH-1). Retired slots must not render. The banned list is in the header of `stack-feed-copy-and-unchanged.feature` (GH-2).
- **Architect:** confirm (a) the scheduled-job duplicate guard stays the singleton queue (`stack-feed-scheduled-reads.feature` duplicate scenario), (b) the deploy runs migrate-and-grant before the worker starts, so the overlap scenario in `stack-feed-migration.feature` holds, (c) OD-6 order; scenarios assert isolation and counts only.
- **QA:** the AC 6.4 pair is `stack-feed-isolation.feature` "A records and B is still refused…" and "B records and both are read…".

## r1 (2026-10-28): BLOCKER[gherkin] G-1 from `../api-contract.md` v1.21.0

Changed scenarios are tagged `@r1`. Scenario counts are unchanged (173).

- `stack-feed-own-record.feature` "A save with an expired session is refused and records nothing": expects 401 `session_expired` with the existing message (the global sign-in check, as EPIC-0005 `stack-posts-page.feature` asserts), not `unauthenticated`. G-1.
- `stack-feed-own-record.feature` "A Candidate whose access is revoked cannot save a Stack posts record": expects 401 `session_expired`; the refusal comes from revocation ending her sessions (contract N-1). G-1.
- `stack-feed-own-record.feature` "Her recorded Stack posts check cannot be deleted": "not served by any method" is replaced by the contract's answers: DELETE on the permitted-use path 400 `bad_request` with no field errors (BE-3), POST and PATCH 404 `not_found`, PUT with missing or null fields 400 with both `missing` field errors; record unchanged. Follows the contract's "Record cannot be deleted" table; its scenario map row for `:342` still says 404 for every method and should be read as that table.
- `daily-summary-stack-gate.feature` the two byte-identical scenarios: also assert the summary data keeps the field `verified` (true with her own record, false without), as the contract fixes.

No other scenario conflicts with the contract: the no-session refusals (own-record Outline, Alert feeds list, registration gate) stay `unauthenticated`, and isolation "no test expects … 404" matches the removed 404.

## r2 (2026-10-28): owner decision OWN-1 and code review CR-F1, CR-F2

Inputs: `../overnight-decisions.md` OWN-1, `../api-contract.md` r2 (`globalPaused` on the Alert feeds and Hiring feeds responses), `.runs/epic-0008-followup/reports/code-review.md` CR-F1 and CR-F2 (QA gate QG-F1, QG-F2). Changed or added scenarios are tagged `@r2`. Scenarios: **173 before, 175 after** (+2). Outlines: 32 before, 34 after. Where r2 conflicts with r1 or the index above, r2 wins.

1. **The feeds responses hold `globalPaused`.** `stack-feed-own-record.feature` "The Alert feeds list has exactly the fields verification, feeds, limit and globalPaused and no role field" (was "…verification, feeds and limit…") and `stack-feed-copy-and-unchanged.feature` "The Hiring permitted-use panel, save and response are unchanged" now expect the four fields. The flag is the global pause only: the own-record scenario also asserts no `globalPausedAt`, cost pause or spend figure.
2. **New Outline** `stack-feed-own-record.feature` "The Alert feeds list carries the global pause flag for every Candidate": an invited Candidate without the `spend` feature gets `true` while the global pause is on, `false` while it is off, and `false` when only the cost ceiling has paused paid work.
3. **New Outline** `stack-feed-copy-and-unchanged.feature` "The Alert feeds and Hiring Alert feeds pause notes follow the header pause control without a reload" (CR-F1): after the Operator pauses or resumes from the header, C-SP-PAUSED (Stack posts view) and C-HP-PAUSED (Hiring view) appear or disappear with no reload, focus change or navigation.
4. **Same revision in EPIC-0007:** `hiring-alert-feeds.feature` r7 (see `EPIC-0007-hiring-posts/gherkin/README.md`).
5. **Line numbers moved** in both files. Regenerate any `FILE:line` map.

| File | r1 | r2 | Outlines r2 |
|---|---|---|---|
| `stack-feed-own-record.feature` | 41 | 42 | 13 |
| `stack-feed-copy-and-unchanged.feature` | 17 | 18 | 4 |
| other five files | 115 | 115 | 17 |
| **Total** | **173** | **175** | **34** |

All 175 are automatable; none is `@manual`.

## r3 (2026-10-29): retention on a skipped read (CR-E8-02, OWN-2, OWN-4)

Inputs: `../overnight-decisions.md` CR-E8-02 and "Owner decisions 2026-10-29 17:29Z" (OWN-2: Stack posts retention keeps running during the global pause; OWN-4: Hiring posts the same), `../api-contract.md` (Scheduled run: both skip paths apply retention and record `posts_deleted`). Added scenarios are tagged `@r3`. Scenarios: **175 before, 179 after** (+4). Outlines unchanged (34). Where r3 conflicts with r2, r1 or the index above, r3 wins.

1. **New section** "Retention on a skipped read" in `stack-feed-scheduled-reads.feature`: a Candidate without her own record has posts older than 90 days and beyond the newest 2,000 deleted with no request, and the skipped run records the count; posts within the limits are kept; only that Candidate's posts are touched (a revoked Candidate keeps hers and gets no run row); during the global pause every active Candidate's posts still age out.
2. **Same revision in EPIC-0007:** `hiring-posts.feature` r8 adds the four matching Hiring scenarios (see `EPIC-0007-hiring-posts/gherkin/README.md`).
3. **Line numbers moved** in `stack-feed-scheduled-reads.feature`. Regenerate any `FILE:line` map.

| File | r2 | r3 | Outlines r3 |
|---|---|---|---|
| `stack-feed-scheduled-reads.feature` | 28 | 32 | 4 |
| other six files | 147 | 147 | 30 |
| **Total** | **175** | **179** | **34** |

All 179 are automatable; none is `@manual`. Tests: `apps/api/test/stack-feed-scheduled-reads.int-spec.ts` "retention runs when her read is skipped".

## Blockers

None.
