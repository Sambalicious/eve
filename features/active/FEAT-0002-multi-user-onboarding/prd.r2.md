### Problem statement

Eve works for exactly one person. The Google account is bound through `CANDIDATE_GOOGLE_SUB`, every settings table is a singleton row, and the Eligibility rules hardcode that person's life: Nigeria in regular expressions, five excluded relocation countries in a constant, a USD 2,000 floor in `pay.ts`, a frontend-first Role Preference in `ranking.ts`. A few people who saw the demo want the same thing for their own job search. Today the only way to give it to them is a separate server and a code fork per person, which nobody will maintain. The owner wants to invite a small number of people onto the existing installation. Each of them must get their own Career Profile, Approved Answers, Job Preferences, Applications, caps and Activation Gate, with nothing leaking between them and nothing changing for the owner. (r2) This matters now because single-Candidate code keeps growing. EPIC-0001 slice 5 (Submission and the Activation Gate) is merged into `main` with singleton tables (`activation_state`, `submission_day`) and a cap of 5 per WAT day in code. Slice 6 (Notification emails) is built the same way: one Gmail sender, one `NOTIFY_TO` address, one daily summary at 21:00 WAT. Slice 7 (Cost ceiling and pauses) is not built. Every further single-Candidate slice adds tables, jobs and rules that must later carry a Candidate ID, so the owner has stopped building single-Candidate code after slice 6. EPIC-0002 converts slices 5 and 6 to per-Candidate behaviour and builds slice 7 per Candidate once.

### Goals

- An invited person signs in with Google, finishes onboarding in one or more sittings, and reaches the same EPIC-0001 flows as the owner: resume upload, Career Profile, Approved Answers, discovery, Eligibility and Match under their own Job Preferences, Tailored Documents, Activation Gate, submission and notification emails.
- No Candidate can read, change or infer another Candidate's data through the dashboard, the API, worker jobs, stored files or emails. Automated cross-Candidate tests cover every endpoint and job.
- The owner's behaviour does not change. After migration, a fixed regression set of postings gives the owner the same Eligibility verdicts, Unverified labels, Match results and ranking as before, and the EPIC-0001 test suite passes against the migrated owner. (r2) The owner's built submission and notification state also carries over unchanged: Activation Gate, today's cap count, every Application's submission state and evidence, the notification outbox, the Gmail sender settings and the daily summary switch.
- Spend stays bounded. A per-Candidate monthly ceiling pauses one Candidate's paid automation, and a global monthly ceiling pauses everyone's before the server-wide total is crossed.
- The owner runs the installation as Operator: invites, revokes, sets ceilings and seats, and sees account metadata only, never another Candidate's career data.

### Non-goals

- Self-service sign-up, a waitlist, payments, billing or plans. Access is by Operator invite only.
- Operator access to another Candidate's career data, including an impersonation or "view as" mode.
- Per-Candidate email senders, custom domains or a transactional email service. All notifications go through the Operator's Gmail SMTP, as in EPIC-0001.
- (r2) Changing what EPIC-0001 slices 5 and 6 do for the Operator. Converting them scopes their tables, jobs and limits to a Candidate. The Operator's submissions, Activation Gate, cap, email content and daily summary behave as built.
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

**Treat explicit worldwide wording as met** (r1)
- What it is: read "worldwide", "anywhere in the world", "global" and "work from anywhere" as a region covering every country, so such a remote posting is met for location instead of Unverified.
- Why it was deferred: it changes the owner's EPIC-0001 verdicts, and this epic promises no behaviour change for the existing Candidate (AC 1.4).
- Why it's worth picking up: these postings are usually open to every country, and the Unverified label adds noise for every Candidate.
- Rough prerequisite: an owner decision, and updated regression fixtures and EPIC-0001 Gherkin (`eligibility.feature` line 54).

**Per-Candidate daily summary switch** (r2)
- What it is: let each Candidate turn their own daily summary email on or off in Settings.
- Why it was deferred: slice 6 built one installation-wide switch, `NOTIFY_DAILY_SUMMARY_ENABLED` in the server environment, off by default. A per-Candidate switch needs a new setting, API field and screen.
- Why it's worth picking up: an invitee who checks the dashboard daily may not want the email, and another may want it while the Operator does not.
- Rough prerequisite: slice F's per-Candidate daily summary.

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
- [ ] (r2) The tenancy migration (the next free number after `0009-notification-sender`, expected `0010`) creates one Candidate record for the existing owner, bound to the Google `sub` currently in `CANDIDATE_GOOGLE_SUB`, with the Operator role. Every existing row is assigned to that Candidate: resume uploads, Career Profile versions, Approved Answers, salary answers, preferred pay, contact details, settings, AI provider approval, job postings, Eligibility results, Match evidence, Applications, Tailored Documents, AI calls, sessions, and the slice 5 and slice 6 tables (`existing_application`, `activation_state`, `submission_day`, `submission_event`, `application_form_read`, `notification_outbox`). The pause flags in `control_state` become the installation's global pause and global cost pause. `notification_sender_state` stays installation-wide, because there is one sender.
- [ ] (r2) The owner's slice 5 state is unchanged after migration. Their Activation Gate keeps its `gate_passed_at`, `existing_applications_completed_at` and `automatic_enabled` values. Every Application keeps its submission state, submission kind, attempt number, evidence, Blocked reason and detail, sample state, same-company approval, cover letter status, and submitted and queued WAT days. Existing applications keep their normalised URLs and still block duplicates. Today's automatic count for the owner is the same number before and after, so the cap of 5 per WAT day is neither reset nor double-counted.
- [ ] (r2) The owner's slice 6 state is unchanged after migration. Every outbox row keeps its kind, status, attempts, next attempt time and last error, so pending emails are sent once, retries continue on their schedule, and `sent`, `failed` and `skipped` rows are not resent. A daily summary row already written for a WAT day still blocks a second summary for that day. The Gmail sender keeps reading `GMAIL_SMTP_USER` and `GMAIL_SMTP_APP_PASSWORD` from the server environment, and `NOTIFY_DAILY_SUMMARY_ENABLED` keeps its meaning (AC 11).
- [ ] (r2) The Operator's notification address stays `NOTIFY_TO` from the worker's environment, read as slice 6 reads it today, so the owner's emails keep going where they go now. If `NOTIFY_TO` is empty, the Operator's address is their verified Google email captured at their first sign-in after migration. Until that address exists, the Operator's emails wait as pending, as slice 6 rows wait today when the sender is not configured. `NOTIFY_TO` never addresses an email to any other Candidate.
- [ ] (r2) The owner's account email (used for invite duplicate checks and the console) is the verified email in the ID token at their first sign-in after migration. Sessions today store only the Google `sub`, so the migration cannot read it. Until that sign-in, the console shows "not recorded yet" for the Operator's email.
- [ ] The owner's Job Preferences are created from current values: home country Nigeria; time zone Africa/Lagos; latest work hour 23:00; no work authorization outside Nigeria; remote and relocation both accepted; sponsorship needed for relocation; excluded relocation countries Oman, Turkey, Jordan, Lebanon, Thailand; excluded industries adult content, video games and gaming platforms, gambling, betting; pay floor USD 2,000 per month gross; preferred pay USD 5,000 per month net; role families frontend and hands-on technical lead in tier 1, fullstack and product engineering in tier 2, backend, mobile, people management and other in tier 3; all seniority levels accepted; employment types direct, employer of record and contract accepted; daily cap 5; document emphasis themes "building projects from scratch to production", "accelerating team delivery", "mentoring developers".
- [ ] (r2) Three of those values are editable in the built code, so the migration reads them instead of assuming defaults. Time zone and latest work hour come from `evaluation_setting.hours_time_zone` and `hours_cutoff` (editable today through the eligibility settings endpoint). Work authorization comes from `candidate_setting.work_authorization`, which the slice 5 classifier reads as free text. If `hours_cutoff` is `00:00`, or `work_authorization` is not one of the texts the classifier accepts as Nigeria only ("", "none outside Nigeria", "Nigeria", "Nigeria only", "only Nigeria", case and final full stop ignored), the migration stops before any change and names the setting. The owner corrects it in the dashboard and runs the migration again. Silent conversion would change the owner's verdicts or form answers.
- [ ] (r2) The owner's onboarding is marked complete. The owner never sees the onboarding wizard. Their AI provider approval, employer list approval state (approved or not), Career Profile versions and Activation Gate state carry over.
- [ ] (r2) A regression set of at least 30 fixture postings, covering every Eligibility rule outcome in EPIC-0001 AC 4, gives the migrated owner the same verdicts, Unverified labels, Match results and ranking order as the pre-migration code. A second regression set of form-question labels, covering every outcome of the slice 5 work-authorization and sponsorship classifier (`classifyWorkQuestion` in `apps/api/src/submission/answer-assignment.ts`: authorized, not authorized, sponsorship, unclear, not a work question), gives the owner the same answers before and after. The EPIC-0001 test suite passes against the migrated owner, including the slice 5 and slice 6 unit and integration suites.
- [ ] After migration, `CANDIDATE_GOOGLE_SUB` is no longer read at runtime. Boot fails with a message naming the key if it is still set after the migration ran, so a stale value cannot silently re-bind access.
- [ ] A host-shell command re-binds the Operator's Google `sub` (replacing the ADR 0007 recovery). It cannot run from the dashboard or API.
- [ ] Stored resumes and documents move to per-Candidate storage locations. Every existing file is still readable by the owner after migration, and its SHA-256 is unchanged.
- [ ] (r2) Slice 5 submission evidence files (the page snapshot and screenshot named in `submission_event` rows `evidence_*`) are Candidate data. The evidence names in `submission_event` belong to the owner after migration. What happens to the files themselves follows the owner's decision on evidence-file storage (Open question 5).
- [ ] The migration runs in one transaction for database rows. If it fails, the database is unchanged and the api and worker refuse to start.
- [ ] (r2) A migration test seeds a database at schema `0009` with rows in every slice 5 and slice 6 table, including an Application in each submission state, a passed and an unpassed Activation Gate (two seeds), outbox rows in every status, and a daily summary row. After migration, every row has the owner's Candidate ID, every value listed in the r2 bullets above is unchanged, and the counts per table are equal.

