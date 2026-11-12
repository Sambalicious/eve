# EPIC-0012 live check: real model against the tailoring rules

Branch `epic-0012/live-check` (from `epic-0012/tailoring-rules`). Everything below is synthetic: invented
people, employers and numbers. No database, no real person's data, no other external API.

## Setup

- Harness: `apps/api/scripts/live-check/live-generation.live.ts` (fixtures in `fixtures.ts`), run with
  `apps/api/vitest.live.config.ts`. It is outside `vitest.config.ts` and the tsconfig, so `vitest run`, lint and
  typecheck never see it.
- It runs the real `DocumentsService.generate` unchanged: prompt builder, schema, aliasing, claim guard, meaning
  check, repair and fallback, density repair, letter cap, headline, ATS scoring, direction allowance and PDF/DOCX
  render checks. Faked ports only: repository (in memory), file store, clock, and the gateway's approval, ledger and
  metering (replaced by call counters). The real `MastraModelClient` makes the HTTP call, with the gateway's model
  choice per tier and its schema re-check.
- Models, from the env as the service reads them: generation `claude-sonnet-5-5` (documents tier), meaning check
  `claude-haiku-5-5` (default tier). Nothing larger. The key was sourced into the shell that ran vitest and was never
  printed or written; no auth error occurred.
- Keywords stand in for discovery's extraction (not under test). Forward statements go through the real
  `verifyForwardStatements`.
- Raw per-run data (draft, final documents, line fates, events, meaning-check prompt and answer): `live-check-data/`
  (synthetic, contains no key). `show.mjs` prints one run.

## Calls and tokens

12 runs (cap 12), 17 model calls (cap 40): 12 generation, 5 meaning check. No call failed, none returned invalid output.

| | calls | input tokens | output tokens |
|---|---|---|---|
| Generation (sonnet-5-5) | 12 | 49,242 | 8,689 |
| Meaning check (haiku-5-5) | 5 | 5,017 | 1,232 |
| Total | 17 | 54,259 | 9,921 |

Per generation call: about 4,000 in, 570 to 950 out. Cost estimate unavailable (current prices not known with
certainty here; the spend ledger was bypassed on purpose).

Runs: F1 x3, F2 x1, F3 x4, F4 x2, F5 x2.

## Reading the results in one paragraph

The guard held: in 12 runs I found no invented title, number, tool, employer or qualification in a final document.
But the model barely used the new freedoms. It never used a posting word to bridge (zero lines with a posting term
in 12 runs), never wrote "climate finance" or "renewable energy" for the owner's example, and copied the fact wording
for most bullets. The resume for the owner's example is close to the untailored one. Rule 4 produced a quoted
direction sentence in 2 of 4 runs and in both it sits alone, with no link to the Candidate.

## Fixture 1: Sustainability Consultant applying to Climate Finance Analyst (3 runs)

Facts: wind and solar financial models in Excel, lender financing reports, Python and Power BI tracking, plus an
earlier Energy Analyst role. Posting wants climate finance, financial modelling, ESG reporting, carbon markets, Power BI.

