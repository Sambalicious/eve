### Problem statement

Eve works for exactly one person. The Google account is bound through `CANDIDATE_GOOGLE_SUB`, every settings table is a singleton row, and the Eligibility rules hardcode that person's life: Nigeria in regular expressions, five excluded relocation countries in a constant, a USD 2,000 floor in `pay.ts`, a frontend-first Role Preference in `ranking.ts`. A few people who saw the demo want the same thing for their own job search. Today the only way to give it to them is a separate server and a code fork per person, which nobody will maintain. The owner wants to invite a small number of people onto the existing installation. Each of them must get their own Career Profile, Approved Answers, Job Preferences, Applications, caps and Activation Gate, with nothing leaking between them and nothing changing for the owner. This matters now because the remaining EPIC-0001 slices (5 Submission and the Activation Gate, 6 Notification emails, 7 Cost ceiling and pauses) are not built yet. Building them single-user and then retrofitting a Candidate ID through every table, job and rule would cost more than building them multi-user once.

### Goals

- An invited person signs in with Google, finishes onboarding in one or more sittings, and reaches the same EPIC-0001 flows as the owner: resume upload, Career Profile, Approved Answers, discovery, Eligibility and Match under their own Job Preferences, Tailored Documents, Activation Gate, submission and notification emails.
- No Candidate can read, change or infer another Candidate's data through the dashboard, the API, worker jobs, stored files or emails. Automated cross-Candidate tests cover every endpoint and job.
- The owner's behaviour does not change. After migration, a fixed regression set of postings gives the owner the same Eligibility verdicts, Unverified labels, Match results and ranking as before, and the EPIC-0001 test suite passes against the migrated owner.
- Spend stays bounded. A per-Candidate monthly ceiling pauses one Candidate's paid automation, and a global monthly ceiling pauses everyone's before the server-wide total is crossed.
- The owner runs the installation as Operator: invites, revokes, sets ceilings and seats, and sees account metadata only, never another Candidate's career data.

### Non-goals

- Self-service sign-up, a waitlist, payments, billing or plans. Access is by Operator invite only.
- Operator access to another Candidate's career data, including an impersonation or "view as" mode.
- Per-Candidate email senders, custom domains or a transactional email service. All notifications go through the Operator's Gmail SMTP, as in EPIC-0001.
- New Application Systems, new Job Source types, per-Candidate AI keys, or a second AI provider. These stay as EPIC-0001 defines them.

### Future backlog

**Detailed notification emails for invitees**
- What it is: let an invitee opt in to EPIC-0001-style emails that name the company, role and requisition ID.
- Why it was deferred: every email sent through Gmail SMTP leaves a copy in the Operator's Sent folder, so detailed emails would show the Operator where each invitee applied.
- Why it's worth picking up: a subject line naming the company is far more useful on a phone than "1 Confirmed Submission".
- Rough prerequisite: a sender that keeps no copy readable by the Operator (a transactional email service or per-Candidate SMTP), or explicit invitee consent recorded in the dashboard.

**Per-Candidate discovery time**
- What it is: run each Candidate's evaluation at 8 a.m. in their own time zone instead of after one shared daily fetch.
- Why it was deferred: one shared fetch at 07:00 UTC keeps board traffic and shared extraction cost flat as Candidates are added.
- Why it's worth picking up: a Candidate in UTC-5 currently gets results at 2 a.m. local time.
- Rough prerequisite: shared posting extraction from this epic, and spend data showing what a second fetch costs.

**Custom role families and home countries**
- What it is: let a Candidate define role families and home countries beyond the fixed catalogs this epic ships.
- Why it was deferred: each family and country needs keyword and place lists in backend code, because rules run in code and not in prompts.
- Why it's worth picking up: invitees outside software engineering, or living outside the supported countries, cannot use Eve well today.
- Rough prerequisite: usage data on which catalog entries invitees ask for.

**Consented support access**
- What it is: a time-limited, logged grant where a Candidate lets the Operator view one Application or the Career Profile to help debug it.
- Why it was deferred: the MVP rule is that the Operator sees no career data. A safe exception needs consent records, expiry and an audit trail.
- Why it's worth picking up: the Operator will get "why was this posting skipped?" questions they cannot answer without seeing it.
- Rough prerequisite: the Operator console and audit log from this epic.

**Automatic deletion of revoked accounts**
- What it is: delete a revoked Candidate's data 30 days after revocation unless the Operator restores access.
- Why it was deferred: the MVP has manual deletion by the Candidate and by the Operator, which is enough for five seats.
- Why it's worth picking up: data from people who stopped using Eve should not sit on the server forever.
- Rough prerequisite: the account deletion path from AC 12, which the job reuses.

**Bring-your-own AI key**
- What it is: an invitee supplies their own Anthropic key so their AI spend is billed to them and sits outside the Operator's account.
- Why it was deferred: ADR 0006 keeps the key in the server environment only. Per-Candidate keys need encrypted storage, which ADR 0006 rejected.
- Why it's worth picking up: it removes most of the Operator's cost and the need for per-Candidate ceilings.
- Rough prerequisite: a revised ADR 0006 with a key storage decision.

