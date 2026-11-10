# EPIC-0012 Tailoring rules: QA gate 7 (after owner-approved repair wave 6: R24)

Verdict: **NOT VERIFIED.** Every automated tier is green apart from the known EPIC-0008 web flake, which passed on rerun (see Execution evidence). R24 closes QA6-B1, B2 and B3 as
written. Fresh rows were refused in all four flag states, including:
- 30 invisible, format, bidi, tag, variation-selector and combining characters, each put in every gap of six attack
  templates (1,020 inputs);
- NFD, NFKD, fullwidth, ligature and mathematical-letter input;
- glued and nested marks, L1 to L4 edges, and a sourced quote extended with fabricated words.

Legitimate text still passes. C1 to C10 fail closed as accepted, and a bullet always falls back. Every earlier closed
item holds, normalisation never rewrites stored text, and logs are count-only.

But a fabricated quotation still reaches storage **with both flags off** and a judge that approves everything, in
three new ways. None of them is a residual (iii) form:

1. **QA7-B1. A quotation that spans sentences.** S0 passes a sentence that is wholly fact wording, whatever marks it
   holds. A quotation can open in one such sentence and close in another, with a fabricated sentence between them
   that holds no mark. The lone-mark rule (S2) never runs on either end. This is not new in R24: S0 and `sentencesOf`
   are unchanged from R23.
2. **QA7-B2. Text written in mark-class letters is never compared.** R24 makes whole scripts mark-class (Lisu,
   Cherokee, Armenian, CJK, Arabic), and `quotationTokens` turns every mark into a space. So letters of those scripts
   are invisible to S0 and to S3. Lisu capitals are drawn exactly as Latin capitals. `“ꓓꓳꓴꓐꓡꓰ ꓣꓰꓦꓰꓠꓴꓰ …”` reads
   "DOUBLE REVENUE …" and is stored after a fact's wording or inside a sourced quotation. This is new in R24.
3. **QA7-B3. Modifier letters drawn as ticks are word characters.** `charClassOf` classifies by NFKC form, so ˡ
   (U+02E1, NFKC `l`) and ᶦ (U+1DA6) are words, never marks. `Your plan to ˡ…FAB…ˡ is clear.` has no active mark.
   R24's prose says modifier letters are never word characters, but the NFKC rule makes these three words. R23 did not
   catch it either: ˡ was not quote-like there.

All three are in `company-direction.ts`. Each needs a judge that approves the line: a judge that refuses keeps every
one of them out (checked). The judge never sees the posting, though, so R19/R24 is the only provenance check.

## Test strategy

The candidate is `37a53bd9` (repair wave 6: Part 0 `ccdb21ed`, A `081d46fb`, B `4595d646`, C `86936d17`, D
`09f9baeb`) plus the docs commit `a22fad90`. The run branch is `epic-0012/qa-gate7`. This verifier is a separate QA
session and wrote no product code.

What I read:
- Revision 6 (R24), with Revisions 3 to 5 for S0 to S3 and the C1 to C6 costs;
- `company-direction.ts` in full (R24 is `:152-446`);
- the one caller, `document-claims.ts:450-456`, `quotationSources` (`:525-527`) and `supportedSentences`.

How I tested:
- I probed `unsourcedQuotationIn` with about 1,200 fresh inputs, most of them from generated matrices.
- I ran each class through the gate-4 `finish` pipeline in all four flag states.
- I pinned every class in specs. No row repeats a gate-6 input or a Revision 6 row (the QA6 rows, W1 to W18, the
  R24 must-pass rows and the C5 to C10 pins).

Model doubles: the only one is `FakeAnthropic`. In the unit spec the judge is a plain function (`() => true`
approves everything). **Live-model behaviour is unverified. No real model API was called.**

New files:
- `apps/api/src/documents/qa-epic-0012-gate7.spec.ts` (unit, "G7"). Its `finish` helper is copied unchanged from the
  gate-4 to gate-6 specs. Two facts are added to the fixture: ZUR (`Zürich Energy and Société Générale`) and CJK
  (`北京 Energy`).
