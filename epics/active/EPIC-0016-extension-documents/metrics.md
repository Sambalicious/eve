# Extension documents (ADR 0016 slice 2): worker metrics

Tracking starts when the Sonnet lead took over scope, 2026-11-14. Slice 1 carry-over is listed
separately and is not counted here.

| metric | value |
|---|---|
| worker_tasks | 1 dispatched (Flash, cancelled mid-run, ~800 lines retained); 1 re-dispatched under the lead brief |
| rewrites | 0 |
| self_fixes | 0 |
| advisor_calls | 0 (Opus gates planned: security + api-contract, then code review; escalation only on evidence) |
| advisor_share | 0 / (1 + 0 + 0) = 0 |
| rewrite_rate | 0 / 1 = 0 |
| scoping | 1 Sonnet lead session |
| policy deviations | scoping, brief and contract design authored on the worker tier; corrected by the lead |

## Decisions recorded with the lead approval

- Live employer checks: fixtures only from now. Any real-document test on a live form is the Candidate's, by hand.
- Document approval: whole plan, as in slice 1. A file is skipped by removing it on the employer page.
- Copy and review-row design: owned by the lead.

## Slice 1 carry-over (not counted above)

- 4 Opus (proxy) review rounds.
- 1 review on a free third-party model, not approved, not counted.
- #150 merged by the worker-tier orchestrator before the final Opus verdict.
