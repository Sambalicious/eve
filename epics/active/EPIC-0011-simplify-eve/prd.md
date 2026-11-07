# EPIC-0011 PRD: Simplify Eve

Status: draft for owner approval. Input: `idea.md` (owner, 2026-11-07). Grounded in main `5c24f151`.
Contract changes are flagged as **[API-C1..C3]**. The open questions at the end that are marked blocking must be answered before this PRD is approved.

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
| Sidebar items shown to a new user | 14 in 4 groups | ≤ 6, no groups or one group | ≤ 10 |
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
- **The Career Profile, Match, Eligibility and document generation logic is unchanged.** This epic does not add chat refinement, new match scoring or a new resume format.

### Future backlog

- **Chrome extension autofill.** It fills an application form from the Career Profile and Approved Answers, shows a review list and never submits. *Deferred:* the owner scoped it as the next epic. *Worth it:* it is the Jobmate core value and brings Approved Answers back to the main path. *Prerequisite:* this epic's Approved Answers placement and board "Applied" move.
- **Decide automation's future.** Keep it hidden, promote it, or remove it. *Deferred:* the owner hasn't decided. *Worth it:* hidden code still costs maintenance and security review. *Prerequisite:* usage data on how many users turn Advanced on.
- **Landing page realignment.** The hero and sections would lead with "paste a job, get tailored documents" instead of automatic applying. *Deferred:* it is a public route, so it needs the SEO and Copywriter path and its own review. *Worth it:* it sets expectations that match the product. *Prerequisite:* this epic shipped.
- **Plain-language emails.** All notification emails would use the new vocabulary. *Deferred:* the email templates are many and automation-heavy. *Worth it:* consistency. *Prerequisite:* the R4 vocabulary approved.
- **Refine documents in a chat.** This is Dossier-style iteration on a tailored document, using profile facts only. *Deferred:* it is new AI behaviour with cost and truthfulness review. *Worth it:* it is the most-requested follow-up after a first draft in similar tools. *Prerequisite:* stable tailored-document versioning.
- **Show profile gaps on a posting.** This would list what the posting asks for that the profile doesn't cover, as Dossier does. *Deferred:* the Match evidence exists, but the presentation is new design work. *Worth it:* it tells users what to add to their profile. *Prerequisite:* R1 front door shipped.
- **Plain wording for rule results.** This rewords the rule labels on posting detail (Met, Unverified, Violated, Not applicable). *Deferred:* these are rule results, not statuses, so they are outside R4. *Worth it:* they are the next densest vocabulary. *Prerequisite:* R4 shipped.
- **Product analytics for these metrics.** *Deferred:* Data Analyst is opt-in. *Worth it:* the metrics are measured in tests today, not on real users. *Prerequisite:* a privacy decision on analytics.

### Target users

- **New invitee (primary).** Someone the Operator invited, typically a software engineer job-hunting remotely. They want tailored, truthful documents for jobs they found themselves, and a simple tracker. They will not read about Activation Gates, caps or permitted-use records before seeing value.
- **Existing user with automation (secondary).** This is the Operator or owner, plus any Candidate who turned on automatic submission or started samples. They rely on the Activation Gate, Blocked and Uncertain pages, caps and pauses, and must keep all of it working with no surprise.
- **Existing user without automation (secondary).** They have used profile, postings, documents and Stack posts but never automation. They should land in the simpler app with their data and settings intact.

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
- [ ] AC-1.7 Without an approved AI provider or a Career Profile in use, the paste control is replaced by a single link back to the upload step. It does not show a disabled form.

#### R2. Onboarding cut to two steps, then "Improve your results" (stories 1, 3)

- [ ] AC-2.1 After the first sign-in, a user with no Career Profile in use lands on one Upload screen. It holds the resume upload, the AI-provider consent and, after drafting, the profile confirmation. Nothing else is required before Home's paste works.
- [ ] AC-2.2 The AI-provider consent stays explicit, recorded through the existing approval, because no career data is sent before approval. It appears on the Upload screen as one control with a link to the full terms. It is not a separate setup item.
- [ ] AC-2.3 The Career Profile confirmation stays an explicit user action (see OQ-5). It shows the drafted facts in the existing review UI, and one "Use this profile" action makes it the profile in use (current approval endpoint).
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

