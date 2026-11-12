# EPIC-0002 Design Spec: Multi-user onboarding

Source: `prd.r1.md` (EPIC-0002). Existing Eve design system (`DESIGN.md`) takes precedence over anything here.

(r1) Revision 1 changes, from `revision-r1-inputs.md` and `prd.r1.md`. The owner decided D3–D6 and the PM decided W1–W4, E1, E3, N1, O3, O6/P4, A4, P1-pref and P3-pref:
- D3: re-inviting a revoked person restores their account, which needs a free seat (F9, F10, copy).
- D4: specific sign-in refusal reasons are confirmed. D5: resets at 00:00 UTC, with the local time shown too (copy).
- D6: a data-controller statement in step 1 and on the Privacy page, which is now public (F3, S14).
- W1: "Do this later" is confirmed; the state is named "Skipped". W2: a consent re-accept gate with a consent pause (F2a). W3: step 2 is blocked when no terms are recorded. W4: a resume can be uploaded again after a failed upload.
- Stale-tab save conflict, 00:00 refused, currencies limited to those with a rate, region help (F4, copy).
- N1: a dropped-email notice and console counts (F6, F11).
- Three per-Candidate pauses and who lifts each (F6, F10). AI terms column in People (S10). Operator deletion notifies the person (F10).

### Screen list

| # | Screen | Audience |
|---|---|---|
| S1 | Sign-in page and refusal states (not invited, invite expired, email mismatch, revoked, unverified email) | Anyone |
| S2 | Onboarding wizard shell (progress, step list, save and resume) | Invitee only |
| S3 | Wizard steps 1–7 | Invitee only |
| S4 | Job Preferences form (wizard step 3) and Settings edit view | Every Candidate |
| S5 | Dashboard locked state and Activation Gate checklist after the wizard | Every Candidate |
| S6 | Per-Candidate spend and pause indicators | Every Candidate |
| S7 | AI terms re-approval banner and dialog | Every Candidate |
| S8 | Settings > Your data: export and account deletion | Invitee only |
| S9 | Operator console: Invites and seats | Operator only |
| S10 | Operator console: Candidates list and row actions | Operator only |
| S11 | Operator console: Spend ceilings | Operator only |
| S12 | Operator console: AI provider terms | Operator only |
| S13 | Operator console: Audit log | Operator only |
| S14 | Privacy page (r1: public, no sign-in) | Anyone |
| S15 | (r1) Consent re-accept gate | Invitees only |

### UX flows

Copy IDs (`C-…`) refer to the "Exact copy" section. EPIC-0001 IDs (`C-AUTH-*`, `C-AI-*`, `C-COST-*`, `C-PAUSE-*`) keep their r4 text unless this spec replaces them. **[Operator differs]** marks every place where the Operator's UI differs from an invitee's.

#### F1. Invite and first sign-in (invitee)

Prerequisite: the Operator created a pending invite for the invitee's email (F9).

1. The invitee opens the dashboard URL the Operator sent and lands on `/sign-in`: `C-SIGNIN-1` title, `C-SIGNIN-2` description, "Sign in with Google", note `C-SIGNIN-3`.
2. Google returns a verified email that matches a pending, unexpired invite. The backend creates the Candidate, binds the Google `sub`, consumes the invite.
3. The invitee lands on `/onboarding/welcome` (step 1). No dashboard shell yet (F3).

Failure paths. Each returns to `/sign-in` with one refusal notice in the alert slot above the button, replacing today's `C-AUTH-3`. Focus moves to the notice heading. The button stays enabled so the invitee can pick another Google account.

| Case | Backend reason | Notice | Email shown? |
|---|---|---|---|
| Not invited | No invite and no Candidate for this email | `C-SIGNIN-R1` | Yes, if verified |
| Invite expired | Invite exists, past its 14 days | `C-SIGNIN-R2` | Yes |
| Email mismatch | A Candidate exists for this email but bound to a different Google `sub` (AC 2.5). (r1, D3) Also a restore invite accepted by a different Google account; the invite stays pending | `C-SIGNIN-R3` | Yes |
| Revoked | The `sub` belongs to a revoked Candidate with no pending restore invite, or the invite was revoked | `C-SIGNIN-R4` | Yes |
| (r1, D3) Restored | Pending invite for a revoked, undeleted Candidate, accepted by the same `sub` | No refusal: binds back, lands on Home with `C-RESTORE-1` | — |
| Unverified email | Google says the email is not verified | `C-SIGNIN-R5` | No, never |
| Google flow failed | Unchanged | `C-AUTH-1` | — |
| Session ended | Unchanged | `C-AUTH-2` | — |

(r1, D4) The owner decided: one page and one layout, with specific copy for each reason. No fallback.

(r1, D3) Restore: a restored person keeps their data, preferences and approvals. Onboarding state is unchanged, so a person revoked mid-wizard resumes the wizard. Their own pause and any Operator pause stay set, so nothing runs until each owner lifts theirs. Home shows `C-RESTORE-1` once as a dismissible info alert.

#### F2. Returning sign-in

1. A bound Candidate signs in. If onboarding is incomplete, they land on the first incomplete step (F3). Otherwise they land on Home (`/`).
2. **[Operator differs]** The migrated Operator always lands on Home. They never see the wizard (AC 1.3).
3. Revoked while signed in: within 1 minute the next API call returns 401 with reason `revoked`; the app routes to `/sign-in` with `C-SIGNIN-R4`.

#### F2a. (r1, W2) Consent re-accept gate (invitees only)

Prerequisite: the Operator published a new consent text version after the Candidate accepted an older one. **[Operator differs: the Operator never sees this gate.]**

1. On next sign-in, or on next navigation in an open tab (the session poll returns `consent_required`), every route except `/privacy`, `/settings#your-data` and Sign out redirects to `/consent`.
2. `/consent` uses the wizard shell without the step rail: title `C-CONSENT-T`, lead `C-CONSENT-1`, a "What changed" list (the changed paragraphs marked "Changed"), then the full current text (same facts as step 1, `C-WIZ-S1-F0`…`F6`), the checkbox `C-WIZ-S1-CB`, primary "Agree and continue", and a ghost link "Not now".
3. While the gate is open, a consent pause applies: no checks, documents or submissions. The page states this in `C-CONSENT-2`.
4. Agree: acceptance is stored with the version. The consent pause lifts and toast `C-CONSENT-OK` appears. The Candidate goes to the page they asked for, or Home. Other pauses stay as they were.
5. "Not now": goes to `/settings#your-data` in a restricted shell. The sidebar shows only "Your data" and "Privacy", plus banner `C-CONSENT-BANNER` with action "Review and agree". Export, deletion and sign-out work. Any other route returns to `/consent`.
6. Save failure: inline `C-WIZ-ERR-1`.
7. A Candidate still in the wizard when the version changes sees step 1 revert to not done, with the new text. Their later steps keep their state.

#### F3. Onboarding wizard (invitee only)

Prerequisite: signed-in Candidate with onboarding incomplete. Routes: `/onboarding/{step-slug}`. Slugs: `welcome`, `ai-provider`, `preferences`, `resume`, `answers`, `existing-applications`, `job-sources`.

1. The wizard replaces the app shell: no sidebar, a slim header with the Eve logo, "Step {n} of 7", and a "Sign out" ghost button. The left rail (lg and up) or a collapsible "Steps" disclosure (below lg) lists all 7 steps with state.
2. Step states: Done (`CircleCheck`), Current (filled dot, bold label, `aria-current="step"`), Available-later (steps 5–7 once step 4 is done, `CircleDashed`, "Optional now" tag), Locked (`Lock`, muted, not a link).
3. The Candidate completes the current step and selects the step's one primary button ("Continue" in most steps). The client validates, then saves to the server. On success the URL moves to the next step and focus moves to the next step's `h1`. Toast none; the step list tick is the feedback.
4. Steps cannot be skipped forward: a Locked step in the rail is not a link, and typing its URL redirects to the first incomplete step with toast `C-WIZ-6`.
5. Done steps are links. Revisiting shows the saved values with the same form. Saving an edited done step follows that data's normal rules (Career Profile edits create a new version). The primary button reads "Save changes" and returns the Candidate to the step they were on (their first incomplete step).
6. Step 4 stays Locked until step 2 is Done; its rail tooltip and locked line read `C-WIZ-7`.
7. (r1, W1 confirmed) Steps 5–7 show a secondary ghost button "Do this later" beside the primary. It marks the step "Skipped" (not Done; the API state is `skipped`), opens the next step, and adds the step to the Home setup checklist. "Do this later" on step 7 ends the wizard, the same as finishing it. Throughout this spec, "Deferred" means Skipped.
8. Finish: the Candidate lands on Home with toast `C-WIZ-8`. Discovery starts in the next run, even when step 7 was skipped, because all boards are on by default. Home shows the Activation Gate checklist (existing `SetupChecklist`) with skipped steps as incomplete items.
9. Save and resume: each step saves only on its primary action. Sign-out, a closed tab or a dropped connection loses only unsaved input in the current step. Next sign-in opens the first step that is neither Done nor Skipped. Unsaved changes in the current step trigger the browser's native "Leave site?" prompt on tab close only; in-app navigation to another step with unsaved changes opens `C-CONFIRM-E2-1`.
10. Save failure: inline `Alert` (destructive) above the primary button with `C-WIZ-ERR-1`; inputs keep their values; "Try again" re-submits. Offline: `C-WIZ-ERR-2`.

