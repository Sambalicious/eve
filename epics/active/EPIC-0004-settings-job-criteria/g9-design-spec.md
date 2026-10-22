# g9 Design and copy spec: criteria note on a sample under review

Run g9, branch `feat/sample-review-criteria-status`, base `origin/main` eb6fe90. Roles: Product Designer (spec mode) and Copywriter. Docs only. Author evidence, not independent review.

## Decision being designed

User decision O6 (`.runs/epic-0004/DECISIONS.md`, answers 2026-10-22T16:40Z): AC 5.8 stands. A Job criteria save that moves the posting of an Activation Gate sample already awaiting review out of Ranked does not stop approval, the worker's sample submission, or manual "make sample". Nothing is refused. The review UI warns that the posting no longer meets the job criteria and shows its skip reason.

## What exists today (read on eb6fe90)

| Surface | File | Relevant fact |
|---|---|---|
| Sample review page `/activation/:applicationId` | `apps/web/src/pages/sample-review/ui/sample-review-page.tsx` | Already loads the posting with `jobPostingQueryOptions(app.jobPostingId)` (`GET /v1/job-postings/{id}`). Renders, in order: header, outcome alert, stalled line, `MissingAnswerWarning` (C-SAMPLE-8), `SampleActionBar`, panels. Shows nothing about the posting's current status. |
| Missing answer warning | `features/review-sample/ui/missing-answer-warning.tsx` | `Alert role="note"`, warning tone, `CircleAlert`. The precedent for a note above the action bar. |
| Activation Gate list | `pages/activation/ui/sample-list.tsx` | Row data is `SampleRow` (`GET /v1/samples?state=…`). Approval is not possible from the list; each row links to the review page. |
| "Prepare samples" | `features/review-sample/ui/prepare-samples-button.tsx` → `POST /v1/samples/prepare` | Picks only `status = 'ranked'` postings, under the criteria share lock (g6). It can never create a sample on a skipped posting, so it needs no note. |
| Manual "make sample" | `POST /v1/applications/{id}/sample` (`sampleRequestPath`) | Exists in the contract and api (`submission-state.service.ts` `makeSample`, no ranked check). **No web entry calls it** (grep of `apps/web/src` for `sampleRequestPath` and `/sample` finds none). There is no "make sample" UI to warn on. |
| Skip lines | `entities/job-posting/model/copy.ts` `skipLine()` | C-JC-SKIP-WEAK `Skipped: core Match {p}% is below your {t}%.`, fallback C-SKIP-4 `Skipped: core Match isn't strong enough.`, C-JC-SKIP-TECH `Skipped: doesn't mention your frameworks or technologies.` |
| Freshness | `features/edit-job-criteria/model/use-save-job-criteria.ts:52` | A criteria save invalidates `["job-postings"]`, which includes the detail key the review page reads. React Query also refetches on window focus (default, not overridden in `app/providers/query-client.ts`). |

## UX flows

1. **Happy path (posting still ranked).** The Candidate opens a sample from Awaiting review. No criteria note. The page is unchanged.
2. **Criteria moved the posting out of Ranked.** The Candidate saves Job criteria (for example 80% with frameworks "Angular"). A sample already awaiting review now has a posting skipped as `weak_core_match` or `technology_mismatch`. The Candidate opens the sample. Above the action bar, the criteria note reads the title, the skip line, and "You can still approve or reject this sample." The Candidate either approves (C-CONFIRM-3, unchanged; the worker submits as before), rejects with a reason (unchanged), or follows "Change job criteria" to Settings.
3. **Save while the review page is open (other tab).** On returning to the tab, the posting refetches on focus; the note appears in place. Focus does not move and nothing is announced (see Accessibility). The Approve button's description now includes the note.
4. **Criteria changed back.** The posting is ranked again; on the next refetch the note disappears.
5. **Approval in progress or worker submitting.** The note stays while "Submitting…" shows, because the sample has not reached an outcome. After an outcome (Confirmed, Uncertain, Blocked, Excluded, Duplicate, Held) the note is hidden: the outcome alert is the result, and the sample is no longer under review.
6. **Approval sent nothing (C-SAMPLE-13).** The sample is awaiting review again, so the note shows again with the action bar.
7. **Prerequisites.** Signed in (global `AuthGuard`), sample in `awaiting_review` or submitting. No new permission.

