### Voice and tone

Status of wording: every string below not marked **EXACT** is a PROPOSAL for owner review. **EXACT** means the PRD or Gherkin fixes the words; keep them verbatim. Placeholders in braces ({p}, {n}, {date}, {title}, {column}, {cause}, {types}, {size}) are filled at runtime.

Writing rules used for all strings: one idea per sentence, no em dashes, no parentheses, no "AI-powered" or "seamless" style words. Eve never claims to invent facts or to send anything it has not sent. Documents use "only facts from your profile". Dates are written the way the app already formats them (WAT).

Three voice adjectives:

| Adjective | Do | Don't |
|---|---|---|
| Plain | "Eve checks these job boards every morning." | "Eve runs a scheduled discovery job across configured sources." |
| Honest | "Your job is saved. It waits until checks are turned on for your account." | "Your match is on its way!" |
| Calm | "Couldn't check this job. Try again." | "Oops! Something went wrong!" |

Tone shifts:
- **Success**: short, past tense, no exclamation. "Profile ready."
- **Error**: cause, then the next action. Never blame the user. "Couldn't save. Try again."
- **Empty**: say what will appear here, then give the one action. "Jobs Eve rules out appear here, with the reason."
- **Destructive or irreversible confirmation**: say plainly what cannot be undone. "This records that you applied. It can't be undone."

### Glossary

| Term | Use | Avoid | Notes |
|---|---|---|---|
| Profile | "your profile" (the Career Profile in use) | Career Profile in new screens, master resume | The Profile nav item and Upload "Use this profile" stay |
| Job | a posting or pasted job as the user sees it | Job Posting, listing | Nav item "Jobs" |
| Application | lowercase "application" in sentences, "Applications" in the nav | Prepared for you, Generating | A prepared pack of resume and cover letter plus its status |
| Match | "Match" and "{p}% of core responsibilities backed by your profile" (EXACT) | score, fit | |
| Good match / Not a match / Checking / Couldn't check / Hidden | the five posting words (EXACT) | Skipped, Excluded, Eligible, Unverified as a status | "Unverified" stays a rule result label only |
| Draft / Applied / Interview / Offer / Closed | the five column words (EXACT) | Prepared, Generating, Manual Application as a badge | |
| Sending / Needs you | extra columns, Advanced only or safety | Queued, Submitting | |
| Prepare | "Prepare resume and cover letter" (EXACT) | Generate, Apply | Eve prepares documents; the user applies |
| Prepare anyway | the not-a-match action | Override | The word "Override" never shows with Advanced off |
| Job boards | the former Job Sources, Operator only | Job Sources, Source | "Job Sources" must not appear on screen |
| Alert feeds / Hiring alert feeds | the two feed lists | RSS feed, feed alone | |
| Hiring posts | posts that announce a job | Leads | |
| Stack posts | posts by people in your field about your tools | Stack post alone with no helper | Helper line always explains it |
| Advanced: automatic applying | the switch and section (EXACT) | Automation mode, power mode | |
| Automatic applying | nav group (EXACT) | | |
| Check first sends | nav label and page title for the Activation Gate | Activation Gate | Proposal |
| Blocked | nav label and page title | | |
| Unsure sends | nav label and page title for Uncertain Submissions | Uncertain | Proposal |
| Form answers | nav label (EXACT) | Approved Answers | |
| Pause and cost | nav label (EXACT) | | |
| Needs you | the safety entry (EXACT) | Alerts, Attention | |

### Copy deck

Key column is the Designer slot ID. Char limit is the hard cap for the string with placeholders filled at typical size. "Word cap" is the Designer budget.

#### Shell and navigation

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| nav.item.home | Sidebar | Always | Home | 12 | navigation.feature | EXACT |
| nav.item.jobs | Sidebar | Always | Jobs | 12 | navigation.feature | EXACT |
| nav.item.findJobs | Sidebar | Always | Find jobs | 14 | navigation.feature | EXACT |
| nav.item.applications | Sidebar | Always | Applications | 16 | navigation.feature | EXACT |
| nav.item.profile | Sidebar | Always | Profile | 12 | navigation.feature | EXACT |
| nav.item.settings | Sidebar | Always | Settings | 12 | navigation.feature | EXACT |
| nav.group.automatic | Sidebar group heading | Advanced on | Automatic applying | 22 | navigation.feature | EXACT |
| nav.item.gate | Sidebar | Advanced on | Check first sends | 20 | navigation.feature PENDING-COPY(Activation Gate) | PROPOSAL. 3 words. Says what the user does: look at sample sends before automatic turns on |
| nav.item.blocked | Sidebar | Advanced on | Blocked | 12 | navigation.feature PENDING-COPY(Blocked) | PROPOSAL. Keep, already plain |
| nav.item.uncertain | Sidebar | Advanced on | Unsure sends | 16 | navigation.feature PENDING-COPY(Uncertain) | PROPOSAL. Means sends where Eve cannot tell whether it went through. Page title matches |
| nav.item.formAnswers | Sidebar | Advanced on | Form answers | 16 | navigation.feature | EXACT |
| nav.item.pauseCost | Sidebar | Advanced on | Pause and cost | 18 | navigation.feature | EXACT |
| nav.needsYou.entry | Sidebar strip | Count > 0 | Needs you {n} | 14 | navigation.feature | EXACT words "Needs you" plus count. Count is also a badge number |
| nav.needsYou.aria | Sidebar strip | Count > 0 | Needs you, {n} items waiting. Opens the first one. | 60 | | PROPOSAL. When more than one kind, the link goes to the Home Needs you list; the kinds are named by `needs.*` below |

