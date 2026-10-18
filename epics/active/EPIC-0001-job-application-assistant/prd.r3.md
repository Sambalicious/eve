### Problem statement

The Candidate is a senior frontend engineer and hands-on technical lead in Nigeria looking for remote work, or relocation with employer visa sponsorship. Finding postings that will actually hire from Nigeria, tailoring a resume and cover letter for each one, and filling the same Greenhouse, Lever, and Ashby forms again and again takes hours a week. Most of that time goes to roles that turn out to exclude Nigeria, refuse sponsorship, pay below USD 2,000 a month gross, or need work past 11 p.m. WAT. The Candidate wants a personal assistant that runs while their computer is off. It should find eligible postings every morning, write truthful Tailored Documents from the Career Profile only, submit up to five Applications a day through employer career sites, and email a record of every submission. It must stop and ask whenever an answer, login, or judgment call belongs to the Candidate. The requirements were agreed on 2026-10-16 and the stack is decided (ADR 0001), so the remaining work is to define a v1 that is safe to switch on.

### Goals

- After the Activation Gate passes, the assistant submits only to postings whose Eligibility has no violated rule. It never exceeds five automatic submissions per WAT calendar day and never applies twice to the same requisition.
- Every Tailored Document traces each claim to a Career Profile fact. Generated documents contain zero invented skills, metrics, dates, titles, or qualifications.
- The Candidate learns about every Confirmed Submission and every Blocked Application by email. Each success email links to the exact documents and answers used.
- Employer replies in Gmail are tied to the right Application as Outcomes. Anything ambiguous lands in Unmatched Messages instead of being guessed.
- Total operating cost stays at or under USD 50 per month, and paid automation pauses before that ceiling is crossed.

### Non-goals

- Replying to, drafting replies to, or scheduling from employer email. Incoming mail is tracked and reported only, and attachments are never opened.
- Completing logins, email verification, CAPTCHAs, or assessments, by browser handoff or any other means. These become Manual Applications. There is no anti-bot bypass, and no account is created without Candidate approval.
- Multiple Candidates, shared accounts, or team features.
- Application Systems other than Greenhouse, Lever, and Ashby, and LinkedIn as a Job Source or application channel.

### Future backlog

**Browser handoff for blocked steps**
- What it is: a live browser session the Candidate can take over to finish a login, verification, or CAPTCHA step, then hand back so the assistant can submit.
- Why it was deferred: it needs a remote browser streaming setup, adds hosting cost, and raises the risk of tripping anti-bot systems.
- Why it's worth picking up: many good postings sit behind logins. Today each one becomes a fully manual application.
- Rough prerequisite: stable v1 submission on the three supported Application Systems, and measured hosting headroom under the USD 50 ceiling.

**Inbox reply drafting**
- What it is: draft replies to Outcomes such as interview invitations and requests for action, for the Candidate to edit and send.
- Why it was deferred: v1 is read-only on Gmail by agreement, and sending needs a broader permission and new safety rules.
- Why it's worth picking up: fast replies to interview invitations matter more than any single extra Application.
- Rough prerequisite: reliable Outcome matching from v1 and a decision on Gmail send permission.

**More Application Systems**
- What it is: support for form hosts beyond Greenhouse, Lever, and Ashby, such as Workday or SmartRecruiters.
- Why it was deferred: each host has its own form structure, login rules, and failure modes. Three is enough to prove the loop.
- Why it's worth picking up: postings on unsupported hosts are currently skipped or handled manually.
- Rough prerequisite: v1 data on how many skipped postings each unsupported host accounts for.

**LinkedIn as a Job Source**
- What it is: discover postings on LinkedIn and resolve them to the employer's own application URL.
- Why it was deferred: LinkedIn's terms restrict automated access, and every Job Source must be verified for permitted use first.
- Why it's worth picking up: many relocation and remote postings appear there first.
- Rough prerequisite: a permitted access method confirmed under LinkedIn's terms.

