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
2. **Coverage raised from 170 / 322 to 267 / 322** by API-tier tests for Backend- and Both-owned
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
| `apps/api/test/added-facts.feat-0017.int-spec.ts` | 231 (16 tables) | +104 (SEC-001 and the coverage block) |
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

## Coverage: 267 / 322 (83%)

| Gherkin file | Covered | Total |
|---|---|---|
| `tick` | 41 | 48 |
| `one-liners` | 36 | 41 |
| `entry-points` | 11 | 22 |
| `lifecycle` | 43 | 52 |
| `documents-truth-guard` | 58 | 67 |
| `career-profile-save` | 26 | 32 |
| `match-and-queue` | 52 | 60 |

Covered lines, by file:

- **tick** (41): 50, 69, 80, 87, 93, 99, 105, 111, 117, 123, 134, 140, 159, 177, 185, 192, 199, 211, 225, 232, 243, 250, 258, 266, 274, 285, 292, 298, 305, 311, 317, 324, 330, 337, 348, 355, 361, 367, 383, 390, 404.
- **one-liners** (36): 24, 30, 38, 44, 50, 56, 69, 75, 90, 95, 101, 112, 124, 130, 135, 144, 158, 163, 168, 175, 187, 193, 219, 230, 236, 248, 254, 259, 266, 276, 291, 302, 307, 314, 321, 332.
- **entry-points** (11): 23, 47, 60, 73, 86, 95, 118, 125, 136, 170, 190.
- **lifecycle** (43): 40, 46, 63, 69, 81, 88, 93, 99, 105, 111, 121, 137, 145, 155, 169, 176, 182, 190, 196, 201, 211, 227, 243, 264, 282, 288, 294, 301, 306, 313, 323, 330, 343, 363, 370, 383, 396, 402, 408, 418, 425, 430, 444.
- **documents-truth-guard** (58): 35, 50, 58, 63, 70, 77, 84, 96, 107, 113, 127, 133, 139, 147, 156, 162, 167, 183, 189, 195, 202, 209, 219, 225, 240, 247, 257, 263, 277, 283, 290, 296, 302, 310, 321, 328, 340, 351, 357, 363, 369, 384, 398, 408, 421, 431, 447, 453, 460, 475, 482, 496, 508, 515, 520, 526, 533, 540.
- **career-profile-save** (26): 29, 40, 50, 56, 62, 74, 80, 92, 99, 107, 120, 138, 146, 153, 165, 176, 203, 214, 225, 237, 247, 253, 259, 269, 276, 284.
- **match-and-queue** (52): 41, 47, 53, 58, 64, 69, 79, 85, 92, 98, 117, 123, 129, 136, 146, 159, 164, 169, 179, 187, 203, 218, 224, 233, 240, 246, 253, 265, 286, 292, 298, 304, 310, 320, 326, 342, 349, 361, 367, 379, 386, 393, 400, 410, 420, 427, 434, 473, 479, 485, 495, 501.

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

## Remaining deferrals: 55, with the reason

Reason keys: **WEB** = a web-only affordance or display (the built page does not exist yet; the gate's
gap pass owns it), **MAIL** = the Confirmed Submission email, **RACE** = needs a second connection to
hold a specific lock, **EXPIRY** = the 12-month retention worker, **SUITE** = existing behaviour owned by
another suite the contract says is unchanged, **DECIDED** = the map says no test.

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

No scenario is missing from the contract map. The deferral list is complete for the 55.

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

## Gate result [6a] (QA gate, lead tier, 2026-11-21)

**Verdict: FAIL** on candidate `feat/feat-0017-qa-gate` (backend and frontend merged, product code untouched). Two product
defects stay open as blockers below; everything else is green. Evidence is under `logs/qa-gate-*.log` (gitignored) and
`logs/qa-gate-api-{unit,int}.json`; each full suite ran once on the final candidate.

### Per-suite counts

