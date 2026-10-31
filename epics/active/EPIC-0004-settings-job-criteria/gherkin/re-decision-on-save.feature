# Revised r8: AC 5.11 malformed stored technology entry is ignored during re-decision (QA-09, prd.r3.md)
# Revised r5: QA-02, re-decision failure is a 5xx and shows the retry line (job-criteria-settings.feature r4)
# Revised r2: real UI labels (Designer), architecture.md decisions (Architect)
# Revised r1 against prd.r1.md
# Source: EPIC-0004 prd.r1.md — User story 5; Acceptance criteria 5.3–5.5, 5.7, 5.8, 5.10, 5.11 (with 1.3, 1.4)
# In-flight evaluations overlapping a save (AC 5.10) are specified in criteria-decision.feature; this file covers
#   the discovery-run overlap from the save's side.
# A successful Job criteria save re-decides every posting whose status is ranked or skipped and that has stored
#   Match evidence, from the stored verified extraction and stored Match evidence (covered count, total count,
#   items, Career Profile version). No AI calls, no network fetches, no spend recorded.
# Re-decision changes only step 4 (weak_core_match) and step 5 (technology_mismatch) outcomes of the AC 5.1 order.
# The save and its re-decision succeed or fail together (AC 5.5).
# Posting status names follow the existing job_posting statuses: ranked, skipped, excluded, evaluation failed,
#   checking, waiting to be checked.

# B1 copy (EPIC-0002 slice B1, copy-deck.r6.md "B1 interim", Copywriter 05a2881; design-spec.r6.md "B1 interim Settings",
#   Designer 498caad). In steps below, the Job criteria strings read as B1 renames them; each changed step carries a
#   "was" note. Legend "Role families" is "Families on your board" (settings.jc.b1.families.legend); legend "Seniority"
#   is "Entry-level roles on your board" (settings.jc.b1.seniority.legend); button "Save changes" is "Save job criteria"
#   (settings.jc.b1.save); toast "Saved." is "Job criteria saved." (settings.jc.b1.saved). Behaviour is unchanged.
#   B2 removes the Job criteria section (EPIC-0002 design-spec.r6.md F23); these scenarios are then superseded again.
#   Scenarios B1 contradicts in behaviour carry @superseded-by-B1 and are not renamed.

