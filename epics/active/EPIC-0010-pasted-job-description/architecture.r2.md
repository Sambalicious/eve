# Architecture r2: Paste a job description for a Manual Application (EPIC-0010)

This is a delta on `architecture.r1.md`. Everything in r1 still holds except the text named below.

## Changes in r2

Repair wave for finding **SEC-R-06 / CR-02** (Medium, defence in depth). Sources: `security-review.md` (SEC-R-06 row and the CR-02 ruling) and `code-review.md` (CR-02).

1. **RLS policy on `job_posting`.** The r1 `job_posting_owner` policy compared `owner_candidate_id` with `eve.candidate_id` alone. Since migration 0022 (F-SEC-10), every Candidate policy also requires the row's Candidate to equal `public.bound_candidate()`, the Candidate that `bind_candidate` recorded for the current transaction. Without that check, code that re-points `eve.candidate_id` inside Candidate A's transaction, or sets it on a transaction that was never bound, would see Candidate B's private postings (pasted text, typed title and company). The owned branch now carries both checks, as the 0022 policies do.
2. **A binding test** is required (below).

There is no other design change. Shared rows (`owner_candidate_id is null`) stay visible in every scope, as in r1.

## Pattern check against migration 0022

`apps/api/src/db/migrations/0022-candidate-binding.ts:29-30,85-87` rewrites every `<table>_candidate` policy to:

```sql
using (candidate_id = (select public.bound_candidate()) and candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid)
with check (same)
```

The Security prescription uses the same two conjuncts, in the same order and with the same expressions: the scalar subquery `(select public.bound_candidate())`, so the function runs once per statement, and the `nullif(…, '')::uuid` setting. The only difference is the `owner_candidate_id is null or` branch for shared rows, which `job_posting` needs and Candidate tables do not have. **The prescription matches the established pattern. No adjustment is needed.**

## Corrected policy (replaces r1)

```sql
create policy job_posting_owner on job_posting for all
  using (
    owner_candidate_id is null
    or (owner_candidate_id = (select public.bound_candidate())
        and owner_candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid)
  )
  with check (
    owner_candidate_id is null
    or (owner_candidate_id = (select public.bound_candidate())
        and owner_candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid)
  );
```

`using` and `with check` stay identical, and the policy is still `for all`, forced, and created last in `up`.

What this changes in behaviour:

- A bound transaction that re-points `eve.candidate_id` to another Candidate sees none of that Candidate's private rows. It sees none of its own either, because the two conjuncts disagree. Re-pointing can only narrow what is visible, as in 0022.
- A transaction with `eve.candidate_id` set but never bound by `bind_candidate` sees no private rows at all.
- `forCandidate` and `operatorStepWithin` (`tenant-database.ts:294,330`) set the setting and bind in the same statement, so honest scopes are unchanged. `operatorStepWithin` clears the setting afterwards, which hides private rows again (fails closed).

## Where it replaces r1 text

| r1 location | r1 text | r2 replacement |
|---|---|---|
| `#### Data model change: migration 0031-pasted-description`, `up` step 6, second bullet (line 94) | `using (owner_candidate_id is null or owner_candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid) with check (same)` | The corrected policy above. |
| `### Key design decisions`, row "Privacy enforcement" (line 68) | `using/with check (owner_candidate_id is null or owner_candidate_id = eve.candidate_id)` | `using/with check (owner_candidate_id is null or (owner_candidate_id = bound_candidate() and owner_candidate_id = eve.candidate_id))`, the 0022 binding pattern. |
| `### System context diagram` (line 54) | `forced RLS: owner_candidate_id is null or = eve.candidate_id` | Read it as `… or = bound_candidate() = eve.candidate_id`. |
| `### Scalability and constraints` (line 331) | "The RLS predicate (`owner_candidate_id is null or …`) adds a cheap filter" | Still true. `(select public.bound_candidate())` is an initplan evaluated once per statement, as on every Candidate table. |

`down` is unchanged: it drops `job_posting_owner` by name first.

## Migration

Amend `apps/api/src/db/migrations/0031-pasted-description.ts` in place, since 0031 is not yet on `main`. Add `const BOUND_CANDIDATE = sql.raw("(select public.bound_candidate())")` next to `CURRENT_CANDIDATE` (`:41`), and build both clauses (`:61-65`) as `owner_candidate_id is null or (owner_candidate_id = ${BOUND_CANDIDATE} and owner_candidate_id = ${CURRENT_CANDIDATE})`. 0031 runs after 0022, so `public.bound_candidate()` exists. If 0031 reaches `main` before this lands, ship the same text as `0032` with `alter policy job_posting_owner on job_posting using (…) with check (…)` instead.

## Required tests

Add these to `apps/api/test/pasted-description-migration.int-spec.ts`, or to a `job_posting` block in `candidate-binding.int-spec.ts`, as the runtime role on a migrated database. Candidate A owns a private pasted posting, and a shared posting also exists.

1. **Honest scope.** Set `eve.candidate_id = A` and `bind_candidate(A)`: A sees A's private row and the shared row.
2. **Re-point inside a bound transaction.** Set and bind B, then `set_config('eve.candidate_id', A, true)` (and separately `set local eve.candidate_id = A`): **0 private rows**, the shared row still visible. An insert of a private row owned by A in that transaction is refused by row-level security (`with check`).
3. **Setting on an unbound transaction.** Set `eve.candidate_id = A` with no `bind_candidate` call: **0 private rows**, the shared row still visible. An insert of a private row owned by A is refused.
4. **Clearing the setting** in a transaction bound to A: 0 private rows (fails closed).

Existing test to update: `visibleTo` in `pasted-description-migration.int-spec.ts` (around line 63) sets only `eve.candidate_id`. Under the r2 policy the owner would see nothing, so `visibleTo` must also call `public.bind_candidate(id)` for the "RLS shows a private row to its owner only" case. Keep an unbound variant for test 3.

## Superseded elsewhere

- `threat-model.md` row T10-1 (line 44) and check **C-01** quote the r1 policy text. On this point they are superseded. C-01 now verifies the r2 text above, both conjuncts in both clauses, and C-02 gains tests 2 and 3. Security owns the edit to its file.
- `docs/adr/0013-candidate-private-pasted-postings.md:21` states the r1 predicate. Update it to name the 0022 binding when the migration is amended.

## TL;DR

SEC-R-06 / CR-02 is fixed in the spec. The `job_posting_owner` policy now follows the 0022 Candidate-binding pattern: `owner_candidate_id is null or (owner_candidate_id = (select public.bound_candidate()) and owner_candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid)`, the same for `using` and `with check`, still `for all`, forced, and created last. I checked it against `0022-candidate-binding.ts:29-30,85-87`: same conjuncts, same order, same expressions, so no adjustment was needed. It replaces r1 line 94 (migration step 6), and the r1 statements of the predicate at lines 54 and 68. **Backend:** amend migration 0031 in place (`:41`, `:61-65`). Add tests: re-pointing `eve.candidate_id` inside a bound transaction, and setting it on an unbound one, must each see 0 private rows and have private inserts refused. Fix `visibleTo` so it binds. **Security:** threat-model T10-1/C-01 quotes the r1 policy and is superseded on this point. ADR 0013 line 21 needs the same update.
