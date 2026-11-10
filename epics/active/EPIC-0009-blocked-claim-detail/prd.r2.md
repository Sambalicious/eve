# EPIC-0009 Blocked claim detail: PRD, revision 2

## Revision 2

Binding input: `owner-decisions.md` (OD-1 taxonomy, OD-2 Generate again, OD-3 base). Where revision 1 and OD-1 differ, OD-1 wins. Base unchanged: `origin/main` at `3d36603b`. Every validator line number below was re-checked on that base for this revision.

| # | What changed | Why |
|---|---|---|
| R2-1 | The fourteen failure kinds become the **eight in OD-1**: `unsupported_terms`, `number_order`, `no_fact`, `contact_detail`, `names_target`, `unknown_fact`, `not_confirmed`, `fallback`. Seven are stored values. `fallback` is never stored: it is what the web shows for a null or unknown stored kind. | OD-1: one kind per remedy a Candidate can act on. OD-1's table has eight rows, the eighth being the fallback. No ninth kind exists. |
| R2-2 | The path table (P1 to P15) is kept so no path is lost. Only its Kind column changes. P4 to P10 (`unsourced_quote`, `completion_word`, `gap`, `role_noun`, `borrowed_name`, `posting_term`, `support_inflation`) now map to `unsupported_terms`. P11 and P12 always map to `not_confirmed`, whether or not the line cites facts. The derivation rule is rewritten to match. | OD-1 kind 1 and kind 7. |
| R2-3 | `meaning_unconfirmed` is renamed `not_confirmed`. Section 9 revised: **9.1, 9.3, 9.4, 9.5 revised**; 9.2 and 9.6 keep their meaning under the new name. `not_confirmed` never shows a list, including the P12 scope verbs that revision 1 listed. | OD-1: `not_confirmed` replaces `meaning_unconfirmed`, never shows a list, never says a word is missing. |
| R2-4 | Section 10 now describes the rules folded into `unsupported_terms`, not separate kinds. **10.2 to 10.8 are retired** and their ids are not reused. **10.1 and 10.9 revised. 10.10 unchanged. New 10.11** (gap keyword display) **and 10.12** (quotation display) carry over the display rules from retired 10.4 and 10.8. The two `posting_term` message variants (old 10.6) are dropped. | OD-1 consequence 1. The specifics now come from the terms, not from a message per rule. |
| R2-5 | **New 1.10**: the term-list label is neutral and may not say "no fact supports these". **New 1.11**: only `unsupported_terms`, `number_order` and `no_fact` show a term list. Every other kind and the fallback show none. | OD-1 "Terms shown" column, and the neutral-label consequence. |
| R2-6 | Truth rules restated in one place, above section 1. **1.1 revised**: the `unsupported_terms` message must be true for all eight rules it covers. **3.2 and 4.2 revised**: they must not tell the Candidate to add a fact (5.2 already said so). Derived rule: in v1 no message tells the Candidate to add a fact (see "Truth rules" for why this extends OD-1's list of four). | OD-1 consequences 4 to 6. |
| R2-7 | **1.8 revised**: `no_fact` is P14 only. P11 and P12 with no cited facts are `not_confirmed`. **1.2 revised** only to point at 10.11 and 10.12 instead of retired 10.4 and 10.8. **8.7 revised** (copy slots for eight kinds, one neutral label, no variants). **8.9 revised** (seven stored values). Stories 1, 9 and 10 reworded. Goals reworded. | Follows from R2-1 to R2-5. |
| R2-8 | Architect inputs **A1 and A2 withdrawn**: no message depends on whether the line cites facts or on the line kind any more. Open question 1 ("fourteen kinds, or fewer?") is closed by OD-1 and removed. The rest are renumbered 1 to 4. | OD-1 removed the only messages that needed them. |
| R2-9 | **Unchanged**: section 7 (validator unchanged, 7.1 to 7.7), section 11 (Generate again, OD-2, 11.1 to 11.8), section 6 (old rows), 8.1 to 8.6, 8.8, 8.10, 8.11, sections 2 to 5 apart from 3.2 and 4.2. | OD-2 confirms section 11. The validator constraints are not affected by the taxonomy. |

**AC movement at a glance** (every id not listed here keeps its revision 1 number and meaning)

| AC | Status in r2 |
|---|---|
| 1.1 | Revised: covers eight paths; message is "claims more than the cited facts support", not "words the cited facts don't state" |
| 1.2 | Revised: cross-references only (10.4 → 10.11, 10.8 → 10.12) |
| 1.8 | Revised: `no_fact` is P14 only; no carve-out for P11 and P12 |
| 1.10 | New: neutral term-list label |
| 1.11 | New: which kinds show a list |
| 3.2, 4.2 | Revised: may not tell the Candidate to add a fact |
| 8.7 | Revised: copy slots for the eight kinds |
| 8.9 | Revised: closed set of seven stored values |
| 9.1, 9.3, 9.4, 9.5 | Revised: `not_confirmed`; no list ever; no cited-facts carve-out |
| 10.1, 10.9 | Revised: P4 to P10 recorded and tested as `unsupported_terms` |
| 10.2 to 10.8 | Retired (ids not reused) |
| 10.11, 10.12 | New: gap keyword display, quotation display |

Inputs, unchanged from revision 1: `run-brief.md` (owner request, reproduction, approved scope; its "Current behaviour, by file" table describes the stale checkout and is superseded). EPIC-0001 `gherkin/tailored-documents.feature` (AC 5.3 to 5.5), EPIC-0001 `design-spec.r4.md` (F5, `C-DOC-3`, `C-DOC-7`), EPIC-0012 `epics/active/EPIC-0012-tailoring-rules`. Code on `origin/main` at `3d36603b`: `apps/api/src/documents/document-claims.ts`, `documents.service.ts` (`generate`), `documents.repository.ts` (`startGenerating`, `markBlocked`, `recordDocuments`, `markFailed`, `markPaused`, `resetInterrupted`), `apps/api/src/career-profile/claim-check.ts`, `company-direction.ts`, `contact-detail.ts`, `records/details-deletion.ts`, migration `0005-applications-documents.ts`, `packages/contracts/src/documents.ts`.

### Problem statement

When the Tailored Documents guardrail (AC 5.3) blocks a resume or cover letter, the Candidate sees "Document blocked", one sentence saying the document "included a claim with no matching Career Profile fact", and the whole failing paragraph. The paragraph can be 45 words long while the failure is one word. In the owner's reproduction (Reddit, "Frontend Engineer, Ads"), the paragraph was blocked because of the single word "remote". The owner's reaction was "I dont know what it means".

On main the sentence is often wrong. The validator has fifteen failure paths. Some block a word or number the cited facts don't state. Others block contact details, naming the employer or role, citing a fact Eve didn't generate from, numbers in the wrong order, borrowing from the job posting, overstating a supporting role, completion words next to a quoted goal, an untraceable quotation, or a reworded line the meaning check did not confirm even though every word is supported. Even for the word case, "no matching Career Profile fact" overstates it: the validator compares a line only with the facts it cites, so the word may be in another fact.

Today only the paragraph is stored; the reason, the hard-fail code and the failing words are thrown away. And the Candidate cannot act on a block: "Generate again" on a blocked Application fails, because moving it to `generating` breaks a database constraint. The owner's Reddit Application is stuck in that state. The guardrail is a safety control and is doing its job. The alert must say truthfully what kind of problem stopped the document, show the failing words or numbers when they help, and the Candidate must be able to try again.

### Goals

- A Candidate looking at a blocked Application can see which words or numbers caused the block, when the validator identifies them and the kind shows a list, without reading the paragraph word by word.
- Every one of the fifteen validator failure paths maps to one of OD-1's eight kinds, and each kind's message is true for every path it covers.
- A blocked Application can be generated again and reaches documents, a new block or another failure, including Applications blocked before this release (the owner's Reddit Application is the acceptance case).
- Applications already in `documents_blocked` before this release still show a correct alert with their stored paragraph, and nothing breaks.
- The validator blocks exactly the same documents, with exactly the same `ok`, `reason`, `claim`, `unsupported` and `hardFail` as before. Only what is recorded and shown changes, plus the one state-transition fix.

### Non-goals

- Editing a blocked document, the failing paragraph or a claim in place, or approving a claim from the alert.
- Automatic repair or regeneration after a block. The only change to "Generate again" is that it works from `documents_blocked` (section 11). Its gating, its button and what it generates are unchanged, and nothing regenerates on its own: no migration, job or deploy step starts a generation.
- Changing the Career Profile, which facts are approved, or the Career Profile UI.
- Changing the validator's accept or block decisions, its check order, its word lists or thresholds (`DOCUMENT_CLAIM_WORDS`, everyday words, openers, `ROLE_NOUNS`, `POSTING_TERM_LIMIT`, completion words, technology labels, quotation rules), the meaning-check prompt, or the repair steps (`fallBackToFactWording`, `dropUnsupportedSentences`, `settleCappedLetter`, keyword cap, density repair). Also out: weakening or replacing `application_blocked_pair`, the status badge `C-DOC-7`, the daily summary email's "document validation blocked" line, the `/documents` table, backfilling old rows, a separate message per hard-fail code, and merge, deployment or a release verdict.

### Future backlog

- **Add the missing fact from the alert** — a link that opens the Career Profile with the term pre-filled as a draft fact.
  - *Why it was deferred*: changes the Career Profile flow and its approval rules, which this epic excludes. It would also be wrong advice for most paths in `unsupported_terms` (posting borrowing, quotations, completion words, support verbs).
  - *Why it's worth picking up*: when the word is true ("remote") and the path is P15, adding it is the Candidate's next step.
  - *Rough prerequisite*: this epic's stored terms; the stored `hardFail` code or a finer internal kind to know the path was P15; a Career Profile "draft from suggestion" path; the whole-profile check below.
- **Say whether any approved fact states the term** — check the failing term against the whole approved Career Profile, so the alert can say "your Career Profile doesn't state this" or "another fact states this; the paragraph didn't cite it".
  - *Why it was deferred*: new output beyond the validator; v1 messages stay true without it.
  - *Why it's worth picking up*: tells the Candidate whether to edit the profile or just retry.
  - *Rough prerequisite*: this epic.
- **Finer wording within `unsupported_terms`** — a short per-rule hint (posting borrowing, quotation, supporting role) under the shared message.
  - *Why it was deferred*: OD-1 fixes one message per remedy; the terms carry the specifics in v1.
  - *Why it's worth picking up*: if v1 data shows Candidates still don't understand P4 to P10 blocks.
  - *Rough prerequisite*: this epic live; storing the `hardFail` code alongside the kind (Architect's choice, not required by v1).
- **Keep the blocked document for review** — retain the blocked resume or cover letter (not downloadable, not submittable) so the paragraph can be read in context.
  - *Why it was deferred*: blocked files are deleted today (`removeFiles` after `markBlocked`); keeping them is a storage, retention and AC 10.3 deletion change.
  - *Why it's worth picking up*: context explains a block better than one paragraph.
  - *Rough prerequisite*: a retention decision and a non-submittable document state.
- **Regenerate without the failing sentence** — feed the stored kind and terms into the next generation.
  - *Why it was deferred*: auto-regeneration and prompt changes are out of scope; it risks teaching the model to dodge the guardrail.
  - *Why it's worth picking up*: fewer repeat blocks and fewer AI calls spent on them.
  - *Rough prerequisite*: this epic's stored kind and terms; data on repeat-block rates.
- **Point at the exact contact detail or target name** — have the validator return which email, phone, contact line, employer or role words triggered `contact_detail` or `names_target`.
  - *Why it was deferred*: needs new outputs from `containsContactDetail` and `namesTarget`; the kind alone already makes the message true.
  - *Why it's worth picking up*: completes "show the offending word" for every kind.
  - *Rough prerequisite*: this epic.
- **Say whether the meaning check refused or was unavailable** — split `not_confirmed` into "the check said no" and "the check did not run or failed".
  - *Why it was deferred*: the validator only knows whether a verdict exists for the line, not why one is missing (Architect input A3).
  - *Why it's worth picking up*: "try again" is the right advice when the check was unavailable, less so when it refused.
  - *Rough prerequisite*: this epic; per-line meaning-check outcomes.
- **Block reasons in the daily summary and block-reason reporting** — name the kind in the email, and count blocks by kind and term across Applications.
  - *Why it was deferred*: separate surfaces; reporting needs v1 data and the Data Analyst role, which is not enabled.
  - *Why it's worth picking up*: the Candidate learns what to fix without opening the dashboard; the owner sees which rule causes most blocks.
  - *Rough prerequisite*: this epic's stored kind, live for some weeks.

### Target users

The Candidate (today, mainly the owner) who runs Eve to apply for jobs and opens an Application detail page after it stops at `documents_blocked`. They trust the guardrail but need to know in seconds whether the paragraph claimed more than its facts support, got numbers out of order, broke a fixed rule (contact details, naming the employer, citing an unknown fact), or was a rewording Eve couldn't confirm (worth retrying). Then they need "Generate again" to work. They are not reading the validator's source.

### User stories

1. As a Candidate, I want the blocked alert to say the paragraph claimed more than the facts it cites support, and to show the words or numbers involved, so that I can tell at a glance what went wrong.
2. As a Candidate, I want a number-order block explained as a number-order problem, so that I don't go looking for a number my facts already have.
3. As a Candidate, I want a contact-detail block to say it was about contact details, so that I know my Career Profile is not missing anything.
4. As a Candidate, I want a block for naming the employer or role to say so, so that I understand it's a rule about who writes that sentence, not a missing fact.
5. As a Candidate, I want a block for citing a fact Eve didn't generate from to say so, so that I know an unknown fact was involved.
6. As a Candidate with an Application blocked before this change, I want its alert to still make sense, so that old Applications aren't broken or misleading.
7. As the owner, I want the guardrail to block exactly what it blocked before, so that better messages don't weaken or tighten a safety control.
8. As a Candidate with a blocked Application, I want "Generate again" to work, so that I can get documents or a new, accurate block instead of being stuck.
9. As a Candidate, I want a block caused by the meaning check to say the check didn't confirm the paragraph, without listing words or saying anything is missing, so that I don't go looking for a word that is already there.
10. As a Candidate, I want a block from one of Eve's tailoring rules (borrowing from the job posting, overstating a supporting role, a quotation, a completion word next to a quoted goal) to use the same "claims more than the cited facts support" message and show me the flagged words, so that I see what Eve refused without needing a separate explanation for each rule.

### Validator paths and failure kinds

**Every `ok: false` the Candidate can see** comes from `validateDocument` (`document-claims.ts:233`). It returns the first failing line's `checkLine` result unchanged. Other exported functions call `checkLine` only to repair or count lines and never store a block. One service path turns a block into `documents_failed` / `provider_error` instead (R16, `documents.service.ts:432`). It stays as it is and produces no alert.

**The eight kinds (OD-1)**

| # | Kind | Paths | Term list | Remedy it signals |
|---|---|---|---|---|
| 1 | `unsupported_terms` | P4 to P10, P15 | Yes, with overflow | The paragraph claims more than its cited facts support |
| 2 | `number_order` | P13 | Yes (the paragraph's numbers), with overflow | Numbers must come from one cited fact, in its order |
| 3 | `no_fact` | P14 | Yes, when any can be shown | The paragraph pointed to no Career Profile fact |
| 4 | `contact_detail` | P1 | No | Contact details belong only in the header |
| 5 | `names_target` | P3 | No | Eve writes the employer or role itself |
| 6 | `unknown_fact` | P2 | No | The paragraph cited a fact Eve didn't generate from |
| 7 | `not_confirmed` | P11, P12 | No, never | The meaning check did not confirm a reworded paragraph |
| 8 | `fallback` | None stored: Applications blocked before this release, or a stored or derived cause this build does not know | No | None named |

**Every return path, mapped**

| Path | `document-claims.ts` | Condition | `reason` | `hardFail` | `unsupported` holds | Kind |
|---|---|---|---|---|---|---|
| P1 | 448 | email, phone (7+ digits, not a year range) or an identifying contact line | `contact_detail` | none | `[]` | `contact_detail` |
| P2 | 449 | a cited fact ID is not in the approved, contact-filtered fact map | `unknown_fact` | none | `[]` | `unknown_fact` |
| P3 | 450 | cover letter only: the line contains the whole employer name or the whole role title | `names_target` | `names_target` | `[]` | `names_target` |
| P4 | 456 | not a heading or education line: a quotation, or a lone or unbalanced mark, that no source backs | `unsupported_claim` | `unsourced_quote` | `[sentence or quoted span]`, raw text from the line | `unsupported_terms` |
| P5 | 470 | letter paragraph with a stripped direction quote: a completion word outside the quote | `unsupported_claim` | `completion_word` | `[word]`, lower case | `unsupported_terms` |
| P6 | 475 | posting guard: an ATS gap keyword in the line that the cited facts don't state | `unsupported_claim` | `gap` | `[keyword]`, keyword form; matched by stems in any order, so it may not appear verbatim | `unsupported_terms` |
| P7 | 477 | posting guard: a role noun (posting title's last word or `ROLE_NOUNS`) the cited facts don't state | `unsupported_claim` | `role_noun` | `[word]`, ATS-normalised | `unsupported_terms` |
| P8 | 481 | posting guard: a word the posting only writes capitalised, which the cited facts don't state | `unsupported_claim` | `borrowed_name` | `[word]`, lower case, dotted acronyms joined | `unsupported_terms` |
| P9 | 483 | posting guard: more than `POSTING_TERM_LIMIT` (2) posting terms, or any in a heading, skills or education line | `unsupported_claim` | `posting_term` | `[words]`, lower case | `unsupported_terms` |
| P10 | 489 | every cited fact's wording opens with a support verb and the line's first verb is not one | `unsupported_claim` | `support_inflation` | `[verb]`, lower case | `unsupported_terms` |
| P11 | 504 | every word and number supported, numbers fit one fact, no scope verb, but the line is a reword (not mechanical) with no meaning-check verdict | `unsupported_claim` | none | `[]` | `not_confirmed` |
| P12 | 506 | every word supported, but an unjudged reword uses scope verbs | `unsupported_claim` | none | `[scope verbs]`, lower case (stored or not, never shown) | `not_confirmed` |
| P13 | 506 | every word and number supported, no scope verb, but the numbers don't come from one cited fact in its order (CR4-01) | `unsupported_claim` | `number` | every number in the line (after any direction quote is stripped), internal form | `number_order` |
| P14 | 508 | words or numbers unsupported and the line cites no facts (`unsupported` is never empty here) | `no_fact` | none | `[terms]`, internal form | `no_fact` |
| P15 | 509 | words or numbers the cited facts (with their section headings) don't state | `unsupported_claim` | `claim_word` | `[terms]`, internal form | `unsupported_terms` |

P11 and P12 map to `not_confirmed` whether or not the line cites facts. The `not_confirmed` message ("the meaning check did not confirm this paragraph") is true either way, so the validator does not need to report whether the line cites facts.

**How the kind is worked out.** Use `reason` first: `contact_detail`, `unknown_fact`, `names_target` and `no_fact` map to the kind of the same name. For `unsupported_claim`, use `hardFail`: `claim_word`, `unsourced_quote`, `completion_word`, `gap`, `role_noun`, `borrowed_name`, `posting_term` and `support_inflation` map to `unsupported_terms`; `number` maps to `number_order`; no `hardFail` maps to `not_confirmed`. Any other combination (for example `unsupported_claim` with `names_target`, or a code a later validator adds) stores no kind, and the alert shows `fallback` (AC 10.10).

### Acceptance criteria

Terms used below. **Failing terms**: the values the validator returns in `unsupported`, shown as they are written in the paragraph (AC 1.2 to 1.4) unless an AC says otherwise. **Term list**: the failing terms as shown in the alert, under the term-list label. **Alert**: the `C-DOC-3` destructive alert on the Application detail page. **The cited facts**: the facts the failing paragraph cites. Copy IDs are assigned by the Designer and Copywriter; the slots are listed in AC 8.7.

**Truth rules (apply to every message, label and kind).**

- T1. No message or label may say or imply something the path does not establish. Each kind's message must be true for **every** path that maps to it in the table above.
- T2. No kind may say or imply that the Career Profile as a whole lacks a word, number or fact. The validator checks only the cited facts (plus their section headings). Messages speak of "the facts this paragraph cites" or an equivalent; `no_fact` speaks of the paragraph citing no fact.
- T3. The `unsupported_terms` message must be true for all eight rules it covers (P4 to P10, P15). OD-1's intended reading is that the paragraph "claims more than the facts this paragraph cites support"; the Copywriter owns the final string. It must not say the words are missing from, or not stated in, the cited facts, because for P10 the verb may appear in them, for P4 the quoted words may, and for P5 and P9 the rule is about placement or count.
- T4. `not_confirmed` never says a word or number is missing or unsupported, never shows a list, and never tells the Candidate to add a fact.
- T5. `contact_detail`, `names_target`, `unknown_fact` and `not_confirmed` must not tell the Candidate to add a fact (OD-1). Derived for v1: `unsupported_terms`, `number_order` and `no_fact` must not either. Adding a fact cannot fix P4, P5, P9, P10 or P13, and for P14 the paragraph cited nothing, so "add a fact" is not true for every path in those kinds (T1). The owner can overturn this for a phrasing that stays true for every path.
- T6. No message may say the rest of the paragraph passed every check. The validator stops at the first failure in a line (P12 can hide a number-order problem, P4 can hide a P15 word).

**1. The paragraph claims more than its cited facts support (stories 1, 10)**

- [ ] 1.1 **(revised)** For failure kind `unsupported_terms` (P4 to P10, P15), the alert shows the `unsupported_terms` reason message, the existing claim line with the failing paragraph, and the term list. The message is the same for all eight paths and is true for each of them (T3). It does not say the Career Profile lacks the terms (T2) and does not tell the Candidate to add a fact (T5).
- [ ] 1.2 **(revised, cross-references only)** Each failing term is shown as it is written in the paragraph (same characters, any case), not in the validator's internal form. "June 2021" is not shown as "6"; "1.5m" is not shown as "1500000"; "Present" is not shown as an internal value; "E.S.G." is not shown as "esg". A test asserts that every shown term occurs in the shown paragraph (case-insensitive). This applies to every kind with a term list, with the specifics in AC 10.11 (gap keyword) and 10.12 (quotation).
- [ ] 1.3 Terms are de-duplicated case-insensitively and listed in the order they first appear in the paragraph. Words and numbers are shown together in that order.
- [ ] 1.4 A failing term that cannot be located in the paragraph is left out rather than shown in internal form. If no term can be located, the alert shows the reason message and the claim line with no term list (no empty list, no empty quotes). The reason message must still be true without the terms.
- [ ] 1.5 The owner's reproduction, run as a test: the Reddit paragraph "I work well in remote teams. I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%." with the two cited facts from `run-brief.md`, no posting guard and no meaning-check verdict, is blocked as `unsupported_claim` / `claim_word` with failure kind `unsupported_terms` and the single shown term "remote". The run-brief verified this on the stale checkout. The backend test must confirm it on this base before the Gherkin example is fixed.
- [ ] 1.6 At least 10 failing terms are stored and shown. If the Architect sets a cap and a paragraph exceeds it, the alert says how many more exist (overflow slot) rather than silently dropping them. This applies to every kind with a term list.
- [ ] 1.7 Failing terms are identifiable without colour: they are readable as text by a screen reader in the alert's reading order and pass the existing contrast rules. If the Designer marks terms inside the paragraph rather than listing them, they must not imply that one occurrence failed when the term occurs more than once and no position is known (Architect input A4).
- [ ] 1.8 **(revised)** Failure kind `no_fact` is P14 only. It has its own reason message, which says the paragraph pointed to no Career Profile fact. It shows the failing terms per 1.2 to 1.7 when any can be located, and otherwise the message alone (1.4). It does not say the Career Profile lacks the terms (T2). P11 and P12 are never `no_fact`, even when the line cites no facts (they are `not_confirmed`).
- [ ] 1.9 The `unsupported_terms` message stays true when the term is a posting word the judge did not accept, or when only listed skills, titles, qualifications, capitalised words or numbers remain after a meaning-check verdict (`factClaimsMissing` with `meaningChecked`). A test covers one line of each sort.
- [ ] 1.10 **(new)** The term-list label is neutral. It may not say "no fact supports these", "missing", "not in your Career Profile", "not stated" or anything equivalent, because `unsupported_terms` covers rules where the cited facts may contain the word (P4, P10). It has singular and plural forms, and a numbers form for `number_order`. `no_fact` uses the same neutral label (it may have its own wording if that is also neutral).
- [ ] 1.11 **(new)** A term list appears only for `unsupported_terms`, `number_order` and `no_fact`. `contact_detail`, `names_target`, `unknown_fact`, `not_confirmed` and `fallback` show no term list, even if terms were stored or the validator returned values (P12 scope verbs). A web test renders each of the five with stored terms present and asserts no list and no overflow line.

**2. Number order (story 2)**

- [ ] 2.1 A number-order block (P13, `hardFail: "number"`) is recorded as failure kind `number_order`, distinct from `unsupported_terms`, even though the `reason` for both stays `unsupported_claim`.
- [ ] 2.2 The alert shows the `number_order` reason message, the claim line and the paragraph's numbers (as written, per 1.2 to 1.4). The message must not say any number is missing from the cited facts or the Career Profile. It says the numbers must all come from one cited fact, in the order that fact gives them. It must not claim which numbers are out of order (the validator returns all of them).
- [ ] 2.3 Test: "I cut our release cycle from 2 days to 3 weeks" citing only the fact "Cut our release cycle from 3 weeks to 2 days" is shown as `number_order` with the numbers "2" and "3". The backend test confirms the path is P13 on this base.

**3. Contact detail (story 3)**

- [ ] 3.1 For failure kind `contact_detail` (P1), the alert shows its own reason message and the claim line, and no term list.
- [ ] 3.2 **(revised)** The message says the paragraph contained contact details (an email address, a phone number or one of the Candidate's contact lines), which Eve adds only in the document header. It does not mention a missing fact and does not tell the Candidate to add one.

**4. Target name (story 4)**

- [ ] 4.1 For failure kind `names_target` (P3), the alert shows its own reason message and the claim line, and no term list.
- [ ] 4.2 **(revised)** The message says the paragraph named the employer or the role the letter is addressed to, which Eve writes itself. It does not mention a missing fact and does not tell the Candidate to add one. It may use the company and role title already on the page. It must not claim which of the two matched, since the validator does not record that.

**5. Unknown fact (story 5)**

- [ ] 5.1 For failure kind `unknown_fact` (P2), the alert shows its own reason message and the claim line, and no term list.
- [ ] 5.2 The message says the paragraph cited a fact that was not among the approved Career Profile facts Eve generated from. It does not say the claim has no matching fact, and it does not tell the Candidate to add one. (The fact map excludes facts removed by `withoutContactFacts`, so "not in your approved version" would not always be true.)

**6. Applications blocked before this release (story 6)**

- [ ] 6.1 An Application in `documents_blocked` with a stored paragraph and no stored failure kind renders the alert with the fallback message, the existing claim line, and no term list. The fallback must be true for all fifteen paths (P1 to P15). It names no reason and mentions no missing fact. The current `C-DOC-3` sentence is not true for all of them and cannot be the fallback as is.
- [ ] 6.2 An Application in `documents_blocked` with no stored paragraph (if any exist) renders the fallback message with no claim line, as today.
- [ ] 6.3 No migration rewrites, re-validates or backfills old rows. The blocked document's content and cited fact IDs are not kept, so the reason cannot be recovered.
- [ ] 6.4 The API returns the new fields as `null` (or absent) for old rows; the web treats `null` and absent the same.
- [ ] 6.5 A web build that knows the new fields renders correctly against an API response without them, and the contract change is additive and nullable. Because `applicationSummarySchema` is `.strict()`, the Architect states the deploy order (or schema change) that keeps an older web from rejecting a newer API response.
- [ ] 6.6 Old rows include Applications blocked by the EPIC-0012 validator before this release, so P4 to P13 can appear with no stored kind. They render as in 6.1.

**7. Validator decisions unchanged (story 7)**

- [ ] 7.1 For every input, `validateDocument` returns the same `ok`, `reason`, `claim`, `unsupported` and `hardFail` as before this change. Additional output (for example term positions) may be added.
- [ ] 7.2 The check order in `checkLine` is unchanged: contact detail, unknown fact, target name, unsourced quotation, direction-quote strip, completion word, gap keyword, role noun, borrowed name, posting terms, support inflation, then claim words, scope verbs, number order and the meaning-check pass. Every word list, limit and threshold in `document-claims.ts`, `claim-check.ts`, `company-direction.ts` and `contact-detail.ts` is unchanged.
- [ ] 7.3 Every existing test in the validator, claim-check, company-direction and EPIC-0012 QA suites passes without its expected `ok`, `reason`, `unsupported` or `hardFail` being edited. Edits that only add assertions on new output are allowed.
- [ ] 7.4 A table-driven regression test covers at least one case per path P1 to P15. It asserts `ok`, `reason`, `claim`, `unsupported` and `hardFail` against the pre-change values, plus the derived failure kind.
- [ ] 7.5 The generation flow still stops at the first failing paragraph of the first failing document, still stores no blocked file, still offers no download for it (F5 failure path), and still turns an unjudged-only letter block after a failed meaning-check call into `provider_error` (R16).
- [ ] 7.6 Every path P1 to P15 maps to exactly one failure kind under the derivation rule, and a test per path asserts the stored kind and the shown message slot.
- [ ] 7.7 The repair and counting functions that share `checkLine` (`fallBackToFactWording`, `dropUnsupportedSentences`, `needsMeaningCheck`, `letterBlocksOnlyOnUnjudged`, `settleCappedLetter`, `hardFailCounts`) return the same results as before. `hardFailCounts` and its `documents.hard_fail` log stay counts only and gain no terms or line text.

**8. Storage, scope and copy slots (all stories)**

- [ ] 8.1 The failure kind and failing terms are written in the same statement as `blocked_document` and `blocked_claim`. A new block replaces all of them together; no alert can show a paragraph from one block with the reason or terms of another.
- [ ] 8.2 The alert shows only while the Application is in `documents_blocked`. After "Generate again", no old reason or terms are shown in any later state (see section 11).
- [ ] 8.3 The new stored fields are separate from the submission-block fields `blocked_reason`, `blocked_sub_reason` and `blocked_detail`, which already exist on `application` and mean something else. Names must not be reused or confusable.
- [ ] 8.4 Deleting an Application's detailed records (AC 10.3, `details-deletion.ts`) clears the new fields together with `blocked_claim`. (That path keeps `state` and `blocked_document`, so the pair constraint stays satisfied; this epic does not change that.)
- [ ] 8.5 The new fields are visible only to the owning Candidate, under the same row-level security as `blocked_claim`. They are not added to logs, emails, the daily summary or analytics.
- [ ] 8.6 Paragraph, terms and quoted text are model output and are rendered as plain text, never as HTML or Markdown.
- [ ] 8.7 **(revised)** The copy deck defines these slots, each with an ID, and the web uses them:
  - alert title (keep "Document blocked" unless the Copywriter changes it);
  - one reason message for each of the seven stored kinds, each taking `{resume or cover letter}`; no per-path variants;
  - the fallback message (6.1, 10.10);
  - one neutral term-list label (1.10), with singular and plural forms and a numbers form for `number_order` (and, optionally, a neutral `no_fact` wording);
  - the overflow line (1.6);
  - the existing claim line `Claim: "{claim}"` (kept or revised);
  - any accessible name the Designer's term treatment needs.

  Two kinds may share message text only if that text passes the truth rules of both. `C-DOC-7` (badge) is unchanged.
- [ ] 8.8 The EPIC-0001 sad-path outline "A document containing an unsourced claim is blocked" and its exact text assertion are revised to the new copy. Expected kinds and terms in its examples are confirmed against the validator on this base in backend tests, not assumed.
- [ ] 8.9 **(revised)** The stored kind uses a closed set of exactly seven values: `unsupported_terms`, `number_order`, `no_fact`, `contact_detail`, `names_target`, `unknown_fact`, `not_confirmed`. `fallback` is not stored; it is shown for `null` or an unknown value. A database constraint, if the Architect adds one, must accept `null` for old rows.
- [ ] 8.10 No row outside `documents_blocked` carries a stored kind or terms. Every writer that clears `blocked_document` (section 11, `recordDocuments`) clears them in the same statement.
- [ ] 8.11 Copy is checked against each kind's truth rules by the Designer review and by a test that renders each kind's message for a fixture from its path.

**9. Meaning not confirmed (story 9)**

- [ ] 9.1 **(revised)** P11 and P12 (`reason: "unsupported_claim"` with no `hardFail`) are recorded as failure kind `not_confirmed`, whether or not the line cites facts. It is distinct from `unsupported_terms` and `no_fact`.
- [ ] 9.2 The alert shows the `not_confirmed` reason message and the claim line. The message says Eve checks that a reworded paragraph still means what the cited facts say, and that this check did not confirm this paragraph.
- [ ] 9.3 **(revised)** `not_confirmed` never shows a term list or overflow line, for P11 or P12, even when the validator returned scope verbs (1.11).
- [ ] 9.4 **(revised)** The message must not say that a word or number is missing, unsupported, not stated or not in the Career Profile, and must not tell the Candidate to add a fact (T4). It must not say the check found the paragraph false, refused it or rejected it, because the same kind covers a check that said no, a check call that failed while another line hard-failed, a line that was never judged, and an added scope verb (Architect input A3). It must not say the rest of the paragraph passed (T6).
- [ ] 9.5 **(revised)** Tests: (a) a reworded paragraph whose every word and number is in its cited fact, with no verdict, is shown as `not_confirmed` with no term list; (b) the same paragraph with the meaning-check verdict present passes (unchanged behaviour); (c) a reworded line using a scope verb with no verdict is shown as `not_confirmed` with no term list; (d) an unjudged reword that cites no facts and has no unsupported word is shown as `not_confirmed`, not `no_fact`.
- [ ] 9.6 The message may say that generating again can give a different result, but it adds no action and does not promise that a retry will pass.

**10. Rules folded into `unsupported_terms` (story 10)**

- [ ] 10.1 **(revised)** P4 to P10 (`hardFail` `unsourced_quote`, `completion_word`, `gap`, `role_noun`, `borrowed_name`, `posting_term`, `support_inflation`) are recorded as `unsupported_terms`, the same kind as P15, and show the `unsupported_terms` message with their terms (1.1). No path has a message of its own.
- 10.2 to 10.8: retired in revision 2 (per-rule kinds removed by OD-1). The ids are not reused.
- [ ] 10.9 **(revised)** Tests: one case per path P4 to P10 and P15 asserts the stored kind is `unsupported_terms`, the shown terms (or none, per 1.4), and that the message slot used is the `unsupported_terms` slot. For P9, one case covers a letter paragraph with three posting terms and one a skills line with a single posting term; both use the same message.
- [ ] 10.10 A failure whose `reason` and `hardFail` combination is not in the path table (for example a code added by a later validator) is stored with no kind and shows the fallback message (6.1), never another kind's message. The web shows the fallback for a kind value it does not know, rather than failing to parse the response.
- [ ] 10.11 **(new)** P6 (`gap`): the stored keyword may be matched by stems in another order or form, so it is shown only if it can be located in the paragraph as written (1.2 to 1.4). If it cannot, the alert shows the `unsupported_terms` message and the claim line with no term list. It is never shown in the posting's or the ATS form.
- [ ] 10.12 **(new)** P4 (`unsourced_quote`): the stored value is a whole sentence or a quoted span, not a word. It is shown as one item in the term list, as written (it is a substring of the paragraph), not split into words and not truncated below what the Designer's treatment allows. Any overflow or length rule the Designer adds must not change its text.

**11. Generate again from a blocked Application (story 8, OD-2)**

Today `startGenerating` sets `state = 'generating'` and `failure = null` but leaves `blocked_document` and `blocked_claim` set. `application_blocked_pair` requires `(state = 'documents_blocked') = (blocked_document is not null)`, so the update fails and the Application stays in `documents_blocked`. No API integration test regenerates from `documents_blocked`. The web test double (`apps/web/src/shared/testing/documents-api.ts:289`) clears `blockedDocument` when it moves to `generating`, so web tests cannot show the defect. The owner's Reddit Application (`da953cf4-b624-4ffe-977c-c44693c768f6`, `blocked_document = cover_letter`, per `run-brief.md`) is in this state.

- [ ] 11.1 From `documents_blocked`, starting generation ("Generate again") succeeds. The Application moves to `generating` and the response reports `generating`, not an error.
- [ ] 11.2 The generation that follows ends like any other: `documents_ready` with downloadable documents, `documents_blocked` with the new block's paragraph, kind and terms, `documents_failed` with its failure, or the pause outcome (`documents_ready` or `prepared`). Integration tests cover at least blocked → ready and blocked → new block, and assert that the new block's fields belong only to that block (8.1).
- [ ] 11.3 The same `UPDATE` that sets `state = 'generating'` clears `blocked_document`, `blocked_claim` and every new block field. At no moment is a row in `generating` with any block field set, or in `documents_blocked` without `blocked_document`. The clear happens only when the transition happens: a refused start (11.6, 11.7) changes nothing.
- [ ] 11.4 An Application blocked before the fix recovers with no migration, backfill or manual repair. A test seeds a row as the pre-fix code wrote it (`documents_blocked`, `blocked_document` and `blocked_claim` set, new fields null) and generates again from it. The owner's Reddit Application is the acceptance case on the owner's local stack. Generating it is an AI call, so the owner starts it, not an agent or a migration.
- [ ] 11.5 `application_blocked_pair` is not dropped, relaxed, deferred or replaced, and no migration touches it. A test asserts the database still rejects (a) `documents_blocked` with `blocked_document` null and (b) any other state with `blocked_document` set. Every other writer (`markBlocked`, `recordDocuments`, `markFailed`, `markPaused`, `resetInterrupted`, `details-deletion.ts`) still satisfies it unchanged.
- [ ] 11.6 The existing start conditions are unchanged: allowed states, details not deleted, submission state (none, or blocked below the ATS minimum), and sample state (none or awaiting review). A blocked Application whose details were deleted still cannot generate.
- [ ] 11.7 A second start while one is running still returns the current summary without starting another generation (the state guard is unchanged).
- [ ] 11.8 The web "Generate again" control on a blocked Application is unchanged in placement and label. After it is used, the page shows the generating state and no blocked alert (8.2). One web test drives this against a response shape taken from the real API change, not only the test double.

### Assumptions

- Terms are shown as written in the paragraph (AC 1.2). The validator returns them in several internal forms: claim-check tokens (lower case, accent-folded, numbers normalised, months as numbers), ATS-normalised words (P7), joined dotted acronyms (P8), keyword form (P6), and raw text (P4). The Architect recovers each as written or omits it (1.4). Recovering positions changes no decision (7.1).
- The validator still reports only the first failing paragraph, and only the first failure in it.
- The kind is added output only. `reason` and `hardFail` stay as today. Whether the Architect also stores the `hardFail` code for later use is their choice; v1 shows nothing from it.
- Whether P12 scope verbs are stored is the Architect's choice; they are never shown (1.11, 9.3). Default: not stored.
- For `number_order`, all of the paragraph's numbers are shown, not only the out-of-order ones.
- For `not_confirmed`, v1 does not say whether the check said no, failed or never ran (backlog; A3).
- Resume `unsupported_claim` blocks are rarer than letter blocks, because failing resume lines fall back to fact wording or are dropped first. They can still happen, so every kind applies to both documents, except `names_target` (letters only). P5 (letters only) is inside `unsupported_terms`, which applies to both.
- Clearing the block fields when generation starts means a later interrupt or pause loses the previous block's detail. That is intended: the alert is only for the current block.
- The owner is the only Candidate who has seen a block so far. Old rows are few; a fallback is enough and no backfill is needed.
- The api and web are released together from one repo. AC 6.5 and 10.10 still cover a mixed-version window.
- The constraint defect is read from code (`documents.repository.ts:348` against `0005-applications-documents.ts:38`), together with the reported state of the owner's Application. The Architect confirms the HTTP response the Candidate sees today; the fix ACs do not depend on it.

### Open questions

All are non-blocking. Each has a default this PRD assumes; the owner can overturn it.

1. **List the terms separately, or mark them inside the paragraph?** *Non-blocking.* Default: the Designer decides; listing is recommended, because the validator returns no positions (1.7, A4).
2. **Term cap.** *Non-blocking.* Default: the Architect picks a cap of at least 10, with the overflow line (1.6).
3. **Should `names_target` say whether the employer or the role matched?** *Non-blocking.* Default: **no** (backlog).
4. **Should any message suggest adding a fact or link to the Career Profile?** *Non-blocking.* Default: **no** in v1 (T5, non-goal; backlog "Add the missing fact from the alert").

### Architect inputs

What the messages need that the validator does not return today. Each has a v1 default that keeps every message true without it. The Architect decides whether to add the output (additive only, 7.1) or keep the default.

- **A1. Whether the failing line cites facts.** *Withdrawn in r2.* P11 and P12 are always `not_confirmed` (9.1).
- **A2. The failing line's kind.** *Withdrawn in r2.* The `posting_term` variants it served no longer exist (10.9).
- **A3. Why a meaning-check verdict is missing** (said no, call failed, or never sent). The service knows `meaning.failed` for the whole call, not per line; the validator knows only whether a verdict exists. Default: not recorded; the message does not distinguish (9.4).
- **A4. Term positions in the paragraph.** Needed for "as written" recovery and for any inline marking that points at one occurrence. Positions are available inside `tokenise`, but not inside `normaliseForAts`, `matchedWords` or the gap matcher. Default: recover by case-insensitive search, omit what can't be found (1.4), and list rather than mark inline.
- **A5. Whether a `gap` keyword is stated anywhere in the Career Profile.** Default: not needed; no message speaks of the whole Career Profile (T2).
- **A6. The contract shape for an open-ended kind** under `.strict()`. 10.10 requires an older or newer web to show the fallback for an unknown kind value rather than reject the response.
- **A7. Whether to add a constraint tying the new fields to `state = 'documents_blocked'`.** Allowed if it accepts old rows (null) and leaves `application_blocked_pair` exactly as it is (11.5).

### TL;DR for downstream agents

When the AC 5.3 guardrail blocks a resume or cover letter, the alert shows the whole failing paragraph and one sentence ("no matching Career Profile fact") that is false for most of the validator's fifteen failure paths. EPIC-0009 stores one of seven failure kinds (`unsupported_terms`, `number_order`, `no_fact`, `contact_detail`, `names_target`, `unknown_fact`, `not_confirmed`), worked out from `reason` then `hardFail`, plus the failing terms, next to `blocked_claim`; null or unknown renders the eighth, `fallback`. The alert shows one message per kind, and a term list only for `unsupported_terms`, `number_order` and `no_fact`, under a neutral label. `unsupported_terms` covers eight rules (P4 to P10, P15) with one message that must be true for all of them ("claims more than the facts this paragraph cites support"). `not_confirmed` never lists words, never says anything is missing and never says to add a fact. No message speaks of the whole Career Profile or tells the Candidate to add a fact. The fix in scope (OD-2): `startGenerating` clears the block fields in the same UPDATE that moves a blocked Application to `generating`, without touching `application_blocked_pair`, so blocked Applications, including the owner's Reddit one, can generate again without a backfill. The validator's outputs, check order, word lists and repair steps must not change (AC 7), and the contract change is additive and nullable.
