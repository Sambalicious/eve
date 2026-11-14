# EPIC-0013 — all-in-one job search (scope)

Owner goal, 2026-11-10: "use Eve as my all-in-one job search application. Finding leads through posts and all."

Interpretation: one place where a lead arrives (board, hiring post, pasted description), gets decided
(Good match / Manual apply / Not a match), gets documents when wanted, gets applied to (by Eve or by
hand), and is then tracked by the Candidate's own stage. Nothing about truthfulness changes: documents
still use only approved profile facts.

## In scope (shipped in this epic)

| Slice | What | Landed |
|---|---|---|
| S1 Manual apply lane | The 242 unsupported-ATS postings stop reading as "Not a match": own tab, own badge, prepare documents, stays manual | #94, contract v1.28.0, migration 0035 |
| S2 Automatic retry | A transient failed check is retried once, 10 minutes later; hidden postings are never retried | #95, #96, migrations 0036/0037 |
| S3 Lead pipeline | Saved → Applied → Interviewing → Closed; one-click mark applied with Undo; new `/pipeline` page | #97, #98, contract v1.29.0, migration 0038 |
| S4 Lead sources | Hiring-post lane via Google Alerts RSS (already built; owner is adding feeds). Wellfound/Otta via their email alerts + paste. | configuration, no code |

## Out of scope for now

- Discord/Slack bots: parked by the owner ("decide later"). Requires a bot the owner can install.
- Wellfound/Otta scraping: no API and their terms forbid it; the manual paste path covers the need.
- Re-checking hidden postings: the owner chose to leave hidden rows alone (they are not in the feed).
- Truth-guard rule changes: EPIC-0012 owns those; this epic does not touch `apps/api/src/documents`.

## Constraints inherited from the repo

- A posting Eve cannot submit for stays `apply_mode = manual`; the submission layer refuses to queue or
  send it, and the manual lane must not change that.
- A lead is not an Application: it exists without documents, and deleting the posting deletes the lead.
- Every new table is Candidate-scoped under forced RLS with the 0017 policy; grants come from
  `migrate-and-grant`.
- Migrations are additive and never edited after they are applied; a defect gets a new migration
  (0037 exists for exactly that reason).
