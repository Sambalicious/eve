# EPIC-0006 Role relevance, posting age, and evaluation repair: PRD (r4)

Inputs: `overnight-decisions.md` (D1 to D12, approved by the product owner on 2026-10-23) and `architecture.r1.md` (re-based on `origin/main` a841b5b, which merged EPIC-0002 A0 and A1: migrations `0016` to `0019`, forced RLS, per-Candidate `candidate_posting`). Those decisions are not reopened here. Items this PRD had to decide are marked **PROPOSAL** and listed under Open questions for the morning.

### Revision r4

Post-build amendment on `origin/main` 54b1410 (2026-10-29). Records two product owner decisions. No D1 to D12 decision or P1 to P17 default changes.

- **AC-5.8 (re-paste backfill), owner decision 2026-10-29, FU-4**: an Operator re-paste of a known posting whose ATS lookup backfills its posted date is evaluated right away, like a new paste. Already built and merged in PR #60 (`dcb85a8`, `discovery-pipeline.ts` `ingestPastedLink`; regression tests REG-001 to REG-007 in `apps/api/test/paste-evaluation-allowed.int-spec.ts`). Invitees still wait until EPIC-0002 slice D (D13): their claimed row goes to `waiting_to_be_checked`. AC-5.6's sentence "Re-pasting a known link ... backfills nothing" is corrected: a re-paste through a different link to the same requisition does a lookup and can backfill (REG-001 re-pastes the embed URL).
- **New AC-7.11 to AC-7.17 (stuck `checking` recovery), owner decision 2026-10-29 17:29Z, threshold 15 minutes**: a Candidate's posting that has been `checking` for more than 15 minutes while no evaluation of it is running counts as **stuck**. "Check again" accepts stuck postings (AC-7.3 widened), and the scheduled discovery run re-queues them. Invitees follow D13. Cost pause, spend ceiling and one-evaluation-per-posting are unchanged. AC-7.3 and AC-7.10 are amended to match.
- **Timestamp finding (BLOCKER for the Architect and Backend, not for this PRD)**: `candidate_posting` has no column that records when its status last changed. Its columns are `candidate_id`, `job_posting_id`, `origin`, `status`, `skip_reason`, `skip_detail`, `evaluation_failure`, `discovered_at`, `evaluated_at` (`apps/api/src/db/schema.ts` `CandidatePostingTable`; migration `0019-candidate-posting.ts`; no later migration adds one; no trigger exists). `discovered_at` is the first store, and `evaluated_at` is written only on a verdict or a failure. Neither tells when a row entered `checking`. A new column is needed, written on every move into `checking`. Its name, the write points, and the value for rows already `checking` at migration are Architect and Backend decisions (AC-7.12 states the product rule).
- No UI copy change is required (AC-7.17, PROPOSAL P20). Defaults this PRD had to choose are PROPOSALs P18 to P20. Assumptions, Open questions (19 to 21) and TL;DR updated.

### Revision r3

Round 3 of 3. Resolves the QA gate's requirement conflicts Q-6 and Q-7 (test-plan.md). The owner was not available, so both resolutions are orchestrator PROPOSALs (P16, P17), applied as defaults; the owner can change them in the morning. No scope is added and no D1 to D12 decision or P1 to P15 default changes.

- **P16** (Q-6): an undated remote-board posting that is not resolved through an ATS keeps its existing starting state, `skipped` with `unsupported_application_system` (architecture.r1, `storeOnce`: "startingState stays the same for pre-filter skips and unsupported-system skips"). It does not get `not_checked`. It is undated, so it is hidden either way, and no spend or visible count changes. AC-4.3 and AC-7.10 now say that `not_checked` applies only to a posting that would otherwise start as `checking`. The Gherkin scenarios that expected `not_checked` (posted-date.feature:166-180) are corrected by their owner.
- **P17** (Q-7): the title pre-filter is unchanged in this epic. The new families classify only titles that pass it. A title the pre-filter skips is stored as `not_software_role` with no family and is always off-target (AC-1.7), whatever families the Candidate selects. AC-1.1, AC-1.3 (fixture table) and AC-1.7 are reworded. Checked against the candidate's `isSoftwareTitle` on 2026-10-24: "Data Scientist", "Head of Data Science", "Technical Account Manager", "TAM", "Sales Architect", "Solutions Engineer" and "Member of Technical Staff" are skipped; "Data Engineer", "ML Engineer", "AI Engineer", "Solutions Architect", "Customer Architect" and "TAM Architect" pass. "Solutions Engineer" was proposed as an example in the brief, but the pre-filter skips it (slice 8, 8S.1), so it is listed as skipped. "Member of Technical Staff" leaves the `software_engineering` examples for the same reason. New backlog item: "Widen the pre-filter for opted-in families".

### Revision r2

Round 2 of 3. Resolves the Architect's `BLOCKER[product-manager]` (architecture.r1, TL;DR): prd.r1 assumed one Candidate with singleton settings, but EPIC-0002 multi-Candidate tenancy is now on `main`. Every change is a rewording to per-Candidate scope. No scope is added and no D1 to D12 decision or P1 to P15 default changes.

- **Non-goals, Assumptions, Target users**: settings are per Candidate. The values in D2 and D4 are the defaults for every Candidate, Operator included. The Operator is the Candidate this epic was written for.
- **AC-1.5, AC-1.9, AC-2.1, AC-4.1, AC-4.2, AC-4.4**: Job criteria, including target families and the seniority floor, belong to the session Candidate. A save changes only that Candidate's board.
- **AC-1.8**: Role family is a shared posting fact. A lead/management flip during evaluation applies to every Candidate who holds the posting.
- **AC-3.1, AC-3.2, AC-3.4, AC-3.6, AC-3.7, AC-3.9, AC-3.10, AC-7.10**: hidden is computed per Candidate from shared posting facts and that Candidate's Job criteria. Every count, including hidden counts, covers only the session Candidate's postings.
- **AC-4.3**: `not_checked` is per Candidate. The same posting can be `not_checked` for one Candidate and evaluated for another.
- **AC-5.6, AC-5.8**: a backfilled posted date is shared and serves every Candidate. The discovering run queues evaluation only for its own Candidate's row. Other holders see "Not checked yet" and use Check again.
- **AC-7.1, AC-7.3, AC-7.4, AC-7.5**: Check again acts on the session Candidate's postings only. Until EPIC-0002 slice D, a non-Operator's postings move to `waiting_to_be_checked` and make no model call (EPIC-0002 D13). The spend ceiling stays installation-wide until slice D.
- **AC-8.1, AC-8.2**: the migration gives every Candidate's Job criteria the default target families and floor, logs hidden counts per Candidate, and reads only the Operator's core items for the lead/management rule. The migration is `0020-role-relevance` and depends on EPIC-0002 `0016` to `0019`.
- **Future backlog "Target families in EPIC-0002 Job Preferences"**: prerequisite is EPIC-0002 slice **B2** (the fold of `job_criteria`), not "slice B". EPIC-0002 is partly built, not "planned, not built".
- **Supersessions**: the EPIC-0002 reconciliation of family exclusion and seniority is due before slice **B1**.
- **Plan change**: OVERNIGHT-PLAN step 9 ("apply re-filter migration to local eve-postgres-1, hide only") is dropped from tonight's run. The live database is at `0015-retention`, and `0020` requires EPIC-0002's `0016` to `0019` owner cutover first (backup, worker stopped, `CANDIDATE_GOOGLE_SUB` set for `migrate` only). That cutover is a morning decision for the product owner. New AC-8.6 and Risks entry record this; P5 now depends on it.

### Revision r1

