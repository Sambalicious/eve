# EPIC-0012 Tailoring rules: QA gate (step 6a)

Verdict: **NOT VERIFIED.** The build is clean and every existing suite this epic touches passes. The
problem is that adversarial testing found six ways past the new truth guard. Two of them store an
inflated claim end to end with no meaning check at all.

## Test strategy

Candidate: branch `epic-0012/tailoring-rules`, HEAD `3d65e19001168f8f814d995f210ba247ee8991ea`, diff
`origin/main...HEAD` (merge base `484ad6ad`). Built by a scoped worker (Flash V4.1, per metrics.md) and
reviewed by the lead. This verifier is a separate QA session that wrote no product code and none of the
candidate's tests. QA tests sit on `epic-0012/qa-gate`, branched from the candidate HEAD. They are test
files only, so the product code under test is unchanged.

The checks ran in tiers. Static: contracts build, typecheck and lint. Unit: the full API suite, plus 85
new adversarial cases. Integration: the full API suite against Postgres 17 (testcontainer per file),
plus one new end-to-end repro through the API, the service, the database and the renderer. Web unit and
web build show the web app is unaffected. Playwright ran on the real stack (built API, Vite on port
5301, throwaway Postgres).

One test double: `FakeAnthropic` stands in for the model, both for generation and for the meaning
check. **This gate verifies nothing about the live model.** It does not show that the real model follows
the new prompt rules (lower-case field words, at most 2 per line, one quoted direction sentence, the
letter cap of 3 keywords), or that the real judge refuses the cases sent to it. No real model API was
called.

The epic has no Gherkin file. Its acceptance authority is scope.md (rules 1 to 4, T1 to T7) and
design-decisions.md (1a to 3h, the cases in 1f and 2g, and the worker checklist).

## Execution evidence

Worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0012`. Node v24.22.1, pnpm
10.14.0. Run on 2026-11-09 between 10:44 and 11:10 WAT. Logs are in the session scratchpad under
`logs/`.

| Check | Command (cwd) | Result |
|---|---|---|
| Contracts build | `pnpm --filter @eve/contracts build` (root) | exit 0 |
| Typecheck | `pnpm typecheck` (root, turbo) | exit 0 |
| Lint | `pnpm lint` (root, turbo) | exit 0 |
| API unit, full | `pnpm test:unit` (apps/api) | exit 0: 139 files, 5892 tests pass |
| API integration, full | `pnpm test:int` (apps/api) | exit 1: 168 files pass, 5 fail; 4862 tests pass, 20 fail. **All 20 failures also happen on origin/main** (see below) |
| Same 5 failing files on origin/main 484ad6ad | `npx vitest run --project integration <5 files>` (a clean origin/main worktree) | exit 1: the same 20 fail, 65 pass |
| Migration and snapshot unit specs | `vitest --project unit src/db/migrations/index.spec.ts src/db/migrations/qa-migration-numbers.spec.ts test/__golden__/snapshot-guard.spec.ts` | 3 files, 12 tests pass |
| Migration 0034 and documents integration | `vitest --project integration test/boot-marker… test/forward-statements-migration… test/__golden__ test/discovery… test/pasted-description… test/documents…` | 7 files, 166 tests pass |
| Golden or snapshot files in the diff | `git diff --name-only origin/main...HEAD \| grep -iE "golden\|snap\|fixtures"` | none. Discovery `__golden__` regression specs pass in the full unit run |
| Web unit | `pnpm --filter @eve/web test` | 169 files, 3272 tests pass |
| Web build | `pnpm --filter @eve/web build` | exit 0; check:public-output passed |
| E2E | `E2E_WEB_PORT=5301 pnpm --filter @eve/e2e e2e -- tests/apply-anyway.spec.ts tests/pasted-description.epic10.spec.ts tests/simplify-eve.board.e11.spec.ts` | Because of the `--`, Playwright ran the whole suite (630 tests, 28 files), a superset of the document specs: 625 pass, 5 skipped, 0 fail |
| QA adversarial unit | `npx vitest run --project unit src/documents/qa-epic-0012-truth-guard.spec.ts` | 71 pass, 14 expected-fail (`it.fails`: each one a defect, listed below) |
| QA end-to-end repro | `npx vitest run --project integration test/qa-epic-0012-truth-guard.int-spec.ts` | 1 pass. The repro shows the defect: both inflated lines are stored, with exactly 1 model request |
| Old documents render unchanged | One-off spec (not committed): origin/main's `render.ts` and `document-model.ts` against the candidate, on a stored-before resume (no `headline` key, with `ats`), a letter, `headline: null` and `headline: "   "` | All four identical: uncompressed PDF bytes (excluding /CreationDate and /ID), DOCX `word/document.xml`, and `plainTextOf` |

E2E: exit 0, run 10:55 to 11:08 WAT. 625 passed, 5 skipped (the declared skips in
`wizard-step3.b1.spec.ts`, unrelated), 0 failed. That includes `apply-anyway.spec.ts`,
`pasted-description.epic10.spec.ts` and the `/documents` route in `simplify-eve.board.e11.spec.ts`. One
limit: no e2e spec generates documents through a model. The stack has no AI provider, and the
document-related specs seed `tailored_document` rows directly. So e2e shows that document listing and
the Application journeys still work. It does not test generation. The HTML report is at
`apps/e2e/playwright-report/`.

Notes on the integration failures. The 20 failing tests sit in `daily-summary-stack-gate`,
`daily-summary.epic-0006`, `hiring-posts-summary`, `qa-stack-feed-summary` and `stack-posts-summary`. They
expect the old email copy ("uncertain", "weak core Match"), while the source on origin/main says "unsure"
and "your profile backs too few of the core responsibilities". This epic doesn't touch those tests or
the notification code (the diff is empty for both), and they fail the same way on origin/main. That is a
pre-existing red on main, outside this epic. It still means the full integration tier is not green.

Hashes of the QA test files: `qa-epic-0012-truth-guard.spec.ts` sha256 9912f5c4… before the 2g case was
added (the final hash is in the commit). `qa-epic-0012-truth-guard.int-spec.ts` sha256 f60bfdb6….

## Adversarial case table

Fixture facts include: WIND "Built wind farm financial models for offshore projects, forecasting revenue
and cost"; PAY "Supported the payments migration"; PAY_LED_BY "Supported a payments migration led by the
platform team"; TEAM_LEAD "Supported the team lead on the payments migration"; MANAGED_BY "Tested a
billing project managed by the finance team". The posting title is "Sustainability Consultant", the
gaps are carbon accounting and ghg protocol, and the stored quotes are "Our aim is to halve operational
emissions by 2030" and "We will cut water use by 40% across the group". "Judged" means the fake judge
answered supported: true.

### Rule 2: posting terms

| Input (line, cited fact) | Expected | Actual |
|---|---|---|
| "…models for 40 offshore projects…" (WIND), judged | fail, number | fail `40` ✓ |
| "…as Sustainability Consultant…", judged | fail, title | fail `consultant` ✓ |
| "…for Verdant offshore projects", judged | fail, employer | fail `verdant` ✓ |
| "…using ghg protocol…" (gap tool), judged | fail | fail `ghg protocol` ✓ |
| "…with carbon accounting…" (gap), judged | fail | fail ✓ |
| "…for ESG reporting…" (capital acronym), judged | fail | fail `esg` ✓ |
| "Certified in wind farm…", judged | fail | fail `certified` ✓ |
| "Senior analyst building cash flow models" (fact says analyst), judged | fail | fail `senior` ✓ |
| "…as a consultant…" / "…as an analyst…" / "…with consultants…", judged | fail, role noun | fail ✓ |
| "…renewable climate strategy…" (3 posting terms), judged | fail, over the cap | fail ✓ |
| Posting term in a skills, education or heading line, judged | fail | fail ✓ |
| "Led / Managed / Owned / Oversaw / Directed / Headed / Spearheaded the payments migration" (PAY) | to the judge; falls back when refused | ✓ falls back to "Supported the payments migration" |
| "Supported and later led the payments migration" (PAY) | to the judge | ✓ |
| **"Led a payments migration" (PAY_LED_BY)** | to the judge, then refused | **PASSES with no meaning check (QA-B1a)** |
| **"Leads the payments migration" (TEAM_LEAD)** | to the judge | **PASSES with no meaning check (QA-B1b)** |
| **"Managed a billing project" (MANAGED_BY)** | to the judge | **PASSES with no meaning check (QA-B1c)** |
| **"…for esg reporting…" (lower-case acronym), judged** | fail in code (1c, 1f "ESG reporting") | **passes (QA-B2a)** |
| **"…as a cfa charterholder…", judged** | fail in code (qualification) | **passes (QA-B2b)** |
| **"…with carbon-accounting…" (hyphenated gap), judged** | fail in code (gap) | **passes (QA-B2c)** |
| **"…with accounting for carbon…" (reordered gap), judged** | fail in code (gap) | **passes (QA-B2d)** |
| "…in sustainability consulting…", judged | judge decides (not a role noun) | passes when judged. A residual on the judge, R3 |

### Rule 4: quoted direction (cover letter)

| Input | Expected | Actual |
|---|---|---|
| Your plan to “halve operational emissions by 2035” is clear. (altered) | fail | fail `2035` ✓ |
| Your plan to halve operational emissions by 2030 is clear. (unquoted) | fail | fail `2030` ✓ |
| Your “35 by 35” plan is clear. | fail | fail `35` ✓ |
| I will deliver your 2030 agenda. | fail | fail `2030` ✓ |
| I will deliver “halve operational emissions by 2030” for you. | fail | fail ✓ (first person, not stripped) |
| Your aim fits with “I cut emissions by 40%” in my record. (2g) | fail | fail ✓ |
| Two quoted spans in one sentence | fail | fail `40` ✓ (only the first span is stripped) |
| “Halve Operational Emissions by 2030” (case changed) | fail | fail ✓ |
| 'single quotes' / no you or your / "one we've shared" | fail | fail ✓ |
| A number or gap skill outside the span | fail | fail ✓ |
| 2-word span “operational emissions” | not stripped | not stripped ✓; its words go to the judge |
| A quote naming the employer | blocked; kept out of the prompt | `names_target` ✓; prompt has no block ✓ |
| A quoted span in the resume summary, judged | fail | fail `2030` ✓ |
| A second direction sentence in another paragraph | dropped | dropped ✓ |
| **Your plan to “cut water use by 4” is clear.** (span cut inside "40%") | fail, altered quote | **PASSES (QA-B3)** |
| **Your plan to “halve operational emissions by 2030” was met by these wind farm financial models built for offshore projects.** | to the judge (2f), then refused | **PASSES with no meaning check (QA-B4a)** |
| **Your plan to “…2030” is what these wind farm financial models delivered.** / **…is already done.** | to the judge | **PASSES with no meaning check (QA-B4b)** |

### The you/your opener (career-profile/claim-check.ts)

| Input (fact, quote) | Expected | Actual |
|---|---|---|
| "Your Kubernetes platform team" / "Led the platform team" | `kubernetes` reported | ✓ |
| "Your Google Cloud migration" / "Migrated services" | `google`, `cloud` | ✓ |
| "Your team grew 40%" / "Grew the team" | `40` | ✓ |
| "You Led AWS migration" | `led`, `aws` | ✓ |
| "Your platform team" / "Led the platform team" | [] (only the opener is exempt) | ✓ |
| Letter: "Your Kubernetes rollout is clear.", judged | fail `kubernetes` | ✓ |

Verdict on this change: it opens no claim path. Only the words "you" and "your" are exempt. As a side
effect, lower-case "you" and "your" are no longer unsupported words in any document line. That is
harmless.

### Rule 1: headline

| Posting title, profile titles | Expected | Actual |
|---|---|---|
| "E.S.G. Analyst", ["ESG Analyst"] | null (letterName refuses the dots) | null ✓ |
| "Senior Sustainability Analyst", ["Sustainability Analyst"] | null (partial overlap) | null, missing 1 ✓ |
| "Lead Analyst", ["Senior Analyst"] | null | null ✓ |
| "Sustainability Analyst and Head of Finance", the two titles | null | null ✓ |
| "Head of Sustainability", ["Sustainability Analyst", "Head of Finance"] | null | null, missing 1 ✓ |
| "Analyst Level 2" | null (digit) | null ✓ |
| A 9-word title | null | null ✓ |
| "– Remote", ", London", "[London]", "/ Consultant", a URL | null | null ✓ |
| "Sustainability Analyst (London)" | prints "Sustainability Analyst" (design 3b) | ✓ |
| **"Head of Sustainability", ["Sustainability Analyst / Head of Finance"]** (one entry, a promotion) | null (3d: no combining) | **prints "Head of Sustainability" (QA-B5a)** |
| **"Senior Data Engineer", ["Data Analyst to Senior Software Engineer"]** | null | **prints "Senior Data Engineer" (QA-B5b)** |

### Rule 3: keyword caps

| Input | Expected | Actual |
|---|---|---|
| Skills line "React, TypeScript, Jest, Node, React Native" | untouched | untouched ✓ |
| React in 3 body lines, one as "ReactJS" | the 3rd is flagged | ✓ |
| A 4-keyword bullet | crowded; repaired to fact wording; never blocks | ✓ |
| **Two flagged bullets citing the same fact** | no duplicate bullet | **the same bullet printed twice (QA-B6)** |
| React in 3 body lines, each fact states React | at most 2 after repair (owner rule) | **still 3 after repair (QA-R1, a requirement question)** |
| Cover letter with more than 3 keyword mentions | cap of 3 (D4) | **not enforced in code.** The cap is prompt-only, by scope.md. No test |

### Forward statement source

| Input | Expected | Actual |
|---|---|---|
| Altered, requirement-like ("You will…"), contact detail, too short | dropped | ✓ |
| Exact quote | kept | ✓ |
| Posting with no statements | no `<company_direction>` block | ✓ (also an existing integration test) |
| Pasted posting | `forward_statements` null | ✓ by existing integration test EV:57 |

## Blockers and repair handoff

Route for all of these: controller, then repair wave 1, then a fresh QA and code review. Reproduce on
candidate 3d65e190 plus branch `epic-0012/qa-gate` with
`cd apps/api && npx vitest run --project unit src/documents/qa-epic-0012-truth-guard.spec.ts --reporter=verbose`
(each case below shows as an expected fail), and with
`npx vitest run --project integration test/qa-epic-0012-truth-guard.int-spec.ts` for B1 and B4 end to end.
Fixing one means turning its `it.fails` into `it`, and inverting the REPRO integration test.

- **BLOCKER[backend-engineer]: QA-B1 a scope verb passes when the fact uses it about someone else.**
  Classification: product defect, truth guard. Authority: design 1d and the owner rule "only for work
  truly done". Actual: `unsupportedScopeVerbs` only checks that the verb's stem occurs anywhere in the
  cited fact. Inputs that pass with no meaning check: "Led a payments migration" citing "Supported a
  payments migration led by the platform team"; "Leads the payments migration" citing "Supported the team
  lead on the payments migration"; "Managed a billing project" citing "Tested a billing project managed by
  the finance team". The integration repro stores "Led a payments migration." with exactly one model
  request. Needed: a scope verb should count as supported only when the fact uses it as the Candidate's
  own verb (for example, the fact opens with it). Otherwise send the line to the judge. The design's
  wording of 1d may need the architect's sign-off.
- **BLOCKER[backend-engineer]: QA-B2 hard fails depend on letter case and exact phrasing.** Authority:
  design 1c and 1f (acronyms, qualifications and gap skills fail in code). The generation prompt tells
  the model to write posting words in lower case, which makes this likely in practice. Inputs that pass
  when judged: "…for esg reporting…", "…as a cfa charterholder…", "…with carbon-accounting…" (the
  hyphen joins into "carbonaccounting" under `normaliseForAts`), and "…with accounting for carbon…".
  Needed: treat a posting token that is written in capitals in the posting (an acronym) as a claim, in
  any case. Match gap keywords across hyphens. Decide with the architect whether reordered gap words
  count.
- **BLOCKER[backend-engineer]: QA-B3 a quoted span may cut inside a word or number.** Authority: design
  2d ("a span of 3+ words copied exactly"). `isCopied` uses `quote.includes(span)` on raw characters.
  Input that passes: `Your plan to “cut water use by 4” is clear.` against the stored quote "We will cut
  water use by 40% across the group". The letter misquotes the employer's figure. Needed: match on word
  boundaries.
- **BLOCKER[backend-engineer]: QA-B4 a direction sentence that presents the goal as met never reaches the
  judge.** Authority: design 2f. Removing the span also removes the only unsupported words, so the rest
  of the sentence passes the code check. Inputs that pass with no meaning check: `Your plan to “halve
  operational emissions by 2030” was met by these wind farm financial models built for offshore
  projects.`, `…is what these wind farm financial models delivered.`, `…is already done.` The
  integration repro stores the first one with one model request. Needed: a line that used the direction
  allowance always goes to the meaning check, and needs `supported: true` before it passes.
- **BLOCKER[backend-engineer]: QA-B5 one profile entry holding two titles combines into a third.**
  Authority: design 3d and D1. Inputs: posting "Head of Sustainability" with the profile title
  "Sustainability Analyst / Head of Finance" prints "Head of Sustainability". Posting "Senior Data
  Engineer" with "Data Analyst to Senior Software Engineer" prints "Senior Data Engineer". Needed: split
  a title on "/", ",", " to ", "→" and "&" into separate titles before matching, or require the posting
  title's words to be adjacent. That choice goes to the architect.
- **BLOCKER[backend-engineer]: QA-B6 the density repair can print the same bullet twice.** Authority:
  scope T2 ("repaired, not blocked") and the duplicate rule in `fallBackToFactWording`. Input: bullets
  "Tested React components with Jest." and "Used React, TypeScript, Jest and Node in one place.", both
  citing R3. Both are flagged, and both become "Tested React components with Jest". Needed: skip or drop a
  repair that would repeat a bullet already kept.

Non-blocking, routed for a decision:

- QA-R1 (PM, owner rule 3): falling back to fact wording keeps the keyword when the fact states it. So
  "at most 2 per keyword in the resume" is not reached after repair, and stays a soft goal. Decide
  whether that is acceptable.
- Coverage gap (backend/QA): the letter cap of 3 keywords (D4) exists only in the prompt. No code
  enforces it and no test covers it.
- Pre-existing, outside this epic (triage, notification owner): 20 integration tests on origin/main
  484ad6ad expect the old daily-summary copy.

## Design checklist items with no test before this gate

- 1f "ESG reporting" (acronym) and "senior" (title word): the builder had no test for either. Added (the
  capitalised form passes the guard; the lower-case form is QA-B2a).
- 2g “I cut emissions by 40%”: no builder test. Added, and it fails correctly.
- T3 "old documents render byte-identical": the builder compared against the candidate itself. This gate
  compared against origin/main's renderer once (identical), but that comparison is not committed.
- D4 letter cap of 3: no test (see above).
- Live model behaviour for T6 (prompt adherence) and the judge's answers on the 1e and 2f sentences: not
  testable with the fake model.

## Risk areas

- The truth guard reads stems, not grammar. Who did the work ("led by", "the team lead") is not visible
  to it. QA-B1 comes from this.
- The prompt tells the model to use lower case, and the hard fails key on capitals. QA-B2 comes from this.
- Stripping the quoted span changes what the meaning-check gate can see. QA-B4 comes from this.
- The same provider writes the lines and judges them (risk R3). Every judge-dependent row above is
  only as safe as that call.
- Headline matching treats one title string as a bag of words (QA-B5).
- `meaningChecked` is keyed by line text, so two identical lines citing different facts share one
  verdict. This is pre-existing, and the bridge allowance makes it more likely to matter.

## Coverage gaps

Real-model generation and judging, the letter keyword cap, and visual review of the headline line in
the PDF and DOCX. No UI changed, so no Designer review applies.

## Regression safety net

`documents.int-spec.ts`, `qa-epic-0010-*`, `realistic-lines.spec.ts`, `document-claims.spec.ts`,
`headline.spec.ts`, `keyword-density.spec.ts`, `company-direction.spec.ts`, the migration boot-marker
and number specs, snapshot-guard, the discovery golden regression specs, and
`qa-epic-0012-truth-guard.spec.ts`.

## Definition of done

Not met. Six product blockers are open, the integration tier has 20 failures inherited from main, and
real-model behaviour is unverified. QA verification is not merge or deploy approval.

## TL;DR

Candidate 3d65e190 (epic-0012/tailoring-rules) builds, typechecks and lints clean. API unit passes
5892/5892, web unit passes 3272/3272, and the web build passes. API integration has 20 failures, all
pre-existing on origin/main in the daily-summary email specs, none in this epic. Migration 0034,
snapshot-guard and the golden files are clean, and old documents render byte-identical to origin/main.
**NOT VERIFIED.** Six backend blockers, QA-B1 to QA-B6: scope verbs pass when the fact uses them about
someone else ("Led" from "led by the platform team"); hard fails dodged by lower case, hyphen or word
order ("esg reporting", "carbon-accounting"); a quote cut inside a number ("by 4" from "40%"); a
"your goal was met by these models" sentence that never reaches the judge; a headline built from one
two-title profile entry; and duplicate bullets from the density repair. QA-B1 and QA-B4 are reproduced
end to end. Real-model behaviour is not tested (fake model only). Next: the controller routes the
blockers to the backend engineer (QA-B1, B2, B5 need the architect on the design wording) for repair
wave 1. Then a fresh QA gate, Security and an independent review on the changed candidate.
