# EPIC-0006 Role relevance, posting age, and evaluation repair: PRD

Inputs: `overnight-decisions.md` (D1 to D12, approved by the product owner on 2026-10-23). Those decisions are not reopened here. Items this PRD had to decide are marked **PROPOSAL** and listed under Open questions for the morning.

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
- Multi-user behaviour. There is one Candidate with singleton settings rows. EPIC-0002 owns per-Candidate Job Preferences.
- AI classification of titles. Role family and seniority are decided in backend code from the title, as today (CONTEXT.md "Role family").
- A "show hidden postings" view, a per-posting "Check again" button, or changes to Role Preference ranking order.
- Live AI spend tonight (D12). The product owner restarts the worker and presses "Check again" in the morning.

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
- **Target families in EPIC-0002 Job Preferences** — Move the target-family set and seniority floor into per-Candidate Job Preferences.
  - *Why it was deferred*: EPIC-0002 is planned, not built (D3).
  - *Why it's worth picking up*: Each invitee needs their own families and floor.
  - *Rough prerequisite*: EPIC-0002 slice B.

### Target users

The one Candidate of this installation (CONTEXT.md): a senior frontend and hands-on technical lead engineer in Nigeria, reviewing the board on a laptop or phone. They want the board to hold roles they would apply for, posted recently enough that the requisition is likely still open. They also act as the product owner, so they restart the worker with the key and decide when paid re-checks run.

### User stories

1. As the Candidate, I want to choose which Role families Eve targets so that roles like paralegal, marketing, solutions architect, or data science never reach my board.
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

- [ ] AC-1.1 The Role family catalog grows from nine to thirteen families. Existing keys keep their meaning, except `devops_platform`, which no longer includes platform engineering titles (AC-1.3). New keys (proposed names; the Architect may rename before the contract):
  - `software_engineering`: generic software engineering titles with no more specific family, including Staff and Principal engineer titles ("Software Engineer", "Senior Software Developer", "Staff Engineer", "Principal Engineer", "Member of Technical Staff", "Développeur", "Softwareentwickler").
  - `platform_engineering`: platform engineering titles ("Platform Engineer", "Senior Platform Engineer").
  - `data_ml`: data and machine learning titles ("Data Engineer", "Data Scientist", "Machine Learning Engineer", "ML Engineer", "AI Engineer", "Analytics Engineer", "MLOps Engineer").
  - `solutions_customer`: solutions, sales and customer-facing architect and account titles that pass the pre-filter ("Solutions Architect", "Solution Architect", "Sales Architect", "Customer Architect", "Technical Account Manager", "TAM", "TAM Architect").
- [ ] AC-1.2 Display labels, used everywhere a family label shows (Settings, Posting filter panel, posting rows, cards and detail): Frontend (`senior_frontend`, label change only), Hands-on technical lead, Fullstack, Product engineering, Software engineering, Backend, Mobile, Platform engineering, DevOps and SRE (`devops_platform`), Engineering management (`people_management`), Data and ML, Solutions and customer engineering, Other. The Copywriter may refine wording but not merge or split families.
- [ ] AC-1.3 Classification stays in backend code from the title, with no AI call. The classifier must give these results (the Architect writes the word lists; QA uses this table as fixtures):

  | Title | Family |
  |---|---|
  | Solutions Architect | solutions_customer |
  | TAM Architect | solutions_customer |
  | Technical Account Manager, Enterprise | solutions_customer |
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

  Precedence: `solutions_customer` and `data_ml` are decided first, before the people management and technical lead rules, because they name a discipline the Candidate excluded. Then the existing rules keep their order (people management, technical lead, fullstack, product engineering, frontend, mobile, backend). Then `platform_engineering`, then `devops_platform`, then `software_engineering`, then `other`. **PROPOSAL P9**: this moves titles such as "Data Engineering Lead" from technical_lead to data_ml.
