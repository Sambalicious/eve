# EPIC-0002 Design Spec: Multi-user onboarding

Source: (r4) `prd.r4.md` and `architecture.r4.md` (EPIC-0002), both including D15, which replace the r3 pair. The Eve design system (`DESIGN.md`) takes precedence over anything here.

(r4) Revision 4 changes. Sources: `prd.r4.md` (C27 to C44, R4-1 to R4-6, D15, the slice plan roles and its BLOCKER[designer]); `architecture.r4.md` ("Job Postings per Candidate", "B: saved keyword as a skip rule", "EPIC-0003 integration", "Slice plan (r4)" roles table, BLOCKER[designer]); the built slice 8 UI on `main` `4ab4dc1` (`features/filter-postings/ui/filter-bar.tsx`, `entities/job-posting/model/copy.ts`); EPIC-0001 `design-spec-slice-08-postings-paging-filter.r2.md` and `copy-deck-slice-08-postings-paging-filter.r1.md`; EPIC-0003 on `feat/epic-0003-landing` at `cfaaf00` (`shared/ui/overlay-header.tsx`, `entities/notification/ui/access-request-alert.tsx`, `copy-deck.r2.md` `dashboard.access_requests.*`). This revision follows the designer spec mode in `.agents/skills/designer.md` (references, blueprints, feedback matrix, status map, copy slots, worst-case data, open design questions) for every surface it touches; untouched r3 sections keep their r3 shape. Every changed or added paragraph is marked "(r4)". The words for every slot are in `copy-deck.r4.md`, keyed by slot ID. (r4, D16, D17) The owner's decisions of 2026-10-21 21:20Z add two slice B changes, marked "(r4, D16)" and "(r4, D17)": the `senior_frontend` family is labelled "Frontend" everywhere, and the "Skipped and excluded" tab splits into "Skipped by rules" and "Excluded families" (F18a, B-POST-0).
- Saved role families (slice B): the S4c control has the nine slice 8 families, the slice 8 labels, and a note on where excluded postings go (F4 step 12, B-PREF-1).
- Saved title keyword (slice B, D15): a rule that limits which postings Eve applies to. It is not a view filter, it never fills the Job Postings title search, and no "Saved filter" indicator exists (F4 step 14, B-PREF-1). D15 answered Open question 9, so nothing here waits on it.
- Skip reasons `excluded_role_family` and `keyword_mismatch` on Job Postings, and the excluded family's absence from the All tab (F18, B-POST-1, B-POST-2).
- (r4, D17) Four Job Postings tabs: Ranked, Skipped by rules, Excluded families, All (F18a, B-POST-0). (r4, D16) "Frontend" replaces "Senior frontend" as the label of `senior_frontend`.
- Wizard step 2 without the Operator's address (C33): `C-WIZ-S2-NONE` changed. The same rule removes `{Operator name or email}` from every string an invitee or a signed-out visitor sees (`C-WIZ-S1-F0`, `C-CONSENT-1`, `C-OPPAUSE-1`, `C-PAUSES-LIST`, `C-DOC-PAUSED`, E6).
- EPIC-0003's access-request alert is Operator-only from slice C (F19, B-HOME-1).
- `OverlayHeader` on every EPIC-0002 menu, popover, sheet and dialog, per EPIC-0001 D13 (F20). The two r3 action menus become popovers with action lists.
- The A1 no-change review plan: which screens and states to compare at 375 and 1280 px (F21).
- `postings.firstRun.text` gets a zone-aware template for invitees from slice D (F15 step 3).

(r3) Revision 3 changes. Sources: `prd.r3.md` D10, D11, R3-1 to R3-5, C13 to C26 and its BLOCKER[designer]; `architecture.r3.md` "Fail closed before conversion", "Spend ledger and ceilings", "API fields the dashboard needs" and its BLOCKER[designer]; the built slice 7 UI at candidate `26c498c` (`git diff dca919c 26c498c -- apps/web`); and the two backend OPEN[designer] items in `.runs/slice-07/reports/backend-report.md`. Every changed section is marked "(r3)".
- Slice 7 is built (D10). r2 said slice D builds the header pause, the banners, the spend meter and `/settings#cost` for the first time. That is wrong now. The built components are `PauseControl` and `ResumeAutomationButton` (`features/toggle-global-pause`), `AutomationBanner` (`components/app-shell`), `SpendCard` and `MonthlyCostSection` (`components/spend-breakdown`), `RaiseCeiling` (`features/raise-cost-ceiling`), the "Paused for cost" line on `AutomationStatusCard`, and `automationCopy` (`entities/automation-state`). F6, F17 and the inventory now start from them.
- R3-5: all of those components are the Operator's. Non-Operators never see them and the client never calls `/v1/controls` for them (F14 "Before slice D", F17).
- The invitee's own spend view and own pause control in slice D reuse the built components with per-Candidate data (`GET /me/spend`, `PUT /me/automation/pause`) and invitee copy that never offers a raise (F6).
- Before slice D, an invitee's pasted links are saved and wait, and nothing looks for jobs for them. They get the built "Waiting to be checked" badge with new lines `C-PRE-D-*`, which name no cost pause (F14). `C-PRE-E-1` gets a pre-D line, because its r2 line said Eve checks jobs, which isn't true before D.
- The E4-O variant for the Operator's own ceiling is now complete, with a banner `C-COST-OWN-O` (R3-1: it fires only if the Operator sets a ceiling below Eve's).
- D11: every "00:00 WAT" that names a spend-month reset becomes `{reset}`, defined in F15 step 5: "00:00 UTC on 1 Nov 2026 (01:00 WAT)". The r2 copy, which used "({local} your time)" in two different orders, is unified on the same token. The built copy keeps WAT until slice D, because the ledger counts WAT months until D's cutover.
- The two slice 7 OPEN[designer] items: a document generation stopped by a pause (`C-DOC-PAUSED`), and a queued Application held when the cost pause refuses the browser reservation (the built `C-LINK-8a` and `C-LINK-8b` apply to every queued Application) (F17).
- Also: a Career Profile drafting refusal for cost (`C-RES-COST-*`), which the built web shows as "no verified facts" (F3 step 4); the console Spend tab ships in D; the Operator's own row shows "Follows Eve's ceiling" (R3-1).

(r2) Revision 2 changes. Sources: `prd.r2.md` Decisions (r2), conflicts C1 to C12, its BLOCKER[designer], and the built UI on `main` at `fbe2b50` plus `slice/06-notifications` at `f086dc9`. Every changed section is marked "(r2)".
- The invitee email templates are new: E1-I, E2-I and E3-I, with the invitee's time zone and cap (C1). E4-I and E4-G cover the invitee cost pause (C8). The band-1 emails E6 to E9 had no template before. The built E1 to E3 stay the Operator's, unchanged.
- The invitee send-failure alert is `C-NOTIFY-2`. It names no Gmail account (C6). The Operator keeps the built `C-NOTIFY-1`.
- Fail-closed screens (AC 6, R2-7): what a non-Operator sees on Home, the Activation Gate, sample review, Blocked Applications, Uncertain Submissions and Application detail before slice E, and in Settings before slice F (F14, `C-PRE-E-*`, `C-PRE-F-*`).
- Time zone and cap in dashboard copy: one zone-label rule, and the built copy that prints "WAT" or "5" gets per-Candidate placeholders. The Operator's rendered text does not change (F15).
- The console shows each Candidate's real Activation Gate state from the first release (C10). The Operator's email shows "Not recorded yet" until their first sign-in after migration (AC 1).
- Settings > Notifications, read-only: the recipient (R2-1), the 21:00 local daily summary and the installation switch (R2-2, R2-3) (F16).
- Wizard step 6 is the built existing-applications feature (C12).
- (r2) Alignment with `architecture.r2.md` (final for API shapes). There is no `/v1/activation` route; gate state comes from `GET /v1/submission/status`, which is guarded. Existing applications work for invitees from slice C, so the locked step 6 variant and `C-PRE-E-7` are removed. A guarded route refuses a non-Operator with 409 `feature_not_yet_available`, and the locked states read `/me.capabilities`. Settings > Notifications reads `GET /me/notification-settings` (slice F). A manual global pause sends no email. E8 ships in slice G. Field names below follow the architecture's "API fields the dashboard needs".
- Corrections against the Eve UI that landed after r1. Page titles use Bricolage Grotesque 600, not Source Serif 4. The ground is cool white with a cobalt accent, not warm. Home is `/dashboard` and Job Sources is `/sources`. Home's cards are stacked (slice 6, CRI-01). Copy uses straight apostrophes. There is no header pause button until slice D builds one ((r3) superseded: slice 7 built it, see F17). Details are under Style decisions.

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
| S18 | (r2) Settings > Notifications (read-only) | Every Candidate |
| S19 | (r2) Fail-closed states before slices E and F (Home card, Activation Gate, Blocked, Uncertain, Application detail, sample review) | Non-Operator Candidates |
| S20 | (r2) Email templates: invitee E1-I, E2-I, E3-I, E4-I, E4-G; band-1 E6 to E9 | Invitees; E9 Operator only |
| S21 | (r3) Built slice 7 controls: header pause control, automation banner, Spend card, Monthly cost section, raise dialog | Operator only (R3-5) |
| S22 | (r3) Fail-closed states before slice D: pasted links saved and waiting, no discovery for the invitee | Non-Operator Candidates |
| S23 | (r3) Invitee spend view and own pause (slice D): the S21 components with per-Candidate data and invitee copy | Non-Operator Candidates |
| S24 | (r4) Job Postings skip reasons for excluded families and the saved keyword (slice B) | Every Candidate |
| S24a | (r4, D17) Job Postings tabs Skipped by rules and Excluded families, with their empty states and count lines (slice B) | Every Candidate |
| S25 | (r4) Home access-request alert (EPIC-0003), Operator-only from slice C | Operator only |
| S26 | (r4) Overlay headers on every EPIC-0002 menu, popover, sheet and dialog (EPIC-0001 D13) | Everyone |
| S27 | (r4) A1 visual no-change review (no new UI) | Operator (review only) |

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

1. A bound Candidate signs in. If onboarding is incomplete, they land on the first incomplete step (F3). Otherwise they land on Home (r2: `/dashboard`, the built route; `/` redirects there).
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
8. Finish: the Candidate lands on Home with toast `C-WIZ-8`. Discovery starts in the next run, even when step 7 was skipped, because all boards are on by default. (r3, R3-3) Before slice D it does not: the invitee's postings aren't evaluated and their pasted links wait (F14 "Before slice D"). The finish toast is then `C-WIZ-8-PRE-D` in place of `C-WIZ-8`. Home shows the Activation Gate checklist (existing `SetupChecklist`) with skipped steps as incomplete items.
9. Save and resume: each step saves only on its primary action. Sign-out, a closed tab or a dropped connection loses only unsaved input in the current step. Next sign-in opens the first step that is neither Done nor Skipped. Unsaved changes in the current step trigger the browser's native "Leave site?" prompt on tab close only; in-app navigation to another step with unsaved changes opens `C-CONFIRM-E2-1`.
10. Save failure: inline `Alert` (destructive) above the primary button with `C-WIZ-ERR-1`; inputs keep their values; "Try again" re-submits. Offline: `C-WIZ-ERR-2`.

Step contents:

| Step | Content | Primary | Skippable |
|---|---|---|---|
| 1 Welcome and consent | Title `C-WIZ-S1-T`. (r1, D6) Data-controller statement `C-WIZ-S1-F0` first, then the six plain-language facts `C-WIZ-S1-F1`…`F6` as a list. Footer line `C-WIZ-S1-VER` (consent text version and date). Required checkbox `C-WIZ-S1-CB`. Link "Read the Privacy page" (new tab). | "Agree and continue" (disabled-looking but focusable until checked; on press without the box, inline error `C-VAL-WIZ-1`) | No |
| 2 AI provider | Reuses the `approve-ai-provider` card (`C-AI-2`, `C-AI-3`, `C-AI-4`) with the Operator's recorded terms and `C-WIZ-S2-1` "checked on {date}". Approve opens `C-CONFIRM-15`. (r1, W3) If the Operator has recorded no terms, the card is replaced by a muted locked fill with `C-WIZ-S2-NONE` and no primary button. Steps 3–7 stay Locked. The page checks again on each poll and on focus, and opens the card once terms exist. (r4, C33, R4-5) The fill names nobody: no email, name or link to the Operator, because no API response to an invitee carries the Operator's address (EPIC-0003 AC 11.22). Blueprint B-WIZ-2. | "Approve Anthropic" (absent when no terms) | No |
| 3 Job Preferences | The Job Preferences form (F4), single page with sections. | "Save and continue" | No |
| 4 Resume and Career Profile | Reuses `upload-resume` then `approve-career-profile` (EPIC-0001 F1 unchanged, including drafting progress and "first draft approved as drafted"). (r1, W4) Until a draft exists, an upload that was interrupted, refused (pages, length, unreadable) or failed returns the step to the upload control, with the matching error (`C-RES-RETRY-1` for interrupted or failed; the EPIC-0001 refusal copy for pages, length or unreadable) and "Upload again". Once a draft exists, the step shows only the draft for approval and no upload control. (r3, R3-3) Drafting is a paid call metered against Eve's ceiling from slice C. A drafting refusal with `failureReason: "cost_paused"` shows `C-RES-COST-1` (before slice D, and after it for a global cost pause) or `C-RES-COST-2` (after slice D, own ceiling, chosen by `GET /me/spend` `costPause.kind`) in place of the upload error, with no "Upload again" button until the pause lifts. The built web sends that value to its default branch, which shows the "no verified facts" copy; that is wrong for every Candidate, the Operator included (the Operator sees `C-RES-COST-O`). | "Approve Career Profile" | No |
| 5 Answers | Reuses `edit-contact-details`, `edit-salary-policy`, `manage-approved-answer` stacked as Sections. | "Continue" | Yes |
| 6 Existing applications | (r2, C12) The built slice 5 feature on `/v1/existing-applications`, scoped to this Candidate. The step reuses the EPIC-0001 r4 form, one application at a time (company, role, employer application URL, requisition ID optional, date applied), the table, `C-EXIST-1` (empty), `C-EXIST-3` (already recorded) and the toast "Existing application added." The primary saves the same `existing_applications_completed_at` as the built "mark complete": it opens `C-CONFIRM-2`, and on confirm the step is Done. "Do this later" leaves the date unset, so the Activation Gate row stays unmet. (r2) The routes `GET/POST /v1/existing-applications` and `POST /v1/existing-applications/complete` are scoped per Candidate from slice A1 and are not guarded, so this step works for every invitee from slice C. Completing it before slice E sets the date, but the gate still can't pass, because samples are refused until then. | "Mark complete and continue" | Yes |
| 7 Job Sources | Catalog boards and verified remote boards as switches, default all on (AC 13.3). No add/remove control **[Operator differs: the Operator manages the catalog from `/sources` (r2: the built route), not the wizard]**. | "Finish setup" | Yes |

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
12. (r4, R4-1, AC 4) Role families. The S4c control lists the nine slice 8 families in slice 8 catalog order, with the slice 8 labels `postings.family.*` (EPIC-0001 slice 8 copy deck r1), so the name in Settings is the name on the Job Postings row and family panel. (r4, D16) `senior_frontend` is labelled "Frontend" (`postings.family.senior_frontend`, changed in slice B); the key is unchanged. Each row has a four-option tier control: Tier 1, Tier 2, Tier 3, Excluded (`prefs.families.tier.*`). Rows stay in catalog order and do not regroup under tier headings: r1's auto-grouping and FLIP move are withdrawn, because nine rows that jump while the Candidate is choosing are harder to scan than a fixed list, and ranking is by tier only. Help `prefs.families.help` under the legend. When one or more families are Excluded, the note `prefs.families.excludedNote` appears under the list in the plain help style with an `EyeOff` icon. Setting the last tiered family to Excluded is refused inline with `prefs.families.error.noneTiered`. The migrated Operator sees their carried-over tiers: Frontend and Hands-on technical lead in Tier 1, Fullstack and Product engineering in Tier 2, the other five in Tier 3, none excluded.
13. (r4) Excluding a family that holds queued Applications asks nothing extra. `C-PREF-APPLIES` already says queued jobs are checked again before they're sent. No count is shown: the client has no per-family queue count, and the re-check happens at submission time.
14. (r4, D15, AC 4) Saved title keyword. One text field, `prefs.keyword.*`, in the "Role families" section directly under the family list, because both decide which postings Eve applies to. Optional, blank by default. Label `prefs.keyword.label` with suffix `prefs.keyword.optional`, help `prefs.keyword.help`, placeholder `prefs.keyword.placeholder`. The help states that postings whose title doesn't contain it are skipped and never submitted, because the effect is invisible on Job Postings until the next check.
    - Validation, client and server, same rules as the slice 8 filter: trimmed; over 100 characters after trimming gives `prefs.keyword.error.tooLong`; a control character other than whitespace gives `prefs.keyword.error.control`. A value that folds to nothing (only zero-width, format or combining characters) is accepted and saved as blank; the field then shows the info line `prefs.keyword.info.empty` until the next load, so the Candidate isn't told it saved a rule that does nothing.
    - While a keyword is saved, a line under the field restates it: `prefs.keyword.active`. It changes only after save, never while typing, so it always describes the saved rule.
    - Clearing the field and saving removes the rule. `C-PREF-APPLIES` covers what happens next.
    - Not on Job Postings. The saved keyword never fills the on-screen title search, is never applied as a default filter, and no "Saved filter" chip, line or count exists (PRD AC 4, D15: as a default filter it would hide its own skipped postings). The on-screen filter stays unsaved, as slice 8 built it.
    - Worst cases are in "Worst-case data (r4)".

#### F5. AI terms re-approval

1. The Operator saves new terms (F12). Every Candidate's approval lapses. **[Operator differs: the Operator's own approval also lapses; their banner adds "You changed these terms on {date}."]**
2. On next poll, every page shows banner `C-TERMS-1` (warning, above content, below the pause banners) with action "Review terms". Home's status card reads "Paused: AI terms changed".
3. "Review terms" opens dialog `C-TERMS-DLG`: what changed (old vs new lines side by side, changed lines marked "Changed"), then the full new terms. Buttons "Not now" and "Approve new terms".
4. Approve: banner disappears, toast `C-TERMS-OK`, paid work resumes subject to other pauses.
5. Not now: dialog closes; banner stays on every page; `/privacy#ai-provider` shows the lapsed state `C-TERMS-LAPSED` with the same "Review terms" action.
6. Failure: dialog stays open, inline destructive alert `C-ERR-SAVE`.
7. During the wizard: if terms change while an invitee is mid-onboarding past step 2, step 2 reverts to not Done, step 4 re-locks if not yet Done, and the wizard routes there with `C-TERMS-WIZ`.

#### F6. Spend and pause (every Candidate)

(r3) Slice 7 built the Operator's half of this flow single-Candidate (F17). Slice D converts it: the built components stay the Operator's, and slice D adds the per-Candidate version below for everyone, the Operator included. Until slice D a non-Operator sees none of it (F14 "Before slice D"). Steps 0 to 8 describe the state after slice D.

(r3) Data after slice D. Three reads, each scoped as the architecture says:
- `GET /me/spend` (every Candidate): `month`, `spent`, `ceiling`, `costPause: { kind: "own" | "global", pausedAt, resumesAt } | null`. Never the global total or any other Candidate's figure (S4).
- `GET /me/automation` (every Candidate): the pause list, step 0.
- `GET /v1/controls` (Operator only, 404 for anyone else after D): `globalPaused`, the global `costPause`, and `spend` with the installation total, the category breakdown and the raise fields. The client calls it only when `/me.isOperator` is true.

0. (r2) Data: `GET /me/automation` returns `running`, `pauses: [{ kind, since, liftableBy }]` with kinds `own`, `operator`, `consent`, `candidate_cost`, `global`, `global_cost`, plus `costPauseResumesAt` and `ownSpend`. The AI terms pause has no `kind` there; the client shows it when `/me.aiTerms.state` is `lapsed`.
1. Home status card and the header show this Candidate's state. Three pause kinds can apply, each its own banner, stacked in this order: Operator global pause (`C-GPAUSE-1`), Candidate's own pause (`C-PAUSE-2`, unchanged), cost pause. The cost pause has two variants: own ceiling (`C-COST-E2-1`) and global ceiling (`C-COST-E2-2`).
2. **[Operator differs]** (r3) Invitees never see "Raise this month's ceiling". Their cost banner is `C-COST-E2-1` or `C-COST-E2-2` with only "See spend" (a `ButtonLink` to `/settings#cost`). The Operator's global cost banner is the built `CostBanner` with `C-COST-1` (r3 text), "Raise this month's ceiling" (the built `RaiseCeiling` trigger, global ceiling), "See spend", plus a new ghost `ButtonLink` "Set ceilings" to `/operator?tab=spend`. The Operator's own-ceiling banner is `C-COST-OWN-O` with "Set ceilings" and "See spend", and no raise button, because the raise dialog changes Eve's ceiling, not theirs.
3. (r3) `/settings#cost`. The built `MonthlyCostSection` keeps its place, title "Monthly cost", split layout and skeleton.
   - Invitee: a new `MyMonthlyCost` body inside the same `Section`. It reuses the built `SpendBar` (the warning tint from 80%) with `aria-label` `C-SPEND-1`, then the line `C-SPEND-1` in the built 14px 500 tabular style, `C-SPEND-NEAR` from 80% as the built `NearCeilingLine` row (`TriangleAlert` icon, one sentence), and `C-SPEND-2`. No category table: AI and browser are the only per-Candidate categories, and the rest are shared (S4). No ceiling row, no raise button.
   - While `costPause` is set, a warning `Alert` heads the section with the same text as the banner (`C-COST-E2-1` or `C-COST-E2-2`) and no action, so a Candidate who followed "See spend" reads why on the page.
   - **[Operator differs]** The Operator keeps the built body: `C-COST-2`, bar, `C-COST-3`, the five-category table, "This month's ceiling" row with `C-COST-5` and "Raise this month's ceiling". Slice D adds one row above the table, "Your own spend", with `C-SPEND-OP-OWN` (their `GET /me/spend` figures), and a link "Set ceilings" under the ceiling row. Their section title stays "Monthly cost" and now means Eve's month.
