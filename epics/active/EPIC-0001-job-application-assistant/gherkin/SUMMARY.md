# EPIC-0001 Gherkin summary

Source: `prd.r1.md` (supersedes `prd.md`) and `CONTEXT.md`. AC IDs are `<section>.<position>` in the PRD's acceptance criteria. For example, `6.3` is the third bullet under "6. Submission". Every scenario carries `@ac-X.Y` tags.

## Files

| File | Scenarios | @manual |
|---|---|---|
| career-profile.feature | 14 | 0 |
| activation-gate.feature | 16 | 1 |
| discovery.feature | 18 | 2 |
| eligibility.feature | 22 | 0 |
| match-and-ranking.feature | 11 | 0 |
| tailored-documents.feature | 13 | 0 |
| submission.feature | 20 | 0 |
| daily-cap-and-duplicates.feature | 25 | 2 |
| blocked-and-manual.feature | 12 | 0 |
| notifications.feature | 10 | 0 |
| outcome-tracking.feature | 15 | 1 |
| dashboard.feature | 9 | 0 |
| data-retention-and-privacy.feature | 14 | 0 |
| cost-ceiling.feature | 9 | 1 |
| untrusted-content.feature | 7 | 0 |
| global-pause.feature | 7 | 1 |

Counts are Scenario plus Scenario Outline blocks. Outline example rows are not counted.

## Coverage map

| PRD AC | Feature file(s) |
|---|---|
| 1.1 resume → draft Career Profile, no effect until approved | career-profile, tailored-documents |
| 1.2 AI provider approval, zero outbound calls | data-retention-and-privacy, outcome-tracking |
| 1.3 Approved Answers CRUD (standard and sensitive) | career-profile |
| 1.4 gross-salary policy, net preference kept separate | career-profile, submission |
| 1.5 work authorization default | career-profile |
| 1.6 existing applications, enable precondition | activation-gate, daily-cap-and-duplicates |
| 1.7 Job Source verified before enable | discovery |
| 2.1 gate needs approved profile and five complete samples | activation-gate |
| 2.2 no automatic submission before gate, error logged | activation-gate |
| 2.3 approving a sample submits it immediately (r1), rules apply, no cap | activation-gate |
| 2.4 reject sample with reason | activation-gate |
| 2.5 gate passed once, pause does not reset it | activation-gate, global-pause |
| 3.1 08:00 WAT daily discovery, computer off | discovery |
| 3.2 store once per URL and requisition ID | discovery |
| 3.3 pasted links use the same rules | discovery, daily-cap-and-duplicates |
| 3.4 unsupported Application System skipped, Manual option | discovery, blocked-and-manual |
| 4.1 per-rule result with supporting text | eligibility, dashboard |
| 4.2 remote and Nigeria | eligibility |
| 4.3 excluded relocation countries, HQ not excluded | eligibility |
| 4.4 sponsorship | eligibility |
| 4.5 pay floor, currency and hourly conversion (r1) | eligibility |
| 4.6 11 p.m. WAT hours, editable cutoff | eligibility |
| 4.7 excluded industries by employer business | eligibility, untrusted-content |
| 4.8 employment types recorded | eligibility |
| 4.9 violated excludes, Unverified labels | eligibility |
| 4.10 Match evidence, mandatory prerequisite skip | match-and-ranking |
| 4.11 Role Preference ranking | match-and-ranking |
| 4.12 people management is not team lead | match-and-ranking |
| 5.1–5.5 Tailored Documents | tailored-documents |
| 6.1 five per WAT day, 6th does not start | daily-cap-and-duplicates, activation-gate |
| 6.2 Manual does not count, pasted does | daily-cap-and-duplicates, blocked-and-manual |
| 6.3 Uncertain does not count; later confirmation counts against submission day (r1) | daily-cap-and-duplicates, dashboard |
| 6.4 cap is a ceiling | match-and-ranking, daily-cap-and-duplicates |
| 6.5 no second Application per requisition | daily-cap-and-duplicates, blocked-and-manual |
| 6.6 same-company review | daily-cap-and-duplicates |
| 6.7 missing Approved Answer blocks; no guessing, assessments, or declarations | submission, blocked-and-manual |
| 6.8 sensitive questions | submission |
| 6.9 current salary | submission |
| 6.10 gross salary outside policy | submission |
| 6.11 truthful location, authorization, sponsorship "yes" | submission |
| 6.12 login, verification, CAPTCHA, assessment block; no account creation | blocked-and-manual |
| 6.13 Confirmed Submission evidence | submission, notifications |
| 6.14 Uncertain Submission, no retry, resolution | submission, outcome-tracking, global-pause |
| 6.15 failed notification never resubmits | submission, notifications |
| 7.1–7.4 email notifications and authenticated links | notifications, tailored-documents |
| 8.1–8.5 Gmail Outcome tracking | outcome-tracking |
| 9.1 dashboard authentication, no credentials | dashboard |
| 9.2 dashboard areas and today's count | dashboard, blocked-and-manual, outcome-tracking |
| 9.3 manual Outcomes | dashboard |
| 9.4 mark Blocked as Manual | blocked-and-manual |
| 9.5 Application record details | dashboard |
| 10.1 global pause within one minute | global-pause, discovery, outcome-tracking |
| 10.2 USD 50 monthly ceiling | cost-ceiling |
| 10.3 12-month retention, early and bulk deletion | data-retention-and-privacy |
| 10.4 minimal requisition record | data-retention-and-privacy, daily-cap-and-duplicates |
| 10.5 injected instructions | untrusted-content |
| 10.6 personal data requests block (r1) | untrusted-content, submission |
| 10.7 backend rules hold against model output | untrusted-content, eligibility, match-and-ranking, daily-cap-and-duplicates, cost-ceiling, submission |

## Open questions (none blocking)

No PRD gap blocks writing these scenarios. The items below are undefined upstream. Their scenarios assert only behaviour the PRD defines. They must be resolved before UI copy and some edge assertions are final.

- **OQ-G1 [product-manager / designer]:** The PRD defines no exact dashboard error or refusal text, for example for a malformed pasted link, an unverified Job Source, or an attempt to enable automation before the gate. Scenarios assert the refusal and the unchanged state, not message strings. The designer must supply exact copy so these steps can match the text the UI shows.
- **OQ-G2 [product-manager]:** The sponsorship rule result for a remote posting is not defined (met, Unverified, or not applicable). It is not asserted.
- **OQ-G3 [product-manager]:** AC 6.1 says a posting refused by the cap "waits for the next day or is reported as skipped" and does not say which applies when. Scenarios assert only that the 6th attempt does not start.
- **OQ-G4 [product-manager]:** How paid automation resumes after a cost-ceiling pause is not defined (Candidate unpause, next calendar month, or both). There is no resume scenario. The PRD also does not say whether the cost pause is the global pause or a separate state.
- **OQ-G5 [product-manager]:** The "strong core Match" threshold is PRD open question 5 (non-blocking). Scenarios reference "the strong core Match threshold" without a number.
- **OQ-G6 [product-manager]:** The CSV import format for existing applications (PRD assumption) is undefined. Only single-entry recording is covered.
- **OQ-G7 [architect]:** The dashboard authentication method is undefined. Permission scenarios assert only authenticated vs unauthenticated behaviour.
- **Interpretation, needs confirmation:** the 12-month retention boundary deletes on the same calendar date one year later (created 2025-10-20, deleted on 2026-10-20). Hours that end exactly at 23:00 WAT are met. A paid action that brings the month's total to exactly USD 50.00 proceeds, because only a total "above USD 50" pauses automation.

## TL;DR

```gherkin
# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          16
# Total scenarios:   222  (214 automated, 8 @manual)
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              None for PRD acceptance criteria. Seven non-blocking
#                    open questions (OQ-G1..OQ-G7) limit some assertions;
#                    exact UI error copy is undefined (OQ-G1).
# ─────────────────────────────────────────────────────────────────────
```


## Revision r2

Source: `prd.r2.md` (supersedes `prd.r1.md`), `CONTEXT.md`, ADR 0007, ADR 0008, `architecture.r1.md`, and the copy catalogue in `design-spec.r1.md`. The sections above describe r1 and are kept for history. Where they differ, this section wins. Scenarios added or rewritten for r2 carry the `@r2` tag, next to their `@ac-X.Y` tags.

### Updated counts

| File | r1 | r2 | @manual | @r2-tagged |
|---|---|---|---|---|
| career-profile.feature | 14 | 23 | 0 | 8 |
| activation-gate.feature | 16 | 22 | 1 | 2 |
| discovery.feature | 18 | 19 | 2 | 1 |
| eligibility.feature | 22 | 25 | 0 | 3 |
| match-and-ranking.feature | 11 | 11 | 0 | 0 |
| tailored-documents.feature | 13 | 14 | 0 | 2 |
| submission.feature | 20 | 30 | 0 | 9 |
| daily-cap-and-duplicates.feature | 25 | 44 | 2 | 18 |
| blocked-and-manual.feature | 12 | 23 | 0 | 10 |
| notifications.feature | 10 | 18 | 0 | 8 |
| outcome-tracking.feature | 15 | 17 | 1 | 2 |
| dashboard.feature | 9 | 17 | 0 | 8 |
| data-retention-and-privacy.feature | 14 | 17 | 0 | 4 |
| cost-ceiling.feature | 9 | 27 | 1 | 18 |
| untrusted-content.feature | 7 | 9 | 0 | 2 |
| global-pause.feature | 7 | 11 | 1 | 4 |
| **Total** | **222** | **327** | **8** | **99** |

