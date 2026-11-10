# EPIC-0012 Tailoring rules: QA gate 8 (after owner-approved repair wave 7: R25), hard-stop gate

Verdict: **NOT VERIFIED.** Every automated tier is green on the first run (see Execution evidence). The known
EPIC-0008 web flake did not fire.

R25 closes QA7-B1, B2 and B3 as written. Fresh rows were refused in all four flag states, including:
- a full sweep of all 1,112,064 Unicode scalar values: no code point in a mark category (Lm Sk M Cf Co Cn Zl Zp Cc)
  is a word or plain character, and no Pi/Pf/Ps/Pe code point is, except the ones whose NFKC form is a plain
  bracket;
- 34 category-edge characters (Lm, Sk, Mn, Me, Cf, Co, Cn, ogham space, tags, variation selectors, click letters,
  Po/Pi/Pf/So) as both marks in 5 layouts each (170 inputs);
- Cyrillic, Greek, CJK, Cherokee, Lisu, fullwidth, fraktur and syllabics letters inside and around sourced
  quotations;
- 19 balance and layout rows (over-balanced, doubled, newline, tab, `?`/`!` splits, abbreviations, cuts of a fact's
  own marks, n-units).

Legitimate text still passes. C1 to C15 fail closed as accepted, and a bullet always falls back. Every earlier closed
item holds, normalisation never rewrites stored text, and logs are count-only.

But there are two blockers outside the accepted classes:

1. **QA8-B1. A quotation that spans sentences between two "trusted" apostrophe marks (a bypass).** R25 reads only
   active marks, and decides activity per sentence. A rule f opener (`‘til`, `‘cause`, `‘90s`, `'30`) and a rule e
   closer (`costs’`, `models’`, `2030'`) are each inactive when their partner sits in another sentence. So S1 passes
   every sentence, and a fabricated sentence between them is never compared. This is the QA7-B1 shape with apostrophe
   marks instead of “ ”. It is stored **with both flags off** and a judge that approves everything, in all four flag
   states and end to end.
2. **QA8-B2. Narrowed S0 adds a new way to block a document.** A verbatim fact sentence whose spaced marks do not
   balance (`27"`, `<200ms`, `order_service`; also `→`, `≥30%`, an emoji or an e-mail address) passes alone (U0) but
   fails inside a multi-sentence paragraph. `supportedSentences` then finds every sentence passing alone and returns
   null. So the **whole** paragraph drops, not one sentence as cost C13 states. A one-paragraph letter of two
   legitimate sentences is kept unchanged and **blocks** (`documents_blocked`, end to end). Under R24 it passed.

## Test strategy

The candidate is `e5cd40f6` (repair wave 7, R25) plus the docs commit `1d12376a`. The run branch is
`epic-0012/qa-gate8`. This verifier is a separate QA session and wrote no product code.

What I read:
- Revision 7 (R25) and Revision 6 for the context, with residuals (ii), (iii), (iii′), (iv) and costs C1 to C15;
- `company-direction.ts` in full;
- the caller `document-claims.ts` (`checkLine` :454, `dropUnsupportedSentences` :346-374, `supportedSentences`
  :406-440);
- `documents.service.ts` `factsOf` (:568) and the block path (:433).

How I tested:
- I probed `unsourcedQuotationIn` and `charClassOf` over every Unicode scalar value, and with about 350 fresh
  visible rows.
- I ran each class through the gate-4 `finish` pipeline in all four flag states.
- I pinned every class in specs. No row repeats a gate-7 input or a Revision 7 row.

Model doubles: the only one is `FakeAnthropic`. In the unit spec the judge is a plain function (`() => true`
approves everything). **Live-model behaviour is unverified. No real model API was called.**

New files:
- `apps/api/src/documents/qa-epic-0012-gate8.spec.ts` (unit, "G8"). Its `finish` helper is copied unchanged from the
  gate-4 to gate-7 specs. Facts added to the fixture:
  - DASH `Built 27" dashboards for traders`;
  - LAT `Reduced p99 latency to <200ms`;
  - SVC `Wrote the order_service in Go`;
  - SHY `Led cross-func­tional forecasting teams` (with U+00AD);
  - NAME `Shipped the “Pro” plan with O'Brien`;
  - CJK, AWARD, TWO, J1, J3.