Round 1 of 3. Resolves two `BLOCKER[product-manager]` items from Gherkin, aligns with the Architect's live source evidence and `not_checked` status, and answers the Designer's open questions. No new product scope. Each resolution is a PROPOSAL (P10 to P15) applied as the default tonight; the product owner can change any of them in the morning.

- **P10** (Gherkin blocker): "Check again" evaluates during the global pause; only submission waits. New AC-7.9.
- **P11** (Gherkin blocker): status model for never-evaluated and cost-paused postings, and which counts include them. AC-3.2, AC-4.3, AC-7.3, AC-7.4 revised; new AC-7.10.
- **P12** (Architect): AC-5.2 table now lists the observed fields and formats. Ashby has no `updatedAt`; Himalayas `pubDate` is epoch seconds; Remote OK `epoch` is seconds; Remotive `publication_date` has no offset and is read as UTC. AC-5.4 states how an offset-less value and the 2000-01-01 bound are read.
- **P13** (Designer Q1): "Check again" sits at page level, above the tabs. AC-7.3 revised.
- **P14** (Designer Q2): one combined count for failed and not-checked postings. AC-7.3 revised.
- **P15** (Designer Q3): the hidden-counts line always links to Job criteria, except in the all-hidden empty state; the detail notice links only for setting-driven reasons. AC-3.5, AC-3.6, AC-3.8 revised.
- AC-7.1 now names the state a posting returns to when a queued check finds it hidden (Architect's gate rule). Open questions list P10 to P15.

### Problem statement

The Job Postings board is mostly noise, and none of it is getting checked. The live database holds 2,222 Job Postings. 1,135 are skipped as `not_software_role`, and they still show on the All and "Skipped and excluded" tabs, so the Candidate, a senior software engineer, scrolls past "Hotline Paralegal" and "Marketing Operations Specialist". The pre-filter passes "Solutions Architect" and "TAM Architect" titles, which then wait for an AI check the Candidate never wanted. No posting carries the date its employer published it, so a role filled in July looks the same as one posted this morning. And all 929 `evaluation_failed` postings failed as `not_configured`, because the worker container never receives `ANTHROPIC_API_KEY` and nothing can retry them. Zero postings are ranked, so Eve can create no Application and no Activation Gate sample. This epic makes the board show only recent postings in role families the Candidate chose, at their seniority, and gives the Candidate one action to re-check failed postings once the key is in place.

### Goals

- The Candidate chooses target Role families and a seniority floor in Settings > Job criteria. Postings outside them never appear on any Job Postings tab and never reach an AI call.
- Every Job Posting shows its age once it is older than 30 days. Postings older than 60 days, or with no posted date, never appear on any tab and never reach an AI call. No posting is deleted.
- Changing target families or the seniority floor hides or shows stored postings on the next page load, with no AI call and no network fetch.
- After the product owner restarts the worker with the key, one "Check again" action re-queues every visible failed posting, within the existing spend ceiling.
- The board says how many postings are hidden and why, in one line, so an empty board is explainable.

### Non-goals

- Deleting any Job Posting, Match evidence, or Application. Hidden rows stay in full (D1, D9).
- New multi-Candidate behaviour. EPIC-0002 owns tenancy, invitations, per-Candidate Job Preferences and per-Candidate spend ceilings. This epic follows the per-Candidate scope already on `main` (EPIC-0002 A1): each Candidate has their own Job criteria and posting states, and posting facts are shared.
- AI classification of titles. Role family and seniority are decided in backend code from the title, as today (CONTEXT.md "Role family").
- A "show hidden postings" view, a per-posting "Check again" button, or changes to Role Preference ranking order.
- Live AI spend tonight (D12). The product owner restarts the worker and presses "Check again" in the morning.
- Applying migrations to the live database tonight. That needs EPIC-0002's owner cutover first (AC-8.6).

### Future backlog

- **Show hidden postings** — A toggle or tab that lists hidden postings with their hidden reason.
  - *Why it was deferred*: D1 says hidden postings never appear on any tab. A view of them is a new product decision.
  - *Why it's worth picking up*: The Candidate can audit the classifier and spot a wanted role it hid.
  - *Rough prerequisite*: This epic's hidden reasons, stored or derivable per posting.
- **Seniority floor "Senior and above"** — A third floor that also hides titles marked mid-level.
  - *Why it was deferred*: D4 keeps mid and unmarked titles. Mid markers ("Engineer II", "Intermediate") need their own word list.
  - *Why it's worth picking up*: A senior Candidate may want only senior roles once volume grows.
  - *Rough prerequisite*: The seniority marker from this epic, and data on how many visible titles are marked mid.
- **Estimated cost before "Check again"** — Show "about USD X for N postings" in the confirmation.
  - *Why it was deferred*: Needs a per-evaluation cost estimate the UI can trust.
  - *Why it's worth picking up*: 929 re-checks is a real share of the USD 50 monthly ceiling.
  - *Rough prerequisite*: Slice 7 ledger averages per `Eligibility and Match check`.
- **Per-posting "Check again"** — Retry one failed posting from its detail page.
  - *Why it was deferred*: The bulk action covers the 929 failures, which is the problem tonight.
  - *Why it's worth picking up*: Faster recovery from a single provider error.
  - *Rough prerequisite*: This epic's retry path.
- **Re-read sources for undated postings on demand** — A Candidate action that reads every enabled source once, with no AI call, to backfill posted dates.
  - *Why it was deferred*: D8 backfills on the next discovery read. An extra read path needs the per-day read limit rethought.
  - *Why it's worth picking up*: Until discovery runs, every existing posting is undated and hidden.
  - *Rough prerequisite*: This epic's backfill rule.
- **Target families in EPIC-0002 Job Preferences** — Move the target-family set and seniority floor from each Candidate's Job criteria into their Job Preferences, and offer them in onboarding.
  - *Why it was deferred*: EPIC-0002 is partly built. Its slice B2 folds Job criteria into Job Preferences; doing part of that here would decide EPIC-0002 product questions early (D3).
  - *Why it's worth picking up*: Each invitee sets their families and floor during onboarding, in one place.
  - *Rough prerequisite*: EPIC-0002 slice B2, which carries both fields over (architecture.r1, "B2 carry-over").
- **Widen the pre-filter for opted-in families** — Let titles the pre-filter skips today, such as "Data Scientist", "Technical Account Manager", "TAM", "Sales Architect" and "Solutions Engineer", reach `data_ml` or `solutions_customer` when a Candidate targets that family (P17).
  - *Why it was deferred*: The pre-filter decides once per shared posting at first store (EPIC-0002 r4), before any Candidate's settings apply. Making it depend on targets, and reclassifying stored skips, is new scope that the QA gate found after build (Q-7).
  - *Why it's worth picking up*: A Candidate who checks Data and ML or Solutions and customer engineering expects those titles. Today they never see them.
  - *Rough prerequisite*: This epic's family catalog, a decision on whether skipped titles get a stored family, and a migration that reclassifies stored `not_software_role` rows.

### Target users

Each Candidate of this installation, with their own Job criteria. The primary persona is the Operator, the installation's first Candidate (CONTEXT.md): a senior frontend and hands-on technical lead engineer in Nigeria, reviewing the board on a laptop or phone. They want the board to hold roles they would apply for, posted recently enough that the requisition is likely still open. They also act as the product owner, so they restart the worker with the key, approve the EPIC-0002 owner cutover, and decide when paid re-checks run. Invited Candidates get the same settings and hiding; their evaluations wait until EPIC-0002 slice D.

### User stories

1. As the Candidate, I want to choose which Role families Eve targets so that roles like paralegal, marketing, solutions architect, or data engineering never reach my board.
2. As the Candidate, I want intern, junior, graduate and entry-level roles hidden so that I review only roles at my level.
3. As the Candidate, I want hidden postings to cost no AI evaluation so that the spend ceiling goes to roles I might take.
4. As the Candidate, I want a changed setting to apply at once to postings Eve already stored so that I see the effect without waiting for discovery.
5. As the Candidate, I want every posting to show when its employer published it, and to see an age label once it is over 30 days old, so that I prioritise fresh roles.
6. As the Candidate, I want postings over 60 days old or with no posted date kept off my board, without losing them from my Applications, so that stale roles do not waste my time.
7. As the Candidate, I want to know how many postings are hidden and why so that an empty board does not look like a bug.
8. As the product owner, I want the worker to receive the Anthropic key from compose, and a "Check again" action for failed postings, so that I can recover the 929 failures in one step within the spend ceiling.
9. As the Candidate, I want a failed posting's message to tell me the action that actually retries it so that I am not told to paste a link that Eve will not re-check.

### Acceptance criteria

#### 1. Target Role families (D1, D2, D3)

- [ ] AC-1.1 The Role family catalog grows from nine to thirteen families. Existing keys keep their meaning, except `devops_platform`, which no longer includes platform engineering titles (AC-1.3). The title pre-filter is unchanged in this epic, and every family holds only titles that pass it (**PROPOSAL P17**). New keys (proposed names; the Architect may rename before the contract):
  - `software_engineering`: generic software engineering titles with no more specific family, including Staff and Principal engineer titles ("Software Engineer", "Senior Software Developer", "Staff Engineer", "Principal Engineer", "Développeur", "Softwareentwickler").
  - `platform_engineering`: platform engineering titles ("Platform Engineer", "Senior Platform Engineer").
  - `data_ml`: data and machine learning titles that pass the pre-filter ("Data Engineer", "Machine Learning Engineer", "ML Engineer", "AI Engineer", "Analytics Engineer", "MLOps Engineer").
  - `solutions_customer`: solutions and customer-facing architect titles that pass the pre-filter ("Solutions Architect", "Solution Architect", "Customer Architect", "TAM Architect").

  Titles the pre-filter skips, for example "Data Scientist", "Head of Data Science", "Technical Account Manager", "TAM", "Sales Architect", "Solutions Engineer" and "Member of Technical Staff", stay `not_software_role` with no family. They are off-target for every Candidate (AC-1.7), including one who targets `data_ml` or `solutions_customer`. Widening the pre-filter is backlog.
- [ ] AC-1.2 Display labels, used everywhere a family label shows (Settings, Posting filter panel, posting rows, cards and detail): Frontend (`senior_frontend`, label change only), Hands-on technical lead, Fullstack, Product engineering, Software engineering, Backend, Mobile, Platform engineering, DevOps and SRE (`devops_platform`), Engineering management (`people_management`), Data and ML, Solutions and customer engineering, Other. The Copywriter may refine wording but not merge or split families.
- [ ] AC-1.3 Classification stays in backend code from the title, with no AI call. It runs only on titles that pass the unchanged pre-filter (**PROPOSAL P17**). The stored family must match this table (the Architect writes the word lists; QA uses this table as fixtures for the stored family, which needs each title to pass the pre-filter):

  | Title | Family |
  |---|---|
  | Solutions Architect | solutions_customer |
  | TAM Architect | solutions_customer |
  | Customer Architect | solutions_customer |
  | Senior Data Engineer | data_ml |
  | Lead Machine Learning Engineer | data_ml |
  | Senior Platform Engineer | platform_engineering |
  | Site Reliability Engineer | devops_platform |
  | DevOps Engineer | devops_platform |
  | Senior Software Engineer | software_engineering |
  | Staff Engineer | software_engineering |
  | Principal Software Engineer | software_engineering |
  | Staff Frontend Engineer | senior_frontend |
  | Senior Backend Engineer | backend |
  | Lead Engineer | technical_lead |
  | Engineering Manager | people_management |
  | Senior iOS Engineer | mobile |
  | Product Engineer | product_engineering |
  | Full Stack Developer | fullstack |
  | QA Automation Engineer | other |
  | Hardware Engineer | other |

  Stored as `not_software_role` with a null family (skipped by the pre-filter, so never classified): "Data Scientist", "Technical Account Manager, Enterprise", "TAM", "Sales Architect", "Solutions Engineer". The classifier function may still return a family for these titles when called directly; the stored fact is what AC-1.7 reads.

  Precedence: `solutions_customer` and `data_ml` are decided first, before the people management and technical lead rules, because they name a discipline the Candidate excluded. Then the existing rules keep their order (people management, technical lead, fullstack, product engineering, frontend, mobile, backend). Then `platform_engineering`, then `devops_platform`, then `software_engineering`, then `other`. **PROPOSAL P9**: this moves titles such as "Data Engineering Lead" from technical_lead to data_ml.
- [ ] AC-1.4 Role Preference ranking is unchanged for every family that exists today. The four new families rank in the last tier with backend, mobile, DevOps and SRE, people management and other. A posting reclassified from `other` or `devops_platform` into a new family keeps tier 2, so its rank changes only through AC-1.3's precedence change.
- [ ] AC-1.5 Settings > Job criteria gains a "Role families" field, saved on the session Candidate's own Job criteria: one checkbox per family, in AC-1.2 order, saved with the section's existing Save button and PUT. At least one family must be checked. Saving with none is refused in the UI with a field message and by the API with 400 `bad_request` and a field-level error. Nothing changes on refusal.
- [ ] AC-1.6 The default and migrated target set (D2), for every Candidate including the Operator, is: Frontend, Hands-on technical lead, Fullstack, Product engineering, Software engineering, Backend, Mobile, Platform engineering, Engineering management. Not targeted by default: DevOps and SRE, Data and ML, Solutions and customer engineering, Other. **PROPOSAL P3**: Engineering management is the whole `people_management` family, which also holds Director, VP and Head of Engineering titles.
- [ ] AC-1.7 A titled posting is **off-target** for a Candidate when its Role family is not in that Candidate's target set. A posting skipped as `not_software_role` is always off-target, whatever families are selected. This includes data and solutions titles the pre-filter skips, such as "Data Scientist" or "Technical Account Manager", for a Candidate who targets `data_ml` or `solutions_customer` (**PROPOSAL P17**). An untitled posting is never off-target (no title, no evidence; matches the pre-filter's "unknown titles pass").
- [ ] AC-1.8 The Role family used by AC-1.7 is set from the title when the posting is first stored, before any evaluation. Evaluation may change it only between `technical_lead` and `people_management`, using the existing core-responsibility rule (`classifyRoleFamily`). No other evaluation output changes a family. Role family is a shared posting fact, not a per-Candidate one: a flip made while evaluating for one Candidate applies to every Candidate who holds the posting, because the rule reads responsibilities extracted from the posting itself.
- [ ] AC-1.9 The API accepts only known family keys in the session Candidate's target set, each at most once. Unknown keys, duplicates, a non-array, or an empty array return 400 `bad_request` with a field-level error, and nothing changes.