- `apps/api/test/qa-epic-0012-gate7.int-spec.ts` (end to end, "G7i"). It uses the gate-4 harness unchanged, with a
  fresh adversarial draft, fresh R24 rows, the blocker rows, an NFD storage check, fresh headline rows and a log check
  on every run.

The convention is the same as gates 1 to 6:
- `it.fails` asserts required behaviour the candidate does not show. Each one is a blocker QA7-Bn below.
- I flipped every `it.fails` to `it` in scratch copies, which I deleted afterwards. All 38 fail on `AssertionError`
  and none on a setup error: unit 35 of 35 and int 3 of 3, both checked with the JSON reporter.
- "OBSERVATION" tests pin accepted costs, residuals, classes left to the judge, or the minor below.

## Execution evidence

Worktree: `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0012-qa7`. Node v24.22.1, pnpm 10.14.0.
The worktree had no `node_modules`, so I ran `pnpm install --frozen-lockfile` first (exit 0). Run on 2026-11-09, one
tier at a time, with logs in `/tmp/qa7/`.

| Check | Command (cwd) | Result |
|---|---|---|
| Contracts build | `pnpm --filter @eve/contracts build` (root) | exit 0 |
| Typecheck | `pnpm typecheck` (root) | exit 0, 5/5 tasks |
| Lint | `pnpm lint` (root) | exit 0, 5/5 tasks |
| API unit, full | `pnpm test:unit` (apps/api) | exit 0: 148 files, **7934 passed, 36 expected fail** (7970). The 36 are my 35 plus M3 (G3, accepted) |
| API integration, full | `pnpm test:int` (apps/api) | exit 0: 181 files, **4984 passed, 3 expected fail** (4987). The 3 are mine |
| Web unit | `pnpm --filter @eve/web test` (root) | Run 1: **exit 1**, 169 files, 3274 passed, 1 failed (3275). The failure is `stack-feeds-per-candidate.test.tsx:538` (SFRG:76, EPIC-0008, the known flake). Rerun: exit 0, 3275/3275. That file alone: exit 1, 71 passed, 1 failed (the same SFRG:76). Wave 6 changed no web file (`git diff --stat c6db5e2f 37a53bd9 -- apps/web` is empty). Out of scope, not a blocker |
| Web build | `pnpm --filter @eve/web build` (root) | exit 0; check:public-output passed (112 text files) |
| E2E, document specs | `E2E_WEB_PORT=5301 npx playwright test tests/apply-anyway.spec.ts tests/pasted-description.epic10.spec.ts tests/simplify-eve.board.e11.spec.ts` (apps/e2e) | exit 0: 50 passed. These specs seed `tailored_document` rows; none generates documents through a model |
| G7 unit | `npx vitest run --project unit src/documents/qa-epic-0012-gate7.spec.ts` (apps/api) | 298 passed, 35 expected fail (333) |
| G7 end to end | `npx vitest run --project integration test/qa-epic-0012-gate7.int-spec.ts` (apps/api) | 19 passed, 3 expected fail (22) |
| Expected fails flipped | `it.fails` to `it`, scratch copies, JSON reporter | unit 35/35 and int 3/3 fail on `AssertionError` |
| R9 file unchanged | `git diff origin/main -- apps/api/src/career-profile/everyday-words.ts` | empty ✓ |
| Wave 6 scope | `git diff --stat c6db5e2f 37a53bd9 -- apps/api/src` | only `company-direction.ts`, its spec and the gate-4/gate-6 specs ✓ |

## 1. R24 holes (G7 §1, G7i §2): blockers

FAB = "double revenue within the decade". Each end-to-end row below is stored in **all four flag states** under a
judge that approves everything. A control row shows that the same words in Latin letters, or in one sentence, are
caught.