**2. Invites and sign-in**
- [ ] The Operator can create an invite for one email address. The address is stored lower-cased and trimmed. Creating an invite for an address that already has an active invite or an active Candidate is refused with a message saying which.
- [ ] (r1, G3) Invite matching compares the lower-cased, trimmed address exactly. Gmail dot and "+tag" variants are different addresses: an invite for `ada.obi@gmail.com` does not admit `adaobi@gmail.com` or `ada.obi+jobs@gmail.com`.
- [ ] An invite expires 14 days after creation. The Operator can revoke a pending invite and re-invite an expired or revoked address.
- [ ] (r1, G2) An invite is expired from the exact instant 14 × 24 hours after creation. A sign-in at that instant or later is refused as "invite expired".
- [ ] (r1, D2: owner confirmed 5 seats, maximum 10) Seats count active Candidates plus pending invites, including the Operator. A revoked, undeleted Candidate does not hold a seat; restoring them (D3) needs a free seat like any invite. The default limit is 5. The Operator can set it between 1 and 10. Creating an invite at the limit is refused. Lowering the limit below current use is refused.
- [ ] Sign-in stays Google OIDC with PKCE and `openid email` (ADR 0007). A first sign-in is accepted only when the ID token's email is verified and matches a pending, unexpired invite. Acceptance creates the Candidate, binds the Google `sub`, and consumes the invite.
- [ ] After first sign-in, access is decided by the bound `sub` only. A later change of the Google account's email does not affect access. A different Google account with the same email cannot sign in.
- [ ] (r1, D3) Re-inviting a revoked Candidate whose data was not deleted restores that account. When the invite is accepted by the same Google `sub`, it binds back to the existing Candidate with all data, Job Preferences and approvals intact, and the account becomes active again. Queued work stays paused until the Candidate or Operator lifts the pauses (AC 10). If a different Google account accepts the invite, sign-in is refused as "email mismatch" and the invite stays pending. A deleted Candidate's email gets a new, empty Candidate (AC 12).
- [ ] (r1, D4) Any other sign-in is refused with a specific reason: "not invited", "invite expired", "email mismatch", "revoked" or "unverified email". The page shows the email only when Google says it is verified, so the "unverified email" message never shows it. Exact copy is in the design spec. Refusals are logged with the reason and without tokens.
- [ ] Eve sends no invite email in the MVP. The Operator shares the dashboard URL themselves. The console shows the exact URL to share.
- [ ] Revoking an active Candidate's access ends all their sessions within 1 minute, stops their automation within 1 minute, and refuses their next sign-in. Their data stays until deleted (AC 12). The Operator cannot revoke their own access.
- [ ] (r1, G5, A1) After revocation no new AI request, document generation or submission starts for that Candidate. AI requests already running finish and their results are stored. A submission already past its submit click follows EPIC-0001 boot-recovery rules. Queued postings stay queued and are never submitted while revoked. Restoring the account (D3) does not submit them until pauses are lifted.
- [ ] (r1) Queued, unsent emails for a revoked Candidate are discarded. Emails for events after restoration are sent normally.

**3. Onboarding wizard**
- [ ] A new Candidate's first sign-in opens the onboarding wizard. Its steps, in order: (1) Welcome and consent; (2) AI provider approval; (3) Job Preferences; (4) Resume upload and Career Profile approval; (5) Contact details, salary policy and Approved Answers; (6) Existing applications; (7) Job Sources.
- [ ] Step 1 shows, in plain language, before any data is entered: what Eve does; that the Operator can see account metadata (email, sign-in dates, onboarding step, Activation Gate state, spend, counts) but no career data in the dashboard; that the Operator administers the server and could technically access stored data from the host; that notification emails are sent from the Operator's Gmail and a copy stays in the Operator's Sent folder; that AI calls run under the Operator's Anthropic account; that deleted data remains in server backups for up to 30 days. The Candidate must accept to continue. Acceptance is stored with a timestamp and the text version. (r1, D6) The consent text states that the Operator is the data controller for data stored on the installation and administers the server.
- [ ] (r1, W2) When the Operator publishes a new consent text version, each Candidate other than the Operator must accept it at their next sign-in before reaching any other page. Until they accept, their automation pauses (a "consent" pause, AC 10) and resumes on acceptance. Declining leaves them signed in with only export, deletion and sign-out available.
- [ ] Each step saves to the server when the Candidate completes it. Signing out, closing the browser or losing the connection loses at most the step in progress. The next sign-in resumes at the first incomplete step.
- [ ] (r1, W1) Steps 1 to 4 are required and cannot be skipped: the next step opens only when the previous one is complete. Steps 5, 6 and 7 each have a "Do this later" action, which marks the step "skipped" and opens the next step. Skipping is the only way forward without completing a step. Completed and skipped steps can be revisited from the wizard's step list, and edits follow the normal rules for that data (for example, Career Profile edits create a new version).
- [ ] Step 4 is unavailable until step 2 is complete, because drafting uses the AI provider. EPIC-0001 resume rules apply unchanged: 20 PDF pages, 60,000 characters, first draft approved as drafted, no resume replacement.
- [ ] (r1, W3) If the Operator has recorded no AI terms, step 2 cannot be completed. It shows "Eve isn't ready for AI yet. Ask [Operator email] to finish setup." Steps 3 onward stay locked.
- [ ] (r1, W4) "No resume replacement" applies once a Career Profile version exists. An upload that was interrupted, refused (pages, length, unreadable file) or failed before a draft was produced does not count as the resume, and the Candidate can upload again. Once a draft exists, step 4 shows only the draft for approval.
- [ ] (r2) Step 6 is the slice 5 existing applications feature (`/v1/existing-applications`), scoped to the Candidate. Completing step 6 is the same action as the built "mark complete" (`existing_applications_completed_at`). Skipping step 6 leaves it unset, so that Candidate's Activation Gate stays unmet, as slice 5 requires today.
- [ ] (r1, W1) The wizard ends when step 7 is completed or skipped. The Candidate then lands on the dashboard, where the Activation Gate status lists what is still missing, including skipped steps. Skipped steps 5 to 7 can be finished from the dashboard at any time.
- [ ] Until the wizard ends, discovery does not evaluate postings for that Candidate and nothing is submitted. Pasted links are refused with a message pointing to the wizard.
- [ ] (r1, W1, W5) When the wizard ends, discovery starts evaluating postings for that Candidate, including when step 7 was skipped (all catalog boards are enabled by default, AC 13.3). Nothing is submitted automatically before their Activation Gate passes. A wizard that ends while a discovery run is in progress is first evaluated in the next run, or immediately for a link they paste.
- [ ] The wizard is usable at 360 px width and with keyboard only.