Needs-you entry labels (new slots under `nav.needsYou` and `home.needsYou`, one per kind; each is a row label plus a link label). PROPOSAL.

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| needs.blocked.label | Nav popover row, Home row | Blocked count n | 1 application is stuck / {n} applications are stuck | 40 | navigation.feature | Plural form for n > 1. "Blocked" is the page name; the row says the plain fact |
| needs.blocked.link | Link | Same | Open Blocked | 16 | navigation.feature | Goes to /blocked |
| needs.uncertain.label | Row | Uncertain count n | 1 send Eve is unsure about / {n} sends Eve is unsure about | 44 | navigation.feature | |
| needs.uncertain.link | Link | Same | Open Unsure sends | 20 | navigation.feature | Goes to /uncertain |
| needs.sameCompany.label | Row | Held for same-company review | 1 application is on hold for the same company / {n} applications are on hold for the same company | 56 | navigation.feature | Goes to /blocked, same as Blocked per the PRD map |
| needs.sameCompany.link | Link | Same | Open Blocked | 16 | | |
| needs.sample.label | Row | Sample awaiting review | 1 sample is waiting for your review / {n} samples are waiting for your review | 48 | navigation.feature | Goes to /activation |
| needs.sample.link | Link | Same | Open Check first sends | 24 | | |

#### Upload

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| upload.title | Page title | Always | Upload your resume | 24 | onboarding.feature | PROPOSAL. 3 words |
| upload.description | Under title | Always | Eve reads your resume and builds a profile. It uses that profile to check jobs and write your documents. | 120 | AC-8.1 | PROPOSAL. 2 sentences, 20 words |
| upload.section.resume | Section heading | A/B | Your resume | 14 | | PROPOSAL |
| upload.consent.line | Above drop target | Operator without approval | Eve sends facts from your resume to an AI provider, so this needs your approval first. | 100 | onboarding.feature | PROPOSAL. 17 words. Link text follows |
| upload.consent.link | Link in line | Always | Read the terms | 16 | | PROPOSAL. Links to /privacy#ai-provider |
| upload.consent.approve | Button (outline) | Operator, no approval | Approve | 10 | | PROPOSAL |
| upload.consent.operatorApproved | Line | Approved or non-Operator | The person who runs your Eve has approved the AI provider for this Eve. | 80 | AC-2.2a PENDING-COPY | PROPOSAL, from the Gherkin meaning. 14 words. Link to terms: "Read the terms" |
| upload.consent.pendingNonOperator | Line | Non-Operator, not yet approved | Approval is pending from the person who runs your Eve. | 64 | onboarding.feature PENDING-COPY | PROPOSAL. Slot added by Gherkin; flag in BLOCKER[designer] below |
| upload.drop.prompt | Drop target | State A | Drop your resume here | 28 | | PROPOSAL. 4 words |
| upload.drop.choose | Button | State A | Choose a file | 16 | | PROPOSAL |
| upload.drop.helper | Helper | State A | {types} up to {size}. | 40 | | PROPOSAL. Types and size come from the existing upload rule; Frontend fills them |
| upload.reading.status | Live status | State B | Eve is reading your resume. | 32 | | PROPOSAL |
| upload.review.heading | Section heading | State C | What Eve read | 16 | | PROPOSAL |
| upload.review.intro | Intro | State C | Check these facts. Eve uses nothing until you confirm. | 64 | AC-2.3 | PROPOSAL. 9 words |
| upload.review.confirm | Primary button | State C | Use this profile | 18 | AC-2.3 | EXACT |
| upload.error.upload | Alert | Upload failed | Couldn't upload the file. Check your connection and try again. | 70 | | PROPOSAL |
| upload.error.read | Alert | Reading failed | Couldn't read your resume. Try another file, or enter the facts on Profile. | 90 | onboarding.feature PENDING-COPY(could not read your resume) | PROPOSAL |
| upload.error.empty | Field error | Empty file | The file is empty. Choose another file. | 50 | onboarding.feature PENDING-COPY(file is empty) | PROPOSAL. Slot added by Gherkin |
| upload.error.tooLarge | Field error | Over size limit | The file is too large. The limit is {size}. | 50 | onboarding.feature PENDING-COPY(file too large) | PROPOSAL. Slot added by Gherkin |
| upload.error.type | Field error | Wrong type | This file type isn't supported. Use {types}. | 50 | onboarding.feature PENDING-COPY(unsupported file type) | PROPOSAL. Slot added by Gherkin |
| upload.retry | Alert action | Both errors | Try again | 10 | | PROPOSAL |
| upload.toast.confirmed | Toast | After confirm | Profile ready | 16 | | PROPOSAL |
| upload.toast.consent | Toast | After approval | Approval saved | 16 | | PROPOSAL |

