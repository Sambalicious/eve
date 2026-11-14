# G4 backend spec delta: SEC-009 part 2, per-call comparison budget

Run g4, branch `fix/sec-009-comparison-budget`, from `origin/main` `71a100d`. Mode: bounded hardening repair. Author: Backend Engineer (g4). This report does not count as independent QA or code review.

Inputs: `security-review.r1.md` SEC-009; `.runs/f3/reports/security.md` and `security-r2.md` (SEC-009 part 2); probes `.runs/f3/sec-probes/worst.probe.ts` and `cost.probe.ts`; `prd.r3.md` AC 4.2, 4.8 to 4.11; `gherkin/technology-extraction.feature`.

## Problem

`verifyTechnologies` (`apps/api/src/discovery/technology-extraction.ts`) bounds each item to 64 raw `indexOf` hits (AC 4.11) and to the first 30,000 characters (SEC-009 part 1). Spaced, repetitive quotes still verify on word boundaries at every hit. Each hit then compares about 300 tokens × 12 run sizes against the name. F3 measured 40 such items on 30k characters at 2.6 to 5.8 s. Reproduced on `71a100d` before the change: `"a a a"` 3.5 s, 2M posting 3.2 s, `a,a` 4.6 s, `a b` 4.3 s, 12-token cycle 4.0 s, dot runs 1.1 s (load about 8).

## Change

1. **Per-call budget.** `TECHNOLOGY_COMPARISON_BUDGET = 50_000` units, shared by every item in one `verifyTechnologies` call. One unit is one canonical-form check (`normaliseTechnologyName` of an n-gram or a `/` part, or `stripTechnologyName` of a 2 to 4 token run in `knownSpans`). A run costs one unit per started 64 characters. The check normalises the whole joined run, so without the weight, dot runs (few runs of about 600 characters) still cost about 300 ms. The cost of a span is charged before the work runs, so the budget is never overspent.
2. **When the budget runs out**, the item being checked and every later item are dropped under AC 4.9. They count in `droppedCount`, they do not count toward the 40 kept, and the evaluation succeeds. Items kept earlier stay kept. `nameAppearsInQuote`, which checks one quote, is not budgeted.
3. **Result shape.** `TechnologyVerification` gains an optional `budgetDroppedCount`, present only when the budget dropped something. With an unspent budget the result equals the old shape exactly (existing `toEqual` tests unchanged).
4. **Logging.** `PostingAssessment.budgetDroppedTechnologyCount` (0 when unspent) feeds a new numeric field, `technologyItemsDroppedByBudget`, on the existing `posting.evaluated` log line. The line holds no posting text and no quotes. An integration test puts a marker string in the posting and asserts it is absent from every log line.
5. **Linear edge trim.** `tokenise` trimmed `.`, `-`, `_` with `/^[.\-_]+|[.\-_]+$/gu`. For a token with a long inner run, the regex retries `[.\-_]+$` from every position of that run, which is quadratic. It is replaced with an index scan that returns the same result. SEC-009 r1 called this regex linear. That holds for edge runs only, not for inner runs.

No contract, schema, migration, API or UI change. No dependency change.

## PRD note proposal (AC 4.12): for PM, not applied to the PRD

> 4.12 Technology verification also has a total cost limit per evaluation. Each check of a run of posting words against a technology name counts toward a fixed allowance of 50,000 checks per evaluation; a run longer than 64 characters counts once per started 64 characters. Items are checked in the order the model returns them. When the allowance is used up, the item being checked and every later item are dropped under AC 4.9: the evaluation still succeeds, they do not count toward the 40 kept, and they have no effect on the posting's other verdicts. Items kept before that point stay kept. The number of items dropped this way is logged with the evaluation, without the posting text. Reason: 40 crafted, spaced, repetitive quotes ("a a a …") cost 3 to 6 s of CPU per evaluation within the AC 4.11 bounds (SEC-009 part 2). A realistic answer of 40 items uses a small part of the allowance. (g4.)

Suggested Gherkin addition (owner: Gherkin Spec Writer), next to the AC 4.11 outline: "40 spaced repetitive quotes use up the verification allowance; the evaluation succeeds, every item is dropped, and the drop count is logged without the posting text."

## Headroom (probes, not committed)

| Shape (40 items) | Kept | Budget-dropped |
|---|---|---|
| Sentence quotes on 28k of prose (committed test) | 40 | 0 |
| Near-600-character prose quotes, name as last word (committed test) | 40 | 0 |
| ~600-character quotes ending in "Google Cloud Platform", "React Native", "Amazon Web Services" | 40 / 40 / 40 | 0 |
| ~600-character quotes whose name is absent (never verify) | 0 | 29 |
| ~600-character quotes, name a 12-word phrase that is not in the text | 0 | 10 |

A verifying item stops at its first good occurrence. Items that never verify each spend up to 64 occurrences, so 11 long, non-verifying quotes can use up the budget. Later items, real ones included, are then dropped. That is the trade-off in the proposed AC 4.12. A realistic answer of mostly real quotes stays far inside the budget.

Alternatives measured: a budget of 200,000 runs the worst case in 47 to 127 ms, and 400,000 in 90 to 256 ms. 50,000 (12 to 32 ms) keeps the most margin on a loaded machine. Raising it later is a one-constant change.

