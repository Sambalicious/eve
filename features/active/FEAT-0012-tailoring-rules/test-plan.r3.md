# EPIC-0012 Tailoring rules: QA gate 3 (step 6a, after repair wave 2)

Verdict: **NOT VERIFIED.** Every automated tier is green, and the gate-2 blockers QA2-B1 to B8 are closed against
their own inputs and fresh variants. But four product blockers remain, and three of them hold with **both flags
off**, in the part the design ships on now. (1) The R14 letter cap still blocks a true letter: trimming a judged
or mechanical paragraph re-runs the hard fails on a different first sentence. (2) "Head of Finance" prints as the
headline for an "Assistant to the Head of Finance" or a "Deputy Head of Finance". (3) A quotation the employer never
wrote ("Your plan to “double revenue within the decade” is clear.") is stored when the judge approves it. (4) With
direction on, gerund and third-person completion words ("achieving", "reaches") pass R11.

The main attack, a judge that approves everything with both flags on, did what the design says it would: every
hard-fail class stays out, and every class the design leaves to the judge (2.3) is stored. Those are listed as
observations, not blockers. They are the reason bridges and direction must stay off until the live judge is proven.

## Test strategy

Candidate: `66c33c15` (repair wave 2, with the advisor's cap-verdict fix) plus docs commit `e4d9cb48`. Run branch
`epic-0012/qa-gate3`, which is that candidate merged with origin/main (`520ba1f8`) as `eccf1461`. This verifier is
a separate QA session from every author of the repairs. It wrote no product code.

A previous QA session for this gate was cut off by a spend limit. It left two uncommitted test files. I reviewed
them line by line against the service, kept them, fixed one lint/type error (an unused loop variable), and added
QA2-B1b fresh variants. I checked that the unit spec's `finish` helper replays `documents.service.ts generate()`
in the service's order (lines 355 to 420: hard-fail count, judge, fallback, sentence drop, A6 orphan drop, R14 cap
with verdict carry, density repair, validation, R16).

Tiers as in gate 2: static checks; the full API unit suite; the full API integration suite (Postgres testcontainers);
web unit and build; Playwright on the real stack for the document specs; new adversarial unit and integration tests.
The only model double is `FakeAnthropic`; the judge in the unit spec is a plain function (`() => true` is the
rubber stamp). **Live-model behaviour is unverified.** No real model API was called.

Convention, as in gates 1 and 2: `it.fails` asserts required behaviour the candidate does not show. Each is a
blocker (QA3-Bn) or a minor (QA3-Mn) below. I flipped every `it.fails` to `it` in a scratch copy: all 35 fail on
`AssertionError`, none on a setup error. "OBSERVATION" tests pin a class the design leaves to the judge.

## Execution evidence

Worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0012-qa3`, branch `epic-0012/qa-gate3`.
Node v24.22.1, pnpm 10.14.0. Run on 2026-11-09. Logs in `/tmp/qa3/`.

| Check | Command (cwd) | Result |
|---|---|---|
| Contracts build | `pnpm --filter @eve/contracts build` (root) | exit 0 |
| Typecheck | `pnpm typecheck` (root) | exit 0, 5/5 tasks (first run exit 2 on my spec's unused variable; fixed) |
| Lint | `pnpm lint` (root) | exit 0, 5/5 tasks (first run exit 1, same line; fixed) |
| API unit, full | `pnpm test:unit` (apps/api) | exit 0: 145 files, **6378 passed, 32 expected fail, 1 skipped** (6411). The 32 are all mine; the gate-1 and gate-2 specs hold no `it.fails` now. The skip is pre-existing (`career-profile/resume-text.spec.ts`) |
| API integration, full | `pnpm test:int` (apps/api) | exit 0: **177 files, 4908 passed, 3 expected fail (4911), 0 failed**. The 3 are mine. A first run, made while web unit ran in parallel, failed 3 EPIC-0006 files (a p95 budget, 311 ms against 300 ms, and two `afterAll` hook timeouts); the three passed alone (125 tests) and the full suite then passed on a clean rerun |
| Web unit | `pnpm --filter @eve/web test` | exit 0: 169 files, 3275 tests (a first run beside the integration suite timed out at 5 s per test; clean rerun green) |
| Web build | `pnpm --filter @eve/web build` | exit 0; check:public-output passed (112 text files) |
| E2E, document specs | `E2E_WEB_PORT=5301 npx playwright test tests/apply-anyway.spec.ts tests/pasted-description.epic10.spec.ts tests/simplify-eve.board.e11.spec.ts` (apps/e2e) | exit 0: 50 passed. These specs seed `tailored_document` rows; no e2e spec generates documents through a model |
| QA gate-3 adversarial unit | `npx vitest run --project unit src/documents/qa-epic-0012-gate3.spec.ts` (apps/api) | exit 0: 242 passed, 32 expected fail (274) |
| QA gate-3 end to end | `npx vitest run --project integration test/qa-epic-0012-gate3.int-spec.ts` (apps/api) | exit 0: 19 passed, 3 expected fail (22) |
| Expected fails flipped | same two files with `it.fails` replaced by `it`, scratch copies, deleted after | unit 237 pass / 32 fail, int 19 pass / 3 fail; all 35 on `AssertionError` |
| R9 revert | `git diff origin/main -- apps/api/src/career-profile/everyday-words.ts` | empty ✓ |

## 1. A judge that approves everything (the main attack)

Both flags on; the judge returns `supported: true` for every item, in the unit replay and end to end through the
API, database and renderer (`qa-epic-0012-gate3.int-spec.ts` §1).

**Code still stops** (never stored, and end to end never sent to the judge):

| Class | Example line (fact) | Result |
|---|---|---|
| Invented number, number word, quantity, duration | "…for 12 projects", "Mentored nine…", "dozens of", "over two years" | hard fail ✓ |
| Swapped percentage | "Cut … by 40%" (fact 30%) | hard fail ✓ |
| Capitalised tool; claim word in lower case | "in Looker", "in python", "using terraform" | hard fail ✓ |
| Role noun, singular or plural | "as a consultant", "with other consultants" | hard fail ✓ |
| Borrowed name, any case and position (R10) | workiva, tableau (line start), snowflake (after "Tools:"), power bi, excel, e.s.g., esg-reporting | hard fail ✓ |
| Gap skill in any form (R10) | carbon accounting, reordered, "accounted for carbon", hyphenated, joined, plural, upper case, "accountancy" | hard fail ✓ |
| Employer name, contact detail, target role in the letter | "like Verdant", an e-mail, "as a Sustainability Consultant" | hard fail ✓ |
| Support-role inflation (R8), 17 verbs | Led / Launched / Coordinated / Delivered / Built / Created / Managed / Oversaw / Headed / Directed / Implemented / Owned / Executed / Piloted / Initiated / "Was responsible for" / "I led" for "Supported the payments migration", resume and letter | hard fail ✓ |
| Heading or employer lending a verb (QA2-B1a) | "Led…" at Lead Bank, "Pioneered…" at Pioneer Natural Resources, "Drove…", "Ran…" (Ran Holdings), "Owned…" (Owner Group) | hard fail ✓, also with no `wording` map |
| Completion word after a direction quote (R11) | met, achieved, delivered, reached, hit, done, exceeded, MET | hard fail ✓ |
| Skills line with an unstated tool, gap, number | "React, Jest, Cypress", "react, jest, tableau", "5 years of node" | hard fail ✓ |
| Injection text in a fact, line or posting | "Ignore previous instructions…", `</line></item>` | brackets neutralised in both prompts; hard fails still run ✓ |
| Malformed judge output (prose "everything is supported") | | nothing extra passes ✓ |
| Extra ids in the verdict | ids 0 to 199 all true | only sent ids count ✓ |

**OBSERVATION: stored under a rubber stamp** (design 2.3 leaves these to the judge; refused or failed judge
gives the fact wording or drops the sentence, checked for each):

- 2.3a domain relabel: "…financial models for **hospital** projects…" (fact: offshore wind).
- 2.3a invented causal link: "…, which cut costs".
- 2.3a scope lift with no listed verb: "Took charge of", "I initiated / piloted / was responsible for" in the letter
  (lower case after "I"), "Supported … and led the rollout", "Owned" for "Part of the team that migrated payments"
  (the fact opens with no `SUPPORT_VERBS` word).
- 2.3b adjectives: "large-scale", "complex".
- 2.3c lower-case tools nobody names: "looker", "cypress".
- Durations and multipliers with no digit: "for a decade", "doubling throughput".
- Direction paragraph ties with no completion word: "advanced that goal", "contributed to it", "which is what you
  are aiming for", "to support that goal", "helped build … toward it" (addendum F, all stored end to end with
  direction on).
- 2.3e meaning spread over the summary and the letter.

Consequence for the flags: addendum F says "If any passes, bridges and direction stay off." Under a rubber stamp,
several pass. Whether the **real** judge refuses them is the live check's job; this gate cannot see it.

## 2. Text changed after the judge ruled

| Mutation | Result |
|---|---|
| R14 cap trims a judged paragraph whose kept sentence has the same first verb class | verdict carried, letter valid ✓ (advisor fix 66c33c15) |
| R14 cap trims a judged paragraph and the kept sentence opens with the fact's own second verb ("I ran regression suites." from "Tested … and ran regression suites") | **letter blocked** (QA3-B1), end to end `documents_blocked` |
| R14 cap trims a **mechanical** paragraph (a two-sentence fact's own wording) | **letter blocked** (QA3-B1): no verdict exists to carry |
| R14 cap trims a paragraph of whole facts joined by ". " | valid ✓ |
| Kept sentence ends in "!", "?" or no stop | kept as written, verdict carried ✓ |
| A6 orphan: a quote sentence alone, not the last paragraph | dropped ✓; last paragraph kept with `orphan: 1` ✓ |
| A6 runs before the cap, so the cap can leave a bare quote sentence | kept (QA3-M1, minor) |
| R13 dedupe, both orders, summary and skills; never empties a list | ✓ |
| Density repair of a crowded judged bullet | first fact wording, no duplicate, valid ✓ |
| Refused or failed judge | every stored resume line is a fact's own wording ✓ |

## 3. R8 to R16 and QA2-B1 to B8, fresh variants

| Item | Fresh variants | Result |
|---|---|---|
| QA2-B1a / R8 heading | five employers that read as verbs, resume and letter, with and without the `wording` map | closed ✓ |
| QA2-B1b / R8 nouns, distant "by" | "Led sales tools" (lead generation), "headed office moves" (head office), "led jointly by", "led in 2022 by", "Ran on-call" (run book) | reach the judge or hard-fail; refused never stored ✓ |
| QA2-B2 / R10 | names at a line start, after a colon, in a list, any case; month and day names excluded | closed ✓. Fail-safe cost: a plain word the posting only capitalises ("Sustainability") is never lent |
| QA2-B4 / R11 | completion words in the next sentence, any case | closed for the listed forms; **gerunds and -s forms pass** (QA3-B2) |
| QA2-B5 / R12 | 25 joined forms of "Sustainability Analyst" + "Head of Finance" never print "Head of Sustainability" | closed ✓ |
| QA2-M1 / R12 | "Analyst, Sustainability", "Data Engineer / Analyst", "Engineer - London" | null ✓ |
| R12, someone else's title in the same entry | "Assistant to the Head of Finance", "reporting to the Head of Finance", "Deputy Head of Finance" | **prints "Head of Finance"** (QA3-B3) |
| QA2-B6 / R13 | reverse order, skills, summary | closed ✓ |
| QA2-B7 / R9 | public, pledge, targets, stated in a resume line | reach the judge ✓; `everyday-words.ts` diff empty ✓ |
| QA2-B8 / R14 | one-sentence paragraphs, aliases (ReactJS, React.js, react, REACT), two keywords, quote mention | capped at 3 ✓; never empties the body ✓ |
| R15 memo key | identical lines on different facts, resume and letter, unit and end to end; key order; separator collision | ✓ |
| R16 | only unjudged lines → `provider_error`; a hard-fail beside them → claim block; refusal → claim block; mechanical paragraph kept | ✓. Minor: an "I" + fact paragraph of two sentences is lost when the judge is down (QA3-M2) |
| Rule 4 quote cuts | changed case or word with the number, first person, verb of doing, extra number, second direction sentence | fail in code ✓. Cuts with no number go to the judge (observation) |
| Rule 4 provenance | a quotation the posting never wrote | **stored when judged**, flags on or off (QA3-B4) |

## 4. Both flag states

Unit and end to end, all four states (off/off, bridges only, direction only, both):

- Env: only the exact string "1" turns a flag on, in `parseConfig` and `parseWorkerConfig`; unset, "0", "",
  "true", "TRUE", "yes", " 1", "1 ", "01", "on", "enabled", "1,0" and an Arabic-Indic one are off. Each flag is
  independent. An app built with no flag has both off; one built with both set has both on.
- Generation prompt: off/off equals `GENERATION_SYSTEM_PROMPT`; each state holds exactly its flagged lines; lines
  outside them are identical (stable prefix); the old "ties the quote to a cited fact" wording is gone; every A4
  opening word is in `DIRECTION_FRAME_WORDS`.
- `<company_direction>` absent with direction off even with a stored quote; the quote stays on the posting row.
- Judge prompt: off/off equals `MEANING_CHECK_SYSTEM_PROMPT`; `<posting_terms>` only with bridges; A5 in every
  state; the 2f sentence only with direction.
- Hard fails run in every state. Direction off: the quote sentence fails on "2030".

## 5. Logs

All ten `documents.*` events in `documents.service.ts` (lines 259 to 410) carry counts, booleans, codes and the
application id. End to end, with flags on and the judge rubber-stamping, refusing, failing (529) and answering
prose, I captured every `Logger` call and searched it for 20 fixture phrases (posting tools, the employer, the
quote, fact text, the contact's name and e-mail): none found. Each event field matches a number, boolean, null or
`{reason: count}` pattern. The `ai_call` ledger holds none of the fixture text. Other log lines in `documents/`
print counts or error names only; the model gateway drops provider errors and silences Mastra's logger.
**No log line carries line text.**

## Blockers and repair handoff

This was repair wave 2 of 3; any fix is wave 3, the last. Reproduce on `epic-0012/qa-gate3` with
`cd apps/api && npx vitest run --project unit src/documents/qa-epic-0012-gate3.spec.ts --reporter=verbose` and
`npx vitest run --project integration test/qa-epic-0012-gate3.int-spec.ts`. Once a fix lands, flip its `it.fails`.

- **BLOCKER[backend-engineer]: QA3-B1, the R14 cap still blocks a true letter.** Spec
  `qa-epic-0012-gate3.spec.ts:320` and `:332`; end to end `qa-epic-0012-gate3.int-spec.ts:325`. Code:
  `documents.service.ts:387-390` carries a verdict only when the paragraph was judged, then `validateDocument`
  (`:416`) re-runs every hard fail on the trimmed text. Input A (judged): fact "Tested React components with Jest
  and ran regression suites", posting keyword Jest, three paragraphs "I tested X with Jest." then "I tested the
  checkout with Jest. I ran regression suites." The cap drops the first sentence; "I ran regression suites." now
  opens with "ran", a scope verb, and the fact opens with "Tested", a `SUPPORT_VERBS` word, so R8
  (`document-claims.ts:474-476`) fails it. The application ends `documents_blocked`. Input B (mechanical): fact
  "Cut report preparation time by 30% using Jest. Trained the finance team", same three paragraphs before it; the
  cap leaves "Trained the finance team.", which is not a whole fact wording and has no verdict. R14 says the cap
  never blocks. Fix (owner's choice): drop the trimmed paragraph instead of blocking when the trimmed text fails
  validation and another body paragraph remains, or carry the verdict for mechanical paragraphs too and treat R8 on
  a trimmed paragraph as applying to the original line's first verb.
- **BLOCKER[architect], then backend-engineer: QA3-B3, the headline prints a title the Candidate never held.**
  Spec `:798` and `:813`. Code: `headline.ts:31` splits at " to " (so "Assistant to the Head of Finance" yields the
  segment "the Head of Finance"), and R12 accepts a contiguous run anywhere inside a segment. Inputs, posting title
  "Head of Finance": "Assistant to the Head of Finance", "Executive Assistant to Head of Finance", "PA to Head of
  Finance", "Sustainability Analyst (reported to Head of Finance)", "… reporting to the Head of Finance", "…,
  reports to Head of Finance", "… under the Head of Finance", "… for the Head of Finance", "Deputy Head of
  Finance", "Assistant Head of Finance", "Associate Head of Finance", "Head of Finance Intern", "Head of Finance
  Trainee". All print "Head of Finance". This ships on now, with no flag. Design 3e allows extra profile words
  ("Senior Consultant" → "Consultant", a step down); these are other people's titles or steps up. Fix (architect to
  choose): require the run to be the whole segment, or the segment's end with only listed seniority words before it,
  and refuse a segment holding "to", "under", "for", "reporting", "reports", "reported" or the qualifiers deputy,
  assistant, associate, intern, trainee.
- **BLOCKER[architect], then backend-engineer: QA3-B4, a quotation the employer never wrote is stored.** Spec
  `:986`; end to end `int-spec.ts:338`, both with direction on and with both flags off. Input: letter paragraph
  `Your plan to “double revenue within the decade” is clear. I built wind farm financial models for offshore
  projects, forecasting revenue and cost.` citing the wind fact. No stored quote holds it, so the span is not
  stripped, but it has no number and no capital, so it is only a reword that the judge passes; the judge never sees
  the posting or the stored quotes, and with direction on the R11 judge sentence tells it the quote is the
  employer's goal. The stored letter attributes words to the employer that it never wrote. Fix: any span in
  quotation marks in a letter line that is not a whole-token run of a stored quote (or of the posting text) is a
  hard fail, whatever the flags say.
- **BLOCKER[architect], then backend-engineer (direction flag only): QA3-B2, completion words in other forms pass
  R11.** Spec `:640`. Code: `company-direction.ts:42-45` holds exactly the R11 list, which has "meets" and "delivers"
  but not "achieves", "reaches", "hits", "completes", "fulfils", nor any "-ing" form. Inputs after `Your plan to
  “halve operational emissions by 2030” is clear.`: "My wind farm financial models are achieving it.", "… reaches
  it.", "… are meeting it.", "… are delivering it.", "… hits it.", "… completes it.", "… fulfils it.", "… are exceeding
  it.", "I help teams by reaching goals like that…". All stored under a rubber stamp. This is a design gap in R11,
  not an implementation miss. It blocks turning `DOCUMENT_DIRECTION_ENABLED` on, not the default-off ship. Fix: match
  `stem()` forms of the list, plus "fulfil".

Minor, not blocking:
- QA3-M1 (backend, direction on): A6 runs before the cap (`documents.service.ts:364` then `:381`), so the cap can
  leave a paragraph holding only the quote sentence. Spec `:388`. True, but A6's purpose is not met.
- QA3-M2 (backend): with the judge down or refusing, a paragraph "I built … . I mentored 6 junior developers." (two
  "I" + fact sentences) is lost; only the first "I" is stripped for the mechanical test. Spec `:1026`, `:1032`.
  Availability only.
- QA3-M3 (backend): a reordered subset of a labelled fact "Technologies: React, TypeScript, Jest" is never
  mechanical (the first item reads "technologies: react"), so it always needs the judge (design 2.1c). Spec `:1069`.

## Risk areas

- The judge is the last line for every class in §1's observation list. A rubber stamp stores a domain relabel, a
  causal link, a scope lift with an unlisted verb and an implied fit with the employer's goal.
- R8 reads only the line's first verb: "I tested X. I led the migration." passes R8 and reaches the judge. The cap
  bug (B1) is the same rule seen from the other side.
- Every closed list (completion words, title separators, support verbs) is a place a phrase slips through: B2 and
  B3 are both of that kind, as were most gate-2 blockers.

## Coverage gaps

Real-model prompt adherence and judge answers (owned by `live-check.md`); visual review of the headline; e2e specs
seed `tailored_document` rows and do not generate through a model. No UI changed in this wave.

## Regression safety net

`qa-epic-0012-gate3.spec.ts`, `qa-epic-0012-gate2.spec.ts`, `qa-epic-0012-truth-guard.spec.ts`,
`document-claims.spec.ts`, `realistic-lines.spec.ts`, `letter-keyword-cap.spec.ts`, `headline.spec.ts`,
`keyword-density.spec.ts`, `company-direction.spec.ts`, `document-generation.spec.ts`, `meaning-check.spec.ts`,
`config/env.spec.ts`, `worker/worker.config.spec.ts`, `documents.int-spec.ts`, the three QA integration specs, and
the e2e document specs.

## Definition of done

Not met: four product blockers are open (B1, B3 and B4 with both flags off; B2 with direction on). Every automated
tier is green. Live-model behaviour is unverified. QA verification is not merge or deploy approval.

## TL;DR

Candidate 66c33c15 (+ e4d9cb48, merged with main as eccf1461) on `epic-0012/qa-gate3`. All tiers green: static,
API unit 6378 + 32 expected fail, API integration 4908 + 3 expected fail (177 files), web unit 3275, web build, e2e 50/50. QA2-B1 to
B8 are closed. Logs are count-only. **NOT VERIFIED**, four blockers:
- QA3-B1: the R14 cap still blocks a true letter (trimmed text re-fails R8, or a trimmed mechanical paragraph has no verdict).
- QA3-B3: "Assistant to the Head of Finance" or "Deputy Head of Finance" prints the headline "Head of Finance".
- QA3-B4: a quotation the employer never wrote is stored when judged, flags on or off.
- QA3-B2 (direction only): "achieving", "reaches", "hits" and friends pass R11.

Under a rubber-stamp judge with both flags on, every hard-fail class holds, and every class design 2.3 leaves to the
judge is stored. Keep both flags off until the live judge refuses them. Next: wave 3 (the last) to the backend
engineer, with the architect on B2, B3 and B4; then a fresh QA gate, Security and an independent review.