#### 2. Seniority floor (D4)

- [ ] AC-2.1 Settings > Job criteria gains a "Seniority" field with two options: "Show all levels" and "Hide intern, junior, graduate and entry-level roles". The second is the default and the migrated value for every Candidate (D4). Saved with the same Save button and PUT, on the session Candidate's Job criteria.
- [ ] AC-2.2 A titled posting is **below the seniority floor** for a Candidate when that Candidate's floor hides entry levels and its title has an entry-level marker and no mid-or-higher marker. Entry-level markers, whole words after `foldForKeywords`: intern, internship, junior, jr, graduate, grad, new grad, entry level, entry-level, apprentice, apprenticeship, trainee, stagiaire, alternance, becario, becaria, pasante, praktikant, praktikantin, werkstudent, werkstudentin. Mid-or-higher markers: mid, mid-level, intermediate, senior, sr, staff, principal, lead.
- [ ] AC-2.3 Fixtures: "Junior Frontend Developer", "Jr. Software Engineer", "Software Engineering Intern", "Graduate Software Engineer", "Entry-Level Developer", "Apprentice Developer" are below the floor. "Internal Tools Engineer", "International Payments Engineer", "Senior/Junior Developer", "Mid-level Engineer", "Software Engineer", "Associate Software Engineer", "Software Engineer I" are not. **PROPOSAL P1**: "Associate" and level "I" titles stay visible.
- [ ] AC-2.4 An untitled posting is never below the floor.

