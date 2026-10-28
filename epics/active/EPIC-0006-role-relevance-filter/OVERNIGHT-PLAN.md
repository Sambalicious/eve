# EPIC-0006 overnight plan

Run root: `epics/active/EPIC-0006-role-relevance-filter/`
Controller state: `.runs/epic-0006/run.json` (gitignored)
Base: origin/main `a841b5b`
Branch: `epic-0006/role-relevance` (worktree `../job-assistant-worktrees/epic-0006`)
Check-in: every 45 min via Kilo `schedule_wakeup`. No sleep or polling loops.

## Steps (in order)

| # | Step | Owner | Output |
|---|---|---|---|
| 1 | PRD from decisions D1–D12 | product-manager | `prd.md` |
| 2 | Gherkin, architecture, design spec (parallel) | gherkin, architect, designer | `gherkin/*.feature`, `architecture.md`, `design-spec.md` |
| 3 | Copy deck (age label, settings, hidden counts, retry) | copywriter | `copy-deck.md` |
| 4 | API contract + Gherkin responsibility map | backend (contract session) | `api-contract.md` |
| 5a | Backend: posted_at parse/backfill, target families + seniority in job_criteria, hide rules in query, re-filter migration, retry for evaluation_failed | backend | code + `backend-spec.md` |
| 5b | Frontend: settings controls, age label, hide on tabs, retry action | frontend (+ designer preview) | code + `frontend-spec.md` |
| 5c | DevOps: ANTHROPIC_API_KEY into worker in compose | devops | `devops-config.md` |
| 5d | Threat model | security (session A) | `threat-model.md` |
| 5e | QA test authoring | qa (author session) | tests |
| 6 | Integrate, merge-check vs origin/main (migration numbering vs slice-09 `0015`), QA gate + designer review | orchestrator, qa (gate session), designer | `test-plan.md`, `design-review.md` |
| 7 | Security review + fresh code review (parallel) | security (session B), code-review | `security-review.md`, `code-review.md` |
| 8 | Repairs (max 3 waves) → VERIFIED → open PR (draft→ready) | owners | PR link |
| 9 | Apply re-filter migration to local eve-postgres-1 (hide only) | orchestrator | note in summary |
| 10 | `MORNING-SUMMARY.md` | orchestrator | summary + cost report |

## Actors (three identities each for QA, Security, review)

qa-author, qa-gate, qa-recheck; security-threat, security-review, security-recheck;
review-1, review-2, review-3.

## Morning items (reserved for owner)

- Restart eve worker with key, trigger re-evaluation (real spend, ≈$6 cap).
- Merge PR to main; deploy.