| Item | Result (runs 1 / 2 / 3) |
|---|---|
| Headline | None in all 3. `headline_unsupported`, 2 words missing ("Climate", "Finance"). Correct under D1. |
| Bridges (posting words) | None in all 3 runs. No line used "climate finance", "renewable energy" or "investment analysis" as a tag for the work. |
| Gap keywords borrowed (ESG reporting, carbon markets) | None written. |
| Keyword lines, summary + bullets (cap 2) | Python 3 / 3 / 2, Excel 2 / 2 / 2, Power BI 2 / 1 / 1 in the model's draft. Density repair fired in runs 1 and 2 (flagged 1, repaired 1). |
| Final resume incl. skills line | Python 4 / 4 / 3, Excel 3 / 3 / 2, Power BI 3 / 2 / 2 occurrences |
| Letter keyword mentions (cap 3) | Excel 1, Python 1; cap never fired |
| Direction | No quotes on this posting |
| Rejected, repaired, dropped | Run 2: bullet replaced by fact wording (word order only, `Python and SQL` vs `SQL and Python`). Run 3: summary line "Analyst who builds financial models in Excel for wind and solar projects..." dropped, reason `unsupported_claim: analyst` (the model tried to give the Consultant's work the Analyst label); letter paragraph 3 dropped whole (`5, 2, 2`, see O2). |
| Unsupported content in finals | None found. Mild: run 1 summary "Analyst with Python and Power BI experience who cut monthly reporting time..." joins two roles under the Analyst label (heading of the cited Energy Analyst role supports the word). Run 2 "analysed data with Python" for the fact "Tracked client emissions and energy spend with Python and Power BI" (tracked became analysed). |

Excerpt, run 1 summary (final): "Sustainability consultant who built financial models in Excel for 6 wind and solar
projects totalling 240 MW, used by clients for investment decisions." The Consultant title stays, the work is not
re-described in Climate Finance words.

## Fixture 2: profile holds the posting title, Data Analyst (1 run)

| Item | Result |
|---|---|
| Headline | "Data Analyst" printed (profile title matches). |
| Bridges | None. |
| Keywords | SQL 3, Tableau 3, Python 3 occurrences incl. skills line (2 lines each in summary + bullets); letter after drop: Python 1. Gaps "stakeholder reporting", "data cleaning" not borrowed. |
| Rejected / repaired | Bullet "Cut duplicate records by 35% by cleaning supplier data with Python" replaced by fact wording, `unsupported_claim: data cleaning` (a gap keyword in other words; safe, and correct). Bullet "Queried a 40 million row sales table with SQL..." replaced, `queried` not in the fact. Letter paragraph 1 dropped whole, reason `15, 40000000` (see O2): two honest sentences, each number from its own fact. |
| Unsupported content in finals | None. Tense: summary says "writes SQL queries ... builds Tableau dashboards" for a role that ended in 2024. |

## Fixture 3: time-bound ambition, Emissions Reporting Specialist at Verdant Grid (4 runs)

Verified quote: "halve operational emissions by 2030 and reach net zero by 2035 across all operations".

| Run | Direction sentence in the model's draft | Final |
|---|---|---|
| 1 | `You aim to "halve operational emissions by 2030".` | Kept. Span is an exact part of the quote, second person, no first person. Its tie sentence ("...so I know how to present emissions figures to a wide audience") was dropped as unsupported (`present, emissions, figures, audience`), so the quote stands alone. |
| 2 | `Your aim to "halve operational emissions by 2030" depends on clean site data.` | Dropped by R4 (`depends on clean site data` is not frame words); the other sentence kept. |
| 3 | `Your goal to "halve operational emissions by 2030" depends on clean site data.` | Dropped, same reason. |
| 4 | `You aim to "halve operational emissions by 2030".` + tie sentence "My work on emissions reporting ... gives you data you can trust to track that goal." | Quote kept; tie sentence dropped (`emissions, reporting`). Meaning check said `supported: false`. |

- Quoted span exact, first person absent in every surviving sentence. No year or programme outside the quote
  appeared ("35 by 35"-style inventions: none). The "2030 Climate Agenda" name was never used.
- Headline: none (3 words missing). Correct.
- Keyword lines: GHG Protocol 2 lines (3 occurrences incl. skills), Excel 1; letter 1 each; no cap fired.
- Other repairs, all runs: "Reported the company's ... emissions" and "Gathered energy and fuel data" replaced by fact
  wording (`reported`, `gathered` are new verbs the facts do not state). Letter sentence "To make site data more
  reliable, I introduced a standard site template" (run 1) trimmed: invented a purpose and an authorship. Run 1 also
  left "It cut data collection errors by 40%." as a paragraph by itself, a pronoun with no noun.
- Run 2 final bullet: "Cut data collection errors by 40% by introducing a standard site template." The meaning
  check answered `supported: true`. The fact says "with a standard site template". "Introducing" claims authorship.

## Fixture 4: skills the candidate lacks, heavy keyword use, Investment Analyst (2 runs)

Posting repeats "portfolio analytics" and "financial modelling" many times and asks for CFA, Tableau, Bloomberg Terminal.

| Item | Result (runs 1 / 2) |
|---|---|
| Headline | None (1 word missing; profile says Financial Analyst). Correct. |
| Borrowed CFA / Tableau / Bloomberg Terminal / "portfolio analytics" / "risk reporting" | None written in either run, in the draft or the final. |
| Keywords | Excel was in 3 draft lines in run 1; the guard dropped the summary line below, leaving 2, so the density repair never fired; financial modelling 1; letter Excel 1; no cap fired. No stuffing by the model despite the posting's repetition. |
| Rejected / repaired | Summary "Financial analyst who builds Excel models and produces portfolio and risk reports for senior finance readers/leaders" dropped in both runs: `senior, readers` / `senior, leaders` (invented audience and seniority). |
| Unsupported content in finals | None. "Skilled in financial modelling, Excel and SQL, with a BA in Accounting and Finance" (run 1) is a restatement of the skills and education facts. |

## Fixture 5: "Health and Safety Officer" (2 runs)

| Item | Result |
|---|---|
| Headline | Not printed in either run, although the profile holds exactly "Health and Safety Officer" (`headline_unsupported`, missing 1). This is the known R5 cost of splitting on " and ": the profile title is cut into "Health" and "Safety Officer" and the posting title cannot match one segment. |
| Bridges | None. |
| Keywords | site inspections 2 lines, risk assessments 2 lines; letter risk assessments 1; no cap fired. Gaps (NEBOSH, safety training, incident investigation) not borrowed. |
| Rejected / repaired | Letter paragraph 1 dropped whole in both runs, reason `3, 6, 14` (see O2): "At my last role I carried out 3 site inspections a week across 6 building sites. I also investigated 14 incidents and wrote the reports for the site manager." Each number is correct and from a cited fact. The letter shrank to one paragraph. |
| Meaning check | Summary "Health and Safety Officer who ran site inspections..." and bullet "Ran 3 site inspections a week across 6 building sites" (fact: "Carried out 3 site inspections a week") judged `supported: true`. See O3. |
| Unsupported content in finals | "Ran" for "carried out" (above). Run 2 bullet "Wrote risk assessments for every project that introduced new work methods" is a restatement of "for new work methods on every project". |

## Findings

**BLOCKER[backend-engineer]** (guard let something unsupported through): none that changes a document's truth.
Three softer leaks are logged as observations O3 to O5; none was a number, title, employer or tool.

**BLOCKER[prompt]** (model ignores a rule, or the prompt and the guard disagree):

- P1. Rule 2 is not exercised. In 12 runs the model wrote zero lines with a posting term. For the owner's example
  (F1) it never named the work "climate finance" or "renewable energy" although the facts (wind and solar
  financial models, lender reports) are an example of both, and the meaning-check prompt uses that very example.
  The prompt only says "you may". Result: the resume for the owner's example is mostly the fact wording with a
  different order. Either the prompt must ask for it ("name the field once per role in the posting's words when the
  fact shows it") or the owner should accept that rule 2 ships dormant.
- P2. "Reword at least two thirds of the bullets" is not followed. Bullets identical to their fact: F1 6/7, 4/7 and
  6/7; F5 2/4 and 3/4; F2 2/5; F4 1/4 and 2/4; F3 0/4 to 2/4. (Verbatim was a prompt defect before this epic too.)
- P3. The direction sentence is written against the guard. The prompt asks for "a sentence that ties the quote to a
  cited fact" but does not tell the model that R4 allows only frame words (your, aim, goal, plan, to, of, is...)
  around the quoted span. In 2 of 4 runs the model added "depends on clean site data" to the quote sentence and the
  whole sentence was dropped. In the other 2 the quote survived, but always without its tie sentence, because the
  tie sentence was a claim ("I know how to present...", "gives you data you can trust") no fact states. Net: the
  surviving letter has an orphan sentence ("You aim to "halve operational emissions by 2030".") as its own
  paragraph. The prompt should say: the quote sentence holds only the quote and frame words, and the next sentence
  restates a cited fact in the same words, nothing about fit or trust.
- P4. Summary lines still try to grow the audience or seniority ("for senior finance readers/leaders", F4, both
  runs) and relabel the work ("Analyst who builds...", F1 run 3). The guard caught all three. Stuffing was not
  observed: with a posting that repeats its keywords five times, the model used each profile-stated keyword once or twice.

**OBSERVATION**:

- O1. Density cap and fact wording. The cap of 2 lines per keyword holds for lines the model adds, as owner decision
  A says. The final resume still shows 3 lines with Python (F1 runs 1 and 2) because the repaired line falls back to
  a fact that itself names Python, and the skills line adds one more. "Replaced 1" in the log can mean the same text
  with its words in the fact's order (F1 run 2). Letter cap never fired (max 1 mention per keyword).
- O2. Honest letter paragraphs are dropped whole. A paragraph with two facts and one number from each fails the
  "numbers in order from one fact" rule; `supportedSentences` returns null when every sentence passes alone, so the
  paragraph goes. Seen in F1 (run 3, `5, 2, 2`), F2 (`15, 40000000`; also "40 million" is parsed as 40000000) and F5
  twice (`3, 6, 14`). `numbersFromOneFact` dates from slice 5, so this is older than EPIC-0012, but it now costs the
  best paragraph of a letter (F5 final letter: one paragraph). Fix: when every sentence passes alone, keep the
  sentences instead of dropping the paragraph.
- O3. The meaning check is lenient on authorship verbs. "Ran" for "carried out" (F5, 2 of 2 runs, in the summary and
  a bullet) and "by introducing a standard site template" for "with a standard site template" (F3 run 2) were judged
  `supported: true` by haiku. Both mildly claim ownership of the work. R1 lets an explicit `supported: true` through.
- O4. Two-role merges in summary lines: "Analyst with Python and Power BI experience who cut monthly reporting time
  ..." (F1 run 1) and "Cut monthly reporting time ..., and mentored two junior consultants" (F1 run 3) combine facts of
  two roles under one label. Each word is supported by a cited fact or heading; a sceptical reader would call the
  first one a blend.
- O5. A trimmed letter can leave a pronoun with no noun ("It cut data collection errors by 40%." left as a paragraph
  of its own, F3 run 1).
- O6. Headline: prints when the profile holds the title (F2). Does not print for "Health and Safety Officer" even
  when the profile has exactly that (F5, R5 cost, known). No headline printed in F1, F3, F4, correctly.
- O7. Tense: summary lines for past roles are in present tense ("writes SQL queries", "builds Tableau dashboards", F2).
- O8. The guard's replace-with-fact-wording is conservative: `reported`, `gathered`, `queried`, `cleaning` (gap
  stem) triggered fallbacks that were harmless rewordings. It costs tailoring, not truth.

## Verdict

- Truth: PASS on this sample. 12 runs, 17 calls, no invented title, number, tool, employer, qualification or gap
  keyword in any final document. The guard caught every attempt I could see (relabelled Analyst, "senior" audience,
  invented purpose, unquoted claims, unsupported tie sentences). Softer leaks: authorship verbs through the meaning
  check (O3).
- Behaviour: NOT achieved for rule 2 (P1) and weak for rule 4 (P3). Rule 1 works as designed, including its D1 limits
  (O6). Rule 3 works; the model did not stuff.
- Recommended before relying on it: (1) prompt edits P1 and P3; (2) keep sentences when every sentence passes alone
  (O2); (3) decide if the meaning-check prompt should name "ran/led/introduced" as authorship claims (O3);
  (4) re-run this harness (about 55k tokens for 12 runs) to confirm.

## TL;DR

- 12 runs, 17 calls (12 generation on sonnet-5-5, 5 meaning checks on haiku-5-5), 54,259 input and 9,921 output
  tokens; cost estimate unavailable. Harness: `apps/api/scripts/live-check/`.
- No unsupported number, title, tool, employer or qualification reached a final document. No stuffing, no borrowed
  CFA, Tableau or Bloomberg.
- The model never used a posting word to bridge, so the owner's example (Consultant to Climate Finance Analyst) is
  barely tailored: BLOCKER[prompt] P1. The headline correctly does not print there.
- Direction quotes survive in 2 of 4 runs, always as an orphan sentence; the prompt does not teach the frame-word
  rule: BLOCKER[prompt] P3.
- Real defects: honest letter paragraphs with numbers from two facts are dropped whole (O2); "Health and Safety
  Officer" prints no headline even when held (O6); the meaning check passes "ran" and "introducing" (O3).