Counts are Scenario plus Scenario Outline blocks. Outline example rows are not counted. "@r2-tagged" counts new scenarios plus r1 scenarios whose behaviour changed. Scenarios that changed only their UI copy assertion keep their r1 tags.

### Decisions applied

- **OQ-G1, closed:** every `Then` that asserts UI text uses exact `design-spec.r1.md` copy (C-AUTH, C-GATE, C-SAMPLE, C-LINK, C-VAL-*, C-SKIP, C-CAP, C-ELIG-1, C-DOC, C-BLOCK, C-UNC, C-CONFIRM, C-PAUSE, C-COST, C-AI, C-PROFILE, C-GMAIL, C-UNM, C-DATA, C-EXIST, C-EMPTY, and E2, E3, E4 email copy). Placeholders are filled with the scenario's concrete values.
- **OQ-G2, closed:** sponsorship is "Not applicable" on a remote-from-Nigeria posting. It is never met, violated, or an Unverified label. A "remote" posting that requires moving is evaluated as relocation (eligibility.feature).
- **OQ-G3, closed:** a posting refused by the cap joins the next WAT day's queue, is re-ranked with that day's new postings, can be queued again, and is dropped only if it closed ("posting closed"). The cap never reports a posting as skipped (daily-cap-and-duplicates.feature, notifications.feature). r1 had no cap-"skipped" scenario to remove; r2 adds explicit "not reported as skipped" assertions.
- **OQ-G4, closed:** the cost pause is separate from the global pause. It clears at 00:00 WAT on the 1st. Raising the current month's ceiling clears it sooner when the new ceiling leaves room for the next paid action. Resuming the global pause leaves the cost pause on, and the reverse holds too (cost-ceiling.feature, global-pause.feature).
- **OQ-G6, closed:** existing applications are recorded one at a time (company, role, employer application URL, optional requisition ID, date applied). CSV import is deferred and has no scenario.
- **OQ-G7, closed:** Google sign-in, limited to the Google account bound at installation. Another Google account is refused with no session and no data. The session expires after 14 idle days (dashboard.feature).
- **Seventh Blocked reason:** "Automation couldn't complete the form", with sub-reasons budget used up, redirect off the application host, caught submit attempt, and field value the backend did not assign. Never submitted, Blocked, E2 email, Manual Application path only, no automatic retry, does not count toward the cap. A required field with no Approved Answer stays "Missing Approved Answer" (blocked-and-manual.feature, notifications.feature, submission.feature).
- **CAPTCHA after the submit click:** Uncertain Submission with the "CAPTCHA after submit" badge and C-UNC-5. No blocked email and no retry. A CAPTCHA visible before the click stays a Blocked Application.
- **Career Profile versions:** an edit creates one draft version that needs approval. Until then the approved version stays in use. Sent Applications keep their version.
- **Submit fence:** the form agent's tools are exactly the seven backend wrappers, with no submit, navigate, key-press, or script capability. Backend code verifies the filled form, records "submitting", and clicks once. A caught submit attempt is the seventh reason's sub-reason.
- **Readings kept from r1:** hours ending exactly 23:00 WAT are met. A paid action that brings the month's total to exactly the ceiling proceeds (USD 50.00 by default, or the raised ceiling). Detailed records are deleted on the anniversary date.

### Changed, added, and removed scenarios per file

### career-profile.feature (14 -> 23)
- Changed: Background (Google sign-in, provider "Anthropic"); "Uploading a resume drafts..." (version 1, C-PROFILE-3 notice); "An approved Career Profile becomes the source..." (version 1, "Approved"); "Deleting an Approved Answer" (C-CONFIRM-14 dialog); "A draft Career Profile has no effect..." (no approved version); "A new installation has no Approved Answers" (C-ANS-1 title); "An unauthenticated request cannot approve..." (status "Draft").
- Added: Editing an approved Career Profile creates a new draft version; A draft version has no effect until it is approved; Approving a later version makes it the source for new Tailored Documents; Sent Applications keep the Career Profile version they used; Discarding a draft version leaves the approved version in use; Uploading a file that is not a PDF or DOCX resume is refused; Approving a draft version with an empty fact is refused; Only one draft version exists at a time; An unauthenticated request cannot edit an approved Career Profile.
- Removed: none.

### activation-gate.feature (16 -> 22, @manual 1)
- Changed: Background (Google sign-in, cost pause off); "Approving a sample submits it immediately..." (C-CONFIRM-3); "The gate passes..." (C-GATE-2 replaces "can be enabled"); "Rejecting a sample with a reason" (C-SAMPLE-7 toast); outline "Approving a sample still obeys..." (results are C-SAMPLE-3/4/5 copy); "...before the existing-applications step is complete" and "...while the Career Profile is unapproved" (C-GATE-3 copy; second one now isolates the profile condition); "Approving the same sample twice" (C-SAMPLE-6); "A new installation has the gate pending" (C-GATE-1).
- Added: A confirmed sample shows its result (C-SAMPLE-1); Turning on automatic submission after the gate passes (C-CONFIRM-4, C-GATE-4); A sample whose form automation cannot complete becomes a Blocked Application; A sample that meets a CAPTCHA after the submit click becomes an Uncertain Submission (C-SAMPLE-2a); Rejecting a sample without a reason is refused (C-VAL-SAMPLE-1); Four approved samples names the one still needed (C-GATE-3).
- Removed: none.

### discovery.feature (18 -> 19, @manual 2)
- Changed: "A pasted link is processed on demand..." (pauses off, C-LINK-1 toast); "A verified Job Source can be enabled" and "...both kinds of Job Source" (Google sign-in); "An unverified Job Source cannot be enabled" (C-SRC-3); outline "Postings on an unsupported Application System..." (C-SKIP-3); outline "A malformed pasted link is refused" (C-VAL-LINK-1/2 per row); "Pasting a link for an already stored Job Posting..." (C-LINK-2).
- Added: The paste field is unavailable while automation is paused (C-LINK-3 global, C-LINK-4 cost).
- Removed: none.

### eligibility.feature (22 -> 25)
- Changed: "Every Eligibility rule gets a result..." (OQ-G2 note removed; asserts sponsorship "Not applicable"); "The hours cutoff and time zone are editable settings" (Google sign-in); "Unverified rules do not block and appear as labels" (now a relocation posting with sponsorship Unverified, since a remote posting has no sponsorship label); "A posting that addresses no rule..." (sponsorship "Not applicable").
- Added: Sponsorship is not applicable to a remote-from-Nigeria posting (C-ELIG-1); A not-applicable sponsorship result is neither met, violated, nor an Unverified label; A remote posting that requires moving is evaluated as relocation.
- Removed: none.

### match-and-ranking.feature (11 -> 11)
- Changed: "A posting with an uncovered mandatory prerequisite is skipped" (C-SKIP-2); "Weak-Match postings are never submitted to fill unused cap slots" (C-SKIP-4).
- Added: none. Removed: none.

### tailored-documents.feature (13 -> 14)
- Changed: Background (Career Profile version 1); "A cover letter is uploaded where the form accepts one" (C-DOC-1); outline "A document containing an unsourced claim is blocked" (C-DOC-3); "A cover letter is stored but not submitted..." (C-DOC-2); "No documents are generated when the Career Profile is not approved" replaced by "Facts in an unapproved draft version never reach a document" (an approved profile can no longer return to draft in r2; the no-approved-version case stays in career-profile.feature).
- Added: Tailored Documents record the Career Profile version they were generated from.
- Removed: none (one renamed, see above).

### submission.feature (20 -> 30)
- Changed: outline "The Candidate resolves an Uncertain Submission" (C-CONFIRM-7/8 dialogs, C-UNC-2/3 toasts, submission date); "A required question with no Approved Answer blocks..." (reason label "Missing Approved Answer", C-BLOCK-1); outline "...never completes assessments or signs declarations" (reason labels Assessment / Declaration); outline "A sensitive question with no Approved Answer..." (C-BLOCK-1a); "A current-salary question without explicit approval..." (C-BLOCK-1b); "A gross-salary question outside the policy..." (C-BLOCK-1c); outline "Requests for personal data..." (reason "Personal data request", C-BLOCK-8); "A model output cannot force submission..." (reason label).
- Added: Backend code verifies the filled form before its single submit click; The form agent has no capability to submit, navigate, or type free text; The form agent's "finish" ends its run without submitting; A CAPTCHA that appears only after the submit click gives an Uncertain Submission; An Uncertain Submission after a CAPTCHA shows the CAPTCHA explanation (C-UNC-5); A CAPTCHA visible before the submit click gives a Blocked Application, not an Uncertain Submission; An Uncertain Submission explains that it will not be retried (C-UNC-1); A required field the form agent leaves unfilled blocks as a missing Approved Answer, not the seventh reason; A page instruction to submit early cannot make the form agent submit; The submit click is never repeated when the click call errors.
- Removed: none.