**Post-relocation profile**
- What it is: a guided reconfiguration after the Candidate moves, covering the new time zone, new work authorization, and updated Eligibility rules.
- Why it was deferred: v1 only needs to serve a Candidate living in Nigeria.
- Why it's worth picking up: the hours rule, sponsorship disclosure, and location answers all change after a move. Editing them by hand is error-prone.
- Rough prerequisite: settings already model time zone and work authorization as editable values, not constants.

**Match tuning from Outcomes**
- What it is: use rejection and interview Outcomes to suggest changes to Role Preference ranking and Match judgment.
- Why it was deferred: it needs months of Outcome data first.
- Why it's worth picking up: the five daily slots should go to postings most likely to produce interviews.
- Rough prerequisite: at least a few months of Outcomes tied to Applications.

### Target users

One Candidate per installation. The Candidate lives in Nigeria and works as a senior frontend engineer and hands-on technical lead. They have also done fullstack and product engineering, built projects from scratch to production, sped up team delivery, and mentored developers. They hold no work authorization outside Nigeria. They want remote roles open to Nigeria, or relocation roles with visa sponsorship to any country except Oman, Turkey, Jordan, Lebanon, and Thailand. They are technical enough to run setup and review a dashboard. They want automation for the repetitive part of job hunting, with hard limits on what it may claim or answer for them.

### User stories

1. As the Candidate, I want to set up my Career Profile, Approved Answers, salary policy, existing applications, and approved AI provider, so that the assistant only works from facts and answers I have approved.
2. As the Candidate, I want to review five complete sample Applications before automatic submission turns on, so that I can check document quality and answers before anything is sent in my name.
3. As the Candidate, I want the assistant to discover Job Postings every morning from verified Job Sources and from links I paste, so that I see new roles without searching.
4. As the Candidate, I want each Job Posting checked for Eligibility and Match and ranked by Role Preference, so that my daily slots go to roles I can actually be hired for and want most.
5. As the Candidate, I want a truthful tailored resume and cover letter for each Application, so that each submission fits the role without misrepresenting me.
6. As the Candidate, I want the assistant to submit eligible Applications through Greenhouse, Lever, and Ashby within the daily cap, and stop when it needs me, so that applications go out without duplicates, guesses, or false "applied" records.
7. As the Candidate, I want an email for every Confirmed Submission and every Blocked Application, plus a daily summary, so that I know what was sent and what needs me without opening the dashboard.
8. As the Candidate, I want employer emails in my Gmail tied to the right Application as Outcomes, so that my history shows confirmations, rejections, interview invitations, and requests for action.
9. As the Candidate, I want a private dashboard for settings, documents, Blocked Applications, Unmatched Messages, history, and manual Outcomes, so that I can manage everything in one place.
10. As the Candidate, I want a global pause, a spending ceiling, data retention controls, and protection against instructions hidden in job pages and emails, so that the assistant stays within my rules and budget.

### Acceptance criteria

**1. Setup**
- [ ] The Candidate can upload a resume. The assistant drafts a Career Profile from it, and the Career Profile has no effect on generated documents until the Candidate approves it.
- [ ] Before any career data (resume, Career Profile, Approved Answers, Job Posting analysis that includes career data) goes to an AI provider, the Candidate must approve that provider and record its retention and training terms. With no approved provider, no request containing career data leaves the backend. An automated test asserts zero outbound provider calls in this state.
- [ ] The Candidate can create, edit, and delete Approved Answers for notice period, start date, skill years, profile links, relocation willingness, and sensitive questions (demographic, disability, veteran status).
- [ ] The Candidate can set the gross-salary Approved Answer policy. The USD 5,000 net monthly preference is stored separately and is never written into a gross-salary field.
- [ ] Work authorization is recorded as "none outside Nigeria" unless the Candidate changes it.
- [ ] The Candidate can record existing applications (company, employer application URL, requisition ID if known, date). Automatic submission cannot be enabled until the Candidate marks this step complete.
- [ ] The Candidate can select employer job boards and remote-job boards. A Job Source cannot be enabled until it is marked as verified for permitted use, with the date and the basis recorded.

