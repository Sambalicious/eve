# EPIC-0006 Gherkin index

Source: `../prd.r4.md` (PROPOSAL P1–P17 and PRD r4 P18–P20 treated as approved defaults; orchestrator PROPOSAL P18 at r6, see the naming note in "r7 changes"), `../design-spec.r1.md`, `../copy-deck.md` and `../copy-deck.r1.md`, `../api-contract.r1.md`, `../architecture.r1.md` and `../overnight-decisions.md` (D1–D12).
Revision: r8 (QA gate F-3, PR C). See "r8 changes", "r7 changes", "r6 changes", "r5 changes", "r4 changes", "r3 changes", "r2 changes" and "r1 changes" below. r3 aligns with `../api-contract.md` v1.18.0; r4 with `../api-contract.r1.md` and `../copy-deck.r1.md`; r5 with `../prd.r3.md` (P16, P17) and `../test-plan.md` (Q-6, Q-7); r6 with `../test-plan.r1.md` (Q3-1, Q3-3) and P18; r7 with `../prd.r4.md` (AC-5.6 correction, AC-5.8 FU-4, AC-7.3, AC-7.10, AC-7.11–7.17); r8 brings `check-again-and-worker-key.feature` in line with AC-7.10 r4.
Tags: every scenario carries `@AC-x.y` tags for the PRD criteria it covers. Scenarios new or changed for PRD r4 also carry `@r4` (the whole of `stuck-checking-recovery.feature` is tagged at Feature level).

## Files

| File | Scenarios | Outlines | @manual | ACs |
|---|---|---|---|---|
| `role-family-catalog.feature` | 24 | 14 | 0 | AC-1.1, 1.2, 1.3, 1.4, 1.7, 1.8 |
| `target-families-and-seniority-settings.feature` | 30 | 5 | 0 | AC-1.5, 1.6, 1.9, 2.1, 4.2, 8.1 |
| `seniority-floor.feature` | 12 | 10 | 0 | AC-2.1, 2.2, 2.3, 2.4 |
| `hidden-postings-board.feature` | 47 | 9 | 1 | AC-1.1, 1.7, 3.1–3.7, 3.11, 8.4 |
| `hidden-postings-applications-and-links.feature` | 21 | 4 | 0 | AC-3.8, 3.9, 3.10 |
| `settings-apply-to-stored-postings.feature` | 22 | 0 | 0 | AC-4.1–4.4, 7.1, 7.3, 7.10 |
| `posted-date.feature` | 59 | 17 | 0 | AC-4.3, 5.1–5.8, 6.2, 6.4, 7.4, 7.9, 7.10 |
| `posting-age.feature` | 19 | 8 | 0 | AC-3.4, 3.8, 5.3, 6.1–6.6 |
| `evaluation-of-hidden-postings.feature` | 15 | 2 | 0 | AC-7.1, 7.3, 7.8, 7.10 |
| `check-again-and-worker-key.feature` | 52 | 10 | 1 | AC-3.2, 4.3, 5.6, 7.1–7.6, 7.9, 7.10, 7.11, 8.4 |
| `evaluation-failure-lines.feature` | 6 | 2 | 0 | AC-3.10, 7.7 |
| `migration-and-performance.feature` | 29 | 1 | 3 | AC-1.6, 2.1, 3.1, 3.4, 7.10, 8.1–8.6, 9.1 |
| `per-candidate-tenancy.feature` (r2, new) | 39 | 1 | 1 | AC-1.5–1.8, 2.1, 2.2, 3.1–3.4, 3.6–3.10, 4.1–4.4, 5.1, 5.6, 5.8, 7.1, 7.3–7.5, 7.10 |
| `stuck-checking-recovery.feature` (r7, new) | 43 | 9 | 0 | AC-5.8, 7.3, 7.4, 7.9, 7.10, 7.11–7.17 |
| **Total** | **418** | **92** | **6** | |

## AC coverage

Every AC from AC-1.1 to AC-9.1, including r1's AC-7.9 and AC-7.10, r2's AC-8.6 and PRD r4's AC-7.11 to AC-7.17, has at least one scenario (66 of 66).

