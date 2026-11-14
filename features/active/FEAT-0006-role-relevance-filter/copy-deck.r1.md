# EPIC-0006 Copy deck: Role relevance, posting age, and "Check again" (r1)

## Changelog (r1, revision round 1)

Answers `api-contract.md` v1.18.0 BLOCKER[copywriter] against `prd.r2.md` AC-7.3 to AC-7.5 (before EPIC-0002 slice D, a non-Operator's Check again moves postings to `waiting_to_be_checked` with no check scheduled) and `gherkin/per-candidate-tenancy.feature` r3, which asserts `postings.checkAgain.toast.waiting` by key.

- **Added** `postings.checkAgain.toast.waiting` (singular and plural) for `queued > 0 && movedTo === "waiting_to_be_checked"`, and `postings.announce.waiting`. Frontend drops the contract's interim use of `postings.checkAgain.toast.queued` for this case.
- **Added** the board waiting notice as deck rows: `postings.waitingNotice.text` (Operator, cost pause; this was only a proposal under Conflicts in r0) and the new non-Operator variant `postings.waitingNotice.textInvitee`. `postings.waitingNotice.link` "See them" is unchanged. Both replace the built "{q} saved link(s) aren't checked yet…" text.
- **Revised** the `posting_hidden` API message. Old: "This Job Posting is hidden from your board. No new Application can start from it." New: "This Job Posting is hidden from your board. Eve won't start a new Application or sample from it. Reload the page to see why." The old text gave no next step and was wrong for `POST /v1/applications/{id}/sample`, where the Application already exists. Recorded as row `api.error.posting_hidden`.
- **Glossary**: added "the person who runs your Eve" (how a non-Operator reads the Operator, from EPIC-0002 `copy-deck.r6.md`) and "waiting to be checked".
- **Conflicts**: the r0 waiting-notice BLOCKER[designer] is closed by design-spec.r1. New: BLOCKER[backend-engineer] (no field tells the web which waiting-notice variant to show) and a non-blocking BLOCKER[designer] (spec slots for the two new strings).
- Every other row is unchanged from r0.

Inputs (r1 adds `prd.r2.md`, `design-spec.r1.md`, `api-contract.md` v1.18.0, `gherkin/per-candidate-tenancy.feature` r3, EPIC-0002 `copy-deck.r6.md`): `prd.r1.md` (P1 to P15 applied), `design-spec.md` ("Copy slots"), `gherkin/*.feature` (r1), `DESIGN.md`, `CONTEXT.md`, EPIC-0004 `copy-deck.md`, EPIC-0002 `copy-deck.r4.md` (the brief named `copy-deck.r6.md`; it does not exist, r4 is the latest), EPIC-0005 `copy-deck.md`, built strings in `apps/web/src/entities/job-posting/model/copy.ts`, `postings-copy.ts` and `features/paste-job-link/ui/add-job-link.tsx`.

### Voice and tone

Eve's voice is unchanged from EPIC-0004 and EPIC-0002: short, literal, second person. It names the cause and the next step. It never apologises.

| Adjective | Do | Don't |
|---|---|---|
| Plain | "Hidden from your board: no posted date." | "This posting has been filtered from your feed." |
| Exact | "1,293 postings hidden: 1,247 off-target roles, 12 entry-level and 34 older than 60 days." | "Some postings are hidden based on your preferences." |
| Calm | "Nothing new to check. Those postings are already queued." | "Oops, you already did that!" |

Tone by context:

- **Success.** A fact with its number. "4 postings queued for a check." No exclamation marks, no praise.
- **Error.** Cause, then the action that fixes it. A failure line names the action that actually retries it, never one that does nothing (AC-7.7).
- **Empty.** Say why the board is empty and what changes it. When nothing is wrong, the copy does not sound alarmed: hidden postings are kept, not lost.
- **Consequential confirmation.** "Check again" spends money, so the dialog names the count and the spend. It is not destructive and says nothing about loss.

Mechanics, matching built copy: sentence case; straight quotes and apostrophes; no em dashes, en dashes or parentheses in UI strings; full stop on sentences, none on labels, buttons, badges and titles; numbers in digits with en-US grouping through `formatCopy` ("1,293"); contractions fine; "Match", "Career Profile", "Job Posting", "Job Source" capitalised as in `CONTEXT.md`; "job criteria" lower case mid-sentence; "Check again" capitalised as the action's name inside sentences.

### Glossary

| Term | Use | Avoid | Notes |
|---|---|---|---|
| hidden | A stored posting kept off every tab and out of evaluation; "Hidden from your board", "{n} postings hidden" | deleted, archived, excluded, filtered out, removed | `CONTEXT.md` "Hidden posting" (PRD Supersessions). "Excluded" is already a status (violated rule), so it never means hidden. |
| board | The Job Postings page as the Candidate reads it; "your board" | feed, list (for the page), dashboard (for the page) | "Job Postings" stays the page and breadcrumb name. |
| Role families | Settings field legend; "role families" mid-sentence | categories, job types, disciplines, role filter | Plural for the field, singular "role family" for one. |
| Family labels | The 13 AC-1.2 labels exactly (deck rows `family.*`) | "Senior frontend", "DevOps and platform", "People management" | Gherkin asserts the old three labels are gone. |
| off-target role | A titled posting whose family is not selected, or any `not_software_role` skip | irrelevant, unwanted, wrong role | Reason phrase on the board line, detail notice and paste result. |
| entry-level | A title below the seniority floor | junior (as the umbrella), low-level | "Entry-level" covers intern, junior, graduate, apprentice and the rest (AC-2.2). |
| Seniority | Settings field legend; "your seniority setting" mid-sentence | level filter, seniority floor | "Floor" is internal vocabulary only. |
| posted date | When the source says the employer published the posting | publish date, listing date, created date | `CONTEXT.md` "Posted date". |
| Posted / Updated | Age label verbs and detail fact labels | Published, Listed, Last modified | "Updated" only for basis `updated` (AC-5.3). |
| Check again | The page action that re-queues failed and not-checked postings | Retry, Re-run, Re-evaluate, Recheck | Always this exact name in failure lines, panel and dialog. |
| check | One Eligibility and Match check by the AI | evaluation, assessment, scan | "Evaluation" stays internal. |
| queue / queued | What "Check again" does to a posting | schedule, submit, send | "queued for a check". |
| Not checked | Badge for `evaluation_failed` (built text, moved into the deck) | Failed, Error | Warning variant. |
| Not checked yet | Badge for visible `not_checked` | Unchecked, Pending, New | Gherkin-fixed. Neutral variant. |
| AI spend | What a check costs | credits, tokens, budget | Used in the dialog (Gherkin: "says each check uses AI spend"). |
| cost ceiling | The monthly AI spend limit | budget, cap, quota | Built Settings name "Cost ceiling". |
| cost pause | When the ceiling stops new checks | budget pause, throttle | Built term. |
| choose | What the Candidate does to a family checkbox | tick, enable, toggle | Matches the built "choose" wording; never "check", which is taken by AI checks. |
| the person who runs your Eve | (r1) The Operator, as a non-Operator reads it | the Operator, the admin, the owner, a name or email | EPIC-0002 `copy-deck.r6.md` glossary and C33. Used in the waiting toast and invitee waiting notice. |
| waiting to be checked / moved to waiting | (r1) Status `waiting_to_be_checked`; "moved to waiting" in the non-Operator toast | paused, on hold, deferred | Built badge "Waiting to be checked". "Queued" stays reserved for a real check in the queue. |
| turns on checks for you | (r1) What has to happen before a non-Operator's postings are checked (EPIC-0002 slice D) | enables evaluation, activates, upgrades | No date or condition is given, because none is scheduled. |

### Copy deck

Char limits are maximums for the rendered string with worst realistic values (counts up to 10,000). Word budgets come from the design spec. "Fixed" means PRD or Gherkin quotes the text and it must not change. `{n}` and other placeholders are filled with `formatCopy`.

#### Settings, Job criteria (B1)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| jobCriteria.section.desc | Settings, section description | always | These criteria decide which postings Eve shows and ranks. Saving applies them to postings Eve already found. | 110 | — | 17 words. Replaces C-JC-SEC-DESC. "Applies" is true for both kinds of change: families and floor hide or show with no AI call, Match and lists re-decide as before. |
| jobCriteria.families.legend | Fieldset legend | always | Role families | 13, fixed | target-families: "lists these checkboxes"; a11y: "grouped under the accessible name \"Role families\"" | Accessible name of the group must stay exactly "Role families". See BLOCKER[designer] on the counter. |
| jobCriteria.families.count | Beside legend | always | {n} of 13 | 8 | — | Same form as C-JC-LIST-COUNT. "0 of 13" after a refused save. Tabular figures. |
| jobCriteria.families.help | Under legend | always | Postings in unselected families stay hidden and get no AI check. Choose one again and its postings return unchanged. | 115 | AC-1.7, 3.1, 4.4 | 19 words. |
| jobCriteria.families.errorNone | Under helper | Save with zero families | Choose at least one role family. | 32 | target-families: "its at-least-one-family message" | Cleared on the next change. |
| jobCriteria.families.errorServer | Under helper | 400 field error on families | Couldn't save your role families. Reload the page and choose them again. | 72 | target-families: "field-level error on the target families field" (API only) | 12 words. The API message is not shown for this field. |
| family.senior_frontend | Label: Settings, filter panel, Family column, detail | always | Frontend | 8, fixed | role-family-catalog AC-1.2 | Key unchanged. |
| family.technical_lead | same | always | Hands-on technical lead | 23, fixed | same | |
| family.fullstack | same | always | Fullstack | 9, fixed | same | |
| family.product_engineering | same | always | Product engineering | 19, fixed | same | |
| family.software_engineering | same | always | Software engineering | 20, fixed | same | New. |
| family.backend | same | always | Backend | 7, fixed | same | |
| family.mobile | same | always | Mobile | 6, fixed | same | |
| family.platform_engineering | same | always | Platform engineering | 20, fixed | same | New. |
| family.devops_platform | same | always | DevOps and SRE | 14, fixed | same | Was "DevOps and platform". |
| family.people_management | same | always | Engineering management | 22, fixed | same | Was "People management". |
| family.data_ml | same | always | Data and ML | 11, fixed | same | New. |
| family.solutions_customer | same | always | Solutions and customer engineering | 34, fixed | same | New. Wraps, never truncates. |
| family.other | same | always | Other | 5, fixed | same | |
| jobCriteria.families.example.senior_frontend | Example line under checkbox | always | e.g. Senior Frontend Engineer, UI Engineer | 42 | — | Every example title must classify into its own family under the AC-1.3 classifier. QA can use these as extra fixtures. |
| jobCriteria.families.example.technical_lead | same | always | e.g. Tech Lead, Lead Engineer, Team Lead | 40 | — | |
| jobCriteria.families.example.fullstack | same | always | e.g. Full Stack Developer | 25 | — | |
| jobCriteria.families.example.product_engineering | same | always | e.g. Product Engineer | 21 | — | |
| jobCriteria.families.example.software_engineering | same | always | e.g. Software Engineer, Staff Engineer, Principal Engineer | 58 | — | Tells the Candidate that unspecialised Staff and Principal titles land here. |
| jobCriteria.families.example.backend | same | always | e.g. Backend Engineer | 21 | — | |
| jobCriteria.families.example.mobile | same | always | e.g. iOS Engineer, Android Developer | 35 | — | |
| jobCriteria.families.example.platform_engineering | same | always | e.g. Platform Engineer | 22 | — | |
| jobCriteria.families.example.devops_platform | same | always | e.g. DevOps Engineer, Site Reliability Engineer | 47 | — | |
| jobCriteria.families.example.people_management | same | always | e.g. Engineering Manager, Director, Head of Engineering | 55 | — | Discloses P3: directors and heads of engineering sit here. If the owner rejects P3, drop "Director, Head of Engineering". |
| jobCriteria.families.example.data_ml | same | always | e.g. Data Engineer, Data Scientist, ML Engineer | 47 | — | |
| jobCriteria.families.example.solutions_customer | same | always | e.g. Solutions Architect, Technical Account Manager | 51 | — | |
| jobCriteria.families.example.other | same | always | Anything else, e.g. QA or Hardware Engineer | 43 | — | |
| jobCriteria.seniority.legend | Fieldset legend | always | Seniority | 9, fixed | target-families: "the field \"Seniority\"" | |
| jobCriteria.seniority.option.all | Radio label | always | Show all levels | 15, fixed | target-families: "exactly the options" | |
| jobCriteria.seniority.option.hideEntry | Radio label | always | Hide intern, junior, graduate and entry-level roles | 51, fixed | same | Default and migrated value. |
| jobCriteria.seniority.option.hideEntry.help | Under option 2 | always | Mid-level titles and titles with no level stay on your board. | 61 | AC-2.2, 2.3 | 11 words. |

Unchanged EPIC-0004 slots used by this section: C-JC-SEC-TITLE "Job criteria", C-JC-SAVE "Save changes", C-JC-SAVING "Saving…", C-JC-SAVED "Saved.", C-JC-SAVE-ERR-API, C-JC-SAVE-ERR-NET "Couldn't save your job criteria. Nothing changed. Try again." (Gherkin quotes the last one).

#### Posting age and posted date (B2)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| posting.age.posted | Row and card meta line, detail header | `ageDays ≥ 31`, basis published | Posted {n} days ago | 21, fixed pattern | posting-age: "Posted 31 days ago", "Posted 45 days ago", "Posted 60 days ago" | {n} is always 31 or more, so no singular. Detail can reach "Posted 1,204 days ago". |
| posting.age.updated | same | `ageDays ≥ 31`, basis updated | Updated {n} days ago | 22, fixed pattern | posting-age: "Updated 45 days ago" | Same icon and style; the verb is the difference. |
| postingDetail.posted.label | Detail fact label | dated, basis published | Posted | 6 | posting-age AC-6.4 "for when it was posted" | Value: `formatWatDate`, e.g. "1 Aug 2026". |
| postingDetail.updated.label | Detail fact label | dated, basis updated | Updated | 7 | posting-age AC-6.4 "for when it was updated" | Value as above. |

#### Hidden-counts line (B3)

Composition: `{total}: {reasons}.` then a space and the link. Reasons appear in AC-3.4 order (off-target, entry-level, no posted date, older than 60 days), zero counts left out.

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| postings.hidden.total | Board, line lead | total = 1 / total > 1 | 1 posting hidden / {n} postings hidden | 22 | hidden-postings-board: "naming 1,293 postings hidden", "naming 1 posting hidden" | |
| postings.hidden.reason.offTarget | Reason phrase | count = 1 / > 1 | 1 off-target role / {n} off-target roles | 23 | "1,247 off-target roles", "1 off-target role" | |
| postings.hidden.reason.belowFloor | Reason phrase | count > 0 | {n} entry-level | 15 | "12 entry-level" | Same form for 1. |
| postings.hidden.reason.undated | Reason phrase | count > 0 | {n} with no posted date | 23 | "2 with no posted date", "2,222 with no posted date" | Gherkin wording, not the spec's draft "without a posted date". |
| postings.hidden.reason.stale | Reason phrase | count > 0 | {n} older than 60 days | 22 | "34 older than 60 days" | |
| postings.hidden.join | Separator rules | — | One reason: "{a}". Two: "{a} and {b}". Three or four: "{a}, {b} and {c}" with commas between all but the last pair, no serial comma. Line ends with a full stop before the link. | — | "4 off-target roles and 2 with no posted date"; "1,247 off-target roles, 12 entry-level and 34 older than 60 days" | Worst case, all four at 4 digits plus the link: 142 chars, wraps to 4 lines at 375px. |
| postings.hidden.link | Link after the line | line shown, not in all-hidden state | Change job criteria | 19, fixed | "links to Settings > Job criteria"; "accessible name that names Job criteria" | Same name and target as C-JC-EMPTY-ACTION. Goes to `/settings#job-criteria`. |

Rendered examples: "1,293 postings hidden: 1,247 off-target roles, 12 entry-level and 34 older than 60 days. Change job criteria" / "1 posting hidden: 1 off-target role. Change job criteria" / all-hidden state: "2,222 postings hidden: 2,222 with no posted date."

#### All-hidden empty state (B4)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| postings.allHidden.title | Empty state h2 | every stored posting hidden, no filter | Every posting Eve found is hidden | 33 | "the empty state says Eve holds postings but shows none"; "it is not the first-run state" | No full stop, like the built first-run title. |
| postings.allHidden.body | Body | `hiddenCounts.undated` is 0 | Your role families, seniority setting and the 60-day age limit decide what shows. The line above gives each reason. | 115 | "does not say dates fill in on the next source read" | 19 words. |
| postings.allHidden.bodyUndated | Body | `hiddenCounts.undated > 0` | Posted dates fill in the next time Eve reads each Job Source. Your job criteria decide the rest. | 96 | "it says dates fill in on the next source read"; migration AC-8.4 | 18 words. Tonight's state after the migration. |
| postings.allHidden.action | Outline link | this state | Change job criteria | 19, fixed | "offers a link to Settings > Job criteria"; "exactly one link" | The hidden line drops its own link in this state. |

#### "Check again" panel, dialog and outcomes (B5)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| postings.checkAgain.panel.text | Panel fact | count = 1 / > 1 | 1 posting on your board hasn't been checked. / {n} postings on your board haven't been checked. | 51 | check-again: "shows the count 3", "single count 4" | 8 words. "On your board" carries "across all tabs" without naming tabs. Counts `evaluation_failed` plus visible `not_checked` (P14). |
| postings.checkAgain.panel.action | Outline button | panel shown | Check again | 11, fixed | every check-again scenario: presses "Check again" | Name holds no count; the panel text is its description. |
| postings.checkAgain.dialog.title | Dialog title | open, n = 1 / > 1 | Check 1 posting again? / Check {n} postings again? | 28 | "a confirmation names 929 postings" | 4 words. One line. |
| postings.checkAgain.dialog.body | Dialog body | open | Each check uses AI spend and counts toward this month's cost ceiling. If the ceiling is reached, the rest wait until the cost pause ends. | 137 | "it says each check uses AI spend" | 25 words. No price or estimate (backlog). |
| postings.checkAgain.dialog.cancel | Button | open | Cancel | 6 | "cancels the confirmation" | Initial focus. |
| postings.checkAgain.dialog.confirm | Filled button | open, n = 1 / > 1 | Check 1 posting / Check {n} postings | 21 | "confirms" | 3 words. "Check {n}" alone reads as a checkbox count, so the noun stays. Not destructive styling. |
| postings.checkAgain.dialog.pending | Button while pending | request running | Queuing… | 8 | — | Single ellipsis character, like "Saving…". |
| postings.checkAgain.dialog.errorNet | Inline alert in dialog | 5xx, network, 4xx without message, response missing `queued` | Couldn't queue the checks. Nothing changed. Try again. | 54 | — | C-ERR-2 form. Confirm button is the retry. |
| postings.checkAgain.dialog.errorApi | Inline alert in dialog | 4xx with message | {error.message} | — | check-again: "The request is missing a valid CSRF token." (API) | Verbatim, no wrapper. 401 goes to sign-in, C-AUTH-2 "Your session ended. Sign in with Google again to continue where you left off." |
| postings.checkAgain.toast.queued | Success toast | queued = 1 / > 1 | 1 posting queued for a check. / {k} postings queued for a check. | 35 | "the dashboard confirms that 4 postings were queued" | |
| postings.checkAgain.toast.nothingNew | Info toast | queued = 0 | Nothing new to check. Those postings are already queued. | 56 | AC-7.5 "pressing twice" | Info tone. |
| postings.announce.queued | sr-only page status | after queued toast | Same text as postings.checkAgain.toast.queued | 35 | — | Fires only for queued > 0 and `movedTo` `checking`. |
| postings.checkAgain.toast.waiting | Info toast | (r1) `queued > 0`, `movedTo` `waiting_to_be_checked` (non-Operator before EPIC-0002 slice D), n = 1 / > 1 | 1 posting moved to waiting. It isn't checked until the person who runs your Eve turns on checks for you. / {k} postings moved to waiting. They aren't checked until the person who runs your Eve turns on checks for you. | 113 | per-candidate-tenancy: "shows the toast postings.checkAgain.toast.waiting for the count 3", "in its count-1 form" (by key) | (r1) Info tone, not success: nothing was queued for a check. Names no date and no promise that checks will come. Never names the Operator (EPIC-0002 C33). Replaces the contract's interim fallback to `toast.queued`. Longer than the queued toast; see BLOCKER[designer]. |
| postings.announce.waiting | sr-only page status | (r1) after waiting toast | Same text as postings.checkAgain.toast.waiting | 113 | — | (r1) Fires only for queued > 0 and `movedTo` `waiting_to_be_checked`. |

#### Waiting notice, Ranked tab (r1)

Shown when `waitingToBeCheckedCount > 0`. Replaces the built `copy.ts` `waitingNotice` ("{q} saved link(s) aren't checked yet. They're checked when the cost pause ends, then ranked with the rest."), which named only saved links. The variant follows the Candidate, not the posting: before EPIC-0002 slice D, every waiting posting of a non-Operator waits for checks to be turned on, and every waiting posting of the Operator waits for the cost pause.

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| postings.waitingNotice.text | Ranked tab notice, `role="status"` | Operator, q = 1 / > 1 | 1 posting is waiting to be checked. Eve checks it when the cost pause ends, then ranks it with the rest. / {q} postings are waiting to be checked. Eve checks them when the cost pause ends, then ranks them with the rest. | 115 | EPIC-0001 postings-page-filter WEB-39 and discovery.feature:250 quote the old text; see BLOCKER[gherkin] | (r1) 21 words, within design-spec.r1's 22. Covers pasted links and Check-again postings alike. No "(s)". |
| postings.waitingNotice.textInvitee | Ranked tab notice, `role="status"` | (r1) non-Operator before EPIC-0002 slice D, q = 1 / > 1 | 1 posting is waiting to be checked. It isn't checked until the person who runs your Eve turns on checks for you. / {q} postings are waiting to be checked. They aren't checked until the person who runs your Eve turns on checks for you. | 122 | — | (r1) 22 words, at design-spec.r1's limit. No cost-pause wording: the cost pause does not release these postings (AC-7.4). No timing. Needs a response field to choose it; see BLOCKER[backend-engineer]. |
| postings.waitingNotice.link | Link after either text | notice shown | See them | 8, fixed | WEB-39 | Unchanged built text. Goes to `/postings?tab=all`, no filter. |

#### API error message shown verbatim (r1)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| api.error.posting_hidden | `409 posting_hidden` message, shown verbatim wherever the web shows API messages (start-Application and sample actions) | (r1) posting hidden for the session Candidate | This Job Posting is hidden from your board. Eve won't start a new Application or sample from it. Reload the page to see why. | 124 | hidden-postings-applications-and-links:160 and per-candidate-tenancy:160 quote the r0 contract text; see BLOCKER[gherkin] | (r1) Revised. The UI never offers these actions on a hidden posting, so a person sees this only on a stale page (a save in another tab, or WAT midnight aging a posting past 60 days). Reloading shows the hidden notice with its reason (B6). Old text "No new Application can start from it." was wrong for the sample route, where the Application exists, and gave no next step. |

#### Posting status and failure lines (rows, cards, detail)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| posting.status.notCheckedYet | Status badge | visible, status `not_checked` | Not checked yet | 15, fixed | settings-apply: "with the \"Not checked yet\" state"; "the two states have different text" | Neutral outline badge, `CircleDotDashed`. |
| posting.notCheckedYet.line | Reason line | visible, status `not_checked` | Not checked while it was hidden. Use Check again on Job Postings. | 65 | settings-apply AC-4.3; check-again AC-7.3 | 11 words. True for both origins: hidden when stored, and returned to `not_checked` by a check that found it hidden. Show only on visible postings; a hidden posting's detail page shows the hidden notice instead, because Check again would not send it. |
| posting.status.failed | Status badge | `evaluation_failed` | Not checked | 11, fixed | settings-apply: "its failed \"Not checked\" line" | Built text, moved from `posting-badges.tsx` into the deck (resolves FE3-3). |
| posting.failure.provider_error | Reason line | kind `provider_error` | Not checked: Anthropic didn't answer. Use Check again on Job Postings to retry. | 79, fixed | evaluation-failure-lines: PRD example, quoted | Replaces "…Paste the link again later." |
| posting.failure.invalid_output | Reason line | kind `invalid_output` | Not checked: the AI answer couldn't be used. Use Check again on Job Postings to retry. | 86 | "names \"Check again\" as the way to retry" | Replaces "…Paste the link again later." |
| posting.failure.timed_out | Reason line | kind `timed_out` | Not checked: the check took too long. Use Check again on Job Postings to retry. | 79 | same | Replaces "…Paste the link again later." |
| posting.failure.not_configured | Reason line | kind `not_configured` | Not checked: the Anthropic API key isn't set on the server. Set it there, then use Check again. | 94 | "names the cause \"the Anthropic API key isn't set on the server\""; "names a server-side setup step"; "offers no dashboard action or link" | 18 words, over the 15-word budget. See BLOCKER[designer]. "There" points at the server, not the dashboard. Plain text, no link. |
| posting.failure.not_approved | Reason line | kind `not_approved` | Not checked: Anthropic isn't approved yet. | 42 | "names the cause \"Anthropic isn't approved yet\"" | Unchanged built text; listed so every kind has a key. |
| posting.failure.no_career_profile | Reason line | kind `no_career_profile` | Not checked: the Career Profile isn't approved. Approve it, then use Check again. | 80 | "names the cause \"the Career Profile isn't approved\"" | Built text "approve your Career Profile first" does not contain the Gherkin cause, so it changes. No design slot: see BLOCKER[designer]. |
| posting.failure.posting_unavailable | Reason line | kind `posting_unavailable` | Not checked: the posting couldn't be read. | 42 | "names the cause \"the posting couldn't be read\"" | Unchanged built text. |

**Replacement for the "Paste the link again later." strings.** A search of `apps/` finds the phrase only in `apps/web/src/entities/job-posting/model/copy.ts` (`evaluationFailureLine`) and in the stale build output `apps/web/dist/assets/job-posting-*.js`, which the next build regenerates. Replace in `copy.ts`:

| Line | Kind | Current | Replacement |
|---|---|---|---|
| 170 | `provider_error` | Not checked: Anthropic didn't answer. Paste the link again later. | Not checked: Anthropic didn't answer. Use Check again on Job Postings to retry. |
| 171 | `invalid_output` | Not checked: the AI answer couldn't be used. Paste the link again later. | Not checked: the AI answer couldn't be used. Use Check again on Job Postings to retry. |
| 172 | `timed_out` | Not checked: the check took too long. Paste the link again later. | Not checked: the check took too long. Use Check again on Job Postings to retry. |
| 169 | `not_configured` | Not checked: the Anthropic API key isn't configured on the server. | Not checked: the Anthropic API key isn't set on the server. Set it there, then use Check again. |
| 173 | `no_career_profile` | Not checked: approve your Career Profile first. | Not checked: the Career Profile isn't approved. Approve it, then use Check again. |

The daily summary email has no evaluation-failure entries today: its Failures list holds only `documents_blocked` and `documents_failed` Applications (`notification-sender.ts` `FAILURE_LABEL`). The evaluation-failure-lines email scenario passes with no change, and no email string is added.

#### Hidden posting detail notice (B6)

Each title starts with the Gherkin reason phrase, so the notice "names the hidden reason" exactly.

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| postingDetail.hidden.reason.off_target | Notice title | first reason off-target | Hidden from your board: off-target role, not one of your role families. | 71 | applications-and-links: names "off-target role" | 12 words. Also true for a `not_software_role` skip, which has no family. |
| postingDetail.hidden.reason.below_seniority_floor | Notice title | first reason below floor | Hidden from your board: entry-level role, below your seniority setting. | 70 | names "entry-level role" | 10 words. |
| postingDetail.hidden.reason.undated | Notice title | first reason undated | Hidden from your board: no posted date. | 39 | names "no posted date" | |
| postingDetail.hidden.reason.older_than_60_days | Notice title | first reason older than 60 days | Hidden from your board: posted more than 60 days ago. | 53, fixed | "the notice reads \"Hidden from your board: posted more than 60 days ago.\"" | PRD example kept verbatim, also for basis `updated`: the stored date is the evidence either way. |
| postingDetail.hidden.body | Notice description | notice shown | Eve keeps this posting, and any Application for it still links here. No new Application can start from it. | 106 | AC-3.8, 3.9 | 19 words. |
| postingDetail.hidden.link | Notice link | off-target or below floor | Change job criteria | 19 | "links to Settings > Job criteria" / "has no link" | Absent for undated and older-than-60-days reasons (P15). |

#### Add a job link, hidden result (B7)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| addJobLink.hidden.created | Status line under field | created, hidden | Saved, but hidden: {reason}. | 48 | posted-date: "says the link was saved and is hidden because of \"<reason>\"" | PRD example "Saved, but hidden: no posted date." Replaces the success toast in this case. |
| addJobLink.hidden.existing | Status line under field | known, hidden | You already have this Job Posting. It's hidden: {reason}. | 77 | posted-date: "says the link is already saved and is hidden because it has no posted date" | Extends built C-LINK-2 "You already have this Job Posting." |
| addJobLink.hidden.view | Link after either line | either line | View it | 7 | — | Built link text. |
| addJobLink.hidden.reason.off_target | Reason phrase | first reason | off-target role | 15 | "off-target role" | Lower case; filled into the two lines. |
| addJobLink.hidden.reason.below_seniority_floor | Reason phrase | first reason | entry-level role | 16 | "entry-level role" | |
| addJobLink.hidden.reason.undated | Reason phrase | first reason | no posted date | 14 | "no posted date" | |
| addJobLink.hidden.reason.older_than_60_days | Reason phrase | first reason | posted more than 60 days ago | 28 | "posted more than 60 days ago" | |

Rendered: "Saved, but hidden: no posted date. View it" / "You already have this Job Posting. It's hidden: entry-level role. View it".

### Launch copy

**Not in scope**

### Accessibility text

| Element | Accessible text | Notes |
|---|---|---|
| Role families fieldset | Name "Role families" (legend only); description: jobCriteria.families.count, jobCriteria.families.help, plus jobCriteria.families.errorNone when shown | Gherkin asserts the group name is exactly "Role families". The counter must be a description, not part of the legend. See BLOCKER[designer]. |
| Family checkbox | Name = `family.{key}` label; description = its example line | |
| Seniority radio group | Name "Seniority"; option names = the two labels; option 2 described by its helper | |
| Age label | Visible text inside `<time dateTime="{postedOn}">`, read with the title cell | `CalendarClock` `aria-hidden`. |
| Posted date fact | "Posted 1 Aug 2026" or "Updated 1 Aug 2026" read as label then value | |
| Hidden-counts line | Plain paragraph; link name "Change job criteria" | `EyeOff` `aria-hidden`. Not a live region. |
| All-hidden empty state | h2 = postings.allHidden.title; link "Change job criteria" | `EyeOff` `aria-hidden`. |
| Check again button | Name "Check again"; `aria-describedby` the panel text ("929 postings on your board haven't been checked.") | `TriangleAlert` `aria-hidden`. |
| Check again dialog | Accessible name = dialog title; description = dialog body; error alert `role="alert"` | Confirm name includes the count, e.g. "Check 929 postings". |
| Pending confirm button | "Queuing…" with `aria-busy` | |
| Not checked yet badge | Text "Not checked yet" | `CircleDotDashed` `aria-hidden`. |
| Hidden notice | Title and body read in page order; link "Change job criteria" when present | Static, no live role. |
| Paste status line | `role="status"`, announced on change; link "View it" | Linked to the input with `aria-describedby`, like the built line. |
| Waiting toast (r1) | Text of postings.checkAgain.toast.waiting, announced once through postings.announce.waiting | Info toast, not an alert. |
| Waiting notice (r1) | `role="status"` (unchanged from slice 8d); text is postings.waitingNotice.text or .textInvitee; link "See them" | `Clock` `aria-hidden`. |

### Conflicts

- BLOCKER[designer]: accessibility, Role families legend → design-spec "Accessibility requirements" puts the counter inside the legend ("Role families, 9 of 13"), so the group's accessible name becomes "Role families 9 of 13". Gherkin target-families-and-seniority-settings.feature:271 asserts the accessible name "Role families". Proposed change: legend text "Role families" only; render the counter beside it and link it with `aria-describedby`, as C-JC-LIST-COUNT does.
- BLOCKER[designer]: `posting.failure.no_career_profile` slot missing → Gherkin evaluation-failure-lines.feature "Precondition failure lines name the cause" asserts "the Career Profile isn't approved", which the built line ("approve your Career Profile first") does not contain. Proposed: add the slot with "Not checked: the Career Profile isn't approved. Approve it, then use Check again." (in the deck above). Also add `posting.failure.not_approved` and `posting.failure.posting_unavailable` slots so every failure kind is keyed; their built text already satisfies Gherkin.
- BLOCKER[designer]: `posting.failure.not_configured` budget ≤15 words → the line needs the Gherkin cause (11 words) plus a server-side step and the retry. Proposed: raise this slot to ≤18 words for "Not checked: the Anthropic API key isn't set on the server. Set it there, then use Check again." (94 chars). The row wraps; nothing truncates.
- (r1) Closed: the r0 waiting-notice BLOCKER[designer]. design-spec.r1 added `postings.waitingNotice.text`; the deck now carries it as a row.
- BLOCKER[backend-engineer]: (r1) `JobPostingsResponse` and `GET /v1/session` carry no field that tells the web whether the session Candidate is the Operator, so the web cannot choose between `postings.waitingNotice.text` and `postings.waitingNotice.textInvitee` on page load. The toast needs nothing new, because it keys off `movedTo`. Proposed: add `waitingReason: z.enum(["cost_pause", "checks_not_enabled"])` to `JobPostingsResponse` (`checks_not_enabled` for every non-Operator before EPIC-0002 slice D), so the copy follows the server rule and no role flag reaches the client. Until it lands, Frontend shows `postings.waitingNotice.text` to everyone; it is wrong for non-Operators but promises no specific date.
- BLOCKER[designer]: (r1) non-blocking. design-spec.r1 has no slots for `postings.checkAgain.toast.waiting`, `postings.waitingNotice.textInvitee` or `api.error.posting_hidden`; the API contract and Gherkin r3 asked for them by key. Proposed: add the three slots as written here. The waiting toast is up to 20 words, longer than the queued toast; it is info tone and wraps in the toast, nothing truncates.
- BLOCKER[gherkin]: (r1) `hidden-postings-applications-and-links.feature:160` and `per-candidate-tenancy.feature:160` quote the r0 contract message "This Job Posting is hidden from your board. No new Application can start from it." → proposed: "This Job Posting is hidden from your board. Eve won't start a new Application or sample from it. Reload the page to see why." (`api.error.posting_hidden`), or assert by key. Reason: the old text is wrong for the sample route and names no next step. The contract message (api-contract.md line 35) changes with it: BLOCKER[backend-engineer].
- BLOCKER[backend-engineer]: (r1) update the `posting_hidden` message in `api-contract.md` line 35 and `apps/api/src/http/api-exception.ts` to `api.error.posting_hidden`.
- BLOCKER[gherkin]: (r1) non-blocking. EPIC-0001 `postings-page-filter.feature:472` (WEB-39) and `discovery.feature:250` quote the built "2 saved link(s) aren't checked yet. They're checked when the cost pause ends, then ranked with the rest." This deck replaces it with `postings.waitingNotice.text` ("2 postings are waiting to be checked. Eve checks them when the cost pause ends, then ranks them with the rest."). Those scenarios need the new text or a key citation in the same change.
- BLOCKER[gherkin]: non-blocking. Copy is now final, so the content-assertion steps can cite deck keys, as EPIC-0004 r3 did: "its at-least-one-family message" → jobCriteria.families.errorNone; "the empty state says Eve holds postings but shows none" / "says dates fill in on the next source read" → postings.allHidden.title / bodyUndated; "a confirmation names 929 postings … says each check uses AI spend" → postings.checkAgain.dialog.title / body; "the dashboard confirms that 4 postings were queued" → postings.checkAgain.toast.queued; "the paste result says the link is already saved" → addJobLink.hidden.existing ("You already have this Job Posting. It's hidden: …"; it does not contain the word "saved"); "or the Copywriter's approved equivalent" in evaluation-failure-lines.feature:41 and hidden-postings-applications-and-links.feature:68 can drop, since the deck keeps both PRD strings verbatim. No asserted text changes.

### TL;DR for downstream agents

(r1) The deck is `epics/active/EPIC-0006-role-relevance-filter/copy-deck.r1.md`; it supersedes `copy-deck.md`, and its slot keys are authoritative. r1 changes three things. First, a non-Operator's Check again (`queued > 0`, `movedTo` `waiting_to_be_checked`) shows the info toast `postings.checkAgain.toast.waiting`: "{k} postings moved to waiting. They aren't checked until the person who runs your Eve turns on checks for you." (singular: "1 posting moved to waiting. It isn't checked until…"). Do not show `toast.queued` in that case. Second, the Ranked waiting notice replaces the built "saved link(s)" text: the Operator sees `postings.waitingNotice.text` (cost pause), and a non-Operator should see `postings.waitingNotice.textInvitee` (no cost-pause wording, no timing). The web cannot pick the variant until the API exposes a waiting reason (BLOCKER[backend-engineer]); until then show `.text` to everyone. Third, the `409 posting_hidden` message changes to "This Job Posting is hidden from your board. Eve won't start a new Application or sample from it. Reload the page to see why." The contract, `api-exception.ts` and the two Gherkin lines that quote the old message need the same change. The EPIC-0001 scenarios WEB-39 and discovery.feature:250 also quote the old waiting notice. All r0 rows and fixed strings are unchanged: the 13 family labels, "Role families", "Seniority", both seniority options, "Posted {n} days ago", "Updated {n} days ago", "Not checked yet", "Not checked", "Check again", "Change job criteria", "Hidden from your board: posted more than 60 days ago.", and the provider_error line. QA asserts the deck text. Cost: reporting_only. Estimate unavailable, as in the PRD. Actual cost unavailable for this Copywriter session.
