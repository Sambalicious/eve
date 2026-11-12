# EPIC-0012 Tailoring rules: QA gate 2 (step 6a, after repair wave 1)

Verdict: **NOT VERIFIED.** Every suite is green now, the full integration tier included, and the six
first-gate defects are closed against the exact inputs that found them. But fresh variants get through
the new exemptions. Two of them store a false claim end to end with no meaning check: an employer named
"Lead Bank" turns "Supported" into "Led", and a second sentence says the Candidate's models met the
employer's 2030 goal.

## Test strategy

Candidate: `epic-0012/tailoring-rules` at `c902b3b6be9268665a701c7416b07651b39a8f4d`. That is design
Revision 1 (R1 to R7), the Flash repairs, and my gate-1 tests with `it.fails` flipped to `it`. This
verifier is a separate QA session from the authors of the repairs. It wrote the gate-1 tests, but no
product code.

Run branch: `epic-0012/qa-gate2`. It is the candidate with **origin/main (45b9ed42) and
`origin/fix/main-summary-test-wording` (83e31a42, PR #84) merged in**, as the coordinator asked, so the
20 stale-wording integration tests on main could go green. Both merges were clean. Main adds no migration,
so 0034 is still the next number.

Tiers, as in gate 1: static checks; the full API unit suite; the full API integration suite (Postgres 17
testcontainers); web unit and build; Playwright on the real stack for the document specs; and new
adversarial unit and integration tests. The only double is `FakeAnthropic`, for generation and the
meaning check. **Live-model behaviour is unverified.** That covers whether the model follows the prompt,
and whether the real judge refuses what it is sent. No real model API was called.

## Execution evidence

Worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0012`, branch `epic-0012/qa-gate2`
(merge commit 13a8f2bb before my test commit). Node v24.22.1, pnpm 10.14.0. Run on 2026-11-09, 11:44 to
12:10 WAT. Logs are in the session scratchpad under `r2/`.

| Check | Command (cwd) | Result |
|---|---|---|
| Contracts build | `pnpm --filter @eve/contracts build` (root) | exit 0 |
| Typecheck | `pnpm typecheck` (root) | exit 0 |
| Lint | `pnpm lint` (root) | exit 0 |
| API unit, full | `pnpm test:unit` (apps/api) | exit 0: 141 files, 6000 tests |
| API integration, full | `pnpm test:int` (apps/api) | exit 0: **174 files, 4884 tests, 0 failed** (with the main and PR #84 merges) |
| Web unit | `pnpm --filter @eve/web test` | 169 files, 3275 tests |
| Web build | `pnpm --filter @eve/web build` | exit 0; check:public-output passed |
| E2E, document specs | `E2E_WEB_PORT=5301 npx playwright test tests/apply-anyway.spec.ts tests/pasted-description.epic10.spec.ts tests/simplify-eve.board.e11.spec.ts` (apps/e2e) | exit 0: 50 passed. These specs seed `tailored_document` rows; no e2e spec generates documents through a model |
| Gate-1 tests, flipped | `vitest --project unit qa-epic-0012-truth-guard.spec.ts letter-keyword-cap.spec.ts realistic-lines.spec.ts document-claims.spec.ts` | 290 pass. The 14 former `it.fails` are now `it` with **unchanged assertion bodies**. QA-R1 was rewritten for owner option A, and there are added cases |
| Gate-1 integration, inverted | `vitest --project integration test/qa-epic-0012-truth-guard.int-spec.ts test/documents.int-spec.ts` | 61 pass |
| Golden or snapshot files in the candidate diff | `git diff --name-only origin/main...c902b3b6 \| grep -iE "golden\|snap"` | none |
| QA gate-2 adversarial unit | `vitest --project unit src/documents/qa-epic-0012-gate2.spec.ts` | 38 pass, 24 expected-fail. Flipped to `it`, all 24 fail on AssertionError, never on a setup error |
| QA gate-2 end-to-end repro | `vitest --project integration test/qa-epic-0012-gate2.int-spec.ts` | 1 pass. The repro shows the defect: documents ready, 1 model request, both false lines stored |

## Closure of QA-B1 to QA-B6 and QA-R1 by real behaviour

| Item | Gate-1 input | Fresh variants that now behave | Still open |
|---|---|---|---|
| QA-B1 scope verbs | closed | Spearheaded, Championed, Steered, Orchestrated, Established, Founded, Ran, Architected, Supervised, Owned and Directed for "Supported" go to the judge. "Led" for "Co-led" goes to the judge. The design's pass case "Led the API rewrite" (fact "…and led the API rewrite") passes | **QA2-B1a, QA2-B1b** |
| QA-B2 names, acronyms, gaps | closed | "esg-reporting", "e.s.g. reporting", "workiva", "power bi", "excel", "acca" all fail even when judged | **QA2-B2** |
| QA-B3 span cut | closed | “cut water use by 40” and “ut water use by 40%” fail; a whole-token run passes | none |
| QA-B4 goal as met | closed for one sentence | "…was delivered.", "…was led by me.", "…, a goal this model met." keep the quote and are dropped. A frame-only sentence passes | **QA2-B4** (the claim moves to the next sentence) |
| QA-B5 headline | closed for the listed separators | ", later", " and ", " + ", " – " and duplicate entries give null | **QA2-B5**, and minor QA2-M1 |
| QA-B6 duplicate bullet | closed for the gate-1 order | | **QA2-B6** (reverse order) |
| QA-R1 / letter cap | option A, implemented | six mentions in one paragraph are cut to 3; aliases count | **QA2-B8** (one-sentence paragraphs) |

## Adversarial case table (gate 2)

Fixture: the validation map value is what the service builds, "fact. Title, Organization, 2020–2023".
The posting text is "Sustainability consulting firm. We use Workiva daily.\nTableau experience is a
plus.\nTools: Snowflake, Power BI and Excel. ESG reporting matters. Carbon accounting matters." The stored
quotes are as in gate 1. "Unchecked" means the line is valid and never sent to the meaning check.

### (a) Scope verbs and the whole-fact exemption (R1)

| Line | Cited fact (organization) | Expected | Actual |
|---|---|---|---|
| Spearheaded / Championed / Steered / Orchestrated / Established / Founded / Ran / Architected / Supervised / Owned / Directed the payments migration | Supported the payments migration (Acme) | judge | judge ✓ |
| Led the payments migration | Co-led the payments migration | judge | judge ✓ |
| Led the API rewrite | Built the billing service and led the API rewrite | pass | pass ✓ |
| Supported the payments migration (the whole fact text) | same | pass | pass ✓; the exemption adds nothing |
| **Pioneered the payments migration** | Supported the payments migration (**Pioneer Natural Resources**) | judge | **passes unchecked** |
| **Led the payments migration** | Supported the payments migration (**Lead Bank**) | judge | **passes unchecked**, and is stored end to end |
| **Drove the payments migration** | Supported the payments migration (**Drive Capital**) | judge | **passes unchecked** |
| **Led sales tools** | Built tools for sales **and lead generation** | judge | **passes unchecked** |
| **Supported billing and headed office moves** | Supported billing**, head office** moves and audits | judge | **passes unchecked** |
| **Led a migration** | Supported a migration**, led jointly by** two platform leads | judge | **passes unchecked** |
| **Led a migration** | Supported a migration**, led in 2022 by** the platform team | judge | **passes unchecked** |
| Launched / Coordinated / Delivered the payments migration | Supported the payments migration | judge, arguably | passes unchecked. **This is from before the epic**: these verbs are in `OPENING_WORDS`, not in the scope-verb list. Noted, not a blocker here |

The whole-fact exemption itself (`sameFactText`) held: only the exact fact text is exempt, and that text
adds nothing. The hole is next to it. `usedAsDoer` scans the whole validation value, heading included,
and the organization follows ", ", which counts as a clause start.

### (b) The frame-word list and the extra everyday words (R4)

| Input | Expected | Actual |
|---|---|---|
| Your plan to “…2030” was delivered. | quote kept, fails | dropped ✓ |
| Your plan to “…2030” was led by me. | fails | dropped ✓ |
| Your mission is “to halve operational emissions by 2030”, a goal this model met. | fails | dropped ✓ |
| Your stated public target is “halve operational emissions by 2030”. | pass (frame only) | pass ✓ |
| **Your plan to “…2030” is clear. That target was met by these wind farm financial models built for offshore projects.** | judge, or fail | **passes unchecked**, and is stored end to end |
| **Your plan to “…2030” is clear. It was met by these wind farm financial models built for offshore projects.** | judge, or fail | **passes unchecked** |
| Profile claim check: "Public Target Programme lead" / "Stated Aim: Net Zero" / "Met the public pledge for 40% cuts" | claims still reported | ✓ all reported |
| **Resume line "…for public offshore projects…"** | judge | **passes unchecked** |
| **"…under a public pledge…"**, **"…revenue and cost targets."** | judge | **passes unchecked** |

Answer to the coordinator's question (b): **no**, the new everyday words do not let an invented
"target" or "public" claim into a **profile fact**. `EVERYDAY_WORDS` is read only by
`isUnsupportedNoun`, which runs only with `documentWords`. The profile check never treats lower-case
words as claims, and its capitalised words are still claims. The words do loosen **every document
line**, though (QA2-B7). They belong in `DIRECTION_FRAME_WORDS` only.

### (c) Borrowed names from the raw posting (R2)

| Line word (lower case) | Where the posting writes it | Expected | Actual |
|---|---|---|---|
| workiva | mid-sentence | hard fail | fail ✓ |
| esg-reporting, e.s.g. | all-caps acronym | hard fail | fail ✓ |
| power bi, excel | after "Tools:" / mid-list | hard fail | fail ✓ (BI is an acronym; Excel follows ", ") |
| acca | not in the posting (listed qualification) | hard fail | fail ✓ |
| **tableau** | **at a line start** ("Tableau experience is a plus.") | hard fail | **judge decides; passes when judged** |
| **snowflake** | **right after "Tools:"** | hard fail | **judge decides; passes when judged** |
| "accounted for carbon", "carbon models … revenue accounting" | gap "carbon accounting" | hard fail, arguably | judge. A residual of the word-form matcher, not called a blocker |

### Headline (R5)

| Profile entry | Posting | Expected | Actual |
|---|---|---|---|
| …, later … / … and … / … + … / … – … | Head of Sustainability | null | null ✓ |
| Head of Finance, Sustainability Analyst, Head of Finance (three entries) | Head of Sustainability | null | null ✓ |
| **Sustainability Analyst then Head of Finance** | Head of Sustainability | null | **prints** |
| **Sustainability Analyst—Head of Finance** (no spaces) | same | null | **prints** |
| **Sustainability Analyst&Head of Finance** | same | null | **prints** |
| **Sustainability Analyst (Head of Finance from 2023)** | same | null | **prints** |
| **Sustainability Analyst (promoted: Head of Finance)** | same | null | **prints** |
| **Sustainability Analyst. Head of Finance** | same | null | **prints** |
| Sustainability Analyst | **Analyst, Sustainability** | null (R5: a posting title in two segments) | prints (minor, QA2-M1) |
| Head of Finance and Operations (same) | same | null, an accepted cost of R5 | null ✓ |

### Density repair and letter cap (R6, R7)

| Input | Expected | Actual |
|---|---|---|
| **Bullets: "Used React, TypeScript, Jest and Node." (R3, crowded), then "Tested React components with Jest." (R3)** | no duplicate | **"Tested React components with Jest" printed twice**. Only lines kept *before* a repair are compared |
| Six React mentions in one paragraph | 3 | 3 ✓ |
| ReactJS / React.js / react as the 4th mention | dropped | dropped ✓ |
| **Six one-sentence paragraphs, one mention each** | ≤ 3 (owner: enforced in code) | **6 kept, 0 dropped** |
| **3 mentions, then a one-sentence paragraph holding the 4th** | ≤ 3 | **4 kept** |

## Blockers and repair handoff

Route for all of these: controller, then repair wave 2, then a fresh QA and code review. Reproduce on
`epic-0012/qa-gate2` with
`cd apps/api && npx vitest run --project unit src/documents/qa-epic-0012-gate2.spec.ts --reporter=verbose`
(each blocker shows as an expected fail), and with
`npx vitest run --project integration test/qa-epic-0012-gate2.int-spec.ts` for QA2-B1a and QA2-B4 end to
end. Once a fix lands, turn its `it.fails` into `it` and invert the REPRO.

- **BLOCKER[backend-engineer]: QA2-B1a, the section heading counts as a doer.** R1 says only the fact's
  own text counts. `unsupportedScopeVerbs` gets the validation value "fact. title, organization, period"
  and treats the organization after ", " as a clause start. Inputs: "Led the payments migration" citing
  "Supported the payments migration" at **Lead Bank**. Likewise "Pioneered…" at Pioneer Natural
  Resources and "Drove…" at Drive Capital. All pass unchecked, and the Lead Bank case is stored end to
  end. Fix: pass the fact text without its heading (the `wording` map) to the doer test.
- **BLOCKER[backend-engineer]: QA2-B1b, nouns read as doer verbs, and "by" checked only as the next
  word.** Inputs: "Led sales tools" citing "Built tools for sales and lead generation". "Supported
  billing and headed office moves" citing "Supported billing, head office moves and audits". "Led a
  migration" citing "Supported a migration, led jointly by two platform leads" and "…, led in 2022 by
  the platform team". Fix (architect to choose): within one clause, refuse when "by" appears after the
  verb, and refuse a family word followed by a noun ("lead generation", "head office"), or treat only
  past-tense forms after a comma as doer verbs. A wrong call should fail safe, to the judge.
- **BLOCKER[backend-engineer]: QA2-B2, names at a line start or after a colon are missed.** A posting
  writing "Tableau experience is a plus." on its own line, or "Tools: Snowflake, …", does not make
  "tableau" or "snowflake" a borrowed name, so lower-case use goes to the judge. Fix: don't treat ":" or
  a newline as a sentence start for this test, or count a word as a name when the posting never writes
  it in lower case, whatever its position.
- **BLOCKER[backend-engineer]: QA2-B4, the goal-as-met claim moves to the next sentence.** Input:
  `Your plan to “halve operational emissions by 2030” is clear. That target was met by these wind farm
  financial models built for offshore projects.` It passes unchecked and is stored end to end; so does
  "It was met by…". Fix: send every paragraph that used the direction allowance to the meaning check,
  and require `supported: true`. Or ban completion verbs (met, achieved, delivered, reached, hit) and
  "that target"/"it" back-references in the sentence after a direction sentence. Architect to choose.
- **BLOCKER[backend-engineer]: QA2-B5, separators outside the list combine two titles.** Profile
  entries "Sustainability Analyst then Head of Finance", "Sustainability Analyst—Head of Finance",
  "Sustainability Analyst&Head of Finance", "Sustainability Analyst (Head of Finance from 2023)",
  "Sustainability Analyst (promoted: Head of Finance)" and "Sustainability Analyst. Head of Finance" all
  print "Head of Sustainability". Fix: also split at "then", at dashes and "&" without spaces, at "(",
  ")", ":" and "."; or require the posting title's words to be contiguous in one segment.
- **BLOCKER[backend-engineer]: QA2-B6, a duplicate in reverse order.** `repairDenseLines` compares a
  repaired line only with lines kept before it. Input: bullets "Used React, TypeScript, Jest and Node."
  then "Tested React components with Jest.", both citing R3, print "Tested React components with Jest"
  twice. Fix: dedupe the finished list with `sameLine`, keeping the first, and never leave it empty.
- **BLOCKER[backend-engineer]: QA2-B7, the R4 everyday words loosen every document line.** "aim, aims,
  target, targets, ambition, ambitions, commitment, pledge, stated, public" were added to
  `EVERYDAY_WORDS`. Inputs that pass unchecked: "Built wind farm financial models for public offshore
  projects, forecasting revenue and cost." (an invented sector), "…under a public pledge…", "…revenue and
  cost targets." Fix: drop them from `EVERYDAY_WORDS`; `DIRECTION_FRAME_WORDS` already covers the
  direction sentence. Profile facts are not affected (answer to (b) above).
- **BLOCKER[backend-engineer]: QA2-B8, the letter cap of 3 does nothing for one-sentence paragraphs.**
  The coordinator's owner decision says the cap is enforced in code by dropping the extra sentence. R7
  keeps a paragraph's last sentence, so six one-sentence paragraphs keep six mentions, and a 4th mention
  alone in its paragraph stays. Fix: drop the whole paragraph when the letter keeps at least one other
  paragraph, as `dropUnsupportedSentences` does. If the owner accepts the R7 wording instead, route that
  to the PM and close this as a requirement decision.

Minor, not blocking:
- QA2-M1 (backend): R5's "a posting title with more than one segment gives null" check sits after the
  match loop, so it never runs ("Analyst, Sustainability" prints from "Sustainability Analyst"). The words
  printed are supported, so the harm is low.
- Before this epic, outside its scope: "Launched", "Coordinated" and "Delivered" for "Supported" pass as
  opening verbs. Consider adding them to the R1 families in a later change.
- A residual on the judge (R3): gap words in another form ("accounted for carbon"), and lower-case words
  the posting never names.

## Risk areas

- The R1 doer test is a word-neighbour heuristic. Every new closed list (preceders, separators, frame
  words, everyday words) is a place where a phrase can slip between rules. Today, four of the eight
  blockers are of this kind.
- The validation map mixes the fact and its heading. Any check that should read only the fact must take
  the `wording` map.
- The direction allowance is judged sentence by sentence, but the harm is the paragraph's meaning.
- The same provider writes and judges (R3), and the live judge is untested here.

## Coverage gaps

Real-model prompt adherence and judge answers; live documents for postings with a direction quote; and
visual review of the headline line. No UI changed.

## Regression safety net

`qa-epic-0012-truth-guard.spec.ts` and `qa-epic-0012-gate2.spec.ts`, `document-claims.spec.ts`,
`realistic-lines.spec.ts`, `letter-keyword-cap.spec.ts`, `headline.spec.ts`, `keyword-density.spec.ts`,
`company-direction.spec.ts`, `documents.int-spec.ts`, both QA integration specs, `qa-epic-0010-*`, the
migration boot-marker and number specs, snapshot-guard, and the discovery golden regression specs.

## Definition of done

Not met: eight product blockers are open. Every automated tier is green on the merged run branch.
Live-model behaviour is unverified. QA verification is not merge or deploy approval.

## TL;DR

Candidate c902b3b6 is tested on `epic-0012/qa-gate2`, with origin/main and PR #84 merged in so the
stale-wording failures are gone. Every tier is green: static, API unit 6000, API integration 4884 (174
files, 0 failed), web unit 3275, web build, and e2e document specs 50/50. The gate-1 blockers QA-B1 to
B6 and QA-R1 are closed for their original inputs, and the flipped tests kept their assertions.
**NOT VERIFIED**: eight new backend blockers. In short:
- QA2-B1a: the heading or employer counts as a doer ("Led" at "Lead Bank", stored end to end).
- QA2-B1b: noun forms and a distant "by" ("and lead generation", ", led jointly by").
- QA2-B2: names at a line start or after "Tools:" are missed.
- QA2-B4: "That target was met by these … models" in the next sentence, stored end to end.
- QA2-B5: more title separators ("then", em dash or "&" with no spaces, brackets, ".").
- QA2-B6: a duplicate when the repaired line comes first.
- QA2-B7: "public", "target" and friends are free in every resume line (profile facts are not affected).
- QA2-B8: the letter cap is a no-op for one-sentence paragraphs.

Fake model only; live behaviour is unverified. Next: route the blockers to the backend engineer, with
the architect on B1b, B4 and B5, for repair wave 2 (of 3). Then a fresh QA gate, Security and an
independent review.