| AC | Main file | Boundaries covered |
|---|---|---|
| 1.1–1.4 | role-family-catalog | full AC-1.3 fixture table as stored family (P17: every fixture passes the pre-filter); pre-filter-skipped titles stored `not_software_role` with no family; precedence (P9); `devops_platform` narrowing (P8); last tier |
| 1.5, 1.6, 1.9 | target-families-and-seniority-settings | none, one, thirteen families; API unknown/duplicate/non-array/empty |
| 1.7 | hidden-postings-board | `not_software_role` always off-target, including data and solutions titles the pre-filter skips when `data_ml` / `solutions_customer` are targeted (P17); untitled never off-target |
| 1.8 | role-family-catalog | store-time family; only lead↔management changes on evaluation |
| 2.1–2.4 | seniority-floor | every marker word; whole words; mid-or-higher overrides; Associate and "I" (P1); untitled |
| 3.1–3.7, 3.11 | hidden-postings-board | first-reason counting; counts ignore tab/filter/cursor; line absent at zero; line always links (P15); all-hidden state has one link; non-target family URL; cursor across a save |
| 3.8–3.10 | hidden-postings-applications-and-links | detail by direct link and from each Application, sample and email; notice links only for off-target and below-floor (P15); no new Application; queued Application dropped; summary skipped list and Application failure list exclude hidden postings (P18) |
| 4.1–4.4 | settings-apply-to-stored-postings | hide and unhide with no AI call, network fetch or spend; "Not checked yet" |
| 5.1–5.8 | posted-date | r4: exact-link re-paste fetches nothing, different-link re-paste (embed URL) backfills (AC-5.6); Operator backfilling re-paste evaluated right away, cost pause → waiting, global pause evaluates, no-claim statuses, still-hidden, Kofi → waiting (D13), idempotent (AC-5.8 FU-4); observed source fields and units (P12): Lever ms, Himalayas and Remote OK epoch seconds, Ashby no fallback, Remotive offset-less as UTC; updated-only (P4, Greenhouse only); invalid values; 2000-01-01 calendar bound; +24 h; date-only = 00:00 WAT; backfill never overwrites; pasted links not exempt (P2) |
| 6.1–6.6 | posting-age | day 30/31/60/61 at 2026-10-24 WAT; WAT vs UTC midnight; browser time zone; recompute with no job |
| 7.1, 7.8 | evaluation-of-hidden-postings | each path checks visibility before the call; return state per prior status (failed, not checked, waiting); in-flight call finishes |
| 7.2–7.6, 7.9, 7.10 | check-again-and-worker-key | compose key and model; page-level placement and one combined count (P13, P14); status/count table per status; CSRF; spend ceiling mid-queue; cost pause → waiting; global pause evaluates (P10); idempotent; missing preconditions |
| 7.7 | evaluation-failure-lines | "Paste the link again later" removed everywhere; daily summary lists no posting evaluation failure (P18) |
| 7.11–7.17 | stuck-checking-recovery | 15 min 0 s not stuck, 15 min 1 s stuck; lock held never stuck; queued-not-started job is stuck; timer restarts on each move into `checking`; rows `checking` at ship stuck by ship + 15 min 1 s; Check again claims stuck (Ada → checking, Kofi → waiting); 08:00 WAT run re-queues Ada's visible stuck and logs count, including with no source read (P18); hidden stuck → `evaluation_failed`/`not_checked` (P19); cost pause, ceiling; double re-queue → one evaluation; no copy change (P20) |
| 8.1–8.5, 9.1 | migration-and-performance | `0020-role-relevance` after `0016`–`0019`; defaults on every Candidate's Job criteria; Operator-only core items; hidden counts logged per Candidate; second Candidate in the live seed; no row deleted; rollback; 5,000-row p95 |
| 8.6 | migration-and-performance | @manual: live DB stays at `0015-retention`; cutover preconditions |
| r2 tenancy | per-candidate-tenancy | per-Candidate settings, hidden, counts, ranks, filter panel, detail notice, Manual Application, summary, status; shared family flip, posted date and backfill; backfill queues the discovering Candidate only; Check again per Candidate; non-Operator → waiting before slice D; cost-pause release Operator only; cross-Candidate request ids ignored; r4 `waitingReason` and waiting notice per Candidate |

## Superseded scenarios in other epics

These files are not edited. Owners update them, per the PRD's Supersessions section.

### EPIC-0001 (`epics/active/EPIC-0001-job-application-assistant/gherkin/`)

- `pre-filter-titles.feature:155`, "A posting skipped by the new rules shows on the Skipped and excluded tab with the existing reason" (8S.6). A `not_software_role` posting is now hidden on every tab (AC-1.7).
- `role-family-classification.feature:30`, "Titles classify into the family the precedence rules give". The row `Platform Engineer → devops_platform` is now `platform_engineering`. The rows `Software Engineer → other` and `Data Engineer → other` are now `software_engineering` and `data_ml` (AC-1.1, AC-1.3).
- `role-family-classification.feature:71`, "Every listed title word or phrase selects its new family". The rows `Senior Platform Engineer` and `Platform Engineering Specialist → devops_platform` are now `platform_engineering`.
- `role-family-classification.feature:137`, "Duties never decide a new family". `Software Engineer` gives `software_engineering`, not `other`. The rule that duties never decide still holds.
- `role-family-classification.feature:163`, "Every title the pre-slice-8 classifier puts in one of the five named families stays there". Under P9, titles such as "Data Engineering Lead" move from `technical_lead` to `data_ml`.
- `role-family-classification.feature:170`, "The existing family keys are unchanged in the contract". The contract now has thirteen keys.
- `role-family-classification.feature:236` and `:418`, the migration 0011 reclassification and frozen-copy scenarios. They stay valid for 0011 alone. The EPIC-0006 migration then reclassifies again, and ":418 frozen copies agree with the live functions" holds only at commit 121802c.
- `postings-page-filter.feature:55`, "The family multi-select lists every family label in Role Preference order". The panel now lists only target families, with the AC-1.2 labels (AC-3.7, P7).
- `postings-page-filter.feature:73`, "The posting list and detail page show the label of each new role family". The label "DevOps and platform" is now "DevOps and SRE".
- `postings-paging-and-filter.feature:510`, "Without a family filter every family and untitled or unclassified posting is listed". The skipped `Sales Engineer` row (P3) is now hidden.
- `postings-paging-and-filter.feature:522`, "Each role family key is accepted as a filter". The catalog has 13 keys. Under the defaults, non-target keys return no postings.
- `postings-paging-and-filter.feature:579`, "All nine families listed together match every classified posting". The catalog has thirteen families, and hidden postings never match.
- **Fixture impact on every board scenario in EPIC-0001 slice 8 and EPIC-0004.** A posting with no posted date is now hidden (AC-5.5). Every list, tab, rank, `totalCount` and `waitingToBeCheckedCount` scenario needs dated fixtures within 60 days, in target families, with no entry-level marker. Otherwise it fails for reasons unrelated to its intent. This applies to `postings-paging-and-filter.feature`, `postings-page-filter.feature`, `discovery.feature:245` and the ranking-reader scenarios.

