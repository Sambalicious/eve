# PRD revision: Apply anyway, bounds and consent

EPIC-0001. Amends `prd.r4.md` and EPIC-0004 `prd.r4.md` AC 5.8. Repair of PR #55 (merged as c24d4f1, contract v1.23.0). Base `origin/main` 54b1410.

Authority: the Candidate's decisions D1 to D6 of 2026-10-29 16:23Z (`.runs/aa-bounds/scope.md`). Inputs: `test-plan-apply-anyway.md` (F-01 to F-05), `security-review-apply-anyway.md` (SEC-AA-01 to 07), `code-review-apply-anyway.md` (CR-AA-01 to 08). This file is the amendment record. `prd.r4.md` is not edited.

### Problem statement

PR #55 lets the Candidate press "Prepare documents anyway" on a skipped or excluded Job Posting. The Application is marked with a bare timestamp, and automatic submission then accepts that posting for as long as it stays skipped or excluded. Three things are wrong. The override covers every Eligibility rule, including ones the Candidate never wants to break (location, pay, hours, sponsorship). It is not bound to the reason the Candidate saw, so a posting overridden for a weak Match stays submittable after it is found to break a location rule. And the Candidate is never told the Application may be sent automatically, never sees the override afterwards, and has no way to take a queued Application out of the queue. The approved PRD, CONTEXT.md and EPIC-0004 still say the assistant never submits to these postings, so the merged behaviour also contradicts its own requirements. This revision bounds the override, binds it to what the Candidate consented to, adds consent and visibility, and records the amendments.

### Goals

- An override exists only for a weak-Match skip or an Industry-only exclusion, and only after the Candidate confirms a dialog that names the reason.
- An override is never used to submit to a posting whose decision differs from the one the Candidate confirmed.
- Every override is visible on the Application, in Application lists, and in every email that mentions the Application.
- The Candidate can take any queued Application out of the queue without losing it.
- No approved requirement contradicts the shipped behaviour.

### Non-goals

- No override of location, sponsorship, pay or hours exclusions, or of any rule added later. No override setting or list.
- No change to ranking, the Ranked and Skipped tabs, rank numbers, or the posting's stored status. An override changes only the Application.
- No new way into the automatic queue. This revision adds no "Queue" button and no auto-queue. The existing queue paths (contract `POST …/queue`, Uncertain "not submitted", same-company approval) are unchanged apart from the checks below.
- No Manual Application preparation for unsupported Application Systems. That stays as it was before PR #55.
- No bulk override and no bulk Remove from queue.

### Future backlog

- **Queue control for documents-ready Applications** — a web action that puts a first-attempt Application in the automatic queue.
  - Why it was deferred: no current web control queues a first attempt, and adding one is a separate product decision.
  - Why it's worth picking up: today an override, or any Application, reaches the queue only through the API or the existing Blocked and Uncertain paths.
  - Rough prerequisite: this revision's consent dialog and Remove from queue.
- **Override history** — a per-Application trail of every override decision and when each one stopped applying.
  - Why it was deferred: the current record (latest decision plus submission events) is enough to act on.
  - Why it's worth picking up: it would let the Candidate audit past choices.
  - Rough prerequisite: AA-2.2 snapshot fields.

### Target users

The single Candidate (CONTEXT.md). They sometimes want a role their rules reject: a strong role with a weak Match score, or an employer in an industry they usually avoid. They also need to trust that the assistant never sends anything they did not knowingly choose.

### User stories

1. As the Candidate, I want to override a weak-Match skip or an Industry-only exclusion for one posting, so that I can apply to a role my rules reject.
2. As the Candidate, I want location, pay, hours and sponsorship exclusions to be impossible to override, so that I never apply to a job I can't take.
3. As the Candidate, I want my override to cover only the reason I saw, so that a posting found to break another rule is not sent.
4. As the Candidate, I want overrides kept out of the Activation Gate, so that the gate measures the assistant on postings it chose itself.
5. As the Candidate, I want a confirmation that tells me what I'm overriding and that the Application may be sent automatically, and I want overrides marked wherever I see the Application, so that I always know what I agreed to.
6. As the Candidate, I want to remove any queued Application from the queue, so that I can stop a submission before it happens.
7. As the Candidate, I want "Prepare documents anyway" to work on a posting that already has an Application, so that my choice takes effect.