- [ ] AC-3.1 Settings has an "Advanced: automatic applying" section with one switch and a two-sentence plain explanation. It is off by default for new users.
- [ ] AC-3.2 With the switch off, these leave the nav, Home and Settings: Activation Gate, Blocked Applications, Uncertain Submissions, Approved Answers (OQ-3), Today's cap, the Monthly cost section, the global pause control, the automatic on/off control and sample controls. Their routes still load (AC-3.6).
- [ ] AC-3.3 Discovery is never hidden. Find jobs, Job Sources and Alert feeds setup, Hiring posts and search links stay reachable with the switch off.
- [ ] AC-3.4 Turning the switch on shows everything that is hidden while it is off, and turning it off hides it again. The switch itself never changes `automaticEnabled`, the gate, cap, pause, ceiling, queue or any Application. It is a visibility setting only.
- [ ] AC-3.5 The switch can't be turned off while automatic submission is on. It shows "Turn off automatic submission first" with a link (see OQ-7).
- [ ] AC-3.6 Every hidden route (`/activation`, `/activation/:id`, `/blocked`, `/uncertain`, `/answers`) still loads when visited directly, for example from an email link or a bookmark. With the switch off, it shows a one-line note ("This is part of Advanced: automatic applying.") and a "Turn on Advanced" action.
- [ ] AC-3.7 Safety rule: if any Application is Blocked, Uncertain, held for same-company review or a sample awaiting review, a "Needs you" item with its count shows in the nav and on Home, whatever the switch says. It links to the existing page.
- [ ] AC-3.8 How the switch persists is open (OQ-6). The recommended design stores it per user on the server **[API-C2]**. It applies on every device and is read before the nav renders, so hidden items don't flash on first paint.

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
- [ ] AC-5.2 "Set up alerts" contains, in plain wording: the Alert feeds and Hiring Alert feeds lists, the per-user permitted-use step ("Confirm you may use these feeds") and the Job Sources content (remote boards and employer-list approval).
- [ ] AC-5.3 Stack posts (practitioner posts) stay available on Find jobs, below Hiring posts or as a secondary view. No feature is removed.
- [ ] AC-5.4 The permitted-use gates are unchanged (EPIC-0007 D14/D16, EPIC-0008). An unconfirmed user sees the step in "Set up alerts" before adding a feed, with the same endpoints and refusals.
- [ ] AC-5.5 The employer-list approval stays the gate for the scheduled 08:00 WAT discovery (OQ-4). Pasted jobs and search links work without it, as today.
- [ ] AC-5.6 `/stack-posts` and `/sources` keep resolving. Each opens Find jobs at the matching section, and `/sources` lands on "Set up alerts".
- [ ] AC-5.7 The discovered-jobs list (today's Job Postings, `/postings`) stays its own nav item, "Jobs" (OQ-8), because it is where discovered and pasted jobs are ranked.

#### R6. Applications board (story 6)

- [ ] AC-6.1 `/applications` shows a board with columns Draft, Applied, Interview, Offer and Closed. It shows Sending and Needs you only when they hold items and Advanced is on (AC-3.7 applies too). The current table stays available as a "List" view with its delete-records toolbar.
- [ ] AC-6.2 Column placement is derived from existing data (map below). The newest Outcome wins over the submission state.
- [ ] AC-6.3 A Draft card can be moved to Applied with "I applied". This records it as a Manual Application **[API-C3]**: today `manual-complete` only accepts `blocked` Applications.
- [ ] AC-6.4 A card in Applied can move to Interview, Offer or Closed by recording an Outcome through the existing Outcome endpoints. Offer needs a new Outcome type, `offer` **[API-C1]**. Closed records `rejection`.
- [ ] AC-6.5 Moving a card back edits or deletes the Outcome that placed it, through existing endpoints. A card can't move back from Applied to Draft, because the submission record can't be undone. The UI explains this in one line.
- [ ] AC-6.6 Cards can be moved with a keyboard-accessible menu ("Move to…"), not drag only (WCAG 2.2 AA, 2.5.7). Drag is optional.
- [ ] AC-6.7 Automatic Applications are placed by their submission state and are never movable into or out of Sending or Needs you by hand. Their actions stay on the existing Blocked and Uncertain pages.
- [ ] AC-6.8 Each card links to the Application detail. That page carries the tailored documents, so Documents leaves the nav while `/documents` keeps resolving and is linked from the board header.

#### R7. Upgrade rules for existing users (story 8)

- [ ] AC-7.1 No data migration changes Career Profiles, preferences, criteria, answers, sources, feeds, postings, Applications, Outcomes, spend or controls.
- [ ] AC-7.2 Existing users get Advanced on at upgrade if any of these are true: `automaticEnabled` is true, the gate has passed (`gatePassedAt`), or any Application has a sample or automatic submission kind or a submission state of queued, submit_claimed, submitting, blocked, uncertain or confirmed-by-automation. Everyone else gets Advanced off (OQ-1).
- [ ] AC-7.3 Existing users with Advanced off see an "Eve is simpler now" note on Home once. It says where automation went ("Settings, Advanced") and can be dismissed.
- [ ] AC-7.4 After the upgrade, an existing user with automatic submission on observes no difference in submissions: the same cap, queue, pause, ceiling and emails. QA proves this with the existing automation suites passing unchanged.
- [ ] AC-7.5 Every in-app route that exists today still resolves to a page or a redirect. Email links (Blocked, Uncertain, Application detail) still work.

### Before/after map: navigation

| Today (group: item, route) | After, Advanced off | After, Advanced on |
|---|---|---|
| Overview: Home `/dashboard` | **Home**: paste a job, recent applications, Improve your results | Home + automation cards and setup checklist |
| Needs you: Activation Gate `/activation` | hidden; route loads with note | **Samples to review** (under "Automatic applying") |
| Needs you: Blocked Applications `/blocked` | hidden, but "Needs you" shows if count > 0 (AC-3.7) | **Needs you: help with a form** |
| Needs you: Uncertain Submissions `/uncertain` | hidden, same safety rule | **Needs you: check if sent** |
| Work: Job Postings `/postings` | **Jobs** | Jobs |
| Work: Applications `/applications` | **Applications** (board) | Applications (board + Sending, Needs you) |
| Work: Documents `/documents` | not in nav; reached from Applications and each card | same |
| Work: Stack posts `/stack-posts` | **Find jobs** (merged) | Find jobs |
| Setup: Career Profile `/profile` | **Profile** | Profile |
| Setup: Approved Answers `/answers` | hidden (OQ-3) | **Form answers** (under "Automatic applying") |
| Setup: Job Sources `/sources` | inside Find jobs, "Set up alerts" | same |
| Setup: Existing applications `/existing-applications` | Improve your results item; link in Settings | + gate row on the setup checklist |
| Setup: Settings `/settings` | **Settings** (Job preferences, Job criteria, Contact, Advanced switch, link to Data and privacy) | + Monthly cost, ATS minimum, cap warning |
| Setup: Data and privacy `/privacy` | account menu and Settings link | same |

Count: 14 → 6 with Advanced off (Home, Jobs, Find jobs, Applications, Profile, Settings) → up to 9 with Advanced on.
Item names are proposals for the Designer and Copywriter. OQ-8 covers "Jobs".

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

Each flag needs an API contract change, which goes to the Backend Engineer in contract mode. None renames or removes anything.

- **[API-C1]** Add `offer` to `outcomeTypeSchema` (`packages/contracts/src/records.ts`). This is an additive enum value. Every reader of Outcome types must accept it, including the export and the daily summary, if they render Outcomes.
- **[API-C2]** If OQ-6 picks server-side storage, add a per-user "Advanced: automatic applying" visibility flag, read and written by the session Candidate only. It gets an upgrade default per AC-7.2. Its only effect is on the UI. The "Eve is simpler now" and Improve-list dismissals may join it.
- **[API-C3]** Allow `POST /v1/applications/:id/manual-complete` on an Application with no submission state (a prepared Draft). Today it is `blocked` only (`submission-state.service.ts` `manualComplete`). The result is the existing Manual Application (`manual`, `manual_completed_at`), which matches CONTEXT's definition: "completes personally from prepared documents". It still never counts toward the daily cap, and a queued or in-flight automatic Application still refuses with `application_state_conflict`.

### Assumptions

- "Users" means Candidates under EPIC-0002's invite-only multi-user model. CONTEXT.md still describes one Candidate; this epic does not change tenancy.
- Unset Job preferences fall back to the step-3 defaults already used by discovery (`STEP3_DEFAULTS` in `discovery.repository.ts`), so preferences can be optional.
- An invitee's pasted job may wait for "checks turned on" by the Operator (EPIC-0002 slice D wording in `relevance-copy.ts`). The front door shows this as "Checking" with that reason, and is only as fast as that gate allows.
- Contact details are optional for preparing documents. If the document generator requires them, they move into the Upload step, and the Architect flags it.
- Copywriter runs (fast lane trigger: user-visible strings change). SEO doesn't, because no public route changes.

### Risks

- **Hidden problems.** Hiding automation could hide a Blocked or Uncertain item. AC-3.7 (Needs you always shows) and AC-1.6 (pause banners always show) mitigate this. QA must test both with Advanced off.
- **Silent automation.** A user who turns Advanced off while automatic submission is on would have Eve sending applications they can't see. AC-3.5 refuses this.
- **Board semantics.** Moving Draft to Applied writes a permanent Manual Application record [API-C3]. A mistaken move can't be undone, so the UI must confirm it.
- **Vocabulary drift.** The new words differ from CONTEXT.md terms (Confirmed Submission, Blocked Application). CONTEXT.md keeps its domain terms. The Copywriter adds a UI-label column, and emails keep the old words for now (non-goal), so users may see both.
- **Merged tabs and the Find jobs merge** can touch paging cursors that are bound to the tab (EPIC-0001 slice 8). The Architect may need a contract flag if one list can't serve "Not a match".
- **Flash of hidden items.** If the switch loads after the nav renders, automation items flash on screen. AC-3.8 requires reading it first.
- **Scope.** Six areas touch most signed-in pages. The Architect should slice the work. Suggested order: R4 words, R3 switch, R2 onboarding, R1 Home, R5 Find jobs, R6 board.

### Open questions

There are at most 8, and none of them is answered here. Each has a recommended default. Blocking ones must be answered before the PRD is approved.

1. **OQ-1 (blocking).** Which existing users get Advanced on at upgrade? *Recommended:* the AC-7.2 rule (automation on, gate passed, or any automatic or sample footprint); everyone else off. *Why:* it keeps the screens visible for anyone who has used automation, and simplifies the app for everyone else.
2. **OQ-2 (blocking).** Are the board columns Draft, Applied, Interview, Offer and Closed, and do you accept [API-C1] (`offer` Outcome) and [API-C3] (manual-complete from Draft)? *Recommended:* yes to both. *Why:* without C1 there is no Offer column, and without C3 a user can't mark a prepared job as applied.
3. **OQ-3 (non-blocking).** Approved Answers: behind Advanced, or on the main path? *Recommended:* behind Advanced ("Form answers") until the Chrome extension epic. *Why:* automatic submission is their only consumer today.
4. **OQ-4 (non-blocking).** Does employer-list approval stay the gate for the daily 08:00 discovery? *Recommended:* yes, moved into Find jobs, "Set up alerts", with plain wording. *Why:* it is a permitted-use control, and pasting jobs and search links already work without it.
5. **OQ-5 (blocking).** Does onboarding keep an explicit "Use this profile" confirmation after upload, and the AI-provider consent on the same screen? *Recommended:* keep both, on one screen. *Why:* profile approval is the truthfulness control, and consent is a privacy rule. Neither should become implicit.
6. **OQ-6 (blocking).** Where does the Advanced switch persist? *Recommended:* server-side per user, which is [API-C2]. *Why:* it then applies on every device, avoids a flash of hidden items, and allows the AC-7.2 upgrade default. Browser-only storage would reset and differ per device.
7. **OQ-7 (non-blocking).** Can Advanced be turned off while automatic submission is on? *Recommended:* no, AC-3.5 refuses until automatic submission is off. *Why:* otherwise Eve could send applications from screens the user can't see.
8. **OQ-8 (non-blocking).** What are the nav names? *Recommended:* Home, Jobs, Find jobs, Applications, Profile, Settings, plus "Automatic applying" items when Advanced is on. Documents leaves the nav and is linked from Applications. *Why:* the names are plain and short, and the nav drops from 14 to 6 items.

### TL;DR for downstream agents

EPIC-0011 simplifies Eve's signed-in app around one loop: paste a job on Home, see its Match, prepare a tailored resume and cover letter, and track it on a Draft, Applied, Interview, Offer, Closed board. Onboarding becomes sign in plus one Upload screen, which holds the resume, the AI-provider consent and a "Use this profile" confirmation. Everything else becomes an optional "Improve your results" list. Automation (Activation Gate, Blocked, Uncertain, pause, cap, cost ceiling, Approved Answers) moves behind a visibility-only "Advanced: automatic applying" switch: off for new users, on at upgrade for anyone with automation footprint. Anything that needs the user always shows. Discovery is never hidden and merges into "Find jobs", with alert feeds, permitted use and the employer list under "Set up alerts". Status words drop to five for postings (Checking, Good match, Not a match, Couldn't check, Hidden) and five board columns for applications (plus Sending and Needs you with Advanced on). All mapping is web copy, and backend enums are unchanged. Only three additive contract changes are flagged: [API-C1] an `offer` Outcome, [API-C2] a server-side Advanced flag, and [API-C3] manual-complete from a Draft. Nothing is deleted, every existing URL still resolves, and the existing automation suites must pass unchanged. Blocking questions OQ-1, 2, 5 and 6 need the owner before approval.