## References

Mobbin research skipped: this adds one note inside an approved screen and an approved alert component; no layout or new screen. Patterns adopted from the app itself:

| Screen | Reference | Adopt | Reject |
|---|---|---|---|
| Sample review | `MissingAnswerWarning` (C-SAMPLE-8) | Position above the action bar, `Alert role="note"`, title plus description, inline link | Warning tone: this note asks for no action and approving does not fail |
| Sample review | Postings row skip line (`skipLine`) | The exact reason line, so the Candidate sees the same words as on the Postings page | A new phrasing of the reason |
| Sample review | Postings empty state "Change job criteria" | The same link text and target `/settings#job-criteria` | A button: the primary action stays "Approve and submit" |

## Screen blueprints

### Sample review (`/activation/:applicationId`), criteria note state

- **Goal:** decide on the sample, knowing the posting no longer meets the job criteria.
- **Primary action:** "Approve and submit" (unchanged). Secondary: "Reject" (unchanged). Tertiary: "Change job criteria" link inside the note.
- **Reading order:**
  1. Breadcrumb, header (unchanged).
  2. Outcome alert or "Submitting…" (unchanged, when present).
  3. Stalled line (unchanged, when present).
  4. **Criteria note:** `review-sample.criteria-note.title`, then `review-sample.criteria-note.reason`, then `review-sample.criteria-note.body`, then `review-sample.criteria-note.link`.
  5. Missing answer warning C-SAMPLE-8 (unchanged, when present).
  6. Action bar (unchanged).
  7. Documents, form answers, Eligibility, Match panels (unchanged).
- **Disclosure:** none. The Match panel already shows the coverage; the note does not repeat it beyond the skip line.
- **Why before C-SAMPLE-8:** the criteria note is about the posting and changes nothing about the outcome. C-SAMPLE-8 is about the form and changes the outcome (Blocked), so it sits nearest the action bar.

Wireframe, 375px (action bar sticky at the bottom, as today):

```
┌───────────────────────────────────────┐
│ Activation Gate / Frontend Engine…    │
│ Frontend Engineer at Initech          │
│ [badge] Career Profile version 3  ↗   │
│ Requisition ID  R-1042                │
│ Application System  Greenhouse        │
│                                       │
│ ┌───────────────────────────────────┐ │  muted fill, no border colour
│ │ ⓘ This posting no longer meets    │ │  title, 14px 500
│ │   your job criteria.              │ │
│ │   Skipped: core Match 70% is      │ │  reason, 14px, muted-foreground
│ │   below your 80%.                 │ │
│ │   You can still approve or reject │ │  body, 14px, muted-foreground
│ │   this sample.                    │ │
│ │   Change job criteria             │ │  link, underlined
│ └───────────────────────────────────┘ │
│ ┌───────────────────────────────────┐ │
│ │ ⚠ This form has a required …      │ │  C-SAMPLE-8, only when present
│ └───────────────────────────────────┘ │
│ Documents …                           │
├───────────────────────────────────────┤
│            [ Reject ] [Approve and …] │  sticky
└───────────────────────────────────────┘
```

At 1280px the note sits in the same column flow as C-SAMPLE-8 (full content width, above the static action bar). No layout change.

### "Make sample" entry

None exists in the web app. No blueprint. If a future change adds a web entry for `POST /v1/applications/{id}/sample`, it must show the same note (same slots, same rule) before the Candidate makes the sample, and must not refuse. Recorded under Open design questions.

### Activation Gate list (Awaiting review tab)

