# EPIC-0012 worker metrics (tracking starts with this epic)

| metric | value |
|---|---|
| worker_tasks | 11 reviewed (incl. 3 repair parts) |
| rewrites | 1 (R1 verbatim-excerpt exemption too wide; fixed in repair part 2) |
| spec_changes_by_lead | 1 (skills lines exempt from density repair; my spec was wrong, Flash had flagged it) |
| self_fixes | 0 |
| advisor_calls | 1 (Opus consult on truth-guard semantics, design-decisions.md) |
| scoping | 1 Sonnet session (scope.md) |

## Log
1. T1+T2 (Flash V4.1, b3e77677): diff re-read; accepted. Flash flagged that the density repair would hit Skills lines; lead changed the spec.
2. Skills exemption + T3 headline (Flash V4.1, f8beeeb8, e8aa0bd6): accepted after reading headline.ts and the service wiring; API unit 5805 pass, documents int 58 pass twice.
3. T4 dispatched to DeepSeek V4 Pro (truth-guard-adjacent extraction + migration 0034).
4. T4 posting forward statements: first run on DeepSeek V4 Pro failed ("Provider blocked the response"), no changes made; retried on Flash V4.1 per owner preference. f6045eac + ae4a0aa9. Lead re-read migration 0034 and verifyForwardStatements: match design 2a. API unit 5818 pass, 18 integration files (591) pass twice, golden files untouched. Flash noted that design-decisions 2b (empty block) disagrees with the brief (omit when none); omit chosen, harmless. Accepted, no rewrite. (The Pro failure is a provider failure, not a Flash rewrite.)
5. T5a (posting terms, hard fails, scope verbs) dispatched to Flash V4.1.
6. T5a posting terms, hard fails, scope verbs (Flash V4.1, 3fb62b6a, 462948ca): re-read document-claims.ts diff; matches design 1a to 1e; unit 5836 pass, documents int 59 x2, qa-epic-0010 191 x2, realistic-lines list unchanged (empty). Accepted, no rewrite. Choices to confirm at review: posting terms disabled when the posting has no keywords; heading/education lines with a posting term block (no fallback path exists, same as before). 7. T5b+T6 dispatched to Flash V4.1.
8. T5b+T6 company direction and prompt (Flash V4.1, 6bf7cbef, 5b2cf15c, 9bb2964f): API unit 5892 pass, documents int 59 + qa-epic-0010 191 twice, realistic-lines empty. One change to shared code to confirm at review: 'you'/'your' added to the sentence-opening pronoun group in career-profile/claim-check.ts (design 2d's own example could not pass otherwise). Accepted, no rewrite.
9. QA gate (Opus, independent, test-plan.md, e5f63c87 on epic-0012/qa-gate): NOT VERIFIED on 3d65e190. Six blockers found in the truth guard by adversarial tests (14 it.fails cases). Opus design consult attributes them: design gaps (Opus) B1, B2, B4, B5; implementation misses B3 (partly design wording), B6. Flash did what the design said in 4 of 6; not counted as Flash rewrites. Rewrite count stays 0; this is repair wave 1 of EPIC-0012 (design revision + 3 Flash tasks).
10. Owner decisions: QA-R1 = count only model-added keyword uses (option A); letter cap of 3 enforced in code by dropping the extra sentence.
11. Repair part 1 of 3 (R1 scope verbs, R2 borrowed words in any case) dispatched to Flash V4.1. Part 2: R3 whole-word quotes, R4 quote sentence frame, R5 headline segments. Part 3: R6 dedupe, R7 caps.
Side finding: main had 20 failing integration tests (stale daily-summary wording after the owner copy sign-off in PR #80). Fix on fix/main-summary-test-wording (Flash).
12. Repair part 1 (R1, R2) (Flash V4.1, 9bc37926, 01ba2cc6): unit 5979 pass + 7 expected-fail, int 251 pass twice. Lead review found ONE REWRITE: Flash exempted any 3+ word verbatim excerpt of a cited fact from the scope-verb check (its choice 5, made to keep the fallback printable). That is too wide: 'manage the budget' passes against 'Did not manage the budget'. Sent back to narrow the exemption to the whole fact text. rewrites = 1 (reason: exemption wider than needed, flipped meaning possible; Flash had reported the choice honestly).
13. main-fix PR #84 (Flash, 84670537): 20 stale-wording tests, wording only; accepted, no rewrite.
14. Repair part 2 (correction, R3, R4, R5) and part 3 (R6, R7) accepted after review; part 2 unit 5991, part 3 unit 6000 pass, no it.fails left; int 252 pass twice. Open notes: R5 splits titles at ' and ' (cost: 'Health and Safety Officer' prints no headline); Flash added everyday words to a shared list (aim, target, stated, public) for Security to check; log event named documents.letter_keyword_cap vs R7 text documents.keyword_density.
15. QA gate 2 (Opus, independent, test-plan.r2.md, 25751816 on epic-0012/qa-gate2) on c902b3b6: NOT VERIFIED; all tiers green with main + PR #84 merged; 8 new blockers (B1a, B1b, B2, B4, B5, B6, B7, B8) found by fresh variants of the first-round blockers. Opus design round 2: pattern is lexical rules leaking, so the principle changes to fail-closed (a line passes without the judge only as the fact's own wording; everything else goes to the judge). Attribution: design gaps B1b, B2, B4, B5, B6, B8; implementation misses B1a, B7, M1. Not counted as Flash rewrites. This is repair wave 2 of 3 for EPIC-0012.
16. Shipping split recommended by Opus: headline, keyword caps and the stricter guard ship on; bridges (rule 2) and quoted company goals (rule 4) behind flags DOCUMENT_BRIDGES_ENABLED and DOCUMENT_DIRECTION_ENABLED, default off. Live check (a real-model run on synthetic fixtures, owner-authorised, bounded to 12 runs / 40 calls) is running; its result gates turning flags on.
17. Wave 2 part A (R8, R9, R13, R15, R16) dispatched to Flash V4.1.
