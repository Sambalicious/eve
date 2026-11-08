# EPIC-0011 Frontend progress log

Worktree epic-0011-fe, branch epic-0011/fe. Dev server port 5201. Backend built in parallel; the web builds against MSW handlers from the contract (apps/web/src/shared/testing/me-api.ts etc.).

| Unit | State | Commit |
|---|---|---|
| Compile fix (offer Outcome, advanced_locked MSW) | done | 5605273b |
| R3 foundation: viewer entity, /v1/me MSW, RequireSession waits for /v1/me, nav-groups, Needs-you strip, Advanced switch, hidden-route note, /pause-and-cost | in progress | |
| R4 status words | todo | |
| R2 /welcome | todo | |
| R1 Home paste front door | todo | |
| R5 /find-jobs and redirects | todo | |
| R6 board and Move to | todo | |
| R8 explanations | todo | |
| Existing tests updated for intended renames | todo | |

## Notes
- Baseline before changes: 22 tests failed by 5s timeouts under full-suite load (automatic-expiry 15, application-records 5, apply-anyway-override-marks 1, pasted-description-records 1). They pass in isolation.
- Hidden-route note: follows architecture D9 (page plus note above it), so a Needs-you link and an email link show real content.
- Needs-you strip shows with Advanced off only; with Advanced on the group items carry the counts.
