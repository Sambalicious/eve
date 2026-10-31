### UX flows

#### Conventions

- Inputs: `prd.r4.md` (supersedes `prd.r3.md` and earlier) and its "Candidate decision (r4)" lines, `.runs/mvp-decisions-2026-10-18.md`, `CONTEXT.md` (r4), every file in `gherkin/` and the "Revision r3" section of `gherkin/SUMMARY.md`, ADR 0001 to 0003, ADR 0007 (Google sign-in limited to the Candidate), ADR 0008 and `architecture.r1.md` (Playwright MCP, backend submit fence), `api-contract.md` v1.2.1, the slice 2 frontend, QA and code-review reports, the existing `apps/web` shell and theme tokens.
- What changed in r1, all from the "Candidate decision (r2)" lines in `prd.r2.md` and from ADR 0007 and 0008: Google-only sign-in (F0); a seventh Blocked reason, "Automation couldn't complete the form" (F6, E2); a CAPTCHA after the submit click shown as an Uncertain Submission (F6); cap-refused postings queued for tomorrow, with no "skipped" variant (F3, F6); the cost pause as its own state with auto-resume on the 1st and a "raise this month's ceiling" control (F10, E4); "Not applicable" sponsorship for remote postings (F4); existing applications one at a time, no CSV (F1); Career Profile versions (F1, F9); Anthropic as the only AI provider, approved from a terms summary (F1).
- What changed in r2, from the seven "Candidate decision (r3)" lines in `prd.r3.md` and the r3 OPEN[designer] items in `gherkin/SUMMARY.md`. Each item names its flow and new or changed copy IDs.
  1. A raised ceiling is at most USD 100.00, current month only. `C-VAL-COST-4` names the new limit, `C-VAL-COST-5` refuses a ceiling at or below spend that is already over the current ceiling, `C-COST-9` replaces the field when no raise is possible, `C-COST-7` states the limit (F10).
  2. Links pasted while paused are checked and queued. The disabled paste field (`C-LINK-3`, `C-LINK-4`) is removed. A toast on paste (`C-LINK-5` to `C-LINK-7`) and a "Queued until you resume" badge with its line (`C-LINK-8`, `C-LINK-8a`, `C-LINK-8b`) replace it, for the global pause and the cost pause (F3, F4).
  3. "Mark not submitted" sends an Uncertain Submission back to the automatic queue for one fresh attempt. `C-CONFIRM-8` and `C-UNC-3` are rewritten. The "Not submitted" history label splits into "Queued again" (`C-UNC-6`) and a final "Not submitted" (`C-CONFIRM-8a`, `C-UNC-3a`, `C-UNC-9`). A fresh attempt that again lacks evidence shows `C-UNC-8` (F6, F9).
  4. A same-company review can be declined, with a required reason: button "Decline posting", `C-CONFIRM-19`, `C-VAL-DECLINE-1`, `C-ERR-2` wording, toast `C-BLOCK-11`, refusals `C-BLOCK-12`, the "Declined" badge and `C-BLOCK-13`, skip line `C-SKIP-8`, revised E2 line (F6).
  5. Sign-out stays. The account menu item and its failure toast get IDs (`C-AUTH-OUT`, `C-AUTH-OUT-ERR`) and the 📌 POST-LAUNCH marker is removed (F0).
  6. Only approved samples that reached Confirmed or Uncertain Submission count toward the five. `C-GATE-3` gets a singular form, `C-GATE-5` explains the rule, `C-SAMPLE-9` and `C-SAMPLE-10` tell the Candidate whether a result counted (F2).
  7. Recording an existing application that is already recorded shows `C-EXIST-3`. A request to return a seventh-reason Blocked Application to automatic submission is refused with `C-BLOCK-14` (F1, F6).
  8. The full E4 cost-pause email body.
  Everything else is unchanged from r1 of this spec.
- What changed in r3. Sources: the 2026-10-17 and 2026-10-18 "Candidate decision" lines in `prd.r3.md`, `api-contract.md` v1.2.1, and the slice 2 reports (`frontend-report.md`, `frontend-rerun-report.md`, `qa-report.r2.md` QA-O3, `qa-report.r3.md` QA-O5, `code-review.r2.md` CR2-02 and CR2-08). Each item names its flow and its new or changed copy IDs.
  1. Slice 2 frontend gaps FE-1 to FE-13 from `frontend-report.md`: 11 OPEN[designer] items, which match the OPEN[designer] code comments in `apps/web/src`, and 2 "Not built" notes. They are numbered in "Slice 2 copy gaps" under Open items. New: `C-PROFILE-Q1`, `C-PROFILE-Q2`, `C-PROFILE-UP-1` to `C-PROFILE-UP-3`, `C-PROFILE-14` to `C-PROFILE-16`, `C-PROFILE-H1`, `C-PROFILE-H2`, `C-ANS-6` to `C-ANS-11`, `C-VAL-ANS-3`, `C-VAL-ANS-4`, `C-VAL-SAL-1` to `C-VAL-SAL-4`, `C-VAL-SET-1`, `C-VAL-SET-2`, `C-HOME-1`, `C-HOME-2`, `C-SETUP-1`, `C-SETUP-2`. Changed: `C-AI-5` (no repeated "Training:" and "Retention:" labels), `C-PROFILE-1` (gets its action label). Currency list in the Salary cards (F1).
  2. Storage failure (QA-O3). The contract message is adopted word for word as `C-PROFILE-10`, with a follow-up line `C-PROFILE-10a`. Both the `503 resume_storage_unavailable` upload response and drafting `failureReason: "storage_error"` use it. Every other drafting `failureReason` now has its own copy (`C-PROFILE-11`, `C-PROFILE-12`, `C-PROFILE-4e`), so `C-PROFILE-4` no longer blames the file for a server or Anthropic fault (F1).
  3. Resume refusals name the reason (decision 2026-10-18, QA-O5): too many pages `C-PROFILE-4a`, too long `C-PROFILE-4b`, a Word file over the DOCX limits `C-PROFILE-4c`, a file the parser couldn't finish `C-PROFILE-4d`. `C-PROFILE-4` is kept for a file with no usable text and gains a second sentence that says so. Its first sentence stays the same, so it is still the fallback when the backend sends no reason (F1).
  4. Links pasted during a cost pause are saved but not checked (decision 2026-10-17, closes OQ-D22 against the r2 default). New status "Waiting to be checked" (`C-LINK-10`, `C-LINK-10a`), Ranked-tab notice `C-LINK-11`, and help line `C-LINK-9a`. Rewritten: toasts `C-LINK-6` and `C-LINK-7`, and the cost-held queue lines `C-LINK-8a` and `C-LINK-8b`, which now apply only to postings that were checked before the cost pause began. `C-LINK-5`, `C-LINK-8` and `C-LINK-9` are unchanged. E4's "What still works" line is rewritten (F3, F4, F7).
  5. A sample marked "not submitted" stops counting toward the five (decision 2026-10-17, closes OQ-D19). New: `C-CONFIRM-8s`, `C-SAMPLE-11`, `C-SAMPLE-12`, `C-UNC-10` (F2, F6).
  6. Unsupported fact claims (CR2-02, decision 2026-10-18). Each section heading now shows its source quote, like each fact. A drafted fact or heading whose quote doesn't support it is dropped by the backend before the Candidate sees the draft, and counted. Nothing is shown flagged for review, so this spec has no "Check this" badge and no approve-dialog warning (the earlier r3 draft's `C-PROFILE-20` to `C-PROFILE-22` and `C-CONFIRM-1a` are removed). The dropped-items line `C-PROFILE-23` now names both reasons (F1 step 3c).
  7. Links that navigate are links styled as buttons, never buttons (CR2-08, Accessibility).
  8. Contract gaps that `api-contract.md` v1.0.0 to v1.2.1 closed are marked closed where they appear.
- What changed in r4, from the "Candidate decision (r4)" lines in `prd.r4.md` and `.runs/mvp-decisions-2026-10-18.md`:
  1. Gmail Outcome tracking is post-MVP. F8 is retired; Outcomes are manual (F8, F9). Removed: `/unmatched`, its nav item and inventory rows, the Gmail card and Settings section, the "Connect Gmail" checklist item and F1 step 8, the Gmail consent failure path, the Unmatched row in Home's "Needs you" and in E3, `C-UNM-1` to `C-UNM-3`, `C-VAL-UNM-1`, `C-CONFIRM-9`, `C-EMPTY-5`, `C-GMAIL-1` to `C-GMAIL-4`. All of it is kept in "Post-MVP appendix: Gmail Outcome tracking". Outcome rows show no sender or excerpt.
  2. Because the MVP reads no mail: `C-PAUSE-2` and `C-CONFIRM-10` drop Gmail processing; `C-UNC-1` no longer says an email could have been seen; the Evidence card and E1 replace "Confirmation email" with "Marked confirmed by you"; E4 drops the "Gmail check" action label; the untrusted-content paragraph covers posting text only.
  3. Employer list approval: F1 step 7a, checklist item 5, `C-SRC-5` to `C-SRC-9`, `C-CONFIRM-20`. The live 08:00 WAT discovery stays off until approval (F1, F3).
  4. Notifications go from the Candidate's own Gmail over SMTP with an app password. New send-failure alert `C-NOTIFY-1` on Home (F7). The email template header names the sender.
  5. Retention is manual only: `C-DATA-1` rewritten; `C-CONFIRM-11` and `C-CONFIRM-12` say "Outcomes" in place of "email excerpts".
  6. Strong core Match rule shown on Match evidence: `C-MATCH-1` to `C-MATCH-5`, skip reason `C-SKIP-4a` (F4).
  7. The nine Blocked reasons are in `prd.r4.md` AC 7.2; the AC 7.2 contract-gap note is resolved (F6).
  8. `C-CONFIRM-17` gains a version 1 body (QA-2B-04).
  9. Open items OQ-D6, D8, D12, D14, D15, D16 and D23 resolved by `prd.r4.md`.
- Slice 5 addendum to r4, from the OPEN[designer] items in `.runs/slice-05/reports/frontend-report.md` (FE5-1 to FE5-9, OQ-D35). New: `C-QUEUE-1` (first-attempt queued badge), `C-EMPTY-7`, `C-EMPTY-8` (Approved and Rejected sample tabs), `C-SAMPLE-13` (approval sent nothing), `C-UNC-4a` (resolved, status unknown), `C-GATE-6`, `C-GATE-7` (Existing applications row), `C-SAMPLE-3a` (violated rule unknown), `C-SAMPLE-14` to `C-SAMPLE-17` (sample form-answers panel). Changed: `C-HOME-2` states its show rule. Rule added: every Missing Approved Answer card also offers the Manual Application path (F6).
- Existing applications addendum to r4 (2026-10-30), owner decision 2026-10-30 and `.runs/existing-apps-screen/scope.md`. The Activation Gate row label becomes "List jobs you've already applied to". The `/existing-applications` screen now ships, so `C-GATE-6` applies and `C-GATE-7` is retired. `C-GATE-1` and `C-GATE-3` are unchanged (Gherkin asserts them). Changed: F2 step 1, `C-GATE-6`, `C-GATE-7`, F1 checklist item 4, the Existing applications inventory row. New: F1 step 6a, `C-EXIST-4` to `C-EXIST-8`, `C-VAL-EXIST-2` (F1, F2).
- UI copy uses the `CONTEXT.md` glossary terms verbatim, with their capitals: Career Profile, Approved Answer, Job Posting, Job Source, Application System, Eligibility, Unverified, Match, Role Preference, Tailored Document, Application, Confirmed Submission, Uncertain Submission, Blocked Application, Manual Application, Activation Gate, Outcome. r4: Unmatched Message is post-MVP and appears nowhere in the MVP UI. The UI addresses the Candidate as "you" and never prints the word "Candidate".
- This is a task-focused dashboard for one person. It keeps the existing visual system (Inter, the neutral shadcn palette, the current sidebar, header and footer) and uses status colour only where a state needs it. Every screen answers two questions first: what needs me, and what did the assistant send in my name. *(Superseded for visuals and the shell footer by `DESIGN.md`, "Recorded decisions".)*
- Copy IDs (`C-…`) point to the copy catalogue in "Interaction patterns". Gherkin steps that assert a refusal or a message match those strings (resolves Gherkin OQ-G1).
- Markers: `⚠ CONTRACT GAP` (Rule 01) marks data a screen needs that no upstream document defines. `📌 POST-LAUNCH` (Rule 05) marks something deliberately left out. `OPEN[owner]` marks a non-blocking question. None of them blocks this spec. All are collected in "Open items" at the end of this section.

#### Global prerequisites

- Every route except `/sign-in` requires an authenticated session. An unauthenticated visit to any route redirects to `/sign-in?next=<original path and hash>`. After sign-in the app returns to `next`, so an email link lands on the exact document or answers it points to (AC 7.4).
- Sign-in is Google only, limited to the Candidate's Google account (ADR 0007, resolves Gherkin OQ-G7 and OQ-D1). See F0.
- When a session expires mid-use (14 days without use, per ADR 0007), the next API call comes back unauthenticated. The app redirects to `/sign-in?next=…&reason=expired` and shows `C-AUTH-2`.
- The pause control and the automation status banner appear on every authenticated page. They live in `components/app-shell`.
- Every date and time shows in WAT, for example "20 Oct 2026, 10:15 WAT". The cap counts WAT calendar days, so the UI never shows browser-local time.

#### F0. Sign in with Google (ADR 0007, PRD AC 9.1)

The current `pages/sign-in/ui/login-form.tsx` has an email field, a password field, a zod schema for both and a "Login" button. r1 deletes that form and its schema. `pages/sign-in` keeps its slice and its `SignInPage` layout (muted full-height background, logo and "Eve" above a 384px card). Inside the card:

- Title "Sign in to Eve". Description `C-AUTH-0`.
- One full-width button, `variant="outline"`, `size="lg"`, label `C-AUTH-BTN`, with the Google "G" mark at 18px on the left. The mark is an inline SVG in the slice (Lucide has no Google mark). It is `aria-hidden`; the button's accessible name is its label.
- No email field, no password field, no "forgot password", no sign-up link.
- Under the card, muted 12px text `C-AUTH-NOTE`.
- An alert slot above the button for `C-AUTH-1`, `C-AUTH-2` or `C-AUTH-3`.

Rename `login-form.tsx` to `google-sign-in.tsx` and the component to `GoogleSignIn`. The public export of `pages/sign-in` stays `SignInPage`.

Happy path:
1. The Candidate opens any dashboard link without a session and lands on `/sign-in?next=…`.
2. They select "Sign in with Google". The button shows the loading pattern with the label "Opening Google…" and the browser does a full-page navigation to the backend's sign-in start URL, carrying `next`. The SPA never sees a Google token.
3. Google shows its account chooser. The Candidate picks their account.
4. The backend accepts the account, creates the session cookie and redirects to `next`, or to `/dashboard` when `next` is missing or not a dashboard path.

Failure paths:
- A different Google account (not the one bound at installation): the backend refuses it and returns to `/sign-in`. The card shows the destructive alert `C-AUTH-3`, and the button stays available so the Candidate can pick another account. No session is created and no dashboard data loads.
- The Candidate cancels on Google's screen, or Google returns an error: the card shows `C-AUTH-1`.
- Session expiry mid-use: redirect to `/sign-in` with the neutral alert `C-AUTH-2`. After signing in again the app returns to the page they were on.
- Signed-in user opens `/sign-in`: redirect to `/dashboard`.

Closed by `api-contract.md` v1.0.0 (r3): the refused-versus-cancelled signal (`error=account_refused` or `cancelled`/`failed`) and the start URL `GET /v1/auth/google/start?next=…`. See the contract's "Sign-in page query contract".

Sign out (r2: the Candidate chose to keep it; r1 had it as 📌 POST-LAUNCH). It is session hygiene for the private dashboard (AC 9.1), not a new feature, and the backend already exposes logout in `api-contract.md`.
1. The account menu at the bottom of the sidebar (existing `nav-user` block in `components/app-shell`) has one item, `C-AUTH-OUT`, with the Lucide `LogOut` icon.
2. Selecting it signs out at once, with no confirm, because signing out loses nothing and signing back in takes one click. While the request runs the item is disabled.
3. On success, or when the backend says the session had already ended, the app clears its cached data and replaces the current history entry with `/sign-in`. The sign-in card shows no alert.
4. Any other failure keeps the Candidate signed in on the same page and shows the error toast `C-AUTH-OUT-ERR`.
The feature slice is `features/sign-out` (see FSD mapping).

#### F1. First run and setup (user story 1)

Happy path:
1. On first sign-in the Candidate lands on Home (`/dashboard`). The setup checklist card sits above everything else. Items, in this order:
   1. Approve Anthropic as your AI provider (`/privacy#ai-provider`).
   2. Upload your resume and approve your Career Profile (`/profile`). Tagged "Required for automatic submission".
   3. Add Approved Answers and your gross-salary policy (`/answers`).
   4. Record existing applications and mark the step complete (`/existing-applications`). Tagged "Required for automatic submission". (2026-10-30) The item now ships with the screen. It is done when `GET /v1/existing-applications` returns a non-null `completedAt`. Its link reads "Start" when no application is recorded and "Continue" when at least one is.
   5. Choose and verify Job Sources, and approve the employer list (`/sources`).
   6. Review five sample Applications (`/activation`). Tagged "Required for automatic submission".
   r4: the r3 item 6 "Connect Gmail" is removed, so the checklist has 6 items.
   Each item shows either a done state (check icon, "Done") or a link styled as a button, "Start" or "Continue". The order is a suggestion. Nothing is locked except where a rule below locks it. The card title is `C-SETUP-1` and its description is the progress line `C-SETUP-1` gives, counted over the items the build shows: a build that ships 3 items reads "1 of 3 done", and the full product reads "{n} of 6 done". The card disappears once every shown item is done.
   Home's page title and description are `C-HOME-1`. Until the build has Home's status, cap and spend cards, the existing Dashboard placeholder is replaced by the title and description anyway, with the checklist and `C-AI-1` under them and nothing else. A build with no checklist items left and no cards yet shows `C-HOME-2`, and only when nothing needs the Candidate: no samples awaiting review, no Blocked Applications, no Uncertain Submissions and no `C-NOTIFY-1` alert (slice 5, FE5-9, confirmed). If any of those is non-zero, the Needs you list shows instead.
2. AI provider (`/privacy#ai-provider`): the provider is fixed to Anthropic (paid API), per the r2 Candidate decision. There is no provider picker and no free-text terms form. The card shows the heading `C-AI-2`, the terms summary `C-AI-3` (training, retention, feedback, each as its own line), the line `C-AI-4` with links to Anthropic's training and retention pages (opens in a new tab), and one primary button "Approve Anthropic". Selecting it opens `C-CONFIRM-15`. On confirm the card switches to the approved state `C-AI-5`, which repeats the recorded terms and the approval date. Approving records the terms exactly as shown, which is how AC 1.2's "record its retention and training terms" is met.
3. Career Profile (`/profile`): the Candidate drops a resume file on the drop zone (text `C-PROFILE-UP-3`) or selects "Choose resume" (`C-PROFILE-UP-1`). While the file uploads the button reads "Uploading…" (`C-PROFILE-UP-2`). The page then shows the drafting state `C-PROFILE-2`, then the draft facts with a "Draft" badge and the notice `C-PROFILE-3`. The Candidate reads the facts, each beside its resume quote (step 3c), selects "Approve Career Profile", confirms (`C-CONFIRM-1`), and the badge turns to "Approved". This is version 1.
3c. Source quotes and dropped items (r3, CR2-02, decision 2026-10-18). Before the Candidate sees a draft, the backend drops every fact or section heading it can't back up, for either of two reasons: its quote isn't in the resume, or its quote doesn't support its text (every number, date, title, employer and proper noun in the text must appear in the quote). It counts what it dropped. What's left on the page is only what the backend could tie to the resume, so the draft never shows an item flagged for review.
   - Every section shows its heading (title, then employer and dates), then the heading's own quote: the visible label `C-PROFILE-Q1` ("From your resume") above the quote block. Every fact shows its text, its fact ID in mono, then its quote under the same label. The label is visible text, not `sr-only`, so sighted readers know where the grey text came from. The Candidate still reads each fact beside its quote before approving; that is the review the Activation Gate relies on.
   - A fact or heading with a `null` quote was written or edited by the Candidate. It shows `C-PROFILE-Q2` in muted 12px text where the quote would be. Editing a fact's text clears its quote (contract), so an edited fact shows `C-PROFILE-Q2` from then on.
   - When the draft's dropped count is above 0, the neutral line `C-PROFILE-23` (muted 14px, `Info` icon, not a warning) sits under `C-PROFILE-3`. It also shows in the read-only view of that version. It tells the Candidate that something from the resume may be missing, and that they can add it themselves with Edit Career Profile. It lists nothing dropped, because the dropped text is exactly what couldn't be trusted.
   - When nothing was dropped, the line doesn't show.
   - Resume not used because edits were saved first (QA-2B-03): if the latest drafting attempt is `failed` with `failureReason: "draft_exists"`, the draft view shows the info alert `C-PROFILE-17` (neutral, `Info` icon, `role="status"`) above the facts, under `C-PROFILE-3` or `C-PROFILE-6`. It isn't an error: nothing failed, and the saved draft is what the Candidate asked for. Its "Discard draft" link opens `C-CONFIRM-17`. The notice goes away once the draft is discarded or approved, or once a new upload starts.
   - Approval works as before: `C-CONFIRM-1` for version 1 and `C-CONFIRM-16` for later versions, with no extra line.
3a. Editing the Career Profile (r2 Candidate decision). On an approved profile, "Edit Career Profile" opens edit mode. Every fact becomes an editable row (text field; dates use the date picker), with "Add fact" per role and "Remove" per fact. "Save draft" creates a new draft version, for example version 2, and the page shows it with the "Draft" badge and `C-PROFILE-6`. The approved version stays in use (`C-PROFILE-7` in the status line). "Approve version {n}" confirms with `C-CONFIRM-16`. After approval, new Tailored Documents use the new version. Applications already sent keep the version they used. "Discard draft" (confirm `C-CONFIRM-17`) deletes the draft and leaves the approved version as it was. Only one draft exists at a time; while one exists, "Edit Career Profile" reads "Continue editing draft". The first drafted version is approved as drafted, and edits create version 2. The resume can't be replaced on an approved profile (prd.r4.md, OQ-D8). Discarding a first draft (version 1, nothing approved yet) uses the version 1 form of `C-CONFIRM-17`, and the Candidate can then upload the resume again.
3b. Version history: a "Version history" section on `/profile` lists every version, newest first: "Version {n}", status (Draft / Approved / Replaced), `C-PROFILE-H1` (created and approved dates), and "Used by {k} Applications" as plain text. Selecting a version opens it read-only, with the back link `C-PROFILE-H2` above it. An unknown version number shows `C-PROFILE-16`. Each Application detail and sample review shows "Career Profile version {n}" in its header, linking to that version.
4. Approved Answers (`/answers`): the Candidate adds answers in four groups (Standard, Salary, Sensitive, Custom questions) through a side sheet. Each answer row shows `C-ANS-11` ("Last edited {date}"). The Salary group keeps the gross-salary policy, the current-salary answer and the preferred net pay in three separate cards (see inventory) so net pay is never mistaken for a gross figure. An empty card shows its empty line (`C-ANS-7`, the existing current-salary line, `C-ANS-8`) and "Add answer".
   - Value inputs by topic (r3, FE-10): profile links is a textarea, one link per line, with help `C-ANS-9`. Each non-empty line must be an http(s) link, else `C-VAL-ANS-4`. The value is stored as the lines joined by a line break. Relocation willingness is a radio group with legend "Are you willing to relocate?" and the two options in `C-ANS-10`. The value stored is the option label. Skill years needs a skill name (`C-VAL-ANS-3`).
   - Currency select on the gross-salary policy and current-salary cards (r3, FE-7): options in this order, each shown as "{code}, {name}": USD, US dollar (default); EUR, euro; GBP, British pound; CAD, Canadian dollar; NGN, Nigerian naira. A stored currency outside this list is added at the end as its code alone, so editing never changes it silently. The preferred net pay card has the same select. Pay in other currencies converts to USD for Eligibility (PRD r1 decision), so the list only needs the currencies the Candidate is likely to quote.
   - Amount fields (decision 2026-10-18: greater than zero, at most 2 decimals). First match wins: empty or not a number `C-VAL-SAL-1`; zero or negative (0, 0.00, -5) `C-VAL-SAL-2`; more than 2 decimals (4000.505) `C-VAL-SAL-3`; over 100,000,000 `C-VAL-SAL-4` (the contract maximum). Thousands separators ("48,000") are accepted and removed before the check. The decimals check counts digits in the typed text, not a floating-point result, so 0.07 and 4800.10 pass (CR2-03 found the backend schema refusing such amounts; the backend owns that fix). The backend's refusal shows the same strings.