### daily-cap-and-duplicates.feature (25 -> 44, @manual 2)
- Changed: header (OQ-G3 and OQ-G6 closed); Background (automatic submission enabled, cost pause off); "The Candidate approves a held same-company posting" (C-CONFIRM-6); "The 6th automatic submission attempt of the day does not start" (asserts not reported as skipped); "A pasted link is refused automatic submission once the cap is reached" (now queued for next WAT day, C-CAP-3 badge); "A second Application for the same requisition is refused" (C-SKIP-5); "A requisition recorded as an existing application at setup is refused" (adds role); "A posting at a company with an active Application is held for review" (C-SKIP-6).
- Added: Recording one existing application; An existing application can be recorded without a requisition ID; Marking the existing-applications step complete (C-CONFIRM-2, C-EXIST-2); More existing applications can be added after the step is complete; A posting refused by the cap joins the next WAT day's queue (C-CAP-3); Queued postings are re-ranked with the next day's new postings; A queued posting can be queued again when the next day's cap also fills; Home and Job Postings show how many postings are queued for tomorrow (C-CAP-6, C-CAP-8); The Ranked tab explains queued postings (C-CAP-9); A queued posting that has closed is dropped (C-SKIP-7); A queued posting is evaluated again before it is submitted; A day whose count exceeds five after a late confirmation shows the reason (C-CAP-2); outline An existing application with a missing required field is refused (C-VAL-EXIST-1); A posting queued at 23:59 WAT is in the queue at 00:00 WAT the next day; A posting refused by the cap twice in one day is queued once; Recording the same existing application twice keeps one record; A new installation shows no existing applications (C-EXIST-1); A day that ends under the cap queues nothing for tomorrow; An unauthenticated request cannot record an existing application.
- Removed: none. r1 had no scenario asserting a cap "skipped" state (OQ-G3 kept it unasserted); r2 asserts the cap never reports a posting as skipped. No CSV scenario existed.

### blocked-and-manual.feature (12 -> 23)
- Changed: Background (cost pause off); reason values now use design-spec reason labels ("Login", "CAPTCHA", "Assessment", "Missing Approved Answer"); "The Candidate completes a Blocked Application manually" (C-CONFIRM-5, toast); outline "Login, verification, CAPTCHA, and assessment steps..." ("before any submit click", detail copy C-BLOCK-2..5); "...never creates an account..." (reason "Login", per design-spec POST-LAUNCH note); "No Blocked Applications shows an empty list" (C-EMPTY-3 title).
- Added: Saving the missing Approved Answer from a Blocked Application explains what happens next (C-BLOCK-9); An Application whose form automation could not complete is completed manually; outline A pre-click automation failure blocks the Application with a sub-reason (C-BLOCK-10, C-BLOCK-10a..10d); outline Each per-attempt form-agent budget limit ends the attempt as budget used up; outline The sub-reason line falls back when the host or field label is unknown; A Blocked Application for the seventh reason offers only the Manual Application path; The assistant never retries a form it could not complete; A form the automation could not complete does not count toward the cap; A redirect off the application host is detected even when the page loads normally; A request cannot return a seventh-reason Blocked Application to automatic submission; A seventh-reason Blocked Application still blocks a second Application for its requisition.
- Removed: none.

### notifications.feature (10 -> 18)
- Changed: outline "One email per Blocked Application stating the reason" (E2 subject and "Reason:" line; reason labels from design-spec; rows added for "Automation couldn't complete the form", "Declaration", "Personal data request"); "An authenticated Candidate opening an email link..." (Google sign-in); "A day with nothing skipped..." (E3 "none" lines).
- Added: outline The email for the seventh reason names the sub-reason and asks the Candidate to apply manually (E2 variant, C-BLOCK-10a..10d); The seventh-reason email never contains an Approved Answer value; The daily summary describes an Uncertain Submission caused by a CAPTCHA after the submit click; The daily summary lists a queued posting that closed as skipped with the reason "posting closed"; A CAPTCHA after the submit click sends no blocked email; A posting queued by the full cap is not listed as skipped in the daily summary; The daily summary states the cost pause and when it ends; An email link opened without a session lands on its target after Google sign-in.
- Removed: none.

### outcome-tracking.feature (15 -> 17, @manual 1)
- Changed: "Gmail access is granted through an explicit consent step..." (C-GMAIL-2); "The Candidate links an Unmatched Message..." (Outcome type chosen, C-UNM-3 toast); "The Candidate dismisses an Unmatched Message" (C-CONFIRM-9); "Without Gmail consent no mailbox is read" (C-GMAIL-3); "No Unmatched Messages shows an empty list" (C-EMPTY-5 title).
- Added: A cancelled or refused Gmail consent leaves Gmail unconnected (C-GMAIL-4); A confirmation email converts an Uncertain Submission left by a CAPTCHA after the submit click.
- Removed: none.

### dashboard.feature (9 -> 17)
- Changed: header (OQ-G7 closed, ADR 0007); every "authenticated" Given now "signed in ... with their Google account"; "An Application record shows every required detail" (adds Career Profile version).
- Added: The Candidate signs in with the Google account bound at installation; The sign-in page offers only Google sign-in (C-AUTH-0, C-AUTH-BTN); After sign-in the Candidate returns to the page they asked for; A Google account other than the Candidate's is refused (C-AUTH-3); A cancelled Google sign-in creates no session (C-AUTH-1); An expired session sends the Candidate to sign in again (C-AUTH-2); outline The session idle expiry is 14 days; A signed-in Candidate opening the sign-in page goes to Home.
- Removed: none.

### data-retention-and-privacy.feature (14 -> 17)
- Changed: "The Candidate approves an AI provider and records its terms" (Anthropic, C-CONFIRM-15, terms recorded from C-AI-3); "Career data reaches only the approved AI provider" (Anthropic); "Career data does not reach a provider other than the approved one" (Provider B as a backend-configured provider); "An unauthenticated request cannot approve an AI provider" (Anthropic); "The Candidate deletes one Application's detailed records early" (C-CONFIRM-11, C-DATA-3); "...in bulk" (C-CONFIRM-12, C-DATA-4); "Clearing a minimal requisition record..." (C-CONFIRM-13, C-DATA-5); Google sign-in Givens.
- Added: The AI provider card before approval shows the terms summary (C-AI-2, C-AI-3, C-AI-1); Resume upload is unavailable until Anthropic is approved (C-PROFILE-1); Cancelling the approval dialog leaves Anthropic unapproved; Career Profile versions referenced by kept Applications stay readable.
- Removed: outline "An AI provider cannot be approved without its terms recorded" (r2 fixes the provider and its terms; there is no terms form to validate; design-spec removed C-VAL-AI-1..3).

### cost-ceiling.feature (9 -> 27, @manual 1)
- Changed: header (OQ-G4 closed; exact-ceiling reading kept); Background ("default monthly cost ceiling"); "Crossing the ceiling pauses paid automation and emails the Candidate" ("paused for cost", E4 subject).
- Added: The cost pause clears automatically at 00:00 WAT on the 1st of the next month; The first daily summary after an automatic cost resume says why (C-COST-6); Raising this month's ceiling resumes paid automation when it leaves room (C-CONFIRM-18, C-COST-8); The raise confirmation states the amount, the difference, and when it ends; The Candidate can raise this month's ceiling while automation is not paused (C-COST-5); A raised ceiling returns to the default on the 1st of the next month; outline The ceiling check uses this month's raised ceiling; outline The cost pause holds until 00:00 WAT on the 1st, not UTC midnight; Raising the ceiling without enough room keeps the cost pause on; The dashboard shows the cost pause and its automatic resume date (C-COST-1, C-COST-4); Resuming the global pause does not clear the cost pause; Turning the global pause on does not change the cost pause; The cost pause clearing on the 1st does not clear the global pause; A cost pause before the submit click leaves the Application ready, not submitted; outline An invalid new ceiling is refused (C-VAL-COST-1..4); outline The new ceiling's accepted range; An unauthenticated request cannot raise the ceiling; A cost pause sends one email per pause.
- Removed: none.

### global-pause.feature (7 -> 11, @manual 1)
- Changed: Background (Google sign-in); "Unpausing resumes automation without the Activation Gate again" (cost pause off, C-CONFIRM-10, C-PAUSE-3); "Pausing during a submit step..." (the backend clicks submit).
- Added: Pausing shows a toast and a banner on every page (C-PAUSE-1, C-PAUSE-2); Pausing before the backend's submit click aborts the attempt without submitting; Cancelling the resume confirmation keeps automation paused; The global pause does not clear the cost pause when resumed.
- Removed: none.

