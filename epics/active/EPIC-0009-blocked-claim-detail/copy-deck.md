# EPIC-0009 Blocked claim detail: copy deck

Inputs: `owner-decisions.md` (OD-1, OD-4, OD-5), `prd.r2.md` (sections 1, 2, 9, 10 and the truth rules T1 to T6), `design-spec.r2.md` (copy slots), `gherkin/blocked-claim-detail.r1.feature`, `apps/web/src/entities/application/model/copy.ts` (existing C-DOC copy), `.agents/skills/unslop/SKILL.md`.

**Title unchanged.** `application.blocked.title` stays "Document blocked", the same words as the `C-DOC-7` badge. I have no better title I can defend. A different title would sit above a badge that says something else on the same screen.

**Placeholder.** The deck uses `{document}`, the Designer's name and the Gherkin's name. It takes the same two values the existing `C-DOC-3` copy uses for `{resume or cover letter}`: "resume" and "cover letter", lower case, mid-sentence. `{count}` appears only in the two overflow strings.

## Voice guide

- **Eve is the actor, and the Candidate is never the subject.** "Eve adds those only in its header" and "Eve couldn't confirm" are right. "You included contact details" is wrong. The guardrail worked and the Candidate did nothing wrong.
- **Say what happened, then what it means for the Application.** Every reason ends on "the Application didn't go ahead", the phrase `C-DOC-3` already uses. No alarm and no apology.
- **Plain nouns the Candidate already knows.** "Facts" and "Career Profile" appear as the Profile page uses them ("The facts Eve may use"). "Cites" and "cited" are the one verb for a line pointing at a fact. Never "AI", "model", "judge", "validator", "check result" or an internal code.
- **Claim only what every path under the cause establishes.** "Part of the {document}" is the neutral noun, because a resume block is a line and a letter block is a paragraph. No message says the rest passed, and none names a cause it can't prove.
- **No retry advice.** Only `reason.notConfirmed` may say a new run can give a different result, and it states that as a fact, never as an instruction or a promise. No message refers to a list, because the list may be absent. No message tells the Candidate to add a fact.

## Copy deck

Keys are the design spec's slot IDs, prefixed `application.blocked.`. Word counts follow the spec's rule (a placeholder counts as one word). Character limits allow for "cover letter" in `{document}` and a three-digit `{count}`.

