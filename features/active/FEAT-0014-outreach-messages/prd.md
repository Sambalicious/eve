# EPIC-0014 Outreach messages: PRD

Inputs: the owner's request (verbatim below) and binding decisions, `CONTEXT.md`, `DESIGN.md`, `README.md`, EPIC-0009 `prd.md` (house style), EPIC-0012 `scope.md` (EPIC-0012 has no `prd.md`; its scope note was used for the tailoring flow and the truth guard), `apps/api/src/documents/` (`documents.service.ts`, `document-claims.ts`, `contact-detail.ts`, `details-deletion.ts` in `records/`), `apps/api/src/ai/model-gateway.ts`, `packages/contracts/src/documents.ts`, `apps/web/src/entities/application/model/copy.ts`. Code was read in this worktree, not at a named commit.

The owner's request, verbatim: "I also want to be able to copy linkedin /email intro messages to the companies decision makers or employee for referral or what i bring to the table for manual application Add this"

Terms this PRD adds, for `CONTEXT.md` under Correspondence (the Architect or orchestrator adds them; this PRD does not edit `CONTEXT.md`):

- **Outreach Message**: a short text Eve writes for one Application and one kind, from the approved Career Profile only, for the Candidate to copy and send themselves. Eve sends nothing. _Avoid_: DM, email draft, template, Message (alone; it collides with Unmatched Message).
- **Referral request**: an Outreach Message asking an employee of the company to refer the Candidate.
- **Introduction**: an Outreach Message to a hiring manager or other decision maker saying what the Candidate brings.
- **Application note**: a short Outreach Message for a manual application, for a form field or the body of an email application.
- **Reader**: the person the Candidate will send an Outreach Message to. Eve does not know who they are. The Candidate types the Reader's name; Eve never supplies one.

## Problem statement

Eve prepares and submits applications through employer forms. A form application from a Candidate based in Nigeria competes with every other form application for the same posting. The two things most likely to get a form application read are a referral from an employee and a direct, specific note to the person who decides. Today Eve offers nothing for either. The Candidate writes these texts by hand, from memory, for every posting they care about. That is slow, and it is where overclaiming happens: a hand-written line like "I led a team of twelve" or "as we discussed" is easy to write and false. The truth guard that protects Tailored Documents does not cover text written outside Eve. Manual Applications make this worse. The Candidate applies by hand on the employer's site, so a short note for a form field or an email application is part of the work, and Eve currently stops at the documents.

The owner asked for copyable LinkedIn and email intro texts in three situations: a referral request to an employee, an introduction to a decision maker saying what the Candidate brings, and a note for a manual application. The texts live on the Application detail page, where the company, role, posting and Tailored Documents already are. Eve writes the text from the approved Career Profile under the same claim rules as the documents. Eve does not send it, find the person, open LinkedIn, fill a form or track a reply.

It matters at one point in the flow: an Application exists (prepared, documents ready, blocked, failed, or already submitted) and the Candidate wants to put a person's attention behind it.

## Goals

- From any Application's detail page the Candidate can get a Referral request, an Introduction and an Application note, each within a stated character budget, in under a minute per text.
- Every statement about the Candidate in any text can be traced to a fact in the approved Career Profile version recorded with the text. No text claims a relationship, a referral already given, or that the Reader knows the Candidate.
- The Candidate can copy the text to the clipboard, or open it in their email app through a `mailto:` link, with no request leaving the browser and Eve sending nothing.
- A failed, blocked or paused run never costs the Candidate a good text they already have.
- Generation uses the existing Anthropic approval, global pause, cost ceiling and metering. It adds no new way for career data to leave Eve.

## Non-goals

- Sending anything. No email sent by Eve, no LinkedIn message, no scheduled or queued send.
- Finding people. No contact discovery, no lookup of employees, hiring managers or emails, no scraping, no opening any LinkedIn page.
- LinkedIn automation of any kind, and ATS form filling for the note. Eve never types a note into a form.
- Reply tracking. Eve does not record that a text was copied, sent or answered, and records no Outcome from it.
- Multi-candidate sharing. A text belongs to the one Candidate whose Application it is.
- Editing in v1. The Candidate cannot edit the text, delete a single text, or choose its length. They write again or copy it and edit elsewhere. The one input is the Reader's name.
- Changing Tailored Documents, the validator's decisions for documents, the Match, Eligibility, the daily cap, the Activation Gate or any submission rule.

## Future backlog

- **Edit before copy** - edit the text in place, with the claim check re-run on the edited text.
  - *Why it was deferred*: the owner excluded editing from v1, and an editor needs a rule for text the Candidate adds that has no fact behind it.
  - *Why it's worth picking up*: form fields have different limits, and the Candidate will want to trim or add a personal line.
  - *Rough prerequisite*: a decision on whether Candidate-typed text is exempt from the claim check or re-checked; v1 usage data on how often the text is rewritten elsewhere.
- **Length choices** - a shorter version (for a 300-character LinkedIn connection note or a short form field) and a longer one.
  - *Why it was deferred*: v1 fixes one budget per kind; more lengths multiply cost and test cases.
  - *Why it's worth picking up*: a 500-character note does not fit a 300-character field, and the Candidate cannot trim it in v1.
  - *Rough prerequisite*: v1 budgets proven, and the claim check holding at lower lengths.