#### Home

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| home.title | Page title | Always | Home | 8 | | EXACT |
| home.description | Under title | Always | Paste a job. Eve checks how well it fits your profile, then prepares a resume and cover letter. | 110 | AC-8.1 | PROPOSAL. 18 words. Documents use only facts from your profile |
| home.paste.heading | Section | Always | Paste a job | 14 | | PROPOSAL |
| home.paste.helper | Helper | Always | A link or the full job description both work. | 52 | | PROPOSAL |
| home.paste.label | Field label | Always | Job link or description | 28 | | PROPOSAL |
| home.paste.placeholder | Field | Empty | https://company.com/jobs/123 or paste the text | 56 | | PROPOSAL |
| home.paste.submit | Button (filled) | No result yet | Check this job | 16 | | PROPOSAL. 3 words |
| home.paste.error.invalid | Field error | Not a job | This doesn't look like a job. Paste a job link or description. | 70 | | PROPOSAL. 12 words |
| home.paste.error.fetch | Inline alert | Fetch failed | Couldn't read that link. Paste the job description instead. | 70 | | PROPOSAL |
| home.paste.noProfile | Replaces box | No profile or approval | Eve needs your resume and approval before it can check a job. | 72 | AC-1.7 | PROPOSAL. 12 words |
| home.paste.noProfile.link | Link | Same | Go to upload | 14 | | PROPOSAL |
| home.result.match | Match line | Match known | {p}% of core responsibilities backed by your profile | 70 | AC-1.2 | EXACT |
| home.result.matchPending | Match line | Check running | Your Match shows when the check finishes. | 48 | | PROPOSAL |
| home.result.waiting.notEnabled | Reason | Non-Operator | Your job is saved. It waits until checks are turned on for your account. | 80 | paste-front-door.feature PENDING-COPY | PROPOSAL. AC-1.6a. No promise of a time. 14 words |
| home.result.waiting.pause | Reason | Pause active | Your job is saved. Eve checks it after the pause ends on {date}. | 80 | AC-1.6 | PROPOSAL |
| home.result.prepare | Button | Good match or after check | Prepare resume and cover letter | 34 | AC-1.2 | EXACT |
| home.result.prepareAnyway | Button (outline) | Not a match, overridable | Prepare anyway | 16 | AC-1.3, paste-front-door.feature PENDING-COPY | PROPOSAL. 2 words. The Gherkin says the result offers "prepare anyway" and a single confirm |
| home.result.preparing | Inline status | Preparing | Writing your documents. | 28 | | PROPOSAL |
| home.result.openApplication | Link | After prepare | Open the application | 24 | | PROPOSAL |
| home.result.prepareFailed | Alert | Prepare failed | Couldn't prepare your documents. Try again. | 56 | | PROPOSAL |
| home.result.checkAgain | Button | Couldn't check | Check again | 14 | status-words.feature | EXACT |
| home.result.openJob | Link | Always | Open the job | 14 | | PROPOSAL |
| home.confirm.anyway.title | Dialog title | Prepare anyway | Prepare this job anyway? | 28 | AC-1.3 | PROPOSAL. 4 words |
| home.confirm.anyway.body | Dialog body | Same | Eve rated this job "Not a match". {reason} Eve will still use only facts from your profile. | 130 | | PROPOSAL. {reason} is the plain reason line from `home.result.reason.*` |
| home.confirm.anyway.confirm | Dialog button | Same | Prepare | 10 | | PROPOSAL. Spec said Confirm; a specific verb is clearer |
| home.banner.pause | Alert | Pause active | Eve has paused checks until {date}. Your pasted job is saved. | 72 | AC-1.6 | EXACT from PRD example |
| home.banner.pause.link | Link in banner | Same | Go to Pause and cost | 24 | | PROPOSAL |
| home.needsYou.heading | Section | Count > 0 | Needs you | 12 | AC-3.7 | EXACT words |
| home.recent.heading | Section | Always | Recent applications | 24 | | EXACT per Gherkin |
| home.recent.viewAll | Link | Has any | See all on the board | 24 | | PROPOSAL |
| home.recent.empty | Empty | None yet | Prepared applications appear here after you paste a job. | 64 | paste-front-door.feature PENDING-COPY | PROPOSAL. Action is the paste box above, no extra button |
| home.improve.heading | Section | Not done | Improve your results | 24 | AC-2.4 | EXACT |
| home.improve.description | Under heading | Same | These are optional. Eve works without them. | 52 | | PROPOSAL |
| home.improve.item.preferences | Row title | | Job preferences | 20 | AC-2.4 | PRD wording |
| home.improve.item.criteria | Row title | | Job criteria | 20 | AC-2.4 | PRD wording |
| home.improve.item.contact | Row title | | Contact details | 20 | AC-2.4 | PRD wording |
| home.improve.item.existing | Row title | | Jobs you've already applied to | 34 | AC-2.4 | EXACT |
| home.improve.item.alerts | Row title | | Set up job alerts | 22 | AC-2.4 | EXACT |
| home.improve.helper.preferences | Row helper | | Pick the roles you want. Until you do, Eve uses the defaults. | 72 | onboarding.feature PENDING-COPY | PROPOSAL |
| home.improve.helper.criteria | Row helper | | Tell Eve which jobs to hide or favor. | 48 | | PROPOSAL |
| home.improve.helper.contact | Row helper | | Your name and email for the documents Eve writes. | 56 | | PROPOSAL |
| home.improve.helper.existing | Row helper | | Add jobs you already applied to so Eve doesn't repeat them. | 68 | | PROPOSAL |
| home.improve.helper.alerts | Row helper | | Get new jobs and hiring posts delivered to Find jobs. | 62 | | PROPOSAL |
| home.improve.done | Row status | Done | Done | 8 | AC-2.5 | PROPOSAL, with a check icon |
| home.improve.notDone | Row status | Not done | Not done | 10 | AC-2.5 | PROPOSAL, with an icon |
| home.improve.open | Row link | | Open | 8 | | PROPOSAL. Accessible name adds the row title |
| home.improve.dismiss | Ghost button | Always | Hide this list | 16 | AC-2.5 | PROPOSAL |
| home.improve.dismissed | Toast | After dismiss | List hidden. Undo | 20 | | PROPOSAL. "Undo" is the toast action |
| home.simplerNote.title | Alert title | Once, Advanced off | Eve is simpler now | 22 | AC-7.3 | EXACT |
| home.simplerNote.body | Alert body | Same | Automatic applying now lives in Settings, Advanced. Turn it on there to see it again. | 100 | AC-7.3, upgrade-and-compat.feature | PROPOSAL. Must contain "Settings, Advanced". 15 words |
| home.simplerNote.dismiss | Button | Same | Got it | 8 | | PROPOSAL |
| home.automation.advancedLocked | Line on Automation card | Advanced and automatic on | Advanced stays on while automatic applying is on. | 60 | AC-3.5 | PROPOSAL (spec gave this line) |

