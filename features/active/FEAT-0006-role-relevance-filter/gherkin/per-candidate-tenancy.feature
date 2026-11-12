# Source: EPIC-0006 prd.r2.md — Revision r2 (per-Candidate tenancy); Acceptance criteria AC-1.5, AC-1.6, AC-1.7,
#   AC-1.8, AC-2.1, AC-3.1 to AC-3.4, AC-3.7 to AC-3.10, AC-4.1 to AC-4.4, AC-5.1, AC-5.6, AC-5.8, AC-7.1, AC-7.3 to
#   AC-7.5, AC-7.10. New in r2.
# Tenancy follows EPIC-0002 A1 on main (migrations 0016 to 0019, forced RLS, per-Candidate candidate posting rows):
#   - Shared posting facts: title, role family, seniority marker, posted date and basis, pre-filter skip.
#   - Per Candidate: Job criteria (including target Role families and seniority floor), posting status (including
#     "not_checked"), failure kind, Match evidence, and every count on the Job Postings page.
#   - Hidden is computed per Candidate from the shared facts and that Candidate's Job criteria.
#   - Until EPIC-0002 slice C, discovery runs as the Operator. Until slice D, only the Operator's postings are evaluated
#     (EPIC-0002 D13) and the spend ceiling is installation-wide.
# Personas match EPIC-0002 gherkin: Ada Okafor is the Operator; Kofi is an invited Candidate who completed onboarding.
# Copy keys are copy-deck.md's. All model calls go to the model gateway fake (AC-7.8); no live spend.
# r3 (api-contract.md v1.18.0): request bodies are strict (an unknown field, including a Candidate id, is 400
#   "bad_request" and nothing changes). A Manual Application from a posting hidden for the session Candidate is 409
#   "posting_hidden". "Check again" answers "queued" and "movedTo"; for a non-Operator "movedTo" is
#   "waiting_to_be_checked" and the dashboard shows the toast postings.checkAgain.toast.waiting (copy-deck.r1.md; asserted
#   by key only). The posted date "basis" is the contract's "postedDateKind".
# r4 (api-contract.r1.md, copy-deck.r1.md): the 409 "posting_hidden" message is api.error.posting_hidden.
#   "GET /v1/job-postings" carries "waitingReason": null when "waitingToBeCheckedCount" is 0, "cost_pause" for the
#   Operator, "checks_not_enabled" for every other Candidate until EPIC-0002 slice D. The Ranked tab waiting notice
#   is postings.waitingNotice.text for "cost_pause" and postings.waitingNotice.textInvitee for "checks_not_enabled",
#   each followed by the link "See them" (postings.waitingNotice.link); no notice for null.
# Unless stated: migration "0020-role-relevance" has run on a test database; today in WAT is 2026-10-24; every posting
#   is dated 2026-10-20 with basis "published"; Ada's and Kofi's Job criteria are the EPIC-0006 defaults; the Career
#   Profile is approved; the global and cost pauses are off; the installation ceiling is USD 50.00.

# B1 copy (EPIC-0002 slice B1, copy-deck.r6.md "B1 interim", Copywriter 05a2881; design-spec.r6.md "B1 interim Settings",
#   Designer 498caad). In steps below, the Job criteria strings read as B1 renames them; each changed step carries a
#   "was" note. Legend "Role families" is "Families on your board" (settings.jc.b1.families.legend); legend "Seniority"
#   is "Entry-level roles on your board" (settings.jc.b1.seniority.legend); button "Save changes" is "Save job criteria"
#   (settings.jc.b1.save); toast "Saved." is "Job criteria saved." (settings.jc.b1.saved). Behaviour is unchanged.
#   B2 removes the Job criteria section (EPIC-0002 design-spec.r6.md F23); these scenarios are then superseded again.
#   Scenarios B1 contradicts in behaviour carry @superseded-by-B1 and are not renamed.

