# Design spec r2: Paste a job description (EPIC-0010)

## Changes in r2

Repair wave 2, findings DR-03 and DR-04 from `design-review.md`. Both proposed fixes accepted; no new copy.

1. **DR-03, B3:** the existing "Answers used" card (`FormAnswersPanel`, `#answers`) is not rendered when the Application's `manualOnly` is true. Its "form hasn't been read yet; it's read at the next 09:00 run" line contradicts `C-PD-60`, and a manual-only Application never has its form read. No replacement text and no empty state: the manual-only notice already says what happens.
2. **DR-04, B4:** the Job Postings list (desktop Application system cell and any mobile equivalent) renders the Application system empty, with no placeholder, when `applyUrl` is null, so the contract's synthetic `"none"` never shows. Same rule as the Requisition ID cell.

Everything else is unchanged from r1.

## Changes in r1

Repair wave 1, finding DS-01 (`BLOCKER[designer]` from the Copywriter), against `architecture.md`, `copy-deck.md` and `api-contract.md` v1.27.0.

1. **New form-level alert slot in B1** for refusals that are not one field's fault: `C-PD-27` `paste.error.employerPageUnreadable` (422 `employer_page_unreadable`) and `C-PD-28` `paste.error.stillChecking` (409 `posting_still_checking`). Placed above the send button. `C-PD-27`: nothing saved, every value kept, the missing name fields marked invalid, focus to Job title (Company if only Company is missing). `C-PD-28`: values kept, focus stays on send.
2. **`C-PD-33` `paste.result.alreadyPasted`** placed as the result line for `already_pasted`; it replaces the reuse of `C-LINK-2` for OQ-4 (d).
3. **Ratified the split of `C-PD-25`**: `C-PD-25` `paste.error.titleTooLong` under Job title and `C-PD-25b` `paste.error.companyTooLong` under Company. Inputs carry no `maxLength` (it would silently cut a paste); the client mirrors the 200 check on send, the server decides.
4. **Result states aligned to `descriptionOutcome`** (`stored`, `stored_lookup_failed`, `attached`, `replaced`, `already_pasted`, `employer_page_used`, `unchanged_has_application`, `null` for link-only) and `waitingReason`, in a new mapping table in B1. Feedback matrix rows renamed to match.
5. **Description-only facts resolved** (was Open question 1): hide Requisition ID when `origin === "pasted_description"` (synthetic `pasted:<id>`) on posting detail, Application detail and the Applications/Documents lists; hide Application system and the employer link when `applyUrl`/`applicationUrl` is null.
6. **Confirmed**: Job title and Company stay visible whenever the panel is open, including with a Greenhouse, Lever or Ashby link, where they are optional (architecture I-6). Only the error state differs.
7. **Prepare documents** visibility now keys on the contract's `pastedPrepareOffered`; Application actions on `manualOnly`.
8. Wireframe sample text updated to the copy deck's words (`C-PD-12` "Check this job", `C-PD-40` "Pasted"). Slot count 36 → 40. Contract dependencies section replaced by the contract mapping. Everything else is unchanged from r0.


Inputs: `prd.md` (721fe910), owner decisions OQ-1 to OQ-7 in `.runs/epic-0010/scope.md` (they override the PRD where they differ), `DESIGN.md`, Gherkin draft `gherkin/paste-description.feature` (PD-1 section read), and the code on `feat/epic-0010-pasted-description`: `features/paste-job-link`, `entities/job-posting` (badges, copy), `pages/posting-detail`, `pages/application-detail`, `components/application-list`, `pages/documents`, `components/stack-post-list/ui/hiring-post-list.tsx`, `components/application-record/ui/ats-score-card.tsx`. Conventions follow `EPIC-0001/design-spec-apply-anyway.md` and `EPIC-0009/design-spec.md`.

Owner decisions applied here: OQ-1 the Candidate types Job title and Company (required for description-only, and for link + description when the link is not Greenhouse, Lever or Ashby). OQ-2 200 to 30,000 characters after trimming, over the limit refused, never cut. OQ-3 a readable ATS link wins and the result says so. OQ-4 update unless an Application exists. OQ-5 pasted-description postings are never hidden and carry a Pasted mark. OQ-6 no confirmation for skipped or excluded. OQ-7 no "Mark as applied".

The app shell, page templates, breakpoints, list and table choices are approved and unchanged. Everything below composes inside them.

## UX flows