### Acceptance criteria

**AA-1. Which decisions can be overridden (D1, D2)**

- [ ] AA-1.1 A posting can be overridden only when it is visible to the Candidate and its current decision is one of these:
  - `skipped` for a weak Match: reason `weak_core_match`, `uncovered_mandatory_prerequisite` or `no_core_responsibilities` (D1; prd.r4 AC 4.11, 4.12; see Decisions P1);
  - `excluded` where the set of violated Eligibility rules is a non-empty subset of {industry, location} (D2, amended by D-A18). Unverified rules are not violations.
  - D-A18 (2026-12-02): a location override prepares documents for a **manual application only**. It is never queued, claimed or submitted, and nothing counts toward the daily cap, so the "never apply to a job I can't take" guarantee in User story 2 still holds.
- [ ] AA-1.2 Every other posting is not overridable. This covers: `excluded` with any violated rule outside {industry, location}, alone or together with them (sponsorship, pay, hours, or any rule added later); `skipped` with `technology_mismatch`, `unsupported_application_system` or `not_software_role`; hidden postings; and `checking`, `waiting_to_be_checked`, `not_checked` and `evaluation_failed`. The posting detail does not offer "Prepare documents anyway". `POST /v1/applications` refuses the override with 409. No Application is created and no existing Application changes.
- [ ] AA-1.3 Refusing a non-overridable exclusion returns its own error message, which says the rule can't be overridden. It is not the "still being checked" message. The Copywriter writes the text. The contract names the code.
- [ ] AA-1.4 Backend code enforces AA-1.1 and AA-1.2 whatever the client sends. Integration tests cover one refusal per non-overridable rule (sponsorship, pay, hours, industry plus one other rule) and one per non-overridable skip reason. A location override is covered from both sides: the Application is created, and every submission check and the database constraint treat it as manual.
- [ ] AA-1.5 An override never changes the posting's status, reason, rank or tab. The posting stays skipped or excluded on the Postings page.
- [ ] AA-1.6 A create for a `ranked` posting is unchanged. It needs no acknowledgement and stores no override.

**AA-2. Binding and invalidation (D3)**

- [ ] AA-2.1 Creating an override requires an explicit acknowledgement in the request. The request carries the decision the dialog showed: status, skip reason, skip detail, and the set of violated rules. The API compares it with the posting's current decision under the Job criteria lock (SEC-003 order).
  - If they differ, the API answers 409. Nothing is created or changed, and the page reloads the posting's decision.
  - A create for a non-ranked posting without the acknowledgement is refused with 409.
  - If the posting is now `ranked`, a normal non-override Application is created.
- [ ] AA-2.2 An override stores the time it was made plus the overridden status, skip reason, skip detail and violated rule set. The values come from the same locked read that AA-2.1 compared.
- [ ] AA-2.3 An override applies only while the posting is visible and its current status, skip reason, skip detail and violated rule set all equal the stored values. A posting that becomes `ranked` is submittable as a normal ranked posting, whatever its override says. Automatic submission therefore accepts a posting when it is visible and either `ranked` or covered by an override that applies.
- [ ] AA-2.4 Automatic submission checks AA-2.3 at the claim, at the pre-attempt check and at the pre-click check (the three existing checks). A queued override that does not apply at any of these checks is dropped and never submitted. Each check has an integration test, for a changed reason, an added rule and a status change.
- [ ] AA-2.5 Dropped means the Application returns to documents ready and not queued. It has no submission state. Its queued day is cleared, no cap slot is used, and its documents, answers and override record are kept. A `queued_posting_dropped` event is logged. This applies to every queued automatic Application dropped because its posting is not submittable, override or not (Decisions P2; amends EPIC-0004 AC 5.8).
- [ ] AA-2.6 AA-2.3 is a comparison made at each check. It is not a latch. To decide again, the Candidate presses "Prepare documents anyway" on the posting's current decision (AA-6), which replaces the stored decision.
- [ ] AA-2.7 An override recorded before this change has a time but no stored decision. It never applies by its stored decision; on a visible `ranked` posting it is submittable as ranked, like any override (AA-2.3, AA-4.3). The Application shows it as no longer applying (AA-4.5). If it is queued, the next check drops it under AA-2.5. No migration backfills a decision.
- [ ] AA-2.8 The daily cap, pauses, Activation Gate, automatic-enabled switch, duplicate and same-company rules, host pinning, egress and form-agent limits apply to overrides unchanged.

