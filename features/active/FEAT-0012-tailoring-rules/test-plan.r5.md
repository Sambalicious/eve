# EPIC-0012 Tailoring rules: QA gate 5 (after owner-approved repair wave 4: R21, R22)

Verdict: **NOT VERIFIED.** Every automated tier is green. R21 (headline) holds: in about 140 fresh inputs, no
profile title the Candidate did not hold printed. That covers extra words, bracket and separated qualifiers,
relation phrases, multi-title entries, step-ups and approved alternates. Real whole-title matches still print. The
fixes for QA4-B1, QA4-B2 and QA4-B3 hold against fresh variants, as do all earlier closed items. But R22 (quote
marks) still lets a fabricated employer quotation through in three new ways, **with both flags off** and a judge
that approves everything:

1. A doubled or nested quotation (““…””, «“…”», "“…”").
2. A single-quoted span glued to the words on both sides (plan'…'is), or opened right after a one-letter word.
3. Quote marks outside R22's closed list (｢…｣, ❝…❞, 《…》 and others).

QA5-B1 is the serious one: R22's own stated cost for nesting ("read as the outer text, usually unsourced") is wrong.

## Test strategy

Candidate: `570863a3` (repair wave 4: R22 `e56bc06f`, R21 `a04f82eb`) plus docs commit `b59dc95e`. Run branch
`epic-0012/qa-gate5`. This verifier is a separate QA session and wrote no product code. I read Revision 4 and the
wave-4 diff (`6ebddaa5..570863a3`: only `headline.ts`, `company-direction.ts` and their specs changed in `src`). I
probed both functions with about 200 fresh inputs, then pinned them in specs. No row repeats a gate-4 input. The
only model double is `FakeAnthropic`. In the unit spec the judge is a plain function (`() => true` approves
everything). **Live-model behaviour is unverified. No real model API was called.**

New files:
- `apps/api/src/documents/qa-epic-0012-gate5.spec.ts` (unit, "G5"). Its `finish` helper is copied unchanged from the
  gate-4 spec and runs the steps in the service's order.
- `apps/api/test/qa-epic-0012-gate5.int-spec.ts` (end to end, "G5i"). It uses the gate-4 harness unchanged, with a
  fresh adversarial draft, headline rows, R22 rows and a log check on every run.

Convention, as in gates 1 to 4: `it.fails` asserts required behaviour the candidate does not show, and each one is a
blocker QA5-Bn below. I flipped every `it.fails` to `it` in scratch copies (deleted afterwards). All 72 fail on
`AssertionError`, none on a setup error: unit 69 of 69 (checked with the JSON reporter), int 3 of 3. "OBSERVATION"
tests pin accepted costs or classes left to the judge.

## Execution evidence

Worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0012-qa5`. Node v24.22.1, pnpm 10.14.0,
`pnpm install --frozen-lockfile` first (the worktree had no `node_modules`). Run on 2026-11-09, one tier at a
time, logs in `/tmp/qa5/`.

| Check | Command (cwd) | Result |
|---|---|---|
| Contracts build | `pnpm --filter @eve/contracts build` (root) | exit 0 |
| Typecheck | `pnpm typecheck` (root) | exit 0, 5/5 tasks |
| Lint | `pnpm lint` (root) | exit 0, 5/5 tasks |
| API unit, full | `pnpm test:unit` (apps/api) | exit 0: 146 files, **6948 passed, 70 expected fail** (7018). The 70 are my 69 plus M3 (G3, accepted) |
| API integration, full | `pnpm test:int` (apps/api) | exit 0: 179 files, **4943 passed, 3 expected fail** (4946). The 3 are mine |
| Web unit | `pnpm --filter @eve/web test` (root) | exit 0: 169 files, 3275 tests |
| Web build | `pnpm --filter @eve/web build` (root) | exit 0; check:public-output passed (112 text files) |
| E2E, document specs | `E2E_WEB_PORT=5301 npx playwright test tests/apply-anyway.spec.ts tests/pasted-description.epic10.spec.ts tests/simplify-eve.board.e11.spec.ts` (apps/e2e) | exit 0: 50 passed. These specs seed `tailored_document` rows; none generates documents through a model |
| G5 unit | `npx vitest run --project unit src/documents/qa-epic-0012-gate5.spec.ts` (apps/api) | 239 passed, 69 expected fail (308) |
| G5 end to end | `npx vitest run --project integration test/qa-epic-0012-gate5.int-spec.ts` (apps/api) | 17 passed, 3 expected fail (20) |
| G4 / G3 unit after wave 4 | the same command on the gate-4 and gate-3 specs | G4 186 passed, no `it.fails`; G3 273 passed + 1 expected fail (M3) |
| Expected fails flipped | `it.fails` to `it`, scratch copies | unit 69/69 and int 3/3 fail on `AssertionError` |
| R9 file unchanged | `git diff origin/main -- apps/api/src/career-profile/everyday-words.ts` | empty ✓ |
| Wave 4 scope | `git diff --stat 6ebddaa5 570863a3 -- apps/api/src` minus headline, company-direction and qa specs | empty ✓ (no prompt, flag, service or claims change) |

## 1. R21 headline (QA4-B1, QA4-B2), fresh inputs (G5 §1, G5i §2)

| Class | Fresh inputs (posting "Product Manager" unless named) | Result |
|---|---|---|
| Extra word | Payments, Shadow, Student, Former … | null ✓ |
| Bracket qualifier | (Acting), (contract), (Volunteer), fullwidth （Intern）, {Intern}, <Trainee>, (2020) (Intern) | null ✓ |
| Separated qualifier | — Trainee, · Intern, : Placement, ~ Intern, /Intern, ｜Intern, tab, — Intern 2021, (Jan 2020 – present) – Intern, 2020, Apprentice | null ✓ |
| Relation phrase | to be, in Training, -in-waiting, "Executive Assistant for the …", "Analyst under the …", "Secretary to the …", "Coordinator supporting …" | null ✓ |
| Multi-title entry | Intern → PM, PM (Intern) → PM, Analyst; PM, Lead/PM, PM & Product Owner | null ✓ |
| Step up in front | Associate, Senior Associate, Lead Associate, Trainee, Deputy, Junior, Jr. | null ✓ |
| Other titles | Vice/Assistant Principal, Head of Tax Elect / -designate, Ex-Head of Tax, Model UN Head of Tax, Team Lead for "Lead", Senior Engineer Intern | null ✓ |
| Whole matches | PRODUCT MANAGER, product-manager, "Product  Manager.", "Product Manager;", ProductManager, Product Managers, Sr., Staff, Principal, Lead Senior, (2019 – 2021), , 2019–2021, III, (Jan 2020 – present), \| 2020, until 2021, (2020 to date), — 2021, Senior … (2019–2021) | print ✓ |
| "junior" | Junior/Jr Data Engineer for "Data Engineer" null; "Jr Data Engineer" prints "Junior Data Engineer" for that posting | ✓ as R21 decided |
| Several entries | ["Intern", "Product Manager"] prints; ["Product Owner", "Engineering Manager"] null (never combine) | ✓ |
| Approved alternates | "Senior Product Manager" prints; "… Intern", "Associate …", "Analyst / …", "Junior …" null; "Head of Sales & Marketing" approved prints the two-segment posting title, unapproved null | ✓ |
| Log count | `missing` 2 for "Platform Analyst", 1 for "Product Analyst", 0 when printed; end to end `documents.headline_unsupported` carries only `{event, applicationId, missing: 2}` | ✓ |

I found no path where a title the Candidate never held prints. Separators `TITLE_SEGMENT_BREAK` does not know (`:`,
`·`, `~`, `{}`, `<>`, a tab) keep the qualifier inside the one segment, and the whole match then refuses it.
Hyphen joins in `normaliseForAts` ("-in-waiting", "Ex-Head") leave an extra token, so they fail too.

OBSERVATIONS (accepted R21 costs or harmless, pinned in G5 §1):
- These all fail closed: "for Payments", ", Payments", "@ Acme", "(part time)", "(4 months)", "to date" (the
  trailing trim has no `to`), "from Jan 2020 to Mar 2021", and "PM / Senior PM". The last two are the false closes
  most likely to cost a real user a headline. No wrong title results.
- A qualifier entry ("Product Manager (Intern)") reports `missing: 0`, so `documents.headline_unsupported` stays
  silent when the headline is refused for a qualifier. This is the R21 design (missing is counted per segment).
- A period word in brackets ("(May)", "(now)") is dropped as a period segment. It states no title, so this is
  harmless.
- Not a wave-4 item: a posting title written "Jr. Engineer" or "Sr. Engineer" never prints, because
  `letterName` (SEC-410) refuses it. This fails closed.

## 2. R22 quotation marks (QA4-B3), fresh inputs (G5 §2, G5i §3)

Under a judge that approves everything, these are never stored in any of the four flag states (28 rows × 4):
‚…‘, ‛…’, ’…‘, '…’, “…', ′…′, ´…´, ＇…＇, ʼ…ʼ, ʻ…ʻ, backticks, ‟…”, 〝…〟, 『…』, ﹁…﹂, ＂…＂, ''…''. Also never stored: an
opener after an em dash, an ellipsis, a slash or a colon at sentence end; spans holding "teams'" or "decade's"; a
full stop inside the mark; a sourced span before an unsourced one; an unbalanced ‘; three paired marks; and
'Twas…' closed. Quotes in resume summary, bullet and skills lines (‚…‘, 『…』, ′…′) are never stored. They are
counted as `unsourced_quote` with no text. End to end with both flags off, ‚…‘, ’…‘ and '…teams'…' drop only the
quote sentence and reach `documents_ready`.

Legitimate text passes: We'll, they're, I'd, ma'am, y'all, McDonald's, Jones', James’, ’80s, '09, ’19,
rock’n’roll, isn’t/team’s, O’Neill, couldn't've and 5'. A cited fact's own quotation passes in ‛…’, 『…』, 〝…〞,
‚…‘ and ’…’, and a bullet quoting it in ‚…‘ is stored. With direction on, a stored quote is a source in „…”, ”…”
and »…«. The “…” control is stored end to end.

OBSERVATIONS (accepted R22 costs): rock 'n' roll, a quote plus a later plural possessive in one sentence, and a
left-mark contraction (I‘m) all fail closed. A stored quote in »…« passes R19 but is not stripped, so its "40%" is a
claim and the sentence drops. An unclosed mark before 'tis, 'cause or '20 is read as an elision. No closing mark
means nothing is quoted, so this is not a defect.

## 3. Regressions (G5 §3, §4, G5i §1)

These all pass in the full suites: gate-1 to gate-4 specs, `company-direction.spec.ts` and `headline.spec.ts`. The
only `it.fails` left in earlier gate specs is M3. Fresh rows:
- QA3-B1 / R17: the cap trims a judged paragraph to "I ran regression suites." That paragraph is dropped,
  `paragraphsDropped` is 1, and the letter stays valid. End to end, `{dropped:1, paragraphsDropped:1, overCap:false}`.
- QA3-M1: the cap leaves a bare stored-quote sentence, and it drops.
- QA3-B2 / R20: reached, realised, fulfilled, exceeded and "Accomplishing" are never stored. Reachable, meetup,
  deliverables, completeness and achiever are not completion words.
- QA3-B3 classes: PA to, reporting to, "Intern 2024", Acting: all null.
- R8: Directed, Owned and Drove fall back to fact wording when refused.
- R10: SnowFlake and workiva are refused.
- R12: titles never combine.
- R13, R14, R15: hold.
- R16: judge down plus a ‚…‘ paragraph gives a claim block, not a provider error.
- QA3-M2: holds.

A judge that approves everything, end to end, in all four flag states: the result is `documents_ready`. None of
‚…‘, Tableau, "11 junior", gap, 『…』 or "reaching it" is stored or sent to the judge, and there is one judge call.
With the judge down (529) or refusing, with flags off and with flags on, the resume is fact wording only.

QA2-B1..B8 and R8..R20 are covered by the G2, G3 and G4 specs, which pass unchanged in the full run.

OBSERVATION (judge only, design 2.3): "as an energy analyst" is not the posting's role noun, so code does not stop
it, and a judge that approves everything stores it.

## 4. Logs

End to end, I captured every `Logger` call in every G5i run. That covers all four flag states with a judge that
approves everything, judge 529 and refusing at both flag extremes, and eight headline runs. I searched each line
for 24 fixture strings: posting tools, the employer, the posting title, "Trainee", the quotes, line and fact text,
the contact's name and e-mail, and ‚ and 『 both raw and escaped. **None found.** Every `documents.*` field matches
the pattern number / boolean / null / `{reason: count}`. **No log line carries line text.**

## Blockers and repair handoff

All three are in `company-direction.ts`, in R19 (`unsourced_quote`), which ships with both flags off. The judge
never sees the posting, so this code is the only provenance check. To reproduce: `cd apps/api && npx vitest run
--project unit src/documents/qa-epic-0012-gate5.spec.ts --reporter=verbose` and `npx vitest run --project
integration test/qa-epic-0012-gate5.int-spec.ts`. When a fix lands, flip its `it.fails` to `it`.

- **BLOCKER[architect], then backend-engineer: QA5-B1, doubled or nested paired marks hide the quotation.**
  - Specs: G5 §2 "QA5-B1" (5 rows × 4 states, plus 1 row) and G5i "QA5-B1".
  - Code: `company-direction.ts:217-224` pairs paired marks strictly in order (1-2, 3-4), and `:169` skips empty
    spans. In `Your plan to ““double revenue within the decade”” is clear.` marks 1-2 and 3-4 are both empty, so the
    fabricated text between marks 2 and 3 is never checked. It is stored with both flags off (confirmed end to end).
  - Same for «“…”», "“…”", “ “…” ” and „„…““.
  - Filler variant: `I won the “analyst of the year “double revenue within the decade” award” too.` Marks 1-2 and 3-4
    hold runs of the cited fact, so it passes.
  - R22 assumed a nested quotation is read as the outer text. It is not.
  - Possible fix: fail closed (return the sentence) when the text between any two consecutive paired marks is empty
    or whitespace. Or check every inter-mark gap that holds a word, which is the conservative superset.
- **BLOCKER[backend-engineer]: QA5-B2, single marks touching letters on both sides are skipped.**
  - Specs: G5 §2 "QA5-B2" (4 rows × 4 states) and G5i "QA5-B2".
  - Code: `company-direction.ts:274-277` classifies a mark between two letters that is not a contraction as a soft
    opener, and `:254-257` ignores a soft opener that nothing closes. In `Your plan'double revenue within the
    decade'is clear.` both marks are soft openers, so no span is read. The same holds for ’…’is.
  - `:289` treats any mark after a one-letter word as an apostrophe, so `Your plan is a'double revenue within the
    decade' goal.` and `l’double …’` are skipped as well.
  - All are stored with both flags off.
  - Possible fix: a soft opener may close an earlier opener or soft opener, and two unpaired soft openers in one
    sentence fail closed. Limit the one-letter rule to the known elision prefixes (l, d, o, n) followed by a capital
    or a vowel, or fail closed when a later closer exists.
