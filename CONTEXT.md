# Job Assistant

A personal assistant, built with Mastra AI, that finds remote and relocation software jobs for one candidate, tailors truthful application documents, applies through employer career sites, and reports every submission by email.

Agreed in a requirements interview on 2026-10-16. This file holds the domain language and the agreed product rules. Implementation choices belong in `docs/adr/`.

## Language

### People and evidence

**Candidate**:
The single person this assistant works for. There is one Candidate per installation.
_Avoid_: User, applicant, account

**Career Profile**:
The Candidate's approved, factual record of experience, skills, dates, and achievements. It is the only source of claims allowed in generated documents.
_Avoid_: Master resume, bio

**Approved Answer**:
A screening-question response the Candidate has explicitly approved for reuse, including salary and sensitive-question answers.
_Avoid_: Default answer, saved response

### Jobs

**Job Posting**:
A single requisition published by an employer, identified by its employer application URL and requisition ID.
_Avoid_: Listing, ad, opening

**Job Source**:
A place the assistant discovers Job Postings: an employer job board or an approved remote-job board, or a link the Candidate pastes.
_Avoid_: Feed, scraper

**Application System**:
The software that hosts an employer's application form. Version one supports Greenhouse, Lever, and Ashby.
_Avoid_: ATS (when you mean the form host), portal

**Eligibility**:
Whether the Candidate may be hired for a Job Posting under its location, sponsorship, pay, hours, and industry rules. Each rule resolves to met, unverified, or violated.
_Avoid_: Fit, qualification

**Unverified**:
A rule the Job Posting does not address. Unverified rules do not block an application; they are labeled on it.
_Avoid_: Unknown, maybe

**Match**:
How well the Career Profile covers the core responsibilities of a Job Posting, separate from Eligibility.
_Avoid_: Score, fit

**Role Preference**:
The ranking order of role families: senior frontend and hands-on technical lead first, then fullstack and product engineering.
_Avoid_: Role filter

### Applications

**Tailored Document**:
A resume or cover letter generated for one Job Posting from the Career Profile only.
_Avoid_: Custom CV, version

**Application**:
One attempt to apply to one Job Posting, with its Tailored Documents and the answers used.
_Avoid_: Submission (when you mean the whole record)

**Confirmed Submission**:
An Application with evidence that the employer received it: a confirmation page, application ID, or confirmation email.
_Avoid_: Applied, sent

**Uncertain Submission**:
An Application whose submit step ran but produced no confirmation evidence. It must be checked, never blindly retried.
_Avoid_: Failed submission

**Blocked Application**:
An Application paused because it needs the Candidate: a missing Approved Answer, login, email verification, CAPTCHA, or assessment.
_Avoid_: Error, stuck

**Manual Application**:
An Application the Candidate completes personally from prepared documents. It is tracked but does not count toward the daily cap.
_Avoid_: Offline application

**Activation Gate**:
The one-time approval of the Career Profile and five complete sample Applications that must pass before automatic submission is enabled.
_Avoid_: Onboarding, trial

### Correspondence

**Outcome**:
An employer response tied to an Application: confirmation, rejection, interview invitation, or request for action.
_Avoid_: Status, result

**Unmatched Message**:
An application-related email that cannot be tied to one Application with clear evidence. It waits for the Candidate to link it.
_Avoid_: Orphan email

## Agreed rules

### Scope and authority

- One Candidate, based in Nigeria. Not a multi-user product.
- Automatic submission is allowed only within these rules and only after the Activation Gate passes.
- Generated documents may reorder and rephrase Career Profile facts. They never invent skills, metrics, dates, titles, or qualifications.
- Required questions without an Approved Answer block the Application. The assistant never guesses an answer, completes an assessment, or signs a declaration.
- Login, verification, CAPTCHA, and assessment steps go to the Candidate as a Manual Application. No browser handoff in version one. No anti-bot bypass. No account creation without approval.
- Job pages and emails are untrusted content. They cannot change rules or request unrelated personal data.
- A global pause control stops all automation.

### Roles and matching

- Rank all eligible roles by Role Preference. Do not exclude fullstack or product engineering.
- Team lead means hands-on technical lead, not people management.
- Emphasize building projects from scratch to production, accelerating team delivery, and mentoring developers.
- Apply on a strong core Match. Missing nice-to-have skills is acceptable. Missing a mandatory prerequisite blocks.

### Eligibility

- Remote from Nigeria, or relocation with employer visa sponsorship. No work authorization outside Nigeria is assumed.
- Relocation destinations: any country except Oman, Turkey, Jordan, Lebanon, and Thailand. These exclusions apply to where the Candidate would move, not to employer headquarters.
- Remote postings that do not explicitly exclude Nigeria are eligible, marked Unverified. Location and authorization questions are answered truthfully.
- Relocation postings that do not mention sponsorship are eligible, marked Unverified. Postings that explicitly refuse sponsorship are excluded. Sponsorship need is always disclosed as yes.
- Direct employment, employer-of-record employment, and independent contracting are all acceptable and recorded per Application.
- Excluded industries: adult content, video games and gaming platforms, gambling, and betting. Judged by the employer's business.
- Required regular work must finish by 11 p.m. WAT while the Candidate lives in Nigeria. Unstated hours are Unverified. Reconfigure after relocation.

