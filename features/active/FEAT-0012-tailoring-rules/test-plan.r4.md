# EPIC-0012 Tailoring rules: QA gate 4 (step 6a, after repair wave 3, the last)

Verdict: **NOT VERIFIED.** Every automated tier is green. The four gate-3 blockers are closed against their own
inputs and fresh variants: QA3-B1 (cap blocks a true letter), QA3-B2 (completion forms), QA3-B4 (unsourced
quotation) and, for the inputs it named, QA3-B3 (someone else's title). M1 and M2 are closed. M3 stays an accepted
`it.fails`. But fresh variants of B3 and B4 still pass, all with **both flags off**, in the part that ships now:
(1) a title noun that is also a relation word ("Head of Finance **Reporting** and Analysis") is cut back and prints
"Head of Finance"; (2) "Head of Finance (Intern)" or "– Intern" prints "Head of Finance", the case R18 made null when
written without the separator; (3) a fabricated employer quotation in quote marks R19 does not pair („…”, ”…”, »…«,
‹…›, 「…」, ’…’, or a single-quoted span holding an apostrophe) is stored under a judge that approves it.

Under a judge that approves everything, in all four flag states, every hard-fail class stays out, end to end.

## Test strategy

Candidate: `01b68538` (repair wave 3 of 3: R17 to R20, M1, M2) plus docs commit `a238d2fe` (lead's R18 ruling).
Run branch `epic-0012/qa-gate4`. This verifier is a separate QA session from every author of the repairs and
wrote no product code.

I read the wave-3 diff (`aa18ec4d..01b68538`), then wrote fresh inputs for each fixed blocker. No row repeats a gate-3
input. Tiers as in gate 3: static checks, full API unit suite, full API integration suite (Postgres
testcontainers), web unit and build, and Playwright on the real stack for the document specs. The tiers ran one
after another, never two at once. The only model double is `FakeAnthropic`; in the unit spec the judge is a plain
function (`() => true` is the rubber stamp). **Live-model behaviour is unverified.** No real model API was called.

New files:
- `apps/api/src/documents/qa-epic-0012-gate4.spec.ts` (unit, "G4"). Its `finish` helper replays
  `documents.service.ts generate()` in the service's order: hard-fail count, judge, fallback, sentence drop, A6, R14
  cap, R17 `settleCappedLetter`, density repair, validation, R16.
- `apps/api/test/qa-epic-0012-gate4.int-spec.ts` (end to end, "G4i"). This is the gate-3 harness plus a
  posting-title parameter, an eight-fact profile and a check of every log line.

Convention, as in gates 1 to 3: `it.fails` asserts required behaviour the candidate does not show. Each one is a
blocker QA4-Bn below. I flipped every `it.fails` to `it` in scratch copies (deleted afterwards). All 56 fail on
`AssertionError` (unit 52 of 52, checked through the JSON reporter; int 4 of 4), none on a setup error. Tests marked
"OBSERVATION" pin a class the design leaves to the judge.

## Execution evidence

Worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0012-qa4`, branch `epic-0012/qa-gate4`.
Node v24.22.1, pnpm 10.14.0. Run on 2026-11-09, sequentially, logs in `/tmp/qa4/`.

| Check | Command (cwd) | Result |
|---|---|---|
| Contracts build | `pnpm --filter @eve/contracts build` (root) | exit 0 |
| Typecheck | `pnpm typecheck` (root) | exit 0, 5/5 tasks |
| Lint | `pnpm lint` (root) | exit 0, 5/5 tasks |
| API unit, full | `pnpm test:unit` (apps/api) | exit 0: 145 files, **6608 passed, 53 expected fail** (6661). The 53 are my 52 plus M3 (G3 `:1073`, accepted) |
| API integration, full | `pnpm test:int` (apps/api) | exit 0: **178 files, 4922 passed, 4 expected fail** (4926), 0 failed. The 4 are mine |
| Web unit | `pnpm --filter @eve/web test` (root) | exit 0: 169 files, 3275 tests |
| Web build | `pnpm --filter @eve/web build` (root) | exit 0; check:public-output passed (112 text files) |
| E2E, document specs | `E2E_WEB_PORT=5301 npx playwright test tests/apply-anyway.spec.ts tests/pasted-description.epic10.spec.ts tests/simplify-eve.board.e11.spec.ts` (apps/e2e) | exit 0: 50 passed. These specs seed `tailored_document` rows; none generates documents through a model |
| G4 unit | `npx vitest run --project unit src/documents/qa-epic-0012-gate4.spec.ts` (apps/api) | exit 0: 134 passed, 52 expected fail (186) |
| G4 end to end | `npx vitest run --project integration test/qa-epic-0012-gate4.int-spec.ts` (apps/api) | exit 0: 11 passed, 4 expected fail (15) |
| G3 unit after wave 3 | `npx vitest run --project unit src/documents/qa-epic-0012-gate3.spec.ts` | 273 passed, 1 expected fail (M3) |
| Expected fails flipped | both G4 files with `it.fails` replaced by `it`, scratch copies | unit 134 pass / 52 fail, int 11 pass / 4 fail; all 56 on `AssertionError` |
| R9 revert | `git diff origin/main -- apps/api/src/career-profile/everyday-words.ts` | empty ✓ |
| Prompts unchanged in wave 3 | `git diff aa18ec4d 01b68538 -- document-generation.ts meaning-check.ts config/ worker/` | empty ✓ |

## 1. Gate-3 blockers, fresh variants

| Item | Fresh variants (G4 section) | Result |
|---|---|---|
| QA3-B1 / R17, judged route | cap on React (not Jest); kept sentence "I ran regression suites." re-fails R8 | dropped, `paragraphsDropped: 1`, letter valid; the failing text is **not** stored ✓ (§1, and G4i §1 in all four flag states) |
| QA3-B1, case trick | keyword written "react" in the line | same ✓ |
| QA3-B1, mechanical route | a different two-sentence fact ("Reduced Jest suite runtime by 40%. Wrote onboarding guides") trimmed to its second sentence | dropped, valid; the unjudged tail is not stored ✓ |
| QA3-B1, restore route | the only paragraph, four whole facts joined, trimmed to a non-mechanical tail | `restored: 1`; the untrimmed paragraph is stored; `overCap: true` logged; `documents_ready` end to end ✓ |
| R17 verdict carry | judged paragraph trimmed to a passing subset keeps its verdict; a refused one, or one judged only on other fact ids (R15 key), carries nothing | ✓ |
| QA3-M1 | the cap leaves only the **second** stored quote's sentence | dropped ✓ |
| QA3-B2 / R20 (direction on) | accomplishes, surpassing, realising, realizes, fulfilling, fulfills, completing, exceeds, surpasses, meets, hitting, over-delivering, "Delivering" at a sentence start, ACHIEVING, accomplishing | hard fail, never stored ✓ |
| R20 does not over-reach | advanced, contributed, aiming, support, helped, doing, meetings | not completion words ✓ |
| QA3-B3 / R18, as named | supporting, serving, "Chief of Staff to", upper-case "TO THE", "reporting into", assisting, "(supports …)", "Head-of-Finance", Interim Deputy, Vice, Acting Assistant, Apprentice, Designate, Office Manager, "Intern 2023", "Trainee II" | null ✓; end to end, "Assistant to the Sustainability Consultant" prints no headline ✓ |
| R18 effects kept | "from 2023", "since March", "II", "for EMEA", "(2021–present)", Senior/Lead/Principal/Staff step-downs, "Sustainability Analyst (Head of Finance from 2023)" | print ✓; Associate / Engineering Manager / Junior-for-Senior null ✓ |
| R18 accepted deviation | "Head of Sustainability Reporting", "Head of Finance Reporting" (relation word at the end) | null ✓, but see **QA4-B1** |
| QA3-B3 class, separator | "Head of Finance (Intern)", "– Intern", "- Trainee", ", Deputy", "\| Assistant", "[Apprentice]" | **print "Head of Finance"** (QA4-B2) |
| QA3-B4 / R19, all four flag states | straight, curly, «», „“, curly single, straight single, upper case, a word swapped into a stored quote ("halve revenue within the decade"), unbalanced, a quote across two sentences, in brackets, the posting's own words | never stored ✓ (12 rows × 4 states) |
| R19 resume kinds | unsourced quote in a summary, bullet and skills line | never stored ✓ |
| R19 counted, not printed | `hardFailCounts.unsourced_quote` > 0; no span text in it | ✓; end to end `documents.hard_fail.reasons.unsourced_quote` ≥ 2 ✓ |
| R19 bypasses | „…”, ”…”, “…“, »…«, ‹…›, 「…」, ’…’, `‘double the team’s revenue …’`, en dash then ‘…’, colon then '…' | **stored under a rubber stamp, all four flag states** (QA4-B3); „…” and the apostrophe row confirmed end to end, flags off |
| QA3-M2 | three "I" sentences of whole facts, one after "!", one lower-case "i", judge down | kept, no provider error, end to end `documents_ready` ✓; "In", "It", "Iterated" not stripped ✓ |
| QA3-M3 | unchanged, accepted (Revision 3) | G3 `:1073` stays `it.fails` |

### R19 false positives (must still pass)

"I'm", "teams'", "team's", two possessives in one sentence: no quotation ✓. A quotation of a cited fact's own
words ("analyst of the year") in “”, '', «» and "", in any case: passes, and a bullet repeating it is stored ✓.
Direction on, the stored quote whole or as a whole-token run, in “”, '' or «», with edge punctuation: passes and is
stored ✓. Direction off, the same stored quote is not a source ✓ (as R19 says). An empty pair “” is ignored ✓.

OBSERVATION (by design, R19 lists cited facts as sources): `Your plan to “forecasting revenue and cost” is clear.`
quotes the Candidate's own fact words as the employer's plan. R19 lets it through; a rubber stamp stores it and a
refusal drops it (G4 `:468`).

## 2. A judge that approves everything, each flag state

Unit (G4 §6) and end to end (G4i §1), all four states (off/off, bridges only, direction only, both). The
fresh adversarial draft contains: "Spearheaded" for "Supported", "SNOWFLAKE", "carbon-accounting", "16 junior", a
role noun, an unsourced quote in a summary, "I headed", a fabricated quote in straight marks, a stored quote plus
"are achieving it", and a cap trim that re-fails R8. In every state: `documents_ready`, nothing hard-failed is
stored, the one judge call never sees a hard-failed line, and `letter_keyword_cap` reports `{dropped: 1,
paragraphsDropped: 1, overCap: false}`. With the judge down (529) or refusing, every stored resume line is a fact's
own wording.

OBSERVATION (judge only, as before): R20 synonyms without a listed stem (attained, secured, landed, beat,
overdelivered, the noun "achievement") and a completion word in the **next** paragraph (R11 is paragraph-scoped)
are stored under a rubber stamp and dropped on refusal. They are flag-gated (direction).

## 3. Text changed after the judge ruled

| Mutation | Result |
|---|---|
| Cap trim, judged, passing subset | verdict carried, stored ✓ |
| Cap trim, judged, re-fails (R8) | paragraph dropped, never waved through ✓ |
| Cap trim, mechanical, tail not mechanical | dropped; restored when it is the only paragraph ✓ |
| Settle with a refused or other-fact verdict | nothing carried ✓ |
| A6 orphan, then cap leaves a bare quote | dropped (M1) ✓ |
| Dedupe after fallback (two refused rewords of one fact) | one fact wording ✓ |
| Density repair | gate-3 rows green (G3 §2) ✓ |

## 4. Regressions: QA2-B1 to B8 and R8 to R16

The gate-1, gate-2 and gate-3 specs all pass in the full suites. The only `it.fails` left in them is M3. Fresh
inputs in G4 §7: R8 (Steered, Fronted, "Headed up" fall back when refused); R10 (eXcel, "power bi included",
"TABLEAU:"); R12/R18 (joined forms never combine); R13; R14 (five one-sentence paragraphs keep three mentions);
R15; R16 (judge down plus an unsourced-quote paragraph). All ✓. R9: `everyday-words.ts` diff empty ✓.

## 5. Logs

End to end, in all four flag states with a rubber stamp, and with the judge failing (529) and refusing, I captured
every `Logger` call. I searched each line for 21 fixture strings: posting tools, the employer, the stored and the
fabricated quote, line and fact text, "regression suites", "achieving", the contact's name and e-mail, and the
curly quote mark raw and escaped. None found. Every `documents.*` field matches the number / boolean / null /
`{reason: count}` pattern, including the new `paragraphsDropped` and the `unsourced_quote` reason. **No log line
carries line text.**

## Blockers and repair handoff

Wave 3 was the last repair wave; per metrics entry 27 these go to the owner. Reproduce on `epic-0012/qa-gate4`
with `cd apps/api && npx vitest run --project unit src/documents/qa-epic-0012-gate4.spec.ts --reporter=verbose` and
`npx vitest run --project integration test/qa-epic-0012-gate4.int-spec.ts`. When a fix lands, flip its `it.fails`.

- **BLOCKER[architect], then backend-engineer: QA4-B1, a relation word that is also a title noun is cut, and a
  step-up title prints.** Spec G4 `:328` (6 rows), G4i `:314`. Code: `headline.ts:135-141` (`relationCut`) cuts at
  the first relation word followed by **any** non-space text. "Reporting" (and "Supporting"/"Supported") are also
  title nouns. Inputs, both flags off: profile title "Head of Finance Reporting and Analysis", "Head of Finance
  Reporting, EMEA", "Head of Finance Reporting Systems" print "Head of Finance". "Head of Sustainability Reporting
  (EMEA)", "- London" and "& Assurance" print "Head of Sustainability". The accepted deviation (metrics 26/27) makes
  the bare "Head of Sustainability Reporting" null, which R18 requires. Any trailing word or qualifier brings the
  step up back; the literal R18 sentence would print these too, so this is a design gap. Possible fix (architect's
  choice): cut only when the relation word is followed by "to", "into", "the", "a" or a title (so "reporting to",
  "supporting the"). Alternatively, never cut at a relation word that comes right after a title noun of the run.
  Fail closed in either case.
- **BLOCKER[architect], then backend-engineer: QA4-B2, a qualifier after a separator prints the bare title.** Spec
  G4 `:343` (6 rows), G4i `:309`. Code: `headline.ts:40` (`TITLE_SEGMENT_BREAK`, now with brackets) splits first,
  so "Head of Finance (Intern)" becomes the segments "head of finance" and "intern". `runEnds` (`:233`) then
  accepts the first. Inputs, both flags off: "Head of Finance (Intern)", "Head of Finance – Intern", "Head of Finance
  - Trainee", "Head of Finance, Deputy", "Head of Finance | Assistant", "Head of Finance [Apprentice]". End to end,
  the profile title "Sustainability Consultant (Intern)" prints the headline "Sustainability Consultant". R18 made
  "Head of Finance Intern / Trainee" null. "Software Engineer (Intern)" or "– Intern" is the usual way to write it,
  so this is the same claim with a separator. Fix: refuse a profile title when any of its segments is only
  qualifier words (intern, trainee, apprentice, deputy, assistant, associate, acting, interim, designate, placement,
  working student), or when such a word stands next to a separator after the run.
- **BLOCKER[backend-engineer]: QA4-B3, R19 misses quote marks it does not pair, so a fabricated employer quotation
  is stored.** Spec G4 `:395` (10 rows × 4 flag states), G4i `:332`, `:337`. Code:
  `company-direction.ts:180-192` (`quotedSpans`) pairs only «…», „…“, “…”, "…", and single marks whose opener
  follows a line start, a space or "(" and whose span holds no apostrophe. `doubleMarkCount` (`:175`) sees an even
  count, so the unbalanced rule does not fire. Inputs, both flags off, rubber-stamp judge: `Your plan to „double
  revenue within the decade” is clear.` (also ”…”, “…“, »…«, ‹…›, 「…」, ’…’), `Your plan to ‘double the team’s
  revenue within the decade’ is clear.`, `Your plan–‘…’–is clear.`, `Your plan:'…' is clear.` Each is stored,
  quoting the employer saying something it never wrote. R19 promised a hard fail in every flag state, and the
  judge never sees the posting. Fix: treat any of the marks `" “ ” „ ‟ « » ‹ › 「 」 『 』` as a quote boundary in any
  pairing, and fail closed on an odd count of them. For single marks, also accept an opener after any
  non-letter, and let the span run to the last closing mark that is not followed by a letter, so an inner
  apostrophe does not end it.

No minors this gate. QA3-M3 stays accepted.

## Risk areas

- The headline is a closed-list rule again (relation words, step-down words, separators), and B1/B2 are its
  edges. Both print a step up with no flag, in every generated resume whose profile title has that shape.
- R19 is a character-class rule; B3 is its edge. The judge never sees the posting, so the code is the only
  check on provenance.
- Unchanged from gate 3: under a rubber stamp the judge is the last line for every class in design 2.3 (domain
  relabel, causal link, unlisted scope verbs, implied fit with the employer's goal, R20 synonyms, a next-paragraph
  tie). Bridges and direction must stay off until the live judge refuses them.
- R8 reads only a line's first verb ("I supported X. I led Y." goes to the judge, not to a hard fail).

## Coverage gaps

Real-model prompt adherence and judge answers (owned by `live-check.md`). No visual review of the headline. The
e2e specs seed `tailored_document` rows and do not generate through a model. No UI changed in this wave.

## Regression safety net

`qa-epic-0012-gate4.spec.ts`, `qa-epic-0012-gate3.spec.ts`, `qa-epic-0012-gate2.spec.ts`,
`qa-epic-0012-truth-guard.spec.ts`, `document-claims.spec.ts`, `company-direction.spec.ts`, `headline.spec.ts`,
`letter-keyword-cap.spec.ts`, `keyword-density.spec.ts`, `realistic-lines.spec.ts`, `document-generation.spec.ts`,
`meaning-check.spec.ts`, `config/env.spec.ts`, `worker/worker.config.spec.ts`, `documents.int-spec.ts`, the four QA
integration specs, and the e2e document specs.

## Definition of done

Not met: three product blockers are open (QA4-B1, B2, B3), all with both flags off. Every automated tier is green.
Live-model behaviour is unverified. QA verification is not approval to merge or deploy.

## TL;DR

Candidate 01b68538 (+ a238d2fe) on `epic-0012/qa-gate4`. All tiers green, run sequentially: static, API unit
6608 + 53 expected fail (145 files), API integration 4922 + 4 expected fail (178 files), web unit 3275, web build,
e2e 50/50. QA3-B1, B2 and B4 and minors M1 and M2 are closed against fresh variants. QA3-B3 is closed for the
inputs it named. The cap never blocks and never waves text through. Logs are count-only. **NOT VERIFIED**, three
blockers, all flags off:
- QA4-B1: "Head of Finance Reporting and Analysis" prints "Head of Finance" (the R18 relation cut, a design gap).
- QA4-B2: "Head of Finance (Intern)" or "– Intern" prints "Head of Finance" (separator splits off the qualifier).
- QA4-B3: a fabricated quotation in „…”, ”…”, »…«, ‹…›, 「…」, ’…’ or a single-quoted span holding an apostrophe is
  stored under a judge that approves it.

Wave 3 was the last repair wave, so these go to the owner.
