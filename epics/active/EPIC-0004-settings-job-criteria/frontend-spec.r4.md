# EPIC-0004 frontend spec r4: follow-up F3 (review nits)

Delta over frontend-spec.r3.md, covering the frontend items from code-review.md and backend-spec.r5.md. Branch `fix/epic-0004-review-nits`, after the `origin/main` merge `8b26cfe`. No changes to `apps/api` or `packages/contracts`.

## Changes

| Finding | Commit | Change |
|---|---|---|
| F3-FE-1 (CR-01, decision O3) | `7ccaae2` | `checkNewEntry` now calls `isAllowedJobCriteriaEntry` from `@eve/contracts` instead of `JOB_CRITERIA_ENTRY_PATTERN`. An entry with no letter or digit left after normalising is refused at add time with C-JC-ERR-CHARS, before any save. Tests first: `"."`, `"-"`, `" - "`, `"_"`, `"./-"` refused (5 failed red, then green); `"C#"`, `"C++"`, `".NET"`, `"Node.js"`, `"-x"` still accepted. |
| CR-07 | `6254252` | `@eve/contracts` has no field-error mapper, so the fake keeps its copy. It is now exported and held to the API's `apps/api/src/job-criteria/field-errors.ts` by `shared/testing/job-criteria-field-errors.test.ts`. That test runs 19 bodies (valid, non-object, unknown key, every list and entry problem, CR-01 entries, multi-issue) through `jobCriteriaRequestSchema` and asserts that both mappings give equal output. A second case asserts that the inputs reach all six problem codes. Mutation check: changing the fake's `invalid_format` mapping, or disabling its first-problem-wins rule, fails 2 tests each. The test imports the API file only; nothing in the API changes. |
| CR-09 | `5bdf7fc` | `PostingsTab` merged into the existing `@/entities/job-posting` import in `use-postings-view.ts`. |

## Results (HEAD `5bdf7fc`, 2026-10-22T08:27Z, worktree root)

| Command | Exit | Result |
|---|---|---|
| `pnpm --filter @eve/contracts build` | 0 | built |
| `pnpm --filter @eve/web test` | 1, then 0 | Run 1 (load avg 17–20 on 14 cores): 1 failed, `blocked-applications.test.tsx` C-BLOCK-12d. F3 does not touch that file. It passed 3/3 alone, and the full rerun passed 65 files, 1,089 tests. Load flake, not caused by F3. |
| `pnpm --filter @eve/web typecheck` | 0 | clean |
| `pnpm lint --force` | 0 | 3/3 tasks |

Each commit passed a staged-diff secret scan (`.runs` temp script: key, token and private-key patterns): clean.

## Not done

- No UI change, so no Designer review. The visible error string is the existing C-JC-ERR-CHARS.
- Moving `jobCriteriaFieldErrors` into `@eve/contracts`, which the review preferred, needs a contracts change. That is out of this brief's scope; the parity test is the agreed fallback.

## Re-verification needed

The candidate changed, so the run needs QA on the add-entry path and a fresh independent review of `8b26cfe..5bdf7fc`.

## TL;DR

Three commits. `checkNewEntry` now refuses `"."`, `"-"` and `" - "` with the characters error, using the shared rule (CR-01). A parity test holds the MSW field-error fake to the API mapping, and mutations prove it catches drift (CR-07). The duplicate import is merged (CR-09). Web tests (1,089), typecheck and lint pass. One unrelated load flake passed on rerun.