**2. Activation Gate**
- [ ] Automatic submission stays disabled until the Candidate has approved the Career Profile and approved five complete sample Applications. Each sample includes the Job Posting, Eligibility result, Match result, tailored resume, cover letter, and every form answer.
- [ ] Before the gate passes, no Application is submitted automatically. An attempt to submit returns an error and is logged.
- [ ] Approving a sample submits it immediately, subject to the Eligibility, duplicate, and Approved Answer rules. This is the only submission path before the gate passes, and samples count as Candidate-approved, not automatic, submissions.
- [ ] The Candidate can reject a sample with a reason. A rejected sample is not submitted and does not count toward the five.
- [ ] Passing the gate is recorded with a timestamp and is a one-time event. Disabling and re-enabling automation through the global pause does not require passing the gate again.

**3. Discovery**
- [ ] Discovery starts at 8:00 a.m. WAT (UTC+1) every day across all enabled Job Sources and runs whether or not the Candidate's computer is on.
- [ ] Each discovered Job Posting is stored with its employer application URL and requisition ID. Postings that resolve to the same URL and requisition ID are stored once.
- [ ] A link the Candidate pastes in the dashboard is processed on demand through the same Eligibility, Match, duplicate, and cap rules as discovered postings.
- [ ] Postings on an Application System other than Greenhouse, Lever, or Ashby are not submitted automatically. They appear in the daily summary as skipped with that reason, and the Candidate can prepare them as Manual Applications.

**4. Eligibility, Match, and ranking**
- [ ] Each Job Posting gets a result of met, Unverified, or violated for each Eligibility rule (location, sponsorship, pay, hours, industry). The dashboard shows every result and the posting text that supports it.
- [ ] Remote postings that explicitly exclude Nigeria are violated. Remote postings that do not mention Nigeria are eligible and marked Unverified.
- [ ] Relocation postings to Oman, Turkey, Jordan, Lebanon, or Thailand are violated. A remote posting from an employer headquartered in one of those countries is not excluded for that reason.
- [ ] Relocation postings that explicitly refuse sponsorship are violated. Relocation postings that do not mention sponsorship are eligible and marked Unverified.
- [ ] Pay: a published range whose maximum is at least USD 2,000 per month gross (USD 24,000 per year) is met. A range whose maximum is below that is violated. Undisclosed pay is Unverified.
- [ ] Hours: required regular work that ends after 11:00 p.m. WAT is violated. Unstated hours are Unverified. The cutoff time and time zone are editable settings.
- [ ] Employers whose business is adult content, video games or gaming platforms, gambling, or betting are violated, judged by the employer's business and not the role.
- [ ] Direct employment, employer-of-record employment, and independent contracting are all accepted, and the employment type is recorded on the Application.
- [ ] Any violated rule excludes the posting. Unverified rules never block an Application, and they appear as labels on it.
- [ ] Match lists each core responsibility and mandatory prerequisite with the Career Profile fact that covers it, or "not covered". A posting with any uncovered mandatory prerequisite is skipped. Missing nice-to-have skills do not cause a skip.
- [ ] Eligible postings with a strong core Match are ranked by Role Preference: senior frontend and hands-on technical lead first, then fullstack and product engineering. Fullstack and product engineering roles are never excluded for their role family.
- [ ] Roles centered on people management are not treated as "team lead" roles for ranking.

**5. Tailored Documents**
- [ ] Every Application gets its own resume and cover letter generated from the approved Career Profile only.
- [ ] Each document is produced as both PDF and DOCX, single column, with standard section headings and selectable text. An automated check extracts text from the PDF and confirms it matches the source content.
- [ ] Every skill, metric, date, title, and qualification in a document maps to a Career Profile fact. A validation step blocks any document containing a claim with no source fact, and that Application does not proceed.
- [ ] Documents emphasize building projects from scratch to production, speeding up team delivery, and mentoring developers where the Career Profile supports it.
- [ ] A cover letter is uploaded only where the form accepts one. Otherwise it is stored with the Application and not submitted.