- [ ] AC-1.4 Role Preference ranking is unchanged for every family that exists today. The four new families rank in the last tier with backend, mobile, DevOps and SRE, people management and other. A posting reclassified from `other` or `devops_platform` into a new family keeps tier 2, so its rank changes only through AC-1.3's precedence change.
- [ ] AC-1.5 Settings > Job criteria gains a "Role families" field: one checkbox per family, in AC-1.2 order, saved with the section's existing Save button and PUT. At least one family must be checked. Saving with none is refused in the UI with a field message and by the API with 400 `bad_request` and a field-level error. Nothing changes on refusal.
- [ ] AC-1.6 The default and migrated target set (D2) is: Frontend, Hands-on technical lead, Fullstack, Product engineering, Software engineering, Backend, Mobile, Platform engineering, Engineering management. Not targeted by default: DevOps and SRE, Data and ML, Solutions and customer engineering, Other. **PROPOSAL P3**: Engineering management is the whole `people_management` family, which also holds Director, VP and Head of Engineering titles.
- [ ] AC-1.7 A titled posting is **off-target** when its Role family is not in the target set. A posting skipped as `not_software_role` is always off-target, whatever families are selected. An untitled posting is never off-target (no title, no evidence; matches the pre-filter's "unknown titles pass").
- [ ] AC-1.8 The Role family used by AC-1.7 is set from the title when the posting is first stored, before any evaluation. Evaluation may change it only between `technical_lead` and `people_management`, using the existing core-responsibility rule (`classifyRoleFamily`). No other evaluation output changes a family.
- [ ] AC-1.9 The API accepts only known family keys in the target set, each at most once. Unknown keys, duplicates, a non-array, or an empty array return 400 `bad_request` with a field-level error, and nothing changes.

#### 2. Seniority floor (D4)

- [ ] AC-2.1 Settings > Job criteria gains a "Seniority" field with two options: "Show all levels" and "Hide intern, junior, graduate and entry-level roles". The second is the default and the migrated value. Saved with the same Save button and PUT.
- [ ] AC-2.2 A titled posting is **below the seniority floor** when the floor hides entry levels and its title has an entry-level marker and no mid-or-higher marker. Entry-level markers, whole words after `foldForKeywords`: intern, internship, junior, jr, graduate, grad, new grad, entry level, entry-level, apprentice, apprenticeship, trainee, stagiaire, alternance, becario, becaria, pasante, praktikant, praktikantin, werkstudent, werkstudentin. Mid-or-higher markers: mid, mid-level, intermediate, senior, sr, staff, principal, lead.
- [ ] AC-2.3 Fixtures: "Junior Frontend Developer", "Jr. Software Engineer", "Software Engineering Intern", "Graduate Software Engineer", "Entry-Level Developer", "Apprentice Developer" are below the floor. "Internal Tools Engineer", "International Payments Engineer", "Senior/Junior Developer", "Mid-level Engineer", "Software Engineer", "Associate Software Engineer", "Software Engineer I" are not. **PROPOSAL P1**: "Associate" and level "I" titles stay visible.
- [ ] AC-2.4 An untitled posting is never below the floor.

#### 3. Hidden postings on the board (D1, D7, D9)

- [ ] AC-3.1 A posting is **hidden** when any of these holds: off-target (AC-1.7), below the seniority floor (AC-2.2), undated (AC-5.5), or older than 60 days (AC-6.2). Hidden is derived from stored posting facts, the current Job criteria and the current WAT date. It is not a posting status. A hidden posting keeps its status, skip reason, Match evidence, technologies and text unchanged, so it reappears exactly as it was when it stops being hidden.
- [ ] AC-3.2 Hidden postings never appear on the Ranked, Skipped and excluded, or All tabs, on any page, under any Posting filter. They are excluded from `totalCount`, from `waitingToBeCheckedCount`, and from the counts behind the EPIC-0004 criteria empty state (AC 6.3 there).
- [ ] AC-3.3 Rank numbers are computed over visible ranked postings only. A ranked posting that becomes hidden leaves the Ranked tab, and every visible posting below it moves up one rank. The order rule is otherwise unchanged (EPIC-0001 slice 8, 8K).
- [ ] AC-3.4 Every Job Postings page response carries hidden counts by reason, computed over all stored postings and ignoring the tab, the Posting filter and the cursor. Each hidden posting is counted once, under its first reason in this order: off-target, below seniority floor, undated, older than 60 days.
- [ ] AC-3.5 When at least one posting is hidden, the board shows one line with the total and the reasons, for example "1,293 postings hidden: 1,247 off-target roles, 12 entry-level, 34 older than 60 days." Reasons with a zero count are left out. The line links to Settings > Job criteria. It lists no posting. The Copywriter owns the final text. The line is absent when nothing is hidden.
- [ ] AC-3.6 When a tab is empty and postings are hidden, the AC-3.5 line shows with the tab's existing empty state. When every stored posting is hidden, the empty state says so and points to Job criteria (Copywriter).
- [ ] AC-3.7 The Posting filter panel lists only target families. A URL that names a non-target family, for example `families=other`, is accepted, returns no postings, and shows the existing "No postings match these filters" empty state. A cursor issued before a Job criteria save keeps working under EPIC-0001 8P.7 rules: postings that became hidden are not returned by later pages.
- [ ] AC-3.8 The posting detail page of a hidden posting opens by direct link and from any Application, Activation Gate sample or email that links to it (D9). It shows a notice naming the first hidden reason, for example "Hidden from your board: posted more than 60 days ago." It shows no rank. It offers no action that creates a new Application from that posting.
- [ ] AC-3.9 No new Application, Manual Application, or Activation Gate sample is created from a hidden posting. A queued automatic Application whose posting is hidden is dropped before submission by the same check that drops postings no longer ranked (EPIC-0001 AC 6.2, EPIC-0004 AC 5.8). Submitted, Uncertain, Blocked and Manual Applications and samples already shown for review are unchanged and keep their link to the posting.
- [ ] AC-3.10 Hidden postings are left out of the daily summary email's skipped and failure lists. The summary gains no new line.
- [ ] AC-3.11 A source that lists a hidden posting again does not store a second row. The existing requisition-key uniqueness holds (D1 tombstone). Hiding clears no column.

#### 4. Settings changes apply to stored postings (D5)

- [ ] AC-4.1 A successful Job criteria save that changes the target families or the seniority floor makes no AI call, no network fetch and records no spend. The next Job Postings page load reflects the new settings for every stored posting.
- [ ] AC-4.2 Changing only target families or the seniority floor does not change any posting's status, skip reason or Match evidence, and does not re-run the EPIC-0004 re-decision. The save still follows EPIC-0004 AC 1.1 to 1.4 (one Save, CSRF, toast, last save wins, failure keeps unsaved input).
- [ ] AC-4.3 A posting that becomes visible after a save and has never been evaluated (it was hidden when stored) shows on the All tab with a "Not checked yet" state (Designer and Copywriter own the label). It is not sent for evaluation by the save. "Check again" (AC-7) sends it.
- [ ] AC-4.4 Example: with defaults, "Senior Data Engineer" is hidden. The Candidate checks Data and ML and saves. On reload it shows on All (as "Not checked yet" if never evaluated, or with its stored status if it was evaluated before). The Candidate unchecks Data and ML and saves. On reload it is hidden again, its status unchanged.

#### 5. Posted date (D6, D7, D8)

- [ ] AC-5.1 Every Job Posting stores a **posted date**: the instant its source says the employer first published the posting. It also stores the basis: `published` or `updated`.
- [ ] AC-5.2 Source fields, in order of preference. The first present, valid field wins. The Architect verifies each name against a live response before the contract; a source that turns out to have no date field leaves its postings undated.

  | Source | Published field (basis `published`) | Fallback (basis `updated`) |
  |---|---|---|
  | Greenhouse board and job API | `first_published` | `updated_at` |
  | Lever postings API | `createdAt` (epoch ms) | none |
  | Ashby job board API | `publishedAt` | `updatedAt` |
  | Himalayas | `pubDate` | none |
  | Remote OK | `date` or `epoch` | none |
  | Remotive | `publication_date` | none |
  | We Work Remotely RSS | `pubDate` | none |

  A remote-board posting resolved through an ATS (`resolveThroughAts`) uses the board's published date when present, else the ATS fields. A pasted link uses the ATS fields from its lookup.
- [ ] AC-5.3 **PROPOSAL P4**: when a source gives only an updated date, Eve uses it as the posted date with basis `updated`, because it is the latest evidence that the posting was live. Rows and the detail page then say "Updated N days ago" instead of "Posted N days ago". An updated date can make an old posting look younger; this is accepted.
- [ ] AC-5.4 A parsed value is invalid, and the posting stays undated, when it is not a real date or instant, is before 2000-01-01, or is more than 24 hours after the moment Eve read the source. A value up to 24 hours ahead is stored as the read moment. A date-only value (no time) means 00:00 WAT on that calendar date.
- [ ] AC-5.5 A posting with no valid posted date is **undated** and hidden (D7). Pasted links follow the same rule. **PROPOSAL P2**: exempt pasted links from the undated and off-target rules, because the Candidate chose them. Until the owner decides, the rule applies and the paste result shows the hidden reason (AC-5.7).
- [ ] AC-5.6 Backfill (D8). When a discovery run reads a source and finds a posting already stored with no posted date, Eve writes the parsed posted date and basis to the stored row and changes nothing else on it. A stored posted date is never overwritten. A posting its source no longer lists stays undated and hidden. Re-pasting a known link still triggers no fetch (EPIC-0001), so it backfills nothing.
- [ ] AC-5.7 The paste-a-link result for a hidden posting, new or known, says it was saved and names the first hidden reason, for example "Saved, but hidden: no posted date." (Copywriter).
- [ ] AC-5.8 A posting that a backfill makes visible, and that has never been evaluated, is queued for evaluation by that discovery run, like a newly stored posting, under the spend ceiling.

#### 6. Posting age (D9, D10)

- [ ] AC-6.1 Age in days is the number of calendar days between the posted date's WAT date and today's WAT date (Africa/Lagos, UTC+1, no daylight saving; CONTEXT.md). The server computes it; the browser's time zone has no effect. Example: posted 2026-09-23 23:30 WAT is age 0 at 2026-09-23 23:59 WAT and age 1 at 2026-09-24 00:00 WAT.
- [ ] AC-6.2 A posting is **older than 60 days**, and hidden, when its age is 61 or more. Age 60 is visible.
- [ ] AC-6.3 A posting whose age is 31 or more shows an age label on its Job Postings table row, its mobile card, and its detail page, for example "Posted 45 days ago" (or "Updated 45 days ago" for basis `updated`). Age 30 shows no label on rows and cards. The Copywriter owns the text; the label is text, not colour alone (DESIGN.md).
- [ ] AC-6.4 The detail page of every dated posting shows its posted date as a WAT calendar date, whatever its age.
- [ ] AC-6.5 Age is recomputed on every read. No job runs at midnight. A posting crosses 30 and 60 days by the passing of WAT days alone.
- [ ] AC-6.6 Boundaries, at today = 2026-10-24 WAT: posted 2026-09-24 (age 30) is visible with no label; 2026-09-23 (age 31) is visible with a label; 2026-08-25 (age 60) is visible with a label; 2026-08-24 (age 61) is hidden.

#### 7. Evaluation of hidden postings, and evaluation repair (D1, D9, D11, D12)

- [ ] AC-7.1 A hidden posting is never sent to the model. Every path that sends a posting for evaluation (discovery run, pasted link, cost-pause release, "Check again") checks visibility immediately before the model call. If the posting is hidden then, the path makes no model call, reserves no spend, and leaves the posting's status and evaluation data as they were before the attempt. A model call already in flight when a posting becomes hidden finishes and its verdict is recorded normally.
- [ ] AC-7.2 Compose gives the worker `ANTHROPIC_API_KEY: ${ANTHROPIC_API_KEY:-}` and `ANTHROPIC_MODEL: ${ANTHROPIC_MODEL:-claude-haiku-5-5}`, the same sources and default as the api. The key still lives only in the server environment (CONTEXT.md). No other worker setting changes. Tonight's change ships in code; the owner restarts the worker.
- [ ] AC-7.3 The Job Postings page has a "Check again" action. It re-queues every visible posting whose status is `evaluation_failed`, of any failure kind, and every visible posting that has never been evaluated (AC-4.3). It shows when at least one such posting exists, with the count. It asks for confirmation that names the count and says each check uses AI spend (Copywriter).
- [ ] AC-7.4 "Check again" sends each posting through the normal evaluation path: one metered model call each, reserved against the existing monthly ceiling (slice 7). When the ceiling stops a reservation, the cost pause applies as today and remaining postings wait until it ends. Hidden postings are not queued. No new budget, cap or price is added.
- [ ] AC-7.5 Pressing "Check again" twice, or while earlier checks are still queued, queues each posting at most once. The response returns the number newly queued. The action is a CSRF-protected write, like other dashboard writes.
- [ ] AC-7.6 If a precondition is still missing (key not configured, provider not approved, no approved Career Profile), each posting fails again with the same failure kind and no spend, as today. The action does not hide this: the failure lines (AC-7.7) still say what to fix.
- [ ] AC-7.7 Failure lines never say "Paste the link again later." For `provider_error`, `invalid_output` and `timed_out`, the line names "Check again" as the retry. For example "Not checked: Anthropic didn't answer. Use Check again on Job Postings to retry." `not_configured`, `not_approved`, `no_career_profile` and `posting_unavailable` keep lines that name the cause, and the `not_configured` line no longer implies the Candidate can fix it in the dashboard. The Copywriter owns final text.
- [ ] AC-7.8 No test or verification step in this epic makes a live Anthropic call or records real spend (D12). Tests use the existing model gateway fakes.

#### 8. Migration and re-filter of existing rows (D5, D8)

- [ ] AC-8.1 One migration adds the posted date and basis (null for every existing row), the stored seniority marker, the target-family set and the seniority floor (defaults per AC-1.6 and AC-2.1). It deletes no row and clears no column.
- [ ] AC-8.2 The migration recomputes the Role family of every titled posting with the AC-1.3 classifier, using stored core responsibilities for the technical lead and people management rule where the posting was evaluated. It writes the seniority marker for every titled posting. Postings skipped as `not_software_role` keep a null family. The migration logs counts per family before and after, and the count hidden per reason.
- [ ] AC-8.3 The migration changes no posting's status, skip reason, Match evidence or technologies.
- [ ] AC-8.4 Expected effect on the live database: every existing posting is undated after the migration, so every posting is hidden until a discovery run backfills dates (AC-5.6). The board shows the AC-3.5 line. This is the approved D7/D8 behaviour, recorded here so nobody files it as a bug (see Risks).
- [ ] AC-8.5 A test seeds the live distribution shape (`not_software_role` skips, `unsupported_application_system` skips, `evaluation_failed` `not_configured` rows with "Solutions Architect" and "TAM Architect" titles) and checks AC-8.2, AC-8.3, and that "Hotline Paralegal" and "Marketing Operations Specialist" are hidden as off-target.

#### 9. Performance

- [ ] AC-9.1 With 5,000 stored postings, a Job Postings page request, including hidden counts, stays within the slice 8 p95 on the production VPS. A Job criteria save that changes families or the floor finishes within EPIC-0004 AC 5.5's 5 seconds.

### Supersessions

Downstream agents update these, not work around them:

- **EPIC-0004 AC 6.2** ("All shows every posting"): All shows every visible posting. Hidden postings appear on no tab.
- **EPIC-0004 r3 D2** ("No retry path is added"; "Paste the link again later" out of scope): superseded by AC-7.3 to AC-7.7.
- **EPIC-0001 slice 8, 8S.6** (a `not_software_role` posting shows on the Skipped and excluded tab): it is now always hidden (AC-1.7). The skip reason stays stored.
- **EPIC-0001 slice 8 8R** and **EPIC-0002 R4-1** (nine families, "no family is added"): the catalog is thirteen families (AC-1.1). `devops_platform` no longer includes platform engineering. EPIC-0002's D16 "Frontend" label lands here early.
- **EPIC-0002 slice B excluded families** (shown on an "Excluded families" tab): this epic hides off-target postings entirely (D1). EPIC-0002's PM reconciles before slice B: a non-target family here maps to an excluded family there, and the tab question is reopened then.
- **EPIC-0002 seniority** (accepted levels junior to principal; unmarked titles Unverified): compatible. This floor equals accepted levels {mid, senior, staff, principal} with unmarked titles kept.
- **CONTEXT.md**: "Role family" lists thirteen families; "Job criteria" adds target Role families and the seniority floor; add **Posted date** (when the source says the employer published the Job Posting; basis published or updated) and **Hidden posting** (a stored Job Posting kept off every board tab and out of evaluation because it is off-target, below the seniority floor, undated, or older than 60 days; never deleted; _Avoid_: deleted, archived, excluded). Owned by the orchestrator as a follow-up, not part of this file.

### Risks

- **Empty board until discovery runs.** All 2,222 rows are undated after the migration (AC-8.4). Backfill needs a discovery read, which runs only when the employer list is approved or through the development run with `ignoreApproval`. If neither happens, the board stays empty. *Mitigation*: AC-3.5 explains it; the owner runs discovery in the morning (PROPOSAL P5).
- **Undated sources.** If a source has no date field, all its postings are hidden. *Mitigation*: AC-5.2 makes the Architect verify each field on a live response first and record any source that has none.
- **Pasted links and tombstoned rows the sources no longer list stay hidden forever.** Accepted under D7 and D8. Applications keep their link (AC-3.8).
- **Classifier errors hide wanted roles.** A wanted title in a non-target family disappears without a trace in any list. *Mitigation*: per-reason counts (AC-3.4), the AC-1.3 fixture table, and the "Show hidden postings" backlog item.
- **Retry spend.** Re-checking the visible failures uses real AI spend. *Mitigation*: AC-7.4 reserves every call against the existing ceiling, and the owner, not this run, presses the button (D12).

### Assumptions

- One Candidate, singleton settings, the existing signed-in dashboard session. Target families and the floor live with Job criteria (EPIC-0004 storage) so EPIC-0002 can move them without a change in meaning.
- "Cards" in D10 means the mobile layout of the Job Postings list. The detail page also shows the label.
- "Older than 1 month" and "2 months" in the request mean 30 and 60 days (D9, D10, and this task's brief).
- The source field names in AC-5.2 come from public API documentation, not from live responses. The Architect confirms them.
- Hiding is cheap to derive at read time for up to 5,000 rows. The Architect may store derived flags instead, as long as AC-3.1 and AC-4.1 hold.
- The seniority marker and the store-time family need only the title, which every source provides when it has one.

### Open questions

None blocking. Each PROPOSAL below is applied as written unless the product owner changes it in the morning.

1. **P1 (non-blocking)**: "Associate" and level "I" titles stay visible (AC-2.3).
2. **P2 (non-blocking)**: Should pasted links be exempt from the undated and off-target rules? Default: no exemption; the paste result names the hidden reason (AC-5.5, AC-5.7).
3. **P3 (non-blocking)**: Engineering management is the whole `people_management` family, including Director, VP and Head of Engineering (AC-1.6).
4. **P4 (non-blocking)**: An updated-only date counts as the posted date, labelled "Updated" (AC-5.3).
5. **P5 (non-blocking)**: After the migration, the owner runs one discovery read to backfill dates; otherwise the board stays empty (AC-8.4).
6. **P6 (non-blocking)**: The seniority floor offers two options only; "Senior and above" is backlog (AC-2.1).
7. **P7 (non-blocking)**: The Posting filter panel lists only target families (AC-3.7).
8. **P8 (non-blocking)**: `devops_platform` keeps its key and narrows to DevOps and SRE, so old URLs keep working; platform engineering gets a new key (AC-1.1).
9. **P9 (non-blocking)**: Data and ML and Solutions families take precedence over the lead and management rules (AC-1.3).

### Cost reporting

Mode: reporting_only. Whole-feature estimate: **Estimate unavailable**. This PRD session has no model pricing, token telemetry, or attempt history for the planned roles, so no defensible range exists. Actual cost unavailable. Live AI spend for "Check again" is out of this run (D12) and bounded by the existing USD 50 monthly ceiling.

### TL;DR for downstream agents

EPIC-0006 makes the Job Postings board show only recent postings in Role families the Candidate targets, at their seniority, and repairs evaluation failures. Settings > Job criteria gains a "Role families" checkbox set (thirteen families: four new ones, `software_engineering`, `platform_engineering`, `data_ml`, `solutions_customer`, classified from the title in code; defaults exclude DevOps and SRE, Data and ML, Solutions and customer engineering, and Other) and a seniority floor that by default hides intern, junior, graduate and entry-level titles. A posting is hidden when it is off-target (including every `not_software_role` skip), below the floor, undated, or older than 60 WAT days. Hidden is derived, not a status: hidden postings appear on no tab, count in no total, rank nowhere, never reach the model, and reappear unchanged when a settings save makes them visible, with no AI call; the board shows one line of hidden counts by reason, and Applications keep their link to a hidden posting's detail page. Every posting stores a posted date parsed from its source (published field first, updated field as fallback labelled "Updated"), backfilled on the next discovery read; rows and cards show an age label from age 31 days, computed server-side in WAT. The worker gets `ANTHROPIC_API_KEY` in compose, a CSRF-protected "Check again" action re-queues every visible failed or never-evaluated posting through the normal metered path under the existing ceiling, and failure lines stop saying "Paste the link again later". No row is deleted, no live AI spend happens tonight, and after the migration every existing posting is undated and hidden until discovery runs.
