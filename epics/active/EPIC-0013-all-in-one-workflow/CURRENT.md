# EPIC-0013 current digest (all-in-one job search)

Status: slices S1–S3 merged to main and deployed to the local stack; S4 is owner configuration
(hiring-post alerts). No open PR. api healthy, migrations 0035–0038 applied, `lead` table present.
Latest main at the time of writing: `3d36603b` (#98).

## Latest files
Paths relative to this folder. Read only what a task names.

| Artifact | Path | Contains |
|---|---|---|
| scope | scope.md | Owner goal, S1–S4, out of scope (bots, scraping, hidden-row retries), inherited constraints |
| decisions | design-decisions.md | D1 manual lane, D2 label, D3 retry, D4 top-right toast, D5 tenure, D6 pipeline stages, D7 placement |
| contract changelog | ../EPIC-0001-job-application-assistant/api-contract.md | v1.28.0 (manual lane), v1.28.1 (retry), v1.29.0 (leads) |

## Key owner decisions
Sources: this file and design-decisions.md.
- Manual-apply postings become preparable and stay manual (D1); tab and badge read "Manual apply" (D2).
- Transient failed checks retry once after 10 minutes; hidden rows are left alone (D3).
- App toasts top right from 768px; mobile rule unchanged (D4).
- Years prerequisites are computed from the profile; qualifiers stay fail-closed (D5).
- Pipeline: four stages, one Closed column, one-click applied with Undo (D6).
- Posts lane: Google Alerts RSS, hiring queries only for now; Wellfound/Otta via email + paste; no bots (D7, scope).

## Heading index (line numbers)
scope.md: 1 title; 3 owner goal; 9 in scope; 16 out of scope; 22 inherited constraints.
design-decisions.md: 1 title; 6 D1; 16 D2; 20 D3; 28 D4; 34 D5; 41 D6; 49 D7.