Step contents:

| Step | Content | Primary | Skippable |
|---|---|---|---|
| 1 Welcome and consent | Title `C-WIZ-S1-T`. (r1, D6) Data-controller statement `C-WIZ-S1-F0` first, then the six plain-language facts `C-WIZ-S1-F1`…`F6` as a list. Footer line `C-WIZ-S1-VER` (consent text version and date). Required checkbox `C-WIZ-S1-CB`. Link "Read the Privacy page" (new tab). | "Agree and continue" (disabled-looking but focusable until checked; on press without the box, inline error `C-VAL-WIZ-1`) | No |
| 2 AI provider | Reuses the `approve-ai-provider` card (`C-AI-2`, `C-AI-3`, `C-AI-4`) with the Operator's recorded terms and `C-WIZ-S2-1` "checked on {date}". Approve opens `C-CONFIRM-15`. (r1, W3) If the Operator has recorded no terms, the card is replaced by a muted locked fill with `C-WIZ-S2-NONE` and no primary button. Steps 3–7 stay Locked. The page checks again on each poll and on focus, and opens the card once terms exist. | "Approve Anthropic" (absent when no terms) | No |
| 3 Job Preferences | The Job Preferences form (F4), single page with sections. | "Save and continue" | No |
| 4 Resume and Career Profile | Reuses `upload-resume` then `approve-career-profile` (EPIC-0001 F1 unchanged, including drafting progress and "first draft approved as drafted"). (r1, W4) Until a draft exists, an upload that was interrupted, refused (pages, length, unreadable) or failed returns the step to the upload control, with the matching error (`C-RES-RETRY-1` for interrupted or failed; the EPIC-0001 refusal copy for pages, length or unreadable) and "Upload again". Once a draft exists, the step shows only the draft for approval and no upload control. | "Approve Career Profile" | No |
| 5 Answers | Reuses `edit-contact-details`, `edit-salary-policy`, `manage-approved-answer` stacked as Sections. | "Continue" | Yes |
| 6 Existing applications | Reuses EPIC-0001 existing-applications form, one at a time, plus "Mark existing applications complete". | "Continue" | Yes |
| 7 Job Sources | Catalog boards and verified remote boards as switches, default all on (AC 13.3). No add/remove control **[Operator differs: the Operator manages the catalog from `/job-sources`, not the wizard]**. | "Finish setup" | Yes |

What stays locked until the wizard ends (shown on step 1 as `C-WIZ-S1-LOCK` and enforced by routing):
- The app shell and every dashboard page except `/privacy` and Sign out.
- Discovery evaluation and every submission for this Candidate.
- Paste-a-link: if the Candidate reaches a paste endpoint (e.g. via a stale tab), the refusal toast is `C-WIZ-9` with action "Go to setup".

#### F4. Job Preferences: edit after onboarding

Prerequisite: onboarding ended (or the Operator).

1. `/settings#preferences`: a "Job preferences" area of Settings with the same form as step 3, split layout, grouped into sections (see S4 in the inventory). One primary "Save preferences" at the bottom of the form; it is disabled until a field changes.
2. Save: client validation, then PUT. Success toast `C-PREF-SAVED`, and the line `C-PREF-APPLIES` stays under the button with the save timestamp.
3. Validation failure: inline per field (`C-VAL-PREF-*`), an error summary at the top of the form listing each invalid field as a link, focus on the summary.
4. Server refusal naming a field: same as client validation, mapped to that field.
5. Lowering the daily cap below today's count: an inline warning under the field (`C-PREF-CAP-WARN`) before save; no extra dialog.
6. Navigating away with unsaved changes: `C-CONFIRM-E2-1`.
7. (r1, P1-pref) Stale tab: every save sends the preferences version the form loaded. A 409 shows a destructive `Alert` at the top of the form, `C-PREF-CONFLICT`, with primary "Reload preferences". Focus moves to the alert and the edited values stay on screen until reload. Reload replaces the form with the latest version; nothing is merged. The same applies to wizard step 3.
8. (r1, P2-pref) Changing the home country adds the new country as a locked chip in work authorization and turns the old one into a removable chip. If the new country was in excluded relocation countries, it is removed from that list. Info lines `C-PREF-HOME-CHANGED` and, when it applies, `C-PREF-HOME-UNEXCLUDED` appear under the field. Time zone and latest work hour do not change.
9. (r1, E3) Latest work hour accepts 01:00–23:59 in whole minutes. 00:00 is refused inline with `C-VAL-PREF-3`.
10. (r1, P3-pref) The currency selects for the pay floor and preferred pay list only currencies in the exchange-rate table, from the API, sorted with USD and EUR first, then alphabetically. Each option shows the code and name (e.g. "EUR, Euro"). Help line `C-PREF-CUR-HELP` sits under the floor's currency.
11. (r1, E1) Regions are not chosen in the form. They appear in two places: an expandable "Which regions include your countries?" note under work authorization (`C-PREF-REGIONS`), listing the region names that match the Candidate's home country and work-authorized countries from the backend region table; and the Location row of a posting's Eligibility panel, which names the matched region (`C-ELIG-REGION-1`) or the unread region (`C-ELIG-REGION-2`).

#### F5. AI terms re-approval

1. The Operator saves new terms (F12). Every Candidate's approval lapses. **[Operator differs: the Operator's own approval also lapses; their banner adds "You changed these terms on {date}."]**
2. On next poll, every page shows banner `C-TERMS-1` (warning, above content, below the pause banners) with action "Review terms". Home's status card reads "Paused: AI terms changed".
3. "Review terms" opens dialog `C-TERMS-DLG`: what changed (old vs new lines side by side, changed lines marked "Changed"), then the full new terms. Buttons "Not now" and "Approve new terms".
4. Approve: banner disappears, toast `C-TERMS-OK`, paid work resumes subject to other pauses.
5. Not now: dialog closes; banner stays on every page; `/privacy#ai-provider` shows the lapsed state `C-TERMS-LAPSED` with the same "Review terms" action.
6. Failure: dialog stays open, inline destructive alert `C-ERR-SAVE`.
7. During the wizard: if terms change while an invitee is mid-onboarding past step 2, step 2 reverts to not Done, step 4 re-locks if not yet Done, and the wizard routes there with `C-TERMS-WIZ`.

#### F6. Spend and pause (every Candidate)