- `apps/api/test/qa-epic-0012-gate8.int-spec.ts` (end to end, "G8i"). It uses the gate-4 harness unchanged. New in
  it: a fresh adversarial draft, fresh R25 rows, the two blocker rows, an NFD and CJK storage check, fresh headline
  rows and a log check on every run.

The convention is the same as gates 1 to 7:
- `it.fails` asserts required behaviour the candidate does not show. Each one is a blocker QA8-Bn below.
- I flipped every `it.fails` to `it` in scratch copies, which I deleted afterwards. All 16 fail on `AssertionError`
  and none on a setup error: unit 14 of 14, int 2 of 2.
- "OBSERVATION" tests pin accepted costs, residuals, classes left to the judge, or the minor below.

## Execution evidence

Worktree: `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0012-qa8`. Node v24.22.1, pnpm 10.14.0.
I ran `pnpm install --frozen-lockfile` first (exit 0). Run on 2026-11-10, one tier at a time, with logs in
`/tmp/qa8/`.

| Check | Command (cwd) | Result |
|---|---|---|
| Contracts build | `pnpm --filter @eve/contracts build` (root) | exit 0 |
| Typecheck | `pnpm typecheck` (root) | exit 0, 5/5 tasks |
| Lint | `pnpm lint` (root) | exit 0, 5/5 tasks |
| API unit, full | `pnpm test:unit` (apps/api) | exit 0: 149 files, **8182 passed, 15 expected fail** (8197). The 15 are my 14 plus M3 (G3, accepted) |
| API integration, full | `pnpm test:int` (apps/api) | exit 0: 182 files, **5007 passed, 2 expected fail** (5009). The 2 are mine |
| Web unit | `pnpm --filter @eve/web test` (root) | exit 0: 169 files, 3275/3275. The SFRG:76 flake did not fire, so no rerun was needed |
| Web build | `pnpm --filter @eve/web build` (root) | exit 0; check:public-output passed (112 text files) |
| E2E, document specs | `E2E_WEB_PORT=5301 npx playwright test tests/apply-anyway.spec.ts tests/pasted-description.epic10.spec.ts tests/simplify-eve.board.e11.spec.ts` (apps/e2e) | exit 0: 50 passed. These specs seed `tailored_document` rows; none generates documents through a model |
| G8 unit | `npx vitest run --project unit src/documents/qa-epic-0012-gate8.spec.ts` (apps/api) | 139 passed, 14 expected fail (153) |
| G8 end to end | `npx vitest run --project integration test/qa-epic-0012-gate8.int-spec.ts` (apps/api) | exit 0: 20 passed, 2 expected fail (22) |
| Expected fails flipped | `it.fails` to `it`, scratch copies | unit 14/14 and int 2/2 fail on `AssertionError` |
| R9 file unchanged | `git diff origin/main -- apps/api/src/career-profile/everyday-words.ts` | empty ✓ |
| Wave 7 scope | `git diff --stat 37a53bd9 e5cd40f6 -- apps/api/src` | only `company-direction.ts`, its spec and the gate-7 spec ✓ |

## 1. R25 holes (G8 §1, §2; G8i §2, §3): blockers

FAB = "double revenue within the decade".

**QA8-B1, a quotation that spans sentences between trusted apostrophe marks** (G8 :178 (4 rows), :189 (× 4 states);
G8i :314). Stored end to end with both flags off, as a whole letter paragraph citing WIND:

`‘til I built wind farm financial models for offshore projects. Your plan to double revenue within the decade is clear. Forecasting revenue and costs’`

Refused at function level, never in any state: `‘90s … models’`, `'30 … 2030'` (straight marks), and `‘cause …
teams’` across three sentences.

