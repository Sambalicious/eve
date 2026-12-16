# Design spec: Apply anyway, bounds and consent

EPIC-0001. Input: `prd-apply-anyway.md` (AA-1.1 to AA-7.6, decisions P1 to P3, owner decisions D1 to D8). Adjacent specs: `design-spec.r4.md` (copy catalogue, Interaction patterns), `DESIGN.md` (visual rules, which win). Scope: the posting detail action and its confirmation dialog, the Override badge and detail line, "no longer applies", Remove from queue, email marking, the amendment to `C-DOC-11`, and (r1) the amendment for dropped Applications returning to documents ready.

Slot IDs use the existing catalogue form `C-AA-n`, with the copy-deck key beside each. Gherkin scenario IDs are still being written in parallel, so slots cite PRD ACs; the Gherkin writer quotes the deck under the same keys.

**Revision r1 (repair wave 1, F-PRD-1).** PRD r1 settles D-1: `applies` is true for a visible ranked posting, and `notAppliesReason` says why it is false. The "no longer applies" alert now follows AA-4.5 r1, and its body varies by `notAppliesReason` (`C-AA-21`, new `C-AA-38`, `C-AA-39`). A second amendment covers `design-spec.r4.md:297` and `:339`: a dropped queued Application, fresh attempt or not, returns to documents ready under AA-2.5 (D8), and the detail page explains a drop with new info lines `C-AA-40` and `C-AA-41`. This also settles D-2. The blocker is closed.

**Revision r2 (repair wave 2, F-QG-4).** B7 adds the result line for approving an override sample: `C-AA-37` then `C-SAMPLE-10`, neutral, as implemented. No new copy slot.

## Amendment to design-spec.r4 (replaces "ranked only")

`design-spec.r4.md` lines 255, 549 and 1031 say "Prepare documents" (`C-DOC-11`) appears on a ranked posting only. Read them as:

- **r4:255 (F step 4)**: "A ranked posting's detail page shows 'Prepare documents' (`C-DOC-11`). A posting the Candidate may override (`prd-apply-anyway.md` AA-1.1, and AA-6 when an Application exists) shows 'Prepare documents anyway' (`C-AA-1`) instead, which opens the confirmation `C-AA-3` to `C-AA-8` before any request. Both create or mark the Application and open its detail page."
- **r4:549 (inventory, Job Posting detail)**: replace "'Prepare documents' (`C-DOC-11`) on a ranked posting (slice 4)" with "'Prepare documents' (`C-DOC-11`) on a ranked posting with no Application; 'Prepare documents anyway' (`C-AA-1`) on an overridable posting (`design-spec-apply-anyway.md` B1)".
- **r4:1031 (`C-DOC-11`)**: the row stays. Add `C-AA-1` and `C-AA-2` as the overridable-posting variant. No other posting status shows either button.

## Amendment to design-spec.r4 (dropped Applications return to documents ready, r1)

`prd-apply-anyway.md` AA-2.5 (owner decision D8, amends EPIC-0004 AC 5.8) says a queued automatic Application dropped because its posting is not submittable returns to documents ready. It is not "Not submitted". Its submission state is none, its queued day is cleared, and its documents, answers and override record are kept. This covers every such drop, override or not, first attempt or fresh attempt. Posting-not-submittable drops are: the posting closed, is hidden, or is no longer `ranked` with no applying override (including a re-check at claim time). A duplicate requisition (`C-SKIP-5`) and a same-company review (`C-BLOCK-6`) are not posting drops and are unchanged. Read these r4 lines as:

- **r4:297 (F6 step 4a.3)**: replace "If the posting closed, it ends 'Not submitted' with `C-SKIP-7`." with "If the posting closed, or is no longer submittable (hidden, or not `ranked` and not covered by an override that applies), the fresh attempt is dropped and returns to documents ready (`prd-apply-anyway.md` AA-2.5). Its badge reads 'Prepared for you' (`C-DOC-5`), `C-UNC-6` no longer shows, and the detail page shows the drop line (`design-spec-apply-anyway.md` B3a). It is not 'Not submitted'."
- **r4:339 (F9 step 1)**: replace "or a fresh attempt that ended as a duplicate or closed posting" with "or a fresh attempt that ended as a duplicate. A dropped Application (AA-2.5) is documents ready, so it shows under All with the 'Prepared for you' badge and in no other tab."
- **r4:231 (cap carry-over)** is about postings, not Applications, and stays as written. `C-SKIP-7` keeps its posting line and its email short form "posting closed". It is no longer an Application status line.

What the Application detail shows after a drop is specified in B3a.

## UX flows

**F1. Override a skipped or Industry-only excluded posting (AA-1, AA-2, AA-4.1, AA-4.2)**

Prerequisite: signed in; the posting is visible, its decision is overridable (AA-1.1), and any existing Application for the requisition has submission state none or `queued`, is not a sample and still has its details (AA-6.1).

1. The Candidate opens `/postings/:id`. The reason alert shows the posting's own reason line (for example `C-JC-SKIP-WEAK`, `C-SKIP-2`, `C-SKIP-4a`, or `C-SKIP-1` with rule "industry"). The header shows the outline button "Prepare documents anyway" (`C-AA-1`).
2. Pressing it opens the confirmation dialog (B2). No request is sent yet.
3. The dialog repeats the same reason line, says the Application may be sent automatically under the daily cap (`C-AA-5`), and says it won't be sent if the decision changes (`C-AA-6`). Initial focus is on Cancel.
4. Cancel, or Escape, closes the dialog. Nothing is sent. Focus returns to the button.
5. Confirm sends the create with the acknowledgement: the status, skip reason, skip detail and violated rule set the dialog rendered (AA-2.1). Confirm reads `C-AA-8` and both buttons keep focus but ignore presses.
6. Success: the dialog closes and the Application detail page opens with focus on its title (the existing page-load focus). The header shows the "Override" badge (`C-AA-15`) and the Override fact (`C-AA-16`, `C-AA-17`). This is the confirmation; no toast.
   - With an existing Application (AA-6), the same page opens. Documents and queue state are unchanged.
   - If the posting became `ranked` in the meantime, the API creates a normal Application (AA-2.1). The response's `override` is null; the detail page opens and shows the info toast `C-AA-14` so the missing badge is explained.

Failure paths (all from the open dialog):

