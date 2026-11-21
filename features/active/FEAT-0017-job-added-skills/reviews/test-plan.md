# FEAT-0017 test plan and coverage: QA authoring [5e]

Author: QA authoring session, worker tier (`opencode-go/deepseek-v4.1-flash`), 2026-11-21.
Role: `.agents/qa.md`, test authoring only. No product code, contract, migration or config was changed by
this session except one E2E test-support env line (below).
Base: `5b9e98db` (API contract v1.32.0, copy addendum r1, lead acceptances).
Branch: `feat-0017/job-added-skills`.
**Observed result: `not run`.** Every test is expected red until the implementation files listed at the end exist.
No pass is reported or claimed.

## Files written

| File | Purpose | Test blocks | Gherkin scenarios named |
|---|---|---|---|
| `packages/contracts/src/added-facts.spec.ts` | contract tests 1 to 6 and 8 of `api-contract.md` | 34 (5 tables) | cross-cutting |
| `packages/contracts/src/blocked-claim.spec.ts` (edit) | contract test 7: nine causes, three terms causes | 1 edited | `documents-truth-guard` 5.3/3.4 |
| `apps/api/src/documents/qa-added-facts.feat-0017.spec.ts` | truth guard at the validator seam (`added:s:`/`added:o:` ids, no new parameter), `keywordNamed`, cause mapping | 35 (12 tables) | documents-truth-guard |
| `apps/api/test/added-facts.feat-0017.int-spec.ts` | five routes, flag, auth, RLS, view, limits, conflicts, Match, confirm/queue/drop, generation, profile save, deletion | 127 (8 tables) | all seven files |
| `apps/e2e/tests/added-skills.feat-0017.spec.ts` | Playwright journeys on the real web, api and Postgres (BOLA, isolated) | 40 | tick, one-liners, entry-points, lifecycle, match-and-queue, documents-truth-guard, career-profile-save |
| `apps/e2e/support/added-skills-db.ts` | E2E fixtures: profile, posting, eligibility, match_evidence, Application, documents, facts, snapshots, forged writes | n/a | n/a |
| `apps/e2e/support/global-setup.ts` (edit) | sets `ADDED_FACTS_ENABLED: "1"` on the E2E api (test support only) | n/a | n/a |
| `apps/web/src/shared/testing/added-facts-fixtures.ts` | `addedFactsView`, `skillOnlyFact`, `oneLinerFact` and the 11 named states the contract lists (E1, E2, E8, E9, atLimit, skillCeiling, …) | n/a | n/a |
| `apps/web/src/shared/testing/added-facts-api.ts` | MSW handlers for the five routes: one in-memory view per Application, `expectedVersion` and both limits enforced with `ADDED_FACT_LIMITS`, `ADDED_FACTS_ERROR_MESSAGES` imported | n/a | n/a |

About 270 executable cases once the tables expand. Commands are at the end.

## Scenario recount (asked for by `CURRENT.md` and the contract)

Counted with `grep -c '^\s*Scenario:'` plus `grep -c '^\s*Scenario Outline:'` (no `Example:` or
`Scenario Template:` keyword is used, and `Scenario Outline:` is not matched by `Scenario:`):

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

**The right number is 322.** `gherkin/README.md` is one high, in `added-skills-match-and-queue.feature`
(60, not 61). The contract's map is right: 322 rows, and its owner tally is exact
(Backend 164, Frontend 57, Both 101). Each `Examples` row is its own executable test, so the executable
count is higher than 322.

## Coverage

Scenario lines named in a test title. 167 of 322 (52%). Grouped by the map's owner where useful.

| Gherkin file | Covered lines | Count |
|---|---|---|
| `tick` | 50, 69, 80, 87, 93, 99, 105, 111, 123, 140, 177, 185, 192, 211, 225, 232, 243, 258, 266, 274, 285, 292, 298, 305, 311, 317, 324, 330, 337, 348, 355, 367, 383, 390, 404 | 35 / 48 |
| `one-liners` | 24, 30, 38, 44, 56, 69, 90, 95, 144, 158, 168, 187, 193, 230, 259, 276, 314, 332 | 18 / 41 |
| `entry-points` | 95, 118, 136, 170 | 4 / 22 |
| `lifecycle` | 63, 81, 88, 93, 105, 121, 137, 155, 169, 176, 201, 211, 243, 264, 288, 294, 301, 306, 343, 363, 383, 396, 425 | 23 / 52 |
| `documents-truth-guard` | 35, 50, 58, 77, 96, 107, 113, 127, 139, 147, 156, 162, 183, 189, 195, 202, 209, 219, 225, 240, 247, 257, 263, 277, 321, 328, 340, 351, 357, 363, 369, 398, 408, 421, 431, 447, 453, 460, 475, 482, 508, 515, 533 | 43 / 67 |
| `career-profile-save` | 29, 40, 50, 56, 62, 74, 99, 138, 214, 237, 259 | 11 / 32 |
| `match-and-queue` | 41, 47, 53, 69, 85, 92, 98, 117, 129, 136, 146, 164, 179, 187, 203, 218, 224, 233, 240, 246, 253, 265, 286, 292, 298, 304, 310, 326, 342, 361, 367, 410, 420 | 33 / 60 |

