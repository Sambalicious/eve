# FEAT-0017 Gherkin specs: TL;DR

Source: `prd.r1.md` with OD-1 to OD-15 (`run-brief.md`). Every scenario carries `@<path>` and one or more `@ac-<id>` tags. Message wording other than the strings the PRD quotes is a placeholder for the Copywriter (stated in the glossary of `added-skills-tick.feature`).

## Files

| File | Scenarios | ACs |
|---|---|---|
| `added-skills-tick.feature` | 48 | 1.1 to 1.9 |
| `added-skills-one-liners.feature` | 41 | 2.1, 2.3, 2.5, 2.6, 3.1 to 3.3 (9.4 touched) |
| `added-skills-entry-points.feature` | 22 | 2.2, 2.4, 2.7 |
| `added-skills-lifecycle.feature` | 52 | 4.1 to 4.6, 8.1, 8.2, 9.1 to 9.3 |
| `added-skills-documents-truth-guard.feature` | 67 | 3.4, 5.1 to 5.12, 9.4, 9.5, 10.1 to 10.7 |
| `added-skills-career-profile-save.feature` | 32 | 6.1 to 6.8 |
| `added-skills-match-and-queue.feature` | 61 | 7.1 to 7.12 |

**Total: 323 scenarios** (outlines counted once; each `Examples` row is its own test, so the executable count is higher). 323 automated, 0 manual. Paths used: happy, sad, validation, boundary, empty, duplicate, permission, concurrent.

## AC coverage

Every PRD acceptance criterion has at least one scenario, and each one has at least one non-happy scenario.

| AC group | Covered by | Notes |
|---|---|---|
| 1.1 to 1.9 | tick | 1.7: 10 one-liners, 40 skill-only ceiling, 12-term list; 1.9: case-insensitive duplicate, double tap, concurrent |
| 2.1, 2.3, 2.5, 2.6 | one-liners | 2.3 is the OD-13 naming rule |
| 2.2, 2.4, 2.7 | entry-points | free entry, no-role case, blocked alert (5 failure kinds) |
| 3.1 to 3.3 | one-liners | Affirmation (web and API), phrase check (6 phrases) |
| 3.4, 10.7 | documents-truth-guard | no-hedge rule in the prompt and in the validator |
| 4.1 to 4.6 | lifecycle | edit and remove; freezing; "not submitted" unfreeze; busy states; races; isolation |
| 5.1 to 5.12 | documents-truth-guard | prompt, ids, skill-only block (5.3), letter rule (5.4), role placement (5.5), stale (5.6, 5.7), records (5.10, 5.11) |
| 6.1 to 6.8 | career-profile-save | draft, full draft partial success, duplicates, approval not bypassed |
| 7.1 to 7.12 | match-and-queue | OD-12 kind rules, one-tap confirm and voiding, Override, gate sample marking, cap |
| 8.1, 8.2 | lifecycle | outreach keeps Career Profile only |
| 9.1 to 9.3 | lifecycle | deletion paths, records, privacy |
| 9.4, 9.5 | documents-truth-guard | untrusted input, closing-tag escape, email list |
| 10.1 to 10.6 | documents-truth-guard | one scenario or more per listed test |

## Gaps

`BLOCKER[product-manager]`: none. The one blocking PRD question (limits) is closed by OD-11. The points below are non-blocking. Each scenario that needs a decision has its outcome marked `[assumption]` or says what it assumes, so QA fixes it once the owner answers.

- **BLOCKER[architect]** (AC 3.3): the phrase list is the Architect's. Whether "learning platform" matches "learning" is open (`one-liners`, "A real-experience sentence that merely contains a similar word").
- **BLOCKER[architect]** (AC 5.4): a mixed citation (skill-only fact plus a profile fact in one cover-letter line) has an open outcome (`documents-truth-guard`).
- **BLOCKER[architect]** (AC 7.2): whether a one-word skill-only term backs a multi-word requirement that contains it (`match-and-queue`, "library" scenario). Written as backed.
- AC 7.9: the PRD does not say whether an unconfirmed lifted Application may be chosen as an Activation Gate sample. I wrote "not chosen before the Candidate confirms it", and "a change to a chosen sample voids it". Product Manager to confirm.
- AC 4.3: I read "any state where the submit step ran" as including submission state `blocked` after the submit step ran, and as not allowing "un-mark manual completion" to unfreeze. Neither is stated.
- AC 1.2: a tick of a term that is not in the Application's gap list is refused (my reading of "the gap term it answers"). A multi-tick save with one refused term stores none (all-or-nothing). Both are assumptions.
- AC 6.3: in a multi-tick save with room for one more draft fact, I wrote that the Application keeps both and the page says which one stayed on this job only. The PRD gives the single-fact case only.
- AC 2.5: a one-liner whose text equals a skill-only fact's text is refused as a duplicate (the PRD names "another added fact's text").
- AC 7.6: the tap on a stale Application does not queue it (follows 5.7). The PRD does not say whether the action is hidden or refused.
- AC 9.1: the "12 months minus 1 day" expiry boundary is my reading of "12-month expiry".
- Message copy: only the strings the PRD quotes are exact ("Say what you did with {term}.", "Write only what you have done.", the draft-full message, the stale notice, the Match labels, the outreach note, "Submit with your added skills", "Strong only with added facts"). All others are Copywriter placeholders.
- Format: the folder follows the FEAT-0014 Gherkin style, not the `specs/S<nn>` Markdown of `.agents/spec-writer.md`, so `spec-check.mjs` was not run.