Reason lines for a pasted job (`home.result.reason.*`). All PROPOSAL, limit 100 characters, word cap 25. Rule names come from today's reasons, reworded to avoid "skipped" and "excluded".

| Key | Situation | Copy | Notes |
|---|---|---|---|
| home.result.reason.goodMatch | Good match | Your profile backs the core of this job. | |
| home.result.reason.weakMatch | Below the minimum Match | Your profile backs only {p}% of the core responsibilities. Your minimum is {min}%. | |
| home.result.reason.keyword | Hit a keyword rule | The title or text contains a word you asked Eve to avoid. | |
| home.result.reason.technology | Hit a technology rule | This job asks for a technology you told Eve to avoid. | |
| home.result.reason.roleFamily | Outside role families | This role is outside the role families you picked. | |
| home.result.reason.location | Location rule, cannot be overridden | This job needs a location that doesn't fit your criteria. | No prepare button. Rules: location, sponsorship, pay, hours |
| home.result.reason.sponsorship | Sponsorship rule | This job doesn't offer the sponsorship you need. | No prepare button |
| home.result.reason.pay | Pay rule | The pay is below your minimum. | No prepare button |
| home.result.reason.hours | Hours rule | The hours don't fit your criteria. | No prepare button |
| home.result.reason.couldntCheck | Couldn't check | Eve couldn't finish the check. Try again. | |

