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