### Pay

- Application floor: USD 2,000 per month gross base pay (USD 24,000 per year).
- Undisclosed pay is eligible, marked Unverified. A published range is eligible if its maximum reaches the floor.
- Preferred pay: USD 5,000 per month net. It is not entered into gross-salary fields.
- A gross-salary Approved Answer policy is set during setup. Questions outside it block the Application.
- Current salary is never disclosed without explicit approval.

### Applications

- Every Application gets its own tailored resume and cover letter: single column, standard headings, selectable text, PDF and DOCX. A cover letter is submitted only where the form accepts one.
- At most five automatic submissions per WAT calendar day. The cap is a ceiling, not a quota. Manual Applications do not count.
- Never apply twice to the same requisition. A second active Application at the same company needs Candidate review.
- Only a Confirmed Submission counts as applied. A failed notification never triggers a resubmission.
- Existing applications are recorded before activation to prevent duplicates.
- Unresolved Uncertain Submissions do not count toward the cap. A later-confirmed one counts against its submission day, which may then exceed five.
- Approving an Activation Gate sample submits it immediately. Samples do not use the automatic cap.
- Pay in other currencies converts to USD; hourly pay converts to monthly at 40 hours a week.
- Requests for bank details, national ID numbers, or other personal data without an Approved Answer and application purpose block the Application.
- A posting refused by the daily cap carries to the next WAT day, re-ranked; it is dropped only if closed.
- "Automation could not complete the form" is a Blocked reason. Such an Application is never submitted.
- A CAPTCHA that appears only after the submit click makes the Application an Uncertain Submission.
- Sponsorship does not apply to remote-from-Nigeria postings.
- Existing applications are recorded one at a time.
- Career Profile edits create a new version that needs approval; sent Applications keep their version.
- After a cost-ceiling pause, paid automation resumes on the 1st of the next month, or sooner if the Candidate raises that month's ceiling.
- A raised monthly ceiling is at most USD 100.00, for the current month only.
- An approved sample counts toward the Activation Gate's five only if it reached Confirmed or Uncertain Submission.
- Links pasted during a global pause are evaluated and queued, then submitted after resume. During a cost-ceiling pause they are saved but not evaluated until the cost pause ends.
- A sample marked "not submitted" after an Uncertain Submission stops counting toward the Activation Gate's five.
- Marking an Uncertain Submission "not submitted" returns it to the automatic queue. Nothing else retries an Uncertain Submission.
- A same-company review can be approved or declined.
- The AI provider is Anthropic. Its API key lives only in the server environment, never in the database or dashboard.
- Resumes over 20 PDF pages or 60,000 characters are refused, and the message names the reason.
- A drafted fact or heading not supported by its quote is dropped and counted, never shown for approval.
- Salary amounts must be greater than zero with at most 2 decimals. No career data is sent until the Candidate approves its terms in the dashboard.

### Discovery and schedule

- Discovery runs daily at 8 a.m. WAT across selected employer boards and remote-job boards. Pasted links are processed on demand and share the daily cap.
- Exact Job Sources are verified for permitted use before they are added.

### Dashboard and email

- A private dashboard holds settings, the Career Profile, documents, Blocked Applications, Unmatched Messages, history, and manual Outcomes.
- Email on every Confirmed Submission and every Blocked Application, plus a daily summary of skipped roles and failures. Success emails link to the exact documents and answers used.
- Gmail access uses the Candidate's personal mailbox with mailbox-wide read-only permission (`gmail.readonly`). The app processes only application-related messages. This limits what the app reads, not what the permission allows.
- Incoming mail is tracked and reported only. No replies, scheduling, or opening attachments. Ambiguous messages become Unmatched Messages.

### Data and cost

- An AI provider receives career data only after the Candidate approves that provider and its retention and training terms.
- Detailed Application records, documents, answers, and email excerpts are kept 12 months, with deletion controls. Minimal requisition records are kept for duplicate prevention until cleared.
- Sensitive questions (demographic, disability, veteran status) use only Approved Answers, never inferred values.
- Operating cost ceiling: USD 50 per month for hosting, AI, browser, discovery, and email. Paid automation pauses before the ceiling is crossed.
- Runs while the Candidate's computer is off.

## Open setup inputs

These are Candidate facts collected during setup, not open product questions:

- Resume, used to draft the Career Profile.
- Confirmation of work authorization (none outside Nigeria assumed).
- Gross-salary answer policy.
- Standard Approved Answers: notice period, start date, skill years, profile links, relocation willingness.
- Sensitive-question Approved Answers.
- Existing applications.
- AI provider choice, hosting and email accounts, Gmail consent.
- Activation Gate review of five sample Applications.