**Multiple Operators**
- What it is: more than one person who can invite, revoke and set ceilings.
- Why it was deferred: one owner runs the server today.
- Why it's worth picking up: the installation should not depend on one Google account.
- Rough prerequisite: an audit log of Operator actions, which this epic adds.

**Per-Candidate Gmail Outcome tracking**
- What it is: EPIC-0001's deferred Gmail Outcome tracking, granted per Candidate on their own mailbox.
- Why it was deferred: it is already post-MVP in EPIC-0001, and per-user OAuth consent for `gmail.readonly` raises Google verification requirements.
- Why it's worth picking up: manual Outcome entry is the most tedious remaining step for every Candidate.
- Rough prerequisite: EPIC-0001 Gmail Outcome tracking working for the Operator first.

### Target users

**The Operator.** The existing owner and first Candidate: a senior frontend engineer and hands-on technical lead in Nigeria who runs Eve on a Hetzner VPS. They pay the hosting and Anthropic bills from their own accounts and send notifications from their own Gmail. They want to help a handful of people without becoming a support desk or reading those people's resumes and job applications. They are technical and comfortable with the host shell.

**The invitee.** A software engineer the Operator knows, who saw the demo. They may live outside Nigeria, hold work authorization in other countries, target backend or mobile roles, or want a different pay floor. They are comfortable signing in with Google and reviewing a dashboard, and they will not read setup documentation. Once onboarded they are a Candidate with the same rights and limits as the Operator's own Candidate record. They trust Eve with their resume because they know the Operator, and they need to be told plainly what the Operator can and cannot see.

### User stories

Operator

1. As the Operator, I want to invite a person by their Google email address and revoke that invite or their access at any time, so that only people I approve can sign in.
2. As the Operator, I want to set the number of seats, the global monthly spend ceiling and each Candidate's monthly ceiling, so that the server's total cost stays within what I am willing to pay.
3. As the Operator, I want a console showing each Candidate's account state, spend and pause status without their career data, so that I can run the installation without reading anyone's job search.
4. As the Operator, I want my existing Career Profile, Approved Answers, settings, Applications and approvals carried over unchanged, so that inviting others does not change how Eve works for me.

Invitee and Candidate

5. As an invitee, I want a guided onboarding that saves each step and lets me leave and come back, so that I can set Eve up across several sittings.
6. As an invitee, I want to read what Eve does, what the Operator can see, and where my data goes before I upload anything, so that I can decide whether to trust it.
7. As a Candidate, I want to set and edit my Job Preferences (home country, time zone and latest work hour, work authorization, remote or relocation, sponsorship, excluded countries and industries, pay floor and preferred pay, role families and their ranking, seniority, employment types, daily cap), so that Eve applies only to jobs I can and want to take.
8. As a Candidate, I want everything from EPIC-0001 (Career Profile, Approved Answers, Activation Gate, submission, Blocked Applications, Outcomes, emails, pause) to work for me under my own preferences, so that Eve does for me what it does for the Operator.
9. As a Candidate, I want my data visible only to me, so that neither the Operator nor another Candidate can see my resume, answers or applications.
10. As a Candidate, I want to export all my data and delete my account, so that I can leave and take my records with me.

### Acceptance criteria

**1. Migration of the existing Candidate and Operator bootstrap**
- [ ] A migration creates one Candidate record for the existing owner, bound to the Google `sub` currently in `CANDIDATE_GOOGLE_SUB`, with the Operator role. Every existing row (resume uploads, Career Profile versions, Approved Answers, salary answers, preferred pay, contact details, settings, AI provider approval, job postings, Eligibility results, Match evidence, Applications, Tailored Documents, AI calls, sessions) is assigned to that Candidate.
- [ ] The owner's Job Preferences are created from current values: home country Nigeria; time zone Africa/Lagos; latest work hour 23:00; no work authorization outside Nigeria; remote and relocation both accepted; sponsorship needed for relocation; excluded relocation countries Oman, Turkey, Jordan, Lebanon, Thailand; excluded industries adult content, video games and gaming platforms, gambling, betting; pay floor USD 2,000 per month gross; preferred pay USD 5,000 per month net; role families frontend and hands-on technical lead in tier 1, fullstack and product engineering in tier 2, backend, mobile, people management and other in tier 3; all seniority levels accepted; employment types direct, employer of record and contract accepted; daily cap 5; document emphasis themes "building projects from scratch to production", "accelerating team delivery", "mentoring developers".
- [ ] The owner's onboarding is marked complete. The owner never sees the onboarding wizard. Their AI provider approval, employer list approval, Career Profile versions and Activation Gate state (if any) carry over.
- [ ] A regression set of at least 30 fixture postings, covering every Eligibility rule outcome in EPIC-0001 AC 4, gives the migrated owner the same verdicts, Unverified labels, Match results and ranking order as the pre-migration code. The EPIC-0001 test suite passes against the migrated owner.
- [ ] After migration, `CANDIDATE_GOOGLE_SUB` is no longer read at runtime. Boot fails with a message naming the key if it is still set after the migration ran, so a stale value cannot silently re-bind access.
- [ ] A host-shell command re-binds the Operator's Google `sub` (replacing the ADR 0007 recovery). It cannot run from the dashboard or API.
- [ ] Stored resumes and documents move to per-Candidate storage locations. Every existing file is still readable by the owner after migration, and its SHA-256 is unchanged.
- [ ] The migration runs in one transaction for database rows. If it fails, the database is unchanged and the api and worker refuse to start.