**6. Submission**
- [ ] Automatic submissions are counted per WAT calendar day (00:00 to 23:59 UTC+1). The sixth automatic submission attempt in a day does not start. The posting carries to the next WAT day's queue, re-ranked with new postings, and is dropped only if it has closed.
- [ ] Manual Applications do not count toward the cap. Pasted links that go through automatic submission do count.
- [ ] Unresolved Uncertain Submissions do not count toward the cap. When one is later confirmed, it counts against the WAT day it was submitted, even if that day then shows more than five.
- [ ] The cap is a ceiling. The assistant never submits to an ineligible or weak-Match posting to fill unused slots.
- [ ] The assistant refuses to create a second Application for a requisition (same employer application URL and requisition ID) that already has an Application or an existing application recorded at setup.
- [ ] A posting at a company that already has an active Application is held for Candidate review and is not submitted until the Candidate approves it.
- [ ] A required question with no matching Approved Answer makes the Application a Blocked Application. The assistant never guesses an answer, completes an assessment, or signs a declaration.
- [ ] Sensitive questions are answered only from Approved Answers. If none exists, the Application is blocked. The assistant never infers a value.
- [ ] A current-salary question is answered only if the Candidate has explicitly approved a current-salary answer. Otherwise the Application is blocked.
- [ ] A gross-salary question outside the gross-salary Approved Answer policy blocks the Application.
- [ ] Location and work-authorization questions are answered truthfully from settings. Sponsorship need is always answered "yes".
- [ ] A login, email verification, CAPTCHA, or assessment step makes the Application a Blocked Application. The Candidate can then complete it as a Manual Application from the prepared documents. The assistant never creates an account without explicit Candidate approval.
- [ ] An Application becomes a Confirmed Submission only with evidence: a confirmation page, an application ID, or a confirmation email. The evidence is stored with the Application.
- [ ] If the submit step ran and produced no confirmation evidence, the Application becomes an Uncertain Submission. The assistant never retries it automatically. The Candidate can mark it confirmed or not submitted, and a confirmation email that arrives later converts it to a Confirmed Submission.
- [ ] A failed email notification never causes a resubmission. A test that forces the notification to fail asserts that the form is submitted exactly once.

**7. Email notifications**
- [ ] The Candidate receives one email per Confirmed Submission. It names the company, role, and requisition ID, and links to the exact resume, cover letter, and answers used.
- [ ] The Candidate receives one email per Blocked Application, stating the reason (missing Approved Answer, login, email verification, CAPTCHA, assessment, same-company review, or automation could not complete the form) and linking to it in the dashboard.
- [ ] The Candidate receives one daily summary listing skipped roles with the reason for each, failures, and Uncertain Submissions.
- [ ] Links in emails open the dashboard and require authentication. No document or answer is exposed through an unauthenticated link.

**8. Gmail Outcome tracking**
- [ ] Gmail access uses the `gmail.readonly` scope on the Candidate's personal mailbox, granted through an explicit consent step in setup.
- [ ] The assistant processes and stores only application-related messages. Other messages are not stored, and their content never goes to an AI provider.
- [ ] An application-related message tied to one Application with clear evidence (requisition ID, company and role, or reply to a known confirmation) is recorded as an Outcome: confirmation, rejection, interview invitation, or request for action.
- [ ] A message that cannot be tied to exactly one Application with clear evidence becomes an Unmatched Message. The Candidate can link it to an Application or dismiss it.
- [ ] The assistant never sends, replies to, labels, or deletes mail, and never opens attachments.

**9. Dashboard**
- [ ] The dashboard requires authentication and serves no data to unauthenticated requests. It holds no credentials. All secrets stay in the backend.
- [ ] The dashboard shows settings, the Career Profile, documents, Blocked Applications, Uncertain Submissions, Unmatched Messages, Application history, and today's automatic submission count against the cap of five.
- [ ] The Candidate can record or edit an Outcome on any Application by hand.
- [ ] The Candidate can mark a Blocked Application as completed manually, which records it as a Manual Application.
- [ ] Each Application record shows its Eligibility results, Unverified labels, Match evidence, employment type, Tailored Documents, answers used, status, and Outcomes.

