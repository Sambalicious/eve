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