**2. Invites and sign-in**
- [ ] The Operator can create an invite for one email address. The address is stored lower-cased and trimmed. Creating an invite for an address that already has an active invite or an active Candidate is refused with a message saying which.
- [ ] An invite expires 14 days after creation. The Operator can revoke a pending invite and re-invite an expired or revoked address.
- [ ] Seats count active Candidates plus pending invites, including the Operator. The default limit is 5. The Operator can set it between 1 and 10. Creating an invite at the limit is refused. Lowering the limit below current use is refused.
- [ ] Sign-in stays Google OIDC with PKCE and `openid email` (ADR 0007). A first sign-in is accepted only when the ID token's email is verified and matches a pending, unexpired invite. Acceptance creates the Candidate, binds the Google `sub`, and consumes the invite.
- [ ] After first sign-in, access is decided by the bound `sub` only. A later change of the Google account's email does not affect access. A different Google account with the same email cannot sign in.
- [ ] Any other sign-in is refused with the same page as today, showing the email only when Google says it is verified. Refusals are logged without tokens.
- [ ] Eve sends no invite email in the MVP. The Operator shares the dashboard URL themselves. The console shows the exact URL to share.
- [ ] Revoking an active Candidate's access ends all their sessions within 1 minute, stops their automation within 1 minute, and refuses their next sign-in. Their data stays until deleted (AC 12). The Operator cannot revoke their own access.

**3. Onboarding wizard**
- [ ] A new Candidate's first sign-in opens the onboarding wizard. Its steps, in order: (1) Welcome and consent; (2) AI provider approval; (3) Job Preferences; (4) Resume upload and Career Profile approval; (5) Contact details, salary policy and Approved Answers; (6) Existing applications; (7) Job Sources.
- [ ] Step 1 shows, in plain language, before any data is entered: what Eve does; that the Operator can see account metadata (email, sign-in dates, onboarding step, Activation Gate state, spend, counts) but no career data in the dashboard; that the Operator administers the server and could technically access stored data from the host; that notification emails are sent from the Operator's Gmail and a copy stays in the Operator's Sent folder; that AI calls run under the Operator's Anthropic account; that deleted data remains in server backups for up to 30 days. The Candidate must accept to continue. Acceptance is stored with a timestamp and the text version.
- [ ] Each step saves to the server when the Candidate completes it. Signing out, closing the browser or losing the connection loses at most the step in progress. The next sign-in resumes at the first incomplete step.
- [ ] Steps cannot be skipped forward. Completed steps can be revisited from the wizard's step list, and edits follow the normal rules for that data (for example, Career Profile edits create a new version).
- [ ] Step 4 is unavailable until step 2 is complete, because drafting uses the AI provider. EPIC-0001 resume rules apply unchanged: 20 PDF pages, 60,000 characters, first draft approved as drafted, no resume replacement.
- [ ] Steps 5 to 7 can be completed in the wizard or later from the dashboard. The wizard ends when step 7 is complete. The Candidate then lands on the dashboard, where the Activation Gate status shows what is still missing.
- [ ] Until the wizard ends, discovery does not evaluate postings for that Candidate and nothing is submitted. Pasted links are refused with a message pointing to the wizard.
- [ ] The wizard is usable at 360 px width and with keyboard only.

**4. Job Preferences**
- [ ] Each Candidate has exactly one Job Preferences record. The Candidate can view and edit it in the wizard and in Settings. Other Candidates and the Operator cannot read it.
- [ ] Home country is chosen from the supported country list. The MVP list contains at least Nigeria, Ghana, Kenya, South Africa, Egypt, and every country in the current relocation place list. Each supported country has names and major cities the location rules can match.
- [ ] Time zone is an IANA time zone. Latest work hour is a time from 00:00 to 23:59. Both default from the home country (Nigeria: Africa/Lagos, 23:00).
- [ ] Work authorization is a list of supported countries where the Candidate may work without sponsorship. The home country is always included and cannot be removed.
- [ ] Work arrangement is remote only, relocation only, or both. At least one is required.
- [ ] Sponsorship need is yes or no for relocation to countries outside the work authorization list. Default yes.
- [ ] Excluded relocation countries are chosen from the supported list. The home country cannot be excluded.
- [ ] Excluded industries are chosen from a fixed catalog: adult content; video games and gaming platforms; gambling; betting; crypto and web3; weapons and defense; tobacco and vaping. Each catalog entry has a keyword floor in backend code, as `industry.ts` has today.
- [ ] Pay floor is an amount greater than zero with at most 2 decimals, a currency from the exchange-rate table, and a period of month or year, gross. Preferred pay is amount, currency and period, net, stored separately and never written into a gross-salary field.
- [ ] Role families come from a fixed catalog: frontend, hands-on technical lead, fullstack, product engineering, backend, mobile, people management, other. Each family is set to tier 1, tier 2, tier 3 or excluded. At least one family must be in a tier.
- [ ] Seniority levels come from: junior, mid, senior, staff, principal. At least one is required. Default all.
- [ ] Employment types come from: direct, employer of record, contract. At least one is required. Default all.
- [ ] Daily automatic submission cap is a whole number from 1 to 5. Default 5.
- [ ] Document emphasis themes are optional: up to 3 phrases of at most 60 characters each. They steer which Career Profile facts lead in Tailored Documents and never bypass the claim check.
- [ ] Invalid values are refused with a message naming the field. A preference change is stored with a timestamp. The previous values are kept for audit.
- [ ] A change applies to the next evaluation. Postings already queued but not yet submitted are re-checked against the new Eligibility rules before their next submission attempt. Applications already submitted keep the verdicts they were evaluated with.