- **BLOCKER[backend-engineer]: QA5-B3, quote marks outside R22's closed list are not marks.**
  - Specs: G5 §2 "QA5-B3" (8 rows × 4 states) and G5i "QA5-B3".
  - Code: `company-direction.ts:180` (`PAIRED_MARKS`). These are all stored with both flags off: ｢…｣ (the halfwidth
    form of 「」, which gate 4 named), ❝…❞, ❛…❜, 〈…〉, 《…》, ˮ…ˮ, 〃…〃 and ⹂…⹂.
  - Possible fix: NFKC-normalise before matching (｢ becomes 「), and treat every `\p{Pi}`/`\p{Pf}` character plus
    ❝❞❛❜❮❯〈〉《》ˮ〃 as a paired mark.
  - Likelihood from an English-language model is low except for ｢｣ in pasted CJK text, but R22 promised every family.

Likelihood ranking for the owner: B1 (doubled quotes are a plausible model or autocorrect artifact) > B2 > B3.

No minors this gate. QA3-M3 stays accepted.

## Risk areas

- R22 is still a character-class rule, and B1 to B3 are its edges. A structural rule would close the class: fail
  closed on any sentence holding a quote-like character that does not reduce to a clean set of sourced spans.
- Under a judge that approves everything, the judge is still the last line for everything design 2.3 lists. Bridges
  and direction stay off until the live judge refuses them.
