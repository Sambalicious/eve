# Source: EPIC-0006 prd.r2.md — User story 4; Acceptance criteria AC-4.1 to AC-4.4 (with AC-3.1, AC-7.1, AC-7.10)
# r2 tenancy (prd.r2): "the Candidate" is the session Candidate, the Operator Ada unless a scenario names another.
#   Posting facts (title, role family, seniority marker, posted date) are shared; Job criteria, status and counts
#   belong to each Candidate. Cross-Candidate cases live in per-candidate-tenancy.feature. Copy: copy-deck.md keys.
# "No AI call, no network fetch, no spend" is checked with the model gateway fake and an outbound-network guard that
#   fail the test on any request, and a spend ledger whose row count and sum are unchanged.
# r1 (AC-4.3, AC-7.10, P11): a posting hidden when stored is not evaluated and has status "not_checked". Once a save
#   makes it visible it shows on the All tab only, with the "Not checked yet" state, which reads differently from the
#   failed "Not checked" state (r2: posting.status.notCheckedYet "Not checked yet" vs posting.status.failed "Not checked").
# r2 (AC-4.1 to AC-4.4): a save changes only the session Candidate's board; isolation in per-candidate-tenancy.feature. It counts toward "Check again" and not toward
#   waitingToBeCheckedCount. The save does not queue it.
# Unless a scenario says otherwise: today in WAT is 2026-10-24; every posting is dated 2026-10-20 (age 4).

# B1 copy (EPIC-0002 slice B1, copy-deck.r6.md "B1 interim", Copywriter 05a2881; design-spec.r6.md "B1 interim Settings",
#   Designer 498caad). In steps below, the Job criteria strings read as B1 renames them; each changed step carries a
#   "was" note. Legend "Role families" is "Families on your board" (settings.jc.b1.families.legend); legend "Seniority"
#   is "Entry-level roles on your board" (settings.jc.b1.seniority.legend); button "Save changes" is "Save job criteria"
#   (settings.jc.b1.save); toast "Saved." is "Job criteria saved." (settings.jc.b1.saved). Behaviour is unchanged.
#   B2 removes the Job criteria section (EPIC-0002 design-spec.r6.md F23); these scenarios are then superseded again.
#   Scenarios B1 contradicts in behaviour carry @superseded-by-B1 and are not renamed.