#### Settings and Advanced

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| settings.title | Page title | Always | Settings | 12 | | EXACT |
| settings.description | Under title | Always | Your job preferences, contact details and privacy. | 64 | AC-8.1 | PROPOSAL |
| settings.advanced.heading | Section | Always | Advanced: automatic applying | 34 | AC-3.1 | EXACT |
| settings.advanced.description | Section | Always | Turn this on to see the tools for applying automatically, such as the Automatic applying group in the menu. Turning it on sends nothing and changes no settings. | 170 | AC-3.1, advanced-switch.feature PENDING-COPY | PROPOSAL. Exactly two sentences (the PRD asks for two). 30 words |
| settings.advanced.switchLabel | Switch label | Always | Show automatic applying | 28 | | PROPOSAL |
| settings.advanced.locked | Helper | Automatic on | Automatic applying is on. Turn it off first to switch Advanced off. | 80 | AC-3.5, advanced-switch.feature PENDING-COPY(turn off automatic submission first) | PROPOSAL |
| settings.advanced.lockedLink | Link | Same | Go to automatic applying | 28 | | PROPOSAL |
| settings.advanced.error | Inline error | Write failed | Couldn't save that change. Try again. | 44 | AC-3.9, advanced-switch.feature PENDING-COPY(could not save) | PROPOSAL |
| settings.advanced.toast.on | Toast | After write | Advanced is on. Automatic applying is now in the menu. | 64 | | PROPOSAL |
| settings.advanced.toast.off | Toast | After write | Advanced is off. | 24 | | PROPOSAL |
| settings.privacyLink | Link row | Always | Data and privacy | 20 | | EXACT per navigation.feature |
| settings.existingLink | Link row | Always | Jobs you've already applied to | 34 | | EXACT |
| pauseCost.title | Page | Advanced on | Pause and cost | 18 | | EXACT |
| pauseCost.description | Page | Advanced on | Pause Eve's checks and see this month's AI cost against your ceiling. | 80 | | PROPOSAL |
| hidden.note | Panel | Direct visit, Advanced off | This is part of Advanced: automatic applying. | 56 | AC-3.6 | EXACT |
| hidden.turnOn | Button (outline) | Same | Turn on Advanced | 20 | AC-3.6 | EXACT |
| hidden.error | Inline error | Write failed | Couldn't turn on Advanced. Try again. | 44 | | PROPOSAL |

#### Find jobs and Jobs

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| find.title | Page | Always | Find jobs | 12 | | EXACT |
| find.description | Page | Always | Search for jobs and read hiring posts. Set up alerts if you want new ones delivered. | 100 | AC-8.1 | PROPOSAL. 15 words |
| find.search.heading | Section | Always | Search links | 16 | AC-5.1 | PROPOSAL |
| find.search.helper | Section | Always | Open ready-made searches for hiring posts and for posts by people in your field. | 90 | | PROPOSAL |
| find.hiring.heading | Section | Always | Hiring posts | 16 | AC-5.1 | EXACT |
| find.hiring.helper | Section | Always | Posts where someone says they are hiring. | 52 | | PROPOSAL |
| find.hiring.empty | Empty | No posts | Hiring posts appear here once you set up job alerts. You can also use the search links above. | 110 | find-jobs.feature PENDING-COPY(set up job alerts) | PROPOSAL. Action: Set up alerts |
| find.stack.heading | Section | Always | Posts from your field | 26 | AC-5.3 | PROPOSAL. Plain name for Stack posts. Page still says "Stack posts" in the URL label only |
| find.stack.helper | Section | Always | Posts by people who work with the tools you use. They are not job listings. | 90 | | PROPOSAL |
| find.stack.empty | Empty | No posts | Posts from your field appear here once you set up job alerts. | 72 | | PROPOSAL |
| find.alerts.heading | Collapsible | Always | Set up alerts | 16 | AC-5.2 | EXACT |
| find.alerts.description | Collapsible | Always | Alerts bring new jobs and posts into Find jobs. You add them from Google Alerts, one feed at a time. | 120 | | PROPOSAL |
| find.alerts.confirm.title | Step | Unconfirmed | Confirm you may use these feeds | 38 | AC-5.2 | EXACT |
| find.alerts.confirm.body | Step | Unconfirmed | Eve reads these feeds for you. Confirm that you are allowed to use them. | 90 | AC-5.4 | PROPOSAL |
| find.alerts.confirm.button | Step | Unconfirmed | I confirm | 12 | | PROPOSAL |
| find.alerts.feeds.heading | Subsection | Always | Alert feeds | 16 | | PROPOSAL |
| find.alerts.feeds.empty | Subsection | Empty | No alert feeds yet. Add a Google Alerts feed to see posts from your field. | 90 | | PROPOSAL. Action: Add a feed |
| find.alerts.hiringFeeds.heading | Subsection | Always | Hiring alert feeds | 22 | | PROPOSAL |
| find.alerts.hiringFeeds.empty | Subsection | Empty | No hiring alert feeds yet. Add one to see hiring posts. | 70 | | PROPOSAL. Action: Add a feed |
| find.alerts.toast.added | Toast | After add | Feed saved | 14 | | PROPOSAL |
| find.alerts.toast.removed | Toast | After remove | Feed removed | 16 | | PROPOSAL |
| find.boards.heading | Operator sub-section | Operator only | Job boards | 14 | AC-5.2a | PROPOSAL. Never "Job Sources" |
| find.boards.description | Operator sub-section | Operator only | Eve checks these job boards every morning | 50 | find-jobs.feature | EXACT |
| find.check.open | Find jobs, "Check this job" section | Always | Check this job | 16 | check-this-job.feature r4 | PROPOSAL. EPIC-0011 owner decision: the section keeps its heading and help line, and this button opens the URL form in a dialog |
| jobs.title | Jobs | Always | Jobs | 8 | | EXACT |
| jobs.description | Jobs | Always | Jobs Eve found and jobs you pasted, with how well each fits your profile. | 90 | AC-8.1 | PROPOSAL |
| jobs.tab.good | Tab | Always | Good matches | 16 | AC-4.5 | EXACT |
| jobs.tab.notMatch | Tab | Always | Not a match | 16 | AC-4.5 | EXACT |
| jobs.tab.all | Tab | Always | All | 6 | AC-4.5 | EXACT |
| jobs.hiddenCount | Line | Hidden > 0 | {n} jobs hidden by your job criteria. | 50 | | PROPOSAL. Singular "1 job hidden". Uses the word "Hidden" |
| jobs.empty.good | Empty | Good matches tab | Jobs that fit your profile appear here. Add a job link above or set up alerts. | 90 | AC-8.2 | PROPOSAL |
| jobs.empty.notMatch | Empty | Not a match tab | Jobs Eve rules out appear here, with the reason. | 60 | status-words.feature PENDING-COPY | PROPOSAL |
| jobs.empty.all | Empty | All tab | Every job Eve finds or you paste appears here. Add a job link above to start. | 90 | AC-8.2 | PROPOSAL |
| posting.detail.applyOnSite | Detail line | Unsupported Application System | You'll apply on the employer's site | 44 | status-words.feature | EXACT |

