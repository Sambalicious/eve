# Security candidate review r1: EPIC-0010 (recheck of SEC-R-06)

Run epic-0010-d, task security, check security-review. Candidate `d06ad53c4429bdc9c5650cadc0e6a0865c0c9dab`, reviewed in worktree `epic-0010-qag3` at `c6c4f98e` (candidate plus QA report test-plan.r2.md, PASS). The reviewer did not write the threat model or the code, and changed no repository files.

Scope: `git diff 183217d7 d06ad53c -- apps docs` (3 files: migration 0031, its integration spec, ADR 0013). Earlier review: `epics/active/EPIC-0010-pasted-job-description/security-review.md` (PASS WITH NOTES on 083748bd).

## Verdict

**PASS WITH NOTES. No blockers.** SEC-R-06 / CR-02 is resolved. C-01 to C-04 did not regress, and the change adds no new risk.

## SEC-R-06 resolution: RESOLVED

| Check | Result | Evidence |
|---|---|---|
| Policy text matches the 0022 pattern | PASS | `0031-pasted-description.ts:35-37,68-70`: `BOUND_CANDIDATE = (select public.bound_candidate())` and `CURRENT_CANDIDATE = nullif(current_setting('eve.candidate_id', true), '')::uuid` are the same expressions as `0022-candidate-binding.ts:29-30`. The owned branch is `owner_candidate_id = BOUND and owner_candidate_id = CURRENT`, in the same order as 0022's `admitted` (`:85`). `using` and `with check` both use the one `OWNER_VISIBLE` fragment, so they cannot drift apart. The only addition is the `owner_candidate_id is null or (...)` branch for shared rows, which the parentheses keep correct. The text matches architecture.r2 and ADR 0013 line 21. |
| Still `for all`, forced, created last | PASS | `up` enables and forces RLS, creates `job_posting_owner for all`, and then only `recordSchemaMarker` runs. |
| Down migration still lossless | PASS (unchanged) | `down` drops the policy first, lifts FORCE, relabels pasted rows as `pasted_link` (still manual), and only then restores the CHECKs. The diff does not touch `down`. The "down keeps every row … then up runs again" test passes. |
| Tests prove the four cases | PASS | `test/pasted-description-migration.int-spec.ts`. **Policy text:** `pg_policies` qual and with_check contain `bound_candidate()` and `eve.candidate_id`. **Honest:** a bound scope sees its own private row plus the shared row. **Re-point:** both `set_config` and `set local` inside a bound transaction leave only the shared row visible, and a private insert is refused with an RLS error. **Unbound:** setting only, with no bind, shows 1 (shared) row and refuses a private insert. **Cleared:** a bound transaction with the setting emptied drops from 2 rows to 1. `visibleTo` now binds the way `forCandidate` does. |

Test runs on the candidate (testcontainers; the eve-* containers were not touched):
- `pasted-description-migration.int-spec.ts` + `candidate-binding.int-spec.ts`: 2 files, 20/20 passed.
- `paste-evaluation-allowed`, `pasted-description`, `qa-check-this-job-paste`, `qa-epic-0010-paste-outcomes`, `qa-epic-0010-paste-validation`, `pasted-description-migration`, `row-level-security`, `tenant-scope-integrity`: 8 files, 239/239 passed.

## C-01 to C-04 regression check

- **C-01:** PASS. The policy text is now the architecture.r2 text, which supersedes the threat-model T10-1 quote (the threat model's r1 wording is outdated on this point only). It is still `for all`, forced and created last.
- **C-02:** PASS. B's `CandidateTx` and `forShared` see 0 rows of A's private posting. `forShared` never sets `eve.candidate_id`, so `CURRENT` is null and the owned branch is false. RLS flags and no-BYPASSRLS are unchanged. The suites above are green.
- **C-03 / C-04:** PASS. The HTTP cross-Candidate tests and the same-link, different-text tests in the pasted and QA suites are green (239/239).

## New-risk check: paths that set `eve.candidate_id` without binding

`grep` for `set_config` / `eve.candidate_id` / `bind_candidate` across `apps/api/src`, excluding migrations:
- `TenantDatabase.forCandidate` (`tenant-database.ts:294`) sets the setting and calls `bind_candidate` in one statement.
- `TenantDatabase.operatorStepWithin` (`:330`) does the same, then clears the setting (`:337`). Once it is cleared, private rows hide again, which is the intended behaviour.
- `forShared` and `forInstallation` never set `eve.candidate_id`, so they already saw no private rows before this change.
- Everything else is the raw-SQL guard (`db/sql.ts`), lint rules and specs that refuse tenant-key SQL outside `src/db`.

No legitimate runtime path sets the Candidate without binding, so none starts silently seeing fewer rows. Shared rows (`owner_candidate_id is null`) stay visible and insertable in every scope, so shared ingest is unaffected. Under `apps/api/test`, only the int specs and `support/qa-stack-feed.ts` set the key directly. Those tests already had to bind for every other Candidate table since 0022, and all of them are green. `(select public.bound_candidate())` is an initplan that runs once per statement, the same cost as on every Candidate table.

No new findings.

## Blockers

None.

## Carried-over notes (unchanged from security-review.md)

- SEC-R-01 (Low): `hasJobBody` and multi-line ATS titles; availability only.
- SEC-R-02 (Medium, availability, POST-LAUNCH): pasted rows left in `checking` after an api restart have no recovery.
- SEC-R-03 (Low): "pasted" is inferred from the `pasted:` requisition prefix; fails closed.
- SEC-R-04 (Medium, accepted POST-LAUNCH): no per-Candidate paste rate limit; bounded by the spend ceilings.
- SEC-R-05 (Low, accepted): bidi and zero-width characters are kept in descriptions; only the Candidate's own view is affected.
- Doc note: threat-model T10-1 / C-01 still quotes the r1 policy. architecture.r2 supersedes it. Update it when the threat model is next revised (not a blocker).

## TL;DR

SEC-R-06 / CR-02 is fixed. The `job_posting_owner` policy now carries the 0022 `bound_candidate()` conjunct next to the `eve.candidate_id` check, in both `using` and `with check`, with the same expressions and order as 0022. It is still `for all`, forced and created last, and `down` is unchanged and lossless. New real-database tests show that re-pointing the setting, setting it without a bind, or clearing it exposes no private posting and refuses private inserts, while an honest bound scope still works. Every runtime path that sets the Candidate also binds, so nothing legitimate loses rows. 259 targeted integration tests pass on the candidate. Verdict: **PASS WITH NOTES**, no blockers; SEC-R-01 to SEC-R-05 carry over unchanged.