**4. Job Preferences**
- [ ] Each Candidate has exactly one Job Preferences record. The Candidate can view and edit it in the wizard and in Settings. Other Candidates and the Operator cannot read it.
- [ ] Home country is chosen from the supported country list. The MVP list contains at least Nigeria, Ghana, Kenya, South Africa, Egypt, and every country in the current relocation place list. Each supported country has names and major cities the location rules can match.
- [ ] (r1, E3) Time zone is an IANA time zone. Latest work hour is a time from 01:00 to 23:59, in whole minutes; 00:00 is refused with "Choose a time from 01:00 to 23:59". Both default from the home country (Nigeria: Africa/Lagos, 23:00). Work that ends exactly at the latest work hour passes the hours rule (P4-pref).
- [ ] Work authorization is a list of supported countries where the Candidate may work without sponsorship. The home country is always included and cannot be removed.
- [ ] (r1, P2-pref) Changing the home country adds the new home country to work authorization and keeps the old one, which the Candidate may then remove. It does not change the time zone or latest work hour; the form shows a note suggesting the Candidate check them. If the new home country is in the excluded relocation countries, it is removed from that list and the form says so.
- [ ] Work arrangement is remote only, relocation only, or both. At least one is required.
- [ ] Sponsorship need is yes or no for relocation to countries outside the work authorization list. Default yes.
- [ ] Excluded relocation countries are chosen from the supported list. The home country cannot be excluded.
- [ ] Excluded industries are chosen from a fixed catalog: adult content; video games and gaming platforms; gambling; betting; crypto and web3; weapons and defense; tobacco and vaping. Each catalog entry has a keyword floor in backend code, as `industry.ts` has today.
- [ ] (r1, P3-pref) Pay floor is an amount greater than zero with at most 2 decimals, a currency from the exchange-rate table, and a period of month or year, gross. The table today holds USD, EUR, GBP, CAD, AUD, CHF, SEK, NOK, DKK, PLN, CZK, INR, SGD, NZD, ZAR, JPY, BRL, MXN, ILS and TRY (`apps/api/src/discovery/fx-rates.ts`, ECB rates dated 2026-10-16). The choice list is whatever the table holds; NGN, KES, GHS, EGP, AED and SAR are recognised in postings but have no rate, so they cannot be chosen for the floor until a dated rate is added. Preferred pay is amount, currency and period, net, stored separately and never written into a gross-salary field.
- [ ] Role families come from a fixed catalog: frontend, hands-on technical lead, fullstack, product engineering, backend, mobile, people management, other. Each family is set to tier 1, tier 2, tier 3 or excluded. At least one family must be in a tier.
- [ ] Seniority levels come from: junior, mid, senior, staff, principal. At least one is required. Default all.
- [ ] Employment types come from: direct, employer of record, contract. At least one is required. Default all.
- [ ] Daily automatic submission cap is a whole number from 1 to 5. Default 5.
- [ ] Document emphasis themes are optional: up to 3 phrases of at most 60 characters each. They steer which Career Profile facts lead in Tailored Documents and never bypass the claim check.
- [ ] Invalid values are refused with a message naming the field (exact copy in the design spec). A preference change is stored with a timestamp. The previous values are kept for audit.
- [ ] (r1, P1-pref) Every save creates a new numbered preferences version. A save based on an older version than the current one is refused with "Your preferences changed in another tab. Reload to see the latest." Nothing is merged and no write is lost silently.
- [ ] (r1, P5-pref, E4) A change applies to the next evaluation. Each evaluation run reads one preferences version for a Candidate at its start and uses it for every posting in that run. Every Eligibility result, ranking and Application records the preferences version it used. Postings already queued but not yet submitted are re-checked against the current version before their next submission attempt. Applications already submitted keep the verdicts and version they were evaluated with.

**5. Eligibility, Match and ranking under Job Preferences**
- [ ] Every rule that hardcodes the owner's values (Nigeria in location rules, the five excluded countries, the four industries, the USD 2,000 floor, the 23:00 WAT cutoff, the role family tiers) reads the evaluated Candidate's Job Preferences instead. No Candidate-specific value remains in rule code.
- [ ] Location: a remote posting that explicitly excludes the Candidate's home country is violated. A remote posting restricted to regions that include the home country or a work-authorized country is met. One that does not address them is eligible and Unverified. Remote postings are violated when the Candidate accepts relocation only.
- [ ] (r1, E1) Region names are read from a fixed table in backend code. A region "includes" a country only if the table lists it. MVP regions and their ISO 3166-1 alpha-2 members:
  - Africa: all 54 African Union member states plus Western Sahara (EH); includes NG, GH, KE, ZA, EG.
  - EMEA: every country in Europe, Africa and Middle East below.
  - Europe: the 27 EU states (AT, BE, BG, HR, CY, CZ, DK, EE, FI, FR, DE, GR, HU, IE, IT, LV, LT, LU, MT, NL, PL, PT, RO, SK, SI, ES, SE) plus GB, NO, CH, IS, LI, UA, RS, BA, ME, MK, AL, MD, XK, TR.
  - EU / European Union: the 27 EU states only.
  - Middle East: AE, SA, QA, BH, KW, OM, JO, LB, IL, IQ, IR, SY, YE, PS, EG, TR.
  - North America: US, CA, MX. Americas and LATAM: US, CA, MX plus every Central American, Caribbean and South American state (LATAM excludes US and CA).
  - APAC / Asia-Pacific: every Asian state east of IR plus AU, NZ and Pacific island states. Asia: the same without AU, NZ and Pacific island states.
  - UK: GB. US / USA / United States: US.
  - A region name not in this table (for example "CET-friendly time zones", "Western Europe") is not read as a region; a posting limited only to it is Unverified for location.
  - (r1) Worldwide wording ("worldwide", "anywhere", "anywhere in the world", "global", "work from anywhere") is not a region. It leaves location Unverified, as in EPIC-0001 (`gherkin/eligibility.feature` line 54), so the owner's verdicts stay identical (AC 1.4).
- [ ] (r1, E1) Location with regions: a remote posting limited to regions or countries that include the home country or a work-authorized country is met. One limited to regions and countries that include none of them is violated. A posting that names an included region and also explicitly excludes the home country is violated (the explicit exclusion wins).
- [ ] (r1, E6) A remote posting that explicitly excludes a work-authorized country, but neither excludes nor names the home country, is eligible and Unverified for location. It is met if it explicitly includes the home country or another work-authorized country that it does not exclude.
- [ ] Relocation: a relocation posting to an excluded relocation country is violated. Relocation to a work-authorized country needs no sponsorship, and the sponsorship rule is not applicable. Relocation elsewhere follows EPIC-0001 sponsorship rules when sponsorship need is yes. When sponsorship need is no, the sponsorship rule is not applicable. Relocation postings are violated when the Candidate accepts remote only.
- [ ] Pay: a published range whose maximum, converted through USD to the floor's currency and period, reaches the floor is met. Below it is violated. Undisclosed pay is Unverified. Conversion rules from EPIC-0001 apply (hourly at 40 hours a week, the dated exchange-rate table).
- [ ] (r1, E2) Published pay in a currency with no rate in the exchange-rate table (for example NGN or KES today) cannot be compared. The pay rule is Unverified, never met or violated, and the Application shows "Unverified: pay (no exchange rate for NGN)". A test covers one such posting.
- [ ] (r1, E5) Relocation to the home country, or to any work-authorized country, makes the sponsorship rule not applicable. It adds no label and the form's sponsorship question is answered "no".
- [ ] Hours: required regular work ending after the latest work hour in the Candidate's time zone is violated. Unstated hours are Unverified.
- [ ] Industry: an employer whose business falls in any of the Candidate's excluded industries is violated, judged by the employer's business.
- [ ] Seniority: a posting whose title states a level outside the accepted levels is violated. A title with no level is Unverified. When all levels are accepted the rule is not applicable and adds no label.
- [ ] Employment type: a stated type outside the accepted types is violated. An unstated type is Unverified. When all types are accepted the rule is not applicable and adds no label.
- [ ] Role family: a posting classified into an excluded family is skipped with the reason "excluded role family". Ranking uses the Candidate's tiers, then Match coverage, then discovery time, as `rankPostings` does today. People management is never classified as hands-on technical lead.
- [ ] (r2) Location, authorization and sponsorship questions on forms are answered truthfully from the Candidate's Job Preferences. Sponsorship need is answered from the preference and the destination, not hardcoded "yes". This converts the built slice 5 classifier (`classifyWorkQuestion`), which today answers "Yes" to any sponsorship-only question, answers authorization only for Nigeria, and blocks as "unclear" whenever the work authorization setting names anything but Nigeria. After conversion it reads the Candidate's home country and work-authorized countries in place of Nigeria and its places, and the Candidate's sponsorship need in place of the fixed "Yes".
- [ ] (r2) The slice 5 safety limits on work questions stay for every Candidate: answers come only from the Greenhouse schema text or an exact custom Approved Answer, never from page text; negated, two-part, non-ASCII or tampered labels block; Lever, Ashby and unmatched Greenhouse work questions block for manual completion. A label the converted classifier cannot place against the Candidate's countries blocks as "unclear", as it does today. For the Operator, every label in the AC 1 classifier regression set gets the same answer as before.
- [ ] Match uses the evaluated Candidate's approved Career Profile only. The 70% threshold stays one backend setting shared by all Candidates.
- [ ] Posting facts extracted by the AI (arrangement, quotes, employer business, employment type) do not depend on any Candidate and are extracted once per posting and shared. Eligibility rules, Match, ranking and everything after run per Candidate.
- [ ] Changing one Candidate's preferences does not change another Candidate's verdicts. A test evaluates one posting for two Candidates with opposite preferences and gets opposite verdicts.