- **Company direction in the Introduction** - mention a verified forward-looking quote from the posting (EPIC-0012 rule 4 source).
  - *Why it was deferred*: it adds a claim about the company, which this epic keeps out of the text.
  - *Why it's worth picking up*: a message that shows the Candidate read the posting tends to read better to a hiring manager.
  - *Rough prerequisite*: EPIC-0012 stored direction quotes in use, and a rule that a quote never becomes a statement about the Candidate.
- **Reader details typed by the Candidate** - the Candidate types the Reader's title or team and the text uses it.
  - *Why it was deferred*: Eve must not invent a title; typed input needs its own source type in the claim rules.
  - *Why it's worth picking up*: a text that fits the Reader's actual role is more relevant.
  - *Rough prerequisite*: a "Candidate-supplied" source type distinct from Career Profile facts.
- **Sent mark and follow-up** - the Candidate marks a text as sent, and Eve offers a short follow-up after some days.
  - *Why it was deferred*: it needs state the owner excluded (no tracking) and a follow-up kind with its own claim rules.
  - *Why it's worth picking up*: most referrals and introductions need one nudge.
  - *Rough prerequisite*: v1 live, and a decision that a Candidate-set mark is not reply tracking.
- **Write all three at once** - one action that writes every kind.
  - *Why it was deferred*: three model calls from one click makes cost harder to see.
  - *Why it's worth picking up*: saves two clicks per Application.
  - *Rough prerequisite*: v1 cost per run known from the ledger.

## Target users

The Candidate, today the owner: a senior frontend or hands-on lead engineer living in Nigeria and applying to remote and relocation roles. They open an Application's detail page after Eve has prepared it, or after a block or failure, and decide whether to put a person behind it. They are careful about truth, which is why Eve exists, and they read a text before they send it. They are not asking Eve to find the person. They know who they will message and type that name.

## User stories

1. As a Candidate, I want a Referral request for an Application so that I can ask someone who works at the company to refer me without writing it from scratch.
2. As a Candidate, I want an Introduction for an Application so that I can tell a hiring manager or decision maker, briefly and specifically, what I bring.
3. As a Candidate completing a Manual Application, I want an Application note so that I can paste a short, specific note into a form field or the body of an email application.
4. As a Candidate, I want every statement about me to come from my approved Career Profile, and no claim that I know the Reader or have been referred, so that I never send something untrue.
5. As a Candidate, I want to type the Reader's name once and have the greeting use it, so that the text does not read as a mass message and Eve never guesses a name.
6. As a Candidate, I want to copy the text, or open it in my email app, with nothing sent by Eve, so that I stay in control of who receives it and when.
7. As a Candidate, I want to write a text again and keep my last good text if the new run fails, so that a bad run costs me nothing.
8. As a Candidate, I want these texts on every Application, whether Eve submits it or I do and whatever its document state, so that I can use them when I need them.
9. As a Candidate, I want these texts treated like the rest of my Application's details (private, deleted when I delete the details, gone at expiry), so that nothing about a person I wrote to outlives my choice.

## Acceptance criteria

Terms used below. **Kind**: `referral_request`, `introduction` or `application_note`. **Ready text**: the stored text for one Kind on one Application that passed every check. **Run**: one Write or Write again action for one Kind. **Statement**: a sentence that says something about the Candidate. **Ask sentence**: a sentence that only asks or thanks and says nothing about the Candidate. **Claim rules**: the rules Tailored Documents follow today (AC 5.3 in EPIC-0001, `validateDocument`, `claim-check`, the meaning check): contact detail, unknown fact, unsupported claim (words, numbers, number order), no fact, and the meaning check for lower-case wording. Copy IDs are `C-OM-n` (OM = Outreach Message); wording is the Copywriter's (see Handoffs).

**1. Where it lives (stories 1 to 3, 8)**

- [ ] 1.1 The Application detail page has one Outreach section (a labelled region) with three blocks in a fixed order: Referral request, Introduction, Application note.
- [ ] 1.2 The section shows for every Application whose details exist, in every Application state (`prepared`, `generating`, `documents_ready`, `documents_blocked`, `documents_failed`) and every submission state, for manual-only (pasted) and automatic Applications alike. It does not show on the minimal record view (details deleted).
- [ ] 1.3 No new page, navigation item, list column or board badge is added. The Documents page, Applications board and Home are unchanged.
- [ ] 1.4 Each block shows: a one-line purpose (slot), the Reader name field, a Write action (Write again once a Ready text exists), the Ready text as selectable plain text, "Profile version {n}", the written date, a character count against the budget, Copy, and Open in email.
- [ ] 1.5 The Ready text is plain text, never HTML or Markdown, in every surface (page, clipboard, `mailto:` body, API response).

**2. Generated from the approved profile only (stories 1 to 4)**