Some covered rules are tested once where the Gherkin splits variants (case variants, viewports, repeated
refusals). A few lines are covered under a neighbouring line's title where the behaviour is identical
(`tick:111` covers `:117`; `tick:355` covers `:361`; `tick:121`/`:211` cover `:199`/`:250`; `:404`
covers `:409`; `documents-truth-guard:202` covers `:167`).

## Uncovered, with the reason

Reason keys: **API** = proven at the api tier by a neighbouring scenario, the line is a web affordance
duplicate; **WEB** = needs the built DOM (the candidate has no added-facts components yet), deferred to the
gate's gap pass; **MAIL** = notification template work not reachable from these routes; **EXPIRY** =
retention/expiry worker path, covered by its own existing suite; **VARIANT** = same rule already tested
under another line; **RACE** = needs a second connection to hold a specific lock, out of this authoring
pass; **DEFERRED** = requires a product decision the contract leaves to the implementation (listed below).

- `tick`: 57 (WEB, secondary link), 62 (WEB empty list), 117 (VARIANT of 111), 134 (WEB move between
  blocks), 147 (WEB stale ATS display; API at 453), 153 (WEB empty list), 159 (API recompute from version
  in use; API at 69), 166 (WEB gap recompute display), 199 (VARIANT of 121), 218 (WEB pasted posting),
  250 (VARIANT of 121), 361 (VARIANT of 355), 409 (RACE, VARIANT of 404).
- `one-liners`: 50 (WEB no role on a skill-only row), 75 (API contact/empty at 56), 81 (WEB code points;
  API at 56), 101 (API stem matcher at 90 + `keywordNamed` table), 112 (VARIANT of 95), 118 (WEB gap
  recompute), 124 (API aspiration at 276), 130 (VARIANT of 95), 135 (VARIANT of 90), 163 (API contact
  detector at 144), 175 (VARIANT of 168), 203 (WEB helper text), 209 (WEB empty form), 219 (WEB tick row
  Affirmation), 225 (WEB checkbox, covered by E2E 230), 236/248 (VARIANT of 355 in `tick`), 254 (API
  affirmation time; asserted inside 24/185), 266 (API edit keeps time), 291 (VARIANT of 276), 302
  (VARIANT of 276), 307 (API aspiration at 276), 321 (API edit aspiration at 341 path).
- `entry-points`: 23 (API at `one-liners` 24), 29 (WEB form fields), 34 (WEB free entry in four states;
  API at `tick` 211 and the int spec), 47/60 (VARIANT of the busy/frozen matrices), 73 (WEB field-by-field),
  79 (WEB gap recompute), 86 (VARIANT of 404 double tap), 103/111/125 (WEB no-role states; API at 118),
  142/149/156/162/190/198 (WEB alert entry; API/alert at 136 and 170), 183 (VARIANT of frozen matrix).
- `lifecycle`: 29/40 (WEB one-tap and undo; E2E covers 29), 46 (VARIANT of `tick` 266), 53 (WEB gap
  return; E2E tick 243), 69 (VARIANT of 63), 99 (WEB actions list), 111 (VARIANT), 145 (VARIANT of frozen
  matrix), 182 (API stale after not-submitted; 176 + 453), 190 (API requeue rule, existing submission
  suite), 196/227/233 (VARIANT/busy edges), 251 (RACE), 258 (RACE, partial at `tick` 258), 272 (RACE),
  282 (isolated Application, API at 294 plus `tick:80` scoping), 313 (API prompt isolation, E2E seeded),
  323/330/337 (outreach; FEAT-0014's own suite holds `outreach-source-guard.spec.ts`), 348 (VARIANT of
  343), 370 (EXPIRY, multiple deletion paths), 390 (EXPIRY boundary), 402/408 (EXPIRY/partial failure).
  418/430/444 (log and email privacy, MAIL plus a log capture this pass does not set up).
- `documents-truth-guard`: 43 (WEB prompt labelling display), 63 (prompt block label; prompt assertions at
  35/50), 70 (prompt-injection generation case), 84 (cross-Application prompt, API at 96), 90 (WEB
  escape, E2E one-liners 332), 133 (VARIANT of 113), 167 (VARIANT: same scenario tested at 202), 283/290/296
  (role placement in the rendered resume; needs `withRoleHeadings` integration), 302/310 (role drift),
  379/384 (existing specs unchanged: run by the gate's regression suite, not re-authored), 468 (WEB
  regenerate clears the notice), 488/496 (cost ceiling and failed regeneration), 520 (snapshot keeps the
  old text; DB snapshot asserted at 508/533), 526 (removed fact not in a later generation), 540 (blocked
  generation keeps facts, partially at 202), 551/558/564/570 (MAIL: Confirmed Submission email list).
