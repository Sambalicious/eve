# EPIC-0012 worker metrics (tracking starts with this epic)

| metric | value |
|---|---|
| worker_tasks | 6 (all reviewed) |
| rewrites | 0 |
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