**AA-3. Activation Gate samples (D4)**

- [ ] AA-3.1 `POST …/sample` refuses an Application that has an override recorded (applying or not), or whose posting is not `ranked`. It answers 409 and nothing changes.
- [ ] AA-3.2 `POST …/sample/approve` submits only when the posting is `ranked` and the Application has no override recorded. Otherwise nothing is submitted and the sample does not count toward the five.
  - An excluded posting keeps its existing `excluded` result (`C-SAMPLE-3`).
  - Any other non-ranked status gets a result the contract defines, with copy from the Copywriter.
- [ ] AA-3.3 The sample attempt's pre-click check also requires a `ranked` posting. If the posting is no longer ranked, nothing is clicked and the sample does not count.
- [ ] AA-3.4 `POST /v1/samples/prepare` is unchanged: ranked, eligible postings only.

**AA-4. Consent and marking (D5)**

- [ ] AA-4.1 "Prepare documents anyway" opens a confirmation dialog before any request is sent. The dialog:
  - names the reason the posting shows: the skip line, or "violated Industry rule";
  - states that the Application may be sent automatically under the daily cap;
  - states that it won't be sent if the posting's decision changes.
  The dialog has Confirm and Cancel. Cancel sends nothing. The Designer and Copywriter specify the dialog and its text.
- [ ] AA-4.2 Confirm sends the acknowledgement in AA-2.1. A 409 because the decision changed shows a message telling the Candidate to review the posting again, and the posting's decision refreshes. The button is disabled while the request is pending.
- [ ] AA-4.3 `ApplicationSummary` and `Submission` expose the override, or null when there is none. The override has: when it was made; the stored status, skip reason, skip detail and violated rules (all null for a legacy override, AA-2.7); `applies`; and `notAppliesReason`. Both are computed when the response is built.
  - `applies` is true when the posting is visible and `ranked`, or when the posting is visible, the stored decision is overridable (`isOverridableDecision`, AA-1.1, AA-1.2) and it equals the current one (AA-2.3). Otherwise it is false. The database also refuses a stored decision that is not overridable.
  - `notAppliesReason` is null when `applies` is true. When `applies` is false it is the first of these that holds: `hidden` (the posting is hidden); `legacy_no_decision` (no stored decision, AA-2.7); `decision_changed` (the current status, skip reason, skip detail or violated rules differ from the stored ones, including a posting now `checking`, `waiting_to_be_checked`, `not_checked` or `evaluation_failed`, or the stored decision is not overridable).
- [ ] AA-4.4 Every Application with an override recorded shows an "Override" badge. The badge appears in the Application detail header and on the Application's row in every list that shows Applications: Applications, Blocked Applications and Uncertain Submissions. The detail page also shows a line naming the overridden reason and the date it was chosen.
- [ ] AA-4.5 The detail page shows the "no longer applies" alert only when all of these hold: `applies` is false, the posting is not `ranked`, the Application's submission state is none or `queued`, and its detailed records exist. The alert says the override no longer applies, that the Application won't be sent automatically, and that the Candidate can decide again from the posting (AA-6.1). When `notAppliesReason` is `hidden`, the alert does not offer to decide again, because a hidden posting shows no button (AA-1.2); it still links to the posting. In every other case the alert is not shown; the badge and override line (AA-4.4) still are.
- [ ] AA-4.6 Every email that mentions an override Application marks it (inventory: `apps/api/src/notification/email-content.ts`, `notification-sender.ts`, `gherkin/notifications.feature`). The mark appears in both the HTML part and the text part. The Copywriter writes the text.
  - Confirmed Submission email (E1, `renderConfirmed`): an "Override" fact line naming the overridden reason.
  - Blocked Application email (E2, `renderBlocked`): the same fact line.
  - Daily summary (`renderDailySummary`): an "Override" marker on the override Application's line under Submitted, Uncertain Submissions and Failures. The marker also goes on the Skipped line of a posting that has an override Application.
  - Dropped lines: a queued override dropped under AA-2.4 is listed with a reason saying the posting no longer matches the override, not "posting closed".
  - The cost-pause email, the access-request emails and the "Needs you" counts mention no specific Application and are unchanged.
