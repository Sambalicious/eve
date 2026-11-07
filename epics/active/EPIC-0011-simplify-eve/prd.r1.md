# EPIC-0011 PRD r1: Simplify Eve

Status: **Ready for owner approval.** OQ-1 to OQ-8, NQ-1 and NQ-3 are DECIDED (2026-11-07). NQ-2 uses option (c) as its working default; the owner confirms it when approving this PRD. That is the only remaining question.
Revision of `prd.md`, which is kept unchanged. Input: `idea.md` and the owner's answers (2026-11-07). Grounded in main `5c24f151`.
Contract changes are flagged as **[API-C1..C3]**, and the owner accepted all three.

### Changes from prd.md
- **Decided:** OQ-1 to OQ-8 (see Owner decisions). AC-3.5, AC-3.8, AC-7.2, R5 and the nav map now follow those decisions.
- **Advanced at upgrade:** it is on for the Operator account only. The per-user automation-detection rule is removed.
- **Approved Answers** are behind Advanced as "Form answers". **Job Sources** leaves the nav and is hidden under "Set up alerts", with its behaviour kept.
- **Audience:** strangers who sign up, with no prior explanation. This adds R8 (explain on the screen itself).
- **Found during revision:** today only the Operator's postings are evaluated (`evaluationAllowed`). The AI-provider approval is installation-wide and Operator-only, and sign-in is invite-only. This raised NQ-1 to NQ-3 (NQ-1 and NQ-3 decided, NQ-2 on a working default) and new risks.
- **Scope (NQ-1 DECIDED):** public sign-up is out of scope, and the epic ships to invited users only. Screens are still written for a first-time reader (R8).

### Problem statement

Eve already does the thing users want: paste a job, see how well their Career Profile matches it, and get a truthful tailored resume and cover letter (EPIC-0001 slice 4; EPIC-0010 added pasted descriptions). But a new user has to get through about 20 concepts first. The sidebar has 14 items in 4 groups (`app-sidebar.tsx`). The Home setup checklist has 5 items: AI provider approval, Career Profile, Approved Answers with a gross-salary policy, existing applications, Job Sources with employer-list approval (`setup-items.ts`). Job preferences add about 14 more fields. Eight concepts only matter for automatic submission: global pause, monthly cost ceiling, Activation Gate, samples, daily cap, automatic on/off, Apply anyway (Override) and the "Required for automatic submission" tags. Status wording is just as heavy. A posting can show any of 8 words, and an application any of about 19 (see the Before/after map). Discovery is split across Job Sources, Job Postings and Stack posts, which has two tabs plus a permitted-use record that must exist before any feed runs. Even the owner says they no longer understand parts of the app. The references (Jobmate, Dossier) show that the core loop of profile, posting, match, tailored documents and a tracking board fits on a few screens. Eve should lead with that loop and keep everything else behind clear, optional doors, without deleting or weakening anything.

### Goals

- A new user gets their first tailored resume and cover letter after two onboarding steps (sign in, upload resume) and one paste on Home.
- With Advanced off, the user sees only the core loop. Automation concepts appear only when Advanced is on, or when an automation item needs the user's attention.
- Postings and applications each use about five plain-language status words. Backend states stay as they are.
- Discovery lives on one "Find jobs" screen. The quick tools come first, and the setup-heavy alert feeds and source approvals sit under "Set up alerts".
- Applications are tracked on a simple board: Draft, Applied, Interview, Offer, Closed.
- No existing user loses data, settings, automatic submission or access to a screen they use today.

### Success metrics

The run has no analytics instrumentation, because Data Analyst is disabled by default. QA measures these numbers in the e2e suite and in a copy audit against a recorded baseline. The baseline is taken on main before the build, and QA states how it was measured.