Why:
- `‘` before `til` is a rule f mark (`company-direction.ts:419-422`; `:411-414` for the straight mark). It opens only.
- `’` after `costs` is a rule e mark (`:402-409`). It closes only.
- `activePositions` (`:434-445`) makes a trusted mark active only with a partner in the same sentence. Each end is
  alone in its sentence, so each sentence has no active position.
- Narrowed S0 does not pass sentences 1 and 3, but S1 (`:238`) does, and `balanced` (`:513-520`) skips inactive
  positions at `:517`. Sentence 2 holds no mark.

Controls:
- the same passage with “ ” is refused (narrowed S0 plus B: QA7-B1 is closed);
- the same ends in one sentence are refused (S3);
- a capitalised `‘Til` is a claim word, so that row drops in the claim check;
- a judge that refuses stores nothing.

Why it is not a documented residual:
- (iii′) covers a possessive closer that passes when it balances a quotation in its own sentence;
- (iv) covers a unit that is a verbatim cut of a source.

Here neither end is in a source, the opener has an elision shape, and the fabricated sentence is inside the quotation.

**QA8-B2, a verbatim fact sentence turns a paragraph drop into a block** (G8 :221 (3 rows), :225 (3 rows); G8i :342).
Example: a one-paragraph letter citing DASH and MENT,

`Built 27" dashboards for traders. I mentored 6 junior developers.`