#### 3. Hidden postings on the board (D1, D7, D9)

- [ ] AC-3.1 A posting is **hidden** when any of these holds: off-target (AC-1.7), below the seniority floor (AC-2.2), undated (AC-5.5), or older than 60 days (AC-6.2). Hidden is per Candidate: it is derived from the stored posting facts (shared by every Candidate), that Candidate's current Job criteria and the current WAT date. It is not a posting status. The same posting can be hidden for one Candidate and visible for another. A hidden posting keeps its status, skip reason, Match evidence, technologies and text unchanged, so it reappears exactly as it was when it stops being hidden.
- [ ] AC-3.2 Every board, list and count below covers only the session Candidate's postings. Postings hidden for that Candidate never appear on the Ranked, Skipped and excluded, or All tabs, on any page, under any Posting filter. They are excluded from `totalCount`, from `waitingToBeCheckedCount`, from the "Check again" count (AC-7.3), and from the counts behind the EPIC-0004 criteria empty state (AC 6.3 there). Which visible statuses each count includes is set by AC-7.10.
- [ ] AC-3.3 Rank numbers are computed over the session Candidate's visible ranked postings only. A ranked posting that becomes hidden leaves the Ranked tab, and every visible posting below it moves up one rank. The order rule is otherwise unchanged (EPIC-0001 slice 8, 8K).
- [ ] AC-3.4 Every Job Postings page response carries hidden counts by reason, computed over all of the session Candidate's postings and ignoring the tab, the Posting filter and the cursor. Each hidden posting is counted once, under its first reason in this order: off-target, below seniority floor, undated, older than 60 days.
- [ ] AC-3.5 When at least one posting is hidden, the board shows one line with the total and the reasons, for example "1,293 postings hidden: 1,247 off-target roles, 12 entry-level, 34 older than 60 days." Reasons with a zero count are left out. The line links to Settings > Job criteria, whatever the mix of reasons, including when every hidden posting is undated or older than 60 days (**PROPOSAL P15**). It lists no posting. The Copywriter owns the final text. The line is absent when nothing is hidden.
- [ ] AC-3.6 When a tab is empty and postings are hidden, the AC-3.5 line shows with the tab's existing empty state. When the session Candidate has no visible posting on any tab and no Posting filter is on, the all-hidden empty state shows: it says Eve holds postings but shows none, says when most are hidden for a missing date that dates fill in on the next source read, and offers one link to Job criteria. In that state the AC-3.5 line shows without its own link, so the page has one link to Job criteria, not two (**PROPOSAL P15**). Copywriter owns the text.
- [ ] AC-3.7 The Posting filter panel lists only the session Candidate's target families. A URL that names a non-target family, for example `families=other`, is accepted, returns no postings, and shows the existing "No postings match these filters" empty state. A cursor issued before a Job criteria save keeps working under EPIC-0001 8P.7 rules: postings that became hidden are not returned by later pages.
- [ ] AC-3.8 The posting detail page of a posting hidden for the session Candidate opens by direct link and from any Application, Activation Gate sample or email that links to it (D9). It shows a notice naming the first hidden reason, for example "Hidden from your board: posted more than 60 days ago." For off-target and below-seniority-floor reasons the notice links to Settings > Job criteria. For undated and older-than-60-days reasons it has no link, because no setting changes them (**PROPOSAL P15**). It shows no rank. It offers no action that creates a new Application from that posting.
- [ ] AC-3.9 No new Application, Manual Application, or Activation Gate sample is created for a Candidate from a posting hidden for that Candidate. A queued automatic Application whose posting is hidden is dropped before submission by the same check that drops postings no longer ranked (EPIC-0001 AC 6.2, EPIC-0004 AC 5.8). Submitted, Uncertain, Blocked and Manual Applications and samples already shown for review are unchanged and keep their link to the posting.
- [ ] AC-3.10 Postings hidden for the summary's Candidate (the Operator, until EPIC-0002 sends summaries to others) are left out of the daily summary email's skipped and failure lists. The summary gains no new line.
- [ ] AC-3.11 A source that lists a hidden posting again does not store a second row. The existing requisition-key uniqueness holds (D1 tombstone). Hiding clears no column.

#### 4. Settings changes apply to stored postings (D5)