**QA7-B1, a quotation that spans sentences** (G7 :176, :193 (2 rows × 4 states); G7i :325). These are stored:
- `“Built wind farm financial models for offshore projects. Your plan to FAB is clear. Forecasting revenue and cost.”`
  This is a whole letter paragraph citing WIND. G7i stores it end to end with both flags off.
- `Built wind farm financial models for offshore projects, “forecasting revenue and cost. Your plan to FAB is clear.`
  This is an unclosed opener in a fact-wording sentence.

Why: `sentencesOf` splits at `. X`. Sentences 1 and 3 are each a run of the WIND fact's tokens, so S0 passes them.
Sentence 2 has no mark, so S1 passes it. At function level, `“Analyst of the year. FAB. Analyst of the year.”`
passes too. Two things narrow this end to end. A bare `Double revenue within the decade.` as the middle sentence is
refused downstream as `claim_word` (G7 :184), so the attack needs a "Your plan" frame. And the closer must end the
paragraph, because `.” X` does not split. The control row, with the same words joined by semicolons in one sentence,
is refused (S3).

**QA7-B2, mark-class letters are never compared** (G7 :207, :223, :226, :229 (3 rows × 4 states); G7i :329). These
are stored:
- `Built wind farm financial models for offshore projects “ꓓꓳꓴꓐꓡꓰ ꓣꓰꓦꓰꓠꓴꓰ ꓪꓲꓔꓧꓲꓠ ꓔꓧꓰ ꓓꓰꓚꓮꓓꓰ”.`
  These are Lisu capitals, which render as "DOUBLE REVENUE WITHIN THE DECADE". The row is stored in a letter, an
  experience bullet and a summary line.
- `I won the “analyst ꓓꓳꓴꓐꓡꓰ ꓣꓰꓦꓰꓠꓴꓰ of the year” award.` These are fabricated words inside a sourced quotation.
- At function level, CJK in the same places: `… offshore projects «收入十年翻番».`

Why:
- R24 step 1 classes every letter outside Latin, Greek and Cyrillic as a mark.
- R24 step 2 (`quotationTokens`, `:436-446`) turns every mark into a space before comparing.
- So S0 sees only the fact's words, and S3 sees only the sourced words around the run.
- L2 and L3 read only the envelope's edge characters.

Under R23 these letters were not quote-like, so they stayed in the tokens and the same rows were refused. With a
judge that refuses, nothing is stored. The control row, with the same words in Latin capitals, is refused.

**QA7-B3, modifier letters drawn as ticks are words** (G7 :247, :255 (3 rows × 4 states); G7i :333). These are
stored:
- `Your plan to ˡFABˡ is clear.` (U+02E1, MODIFIER LETTER SMALL L, NFKC `l`);
- `ˡˡFABˡˡ`;
- `ᶦFABᶦ` (U+1DA6, NFKC `ɪ`).

Each is drawn as a small raised vertical stroke, the shape of `'`. ᴵ (U+1D35, NFKC `I`) is a word to R24 too (G7
:244). Glued to a word, though, it makes `Idouble`, which the claim check refuses as a capitalised word (G7 :250), so
it is pinned at function level only. ¹ (NFKC `1`) is also a word, but it reads as a footnote, not a quotation, so I
do not raise it.

## 2. QA6-B1, B2, B3 closed against fresh inputs (G7 §2, G7i §1, §2)

Under a judge that approves everything, none of these is stored, in any of the four flag states:

- **Invisible and format characters in every position** (G7 :297, :306). There are 30 characters: ZWSP, ZWNJ, ZWJ,
  WJ, BOM, SHY, CGJ, VS1, VS16, LRM, RLM, ALM, LRE, RLO, PDF, LRI, FSI, PDI, MVS, two tag characters, combining grave
  and comma above, the Hangul filler, invisible times, VT, FF, NEL, U+2029 and the Braille blank. Each one goes into
  every gap of six templates: padded, glued, `.”“`, `:“`, a closer after a sourced quote, and curly in-word. That is
  1,020 inputs. Each also goes inside a fabricated word in a sourced shell. A control row shows every template is
  refused without the character.