### EPIC-0004 (`epics/active/EPIC-0004-settings-job-criteria/gherkin/`)

- `postings-page.feature:74`, "Each tab lists the postings with the matching status" ("the All tab lists all five postings"). With the default families, "Data Engineer at Pied Piper" (`data_ml`) is hidden. The All tab shows every visible posting only (AC 6.2 superseded).
- `postings-page.feature:35`, "The Postings page offers no Job criteria controls" ("the only list controls are ..."). The page now also offers the "Check again" action and the hidden-count link. Neither is a Job criteria control, but the "only list controls" assertion needs updating.
- `technology-extraction.feature:83`, "A posting evaluated again later gets technology data through the normal single call". Revision r7 removed the failed-check retry row because no retry path existed (r3 D2, QA-08). "Check again" (AC-7.3) is now that path, so the row can return.
- `job-criteria-settings.feature:41`, "The Job criteria section holds three fields and one 'Save changes' action". The section now holds five fields (AC-1.5, AC-2.1).

### EPIC-0002 (partly built: A0 and A1 on `main`; `epics/active/EPIC-0002-multi-user-onboarding/gherkin/`)

These are for reconciliation before slice B1 (families and seniority) and B2 (fold of Job criteria into Job Preferences). Slice B is not current behaviour; A1 per-Candidate scope is, and this epic's scenarios follow it.

- `job-preferences.feature:188`, "The role family catalog is the nine slice 8 families".
- `job-postings-per-candidate.feature:454` and `:473`, the nine-key tier scenarios. `:514` lists `not_software_role` on tabs.
- `golden-capture.feature:171`, which assumes that "Platform Engineer" leaves `devops_platform`. This epic does that.
- `migration-and-operator-bootstrap.feature:771`. A stored "Platform Engineer" is now `platform_engineering`.

## r8 changes

Driven by QA gate finding F-3 (`.runs/prc/reports/qa-gate.md`, PR C stuck `checking` recovery). Requirement-document drift only: no behaviour changes, no scenario added or removed (total stays 418).

- `check-again-and-worker-key.feature`, per `../prd.r4.md` AC-7.3, AC-7.10 and AC-7.11:
  - Header: "Check again" also re-queues visible stuck `checking` postings. The status table row `checking` is split into "checking, not stuck → no, no" and "checking, stuck (r4) → yes, no". New header note: a `checking` posting with no stated entered-checking time entered `checking` at the request moment, so it is not stuck; stuck boundaries, claims and the scheduled re-queue stay in `stuck-checking-recovery.feature`.
  - Outline "Each visible status counts in exactly one of the two counts, or neither" is tagged `@AC-7.11 @r4` and gains the columns "minutes in status" and "evaluation" (holds / does not hold the evaluation lock). The `checking` row splits into three: 0 min, no lock → 0; 60 min, lock held → 0; 60 min, no lock (stuck) → 1. Every other row is unchanged (0 min, no lock).
  - Existing tests already match (no test change needed), in `apps/api/test/job-postings-visibility.epic-0006.int-spec.ts`: the `it.each` "check-again:114 a visible %s posting counts …" seeds `checkingSince: clock.now()` (not stuck → 0/0); "check-again:114 (r4, AC-7.11) a visible checking posting whose evaluation holds the lock counts in neither count, however long it has run" seeds `checkingSince` 60 minutes back, asserts 0/0 with a second pg session holding `evaluationLockKey`, then 1/0 once the lock is released (stuck). Also `apps/api/test/check-again-and-criteria.epic-0006.int-spec.ts` seeds its `checking` fixtures with `checkingSince: clock.now()`. Stuck boundaries are covered by `apps/api/test/stuck-checking.int-spec.ts` (stuck:50, stuck:81, stuck:197).

## r7 changes

Driven by `../prd.r4.md` (Revision r4, owner decisions 2026-10-29: FU-4 and stuck `checking` recovery, threshold 15 minutes). PRD PROPOSALs P18–P20 applied as defaults. Total 364 → 418.

