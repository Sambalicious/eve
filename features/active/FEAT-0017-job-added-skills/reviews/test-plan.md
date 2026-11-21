# FEAT-0017 test plan and coverage: QA authoring [5e], rewrite 1

Author: QA authoring session, worker tier (`opencode-go/deepseek-v4.1-flash`), 2026-11-21.
Role: `.agents/qa.md`, test authoring only. No product code, contract or migration was changed by this
session. Test-support changes only: `apps/e2e/support/global-setup.ts` sets `ADDED_FACTS_ENABLED=1`.
Basis: branch `test/feat-0017-added-facts-specs` merged with `feat-0017/job-added-skills` at `744a855f`
(`api-contract.r1.md` + `devops-config.r1.md` + `threat-model.md`).
**Observed result: `not run`.** Every test is expected red until the implementation files listed at the
end exist. No pass is reported or claimed.

## What rewrite 1 changed

1. **SEC-001 / TM-0017-17 is covered.** Eight tests on `flagOffApp` (`ADDED_FACTS_ENABLED` off) prove
   the narrowed stale gate of `api-contract.r1.md` A-11: `queue`, `sample`, `sample/approve` and the
   locked submit-time check (`dropDetail`) refuse a document whose `added_facts_version` differs from the
   Application counter **and** whose resume or cover-letter `cited` union is non-empty; the same mismatch
   with both `cited` empty is not refused; `confirm` is 404 and no lift basis applies; generation with the
   flag off records counter 0 and an empty snapshot, and the result queues.
2. **Coverage raised from 170 / 322 to 266 / 322** by API-tier tests for Backend- and Both-owned
   scenarios, as asked. Every new test title carries its Gherkin line and AC tag. The full per-line
   coverage and every remaining deferral are below.
3. The test plan's earlier measurement (167) undercounted `it.each` titles on `] as const)(` lines; the
   corrected count at that commit was 170. Both numbers are given so the comparison is honest.

## Files and test counts

| File | Test blocks | Change in rewrite 1 |
|---|---|---|
| `packages/contracts/src/added-facts.spec.ts` | 33 (5 tables) | unchanged |
| `packages/contracts/src/blocked-claim.spec.ts` (edit) | 1 edited | unchanged |
| `apps/api/src/documents/qa-added-facts.feat-0017.spec.ts` | 37 (8 tables) | +2 (`:133`, one-liners `:163`) |
| `apps/api/test/added-facts.feat-0017.int-spec.ts` | 230 (16 tables) | +103 (SEC-001 and the coverage block) |
| `apps/e2e/tests/added-skills.feat-0017.spec.ts` | 40 | unchanged |
| `apps/e2e/support/added-skills-db.ts` | fixtures | unchanged |
| `apps/e2e/support/global-setup.ts` (edit) | `ADDED_FACTS_ENABLED: "1"` | unchanged |
| `apps/web/src/shared/testing/added-facts-fixtures.ts`, `added-facts-api.ts` | 11 states, 5 handlers | unchanged |

About 380 executable cases with the tables expanded. All new API tests use the real app, real Postgres
and the real schema; rows for the new table and columns are seeded with raw SQL so the file typechecks
before `schema.ts` gains them.

## Scenario recount (unchanged, correct)

| File | Plain | Outlines | Total | README says |
|---|---|---|---|---|
| `added-skills-tick.feature` | 46 | 2 | 48 | 48 |
| `added-skills-one-liners.feature` | 34 | 7 | 41 | 41 |
| `added-skills-entry-points.feature` | 18 | 4 | 22 | 22 |
| `added-skills-lifecycle.feature` | 44 | 8 | 52 | 52 |
| `added-skills-documents-truth-guard.feature` | 59 | 8 | 67 | 67 |
| `added-skills-career-profile-save.feature` | 28 | 4 | 32 | 32 |
| `added-skills-match-and-queue.feature` | 54 | 6 | **60** | 61 |
| **Total** | **283** | **39** | **322** | 323 |

**322 is correct.** The README is one high in `added-skills-match-and-queue.feature` (60, not 61). The
contract map has 322 rows and its owner tally recomputes exactly (Backend 164, Frontend 57, Both 101).

## Coverage: 266 / 322 (83%)

| Gherkin file | Covered | Total |
|---|---|---|
| `tick` | 41 | 48 |
| `one-liners` | 36 | 41 |
| `entry-points` | 11 | 22 |
| `lifecycle` | 42 | 52 |
| `documents-truth-guard` | 58 | 67 |
| `career-profile-save` | 26 | 32 |
| `match-and-queue` | 52 | 60 |

Covered lines, by file:

- **tick**: 50, 69, 80, 87, 93, 99, 105, 111, 117, 123, 134, 140, 159, 177, 185, 192, 199, 211, 225, 232, 243, 250, 258, 266, 274, 285, 292, 298, 305, 311, 317, 324, 330, 337, 348, 355, 361, 367, 383, 390, 404.
  232, 243, 250, 258, 266, 274, 285, 292, 298, 305, 311, 317, 324, 330, 337, 348, 355, 361, 367, 383,
  390, 404.