7. `409` decision changed (AA-2.1, AA-4.2): the dialog closes, the posting refetches, and a persistent alert panel `C-AA-9` appears under the header. If the refreshed posting is still overridable, the button is back and a new dialog shows the new reason.
8. `409` not overridable (AA-1.3): the dialog closes, the posting refetches, panel `C-AA-10`. The button is gone after the refetch.
9. `409 posting_hidden` (AA-7.2): the dialog closes, the posting refetches (the existing hidden notice appears), panel with `api.error.posting_hidden` verbatim. Never `C-ERR-2`.
10. `409` existing-Application state (AA-6.3): the dialog closes, the posting refetches, panel `C-AA-11`.
11. `409` missing acknowledgement (a stale client): handled like step 7, with `C-AA-12`.
12. `409 application_not_eligible` (checking, waiting, not checked, evaluation failed): handled like step 8 with the existing message (`applicationCopy.notEligible`, contract table).
13. Network failure or 5xx: the dialog stays open. An inline destructive alert above the footer shows `C-ERR-2` with `{action}` = `C-AA-13`. Focus moves to Confirm, which retries.

**F2. See an override afterwards (AA-4.3 to AA-4.5, AA-4.7)**

1. Applications, Blocked Applications and Uncertain Submissions show the "Override" badge on that Application's row or card, after its status badge.
2. The Application detail header shows the badge and the Override fact: the overridden reason and the date chosen (`C-AA-17`; legacy `C-AA-18`).
3. The warning alert panel "no longer applies" sits directly under the header only when all AA-4.5 conditions hold: `override.applies` is false, the posting is not `ranked`, the submission state is none or `queued`, and details exist. Title `C-AA-20`; body by `notAppliesReason` (`decision_changed` → `C-AA-21`, `hidden` → `C-AA-38`, `legacy_no_decision` → `C-AA-39`); link `C-AA-22` to the posting.
4. In every other case there is no alert: `applies` true (including a posting that became `ranked`, which is submittable under AA-2.3), or a submission state past `queued` (claimed, submitting, confirmed, uncertain, blocked, manual, not submitted, declined), or details deleted. The badge and Override fact still show while details exist.
5. An Application with no override shows none of this.

**F2a. A queued Application is dropped (AA-2.4, AA-2.5, D8)**

1. A check (claim, pre-attempt or pre-click) finds the posting not submittable. The Application returns to documents ready. Nothing is sent.
2. Lists: the row's status badge becomes "Prepared for you" (`C-DOC-5`). An override keeps its Override badge. The row leaves the "Queued again" tab and joins no other tab than All.
3. Detail: badge "Prepared for you"; "Remove from queue" is gone; the queued status line (`C-QUEUE-1`, `C-CAP-3`, `C-LINK-8*` or `C-UNC-6`) is gone. Documents, answers and the Override fact stay.
4. Explanation, exactly one of these (B3a):
   - Override whose AA-4.5 alert shows: the alert alone. It already says it won't be sent automatically and why.
   - Any other dropped Application (no override, or an override that now applies, or one whose posting closed): the info line `C-AA-40` (posting closed) or `C-AA-41` (posting no longer submittable).
5. The daily summary keeps its existing dropped lines: `C-AA-35` for an override that no longer matched, the `C-SKIP-7` short form for a closed posting, and the existing contract reason for any other drop.

**F3. Remove from queue (AA-5)**

Prerequisite: submission state `queued` (Queued, Queued for tomorrow, Queued again, Queued until you resume) and details exist.

1. The Application detail header shows the outline button "Remove from queue" (`C-AA-23`).
2. Pressing it opens confirmation dialog B4 (decision below). Initial focus on Cancel.
3. Confirm reads `C-AA-28` while pending.
4. Success (200, including the idempotent repeat): the dialog closes, the submission refetches, the badge changes to "Prepared for you" (documents ready), the button disappears, focus moves to the page title, and the success toast `C-AA-29` shows once.
5. `409 application_state_conflict` (the claim got there first, or the state changed): the dialog closes, the submission refetches (the badge now shows Submitting, Confirmed or whatever is current), and the error toast `C-AA-30` shows.
6. Network failure: the dialog stays open with inline `C-ERR-2`, `{action}` = `C-AA-31`.
7. Works during the global pause and the cost pause; no extra copy (AA-5.4).

**Decision: Remove from queue gets a confirmation dialog.** The brief preferred no dialog because removal looks reversible. In the web app it is not: no web control queues a first-attempt Application (PRD Assumptions; Queue control is Future backlog), and an Uncertain fresh attempt cannot be re-queued once removed (AA-5.5). One mis-click would cost the Candidate an automatic submission with no way back in Eve. That is a consequential action, so per the role rule it gets a short dialog before and a toast after. The dialog is not destructive-styled because nothing is deleted. If Queue control ships, revisit and drop the dialog in favour of an undo toast.

## References

Mobbin searches run: "confirmation dialog explaining a warning before proceeding anyway", "scheduled item detail page with cancel scheduled send action", "table rows with a small secondary tag badge next to status".