| Suite | Result |
|---|---|
| contracts (test, typecheck, lint) | 25 files, 1193 pass; typecheck and lint clean |
| api unit | 167 files, 8832 tests: 8748 pass, 0 fail, 84 skipped (pre-existing; none in FEAT-0017 files). `qa-added-facts.feat-0017.spec.ts` 75/75 |
| api integration | 192 files, 5534 pass, 0 fail, 0 skipped (before the new spec below). `added-facts.feat-0017.int-spec.ts` 262/262, `added-facts-backend.int-spec.ts` 21/21 |
| api typecheck, lint | clean (re-run after the migration spec's final shape) |
| web | 184 files, 3415 pass, 12 skipped (pre-existing); typecheck and lint clean. New `added-facts-fixtures.test.ts` 13/13 |
| e2e typecheck, lint, support unit | clean |
| e2e `added-skills.feat-0017.spec.ts` (Playwright, port 5377) | 40 tests: 30 pass, 10 fail, all ten on BLOCKER[frontend]-1. With a temporary whitespace-tolerant name matcher (reverted, not committed) the same run was 36/40, and the other four were test defects, now fixed |
| new `qa-added-facts-migration.feat-0017.int-spec.ts` | 15 tests: 13 pass, 1 expected fail (`it.fails`, NOTE[security]-1), 1 red (BLOCKER[backend]-1, development-only) |

### Repairs to the authored specs (test changed, never product code)

- `apps/api/test/added-facts.feat-0017.int-spec.ts`: parse error, type and lint errors, `termsCheckedOn` "2026-10-16" (:158),
  `sourceQuote: null` in draft sections, and ~30 seed defects fixed against the DB check constraints and
  `application-match.ts`, `added-facts-gate.ts`, `submission-state.service.ts`. Flag-off tests now use the flag-off app.
  :64 no longer depends on tie order. :202 and :70 accept the architecture's "strip repair" outcome (architecture.md "Strip
  repair" items 6, 7). :540 uses the hedge case that really blocks. 262/262, two clean runs.
- `qa-added-facts.feat-0017.spec.ts`: :209 uses a new one-liner fact A3 with its own id (api-contract.r1.md claim check; a
  line says only what its cited facts say). :328 moves the "Led a team" case to the unjudged path (architecture "generation"
  step 4; the judged-supported path passes it by design). :324 drops A7 from the validator map, giving `unknown_fact`
  (architecture "generation" step 4: the map holds this Application's added facts only). :333 targets
  `added-facts/added-fact-contact-detail.ts` (`containsAddedFactContactDetail`, which catches the link) per the lead ruling;
  the shared `containsContactDetail` is unchanged and still asserted for email and phone.
- `apps/web/src/shared/testing/added-facts-fixtures.ts`: `editableWithFacts()` and `freshLifted()` use schema-valid
  `AddedFactUsed` entries (`used()` helper), guarded by the new parse test.
- `apps/e2e/tests/added-skills.feat-0017.spec.ts`: :167 "0 of 10 sentences" (C-AF-19 counts sentences only; copy deck);
  :194/:200 the forged tick keeps the API 422 body and empty-store assertions and drops the C-AF-51 UI assertion (no UI save
  happens); :288 C-AF-21 is asserted in the Added section (design-spec.r1.md:308). Also: `forged()` no longer sends a JSON
  content-type with no body (the api answered 400 for the empty JSON body); the queue bypass and the two Activation Gate
  marker tests run as the Operator, because `/queue` and the sample routes are `ConvertedFeature("submission")`
  and `CONVERTED.submission` is false for any other Candidate (`feature_not_yet_available`).
- Scenario recount: the seven feature files hold 32+67+22+52+60+41+48 = **322** scenarios. CURRENT.md is right; the README's
  323 is one high (outlines counted once).

### DevOps and cross-cutting checks (new `qa-added-facts-migration.feat-0017.int-spec.ts`, testcontainers, two Candidates)

- Migration 0042 up on a database built to 0041: rows keep their values, new columns read their defaults, no backfill.
  `down` then `up` again: marker, table and columns removed and recreated, Applications untouched, old causes still enforced.
- RLS on `application_added_fact`: forced, one `_candidate` policy naming `bound_candidate`; Candidate B reads none of A's
  facts, cannot insert, update or delete a row carrying A's `candidate_id`, and re-pointing the setting shows nothing.
- Constraints refuse a skill-only fact with a sentence, a one-liner without a role, a text/text_key mismatch and an
  unpaired confirmation.
- Rollback runbook Level 2 statements a to d run once per Candidate, each in its own bound transaction, take all five
  counts from non-zero to 0 and leave live Applications and the schema in place; a run bound to one Candidate leaves the
  other's residue (why the runbook loops); queued Applications without added facts stay queued.
- SEC-001 flag-off tests were already in the int spec (`SEC-001 TM-0017-17 (a)..(d)`, lines ~1660 to 1770) and pass:
  stale documents with a non-empty `cited` stay unsendable with the flag off on queue, sample, sample/approve and the
  submit-time check; an empty `cited` queues.
- Truth guard, staleness, queue gate and cross-Candidate API 404 (view, add, patch, delete, confirm on another Candidate's
  Application) are covered by the passing int and unit specs above.

### Inherited reds (docs/ops/known-failures.md)

None observed: api unit and api integration had 0 failures, so the registry A2 routes, the RLS catalog and
migration 0033 UPG entries did not fail on this candidate.

### Blockers

- `BLOCKER[frontend]-1`: the accessible name of each tick checkbox is "Figma , I have used this" (a stray space before the
  comma); copy-deck C-AF-74 is `{term}, I have used this`. `apps/web/src/components/application-record/ui/ats-score-card.tsx:135-136`
  renders `<bdi>{term}</bdi><span className="sr-only">{tickName}</span>`; in Chromium the absolutely positioned sr-only span is
  blockified and the name computation joins it with a space (jsdom has no layout, so the web unit test passes). Fix: give the
  checkbox an `aria-label` built from the term and C-AF-74, or put the sr-only text in the same inline flow. Ten e2e tests fail
  on it: tick:50, :80, :87, :243, :330, :367, entry-points:95, truth-guard:447, career-profile-save:29, tick:140. The spec
  stays strict; do not loosen the matcher.
- `BLOCKER[backend]-1` (development only, no production impact): `0042-added-facts.ts` `down()` clears the two new causes
  with an `update application` that runs as the owner with no Candidate bound; `application` has forced row security, so that
  update touches no row (verified by test: 0 rows affected) and the restored 7-value check then fails (`application_blocked_claim_cause_check`, 23514) whenever
  any Application holds `skill_only_in_bullet` or `added_fact_hedge`. Test: `qa-added-facts-migration.feat-0017.int-spec.ts`
  "a row that holds a new cause does not stop the round trip". Fix: add the restored check `not valid`, or clear the rows with
  row security off for the transaction. A `down` with no such row passes.

### Notes (PASS WITH NOTES items, not blockers)

- NOTE[security]-1: `application_added_fact.application_id` has a plain foreign key, so at the database level a Candidate bound
  as B can insert a row with B's own `candidate_id` that points at A's Application. Pinned as an expected failure
  (`it.fails("Candidate B cannot attach a fact to A's Application at the database level")`); it turns green-and-fails the run
  when a composite foreign key `(candidate_id, application_id)` lands. A's reads are unaffected (the policy filters on
  `candidate_id`) and the api refuses it with 404 (int spec), so ownership rests on the repository checks.
- NOTE[security]-2 (for [7]): `POST /v1/applications/:id/added-facts/confirm` carries no `ConvertedFeature("submission")`
  (`added-facts.controller.ts:47`) and the contract is silent, so a non-Operator Candidate can queue an Application through it
  (e2e match-and-queue:246 and :326 pass as BOLA, `submission_state: "queued"`), while the existing `/queue` answers
  `feature_not_yet_available` for the same Candidate. Downstream it is fail-closed: the worker's `candidate-job-runner.ts:57`
  refuses a non-converted Candidate's `submission` work with `feature_not_yet_available`. Not changed here; Security decides
  whether the confirm route must carry the same guard.
- NOTE[design]: lifecycle:330 asserts the Outreach record after a blocked added fact as `{ body: null, sentences: null,
  last_failure: "blocked" }`. The gherkin says "removed everywhere"; architecture.md:49 and :285 keep the existing source guard,
  and `first_failed_sentence` keeps the text under the existing blocked-sentence record.
- NOTE[spec]: `closesGap` closes a term when a one-liner names it by the ATS matcher, so a later tick of that term is
  `term_not_a_gap` (consistent with OD-13); the lift in `application-match.ts` takes the first covering fact, so tie order
  matters when the clock is fixed (the int spec no longer depends on it).
- Remaining deferrals: the 55 listed above stand (267 of 322 scenarios automated). The cheap additions above close the
  RLS, migration, rollback and flag-off items from the DevOps and Security carry-overs.
- Release gate: Design review [6b], Security [7] and code review [8] follow; this result does not change their inputs except
  BLOCKER[frontend]-1, which the design review should see (the profile checkbox name is C-AF-7 only, per the earlier route).

## Resolution (2026-11-21, lead)

Gate FAIL resolved by repair waves on the feature branch: wave 1 `03dc2c71` (tick label, 0042 down, confirm guard),
wave 2 `fb2b24ec` (focus, profile checkbox name), wave 3 `98bd0b89` (SEC-R01/R05/R06), wave 4 `38d46d8d` (CR-1, CR-3).
Combined recheck on `a0829570`: e2e 40/40; api unit 8746 pass / 0 fail (vs 8748 at the gate: wave 3 deleted the JS
`duplicateKey` test and reshaped rules rows, wave 4 added 4); int specs 32 + 262 + 21 + 42 + 14 pass; web 3420 pass;
typecheck and lint clean in four packages. Logs: `logs/final-*.log`. Status: green.
