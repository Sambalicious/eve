# EPIC-0010 QA gate report r2 (step 6a): test plan and execution evidence

Run `epic-0010-d`, task `qa`, checks `affected-scenarios`, `regression`. Independent gate session: it wrote none of the product code or the r2 tests. Candidate `d06ad53c4429bdc9c5650cadc0e6a0865c0c9dab`, verified in worktree `epic-0010-qag3` on branch `epic-0010/qa-gate-r2`. Date 2026-11-07. Previous gate: `test-plan.r1.md` (PASS on `083748bd`).

## Verdict

**PASS** on both checks. No blockers.

| Check | Verdict | Why |
|---|---|---|
| affected-scenarios | **PASS** | The only product change is the `job_posting_owner` policy in migration 0031, now bound per architecture.r2.md (SEC-R-06 / CR-02). The 5 new tests in `pasted-description-migration.int-spec.ts` show each r2 property against real Postgres with the runtime role (see "r2 properties"). All EPIC-0010 integration files pass on the changed policy. |
| regression | **PASS** | Full api integration project: 160 files, 4630 passed, 0 failed. Unit 133 files / 5767 passed. Typecheck and lint clean. No existing assertion was removed or loosened. |

## Selection rationale (Revision loop sizing)

Diff `183217d7..d06ad53c` under `apps/`: `apps/api/src/db/migrations/0031-pasted-description.ts` (policy) and `apps/api/test/pasted-description-migration.int-spec.ts` (tests). Everything else in the range is docs (ADR 0013, architecture.r2, code-review, security-review).

- A migration is a schema change, so the rule requires a full run: the **full** `apps/api` integration project, plus api typecheck, lint and unit.
- `git diff 183217d7 d06ad53c --stat -- apps/web apps/e2e packages` is **empty**. Web, e2e and contracts code did not change, so their results carry over from `test-plan.r1.md` and were not rerun: web 157 files / 3117 passed; e2e 506 tests, 501 passed, 0 failed, 5 skipped by design; e2e support 18 passed; contracts 982 passed; web and e2e typecheck and lint pass. The e2e suite runs the api against real migrations, so the policy change reaches it. It is not rerun because, for the honest bound scope that `TenantDatabase.forCandidate` always opens (`set_config` and `bind_candidate` in one statement, `tenant-database.ts:294,330`), the r2 predicate gives the same result as r1. The full api integration project covers that path through the real routes.

## Execution evidence

Environment: macOS (darwin 24.6), Node v24, pnpm 10.14, Docker, Vitest 5.0.5, Postgres 17 via Testcontainers on a random host port. The live `eve-*` containers (3000/5432) were not touched or targeted. Logs are in the gate session scratchpad `qa/` folder.

| # | Command (cwd) | Exit | Result |
|---|---|---|---|
| 1 | `pnpm exec vitest run --project integration` (apps/api, FULL project, 17:44:20Z to 17:46:23Z) | 0 | **160 files, 4630 passed, 0 failed, 0 skipped** (120 s) |
| 2 | `pnpm --filter @eve/api typecheck` | 0 | pass |
| 3 | `pnpm --filter @eve/api lint` | 0 | pass |
| 4 | `pnpm --filter @eve/api test:unit` | 0 | **133 files, 5767 passed** |
| 5 | `pnpm exec vitest run --project integration test/pasted-description-migration.int-spec.ts test/row-level-security.int-spec.ts test/database.int-spec.ts` (apps/api) | 0 | **3 files, 65 passed** (migration 8, RLS 49, database 8) |

Count reconciliation with r1: 159 files / 4622 + the r1 gate file (3 tests) = 160 / 4625, + 5 new r2 migration tests = 4630. Unit is unchanged at 5767, as expected with no unit-level change.

## r2 properties: do the new tests prove them?

Policy under test: `owner_candidate_id is null or (owner_candidate_id = (select public.bound_candidate()) and owner_candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid)` in both `USING` and `WITH CHECK`.

| Property (architecture.r2) | Test | Does it tell r1 and r2 apart? |
|---|---|---|
| Policy text binds both clauses | "r2 binding: the policy names bound_candidate() and the setting in both clauses" reads `pg_policies.qual` and `with_check` | Yes. The r1 text has no `bound_candidate()`. |
| Honest bound scope still works | "an honest bound scope sees its own private row and the shared row": exactly 2 rows while the operator's private row exists and stays hidden | Shows r2 did not over-restrict. The insert-side (`WITH CHECK`) positive path runs through `forCandidate` in `pasted-description.int-spec.ts` (34) and the `qa-epic-0010-*` files, all green in run 1. |
| Re-pointing the setting cannot move the scope | "re-pointing eve.candidate_id inside a bound transaction…": bound to the invitee, re-pointed to the operator by `set_config` **and** by `set local`. It sees only the shared row, not the operator's private row, and a private insert for the operator is refused with an RLS error | Yes. Under r1 the operator's row would be visible (2 rows) and the insert would pass. |
| Unbound connection gets no private rows | "setting eve.candidate_id on an unbound connection…": 1 row (shared only), and a private insert is refused | Yes. Under r1 the operator's row is visible and the insert passes. |
| Cleared setting | "clearing the setting in a bound transaction…": 2 rows bound, 1 row after `set_config(..., '')` | Not a discriminator (r1 also hid rows when the setting was null). It is a regression guard on the `nullif` path, which is all the property needs. |

**Weakening check.** In the diff, the only removed test line is the body of `visibleTo`, which now also calls `bind_candidate`, the same statement `forCandidate` sends. The two pre-existing assertions that use it (`toEqual([ada, shared].sort())`, `toEqual([shared])`) are unchanged and exact. `row-level-security.int-spec.ts` and `database.int-spec.ts` are unchanged and pass (run 5). Nothing was weakened.

**Gap review (no tests added).** Not covered directly: a bound scope that re-points the setting while the *bound* candidate owns a private row, showing that its own row also disappears. The predicate requires both terms, and the re-point test already shows that neither the bound nor the target candidate's rows leak. This is a hardening note, not a gap in a required property. `UPDATE`/`DELETE` use the same `USING` expression as the select checks (`for all`), so no separate test is needed.

## Changes made by this gate

Only this report. No product code, existing test or new test was changed.

## Environment note

`eve-postgres-1` showed `Exited (255)` and `eve-api-1` unhealthy about 51 minutes before this gate's first command, so the cause predates this session. This gate did not touch them. Testcontainers' ryuk reaper removes the containers this gate started.

## Blockers

None.

## TL;DR

PASS on `d06ad53c`. The full api integration project passes (160 files / 4630, 0 failed), as do api unit (5767), typecheck and lint. The 5 new migration tests prove the r2 binding: the policy text is checked, honest scope works, a re-pointed setting and an unbound connection both see no private rows and cannot insert one, and a cleared setting hides private rows. The re-point and unbound tests would fail under r1. No assertion was weakened. Web, e2e and contracts code is unchanged (empty diff), so their r1 results carry over. No blockers and no new tests.