| Screen | Reference | Adopt | Reject |
|---|---|---|---|
| B2 override dialog | [Klaviyo, Create object](https://mobbin.com/screens/80261f82-b672-4894-8f45-303b269ac93d) | Short title, the consequence in plain body text, neutral primary Confirm (not red) | Yellow banner inside the dialog: the reason line is the fact, not a warning |
| B2 override dialog | [Square, third-party provider](https://mobbin.com/screens/6fdee7d9-798f-4fb4-88ce-efa1ee40aca7) | Body states what happens next before Continue | Buttons in the header, a title over 6 words |
| B2 override dialog | [Meetup, Close group](https://mobbin.com/screens/70224f16-7c05-4ac9-b0eb-a64abf9d705b) | Listing each implication as its own line | Full-page flow and acknowledgement checkbox: too heavy for a reversible, cap-bound choice |
| B4 remove dialog | [Mintlify, Delete preview entry](https://mobbin.com/screens/6cb974b9-4eca-493a-b359-584f59c29a73) | Body says what is and isn't changed ("...will not be changed") | Destructive red Confirm: nothing is deleted |
| B3 detail, queued state | [Customer.io, scheduled broadcast](https://mobbin.com/screens/a9543e20-593d-44ed-b543-172185d22dc5) | "Cancel schedule" as a secondary outline action beside the scheduled state | Countdown timer; Send now |
| B3 detail, queued state | [Basecamp, scheduled draft](https://mobbin.com/screens/a1a8217b-6bb9-4f6b-857d-e17cbb5a0ee6) | The scheduled fact and its control sit together at the top of the record | Tinted banner as the container |
| Override badge in rows | [Browserbase, Sessions](https://mobbin.com/screens/f2788484-2372-4307-9621-8e7037c0c633), [Mercury, Tags](https://mobbin.com/screens/9fabf1f9-6703-4ef3-9f7e-f7f3e4f6cec7) | Quiet outline tag beside the status, same row height | Coloured pill that competes with the status |

## Screen blueprints

### B1. Job Posting detail (`/postings/:postingId`), header action

- **Goal**: decide whether to pursue a posting the rules turned down.
- **Primary action**: none new. "Prepare documents anyway" is outline (rule 1: one filled button per view; the override is a secondary, deliberate choice).
- **Show rule** (all must hold; backend-computed, see Contract dependency):
  1. Not hidden.
  2. `skipped` with reason `weak_core_match`, `uncovered_mandatory_prerequisite` or `no_core_responsibilities`; or `excluded` with violated rules exactly {industry} (AA-1.1).
  3. No Application for the requisition, or one with submission state none or `queued`, not a sample, details present (AA-6.1, AA-6.3).
- **Never shown**: `ranked` (shows `C-DOC-11` when no Application exists, AA-6.4); any other skip reason; excluded with any non-industry rule; `checking`, `waiting_to_be_checked`, `not_checked`, `evaluation_failed`; hidden. No placeholder, no disabled button, no explanation line: the reason alert already says why.
- **Reading order**: 1 title; 2 status badge, age, employer link; 3 `C-AA-1` (top right from sm, full width below); 4 facts `dl`; 5 refusal panel `C-AA-9` to `C-AA-12` (only after a refusal); 6 hidden notice (existing); 7 reason alert (existing, unchanged); 8 Eligibility, Match, Technologies, posting text.
- **Disclosure**: none.
- **Refusal panel**: `Alert` default variant, `TriangleAlert` icon in `text-warning-text`, title only, `role="alert"`. It stays until the next press of the button or navigation. It replaces the generic "Couldn't prepare" toast for every 409 on this action.

```
375px
┌───────────────────────────────────┐
│ Job Postings › Senior FE Engineer │
│ Senior Frontend Engineer, Acme    │  h1
│ [⊘ Skipped] 3 days ago  Employer ↗│
│ ┌───────────────────────────────┐ │
│ │ 🗎 Prepare documents anyway    │ │  outline, full width
│ └───────────────────────────────┘ │
│ System  Greenhouse   Req  R-123   │
│───────────────────────────────────│
│ ⚠ C-AA-9 (after a refusal only)   │
│ ⓘ Skipped: core Match 55% is      │  existing reason alert
│   below your 70%.                 │
│ Eligibility … Match …             │
└───────────────────────────────────┘
1280px: button sits top right of the header row, auto width (existing layout).
```

### B2. Override confirmation dialog

- **Goal**: confirm, knowingly, that this posting may be sent automatically despite the reason shown.
- **Primary action**: Confirm (`C-AA-7`), default (cobalt) variant, not destructive.
- **Component**: `ConfirmDialog` (`shared/ui/confirm-dialog.tsx`), with `keepFocusWhilePending` and `confirmRef`. Extension needed: a structured body. Add an optional `children` body rendered between header and footer and referenced by `aria-describedby`; `body` stays for plain-string dialogs. Title in the header only (see Open design question D-3 on the header divider).
- **Reading order**:
  1. Title `C-AA-3`.
  2. Lead-in `C-AA-4`, then the reason line exactly as the posting shows it, from the same data the request echoes: `C-JC-SKIP-WEAK` (fallback `C-SKIP-4`), `C-SKIP-2`, `C-SKIP-4a`, or `C-SKIP-1` with `{rule}` = industry. Rendered as a quoted fact: 14px Geist, 2px cobalt-tinted left rule (DESIGN.md quote style), wraps anywhere.
  3. `C-AA-5` (may be sent automatically, daily cap) with `CalendarClock` icon.
  4. `C-AA-6` (won't be sent if the decision changes) with `ShieldCheck` icon.
  5. Inline error (network only) above the footer.
  6. Footer: Cancel (existing "Cancel"), Confirm `C-AA-7`.
- **D-A18 variant (2026-12-02)**: when the override covers a `location` violation, B2 keeps the title/lead/quote layout but replaces `C-AA-3` with `C-AA-50` ("Prepare documents without sending?"), replaces steps 3 and 4 with the single `C-AA-51` line (`ShieldCheck`, "Nothing is queued, and nothing counts toward the daily cap"), and confirms with `C-AA-52` ("Prepare documents"). The action label stays `C-AA-1`. No `CalendarClock` line, because no submission check will accept the Application.
- **Disclosure**: none. Cap, pause and duplicate rules are not repeated here.
- **Snapshot rule**: the dialog renders from the posting query data at the moment it opens and keeps that snapshot until it closes, so the text shown and the acknowledgement sent cannot diverge if a background refetch lands while it is open.
- **Behaviour**: outside clicks don't close it; Escape = Cancel unless pending; while pending both buttons stay focusable with `aria-disabled` and presses are ignored.

```
375px (dialog inset 16px)          1280px: same content, max-width 28rem,
┌───────────────────────────────┐  centred; footer buttons right-aligned in a row.
│ C-AA-3                        │
│───────────────────────────────│
│ C-AA-4                        │
│ ┃ Skipped: core Match 55% is  │
│ ┃ below your 70%.             │
│ 🗓 C-AA-5                      │
│ 🛡 C-AA-6                      │
│ [✕ Couldn't … Try again.]     │  network error only
│───────────────────────────────│
│ [        C-AA-7 (Confirm)    ]│  footer stacks, Confirm on top
│ [        Cancel              ]│
└───────────────────────────────┘
```

### B3. Application detail (`/applications/:applicationId`), header additions

- **Goal**: know what state the Application is in and whether it carries an override.
- **Primary action**: unchanged (none for a queued or documents-ready Application). "Remove from queue" is outline.
- **Reading order** (new items in bold):
  1. Title, overflow menu (existing).
  2. Badge row: submission or application status badge, **Override badge `C-AA-15`**, profile version, created date, employer link.
  3. Facts `dl`: requisition ID, how sent, submitted, employment type, **Override fact (`C-AA-16` / `C-AA-17` or `C-AA-18`)**, expiry. The Override item spans 2 columns because the reason can be long.
  4. Unverified labels, status line (existing, for example `C-QUEUE-1`).
  5. **"Remove from queue" `C-AA-23`**, directly under the status line it acts on; only while state is `queued` and details exist.
  6. Declined reason (existing).
  7. **No-longer-applies alert** (`C-AA-20`, body `C-AA-21` / `C-AA-38` / `C-AA-39`, link `C-AA-22`) as the first block under the header, before Evidence. Show rule: AA-4.5 r1 (F2 step 3).
  8. **Drop line `C-AA-40` / `C-AA-41`** in the same position when the alert does not show (B3a). Never both.
  9. Evidence, documents, answers, Eligibility, Match, Outcomes (existing).
- **Minimal record view** (details deleted): no badge, no fact, no button. Override fields are cleared (AA-7.1).
- **Disclosure**: none.

```
375px
┌───────────────────────────────────┐
│ Senior Frontend Engineer, Acme  ⋯ │
│ [▤ Queued] [✍ Override]           │
│ Career Profile v3  Created 29 Oct │
│ Req R-123        How sent  Auto   │
│ Override (C-AA-16)                │
│ weak core Match, chosen 29 Oct    │  C-AA-17, spans 2 cols
│ Waiting in today's automatic …    │  C-QUEUE-1
│ ┌───────────────────────────────┐ │
│ │ ☰✕ Remove from queue          │ │  outline, full width
│ └───────────────────────────────┘ │
│───────────────────────────────────│
│ ⚠ C-AA-20                         │  AA-4.5 r1 show rule only
│   C-AA-21  Open the posting ›     │  body by notAppliesReason
│ Evidence / Documents …            │
└───────────────────────────────────┘
1280px: badge row and dl as today (4-column dl, Override item spans 2);
"Remove from queue" auto width, left-aligned under the status line.
```

### B3a. Application detail after a drop (AA-2.5, D8)

- **Goal**: know that the Application left the queue, that nothing was sent, and that its documents are kept.
- **State shown**: badge "Prepared for you" (`C-DOC-5`); Override badge and fact if recorded; no queued status line; no "Remove from queue"; documents and answers as for any documents-ready Application. The page does not show `C-SKIP-7` or "Not submitted".
- **Which explanation** (first that holds, at most one):
  1. AA-4.5 alert conditions hold → the no-longer-applies alert (F2 step 3). No drop line.
  2. The latest submission event is `queued_posting_dropped`, the submission state is still none, and details exist → the drop line: posting closed → `C-AA-40`; any other drop reason (hidden, not ranked and no applying override, re-check at claim) → `C-AA-41`.
  3. Otherwise nothing.
- **Clears**: the drop line goes once the Application is queued again (through an existing queue path), or the Candidate records an override on it (AA-6.1), or its details are deleted. It is not dismissible: it is the record of why the state changed, and the Candidate has no other place in the dashboard to see it.
- **Drop line component**: plain muted 14px text with `Info` icon (`aria-hidden`), same treatment as `C-PROFILE-23`. Not an `Alert` panel: nothing needs doing, and the Candidate may still apply on the employer site.
- **Fresh attempt**: the kept attempt number means the Uncertain one-fresh-attempt rule still holds (AA-5.5). The page does not offer "Mark not submitted" or any re-queue control.

```
375px
┌───────────────────────────────────┐
│ Senior Frontend Engineer, Acme  ⋯ │
│ [🗎 Prepared for you] [✍ Override] │  Override badge only if recorded
│ Req R-123        How sent  Auto   │
│───────────────────────────────────│
│ ⓘ C-AA-41 (29 Oct)                │  or C-AA-40, or the AA-4.5 alert
│ Evidence / Documents …            │
└───────────────────────────────────┘
```

### B4. Remove from queue dialog

- **Goal**: stop an automatic submission before it happens.
- **Primary action**: Confirm `C-AA-27`, default variant (not destructive).
- **Component**: `ConfirmDialog` with `body` string `C-AA-26`, `keepFocusWhilePending`, `finalFocus` → the page `h1` (the button is gone after success).
- **Reading order**: title `C-AA-25`; body `C-AA-26` (it won't be sent automatically; documents, answers and any override are kept; Eve has no button to queue it again); footer Cancel, Confirm.

### B5. Lists: Applications, Blocked Applications, Uncertain Submissions

- **Applications table (md and up)**: Status cell holds the status badge then the Override badge, `flex flex-wrap gap-1.5`. No new column.
- **Applications list (below md)**: the Override badge sits on the status badge's line, after it.
- **Blocked card**: header badge row, after the reason badge (and any existing badges).
- **Uncertain card**: header badge row, after `SubmissionStatusBadge` and `CaptchaAfterSubmitBadge`.
- Row height budget: badges share one line and wrap to a second only at 375px with three badges; the row still shows at most 3 text lines.
- The badge is the same in every list whether or not the override applies; the detail page carries the "no longer applies" state.

### B6. Emails (AA-4.6)

Emails are plain lines in both parts; the marker is text only, never colour or an icon, and is identical in the HTML and text parts.

- **E1 Confirmed (`renderConfirmed`)**: a fact line `C-AA-32` in the facts block, directly after the "Sent:" line. `{reason}` uses the email short forms (below).
- **E2 Blocked (`renderBlocked`)**: the same `C-AA-32` line, directly after the "Reason:" line and before any detail line.
- **E3 Daily summary (`renderDailySummary`)**: marker `C-AA-34` appended to the override Application's line under Submitted, Uncertain Submissions and Failures, and to the Skipped line of a posting that has an override Application. Position: at the end of the line, after its existing text. The separator is part of `C-AA-34`, so the Copywriter sets it.
- **Dropped override (AA-4.6)**: listed under Skipped with the reason short form `C-AA-35` instead of "posting closed" (`C-SKIP-7` short form).
- **Email reason short forms** for `{reason}`: weak core Match → `C-SKIP-4` short form; no core responsibilities → `C-SKIP-4a` short form; uncovered prerequisite → `C-AA-19` (names `{prerequisite}`); Industry-only exclusion → `C-SKIP-1` short form with `{rule}` = industry. The daily email keeps "weak core Match" (EPIC-0004 AC 5.9), so no percentages.
- Cost-pause, access-request and Needs-you count lines: unchanged (AA-4.6).

```
Text part, E1 facts (example shape, not copy)
Role: Senior Frontend Engineer
Company: Acme
Requisition ID: R-123
Submitted: 29 Oct 2026, 10:04 WAT
Confirmed by: Confirmation page
Sent: Automatically
<C-AA-32 with {reason}>
```

### B7. Activation Gate sample results (AA-3.2)

The sample review page shows a result after approval. A non-ranked posting other than `excluded` gets a new result `C-AA-36` with the existing count line `C-SAMPLE-10` under it, neutral tone, no link. `excluded` keeps `C-SAMPLE-3` / `C-SAMPLE-3a`. A refused make-sample (AA-3.1) shows the contract message `C-AA-37` verbatim wherever the web shows API messages. (r2) Approving a sample whose Application has an override (result `not_allowed`) shows `C-AA-37` as the result line with `C-SAMPLE-10` under it, neutral tone, no link (as implemented).

## Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| `PrepareDocumentsButton` (anyway variant) | Starts F1 | Outline, `FileText` icon, `C-AA-1`, accessible name `C-AA-2` | Opens B2 instead of sending; spinner only while the dialog's request runs |
| `OverrideConfirmDialog` (feature `prepare-application`) | Consent | `ConfirmDialog` + body children, reason quote, two statements | Snapshot of the decision at open |
| Refusal panel on posting detail | 409 outcomes | `Alert` default, `TriangleAlert`, `role="alert"` | One panel at a time; replaced on the next attempt |
| `OverrideBadge` (entity `application`) | Mark | `Badge variant="outline"`, `Signature` icon, `C-AA-15` | Reused in detail and three lists |
| Override fact (detail `dl`) | Explain the override | `C-AA-16`, `C-AA-17` / `C-AA-18`, `<time>` | Spans 2 columns |
| No-longer-applies alert | Tell the override is inactive | `Alert` default, `TriangleAlert` in warning text, title `C-AA-20`, body `C-AA-21` / `C-AA-38` / `C-AA-39` by `notAppliesReason`, link `C-AA-22` | AA-4.5 r1 show rule. Static, `role` none (read in order, not announced on load) |
| Drop line (B3a) | Say why a queued Application left the queue | Muted 14px text, `Info` icon, `C-AA-40` / `C-AA-41`, `<time>` | Only when the alert doesn't show; never both |
| `RemoveFromQueueButton` (new feature `remove-from-queue`) | Starts F3 | Outline, `ListX` icon, `C-AA-23`, name `C-AA-24` | Only while `queued` and details exist |
| Remove dialog | Confirm F3 | `ConfirmDialog`, `C-AA-25` to `C-AA-28` | Not destructive |
| Email fact line and marker | Mark in E1, E2, E3 | `C-AA-32`, `C-AA-34`, `C-AA-35` | HTML and text identical |
| Sample result | AA-3.2 | `C-AA-36` + `C-SAMPLE-10`; override sample (r2): `C-AA-37` + `C-SAMPLE-10` | Neutral |

## Feedback matrix

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Press "Prepare documents anyway" | Confirmation dialog | neutral | — | — | `C-AA-3` to `C-AA-7` | Cancel or Confirm |
| Cancel / Escape | Dialog closes | — | — | — | — | Focus back to the button |
| Confirm pending | Button label + `aria-busy` | neutral | outline | `ButtonSpinner` | `C-AA-8` | — |
| Override recorded (new or existing Application) | Navigation to detail; badge + Override fact | neutral | outline | `Signature` | `C-AA-15`, `C-AA-17` | — |
| Posting became ranked before confirm | Toast after navigation | info | — | info | `C-AA-14` | — |
| 409 decision changed | Alert panel on posting, posting refetched | warning | strong | `TriangleAlert` | `C-AA-9` | Review the new reason; button returns if still overridable |
| 409 not overridable | Alert panel, refetch | warning | strong | `TriangleAlert` | `C-AA-10` | None in Eve; button removed |
| 409 posting_hidden | Alert panel, refetch, hidden notice shows | warning | strong | `TriangleAlert` | `api.error.posting_hidden` | Hidden notice's own link when it has one |
| 409 existing-Application state | Alert panel, refetch | warning | strong | `TriangleAlert` | `C-AA-11` | Open the Application from the list |
| 409 missing acknowledgement | Alert panel, refetch | warning | strong | `TriangleAlert` | `C-AA-12` | Press the button again |
| 409 application_not_eligible | Alert panel, refetch | warning | strong | `TriangleAlert` | existing contract message | Wait for the check |
| Network / 5xx on create | Inline alert in dialog | destructive | strong | `CircleX` | `C-ERR-2` + `C-AA-13` | Confirm again (focus moved there) |
| Override no longer applies (AA-4.5 r1 conditions) | Static alert panel on detail | warning | strong | `TriangleAlert` | `C-AA-20`, `C-AA-21` / `C-AA-38` / `C-AA-39`, `C-AA-22` | "Open the posting" link |
| Queued Application dropped, alert not shown | Static info line on detail; badge "Prepared for you" | neutral | plain | `Info` | `C-AA-40` / `C-AA-41`, `C-DOC-5` | None needed; documents kept |
| Press "Remove from queue" | Confirmation dialog | neutral | — | — | `C-AA-25` to `C-AA-27` | Cancel or Confirm |
| Remove pending | Button label + `aria-busy` | neutral | outline | `ButtonSpinner` | `C-AA-28` | — |
| Removed (200, also on repeat) | Toast once; badge changes | success | — | success | `C-AA-29` | — |
| 409 application_state_conflict on remove | Toast (error), dialog closes, submission refetched | destructive | — | error | `C-AA-30` | The new status badge shows what happened |
| Network / 5xx on remove | Inline alert in dialog | destructive | strong | `CircleX` | `C-ERR-2` + `C-AA-31` | Confirm again |
| Override Application confirmed / blocked | Email fact line | — | — | — | `C-AA-32` | — |
| Override in daily summary | Line marker | — | — | — | `C-AA-34` | — |
| Override dropped at a check | Returns to documents ready; daily summary Skipped line; detail alert when AA-4.5 holds, else drop line | warning | — | — | `C-AA-35`, `C-AA-20`, `C-AA-41` | Decide again from the posting |
| Non-override queued Application dropped (incl. fresh attempt) | Returns to documents ready; daily summary line; detail drop line | neutral | plain | `Info` | `C-SKIP-7` short form (email), `C-AA-40` / `C-AA-41` | — |
| Sample approval on non-ranked, non-excluded posting | Sample result line | neutral | plain | — | `C-AA-36`, `C-SAMPLE-10` | — |
| Make-sample refused (override or non-ranked) | API message | warning | — | — | `C-AA-37` | — |
| Sample approval on an override sample (r2) | Sample result line | neutral | plain | — | `C-AA-37`, `C-SAMPLE-10` | — |

## Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Override (badge) | outline | neutral (`Badge variant="outline"`) | `Signature` | A settled fact the Candidate chose; it must be seen but needs no action. Neutral keeps it from competing with the submission status, which carries the urgency |
| Override no longer applies (alert) | strong | warning | `TriangleAlert` | The Candidate must act (decide again) for this Application to be sent automatically |
| Refusal on "anyway" (panel) | strong | warning | `TriangleAlert` | The page was stale; the Candidate must re-read the posting before acting |
| Removed from queue | — (toast) | success | success | Low-risk acknowledgement; the new badge shows the result |
| Dropped from queue (drop line) | plain | neutral | `Info` | A record of what happened; nothing to do, nothing was lost, so no warning tone |

Existing statuses (Queued, Queued for tomorrow, Queued again, Prepared for you) keep their r4 tones.

## Copy slots

The Copywriter fills every row in the copy deck under the same key. Budgets are maximums. "Reuse" means the string already exists; the deck keeps it under the named key.

| ID | Deck key | Screen/Component | Situation | Condition | Intent (what the string must convey) | Budget | Variables | PRD |
|---|---|---|---|---|---|---|---|---|
| C-AA-1 | `posting.anyway.button` | B1 header | button label | show rule met | Same action as `C-DOC-11`, despite the reason. Existing code string `applicationCopy.prepareAnyway` is a candidate | ≤ 4 words | — | AA-1.1, AA-6.1 |
| C-AA-2 | `posting.anyway.button.name` | B1 | accessible name | role and company known | `C-AA-1` plus role and company. Existing `prepareAnywayFor` is a candidate | ≤ 12 words + vars | `{role}`, `{company}` | AA-4.1 |
| C-AA-3 | `posting.anyway.dialog.title` | B2 | dialog title | always | Names the choice: applying although the rules turned it down. Must not say "excluded" or "skipped" only (covers both) | ≤ 6 words | — | AA-4.1 |
| C-AA-4 | `posting.anyway.dialog.reasonLead` | B2 | lead-in above the reason quote | always | Introduces the reason that the Candidate is overriding; the quote that follows reuses the posting's reason line (`C-JC-SKIP-WEAK` / `C-SKIP-4`, `C-SKIP-2`, `C-SKIP-4a`, `C-SKIP-1` with industry) | ≤ 6 words | — | AA-4.1 |
| C-AA-5 | `posting.anyway.dialog.autoSend` | B2 | statement | always | The Application may be sent automatically, counted in the daily cap like any other | ≤ 18 words | `{cap}` optional (5) | AA-4.1 |
| C-AA-6 | `posting.anyway.dialog.bound` | B2 | statement | always | It won't be sent if the posting's decision changes; covers only this reason. May say the Candidate can decide again from the posting | ≤ 20 words | — | AA-4.1, AA-2.3 |
| C-AA-7 | `posting.anyway.dialog.confirm` | B2 | confirm button | always | Commits the override and prepares the Application. Verb-first | ≤ 4 words | — | AA-4.1 |
| C-AA-8 | `posting.anyway.dialog.pending` | B2 | confirm while pending | request in flight | "{Verb}ing…" pattern of `C-AA-7` | ≤ 2 words | — | AA-4.2 |
| C-AA-9 | `api.error.override_decision_changed` | B1 refusal panel; contract message | 409 decision changed | after Confirm | The posting's decision changed since the dialog opened; nothing was created; review it again. Contract uses it byte for byte | ≤ 22 words | — | AA-2.1, AA-4.2 |
| C-AA-10 | `api.error.override_not_allowed` | B1 refusal panel; contract message | 409 non-overridable | after Confirm | This rule can't be overridden; nothing was created. Must differ from the "still being checked" message | ≤ 20 words | — | AA-1.3 |
| C-AA-11 | `api.error.override_application_state` | B1 refusal panel; contract message | 409 existing Application in another state | after Confirm | An Application for this requisition is already past the point where an override can be recorded; nothing changed | ≤ 22 words | — | AA-6.3 |
| C-AA-12 | `api.error.override_acknowledgement_missing` | B1 refusal panel; contract message | 409 no acknowledgement | stale client | Confirmation is needed first; reload and try again | ≤ 16 words | — | AA-2.1 |
| C-AA-13 | `posting.anyway.actionPhrase` | `C-ERR-2` `{action}` | network failure | create failed | Action phrase for "Couldn't {action}." Existing phrase "prepare the Application" is a candidate | ≤ 4 words | — | — |
| C-AA-14 | `application.override.becameRanked` | toast on detail | info | confirmed, response `override` null | The posting is now ranked, so it was prepared normally and no override was recorded | ≤ 18 words | — | AA-2.1, AA-1.6 |
| C-AA-15 | `application.override.badge` | Badge: detail + three lists | badge text | override recorded | Marks the Application as a Candidate override. PRD fixes the word "Override" | 1 word | — | AA-4.4 |
| C-AA-16 | `application.override.label` | B3 `dt` | fact label | override recorded | Names the fact | ≤ 3 words | — | AA-4.4 |
| C-AA-17 | `application.override.value` | B3 `dd` | fact value | override with a stored decision | The overridden reason (dashboard short form, `C-AA-19` for a prerequisite) and the WAT date chosen | ≤ 14 words + vars | `{reason}`, `{date}` | AA-4.4 |
| C-AA-18 | `application.override.legacyValue` | B3 `dd` | fact value | legacy override, no stored decision | Chosen on `{date}`; the reason wasn't recorded | ≤ 12 words | `{date}` | AA-2.7 |
| C-AA-19 | `override.reason.uncovered` | `{reason}` in B3, E1, E2 | reason phrase | skip reason `uncovered_mandatory_prerequisite` | `C-SKIP-2` short form naming the prerequisite. Other reasons reuse `C-SKIP-4`, `C-SKIP-4a`, `C-SKIP-1` (industry) short forms | ≤ 6 words + var | `{prerequisite}` | AA-4.4, AA-4.6 |
| C-AA-20 | `application.override.inactive.title` | B3 alert | alert title | AA-4.5 r1: `applies` false, posting not `ranked`, state none or `queued`, details exist | The override no longer applies | ≤ 8 words | — | AA-4.5 |
| C-AA-21 | `application.override.inactive.body` | B3 alert | alert body | as above and `notAppliesReason` = `decision_changed` | The posting's decision changed since the Candidate chose, so it won't be sent automatically; decide again from the posting | ≤ 22 words | — | AA-4.3, AA-4.5 |
| C-AA-22 | `application.override.inactive.link` | B3 alert | link to `/postings/:id` | as above, any reason | Opens the posting to decide again | ≤ 4 words | — | AA-4.5, AA-6.1 |
| C-AA-23 | `application.queue.remove.button` | B3 | button label | state `queued`, details exist | Take it out of the automatic queue | ≤ 4 words | — | AA-5.1 |
| C-AA-24 | `application.queue.remove.name` | B3 | accessible name | role and company known | `C-AA-23` with role and company | ≤ 12 words + vars | `{role}`, `{company}` | AA-5.1 |
| C-AA-25 | `application.queue.remove.dialog.title` | B4 | dialog title | always | Asks to remove it from the queue | ≤ 6 words | — | AA-5 |
| C-AA-26 | `application.queue.remove.dialog.body` | B4 | dialog body | always | It won't be sent automatically; documents, answers and any override are kept; Eve has no button to queue it again (the Candidate can still apply on the employer site) | ≤ 30 words (over 25: the PRD requires both "kept" and the one-way fact, which is why the dialog exists) | — | AA-5.2, AA-5.5 |
| C-AA-27 | `application.queue.remove.dialog.confirm` | B4 | confirm button | always | Same verb as `C-AA-23` | ≤ 4 words | — | AA-5 |
| C-AA-28 | `application.queue.remove.dialog.pending` | B4 | confirm while pending | request in flight | "{Verb}ing…" pattern | ≤ 2 words | — | AA-5 |
| C-AA-29 | `application.queue.remove.success` | toast | success | 200 | Removed from the queue; nothing was sent, documents kept | ≤ 12 words | — | AA-5.2 |
| C-AA-30 | `application.queue.remove.conflict` | toast (error) | 409 `application_state_conflict` | claim won or state changed | Too late to remove: it already left the queue (for example it's being submitted); the status shows where it is | ≤ 18 words | — | AA-5.3 |
| C-AA-31 | `application.queue.remove.actionPhrase` | `C-ERR-2` `{action}` | network failure | remove failed | Action phrase, e.g. "remove it from the queue" | ≤ 5 words | — | — |
| C-AA-32 | `email.override.fact` | E1 and E2 facts, HTML and text | fact line | Application has a stored override decision | "Override" label plus the overridden reason (email short form) | ≤ 10 words + var | `{reason}` | AA-4.6 |
| C-AA-33 | — | — | — | — | Reserved: not needed. E1 and E2 can't be sent for a legacy override (it never applies, AA-2.7) | — | — | — |
| C-AA-34 | `email.summary.overrideMarker` | E3 lines (Submitted, Uncertain, Failures, Skipped) | marker appended to a line | line's Application has an override recorded | Marks the line as an override, including its separator from the existing text. Text only | ≤ 3 words | — | AA-4.6 |
| C-AA-35 | `email.summary.skip.overrideDropped` | E3 Skipped reason | short form | queued override dropped at a check | The posting no longer matches the override; must not say "posting closed" | ≤ 8 words | — | AA-4.6, AA-2.4 |
| C-AA-36 | `sample.result.notRanked` | Sample review result | result line | approve on a non-ranked, non-excluded posting | Not submitted because the posting isn't ranked any more; nothing was sent. `C-SAMPLE-10` follows | ≤ 18 words | — | AA-3.2 |
| C-AA-37 | `api.error.sample_not_allowed` | API message | 409 on make sample | override recorded or posting not ranked | An override, or a posting that isn't ranked, can't be an Activation Gate sample; nothing changed | ≤ 22 words | — | AA-3.1 |
| C-AA-38 | `application.override.inactive.body.hidden` | B3 alert | alert body | AA-4.5 r1 conditions and `notAppliesReason` = `hidden` | The posting is now hidden, so the override doesn't cover it and it won't be sent automatically. Must not promise the Candidate can decide again unless the posting becomes visible (the button won't show on a hidden posting, AA-1.2); the link `C-AA-22` still opens the posting | ≤ 22 words | — | AA-4.3, AA-4.5 |
| C-AA-39 | `application.override.inactive.body.legacy` | B3 alert | alert body | AA-4.5 r1 conditions and `notAppliesReason` = `legacy_no_decision` | This override was made before reasons were recorded, so it no longer applies and won't be sent automatically; decide again from the posting to confirm the current reason | ≤ 24 words | — | AA-2.7, AA-4.5 |
| C-AA-40 | `application.dropped.closed` | B3a drop line | info line | latest event `queued_posting_dropped`, reason posting closed, state none, AA-4.5 alert not shown | Left the automatic queue on `{date}` because the posting closed; nothing was sent; documents are kept. Distinct from `C-SKIP-7` (not "Not submitted") | ≤ 18 words + var | `{date}` (WAT) | AA-2.5 |
| C-AA-41 | `application.dropped.notSubmittable` | B3a drop line | info line | latest event `queued_posting_dropped`, any other reason (hidden, not ranked, re-check at claim, override no longer matching while the alert doesn't show), state none, AA-4.5 alert not shown | Left the automatic queue on `{date}` because the posting no longer qualifies for automatic sending (covers hidden, re-checked and re-decided); nothing was sent; documents are kept. Must not name ranking internals or say it can be re-queued | ≤ 20 words + var | `{date}` (WAT) | AA-2.5 |

Reused unchanged: `C-DOC-11` (ranked button), `C-SKIP-1`, `C-SKIP-2`, `C-SKIP-4`, `C-SKIP-4a`, `C-JC-SKIP-WEAK` (reason quote in B2), `C-SKIP-7` (posting line on Job Postings and the email short form "posting closed" for non-override drops; no longer an Application status line, see the r1 amendment), `C-DOC-5` ("Prepared for you" after a drop), `C-UNC-6` (removed from a dropped fresh attempt), `C-SAMPLE-3`, `C-SAMPLE-3a`, `C-SAMPLE-10`, `C-ERR-2`, `C-QUEUE-1` and the other queued badges, `api.error.posting_hidden`, the `application_not_eligible` contract message, and "Cancel".

## Interaction patterns

- **Loading**: no skeletons added. Buttons show `ButtonSpinner` and the pending label. The posting refetch after a refusal keeps the page in place (no skeleton flash); the refusal panel renders immediately and the button updates when the refetch lands.
- **Empty**: none added.
- **Motion**: dialogs use the existing AlertDialog enter/exit. Badges and alerts appear without animation (they are state, not events). Press feedback per DESIGN.md. Nothing new moves.
- **Real-time**: the Application detail already polls the submission. If a check drops a queued Application while the page is open, the next poll changes the badge to "Prepared for you", removes "Remove from queue" and the queued line, and shows the no-longer-applies alert or the drop line (B3a). Neither is announced (static content). If focus was on "Remove from queue" when it disappears, focus moves to the page `h1`.
- **Confirmations**: B2 and B4 per above. Neither uses the destructive variant.

## Style decisions

**Per DESIGN.md.** Reuses `Badge` (`outline`), `Alert` (`default`, `destructive`), `ConfirmDialog`, `Button` (`outline`), Sonner toasts through `shared/ui/toast.tsx`, lucide icons (`Signature`, `ListX`, `TriangleAlert`, `CalendarClock`, `ShieldCheck`, `FileText`). No new tokens.

## Worst-case data

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| B2 reason quote | 200-char prerequisite name | — | — | weak Match without coverage numbers | Wraps anywhere; the dialog body scrolls inside max-height `80dvh`, footer stays visible. Missing numbers fall back to `C-SKIP-4` |
| Accessible names `C-AA-2`, `C-AA-24` | 120-char role and company | role or company null | — | — | Without both, no aria-label (button text alone), as today |
| Override fact | 200-char prerequisite | legacy (all null) | — | date missing (never: contract requires it) | Spans 2 columns, wraps anywhere; legacy uses `C-AA-18` |
| Badge row (detail, cards) | — | — | three badges at 375px | — | `flex-wrap`, second line at most |
| Applications table Status cell | — | — | — | override null | No badge, no gap |
| Refusal panel | 2-line message at 375px | — | repeated refusals | API message missing | Replaced, never stacked. Missing message falls back to the slot's deck text |
| E3 lines | long role and company | — | many override lines | — | Marker appended to each; no wrapping control in email |
| No-longer-applies alert | — | — | — | `notAppliesReason` null while `applies` false (contract violation) | Body falls back to `C-AA-21` |
| Drop line | — | — | dropped several times | drop event time missing | Shows the latest drop only; without a time, `{date}` is omitted by the deck's no-date form (Copywriter supplies one) |

## Accessibility requirements

- **B2 / B4**: `role="alertdialog"` (AlertDialog), `aria-labelledby` the title, `aria-describedby` the body (B2: the children body including the reason quote and both statements). Initial focus Cancel. Tab cycles inside. Escape = Cancel when not pending. While pending, buttons keep focus with `aria-disabled="true"`, Confirm has `aria-busy="true"`. On network error the inline alert has `role="alert"` and focus moves to Confirm.
- **Focus on close**: Cancel → back to the opening button. B2 success → detail `h1` (existing). B2 409 → the refusal panel is announced (`role="alert"`) and focus goes to the posting `h1`, since the button may have gone. B4 success or 409 → page `h1` via `finalFocus`.
- **Toasts**: polite region (existing Toaster); `C-AA-30` error toast persists until closed only if it carries an action; it doesn't, so standard error duration.
- **Badge**: plain text "Override" in the reading order; icon `aria-hidden`. Not focusable, no tooltip.
- **No-longer-applies alert**: no live role (static on load); title and body read in order; the link has visible text `C-AA-22`.
- **Drop line**: plain text in reading order, icon `aria-hidden`, date in `<time datetime>`. No live role.
- **Keyboard**: both new buttons are native buttons in DOM order (B1: after the badge row; B3: after the status line).
- **Targets**: 40 to 44px on coarse pointers (existing Button sizing).
- **Contrast**: outline badge uses `muted-foreground` on the page ground, which meets 4.5:1 per DESIGN.md tokens; warning icon colour is decorative, text stays foreground.
- **Reduced motion**: nothing new animates.

## Responsive behavior

- **375px**: "Prepare documents anyway" and "Remove from queue" are full width under their header rows. Dialogs inset 16px, footer buttons stacked full width with Confirm on top (existing `flex-col-reverse`). Badge rows wrap. Applications uses the existing card list with the Override badge on the status line.
- **768px (md)**: Applications switches to the table; Override badge in the Status cell.
- **1280px**: posting button top right of the header (existing); Remove button auto width, left-aligned; dialogs max-width 28rem centred; Override fact spans 2 of 4 `dl` columns.

## Contract dependency (for Backend, not a PRD gap)

The posting detail must not decide overridability on the client (AA-1.4), and it cannot see the existing Application's state (AA-6.3). `JobPostingDetail` needs a server-computed field telling the UI whether to show `C-AA-1` and, when shown, the decision snapshot to echo (status, skip reason, skip detail, violated rules). The UI renders the dialog's reason line from that same snapshot. Backend names the field and the four new error codes behind `C-AA-9` to `C-AA-12` and `C-AA-37`, using the deck text byte for byte. `ApplicationSummary` and `Submission` carry `override` (AA-4.3) with `applies` and `notAppliesReason`, and the Blocked and Uncertain row payloads must include it. The Application detail also needs the posting's current status (to apply the "not `ranked`" condition of AA-4.5) and the latest drop: time and reason (closed or other) from the `queued_posting_dropped` event, so B3a can choose `C-AA-40` or `C-AA-41`. Without the drop fields, the detail shows no drop line (the badge still shows "Prepared for you").

## Open design questions

- **D-1 (PRD) — Settled by PRD r1 (F-PRD-1).** AA-4.3 now makes `applies` true for a visible ranked posting and adds `notAppliesReason`; AA-4.5 shows the alert only when `applies` is false, the posting is not `ranked`, the submission state is none or `queued`, and details exist. This spec follows it (F2, B3, `C-AA-20` to `C-AA-22`, `C-AA-38`, `C-AA-39`).
- **D-2 — Settled in r1.** A dropped Application shows the non-dismissible info line `C-AA-40` / `C-AA-41` on its detail page when the AA-4.5 alert does not show (B3a). Not dismissible, because it is the only dashboard record of why the state changed.
- **D-3 (DESIGN.md vs role rule)**: the shared `AlertDialog` puts title and description in one header with no divider and no close control, used by ten existing dialogs. B2 adds a body region below the header; B4 keeps the shared layout. Changing every confirmation's header is out of scope.
- **D-4**: the Documents table also lists Applications but is not in AA-4.4's list. This spec leaves it unmarked. Adding the badge there is cheap if the owner wants it.

## Blockers

None. The r0 BLOCKER[product-manager] on `applies` versus ranked and already-sent Applications is resolved by PRD r1 (F-PRD-1).

## TL;DR for downstream agents

- Posting detail shows outline "Prepare documents anyway" (`C-AA-1`) only for a visible weak-Match skip or Industry-only exclusion whose requisition has no Application or one that is unsent, non-sample and has details; it is server-decided and never shown disabled. It opens a `ConfirmDialog` that quotes the posting's own reason line and states automatic send under the cap and the drop-on-change rule; every 409 closes the dialog, refetches and shows a warning panel (`posting_hidden` included); network errors stay in the dialog.
- "Override" is an outline neutral badge with `Signature`, after the status badge on the detail header and on Applications, Blocked and Uncertain rows; the detail adds an Override fact (reason and date) and a warning panel only under AA-4.5 r1 (`applies` false, posting not ranked, state none or `queued`, details exist), its body chosen by `notAppliesReason` (`C-AA-21`, `C-AA-38`, `C-AA-39`).
- A dropped queued Application (any, including a fresh attempt, AA-2.5/D8) returns to "Prepared for you", never "Not submitted" with `C-SKIP-7`; this amends `design-spec.r4.md:297` and `:339`. Its detail shows the AA-4.5 alert when that applies, otherwise the info line `C-AA-40` (closed) or `C-AA-41` (other), from the latest `queued_posting_dropped` event.
- Remove from queue is an outline button under the queued status line, behind a short non-destructive confirmation, because no web control can queue the Application again; success toast, 409 toast, badge refresh.
- Emails: `C-AA-32` fact line in Confirmed and Blocked, `C-AA-34` marker in daily-summary lines, `C-AA-35` dropped reason; text-only, same in HTML and text.
- Copy slots `C-AA-1` to `C-AA-41` (C-AA-33 reserved). No blockers. Contract must add a server-computed "override offered" field with the decision snapshot, and expose on the Application detail the posting's current status and the latest drop time and reason.