- [ ] AC-4.1 A successful Job criteria save by a Candidate that changes the target families or the seniority floor makes no AI call, no network fetch and records no spend. The next Job Postings page load reflects the new settings for every posting that Candidate holds. No other Candidate's board changes.
- [ ] AC-4.2 Changing only target families or the seniority floor does not change any posting's status for any Candidate, skip reason or Match evidence, and does not re-run the EPIC-0004 re-decision. The save still follows EPIC-0004 AC 1.1 to 1.4 (one Save, CSRF, toast, last save wins, failure keeps unsaved input).
- [ ] AC-4.3 A posting that was hidden for a Candidate when stored for them is not evaluated for them and gets status `not_checked` for that Candidate (**PROPOSAL P11**; the Architect's status). This applies only to a posting that would otherwise start as `checking`. A pre-filter skip keeps `skipped` / `not_software_role`, and a posting with no supported application system, including an undated remote-board posting not resolved through an ATS, keeps `skipped` / `unsupported_application_system` (**PROPOSAL P16**; architecture.r1, `storeOnce`). Both stay hidden while undated or off-target. Status is per Candidate: the same posting can be `not_checked` for one Candidate and evaluated for another. When a save makes it visible, it shows on the All tab only, with a "Not checked yet" state that reads differently from the failed "Not checked" state (Designer and Copywriter own the label). It is not sent for evaluation by the save. "Check again" (AC-7.3) sends it. While it is hidden it keeps `not_checked` and appears nowhere.
- [ ] AC-4.4 Example: with defaults, "Senior Data Engineer" is hidden for the Operator. The Operator checks Data and ML and saves. On reload it shows on All (as "Not checked yet" if never evaluated, or with its stored status if it was evaluated before). The Candidate unchecks Data and ML and saves. On reload it is hidden again, its status unchanged. Throughout, another Candidate holding the same posting sees it according to their own Job criteria.

#### 5. Posted date (D6, D7, D8)

- [ ] AC-5.1 Every Job Posting stores a **posted date**, shared by every Candidate who holds it: the instant its source says the employer first published the posting. It also stores the basis: `published` or `updated`.
- [ ] AC-5.2 Source fields, in order of preference. The first present, valid field wins. Field names and formats below were observed in live responses on 2026-10-24 (architecture.md, "Verified source fields") (**PROPOSAL P12**). A source that turns out to have no date field leaves its postings undated.

  | Source | Published field (basis `published`), observed format | Fallback (basis `updated`) |
  |---|---|---|
  | Greenhouse board and job API | `first_published`, ISO-8601 with offset | `updated_at`, ISO-8601 with offset |
  | Lever postings API | `createdAt`, number, epoch milliseconds | none (no updated field exists) |
  | Ashby job board API | `publishedAt`, ISO-8601 with milliseconds and offset | none in observed responses (no `updatedAt` key). The reader may accept an `updatedAt` if one ever appears; today the fallback never applies. |
  | Himalayas | `pubDate`, number, epoch **seconds** | none |
  | Remote OK | `date`, ISO-8601 with offset; else `epoch`, number, epoch seconds | none |
  | Remotive | `publication_date`, ISO-8601 date-time with **no offset**, read as UTC | none |
  | We Work Remotely RSS | `pubDate`, RFC 822 with offset | none |

  Himalayas also sends `expiryDate`; it is ignored. Remotive stays unread until the Candidate has written permission (existing rule); the field is specified so it works when reading starts.

  A remote-board posting resolved through an ATS (`resolveThroughAts`) uses the board's published date when present, else the ATS fields. A pasted link uses the ATS fields from its lookup.
- [ ] AC-5.3 **PROPOSAL P4**: when a source gives only an updated date, Eve uses it as the posted date with basis `updated`, because it is the latest evidence that the posting was live. Rows and the detail page then say "Updated N days ago" instead of "Posted N days ago". An updated date can make an old posting look younger; this is accepted.
- [ ] AC-5.4 A parsed value is invalid, and the posting stays undated, when it is not a real date or instant, is before 2000-01-01, or is more than 24 hours after the moment Eve read the source. A value up to 24 hours ahead is stored as the read moment. A date-only value (no time) means 00:00 WAT on that calendar date. A date-time with no offset is read as UTC (**PROPOSAL P12**; at most one hour off, which matters only on a 30- or 60-day boundary). The lower bound compares calendar dates: a date-only "2000-01-01" is valid and stored as 1999-12-31T23:00Z.
- [ ] AC-5.5 A posting with no valid posted date is **undated** and hidden (D7). Pasted links follow the same rule. **PROPOSAL P2**: exempt pasted links from the undated and off-target rules, because the Candidate chose them. Until the owner decides, the rule applies and the paste result shows the hidden reason (AC-5.7).
- [ ] AC-5.6 Backfill (D8). When a discovery run reads a source and finds a posting already stored with no posted date, Eve writes the parsed posted date and basis to the stored posting and changes nothing else on it. The date is shared, so it applies at once for every Candidate who holds the posting, whichever Candidate's discovery run read it. A stored posted date is never overwritten. A posting its source no longer lists stays undated and hidden. (r4) Re-pasting the exact stored link still triggers no fetch (EPIC-0001), so it backfills nothing. Pasting a different link that resolves through an ATS lookup to the same requisition reads its posted date and backfills it under this rule (AC-5.8).
- [ ] AC-5.7 The paste-a-link result for a hidden posting, new or known, says it was saved and names the first hidden reason, for example "Saved, but hidden: no posted date." (Copywriter).
- [ ] AC-5.8 When a backfill makes a posting visible for the discovering run's Candidate (the Operator, until EPIC-0002 slice C), and that Candidate's row is `not_checked`, that run queues evaluation for that Candidate only, like a newly stored posting, under the spend ceiling. Other Candidates holding the posting are not queued: their row stays `not_checked`, shows "Not checked yet" once visible to them, and counts toward their own "Check again".

  (r4, owner decision 2026-10-29, FU-4, merged PR #60) The same rule applies on the paste path. When an Operator re-paste of a known posting backfills its posted date (AC-5.6) and that makes the Operator's `not_checked` row visible, the paste claims the row to `checking` and evaluates it right away, the same as a new paste: the response returns `created: false` with status `checking`, and the evaluation runs as for a new paste, with no worker job. Cost pause: the row then moves to `waiting_to_be_checked`, with no model call and no spend. Global pause: the evaluation runs; only submission waits (AC-7.9). The claim is a conditional update, so repeated or concurrent re-pastes start exactly one evaluation. A re-paste that claims nothing (the row is already ranked, skipped, failed or waiting, or the backfilled date still leaves the posting hidden) starts no evaluation and makes no model call. An invitee's re-paste that backfills and claims their row moves it to `waiting_to_be_checked` and starts no evaluation until EPIC-0002 slice D (D13).

#### 6. Posting age (D9, D10)

- [ ] AC-6.1 Age in days is the number of calendar days between the posted date's WAT date and today's WAT date (Africa/Lagos, UTC+1, no daylight saving; CONTEXT.md). The server computes it; the browser's time zone has no effect. Example: posted 2026-09-23 23:30 WAT is age 0 at 2026-09-23 23:59 WAT and age 1 at 2026-09-24 00:00 WAT.
- [ ] AC-6.2 A posting is **older than 60 days**, and hidden, when its age is 61 or more. Age 60 is visible.
- [ ] AC-6.3 A posting whose age is 31 or more shows an age label on its Job Postings table row, its mobile card, and its detail page, for example "Posted 45 days ago" (or "Updated 45 days ago" for basis `updated`). Age 30 shows no label on rows and cards. The Copywriter owns the text; the label is text, not colour alone (DESIGN.md).
- [ ] AC-6.4 The detail page of every dated posting shows its posted date as a WAT calendar date, whatever its age.
- [ ] AC-6.5 Age is recomputed on every read. No job runs at midnight. A posting crosses 30 and 60 days by the passing of WAT days alone.
- [ ] AC-6.6 Boundaries, at today = 2026-10-24 WAT: posted 2026-09-24 (age 30) is visible with no label; 2026-09-23 (age 31) is visible with a label; 2026-08-25 (age 60) is visible with a label; 2026-08-24 (age 61) is hidden.

#### 7. Evaluation of hidden postings, and evaluation repair (D1, D9, D11, D12)

- [ ] AC-7.1 A hidden posting is never sent to the model. Every path that sends a posting for evaluation (discovery run, pasted link, cost-pause release, "Check again") checks visibility for the Candidate it evaluates for, immediately before the model call. If the posting is hidden then, the path makes no model call, reserves no spend, and leaves the posting's status and evaluation data as they were before the attempt: a posting queued from `evaluation_failed` returns to `evaluation_failed` with its failure kind, a posting queued from `not_checked` or newly stored returns to (or gets) `not_checked`, and a `waiting_to_be_checked` posting stays waiting. A model call already in flight when a posting becomes hidden finishes and its verdict is recorded normally.
- [ ] AC-7.2 Compose gives the worker `ANTHROPIC_API_KEY: ${ANTHROPIC_API_KEY:-}` and `ANTHROPIC_MODEL: ${ANTHROPIC_MODEL:-claude-haiku-5-5}`, the same sources and default as the api. The key still lives only in the server environment (CONTEXT.md). No other worker setting changes. Tonight's change ships in code; the owner restarts the worker.
- [ ] AC-7.3 The Job Postings page has a "Check again" action. It acts for the session Candidate only. It re-queues every posting visible to that Candidate whose status for that Candidate is `evaluation_failed`, of any failure kind, `not_checked` (AC-4.3), or (r4) stuck `checking` (AC-7.11). No other Candidate's postings, statuses or queued checks change. It sits at page level, above the tabs, and is the same on every tab and under every Posting filter, because it ignores both (**PROPOSAL P13**). It shows when at least one such posting exists, with one combined count of failed and not-checked postings (**PROPOSAL P14**). It asks for confirmation that names the count and says each check uses AI spend (Copywriter). The page does not try to detect whether the worker has the key; it shows the action whenever the count is above zero.
- [ ] AC-7.4 "Check again" sends each posting through the normal evaluation path: one metered model call each, reserved against the existing installation-wide monthly ceiling (slice 7). The ceiling stays installation-wide until EPIC-0002 slice D adds per-Candidate ceilings. Until slice D, only the Operator's postings are evaluated (EPIC-0002 D13): "Check again" pressed by any other Candidate moves their counted postings to `waiting_to_be_checked`, makes no model call and spends nothing; they wait until slice D. When the ceiling stops a reservation, or the cost pause is already on, the posting gets status `waiting_to_be_checked` as today and waits until the cost pause ends; when it ends, only the Operator's visible waiting postings are released (AC-7.1). Hidden postings are not queued. No new budget, cap or price is added.
- [ ] AC-7.5 Pressing "Check again" twice, or while earlier checks are still queued, queues each of the session Candidate's postings at most once. The response returns the number of that Candidate's postings newly claimed (for a non-Operator before slice D, the number moved to waiting). The action is a CSRF-protected write, like other dashboard writes.
- [ ] AC-7.6 If a precondition is still missing (key not configured, provider not approved, no approved Career Profile), each posting fails again with the same failure kind and no spend, as today. The action does not hide this: the failure lines (AC-7.7) still say what to fix.
- [ ] AC-7.7 Failure lines never say "Paste the link again later." For `provider_error`, `invalid_output` and `timed_out`, the line names "Check again" as the retry. For example "Not checked: Anthropic didn't answer. Use Check again on Job Postings to retry." `not_configured`, `not_approved`, `no_career_profile` and `posting_unavailable` keep lines that name the cause, and the `not_configured` line no longer implies the Candidate can fix it in the dashboard. The Copywriter owns final text.
- [ ] AC-7.8 No test or verification step in this epic makes a live Anthropic call or records real spend (D12). Tests use the existing model gateway fakes.
- [ ] AC-7.9 **PROPOSAL P10**: during the global pause, "Check again" is accepted and its postings are evaluated, as for a pasted link (CONTEXT.md: evaluation proceeds during the global pause; only submission waits). A posting it ranks can feed an automatic Application only after resume, under the existing rules. During the cost pause the AC-7.4 rule applies instead: queued, no model call, wait.
- [ ] AC-7.10 **PROPOSAL P11**: status and counts for postings not yet evaluated. Status and counts are per Candidate. Each posting visible to the session Candidate is in exactly one row of this table, so no posting is counted twice.

  | Situation | Status | Tab | `waitingToBeCheckedCount` | "Check again" count |
  |---|---|---|---|---|
  | Hidden when stored, never evaluated, and would otherwise start as `checking` (also after a queued check found it hidden) | `not_checked` | All only, once visible | no | yes, once visible |
  | Skipped when stored (pre-filter, or no supported application system, including an undated remote-board posting not resolved through an ATS; **PROPOSAL P16**) | `skipped`, reason unchanged | as today, once visible | no | no |
  | Queued by "Check again", discovery, backfill or paste; job pending or running, and not stuck | `checking` | as today | no | no |
  | (r4) Stuck: `checking` for more than 15 minutes with no evaluation running (AC-7.11) | `checking` | as today | no | yes |
  | Queued, then stopped by the cost pause | `waiting_to_be_checked` | as today | yes | no |
  | Evaluation failed, any kind | `evaluation_failed` | as today | no | yes |

  Postings hidden for the session Candidate count in none of these, whatever their status (AC-3.2). A non-Operator's "Check again" before EPIC-0002 slice D moves counted postings straight to `waiting_to_be_checked` (AC-7.4). Pressing "Check again" moves counted postings to `checking`, so the count drops by the number queued; a posting the cost pause then stops moves to `waiting_to_be_checked` and joins that count instead.

#### 7a. Stuck `checking` recovery (r4, owner decision 2026-10-29 17:29Z)

- [ ] AC-7.11 A Candidate's posting is **stuck** when all of these hold: its status for that Candidate is `checking`; it entered `checking` more than 15 minutes ago (AC-7.12); and no evaluation of that (Candidate, posting) pair is running now, meaning the per-pair evaluation advisory lock (threat model TM-04, `exclusiveEvaluation`) is not held. A `checking` posting at exactly 15 minutes, or one whose evaluation holds the lock however long it has run, is not stuck. Stuck is derived when read; it is not a new status, and the row keeps `checking` and its stored `evaluation_failure` until it is re-queued or evaluated.
- [ ] AC-7.12 The 15 minutes run from the last time the row moved into `checking`: first store as `checking`, a backfill claim (AC-5.8, paste or discovery), a "Check again" claim, a stuck re-queue (AC-7.13, AC-7.14), or the evaluator's own move into `checking`. Every such move restarts the 15 minutes. Today no stored value records this (Revision r4, timestamp finding): the Architect and Backend add one and choose its name and write points. Rows already `checking` when that change ships must become stuck no later than 15 minutes after it ships, if no evaluation holds their lock; the Architect chooses the backfilled value.
- [ ] AC-7.13 "Check again" (AC-7.3) claims the session Candidate's visible stuck postings with its other counted postings, in the same transaction, under the same rules: the Operator's claimed postings get one evaluation job each; before EPIC-0002 slice D a non-Operator's stuck postings move to `waiting_to_be_checked` with no job, no model call and no spend (D13, AC-7.4). The response's `queued` count includes them. A `checking` posting that is not stuck is not claimed and not counted.
- [ ] AC-7.14 The scheduled discovery run (daily, 08:00 WAT, `DISCOVERY_CRON`) re-queues its Candidate's stuck postings (the Operator, until EPIC-0002 slice C): each visible stuck posting gets one evaluation job, through the normal evaluation path. **PROPOSAL P18**: this happens on every scheduled run, including when the source read does not start (employer list not approved, global pause), because recovery reads no source and evaluation proceeds during the global pause (AC-7.9). The run logs the number re-queued. It re-queues no other Candidate's postings; an invitee's stuck posting is recovered only by their own "Check again", which moves it to `waiting_to_be_checked` (AC-7.13).
- [ ] AC-7.15 Stuck recovery never sends a hidden posting to the model (AC-7.1). **PROPOSAL P19**: the scheduled run returns a stuck posting hidden for its Candidate to the state AC-7.1 names, `evaluation_failed` with its stored failure kind when it has one, else `not_checked`, with no job, no model call and no spend, so a hidden posting does not stay `checking` with no way out. "Check again" ignores hidden stuck postings, as it ignores every hidden posting (AC-3.2).
- [ ] AC-7.16 Cost and duplicates are unchanged. Each re-queued posting reserves against the existing installation-wide monthly ceiling; during the cost pause, or when a reservation is refused, it moves to `waiting_to_be_checked` as today (AC-7.4). No new budget, cap or price is added. A posting re-queued twice, by any mix of "Check again" presses, scheduled runs, pastes and backfills, sequential or concurrent, produces exactly one evaluation (one model call, one spend reservation): a second job finds the evaluation running (lock held) or finished (status no longer `checking`) and does nothing. A re-queue that races an evaluation already holding the lock claims nothing.
- [ ] AC-7.17 No UI copy changes. A stuck posting shows the same "Checking" state as any `checking` posting. The "Check again" panel text (`postings.checkAgain.panel.text`, "{n} postings on your board haven't been checked."), dialog and toasts stay true when the count includes stuck postings, so no slot changes. The detail page's 10-minute polling message, C-ERR-4 (`jobPostingCopy.pollTimedOut`, "This is taking longer than usual. Refresh later to see the result."), also stays: it shows before a posting can become stuck, and the "Check again" panel on Job Postings shows the stuck posting in its count. **PROPOSAL P20**: no change to C-ERR-4. If the owner wants the detail page to point a stuck posting at "Check again", that is a new variant of C-ERR-4 for the posting detail page only, owned by the Copywriter. If the Designer decides a stuck posting needs its own label, that is a new slot under the posting status labels and goes to the Copywriter.

#### 8. Migration and re-filter of existing rows (D5, D8)

- [ ] AC-8.1 One migration adds the posted date and basis (null for every existing row), the `not_checked` status value (AC-7.10; no existing row is moved to it), the stored seniority marker, and the target-family set and seniority floor on every Candidate's Job criteria, each with the defaults per AC-1.6 and AC-2.1 (the Operator's included). It deletes no row and clears no column. It is `0020-role-relevance` and runs after EPIC-0002 `0016` to `0019`.
- [ ] AC-8.2 The migration recomputes the Role family of every titled posting with the AC-1.3 classifier, using stored core responsibilities for the technical lead and people management rule where the posting was evaluated. Only the Operator has evaluations before EPIC-0002 slice D, so only the Operator's core responsibilities are read. It writes the seniority marker for every titled posting. Postings skipped as `not_software_role` keep a null family. The migration logs counts per family before and after, and the count hidden per reason for each Candidate.
- [ ] AC-8.3 The migration changes no posting's status, skip reason, Match evidence or technologies.
- [ ] AC-8.4 Expected effect on the live database, once migrated: every existing posting is undated after the migration, so every posting is hidden for every Candidate until a discovery run backfills dates (AC-5.6). The board shows the AC-3.5 line. This is the approved D7/D8 behaviour, recorded here so nobody files it as a bug (see Risks).
- [ ] AC-8.5 A test seeds the live distribution shape (`not_software_role` skips, `unsupported_application_system` skips, `evaluation_failed` `not_configured` rows with "Solutions Architect" and "TAM Architect" titles) and checks AC-8.2, AC-8.3, and that "Hotline Paralegal" and "Marketing Operations Specialist" are hidden as off-target. It also seeds a second Candidate with different Job criteria and checks that each Candidate's hidden counts follow their own settings.
- [ ] AC-8.6 This run does not apply any migration to the live database `eve-postgres-1`. It is at `0015-retention`, and `0020` requires EPIC-0002's `0016` to `0019` owner cutover first (verified backup, worker stopped, `CANDIDATE_GOOGLE_SUB` set for `migrate` only and unset afterwards). OVERNIGHT-PLAN step 9 is dropped. The product owner decides in the morning whether to run the cutover and `0016` to `0020` in one `migrate` run. Verification uses test databases only.

#### 9. Performance

- [ ] AC-9.1 With 5,000 stored postings, a Job Postings page request, including hidden counts, stays within the slice 8 p95 on the production VPS. A Job criteria save that changes families or the floor finishes within EPIC-0004 AC 5.5's 5 seconds.

### Supersessions

Downstream agents update these, not work around them:

- **EPIC-0004 AC 6.2** ("All shows every posting"): All shows every visible posting. Hidden postings appear on no tab.
- **EPIC-0004 r3 D2** ("No retry path is added"; "Paste the link again later" out of scope): superseded by AC-7.3 to AC-7.7.
- **EPIC-0001 slice 8, 8S.6** (a `not_software_role` posting shows on the Skipped and excluded tab): it is now always hidden (AC-1.7). The skip reason stays stored.
- **EPIC-0001 slice 8 8R** and **EPIC-0002 R4-1** (nine families, "no family is added"): the catalog is thirteen families (AC-1.1). `devops_platform` no longer includes platform engineering. EPIC-0002's D16 "Frontend" label lands here early.
- **EPIC-0002 slice B1 excluded families** (`excludedRoleFamilies`, shown as skipped): this epic hides off-target postings entirely (D1). EPIC-0002's PM reconciles before slice B1, including the seniority floor against `seniorityLevels`: a non-target family here maps to an excluded family there, and the tab question is reopened then.
- **EPIC-0002 seniority** (accepted levels junior to principal; unmarked titles Unverified): compatible. This floor equals accepted levels {mid, senior, staff, principal} with unmarked titles kept.
- **CONTEXT.md**: "Role family" lists thirteen families; "Job criteria" adds target Role families and the seniority floor; add **Posted date** (when the source says the employer published the Job Posting; basis published or updated) and **Hidden posting** (a stored Job Posting kept off every board tab and out of evaluation because it is off-target, below the seniority floor, undated, or older than 60 days; never deleted; _Avoid_: deleted, archived, excluded). Owned by the orchestrator as a follow-up, not part of this file.

### Risks

- **Live database cannot take the migration without the owner cutover.** The live DB is at `0015-retention`; `0020` needs EPIC-0002 `0016` to `0019` first (AC-8.6). Until the owner approves and runs that cutover, the live board shows none of this epic's behaviour. *Mitigation*: morning decision; the cutover steps are in architecture.r1, "Operational notes for DevOps".
- **Empty board until discovery runs.** All 2,222 rows are undated after the migration (AC-8.4). Backfill needs a discovery read, which runs only when the employer list is approved or through the development run with `ignoreApproval`. If neither happens, the board stays empty. *Mitigation*: AC-3.5 explains it; the owner runs discovery in the morning, after the cutover (PROPOSAL P5).
- **Undated sources.** If a source has no date field, all its postings are hidden. *Mitigation*: AC-5.2 makes the Architect verify each field on a live response first and record any source that has none.
- **Pasted links and tombstoned rows the sources no longer list stay hidden forever.** Accepted under D7 and D8. Applications keep their link (AC-3.8).
- **Classifier errors hide wanted roles.** A wanted title in a non-target family disappears without a trace in any list. *Mitigation*: per-reason counts (AC-3.4), the AC-1.3 fixture table, and the "Show hidden postings" backlog item.
- **Retry spend.** Re-checking the visible failures uses real AI spend. *Mitigation*: AC-7.4 reserves every call against the existing ceiling, and the owner, not this run, presses the button (D12).

### Assumptions

- Per-Candidate scope as merged in EPIC-0002 A1: each Candidate has their own Job criteria row and posting states; posting facts (title, family, seniority marker, posted date) are shared. Target families and the floor live on each Candidate's Job criteria (EPIC-0004 storage) so EPIC-0002 slice B2 can move them into Job Preferences without a change in meaning.
- Until EPIC-0002 slice C, discovery runs as the Operator; until slice D, only the Operator's postings are evaluated and the spend ceiling is installation-wide.
- "Cards" in D10 means the mobile layout of the Job Postings list. The detail page also shows the label.
- "Older than 1 month" and "2 months" in the request mean 30 and 60 days (D9, D10, and this task's brief).
- The source field names and formats in AC-5.2 were confirmed by the Architect against live responses on 2026-10-24 (r1). A source may change its fields later; a missing or invalid field leaves postings undated (AC-5.4, AC-5.5).
- Hiding is cheap to derive at read time for up to 5,000 rows. The Architect may store derived flags instead, as long as AC-3.1 and AC-4.1 hold.
- The seniority marker and the store-time family need only the title, which every source provides when it has one.
- (r4) "No evaluation running" means the per-(Candidate, posting) advisory lock that `exclusiveEvaluation` takes is not held (`discovery.repository.ts`). A queued pg-boss job that has not started does not hold the lock, so a posting whose job sits in the queue longer than 15 minutes counts as stuck; re-queuing it is safe because AC-7.16 keeps one evaluation per posting.
- (r4) The owner's "scheduled discovery run" is `discovery.daily` (08:00 WAT). The every-minute `spend.tick` is not a discovery run and gains no stuck recovery in this amendment. A stuck posting can therefore wait up to about 24 hours for automatic recovery; "Check again" recovers it at once.
- (r4) FU-4's paste-path evaluation runs in the api process after the response, as a new paste does; it queues no worker job (REG-001).

### Open questions

None blocking. Each PROPOSAL below is applied as written unless the product owner changes it in the morning.

1. **P1 (non-blocking)**: "Associate" and level "I" titles stay visible (AC-2.3).
2. **P2 (non-blocking)**: Should pasted links be exempt from the undated and off-target rules? Default: no exemption; the paste result names the hidden reason (AC-5.5, AC-5.7).
3. **P3 (non-blocking)**: Engineering management is the whole `people_management` family, including Director, VP and Head of Engineering (AC-1.6).
4. **P4 (non-blocking)**: An updated-only date counts as the posted date, labelled "Updated" (AC-5.3).
5. **P5 (non-blocking)**: After the migration, the owner runs one discovery read to backfill dates; otherwise the board stays empty (AC-8.4). In r2 this depends on the owner first approving the EPIC-0002 `0016` to `0019` cutover (AC-8.6).
6. **P6 (non-blocking)**: The seniority floor offers two options only; "Senior and above" is backlog (AC-2.1).
7. **P7 (non-blocking)**: The Posting filter panel lists only target families (AC-3.7).
8. **P8 (non-blocking)**: `devops_platform` keeps its key and narrows to DevOps and SRE, so old URLs keep working; platform engineering gets a new key (AC-1.1).
9. **P9 (non-blocking)**: Data and ML and Solutions families take precedence over the lead and management rules (AC-1.3).
10. **P10 (non-blocking, r1)**: "Check again" evaluates during the global pause; only submission waits, as for pasted links. The cost pause still stops evaluation (AC-7.9). Default applied tonight; the owner can change it in the morning, for example to refuse "Check again" while the global pause is on.
11. **P11 (non-blocking, r1)**: A posting hidden at store time gets status `not_checked`; once visible it shows on All only, as "Not checked yet", counts toward "Check again" and not toward `waitingToBeCheckedCount`. A Check-again posting stopped by the cost pause is `waiting_to_be_checked`, counts toward `waitingToBeCheckedCount` and not toward "Check again" (AC-4.3, AC-7.10). Default applied tonight; the owner can change it in the morning.
12. **P12 (non-blocking, r1)**: AC-5.2 uses the observed fields. Ashby has no updated fallback; Himalayas `pubDate` and Remote OK `epoch` are epoch seconds; Remotive's offset-less `publication_date` is read as UTC; the 2000-01-01 bound compares calendar dates (AC-5.2, AC-5.4). Default applied tonight; the owner can change it in the morning.
13. **P13 (non-blocking, r1)**: "Check again" sits at page level above the tabs, not inside the All tab, because it ignores tab and filter. It shows whenever the count is above zero; the page cannot detect the worker key (AC-7.3). Default applied tonight; the owner can change it in the morning.
14. **P14 (non-blocking, r1)**: "Check again" shows one combined count of failed and not-checked postings, not two (AC-7.3). Default applied tonight; the owner can change it in the morning.
15. **P15 (non-blocking, r1)**: The hidden-counts line always links to Job criteria, even when only undated or old postings are hidden; in the all-hidden empty state the line drops its link and the empty state carries the one link. The detail-page hidden notice links to Job criteria only for off-target and below-floor reasons (AC-3.5, AC-3.6, AC-3.8). Default applied tonight; the owner can change it in the morning.
16. **P16 (non-blocking, r3, orchestrator)**: An undated remote-board posting not resolved through an ATS keeps `skipped` / `unsupported_application_system`, not `not_checked`. It is hidden either way; no spend or visible count changes (AC-4.3, AC-7.10). Default applied; the owner can change it in the morning.
17. **P17 (non-blocking, r3, orchestrator)**: The title pre-filter is unchanged in this epic. `data_ml` and `solutions_customer` hold only titles that pass it ("Data Engineer", "ML Engineer", "Solutions Architect", "Customer Architect", "TAM Architect"). "Data Scientist", "Technical Account Manager", "TAM", "Sales Architect" and "Solutions Engineer" stay `not_software_role` and off-target for everyone (AC-1.1, AC-1.3, AC-1.7). Widening the pre-filter is backlog. Default applied; the owner can change it in the morning.
18. **Cutover (non-blocking for this run, r2)**: Does the owner approve EPIC-0002's owner cutover and the `0016` to `0020` migrate run on `eve-postgres-1`? Default: not applied tonight; OVERNIGHT-PLAN step 9 dropped (AC-8.6).

19. **P18 (non-blocking, r4)**: The scheduled discovery run re-queues stuck postings even when the source read does not start (employer list not approved, global pause), because recovery reads no source and evaluation proceeds during the global pause (AC-7.14). The cost pause still stops each evaluation (AC-7.16). Default applied; the owner can change it.
20. **P19 (non-blocking, r4)**: A stuck posting that is hidden for the run's Candidate returns to `evaluation_failed` (kind kept) or `not_checked`, with no model call, instead of staying `checking` (AC-7.15). Default applied; the owner can change it.
21. **P20 (non-blocking, r4)**: No copy change for stuck postings; C-ERR-4 on the detail page and the "Check again" panel text stay as built (AC-7.17). Default applied; the owner can change it.
22. **Timestamp column (blocking for the Architect and Backend before stuck recovery is built, r4)**: `candidate_posting` records no time of entering `checking`. The Architect names the column, its write points (AC-7.12) and the value for rows already `checking` at migration.

### Cost reporting

Mode: reporting_only. Whole-feature estimate: **Estimate unavailable**. This PRD session has no model pricing, token telemetry, or attempt history for the planned roles, so no defensible range exists. Actual cost unavailable. Live AI spend for "Check again" is out of this run (D12) and bounded by the existing USD 50 monthly ceiling.

### TL;DR for downstream agents

EPIC-0006 makes each Candidate's Job Postings board show only recent postings in Role families that Candidate targets, at their seniority, and repairs evaluation failures. It follows the per-Candidate tenancy already on `main` (EPIC-0002 A1): posting facts are shared, while Job criteria, posting status and counts belong to each Candidate; the Operator is the primary persona. Settings > Job criteria gains a "Role families" checkbox set (thirteen families: four new ones, `software_engineering`, `platform_engineering`, `data_ml`, `solutions_customer`, classified once from the title in code as a shared fact; defaults for every Candidate exclude DevOps and SRE, Data and ML, Solutions and customer engineering, and Other; the title pre-filter is unchanged, so titles it skips, such as "Data Scientist" or "Technical Account Manager", stay `not_software_role` and off-target for everyone, P17) and a seniority floor that by default hides intern, junior, graduate and entry-level titles. A posting is hidden for a Candidate when it is off-target for them (including every `not_software_role` skip), below their floor, undated, or older than 60 WAT days; hidden is derived per Candidate, not stored: hidden postings appear on no tab, count in none of that Candidate's totals, rank nowhere, never reach the model, and reappear unchanged when a save makes them visible, with no AI call and no effect on other Candidates. Every posting stores a shared posted date parsed from its source (published field first, updated fallback labelled "Updated"), backfilled on the next discovery read; a backfill queues evaluation only for the discovering run's Candidate, and (r4, FU-4) an Operator re-paste that backfills a date is evaluated right away like a new paste, while invitees wait (D13). Rows and cards show an age label from age 31 days, computed server-side in WAT. The worker gets `ANTHROPIC_API_KEY` in compose; a CSRF-protected page-level "Check again" re-queues the session Candidate's visible `evaluation_failed`, `not_checked` and (r4) stuck postings under the installation-wide ceiling, and before EPIC-0002 slice D a non-Operator's postings only move to waiting. Migration `0020-role-relevance` runs after EPIC-0002 `0016` to `0019`, defaults every Candidate's Job criteria and logs hidden counts per Candidate; it is not applied to the live database tonight because that needs the owner cutover (morning decision, AC-8.6). No row is deleted and no live AI spend happens tonight. (r4) A posting `checking` for over 15 minutes with no evaluation holding its advisory lock is stuck: "Check again" and the daily 08:00 WAT discovery run re-queue it, with one evaluation per posting, the ceiling and cost pause unchanged, invitees moved to waiting, and no copy change; `candidate_posting` needs a new column recording when a row entered `checking`, which the Architect and Backend design.