Feature: A Job criteria save hides and shows stored postings at once, with no AI call
  As the Candidate
  I want a changed family or seniority setting to apply at once to postings Eve already stored
  So that I see the effect without waiting for discovery or paying for AI

  Background:
    Given today in WAT is 2026-10-24
    And the Candidate is signed in to the dashboard with their Google account

  # ── Happy path ──────────────────────────────────────────────

  @happy @AC-4.4 @AC-4.1
  Scenario: The PRD example: checking then unchecking Data and ML shows then hides an evaluated posting
    Given the Candidate's Job criteria are the EPIC-0006 defaults
    And the dated Job Posting "Senior Data Engineer at Initech" with role family "data_ml" is skipped as "weak_core_match"
    When the Candidate checks "Data and ML" and saves the Job criteria section
    And reloads the All tab
    Then "Senior Data Engineer at Initech" is listed with "Skipped: core Match 60% is below your 70%."
    When the Candidate unchecks "Data and ML" and saves the Job criteria section
    And reloads the All tab
    Then "Senior Data Engineer at Initech" is not listed
    And its status is still "skipped" with skip reason "weak_core_match"

  @happy @AC-4.4 @AC-4.3
  Scenario: The PRD example with a not-checked posting shows "Not checked yet"
    Given the Candidate's Job criteria are the EPIC-0006 defaults
    And the dated Job Posting "Senior Data Engineer at Initech" with role family "data_ml" was stored while hidden and has status "not_checked"
    When the Candidate checks "Data and ML" and saves the Job criteria section
    And reloads the All tab
    Then "Senior Data Engineer at Initech" is listed with the "Not checked yet" state

  @happy @AC-4.1
  Scenario: A family save makes no AI call, no network fetch and records no spend
    Given the Candidate's Job criteria are the EPIC-0006 defaults
    And 200 dated Job Postings with role family "data_ml" are stored, 50 of them with status "not_checked"
    And the AI provider and all outbound network access fail every request
    And this month's recorded spend is USD 12.40
    When the Candidate checks "Data and ML" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And no AI call and no outbound network request was made
    And this month's recorded spend is still USD 12.40

  @happy @AC-4.1
  Scenario: A seniority save makes no AI call, no network fetch and records no spend
    Given the Candidate's seniority floor hides entry levels
    And 20 dated Job Postings titled "Junior Frontend Developer" with role family "senior_frontend" are stored
    And the AI provider and all outbound network access fail every request
    # B1 copy (05a2881): was When the Candidate selects "Show all levels" under "Seniority" and saves the Job criteria section
    When the Candidate selects "Show all levels" under "Entry-level roles on your board" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And no AI call and no outbound network request was made
    And no spend is reserved or recorded

  @happy @AC-4.1
  Scenario: Choosing "Show all levels" shows entry-level postings on the next load
    Given the Candidate's Job criteria are the EPIC-0006 defaults
    And the dated Job Posting "Junior Frontend Developer at Hooli" with role family "senior_frontend" is ranked
    # B1 copy (05a2881): was When the Candidate selects "Show all levels" under "Seniority" and saves the Job criteria section
    When the Candidate selects "Show all levels" under "Entry-level roles on your board" and saves the Job criteria section
    And opens the Ranked tab
    Then "Junior Frontend Developer at Hooli" is listed

  @happy @AC-4.1
  Scenario: Hiding entry levels again hides them on the next load
    Given the Candidate's seniority floor is "show all levels"
    And the Candidate's target Role families are the defaults
    And the dated Job Posting "Junior Frontend Developer at Hooli" with role family "senior_frontend" is ranked
    # B1 copy (05a2881): was When the Candidate selects "Hide intern, junior, graduate and entry-level roles" under "Seniority" and saves the Job criteria section
    When the Candidate selects "Hide intern, junior, graduate and entry-level roles" under "Entry-level roles on your board" and saves the Job criteria section
    And opens the Ranked tab
    Then "Junior Frontend Developer at Hooli" is not listed
    And its status is still "ranked"

  @happy @AC-4.1
  Scenario: Unchecking a default family hides its stored postings on the next load
    Given the Candidate's Job criteria are the EPIC-0006 defaults
    And the dated Job Posting "Engineering Manager at Vandelay" with role family "people_management" is ranked
    When the Candidate unchecks "Engineering management" and saves the Job criteria section
    And opens the Ranked tab
    Then "Engineering Manager at Vandelay" is not listed
    And the hidden-count line counts it as an off-target role

  @happy @AC-4.1
  Scenario: A save applies to every stored posting, not only those on the loaded page
    Given the Candidate's Job criteria are the EPIC-0006 defaults
    And 120 dated ranked Job Postings with role family "data_ml" are stored
    When the Candidate checks "Data and ML" and saves the Job criteria section
    And requests every page of the Ranked tab
    Then all 120 "data_ml" postings are listed, each once
    And "totalCount" is 120

  # ── Status unchanged (AC-4.2) ───────────────────────────────

  @happy @AC-4.2
  Scenario: Changing only families or the floor changes no posting's status, skip reason or Match evidence
    Given the Candidate's Job criteria are the EPIC-0006 defaults
    And these dated Job Postings are stored with recorded status, skip reason and Match evidence:
      | posting                          | role family     | status            | skip reason         |
      | Senior Data Engineer at Initech  | data_ml         | ranked            |                     |
      | Solutions Architect at Globex    | solutions_customer | evaluation_failed |                  |
      | Frontend Engineer at Hooli       | senior_frontend | skipped           | technology_mismatch |
      | Junior Frontend Dev at Contoso   | senior_frontend | skipped           | weak_core_match     |
    When the Candidate checks "Data and ML" and "Solutions and customer engineering", selects "Show all levels" and saves the Job criteria section
    Then every posting's status, skip reason and Match evidence equal the recorded values

  @happy @AC-4.2
  Scenario: Changing only families or the floor does not run the EPIC-0004 re-decision
    Given the Candidate's minimum core Match is 70 and frameworks "React"
    And the criteria version is 7
    And the dated Job Posting "Frontend Engineer at Hooli" is ranked and was decided with criteria version 6
    When the Candidate checks "Data and ML" and saves the Job criteria section
    Then "Frontend Engineer at Hooli" still records criteria version 6
    And its status is still "ranked"

  @happy @AC-4.2
  Scenario: A save that changes families and the minimum core Match re-decides by the minimum only
    Given the Candidate's minimum core Match is 70
    And the dated Job Posting "Frontend Engineer at Hooli" with role family "senior_frontend" is ranked with stored core Match 7 of 10
    And the dated Job Posting "Senior Data Engineer at Initech" with role family "data_ml" is ranked with stored core Match 7 of 10
    When the Candidate sets "Minimum core Match" to "80", checks "Data and ML" and saves the Job criteria section
    Then "Frontend Engineer at Hooli" is skipped as "weak_core_match"
    And "Senior Data Engineer at Initech" is re-decided by the EPIC-0004 rule like any ranked posting with Match evidence
    And no AI call is made

  @sad @AC-4.2
  Scenario: A failed save keeps the old families and every posting's visibility
    Given the Candidate's Job criteria are the EPIC-0006 defaults
    And the dated ranked Job Posting "Senior Data Engineer at Initech" with role family "data_ml" is stored
    And the server will fail the next Job criteria save with status 500
    When the Candidate checks "Data and ML" and saves the Job criteria section
    Then the Job criteria section shows "Couldn't save your job criteria. Nothing changed. Try again."
    And after opening the Ranked tab "Senior Data Engineer at Initech" is not listed

  # ── Never-evaluated postings (AC-4.3) ───────────────────────

  @happy @AC-4.3
  Scenario: A posting made visible by a save is not sent for evaluation by the save
    Given the Candidate's Job criteria are the EPIC-0006 defaults
    And the dated Job Posting "Solutions Architect at Globex" with role family "solutions_customer" was stored while hidden and has status "not_checked"
    And the model gateway fake records every call
    When the Candidate checks "Solutions and customer engineering" and saves the Job criteria section
    Then the model gateway fake recorded no call
    And the posting still has status "not_checked"

  @happy @AC-4.3
  Scenario: A visible not-checked posting is on the All tab only, not Ranked or Skipped
    Given the dated Job Posting "Solutions Architect at Globex" with role family "solutions_customer" has status "not_checked"
    And the Candidate's target Role families include "solutions_customer"
    When the Candidate opens each of the tabs "Ranked", "Skipped and excluded" and "All"
    Then "Solutions Architect at Globex" is listed only on the All tab, with the "Not checked yet" state

  @happy @AC-4.3 @AC-7.3
  Scenario: A visible not-checked posting is counted by "Check again"
    Given the dated Job Posting "Solutions Architect at Globex" with role family "solutions_customer" has status "not_checked"
    And the Candidate's target Role families include "solutions_customer"
    And no other visible posting has status "evaluation_failed" or "not_checked"
    When the Candidate opens the Job Postings page
    Then the "Check again" action shows the count 1

  @happy @AC-4.3 @AC-7.10
  Scenario: A visible not-checked posting is not counted as waiting
    Given the dated Job Posting "Solutions Architect at Globex" with role family "solutions_customer" has status "not_checked"
    And the Candidate's target Role families include "solutions_customer"
    And no other visible posting has status "waiting_to_be_checked"
    When the Job Postings list is requested with tab "all"
    Then "waitingToBeCheckedCount" is 0

  @happy @AC-4.3
  Scenario: The "Not checked yet" state reads differently from the failed "Not checked" state
    Given the Candidate's target Role families include "solutions_customer"
    And the dated Job Posting "Solutions Architect at Globex" with role family "solutions_customer" has status "not_checked"
    And the dated Job Posting "Senior Frontend Engineer at Acme" has status "evaluation_failed" with failure kind "provider_error"
    When the Candidate opens the All tab
    Then "Solutions Architect at Globex" shows the "Not checked yet" state
    And "Senior Frontend Engineer at Acme" shows its failed "Not checked" line
    And the two states have different text

  @sad @AC-4.3
  Scenario: A not-checked posting hidden again keeps its status and appears nowhere
    Given the Candidate's target Role families include "solutions_customer"
    And the dated Job Posting "Solutions Architect at Globex" with role family "solutions_customer" has status "not_checked"
    When the Candidate unchecks "Solutions and customer engineering" and saves the Job criteria section
    And opens each of the tabs "Ranked", "Skipped and excluded" and "All"
    Then "Solutions Architect at Globex" is listed on no tab
    And its status is still "not_checked"
    And the "Check again" action is unavailable

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @AC-4.1
  Scenario: Saving the same families twice leaves visibility the same
    Given the Candidate checked "Data and ML" and saved the Job criteria section
    And the All tab lists 14 postings
    When the Candidate saves the Job criteria section again without changes
    And reloads the All tab
    Then the All tab lists the same 14 postings in the same order

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @AC-4.1
  Scenario: A family save with no stored postings succeeds
    Given no Job Posting is stored
    When the Candidate checks "Data and ML" and saves the Job criteria section
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown

  # ── Concurrent / race ───────────────────────────────────────

  @AC-4.1 @AC-7.1
  Scenario: A posting a save hides while its model call is in flight records its verdict normally
    Given the Candidate's target Role families include "data_ml"
    And a discovery run has started the model call for the dated Job Posting "Senior Data Engineer at Initech"
    When the Candidate unchecks "Data and ML" and saves the Job criteria section
    And the model call finishes with a ranked verdict
    Then "Senior Data Engineer at Initech" is stored as ranked
    And it is hidden as off-target

  @AC-4.1
  Scenario: Two saves in sequence leave visibility decided by the last save
    Given the Candidate's Job criteria are the EPIC-0006 defaults
    And the dated ranked Job Posting "Senior Data Engineer at Initech" with role family "data_ml" is stored
    When the Candidate checks "Data and ML" and saves
    And then unchecks "Data and ML" and saves
    And opens the Ranked tab
    Then "Senior Data Engineer at Initech" is not listed

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   22  (22 automated, 0 @manual) — 0 Scenario Outlines
# Path coverage:     happy, sad, duplicate, empty-state, concurrent
# Gaps:              None. r2: labels from copy-deck keys.
# ─────────────────────────────────────────────────────────────────────
