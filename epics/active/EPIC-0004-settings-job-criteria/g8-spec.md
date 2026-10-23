# G8 spec delta: AC 4.12 technology check allowance (O5)

Run g8, branch `docs/ac-4-12-budget-wording`, from `origin/main` `eb6fe90`. Docs only: no product code, contract, test or dependency change. Roles: Copywriter (step 1), then Gherkin Spec Writer and PM editor (step 2). The Candidate delegated O5 to the Copywriter (`.runs/epic-0004/DECISIONS.md`, "Answers 2026-10-22T16:40Z").

Inputs: `g4-backend-spec.md` (proposed AC 4.12, headroom table), `.runs/g4/reports/security.md` (SEC-016), `.runs/g4/reports/review.md` (CR-02), `copy-deck.md`, `prd.r3.md` AC 4.x and 5.2, `CONTEXT.md` ("Job criteria", "Technology"), `apps/api/src/discovery/technology-extraction.ts` and its spec, `apps/api/test/criteria-evaluation.int-spec.ts`.

## Decision (Copywriter)

**(a) AC 4.12 wording.** Added to `prd.r4.md`. It keeps the merged behaviour and the g4 proposal's rules, in plain terms: a fixed allowance of 50,000 checks per evaluation, one check per started 64 characters of a run, items checked in model order, and everything from the item being checked onward dropped under AC 4.9 once the allowance runs out. Two sentences are new compared with the g4 proposal:

- A dropped item never turns the posting into "Technologies not checked". If nothing is kept, the posting mentions zero technologies (AC 4.8) and, with the criterion on, is skipped as `technology_mismatch` with the AC 5.2 reason line. This writes down the fail-closed rule that SEC-016 told the team to keep.
- The Candidate sees no other message about the allowance.

It also names the SEC-016 trade-off as accepted: a posting built to waste checks can hide only itself, and the result fails closed.

**(b) What the Candidate sees.** No change. "Skipped: doesn't mention your frameworks or technologies." (C-JC-SKIP-TECH) stands. The detail page is unchanged. Reasons, in full in `copy-deck.md` "Decision r3":

1. Only a posting whose own text is built to waste checks reaches the limit. Ordinary postings use a small part of it (QA measured 3,182 checks for a realistic 40-sentence answer and 15,022, about 30%, for 40 prose quotes of 600 characters) and keep every item.
2. "Mention" in this product means a mention Eve verified by quote. A posting with no verified mention "doesn't mention" the entries in that sense. AC 4.2 and 4.11 drops give the same line, so the allowance gets no special wording.
3. A "couldn't finish checking" line would invite a manual look at a hostile posting and would blur into "Technologies not checked", which means the posting was *not* skipped (AC 4.5).
4. If real postings ever hit the limit, the fix is the constant or the check order, and the `technologyItemsDroppedByBudget` log count shows it. Copy can't fix that.
5. C-JC-SKIP-TECH is fixed text in AC 5.2, five Gherkin places and the daily email. A variant needs a contract change for no Candidate benefit.

**(c) Visible changes.** None. No BLOCKER.

## Docs changed

| File | Change |
|---|---|
| `copy-deck.md` | "Revised r3" header; section "Decision r3: technology check allowance (AC 4.12)"; glossary row "mention" now says verified by quote and that a dropped item is not a mention; Conflicts set to "None."; TL;DR note. No string added or changed. |
| `prd.r4.md` | `prd.r3.md` plus AC 4.12, revision note r4, TL;DR sentence. No other AC changes (diff: title, one AC line, one note, TL;DR). |
| `gherkin/technology-extraction.feature` | "# Revised r10" header; source line now cites prd.r4.md AC 4.1 to 4.12; new `@boundary @ac-4.12 @ac-4.9` Scenario Outline (2 rows); TL;DR counts 36 scenarios, 9 outlines. |

## Gherkin to test mapping

Scenario: "Items left when the technology check allowance runs out are dropped and the evaluation succeeds".

| Step or row | Asserted by | File |
|---|---|---|
| Evaluation succeeds when the allowance runs out; every item dropped, result `[]` not `null` | "40 spaced worst-case quotes (%s) finish under 500 ms, drop every item and the call succeeds" (6 cases) | `technology-extraction.spec.ts:385` |
| Items dropped count as budget drops | "the dot-run case is dropped by the budget (per-64-character charge)"; "reports how many items the spent budget dropped" | `technology-extraction.spec.ts:407`, `:415` |
| Row `before`: an item checked before the allowance runs out stays kept | "items checked before the budget runs out are kept; later items are dropped even when they would verify" (React kept) | `technology-extraction.spec.ts:421` |
| Row `after`: a later item is dropped even when it would verify | same test (Vue after 5 junk items is dropped) | `technology-extraction.spec.ts:421` |
| Row `after`: zero kept technologies with the criterion on gives `technology_mismatch` | "zero verified technologies counts as mentioning none when the criterion is on" | `rules/job-criteria.spec.ts:84` |
| Ordinary postings keep every item (no budget drops) | "an unspent budget adds no budget field"; two realistic 40-item answers keep every item | `technology-extraction.spec.ts:436`, `:442`, `:463` |
| Row `before` end to end: ranked, React kept, log count > 0, no posting text or quote in logs | "40 spaced repetitive quotes spend the comparison budget: evaluation succeeds, the drop count is logged, the posting text is not" | `test/criteria-evaluation.int-spec.ts:476` |
| Ordinary evaluation logs zero allowance drops | "an ordinary evaluation logs zero budget drops" | `test/criteria-evaluation.int-spec.ts:501` |

Gap (non-blocking, not a BLOCKER): row `after` has no single end-to-end test. Its two halves are asserted separately (`technology-extraction.spec.ts:421` gives `[]`, `job-criteria.spec.ts:84` turns `[]` into `technology_mismatch`), and Security probe G1c ran the chain end to end (`.runs/g4/reports/security.md`, SEC-016). A later test run may add an int-spec case with React after the 40 junk quotes. The test names still say "AC 4.12 proposal"; renaming them is optional and outside this docs run.

Tests were not run here (docs only, no install). They are on `main` and passed at `d8f5a31` (PROGRESS.md 2026-10-22T16:24:42Z: api unit 3126, int 1196).

## Correction r1 (QA-G8-2)

Reason 1 here and in `copy-deck.md` Decision r3 said ordinary postings use none of the allowance. That was false: `.runs/g8/reports/qa.md` measured 4 checks for one item, 3,182 for a realistic 40-sentence answer and 15,022 (30%) for 40 prose quotes of 600 characters. Both places now say ordinary postings use a small part of it, up to about 30%, and keep every item. The mapping row now names what the cited tests assert (no budget drops). The Copywriter decision is unchanged: no visible change, C-JC-SKIP-TECH stands.

## Blockers

None.

## Cost

Mode: reporting_only. Estimate unavailable: no shared feature estimate or pricing data for this run. Actual cost unavailable: no token telemetry in this session.

## TL;DR

O5 decided: AC 4.12 is recorded in `prd.r4.md` as a 50,000-check allowance per evaluation. Items left when it runs out are dropped under AC 4.9, and a posting left with none kept is skipped as `technology_mismatch`, never "not checked". The Candidate sees nothing new. "Skipped: doesn't mention your frameworks or technologies." stands, because only a posting built to waste checks reaches the limit and "mention" already means a verified mention. No visible change and no BLOCKER. A new `@ac-4.12` Scenario Outline (Gherkin r10) maps to existing unit and integration tests. One non-blocking gap: the skip outcome for the `after` row is asserted in two halves, not end to end.