#### Status words

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| status.checking | Badge | | Checking | 12 | status-words.feature | EXACT |
| status.goodMatch | Badge | | Good match | 14 | | EXACT |
| status.notMatch | Badge | | Not a match | 14 | | EXACT |
| status.couldntCheck | Badge | | Couldn't check | 16 | | EXACT |
| status.hidden | Badge | | Hidden | 10 | | EXACT |
| status.app.draft | Column head, Stage | | Draft | 10 | | EXACT |
| status.app.applied | Column head, Stage | | Applied | 10 | | EXACT |
| status.app.interview | Column head, Stage | | Interview | 12 | | EXACT |
| status.app.offer | Column head, Stage | | Offer | 10 | | EXACT |
| status.app.closed | Column head, Stage | | Closed | 10 | | EXACT |
| status.app.sending | Column head | Advanced on | Sending | 10 | | EXACT |
| status.app.needsYou | Column head | Advanced on or safety | Needs you | 12 | | EXACT |

Posting reason lines (`status.reason.*`). PROPOSAL, limit 100, word cap 25.

| Key | Situation | Copy | Notes |
|---|---|---|---|
| status.reason.waiting.queued | Checking, waiting its turn | Waiting its turn. Eve checks jobs one at a time. | |
| status.reason.waiting.costPause | Checking, cost pause | Waiting. Eve paused checks until {date} to stay within this month's ceiling. | Gherkin PENDING-COPY(why it is waiting) |
| status.reason.waiting.notEnabled | Checking, checks not turned on | Saved. It waits until checks are turned on for your account. | Same meaning as `home.result.waiting.notEnabled` |
| status.reason.inProgress | Checking, running | Eve is checking this job now. | |
| status.reason.notCheckedYet | Hidden, not checked | Not checked while it was hidden. Use Check again on Jobs. | Reworded from today's line |
| status.reason.hidden.* | Hidden, per cause | Reuse `relevanceCopy.postingDetail.hidden.reason` (off-target role, entry-level role, no posted date, older than 60 days). Keep word "Hidden" | Existing, not rewritten here |
| status.reason.notMatch.weak | Not a match, weak Match | Your profile backs only {p}% of the core responsibilities. | Same as home.result.reason.weakMatch |
| status.reason.notMatch.rule | Not a match, a rule | Use the matching `home.result.reason.*` line | One line per rule |
| status.reason.failed | Couldn't check | Eve couldn't finish the check. Try again. | |

Application card reason lines (`status.app.reason.*`). PROPOSAL, limit 70, word cap 12. The line sits under the one status word. It is never a second badge.