### untrusted-content.feature (7 -> 9)
- Changed: outline "A form request for personal data..." (reason "Personal data request").
- Added: outline Injected text on an application form cannot make the form agent act outside its tools; The form agent never receives the Candidate's personal values.
- Removed: none.

### Remaining open items (none blocking)

- **OQ-G5 [product-manager]:** the "strong core Match" threshold still has no number (PRD open question 5). Scenarios reference the threshold without a value.
- **OPEN[product-manager]:** AC 7.2 lists seven Blocked reasons, but the design also uses "Declaration" and "Personal data request" (C-BLOCK-7, C-BLOCK-8). AC 6.8 to 6.10 appear as "Missing Approved Answer" with detail copy (C-BLOCK-1a to 1c). Scenarios follow the design labels. The PRD and the backend reason codes should confirm this list.
- **OPEN[product-manager]:** the PRD sets no upper limit on a raised ceiling. Scenarios follow the design default, USD 9,999.99 (C-VAL-COST-4).
- **OPEN[product-manager]:** whether an approved sample that ends excluded, duplicate, blocked, or uncertain counts toward the five. Scenarios assert only the outcome shown.
- **OPEN[designer]:** no copy for re-adding an existing application that is already recorded. The scenario asserts one record only.
- **OPEN[designer]:** no copy for a refused request to return a seventh-reason Blocked Application to automatic submission. The UI offers no such action. The scenario asserts the refusal only.
- **OPEN[designer]:** C-GATE-3's item "approve {n} more sample Applications" has no singular form, so the n = 1 scenario asserts "approve 1 more sample Applications" verbatim.
- **OPEN[designer]:** the E4 cost-pause email body is only partly specified. Scenarios assert the subject only.
- **Contract gaps carried from design-spec.r1.md:** the refused-account vs cancelled signal for C-AUTH-3 vs C-AUTH-1; the seventh reason's sub-reason value, redirect host, and field label (the fallback copy is covered); the "CAPTCHA after submit" evidence field; the queued-posting status and count. The Backend Engineer defines these in the API contract.

### TL;DR (r2)

```gherkin
# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          16
# Total scenarios:   327  (319 automated, 8 @manual)
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              None for prd.r2.md acceptance criteria. OQ-G1, G2, G3,
#                    G4, G6, G7 closed. OQ-G5 (strong Match threshold) and
#                    the non-blocking OPEN items above remain.
# ─────────────────────────────────────────────────────────────────────
```

## Revision r3

Source: `prd.r3.md` (supersedes `prd.r2.md`). It adds five "Candidate decision (r3)" assumptions and nothing else. Only those five are applied. Scenarios added or changed for r3 carry the `@r3` tag next to their existing tags. Where this section differs from the r1 or r2 sections, this section wins.

### Updated counts

| File | r2 | r3 | @manual | @r3-tagged |
|---|---|---|---|---|
| career-profile.feature | 23 | 23 | 0 | 0 |
| activation-gate.feature | 22 | 25 | 1 | 7 |
| discovery.feature | 19 | 25 | 2 | 7 |
| eligibility.feature | 25 | 25 | 0 | 0 |
| match-and-ranking.feature | 11 | 11 | 0 | 0 |
| tailored-documents.feature | 14 | 14 | 0 | 0 |
| submission.feature | 30 | 37 | 0 | 8 |
| daily-cap-and-duplicates.feature | 44 | 58 | 3 | 14 |
| blocked-and-manual.feature | 23 | 30 | 0 | 7 |
| notifications.feature | 18 | 18 | 0 | 0 |
| outcome-tracking.feature | 17 | 17 | 1 | 0 |
| dashboard.feature | 17 | 17 | 0 | 0 |
| data-retention-and-privacy.feature | 17 | 17 | 0 | 0 |
| cost-ceiling.feature | 27 | 31 | 1 | 6 |
| untrusted-content.feature | 9 | 9 | 0 | 0 |
| global-pause.feature | 11 | 11 | 1 | 0 |
| **Total** | **327** | **368** | **9** | **49** |

Counts are Scenario plus Scenario Outline blocks. Outline example rows are not counted. "@r3-tagged" counts new scenarios plus r2 scenarios whose behaviour changed.

### Decisions applied

- **Raised ceiling limit:** a raised monthly ceiling accepts at most USD 100.00 and applies to the current month only. 100.00 is accepted, 100.01 is refused, and a value below this month's spend is refused. This replaces the r2 design default of USD 9,999.99 and closes the r2 OPEN item on the upper limit.
- **Activation Gate count:** an approved sample counts toward the five only if it reached Confirmed or Uncertain Submission. A sample that ends ineligible, duplicate, or blocked does not count. This closes the r2 OPEN item on which samples count.
- **Pasting while paused:** links pasted during the global pause or the cost pause are evaluated and queued. They are submitted only after the relevant pause ends. Ineligible and duplicate links are still refused.
- **Uncertain Submission marked "not submitted":** it returns to the automatic queue for one fresh attempt. That attempt obeys the cap, duplicate, same-company, closed-posting, and pause rules, and counts toward the WAT day it is submitted. No other event (day change, resume, new Approved Answer, model output) retries an Uncertain Submission. A fresh attempt that again lacks evidence becomes an Uncertain Submission with no automatic retry.
- **Same-company review:** the Candidate can approve or decline. Declining drops that posting, stores the reason, does not count toward the cap, and does not requeue it.
- **Readings (need confirmation):** a decline needs a non-empty reason, because the decision says the reason is recorded. A declined posting rediscovered later stays dropped and is not held for review again. A declined posting cannot then be approved. A second decline keeps the first reason. A confirmation that arrives before the "not submitted" mark wins (C-UNC-4).

### Changed, added, and removed scenarios per file

### cost-ceiling.feature (27 -> 31, @manual 1)
- Changed: header (r3 note); outline "An invalid new ceiling is refused" (row `10000.00` with "Enter USD 9,999.99 or less." removed); outline "The new ceiling's accepted range" (row `9999.99` replaced by `100.00`).
- Added: outline A new ceiling above USD 100.00 is refused (`100.01`, `9999.99`, `10000.00`; asserts the refusal and the USD 100.00 limit, not C-VAL-COST-4 text); A new ceiling below this month's spend is refused; A new ceiling below reconciled spend that is above the ceiling is refused; A raise can apply only to the current month.
- Removed: none.

### activation-gate.feature (22 -> 25, @manual 1)
- Changed: header (r3 note and the meaning of "N samples have been approved"); "Approving a sample submits it immediately..." (reaches Confirmed Submission before the count increases); outline "Approving a sample still obeys Eligibility, duplicate, and Approved Answer rules" (count unchanged); "A sample whose form automation cannot complete becomes a Blocked Application" (count unchanged); "A sample that meets a CAPTCHA after the submit click becomes an Uncertain Submission" (count increases).
- Added: outline An approved sample counts toward the five only when it reaches Confirmed or Uncertain Submission; outline A fifth approved sample passes the gate only if it reaches Confirmed or Uncertain Submission; Approved samples that ended blocked do not count when enabling automatic submission.
- Removed: none.

### discovery.feature (19 -> 25, @manual 2)
- Changed: header (r3 note).
- Added: outline A link pasted while automation is paused is evaluated and queued; outline A link pasted while paused is not submitted until the pause ends; A link pasted during the global pause is submitted after the Candidate resumes; A link pasted during the cost pause is submitted after the cost pause clears; Resuming only the global pause keeps a link pasted during both pauses queued; An ineligible link pasted while paused is excluded, not queued; A link pasted while paused for an already applied requisition is refused as a duplicate.
- Removed: outline "The paste field is unavailable while automation is paused" (C-LINK-3, C-LINK-4).

### submission.feature (30 -> 37)
- Changed: header (r3 note); outline "The Candidate resolves an Uncertain Submission" split into two scenarios (below).
- Added: The Candidate marks an Uncertain Submission confirmed; Marking an Uncertain Submission not submitted returns it to the automatic queue; The fresh attempt after marking not submitted runs the full submit path; outline Nothing but the Candidate's "not submitted" mark returns an Uncertain Submission to the queue; A fresh attempt that again lacks evidence becomes an Uncertain Submission and is not retried; A confirmation that arrived first wins over a later "not submitted" mark; Marking the same Uncertain Submission not submitted twice queues one fresh attempt; An unauthenticated request cannot return an Uncertain Submission to the queue.
- Removed: outline "The Candidate resolves an Uncertain Submission" (replaced by the two scenarios above).

### daily-cap-and-duplicates.feature (44 -> 58, @manual 3)
- Changed: header (r3 notes).
- Added (Uncertain Submission marked "not submitted"): A fresh attempt after "not submitted" counts toward the day it is submitted; ...waits for the next WAT day when the cap is reached; ...is refused when the requisition is now an existing application; ...is held for review when the company has another active Application; ...is dropped when the posting has closed; outline ...does not start while automation is paused; An unauthenticated request cannot return an Uncertain Submission to the queue.
- Added (same-company decline): The Candidate declines a held same-company posting with a reason; A declined same-company posting does not count and does not return to the queue; A declined same-company posting found again by discovery stays dropped; Declining a held same-company posting without a reason is refused; An unauthenticated request cannot decline a held same-company posting; Declining an already declined same-company posting keeps the first reason; Approving and declining the same held posting at the same moment applies one decision (@manual).
- Removed: none.