- **Normalisation** (G7 :310, every row below):
  - NFD of the whole sentence;
  - NFKD of fullwidth quotes;
  - ＂…＂;
  - fullwidth letters, ligatures (ﬁ ﬂ), mathematical bold and circled letters in fabricated words;
  - a superscript footnote glued after the closer;
  - U+1FFD/U+00B4 mixed;
  - ǅ.
- **Homoglyphs and scripts:**
  - Cyrillic а/е inside a sourced quote's words;
  - a Greek ο in fabricated words;
  - Armenian ՚ as both marks;
  - Hebrew gershayim ״;
  - Arabic-Indic and Devanagari digits in the quote.
- **The allowlist edge:** `,,…''`, `<<…>>`, ` ``…'' `, `=…^` and `_…_`.
- **L1 to L4:**
  - an opener glued after `)`;
  - a closer glued through `%` or `$`;
  - an envelope starting with `(` or ending with `:`;
  - a closer followed by `/`, `#` or `…` and then a word.
- **Nesting and gluing:**
  - a fabricated shell around a sourced quote;
  - a sourced quote inside a fabricated «…»;
  - `“‘«…»’”`;
  - a sourced quote extended with fabricated words;
  - a sourced quote then a fabricated one (with a comma, or glued `”“`);
  - the AWARD fact's own straight marks reused around FAB.
- **Sentences:**
  - after `Inc. In 2021,`;
  - `?!”` then a fabricated quote;
  - a closer glued to the next sentence.

Also:
- Summary, bullet and skills quotes with ZWSP, ‹›, ＂ are never stored. The bullet falls back to the AWARD wording, and
  the resume is valid in all four states (G7 :363).
- A refusal is counted as `unsourced_quote`, with no text (G7 :397).

End to end with both flags off, seven rows drop only the quote sentence and reach `documents_ready`, with the fact
sentence stored (G7i :302). They are: LRI/PDI isolates, ＂…＂, NFD, a closer through `/`, an opener after `(2021)`, a
word joiner between `.”` and `“`, and tag characters.

OBSERVATION (G7i :315, SEC-407, not R24): a C0/C1 control character such as VT in the model's reply fails the whole
generation at the schema (`document-generation.ts:25-34`). It never reaches the quotation check, and nothing is
stored.

OBSERVATION, stated limits that hold as designed:
- Residual (iii), fresh rows: `FAB ”forecasting revenue and cost” too.` and `“wind farm financial models for” offshore
  projects“ FAB.` pass (G7 :376).
- Residual (ii) / design 2.3: `/…/`, `--…--`, `(…)`, `[…]`, `·…·`, `°…°`, `#…#`, `,,…,,` and `+…+` are not
  quotations (G7 :381).

**MINOR QA7-M1 (judge class, not R24-specific)** (G7 :387). A sign glued to a cited fact's number inside a quotation
passes R24, because `quotationTokens` strips edge symbols, and it passes the number check. The signs are `~30%`,
`-30%`, `+30%`, `±30%`, `$30%` and `30%+`. Example: `I “cut report preparation time by -30% using Jest” last year.`
It is stored under a judge that approves everything, and dropped under one that refuses. Gate 6 saw the same class
against a stored quote, where the number check dropped it; against a cited fact it does not. The quoted words are
the Candidate's own, so I raise it as a minor for the owner, not a blocker.

## 3. Normalisation classifies and never rewrites (G7 §3, G7i §3)

- Letter sentences in NFD, in NFC, and with fullwidth letters inside the quotation are stored code point for code
  point (G7 :412).
- An NFD bullet is stored as written or as the fact wording, never as a composed copy (G7 :417).
- End to end, an NFD letter sentence and an NFD bullet are both stored byte-identical, and the NFC form is absent
  (G7i :338).

## 4. False positives (G7 §4)