5. Settings (`/settings`): the Candidate checks location ("Lagos, Nigeria"), work authorization (pre-filled "none outside Nigeria"), the hours cutoff (23:00) and its time zone (WAT, UTC+1). An empty work authorization shows `C-VAL-SET-1`; over 200 characters, `C-VAL-SET-2`.
6. Existing applications (`/existing-applications`): the Candidate adds one application at a time through the "Add existing application" form (company, role, employer application URL, requisition ID if known, date applied), then selects "Mark this step complete" and confirms (`C-CONFIRM-2`). There is no CSV import (r2 Candidate decision, resolves OQ-D7).
6a. Existing applications screen details (2026-10-30). Page title and description `C-EXIST-4`, which also sets `document.title`. Reading order: step status, the add form, the table.
   1. Step status, at the top of the content area. Incomplete: `C-EXIST-8` and the primary button "Mark this step complete", which opens `C-CONFIRM-2`. After confirm, the dialog's "Mark complete" button reads "Marking complete…" until the request settles; the dialog closes on success. Complete: `C-EXIST-2` with a `CircleCheck` icon in `--success-text`, and the button is gone, because the step completes once and the backend keeps the first time. There is no undo. Adding stays allowed after completion; the status line doesn't change.
   2. Add form, heading `C-EXIST-5`. Field labels, in order: "Company", "Role", "Employer application URL", "Requisition ID (optional)", "Date applied". Requisition ID has help `C-EXIST-6`. Date applied uses the date picker (`calendar` in `popover`), no default, and no future dates. The submit button reads "Add existing application" (pending "Adding…"). At 768px and up the form is a card above the table, fields in one row that wraps. Below 768px (the existing `use-mobile` breakpoint) "Add existing application" is a button above the table that opens a sheet titled `C-EXIST-5` (full screen, as Responsive behavior sets for sheets), with the same fields stacked and the same submit button. The sheet closes on success and stays open on any refusal.
   3. On success: toast "Existing application added.", the form clears, focus returns to "Company" (or to the opening button when the sheet closes), and the new row appears at the bottom of the table (the list is oldest first).
   4. Table, columns: "Company", "Role", "Employer application URL", "Requisition ID", "Date applied". The URL shows as text, not a link: it is a record, not a place to go. No requisition ID shows `C-EXIST-7`. Date applied shows as "30 Sep 2026" from `appliedOn`; it is a calendar date, not a time, so no "WAT" suffix and no time-zone shift. No row actions (OQ-D12). Below 640px each row is a card: role and company on line 1, date applied on line 2, URL and requisition ID on line 3.
   5. Validation, client side before the request, first empty field wins in the contract's order: `C-VAL-EXIST-1`. An employer application URL that isn't an absolute http(s) link, or a date that isn't a real date, shows `C-VAL-EXIST-2` under that field before the request. If the backend still returns `400 bad_request`, the form keeps its values and shows `C-VAL-EXIST-2` above the submit button as one inline alert, because the response doesn't say which field.
   6. Failures: page load `C-ERR-1` with "Try again". Add or complete fails (network, 5xx): toast `C-ERR-2` with the action "add this application" or "mark this step complete"; the form or dialog keeps its values. The duplicate notice `C-EXIST-3` uses `appliedOn` of the stored record for `{date}`, same format as the table.
   7. Worst case: long company or role wraps (no truncation); a long URL breaks anywhere (`break-all`) inside its cell; the table holds up to 1,000 rows with no pagination, inside the table's own scroll container.
7. Job Sources (`/sources`): the Candidate adds a Job Source, selects "Mark verified", enters the verification date and basis, then turns on its Enabled switch. Remote-job boards are verified in this order: Himalayas, Remote OK, Remotive, We Work Remotely. A board whose terms forbid automated use isn't added (prd.r4.md AC 1.9).
7a. Approve the employer list (r4, Candidate decision 2026-10-18). The orchestrator drafts a starter list of 20 to 30 remote-friendly companies on Greenhouse, Lever or Ashby. `/sources` shows it in an "Employer list" card above the Job Sources table:
   1. Before approval the card shows the heading "Employer list", the status line `C-SRC-6`, then a table of the companies (company, Application System, board URL as text) with the count "{n} companies", and one primary button "Approve employer list". Home's status card replaces "Next discovery: 08:00 WAT" with `C-SRC-8`, and checklist item 5 stays undone.
   2. "Approve employer list" opens `C-CONFIRM-20`. On confirm the button reads "Approving…". On success the toast is `C-SRC-9`, the status line becomes `C-SRC-7`, the button goes, and Home's status card shows "Next discovery: 08:00 WAT" again.
   3. Approval is one action for the whole list. The card has no add, remove or edit controls (`OPEN[product-manager]`, OQ-D31). Pasted links work before approval.
   4. Failure: network or server error, toast `C-ERR-2` with the action "approve the employer list". The dialog stays open.