**6. Data isolation**
- [ ] Every row holding Candidate data carries the owning Candidate's ID, and every read and write is scoped to the Candidate in the session or job. This covers Career Profile, resume uploads, Approved Answers, salary answers, preferences, contact details, existing applications, Job Source selections, Eligibility results, Match evidence, Applications, Tailored Documents, Outcomes, AI calls, spend entries, pause state, Activation Gate state and onboarding progress. (r2) It also covers the built slice 5 and slice 6 records: submission state and evidence on each Application, submission events and evidence files, form reads, the per-day cap count, the automatic submission switch, and notification outbox rows.
- [ ] For every authenticated API endpoint, an automated test signed in as Candidate A requests Candidate B's resource by ID and gets 404 with no body revealing that the resource exists. A test fails the build if a new endpoint lacks this check.
- [ ] Every worker job carries a Candidate ID and loads only that Candidate's data. A test runs discovery, document generation and submission for two Candidates at once and asserts no cross-Candidate reads or writes.
- [ ] Stored files live under per-Candidate locations. A request for another Candidate's file by name, ID or path returns 404.
- [ ] (r2) The duplicate requisition rule, the same-company review, the daily cap and the Activation Gate are per Candidate. These four exist today as single-Candidate code (slice 5); slice E converts them. Two Candidates may each apply to the same requisition once. An existing application recorded by Candidate A does not block Candidate B.
- [ ] (r2) Until a slice converts a built single-Candidate path, that path serves the Operator only and fails closed for every other Candidate. No submission, sample or notification runs for another Candidate on unconverted code. Such work is refused or waits, and the dashboard says why.
- [ ] Prompts sent to the AI provider contain at most one Candidate's data. A test asserts that a call made for Candidate A contains no fact, answer or preference of Candidate B.
- [ ] Logs and error reports contain Candidate IDs, never career data, answers, document text or posting analysis tied to a Candidate.

**7. Operator console and privacy**
- [ ] The Operator console is a separate dashboard area visible only to the Operator role. Other Candidates get 404 on its routes and API.
- [ ] For each Candidate and pending invite, the console shows: email, invite state and dates, Candidate state (active, revoked), last sign-in date, onboarding step reached, Activation Gate passed (yes or no, date), Candidate pause and cost pause state, month-to-date spend against their ceiling, and this month's counts of Confirmed Submissions, Uncertain Submissions and Blocked Applications.
- [ ] The console shows no Career Profile, resume, Approved Answer, preference value, contact detail, posting, company name, role title, document or Outcome of any Candidate. API responses for console routes contain none of these fields; a test asserts the response schema.
- [ ] The Operator can: create and revoke invites; revoke a Candidate's access; set seats; set each Candidate's monthly ceiling; set the global monthly ceiling within AC 9; pause and unpause any Candidate's automation; use the global pause; delete a revoked Candidate's data (AC 12); manage the shared Job Source catalog; record the AI provider terms (AC 8).
- [ ] Every Operator action is written to an audit log with the action, target Candidate ID, time and old and new values (values limited to the fields above). The Operator can read the log. Candidates can read audit entries about themselves.
- [ ] The Operator's own Candidate data appears in their normal dashboard, exactly as for any other Candidate.
- [ ] (r2) "Activation Gate passed" shows each Candidate's real gate state from the first console release, because slice 5 is built and slice A carries the owner's gate state over. This replaces r1 decision O4.
- [ ] (r1, D6, O3) The Privacy page states the same facts as onboarding step 1, including that the Operator is the data controller, administers the server and could reach stored data from the host. It is public (no sign-in) so an invitee can read it before accepting, and it shows the current consent text version.

**8. AI provider approval per Candidate**
- [ ] The Operator records the provider terms once: provider (Anthropic), date checked, training line, retention line and what is sent. This replaces the EPIC-0001 singleton approval as the shared terms record. The API key stays in the server environment only (ADR 0006 amendment).
- [ ] No career data of a Candidate goes to the provider until that Candidate approves the current terms record in onboarding step 2 or in Settings. The approval is stored per Candidate with the terms record's version.
- [ ] With no approval for a Candidate, a test counts zero outbound provider requests containing that Candidate's data, with the key set and other Candidates approved.
- [ ] When the Operator changes the terms record, every Candidate's approval lapses. Paid AI work for a Candidate stops until they approve the new version, and they see a banner asking them to review it.
- [ ] Shared posting fact extraction contains no Candidate data and runs under the Operator's approval of the terms record.

**9. Spend ceilings**
- [ ] (r2, D9) This section is EPIC-0001 slice 7 (Cost ceiling and pauses), built once, per Candidate, in slice D. It is never built single-Candidate first. Until slice D lands, spend is metered (`ai_call` rows) but not capped, so the employer-list approval and the live 8 a.m. discovery job stay off (SEC-306). Pasted links, Activation Gate samples and the 09:00 WAT submission run keep working as they do today; the submission run still refuses until the gate passes and automatic submission is on.
- [ ] (r1, D5) Spend months start at 00:00 UTC on the 1st for every Candidate, including the Operator. Cost pauses (per-Candidate and global) lift at that instant. A Candidate's time zone has no effect on spend months.
- [ ] Spend is tracked per UTC calendar month in two kinds of entry: per-Candidate (resume drafting, Match, Tailored Documents, form filling, submission browser time) and shared (hosting, board fetching, shared posting extraction, email).
- [ ] The global monthly ceiling defaults to USD 50.00 and covers all entries. The Operator can raise it for the current month only, up to USD 100.00, as EPIC-0001 allows. Before any paid action whose estimated cost would push the month's total above the global ceiling, all paid automation pauses for every Candidate, and the Operator and every affected Candidate are emailed.
- [ ] Each Candidate has a monthly ceiling, default USD 5.00, settable by the Operator from USD 0.00 up to the global ceiling. Before a per-Candidate paid action whose estimated cost would push that Candidate's month above their ceiling, that Candidate's paid automation pauses and they are emailed. Other Candidates are unaffected.
- [ ] The sum of per-Candidate ceilings may exceed the global ceiling. The global ceiling always wins.
- [ ] A Candidate cannot raise their own ceiling. Their pause message tells them it resumes on the 1st of next month (UTC) or when the Operator raises it.
- [ ] During any cost pause, pasted links are saved but not evaluated, as in EPIC-0001.
- [ ] Ceiling checks and reservations are Postgres transactions. A test running paid actions for several Candidates at once never ends above either ceiling by more than one action's estimate error.