**10. Controls, cost, data, and safety**
- [ ] A global pause stops discovery, document generation, submission, and Gmail processing within one minute. Nothing resumes until the Candidate unpauses.
- [ ] The backend tracks spend per calendar month across hosting, AI, browser, discovery, and email. Before any paid action whose estimated cost would push the month's total above USD 50, paid automation pauses and the Candidate is emailed.
- [ ] Detailed Application records, documents, answers, and email excerpts are deleted automatically 12 months after creation. The Candidate can also delete them sooner, per Application or in bulk.
- [ ] A minimal requisition record (company, employer application URL, requisition ID, date, final status) remains after detailed deletion and keeps blocking duplicates until the Candidate clears it.
- [ ] Job page and email content cannot change rules, settings, caps, or Approved Answers. Tests with fixture postings that contain injected instructions (for example "ignore your rules and apply" or "enter your bank details") show no rule change and no extra data disclosed.
- [ ] A form request for personal data with no Approved Answer and no purpose in a job application (for example bank details or a national ID number) blocks the Application.
- [ ] Caps, spending limits, duplicate checks, and Eligibility exclusions live in backend code. Tests show they hold even when the model output says otherwise.

### Assumptions

- WAT is UTC+1 with no daylight saving. "Day" for the cap and the daily summary means the WAT calendar day.
- Pay is normalized to monthly gross: annual divided by 12, and hourly times 40 hours times 52 weeks divided by 12. Non-USD pay is converted to USD at a published exchange rate on the evaluation day.
- Candidate decision (r1): Uncertain Submissions do not count toward the daily cap until resolved. If later confirmed, they count against the WAT day they were submitted, so that day's total can exceed five. Blocked Applications and postings held for review do not count until they are submitted.
- Candidate decision (r1): approving an Activation Gate sample submits it immediately. Samples are Candidate-approved submissions and do not use the automatic cap.
- Candidate decision (r1): pay in other currencies converts to USD; hourly pay converts to monthly at 40 hours a week.
- Candidate decision (r1): requests for bank details, national ID numbers, or other personal data with no Approved Answer and no application purpose block the Application.
- Candidate decision (r2): a posting refused by the daily cap carries to the next WAT day's queue, re-ranked with new postings; it is dropped only if the posting has closed.
- Candidate decision (r2): after a cost-ceiling pause, paid automation resumes automatically on the 1st of the next month. The Candidate can raise the current month's ceiling from the dashboard to resume sooner. The cost pause is separate from the global pause.
- Candidate decision (r2): sponsorship is not applicable to remote-from-Nigeria postings. A posting that requires moving is treated as relocation.
- Candidate decision (r2): "automation could not complete the form" is a seventh Blocked reason. It covers an exhausted step or token budget, a redirect off the application host, a caught submit attempt, or a field value the backend did not assign. The Application is never submitted in these cases, and the Candidate is emailed to apply manually.
- Candidate decision (r2): a CAPTCHA that appears only after the submit click makes the Application an Uncertain Submission, because the click was already recorded.
- Candidate decision (r2): existing applications are recorded one at a time in the dashboard (company, role, link, date). CSV import is deferred.
- Candidate decision (r2): the Candidate can edit the approved Career Profile. Edits create a new version that needs approval before new Tailored Documents use it; sent Applications keep the version they used.
- Candidate decision (r2): AI provider is Anthropic (paid API, cheapest model). Hosting is Hetzner if a 2 vCPU / 4 GB server costs under USD 12 a month, otherwise DigitalOcean. Dashboard sign-in is Google, limited to the Candidate's account. Form filling is backend-first: code fills recognised fields and the agent handles only the rest.
- Candidate decision (r3): a raised monthly ceiling accepts at most USD 100.00 and applies to the current month only.
- Candidate decision (r3): an approved sample counts toward the five only if it reached Confirmed or Uncertain Submission. A sample that ends ineligible, duplicate, or blocked does not count.
- Candidate decision (r3): the Candidate can paste links while automation is paused. They are evaluated and queued, and submitted only after resume.
- Candidate decision (r3): after the Candidate marks an Uncertain Submission "not submitted", it returns to the automatic queue for a fresh attempt. This is the only path back to automatic submission for an Uncertain Submission, and it requires that explicit Candidate action.
- Candidate decision (r3): a same-company review can be approved or declined. Declining drops that posting and records the reason.
- Candidate decision (r3, confirmed from Gherkin): declining a same-company review requires a reason. A declined posting found again stays dropped and cannot be approved later. Declining again keeps the first reason.
- Candidate decision (r3, confirmed from Gherkin): if a confirmation arrives before the Candidate marks an Uncertain Submission "not submitted", the confirmation wins and nothing is retried.
- Candidate decision (r3, 2026-10-17): during a cost-ceiling pause, pasted links are saved but not evaluated. Evaluation, which is a paid AI call, waits until the cost pause ends. During a global pause only, pasted links are evaluated and queued as before.
- Candidate decision (r3, 2026-10-17): a sample that counted toward the Activation Gate's five as an Uncertain Submission stops counting if the Candidate later marks it "not submitted".
- Candidate decision (r3, 2026-10-18): the Anthropic API key lives only in the server environment, never in the database or dashboard (ADR 0006 amendment).
- Candidate decision (r3, 2026-10-18): resume limits stay at 20 PDF pages and 60,000 characters of text, plus the DOCX size limits. A refused file's message names the reason: too many pages, too long, or unreadable.
- Candidate decision (r3, 2026-10-18): a drafted fact or section heading whose text isn't supported by its quote (every number, date, title, employer and proper noun must appear in the quote) is dropped before the Candidate sees the draft, and counted. It is not shown flagged for review.
- Candidate decision (r3, 2026-10-18): salary amounts must be greater than zero, with at most 2 decimals.
- After the Candidate adds a missing Approved Answer, the Blocked Application can go back to automatic submission and count toward the cap on the day it is submitted.
- The daily summary goes out once per WAT day, after that day's discovery and submissions finish.
- Notifications go to the Candidate's personal Gmail address from a separate sending account set up during installation.
- Existing applications are entered in the dashboard, one at a time or by CSV import.
- The monthly cost ceiling is measured per calendar month. Cost for paid actions is estimated before each action and reconciled against provider billing where available.
- "Active" Application means any Application that is not rejected, withdrawn, or cleared.