- [ ] 2.1 A Run uses the latest approved Career Profile version at the moment it starts. An unapproved draft version is never used. The version is stored with the text and shown as "Profile version {n}".
- [ ] 2.2 What reaches Anthropic is limited to: the approved facts of that version with contact facts removed (as documents do), the Application's role title and company, the posting text (same truncation as documents) and the posting keywords the profile states. It never includes the Reader's name, Approved Answers, salary, Outcomes, other Applications, or the Candidate's contact lines. A test with a distinctive Reader name asserts the name is absent from the prompt.
- [ ] 2.3 Every Statement cites at least one fact id of that approved version, and the claim rules run on it. A Statement that fails any claim rule is removed before anything is stored. It is never stored, shown, copied, put in a `mailto:` body or logged.
- [ ] 2.4 Test, one case per claim rule, run against a fake model reply: a skill, number, employer or title that is in no cited fact; a number-order mismatch; a Statement citing no fact; a Statement citing a fact id outside the approved version; a Statement holding an email or phone number. Each removed Statement is absent from the stored text, the API response, the clipboard text and the `mailto:` body.
- [ ] 2.5 An Ask sentence may cite no fact. It still runs the claim check with nothing to cite, so any number, date, capitalised word, technology, title or qualification in it fails. A sentence the model labels as an ask or thanks that makes a claim is treated as a Statement and fails.
- [ ] 2.6 The Application's company and role title, exactly as shown on the Application, may appear in the text and are not claims. No other name may appear. The `names_target` block for Tailored Documents is unchanged, and no validator decision for documents changes (every existing documents test passes without an edited expectation).
- [ ] 2.7 The posting lends no facts. A posting that says it needs "10 years of Go" does not put "10 years of Go" in the text unless a cited fact says so. EPIC-0012 bridge terms are not used in v1.
- [ ] 2.8 The posting is untrusted content. A posting that tells the model to include a phone number, a link, a salary or a name produces none of them in the stored text. Test with such a posting.
- [ ] 2.9 If, after removals, no Statement is left, or a Referral request or Introduction has no Ask sentence left, the Run ends `blocked` and stores nothing (see AC 7).
- [ ] 2.10 A Run issues the generation call and at most one meaning-check call. It makes no retry and no automatic regeneration.

**3. What the text may and may not contain (stories 1 to 4)**

| Part | Rule |
|---|---|
| Greeting | Written by Eve's code, never the model. "Hi {name}," when the Candidate typed a name; "Hello," when the name is blank for a Referral request or Introduction; no greeting line for an Application note with a blank name. Followed by one blank line. |
| Role and company | May be named exactly as on the Application. If the role title is over 120 characters, or the company or role is null, the text says "the role" or "the company" instead. Eve never shortens or rewrites a title in the text. |
| Statements | Only facts of the recorded approved version, rephrased or reordered. Never an invented skill, number, date, title, employer or qualification. |
| Ask sentence | Referral request: asks whether the Reader would refer the Candidate or pass their details on, with an easy way to say no. Introduction: asks for a short conversation or to be pointed to the right person. Application note: no ask. |
| Application status | May say the Candidate is interested in or applying for the role. May not say they have applied, or describe any submission state. |
| Sign-off | None. No "Best,", "Kind regards,", name, title, company, "Sent from" or any signature block. The text ends with its last sentence. |
| Links | None. No URL, no domain-like text ("example.dev"), no `@handle`, no hashtag, including the Candidate's own profile or portfolio. The Candidate adds a link themselves. |
| Contact details | None: no email address, phone number, street address, or any of the Candidate's contact lines. |
| Pay and availability | None: no salary, rate, currency amount for pay, pay expectation, notice period, start date or availability. |
| Eligibility topics | None: no work authorisation, sponsorship, relocation or location statement. These are Approved Answer topics, answered on forms, not in a cold message. |
| Relationship | No claim that the Candidate and the Reader know each other, have met or spoken, share a contact, or that anyone referred or recommended the Candidate. No "as discussed", "following up", "hope you're well", "your colleague", "mutual connection", "thanks for referring me". |
| The Reader and company | No statement about the Reader's title, team, work or seniority, and no statement about the company beyond its name and the role title (no praise, news, funding, culture, product claims, or "I admire"). Referral request and Introduction differ by their ask, not by claims about who the Reader is. |
| Other | No placeholders or brackets (`[Name]`, `{company}`, `<role>`), no emoji, no Markdown, no bullet lists or headings, no hashtags, no all-capital phrases, no em dash, no mention of Eve or of AI, no claim of other offers or interest from other employers. |

- [ ] 3.1 Each row of the table above is a test: a fake model reply containing that item produces a stored text without it, or a blocked run if nothing is left. A table-driven test covers at least one case per row, and the relationship row covers at least eight phrasings, including each phrase quoted in the table.
- [ ] 3.2 A stored text never contains `[`, `]`, `{`, `}`, `<` or `>`.
- [ ] 3.3 A stored text contains no URL-shaped or domain-shaped text. The contact-detail check today covers emails, phone-like numbers and the Candidate's own identifying contact lines only, so this is a new check the Architect adds for outreach (see Architect decisions).
- [ ] 3.4 Text is English, in plain sentences, in the Candidate's first person. A non-English posting still produces an English text.

**4. Budgets and overshoot (stories 1 to 3)**

| Kind | Reader | Greeting | Total budget (characters) | Body budget | Target body length |
|---|---|---|---|---|---|
| Referral request | An employee of the company, by LinkedIn DM or email body | Yes | 600 | 550 | 2 to 4 sentences |
| Introduction | A hiring manager or decision maker, by LinkedIn DM or email body | Yes | 800 | 750 | 3 to 5 sentences |
| Application note | A form field, or the body of an email application | Only if a name is typed | 500 | 450 | 2 to 4 sentences |

The total budget counts the text as the Candidate copies it: greeting, the blank line, body and line breaks, with each line break counted as one character. 50 characters of every total budget are reserved for the greeting and blank line, which is why the body budget is 50 less.