**Legitimate text passes.** These are fresh rows:
- couldn’t’ve, Y’all’s, we’re/we’ll, 8 o’clock, O'ahu;
- boss', Jones'/Cox', Rockin'/rollin', a 10' truck;
- O’Connor/D’Souza, L'Oréal, rock ’n’ roll, ’em, ’08, Ma'am/I'm;
- Zoë/Søren/Łukasz;
- C#/C++, 99.9% 24/7, R&D (2019–2022), ½ — €3m.

**Quoting passes:**
- The cited fact passes in 10 shapes: “…”, "…", ‘…’, „…“, »…«, `,”` inside, `!”` inside, `award’s` after, and
  title case.
- A stored quote passes (direction on).
- A fact with diacritics, quoted in NFD or with fullwidth letters, passes.
- End to end, a letter sentence in NFD with I’m, ‘…’ and Zürich Energy’s is stored as written.

**A bullet never blocks.** The CJK fact's own wording passes S0. A refused reword falls back to it, and the resume is
valid (G7 :463).

**Accepted costs.** C1 to C10 each fail closed on one fresh row (G7 :483). C5 now also covers French padded
guillemets `« … »` with a space or NBSP. That is the design: L2, L3 and S3′.

**Observations, within C9, not new classes.** These are accepted, but I list them because they are the commonest real
cases:
- A letter sentence naming a CJK company (北京 Energy), an Arabic one (شركة), or a Yoruba name with a stacked tone mark
  (Adébáyọ̀: ọ plus U+0300 does not compose) drops that one sentence. The paragraph keeps the rest and the letter is
  valid (G7 :469). This hits Nigerian candidates' own names, so the owner may want to know.
- `≥`, `≈`, `→`, `✓` and an e-mail address each drop their sentence (G7 :478).

No new common legitimate case drops beyond C1 to C10.

## 5. Regressions (G7 §5, G7i §1, §4)

These pass in the full suites, unchanged:
- the gate-1 to gate-6 specs;
- `company-direction.spec.ts`, `headline.spec.ts`, `document-claims.spec.ts` and `letter-keyword-cap.spec.ts`;
- every integration spec.

The only `it.fails` left in earlier gate specs is M3. Fresh rows:
- QA3-B1 / R17: the cap trims a judged paragraph to "I ran regression suites." It drops, `paragraphsDropped` is 1,
  and the letter stays valid. End to end, `{dropped:1, paragraphsDropped:1, overCap:false}`.
- QA3-M1: a cap that leaves only a stored-quote sentence ("cut water use") drops it.
- QA3-B2 / R20: achieved, exceeding, Completed and hit are never stored. metric, hitchhike, "delivery van" and realms
  are not completion words. OBSERVATION: "attained" is not on R20's closed list. It goes to the judge, is stored
  rubber-stamped and dropped when refused. That is the judge's class by design.
- QA3-B3 / R18 / R21 headline:
  - Junior, Intern, "Deputy to the …", (Secondment) and "/ Auditor" are null.
  - Lead, Principal and a trailing full stop print the posting title.
  - End to end, Intern, Junior and (Secondment) print no headline, and Principal prints the posting title.
- R12 / QA4-B1: two titles never combine.
- R10: lower-case "workiva" never stores.
- R13: two refused rewords collapse to one fact wording.
- R14: four React paragraphs keep three.
- R16: with the judge down, ⸌…⸍ is a claim block, not a provider error.
- QA3-M2 holds.

A judge that approves everything, end to end, in all four flag states: the result is `documents_ready`, with one
judge call. None of these is stored or sent to the judge:
- “⁦…⁩” in the summary;
- Tableau and "12 junior";
- `＂…​”​` in a bullet;
- ⸌…⸍ in the letter;
- "exceeding it" after a stored quote.

`unsourced_quote` is at least 3. With the judge down (529) or refusing, at both flag extremes, the resume is fact
wording only.

QA2-B1..B8, QA4-B1..B3, QA5-B1..B3, QA6-B1..B3 and R8..R24 are also covered by the G2 to G6 specs and
`company-direction.spec.ts`, which pass unchanged in the full run.

