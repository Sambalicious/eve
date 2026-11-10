# EPIC-0009 Blocked claim detail: PRD

Inputs: `run-brief.md` (owner request, verified reproduction, approved scope), EPIC-0001 `gherkin/tailored-documents.feature` (AC 5.3 to 5.5), EPIC-0001 `design-spec.r4.md` (F5, `C-DOC-3`, `C-DOC-7`), `apps/api/src/documents/document-claims.ts`, `apps/api/src/career-profile/claim-check.ts`, `packages/contracts/src/documents.ts`. Code read on `feat/apply-anyway` at `1df47755`.

### Problem statement

When the Tailored Documents guardrail (AC 5.3) blocks a resume or cover letter, the Candidate sees "Document blocked", one sentence that says the document "included a claim with no matching Career Profile fact", and the whole failing paragraph. The paragraph can be 45 words long while the failure is one word. In the owner's reproduction (Reddit, "Frontend Engineer, Ads"), the validator blocked the cover letter because of the single word "remote"; every other word was supported, and removing "I work well in remote teams." makes the same paragraph pass. The owner's reaction was "I dont know what it means". The sentence is also wrong for three of the five validator reasons: a paragraph blocked for contact details (SEC-401), for naming the target employer or role (SEC-403 r2), or for citing a fact that is not in the approved Career Profile version is not "a claim with no matching fact". And a number-order block (CR4-01) fails even though every number is in the Career Profile, so "no matching fact" misleads there too. Today only the paragraph is stored; the reason and the failing words are thrown away. The guardrail is a safety control and is doing its job. The alert needs to say what failed and why, truthfully, for every reason.

### Goals

- A Candidate looking at a blocked Application can see which words or numbers caused the block, without reading the paragraph word by word.
- The alert's explanation is true for each of the five validator reasons, and for the number-order case within `unsupported_claim`.
- Applications already in `documents_blocked` before this release still show a correct alert (true for any reason) with their stored paragraph, and nothing breaks.
- The validator blocks exactly the same documents for exactly the same reason as before. Only what is recorded and shown changes.

### Non-goals

- Editing a blocked document, the failing paragraph or a claim in place, or approving a claim from the alert.
- Automatic repair or regeneration after a block, or any change to what "Generate again" does.
- Changing the Career Profile, which facts are approved, or the Career Profile UI.
- Changing the validator's accept or block decisions, its check order, or its word lists (`DOCUMENT_CLAIM_WORDS`, everyday words, openers). Also out: the status badge `C-DOC-7`, the daily summary email's "document validation blocked" line, the `/documents` table, backfilling old rows, and merge, deployment or a release verdict.

### Future backlog

- **Add the missing fact from the alert** — a link or action that opens the Career Profile with the unsupported word pre-filled as a draft fact.
  - *Why it was deferred*: changes the Career Profile flow and its approval rules, which this epic excludes.
  - *Why it's worth picking up*: when the word is true ("remote"), the Candidate's next step is to add it; today they must find the right place themselves.
  - *Rough prerequisite*: this epic's stored terms; a Career Profile "draft from suggestion" path.
- **Keep the blocked document for review** — retain the blocked resume or cover letter (not downloadable, not submittable) so the Candidate can read the paragraph in context.
  - *Why it was deferred*: blocked files are deleted today (`removeFiles` after `markBlocked`); keeping them is a storage, retention and AC 10.3 deletion change.
  - *Why it's worth picking up*: context explains a block better than one paragraph.
  - *Rough prerequisite*: a retention decision and a non-submittable document state.
- **Regenerate without the failing sentence** — feed the stored failing terms back into the next generation so the model avoids them.
  - *Why it was deferred*: auto-regeneration and prompt changes are out of scope; it also risks the model learning to dodge the guardrail rather than stay truthful.
  - *Why it's worth picking up*: fewer repeat blocks and fewer AI calls spent on them.
  - *Rough prerequisite*: this epic's stored reason and terms; data on repeat-block rates.
- **Point at the exact contact detail or target name** — have the validator return which email, phone, employer or role words triggered `contact_detail` or `names_target`.
  - *Why it was deferred*: needs new outputs from `containsContactDetail` and `namesTarget`; the reason alone already makes the message true.
  - *Why it's worth picking up*: completes "show the offending word" for every reason.
  - *Rough prerequisite*: this epic.
