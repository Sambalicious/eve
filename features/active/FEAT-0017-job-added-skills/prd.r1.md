# FEAT-0017 Job added skills: PRD (round 1)

Supersedes `prd.md`. Inputs: `run-brief.md` (owner request, OD-1 to OD-4, and round 2 OD-5 to OD-10, all binding), `CONTEXT.md`, EPIC-0012 `scope.md` (a) (b), FEAT-0009 `prd.md` backlog, FEAT-0014 `prd.md`, `packages/contracts/src/career-profile.ts`, `apps/api/src/documents/document-claims.ts` (`PostingGuard.gaps`, `gapKeywordIn`), `apps/web/src/components/application-record/ui/ats-score-card.tsx`. Code read in the shared checkout at HEAD `2873d07b`, not a named commit.

Terms. **Posting gap term**: a keyword in the ATS score card's "Not in your profile" list (`ats.gaps`): a keyword the posting asks for that the Career Profile does not state. **Added fact**: something the Candidate states, on one Application, that they have actually used or done. It belongs to that Application only. Two kinds:

- **Skill-only fact**: made by ticking a posting gap term, with no sentence. Its text is the gap term as the posting words it. It names a skill and nothing else (no employer, period, outcome or level).
- **One-liner fact**: one sentence of at most 300 characters written by the Candidate, tied to a Career Profile role the Candidate picks. It may be a ticked gap term with an added sentence, or a free-entry sentence not tied to a gap.

**Posting Match**: the Match Eve stores for the Job Posting from the approved Career Profile (`match_evidence`). **Application Match**: the Match recomputed for one Application from the Career Profile plus its added facts.

## Problem statement

The Career Profile is drafted from one resume, so it cannot cover everything the Candidate has done, and each Job Posting asks for a different slice. The ATS score card already shows the result: for a posting it lists "Not in your profile" terms such as "Figma, design systems, component library, CI/CD pipelines, frontend testing", all things the Candidate has used and never listed. Eve cannot cite them, so the Tailored Documents leave them out or are blocked on them, and Match counts them as uncovered, so a role the Candidate could do well is skipped as a weak Match. Today the card tells the Candidate to leave the page, edit the whole Career Profile, get a new version approved and generate again. That is slow and puts a one-job detail into the permanent record. The Candidate wants to tick the gap terms they have used, right on that list, optionally say one line about what they did, and generate the documents from the same page.

## Goals

- The Candidate ticks the posting gap terms they have really used, from the ATS score card on the Application page, and generates documents that may cite them.
- Skill-only ticks are cheap (one tap, no typing) and safe: they can only show in the resume Skills section and be named in the cover letter, never as an experience bullet. A one-line sentence with a picked role unlocks an experience bullet.
- Added facts are used for that Application only, unless the Candidate also saves one to the Career Profile as a draft through the existing approval path (OD-1, OD-6).
- Added facts count toward that Application's Match, so a posting weak only because of a resume gap can become eligible (OD-3), with a one-tap Candidate confirmation before it enters the automatic queue (OD-7).
- The truth guard blocks exactly what it blocks today. The only change is that added facts are citable, with a narrower citing rule for skill-only facts (OD-2, OD-5).
- What was used is auditable: each sent Application keeps the added facts its documents cited.

## Non-goals

- No aspirational or "learning X" content. Eve neither accepts nor writes it (OD-2).
- No AI suggestion of what to add, no inference from the posting beyond the existing gap list, no import from LinkedIn or elsewhere. The Candidate ticks or types every added fact.
- No change to the truth guard's accept or block decisions for inputs that cite no added fact, no new bridge terms, and no change to the gap, `posting_term` or `names_target` rules.
- No change to Eligibility, Role Preference, the daily cap, the Activation Gate threshold, or what an Override is.
- No editing of added facts after the Application is submitted or marked manually completed. No sharing of added facts across Applications (reuse goes through the Career Profile checkbox).

## Future backlog