**F1. Description only (job found on LinkedIn, no employer link)**
1. Candidate opens Home, Job Postings, or Hiring → Check this job (or a Hiring post row's Check panel).
2. Selects "Add the job description" (`C-PD-1`). The panel opens; focus moves to the description field.
3. Pastes the text. The counter updates (`C-PD-6`). Types Job title and Company.
4. Leaves the link blank and selects the send button (`C-PD-12`).
5. Result line `C-PD-30` with the status badge ("Checking") and "View it". The form clears and the panel closes; focus returns to the link field.
6. On the posting detail, evaluation finishes. Posting shows its decision, the Pasted mark, the Manual Application badge and "Prepare documents".
7. Candidate selects "Prepare documents" (no dialog, OQ-6) → Application detail with the manual-only notice, Tailored Documents (PDF, DOCX) and the unchanged ATS score card.

**F2. Link + description, link Eve cannot read (non-ATS, LinkedIn, login wall)**
Same as F1 with the link filled. Job title and Company are required (server decides from the link; see Interaction patterns, "Which fields are required"). No LinkedIn warning appears when a description is present: the warning's claim ("saved as not supported") is no longer true.

**F3. Link + description, readable Greenhouse, Lever or Ashby link (OQ-3)**
Job title and Company are shown and optional. Eve uses the employer's page. Result `C-PD-31`: the pasted text was not saved. The posting follows today's rules (no Pasted mark, not manual-only, Apply anyway rules as today). If the lookup fails and both names were typed, Eve uses the pasted text: result `C-PD-38`, posting is a pasted-description, manual-only posting. If the lookup fails and a name is missing: form-level `C-PD-27`, nothing saved, every value kept, the missing name field(s) marked invalid and focus on Job title (or Company if only it is missing). The Candidate types the names and sends again.

**F4. Re-paste (OQ-4)**
- (a) and (b) A known link with no text, or with an earlier pasted description and no Application → `C-PD-32` (description added or replaced, checking again).
- (c) A known link that already has an Application → `C-PD-34` with the `C-PD-35` link to the Application. The form keeps what was typed. Nothing changes.
- (d) A description-only paste identical to an earlier one → `C-PD-33` + "View it".
- Re-paste while the posting it would attach to or replace is still Checking → form-level `C-PD-28`; nothing changes, values kept.

**F5. Paused**
- Cost pause → saved as Waiting to be checked: `C-PD-36` with the date checking resumes.
- Checks not enabled for an invited Candidate (`evaluationAllowed` false) → `C-PD-37`.
- Global pause → evaluation runs as for pasted links (normal result lines). Document generation stops exactly as today on Application detail; no new UI.

**F6. Most common failure: validation**
Selecting send with a short description, a missing Job title or Company, or both fields blank → inline field errors, focus on the first invalid field. Over 30,000 characters → the error shows as soon as the text is over the limit and the send button is unavailable (Gherkin PD-1.3 "send action is unavailable").

**F7. Skipped or excluded pasted job (PD-4.3)**
Posting detail shows the "Eve wouldn't apply to this" warning (`C-PD-42` to `C-PD-44`) naming the reason or each violated rule, with "Prepare documents" still offered. Application detail repeats the warning (`C-PD-42`, `C-PD-63`).

**Prerequisites**: signed in; Career Profile approved for document generation (existing rule; existing errors). Creating an Application waits for evaluation to finish (PD-3.1): no "Prepare documents" while Checking, Waiting to be checked, Not checked yet or evaluation failed.

## References

Mobbin MCP is not available in this session. References are public products the pattern is drawn from; no links.

| Screen | Reference | Adopt | Reject |
|---|---|---|---|
| Paste form | Jobscan "Scan" (resume + paste job description) | One large plain-text field for the description; a visible character count | Side-by-side resume field; marketing copy inside the form |
| Paste form | Teal "Add job" (URL or manual entry) | Job title and Company as two short fields beside the pasted text; URL optional | A full job-tracker form (salary, location, notes); Eve does not ask for those |
| Paste form | GitHub "Add a description" disclosure in issue/PR forms | A text button that reveals the optional field in place, closed by default | Rich-text toolbar (the text is plain and untrusted) |
| Paste form | Linear issue create, character-limited fields | Counter turns destructive past the limit and the send action is unavailable | Silent truncation |
| Posting / Application marks | Gmail "External" and GitHub "Draft" labels | A quiet outline label with an icon, next to the status, for provenance | Colour-only chips |
| Warnings | GitHub branch protection "merge anyway" notices | A warning panel that names the rule broken and still offers the action | A confirmation dialog for an action that sends nothing (OQ-6) |

## Screen blueprints

### B1. Paste form with optional description (all four placements)

Placements, one component (`PasteJobLinkForm`): "Add a job link" on Home and `/postings` (`kind="add"`), Check this job section on the Hiring view (`kind="check"`), and a Hiring post row's Check panel (`kind="check"`, outline submit). The description panel behaves the same in all four; only the existing surroundings differ.

- **Goal**: give Eve a job, by link, by description, or both.
- **Primary action**: send. Closed: the existing in-field "Check link" button. Open: the standalone send button `C-PD-12` at the end of the form (the in-field button is removed while open). Filled in `add` and Check this job; outline in the Hiring row panel (existing D9 rule).
- **Reading order (closed)**: 1 link field (existing sr-only label), in-field "Check link"; 2 description toggle `C-PD-1`; 3 errors, LinkedIn warning (link-only), result line; 4 help (`add`: existing HELP; `check`: section description).
- **Reading order (open)**: 1 link label `C-HP-CHECK-URL-LABEL`/"Job link" now visible + optional marker `C-PD-3`, link field, link error; 2 description label `C-PD-4` + "Remove description" `C-PD-2` (ghost, right-aligned on the label row); 3 description help `C-PD-5`; 4 textarea; 5 counter `C-PD-6` (right-aligned) and description error; 6 Job title `C-PD-9` and Company `C-PD-10`, side by side from 640px, each with its error (`C-PD-23`/`C-PD-25`, `C-PD-24`/`C-PD-25b`); 7 names help `C-PD-11`; 8 form-level alert (`C-PD-27` or `C-PD-28`, only when refused); 9 send `C-PD-12`; 10 result line; 11 existing help (`add` only).
- **Job title and Company are always visible while the panel is open**, whatever the link (r1, architecture I-6). With a Greenhouse, Lever or Ashby link they are optional; the copy `C-PD-11` says so. No field appears or disappears as the link is typed.
- **Disclosure**: the description, Job title and Company sit behind `C-PD-1`, closed on load. Once open, the panel stays open until success or "Remove description", which clears all three and closes it. There is no collapsed-but-filled state, so nothing hidden is ever sent.
- **Unchanged when closed**: layout, labels, validation, LinkedIn warning, toasts and result lines exactly as today (PD-1.2). The toggle is the only addition.

Wireframe, 375px, closed (`add`):
```
Add a job link
──────────────────────────────────────
┌🔗 https://                [Check link]┐
└───────────────────────────────────────┘
+ Add the job description        ← C-PD-1, link-style button
Greenhouse, Lever and Ashby forms can be…   (existing help)
```

Wireframe, 375px, open:
```
Add a job link
──────────────────────────────────────
Job link (optional)                    ← label + C-PD-3
┌🔗 https://                            ┐
└───────────────────────────────────────┘
Job description        [Remove description]  ← C-PD-4, C-PD-2 ghost
Paste the full text when Eve can't read      ← C-PD-5
the link. …
┌───────────────────────────────────────┐
│ Senior Frontend Engineer               │  8 rows min,
│ About the role …                       │  max 50vh, then
│                                        │  scrolls inside
└───────────────────────────────────────┘
                           1,240 / 30,000   ← C-PD-6, muted, tabular
Job title                                   ← C-PD-9
┌───────────────────────────────────────┐
└───────────────────────────────────────┘
Company                                     ← C-PD-10
┌───────────────────────────────────────┐
└───────────────────────────────────────┘
Needed unless the link is Greenhouse, …     ← C-PD-11
┌ ⊗ Eve couldn't read the employer's page. ┐  ← form-level alert slot:
│   Enter the Job title and Company …      │    C-PD-27 or C-PD-28,
└──────────────────────────────────────────┘    only when refused
[      Check this job      ]  full width   ← C-PD-12
◉ Job Posting saved from your description. [Checking] View it  ← result
Greenhouse, Lever and Ashby forms can be…   (existing help, add only)
```

1280px, open: the form keeps its existing `max-w-xl` (576px) column. Job title and Company sit in two equal columns (gap 12px). The send button is auto width, left-aligned. Over the limit:
```
┌──────────────────────────────────────────┐
│ …                                         │  aria-invalid ring
└──────────────────────────────────────────┘
⊗ The description is over 30,000 characters…   31,204 / 30,000
                                               (destructive text)
[Check this job]  ← aria-disabled, focusable
```

Result line (both kinds when a description was sent; `add` link-only keeps today's toast): icon-less `role="status"` paragraph like the existing `check` created line: text, then the posting status badge, then "View it" (existing `C-HP-CHECK-VIEW`) or "Go to that Application" (`C-PD-35`).

**Result line per contract outcome (r1).** When `waitingReason` is non-null it wins over the outcome line for `stored`, `stored_lookup_failed`, `attached` and `replaced` (contract v1.27.0).

| `descriptionOutcome` | `waitingReason` null | `cost_pause` | `checks_not_enabled` | Link | Form after |
|---|---|---|---|---|---|
| `null` (link-only) | today's behaviour (toast `C-LINK-1` in `add`, created line in `check`, `C-LINK-2`, B7 hidden line) | today's | today's | today's | today's |
| `stored` | `C-PD-30` | `C-PD-36` | `C-PD-37` | `C-HP-CHECK-VIEW` | cleared, panel closed |
| `stored_lookup_failed` | `C-PD-38` | `C-PD-36` | `C-PD-37` | `C-HP-CHECK-VIEW` | cleared, panel closed |
| `attached` | `C-PD-32` | `C-PD-36` | `C-PD-37` | `C-HP-CHECK-VIEW` (use `posting.id` from the response; it changes) | cleared, panel closed |
| `replaced` | `C-PD-32` | `C-PD-36` | `C-PD-37` | `C-HP-CHECK-VIEW` | cleared, panel closed |
| `already_pasted` | `C-PD-33` | `C-PD-33` | `C-PD-33` | `C-HP-CHECK-VIEW` | values kept |
| `employer_page_used` | `C-PD-31` | `C-PD-31` | `C-PD-31` | `C-HP-CHECK-VIEW` | cleared, panel closed |
| `unchanged_has_application` | `C-PD-34` | `C-PD-34` | `C-PD-34` | `C-PD-35` → `/applications/{applicationId}` | values kept |

The posting status badge follows the text on every row except `unchanged_has_application` (the link goes to the Application, so no posting badge).

**Form-level alert (r1).** One slot between the names help and the send button, for refusals that no single field owns. An `Alert` with `role="alert"`, title only (no body), replaced on each send, never stacked; cleared when any field is edited or on the next send.
- `C-PD-27` (422 `employer_page_unreadable`): destructive variant, `CircleX`. Nothing saved; link, description, Job title and Company all kept; panel stays open. Each name the response's `fieldErrors` marks `required` gets `aria-invalid="true"` and `aria-describedby` → the alert id (no second message under the field). Focus moves to Job title if it is marked, else Company.
- `C-PD-28` (409 `posting_still_checking`): default variant with `Clock` icon in `--warning-text`. Nothing changed, values kept, focus stays on send. Recovery is sending again later; no extra button.


### B2. Job Posting detail, pasted-description posting (`/postings/:id`)

- **Goal**: see how the pasted job fits and prepare documents.
- **Primary action**: "Prepare documents" (existing `PrepareDocumentsButton`, filled), shown exactly when the contract's `pastedPrepareOffered` is true (finished as ranked, skipped or excluded, no Application). The create request sends no `acknowledgement`. No "Prepare documents anyway" dialog and no Override (PD-3.1).
- **Reading order**: 1 breadcrumb; 2 title (Job title · Company as typed); 3 badge row: status badge, Manual Application (existing), Pasted description `C-PD-40`, employer link (only when a link exists); 4 "Prepare documents" (right from sm, full width at 375px); 5 facts row: Requisition ID hidden when `origin === "pasted_description"`; Application system and the employer link hidden when `applyUrl` is null (r1, contract v1.27.0); other facts unchanged; 6 skipped or excluded only: warning panel `C-PD-42` title, reason line or rule list (`C-PD-44` + existing rule labels), `C-PD-43`; 7 Eligibility, Match, Technologies (unchanged); 8 Posting text section with note `C-PD-41` under its title.
- **Disclosure**: long text stays behind the existing "Show full posting".
- The existing reason alert is not shown for pasted postings; the warning panel replaces it (one panel, not two). The EPIC-0006 hidden notice never appears (OQ-5).

Wireframe, 375px, excluded:
```
Job Postings › Senior Frontend Engineer…
Senior Frontend Engineer · Paystack
[⊗ Excluded] [👤 Manual Application] [📋 Pasted]
Open employer page ↗            (only with a link)
[      📄 Prepare documents      ]
(Application system and Requisition ID hidden for pasted postings)
──────────────────────────────────────
┌ ⊗ Eve wouldn't apply to this job ─────┐  C-PD-42 (destructive alert)
│ Rules this job breaks:                │  C-PD-44
│ • Location  • Sponsorship             │  existing rule labels
│ You can still prepare documents and   │  C-PD-43
│ apply yourself.                       │
└───────────────────────────────────────┘
Eligibility …   Match …   Technologies …
──────────────────────────────────────
Posting
You pasted this text. Eve didn't read…   ← C-PD-41
…
```

1280px: unchanged template; header action right-aligned; panels in the existing 8/4 grid with Posting text on the right column.

Skipped variant: same panel, default alert with `TriangleAlert` in `--warning-text`; the body line is the existing skip reason line (`reasonLine`) instead of the rule list.

### B3. Application detail, pasted-description Application (`/applications/:id`)

- **Goal**: get the tailored resume and cover letter and see the ATS score, to apply by hand.
- **Primary action**: unchanged (Generate documents / downloads in the documents viewer). Nothing new competes with it.
- **Reading order**: 1 breadcrumb, title; 2 badge row: Application status, `C-PD-51` when `pastedDescription` is true; never Override (PD-4.4); 3 facts: Requisition ID hidden when `pastedDescription` is true; others unchanged; 4 manual-only notice: `C-PD-60` title, `C-PD-61` body (or `C-PD-62` when `applicationUrl` is null), employer link when `applicationUrl` is not null; the header's existing employer link is also hidden when null; 5 skipped or excluded posting only: warning panel `C-PD-42` + reason/rule list + `C-PD-63`; 6 existing blocked/failed/generating alerts; 7 documents viewer with the unchanged ATS score card.
- **Disclosure**: none new.
- No queue, sample, approve or Remove from queue controls render when `manualOnly` is true (the backend answers `409 manual_application_only`).
- The existing "Answers used" card (`FormAnswersPanel`, `#answers`) is not rendered when `manualOnly` is true (r2, DR-03): Eve never reads the form of a manual-only Application, so its "read at the next 09:00 run" line would contradict `C-PD-60`. No replacement text.

Wireframe, 375px:
```
Documents › Senior Frontend Engineer…
Senior Frontend Engineer · Paystack            [⋯]
[✓ Documents ready] [📋 Pasted, manual only]     ← C-PD-51
Created 2 Nov 2026 · Career Profile version 4
──────────────────────────────────────
┌ 👤 You apply to this one yourself ────┐  C-PD-60 (default alert)
│ Download the resume and cover letter, │  C-PD-61
│ then apply on the employer's site. …  │
│ Open employer page ↗                  │
└───────────────────────────────────────┘
┌ ⚠ Eve wouldn't apply to this job ─────┐  C-PD-42, only skipped/excluded
│ …reason / rules…  C-PD-63             │
└───────────────────────────────────────┘
Resume | Cover letter  (PDF, DOCX)
ATS match 72% …  (unchanged card)
```

### B4. Lists

- **Job Postings list** (`posting-list` StatusCell, desktop table and mobile rows): pasted-description rows add `C-PD-40` after the status and Manual Application badges. When `applyUrl` is null, the Application system cell (and any mobile Application system text) renders empty with no placeholder, so the synthetic `"none"` never shows (r2, DR-04). Pasted rows appear under their decision tab (Ranked, Skipped, All; excluded under its existing tab), never counted as hidden (OQ-5). Row stays within 3 lines; badges wrap.
- **Applications** (`application-list`) and **Documents** (`pages/documents`): `C-PD-51` in the badge slot after the status badge, the same slot Override uses (a pasted Application never has Override, so the 13.5rem no-wrap cell holds). Mobile rows: same badge in the wrapping badge line. Driven by `pastedDescription` (Applications, Documents rows). The Requisition ID cell and the mobile requisition line render empty for these rows (synthetic `pasted:<id>` is never shown); no placeholder text.
- Blocked Applications and Uncertain Submissions never list these (never submitted).

### B5. Toasts and failure

Network or 5xx on send: existing `toastActionFailed` with the verb `C-PD-26` when a description was sent (link-only keeps "check the link"). Form keeps all values, panel stays open, focus stays on send.

## Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| `PasteJobLinkForm` description toggle | Reveal the optional fields | Link-style button, `aria-expanded`, `aria-controls`, `ClipboardPaste` icon | Closed on load in all four placements |
| Description panel | Collect description, title, company | `Textarea`, two `Input`s, `FieldLabel`, `FieldDescription`, `FieldError`, counter, "Remove description" | Plain text only; no markdown preview |
| Standalone send button | Send when the panel is open | `Button` (filled; outline in Hiring row) with `ButtonSpinner`, existing pending label "Checking…" | Replaces the in-field button while open |
| Form-level alert (r1) | Refusals no single field owns | `Alert` title only, `role="alert"`, above send | `C-PD-27`, `C-PD-28`; replaced, never stacked |
| Result line | Say what happened, link onward | `role="status"` paragraph, `PostingStatusBadge`, link | Replaced on each send, never stacked |
| `PastedDescriptionBadge` (new, `entities/job-posting`) | Mark posting provenance | outline `Badge`, `ClipboardPaste` icon, `C-PD-40` | Posting list, posting detail |
| `PastedApplicationBadge` (new, `entities/application`) | Mark a pasted, manual-only Application | outline `Badge`, `ClipboardPaste` icon, `C-PD-51` | Applications, Documents, Application detail |
| Pasted-job warning panel (new) | Name why Eve wouldn't apply; keep the action | `Alert` (destructive for excluded, default + warning icon for skipped), title, rule list or reason line, body | Posting detail and Application detail |
| Manual-only notice (new) | Say Eve never sends it and what to do | `Alert` default, `UserRound` icon, title, body, `EmployerPageLink` | Application detail only |
| Posting text note | Say the text came from the Candidate | `Section` description | Posting detail, pasted postings only |
| Existing, unchanged | ATS score card, documents viewer, `PrepareDocumentsButton`, Eligibility/Match panels, hidden notice, Apply anyway dialog | — | Apply anyway never appears on a pasted posting |

## Feedback matrix

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Panel opened | none (focus moves to description) | — | — | — | — | "Remove description" |
| Send with both link and description blank (panel open) | inline, link field | destructive | strong | `CircleX` (FieldError) | `C-PD-20` | Paste either |
| Link invalid (client or `job_link_invalid`) | inline, link field | destructive | strong | FieldError | existing `C-VAL-LINK-2` | Fix link |
| Description under 200 after trimming (client or server) | inline, description | destructive | strong | FieldError | `C-PD-21` | Paste the full text |
| Description over 30,000 (live, and server refusal) | inline, description; counter destructive; send unavailable | destructive | strong | FieldError | `C-PD-22`, `C-PD-6` | Shorten |
| Job title missing (client when no link; server for non-ATS link) | inline, Job title | destructive | strong | FieldError | `C-PD-23` | Type it |
| Company missing | inline, Company | destructive | strong | FieldError | `C-PD-24` | Type it |
| Job title over 200 after cleaning (client mirror or 422 `job_title_too_long`) | inline, Job title | destructive | strong | FieldError | `C-PD-25` | Shorten |
| Company over 200 after cleaning (client mirror or 422 `company_too_long`) | inline, Company | destructive | strong | FieldError | `C-PD-25b` | Shorten |
| ATS link + description, lookup failed, a name missing (422 `employer_page_unreadable`) | form-level alert; missing name fields `aria-invalid`; nothing saved, values kept | destructive | strong | `CircleX` | `C-PD-27` | Type Job title and Company, send again |
| Posting it would attach to or replace is Checking (409 `posting_still_checking`) | form-level alert; values kept | warning | outline | `Clock` | `C-PD-28` | Send again when checking finishes |
| `stored`: new pasted-description posting saved | status line | neutral | plain | badge | `C-PD-30` + `C-HP-CHECK-VIEW` | View it |
| `employer_page_used`: readable ATS link used instead (OQ-3) | status line | info | plain | badge | `C-PD-31` + `C-HP-CHECK-VIEW` | View it |
| `stored_lookup_failed`: ATS lookup failed, description used | status line | neutral | plain | badge | `C-PD-38` + `C-HP-CHECK-VIEW` | View it |
| `attached` / `replaced`: description added to / replaced on a known posting (OQ-4 a, b) | status line | neutral | plain | badge | `C-PD-32` + `C-HP-CHECK-VIEW` | View it |
| `already_pasted`: identical description-only paste (OQ-4 d) | status line; values kept | neutral | plain | badge | `C-PD-33` + `C-HP-CHECK-VIEW` | View it |
| `unchanged_has_application`: known link already has an Application (OQ-4 c, PD-5.3) | status line | info | plain; form keeps its values | — | `C-PD-34` + `C-PD-35` | Go to the Application |
| `waitingReason: cost_pause` (stored, stored_lookup_failed, attached, replaced) | status line | neutral | outline badge "Waiting to be checked" | `Clock` badge | `C-PD-36` + `C-HP-CHECK-VIEW` | Wait, or raise ceiling (existing settings) |
| `waitingReason: checks_not_enabled` (same outcomes) | status line | neutral | outline badge | `Clock` badge | `C-PD-37` + `C-HP-CHECK-VIEW` | none |
| Network / 5xx on send | toast (persistent error, existing) | destructive | strong | existing | existing C-ERR-2 with `C-PD-26` | Try again (existing) |
| Pasted posting skipped or excluded | alert panel (posting detail, application detail) | warning (skipped) / destructive (excluded) | strong | `TriangleAlert` / `CircleX` | `C-PD-42`, `C-PD-43`/`C-PD-63`, `C-PD-44` | Prepare documents (posting) |
| Application is manual-only | alert panel (application detail) | info | outline | `UserRound` | `C-PD-60`, `C-PD-61`/`C-PD-62` | Open employer page |
| Prepare documents on a pasted posting | existing flow (navigates to Application) | — | — | — | existing | existing |
| Queue / sample refused 409 | not reachable from UI (no control rendered) | — | — | — | — | — |

## Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Pasted description (posting) `C-PD-40` | plain (outline badge) | neutral | `ClipboardPaste` | Settled provenance fact; the Candidate needs it to read the posting, not to act. Neutral because it is secondary to the decision badge. |
| Pasted, manual only (Application) `C-PD-51` | plain (outline badge) | neutral | `ClipboardPaste` | Settled fact; the manual-only notice on detail carries the instruction. |
| Manual Application (existing) | plain (secondary badge) | neutral | `UserRound` | Unchanged. |
| Pasted job warning, skipped | strong (alert panel) | warning | `TriangleAlert` | The Candidate decides whether to apply. |
| Pasted job warning, excluded | strong (alert panel) | destructive | `CircleX` | Matches the existing excluded alert tone; a rule is broken. |
| Manual-only notice | outline (alert panel, default) | info | `UserRound` | Explains what happens next; no risk. |
| Waiting to be checked / Checking (existing) | outline | neutral / info | `Clock` / `LoaderCircle` | Unchanged. |

## Copy slots

New strings only. Reused strings are named in the matrix (existing keys `C-LINK-2`, `C-HP-CHECK-VIEW`, `C-HP-CHECK-URL-LABEL`, `C-VAL-LINK-1/2`, C-ERR-2, "Checking…", "Prepare documents", rule labels, `reasonLine`). Gherkin column cites PRD AC tags as used in `paste-description.feature` (`@PD-x.y`); the draft names messages by meaning, so no exact text is fixed by Gherkin.

| ID | Key | Screen/Component | Situation | Condition | Intent | Budget | Gherkin ID |
|---|---|---|---|---|---|---|---|
| C-PD-1 | `paste.description.toggle` | B1 toggle | button | panel closed | Offer adding the job's description, for jobs Eve can't read from a link | ≤ 5 words | PD-1.1 |
| C-PD-2 | `paste.description.remove` | B1 panel | ghost button | panel open | Clear the description, title and company and close the panel | ≤ 3 words | PD-1.2 |
| C-PD-3 | `paste.field.optional` | B1 link label | label suffix | panel open | Marks the link field optional. Also used after "Job description" (C-PD-4) | ≤ 2 words | PD-1.1 ("description field is marked optional") |
| C-PD-4 | `paste.description.label` | B1 | field label | panel open | Names the field: the job description | ≤ 3 words | PD-1.1 |
| C-PD-5 | `paste.description.help` | B1 | helper under label | panel open | Paste the full plain text when Eve can't read the link; at least {min} characters; jobs from a pasted description are prepared for you to apply yourself, never sent. Must not promise Eve reads the link | ≤ 25 words | PD-1.1, PD-1.3, PD-4.1 |
| C-PD-6 | `paste.description.count` | B1 counter | visible count | panel open | `{count} / {max}` with grouped digits, e.g. "1,240 / 30,000". Shows the limit before typing (`0 / 30,000`) | ≤ 3 tokens; `{count}`, `{max}` | PD-1.1 ("shows the 30,000-character limit") |
| C-PD-7 | `paste.description.count.sr` | B1 counter | accessible text of the counter | panel open | Screen-reader form of C-PD-6: "{count} of {max} characters" | ≤ 6 words; `{count}`, `{max}` | PD-1.3 |
| C-PD-9 | `paste.title.label` | B1 | field label | panel open | Job title | ≤ 2 words | PD-1.4 |
| C-PD-10 | `paste.company.label` | B1 | field label | panel open | Company | ≤ 2 words | PD-1.4 |
| C-PD-11 | `paste.names.help` | B1 | helper under the pair | panel open | Both are needed unless the link is a Greenhouse, Lever or Ashby job; Eve uses exactly what's typed and doesn't take them from the text | ≤ 22 words | PD-1.4 (OQ-1) |
| C-PD-12 | `paste.submit.withDescription` | B1 | send button | panel open | Sends the job for checking (not just a link). Pending label reuses "Checking…" | ≤ 3 words | PD-1.1 |
| C-PD-20 | `paste.error.nothing` | B1 link field | field error | panel open, link and description both blank | Paste a link or the job description | ≤ 9 words | PD-1.1 |
| C-PD-21 | `paste.error.descriptionShort` | B1 description | field error | under {min} after trimming (client or server) | Too short to check; paste the full description, at least {min} characters | ≤ 14 words; `{min}` | PD-1.3 "description too short" |
| C-PD-22 | `paste.error.descriptionLong` | B1 description | field error | over {max} (live, or server refusal) | Over the {max}-character limit; shorten it. Must not imply Eve will cut it | ≤ 14 words; `{max}` | PD-1.3 "over the limit", "too long" |
| C-PD-23 | `paste.error.titleMissing` | B1 Job title | field error | blank after cleaning, when required | Enter the job title | ≤ 6 words | PD-1.4 "missing Job title" |
| C-PD-24 | `paste.error.companyMissing` | B1 Company | field error | blank after cleaning, when required | Enter the company | ≤ 6 words | PD-1.4 "missing Company" |
| C-PD-25 | `paste.error.titleTooLong` | B1 Job title | field error | over 200 after cleaning (client mirror on send, or 422 `job_title_too_long`) | Job title is over the 200-character limit; shorten it. Must not imply Eve cuts it | ≤ 14 words | PD-1.4, I-2 |
| C-PD-25b | `paste.error.companyTooLong` | B1 Company | field error | over 200 after cleaning (client mirror, or 422 `company_too_long`) | As C-PD-25, for Company | ≤ 14 words | PD-1.4, I-2 |
| C-PD-27 | `paste.error.employerPageUnreadable` | B1 form-level alert | alert title | 422 `employer_page_unreadable`: Greenhouse/Lever/Ashby link + description, a name missing, lookup failed; nothing saved | Eve couldn't read the employer's page; enter Job title and Company to use your description | ≤ 20 words | PD-1.4, PD-5.1 (OQ-3, I-6) |
| C-PD-28 | `paste.error.stillChecking` | B1 form-level alert | alert title | 409 `posting_still_checking` | Eve is still checking the earlier description for this job; try again when it finishes. Nothing changed | ≤ 20 words | PD-5.2, PD-5.5 |
| C-PD-26 | `paste.error.failedVerb` | B5 toast | verb inside existing C-ERR-2 | description sent, network/5xx | Names the action that failed: checking the job (not "the link") | ≤ 4 words | — |
| C-PD-30 | `paste.result.created` | B1 result | status line | new pasted-description posting | Saved from your description; Eve is checking it | ≤ 10 words | PD-1.1, PD-2.1 |
| C-PD-31 | `paste.result.employerPage` | B1 result | status line | readable ATS link won (OQ-3) | Eve read the job from the employer's page and used that; your pasted description wasn't saved | ≤ 18 words | PD-5.1 |
| C-PD-32 | `paste.result.updated` | B1 result | status line | description attached or replaced on a known posting (OQ-4 a, b) | Your description was added to the Job Posting you already had; Eve is checking it again | ≤ 16 words | PD-5.2 |
| C-PD-33 | `paste.result.alreadyPasted` | B1 result | status line | `already_pasted` (description-only, same text, title and company) | You already have this Job Posting; nothing changed | ≤ 12 words | PD-5.4 (OQ-4 d) |
| C-PD-34 | `paste.result.hasApplication` | B1 result | status line | known link has an Application (OQ-4 c) | You already have an Application for this job; its description, documents and ATS score are unchanged | ≤ 18 words | PD-5.3 |
| C-PD-35 | `paste.result.viewApplication` | B1 result | link | with C-PD-34 | Go to that Application | ≤ 4 words | PD-5.3 |
| C-PD-36 | `paste.result.waitingCost` | B1 result | status line | saved during cost pause | Saved; Eve checks it when paid automation resumes on {date}, or sooner if the ceiling is raised. Consistent with C-LINK-10 | ≤ 22 words; `{date}` | PD-6.3 |
| C-PD-37 | `paste.result.waitingInvitee` | B1 result | status line | saved, checks not enabled for this Candidate | Saved; it is checked once the person who runs this Eve turns on checks. Consistent with `waitingNotice.textInvitee` | ≤ 20 words | PD-6.4 |
| C-PD-38 | `paste.result.lookupFailed` | B1 result | status line | ATS link lookup failed, description used | Eve couldn't read the employer's page, so it used your description; you'll apply to this one yourself | ≤ 18 words | PD-5.1 (OQ-3 fallback) |
| C-PD-40 | `posting.pasted.badge` | B2 header, B4 posting rows | badge | pasted-description posting | Its text was pasted by the Candidate | ≤ 2 words | PD-2.1, PD-2.5 (OQ-5) |
| C-PD-41 | `posting.pasted.textNote` | B2 Posting section | section description | pasted-description posting | You pasted this text; Eve didn't read the employer's page | ≤ 12 words | PD-2.1, PD-1.6 |
| C-PD-42 | `pasted.warning.title` | B2, B3 warning | alert title | posting skipped or excluded | Eve wouldn't apply to this job on its own. Covers both skipped and excluded | ≤ 8 words | PD-4.3 |
| C-PD-43 | `posting.pasted.warning.body` | B2 warning | alert body, last line | skipped or excluded, no Application | You can still prepare documents and apply yourself | ≤ 12 words | PD-4.3 (OQ-6) |
| C-PD-44 | `pasted.warning.rulesLead` | B2, B3 warning | lead-in to the violated-rule list | excluded (one or more violated rules) | Introduces the rules this job breaks; list items reuse existing rule labels | ≤ 5 words | PD-4.3 ("each violated rule") |
| C-PD-51 | `application.pasted.badge` | B3 header, B4 Applications and Documents | badge | Application from a pasted description | Made from a pasted description and manual only, in one label | ≤ 3 words | PD-4.4 |
| C-PD-60 | `application.manualOnly.title` | B3 notice | alert title | pasted-description Application | Eve never sends this one; you apply yourself | ≤ 8 words | PD-4.1, PD-4.4 |
| C-PD-61 | `application.manualOnly.body` | B3 notice | alert body | posting has a link | Download the resume and cover letter, then apply on the employer's site. It isn't queued or counted in the daily cap | ≤ 25 words | PD-4.1, PD-4.2 |
| C-PD-62 | `application.manualOnly.bodyNoLink` | B3 notice | alert body | description-only (no link) | As C-PD-61, but apply wherever you found the job | ≤ 25 words | PD-4.1 |
| C-PD-63 | `application.pasted.warning.body` | B3 warning | alert body, last line | posting skipped or excluded | The documents are here if you decide to apply anyway | ≤ 12 words | PD-4.3 |

Count: 40 new slots (r1 adds C-PD-25b, C-PD-27, C-PD-28, C-PD-33; C-PD-25 retargeted). The skipped warning body reuses the posting's existing skip reason line (`reasonLine`).

## Interaction patterns

**Which fields are required.** Description: optional; if non-blank after trimming it must be 200 to 30,000 (Gherkin I-1: whitespace-only counts as blank and is not sent). Job title and Company: the client requires them only when the description is non-blank and the link is blank. When a link is present, the client sends whatever was typed and the server decides (non-ATS link → missing-name refusals mapped to `C-PD-23`/`C-PD-24` on the right field). The client does not keep its own ATS host list. Fields stay visible in the panel either way; `C-PD-11` explains the rule.

**Client validation order on send**, errors shown together, focus on the first invalid field in DOM order (link, description, Job title, Company): (1) both blank → `C-PD-20` on link; (2) link non-blank and invalid → existing link error; (3) description length; (4) names: missing (description-only) and over 200 after cleaning (`C-PD-25`/`C-PD-25b`). Name inputs have no `maxLength`, so a long paste is never silently cut. Server refusals map to the same strings on the same fields; an unmapped refusal uses the existing generic inline refusal path.

**Over the limit.** As soon as the trimmed length exceeds 30,000: counter turns `--destructive` text, `C-PD-22` appears, textarea `aria-invalid`, send button `aria-disabled="true"` (stays focusable; activation does nothing; `aria-describedby` points to `C-PD-22`). Back under the limit, all three clear. Nothing is ever cut. Under 200 shows no error until send.

**Counter.** Not a live region (no announcement per keystroke). Visible text is `C-PD-6`; its accessible text is `C-PD-7`, read when the textarea is focused via `aria-describedby`. Crossing the limit is announced once by the error (`FieldError` alert).

**Loading.** On send: existing `ButtonSpinner` + "Checking…", `aria-busy`, all four fields `readOnly` (not disabled, so text stays selectable). Double-click guarded as today (`isPasting`).

**Success.** Clear link, description, Job title, Company; close the panel; focus the link field; show the result line (`role="status"`). For `add`, a description paste shows the result line instead of the `C-LINK-1` toast (one message, not two, as EPIC-0006 B7). Link-only pastes keep today's behaviour exactly. Editing any field clears the result line (existing `check` behaviour, now in both kinds when the panel is open).

**Has an Application (OQ-4 c) and already pasted (OQ-4 d).** Values stay; focus stays on send; result line announces.

**Form-level refusals.** See B1 "Form-level alert": `C-PD-27` moves focus to the first missing name; `C-PD-28` keeps focus on send. Both keep every value and the panel open.

**LinkedIn warning.** Shown only for a link-only paste (today's rule). Not shown when a non-blank description is present.

**Motion.** Panel open: height and opacity, 180ms `cubic-bezier(0.25, 1, 0.5, 1)` (DESIGN.md range); close on "Remove description" or success: 150ms. Result line uses the existing `FADE_IN`. Counter colour change: 150ms colour transition. All instant under reduced motion. Press feedback on buttons as per DESIGN.md.

**Real-time.** Posting detail keeps the existing Checking poll. Lists update via the existing query invalidation after paste.

**Destructive confirmations.** None. "Remove description" clears unsent text only; no confirm (low cost, the text came from the clipboard). Prepare documents for a skipped or excluded pasted job has no confirmation (OQ-6).

**Empty states.** No new empty states. A Pasted-only board still uses existing list empty states.

## Style decisions

**Per DESIGN.md.** Badges: outline variant, Geist 12.5px. Alerts: existing `Alert` variants. Textarea: existing `Textarea` primitive with `min-h-40` (8 rows), `max-h-[50vh]`, `overflow-y-auto`, `font-sans`, `whitespace-pre-wrap`. Counter: 12.5px muted, tabular figures. Icons: lucide (`ClipboardPaste`, `UserRound`, `TriangleAlert`, `CircleX`).

## Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Description textarea | 30,000 chars, no line breaks, one 5,000-char token | Shows `0 / 30,000` | 45,000 chars pasted | — | Grows to 50vh, then scrolls inside; `overflow-wrap:anywhere`; over-limit state, never truncated; paste of 45k does not freeze (count is `value.trim().length`, no per-char work) |
| Job title / Company inputs | 200 chars, emoji, RTL; 201+ refused (`C-PD-25`/`C-PD-25b`), never cut | Error only on send when required | — | — | Single-line input scrolls horizontally inside the field; no `maxLength`; server cleaning per `cleanPostingName` |
| Result line | Long status + badge + link | — | — | Posting without title | Wraps (`flex-wrap`), link stays on its own line at 375px if needed |
| Posting title (detail, lists) | 200-char typed title + 200-char company | — | — | — | Existing `overflow-wrap:anywhere`; breadcrumb truncates |
| Posting text (detail) | 30,000 chars, markup like `<script>` or `**bold**` | — | Thousands of lines | — | Plain text (`whitespace-pre-line`), literal characters (PD-1.7), clamped to 12 lines with "Show full posting" |
| Badge rows | Status + Manual + Pasted + Not checked | — | — | — | `flex-wrap`, max 2 lines at 375px; row stays ≤ 3 lines with the reason line |
| Warning rule list | All 7 rules violated | Excluded with zero violated rules (should not happen) → falls back to `reasonLine` | — | Rule with no label → existing fallback | Inline list wrapping, comma-separated at 375px or bullet list; never truncated |
| Applications table badge cell | Status + `C-PD-51` | — | — | — | Same 13.5rem no-wrap slot as Override; `C-PD-51` ≤ 3 words keeps it on one line |
| Manual-only notice | — | — | — | No link | `C-PD-62`, no employer link |
| Requisition ID (detail facts, Applications and Documents rows) | — | — | — | Synthetic `pasted:<id>` | Hidden for pasted postings and Applications; Application system hidden when `applyUrl` is null (detail fact and Job Postings list cell, r2) |

## Accessibility requirements

- **Toggle**: a `button` with `aria-expanded` and `aria-controls` → panel id. On open, focus moves to the textarea. "Remove description" returns focus to the toggle.
- **Labels**: every field has a visible label once the panel is open, including the link field (its existing sr-only label becomes visible with `C-PD-3`). Placeholders are never labels. The textarea's `aria-describedby` lists `C-PD-5`, the counter (`C-PD-7`) and the error when present. Job title and Company `aria-describedby` include `C-PD-11` and their errors. Required fields are not marked with `required` (the requirement depends on the link); errors carry the requirement.
- **Form-level alert**: `role="alert"`; the marked name fields reference it with `aria-describedby`; focus per B1.
- **Errors**: `FieldError` next to each field, `aria-invalid="true"`, announced; focus to the first invalid field on send. Over-limit error appears live without moving focus.
- **Send button**: `aria-disabled` (not `disabled`) when over the limit, so keyboard and screen-reader users can reach it and hear why.
- **Result line**: `role="status"`; contains a real link; linked to the first field via `aria-describedby` as today.
- **Badges**: icon `aria-hidden`, text always present; never colour-only.
- **Warning panels**: static `Alert` without `role="alert"` on page load (not an event); the rule list is a `ul` with an accessible lead (`C-PD-44`). "Prepare documents" gets `aria-describedby` → warning title id, so its consequence is read with the button.
- **Hiring row panel**: Escape still closes the panel (existing `closeOnEscape`); focus returns to the row's Check button as today.
- **Targets**: 40 to 44px on coarse pointers (toggle, Remove, send). Contrast per DESIGN.md tokens; destructive counter text uses `--destructive-text` (≥ 4.5:1).
- **Reduced motion**: panel and fades instant.

## Responsive behavior

- **375px (base)**: panel fields stack full width; send button full width; badges wrap; Posting detail action full width under the badge row (existing `w-full sm:w-auto`); Hiring row panel stacks the form above its Close button (existing).
- **≥640px (sm)**: Job title and Company in two columns; send button auto width; header action right-aligned.
- **≥768px (md)**: Applications and Documents switch to their existing tables; `C-PD-51` in the badge cell.
- **1280px**: form stays in its existing 576px column (`max-w-xl`); detail pages in the 1120px template with the existing 8/4 grid at xl.
- No new breakpoints or layout changes to the shell.

## Contract mapping (r1, api-contract.md v1.27.0)

| UI need | Contract field or code |
|---|---|
| Result line choice | `descriptionOutcome` + `waitingReason` (table in B1); `applicationId` for `C-PD-35` |
| Field errors | `job_description_too_short` → `C-PD-21`, `job_description_too_long` → `C-PD-22`, `job_title_required` → `C-PD-23`, `company_required` → `C-PD-24`, `job_title_too_long` → `C-PD-25`, `company_too_long` → `C-PD-25b`; route by `fieldErrors[].field` |
| Form-level alerts | `employer_page_unreadable` (with `fieldErrors` `required`) → `C-PD-27`; `posting_still_checking` → `C-PD-28` |
| Pasted mark, posting | `origin === "pasted_description"` → `C-PD-40`; `applyMode: "manual"` → existing Manual Application badge |
| Pasted mark, Application / Documents | `pastedDescription` → `C-PD-51` |
| Prepare documents | `pastedPrepareOffered` |
| No queue / sample actions | `manualOnly` |
| Hidden facts | Requisition ID when pasted; Application system (detail fact and Job Postings list cell) and employer link when `applyUrl`/`applicationUrl` is null |
| Answers used card hidden | `manualOnly` (r2) |
| Warning panel | `status`, `skipReason` + `reasonLine` (skipped); `eligibility.rules[]` with `result === "violated"` (excluded) |

## Open design questions

1. ~~Facts row on a description-only posting~~ Resolved in r1 by contract v1.27.0 (see Contract mapping).
2. **Gherkin PD-1.1 "the form shows the 30,000-character limit" with progressive disclosure**: the limit appears in the counter once the panel opens (`0 / 30,000`). QA should open the panel in that scenario. If the Gherkin author wants the limit visible while closed, that is a `BLOCKER[gherkin]`-level change to this disclosure, not assumed here.
3. **Existing Hiring help copy** (`C-HP-CHECK-HELP`, `C-HP-CHECK-HELP-SOLO`, `C-HP-LI-WARN`) tells the Candidate to paste the employer link, "not the LinkedIn post link". With a description option it may now under-sell the new path. Not changed in this spec (no new slot); the Copywriter may propose an edit as a revision for owner approval.

## TL;DR for downstream agents

- Surfaces: the one shared paste form (Home and Job Postings "Add a job link", Hiring "Check this job", Hiring row Check panel) gains a closed-by-default "Add the job description" panel: plain-text description with `{count} / 30,000` counter, Job title and Company, and a standalone send button. Closed, the form is exactly today's.
- Validation: inline field errors, focus to first invalid; 200 minimum on send; over 30,000 shows the error live and makes send `aria-disabled`; names over 200 refused (`C-PD-25`/`25b`); nothing is ever cut. Job title and Company are always visible in the panel (optional with a Greenhouse/Lever/Ashby link); client requires them only for description-only, the server decides for links. A form-level alert above send carries `C-PD-27` (employer page unreadable, focus to Job title, values kept) and `C-PD-28` (still checking). No LinkedIn warning when a description is present.
- Results are one `role="status"` line per contract `descriptionOutcome` (stored, stored_lookup_failed, attached/replaced, already_pasted `C-PD-33`, employer_page_used, unchanged_has_application with "Go to that Application"); `waitingReason` swaps in the cost-pause / invitee line.
- Marks: outline `ClipboardPaste` badges, "Pasted description" on postings (list and detail, with existing Manual Application) and a combined pasted/manual badge on Applications and Documents; never Override. Posting detail offers "Prepare documents" for any finished decision with no dialog (OQ-6); skipped/excluded show a warning panel naming the reason or each violated rule; Application detail adds a manual-only notice.
- 40 new copy slots (C-PD-1 to C-PD-63, incl. 25b, 27, 28, 33). Requisition ID hidden for pasted items; Application system and employer link hidden without a link. Open: Gherkin PD-1.1 limit visibility vs disclosure; possible Copywriter revision of existing Hiring help copy.