- [ ] AA-4.7 An Application with no override shows no badge, no line and no email marker.

**AA-5. Remove from queue (D5)**

- [ ] AA-5.1 The Application detail offers "Remove from queue" for any Application whose submission state is `queued`, override or not. That includes Queued, Queued for tomorrow, Queued again, and Queued until you resume. It is offered only while the Application's detailed records exist.
- [ ] AA-5.2 Removing returns the Application to documents ready, not queued. Its submission state becomes none and its queued day is cleared. Its documents, answers, override record and attempt number are kept. Nothing is deleted. The removal is logged as a submission event. It does not count toward the cap, and the daily summary does not list it as skipped or dropped.
- [ ] AA-5.3 The action locks the Application row. If the claim got there first (`submit_claimed`, `submitting`), or the state is anything other than `queued`, the API answers `409 application_state_conflict` and nothing changes. A second request after a successful removal (double click or second tab) answers 200 with the current state.
- [ ] AA-5.4 Remove from queue works during the global pause and the cost pause.
- [ ] AA-5.5 A removed Application can be queued again only through the existing queue paths. The kept attempt number means an Uncertain Submission's one fresh attempt is still its only one (prd.r4 AC 6.15, Candidate decision r3).

**AA-6. Posting that already has an Application (D6)**

- [ ] AA-6.1 A posting can have an existing Application for its requisition, whether created while ranked, carrying a legacy override, or carrying an override that no longer applies. When the posting is overridable (AA-1.1), "Prepare documents anyway" with the dialog (AA-4.1) records the override (AA-2.2) on that Application, provided all of these hold: its submission state is none or `queued`, it is not a sample, and its details exist. No new Application is created. Documents and queue state are unchanged.
- [ ] AA-6.2 The new decision replaces any earlier stored decision.
- [ ] AA-6.3 When the existing Application is in any other state (claimed, submitting, confirmed, uncertain, blocked, manual, not submitted, declined, a sample, or details deleted), the button is not offered. The API refuses with 409 and nothing changes.
- [ ] AA-6.4 A ranked posting with an existing Application offers no "anyway" button.

**AA-7. Follow-ups from the #55 reviews**

- [ ] AA-7.1 (SEC-AA-05) Deleting detailed records, by hand or by automatic expiry, clears every override field on the minimal requisition record.
- [ ] AA-7.2 (F-04) A `409 posting_hidden` on "Prepare documents anyway" shows the contract's `posting_hidden` message, not the generic "Couldn't prepare" toast.
- [ ] AA-7.3 (F-05, CR-AA-05) The contract lists every create refusal: `checking`, `waiting_to_be_checked`, `not_checked`, `evaluation_failed`, hidden, non-overridable (AA-1.3), decision changed and missing acknowledgement (AA-2.1), and existing-Application state (AA-6.3). It also lists every reason a queued Application is dropped at a check, including a posting being re-checked at claim time (AA-2.5 makes that drop recoverable).
- [ ] AA-7.4 (CR-AA-06) The MSW create handler decides from the posting's status, overridability and acknowledgement, matching the contract. It does not use a test-supplied ranked list.
- [ ] AA-7.5 (CR-AA-07) Tests cover these cases:
  - a hidden overridable posting refused with `posting_hidden`;
  - a hidden override dropped at claim;
  - an override whose posting goes ranked, then back to a different skip reason (dropped), then back to the overridden one (applies);
  - the pre-attempt check and the pre-click check for overrides, each tested on its own;
  - the create-versus-criteria-save race, asserting the stored decision matches the side that won.
- [ ] AA-7.6 (CR-AA-08, SEC-AA-07) The release notes state the rollback and rolling-deploy behaviour. An older image ignores the new override fields, so it treats every queued override as not ranked and drops it to `not_submitted` (fail-closed). The migration's `down` removes the stored decisions. Overrides made before this change never apply (AA-2.7).

### Amendments (exact wording)

`prd.r4.md` stays unedited. Read each line below as replaced by the given text.