- **one-liners**: 24, 30, 38, 44, 50, 56, 69, 75, 90, 95, 101, 112, 124, 130, 135, 144, 158, 163, 168, 175, 187, 193, 219, 230, 236, 248, 254, 259, 266, 276, 291, 302, 307, 314, 321, 332.
  187, 193, 219, 230, 236, 248, 254, 259, 266, 276, 291, 302, 307, 314, 321, 332.
- **entry-points**: 23, 47, 60, 73, 86, 95, 118, 125, 136, 170, 190.
- **lifecycle**: 40, 46, 63, 69, 81, 88, 93, 99, 105, 111, 121, 137, 145, 155, 169, 176, 182, 190, 196, 201, 211, 227, 243, 264, 282, 288, 294, 301, 306, 313, 323, 330, 343, 363, 370, 383, 396, 402, 418, 425, 430, 444.
  201, 211, 227, 243, 264, 282, 288, 294, 301, 306, 313, 343, 363, 370, 383, 396, 402, 418, 425, 430,
  444.
- **documents-truth-guard**: 35, 50, 58, 63, 70, 77, 84, 96, 107, 113, 127, 133, 139, 147, 156, 162, 167, 183, 189, 195, 202, 209, 219, 225, 240, 247, 257, 263, 277, 283, 290, 296, 302, 310, 321, 328, 340, 351, 357, 363, 369, 384, 398, 408, 421, 431, 447, 453, 460, 475, 482, 496, 508, 515, 520, 526, 533, 540.
  189, 195, 202, 209, 219, 225, 240, 247, 257, 263, 277, 283, 290, 296, 302, 310, 321, 328, 340, 351,
  357, 363, 369, 398, 408, 421, 431, 447, 453, 460, 475, 482, 496, 508, 515, 520, 526, 533, 540, 384.
- **career-profile-save**: 29, 40, 50, 56, 62, 74, 80, 92, 99, 107, 120, 138, 146, 153, 165, 176, 203, 214, 225, 237, 247, 253, 259, 269, 276, 284.
  214, 225, 237, 247, 253, 259, 269, 276, 284.
- **match-and-queue**: 41, 47, 53, 58, 64, 69, 79, 85, 92, 98, 117, 123, 129, 136, 146, 159, 164, 169, 179, 187, 203, 218, 224, 233, 240, 246, 253, 265, 286, 292, 298, 304, 310, 320, 326, 342, 349, 361, 367, 379, 386, 393, 400, 410, 420, 427, 434, 473, 479, 485, 495, 501.
  179, 187, 203, 218, 224, 233, 240, 246, 253, 265, 286, 292, 298, 304, 310, 320, 326, 342, 349, 361,
  367, 379, 386, 393, 400, 410, 420, 427, 434, 473, 479, 485, 495, 501.

## SEC-001 / TM-0017-17 coverage (new)

All eight run on `flagOffApp`; the threat model's required cases (a) to (c) and A-11's generation rule (d)
are met:

| Case | Test |
|---|---|
| (a) queue | `SEC-001 TM-0017-17 (a) queue` — 409 `documents_stale`, nothing queued |
| (a) sample | `SEC-001 TM-0017-17 (a) sample` — 409 `documents_stale`, no `sample_state` written |
| (a) sample/approve | `SEC-001 TM-0017-17 (a) sample/approve` — 409, the sample stays `awaiting_review` |
| (a) submit-time | `SEC-001 TM-0017-17 (a) submit-time` — `dropDetail` drops with `documents_stale`, no browser, no AI call |
| (b) empty cited | `SEC-001 TM-0017-17 (b)` — `dropDetailUnlocked` null, queue 200 |
| (c) confirm + lift basis | `SEC-001 TM-0017-17 (c)` — confirm 404; a weak-skipped Application queues with no confirmation and is dropped as `not_ranked` at submit |
| (d) generation | `SEC-001 TM-0017-17 (d)` — counter 0, `{available: [], cited: []}`, no `<added_facts>`, and the regenerated set queues |

## Remaining deferrals: 56, with the reason

Reason keys: **WEB** = a web-only affordance or display (the built page does not exist yet; the gate's
gap pass owns it), **MAIL** = the Confirmed Submission email, **RACE** = needs a second connection to
hold a specific lock, **EXPIRY** = the 12-month retention worker, **SUITE** = existing behaviour owned by
another suite the contract says is unchanged, **DECIDED** = the map says no test, **UNINJECTABLE** = no
failure seam without DB privilege surgery.

- **WEB (35 Frontend + 2 Both):** `tick` 57, 62, 147, 153, 166, 218; `one-liners` 81, 118, 203, 209, 225;
  `entry-points` 29, 34, 79, 103, 111, 142, 149, 156, 162, 183, 198; `lifecycle` 29, 53, 337, 348;
  `documents-truth-guard` 43, 468, 488; `match-and-queue` 110, 193, 272, 452; `career-profile-save` 34,
  189, 197, 231. (`183` and `203` are Both in the map but the observable is the alert button and the
  helper copy; the API half is covered at `entry-points:60` and `one-liners:56`.)