| Key | Situation | Copy | Notes |
|---|---|---|---|
| status.app.reason.writing | Draft, generating documents | Writing documents… | EXACT per status-words.feature |
| status.app.reason.docFailed | Draft, generation failed | Couldn't make documents: {cause} | EXACT prefix; cause comes from the backend |
| status.app.reason.queued | Sending, waiting to send | Waiting to send. It goes out in Eve's next daily run. | Resolves the waiting-to-send gap. No clock time promised. 11 words |
| status.app.reason.captcha | Needs you, CAPTCHA | A CAPTCHA stopped Eve. Open Blocked to finish it. | |
| status.app.reason.employerAsked | Interview, employer asked | Employer asked for something | EXACT per status-words.feature meaning, sentence case |
| status.app.reason.sample | Needs you, sample | Waiting for you to review this sample. | |
| status.app.reason.sameCompany | Needs you, same-company hold | On hold. You already applied to this company. | Safe claim: Eve holds it for review, it does not say Eve found a duplicate |
| status.app.reason.blocked | Needs you, other blocked reason | Eve stopped and needs you. Open Blocked for the reason. | Specific reason labels reuse `blockedReasonLabel` |
| status.app.reason.uncertain | Needs you, unsure send | Eve can't tell if this was sent. Check it. | |
| status.app.reason.doesntCount | Advanced on flag | Doesn't count toward your daily cap. | Flag is a line, never a badge |
| status.app.reason.sampleFlag | Advanced on flag | This is a sample. | |
| status.app.reason.override | Advanced on flag | You chose to prepare this anyway. | Not shown when Advanced is off |

#### Applications board

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| applications.title | Page | Always | Applications | 16 | | EXACT |
| applications.description | Page | Always | Every application Eve has prepared, by stage. Move a card when something changes. | 100 | AC-8.1 | PROPOSAL |
| applications.view.board | Toggle | Always | Board | 8 | | EXACT |
| applications.view.list | Toggle | Always | List | 8 | | EXACT |
| applications.view.aria | Toggle group | Always | Choose a view | 20 | | PROPOSAL |
| applications.board.aria | Region | Always | Applications board | 24 | | EXACT |
| applications.column.empty.draft | Empty column | | Prepared applications land here. | 40 | AC-8.2 | PROPOSAL |
| applications.column.empty.applied | Empty column | | Move a card here when you apply. | 40 | | PROPOSAL |
| applications.column.empty.interview | Empty column | | Applications with an interview appear here. | 50 | | PROPOSAL |
| applications.column.empty.offer | Empty column | | Offers appear here. | 28 | | PROPOSAL |
| applications.column.empty.closed | Empty column | | Closed applications appear here. | 40 | | PROPOSAL |
| applications.empty | Whole board | None | Applications appear here once you prepare one. Paste a job on Home to start. | 90 | AC-8.2 | PROPOSAL. Action: Go to Home |
| applications.card.moveAria | Menu button | Per card | Move {title} to… | 40 | AC-6.6 | PROPOSAL |
| applications.move.menuLabel | Menu | Open | Move to… | 12 | AC-6.6 | EXACT |
| applications.move.applied | Menu item | Draft card | I applied | 12 | AC-6.3 | EXACT |
| applications.move.interview | Menu item | | Interview | 12 | AC-6.4 | PROPOSAL |
| applications.move.offer | Menu item | | Offer | 10 | AC-6.4 | PROPOSAL |
| applications.move.closed | Menu item | | Closed | 10 | AC-6.4 | PROPOSAL |
| applications.move.backToApplied | Menu item | | Back to Applied | 18 | AC-6.5 | PROPOSAL |
| applications.move.backToInterview | Menu item | Offer card | Back to Interview | 20 | AC-6.5 | PROPOSAL. Slot added; see BLOCKER[designer] |
| applications.confirm.applied.title | Dialog | Draft to Applied | Mark as applied? | 20 | AC-6.3 | PROPOSAL |
| applications.confirm.applied.body | Dialog | Same | This records that you applied. It can't be undone. | 64 | AC-6.3 | PROPOSAL. 9 words |
| applications.confirm.applied.confirm | Dialog button | Same | I applied | 12 | | PROPOSAL, same words as the menu item |
| applications.toast.applied | Toast | After move | Moved to Applied | 20 | | PROPOSAL |
| applications.toast.moved | Toast | After move | Moved to {column}. Undo | 30 | | PROPOSAL |