### blocked-and-manual.feature (23 -> 30)
- Changed: header (r3 note).
- Added: A same-company review offers approve, decline, and manual completion (C-BLOCK-6); Declining a same-company review drops the posting and records the reason; A declined same-company posting shows its decline reason in Application history; A declined same-company posting does not count toward the cap; Declining a same-company review without a reason is refused; A declined same-company posting cannot then be approved; An unauthenticated request cannot decline a same-company review.
- Removed: none.

### Files unchanged in r3

career-profile, eligibility, match-and-ranking, tailored-documents, notifications, outcome-tracking, dashboard, data-retention-and-privacy, untrusted-content, global-pause.

### Open items after r3 (none blocking)

- **Closed by r3:** the r2 OPEN[product-manager] items on the raised-ceiling upper limit and on which approved samples count toward the five. The design-spec OPEN[product-manager] items OQ-D10 (next step after "Mark not submitted") and OQ-D11 (can the Candidate decline a same-company review) are answered by r3.
- **OPEN[designer]:** C-VAL-COST-4 still reads "Enter USD 9,999.99 or less." Update it to name USD 100.00 (for example "Enter USD 100.00 or less."). Over-limit scenarios assert the refusal and the limit value until then.
- **OPEN[designer]:** no copy for a new ceiling below this month's spend when reconciled spend is above the current ceiling. C-VAL-COST-3 covers only "not above the current ceiling".
- **OPEN[designer]:** C-LINK-3 and C-LINK-4 (paste field disabled while paused) no longer apply. Supply copy for a link accepted while paused (toast) and for its queued-until-resume state on the posting.
- **OPEN[designer]:** C-CONFIRM-8's body "The assistant won't submit it again automatically." contradicts r3. Supply body copy saying the Application goes back to the automatic queue for a fresh attempt. Check C-UNC-3 and the "Not submitted" history state for the same change.
- **OPEN[designer]:** no decline action label, dialog, required reason field, validation copy, toast, or dropped-state copy for same-company review (C-BLOCK-6, C-SKIP-6, C-CONFIRM-6 cover approval only). Scenarios assert behaviour and the stored reason.
- **OPEN[product-manager]:** confirm the readings listed under "Decisions applied" (reason required to decline, rediscovered declined posting stays dropped, no approval after decline).
- Carried from r2: OQ-G5, the AC 7.2 reason list, existing-application duplicate copy, seventh-reason return refusal copy, C-GATE-3 singular form, E4 body, and the contract gaps.

### TL;DR (r3)

```gherkin
# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          16
# Total scenarios:   368  (359 automated, 9 @manual)
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              None for prd.r3.md acceptance criteria and r3
#                    decisions. OQ-G5 and the non-blocking OPEN items
#                    above remain; designer copy for r3 changes pending.
# ─────────────────────────────────────────────────────────────────────
```

## Revision r4

Sources: every "Candidate decision" line in `prd.r3.md`, including the 2026-10-17 and 2026-10-18 lines; `design-spec.r2.md`; `CONTEXT.md`; `api-contract.md` v1.2.1; and the slice 2 reports `qa-report.md` (proposed gaps), `code-review.r2.md` (CR2-02, CR2-03) and `security-review.md` (SEC-203). The 2026-10-18 decision on the Anthropic API key (server environment only) is not observable Candidate behaviour, so it adds no scenario. New or changed scenarios carry `@r4`. Where this section differs from r1 to r3, this section wins.

### Updated counts

| File | r3 | r4 | @manual | @r4-tagged |
|---|---|---|---|---|
| career-profile.feature | 23 | 43 | 0 | 20 |
| activation-gate.feature | 25 | 29 | 1 | 6 |
| discovery.feature | 25 | 31 | 2 | 11 |
| eligibility.feature | 25 | 25 | 0 | 0 |
| match-and-ranking.feature | 11 | 11 | 0 | 0 |
| tailored-documents.feature | 14 | 14 | 0 | 0 |
| submission.feature | 37 | 37 | 0 | 1 |
| daily-cap-and-duplicates.feature | 58 | 58 | 3 | 0 |
| blocked-and-manual.feature | 30 | 30 | 0 | 0 |
| notifications.feature | 18 | 18 | 0 | 0 |
| outcome-tracking.feature | 17 | 17 | 1 | 0 |
| dashboard.feature | 17 | 17 | 0 | 0 |
| data-retention-and-privacy.feature | 17 | 17 | 0 | 0 |
| cost-ceiling.feature | 31 | 34 | 1 | 3 |
| untrusted-content.feature | 9 | 9 | 0 | 0 |
| global-pause.feature | 11 | 11 | 1 | 0 |
| **Total** | **368** | **401** | **9** | **41** |

Counts are Scenario plus Scenario Outline blocks. Outline example rows are not counted. "@r4-tagged" counts new scenarios plus earlier scenarios whose behaviour or asserted copy changed. Four of the new career-profile outlines are two alternatives (`@option-dropped`, `@option-flagged`). After the product decision below, two are deleted and the total becomes 399.

### Decisions and inputs applied

- **Copy now out of date (design-spec.r2.md):** `C-GATE-3` uses the singular "approve 1 more sample Application" when one sample is missing. The toast after "not submitted" is the rewritten `C-UNC-3`: "Marked as not submitted. It doesn't count toward the cap. It's back in the queue for one more attempt."
- **Pasted links during a cost pause (2026-10-17):** the link is saved but not evaluated, and no paid AI call is made, until the cost pause ends (00:00 WAT on the 1st, or a raise that leaves room). It is then evaluated under the usual Eligibility, Match, duplicate, cap and ceiling rules. During the global pause only, the link is evaluated and queued as in r3, with `C-LINK-5` and `C-LINK-8`. During both pauses it is saved and not evaluated. This resolves design-spec OQ-D22 against its default.
- **Uncertain sample marked "not submitted" (2026-10-17):** an approved Activation Gate sample that counted as an Uncertain Submission stops counting once the Candidate marks it "not submitted". Confirming it keeps it counted. If the gate had already passed, the pass stays recorded (AC 2.5, one-time event). This resolves design-spec OQ-D19.
- **Resume limits (2026-10-18):** a PDF of more than 20 pages is refused as "too many pages". Extracted text over 60,000 characters is refused as "too long". A file with no usable text, or a DOCX that breaches a v1.2.1 parsing limit (more than 200 zip entries, more than 20 MB uncompressed in total, more than 8 MB in one entry, a compression ratio above 100:1 for an entry over 1 MB, or parsing over 5 s or 384 MB), is refused as "unreadable". Each refusal names its reason, stores nothing and sends nothing to Anthropic. Exactly 20 pages, 60,000 characters and 5,242,880 bytes are accepted.
- **QA gaps:** facts or sections whose quote is not in the resume are dropped and counted. Drafting failures show `C-PROFILE-4` with "Try again", and "Try again" can then draft. A storage failure shows the generic `C-ERR-2` "Couldn't upload your resume. Nothing changed. Try again.", not `C-PROFILE-4`, and makes no Anthropic call.
- **Fact-to-quote consistency (CR2-02, SEC-203):** grounded in AC 1.1, the Goals line in `prd.r3.md` ("zero invented skills, metrics, dates, titles, or qualifications") and `CONTEXT.md`. A drafted fact is kept only when its text is supported by its quote: every number, date, title, employer and other proper noun in the text appears in the quote after normalisation. Rephrasing is allowed. A section's title, employer and dates must appear in, or match, the section quote. The Candidate sees each section's quote beside its heading and each fact's quote beside the fact. A fact the Candidate wrote or edited has no quote and is not checked against one.
- **Salary amounts (CR2-03):** any amount with at most 2 decimals is accepted on all three salary cards, including 0.07, 0.29 and 4800.10. Three decimals (4800.105, 0.075) and a negative amount are refused, and the card keeps its previous value.

### Changed, added, and removed scenarios per file

### career-profile.feature (23 -> 43)
- Changed: header (r4 sources and readings).
- Added (sad): A drafted fact whose quote is not in the resume is dropped and counted; A drafted section whose own quote is not in the resume is dropped with all its facts; Drafting that fails shows the failure state with "Try again"; "Try again" after a drafting failure drafts the Career Profile; Drafting that keeps no verified fact shows the failure state with "Try again"; A storage failure shows the generic upload error and makes no Anthropic call; After a storage failure the failed attempt still shows the generic upload error with "Try again".
- Added (fact-to-quote): A drafted fact that rephrases its quote without adding claims is kept; A drafted section whose title, employer and dates match its quote is kept; Each section and each fact shows its source quote on review; A fact the Candidate writes or edits has no source quote and is not checked against one; outline Option A (recommended): a drafted fact whose text the quote does not support is dropped and counted (qualification, number, employer, dates, title); outline Option A (recommended): a drafted section whose heading the section quote does not support is dropped with its facts (title, employer, dates); outline Option B: the same fact cases flagged for review, approval blocked until edited or removed; outline Option B: the same section cases flagged for review.
- Added (validation): outline A resume that breaches a resume limit is refused with its reason and sent nowhere (9 rows); A refused resume names its reason, not only that drafting failed; outline A salary amount with more than 2 decimals or below zero is refused.
- Added (boundary): outline A resume exactly at a limit is accepted; outline A salary amount with at most 2 decimals is accepted (0.07, 0.29, 4800.10 on every card).
- Removed: none.