Feature: Re-deciding stored postings when Job criteria are saved
  As the Candidate
  I want a saved change to my Job criteria to apply at once to postings Eve already found
  So that I do not wait for the next discovery run to see the effect

  Background:
    Given the Career Profile is approved
    And the Candidate is signed in to the dashboard with their Google account

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-5.3
  Scenario: Raising the minimum core Match moves a ranked posting to Skipped
    Given the Candidate's minimum core Match is 70 and both lists are empty
    And the Job Posting "Frontend Engineer at Initech" is ranked with stored core Match 7 of 10
    When the Candidate saves minimum core Match 80
    Then "Frontend Engineer at Initech" is skipped with skip reason "weak_core_match"
    And it shows "Skipped: core Match 70% is below your 80%."

  @happy @ac-5.3
  Scenario: Lowering the minimum core Match moves a weak-Match posting to Ranked
    Given the Candidate's minimum core Match is 70 and both lists are empty
    And the Job Posting "Frontend Engineer at Initech" is skipped as "weak_core_match" with stored core Match 6 of 10
    When the Candidate saves minimum core Match 60
    Then "Frontend Engineer at Initech" is ranked

  @happy @ac-5.3
  Scenario: Adding a technology entry moves a non-matching ranked posting to Skipped
    Given the Candidate's minimum core Match is 70 and both lists are empty
    And the Job Posting "Backend Engineer at Umbrella" is ranked with stored core Match 8 of 10 and verified technologies "PHP" and "Laravel"
    When the Candidate saves frameworks "React"
    Then "Backend Engineer at Umbrella" is skipped with skip reason "technology_mismatch"
    And it shows "Skipped: doesn't mention your frameworks or technologies."

  @happy @ac-5.3
  Scenario: Adding a technology entry keeps a matching ranked posting ranked
    Given the Candidate's minimum core Match is 70 and both lists are empty
    And the Job Posting "Frontend Tech Lead at Globex" is ranked with stored core Match 8 of 10 and verified technology "ReactJS"
    When the Candidate saves frameworks "React"
    Then "Frontend Tech Lead at Globex" is still ranked

  @happy @ac-5.3 @ac-3.6
  Scenario: Emptying both lists moves technology mismatch postings back to Ranked
    Given the Candidate's frameworks are "React"
    And the Job Posting "Backend Engineer at Umbrella" is skipped as "technology_mismatch" with stored core Match 8 of 10
    When the Candidate removes every framework and technology and saves
    Then "Backend Engineer at Umbrella" is ranked

  @happy @ac-5.3 @ac-5.1
  Scenario: A posting skipped for technology becomes a weak Match skip when the minimum also rises above it
    Given the Candidate's minimum core Match is 70
    And the Candidate's frameworks are "React"
    And the Job Posting "Backend Engineer at Umbrella" is skipped as "technology_mismatch" with stored core Match 7 of 10
    When the Candidate saves minimum core Match 80 with frameworks "React"
    Then "Backend Engineer at Umbrella" is skipped with skip reason "weak_core_match"

  @happy @ac-5.3 @ac-5.1
  Scenario: A weak Match skip becomes a technology mismatch skip when the minimum drops but the stack does not match
    Given the Candidate's minimum core Match is 80
    And the Candidate's frameworks are "React"
    And the Job Posting "Backend Engineer at Umbrella" is skipped as "weak_core_match" with stored core Match 7 of 10 and verified technology "PHP"
    When the Candidate saves minimum core Match 70 with frameworks "React"
    Then "Backend Engineer at Umbrella" is skipped with skip reason "technology_mismatch"

  @happy @ac-5.3
  Scenario: Re-decision makes no AI call, no network fetch and records no spend
    Given 50 Job Postings are ranked or skipped with stored Match evidence
    And this month's recorded AI spend is USD 12.40
    When the Candidate saves minimum core Match 85
    Then no model call is made
    And no Job Posting page is fetched
    And this month's recorded AI spend is still USD 12.40

  @happy @ac-5.3
  Scenario: Re-decision uses the Career Profile version stored with the Match evidence
    Given the Job Posting "Frontend Engineer at Initech" is ranked with stored core Match 7 of 10 against Career Profile version 3
    And Career Profile version 4 was approved later and would cover 9 of its 10 core responsibilities
    When the Candidate saves minimum core Match 80
    Then "Frontend Engineer at Initech" is skipped with skip reason "weak_core_match"
    And it shows "Skipped: core Match 70% is below your 80%."

  @happy @ac-5.5
  Scenario: The Postings page reflects the new criteria on its next load
    Given the Job Posting "Frontend Engineer at Initech" is ranked with stored core Match 7 of 10
    And the Candidate has the Postings page open on the Ranked tab
    When the Candidate saves minimum core Match 80 in Settings
    And then refreshes the Postings page
    Then "Frontend Engineer at Initech" is absent from the Ranked tab
    And "Frontend Engineer at Initech" is listed on the "Skipped and excluded" tab

  @happy @ac-5.3 @ac-5.7
  Scenario: Each re-decided posting records the criteria it was decided with
    Given the Job Posting "Frontend Engineer at Initech" is ranked with stored core Match 8 of 10 and verified technology "Vue"
    When the Candidate saves minimum core Match 75 with technologies "Vue.js" and "Go"
    Then the posting's stored decision records threshold 75
    And the posting's stored decision records the normalised technology entries "vue" and "go"

  @happy @ac-5.3 @ac-5.7
  Scenario: Each re-decided posting records the new criteria version
    Given the stored criteria version is 4
    And the Job Posting "Frontend Engineer at Initech" is ranked with stored core Match 8 of 10 and criteria version 4
    When the Candidate saves minimum core Match 75
    Then the stored criteria version is 5
    And the posting's stored decision records criteria version 5

  # ── Statuses re-decision never touches ──────────────────────

  @sad @ac-5.4
  Scenario Outline: Postings outside step 4 and step 5 keep their status and reason
    Given the Candidate's minimum core Match is 70 and both lists are empty
    And a Job Posting has status "<status>" with reason "<reason>"
    When the Candidate saves minimum core Match 1 with frameworks "React"
    Then the Job Posting still has status "<status>" with reason "<reason>"

    Examples:
      | status                | reason                            |
      | excluded              | violated_rule                     |
      | evaluation failed     | none                              |
      | checking              | none                              |
      | waiting to be checked | none                              |
      | skipped               | uncovered_mandatory_prerequisite  |
      | skipped               | no_core_responsibilities          |
      | skipped               | unsupported Application System    |
      | skipped               | not a software role               |

  @sad @ac-5.4
  Scenario: An excluded posting is not ranked even when it meets every Job criterion
    Given an excluded Job Posting violates the "sponsorship" Eligibility rule
    And it has stored core Match 10 of 10 and verified technology "React"
    When the Candidate saves minimum core Match 50 with frameworks "React"
    Then the Job Posting is still excluded with "Excluded: violated sponsorship rule."

  @sad @ac-5.3
  Scenario: A ranked or skipped posting without stored Match evidence is not re-decided
    Given a Job Posting is skipped as "not a software role" and has no stored Match evidence
    When the Candidate saves minimum core Match 50
    Then the Job Posting still has status "skipped" with reason "not a software role"

  # ── Applications ────────────────────────────────────────────

  # r-AA: AC 5.8 amended by EPIC-0001 prd-apply-anyway.md: no-override case; the dropped Application returns to documents ready (AA-2.5, D8)
  @sad @ac-5.8
  Scenario: A queued automatic Application whose posting is no longer ranked is dropped before submission
    Given the Activation Gate has passed
    And a queued automatic Application exists for the ranked Job Posting "Frontend Engineer at Initech" with stored core Match 7 of 10
    And the Application has no Candidate override
    When the Candidate saves minimum core Match 80
    And the assistant reaches that Application in the submission run
    Then the Application is not submitted
    And it is dropped by the existing pre-submission check
    And the Application returns to documents ready, not queued, with its documents kept

  @sad @ac-5.8
  Scenario: Re-decision never deletes, withdraws or edits an existing Application
    Given the queued automatic Application "A-201" exists for the ranked Job Posting "Frontend Engineer at Initech" with stored core Match 7 of 10
    When the Candidate saves minimum core Match 80
    Then the Application "A-201" still exists with its documents and status unchanged until the pre-submission check

  @sad @ac-5.8
  Scenario Outline: Applications past the queue and samples under review are unaffected
    Given an Application in state "<state>" exists for the Job Posting "Frontend Engineer at Initech" with stored core Match 7 of 10
    When the Candidate saves minimum core Match 80 with frameworks "Angular"
    Then the Application is still in state "<state>"
    And its documents are unchanged

    Examples:
      | state                                       |
      | Confirmed Submission                        |
      | Uncertain Submission                        |
      | Blocked Application                         |
      | Manual Application                          |
      | Activation Gate sample shown for review     |

  @happy @ac-5.8
  Scenario: A posting that becomes ranked follows the normal flow and daily cap
    Given the Activation Gate has passed
    And today's automatic submission count is 5 of the daily cap 5
    And the Job Posting "Frontend Engineer at Initech" is skipped as "weak_core_match" with stored core Match 6 of 10
    When the Candidate saves minimum core Match 60
    Then "Frontend Engineer at Initech" is ranked
    And no Application for it is submitted today
    And it can become an Application in a later submission run through the normal flow

  # ── Sad path: atomic save ───────────────────────────────────

  @sad @ac-5.5 @ac-1.3
  Scenario: A failure during re-decision leaves the old criteria and every old status
    Given the Candidate's minimum core Match is 70 and both lists are empty
    And the Job Posting "Frontend Engineer at Initech" is ranked with stored core Match 7 of 10
    And the Job Posting "Platform Engineer at Hooli" is skipped as "weak_core_match" with stored core Match 6 of 10
    And re-decision will fail after "Frontend Engineer at Initech" has been re-decided
    When the Candidate saves minimum core Match 60 with frameworks "React"
    Then the Job criteria section shows "Couldn't save your job criteria. Nothing changed. Try again."
    And the server's message is not shown
    And the stored minimum core Match is still 70 and both lists are still empty
    And the stored criteria version is unchanged
    And "Frontend Engineer at Initech" is still ranked
    And "Platform Engineer at Hooli" is still skipped as "weak_core_match"

  # ── Sad path: malformed stored data ─────────────────────────

  @sad @ac-5.11
  Scenario: A malformed stored technology entry is ignored during re-decision
    # Revised r8
    Given the Candidate's minimum core Match is 70 and both lists are empty
    And the Job Posting "Frontend Engineer at Initech" is ranked with stored core Match 8 of 10 and stored technology entries: one with a null name and "React"
    And the Job Posting "Platform Engineer at Hooli" is ranked with stored core Match 8 of 10 and one stored technology entry with a null name
    When the Candidate saves frameworks "React"
    Then the save succeeds
    And "Frontend Engineer at Initech" is ranked
    And "Platform Engineer at Hooli" is skipped with skip reason "technology_mismatch"

  # ── Boundary / performance ──────────────────────────────────

  @boundary @ac-5.5 @manual
  Scenario: Re-decision of 5,000 stored postings finishes in under 5 seconds at the 95th percentile
    Given the production VPS holds 5,000 Job Postings that are ranked or skipped with stored Match evidence
    When the Candidate saves new Job criteria 20 times with different values
    Then the 95th percentile of the save response time is under 5 seconds
    And every save response returns only after its re-decision has finished

  @boundary @ac-5.3
  Scenario: A save with exactly the stored criteria leaves every status unchanged
    Given the Candidate's minimum core Match is 70 and frameworks "React"
    And 3 Job Postings are ranked and 2 are skipped as "technology_mismatch"
    When the Candidate saves minimum core Match 70 with frameworks "React"
    Then 3 Job Postings are ranked and the same 2 are skipped as "technology_mismatch"

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-5.3
  Scenario: A save with no stored postings succeeds
    Given no Job Posting is stored
    When the Candidate saves minimum core Match 80 with frameworks "React"
    # B1 copy (05a2881): was Then the toast "Saved." is shown
    Then the toast "Job criteria saved." is shown
    And the stored minimum core Match is 80

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-1.4 @ac-5.5
  Scenario: Two saves in sequence leave statuses decided by the last save
    Given the Job Posting "Frontend Engineer at Initech" is ranked with stored core Match 7 of 10
    When the Candidate saves minimum core Match 80 in tab A
    And then saves minimum core Match 60 in tab B
    Then "Frontend Engineer at Initech" is ranked
    And its stored decision records threshold 60

  @concurrent @ac-5.5 @manual
  Scenario: Overlapping saves never leave statuses decided by a mix of criteria
    Given 500 Job Postings are ranked or skipped with stored Match evidence
    When a save of minimum core Match 80 and a save of minimum core Match 60 overlap on the server
    Then every ranked and skipped posting's stored decision records the same threshold
    And that threshold equals the stored minimum core Match

  @concurrent @ac-5.6 @ac-5.10
  Scenario: A discovery run in progress during a save ends with every posting decided by the saved criteria
    Given the Candidate's minimum core Match is 70 and both lists are empty
    And the Job Posting "Frontend Engineer at Initech" is ranked with stored core Match 7 of 10
    And a discovery run has started evaluating the new Job Posting "Platform Engineer at Hooli" whose model call is in progress
    When the Candidate saves minimum core Match 80 during that run
    And "Platform Engineer at Hooli" finishes with core Match 7 of 10
    And the discovery run finishes
    Then "Frontend Engineer at Initech" is skipped with skip reason "weak_core_match"
    And "Platform Engineer at Hooli" is skipped with skip reason "weak_core_match"
    And both postings' stored decisions record threshold 80

  @concurrent @ac-5.10 @manual
  Scenario: A discovery run never overwrites a re-decided status with superseded criteria under real load
    Given a discovery run is evaluating 30 new Job Postings with minimum core Match 70
    And 500 Job Postings are ranked or skipped with stored Match evidence
    When the Candidate saves minimum core Match 80 during that run
    And the discovery run and the save have both finished
    Then every ranked and skipped posting's stored decision records the current criteria version and threshold 80

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   28  (25 automated, 3 @manual) — 2 are Scenario Outlines
# Path coverage:     happy, sad, boundary, empty-state, concurrent, duplicate (identical save)
# Gaps:              None.
# ─────────────────────────────────────────────────────────────────────
