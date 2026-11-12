# EPIC-0004 backend spec r5: follow-up F3 (review nits)

Delta over backend-spec.r4.md. Branch `fix/epic-0004-review-nits`, stacked on `epic-0004/job-criteria` at `838262f`. PR #11 for that base merged into `main` at 08:09Z (`ae9bc1a`) while F3 ran. This branch is not yet rebased onto it.

## Changes

| Finding | Commit | Change |
|---|---|---|
| CR-01 (O3 PROPOSAL) | `cc03fe4` | New `isAllowedJobCriteriaEntry(trimmed)` in `@eve/contracts`: AC 3.1 characters, plus at least one `\p{L}`/`\p{N}` left after `normaliseTechnologyName`. The shared schema refuses a failing entry as `invalid_format`, which the API maps to `entry_disallowed_characters`. `findDuplicateEntries` no longer skips empty forms. `api-contract.r2.md` documents the rule and the new export. The version stays v1.13.0, because no shape or code changed. |
| CR-02 / SEC-011 | `9348ee6` | `findTechnologies` keeps only `{name: string, quote: string}` entries (`wellFormedTechnologies`). Int test: GET detail with mixed malformed entries returns 200 and only the well-formed entry. Before the fix it returned 500. |
| CR-05 | `e2c48d6` | Deleted `idsWithoutTechnologies`. |
| CR-06 | `89d3b28` | `decidePosting` moved into `posting-verdict.spec.ts`. |
| CR-04 | `1bc1c47` | Unit spec: retries once after `55P03`, propagates a second timeout, does not retry other errors. A mutation that removes the retry fails 2 tests. Int test: holds `FOR UPDATE` 6.5 s, past the 5 s verdict `lock_timeout`, and observes outcomes `["55P03", "ok"]` with criteria v5 applied and one model call. |
| CR-03 / SEC-009 | `f1bd15e` | Verification reads `postingText.slice(0, POSTING_TEXT_LIMIT)`. Every raw `indexOf` hit, boundary-rejected ones included, counts toward the 64 (AC 4.11). New tests: a quote past 30,000 characters is dropped; a 64th raw hit verifies and a 65th does not; 2M × `a` with 40 × 600-`a` quotes takes about 1 ms (budget 500 ms; it was 18.2 s in the SEC-009 measurement). One test that placed its sample beyond 30,000 characters now places it inside. Not done: the per-call n-gram budget (SEC-009 part 2, optional per code review). |
| CR-08 | `e03949e` | 20 EPIC-0004 `v1.12.0` mentions renamed to `v1.13.0` across api, web and contracts. The 10 slice-8 mentions, found verbatim at `ec13181`, are kept. Script: `.runs/epic-0004/f3/cr08-rename.py`. 18 are comments. 2 are web test titles. |

## Results (HEAD `e03949e`, 2026-10-22, worktree root)

| Command | Exit | Result |
|---|---|---|
| `pnpm --filter @eve/contracts build` | 0 | built |
| `pnpm --filter @eve/contracts test` | 0 | 8 files, 317 passed |
| `pnpm --filter @eve/api typecheck` | 0 | clean |
| `pnpm --filter @eve/api test:unit` | 0 | 52 files, 2,659 passed |
| `pnpm --filter @eve/api test:int` (Docker) | 1, then 0 | Run 1 (load avg 11–24 on 14 cores): `job-criteria-migration` rollback/roll-forward failed once, with Kysely "expected 0012 at index 5", because two marker timestamps collided. The file is unchanged since the base. It passed 3/3 alone, and the full rerun gave 34 files, 998 passed. Flaky, pre-existing, not caused by F3. |
| `pnpm --filter @eve/web test` | 0 | 64 files, 1,059 passed |
| `pnpm lint --force` | 0 | 3/3 tasks |

## Frontend follow-up (not done here)

- **F3-FE-1 (CR-01):** `apps/web/src/features/edit-job-criteria/model/criteria-form.ts:42` checks only `JOB_CRITERIA_ENTRY_PATTERN`. A probe shows `checkNewEntry(".", ...)` still returns `ok: true`. The save then gets a server `entry_disallowed_characters` on that chip. Replace the check with `isAllowedJobCriteriaEntry(entry)` and add `"."`, `"-"`, `" - "` cases to `criteria-form.test.ts`. The MSW fake (`career-setup-api.ts`) already uses the shared schema, so it refuses them.
- CR-07 and CR-09 remain with the frontend, as code-review.md says.

## Re-verification needed

The candidate changed: QA, Security (SEC-009/011 deltas) and a fresh independent review of `838262f..e03949e`.

## TL;DR

Seven commits close CR-01 to CR-06 and CR-08: the entry rule and contract r2, the detail read hardening, verification bounds, the lock-retry tests, dead code removal and comment renames. Every required check passes; the one int flake is pre-existing. The frontend must switch `checkNewEntry` to `isAllowedJobCriteriaEntry` (F3-FE-1). The base PR #11 has merged, so rebase this branch onto `main` before opening its PR.

## r5b: F3 repair wave 1 (review-c1)

| Finding | Commit | Change |
|---|---|---|
| review-c1 CR-01 (blocker, backend part) | `0ab49a3` | `jobCriteriaFieldErrors` now lives in `@eve/contracts/src/job-criteria.ts`, typed on `z.core.$ZodIssue`, and is exported. The controller imports it from `@eve/contracts`. To check that behaviour is unchanged, I ran 20 bodies through the old API function and then the new one: the outputs were byte-identical (`cmp`). That scratch spec was then deleted. The contracts unit tests now cover the mapping with explicit expected values for all six problem codes and the plain-`bad_request` cases. **`apps/api/src/job-criteria/field-errors.ts` is kept as a one-line re-export**, because `apps/web/src/shared/testing/job-criteria-field-errors.test.ts` still imports that path. Delete it once the frontend switches the fake to the contracts function and removes that test. |
| CR-02 | `d89a561` | `api-contract.r2.md`: the PUT body table carries the O3 rule. Added an r2 changelog row (no version bump) and listed `jobCriteriaFieldErrors` among the exports. |
| CR-03 | `712c193` | Merged the duplicate `./posting-extraction.js` import. |
| CR-04 | `f6e546f` | The fixed 6.5 s sleep is replaced with `vi.waitFor(outcomes == ["55P03"], { timeout: 15 s })`. Test timeout raised from 30 s to 40 s. Observed run: 5.2 s. |

Results (HEAD `f6e546f`, worktree root, load avg 12–24 on 14 cores):

| Command | Exit | Result |
|---|---|---|
| `pnpm --filter @eve/contracts build` | 0 | built |
| `pnpm --filter @eve/contracts test` | 0 | 8 files, 335 passed |
| `pnpm --filter @eve/api typecheck` | 0 | clean |
| `pnpm --filter @eve/api test:unit` | 0 | 52 files, 2,659 passed |
| `pnpm --filter @eve/api test:int` (Docker) | 0 | 34 files, 998 passed |
| `pnpm lint --force` | 0 | 3/3 tasks |
| `apps/web`: `pnpm typecheck`; `vitest run job-criteria-field-errors.test.ts` | 0 | clean; 20 passed (the re-export keeps the old import working) |

Frontend next: point `career-setup-api.ts` at the contracts `jobCriteriaFieldErrors`, delete the fake's copy and the cross-app parity test, then ask the backend to delete the re-export file.