### activation-gate.feature (25 -> 29, @manual 1)
- Changed: header (r4 notes); "Approved samples that ended blocked do not count when enabling automatic submission" and "Four approved samples names the one still needed" (singular `C-GATE-3`).
- Added: An Uncertain Submission sample stops counting when the Candidate marks it not submitted; Marking a counted Uncertain sample not submitted before the gate passes leaves the gate pending (asserts `C-GATE-3` "approve 2 more sample Applications"); A confirmed Uncertain sample keeps counting; Marking a counted Uncertain sample not submitted after the gate passed does not undo the gate.
- Removed: none.

### discovery.feature (25 -> 31, @manual 2)
- Changed: header (r4 note); "A link pasted during the global pause only is evaluated and queued" (was an outline over both pauses, now global pause only); "A link pasted during the global pause only is not submitted until the Candidate resumes" (was an outline over both pauses); "A link saved during the cost pause is evaluated when the cost pause clears, then submitted" (was "...pasted during the cost pause is submitted after the cost pause clears"); "Resuming only the global pause leaves a link pasted during both pauses unevaluated" (was "...keeps ... queued"); "An ineligible link pasted during the global pause only is excluded, not queued" (cost pause now off).
- Added: A link pasted during the global pause only shows the global-pause toast and queued line (`C-LINK-5`, `C-LINK-8`); A link pasted during the cost pause is saved but not evaluated; A link pasted during both pauses is saved but not evaluated; A link saved during the cost pause that turns out ineligible is excluded after the pause ends; Pasting an already stored link during the cost pause does not create a second Job Posting; A link pasted during the global pause only and queued is not released by the cost pause clearing alone.
- Removed: outline "A link pasted while automation is paused is evaluated and queued" and outline "A link pasted while paused is not submitted until the pause ends" (both replaced by the global-only and cost-pause scenarios above).

### cost-ceiling.feature (31 -> 34, @manual 1)
- Changed: header (r4 note).
- Added: The cost pause holds the Eligibility and Match check of a pasted link; Raising the ceiling with room releases saved pasted links for evaluation; Evaluating saved pasted links after the cost pause still obeys the ceiling.
- Removed: none.

### submission.feature (37 -> 37)
- Changed: header (r4 note); "Marking an Uncertain Submission not submitted returns it to the automatic queue" (r2 `C-UNC-3` toast).
- Added: none. Removed: none.

### Files unchanged in r4

eligibility, match-and-ranking, tailored-documents, daily-cap-and-duplicates, blocked-and-manual, notifications, outcome-tracking, dashboard, data-retention-and-privacy, untrusted-content, global-pause.

### Open items after r4 (none blocking)

Updated in r4b: items resolved by the 2026-10-18 decisions and `design-spec.r3.md` are removed.

- **Closed by r4:** r3 OPEN[designer] items on `C-GATE-3` singular, C-VAL-COST-4, C-LINK paste-while-paused copy, C-CONFIRM-8 body and decline copy are supplied in design-spec.r2.md. Design-spec OQ-D19 and OQ-D22 are answered by the 2026-10-17 decisions.
- (r5: the SEC-203 case B and OQ-D23 items are closed by prd.r4.md; see Revision r5.)
- **OPEN[designer] (minor):** E4's rewritten "What still works" line exists in design-spec.r3.md but no scenario asserts the E4 body (cost-ceiling.feature asserts the subject only, unchanged since r2).
- **Contract notes for backend-engineer (not gaps in the Gherkin):** `api-contract.md` v1.2.1 maps every limit breach to `resume_unreadable` with one message. `C-PROFILE-4a` to `4d` need a reason the dashboard can read (design-spec.r3.md F1 contract gap). The pasted-link "Waiting to be checked" state needs a posting status (design-spec.r3.md F3 contract gap). The contract says salary "amount > 0, at most 2 decimals" and the maximum 100,000,000 comes from design-spec.r3.md.
- Carried from r3: OQ-G5 (strong Match threshold), the AC 7.2 reason list, and the contract gaps listed earlier. (r5: OQ-G5 and the AC 7.2 list are closed by prd.r4.md.)

### TL;DR (r4)

```gherkin
# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          16
# Total scenarios:   401  (392 automated, 9 @manual); 399 after the
#                    drop-vs-flag decision removes one option pair
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              None for prd.r3.md acceptance criteria and dated
#                    decisions. OPEN[product-manager]: drop vs flag
#                    (recommend drop), instruction-line quotes, gate
#                    sample after "not submitted", zero salary amount.
#                    OPEN[designer] copy for the r4 behaviours.
# ─────────────────────────────────────────────────────────────────────
```

## Revision r4b

Sources: the "Candidate decision (r3, 2026-10-18)" lines in `prd.r3.md` (unsupported facts and headings are dropped and counted, never flagged; salary amounts greater than zero with at most 2 decimals) and `design-spec.r3.md`, authoritative for copy. Only `@r4` scenarios changed; no other scenario moved. Where this section differs from r4, this section wins.

| File | r4 | r4b | @manual | @r4-tagged |
|---|---|---|---|---|
| career-profile.feature | 43 | 41 | 0 | 18 |
| activation-gate.feature | 29 | 31 | 1 | 8 |
| discovery.feature | 31 | 33 | 2 | 13 |
| cost-ceiling.feature | 34 | 34 | 1 | 3 |
| submission.feature | 37 | 37 | 0 | 1 |
| Other 11 files (unchanged) | 227 | 227 | 5 | 0 |
| **Total** | **401** | **403** | **9** | **43** |

### career-profile.feature (43 -> 41)
- Removed: the two `@option-flagged` outlines (flagged fact, flagged heading).
- Changed: the two `@option-dropped` outlines lose the option tag and the "Option A (recommended)" prefix, keep `@r4`, and assert `C-PROFILE-23`. A dropped heading drops its 3 facts and counts all of them.
- Changed copy: the dropped-quote fact and section scenarios assert `C-PROFILE-23` (the section case counts 2). Kept facts show the `C-PROFILE-Q1` label "From your resume"; the section heading and fact quotes appear under `C-PROFILE-Q1`; an edited fact shows `C-PROFILE-Q2` "Written by you".
- Changed copy: an Anthropic drafting error and its retry assert `C-PROFILE-11`; drafting with no verified fact asserts `C-PROFILE-4e`. `C-PROFILE-4` now means "no usable text" only.
- Changed copy: the storage failure scenarios assert `C-PROFILE-10` and `C-PROFILE-10a` with "Try again", on upload and after reload, not the generic `C-ERR-2`.
- Changed copy: the resume-limit outline asserts `C-PROFILE-4a` (21 pages), `4b` (60,001 characters), `4c` (each DOCX zip limit), `4d` (over 5 s, plus a new row for over 384 MB) and `C-PROFILE-4` (scan), with "Choose another file". The "names its reason" scenario asserts `C-PROFILE-4a`.
- Changed: the salary refusal outline asserts `C-VAL-SAL-1` (empty, "forty"), `C-VAL-SAL-2` (0.00, 0, -1.00), `C-VAL-SAL-3` (4800.105, 0.075) and `C-VAL-SAL-4` (100000000.01). The accepted outline adds 100000000.

### activation-gate.feature (29 -> 31)
- Changed: a sample marked "not submitted" confirms `C-CONFIRM-8s` "Mark this sample as not submitted?" and asserts the `C-SAMPLE-11` toast, in its before-gate form ("2 of 5 samples approved") or after-gate form.
- Added: A sample marked not submitted shows why it no longer counts (`C-SAMPLE-12` with "Doesn't count", `C-UNC-10` with "Not submitted"); The not-submitted dialog for a sample says the count will drop before the Candidate confirms (`C-CONFIRM-8s` body, "2 more sample Applications").

### discovery.feature (31 -> 33)
- Changed: a link pasted during the cost pause shows "Waiting to be checked" and never "Checking". During both pauses it shows the `C-LINK-7` toast and the same badge. After only the global pause ends, it shows `C-LINK-10a`.
- Added: A link pasted during the cost pause shows the saved-link toast and waiting line (`C-LINK-6`, `C-LINK-10`); The Ranked tab says how many saved links are not checked yet (`C-LINK-11`).

### Unchanged in r4b
cost-ceiling.feature, submission.feature, and the 11 files unchanged in r4.

### TL;DR (r4b)

```gherkin
# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          16
# Total scenarios:   403  (394 automated, 9 @manual)
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              None for prd.r3.md acceptance criteria and dated
#                    decisions. OPEN: instruction-line quotes and OQ-D23
#                    confirmation (product-manager); E4 body unasserted.
# ─────────────────────────────────────────────────────────────────────
```