- **Block reasons in the daily summary** — name the reason, not only "document validation blocked", in the daily email.
  - *Why it was deferred*: email copy and the summary query are a separate surface.
  - *Why it's worth picking up*: the Candidate learns what to fix without opening the dashboard.
  - *Rough prerequisite*: this epic's stored reason.
- **Block-reason reporting** — count blocks by reason and by term across Applications.
  - *Why it was deferred*: needs v1 data and the Data Analyst role, which is not enabled.
  - *Why it's worth picking up*: shows whether the generation prompt or the word lists cause most blocks.
  - *Rough prerequisite*: this epic live for some weeks.

### Target users

The Candidate (today, mainly the owner) who runs Eve to apply for jobs and opens an Application detail page after it stops at `documents_blocked`. They trust the guardrail but need to know in seconds whether the block is a real gap in their Career Profile, a model mistake they can retry past, or a rule Eve applies (contact details, naming the employer). They are not reading the validator's source.

### User stories

1. As a Candidate, I want the blocked alert to show the exact words or numbers that no Career Profile fact supports so that I can tell at a glance what went wrong.
2. As a Candidate, I want a number-order block explained as a number-order problem so that I don't go looking for a number my Career Profile already has.
3. As a Candidate, I want a contact-detail block to say it was about contact details so that I know my Career Profile is not missing anything.
4. As a Candidate, I want a block for naming the employer or role to say so so that I understand it's a rule about who writes that sentence, not a missing fact.
5. As a Candidate, I want a block for citing a fact outside my approved Career Profile version to say so so that I know a draft or unknown fact was involved.
6. As a Candidate with an Application blocked before this change, I want its alert to still make sense so that old Applications aren't broken or misleading.
7. As the owner, I want the guardrail to block exactly what it blocked before so that better messages don't weaken or tighten a safety control.

### Acceptance criteria