- `career-profile-save`: 34 (API at 50, E2E 29), 68 (**removed by the map: OD-19 dropped the clause**; no
  test), 80 (draft failure), 92 (VARIANT of 50), 107/120 (partial-success limits; 99 covers one),
  128 (RACE), 146 (VARIANT of 138), 153 (VARIANT of 138), 165 (VARIANT of 138), 176 (VARIANT of 214),
  189/197/231/247 (WEB markers and review screen), 203 (API regeneration under a new version),
  225 (VARIANT of 214), 253 (API draft not citable: existing profile rules), 269/276/284 (no approved
  version: API at `entry-points` 118 and the int spec's no-experience case).
- `match-and-queue`: 58/64/79/110/123 (VARIANT of the Match rules 41 to 98 and the `keywordNamed` table),
  159 (stored Application Match records the versions: asserted in 146/164), 169 (VARIANT), 193 (WEB second
  number equal), 272 (pauses and cap; existing submission suite), 320 (VARIANT of 326/246), 349 (confirmed
  set only; drop covered at 326), 355 (RACE), 379/386/393/400 (Override interactions; existing apply-anyway
  suite owns the Override, and the contract says it is untouched), 427 (sample rules unchanged: holds by
  construction), 434/441 (sample stale refusal and approve; needs a prepared sample + gate state),
  452/458/464 (daily cap; existing submission suite), 473/479/485 (per-Application isolation; 282/294 and
  `match-and-queue:69` hold the rule), 495/501 (deleted Application and discovery; existing discovery
  suite).

## Decisions these tests pin, and what the backend must match

1. **Tick of a term already added is `duplicate`, not `term_not_a_gap`** (gherkin 1.9 `:383`, `:390`).
   The live gap list no longer holds it, so the duplicate check must run first for a stored term. The
   contract's per-field priority list alone would answer `term_not_a_gap`.
2. **`term_not_named` carries `field: "text"`** (no field value echo). If the implementation uses `term`,
   the int spec's one-liner naming test and `tick:192` need that one field renamed.
3. **`skill_only_in_bullet` is a backstop.** The deterministic strip may repair a mixed bullet before the
   validator runs, so the generation test at `documents-truth-guard:202` accepts either
   `skill_only_in_bullet` or `unsupported_terms` while the line is named; the deterministic rule itself is
   pinned at the validator seam (`qa-added-facts.feat-0017.spec.ts`).
4. **`added_fact_hedge` surfaces for a letter line citing a one-liner** (`Exposure to …`); a resume bullet
   may be repaired to the fact's wording first, so the hedge test uses a letter paragraph.
5. **Aliases.** Added facts continue the profile's `F1..Fn` numbering, so the int spec cites `F5` for
   the fifth fact. If the implementation starts added aliases at `A1` (Gherkin's prose) instead of
   continuing, the three generation tests need the alias renamed; the contract says "continues numbering".
6. **`PATCH` no-op** compares trimmed text and the resolved role, writes nothing and leaves the counter
   and `documentsStale` unchanged.
7. **Flag plumbing.** `createTestApp({ config: { addedFactsEnabled: true } })` is used, so the key must be
   added to `AppConfig` **and** to the test harness's `ConfigOverrides`; `ADDED_FACTS_ENABLED` reads `1`.
8. **E2E support.** `msw`-free, real stack. `support/global-setup.ts` sets `ADDED_FACTS_ENABLED=1`; a
   manually started stack must set it too. The journeys use BOLA's profile so they cannot disturb ADA's.
9. **The sample marker** is asserted from `tailored_document.added_facts.cited` (E2E seeds the snapshot),
   matching OD-16 and C-AF-85/86/87.

## Expected failures today (by reason)

- `@eve/contracts` has no `./added-facts.js`, so the contract spec and every import of
  `addedFactsViewSchema`, `applicationAddedFactsPath`, `ADDED_FACTS_ERROR_MESSAGES` fail to resolve.
- `apps/api`: no `added-facts` module, no `keyword-match.ts`, no `added-fact-claims.ts`, no migration 0042,
  no config key; unit, int and E2E specs fail at import or at the first route/DB access.
- `apps/web`: no added-facts UI, no `addedFacts` key on `ApplicationDetail`, so E2E fails on the missing
  section and the fixture file does not typecheck until `documents.ts` and `added-facts.ts` land.
- `blocked-claim.spec.ts` now expects nine causes; red until `BLOCKED_CLAIM_CAUSES` gains the two.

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

`pnpm test:file` exists for this repo (`.agents` rule: no `vitest -t`). The int spec needs
`ADDED_FACTS_ENABLED` only through the typed config above, not the environment.

## Factory gaps

None blocking. `BLOCKER[copywriter]` items the contract lists (cards for the two new causes, the
`invalid_characters` slot, the `draft_unavailable` and `failed` notes) are copy work, not test work; the
tests assert the codes and the fallback path, not the pending strings. The map remains authoritative for
ownership; no scenario is missing from it.