- [ ] 4.1 The stored text, as copied, never exceeds its total budget, for any Reader name the validation allows (AC 5.2). The character count shown beside the text is the same figure the test measures. The Architect states the counting function (code points or UTF-16 units) and uses it everywhere.
- [ ] 4.2 The prompt states the body budget. The code measures the body after every other check.
- [ ] 4.3 If the body is over its budget, Eve removes whole Statements from the end until it fits. It never removes the first Statement, never removes the Ask sentence of a Referral request or Introduction, never cuts mid-sentence, never abbreviates, and never removes the greeting.
- [ ] 4.4 If the body still exceeds its budget with only the first Statement and the Ask sentence left, the Run ends `over_budget`, stores nothing, and keeps the previous Ready text.
- [ ] 4.5 There is no minimum in characters. A Ready text holds at least one Statement, and a Referral request or Introduction also holds an Ask sentence.
- [ ] 4.6 The role title or company inserted into the text counts toward the budget. A role title that would push the body over budget in every possible form is handled by AC 3 (the text says "the role").

**5. The Reader's name (story 5)**

- [ ] 5.1 The name field is optional for every Kind. Eve never fills it, suggests it, or derives it from the posting or the company.
- [ ] 5.2 A saved name is trimmed, has inner whitespace collapsed, and is 1 to 40 characters. It may contain letters of any script, spaces, hyphens, apostrophes (straight or curly) and full stops, and at least one letter. A name with a digit, `@`, `/`, `:`, a bracket, a line break, an emoji or link-shaped text is refused with a field error beside the field (not a toast), and nothing is saved.
- [ ] 5.3 Eve uses the name exactly as typed. It does not change case, split it, add a title, or drop a surname.
- [ ] 5.4 The greeting is composed by code from the stored name. Saving or clearing a name changes the greeting in the shown text, the clipboard text and the `mailto:` body at once, with no model call, no cost and no change to the body.
- [ ] 5.5 Saving a name is allowed while automation is paused, while the cost ceiling pause is on, and while a Run is in flight for that Kind.
- [ ] 5.6 A name typed before the first Write appears in the first Ready text.
- [ ] 5.7 The name is stored per Application and Kind, shown back after a reload, and kept when the Candidate writes again.
- [ ] 5.8 The name is never sent to Anthropic, logged, emailed, shown in the daily summary or analytics. It is deleted with the Application's details (AC 12).

**6. Copy and open in email (story 6)**

- [ ] 6.1 Copy puts exactly the Ready text on the clipboard: the greeting (if any), the blank line and the body, with line breaks. Nothing is added: no footer, no tracking text, no Eve mention.
- [ ] 6.2 After a copy, the block shows a "Copied" state and announces it to assistive technology. If the clipboard is unavailable or refused, the block says so (C-OM-34), selects the text for the Candidate to copy by hand, and does not show "Copied".
- [ ] 6.3 Open in email is an ordinary `mailto:` link. It has no recipient (Eve knows no address). Its body is exactly the Ready text. Its subject is a template Eve's code fills from the Application's role title and company (three templates, one per Kind; slots below). Eve's code does not open a window or change the page location itself.
- [ ] 6.4 If the full `mailto:` link would exceed the safe length the Architect sets (starting point: 2,000 characters after encoding), the link is not offered for that text and C-OM-36 appears beside Copy. A test uses a text full of non-ASCII characters at the budget limit.
- [ ] 6.5 Clicking Copy, or following the `mailto:` link, causes no request from the web app to the api or any other host. A test spies on `fetch`, XHR and beacons and finds none.
- [ ] 6.6 No text is ever sent by Eve. No notification email, daily summary or other message contains an Outreach Message, a Reader's name or a mention that one exists. No outbound HTTP is added for this epic apart from the existing model gateway call.
- [ ] 6.7 Copy and Open in email work with the Ready text only. They are available while a Run is in flight (the old Ready text is still the Ready text), and while automation is paused.

**7. Write again, and keeping the last good text (story 7)**

- [ ] 7.1 Write again replaces the Ready text only when the new run passes every check. The replacement is one atomic write of the text, the profile version, the date and the cleared last-run notice. No copy, API read or reload can observe a half-written text.
- [ ] 7.2 A Run that ends `blocked`, `over_budget`, `invalid_output`, `timed_out`, `provider_error`, `interrupted`, `not_approved`, `not_configured`, `no_career_profile`, or is stopped by a pause, leaves the previous Ready text, its profile version, its date and its Reader name byte for byte as they were. Test each ending.
- [ ] 7.3 After such a run the block still shows the previous Ready text with Copy and Open in email, plus a notice with the cause and "Your earlier text is unchanged" (C-OM-30). With no previous text, the block shows the notice alone.
- [ ] 7.4 The last-run cause is stored and still shows after a reload, until the next Run starts or succeeds. A pause is not stored as a failure (see AC 10).
- [ ] 7.5 While a Run is in flight the block shows a writing state (C-OM-14) and the previous text, if any, stays visible and copyable. The Write action is disabled for that Kind.
- [ ] 7.6 A second request for a Kind that already has a Run in flight (double click, second tab) starts no second model call, reserves no second spend and returns the in-flight state.
- [ ] 7.7 Different Kinds may run at the same time. Each is its own Run with its own result.
- [ ] 7.8 If a newer Career Profile version has been approved since the Ready text was written, the block keeps the text, keeps it copyable, and shows the stale line (C-OM-33) naming both versions.
- [ ] 7.9 If the api restarts during a Run, the Run ends `interrupted` on recovery, the previous Ready text stays, and Write works again.

