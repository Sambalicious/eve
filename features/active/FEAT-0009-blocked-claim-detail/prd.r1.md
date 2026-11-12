# EPIC-0009 Blocked claim detail: PRD, revision 1

## Revision 1

| # | What changed | Why |
|---|---|---|
| R1-1 | Baseline moved from `feat/apply-anyway` at `1df47755` to `origin/main` at `3d36603b`. Every code reference, the check order (AC 7.2) and the validator description were re-read on that base. | Round 0 read a checkout 533 commits behind main. On main, the validator also has the EPIC-0012 meaning check and returns a `hardFail` code (`borrowed_name`, `gap`, `role_noun`, `support_inflation`, `completion_word`, `posting_term`, `number`, `claim_word`, `names_target`, `unsourced_quote`). |
| R1-2 | New failure kind `meaning_unconfirmed` (section 9), with its own message slot. | A line can be blocked because the meaning check did not confirm it while every word is in its cited facts (`document-claims.ts:504`, and `:506` for scope verbs). None of round 0's six kinds is true for that case. |
| R1-3 | Seven new rule-based kinds (section 10): `support_inflation`, `role_noun`, `gap`, `borrowed_name`, `posting_term`, `completion_word`, `unsourced_quote`. | Each EPIC-0012 hard fail blocks for a different reason. "Words the cited facts don't state" is false or misleading for several of them (support inflation, posting-term count or placement, completion words, quotations). |
| R1-4 | A full table of the validator's failure paths, with the kind each one maps to and how that kind is worked out (section "Validator paths and failure kinds"). AC 7.6 requires a test for each path. | The owner asked that every `ok: false` path map to a kind with a testable truth AC. |
| R1-5 | Messages are tightened from "no Career Profile fact supports" to "**the facts this paragraph cites** don't state". Stories 1 and 5, AC 1.1, 1.8, 5.2 and the fallback (6.1) are reworded to match. | The validator compares a line only with the facts it cites (plus their section headings). A term can be blocked even though another fact in the Career Profile states it. |
| R1-6 | New in-scope story 8 and section 11: Generate again from `documents_blocked`. The non-goal about "Generate again" is narrowed to match. | The owner approved fixing this defect in scope. `startGenerating` (`documents.repository.ts:348`) sets `state = 'generating'` but leaves `blocked_document` set, which violates `application_blocked_pair` (`0005-applications-documents.ts:38`). So a blocked Application cannot be regenerated. The owner's own Reddit Application is in this state. |
| R1-7 | New section "Architect inputs" lists what the validator does not return today, with the default this PRD assumes for each. | A message must not depend on information the validator does not return. |
| R1-8 | AC ids 1 to 8 from round 0 keep their numbers. New work is sections 9, 10 and 11, plus new ACs added at the end of existing sections (1.9, 6.6, 7.6, 7.7, 8.9 to 8.11). | Keeps traceability with the round 0 Gherkin, architecture and design spec, which all need revising against this PRD. |

Inputs: `run-brief.md` (owner request, verified reproduction, approved scope). Its "Current behaviour, by file" table describes the stale checkout and is superseded by this PRD. Also: EPIC-0001 `gherkin/tailored-documents.feature` (AC 5.3 to 5.5), EPIC-0001 `design-spec.r4.md` (F5, `C-DOC-3`, `C-DOC-7`), EPIC-0012 `epics/active/EPIC-0012-tailoring-rules`. Code read on `origin/main` at `3d36603b`: `apps/api/src/documents/document-claims.ts` (in full), `documents.service.ts` (`generate`, lines 287 to 470), `documents.repository.ts` (`startGenerating`, `markBlocked`, `recordDocuments`, `markFailed`, `markPaused`, `resetInterrupted`), `apps/api/src/career-profile/claim-check.ts`, `company-direction.ts`, `contact-detail.ts`, `records/details-deletion.ts`, migration `0005-applications-documents.ts`, `packages/contracts/src/documents.ts`.

### Problem statement

When the Tailored Documents guardrail (AC 5.3) blocks a resume or cover letter, the Candidate sees "Document blocked", one sentence saying the document "included a claim with no matching Career Profile fact", and the whole failing paragraph. The paragraph can be 45 words long while the failure is one word. In the owner's reproduction (Reddit, "Frontend Engineer, Ads"), the paragraph was blocked because of the single word "remote". The owner's reaction was "I dont know what it means".