**5. Eligibility, Match and ranking under Job Preferences**
- [ ] Every rule that hardcodes the owner's values (Nigeria in location rules, the five excluded countries, the four industries, the USD 2,000 floor, the 23:00 WAT cutoff, the role family tiers) reads the evaluated Candidate's Job Preferences instead. No Candidate-specific value remains in rule code.
- [ ] Location: a remote posting that explicitly excludes the Candidate's home country is violated. A remote posting restricted to regions that include the home country or a work-authorized country is met. One that does not address them is eligible and Unverified. Remote postings are violated when the Candidate accepts relocation only.
- [ ] Relocation: a relocation posting to an excluded relocation country is violated. Relocation to a work-authorized country needs no sponsorship, and the sponsorship rule is not applicable. Relocation elsewhere follows EPIC-0001 sponsorship rules when sponsorship need is yes. When sponsorship need is no, the sponsorship rule is not applicable. Relocation postings are violated when the Candidate accepts remote only.
- [ ] Pay: a published range whose maximum, converted through USD to the floor's currency and period, reaches the floor is met. Below it is violated. Undisclosed pay is Unverified. Conversion rules from EPIC-0001 apply (hourly at 40 hours a week, the dated exchange-rate table).
- [ ] Hours: required regular work ending after the latest work hour in the Candidate's time zone is violated. Unstated hours are Unverified.
- [ ] Industry: an employer whose business falls in any of the Candidate's excluded industries is violated, judged by the employer's business.
- [ ] Seniority: a posting whose title states a level outside the accepted levels is violated. A title with no level is Unverified. When all levels are accepted the rule is not applicable and adds no label.
- [ ] Employment type: a stated type outside the accepted types is violated. An unstated type is Unverified. When all types are accepted the rule is not applicable and adds no label.
- [ ] Role family: a posting classified into an excluded family is skipped with the reason "excluded role family". Ranking uses the Candidate's tiers, then Match coverage, then discovery time, as `rankPostings` does today. People management is never classified as hands-on technical lead.
- [ ] Location, authorization and sponsorship questions on forms are answered truthfully from the Candidate's Job Preferences. Sponsorship need is answered from the preference and the destination, not hardcoded "yes".
- [ ] Match uses the evaluated Candidate's approved Career Profile only. The 70% threshold stays one backend setting shared by all Candidates.
- [ ] Posting facts extracted by the AI (arrangement, quotes, employer business, employment type) do not depend on any Candidate and are extracted once per posting and shared. Eligibility rules, Match, ranking and everything after run per Candidate.
- [ ] Changing one Candidate's preferences does not change another Candidate's verdicts. A test evaluates one posting for two Candidates with opposite preferences and gets opposite verdicts.

**6. Data isolation**
- [ ] Every row holding Candidate data carries the owning Candidate's ID, and every read and write is scoped to the Candidate in the session or job. This covers Career Profile, resume uploads, Approved Answers, salary answers, preferences, contact details, existing applications, Job Source selections, Eligibility results, Match evidence, Applications, Tailored Documents, Outcomes, AI calls, spend entries, pause state, Activation Gate state and onboarding progress.
- [ ] For every authenticated API endpoint, an automated test signed in as Candidate A requests Candidate B's resource by ID and gets 404 with no body revealing that the resource exists. A test fails the build if a new endpoint lacks this check.
- [ ] Every worker job carries a Candidate ID and loads only that Candidate's data. A test runs discovery, document generation and submission for two Candidates at once and asserts no cross-Candidate reads or writes.
- [ ] Stored files live under per-Candidate locations. A request for another Candidate's file by name, ID or path returns 404.
- [ ] The duplicate requisition rule, the same-company review, the daily cap and the Activation Gate are per Candidate. Two Candidates may each apply to the same requisition once.
- [ ] Prompts sent to the AI provider contain at most one Candidate's data. A test asserts that a call made for Candidate A contains no fact, answer or preference of Candidate B.
- [ ] Logs and error reports contain Candidate IDs, never career data, answers, document text or posting analysis tied to a Candidate.

