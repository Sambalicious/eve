# Gherkin responsibility map: apply anyway, bounds and consent (contract v1.24.0)

Owner: Backend Engineer (contract task). Covers every scenario in `gherkin/apply-anyway.feature` (98, by line) and every scenario amended in `gherkin/SUMMARY.md` "Revision r-AA". Endpoint and rule names refer to `api-contract.md` "Apply anyway: bounds and consent (v1.24.0)". Test columns are `pending` until the implementation and QA tasks fill them.

Responsibility: **BE** backend only, **FE** frontend only, **Both** (a backend rule and a UI behaviour; each side tests its half).

Test layers:
- **BE-unit**: Vitest `*.spec.ts`, no I/O (`isOverridableDecision`, decision equality, `applies`/`notAppliesReason`, email rendering, contract schemas in `packages/contracts`).
- **BE-http**: Vitest + Supertest against the real Nest app and Testcontainers Postgres (`apps/api/test/*.int-spec.ts`): status, body shape, exact messages.
- **BE-int**: Vitest + Testcontainers: persistence, the three submission checks, locks and races, migration.
- **FE-comp**: Vitest + Testing Library + MSW handlers derived from the contract (`apps/web`).
- **E2E**: Playwright journey on the integrated candidate (QA-authored, step [5e]).
- **Manual**: reviewer reads an artifact.

