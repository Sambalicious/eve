# Worker metrics (tracking starts 2026-11-08, after PR #78 worker tier)

Counts cover work routed after the worker tier existed. Earlier EPIC-0011 work ran on Sonnet and Opus builders and is not counted.

| metric | value |
|---|---|
| worker_tasks | 1 |
| rewrites | 0 |
| self_fixes | 0 |
| advisor_calls | 1 (QA gate, Opus: mandatory gate) |
| advisor_share | 1 / (1 + 0 + 1) = 0.50 |
| rewrite_rate | 0 / 1 = 0.00 |

## Log
1. Worker task: read-only audit for leftover old copy in apps/web/src (opencode-go/deepseek-v4.1-flash). Reviewed by the lead: hit counts re-checked by grep (Stack posts 39, Hiring Alert feeds 26, Record permitted use 2, Manual Applications 2, Prepared for you 4: all match), and the "AddJobLink is rendered" classification checked (used on the Postings page). One sloppy row (#84, a pointer to other rows, not a hit). Accepted, no rewrite. Two earlier one-line connectivity tests are not counted.