**7. Operator console and privacy**
- [ ] The Operator console is a separate dashboard area visible only to the Operator role. Other Candidates get 404 on its routes and API.
- [ ] For each Candidate and pending invite, the console shows: email, invite state and dates, Candidate state (active, revoked), last sign-in date, onboarding step reached, Activation Gate passed (yes or no, date), Candidate pause and cost pause state, month-to-date spend against their ceiling, and this month's counts of Confirmed Submissions, Uncertain Submissions and Blocked Applications.
- [ ] The console shows no Career Profile, resume, Approved Answer, preference value, contact detail, posting, company name, role title, document or Outcome of any Candidate. API responses for console routes contain none of these fields; a test asserts the response schema.
- [ ] The Operator can: create and revoke invites; revoke a Candidate's access; set seats; set each Candidate's monthly ceiling; set the global monthly ceiling within AC 9; pause and unpause any Candidate's automation; use the global pause; delete a revoked Candidate's data (AC 12); manage the shared Job Source catalog; record the AI provider terms (AC 8).
- [ ] Every Operator action is written to an audit log with the action, target Candidate ID, time and old and new values (values limited to the fields above). The Operator can read the log. Candidates can read audit entries about themselves.
- [ ] The Operator's own Candidate data appears in their normal dashboard, exactly as for any other Candidate.
- [ ] The Privacy page states the same facts as onboarding step 1.

**8. AI provider approval per Candidate**
- [ ] The Operator records the provider terms once: provider (Anthropic), date checked, training line, retention line and what is sent. This replaces the EPIC-0001 singleton approval as the shared terms record. The API key stays in the server environment only (ADR 0006 amendment).
- [ ] No career data of a Candidate goes to the provider until that Candidate approves the current terms record in onboarding step 2 or in Settings. The approval is stored per Candidate with the terms record's version.
- [ ] With no approval for a Candidate, a test counts zero outbound provider requests containing that Candidate's data, with the key set and other Candidates approved.
- [ ] When the Operator changes the terms record, every Candidate's approval lapses. Paid AI work for a Candidate stops until they approve the new version, and they see a banner asking them to review it.
- [ ] Shared posting fact extraction contains no Candidate data and runs under the Operator's approval of the terms record.

**9. Spend ceilings**
- [ ] Spend is tracked per UTC calendar month in two kinds of entry: per-Candidate (resume drafting, Match, Tailored Documents, form filling, submission browser time) and shared (hosting, board fetching, shared posting extraction, email).
- [ ] The global monthly ceiling defaults to USD 50.00 and covers all entries. The Operator can raise it for the current month only, up to USD 100.00, as EPIC-0001 allows. Before any paid action whose estimated cost would push the month's total above the global ceiling, all paid automation pauses for every Candidate, and the Operator and every affected Candidate are emailed.
- [ ] Each Candidate has a monthly ceiling, default USD 5.00, settable by the Operator from USD 0.00 up to the global ceiling. Before a per-Candidate paid action whose estimated cost would push that Candidate's month above their ceiling, that Candidate's paid automation pauses and they are emailed. Other Candidates are unaffected.
- [ ] The sum of per-Candidate ceilings may exceed the global ceiling. The global ceiling always wins.
- [ ] A Candidate cannot raise their own ceiling. Their pause message tells them it resumes on the 1st of next month (UTC) or when the Operator raises it.
- [ ] During any cost pause, pasted links are saved but not evaluated, as in EPIC-0001.
- [ ] Ceiling checks and reservations are Postgres transactions. A test running paid actions for several Candidates at once never ends above either ceiling by more than one action's estimate error.

**10. Pauses, caps and the Activation Gate per Candidate**
- [ ] Each Candidate has their own pause control, which stops their discovery evaluation, document generation and submission within 1 minute. The Operator's global pause stops all Candidates' automation within 1 minute.
- [ ] The daily cap counts automatic submissions per calendar day in the Candidate's time zone, up to their cap value. Lowering the cap below today's count stops further automatic submissions that day. All other EPIC-0001 cap rules apply per Candidate (Uncertain Submissions, carry-over, Manual Applications).
- [ ] Each Candidate has their own Activation Gate: their approved Career Profile, their existing applications marked complete, and five of their own approved samples. One Candidate passing the gate enables automatic submission for that Candidate only.
- [ ] The daily summary goes out once per calendar day in the Candidate's time zone, after that Candidate's evaluation and submissions finish.
- [ ] Submissions from all Candidates share the server's browser capacity. Submissions run one at a time across the server, ordered fairly between Candidates (a Candidate with queued work is not starved by another Candidate's queue).

