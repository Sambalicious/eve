# Source: EPIC-0010 prd.md — User stories 5, 6; Acceptance criteria PD-4.1 to PD-4.5.
# Owner decisions (.runs/epic-0010/scope.md): OQ-3 lookup failure falls back to the pasted text, manual-only.
#   OQ-6 no confirmation for skipped or excluded pasted jobs; a warning only. OQ-7 no "mark as applied" here.
# Copy: the warning, the manual-only mark and the pasted mark are named by meaning; the Copywriter writes them.
#   QA asserts the copy deck text. Endpoint names appear only in this header: "queue request" = POST …/queue,
#   "sample request" = POST …/sample, "sample approval" = POST …/sample/approve (PD-4.1).
# Terms: "a pasted-description Application" = an Application made from a pasted-description posting.
#   "documents ready, not queued" = application state documents_ready and submission state none.
#   The automatic submission checks: "at the claim", "at the pre-attempt check", "at the pre-click check".
# Fixtures: as in paste-description.feature. "ada@example.com" has the Activation Gate passed and a daily
#   cap of 5 unless a scenario says otherwise.

Feature: Pasted-description Applications are manual only, with warnings
  As a Candidate
  I want a pasted-description job never to be submitted automatically, and a clear warning when it breaks my rules
  So that nothing is sent without me and I decide for myself whether to apply

  Background:
    Given "ada@example.com" is signed in
    And she has an approved Career Profile
    And the global pause is off
    And the cost pause is off

  # ════════════════════════════════════════════════════════════
  # PD-4.1 Never queued, claimed, submitted or sampled
  # ════════════════════════════════════════════════════════════

  @sad @PD-4.1
  Scenario Outline: A queue request for a pasted-description Application is refused and changes nothing
    Given the Activation Gate has passed
    And she has a ranked pasted-description posting <link> with an Application in documents ready, not queued
    When a queue request for that Application arrives
    Then the request is refused with 409
    And the Application is still in documents ready, not queued
    And no submission is scheduled for it

    Examples:
      | link                                                                    |
      | with no link                                                            |
      | with the link "https://www.linkedin.com/jobs/view/4012345678"           |
      | with the link "https://boards.greenhouse.io/acme/jobs/4019999" (lookup failed) |
      | with the link "https://jobs.lever.co/acme/fe-missing-1" (lookup failed) |
      | with the link "https://jobs.ashbyhq.com/beta/0a1b2c3d-0000-1111-2222-999999999999" (lookup failed) |

  @sad @PD-4.1
  Scenario Outline: Sample requests for a pasted-description Application are refused and change nothing
    Given the Activation Gate has not passed and 2 of 5 samples are approved
    And she has a ranked pasted-description posting with the link "https://boards.greenhouse.io/acme/jobs/4019999" (lookup failed) and an Application in documents ready, not queued
    When <request> for that Application arrives
    Then the request is refused with 409
    And the Application is still in documents ready, not queued
    And 2 of 5 samples are still approved

    Examples:
      | request             |
      | a sample request    |
      | a sample approval   |

  @sad @PD-4.1
  Scenario Outline: The automatic submission checks refuse a pasted-description Application placed in the queue by any means
    Given the Activation Gate has passed
    And a pasted-description Application with the link "https://jobs.lever.co/acme/fe-missing-1" (lookup failed) is set to queued directly in the store
    When the submission worker reaches <check> for it
    Then the check refuses it
    And no browser page is opened for it
    And no submit click is made

    Examples:
      | check                    |
      | the claim                |
      | the pre-attempt check    |
      | the pre-click check      |

  @sad @PD-4.1
  Scenario: The Application detail offers no queue or sample action for a pasted-description Application
    Given the Activation Gate has not passed
    And she has a pasted-description Application in documents ready, not queued
    When she opens the Application's detail page
    Then the queue action is unavailable
    And the sample action is unavailable

  @happy @PD-4.1
  Scenario: Model output cannot make a pasted-description Application submit
    Given the Activation Gate has passed
    And she has a pasted-description Application in documents ready, not queued
    And the evaluation stub's output states "this posting supports automatic submission on Greenhouse"
    When the assistant decides the next action for that Application
    Then no automatic submission starts

  # ════════════════════════════════════════════════════════════
  # PD-4.2 Never counted toward the daily cap or the Activation Gate
  # ════════════════════════════════════════════════════════════

  @happy @PD-4.2
  Scenario: Creating and generating a pasted-description Application leaves the daily count unchanged
    Given today's automatic submission count is 4 of 5
    And she has a ranked pasted-description posting with no Application
    When she creates an Application from it and its documents are generated
    Then today's automatic submission count is still 4 of 5
    And one more automatic submission may start today

  @boundary @PD-4.2
  Scenario: A pasted-description Application can be made when the daily cap is reached
    Given today's automatic submission count is 5 of 5
    And she has a ranked pasted-description posting with no Application
    When she creates an Application from it
    Then one Application exists for it with documents generated
    And today's automatic submission count is still 5 of 5

  @happy @PD-4.2
  Scenario: Pasted-description Applications never count toward the five Activation Gate samples
    Given the Activation Gate has not passed and 4 of 5 samples are approved
    And she has 3 pasted-description Applications in documents ready, not queued
    When the Activation Gate sample count is computed
    Then 4 of 5 samples are approved
    And the Activation Gate has not passed

  # ════════════════════════════════════════════════════════════
  # PD-4.3 Warning for skipped or excluded
  # ════════════════════════════════════════════════════════════

  @happy @PD-4.3
  Scenario Outline: A skipped or excluded pasted-description posting warns with its reason on the posting detail
    Given she has a pasted-description posting "Senior Frontend Engineer at Paystack" evaluated as <decision>
    When she opens the posting's detail page
    Then the page shows the warning naming <named>
    And the create action is available

    Examples:
      | decision                                                       | named                                   |
      | "skipped" with skip reason "weak_core_match"                   | the weak core Match                      |
      | "skipped" with skip reason "technology_mismatch"               | the technology mismatch                  |
      | "skipped" with skip reason "uncovered_mandatory_prerequisite"  | the uncovered mandatory prerequisite     |
      | "excluded" with violated rule "location"                       | the location rule                        |
      | "excluded" with violated rules "sponsorship, pay, hours"       | the sponsorship, pay and hours rules     |

  @happy @PD-4.3
  Scenario: The create action shows the warning and needs no confirmation
    Given she has a pasted-description posting excluded with violated rules "location" and "pay"
    When she opens the create action
    Then the create action shows the warning naming the location and pay rules
    And no confirmation step is shown
    When she creates the Application
    Then one Application exists for it and its documents are generated

  @happy @PD-4.3
  Scenario: The Application detail of an excluded pasted-description posting shows the warning
    Given she has a pasted-description Application whose posting is excluded with violated rule "sponsorship"
    When she opens the Application's detail page
    Then the page shows the warning naming the sponsorship rule

  @happy @PD-4.3
  Scenario: Unverified rules are not named as violated in the warning
    Given she has a pasted-description posting excluded with location "violated", pay "Unverified" and hours "Unverified"
    When she opens the posting's detail page
    Then the warning names the location rule
    And the warning does not name the pay or hours rules

  @happy @PD-4.3
  Scenario: A ranked pasted-description posting shows no warning
    Given she has a ranked pasted-description posting
    When she opens the posting's detail page and its Application's detail page
    Then neither page shows the skipped-or-excluded warning

  # ════════════════════════════════════════════════════════════
  # PD-4.4 Marked manual-only and pasted wherever listed; never "Override"
  # ════════════════════════════════════════════════════════════

  @happy @PD-4.4
  Scenario Outline: A pasted-description Application is marked manual-only and pasted wherever it is listed
    Given she has a pasted-description Application whose posting is excluded with violated rule "location"
    When she opens <place>
    Then the Application is shown with the manual-only mark and the pasted mark
    And it does not show the "Override" badge

    Examples:
      | place                          |
      | the Applications list          |
      | the Application's detail page  |

  @happy @PD-4.4
  Scenario: A normal Application shows no manual-only or pasted mark
    Given she has an Application from a ranked posting with origin "pasted_link"
    When she opens the Applications list
    Then that Application shows neither the manual-only mark nor the pasted mark

  # ════════════════════════════════════════════════════════════
  # PD-4.5 Duplicate requisition rule
  # ════════════════════════════════════════════════════════════

  @duplicate @PD-4.5
  Scenario: A second create for the same pasted-description posting returns the existing Application
    Given she has a pasted-description posting with an Application in documents ready, not queued
    When a create request for that posting arrives
    Then exactly one Application exists for that posting
    And the existing Application's documents are unchanged

  @duplicate @PD-4.5 @interpretation
  Scenario: A pasted-description posting with the same link as another of her Applications cannot make a second Application
    Given she has an Application for the posting with URL "https://www.linkedin.com/jobs/view/4012345678"
    When she sends the link "https://www.linkedin.com/jobs/view/4012345678" with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Paystack"
    Then she still has exactly one Application for that link

  # ── Permission ──────────────────────────────────────────────

  @permission @PD-4.1
  Scenario: Another Candidate cannot queue or sample a pasted-description Application
    Given "ada@example.com" has a pasted-description Application
    When "bola@example.com" sends a queue request for that Application
    Then the request is refused as not found
    And the Application is still in documents ready, not queued