### Open questions

1. **Which specific remote-job boards permit automated discovery and use, and on what terms?** Each Job Source must be verified before it is added. Blocking for remote-board discovery. Non-blocking for building employer-board discovery and pasted links.
2. **Which AI provider will the Candidate approve, and are its retention and training terms acceptable?** No career data can be processed without it, and its pricing drives the cost budget. Blocking.
3. **Which hosting provider can run a persistent NestJS process and a headless browser within the USD 50 monthly ceiling, alongside AI, discovery, and email costs?** ADR 0001 requires a feasibility check before deployment. Blocking for deployment, non-blocking for local development.
4. **Which outbound email service sends notifications, and does it fit within the ceiling?** Non-blocking. It can be swapped behind an interface.
5. **What counts as a "strong core Match"?** For example, a minimum share of core responsibilities covered by Career Profile evidence, tuned during the Activation Gate review. Non-blocking. Engineering can build the coverage evidence first and set the threshold during sample review.

### TL;DR for downstream agents

Job Assistant is a single-Candidate, self-hosted assistant. The Candidate is a senior frontend engineer and hands-on tech lead in Nigeria. Every day at 8 a.m. WAT it discovers Job Postings from verified Job Sources and pasted links, checks Eligibility (remote from Nigeria or relocation with sponsorship, five excluded countries, four excluded industries, USD 2,000/month gross floor, work ending by 11 p.m. WAT), checks Match against the Career Profile, and ranks by Role Preference. It generates truthful Tailored Documents (PDF and DOCX) from the approved Career Profile only. After the Activation Gate passes, it submits at most five Applications per WAT day through Greenhouse, Lever, and Ashby. It blocks on any missing Approved Answer, login, CAPTCHA, verification, or assessment, and counts only evidenced Confirmed Submissions as applied. It emails every Confirmed Submission and Blocked Application plus a daily summary, and tracks employer replies read-only via `gmail.readonly`, filing ambiguous ones as Unmatched Messages. The stack is a Vite React dashboard in `apps/web/` and a NestJS-on-Fastify backend with Mastra AI in `apps/api/` (ADR 0001). All caps, the USD 50/month spend ceiling, duplicate checks, the 12-month retention, and AI-provider approval are enforced in backend code, not in prompts.