- **Reuse an added fact on another Application** — suggest earlier added facts and ticked terms when the same technology appears in a new posting.
  - *Why it was deferred*: needs data on how often the same fact recurs; the Career Profile checkbox covers the known case.
  - *Why it's worth picking up*: avoids re-ticking the same terms job after job.
  - *Rough prerequisite*: some weeks of added-fact use.
- **Promote from the Application list** — a "save to Career Profile" action on a frozen Application's added fact, after the fact.
  - *Why it was deferred*: OD-6 puts the choice at add time; a later promote needs its own rules for frozen records.
  - *Why it's worth picking up*: the Candidate may only realise later that a fact is permanent.
  - *Rough prerequisite*: this feature live.
- **Outreach Messages from added facts** — see section 8.
  - *Why it was deferred*: FEAT-0014 states its own claim source; changing it is a separate decision (OD-10 keeps Career Profile only).
  - *Why it's worth picking up*: consistency between documents and texts.
  - *Rough prerequisite*: this feature, and a Candidate-supplied source type in the Outreach claim rules.
- **Add a sentence after the send** — upgrade a skill-only fact to a one-liner on a frozen Application, for the record or for reuse.
  - *Why it was deferred*: frozen records need their own rules (before the send it is in scope, 1.4).
  - *Why it's worth picking up*: the Candidate may remember the detail after the send.
  - *Rough prerequisite*: Promote from the Application list.
- **Bulk "I use all of these"** — one tap to tick every gap term.
  - *Why it was deferred*: it invites ticking terms the Candidate has not used; the per-term tick is the control.
  - *Why it's worth picking up*: a 12-term list is a lot of taps.
  - *Rough prerequisite*: v1 data on how many ticks are later dropped.
- **Added-fact reporting** — which added facts turned a skip into a Confirmed Submission.
  - *Why it was deferred*: needs v1 data and the Data Analyst role, which is not enabled.
  - *Why it's worth picking up*: shows whether the resume or the Career Profile systematically misses something.
  - *Rough prerequisite*: this feature live for some weeks.

## Target users

The Candidate (today the owner): a senior frontend or hands-on lead engineer in Nigeria applying to many roles through Eve. They know their own experience better than their resume shows, and they care about truth enough to have built a guardrail for it. They open an Application detail page after Eve has evaluated a posting, read the "Not in your profile" list, and want to say "yes, I have used these" for that one job, then generate documents.

## User stories

1. As a Candidate, I want to tick the gap terms on the ATS score card that I have really used so that the documents for that job can list them.
2. As a Candidate, I want to add one sentence to a ticked term and pick the role it belongs to so that it can appear as an experience bullet under that role.
3. As a Candidate, I want to confirm each added fact is something I have actually done so that Eve never writes about skills I only hope to learn.
4. As a Candidate, I want to add a fact that is not on the gap list, or from a blocked-document alert, so that any real gap can be fixed from the page.
5. As a Candidate, I want to edit or remove an added fact before I send the Application so that I can fix a typo or take back a claim.
6. As a Candidate, I want to see which added facts are on an Application and which were used in its documents so that I know what I am sending.
7. As a Candidate, I want a per-skill "also save to Career Profile" checkbox so that a fact that is true in general goes through the normal approval path without retyping.
8. As a Candidate, I want Match for this Application to count my added facts, and a one-tap confirmation before such a job is submitted automatically, so that a role I am qualified for is not skipped, and nothing goes out on facts I did not re-check.
9. As a Candidate, I want a clear notice when documents were generated before I changed a fact so that I know to regenerate.
10. As a Candidate, I want added facts frozen once the Application is submitted, and deleted with the Application's other detailed records when I delete them, so that the record of what I sent is true and my data is under my control.

## Acceptance criteria