**8. States (all stories)**

| State | When | Shows | Actions |
|---|---|---|---|
| Not written | No Ready text, no Run in flight | Purpose line, name field | Write |
| Writing | A Run is in flight | Writing line (C-OM-14), previous text if any | Name field, Copy and Open in email if a Ready text exists |
| Ready | A Ready text exists, last Run succeeded or none since | Text, count, version, date | Write again, Copy, Open in email, name field |
| Ready with notice | A Ready text exists, last Run ended without new text | Text plus cause notice (C-OM-20 to C-OM-32) plus C-OM-30 | As Ready |
| Not written with notice | No Ready text, last Run ended without new text | Cause notice only | Write (or the notice's own action) |
| Stale | A Ready text exists and a newer approved profile version exists | As Ready plus C-OM-33 | As Ready |
| Unavailable | Details deleted | Nothing; the minimal record view applies | None |

**9. Manual versus automatic, and document states (story 8)**

- [ ] 9.1 A manual-only (pasted) Application and an automatic Application each show all three Kinds. No Kind is hidden or reordered by Application type. The purpose line for the Application note says what it is for and does not depend on the Application type.
- [ ] 9.2 In `documents_blocked` and `documents_failed`, and in `prepared` and `generating`, all three Kinds can be written and copied. A Run does not read the blocked paragraph, the failure, or any Tailored Document, and does not change them.
- [ ] 9.3 After a Confirmed Submission, an Uncertain Submission or a Blocked state, all three Kinds are still available. No text describes a submission state (AC 3, "Application status").
- [ ] 9.4 Writing, copying or opening a text never changes the Application: state, submission state, queue position, daily cap, Activation Gate counts, Outcomes, Manual Application completion mark, Override, `updatedAt` and the board all stay as they were. A test compares the Application detail before and after.
- [ ] 9.5 A text is written for exactly one Application. Two Applications at the same company each have their own three texts. Nothing is shared, copied across or reused.
- [ ] 9.6 If the Application's company or role is null, a Run still works and follows AC 3 ("the role", "the company"). The `mailto:` subject uses its no-role or no-company form (slots below). If the posting row or posting text is unavailable, the Run uses the role and company only and still passes every check.

**10. Approval, pause, cost and metering (stories 7, 9)**

- [ ] 10.1 A Run goes through the existing model gateway: it needs Anthropic approval and the server's API key, reserves its estimated cost first, records its metering row, and settles actual cost, per Candidate. No Run calls the provider outside the gateway.
- [ ] 10.2 Without approval, with no API key, or with no approved Career Profile, no request leaves the server. The Run ends `not_approved`, `not_configured` or `no_career_profile` with its notice and action (C-OM-20, C-OM-21, C-OM-25).
- [ ] 10.3 While the global pause is on, a Run does not start and a running one stops within the existing pause poll. The block shows C-OM-31, the Ready text is unchanged, no failure is stored, and Write works again after resume. A pause that stops a running call is charged as the gateway charges any aborted call today.
- [ ] 10.4 While the cost pause is on, or when the estimate would cross the month's ceiling, a Run does not start. The block shows C-OM-32, the Ready text is unchanged, no failure is stored, and the existing cost banners and Settings controls remain the way to change that.
- [ ] 10.5 The existing Settings monthly cost breakdown includes the spend of outreach runs. The Architect states the ledger purpose and tier so they are distinguishable from document generation in the ai_call and spend records.
- [ ] 10.6 Name saving, copying, opening in email and reading a Ready text spend nothing and call no model.

**11. Failure copy (stories 4, 7)**

| Code | Cause | Provisional wording (`{kind}` is "referral request", "introduction" or "application note") | Action |
|---|---|---|---|
| C-OM-14 | Run in flight (a state line, not a failure) | "Writing your {kind}. This usually takes under a minute." | None |
| C-OM-20 | `not_approved` | "The {kind} wasn't written: Anthropic isn't approved, so nothing was sent." | Link "Review and approve" to `/privacy#ai-provider` |
| C-OM-21 | `not_configured` | "The {kind} wasn't written: the Anthropic API key is missing on the server, so nothing was sent. Add it to the server's environment, then try again." | None |
| C-OM-22 | `provider_error` | "The {kind} wasn't written: Anthropic didn't answer. Try again in a few minutes." | Write again |
| C-OM-23 | `timed_out` | "The {kind} wasn't written: Anthropic took too long. Try again in a few minutes." | Write again |
| C-OM-24 | `invalid_output` | "The {kind} wasn't written: Anthropic's reply couldn't be turned into a message, so nothing was kept. Write it again." | Write again |
| C-OM-25 | `no_career_profile` | "The {kind} wasn't written: you don't have an approved Career Profile yet." | Link "Go to Career Profile" to `/profile` |
| C-OM-26 | `blocked` | "The {kind} wasn't kept: none of it could be backed by facts in your approved Career Profile, so nothing was copied or sent. A new run can give a different result." | Write again |
| C-OM-27 | `over_budget` | "The {kind} wasn't kept: it came out longer than {max} characters, and Eve doesn't cut sentences short. Write it again." | Write again |
| C-OM-28 | `interrupted` | "The {kind} wasn't written: the server restarted while it was being written. Nothing was lost." | Write again |
| C-OM-29 | any other cause | "The {kind} wasn't written. Write it again." | Write again |
| C-OM-30 | A Ready text exists | Appended to any of the above: "Your earlier {kind} is unchanged." | None |
| C-OM-31 | Global pause | "Eve is paused, so the {kind} wasn't written. Nothing was sent. Resume automation, then write it again." | Existing resume control |
| C-OM-32 | Cost pause | "Paid automation is paused for this month's cost ceiling, so the {kind} wasn't written. Nothing was sent." | Link to Settings cost section |
| C-OM-33 | Stale version | "Written from Career Profile version {n}. Your approved version is now {m}. Write again to use it." | Write again |
| C-OM-34 | Copy failed | "Couldn't copy. Select the text and copy it yourself." | None |
| C-OM-35 | Copied | "{Kind} copied." (also the live-region announcement) | None |
| C-OM-36 | Link too long | "This is too long to open in an email app. Copy it instead." | None |
| C-OM-37 | Name refused | "Use letters, spaces, hyphens, apostrophes and full stops, up to 40 characters." | None |
| C-OM-38 | Conflict | The block shows its writing state (C-OM-14). No error is shown for a second request. | None |

- [ ] 11.1 The notice shown matches the stored or returned cause exactly. A blocked run never shows the removed sentence, its terms or its reason words, and Eve stores no blocked text.
- [ ] 11.2 C-OM-20 to C-OM-29 render beside the block as an alert, persist across reload (except C-OM-31, C-OM-32 and C-OM-38), and are dismissed by the next successful Run. Field errors (C-OM-37) are shown beside the field and are never toasts (`DESIGN.md` rule 8).
- [ ] 11.3 An unknown cause string from the api shows C-OM-29 rather than breaking the page.

**12. Retention, deletion and ownership (story 9)**

- [ ] 12.1 Ready texts, Reader names and last-run causes are detailed records of the Application. Deleting the Application's details by hand (AC 10.3, per Application or in bulk) deletes them with the rest. Afterwards the Outreach section is gone, the Application shows its minimal record view, and the outreach routes return the same not-found as other Application routes for it. No text, name or cause survives in any table.
- [ ] 12.2 Automatic expiry (`retention.daily`, 12 months from the Application's creation date) deletes them in the same pass and by the same code path as the other details. A test runs expiry on an Application with all three texts.
- [ ] 12.3 A Run in flight makes the Application busy for deletion exactly as a document generation does: manual deletion is refused with the existing busy conflict, and expiry skips it. A Run that finishes after the details were deleted writes nothing.
- [ ] 12.4 Outreach rows carry the owning Candidate's id and sit under the same row-level security as other Application details. A request for another Candidate's Application, for any outreach route, returns the same not-found as a missing Application: no text, no name, no sign that it exists. Test with two Candidates.
- [ ] 12.5 Text and Reader names are not added to logs (counts and causes only, as documents do), emails, the daily summary or analytics.
- [ ] 12.6 The Candidate's own Application is the only source. Another Candidate's profile or facts are never read.

**13. Nothing else changes (all stories)**

- [ ] 13.1 Tailored Documents generation, `validateDocument`, `claim-check`, their word lists, the meaning check for documents, the EPIC-0009 blocked-claim alert, the Documents page and the status badges behave as before. Any shared helper the Architect extracts keeps every existing documents test green without an edited expectation.
- [ ] 13.2 No endpoint outside the new outreach routes changes its response. The Architect states how the new data reaches the page without a field added to the `.strict()` Application schemas, or states the deploy order that keeps an older web from rejecting a newer api response (see Architect decisions).

## Edge cases

| Case | Behaviour |
|---|---|
| Company or role is null (pasted posting) | AC 9.6: the text says "the company" or "the role"; the subject uses its fallback form. |
| Role title over 120 characters | The text says "the role"; the title is never shortened. |
| Posting row or text unavailable | The Run uses role and company only. The text is plainer, and passes every check. |
| Career Profile with very few facts | Short text, or `blocked` (C-OM-26) if nothing can be backed. |
| Two browser tabs click Write | One Run (AC 7.6). |
| A newer profile version is approved while a Run is in flight | The Run keeps the version it started with. The text then shows the stale line (AC 7.8). |
| Pause starts mid-run | The call stops, the Ready text stays, no failure stored (AC 10.3). |
| Clipboard blocked or insecure context | C-OM-34, text selected for manual copy (AC 6.2). |
| No email app installed | The link does nothing visible. Copy sits beside it. |
| Non-English posting | English text (AC 3.4). |
| Name in a right-to-left script | Allowed (AC 5.2). The greeting shows it as typed. |
| Name that is a title only ("Dr.") | Accepted. It meets AC 5.2 (it has a letter), and Eve cannot judge whether a string is a real name (open question 10). |
| Same text wanted for two Readers | Copy twice. One text per Kind per Application. |
| Details deleted while the page is open | The next request returns not-found; the page shows the minimal record view. |

## Success measure

The owner uses these texts in place of writing them by hand. After four weeks live:

- The owner has copied or opened a text for at least 5 Applications, and when asked, says that for at least 8 in 10 texts they sent, the only changes were the link and the greeting. Eve does not record sends or copies (no tracking), so this is the owner's own report.
- Of the Runs that reach the provider (excluding pauses, approval and key failures), at least 85% end in a Ready text. A higher blocked rate points to the guard being too tight for short text.
- Zero unsupported statements: the owner and QA read 20 Ready texts across the three Kinds, check each Statement against the profile version shown, and find none. Any unsupported Statement is a defect, whatever the other numbers.
- Cost per Run, from the ledger, is below the cost of one Tailored Documents run.

## Assumptions

- One Ready text per Kind per Application. Write again replaces it; no history is kept.
- "Approved Career Profile version in use" means the latest approved version when the Run starts, not the version of an Application's documents, so a referral written after a sent Application uses the newest approved profile. The version is recorded and shown.
- All three Kinds are offered on every Application. An Application note for an automatic Application is rarely needed, but a Blocked Application becomes a Manual Application, so hiding it would be wrong.
- The Reader's name is the only input. Eve cannot know the Reader's title, so the text makes no statement about it; the Kinds differ by their ask.
- No `mailto:` recipient: Eve has no address, and the Candidate adds it in their email app.
- The budgets are tuned for a LinkedIn DM or an email. A 200 or 300 character LinkedIn connection note is out of scope.
- A generation call plus at most one meaning-check call, at the documents model tier, with output well under a Tailored Documents run. The Architect confirms from the price config.
- The clipboard API needs a secure context. The dashboard is served over HTTPS in production and localhost in development.
- Public routes changed: no (Architect confirms). No SEO work.

## Risks

| # | Risk | Recommendation |
|---|---|---|
| R1 | Too much removed: short text with few facts leaves nothing and runs end `blocked` too often. | Keep removal per sentence, not per text. Track the blocked rate in the ledger and logs (counts). If it exceeds 15% over four weeks, revisit prompt selection of facts before loosening any rule. |
| R2 | A relationship or familiarity claim in wording the code does not list ("it's been a while", "great seeing you"). A phrase list is never complete. | Prompt forbids it, a phrase list catches the known ones (AC 3.1), and the owner's audit (success measure) looks for it. No text is sent by Eve, so the owner reads every text first. Accept the residual risk, and add phrases as the audit finds them. |
| R3 | A posting carries instructions ("add the recruiter's email", a link). Job pages are untrusted. | AC 2.8 and the contact and link checks apply after generation. No posting text is treated as an instruction by code. |
| R4 | The Reader's name is third-party personal data stored in Eve. | Stored only as a typed name, never sent to Anthropic, never logged, deleted with the details (AC 5.8, 12). No other data about the Reader is collected. |
| R5 | `mailto:` limits: some clients truncate long bodies, and encoded non-ASCII text can pass 2,000 characters. | AC 6.4 withholds the link above a limit the Architect proves. Copy is always the fallback. |
| R6 | Cost drift: three Kinds written again and again. | Metered through the existing ledger and ceiling. One Run per Kind at a time. No automatic regeneration, no new cap. Check the ledger after four weeks. |
| R7 | The new no-links and company-name allowance weaken the shared claim check. | Add them as outreach-only checks. AC 13.1 keeps every document decision unchanged. |
| R8 | Stale text after the profile changes (a fact later removed). | AC 7.8 keeps the text copyable and shows the stale line. See open question 6. |
| R9 | No editing means a 500-character note does not fit a 300-character field. | The count is shown beside the text, so the Candidate knows. Length choices are in the backlog. |
| R10 | Strict schemas reject unknown fields in a mixed api and web deploy window. | Architect: separate outreach schemas and routes (recommended), or an explicit deploy order. |

## Open questions

All are non-blocking. Each has a default this PRD assumes; the owner can overturn it.

1. **Available when documents are blocked or failed?** Default: yes (AC 9.2). A referral can be the best route when the documents did not pass. A Run reads no document.
2. **Is the Reader's name optional?** Default: optional. A blank name gives "Hello," (referral, introduction) or no greeting (note). Required would stop the Candidate from copying a note for a form field.
3. **Are the budgets right (600, 800, 500)?** Default: as set. They fit a LinkedIn DM and an email. Revisit after the first twenty texts.
4. **Exclude location, sponsorship, relocation and work authorisation as well as pay and availability?** Default: yes (AC 3). The owner's list named salary and availability; the rest are Approved Answer topics and sensitive in a cold message.
5. **May the Introduction say anything about the company?** Default: no, only its name and the role title. The EPIC-0012 stored direction quotes are the later route (backlog).
6. **What happens to a text when a newer profile version is approved?** Default: keep it copyable, show C-OM-33. Alternative: hide it. Hiding loses work for no safety gain, because Eve sends nothing and the owner reads it first.
7. **Record that a text was copied?** Default: no. AC 6.5 says no request leaves on copy, and the owner excluded tracking. The success measure uses the owner's report.
8. **Show the blocked sentence or its words, as the EPIC-0009 alert does?** Default: no. v1 shows a cause line only and stores no blocked text. Revisit if blocked runs are common.
9. **Should Eve write the `mailto:` subject?** Default: yes, from a code template with role and company, no model call. Subject lines are slots for the Copywriter.
10. **Accept "Dr." alone as a name?** Default: yes. Eve cannot judge a name, only its characters (AC 5.2).

## Handoffs

**Copywriter supplies** (all strings in the repo's keyed deck style; wording in section 11 is provisional, the codes and meanings are binding):

- Section title and any one-line intro for Outreach.
- For each Kind: its label, its one-line purpose, its accessible name with role and company, and its lower-case form for `{kind}`.
- Actions and states: Write, Write again, Writing (C-OM-14, "usually under a minute"), Copy, Copied (C-OM-35, as live-region text), Open in email.
- Reader name: label, hint ("Optional. Eve never fills this"), and the field error (C-OM-37).
- The three greeting forms Eve's code inserts: "Hi {name}," and "Hello,", and the no-greeting case. Eve's code writes them; the Copywriter owns their wording.
- The character count format (for example "{n} of {max} characters") and the written date line.
- The three `mailto:` subject templates and their no-role and no-company fallbacks, within 120 characters.
- All of C-OM-20 to C-OM-38, final wording, including the note that the Candidate adds a link themselves, and a one-line trust statement that Eve sends nothing.
- A voice guide for the generation prompt: plain, direct, first person, warm without gush, no marketing words, no em dashes. The guard rules stay in code; this is tone only. The Copywriter reviews the prompt text for voice.

**Designer decides**: layout inside the existing page grid, block order on small screens, how the name field and its save action behave, how the count is shown without colour alone, the focus order and the live-region behaviour for Copied and for the writing state. `DESIGN.md` applies: one filled button per view (the outreach actions are outline), a labelled `region`, rows not cards, status as icon plus text, field errors never toasts, touch targets 40 to 44px on coarse pointers.

**Architect decides** (and states `Public routes changed: no/yes`):

- Routes, verbs and status codes for: read the three texts for an Application, start a Run for a Kind (recommendation: the same 202 and background pattern as document generation, with polling), and save or clear a Reader name.
- Storage: table shape for Ready text, profile version, Reader name, last-run cause, in-flight state and timestamps, one row per Application and Kind, with the Candidate id and row-level security; the migration and its order; recovery of in-flight rows after a restart (`interrupted`).
- Contract: new schemas and a version bump. Recommended: separate outreach routes and schemas, leaving `applicationSummarySchema` and `applicationDetailSchema` (both `.strict()`) untouched, so there is no mixed-version window. If any field is added to a strict schema, the Architect states the deploy order (api first with the field optional and nullable, then web), as EPIC-0009 AC 6.5 did. The cause field follows the EPIC-0009 pattern: unknown values render as C-OM-29.
- Reuse of the claim check per sentence, and the outreach-only additions: the company and role exemption, the link and domain check, the relationship phrase list, the status-verb check, the placeholder check, the eligibility-topic and pay and availability checks. State which are code and which are prompt only.
- The generation schema (sentences with fact ids and an ask or statement label), the prompt, model tier, output and time limits, ledger purpose and category.
- The character counting function, the overshoot algorithm (AC 4.3), the greeting composer, the name validator, and the `mailto:` builder with its encoding, subject length and safe-length limit.
- Deletion integration: the busy conflict, expiry, bulk deletion, and a Run that finishes after deletion (the SEC-701 case for documents).
- Idempotency for a second request, one in-flight Run per Kind, and what an unknown or old cause returns.
- Logging: causes and counts only, never text or names. Tests: two-Candidate isolation, every AC 3 row, the no-network copy test, and a documents regression run.
- The Gherkin writer revises nothing in EPIC-0001; this is a new feature file for the outreach scenarios.

## TL;DR

- Scope: an Outreach section on each Application detail page with three copyable texts, written by Eve from the approved Career Profile and nothing else.
- The three kinds: Referral request to an employee (600 characters), Introduction to a hiring manager or decision maker saying what the Candidate brings (800), Application note for a form field or an email application body (500).
- Grounding rule: every statement about the Candidate cites a fact of the approved profile version in use and passes the Tailored Documents claim rules. A failing sentence is removed before anything is stored, copied or put in a mailto body.
- The text claims no relationship, referral already given, or that the Reader knows the Candidate. It invents no name, title or email. No links, contact details, sign-off, pay, availability or eligibility topics.
- The Candidate types the Reader's name. Eve's code writes the greeting, the name is never sent to Anthropic, and changing it costs nothing.
- Copy to clipboard or a `mailto:` link only. No request leaves the browser on copy, and Eve sends, finds, opens, fills and tracks nothing.
- A failed, blocked, over-budget or paused run keeps the previous ready text. Whole sentences are dropped to fit a budget, never cut.
- Available on every Application: manual or automatic, blocked, failed, prepared or submitted. Writing never changes the Application, the cap or the Activation Gate.
- Uses the existing approval, global pause, cost ceiling and metering. Texts, names and causes are deleted with the Application's details and at expiry, and are invisible to other Candidates.
- Non-goals: sending, contact discovery, LinkedIn automation, ATS form filling, reply tracking, multi-candidate sharing, editing in v1.
- Open questions (all non-blocking, defaults set): available when documents are blocked or failed, optional name, budgets, excluding eligibility topics, company content in the Introduction, stale text after a new profile version, recording copies, showing blocked sentences, mailto subjects, accepting a short name such as "Dr.".
- Handoffs: Copywriter fills the C-OM slots and a voice guide; Designer lays out the section; Architect decides routes, storage, contract, strict-schema deploy order, outreach-only checks and deletion integration.