4. Shared costs (hosting, boards, email) are never shown to invitees. **[Operator differs: the Operator sees them in the built Monthly cost table and in the console's Spend tab.]**
5. (r3) Pause control.
   - Built (slice 7): one `PauseControl` in `site-header.tsx`, before the theme toggle: outline "Pause automation" with `Pause` icon while running, primary "Resume automation" with `Play` while paused, icon-only below 640px with the same accessible name, pause without confirmation (toast `C-PAUSE-1`), resume through `ResumeDialog` (`C-CONFIRM-10`, toast `C-PAUSE-3`). It sets the installation's global pause.
   - Before slice D the built control and its banner render only for the Operator (F14). A non-Operator's header has the sidebar trigger and the theme toggle only.
   - From slice D every Candidate's header has one `PauseControl` wired to their own pause (`PUT /me/automation/pause`, state from `GET /me/automation` `pauses` kind `own`). Same look, labels, toasts and resume confirm as built. The own-pause banner is the built `C-PAUSE-2` row with `ResumeAutomationButton`, also wired to the own pause.
   - **[Operator differs]** The Operator's header gets a second control: the built global control, relabelled. (r4: a popover trigger titled `pause.everyone.title`, F20 rule 5; was a `DropdownMenu`) It is a trigger, outline, label "Everyone" with the `Users` icon (icon-only below 640px, accessible name "Pause for everyone" or "Resume for everyone"), placed before their own control. Items: "Pause automation for everyone" (no confirm, toast `C-GPAUSE-OK`) or "Resume automation for everyone" (confirm `C-CONFIRM-GRESUME`, toast `C-GPAUSE-RESUMED`). While the global pause is on, the trigger turns primary and reads "Everyone paused". The global banner for the Operator is `C-GPAUSE-OP` with the action "Resume for everyone", opening the same confirm. A popover, not a second plain button, keeps two look-alike "Pause automation" buttons out of one header.
   - While the global pause is on, a Candidate's own pause button still works, and the global banner (`C-GPAUSE-1`) says who paused everyone.
6. (r1, O6/P4) Which pauses exist and who lifts each. Automation runs only when none applies.

   | Pause | Set by | Lifted by | Candidate banner | Candidate's control |
   |---|---|---|---|---|
   | Own pause | The Candidate | The Candidate only | `C-PAUSE-2` ("Resume automation") | Header "Pause automation" / "Resume automation" |
   | Operator pause on this Candidate | The Operator | The Operator only | `C-OPPAUSE-1`, no action | None; the header shows a disabled "Paused by the Operator" status with a tooltip, not a button |
   | Consent pause | A new consent version | The Candidate, by agreeing (F2a) | `C-CONSENT-BANNER` | "Review and agree" |
   | AI terms lapsed | A new terms version | The Candidate, by approving (F5) | `C-TERMS-1` | "Review terms" |
   | Global pause | The Operator | The Operator only | `C-GPAUSE-1`, no action. (r2) No email: a manual global pause is shown by this banner and the E3-I status line only | None |
   | Cost pause, own ceiling | Spend | 00:00 UTC on the 1st, or the Operator raising the ceiling | `C-COST-E2-1` (r3: Operator `C-COST-OWN-O`) | "See spend" |
   | Cost pause, global ceiling | Spend | 00:00 UTC on the 1st, or the Operator raising the global ceiling | `C-COST-E2-2` (r3: Operator `C-COST-1`) | "See spend" (r3: Operator also "Raise this month's ceiling") |

   Banners stack in this order: global, Operator pause, consent, terms, cost, own. The Home status card lists every active pause as a row: name, who can lift it, and when (`C-PAUSES-LIST`). Pressing "Resume automation" while other pauses remain lifts only the own pause, and toast `C-PAUSE-PARTIAL` names what still applies.
   **[Operator differs]** On their own account the Operator sees no "Operator pause" row, because they would be pausing themselves; their own pause covers it.
   (r3) The built banner stacks the global pause first and the cost pause second (`AutomationBanner`). Slice D extends the same `BannerRow` list to the order above; it adds rows, not a second banner component. The built `AutomationStatusCard` title rule ("Paused" wins over "Paused for cost") becomes: the first active pause in banner order gives the title, and the card lists every pause as `C-PAUSES-LIST` rows. The cost row reads `C-PAUSES-LIST` "Spend limit" with `{reset}`, replacing the built `C-COST-4` line for invitees. **[Operator differs]** The Operator's global cost row keeps `C-COST-4` (r3 text).
9. (r3) Home's Spend card. Built: `SpendCard` between Today's cap and Needs you, reading `/v1/controls` (installation total, "of USD {ceiling} this month", bar, `C-COST-3`, "See breakdown").
   - Before slice D: Operator only (F14).
   - From slice D the invitee gets the same card fed by `GET /me/spend`: title "Your spend", amount "USD {spent}", second line "of USD {ceiling} this month (UTC)", bar, `C-SPEND-NEAR` line from 80%, link "See spend" to `/settings#cost`. The card is not rendered while `GET /me/spend` fails or is loading; Home does not depend on it, as built.
   - **[Operator differs]** The Operator's card keeps the built content with Eve's total, title "Spend". Their own spend is in Settings only, because for the Operator it differs from Eve's total only by shared costs.
7. (r1, N1) Dropped emails: when `/me.emailShortfall` is not null (slice F), Home shows a dismissible warning `Alert` `C-MAIL-DROP-1` above the status card. It lists `byKind` with counts. "Dismiss" calls `POST /me/email-shortfall/dismiss` and hides it until the next drop. The underlying Applications, Blocked reasons and Confirmed Submissions show as normal. (r2, C4) While the installation's daily summary switch is off, this notice is the only place a Candidate learns about dropped emails. Its copy names no summary, so it reads the same with the switch on or off.
8. (r2, C6) Send failure. Home shows one alert for `latestFailure` from `GET /v1/notifications/status` (the session's Candidate's latest email that failed every attempt; its day is `localDay`), in the built slot directly under the Automation status card (slice 6, CRI-01). The cards stay stacked.
   - **[Operator differs]** The Operator keeps the built `C-NOTIFY-1` word for word. It names "your Gmail account" and the app password, which are the Operator's.
   - Invitees see `C-NOTIFY-2`, which names no Gmail account, no app password and no server setting. Its link goes to the same targets as the built alert: the Application for E1-I and E2-I, `/dashboard` for E3-I, `/settings#cost` for E4-I and E4-G, `/consent` for E6, and `/privacy#ai-provider` for E7.
   - Both alerts use `role="status"`, the `MailWarning` icon and the warning tint, as built. They clear once a later email for that Candidate sends.
   - Before slice F, a non-Operator gets no alert and the client doesn't call `GET /v1/notifications/status` (F14).
   - Home's order, top to bottom: `C-AI-1`, `C-RESTORE-1`, `C-MAIL-DROP-1`, setup checklist, Automation status card (pause rows, discovery line), `C-NOTIFY-1` or `C-NOTIFY-2`, Today's cap card, (r3) Spend card (built slice 7 position), Needs you list, Add a job link.
   - (r3) The built web maps a failed E4 (`costPauseEmailFailedAt`) to `C-NOTIFY-1` with "cost pause" and a link to `/settings#cost`. That stays the Operator's. An invitee's E4-I or E4-G failure arrives as `latestFailure` with `emailType` `cost_pause` or `global_cost_pause` from slice F and uses `C-NOTIFY-2` with "spend limit".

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
1a. (r2, C10) The Activation Gate column shows each Candidate's real gate state from the first console release (slice C), read from `GET /operator/candidates` `gatePassedAt` (null means not passed). Passed shows the success badge "Passed" with the date under it in muted text. Not passed shows the outline badge "Not yet". An invite with no Candidate shows a dash. The migrated Operator row shows the carried-over date. There is no "no until slice 5" placeholder (r1 O4 is obsolete). Before slice E, every non-Operator row reads "Not yet", because those Candidates can't submit samples (F14). The cell's tooltip is `C-OP-GATE-PRE-E`, so the Operator can tell this apart from a stalled Candidate.
1b. (r2, AC 1) The Operator's own row shows `C-OP-EMAIL-NONE` in the Email column while `email` is null, until their first sign-in after migration captures the verified email. The "You" badge shows either way.
2. Row menu actions by state (r4: in a popover titled `op.rowMenu.title` with Close and divider, F20; action labels unchanged):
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

(r3) The Spend tab ships in slice D, with `PUT /operator/candidates/:id/ceiling`. Before D the console has no Spend tab; the Operator manages Eve's ceiling from the built banner and `/settings#cost`, as built. The raise dialog in step 2 is the built `RaiseCeiling` component, reused unchanged except for the D11 copy.

1. "Spend" tab: "This month (UTC)" summary: total spend vs global ceiling meter, split into "Candidates" and "Shared" (hosting, board fetching, shared extraction, email).
2. "Global ceiling" section: "USD {ceiling}" with "Raise this month's ceiling" (EPIC-0001 dialog, max USD 100.00, current month only; next month returns to USD 50.00).
3. "Per-Candidate ceilings" table: email, spent, ceiling, state (Running, Paused for cost). (r3, R3-1) The Operator's own row reads "Follows Eve's ceiling" under the amount while `monthly_ceiling_micros` is null, and the edit button label is "Set a lower ceiling for yourself". Saving a value below Eve's ceiling sets it; a "Follow Eve's ceiling" link under the input clears it. Their state cell can read "Paused for cost" only when they set a lower ceiling. Each ceiling is an inline-editable number (USD, 2 decimals, 0.00 to global ceiling). Save per row on Enter or blur-with-"Save" button; Escape cancels.
4. If the sum of per-Candidate ceilings exceeds the global ceiling, show the info line `C-SPEND-OP-3` (not an error).
5. Validation: above global `C-VAL-CEIL-1`, negative or bad format `C-VAL-CEIL-2`. (r1, S3) Below this month's spend `C-VAL-CEIL-3`, for both a Candidate ceiling and the global ceiling.
6. (r1, S2) When a raised global ceiling expires, any per-Candidate ceiling above the new global ceiling is lowered to it. Those rows show the info badge "Lowered to the limit on {date}", and the audit log records the change.
7. (r1, N1) "Email" section on the Spend tab, from `GET /operator/email-budget`: `C-MAIL-OP-1` (`rolling24hCount` of 400: attempts that reached or may have reached Gmail) with a meter, warning at 300 or more and destructive at 360 or more. A small table shows `droppedByBand` for the last 24 hours: "Account and safety", "Blocked Application", "Confirmed Submission", "Daily summary". It shows counts only, never content or recipients. Empty state `C-MAIL-OP-EMPTY`.

#### F12. Operator: AI terms record

1. "AI terms" tab shows the current record: provider Anthropic, "Checked on {date}", training line, retention line, what is sent, version number, and "{n} of {m} Candidates approved this version".
2. "Update terms" (outline) turns the record into a form with the same fields, prefilled. Footer warning `C-TERMS-OP-1`.
3. Save opens `C-CONFIRM-TERMS`, naming that every approval lapses and paid work stops for everyone until each approves. Confirm: new version saved, toast `C-TERMS-OP-OK`, the approval count resets to 0.
4. The Operator's own approval also lapses (F5).

#### F13. Operator: audit log

1. "Audit log" tab: reverse-chronological rows: time (UTC and local), action, target (email or "Deleted Candidate"), old → new value. Filter by Candidate (select). Paged 50 per page.
2. Candidates see their own entries at `/settings#activity` ("Changes the Operator made to your account"), same columns minus target.

#### F14. (r2) Fail-closed screens before slices E and F (non-Operator Candidates)

Prerequisite: slice C has shipped, so invitees can sign in and onboard, but slice E (submission and the Activation Gate per Candidate) or slice F (notification emails per Candidate) has not (AC 6, R2-7). **[Operator differs: the Operator sees every built slice 5 and slice 6 screen exactly as today, all the way through slices A to F.]**

The client decides from server flags, never from `isOperator` alone. (r2) It reads `GET /me` `capabilities: { submission: "available" | "not_yet", notifications: "available" | "not_yet" }`, which the server computes as `isOperator || CONVERTED[feature]`. Slice E flips `submission` and slice F flips `notifications`, and the normal screens appear with no client release.

(r2) While a flag is `"not_yet"`, the client does not call the routes behind it: `GET /v1/submission/status`, `PUT /v1/submission/automatic`, `GET /v1/submissions`, `GET /v1/submissions/summary`, `GET /v1/samples`, `POST /v1/samples/prepare` and every `/v1/applications/:id/{submission,sample,…,form-answers}` route for `submission`, and `GET /v1/notifications/status` for `notifications`. If one is called anyway, the server answers 409 with body `{ code: "feature_not_yet_available", feature }`. There is no `/v1/activation` route. `/v1/existing-applications` is not guarded and works for invitees.

(r3) Slice 7 adds a third flag. `/me.capabilities` gains `spend: "available" | "not_yet"` (architecture `ConvertedFeature`, slice D flips it). The client reads it the same way. Slice D lands before E and F, so a non-Operator can be in "before D", "after D, before E" or "after E, before F".

(r3) Before slice D (`spend: "not_yet"`). Nothing looks for jobs for the invitee and nothing paid runs for them except Career Profile drafting (R3-3).
1. No slice 7 control. The client does not call `GET /v1/controls`, `PUT /v1/controls/global-pause` or `PUT /v1/controls/ceiling`. It does not render `PauseControl`, `AutomationBanner`, `SpendCard`, `MonthlyCostSection` or `RaiseCeiling`. The header shows the sidebar trigger and the theme toggle. Settings shows no Monthly cost section and `/settings#cost` scrolls to the top of Settings. If one of those calls reaches the API anyway, the 409 `feature_not_yet_available` with `feature: "spend"` hides what it fed, with no toast.
2. Pasted links. Add a job link stays on Home and Job Postings. The help line under the field is `C-PRE-D-HELP`. A link the API accepts comes back with status `waiting_to_be_checked`, the same status a cost pause gives. The toast is `C-PRE-D-TOAST` in place of `C-LINK-1`, `C-LINK-6` or `C-LINK-7`. The row and the posting detail show the built "Waiting to be checked" badge (`Clock` icon, neutral) and the line `C-PRE-D-WAIT`. The detail page shows no Eligibility or Match panels, only the line and "Open employer page", as the built cost-pause state does. The Ranked tab and Home's Add a job link card show `C-PRE-D-COUNT` in place of `C-LINK-11` while any such link exists. No line names a cost pause, a date or a raise: none applies, and the wait ends when an update ships, not on a date.
   - A link already stored for this Candidate shows the built `C-LINK-2` inline, as built.
   - When slice D ships, the first `spend.tick` releases the waiting links. They turn to "Checking" and then get their result like any pasted link. No toast; the 30 s poll and the 5 s "Checking" poll pick it up, as built for the cost pause.
3. Job Postings. The Ranked and Skipped and excluded tabs have nothing for the invitee. (r4, D17) From slice B the empty tabs are Ranked, Skipped by rules and Excluded families. The first-run empty state replaces the built `C-EMPTY-2` (which promises a daily discovery) with `C-PRE-D-EMPTY`. The All tab lists their waiting links.
4. Home. The discovery line on the Automation status card is replaced by `C-PRE-D-DISC`. The status card itself shows `C-PRE-E-1` with the pre-D line (see the copy row), because E has not shipped either.
5. Wizard step 7 (Job Sources) works and saves the selection, with the help line `C-PRE-D-SRC` under the lead.
6. Career Profile drafting (step 4) runs and is metered (R3-3). If Eve's ceiling refuses it, step 4 shows `C-RES-COST-1` (F3).
7. Outcomes and "Delete detailed records" are not guarded (architecture). They serve invitees from slice C on their own Applications, with the built copy. Before slice E an invitee has an Application only from Prepare documents, which needs an evaluated posting, so in practice these screens stay empty until D.

(r3) After slice D, before slice E: `C-PRE-E-1` takes its r2 line again, and the pre-D states above are gone.

Before slice E (`submission: "not_yet"`):
1. Home. The Automation status card shows title `C-PRE-E-1` and its line, and no discovery line changes. (r3) Before slice D the line is the pre-D variant and the discovery line is `C-PRE-D-DISC` (above). Today's cap card is not rendered. The Needs you list is not rendered: no samples exist, and with no submissions nothing can be Blocked or Uncertain. Add a job link stays, and pasted links are checked as normal once the wizard has ended.
2. Setup checklist. (r2) The "Approve 5 samples" item shows the muted state `C-PRE-E-6` with no link, in place of "Start" or "Continue". The "Existing applications" item is done once marked complete, and otherwise behaves like any skipped step (S5). Every other item behaves as built.
3. Activation Gate page (`/activation`, a dashboard route with no API route of the same name). (r2) The client does not call `GET /v1/submission/status`. It builds the card from data it can read: the Career Profile row from the Career Profile, and the existing applications row from `GET /v1/existing-applications` `completedAt`. The card keeps its title "0 of 5 samples approved" and the three requirement rows. The Career Profile row and the existing applications row show their real state, and the samples row shows `C-PRE-E-6`. `C-PRE-E-2` replaces `C-GATE-1` as the card description. "Turn on automatic submission" is not rendered. Neither are the sample tabs or "Prepare samples". In their place, a soft muted fill (DESIGN.md rule 4) repeats the `C-PRE-E-2` title with a `Lock` icon.
4. Sample review (`/activation/:applicationId`). A non-Operator has no samples, so the API returns 404 and the app shows the standard 404 page. No other locked variant is needed.
5. Blocked Applications (`/blocked`) and Uncertain Submissions (`/uncertain`). Each shows its empty state, `C-PRE-E-3a` or `C-PRE-E-3b`. The sidebar items stay, with no count badge.
6. (r2) Wizard step 6 (existing applications) works as F3 describes. It has no locked variant: the Architect scoped `/v1/existing-applications` per Candidate in slice A1 and left it unguarded.
7. Job Postings and Application detail. Where the built UI would show `C-QUEUE-1` ("Queued"), it shows the outline badge "Not queued" with the line `C-PRE-E-4`. Tailored Documents and the Eligibility and Match panels show as normal.
8. A guarded call that reaches the API anyway (a stale tab or a crafted request) gets 409 `feature_not_yet_available` with `feature: "submission"`. The client shows toast `C-PRE-E-5`, nothing changes on screen, and the next `/me` read refreshes `capabilities`.

Before slice F (`notifications: "not_yet"`):
1. No send-failure alert on Home, and the client does not call `GET /v1/notifications/status`. A 409 `feature_not_yet_available` with `feature: "notifications"` only hides the alert, with no toast.
2. Settings > Notifications shows `C-PRE-F-1` in place of the recipient, sender and daily summary rows (F16). The client does not call `GET /me/notification-settings`, which ships in slice F.
3. `C-MAIL-DROP-1` never shows, because nothing is sent for this Candidate and `/me.emailShortfall` stays null.
4. Wizard step 1 and the Privacy page keep `C-WIZ-S1-F3`. It describes how emails work once they start, and it stays true.

Failure path. If `/me` fails to load or has no `capabilities`, the client treats (r3) all three as `"not_yet"` and shows the locked states. (r3) The Operator's built slice 7 controls render only once `/me.isOperator` is known to be true; while `/me` loads, the header shows no pause control, as the built `PauseControl` already hides itself until its data loads. It never shows a submit, approve or turn-on control it can't back.

#### F15. (r2) Time zone and cap in dashboard copy

The built slice 5 and slice 6 copy prints "WAT" and "5" as fixed text. From slice E, each Candidate sees their own time zone and daily cap. The Operator's text must render exactly as it does today, character for character, because their zone is Africa/Lagos and their cap is 5 (AC 1, AC 10).

0. (r2) Inputs: `/me.timeZone` (IANA) and `/me.dailyCap` (1 to 5). From slice E, `GET /v1/submission/status` also returns `cap`, `todayLocalDay` (was `todayWatDay`) and `timeZone`; the client renders those on submission screens.
1. Zone label `{zone}`, decided by the Candidate's IANA time zone and the instant being shown:
   - Africa/Lagos prints "WAT".
   - UTC and Etc/UTC print "UTC".
   - Any other zone prints "UTC" plus the offset at that instant: "UTC+3", "UTC-5", "UTC+5:30". The minus is a plain hyphen. Whole hours drop ":00".
   - Short names like "EAT" or "CET" are not used. Browsers and Node print them differently by locale, and the emails and the dashboard must agree.
2. Dates and times use `{date}, {time} {zone}`, for example "3 Nov 2026, 12:15 UTC+3". `formatWatDateTime` and `formatWatDate` become zone-aware versions with the same output for Africa/Lagos.
3. The built copy changes as follows. Each line gives the r4 text, then the r2 template. An Operator in Africa/Lagos with cap 5 renders the r4 text unchanged.

   | ID | r4 text (built) | r2 template |
   |---|---|---|
   | C-GATE-4 | "The assistant submits up to 5 Applications per WAT day. Pause any time." | "The assistant submits up to {cap} Applications per {zone} day. Pause any time." |
   | C-CONFIRM-4 body | "…up to 5 Applications a day…" | "…up to {cap} Applications a day…" |
   | C-CAP-2 | "{n} of 5. A late confirmation…" | "{n} of {cap}. A late confirmation…" |
   | C-CAP-3 line | "Today's 5 automatic submissions are used…" | "Today's {cap} automatic submissions are used…" |
   | C-CAP-5 | "…sent automatically today (WAT)…" | "…sent automatically today ({zone})…" |
   | C-CAP-6 | "…resumes at 00:00 WAT." | "…resumes at 00:00 {zone}." |
   | Discovery line | "Next discovery: 08:00 WAT" | "Next discovery: {07:00 UTC shown in the Candidate's zone} {zone}". Lagos: "08:00 WAT". Nairobi: "10:00 UTC+3" |
   | F9 column header | "Submitted (WAT)" | "Submitted ({zone})" |
   | C-NOTIFY-1 | "{time WAT}" | Operator only; unchanged |
   | (r4) `postings.firstRun.text` (r4 `C-EMPTY-2`) | "Discovery runs every day at 08:00 WAT across your enabled Job Sources. You can also paste a job link." | `postings.firstRun.textZoned`: "…at {07:00 UTC shown in the Candidate's zone} {zone}…". Lagos renders the built text unchanged. Used from slice D, when invitees first get discovery; before D they see `C-PRE-D-EMPTY` |

4. Not parametrised: the Activation Gate's "5 samples" (`C-GATE-*`, `C-SAMPLE-*`). The gate needs five samples for every Candidate (AC 10).
5. Spend months and cost-pause resets stay in UTC with the local time in brackets (r1, D5).
   (r3, D11) One token, `{reset}`, prints every spend-month reset and cost-pause lift, in the dashboard and in emails:
   - Form: "00:00 UTC on {date} ({local})". `{date}` is the 1st in "1 Nov 2026" form. `{local}` is the same instant in the reader's zone with the F15 label: the time only when the local date is also the 1st ("01:00 WAT", "03:00 UTC+3"), and "{day month}, {time} {zone}" when it is not ("31 Oct, 19:00 UTC-5").
   - When the reader's zone is UTC or Etc/UTC, the brackets are left out: "00:00 UTC on 1 Nov 2026".
   - Operator example: "00:00 UTC on 1 Nov 2026 (01:00 WAT)".
   - The instant comes from the API (`resumesAt`, or the month's `ends_at` after D), never from the client's clock. The built `firstOfNextMonthWat` in `waiting-line.ts` and `firstOfNextMonth` plus `formatWatDate` in `monthly-cost.tsx` and `raise-ceiling-dialog.tsx` derive the date on the client. Slice D replaces them with the API value.
   - Month names ("October 2026" in `C-COST-5`, `C-COST-7`, `C-CONFIRM-18`, the raise field label) name the UTC month from slice D. The built `monthLabel` formats in Africa/Lagos; slice D formats in UTC. The names print the same, because a month key is the 1st.
   - The cutover month. The month current when slice D deploys ends at 00:00 UTC on the 1st, one hour later than WAT. Its reset prints with the same `{reset}` token, so no special copy is needed. There is no banner or toast about the cutover; the audit log records it.
   - Before slice D, the built copy keeps "00:00 WAT" unchanged, because the ledger still resets at 00:00 WAT. Slice D changes the copy in the same release as the cutover. Changing it earlier would print a time an hour wrong.
   (r3) The strings that change in slice D:

   | ID | Built text (slice 7) | r3 text from slice D |
   |---|---|---|
   | C-COST-1 | "…It resumes on its own at 00:00 WAT on {1 Nov 2026}. Your other pause setting is unchanged." | "Paid automation is paused for everyone because the next paid action would have taken Eve's spend this month over USD {ceiling}. It resumes on its own at {reset}." Operator only. The last sentence goes, because "other pause setting" was the single global pause and the banner stack now names each pause |
   | C-COST-4 | "Resumes 00:00 WAT on {1 Nov 2026}, or when you raise this month's ceiling." | "Resumes at {reset}, or when you raise this month's ceiling." Operator only |
   | C-COST-9 | "…Paid automation resumes at 00:00 WAT on {1 Nov 2026}." (both variants) | "…Paid automation resumes at {reset}." Operator only |
   | C-LINK-6, C-LINK-8a, C-LINK-10, C-LINK-10a | "{1 Nov 2026}" and "or you raise this month's ceiling" | Operator: `{date}` becomes `{reset}`; wording unchanged. Invitee: the variants in "Exact copy (r3)" |
   | C-LINK-10, C-LINK-10a | "Saved on {date WAT}" | "Saved on {date} {zone}" (F15 rule) |
   | E4 (Operator) | "On its own at 00:00 WAT on {1 Nov 2026}, when a new month starts…" | "On its own at {reset}, when a new month starts…" |
   | E3 status line (Operator) | "It resumes on {1st of next month}, or sooner if you raise this month's ceiling." | "It resumes at {reset}, or sooner if you raise this month's ceiling." |
   | C-COST-6 (E3, Operator) | "A new month started, so paid automation resumed." | unchanged |
6. Changing the time zone in Job Preferences changes `{zone}` on the next load. A submission keeps the cap day it was counted under (AC 10).

#### F16. (r2) Settings > Notifications (read-only)

Prerequisite: signed in. Route `/settings#notifications`, a `Section layout="split"` after the preferences section. The section has no inputs. The API offers no recipient field (AC 11, N4), and the daily summary switch stays in the server environment (R2-3).

(r2) Data: `GET /me/notification-settings` (slice F) returns `senderConfigured`, `dailySummaryEnabled` (the installation switch), `notifyToSet` (true only for the Operator when `NOTIFY_TO` is set) and `email` (invitee: the address captured at first sign-in; Operator: the captured sign-in email when `notifyToSet` is false, else null). The `NOTIFY_TO` value is never returned. Rows map as follows:
- Invitee "Sent to" fills `{email}` in `C-NOT-TO-I`.
- Operator "Sent to": `notifyToSet` true gives `C-NOT-TO-O1`; false with `email` gives `C-NOT-TO-O2`; false with `email` null gives `C-NOT-TO-O3`.
- Operator "Sent through": `senderConfigured` picks `C-NOT-FROM-O1` or `C-NOT-FROM-O2`.
- "Daily summary": `dailySummaryEnabled` picks the on or off line; `{zone}` comes from `/me.timeZone`.

1. The section title is "Notifications" with description `C-NOT-T`.
2. Three definition rows: "Sent to", "Sent through" and "Daily summary". Each row has one line of copy chosen by state, as listed below.
3. Invitee, after slice F:
   - Sent to: `C-NOT-TO-I`.
   - Sent through: `C-NOT-FROM-I`.
   - Daily summary: `C-NOT-SUM-ON` when the switch is on, `C-NOT-SUM-OFF-I` when it is off.
4. **[Operator differs]**
   - Sent to: `C-NOT-TO-O1` when `NOTIFY_TO` is set. The address itself stays in the worker's environment and is not shown. With `NOTIFY_TO` empty, the row shows `C-NOT-TO-O2` once the sign-in email is captured, and `C-NOT-TO-O3` before that.
   - Sent through: `C-NOT-FROM-O1` when the sender is configured, `C-NOT-FROM-O2` when it isn't.
   - Daily summary: `C-NOT-SUM-ON-O` or `C-NOT-SUM-OFF-O`. Both name the environment key, because the Operator is the only person who can change it.
5. Invitee before slice F (`/me.capabilities.notifications` is `"not_yet"`): one row, `C-PRE-F-1`. The client does not call `GET /me/notification-settings`, which does not exist before slice F. (r2) For the Operator the section is new in slice F, with its route. Before slice F the built Settings page has no Notifications section, and none is added.
6. Loading: one skeleton block the height of three rows. A load failure shows `LoadErrorAlert` in place of the section.
7. The 21:00 local summary time appears only here and in E3-I. Home shows no summary schedule.

#### F17. (r3) Built slice 7 controls: Operator-only from slice C, converted in slice D

Prerequisite: slice 7 merged (`26c498c`, D10). It works for the one Candidate as built until slice A. From slice C there can be other Candidates, and these controls show and change installation-wide spend and pauses (R3-5, C19, C21).

1. Who sees what, by component:

   | Built component | Before slice D | From slice D |
   |---|---|---|
   | `PauseControl` (header) | Operator only. Sets Eve's global pause | Every Candidate: their own pause. Operator also gets the "Everyone" menu (F6 step 5) |
   | `ResumeAutomationButton` + `C-PAUSE-2` banner row | Operator only (global pause) | Every Candidate (own pause). Global row: `C-GPAUSE-1` for others, `C-GPAUSE-OP` for the Operator |
   | `CostBanner` (`C-COST-1`, raise, "See spend") | Operator only | Operator only, global cost pause. Others get `C-COST-E2-2` with "See spend" |
   | `SpendCard` (Home) | Operator only | Operator: as built. Others: "Your spend" variant (F6 step 9) |
   | `MonthlyCostSection` (`/settings#cost`) | Operator only | Operator: as built plus "Your own spend". Others: `MyMonthlyCost` (F6 step 3) |
   | `RaiseCeiling` dialog | Operator only | Operator only, from the cost banner, Settings and the console Spend tab |
   | `AutomationStatusCard` "Paused" / "Paused for cost" | Operator only (others see `C-PRE-E-1`) | Pause rows for everyone (F6 step 6) |
   | `NotifyFailureAlert` with "cost pause" | Operator only | Operator: as built. Others: `C-NOTIFY-2` from slice F |

2. Gating rule. The client renders the left column's components only when `/me.isOperator` is true, and calls `GET /v1/controls` only then. It never infers Operator status from a successful `/v1/controls` read. A 409 (before D) or 404 (after D) from those routes hides the component, with no toast and no error state.
3. Before slice D the Operator sees the built controls character for character. No copy, position or behaviour changes for them until slice D. The global pause they control now stops every Candidate's automation (AC 10), and the built `C-PAUSE-2` text ("Automation is paused. No discovery, document generation or submission runs until you resume.") stays true for that.
4. (r3, OPEN[designer] slice 7 #1) A document generation stopped by a pause. The backend aborts the call, keeps any earlier documents, and returns the Application to `prepared` or `documents_ready` with `failure: null`. Today the page silently drops back to "Generate documents" and the banner is the only explanation.
   - The Application detail's Documents section shows the info `Alert` `C-DOC-PAUSED` above the "Generate documents" button when the Application has no documents, or above the documents viewer when earlier ones were kept. It shows while any pause that stops document generation applies (global, own, Operator, consent, AI terms, either cost pause), read from the same poll as the banner. It names the first such pause in banner order.
   - "Generate documents" stays enabled. Pressing it while paused returns the same result, so the alert stays and the button shows no error. Disabling it would hide why.
   - The alert goes on the next poll once no such pause applies. No toast.
   - The detection is the pause state, not a new failure value, because the contract returns `failure: null`. If the Backend later adds a `paused` failure value, map it to the same alert.
   - Applies to the Operator from slice 7 and to every Candidate from slice D.
5. (r3, OPEN[designer] slice 7 #2) A queued Application whose submission the cost pause refused at the browser reservation. The backend releases the claim and leaves the Application `queued`. The Candidate needs to know it isn't stuck.
   - Yes: show the built "Queued until you resume" badge with `C-LINK-8a` (cost pause only) or `C-LINK-8b` (cost and global or own pause) on that Application's row in Job Postings, on its posting detail and on its Application detail status. These lines already describe "eligible and queued, waiting for the cost pause", so they cover any queued Application, not only pasted ones. No new copy.
   - The rule is the state, not the refusal event: every Application in `queued` while a cost pause applies shows it. The UI derives it from the automation poll, as the r4 contract gap note already allows.
   - The Needs you list and the Today's cap card do not count these, as built for pause holds.
   - Invitee wording from slice D: `C-LINK-8a-I` and `C-LINK-8b-I` (no raise).
6. (r3) Before slice D an invitee cannot reach either state: they have no evaluated posting, so no Application to generate or queue.

#### F18. (r4) Job Postings: excluded families and the saved keyword (slice B, every Candidate)

Prerequisite: slice B shipped. The Candidate has saved Job Preferences with at least one Excluded family, a saved keyword, or both. Invitee postings are evaluated only from slice D (D13), so before D an invitee sees neither reason.

Happy path, excluded family:
1. The Candidate sets Mobile to Excluded in `/settings#preferences` and saves. Toast `C-PREF-SAVED`, line `C-PREF-APPLIES`.
2. At the next evaluation, every Mobile posting for this Candidate is skipped with `excluded_role_family`, with no Match call (architecture "B: excluded families").
3. On Job Postings those postings are on the "Excluded families" tab only ((r4, D17); F18a), with the built Skipped badge and the row reason `postings.list.skipExcludedFamily`. They never appear on Skipped by rules. They never appear on Ranked or All, whatever the on-screen family filter says. Checking "Mobile" in the slice 8 family panel on the All tab gives the slice 8 filter empty state when nothing else matches.
4. The posting detail shows `postingDetail.skipExcludedFamily` in the built skip slot and a ghost `ButtonLink` `postingDetail.changePrefs` to `/settings#preferences`. No Eligibility or Match panel shows, because neither ran; the built pre-filter skip layout is reused.
5. Un-excluding Mobile returns those postings to "Waiting to be checked" at the next run (architecture). The built waiting badge and line apply; no new copy.

Happy path, saved keyword (D15):
1. The Candidate saves the keyword "react". `prefs.keyword.active` appears under the field.
2. At the next evaluation, a posting whose folded title lacks "react" is skipped with `keyword_mismatch`. An untitled posting is skipped the same way.
3. On Job Postings such a posting is on "Skipped by rules" ((r4, D17); F18a) and also on All (only `excluded_role_family` is hidden from All). Its row reason is `postings.list.skipKeyword`, which names no keyword, so a long keyword can't push a row past 3 lines.
4. The posting detail shows `postingDetail.skipKeyword`, quoting the keyword the evaluation used, plus `postingDetail.changePrefs`. That keyword comes from the posting's stored skip detail, never from current preferences, which may have changed since. While `skip_detail` is null the detail shows `postingDetail.skipKeywordNoDetail`. OPEN[backend-engineer]: write the saved keyword (as saved, trimmed) to `candidate_posting.skip_detail` with `keyword_mismatch`.
5. A posting that is both excluded and mismatched shows only the excluded-family reason (architecture evaluation order).
6. A queued Application that a new keyword or exclusion no longer allows is dropped at its re-check and then shows the matching row reason. No toast or banner: `C-PREF-APPLIES` said so at save.

Failure paths: save refusals follow F4 steps 3, 4 and 7; keyword errors are in F4 step 14. A posting with no stored family is classified "Other" as built, so excluding Other covers it.

#### F18a. (r4, D17) Job Postings tabs: Skipped by rules and Excluded families (slice B, every Candidate)

Prerequisite: slice B shipped. Applies to every Candidate, including the Operator, who excludes nothing.

The slice 8 tab "Skipped and excluded" (`tab=skipped`) splits in two. Tab order and URL values:

| Order | Label slot | URL `tab` | Holds | Empty state |
|---|---|---|---|---|
| 1 | `postings.tabs.ranked` "Ranked" | `ranked` | As built | As built: `postings.rankedEmpty.*` (text changed, it named the old tab) |
| 2 | `postings.tabs.skipped` "Skipped by rules" | `skipped` | Status Excluded (a violated Eligibility rule) and status Skipped for every reason except an excluded family: not a software role, unsupported Application System, Match, saved keyword | `postings.skippedEmpty.*` |
| 3 | `postings.tabs.excludedFamily` "Excluded families" | `excluded_family` | Only postings skipped because their role family is Excluded | `postings.excludedEmpty.none` (no family excluded) or `postings.excludedEmpty.some` (families excluded, no posting yet) |
| 4 | `postings.tabs.all` "All" | `all` | Everything except excluded families (D15) | As built (`C-EMPTY-2`) |

Why `keyword_mismatch` sits on Skipped by rules: it shows on All like every rule skip, and the Excluded families tab is exactly what All leaves out. One fact the Candidate can learn: a posting missing from All is on Excluded families (PRD D17).

Why the two names. "Skipped by rules" says why the postings are there without listing four kinds of rule. "Excluded families" uses the tier value the Candidate chose ("Excluded") and the setting's name ("role families"), so it can be read back to `prefs.families.excludedNote`. "Excluded by you" was rejected: the built Excluded badge already means a violated Eligibility rule, and that posting lives on Skipped by rules; "by you" would add a second meaning of "excluded" on the same page. The tab name says "families", which ties it to the setting.

Steps:
1. The tab is in the URL, as built (`?tab=`, then `families`, then `keyword`). Choosing a tab pushes a history entry and keeps the filter, as slice 8 (WEB-17). `excluded_family` is a new valid value.
2. An old link with `?tab=skipped` opens Skipped by rules with its `families` and `keyword` kept. No redirect, no notice: the value didn't change, only what it holds. An excluded-family posting that the old tab listed is now on Excluded families.
3. An unknown `tab` value still opens Ranked and drops the value, as built.
4. Counts. Each tab's count line uses the slice 8 `postings.count.*` slots with that tab's `totalCount`, as built. Tab labels show no count: a request returns one tab's count, and a count on four labels would need four queries per page (architecture "B: four tabs"). The "Showing 25 of 1,204" form and the filtered forms are unchanged.
5. The family filter works on all four tabs, as built. On Excluded families, checking a family that isn't excluded gives the slice 8 filter empty state, `postings.filterEmpty.*`, since no row matches.
6. Excluded families is always shown, also with no family excluded, so the tab set doesn't change when a preference does. Empty, it shows `postings.excludedEmpty.none` with the action `postingDetail.changePrefs` ("Change job preferences", ghost `ButtonLink` to `/settings#preferences`). With families excluded but no posting in them yet, it shows `postings.excludedEmpty.some` and no action. Which one shows depends on whether the Candidate's saved preferences have an Excluded family; OPEN[frontend-engineer]: read it from the Job Preferences query, not from the postings page.
7. All, when the Candidate has at least one Excluded family: one plain muted line under the count line, `postings.allExcludedHint`, with a link to the Excluded families tab that keeps the filter. Without an Excluded family the line is absent, so the Operator's All tab looks as built.
8. Skipped by rules empty: `postings.skippedEmpty.*`, no action. It replaces the slice 8 reuse of `C-EMPTY-2` (FE3-5) on this tab only; All keeps `C-EMPTY-2`. First run (no posting at all) still shows `postings.firstRun.*` on every tab, as built.
9. Rank numbers show on Ranked only, as built. Skipped by rules and Excluded families are newest first, then ID.
10. Overlays: none. Tabs are not an overlay, so the overlay header rule (F20) doesn't apply. The slice 8 family panel keeps its built header.
11. **[Operator differs]** none. The Operator excludes nothing, so their Skipped by rules tab lists exactly what the slice 8 Skipped and excluded tab listed, their Excluded families tab shows `postings.excludedEmpty.none`, and their All tab shows no hint.

Failure paths: a page load error shows the built `LoadErrorAlert` in the tab. A cursor from another tab is refused by the API (400); the client reloads page 1, as built for any bad cursor, with `postings.announce.restarted`.

#### F19. (r4) Access-request alert: Operator-only from slice C (EPIC-0003 OQ7, PRD AC 7 r4)

Prerequisite: EPIC-0003 merged. It ships `AccessRequestAlert` on Home (`dashboard-page.tsx`, directly after `NotifyFailureAlert`) with copy `dashboard.access_requests.*` (EPIC-0003 `copy-deck.r2.md`), shown to every signed-in session until the Operator role exists.

1. Before slice C the only Candidate is the Operator, so nothing changes.
2. From slice C the server omits `accessRequests` from `GET /v1/notifications/status` for everyone but the Operator. The client renders the alert only when the field is present and `/me.isOperator` is true. Both checks stay, so a stale cached status can't show it to an invitee.
3. **[Operator differs]** The Operator sees the built alert word for word in the built slot, after `C-NOTIFY-1` and before Today's cap. Its copy keeps "your Gmail account" and "the server's environment", which are the Operator's. No EPIC-0002 string changes it.
4. An invitee sees no alert, placeholder or count anywhere. Their Home order is the r3 order with no gap.
5. Before slice F an invitee's client doesn't call `GET /v1/notifications/status` (F14), so step 4 holds there trivially.
6. The console doesn't list requests (PRD Future backlog). No tab, badge or link is added.
7. A failed status read hides the alert, as built.

#### F20. (r4) Overlay headers (EPIC-0001 D13)

EPIC-0001 D13 (2026-10-21 12:15Z): every menu, popover and dialog has a visible title, a Close control on the same line and a divider. EPIC-0003 built it as `shared/ui/overlay-header.tsx`: title Bricolage 20/600, wraps to two lines before it clamps, ghost Close 32px (40px on coarse pointers) with an `X` icon and an `sr-only` label, padding 16 16 16 24, bottom border. `closePlacement="end"` puts the body before Close in tab order while Close stays in the header row.

Rules for every EPIC-0002 overlay:
1. The header holds the title (at most 6 words) and Close only. Any description moves into the body, under the divider.
2. Close's accessible name is `overlay.close`, as the slice 8 family panel and the shared `Dialog` and `Sheet` already use.
3. `Dialog`, `AlertDialog` and `Sheet` overlays use `OverlayHeader` (`titleSlot="dialog"` or `"sheet"`). Confirmation and typed-email dialogs use `closePlacement="end"`, so focus still starts on "Cancel" or the field and Close comes last. Close counts as Cancel. While a request is in flight Close is hidden, matching the built rule that Escape doesn't close then.
4. Popovers use the slice 8 family panel pattern (`PopoverHeader` with `PopoverTitle` and `PopoverClose`, then `Separator`), with the panel's 15px/600 title, until `OverlayHeader` has a popover slot. OPEN[frontend-engineer]: add `titleSlot="popover"` when the first EPIC-0002 popover ships, and move the slice 8 panel to it only if it renders identically.
5. No new `DropdownMenu`. A menu with a close button breaks the menu keyboard model (slice 8 Q1), so each r3 menu becomes a popover with a list of action buttons: `role="dialog"` named by its title, focus to the first action on open, Tab through actions and Close, Escape and Close return focus to the trigger.

| Overlay | Kind | Title slot | Was (r3) |
|---|---|---|---|
| People row actions (F10 step 2) | Popover with action list | `op.rowMenu.title` | `DropdownMenu` |
| Operator "Everyone" pause (F6 step 5) | Popover with one action | `pause.everyone.title` | `DropdownMenu` |
| Wizard "Steps" sheet below lg (F3 step 1) | `Sheet` | `C-WIZ-2.sheetTitle` | Sheet with no title row |
| Country combobox (S4a) | Popover with `Command` list | `prefs.country.popoverTitle.*` | Popover with no header |
| Terms re-approval (S7) | `Dialog` | `C-TERMS-DLG.title` | Title with lead in the header |
| Delete account (S8a), Operator delete data (S10b) | `AlertDialog`, `closePlacement="end"` | `C-CONFIRM-DEL`, `C-CONFIRM-OPDEL` titles | Header with description |
| Revoke access, revoke invite, restore, cancel restore, resume one, resume everyone, save terms, unsaved changes | `AlertDialog`, `closePlacement="end"` | each `C-CONFIRM-*` title; save terms uses `C-CONFIRM-TERMS.title` | Header with description |
| Built slice 7 `ResumeDialog` and `RaiseCeiling` | as above | unchanged titles | Operator-only, built. Moved to `OverlayHeader` in slice D, which already touches them, never in A1 (F21) |

One r3 title is over 6 words: `C-CONFIRM-TERMS` "Save new terms and ask everyone to re-approve?" (8). The deck shortens it under `C-CONFIRM-TERMS.title`, and the re-approval point moves to `C-CONFIRM-TERMS.body`. Every other r3 overlay title fits, counting `{email}` as one word.

Built slice 5 to 7 overlays that EPIC-0002 doesn't touch (Outcome dialog, mark-verified dialog, delete-details menu, sign-out confirm) stay as built. They belong to EPIC-0001's spec, and changing them in A1 would fail the no-change review.

#### F21. (r4) A1 visual no-change review (375 and 1280 px)

A1 changes no UI on purpose. The A1 Designer review (architecture roles table) proves the Operator's pages render the same after migration `0013` and cursor version 2. It is a comparison, not a critique: any visible difference is `BLOCKER[frontend-engineer]` or `BLOCKER[backend-engineer]`, never a design change.

Method:
1. Base: the candidate at the commit A0 captured, seeded with the A0 fixtures (`owner-postings.json`) plus a staging copy of the Operator's data. After: the A1 candidate on the same seed after migration.
2. Playwright MCP, signed in as the Operator, light theme, reduced motion, fonts loaded, clock frozen at one instant inside a WAT day and a UTC month and outside 23:00 to 01:00 UTC, so relative dates and reset lines match.
3. Each screen at 375 x 812 and 1280 x 800, full-page screenshots, then a pixel diff. A difference outside the live regions listed per row fails.

| # | Screen and state | Why it's in scope | Live regions allowed to differ |
|---|---|---|---|
| R1 | `/dashboard` with the Operator's real state (status card, cap card, Spend card, Needs you) | Reads submission, controls and notification state that A1 re-keys | "Last checked" times |
| R2 | `/postings?tab=ranked`, no filter, first page | Ranks and counts move to `candidate_posting` | none |
| R3 | `/postings?tab=ranked&families=backend,mobile`, then `keyword=react` | Filtered counts and rank gaps | none |
| R4 | `/postings?tab=ranked` after one "Load more" | Cursor version 2 | none |
| R5 | `/postings?tab=skipped` and `tab=all` | Skip reasons incl. `not_software_role` | none. (r4, D16, D17) A1 still has three tabs and "Senior frontend"; both change in B |
| R6 | Job Postings holding a version 1 cursor, then "Load more" | One restart to page 1 is expected; after a second "Load more" it must equal R4 | the status region message `postings.announce.restarted` |
| R7 | One ranked and one skipped posting detail | `candidate_posting` and `match_evidence` re-key | none |
| R8 | `/applications` and one Application detail with evidence names | Slice 5 and 7 re-key | none |
| R9 | `/activation` with the Operator's passed gate | `activation_state` re-key | none |
| R10 | `/settings` top to bottom, incl. Monthly cost | Slice 7 controls and eligibility settings | none |
| R11 | `/blocked`, `/uncertain` | Slice 5 lists | none |
| R12 | Header pause control and, when seeded, the cost banner | `control_state` stays installation-wide in A1 | none |

4. Dark theme: R1, R2 and R10 again at 1280 only. A1 touches no style, and those three cover every token family.
5. Output: `design-review.md` for A1 with this table, both widths, screenshot paths and diff results. Done when all 12 rows at both widths show no unexplained pixel.
6. Out of scope: anything only an invitee sees (none exist before C) and EPIC-0003's landing page (A1 doesn't touch it).

### References (r4)

Mobbin MCP was available. Three web searches on 21 Oct 2026: job preferences with role types set to a level; a saved keyword that limits which items are included; a filtered list with reasons and an overlay with a title and Close. Slice 8's references (EPIC-0001 slice 8 spec r2) still cover Job Postings and the family panel; EPIC-0003's cover the overlay header.

| Screen | Reference (Mobbin link) | Adopt | Reject |
|---|---|---|---|
| B-PREF-1 role families | [Mercor, Work preferences](https://mobbin.com/screens/fb371f8b-a2a6-4c95-9694-aa94dff2440d) | Split layout with the section's purpose on the left; help under a control says what it does to matching ("We won't reach out about roles below this") | Free-form chips mixing catalog entries and typed tags |
| B-PREF-1 role families | [Uxcel, Workplace type](https://mobbin.com/screens/7f124196-e5e1-4582-88de-6c4cf6e6d26c) | Segmented choices on one row beside a short label | Multi-select segments (a family has exactly one tier) |
| B-PREF-1 role families | [Linear, Customer tiers](https://mobbin.com/screens/361667c3-4fc5-4d0e-b3f1-6b7e5959054f) | Tiers named plainly with a short meaning; exclusions on the same settings page | A separate add-and-remove exclusion list (Eve's catalog is fixed) |
| B-PREF-1 keyword | [Klaviyo, keyword settings](https://mobbin.com/screens/4debfff7-d2b2-482f-badd-2c7cd41ffe25) | Lead sentence states the consequence of a keyword match | A table of many keywords and match modes; Eve has one keyword, one mode |
| B-PREF-1 keyword | [Dribbble, job preferences](https://mobbin.com/screens/941e1d0b-985f-4f09-9632-e0983153b065) | Preference fields in one column with plain question labels | Required markers on optional fields |
| F20 overlays | [Canny, Filters](https://mobbin.com/screens/c150cdcb-8bc6-4b35-8163-ac62a6f611d6) | Title and Close on one header line; the rule explained in words in the body | Building rules from three dropdowns |
| F20 overlays | [Voicenotes, Suggestions](https://mobbin.com/screens/e4c479b8-89d2-465d-99dc-c3be7edd09fd) | Small overlay with a title row, Close at the end, body under it | An "Apply" button in an overlay whose choices apply at once |

### Screen blueprints (r4)

Blueprints for the screens r4 changes, in designer spec-mode format. r3 surfaces keep their flow descriptions above.

#### B-PREF-1. Job Preferences, "Role families" section (wizard step 3 and `/settings#preferences`)

- **Goal**: decide which kinds of jobs Eve applies to, and in what order.
- **Primary action**: the page's existing one, "Save and continue" (wizard) or "Save preferences" (Settings). The section adds none.
- **Reading order**:
  1. `prefs.families.title`, `prefs.families.help`.
  2. Nine fieldsets, legend `postings.family.*`, tier control `prefs.families.tier.tier1` / `.tier2` / `.tier3` / `.excluded`.
  3. `prefs.families.excludedNote` (1 or more Excluded).
  4. `prefs.families.error.noneTiered` (on refusal).
  5. Keyword: `prefs.keyword.label`, `prefs.keyword.optional`, `prefs.keyword.placeholder`, `prefs.keyword.help`, `prefs.keyword.error.*`, `prefs.keyword.info.empty`, `prefs.keyword.active`.
- **Disclosure**: none. The classifier rules behind each family stay hidden; the labels are enough.
- **Wireframe, 375px**:

```
┌─────────────────────────────────────┐
│ Role families                       │
│ Tier 1 jobs rank first. Excluded    │
│ families are skipped.               │
│ Frontend                            │  (r4, D16)
│ [Tier 1][Tier 2][Tier 3][Excluded]  │  4 segments, 40px on coarse
│ Hands-on technical lead             │
│ [Tier 1][Tier 2][Tier 3][Excluded]  │
│ … 6 more rows                       │
│ Other                               │
│ [Tier 1][Tier 2][Tier 3][Excluded●] │
│ ⊘ Postings in an excluded family go │  only when 1+ excluded
│   to the Excluded families tab…     │  (r4, D17)
│                                     │
│ Job title must contain  Optional    │
│ [ e.g. React                      ] │
│ Eve skips jobs whose title doesn't  │
│ contain this and never applies…     │
│ Eve only applies to jobs whose      │  only when saved
│ title contains "react".             │
└─────────────────────────────────────┘
```

- **Wireframe, 1280px** (split layout; each row is label left, tier control right; (r4, D16) "Frontend", (r4, D17) note names Excluded families):

```
│ Role families              │ Frontend                 [Tier 1|Tier 2|Tier 3|Excluded] │
│ Tier 1 jobs rank first.    │ Hands-on technical lead  [Tier 1|Tier 2|Tier 3|Excluded] │
│ Excluded families are      │ …                                                        │
│ skipped.                   │ ⊘ Postings in an excluded family go to the Excluded …    │
│                            │ Job title must contain  Optional                         │
│                            │ [ e.g. React                         ]                   │
│                            │ Eve skips jobs whose title doesn't contain this …        │
```

#### B-POST-0. (r4, D17) Job Postings, four tabs

- **Goal**: find postings by why they are or aren't applied to: ranked, skipped by a rule, or in a family the Candidate excluded.
- **Primary action**: unchanged from slice 8 ("Check link"). The tabs add none.
- **Reading order**: slice 8 B1 with the tab row `postings.tabs.ranked`, `postings.tabs.skipped`, `postings.tabs.excludedFamily`, `postings.tabs.all`; then the filter bar; then on All only, `postings.allExcludedHint` under the count line (1+ Excluded family); then the count line `postings.count.*` for the open tab; then rows or the tab's empty state (`postings.rankedEmpty.*`, `postings.skippedEmpty.*`, `postings.excludedEmpty.none` with `postingDetail.changePrefs`, `postings.excludedEmpty.some`, `C-EMPTY-2` on All).
- **Disclosure**: no count on tab labels (F18a step 4). Why a posting sits on a tab is in its row reason.
- **Wireframe, 375px** (tab row scrolls sideways with the built edge fade; at 360px "All" starts off-screen):

```
│ Ranked  Skipped by rules  Excluded families  All │ ← scroll-x
│         ‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾                         │
│ 🔍 Search titles                    │
│ [ Role family ▾ ]                   │
│ 14 postings                         │  count line for this tab
│ … rows …                            │
```

Excluded families, empty, no family excluded:

```
│ No excluded role families           │  h2
│ Set a role family to Excluded in    │
│ your job preferences and its        │
│ postings move here. Eve never       │
│ applies to them.                    │
│ Change job preferences              │  ghost ButtonLink
```

All, with an Excluded family:

```
│ 13 postings                         │
│ Postings in excluded role families  │  muted, link on the tab name
│ aren't listed here. See Excluded    │
│ families.                           │
```

- **Wireframe, 1280px**: the four tabs fit on one row in the 760px content column (about 420px of labels); no scroll. Empty states sit in the list region as built for `C-EMPTY-2`.

#### B-POST-1. Job Postings, skip reason rows ((r4, D17) Skipped by rules and Excluded families tabs)

- **Goal**: see why a posting won't be applied to.
- **Primary action**: unchanged from slice 8 ("Check link"). Rows add no button.
- **Reading order**: slice 8 B1, with two new reason lines in the row reason slot: `postings.list.skipExcludedFamily` (Excluded families tab, (r4, D17)), `postings.list.skipKeyword` (Skipped by rules and All).
- **Disclosure**: the keyword text and the preferences link are on the detail page (B-POST-2).
- **Wireframe, 375px** (rows only):

```
│ Flutter Developer                   │
│ Beta Ltd · via Lever                │
│ ⊘ Skipped                           │
│ Skipped: Mobile is an excluded role │
│ family.                             │
│─────────────────────────────────────│
│ Platform Engineer                   │
│ Gamma · via Greenhouse              │
│ ⊘ Skipped                           │
│ Skipped: the title doesn't contain  │
│ your saved keyword.                 │
```

At 1280px the line sits under the badge in the Status column, as built for other skip reasons. No layout change.

#### B-POST-2. Posting detail, skipped by preference

- **Goal**: understand the skip and reach the setting.
- **Primary action**: none filled. `postingDetail.changePrefs` is a ghost `ButtonLink`; "Open employer page" stays as built.
- **Reading order**: title and meta → Skipped badge → `postingDetail.skipExcludedFamily`, `postingDetail.skipKeyword` or `postingDetail.skipKeywordNoDetail` → `postingDetail.changePrefs` → "Open employer page" → "Show full posting".
- **Disclosure**: no Eligibility or Match panels (they didn't run).
- **Wireframe, 375px**:

```
│ Platform Engineer                   │
│ Gamma · via Greenhouse              │
│ ⊘ Skipped                           │
│ Skipped: the title doesn't contain  │
│ "react", your saved keyword, so Eve │
│ won't apply to it.                  │
│ Change job preferences              │  ghost ButtonLink
│ [ Open employer page ]              │
```

#### B-WIZ-2. Wizard step 2, no AI terms recorded

- **Goal**: know why setup stopped and that nothing is needed from the invitee.
- **Primary action**: none. "Sign out" in the header stays.
- **Reading order**: step title → muted fill with `Lock`: `C-WIZ-S2-NONE.title`, `C-WIZ-S2-NONE.body` → rail shows steps 3 to 7 Locked.
- **Disclosure**: none. No Operator address anywhere (C33).
- **Wireframe, 375px**:

```
│ Step 2 of 7                 Sign out│
│ AI provider                         │
│ ┌─────────────────────────────────┐ │
│ │ 🔒 Eve isn't ready for AI yet    │ │
│ │ Ask the person who invited you  │ │
│ │ to finish setup. This step      │ │
│ │ opens as soon as they do.       │ │
│ └─────────────────────────────────┘ │
```

#### B-HOME-1. Home, Operator with waiting access requests

- **Goal** (Operator): see that requests are stuck and why.
- **Primary action**: none added; the alert has no button, as built.
- **Reading order**: r3 Home order, with `dashboard.access_requests.*` immediately after `C-NOTIFY-1` and before Today's cap. Invitee: absent.
- **Wireframe**: EPIC-0003's, unchanged.

### Feedback matrix (r4)

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Preferences saved with a family or keyword change | Toast plus the persistent applies line | Neutral | Plain | Sonner default | `C-PREF-SAVED`, `C-PREF-APPLIES`, `prefs.keyword.active` | Edit again |
| Last tiered family set to Excluded | Inline under the list, announced; error summary entry | Destructive | Strong | `CircleAlert` | `prefs.families.error.noneTiered`, `C-PREF-SUM` | Put a family in a tier |
| Keyword over 100 characters | Inline field error | Destructive | Strong | `CircleAlert` | `prefs.keyword.error.tooLong` | Shorten |
| Keyword with a control character | Inline field error | Destructive | Strong | `CircleAlert` | `prefs.keyword.error.control` | Remove it |
| Keyword folds to nothing | Inline info line after save | Info | Plain | `Info` | `prefs.keyword.info.empty` | Type letters or digits |
| A family is excluded (state) | Persistent note | Neutral | Plain | `EyeOff` | `prefs.families.excludedNote` | Change the tier |
| Posting skipped, excluded family | Status label, row and detail | Neutral | Plain | built Skipped icon | `postings.list.skipExcludedFamily`, `postingDetail.skipExcludedFamily` | `postingDetail.changePrefs` |
| Posting skipped, keyword | Status label, row and detail | Neutral | Plain | built Skipped icon | `postings.list.skipKeyword`, `postingDetail.skipKeyword`, `postingDetail.skipKeywordNoDetail` | `postingDetail.changePrefs` |
| Queued Application dropped by a preference change | Status label only (row turns Skipped) | Neutral | Plain | built Skipped icon | the matching row reason | Change preferences |
| Step 2 with no AI terms | Locked fill, steady | Neutral | Plain | `Lock` | `C-WIZ-S2-NONE.title`, `.body` | None needed; re-checked on poll and focus |
| Access requests waiting or failed (Operator) | Alert panel, built | Warning | Strong | `MailWarning` | `dashboard.access_requests.*` | Fix Gmail in the server environment |
| Overlay opened | Title, Close, divider | Neutral | Plain | `X` | the overlay's title slot, `overlay.close` | Escape, Close |
| (r4, D17) Tab changed or opened from a link | Count line of that tab, announced by the built status region | Neutral | Plain | none | `postings.count.*`, `postings.announce.viewSettled` | Choose another tab |
| (r4, D17) Skipped by rules empty | Empty state in the list region | Neutral | Plain | none | `postings.skippedEmpty.title`, `.text` | None needed |
| (r4, D17) Excluded families empty, no family excluded | Empty state with a link | Neutral | Plain | `EyeOff` | `postings.excludedEmpty.none.title`, `.text`, `postingDetail.changePrefs` | Change job preferences |
| (r4, D17) Excluded families empty, families excluded | Empty state, no action | Neutral | Plain | `EyeOff` | `postings.excludedEmpty.some.title`, `.text` | None needed |
| (r4, D17) All tab while a family is excluded | Persistent muted line | Neutral | Plain | none | `postings.allExcludedHint` | Link to Excluded families |
| (r4, D17) Ranked empty | Empty state, as built | Neutral | Plain | none | `postings.rankedEmpty.title`, `.text` | None needed |
| (r4, D17) Cursor from another tab refused (400) | Built restart to page 1, status region | Neutral | Plain | none | `postings.announce.restarted` | None needed |

### Status map (r4)

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Skipped: excluded role family | Plain | Neutral (built Skipped badge) | built Skipped icon | The Candidate's own settled choice; nothing to act on unless they change their mind. (r4, D17) Listed on Excluded families only |
| Skipped: keyword mismatch | Plain | Neutral (built Skipped badge) | built Skipped icon | Same: their own rule, settled. (r4, D17) Listed on Skipped by rules and All |
| (r4, D17) Tab: Skipped by rules | Plain | Neutral, built tab style | none | A list, not an alert; holds settled rule skips and Eligibility exclusions |
| (r4, D17) Tab: Excluded families | Plain | Neutral, built tab style, no destructive tint | none | The Candidate's own opt-out. A red or muted tab would read as a fault or as disabled |
| (r4, D17) Excluded families empty | Plain | Neutral | `EyeOff` | A normal state; for the Operator it is permanent |
| Excluded tier selected | Plain | Neutral, built `ToggleGroup` pressed style, no destructive tint | none | Excluding is a normal choice. A red segment would read as a fault |
| Step 2 locked, no terms | Plain | Neutral muted fill | `Lock` | Waiting on someone else; the invitee can't act |
| Access requests waiting (Operator) | Strong | Warning | `MailWarning` | Built by EPIC-0003: requests are deleted after 90 days unless the Operator acts |

### Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| S1 Sign-in (`/sign-in`) | Google sign-in and refusals | Card panel, title, description, "Sign in with Google", note, alert slot | Extend `SignInNotice` union with `not-invited`, `invite-expired`, `email-mismatch`, `revoked`, `unverified`. Copy moves from "the Google account it was set up with" to invite wording |
| S1a Signed out after deletion (`/signed-out?reason=deleted`) | Confirms deletion | Card panel, `C-DEL-DONE`, link "Back to sign-in" | No shell |
| S2 Wizard shell (`/onboarding/*`) | Frames the 7 steps | Slim header (logo, "Step {n} of 7", Sign out), step rail or "Steps" disclosure, 760px content column, footer action bar | Replaces `AppShell` for invitees until finish. Invitee only |
| S15 (r1) Consent re-accept gate (`/consent`) | Accept a new consent version | Wizard shell without rail, "What changed" list, full text, checkbox, "Agree and continue", "Not now" link | Invitee only. "Not now" leads to the restricted shell (Your data, Privacy, Sign out) |
| S16 (r1) Pauses list on Home | Shows every active pause and who lifts it | Rows: icon, pause name, "Lifted by …", resume time or action | Replaces the single-state line on the Home status card |
| S17 (r1) Dropped-email notice | Tells a Candidate that emails weren't sent | Warning `Alert`, list of kinds with counts, "Dismiss" | Home only |
| S17a (r2) Send-failure alert | Says the latest email to this Candidate failed | Built `NotifyFailureAlert`: warning `Alert`, `MailWarning`, `role="status"`, title, text, link "See what wasn't sent" | Operator: `C-NOTIFY-1` unchanged. Invitee: `C-NOTIFY-2`. Under the Automation status card in Home's stacked column. Absent for non-Operators before slice F |
| S18 (r2) Settings > Notifications | Who gets emails, how, and whether a daily summary goes out | `Section layout="split"`, three definition rows, no inputs | F16. Read-only. Invitee before slice F: one row `C-PRE-F-1` |
| S19 (r2) Fail-closed states | Stops a non-Operator from reaching unconverted submission code | Automation status card variant `C-PRE-E-1`; gate card with `C-PRE-E-2` and a locked fill; Blocked and Uncertain empty states `C-PRE-E-3a`, `C-PRE-E-3b`; "Not queued" badge with `C-PRE-E-4`; refusal toast `C-PRE-E-5` on 409 `feature_not_yet_available`; Settings row `C-PRE-F-1` | F14. Driven by `/me.capabilities`. (r2) No step 6 variant. Today's cap card and Needs you list not rendered. Sample review is a 404. (r3) Before D also: no slice 7 control, waiting links (S22), `C-PRE-D-DISC` |
| S20 (r2) Email templates | Invitee and band-1 emails | See "Email templates (r2)" | Rendered by the backend. Same block renderer and HTML shell as the built E1 to E3 |
| S2a Step rail item | One step with state | Icon, label, "Optional now" tag, `aria-current` | States: Done, Current, Deferred, Available, Locked |
| S3.1–S3.7 Wizard steps | One step each | See F3 table | Steps 2, 4–7 reuse existing features; only steps 1 and 3 are new UI |
| S4 Job Preferences form | Edit preferences | Sections: Location and hours; Work arrangement; Exclusions; Pay; Role families; Seniority and employment; Daily cap; Document emphasis | Same component in step 3 and `/settings#preferences`; primary label differs ("Save and continue" vs "Save preferences") |
| S4a Country picker (multi) | Work authorization, excluded countries | `Command`-based combobox in a `Popover`, chips below with remove buttons | Home country chip in authorization is locked (`Lock` icon, no remove, tooltip `C-PREF-HOME-LOCK`); home country absent from excluded options |
| S4b Pay field group | Floor and preferred pay | Amount input (tabular), currency `NativeSelect` (exchange-rate table list), period toggle Month/Year, fixed "gross" or "net" suffix label | Two separate groups; preferred pay labelled net, never pre-filled from floor |
| S4c Role family ranking | Tier each family | (r4) 9 rows in slice 8 catalog order, labels `postings.family.*`; each row: family name and tier `ToggleGroup` (Tier 1, Tier 2, Tier 3, Excluded). No grip handle, no regrouping. `prefs.families.excludedNote` under the list | Keyboard: Tab to row, arrow keys inside the group. Ranking is by tier only (AC 4). B-PREF-1 |
| S4g (r4) Saved title keyword | Limit which postings Eve applies to (D15) | `Input`, help, active line, info line | Optional. Never applied on Job Postings. B-PREF-1, F4 step 14 |
| S24a (r4, D17) Job Postings tabs | Four tabs and their empty states | Built `Tabs` with four items; empty states reuse the built `EmptyState`; All hint is muted text with a `Link` | F18a, B-POST-0 |
| S24 (r4) Preference skip reasons | Explain postings skipped by the Candidate's own settings | Row lines `postings.list.skip*`; detail lines `postingDetail.skip*` and `postingDetail.changePrefs` | F18, B-POST-1, B-POST-2 |
| S25 (r4) Access-request alert | Tell the Operator requests are stuck | EPIC-0003 `AccessRequestAlert`, unchanged | Only when `accessRequests` is present and `/me.isOperator`. F19 |
| S26 (r4) Overlay header | Title, Close, divider | EPIC-0003 `OverlayHeader`; popovers use the slice 8 header pattern | F20 |
| S10c (r4) People row actions | Row actions for one person | Popover titled `op.rowMenu.title`, action buttons by row state (F10 step 2) | Replaces the r3 `DropdownMenu` (F20 rule 5) |
| S4d Checkbox group | Seniority, employment types, excluded industries | `Checkbox` list in a `fieldset` with `legend` | Industries: 7 fixed entries |
| S4e Daily cap stepper | 1–5 | `RadioGroup` rendered as 5 segmented buttons | Radio, not free input, so out-of-range is impossible |
| S4f Emphasis themes | Up to 3 phrases | 3 text inputs with "{n}/60" counters | Optional |
| S5 Home after wizard | Shows what's missing | Existing `SetupChecklist` plus rows for deferred steps 5–7. (r2) Below it, the built stacked column: Automation status card, send-failure alert, Today's cap card, Needs you list, Add a job link | Deferred rows: "Continue" link to the Settings or page that owns the data. (r2) Home is `/dashboard`. Before slice E, a non-Operator sees F14's variant |
| S5a (r2) Wizard step 6 | Existing applications | Built existing-applications table and one-at-a-time form, `C-EXIST-1`, `C-EXIST-3`, primary "Mark complete and continue" opening `C-CONFIRM-2` | Same data as the gate row. (r2) Unguarded and per Candidate from slice C, so no locked variant |
| S6 Pause/spend banners | Tell the Candidate why work stopped | Banner stack: global pause, own pause, cost (own/global), terms lapsed | (r3) Built in slice 7 as `AutomationBanner` (`BannerRow`: full width under the header, warning tint, not dismissible, `role="status"`, actions full width below 640px) with two rows, global pause then cost. Operator only before D. Slice D adds rows in the F6 order and per-Candidate data |
| S6a Spend meter (`/settings#cost`) | Month spend vs ceiling | `Progress`, "USD {spent} of USD {ceiling}", breakdown table, `C-SPEND-2` | (r3) Built as `MonthlyCostSection`, Operator only before D. From D: invitee body `MyMonthlyCost` (bar, `C-SPEND-1`, `C-SPEND-NEAR`, `C-SPEND-2`, no table, no raise); Operator body as built plus "Your own spend" and "Set ceilings" |
| S6b (r3) Header pause control | Pause and resume | Built `PauseControl` + `ResumeDialog` (`C-CONFIRM-10`) | Operator only before D (global pause). From D: everyone's own pause; the Operator also gets the "Everyone" popover (r4, F20; was a `DropdownMenu`) with `C-CONFIRM-GRESUME` |
| S6c (r3) Spend card (Home) | Month spend at a glance | Built `SpendCard` | Operator only before D. From D: invitee "Your spend" variant on `GET /me/spend` |
| S6d (r3) Raise ceiling dialog | Raise Eve's ceiling for this month | Built `RaiseCeiling` and its `C-CONFIRM-18` | Operator only, always. Copy changes in D (F15 step 5) |
| S6e (r3) Paused generation alert | Explain why documents weren't made | Info `Alert` `C-DOC-PAUSED` in the Documents section | F17 step 4. Operator from slice 7's fix; everyone from D |
| S22 (r3) Pre-D waiting link | A link saved but not checked before slice D | Built "Waiting to be checked" badge, `C-PRE-D-WAIT`, `C-PRE-D-COUNT`, toast `C-PRE-D-TOAST`, help `C-PRE-D-HELP`, empty `C-PRE-D-EMPTY` | F14 "Before slice D". Same component as the built cost-pause waiting state; only the lines differ |
| S7 Terms re-approval dialog | Approve new terms | `Dialog` with diff table (Line, Before, Now, "Changed" badge), full terms, "Not now", "Approve new terms" | Opened from banner, Privacy card or wizard step 2 |
| S8 Your data (`/settings#your-data`) | Export and delete | Two Sections: Export (button, status row, download link), Delete (outline destructive button) | Invitee only. Absent for Operator |
| S8a Delete confirmation dialog | Destructive confirm | `AlertDialog`, deletion list, typed-email `Input`, "Cancel", "Delete account" | Shared with Operator delete-data (S10b) |
| S8b Activity (`/settings#activity`) | Operator actions on this account | Rows: time, action, old → new | Empty: `C-ACT-EMPTY` |
| S9 Console shell (`/operator`) | Operator area | `AppShell` + "Operator" sidebar item (`ShieldCheck` icon), `Tabs`: People, Spend, AI terms, Audit log, Job sources | Operator only; others get 404 page, and no sidebar item |
| S9a Seats section | Seat use and limit | "{used} of {limit} seats used", segmented bar, "Change limit" | |
| S9b Invite form | Create invite | Email `Input`, "Create invite" | Primary of People tab |
| S9c Share-link box | Show URL to send | Read-only mono URL, "Copy link", `C-INV-SHARE` | Shown after create and from row menu |
| S10 People table | Candidates and invites | Columns: Email; State badge (Invited, Expired, Active, Revoked, Restore pending (r1), Deleting); (r1, O5) Invite dates: created, expires, accepted, revoked (stacked, muted); (r1, A4) AI terms: "Approved v{n}" (success), "Lapsed" (warning), "Never approved" (outline); Invited / expires; Last sign-in; Onboarding ("Step {n} of 7" or "Done"); Activation Gate (r2, C10: real state from slice C on; "Passed" with the date under it, "Not yet" or a dash; Operator email `C-OP-EMAIL-NONE` until captured); Automation (Running, Paused, Paused for cost, Paused: AI terms); Spend "USD {spent} / {ceiling}"; This month: Confirmed, Uncertain, Blocked (three numeric columns); row menu | Metadata and counts only. No career field ever. Below md: rows become stacked definition lists |
| S10a Revoke dialog | Confirm revoke | `AlertDialog` `C-CONFIRM-REV` | |
| S10b Delete data dialog | Delete revoked Candidate | S8a with Operator copy `C-CONFIRM-OPDEL` | Only on revoked rows |
| S11 Spend tab | Ceilings | Month meter (Candidates vs Shared), global ceiling row + raise dialog, per-Candidate ceilings table with inline edit | (r3) Ships in slice D. The raise dialog is the built `RaiseCeiling`. The Operator's own row "Follows Eve's ceiling" (R3-1) |
| S12 AI terms tab | Record terms | Read view, edit form (date, training, retention, what's sent), version, approval count | |
| S12a Terms change confirm | Confirm lapse | `AlertDialog` `C-CONFIRM-TERMS` | |
| S13 Audit log tab | Read log | Table, Candidate filter, pagination | |
| S14 Privacy (`/privacy`) | Same facts as step 1. (r1, D6, O3) Public: no sign-in, rendered without the app shell when signed out (logo header, 760px column, "Sign in" link) | (r1) Data-controller statement `C-WIZ-S1-F0` first, consent version line `C-WIZ-S1-VER`. The AI provider card shows only when signed in. Existing page + Operator-access section with `C-WIZ-S1-F1`…`F6`, AI provider card (approved, lapsed, unapproved states) | Reachable during the wizard |
| Empty/loading/error per surface | | See Interaction patterns | |

### Exact copy

(r2) Straight apostrophes and quotes, as the built copy uses (`submission-copy.ts`, `notifications` copy); r1 said curly. Sentence case, no exclamation marks. `{}` are variables. Dates render "20 Oct 2026". (r2) Times render in the Candidate's Job Preferences time zone with the `{zone}` label from F15, unless a line says UTC.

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
| C-WIZ-8-PRE-D | (r3) Finish toast before slice D | "Setup finished. Eve starts looking for jobs for you in a later update. Links you paste are saved until then." |
| C-WIZ-9 | Paste refused | "Finish setup before adding job links." Action "Go to setup" |
| C-WIZ-LATER | Secondary button, steps 5–7 | "Do this later" |
| C-WIZ-LATER-HELP | Under buttons, steps 5–7 | "You can finish this later from Home. Automatic submission waits until it's done." |
| C-WIZ-ERR-1 | Save failed | "Couldn't save this step. Your answers are still here. Try again." Button "Try again" |
| C-WIZ-ERR-2 | Offline | "You're offline. Your answers are still here. Save again when you're back online." |
| C-WIZ-S1-T | Step 1 title | "Welcome to Eve" |
| C-WIZ-S1-INTRO | Step 1 lead | "Eve finds jobs that fit your preferences, writes tailored documents from your approved Career Profile, and submits applications within a daily limit you set. Before you add anything, here's who can see what." |
| C-WIZ-S1-F0 | (r1, D6; r4, C33: no name, see deck) Data-controller statement | r3: "{Operator name or email} runs this Eve and is responsible for the data stored on it (the data controller). They administer the server Eve runs on." |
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
| C-WIZ-S2-NONE | (r1, W3; r4, C33) No terms recorded | (r4) Title "Eve isn't ready for AI yet". Body "Ask the person who invited you to finish setup. This step opens as soon as they do." The r3 body named `{Operator email}`, which no response to an invitee now carries; the repeated title is cut. Keys `C-WIZ-S2-NONE.title`, `.body` |
| C-RES-RETRY-1 | (r1, W4) Interrupted or failed upload | "Your resume didn't finish uploading, so it wasn't saved. Upload it again." Button "Upload again" |
| C-RES-COST-1 | (r3) Drafting refused, Eve's monthly limit (invitee) | "Eve has reached its monthly spending limit, so it can't draft your Career Profile yet. Nothing was sent to Anthropic. Upload your resume again after {reset}, or once the person who runs your Eve raises the limit." |
| C-RES-COST-2 | (r3) Drafting refused, own ceiling (invitee, slice D) | "Drafting would take your spend this month over USD {ceiling}, so it didn't run. Nothing was sent to Anthropic. Upload your resume again after {reset}, or once the person who runs your Eve raises your ceiling." |
| C-RES-COST-O | (r3) Drafting refused, Operator | "Paid automation is paused for cost, so drafting didn't run. Nothing was sent to Anthropic. Upload your resume again after {reset}, or raise this month's ceiling." Link "See spend" to `/settings#cost`. Before slice D `{reset}` prints the built "00:00 WAT on {1 Nov 2026}" |
| C-CONSENT-T | (r1, W2) Gate title | "Updated terms for using Eve" |
| C-CONSENT-1 | Gate lead (r4, C33: see deck) | r3: "{Operator name or email} updated these terms on {date}. Read what changed and agree to keep using Eve." |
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
| C-ELIG-REGION-2 | (r1, E1) Unread region | `Unverified: "{region text}" isn't a region Eve recognises.` (r2: straight quotes) | |
| C-PREF-CAP-WARN | Cap below today | "You've already had {count} automatic submissions today. No more will be sent today." | |

#### Pause, spend, terms

| ID | Where | Text |
|---|---|---|
| C-GPAUSE-1 | Banner, Operator global pause (invitee) | "Automation is paused for everyone by the person who runs your Eve. Nothing is checked or sent until they resume it." |
| C-GPAUSE-OP | Banner, global pause (Operator) | "Automation is paused for every Candidate." Action "Resume for everyone" |
| C-OPPAUSE-1 | (r1, O6/P4; r4, C33: see deck) Banner, Operator paused this Candidate | r3: "{Operator name or email} paused your automation. Only they can resume it. Links you paste are still checked and queued." |
| C-OPPAUSE-OK | (r1) Operator toast | "Automation paused for {email}. Only you can resume it." |
| C-PAUSES-LIST | (r1; r4, C33: `{Operator}` replaced, see deck) Home pause rows | "Your pause: lifted by you." / "Paused by {Operator}: lifted by them." / "Updated terms: lifted when you agree." / "AI terms: lifted when you approve." / "Paused for everyone: lifted by {Operator}." / (r3) "Spend limit: lifts at {reset}." |
| C-GPAUSE-OK | (r3) Operator toast, global pause on | "Automation paused for everyone. Running work stops within a minute." |
| C-GPAUSE-RESUMED | (r3) Operator toast, global pause off | "Automation resumed for everyone. Each person's own pauses still apply." |
| C-CONFIRM-GRESUME | (r3) Operator confirm | Title "Resume automation for everyone?" Body "Discovery, document generation and submission start again for every person whose own pauses are off, under their rules and daily caps. Cost pauses stay as they are." Buttons "Cancel", "Resume for everyone" |
| C-PAUSE-PARTIAL | (r1) Toast | "Your pause is off. Still paused: {list}." |
| C-MAIL-DROP-1 | (r1, N1) Home notice | Title "Some emails weren't sent". Body "{N} emails were not sent because the server's daily email limit was reached: {kind} ({count}), … Everything they were about is shown here as usual." Button "Dismiss" |
| C-MAIL-OP-1 | (r1, N1) Console | "{count} of 400 emails sent in the last 24 hours" / help "Above 360, only safety and Blocked Application emails go out. Above 390, only safety emails. Dropped emails aren't retried." |
| C-MAIL-OP-EMPTY | (r1) Console | "No emails dropped in the last 24 hours." |
| C-COST-E2-1 | Banner, own ceiling (invitee) | (r3: `{reset}` from F15 step 5) "Paid automation is paused because the next paid action would take your spend this month over USD {ceiling}. It resumes at {reset}, or sooner if the person who runs your Eve raises your ceiling. Links you paste are saved and checked then." Action "See spend" |
| C-COST-E2-2 | Banner, global ceiling (invitee) | (r1, S4: no amount shown; r3: `{reset}`) "Paid automation is paused because Eve has reached its monthly limit. It resumes at {reset}, or sooner if the limit is raised. Links you paste are saved and checked then." Action "See spend" |
| C-COST-1 | Operator, global ceiling | (r3) Built text until slice D. From slice D: "Paid automation is paused for everyone because the next paid action would have taken Eve's spend this month over USD {ceiling}. It resumes on its own at {reset}." Actions "Raise this month's ceiling", "See spend", "Set ceilings" (F15 step 5) |
| C-COST-OWN-O | (r3, R3-1) Operator, own ceiling (only when they set one below Eve's) | "Your own paid automation is paused because the next paid action would take your spend this month over the USD {ceiling} you set for yourself. Other people aren't affected. It resumes at {reset}, or sooner if you raise or clear your own ceiling." Actions "Set ceilings", "See spend" |
| C-SPEND-1 | Meter label | "USD {spent} of USD {ceiling} this month (UTC)" |
| C-SPEND-2 | Under meter (invitee) | (r3) "The person who runs your Eve sets this ceiling. Spend resets at {reset}." |
| C-SPEND-NEAR | Line at 80% or more (r3: a line in the built `NearCeilingLine` style, not a badge) | (r3) "You've used {percent}% of your ceiling. Paid automation pauses before it goes over USD {ceiling}." |
| C-SPEND-OP-OWN | (r3) Operator, "Your own spend" row in Monthly cost | "USD {spent} of your AI and browser spend this month. You follow Eve's ceiling." When they set a lower one: "USD {spent} of the USD {ceiling} you set for yourself this month." |
| C-SPEND-CARD-I | (r3) Invitee Spend card | Title "Your spend". Second line "of USD {ceiling} this month (UTC)". Link "See spend" |
| C-DOC-PAUSED | (r3, F17 step 4) Documents section while a pause stops generation | Title "Documents weren't generated". Text by first pause: global "Automation is paused for everyone, so Eve stopped before writing documents." Own "Your automation is paused, so Eve stopped before writing documents. Resume automation, then generate them." Operator pause (r4: deck wording, no name) "{Operator name or email} paused your automation, so Eve stopped before writing documents." Consent "You haven't agreed to the updated terms, so Eve stopped before writing documents." AI terms "Anthropic's terms need your approval, so Eve stopped before writing documents." Cost "Paid automation is paused for cost, so Eve stopped before writing documents. They can be generated at {reset}." Every variant ends: "Nothing was sent to Anthropic for them, and earlier documents are kept." (the last clause only when earlier documents exist). Before slice D the Operator sees only the global and cost variants, with the cost line ending "…at 00:00 WAT on {1 Nov 2026}, or when you raise this month's ceiling." |
| C-LINK-8a-I | (r3) Invitee, checked posting held by a cost pause | Badge "Queued until you resume". Line "It's eligible and queued. Paid automation is paused for cost, so it goes into the normal queue at {reset}, or sooner if the limit is raised." |
| C-LINK-8b-I | (r3) Invitee, held by a cost pause and another pause | Badge "Queued until you resume". Line "It's eligible and queued. It goes into the normal queue once the cost pause ends and your other pauses are lifted." |
| C-LINK-6-I | (r3) Invitee toast, link saved during a cost pause (slice D) | "Link saved. Checking it is a paid AI call, so it waits until the cost pause ends at {reset}." |
| C-LINK-10a-I | (r3) Invitee saved link, another pause lifted but the cost pause stays | Badge "Waiting to be checked". Line "Saved on {date} {zone}. It's still waiting for the cost pause to end at {reset}. Resuming automation doesn't check it." |
| C-LINK-10-I | (r3) Invitee saved link, cost pause | Badge "Waiting to be checked". Line "Saved on {date} {zone} while paid automation was paused for cost. It hasn't been checked for Eligibility or Match yet. That happens at {reset}, or sooner if the limit is raised." |
| C-TERMS-1 | Banner | "Anthropic's terms record changed. Eve won't do paid AI work for you until you review and approve it." Action "Review terms" |
| C-TERMS-OP-SUFFIX | Operator banner suffix | "You changed these terms on {date}." |
| C-TERMS-DLG | Dialog | Title "Review Anthropic's updated terms". Lead "Checked on {date}. Lines that changed are marked." Table headers "Line", "Before", "Now". Buttons "Not now", "Approve new terms" |
| C-TERMS-OK | Toast | "New terms approved. Paid AI work can run again." |
| C-TERMS-LAPSED | Privacy card | "Your approval of {old date} no longer applies because the terms changed. Review the new terms to continue." |
| C-TERMS-WIZ | Wizard | "Anthropic's terms changed while you were setting up. Approve the new terms to continue." |
| C-ERR-SAVE | Generic save error in dialogs | "Couldn't save. Nothing changed. Try again." |

(r2, C8) `C-COST-E2-1`, `C-COST-E2-2` and `C-SPEND-2` already give the invitee's two ways out: 00:00 UTC on the 1st, or the person who runs their Eve raising the ceiling. No invitee copy offers "raise this month's ceiling". That wording stays in `C-COST-1`, the built E3 status line and E4-O, all Operator-only. (r3) The same holds for the built strings that say "you raise": `C-COST-4`, `C-COST-5`, `C-COST-7` to `C-COST-9`, `C-CONFIRM-18`, `C-LINK-6`, `C-LINK-8a`, `C-LINK-10`, `C-LINK-10a` and the built "Waiting to be checked" line in `waiting-line.ts`. Each has an invitee variant above (`-I`) or is never shown to an invitee.

#### (r2) Send failure, notifications settings, fail-closed states

| ID | Where | Text |
|---|---|---|
| C-NOTIFY-1 | Home alert, Operator (built, unchanged) | Title "An email didn't send" Text "The {email type} email from {time WAT} couldn't be sent from your Gmail account. Nothing was resubmitted or changed. If this keeps happening, check the Gmail app password in the server's environment." Link "See what wasn't sent". (r3) Slice 7 already added "cost pause" to {email type} through `costPauseEmailFailedAt`, linking to `/settings#cost`. Slice F adds "updated terms" and "AI terms" (`consent_update`, `terms_update`) and the limit alert (`email_limit_alert`) |
| C-NOTIFY-2 | (r2, C6) Home alert, invitee | Title "An email didn't send" Text "The {email type} email from {date}, {time} {zone} couldn't be sent, and Eve won't try it again. Nothing was resubmitted or changed. If this keeps happening, tell the person who runs your Eve." Link "See what wasn't sent". {email type} is one of "Confirmed Submission", "Blocked Application", "daily summary", "spend limit", "updated terms", "AI terms" |
| C-NOT-T | (r2) Settings > Notifications description | "Where Eve's emails go and when. Nothing here can be changed in the dashboard." |
| C-NOT-TO-I | Sent to, invitee | "{email}, the Google email you first signed in with. It stays the same if your Google email changes." |
| C-NOT-FROM-I | Sent through, invitee | "The Gmail account of the person who runs your Eve. A copy of each email stays in its Sent folder, so emails to you never name a company or role." |
| C-NOT-SUM-ON | Daily summary, on (invitee and Operator) | "At 21:00 your time ({zone}) each day, with that day's counts." |
| C-NOT-SUM-OFF-I | Daily summary, off, invitee | "Off for everyone on this Eve. The person who runs it decides. Home shows the same counts." |
| C-NOT-TO-O1 | Sent to, Operator, `NOTIFY_TO` set | "The address in NOTIFY_TO in the worker's environment. It isn't shown here." |
| C-NOT-TO-O2 | Sent to, Operator, `NOTIFY_TO` empty, email captured | "{email}, your Google sign-in email, because NOTIFY_TO is empty." |
| C-NOT-TO-O3 | Sent to, Operator, `NOTIFY_TO` empty, not captured | "Not recorded yet. NOTIFY_TO is empty, and Eve records your Google email the next time you sign in. Your emails wait until then." |
| C-NOT-FROM-O1 | Sent through, Operator, configured | "Your Gmail account, from the worker's environment. Everyone's emails go out through it, and copies stay in its Sent folder." |
| C-NOT-FROM-O2 | Sent through, Operator, not configured | "Not set up. GMAIL_SMTP_USER or GMAIL_SMTP_APP_PASSWORD is missing from the worker's environment, so every email waits as pending." |
| C-NOT-SUM-ON-O | Daily summary, on, Operator | "On for everyone. Each person gets theirs at 21:00 in their own time zone. Yours goes at 21:00 {zone}." |
| C-NOT-SUM-OFF-O | Daily summary, off, Operator | "Off for everyone. Set NOTIFY_DAILY_SUMMARY_ENABLED=1 in the worker's environment to send one to each person at 21:00 their time." |
| C-PRE-E-1 | (r2, AC 6) Automation status card, non-Operator before slice E | Title "Automatic submission isn't available yet". Line "Eve can check jobs for you and prepare documents. Submitting applications, including the 5 samples for your Activation Gate, comes in a later update. Nothing goes to employers until then." (r3) Line before slice D: "Eve doesn't look for jobs or submit applications for your account yet. Both come in later updates. You can get your Career Profile, answers and job sources ready now, and links you paste are saved." |
| C-PRE-D-HELP | (r3, R3-3) Help under Add a job link, before slice D | "Eve doesn't check jobs for your account yet. Links you add are saved and checked once it does." |
| C-PRE-D-TOAST | (r3) Toast after a link is saved, before slice D | "Link saved. Eve checks it for Eligibility and Match once checking is available for your account." |
| C-PRE-D-WAIT | (r3) Saved link row and posting detail, before slice D | Badge "Waiting to be checked" (built). Line "Saved on {date} {zone}. Checking jobs for your account comes in a later update. This link is checked then, with the same rules as every other." |
| C-PRE-D-COUNT | (r3) Ranked tab notice and Home's Add a job link card, before slice D | "{q} saved link(s) aren't checked yet. They're checked once checking is available for your account." Link "See them" |
| C-PRE-D-EMPTY | (r3) Job Postings first-run empty, before slice D | Title "No Job Postings yet". Text "Eve doesn't look for jobs for your account yet. That comes in a later update. You can paste a job link now and it's saved until then." Action "Choose Job Sources" |
| C-PRE-D-DISC | (r3) Discovery line on Home, before slice D | "Discovery for your account comes in a later update." |
| C-PRE-D-SRC | (r3) Wizard step 7 help, before slice D | "Your choice is saved now. Eve starts looking on these sources in a later update." |
| C-PRE-E-2 | Activation Gate card description and locked fill | Title (fill) "Samples aren't available yet". Text "Samples and automatic submission for your account come in a later update. Eve sends nothing to employers until then. You can get your Career Profile and answers ready now." |
| C-PRE-E-3a | Blocked Applications empty, before slice E | Title "No Blocked Applications" Text "Eve doesn't submit applications for your account yet, so nothing can be blocked. This list fills in once submission is available." |
| C-PRE-E-3b | Uncertain Submissions empty, before slice E | Title "No Uncertain Submissions" Text "Eve doesn't submit applications for your account yet, so nothing can be uncertain. This list fills in once submission is available." |
| C-PRE-E-4 | Posting or Application status, before slice E | Badge "Not queued". Line "Eve doesn't submit applications for your account yet. Nothing is queued until it does." |
| C-PRE-E-5 | Toast, refused submission call | "Submission isn't available for your account yet. Nothing was sent." |
| C-PRE-E-6 | Setup checklist item and gate row, muted state | "Available in a later update" |
| C-PRE-F-1 | (r2, AC 6) Settings > Notifications, non-Operator before slice F | "Eve doesn't email you yet. Email for your account comes in a later update. Everything it would tell you is on your dashboard." |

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
| C-OP-EMAIL-NONE | (r2, AC 1) Operator's own row, email not captured | "Not recorded yet". Tooltip "Eve records your Google email the next time you sign in." |
| C-OP-GATE-PRE-E | (r2, C10) Activation Gate cell tooltip, non-Operator row before slice E | "Samples can't be submitted for this person until per-person submission ships (slice E)." |

### Email templates (r2)

(r2) This section resolves C1 and C8 and closes BLOCKER[designer]. The backend renders these. Read it with EPIC-0001 `design-spec.r4.md` "Email templates" and the built `apps/api/src/notification/email-content.ts` on `slice/06-notifications`.

Rules for every template here:
- **Operator emails stay as built.** E1, E2 and E3 for the Operator are the built templates, unchanged. They print WAT and "of 5", go to `NOTIFY_TO`, and use the built footer "Links open your Eve dashboard and ask you to sign in." Invitee templates sit beside them as new functions and never edit them (AC 11). The Operator snapshot test compares the built output before and after conversion.
- **Invitee emails** go to the email captured at the invitee's first sign-in. From name "Eve", sent through the Operator's Gmail as built. They use the built block renderer and HTML shell: one column, max 600px, a plain-text part with the same content, no images, no tracking.
- **No posting content.** No company, role, requisition ID, job URL, Blocked detail line, question text, Career Profile fact, answer, salary or document text appears in any part of an invitee email: subject, preheader, body or link URL. Links carry only the opaque Application ID.
- **Time and cap.** `{zone}` follows F15. Times print as `{date}, {time} {zone}` in the invitee's time zone at send time. `{cap}` is the invitee's daily cap at send time.
- **UTC instants.** (r3) A cost-pause reset prints as `{reset}` (F15 step 5): "00:00 UTC on 1 Dec 2026 (03:00 UTC+3)", or "00:00 UTC on 1 Dec 2026 (30 Nov, 19:00 UTC-5)" when the local date differs. r2 wrote "({local} your time)"; "your time" is dropped because the zone label already says whose time it is, and the dashboard and the emails now print the same string.
- **Invitee footer** `C-MAIL-FOOT-I`, two paragraphs: "Eve sent this through the Gmail account of the person who runs your Eve, and a copy stays in its Sent folder. That's why it doesn't name the company or role." and "Links open your Eve dashboard and ask you to sign in." (AC 11: every invitee email says it was sent through the Operator's Gmail.) E8 has no links, so its footer is the first paragraph only.
- **When invitee emails start.** The slice named on each template is where its trigger is built. For an invitee, no template here is sent while their `notifications` flag is `"not_yet"` (F14, AC 6), and that includes the band-1 emails E4-I, E4-G, E6 and E7. Until then the dashboard banner is the only notice, and slice D writes no invitee email for those events, so nothing stale goes out when slice F lands. (r2) E8 ships in slice G, after slice F. It doesn't use the outbox: the deletion job sends it through the slice 6 mailer after taking a band-1 slot under the 400-a-day cap.
- **(r2) No email for a manual global pause.** Band 1 covers the global cost pause (E4-G, E4-O), not the Operator's manual global pause. That pause shows only as the `C-GPAUSE-1` banner and the E3-I status line.
- **Blocked reason labels** in invitee emails are lower case: missing Approved Answer, login, email verification, CAPTCHA, assessment, same-company review, declaration, personal data request, automation could not complete the form.

E1-I. Confirmed Submission, invitee (band 3)
- Subject: `Eve: 1 Confirmed Submission ({date})`
- Preheader: `Submitted {date}, {time} {zone}. Sign in to see where.`
- Body:
  > One of your Applications was submitted and the employer's receipt is confirmed.
  >
  > 1 Confirmed Submission
  > Submitted: {date}, {time} {zone}
  > Confirmed by: {the confirmation page | an application ID from the employer | your mark}
  > Sent: {Automatically | As an approved sample}
  >
  > [Open this Application]({base}/applications/{id})
  >
  > The Application page shows the company, the role, and the resume, cover letter and answers that were sent.
  >
  > Automatic submissions today: {n} of {cap}. (only when Sent is Automatically)
- Footer `C-MAIL-FOOT-I`. The confirmation line names the kind of evidence only. It never prints the employer's application ID, because the ID can carry the company's prefix.

E2-I. Blocked Application, invitee (band 2)
- Subject: `Eve: 1 Blocked Application: {reason label}`
- Preheader: `Nothing was submitted. Sign in to see what's needed.` For the seventh reason: `Nothing was submitted. Please apply to this one yourself.`
- Body:
  > Eve stopped before submitting one of your Applications.
  >
  > 1 Blocked Application: {reason label}
  > Blocked: {date}, {time} {zone}
  >
  > What you can do: {line}
  >
  > [Open this Blocked Application]({base}/applications/{id})
  >
  > The Application page shows the question or step that stopped it. It doesn't count toward today's cap.
- `{line}` by reason:
  - Missing Approved Answer: "Add the answer in your dashboard. The Application then goes back to automatic submission."
  - Login, email verification, CAPTCHA, assessment, declaration, personal data request: "Apply yourself on the employer site with the prepared documents, then mark it completed manually."
  - Same-company review: "Approve it to submit under the normal rules, decline it with a reason, or apply yourself and mark it completed manually."
  - Automation could not complete the form: "Eve stopped before the submit button, so the employer received nothing. Apply yourself with the prepared documents, then mark it completed manually. Eve won't try this form again."
- Footer `C-MAIL-FOOT-I`. The built E2's detail line (`C-BLOCK-*`) is left out, because it can quote the form's question text.

E3-I. Daily summary, invitee (band 4)
- Sent at 21:00 in the invitee's time zone, once per local day, only while `NOTIFY_DAILY_SUMMARY_ENABLED` is on (R2-2, R2-3). (r2) It covers the invitee's local day, the outbox row's `local_day`, and states that day.
- Subject: `Eve, {date}: {s} submitted, {b} need you`. Same shape as the built E3, with the date in the invitee's zone.
- Preheader: `{k} skipped, {f} failed, {u} uncertain.`
- Body sections in order. A section with nothing shows its "none" line:
  0. Only when emails were dropped since the last summary sent (N1): "{N} emails were not sent because the server's daily email limit was reached:" then one line per kind, "{kind}: {count}". Kinds: "Confirmed Submission", "Blocked Application", "daily summary", "account notice".
  1. "Submitted". "Confirmed Submissions: {s}." then "Automatic submissions: {n} of {cap}." None: "No Applications were submitted today."
  2. "Needs you". "Blocked Applications: {b}" and "Uncertain Submissions: {u}", each linking to `/blocked` and `/uncertain`. None: "Nothing needs you."
  3. "Uncertain Submissions". "Uncertain Submissions: {u}. No confirmation was seen, and they won't be retried." None: "No Uncertain Submissions."
  4. "Failures". One line per reason, "{failure reason}: {count}", for example "document validation blocked: 1". None: "Nothing failed."
  5. "Skipped". One line per reason, "{skip reason}: {count}", for example "uncovered mandatory prerequisite: 2". When any can be prepared by hand, one more line: "{m} of these can be prepared as Manual Applications." None: "Nothing was skipped."
  6. "Spend". "USD {spent} of USD {ceiling} this month (UTC)." (r3) The invitee's own figures from `GET /me/spend`, never Eve's total (S4). The built Operator E3 has had a Spend section since slice 7 (CR6-05); it keeps Eve's total.
  7. Status lines, one per active pause, in banner order (P2):
     - Global pause: "Automation is paused for everyone by the person who runs your Eve."
     - Operator pause: "The person who runs your Eve paused your automation. Only they can resume it."
     - Consent: "Automation is paused until you agree to the updated terms."
     - AI terms: "Paid AI work is paused until you approve Anthropic's updated terms."
     - Own ceiling: "Paid automation is paused because your spend reached your monthly limit. It resumes at {reset}, or sooner if the person who runs your Eve raises your limit." (r3: `{reset}`)
     - Global ceiling: "Paid automation is paused because Eve reached its monthly limit. It resumes at {reset}, or sooner if the limit is raised." (r3: `{reset}`)
     - Own pause: "Your automation is paused. Resume it in your dashboard."
- Link: [Open your dashboard]({base}/dashboard). Footer `C-MAIL-FOOT-I`.
- (r2, C8) The built Operator E3 status line "…or sooner if you raise this month's ceiling." stays Operator-only. (r3) Its only change, in slice D, is D11: "It resumes on {1st of next month}" becomes "It resumes at {reset}" (F15 step 5). The built "new month" line `C-COST-6` and the Spend section keep their text and Eve's figures.

E4-I. Cost pause, invitee's own ceiling (band 1; trigger in slice D, sent from slice F as kind `cost_pause`) (r2)
- Subject: `Eve: paid automation paused, monthly limit reached`
- Preheader: `Nothing paid runs for you until {1 Dec 2026}, unless your limit is raised.`
- Body:
  > Your paid automation is paused. The next paid action would have taken your spend this month over your limit of USD {ceiling}, so Eve stopped before running it.
  >
  > Spent this month: USD {spent}
  > Your monthly limit: USD {ceiling}
  > Paused at: {date}, {time} {zone}
  >
  > What's stopped: checking new Job Postings, document generation, Eligibility and Match checks, and form filling for your account. Nothing goes to employers while this pause is on.
  >
  > What still works: your dashboard. Links you paste are saved now and checked once the pause ends, because checking is a paid AI call.
  >
  > When it resumes:
  > - On its own at {reset}. (r3: `{reset}`, F15 step 5)
  > - Sooner, if the person who runs your Eve raises your limit. You can't raise it yourself.
  >
  > [See this month's spend]({base}/settings#cost)
  >
  > You'll get one email for this pause.
- Footer `C-MAIL-FOOT-I`. Sent once per pause.

E4-G. Cost pause, global ceiling, invitee (band 1; trigger in slice D, sent from slice F as kind `global_cost_pause`) (r2)
- Subject: `Eve: paid automation paused for everyone`
- Preheader: `Eve reached its monthly limit. Nothing paid runs until {1 Dec 2026}.`
- Body:
  > Paid automation is paused for everyone on this Eve because Eve reached its monthly spending limit. The pause covers the whole Eve, not just your own limit.
  >
  > Paused at: {date}, {time} {zone}
  >
  > What's stopped and what still works: the same as for any cost pause. Nothing goes to employers, and links you paste are saved and checked once the pause ends.
  >
  > When it resumes:
  > - On its own at {reset}. (r3: `{reset}`, F15 step 5)
  > - Sooner, if the person who runs your Eve raises the limit.
  >
  > [Open your dashboard]({base}/dashboard)
  >
  > You'll get one email for this pause.
- No amount is shown (S4). Footer `C-MAIL-FOOT-I`.

E4-O. Cost pause, Operator (band 1, kind `cost_pause` through the built sender) (r3)
- (r3) Built in slice 7 (`renderCostPause` in `email-content.ts`), the EPIC-0001 r4 E4 text with the built Operator footer. It stays exactly as built through slices A to C. The snapshot test pins it (PRD AC 11 r3).
- Slice D changes, the only allowed snapshot differences:
  - D11: "On its own at 00:00 WAT on {1 Nov 2026}, when a new month starts and the ceiling returns to USD 50.00." becomes "On its own at {reset}, when a new month starts and the ceiling returns to USD 50.00." `{reset}` uses the Operator's zone: "00:00 UTC on 1 Nov 2026 (01:00 WAT)". "Paused at: {pausedAt WAT}" keeps its form, because it is a moment in the Operator's zone, not a reset. The preheader's "{1 Nov 2026}" stays a date.
  - Global ceiling variant (the built E4 is this variant): subject, body, `{Global pause line}` and links unchanged apart from D11. PRD AC 11 (r3) allows D11 as the only snapshot difference, so r2's added line "Every person's paid automation is paused, and each of them gets one email." and its `/operator?tab=spend` raise link are dropped. "This month's ceiling" keeps meaning Eve's ceiling, and "Your global pause" keeps meaning the Operator's pause for everyone, which is accurate.
- (r3, R3-1) Own-ceiling variant. Sent only when the Operator set a ceiling for themselves below Eve's and their own spend reaches it. Same kind `cost_pause`, own-ceiling figures in `payload`, the built block renderer and footer:
  - Subject: `Paid automation paused: your own ceiling`
  - Preheader: `Your paid automation stops until {1 Nov 2026}, unless you raise your own ceiling.`
  - Body:
    > Your own paid automation is paused. The next paid action would have taken your spend this month over the USD {ceiling} you set for yourself, so the assistant stopped before running it. Other people's automation isn't affected, and Eve's ceiling of USD {global} still has room.
    >
    > Your spend this month: USD {spent}
    > Your own ceiling: USD {ceiling}
    > Next paid action: {action label}, estimated USD {estimate}
    > Paused at: {pausedAt WAT}
    >
    > What's stopped and what still works: the same as for any cost pause, for your account only.
    >
    > When it resumes:
    > - On its own at {reset}.
    > - Sooner, if you raise your own ceiling or set it to follow Eve's ceiling again.
    >
    > [Set ceilings]({base}/operator?tab=spend)
    > [See this month's spend]({base}/settings#cost)
    >
    > You'll get one email for this pause.
  - The "Next paid action" line is left out when the payload has no action or estimate, as built.
  - No "Raise this month's ceiling" link: that raises Eve's ceiling, which isn't what stopped them.
- (r2, C8) Only E4-O and the Operator's E3 say "if you raise".

E6. Updated consent terms, invitee (band 1; trigger in slice C, sent from slice F as kind `consent_update`) (r2)
- Subject: `Eve: updated terms need your agreement`
- Preheader: `Your automation is paused until you agree.`
- Body:
  > (r4, C33: deck key `email.E6.body` replaces the name) {Operator name or email} updated the terms for using Eve on {date}. Your automation is paused until you read what changed and agree. Nothing is checked or sent for you in the meantime.
  >
  > [Read and agree]({base}/consent)
  >
  > If you don't agree, you can still export your data or delete your account from the same page.
- Footer `C-MAIL-FOOT-I`. Never sent to the Operator.

E7. AI terms changed (band 1; trigger in slice C, sent from slice F as kind `terms_update`) (r2)
- Subject: `Eve: review Anthropic's updated terms`
- Preheader: `Paid AI work is paused until you approve them.`
- Body:
  > The terms record for Anthropic, the AI provider Eve uses, changed on {date}. Eve won't do paid AI work for you until you review and approve it.
  >
  > [Review terms]({base}/privacy#ai-provider)
- Invitees get footer `C-MAIL-FOOT-I`. **[Operator differs]** The Operator gets the same body with the line "You changed these terms on {date}." and the built footer.

E8. Account deleted (band 1, slice G, sent by the deletion job, not the outbox) (r2)
- Subject: `Eve: your account is deleted`
- Preheader: `Everything you stored in Eve is gone.`
- Body, self-deletion:
  > You deleted your Eve account. Everything you stored in Eve was removed on {date}, {time} UTC. Copies in server backups are deleted within 30 days. Eve won't email you again.
- Body, deleted by the Operator:
  > The person who runs your Eve deleted your Eve account. Everything you stored in Eve was removed on {date}, {time} UTC. Copies in server backups are deleted within 30 days. Eve won't email you again.
- No links. Footer `C-MAIL-FOOT-I`, first paragraph only. Times are in UTC because the deletion job record holds no time zone (X1).

E9. Email limit alert, Operator only (band 1, slice F, kind `email_limit_alert`)
- Subject: `Eve: {count} emails sent in the last 24 hours`
- Preheader: `The limit is 400. Lower-priority emails stop at 360.`
- Body:
  > Eve has sent {count} of its 400 emails in the last 24 hours. Above 360, only safety and Blocked Application emails go out. Above 390, only safety emails. Emails held back are dropped, not sent later.
  >
  > [See email use]({base}/operator?tab=spend#email)
  >
  > You get at most one of these per UTC day.
- Built Operator footer.

### Interaction patterns

- **Loading.** Page-level: section-shaped `Skeleton` blocks (wizard step body, preferences sections, People table with 3 skeleton rows). Never a skeleton for "Waiting" states that aren't fetching. Buttons in flight show `ButtonSpinner` with a verb ("Saving…", "Creating…", "Preparing…", "Deleting…") and stay the same width. Sign-in keeps "Opening Google…".
- **Empty states** sit in a soft muted fill inside their section (DESIGN.md rule 4). (r2) The fail-closed empty states `C-PRE-E-3a` and `C-PRE-E-3b` use the built `Empty` component that `/blocked` and `/uncertain` already use. First-run: People `C-PEOPLE-EMPTY`, Audit `C-AUDIT-EMPTY`, Activity `C-ACT-EMPTY`, Export idle (no prior export) shows only `C-EXP-1`. Zero-results: audit filter with no rows "No actions for {email}."
- **Errors.** Field validation inline under the field (`aria-describedby`), plus an error summary at the top of long forms (preferences). Load failures: `LoadErrorAlert` in place of the section, with "Try again". Save failures: inline destructive `Alert` beside the action (wizard, dialogs); never a toast for errors that need action. Toasts only confirm success or brief refusals (`C-WIZ-6`, `C-WIZ-9`, r2: `C-PRE-E-5`).
- **Session errors.** 401 `revoked` → `/sign-in` with `C-SIGNIN-R4`; 401 expired → `C-AUTH-2`; console 404 → standard 404 page.
- **Transitions.** Wizard step change: content cross-fade plus 8px upward slide, 180ms ease-out `cubic-bezier(0.25,1,0.5,1)`; instant under reduced motion. Rail tick: icon swap with 150ms scale from 0.8. (r4) Role family rows no longer move between tier groups, so the FLIP move is withdrawn. Overlays keep the built `Popover`, `Dialog` and `AlertDialog` motion; `OverlayHeader` adds none. Dialogs use the existing `Dialog` motion. No bounce.
- **Real-time.** Banners, automation state and console rows refresh with the existing automation poll (≤30 s); export status polls every 5 s while preparing, then stops. Revocation reaches the revoked user's tab on their next request (≤1 min).
- **Destructive confirmations.**
  - Typed-email confirm (case-insensitive, trimmed): delete account, Operator delete data.
  - Plain `AlertDialog`: revoke access, revoke invite, save new AI terms, resume (one or everyone).
  - No confirm: pause (safe), create invite, ceiling edit (reversible, audited).
  - Destructive buttons use `variant="destructive"` only inside the dialog; the opening button is outline.
- **Copy link.** Clipboard write, button label switches to "Copied" for 2 s with `aria-live="polite"`; on clipboard failure the URL text is selected and the label reads "Press Ctrl+C to copy".
- **Inline ceiling edit.** Click or Enter on the value turns it into an input with "Save"/"Cancel"; Enter saves, Escape cancels and restores focus to the value button.
- **Wizard back/forward.** Browser Back moves to the previous step URL (state already saved); it never discards saved data.
- **(r2) Fail-closed states.** These are server-driven, not client guesses. A locked state never shows a disabled submit or approve button. The control is absent and the muted fill explains why (F14). This avoids buttons that look broken. When the flag flips at slice E or F, the next poll shows the normal screens, with no toast.
- **(r2) Send-failure alert.** It is found on load and refreshed with the automation poll (30 s or less). It never takes focus or interrupts, as built. A failed status read only hides the alert. The rest of Home does not depend on it, as built.
- **(r3) Slice 7 controls.** The Operator's controls keep their built behaviour: pause without confirm, resume with a confirm, banners not dismissible, raise through a dialog then `C-CONFIRM-18`. A failed `/v1/controls` read hides the banner, the Spend card and the cost line, as built. The invitee versions from slice D follow the same patterns. A failed `GET /me/spend` hides the invitee's Spend card and shows `LoadErrorAlert` in their Monthly cost section; a failed `GET /me/automation` hides their pause control and banners, never shows a guessed state.
- **(r3) Pre-D waiting links.** Like the built cost-pause waiting state, a link saved before slice D isn't polled on its own, and its row shows no spinner, because nothing runs. No skeleton.
- **(r3) Two pause controls for the Operator.** The "Everyone" menu and the own control never share a label. Each toast names its scope ("for everyone" or not), so a mis-press is visible at once.
- **(r2) Time zone labels.** `{zone}` is computed per instant, so a date in winter and one in summer can show different offsets for zones with daylight saving. No label ever comes from the browser's time zone.

### Style decisions

(r2) `DESIGN.md` governs, and nothing new is introduced. r1 was written before the Eve redesign landed and named the old warm, serif look. The lines below are corrected to the built UI on `main` at `fbe2b50`.

- **Typography (r2).** Page titles (wizard step titles, "Operator", "Notifications" when it is a page title) use Bricolage Grotesque 600, 30px/1.15 (36px from md), tracking -0.02em, via `font-display`. r1 said Source Serif 4 500, which the redesign removed. Dialog and sheet titles also use Bricolage Grotesque. Section titles are Geist 600 15px, body Geist 14px/1.5, help text 13px muted, table headers 12.5px muted 500. Invite URLs, version numbers, environment keys (`NOTIFY_TO`, `NOTIFY_DAILY_SUMMARY_ENABLED`) and currency codes use `ui-monospace` 12.5px. All amounts, counts, dates, `{zone}` offsets and "Step {n} of 7" use tabular figures.
- **Colour (r2).** The existing OKLCH tokens in `apps/web/src/app/styles/index.css` give a cool white ground and cool grey surfaces, with cobalt (`--primary`, `oklch(0.53 0.19 262)` light, `oklch(0.68 0.16 262)` dark) only on the primary action, focus and the active nav item. r1 said "no accent hue" and "warm ground"; both are wrong now. Status badges use the built `Badge` variants: `success`, `warning`, `destructive`, `info`, `outline`.
  - Active, Running, Passed: `success` (`CircleCheck`).
  - Invited, Close to ceiling, AI terms lapsed: `warning` (`Clock`, `Gauge`, `FileWarning`).
  - Revoked, Paused for cost: `destructive` (`Ban`, `CircleDollarSign`).
  - Expired, Deleted, Paused, Not yet, Not queued: `outline` (`CircleMinus`, `Trash2`, `Pause`, `Circle`, `Lock`).
  - Each `--*-text` token keeps 5.3:1 or more on its surface.
- **Spacing.** 4px base. Page gutter 16px, 24px from lg. Wizard and Home content sit in a 760px column (Home's built `max-w-[760px]`). Settings uses the built 960px column. The console and People table go up to 1120px. Sections are 28px apart with a hairline, with 16px between a section header and its content and 12px vertical padding on list rows.
- **Layout (r2).** Settings, preferences and Notifications use `Section layout="split"` from lg. Wizard steps use `stack`. Home keeps the built stacked column of cards (slice 6, CRI-01): Automation status, send-failure alert, Today's cap, Needs you, all full width. r1 implied a three-card row. One primary button per view: the wizard step primary, "Save preferences", or "Create invite" on People.
- **Cards and fills.** `Card` is used only where the built UI already uses it: Home's status, cap, (r3) Spend and Needs you cards, and the Activation Gate card. Everything new is a `Section`. Locked and empty states (`C-PRE-E-*`, `C-PRE-F-1`) are soft muted fills inside their section (`bg-muted/50`, 12px radius, 16px padding), never dashed (DESIGN.md rule 4).
- **Radius and elevation.** 10px controls, 12px panels and fills, full for chips, tier pills and avatars. No shadow on content. Dialogs, popovers and the mobile Steps sheet get the soft offset shadow. Sign-in and signed-out cards keep the inset panel ring.
- **Icons.** Lucide only: `Lock`, `CircleCheck`, `Circle`, `CircleDashed`, `GripVertical`, `ShieldCheck`, `UserPlus`, `Copy`, `Ban`, `Trash2`, `Download`, `Pause`, `Gauge`, `FileWarning`, `MailWarning` (built send-failure alert), `CalendarClock` (built discovery line), `Mail` (Notifications rows). (r3) Built in slice 7 and reused: `Play` (resume), `CirclePause` (pause banner row), `CircleDollarSign` (cost banner row), `TriangleAlert` (near-ceiling line), `Clock` (waiting badge). New: `Users` (the Operator's "Everyone" menu).
- **Components.** The existing shadcn-based `shared/ui` set: `Section`, `Card`, `Field`, `Input`, `NativeSelect`, `Command` plus `Popover` (country combobox), `ToggleGroup` (tiers, arrangement, period), `RadioGroup` (cap, sponsorship), `Checkbox`, `Switch` (step 7 boards), `Progress`, `Tabs`, `Table`, (r4) `Popover` with an action list for row actions (no new `DropdownMenu`, F20), `OverlayHeader` (EPIC-0003, every dialog and sheet), `Dialog`, `AlertDialog`, `ConfirmDialog`, `ReasonDialog`, `Sheet` (mobile steps), `Badge`, `Alert`, `Empty`, `Skeleton`, `LoadErrorAlert`, `ButtonLink` (links styled as buttons, per r4 CR2-08), and `toast` (Sonner). No new library. (r4) S4c has no drag. If EPIC-0003 hasn't merged when slice B or C ships, OPEN[frontend-engineer]: move `overlay-header.tsx` to `main` first, as its own change.
- **Emails (r2).** Invitee templates reuse the built HTML shell in `email-content.ts`: white ground, ink `#0a0a0a`, 14px/20px body, 16px headings, underlined ink links, max width 600px. The shell's font stack still names Inter. Changing it to Geist is not needed, because mail clients don't load web fonts, and it would change the Operator snapshot.

### Copy slots (r4)

Every slot r4 adds or changes. The words are in `copy-deck.r4.md` under the same key. r3 `C-*` IDs that r4 doesn't change keep their r3 text in "Exact copy" and are referenced from the deck by ID. Budgets follow the text budget in `.agents/skills/designer.md`: heading 8 words, body 25, overlay title 6, list row 3 lines.

| ID | Screen/Component | Situation | Condition | Intent | Budget | Gherkin ID |
|---|---|---|---|---|---|---|
| `C-WIZ-S2-NONE.title` | Wizard step 2 fill | No AI terms | Invitee | Eve can't use AI yet | 8 words | onboarding-wizard.feature:355, :371 |
| `C-WIZ-S2-NONE.body` | Wizard step 2 fill | No AI terms | Invitee | Who acts (the inviter, unnamed); the step opens by itself | 25 words, no address | onboarding-wizard.feature:355 (revision needed) |
| `C-WIZ-S1-F0` | Step 1, `/privacy` | Data-controller fact | Always | The person who runs this Eve controls the data and the server; no name | 30 words (legal fact) | onboarding-wizard.feature |
| `C-CONSENT-1` | Consent gate lead | New consent version | Invitee | Terms changed on a date; read and agree; no name | 25 words | onboarding-wizard.feature |
| `C-OPPAUSE-1` | Banner | Operator paused this Candidate | Invitee | Paused by the unnamed role; only they lift it; links still checked | 25 words | pauses-caps-and-activation-gate.feature |
| `C-PAUSES-LIST` | Home pause rows | Each active pause | Any | Pause and who lifts it; no name | 8 words per row | as above |
| `C-DOC-PAUSED` (Operator-pause variant) | Documents section | Operator pause | Invitee | r3 meaning without a name | 25 words | none |
| `email.E6.body` | E6 email | Consent update | Invitee | r3 meaning without a name | 40 words | notification-emails-per-candidate.feature |
| `prefs.families.title` | B-PREF-1 | Section title | Always | Names the setting (= `C-PREF-11` label) | 3 words | job-preferences.feature |
| `prefs.families.help` | B-PREF-1 | Help | Always | Tier order ranks; excluded is skipped | 15 words | job-preferences.feature |
| `prefs.families.tier.tier1` / `.tier2` / `.tier3` / `.excluded` | Tier control | Options | Always | The four values | fits 88px | job-preferences.feature:112 |
| `prefs.families.excludedNote` | B-PREF-1 | 1+ Excluded | Always | Where excluded postings go ((r4, D17) the Excluded families tab); Eve never applies to them | 25 words | eligibility-under-job-preferences.feature:488 |
| `prefs.families.error.noneTiered` | B-PREF-1 | All 9 Excluded | On save | The fix | 15 words | job-preferences.feature:434 |
| `prefs.keyword.label` | B-PREF-1 | Label | Always | What the field limits | 5 words | job-preferences.feature |
| `prefs.keyword.optional` | B-PREF-1 | Label suffix | Always | Optional | 1 word | none |
| `prefs.keyword.help` | B-PREF-1 | Help | Always | Non-matching titles are skipped and never submitted; case and accents ignored | 25 words | job-preferences.feature |
| `prefs.keyword.placeholder` | B-PREF-1 | Empty | Always | An example | 3 words | none |
| `prefs.keyword.active` | B-PREF-1 | Keyword saved | After load or save | Restates the saved rule | 15 words plus keyword | job-preferences.feature |
| `prefs.keyword.info.empty` | B-PREF-1 | Saved value folded to nothing | After save | No rule applies | 15 words | job-preferences.feature |
| `prefs.keyword.error.tooLong` | B-PREF-1 | Over 100 characters | On save | Limit and fix | 10 words | job-preferences.feature |
| `prefs.keyword.error.control` | B-PREF-1 | Control character | On save | Cause and fix, no blame | 12 words | job-preferences.feature |
| `postings.list.skipExcludedFamily` | B-POST-1 | `excluded_role_family` | (r4, D17) Excluded families tab | The family is excluded; names the family label | 2 lines at 375px | eligibility-under-job-preferences.feature:491, :540 |
| `postings.list.skipKeyword` | B-POST-1 | `keyword_mismatch` | (r4, D17) Skipped by rules and All tabs | Title lacks the saved keyword; no keyword text | 2 lines at 375px | job-preferences.feature (D15) |
| `postingDetail.skipExcludedFamily` | B-POST-2 | `excluded_role_family` | Detail | Excluded in job preferences, so Eve won't apply | 25 words | eligibility-under-job-preferences.feature |
| `postingDetail.skipKeyword` | B-POST-2 | `keyword_mismatch`, keyword stored | Detail | Quotes the keyword used; Eve won't apply | 25 words plus keyword | job-preferences.feature (D15) |
| `postingDetail.skipKeywordNoDetail` | B-POST-2 | `keyword_mismatch`, no stored keyword | Detail | As above, no quote | 25 words | none |
| `postingDetail.changePrefs` | B-POST-2 | Preference skip | Detail | Go to the setting | 3 words | none |
| `postings.family.senior_frontend` | Family panel, rows, detail, B-PREF-1 | (r4, D16) Label of `senior_frontend` | Always | "Frontend"; key unchanged | 24 characters | job-postings-per-candidate.feature (r4, D16) |
| `postings.tabs.ranked` | B-POST-0 | (r4, D17) Tab 1 | Always | As built | 2 words | job-postings-per-candidate.feature (r4, D17) |
| `postings.tabs.skipped` | B-POST-0 | (r4, D17) Tab 2, `tab=skipped` | Always | Postings a rule skipped | 3 words | as above |
| `postings.tabs.excludedFamily` | B-POST-0 | (r4, D17) Tab 3, `tab=excluded_family` | Always | Postings in families the Candidate excluded | 2 words | as above |
| `postings.tabs.all` | B-POST-0 | (r4, D17) Tab 4 | Always | As built | 1 word | as above |
| `postings.rankedEmpty.text` | B-POST-0 | (r4, D17) Ranked empty | Postings exist | Built meaning, names both new tabs | 25 words | none |
| `postings.skippedEmpty.title` / `.text` | B-POST-0 | (r4, D17) Skipped by rules empty | No filter | Nothing skipped by a rule; nothing needed | 8 / 25 words | job-postings-per-candidate.feature (r4, D17) |
| `postings.excludedEmpty.none.title` / `.text` | B-POST-0 | (r4, D17) Excluded families empty | No family excluded | How to exclude one; Eve never applies to them | 8 / 25 words | as above |
| `postings.excludedEmpty.some.title` / `.text` | B-POST-0 | (r4, D17) Excluded families empty | 1+ family excluded, no posting | Nothing in them yet; they land here | 8 / 25 words | as above |
| `postings.allExcludedHint` | B-POST-0 | (r4, D17) All tab | 1+ family excluded | Excluded-family postings aren't here; link to the tab | 20 words | as above |
| `postings.count.*` | B-POST-0 | (r4, D17) Count line per tab | Always | Slice 8 slots with the open tab's `totalCount`, unchanged | slice 8 | as above |
| `postings.firstRun.textZoned` | Job Postings first run | From slice D | No postings yet | r4 `C-EMPTY-2` with the Candidate's zone | as r4 | none |
| `overlay.close` | Every overlay | Close | Always | Accessible name | 1 word | every overlay scenario |
| `op.rowMenu.title` | People row popover | Open | Operator | Whose actions | 6 words, `{email}` clamps | operator-console-and-privacy.feature |
| `pause.everyone.title` | "Everyone" popover | Open | Operator | The scope | 4 words | pauses-caps-and-activation-gate.feature |
| `prefs.country.popoverTitle.home` / `.workAuth` / `.excluded` | Country popovers | Open | Always | Which list is being edited | 6 words | job-preferences.feature |
| `C-WIZ-2.sheetTitle` | Steps sheet below lg | Open | Invitee | Names the sheet | 4 words | onboarding-wizard.feature |
| `C-TERMS-DLG.title` | Terms dialog | Open | Any | r3 title; the r3 lead moves to the body | 6 words | ai-provider-approval-per-candidate.feature |
| `C-CONFIRM-TERMS.title` / `.body` | Save terms confirm | Open | Operator | Shorter title; re-approval point in the body | 6 words / 25 words | ai-provider-approval-per-candidate.feature |
| `dashboard.access_requests.*` | Home alert | Waiting or failed | Operator only | EPIC-0003 strings, unchanged | EPIC-0003 | operator-console-and-privacy.feature (r4) |

### Worst-case data (r4)

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Keyword field | 100 characters, no spaces | Blank: no rule, no active line | n/a | n/a | Input scrolls inside; lines that quote it wrap with `overflow-wrap:anywhere` |
| `prefs.keyword.active`, `postingDetail.skipKeyword` | 100-character, Arabic or emoji keyword | n/a | n/a | No stored keyword: `postingDetail.skipKeywordNoDetail` | Keyword as saved (trimmed) in straight quotes, in a `dir="auto"` span so RTL text doesn't reorder the sentence |
| Zero-width-only keyword | n/a | Saved as blank | n/a | n/a | `prefs.keyword.info.empty` after save; no active line |
| Family rows | "Hands-on technical lead" (23 characters) | n/a | 9 rows, fixed | n/a | Below 640px the label sits above the control, so it never truncates |
| Row skip reason | "Hands-on technical lead" in `skipExcludedFamily` | n/a | Thousands of skipped rows: slice 8 paging | Untitled posting | Built untitled row title; `skipKeyword` applies, since an untitled posting never contains the keyword |
| People row popover title | 254-character email | n/a | n/a | Operator's own row | Wraps to 2 lines then clamps; full email in the accessible name |
| Access-request alert | n/a | Both counts 0: no alert | 999 | `accessRequests` absent: no alert | As built |
| (r4, D17) Tab row | "Excluded families" (17 characters), four tabs | Every tab empty: first-run state on all four | Counts aren't on labels | n/a | Below 640px the row scrolls sideways with the built edge fade; labels never wrap or truncate. The selected tab scrolls into view on load, including from `?tab=excluded_family` |
| (r4, D17) Count line per tab | "Showing 1,000 of 12,345 matching postings" | 0 with filter: `postings.filterEmpty.*`; 0 without: the tab's empty state | 24,000 on Skipped by rules | n/a | Slice 8 count slots, unchanged |

### Open design questions (r4)

1. (r4, D16) Closed. The owner chose "Frontend" for `senior_frontend` from slice B; A1 keeps "Senior frontend" for the no-change review (F21 R5). EPIC-0001 slice 8 Gherkin and web tests that quote the old label change in slice B (architecture K1).
2. (r4, D17) Closed. The owner split the tab into Skipped by rules and Excluded families (F18a). A violated Eligibility rule (built Excluded badge) sits on Skipped by rules; the word "Excluded" in the tab name refers to the tier value only.
3. `OverlayHeader` has no popover slot (F20 rule 4). OPEN[frontend-engineer]; no layout change.

### Accessibility requirements

WCAG 2.2 AA, on top of the DESIGN.md floor.

- **Keyboard paths.**
  - Sign-in: Tab → notice heading (focused on load when present) → "Sign in with Google".
  - Wizard: skip link "Skip to step" → step rail (`nav aria-label="Setup steps"`, an `ol`; Done steps are links, Locked steps are plain text with `C-WIZ-5`) → step `h1` → fields → "Do this later" → primary. On step change focus moves to the new `h1` (`tabIndex=-1`).
  - Role families: each row is a `fieldset` whose `legend` is the family name; the tier `ToggleGroup` is a single-select radio group (arrow keys move, Space selects). Drag handle is `aria-hidden` and not focusable; keyboard needs no drag. (r4) The selected radio is announced by the group itself; the r1 live region is withdrawn because rows no longer move.
  - Country combobox: `role="combobox"` with `aria-expanded`, arrow keys through options, Enter adds, Backspace on empty input focuses the last chip; each chip's remove button is labelled "Remove {country}". The locked home chip has no button.
  - People table: row button labelled "Actions for {email}". (r4) It opens a popover (F20): focus to the first action, Tab through actions and Close, Escape and Close return focus to the button.
  - Inline ceiling edit: value is a button "Edit ceiling for {email}, USD {ceiling}".
- **Screen-reader labels.** Daily cap radios: "{n} per day". Seats bar is `aria-hidden`; `C-SEATS-1` text carries the meaning. Spend meter: (r3) the built `Progress` with `aria-label` = `C-SPEND-1` (see "Spend bar" below; r2's `role="meter"` is withdrawn). "Copy link" announces "Link copied". Status badges always include text. Pay groups use `fieldset`/`legend` ("Lowest pay you'll accept, gross"). Gross/net are text, not just styling.
- **Live regions.** Banners `role="status"` (pause, terms); refusal notices `role="alert"` via heading focus as today; export ready announced politely; error summary receives focus and is `role="alert"`.
- **Contrast.** Body and badge text ≥4.5:1 (tokens give ≥5.3:1); muted help text checked ≥4.5:1 on the cool white ground (r2); focus ring `--ring` ≥3:1 against adjacent colours; disabled-looking controls still meet 3:1 for boundaries.
- **Focus management in dialogs.** Focus starts on the first field (typed-email dialogs) or on "Cancel" (other destructive dialogs); trapped; Escape closes except while a request is in flight; on close focus returns to the opening control, or to the row's replacement element if the row changed state.
- **Targets and input.** 40–44px targets on coarse pointers (tier toggles, cap segments, chip remove). Inputs use correct `type`/`inputmode` (`email`, `decimal`, `time`) and `autocomplete="off"` for the typed-email confirm. No information conveyed only by colour or motion; reduced motion removes slide and FLIP.
- **Errors.** Each error message names the field (AC 4.13), is linked by `aria-describedby`, and sets `aria-invalid`.
- **(r2) Fail-closed states.** The locked fill is plain text inside its region, with no `role="alert"`, because it is a steady state and not an event. The `Lock` icon is `aria-hidden`. The checklist and gate rows read "{item}, available in a later update" to screen readers. A sample review URL returns the 404 page, which already moves focus to its heading.
- **(r3) Pause controls.** The built `PauseControl` keeps its accessible name equal to its visible label and no `aria-pressed`, because the banner states the pause. The Operator's "Everyone" trigger has the accessible name "Pause for everyone" or "Resume for everyone" (r4: popover trigger, `aria-haspopup="dialog"`), so a screen reader never hears two controls called "Pause automation". Below 640px both are icon-only with those names.
- **(r3) Spend bar.** The built `Progress` uses `aria-label` with the figures. The invitee bar uses `C-SPEND-1` as its label. r2 asked for `role="meter"`; the built `Progress` is kept for consistency, and its label carries the same text.
- **(r3) Waiting links and paused generation.** `C-PRE-D-WAIT` and `C-DOC-PAUSED` are steady states: plain text, no `role="alert"`, not announced on load. `C-PRE-D-TOAST` is a Sonner toast, announced politely, as built.
- **(r2) Send-failure alert.** `role="status"`, not `alert`, as built, for both `C-NOTIFY-1` and `C-NOTIFY-2`. The link text "See what wasn't sent" is unique on Home.
- **(r2) Settings > Notifications.** A `dl` with `dt` "Sent to", "Sent through", "Daily summary". There are no form controls, so nothing in it is focusable apart from links. Environment keys sit in `code` elements so screen readers spell them out.
- **(r2) Emails.** Every invitee email has a plain-text part with the same content. Link text describes the destination ("Open this Application", "See this month's spend") and is never "click here". The HTML uses real `h2` headings for E3-I sections, as built.
- **(r4) Role family tiers.** Each of the 9 rows is a `fieldset` with the family label as `legend`; the tier `ToggleGroup` is a single-select radio group named by it ("Tier 1", "Tier 2", "Tier 3", "Excluded"; arrow keys move, Space selects). `prefs.families.excludedNote` is plain text, not live. `prefs.families.error.noneTiered` is linked by `aria-describedby` to the section's wrapping `fieldset` and listed in the error summary.
- **(r4) Saved keyword.** Visible `<label>`; help and active line by `aria-describedby`; errors set `aria-invalid`. `prefs.keyword.info.empty` is polite status text after save.
- **(r4, D17) Job Postings tabs.** Built `Tabs` (`role="tablist"`), four `tab`s named by their visible labels; arrow keys move between them as built. The tab panel is named by the selected tab. `postings.allExcludedHint` is plain text with a real link, not live. Empty states use an `h2` as built.
- **(r4) Skip reasons.** Plain text after the badge, as built. `postingDetail.changePrefs` is a link styled as a ghost button.
- **(r4) Step 2 locked fill.** Steady state, no `role="alert"`; `Lock` is `aria-hidden`.
- **(r4) Access-request alert.** As built: `role="status"`, never focused. Not rendered for invitees, so it isn't in their accessibility tree.
- **(r4) Overlays (F20).** Named by the visible title (`aria-labelledby`). Close is a `<button>` named `overlay.close`, icon `aria-hidden`. Dialogs trap focus; popovers don't. Escape closes and returns focus to the trigger. A clamped title keeps its full text in the accessible name.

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
| (r2) Home | One column of stacked cards, as built (Automation status, send-failure alert, cap, Needs you). Alert link below the text, not in the corner (built fix for 360px) | Same, 760px max | Same |
| (r2) Settings > Notifications | `dt` above `dd`, long emails wrap (`overflow-wrap:anywhere`), environment keys wrap at underscores | Same | Split layout: title and description left, rows right |
| (r2) Fail-closed fills | Full width inside the section, icon above the text | Icon beside the text | Same |
| (r2) Emails | Single 600px column, fluid below 600px, as built | Same | Same |
| (r3) Header pause controls | Built: icon-only `PauseControl` with its name. Operator adds the icon-only "Everyone" menu trigger before it. Both 40px targets | Labels visible | Same |
| (r3) Spend card, Monthly cost | As built: card full width in Home's column; Settings section stacks, ceiling row button under its text | As built | Split layout, as built |
| (r3) Waiting link rows | Built card-list row with the badge and the line wrapping under the title | Table row, line under the badge | Same |
| (r4) Role family rows | Label on its own line, the 4-segment control full width below (fits 328px: about 72px per tier, 88px for "Excluded") | Label and control on one row | Split layout, one row |
| (r4) Saved keyword field | Full width | 320px | 320px in the right column |
| (r4, D17) Job Postings tab row | Scrolls sideways with the built edge fade; selected tab scrolled into view | All four visible | All four visible |
| (r4) Skip reason lines | Under the badge, at most 2 lines | Under the badge in the Status column | Same |
| (r4) Overlay headers | Dialog header at the top of the bottom-sheet dialog; title wraps to 2 lines then clamps. Popovers max `calc(100vw - 32px)` | Same | Same |

### Blockers

(r4) The BLOCKER[designer] in `prd.r4.md` (line 639) and `architecture.r4.md` (line 633) is resolved here:
- Saved role families in wizard step 3 and Settings: F4 step 12, S4c, B-PREF-1, `prefs.families.*`.
- Saved title keyword shown as a rule that limits submissions (D15): F4 step 14, S4g, B-PREF-1, `prefs.keyword.*`. No "Saved filter" indicator; never the default filter.
- `excluded_role_family` on Skipped and absent from All; `keyword_mismatch` on Skipped and All: F18, B-POST-1, B-POST-2. (r4, D17) Now Excluded families and Skipped by rules respectively.
- (r4, D16, D17) The BLOCKER[designer] for D16 and D17 (`prd.r4.md` Blockers, `architecture.r4.md` Blockers): four tabs with labels, order, empty states, count line per tab, `?tab=skipped` and the All hint in F18a and B-POST-0; Ranked empty text in `postings.rankedEmpty.text`; excluded-family note names the new tab; "Frontend" in F4 step 12, B-PREF-1 and `postings.family.senior_frontend`.
- Step 2 message without an address (C33): `C-WIZ-S2-NONE`, B-WIZ-2; every other invitee string that named the Operator drops the name.
- Operator-only access-request alert: F19, B-HOME-1.
- `OverlayHeader` on every EPIC-0002 menu, popover, sheet and dialog (EPIC-0001 D13): F20.
- A1 visual no-change review at 375 and 1280 px: F21.

(r4) For other owners:
- BLOCKER[gherkin-spec-writer]: `onboarding-wizard.feature:355` asserts the Operator's address. Replace with `C-WIZ-S2-NONE.title` and `.body` and assert that no email address is on the page. `job-preferences.feature:435` and `:480` say 8 and 7 role families; the catalog has 9. Strings were posted to the Gherkin writer on the board.
- OPEN[backend-engineer]: store the saved keyword in `candidate_posting.skip_detail` with `keyword_mismatch` (F18 keyword step 4).
- OPEN[frontend-engineer]: `OverlayHeader` popover slot (F20 rule 4).
- OPEN[frontend-engineer]: (r4, D17) whether any Excluded family is saved comes from the Job Preferences query (F18a step 6).
- (r4, D16, D17) Open design questions (r4) 1 and 2 are closed by D16 and D17.

(r3) The BLOCKER[designer] in `prd.r3.md` and `architecture.r3.md` is resolved here:
- Built spend card, cost section, raise dialog, cost banner and global pause control made Operator-only: F17 table and gating rule, F14 "Before slice D" step 1.
- Invitee spend view and own pause in slice D: F6 steps 2, 3, 5 and 9, on `GET /me/spend` and `PUT /me/automation/pause`; copy `C-SPEND-*`, `C-SPEND-CARD-I`, `C-COST-E2-*`, `-I` variants.
- Invitee "saved, waiting" links before slice D: F14 "Before slice D" step 2, `C-PRE-D-*`, built "Waiting to be checked" badge.
- E4 variant for the Operator's own ceiling: E4-O own-ceiling variant and banner `C-COST-OWN-O`.
- "00:00 WAT" to UTC: the `{reset}` token and the change table in F15 step 5, covering `C-COST-1`, `C-COST-4`, `C-COST-9`, the link lines, `C-SPEND-2`, E3, E4 and the invitee emails. Changes ship with the slice D cutover, not before.
- Slice 7 OPEN[designer] items from the backend report: generation stopped by a pause (F17 step 4, `C-DOC-PAUSED`); cost pause at the browser reservation (F17 step 5, the built `C-LINK-8a` and `C-LINK-8b`).

(r3) Questions for other owners, none blocking A0 to C:
- OPEN[backend-engineer]: `/me.capabilities.spend` is needed in slice A2 with the `spend` guard. The architecture's `ConvertedFeature` names it; the `GET /me` row in "API fields" lists only `submission` and `notifications`.
- OPEN[backend-engineer]: `C-RES-COST-2` versus `C-RES-COST-1` needs to know which ceiling refused drafting. After slice D, `GET /me/spend` `costPause.kind` gives it. If drafting is refused at reservation without a lasting pause (a single call over the remaining room), the UI shows `C-RES-COST-2` for own scope and `C-RES-COST-1` otherwise; the Backend decides how to expose that.
- OPEN[frontend-engineer]: the built `draftingFailureProblem` sends `cost_paused` to "no verified facts". That is a slice 7 copy bug for the Operator too; `C-RES-COST-O` fixes it.
- The other slice 7 frontend OPEN[designer] items (manual-only line for `C-SAMPLE-8`, "Answers used" heading, Edit Outcome dialog title and message, minimal-record final-status labels, `/applications` empty state) and the QA note on Outcome edits belong to EPIC-0001's design spec. They are not EPIC-0002 scope and are not resolved here.

(r1) D4, W1 and D5 resolved the r0 product-manager blockers and the refusal-reason question. They are removed.

(r2) The `prd.r2.md` BLOCKER[designer] is resolved in this revision:
- Invitee E1 to E3 with the invitee's time zone and cap: E1-I, E2-I and E3-I in "Email templates (r2)", plus the zone-label rule in F15.
- The invitee send-failure alert that names no Gmail account: `C-NOTIFY-2` (F6 step 8).
- The invitee cost-pause line: E3-I status lines, E4-I and E4-G. "If you raise" stays only in Operator copy.
- What a non-Operator sees on the submission and sample screens before slice E: F14 and `C-PRE-E-*`.
- Also covered: the console's real Activation Gate state (F10 step 1a), and the 21:00 local summary and installation switch in Settings > Notifications (F16).

(r2) The UI-API item for the Architect is resolved by `architecture.r2.md` "API fields the dashboard needs", which is final for API shapes. This spec now uses its names:
- Sign-in refusal: `reason` on `/signed-out?reason=` (`not_invited`, `invite_expired`, `email_mismatch`, `revoked`, `unverified_email`, `cancelled`, `failed`).
- `GET /me`: `isOperator`, `email` (null for the Operator until captured), `onboarding`, `consent.mustAccept`, `aiTerms.state`, `preferencesVersion`, `timeZone`, `dailyCap`, `capabilities`, `emailShortfall`.
- Wizard: `GET /me/onboarding` step states `locked | available | completed | skipped`; `POST /me/onboarding/{step}/skip`; 409 `step_not_skippable`, `consent_required`. The UI labels Done, Current, Skipped and Locked map to these.
- Pauses: `GET /me/automation` (F6 step 0).
- Refusal before conversion: 409 `feature_not_yet_available` with `{ code, feature }` (F14). No `/v1/activation` route. `/v1/existing-applications` is unguarded.
- Settings > Notifications: `GET /me/notification-settings` (F16).
- Send status: `GET /v1/notifications/status` with `senderConfigured`, `pendingCount`, `latestFailure` (`localDay`, `emailType`).
- Console: `GET /operator/candidates` `gatePassedAt`, `email`; `GET /operator/email-budget` `rolling24hCount`, `droppedByBand`.
- Band-1 kinds confirmed: `cost_pause`, `global_cost_pause`, `consent_update`, `terms_update`, `email_limit_alert`, plus E8 outside the outbox.

No design blocker remains. (r3) This still holds after r3.

Launch checklist (D6), not a design blocker: legal advice before the first real invite.

### TL;DR for downstream agents

(r4) Revision 4:
- **Job Preferences (slice B):** nine slice 8 role families, each Tier 1 to 3 or Excluded, with labels shared with Job Postings ((r4, D16) `senior_frontend` is labelled "Frontend" from slice B). One optional saved title keyword that skips non-matching postings and never submits them (D15). It never filters the Job Postings view and has no "Saved filter" indicator.
- **Job Postings:** two new skip reasons with row and detail lines. (r4, D17) Four tabs: Ranked, Skipped by rules (`tab=skipped`: pre-filter, Eligibility, Match, keyword mismatch), Excluded families (`tab=excluded_family`: excluded role family only), All (everything but excluded families). Each tab has its own count line and empty state; old `?tab=skipped` links open Skipped by rules; tab labels carry no count.
- **No invitee string names the Operator** (C33). Step 2 with no AI terms reads "Ask the person who invited you to finish setup."
- **EPIC-0003's access-request alert** renders for the Operator only from slice C, unchanged. Every EPIC-0002 overlay gets `OverlayHeader`; new action menus become popovers.
- **A1 review:** 12 screens pixel-compared at 375 and 1280 px before and after migration `0013`; any difference is a build defect. Words for every r4 slot are in `copy-deck.r4.md`.

(r2) EPIC-0002 adds no new visual language. Everything follows `DESIGN.md` and the built Eve UI (Geist and Bricolage Grotesque, cool white with a cobalt accent, Home's stacked cards at `/dashboard`) and reuses `shared/ui`. Exact copy for every state is in "Exact copy", and **[Operator differs]** tags every difference.
- **Sign-in:** one page with specific refusals (not invited, expired, email mismatch, revoked, unverified; unverified never shows the email). A restore invite accepted by the same Google account returns a revoked person to their data, with pauses kept. A different account gets "email mismatch".
- **Wizard (invitees only):** seven steps at `/onboarding/{slug}`, saved per step, resuming at the first step neither done nor skipped, no forward skipping.
  - Step 1 opens with the data-controller statement and a version line.
  - Step 2 is blocked with an "ask {Operator}" message when no AI terms exist. (r4) The message names nobody: "Ask the person who invited you to finish setup."
  - Step 4 allows another upload until a draft exists.
  - Step 6 is the built existing-applications feature. Its primary is the built "mark complete".
  - Steps 5 to 7 have "Do this later" (Skipped). Step 7, done or skipped, ends the wizard and starts discovery.
- **Consent gate:** a new consent version sends invitees to `/consent` with a consent pause. "Not now" leaves only Your data, Privacy and Sign out.
- **Job Preferences** (step 3 and Settings): latest work hour 01:00 to 23:59; currencies limited to those with a rate; a region note; a stale-tab 409 with "Reload preferences".
- **Before slice E (r2),** non-Operators see locked states driven by `/me.capabilities`, with no submit, approve or turn-on controls (`C-PRE-E-*`). A guarded route returns 409 `feature_not_yet_available`. Step 6 (existing applications) works from slice C. Home shows "Automatic submission isn't available yet" with no cap card or Needs you list. The gate card shows real Career Profile and existing-applications rows, with samples "Available in a later update". Blocked and Uncertain show explanatory empty states. Sample URLs are 404. **Before slice F,** they get no email, no send-failure alert, and Settings > Notifications reads "Eve doesn't email you yet."
- **Time zone and cap (r2):** built copy that prints "WAT" or "5" takes `{zone}` and `{cap}`. The zone label is "WAT" for Africa/Lagos, "UTC" for UTC, and "UTC+3" style offsets otherwise. The Operator's text renders unchanged.
- **Emails (r2):** the Operator keeps the built E1 to E3 untouched. Invitees get E1-I, E2-I and E3-I: no company, role, requisition, detail line or employer ID; their own time zone and "of {cap}"; a footer saying it came through the Operator's Gmail. Cost pauses are E4-I (own limit) and E4-G (global, no amount), and they never say "raise", which stays in Operator copy (E4-O, built E3). E6 to E9 cover consent, AI terms, deletion (UTC times, no links; slice G) and the Operator's 300-a-day alert. A manual global pause sends no email.
- **Send failure (r2):** the Operator keeps `C-NOTIFY-1`. Invitees get `C-NOTIFY-2`, which names no Gmail account or app password and tells them to contact the person who runs their Eve.
- **Settings > Notifications (r2):** read-only rows from `GET /me/notification-settings` (slice F) for recipient, sender and daily summary. The summary goes at 21:00 local time when the installation switch is on, and it is off for everyone by default. The Operator sees environment-key wording and never the `NOTIFY_TO` value.
- **Home:** lists every active pause and who lifts it, from slice D. It also shows a dismissible dropped-email notice.
- **(r3) Slice 7 controls:** the header pause control, automation banner, Spend card, Monthly cost section and raise dialog are built (slice 7, `26c498c`). Until slice D they render for the Operator only, and the client never calls `/v1/controls` for anyone else. From slice D every Candidate gets the same components on their own data: own pause through the built `PauseControl`, "Your spend" card and a Monthly cost section with bar and `C-SPEND-2`, no category table, no raise. The Operator keeps the built versions for Eve's month and gets an "Everyone" menu for the global pause, "Set ceilings", and "Follows Eve's ceiling" on their console row. If the Operator sets a lower ceiling for themselves, they get `C-COST-OWN-O` and an own-ceiling E4.
- **(r3) Before slice D,** an invitee's pasted links are saved with the built "Waiting to be checked" badge and `C-PRE-D-*` lines that name no cost pause and no date, and Home says discovery comes later. Drafting runs and a cost refusal shows `C-RES-COST-1`.
- **(r3) Resets:** one `{reset}` token, "00:00 UTC on 1 Nov 2026 (01:00 WAT)", replaces every "00:00 WAT" in the same release as the slice D cutover, not before. Operator E4 changes only by that line.
- **(r3) Paused generation** shows `C-DOC-PAUSED`; a queued Application held by the cost pause shows the built `C-LINK-8a`/`C-LINK-8b`.
- **Your data:** invitees get export and typed-email deletion. The Operator does not.
- **Operator console** at `/operator`:
  - People: seats, invites, restore needing a seat, Operator pause per person, AI terms state and invite dates on each row. The real Activation Gate state shows from the first release (C10). The Operator's email reads "Not recorded yet" until their next sign-in.
  - Spend (r3: ships in slice D): ceilings, never below that month's spend, and email counts and drops by band.
  - AI terms, and the Audit log.
  - Deleting a revoked person's data needs their typed email, and they are emailed.
- **Privacy:** the page is public.