Unchanged in this run. See Open design questions.

## Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| `SampleCriteriaNote` (new, `features/review-sample/ui/`) | Tell the Candidate the posting no longer meets the job criteria, and why | `Alert` default variant (muted fill), `Info` icon, title, reason line, body, link | Renders only under the show rule below. Takes the posting detail (`status`, `skipReason`, `skipDetail`, `applicationSystem`, `coverage`) and an `id` for `aria-describedby`. |
| Sample review page | Host | Inserts the note between the stalled line and `MissingAnswerWarning` | No other change. |
| `SampleActionBar` | Approve and reject | "Approve and submit" gets `aria-describedby` pointing at the note when it renders | Dialog C-CONFIRM-3 unchanged. |

**Show rule (exact):** render the note when all of these hold:
- the sample is under review: `sample.state === "awaiting_review"` (including after C-SAMPLE-13), or the approval is pending or the worker is still submitting (`review.submitting`);
- the posting detail has loaded;
- `posting.status === "skipped"` and `posting.skipReason` is `weak_core_match` or `technology_mismatch`.

Any other case renders nothing. In particular: `ranked`; posting loading or failed to load; `excluded` (already covered at approval by C-SAMPLE-3/3a); skipped for any non-criteria reason; `checking`, `waiting_to_be_checked`, `evaluation_failed`. A criteria save cannot produce those (AC 5.4), and inventing a note for them is out of O6's scope.

## Feedback matrix

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Sample opened; posting skipped by job criteria | Inline note above the action bar | Neutral (informational) | Plain | `Info` (lucide, already used in `sample-outcome-alert.tsx`) | `review-sample.criteria-note.*` | None required. Optional: "Change job criteria" |
| Posting refetched on focus after a save; now skipped | Same note appears in place; no focus move, no announcement | Neutral | Plain | `Info` | same | same |
| Posting refetched; ranked again | Note removed | none | none | none | none | none |
| Approve while the note shows | Unchanged: C-CONFIRM-3 dialog, then "Submitting…", then outcome | Unchanged | Unchanged | Unchanged | C-CONFIRM-3, C-SAMPLE-1..5, 9, 10, 13 | Unchanged |
| Reject while the note shows | Unchanged: reason dialog, toast C-SAMPLE-7 | Unchanged | Unchanged | Unchanged | unchanged | unchanged |
| Worker submits a sample whose posting was skipped | No new feedback. The outcome alert is the existing one | Unchanged | Unchanged | Unchanged | unchanged | unchanged |
| Posting detail fails to load | No note. Page as today | none | none | none | none | Reload (existing) |

## Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Posting no longer meets the job criteria (sample under review) | Plain | Neutral, muted fill | `Info` | It is a settled fact the Candidate should know, not a failure and not a required action. Approval still works (O6), so warning or destructive tone would overstate it. DESIGN.md: status colour only where it carries meaning; this does not block anything. |

## Copy slots

| ID | Screen/Component | Situation | Condition | Intent | Budget | Gherkin ID |
|---|---|---|---|---|---|---|
| `review-sample.criteria-note.title` | Sample review, criteria note | A sample under review whose posting a criteria save skipped | Show rule holds | The posting no longer meets the job criteria. Plain fact, no blame, no instruction | 8 words | new (G9 Gherkin to add) |
| `review-sample.criteria-note.reason` | Same | Same | `skipReason = weak_core_match` with coverage | The exact skip line, C-JC-SKIP-WEAK | reuse, 45 | postings-page, criteria-decision (C-JC-SKIP-WEAK) |
| (same key) | Same | Same | `weak_core_match`, no coverage numbers | C-SKIP-4 fallback | reuse | EPIC-0001 C-SKIP-4 |
| (same key) | Same | Same | `skipReason = technology_mismatch` | The exact skip line, C-JC-SKIP-TECH | reuse, 57 | C-JC-SKIP-TECH |
| `review-sample.criteria-note.body` | Same | Same | Show rule holds | Nothing is refused: the Candidate can still decide either way | 10 words | new |
| `review-sample.criteria-note.link` | Same | Same | Show rule holds | Where to change the criteria. Reuse C-JC-EMPTY-ACTION | reuse | C-JC-EMPTY-ACTION |

