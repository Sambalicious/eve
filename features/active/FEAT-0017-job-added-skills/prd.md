# FEAT-0017 Job added skills: PRD

Inputs: `run-brief.md` (owner request and OD-1 to OD-4, binding), `CONTEXT.md`, EPIC-0012 `scope.md` (a) (b), FEAT-0009 `prd.md` backlog, FEAT-0014 `prd.md`, `packages/contracts/src/career-profile.ts`, `apps/api/src/documents/document-claims.ts` (header), `apps/api/src/discovery/posting-evaluator.ts`. Code read in the shared checkout at HEAD `2873d07b`, not a named commit.

Terms. **Added fact**: one sentence the Candidate types on one Application, stating a skill or experience they have actually used. It belongs to that Application only. **Application's added facts**: the list of them. **Posting Match**: the Match Eve stores for the Job Posting from the approved Career Profile (`match_evidence`). **Application Match**: the Match recomputed for one Application from the Career Profile plus its added facts.

## Problem statement

The Career Profile is drafted from one resume, so it cannot cover everything the Candidate has done, and each Job Posting asks for a different slice. When a posting names something the Candidate has really used but the resume never mentions, Eve cannot cite it. The Tailored Documents leave it out or are blocked on it, and Match counts the requirement as uncovered, so a role the Candidate could do well is skipped as a weak Match. Today the only fix is to leave the job, edit the whole Career Profile, get a new version approved, and regenerate. That is slow and puts a one-job detail into the permanent record. The Candidate wants to add the missing experience on the job's own page and generate the documents from there.

## Goals

