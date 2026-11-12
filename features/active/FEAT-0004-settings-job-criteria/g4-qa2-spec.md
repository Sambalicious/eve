# g4 QA delta (qa-2): tests that guard the SEC-009 part 2 CPU fixes

Source: .runs/g4/reports/finding-g4-tests.md (QA-G4-1). Test files only; no product code changed.
Base candidate: e7a363e (fix/sec-009-comparison-budget after the origin/main merge).

File: apps/api/src/discovery/technology-extraction.spec.ts

| Test | Guards | Without the guarded change |
|---|---|---|
| "the dot-run case is dropped by the budget (per-64-character charge)" | `comparisonCost` charging one unit per started 64 characters | Fails: `budgetDroppedCount` is undefined |
| "a 50,000-character inner dot run is tokenised under 100 ms" | `trimEdgePunctuation` replacing `/^[.\-_]+\|[.\-_]+$/gu` | Fails: about 1,000 to 1,270 ms with the regex restored |
| "matches the old regex trim on 1,000 seeded random quotes of '.', '-', '_' and letters" | Same result as origin/main's regex | Passes with the regex restored (it is the reference). Fails when the trim is removed |

The trim is not exported. The two trim tests reach it through the public `nameAppearsInQuote`. That function runs the same `tokenise` and has no budget, so no product change was needed.

Results: spec file 134/134 pass, `pnpm --filter @eve/api test:unit` 2893/2893, `pnpm lint --force` exit 0.