| Line | Scenario | Resp. | Endpoint or frontend responsibility | Layer | Test path and case | Observed |
|---|---|---|---|---|---|---|
| 44 | An overridable posting offers "Prepare documents anyway" | Both | BE: `JobPostingDetail.applyAnyway` non-null with the decision. FE: shows `C-AA-1` and the reason line from it | BE-http, FE-comp | pending | pending |
| 59 | Confirming the dialog creates an Application with the override | Both | `POST /v1/applications` step 11, stored decision; FE navigates to detail with badge | BE-http, BE-int, E2E | pending | pending |
| 78 | Unverified rules with violated industry stay overridable | BE | `violatedRules` counts `violated` only; `applyAnyway.decision.violatedRules = ["industry"]` | BE-unit, BE-http | pending | pending |
| 88 | Exclusion with a violated rule outside {industry, location} is not overridable | Both | create step 6 `409 override_not_allowed` (7 examples); `applyAnyway: null`; FE hides button | BE-http, FE-comp | pending | pending
| 88 (D-A18) | A location exclusion is overridable for a manual application only | Both | `isOverridableDecision` accepts `{location}` and `{industry, location}`; `applyAnyway` non-null; create 201 with the override; `manualOnly` true and the queue route refuses; FE uses `C-AA-50` to `C-AA-52` | BE-unit, BE-http, BE-int, FE-comp | pending | pending |
| 110 | Exclusion with a rule unknown to the check is not overridable | BE | `violatedRules` free-string array; step 6 | BE-http | pending | pending |
| 120 | A skip that is not a weak Match is not overridable | Both | step 6 for `technology_mismatch`, `unsupported_application_system`; `applyAnyway: null` | BE-http, FE-comp | pending | pending |
| 135 | Not-software-role posting refused as hidden | BE | step 3 `409 posting_hidden` | BE-http | pending | pending |
| 142 | Posting still being checked or couldn't be checked | Both | step 4 `409 application_not_eligible` incl. `not_checked`; `applyAnyway: null` | BE-http, FE-comp | pending | pending |
| 159 | Hidden overridable posting refused with posting_hidden | BE | step 3 before step 6 | BE-http | pending | pending |
| 167 | Refusing an override leaves an existing Application unchanged | BE | step 6 writes nothing (pay used since D-A18) | BE-int | pending | pending |
| 176 | Claimed overridable decision for a non-overridable posting | BE | step 6 before step 8 (pay used since D-A18) | BE-http | pending | pending |
| 185 | Override never changes posting status, reason, rank or tab | BE | create writes only `application` | BE-int | pending | pending |
| 194 | Ranked posting creates a normal Application, no acknowledgement | Both | step 5, `override: null`; FE shows `C-DOC-11`, no dialog | BE-http, FE-comp | pending | pending |
| 209 | Skipped posting without acknowledgement refused | BE | step 7 `409 override_acknowledgement_missing` | BE-http | pending | pending |
| 216 | Industry-only exclusion without acknowledgement refused | BE | step 7 | BE-http | pending | pending |
| 223 | Acknowledgement differing from current decision refused | BE | step 8 `409 override_decision_changed` (4 examples) | BE-http | pending | pending |
| 237 | Acknowledgement with a different violated rule set refused | BE | step 8, set equality | BE-unit, BE-http | pending | pending |
| 244 | Decision changes while the dialog is open; page reloads | Both | BE step 8; FE closes dialog, refetches posting, panel `C-AA-9` | FE-comp, E2E | pending | pending |
| 255 | After a refused change the Candidate confirms the new reason | Both | new `applyAnyway.decision` echoed; stored | FE-comp, BE-http | pending | pending |
| 263 | Posting became ranked before Confirm | Both | step 5, `override: null`; FE toast `C-AA-14` | BE-http, FE-comp | pending | pending |
| 274 | Override stores time and decision from the locked read | BE | `override_created_at`, four `override_*` columns | BE-int | pending | pending |
| 283 | Whether an override applies follows the current decision | BE | `override.applies`, `notAppliesReason` (12 examples) | BE-unit, BE-http | pending | pending |
| 306 | Queued override still matching passes all three checks | BE | claim, pre-attempt, pre-click "submittable" | BE-int | pending | pending |
| 318 | Posting became ranked: submitted as ranked | BE | submittable via ranked | BE-int | pending | pending |
| 329 | Override no longer applying dropped at each check | BE | each check drops to documents ready, `detail: override_mismatch`; cap unchanged (9 examples, each check on its own: CR-AA-07) | BE-int | pending | pending |
| 354 | Industry-only override dropped when another rule is added | BE | set comparison at claim | BE-int | pending | pending |
| 364 | Override whose posting becomes hidden dropped at claim | BE | visibility at claim, `detail: hidden` | BE-int | pending | pending |
| 376 | Ranked, then different reason, then overridden reason | BE | comparison, not a latch | BE-int | pending | pending |
| 392 | Dropped override keeps documents, answers and override | BE | drop keeps rows and `override_*`; event logged; no cap slot | BE-int | pending | pending |
| 405 | Drop at pre-click frees the claimed cap slot | BE | `markSubmitting` drop undoes claim | BE-int | pending | pending |
| 418 | Every non-submittable queued Application returns to documents ready | BE | drop rule for no-override Applications (6 causes incl. `checking` at claim), `detail` per table | BE-int | pending | pending |
| 439 | Dropped Application no longer blocks deciding again | Both | `applyAnyway` non-null (markable: state null); FE shows button | BE-http, FE-comp | pending | pending |
| 449 | Decision changes and changes back before a check | BE | comparison at check time | BE-int | pending | pending |
| 459 | Deciding again replaces the stored decision | BE | create step 10 replaces, new `createdAt` | BE-http, BE-int | pending | pending |
| 471 | Legacy override never applies | BE | `notAppliesReason: legacy_no_decision`, stored fields null | BE-http | pending | pending |
| 480 | Hidden legacy override reports hidden first | BE | reason order | BE-unit | pending | pending |
| 488 | Legacy override on a visible ranked posting applies | BE | applies via ranked (N1) | BE-unit, BE-http | pending | pending |
| 496 | Queued legacy override dropped at the next check | BE | claim drop | BE-int | pending | pending |
| 507 | Legacy override shows date and no-longer-applies alert | Both | BE `override`, `posting`; FE `C-AA-18`, `C-AA-20` with `C-AA-39` per design (Gherkin quotes `C-AA-21`: see note 1) | FE-comp | pending | pending |
| 517 | No migration backfills a decision | BE | migration 0026 legacy move, decision columns null | BE-int | pending | pending |
| 525 | Usual submission rules hold for an applying override | BE | cap, pauses, gate, switch, duplicate, same company, redirect (8 examples) | BE-int | pending | pending |
| 547 | Application with an override cannot be made a sample | BE | `POST …/sample` `409 sample_not_allowed` (4 examples) | BE-http | pending | pending |
| 565 | Application whose posting is not ranked cannot be a sample | BE | same refusal (3 examples) | BE-http | pending | pending |
| 580 | Ranked, no override, can still be a sample | BE | unchanged path | BE-http | pending | pending |
| 588 | Approving a sample whose posting became excluded | Both | `result: excluded`; FE `C-SAMPLE-3` | BE-http, FE-comp | pending | pending |
| 599 | Approving a sample whose posting is no longer ranked | Both | `result: not_ranked`; FE `C-AA-36` + `C-SAMPLE-10` | BE-http, FE-comp | pending | pending |
| 616 | Approving a sample with an override submits nothing | BE | `result: not_allowed`, `counts: false` | BE-http | pending | pending |
| 626 | Sample whose posting stops being ranked is not clicked | BE | sample pre-click check, `sample_posting_dropped` | BE-int | pending | pending |
| 637 | Preparing samples picks ranked eligible postings only | BE | `POST /v1/samples/prepare` skips overrides | BE-int | pending | pending |
| 652 | Dialog names the reason and states automatic sending | FE | B2 from `applyAnyway.decision` snapshot | FE-comp | pending | pending |
| 670 | Cancel closes the dialog and sends nothing | FE | no request | FE-comp | pending | pending |
| 679 | Confirm sends the acknowledgement of the decision shown | FE | body `acknowledgement.decision` = snapshot | FE-comp | pending | pending |
| 686 | Confirm disabled while pending | Both | FE ignores presses; BE idempotent step 10 / unique index | FE-comp | pending | pending |
| 695 | Network failure keeps the dialog open with retry | FE | inline `C-ERR-2` + `C-AA-13` | FE-comp | pending | pending |
| 705 | Application and Submission expose the override | BE | `override` on both schemas | BE-http | pending | pending |
| 712 | No override exposes a null override | BE | `override: null` | BE-http | pending | pending |
| 720 | Every list marks an override | Both | BE `override` on list, Blocked, Uncertain rows; FE badge `C-AA-15` | BE-http, FE-comp | pending | pending |
| 734 | Detail names the overridden reason and date | FE | `C-AA-17` with `C-AA-19` from stored fields | FE-comp | pending | pending |
| 741 | Badge stays when override no longer applies | FE | badge from `override !== null` | FE-comp | pending | pending |
| 747 | Detail says when an override no longer applies | Both | BE `applies`, `notAppliesReason`, `posting`; FE alert show rule (8 examples; `hidden` body is `C-AA-38` per design, note 1) | BE-http, FE-comp | pending | pending |
| 770 | No alert while the override applies | FE | show rule | FE-comp | pending | pending |
| 778 | Override on a visible ranked posting: applies, no alert | Both | BE applies via ranked; FE no alert | BE-http, FE-comp | pending | pending |
| 794 | No alert past the queue | FE | show rule on submission state | FE-comp | pending | pending |
| 813 | No override: no badge, line or alert | FE | `override: null` | FE-comp | pending | pending |
| 821 | Minimal record shows no override marks | Both | BE clears fields, `override: null`; FE minimal view | BE-int, FE-comp | pending | pending |
| 829 | Confirmed and Blocked emails carry the Override fact line | BE | `renderConfirmed`, `renderBlocked` `C-AA-32` (4 examples, HTML and text) | BE-unit, BE-int | pending | pending |
| 844 | Daily summary marks override lines in every section | BE | `C-AA-34` on Submitted, Uncertain, Failures, Skipped | BE-unit, BE-int | pending | pending |
| 857 | Daily summary lists a dropped override with `C-AA-35` | BE | event `detail` → reason | BE-int | pending | pending |
| 865 | Emails naming no Application are unchanged | BE | cost-pause, access-request, cap emails | BE-unit | pending | pending |
| 877 | No override: no marker | BE | renderers | BE-unit | pending | pending |
| 888 | Remove from queue offered for every queued Application | FE | button when `submission.state === "queued"` and details exist (5 examples) | FE-comp | pending | pending |
| 904 | Not offered outside the queued state | FE | same rule (7 examples) | FE-comp | pending | pending |
| 920 | Removing returns to documents ready and keeps everything | Both | `POST …/remove-from-queue` row 4, `queue_removed` event; FE dialog `C-AA-25`, toast `C-AA-29` | BE-http, BE-int, E2E | pending | pending |
| 933 | Removed Application never submitted, no cap slot | BE | state null is not claimable | BE-int | pending | pending |
| 944 | Daily summary doesn't list a removed Application | BE | summary ignores `queue_removed` | BE-int | pending | pending |
| 952 | Cancel on the remove dialog leaves it queued | FE | no request | FE-comp | pending | pending |
| 959 | Removing after the claim refused | Both | row 5 `409 application_state_conflict`; FE toast `C-AA-30`, refetch | BE-http, FE-comp | pending | pending |
| 973 | Remove and claim racing never both succeed | BE | both lock the row `FOR UPDATE` | BE-int | pending | pending |
| 981 | Removing in any other state refused | BE | row 5 (6 examples) | BE-http | pending | pending |
| 997 | Second removal answers with the current state | BE | row 3 `200`, one event | BE-http | pending | pending |
| 1004 | Remove works while automation is paused | BE | no pause check (2 examples) | BE-http | pending | pending |
| 1017 | Removed Application re-queued only by existing path | Both | `POST …/queue` unchanged; FE offers no queue control | BE-http, FE-comp | pending | pending |
| 1025 | Removed Uncertain fresh attempt keeps one fresh attempt | BE | `attempt_number` kept | BE-int | pending | pending |
| 1035 | Unauthenticated removal refused | BE | global guard `401` | BE-http | pending | pending |
| 1046 | "Anyway" marks an existing unsent Application | BE | create step 10 (5 examples) | BE-http, BE-int | pending | pending |
| 1064 | Queued Application marked by "anyway" then sent | BE | submittable after marking | BE-int | pending | pending |
| 1074 | Existing Application past the queue blocks the override | Both | step 9 `409 override_application_state`; `applyAnyway: null` (10 examples) | BE-http, FE-comp | pending | pending |
| 1097 | Ranked posting with an Application offers no action | Both | `applyAnyway: null`, `applicationId` set; FE hides both buttons | BE-http, FE-comp | pending | pending |
| 1105 | "Anyway" twice keeps one Application and one override | BE | step 10 no-op on equal stored decision | BE-int | pending | pending |
| 1117 | Deleting details clears every override field | BE | `delete-details` and `retention.daily` (2 examples) | BE-int | pending | pending |
| 1128 | Hidden refusal shows the hidden message | FE | panel with `posting_hidden` message, no generic toast | FE-comp, E2E | pending | pending |
| 1137 | Every refusal shows its own message | FE | panel per code (5 examples) | FE-comp | pending | pending |
| 1152 | Contract lists every create refusal and drop reason | BE | this contract: order-of-checks table and drop `detail` table | Manual (contract review) | pending | pending |
| 1159 | Mock create handler decides from posting and acknowledgement | FE | MSW handler uses `isOverridableDecision`, `overrideDecisionsEqual` (6 examples) | FE-comp | pending | pending |
| 1174 | Create racing a criteria save | BE | criteria lock order (2 examples) | BE-int | pending | pending |
| 1186 | Release notes describe rollback behaviour | Both | release notes text from contract "Migration" (BE writes, note 2) | Manual | pending | pending |
| 1195 | Unauthenticated create refused | BE | global guard `401` | BE-http | pending | pending |
| 1202 | Another Candidate cannot remove this Candidate's Application | BE | remove row 1 `404` (not guarded, so ownership answers first) | BE-http | pending | pending |