- **`prd.r4.md:7` (Goals)**: "After the Activation Gate passes, the assistant submits automatically only to ranked postings, and to postings the Candidate overrode under `prd-apply-anyway.md` (a weak-Match skip, or an exclusion whose only violated rule is Industry) while the posting's decision still equals the one the Candidate confirmed. It never exceeds five automatic submissions per WAT calendar day and never applies twice to the same requisition."
- **`prd.r4.md:121` (AC 2.3)**: "Approving a sample submits it immediately, subject to the Eligibility, duplicate, and Approved Answer rules, and only when its posting is ranked. An Application with a Candidate override is never a sample (`prd-apply-anyway.md` AA-3). This is the only submission path before the gate passes, and samples count as Candidate-approved, not automatic, submissions."
- **`prd.r4.md:160` (AC 6.4)**: "The cap is a ceiling. The assistant never chooses an ineligible or weak-Match posting, to fill unused slots or otherwise. The only exception is a posting the Candidate overrode under `prd-apply-anyway.md` AA-1 and AA-2. It goes through the same cap and checks, and it is dropped when its decision changes."
- **`prd.r4.md:172` (AC 6.16)**: "Applications cannot be edited or deleted in the MVP, apart from Outcomes (AC 9.3), the manual-completion mark (AC 9.4), deleting detailed records (AC 10.3), recording a Candidate override (`prd-apply-anyway.md` AA-6), and Remove from queue (AA-5) (r4, OQ-D12)."
- **`prd.r4.md:204` (AC 10.8)**: "Caps, spending limits, duplicate checks, Eligibility exclusions, and the override bounds (only weak-Match skips and Industry-only exclusions can be overridden, and an override applies only while the posting's decision equals the one the Candidate confirmed) live in backend code. Tests show they hold even when the model output or the client says otherwise."
- **EPIC-0004 `prd.r4.md:132` (AC 5.8)**: "5.8 Effect on Applications: re-decision never deletes, withdraws or edits an existing Application. A queued automatic Application whose posting is no longer ranked is dropped before submission by the existing check (EPIC-0001 AC 6.2, `submission.service.ts`). The one exception is a Candidate override whose stored status, skip reason, skip detail and violated rules still equal the posting's current decision (EPIC-0001 `prd-apply-anyway.md` AA-2.3). A dropped Application returns to documents ready, not queued, and keeps its documents (AA-2.5). Submitted, Uncertain, Blocked, Manual Applications and Activation Gate samples already shown for review are unaffected. A posting that becomes ranked is treated like any newly ranked posting: it may become an Application through the normal flow and daily cap." The same sentence in EPIC-0004 `prd.r4.md` AC 4.6 ("is dropped by the existing check (AC 5.8)") now reads through this amendment.
- **`CONTEXT.md:137`** (edited in this change): "Apply on a strong core Match: at least the minimum core Match of core responsibilities backed by a Career Profile fact, and no unmet mandatory requirement. Missing nice-to-have skills is acceptable. The Candidate sets the minimum core Match in Settings at any time. The default is 70%. The Candidate may override a weak-Match skip for one posting (see Override)."
- **`CONTEXT.md`, other lines edited**:
  - A new glossary term **Override** under Applications.
  - The industry line in Eligibility gains: "An industry exclusion is the only one the Candidate can override, and only when no other rule is violated."
  - The Applications rule "cannot be edited or deleted" gains the override mark and Remove from queue.
  - A new rule: "Remove from queue returns a queued Application to documents ready, not queued. Nothing is deleted."
- **Gherkin** (owner: Gherkin writer, not edited here): `match-and-ranking.feature:84-91`, `eligibility.feature:276-281` and `daily-cap-and-duplicates.feature:189-195` stay true for postings with no override. Each needs an explicit "no Candidate override" precondition, and new scenarios for AA-1 to AA-7.

### Assumptions

- "Weak Match" in D1 follows prd.r4 AC 4.11 to 4.12: below the minimum core Match, an unmet mandatory requirement, or no core responsibilities.
- The violated rule set is read from the stored Eligibility result (`eligibility_result.rules`, result `violated`). `skip_detail` holds only the first violated rule.
- No web control queues a first-attempt Application today. The only web queue action is the Blocked card's re-queue (`use-blocked-card.ts:96`). The consent at creation covers any later queue path.
- Applications already moved to `not_submitted` by a posting drop before this change stay `not_submitted`. AA-6 does not reach them.