**11. Notification emails per Candidate**
- [ ] All notifications go through the Operator's Gmail SMTP with the app password from the server environment, as in EPIC-0001.
- [ ] Each Candidate's notifications go only to the verified email of their bound Google account. No other address can be set in the MVP.
- [ ] The Operator's own notifications keep EPIC-0001 content: company, role, requisition ID, links to documents and answers.
- [ ] Invitee notifications contain no company name, role title, requisition ID, Career Profile content, answer or document. Each says what happened ("1 Confirmed Submission", "1 Blocked Application: missing Approved Answer", the daily summary's counts by reason) and links to the authenticated dashboard page.
- [ ] Every email to an invitee states that it was sent through the Operator's Gmail account.
- [ ] Links never carry tokens and require sign-in as the owning Candidate. Opening another Candidate's link while signed in returns 404.
- [ ] Sends are spaced so the server sends at most 400 emails per rolling 24 hours. Emails over that limit are dropped and logged, and the next daily summary notes the gap. A failed or dropped email never resubmits or changes an Application.

**12. Account deletion, data export and revocation**
- [ ] A Candidate other than the Operator can export their data as one ZIP: a JSON file of Career Profile versions, Approved Answers, salary answers, preferences, contact details, existing applications, Applications with Eligibility results, Match evidence and Outcomes, plus their resume and every Tailored Document file. The export is generated on request and available for 24 hours behind sign-in.
- [ ] A Candidate other than the Operator can delete their account after typing their email to confirm. Deletion removes every row and file they own, ends their sessions, stops their jobs, and frees the seat. Spend entries are kept with the Candidate ID replaced by "deleted" so monthly totals stay correct.
- [ ] Deletion completes within 1 hour, and the Candidate's email receives one confirmation. Deleted data remains in off-box backups until those backups age out (at most 30 days, ADR 0004). Onboarding step 1 and the Privacy page say so.
- [ ] The Operator can delete a revoked Candidate's data through the same path. The Operator cannot delete an active Candidate's data without revoking first.
- [ ] Re-inviting a deleted Candidate's email creates a new, empty Candidate.
- [ ] The Operator cannot delete their own account from the dashboard.

**13. End-to-end flow for an invitee**
- [ ] On a test installation with the owner migrated and one invitee onboarded with preferences different from the owner's (for example home country Kenya, backend in tier 1, pay floor EUR 4,000 per month, remote only, cap 3), the invitee completes: invite acceptance, onboarding, resume upload, Career Profile approval, Approved Answers, existing applications, Job Source selection, discovery, Eligibility and Match under their preferences, Tailored Documents, five Activation Gate samples, automatic submission within their cap, and a notification email. Every EPIC-0001 acceptance criterion for slices 1 to 7 holds for the invitee with "the Candidate" read as the invitee and the hardcoded values read from their preferences.
- [ ] The same run shows the owner's results unchanged and no cross-Candidate data in either Candidate's dashboard, emails or API responses.
- [ ] Job Sources: the owner's approved employer list becomes the shared catalog. Each Candidate enables or disables catalog boards and verified remote boards for themselves (default all enabled). Only the Operator adds or removes catalog boards, each verified for permitted use as in EPIC-0001. Pasted links stay per Candidate.

### Assumptions

Owner decisions (2026-10-20)

- Eve becomes multi-Candidate with full isolation of each Candidate's data.
- Access is invite-only. The Operator approves Google accounts; nobody else can sign in. `CANDIDATE_GOOGLE_SUB` is replaced.
- Job Preferences are per Candidate and editable, replacing hardcoded values. The owner's current values become their migrated preferences with no behaviour change.
- "Everything works" means an invitee can complete every EPIC-0001 flow under their own preferences.

PM decisions (this PRD; the owner can overturn any of them)

- The owner is both the Operator and a Candidate. There is one Operator.
- Seats default to 5 and can be set up to 10. Five seats fits the USD 50 default ceiling at about USD 5 per Candidate plus hosting. Ten is the most one VPS running one submission browser at a time should serve.
- Invites expire after 14 days. Eve sends no invite email; the Operator shares the URL. This avoids building a second email template and keeps the Operator's Sent folder free of invitation content.
- A first sign-in must match the invite by verified email. After that, the Google `sub` decides access, as ADR 0007 does today.
- Onboarding order puts consent first, AI approval before the resume (drafting needs it), and Job Preferences before the resume so the Candidate states what they want before Eve reads their history. Steps 5 to 7 can finish later because the Activation Gate already blocks automation until they are done.
- The Operator sees account metadata and counts, never career data, in the dashboard and API. Host-level access is disclosed honestly rather than claimed impossible.
- Invitee emails carry no company or role, because Gmail SMTP keeps a copy in the Operator's Sent folder. The Operator's own emails stay detailed because it is their own mailbox.
- The 400 emails per 24 hours limit sits under Gmail's documented consumer sending limit of 500 recipients per day (support.google.com/a/answer/166852 covers Workspace; consumer limits are lower and less formally documented, so Architect should confirm). Five Candidates at about 10 emails a day each is about 50.
- Spend uses a global ceiling (default USD 50) and per-Candidate ceilings (default USD 5). Shared costs count only against the global ceiling. Months are UTC calendar months for all ceilings.
- Each Candidate approves the AI provider terms themselves. One terms record, kept by the Operator, is the thing they approve. Changing it makes everyone re-approve.
- Posting fact extraction is shared because it reads only the posting. This keeps AI cost per posting constant as Candidates are added.
- Discovery fetches once a day at 07:00 UTC (8 a.m. WAT, unchanged for the owner) and evaluates every Candidate after it. Caps and daily summaries follow each Candidate's own time zone.
- Role families, home countries and excluded industries come from fixed catalogs, because Eligibility rules run in backend code and each entry needs keyword or place lists. Backend and mobile are new families; the classifier must recognise them.
- Seniority and employment type are new rules. With all values accepted they are not applicable and add no label, which keeps the owner's results identical.
- The document emphasis rule in CONTEXT.md is owner-specific, so it becomes an optional per-Candidate preference, migrated with the owner's three themes.
- The 70% Match threshold stays one backend setting for all Candidates.
- Export and deletion are in the MVP because invitees hand over a resume and personal answers to someone else's server. Leaving must be possible without asking the Operator.
- Revoking access keeps data until the Candidate or Operator deletes it. Automatic deletion is in the Future backlog.
- Invitees are software engineers. The shared employer catalog leans frontend; backend and mobile invitees may see fewer employer-board postings until the Operator adds boards.
- EPIC-0001 slices 5 to 7 are not built (Application states stop at `documents_*` in `apps/api/src/db/schema.ts`). This PRD assumes they are built Candidate-scoped from the start, after this epic's tenancy and preferences work lands (see Open question 1).

### Open questions

1. **Build order: does this epic's tenancy, auth and preferences work go before EPIC-0001 slices 5 to 7?** Recommended: yes. Slice order becomes EPIC-0002 tenancy and migration, EPIC-0002 invites and onboarding, EPIC-0002 Job Preferences in rules, then EPIC-0001 slices 5, 6, 7 built per Candidate, then the EPIC-0002 end-to-end check (AC 13). The alternative builds slices 5 to 7 single-user and retrofits them. This changes the build order agreed in CONTEXT.md. **Blocking** for the engineering plan.
2. **What global monthly ceiling and seat count will the owner pay for?** Defaults are USD 50 and 5 seats. If the owner wants 10 seats, USD 50 leaves about USD 3.50 per Candidate after hosting, which may not cover document generation and form filling. **Non-blocking** for build, **blocking** before inviting more than 4 people.
3. **Does the owner accept being responsible for invitees' personal data?** Holding other people's resumes and answers on the owner's server may make the owner a data controller under the Nigeria Data Protection Act 2023 and under the law of each invitee's country. The PRD discloses facts in onboarding but gives no legal advice. **Non-blocking** for build, **blocking** before the first real invite.
4. **Are minimal invitee emails acceptable, or does the owner want invitees to opt in to detailed emails now?** The PRD ships minimal emails and puts detailed opt-in in the Future backlog. **Non-blocking.**

### Proposed CONTEXT.md changes

Proposed only. Apply after the owner approves this PRD.

**Header.** Replace "finds remote and relocation software jobs for one candidate" with "finds remote and relocation software jobs for each invited Candidate". Add "Extended to invite-only multi-Candidate use on 2026-10-20 (EPIC-0002 `prd.md`)."

**Language: change**

- **Candidate**: "A person Eve works for, admitted by invite. Each Candidate's data is isolated from every other Candidate and from the Operator." _Avoid_: User, applicant, account, tenant.
- **Role Preference**: "A Candidate's ranking of role families into tiers 1 to 3, or excluded. The Operator's migrated ranking is frontend and hands-on technical lead first, then fullstack and product engineering." _Avoid_: Role filter.
- **Eligibility**: replace "Whether the Candidate may be hired" with "Whether a Candidate may be hired for a Job Posting under their Job Preferences: location, sponsorship, pay, hours, industry, seniority and employment type."
- **Activation Gate**: keep the definition, add "Each Candidate passes their own." Change _Avoid_ to "trial". Onboarding is now its own term.

**Language: add**

- **Operator**: "The person who runs the installation. Invites and revokes Candidates, sets seats and spend ceilings, and sees account metadata only, never a Candidate's career data. The Operator is also a Candidate." _Avoid_: Admin, owner, superuser.
- **Invite**: "The Operator's approval for one email address to sign in once and become a Candidate. Expires after 14 days unless used or revoked." _Avoid_: Signup, registration.
- **Seat**: "One active Candidate or pending Invite, counted against the installation's limit." _Avoid_: License, slot.
- **Onboarding**: "The resumable setup wizard a new Candidate completes before Eve evaluates postings for them. It is not the Activation Gate." _Avoid_: Setup (when you mean the wizard), signup.
- **Job Preferences**: "A Candidate's settings that drive Eligibility, ranking and the daily cap: home country, time zone, latest work hour, work authorization, work arrangement, sponsorship need, excluded relocation countries, excluded industries, pay floor, preferred pay, role families and tiers, seniority, employment types, daily cap, and document emphasis themes." _Avoid_: Filters, profile, settings (when you mean these).
- **Global Spend Ceiling** and **Candidate Spend Ceiling**: "The monthly limits on paid automation for the whole installation and for one Candidate. The global one always wins." _Avoid_: Budget, quota.

**Agreed rules: change**

- Scope and authority: replace "One Candidate, based in Nigeria. Not a multi-user product." with "Invite-only, multiple Candidates, each isolated. The Operator sees no Candidate's career data in the dashboard or API." Replace "A global pause control stops all automation" with "Each Candidate has a pause for their own automation. The Operator's global pause stops everyone's." Replace the build order line with the order decided in Open question 1.
- Roles and matching: "Rank all eligible roles by Role Preference. Do not exclude fullstack or product engineering" becomes "Rank eligible roles by the Candidate's Role Preference. Families the Candidate excludes are skipped." The emphasis bullet becomes "Emphasize the Candidate's document emphasis themes where the Career Profile supports them."
- Eligibility: rewrite each Nigeria-specific bullet against Job Preferences: home country instead of Nigeria; the Candidate's excluded relocation countries; the Candidate's excluded industries; the Candidate's latest work hour and time zone instead of 11 p.m. WAT; accepted employment types; sponsorship disclosed according to the Candidate's sponsorship need and destination. Add the seniority rule. Record the Operator's migrated values once, under a heading "Operator's migrated Job Preferences", so the current numbers stay findable.
- Pay: "Application floor: USD 2,000 per month" and "Preferred pay: USD 5,000 per month net" become "the Candidate's pay floor (gross) and preferred pay (net), in their chosen currency". Keep the conversion rules.
- Applications: "At most five automatic submissions per WAT calendar day" becomes "At most the Candidate's daily cap (1 to 5) per calendar day in their time zone." "A posting refused by the daily cap carries to the next WAT day" becomes "the Candidate's next day". "Sponsorship does not apply to remote-from-Nigeria postings" becomes "remote-from-home-country postings". Duplicate and same-company rules are per Candidate.
- Discovery and schedule: "Discovery runs daily at 8 a.m. WAT" becomes "One shared fetch runs daily at 07:00 UTC; each Candidate's postings are evaluated after it." Add "Posting facts are extracted once per posting and shared; everything after is per Candidate." Employer boards: "The owner's approved list is the shared catalog. Candidates choose boards from it; only the Operator adds boards."
- Dashboard and email: "Notification emails go through Gmail SMTP from the Candidate's own Gmail account" becomes "from the Operator's Gmail account, to each Candidate's verified Google email. Emails to Candidates other than the Operator name no company, role or requisition."
- Data and cost: "An AI provider receives career data only after the Candidate approves" becomes "only after that Candidate approves the Operator's current terms record". "Operating cost ceiling: USD 50 per month" becomes "Global Spend Ceiling, default USD 50 per month, plus a Candidate Spend Ceiling, default USD 5." Add "A Candidate can export their data and delete their account; deleted data leaves backups within 30 days."
- The 2026-10-18 rule "A raised monthly ceiling is at most USD 100.00" applies to the Global Spend Ceiling and is set by the Operator.

**Open setup inputs.** Retitle "Per-Candidate setup inputs (Onboarding)" and add consent, Job Preferences and AI terms approval. Move Hetzner, Gmail app password, Anthropic key and the starter employer catalog into a new "Operator setup inputs" list.

### Blockers

None for the Gherkin Spec Writer, Architect or Designer. Open question 1 must be answered before the Backend Engineer plans slices, and it needs an owner decision, not another agent. ADR 0007 needs superseding and ADRs 0004 and 0006 need amending for multi-Candidate auth, storage and spend; that is the Architect's normal output for this epic, not a blocker.

### TL;DR for downstream agents

EPIC-0002 turns Eve from a single-Candidate assistant into an invite-only, multi-Candidate installation on the same VPS, with each Candidate's data isolated. The owner becomes the Operator and a Candidate: a migration assigns all existing rows to them, converts their hardcoded values (Nigeria, the five excluded countries, the four industries, USD 2,000 gross floor, 23:00 Africa/Lagos, frontend-first tiers, cap 5) into Job Preferences, and must reproduce their verdicts exactly on a 30-posting regression set. The Operator invites Google emails (14-day expiry, 5 seats by default, up to 10), revokes access, sets a global spend ceiling (USD 50) and per-Candidate ceilings (USD 5), and sees metadata and counts only, never career data. An invitee signs in with Google, completes a resumable 7-step Onboarding (consent, AI terms approval, Job Preferences, resume and Career Profile, answers, existing applications, Job Sources), then gets every EPIC-0001 flow under their own preferences, own Activation Gate, own cap in their own time zone, and minimal notification emails sent through the Operator's Gmail. Rules read Job Preferences instead of constants, posting fact extraction is shared, and everything after it is per Candidate, with cross-Candidate 404 tests on every endpoint and job. Recommended build order puts tenancy, invites, Onboarding and preferences before EPIC-0001 slices 5 to 7 (Open question 1, blocking for slice planning).