## Amended existing scenarios (r-AA)

| File:line | Scenario | Resp. | Responsibility | Layer | Test | Observed |
|---|---|---|---|---|---|---|
| match-and-ranking.feature:85 | Weak-Match postings are never submitted to fill unused cap slots | BE | no-override Application not submittable unless ranked | BE-int | pending | pending |
| eligibility.feature:278 | Any single violated rule excludes the posting | BE | unchanged exclusion; no override precondition | BE-int | pending | pending |
| daily-cap-and-duplicates.feature:181 | A queued posting that has closed is dropped | Both | drop to documents ready, `detail: closed`; summary "posting closed"; FE badge "Prepared for you" and `C-AA-40` (note 3 on the posting line) | BE-int, FE-comp | pending | pending |
| daily-cap-and-duplicates.feature:194 | A queued posting is evaluated again before it is submitted | BE | drop to documents ready, `detail: not_ranked` | BE-int | pending | pending |
| daily-cap-and-duplicates.feature:270 | Fresh attempt dropped when the posting has closed | BE | drop keeps `attempt_number` (1) | BE-int | pending | pending |
| notifications.feature:104 | Daily summary lists a closed queued posting as "posting closed" | BE | no-override drop reason | BE-int | pending | pending |
| EPIC-0004 criteria-decision.feature:355 | Criteria save moves a queued posting out of Ranked; dropped at submission | BE | drop to documents ready, no model call | BE-int | pending | pending |
| EPIC-0004 re-decision-on-save.feature:158 | Queued Application no longer ranked dropped before submission | BE | same | BE-int | pending | pending |
| EPIC-0004 technology-extraction.feature:107 | Criteria save moves a queued posting out of Ranked | BE | same, `technology_mismatch` | BE-int | pending | pending |
| EPIC-0006 hidden-postings-applications-and-links.feature:134 | Queued Application whose posting becomes hidden is dropped | BE | drop to documents ready, `detail: hidden` | BE-int | pending | pending |
| EPIC-0006 hidden-postings-applications-and-links.feature:143 | Queued Application that ages past 60 days is dropped | BE | same | BE-int | pending | pending |

