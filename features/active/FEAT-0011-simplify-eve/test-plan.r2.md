# EPIC-0011 test plan r2 (QA test author, response to test-plan.r1.md)

Scope: TD-RW1 / Q-03 re-baseline of the legacy EPIC-0007/0008/0009 feeds journeys, the gap scenarios, and B1-P02. Test files only; no product code. Branch `epic-0011/qa`, merged with the candidate `epic-0011/simplify-eve` at `b83c333e`.

## TD-RW1: rewritten to the one-step confirm

The shared copy files carry every changed string, so a later rename is one edit: `support/phase3-copy.ts`, `stack-feed-copy.ts`, `explanatory-help-copy.ts`, `hiring-links-copy.ts`, `copy.ts`, `b1-copy.ts`.

Page objects (`support/hiring-phase3-page.ts`, `stack-feed-page.ts`, `hiring-page.ts`): `confirmStep()` is the "Confirm you may use these feeds" group, `confirmButton()` is its "I confirm" button. `verifyMissingButton()` and `recordButton()` stay as aliases of `confirmButton()`, so a flow that used to "Record permitted use" now confirms through the shared step, and its dialog (`dialog()`, `saveVerification()`) is the same date-and-basis dialog. Note that one confirm records every unconfirmed list: a journey that confirms through the UI now leaves both lists recorded.

Behaviour changes the rewritten journeys assert:
- the per-section "You haven't recorded permitted use" panel is gone; an unconfirmed section says "No ... alert feeds yet" plus "Confirm above to add feeds.", with no form;
- after a save, focus moves to the first form (the Alert feeds' Feed URL field), not to the Hiring section's;
- the Hiring posts and Posts from your field empty states are one state ("... appear here once you set up job alerts") whether the list is unconfirmed or has no feeds, with the single action "Set up alerts", which opens that section and focuses its heading;
- strings: "Hiring alert feeds", "Confirmed on {date}", "Update your confirmation for ...", dialog title "Confirm you may use these feeds", submit "I confirm", "Confirmation saved.", the other-list errors.

Counts are in the hand-off TL;DR and in `superseded-scenarios.md` (skipped scenarios).

## Gap scenarios (new tests)

| Scenario | Test |
|---|---|
| NAV:129 Needs you disappears once the last item is resolved | e2e `simplify-eve.gaps.e11.spec.ts` NAV:129 (the older plain-Draft test in the nav spec is retitled NAV:129x) |
| BRD:273 signed out sent to sign in | e2e gaps BRD:273 (asserts `next=/applications`) |
| ST:65 Unverified stays a rule label, not a status | e2e gaps ST:65 |
| ST:202 daily summary uses the new posting words | API unit `apps/api/test/qa-epic-0011-st202-summary-words.spec.ts`. **Red on the candidate: the email still has a "Skipped" heading and "N skipped" summary line.** See the finding below |
| ONB:144 every Improve item Done still shows the list and Hide this list | e2e gaps ONB:144 |

### Finding: ST:202 fails on the candidate
`renderDailySummary` (`apps/api/src/notification/email-content.ts`) renders a "Skipped" section and a "N skipped" summary line for ruled-out postings. status-words.r1.feature ST:202 / AC-4.6 requires "Not a match" and no "Skipped" or "Excluded" for postings. The existing `daily-summary*` and `hiring-links` suites assert the old wording and were run unedited (UPG:104), so changing the email needs those expectations updated at the same time. BLOCKER[backend-engineer] with BLOCKER[gherkin-writer] to confirm AC-4.6 outranks "existing suites unedited" for this one email.

## UPG:60 cannot be set up in the stack

UPG:60 ("a non-Operator with a future automation item gets Needs you, with Advanced off") needs a non-Operator Application in submission state `blocked` or `uncertain` (or a pending sample). In the real stack no route lets a non-Operator reach those states (every submission route answers 409 `feature_not_yet_available`; only the worker, running for the Operator, writes them). The state can only be seeded in the database, and the page then cannot show it: the Blocked and Uncertain pages call `/v1/submissions*`, which also answers 409 for that user (BLOCKER F-02 / Q-01 in test-plan.r1.md). The Needs-you count itself is covered by the Operator in NAV:98 x3 and NAV:122, and by the web unit test on the same derivation. An e2e for the non-Operator needs the F-02 decision first.

## B1-P02

Made deterministic. It now registers waits for both list reads that Not a match makes (skipped and excluded_family), requires 200, and requires the section to leave `aria-busy` before it asserts. The failure mode was asserting while the page still read "Loading…".

## Not chased (Frontend fixing in parallel)

NAV:89 / NAV:88 account-menu Data and privacy, ADV:141, copy audit F-03, and stale tab-name and old-submission-words copy. Strings stay in the shared copy files.

## After FE waves 2 and 3 (candidate `75defa94`)

Selectors and strings updated in the shared copy file (`support/epic-0011-copy.ts`): the Needs you card link is "See what needs you" (BRD:41); the Application detail holds its documents in a "Documents" region and the breadcrumb link is Applications (BRD:249, M4); a non-Operator on an automation page after Turn on Advanced sees the single note "Automatic applying isn't available on your account yet." (ADV:141 now has an Operator variant that asserts the page content and a non-Operator variant that asserts the note and no load error; this is the F-02 decision). NAV:88 now passes without edits.

Full e2e run on this candidate before the four fixes above: 619 passed, 8 skipped (5 `wizard-step3.b1`, skipped on main as well, and the 3 superseded scenarios), 4 failed (the four above, all test defects); after the fixes the 121 EPIC-0011 journeys pass (120 + the Operator variant rerun). API int `qa-epic-0011-*` 98/98. ST:202 (`qa-epic-0011-st202-summary-words.spec.ts`, 2 tests) is still red: the daily summary email still renders "Skipped" and "N skipped". The copy audit (`pnpm --filter @eve/e2e test`) was not rerun for this final state.
