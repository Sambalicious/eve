# EPIC-0010 independent code review r1 (run epic-0010-d, task review, check independent-review)

Fresh reviewer session. I wrote none of the candidate, its tests, or the QA report. I made no edits to the repository.

## Findings

### CR-r1-01 (Low, advisory): cleanup in the honest-scope test is skipped when an assertion fails
- **Where:** `apps/api/test/pasted-description-migration.int-spec.ts:124-131`.
- **Trigger:** If `expect(seen).toContain(own)` or `toHaveLength(2)` fails, the invitee's private row is never deleted. The later tests then fail too, because they assume exactly one shared row plus the operator's row (`:139`, `:152`, `:164`, `:175`), and the real failure is buried among them.
- **Impact:** Diagnostics only. The database is per-file and is dropped in `afterAll` (`:49-53`), so no state leaks out of the file. The tests prove the right things when they pass.
- **Fix:** Wrap the assertions in `try { … } finally { delete … }`, or insert the row in a transaction that rolls back. Optional.
- **Owner:** backend-engineer.

### CR-r1-02 (Low, advisory, documentation): threat-model C-01 still quotes the r1 policy text "exactly"
- **Where:** `epics/active/EPIC-0010-pasted-job-description/threat-model.md:44` (T10-1, C-01).
- **Observation:** C-01 asks for the policy text "exactly as above", and "above" is the r1 predicate. Read literally, a Security re-review would fail the r2 migration. `architecture.r2.md:82` already says T10-1/C-01 is superseded on this point. ADR 0013 was updated (`docs/adr/0013-candidate-private-pasted-postings.md:21`), but the threat model was not.
- **Fix:** In the Security candidate re-review, check C-01 against `architecture.r2.md`, or record the supersession in a `threat-model.r1.md`.
- **Owner:** security.

No blocking findings.

## CR-02 resolution
**Resolved.** `apps/api/src/db/migrations/0031-pasted-description.ts:35-37,68-70` now builds `using` and `with check` from the same expression: `owner_candidate_id is null or (owner_candidate_id = (select public.bound_candidate()) and owner_candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid)`. I compared it with `0022-candidate-binding.ts:29-30,85-87`. It has the same conjuncts and the same `(select …)` initPlan form, so `bound_candidate()` is evaluated once per statement, not once per row. It matches the predicate in `architecture.r2.md:62,82` and ADR 0013 line 21. If code changes `eve.candidate_id` inside a Candidate transaction, it can now only narrow what that transaction sees in `job_posting`, as with the `<table>_candidate` policies.

## Migration correctness
- **Ordering:** 0031 runs after 0022, so `public.bound_candidate()` exists. `bound_candidate()` is granted to `public` in 0022 and again in `database-roles.ts:149`, which survives a restore. The policy is still created last, after columns, CHECKs and indexes. It is the only policy on `job_posting` (`git grep` finds no other), so permissive/restrictive interplay does not arise.
- **Up:** It runs in the Migrator transaction with Postgres transactional DDL. A partial failure rolls back as a whole. `create policy` is not idempotent on its own, which is normal for a one-shot migration.
- **Down:** It did not change. `drop policy if exists` runs first, before the data steps. It is safe to repeat and lossless, as before. The down→up cycle passes (`:170-182`).
- **In-place amendment:** This is acceptable. 0031 is on no `main` ref (`git ls-tree main`/`origin/main` show no 0031). It exists only on epic-0010 branches, as `architecture.r2.md:62` requires. If 0031 reaches `main` before this change, the r2 text must ship as `0032 alter policy`.
- **Runtime callers:** Every non-test writer of `eve.candidate_id` binds in the same statement (`tenant-database.ts:294,330`). `operatorStepWithin` clears the setting afterwards (`:337`), and clearing hides private rows under both r1 and r2. `forShared` and `forInstallation` never saw private rows. So honest application paths behave as they did under r1. Only re-pointed or unbound transactions are narrowed. `docker/test/*.mjs` set the setting unbound, but they predate this change, are unchanged, and are already narrowed by 0022 on every Candidate table.