### Decisions

- **D-A18 (2026-12-02, owner).** A posting excluded only by the location rule may be prepared as a manual application. The Candidate asked for the documents on a posting whose location rule failed; the guarantee she set in User story 2 ("so that I never apply to a job I can't take") is kept by removing every send path rather than by refusing the documents. Implementation: `isOverridableDecision` accepts an excluded decision whose violated rules are a non-empty subset of {industry, location}; `overrideIsManual` marks that Application manual; `manualOnly` in the submission repository refuses queue and claim; migration 0043 widens the 0026/0035 constraint without allowing any other rule. The consent dialog says nothing is queued or counted. Everything else in AA-1 to AA-7 is unchanged.
- **P1 (PM interpretation of D1).** Overridable skip reasons are the three reasons prd.r4 AC 4.11 and 4.12 define as a weak Match. `technology_mismatch` is not a Match result (EPIC-0004 AC 5.1 step 5) and D1 does not name it, so it is not overridable until the Candidate decides otherwise. `unsupported_application_system` is excluded because such postings are never submitted automatically (prd.r4 AC 3.5). `not_software_role` is excluded because those postings are hidden and refused (EPIC-0006 AC-3.9).
- **P2 (PM interpretation of D3 "Candidate can decide again").** A drop returns the Application to documents ready instead of `not_submitted`, for every posting-not-submittable drop. Otherwise a dropped Application blocks its requisition forever (the duplicate rule) and could never be decided again. The same rule keeps a transient re-check at claim time from losing the Application (CR-AA-05).
- **P3 (Remove from queue scope).** It applies to any queued Application, not only overrides, because the queue is the Candidate's to control. It returns the Application to documents ready and deletes nothing.

### Open questions

- None. P1 and P2 were confirmed by the Candidate on 2026-10-29 (D7, D8).

### TL;DR for downstream agents

"Prepare documents anyway" now works only on a skipped posting with a weak-Match reason (weak core Match, uncovered mandatory prerequisite, no core responsibilities), or on an excluded posting whose only violated rule is Industry. Every other exclusion or skip gets no button, and the API refuses it (AA-1). The button opens a confirmation dialog naming the reason and saying the Application may be sent automatically. The request echoes the decision shown, and the API stores status, skip reason, skip detail and violated rules only if they still match (AA-2.1, 2.2). Automatic submission sends an override only while the posting's current decision equals that snapshot, or the posting is ranked. Otherwise the three existing checks drop it back to documents ready, not queued (AA-2.3 to 2.5). Overrides are never Activation Gate samples (AA-3). They carry an "Override" badge on the Application and every list, and a marker in Confirmed and Blocked emails and the daily summary (AA-4). Any queued Application can be removed from the queue, returning to documents ready (AA-5). Pressing "anyway" on a posting with an existing unsent, non-sample Application marks that Application (AA-6). AA-7 carries the #55 review follow-ups. The amendment text for prd.r4 lines 7, 121, 160, 172 and 204, EPIC-0004 AC 5.8 and CONTEXT.md is in "Amendments".

### Revision r1 (repair wave 1)

- F-PRD-1 (follows D3): AA-4.3 `applies` is now true for a visible ranked posting as well as for a matching stored decision, and a new `notAppliesReason` (`hidden`, `legacy_no_decision`, `decision_changed`) says why it is false. AA-4.5 shows the "no longer applies" alert only when `applies` is false, the posting is not ranked, the submission state is none or `queued`, and details exist, so it never contradicts AA-2.3 or AA-6.3. AA-2.3 gains one sentence stating the submission rule it implies. No other requirement changed.

### Revision r2 (repair wave 2)

- N1 / F-QG-5: AA-2.7 now reads "never applies by its stored decision". A legacy override on a visible `ranked` posting is submittable as ranked (AA-2.3, AA-4.3 r1). No behaviour change.
- F-QG-5: AA-4.5 alert for `notAppliesReason` `hidden` does not offer "decide again" (copy `C-AA-38`), because a hidden posting has no button.
- N2 / TM-F-03: AA-4.3 `applies` for a non-ranked posting also requires the stored decision to be overridable; a non-overridable stored decision reports `decision_changed`. The database check `application_override_decision_overridable` refuses one. No other requirement changed.
