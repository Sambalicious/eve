# Revised r2: real UI labels (Designer), architecture.md decisions (Architect)
# Source: EPIC-0004 prd.md — User stories 4, 6, 7; Acceptance criteria 6.1–6.4 (with 4.5, 7.3)
# The Postings page keeps exactly the tabs "Ranked", "Skipped and excluded" and "All" (the labels in
#   apps/web/src/entities/job-posting/model/copy.ts), with no filter, threshold or technology controls. Settings is the only place that decides what Eve works on.
# Criteria empty state (AC 6.3): "No postings meet your job criteria." with the link "Change job criteria" to the
#   Settings Job criteria section. Shown only when all three hold: Ranked is empty; at least one posting is skipped
#   as weak_core_match or technology_mismatch; the criteria differ from the defaults (70, both lists empty).
#   Otherwise the existing EPIC-0001 Ranked empty state is shown unchanged.
# Where "Technologies not checked" appears (row or detail page) is the Designer's choice (PRD Open question 5);
#   scenarios assert "its row or detail page".

Feature: Postings page under Job criteria
  As the Candidate
  I want the Postings page to show the result of my Job criteria with no controls of its own
  So that one place, Settings, decides what Eve works on and I can see what was left out and why

  Background:
    Given the Career Profile is approved
    And the Candidate is signed in to the dashboard with their Google account

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-6.1
  Scenario: The Postings page keeps exactly its three existing tabs
    When the Candidate opens the Postings page
    Then the page shows exactly the tabs "Ranked", "Skipped and excluded" and "All"

  @happy @ac-6.1 @ac-7.3
  Scenario: The Postings page offers no filter, threshold or technology controls
    Given the Candidate's minimum core Match is 80 and frameworks "React"
    When the Candidate opens each of the tabs "Ranked", "Skipped and excluded" and "All"
    Then no tab offers a filter, sort, search, threshold or technology control
    And no element on the Postings page uses the word "Filters"

  @happy @ac-6.2
  Scenario: Each tab lists the postings with the matching status
    Given these Job Postings are stored:
      | posting                         | status   | skip reason                      |
      | Frontend Tech Lead at Globex    | ranked   |                                  |
      | Frontend Engineer at Initech    | skipped  | weak_core_match                  |
      | Backend Engineer at Umbrella    | skipped  | technology_mismatch              |
      | Mobile Engineer at Hooli        | skipped  | uncovered_mandatory_prerequisite |
      | Data Engineer at Pied Piper     | excluded | violated_rule                    |
    When the Candidate opens the Postings page
    Then the Ranked tab lists only "Frontend Tech Lead at Globex"
    And the "Skipped and excluded" tab lists "Frontend Engineer at Initech", "Backend Engineer at Umbrella" and "Mobile Engineer at Hooli"
    And the All tab lists all five postings

  @happy @ac-6.2 @ac-2.6 @ac-5.2
  Scenario Outline: The "Skipped and excluded" tab shows each Job criteria skip with its reason line
    Given the Candidate's minimum core Match is 70 and frameworks "React"
    And the Job Posting "<posting>" is skipped as "<reason>" with stored core Match <covered> of <total>
    When the Candidate opens the "Skipped and excluded" tab
    Then "<posting>" shows "<line>"

    Examples:
      | posting                      | reason              | covered | total | line                                                       |
      | Frontend Engineer at Initech | weak_core_match     | 6       | 10    | Skipped: core Match 60% is below your 70%.                 |
      | Backend Engineer at Umbrella | technology_mismatch | 8       | 10    | Skipped: doesn't mention your frameworks or technologies.  |

  @happy @ac-6.4 @ac-4.5
  Scenario: A posting marked "Technologies not checked" appears in Ranked when it meets every other criterion
    Given the Candidate's minimum core Match is 70 and frameworks "React"
    And the Job Posting "Frontend Tech Lead at Globex" was evaluated before this epic, has no technology data and has stored core Match 8 of 10
    When the Candidate opens the Ranked tab
    Then "Frontend Tech Lead at Globex" is listed
    And its row or detail page shows "Technologies not checked"

  @sad @ac-6.4 @ac-4.5
  Scenario: A posting with no technology data that misses the minimum core Match is Skipped, not Ranked
    Given the Candidate's minimum core Match is 90 and frameworks "React"
    And the Job Posting "Frontend Tech Lead at Globex" was evaluated before this epic, has no technology data and has stored core Match 8 of 10
    When the Candidate opens the "Skipped and excluded" tab
    Then "Frontend Tech Lead at Globex" shows "Skipped: core Match 80% is below your 90%."

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-6.3
  Scenario: The Ranked tab names the Job criteria when they are the reason it is empty
    Given the Candidate's minimum core Match is 90 and both lists are empty
    And no Job Posting is ranked
    And the Job Posting "Frontend Engineer at Initech" is skipped as "weak_core_match"
    When the Candidate opens the Ranked tab
    Then the empty state reads "No postings meet your job criteria."
    And it offers the link "Change job criteria"

  @empty-state @ac-6.3
  Scenario: The "Change job criteria" link opens the Job criteria section in Settings
    Given the Ranked tab shows "No postings meet your job criteria."
    When the Candidate follows the link "Change job criteria"
    Then Settings opens at the "Job criteria" section

  @empty-state @ac-6.3
  Scenario Outline: The criteria empty state appears only when all three conditions hold
    Given the Candidate's minimum core Match is <minimum> and frameworks are <frameworks>
    And no Job Posting is ranked
    And the skipped postings are <skips>
    When the Candidate opens the Ranked tab
    Then the empty state is <empty state>

    Examples:
      | minimum | frameworks | skips                                      | empty state                                          |
      | 90      | none       | one weak_core_match                        | "No postings meet your job criteria."                |
      | 70      | "React"    | one technology_mismatch                    | "No postings meet your job criteria."                |
      | 69      | none       | one weak_core_match                        | "No postings meet your job criteria."                |
      | 71      | none       | one weak_core_match                        | "No postings meet your job criteria."                |
      | 70      | none       | one weak_core_match                        | the existing EPIC-0001 Ranked empty state            |
      | 90      | none       | none                                       | the existing EPIC-0001 Ranked empty state            |
      | 90      | "React"    | one uncovered_mandatory_prerequisite       | the existing EPIC-0001 Ranked empty state            |
      | 90      | "React"    | one no_core_responsibilities               | the existing EPIC-0001 Ranked empty state            |
      | 90      | "React"    | one uncovered_mandatory_prerequisite and one technology_mismatch | "No postings meet your job criteria." |

  @empty-state @ac-6.3
  Scenario: Technologies list alone makes the criteria differ from the defaults
    Given the Candidate's minimum core Match is 70
    And the Candidate's frameworks are empty and technologies are "Go"
    And no Job Posting is ranked
    And the Job Posting "Frontend Engineer at Initech" is skipped as "technology_mismatch"
    When the Candidate opens the Ranked tab
    Then the empty state reads "No postings meet your job criteria."

  @empty-state @ac-6.3
  Scenario: A new installation with no postings keeps the existing first-run empty state
    Given the Candidate's Job criteria are the defaults
    And no Job Posting is stored
    When the Candidate opens the Ranked tab
    Then the empty state shows "No Job Postings yet"

  @empty-state @ac-6.3
  Scenario: A ranked posting means no empty state is shown
    Given the Candidate's minimum core Match is 90
    And the Job Posting "Frontend Tech Lead at Globex" is ranked
    And the Job Posting "Frontend Engineer at Initech" is skipped as "weak_core_match"
    When the Candidate opens the Ranked tab
    Then "Frontend Tech Lead at Globex" is listed
    And the text "No postings meet your job criteria." is absent

  @empty-state @ac-6.2
  Scenario: The "Skipped and excluded" tab lists Job criteria skips even when Ranked is empty
    Given the Candidate's minimum core Match is 100
    And no Job Posting is ranked
    And the Job Postings "Frontend Engineer at Initech" and "Platform Engineer at Hooli" are skipped as "weak_core_match"
    When the Candidate opens the "Skipped and excluded" tab
    Then both postings are listed with their reason lines

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-6.1
  Scenario: A visitor who is not signed in cannot open the Postings page
    Given the browser has no dashboard session
    When the visitor opens the Postings page
    Then the sign-in page is shown
    And no Job Posting data is returned

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   14  (14 automated, 0 @manual) — 2 are Scenario Outlines
# Path coverage:     happy, sad, empty-state, permission
# Gaps:              None for AC 6. Exact location of "Technologies not checked" is a Designer decision.
# ─────────────────────────────────────────────────────────────────────