1. Home status card and the header show this Candidate's state. Three pause kinds can apply, each its own banner, stacked in this order: Operator global pause (`C-GPAUSE-1`), Candidate's own pause (`C-PAUSE-2`, unchanged), cost pause. The cost pause has two variants: own ceiling (`C-COST-E2-1`) and global ceiling (`C-COST-E2-2`).
2. **[Operator differs]** Invitees never see "Raise this month's ceiling". Their cost banner has only "See spend". The Operator's own cost banner keeps `C-COST-1` with "Raise this month's ceiling" (global), plus "Set ceilings" linking to the console.
3. `/settings#cost`: "This month" section shows a meter "USD {spent} of USD {ceiling}" (`C-SPEND-1`), the per-feature breakdown (EPIC-0001), and `C-SPEND-2` (who sets the ceiling). At 80% or more the meter label adds "Close to your ceiling" (warning badge).
4. Shared costs (hosting, boards, email) are never shown to invitees. **[Operator differs: the Operator sees them in the console's Spend tab.]**
5. Pause control: invitees and the Operator have "Pause automation" in the header, unchanged (EPIC-0001 E-pause). While the Operator's global pause is on, the invitee's own pause button still works, and the global banner says the Operator paused everyone.
6. (r1, O6/P4) Which pauses exist and who lifts each. Automation runs only when none applies.

   | Pause | Set by | Lifted by | Candidate banner | Candidate's control |
   |---|---|---|---|---|
   | Own pause | The Candidate | The Candidate only | `C-PAUSE-2` ("Resume automation") | Header "Pause automation" / "Resume automation" |
   | Operator pause on this Candidate | The Operator | The Operator only | `C-OPPAUSE-1`, no action | None; the header shows a disabled "Paused by the Operator" status with a tooltip, not a button |
   | Consent pause | A new consent version | The Candidate, by agreeing (F2a) | `C-CONSENT-BANNER` | "Review and agree" |
   | AI terms lapsed | A new terms version | The Candidate, by approving (F5) | `C-TERMS-1` | "Review terms" |
   | Global pause | The Operator | The Operator only | `C-GPAUSE-1`, no action | None |
   | Cost pause, own ceiling | Spend | 00:00 UTC on the 1st, or the Operator raising the ceiling | `C-COST-E2-1` | "See spend" |
   | Cost pause, global ceiling | Spend | 00:00 UTC on the 1st, or the Operator raising the global ceiling | `C-COST-E2-2` | "See spend" |

   Banners stack in this order: global, Operator pause, consent, terms, cost, own. The Home status card lists every active pause as a row: name, who can lift it, and when (`C-PAUSES-LIST`). Pressing "Resume automation" while other pauses remain lifts only the own pause, and toast `C-PAUSE-PARTIAL` names what still applies.
   **[Operator differs]** On their own account the Operator sees no "Operator pause" row, because they would be pausing themselves; their own pause covers it.
7. (r1, N1) Dropped emails: when the backend recorded dropped emails for this Candidate, Home shows a dismissible warning `Alert` `C-MAIL-DROP-1` above the status card. It lists the dropped kinds with counts. "Dismiss" hides it until the next drop. The underlying Applications, Blocked reasons and Confirmed Submissions show as normal.

#### F7. Export (invitee only)

Prerequisite: signed-in Candidate who is not the Operator.

1. `/settings#your-data` "Export your data" section: `C-EXP-1`, button "Prepare export" (outline).
2. Press: button shows spinner and "Preparing…"; the row shows `C-EXP-2`. Status polls every 5 seconds.
3. Ready: row shows `C-EXP-3` with a "Download ZIP ({size})" link and the expiry time. Focus is not stolen; a polite live region announces `C-EXP-3`.
4. Expired (after 24 hours): row returns to the idle state with `C-EXP-4`.
5. Failure: `C-EXP-ERR` inline destructive alert with "Try again".
6. **[Operator differs]** The section is absent for the Operator. Not hidden-disabled: absent.

#### F8. Account deletion (invitee only)

1. `/settings#your-data` "Delete your account" section, destructive styling only on the button: `C-DEL-1`, outline destructive button "Delete account…".
2. Press: dialog `C-CONFIRM-DEL`. It lists what is deleted, the 30-day backup note, and suggests exporting first (link "Export first" closes the dialog and focuses the export button). Required field "Type your email to confirm" with the bound email shown as a hint. The delete button stays disabled until the typed value equals the email, compared trimmed and case-insensitive.
3. Confirm: dialog shows a spinner on the button. On 202 the session ends and the browser goes to `/signed-out?reason=deleted` showing `C-DEL-DONE`. Email confirmation follows within 1 hour.
4. Failure: inline destructive alert in the dialog `C-ERR-SAVE`; the field keeps its value.
5. **[Operator differs]** The section is absent for the Operator (AC 12.6).

#### F9. Operator: invites and seats (Operator only)

Prerequisite: Operator role. Route `/operator` with tabs "People", "Spend", "AI terms", "Audit log", "Job sources" (the last links to the existing `/job-sources` management). Non-Operators get the standard 404 page.

1. "People" tab top section "Seats": `C-SEATS-1` "{used} of {limit} seats used" with a segmented bar (one segment per seat), and "Change limit" (ghost). Change limit opens an inline number stepper 1–10 with "Save" / "Cancel".
2. "Invite someone" section: email field, "Create invite" (primary for the tab). Disabled with `C-INV-FULL` when seats are full.
3. Create: success adds a row to the People list with state "Invited", expiry date, and an inline "Share this link" box showing the exact dashboard URL (`C-INV-SHARE`) with "Copy link". Toast `C-INV-OK`.
4. Refusals inline on the field: active invite exists `C-VAL-INV-2`, active Candidate exists `C-VAL-INV-3`, invalid email `C-VAL-INV-1`, seat limit `C-INV-FULL`.
5. Revoke invite: row menu "Revoke invite" opens `C-CONFIRM-INV-REV`. On confirm the row shows "Revoked", the seat frees, toast `C-INV-REV-OK`.
6. Re-invite: for Expired or Revoked invite rows and Deleted entries, the row menu shows "Invite again", which creates a fresh 14-day invite. A Deleted entry gets a new, empty account.
6a. (r1, D3) Restore: a revoked, undeleted Candidate's row menu shows "Restore access…" instead of "Invite again". It opens `C-CONFIRM-RESTORE`, which explains that the same Google account gets its data back and that pauses stay set. Confirm creates a 14-day restore invite. The row shows state "Restore pending" with the expiry and the share box (`C-INV-SHARE-RESTORE`). A revoked Candidate holds no seat, so restoring needs one. When seats are full the menu item is disabled with the tooltip `C-RESTORE-FULL`, and the server refusal shows the same text. Typing a revoked person's email into "Invite someone" is treated as a restore and shows `C-VAL-INV-4` with a "Restore access…" link. It is not refused.
7. Lower the limit below use: inline error `C-VAL-SEATS-2`.

#### F10. Operator: Candidates list and actions

1. "People" tab list: one row per Candidate and per invite (invites without a Candidate show dashes in Candidate columns). Columns in S10.
2. Row menu actions by state:
   - Active Candidate: "Pause automation" / "Resume automation", "Set monthly ceiling", "Revoke access…".
   - Revoked Candidate: "Restore access…" (r1, D3), "Delete data…".
   - Restore pending: "Copy link", "Cancel restore…" (uses `C-CONFIRM-INV-REV`; the Candidate stays revoked).
   - Pending invite: "Copy link", "Revoke invite…".
   - Expired or revoked invite: "Invite again".
   - The Operator's own row: "Pause automation" / "Resume automation", "Set monthly ceiling" only. Its email shows a "You" badge. No revoke, no delete.
3. Revoke access: `C-CONFIRM-REV`. On confirm the row shows "Revoked" and `C-REV-OK` toast.
4. Delete data: `C-CONFIRM-OPDEL` with typed-email confirmation, same pattern as F8. Row shows "Deleting…" then disappears into an "Invite again"-able Deleted entry. (r1) The Operator types the revoked person's email (trimmed, case-insensitive). The dialog states that the person gets one confirmation email saying the Operator deleted the account. Success toast `C-OPDEL-OK`. The audit log keeps the entry with the target shown as "Deleted Candidate".
5. (r1, O6/P4) Operator pause on one Candidate: the menu item "Pause automation" sets the Operator pause. It is separate from the Candidate's own pause and needs no confirmation. Toast `C-OPPAUSE-OK`. "Resume automation" lifts only the Operator pause, through `C-CONFIRM-OPRESUME`. The row's Automation cell lists every active pause with who set it: "Paused by you", "Paused by them", "Consent needed", "AI terms needed", "Paused for cost". The Operator cannot lift the Candidate's own pause, consent or terms pauses; those rows have no action.

#### F11. Operator: spend ceilings

1. "Spend" tab: "This month (UTC)" summary: total spend vs global ceiling meter, split into "Candidates" and "Shared" (hosting, board fetching, shared extraction, email).
2. "Global ceiling" section: "USD {ceiling}" with "Raise this month's ceiling" (EPIC-0001 dialog, max USD 100.00, current month only; next month returns to USD 50.00).
3. "Per-Candidate ceilings" table: email, spent, ceiling, state (Running, Paused for cost). Each ceiling is an inline-editable number (USD, 2 decimals, 0.00 to global ceiling). Save per row on Enter or blur-with-"Save" button; Escape cancels.
4. If the sum of per-Candidate ceilings exceeds the global ceiling, show the info line `C-SPEND-OP-3` (not an error).
5. Validation: above global `C-VAL-CEIL-1`, negative or bad format `C-VAL-CEIL-2`. (r1, S3) Below this month's spend `C-VAL-CEIL-3`, for both a Candidate ceiling and the global ceiling.
6. (r1, S2) When a raised global ceiling expires, any per-Candidate ceiling above the new global ceiling is lowered to it. Those rows show the info badge "Lowered to the limit on {date}", and the audit log records the change.
7. (r1, N1) "Email" section on the Spend tab: `C-MAIL-OP-1` (rolling 24-hour count of 400) with a meter, warning at 300 or more and destructive at 360 or more. A small table shows dropped emails in the last 24 hours by band: "Account and safety", "Blocked Application", "Confirmed Submission", "Daily summary". It shows counts only, never content or recipients. Empty state `C-MAIL-OP-EMPTY`.

#### F12. Operator: AI terms record

1. "AI terms" tab shows the current record: provider Anthropic, "Checked on {date}", training line, retention line, what is sent, version number, and "{n} of {m} Candidates approved this version".
2. "Update terms" (outline) turns the record into a form with the same fields, prefilled. Footer warning `C-TERMS-OP-1`.
3. Save opens `C-CONFIRM-TERMS`, naming that every approval lapses and paid work stops for everyone until each approves. Confirm: new version saved, toast `C-TERMS-OP-OK`, the approval count resets to 0.
4. The Operator's own approval also lapses (F5).

#### F13. Operator: audit log

1. "Audit log" tab: reverse-chronological rows: time (UTC and local), action, target (email or "Deleted Candidate"), old → new value. Filter by Candidate (select). Paged 50 per page.
2. Candidates see their own entries at `/settings#activity` ("Changes the Operator made to your account"), same columns minus target.

### Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| S1 Sign-in (`/sign-in`) | Google sign-in and refusals | Card panel, title, description, "Sign in with Google", note, alert slot | Extend `SignInNotice` union with `not-invited`, `invite-expired`, `email-mismatch`, `revoked`, `unverified`. Copy moves from "the Google account it was set up with" to invite wording |
| S1a Signed out after deletion (`/signed-out?reason=deleted`) | Confirms deletion | Card panel, `C-DEL-DONE`, link "Back to sign-in" | No shell |
| S2 Wizard shell (`/onboarding/*`) | Frames the 7 steps | Slim header (logo, "Step {n} of 7", Sign out), step rail or "Steps" disclosure, 760px content column, footer action bar | Replaces `AppShell` for invitees until finish. Invitee only |
| S15 (r1) Consent re-accept gate (`/consent`) | Accept a new consent version | Wizard shell without rail, "What changed" list, full text, checkbox, "Agree and continue", "Not now" link | Invitee only. "Not now" leads to the restricted shell (Your data, Privacy, Sign out) |
| S16 (r1) Pauses list on Home | Shows every active pause and who lifts it | Rows: icon, pause name, "Lifted by …", resume time or action | Replaces the single-state line on the Home status card |
| S17 (r1) Dropped-email notice | Tells a Candidate that emails weren't sent | Warning `Alert`, list of kinds with counts, "Dismiss" | Home only |
| S2a Step rail item | One step with state | Icon, label, "Optional now" tag, `aria-current` | States: Done, Current, Deferred, Available, Locked |
| S3.1–S3.7 Wizard steps | One step each | See F3 table | Steps 2, 4–7 reuse existing features; only steps 1 and 3 are new UI |
| S4 Job Preferences form | Edit preferences | Sections: Location and hours; Work arrangement; Exclusions; Pay; Role families; Seniority and employment; Daily cap; Document emphasis | Same component in step 3 and `/settings#preferences`; primary label differs ("Save and continue" vs "Save preferences") |
| S4a Country picker (multi) | Work authorization, excluded countries | `Command`-based combobox in a `Popover`, chips below with remove buttons | Home country chip in authorization is locked (`Lock` icon, no remove, tooltip `C-PREF-HOME-LOCK`); home country absent from excluded options |
| S4b Pay field group | Floor and preferred pay | Amount input (tabular), currency `NativeSelect` (exchange-rate table list), period toggle Month/Year, fixed "gross" or "net" suffix label | Two separate groups; preferred pay labelled net, never pre-filled from floor |
| S4c Role family ranking | Tier each family | List of 8 rows; each row: grip handle (pointer drag), family name, tier `ToggleGroup` (Tier 1, Tier 2, Tier 3, Excluded); rows auto-group under tier headings | Keyboard: Tab to row, the toggle group sets tier (arrow keys inside group). Drag is an enhancement only. "Move up/down" within a tier is not needed: ranking is by tier only (AC 4) |
| S4d Checkbox group | Seniority, employment types, excluded industries | `Checkbox` list in a `fieldset` with `legend` | Industries: 7 fixed entries |
| S4e Daily cap stepper | 1–5 | `RadioGroup` rendered as 5 segmented buttons | Radio, not free input, so out-of-range is impossible |
| S4f Emphasis themes | Up to 3 phrases | 3 text inputs with "{n}/60" counters | Optional |
| S5 Home after wizard | Shows what's missing | Existing `SetupChecklist` plus rows for deferred steps 5–7 | Deferred rows: "Continue" link to the Settings or page that owns the data |
| S6 Pause/spend banners | Tell the Candidate why work stopped | Banner stack: global pause, own pause, cost (own/global), terms lapsed | Existing banner component; order fixed |
| S6a Spend meter (`/settings#cost`) | Month spend vs ceiling | `Progress`, "USD {spent} of USD {ceiling}", breakdown table, `C-SPEND-2` | Invitee: no raise button. Operator: raise button + console link |
| S7 Terms re-approval dialog | Approve new terms | `Dialog` with diff table (Line, Before, Now, "Changed" badge), full terms, "Not now", "Approve new terms" | Opened from banner, Privacy card or wizard step 2 |
| S8 Your data (`/settings#your-data`) | Export and delete | Two Sections: Export (button, status row, download link), Delete (outline destructive button) | Invitee only. Absent for Operator |
| S8a Delete confirmation dialog | Destructive confirm | `AlertDialog`, deletion list, typed-email `Input`, "Cancel", "Delete account" | Shared with Operator delete-data (S10b) |
| S8b Activity (`/settings#activity`) | Operator actions on this account | Rows: time, action, old → new | Empty: `C-ACT-EMPTY` |
| S9 Console shell (`/operator`) | Operator area | `AppShell` + "Operator" sidebar item (`ShieldCheck` icon), `Tabs`: People, Spend, AI terms, Audit log, Job sources | Operator only; others get 404 page, and no sidebar item |
| S9a Seats section | Seat use and limit | "{used} of {limit} seats used", segmented bar, "Change limit" | |
| S9b Invite form | Create invite | Email `Input`, "Create invite" | Primary of People tab |
| S9c Share-link box | Show URL to send | Read-only mono URL, "Copy link", `C-INV-SHARE` | Shown after create and from row menu |
| S10 People table | Candidates and invites | Columns: Email; State badge (Invited, Expired, Active, Revoked, Restore pending (r1), Deleting); (r1, O5) Invite dates: created, expires, accepted, revoked (stacked, muted); (r1, A4) AI terms: "Approved v{n}" (success), "Lapsed" (warning), "Never approved" (outline); Invited / expires; Last sign-in; Onboarding ("Step {n} of 7" or "Done"); Activation Gate ("Passed {date}" / "Not yet"); Automation (Running, Paused, Paused for cost, Paused: AI terms); Spend "USD {spent} / {ceiling}"; This month: Confirmed, Uncertain, Blocked (three numeric columns); row menu | Metadata and counts only. No career field ever. Below md: rows become stacked definition lists |
| S10a Revoke dialog | Confirm revoke | `AlertDialog` `C-CONFIRM-REV` | |
| S10b Delete data dialog | Delete revoked Candidate | S8a with Operator copy `C-CONFIRM-OPDEL` | Only on revoked rows |
| S11 Spend tab | Ceilings | Month meter (Candidates vs Shared), global ceiling row + raise dialog, per-Candidate ceilings table with inline edit | |
| S12 AI terms tab | Record terms | Read view, edit form (date, training, retention, what's sent), version, approval count | |
| S12a Terms change confirm | Confirm lapse | `AlertDialog` `C-CONFIRM-TERMS` | |
| S13 Audit log tab | Read log | Table, Candidate filter, pagination | |
| S14 Privacy (`/privacy`) | Same facts as step 1. (r1, D6, O3) Public: no sign-in, rendered without the app shell when signed out (logo header, 760px column, "Sign in" link) | (r1) Data-controller statement `C-WIZ-S1-F0` first, consent version line `C-WIZ-S1-VER`. The AI provider card shows only when signed in. Existing page + Operator-access section with `C-WIZ-S1-F1`…`F6`, AI provider card (approved, lapsed, unapproved states) | Reachable during the wizard |
| Empty/loading/error per surface | | See Interaction patterns | |

### Exact copy

Curly apostrophes, sentence case, no exclamation marks. `{}` are variables. Dates render "20 Oct 2026"; times in the viewer's preference time zone unless stated.

#### Sign-in

| ID | Where | Text |
|---|---|---|
| C-SIGNIN-1 | Title | "Sign in to Eve" |
| C-SIGNIN-2 | Description | "Use the Google account your invite was sent to." |
| C-SIGNIN-3 | Note | "Eve is invite-only. Ask the person who runs your Eve for an invite." |
| C-SIGNIN-R1 | Not invited | Title "This Google account isn't invited". Body (verified email) "You signed in as {email}. There's no invite for this address. Ask the person who runs your Eve to invite it, or choose another Google account." Body (no email) "There's no invite for this account. Ask the person who runs your Eve to invite it, or choose another Google account." |
| C-SIGNIN-R2 | Invite expired | Title "Your invite has expired". Body "The invite for {email} expired on {date}. Invites last 14 days. Ask the person who runs your Eve to invite you again." |
| C-SIGNIN-R3 | Email mismatch | Title "Use the Google account you joined with". Body "You signed in as {email}. Eve is linked to the Google account you first signed in with, even if its email has changed. Choose that account and try again." |
| C-SIGNIN-R4 | Revoked | Title "Your access to Eve has ended". Body "Access for {email} was removed. Your data is kept until it's deleted. Contact the person who runs your Eve if you think this is a mistake." |
| C-SIGNIN-R5 | Unverified email | Title "Verify your Google email first". Body "Google hasn't confirmed this account's email address, so Eve can't match it to an invite. Verify it in your Google account, then sign in again." |
| C-RESTORE-1 | (r1, D3) Home, after restore | "Welcome back. Your access is restored with your data and settings. Automation stays paused until the pauses below are lifted." |
| C-DEL-DONE | Signed-out page | Title "Your account is being deleted". Body "Everything you stored in Eve is removed within 1 hour, and you'll get one email when it's done. Copies in server backups are deleted within 30 days." Link "Back to sign-in" |

#### Wizard

| ID | Where | Text |
|---|---|---|
| C-WIZ-1 | Header progress | "Step {n} of 7" |
| C-WIZ-2 | Rail heading / disclosure | "Set up Eve" / "Steps ({done} of 7 done)" |
| C-WIZ-3 | Optional tag | "Optional now" |
| C-WIZ-4 | Deferred tag | "Later" |
| C-WIZ-5 | Locked step label suffix (sr-only) | ", locked until earlier steps are done" |
| C-WIZ-6 | Toast on blocked jump | "Finish this step first. Steps open in order." |
| C-WIZ-7 | Step 4 locked | "Approve Anthropic in step 2 first. Eve uses it to draft your Career Profile." |
| C-WIZ-8 | Finish toast | "Setup finished. Home shows anything still needed before automatic submission." |
| C-WIZ-9 | Paste refused | "Finish setup before adding job links." Action "Go to setup" |
| C-WIZ-LATER | Secondary button, steps 5–7 | "Do this later" |
| C-WIZ-LATER-HELP | Under buttons, steps 5–7 | "You can finish this later from Home. Automatic submission waits until it's done." |
| C-WIZ-ERR-1 | Save failed | "Couldn't save this step. Your answers are still here. Try again." Button "Try again" |
| C-WIZ-ERR-2 | Offline | "You're offline. Your answers are still here. Save again when you're back online." |
| C-WIZ-S1-T | Step 1 title | "Welcome to Eve" |
| C-WIZ-S1-INTRO | Step 1 lead | "Eve finds jobs that fit your preferences, writes tailored documents from your approved Career Profile, and submits applications within a daily limit you set. Before you add anything, here's who can see what." |
| C-WIZ-S1-F0 | (r1, D6) Data-controller statement | "{Operator name or email} runs this Eve and is responsible for the data stored on it (the data controller). They administer the server Eve runs on." |
| C-WIZ-S1-VER | (r1) Version line | "Terms version {n}, {date}." |
| C-WIZ-S1-F1 | Fact | "The person who runs your Eve sees your account details in the dashboard: email, sign-in dates, setup progress, whether automatic submission is on, your spend, and counts of submissions. They don't see your resume, Career Profile, answers, preferences or applications there." |
| C-WIZ-S1-F2 | Fact | "They administer the server, so they could technically open your stored data from it." |
| C-WIZ-S1-F3 | Fact | "Notification emails are sent from their Gmail account, and a copy stays in its Sent folder. Emails to you never name companies or roles." |
| C-WIZ-S1-F4 | Fact | "AI work runs under their Anthropic account, after you approve Anthropic's terms in the next step." |
| C-WIZ-S1-F5 | Fact | "You can export your data or delete your account at any time in Settings." |
| C-WIZ-S1-F6 | Fact | "Deleted data stays in server backups for up to 30 days, then it's gone." |
| C-WIZ-S1-LOCK | Step 1 note | "Eve won't look for jobs or submit anything until setup is finished." |
| C-WIZ-S1-CB | Checkbox | "I've read this and agree to use Eve on these terms." |
| C-VAL-WIZ-1 | Unchecked | "Tick the box to continue." |
| C-WIZ-S2-1 | Step 2 line | "Terms checked by the person who runs your Eve on {date}." |
| C-WIZ-S2-NONE | (r1, W3) No terms recorded | Title "Eve isn't ready for AI yet". Body "Eve isn't ready for AI yet. Ask {Operator email} to finish setup." |
| C-RES-RETRY-1 | (r1, W4) Interrupted or failed upload | "Your resume didn't finish uploading, so it wasn't saved. Upload it again." Button "Upload again" |
| C-CONSENT-T | (r1, W2) Gate title | "Updated terms for using Eve" |
| C-CONSENT-1 | Gate lead | "{Operator name or email} updated these terms on {date}. Read what changed and agree to keep using Eve." |
| C-CONSENT-2 | Gate pause line | "Automation is paused until you agree. Nothing is checked or sent." |
| C-CONSENT-OK | Toast | "Thanks. Your automation can run again." |
| C-CONSENT-BANNER | Restricted-shell banner | "You haven't agreed to the updated terms, so Eve is paused and only your data settings are available." Action "Review and agree" |
| C-WIZ-S3-T | Step 3 title + lead | "Job preferences" / "Eve only applies to jobs that fit these. You can change them later in Settings." |
| C-WIZ-S7-1 | Step 7 lead | "Choose where Eve looks for jobs. All sources are on to start." |
| C-CONFIRM-E2-1 | Unsaved changes | Title "Leave without saving?" Body "Changes on this step aren't saved yet." Buttons "Stay", "Leave without saving" |

#### Job Preferences labels and validation

| ID | Field | Label / help | Validation |
|---|---|---|---|
| C-PREF-1 | Home country | "Home country" / "Where you live now." | `C-VAL-PREF-1` "Choose your home country." |
| C-PREF-2 | Time zone | "Time zone" / "Set from your home country. Change it if yours differs." | "Choose a time zone." |
| C-PREF-3 | Latest work hour | "Latest work hour" / "Eve skips jobs whose regular hours end after this time. Work ending exactly at this time is fine." | (r1, E3) `C-VAL-PREF-3` "Choose a time from 01:00 to 23:59." |
| C-PREF-4 | Work authorization | "Countries you can work in without sponsorship" / "Your home country is always included." | — |
| C-PREF-HOME-LOCK | Locked chip tooltip | "Your home country is always included." | |
| C-PREF-5 | Arrangement | "Work arrangement" options "Remote", "Relocation", "Both" | "Choose remote, relocation or both." |
| C-PREF-6 | Sponsorship | "Do you need visa sponsorship to relocate to other countries?" options "Yes", "No" / "Only for countries outside your work authorization list." | — |
| C-PREF-7 | Excluded countries | "Countries you won't relocate to" | "Your home country can't be excluded." |
| C-PREF-8 | Excluded industries | "Industries to avoid" options: "Adult content", "Video games and gaming platforms", "Gambling", "Betting", "Crypto and web3", "Weapons and defense", "Tobacco and vaping" | — |
| C-PREF-9 | Pay floor | "Lowest pay you'll accept (gross)" / "Jobs whose published maximum is below this are skipped." | "Enter an amount above 0 with at most 2 decimals." / "Choose a currency." |
| C-PREF-10 | Preferred pay | "Pay you'd like (net)" / "Used when a form asks for expected salary. Kept separate from the floor." | same as floor |
| C-PREF-11 | Role families | "Role families" / "Tier 1 jobs rank first. Excluded families are skipped." | "Put at least one role family in a tier." |
| C-PREF-12 | Seniority | "Seniority levels" options "Junior", "Mid", "Senior", "Staff", "Principal" | "Choose at least one seniority level." |
| C-PREF-13 | Employment | "Employment types" options "Direct", "Employer of record", "Contract" | "Choose at least one employment type." |
| C-PREF-14 | Daily cap | "Automatic submissions per day" / "Counted in your time zone. 1 to 5." | — (radio) |
| C-PREF-15 | Themes | "Themes to lead with (optional)" / "Up to 3 short phrases. Eve still only uses facts from your Career Profile." | "Keep each theme to 60 characters." |
| C-PREF-SUM | Error summary | "Fix {n} field(s) before saving:" + links | |
| C-PREF-SAVED | Toast | "Preferences saved." |  |
| C-PREF-APPLIES | Line under save | "Saved {date time}. Changes apply to the next check. Queued jobs are checked again before they're sent; sent applications keep their results." | |
| C-PREF-CONFLICT | (r1, P1-pref) Stale-tab save | "Your preferences changed in another tab. Reload to see the latest." Button "Reload preferences" | |
| C-PREF-HOME-CHANGED | (r1, P2-pref) Home country changed | "{New} is now included in your work authorization. {Old} is still there; remove it if it no longer applies. Check your time zone and latest work hour." | |
| C-PREF-HOME-UNEXCLUDED | (r1) Home was excluded | "{New} was removed from countries you won't relocate to." | |
| C-PREF-CUR-HELP | (r1, P3-pref) Under currency | "Only currencies Eve has an exchange rate for can be chosen. Jobs paying in other currencies are still found and marked Unverified for pay." | |
| C-PREF-REGIONS | (r1, E1) Region note | Summary "Which regions include your countries?" Body "Jobs limited to these regions count as open to you: {region list, e.g. Africa, EMEA}. Other region names, like "Western Europe", and worldwide wording, like "anywhere", aren't recognised, so those jobs are marked Unverified for location." | |
| C-ELIG-REGION-1 | (r1, E1) Eligibility Location row, met | "Met: open to {region}, which includes {country}." | |
| C-ELIG-REGION-2 | (r1, E1) Unread region | "Unverified: “{region text}” isn't a region Eve recognises." | |
| C-PREF-CAP-WARN | Cap below today | "You've already had {count} automatic submissions today. No more will be sent today." | |

#### Pause, spend, terms

| ID | Where | Text |
|---|---|---|
| C-GPAUSE-1 | Banner, Operator global pause (invitee) | "Automation is paused for everyone by the person who runs your Eve. Nothing is checked or sent until they resume it." |
| C-GPAUSE-OP | Banner, global pause (Operator) | "Automation is paused for every Candidate." Action "Resume for everyone" |
| C-OPPAUSE-1 | (r1, O6/P4) Banner, Operator paused this Candidate | "{Operator name or email} paused your automation. Only they can resume it. Links you paste are still checked and queued." |
| C-OPPAUSE-OK | (r1) Operator toast | "Automation paused for {email}. Only you can resume it." |
| C-PAUSES-LIST | (r1) Home pause rows | "Your pause: lifted by you." / "Paused by {Operator}: lifted by them." / "Updated terms: lifted when you agree." / "AI terms: lifted when you approve." / "Paused for everyone: lifted by {Operator}." / "Spend limit: lifts at 00:00 UTC on {date} ({local time} your time)." |
| C-PAUSE-PARTIAL | (r1) Toast | "Your pause is off. Still paused: {list}." |
| C-MAIL-DROP-1 | (r1, N1) Home notice | Title "Some emails weren't sent". Body "{N} emails were not sent because the server's daily email limit was reached: {kind} ({count}), … Everything they were about is shown here as usual." Button "Dismiss" |
| C-MAIL-OP-1 | (r1, N1) Console | "{count} of 400 emails sent in the last 24 hours" / help "Above 360, only safety and Blocked Application emails go out. Above 390, only safety emails. Dropped emails aren't retried." |
| C-MAIL-OP-EMPTY | (r1) Console | "No emails dropped in the last 24 hours." |
| C-COST-E2-1 | Banner, own ceiling (invitee) | (r1, D5: time shown as "00:00 UTC ({local} your time)", e.g. "00:00 UTC (01:00 WAT)") "Paid automation is paused because the next paid action would take your spend this month over USD {ceiling}. It resumes at 00:00 UTC on {1 Nov 2026}, or sooner if the person who runs your Eve raises your ceiling. Links you paste are saved and checked then." Action "See spend" |
| C-COST-E2-2 | Banner, global ceiling (invitee) | (r1, S4: no amount shown) "Paid automation is paused because Eve has reached its monthly limit. It resumes at 00:00 UTC ({local} your time) on {1 Nov 2026}, or sooner if the limit is raised." Action "See spend" |
| C-COST-1 | Operator, global ceiling | (r1, D5 confirmed for the Operator) r4 text, with "00:00 WAT" replaced by "00:00 UTC (01:00 WAT)" (local time from the Operator's time zone). Actions "Raise this month's ceiling", "Set ceilings" |
| C-SPEND-1 | Meter label | "USD {spent} of USD {ceiling} this month (UTC)" |
| C-SPEND-2 | Under meter (invitee) | (r1, D5) "The person who runs your Eve sets this ceiling. Spend resets at 00:00 UTC ({local} your time) on the 1st." |
| C-SPEND-NEAR | Badge at ≥80% | "Close to your ceiling" |
| C-TERMS-1 | Banner | "Anthropic's terms record changed. Eve won't do paid AI work for you until you review and approve it." Action "Review terms" |
| C-TERMS-OP-SUFFIX | Operator banner suffix | "You changed these terms on {date}." |
| C-TERMS-DLG | Dialog | Title "Review Anthropic's updated terms". Lead "Checked on {date}. Lines that changed are marked." Table headers "Line", "Before", "Now". Buttons "Not now", "Approve new terms" |
| C-TERMS-OK | Toast | "New terms approved. Paid AI work can run again." |
| C-TERMS-LAPSED | Privacy card | "Your approval of {old date} no longer applies because the terms changed. Review the new terms to continue." |
| C-TERMS-WIZ | Wizard | "Anthropic's terms changed while you were setting up. Approve the new terms to continue." |
| C-ERR-SAVE | Generic save error in dialogs | "Couldn't save. Nothing changed. Try again." |

#### Your data

| ID | Where | Text |
|---|---|---|
| C-EXP-1 | Export section | Title "Export your data". Body "One ZIP with your Career Profile versions, answers, preferences, contact details, applications with their results, your resume and every document Eve made. Ready in a few minutes; available for 24 hours." Button "Prepare export" |
| C-EXP-2 | Preparing | "Preparing your export. You can leave this page." |
| C-EXP-3 | Ready | "Export ready. Available until {date time}." Link "Download ZIP ({size})" |
| C-EXP-4 | Expired | "Your last export expired on {date}. Prepare a new one any time." |
| C-EXP-ERR | Failed | "Couldn't prepare the export. Try again." |
| C-DEL-1 | Delete section | Title "Delete your account". Body "Removes everything you stored in Eve and ends your access. This can't be undone." Button "Delete account…" |
| C-CONFIRM-DEL | Dialog | Title "Delete your Eve account?" Body "This deletes your resume, Career Profile, answers, preferences, applications and documents, stops anything queued, and signs you out. Copies in server backups are deleted within 30 days." Link "Export first". Field "Type {email} to confirm". Buttons "Cancel", "Delete account" |
| C-ACT-EMPTY | Activity empty | "No changes have been made to your account by the person who runs Eve." |

#### Operator console

| ID | Where | Text |
|---|---|---|
| C-OP-T | Page title / description | "Operator" / "Invite people, set spend limits and keep the AI terms current. You see account details and counts, never anyone's career data." |
| C-SEATS-1 | Seats | "{used} of {limit} seats used" / help "Seats count active people and pending invites, including you." |
| C-VAL-SEATS-1 | Bad limit | "Choose a limit from 1 to 10." |
| C-VAL-SEATS-2 | Below use | "{used} seats are in use. Revoke access or invites before lowering the limit to {limit}." |
| C-INV-LABEL | Invite field | "Google email to invite" / help "Invites last 14 days. Eve doesn't email them; send the link yourself." |
| C-VAL-INV-1 | Invalid | "Enter an email address, like name@example.com." |
| C-VAL-INV-2 | Duplicate invite | "{email} already has a pending invite. It expires on {date}." |
| C-VAL-INV-3 | Active Candidate | "{email} already uses Eve." |
| C-VAL-INV-4 | (r1, D3) Revoked, undeleted | "{email} has a revoked account with data kept. Restore access to give them their data back." Link "Restore access…" |
| C-CONFIRM-RESTORE | (r1, D3) Restore dialog | Title "Restore access for {email}?" Body "This creates a 14-day invite. When they sign in with the same Google account, they get their data, preferences and approvals back. A different Google account is refused. Their pauses stay set, and it uses 1 seat." Buttons "Cancel", "Create restore invite" |
| C-INV-SHARE-RESTORE | (r1) Share box | "Send this link to {email}. They must sign in with the Google account they used before." |
| C-RESTORE-FULL | (r1) Seats full | "All {limit} seats are in use. Free a seat or raise the limit to restore {email}." |
| C-INV-FULL | Full | "All {limit} seats are in use. Raise the limit or revoke an invite first." |
| C-INV-OK | Toast | "Invite created for {email}." |
| C-INV-SHARE | Share box | "Send this link to {email}. They sign in with that Google account." URL in mono; button "Copy link"; copied state "Copied" |
| C-CONFIRM-INV-REV | Revoke invite | Title "Revoke the invite for {email}?" Body "The link stops working for them and the seat frees up. You can invite them again later." Buttons "Cancel", "Revoke invite" |
| C-INV-REV-OK | Toast | "Invite revoked." |
| C-CONFIRM-REV | Revoke access | Title "Revoke access for {email}?" Body "They're signed out and their automation stops within a minute. Their data stays until you delete it." Buttons "Cancel", "Revoke access" |
| C-REV-OK | Toast | "Access revoked for {email}." |
| C-CONFIRM-OPDEL | Delete data | Title "Delete {email}'s data?" (r1) Body "Removes all their data and files, including queued emails. Spend totals and your audit entries stay, with their name removed. They get one email saying you deleted their account. Backups keep copies for up to 30 days." Field "Type {email} to confirm". Buttons "Cancel", "Delete data" |
| C-OPDEL-OK | (r1) Toast | "Deleting {email}'s data. They'll get one confirmation email when it's done." |
| C-CONFIRM-OPRESUME | Resume one | (r1) Title "Lift your pause on {email}?" Body "This lifts only your pause. Their automation runs again once their own pauses are also off, within their daily limit." Buttons "Cancel", "Lift your pause" |
| C-PEOPLE-EMPTY | Only Operator, no invites | "Only you use this Eve. Invite someone above to give them a seat." |
| C-SPEND-OP-3 | Sum over global | "Per-person ceilings add up to USD {sum}, more than the USD {global} limit. The overall limit always applies first." |
| C-VAL-CEIL-1 | Above global | "Set a ceiling up to USD {global}, this month's overall limit." |
| C-VAL-CEIL-2 | Format | "Enter an amount from 0.00 with at most 2 decimals." |
| C-VAL-CEIL-3 | (r1, S3) Below spend | "USD {spent} is already spent this month. Set a ceiling of at least that." |
| C-TERMS-OP-1 | Edit footer | "Saving a new version asks everyone, you included, to approve it again. Paid AI work stops for each person until they do." |
| C-CONFIRM-TERMS | Confirm | Title "Save new terms and ask everyone to re-approve?" Body "{m} people's approvals will lapse. Their paid AI work stops until each approves." Buttons "Cancel", "Save new terms" |
| C-TERMS-OP-OK | Toast | "Terms saved as version {n}. Everyone has been asked to approve." |
| C-TERMS-COUNT | Read view | "{n} of {m} people approved this version" |
| C-AUDIT-EMPTY | Audit empty | "No Operator actions yet." |
| C-LOAD-ERR | Any failed load | Existing `LoadErrorAlert` copy, unchanged |

### Interaction patterns

- **Loading.** Page-level: section-shaped `Skeleton` blocks (wizard step body, preferences sections, People table with 3 skeleton rows). Never a skeleton for "Waiting" states that aren't fetching. Buttons in flight show `ButtonSpinner` with a verb ("Saving…", "Creating…", "Preparing…", "Deleting…") and stay the same width. Sign-in keeps "Opening Google…".
- **Empty states** sit in a soft muted fill inside their section (DESIGN.md rule 4). First-run: People `C-PEOPLE-EMPTY`, Audit `C-AUDIT-EMPTY`, Activity `C-ACT-EMPTY`, Export idle (no prior export) shows only `C-EXP-1`. Zero-results: audit filter with no rows "No actions for {email}."
- **Errors.** Field validation inline under the field (`aria-describedby`), plus an error summary at the top of long forms (preferences). Load failures: `LoadErrorAlert` in place of the section, with "Try again". Save failures: inline destructive `Alert` beside the action (wizard, dialogs); never a toast for errors that need action. Toasts only confirm success or brief refusals (`C-WIZ-6`, `C-WIZ-9`).
- **Session errors.** 401 `revoked` → `/sign-in` with `C-SIGNIN-R4`; 401 expired → `C-AUTH-2`; console 404 → standard 404 page.
- **Transitions.** Wizard step change: content cross-fade plus 8px upward slide, 180ms ease-out `cubic-bezier(0.25,1,0.5,1)`; instant under reduced motion. Rail tick: icon swap with 150ms scale from 0.8. Role family row moving between tier groups: FLIP layout move 200ms; instant under reduced motion. Dialogs use the existing `Dialog` motion. No bounce.
- **Real-time.** Banners, automation state and console rows refresh with the existing automation poll (≤30 s); export status polls every 5 s while preparing, then stops. Revocation reaches the revoked user's tab on their next request (≤1 min).
- **Destructive confirmations.**
  - Typed-email confirm (case-insensitive, trimmed): delete account, Operator delete data.
  - Plain `AlertDialog`: revoke access, revoke invite, save new AI terms, resume (one or everyone).
  - No confirm: pause (safe), create invite, ceiling edit (reversible, audited).
  - Destructive buttons use `variant="destructive"` only inside the dialog; the opening button is outline.
- **Copy link.** Clipboard write, button label switches to "Copied" for 2 s with `aria-live="polite"`; on clipboard failure the URL text is selected and the label reads "Press Ctrl+C to copy".
- **Inline ceiling edit.** Click or Enter on the value turns it into an input with "Save"/"Cancel"; Enter saves, Escape cancels and restores focus to the value button.
- **Wizard back/forward.** Browser Back moves to the previous step URL (state already saved); it never discards saved data.

### Style decisions

`DESIGN.md` governs; nothing new is introduced. Applied here:

- **Typography.** Page titles (wizard step titles, "Operator") Source Serif 4 500, 30px/1.15 (36px from md). Section titles Geist 600 15px. Body Geist 14px/1.5; help text 13px muted; table headers 12.5px muted 500. Invite URLs, version numbers and amounts' currency codes in `ui-monospace` 12.5px. All amounts, counts, dates and "Step {n} of 7" use tabular figures.
- **Colour.** Existing OKLCH tokens in `apps/web/src/app/styles/index.css`, no accent hue. Status badges use the r4 vocabulary variants: Active/Running/Passed = `success` (`CircleCheck`); Invited/Close to ceiling/terms lapsed = `warning` (`Clock` / `Gauge` / `FileWarning`); Revoked/Paused for cost = `destructive` (`Ban` / `CircleDollarSign`); Expired/Deleted/Paused = `outline` (`CircleMinus` / `Trash2` / `Pause`). Destructive text uses `--destructive-text`. Each `*-text` token keeps ≥5.3:1 on its surface.
- **Spacing.** 4px base; page gutter 16px, 24px from lg. Wizard content 760px column; console and People table up to 1120px. Sections 28px apart with a hairline; 16px between section header and content; list rows 12px vertical padding.
- **Layout.** Settings and preferences use `Section layout="split"` from lg. Wizard steps use `stack`. One primary button per view: wizard step primary, "Save preferences", "Create invite" on People, none extra elsewhere.
- **Radius and elevation.** 10px controls, 12px panels and fills, full for chips, tier pills and avatars. No shadow on content; dialogs, popovers and the mobile Steps sheet get the soft offset shadow. Sign-in and signed-out cards keep the inset panel ring.
- **Icons.** Lucide only: `Lock`, `CircleCheck`, `CircleDashed`, `GripVertical`, `ShieldCheck`, `UserPlus`, `Copy`, `Ban`, `Trash2`, `Download`, `Pause`, `Gauge`, `FileWarning`.
- **Components.** Existing shadcn-based `shared/ui` set: `Section`, `Field`, `Input`, `NativeSelect`, `Command`+`Popover` (country combobox), `ToggleGroup` (tiers, arrangement, period), `RadioGroup` (cap, sponsorship), `Checkbox`, `Progress`, `Tabs`, `Table`, `DropdownMenu` (row menu), `Dialog`, `AlertDialog`, `Sheet` (mobile steps), `Badge`, `Alert`, `Skeleton`, `toast` (Sonner). No new library; drag in S4c uses native pointer events or the project's existing DnD helper if any, and is optional.

### Accessibility requirements

WCAG 2.2 AA, on top of the DESIGN.md floor.

- **Keyboard paths.**
  - Sign-in: Tab → notice heading (focused on load when present) → "Sign in with Google".
  - Wizard: skip link "Skip to step" → step rail (`nav aria-label="Setup steps"`, an `ol`; Done steps are links, Locked steps are plain text with `C-WIZ-5`) → step `h1` → fields → "Do this later" → primary. On step change focus moves to the new `h1` (`tabIndex=-1`).
  - Role families: each row is a `fieldset` whose `legend` is the family name; the tier `ToggleGroup` is a single-select radio group (arrow keys move, Space selects). Drag handle is `aria-hidden` and not focusable; keyboard needs no drag. After a tier change, a polite live region says "{Family} moved to {Tier}".
  - Country combobox: `role="combobox"` with `aria-expanded`, arrow keys through options, Enter adds, Backspace on empty input focuses the last chip; each chip's remove button is labelled "Remove {country}". The locked home chip has no button.
  - People table: row menu button labelled "Actions for {email}"; menu items by arrow keys.
  - Inline ceiling edit: value is a button "Edit ceiling for {email}, USD {ceiling}".
- **Screen-reader labels.** Daily cap radios: "{n} per day". Seats bar is `aria-hidden`; `C-SEATS-1` text carries the meaning. Spend meter: `role="meter"` with `aria-valuenow/min/max` and `aria-valuetext` = `C-SPEND-1`. "Copy link" announces "Link copied". Status badges always include text. Pay groups use `fieldset`/`legend` ("Lowest pay you'll accept, gross"). Gross/net are text, not just styling.
- **Live regions.** Banners `role="status"` (pause, terms); refusal notices `role="alert"` via heading focus as today; export ready announced politely; error summary receives focus and is `role="alert"`.
- **Contrast.** Body and badge text ≥4.5:1 (tokens give ≥5.3:1); muted help text checked ≥4.5:1 on the warm ground; focus ring `--ring` ≥3:1 against adjacent colours; disabled-looking controls still meet 3:1 for boundaries.
- **Focus management in dialogs.** Focus starts on the first field (typed-email dialogs) or on "Cancel" (other destructive dialogs); trapped; Escape closes except while a request is in flight; on close focus returns to the opening control, or to the row's replacement element if the row changed state.
- **Targets and input.** 40–44px targets on coarse pointers (tier toggles, cap segments, chip remove). Inputs use correct `type`/`inputmode` (`email`, `decimal`, `time`) and `autocomplete="off"` for the typed-email confirm. No information conveyed only by colour or motion; reduced motion removes slide and FLIP.
- **Errors.** Each error message names the field (AC 4.13), is linked by `aria-describedby`, and sets `aria-invalid`.

### Responsive behavior

Tested widths: 360, 390, 768, 1024, 1280, 1440. Tailwind breakpoints sm 640, md 768, lg 1024.

| Surface | < 640 (from 360) | 640–1023 | ≥ 1024 |
|---|---|---|---|
| Sign-in / signed-out | Card fills width minus 16px gutters; long emails wrap (`overflow-wrap:anywhere`) | Centered card, max 400px | Same |
| Wizard shell | Header: logo + "Step {n} of 7" + Sign out icon button (labelled). Steps in a "Steps ({done} of 7 done)" disclosure that opens a bottom `Sheet`. Action bar sticky at bottom, primary full width, "Do this later" as a link above it | Steps disclosure inline under header; actions right-aligned, not sticky | Left rail 220px + 760px content column |
| Job Preferences | Single column; pay amount full width with currency and period on the next line; tier `ToggleGroup` wraps under the family name; cap segments stay one row (5 × 56px fits 360) | Pay amount/currency/period on one row | `Section layout="split"` (title and help left, fields right) |
| Banners | Text stacks above full-width actions | Actions inline at end | Same |
| Settings > Your data | Buttons full width | Inline | Split layout |
| Operator tabs | Tabs scroll horizontally with edge fade | All visible | All visible |
| People table | Each row a stacked definition list: email + state badge on top, then two-column key/value grid, row menu top-right | Table with Email, State, Onboarding, Automation, Spend; other columns move to a row "Details" disclosure | Full table, 1120px max; horizontal scroll only if the viewport is under 1120 |
| Per-Candidate ceilings | Stacked rows: email, "USD {spent} of {ceiling}", edit button | Table | Table |
| Dialogs | Full-width bottom sheet style dialog with 16px padding, buttons stacked (primary last, at the bottom) | Centered, max 480px | Same; terms diff dialog max 720px with a two-column Before/Now table (stacks under 640) |
| Audit log | Stacked rows | Table | Table |

### Blockers

(r1) D4, W1 and D5 resolved the r0 product-manager blockers and the refusal-reason question; they are removed. One remains, and it does not stop the Backend Engineer from starting:

- BLOCKER[architect] UI-API: the UI needs these from the API:
  - the sign-in refusal `reason` enum, including restore mismatch → `email_mismatch`
  - each wizard step's state (`done`, `skipped`, `current`, `locked`) and `terms_missing` for step 2
  - `consent_required` with the changed paragraphs
  - active pauses as a list of `{kind, set_by, lifted_by, resumes_at}` (kinds: own, operator, consent, terms, global, cost_own, cost_global)
  - old and new terms for the diff view
  - export status with expiry and size
  - the preferences `version` plus 409 on stale saves
  - the currency list from the rate table
  - matched region names for the preferences note and the Eligibility Location row
  - per-Candidate dropped-email counts by kind, and the console's rolling 24-hour count and drops by band
  - the Operator flag
  - console row fields: AI terms state and the four invite dates

Launch checklist (D6), not a design blocker: legal advice before the first real invite.

### TL;DR for downstream agents

(r1) EPIC-0002 adds no new visual language. Everything follows `DESIGN.md` and reuses `shared/ui`; exact copy for every state is in "Exact copy", and **[Operator differs]** tags every difference.
- **Sign-in:** one page with specific refusals (not invited, expired, email mismatch, revoked, unverified; unverified never shows the email). A restore invite accepted by the same Google account returns a revoked person to their data, with pauses kept; a different account gets "email mismatch".
- **Wizard (invitees only):** seven steps at `/onboarding/{slug}`, saved per step, resuming at the first step neither done nor skipped, no forward skipping.
  - Step 1 opens with the data-controller statement and a version line.
  - Step 2 is blocked with an "ask {Operator}" message when no AI terms exist.
  - Step 4 allows another upload until a draft exists.
  - Steps 5–7 have "Do this later" (Skipped); step 7, done or skipped, ends the wizard and starts discovery.
- **Consent gate:** a new consent version sends invitees to `/consent` with a consent pause. "Not now" leaves only Your data, Privacy and Sign out.
- **Job Preferences** (step 3 and Settings): latest work hour 01:00–23:59; currencies limited to those with a rate; a region note listing the regions that include the person's countries; a stale-tab 409 with "Reload preferences".
- **Home:** lists every active pause and who lifts it (own: Candidate; Operator pause and global: Operator only; consent and terms: by agreeing; cost: 00:00 UTC with local time, or a raised ceiling). It also shows a dismissible dropped-email notice.
- **Your data:** invitees get export and typed-email deletion; the Operator does not.
- **Operator console** at `/operator`:
  - People: seats, invites, restore needing a seat, Operator pause per person, and AI terms state plus invite dates on each row.
  - Spend: ceilings, never below that month's spend, and email counts and drops by band.
  - AI terms, and the Audit log.
  - Deleting a revoked person's data needs their typed email, and they are emailed.
- **Privacy:** the page is public.