## Interaction patterns

- The note is static content: no dismiss control, no toggle, no motion. It mounts and unmounts with its data; no entry animation (DESIGN.md: animate only where it helps; a fading note on refetch adds nothing).
- The link is a normal in-app `Link` to `/settings#job-criteria` (`jobPostingCopy.criteria.settingsHref`). It leaves the review page; nothing is saved or approved by following it.
- "Approve and submit" behaves exactly as today, including when the note shows. No extra confirmation (O6: nothing is refused, and C-CONFIRM-3 already confirms the send).

## Accessibility

- `Alert` with `role="note"` (overrides the component default `role="alert"`, as `MissingAnswerWarning` does). It is not a live region: the note describes the page, it is not an event. When it appears after a refetch, nothing is announced and focus stays where it was.
- The note's container has an `id`. "Approve and submit" gets `aria-describedby` with that id while the note renders, so a screen reader reads the title, reason and body when the Candidate reaches the primary action, including on mobile where the sticky action bar can sit far below the note.
- The `Info` icon is `aria-hidden="true"`. Meaning is in the text; no colour carries it.
- Title is `AlertTitle` (text, not a heading element, matching C-SAMPLE-8). Reason and body are `AlertDescription` paragraphs, `text-pretty`, `[overflow-wrap:anywhere]`.
- Contrast: body text uses `muted-foreground` on `bg-muted/70`, already used by the default `Alert` and measured AA in DESIGN.md tokens. Link uses `text-foreground` with underline, as C-SAMPLE-8's link.
- Touch target: the link inherits the global coarse-pointer sizing; it is the only control in the note.
- Reduced motion: nothing to reduce.

## Worst-case behaviour

