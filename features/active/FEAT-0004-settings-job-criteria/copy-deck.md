# EPIC-0004 Copy deck: Job criteria in Settings

Revised r3 (O5, run G8, prd.r4.md AC 4.12): decision on the technology check allowance. No new or changed strings. See "Decision r3: technology check allowance (AC 4.12)" below.

Revised r3a (QA-G8-2): reason 1 of Decision r3 no longer says ordinary postings use none of the allowance; measured use is up to about 30%. Decision and strings unchanged.

Revised r2: save-error conditions follow design-spec.r1.md J2 step 4 (5xx and network failures always show C-JC-SAVE-ERR-NET; the API message is verbatim only for 4xx). Strings unchanged.

Revised r1: Save label is "Save changes" and the tab is "Skipped and excluded" (Gherkin r2); resolved Conflicts removed.

Inputs: `prd.r1.md`, `gherkin/*.feature`, `design-spec.md` (copy slots `C-JC-*`), `DESIGN.md`, `CONTEXT.md`, built copy in `entities/job-posting/model/copy.ts`, `features/edit-contact-details/model/contact-form.ts`, `features/edit-candidate-settings/ui/work-authorization-form.tsx`.

### Voice and tone

Eve's built copy is short, literal and second person. It names the cause and the next step and never apologises. This deck keeps that voice.

| Adjective | Do | Don't |
|---|---|---|
| Plain | "Use 40 characters or fewer for each entry." | "Entry exceeds the maximum permitted length." |
| Exact | "Skipped: core Match 60% is below your 70%." | "This role isn't a great fit." |
| Calm | "Couldn't save your job criteria. Nothing changed. Try again." | "Oops! Something went wrong!!" |

Tone by context:

- **Success.** One word or a fact. "Saved." No exclamation marks.
- **Error.** Cause, then the action that fixes it. Never blame the Candidate ("You entered an invalid value" is out). Say what is allowed, not only what is wrong.
- **Empty.** State the fact and where to look. "None added." No encouragement copy.
- **Destructive confirmation.** None in scope. Removing a chip is local until Save, and tightening criteria deletes nothing.

Mechanics, matching built copy: sentence case; straight quotes; no em dashes, en dashes or parentheses in UI strings; full stop on sentences, none on labels, buttons and badges; "Match" and "Career Profile" capitalised; "job criteria" lower case mid-sentence, "Job criteria" as the section title.

### Glossary