On main, the sentence is wrong far more often than round 0 assumed. The validator now has fifteen distinct failure paths. Only some of them are about a word the cited facts don't state. Others block a paragraph for contact details, for naming the employer or role, for citing a fact Eve didn't generate from, for numbers in the wrong order, for borrowing a skill, name, role noun or too many words from the job posting, for describing a supporting role as a bigger one, for a word about delivering the employer's goal next to a quoted goal, for a quotation Eve can't trace to a source, or simply because the meaning check did not confirm a reworded line whose every word is supported. "No matching Career Profile fact" is not even strictly true for the word case: the validator compares a line only with the facts it cites, so the word may be in another fact.

Today only the paragraph is stored; the reason, the hard-fail code and the failing words are thrown away. On top of that, the Candidate cannot act on a block at all: "Generate again" on a blocked Application fails, because moving it to `generating` breaks a database constraint. The owner's Reddit Application is stuck in exactly this state. The guardrail is a safety control and is doing its job. The alert must say what failed and why, truthfully, for every path, and the Candidate must be able to try again.

### Goals

- A Candidate looking at a blocked Application can see which words, numbers or quoted text caused the block, when the validator identifies them, without reading the paragraph word by word.
- The alert's explanation is true for each of the fifteen validator failure paths. Each path maps to one of fourteen failure kinds, and each kind has its own message.
- A blocked Application can be generated again and reaches documents, a new block or another failure, including Applications blocked before this release (the owner's Reddit Application among them).
- Applications already in `documents_blocked` before this release still show a correct alert with their stored paragraph, and nothing breaks.
- The validator blocks exactly the same documents, with exactly the same `reason`, `claim`, `unsupported` and `hardFail` as before. Only what is recorded and shown changes, plus the one state-transition fix.

### Non-goals

- Editing a blocked document, the failing paragraph or a claim in place, or approving a claim from the alert.
- Automatic repair or regeneration after a block. The only change to "Generate again" is that it works from `documents_blocked` (section 11). Its gating, its button and what it generates are unchanged, and nothing regenerates on its own: no migration, job or deploy step starts a generation.
- Changing the Career Profile, which facts are approved, or the Career Profile UI.
- Changing the validator's accept or block decisions, its check order, its word lists or thresholds (`DOCUMENT_CLAIM_WORDS`, everyday words, openers, `ROLE_NOUNS`, `POSTING_TERM_LIMIT`, completion words, technology labels, quotation rules), the meaning-check prompt, or the repair steps (`fallBackToFactWording`, `dropUnsupportedSentences`, `settleCappedLetter`, keyword cap, density repair). Also out: weakening or replacing `application_blocked_pair`, the status badge `C-DOC-7`, the daily summary email's "document validation blocked" line, the `/documents` table, backfilling old rows, and merge, deployment or a release verdict.

### Future backlog

- **Add the missing fact from the alert** — a link that opens the Career Profile with the term pre-filled as a draft fact.
  - *Why it was deferred*: changes the Career Profile flow and its approval rules, which this epic excludes.
  - *Why it's worth picking up*: when the word is true ("remote"), adding it is the Candidate's next step.
  - *Rough prerequisite*: this epic's stored terms; a Career Profile "draft from suggestion" path; the whole-profile check below.
- **Say whether any approved fact states the term** — check the failing term against the whole approved Career Profile, not only the cited facts, so the alert can say "your Career Profile doesn't state this" or "another fact states this; the paragraph didn't cite it".
  - *Why it was deferred*: new output beyond the validator; v1 messages stay true without it.
  - *Why it's worth picking up*: it tells the Candidate whether to edit the profile or just retry.
  - *Rough prerequisite*: this epic.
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
- **Say whether the meaning check refused or was unavailable** — distinguish "the check said no" from "the check call failed" or "the line was not sent" for `meaning_unconfirmed`.
  - *Why it was deferred*: the validator only knows whether a verdict exists for the line, not why one is missing (see Architect input A3).
  - *Why it's worth picking up*: "try again" is the right advice when the check was unavailable, and less so when it refused.
  - *Rough prerequisite*: this epic; per-line meaning-check outcomes.
- **Block reasons in the daily summary** — name the kind, not only "document validation blocked".
  - *Why it was deferred*: email copy and the summary query are a separate surface.
  - *Why it's worth picking up*: the Candidate learns what to fix without opening the dashboard.
  - *Rough prerequisite*: this epic's stored kind.
- **Block-reason reporting** — count blocks by kind and term across Applications.
  - *Why it was deferred*: needs v1 data and the Data Analyst role, which is not enabled. `hardFailCounts` already logs draft counts, but not final blocks.
  - *Why it's worth picking up*: shows whether the prompt, the posting guard or the meaning check causes most blocks.
  - *Rough prerequisite*: this epic live for some weeks.

### Target users

The Candidate (today, mainly the owner) who runs Eve to apply for jobs and opens an Application detail page after it stops at `documents_blocked`. They trust the guardrail but need to know in seconds whether the block is a real gap in what they told Eve, a model rewording Eve couldn't confirm (worth retrying), or a rule Eve applies (contact details, naming the employer, borrowing from the posting, quotations). Then they need "Generate again" to work. They are not reading the validator's source.

### User stories

1. As a Candidate, I want the blocked alert to show the exact words or numbers that the facts the paragraph cites don't state, so that I can tell at a glance what went wrong.
2. As a Candidate, I want a number-order block explained as a number-order problem, so that I don't go looking for a number my facts already have.
3. As a Candidate, I want a contact-detail block to say it was about contact details, so that I know my Career Profile is not missing anything.
4. As a Candidate, I want a block for naming the employer or role to say so, so that I understand it's a rule about who writes that sentence, not a missing fact.
5. As a Candidate, I want a block for citing a fact Eve didn't generate from to say so, so that I know an unknown fact was involved.
6. As a Candidate with an Application blocked before this change, I want its alert to still make sense, so that old Applications aren't broken or misleading.
7. As the owner, I want the guardrail to block exactly what it blocked before, so that better messages don't weaken or tighten a safety control.
8. **(new)** As a Candidate with a blocked Application, I want "Generate again" to work, so that I can get documents or a new, accurate block instead of being stuck.
9. **(new)** As a Candidate, I want a block caused by the meaning check to say the check didn't confirm the paragraph, not that a word is missing, so that I don't go looking for a word that is already there.
10. **(new)** As a Candidate, I want blocks from Eve's tailoring rules (borrowing from the job posting, overstating a supporting role, quotations, completion words next to a quoted goal) to name the rule, so that I understand what Eve refused to write and why.

### Validator paths and failure kinds

**Every `ok: false` the Candidate can see** comes from `validateDocument` (`document-claims.ts:233`). It returns the first failing line's `checkLine` result unchanged. Other exported functions call `checkLine` only to repair or count lines and never store a block. One service path turns a block into `documents_failed` / `provider_error` instead (R16, `documents.service.ts:432`). It stays as it is and produces no alert.

| Path | `document-claims.ts` | Condition | `reason` | `hardFail` | `unsupported` holds | Failure kind |
|---|---|---|---|---|---|---|
| P1 | 448 | email, phone (7+ digits, not a year range) or an identifying contact line | `contact_detail` | none | `[]` | `contact_detail` |
| P2 | 449 | a cited fact ID is not in the approved, contact-filtered fact map | `unknown_fact` | none | `[]` | `unknown_fact` |
| P3 | 450 | cover letter only: the line contains the whole employer name or the whole role title | `names_target` | `names_target` | `[]` | `names_target` |
| P4 | 456 | not a heading or education line: a quotation, or a lone or unbalanced mark, that no source backs | `unsupported_claim` | `unsourced_quote` | `[sentence or quoted span]`, raw text from the line | `unsourced_quote` |
| P5 | 470 | letter paragraph with a stripped direction quote: a completion word outside the quote | `unsupported_claim` | `completion_word` | `[word]`, lower case | `completion_word` |
| P6 | 475 | posting guard: an ATS gap keyword in the line that the cited facts don't state | `unsupported_claim` | `gap` | `[keyword]`, in the keyword's form; matched by stems in any order, so it may not appear verbatim | `gap` |
| P7 | 477 | posting guard: a role noun (posting title's last word or `ROLE_NOUNS`) the cited facts don't state | `unsupported_claim` | `role_noun` | `[word]`, ATS-normalised | `role_noun` |
| P8 | 481 | posting guard: a word the posting only writes capitalised, which the cited facts don't state | `unsupported_claim` | `borrowed_name` | `[word]`, lower case, dotted acronyms joined | `borrowed_name` |
| P9 | 483 | posting guard: more than `POSTING_TERM_LIMIT` (2) posting terms, or any in a heading, skills or education line | `unsupported_claim` | `posting_term` | `[words]`, lower case | `posting_term` |
| P10 | 489 | every cited fact's wording opens with a support verb and the line's first verb is not one | `unsupported_claim` | `support_inflation` | `[verb]`, lower case | `support_inflation` |
| P11 | 504 | every word and number supported, numbers fit one fact, no scope verb, but the line is a reword (not mechanical) with no meaning-check verdict | `unsupported_claim` | none | `[]` | `meaning_unconfirmed`, or `no_fact` if the line cites no facts |
| P12 | 506 | every word supported, but an unjudged reword uses scope verbs | `unsupported_claim` | none | `[scope verbs]`, lower case | `meaning_unconfirmed`, or `no_fact` if the line cites no facts |
| P13 | 506 | every word and number supported, no scope verb, but the numbers don't come from one cited fact in its order (CR4-01) | `unsupported_claim` | `number` | every number in the line (after any direction quote is stripped), internal form | `number_order` |
| P14 | 508 | words or numbers unsupported and the line cites no facts | `no_fact` | none | `[terms]`, internal form | `no_fact` |
| P15 | 509 | words or numbers the cited facts (with their section headings) don't state | `unsupported_claim` | `claim_word` | `[terms]`, internal form | `unsupported_terms` |

**How the kind is worked out.** Use `reason` first: `contact_detail`, `unknown_fact`, `names_target` and `no_fact` map to the kind of the same name. Then, for `unsupported_claim`, use `hardFail`: `claim_word` maps to `unsupported_terms`, `number` to `number_order`, and every other code to the kind of the same name. If there is no `hardFail`, the kind is `meaning_unconfirmed`, unless the failing line cites no facts, in which case it is `no_fact`. The validator does not return whether the line cites facts. That is Architect input A1. A combination outside this table (for example a code a later validator adds) is stored with no kind and shows the fallback message (AC 10.10).

**Failure kinds** (fourteen): `unsupported_terms`, `no_fact`, `number_order`, `contact_detail`, `names_target`, `unknown_fact`, `meaning_unconfirmed`, `support_inflation`, `role_noun`, `gap`, `borrowed_name`, `posting_term`, `completion_word`, `unsourced_quote`. "None" means an Application blocked before this release, or an unknown combination.

### Acceptance criteria

Terms used below. **Failing terms**: the values the validator returns in `unsupported`, shown as they are written in the paragraph (AC 1.2 to 1.4) unless a kind's AC says otherwise. **Alert**: the `C-DOC-3` destructive alert on the Application detail page. **The cited facts**: the facts the failing paragraph cites. Copy IDs are assigned by the Designer and Copywriter; the slots are listed in AC 8.7.

**Truth rule for every message (applies to all sections).** No reason message may say or imply something the validator path does not establish. In particular, no message may say that the Career Profile, as a whole, lacks a term (the validator checks only the cited facts; backlog "Say whether any approved fact states the term"). Messages must say "the facts this paragraph cites" or an equivalent. No message may say that the rest of the paragraph passed every check, because the validator stops at the first failure in a line (for example P12 can hide a number-order problem).

**1. Words the cited facts don't state (story 1)**

- [ ] 1.1 For failure kind `unsupported_terms` (P15), the alert shows the reason message for that kind, the existing claim line with the failing paragraph, and every failing term. The message says the paragraph used words or numbers that the cited facts don't state. It does not say the Career Profile lacks them.
- [ ] 1.2 Each failing term is shown as it is written in the paragraph (same characters, any case), not in the validator's internal form. "June 2021" is not shown as "6"; "1.5m" is not shown as "1500000"; "Present" is not shown as an internal value; "E.S.G." is not shown as "esg". A test asserts that every shown term occurs in the shown paragraph (case-insensitive). This applies to every kind with a term list, except where AC 10.4 and 10.8 say otherwise.
- [ ] 1.3 Terms are de-duplicated case-insensitively and listed in the order they first appear in the paragraph. Words and numbers are shown together in that order.
- [ ] 1.4 A failing term that cannot be located in the paragraph is left out rather than shown in internal form. If no term can be located, the alert shows the reason message and the claim line with no term list (no empty list, no empty quotes). The reason message must still be true without the terms.
- [ ] 1.5 The owner's reproduction, run as a test: the Reddit paragraph "I work well in remote teams. I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%." with the two cited facts from `run-brief.md`, no posting guard and no meaning-check verdict, is blocked as `unsupported_claim` / `claim_word` with failure kind `unsupported_terms` and the single shown term "remote". The run-brief verified this on the stale checkout. The backend test must confirm it on this base before the Gherkin example is fixed.
- [ ] 1.6 At least 10 failing terms are stored and shown. If the Architect sets a cap and a paragraph exceeds it, the alert says more terms exist (overflow slot) rather than silently dropping them.
- [ ] 1.7 Failing terms are identifiable without colour: they are readable as text by a screen reader in the alert's reading order and pass the existing contrast rules. If the Designer marks terms inside the paragraph rather than listing them, they must not imply that one occurrence failed when the term occurs more than once and no position is known (Architect input A4).
- [ ] 1.8 Failure kind `no_fact` (P14, and P11 or P12 when the line cites no facts) has its own reason message, which says the paragraph pointed to no Career Profile fact. For P14 it shows the failing terms per 1.2 to 1.7. For P11 or P12 with no cited facts it shows no term list.
- [ ] 1.9 **(new)** The `unsupported_terms` message stays true when the term is a posting word the judge did not accept, or when only listed skills, titles, qualifications, capitalised words or numbers remain after a meaning-check verdict (`factClaimsMissing` with `meaningChecked`). A test covers one line of each sort.

**2. Number order (story 2)**

- [ ] 2.1 A number-order block (P13, `hardFail: "number"`) is recorded as failure kind `number_order`, distinct from `unsupported_terms`, even though the `reason` for both stays `unsupported_claim`.
- [ ] 2.2 The alert shows the `number_order` reason message, the claim line and the paragraph's numbers (as written, per 1.2 to 1.4). The message must not say any number is missing from the cited facts or the Career Profile. It says the numbers must all come from one cited fact, in the order that fact gives them. It must not claim which numbers are out of order (the validator returns all of them).
- [ ] 2.3 Test: "I cut our release cycle from 2 days to 3 weeks" citing only the fact "Cut our release cycle from 3 weeks to 2 days" is shown as `number_order` with the numbers "2" and "3". The backend test confirms the path is P13 on this base.

**3. Contact detail (story 3)**

- [ ] 3.1 For failure kind `contact_detail` (P1), the alert shows its own reason message and the claim line, and no term list.
- [ ] 3.2 The message says the paragraph contained contact details (an email address, a phone number or one of the Candidate's contact lines), which Eve adds only in the document header. It does not mention a missing fact.

**4. Target name (story 4)**

- [ ] 4.1 For failure kind `names_target` (P3), the alert shows its own reason message and the claim line, and no term list.
- [ ] 4.2 The message says the paragraph named the employer or the role the letter is addressed to, which Eve writes itself. It does not mention a missing fact. It may use the company and role title already on the page. It must not claim which of the two matched, since the validator does not record that.

**5. Unknown fact (story 5)**

- [ ] 5.1 For failure kind `unknown_fact` (P2), the alert shows its own reason message and the claim line, and no term list.
- [ ] 5.2 The message says the paragraph cited a fact that was not among the approved Career Profile facts Eve generated from. It does not say the claim has no matching fact, and it does not tell the Candidate to add one. (The fact map excludes facts removed by `withoutContactFacts`, so "not in your approved version" would not always be true.)

**6. Applications blocked before this release (story 6)**

- [ ] 6.1 An Application in `documents_blocked` with a stored paragraph and no stored failure kind renders the alert with a fallback message, the existing claim line, and no term list. The fallback must be true for all fifteen paths (P1 to P15). It names no reason and mentions no missing fact. The current `C-DOC-3` sentence is not true for all of them and cannot be the fallback as is.
- [ ] 6.2 An Application in `documents_blocked` with no stored paragraph (if any exist) renders the fallback message with no claim line, as today.
- [ ] 6.3 No migration rewrites, re-validates or backfills old rows. The blocked document's content and cited fact IDs are not kept, so the reason cannot be recovered.
- [ ] 6.4 The API returns the new fields as `null` (or absent) for old rows; the web treats `null` and absent the same.
- [ ] 6.5 A web build that knows the new fields renders correctly against an API response without them, and the contract change is additive and nullable. Because `applicationSummarySchema` is `.strict()`, the Architect states the deploy order (or schema change) that keeps an older web from rejecting a newer API response.
- [ ] 6.6 **(new)** Old rows include Applications blocked by the EPIC-0012 validator before this release, so P4 to P13 can appear with no stored kind. They render as in 6.1.

**7. Validator decisions unchanged (story 7)**

- [ ] 7.1 For every input, `validateDocument` returns the same `ok`, `reason`, `claim`, `unsupported` and `hardFail` as before this change. Additional output (for example whether the line cites facts, the line kind, or term positions) may be added.
- [ ] 7.2 The check order in `checkLine` is unchanged: contact detail, unknown fact, target name, unsourced quotation, direction-quote strip, completion word, gap keyword, role noun, borrowed name, posting terms, support inflation, then claim words, scope verbs, number order and the meaning-check pass. Every word list, limit and threshold in `document-claims.ts`, `claim-check.ts`, `company-direction.ts` and `contact-detail.ts` is unchanged.
- [ ] 7.3 Every existing test in the validator, claim-check, company-direction and EPIC-0012 QA suites passes without its expected `ok`, `reason`, `unsupported` or `hardFail` being edited. Edits that only add assertions on new output are allowed.
- [ ] 7.4 A table-driven regression test covers at least one case per path P1 to P15. It asserts `ok`, `reason`, `claim`, `unsupported` and `hardFail` against the pre-change values, plus the derived failure kind.
- [ ] 7.5 The generation flow still stops at the first failing paragraph of the first failing document, still stores no blocked file, still offers no download for it (F5 failure path), and still turns an unjudged-only letter block after a failed meaning-check call into `provider_error` (R16).
- [ ] 7.6 **(new)** Every path P1 to P15 maps to exactly one failure kind under the derivation rule, and a test per path asserts the stored kind and the shown message slot.
- [ ] 7.7 **(new)** The repair and counting functions that share `checkLine` (`fallBackToFactWording`, `dropUnsupportedSentences`, `needsMeaningCheck`, `letterBlocksOnlyOnUnjudged`, `settleCappedLetter`, `hardFailCounts`) return the same results as before. `hardFailCounts` and its `documents.hard_fail` log stay counts only and gain no terms or line text.

**8. Storage, scope and copy slots (all stories)**

- [ ] 8.1 The failure kind and failing terms are written in the same statement as `blocked_document` and `blocked_claim`. A new block replaces all of them together; no alert can show a paragraph from one block with the reason or terms of another.
- [ ] 8.2 The alert shows only while the Application is in `documents_blocked`. After "Generate again", no old reason or terms are shown in any later state (see section 11).
- [ ] 8.3 The new stored fields are separate from the submission-block fields `blocked_reason`, `blocked_sub_reason` and `blocked_detail`, which already exist on `application` and mean something else. Names must not be reused or confusable.
- [ ] 8.4 Deleting an Application's detailed records (AC 10.3, `details-deletion.ts`) clears the new fields together with `blocked_claim`. (That path keeps `state` and `blocked_document`, so the pair constraint stays satisfied; this epic does not change that.)
- [ ] 8.5 The new fields are visible only to the owning Candidate, under the same row-level security as `blocked_claim`. They are not added to logs, emails, the daily summary or analytics.
- [ ] 8.6 Paragraph, terms and quoted text are model output and are rendered as plain text, never as HTML or Markdown.
- [ ] 8.7 The copy deck defines these slots, each with an ID, and the web uses them:
  - alert title (keep "Document blocked" unless the Copywriter changes it);
  - one reason message per failure kind (all fourteen), each taking `{resume or cover letter}`, with two variants for `posting_term` (AC 10.6);
  - the fallback message (6.1, 10.10);
  - the term-list label, with singular and plural forms, a numbers form for `number_order`, a form for `meaning_unconfirmed` scope verbs (9.3) and a quoted-text form for `unsourced_quote` (10.8);
  - the overflow line (1.6);
  - the existing claim line `Claim: "{claim}"` (kept or revised);
  - any accessible name the Designer's term treatment needs.

  Two kinds may share message text only if that text passes the truth AC of both. `C-DOC-7` (badge) is unchanged.
- [ ] 8.8 The EPIC-0001 sad-path outline "A document containing an unsourced claim is blocked" and its exact text assertion are revised to the new copy. Expected kinds and terms in its examples are confirmed against the validator on this base in backend tests, not assumed.
- [ ] 8.9 **(new)** The stored kind uses a closed set of values that includes all fourteen kinds. A database constraint, if the Architect adds one, must accept `null` for old rows.
- [ ] 8.10 **(new)** No row outside `documents_blocked` carries a stored kind or terms. Every writer that clears `blocked_document` (section 11, `recordDocuments`) clears them in the same statement.
- [ ] 8.11 **(new)** Copy is checked against each kind's truth AC by the Designer review and by a test that renders each kind's message for a fixture from its path.

**9. Meaning not confirmed (story 9, new)**

- [ ] 9.1 P11 and P12 (`reason: "unsupported_claim"` with no `hardFail`, line cites at least one fact) are recorded as failure kind `meaning_unconfirmed`, distinct from `unsupported_terms`.
- [ ] 9.2 The alert shows the `meaning_unconfirmed` reason message and the claim line. The message says Eve checks that a reworded paragraph still means what the cited facts say, and that this check did not confirm this paragraph.
- [ ] 9.3 For P11 (`unsupported: []`) the alert shows no term list. For P12 it shows the scope verbs (as written, per 1.2 to 1.4) with their own label: words the check needed to confirm. That label must not say the cited facts lack them.
- [ ] 9.4 The message must not say that a word or number is missing, unsupported or not in the Career Profile. It must not say the check found the paragraph false, refused it or rejected it, because the same path covers a check that refused, a check call that failed while another line hard-failed, and a line that was never judged (Architect input A3). It must not say the rest of the paragraph passed (P12 can hide a number-order problem).
- [ ] 9.5 Tests: (a) a reworded paragraph whose every word and number is in its cited fact, with no verdict, is shown as `meaning_unconfirmed` with no term list; (b) the same paragraph with the meaning-check verdict present passes (unchanged behaviour); (c) a reworded line using a scope verb with no verdict is shown as `meaning_unconfirmed` with that verb listed.
- [ ] 9.6 The message may say that generating again can give a different result, but it adds no action and does not promise that a retry will pass.

**10. Rule-based blocks (story 10, new)**

Each kind below has its own reason message and shows the claim line. Every message is checked against the path's code condition in the table above.

- [ ] 10.1 Rule-based kinds are recorded from `hardFail` as listed in the path table, even though `reason` stays `unsupported_claim`.
- [ ] 10.2 `support_inflation` (P10): the message says the cited facts describe a supporting role and the paragraph's main verb, shown as the term, claims a bigger one. Example verbs in the copy, if any, must come from `SUPPORT_VERBS`. It must not say the verb is missing from the facts, because it may appear in them.
- [ ] 10.3 `role_noun` (P7): the message says the paragraph used a role or job-title word (shown as the term) that the cited facts don't state. It must not say the word came from the job posting, because `ROLE_NOUNS` are generic.
- [ ] 10.4 `gap` (P6): the message says the paragraph used a skill the job posting asks for that the cited facts don't state. The keyword may be matched in another order or form, so it is shown only if it can be located per 1.2 to 1.4. Otherwise the message stands alone. Showing the keyword in the posting's form with a label saying so is allowed only if the Designer chooses it and the label makes clear it is the posting's wording. The message must not say the whole Career Profile lacks the skill unless the Architect confirms that is always true (Architect input A5).
- [ ] 10.5 `borrowed_name` (P8): the message says the paragraph used a word the job posting writes as a name (with a capital letter) that the cited facts don't state. It must not call the word a company, product or tool, because a posting may capitalise ordinary domain words.
- [ ] 10.6 `posting_term` (P9) has two message variants, chosen from the stored terms. When more than `POSTING_TERM_LIMIT` terms are stored, the message says the paragraph borrowed more words from the job posting than Eve allows in one line. Otherwise it says the line borrowed job-posting wording in a part of the resume where Eve allows none (a heading, skills or education line). Both list the terms. Neither says the words are false or missing. Tests cover a letter paragraph with three posting terms and a skills line with one. If the Architect returns the line kind (A2), the variant may use it instead, with the same copy.
- [ ] 10.7 `completion_word` (P5): the message says that when a cover letter quotes the employer's stated goal, Eve doesn't allow words about meeting, delivering or completing it elsewhere in that paragraph, and shows the word. It must not say the Candidate claimed to deliver the goal, because the word may be a noun ("meeting").
- [ ] 10.8 `unsourced_quote` (P4): the message says the paragraph contains a quotation, or a quotation mark, that Eve could not match to the cited facts or to a statement Eve verified in the job posting. The stored value is a whole sentence or the quoted span, not a word. It is shown as quoted text under its own label, as written (it is a substring of the paragraph). It is not split into words and not de-duplicated with other terms.
- [ ] 10.9 Tests: one case per rule-based kind asserts the stored kind, the shown terms (or none), and that the message slot used is that kind's slot.
- [ ] 10.10 A failure whose `reason` and `hardFail` combination is not in the path table (for example a code added by a later validator) is stored with no kind and shows the fallback message (6.1), never another kind's message. The web shows the fallback for a kind value it does not know, rather than failing to parse the response.

**11. Generate again from a blocked Application (story 8, new)**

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

- Terms are shown as written in the paragraph (AC 1.2). The validator returns them in several internal forms: claim-check tokens (lower case, accent-folded, numbers normalised, months as numbers), ATS-normalised words (`role_noun`), joined dotted acronyms (`borrowed_name`), keyword form (`gap`), and raw text (`unsourced_quote`). The Architect recovers each as written or omits it (1.4). Recovering positions changes no decision (7.1).
- The validator still reports only the first failing paragraph, and only the first failure in it.
- All new kinds are added output only. `reason` stays as today.
- For `number_order`, all of the paragraph's numbers are shown, not only the out-of-order ones.
- For `meaning_unconfirmed`, v1 does not say whether the check refused, failed or never ran (backlog; A3).
- Resume `unsupported_claim` blocks are rarer than letter blocks, because failing resume lines fall back to fact wording or are dropped first. They can still happen (for example when the fallback also fails), so every kind applies to both documents, except `names_target` and `completion_word`, which only arise in cover letters.
- Clearing the block fields when generation starts means a later interrupt or pause loses the previous block's detail. That is intended: the alert is only for the current block.
- The owner is the only Candidate who has seen a block so far. Old rows are few; a fallback is enough and no backfill is needed.
- The api and web are released together from one repo. AC 6.5 and 10.10 still cover a mixed-version window.
- The constraint defect and its effect are read from code (`documents.repository.ts:348` against `0005-applications-documents.ts:38`), together with the reported state of the owner's Application. The Architect confirms the HTTP response the Candidate sees today; the fix ACs do not depend on it.

### Open questions

All are non-blocking. Each has a default this PRD assumes; the owner can overturn it.

1. **Fourteen kinds, or fewer messages?** *Non-blocking.* Default: fourteen stored kinds. The Copywriter may reuse text across kinds only where it passes each kind's truth AC (8.7). Storing the precise kind costs nothing and keeps reporting possible.
2. **List the terms separately, or mark them inside the paragraph?** *Non-blocking.* Default: the Designer decides; listing is recommended, because the validator returns no positions (1.7, A4).
3. **Term cap.** *Non-blocking.* Default: the Architect picks a cap of at least 10, with the overflow line (1.6).
4. **Should `names_target` say whether the employer or the role matched?** *Non-blocking.* Default: **no** (backlog).
5. **Should a message link to the Career Profile?** *Non-blocking.* Default: **no link in v1** (non-goal; backlog).

### Architect inputs

What the messages need that the validator does not return today. Each has a v1 default that keeps every message true without it. The Architect decides whether to add the output (additive only, 7.1) or keep the default.

- **A1. Whether the failing line cites facts.** Needed to tell `no_fact` from `meaning_unconfirmed` for P11 and P12. Default: required. Return it from `checkLine`/`validateDocument` as additive output, or look up the failing line in the content the service already holds.
- **A2. The failing line's kind** (`summary`, `experience_bullet`, `skills`, `education`, `experience_heading`, `letter_paragraph`). Would let `posting_term` say which part of the resume. Default: not required; the variant is chosen by term count (10.6).
- **A3. Why a meaning-check verdict is missing** (refused, call failed, or never sent). The service knows `meaning.failed` for the whole call, not per line; the validator knows only whether a verdict exists. Default: not recorded; the message does not distinguish (9.4).
- **A4. Term positions in the paragraph.** Needed for "as written" recovery and for any inline marking that points at one occurrence. Positions are available inside `tokenise`, but not inside `normaliseForAts`, `matchedWords` or the gap matcher. Default: recover by case-insensitive search, omit what can't be found (1.4), and list rather than mark inline.
- **A5. Whether a `gap` keyword is never stated anywhere in the Career Profile.** The gap list uses `containsKeyword` on the normalised profile, while the line match uses stems within a window, so "your Career Profile doesn't state this skill" may not always be true. Default: the message speaks only of the cited facts (10.4).
- **A6. The contract shape for an open-ended kind** under `.strict()`. 10.10 requires an older or newer web to show the fallback for an unknown kind value rather than reject the response.
- **A7. Whether to add a constraint tying the new fields to `state = 'documents_blocked'`.** Allowed if it accepts old rows (null) and leaves `application_blocked_pair` exactly as it is (11.5).

### TL;DR for downstream agents

When the AC 5.3 guardrail blocks a resume or cover letter, the alert shows the whole failing paragraph and one sentence ("no matching Career Profile fact") that is false for most of the validator's fifteen failure paths on main. EPIC-0009 stores a failure kind (fourteen kinds, worked out from `reason`, `hardFail` and whether the line cites facts) and the failing terms next to `blocked_claim`. It exposes them as additive nullable contract fields, and the `C-DOC-3` alert shows a per-kind message plus the terms as written in the paragraph. Every message speaks of "the facts this paragraph cites", never the whole Career Profile. `meaning_unconfirmed` must never say a word is missing or that the check rejected the paragraph. The fix in scope: `startGenerating` must clear the block fields in the same update that moves a blocked Application to `generating`, without touching `application_blocked_pair`, so blocked Applications, including the owner's Reddit one, can generate again. The validator's outputs, check order, word lists and repair steps must not change (AC 7), old rows show a fallback message true for every path, and the round 0 Gherkin, architecture and design spec must be revised against the path table and sections 9 to 11.