Terms. **Editable Application**: an Application not yet submitted or marked manually completed and not currently generating or submitting (the exact status set is the Architect's, listed in the API contract). **Frozen Application**: the opposite. **Affirmation**: the control in 3.1. **Added-fact set**: the Application's added facts (ids, kinds, texts, roles) at one moment.

**1. Tick a gap term on the ATS score card (stories 1, 2, 6)**

- [ ] 1.1 Given an Editable Application whose documents carry an ATS result with posting gap terms, when the Candidate opens the Application page, then the "Not in your profile" line on the ATS score card lists each gap term as its own tickable item, each with its Affirmation (3.1), instead of the current plain list with the "add it to your Career Profile" link. The link may remain as a secondary line.
- [ ] 1.2 Ticking a term and saving stores one skill-only fact on that Application (and no other) with the term as its text, the gap term it answers, its creation time and whether "also save to Career Profile" was ticked (6.1). Ticking needs no sentence. Several terms may be ticked and saved in one action; each becomes its own fact.
- [ ] 1.3 A ticked, saved term leaves the "Not in your profile" list at once and appears under "Added for this job" with the label "skill only". The page recomputes the gap list and the ATS keyword coverage from the Career Profile plus added facts on the server, with no AI call. The ATS score of existing documents is shown as stale (5.6) until the Candidate regenerates.
- [ ] 1.4 On each ticked term the Candidate may expand "Add a sentence" to write a one-liner and choose a role (2.1). Saving it makes the term's fact a one-liner fact (kind changes from skill-only to one-liner; one fact, not two).
- [ ] 1.5 The gap term list is read from the Application's current ATS result. When the Application has no ATS result yet (no documents generated, or a pasted posting whose keywords are not known), the ATS card has no gap list and the Candidate uses free entry (2.2). (Open question 2.)
- [ ] 1.6 Un-ticking a saved, unfrozen term removes its fact (4.1).
- [ ] 1.7 Limits. At most 10 one-liner facts per Application (OD-10). The 11th is refused with a message naming the limit. Skill-only facts are bounded by the gap list, with a safety ceiling of 40 per Application. The OD-10 limit as worded ("10 per Application") would block ticking the owner's own 12-term example, so this PRD applies it to one-liner facts; see open question 1.
- [ ] 1.8 Web and API both enforce the limits and the rules in sections 2 and 3; the web check is for convenience only. Works on mobile and desktop with the same controls.
- [ ] 1.9 A term ticked twice (case-insensitive after trimming) is refused as already added.

**2. One-liner facts and free entry (stories 2, 4)**

- [ ] 2.1 A one-liner fact has text (trimmed, 1 to 300 characters) and a **role**: one Career Profile role (employer and title entry) chosen from a dropdown listing the roles of the Career Profile version the Application uses. The role is required for any one-liner; a one-liner without a role is refused. A skill-only fact has no role.
- [ ] 2.2 Free entry: the Added facts block has an "Add a fact" action for a sentence not tied to a posting gap term. It is a one-liner fact (text, role, Affirmation, save-to-profile checkbox) with no gap term attached. It works for any Editable Application, with or without an ATS result.
- [ ] 2.3 Given a one-liner tied to a gap term, the sentence must name that term (same stem matching the gap check uses), otherwise it is refused with "Say what you did with {term}." Otherwise the fact would not close the gap. (Open question 3.) A sentence may also name other gap terms; they count as covered by it as the gap check already reads the cited text.
- [ ] 2.4 If the Career Profile version the Application uses has no experience role, the one-liner and free entry are unavailable; the form says a role is needed in the Career Profile first and links to it. Skill-only ticks stay available.
- [ ] 2.5 Text with an email, phone number or URL is refused with a field message (same detector as `contact-detail.ts`). Empty or over-length text is refused with a field message; nothing is stored. A one-liner that duplicates another added fact's text (case-insensitive after trimming) is refused as already added.
- [ ] 2.6 Helper text states what to write: what you did and, if you can, with what and where. It gives one example, such as "Set up GitHub Actions CI/CD at Acme".
- [ ] 2.7 Entry from the blocked alert (OD-10). Given a FEAT-0009 blocked alert of failure kind `unsupported_terms`, the alert offers "Add a fact about {term}". It opens the free-entry form (2.2) with the text empty and a helper line naming the term ("The documents mentioned {term}. If you have done this, say what you did."). The term is never inserted as the fact text. The action is hidden for failure kinds `contact_detail`, `names_target`, `no_fact` and `unknown_fact`, and for a Frozen Application. It only adds the fact; it does not regenerate, and the page then shows the stale notice (5.6).

**3. Real experience only (OD-2, story 3)**

- [ ] 3.1 Every added fact, skill-only or one-liner, needs the Affirmation: "I have done this in real work, a project or study. It is not something I plan to learn." For a ticked gap term the tick row carries it (the tick means "I have used this"); for free entry and one-liners it is a required checkbox, unticked by default. Final wording is the Copywriter's; the meaning is fixed.
- [ ] 3.2 The API refuses any added fact whose request does not carry the Affirmation (not just the web form). The affirmation state and its time are stored with the fact.
- [ ] 3.3 Eve rejects a one-liner that states a plan or aspiration. A deterministic phrase check (the Architect owns the list) refuses text containing "learning", "want to learn", "plan to", "will learn", "familiar with" and "exposure to" with the message "Write only what you have done." This is a guard against a mistake, not a proof of truth; the Affirmation is the control. Skill-only facts carry only the posting's own gap term, so the check does not run on them.
- [ ] 3.4 Documents may state an added fact as the Candidate wrote it, reordered or rephrased, under the same rules as Career Profile facts. They never use hedge or aspiration wording about it ("learning", "familiar with", "exposure to", "currently studying") unless a Career Profile fact already says it. The generation prompt tells the model so.

**4. Edit, remove and freeze (stories 5, 10)**

- [ ] 4.1 Given an Editable Application, the Candidate can remove any added fact (one tap, no confirmation, undone only by adding again), edit a one-liner's text and role (same rules as section 2, Affirmation shown as already given), or add a sentence and role to a skill-only fact (1.4). A one-liner is never turned back into a skill-only fact; the Candidate removes it and ticks the term again.
- [ ] 4.2 Given a Frozen Application, add, edit, tick, un-tick and remove are refused by the API with a clear status, and the web page shows the facts read-only with a line saying the Application was sent.
- [ ] 4.3 An Application becomes Frozen at the first of: it is submitted (automatic, Activation Gate sample approval, or any state where the submit step ran), or it is marked manually completed. An Uncertain Submission is Frozen. When the Candidate marks an Uncertain Submission "not submitted", the Application is Editable again, the earlier sent documents stay recorded, and changing facts then makes the documents stale (OD-10).
- [ ] 4.4 Add, edit, tick and remove are refused for an Application whose documents are generating or submitting; the page says to wait.
- [ ] 4.5 Two simultaneous changes to the same Application cannot exceed the limits in 1.7 or leave a stale list: the later request fails with a conflict message and the page reloads the list.
- [ ] 4.6 Added facts of an Application are never visible to, or usable by, another Application or another Candidate.

**5. Documents and truth guard (stories 1, 2, 6, 9)**

- [ ] 5.1 Generating documents for an Application includes its added facts in the model input as facts in addition to the approved Career Profile facts, with fact ids distinct from Career Profile ids, each labelled with its kind (skill-only or one-liner) and, for a one-liner, its role. The prompt states 3.4 and the placement rules 5.3 to 5.5.
- [ ] 5.2 Truth guard: every document line still cites at least one fact. A citation of an added fact id is valid; a citation of an id that is neither in the approved version nor in this Application's added facts is blocked as `unknown_fact`. The set of facts a validation accepts is the approved version's facts plus this Application's added facts, no more.
- [ ] 5.3 **Skill-only facts.** A skill-only fact may be cited by a resume Skills line and named in the cover letter, and by nothing else. An experience bullet, a summary line or an education line that cites a skill-only fact, alone or together with other facts, is blocked with a distinct failure kind (the Architect names it, for example `skill_only_in_bullet`). This is deterministic; no judge can release it.
- [ ] 5.4 In the cover letter a skill-only fact may be cited only for a plain mention of the skill. A letter line citing one may not attribute it to an employer, role, period, outcome, number or level the cited facts do not state, which the existing claim checks already enforce on the fact's text; the Architect confirms whether a mixed citation (a skill-only fact plus a profile fact in one letter line) needs an extra rule so a skill is not credited to an employer by association.
- [ ] 5.5 **One-liner facts.** A one-liner fact may be cited by an experience bullet printed under its picked role, by the Skills line, and in the cover letter. A bullet citing a one-liner fact prints under the role the Candidate picked, in that role's position, not under any other role or a new heading. The Architect confirms the resume shape; placement itself is settled by OD-9.
- [ ] 5.6 Given documents generated before an added fact was added, ticked, edited or removed (the Added-fact set differs from the one recorded on the documents), the Application shows "Your added facts changed after these documents were written. Regenerate to use them." and the documents are stale. A stale Application is not submittable by automatic submission until regenerated (5.7).
- [ ] 5.7 Regenerate is a Candidate action only. Eve never regenerates automatically on an added-fact change (it costs an AI call and could burn the monthly ceiling). The documents that would be sent are always the ones whose recorded Added-fact set equals the Application's current set; otherwise the Application is stale and waits.
- [ ] 5.8 Added facts have no source quote and are not subject to the source-quote check. They are subject to every claim check a profile fact is: a line citing one may not add numbers, dates, names, technologies or qualifications that the cited facts (including the added fact) do not contain.
- [ ] 5.9 An added fact is not a licence for the posting to lend terms. The `posting_term`, `names_target` and gap rules are unchanged: a posting keyword is citable only because the Candidate ticked or wrote it, and the gap check passes for a line only when its cited facts state the keyword.
- [ ] 5.10 Each generated document records the ids, kinds, texts and roles of the added facts that were available at generation, and which it cited, so a sent Application can show exactly what was in play.
- [ ] 5.11 A removed added fact cannot appear in any document generated afterwards. Documents generated before the removal are stale under 5.6.
- [ ] 5.12 If generation is blocked (FEAT-0009 alert), added facts are retained and still listed; they do not by themselves unblock anything.

**6. Also save to Career Profile (OD-1, OD-6, story 7)**

- [ ] 6.1 Each added fact has its own unticked checkbox "Also add to my Career Profile (needs your approval)". In a multi-tick save, each ticked term has its own checkbox. Final wording is the Copywriter's.
- [ ] 6.2 Given the checkbox ticked, when the added fact is stored, then in the same request a draft Career Profile version is created or updated (the existing draft path) containing the fact with `sourceQuote: null`. A skill-only fact goes into a skills-kind section of the draft, so existing rules for skill facts apply and it cannot later be cited by a bullet in a way a skill-only fact may not; a one-liner goes into a section named "Added from applications" of kind `other` (the Architect confirms both against `career-profile.ts`). Nothing is approved; the Career Profile in use does not change; no other Application or posting is affected.
- [ ] 6.3 If a draft Career Profile already exists, the fact is added to it without touching the Candidate's other draft edits. If adding would break a Career Profile limit (`CAREER_PROFILE_LIMITS`), the added fact is still stored on the Application, the profile draft is not changed, and the Candidate sees "Saved to this job only: your Career Profile draft is full." (partial success).
- [ ] 6.4 If the same text is already in the draft or the approved Career Profile, no duplicate is created and the Candidate is told it is already there.
- [ ] 6.5 The Application keeps its own copy for its whole life. Approving, editing or deleting the draft fact never changes the Application's added fact, its documents or its Match. After approval, new Applications use the profile fact; this Application still lists its added fact (marked "also in Career Profile version {n}" once approved, as a convenience, not a link).
- [ ] 6.6 Removing or un-ticking an added fact never removes it from the Career Profile draft or a later version. The page says so beside the remove action when the checkbox was ticked.
- [ ] 6.7 The draft goes through the existing review and approval (facts with no quote show as Candidate-written). The checkbox does not bypass approval.
- [ ] 6.8 If the Career Profile has no approved version yet, the draft is still created; the Application then cannot generate until a version is approved (existing behaviour).

**7. Match and its consequences (OD-3, OD-7, OD-8, story 8)**

- [ ] 7.1 The Posting Match is never changed by an added fact. A separate Application Match is computed on the server, with no AI call, from the Career Profile in use plus the Application's added facts, using the same covering rule as the Posting Match, with the kind rules in 7.2.
- [ ] 7.2 **How facts count (recommended; open question 4).**
  - A one-liner fact counts like a profile fact: it backs a core responsibility or mandatory requirement when the covering rule says it does.
  - A skill-only fact counts toward the ATS keyword coverage (1.3) always. It counts toward a mandatory requirement or core responsibility only when that requirement's or responsibility's own text names the skill (same stem matching as the gap check). It never backs a responsibility that does not name it, so a bare "Figma" cannot cover "own the design process end to end".
  - A fact that matches nothing changes nothing.
- [ ] 7.3 The Application Match is recomputed when an added fact is added, ticked, edited or removed. It is stored with the Career Profile version and the Added-fact set it used.
- [ ] 7.4 The Candidate sees both numbers on the Application: "Match with your Career Profile: {n}/{m}" and "With the facts you added: {n}/{m}", and which added fact covers which responsibility, with skill-only coverage marked as such.
- [ ] 7.5 Eligibility is unchanged. A posting excluded for location, sponsorship, pay or hours stays excluded whatever the added facts say. Added facts can lift an Application only where Match was the sole reason for the skip.
- [ ] 7.6 **One-tap confirm (OD-7).** Given an Application skipped for weak Match whose Application Match reaches the strong threshold only with added facts (at least the minimum core Match, no unmet mandatory requirement), the Application page shows what lifted it (7.4) and a "Submit with your added skills" action. Until the Candidate taps it, the Application is not queued for automatic submission. After the tap and a non-stale document set, it joins the automatic queue under the same rules as any strong-Match Application: after the Activation Gate, within the daily cap, not in global or cost pause.
- [ ] 7.7 The confirmation is recorded with the Added-fact set and Application Match it covers. Any change to the Added-fact set voids it: the Application returns to "documents ready, not queued" with the stale notice, and the Candidate regenerates and confirms again. The queue never sends documents from a different Added-fact set than the one confirmed. An Application strong on the Career Profile alone needs no confirmation (7.12).
- [ ] 7.8 An Override record is unaffected: it stores the decision the Candidate saw. If added facts later make the Application Match strong the Override is not needed and its stored decision is not rewritten; the page shows both. If the Application Match is later weakened (a fact removed), an Override sent only on the earlier decision is invalidated as today ("only while the posting's decision is unchanged"), and the Application leaves the automatic queue.
- [ ] 7.9 **Activation Gate samples (OD-8).** An Application whose strong Match depends on added facts may be a sample like any other. The review screen marks it ("Strong only with added facts"), lists the facts, and shows its documents as usual. An Override is still never an Activation Gate sample.
- [ ] 7.10 The daily cap counts such an Application as any other automatic submission. Nothing about the cap changes.
- [ ] 7.11 Added facts never raise the Match of a different Application of the same posting or company, and a same-company review is unchanged.
- [ ] 7.12 Match recompute is limited to the Application. Daily discovery, ranking and the Postings page keep using the Posting Match and rank numbers, unchanged. An Application with added facts whose Match is strong on the Career Profile alone follows the existing automatic path with no confirmation.

**8. Outreach messages (FEAT-0014; OD-10)**

- [ ] 8.1 Outreach Messages do not use added facts in this release. They keep citing the approved Career Profile only. If the Candidate ticked "also add to my Career Profile" and the version is approved, new messages may use the profile fact like any other.
- [ ] 8.2 The Application page says so beside the Added facts block only when an Application has added facts and its Outreach block is shown: "Texts you copy to send are written from your Career Profile only." (Copywriter owns the wording.)

**9. Records, deletion and safety (story 10)**

- [ ] 9.1 Added facts are detailed Application records. Deleting the Application's detailed records (per Application, in bulk, or by 12-month expiry) deletes its added facts, the stored Application Match and the confirmation (7.7) with them. The minimal requisition record stays. The Candidate's Career Profile draft or version is not touched.
- [ ] 9.2 The documents' record of cited added facts (5.10) is deleted with the documents.
- [ ] 9.3 Added fact text and the ticked terms are sent to the AI provider only after the existing provider approval, only in documents generation for that Application, and never in a request for another Application. They are not logged in application logs, email text or the daily summary.
- [ ] 9.4 Added-fact text is untrusted input. It is stored as plain text, rendered escaped on the web, and placed in the model prompt inside a delimited `<added_facts>` block labelled as Candidate-stated experience. It cannot change rules, the prompt's instructions, other Applications, or Eligibility. Instruction-like text is not screened out, as CONTEXT.md already accepts for resume quotes, because the claim checks still validate every line against the cited facts.
- [ ] 9.5 A Confirmed Submission email lists the added facts used as one short line list, matching "links to the exact documents and answers used" (OD-10). The list is also available on the Application page.

**10. Truth-guard safety (stories 3, 6)**

- [ ] 10.1 The validator's accept or block decisions on a document are identical to today's for every input that cites no added fact. Existing guard specs and `realistic-lines.spec.ts` pass unchanged.
- [ ] 10.2 Test: a line citing only a one-liner fact passes when its claims appear in the fact's text and is blocked when it adds a number, name or technology not in it.
- [ ] 10.3 Test: a resume Skills line citing a skill-only fact passes the gap check for that term; the same term with no added fact is blocked as `gap`.
- [ ] 10.4 Test: an experience bullet citing a skill-only fact, alone or with a profile fact or one-liner, is blocked under 5.3; a cover letter line naming the skill passes; a letter line that credits the skill to an employer or outcome is blocked.
- [ ] 10.5 Test: a line citing an added-fact id of a different Application, a removed added fact, or an unknown id is blocked as `unknown_fact`.
- [ ] 10.6 Test: a bullet citing a one-liner fact prints under the role picked, not another; removing the role's section from the profile version in use is impossible for a sent Application (it keeps its version).
- [ ] 10.7 Test: a generated line may not turn an added fact into aspiration ("learning X", "familiar with X"); the existing meaning check and support-inflation checks apply.

## Assumptions

- One Candidate per installation (CONTEXT.md), though the data model is tenant-scoped; added facts follow the Application's tenant.
- The 300-character and 10 one-liner limits are accepted (OD-10). The safety ceiling of 40 skill-only facts is a PRD assumption; easy to change.
- Application Match is a separate stored result, not an overwrite of `match_evidence`, so daily discovery and the Postings page are unaffected.
- The covering rule for Match (how a core responsibility is judged "backed by a fact") works on added facts the same way as on profile facts, with the kind rules in 7.2. How is the Architect's decision.
- The ATS gap list is already computed per Application document; recomputing it from the Career Profile plus added facts needs no AI call (Architect confirms the existing gap computation can take the extra facts).
- Added facts have a distinct id namespace from profile fact ids so the validator can tell them apart.
- No AI is used to write, expand or classify added facts.
- Copy IDs and wording belong to the Designer and Copywriter; this PRD fixes meaning only.

## CONTEXT.md amendments

All made in the Architect/lead hand-off, not by this PRD.

1. **Career Profile**
   - Old: "The Candidate's approved, factual record of experience, skills, dates, and achievements. It is the only source of claims allowed in generated documents."
   - Proposed: "The Candidate's approved, factual record of experience, skills, dates, and achievements. It is the only standing source of claims. A Tailored Document may also cite the Added facts of its own Application."
2. **Tailored Document**
   - Old: "A resume or cover letter generated for one Job Posting from the Career Profile only."
   - Proposed: "A resume or cover letter generated for one Job Posting from the Career Profile and that Application's Added facts only."
3. **Match**
   - Old: "How well the Career Profile covers the core responsibilities of a Job Posting, separate from Eligibility. A strong core Match has at least the Candidate's minimum core Match (default 70%) of core responsibilities backed by a Career Profile fact and no unmet mandatory requirement."
   - Proposed: same text, ending: "…backed by a Career Profile fact, or by an Added fact of that Application, and no unmet mandatory requirement. The Posting Match uses the Career Profile only; the Application Match adds that Application's Added facts. A skill-only Added fact backs only a requirement that names the skill."
4. **New term, Added fact**: "A skill or experience the Candidate states for one Application, confirmed as real work. Either skill-only (a ticked posting gap term, citable only by resume Skills lines and named in the cover letter) or a one-liner (a sentence tied to a Career Profile role the Candidate picks, citable by an experience bullet under that role). It is not in the Career Profile unless the Candidate also saves it there. It is frozen once the Application is submitted or marked manually completed. _Avoid_: Extra skill, custom skill, learning goal."
5. **Rule "Generated documents may reorder and rephrase Career Profile facts…"** becomes "…Career Profile facts and the Application's Added facts…".
6. **Rule "Career Profile edits create a new version that needs approval; sent Applications keep their version."** gains: "Added facts are not Career Profile edits; ticking "also save" creates such an edit as a draft."
7. **Rule "Applications … cannot be edited or deleted in the MVP, apart from …"** gains "adding, editing and removing Added facts before submission".
8. **Activation Gate rule** gains: "An Application whose strong Match depends on Added facts may be a sample, and the review screen marks it. A weak-Match posting lifted by Added facts is submitted automatically only after the Candidate's one-tap confirmation."

## Open questions for the owner

Answered and removed from the round 0 list: OD-10 (limits, alert entry, Uncertain Submission, email, outreach), OD-8 (gate samples), OD-7 (confirm), OD-9 (role placement). New:

1. **Blocking for the Spec Writer.** The 10-fact limit (OD-10) as worded would stop the Candidate ticking more than 10 gap terms, and the owner's own example list has 12. Recommended: the 10 limit applies to one-liner facts only; skill-only ticks are bounded by the posting's gap list with a safety ceiling of 40. Confirm, or give a single cap that covers both.
2. **Non-blocking.** The gap list exists only once documents have been generated (it comes from the ATS result), and a pasted posting without keywords has none. Recommended: accept this as written (the free-entry action covers the gap), rather than computing the gap list before the first generation.
3. **Non-blocking.** A one-liner tied to a gap term must name that term (2.3), otherwise the gap stays open. Recommended: require it, with the message "Say what you did with {term}." Alternative: let any sentence stand and keep the term as a separate skill-only fact.
4. **Non-blocking, but my recommendation is already written into 7.2.** How skill-only ticks count toward Match: recommended that they count toward ATS coverage always but toward a core responsibility or mandatory requirement only when its own text names the skill; one-liners count in full. Unsure; a safer alternative is that skill-only never backs Match, only ATS coverage, which would make fewer weak-Match postings eligible. The OD-7 confirm limits the downside either way.

## TL;DR for downstream agents

The primary entry is the ATS score card's "Not in your profile" list on the Application page: the Candidate ticks each gap term they have really used (with the "I have done this" affirmation), which stores a skill-only added fact whose text is the posting's term. A skill-only fact may be cited only by a resume Skills line and named in the cover letter, never by an experience bullet (a new deterministic block); an optional sentence of up to 300 characters, naming the term and tied to a Career Profile role the Candidate picks, makes it a one-liner fact that may be cited by a bullet printed under that role. Free-entry "Add a fact" (a sentence plus role) and a thin entry from the FEAT-0009 blocked alert (term as hint, never as the fact text) stay in scope. Added facts are Application-scoped, Candidate-authored, editable until the Application is submitted or marked manually completed, then frozen, and deleted with the Application's detailed records; a per-fact checkbox, off by default, also drafts the fact into the Career Profile through the existing approval path. The Application Match is recomputed on the server (Posting Match and ranking untouched); one-liners count like profile facts and skill-only facts count only for a requirement that names the skill (recommended, open question 4); a weak-Match posting lifted to strong by added facts needs a one-tap confirmation before the automatic queue, voided by any change to the facts, and such an Application may be an Activation Gate sample, marked on the review screen. Changing added facts makes existing documents stale until the Candidate regenerates, outreach texts keep citing the Career Profile only, the submission email lists the added facts used, and three CONTEXT.md definitions plus a new term "Added fact" need amending.