Terms used below. **Failure kind**: the owner-visible case, one of `unsupported_terms` (reason `unsupported_claim`, words or numbers missing from the cited facts), `number_order` (reason `unsupported_claim`, CR4-01: every number is supported but they do not all come from one cited fact in that fact's order), `no_fact`, `contact_detail`, `names_target`, `unknown_fact`, or none (an Application blocked before this release). **Failing terms**: the words or numbers the validator returns in `unsupported`. **Alert**: the `C-DOC-3` destructive alert on the Application detail page. Copy IDs are assigned by the Designer and Copywriter; the slots are listed in AC 8.

**1. Unsupported words or numbers (story 1)**

- [ ] 1.1 For failure kind `unsupported_terms`, the alert shows the reason message for that kind, the existing claim line with the failing paragraph, and every failing term.
- [ ] 1.2 Each failing term is shown as it is written in the paragraph (same characters, any case), not in claim-check's internal form. "June 2021" is not shown as "6"; "1.5m" is not shown as "1500000"; "Present" is not shown as an internal value. A test asserts that every shown term occurs in the shown paragraph (case-insensitive).
- [ ] 1.3 Terms are de-duplicated case-insensitively and listed in the order they first appear in the paragraph. Words and numbers are shown together in that order.
- [ ] 1.4 A failing term that cannot be located in the paragraph is left out rather than shown in internal form. If no term can be located, the alert shows the reason message and the claim line with no term list (no empty list, no empty quotes).
- [ ] 1.5 The owner's reproduction, run as a test: the Reddit paragraph "I work well in remote teams. I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%." with the two cited facts from `run-brief.md` is blocked with failure kind `unsupported_terms` and the single shown term "remote".
- [ ] 1.6 At least 10 failing terms are stored and shown. If the Architect sets a cap and a paragraph exceeds it, the alert says that more terms exist (overflow slot) rather than silently dropping them.
- [ ] 1.7 Failing terms are identifiable without colour: they are readable as text by a screen reader in the alert's reading order and pass the existing contrast rules. Whether they are listed separately or marked inside the paragraph is the Designer's choice.
- [ ] 1.8 Failure kind `no_fact` (the paragraph cites no fact at all) behaves like 1.1 to 1.7, with its own reason message that says the paragraph pointed to no Career Profile fact.

**2. Number order (story 2)**

- [ ] 2.1 A number-order block is recorded as failure kind `number_order`, distinguishable from `unsupported_terms`, even though the validator's `reason` for both stays `unsupported_claim`.
- [ ] 2.2 The alert shows the `number_order` reason message, the claim line and the paragraph's numbers (as written, per 1.2 to 1.4). The message must not say any number is missing from the Career Profile; it says the numbers have to come from one fact, in the order that fact gives them.
- [ ] 2.3 Test: "I cut our release cycle from 2 days to 3 weeks" citing only the fact "Cut our release cycle from 3 weeks to 2 days" is shown as `number_order` with the numbers "2" and "3".

**3. Contact detail (story 3)**

- [ ] 3.1 For failure kind `contact_detail`, the alert shows its own reason message and the claim line, and no term list.
- [ ] 3.2 The message says the paragraph contained contact details (an email, phone number or contact line), which Eve adds only in the document header. It does not mention a missing Career Profile fact.

**4. Target name (story 4)**

- [ ] 4.1 For failure kind `names_target`, the alert shows its own reason message and the claim line, and no term list.
- [ ] 4.2 The message says the paragraph named the employer or the role the letter is addressed to, which Eve writes itself. It does not mention a missing Career Profile fact. It may use the Application's company and role title already on the page; it must not claim which of the two matched, since the validator does not record that.

**5. Unknown fact (story 5)**

- [ ] 5.1 For failure kind `unknown_fact`, the alert shows its own reason message and the claim line, and no term list.
- [ ] 5.2 The message says the paragraph cited a fact that is not in the approved Career Profile version the documents were generated from. It does not say the claim has no matching fact, and it does not tell the Candidate to add one.

**6. Applications blocked before this release (story 6)**

- [ ] 6.1 An Application in `documents_blocked` with a stored paragraph and no stored failure kind renders the alert with a fallback message that is true for all five reasons, the existing claim line, and no term list. The current `C-DOC-3` sentence is not true for all five and cannot be the fallback as is.
- [ ] 6.2 An Application in `documents_blocked` with no stored paragraph (if any exist) renders the fallback message with no claim line, as today.
- [ ] 6.3 No migration rewrites, re-validates or backfills old rows. The blocked document's content and cited fact IDs are not kept, so the reason cannot be recovered.
- [ ] 6.4 The API returns the new fields as `null` (or absent) for old rows; the web treats `null` and absent the same.
- [ ] 6.5 A web build that knows the new fields renders correctly against an API response without them, and the contract change is additive and nullable. Because `applicationSummarySchema` is `.strict()`, the Architect states the deploy order (or schema change) that keeps an older web from rejecting a newer API response.

**7. Validator decisions unchanged (story 7)**

- [ ] 7.1 For every input, `validateDocument` returns the same `ok`, `reason` and `claim` as before this change. Only additional output (for example the failure kind or term positions) may be added.
- [ ] 7.2 The check order in `checkLine` (contact detail, unknown fact, target name, unsupported terms, number order) and every word list and threshold in `claim-check.ts` are unchanged.
- [ ] 7.3 Every existing test in the validator and claim-check suites passes without its expected `ok` or `reason` being edited. Edits that only add assertions on new output are allowed.
- [ ] 7.4 A table-driven regression test covers at least one case per failure kind and asserts `ok`, `reason` and `claim` against the pre-change values.
- [ ] 7.5 The generation flow still stops at the first failing paragraph of the first failing document, still stores no blocked file and still offers no download for it (F5 failure path).

**8. Storage, scope and copy slots (all stories)**

- [ ] 8.1 The failure kind and failing terms are written in the same statement as `blocked_document` and `blocked_claim`. A new block replaces all of them together; no alert can show a paragraph from one block with the reason or terms of another.
- [ ] 8.2 The alert shows only while the Application is in `documents_blocked`. After "Generate again" produces documents or a different failure, no old reason or terms are shown.
- [ ] 8.3 The new stored fields are separate from the submission-block fields `blocked_reason`, `blocked_sub_reason` and `blocked_detail`, which already exist on `application` and mean something else. Names must not be reused or confusable.
- [ ] 8.4 Deleting an Application's detailed records (AC 10.3, `details-deletion.ts`) clears the new fields with `blocked_claim`.
- [ ] 8.5 The new fields are visible only to the owning Candidate, under the same row-level security as `blocked_claim`. They are not added to logs, emails, the daily summary or analytics.
- [ ] 8.6 Paragraph and terms are model output and are rendered as plain text, never as HTML or Markdown.
- [ ] 8.7 The copy deck defines these slots, each with an ID, and the web uses them: alert title (keep "Document blocked" unless the Copywriter changes it); one reason message per failure kind (`unsupported_terms`, `number_order`, `no_fact`, `contact_detail`, `names_target`, `unknown_fact`), each taking `{resume or cover letter}`; the fallback message for no stored kind (6.1); the term-list label, with singular and plural forms and a numbers form for `number_order`; the overflow line (1.6); the existing claim line `Claim: "{claim}"` (kept or revised); and any accessible name the Designer's term treatment needs. `C-DOC-7` (badge) is unchanged.
- [ ] 8.8 The EPIC-0001 sad-path outline "A document containing an unsourced claim is blocked" and its exact text assertion are revised to the new copy. Expected terms in its examples are confirmed against the validator in backend tests, not assumed.

### Assumptions

- Terms are shown as written in the paragraph (AC 1.2). claim-check's `unsupported` values are lower-cased, accent-folded and number-normalised ("June" becomes "6", "1.5m" becomes "1500000"), so the Architect must keep or recover each term's position in the paragraph. Positions are available inside `tokenise`. Recovering them changes no decision (AC 7.1).
- The validator still reports only the first failing paragraph. Showing every failing paragraph in a document would need the validator to keep going, and the owner asked for a message fix, not a validator change.
- The number-order case is a separate owner-visible kind, but it stays `reason: "unsupported_claim"` in the validator. The distinction is added output only.
- For `number_order`, the validator currently returns all of the paragraph's numbers, not only the out-of-order ones. v1 shows those numbers. Narrowing to the exact out-of-order numbers is not required.
- No action is added to the alert. The existing "Generate again" button for `documents_blocked` stays as it is. A reason message may tell the Candidate that the term has to be in their Career Profile before it can appear in a document, but it adds no link that changes the Career Profile flow.
- The owner is the only Candidate who has seen a block so far. Old rows are few; a fallback is enough and no backfill is needed.
- The api and web are released together from one repo. AC 6.5 still covers a mixed-version window.

### Open questions

All are non-blocking. Each has a default that this PRD assumes; the owner can overturn it.

1. **Show terms as written, or in internal form?** *Non-blocking.* Default: **as written** (AC 1.2), leaving out any term that can't be located (AC 1.4). Internal forms like "6" for June are worse than showing nothing.
2. **List the terms separately, or mark them inside the paragraph?** *Non-blocking.* Designer decides. AC 1.7 (not colour alone, screen-reader readable) binds either way.
3. **Term cap.** *Non-blocking.* Default: the Architect picks a cap of at least 10, with the overflow line (AC 1.6). Real paragraphs are expected to fail on one to three terms.
4. **Should `names_target` say whether the employer or the role matched?** *Non-blocking.* Default: **no**. The validator doesn't record which, and adding that is backlog. The message may name both from the Application header.
5. **Should the alert link to the Career Profile for `unsupported_terms`?** *Non-blocking.* Default: **no link in v1** (non-goal; backlog "Add the missing fact from the alert"). Copy may say where the fact would need to be.

### TL;DR for downstream agents

When the AC 5.3 guardrail blocks a resume or cover letter, the alert names the whole failing paragraph but not the word that failed, and its one sentence ("no matching Career Profile fact") is untrue for contact-detail, target-name, unknown-fact and number-order blocks. EPIC-0009 stores the validator's failure kind and failing terms next to `blocked_claim`, exposes them as additive nullable contract fields, and has the `C-DOC-3` alert show a per-kind reason message plus the failing words or numbers as written in the paragraph. The owner's Reddit case must show just "remote". Applications blocked before the release have no stored kind and must render a fallback message that is true for all five reasons, with no term list and no backfill. The validator's `ok`, `reason`, `claim`, check order and word lists must not change (AC 7). Copy is not in this PRD: the Designer and Copywriter fill the slots in AC 8.7. The Gherkin writer must revise the EPIC-0001 sad-path outline, and the Architect must avoid the existing submission-block columns `blocked_reason`, `blocked_sub_reason` and `blocked_detail` (AC 8.3).