is blocked end to end (`documents_blocked`, no letter stored; G8i :347 pins today's result). Every sentence in it is
a fact's own wording.

Why:
- The whole unit is not one source run, so U0 (`:226-227`) does not pass it.
- Sentence 1's tokens are a DASH run, but `"` is an unbalanced spaced mark, so narrowed S0 (`:236`) fails. S2 then
  returns the sentence.
- `supportedSentences` (`document-claims.ts:416-428`) re-checks each sentence alone. Sentence 1 alone is the fact
  wording, so U0 passes it. Every sentence passes, and `:428` returns null.
- `dropUnsupportedSentences` (`:368-371`) then drops the whole paragraph. When nothing else is kept it keeps the
  paragraph unchanged, `validateDocument` fails it, and `documents.service.ts:433` marks the letter blocked.

The same paragraph passed R24. In a two-paragraph letter the legitimate WIND sentence is lost with it (G8 :229). A
two-sentence summary line drops whole (G8 :234), and a bullet falls back to its fact (no block). The class also covers
`→`, `≥30%`, 🚀 and an e-mail address (G8 :432).

C13 is accepted as "can drop that sentence". A block, and losing the other sentences, are outside it, and the
brief's item 2 (no new way to block) fails.

## 2. QA7-B1, B2, B3 closed against fresh inputs (G8 §3, G8i §1, §2)

- **QA7-B1** (spanning with plain marks): fresh “…” rows across `.`, `?` and `!` splits are refused. So are the
  stored quote cut around a fabricated sentence and AWARD's own `"` reused across sentences (G8 :315). End to end
  (G8i §2), the plain-mark spanning paragraph is not stored. Only the trusted-mark variant (QA8-B1) gets through.
- **QA7-B2** (mark-class letters erased): R25 step 2 keeps letters. Cherokee `ᎠᏴᏞᎬ`, fresh Lisu, CJK `倍增收入`, a ZWJ
  inside a sourced word and syllabic chevrons `ᐸ…ᐳ` are all refused (G8 :300). End to end, `“ᏴᏞᎬ the finest in
  Europe”` in the summary and Cherokee inside a sourced quotation are never stored.
- **QA7-B3** (modifier letters as words): R25 step 1 checks category first. The full sweep (G8 :275) finds no
  Lm/Sk/M/Cf/Co/Cn/Zl/Zp/Cc code point classed as word or plain. The 34 CATEGORY_EDGES × 5 layouts are all refused
  (G8 :297). End to end, `ʹ…ʹ` (Lm) and U+20DD (Me) as marks are never stored.
- Every other code point classed as word or plain outside ordinary letters, digits and the allowlist (about 1,500)
  is a compatibility digit, roman numeral, circled letter, comma, bracket or stroke. None is drawn as a quotation
  mark, so all fall under residual (ii) (G8 :358).

## 3. R25 added no other way to block (G8 §4, §5)

- Every fact's own wording passes, so a refused bullet falls back and the resume is valid: DASH, LAT, SVC, SHY, NAME,
  AWARD, CJK (G8 :369).
- The only new way to block found is QA8-B2.
- **Minor QA8-M1** (new with R25 step 2, not a block): quoting a fact that holds a soft hyphen (U+00AD) fails in
  either form.
  - `I led “cross-functional forecasting teams” …` without the hyphen is refused, because the hyphen is a kept mark
    in the source tokens.
  - With the hyphen copied, it is refused as a glued Cf mark (C9/C14).
  - The unquoted sentence passes. One sentence drops (G8 :426).

## 4. Normalisation classifies and never rewrites (G8 §4, G8i §4)

- An NFD letter sentence quoting a fact (`Société Générale`) is stored code point for code point, not NFC (G8i :355).
- A CJK bullet is stored as written, both end to end and in the unit spec.
- A soft hyphen, a compatibility ligature and NFD in a letter sentence: each is stored exactly as written or dropped
  whole, never rewritten (G8 :375).

## 5. False positives (G8 §5, G8i §2)

These pass:
- 15 non-quotation rows: contractions, `’Twas`, `’19`, `’80s`, `’n’`, `Hawai'i`, `O'Hara`, feet marks, possessives
  on s, x and z, `Node.js`, `C#`, `10×`, `£1.2m`;
- 8 rows quoting the cited fact (straight, curly, low-9, guillemets, a full stop inside, in brackets, after a
  possessive, with a contraction);
- a stored quote with direction on;
- a quote held in a profile fact (NAME);
- end to end, a sentence quoting a fact with two contractions.

Accepted costs on fresh rows fail closed: C3, C6, C12, C13, C14, C15. The C3 row
(`… “wind farm financial models” were the teams' best work.`) is end to end at G8i :322, one sentence dropped.
Residuals (iii), (iii′), (iv) pass on fresh rows as documented (G8 :443).

## 6. Regressions (G8 §6, G8i §1, §5)

These pass in the full suites, unchanged:
- the gate-1 to gate-7 specs;
- `company-direction.spec.ts`, `headline.spec.ts`, `document-claims.spec.ts` and `letter-keyword-cap.spec.ts`;
- every integration spec.

The only `it.fails` left in earlier gate specs is M3. Fresh rows:
- QA3-B1 / R17: the cap trims a judged paragraph to "I ran regression suites." It drops, `paragraphsDropped` is 1,
  and the letter stays valid. End to end, `{dropped:1, paragraphsDropped:1, overCap:false}`.
- QA3-B2 / R20: met, surpassing, Fulfilled, reaching and (end to end) surpassed are never stored after a stored
  quote. "delivery metric" is not a completion word.
- QA3-B3 / R18 / R21 headline: Graduate, Apprentice, "Assistant to the …" and (Contract) are null. Senior prints the
  posting title, and two titles never combine (R12 / QA4-B1). End to end, Graduate, Apprentice and (Contract) print no
  headline, and Senior prints the posting title.
- R10: lower-case "snowflake" and "Power BI" never store.
- R13: two refused rewords collapse to one fact wording.
- R14: four React paragraphs keep three.
- R16: with the judge down, `ʹ…ʹ` is a claim block, not a provider error.
- QA3-M2 holds.

A judge that approves everything, end to end, in all four flag states: the result is `documents_ready`, with two model
calls. None of these is stored or sent to the judge:
- Cherokee in the summary;
- Power BI and "26 junior";
- `ʹ…ʹ` in a bullet;
- fabrication inside a stored quote;
- "surpassed" after a stored quote.

`unsourced_quote` is at least 3. With the judge down (529) or refusing, at both flag extremes, the resume is fact
wording only.

QA2-B1..B8, QA3-B1..B4, M1, M2, QA4-B1..B3, QA5-B1..B3, QA6-B1..B3, QA7-B1..B3 and R8..R25 are also covered by the
G2 to G7 specs and `company-direction.spec.ts`, which pass unchanged in the full run.

## 7. Logs

End to end, I captured every `Logger` call in every G8i run (22 tests, 25 generation runs):
- all four flag states with a judge that approves everything;
- judge 529 and refusing, at both flag extremes;
- the R25 rows, the two blocker runs and the blocked-letter run;
- the NFD/CJK run;
- four headline runs.

I searched each line for 30 fixture strings:
- posting tools, the employer and titles;
- the quotes, and line and fact text;
- Cherokee, `ʹ`, `‘til` and `27"`, both raw and escaped;
- the contact's name and e-mail.

**None found.** Every `documents.*` field matches number / boolean / null / `{reason: count}`. In the unit spec,
`hardFailCounts` keys are reason codes and its values are numbers (G8 :511). **No log line carries line text.**

## Blockers and repair handoff

Both are in `company-direction.ts` (B2 together with `supportedSentences`) and ship with both flags off. To reproduce,
in apps/api:
- `npx vitest run --project unit src/documents/qa-epic-0012-gate8.spec.ts --reporter=verbose`
- `npx vitest run --project integration test/qa-epic-0012-gate8.int-spec.ts`

When a fix lands, flip its `it.fails` to `it`.

- **BLOCKER[architect], then backend-engineer: QA8-B1, a spanning quotation between trusted marks.**
  - Specs: G8 :178 (4 rows), :189 (× 4 states); G8i :314.
  - Code: `activePositions` (`company-direction.ts:434-445`) is computed per sentence. S1 (`:238`) and `balanced`
    (`:517`) ignore inactive marks. Rule e is at `:402-409` and rule f at `:411-414` and `:419-422`.
  - Failing input, stored with both flags off as a whole letter paragraph citing WIND, under a judge that approves
    everything:
    `‘til I built wind farm financial models for offshore projects. Your plan to double revenue within the decade is clear. Forecasting revenue and costs’`
  - Possible fix, either of:
    - Compute activity over the unit, not the sentence. A rule f opener with a rule e closer in a later sentence then
      binds an envelope that S3 checks. This reopens C12 for such pairs only.
    - Or fail a sentence (S2) when its last trusted opener, or its first trusted closer, has no partner in the
      sentence but does have one in the unit.
  - Both leave `’Twas`, `’19` and `teams'` passing when no partner exists anywhere in the unit.
- **BLOCKER[architect], then backend-engineer: QA8-B2, a verbatim fact sentence can block a letter.**
  - Specs: G8 :221 (3 rows), :225 (3 rows); G8i :342.
  - Code: narrowed S0 (`company-direction.ts:236`) against U0 (`:226-227`). `supportedSentences`
    (`document-claims.ts:428`) returns null when every sentence passes alone, and `dropUnsupportedSentences`
    (`:371`) keeps the last paragraph unchanged, so `validateDocument` blocks.
  - Failing input: a one-paragraph letter `Built 27" dashboards for traders. I mentored 6 junior developers.`, citing
    a fact `Built 27" dashboards for traders` and MENT. Result: `documents_blocked`.
  - Possible fix, either of:
    - Let narrowed S0 also pass a sentence that is a source run of a whole fact sentence (U0 per sentence), so a
      fact's own sentence never fails inside a paragraph.
    - Or make `supportedSentences` judge sentences in the same context as the line. Then a sentence that fails in
      the paragraph fails alone too, and only that sentence drops, as C13 states.

Likelihood ranking for the owner: B2 > B1.
- B2 needs only an honest fact with an inch mark, a `<`, an underscore, an arrow or an e-mail address, with the
  model copying it into a letter paragraph. It produces a block, not a fabrication.
- B1 needs a model to open a passage with a lower-case elision (`‘til`, `‘cause`) or a two-digit year, end it on a
  closing apostrophe after s or a number, and fabricate between them. It also needs a judge that approves the
  fabricated sentence.

**Minor QA8-M1** (owner decision, not a blocker): quoting a fact that holds a soft hyphen fails in either form. One
sentence drops.

QA3-M3 and QA7-M1 (C11) stay accepted.

## Risk areas

- R25's alphabet is closed. The full sweep and 170 category-edge placements found no escape, and kept letters are
  now compared.
- What remains is how activity and balance are scoped:
  - per sentence, which lets trusted ends span (B1);
  - a different scope in `unsourcedQuotationIn` and `supportedSentences`, which turns a sentence drop into a block
    (B2).
- The judge is still the last line for everything design 2.3 lists, and for B1. Bridges and direction stay off.

## Coverage gaps

These are not covered:
- Real-model prompt adherence and judge answers (owned by `live-check.md`).
- Document generation through a model in e2e: the e2e specs seed `tailored_document` rows instead.
- Rendering in the DOCX font.
- How often real profile facts hold `"`, `<`, `_`, `→` or `@` (this sets B2's frequency).
- No UI changed in wave 7.

## Regression safety net

The specs that guard this behaviour:
- Unit:
  - `qa-epic-0012-gate8.spec.ts`;
  - the gate-7 to gate-2 specs;
  - `qa-epic-0012-truth-guard.spec.ts`;
  - `company-direction.spec.ts`, `headline.spec.ts`, `document-claims.spec.ts` and `letter-keyword-cap.spec.ts`.
- Integration:
  - `qa-epic-0012-gate8.int-spec.ts`;
  - the gate-2 to gate-7 and truth-guard integration specs;
  - `documents.int-spec.ts`.
- The e2e document specs.

## Residual-risk statement (for the PR)

The truth guard now refuses quoted text that is not from the posting or the candidate's profile in every way we have
found but one. A model could still write a short passage that opens with a lower-case shortened word such as ‘til or
‘cause and ends on a closing apostrophe after a plural word or a year, with an invented sentence between them. If the
fact-checking judge also approved that sentence, the invented sentence would reach a cover letter. The judge is
designed to catch this, but it is a model and has not been tested live here. Separately, a cover letter can now be
blocked with no invented content at all. That happens when it copies, word for word, a profile fact containing an
inch mark, a less-than sign, an underscore, an arrow or an e-mail address, followed by another sentence in the same
paragraph. The candidate would see a blocked letter and need to regenerate it or reword that fact. Both problems need
an unusual shape of text, both happen with the bridge and direction features switched off (as they ship), and every
other known gap is a documented, accepted cost that only ever drops a sentence or falls back to the fact's own
wording.

## Definition of done

Not met: two product blockers are open (QA8-B1, QA8-B2), both with both flags off. Every automated tier is green.
Live-model behaviour is unverified. QA verification is not approval to merge or deploy.

## TL;DR

Candidate e5cd40f6 (+ 1d12376a) on `epic-0012/qa-gate8`. Tiers were run one at a time:

| Tier | Result |
|---|---|
| Static (contracts build, typecheck, lint) | green |
| API unit | 8182 passed + 15 expected fail (149 files) |
| API integration | 5007 passed + 2 expected fail (182 files) |
| Web unit | 3275/3275 (no flake) |
| Web build | green |
| E2E document specs | 50/50 |

R25 holds:
- QA7-B1, B2 and B3 are closed against a full Unicode sweep, 170 category-edge placements and about 180 fresh
  visible rows.
- Legitimate text and fact fallbacks pass, and the accepted costs fail closed.
- Normalisation never rewrites stored text.
- Every earlier closed item still holds.
- Logs are count-only.

**NOT VERIFIED.** Two blockers, both with both flags off:
- QA8-B1: `‘til … costs’` around a fabricated sentence is stored under a judge that approves everything. Trusted
  apostrophe ends are inactive per sentence, so nothing between them is compared.
- QA8-B2: a verbatim fact sentence with an unbalanced `"`, `<` or `_` inside a multi-sentence paragraph drops the
  whole paragraph, and a one-paragraph letter blocks. This is a new way to block that R24 did not have.

There is one minor, QA8-M1: quoting a fact that holds a soft hyphen drops that sentence.