Existing tests that assert `not_submitted` after a posting drop (`apps/api/test/submission.int-spec.ts` "a queued posting that has since been excluded…" and the SEC-017 pre-click drop cases, `qa-gate-gaps.epic-0006.int-spec.ts`) assert the superseded behaviour. They change only through QA under these amended scenarios, not to make the candidate pass.

## Notes (not blockers)

1. Lines 507 and 747: the Gherkin quotes `C-AA-21` for the legacy and hidden alert bodies; design r1 and the copy deck pick `C-AA-39` and `C-AA-38` by `notAppliesReason`. The contract supplies `notAppliesReason`, so either reading is implementable. Frontend follows the design; QA should assert the design's key. Route to the Gherkin writer for a wording fix.
2. Line 1186 and AA-7.6: the PRD says an older image "ignores the new override fields". That is true only because migration 0026 moves `candidate_override_at` to `override_created_at`; the release notes must say so (contract "Migration").
3. `daily-cap-and-duplicates.feature:181` still asserts the posting line "Dropped: the Job Posting closed before a slot opened." That is a posting line, unchanged by this contract (design r1: `C-SKIP-7` stays a posting line).
4. Sample approve with an override on a ranked posting (line 616) has no result slot in the design; the contract answers `not_allowed` and suggests `C-AA-37` as the result line. Designer to confirm.