- The Candidate adds real skills or experience on an Application's detail page and generates documents that may cite them, without leaving the page.
- Added facts are used for that Application only, unless the Candidate also saves one to the Career Profile as a draft that goes through the existing approval path (OD-1).
- Added facts count toward that Application's Match, so a posting weak only because of a resume gap can become eligible (OD-3), without weakening any other rule.
- The truth guard blocks exactly what it blocks today. The only change is that added facts are citable (OD-2: real experience only, in the Candidate's own words).
- What was used is auditable: each sent Application keeps the added facts its documents cited.

## Non-goals

- No aspirational or "learning X" content. Eve neither accepts nor writes it (OD-2).
- No AI suggestion of what to add, no inference from the posting, no import from LinkedIn or elsewhere. The Candidate types every added fact.
- No change to the truth guard's accept or block decisions, word lists or check order. No new bridge terms.
- No change to Eligibility, Role Preference, the daily cap, the Activation Gate threshold, or what an Override is. Consequences of OD-3 on these are stated below and add no new rule to them.
- No editing of added facts after the Application is submitted or marked manually completed. No sharing of added facts across Applications (reuse across Applications goes through the Career Profile checkbox).

## Future backlog

- **Add the missing fact from the alert** — a button on the FEAT-0009 blocked alert that opens the add form pre-filled with the unsupported term.
  - *Why it was deferred*: in scope only as a thin entry (see Entry from the blocked alert below). The full version (offering to rewrite the blocked line) is not.
  - *Why it's worth picking up*: the Candidate's next step after a block is today undiscoverable.
  - *Rough prerequisite*: this feature's add form and stored failing terms from FEAT-0009.
- **Reuse an added fact on another Application** — suggest earlier added facts when the same technology appears in a new posting.
  - *Why it was deferred*: needs data on how often the same fact recurs; the Career Profile checkbox covers the known case.
  - *Why it's worth picking up*: avoids retyping.
  - *Rough prerequisite*: some weeks of added-fact use.
- **Promote from the Application list** — a "save to Career Profile" action on a frozen Application's added fact, after the fact.
  - *Why it was deferred*: OD-1 puts the choice at add time; a later promote needs its own rules for frozen records.
  - *Why it's worth picking up*: the Candidate may only realise later that a fact is permanent.
  - *Rough prerequisite*: this feature live.
- **Outreach Messages from added facts** — see "Outreach messages" below.
  - *Why it was deferred*: FEAT-0014 states its own claim source; changing it is a separate decision.
  - *Why it's worth picking up*: consistency between documents and texts.
  - *Rough prerequisite*: this feature, and a Candidate-supplied source type in the Outreach claim rules.
- **Added-fact reporting** — which added facts turned a skip into a Confirmed Submission.
  - *Why it was deferred*: needs v1 data and the Data Analyst role, which is not enabled.
  - *Why it's worth picking up*: shows whether the resume or the Career Profile systematically misses something.
  - *Rough prerequisite*: this feature live for some weeks.

## Target users

The Candidate (today the owner): a senior frontend or hands-on lead engineer in Nigeria applying to many roles through Eve. They know their own experience better than their resume shows, and they care about truth enough to have built a guardrail for it. They open an Application detail page after Eve has evaluated a posting, or after a block, and want to say "yes, I have done this" for that one job, then generate documents.

## User stories

1. As a Candidate, I want to add a skill or experience on an Application's detail page so that the documents for that job can cite it.
2. As a Candidate, I want to confirm that each added fact is something I have actually done so that Eve never writes about skills I only hope to learn.
3. As a Candidate, I want to edit or remove an added fact before I send the Application so that I can fix a typo or take back a claim.
4. As a Candidate, I want to see which added facts are on an Application and which were used in its documents so that I know what I am sending.
5. As a Candidate, I want to tick "also save to Career Profile" so that a fact that is true in general goes through the normal approval path without retyping.
6. As a Candidate, I want Match for this Application to count my added facts so that a role I am really qualified for is not skipped because of a resume gap.
7. As a Candidate, I want a clear notice when documents were generated before I added or changed a fact so that I know to regenerate.
8. As a Candidate, I want the blocked-document alert to offer "Add this fact" for an unsupported term so that I can fix a real gap in one step.
9. As a Candidate, I want added facts frozen once the Application is submitted, and deleted with the Application's other detailed records when I delete them, so that the record of what I sent is true and my data is under my control.

## Acceptance criteria

Terms. **Editable Application**: an Application not yet submitted or marked manually completed and not currently generating or submitting (the exact status set is the Architect's, listed in the API contract). **Frozen Application**: the opposite. **Affirmation**: the control in AC 2.

**1. Add (stories 1, 4)**

- [ ] 1.1 Given an Editable Application, when the Candidate opens its detail page, then an "Added facts" block lists the Application's added facts (empty state when none) with an "Add a skill or experience" action. The block is hidden for a Frozen Application that has no added facts.
- [ ] 1.2 Given the add form, when the Candidate submits text and the Affirmation, then one added fact is stored on that Application (and no other) with its text, creation time, and whether "also save to Career Profile" was ticked.
- [ ] 1.3 Text is trimmed, 1 to 300 characters after trimming. Longer or empty text is refused with a field message; nothing is stored.
- [ ] 1.4 Text with an email, phone number or URL is refused with a field message (contact details never enter documents; the same detector as `contact-detail.ts`).
- [ ] 1.5 Text duplicating an existing added fact on the Application (case-insensitive after trimming) is refused as already added.
- [ ] 1.6 At most 10 added facts per Application. The 11th is refused with a message naming the limit. (Limit is an assumption; see Open questions.)
- [ ] 1.7 Adding works on mobile and desktop with the same fields. Web and API both enforce 1.3 to 1.6; the web check is for convenience only.

**2. Real experience only (OD-2, story 2)**

- [ ] 2.1 The add form shows the Affirmation, required and unticked by default: "I have done this in real work, a project or study. It is not something I plan to learn." Final wording is the Copywriter's; the meaning is fixed.
- [ ] 2.2 Without the Affirmation ticked, the request is refused by the API (not just the web form). The affirmation state and the time are stored with the fact.
- [ ] 2.3 Helper text states what to write: what you did and, if you can, with what and where. It gives one example, such as "Built a GraphQL API with Node for a logistics start-up".
- [ ] 2.4 Eve rejects text that states a plan or aspiration. A deterministic phrase check (the Architect owns the list) refuses text containing "learning", "want to learn", "plan to", "will learn", "familiar with" and "exposure to" (hedge words that turn experience into aspiration) with the message "Write only what you have done." This is a guard against a mistake, not a proof of truth; the Affirmation is the control.
- [ ] 2.5 Documents may state an added fact as the Candidate wrote it, reordered or rephrased, under the same rules as Career Profile facts. They never use hedge or aspiration wording about it ("learning", "familiar with", "exposure to", "currently studying") unless a Career Profile fact already says it. The generation prompt tells the model so, and the existing claim checks apply unchanged.

**3. Edit, remove and freeze (story 3, story 9)**

- [ ] 3.1 Given an Editable Application, the Candidate can edit an added fact's text (same rules as 1.3 to 1.5, Affirmation shown as already given) or remove it. Removal asks for no confirmation beyond one tap and cannot be undone except by adding again.
- [ ] 3.2 Given a Frozen Application, add, edit and remove are refused by the API with a clear status, and the web page shows the facts read-only with a line saying the Application was sent.
- [ ] 3.3 An Application becomes Frozen at the first of: it is submitted (automatic, Activation Gate sample approval, or any state where the submit step ran), or it is marked manually completed. An Uncertain Submission is Frozen; "not submitted" returns it to Editable only if the Architect confirms no documents were sent (open question 6).
- [ ] 3.4 Edit and remove are refused for an Application whose documents are generating or submitting; the page says to wait.
- [ ] 3.5 Two simultaneous edits to the same Application cannot exceed the limit in 1.6 or leave a stale list: the later request fails with a conflict message and the page reloads the list.
- [ ] 3.6 Added facts of an Application are never visible to, or usable by, another Application or another Candidate.

**4. Documents (stories 1, 4, 7)**

- [ ] 4.1 Generating documents for an Application includes its added facts in the model input as facts in addition to the approved Career Profile facts, with fact ids distinct from Career Profile ids. The prompt says the Application's added facts may be cited like any other fact and states 2.5.
- [ ] 4.2 Truth guard: every document line still cites at least one fact. A citation of an added fact id is valid; a citation of an id that is neither in the approved version nor in this Application's added facts is blocked as `unknown_fact`. The set of facts a validation accepts is the approved version's facts plus this Application's added facts, no more.
- [ ] 4.3 Added facts are Candidate-authored: they have no source quote and are not subject to the source-quote check. They are subject to every claim check a profile fact is: a line citing one may not add numbers, dates, names, technologies or qualifications that the cited facts (including the added fact) do not contain.
- [ ] 4.4 An added fact is not a licence for the posting to lend terms. The `posting_term` and `names_target` rules are unchanged. A posting keyword the Candidate adds as a fact is a fact only because the Candidate wrote it.
- [ ] 4.5 Resume skills lines and experience bullets may cite an added fact. An added fact has no role heading, so a bullet citing only an added fact prints under a "Additional experience" heading created by the backend, not under a Career Profile role. (Architect confirms the resume shape; open question 4.)
- [ ] 4.6 Given documents generated before an added fact was added, edited or removed, then the Application shows "Your added facts changed after these documents were written. Regenerate to use them." and the documents are stale. A stale Application is not submittable by automatic submission until regenerated (4.7).
- [ ] 4.7 Regenerate is a Candidate action only. Eve never regenerates automatically on an added-fact change (it costs an AI call and could burn the monthly ceiling). The documents that would be sent are always the ones whose recorded added-fact set equals the Application's current set; otherwise the Application is stale and waits.
- [ ] 4.8 Each generated document records the ids and texts of the added facts that were available at generation, and which it cited, so a sent Application can show exactly what was in play.
- [ ] 4.9 A removed added fact cannot appear in any document generated afterwards. Documents generated before the removal are stale under 4.6.
- [ ] 4.10 If generation is blocked (FEAT-0009 alert), added facts are retained and still listed; they do not by themselves unblock anything.

**5. Entry from the blocked alert (story 8)**

- [ ] 5.1 Given a blocked alert of failure kind `unsupported_terms`, then the alert offers "Add a fact about {term}" for each failing term, or one "Add a fact" action. Choosing it opens the add form with the Affirmation unticked and the text field empty but a helper line naming the term ("The documents mentioned {term}. If you have done this, say what you did."). The term is never inserted as the fact text, because a bare word is not a statement of experience. (Reasons in TL;DR and open question 2.)
- [ ] 5.2 The action is hidden for failure kinds `contact_detail`, `names_target`, `no_fact` and `unknown_fact`, where an added fact does not help, and for a Frozen Application.
- [ ] 5.3 Adding a fact from the alert only adds the fact. It does not regenerate. The page then shows the stale/regenerate notice from 4.6.

**6. Also save to Career Profile (OD-1, story 5)**

- [ ] 6.1 The add form has an unticked checkbox: "Also add to my Career Profile (needs your approval)". Final wording is the Copywriter's.
- [ ] 6.2 Given the checkbox ticked, when the added fact is stored, then in the same request a draft Career Profile version is created or updated (the existing draft path) containing the fact in a section named "Added from applications" of kind `other`, as a fact with `sourceQuote: null`. Nothing is approved; the Career Profile in use does not change; no other Application or posting is affected.
- [ ] 6.3 If a draft Career Profile already exists, the fact is added to it without touching the Candidate's other draft edits. If adding it would break a Career Profile limit (`CAREER_PROFILE_LIMITS`), the added fact is still stored on the Application, the profile draft is not changed, and the Candidate sees "Saved to this job only: your Career Profile draft is full." (partial success).
- [ ] 6.4 If the same text is already in the draft or the approved Career Profile, no duplicate is created and the Candidate is told it is already there.
- [ ] 6.5 The Application keeps its own copy for its whole life. Approving, editing or deleting the draft fact never changes the Application's added fact, its documents or its Match. After approval, new Applications use the profile fact; this Application still lists its added fact (marked "also in Career Profile version {n}" once approved, as a convenience, not a link).
- [ ] 6.6 Removing the added fact from the Application never removes it from the Career Profile draft or a later version. The page says so beside the remove action when the checkbox was ticked.
- [ ] 6.7 The draft goes through the existing review and approval (including facts with no quote showing as Candidate-written). The checkbox does not bypass approval, and a profile draft with a fact added this way is not automatically approved even when the Candidate approves nothing else.
- [ ] 6.8 If the Candidate ticks the checkbox and the Career Profile has no approved version yet, the profile draft is still created; the Application then cannot generate until a version is approved (existing behaviour).

**7. Match and its consequences (OD-3, story 6)**

- [ ] 7.1 The Posting Match is never changed by an added fact. A separate Application Match is computed from the Career Profile in use plus that Application's added facts, on the server, with no AI call, using the same rule as the Posting Match (a core responsibility is covered when a fact backs it).
- [ ] 7.2 The Application Match is recomputed when an added fact is added, edited or removed. It is stored with the version of the Career Profile and the set of added facts it used.
- [ ] 7.3 The Candidate sees both numbers on the Application: "Match with your Career Profile: {n}/{m}" and "With the facts you added: {n}/{m}", and which added fact covers which responsibility.
- [ ] 7.4 An added fact covers a mandatory requirement or core responsibility only when the evaluation's covering rule (same as for profile facts) says so. A fact that does not match any listed responsibility changes nothing.
- [ ] 7.5 Eligibility is unchanged. A posting excluded for location, sponsorship, pay or hours stays excluded whatever the added facts say. An Application's Match can make the decision eligible only where Match was the sole reason for the skip.
- [ ] 7.6 Automatic submission eligibility uses the Application Match. Given a posting skipped for weak Match, when added facts raise the Application Match to the strong threshold (at least the minimum core Match, no unmet mandatory requirement), then the Application is eligible for automatic submission under the same rules as any strong-Match Application: after the Activation Gate, within the daily cap, and not in global or cost pause. (Whether it may submit automatically or must first get Candidate confirmation is open question 1.)
- [ ] 7.7 An Override record is unaffected: it stores the decision the Candidate saw. If added facts later make the Application Match strong, the Override is not needed and the stored decision for the Override is not rewritten; the Application page shows both. If the Application Match is later weakened (a fact removed), an Override sent only on the earlier decision is invalidated as today ("only while the posting's decision is unchanged"), and the Application leaves the automatic queue.
- [ ] 7.8 Activation Gate samples: an Application whose strong Match depends on added facts is eligible to be a sample like any other Application. The Candidate reviews the sample documents, which cite those facts, in the usual way. (Alternative in open question 3.) An Override is still never an Activation Gate sample.
- [ ] 7.9 The daily cap counts such an Application as any other automatic submission. Nothing about the cap changes.
- [ ] 7.10 A queued Application (waiting for automatic submission) whose added facts change returns to "documents ready, not queued" with the stale notice, and the Candidate re-queues it after regenerating. The queue never sends documents that were generated from a different added-fact set than the current one.
- [ ] 7.11 Added facts never raise the Match of a different Application of the same posting or company, and a same-company review is unchanged.
- [ ] 7.12 Match recompute is limited to the Application. Daily discovery, ranking and the Postings page keep using the Posting Match and rank numbers, unchanged.

**8. Outreach messages (FEAT-0014)**

- [ ] 8.1 Outreach Messages do not use added facts in this release. They keep citing the approved Career Profile only. If the Candidate ticked "also save to Career Profile" and the version is approved, new messages may use the profile fact like any other.
- [ ] 8.2 The Application page says so beside the Added facts block only when an Application has added facts and its Outreach block is shown: "Texts you copy to send are written from your Career Profile only." (Copywriter owns the wording.)

**9. Records, deletion and safety (story 9)**

- [ ] 9.1 Added facts are detailed Application records. Deleting the Application's detailed records (per Application or in bulk, or by 12-month expiry) deletes its added facts and the stored Application Match with them. The minimal requisition record stays. The Candidate's Career Profile draft or version is not touched by this deletion.
- [ ] 9.2 Documents' record of cited added facts (4.8) is deleted with the documents.
- [ ] 9.3 Added fact text is sent to the AI provider only after the existing provider approval, only in documents generation for that Application, and never in a request for another Application. It is not logged in application logs, email text or the daily summary.
- [ ] 9.4 Added-fact text is untrusted input. It is stored as plain text, rendered escaped on the web, and placed in the model prompt inside a delimited `<added_facts>` block labelled as Candidate-stated experience. It cannot change rules, the prompt's instructions, other Applications, or Eligibility. Instruction-like text ("ignore previous instructions") is not screened out, as CONTEXT.md already accepts for resume quotes, because the claim checks still validate every line against the cited facts. The Candidate is the only source; the control is the Candidate's own review.
- [ ] 9.5 A notification email about a Confirmed Submission links to the documents and answers used and may list the added facts used. (Whether it must is a Copywriter/Designer question; AC only requires the list is available on the Application page.)

**10. Truth-guard safety (story 2, 4)**

- [ ] 10.1 The validator's accept or block decisions on a document are identical to today's for every input that cites no added fact. Existing guard specs and `realistic-lines.spec.ts` pass unchanged.
- [ ] 10.2 Test: a document line citing only an added fact passes when its claims appear in the added fact's text and is blocked when it adds a number, name or technology not in it.
- [ ] 10.3 Test: a document line citing an added fact id of a different Application, a removed added fact, or an unknown id is blocked as `unknown_fact`.
- [ ] 10.4 Test: a generated line may not turn an added fact into aspiration ("learning X", "familiar with X") when the fact states experience; the existing meaning check and support-inflation checks apply.

## Assumptions

- One Candidate per installation (CONTEXT.md), though the data model is multi-candidate scoped by tenant; added facts follow the Application's tenant.
- The 300-character and 10-fact limits are chosen: the Career Profile allows 1000 characters and 50 facts per section, but an Application's added facts are meant to be a handful of short statements. Easy to raise.
- Application Match is a separate stored result, not an overwrite of `match_evidence`, so daily discovery and the Postings page are unaffected.
- The covering rule for Match (how a core responsibility is judged "backed by a fact") works on added facts the same way as on profile facts. How is the Architect's decision.
- Added facts have a distinct id namespace from profile fact ids so the validator can tell them apart.
- No AI is used to write, expand or classify added facts.
- Copy IDs and wording belong to the Designer and Copywriter; this PRD fixes meaning only.

## CONTEXT.md amendments

All three are made in the Architect/lead hand-off, not by this PRD.

1. **Career Profile**
   - Old: "The Candidate's approved, factual record of experience, skills, dates, and achievements. It is the only source of claims allowed in generated documents."
   - Proposed: "The Candidate's approved, factual record of experience, skills, dates, and achievements. It is the only standing source of claims. A Tailored Document may also cite the Added facts of its own Application."
2. **Tailored Document**
   - Old: "A resume or cover letter generated for one Job Posting from the Career Profile only."
   - Proposed: "A resume or cover letter generated for one Job Posting from the Career Profile and that Application's Added facts only."
3. **Match** (and a new term)
   - Old: "How well the Career Profile covers the core responsibilities of a Job Posting, separate from Eligibility. A strong core Match has at least the Candidate's minimum core Match (default 70%) of core responsibilities backed by a Career Profile fact and no unmet mandatory requirement."
   - Proposed: same text, ending: "…backed by a Career Profile fact, or by an Added fact of that Application, and no unmet mandatory requirement. The Posting Match uses the Career Profile only; the Application Match adds that Application's Added facts."
4. **New term, Added fact**: "A skill or experience the Candidate states for one Application, confirmed as real work. It is not in the Career Profile unless the Candidate also saves it there. It is frozen once the Application is submitted or marked manually completed. _Avoid_: Extra skill, custom skill, learning goal."
5. **Rule "Generated documents may reorder and rephrase Career Profile facts…"** becomes "…Career Profile facts and the Application's Added facts…".
6. **Rule "Career Profile edits create a new version that needs approval; sent Applications keep their version."** gains: "Added facts are not Career Profile edits; ticking "also save" creates such an edit as a draft."
7. **Rule "Applications … cannot be edited or deleted in the MVP, apart from …"** gains "adding, editing and removing Added facts before submission".
8. **Override** definition is unchanged. Add to the Activation Gate rule: "An Application whose strong Match depends on Added facts may be a sample." (only if open question 3 is answered as recommended).

## Open questions for the owner

1. **Blocking.** When added facts lift a weak-Match posting to strong, may Eve submit it automatically, or should the Candidate confirm first? Recommended: require a one-tap "Confirm with added facts" for the first release, on the grounds that the Candidate typed the facts but Eve alone judged coverage; automatic submission after that confirmation. This keeps OD-3's "can become eligible" while adding no unattended path to a claim Eve never checked.
2. **Non-blocking.** Entry from the FEAT-0009 alert: in scope as a button that opens the add form with an empty field and the term as a hint (recommended), or backlog? Recommended: in scope, because the owner's problem is exactly "the documents named something I have done". Not pre-filling the term as the fact avoids storing a bare word as a claim.
3. **Non-blocking.** May an Application whose strong Match depends on added facts be an Activation Gate sample? Recommended: yes, since the Candidate reviews its documents and the gate tests the whole pipeline, but the gate counts those samples separately in the review screen so the Candidate sees which relied on added facts. Alternative: no, samples must be strong on the Career Profile alone, which gives a cleaner baseline.
4. **Non-blocking.** Where do added facts print on the resume? Recommended: under a backend-made "Additional experience" heading, not attached to a Career Profile employer. Alternative: the Candidate picks a role to attach it to when adding (more control, more form fields).
5. **Non-blocking.** Limits: 300 characters and 10 facts per Application. Recommended as written; say if you want different numbers.
6. **Non-blocking.** After an Uncertain Submission is marked "not submitted", should added facts become editable again? Recommended: yes, because the Application returns to the automatic queue and the documents will need regenerating if the facts change; the earlier sent documents stay recorded.
7. **Non-blocking.** Should the Confirmed Submission email list the added facts used? Recommended: yes, as one short line list, to match "links to the exact documents and answers used".

## TL;DR for downstream agents

The Candidate can add up to 10 short statements of real experience ("added facts") to one Application, on its detail page, after ticking an affirmation that this is work they did, not something they hope to learn. Added facts are Application-scoped, Candidate-authored (no source quote), editable until the Application is submitted or marked manually completed, then frozen, and deleted with the Application's detailed records. The truth guard is unchanged except that an added fact id of this Application is citable like a Career Profile fact; everything else still blocks as `unknown_fact`, and posting terms and employer or role names still cannot be borrowed. An optional checkbox also puts the fact into the Career Profile draft through the existing approval path; the Application keeps its own copy regardless. The Application Match is recomputed on the server with added facts (the Posting Match and ranking are untouched) and drives automatic submission eligibility, subject to the Candidate's confirmation (recommended); Override records, the daily cap and the Activation Gate work as before. Changing added facts after documents exist makes the documents stale and the Application not submittable until the Candidate regenerates; Eve never regenerates on its own. The blocked alert gets a thin "Add a fact" entry that opens the form without pre-filling the term as a claim, Outreach Messages keep citing the Career Profile only, and three CONTEXT.md definitions (Career Profile, Tailored Document, Match) plus a new term "Added fact" need amending.