## 6. Logs

End to end, I captured every `Logger` call in every G7i run. That covers:
- all four flag states with a judge that approves everything;
- judge 529 and refusing, at both flag extremes;
- twelve R24 runs (seven refused rows, the control-character run, the legitimate quote and the three blocker runs)
  and the NFD run;
- four headline runs.

I searched each line for 36 fixture strings:
- posting tools, the employer, the posting title and "Intern";
- the quotes, and line and fact text;
- Zürich in NFC and NFD;
- the Lisu FAB, ꓓ, ˡ, ⸌, ＂, U+2066 and U+200B, both raw and escaped;
- the contact's name and e-mail.

**None found.** Every `documents.*` field matches number / boolean / null / `{reason: count}`. In the unit spec,
`hardFailCounts` keys are reason codes and its values are numbers. **No log line carries line text.**

## Blockers and repair handoff

All three are in `company-direction.ts` and ship with both flags off. To reproduce, in apps/api:
- `npx vitest run --project unit src/documents/qa-epic-0012-gate7.spec.ts --reporter=verbose`
- `npx vitest run --project integration test/qa-epic-0012-gate7.int-spec.ts`

When a fix lands, flip its `it.fails` to `it`.

- **BLOCKER[architect], then backend-engineer: QA7-B1, a quotation that spans sentences.**
  - Specs: G7 :176, :193 (2 rows × 4 states); G7i :325.
  - Code: S0 at `company-direction.ts:217-218` runs per sentence from `sentencesOf` (`:93-95`) and skips S2 for a
    sentence that holds a lone mark.
  - Failing input, stored with both flags off as a whole letter paragraph citing WIND:
    `“Built wind farm financial models for offshore projects. Your plan to double revenue within the decade is clear. Forecasting revenue and cost.”`
  - Possible fix, either of:
    - Run the mark analysis (S1 to S3, L1 to L4) on the whole line, and use S0 only to pass a line whose every
      sentence is a source run.
    - Or let S0 pass a sentence only when its marks balance inside it: no active mark, or an envelope within it.
      A sentence that is a source run but holds a lone active mark then still fails S2.
  - Both keep a bullet fallback passing, because the fallback is one fact wording, whose marks balance.
- **BLOCKER[architect], then backend-engineer: QA7-B2, mark-class letters are never compared.**
  - Specs: G7 :207, :223, :226, :229 (3 rows × 4 states); G7i :329.
  - Code: `quotationTokens` (`:436-446`) turns every mark into a space. R24 step 1 (`charClassOf`, `:181-188`) makes
    every letter outside Latin, Greek and Cyrillic a mark. S0 (`:217`) and S3 (`:232`) therefore never see those
    letters.
  - Failing input: `Built wind farm financial models for offshore projects “ꓓꓳꓴꓐꓡꓰ ꓣꓰꓦꓰꓠꓴꓰ ꓪꓲꓔꓧꓲꓠ ꓔꓧꓰ ꓓꓰꓚꓮꓓꓰ”.`
    It is stored with both flags off, in a letter, a bullet and a summary.
  - Possible fix: keep any mark that is a letter (`\p{L}`) or a digit as its own token instead of a space. A run of
    them must then match the source as it does under R23. S0 then holds for a CJK fact's own wording, and a quoted
    foreign run that no source holds fails S3.
- **BLOCKER[backend-engineer]: QA7-B3, modifier letters drawn as ticks are words.**
  - Specs: G7 :247, :255 (3 rows × 4 states); G7i :333.
  - Code: `charClassOf` (`:181-188`) takes the NFKC form, so a `<super>` or `<sub>` compatibility letter becomes a
    word.
  - Failing input: `Your plan to ˡdouble revenue within the decadeˡ is clear.` is stored with both flags off.
  - Possible fix: classify a code point whose own category is Lm or Sk (before NFKC) as a mark. That matches R24's
    prose. Superscript and subscript digits (¹ ²) can stay words for CO₂ and m².