- The R21 false closes (date ranges with "to", "PM / Senior PM", "for <team>") cost headlines, never truth.

## Coverage gaps

These are not covered:
- Real-model prompt adherence and judge answers (owned by `live-check.md`).
- A visual review of the headline.
- Document generation through a model in e2e: the e2e specs seed `tailored_document` rows instead.

No UI changed in wave 4.

## Regression safety net

The specs that guard this behaviour:
- Unit: `qa-epic-0012-gate5.spec.ts`, `qa-epic-0012-gate4.spec.ts`, `qa-epic-0012-gate3.spec.ts`,
  `qa-epic-0012-gate2.spec.ts`, `qa-epic-0012-truth-guard.spec.ts`, `company-direction.spec.ts`, `headline.spec.ts`,
  `document-claims.spec.ts` and `letter-keyword-cap.spec.ts`.
- Integration: `qa-epic-0012-gate5.int-spec.ts`, the gate-2, 3 and 4 and truth-guard integration specs, and
  `documents.int-spec.ts`.
- The e2e document specs.

## Definition of done

Not met: three product blockers are open (QA5-B1, B2, B3), all with both flags off. Every automated tier is green.
Live-model behaviour is unverified. QA verification is not approval to merge or deploy.

## TL;DR

Candidate 570863a3 (+ b59dc95e) on `epic-0012/qa-gate5`. All tiers are green, run one at a time:

| Tier | Result |
|---|---|
| Static (contracts build, typecheck, lint) | green |
| API unit | 6948 passed + 70 expected fail (146 files) |
| API integration | 4943 passed + 3 expected fail (179 files) |
| Web unit | 3275 passed |
| Web build | green |
| E2E document specs | 50/50 |

R21 holds: no title the Candidate never held prints, whole matches still print, approved alternates and the log
count behave as designed. QA4-B1, B2 and B3 are closed against fresh variants. The earlier closed items still hold.
Logs are count-only.

**NOT VERIFIED.** Three R22 blockers, all with both flags off and a judge that approves everything:
- QA5-B1: a doubled or nested quotation ““…”” / «“…”» pairs into empty spans, and the fabricated text is stored.
- QA5-B2: plan'…'is (marks glued to letters) or a'…' (after a one-letter word) is never read as a quotation.
- QA5-B3: ｢…｣, ❝…❞, 《…》 and other marks outside the closed list are not quote marks to R22.