Feature: Role relevance follows each Candidate's own Job criteria
  As a Candidate of this installation, the Operator or an invitee
  I want my target families, seniority floor, hidden postings, counts and "Check again" to be mine alone
  So that my board reflects my settings and another Candidate's choices never change it

  Background:
    Given migration "0020-role-relevance" has run and Ada is the Operator
    And Kofi is an active Candidate who has completed onboarding
    And today in WAT is 2026-10-24
    And the model gateway fake records every call and every spend reservation

  # ── Happy path: per-Candidate settings (AC-1.5, AC-1.6, AC-2.1) ──

  @happy @AC-1.6 @AC-2.1
  Scenario: A Candidate who never edited Job criteria starts with the default families and floor
    Given Kofi has never edited Job criteria
    When Kofi opens the Job criteria section in Settings
    # B1 copy (05a2881): was Then exactly the nine default "Role families" are checked
    Then exactly the nine default "Families on your board" are checked
    # B1 copy (05a2881): was And "Seniority" shows "Hide intern, junior, graduate and entry-level roles" selected
    And "Entry-level roles on your board" shows "Hide intern, junior, graduate and entry-level roles" selected

  @happy @AC-1.5 @AC-4.1
  Scenario: A family save changes only the saving Candidate's Job criteria
    When Kofi checks "Data and ML" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And Kofi's stored target Role families are the defaults plus "data_ml"
    And Ada's stored target Role families are still the defaults

  @happy @AC-2.1 @AC-4.1
  Scenario: A seniority save changes only the saving Candidate's floor
    # B1 copy (05a2881): was When Ada selects "Show all levels" under "Seniority" and saves the Job criteria section
    When Ada selects "Show all levels" under "Entry-level roles on your board" and saves the Job criteria section
    Then Ada's stored seniority floor is "show all levels"
    And Kofi's stored seniority floor still hides entry levels

  @happy @AC-4.1 @AC-4.2
  Scenario: One Candidate's save leaves the other Candidate's board, statuses and spend unchanged
    Given Ada and Kofi both hold the posting "Senior Data Engineer at Initech" with role family "data_ml"
    And Ada's row is ranked and Kofi's row is "not_checked"
    And Ada's Job Postings list for tab "all" is recorded
    When Kofi checks "Data and ML" and saves the Job criteria section
    Then Ada's Job Postings list for tab "all" equals the recorded list
    And Ada's row is still ranked and Kofi's row is still "not_checked"
    And the model gateway fake recorded no call and no spend reservation

  # ── Hidden is per Candidate (AC-1.7, AC-3.1) ────────────────

  @happy @AC-1.7 @AC-3.1 @AC-4.4
  Scenario: The same posting is hidden for one Candidate and visible for another
    Given Ada and Kofi both hold the ranked posting "Senior Data Engineer at Initech" with role family "data_ml"
    And Kofi's target Role families are the defaults plus "data_ml"
    When Ada and Kofi each open the All tab
    Then Kofi's All tab lists "Senior Data Engineer at Initech"
    And Ada's All tab does not list it
    And Ada's hidden-count line counts it as an off-target role

  @happy @AC-2.2 @AC-3.1
  Scenario: The seniority floor hides a posting only for the Candidate whose floor hides entry levels
    Given Ada and Kofi both hold the ranked posting "Junior Frontend Developer at Hooli" with role family "senior_frontend"
    And Kofi's seniority floor is "show all levels"
    When Ada and Kofi each open the Ranked tab
    Then Kofi's Ranked tab lists "Junior Frontend Developer at Hooli"
    And Ada's Ranked tab does not list it

  @happy @AC-3.1
  Scenario: Undated and over-60-day postings are hidden for every Candidate who holds them
    Given Ada and Kofi both hold the ranked posting "Senior Frontend Engineer at Contoso" with no posted date
    And Ada and Kofi both hold the ranked posting "Staff Frontend Engineer at Umbrella" posted 2026-08-01
    And Kofi's target Role families include every family and his floor is "show all levels"
    When Ada and Kofi each open the All tab
    Then neither All tab lists "Senior Frontend Engineer at Contoso" or "Staff Frontend Engineer at Umbrella"

  # ── Counts cover only the session Candidate (AC-3.2, AC-3.4, AC-7.10) ──

  @happy @AC-3.2 @AC-3.4 @AC-7.10
  Scenario: Every count on the Job Postings page covers only the session Candidate's postings
    Given Ada holds 5 visible ranked postings, 2 visible "waiting_to_be_checked" postings, 3 visible "evaluation_failed" postings and 4 off-target postings
    And Kofi holds 9 visible ranked postings, 1 visible "waiting_to_be_checked" posting, 6 visible "not_checked" postings and 7 undated postings
    When Ada requests the Job Postings list with tab "all"
    Then "totalCount" is 10
    And "waitingToBeCheckedCount" is 2
    And the "Check again" count is 3
    And the hidden counts are off-target 4, below seniority floor 0, undated 0, older than 60 days 0

  @happy @AC-3.2 @AC-3.4 @AC-7.10
  Scenario: The second Candidate's counts exclude the Operator's postings
    Given Ada holds 5 visible ranked postings, 2 visible "waiting_to_be_checked" postings, 3 visible "evaluation_failed" postings and 4 off-target postings
    And Kofi holds 9 visible ranked postings, 1 visible "waiting_to_be_checked" posting, 6 visible "not_checked" postings and 7 undated postings
    When Kofi requests the Job Postings list with tab "all"
    Then "totalCount" is 16
    And "waitingToBeCheckedCount" is 1
    And the "Check again" count is 6
    And the hidden counts are off-target 0, below seniority floor 0, undated 7, older than 60 days 0

  @empty-state @AC-3.4 @AC-3.6
  Scenario: A Candidate who holds no postings sees the first-run state even when the other Candidate's board is all hidden
    Given Ada holds 2,222 undated postings
    And Kofi holds no posting
    When Kofi opens the Ranked tab
    Then the empty state shows "No Job Postings yet"
    And the board shows no hidden-count line
    And the "Check again" action is unavailable

  @happy @AC-3.3
  Scenario: Rank numbers are computed over each Candidate's own visible ranked postings
    Given Ada and Kofi both hold these ranked postings in this Ranked tab order:
      | posting                             | role family     |
      | Senior Data Engineer at Initech     | data_ml         |
      | Senior Frontend Engineer at Acme    | senior_frontend |
      | Senior Backend Engineer at Umbrella | backend         |
    And Kofi's target Role families are the defaults plus "data_ml"
    When Ada and Kofi each open the Ranked tab
    Then Kofi's Ranked tab shows "Senior Data Engineer at Initech" with rank 1 and "Senior Frontend Engineer at Acme" with rank 2
    And Ada's Ranked tab shows "Senior Frontend Engineer at Acme" with rank 1 and "Senior Backend Engineer at Umbrella" with rank 2

  @happy @AC-3.7
  Scenario: The Posting filter panel lists the session Candidate's target families
    Given Kofi's target Role families are the defaults plus "data_ml" minus "mobile"
    When Kofi opens the "Role family" panel on "/postings"
    Then the panel lists "Data and ML" and does not list "Mobile"
    When Ada opens the "Role family" panel on "/postings"
    Then the panel lists "Mobile" and does not list "Data and ML"

  # ── Detail, Applications and summary (AC-3.8 to AC-3.10) ────

  @happy @AC-3.8
  Scenario: The hidden notice on a detail page follows the session Candidate's Job criteria
    Given Ada and Kofi both hold the ranked posting "Senior Data Engineer at Initech" with role family "data_ml"
    And Kofi's target Role families are the defaults plus "data_ml"
    When Ada opens the posting's detail page by direct link
    Then it shows "Hidden from your board: off-target role, not one of your role families." (postingDetail.hidden.reason.off_target)
    When Kofi opens the posting's detail page by direct link
    Then it shows no hidden notice
    And it shows Kofi's rank for the posting

  @sad @AC-3.9
  Scenario: A Manual Application cannot be created for a Candidate from a posting hidden for that Candidate
    Given Ada and Kofi both hold the posting "Staff Frontend Engineer at Umbrella" with apply mode "manual" and role family "senior_frontend"
    And Kofi's target Role families do not include "senior_frontend"
    When Kofi sends a signed-in request with a valid CSRF token to create a Manual Application for that posting
    Then the response is 409 "posting_hidden" with the message "This Job Posting is hidden from your board. Eve won't start a new Application or sample from it. Reload the page to see why." (api.error.posting_hidden)
    And Kofi has no Manual Application for that posting
    And Ada's detail page for that posting still offers the start-Manual-Application action

  @happy @AC-3.10
  Scenario: The Operator's daily summary leaves out postings hidden for the Operator, whatever another Candidate targets
    Given on WAT day "2026-10-24" Ada's row for "Senior Data Engineer at Initech" with role family "data_ml" was skipped as "weak_core_match"
    And Kofi's target Role families include "data_ml"
    When that day's daily summary is sent to Ada
    Then its skipped list does not hold "Senior Data Engineer at Initech"

  # ── Status is per Candidate (AC-4.3) ────────────────────────

  @happy @AC-4.3
  Scenario: The same posting is not checked for one Candidate and evaluated for another
    Given Ada and Kofi both hold the visible posting "Senior Frontend Engineer at Globex"
    And Ada's row is ranked
    And Kofi's row is "not_checked"
    When Ada and Kofi each open the All tab
    Then Kofi sees "Senior Frontend Engineer at Globex" with the "Not checked yet" state (posting.status.notCheckedYet)
    And Ada sees it ranked, with no "Not checked yet" state

  # ── Shared posting facts (AC-1.8, AC-5.1, AC-5.6) ───────────

  @happy @AC-1.8
  Scenario: A lead-to-management flip during the Operator's evaluation applies to every Candidate who holds the posting
    Given Ada and Kofi both hold the posting "Engineering Lead at Globex" with role family "technical_lead"
    And Kofi's target Role families are the defaults minus "people_management"
    When Ada's evaluation returns core responsibilities "Hiring, performance reviews and line management of 12 engineers"
    Then the posting's role family is "people_management" for Ada and for Kofi
    And Kofi's board hides it as an off-target role
    And Kofi's row status is unchanged

  @happy @AC-5.1
  Scenario: Every Candidate who holds a posting sees the same posted date and age label
    Given Ada and Kofi both hold the visible posting "Senior Frontend Engineer at Globex" posted 2026-09-09 with basis "published"
    When Ada and Kofi each open the All tab
    Then both rows show "Posted 45 days ago" (posting.age.posted)

  @happy @AC-5.6
  Scenario: A backfill from the Operator's discovery run dates the posting for every Candidate who holds it
    Given Ada and Kofi both hold the posting with requisition "GH-4012345" titled "Senior Frontend Engineer" with no posted date
    And a Greenhouse response lists requisition "GH-4012345" with first_published "2026-10-10T09:00:00Z"
    When Ada's discovery run reads that source
    Then the posting's posted date is 2026-10-10T09:00:00Z with basis "published" for Ada and for Kofi
    And Kofi's board shows the posting without his reading any source

  # ── Backfill queues only the discovering Candidate (AC-5.8) ─

  @happy @AC-5.8
  Scenario: A backfill queues evaluation only for the discovering run's Candidate
    Given Ada and Kofi both hold the posting "Senior Frontend Engineer at Globex" with requisition "GH-4012345", no posted date and status "not_checked"
    And a Greenhouse response lists requisition "GH-4012345" with first_published "2026-10-10T09:00:00Z"
    When Ada's discovery run reads that source
    Then Ada's row has status "checking" and is queued for evaluation by that run
    And Kofi's row still has status "not_checked"
    And no evaluation is queued for Kofi's row

  @happy @AC-5.8 @AC-7.10
  Scenario: Another holder of a backfilled posting sees "Not checked yet" and counts it toward their own "Check again"
    Given Ada and Kofi both hold the posting "Senior Frontend Engineer at Globex" with requisition "GH-4012345", no posted date and status "not_checked"
    And no other posting of Kofi's is failed or not checked
    And a Greenhouse response lists requisition "GH-4012345" with first_published "2026-10-10T09:00:00Z"
    When Ada's discovery run reads that source
    And Kofi opens the Job Postings page
    Then Kofi's All tab shows "Senior Frontend Engineer at Globex" with the "Not checked yet" state
    And Kofi's "Check again" action shows the count 1
    And the model gateway fake recorded no call for Kofi's row

  @sad @AC-5.8
  Scenario: A backfill that makes a posting visible for another Candidate only queues nothing
    Given Ada and Kofi both hold the posting "Senior Data Engineer at Initech" with role family "data_ml", requisition "GH-55", no posted date and status "not_checked"
    And Kofi's target Role families are the defaults plus "data_ml"
    And a Greenhouse response lists requisition "GH-55" with first_published "2026-10-10T09:00:00Z"
    When Ada's discovery run reads that source
    Then the posting's posted date is 2026-10-10T09:00:00Z
    And Ada's row and Kofi's row both still have status "not_checked"
    And no evaluation is queued and the model gateway fake recorded no call

  # ── Visibility check per evaluating Candidate (AC-7.1) ──────

  @sad @AC-7.1
  Scenario: An evaluation checks visibility against the Candidate it evaluates for
    Given Ada and Kofi both hold the posting "Senior Data Engineer at Initech" with role family "data_ml"
    And Ada's row was queued for evaluation from "not_checked" while Ada targeted "data_ml"
    And Kofi's target Role families are the defaults plus "data_ml"
    When Ada unchecks "Data and ML" and saves the Job criteria section before the worker reaches the job
    And the worker reaches Ada's job
    Then the model gateway fake recorded no call
    And no spend was reserved
    And Ada's row has status "not_checked"

  # ── "Check again" per Candidate (AC-7.3, AC-7.4, AC-7.5) ────

  @happy @AC-7.3 @AC-7.5
  Scenario: The Operator's "Check again" queues only the Operator's postings
    Given Ada holds 3 visible "evaluation_failed" postings
    And Kofi holds 4 visible "evaluation_failed" postings, 2 of them the same postings as Ada's
    And the worker is not processing the queue
    When Ada presses "Check again" and confirms
    Then the response reports 3 postings newly queued
    And each of Ada's 3 rows has status "checking"
    And each of Kofi's 4 rows still has status "evaluation_failed" with its failure kind
    And every queued evaluation is for Ada

  @happy @AC-7.4 @AC-7.5 @AC-7.10
  Scenario: Before EPIC-0002 slice D, a non-Operator's "Check again" moves their postings to waiting with no model call
    Given Kofi holds 2 visible "evaluation_failed" postings and 3 visible "not_checked" postings
    And this month's recorded installation spend is USD 10.00
    When Kofi presses "Check again" and confirms
    And the worker processes the queue
    Then the response reports 5 postings newly queued, moved to "waiting_to_be_checked"
    And each of Kofi's 5 rows has status "waiting_to_be_checked"
    And the model gateway fake recorded no call
    And no spend was reserved and this month's recorded spend is still USD 10.00
    And Kofi's "waitingToBeCheckedCount" is 5 and his "Check again" action is unavailable

  @happy @AC-7.4 @AC-7.5
  Scenario: A non-Operator's "Check again" shows the waiting toast, not the queued-for-a-check toast
    Given Kofi holds 2 visible "evaluation_failed" postings and 1 visible "not_checked" posting
    When Kofi presses "Check again" and confirms
    Then the response reports 3 postings newly queued, moved to "waiting_to_be_checked"
    And the dashboard shows the toast postings.checkAgain.toast.waiting for the count 3
    And the toast postings.checkAgain.toast.queued is not shown

  @happy @AC-7.4 @AC-7.5
  Scenario: A non-Operator's "Check again" for one posting shows the singular waiting toast
    Given Kofi holds 1 visible "evaluation_failed" posting
    When Kofi presses "Check again" and confirms
    Then the response reports 1 posting newly queued, moved to "waiting_to_be_checked"
    And the dashboard shows the toast postings.checkAgain.toast.waiting in its count-1 form

  @happy @AC-7.5
  Scenario: The Operator's "Check again" shows the queued-for-a-check toast, not the waiting toast
    Given Ada holds 2 visible "evaluation_failed" postings
    And the worker is not processing the queue
    When Ada presses "Check again" and confirms
    Then the response reports 2 postings newly queued, moved to "checking"
    And the dashboard shows the toast "2 postings queued for a check." (postings.checkAgain.toast.queued)
    And the toast postings.checkAgain.toast.waiting is not shown

  @duplicate @AC-7.5
  Scenario: A non-Operator pressing "Check again" a second time with nothing left shows the nothing-new toast, not the waiting toast
    Given Kofi pressed "Check again" and every one of his failed and not-checked postings now has status "waiting_to_be_checked"
    When Kofi sends a signed-in "Check again" request with a valid CSRF token
    Then the response reports 0 postings newly queued, moved to "waiting_to_be_checked"
    And the dashboard shows the toast "Nothing new to check. Those postings are already queued." (postings.checkAgain.toast.nothingNew)
    And the toast postings.checkAgain.toast.waiting is not shown

  @duplicate @AC-7.5
  Scenario: A non-Operator pressing "Check again" twice moves each posting to waiting once
    Given Kofi holds 3 visible "evaluation_failed" postings
    When Kofi confirms "Check again"
    And confirms "Check again" a second time
    Then the first response reports 3 postings newly queued
    And the second response reports 0 postings newly queued
    And the dashboard shows the toast "Nothing new to check. Those postings are already queued." (postings.checkAgain.toast.nothingNew)

  @happy @AC-7.3
  Scenario: A non-Operator's "Check again" leaves the Operator's rows of the same postings unchanged
    Given Ada and Kofi both hold the visible posting "Senior Frontend Engineer at Globex"
    And Ada's row has status "evaluation_failed" with failure kind "not_configured"
    And Kofi's row has status "not_checked"
    When Kofi confirms "Check again"
    Then Kofi's row has status "waiting_to_be_checked"
    And Ada's row still has status "evaluation_failed" with failure kind "not_configured"
    And Ada's "Check again" action still shows the count 1

  @sad @AC-7.4
  Scenario: When the cost pause ends only the Operator's visible waiting postings are released
    Given paid automation is paused for the cost ceiling
    And Ada holds 2 visible "waiting_to_be_checked" postings
    And Kofi holds 3 visible "waiting_to_be_checked" postings
    When the cost pause ends at 00:00 WAT on 2026-11-01
    And the worker processes the queue
    Then the model gateway fake recorded exactly 2 calls, both for Ada's postings
    And each was reserved against the installation-wide November ceiling
    And each of Kofi's 3 postings still has status "waiting_to_be_checked"

  # ── Waiting notice per Candidate (AC-7.4, AC-7.5; r4) ───────

  @happy @AC-7.4
  Scenario: The Operator's waiting postings show the cost-pause waiting notice
    Given paid automation is paused for the cost ceiling
    And Ada holds 2 visible "waiting_to_be_checked" postings
    When Ada requests the Job Postings list for tab "ranked"
    Then "waitingToBeCheckedCount" is 2
    And "waitingReason" is "cost_pause"
    When Ada opens the Job Postings page on the Ranked tab
    Then the notice "2 postings are waiting to be checked. Eve checks them when the cost pause ends, then ranks them with the rest." (postings.waitingNotice.text) is shown with the link "See them"
    And the text of postings.waitingNotice.textInvitee is not shown

  @happy @AC-7.4 @AC-7.5
  Scenario: A non-Operator's waiting postings show the checks-not-enabled waiting notice
    Given Kofi holds 3 visible "waiting_to_be_checked" postings
    When Kofi requests the Job Postings list for tab "ranked"
    Then "waitingToBeCheckedCount" is 3
    And "waitingReason" is "checks_not_enabled"
    When Kofi opens the Job Postings page on the Ranked tab
    Then the notice "3 postings are waiting to be checked. They aren't checked until the person who runs your Eve turns on checks for you." (postings.waitingNotice.textInvitee) is shown with the link "See them"
    And no text mentioning the cost pause is shown

  @happy @AC-7.4 @AC-7.5
  Scenario: A non-Operator with one waiting posting sees the singular checks-not-enabled notice
    Given Kofi holds 1 visible "waiting_to_be_checked" posting
    When Kofi opens the Job Postings page on the Ranked tab
    Then the notice "1 posting is waiting to be checked. It isn't checked until the person who runs your Eve turns on checks for you." (postings.waitingNotice.textInvitee) is shown with the link "See them"

  @empty-state @AC-7.4
  Scenario Outline: A Candidate with no visible waiting posting gets a null waiting reason and no notice
    Given <candidate> holds no visible "waiting_to_be_checked" posting
    And <candidate> holds 1 hidden "waiting_to_be_checked" posting
    When <candidate> requests the Job Postings list for tab "ranked"
    Then "waitingToBeCheckedCount" is 0
    And "waitingReason" is null
    When <candidate> opens the Job Postings page on the Ranked tab
    Then no waiting notice is shown

    Examples:
      | candidate |
      | Ada       |
      | Kofi      |

  @happy @AC-7.4
  Scenario: Each Candidate's waiting reason follows the session Candidate, not the posting
    Given Ada and Kofi both hold the visible posting "Senior Frontend Engineer at Globex"
    And paid automation is paused for the cost ceiling
    And Ada's row and Kofi's row both have status "waiting_to_be_checked"
    When Ada requests the Job Postings list for tab "ranked"
    Then "waitingReason" is "cost_pause"
    When Kofi requests the Job Postings list for tab "ranked"
    Then "waitingReason" is "checks_not_enabled"

  @permission @AC-7.5
  Scenario: A "Check again" request cannot act for another Candidate
    Given Kofi holds 3 visible "evaluation_failed" postings
    And Ada holds no failed or not-checked posting
    When Ada sends a signed-in "Check again" request with a valid CSRF token that names Kofi's Candidate id or posting ids in its body
    Then the response is 400 "bad_request" with no field-level errors
    And each of Kofi's 3 rows still has status "evaluation_failed"
    And nothing is queued for Ada or Kofi

  # ── Concurrent / race ───────────────────────────────────────

  @manual @AC-7.5
  Scenario: The Operator and a non-Operator pressing "Check again" at the same moment each claim only their own rows
    # @manual unless the harness can send two requests in parallel against one database.
    Given Ada and Kofi both hold the same 20 visible postings, each row with status "evaluation_failed"
    When Ada and Kofi press "Check again" at the same moment
    Then Ada's response reports 20 newly queued and Kofi's response reports 20 newly queued
    And each of Ada's rows has status "checking" and is in the evaluation queue once
    And each of Kofi's rows has status "waiting_to_be_checked" and is in no evaluation queue

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   39  (38 automated, 1 @manual) — 1 Scenario Outline (2 examples)
# Path coverage:     happy, sad, permission, duplicate, empty-state, concurrent
# Gaps:              None. Non-Operator evaluation and per-Candidate ceilings are EPIC-0002 slice D, out of scope.
#                    r3: 409 posting_hidden, strict Check again body (400), waiting toast by key only.
#                    r4: posting_hidden message api.error.posting_hidden; waitingReason and waiting notice per Candidate.
# ─────────────────────────────────────────────────────────────────────