| Term | Use | Avoid | Notes |
|---|---|---|---|
| Job criteria | The section title; "your job criteria" mid-sentence | Filters, preferences, settings (for this group) | PRD AC 7.3. "Filters" never appears in any string. |
| Minimum core Match | The field label | Threshold, match score, minimum score | Inside sentences: "core Match" plus a percent. |
| core Match | "core Match 60%" | Score, fit | Capital M, as in built `copy.ts`. |
| Frameworks | List label | Libraries, stack | One of two lists; behaviour is identical. |
| Technologies | List label; the things named in a posting | Skills (for a posting's stack), tools | Languages, platforms and tools. |
| entry | One item in a list | Tag, chip, keyword, item | "Chip" is a component name, never user-facing. |
| posting | A Job Posting in running text | Job, listing, ad, opening | "Job Postings" stays the page title (built). |
| Eve | The product, as actor | The assistant, the system, we | Built copy uses "Eve" in Settings and "the assistant" in older Match copy; new strings use Eve. |
| ranks / ranked | What happens to a posting that meets the criteria | Shows, approves, accepts | |
| skips / Skipped | What happens to a posting that fails the criteria | Hides, rejects, filters out | Skipped postings stay visible on their tab. |
| mention | A posting naming a technology in its text, verified by quote | Use, require | PRD AC 5.2 requires "doesn't mention". An item Eve drops (AC 4.2, 4.9 to 4.12) is not a mention (r3). |
| re-check | What a save does to postings Eve already found | Re-evaluate, re-run, re-decide | No AI call; user-facing word only. |
| In your criteria | Badge on a matched technology | Match, matched, preferred | Fixed (AC 4.4). |
| Technologies not checked | Badge for no technology data | Unknown, missing, N/A | Fixed (AC 4.5). |
| Add | Put an entry in a list | Insert, create | |
| Remove | Take an entry out of a list | Delete | Nothing is deleted until Save. |
| Save | Store the section | Submit, apply, update | The button reads "Save changes", like the other Settings sections. |

### Copy deck

Char limits are hard maximums for the rendered string with typical variable values; word budgets come from the design spec. "Fixed" means PRD or Gherkin sets the text and it must not change.

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| C-JC-SEC-TITLE | Settings, section heading | always | Job criteria | 12, fixed | job-criteria-settings: "Settings shows the Job criteria section between Work authorization and Contact"; migration: "titled Job criteria" | Never "Filters". |
| C-JC-SEC-DESC | Settings, section description | always | Eve ranks an eligible posting only if it meets these criteria. Saving re-checks the postings Eve already found. | 115 | — | 18 words. |
| C-JC-MATCH-LABEL | Match field label | always | Minimum core Match | 18, fixed | "holds three fields and one \"Save changes\" action" | Accessible name of the input. |
| C-JC-MATCH-SUFFIX | Input addon | always | % | 1 | — | `aria-hidden`; "Percent" in C-JC-MATCH-HELP carries the unit for screen readers. |
| C-JC-MATCH-HELP | Under Match | always | Percent of a role's core responsibilities your Career Profile must cover. The default is 70. | 95 | — | 15 words. |
| C-JC-MATCH-ERR | Under Match | invalid on Save; server field error on Match | Enter a whole number from 1 to 100. | 35, fixed | "refuses anything but a whole number from 1 to 100", "only spaces", "values just outside the range", "A validation error is linked to its field" | Same string for client and server errors. |
| C-JC-FW-LABEL | Legend | always | Frameworks | 10, fixed | "holds three fields" | |
| C-JC-TECH-LABEL | Legend | always | Technologies | 12, fixed | "holds three fields" | |
| C-JC-FW-HELP | Under Frameworks legend | always | Eve ranks postings that mention any one entry from either list. Spellings like React.js count as React. | 105 | — | 17 words. |
| C-JC-TECH-HELP | Under Technologies legend | always | Languages, platforms and tools. Same rule as Frameworks. | 60 | — | 8 words. |
| C-JC-FW-PLACEHOLDER | Frameworks input | empty input | e.g. React | 12 | — | Never replaces the label. |
| C-JC-TECH-PLACEHOLDER | Technologies input | empty input | e.g. TypeScript | 16 | — | |
| C-JC-LIST-COUNT | Beside legend | always | {n} of 20 | 8 | — | Tabular figures. Linked by `aria-describedby`, so screen readers hear it after the list name. |
| C-JC-LIST-ADD | List button | always | Add | 3 | — | Visible label, with `Plus` icon. |
| C-JC-LIST-ADD-SR | List button accessible name | always | Add to {list} | 17 | "Every Job criteria field is labelled and keyboard operable" | {list} = "Frameworks" or "Technologies". |
| C-JC-LIST-EMPTY | Under list input | 0 entries | None added. | 11 | "Both lists can be saved empty" | |
| C-JC-TECH-OFF | Under Technologies | both lists empty | With both lists empty, Eve doesn't skip postings for technology. | 65 | "Both lists can be saved empty" | 10 words. Hidden once either list has an entry. |
| C-JC-CHIP-REMOVE-SR | Chip × accessible name | per chip | Remove {entry} from {list} | 62 | "A list entry can be removed with the keyboard" | {entry} up to 40 chars. |
| C-JC-LIVE-ADDED | Polite live region | after add | Added {entry} to {list}. {n} of 20. | 70 | — | |
| C-JC-LIVE-REMOVED | Polite live region | after remove | Removed {entry} from {list}. {n} of 20. | 74 | — | |
| C-JC-ERR-EMPTY | Under list input | add blank or whitespace-only entry | Enter a name to add. | 20 | "An empty list entry is refused" (empty entry error) | Replaces the Gherkin placeholder "the empty entry error". |
| C-JC-ERR-FULL | Under list input | 21st add | This list is full at 20 entries. Remove one to add another. | 60 | "A 21st entry is refused" (21st-entry error) | Replaces "the 21st-entry error". Each list has its own limit, so "This list" is accurate. |
| C-JC-ERR-LONG | Under list input | entry over 40 chars after trimming | Use 40 characters or fewer for each entry. | 42 | "An entry of 41 characters is refused" (over-40-characters entry error) | Replaces "the over-40-characters entry error". Matches built "Use 120 characters or fewer…". |
| C-JC-ERR-CHARS | Under list input | disallowed character | Use only letters, digits, spaces and these symbols: . + # - / _ | 64 | "List entries with disallowed characters are refused"; "A validation error is announced by a screen reader" (disallowed-characters entry error) | Replaces "the disallowed-characters entry error". No final full stop on purpose: a trailing "." would read as one more allowed symbol. If the Architect confirms ASCII-only letters (design-spec open question 4), change "letters" to "letters A to Z"; no Gherkin step quotes "letters". |
| C-JC-ERR-DUP | Under list input | duplicate in either list after normalisation | Already in your list. | 21, fixed | "An entry equal to an existing entry in either list after normalisation is refused" | Same text when the match is in the other list (AC 3.3). |
| C-JC-ERR-DUP-SERVER | Under list | server 400 duplicate at a position | "{entry}" repeats another entry. Remove one to save. | 60 | AC 3.7 (API scenarios assert code and field only) | Straight quotes around the entry. Shown only if the client check missed it. |
| C-JC-SAVE | Primary button | idle | Save changes | 12, fixed | "exactly one \"Save changes\" action"; "each receive focus in that order" | Matches the other built Settings sections. |
| C-JC-SAVING | Primary button | pending | Saving… | 7 | — | Built pattern; single ellipsis character. |
| C-JC-SAVED | Toast | success | Saved. | 6, fixed | "The Candidate saves new Job criteria" and every save scenario | |
| C-JC-SAVE-ERR-API | Alert above Save | 4xx except 401 and 409, with `error.message` and no field mapping; never for 5xx | {error.message} | — | "A failed save shows the API error and keeps the unsaved input"; CSRF and session scenarios | Rendered verbatim as the `AlertTitle`. No wrapper, prefix or title of our own. Examples it will carry: "The request is missing a valid CSRF token.", "Sign in to continue." |
| C-JC-SAVE-ERR-NET | Alert above Save | any 5xx, whatever its message; any network failure; 4xx without `error.message` | Couldn't save your job criteria. Nothing changed. Try again. | 60 | same | C-ERR-2 form. |
| C-JC-CONFLICT | Alert above Save | 409 without a message | Job criteria changed elsewhere. Reload to see the saved values. Your edits here aren't saved. | 95 | — | Defensive only (AC 1.4). A 409 `message` replaces this string. |
| C-JC-CONFLICT-ACTION | Alert action | 409 | Reload job criteria | 19 | — | |
| C-JC-SKIP-WEAK | Postings row and detail reason | `weak_core_match` | Skipped: core Match {p}% is below your {t}%. | 45, fixed | postings-page: "The \"Skipped and excluded\" tab shows each Job criteria skip with its reason line"; criteria-decision; re-decision-on-save; migration | {p} = floor(covered ÷ total × 100); {t} = the decision's stored threshold. Dashboard only; the daily email keeps "weak core Match" (AC 5.9). Fallback when numbers are missing: built C-SKIP-4 "Skipped: core Match isn't strong enough." |
| C-JC-SKIP-TECH | Postings row and detail reason | `technology_mismatch` | Skipped: doesn't mention your frameworks or technologies. | 57, fixed | postings-page, criteria-decision, re-decision-on-save, daily summary email | PRD text kept; Gherkin quotes it in five places, so no refinement. Same line in the daily email (AC 5.9). |
| C-JC-ROW-NOTCHECKED | Postings row badge | ranked, criterion on, no technology data | Technologies not checked | 24, fixed | "A posting marked 'Technologies not checked' appears in Ranked" | `CircleDashed` icon `aria-hidden`. |
| C-JC-EMPTY-TITLE | Ranked tab empty state | AC 6.3 holds | No postings meet your job criteria. | 35, fixed | "The Ranked tab names the Job criteria when they are the reason it is empty" | h2. |
| C-JC-EMPTY-BODY | Ranked tab empty state | AC 6.3 holds | Skipped ones are on the Skipped and excluded tab, each with its reason. Nothing was deleted. | 92 | — | 16 words. Names the built tab label "Skipped and excluded" (postings-page.feature r2). |
| C-JC-EMPTY-ACTION | Ranked tab empty state link | AC 6.3 holds | Change job criteria | 19, fixed | "The 'Change job criteria' link opens the Job criteria section in Settings" | Links to `/settings#job-criteria`. |
| C-JC-TECH-TITLE | Posting detail section | evaluated, and not (no data and criterion off) | Technologies mentioned | 22, fixed | "The posting detail page lists verified technologies…"; criteria-decision "still shows Technologies mentioned" | |
| C-JC-TECH-EDIT | Posting detail section action | criterion on or list non-empty | Change job criteria | 19 | — | Reuses the empty-state link text so one destination has one name. |
| C-JC-TECH-IN | Posting detail row badge | criterion on, technology matches | In your criteria | 16, fixed | "A technology that matches the Candidate's criteria is marked" | Hidden when both lists are empty (AC 3.6). |
| C-JC-TECH-MATCHCOUNT | Posting detail summary | criterion on, m ≥ 1 | {m} of {n} are in your criteria. | 34 | — | When m = 1: "1 of {n} is in your criteria." |
| C-JC-TECH-NOMATCH | Posting detail summary | criterion on, n ≥ 1, m = 0 | None of these is in your criteria. | 34 | — | |
| C-JC-TECH-NONE | Posting detail | valid empty technology list | None found in the posting. | 26 | technology-extraction: "…stores an empty list, not missing data" | Same string as the built Match "None found in the posting." |
| C-JC-TECH-NOTCHECKED | Posting detail badge | no data, criterion on | Technologies not checked | 24, fixed | "A posting evaluated before this epic has no technology data" | |
| C-JC-TECH-NOTCHECKED-BODY | Posting detail note | no data, criterion on | Eve checked this posting before it read technologies, so the technology rule wasn't applied. It gets them on its next check. | 125 | — | 21 words. |
| C-JC-TECH-SHOWALL | Posting detail toggle | n > 12, collapsed | Show all {n} | 12 | — | |
| C-JC-TECH-SHOWLESS | Posting detail toggle | expanded | Show less | 9 | — | Built `showLess`. |
| C-JC-TECH-QUOTE-SR | Quote prefix, sr-only | per technology row | From the posting: | 17 | — | |

Existing copy affected (not new slots): built `jobPostingCopy.skip.weak` ("Skipped: core Match isn't strong enough.") stays only as the `weak_core_match` fallback and for the daily email's existing wording. `skip.noCore` is unchanged for `no_core_responsibilities`.

### Decision r3: technology check allowance (AC 4.12)

Decided by the Copywriter, delegated by the Candidate (DECISIONS.md "Answers 2026-10-22T16:40Z", O5).

**(a) AC 4.12 wording.** Recorded in prd.r4.md. The PRD calls the limit an "allowance" of 50,000 "checks", not a "comparison budget", so the AC reads in the same plain terms as AC 4.9 to 4.11. The Candidate never sees the word or the number: the allowance is internal and has no UI.

**(b) What the Candidate sees.** Nothing new. C-JC-SKIP-TECH, "Skipped: doesn't mention your frameworks or technologies.", stands for a posting skipped after allowance drops. The detail page shows what it shows today: the kept technologies under C-JC-TECH-TITLE, or C-JC-TECH-NONE when none were kept.

Reasons:

1. **Who hits it.** Only a posting whose own text is built to waste checks (SEC-016). Ordinary postings use a small part of the allowance (measured up to about 30% for a realistic 40-item answer of long prose quotes) and keep every item. A message would explain an event the Candidate should never meet, about a posting that is hostile to them.
2. **The line stays true.** "Mention" in this product means a mention Eve verified by quote (glossary row "mention", CONTEXT.md "Technology"). An allowance drop leaves the posting with no verified mention of the Candidate's entries, so "doesn't mention" holds in Eve's sense. A quote-verification failure (AC 4.2) or the 64-occurrence bound (AC 4.11) gives the same skip with the same line, and the allowance should not be the one drop that gets its own wording.
3. **A different line would mislead.** Wording such as "Eve couldn't finish checking this posting's technologies" invites the Candidate to treat a hostile posting as worth a manual look, and it reads like C-JC-ROW-NOTCHECKED, which means the opposite outcome (not skipped). Mixing the two would blur AC 4.5.
4. **The fix lives elsewhere.** If the allowance drops real postings, the answer is to raise the constant or reorder checks (SEC-016 optional hardening), which the `technologyItemsDroppedByBudget` log count shows during the Open question 3 review. Copy cannot fix it.
5. **Fixed text.** C-JC-SKIP-TECH is fixed by PRD AC 5.2 and quoted in five Gherkin places and the daily email (AC 5.9). A variant would need a new skip reason or detail field, a contract change, for no Candidate benefit.

**(c) Visible changes.** None. No BLOCKER raised.

Revisit when: the Open question 3 review finds `technologyItemsDroppedByBudget > 0` on a posting a person judges ordinary. Then the allowance or check order changes first; copy changes only if a drop can still reach ordinary postings.

### Launch copy

**Not in scope**

### Accessibility text

| Element | Accessible text | Notes |
|---|---|---|
| Match input | Name "Minimum core Match"; description C-JC-MATCH-HELP, plus C-JC-MATCH-ERR when shown | "%" addon is `aria-hidden`. |
| Frameworks input | Name "Frameworks" (legend); description C-JC-FW-HELP, C-JC-LIST-COUNT, entry error when shown | Name equals the visible label (AC 1.5). |
| Technologies input | Name "Technologies"; description C-JC-TECH-HELP, C-JC-LIST-COUNT, C-JC-TECH-OFF when shown, entry error when shown | |
| Add buttons | "Add to Frameworks", "Add to Technologies" (C-JC-LIST-ADD-SR) | Visible text stays "Add". |
| Chip list `ul` | `aria-label` "Frameworks" / "Technologies" | |
| Chip × button | "Remove {entry} from {list}" (C-JC-CHIP-REMOVE-SR) | `X` icon `aria-hidden`. |
| Live region | C-JC-LIVE-ADDED / C-JC-LIVE-REMOVED | Polite; errors use `FieldError` `role="alert"` instead. |
| Save button while pending | "Saving…" with `aria-busy` | |
| Row badge icon | `CircleDashed` `aria-hidden`; badge text "Technologies not checked" | |
| Empty-state icon | `ListChecks` `aria-hidden` | Decorative. |
| Technology row, matched | `aria-label` "{name}, in your criteria" | Lower case "in" mid-label. |
| Technology quote | sr-only prefix "From the posting:" (C-JC-TECH-QUOTE-SR) | |
| `Check` icon on "In your criteria" | `aria-hidden` | Text carries the meaning. |
| Show all toggle | "Show all {n}" / "Show less", with `aria-expanded` | |

### Conflicts

None.


### TL;DR for downstream agents

The deck lives at `epics/active/EPIC-0004-settings-job-criteria/copy-deck.md`; slot keys are authoritative, so Frontend should put these strings in a `jobCriteriaCopy` object keyed by slot and extend `jobPostingCopy` with `C-JC-SKIP-WEAK`, `C-JC-SKIP-TECH` and the detail strings. Fixed strings ("Job criteria", "Saved.", "Enter a whole number from 1 to 100.", "Already in your list.", the two skip lines, "Technologies not checked", "In your criteria", "Technologies mentioned", the empty-state title and link) must match byte for byte. The four AC 3.2 entry errors are new: "Enter a name to add.", "This list is full at 20 entries. Remove one to add another.", "Use 40 characters or fewer for each entry.", "Use only letters, digits, spaces and these symbols: . + # - / _". API error messages render verbatim with no wrapper. The Save button reads "Save changes" and the tab is "Skipped and excluded". Gherkin r3 quotes these strings; QA asserts the deck text. The word "Filters" appears nowhere. Revised r3 adds no strings: postings skipped after the AC 4.12 allowance runs out use C-JC-SKIP-TECH unchanged.
