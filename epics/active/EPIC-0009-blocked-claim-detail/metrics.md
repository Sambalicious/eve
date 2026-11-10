# EPIC-0009 metrics

Built only from the run reports in `RUN_ROOT/reports/` and `RUN_ROOT/metrics.md` (2026-11-10 gate run). Where a report does not say, the cell reads "unavailable".

| metric | value | source |
|---|---|---|
| worker_tasks | 0 dispatched through the worker-routing path in the gate run. The product code was written earlier by the Flash orchestrator under OD-6 (commits `635a8656`, `da603b84`, `28f5c7dd`); how many sub-tasks that was is unavailable | `RUN_ROOT/metrics.md` |
| rewrites | 0 recorded in the gate run; unavailable for the earlier Flash run | `RUN_ROOT/metrics.md` |
| self_fixes | 2 recorded in the finalization run (split an over-wide commit; Designer F1 text colour). Lead repairs 1 to 3 are lead-tier fixes after gate findings, not self-fixes | `RUN_ROOT/metrics.md`, `lead-repair*.md` |
| advisor_calls | Opus gate sessions: 3 (QA gate, Designer review, independent code review). Security candidate review, the QA, Designer and Security rechecks, and the repairs ran on the lead tier (Sonnet 5.5) | `qa-gate.md`, `designer-review.md`, `code-review.md`, `security-review.md`, `*recheck*.md` |
| advisor_call reasons | Gates (QA, Designer, code review) per AGENTS.md "Worker routing and metrics"; no advisor call for diagnosis or design | same |
| advisor_share | unavailable; `RUN_ROOT/metrics.md` records 0 / (0 + 1 + 0) = 0 for the finalization run alone, before the gate sessions | `RUN_ROOT/metrics.md` |
| rewrite_rate | 0 / 0 (no worker task with a rewrite request recorded) | `RUN_ROOT/metrics.md` |
| lead repair waves | 3 (`lead-repair.md`, `lead-repair-2.md`, `lead-repair-3.md`) | reports |

## Process notes

- `pnpm agents:boundary` exits 1 on this branch. Expected: a path check against lead-owned paths. The Flash tier authored them under OD-6, before the tier rules tightened.
- `backend-spec.md` was never written (OD-6 brief that did not land).
- About 440 surviving Flash-era product lines remain (see `CURRENT.md`, Provenance). The owner's acknowledgment covers all of them.
- The code review found CR-4 to CR-7 (advisory); they are tracked in eve issue #105 and not fixed here.