Failure paths:
- No approved AI provider: the resume drop zone is disabled and shows `C-PROFILE-1`, with the outline link "Review and approve" (part of `C-PROFILE-1`) to `/privacy#ai-provider`. Checklist item 2 reads `C-SETUP-2`. "Edit Career Profile" stays available, because editing facts sends nothing to a provider; drafting from a new resume does not.
- Approving a draft version with an empty fact field: inline `C-VAL-PROFILE-2` on that field, and the draft stays unapproved.
- Existing application form with a missing field: inline `C-VAL-EXIST-1`.
- Existing application form with a malformed URL or date, or a `400 bad_request` from the backend: inline `C-VAL-EXIST-2` (2026-10-30, step 6a.5).
- Approved Answer for a question that already has one (`409 approved_answer_exists`): inline `C-ANS-6` under the topic or question field, with "Edit it", which closes this sheet and opens the existing answer's sheet. The values typed so far are dropped, because the existing answer is the one to change (r3).
- Existing application already recorded (the backend decides the match, as in "Recording the same existing application twice keeps one record"): no second record is created. The form keeps its values and shows `C-EXIST-3` above "Add existing application", with a "View it" link that scrolls to the existing row and highlights it for 2 s. It isn't an error toast, because nothing failed: the record the Candidate wanted already exists.
- Wrong file type, empty or over 5 MB: inline `C-VAL-PROFILE-1`.
- Resume refused for a limit or for having no text (r3, decision 2026-10-18). The upload returns `422 resume_unreadable` within about 5 s and nothing is stored or sent. The inline refusal under the drop zone names the reason:
  | Backend reason | Copy |
  |---|---|
  | PDF over 20 pages | `C-PROFILE-4a` |
  | More than 60,000 characters of text | `C-PROFILE-4b` |
  | Word file over a DOCX limit (200 entries, 20 MB uncompressed, 8 MB per entry, compression ratio over 100:1) | `C-PROFILE-4c` |
  | Parsing passed 5 s or 384 MB | `C-PROFILE-4d` |
  | No usable text (a scan, an image-only PDF, under 40 characters) | `C-PROFILE-4` |
  | No reason sent (today's contract) | `C-PROFILE-4`, first sentence only, so it claims nothing about the cause |
  The button under the refusal reads "Choose another file" (`C-PROFILE-UP-1` retry form), because trying the same file again gives the same answer. The refusal clears on the next successful upload. A refused upload leaves no record, so after a reload the refusal is gone; that's fine, because nothing changed.
- Resume upload refused because the server can't store it (r3, QA-O3): `503 resume_storage_unavailable`. The inline alert under the drop zone shows `C-PROFILE-10` and, under it, `C-PROFILE-10a`. It is inline, not a toast, because the Candidate is looking at the drop zone and the fault lasts until someone fixes the server; a toast would vanish and the next try would fail the same way. The button reads "Try again". The same copy shows when `GET /v1/career-profile` returns `drafting.status = "failed"` with `failureReason: "storage_error"`, so a reload tells the same story.
- Drafting fails after a 202 (`drafting.status = "failed"`): the drafting status line becomes a destructive alert with copy chosen by `failureReason`, and "Try again" (upload again):
  | `failureReason` | Copy |
  |---|---|
  | `storage_error` | `C-PROFILE-10` + `C-PROFILE-10a` |
  | `provider_error`, `timed_out` | `C-PROFILE-11` |
  | `not_configured` | `C-PROFILE-12` |
  | `not_approved` | `C-PROFILE-1` |
  | `draft_exists` | `C-PROFILE-17`, an info alert on the draft view, not the failure alert (QA-2B-03) |
  | `invalid_output`, `no_verified_facts`, or any other value | `C-PROFILE-4e` |
- Upload refused by a state rule. Each is inline under the drop zone: `503 ai_provider_not_configured` shows `C-PROFILE-12`; `409 resume_drafting_in_progress` shows `C-PROFILE-14`; `409 career_profile_draft_exists` shows `C-PROFILE-15` with the link "Go to the draft". A draft save refused with `resume_drafting_in_progress` shows `C-PROFILE-14` as an error toast, and the editor keeps the edits.
- Other upload failures (network, 500): `C-ERR-2` inline with the action "upload your resume".
- Enabling an unverified Job Source: the switch does not move and `C-SRC-3` appears under the row.

Closed by `api-contract.md` v1.1.0 to v1.2.1 (r3): the drafting and failure state (`drafting`, with `failureReason`), accepted file types and size (PDF or DOCX up to 5 MB), where the Anthropic terms text lives (the backend serves it with `checkedOn`), and Career Profile version number, status and dates.
The r0 gap about a list of configured providers is closed: r2 fixes the provider to Anthropic.
⚠ CONTRACT GAP (r3): `422 resume_unreadable` carries one fixed message for every refusal, and error bodies carry no domain data. The 2026-10-18 decision needs the reason: too many pages, too long, DOCX limit, parse limit, or no usable text. The backend already computes it (`too_many_pages`, `too_long`, `too_many_entries`, `too_large_uncompressed`, `compression_ratio`, `timeout`, `memory_limit`, `too_short`). It needs distinct error codes or a reason value the dashboard can read. Severity: Nice-to-have for rendering, required before frontend work on this decision. Without it every refusal shows the first sentence of `C-PROFILE-4`, which is true but doesn't meet the decision.
⚠ CONTRACT GAP (r3, CR2-02, decision 2026-10-18): `api-contract.md` v1.2.1 defines `droppedFactCount` as facts whose quote isn't in the resume. The decision also drops facts and section headings whose quote doesn't support their text. The count `C-PROFILE-23` shows must include both reasons and both kinds of item, or the contract needs a second count the dashboard can add up. Severity: Nice-to-have. Until then `{d}` under-counts, but the line is still true for what it counts. `OPEN[backend-engineer]` (OQ-D29): when a section heading is dropped, what happens to its facts, and are they in the count? The copy says "fact(s) or heading(s)" so it fits either answer.
⚠ CONTRACT GAP: Career Profile versions need a per-version Application count and a profile version on each Application. Version number, status and dates are in the contract. Severity: Nice-to-have. Without the count, the history omits "Used by".
⚠ CONTRACT GAP: a Job Source needs a locator. The PRD names only type, verified flag, date and basis. This spec adds name and board URL. Severity: Nice-to-have.

#### F2. Activation Gate review (user story 2)

Prerequisite: an approved Career Profile. Without it no samples exist (AC 1.1).

Happy path:
1. The Candidate opens `/activation`. The gate card shows "2 of 5 samples approved", a progress bar and three requirement rows: Career Profile approved, List jobs you've already applied to (2026-10-30, owner decision; was "Existing applications marked complete"), 5 samples approved. Each row has a check or an empty circle and a link to fix it.
2. Below the card, tabs: "Awaiting review (3)", "Approved (2)", "Rejected (1)". Each sample row shows role, company, requisition ID, Application System, Match summary, Unverified labels and "Review sample". Empty tabs: Awaiting review `C-EMPTY-1`, Approved `C-EMPTY-7`, Rejected `C-EMPTY-8` (slice 5, FE5-2).
   The "List jobs you've already applied to" row (slice 5, FE5-6; label 2026-10-30) follows `C-GATE-6`: while the step is incomplete the row label itself is the link to `/existing-applications`, as the Career Profile row's label is; once complete, the label is plain text with its check. `C-GATE-7` is retired (2026-10-30): the screen ships, so no build shows the row without its link. Never link to a route the build doesn't have.
3. The sample review page (`/activation/:applicationId`) shows everything that will be sent: the Job Posting, Eligibility per rule with supporting text, Match evidence, the tailored resume and cover letter (inline preview plus downloads) and every form answer with its source.
   Form answers panel (slice 5): heading `C-SAMPLE-14`, help `C-SAMPLE-15`. One row per planned answer, in form order: the question as the form asks it, the answer, and its source (same source labels as the Answers table). A sensitive value arrives redacted from the backend; its Answer cell shows `C-SAMPLE-16` with an `EyeOff` icon and no reveal control, because the page never has the value. A required question with no Approved Answer shows "No Approved Answer" in the Answer cell, styled `--destructive-text`, and `C-SAMPLE-8` stays above the action bar. No planned answers: `C-SAMPLE-17`. While the data is loading, three skeleton rows.
4. The Candidate selects "Approve and submit". The confirm dialog `C-CONFIRM-3` says the form goes to the employer now. On confirm the button reads "Submitting…" and the header status shows "Submitting". When the backend reports a result, the page shows one outcome from `C-SAMPLE-1` to `C-SAMPLE-5`. Under it, `C-SAMPLE-9` (counted) or `C-SAMPLE-10` (didn't count) says whether it counts toward the five, and the gate card's count updates. `C-SAMPLE-1` already names the count, so it gets no extra line.
5. If the fifth approval completes the requirements, the gate card shows `C-GATE-2` with the timestamp and "Turn on automatic submission" becomes active.
6. The Candidate selects "Turn on automatic submission" and confirms (`C-CONFIRM-4`). The card reads "Automatic submission is on" and so does Home's status card. From then on the pause is the only off switch.

Failure paths:
- Reject: "Reject" opens a dialog with a required reason. Empty reason shows `C-VAL-SAMPLE-1`. On submit the sample moves to the Rejected tab with its reason, nothing is submitted, the approved count stays the same and a toast shows `C-SAMPLE-7`.
- Approval sends nothing (slice 5, FE5-3): the backend answers `result: not_submitted` when no submission browser is available or automation is paused. The dialog closes, the action bar comes back, the sample stays on Awaiting review, and the alert `C-SAMPLE-13` shows above the action bar. The count doesn't change. The Candidate can approve again later; no extra confirm is needed beyond `C-CONFIRM-3`.
- Approval meets a violated Eligibility rule: `C-SAMPLE-3`. If the result doesn't name the rule, `C-SAMPLE-3a` (slice 5, FE5-7). Never fill `{rule}` with a generic word such as "Eligibility". Duplicate requisition: `C-SAMPLE-4`. Missing Approved Answer: the review page already warns with `C-SAMPLE-8` before approval, and after approval the outcome is `C-SAMPLE-5` and the Application appears in Blocked Applications.
- "Turn on automatic submission" with a requirement unmet: the button uses `aria-disabled="true"`, not `disabled`, so it stays focusable. Activating it shows `C-GATE-3` listing what is missing, focus moves to that message, and automatic submission stays off.
- Second approval of the same sample (double click, second tab, two requests at once): after the first success the action bar is replaced by the result. A second request that reaches the backend returns the existing result and shows `C-SAMPLE-6`. Nothing is submitted twice.

Which samples count (r3 Candidate decision, closes OQ-D2): an approved sample counts toward the five only if it reached Confirmed Submission or Uncertain Submission. One that ends ineligible, duplicate or blocked doesn't count. In the UI:
- The gate card's requirement row reads "5 samples approved" as before, and its count is the backend's count of counting samples. Under the progress bar, help `C-GATE-5` states the rule.
- The Approved tab lists every approved sample. A sample that didn't count shows the outline badge "Doesn't count" next to its status, and its row tooltip and detail repeat `C-SAMPLE-10`.
- `C-GATE-3` uses "approve 1 more sample Application" when one is missing and "approve {n} more sample Applications" otherwise. The number is how many counting samples are still missing, so 4 confirmed plus 3 blocked reads "approve 1 more sample Application".
- An Uncertain Submission sample counts as soon as it becomes one.
- Marking it not submitted takes it back out (r3, decision 2026-10-17, closes OQ-D19). In the UI:
  1. On the sample's `/uncertain` card, "Mark not submitted" opens `C-CONFIRM-8s`, not `C-CONFIRM-8`. The dialog says the count drops by one before the Candidate confirms.
  2. On confirm, the toast is `C-SAMPLE-11`, not `C-UNC-3`. The gate card's count and progress bar drop by one on the next poll.
  3. The sample stays on the Approved tab with the "Doesn't count" badge and the line `C-SAMPLE-12` on its row and review page. Its status badge is "Not submitted".
  4. If the gate had already passed, nothing changes: the Activation Gate passes once (AC 2.4), and automatic submission stays on. `C-SAMPLE-11` uses its "after the gate" form, which says so. If the gate hadn't passed, `C-GATE-3` counts the missing sample again.
  5. A sample marked "not submitted" before the gate passes gets no further attempt (prd.r4.md AC 2.6, OQ-D23). The assistant never sends it again on its own. `C-UNC-10` is the status line, and the Candidate can still apply on the employer site. After the gate passes, a sample marked not submitted follows the same rule: it stops counting and isn't retried, as `C-UNC-10` says.
⚠ CONTRACT GAP: sample approval needs a "submitting" state while the browser automation runs, then the final result (Confirmed Submission, Uncertain Submission, Blocked Application, excluded, duplicate). Severity: Nice-to-have. Without "submitting", the page polls until a final state appears.

#### F3. Discovery and pasted links (user story 3)

Happy path:
1. Discovery runs at 08:00 WAT without the Candidate, once the employer list is approved (F1 step 7a). Home's status card shows the last run time and "Next discovery: 08:00 WAT", or `C-SRC-8` while the list waits for approval.
2. To add a posting by hand, the Candidate pastes a link into "Add a job link" on Home or `/postings` and selects "Check link".
3. The field clears, a toast shows `C-LINK-1`, and the posting appears at the top of Job Postings with status "Checking". When evaluation finishes the row shows Eligibility, Match and status like any discovered posting.

Failure paths:
- Empty, not a URL, or not http(s): inline `C-VAL-LINK-1` or `C-VAL-LINK-2`. Nothing is created.
- The link resolves to a saved Job Posting: inline `C-LINK-2` with a link to it. No second posting is created.
- Today's cap is full: the posting is still evaluated. If it qualifies, it joins tomorrow's queue and shows `C-CAP-3` (r2 Candidate decision). There is no "skipped because of the cap" state.
- Global pause on, cost pause off (r3 Candidate decision, unchanged in r3 of this spec): the field stays enabled. The help line under it changes to `C-LINK-9` so the Candidate knows before pasting. "Check link" works as usual: the field clears, the posting appears with status "Checking", and the toast is `C-LINK-5` in place of `C-LINK-1`. When evaluation finishes:
  - Eligible with a strong core Match: the row and the posting detail show the info badge "Queued until you resume" and the line `C-LINK-8`. It stays on the Ranked tab. It joins the normal queue when the global pause ends, and then follows the cap, duplicate, same-company and closed-posting rules like any other queued posting.
  - Ineligible, weak Match, or unsupported Application System: the same result as when not paused (`C-SKIP-1` to `C-SKIP-4`). It is not queued.
  - Already saved: `C-LINK-2`, as when not paused.
- Cost pause on, with or without the global pause (decision 2026-10-17, closes OQ-D22). Checking Eligibility and Match is a paid Anthropic call, so it waits. A pasted link is saved and nothing else happens until the cost pause ends.
  1. The field stays enabled. Its help line is `C-LINK-9a`, which says links are saved and checked later.
  2. "Check link" stores the link: the field clears, the toast is `C-LINK-6` (cost pause only) or `C-LINK-7` (both pauses), and the posting appears at the top of Job Postings with the neutral badge "Waiting to be checked" (`Clock` icon, no spinner, because nothing is running) and the line `C-LINK-10` on the row and the posting detail. The detail page shows no Eligibility or Match panels yet, only `C-LINK-10` and the link. It isn't a skeleton, because skeletons promise content that's on its way.
  3. These postings sit on the All tab, not Ranked, because they have no rank yet. While one or more exist, the Ranked tab shows the info notice `C-LINK-11` above the table, with the link "See them" to the All tab filtered to them. Home's "Add a job link" card shows the same notice under its help line.
  4. Already saved: `C-LINK-2`, as when not paused. Recognising a stored URL isn't a check, so it still works during the cost pause.
  5. Not a URL: `C-VAL-LINK-1` or `C-VAL-LINK-2`, as when not paused.
  6. When the cost pause ends (00:00 WAT on the 1st, or a raise that leaves room), the backend checks each saved link. Its badge turns to "Checking", then it gets its result like any pasted link. If the global pause is still on, an eligible strong-Match posting shows "Queued until you resume" and `C-LINK-8`. If no pause is left, it joins the normal queue.
  7. If the global pause is also on and the Candidate ends only the global pause, saved links stay "Waiting to be checked" and their line switches to `C-LINK-10a`, which names only the cost pause.
- A posting that was checked and queued during a global pause, and is then also held by a cost pause that starts later: the badge stays "Queued until you resume" and its line is `C-LINK-8b` while both pauses are on, or `C-LINK-8a` when only the cost pause remains. When the cost pause clears and the global pause is still on, the line switches to `C-LINK-8`.
- The "Queued until you resume" badge outranks "Queued for tomorrow": while a pause is on, a posting shows only the pause badge. Once the pause ends, if today's cap is full, it shows "Queued for tomorrow" and `C-CAP-3`.
- r1's `C-LINK-3` and `C-LINK-4` are removed.

Why "Waiting to be checked" is its own state, not "Queued until you resume": a queued posting already passed Eligibility and Match. A saved link hasn't been looked at, so it can still turn out ineligible, a weak Match or a duplicate requisition. Calling it queued would promise a submission the assistant can't promise yet.

⚠ CONTRACT GAP: a posting needs a status for "queued, held by a pause" and which pause holds it (global, cost, or both), so the UI can pick `C-LINK-8`, `C-LINK-8a` or `C-LINK-8b`, and a status for "saved, not checked, waiting for the cost pause" (r3). The paste response needs the current pause state so the toast can pick `C-LINK-5` to `C-LINK-7`. Severity: Nice-to-have. Without which-pause, the UI derives it from the automation state it already polls.
`OPEN[gherkin]` (r3): Gherkin r4 (`discovery.feature`, header note) asserts the status "Checking" for a link saved during the cost pause, from the r2 default. This spec shows "Waiting to be checked" for that state and keeps "Checking" for the moment a check is actually running. The cost-pause scenarios need the new badge and the `C-LINK-6`, `C-LINK-7`, `C-LINK-10` text.
⚠ CONTRACT GAP: Home's "last discovery run" time is not in the PRD. Severity: Nice-to-have. Omit the line if the contract lacks it.

#### F4. Job Postings, Eligibility and Match (user story 4)

1. `/postings` opens on the "Ranked" tab: eligible postings with a strong core Match, ordered by Role Preference (senior frontend and hands-on technical lead first, then fullstack and product engineering).
2. Each row shows rank, role, company, role family, an Eligibility summary (Unverified labels or "All rules met"), Match coverage, Application System and status.
3. The posting detail (`/postings/:postingId`) shows the Eligibility panel, the Match panel, employment type and the posting text. The Eligibility panel has one row per rule (location, sponsorship, pay, hours, industry) with a result badge and the supporting posting text as a quote. For pay it also shows the normalized monthly gross maximum, for example "Normalized: USD 2,000.27 per month gross". The Match panel lists each core responsibility, mandatory prerequisite and nice-to-have skill with the covering Career Profile fact, or "Not covered". Under the verdict badge it shows the coverage line `C-MATCH-2`, the reason line for a weak verdict (`C-MATCH-3`, `C-MATCH-4` or `C-MATCH-5`), and the rule `C-MATCH-1` in muted 12px text, so the Candidate can judge the threshold during the sample review.
4. Other tabs: "Skipped and excluded" (each row shows its reason from `C-SKIP-*`) and "All".
4a. Cap carry-over (r2 Candidate decision). When today's 5 automatic submissions are used, eligible strong-Match postings that didn't get a slot stay on the Ranked tab with the badge "Queued for tomorrow" and the detail line `C-CAP-3`. The Ranked tab shows `C-CAP-9` above the table while any are queued. Tomorrow they are re-ranked with that day's new postings, so a queued posting can be queued again. Its rank number shows today's order, not a promise for tomorrow. A queued posting that closes leaves the queue and moves to "Skipped and excluded" with `C-SKIP-7`.
4b. Pause hold (r2, r3). A posting pasted during the global pause shows "Queued until you resume" and `C-LINK-8`, `C-LINK-8a` or `C-LINK-8b` on the Ranked tab and its detail page (see F3). A link pasted during the cost pause shows "Waiting to be checked" and `C-LINK-10` or `C-LINK-10a` on the All tab, with `C-LINK-11` above the Ranked table. Neither is counted in `C-CAP-8` or `C-CAP-9`, which count only postings waiting for tomorrow's cap.
4c. Declined same-company postings (r2). A posting whose same-company review was declined moves to "Skipped and excluded" with the outline badge "Declined" and `C-SKIP-8`. If discovery or a pasted link finds it again, it stays there with the same badge and line. It never returns to Ranked and is never held for review again.
5. A posting on an unsupported Application System shows `C-SKIP-3` and a "Prepare as Manual Application" button. It generates Tailored Documents and creates an Application with status "Prepared for you". The Candidate downloads the documents, applies on the employer site, then selects "Mark completed manually".

Failure path: a posting not yet evaluated shows skeleton rows in both panels and the status "Checking".

Sponsorship on remote postings (r2 Candidate decision, resolves Gherkin OQ-G2 and OQ-D3): sponsorship doesn't apply to a remote-from-Nigeria posting. Its Sponsorship row shows the neutral "Not applicable" badge and the line `C-ELIG-1` in place of a posting quote. It never shows "Unverified: sponsorship" and never counts as met or violated. A posting that requires moving is treated as relocation, so its Sponsorship row shows Met, Unverified or Violated as before.
Strong core Match rule (r4, prd.r4.md AC 4.11 and 4.12, closes OQ-G5 and OQ-D6): at least 70% of the posting's core responsibilities backed by a Career Profile fact, and no unmet mandatory requirement. The backend decides; the UI shows its verdict and never computes it. The threshold is a backend setting that can change during the sample review, so `C-MATCH-1` and `C-MATCH-4` print the threshold the backend reports, 70 by default. The coverage percent in `C-MATCH-2` is rounded down, so 69.9% shows as 69% and never looks like a pass.
- Strong: badge "Strong core Match", `C-MATCH-2`, `C-MATCH-1`.
- Weak because a mandatory requirement is unmet: badge "Weak core Match", `C-MATCH-3` naming the first unmet requirement (the Mandatory prerequisites group lists all of them), `C-MATCH-2`, `C-MATCH-1`. Skip reason `C-SKIP-2`. This reason wins when coverage is also low.
- Weak because coverage is below the threshold: badge "Weak core Match", `C-MATCH-4`, `C-MATCH-1`. Skip reason `C-SKIP-4`.
- No identifiable core responsibilities: badge "Weak core Match", `C-MATCH-5`, `C-MATCH-1`. The Core responsibilities group shows "None found in the posting." in place of rows. Skip reason `C-SKIP-4a`.
⚠ CONTRACT GAP (r4): the Match result needs the covered and total counts, the threshold in force, and which weak reason applies (unmet mandatory requirement, coverage below threshold, no core responsibilities). Severity: Nice-to-have. Without the reason the UI shows `C-MATCH-2` and `C-MATCH-1` only.
⚠ CONTRACT GAP: "Prepare as Manual Application" creates an Application in a state the glossary doesn't name (documents ready, not yet applied). This spec labels it "Prepared for you". Severity: Nice-to-have.
⚠ CONTRACT GAP: the normalized monthly gross maximum appears in Gherkin (eligibility.feature, pay outlines) but not in the PRD's dashboard list. Severity: Nice-to-have.

#### F5. Tailored Documents (user story 5)

1. Every Application detail and sample review has a "Documents" section with tabs "Resume" and "Cover letter". Each tab shows an inline PDF preview and two buttons, "Download PDF" and "Download DOCX".
2. The cover letter tab shows `C-DOC-1` if it was uploaded, or `C-DOC-2` if the form had no cover letter field.
3. `/documents` lists every Application's documents in one table.

Generation (slice 4, FE4 gaps, contract v1.5.0):
4. A ranked posting's detail page shows "Prepare documents" (`C-DOC-11`). It creates the Application in state `prepared` and opens its detail page. The status badge reads "Prepared for you" (`C-DOC-5`) and the Documents section shows `C-DOC-12` with the primary button "Generate documents" (`C-DOC-13`). Each empty tab shows `C-DOC-15`.
5. "Generate documents" starts generation. The badge turns to "Generating" (`C-DOC-6`) and the Documents section shows the polite status line `C-DOC-14`. The page polls every 5 s (Interaction patterns, Real-time updates).
6. On success the state is `documents_ready`. The badge stays "Prepared for you" and both tabs show their preview and downloads.
7. No name in Contact details: generation is refused (`409 contact_details_missing`) and nothing is sent to Anthropic. The Documents section shows `C-DOC-30` inline with the link "Add contact details" (`C-DOC-31`) to `/settings#contact`.
8. Generation failed (`documents_failed`): badge "Not generated" (`C-DOC-8`), and a destructive alert in the Documents section with the copy for `failure` (`C-DOC-20` to `C-DOC-29`) and the button "Generate again" (`C-DOC-13`), except where the copy names a different action.
9. The PDF preview can't load: the preview area shows `C-DOC-16` with "Try again". The downloads stay available.
10. Contact details (`/settings#contact`, slice 4): heading, help and fields `C-SET-3` to `C-SET-6`, errors `C-VAL-SET-3` to `C-VAL-SET-5`. The name and lines head every document and are never sent to Anthropic.

Failure path: validation blocked a document (`documents_blocked`). The badge reads "Document blocked" (`C-DOC-7`). The Application detail shows the destructive alert `C-DOC-3` and offers no download for the blocked document. Its tab shows `C-DOC-15`.

⚠ CONTRACT GAP (slice 4): the storage failure and the restart interruption need their own `failure` values. F-QA4-01 asks for a storage value in contract v1.5.1, and F-QA4-02 asks for a retryable value after a restart; neither name is published yet. This spec uses `storage_error` and `interrupted` (`C-DOC-28`, `C-DOC-29`). If the backend picks other names, map them to the same copy. Severity: Nice-to-have. Until then a storage failure shows `C-DOC-22`, which wrongly blames Anthropic.

⚠ CONTRACT GAP: `C-DOC-3` quotes the unsourced claim if the backend returns it. Severity: Nice-to-have. Without it the alert omits the quote.

#### F6. Submission, the cap, and what needs you (user story 6)

Home is the triage point.
1. Home shows "Today: 3 of 5 automatic submissions" with a progress bar and the "Needs you" list: Samples awaiting review (only before the gate passes), Blocked Applications, Uncertain Submissions. r4 removes the Unmatched Messages row. A zero count shows "None" in muted text and the row stays, so the layout doesn't jump.
2. Blocked Applications (`/blocked`): one card per Application with the reason badge, the detail line and the actions for that reason.
   - Missing Approved Answer: the card quotes the question exactly as the form asked it. "Add Approved Answer" opens the Approved Answer sheet pre-filled with that question as a Custom question. After saving, the card shows `C-BLOCK-9` and leaves the list when the backend picks it up.
     Manual path on every Missing Approved Answer card (slice 5, FE5-4, confirmed). Rule: each card offers "Mark completed manually" (`C-CONFIRM-5`) plus "Open employer form", "Download resume" and "Download cover letter" as secondary actions. The primary action depends on the detail line. `C-BLOCK-1` (a plain question) gets "Add Approved Answer", pre-filled as a Custom question. `C-BLOCK-1a` (sensitive) gets "Add Approved Answer" that opens the Sensitive section of `/answers`, not a Custom question. `C-BLOCK-1b` (current salary) and `C-BLOCK-1c` (gross-salary policy) get "Add Approved Answer" that opens the Salary section of `/answers`. The Candidate may not want to give a sensitive or salary answer at all, so the manual path is always there and never hidden behind the answer action.
   - Login, email verification, CAPTCHA, assessment: "Open employer form" (new tab), "Download resume", "Download cover letter", "Mark completed manually".
   - Same-company review: the card names the other active Application at that company, with a link (`C-BLOCK-6`). Actions: "Approve submission" (primary, `C-CONFIRM-6`), "Decline posting" (outline, `C-CONFIRM-19`) and "Mark completed manually". Decline flow (r3 Candidate decisions, including the two confirmed from Gherkin):
     1. "Decline posting" opens the alert-dialog `C-CONFIRM-19`. It holds one required textarea, labelled "Why are you declining it?", with help "Saved with the posting so you can see it later." Initial focus goes to the textarea, not to "Cancel", because the dialog can't be confirmed without typing.
     2. "Decline posting" in the dialog with an empty or whitespace-only reason shows `C-VAL-DECLINE-1` under the field and keeps the dialog open. The reason allows up to 500 characters; past that, `C-VAL-DECLINE-2`.
     3. On confirm the button reads "Declining…". On success the dialog closes, the card fades out of Blocked Applications, and the toast `C-BLOCK-11` shows. Nothing is submitted, today's count doesn't change, and the posting doesn't go back to the queue.
     4. Afterwards the posting sits in Job Postings under "Skipped and excluded" with the badge "Declined" and `C-SKIP-8`, and the posting detail shows `C-BLOCK-13` with the stored reason. If discovery or a pasted link finds it again, it stays declined with the first reason. It can't be approved later; no approve control is shown on a declined posting.
     5. Failures: network or server error, toast `C-ERR-2` with the action "decline this posting" (`C-BLOCK-12c`), dialog stays open with the reason. If the posting was already declined elsewhere, the backend keeps the first reason, the dialog closes and the toast is `C-BLOCK-12a`. If it was already approved elsewhere, the dialog closes and the toast is `C-BLOCK-12b`. An approve request that reaches a declined posting (second tab, stale page) is refused with `C-BLOCK-12d`.
     The daily summary doesn't list a declined posting. The Candidate made that call in the dashboard, and E3 reports what the assistant skipped.
   - Declaration, personal data request: "Open employer form", downloads, "Mark completed manually". No "Add Approved Answer" for personal data, because the assistant should not fill it.
   - Automation couldn't complete the form (seventh reason, r2 Candidate decision, ADR 0008): the assistant stopped before the submit click, so nothing reached the employer. The card shows the reason badge, one sub-reason detail line from `C-BLOCK-10a` to `C-BLOCK-10d`, and `C-BLOCK-10`. Actions are the Manual Application path: "Open employer form" (new tab), "Download resume", "Download cover letter", "Mark completed manually". There is no "Try again" and no route back to automatic submission, because a retry could fail the same way and spend money each time. Sub-reasons:
     - Budget used up (`C-BLOCK-10a`): the form agent hit its step, token, time or cost limit.
     - Redirected off the employer's site (`C-BLOCK-10b`): the page moved to another origin.
     - A submit attempt was stopped (`C-BLOCK-10c`): the submit guard cancelled a submit the backend didn't start.
     - A field value didn't match (`C-BLOCK-10d`): fill verification found a value the backend didn't write.
   A required field with no Approved Answer is not this reason. It stays "Missing Approved Answer" (`C-BLOCK-1`), as ADR 0008 states.
   The UI offers no action that returns a seventh-reason Application to automatic submission. If such a request still reaches the backend (stale tab, a client older than this spec, a crafted call), the backend refuses it and the Application stays a Blocked Application. Where the dashboard made the request, it shows the inline refusal `C-BLOCK-14` on the card, next to the actions, per the rule that refusals stay inline (Interaction patterns, Errors).
3. "Mark completed manually" confirms with `C-CONFIRM-5`. The Application becomes a Manual Application, leaves the list, and today's count does not change.
4. Uncertain Submissions (`/uncertain`): one card per Application with the submission time, `C-UNC-1`, a link to the employer site and two actions, "Mark confirmed" (`C-CONFIRM-7`) and "Mark not submitted" (`C-CONFIRM-8`).
4a. "Mark not submitted" (r3 Candidate decisions, including the one confirmed from Gherkin):
   1. `C-CONFIRM-8` says the Application goes back to the automatic queue for one fresh attempt, and that the attempt still obeys the cap, duplicate, same-company, closed-posting and pause rules. The confirm button is "Mark not submitted" in the default (not destructive) variant, because it starts automation rather than deleting anything.
   2. On confirm the card leaves the list and the toast `C-UNC-3` shows. The Application's status becomes "Queued again" (info badge, `RotateCcw` icon) with the line `C-UNC-6` on its detail page and in history. It doesn't count toward any day until the fresh attempt is submitted, and then counts toward the WAT day it's submitted.
   3. The fresh attempt is an ordinary queued item. If the cap is full it shows "Queued for tomorrow" and `C-CAP-3`. If a pause holds it, "Queued until you resume" and `C-LINK-8`, `C-LINK-8a` or `C-LINK-8b`. If the requisition is now an existing application or another Application exists, it ends "Not submitted" with `C-SKIP-5`. If the company now has another active Application, it becomes a same-company review (`C-BLOCK-6`). If the posting closed, it ends "Not submitted" with `C-SKIP-7`. A new block (missing Approved Answer, login, and so on) makes it a Blocked Application with the usual E2 email.
   4. If the fresh attempt gets a confirmation, it becomes a Confirmed Submission and E1 goes out as usual.
   5. If the fresh attempt again gets no confirmation, it becomes an Uncertain Submission and returns to this list. Its card shows `C-UNC-8` in place of `C-UNC-1` (or after `C-UNC-5` for a CAPTCHA after submit), and "Mark not submitted" opens `C-CONFIRM-8a`, not `C-CONFIRM-8`. Marking it then ends it for good: the status is "Not submitted" with `C-UNC-9`, the toast is `C-UNC-3a`, and the assistant never tries it again. The Candidate can still apply on the employer site by hand.
   6. A confirmation that arrived before the mark wins (Gherkin "A confirmation that arrived first wins"). The dialog closes, nothing is queued, and the toast is `C-UNC-4` with the status "Confirmed Submission".
    7. Marking the same Uncertain Submission twice (double click, two tabs) queues one fresh attempt. The second request shows `C-UNC-4` with the status "Queued again".
    8. An Uncertain Submission that came from an approved Activation Gate sample follows F2 instead (r3): dialog `C-CONFIRM-8s`, toast `C-SAMPLE-11`, status line `C-UNC-10`. Its card carries the plain-text label "Sample" next to the role so the Candidate knows which dialog to expect.

⚠ CONTRACT GAP: the Application needs to say whether it is on its fresh attempt, so the UI can show `C-UNC-8` and `C-CONFIRM-8a` rather than `C-UNC-1` and `C-CONFIRM-8`, and it needs a "queued again" status and a final "not submitted" status. Severity: Nice-to-have for rendering, since the screen still renders. But without the fresh-attempt flag a second uncertain result would show the first-attempt copy and wrongly promise another attempt, so the Backend Engineer should add it before frontend work on this card.
5. CAPTCHA after the submit click (r2 Candidate decision, resolves architecture OQ-A2): a CAPTCHA that shows up only after the backend's submit click is an Uncertain Submission, not a Blocked Application, because the click is already recorded. The card and the Evidence card show the warning badge "CAPTCHA after submit" next to the status and use `C-UNC-5` in place of `C-UNC-1`. Actions are the same: "Open employer page", "Mark confirmed", "Mark not submitted". It doesn't count toward the cap until resolved. A sample that ends this way shows `C-SAMPLE-2a`. The daily summary lists it under "Uncertain Submissions" with the E3 variant line.

Failure paths:
- Network or server failure: toast `C-ERR-2`, the card stays.
- Already resolved elsewhere (marked in another tab while the dialog was open): the backend's state wins, the card leaves, toast `C-UNC-4`. If the response is a `409` that doesn't carry the current status, the toast is `C-UNC-4a` (slice 5, FE5-5) and the page refetches; never guess the status.
- Marking the same Blocked Application completed twice: the backend returns the existing Manual Application and the UI shows one success toast.

Cap carry-over (r2 Candidate decision, resolves Gherkin OQ-G3 and OQ-D4): a posting refused by the cap joins the next WAT day's queue. Home's Today's cap card shows `C-CAP-8` once the cap is reached and at least one posting is queued; the line links to the Ranked tab. r0's `C-CAP-4` ("Skipped") is removed.
⚠ CONTRACT GAP: Home and Job Postings need a "queued for tomorrow" posting status and a count of queued postings. Severity: Nice-to-have. Without the count, Home omits `C-CAP-8` and the Ranked tab still shows each badge.
⚠ CONTRACT GAP: the seventh reason needs a sub-reason value (budget, redirect, submit attempt, value mismatch), plus the redirect host and the mismatched field's label when known. Severity: Nice-to-have. Without a sub-reason the card shows the reason label and `C-BLOCK-10` only. Without the host or label, `C-BLOCK-10b` and `C-BLOCK-10d` use their fallback forms.
⚠ CONTRACT GAP: the "CAPTCHA after submit" note on an Uncertain Submission's evidence needs a named field. `architecture.r1.md` journey 2 step 10 records the note but doesn't name it. Severity: Nice-to-have. Without it the card uses `C-UNC-1`.
"Mark not submitted" is answered by r3 (closes OQ-D10). See step 4a.
⚠ CONTRACT GAP: same-company decline needs an operation with a required reason, a "declined" posting state with the stored reason and decline date, and distinct refusals for "already declined" and "already approved". Severity: Nice-to-have for design, required before frontend work.
Blocked reasons (r4, resolved): `prd.r4.md` AC 7.2 lists the nine reasons this spec uses: missing Approved Answer, login, email verification, CAPTCHA, assessment, same-company review, declaration (`C-BLOCK-7`), personal data request (`C-BLOCK-8`), and automation couldn't complete the form. Unapproved current salary, gross salary outside policy and an unanswered sensitive question show as "Missing Approved Answer" with a detail line (`C-BLOCK-1a` to `C-BLOCK-1c`). The Backend Engineer still names the reason codes (OQ-D13).
📌 POST-LAUNCH: automated account creation (prd.r4.md Future backlog, OQ-D16). The assistant never creates an account, so a "Create an account" step shows as the "login" reason.

#### F7. Email notifications (user story 7)

1. Each Confirmed Submission sends one email (E1). Its links open `/applications/:id#resume`, `#cover-letter` and `#answers`, all behind sign-in.
2. Each Blocked Application sends one email (E2) that states the reason and links to `/applications/:id`.
3. One daily summary per WAT day (E3), after that day's discovery and submissions finish.
4. A cost ceiling pause sends one email (E4). It wasn't in the requested list, but `cost-ceiling.feature` requires it.
5. Sender (r4, prd.r4.md AC 7.5 to 7.7): every email goes from the Candidate's own Gmail account to the Candidate's notification address, over Gmail SMTP signed in with an app password. The address and app password live only in the server environment. The dashboard never shows, asks for or stores them.
6. Send failure (r4). When the latest notification couldn't be sent (SMTP sign-in or send failed), Home shows the warning alert `C-NOTIFY-1` under the Automation status card, with the link "See what wasn't sent", which opens the Application or list the email was about. It shows only the latest failure, never a list. It goes away once a later notification sends. A failed send never resubmits or changes an Application (prd.r4.md AC 6.17, 7.7), and the alert says so, so the Candidate doesn't think something was sent twice.
⚠ CONTRACT GAP (r4): the dashboard needs the latest notification failure: time, email type (Confirmed Submission, Blocked Application, daily summary, cost pause), and the Application or list it was about, cleared when a later send succeeds. Severity: Nice-to-have. Without it the alert never shows.

Failure path: a link opened without a session goes through sign-in, then to the target. A link to an Application whose detailed records were deleted shows the minimal record view and `C-DATA-6`.

#### F8. Outcomes (user story 8, r4: manual only)

The MVP reads no mail (Candidate decision r4, 2026-10-18). Every Outcome is recorded by hand on the Application detail page, with "Record Outcome" and "Edit" in F9. There is no `/unmatched` page, no Gmail connection and no Outcome from email. The r3 flow, its screens and its copy are kept in "Post-MVP appendix: Gmail Outcome tracking" at the end of this section so they can be restored.

#### F9. Application history and manual Outcomes (user story 9)

1. `/applications`: a table of all Applications with filter tabs (All, Confirmed Submission, Uncertain Submission, Blocked Application, Manual Application, Queued again, Not submitted), a search field (company, role, requisition ID) and pagination at 25 rows per page. r2: "Queued again" holds Applications the Candidate marked not submitted that are waiting for their fresh attempt (`C-UNC-6`). "Not submitted" now holds only Applications that will never be sent automatically: a fresh attempt marked not submitted a second time (`C-UNC-9`), or a fresh attempt that ended as a duplicate or closed posting.
2. Columns: role and company, requisition ID, submitted (WAT), how it was sent (Automatic, Approved sample, Manual), status, latest Outcome.
3. The detail page (`/applications/:applicationId`) shows status and evidence, Eligibility per rule with supporting text, Unverified labels, Match evidence, employment type, Tailored Documents, answers used and Outcomes. Its header adds "Career Profile version {n}", linking to that version read-only on `/profile`. A later profile edit never changes this number.
4. "Record Outcome" opens a dialog with a required type select. Each Outcome has "Edit" to change its type. These two controls are the only way to add or change an Outcome in the MVP (r4). Each Outcome row shows its type badge, date and "Recorded by you". It shows no email sender or excerpt, because MVP Outcomes don't come from email. The list updates as soon as the save succeeds.

Failure path: save fails, toast `C-ERR-2`, the dialog stays open with its values.


#### F10. Controls, cost, data and safety (user story 10)

Global pause:
1. "Pause automation" in the header pauses at once without confirmation, because pausing is safe and reversible. Toast `C-PAUSE-1`. Banner `C-PAUSE-2` on every page.
2. "Resume automation" confirms with `C-CONFIRM-10`, because resuming restarts submissions. On confirm the banner goes and toast `C-PAUSE-3` shows. The Activation Gate is not asked for again.

Cost:
1. Home and `/settings#cost` show "USD 23.40 of USD 50.00 this month" with a progress bar and a breakdown by hosting, AI, browser, discovery and email.
2. When the backend pauses paid automation, banner `C-COST-1` shows on every page and Home's status card reads "Paused for cost".

Cost pause (r2 Candidate decision, resolves Gherkin OQ-G4 and OQ-D5). The cost pause is its own state, separate from the global pause:
- It is set only by the backend, never by the header control. "Pause automation" and "Resume automation" don't touch it, and resuming the global pause doesn't clear it. Both banners can show at once, global pause first.
- `C-COST-1` names the auto-resume date (00:00 WAT on the 1st of next month) and has two actions: "Raise this month's ceiling" and "See spend". Home's status card reads "Paused for cost" with `C-COST-4`.
- On the 1st at 00:00 WAT the backend clears the cost pause. The banner disappears on the next poll and Home's status card returns to its normal state. No toast; E3 that day carries the status line `C-COST-6`.
- `/settings#cost` adds a "This month's ceiling" row under the spend breakdown: "USD {ceiling} this month" plus `C-COST-5`, and a "Raise this month's ceiling" button. The button is shown at any time, not only while paused, so the Candidate can raise it ahead of a busy week.

Raise this month's ceiling:
1. "Raise this month's ceiling" (banner or Settings) opens a dialog titled "Raise this month's ceiling". It shows "Spent this month: USD {spent}" and "Current ceiling: USD {ceiling}", one required number field "New ceiling for {month}" (USD, 2 decimal places, prefilled empty), and help `C-COST-7`, which names the USD 100.00 limit.
2. "Continue" validates the field, first match wins: `C-VAL-COST-1` (empty), `C-VAL-COST-2` (not an amount), `C-VAL-COST-4` (above USD 100.00), `C-VAL-COST-5` (at or below this month's spend, shown only when spend is already above the current ceiling), `C-VAL-COST-3` (at or below the current ceiling). Valid input opens the alert-dialog `C-CONFIRM-18`. The client checks the same rules for speed; the backend's refusal is the source of truth and shows the same strings.
   - Why two "too low" messages: a new ceiling must be above both the current ceiling and this month's spend. Spend is normally at or under the ceiling, so `C-VAL-COST-3` alone covers it (Gherkin: ceiling USD 80.00, spend USD 70.00, entry 65.00 gets `C-VAL-COST-3`). Spend can sit above the ceiling after reconciliation with provider billing (Gherkin: ceiling USD 50.00, reconciled spend USD 52.40). Then an entry between the two, such as 51.00, passes `C-VAL-COST-3` but would leave no room at all, so `C-VAL-COST-5` names the spend figure. When spend is above the ceiling, `C-VAL-COST-5` covers every entry at or below spend, including entries at or below the ceiling.
   - When no raise is possible (this month's ceiling is already USD 100.00, or spend has reached USD 100.00), the dialog replaces the field and "Continue" with `C-COST-9` and one "Close" button. The Settings and banner buttons stay visible so the Candidate can read why.
3. On confirm the button reads "Saving…". On success: toast `C-COST-8`. If the cost pause was on and the new ceiling leaves room for the next paid action, the backend clears it and the banner goes on the next poll. If not, the banner stays and its text updates to the new ceiling.
4. The raised ceiling applies to the current calendar month only. On the 1st it returns to USD 50.00, and the Settings row says so (`C-COST-5`). The dialog has no month picker; the month in "New ceiling for {month}" is always the current WAT month. A crafted request for another month is refused by the backend and has no UI copy.
5. A Candidate can raise more than once in a month, each time to a higher value, up to USD 100.00.
Failure: save fails, toast `C-ERR-2`, the dialog stays open with its value.

Every other place that prints "USD 50.00" as the ceiling (`C-COST-2`, `C-COST-3`, Spend card, E3 "Spend" line, spend progress bar label) prints the current month's ceiling instead: USD 50.00 by default, or the raised value.

⚠ CONTRACT GAP: the dashboard needs the current month's ceiling, the cost-pause state, this month's spend including reconciliation, and an operation to raise the ceiling, with distinct validation errors for "above USD 100.00", "not above the current ceiling" and "not above this month's spend". The r2 and r3 decisions imply all of them. Severity: Nice-to-have for design, required before frontend work.
Upper limit (r3 Candidate decision, closes OQ-D17): a raised ceiling is at most USD 100.00, for the current month only. The field accepts up to 100.00; `C-VAL-COST-4` names the limit.

Retention and deletion (r4: manual only; the automatic 12-month expiry is post-MVP):
1. The Application detail's overflow menu has "Delete detailed records". Confirm `C-CONFIRM-11`. The page then shows the minimal record view with `C-DATA-3`.
2. Bulk: row checkboxes in `/applications`, plus "Select all on this page", reveal a toolbar with "Delete detailed records (3)". Confirm `C-CONFIRM-12`.
3. `/privacy#records` lists minimal requisition records with "Clear" per row. Confirm `C-CONFIRM-13`.

Untrusted content: posting text renders as plain text nodes, never as HTML. URLs inside it are shown as text, not links. It sits inside a quote block labelled "From the job posting" so the Candidate can tell employer text from assistant text.

#### Open items

| ID | Owner | Question | Blocking? | Design default |
|---|---|---|---|---|
| OQ-D1 | architect | Sign-in method (Gherkin OQ-G7) | Resolved | Google only, limited to the Candidate's account (ADR 0007). F0 |
| OQ-D2 | product-manager | Does an approved sample that ends excluded, duplicate or blocked count toward five? | Resolved | No. Only Confirmed or Uncertain Submission counts (r3). F2, `C-GATE-3`, `C-GATE-5`, `C-SAMPLE-9`, `C-SAMPLE-10` |
| OQ-D3 | product-manager | Sponsorship result for remote postings (OQ-G2) | Resolved | "Not applicable" for remote-from-Nigeria postings (r2). F4 |
| OQ-D4 | product-manager | Cap-refused posting waits or is skipped (OQ-G3) | Resolved | Queued for the next WAT day, re-ranked, dropped only if closed (r2). F3, F4, F6 |
| OQ-D5 | product-manager | Cost pause: how it resumes and whether it is the global pause (OQ-G4) | Resolved | Separate state; auto-resume on the 1st; "Raise this month's ceiling" (r2). F10 |
| OQ-D6 | product-manager | Strong core Match threshold (OQ-G5) | Resolved | At least 70% of core responsibilities backed by a fact and no unmet mandatory requirement; tunable in the backend during the sample review (prd.r4.md AC 4.11, 4.12). F4, `C-MATCH-1` to `C-MATCH-5`, `C-SKIP-4a` |
| OQ-D7 | product-manager | CSV import for existing applications (OQ-G6) | Resolved | One at a time; CSV deferred (r2). F1 |
| OQ-D8 | product-manager | Can the Candidate edit draft facts, replace the resume, or revise an approved Career Profile? | Resolved | The first draft is approved as drafted; edits create version 2; the resume can't be replaced (prd.r4.md AC 1.4, Candidate decision OQ-D8). F1 step 3a |
| OQ-D9 | product-manager | Pasted links while paused | Resolved | Checked and queued, submitted after the pause that holds them ends (r3). F3, `C-LINK-5` to `C-LINK-9`. `C-LINK-3`, `C-LINK-4` removed |
| OQ-D10 | product-manager | Next step after "Mark not submitted" | Resolved | Back to the automatic queue for one fresh attempt under every rule; a second uncertain result is final (r3). F6 step 4a, `C-CONFIRM-8`, `C-CONFIRM-8a`, `C-UNC-3`, `C-UNC-3a`, `C-UNC-6`, `C-UNC-8`, `C-UNC-9` |
| OQ-D11 | product-manager | Same-company review: can the Candidate decline? | Resolved | Yes, with a required reason; stays declined if found again; can't be approved later; first reason kept (r3). F6, `C-CONFIRM-19`, `C-VAL-DECLINE-1`, `C-VAL-DECLINE-2`, `C-BLOCK-11` to `C-BLOCK-13`, `C-SKIP-8` |
| OQ-D12 | product-manager | Replace the approved AI provider, disconnect Gmail, edit or delete existing applications | Resolved | No editing or deleting of Applications or existing applications in the MVP; disconnecting Gmail doesn't apply because the MVP never connects it; the AI provider is fixed to Anthropic (prd.r4.md AC 1.7, 6.16). Not offered |
| OQ-D13 | backend-engineer | Reason codes for the nine Blocked reasons in prd.r4.md AC 7.2, and sub-reason codes for "automation couldn't complete the form" | No | Mapping in F6 |
| OQ-D14 | product-manager | Custom-question Approved Answers (free question text) | Resolved | Included (prd.r4.md AC 1.3, 6.15) |
| OQ-D15 | product-manager | Editing Outcomes that came from email | Resolved | Any Outcome is editable and keeps its excerpt (prd.r4.md AC 8.2). In the MVP every Outcome is manual. F9 |
| OQ-D16 | product-manager | Account creation approval flow | Resolved | Account creation stays manual and shows as the "login" reason; automation is in the Future backlog (prd.r4.md AC 6.12) |
| OQ-D17 | product-manager | Upper limit on a raised monthly ceiling | Resolved | USD 100.00, current month only (r3). F10, `C-VAL-COST-4`, `C-VAL-COST-5`, `C-COST-7`, `C-COST-9` |
| OQ-D18 | product-manager | Can a Blocked Application with "Automation couldn't complete the form" go back to automatic submission? | Resolved | No. Manual Application path only. Gherkin "A request cannot return a seventh-reason Blocked Application to automatic submission" confirms; refusal copy `C-BLOCK-14`. F6 |
| OQ-D19 | product-manager | An approved sample that became an Uncertain Submission counts toward the five. If the Candidate later marks it not submitted, does it still count? | Resolved | No, it stops counting (decision 2026-10-17). F2, `C-CONFIRM-8s`, `C-SAMPLE-11`, `C-SAMPLE-12`, `C-UNC-10` |
| OQ-D20 | designer | Sign-out | Resolved | Kept, by Candidate choice. F0, `C-AUTH-OUT`, `C-AUTH-OUT-ERR`. No longer 📌 POST-LAUNCH |
| OQ-D22 | product-manager | During the cost pause, is a pasted link's Eligibility and Match check (a paid Anthropic call) run now or after the pause? | Resolved | After the pause: saved now, checked when the cost pause ends (decision 2026-10-17). F3, "Waiting to be checked", `C-LINK-6`, `C-LINK-7`, `C-LINK-9a`, `C-LINK-10`, `C-LINK-10a`, `C-LINK-11`, E4 |
| OQ-D23 | product-manager | A sample marked not submitted before the gate passes: does its Application get a fresh attempt, and when? | Resolved | No further attempt (prd.r4.md AC 2.6). `C-UNC-10` promises none. F2 |
| OQ-D24 | designer | Storage-failure copy (QA-O3, frontend rerun report) | Resolved | Contract message adopted as `C-PROFILE-10`, plus `C-PROFILE-10a`. F1 |
| OQ-D25 | product-manager | Resume limits and whether the message names the reason (QA-O5) | Resolved | 20 PDF pages, 60,000 characters, DOCX limits; each refusal named (decision 2026-10-18). F1, `C-PROFILE-4` to `C-PROFILE-4d`. Needs the reason in the contract (gap in F1) |
| OQ-D26 | designer | Visible state for a fact or heading whose text its quote doesn't support, and the dropped-facts message (CR2-02) | Resolved | No visible state: the backend drops such items before the draft is shown and counts them (decision 2026-10-18). `C-PROFILE-23` names both reasons. F1 step 3c. Count coverage is a contract gap in F1 |
| OQ-D29 | backend-engineer | When a section heading is dropped, are its facts dropped too, and are they counted in the dropped total? | No | Copy says "fact(s) or heading(s)" and fits either answer. F1 step 3c |
| OQ-D27 | gherkin | Gherkin r4 asserts status "Checking" for a link saved during the cost pause, and asserts no message for a sample that stops counting | No | Align to "Waiting to be checked", `C-LINK-6`, `C-LINK-7`, `C-LINK-10`, and to `C-SAMPLE-11`. Not edited here: another agent owns `gherkin/` |
| OQ-D28 | designer | Slice 2 frontend OPEN[designer] items FE-1 to FE-13 | Resolved | See "Slice 2 copy gaps" below |
| OQ-D30 | designer | QA-2B-04: `C-CONFIRM-17` has no body for discarding version 1, and the single body would read "Version 0 stays in use" | Resolved | Version 1 body added to `C-CONFIRM-17` (r4) |
| OQ-D31 | product-manager | Can the Candidate remove or add companies on the starter employer list before approving it? | No | Approve the whole list or not at all; changes go back to the orchestrator. F1 step 7a |
| OQ-D32 | product-manager | Gmail Outcome tracking restore | No | 📌 POST-LAUNCH. Restore from "Post-MVP appendix: Gmail Outcome tracking" |
| OQ-D33 | designer | Slice 4 frontend copy gaps FE4-1 to FE4-9 (`.runs/slice-04/reports/frontend-report.md`) | Resolved | FE4-1 `C-SET-3` to `C-SET-6`, `C-VAL-SET-3` to `C-VAL-SET-5`; FE4-2 `C-DOC-5` to `C-DOC-8`; FE4-3 `C-DOC-20` to `C-DOC-29`; FE4-4 `C-DOC-16`; FE4-5 `C-DOC-15`; FE4-6 `C-DOC-13`; FE4-7 `C-DOC-14`; FE4-8 `C-DOC-11`; FE4-9 `C-DOC-17`, `C-DOC-31`. F5 |
| OQ-D34 | backend-engineer | Names of the document storage and restart-interruption `failure` values in contract v1.5.1 (F-QA4-01, F-QA4-02) | No | `storage_error` and `interrupted`; map whatever the backend names to `C-DOC-28` and `C-DOC-29`. F5 |
| OQ-D35 | designer | Slice 5 frontend copy gaps FE5-1 to FE5-9 (`.runs/slice-05/reports/frontend-report.md`) | Resolved | FE5-1 `C-QUEUE-1`; FE5-2 `C-EMPTY-7`, `C-EMPTY-8`; FE5-3 `C-SAMPLE-13`; FE5-4 manual path on every Missing Approved Answer card (F6); FE5-5 `C-UNC-4a`; FE5-6 `C-GATE-6`, `C-GATE-7`; FE5-7 `C-SAMPLE-3a`; FE5-9 `C-HOME-2` rule confirmed. Form answers panel `C-SAMPLE-14` to `C-SAMPLE-17` (F2). Pending labels ("Approving…", "Rejecting…" and so on) follow the existing "{Verb}ing…" pattern and need no IDs |
| OQ-D21 | designer | r3 OPEN[designer] copy items in `gherkin/SUMMARY.md` (ceiling limit and below-spend copy, paste while paused, "Mark not submitted" body, decline copy, `C-GATE-3` singular, existing application already recorded, seventh-reason refusal, E4 body) | Resolved | All supplied in r2 of this spec. See Conventions, "What changed in r2" |

#### Slice 2 copy gaps (r3)

From `frontend-report.md` "OPEN items" and the matching `OPEN[designer]` comments in `apps/web/src` (path and line as of the report).

| ID | Gap | Code location | Closed by |
|---|---|---|---|
| FE-1 | No visible label for a fact's resume quote | `entities/career-profile/ui/profile-sections.tsx:38` | `C-PROFILE-Q1` (visible "From your resume" label), `C-PROFILE-Q2` for Candidate-written text, section quotes added (F1 step 3c) |
| FE-2 | Drop zone button, upload progress, and the disabled zone's link | `features/upload-resume/ui/resume-drop-zone.tsx:51, :84`; `features/upload-resume/model/use-upload-resume.ts:16` | `C-PROFILE-UP-1` ("Choose resume", retry "Choose another file"), `C-PROFILE-UP-2` ("Uploading…"), `C-PROFILE-UP-3` (zone text), `C-PROFILE-1` action "Review and approve" |
| FE-3 | `C-AI-5` repeats "Training:" and "Retention:" because the recorded lines already carry them | `entities/ai-provider/model/copy.ts:14` | `C-AI-5` rewritten to print the recorded lines as stored. The frontend's current output already matches |
| FE-4 | No copy for `ai_provider_not_configured`, `resume_drafting_in_progress`, `career_profile_draft_exists`, `approved_answer_exists` | `features/upload-resume/model/use-upload-resume.ts:16`; `features/manage-approved-answer/model/use-manage-approved-answer.ts:79` | `C-PROFILE-12`, `C-PROFILE-14`, `C-PROFILE-15`, `C-ANS-6` |
| FE-5 | Checklist card title and "{n} of 7 done" when only 3 items ship | `components/setup-checklist/ui/setup-checklist.tsx:28, :33` | `C-SETUP-1` (title, and the count runs over the items shown), `C-SETUP-2` |
| FE-6 | No Home page yet; the slice 1 placeholder title stays | dashboard page | `C-HOME-1`, `C-HOME-2` |
| FE-7 | No salary currency list | `features/edit-salary-policy/ui/salary-cards.tsx:23` | F1 step 4: USD (default), EUR, GBP, CAD, NGN, plus a stored code outside the list |
| FE-8 | No copy for an invalid amount, an empty work authorization, a missing skill name | `salary-cards.tsx:28`; `features/edit-candidate-settings/ui/work-authorization-form.tsx:16`; `features/manage-approved-answer/model/answer-form.ts:42` | `C-VAL-SAL-1` to `C-VAL-SAL-4`, `C-VAL-SET-1`, `C-VAL-SET-2`, `C-VAL-ANS-3` |
| FE-9 | No empty state for the gross-salary policy and preferred net pay cards | `salary-cards.tsx:167` | `C-ANS-7`, `C-ANS-8` |
| FE-10 | Profile links (URL list) and relocation willingness (radio group) have no options or list copy | `features/manage-approved-answer/ui/approved-answer-sheet.tsx:209` | `C-ANS-9`, `C-ANS-10`, `C-VAL-ANS-4` (F1 step 4) |
| FE-11 | Version history "Created" and "Approved", answer rows' "Last edited", the read-only view's back link, "Not found" for a missing version | `pages/profile/ui/version-history.tsx:29`; `pages/answers/ui/answer-list.tsx:58`; `pages/profile/ui/profile-page.tsx:199, :206` | `C-PROFILE-H1`, `C-ANS-11`, `C-PROFILE-H2`, `C-PROFILE-16` |
| FE-12 | "Used by {k} Applications" not built: no per-version count in the contract | none | No copy change. The row is omitted until the contract has the count (gap in F1). Not a copy item |
| FE-13 | Settings location field not built: no contract field in slice 2 | none | No copy change. Omit the location row until the contract has it; `C-SET-1` stays accurate. Not a copy item |

Two more slice 2 reports touch copy: QA-O3 and the frontend rerun report (storage failure, OQ-D24) and QA-O5 (resume limits, OQ-D25). CR2-08 (a `Button` rendering a `Link`) is covered by the link rule in Accessibility.

#### Post-MVP appendix: Gmail Outcome tracking (r4)

📌 POST-LAUNCH (prd.r4.md Future backlog, "Gmail Outcome tracking"). Everything below is r3 text moved here word for word when the Candidate deferred Gmail reading (decision r4, 2026-10-18). None of it is built or shown in the MVP. To restore it, put each part back where its heading says, restore the Gmail section in Settings and the excerpt on Outcome rows, and add back the r3 wording that r4 removed from `C-PAUSE-2`, `C-CONFIRM-10`, `C-UNC-1`, the Evidence card, E1, E3 and E4 (r3 text is in `design-spec.r3.md`). OQ-D15 already decides that an Outcome from email can be edited and keeps its excerpt.

##### A1. r3 flow F8, Outcomes and Unmatched Messages

Prerequisite: Gmail connected.
1. Outcomes from email appear on the Application detail, newest first, each with type badge, date, sender and the stored excerpt.
2. `/unmatched` lists Unmatched Messages: sender, subject, received time, stored excerpt.
3. "Link to Application" opens a dialog with a searchable list of Applications (company, role, requisition ID) and a required Outcome type (confirmation, rejection, interview invitation, request for action). On save the message leaves the list and becomes an Outcome on that Application (toast `C-UNM-3`).
4. "Dismiss" confirms with `C-CONFIRM-9`. The message leaves the list and no Outcome is recorded.

Failure path: Gmail not connected. `/unmatched` and Home show `C-GMAIL-3` with "Connect Gmail".

The Outcome type in the link dialog follows from AC 8.4: linking makes the message an Outcome, and every Outcome has one of four types.

##### A2. r3 F1 setup steps and failure path

   6. Connect Gmail (`/settings#gmail`).  (r3 checklist item 6)
8. Gmail (`/settings#gmail`): the Candidate selects "Connect Gmail". A dialog explains read-only access (`C-GMAIL-1`). "Continue to Google" hands off to the backend's OAuth start URL. Google returns to `/settings?gmail=connected#gmail`, which shows the mailbox address and the scope `gmail.readonly`.  (r3 F1 step 8)
- Gmail consent cancelled or failed: Google returns with an error and the Gmail card shows `C-GMAIL-4`.  (r3 F1 failure path)

##### A3. r3 navigation, inventory and accessibility entries

| Needs you | Unmatched Messages | `/unmatched` | `MailQuestionMark` | count |
| Unmatched Messages (`/unmatched`) | Link or dismiss | Rows: sender, subject, received time, excerpt (3 lines, "Show more"); "Link to Application"; "Dismiss" | Empty `C-EMPTY-5`; no Gmail `C-GMAIL-3` |
| Link message dialog | Tie a message to an Application | Searchable Application picker (command list in a popover); Outcome type select; "Cancel"; "Link message" | Both fields required |
Settings row, r3 text: section "Gmail" (`#gmail`);
| Gmail card | Consent and status | Not connected: `C-GMAIL-3` and "Connect Gmail"; connected: `C-GMAIL-2`; error `C-GMAIL-4` | Consent dialog `C-GMAIL-1` |

Card action accessible name, r3: "Link to Application, message from {sender}".

##### A4. r3 FSD slices

| `pages` | `unmatched-messages` | Unmatched Messages |
| `components` | `unmatched-message-list` | Message rows with actions |
| `features` | `connect-gmail` | Consent dialog and OAuth hand-off |
| `features` | `link-unmatched-message` | Link dialog |
| `features` | `dismiss-unmatched-message` | Dismiss confirm |
| `entities` | `unmatched-message` | Message model, excerpt display |
| `entities` | `gmail-connection` | Connection model |
| `pages` | `settings` | Settings, Gmail card, Monthly cost card |  (r3 text)

##### A5. r3 copy

Unmatched Messages and Outcomes (`C-OUT-1` and the "Outcome saved." toast stay in the MVP catalogue)

| ID | Where | Copy |
|---|---|---|
| C-UNM-1 | Page description | "Application-related emails the assistant couldn't tie to exactly one Application." |
| C-UNM-2 | Link dialog empty picker | "No Application matches \"{query}\"." |
| C-UNM-3 | Toast after link | "Linked to {role} at {company} as {outcome type}." |
| C-CONFIRM-9 | Dismiss | Title "Dismiss this message?" Body "It leaves this list and no Outcome is recorded. The email stays in your Gmail." Buttons "Cancel", "Dismiss" |
| C-VAL-UNM-1 | Missing selection | "Choose an Application." / "Choose an Outcome type." |
| C-EMPTY-5 | Empty | Title "No Unmatched Messages" Text "Emails the assistant can't tie to one Application land here." |
| C-OUT-1 | No Outcomes | "No Outcomes yet." |
| (toast) | After record or edit | "Outcome saved." |

Gmail

| ID | Where | Copy |
|---|---|---|
| C-GMAIL-1 | Consent dialog | Title "Connect Gmail (read-only)" Body "Google will ask for read-only access to {email}. The assistant reads only application-related emails, stores only those, and never sends, replies, labels, deletes or opens attachments." Buttons "Cancel", "Continue to Google" |
| C-GMAIL-2 | Connected | "Connected to {email}. Access: gmail.readonly." |
| C-GMAIL-3 | Not connected | "Gmail isn't connected, so employer replies aren't tracked." Action "Connect Gmail" |
| C-GMAIL-4 | Consent failed | "Gmail wasn't connected. Google didn't grant access. Try again." |

### Screen and component inventory

#### Navigation (extends `components/app-shell`)

| Group | Item | Route | Lucide icon | Sidebar badge |
|---|---|---|---|---|
| Overview | Home | `/dashboard` | `LayoutDashboard` | none |
| Needs you | Activation Gate | `/activation` | `ListChecks` | samples awaiting review, until the gate passes |
| Needs you | Blocked Applications | `/blocked` | `Hand` | count |
| Needs you | Uncertain Submissions | `/uncertain` | `CircleQuestionMark` | count |
| Work | Job Postings | `/postings` | `BriefcaseBusiness` | none |
| Work | Applications | `/applications` | `History` | none |
| Work | Documents | `/documents` | `FileText` | none |
| Setup | Career Profile | `/profile` | `UserRoundCheck` | "Draft" until approved |
| Setup | Approved Answers | `/answers` | `MessageSquareText` | none |
| Setup | Job Sources | `/sources` | `Rss` | none |
| Setup | Existing applications | `/existing-applications` | `ClipboardList` | none |
| Setup | Settings | `/settings` | `Settings` | none |
| Setup | Data and privacy | `/privacy` | `ShieldCheck` | none |

The sidebar footer keeps the existing account menu (`nav-user`): the Google account's name and email, then one item, `C-AUTH-OUT` (F0).

Badges use `SidebarMenuBadge`. A zero count shows no badge. Once the gate passes, Activation Gate stays in the nav (it shows the passed timestamp, and Gherkin allows later sample approvals) but loses its badge. The header keeps `SidebarTrigger` and `ModeToggle` and adds the pause control between them and the right edge. Breadcrumbs (existing `breadcrumb`) appear on detail pages only: "Job Postings / Senior Frontend Engineer at Acme Payments".

#### Screens

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| Sign-in (`/sign-in`, existing slice, form replaced) | Authenticate with Google | Existing page layout (logo, "Eve", 384px card); title "Sign in to Eve"; description `C-AUTH-0`; alert slot (`C-AUTH-1`, `C-AUTH-2`, `C-AUTH-3`); one outline button `C-AUTH-BTN` with the Google mark; note `C-AUTH-NOTE`. The email field, password field, their zod schema and the "Login" button are removed | Keeps `next` through sign-in. See F0 |
| Home (`/dashboard`, existing placeholder) | Daily triage | Title and description `C-HOME-1` (r3: replaces the slice 1 placeholder text); setup checklist (until done); Automation status card; Today's cap card; Spend card; Needs you list; Add a job link; Recent Applications (last 5); alerts `C-AI-1` and `C-NOTIFY-1` when relevant (r4: `C-GMAIL-3` removed) | Page title "Home", description "What needs you, and what was sent today." |
| Activation Gate (`/activation`) | Gate status and samples | Gate status card; tabs Awaiting review / Approved / Rejected; sample rows; rejected rows show their reason | Approval happens on the review page only |
| Sample review (`/activation/:applicationId`) | Inspect one sample before it is sent | Header (role, company, requisition ID, Application System, status badge, "Career Profile version {n}"); action bar "Reject" (outline) and "Approve and submit" (primary); warning `C-SAMPLE-8` when needed; Job Posting summary; Eligibility panel; Match panel; Documents viewer; Answers table ("Form answers") | Action bar sticks to the bottom of the viewport below 768px. After a result it is replaced by the result alert |
| Reject sample dialog | Record why | Required textarea "Why are you rejecting this sample?"; "Cancel"; "Reject sample" | Reason shows on the Rejected tab |
| Decline same-company dialog (r2) | Drop a held posting with a reason | Alert-dialog `C-CONFIRM-19`; required textarea "Why are you declining it?" with help "Saved with the posting so you can see it later.", 500-character limit; errors `C-VAL-DECLINE-1`, `C-VAL-DECLINE-2`; "Cancel", "Decline posting" (destructive) | Initial focus on the textarea. Escape counts as Cancel |
| Job Postings (`/postings`) | Ranked list and paste | Add a job link (help switches to `C-LINK-9` during the global pause, `C-LINK-9a` during the cost pause); tabs Ranked / Skipped and excluded / All; `C-CAP-9` above the Ranked table while postings are queued; `C-LINK-11` above it while saved links wait (r3); posting table with "Queued for tomorrow" and "Queued until you resume" badges; "Waiting to be checked" rows on the All tab (r3); "Declined" badge on the Skipped and excluded tab | Card list below 768px |
| Job Posting detail (`/postings/:postingId`) | Evidence for one posting | For a link saved during the cost pause (r3): title from the link, "Waiting to be checked" badge, `C-LINK-10` or `C-LINK-10a`, "Open employer page", and no panels. Otherwise: title, company, "Open employer page" external link, Application System, employment type, role family, status; Eligibility panel; Match panel; posting text (collapsed to 12 lines, "Show full posting"); "Prepare documents" (`C-DOC-11`) on a ranked posting (slice 4); "Prepare as Manual Application" when unsupported; "View Application" when one exists | |
| Applications (`/applications`) | History | Filter tabs; search; table with checkbox column; bulk toolbar; pagination | |
| Application detail (`/applications/:applicationId`) | The full record of what was sent | Header (status badge, how it was sent, dates, "Career Profile version {n}"); Evidence card; Unverified labels; Eligibility panel; Match panel; employment type; Documents viewer (`#resume`, `#cover-letter`); Answers table (`#answers`); Outcomes list with "Record Outcome"; overflow menu with "Delete detailed records" | With a hash in the URL, scroll to that section and move focus to its heading |
| Minimal record view | Shown after deletion, same route | Company, employer application URL, requisition ID, date, final status; `C-DATA-3`; "Clear record" | |
| Blocked Applications (`/blocked`) | Resolve blocks | Cards grouped by reason, each group headed "{Reason label} ({n})"; reason-specific actions (F6); same-company cards add "Decline posting" | Empty `C-EMPTY-3` |
| Uncertain Submissions (`/uncertain`) | Resolve missing evidence | Cards: role, company, "Sample" label for an Activation Gate sample (r3, opens `C-CONFIRM-8s`), requisition ID, submitted time, `C-UNC-1` (or "CAPTCHA after submit" badge and `C-UNC-5`; on a fresh attempt, `C-UNC-8`), "Open employer page", "Mark confirmed", "Mark not submitted" (`C-CONFIRM-8`, or `C-CONFIRM-8a` on a fresh attempt) | Empty `C-EMPTY-4` |
| Documents (`/documents`) | Download any Tailored Document | Table: Application (role, company, requisition ID), Resume (PDF, DOCX), Cover letter (PDF, DOCX), fourth column headed `C-DOC-17`: cover letter status (`C-DOC-1` or `C-DOC-2`, short form "Uploaded" / "Not uploaded") | Empty `C-DOC-4` |
| Career Profile (`/profile`) | Upload, review, approve | Status badge (Draft / Approved) with "Version {n}"; resume drop zone (`C-PROFILE-UP-1` to `C-PROFILE-UP-3`; disabled `C-PROFILE-1` with its link); inline refusals `C-PROFILE-4` to `C-PROFILE-4d`, `C-PROFILE-10` with `C-PROFILE-10a`, `C-PROFILE-12`, `C-PROFILE-14`, `C-PROFILE-15`; drafting state `C-PROFILE-2`; drafting failure alert (`C-PROFILE-4e`, `C-PROFILE-10`, `C-PROFILE-11`, `C-PROFILE-12`); draft notice `C-PROFILE-3`, then `C-PROFILE-23` when items were dropped (r3); info alert `C-PROFILE-17` with "Discard draft" above the facts when a resume wasn't used because edits were saved first (QA-2B-03); facts list grouped by role (title, employer, dates, the heading quote under `C-PROFILE-Q1`, then bullet facts, each with its fact ID in mono and its quote under `C-PROFILE-Q1`, or `C-PROFILE-Q2`); "Approve Career Profile"; approved state `C-PROFILE-5`; "Edit Career Profile" / "Continue editing draft"; edit mode (editable fact rows, "Add fact", "Remove", "Save draft", "Cancel"); draft version notice `C-PROFILE-6` with "Approve version {n}" and "Discard draft"; "Version history" section | Facts are read-only outside edit mode. Edits never change an approved version (F1 steps 3a, 3b) |
| Approved Answers (`/answers`) | Manage answers | Four sections: Standard (notice period, start date, skill years, profile links, relocation willingness); Salary; Sensitive (demographic, disability, veteran status); Custom questions; each row shows topic, value, `C-ANS-11`, "Edit", "Delete"; "Add answer" per section | Empty `C-ANS-1` |
| Approved Answer sheet | Create or edit one answer | Topic (fixed for Standard and Sensitive, free text for Custom, with `C-VAL-ANS-2`); value input matched to the topic (text, date picker for start date, number for skill years with a skill name field and `C-VAL-ANS-3`, textarea with one link per line for profile links with `C-ANS-9` and `C-VAL-ANS-4`, radio group `C-ANS-10` for relocation willingness); duplicate refusal `C-ANS-6`; "Save answer"; "Cancel" | Opens from the right on desktop, full screen below 640px |
| Salary section cards | Keep gross and net apart | Card "Gross-salary policy" (amount, currency select, period: per year / per month; help `C-ANS-3`; empty `C-ANS-7`); card "Current salary" (optional, help `C-ANS-5`, shows "Not approved. Forms that require it will be blocked." when empty); card "Preferred pay (net)" with a "Never entered into a form" badge (amount, currency select, period fixed "per month net", help `C-ANS-4`; empty `C-ANS-8`). Currency options (r3): USD, US dollar (default); EUR, euro; GBP, British pound; CAD, Canadian dollar; NGN, Nigerian naira; plus a stored code outside the list. Amount errors `C-VAL-SAL-1` to `C-VAL-SAL-4` | Three separate cards, never one form. On a narrow card the "Never entered into a form" badge sits under the help text, not beside it |
| Settings (`/settings`) | Candidate rules | Section "Location and work authorization": location, work authorization (default "none outside Nigeria", help `C-SET-1`, errors `C-VAL-SET-1`, `C-VAL-SET-2`); section "Hours": cutoff time (24-hour input), time zone select (default "WAT (UTC+1)"), help `C-SET-2`; section "Contact details" (`#contact`, slice 4: `C-SET-3` to `C-SET-6`, errors `C-VAL-SET-3` to `C-VAL-SET-5`); section "Monthly cost" (`#cost`, includes the ceiling row and "Raise this month's ceiling"); "Save changes" per section | Sponsorship is shown read-only: "Sponsorship need: always answered Yes" |
| Monthly cost card | Spend against this month's ceiling | `C-COST-2`, progress bar, table by category (hosting, AI, browser, discovery, email) with USD values, `C-COST-3` at 80% or more; row "This month's ceiling" with `C-COST-5` and "Raise this month's ceiling" (outline button) | Same data as Home's spend card |
| Existing applications (`/existing-applications`) | Prevent duplicates | Step status (incomplete / `C-EXIST-2`); table (company, role, employer application URL, requisition ID, date applied); "Add existing application" form for one application at a time (inline form row on desktop, sheet on mobile; fields company, role, employer application URL, requisition ID optional, date applied); already-recorded notice `C-EXIST-3`; "Mark this step complete" | Empty `C-EXIST-1`. No CSV import, no upload control (r2). (2026-10-30) Title `C-EXIST-4`; status `C-EXIST-8` or `C-EXIST-2`; form heading and sheet title `C-EXIST-5`, help `C-EXIST-6`, errors `C-VAL-EXIST-1`, `C-VAL-EXIST-2`; sheet below 768px; "None" cell `C-EXIST-7`; full layout and pending labels in F1 step 6a |
| Job Sources (`/sources`) | Choose and verify sources | "Employer list" card (r4): heading, status `C-SRC-6` or `C-SRC-7`, help `C-SRC-5`, company table with "{n} companies", "Approve employer list" (`C-CONFIRM-20`, toast `C-SRC-9`) until approved; then table: name, type (Employer job board / Remote-job board), verification (`C-SRC-2` or `C-SRC-4`), Enabled switch; row actions "Mark verified", "Edit"; "Add Job Source" | Empty `C-SRC-1`. Switch on an unverified row uses `aria-disabled` and shows `C-SRC-3` on activation |
| Mark verified dialog | Record permitted use | Date (date picker, default today), basis (textarea); "Mark verified" | Both required |
| Data and privacy (`/privacy`) | Provider and retention | Section "AI provider" (`#ai-provider`): not approved: heading `C-AI-2`, terms summary `C-AI-3` (from the contract's `trainingLine`, `retentionLine`, `whatsSentLine`), source line `C-AI-4`, primary "Approve Anthropic" with `C-CONFIRM-15`; approved: `C-AI-5` (r3: recorded lines printed as stored). No provider select, no terms fields; section "Retention" with `C-DATA-1`; section "Minimal requisition records" (`#records`): help `C-DATA-2`, table (company, URL, requisition ID, date, final status, "Clear") | |
| Not found (existing) | Unknown route or id | Existing page; for a missing Application or posting use `C-ERR-3` inside the shell | |
| Server error (existing) | Unrecoverable failure | Existing page | |

#### Composite blocks

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| Pause control | Global pause | Off: outline button "Pause automation" with `Pause` icon. On: primary button "Resume automation" with `Play` icon | Icon-only below 640px with the same accessible name |
| Automation banner | Persistent state | Global pause: `C-PAUSE-2` with "Resume automation". Cost pause: `C-COST-1` with "Raise this month's ceiling" and "See spend". Both can show, global pause first. Resuming the global pause leaves the cost banner in place | Full width under the header, warning tint, not dismissible |
| Automation status card (Home) | One-line state | One of: "Automatic submission is off" + `C-GATE-1`; "Automatic submission is on" + `C-GATE-4`; "Paused"; "Paused for cost" + `C-COST-4`; plus "Next discovery: 08:00 WAT", or `C-SRC-8` until the employer list is approved (r4) | Send-failure alert `C-NOTIFY-1` sits under it (r4) |
| Today's cap card | Count vs 5 | Large number "3", label "of 5 automatic submissions today", progress bar, help `C-CAP-5`; at 5 show `C-CAP-6`, plus `C-CAP-8` when postings are queued for tomorrow; above 5 show `C-CAP-2` | Progress bar max stays 5; above 5 it shows full plus the text |
| Spend card | Cost vs this month's ceiling | "USD 23.40", "of USD {ceiling} this month" (USD 50.00 unless raised), progress bar, link "See breakdown" to `/settings#cost` | Warning colour at 80% or more |
| Needs you list | Triage | Rows: Samples awaiting review (before gate only), Blocked Applications, Uncertain Submissions; count or "None"; whole row is a link | |
| Setup checklist | First run | Title and progress `C-SETUP-1`; 6 items from F1 (r4) (or the subset a build ships) with done state or "Start" / "Continue"; item 2 blocked status `C-SETUP-2` | Hidden once every shown item is done |
| Add a job link | Pasted links | Input group (`Link2` icon, input, "Check link" button); help line under it (default, `C-LINK-9` or `C-LINK-9a`); `C-LINK-11` while saved links wait (r3) | |
| Eligibility panel | Rule results | Rows: Location, Sponsorship, Pay, Hours, Industry. Each: result badge, quoted supporting text or "The posting doesn't say." for Unverified; pay row adds normalized monthly maximum; Sponsorship row on a remote posting shows "Not applicable" and `C-ELIG-1` | Used on posting, sample and Application pages |
| Unverified labels | Non-blocking flags | Badges "Unverified: location", "Unverified: pay", "Unverified: hours", "Unverified: sponsorship" | Exact strings from eligibility.feature |
| Match panel | Coverage evidence | Verdict badge (Strong / Weak core Match); coverage line `C-MATCH-2`; weak reason `C-MATCH-3`, `C-MATCH-4` or `C-MATCH-5`; rule `C-MATCH-1` (r4); three groups: Core responsibilities, Mandatory prerequisites, Nice-to-have; each row: requirement text, then the covering fact text with its fact ID, or "Not covered" | An uncovered mandatory prerequisite gets the destructive badge; uncovered nice-to-have gets a neutral one |
| Documents viewer | Resume and cover letter | Tabs; PDF preview in an `iframe` with a title; "Download PDF", "Download DOCX"; cover letter status; preview failure `C-DOC-16` with "Try again"; empty tab `C-DOC-15`; before documents exist, `C-DOC-12` with "Generate documents" (`C-DOC-13`); while generating, `C-DOC-14`; failure alert `C-DOC-20` to `C-DOC-29` with "Generate again"; missing name `C-DOC-30` with `C-DOC-31` (slice 4) | Preview height 70vh on desktop; below 768px no inline preview, just the download buttons and "Open PDF" |
| Form answers panel (sample review, slice 5) | Answers the form will receive | Heading `C-SAMPLE-14`, help `C-SAMPLE-15`; columns Question, Answer, Source; redacted sensitive value `C-SAMPLE-16` with `EyeOff`, no reveal; empty `C-SAMPLE-17` | Rows stack as label/value pairs below 768px |
| Answers table | Answers used | Columns: Question (as the form asked it), Answer, Source (Approved Answer topic, "Settings: location", "Settings: work authorization", "Rule: sponsorship is always Yes") | Sensitive answers are masked as "Hidden. Select to show." until revealed per row |
| Evidence card | Why this counts as applied | Confirmed: evidence type (Confirmation page / Application ID / Marked confirmed by you, r4), quoted text or ID, observed time. Uncertain: `C-UNC-1`, or `C-UNC-5` with a "CAPTCHA after submit" badge when a CAPTCHA appeared after the click | |
| Outcomes list | Employer responses | Rows: type badge, date, "Recorded by you", "Edit"; "Record Outcome" button. No sender or excerpt (r4) | Empty `C-OUT-1` |
| Record Outcome dialog | Manual Outcome | Type select (confirmation, rejection, interview invitation, request for action); "Save Outcome" | |
| Posting table / card | Ranked and skipped lists | Desktop table columns from F4; mobile card with role, company, status badge, Unverified labels, coverage | |
| Application table / card | History | Columns from F9 plus checkbox; mobile card with role, company, status, submitted time | Bulk toolbar appears when 1 or more rows are selected |
| Gate status card | Gate progress | "{n} of 5 samples approved", progress bar, 3 requirement rows with check or empty circle, passed timestamp, "Turn on automatic submission" | |
| Blocked Application card | One block | Reason badge, role, company, requisition ID, blocked time, detail copy, actions | For "Automation couldn't complete the form": sub-reason line (`C-BLOCK-10a` to `C-BLOCK-10d`) plus `C-BLOCK-10`, Manual Application actions only |
| Uncertain Submission card | One uncertain | As in Screens | |
| Raise ceiling dialog | Lift this month's spend ceiling | Title "Raise this month's ceiling"; "Spent this month: USD {spent}"; "Current ceiling: USD {ceiling}"; number field "New ceiling for {month}" with "USD" prefix, 2 decimals, maximum 100.00; help `C-COST-7`; "Cancel", "Continue"; then alert-dialog `C-CONFIRM-18`. No raise possible: `C-COST-9` and "Close" in place of the field | Errors `C-VAL-COST-1` to `C-VAL-COST-5` inline under the field |
| Gate status card help (r2) | Explain which samples count | `C-GATE-5` under the progress bar; "Doesn't count" outline badge on Approved-tab rows that ended ineligible, duplicate or blocked, or that the Candidate marked not submitted (r3, with `C-SAMPLE-12`) | |
| Career Profile version history | Show every version and its use | Rows: "Version {n}", status badge (Draft / Approved / Replaced), `C-PROFILE-H1`, "Used by {k} Applications" (omitted until the contract has the count); select opens the version read-only with `C-PROFILE-H2` above it; unknown version `C-PROFILE-16` | Newest first. Empty is impossible once a draft exists |
| Career Profile version link | Show which version an Application used | "Career Profile version {n}" text link in Application and sample headers | Opens that version read-only on `/profile` |
| Resume drop zone (r3) | Upload a resume | Dashed 1px border, `Upload` icon 24px, text `C-PROFILE-UP-3`, outline button `C-PROFILE-UP-1` / `C-PROFILE-UP-2`; inline refusal under the zone (`role="alert"`, destructive text, `CircleAlert` icon); storage failure adds `C-PROFILE-10a` in muted text under the refusal | The whole zone accepts a drop; the button opens the file picker. Disabled state: `Lock` icon, `C-PROFILE-1` and its link, no file input |
| Source quote (r3) | Show where a heading or fact came from | Visible label `C-PROFILE-Q1` (12px, 500, muted), then the quote block (Style decisions, quoted text); `C-PROFILE-Q2` in place of both when the quote is null | Same block under section headings and facts. Quotes aren't clamped: the Candidate has to read each in full |
| Dropped items line (r3) | Say that the backend left items out | `C-PROFILE-23`, muted 14px with `Info` icon, under `C-PROFILE-3` on a draft and at the top of a read-only version view | Hidden when the count is 0. No list of dropped text |
| Notification send-failure alert (r4) | Say the last email didn't go out | Warning alert `C-NOTIFY-1` with `MailWarning` icon and "See what wasn't sent" link | Home only, under the Automation status card. Gone after the next successful send |
| Status badges | Shared vocabulary | See "Status vocabulary" in Style decisions | Each badge is icon plus text |

#### Email templates (content specs)

All emails go from the Candidate's own Gmail account, sent over Gmail SMTP with an app password, to the Candidate's notification address, with the From name "Eve" (r4). Each has an HTML part and a plain-text part with the same content. HTML is one column, max width 600px, Inter with system fallbacks, the same neutral colours as the dashboard, no images, no tracking pixels. Every link points to the dashboard and needs sign-in (AC 7.4). Emails never attach documents and never include Approved Answer values, salary figures or Career Profile facts in the body, so nothing sensitive is readable without sign-in. Dates use "20 Oct 2026, 10:15 WAT".

E1. Confirmed Submission (one per Confirmed Submission, AC 7.1)
- Subject: `Applied: {role} at {company} ({requisitionId})`
- Preheader: `Confirmed by {evidence type} on {date}.`
- Body:
  > Your Application was submitted and the employer's receipt is confirmed.
  >
  > Role: {role}
  > Company: {company}
  > Requisition ID: {requisitionId}
  > Submitted: {submittedAt WAT}
  > Confirmed by: {Confirmation page | Application ID {id} | Marked confirmed by you}
  > Sent: {Automatically | As an approved sample}
  > Employment type: {Direct employment | Employer of record | Independent contractor}
  > Unverified: {comma list, for example "location, pay"} (line omitted when none)
  >
  > Exactly what was sent:
  > [View the resume used]({base}/applications/{id}#resume)
  > [View the cover letter used]({base}/applications/{id}#cover-letter)  (or the line "Cover letter: not uploaded, the form had no cover letter field." with the same link labelled "View the stored cover letter")
  > [View the answers used]({base}/applications/{id}#answers)
  >
  > Automatic submissions today: {n} of 5. (only when Sent is Automatically)
- Footer: `Links open your Eve dashboard and ask you to sign in.`
- Sent only for Confirmed Submissions. Never for Uncertain Submissions (notifications.feature). Sent once even if evidence arrives twice.

E2. Blocked Application (one per Blocked Application, AC 7.2)
- Subject: `Needs you: {role} at {company} ({reason label})`
- Preheader: `Nothing was submitted. Here's what the assistant needs.`
- Body:
  > The assistant stopped before submitting this Application.
  >
  > Role: {role}
  > Company: {company}
  > Requisition ID: {requisitionId}
  > Reason: {reason label}
  > {detail copy from C-BLOCK-* for that reason, with the question text when there is one}
  >
  > What you can do: {reason-specific line}
  > - Missing Approved Answer: "Add the answer in your dashboard. The Application then goes back to automatic submission."
  > - Login, email verification, CAPTCHA, assessment, declaration, personal data request: "Apply yourself on the employer site with the prepared documents, then mark it completed manually."
  > - Same-company review: "Approve it to submit under the normal rules, decline it with a reason, or apply yourself and mark it completed manually."
  > - Automation couldn't complete the form: "Apply yourself on the employer site with the prepared documents, then mark it completed manually. The assistant won't try this form again."
  >
  > [Open this Blocked Application]({base}/applications/{id})
  >
  > It doesn't count toward today's cap.
- Footer as E1.

E2 variant: Automation couldn't complete the form (seventh reason, r2). Same template, filled in:
- Subject: `Needs you: {role} at {company} (Automation couldn't complete the form)`
- Preheader: `Nothing was submitted. Please apply to this one yourself.`
- Body:
  > The assistant stopped before submitting this Application.
  >
  > Role: {role}
  > Company: {company}
  > Requisition ID: {requisitionId}
  > Reason: Automation couldn't complete the form
  > {one of C-BLOCK-10a to C-BLOCK-10d; omitted when no sub-reason is known}
  > The assistant stopped before the submit button, so the employer received nothing.
  >
  > What you can do: Apply yourself on the employer site with the prepared documents, then mark it completed manually. The assistant won't try this form again.
  >
  > [Open this Blocked Application]({base}/applications/{id})
  >
  > It doesn't count toward today's cap.
- Footer as E1. Like every email, it carries no Approved Answer values: `C-BLOCK-10d` names the field label, never the value.

E3. Daily summary (one per WAT day, after discovery and submissions finish, AC 7.3)
- Subject: `Eve, {date}: {s} submitted, {b} need you`
- Preheader: `{k} skipped, {f} failed, {u} uncertain.`
- Body sections, in order. A section with nothing shows its "none" line, so the email always has the same shape:
  1. "Submitted". "Automatic submissions: {n} of 5." Then one line per Confirmed Submission that day: "{role} at {company} ({requisitionId})". None: "No Applications were submitted today."
  2. "Needs you". "Blocked Applications: {b}", "Uncertain Submissions: {u}", each linking to its dashboard list. None: "Nothing needs you."
  3. "Uncertain Submissions". "{role} at {company}, submitted {time}. No confirmation seen; it won't be retried." For a CAPTCHA after the click: "{role} at {company}, submitted {time}. A CAPTCHA appeared after the submit click, so receipt can't be confirmed; it won't be retried." None: "No Uncertain Submissions."
  4. "Failures". "{role} at {company}: {failure reason}". Failure reasons include "document validation blocked". None: "Nothing failed."
  5. "Skipped". "{role} at {company}: {skip reason}". Skip reasons use the reason labels in the copy catalogue (for example "uncovered mandatory prerequisite", "unsupported Application System", "violated industry rule"). Unsupported ones add "You can prepare it as a Manual Application." None: "Nothing was skipped."
  6. "Spend". "USD {spent} of USD {ceiling} this month." ({ceiling} is USD 50.00 unless raised this month.)
  7. A status line when relevant: "Automation is paused.", "Paid automation is paused for the monthly cost ceiling. It resumes on {1st of next month}, or sooner if you raise this month's ceiling.", or on the 1st after a cost pause, `C-COST-6`.
- On a day with nothing skipped, failed or uncertain, the email still goes out, with the "none" lines.
- Link: [Open your dashboard]({base}/dashboard). Footer as E1.

E4. Cost ceiling pause (one per pause, AC 10.2, cost-ceiling.feature)
- Subject: `Paid automation paused: monthly cost ceiling`
- Preheader: `Nothing paid runs until {1 Nov 2026}, unless you raise this month's ceiling.`
- Body, full text. `{ceiling}` is this month's ceiling (USD 50.00 unless raised). `{estimate}` is the backend's estimate for the refused action. Dates use the WAT format.
  > Paid automation is paused. The next paid action would have taken this month's spend over USD {ceiling}, so the assistant stopped before running it.
  >
  > Spent this month: USD {spent}
  > This month's ceiling: USD {ceiling}
  > Next paid action: {action label}, estimated USD {estimate}
  > Paused at: {pausedAt WAT}
  >
  > What's stopped: every paid action, including discovery, document generation, Eligibility and Match checks, and the browser that fills and submits forms. Nothing is sent to employers while this pause is on.
  >
  > What still works: your dashboard. You can still paste job links. They're saved now, then checked for Eligibility and Match once the pause ends, because checking is a paid AI call.
  >
  > Applications that were mid-way stay where they are. If the pause hit before the submit click, the Application wasn't submitted and goes ahead after the pause ends.
  >
  > When it resumes:
  > - On its own at 00:00 WAT on {1 Nov 2026}, when a new month starts and the ceiling returns to USD 50.00.
  > - Sooner, if you raise this month's ceiling to an amount that leaves room for the next paid action. You can raise it to at most USD 100.00, and the raise lasts until the end of {October 2026}.
  >
  > {Global pause line}
  >
  > [Raise this month's ceiling]({base}/settings#cost)
  > [See this month's spend]({base}/settings#cost)
  >
  > You'll get one email for this pause. The daily summary repeats the status until it ends.
- r3: the "What still works" line replaces "They're queued and sent after the pause ends." (decision 2026-10-17), and "What's stopped" names "Eligibility and Match checks" in place of "AI checks".
- `{action label}` is one of "discovery run", "document generation", "Eligibility and Match check", "form filling". When the backend doesn't supply the action or the estimate, the "Next paid action" line is omitted.
- `{Global pause line}`: global pause off: "Your global pause is off. You don't need to do anything else." Global pause on: "Your global pause is also on. Ending the cost pause won't resume automation until you also select Resume automation in the dashboard."
- When this month's ceiling is already USD 100.00, the second "When it resumes" bullet becomes "This month's ceiling is already at the USD 100.00 limit, so it can't be raised again." and the "Raise this month's ceiling" link is omitted.
- Footer as E1. No Approved Answer values, salary figures or Career Profile facts.
- Sent once per pause, never again while the same pause is on (Gherkin "A cost pause sends one email per pause"). A failed send never repeats a paid action.

⚠ CONTRACT GAP: `{action label}` and `{estimate}` need the refused action's type and its estimated cost on the pause record. Severity: Nice-to-have. Without them the line is omitted.

#### FSD slice mapping (ADR 0003)

Layers import only downward. Slices in one layer don't import each other. Each slice exposes `index.ts`.

| Layer | Slice | Contents |
|---|---|---|
| `pages` | `dashboard` (existing) | Home |
| `pages` | `activation` | Activation Gate list |
| `pages` | `activation-sample` | Sample review |
| `pages` | `postings` | Job Postings list |
| `pages` | `posting-detail` | Job Posting detail |
| `pages` | `applications` | Application history |
| `pages` | `application-detail` | Application detail and minimal record view |
| `pages` | `blocked-applications` | Blocked Applications |
| `pages` | `uncertain-submissions` | Uncertain Submissions |
| `pages` | `documents` | Documents |
| `pages` | `career-profile` | Career Profile, edit mode, version history, read-only version view |
| `pages` | `approved-answers` | Approved Answers |
| `pages` | `job-sources` | Job Sources |
| `pages` | `existing-applications` | Existing applications |
| `pages` | `settings` | Settings, Monthly cost card |
| `pages` | `privacy` | Data and privacy |
| `pages` | `sign-in` (existing) | Same slice and `SignInPage` export. `ui/login-form.tsx` is replaced by `ui/google-sign-in.tsx` (`GoogleSignIn`): Google button, alert slot, note. No form library, no zod schema |
| `pages` | `not-found`, `internal-server-error` (existing) | unchanged *(Restyled, and "Go Back Home" is now a link: see `DESIGN.md`, "Recorded decisions".)* |
| `components` | `app-shell` (existing) | Sidebar with nav groups and badges, header with pause control, automation banner, footer *(Superseded for visuals and the shell footer by `DESIGN.md`, "Recorded decisions".)* |
| `components` | `setup-checklist` | Setup checklist |
| `components` | `automation-overview` | Automation status card, send-failure alert (r4), Today's cap card, Spend card (one slice because they share data and layout) |
| `components` | `needs-you` | Needs you list |
| `components` | `gate-status` | Gate status card |
| `components` | `posting-evidence` | Eligibility panel, Unverified labels, Match panel (one slice because three pages use them together) |
| `components` | `application-record` | Evidence card, Documents viewer, Answers table, Outcomes list |
| `components` | `posting-list` | Posting table and cards |
| `components` | `application-list` | Application table, cards, bulk toolbar |
| `components` | `blocked-application-card` | Blocked card with its reason actions |
| `components` | `uncertain-submission-card` | Uncertain card |
| `components` | `spend-breakdown` | Monthly cost card, including the ceiling row |
| `features` | `toggle-theme` (existing) | unchanged |
| `features` | `toggle-global-pause` | Pause control and resume confirm |
| `features` | `approve-ai-provider` | Anthropic terms summary, "Approve Anthropic" and confirm |
| `features` | `upload-resume` | Drop zone and drafting state |
| `features` | `approve-career-profile` | Approve button and confirm, for version 1 and later draft versions |
| `features` | `edit-career-profile` | Edit mode, save draft version, discard draft |
| `features` | `manage-approved-answer` | Answer sheet: create, edit, delete |
| `features` | `edit-salary-policy` | Gross-salary policy, current salary, preferred net pay forms |
| `features` | `edit-candidate-settings` | Location, work authorization, hours cutoff and time zone |
| `features` | `record-existing-application` | One-at-a-time add form (no CSV) |
| `features` | `complete-existing-applications-step` | Mark complete and confirm |
| `features` | `manage-job-source` | Add, edit, mark verified, enable |
| `features` | `approve-employer-list` | Employer list card action and `C-CONFIRM-20` (r4) |
| `features` | `paste-job-link` | Add a job link |
| `features` | `review-sample` | Approve and submit, reject with reason |
| `features` | `enable-automatic-submission` | Turn on with confirm |
| `features` | `prepare-manual-application` | From an unsupported posting |
| `features` | `mark-completed-manually` | Blocked to Manual Application |
| `features` | `approve-same-company` | Same-company review approval |
| `features` | `decline-same-company` | Decline dialog with required reason (r2) |
| `features` | `sign-out` (exists in `apps/web`) | Account menu item `C-AUTH-OUT` and failure toast `C-AUTH-OUT-ERR` (r2) |
| `features` | `resolve-uncertain-submission` | Mark confirmed / not submitted |
| `features` | `record-outcome` | Record and edit Outcome |
| `features` | `delete-detailed-records` | Single and bulk delete |
| `features` | `clear-requisition-record` | Clear minimal record |
| `features` | `raise-cost-ceiling` | Raise ceiling dialog, validation and confirm |
| `entities` | `candidate-settings` | Settings model, work authorization display |
| `entities` | `ai-provider` | Anthropic approval model, terms summary and approved-state display |
| `entities` | `career-profile` | Profile version model, status badge, version label, version link, fact row |
| `entities` | `approved-answer` | Answer model, topic labels, masked value display |
| `entities` | `job-source` | Source model, verification display |
| `entities` | `employer-list` | Starter employer list model, approval state (r4) |
| `entities` | `job-posting` | Posting model, Eligibility result badge, Match verdict badge, role family label, skip reason labels |
| `entities` | `application` | Application model, status badge, how-sent label, blocked reason labels |
| `entities` | `tailored-document` | Document model, download links |
| `entities` | `outcome` | Outcome model, type badge |
| `entities` | `existing-application` | Model and row display |
| `entities` | `requisition-record` | Minimal record model |
| `entities` | `automation-state` | Pause, cost pause and its resume date, this month's ceiling, gate status, today's count, queued-for-tomorrow count, spend |
| `shared` | `ui` (existing), `lib` (existing) | shadcn primitives; add `lib/format-wat.ts` for WAT date formatting and `lib/format-usd.ts` |

#### shadcn/ui components

Used from `apps/web/src/shared/ui` (already present): `alert`, `badge`, `breadcrumb`, `button`, `calendar`, `card`, `checkbox`, `collapsible`, `command`, `dialog`, `drawer`, `dropdown-menu`, `field`, `input`, `input-group`, `label`, `loading-spinner`, `popover`, `progress`, `radio-group`, `scroll-area`, `select`, `separator`, `sheet`, `sidebar`, `skeleton`, `switch`, `table`, `tabs`, `textarea`, `toast`, `tooltip`.

Not used: `accordion`, `avatar`, `chart`, `hover-card`, `kbd`, `navigation-menu`, `resizable`, `toggle`, `toggle-group`, `logo` stays in the sidebar header.

To add with `pnpm dlx shadcn@latest add <name>` (base-nova style, lands in `shared/ui`):
- `alert-dialog`: every confirm in `C-CONFIRM-*`. A confirm must not close on outside click, which `dialog` allows.
- `empty`: the empty states in `C-EMPTY-*` and the other first-run messages, so they share one layout.
- `pagination`: Application history.

The date picker is `calendar` inside `popover`; the Application picker is `command` inside `popover`. No other new component is needed.

### Interaction patterns

#### Loading

- Route changes keep the existing route progress bar in `app/router/root-layout.tsx` (fades in after 150 ms).
- First load of a page's data shows `skeleton` blocks shaped like the final content: 3 card skeletons on Home, 8 table-row skeletons on lists, label-and-value skeletons on detail pages. No centred spinners over content.
- Button actions: the button keeps its width, shows `loading-spinner` (16px) before the label, changes the label to the progressive verb ("Saving…", "Submitting…", "Checking…", "Deleting…"), and sets `aria-busy="true"`. Other actions in the same card are disabled until it settles.
- Long backend work (resume drafting, document generation, sample submission, pasted link evaluation) shows a status line in place, with `aria-live="polite"`, and never blocks the rest of the page.
- Refetching after a mutation keeps the old data on screen and swaps in the new data, so lists don't flash to skeletons.

#### Real-time updates

There is no push channel in the inputs. The dashboard polls:
- Automation state (pause, cost pause, gate, today's count, spend) and the Needs you counts: every 30 s while the tab is visible, and on window focus.
- An item in a transient state ("Checking", "Drafting", "Submitting"): every 5 s until it settles, up to 10 minutes, then the line changes to `C-ERR-4`.
- Polling stops while the tab is hidden.
- A link saved during the cost pause ("Waiting to be checked") isn't polled on its own, because nothing runs until the pause ends. The 30 s automation-state poll sees the cost pause end; the page then refetches postings, and saved links that turned to "Checking" switch to the 5 s poll (r3).
Count changes update the sidebar badges and Home in place without a toast. A transition to a final result on a page the Candidate is looking at (for example a sample moving from Submitting to Confirmed Submission) announces through the page's live region.

#### Empty states

Two kinds. A first-run empty state teaches the next step and has a primary action. A zero-result state (filters, search, a cleared queue) says so plainly and offers the way back. All use the `empty` component: Lucide icon at 24px in a 40px muted circle, title, one or two lines of text, optional action.

#### Errors

- Field validation: inline under the field via `FieldError`, shown on blur and on submit, `aria-invalid` on the field, focus moves to the first invalid field on submit.
- Action failure (network, 5xx): toast `C-ERR-2` with the action name. The form or dialog stays open with its values.
- Exception, resume upload (r3): every upload failure shows inline under the drop zone, including 5xx, because the Candidate is watching the zone and a toast would vanish before they read why. A 503 with a known cause gets its own copy (`C-PROFILE-10`, `C-PROFILE-12`); any other failure gets `C-ERR-2` inline.
- Refusals the backend returns for a rule (gate not passed, unverified Job Source, duplicate link): inline next to the control that caused it, because they explain a rule and should stay visible. Not a toast.
- Page-level load failure: an `alert` (destructive) at the top of the content area with `C-ERR-1` and "Try again".
- Unknown id: `C-ERR-3` inside the shell.
- Session expired: redirect with `C-AUTH-2`.

#### Confirmation for consequential actions

Every action that sends something to an employer, deletes data, or starts automation uses `alert-dialog`. Title states the action. Body states the consequence in one or two sentences. The confirm button repeats the verb ("Delete records", not "OK"). The safe button is "Cancel" and has initial focus. Destructive confirms use the `destructive` button variant. Pausing has no confirm. Resuming has one.

#### Transitions and motion

- 150 to 200 ms ease-out for state changes: dialog and sheet open and close (existing shadcn animations), toast enter and exit, badge colour changes, progress bar width.
- A resolved card (Blocked, Uncertain) fades and collapses its height over 200 ms, then focus moves to the next card's heading, or to the empty state if none are left.
- No page-load choreography, no decorative motion.
- `prefers-reduced-motion: reduce` removes the collapse and fades (instant change) and keeps the route progress bar static, as the existing CSS already does.
- The existing circular theme transition stays as it is. *(Superseded for visuals and the shell footer by `DESIGN.md`, "Recorded decisions".)*

#### Copy catalogue (resolves Gherkin OQ-G1)

Exact strings. `{braces}` are data. Sentence case throughout. No exclamation marks. Gherkin steps that check a message should match these.

Authentication

| ID | Where | Copy |
|---|---|---|
| C-AUTH-0 | Card description | "Use the Google account you set up Eve with." |
| C-AUTH-BTN | Sign-in button | "Sign in with Google" (loading: "Opening Google…") |
| C-AUTH-NOTE | Under the card | "Only one Google account can open this dashboard." |
| C-AUTH-1 | Cancelled or failed at Google | "Sign-in didn't finish. Try again." |
| C-AUTH-2 | After session expiry | "Your session ended. Sign in with Google again to continue where you left off." |
| C-AUTH-OUT | Account menu item (r2) | "Sign out" |
| C-AUTH-OUT-ERR | Error toast when sign-out fails (r2) | "Couldn't sign out. Nothing changed. Try again." (the `C-ERR-2` pattern with the action "sign out") |
| C-AUTH-3 | Refused Google account | Title "This Google account can't open Eve" Text "You signed in as {email}. This dashboard opens only for the Google account it was set up with. Choose that account and try again." When the email isn't returned: "This dashboard opens only for the Google account it was set up with. Choose that account and try again." |

Home and setup checklist (r3)

| ID | Where | Copy |
|---|---|---|
| C-HOME-1 | Home page title and description | Title "Home". Description "What needs you, and what was sent today." (from the r0 inventory, now with an ID) |
| C-HOME-2 | Home body when the build has no cards yet and setup is done (r3; slice 5: show rule confirmed) | "Setup is done. Nothing needs you right now." Shown only in a build without Home's status, cap and spend cards, and only when samples awaiting review, Blocked Applications and Uncertain Submissions are all zero and `C-NOTIFY-1` isn't showing. The full product never shows it, because those cards are always there |
| C-SETUP-1 | Checklist card | Title "Set up Eve". Description "{n} of {total} done", where {total} is the number of items the card shows (6 in the full product, r4) |
| C-SETUP-2 | Checklist item 2 status when Anthropic isn't approved | "Needs Anthropic approved first" (r1 text, now with an ID) |

Global pause

| ID | Where | Copy |
|---|---|---|
| C-PAUSE-1 | Toast after pausing | "Automation paused. Running work stops within a minute." |
| C-PAUSE-2 | Banner while paused (r4: Gmail removed) | "Automation is paused. No discovery, document generation or submission runs until you resume." Action: "Resume automation" |
| C-PAUSE-3 | Toast after resuming | "Automation resumed." |
| C-CONFIRM-10 | Resume confirm (r4: Gmail removed) | Title "Resume automation?" Body "Discovery, document generation and submission start again under your current rules and today's cap." Buttons "Cancel", "Resume automation" |

Cost

| ID | Where | Copy |
|---|---|---|
| C-COST-1 | Banner when cost-paused | "Paid automation is paused because the next paid action would have taken this month's spend over USD {ceiling}. It resumes on its own at 00:00 WAT on {1 Nov 2026}. Your other pause setting is unchanged." Actions "Raise this month's ceiling", "See spend" |
| C-COST-2 | Cost card heading line | "USD {spent} of USD {ceiling} this month" |
| C-COST-3 | At 80% or more | "You've used {percent}% of this month's ceiling. Paid automation pauses before it goes over USD {ceiling}." |
| C-COST-4 | Home status card, cost-paused | "Resumes 00:00 WAT on {1 Nov 2026}, or when you raise this month's ceiling." |
| C-COST-5 | Settings ceiling row help | Default: "USD 50.00 is the monthly ceiling. Raising it applies to {October 2026} only." Raised: "Raised for {October 2026}. It returns to USD 50.00 on {1 Nov 2026}." |
| C-COST-6 | Status line on the 1st after a cost pause | "A new month started, so paid automation resumed." |
| C-COST-7 | Raise dialog help (r2: names the limit) | "You can raise it to at most USD 100.00. It applies until the end of {October 2026}, and on {1 Nov 2026} the ceiling returns to USD 50.00. If the new ceiling leaves room for the next paid action, paid automation resumes now." |
| C-COST-8 | Toast after raise | "This month's ceiling is now USD {ceiling}." |
| C-COST-9 | Raise dialog when no raise is possible (r2) | Ceiling already at the limit: "This month's ceiling is already USD 100.00, the most it can be. Paid automation resumes at 00:00 WAT on {1 Nov 2026}." Spend at or above USD 100.00: "This month's spend is USD {spent}, which is at or above the USD 100.00 limit, so the ceiling can't be raised. Paid automation resumes at 00:00 WAT on {1 Nov 2026}." Button "Close" |
| C-VAL-COST-1 | Empty | "Enter the new ceiling in USD." |
| C-VAL-COST-2 | Not a number, or more than 2 decimals | "Enter an amount like 60 or 62.50." |
| C-VAL-COST-3 | Not above the current ceiling (spend at or below the ceiling) | "Enter more than USD {ceiling}, this month's current ceiling." |
| C-VAL-COST-4 | Above the limit (r2: replaces "Enter USD 9,999.99 or less.") | "Enter USD 100.00 or less. That's the most this month's ceiling can be." |
| C-VAL-COST-5 | Not above this month's spend, when spend is already above the current ceiling (r2) | "This month's spend is already USD {spent}, above the current ceiling of USD {ceiling}. Enter more than USD {spent} so there's room for the next paid action." |
| C-CONFIRM-18 | Raise confirm | Title "Raise this month's ceiling to USD {new}?" Body "Paid automation can spend up to USD {new} in {October 2026}, USD {difference} more than now. On {1 Nov 2026} the ceiling returns to USD 50.00." Buttons "Cancel", "Raise ceiling" |

Activation Gate

| ID | Where | Copy |
|---|---|---|
| C-GATE-1 | Status before gate | "Automatic submission stays off until you approve your Career Profile, mark existing applications complete, and approve 5 sample Applications." |
| C-GATE-2 | Gate passed | "Activation Gate passed on {timestamp WAT}. You can turn on automatic submission." |
| C-GATE-3 | Enable refused | "Automatic submission can't be turned on yet. Still needed: {list}." List items: "approve your Career Profile", "mark existing applications complete", and for samples "approve 1 more sample Application" when n = 1 (r2), or "approve {n} more sample Applications" when n is 2 to 5. Items join with ", " and the last two with " and ". {n} is 5 minus the approved samples that reached Confirmed or Uncertain Submission |
| C-GATE-5 | Gate card help (r2) | "Only approved samples that reach a Confirmed or Uncertain Submission count. A sample that ends ineligible, duplicate or blocked doesn't count toward the 5." |
| C-GATE-4 | Status after enabling | "The assistant submits up to 5 Applications per WAT day. Pause any time." |
| C-GATE-6 | Existing applications requirement row (slice 5; changed 2026-10-30) | Row label "List jobs you've already applied to" (owner decision 2026-10-30, was "Existing applications marked complete"). While the step is incomplete the label itself is the link to `/existing-applications`, the same pattern as the "Career Profile approved" row, so the card keeps one link style and the row isn't read twice. No separate "Go to existing applications" link and no line under the row. Complete: plain label with its check, no link |
| C-GATE-7 | Retired (2026-10-30): the screen ships | Was the no-link line for a build without `/existing-applications`. Not rendered |
| C-CONFIRM-4 | Enable confirm | Title "Turn on automatic submission?" Body "The assistant will submit up to 5 Applications a day to eligible, strong-Match Job Postings without asking you first. You can pause it any time." Buttons "Cancel", "Turn on" |
| C-CONFIRM-3 | Approve sample | Title "Approve and submit this Application?" Body "This sends the Application to {company} now, with the documents and answers shown. It doesn't count toward the daily cap." Buttons "Cancel", "Approve and submit" |
| C-SAMPLE-1 | Result: confirmed | "Submitted to {company}. Confirmed by {evidence type}. {n} of 5 samples approved." |
| C-SAMPLE-2 | Result: uncertain | "The form was submitted but no confirmation was seen. It's now an Uncertain Submission and won't be retried." Link "Resolve it" |
| C-SAMPLE-2a | Result: uncertain, CAPTCHA after submit | "The form was submitted, then a CAPTCHA appeared, so no confirmation was seen. It's now an Uncertain Submission and won't be retried." Link "Resolve it" |
| C-SAMPLE-3 | Result: excluded | "Not submitted. This Job Posting has a violated Eligibility rule: {rule}." |
| C-SAMPLE-3a | Result: excluded, rule not named in the result (slice 5) | "Not submitted. This Job Posting breaks one of your Eligibility rules. Open its Eligibility panel to see which." Link "See Eligibility" (the posting detail's Eligibility panel) |
| C-SAMPLE-4 | Result: duplicate | "Not submitted. You already have an Application or existing application for requisition {requisitionId}." |
| C-SAMPLE-5 | Result: blocked | "Not submitted. It's now a Blocked Application: {reason label}." Link "Open Blocked Application" |
| C-SAMPLE-6 | Repeat approval | "This sample was already approved. It was submitted once." |
| C-SAMPLE-7 | Toast after reject | "Sample rejected. It wasn't submitted and doesn't count toward the 5." |
| C-SAMPLE-8 | Warning before approval | "This form has a required question with no Approved Answer: \"{question}\". Approving will block the Application instead of submitting it." Link "Add Approved Answer" |
| C-SAMPLE-9 | Under `C-SAMPLE-2` or `C-SAMPLE-2a` (r2) | "This counts toward the 5. {n} of 5 samples approved." |
| C-SAMPLE-10 | Under `C-SAMPLE-3`, `C-SAMPLE-4` or `C-SAMPLE-5`, and on its Approved-tab row (r2) | "This sample doesn't count toward the 5 because it wasn't submitted. {n} of 5 samples approved." Badge "Doesn't count" |
| C-SAMPLE-11 | Toast after marking a sample not submitted (r3) | Before the gate passes: "Marked as not submitted. This sample no longer counts toward the 5. {n} of 5 samples approved." After the gate passed: "Marked as not submitted. It no longer counts as a sample, but the Activation Gate stays passed." |
| C-SAMPLE-12 | Approved-tab row and sample page, sample marked not submitted (r3) | Badge "Doesn't count". Line "You marked this sample not submitted on {date WAT}, so it no longer counts toward the 5." |
| C-CONFIRM-8s | Mark a sample not submitted (r3) | Title "Mark this sample as not submitted?" Body before the gate passes: "Do this only if you're sure {company} didn't receive it. It will stop counting toward the 5, so you'll need {n} more sample Applications to pass the Activation Gate." ({n} = 1 reads "1 more sample Application", as in `C-GATE-3`) Body after the gate passed: "Do this only if you're sure {company} didn't receive it. It stops counting as a sample. The Activation Gate stays passed." Buttons "Cancel", "Mark not submitted" |
| C-SAMPLE-13 | Result: `not_submitted`, nothing was sent (slice 5) | Warning alert. Title "Not sent yet." Text "The assistant can't submit right now, so nothing went to {company}. This sample is still waiting for your review and doesn't count toward the 5. Try again later." When automation is paused, the text reads "Automation is paused, so nothing went to {company}. This sample is still waiting for your review. Approve it again after you resume automation." |
| C-SAMPLE-14 | Form answers panel heading (slice 5) | "Form answers" |
| C-SAMPLE-15 | Form answers panel help (slice 5) | "What the assistant will type into each field of {company}'s form. It fills nothing that isn't listed here." |
| C-SAMPLE-16 | Redacted sensitive value in the Answer cell (slice 5) | "Hidden. Sensitive answers aren't shown here." Screen readers hear "Answer hidden because it's sensitive." |
| C-SAMPLE-17 | Form answers panel, no planned answers (slice 5) | "This form asks nothing beyond your documents." |
| C-VAL-SAMPLE-1 | Reject reason empty | "Enter a reason for rejecting this sample." |
| C-EMPTY-7 | Approved tab empty (slice 5) | Title "No approved samples" Text "Samples you approve and submit show up here, with whether each one counts toward the 5." |
| C-EMPTY-8 | Rejected tab empty (slice 5) | Title "No rejected samples" Text "If you reject a sample, it shows up here with your reason. Nothing is sent for a rejected sample." |
| C-EMPTY-1 | No samples yet | Title "No samples yet" Text "The assistant prepares samples from eligible Job Postings once your Career Profile is approved and a Job Source is enabled or you paste a link." Action "Go to Career Profile" (shown only if not approved) |

Today's cap

| ID | Where | Copy |
|---|---|---|
| C-CAP-1 | Posting status, cap full | "Today's 5 automatic submissions are used." |
| C-CAP-2 | Count above 5 | "{n} of 5. A late confirmation counted toward the day it was submitted." |
| C-CAP-3 | Posting queued for tomorrow | Badge "Queued for tomorrow". Line "Today's 5 automatic submissions are used. This goes into tomorrow's queue and is ranked again with tomorrow's new Job Postings." |
| (removed) | C-CAP-4, "Skipped" for the cap | Removed in r1. A cap-refused posting is never shown as skipped. |
| C-CAP-5 | Cap card help | "Counts Confirmed Submissions sent automatically today (WAT). Manual Applications, approved samples and unresolved Uncertain Submissions don't count." |
| C-CAP-6 | Count at 5 | "Today's cap is reached. Automatic submission resumes at 00:00 WAT." |
| C-CAP-8 | Home cap card, postings queued | "{q} Job Posting(s) queued for tomorrow." Link "See them" (Ranked tab) |
| C-QUEUE-1 | Application status, first attempt queued for automatic submission (slice 5) | Badge "Queued". Line "Waiting in today's automatic queue. The assistant sends it under the daily cap, duplicate, same-company, closed-posting and pause rules." "Queued for tomorrow" (`C-CAP-3`), "Queued until you resume" (`C-LINK-8*`) and "Queued again" (`C-UNC-6`) replace it when they apply |
| C-CAP-9 | Ranked tab, postings queued | "Today's 5 automatic submissions are used. {q} eligible Job Posting(s) are queued for tomorrow and will be ranked again with tomorrow's new ones. Any that close before then are dropped." |

Pasted links

| ID | Where | Copy |
|---|---|---|
| C-VAL-LINK-1 | Empty input | "Paste a job link." |
| C-VAL-LINK-2 | Not http(s) URL | "Enter a full link that starts with https:// or http://." |
| C-LINK-1 | Toast after accept | "Checking the link. It goes through the same Eligibility, Match, duplicate and cap rules as discovered postings." |
| C-LINK-2 | Already saved | "You already have this Job Posting." Link "View it" |
| (removed) | C-LINK-3, C-LINK-4, disabled paste field while paused | Removed in r2. The field stays enabled while paused (r3 Candidate decision). |
| C-LINK-5 | Toast after accept, global pause on (r2) | "Checking the link. Automation is paused, so if it qualifies it waits in the queue until you resume." |
| C-LINK-6 | Toast after accept, cost pause on (r3: rewritten, the link isn't checked) | "Link saved. Checking it is a paid AI call, so it waits until the cost pause ends on {1 Nov 2026} or you raise this month's ceiling." |
| C-LINK-7 | Toast after accept, both pauses on (r3: rewritten) | "Link saved. It's checked when the cost pause ends, and it can't be submitted until you also resume automation." |
| C-LINK-8 | Posting held by the global pause (r2) | Badge "Queued until you resume". Line "Pasted while automation was paused. It's eligible and queued, and goes into the normal queue when you resume automation." |
| C-LINK-8a | Checked posting held by the cost pause (r3: rewritten; only for a posting checked before the cost pause began) | Badge "Queued until you resume". Line "It's eligible and queued. Paid automation is paused for cost, so it goes into the normal queue on {1 Nov 2026} or when you raise this month's ceiling." |
| C-LINK-8b | Checked posting held by both pauses (r3: rewritten) | Badge "Queued until you resume". Line "It's eligible and queued. It goes into the normal queue only when you resume automation and the cost pause ends. Resuming automation alone keeps it waiting." |
| C-LINK-9 | Help under the field, global pause only (r2; r3: global pause only) | "Automation is paused. You can still add links. They're checked now and submitted after the pause ends." |
| C-LINK-9a | Help under the field, cost pause on (r3) | "Paid automation is paused for cost. You can still add links. They're saved now and checked when the pause ends." |
| C-LINK-10 | Saved link, cost pause on (r3) | Badge "Waiting to be checked". Line "Saved on {date WAT} while paid automation was paused for cost. It hasn't been checked for Eligibility or Match yet. That happens on {1 Nov 2026}, or sooner if you raise this month's ceiling." |
| C-LINK-10a | Saved link after the global pause ends but the cost pause stays (r3) | Badge "Waiting to be checked". Line "Saved on {date WAT}. It's still waiting for the cost pause to end on {1 Nov 2026}, or for you to raise this month's ceiling. Resuming automation doesn't check it." |
| C-LINK-11 | Ranked tab notice and Home's Add a job link card, saved links waiting (r3) | "{q} saved link(s) aren't checked yet. They're checked when the cost pause ends, then ranked with the rest." Link "See them" |
| (help) | Under the field, not paused | "Greenhouse, Lever and Ashby forms can be submitted automatically. Other sites can be prepared as Manual Applications." |

Match (r4)

| ID | Where | Copy |
|---|---|---|
| C-MATCH-1 | Match panel rule line | "A strong core Match needs at least {threshold}% of the core responsibilities backed by a fact in your Career Profile, and no unmet mandatory requirement." ({threshold} is 70 unless the backend reports another value) |
| C-MATCH-2 | Match panel coverage line | "{covered} of {total} core responsibilities backed by a fact ({percent}%)." |
| C-MATCH-3 | Weak: unmet mandatory requirement | "Weak because a mandatory requirement isn't met: \"{requirement}\". No fact in your Career Profile covers it." With more than one: "Weak because {k} mandatory requirements aren't met, starting with \"{requirement}\". No fact in your Career Profile covers them." |
| C-MATCH-4 | Weak: coverage below the threshold | "Weak because only {percent}% of the core responsibilities are backed by a fact. It needs {threshold}%." |
| C-MATCH-5 | Weak: no core responsibilities found | "Weak because the assistant couldn't find any core responsibilities in this posting, so there's nothing to match against." |

Job Postings and skip reasons (also used in E3)

| ID | Where | Copy |
|---|---|---|
| C-SKIP-1 | Violated rule | "Excluded: violated {rule} rule." Rules: location, sponsorship, pay, hours, industry. Daily summary short form "violated {rule} rule" |
| C-SKIP-2 | Uncovered prerequisite | "Skipped: uncovered mandatory prerequisite \"{prerequisite}\"." Short form "uncovered mandatory prerequisite" |
| C-SKIP-3 | Unsupported system | "Not submitted automatically: {system} isn't a supported Application System. You can prepare it as a Manual Application." Short form "unsupported Application System" |
| C-SKIP-4 | Weak Match | "Skipped: core Match isn't strong enough." Short form "weak core Match" |
| C-SKIP-4a | No core responsibilities found (r4) | "Skipped: no core responsibilities found in the posting, so the Match can't be checked." Short form "no core responsibilities found" |
| C-SKIP-5 | Duplicate | "Skipped: you already applied to this requisition." Short form "duplicate requisition" |
| C-SKIP-6 | Same-company hold | "Held for your review: you have an active Application at {company}." |
| C-SKIP-7 | Queued posting closed | "Dropped: the Job Posting closed before a slot opened." Short form "posting closed" |
| C-SKIP-8 | Declined same-company posting (r2) | Badge "Declined". Line "Dropped: you declined it at same-company review on {date WAT}. It won't be submitted, even if it's found again." Short form "declined at same-company review" |
| C-ELIG-1 | Sponsorship row, remote posting | Badge "Not applicable". Line "Remote from Nigeria, so sponsorship doesn't apply." |
| C-EMPTY-2 | Ranked tab empty, first run | Title "No Job Postings yet" Text "Discovery runs every day at 08:00 WAT across your enabled Job Sources. You can also paste a job link." Action "Choose Job Sources" |
| (zero) | Ranked tab empty, later | Title "Nothing eligible right now" Text "No current Job Posting passes Eligibility with a strong core Match. Skipped ones are on the Skipped and excluded tab." |
| (zero) | Search no result | Title "No matches" Text "Nothing matches \"{query}\"." Action "Clear search" |
| (eligibility) | Unverified supporting text | "The posting doesn't say." |

Documents

| ID | Where | Copy |
|---|---|---|
| C-DOC-1 | Cover letter uploaded | "Uploaded with the Application." |
| C-DOC-2 | Not uploaded | "Not uploaded. The form had no cover letter field. Stored here for your records." |
| C-DOC-3 | Validation blocked | Title "Document blocked" Text "The {resume or cover letter} included a claim with no matching Career Profile fact, so this Application didn't go ahead." Optional line "Claim: \"{claim}\"" |
| C-DOC-4 | No documents | Title "No Tailored Documents yet" Text "Each Application gets its own resume and cover letter, generated from your approved Career Profile." |
| C-DOC-5 | Status badge, `prepared` and `documents_ready` (FE4-2, placeholder adopted) | "Prepared for you" |
| C-DOC-6 | Status badge, `generating` (FE4-2, placeholder adopted) | "Generating" |
| C-DOC-7 | Status badge, `documents_blocked` (FE4-2, placeholder adopted) | "Document blocked" |
| C-DOC-8 | Status badge, `documents_failed` (FE4-2, placeholder adopted) | "Not generated" |
| C-DOC-11 | Ranked posting action (FE4-8, placeholder adopted) | "Prepare documents". Accessible name "Prepare documents for {role} at {company}" |
| C-DOC-12 | Documents section, `prepared` with no documents yet | "No documents yet. Generate a resume and cover letter for this posting from your approved Career Profile." |
| C-DOC-13 | Generate buttons (FE4-6, placeholder adopted) | First run: "Generate documents" (loading "Starting…"). After a failure: "Generate again" |
| C-DOC-14 | Status line while generating (FE4-7) | "Writing your resume and cover letter. This usually takes under a minute." |
| C-DOC-15 | Empty document tab (FE4-5, placeholder adopted) | "No resume for this Application yet." / "No cover letter for this Application yet." |
| C-DOC-16 | PDF preview failed to load (FE4-4, placeholder adopted) | "The preview couldn't load. The downloads below still work." Action "Try again" |
| C-DOC-17 | Documents table, fourth column header (FE4-9, placeholder adopted) | "Cover letter status" |
| C-DOC-20 | `failure: not_approved` (FE4-3) | "Documents weren't generated: Anthropic isn't approved, so nothing was sent." Action "Review and approve" (link to `/privacy#ai-provider`) |
| C-DOC-21 | `failure: not_configured` | "Documents weren't generated: the Anthropic API key is missing on the server, so nothing was sent. Add it to the server's environment, then generate again." |
| C-DOC-22 | `failure: provider_error` | "Documents weren't generated: Anthropic didn't answer. Try again in a few minutes." Action "Generate again" |
| C-DOC-23 | `failure: invalid_output` | "Documents weren't generated: Anthropic's reply couldn't be turned into a resume and cover letter, so nothing was kept. Generate again." Action "Generate again" |
| C-DOC-24 | `failure: timed_out` | "Documents weren't generated: Anthropic took too long. Try again in a few minutes." Action "Generate again" |
| C-DOC-25 | `failure: no_career_profile` | "Documents weren't generated: you don't have an approved Career Profile yet." Action "Go to Career Profile" |
| C-DOC-26 | `failure: render_check_failed` | "Documents weren't generated: the PDF's text didn't match what was written, so it wasn't kept. Generate again." Action "Generate again" |
| C-DOC-27 | Any other `failure` value | "Documents weren't generated. Generate again." Action "Generate again" |
| C-DOC-28 | `failure: storage_error` (name pending, OQ-D34), server storage, like `C-PROFILE-10` | "Couldn't save your documents on the server. Nothing was lost; try again later." Then the muted line "Your Career Profile and this posting are fine. The server's storage needs fixing, so another try may fail the same way until it is." Action "Generate again" |
| C-DOC-29 | `failure: interrupted` (name pending, OQ-D34), generation cut off by a server restart | "Documents weren't generated: the server restarted while they were being written. Nothing was lost." Action "Generate again" |
| C-DOC-30 | `409 contact_details_missing` | "Add your name to your contact details before generating documents. Nothing was sent." |
| C-DOC-31 | Link with `C-DOC-30` (FE4-9, placeholder adopted) | "Add contact details" (link to `/settings#contact`) |

Blocked Applications

| ID | Reason label | Detail copy |
|---|---|---|
| C-BLOCK-1 | Missing Approved Answer | "The form asks \"{question}\" and you have no Approved Answer for it. Nothing was guessed." |
| C-BLOCK-1a | Missing Approved Answer | "The form asks a sensitive question, \"{question}\", and you have no Approved Answer for it. Nothing was inferred." |
| C-BLOCK-1b | Missing Approved Answer | "The form asks for your current salary and you haven't approved a current-salary answer." |
| C-BLOCK-1c | Missing Approved Answer | "The form asks \"{question}\", which your gross-salary policy doesn't cover." |
| C-BLOCK-2 | Login | "The form needs you to sign in to an account. The assistant doesn't sign in or create accounts." |
| C-BLOCK-3 | Email verification | "The form asks to verify an email address. The assistant doesn't complete verification." |
| C-BLOCK-4 | CAPTCHA | "The form shows a CAPTCHA. The assistant doesn't solve CAPTCHAs." |
| C-BLOCK-5 | Assessment | "The form includes an assessment: \"{title}\". Only you can take it." |
| C-BLOCK-6 | Same-company review | "You have an active Application at {company} for {other role}. Approve this one to submit it under the normal rules." |
| C-BLOCK-7 | Declaration | "The form asks you to sign a declaration: \"{text}\". Only you can sign it." |
| C-BLOCK-8 | Personal data request | "The form asks for \"{field}\", which a job application doesn't need. Nothing was entered." |
| C-BLOCK-10 | Automation couldn't complete the form | "The assistant stopped before the submit button, so the employer received nothing. Apply yourself with the prepared documents, then mark it completed manually. The assistant won't try this form again." |
| C-BLOCK-10a | Sub-reason: budget used up | "It used up its time or effort limit for this form before every field was filled." |
| C-BLOCK-10b | Sub-reason: redirected off the employer's site | "The form sent the browser to {host}, which isn't the employer's application site." Fallback without host: "The form sent the browser away from the employer's application site." |
| C-BLOCK-10c | Sub-reason: submit attempt stopped | "Something on the page tried to submit the form early. The assistant stopped it." |
| C-BLOCK-10d | Sub-reason: field value didn't match | "The \"{field}\" field didn't hold the value the assistant set, so it didn't submit." Fallback without label: "A field didn't hold the value the assistant set, so it didn't submit." |
| C-BLOCK-9 | After adding the answer | "Answer saved. This Application goes back to automatic submission and counts toward the cap on the day it's sent." |
| C-CONFIRM-5 | Mark completed manually | Title "Mark as completed manually?" Body "Use this after you've applied on the employer site yourself. It becomes a Manual Application and doesn't count toward the daily cap." Buttons "Cancel", "Mark completed" |
| C-BLOCK-14 | Refused return to automatic submission, seventh reason (r2) | "This Application can't go back to automatic submission. The assistant couldn't complete this form, so it won't try again. Apply yourself with the prepared documents, then mark it completed manually." |
| C-CONFIRM-6 | Approve same-company | Title "Submit to {company} again?" Body "You already have an active Application there. This one will be submitted under the normal rules and counts toward the daily cap." Buttons "Cancel", "Approve submission" |
| (button) | Same-company card action (r2) | "Decline posting". Accessible name "Decline posting, {role} at {company}" |
| C-CONFIRM-19 | Decline same-company (r2) | Title "Decline {role} at {company}?" Body "It won't be submitted, and it stays declined if the assistant finds it again. You can't approve it later. Your reason is saved with it." Field "Why are you declining it?" (required), help "Saved with the posting so you can see it later." Buttons "Cancel", "Decline posting" (destructive) |
| C-VAL-DECLINE-1 | Decline reason empty or only spaces (r2) | "Enter a reason for declining this posting." |
| C-VAL-DECLINE-2 | Decline reason over 500 characters (r2) | "Keep the reason under 500 characters." |
| C-BLOCK-11 | Toast after decline (r2) | "Declined {role} at {company}. It won't be submitted." |
| C-BLOCK-12a | Decline refused: already declined (r2) | Toast "This posting was already declined on {date WAT}. The first reason is kept." |
| C-BLOCK-12b | Decline refused: already approved (r2) | Toast "This posting was already approved for submission, so it can't be declined now." |
| C-BLOCK-12c | Decline failed (r2) | Error toast "Couldn't decline this posting. Nothing changed. Try again." (the `C-ERR-2` pattern) |
| C-BLOCK-12d | Approve refused: already declined (r2) | Inline "You declined this posting on {date WAT}, so it can't be approved." |
| C-BLOCK-13 | Declined posting detail and Application history (r2) | Badge "Declined". Line "You declined this at same-company review on {date WAT}." Then "Your reason:" and the stored reason as plain text in a quote block |
| C-EMPTY-3 | Empty list | Title "No Blocked Applications" Text "When a form needs an answer, sign-in, CAPTCHA or assessment from you, or the assistant can't finish it, it shows up here and you get an email." |
| (toast) | After mark completed | "Recorded as a Manual Application." |

Uncertain Submissions

| ID | Where | Copy |
|---|---|---|
| C-UNC-1 | Card and evidence card (r4: no email check) | "The form was submitted on {time WAT}, but no confirmation page or application ID was seen. The assistant won't retry it. Check your email or the employer site, then mark it." |
| C-UNC-5 | Card and evidence card, CAPTCHA after submit | "The form was submitted on {time WAT}, then a CAPTCHA appeared. The assistant doesn't solve CAPTCHAs, so it couldn't see a confirmation page. It won't retry. Check your email or the employer site, then mark it." |
| C-UNC-2 | Toast after confirmed | "Marked as a Confirmed Submission. It counts toward {date}." |
| C-UNC-3 | Toast after not submitted (r2: rewritten) | "Marked as not submitted. It doesn't count toward the cap. It's back in the queue for one more attempt." |
| C-UNC-3a | Toast after not submitted, fresh attempt (r2) | "Marked as not submitted. The assistant won't try it again." |
| C-UNC-4 | Resolved elsewhere | "This was already resolved: {status}." |
| C-UNC-4a | Resolved elsewhere, `409` without the current status (slice 5) | "This was already resolved somewhere else. The page now shows its current status." |
| C-UNC-6 | Status line, "Queued again" (r2) | Badge "Queued again". Line "You marked this not submitted on {date WAT}. It's back in the automatic queue for one more attempt, under the usual cap, duplicate, same-company, closed-posting and pause rules." |
| C-UNC-8 | Card and evidence card, fresh attempt with no confirmation (r2) | "This was the one more attempt after you marked it not submitted. The form was submitted on {time WAT}, but again no confirmation was seen. The assistant won't retry it. Check your email or the employer site, then mark it." |
| C-UNC-9 | Status line, final "Not submitted" (r2) | Badge "Not submitted". Line "Not submitted. The assistant won't try this one again. You can still apply on the employer site yourself." |
| C-UNC-10 | Status line, sample marked not submitted (r3) | Badge "Not submitted". Line "You marked this sample not submitted on {date WAT}. It doesn't count toward the 5, and the assistant won't send it again on its own. You can still apply on the employer site yourself." |
| C-CONFIRM-7 | Mark confirmed | Title "Mark as confirmed?" Body "Do this only if you've seen proof the employer received it. It will count toward {submission date}, even if that day goes over 5." Buttons "Cancel", "Mark confirmed" |
| C-CONFIRM-8 | Mark not submitted (r2: body rewritten) | Title "Mark as not submitted?" Body "Do this only if you're sure the employer didn't receive it. It goes back to the automatic queue for one more attempt, which still follows the daily cap, duplicate, same-company, closed-posting and pause rules. If that attempt also gets no confirmation, it becomes an Uncertain Submission again and won't be retried." Buttons "Cancel", "Mark not submitted" |
| C-CONFIRM-8a | Mark not submitted, fresh attempt (r2) | Title "Mark as not submitted?" Body "This was already the one more attempt. If you mark it not submitted, the assistant won't try it again. You can still apply on the employer site yourself." Buttons "Cancel", "Mark not submitted" |
| C-EMPTY-4 | Empty | Title "No Uncertain Submissions" Text "If a form is submitted without confirmation, it waits here for you to check." |

Outcomes (r4: manual only; Unmatched Messages and Gmail copy moved to the Post-MVP appendix)

| ID | Where | Copy |
|---|---|---|
| C-OUT-1 | No Outcomes | "No Outcomes yet." |
| (toast) | After record or edit | "Outcome saved." |

AI provider

| ID | Where | Copy |
|---|---|---|
| C-AI-1 | Home alert, not approved | "Anthropic isn't approved yet, so no career data is processed. Resume drafting, documents and matching wait until you approve it." Action "Review and approve" |
| C-AI-2 | Card heading | "AI provider: Anthropic (paid API)" |
| C-AI-3 | Terms summary | "Training: Anthropic doesn't train on API inputs and outputs by default. Thumbs-up or thumbs-down feedback is kept for 5 years and may be used." / "Retention: inputs and outputs are deleted within 30 days, except content flagged under Anthropic's Usage Policy, which can be kept up to 2 years." / "What's sent: your resume, Career Profile, Approved Answers and Job Posting analysis that includes career data. Nothing goes to Anthropic until you approve." |
| C-AI-4 | Source line | "Summary of Anthropic's published terms, checked {16 Oct 2026}." Links "Training terms", "Retention terms" (open in a new tab) |
| C-CONFIRM-15 | Approve Anthropic | Title "Approve Anthropic?" Body "Your resume, Career Profile, Approved Answers and Job Posting analysis will be sent to Anthropic under the terms shown. These terms are recorded with your approval." Buttons "Cancel", "Approve Anthropic" |
| C-AI-5 | Approved card (r3: no repeated labels) | "Anthropic approved on {date}." then, each as its own line, the recorded `trainingLine` and `retentionLine` exactly as stored. They already start with "Training:" and "Retention:" and end with a full stop, so nothing is added around them |
| (removed) | C-VAL-AI-1 to C-VAL-AI-3 | Removed in r1. There is no provider picker or terms form to validate. |

Career Profile

| ID | Where | Copy |
|---|---|---|
| C-PROFILE-1 | Upload disabled (r3: adds the action) | "Approve Anthropic before uploading your resume." Action "Review and approve" (outline link to `/privacy#ai-provider`) |
| C-PROFILE-UP-1 | Drop zone button (r3) | "Choose resume". After a refusal or failure: "Choose another file" for `C-PROFILE-4` to `C-PROFILE-4d` and `C-VAL-PROFILE-1`, "Try again" for `C-PROFILE-4e`, `C-PROFILE-10`, `C-PROFILE-11` and `C-ERR-2` |
| C-PROFILE-UP-2 | Drop zone button while the file uploads (r3) | "Uploading…" |
| C-PROFILE-UP-3 | Drop zone text (r3) | "Drop your resume here. PDF or DOCX, up to 5 MB and 20 pages." |
| C-PROFILE-2 | Drafting | "Drafting your Career Profile from {filename}…" |
| C-PROFILE-3 | Draft notice | "This is a draft. Nothing in it is used for documents or answers until you approve it. Check every fact: documents can only claim what's here." |
| C-PROFILE-4 | Refused: no usable text (r3: second sentence added) | "Couldn't draft a Career Profile from this file. It has no text the assistant can read, which usually means it's a scan or an image. Upload a PDF or DOCX with selectable text." Fallback when no reason is known: the first sentence only. Action "Choose another file" |
| C-PROFILE-4a | Refused: PDF over 20 pages (r3) | "This PDF has more than 20 pages, the limit for a resume, so nothing was sent. Upload a shorter version without portfolios or case studies." |
| C-PROFILE-4b | Refused: over 60,000 characters (r3) | "This resume has more than 60,000 characters of text, so nothing was sent. Cut it down to the roles and facts you want employers to see, then upload it again." |
| C-PROFILE-4c | Refused: Word file over a DOCX limit (r3) | "This Word file is too big to open safely once unpacked, so nothing was sent. Large images or embedded files usually cause this. Remove them or save it as a PDF, then upload it again." |
| C-PROFILE-4d | Refused: parsing took too long or used too much memory (r3) | "This file took too long to read, so nothing was sent. Save it again as a PDF from your word processor, then upload it again." |
| C-PROFILE-4e | Drafting failed: Anthropic's reply was unusable, or no fact matched the resume (r3) | "Couldn't draft a Career Profile from this resume. Anthropic's reply had no facts the assistant could match to your resume text. Try again, or upload a version with plainer formatting." Action "Try again" |
| C-PROFILE-10 | Upload or drafting failed: server storage (r3, adopts the contract message) | "Couldn't save your resume on the server. Nothing was sent to Anthropic. Try again later." Action "Try again" |
| C-PROFILE-10a | Under `C-PROFILE-10` (r3) | "Your file is fine. The server's storage needs fixing, so another try may fail the same way until it is." |
| C-PROFILE-11 | Drafting failed: Anthropic error or timeout (r3) | "Couldn't reach Anthropic to draft your Career Profile, so no draft was made. Your file is fine. Try again in a few minutes." Action "Try again" |
| C-PROFILE-12 | Anthropic API key missing on the server (r3) | "Resume drafting isn't set up on the server yet: the Anthropic API key is missing. Nothing was sent. Add the key to the server's environment, then try again." |
| C-PROFILE-14 | Upload or draft save while drafting runs (r3) | "Your Career Profile is still being drafted from {filename}. Wait for it to finish, then try again." Without a filename: "Your Career Profile is still being drafted. Wait for it to finish, then try again." |
| C-PROFILE-15 | Upload while a draft version exists (r3) | "You already have draft version {n}. Approve or discard it before uploading a new resume." Link "Go to the draft" |
| C-PROFILE-16 | Read-only view, unknown version (r3) | Title "Version not found" Text "Career Profile version {n} doesn't exist." Action "Back to Career Profile" |
| C-PROFILE-17 | Info alert above the facts on the draft view, drafting `failureReason: "draft_exists"` (QA-2B-03) | "Your resume {filename} wasn't used, because you saved edits first. To draft from the resume instead, discard this draft and upload the resume again." Action "Discard draft" (link, opens `C-CONFIRM-17`). Without a filename: "Your resume wasn't used, because you saved edits first. To draft from the resume instead, discard this draft and upload the resume again." |
| C-PROFILE-H1 | Version history row dates (r3) | "Created {date}" and, when approved, " · Approved {date}" |
| C-PROFILE-H2 | Back link above a read-only version (r3) | "Back to Career Profile" |
| C-PROFILE-Q1 | Label above every section and fact quote (r3) | "From your resume" (visible, 12px muted, above the quote block) |
| C-PROFILE-Q2 | In place of a quote, Candidate-written or edited text (r3) | "Written by you" |
| C-PROFILE-23 | Dropped items line (r3, decision 2026-10-18: covers both reasons) | "The assistant left out {d} fact(s) or heading(s) it couldn't match to your resume: the quoted text wasn't in your resume, or it didn't contain every number, date, title, employer and name they stated. If something from your resume is missing below, add it with Edit Career Profile." |
| C-PROFILE-5 | Approved | "Approved on {date}. Tailored Documents use only these facts." |
| C-VAL-PROFILE-1 | Wrong file | "Upload a PDF or DOCX resume up to 5 MB." |
| C-PROFILE-6 | Draft version notice | "Version {n} is a draft. Version {n-1} stays in use until you approve this one. Applications already sent keep the version they used." |
| C-PROFILE-7 | Status line while a draft exists | "In use: version {n-1}, approved {date}." |
| C-VAL-PROFILE-2 | Empty fact | "Enter the fact or remove it." |
| C-CONFIRM-16 | Approve a later version | Title "Approve version {n}?" Body "New Tailored Documents will use version {n} only. Applications already sent keep the version they used." Buttons "Cancel", "Approve version {n}" |
| C-CONFIRM-17 | Discard draft (r4: version 1 body, QA-2B-04) | Version 2 and later: title "Discard draft version {n}?" Body "Your edits are deleted. Version {n-1} stays in use." Version 1: title "Discard draft version 1?" Body "This draft is deleted. You have no approved Career Profile yet, so upload your resume again to draft a new one." Buttons "Cancel", "Discard draft" |
| (toast) | After saving a draft | "Draft version {n} saved. Approve it to use it." |
| (toast) | After approving a version | "Version {n} approved. New Tailored Documents use it." |
| C-CONFIRM-1 | Approve profile | Title "Approve your Career Profile?" Body "Every Tailored Document will be built from these facts only." Buttons "Cancel", "Approve" |

Approved Answers and settings

| ID | Where | Copy |
|---|---|---|
| C-ANS-1 | Empty | Title "No Approved Answers yet" Text "A required question without an Approved Answer blocks the Application. Add the ones you know now." Action "Add answer" |
| C-ANS-2 | Sensitive section help | "Used only where a form asks. If a sensitive question has no answer here, the Application is blocked. Nothing is inferred." |
| C-ANS-3 | Gross-salary help | "Entered when a form asks for expected gross salary. Questions this policy doesn't cover block the Application." |
| C-ANS-4 | Preferred net help | "Your target take-home pay. Kept for reference and never entered into a gross-salary field." |
| C-ANS-5 | Current salary help | "Leave empty to keep it private. Forms that require it will be blocked." |
| C-VAL-ANS-1 | Empty value | "Enter an answer." |
| C-VAL-ANS-2 | Empty custom question | "Enter the question as the form asks it." |
| C-VAL-ANS-3 | Skill years, empty skill name (r3) | "Enter the skill." |
| C-VAL-ANS-4 | Profile links, a line that isn't a link (r3) | "Enter each link on its own line, starting with https:// or http://." |
| C-ANS-6 | Answer already exists, shown under the topic or question field (r3) | "You already have an Approved Answer for this question. Edit that one instead." Link "Edit it" (opens that answer's sheet) |
| C-ANS-7 | Gross-salary policy card, empty (r3) | "No policy yet. Forms that ask for expected gross salary will be blocked." |
| C-ANS-8 | Preferred pay (net) card, empty (r3) | "Not set. It's only for your reference, so nothing is blocked without it." |
| C-ANS-9 | Profile links help (r3) | "One link per line, for example your GitHub and LinkedIn." |
| C-ANS-10 | Relocation willingness options (r3) | Legend "Are you willing to relocate?" Options "Yes, with employer visa sponsorship" and "No". The stored value is the option label |
| C-ANS-11 | Answer row meta (r3) | "Last edited {date}" |
| C-VAL-SAL-1 | Salary amount empty or not a number (r3) | "Enter an amount like 48000 or 4000.50." |
| C-VAL-SAL-2 | Salary amount zero or negative (r3, decision 2026-10-18) | "Enter an amount greater than 0." |
| C-VAL-SAL-3 | Salary amount with more than 2 decimals (r3, decision 2026-10-18) | "Use at most 2 decimal places, like 4000.50." |
| C-VAL-SAL-4 | Salary amount over the maximum (r3) | "Enter 100,000,000 or less." |
| C-CONFIRM-14 | Delete answer | Title "Delete this Approved Answer?" Body "Forms that ask this question will be blocked until you add it again." Buttons "Cancel", "Delete answer" |
| C-SET-1 | Work authorization help | "Location and work authorization questions are answered truthfully from these settings. Sponsorship need is always answered Yes." |
| C-VAL-SET-1 | Work authorization empty (r3) | "Enter where you're authorized to work, for example \"none outside Nigeria\"." |
| C-VAL-SET-2 | Work authorization over 200 characters (r3) | "Keep it under 200 characters." |
| C-SET-2 | Hours help | "Postings that require regular work ending after this time are excluded. Unstated hours are marked Unverified." |
| C-SET-3 | Settings section heading (FE4-1, placeholder adopted) | "Contact details" |
| C-SET-4 | Contact details help (FE4-1) | "These head every resume and cover letter. They're added after writing and are never sent to Anthropic." |
| C-SET-5 | Name field (FE4-1, placeholder adopted) | Label "Full name", marked "Required" |
| C-SET-6 | Contact lines field (FE4-1) | Label "Contact lines". Help "Up to 4 lines, such as your city, email, phone and a profile link." Each line is its own input with "Add line" and "Remove line {k}" |
| C-VAL-SET-3 | Name empty (FE4-1, placeholder adopted) | "Enter your name." |
| C-VAL-SET-4 | Name or a contact line over 120 characters (FE4-1) | Name: "Use 120 characters or fewer for your name." Line: "Use 120 characters or fewer on each line." |
| C-VAL-SET-5 | More than 4 contact lines (FE4-1, placeholder adopted) | "Use at most 4 lines." ("Add line" is disabled at 4, so this shows only for a backend refusal) |
| (toast) | Saved | "Saved." |

Existing applications and Job Sources

| ID | Where | Copy |
|---|---|---|
| C-EXIST-1 | Empty | Title "No existing applications recorded" Text "Add every role you've already applied to so the assistant doesn't apply twice. If there are none, mark this step complete." |
| C-EXIST-2 | Step done | "Marked complete on {date}." |
| C-CONFIRM-2 | Mark step complete | Title "Mark existing applications complete?" Body "This is needed before automatic submission can be turned on. You can still add more later." Buttons "Cancel", "Mark complete" |
| C-VAL-EXIST-1 | Missing field | "Enter the company." / "Enter the role." / "Enter the employer application URL." / "Enter the date you applied." |
| (toast) | After adding one | "Existing application added." |
| C-EXIST-3 | Already recorded (r2) | "You already recorded this application: {role} at {company}, applied {date}. Nothing new was added." Link "View it" |
| C-EXIST-4 | Page title and description (2026-10-30) | Title "Existing applications". Description "Jobs you applied to before Eve, so it never applies to them twice." |
| C-EXIST-5 | Add form heading and mobile sheet title (2026-10-30) | "Add existing application" |
| C-EXIST-6 | Requisition ID help (2026-10-30) | "Leave it empty if the posting didn't show one." |
| C-EXIST-7 | Table cell, no requisition ID (2026-10-30) | "None" (muted) |
| C-EXIST-8 | Step not complete (2026-10-30) | "Not marked complete. Automatic submission stays off until you mark it." |
| C-VAL-EXIST-2 | Malformed URL or date (2026-10-30) | URL: "Enter a full link that starts with https:// or http://." Date: "Enter a real date." Backend `400 bad_request` (field unknown): "Check the employer application URL and the date applied." |
| C-SRC-1 | Empty | Title "No Job Sources yet" Text "Add employer job boards or remote-job boards. Each must be verified for permitted use before you enable it." Action "Add Job Source" |
| C-SRC-2 | Verified | "Verified {date}: {basis}" |
| C-SRC-3 | Enable refused | "Verify this Job Source for permitted use before enabling it." Link "Mark verified" |
| C-SRC-4 | Not verified | "Not verified" |
| C-VAL-SRC-1 | Missing field | "Enter the verification date." / "Enter the basis for permitted use." |
| C-SRC-5 | Employer list card help (r4) | "Companies on Greenhouse, Lever or Ashby that hire senior frontend or lead roles remotely. The assistant checks their job boards every morning once you approve the list." |
| C-SRC-6 | Employer list status, not approved (r4) | "Not approved yet. The daily 08:00 WAT discovery stays off until you approve this list. Pasted links still work." |
| C-SRC-7 | Employer list status, approved (r4) | "Approved on {date}. Discovery checks these {n} companies every day at 08:00 WAT." |
| C-SRC-8 | Home status card, list not approved (r4) | "Daily discovery is off until you approve the employer list." Link "Review the list" |
| C-SRC-9 | Toast after approval (r4) | "Employer list approved. Discovery starts at 08:00 WAT." |
| C-CONFIRM-20 | Approve employer list (r4) | Title "Approve this employer list?" Body "The assistant will check these {n} companies' job boards every day at 08:00 WAT and apply to eligible, strong-Match roles under your rules." Buttons "Cancel", "Approve list" |

Data and privacy

| ID | Where | Copy |
|---|---|---|
| C-DATA-1 | Retention help (r4: manual only) | "Application records, documents, answers and Outcomes stay until you delete them. Nothing is deleted automatically." |
| C-DATA-2 | Minimal records help | "After detailed records are deleted, a minimal record (company, URL, requisition ID, date, final status) stays so the assistant never applies to the same requisition twice. Clear it to allow a new Application." |
| C-DATA-3 | Minimal record view | "Detailed records were deleted on {date}. This minimal record still blocks duplicate Applications." |
| C-DATA-4 | Toast after delete | "Detailed records deleted for {n} Application(s)." |
| C-DATA-5 | Toast after clear | "Record cleared. This requisition is no longer blocked." |
| C-DATA-6 | Email link to deleted record | "The documents and answers for this Application were deleted on {date}." |
| C-CONFIRM-11 | Delete one | Title "Delete detailed records?" Body "This deletes the Application record, documents, answers and Outcomes for {role} at {company}. A minimal record stays to prevent duplicates. This can't be undone." Buttons "Cancel", "Delete records" |
| C-CONFIRM-12 | Delete bulk | Title "Delete detailed records for {n} Applications?" Body "Documents, answers and Outcomes are deleted. Minimal records stay to prevent duplicates. This can't be undone." Buttons "Cancel", "Delete records" |
| C-CONFIRM-13 | Clear record | Title "Clear this record?" Body "The assistant could then apply to requisition {requisitionId} at {company} again." Buttons "Cancel", "Clear record" |
| C-EMPTY-6 | No minimal records | "No minimal records." |

Notifications (r4)

| ID | Where | Copy |
|---|---|---|
| C-NOTIFY-1 | Home warning alert, latest notification failed to send | Title "An email didn't send" Text "The {email type} email from {time WAT} couldn't be sent from your Gmail account. Nothing was resubmitted or changed. If this keeps happening, check the Gmail app password in the server's environment." Link "See what wasn't sent". {email type} is one of "Confirmed Submission", "Blocked Application", "daily summary", "cost pause" |

General errors

| ID | Where | Copy |
|---|---|---|
| C-ERR-1 | Page load failed | "Couldn't load this page." Action "Try again" |
| C-ERR-2 | Action failed | "Couldn't {action}. Nothing changed. Try again." |
| C-ERR-3 | Unknown id | Title "Not found" Text "This {Application or Job Posting} doesn't exist or its records were cleared." Action "Back to {list}" |
| C-ERR-4 | Polling timed out | "This is taking longer than usual. Refresh later to see the result." |

### Style decisions

The existing system stays: shadcn `base-nova` on Base UI, the neutral palette in `apps/web/src/app/styles/index.css`, Inter, `--radius: 0.625rem`, light and dark themes with the existing toggle. No new brand colour. The additions are status-text shades that make the existing status tokens pass WCAG AA as text (the base `--success` and `--warning` don't).

#### Typography

- One family: Inter (already loaded via `--font-inter`), fallback `system-ui, sans-serif`. Mono: `ui-monospace, "SF Mono", Menlo, Consolas, monospace` for requisition IDs, fact IDs, application IDs and URLs.
- `font-variant-numeric: tabular-nums` on counts, money, dates and table numbers.
- Scale (rem, fixed):

| Role | Size / line height | Weight | Tailwind |
|---|---|---|---|
| Page title (h1) | 24px / 32px | 700, tracking -0.025em | `text-2xl font-bold tracking-tight` (existing AppShell) |
| Section heading (h2) | 18px / 28px | 600 | `text-lg font-semibold` |
| Card title (h3) | 16px / 24px | 600 | `text-base font-semibold` |
| Body | 14px / 20px | 400 | `text-sm` |
| Label, table header | 14px / 20px | 500 | `text-sm font-medium` |
| Meta, help, badge | 12px / 16px | 400 (badge 500) | `text-xs` |
| KPI number | 30px / 36px | 600, tabular | `text-3xl font-semibold tabular-nums` |
| Mono ID | 13px / 20px | 400 | `font-mono text-[13px]` |

- Quoted posting and email text: 14px body, `border-l-2 border-border pl-3 text-muted-foreground`, max width 72ch.

#### Colour

Existing tokens with sRGB equivalents (computed from the OKLCH values in `index.css`):

| Role | Token | Light | Dark |
|---|---|---|---|
| Background | `--background` | #ffffff | #0a0a0a |
| Card | `--card` | #ffffff | #171717 |
| Foreground | `--foreground` | #0a0a0a | #fafafa |
| Primary (buttons, active nav, focus target) | `--primary` | #171717 | #e5e5e5 |
| Secondary / muted surface | `--secondary`, `--muted` | #f5f5f5 | #262626 |
| Muted text | `--muted-foreground` | #737373 | #a1a1a1 |
| Border, input | `--border`, `--input` | #e5e5e5 | white 10% / 15% |
| Focus ring | `--ring` | #a1a1a1 | #737373 |
| Danger | `--destructive` | #e7000b | #ff6467 |
| Success | `--success` | #00a63e | #05df72 |
| Warning | `--warning` | #ff6900 | #ff8904 |
| Info | `--info` | #155dfc | #51a2ff |

Add to `:root` only (dark values already pass as text on dark surfaces):

| New token | OKLCH | Hex | Contrast |
|---|---|---|---|
| `--success-text` | `oklch(0.52 0.15 149.214)` | #007f33 | 5.13:1 on white, 4.58:1 on success/10 tint |
| `--warning-text` | `oklch(0.55 0.16 47.604)` | #b84b00 | 5.16:1 on white, 4.64:1 on warning/10 tint |
| `--destructive-text` | `oklch(0.505 0.2 27.325)` | #bc0e16 | 6.52:1 on white, 5.46:1 on destructive/10 tint |
| `--info-text` | `oklch(0.5 0.22 262.881)` | #1453dd | 5.49:1 on info/10 tint |

In `.dark`, set each `--*-text` to its base token (`--success-text: var(--success)` and so on). Dark contrast on the /20 tint over #0a0a0a: success 7.71, warning 6.15, destructive 5.30. Register them in `@theme inline` as `--color-success-text` etc.

Usage rules:
- Primary (near-black, near-white in dark) is the only filled button colour for the main action on a page. One primary action per view.
- Status colour appears only in badges, alert icons, progress bars and the banner. Never as a large fill.
- Small muted text must sit on `--background` or `--card`, not on `--muted` (#737373 on #f5f5f5 is 4.34:1, below AA).
- Progress bars: neutral `--primary` normally; `--warning` at 80% to 99%; `--destructive` at 100% for spend. Today's cap bar stays neutral at 5 of 5, because reaching the cap is normal.

#### Status vocabulary

Every badge pairs an icon with text, so colour is never the only signal. Badge = existing `badge` with these classes added as variants `success`, `warning`, `info` in `shared/ui/badge.tsx` (tint `bg-{token}/10 dark:bg-{token}/20`, text `text-{token}-text`). Existing `destructive` variant switches its text to `--destructive-text`.

| State | Label | Variant | Lucide icon |
|---|---|---|---|
| Eligibility met | "Met" | success | `CircleCheck` |
| Eligibility Unverified | "Unverified" | warning | `CircleDashed` |
| Eligibility violated | "Violated" | destructive | `CircleX` |
| Sponsorship not applicable (remote postings) | "Not applicable" | outline | `Minus` |
| Match covered | fact text | none (plain row) | `Check` |
| Mandatory prerequisite not covered | "Not covered" | destructive | `X` |
| Nice-to-have not covered | "Not covered" | outline | `Minus` |
| Strong core Match | "Strong core Match" | success | `CircleCheck` |
| Weak core Match | "Weak core Match" | outline | `CircleMinus` |
| Confirmed Submission | "Confirmed Submission" | success | `CircleCheck` |
| Uncertain Submission | "Uncertain Submission" | warning | `CircleQuestionMark` |
| Blocked Application | "Blocked Application" | destructive | `Hand` |
| Manual Application | "Manual Application" | secondary | `UserRound` |
| Prepared for you (`prepared`, `documents_ready`) | "Prepared for you" | info | `FileCheck` |
| Generating documents (`generating`, slice 4) | "Generating" | info | `LoaderCircle` (spins, static under reduced motion) |
| Document blocked (`documents_blocked`, slice 4) | "Document blocked" | destructive | `FileX` |
| Documents not generated (`documents_failed`, slice 4) | "Not generated" | warning | `FileWarning` |
| Not submitted (final, never retried) | "Not submitted" | outline | `CircleSlash` |
| Queued (first attempt, automatic queue, slice 5, `C-QUEUE-1`) | "Queued" | info | `ListOrdered` |
| Queued again (marked not submitted, waiting for its one more attempt, r2) | "Queued again" | info | `RotateCcw` |
| Queued until you resume (pasted while paused, r2) | "Queued until you resume" | info | `Pause` |
| Waiting to be checked (pasted during the cost pause, not checked yet, r3) | "Waiting to be checked" | outline | `Clock` |
| Declined at same-company review (r2) | "Declined" | outline | `Ban` |
| Approved sample that doesn't count (r2; r3: also a sample marked not submitted) | "Doesn't count" | outline | `Minus` |
| Submitting / Checking / Drafting | "Submitting" etc. | info | `LoaderCircle` (spins, static under reduced motion) |
| Held for review | "Held for your review" | warning | `Hand` |
| Queued for tomorrow (cap carry-over) | "Queued for tomorrow" | info | `CalendarClock` |
| CAPTCHA after submit (on an Uncertain Submission) | "CAPTCHA after submit" | warning | `ShieldAlert` |
| Blocked reason: automation couldn't complete the form | "Automation couldn't complete the form" | destructive | `Hand` |
| Skipped / excluded | "Skipped" / "Excluded" | outline / destructive | `SkipForward` / `CircleX` |
| Outcome: confirmation | "Confirmation" | secondary | `MailCheck` |
| Outcome: rejection | "Rejection" | outline | `MailX` |
| Outcome: interview invitation | "Interview invitation" | success | `CalendarCheck` |
| Outcome: request for action | "Request for action" | warning | `MailWarning` |
| Career Profile draft / approved / replaced version | "Draft" / "Approved" / "Replaced" | warning / success / outline | `PencilLine` / `CircleCheck` / `History` |
| Job Source verified / not | "Verified" / "Not verified" | success / outline | `ShieldCheck` / `ShieldQuestionMark` |
| Paused | "Paused" | warning | `Pause` |

Sample-type label "Approved sample" and "Automatic" use plain text in the table, not badges.

#### Spacing and layout

- Base unit 4px (Tailwind spacing). Common steps: 8, 12, 16, 24, 32.
- Page padding: existing AppShell `px-4 lg:px-6`, vertical `py-4 md:py-6`, section gap `gap-4 md:gap-6`.
- Content max width 1280px for lists and Home; 960px for forms (Settings, Approved Answers, Data and privacy) so lines stay readable.
- Home grid: 12 columns at 1024px and up. Status card spans 12; Cap, Spend and Needs you span 4 each; Recent Applications spans 8 next to Add a job link at 4.
- Detail pages: two columns at 1280px and up (main 8 of 12: Eligibility, Match, documents, answers; side 4 of 12: status, evidence, Outcomes, actions). One column below.
- Cards: `p-4 md:p-6`, gap 16 inside.
- Table rows: 48px minimum height. Touch targets: 44 by 44px minimum below 1024px, 32px height for desktop buttons (existing `button` default `h-8`, use `size="lg"` on touch layouts).

#### Radius and elevation

- Existing radius tokens: cards and dialogs `rounded-xl` (14px), buttons and inputs `rounded-lg` (10px), badges fully rounded (existing `rounded-4xl`).
- Elevation: cards are flat with a 1px `--border` and no shadow (existing shadcn card). Popovers, dropdowns, toasts: existing `shadow-md`. Dialogs and sheets: existing `shadow-lg` with the existing overlay. No other shadows.

#### Icons and components

- Icons: Lucide (`lucide-react`, already configured in `components.json`). 16px inline, 20px in nav (existing), 24px in empty states. Stroke 2 (default). Every icon named in this spec exists in the installed version (1.58.0).
- Component library: shadcn/ui `base-nova` on Base UI, components in `shared/ui`. Additions: `alert-dialog`, `empty`, `pagination` (see inventory). Forms use the existing `react-hook-form` and `zod` with the `field` primitives, as `pages/sign-in` already does.

### Accessibility requirements

Target: WCAG 2.2 AA.

Keyboard
- A "Skip to content" link is the first focusable element in `app-shell`, visible on focus, targeting `<main id="content">`.
- Tab order: skip link, sidebar trigger, pause control, theme toggle, sidebar nav (top to bottom), then main content. The existing `SidebarTrigger` shortcut (Cmd/Ctrl+B) stays.
- Tables: rows are not focusable. The first cell holds the link to the detail page; checkboxes and row action menus are reachable with Tab. `Space` toggles a checkbox.
- Tabs follow the Base UI tabs pattern: arrow keys move between tabs, Tab moves into the panel.
- Dialogs, alert dialogs and sheets trap focus, close with `Escape` (alert dialogs too, which counts as Cancel), and return focus to the control that opened them. Initial focus: first field in form dialogs; "Cancel" in alert dialogs.
- The Application picker (command in popover) supports type-to-filter, arrow keys, `Enter` to pick.
- `aria-disabled` (not `disabled`) on "Turn on automatic submission" and the Enabled switch of an unverified Job Source, so keyboard users can reach them and hear why they're unavailable.
- No hover-only content. Tooltips duplicate visible text or an accessible name and never hold unique information.

Screen reader labels
- Pause control: `aria-label="Pause automation"` or `"Resume automation"`, without `aria-pressed`, because it is an action and the banner announces the state.
- Banner: `role="status"`. It is announced once when it appears.
- Sidebar badges: the link's accessible name includes the count, for example "Blocked Applications, 2 need you".
- Today's cap card: `aria-label` on the progress bar "3 of 5 automatic submissions today"; spend bar "USD 23.40 of USD {ceiling} spent this month".
- Sign-in button: accessible name "Sign in with Google"; the Google mark is `aria-hidden`. The refused-account alert (`C-AUTH-3`) uses `role="alert"` and focus moves to its heading on page load; the expiry alert (`C-AUTH-2`) uses `role="status"`.
- Cost banner actions: "Raise this month's ceiling" and "See spend" are buttons and links with those exact names. In the raise dialog the number field is labelled "New ceiling for {month}, in US dollars" and errors link through `aria-describedby`.
- Blocked card for the seventh reason: the sub-reason line is part of the card's description, so screen readers hear reason then sub-reason.
- Career Profile edit mode: each fact field is labelled "{role title} at {employer}, fact {k}"; "Remove" reads "Remove fact {k} from {role title}".
- Status badges: the text is the label. Icons inside badges are `aria-hidden`.
- Eligibility rows: each is a list item read as "{Rule}: {result}. {supporting text}".
- Approve button on sample review: accessible name "Approve and submit Application to {company}". Reject: "Reject sample for {role} at {company}".
- Source quotes (r3): the label `C-PROFILE-Q1` is visible text and the quote block's accessible description, so a screen reader hears "From your resume" then the quote. Remove the old `sr-only` "From your resume:" span; it would be read twice.
- Send-failure alert (r4): `C-NOTIFY-1` uses `role="status"`, not `role="alert"`, because it describes a past event and appears on load or on a poll. It never moves focus.
- Match reason (r4): `C-MATCH-2` and the weak reason line are part of the verdict badge's description through `aria-describedby`, so a screen reader hears the verdict then why.
- Dropped items line (r3): `C-PROFILE-23` is plain text in reading order under the draft notice, not `role="alert"` or `role="status"`, because it's present when the page loads. Its `Info` icon is `aria-hidden`.
- Resume refusals (r3): the inline refusal under the drop zone uses `role="alert"` and links to the file input through `aria-describedby`; focus stays on the button.
- Links that navigate (r3, CR2-08): any control that changes the route or opens a URL is a link styled as a button, with the button classes on the `Link` and no `Button` wrapper. Where the code uses `Button` with `render={<Link />}`, it must pass `nativeButton={false}`, so the element is an `<a>` with no button role. Examples: "Review and approve" on the disabled drop zone, checklist "Start" and "Continue", "Go to the draft", "Back to Career Profile".
- Sign out (r2): a `menuitem` named "Sign out" in the account menu. Its failure toast `C-AUTH-OUT-ERR` uses `role="alert"`; focus returns to the account menu trigger.
- Decline dialog (r2): the reason textarea is labelled "Why are you declining it?", marked required in text and with `aria-required="true"`; its help and `C-VAL-DECLINE-1` link through `aria-describedby`.
- Queued badges (r2): "Queued until you resume" and "Queued again" are text, so screen readers hear them; their `C-LINK-8*` or `C-UNC-6` line is part of the row's description.
- Card action buttons repeat their context: "Mark completed manually, {role} at {company}". "Mark confirmed, {role} at {company}".
- Download buttons: "Download resume for {company} as PDF" (and DOCX, cover letter).
- PDF preview `iframe` has `title="Resume preview for {role} at {company}"`.
- External links ("Open employer form", "Open employer page"): visible `ExternalLink` icon and the text "(opens in a new tab)" in `sr-only`.
- Masked sensitive answers: the reveal button is "Show answer to {question}", and the revealed value is announced through `aria-live="polite"`.
- Each page sets `document.title` to "{Page title} · Eve".

Focus management in dynamic content
- After a toast-only success, focus stays where it was. Toasts use `role="status"`, error toasts `role="alert"`. Toasts stay at least 6 s and pause on hover or focus. Toasts never hold the only route to an action.
- After a card resolves and collapses, focus moves to the next card's heading (`tabindex="-1"`), or the empty state heading.
- After sample approval returns a result, focus moves to the result alert heading.
- On submit with errors, focus moves to the first invalid field. Errors are linked with `aria-describedby`.
- After route change, focus moves to the page `h1` (`tabindex="-1"`). With a URL hash (`#resume`, `#answers`), focus goes to that section heading instead.
- Polling updates never move focus.

Contrast and colour
- Body text 4.5:1, large text and UI component boundaries 3:1. Verified pairs: foreground on background 19.8:1; muted-foreground on background 4.73:1 (light) and on card 6.91:1 (dark); status text tokens as listed in Style decisions.
- Focus indicator: existing `focus-visible:ring-[3px] ring-ring/50` plus border change. Requirement: visible 2px minimum with 3:1 against the adjacent colour. On cards and backgrounds where `ring/50` falls short, use `ring-ring` at full opacity.
- Status is never colour alone: icon plus text on every badge, text on every banner, numbers on every progress bar.

Other
- Respect `prefers-reduced-motion` (see Interaction patterns).
- Text resizes to 200% without loss. Layout reflows at 320px CSS width without horizontal scroll, except data tables, which scroll inside their own container with a visible scrollbar and `tabindex="0"` plus `aria-label="{table name}, scrolls horizontally"`.
- Language `lang="en"` on `<html>`.
- Form fields have visible labels, never placeholder-only. Required fields say "Required" in text.

### Responsive behavior

| Breakpoint | Width | Layout |
|---|---|---|
| Base | 320 to 639px | Sidebar becomes the existing off-canvas sheet opened by `SidebarTrigger`. Header: trigger, page title (truncated), icon-only pause button, theme toggle. Banner text wraps; its action becomes a full-width button below the text. Home stacks: status, cap, spend, needs you, add link, recent. All tables become card lists. Sheets and the Approved Answer form open full screen (existing `drawer` from the bottom for short forms such as Record Outcome). Sample review action bar is fixed at the bottom with safe-area padding; "Approve and submit" full width, "Reject" as an outline button beside it at 40% width. Documents: no inline preview; "Open PDF", "Download PDF", "Download DOCX" stacked. Dialogs are full width with 16px margins. |
| sm | 640 to 767px | Same as base, but the pause button shows its label. Dialogs max width 512px centred. |
| md | 768 to 1023px | The existing `use-mobile` hook switches to the desktop sidebar at 768px. In this range it starts collapsed to the 3rem icon rail (`collapsible: "icon"`), with tooltips on each item and count badges shown as a dot plus the count in the tooltip and accessible name. Tables return for Applications, Job Postings and Documents with fewer columns: Applications hides "latest Outcome"; Job Postings hides "Application System" and "role family", which stay on the detail page. Home has two columns: status full width, cap and spend side by side, needs you and add link side by side, recent full width. The sample review action bar stays sticky at the bottom of the content area. |
| lg | 1024 to 1279px | Sidebar expanded (16rem, existing width); the Candidate can still collapse it. Home 12-column grid as in Style decisions. All table columns shown. Detail pages one column. Sheets open from the right at 480px. Inline PDF preview at 70vh. |
| xl | 1280px and up | Detail pages two columns (main 8, side 4); sample review action bar moves into the side column and becomes sticky at top 72px. Content max width 1280px centred. |

Device checks QA should run: 360 by 800 (Android), 390 by 844 (iPhone), 768 by 1024 (iPad portrait), 1280 by 800, 1440 by 900, all in both themes, plus 200% browser zoom at 1280.

### TL;DR for downstream agents

The dashboard is a private, single-Candidate Vite SPA that keeps the existing shell (sidebar, header, footer), Inter, the neutral shadcn base-nova palette and dark mode, with four `--*-text` status shades and `success`, `warning`, `info` badge variants. Navigation: Home; Needs you (Activation Gate, Blocked Applications, Uncertain Submissions, with count badges); Work (Job Postings, Applications, Documents); Setup (Career Profile, Approved Answers, Job Sources, Existing applications, Settings, Data and privacy). The header carries the global pause ("Pause automation" is instant, "Resume automation" confirms), and a banner shows the global or cost pause on every page. Home shows today's automatic count against 5, spend against this month's ceiling (USD 50.00 unless raised, at most USD 100.00), the Needs you list, a send-failure alert when the last email didn't go out, and a 6-item setup checklist. Every consequential action uses `alert-dialog`, and every message is in the copy catalogue. *(Superseded for visuals and the shell footer by `DESIGN.md`, "Recorded decisions".)*

r4 changes, from the "Candidate decision (r4)" lines in `prd.r4.md`:
- Gmail Outcome tracking is post-MVP. F8 is retired. Removed from the MVP: `/unmatched` and its nav item, the Gmail card and Settings section, checklist item "Connect Gmail", F1 step 8 and the Gmail consent failure path, the Unmatched row on Home and in E3, `C-UNM-1` to `C-UNM-3`, `C-VAL-UNM-1`, `C-CONFIRM-9`, `C-EMPTY-5`, `C-GMAIL-1` to `C-GMAIL-4`, and the FSD slices `unmatched-messages`, `unmatched-message-list`, `connect-gmail`, `link-unmatched-message`, `dismiss-unmatched-message`, `unmatched-message`, `gmail-connection`. They are kept in the "Post-MVP appendix: Gmail Outcome tracking".
- Outcomes are manual: "Record Outcome" and "Edit" are the only controls, and rows show no sender or excerpt.
- Because no mail is read: `C-PAUSE-2` and `C-CONFIRM-10` drop Gmail; `C-UNC-1` drops "or email"; the Evidence card and E1 say "Marked confirmed by you" in place of "Confirmation email"; E4 drops the "Gmail check" label; untrusted content covers posting text only.
- Employer list: an "Employer list" card on `/sources` with one "Approve employer list" action (`C-CONFIRM-20`, `C-SRC-5` to `C-SRC-9`). Daily 08:00 WAT discovery stays off until approval, and Home says so (`C-SRC-8`).
- Notifications go from the Candidate's own Gmail over SMTP with an app password kept in the server environment. Home shows `C-NOTIFY-1` when the latest email failed to send.
- Retention is manual only (`C-DATA-1`). `C-CONFIRM-11` and `C-CONFIRM-12` say "Outcomes" in place of "email excerpts".
- Match evidence shows the strong core Match rule (`C-MATCH-1`: at least 70% of core responsibilities backed by a fact, no unmet mandatory requirement), the coverage (`C-MATCH-2`), and why a Match is weak (`C-MATCH-3` unmet mandatory requirement, `C-MATCH-4` coverage below the threshold, `C-MATCH-5` no core responsibilities, with skip reason `C-SKIP-4a`).
- The nine Blocked reasons are in `prd.r4.md` AC 7.2, so the r3 AC 7.2 contract gap is resolved.
- `C-CONFIRM-17` has a version 1 body (QA-2B-04).

Resolved in r4: OQ-D6, D8, D12, D14, D15, D16, D23 (all from `prd.r4.md`) and D30 (QA-2B-04). Still open, none blocking: OQ-D13 (Blocked reason and sub-reason codes, backend-engineer), OQ-D27 (Gherkin alignment), OQ-D29 (dropped headings and their facts, backend-engineer), new OQ-D31 (can the employer list be edited before approval; default: approve all or nothing), OQ-D32 (Gmail restore, post-launch). New r4 contract gaps, nice-to-have: the Match result's counts, threshold and weak reason; the latest notification failure; the employer list and its approval state. Carried gaps: the resume refusal reason, a dropped count covering both drop reasons, the "saved, waiting for the cost pause" status, the per-version Application count, and the r2 list (Job Source locator, Blocked reason codes, "Prepared for you", normalized pay, queued-for-tomorrow status, CAPTCHA-after-submit evidence, ceiling and raise operation, paused-queue status, fresh-attempt flag, decline operation, refused action and estimate for E4). FSD: 15 new `pages` slices plus `dashboard`, `sign-in` and the error pages, 11 new `components` slices plus `app-shell`, 24 new `features` slices plus `toggle-theme` and `sign-out`, 13 `entities` slices. shadcn to add: `alert-dialog`, `empty`, `pagination`. The UI renders whatever state the backend returns.