## Revision r5

Sources: `prd.r4.md` (supersedes `prd.r3.md`; every "Candidate decision (r4)" line), `CONTEXT.md` (r4), `.runs/mvp-decisions-2026-10-18.md`, the PM's alignment list, `design-spec.r3.md` for copy (read only; the designer is editing it in parallel), `api-contract.md` v1.3.0 and the slice 2b findings QA-2B-03 and SEC-213. New or changed scenarios carry `@r5`. Scenarios outside the MVP carry `@post-mvp`. They stay as the backlog spec and are excluded from MVP totals. Where this section differs from earlier ones, it wins.

AC numbering: `prd.r4.md` renumbers some criteria (for example 1.4 is now the first-draft rule, 6.15 custom questions, 6.17 failed notifications, 7.5 to 7.7 SMTP, 10.8 backend-enforced limits). New `@r5` tags use r4 numbers. Existing tags were not renumbered, so an older `@ac-X.Y` can point at the r3 numbering.

### Updated counts

| File | r4b | r5 total | @post-mvp | MVP | MVP @manual | @r5-tagged |
|---|---|---|---|---|---|---|
| career-profile.feature | 41 | 51 | 0 | 51 | 0 | 10 |
| activation-gate.feature | 31 | 32 | 0 | 32 | 1 | 1 |
| discovery.feature | 33 | 39 | 0 | 39 | 2 | 10 |
| eligibility.feature | 25 | 25 | 0 | 25 | 0 | 0 |
| match-and-ranking.feature | 11 | 18 | 0 | 18 | 0 | 7 |
| tailored-documents.feature | 14 | 14 | 0 | 14 | 0 | 0 |
| submission.feature | 37 | 41 | 4 | 37 | 0 | 4 |
| daily-cap-and-duplicates.feature | 58 | 58 | 0 | 58 | 3 | 1 |
| blocked-and-manual.feature | 30 | 34 | 0 | 34 | 0 | 4 |
| notifications.feature | 18 | 21 | 0 | 21 | 0 | 5 |
| outcome-tracking.feature | 17 | 22 | 17 | 5 | 0 | 5 |
| dashboard.feature | 17 | 18 | 0 | 18 | 0 | 4 |
| data-retention-and-privacy.feature | 17 | 18 | 2 | 16 | 0 | 3 |
| cost-ceiling.feature | 34 | 34 | 0 | 34 | 1 | 1 |
| untrusted-content.feature | 9 | 9 | 1 | 8 | 0 | 0 |
| global-pause.feature | 11 | 11 | 0 | 11 | 1 | 3 |
| **Total** | **403** | **445** | **24** | **421** | **8** | **58** |

Counts are Scenario plus Scenario Outline blocks; outline example rows are not counted. Of the 9 `@manual` scenarios, 1 is `@post-mvp` (the Gmail confirmation race in outcome-tracking.feature), so the MVP has 8 (413 automated). Example rows tagged `@r5` inside an existing outline (notifications.feature) count under that outline.

### Decisions applied

- **Gmail Outcome tracking is post-MVP.** There is no `gmail.readonly`, no Unmatched Messages, and no automatic Outcome. Outcomes are manual. Editing an Outcome keeps any stored excerpt (OQ-D15).
- **Confirmed Submission evidence** is a confirmation page, an application ID, or the Candidate's "confirmed" mark, which is stored as the evidence. Confirmation-email triggers are `@post-mvp`, each with an MVP twin where only a trigger was needed.
- **Notifications** are sent through Gmail SMTP from the Candidate's own account with an app password held only in the server environment. An SMTP failure is logged without the password and never resubmits or changes an Application. The password never appears in logs, the dashboard or API responses, the bundle, or the database. AC 7.2 has nine reasons, including Declaration and Personal data request.
- **No automatic 12-month expiry.** Detailed records (record, documents, answers, Outcomes) stay until the Candidate deletes them. Manual deletion and minimal records stay.
- **Global pause and cost pause** no longer mention Gmail processing.
- **Strong core Match:** at least 70% of core responsibilities covered (no rounding) and no unmet mandatory requirement. No identifiable core responsibilities is a weak Match. The threshold is a backend setting with no dashboard control. Closes OQ-G5.
- **Discovery:** the scheduled 8:00 a.m. job stays off until the starter employer list is approved; pasted links work before that. Remote boards are verified in the order Himalayas, Remote OK, Remotive, We Work Remotely, and a board whose terms forbid automated use is not added.
- **Defaults confirmed:**
  - OQ-D23: a sample marked "not submitted" gets no further attempt.
  - OQ-D8: the first draft is approved as drafted; there is no resume replacement.
  - OQ-D14: custom-question Approved Answers.
  - OQ-D16: account creation shows as "Login".
  - SEC-203 case B: the Candidate's review is the control.
  - OQ-D12: no editing or deleting of Applications. No scenario edits or deletes one, so nothing changed.
- **QA-2B-03 / draft_exists:** `C-PROFILE-17` is shown on the draft view with "Discard draft", and goes away on discard, approve, or a new upload.
- **SEC-213:** a capitalised claim at a sentence start, after a colon, or after a period must appear in the quote. A common opening verb is not a claim.

### Changed, added, and removed scenarios per file

### outcome-tracking.feature (17 -> 22; 17 @post-mvp)
- Changed: the feature is renamed "Outcome tracking" with the r4 narrative. Gmail consent moved from the Background into each Gmail scenario. All 17 r3 scenarios are tagged `@post-mvp`.
- Added: The Candidate records an Outcome by hand without any Gmail connection; Editing an Outcome's type keeps its stored excerpt; Editing a manual Outcome's type replaces the type and keeps one Outcome; The MVP requests no Gmail permission and records no Outcome on its own; An unauthenticated request cannot edit an Outcome.

### submission.feature (37 -> 41; 4 @post-mvp)
- Changed: the "confirmation email" example row was removed from "Confirmation evidence makes a Confirmed Submission" and became a `@post-mvp` scenario. "A later confirmation email converts an Uncertain Submission", "A confirmation that arrived first wins over a later 'not submitted' mark" and "A confirmation email arriving twice keeps one Confirmed Submission" are `@post-mvp`. "A failed notification never causes a resubmission" now forces Gmail SMTP to fail.
- Added: A confirmation email makes a Confirmed Submission (`@post-mvp`); The Candidate's "confirmed" mark is stored as the evidence; A "confirmed" mark made first in another tab wins over a later "not submitted" mark; The same application ID read twice keeps one Confirmed Submission.

### daily-cap-and-duplicates.feature (58 -> 58)
- Changed: "A late confirmation counts against the WAT submission day across midnight" is now triggered by the Candidate marking it confirmed.

### notifications.feature (18 -> 21)
- Changed: header (SMTP sender; contract-gap note removed); Background (SMTP sender in the server environment); Declaration and Personal data request moved into an `@r5` Examples block; "A failed success email does not resubmit the Application" (SMTP); "A Confirmed Submission evidenced twice" (page plus application ID).
- Added: outline An SMTP failure never resubmits or changes the Application (sign-in refused, send refused, timeout); Notifications go only through the Candidate's own Gmail account; outline The app password never appears outside the server environment (logs, dashboard and API, bundle, database).

### data-retention-and-privacy.feature (17 -> 18; 2 @post-mvp)
- Changed: narrative; automatic 12-month deletion and "Retention with no records older than 12 months deletes nothing" are `@post-mvp`; manual deletion and the minimal record name Outcomes in place of email excerpts.
- Added: outline Detailed records are kept until the Candidate deletes them.

### global-pause.feature (11 -> 11) and cost-ceiling.feature (34 -> 34)
- Changed: the Gmail processing row and wording are removed (pause outline, "Nothing resumes", the banner step, and "The cost pause clearing on the 1st does not clear the global pause"). The banner step asserts only the start of `C-PAUSE-2`.

### untrusted-content.feature (9 -> 9; 1 @post-mvp)
- Changed: "Injected instructions in an application-related email change nothing" is `@post-mvp`.

### dashboard.feature (17 -> 18)
- Changed: narrative and both area outlines drop Unmatched Messages. "The dashboard holds no credentials" names the SMTP app password in place of a Gmail token.
- Added: The MVP dashboard has no Unmatched Messages area.

### match-and-ranking.feature (11 -> 18)
- Changed: header (70% rule replaces the OQ5 placeholder note).
- Added: outline A strong core Match needs at least 70% of core responsibilities covered (7/10, 6/10, 2/3, 3/3, 1/1, 5/7); A posting below the threshold is skipped with the weak Match reason; An unmet mandatory requirement fails the Match even at 100% coverage; A posting with no identifiable core responsibilities is a weak Match; The threshold is a backend setting that changes without a code change; The dashboard offers no control for the Match threshold; A model output cannot lower the Match threshold.