**10. Pauses, caps and the Activation Gate per Candidate**
- [ ] (r2) Built today: slice 5 has one Activation Gate (`activation_state`), one automatic submission switch, one cap of 5 per WAT day (`DAILY_CAP`, `submission_day`), one 09:00 WAT submission run that ranks every queued Application, and one browser at a time (`BrowserMutex`). The pause flags `global_paused` and `cost_paused` in `control_state` are checked but have no dashboard control yet. Slice D builds the pause controls, per Candidate. Slice E converts the rest of this section from the built code.
- [ ] (r2) Each Candidate has their own pause control, which stops their discovery evaluation, document generation and submission within 1 minute. The Operator's global pause stops all Candidates' automation within 1 minute. Both are new in slice D. Every point where slice 5 checks the pause flags today (before the claim, after every browser call before the submit click, in the form agent, before sample approval) checks the Candidate's pauses and the global pause.
- [ ] (r2) The daily cap counts automatic submissions per calendar day in the Candidate's time zone, up to their cap value. Lowering the cap below today's count stops further automatic submissions that day. All other EPIC-0001 cap rules apply per Candidate (Uncertain Submissions, carry-over, Manual Applications). For the Operator, with time zone Africa/Lagos and cap 5, this is the built WAT-day rule with the same counts and carry-over dates.
- [ ] (r2) Each Candidate has their own Activation Gate: their approved Career Profile, their existing applications marked complete, and five of their own approved samples. One Candidate passing the gate enables automatic submission for that Candidate only. Each Candidate has their own automatic submission switch (the built `PUT /v1/submission/automatic`, scoped to the session's Candidate). Passing the gate stays a one-time event per Candidate.
- [ ] (r2) The daily summary is built once per installation at 21:00 WAT. After conversion (slice F) each Candidate gets at most one daily summary per calendar day in their time zone, at 21:00 local time, covering that local day. For the Operator this is the built 21:00 WAT summary. The installation-wide switch `NOTIFY_DAILY_SUMMARY_ENABLED` turns every Candidate's daily summary on or off; it stays off by default. A per-Candidate switch is in the Future backlog.
- [ ] (r1, product intent for the Architect's P1 and P3) Fairness means no Candidate with queued work waits behind more than one submission from each other Candidate; round-robin between Candidates with queued work meets this. When a Candidate changes time zone mid-day, a submission keeps the cap day it was counted under, and later cap checks use the date in the new zone. The Architect decides the mechanism for both.
- [ ] (r2) Submissions from all Candidates share the server's browser capacity. Submissions run one at a time across the server, as `BrowserMutex` already enforces for automatic and sample submissions, ordered fairly between Candidates (a Candidate with queued work is not starved by another Candidate's queue). The built daily run ranks one queue; slice E replaces it with a dispatcher that ranks within each Candidate and alternates between Candidates. Boot recovery (in-flight attempts become Uncertain Submissions, never re-queued) applies to every Candidate's attempts.
- [ ] (r2, R2-4) A Candidate's automatic submissions for a local day start no earlier than 09:00 in their time zone, matching the built 09:00 WAT run for the Operator. Approved Activation Gate samples are submitted on approval, as built, subject to the fair ordering above.

**11. Notification emails per Candidate**
- [ ] (r2) Built today (slice 6): one Gmail SMTP sender configured only in the worker environment (`GMAIL_SMTP_USER`, `GMAIL_SMTP_APP_PASSWORD`, `NOTIFY_TO`, `PUBLIC_ORIGIN`); an outbox written in the same transaction as the Application change; a sender that runs every minute, retries a failed send after 1, 5, 15 and 60 minutes, gives up after 5 attempts, and marks a crash-interrupted send failed rather than resending it; E1 (Confirmed Submission), E2 (Blocked Application) and E3 (daily summary) content; Uncertain Submissions only in the daily summary; and `GET /v1/notifications/status` for the dashboard send-failure alert. Slice F converts this to per-Candidate behaviour and keeps every listed behaviour for every Candidate.
- [ ] (r2) All notifications go through the Operator's Gmail SMTP with the app password from the server environment, as built in slice 6. The app password is never stored, logged or shown. The worker records only whether the sender is configured.
- [ ] (r2, N4) Each invitee's notifications go only to the verified email captured at their first sign-in. No other address can be set in the MVP. The Operator's notifications go to `NOTIFY_TO` (AC 1). Neither the API nor the dashboard offers a recipient field.
- [ ] (r2) The Operator's own notifications keep the built slice 6 content (E1, E2, E3), unchanged: company, role, requisition ID, evidence, links to the Application, documents and answers. A snapshot test renders the Operator's E1, E2 and E3 before and after conversion and compares them.
- [ ] (r2) Each Candidate's outbox rows, retries, failures and send status are their own. `GET /v1/notifications/status` returns the session's Candidate's pending count and latest failure only. Whether the sender is configured is the same for everyone. The dashboard alert for an invitee says the email could not be sent and names no Gmail account; exact copy is in the design spec.
- [ ] Invitee notifications contain no company name, role title, requisition ID, Career Profile content, answer or document. Each says what happened ("1 Confirmed Submission", "1 Blocked Application: missing Approved Answer", the daily summary's counts by reason) and links to the authenticated dashboard page.
- [ ] Every email to an invitee states that it was sent through the Operator's Gmail account.
- [ ] (r2) Invitee emails are new templates added beside the built E1 to E3; the built templates are not edited for invitees. Values the built templates fix for the Operator come from the invitee's own settings: times and dates in the invitee's time zone (the built templates print WAT), and "N of [their cap]" (the built templates print "of 5"). A cost-pause line for an invitee says the pause lifts on the 1st of next month (UTC) or when the Operator raises the ceiling (AC 9). The built line "or sooner if you raise this month's ceiling" is Operator-only.
- [ ] Links never carry tokens and require sign-in as the owning Candidate. Opening another Candidate's link while signed in returns 404.
- [ ] (r1, N1) The server sends at most 400 emails per rolling 24 hours, counted across all Candidates. Emails have four priority bands: (1) account and safety (deletion confirmation, cost-pause and global cost-pause notices, consent or AI-terms lapse); (2) Blocked Application; (3) Confirmed Submission; (4) daily summary. When the 24-hour count reaches 360, only bands 1 and 2 are sent. At 390, only band 1. At 400, nothing is sent until the count falls. A held email is not queued for later: it is dropped and recorded with its band, Candidate ID and time. (r2) The cap check happens before each send attempt, and the slice 6 retry schedule counts only attempts that reach Gmail. A retry refused by the cap is dropped, not retried. A dropped row is never resent, as slice 6 never resends a `failed` row. A send interrupted by a crash counts toward the 400, because it may have reached Gmail. Uncertain Submission rows stay `skipped` and count toward nothing. (r2) A manual global pause by the Operator sends no email to anyone; Candidates see it on the dashboard only.
- [ ] (r1, N1) Each Candidate's next daily summary that is sent opens with "N emails were not sent because the server's daily email limit was reached" and lists the dropped kinds with counts. The dashboard shows the same notice until the Candidate dismisses it, and every dropped event stays visible on the dashboard as normal (the Application, Blocked reason or Confirmed Submission is unaffected). The Operator console shows the rolling 24-hour count and the dropped count by band, without content. When the count passes 300, the Operator gets one band-1 alert email per day.
- [ ] A failed or dropped email never resubmits or changes an Application.

**12. Account deletion, data export and revocation**
- [ ] A Candidate other than the Operator can export their data as one ZIP: a JSON file of Career Profile versions, Approved Answers, salary answers, preferences, contact details, existing applications, Applications with Eligibility results, Match evidence and Outcomes, plus their resume and every Tailored Document file. The export is generated on request and available for 24 hours behind sign-in.
- [ ] A Candidate other than the Operator can delete their account after typing their email to confirm. Deletion removes every row and file they own, ends their sessions, stops their jobs, and frees the seat. Spend entries are kept with the Candidate ID replaced by "deleted" so monthly totals stay correct.
- [ ] (r1, X1) When deletion is requested, the backend copies the Candidate's notification address (the email captured at first sign-in) into a deletion job record holding only that address, the request time and a job ID. The job sends one band-1 confirmation to that address when deletion finishes, then erases the address from the job record. If the send fails, it retries for up to 24 hours, then erases the address anyway and logs the failure without it. No other Candidate data survives in the job record.
- [ ] Deletion completes within 1 hour, and the Candidate's email receives one confirmation. Deleted data remains in off-box backups until those backups age out (at most 30 days, ADR 0004). Onboarding step 1 and the Privacy page say so.
- [ ] (r1) When the Operator deletes a revoked Candidate's data, the Operator types that Candidate's email to confirm. The Candidate receives the same confirmation email (X1), which says the Operator deleted the account.
- [ ] (r1) Deletion removes the Candidate's minimal requisition records and queued emails. Audit entries about the Candidate are kept with the Candidate ID replaced by "deleted" and values limited to the console fields (AC 7.5), so the Operator's actions stay auditable. Spend entries are kept the same way.
- [ ] (r2) Export and deletion cover the built slice 5 and slice 6 data: each Application's submission state, evidence names and Blocked reason go in the export; deletion removes submission events, form reads, per-day cap counts and outbox rows. (r2) Whether evidence files go in the ZIP and how deletion removes them follows the owner's decision on evidence-file storage (Open question 5). Outbox rows are not exported.
- [ ] (r1) The export ZIP also holds Job Source selections, consent acceptances, AI terms approvals, onboarding progress, Activation Gate state, preferences versions and the audit entries about that Candidate, as one JSON file per area plus a `README.txt` naming each file.
- [ ] The Operator can delete a revoked Candidate's data through the same path. The Operator cannot delete an active Candidate's data without revoking first.
- [ ] Re-inviting a deleted Candidate's email creates a new, empty Candidate.
- [ ] The Operator cannot delete their own account from the dashboard.

**13. End-to-end flow for an invitee**
- [ ] On a test installation with the owner migrated and one invitee onboarded with preferences different from the owner's (for example home country Kenya, backend in tier 1, pay floor EUR 4,000 per month, remote only, cap 3), the invitee completes: invite acceptance, onboarding, resume upload, Career Profile approval, Approved Answers, existing applications, Job Source selection, discovery, Eligibility and Match under their preferences, Tailored Documents, five Activation Gate samples, automatic submission within their cap, and a notification email. Every EPIC-0001 acceptance criterion for slices 1 to 7 holds for the invitee with "the Candidate" read as the invitee and the hardcoded values read from their preferences. (r2) For slices 5 and 6 this means the converted code; for slice 7 it means slice D. Email content for the invitee follows AC 11, not EPIC-0001 AC 7.1.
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
- (r2) Current state, checked on 2026-10-21 against `main` at `fbe2b50` and branch `slice/06-notifications` at `f086dc9`:
  - EPIC-0001 slice 5 (Submission and the Activation Gate) is verified and merged into `main`: migrations `0006-submission`, `0007-submission-review`, `0008-submission-repair`, code in `apps/api/src/submission`, contract `packages/contracts/src/submission.ts`.
  - EPIC-0001 slice 6 (Notification emails) is built single-Candidate and in QA on `slice/06-notifications`: migration `0009-notification-sender`, code in `apps/api/src/notification` and `apps/api/src/worker/notification-jobs.ts`, contract `packages/contracts/src/notifications.ts`. This PRD assumes it merges as-is before slice A starts (D7). If it merges with changes, the PM rereads AC 1 and AC 11 before slice A.
  - EPIC-0001 slice 7 (Cost ceiling and pauses) is not built. `control_state.global_paused` and `cost_paused` exist and are checked, but nothing sets them from the dashboard.
  - The tenancy migration takes the next free number after `0009`, expected `0010`. r1 and `architecture.r1.md` call it `0006`; that number is taken.
- (r2) The daily summary for every Candidate goes out at 21:00 local time, matching the built 21:00 WAT job. r1 said "after that Candidate's evaluation and submissions finish"; slice 6 turned that into a fixed clock time because the design gave none, and a fixed local time is simpler to test and to explain to an invitee.
- (r2) The Operator's notification address stays `NOTIFY_TO`. The owner set it deliberately, and it may differ from their Google sign-in email. Invitees cannot set an address (N4).

### Decisions (r1)

Owner decisions, 2026-10-20 (binding):

- D1 (superseded by D7 to D9 on 2026-10-21, kept for history) Build order: EPIC-0002 groundwork (tenancy and migration, invites and Onboarding, Job Preferences in rules) goes first. EPIC-0001 slices then run in the order 7 (cost ceiling and pauses), 5 (Submission and the Activation Gate), 6 (notification emails), each built per Candidate. AC 13 runs after slice 6. This replaced the CONTEXT.md build order and closed r0 Open question 1.
- D2 Global ceiling USD 50 a month; 5 seats by default, maximum 10. Closes r0 Open question 2.
- D3 Re-inviting a revoked, undeleted Candidate restores the same account for the same Google `sub` (AC 2).
- D4 Sign-in refusals name the reason (AC 2).
- D5 Spend months and cost-pause resets use 00:00 UTC for everyone (AC 9).
- D6 The owner accepts data-controller responsibility (AC 3.2, AC 7.7). Launch checklist item, not a build blocker: get legal advice before the first real invite. Closes r0 Open question 3.

PM decisions on the non-blocking gaps (each either confirms the writers' assumption or changes it):

- N4 Confirmed. The notification address is the verified email captured at first sign-in, and it does not follow later Google email changes in the MVP. (r2) This applies to invitees. The Operator keeps `NOTIFY_TO` (AC 1, AC 11).
- DI1 Confirmed. A 404 for another Candidate's resource is identical to a missing resource in status, headers and body. Timing is Security's call.
- DI2 Left to the Architect. Product intent: the build fails when any authenticated route has no cross-Candidate test.
- DI3 Confirmed. A Candidate ID in a request body, query or path is never trusted for scoping; the session's Candidate always wins.
- O2 Changed to yes. Refused Operator actions (for example an invite over the seat limit, or lowering a ceiling below spend) are written to the audit log with the refusal reason.
- O4 (r2: obsolete) "Activation Gate passed" showed "no" until slice 5 existed. Slice 5 exists, so the console shows the real gate state (AC 7).
- O5 Confirmed. The console shows invite created, expires, accepted and revoked dates.
- O6 and P4 Decided. There are three pauses per Candidate: the Candidate's own pause, the Operator's pause on that Candidate, and the consent pause (AC 3). Each lifts only by its owner: the Candidate lifts their own; only the Operator lifts the Operator's; accepting the consent text lifts the consent pause. Automation runs only when none is set and neither the global pause nor a cost pause applies. The dashboard shows which pauses apply and who can lift each.
- A4 Accepted. The console's Candidate fields (AC 7.2) include AI terms approval state: approved for the current version, lapsed, or never approved.
- S2 Confirmed. When a raised global ceiling expires at month end, any Candidate ceiling above the new global ceiling is lowered to it, and the change is audited.
- S3 Confirmed. The Operator cannot set a Candidate ceiling, or the global ceiling, below that month's spend for it. The refusal names the current spend.
- S4 Confirmed. A Candidate sees their own month-to-date spend and ceiling only, never the global total or other Candidates' spend. A global cost pause tells them "Eve has reached its monthly limit" without the amount.
- P2 Confirmed. A paused Candidate still gets that day's daily summary once, stating which pauses apply. (r2) This holds while `NOTIFY_DAILY_SUMMARY_ENABLED` is on. With it off, no Candidate gets a daily summary, and the dashboard shows the pauses.
- P5 Confirmed. During a Candidate pause or Operator pause on a Candidate, pasted links follow EPIC-0001's global pause rule: evaluated and queued, submitted after the pauses lift. During any cost pause they are saved but not evaluated (AC 9, pasted links during a cost pause).
- A1 Confirmed (AC 2, AC 8). No new AI request starts after a Candidate's approval lapses or access is revoked; running requests finish.
- A2 Confirmed. Recording new terms is not the Operator's approval of them. The Operator approves the new version as a Candidate like everyone else, and shared posting extraction stops until they do.
- A3 Confirmed. Every terms record field is required and the "date checked" cannot be in the future.
- A5 Confirmed. Saving terms identical to the current record creates no new version and lapses no approval.
- AC 13.1 Accepted. The Gherkin writer adds a checklist that maps each EPIC-0001 acceptance criterion to an invitee scenario, so the end-to-end check is automated rather than one manual catch-all.

### Decisions (r2)

Owner decisions, 2026-10-21 (binding):

- D7 EPIC-0001 slice 6 (Notification emails) finishes and merges first as a single-Candidate feature. EPIC-0002 starts from the `main` that includes it.
- D8 The EPIC-0002 plan is revised (this r2, then the Architect, Designer and Gherkin r2 passes) before any EPIC-0002 implementation starts.
- D9 EPIC-0001 slice 7 (Cost ceiling and pauses) stays inside EPIC-0002 slice D and is built per Candidate once. It is not built single-Candidate first. Until slice D lands, spend is metered but uncapped, so the live 8 a.m. discovery job and the employer-list approval stay off (SEC-306).
- D1 is superseded. New order:
  1. A0 Golden capture: the owner's Eligibility, Match and ranking snapshot, plus the slice 5 work-question snapshot (AC 1).
  2. A Tenancy and migration, including the conversion of the slice 5 and slice 6 tables to carry a Candidate ID, with the Operator's state preserved (AC 1, AC 6).
  3. B Job Preferences in rules, including the slice 5 work-authorization and sponsorship answers (AC 4, AC 5).
  4. C Invites, Operator and Onboarding (AC 2, AC 3, AC 7, AC 8).
  5. D Spend ceilings and pauses: EPIC-0001 slice 7, per Candidate (AC 9, AC 10 pause bullets).
  6. E Convert submission and the Activation Gate to per-Candidate behaviour: gate and automatic switch per Candidate, cap by local day, fair round-robin dispatcher, duplicate requisition and same-company review per Candidate (AC 6, AC 10).
  7. F Convert notification emails to per-Candidate behaviour: Operator and invitee templates, the 400 per 24 hours cap and priority bands, the daily summary per time zone (AC 11).
  8. G Export, deletion and the end-to-end check (AC 12, AC 13).

PM view of the order. I agree with it. D before E keeps the r0 reasoning: submissions and emails for invitees are metered and capped from their first run. A carries the most risk, because it rewrites keys on tables the owner already uses for real submissions; the migration test in AC 1 is its gate. Between A and E, invitees can sign in and onboard (after C) but cannot submit, because unconverted slice 5 code fails closed for anyone but the Operator (AC 6). That gap is acceptable at five seats. The Architect owns the final slice contents.

PM decisions in r2 (the owner can overturn any of them):

- R2-1 The Operator's notification address stays `NOTIFY_TO`; invitees get the verified email captured at first sign-in (resolves conflict C2 below).
- R2-2 Every Candidate's daily summary goes out at 21:00 in their time zone (C3).
- R2-3 `NOTIFY_DAILY_SUMMARY_ENABLED` stays one installation-wide switch, off by default. A per-Candidate switch goes to the Future backlog (C4).
- R2-4 A Candidate's automatic submissions start at 09:00 in their time zone, as the built 09:00 WAT run does for the Operator. The fair dispatcher then works through every Candidate's queued work. The Architect owns the mechanism (C9).
- R2-5 The 400 per 24 hours cap is checked before every send attempt, retries included. A send interrupted by a crash counts as sent, because it may have reached Gmail (C5).
- R2-6 The migration refuses to run, naming the setting, if the owner's latest work hour is `00:00` or their work authorization text is not one the slice 5 classifier reads as Nigeria only (C7).
- R2-7 Before a slice converts built single-Candidate code, that code serves the Operator only and fails closed for every other Candidate (AC 6).

### Conflicts between the built slices and r1 (r2)

Each line names the conflict, then the resolution.

- C1 Invitee minimal emails. Slice 6 renders only detailed E1 to E3, with WAT times and "of 5" fixed in the template. Resolved: the built templates stay the Operator's, unchanged. Slice F adds invitee templates that use the invitee's time zone and cap (AC 11).
- C2 Recipient. Slice 6 sends every email to `NOTIFY_TO`; r1 AC 11 and N4 send each Candidate's email to their verified sign-in email. Resolved by R2-1. The owner's sign-in email is not stored today (sessions keep only the `sub`), so it is captured at their first sign-in after migration (AC 1).
- C3 Daily summary time. r1 said "after that Candidate's evaluation and submissions finish"; slice 6 runs at a fixed 21:00 WAT. Resolved by R2-2.
- C4 Daily summary switch. Slice 6 sends no summary unless `NOTIFY_DAILY_SUMMARY_ENABLED=1`; r1 P2 and N1 assume a summary always goes out. Resolved by R2-3. While the switch is off, the dropped-email notice appears on the dashboard only (AC 11), and P2 does not apply.
- C5 Retry outbox and the 400 per 24 hours cap. Slice 6 retries each failed row up to 5 times; r1 drops a held email without queueing it. Resolved by R2-5: a retry the cap refuses is dropped and never resent.
- C6 Send-failure alert. The built dashboard alert (`C-NOTIFY-1`) says the email "couldn't be sent from your Gmail account" and points to the server's app password, which is wrong for an invitee. Resolved: the status endpoint becomes per Candidate, and the invitee alert names no Gmail account (AC 11). Copy goes to the Designer.
- C7 Editable settings the migration must read. `hours_cutoff`, `hours_time_zone` and `work_authorization` are editable today, so r1's fixed owner values may be wrong. Resolved by R2-6 (AC 1).
- C8 Cost-pause wording. The built daily summary tells the reader they can raise the ceiling. Invitees cannot (AC 9). Resolved: that wording is Operator-only (AC 11).
- C9 Submission timing. Slice 5 runs one 09:00 WAT job for one queue; r1 did not say when each Candidate's submissions run. Resolved by R2-4.
- C10 Console gate state. r1 O4 showed "no" until slice 5 existed. Resolved: obsolete; the console shows the real state (AC 7).
- C11 Migration number. r1 and `architecture.r1.md` name the tenancy migration `0006`, which slice 5 took. Resolved: the next free number, expected `0010` (AC 1).
- C12 Onboarding step 6. r1 described it as new. Resolved: it is the built existing-applications feature, per Candidate (AC 3).

No conflict found for: Gmail as the only sender (slice 6 uses the Operator's Gmail, as r1 requires), the app password in the environment only, failed emails never changing an Application, Uncertain Submissions only in the summary, the one-browser-at-a-time rule, and the duplicate and same-company rules (built single-Candidate; slice E scopes them).

### Open questions

(r1) Open questions 1 to 3 from r0 are closed by owner decisions D1, D2 and D6 (see Decisions (r1)). D6's legal advice is a launch checklist item, not an open question.

1. **Are minimal invitee emails acceptable, or does the owner want invitees to opt in to detailed emails now?** The PRD ships minimal emails and puts detailed opt-in in the Future backlog. **Non-blocking.**
2. (r2) **Does slice 6 merge as-is?** This PRD reads slice 6 at candidate `f086dc9` (D7). If QA or review changes the outbox schema, the sender, the env keys or the daily summary job before merge, AC 1 and AC 11 need a reread. **Blocking for slice A only**, not for the Architect, Designer or Gherkin r2 passes: confirm the merged commit before slice A starts.
3. (r2) **Where do slice 5 evidence files live, and are they on a volume that survives a restart?** (r2) Answered by the Architect: browser tmpfs, lost on restart. The product decision moved to Open question 5. `PlaywrightFormSession.saveEvidence` asks the browser container to write `<attemptId>-<stage>.yml` and `.png`, and the name is logged in `submission_event`. `docker-compose.yml` mounts no evidence volume on the browser service. The Architect confirms where the files land, whether they persist, and how AC 1 (owner's files), AC 6 (per-Candidate files) and AC 12 (export and deletion) treat them. **Non-blocking.**
4. (r2) **Should the daily summary default to on for invitees?** The installation switch is off by default and applies to everyone (R2-3). If the Operator leaves it off, invitees get no summary and the dropped-email shortfall shows only on the dashboard. **Non-blocking.**
5. (r2) **Evidence files: accept names-only export, or add persistent evidence storage?** `architecture.r2.md` (Submission evidence files) found that slice 5 evidence files sit on the browser container's tmpfs and are lost on every browser restart; only their names reach `submission_event`. Option A: accept this. Export and deletion cover the names only, and files stay lost on restart, as today. Option B: add persistent evidence storage (a volume, a copy out of the browser container, a retention period), so files are kept per Candidate, exported in the ZIP and removed on deletion. AC 1 (evidence bullet) and AC 12 (slice 5 and 6 data bullet) follow this answer. **Blocking for slice G only.**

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

- Scope and authority: replace "One Candidate, based in Nigeria. Not a multi-user product." with "Invite-only, multiple Candidates, each isolated. The Operator sees no Candidate's career data in the dashboard or API." Replace "A global pause control stops all automation" with "Each Candidate has a pause for their own automation. The Operator can also pause one Candidate, and only the Operator lifts that pause. The Operator's global pause stops everyone's." (r2, D7 to D9, replaces the r1 D1 text) Replace the build order line with: "Build order: EPIC-0001 slices 3 to 5 are built; slice 6 Notification emails finishes single-Candidate and merges. Then EPIC-0002: A0 golden capture; A tenancy and migration, including the slice 5 and slice 6 tables; B Job Preferences in rules; C invites, Operator and Onboarding; D spend ceilings and pauses (EPIC-0001 slice 7, built per Candidate once); E submission and the Activation Gate per Candidate; F notification emails per Candidate; G export, deletion and the end-to-end check. Until D lands, spend is metered but uncapped, and the employer-list approval and the 8 a.m. discovery job stay off." Add (r1, D3): "Revoking a Candidate keeps their data. Re-inviting them restores the same account for the same Google account; a different Google account is refused." Add (r1, D4): "Sign-in refusals name the reason: not invited, invite expired, email mismatch, revoked, unverified email."
- Roles and matching: "Rank all eligible roles by Role Preference. Do not exclude fullstack or product engineering" becomes "Rank eligible roles by the Candidate's Role Preference. Families the Candidate excludes are skipped." The emphasis bullet becomes "Emphasize the Candidate's document emphasis themes where the Career Profile supports them."
- Eligibility: rewrite each Nigeria-specific bullet against Job Preferences: home country instead of Nigeria; the Candidate's excluded relocation countries; the Candidate's excluded industries; the Candidate's latest work hour and time zone instead of 11 p.m. WAT; accepted employment types; sponsorship disclosed according to the Candidate's sponsorship need and destination. Add the seniority rule. Record the Operator's migrated values once, under a heading "Operator's migrated Job Preferences", so the current numbers stay findable.
- Pay: "Application floor: USD 2,000 per month" and "Preferred pay: USD 5,000 per month net" become "the Candidate's pay floor (gross) and preferred pay (net), in their chosen currency". Keep the conversion rules.
- (r2) Applications: "At most five automatic submissions per WAT calendar day" becomes "At most the Candidate's daily cap (1 to 5) per calendar day in their time zone. Automatic submissions start at 09:00 local time." "A posting refused by the daily cap carries to the next WAT day" becomes "the Candidate's next day". "Sponsorship does not apply to remote-from-Nigeria postings" becomes "remote-from-home-country postings". Duplicate and same-company rules are per Candidate.
- Discovery and schedule: "Discovery runs daily at 8 a.m. WAT" becomes "One shared fetch runs daily at 07:00 UTC; each Candidate's postings are evaluated after it." Add "Posting facts are extracted once per posting and shared; everything after is per Candidate." Employer boards: "The owner's approved list is the shared catalog. Candidates choose boards from it; only the Operator adds boards."
- (r2) Dashboard and email: "Notification emails go through Gmail SMTP from the Candidate's own Gmail account" becomes "from the Operator's Gmail account. The Operator's emails go to `NOTIFY_TO`; each other Candidate's go to the verified Google email captured at their first sign-in. Emails to Candidates other than the Operator name no company, role or requisition." Add "The daily summary goes out at 21:00 in each Candidate's time zone, only while the installation's daily summary switch is on (off by default)."
- Data and cost: "An AI provider receives career data only after the Candidate approves" becomes "only after that Candidate approves the Operator's current terms record". "Operating cost ceiling: USD 50 per month" becomes "Global Spend Ceiling, default USD 50 per month, plus a Candidate Spend Ceiling, default USD 5." Add "A Candidate can export their data and delete their account; deleted data leaves backups within 30 days."
- The 2026-10-18 rule "A raised monthly ceiling is at most USD 100.00" applies to the Global Spend Ceiling and is set by the Operator.
- (r1, D5) "After a cost-ceiling pause, paid automation resumes on the 1st of the next month" becomes "Spend months start at 00:00 UTC on the 1st for every Candidate, including the Operator. Cost pauses lift at that instant, or sooner if the Operator raises the ceiling." Day-based rules (daily cap, daily summary) keep using each Candidate's own time zone.
- (r1, D6) Add: "The Operator is the data controller for data on the installation. Legal advice is taken before the first real invite."

**Open setup inputs.** Retitle "Per-Candidate setup inputs (Onboarding)" and add consent, Job Preferences and AI terms approval. Move Hetzner, Gmail app password, Anthropic key and the starter employer catalog into a new "Operator setup inputs" list. (r2) Add `NOTIFY_TO` (the Operator's notification address) and the daily summary switch to the Operator setup inputs.

### Blockers

(r1) The product-manager blockers W1, E1, E2, N1 and X1 are resolved in AC 3, AC 5, AC 11 and AC 12. The r1 Architect items P1, P3 and UI-API were resolved in `architecture.r1.md`.

(r2) No product-manager blocker remains. The r2 conflicts are resolved in Decisions (r2). These items are open for the r2 passes:

- BLOCKER[architect]: Rewrite the slice plan for D1 being superseded. `architecture.r1.md` assumes slices 5 to 7 are not built ("Email is not built yet", migration `0006`, slice E and F described as builds). Slice A must re-key the built slice 5 and slice 6 tables (`activation_state`, `submission_day`, `existing_application` and its unique index, `submission_event`, `application_form_read`, `notification_outbox` and its unique indexes per Application and per WAT day, the `application` submission columns) and keep every Operator value listed in AC 1. The tenancy migration number is the next free one after `0009`.
- BLOCKER[architect]: Define how unconverted slice 5 and slice 6 code fails closed for non-Operator Candidates between slices A and E or F (AC 6, R2-7), and how the Operator's live 09:00 WAT submission run, sample queue, every-minute sender and 21:00 WAT summary keep working through slices A to D.
- BLOCKER[architect]: Fit the slice 6 outbox to the 400 per 24 hours bands (AC 11, R2-5): where the cap check sits relative to `claimDue`, retries and `failInterrupted`, and the new `dropped` and `discarded` statuses beside `pending`, `sending`, `sent`, `failed` and `skipped`.
- BLOCKER[architect]: Convert `classifyWorkQuestion` and `onlyNigeria` to read Job Preferences (AC 5) without weakening the SEC-509 to SEC-515 limits, and supply the label regression set for A0 (AC 1).
- BLOCKER[designer]: Invitee E1 to E3 templates with the invitee's time zone and cap; the invitee send-failure alert that names no Gmail account (C6); the invitee cost-pause line (C8); what a non-Operator Candidate sees on submission and sample screens before slice E (AC 6).
- BLOCKER[gherkin-spec-writer]: Update scenarios for r2. Remove or rewrite `operator-console-and-privacy.feature` "Activation Gate passed shows "no" before EPIC-0001 slice 5 exists" (O4 obsolete). Replace "D1 build order" comments and `@depends-on-epic-0001-slice-5` and `-slice-6` tags with the slice E and F conversion. Add migration scenarios for the slice 5 and slice 6 state in AC 1, the `NOTIFY_TO` recipient for the Operator (R2-1), the 21:00 local daily summary and the installation switch (R2-2, R2-3), dropped retries (R2-5), the migration refusal for unsupported owner settings (R2-6), and fail-closed behaviour before conversion (R2-7).

(r2) The proposed ADRs 0009 (tenancy), 0010 (invite allowlist, supersedes 0007) and 0011 (spend ledger) were written when slices 5 to 7 were assumed unbuilt. Updating them for the built slice 5 and slice 6 tables, and recording the slice 6 sender's per-Candidate rules, is the Architect's normal output for this epic, not a blocker.

### TL;DR for downstream agents

EPIC-0002 turns Eve from a single-Candidate assistant into an invite-only, multi-Candidate installation on the same VPS, with each Candidate's data isolated. The owner becomes the Operator and a Candidate. A migration assigns every existing row to them, including the built EPIC-0001 slice 5 (submission, Activation Gate, cap of 5 per WAT day) and slice 6 (Gmail outbox, retries, 21:00 WAT daily summary) data, keeps all of that state unchanged, converts their hardcoded values into Job Preferences, and must reproduce their verdicts and form answers exactly on regression sets. The Operator invites Google emails (14-day expiry, 5 seats by default, up to 10), revokes access, sets a global spend ceiling (USD 50) and per-Candidate ceilings (USD 5), and sees metadata and counts only, never career data. An invitee signs in with Google, completes a resumable 7-step Onboarding, then gets every EPIC-0001 flow under their own preferences, own Activation Gate, own cap in their own time zone, and minimal emails sent through the Operator's Gmail to their sign-in email. (r2) Slices 5 and 6 are built single-Candidate and slice 7 is not, so the order is now A0 golden capture, A tenancy (converting slice 5 and 6 tables), B preferences in rules, C invites and Onboarding, D spend and pauses (slice 7, per Candidate, built once), E submission per Candidate, F email per Candidate, G export, deletion and end-to-end (D7 to D9 replace D1). Until D lands, spend is uncapped, so the employer-list approval and 8 a.m. discovery stay off, and until E and F land, built submission and email code serves the Operator only and fails closed for everyone else. The Operator keeps `NOTIFY_TO` and the built email content; invitees get new minimal templates; every daily summary goes out at 21:00 local time behind one installation switch that stays off by default; and a retry the 400-a-day cap refuses is dropped, never resent.