| Data | Behaviour |
|---|---|
| Threshold 100%, coverage 99% (`floor`) | "Skipped: core Match 99% is below your 100%." One or two lines at 375px; wraps, no truncation. |
| Threshold 1% | The posting can't be skipped as weak at 1% unless coverage is 0: "Skipped: core Match 0% is below your 1%." Fine. |
| `weak_core_match` with `coverage` null or total 0 | C-SKIP-4 fallback via `skipLine()`; never a "NaN%". |
| Very long role or company name | Not in the note; header already wraps. |
| Both C-SAMPLE-8 and the note | Two stacked alerts, criteria note first, 16px apart (the page's `gap-4` flow). The sticky bar still fits. |
| Posting deleted or `404` | Posting query errors; no note; page as today. |
| Second tab saved criteria while this page is open and never refocused | The note appears on the next refetch only. Approval still works; the backend does not refuse (O6). Acceptable: the note is informational. |

## Copy deck (Copywriter)

### Voice and tone

Same voice as the EPIC-0004 deck (`copy-deck.md`): plain, exact, calm.

| Adjective | Do | Don't |
|---|---|---|
| Plain | "This posting no longer meets your job criteria." | "Heads up! This role isn't a great fit anymore." |
| Exact | Reuse the skip line the Postings page shows | Paraphrase the reason ("Match too low") |
| Calm | "You can still approve or reject this sample." | "Are you sure you want to submit this?" |

Tone here: informational. No warning words ("careful", "warning"), no exclamation, no instruction to reject.

### Glossary

| Term | Use | Avoid | Notes |
|---|---|---|---|
| job criteria | "your job criteria" in sentences | "filters", "Job Criteria" mid-sentence | Matches C-JC-EMPTY-TITLE. The word "Filters" appears nowhere (EPIC-0004 rule). |
| posting | "This posting" | "job", "role", "listing" | As C-JC-EMPTY-TITLE. |
| sample | "this sample" | "application" for the review object | The page breadcrumb and actions say sample. |
| approve, reject | the two action verbs | "submit anyway", "override" | Nothing is overridden; approval is normal (O6). |

### Copy deck

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| `review-sample.criteria-note.title` | Sample review, criteria note | Show rule holds | This posting no longer meets your job criteria. | 50, fixed | new (G9) | Byte-exact. Mirrors C-JC-EMPTY-TITLE "No postings meet your job criteria." |
| `review-sample.criteria-note.reason` | Same | `weak_core_match`, coverage present | Skipped: core Match {p}% is below your {t}%. | 45, fixed | C-JC-SKIP-WEAK | Render via `skipLine(posting)`, never a copy. {p} = floor(covered × 100 / total), {t} = stored `thresholdPercent` of the decision. |
| `review-sample.criteria-note.reason` | Same | `weak_core_match`, no numbers | Skipped: core Match isn't strong enough. | 40, fixed | C-SKIP-4 | Via `skipLine`. |
| `review-sample.criteria-note.reason` | Same | `technology_mismatch` | Skipped: doesn't mention your frameworks or technologies. | 57, fixed | C-JC-SKIP-TECH | Via `skipLine`. |
| `review-sample.criteria-note.body` | Same | Show rule holds | You can still approve or reject this sample. | 45, fixed | new (G9) | States that nothing is refused (O6). No reference to AC numbers. |
| `review-sample.criteria-note.link` | Same | Show rule holds | Change job criteria | 19, fixed | C-JC-EMPTY-ACTION | Reuse `jobPostingCopy.criteria.change` and `settingsHref`. |

Placement in code: add `criteriaNote: { title, body }` to `submissionCopy.sample` (`entities/application/model/submission-copy.ts`), with the slot IDs in a doc comment. Reason and link come from `entities/job-posting` (`skipLine`, `jobPostingCopy.criteria.change`, `jobPostingCopy.criteria.settingsHref`).

### Launch copy

Not in scope.

### Accessibility text

| Element | Text |
|---|---|
| Note `role="note"` | Its visible text; no extra `aria-label`. |
| "Approve and submit" `aria-describedby` | Points at the note container: reads title, reason, body (and link text). |
| `Info` icon | `aria-hidden`, no text. |

### Conflicts

None. The new strings do not contradict any Gherkin text. G9's Gherkin step must quote `review-sample.criteria-note.title` and `.body` byte for byte and the reused skip lines as in the EPIC-0004 deck.

## Acceptance checks

1. Sample awaiting review, posting `ranked`: no criteria note in the DOM (`queryByRole("note", { name: … })` absent).
2. Sample awaiting review, posting `skipped` / `weak_core_match`, covered 7 of 10, `thresholdPercent` 80: a `role="note"` element shows, in order, "This posting no longer meets your job criteria.", "Skipped: core Match 70% is below your 80%.", "You can still approve or reject this sample.", and a link "Change job criteria" with `href="/settings#job-criteria"`.
3. Same with `match` null or `totalCount` 0: the reason line is "Skipped: core Match isn't strong enough."
4. Posting `skipped` / `technology_mismatch`: the reason line is "Skipped: doesn't mention your frameworks or technologies."
5. Posting `excluded`, or `skipped` with any other reason, or `checking`, `waiting_to_be_checked`, `evaluation_failed`: no note.
6. Posting query loading or errored: no note; the action bar still renders and approval works.
7. Note shown: "Approve and submit" is enabled, opens C-CONFIRM-3 with unchanged text, and the approval call is made (`POST /v1/applications/{id}/sample/approve`). "Reject" works as before.
8. Note shown: "Approve and submit" has `aria-describedby` that resolves to the note; with no note, the attribute is absent.
9. Note order: criteria note precedes C-SAMPLE-8 when both show; both precede the action bar in DOM order.
10. While the approval is pending or the worker is submitting ("Submitting…"), the note stays. After any outcome alert other than C-SAMPLE-13 the note is gone. After C-SAMPLE-13 (sample awaiting review again) the note is back.
11. Rejected or approved samples with an outcome: no note.
12. The note uses `role="note"`, has no `aria-live`, and its icon is `aria-hidden`. When the posting refetches from `ranked` to `skipped` with the page open, focus does not move.
13. A Job criteria save that skips the posting invalidates the posting detail query: after the save, opening or refocusing the review page shows the note without a full reload.
14. Viewed at 375px and 1280px (Designer review): note wraps without overflow; at 375px the sticky action bar does not cover the note's link when scrolled to it.
15. Strings match this deck byte for byte; the word "Filters" does not appear.
16. Backend unchanged in behaviour: approval, the worker's sample submission, and `POST /v1/applications/{id}/sample` refuse nothing because of a criteria skip (existing g6 characterization test "AC 5.8 (unchanged…)" keeps passing).

## Data the frontend needs from the API

**API field needed: none.**

The review page already requests `GET /v1/job-postings/{id}` for the sample's posting (`sample-review-page.tsx`, `jobPostingQueryOptions(app.data.jobPostingId)`). Its `JobPostingDetail` (contract `jobPostingDetailSchema`, extends `jobPostingSummarySchema`) already carries everything the note needs:

| Need | Field | Source |
|---|---|---|
| Current status | `status` | `jobPostingSummarySchema.status` |
| Skip reason | `skipReason` (`weak_core_match`, `technology_mismatch`) | `jobPostingSummarySchema.skipReason` |
| Numbers for C-JC-SKIP-WEAK | `match.coveredCount`, `match.totalCount`, `match.thresholdPercent` (mapped to `coverage` by `toJobPosting`) | `jobPostingSummarySchema.match` |
| Fallback inputs for `skipLine` | `skipDetail`, `applicationSystem` | summary |

Freshness: the save's re-decision commits before its response (AC 5.5), and the web invalidates `["job-postings"]` on save, which covers the detail key. The sample responses (`Submission`, `SampleRow`) do not carry posting status, and they don't need to for this design.

Backend step of G9 therefore has no contract change. It may still add a contract note, not a field: "`GET /v1/job-postings/{id}` is the source of a sample's current posting status for the review page."

## Open design questions

1. **Awaiting review list row (not in this run).** The Activation Gate list shows no criteria hint, so a skipped posting's sample looks normal until opened. A row hint would need the posting status in `SampleRow`. If the product owner wants it, the minimal additive field is `SampleRow.postingSkip: { reason: "weak_core_match" | "technology_mismatch", coveredCount, totalCount, thresholdPercent } | null` (null when the posting is ranked or skipped for another reason), and the row would show the title slot only. Non-blocking; the review page is where the decision is made.
2. **Future "make sample" web entry.** None exists. If one is added for `POST /v1/applications/{id}/sample`, it shows the same note under the same rule and does not refuse. It would then need the posting detail (already available on the posting and application detail pages).

## Blockers

None.

## TL;DR

Add one informational note, `SampleCriteriaNote`, to the sample review page, between the stalled line and C-SAMPLE-8. It shows only while the sample is under review (awaiting or submitting) and the posting is `skipped` as `weak_core_match` or `technology_mismatch`. Copy: "This posting no longer meets your job criteria." + the existing `skipLine()` output (C-JC-SKIP-WEAK, C-SKIP-4 fallback, C-JC-SKIP-TECH) + "You can still approve or reject this sample." + link "Change job criteria" to `/settings#job-criteria`. Neutral muted `Alert`, `Info` icon, `role="note"`, no live region; "Approve and submit" is described by the note. Nothing is refused and no dialog changes. The web has no "make sample" entry and "Prepare samples" only picks ranked postings, so neither gets a note. API field needed: none; the page already loads `GET /v1/job-postings/{id}` with `status`, `skipReason` and `match`.