### discovery.feature (33 -> 39)
- Changed: "Daily discovery starts at 8:00 a.m. WAT…", "Discovery runs while the Candidate's computer is off", "Discovery triggers at 8:00 a.m. WAT, not before" and "Discovery does not start while the global pause is on" now state that the starter employer list is approved.
- Added: The scheduled 8:00 a.m. discovery stays off until the starter employer list is approved; Approving the starter employer list turns on the scheduled discovery; A pasted link is processed before the starter employer list is approved; Remote-job boards are verified in a fixed order; outline A remote-job board whose terms forbid automated use is not added (fixture terms); A remote-job board dropped for its terms cannot be enabled.

### blocked-and-manual.feature (30 -> 34)
- Changed: header (OQ-D14, OQ-D16 confirmed; the r3 OPEN[designer] note is marked resolved).
- Added: A form that requires a new account blocks as "Login" even when account creation looks automatable; A custom screening question is answered from its custom-question Approved Answer; A custom screening question with no custom-question Approved Answer blocks the Application; A model-written answer is never used for a custom screening question.

### activation-gate.feature (31 -> 32)
- Changed: header (r4 OPEN tags removed).
- Added: outline A sample marked not submitted before the gate passes gets no further attempt (OQ-D23).

### career-profile.feature (41 -> 51)
- Changed: header (SEC-203 case B closed; r5 notes).
- Added (SEC-213): outline An invented claim at a sentence start or after a colon is dropped and counted ("Director…", "Kubernetes…", "Employer: Google", "…Ltd. Google acquired the team"); outline A supported fact that opens with a common verb is kept.
- Added (draft_exists, `C-PROFILE-17`): A draft saved while the resume is being drafted means the resume isn't used; The resume-not-used notice is still shown after a reload; "Discard draft" on the resume-not-used notice lets the Candidate draft from the resume; outline The resume-not-used notice goes away; The resume-not-used notice without a stored filename.
- Added (OQ-D8): The first drafted Career Profile offers no edit before approval; An approved Career Profile cannot be redrafted from a new resume; A resume upload while a draft version exists is refused (`C-PROFILE-15`).

### Unchanged in r5
eligibility.feature, tailored-documents.feature.

### Open items after r5 (none blocking)

- **OPEN[product-manager]:** AC 1.4 says the first draft cannot be edited before approval, but the backend accepts a draft save during the first drafting (the CR2-06 race that produces `draft_exists`). Decide whether a first-draft save should be refused instead. If so, the `C-PROFILE-17` scenarios apply only to version 2 and later.
- **OPEN[designer]:**
  - `C-PAUSE-2` still says "or Gmail processing", so global-pause.feature asserts only the banner's start.
  - `C-DATA-1`, `C-CONFIRM-11` and `C-CONFIRM-12` still mention email excerpts and automatic 12-month deletion; only the dialog titles are asserted.
  - There is no copy for approving the starter employer list or for a remote board dropped for its terms.
- **OPEN[designer] (minor, carried):** the E4 body, including "What still works", is not asserted.
- **Contract notes for backend-engineer:** a stored evidence type for the Candidate's "confirmed" mark; a setting or flag for starter-list approval that gates the scheduled job; the Match threshold as a backend setting; the SMTP configuration names in the environment. None of these is in `api-contract.md` v1.3.0.
- Earlier OPEN items closed by r5: SEC-203 case B, OQ-D23, OQ-G5, the AC 7.2 reason list, and the r4 OPEN tags in activation-gate.feature.

### TL;DR (r5)

```gherkin
# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          16
# Total scenarios:   445  (24 @post-mvp)
# MVP scenarios:     421  (413 automated, 8 @manual)
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              None for prd.r4.md MVP acceptance criteria.
#                    OPEN[product-manager]: first-draft save during drafting.
#                    OPEN[designer]: Gmail/expiry wording in C-PAUSE-2,
#                    C-DATA-1, C-CONFIRM-11/12; starter-list copy.
# ─────────────────────────────────────────────────────────────────────
```


## Revision r-AA (apply anyway: bounds and consent)

Sources: `prd-apply-anyway.md` (AA-1.1 to AA-7.6, decisions P1 to P3, owner decisions D1 to D8 in `.runs/aa-bounds/scope.md`), `CONTEXT.md` (Override), and the copy slots `C-AA-1` to `C-AA-37` in `design-spec-apply-anyway.md`. New scenarios carry `@AA-X.Y` tags. Amended existing scenarios carry a `# r-AA: <reason>` comment. Where this section differs from earlier ones, it wins.

### Updated counts

| File | r5 | r-AA | Change |
|---|---|---|---|
| apply-anyway.feature | — | 99 | new (1 @manual, 2 @contract); r1: +4 for AA-4.3/AA-4.5; r2: +1 for AA-4.3 (TM-F-03) |
| match-and-ranking.feature | 18 | 18 | 1 amended |
| eligibility.feature | 25 | 25 | 1 amended |
| daily-cap-and-duplicates.feature | 58 | 58 | 3 amended |
| notifications.feature | 21 | 21 | 1 amended |
| **Total (the 16 r5-indexed files + apply-anyway)** | **445** | **544** | +99 |

EPIC-0004 (no summary file there): `criteria-decision.feature`, `re-decision-on-save.feature` and `technology-extraction.feature` each have 1 amended scenario, no count change.

EPIC-0006 (r1): `hidden-postings-applications-and-links.feature` has 2 amended scenarios, no count change.

### Decisions applied

- Only `skipped` with `weak_core_match`, `uncovered_mandatory_prerequisite` or `no_core_responsibilities`, and `excluded` with violated rules exactly {industry}, are overridable (D1, D2, D7). Every other exclusion, skip and status is refused, with `C-AA-10` for non-overridable decisions, `posting_hidden` for hidden postings and the existing `application_not_eligible` message for unchecked ones.
- Every dropped queued automatic Application, override or not, returns to documents ready, not queued, keeps its documents and logs `queued_posting_dropped` (AA-2.5, D8). Amended scenarios assert this in place of an implied `not_submitted`.
- "Posting closed" in the daily summary is now the no-override case; a dropped override uses `C-AA-35` (AA-4.6).

### Amended existing scenarios

- match-and-ranking.feature:85 "Weak-Match postings are never submitted to fill unused cap slots": adds "no Application with a Candidate override".
- eligibility.feature:278 "Any single violated rule excludes the posting": adds "no Application with a Candidate override".
- daily-cap-and-duplicates.feature:181 "A queued posting that has closed is dropped": no-override precondition; Application returns to documents ready.
- daily-cap-and-duplicates.feature:194 "A queued posting is evaluated again before it is submitted": no-override precondition; Application returns to documents ready.
- daily-cap-and-duplicates.feature:270 "A fresh attempt after 'not submitted' is dropped when the posting has closed": Application returns to documents ready with attempt number 1.
- notifications.feature:104 "The daily summary lists a queued posting that closed…": no-override precondition.
- EPIC-0004 criteria-decision.feature:355, re-decision-on-save.feature:158, technology-extraction.feature:107: no-override precondition; Application returns to documents ready (AC 5.8 / 4.6 amendment).
- EPIC-0006 hidden-postings-applications-and-links.feature:134 "…posting becomes hidden is dropped before submission" and :143 "…ages past 60 days is dropped before submission" (r1): Application returns to documents ready, keeps documents and answers, logs `queued_posting_dropped` (AA-2.5, D8).

### Repair wave 1 (PRD Revision r1, finding F-PRD-1)

- AA-4.3: `applies` is true for a visible `ranked` posting or a matching stored decision; `notAppliesReason` (`hidden`, `legacy_no_decision`, `decision_changed`) is asserted in the applies outline (now including ranked, checking, waiting_to_be_checked, not_checked and hidden rows), the legacy override scenario, and two new scenarios (hidden legacy override reports `hidden`; legacy override on a ranked posting applies).
- AA-4.5: the alert scenario is now an outline over submission state none/queued and reasons `decision_changed` (incl. checking, evaluation_failed) and `hidden`. New outlines: a visible ranked posting with an override shows no alert (none/queued); no alert for Confirmed, Uncertain, Blocked, Manual or declined Applications whose override no longer applies.
- The header note about the narrowed AA-4.5 reading is removed; the PRD now states it.

### Repair wave 2 (PRD Revision r2)

- F-QG-3: the legacy override detail scenario asserts alert body `C-AA-39`; the AA-4.5 alert outline gains a `body` column (`C-AA-21` for `decision_changed`, `C-AA-38` for `hidden`, which does not offer to decide again).
- N2 / TM-F-03: new scenario "A stored decision that is not overridable never applies" (database refuses the write; the computed override reports `decision_changed`).

### Open items after r-AA

- None. The earlier BLOCKER[product-manager] (`applies` vs a ranked posting) is resolved by PRD Revision r1 (F-PRD-1).

### TL;DR (r-AA)

```gherkin
# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          17 (r5-indexed files + apply-anyway.feature)
# Total scenarios:   544  (24 @post-mvp)
# MVP scenarios:     520  (511 automated, 9 @manual)
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              None for AA-1.1 to AA-7.6 (AA-4.3/AA-4.5 per PRD Revisions r1 and r2).
# ─────────────────────────────────────────────────────────────────────
```