- **Naming note:** PRD r4's P18 (scheduled run re-queues stuck postings even when no source is read) is not the orchestrator P18 of gherkin r6 (daily summary lists no posting evaluation failure). Both stand. Scenarios in `stuck-checking-recovery.feature` cite "P18" in the PRD r4 sense.
- **PRD Open question 22 (blocking for the Architect and Backend, not for these scenarios):** no stored value records when a row entered `checking`. Scenarios say "entered checking at <time>" and name no column, write point or backfilled value. The AC-7.12 ship rule ("stuck no later than 15 minutes after it ships") is asserted at ship + 15 min 1 s, the first moment the strict "more than 15 minutes" rule can hold if the Architect records the ship time; an earlier moment also passes the PRD.
- New `stuck-checking-recovery.feature` (43, 9 outlines), Feature-level `@r4`:
  - Stuck definition and AC-7.10 counts: counts toward `recheckableCount`, not `waitingToBeCheckedCount`; status stays `checking` with its stored failure kind; queued-but-not-started job is stuck (PRD assumption).
  - Boundary outline: 0 s, 14:59, exactly 15:00 (not stuck), 15:01, 2 h. Lock held for 10, 16 and 60 minutes: never stuck. Non-`checking` statuses never stuck.
  - AC-7.12: timer restart outline over every move into `checking` (discovery backfill claim, paste backfill claim, Check again of failed or stuck, scheduled re-queue, evaluator's move at a cost-pause release); first store; re-queued posting whose new job dies is stuck again 15 minutes after the re-queue; rows `checking` at ship become stuck; shipping moves no row and makes no call.
  - AC-7.13: Check again claims stuck with failed and not-checked, not non-stuck `checking` or lock-held rows; panel text and dialog title unchanged with stuck in the count; action shows when only stuck rows count; normal evaluation path; Kofi → `waiting_to_be_checked` (D13); not-yet-stuck claims nothing; hidden stuck ignored; Ada claims none of Kofi's; CSRF and auth refusals claim nothing.
  - AC-7.14: 08:00 WAT run re-queues Ada's visible stuck postings and logs the count; normal path; employer list not approved and global pause still re-queue (P18); global pause evaluates and only submission waits; zero logged when none; lock-held row not re-queued; Kofi's not re-queued; the spend tick recovers nothing.
  - AC-7.15: hidden stuck → `evaluation_failed` with kind kept, else `not_checked`, per hidden reason, no call (P19); then counts toward Check again once a save makes it visible; a posting stuck only for Kofi is left alone.
  - AC-7.16: cost pause → waiting for both re-queue paths; ceiling stops mid-queue; no new budget; double re-queue outline (Check again, scheduled run, sequential and concurrent) → one call, one reservation; second job finds lock held or status finished and does nothing; re-queue racing a lock holder claims nothing; re-paste racing Check again → one evaluation.
  - AC-7.17: same "Checking" state, no stuck label; C-ERR-4 `jobPostingCopy.pollTimedOut` unchanged; copy catalogue unchanged.
- `posted-date.feature` (48 → 59), AC-5.6 correction and AC-5.8 FU-4 (fixtures from `apps/api/test/paste-evaluation-allowed.int-spec.ts`, REG-001 to REG-007):
  - Renamed "Re-pasting a known undated link triggers no fetch and backfills nothing" → "Re-pasting the exact stored link of an undated posting triggers no fetch and backfills nothing" (`@r4`; steps unchanged).
  - New: different-link (embed URL) re-paste looks up and backfills; different-link re-paste never overwrites a stored date.
  - New FU-4 block: Ada's backfilling re-paste claims and evaluates right away (`created` false, `checking`, no worker job, ranked); cost pause → waiting, no call, no spend; global pause evaluates; outline of statuses that claim nothing (`ranked`, `skipped`, `evaluation_failed`, `waiting_to_be_checked`); already-ranked dated posting through another link; outline of still-hidden backfills (older than 60 days, off-target); Kofi → `waiting_to_be_checked` (D13); Kofi's re-paste dates Ada's posting but claims none of her rows; repeated and concurrent re-pastes → one evaluation.
- Superseded by r8 (the file is now updated). Was: not edited, now stale for AC-7.3 wording only: `check-again-and-worker-key.feature` header line 5 ("re-queues every VISIBLE posting with status evaluation_failed ... and not_checked") and its status table row `checking: no, no`. They remain true for a `checking` posting that is not stuck; the stuck row is covered in `stuck-checking-recovery.feature`. The outline "Each visible status counts in exactly one of the two counts, or neither" row `checking → 0` assumes a non-stuck fixture (the file's default fixture has no entered-checking time); the implementation's fixture must keep that row's posting recently entered or lock-held.

## r6 changes

Driven by `../test-plan.r1.md` findings Q3-1 and Q3-3 (`.runs/epic-0006/findings/Q3-1-3.md`). No scenario count changes (total stays 364).

- **P18 (orchestrator PROPOSAL, r6; the owner can change it):** the daily summary does not list posting evaluation failures. Its failure list holds only Application document failures (`documents_blocked`, `documents_failed`), as it always has (`notification-sender.ts` `FAILURE_LABEL` and `failures`). AC-3.10 adds no new summary line. If the owner reverses P18, the summary needs a new posting-failure section, which AC-3.10 currently rules out, and both scenarios below change back.
- `posted-date.feature` (48, unchanged count), Q3-1: "A posting a backfill makes visible during the cost pause waits, like a newly stored posting" → "A posting a backfill queued waits when the cost pause starts before it is evaluated, like a newly stored posting". A discovery run is a paid action and does not start during the cost pause, so the Given order is now: the run backfills and queues the posting, then the cost pause starts; the When is evaluation reaching the queued posting. Outcome unchanged: no model call, no spend, `waiting_to_be_checked` (AC-5.8, AC-7.4, AC-7.10). Matches `ingestion-and-evaluation.epic-0006.int-spec.ts:640`.
- `hidden-postings-applications-and-links.feature` (21, unchanged count), Q3-3 / P18: "Hidden postings are left out of the daily summary's skipped and failure lists" keeps both AC-3.10 assertions. The failure-list fixtures are now Applications in `documents_failed` (posting hidden, off-target) and `documents_blocked` (visible), instead of `evaluation_failed` postings. The failure-list assertion depends on the Q3-2 repair (failures query filtered by visibility).
- `evaluation-failure-lines.feature` (6, unchanged count), Q3-3 / P18: "The daily summary's failure list uses the same retry wording for a visible transient failure" → "The daily summary lists no posting evaluation failure": a `timed_out` posting has no failure-list entry and the summary does not contain "Paste the link again later". TL;DR gap note updated.
- No change needed: `per-candidate-tenancy.feature:170` asserts the skipped list only.

## r5 changes

Driven by `../prd.r3.md` (PROPOSAL P16, P17; changed AC-1.1, 1.3, 1.7, 4.3, 7.10), which resolves the QA gate's requirement conflicts Q-6 and Q-7 in `../test-plan.md`. Fixture titles were checked against the candidate's `isSoftwareTitle` and `classifyTitle` on 2026-10-24 (throwaway probe, not committed).

- `posted-date.feature` (47 → 48), Q-6 / P16:
  - Split "A source with no fallback field and no valid published field leaves the posting undated" (old lines 166-181). The Lever and Ashby rows stay as "An ATS source with no fallback field ... leaves the posting undated and not checked" (`not_checked`).
  - New outline: "An undated remote-board posting not resolved through an ATS stays skipped as an unsupported application system" (Himalayas, Remote OK, Remotive, We Work Remotely): no posted date, hidden as undated, `skipped` / `unsupported_application_system`, no model call.
  - "An undated discovered posting is stored as not checked, hidden and never sent to the model" now uses a Lever posting instead of Himalayas (the Himalayas case is now a P16 skip).
  - Paste-result row "Junior Data Scientist" → "Junior Data Engineer" (the pre-filter skips "Data Scientist"; the row still tests first reason "off-target role").
  - Header: r5 status rule (P16).
- `role-family-catalog.feature` (23 → 24), Q-7 / P17:
  - "The classifier gives the PRD fixture family for each title" → "A new posting is stored with the PRD fixture family for its title": asserts the stored family and that the title passes the pre-filter. AC-1.3 row "Technical Account Manager, Enterprise → solutions_customer" → "Customer Architect → solutions_customer". AC-1.1 rows removed: "Member of Technical Staff", "Data Scientist", "Sales Architect", "Customer Architect" (moved to the AC-1.3 table), "Technical Account Manager", "TAM".
  - New outline: "A title the unchanged pre-filter skips is stored as not_software_role with no family" (Data Scientist, Lead Data Scientist, Head of Data Science, Technical Account Manager, Technical Account Manager Enterprise, Manager Technical Account Management, TAM, Sales Architect, Solutions Engineer, Member of Technical Staff).
  - Precedence rows replaced with titles that pass the pre-filter: "Lead Data Scientist" → "Lead Data Engineer", "Head of Data Science" → "Head of Data Engineering", "Manager, Technical Account Management" → "Solutions Architect Manager".
  - Whole-word boundary row "Metadata Platform Specialist" (skipped) → "Metadata Platform Engineer" (passes, `platform_engineering`).
- `hidden-postings-board.feature` (45 → 47), AC-1.7 / P17:
  - New outline: "A data or solutions title the pre-filter skips stays off-target when its family is targeted" (on no tab; counted as off-target).
  - New outline: "A data or solutions title that passes the pre-filter is visible when its family is targeted" (Senior Data Engineer, ML Engineer, Solutions Architect, Customer Architect, TAM Architect).
  - First-reason counting row H2 "Junior Data Scientist" → "Junior Data Engineer" (same reasons and counts).
- `check-again-and-worker-key.feature` (50 → 52), AC-7.10 / P16:
  - Header status table gains the row "skipped (any reason): no, no" and the r5 rule.
  - New outline: "A posting skipped when stored keeps its skip reason and counts in neither count once visible" (`unsupported_application_system`, backfilled date).
  - New: "A pre-filter skip is never visible, so it counts in neither count even when every family is targeted".
- `hidden-postings-applications-and-links.feature` (21, unchanged count): the notice first-reason fixture "Junior Data Scientist" → "Junior Data Engineer".
- No change needed: `evaluation-of-hidden-postings.feature`, `settings-apply-to-stored-postings.feature`, `per-candidate-tenancy.feature` and `migration-and-performance.feature` use only titles that pass the pre-filter and postings that would otherwise start as `checking`.

## r4 changes

Driven by `../api-contract.r1.md` (`waitingReason` on `JobPostingsResponse`, revised `posting_hidden` message) and `../copy-deck.r1.md` (`api.error.posting_hidden`, `postings.waitingNotice.text`, `postings.waitingNotice.textInvitee`). Closes the deck's and contract's BLOCKER[gherkin] items.

- `hidden-postings-applications-and-links.feature` (21, unchanged count): the Manual Application refusal message is now "This Job Posting is hidden from your board. Eve won't start a new Application or sample from it. Reload the page to see why." (`api.error.posting_hidden`). Header updated.
- `per-candidate-tenancy.feature` (34 → 39):
  - Manual Application refusal message changed as above.
  - New: "The Operator's waiting postings show the cost-pause waiting notice" (`waitingReason` "cost_pause", `postings.waitingNotice.text`, plural).
  - New: "A non-Operator's waiting postings show the checks-not-enabled waiting notice" (`waitingReason` "checks_not_enabled", `postings.waitingNotice.textInvitee`, plural, no cost-pause wording).
  - New: "A non-Operator with one waiting posting sees the singular checks-not-enabled notice".
  - New outline (Ada, Kofi): "A Candidate with no visible waiting posting gets a null waiting reason and no notice" (a hidden waiting row does not count).
  - New: "Each Candidate's waiting reason follows the session Candidate, not the posting".
- EPIC-0001 (outside this folder): `postings-page-filter.feature:472` (WEB-39, "The waiting-to-be-checked notice ignores the filter") and `discovery.feature:250` ("The Ranked tab says how many saved links are not checked yet") now quote `postings.waitingNotice.text` ("2 postings are waiting to be checked. Eve checks them when the cost pause ends, then ranks them with the rest.") with a "superseded by EPIC-0006" comment. Scenario names and counts unchanged.

## r3 changes

Driven by `../api-contract.md` v1.18.0 (strict request bodies, `409 posting_hidden`, Check again body absent or `{}`, field names `postedDateKind` and `recheckableCount`). Both r2 open points (Manual Application error code, unknown Check again body fields) are now asserted exactly.

- `target-families-and-seniority-settings.feature` (27 → 30):
  - Fixed the old line-269 scenario: "A save body naming another Candidate's id is refused and neither Candidate's Job criteria change" asserts 400 `bad_request` with no field-level errors, and both Candidates' families and criteria versions unchanged.
  - New: "A Candidate id in the address of a save is ignored and the save applies to the session Candidate" (contract: query strings on PUT are not read).
  - New outline: "The API refuses a save body with an unknown field and changes nothing" (`version`, `baseVersion`, `notes`).
  - New boundary: more than thirteen entries gives one whole-field `too_many_entries` error.
  - API refusal outlines now assert position and `problem` from the contract's `fieldErrors` table (`too_few_entries`, `unknown_entry`, `invalid`, `duplicate_entry`).
- `check-again-and-worker-key.feature` (47 → 50):
  - "The request cannot choose which postings are queued" now asserts 400 `bad_request`, nothing queued, statuses and kinds unchanged (was "reports 2 or refuses per the contract").
  - New outline: a body other than absent or `{}` (`postingIds`, `ids`, `candidateId`, `[]`, `null`, `"x"`) is 400 and queues nothing.
  - New outline: no body and `{}` are both accepted, `movedTo` "checking".
  - New: a 200 response without `queued` shows `postings.checkAgain.dialog.errorNet` and no toast.
  - Header: the count is `recheckableCount`; response is `{ queued, movedTo }`.
- `per-candidate-tenancy.feature` (30 → 34):
  - Manual Application refusal asserts 409 `posting_hidden` with the contract's exact message.
  - "A Check again request cannot act for another Candidate" asserts 400 `bad_request`, nothing queued for either Candidate.
  - Non-Operator response asserts `movedTo` "waiting_to_be_checked".
  - New: non-Operator waiting toast `postings.checkAgain.toast.waiting` (plural and count-1 form), asserted by key reference only; Operator still gets `postings.checkAgain.toast.queued` and not the waiting toast; a non-Operator press with nothing left shows `postings.checkAgain.toast.nothingNew`, not the waiting toast.
- `hidden-postings-applications-and-links.feature` (19 → 21): Manual Application refusal asserts 409 `posting_hidden` and message. New: an existing Application does not bypass the refusal and stays unchanged; sample generation for a hidden posting's Application is 409 with no model call.
- Header notes only: `hidden-postings-board.feature` (`hiddenCounts`, `recheckableCount`, `postedDateKind`), `posted-date.feature`, `posting-age.feature`, `migration-and-performance.feature` (step-text "basis" = `postedDateKind`).

## r2 changes

Driven by `prd.r2.md` (per-Candidate tenancy, migration `0020-role-relevance`, AC-8.6), `design-spec.r1.md` and the final `copy-deck.md` (its non-blocking `BLOCKER[gherkin]`: cite deck keys). No PRD decision or asserted behaviour from r1 is reversed; single-Candidate scenarios now read as the session Candidate (the Operator, Ada).

- Every file: source line now `prd.r2.md`, plus a tenancy header: posting facts shared; Job criteria, status and counts per Candidate.
- New `per-candidate-tenancy.feature` (30): per-Candidate defaults and saves; one Candidate's save leaves the other's board, statuses and spend unchanged; same posting hidden for one and visible for another (families, floor); undated/stale hidden for all; every count per Candidate (two scenarios, one per side); first-run state for a Candidate with no postings; per-Candidate ranks; filter panel per Candidate; detail notice per Candidate; Manual Application refusal per Candidate; Operator summary; `not_checked` per Candidate; AC-1.8 flip shared; shared posted date and age label; backfill dates for every holder (AC-5.6); backfill queues only the discovering Candidate (AC-5.8), others see "Not checked yet" and count it in their own Check again; visibility checked against the evaluating Candidate (AC-7.1); Operator Check again claims only Operator rows; non-Operator Check again → `waiting_to_be_checked`, no call, no spend (AC-7.4, D13); idempotent for non-Operator; Operator rows untouched by Kofi; cost-pause release Operator only; body cannot name another Candidate; @manual simultaneous presses.
- `migration-and-performance.feature` (22 → 29): new "every Candidate's Job criteria get the defaults"; "0020 refuses to run before 0016–0019"; "0020 runs after 0019 and records its schema marker"; "reads only the Operator's core responsibilities"; "second Candidate's hidden counts follow their own settings" (AC-8.5); two @manual AC-8.6 scenarios (live DB not migrated; cutover preconditions). Changed: logs hidden counts per Candidate; `not_checked` scenario uses Candidate postings for two Candidates; defaults scenario names the Operator; 2,222-row scenario on a test database with copy keys; rollback covers every Candidate's Job criteria; p95 seeds a second Candidate.
- `target-families-and-seniority-settings.feature` (26 → 27): empty-selection message is "Choose at least one role family." (`jobCriteria.families.errorNone`); the absent-field scenario became an outline refusing an absent target families or seniority floor field with 400 (architecture.r1: both required); new "A save request cannot name another Candidate's Job criteria"; migrated-installation scenario names `0020-role-relevance` and the Operator.
- `hidden-postings-board.feature`: hidden-count line asserted as exact rendered text (`postings.hidden.*`, link "Change job criteria"); all-hidden empty state asserts `postings.allHidden.title` and `.bodyUndated` / `.body`; link accessible name "Change job criteria".
- `check-again-and-worker-key.feature`: confirmation asserts `postings.checkAgain.dialog.title` / `.body`; success toast `postings.checkAgain.toast.queued`; second press shows `postings.checkAgain.toast.nothingNew`; not_configured line quoted (`posting.failure.not_configured`); morning recovery runs on a test database (AC-8.6).
- `posted-date.feature`: paste results quote `addJobLink.hidden.created` ("Saved, but hidden: {reason}.") and `addJobLink.hidden.existing` ("You already have this Job Posting. It's hidden: {reason}."); the re-paste scenario was renamed (it no longer says "already saved"); backfill queuing is the Operator's row.
- `evaluation-failure-lines.feature`, `hidden-postings-applications-and-links.feature`: "or the Copywriter's approved equivalent" dropped; exact strings cite `posting.failure.provider_error` and `postingDetail.hidden.reason.older_than_60_days`; notice link text "Change job criteria"; summary scenario notes it is the Operator's.
- `settings-apply-to-stored-postings.feature`, `posting-age.feature`, `role-family-catalog.feature`: header notes only (copy keys; shared family).
- Design-spec r1 legend rule ("Role families" accessible name, counter as description) already matches `target-families-and-seniority-settings.feature` accessibility scenario; no change.

## r1 changes

Driven by `prd.r1.md` (P10–P15). Both r0 `BLOCKER[product-manager]` items are resolved (P10, P11) and removed. The r0 assumption about offset-less date-times is settled by AC-5.4 and removed. "Never evaluated" wording is replaced by status `not_checked` everywhere.

- `posted-date.feature` (rewritten; 37 → 47):
  - "Each source's published field becomes the posted date": Ashby value now has milliseconds and offset; Himalayas value is epoch seconds `1792497600`.
  - New: "Epoch fields are read in the unit the source uses"; "Himalayas expiryDate is ignored"; "A Himalayas posting with only an expiryDate is undated"; "A date-time with no offset is read as UTC"; "An offset-less Remotive date near the 60-day boundary decides visibility by its UTC reading"; "An Ashby posting with no valid publishedAt is undated because Ashby sends no updated field"; "An invalid epoch-seconds value leaves the posting undated"; "The lower bound applies to epoch values"; "A backfill from Himalayas reads pubDate as epoch seconds"; "A backfilled failed posting is not queued by the run; "Check again" counts it instead".
  - Changed: the updated-only outline became the Greenhouse-only scenario (Ashby row removed, no `updatedAt`); Ashby added to "A source with no fallback field ..."; "The 2000-01-01 lower bound compares WAT calendar dates" (rows at 1999-12-31T23:00Z and offset-less); "An invalid published value" now uses Greenhouse ISO values; "up to 24 hours ahead" uses epoch seconds; "An invalid epoch value" renamed to milliseconds; Ashby backfill replaced by Greenhouse `GH-77`; two-sources duplicate uses epoch seconds.
  - Status assertions added (`not_checked`, `checking`, `waiting_to_be_checked`) to the undated, paste and backfill scenarios.
- `check-again-and-worker-key.feature` (36 → 47):
  - Changed: "The action shows one combined count of visible failed and not-checked postings" (was "... never-evaluated ..."; now includes `checking`, `waiting_to_be_checked` and hidden `not_checked` rows); "The action sits at page level, above the tabs, with the same count on every tab" (was "offered on every tab"); "Confirming queues every counted posting ... moves them to checking"; "The action is absent when no visible posting is failed or not checked"; "The ceiling stops a reservation mid-queue ..." (waiting status); "Postings left waiting ..."; "Confirming "Check again" during the cost pause ..." (status and count); "Hidden failed and not-checked postings are not queued"; "A posting already queued by discovery ..." (status `checking`).
  - Replaced: "during the global pause evaluates postings and leaves submission paused" by "during the global pause is accepted and evaluates postings" and "... feeds an automatic Application only after resume" (AC-7.9).
  - New: "Each visible status counts in exactly one of the two counts, or neither"; "A hidden posting counts in neither count, whatever its status"; "The Posting filter does not change the action or its count"; "Confirming with a Posting filter on queues postings outside the filter too"; "The action shows whether or not the worker has the key"; "Queuing keeps the failure kind until the evaluator claims the posting"; "Postings the cost pause stops move from the "Check again" count to waitingToBeCheckedCount"; "When the cost pause ends only visible waiting postings are released"; "With both the global pause and the cost pause on, the cost-pause rule applies"; "Postings waiting for the cost pause are not queued a second time".
- `evaluation-of-hidden-postings.feature` (12 → 15):
  - Changed: "A posting hidden after it was queued but before its model call returns to its state before the attempt" (outline by prior status); discovery and paste scenarios assert `not_checked`.
  - Replaced: "A queued posting that ages past 60 days ..." by "A failed posting queued by "Check again" that ages past 60 days ... returns to failed" and "A not-checked posting ... returns to not checked".
  - New: "A waiting posting found hidden at a cost-pause release stays waiting"; "A posting returned to not checked counts toward "Check again" again once it is visible".
- `settings-apply-to-stored-postings.feature` (19 → 22): never-evaluated fixtures now status `not_checked`; scenario names say "not-checked". New: "A visible not-checked posting is not counted as waiting"; "The "Not checked yet" state reads differently from the failed "Not checked" state"; "A not-checked posting hidden again keeps its status and appears nowhere".
- `hidden-postings-board.feature` (42 → 45): "waitingToBeCheckedCount counts only visible waiting postings" adds `not_checked` and `checking` rows; both all-hidden empty-state scenarios now assert the line has no link and the page has one link (P15). New: "The hidden-count line links to Job criteria whatever the mix of reasons"; "With a Posting filter on, an empty result keeps the filter empty state and the linked hidden-count line"; "The all-hidden empty state does not show while any visible posting exists on another tab".
- `hidden-postings-applications-and-links.feature` (17 → 19). New: "The notice links to Job criteria only for setting-driven reasons"; "The notice link follows the first reason when a setting-driven reason comes first".
- `migration-and-performance.feature` (21 → 22). New: "The migration adds the not_checked status and moves no existing row to it". Changed: "After the migration every existing posting is undated and hidden, and the board explains it" (one link, dates-fill-in text).
- Source line only (no scenario change): `posting-age`, `evaluation-failure-lines`, `role-family-catalog`, `seniority-floor`, `target-families-and-seniority-settings`.

## Spec gaps

- Non-blocking (r1 interpretation): AC-5.4 says the 2000-01-01 bound "compares calendar dates" and gives date-only "2000-01-01" → 1999-12-31T23:00Z as valid. The scenarios read the calendar date in WAT, the only reading consistent with that example, so the earliest valid instant is 1999-12-31T23:00:00Z for every format.
- Non-blocking: AC-3.9 covers samples "already shown for review" only. An Activation Gate sample that was selected but not yet shown, whose posting becomes hidden, is unspecified.
- Non-blocking: when two sources list the same undated requisition with different dates in one run, the scenarios assume the first stored date wins, from AC-5.6's never-overwrite rule.
- r2: copy is final; scenarios cite `copy-deck.md` keys and quote fixed strings. Notice titles for reasons other than older-than-60-days are asserted by their reason phrase plus the "Hidden from your board: " prefix.
- r2: architecture.r1 settles the absent-field rule (both fields required, 400) and names the hidden-count fields (`hiddenCounts`, `recheckableCount`); scenarios still assert counts by meaning. The contract decides the error code when the Manual Application API refuses a hidden posting, and whether a Check again body with unknown fields is ignored or refused.
- Non-blocking (r2): the AC-7.4 "queued" number for a non-Operator before slice D is the number moved to waiting (AC-7.5).
- r3: the non-Operator toast is `postings.checkAgain.toast.waiting`, asserted by key reference only (singular and plural forms). `copy-deck.r1.md` is not present in this worktree at r3, so the key has no text yet; scenarios do not quote it. The contract's interim fallback to `postings.checkAgain.toast.queued` no longer satisfies these scenarios.
- r4: the r3 note above is superseded. `copy-deck.r1.md` is present; the waiting toast stays asserted by key, and the waiting notice and `posting_hidden` message are quoted from the deck.
- r3: the r2 open points on the Manual Application error code and unknown Check again body fields are settled by the contract (409 `posting_hidden`; strict body, 400).
- r5: Q-6 and Q-7 are settled by P16 and P17 (orchestrator defaults; the owner may change them). If the owner reverses P16, the remote-board outline in `posted-date.feature` returns to `not_checked`. If the owner widens the pre-filter (backlog "Widen the pre-filter for opted-in families"), the skipped-title outlines in `role-family-catalog.feature` and `hidden-postings-board.feature` change.
- r6: P18 settles Q3-3 (orchestrator default; the owner may change it). The AC-3.10 failure-list assertion in `hidden-postings-applications-and-links.feature` passes only once Q3-2 is repaired or the PM rewords AC-3.10; if the PM keeps Application failures on hidden postings listed, that assertion changes to list both Applications.
- r7: PRD Open question 22 (timestamp of entering `checking`) is unresolved and blocks the Architect and Backend; scenarios describe behaviour only. An invitee's hidden stuck posting stays `checking` until EPIC-0002 slice C (no run recovers invitee rows and Check again ignores hidden postings); the PRD accepts this and no scenario asserts otherwise.