## Test evidence: do the tests prove their claims?
- **Policy text** (`:116-122`): checks `qual` and `with_check` for both `bound_candidate()` and `eve.candidate_id`. The r1 text would fail it.
- **Re-point** (`:133-149`): bound to the invitee, then re-pointed to the operator with both `set_config` and `set local`. Only the shared row is visible, and a private insert for the operator is rejected with `/row-level security/`, not a grant error. Under r1, the operator's row would be visible and the insert would succeed. This test tells r1 and r2 apart.
- **Unbound** (`:151-159`): with no binding, `pg_current_xact_id_if_assigned()` is null, so `bound_candidate()` is null. The test sees one row and the insert is refused. It also tells r1 and r2 apart.
- **Honest scope** (`:124-131`) and **cleared setting** (`:161-168`) are regression guards, not discriminators. QA labels them the same way.
- **Positive `WITH CHECK`** (an owner inserting their own private row through a bound scope) is not tested in this file. It is exercised through `forCandidate` in `pasted-description.int-spec.ts`, inside the full integration project that passed.
- **Cleanup:** failed inserts roll back. The honest test deletes its row, but not in a `finally` block (CR-r1-01). The database is created and dropped per file.
- **Weakening:** the only changed line in an existing test is `visibleTo`, which now binds the way `forCandidate` does. The two existing exact assertions (`:109-110`) are unchanged.

## Verdict and scope
- **Verdict: PASS.** No blocking findings. Two Low advisories.
- **Repository:** job-assistant, worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0010-qag3`, branch `epic-0010/qa-gate-r2`.
- **Comparison:** "since" semantics, direct `git diff 183217d7 c6c4f98e` (base = SHA of the prior review). Candidate is `d06ad53c4429bdc9c5650cadc0e6a0865c0c9dab`. HEAD `c6c4f98e3e7b383a0a4501291b58d6be161ea24e` adds only `test-plan.r2.md`. The working tree was clean at review time.
- **Reviewed paths:** `apps/api/src/db/migrations/0031-pasted-description.ts`, `apps/api/test/pasted-description-migration.int-spec.ts`, `docs/adr/0013-candidate-private-pasted-postings.md`, `architecture.r2.md`, `test-plan.r2.md`.
- **Context read:** `0022-candidate-binding.ts`, `tenant-database.ts`, `database-roles.ts`, `threat-model.md` T10-1, and CR-02 in `code-review.md`.
- **Excluded:** the content of `security-review.md` and `code-review.md`. These are copies of earlier-stage reports, not code, and were already reviewed in their own stages.
- **Unchanged since the prior review:** everything outside this diff. The prior verdict (APPROVE WITH NOTES, `083748bd`) still stands for it.

## Standards and spec coverage
- **Spec:** `architecture.r2.md`, the `job_posting_owner` predicate and the backend instructions at `:62,82`.
- **Conformance:** the predicate, the `for all` clause, forced RLS, creation-last ordering, the updated `visibleTo`, and the re-point and unbound tests all conform.
- **Rules:** `AGENTS.md` and the code-review skill.

## Verification
- **Run locally, at `c6c4f98e` (candidate code is unchanged in it):** `pnpm exec vitest run --project integration test/pasted-description-migration.int-spec.ts` in `apps/api`. Exit 0, 1 file, 8/8 passed (Postgres via Testcontainers).
- **Not rerun by me, inspected only:** the full integration project (160 files, 4630 passed), unit (5767), typecheck and lint. These come from QA `test-plan.r2.md`. Web and e2e are carried over from r1, which is valid because `apps/web`, `apps/e2e` and `packages` have an empty diff.
- **CI:** no exact-SHA CI evidence was inspected.

## Risks and handoff
- **Residual risk:** forced RLS hides private rows from any future unscoped or unbound job. This is accepted in ADR 0013 and is now stricter because it also requires the binding.
- **Next steps:** the Security candidate review on `d06ad53c` (note CR-r1-02). Both advisories are optional.
- This verdict grants no merge or deploy permission.

## TL;DR
PASS on `d06ad53c` for the delta since `183217d7`. Migration 0031 now binds `job_posting_owner` to `bound_candidate()` as well as `eve.candidate_id`, in both clauses. It matches 0022 and architecture.r2 exactly, so CR-02 is resolved. Up and down are correct and ordered, down is unchanged and lossless, and amending 0031 in place is fine because it is not on `main`. The new tests tell r1 and r2 apart (re-pointed setting, unbound connection) and clean up after themselves. I reran the file locally: 8/8 passed. There are two Low advisories: cleanup outside a `finally` block (CR-r1-01), and the threat-model C-01 text is out of date (CR-r1-02). No blockers.