## Implementation and tests

| File | Change |
|---|---|
| `apps/api/src/discovery/technology-extraction.ts` | `TECHNOLOGY_COMPARISON_BUDGET`, `COMPARISON_CHARS`, `ComparisonBudget`, `BudgetSpent` (internal, never escapes), `verifyWithinBudget`, charging in `nameInTokens`, `comparisonCost`, `runEnds`, `knownSpanCost`, `trimEdgePunctuation`; optional `budgetDroppedCount` |
| `apps/api/src/discovery/posting-verdict.ts` | `budgetDroppedTechnologyCount` on `PostingAssessment` |
| `apps/api/src/discovery/posting-evaluator.ts` | `technologyItemsDroppedByBudget` on `posting.evaluated` |
| `apps/api/src/discovery/technology-extraction.spec.ts` | New block "per-call comparison budget": 6 worst cases under 500 ms (`"a a a"` at 30k and 2M, `a,a`, `a b`, 12-token cycle, dot runs); budget drop count reported; items before the limit kept and later ones dropped even when they would verify; unspent budget keeps the old shape; two realistic 40-item answers keep every item |
| `apps/api/test/criteria-evaluation.int-spec.ts` | Real Postgres plus fake Anthropic: 1 real item plus 40 spaced quotes gives an evaluated, ranked posting with React kept, `technologyItemsDropped: 40`, `technologyItemsDroppedByBudget > 0`, no posting marker or quote in the logs, under 5 s; an ordinary evaluation logs `technologyItemsDroppedByBudget: 0` |

TDD: the unit block failed first (9 of 10; worst cases 1.1 to 4.6 s; the realistic case failed only on its fixture length, fixed before implementation). The two integration tests failed first on the missing log field.

## Verification evidence

Candidate: `4286038` (clean tree). `technology-extraction.ts` sha256 prefix `fa9229164aba1265`. Environment: macOS, Node via pnpm, Docker Testcontainers `postgres:16-alpine`; load 6 to 12 during the final runs. Final runs 2026-10-22T12:17:36Z to 12:20:46Z.

| Check | Command (dir) | Exit | Result |
|---|---|---|---|
| Contracts build + test | `pnpm --filter @eve/contracts build && pnpm --filter @eve/contracts test` (root) | 0 | 335 passed |
| API typecheck | `pnpm --filter @eve/api typecheck` (root) | 0 | clean |
| API unit | `pnpm test:unit` (`apps/api`) | 0 | 52 files, 2,670 passed |
| API integration (Docker) | `pnpm test:int` (`apps/api`) | 0 | 34 files, 1,000 passed |
| Lint | `pnpm lint --force` (root) | 0 | 3 of 3 tasks |

Worst-case timings on `4286038` (unit test, single run): `"a a a"` 13 ms, 2M posting 12 ms, `a,a` 12 ms, `a b` 13 ms, 12-token cycle 13 ms, dot runs 32 ms. Before: 1.1 to 4.6 s.

## Gherkin and AC coverage

| AC | Coverage | Result |
|---|---|---|
| 4.2 | Existing SEC-001 and `nameAppearsInQuote` blocks, unchanged | pass |
| 4.8 | Budget-dropped items give `[]`, not `null` (unit worst cases) | pass |
| 4.9 | Existing 40-limit and dropped-item tests; new: budget drops count as dropped, never fail, earlier items kept | pass |
| 4.10 | Existing bidi unit and int tests, unchanged | pass |
| 4.11 | Existing 64-occurrence, 600-character run and 30k tests, unchanged | pass |
| 4.12 (proposed) | New unit and int tests above | pass |

## Known risks and trade-offs

- A model answer full of long quotes that never verify can use up the budget, so later real items get dropped (probe: after about 11 such quotes). Mitigation: the drop count is logged, so the Open question 3 review can see it.
- The unit is a proxy for CPU (checks weighted by run length), not measured time. It is deterministic and does not depend on machine load, which a time limit would not give.
- The budget is per call, not per posting over time. Re-evaluation gets a new budget, which is intended.

## Blockers

None. The PRD note (AC 4.12) and the Gherkin addition need PM and Gherkin owner approval. Until then the behaviour rests on AC 4.9's existing "item limits never fail the evaluation" and SEC-009's recommendation.

## Cost

Mode: reporting_only. Estimate unavailable: there is no shared feature estimate for this run, and I have no pricing data. Actual cost unavailable: this session exposes no token telemetry.

## TL;DR

Technology verification now has a per-call allowance of 50,000 name checks, weighted by run length. Once it is used up, the remaining items are dropped under AC 4.9, the evaluation succeeds, and `posting.evaluated` logs `technologyItemsDroppedByBudget` without any posting text. A quadratic edge-trim regex was replaced with a linear scan. The F3 worst cases went from 1.1 to 4.6 s down to 12 to 32 ms. Realistic 40-item answers keep every item. Contracts, typecheck, 2,670 unit tests, 1,000 integration tests and lint all pass on `4286038`. The AC 4.12 wording is proposed here for PM, not applied to the PRD.
