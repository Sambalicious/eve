# EPIC-0008 Stack posts Alert feeds per Candidate: Gherkin index (r0)

Inputs: `../prd.md`, `../overnight-decisions.md` (OD-1 to OD-7, plus GH-1 to GH-6 added by this pass), style from EPIC-0007 `gherkin/hiring-alert-feeds.feature` (r6) and EPIC-0005 `gherkin/alert-feed-verification.feature`.

Shared terms, people and the copy rule are defined once, in the header of `stack-feed-own-record.feature`. Every file uses them.

| File | Scenarios | Outlines | ACs |
|---|---|---|---|
| `stack-feed-own-record.feature` | 41 | 12 | 1.1-1.6, 6.2, 8.1 |
| `stack-feed-registration-gate.feature` | 21 | 4 | 2.1-2.3, 6.1, 7.2 |
| `stack-feed-scheduled-reads.feature` | 28 | 4 | 3.1-3.5, 6.1, 6.4, 8.1 |
| `daily-summary-stack-gate.feature` | 16 | 3 | 4.1-4.2, 6.1, 6.2, 1.6 |
| `stack-feed-migration.feature` | 28 | 3 | 5.1-5.7, 6.3 |
| `stack-feed-isolation.feature` | 17 | 2 | 6.1-6.4, 8.2 |
| `stack-feed-copy-and-unchanged.feature` | 16 | 3 | 7.1-7.3, 8.1, 6.2 (Hiring unaffected) |
| **Total** | **167** | **31** | every AC 1.1 to 8.2 has at least one scenario |

All 167 are automatable; none is `@manual`.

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

## Notes for downstream roles

- **Copywriter:** scenarios quote the built EPIC-0005 strings with their C-SP-* keys. Where the EPIC-0008 deck changes a C-SP-VERIFY-* or C-SP-POSTS-EMPTY-UNVERIFIED-* string, or the 409 message, the deck wins and the key stays the assertion (GH-1). The banned list is in the header of `stack-feed-copy-and-unchanged.feature` (GH-2).
- **Architect:** confirm (a) the scheduled-job duplicate guard stays the singleton queue (`stack-feed-scheduled-reads.feature` duplicate scenario), (b) the deploy runs migrate-and-grant before the worker starts, so the overlap scenario in `stack-feed-migration.feature` holds, (c) OD-6 order; scenarios assert isolation and counts only.
- **QA:** the AC 6.4 pair is `stack-feed-isolation.feature` "A records and B is still refused…" and "B records and both are read…".

## Blockers

None.
