# EPIC-0001 slice 8 copy deck r3: Job Postings paging and Posting filter

(r3) Revision r3 of `copy-deck-slice-08-postings-paging-filter.r2.md` (sha256 `cb293dba94f4324920956095d377c5169da0b327cafac8bdc27cb0d36d3270d7`). Run epic-0001-slice-08d-b, repair wave 1, attempt copy-attempt-2, Copywriter.

**No change.** Copy deck r2 stands in full. Every key, string, char limit and accessibility text is identical, and the count stays at 56 slots (44 new in slice 8, 12 existing). This file only re-pins the inputs and records that WEB-51 is now required. Read r2 for the deck itself; r3 replaces only r2's input pins and the WEB-51 note below.

### New input pins

| Input | sha256 | What changed for copy |
|---|---|---|
| PRD addendum r1 `prd-slice-08d-postings-follow-ups.md` | `44f6807d95630e145a9b17c25a598941a881505fba01afed1f75a21955c59593` | Nothing. The business-development skip rule now normalises punctuation and the space form. That runs on the server only. 8d.25 is now required (N4), and the 500 response is kept on timeout (N2). The PRD still says "No Candidate-visible copy changes". |
| Design spec r4 `design-spec-slice-08-postings-paging-filter.r4.md` | `3c655208cfb0f0f9012ecf486ee52e4fbf18d25b787d19a8f3579cc999058e11` | Nothing. "Copy slots: none added or changed (56 total)." 8d.25 is required. The r3 sentence about a possible `503` is removed; it named no string. |
| Gherkin r1 `postings-page-filter.feature` | `a00bd9babf09a1b588332eb5e343c1c288f8bfb7417cd33e1bcdef4f3cc02508` | WEB-51 drops `@optional` and is tagged `@happy`. "No step, id or quoted string changed." |
| Gherkin r1 `postings-paging-and-filter.feature` | `980aeb8f9deba1c040a2eaa5fa8c7f9e6a830ada759d50eeeb9d749fcf1f85ea` | New cursor rows with non-numeric micros, and summary updates. They add no UI string. The API message "The request is not valid." is unchanged and is not page copy. |
| Gherkin r1 `pre-filter-titles.feature` | `f66a930edeb0e62086660c300b70c436c7a0f6f0726fd7e00f0314f153e9d8b8` | New pass and skip rows. Their quoted text is posting titles and the `not_software_role` code. The reason line stays "Skipped: not a software engineering role." (`postings.list.skipNotSoftware`). |
| Gherkin `role-family-classification.feature` | `fb2854dd0debb8d4d86b9c119cf4d07f3c0b4bd18a4367dfe9ec7a69d31e1c8f` | Unchanged since r2. |

The design spec r2 and copy deck r1 pins in r2's header remain valid, through r2.

### WEB-51 is required (8d.25)

(r3) In r2's existing-slots table, read the Gherkin column for `postings.loadError.alert` and `postings.loadError.retry` ("WEB-49, WEB-51") with WEB-51 as a required scenario. The 1 px alert fix is now part of this slice. It changes the alert's height on coarse pointers only. "Couldn't load this page." and "Try again" are unchanged, and the button label still fits inside the border once the fix lands. Nothing else in r2 called 8d.25 optional or mentioned `503`.

### Gherkin quote check

Every quote added by commit `a052c8d` falls into one of these groups: posting titles, URL or encoded keywords, or the `not_software_role` code. The same commit removes no quoted string. Every UI string the slice 8 and 8d scenarios quote is still in r2 word for word.

### Conflicts

None.

### TL;DR for downstream agents

Copy deck r2 is unchanged and still authoritative; r3 adds only new input hashes. Frontend has no copy work for repair wave 1. The required 8d.25 fix touches layout, not strings. QA asserts the same strings as r2. WEB-51 checks "Couldn't load this page." and "Try again" inside the alert border at 375 px coarse and 1280 px fine, and it is now required. No strings are pending a Gherkin decision.