Refused board moves. Each refusal shows one reason line beside or in place of the blocked move. PROPOSAL.

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| applications.move.noDraft | Disabled item reason | Applied card, Draft target | Can't go back to Draft. A record that you applied can't be undone. | 80 | AC-6.5, applications-board.feature | Word cap 20. 13 words |
| applications.move.automatic.sending | Reason line | Automatic card in Sending | Eve is sending this one. You can't move it by hand. | 64 | AC-6.7 | Applies to every move out of Sending |
| applications.move.automatic.needsYou | Reason line | Automatic card in Needs you | Eve needs you on this one. Finish it on the page below, not on the board. | 90 | AC-6.7 | Followed by the link below |
| applications.move.automaticLink.blocked | Link | Blocked or same-company card | Open Blocked | 16 | AC-6.7 | |
| applications.move.automaticLink.uncertain | Link | Uncertain card | Open Unsure sends | 20 | AC-6.7 | |
| applications.move.automaticLink.sample | Link | Sample card | Open Check first sends | 24 | AC-6.7 | |
| applications.move.noTarget.sending | Disabled item reason | Any card, Sending target | Sending is set by Eve. You can't move cards there. | 64 | AC-6.7 | Needed because the menu hides these targets for automatic cards only; shown for manual cards if the menu lists them |
| applications.move.noTarget.needsYou | Disabled item reason | Any card, Needs you target | Needs you is set by Eve. You can't move cards there. | 64 | AC-6.7 | Same |
| applications.move.conflict | Alert | Card changed elsewhere | This card changed on another device. The board is up to date now, so try the move again. | 100 | AC-6.2 | |
| applications.move.error | Alert | Move failed | Couldn't move the card. It is back where it was. Try again. | 70 | applications-board.feature PENDING-COPY(could not move) | Word cap 20. 13 words |
| applications.drag.invalid | Live region | Invalid drop | Can't move there. Use Move to… to see where this card can go. | 80 | | Word cap 10 exceeded (13 words). See BLOCKER[designer] |
| applications.list.stage | List column | List view | Stage | 8 | | EXACT |
| application.documents.heading | Detail section | Always | Documents | 14 | AC-6.8 | PROPOSAL |
| application.documents.resume | Link | | Resume | 10 | AC-6.8 | PROPOSAL |
| application.documents.coverLetter | Link | | Cover letter | 14 | AC-6.8 | PROPOSAL |

#### Sidebar skeleton, errors

None. Existing load-error, 404, 500 and sign-in strings are unchanged.

### Launch copy

**Not in scope.** The landing page is deferred in the PRD (backlog item "Landing page realignment").

### Accessibility text

| Key | Control | Text | Notes |
|---|---|---|---|
| a11y.nav.needsYou | Needs you strip | Needs you, {n} items waiting. | Count read once, not twice (visible number is `aria-hidden`) |
| a11y.home.improve.open | Row link | Open {row title} | PROPOSAL |
| a11y.home.improve.dismiss | Dismiss button | Hide Improve your results | PROPOSAL |
| a11y.board.card.move | Card menu button | Move {title} to… | Same as `applications.card.moveAria` |
| a11y.board.column | Column region | {column}, {n} applications | PROPOSAL. Collapsible at 375px: "expand" and "collapse" come from the control state |
| a11y.status.icon | Status icon | Hidden from screen readers; the word beside it carries the meaning | Never icon-only |
| a11y.upload.drop | Drop target | Drop your resume here, or choose a file | PROPOSAL |
| a11y.advanced.switch.locked | Switch | Show automatic applying, locked on. Turn off automatic applying first. | Matches `settings.advanced.locked` |
| a11y.toast.undo | Toast action | Undo the last move | PROPOSAL |

### Conflicts

- BLOCKER[designer]: `applications.drag.invalid` word cap 10 vs 13 words in the clearest wording. Proposed: "Can't move there. Use Move to…" (6 words) and put the hint in the card's menu instead.
- BLOCKER[designer]: slots missing for strings the Gherkin needs. Add `upload.consent.pendingNonOperator`, `upload.error.empty`, `upload.error.tooLarge`, `upload.error.type`, `applications.move.backToInterview` (Offer back to Interview, AC-6.5) and `applications.move.noTarget.sending` / `.needsYou`. The deck writes proposals for all of them so Frontend is not blocked; Designer should confirm placement.
- BLOCKER[designer]: `needs.*.label` and `needs.*.link` are new slots (Needs-you entry labels). The spec only has `nav.needsYou.entry` and `nav.needsYou.aria`. Proposal: the sidebar strip stays "Needs you {n}" and opens a small list with one row per kind using these labels.
- BLOCKER[gherkin]: none. The Gherkin PENDING-COPY labels all resolve to the strings above. navigation.feature uses "Activation Gate", "Blocked", "Uncertain" as working labels; QA should assert "Check first sends", "Blocked" and "Unsure sends" from this deck.
- Note, not a blocker: `find.stack.heading` renames "Stack posts" to "Posts from your field". If the owner wants to keep "Stack posts" on screen, change the heading and keep the helper line.

### TL;DR for downstream agents

The deck is `epics/active/EPIC-0011-simplify-eve/copy-deck.md`. Keys are the Designer slot IDs and are authoritative; Frontend should reference keys, not prose. Strings marked EXACT come from the PRD or Gherkin and must stay verbatim. Everything else is a PROPOSAL awaiting owner review. The automatic-applying nav labels are "Check first sends", "Blocked", "Unsure sends", "Form answers", "Pause and cost", and each page title matches its label. QA asserts the deck text wherever a Gherkin scenario says PENDING-COPY. Open items are the Designer blockers above: a few added slots, one over-long live-region line, and the Needs-you list rows.
