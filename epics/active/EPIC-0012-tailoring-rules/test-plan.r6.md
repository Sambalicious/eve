# EPIC-0012 Tailoring rules: QA gate 6 (after owner-approved repair wave 5: R23)

Verdict: **NOT VERIFIED.** Every automated tier is green except one flaky web test outside this epic (see Execution evidence). R23 closes QA5-B1, B2 and B3 as written: none of the 18 QA5
inputs is stored, and neither is any of 47 fresh visible variants (nesting four deep, doubling, gluing, digits,
mixed families, astral and rare marks, sentence breaks inside a quotation, a fabricated core in a sourced shell)
in any of the four flag states. Legitimate text still passes. The six accepted costs fail closed as designed, and a
bullet always falls back rather than blocking. Every earlier closed item holds. Logs are count-only.

But a fabricated employer quotation still reaches storage **with both flags off** and a judge that approves
everything, in three new ways:

1. **QA6-B1.** Characters drawn as quote marks that `isQuoteLike` does not know. Three of them are canonically
   equivalent (NFC) to marks R23 lists: U+1FFD = ´, U+1FEF = `, U+0374 = ʹ.
2. **QA6-B2.** An invisible or combining character after an in-word apostrophe (plan'​…'​is, with a zero-width
   space). Each mark becomes "trailing: closes only", so neither is active. It renders exactly like QA5-B2.
3. **QA6-B3.** S4, the layout test, reads only the one character next to each outer mark. Punctuation or a
   zero-width space there lets an unopened closer (`FAB.”“…”`) or an unclosed opener (`award:“…FAB`) through.

All three are in R23 itself, in `company-direction.ts`. B3 is a design gap: S4 is implemented as written. B1 is a
gap in the look-alike set and in normalisation. B2 is how rule e reads a mark next to a non-letter.

## Test strategy

The candidate is `c6db5e2f` (repair wave 5: Part A `4559b4aa`, Part B `7735aad0`, Part C `97c76c92`) plus the docs
commit `60fbce60`. The run branch is `epic-0012/qa-gate6`. This verifier is a separate QA session and wrote no
product code.

What I read:
- Revision 5 (R23).
- The wave-5 diff `570863a3..c6db5e2f`. Only `company-direction.ts`, its spec and the gate-5 spec changed in `src`.
- The one caller, `document-claims.ts:450-456`, and `supportedSentences` and `fallBackToFactWording`, which decide
  what a refusal costs.

How I tested:
- I probed `unsourcedQuotationIn` with about 150 fresh inputs, then pinned them in specs.
- I ran the R22 function (from `570863a3`) against R23 on 50 legitimate sentences, in a scratch copy I deleted
  afterwards, to find false positives that are new in R23.
- No row repeats a gate-5 input or a Revision 5 row (N1-N16, L1-L8, C1-C6, the fact-self rows).

Model doubles: the only one is `FakeAnthropic`. In the unit spec the judge is a plain function (`() => true`
approves everything). **Live-model behaviour is unverified. No real model API was called.**

New files:
- `apps/api/src/documents/qa-epic-0012-gate6.spec.ts` (unit, "G6"). Its `finish` helper is copied unchanged from the
  gate-4 and gate-5 specs and replays the service's order. The letter rows cite WIND and AWARD, so "analyst of the
  year" is a source in every flag state.
- `apps/api/test/qa-epic-0012-gate6.int-spec.ts` (end to end, "G6i"). It uses the gate-4 harness unchanged, with a
  fresh adversarial draft, R23 rows, headline rows and a log check on every run.

The convention is the same as gates 1 to 5:
- `it.fails` asserts required behaviour the candidate does not show. Each one is a blocker QA6-Bn below.
- I flipped every `it.fails` to `it` in scratch copies, which I deleted afterwards. All 96 fail on `AssertionError`
  and none on a setup error: unit 92 of 92 and int 4 of 4, both checked with the JSON reporter.
- "OBSERVATION" tests pin accepted costs, classes left to the judge, or the minor below.

## Execution evidence

Worktree: `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0012-qa6`. Node v24.22.1, pnpm 10.14.0.
The worktree had no `node_modules`, so I ran `pnpm install --frozen-lockfile` first. Run on 2026-11-09, one tier at
a time, with logs in `/tmp/qa6/`.

| Check | Command (cwd) | Result |
|---|---|---|
| Contracts build | `pnpm --filter @eve/contracts build` (root) | exit 0 |
| Typecheck | `pnpm typecheck` (root) | exit 0, 5/5 tasks |
| Lint | `pnpm lint` (root) | exit 0, 5/5 tasks |
| API unit, full | `pnpm test:unit` (apps/api) | exit 0: 147 files, **7426 passed, 93 expected fail** (7519). The 93 are my 92 plus M3 (G3, accepted) |
| API integration, full | `pnpm test:int` (apps/api) | exit 0: 180 files, **4961 passed, 4 expected fail** (4965). The 4 are mine |
| Web unit | `pnpm --filter @eve/web test` (root) | **exit 1** twice: 169 files, 3274 passed, 1 failed (3275). The failure is `stack-feeds-per-candidate.test.tsx:538` (SFRG:76, EPIC-0008, a `findByText` timing assertion). It is flaky: alone, that file passed 2 of 3 runs. Wave 5 changed no web file (`git diff --stat 570863a3 60fbce60 -- apps/web` is empty), and gate 5 passed 3275. Not an EPIC-0012 defect; reported as an out-of-scope flake below |
| Web build | `pnpm --filter @eve/web build` (root) | exit 0; check:public-output passed (112 text files) |
| E2E, document specs | `E2E_WEB_PORT=5301 npx playwright test tests/apply-anyway.spec.ts tests/pasted-description.epic10.spec.ts tests/simplify-eve.board.e11.spec.ts` (apps/e2e) | exit 0: 50 passed. These specs seed `tailored_document` rows; none generates documents through a model |
| G6 unit | `npx vitest run --project unit src/documents/qa-epic-0012-gate6.spec.ts` (apps/api) | 263 passed, 92 expected fail (355) |
| G6 end to end | `npx vitest run --project integration test/qa-epic-0012-gate6.int-spec.ts` (apps/api) | 15 passed, 4 expected fail (19) |
| Expected fails flipped | `it.fails` to `it`, scratch copies, JSON reporter | unit 92/92 and int 4/4 fail on `AssertionError` |
| R9 file unchanged | `git diff origin/main -- apps/api/src/career-profile/everyday-words.ts` | empty ✓ |
| Wave 5 scope | `git diff --stat 570863a3 c6db5e2f -- apps/api/src` | only `company-direction.ts`, its spec and the gate-5 spec ✓ |

## 1. R23 holes (G6 §1, G6i §2): blockers

FAB = "double revenue within the decade". Each row below is stored in **all four flag states** under a judge that
approves everything. The control rows show that R23 catches the same text when it is written without the gap.

**QA6-B1, marks R23 does not know** (G6 :171, :176; G6i :315). These are stored:
- ´…´ written as U+1FFD, ` as U+1FEF and ʹ as U+0374. Each is NFC-equivalent to a listed mark (´ U+00B4, `
  U+0060, ʹ U+02B9). They render the same, and `isQuoteLike(c.normalize("NFC"))` is true for all three.
- ˵…˶ (U+02F5/6).
- ՚…՚ (U+055A, the Armenian apostrophe).
- ߵ…ߴ (U+07F5/4, the NKo tone apostrophes).
- ᾽…᾽ (U+1FBD, the Greek koronis).

**QA6-B2, invisible or combining characters after in-word marks** (G6 :196; G6i :318). `Your plan'␣double revenue
within the decade'␣is clear.` is stored, where ␣ is any of these:
- U+200B ZWSP;
- U+200C ZWNJ;
- U+2060 word joiner;
- U+00AD soft hyphen;
- U+0301 combining acute.

The same holds with ’, and for `a'␣…'␣ goal`. Without the invisible character, the same text is caught (control).

**QA6-B3, the S4 layout test reads one character** (G6 :219, :232; G6i :321, :324). These are stored:
- `Your plan to FAB.”; the “analyst of the year” award is mine.`
- `Your plan to FAB.”“analyst of the year” is my title.`
- `Your plan to FAB!”—“analyst of the year” too.`
- `Your plan to FAB ”—“analyst of the year” too.`
- `I won the “analyst of the year” award:“…FAB.`
- `I won the “analyst of the year” award—“—FAB.`
- N3 with ZWSP: `FAB​”“​is clear`.
- N5 with ZWSP: `plan​”the“​FAB`.

End to end, `Your plan to FAB.”“wind farm financial models” is my work.` is stored with both flags off, citing only
the wind fact.

In `(Your plan to FAB.”) “Analyst of the year” is my title.`, R19 also returns null. Another check drops that
sentence end to end, so it is pinned at function level only. The spaced and glued forms R23 names (N3, N5, `award:
“FAB`) are caught (control).

OBSERVATION: `Your plan’ FAB’ is clear.` (two visible trailing marks, no opener) is not a quotation to R23. I do not
raise it: a reader does not reliably see a quotation there. Its invisible-character twin is B2.

## 2. QA5-B1, B2, B3 closed against fresh inputs (G6 §2, G6i §1, §2)

Under a judge that approves everything, none of these 47 rows is stored, in any of the four flag states:

- **Nesting and doubling:**
  - «‹“‘…’”›» (four deep);
  - ""…"";
  - "'…'";
  - 「「「…」」」;
  - ｢｢…｣｣;
  - a fabricated core in a sourced shell, and a sourced core in a fabricated shell;
  - a sourced quote then a fabricated one, and the reverse;
  - a real stored quote extended with fabricated words.
- **Gluing:**
  - glued commas;
  - glued fullwidth singles;
  - a mark after a digit (`2030'…'is`) or between digits (`5'…'5`);
  - a mark after the word I;
  - O’ before a lower-case word;
  - a name mark, 'em, '30s or 'n' as the opener against a trailing closer.
- **Families:**
  - ‹›, ⸢⸣, 〔〕, ﹝﹞ and 〖〗;
  - astral 🙶🙷;
  - ‶‷, ˝˝, ｀´, ❠❟, ʽʾ and Ꞌꞌ;
  - Pi opened and Ps closed;
  - two left marks.
- **Padding, scripts and sentences:**
  - NBSP and ideographic-space padding;
  - a Cyrillic о, fullwidth letters or a ZWSP inside a word (these fail closed);
  - a hyphen variant of a stored quote;
  - a combining mark on the opener;
  - an ellipsis inside;
  - a quotation split by a sentence break;
  - a 40-word sentence;
  - a second sentence holding the fabricated quote;
  - `i.e. “…”`.

Also:
- A cited fact's own marks around a fabricated span are read as one envelope and refused.
- Summary, bullet and skills quotes are never stored. The bullet falls back to the AWARD wording, and the resume is
  valid in all four states.
- A refusal is counted as `unsourced_quote`, with no text.

End to end with both flags off, five more rows drop only the quote sentence and reach `documents_ready`, with the
fact sentence stored: «‹“‘…’”›», a sourced shell, `2030'…'is`, 🙶…🙷 and a sentence break inside.

OBSERVATION: R19 strips edge symbols from tokens, so `“cut water use by $40 …”` or `-40%` matches the stored quote's
`40%`. The number check then drops the sentence in every flag state, so nothing wrong is stored.

## 3. False positives (G6 §3)

**Legitimate text passes.** These are fresh rows:
- can’t, we’d, it’s Acme’s, I’ve shipped O’Reilly’s, ’22–’23;
- clients' and partners', Chris' and Ross', O'Brien's, don'ts, '20s and '30s;
- D'Angelo and O'Hara, she’ll/they’d/you’re, 2020’s, ‘90s, teams’, 5 o'clock.

**Quoting the cited fact passes** in 16 shapes:
- in “…”, '…', ‘…’ and «…»;
- with the full stop inside;
- followed by a comma, an em dash, a semicolon plus it's, a bracket with a possessive, or "the firm's";
- with ’21 after it, or a possessive before it;
- with I’m after it;
- twice in one sentence, when both quotes are one fact run.

Quoting a stored quote, with "it's" later in the sentence, passes.

**A bullet never blocks.** Four fact wordings full of marks each pass as their own source (S0), and the fallback
stores them:
- ““…””;
- '…' with teams';
- o'clock twice with Hawai'i and O'ahu;
- “model ‘A’” with «B».

End to end, a letter sentence that quotes the cited fact, with I’m, team’s and I'd, is stored.

**Accepted costs.** C1 to C6 each fail closed on one fresh row. That is the design.

**QA6-M1 (minor, new in R23, not in C1 to C6).** Two in-word apostrophes without a contraction tail in one sentence
are both active, so the text between them becomes an envelope. These pass under R22 and fail under R23:
- "From 9 o'clock to 5 o'clock I modelled."
- "I built models in Hawai'i and O'ahu."
- "Thank y'all, ma'am."

The cost is one sentence or one tailored line, never a block (see the fallback rows), and the case is uncommon in a
resume or a letter. I raise it for the owner to accept as C7 or to fix with B2.

OBSERVATION (cost unchanged from R22): a possessive after a full stop ("Acme Corp.'s", "the U.S.'s") is a lone plain
mark and fails closed. This is the most likely false close in real letters. It costs one sentence.

## 4. Regressions (G6 §4, G6i §1, §3)

These pass in the full suites, unchanged:
- the gate-1 to gate-5 specs;
- `company-direction.spec.ts`, `headline.spec.ts`, `document-claims.spec.ts` and `letter-keyword-cap.spec.ts`;
- every integration spec.

The only `it.fails` left in earlier gate specs is M3. Fresh rows:
- QA3-B1 / R17: the cap trims a judged paragraph to "I ran regression suites." It drops, `paragraphsDropped` is 1,
  and the letter stays valid. End to end, `{dropped:1, paragraphsDropped:1, overCap:false}`.
- QA3-M1: a cap that leaves only a stored-quote sentence drops it.
- QA3-B2 / R20: met, surpassed, Fulfilling and "delivering on" are never stored. hitch, realm, deliverable and
  meteor are not completion words.
- QA3-B3 / R18 / R21: Apprentice, "Assistant to the …", (Placement), Trainee and "/ Analyst" are null. Senior and
  (2019–2022) print. End to end, three nulls print no headline, and Senior prints the posting title.
- R8: Spearheaded never stores, even rubber-stamped. Refused, it falls back to the fact wording.
- R10: "power bi" in lower case and Snowflake never store.
- R12, R13, R14 and R16 (〖…〗 with the judge down is a claim block, not a provider error) hold. So does QA3-M2.

A judge that approves everything, end to end, in all four flag states: the result is `documents_ready`, with one
judge call. None of these is stored or sent to the judge: «‹…›», Power BI, "14 junior", ““…”” 〖…〗 in a bullet,
〖…〗 in the letter, and "surpassing it". `unsourced_quote` is at least 3. With the judge down (529) or refusing, at
both flag extremes, the resume is fact wording only.

QA2-B1..B8 and R8..R22 are covered by the G2 to G5 specs, which pass unchanged in the full run.

## 5. Logs

End to end, I captured every `Logger` call in every G6i run. That covers:
- all four flag states with a judge that approves everything;
- judge 529 and refusing, at both flag extremes;
- ten R23 runs, including the four blocker runs;
- three headline runs.

I searched each line for 32 fixture strings:
- posting tools, the employer, the posting title and "Trainee";
- the quotes, and line and fact text;
- the contact's name and e-mail;
- «, 〖, ´, U+1FFD, U+200B and ”“, both raw and escaped.

**None found.** Every `documents.*` field matches number / boolean / null / `{reason: count}`. In the unit spec,
`hardFailCounts` keys are reason codes and its values are numbers. **No log line carries line text.**

## Blockers and repair handoff

All three are in R23 (`company-direction.ts`), which ships with both flags off. The judge never sees the posting,
so this code is the only provenance check.

To reproduce, in apps/api:
- `npx vitest run --project unit src/documents/qa-epic-0012-gate6.spec.ts --reporter=verbose`
- `npx vitest run --project integration test/qa-epic-0012-gate6.int-spec.ts`

When a fix lands, flip its `it.fails` to `it`.

- **BLOCKER[backend-engineer]: QA6-B1, quote-drawn characters R23 does not recognise.**
  - Specs: G6 :171 (3 rows), :176 (7 rows × 4 states); G6i :315.
  - Code: `company-direction.ts:182-186` (`isQuoteLike`) tests the raw code point against `QUOTE_LOOK_ALIKES`
    (`:157-167`) and Pi/Pf/Ps/Pe. Nothing normalises first.
  - Failing input: `Your plan to ´double revenue within the decade´ is clear.` with U+1FFD, stored with both flags
    off. Also U+1FEF, U+0374, ˵˶, ՚, ߵߴ and ᾽.
  - Possible fix:
    - Run `isQuoteLike` on the NFC form of each code point; NFKC adds nothing for these.
    - Add U+02F5, U+02F6, U+055A, U+07F4, U+07F5, U+1FBD, U+1FBF, U+1FFE, U+1FEF, U+1FFD and U+0374 to the
      look-alikes.
    - Better: treat every Sk and Lm character that is not a letter in a word as quote-like, which closes the class.
  - Likelihood from an English-language model is low, but R23 promised "every family".
- **BLOCKER[backend-engineer]: QA6-B2, an invisible or combining character after an in-word mark.**
  - Specs: G6 :196 (7 rows × 4 states); G6i :318.
  - Code: rule d (`company-direction.ts:326-337`) needs a word character on both sides. With U+200B (or U+200C,
    U+2060, U+00AD, U+0301) after the mark, rule e (`:339-343`) makes it a closer only. Two closers with no opener
    are not active (`activePositions`, `:368-379`), so S1 passes at `:208`.
  - Failing input: `Your plan'​double revenue within the decade'​is clear.` is stored with both flags off.
  - Possible fix:
    - Drop Cf characters, and Mn characters that follow a mark, before `quoteMarksOf` and the layout test.
    - Or read "W after" past any Cf or Mn run.
- **BLOCKER[architect], then backend-engineer: QA6-B3, S4 reads only the character next to each outer mark.**
  - Specs: G6 :219 (8 rows × 4 states), :232; G6i :321, :324.
  - Code: `company-direction.ts:216-226` implements S4 as R23 wrote it. It checks only "W before the first mark",
    "whitespace after the first mark", "W after the last mark" and "whitespace before the last mark".
  - What escapes:
    - an unopened closer after punctuation or a space whose next character is not whitespace (`FAB.”“`, `FAB.”;`,
      `FAB ”—“`);
    - an unclosed opener whose neighbours are punctuation (`:“…FAB`, `—“—FAB`);
    - either case with a ZWSP.
  - Failing input: `Your plan to double revenue within the decade.”“wind farm financial models” is my work.` is
    stored with both flags off. The envelope is a sourced run, so S3 passes, and FAB lies outside the region.
  - Possible fix, both structural:
    - Fail closed when any word character lies before the first active mark and that mark can only close, or lies
      after the last active mark and that mark can only open. Read the role, not the neighbour.
    - Or require the first active mark to be an opener in its family and the last a closer, and fail closed
      otherwise. Skip Cf and Mn characters when reading neighbours.

Likelihood ranking for the owner: B3 (`.”` followed directly by a mark or punctuation is ordinary typography) > B2
> B1.

**Minor QA6-M1** (owner decision, not a blocker): two in-word non-tail apostrophes in one sentence now fail closed
(o'clock twice, Hawai'i and O'ahu, y'all and ma'am). Accept it as C7, or relax it once B2 is fixed.

QA3-M3 stays accepted.

**Out of scope, for the lead:** web test `apps/web/src/app/__tests__/stack-feeds-per-candidate.test.tsx:538` (SFRG:76) is flaky. It failed in 2 of 2 full web runs and 1 of 3 single-file runs. No web code changed in waves 4 or 5. It belongs to EPIC-0008, not this gate.

## Risk areas

- R23 replaced pairing with an envelope, and the envelope holds. Every fresh nesting, doubling and gluing row is
  refused. What remains is at the edges:
  - which characters count as marks (B1);
  - which characters count as letters or neighbours (B2);
  - which neighbours S4 reads (B3).
- One rule would close B2 and B3 together, and largely B1. Normalise first (NFC, drop Cf), then fail closed when any
  word lies outside [first active, last active] on the side the outer mark faces.
- The judge is still the last line for everything design 2.3 lists. Bridges and direction stay off.

## Coverage gaps

These are not covered:
- Real-model prompt adherence and judge answers (owned by `live-check.md`).
- Document generation through a model in e2e: the e2e specs seed `tailored_document` rows instead.
- No UI changed in wave 5.

## Regression safety net

The specs that guard this behaviour:
- Unit:
  - `qa-epic-0012-gate6.spec.ts`;
  - the gate-5, gate-4, gate-3 and gate-2 specs;
  - `qa-epic-0012-truth-guard.spec.ts`;
  - `company-direction.spec.ts`, `headline.spec.ts`, `document-claims.spec.ts` and `letter-keyword-cap.spec.ts`.
- Integration:
  - `qa-epic-0012-gate6.int-spec.ts`;
  - the gate-2 to gate-5 and truth-guard integration specs;
  - `documents.int-spec.ts`.
- The e2e document specs.

## Definition of done

Not met: three product blockers are open (QA6-B1, B2, B3), all with both flags off. Every automated tier is green except the out-of-scope web flake.
Live-model behaviour is unverified. QA verification is not approval to merge or deploy.

## TL;DR

Candidate c6db5e2f (+ 60fbce60) on `epic-0012/qa-gate6`. Tiers were run one at a time. All are green except one flaky EPIC-0008 web test:

| Tier | Result |
|---|---|
| Static (contracts build, typecheck, lint) | green |
| API unit | 7426 passed + 93 expected fail (147 files) |
| API integration | 4961 passed + 4 expected fail (180 files) |
| Web unit | 3274 passed, 1 failed: a flaky EPIC-0008 test (SFRG:76), outside this epic |
| Web build | green |
| E2E document specs | 50/50 |

R23 holds:
- The QA5 blockers are closed against 47 fresh visible variants.
- Legitimate text and fact fallbacks pass, and C1 to C6 fail closed as accepted.
- Every earlier closed item still holds.
- Logs are count-only.

**NOT VERIFIED.** Three R23 blockers, all with both flags off and a judge that approves everything:
- QA6-B1: quote-drawn characters outside the set, including the NFC twins of listed marks (U+1FFD ´, U+1FEF `,
  U+0374 ʹ).
- QA6-B2: a zero-width or combining character after each in-word mark (plan'​…'​is) turns both into closers that
  are never active.
- QA6-B3: S4 reads only the adjacent character, so `FAB.”“sourced”` or `award:“…FAB` stores FAB outside the envelope.

There is one minor, QA6-M1: two in-word apostrophes (o'clock twice) now fail closed.