- **MAIL (5):** `documents-truth-guard` 551, 558, 564, 570 (Confirmed Submission email list and its
  escaping) and `90` (Both: page-and-email escaping, the email half).
- **RACE (7):** `lifecycle` 128, 233, 251, 258, 272; `match-and-queue` 355; `tick` 409.
- **EXPIRY (1):** `lifecycle` 390 (one day short of 12 months).
- **SUITE (4):** `documents-truth-guard` 379 (the instruction to run the existing guard and
  realistic-lines specs unchanged; a test cannot run another spec from inside); `match-and-queue` 441
  (sample approval submits immediately — `submission.int-spec.ts` / sample suite), 458 and 464 (daily cap
  and Uncertain counting — `submission.int-spec.ts`; the contract leaves the cap unchanged).
- **DECIDED (1):** `career-profile-save` 68 — the map marks it **Decided (OD-19)**, "no test, scenario
  removed by QA".
- **UNINJECTABLE (1):** `lifecycle` 408 (a failed deletion leaves no half-deleted state). The deletion
  path is one transaction; forcing a failure mid-way needs revoking privileges on a shared test database,
  which would make the suite flaky. The rollback is structural and covered by the records suite.

No scenario is missing from the contract map. The deferral list is complete for the 56.

## Decisions these tests pin, and what the backend must match

1. **Tick of a term already added is `duplicate`, not `term_not_a_gap`** (gherkin 1.9). The live gap list
   drops a closed term, so duplicate detection must run first; the per-field priority list alone would
   answer otherwise.
2. **`term_not_named` carries `field: "text"`.** If the implementation uses `term`, the one-liner naming
   tests and `tick:192` need that one field renamed.
3. **`skill_only_in_bullet` is a backstop.** The deterministic strip may repair a mixed bullet first, so
   the generation test at `documents-truth-guard:202` accepts `skill_only_in_bullet` or
   `unsupported_terms` while the line is named; the deterministic rule itself is pinned at the validator
   seam.
4. **`added_fact_hedge` surfaces for a letter line citing a one-liner**; a resume bullet may be repaired
   to the fact's wording first, so the hedge test uses a letter paragraph.
5. **Aliases continue the profile's `F1..Fn` numbering** (`F5` in the tests). If added aliases start at
   `A1`, the generation tests need the alias renamed; the contract says "continues numbering".
6. **A `PATCH` no-op** compares trimmed text and the resolved role, writes nothing, and leaves the counter
   and `documentsStale` unchanged.
7. **Flag plumbing.** The tests pass `createTestApp({ config: { addedFactsEnabled: true | false } })`, so
   the key must be in `AppConfig` **and** the test harness's `ConfigOverrides`; `ADDED_FACTS_ENABLED`
   reads exactly `1`.
8. **e2e** runs with the flag on (`support/global-setup.ts`); a manually started stack must set it too.
   The journeys use BOLA's profile, so they cannot disturb ADA's.
9. **SEC-001 fixture shape.** The stale fixture sets the counter above the documents and puts the cited
   fact on the cover letter only, which is the threat model's letter case; the submit-time assertion uses
   the repository's `dropDetailUnlocked`, the authority the contract names.

## Expected failures today (by reason)

- `@eve/contracts` has no `./added-facts.js`; the contract spec and every import of
  `addedFactsViewSchema`, `applicationAddedFactsPath`, `ADDED_FACTS_ERROR_MESSAGES` fail to resolve.
- `apps/api`: no `added-facts` module, no `keyword-match.ts`, no `added-fact-claims.ts`, no migration
  0042, no `addedFactsEnabled` config key; unit, int and E2E specs fail at import or at the first
  route/DB access.
- `apps/web`: no added-facts UI and no `addedFacts` key on `ApplicationDetail`, so E2E fails on the
  missing section and the fixture file does not typecheck until `documents.ts` and `added-facts.ts` land.
- `blocked-claim.spec.ts` expects nine causes; red until `BLOCKED_CLAIM_CAUSES` gains the two.

## Commands

```bash
# contract (no services)
pnpm test:file --filter @eve/contracts --file src/added-facts.spec.ts
pnpm test:file --filter @eve/contracts --file src/blocked-claim.spec.ts

# api unit (no services)
pnpm test:file --filter @eve/api --file src/documents/qa-added-facts.feat-0017.spec.ts

# api integration (Docker: one Postgres container per run)
pnpm test:file --filter @eve/api --file test/added-facts.feat-0017.int-spec.ts

# Playwright, real web + api + Postgres (global setup starts them and sets ADDED_FACTS_ENABLED=1)
pnpm --filter @eve/e2e e2e -- tests/added-skills.feat-0017.spec.ts
```

`pnpm test:file` exists for this repo (`.agents` rule: no `vitest -t`). The int spec sets the flag through
the typed config, not the environment; the E2E spec needs it in the api's environment only.

## Factory gaps

None blocking. `BLOCKER[copywriter]` items (cards for the two new causes, the `invalid_characters` slot,
the `draft_unavailable` and `failed` notes) are copy work; the tests assert the codes and the fallback
path, not the pending strings.