| # | Key | Copy | Limit | Shows when | Constraint it satisfies |
|---|---|---|---|---|---|
| 1 | `title` | Document blocked | 4 words, 20 chars | Always, on every block | Same words as the `C-DOC-7` badge (AC 8.7). Unchanged from `C-DOC-3` |
| 2 | `reason.unsupportedTerms` | Part of the {document} claims more than the facts it cites can back up, so the Application didn't go ahead. | 25 words, 150 chars (20 words, 109 chars) | Cause `unsupported_terms` (P4 to P10, P15) | T3 and OD-1: true for all eight rules (table below). Never says a word is missing or not stated. No list reference, no add-a-fact, no retry, no whole-profile claim |
| 3 | `reason.numberOrder` | Part of the {document} has numbers that don't all come from one cited fact, in that fact's order, so the Application didn't go ahead. | 25 words, 150 chars (24 words, 135 chars) | Cause `number_order` (P13) | AC 2.2. Says the one-fact, in-order rule. Doesn't say a number is missing, and doesn't say which numbers are out of order ("don't all" covers both a split across facts and a wrong order) |
| 4 | `reason.noFact` | Part of the {document} cited no Career Profile fact, so nothing backs up what it says. The Application didn't go ahead. | 25 words, 150 chars (21 words, 121 chars) | Cause `no_fact` (P14 only) | AC 1.8, T2. The part pointed to no fact. Doesn't say the profile lacks anything, doesn't say a fact is wrong, doesn't tell the Candidate to add one |
| 5 | `reason.contactDetail` | Part of the {document} included contact details, and Eve adds those only in its header. The Application didn't go ahead. | 25 words, 150 chars (20 words, 122 chars) | Cause `contact_detail` (P1) | AC 3.2. Says what was in the text and where Eve puts it. No missing fact, no add-a-fact, no Career Profile mention |
| 6 | `reason.namesTarget` | Part of the {document} named the employer or the role, and Eve writes those names itself. The Application didn't go ahead. | 25 words, 150 chars (21 words, 124 chars) | Cause `names_target` (P3, cover letter) | AC 4.2, R2-2. One string, `{document}` only. Doesn't say which of the two matched. No missing fact, no add-a-fact, no Career Profile mention |
| 7 | `reason.unknownFact` | Part of the {document} cited a fact that wasn't among the approved facts Eve wrote from. The Application didn't go ahead. | 25 words, 150 chars (21 words, 123 chars) | Cause `unknown_fact` (P2) | AC 5.2. Says the cited fact wasn't among those Eve wrote from. Doesn't say "not in your approved version" or "no matching fact", doesn't tell the Candidate to add one, and says nothing about the profile as a whole |
| 8 | `reason.notConfirmed` | Eve couldn't confirm the meaning of this part of the {document}, so the Application didn't go ahead. A new run can give a different result. | 25 words, 150 chars (25 words, 141 chars) | Cause `not_confirmed` (P11, P12) | AC 9.4 and 9.6, R2-8. "Couldn't confirm" is true whether the check said no, failed or never ran. Names no word, shows no list, says nothing about facts or the profile, no retry instruction, no promise. Contains none of the Gherkin 9.4 banned strings (checked, below) |
| 9 | `reason.fallback` | The {document} didn't pass one of Eve's checks, so the Application didn't go ahead. This page can't say which one. | 25 words, 150 chars (20 words, 116 chars) | Cause null, absent or unknown (blocked before this release, or a cause this build doesn't know) | AC 6.1, 6.2, 10.10. True for all fifteen paths and any future cause. Names no cause and implies no list. "This page can't say" holds whether the reason was never recorded or is recorded but unknown to this build |
| 10 | `terms.label.one` | Flagged by Eve | 5 words, 30 chars (14 chars) | Terms cause with exactly 1 listed term | OD-1 and AC 1.10. Neutral: says only that Eve flagged it. Fits a word, a number or a whole quoted sentence |
| 11 | `terms.label.other` | Flagged by Eve | 5 words, 30 chars (14 chars) | Terms cause with 2 or more listed terms | Same. Identical to `.one` on purpose, because no noun in the label changes with the count. The list announces its own count ("list, 3 items") |
| 12 | `numbers.label.one` | Number Eve checked | 5 words, 30 chars (18 chars) | `number_order` with exactly 1 listed number | AC 1.10, 2.2. Neutral. "Checked", not "flagged", because every number in the text is listed, not only the culprits |
| 13 | `numbers.label.other` | Numbers Eve checked | 5 words, 30 chars (19 chars) | `number_order` with 2 or more listed numbers | Same |
| 14 | `terms.overflow.one` | {count} flagged item isn't shown. | 8 words, 40 chars (28 chars) | Terms cause, `moreTerms` = 1, with or without a list above | AC 1.6, OD-4. No reason for the drop (cap and length read the same). No "and", "plus", "also", "more" or "other". Says "flagged", matching the label, and never "unsupported" or "missing" |
| 15 | `terms.overflow.other` | {count} flagged items aren't shown. | 8 words, 40 chars (30 chars) | Terms cause, `moreTerms` of 2 or more | Same, plural |
| 16 | `claim.label` | The part that was blocked | 5 words, 30 chars (25 chars) | Whenever the blocked text is stored, for every cause including the fallback | AC 8.7. Neutral noun, takes no placeholder. Replaces the `Claim:` prefix. Pairs with "Part of the {document}" in the reason |

**Overflow self-test (design spec).**

- (a) 20 listed, `count` 4: "4 flagged items aren't shown." under the list. Reads correctly.
- (b) 2 listed, `count` 1, dropped for length: "1 flagged item isn't shown." Reads correctly and says nothing about length.
- (c) 20 listed, `count` 5, mixed: "5 flagged items aren't shown." Reads correctly.
- (d) Nothing listed, `count` 1, directly under the reason: "1 flagged item isn't shown." Stands alone. This is the weakest case, because "flagged item" has no list above to point at (see TL;DR).

## The eight rules and the one `unsupported_terms` string

String under test: **"Part of the {document} claims more than the facts it cites can back up, so the Application didn't go ahead."**

The test is not "the word is absent from the cited facts". It is "the part says more than its cited facts back up". The column on the right says why that holds for each rule, including the three where the facts are not what the rule keys on.

| Rule (path) | What the validator blocks (`document-claims.ts`) | Why the string is still true |
|---|---|---|
| `claim_word` (P15) | Words or numbers the cited facts and their headings don't state | The part uses something the cited facts don't state, so it claims more than they back up |
| `gap` (P6) | An ATS gap keyword in the part that the cited facts don't state | The keyword asserts a skill the cited facts don't back up |
| `role_noun` (P7) | A role noun (posting title word or `ROLE_NOUNS`) the cited facts don't state | The part claims a role the cited facts don't back up |
| `borrowed_name` (P8) | A word the posting only writes capitalised, which the cited facts don't state | The part borrows a name the cited facts don't back up |
| `posting_term` (P9) | Posting words the cited facts don't state (`postingTermsIn` filters on `unsupportedDocumentWords`), blocked above two terms or in a heading, skills or education line | Every counted term is already one the cited facts don't state, so the part claims more than they back up. The string doesn't say how many or where |
| `support_inflation` (P10) | Every cited fact opens with a support verb and the part's first verb isn't one | The part takes a bigger role than the facts give it. The verb may appear in a fact, so the string doesn't say it is absent |
| `completion_word` (P5) | A completion word outside the quoted employer goal. The facts aren't consulted | The part says the employer's goal was met, and no cited fact can back that. The string doesn't say the word is missing from any fact, which may be false for this rule |
| `unsourced_quote` (P4) | A quotation, or a lone quote mark, that no source backs | The part presents words as a quotation that the cited facts don't back up. The words may appear in a fact, so the string doesn't say they are missing |

Words the string deliberately avoids: "missing", "not stated", "not in", "no fact", "unsupported", "Career Profile". "Add" and "retry" language is absent too. A phrase such as "your Career Profile doesn't say" would be false for `support_inflation`, `unsourced_quote`, `completion_word` and `posting_term` when a fact does contain the word.

## Checks run on the strings

- `reason.notConfirmed` contains none of "missing", "unsupported", "not stated", "Career Profile", "add", "rejected", "refused", "false", "passed" (Gherkin 9.4, case-insensitive substring test, run).
- The four labels and two overflow strings contain none of "no fact supports", "missing", "not in your Career Profile", "not stated", "unsupported" (Gherkin 1.10, run).
- No string contains "AI", "model", "judge", "validator", "hardFail", "unsupported_claim", "try again", "regenerate", "will pass", "should work", "fix", "Generate again", "below", "these words" or "highlight".
- `reason.fallback` contains none of "missing", "contact", "employer", "numbers", "order", "meaning", "confirm", "claims more", "release", "version".
- `contactDetail`, `namesTarget`, `unknownFact` and `notConfirmed` contain no "Career Profile" and no add-a-fact phrase. `noFact` is the one reason that names the Career Profile, and only as the place a fact would come from.
- Overflow strings contain none of "and", "plus", "also", "more", "other", "too", "limit", "couldn't".
- No em dashes, no mid-sentence colons, straight quotes, sentence case. Every reason is at most 25 words and two sentences.

## Accessibility text

- No icon-only control or image is added. The `CircleX` stays decorative (`aria-hidden`).
- The term list is named by its visible label through `aria-labelledby`, so "Flagged by Eve" is announced as "Flagged by Eve, list, 3 items". That is why both terms labels can be identical.
- The overflow line is a plain `<p>`. Alone under the reason it reads "1 flagged item isn't shown."

## Conflicts

- **Design spec Journey B step 4 and the `notConfirmed` intent** ask the message to say Eve checks that reworded text "still means what its cited facts say". The same intent line forbids saying the text cites facts, because P11 and P12 can cite none, and Gherkin 9.4 bans the words "Career Profile". I dropped the "cited facts" clause and kept the "didn't confirm" statement. No action needed unless the Designer wants the reword explanation back, which would need a form that doesn't mention facts.
- **PRD 5.2 and Gherkin 5.2** say `unknownFact` should name "approved Career Profile facts". The brief for this deck forbids speaking of the Career Profile as a whole in this message. The string says "the approved facts Eve wrote from", the same meaning. Gherkin 5.2 is a reviewer check, so the reviewer should read it as satisfied.
- **Gherkin 4.2** says the `namesTarget` text must say the paragraph named the employer or the role "which Eve writes itself". My string says "Eve writes those names itself". Same content.

BLOCKER[gherkin]: none. BLOCKER[designer]: none.

## TL;DR for downstream agents

The deck is `epics/active/EPIC-0009-blocked-claim-detail/copy-deck.md`. The 16 keys are authoritative; Frontend references keys, not prose. `{document}` is replaced with "resume" or "cover letter", and it appears exactly once in each of the eight reason strings. `{count}` is replaced in the overflow strings only. `claim.label` takes no placeholder. The two terms labels are identical by design. No string is pending a Gherkin decision.