| Metric | Baseline (main 5c24f151, Advanced n/a) | Target, Advanced off | Target, Advanced on |
|---|---|---|---|
| Sidebar items shown to a new user | 14 in 4 groups | exactly 6 (decided) | 6 + "Automatic applying" group of ≤ 5 |
| Steps required before Home lets you paste and prepare (blocking setup items) | 5 checklist items + Career Profile approval; AI approval is a separate page | 2 steps (sign in, upload resume with the consent and profile confirmation on that screen) | same |
| Screens from first sign-in to the first prepared resume and cover letter (happy path, e2e) | recorded baseline (expected ≥ 4: Privacy, Profile, Home or Postings, Posting detail) | ≤ 3 after sign-in (Upload, Home, the job's result or detail) | same |
| Distinct concept names a user sees before the first prepared application (copy audit of the screens on that path) | about 20 | ≤ 7 (Profile, Job, Match, Resume, Cover letter, Application, Board column) | n/a |
| Distinct posting status words in the UI | 8 | ≤ 5 | ≤ 5 |
| Distinct application status words in the UI | about 19 | ≤ 5 board columns | ≤ 7 (5 + Sending + Needs you) |
| Existing users whose `automaticEnabled`, gate, cap, pause or ceiling changed because of the upgrade | n/a | 0 | 0 |
| Existing in-app URLs that stop resolving | n/a | 0 | 0 |

### Non-goals

- **The Chrome extension** that fills forms from the profile and Approved Answers is a separate, later epic.
- **No automation is deleted or weakened.** Automatic submission, the Activation Gate, daily cap, global pause, cost ceiling, Blocked and Uncertain handling, samples and Overrides keep their backend rules, contracts and gates. They are hidden, not removed or frozen in the backend, and whether they stay hidden or are removed later is undecided.
- **API semantics stay the same** apart from the three flagged additive changes. No backend enum is renamed. Wording and visibility are web-only.
- **The public landing page, SEO and notification emails** keep their wording, except the daily summary email's posting status words (R4.6). The landing page's promise is a separate decision (see backlog).
- **Public sign-up (NQ-1 DECIDED).** Sign-in stays invite-only, and this epic ships to invited users only. The owner said: "leave the public sign up for now, we will implement it after". Open sign-up is its own later epic (backlog).
- **EPIC-0002 slices C and D are not in this epic (NQ-2 working default).** Per-Candidate AI consent and evaluation for non-Operators follow as their own epic.
- **Job Sources is not removed.** The owner sees no value in the page and may later want it removed. That would be a separate backend change and is recorded in the backlog. Here it is only hidden (OQ-4).
- **The Career Profile, Match, Eligibility and document generation logic is unchanged.** This epic does not add chat refinement, new match scoring or a new resume format.

### Future backlog

- **Chrome extension autofill.** It fills an application form from the Career Profile and Approved Answers, shows a review list and never submits. *Deferred:* the owner scoped it as the next epic. *Worth it:* it is the Jobmate core value and brings Approved Answers back to the main path. *Prerequisite:* this epic's Approved Answers placement and board "Applied" move.
- **Public sign-up.** Anyone can create an account without an invite. *Deferred:* the owner chose to leave it for later (NQ-1). *Worth it:* the long-term audience is strangers. *Prerequisite:* its own epic with abuse controls, per-user spend limits and a privacy review, after EPIC-0002 slices C and D.
- **Per-Candidate AI consent and evaluation (EPIC-0002 slices C and D).** *Deferred:* this is tenancy work, not simplification (NQ-2 working default). *Worth it:* without it, invited non-Operators can't record their own consent or get a Match, so the front door only fully works for the Operator. *Prerequisite:* the EPIC-0002 r6 plan for slices C and D.
- **Remove Job Sources.** Retire the employer list, remote boards and the 08:00 discovery job. *Deferred:* the owner chose "hide it, keep the behaviour" for now (OQ-4), and removal is a backend and data change. *Worth it:* the owner sees no value in it, and it carries maintenance and permitted-use work. *Prerequisite:* a decision on where discovered jobs come from without it (search links, Hiring posts, pasted jobs).
- **Decide automation's future.** Keep it hidden, promote it, or remove it. *Deferred:* the owner hasn't decided. *Worth it:* hidden code still costs maintenance and security review. *Prerequisite:* usage data on how many users turn Advanced on.
- **Landing page realignment.** The hero and sections would lead with "paste a job, get tailored documents" instead of automatic applying. *Deferred:* it is a public route, so it needs the SEO and Copywriter path and its own review. *Worth it:* it sets expectations that match the product. *Prerequisite:* this epic shipped.
- **Plain-language emails.** All notification emails would use the new vocabulary. *Deferred:* the email templates are many and automation-heavy. *Worth it:* consistency. *Prerequisite:* the R4 vocabulary approved.
- **Refine documents in a chat.** This is Dossier-style iteration on a tailored document, using profile facts only. *Deferred:* it is new AI behaviour with cost and truthfulness review. *Worth it:* it is the most-requested follow-up after a first draft in similar tools. *Prerequisite:* stable tailored-document versioning.
- **Show profile gaps on a posting.** This would list what the posting asks for that the profile doesn't cover, as Dossier does. *Deferred:* the Match evidence exists, but the presentation is new design work. *Worth it:* it tells users what to add to their profile. *Prerequisite:* R1 front door shipped.
- **Plain wording for rule results.** This rewords the rule labels on posting detail (Met, Unverified, Violated, Not applicable). *Deferred:* these are rule results, not statuses, so they are outside R4. *Worth it:* they are the next densest vocabulary. *Prerequisite:* R4 shipped.
- **Product analytics for these metrics.** *Deferred:* Data Analyst is opt-in. *Worth it:* the metrics are measured in tests today, not on real users. *Prerequisite:* a privacy decision on analytics.

### Target users

- **A stranger who signs up (primary, owner 2026-11-07).** Typically a software engineer job-hunting remotely. They have no prior explanation of Eve, no onboarding call and no glossary. They want tailored, truthful documents for jobs they found themselves, and a simple tracker. They will not read about Activation Gates, caps or permitted-use records before seeing value. Every screen must explain itself (R8). This epic ships to invited users only. Sign-in stays invite-only, and public sign-up is a later epic (NQ-1 DECIDED). Screens are still written for this first-time reader, because strangers are the long-term audience.
- **The Operator, who is the owner (secondary).** This is the only account that can use evaluation and automatic submission today: `evaluationAllowed` is Operator-only, and `CONVERTED.submission` and `CONVERTED.spend` are false for everyone else. They rely on the Activation Gate, Blocked and Uncertain pages, caps and pauses, and must keep all of it working with no surprise.
- **Existing invitee (secondary).** They have used profile, documents and Stack posts but can't use automation today. They land in the simpler app, with Advanced off and their data and settings intact.

### User stories

1. As a new user, I want to sign in and upload my resume and nothing more, so that I can try Eve in minutes.
2. As a new user, I want Home to be a "paste a job" box that shows my Match and lets me prepare a tailored resume and cover letter, so that the main value is the first thing I see.
3. As a new user, I want optional setup to be a short "Improve your results" list, so that I can make Eve better when I choose.
4. As a user, I want status words I understand without a glossary, so that I know where each job and application stands.
5. As a user, I want one "Find jobs" screen, so that I don't need to know the difference between Job Sources, Stack posts, Alert feeds and Hiring posts to find work.
6. As a user, I want a board with Draft, Applied, Interview, Offer and Closed, so that I can track my applications by moving them along.
7. As a user, I want automatic applying behind one "Advanced: automatic applying" switch, so that I never meet caps, gates and pauses unless I want them.
8. As an existing user with automatic submission on, I want everything to keep working and stay visible after the upgrade, so that nothing is sent or held without my knowing.
9. As any user, I want an automation item that needs me to reach me even with Advanced off, so that hiding never hides a problem.

### Requirements and acceptance criteria

Numbering: R*n* is a requirement and AC-*n.m* its acceptance criteria. Each line is testable.

#### R1. Front door: Paste a job on Home (stories 2, 9)

- [ ] AC-1.1 Home (`/dashboard`) leads with the existing paste control (`AddJobLink`: link or pasted description, EPIC-0010) as its primary section. It is the one filled button on the page (DESIGN.md rule 1).
- [ ] AC-1.2 After a paste, Home shows that job's result in place: its posting status word (R4), its Match as "{p}% of core responsibilities backed by your profile" once known, and a "Prepare resume and cover letter" action. The action uses the existing prepare request (`POST /v1/applications`), with unchanged semantics.
- [ ] AC-1.3 A paste for a job Eve rates "Not a match" still offers to prepare documents. With Advanced off, the user sees the plain reason line and a single confirm, with no "Override" wording. The request and its recorded Override are unchanged. Exclusions that can't be overridden (location, sponsorship, pay, hours) offer no prepare action, as today.
- [ ] AC-1.4 Home lists the most recent prepared applications (at most 5) with links to the board. It also shows the "Improve your results" list (R2) until it is done or dismissed.
- [ ] AC-1.5 With Advanced off, Home doesn't show the Automation status card, Today's cap card, Spend card or the samples line.
- [ ] AC-1.6 When a global pause or cost pause is active, Home shows one plain banner whatever the switch says, because both can delay a check or document. Example: "Eve has paused checks until {date}. Your pasted job is saved." The banner links to the relevant control, which turns Advanced on for viewing if needed (R3).
- [ ] AC-1.6a (NQ-2 working default) For an invited non-Operator, a pasted job shows "Checking" with a plain reason line saying it waits until checks are turned on for their account. Their saved job and "Prepare resume and cover letter" are still offered where the existing API allows it. No step pretends a Match is coming sooner.
- [ ] AC-1.7 Without an approved AI provider or a Career Profile in use, the paste control is replaced by a single link back to the upload step. It does not show a disabled form.

#### R2. Onboarding cut to two steps, then "Improve your results" (stories 1, 3)

- [ ] AC-2.1 After the first sign-in, a user with no Career Profile in use lands on one Upload screen. It holds the resume upload, the AI-provider consent and, after drafting, the profile confirmation. Nothing else is required before Home's paste works.
- [ ] AC-2.2 (DECIDED OQ-5) The AI-provider consent stays explicit, because no career data is sent before approval. It appears on the Upload screen as one short consent line with a link to the full terms, and it is not a separate setup item. Today the approval is installation-wide, and only the Operator can record it (`POST /v1/ai-provider/approval` is `@OperatorOnly`, and slice C adds per-Candidate terms). What a non-Operator sees here follows the NQ-2 working default (AC-2.2a).
- [ ] AC-2.2a (NQ-2 working default) For an invited non-Operator, the consent line states the truth in plain words: the person who runs their Eve has approved the AI provider for this Eve, with a link to the terms. It shows no control that would fail. Once slice C ships, it becomes the user's own consent.
- [ ] AC-2.3 (DECIDED OQ-5) After drafting, the Upload screen shows what Eve read from the resume, as the drafted facts in the existing review UI. One "Use this profile" action makes it the profile in use (current approval endpoint). This confirmation is never implicit.
- [ ] AC-2.4 The 5-item "Set up Eve" checklist and its "Required for automatic submission" tags disappear when Advanced is off. Home shows "Improve your results" instead, with optional items, each skippable and linking to the existing screen:
  - Job preferences (the existing defaults apply when unset; the list says so)
  - Job criteria (minimum core Match, frameworks, technologies)
  - Contact details
  - "Jobs you've already applied to" (existing applications, which prevents duplicates)
  - "Set up job alerts" (Find jobs, R5)
- [ ] AC-2.5 Each Improve item shows Done or Not done using the existing derivations in `setup-items.ts`. The user can dismiss the whole list. Where that dismissal is stored is the Architect's choice (see risks). It must not need a contract change, or else it must be flagged.
- [ ] AC-2.6 With Advanced on, the existing setup checklist returns as its own section. It has the same items, states and "Required for automatic submission" tags as today, including Approved Answers and employer-list approval.
- [ ] AC-2.7 An existing user whose profile is already in use never sees the Upload screen again.

#### R3. "Advanced: automatic applying" switch (stories 7, 8, 9)

- [ ] AC-3.1 Settings has an "Advanced: automatic applying" section with one switch and a two-sentence plain explanation. It is off by default for every account except the Operator (AC-7.2).
- [ ] AC-3.2 With the switch off, these leave the nav, Home and Settings: Activation Gate, Blocked Applications, Uncertain Submissions, Approved Answers (DECIDED OQ-3: shown only as "Form answers" under Advanced, until the Chrome extension epic), Today's cap, the Monthly cost section, the global pause control, the automatic on/off control and sample controls. Their routes still load (AC-3.6).
- [ ] AC-3.2a With the switch on, the nav gains one group, "Automatic applying", with Activation Gate, Blocked, Uncertain, Form answers and Pause and cost. The Designer and Copywriter name each item in plain words.
- [ ] AC-3.3 Discovery is never hidden. Find jobs, Job Sources and Alert feeds setup, Hiring posts and search links stay reachable with the switch off.
- [ ] AC-3.4 Turning the switch on shows everything that is hidden while it is off, and turning it off hides it again. The switch itself never changes `automaticEnabled`, the gate, cap, pause, ceiling, queue or any Application. It is a visibility setting only.
- [ ] AC-3.5 (DECIDED OQ-7) While automatic submission is on (`automaticEnabled`), the switch is locked on. It is shown disabled, with a note telling the user to turn automatic submission off first and a link to that control. Once automatic submission is off, the switch unlocks.
- [ ] AC-3.6 Every hidden route (`/activation`, `/activation/:id`, `/blocked`, `/uncertain`, `/answers`) still loads when visited directly, for example from an email link or a bookmark. With the switch off, it shows a one-line note ("This is part of Advanced: automatic applying.") and a "Turn on Advanced" action.
- [ ] AC-3.7 Safety rule: if any Application is Blocked, Uncertain, held for same-company review or a sample awaiting review, a "Needs you" item with its count shows in the nav and on Home, whatever the switch says. It links to the existing page.
- [ ] AC-3.8 (DECIDED OQ-6) The switch is stored on the server, per user **[API-C2]**. Only the session Candidate reads or writes it, and it applies on every device. The web reads it before the nav renders, so hidden items never flash on first paint. A failed read falls back to the safe view: Advanced off, with the AC-3.7 Needs-you items still shown.
- [ ] AC-3.9 The server refuses to turn the flag off while `automaticEnabled` is true (an error code chosen by the contract), so AC-3.5 holds even without the UI.

#### R4. Plain status words (story 4)

- [ ] AC-4.1 Every posting, in lists, detail, Home and Find jobs, shows exactly one of the five posting words in the map below, as an icon plus text (DESIGN.md rule 5). The reason line under it keeps today's detail, reworded to the new terms.
- [ ] AC-4.2 Every Application shows exactly one board column word (R6). Sub-states such as documents generating or failed, queued for tomorrow or a CAPTCHA after submit appear only in that Application's reason line or detail. They are never a second status badge.
- [ ] AC-4.3 With Advanced off, an Application never shows Sending or Needs you, except under the AC-3.7 safety rule.
- [ ] AC-4.4 No API enum value, response field or filter parameter is renamed. The mapping lives in web copy only.
- [ ] AC-4.5 The Job Postings tabs are renamed to match the words: "Good matches", "Not a match" (today's Skipped by rules and Excluded families together, each row keeping its reason) and "All". The hidden-count line stays. Merging two tabs into one must reuse the existing list queries. If one query can't serve both, the Architect flags it as **[API-C*]** rather than building it silently.
- [ ] AC-4.6 The daily summary email uses the new posting words for skipped and excluded roles. This is copy only.
- [ ] AC-4.7 A copy audit lists every status string in `apps/web/src`. Each one either maps to a new word or is listed as a reason line, detail or Advanced-only label.

#### R5. One "Find jobs" screen (story 5)

- [ ] AC-5.1 A single "Find jobs" nav item opens one screen. It shows, in this order: search links (hiring and practitioner), Hiring posts, then a "Set up alerts" section.
- [ ] AC-5.2 "Set up alerts" contains, in plain wording: the Alert feeds and Hiring Alert feeds lists, the per-user permitted-use step ("Confirm you may use these feeds") and, last, the Job Sources content (remote boards and employer-list approval). DECIDED OQ-4, "Hide it, keep the behaviour": Job Sources leaves the nav and is not called "Job Sources" on screen. It is a short sub-section of "Set up alerts" that explains in one line what it does ("Eve checks these job boards every morning").
- [ ] AC-5.2a Job Sources writes (approve the employer list, verify or enable a remote board) are Operator-only and installation-wide today (`@OperatorOnly`). (NQ-3 DECIDED) Non-Operators don't see the Job Sources sub-section at all; only the Operator does. Nothing about Job Sources behaviour changes.
- [ ] AC-5.3 Stack posts (practitioner posts) stay available on Find jobs, below Hiring posts or as a secondary view. No feature is removed.
- [ ] AC-5.4 The permitted-use gates are unchanged (EPIC-0007 D14/D16, EPIC-0008). An unconfirmed user sees the step in "Set up alerts" before adding a feed, with the same endpoints and refusals.
- [ ] AC-5.5 (DECIDED OQ-4) The employer-list approval stays the gate for the scheduled 08:00 WAT discovery. Pasted jobs and search links work without it, as today. No Job Sources data, route, endpoint or job is deleted.
- [ ] AC-5.6 `/stack-posts` and `/sources` keep resolving. Each opens Find jobs at the matching section, and `/sources` lands on "Set up alerts".
- [ ] AC-5.7 (DECIDED OQ-8) The discovered-jobs list (today's Job Postings, `/postings`) stays its own nav item, "Jobs", because it is where discovered and pasted jobs are ranked.

#### R6. Applications board (story 6)

- [ ] AC-6.1 (DECIDED OQ-2) `/applications` shows a board with columns Draft, Applied, Interview, Offer and Closed. It shows Sending and Needs you only when they hold items and Advanced is on (AC-3.7 applies too). The current table stays available as a "List" view with its delete-records toolbar.
- [ ] AC-6.2 Column placement is derived from existing data (map below). The newest Outcome wins over the submission state.
- [ ] AC-6.3 A Draft card can be moved to Applied with "I applied". This records it as a Manual Application **[API-C3, accepted]**: today `manual-complete` only accepts `blocked` Applications. A confirm dialog says the move can't be undone.
- [ ] AC-6.4 A card in Applied can move to Interview, Offer or Closed by recording an Outcome through the existing Outcome endpoints. Offer needs a new Outcome type, `offer` **[API-C1, accepted]**. Closed records `rejection`.
- [ ] AC-6.5 Moving a card back edits or deletes the Outcome that placed it, through existing endpoints. A card can't move back from Applied to Draft, because the submission record can't be undone. The UI explains this in one line.
- [ ] AC-6.6 Cards can be moved with a keyboard-accessible menu ("Move to…"), not drag only (WCAG 2.2 AA, 2.5.7). Drag is optional.
- [ ] AC-6.7 Automatic Applications are placed by their submission state and are never movable into or out of Sending or Needs you by hand. Their actions stay on the existing Blocked and Uncertain pages.
- [ ] AC-6.8 (DECIDED OQ-8) Each card links to the Application detail, and that page links to the Application's tailored documents. Documents leaves the nav, and `/documents` keeps resolving.

#### R7. Upgrade rules for existing users (story 8)

- [ ] AC-7.1 No data migration changes Career Profiles, preferences, criteria, answers, sources, feeds, postings, Applications, Outcomes, spend or controls.
- [ ] AC-7.2 (DECIDED OQ-1) At upgrade, Advanced is on for the Operator account only (`role = operator`). It is off for every other existing account and every new account. There is no per-user automation-detection logic.
- [ ] AC-7.2a Today no non-Operator can have automation: evaluation is Operator-only (`evaluationAllowed`), and submission and spend routes return 409 `feature_not_yet_available` to them (`CONVERTED`). So nobody else loses a screen they use. If a non-Operator ever has an automation item (for example after slice E converts submission), they still see every Blocked, Uncertain, same-company or sample item through the always-visible Needs-you entry (AC-3.7). They can turn Advanced on themselves, and AC-3.5 then locks it on while automatic submission is on.
- [ ] AC-7.3 Existing accounts with Advanced off see an "Eve is simpler now" note on Home once. It says where automation went ("Settings, Advanced") and can be dismissed.
- [ ] AC-7.4 After the upgrade, an existing user with automatic submission on observes no difference in submissions: the same cap, queue, pause, ceiling and emails. QA proves this with the existing automation suites passing unchanged.
- [ ] AC-7.5 Every in-app route that exists today still resolves to a page or a redirect. Email links (Blocked, Uncertain, Application detail) still work.

#### R8. Self-explaining screens for strangers (audience decision, 2026-11-07)

- [ ] AC-8.1 Every signed-in screen on the default path (Upload, Home, Jobs, Find jobs, Applications, Profile, Settings) opens with a one-sentence plain description of what it is for. The description sits on the screen itself, not in a tooltip or help page.
- [ ] AC-8.2 Every empty state says what will appear there and gives the one action that fills it.
- [ ] AC-8.3 Words on the default path come from the R4 vocabulary and this PRD's nav names. Domain terms (Career Profile, Match, Eligibility, Override, Job Source, Alert feed) appear only where the screen explains them in the same sentence or the next one. The Copywriter's audit lists every exception.
- [ ] AC-8.4 No default-path screen asks the user to understand an automation concept (gate, cap, pause, ceiling, sample) to finish its main task.

### Before/after map: navigation

| Today (group: item, route) | After, Advanced off | After, Advanced on |
|---|---|---|
| Overview: Home `/dashboard` | **Home**: paste a job, recent applications, Improve your results | Home + automation cards and setup checklist |
| Needs you: Activation Gate `/activation` | hidden; route loads with note | **Activation Gate** item in the "Automatic applying" group (plain label by Copywriter) |
| Needs you: Blocked Applications `/blocked` | hidden, but "Needs you" shows if count > 0 (AC-3.7) | **Blocked** item in "Automatic applying" |
| Needs you: Uncertain Submissions `/uncertain` | hidden, same safety rule | **Uncertain** item in "Automatic applying" |
| Work: Job Postings `/postings` | **Jobs** | Jobs |
| Work: Applications `/applications` | **Applications** (board) | Applications (board + Sending, Needs you) |
| Work: Documents `/documents` | not in nav; linked from each Application | same |
| Work: Stack posts `/stack-posts` | **Find jobs** (merged) | Find jobs |
| Setup: Career Profile `/profile` | **Profile** | Profile |
| Setup: Approved Answers `/answers` | hidden (DECIDED OQ-3) | **Form answers** in "Automatic applying" |
| Setup: Job Sources `/sources` | removed from nav; hidden inside Find jobs, "Set up alerts", with its behaviour kept (DECIDED OQ-4) | same |
| Setup: Existing applications `/existing-applications` | Improve your results item; link in Settings | + gate row on the setup checklist |
| Setup: Settings `/settings` | **Settings** (Job preferences, Job criteria, Contact, Advanced switch, link to Data and privacy) | + ATS minimum, cap warning; Monthly cost and pause move to the "Pause and cost" item |
| Setup: Data and privacy `/privacy` | account menu and Settings link | same |

Count (DECIDED OQ-8): 14 → 6 with Advanced off (Home, Jobs, Find jobs, Applications, Profile, Settings). With Advanced on, the 6 stay and an "Automatic applying" group adds up to 5 items: Activation Gate, Blocked, Uncertain, Form answers, Pause and cost. The Designer and Copywriter choose the final plain labels for the group's items. The six default names are decided.

### Before/after map: posting status words

Backend fields are unchanged: posting `status`, `skip_reason`, `evaluation_failure`, the hidden reasons and the waiting reasons.

| Today's word(s) | Backend source (unchanged) | New word |
|---|---|---|
| Checking; Waiting to be checked (cost pause, checks not turned on, queued) | evaluation in progress or queued | **Checking**, with a reason line when it is waiting |
| Ranked (tab, no badge) | eligible with a strong core Match | **Good match** |
| Skipped (by rules, weak Match, keyword, technology); Excluded (rule, role family) | `skipped`, `excluded` | **Not a match**, with the reason line kept |
| Not checked (failed); Not checked yet (while hidden) | `evaluation_failure`, not checked | **Couldn't check**, with Check again |
| Saved, but hidden: {reason}; postings hidden | hidden by job criteria (EPIC-0006) | **Hidden** |
| Manual Application (secondary badge on a posting) | unsupported Application System | removed as a badge; the detail line says "You'll apply on the employer's site" |
| Unverified: {rule} | rule result, not a status | unchanged (backlog) |

### Before/after map: application status words

Backend fields are unchanged: `ApplicationState`, `submissionState`, `submissionKind`, `blockedReason`, `sampleState` and Outcome `type`, plus `offer` per [API-C1].

| Today's word(s) | Backend source (unchanged) | New column / word | Shown when |
|---|---|---|---|
| Prepared for you, Generating, Document blocked, Not generated | `ApplicationState` with no submission | **Draft**, plus a reason line ("Writing documents…", "Couldn't make documents: …") | always |
| Manual Application (completed), Confirmed Submission, Marked confirmed | `manual`, `confirmed`; Outcome `confirmation` | **Applied** | always |
| (Outcome) Interview invitation | Outcome `interview_invitation` | **Interview** | always |
| (new) Offer | Outcome `offer` [API-C1] | **Offer** | always |
| (Outcome) Rejection, Declined, Not submitted | Outcome `rejection`; `declined`; `not_submitted` | **Closed** | always |
| Queued, Queued again, Queued for tomorrow, Submitting | `queued`, `submit_claimed`, `submitting` | **Sending** | Advanced on |
| Blocked Application, Held for your review, Uncertain Submission, CAPTCHA after submit, Sample (awaiting review) | `blocked` (incl. same-company), `uncertain`, `sampleState=awaiting_review` | **Needs you**, with the reason line | Advanced on, or AC-3.7 |
| Doesn't count, Sample, Override | flags on the Application | reason or detail line only, never a status | Advanced on (Override line also off) |
| Outcome Request for action | Outcome `request_for_action` | stays in its column with "Employer asked for something" line | always |

### API contract flags

Each flag needs an API contract change, which goes to the Backend Engineer in contract mode. None renames or removes anything. **The owner accepted all three on 2026-11-07.**

- **[API-C1]** Add `offer` to `outcomeTypeSchema` (`packages/contracts/src/records.ts`). This is an additive enum value. Every reader of Outcome types must accept it, including the export and the daily summary, if they render Outcomes.
- **[API-C2]** Add a per-user "Advanced: automatic applying" visibility flag, read and written by the session Candidate only. At upgrade it is true for the Operator and false for everyone else (AC-7.2), and it defaults to false for new accounts. Writing false while `automaticEnabled` is true is refused (AC-3.9). Its only effect is on the UI. The "Eve is simpler now" and Improve-list dismissals may join it.
- **[API-C3]** Allow `POST /v1/applications/:id/manual-complete` on an Application with no submission state (a prepared Draft). Today it is `blocked` only (`submission-state.service.ts` `manualComplete`). The result is the existing Manual Application (`manual`, `manual_completed_at`), which matches CONTEXT's definition: "completes personally from prepared documents". It still never counts toward the daily cap, and a queued or in-flight automatic Application still refuses with `application_state_conflict`.

### Assumptions

- "Users" means Candidates under EPIC-0002's invite-only multi-user model. CONTEXT.md still describes one Candidate; this epic does not change tenancy.
- Unset Job preferences fall back to the step-3 defaults already used by discovery (`STEP3_DEFAULTS` in `discovery.repository.ts`), so preferences can be optional.
- **Verified on main:** only the Operator's postings are evaluated (`apps/api/src/discovery/evaluation-allowed.ts`; EPIC-0002 D13, "slice D changes it here"). A non-Operator's pasted job is stored as `waiting_to_be_checked` and never gets a Match until slice D. The AI-provider approval is one installation-wide row that only the Operator can write (`ai-provider.controller.ts`, `@OperatorOnly`). Every AI call checks it (`model-gateway.ts`), and slice C replaces it with per-Candidate terms. Sign-in accepts only a Google account bound to an existing active Candidate row (`sign-in-decision.ts`), so there is no self-sign-up. These three facts led to NQ-1 (decided: no public sign-up) and NQ-2 (working default (c)).
- Contact details are optional for preparing documents. If the document generator requires them, they move into the Upload step, and the Architect flags it.
- Copywriter runs (fast lane trigger: user-visible strings change). SEO doesn't, because no public route changes.

### Risks

- **The front door doesn't work for non-Operators today (highest).** Without EPIC-0002 slices C and D, a stranger can't record their own AI consent and never gets a Match on a pasted job. Under the NQ-2 working default, R1 and R2 ship with honest waiting wording for invited non-Operators (AC-1.6a, AC-2.2a), and slices C and D follow as their own epic. **The success metrics hold for the Operator only until then.** QA measures them on the Operator account and states this.
- **"Strangers who sign up" vs invite-only.** No self-sign-up exists. Public sign-up is out of scope (NQ-1 DECIDED). The risk is that R8 copy written for strangers is only tested with invited users. The later sign-up epic must re-check the default-path screens with first-time readers.
- **A non-Operator with automation in future.** If slice E converts submission, a non-Operator has to turn Advanced on to reach the automatic switch, and AC-3.5 then keeps Advanced on. The risk is automation enabled some other way, such as a migration or an Operator action. Because there is no detection logic (OQ-1), Advanced would stay off for that user. Their Blocked, Uncertain, same-company and sample items would still show through Needs you (AC-3.7), but Today's cap, pause and cost would stay hidden until they turn Advanced on. Mitigation: AC-3.7 and AC-1.6. The epic that converts submission should revisit this default.
- **Hidden problems.** Hiding automation could hide a Blocked or Uncertain item. AC-3.7 (Needs you always shows) and AC-1.6 (pause banners always show) mitigate this. QA must test both with Advanced off.
- **Silent automation.** A user who turns Advanced off while automatic submission is on would have Eve sending applications they can't see. AC-3.5 (UI lock) and AC-3.9 (server refusal) prevent this.
- **Board semantics.** Moving Draft to Applied writes a permanent Manual Application record [API-C3]. A mistaken move can't be undone, so the UI must confirm it.
- **Vocabulary drift.** The new words differ from CONTEXT.md terms (Confirmed Submission, Blocked Application). CONTEXT.md keeps its domain terms. The Copywriter adds a UI-label column, and emails keep the old words for now (non-goal), so users may see both.
- **Merged tabs and the Find jobs merge** can touch paging cursors that are bound to the tab (EPIC-0001 slice 8). The Architect may need a contract flag if one list can't serve "Not a match".
- **Flash of hidden items.** If the switch loads after the nav renders, automation items flash on screen. AC-3.8 requires reading it first.
- **Scope.** Six areas touch most signed-in pages. The Architect should slice the work. Suggested order: R4 words, R3 switch, R2 onboarding, R1 Home, R5 Find jobs, R6 board.

### Owner decisions (DECIDED, 2026-11-07)

- **OQ-1 DECIDED:** at upgrade, Advanced is on for the Operator (owner) account only and off for everyone else, new and existing. There is no per-user detection. See AC-7.2 and AC-7.2a.
- **OQ-2 DECIDED:** the board columns are Draft, Applied, Interview, Offer and Closed. [API-C1] (`offer` Outcome) and [API-C3] (manual-complete accepts a prepared Draft) are accepted. Both are additive.
- **OQ-3 DECIDED:** Approved Answers are only behind Advanced, as "Form answers", until the Chrome extension epic.
- **OQ-4 DECIDED, "Hide it, keep the behaviour":** Job Sources leaves the nav and moves under "Set up alerts" in Find jobs with plain wording. Employer-list approval stays the gate for the 08:00 discovery, and nothing is deleted. Removing it later is a separate backend change (backlog).
- **OQ-5 DECIDED:** both stay on the Upload screen: a short AI-provider consent line, and a "Use this profile" confirmation after the user reviews what was read.
- **OQ-6 DECIDED:** the Advanced flag is stored on the server per user ([API-C2]).
- **OQ-7 DECIDED:** Advanced is locked on while automatic submission is on, with a note telling the user to turn automatic submission off first.
- **OQ-8 DECIDED:** the nav with Advanced off is Home, Jobs, Find jobs, Applications, Profile and Settings (6). Documents leaves the nav and is linked from each Application. With Advanced on, an "Automatic applying" group adds Activation Gate, Blocked, Uncertain, Form answers, and Pause and cost.
- **Audience DECIDED:** strangers who sign up, with no prior explanation. Plain words, and the explanation sits on the screen itself (R8).

- **NQ-1 DECIDED:** public sign-up is out of scope. The owner said: "leave the public sign up for now, we will implement it after". Sign-in stays invite-only, and the epic ships to invited users only. Screens are still designed for a first-time reader with no prior explanation (R8). Open sign-up is its own epic (backlog).
- **NQ-3 DECIDED:** non-Operators don't see the Job Sources sub-section of "Set up alerts" at all, and the Operator does (AC-5.2a).

### Remaining question

1. **NQ-2: working default, owner to confirm when approving the PRD (not DECIDED).** The front door depends on EPIC-0002 slices C (per-Candidate AI consent) and D (evaluation for non-Operators). The owner answered with the sign-up deferral rather than picking an option. The working default is (c): the new Home and Upload ship with honest waiting wording for invited non-Operators (AC-1.6a, AC-2.2a), and slices C and D follow as their own epic. The metrics hold for the Operator until then. The alternatives were (a) ship after slices C and D, or (b) include the minimum of C and D here.

### TL;DR for downstream agents

EPIC-0011 simplifies Eve's signed-in app for strangers with no prior explanation. The app centres on one loop: paste a job on Home, see its Match, prepare a tailored resume and cover letter, and track it on a Draft, Applied, Interview, Offer, Closed board.
- **Onboarding:** sign in plus one Upload screen, which holds the resume, a short AI-consent line and a "Use this profile" confirmation. Everything else becomes an optional "Improve your results" list.
- **Nav:** Home, Jobs, Find jobs, Applications, Profile, Settings (6).
- **Advanced:** a server-stored, visibility-only "Advanced: automatic applying" switch adds an "Automatic applying" group: Activation Gate, Blocked, Uncertain, Form answers, Pause and cost. It is on at upgrade only for the Operator, and locked on while automatic submission is on. Needs-you items always show.
- **Find jobs:** discovery is never hidden. Search links and Hiring posts come first. Alert feeds, permitted use and a hidden-but-working Job Sources sit under "Set up alerts".
- **Status words:** five for postings (Checking, Good match, Not a match, Couldn't check, Hidden) and five board columns for applications. These are web copy only; backend enums are unchanged.
- **Contract:** the owner accepted three additive changes: [API-C1] an `offer` Outcome, [API-C2] a per-user Advanced flag that refuses off while automatic is on, and [API-C3] manual-complete from a Draft.
- **Scope:** the epic ships to invited users only; public sign-up is a later epic (NQ-1 DECIDED).
- **Job Sources:** the sub-section is shown to the Operator only (NQ-3 DECIDED).
- **Remaining:** NQ-2 uses working default (c). Invited non-Operators get honest waiting wording because slices C and D (their own consent and Matches) are a separate epic, so metrics hold for the Operator until then. The owner confirms this at approval.