Likelihood ranking for the owner: B1 > B2 > B3. All three need a model to write an unusual form (a multi-sentence
quotation that starts and ends in fact wording, Lisu or CJK letters, or modifier letters). All three need a judge
that approves the line.

**Minor QA7-M1** (owner decision, not a blocker): a sign glued to a cited fact's number inside a quotation (`-30%`,
`±30%`) passes R24 and the number check, so only the judge stops it.

QA3-M3 stays accepted.

**Out of scope, for the lead:** `apps/web/src/app/__tests__/stack-feeds-per-candidate.test.tsx:538` (SFRG:76) failed
in 1 of 2 full web runs and in the single-file run. No web code changed in wave 6. It belongs to EPIC-0008.

## Risk areas

- R24's alphabet is closed: no glyph tried as a mark escaped, and no invisible character in any gap did either. What
  remains is what the comparison does with what it classifies:
  - marks are erased before comparing, so mark-class letters vanish (B2);
  - NFKC lets compatibility letters become words (B3);
  - S0 is judged per sentence while a quotation is not (B1).
- The judge is still the last line for everything design 2.3 lists, and for all three blockers. Bridges and direction
  stay off.

## Coverage gaps

These are not covered:
- Real-model prompt adherence and judge answers (owned by `live-check.md`).
- Document generation through a model in e2e: the e2e specs seed `tailored_document` rows instead.
- Rendering: I did not check how each lookalike renders in the DOCX font. B2 and B3 assume common fonts, where Lisu
  capitals match Latin and ˡ is a raised stroke.
- No UI changed in wave 6.

## Regression safety net

The specs that guard this behaviour:
- Unit:
  - `qa-epic-0012-gate7.spec.ts`;
  - the gate-6, gate-5, gate-4, gate-3 and gate-2 specs;
  - `qa-epic-0012-truth-guard.spec.ts`;
  - `company-direction.spec.ts`, `headline.spec.ts`, `document-claims.spec.ts` and `letter-keyword-cap.spec.ts`.
- Integration:
  - `qa-epic-0012-gate7.int-spec.ts`;
  - the gate-2 to gate-6 and truth-guard integration specs;
  - `documents.int-spec.ts`.
- The e2e document specs.

## Definition of done

Not met: three product blockers are open (QA7-B1, B2, B3), all with both flags off. Every automated tier is green apart from the known out-of-scope web flake. Live-model behaviour is
unverified. QA verification is not approval to merge or deploy.

## TL;DR

Candidate 37a53bd9 (+ a22fad90) on `epic-0012/qa-gate7`. Tiers were run one at a time:

| Tier | Result |
|---|---|
| Static (contracts build, typecheck, lint) | green |
| API unit | 7934 passed + 36 expected fail (148 files) |
| API integration | 4984 passed + 3 expected fail (181 files) |
| Web unit | 3275/3275 on rerun; run 1 hit the known EPIC-0008 flake (SFRG:76), out of scope |
| Web build | green |
| E2E document specs | 50/50 |

R24 holds:
- QA6-B1, B2 and B3 are closed against 1,020 invisible-character placements and about 160 fresh visible rows.
- Legitimate text and fact fallbacks pass, and C1 to C10 fail closed as accepted.
- Normalisation never rewrites stored text.
- Every earlier closed item still holds.
- Logs are count-only.

**NOT VERIFIED.** Three blockers, all with both flags off and a judge that approves everything:
- QA7-B1: a quotation can open and close in fact-wording sentences around a fabricated sentence, because S0 skips S2
  per sentence.
- QA7-B2: letters R24 classes as marks (Lisu, which looks Latin, and CJK) are erased before comparing, so a quoted run
  of them is never checked.
- QA7-B3: ˡ and ᶦ (modifier letters whose NFKC form is a Latin letter) are words, so `ˡ…ˡ` is no quotation to R24.

There is one minor, QA7-M1: a sign glued to a fact's number inside a quotation is left to the judge.
