# Source: prd-apply-anyway.md (AA-1.1 to AA-7.6; decisions P1, P2, P3; owner decisions D1 to D8 in
#     .runs/aa-bounds/scope.md), CONTEXT.md (Override). Amends prd.r4.md lines 7, 121, 160, 172, 204 and
#     EPIC-0004 prd.r4.md AC 5.8 / 4.6 as recorded in the PRD's "Amendments".
# Copy: strings are named by slot (C-AA-n) from design-spec-apply-anyway.md. The Copywriter fills the
#     copy deck under the same keys; QA asserts the deck text. Existing strings are quoted verbatim
#     (C-SKIP-*, C-JC-SKIP-WEAK, api.error.posting_hidden, the application_not_eligible message).
# Terms:
#   - "decision" = a posting's status, skip reason, skip detail and violated Eligibility rule set.
#     Unverified rules are not violations. skip_detail holds only the first violated rule.
#   - "override" = the Candidate override recorded on an Application (CONTEXT.md). "Has an override
#     recorded" includes a legacy override (time only, no stored decision, AA-2.7).
#   - "applies" = AA-4.3: the posting is visible and ranked, or it is visible, its stored decision is
#     overridable (r2, TM-F-03) and its current decision equals the stored decision (AA-2.3). "notAppliesReason" is the first of hidden,
#     legacy_no_decision, decision_changed that holds, and null when applies is true.
#   - "documents ready, not queued" = application state documents_ready and submission state none.
#   - "the acknowledgement" = the decision the dialog showed, echoed in the create request (AA-2.1).
#   - The three checks of automatic submission (AA-2.4): "at the claim", "at the pre-attempt check"
#     (after the browser lease, before any page opens), "at the pre-click check" (before the single
#     submit click).
# Interpretations (not blockers):
#   - A request whose acknowledgement names an overridable decision while the posting's current
#     decision is not overridable is refused as not overridable (C-AA-10), not as a changed decision:
#     the current decision is checked first (AA-1.2, AA-1.4).
#   - A create for a now-ranked posting that already has an Application returns that Application
#     unchanged (the existing ranked create path, AA-1.6); any stored override stays as it was.

Feature: Apply anyway with bounds and consent
  As the Candidate
  I want to override a weak-Match skip or an Industry-only exclusion for one posting, knowingly and only for the reason I saw
  So that I can apply to a role my rules reject without the assistant ever sending something I did not choose

  Background:
    Given the Candidate is signed in to the dashboard with their Google account
    And the global pause is off
    And the cost pause is off

  # ════════════════════════════════════════════════════════════
  # AA-1. Which decisions can be overridden
  # ════════════════════════════════════════════════════════════

  # ── Happy path ──────────────────────────────────────────────

  @happy @AA-1.1 @AA-4.1
  Scenario Outline: An overridable posting offers "Prepare documents anyway"
    Given the visible Job Posting "Senior Frontend Engineer at Acme Payments" with requisition ID "R-4101" has status "<status>", skip reason "<skip reason>", skip detail "<skip detail>" and violated rules "<violated rules>"
    And no Application exists for requisition "R-4101"
    When the Candidate opens the posting detail
    Then the posting detail offers the action C-AA-1 ("Prepare documents anyway")
    And the reason line "<reason line>" is shown

    Examples:
      | status   | skip reason                      | skip detail                            | violated rules | reason line                                                                              |
      | skipped  | weak_core_match                  | none                                   | none           | Skipped: core Match 60% is below your 70%.                                               |
      | skipped  | uncovered_mandatory_prerequisite | Professional Kotlin Android experience | none           | Skipped: uncovered mandatory prerequisite "Professional Kotlin Android experience".      |
      | skipped  | no_core_responsibilities         | none                                   | none           | Skipped: no core responsibilities found in the posting, so the Match can't be checked.   |
      | excluded | violated_rule                    | industry                               | industry       | Excluded: violated industry rule.                                                         |

  @happy @AA-1.1 @AA-2.2
  Scenario Outline: Confirming the dialog on an overridable posting creates an Application with the override
    Given the Activation Gate has passed
    And the visible Job Posting "Senior Frontend Engineer at Acme Payments" with requisition ID "R-4101" has status "<status>", skip reason "<skip reason>", skip detail "<skip detail>" and violated rules "<violated rules>"
    And no Application exists for requisition "R-4101"
    When the Candidate presses "Prepare documents anyway" and confirms the override dialog
    Then one Application exists for requisition "R-4101"
    And the Application has an override storing status "<status>", skip reason "<skip reason>", skip detail "<skip detail>" and violated rules "<violated rules>"
    And the Application detail page opens with the "Override" badge (C-AA-15)

    Examples:
      | status   | skip reason                      | skip detail                            | violated rules |
      | skipped  | weak_core_match                  | none                                   | none           |
      | skipped  | uncovered_mandatory_prerequisite | Professional Kotlin Android experience | none           |
      | skipped  | no_core_responsibilities         | none                                   | none           |
      | excluded | violated_rule                    | industry                               | industry       |

  # ── Boundary ────────────────────────────────────────────────

  @boundary @AA-1.1
  Scenario: Unverified rules alongside a violated industry rule keep the exclusion overridable
    Given the visible Job Posting "Frontend Engineer at Lucky Odds Ltd" with requisition ID "LO-11" is excluded with industry "violated", location "met", sponsorship "Not applicable", pay "Unverified" and hours "Unverified"
    And no Application exists for requisition "LO-11"
    When the Candidate opens the posting detail
    Then the posting detail offers the action C-AA-1 ("Prepare documents anyway")
    And the override dialog would echo violated rules "industry"

  # ── Sad path: non-overridable exclusions ────────────────────

  @sad @AA-1.2 @AA-1.3 @AA-1.4
  Scenario Outline: An exclusion with any violated rule other than industry is not overridable
    Given the visible Job Posting "Frontend Engineer at Initech" with requisition ID "IN-21" is excluded with violated rules "<violated rules>"
    And no Application exists for requisition "IN-21"
    When the Candidate opens the posting detail
    Then the posting detail does not offer "Prepare documents anyway"
    When a create request for requisition "IN-21" arrives with the acknowledgement status "excluded", skip reason "violated_rule", skip detail "<first rule>" and violated rules "<violated rules>"
    Then the request is refused with 409 and the message C-AA-10
    And the message is not "This Job Posting is still being checked or couldn't be checked, so it can't become an Application yet."
    And no Application exists for requisition "IN-21"

    Examples:
      | violated rules        | first rule  |
      | sponsorship           | sponsorship |
      | pay                   | pay         |
      | hours                 | hours       |
      | industry, sponsorship | industry    |
      | industry, pay         | industry    |
      | industry, hours       | industry    |

  @happy @AA-1.2 @D-A18
  Scenario: A location exclusion is overridable for a manual application only
    Given the visible Job Posting "Frontend Engineer at Initech" with requisition ID "IN-21" is excluded with violated rules "location"
    And no Application exists for requisition "IN-21"
    When the Candidate opens the posting detail
    Then the posting detail offers the action C-AA-1 ("Prepare documents anyway")
    And the override dialog says the documents are prepared without sending
    When a create request for requisition "IN-21" arrives with the acknowledgement status "excluded", skip reason "violated_rule", skip detail "location" and violated rules "location"
    Then an Application exists for requisition "IN-21"
    And its manual-only flag is set
    And it is never queued, claimed or submitted

  @sad @AA-1.2 @AA-1.4
  Scenario: An exclusion that includes a rule unknown to the override check is not overridable
    Given the stored Eligibility result of the visible Job Posting with requisition ID "IN-22" has violated rules "industry" and "commute"
    And the posting is excluded
    When a create request for requisition "IN-22" arrives with the acknowledgement status "excluded", skip reason "violated_rule", skip detail "industry" and violated rules "industry, commute"
    Then the request is refused with 409 and the message C-AA-10
    And no Application exists for requisition "IN-22"

  # ── Sad path: non-overridable skips and statuses ────────────

  @sad @AA-1.2 @AA-1.3 @AA-1.4
  Scenario Outline: A skip that is not a weak Match is not overridable
    Given the visible Job Posting "Frontend Engineer at Contoso" with requisition ID "CO-31" is skipped with skip reason "<skip reason>" and skip detail "<skip detail>"
    And no Application exists for requisition "CO-31"
    When the Candidate opens the posting detail
    Then the posting detail does not offer "Prepare documents anyway"
    When a create request for requisition "CO-31" arrives with the acknowledgement status "skipped", skip reason "<skip reason>", skip detail "<skip detail>" and violated rules "none"
    Then the request is refused with 409 and the message C-AA-10
    And no Application exists for requisition "CO-31"

    Examples:
      | skip reason                    | skip detail |
      | technology_mismatch            | none        |
      | unsupported_application_system | Workday     |

  @sad @AA-1.2 @AA-1.4
  Scenario: A not-software-role posting is hidden and refused as hidden
    Given the Job Posting "Sales Engineer at Hooli" with requisition ID "HO-41" is skipped with skip reason "not_software_role" and is hidden for the Candidate
    When a create request for requisition "HO-41" arrives with the acknowledgement status "skipped", skip reason "not_software_role", skip detail "none" and violated rules "none"
    Then the request is refused with 409 posting_hidden
    And no Application exists for requisition "HO-41"

  @sad @AA-1.2 @AA-7.3
  Scenario Outline: A posting still being checked or that couldn't be checked is not overridable
    Given the visible Job Posting with requisition ID "UM-51" has status "<status>"
    When the Candidate opens the posting detail
    Then the posting detail does not offer "Prepare documents anyway"
    When a create request for requisition "UM-51" arrives with the acknowledgement status "<status>", skip reason "none", skip detail "none" and violated rules "none"
    Then the request is refused with 409 application_not_eligible
    And the message is "This Job Posting is still being checked or couldn't be checked, so it can't become an Application yet."
    And no Application exists for requisition "UM-51"

    Examples:
      | status                |
      | checking              |
      | waiting_to_be_checked |
      | not_checked           |
      | evaluation_failed     |

  @sad @AA-1.2 @AA-7.2 @AA-7.5
  Scenario: A hidden posting whose decision is overridable is refused with posting_hidden
    Given the Job Posting "Senior Platform Engineer at Lumon" with requisition ID "LU-61" is skipped with skip reason "weak_core_match"
    And the posting is hidden for the Candidate because its role family is unchecked
    When a create request for requisition "LU-61" arrives with the acknowledgement status "skipped", skip reason "weak_core_match", skip detail "none" and violated rules "none"
    Then the request is refused with 409 posting_hidden
    And no Application exists for requisition "LU-61"

  @sad @AA-1.2
  Scenario: Refusing an override leaves an existing Application unchanged
    Given the visible Job Posting with requisition ID "IN-23" is excluded with violated rules "location"
    And an Application for requisition "IN-23" exists in documents ready, not queued, with no override
    When a create request for requisition "IN-23" arrives with the acknowledgement status "excluded", skip reason "violated_rule", skip detail "location" and violated rules "location"
    Then the request is refused with 409 and the message C-AA-10
    And the Application for requisition "IN-23" still has no override
    And its documents and submission state are unchanged

  @sad @AA-1.4
  Scenario: A request that claims an overridable decision for a non-overridable posting is refused
    Given the visible Job Posting with requisition ID "IN-24" is excluded with violated rules "location"
    When a create request for requisition "IN-24" arrives with the acknowledgement status "skipped", skip reason "weak_core_match", skip detail "none" and violated rules "none"
    Then the request is refused with 409 and the message C-AA-10
    And no Application exists for requisition "IN-24"

  # ── Posting unchanged and ranked create unchanged ───────────

  @happy @AA-1.5
  Scenario: An override never changes the posting's status, reason, rank or tab
    Given the visible Job Posting "Senior Frontend Engineer at Acme Payments" with requisition ID "R-4101" is skipped with skip reason "weak_core_match"
    And the posting is listed on the "Skipped and excluded" tab
    When the Candidate presses "Prepare documents anyway" and confirms the override dialog
    Then the posting still has status "skipped" and skip reason "weak_core_match"
    And the posting has no rank
    And the posting is still listed on the "Skipped and excluded" tab and not on the "Ranked" tab

  @happy @AA-1.6 @AA-6.4
  Scenario: A ranked posting creates a normal Application with no acknowledgement and no override
    Given the visible Job Posting "Frontend Lead at Globex" with requisition ID "L-77" is ranked
    And no Application exists for requisition "L-77"
    When the Candidate presses "Prepare documents"
    Then no override dialog is shown
    And one Application exists for requisition "L-77" with no override
    And the Application shows no "Override" badge

  # ════════════════════════════════════════════════════════════
  # AA-2. Binding and invalidation
  # ════════════════════════════════════════════════════════════

  # ── Acknowledgement ─────────────────────────────────────────

  @validation @AA-2.1 @AA-7.3
  Scenario: A create for a skipped posting without the acknowledgement is refused
    Given the visible Job Posting with requisition ID "R-4102" is skipped with skip reason "weak_core_match"
    When a create request for requisition "R-4102" arrives with no acknowledgement
    Then the request is refused with 409 and the message C-AA-12
    And no Application exists for requisition "R-4102"

  @validation @AA-2.1 @AA-7.3
  Scenario: A create for an Industry-only excluded posting without the acknowledgement is refused
    Given the visible Job Posting with requisition ID "LO-12" is excluded with violated rules "industry"
    When a create request for requisition "LO-12" arrives with no acknowledgement
    Then the request is refused with 409 and the message C-AA-12
    And no Application exists for requisition "LO-12"

  @sad @AA-2.1 @AA-7.3
  Scenario Outline: An acknowledgement that differs from the current decision is refused
    Given the visible Job Posting with requisition ID "R-4103" is skipped with skip reason "uncovered_mandatory_prerequisite", skip detail "Professional Kotlin Android experience" and violated rules "none"
    When a create request for requisition "R-4103" arrives with the acknowledgement status "<status>", skip reason "<skip reason>", skip detail "<skip detail>" and violated rules "<violated rules>"
    Then the request is refused with 409 and the message C-AA-9
    And no Application exists for requisition "R-4103"

    Examples:
      | status   | skip reason                      | skip detail                  | violated rules |
      | skipped  | weak_core_match                  | none                         | none           |
      | skipped  | uncovered_mandatory_prerequisite | Active security clearance    | none           |
      | skipped  | no_core_responsibilities         | none                         | none           |
      | excluded | violated_rule                    | industry                     | industry       |

  @sad @AA-2.1
  Scenario: An acknowledgement whose violated rule set differs from the current set is refused
    Given the visible Job Posting with requisition ID "LO-13" is excluded with violated rules "industry"
    When a create request for requisition "LO-13" arrives with the acknowledgement status "excluded", skip reason "violated_rule", skip detail "industry" and violated rules "industry, hours"
    Then the request is refused with 409 and the message C-AA-9
    And no Application exists for requisition "LO-13"

  @sad @AA-2.1 @AA-4.2
  Scenario: The decision changes while the dialog is open and the page reloads the posting
    Given the visible Job Posting "Senior Frontend Engineer at Acme Payments" with requisition ID "R-4104" is skipped with skip reason "weak_core_match"
    And the Candidate has pressed "Prepare documents anyway" and the override dialog shows "Skipped: core Match 60% is below your 70%."
    And the posting is then re-decided as skipped with skip reason "uncovered_mandatory_prerequisite" and skip detail "Active security clearance"
    When the Candidate confirms the override dialog
    Then the dialog closes
    And the posting detail shows the message C-AA-9
    And the posting detail shows the reason line "Skipped: uncovered mandatory prerequisite \"Active security clearance\"."
    And no Application exists for requisition "R-4104"

  @sad @AA-2.1 @AA-4.2
  Scenario: After a refused changed decision the Candidate can confirm the new reason
    Given the posting detail for requisition "R-4104" shows the message C-AA-9 after a refused override
    And the posting is skipped with skip reason "uncovered_mandatory_prerequisite" and skip detail "Active security clearance"
    When the Candidate presses "Prepare documents anyway" and confirms the override dialog
    Then the override dialog showed "Skipped: uncovered mandatory prerequisite \"Active security clearance\"."
    And the Application for requisition "R-4104" has an override storing skip reason "uncovered_mandatory_prerequisite" and skip detail "Active security clearance"

  @happy @AA-2.1 @AA-1.6
  Scenario: A posting that became ranked before Confirm gets a normal Application
    Given the visible Job Posting "Senior Frontend Engineer at Acme Payments" with requisition ID "R-4105" was skipped with skip reason "weak_core_match" when the Candidate opened the override dialog
    And the posting is then re-decided as ranked
    When the Candidate confirms the override dialog
    Then one Application exists for requisition "R-4105" with no override
    And the Application detail page opens with the toast C-AA-14
    And the Application shows no "Override" badge

  # ── Stored decision ─────────────────────────────────────────

  @happy @AA-2.2
  Scenario: The override stores the time and the decision from the locked read
    Given the visible Job Posting with requisition ID "LO-14" is excluded with violated rules "industry" and skip detail "industry"
    When the Candidate presses "Prepare documents anyway" and confirms the override dialog at "2026-10-29T10:00:00+01:00"
    Then the Application for requisition "LO-14" has an override made at "2026-10-29T10:00:00+01:00"
    And the override stores status "excluded", skip reason "violated_rule", skip detail "industry" and violated rules "industry"

  # ── Applies (comparison) ────────────────────────────────────

  @happy @AA-2.3 @AA-4.3
  Scenario Outline: Whether an override applies follows the posting's current decision
    Given an Application for requisition "R-4106" has an override storing status "skipped", skip reason "uncovered_mandatory_prerequisite", skip detail "Professional Kotlin Android experience" and violated rules "none"
    And the posting is now <current decision>
    When the Application is read
    Then the override's applies value is <applies>
    And the override's notAppliesReason is <reason>

    Examples:
      | current decision                                                                                                   | applies | reason             |
      | visible and skipped with skip reason "uncovered_mandatory_prerequisite" and skip detail "Professional Kotlin Android experience" | true    | null               |
      | visible and ranked                                                                                                  | true    | null               |
      | visible and skipped with skip reason "uncovered_mandatory_prerequisite" and skip detail "Active security clearance" | false   | "decision_changed" |
      | visible and skipped with skip reason "weak_core_match"                                                              | false   | "decision_changed" |
      | visible and excluded with violated rules "location"                                                                 | false   | "decision_changed" |
      | visible and evaluation_failed                                                                                       | false   | "decision_changed" |
      | visible and checking                                                                                                | false   | "decision_changed" |
      | visible and waiting_to_be_checked                                                                                   | false   | "decision_changed" |
      | visible and not_checked                                                                                             | false   | "decision_changed" |
      | hidden and skipped with skip reason "uncovered_mandatory_prerequisite" and skip detail "Professional Kotlin Android experience" | false   | "hidden"           |
      | hidden and ranked                                                                                                   | false   | "hidden"           |
      | hidden and excluded with violated rules "location"                                                                  | false   | "hidden"           |

  @happy @AA-2.3 @AA-2.4
  Scenario: A queued override whose decision still matches is submitted at all three checks
    Given the Activation Gate has passed
    And automatic submission is enabled
    And today's automatic submission count is 1
    And a queued automatic Application for requisition "LO-15" at "Lucky Odds Ltd" has an override storing status "excluded", skip reason "violated_rule", skip detail "industry" and violated rules "industry"
    And the posting is still visible and excluded with violated rules "industry"
    When the submission job runs
    Then the claim, the pre-attempt check and the pre-click check all accept the Application
    And the form for requisition "LO-15" is submitted
    And today's automatic submission count is 2

  @happy @AA-2.3
  Scenario: A posting that becomes ranked is submitted as a normal ranked posting whatever its override says
    Given the Activation Gate has passed
    And automatic submission is enabled
    And a queued automatic Application for requisition "R-4107" has an override storing status "skipped" and skip reason "weak_core_match"
    And the posting is now visible and ranked
    When the submission job runs
    Then the form for requisition "R-4107" is submitted

  # ── The three checks drop a stale override ──────────────────

  @sad @AA-2.4 @AA-2.5 @AA-7.5
  Scenario Outline: A queued override that no longer applies is dropped at each check and never submitted
    Given the Activation Gate has passed
    And automatic submission is enabled
    And today's automatic submission count is 1
    And a queued automatic Application for requisition "R-4108" has an override storing status "skipped", skip reason "weak_core_match", skip detail "none" and violated rules "none"
    And the posting's decision changes to <new decision> <when>
    When the submission job runs
    Then the Application for requisition "R-4108" is dropped <at check>
    And no form is submitted for requisition "R-4108"
    And the Application returns to documents ready, not queued
    And today's automatic submission count is still 1

    Examples:
      | new decision                                                         | when                                              | at check                   |
      | skipped with skip reason "uncovered_mandatory_prerequisite"          | before the claim                                  | at the claim               |
      | excluded with violated rules "location"                              | before the claim                                  | at the claim               |
      | evaluation_failed                                                    | before the claim                                  | at the claim               |
      | skipped with skip reason "no_core_responsibilities"                  | after the claim and before the browser lease      | at the pre-attempt check   |
      | excluded with violated rules "industry"                              | after the claim and before the browser lease      | at the pre-attempt check   |
      | checking                                                             | after the claim and before the browser lease      | at the pre-attempt check   |
      | skipped with skip reason "uncovered_mandatory_prerequisite"          | while the form is being filled                    | at the pre-click check     |
      | excluded with violated rules "hours"                                 | while the form is being filled                    | at the pre-click check     |
      | evaluation_failed                                                    | while the form is being filled                    | at the pre-click check     |

  @sad @AA-2.4 @AA-2.3
  Scenario: An Industry-only override is dropped when another violated rule is added
    Given the Activation Gate has passed
    And automatic submission is enabled
    And a queued automatic Application for requisition "LO-16" has an override storing status "excluded", skip reason "violated_rule", skip detail "industry" and violated rules "industry"
    And the posting is re-evaluated as excluded with violated rules "industry, location" and skip detail "industry"
    When the submission job runs
    Then the Application for requisition "LO-16" is dropped at the claim
    And no form is submitted for requisition "LO-16"

  @sad @AA-2.4 @AA-7.5
  Scenario: A queued override whose posting becomes hidden is dropped at the claim
    Given the Activation Gate has passed
    And automatic submission is enabled
    And a queued automatic Application for requisition "LU-62" has an override storing status "skipped" and skip reason "weak_core_match"
    And the posting is still skipped with skip reason "weak_core_match"
    And the Candidate unchecks the posting's role family and saves the Job criteria, so the posting is hidden
    When the submission job runs
    Then the Application for requisition "LU-62" is dropped at the claim
    And no form is submitted for requisition "LU-62"
    And the Application returns to documents ready, not queued

  @sad @AA-2.4 @AA-2.3 @AA-7.5
  Scenario: An override follows ranked, then a different reason, then the overridden reason again
    Given the Activation Gate has passed
    And automatic submission is enabled
    And an Application for requisition "R-4109" has an override storing status "skipped" and skip reason "weak_core_match"
    When the posting becomes ranked
    Then the Application for requisition "R-4109" is submittable as a ranked posting
    When the posting is re-decided as skipped with skip reason "uncovered_mandatory_prerequisite"
    And the Application is queued and the submission job runs
    Then the Application for requisition "R-4109" is dropped at the claim and returns to documents ready, not queued
    When the posting is re-decided as skipped with skip reason "weak_core_match"
    Then the override's applies value is true
    And the Application for requisition "R-4109" is accepted at the claim if it is queued again

  # ── Drop returns to documents ready ─────────────────────────

  @sad @AA-2.5
  Scenario: A dropped override keeps its documents, answers and override record
    Given a queued automatic Application for requisition "R-4110" queued for WAT day "2026-10-29" has an override storing skip reason "weak_core_match"
    And it has a tailored resume, a cover letter and 6 stored form answers
    And the posting is re-decided as excluded with violated rules "pay"
    When the claim check runs for requisition "R-4110" at "2026-10-29T09:00:00+01:00"
    Then the Application has application state "documents_ready" and no submission state
    And its queued day is cleared
    And its tailored resume, cover letter and 6 form answers are kept
    And its override record still stores skip reason "weak_core_match"
    And a "queued_posting_dropped" submission event is logged for it
    And no cap slot for "2026-10-29" is used

  @sad @AA-2.5
  Scenario: A drop at the pre-click check frees the claimed cap slot
    Given the Activation Gate has passed
    And today in WAT is "2026-10-29"
    And today's automatic submission count is 4
    And the claimed automatic Application for requisition "R-4111" has an override storing skip reason "weak_core_match"
    And the posting is re-decided as skipped with skip reason "no_core_responsibilities" while the form is being filled
    When the pre-click check runs for requisition "R-4111"
    Then the submit button is not clicked
    And the Application returns to documents ready, not queued
    And today's automatic submission count is 4
    And one more automatic submission can start today

  @sad @AA-2.5 @AA-7.3
  Scenario Outline: Every queued automatic Application whose posting is not submittable returns to documents ready
    Given the Activation Gate has passed
    And automatic submission is enabled
    And a queued automatic Application for requisition "IN-71" at "Initech" has no Candidate override
    And <cause>
    When the submission job runs
    Then the Application for requisition "IN-71" is dropped and not submitted
    And the Application returns to documents ready, not queued
    And its documents and form answers are kept
    And a "queued_posting_dropped" submission event is logged for it

    Examples:
      | cause                                                                           |
      | the Job Posting has closed                                                      |
      | a Job criteria save re-decided the posting as skipped with skip reason "weak_core_match" |
      | a Job criteria save re-decided the posting as skipped with skip reason "technology_mismatch" |
      | the posting was re-evaluated as excluded with violated rules "hours"            |
      | the posting is hidden because it aged past 60 days                              |
      | the posting is being re-checked with status "checking" at claim time            |

  @happy @AA-2.5 @P2
  Scenario: A dropped Application no longer blocks its requisition from being decided again
    Given the Application for requisition "R-4112" was dropped at the claim and is in documents ready, not queued
    And it has an override storing skip reason "weak_core_match"
    And the posting is now skipped with skip reason "uncovered_mandatory_prerequisite" and skip detail "Active security clearance"
    When the Candidate opens the posting detail
    Then the posting detail offers the action C-AA-1 ("Prepare documents anyway")

  # ── Not a latch ─────────────────────────────────────────────

  @happy @AA-2.6
  Scenario: A decision that changes and changes back between checks still applies at the next check
    Given the Activation Gate has passed
    And automatic submission is enabled
    And a queued automatic Application for requisition "R-4113" has an override storing status "skipped" and skip reason "weak_core_match"
    And the posting was re-decided as skipped with skip reason "technology_mismatch" and then back to skip reason "weak_core_match" before any check ran
    When the submission job runs
    Then the claim accepts the Application for requisition "R-4113"
    And the form for requisition "R-4113" is submitted

  @happy @AA-2.6 @AA-6.2
  Scenario: Deciding again replaces the stored decision
    Given an Application for requisition "R-4114" is in documents ready, not queued
    And it has an override made at "2026-10-27T10:00:00+01:00" storing skip reason "weak_core_match"
    And the posting is now visible and excluded with violated rules "industry"
    When the Candidate presses "Prepare documents anyway" and confirms the override dialog at "2026-10-29T11:00:00+01:00"
    Then the override stores status "excluded", skip reason "violated_rule", skip detail "industry" and violated rules "industry"
    And the override was made at "2026-10-29T11:00:00+01:00"
    And the override's applies value is true

  # ── Legacy overrides ────────────────────────────────────────

  @sad @AA-2.7
  Scenario: A legacy override with no stored decision never applies
    Given an Application for requisition "R-4115" has a legacy override made at "2026-10-28T12:00:00+01:00" with no stored decision
    And the posting is visible and skipped with skip reason "weak_core_match"
    When the Application is read
    Then the override's applies value is false
    And the override's notAppliesReason is "legacy_no_decision"
    And the override's status, skip reason, skip detail and violated rules are all null

  @sad @AA-2.7 @AA-4.3
  Scenario: A hidden legacy override reports hidden first
    Given an Application for requisition "R-4115" has a legacy override with no stored decision
    And the posting is hidden and skipped with skip reason "weak_core_match"
    When the Application is read
    Then the override's applies value is false
    And the override's notAppliesReason is "hidden"

  @happy @AA-2.7 @AA-4.3
  Scenario: A legacy override on a visible ranked posting applies
    Given an Application for requisition "R-4115" has a legacy override with no stored decision
    And the posting is visible and ranked
    When the Application is read
    Then the override's applies value is true
    And the override's notAppliesReason is null

  @sad @AA-2.7 @AA-2.4
  Scenario: A queued legacy override is dropped at the next check
    Given the Activation Gate has passed
    And automatic submission is enabled
    And a queued automatic Application for requisition "R-4116" has a legacy override with no stored decision
    And the posting is visible and skipped with skip reason "weak_core_match"
    When the submission job runs
    Then the Application for requisition "R-4116" is dropped at the claim
    And no form is submitted for requisition "R-4116"
    And the Application returns to documents ready, not queued

  @sad @AA-2.7 @AA-4.5
  Scenario: A legacy override shows the date chosen and that it no longer applies
    Given an Application for requisition "R-4117" is in documents ready, not queued
    And it has a legacy override made at "2026-10-28T12:00:00+01:00" with no stored decision
    And the posting is visible and skipped with skip reason "weak_core_match"
    When the Candidate opens the Application detail
    Then the header shows the "Override" badge (C-AA-15)
    And the Override fact C-AA-16 shows C-AA-18 with the date "28 Oct 2026"
    # r2 (F-QG-3): a legacy override's alert body is C-AA-39, not C-AA-21.
    And the alert C-AA-20 with C-AA-39 and the link C-AA-22 is shown

  @sad @AA-2.7
  Scenario: No migration backfills a decision for a legacy override
    Given an Application for requisition "R-4118" has a legacy override made before this change
    When the database is migrated to this release
    Then the override still has no stored status, skip reason, skip detail or violated rules

  # ── Every other rule still applies ──────────────────────────

  @sad @AA-2.8
  Scenario Outline: The usual submission rules hold for a queued override whose decision still applies
    Given a queued automatic Application for requisition "R-4119" at "Acme Payments" has an override whose decision still applies
    And <condition>
    When the submission job runs
    Then <outcome>

    Examples:
      | condition                                                                     | outcome                                                                        |
      | the Activation Gate has passed and today's automatic submission count is 5     | no submission attempt starts for requisition "R-4119" and it is queued for tomorrow |
      | the Activation Gate has passed and the global pause is on                      | no submission attempt starts for requisition "R-4119"                          |
      | the Activation Gate has passed and paid automation is paused for cost         | no submission attempt starts for requisition "R-4119"                          |
      | the Activation Gate has not passed                                            | the submission is refused and logged                                           |
      | the Activation Gate has passed and automatic submission is disabled           | no submission attempt starts for requisition "R-4119"                          |
      | the Activation Gate has passed and an existing application is recorded for requisition "R-4119" | the Application is refused as a duplicate requisition              |
      | the Activation Gate has passed and "Acme Payments" has an active Application for requisition "R-1042" | the Application is held for same-company review                 |
      | the Activation Gate has passed and the form redirects to "apply.thirdparty-forms.example" | the Application is a Blocked Application with the reason "Automation couldn't complete the form" |

  # ════════════════════════════════════════════════════════════
  # AA-3. Activation Gate samples
  # ════════════════════════════════════════════════════════════

  @sad @AA-3.1
  Scenario Outline: An Application with an override recorded cannot be made a sample
    Given the Activation Gate has not passed
    And an Application for requisition "R-4201" is in documents ready, not queued
    And it has <override>
    And the posting is <posting>
    When a make-sample request for that Application arrives
    Then the request is refused with 409 and the message C-AA-37
    And the Application is not a sample
    And its submission state is unchanged

    Examples:
      | override                                                    | posting                                                |
      | an override storing skip reason "weak_core_match" that applies | visible and skipped with skip reason "weak_core_match" |
      | an override storing skip reason "weak_core_match" that no longer applies | visible and excluded with violated rules "location" |
      | an override storing skip reason "weak_core_match"           | visible and ranked                                     |
      | a legacy override with no stored decision                   | visible and ranked                                     |

  @sad @AA-3.1
  Scenario Outline: An Application whose posting is not ranked cannot be made a sample
    Given the Activation Gate has not passed
    And an Application for requisition "R-4202" is in documents ready, not queued, with no override
    And the posting is visible and <status>
    When a make-sample request for that Application arrives
    Then the request is refused with 409 and the message C-AA-37
    And the Application is not a sample

    Examples:
      | status                                               |
      | skipped with skip reason "weak_core_match"           |
      | excluded with violated rules "industry"              |
      | evaluation_failed                                    |

  @happy @AA-3.1
  Scenario: A ranked Application with no override can still be made a sample
    Given the Activation Gate has not passed
    And an Application for requisition "R-4203" is in documents ready, not queued, with no override
    And the posting is visible and ranked
    When a make-sample request for that Application arrives
    Then the Application is a sample awaiting review

  @sad @AA-3.2
  Scenario: Approving a sample whose posting became excluded keeps the excluded result
    Given the Activation Gate has not passed
    And 2 samples have been approved
    And a sample Application for requisition "R-4204" at "Initech" with no override is awaiting review
    And the posting is now excluded with violated rules "location"
    When the Candidate approves the sample
    Then the sample is not submitted
    And the page shows "Not submitted. This Job Posting has a violated Eligibility rule: location."
    And the approved sample count is still 2

  @sad @AA-3.2
  Scenario Outline: Approving a sample whose posting is no longer ranked shows the not-ranked result
    Given the Activation Gate has not passed
    And 2 samples have been approved
    And a sample Application for requisition "R-4205" at "Initech" with no override is awaiting review
    And the posting is now <status>
    When the Candidate approves the sample
    Then the sample is not submitted
    And the page shows the result C-AA-36 followed by C-SAMPLE-10
    And the approved sample count is still 2

    Examples:
      | status                                     |
      | skipped with skip reason "weak_core_match" |
      | evaluation_failed                          |
      | checking                                   |

  @sad @AA-3.2
  Scenario: Approving a sample that has an override recorded submits nothing
    Given the Activation Gate has not passed
    And 2 samples have been approved
    And a sample Application for requisition "R-4206" awaiting review has an override recorded
    And the posting is ranked
    When the Candidate approves the sample
    Then the sample is not submitted
    And the approved sample count is still 2

  @sad @AA-3.3
  Scenario: A sample whose posting stops being ranked during the attempt is not clicked
    Given the Activation Gate has not passed
    And 2 samples have been approved
    And the Candidate approved the sample Application for requisition "R-4207" with no override while its posting was ranked
    And the posting is re-decided as skipped with skip reason "weak_core_match" while the form is being filled
    When the pre-click check runs for the sample
    Then the submit button is not clicked
    And the sample is not submitted
    And the approved sample count is still 2

  @happy @AA-3.4
  Scenario: Preparing samples still picks ranked eligible postings only
    Given the Activation Gate has not passed
    And the visible Job Posting with requisition ID "R-4208" is ranked
    And the visible Job Posting with requisition ID "LO-17" is excluded with violated rules "industry" and has an Application with an override
    When the Candidate prepares sample Applications
    Then a sample is prepared for requisition "R-4208"
    And no sample is prepared for requisition "LO-17"

  # ════════════════════════════════════════════════════════════
  # AA-4. Consent and marking
  # ════════════════════════════════════════════════════════════

  # ── Dialog ──────────────────────────────────────────────────

  @happy @AA-4.1
  Scenario Outline: The override dialog names the reason and states automatic sending and its limit
    Given the visible Job Posting "Senior Frontend Engineer at Acme Payments" with requisition ID "R-4301" has <decision>
    When the Candidate presses "Prepare documents anyway"
    Then the dialog C-AA-3 opens
    And it shows C-AA-4 followed by the reason line "<reason line>"
    And it shows C-AA-5, stating the Application may be sent automatically under the daily cap
    And it shows C-AA-6, stating it won't be sent if the posting's decision changes
    And it offers Confirm (C-AA-7) and "Cancel"
    And no create request has been sent

    Examples:
      | decision                                                                                            | reason line                                                                            |
      | status "skipped" and skip reason "weak_core_match" with core Match 6 of 10 and minimum 70%           | Skipped: core Match 60% is below your 70%.                                             |
      | status "skipped", skip reason "uncovered_mandatory_prerequisite" and skip detail "Active security clearance" | Skipped: uncovered mandatory prerequisite "Active security clearance".          |
      | status "skipped" and skip reason "no_core_responsibilities"                                          | Skipped: no core responsibilities found in the posting, so the Match can't be checked. |
      | status "excluded" and violated rules "industry"                                                      | Excluded: violated industry rule.                                                       |

  @happy @AA-4.1
  Scenario: Cancel closes the dialog and sends nothing
    Given the visible Job Posting with requisition ID "R-4302" is skipped with skip reason "weak_core_match"
    And the Candidate has pressed "Prepare documents anyway"
    When the Candidate presses "Cancel"
    Then the dialog closes
    And no create request has been sent
    And no Application exists for requisition "R-4302"

  @happy @AA-4.2
  Scenario: Confirm sends the acknowledgement of the decision the dialog showed
    Given the visible Job Posting with requisition ID "R-4303" is skipped with skip reason "uncovered_mandatory_prerequisite" and skip detail "Active security clearance"
    And the Candidate has pressed "Prepare documents anyway"
    When the Candidate confirms the override dialog
    Then the create request carries the acknowledgement status "skipped", skip reason "uncovered_mandatory_prerequisite", skip detail "Active security clearance" and violated rules "none"

  @duplicate @AA-4.2
  Scenario: Confirm is disabled while the request is pending
    Given the visible Job Posting with requisition ID "R-4304" is skipped with skip reason "weak_core_match"
    And the Candidate has confirmed the override dialog and the request is pending
    Then the Confirm button reads C-AA-8 and ignores presses
    When the Candidate presses Confirm again
    Then exactly one create request has been sent
    And at most one Application exists for requisition "R-4304"

  @sad @AA-4.2
  Scenario: A network failure keeps the dialog open with a retry
    Given the visible Job Posting with requisition ID "R-4305" is skipped with skip reason "weak_core_match"
    And the create request will fail with a network error
    When the Candidate confirms the override dialog
    Then the dialog stays open with an inline error built from C-ERR-2 and C-AA-13
    And no Application exists for requisition "R-4305"

  # ── API exposure ────────────────────────────────────────────

  @happy @AA-4.3
  Scenario: The Application and its submission expose the override
    Given an Application for requisition "LO-18" has an override made at "2026-10-29T10:00:00+01:00" storing status "excluded", skip reason "violated_rule", skip detail "industry" and violated rules "industry"
    And the posting is still visible and excluded with violated rules "industry"
    When the Application summary and its submission are read
    Then each carries an override with time "2026-10-29T10:00:00+01:00", status "excluded", skip reason "violated_rule", skip detail "industry", violated rules "industry", applies true and notAppliesReason null

  @happy @AA-4.3 @AA-4.7
  Scenario: An Application with no override exposes a null override
    Given an Application for requisition "L-77" has no override
    When the Application summary and its submission are read
    Then each carries a null override

  # r2 (N2, TM-F-03)
  @sad @AA-4.3 @AA-1.4
  Scenario: A stored decision that is not overridable never applies
    Given an Application for requisition "R-4315" has an override recorded
    And the posting is visible and excluded with violated rules "location"
    When a stored decision with status "excluded", skip reason "violated_rule", skip detail "location" and violated rules "location" is written for that Application directly in the database
    Then the database refuses the write
    And an override computed from that stored decision and the posting's current decision has applies false and notAppliesReason "decision_changed"

  # ── Badge and detail line ───────────────────────────────────

  @happy @AA-4.4
  Scenario Outline: Every list that shows Applications marks an override
    Given an Application for requisition "R-4306" at "Acme Payments" has an override recorded
    And it is <state>
    When the Candidate opens <list>
    Then the row for requisition "R-4306" shows the "Override" badge (C-AA-15) after its status badge

    Examples:
      | state                                                        | list                  |
      | queued for automatic submission                              | Applications          |
      | a Confirmed Submission                                       | Applications          |
      | a Blocked Application with the reason "Missing Approved Answer" | Blocked Applications |
      | an Uncertain Submission                                      | Uncertain Submissions |

  @happy @AA-4.4
  Scenario: The Application detail names the overridden reason and the date chosen
    Given an Application for requisition "R-4307" has an override made at "2026-10-29T10:00:00+01:00" storing skip reason "uncovered_mandatory_prerequisite" and skip detail "Active security clearance"
    When the Candidate opens the Application detail
    Then the header shows the "Override" badge (C-AA-15)
    And the Override fact C-AA-16 shows C-AA-17 naming C-AA-19 with "Active security clearance" and the date "29 Oct 2026"

  @happy @AA-4.4
  Scenario: The badge stays on the list row when the override no longer applies
    Given an Application for requisition "R-4308" has an override storing skip reason "weak_core_match" that no longer applies
    When the Candidate opens Applications
    Then the row for requisition "R-4308" shows the "Override" badge (C-AA-15)

  @sad @AA-4.5
  Scenario Outline: The detail page says when an override no longer applies
    Given an Application for requisition "R-4309" has submission state <submission state>
    And its detailed records exist
    And it has an override storing skip reason "weak_core_match"
    And the posting is now <current decision>
    When the Candidate opens the Application detail
    Then the override's applies value is false and its notAppliesReason is <reason>
    And the alert C-AA-20 is shown
    # r2 (F-QG-3): the body is chosen by notAppliesReason; C-AA-38 (hidden) does not offer to decide again.
    And its body is <body>
    And its link C-AA-22 opens the posting detail for requisition "R-4309"

    Examples:
      | submission state | current decision                                | reason             | body    |
      | none             | visible and excluded with violated rules "location" | "decision_changed" | C-AA-21 |
      | none             | visible and skipped with skip reason "no_core_responsibilities" | "decision_changed" | C-AA-21 |
      | none             | visible and checking                            | "decision_changed" | C-AA-21 |
      | none             | visible and evaluation_failed                   | "decision_changed" | C-AA-21 |
      | none             | hidden and skipped with skip reason "weak_core_match" | "hidden"     | C-AA-38 |
      | queued           | visible and excluded with violated rules "location" | "decision_changed" | C-AA-21 |
      | queued           | visible and checking                            | "decision_changed" | C-AA-21 |
      | queued           | hidden and skipped with skip reason "weak_core_match" | "hidden"     | C-AA-38 |

  @happy @AA-4.5
  Scenario: The detail page shows no alert while the override applies
    Given an Application for requisition "R-4310" is in documents ready, not queued
    And it has an override storing skip reason "weak_core_match"
    And the posting is still visible and skipped with skip reason "weak_core_match"
    When the Candidate opens the Application detail
    Then the alert C-AA-20 is not shown

  @happy @AA-4.3 @AA-4.5 @AA-2.3
  Scenario Outline: An override on a visible ranked posting applies and shows no alert
    Given an Application for requisition "R-4313" has submission state <submission state>
    And its detailed records exist
    And it has an override storing skip reason "weak_core_match"
    And the posting is now visible and ranked
    When the Candidate opens the Application detail
    Then the override's applies value is true and its notAppliesReason is null
    And the alert C-AA-20 is not shown
    And the header shows the "Override" badge (C-AA-15) and the Override fact C-AA-16

    Examples:
      | submission state |
      | none             |
      | queued           |

  @sad @AA-4.5
  Scenario Outline: No alert past the queue even when the override no longer applies
    Given an Application for requisition "R-4314" is <state>
    And its detailed records exist
    And it has an override storing skip reason "weak_core_match"
    And the posting is now visible and excluded with violated rules "location"
    When the Candidate opens the Application detail
    Then the override's applies value is false
    And the alert C-AA-20 is not shown
    And the header shows the "Override" badge (C-AA-15) and the Override fact C-AA-16

    Examples:
      | state                                  |
      | a Confirmed Submission                 |
      | an Uncertain Submission                |
      | a Blocked Application                  |
      | a Manual Application                   |
      | declined at same-company review        |

  @happy @AA-4.7
  Scenario: An Application with no override shows no badge, no line and no alert
    Given an Application for requisition "L-78" has no override
    When the Candidate opens the Application detail
    Then no "Override" badge is shown
    And no Override fact is shown
    And the alert C-AA-20 is not shown

  @happy @AA-4.4 @AA-7.1
  Scenario: A minimal record view shows no override marks
    Given the Application for requisition "R-4311" had an override and its detailed records were deleted
    When the Candidate opens the Application detail
    Then the minimal record view shows no "Override" badge and no Override fact

  # ── Emails ──────────────────────────────────────────────────

  @happy @AA-4.6
  Scenario Outline: Confirmed and Blocked emails for an override Application carry the Override fact line
    Given the Candidate's notification address is "ada.okafor@gmail.com"
    And the Application for requisition "R-4312" at "Acme Payments" has an override storing <stored decision>
    When the Application becomes <state>
    Then the <email> email carries the fact line C-AA-32 with the reason "<reason>"
    And the line appears in both the HTML part and the text part

    Examples:
      | stored decision                                                                                  | state                                                          | email     | reason                             |
      | skip reason "weak_core_match"                                                                     | a Confirmed Submission                                         | Confirmed | weak core Match                    |
      | skip reason "no_core_responsibilities"                                                            | a Confirmed Submission                                         | Confirmed | no core responsibilities found     |
      | skip reason "uncovered_mandatory_prerequisite" and skip detail "Active security clearance"        | a Confirmed Submission                                         | Confirmed | C-AA-19 with "Active security clearance" |
      | status "excluded" and violated rules "industry"                                                   | a Blocked Application with the reason "Missing Approved Answer" | Blocked   | violated industry rule             |

  @happy @AA-4.6
  Scenario: The daily summary marks override Applications in every section that lists them
    Given the Candidate's notification address is "ada.okafor@gmail.com"
    And on WAT day "2026-10-29" these Applications with an override were recorded:
      | section               | line                                   |
      | Submitted             | Senior Frontend Engineer at Acme Payments |
      | Uncertain Submissions | Frontend Engineer at Lucky Odds Ltd     |
      | Failures              | Frontend Lead at Initech                |
    And the posting "Mobile Engineer at Globex" is listed under Skipped and has an override Application
    When that day's discovery and submissions finish
    Then the daily summary for "2026-10-29" appends the marker C-AA-34 to each of those 4 lines
    And the marker appears in both the HTML part and the text part

  @sad @AA-4.6 @AA-2.4
  Scenario: The daily summary lists a dropped override with the no-longer-matches reason
    Given the Candidate's notification address is "ada.okafor@gmail.com"
    And on WAT day "2026-10-29" the queued override "Frontend Engineer at Lucky Odds Ltd" was dropped at a check because its decision changed
    When that day's discovery and submissions finish
    Then the daily summary for "2026-10-29" lists "Frontend Engineer at Lucky Odds Ltd" under "Skipped" with the reason C-AA-35
    And that line does not say "posting closed"

  @happy @AA-4.6 @AA-4.7
  Scenario Outline: Emails that mention no specific Application are unchanged
    Given an Application with an override exists
    When the <email> is sent
    Then it contains no Override marker

    Examples:
      | email                          |
      | cost-pause email               |
      | access-request email           |
      | access-request cap email       |

  @happy @AA-4.7
  Scenario: Emails for an Application with no override carry no Override marker
    Given the Candidate's notification address is "ada.okafor@gmail.com"
    And the Application for requisition "L-79" at "Globex" has no override
    When the Application becomes a Confirmed Submission and that day's daily summary is sent
    Then neither the Confirmed email nor the daily summary contains C-AA-32 or C-AA-34 for requisition "L-79"

  # ════════════════════════════════════════════════════════════
  # AA-5. Remove from queue
  # ════════════════════════════════════════════════════════════

  @happy @AA-5.1
  Scenario Outline: "Remove from queue" is offered for every queued Application, override or not
    Given the Application for requisition "R-4401" has submission state "queued" shown as "<badge>"
    And it <override>
    And its detailed records exist
    When the Candidate opens the Application detail
    Then the action C-AA-23 ("Remove from queue") is offered

    Examples:
      | badge                   | override                  |
      | Queued                  | has no override           |
      | Queued                  | has an override recorded  |
      | Queued for tomorrow     | has no override           |
      | Queued again            | has no override           |
      | Queued until you resume | has no override           |

  @sad @AA-5.1
  Scenario Outline: "Remove from queue" is not offered outside the queued state
    Given the Application for requisition "R-4402" is <state>
    When the Candidate opens the Application detail
    Then "Remove from queue" is not offered

    Examples:
      | state                                              |
      | in documents ready, not queued                     |
      | being submitted                                    |
      | a Confirmed Submission                             |
      | an Uncertain Submission                            |
      | a Blocked Application                              |
      | a Manual Application                               |
      | queued with its detailed records deleted           |

  @happy @AA-5.2
  Scenario: Removing returns the Application to documents ready and keeps everything
    Given the Activation Gate has passed
    And the Application for requisition "R-4403" is queued for WAT day "2026-10-29" with attempt number 0
    And it has an override storing skip reason "weak_core_match", a tailored resume, a cover letter and 6 stored form answers
    When the Candidate presses "Remove from queue" and confirms the dialog C-AA-25
    Then the toast C-AA-29 is shown
    And the Application has application state "documents_ready" and no submission state
    And its queued day is cleared
    And its tailored resume, cover letter, 6 form answers and override record are kept
    And its attempt number is still 0
    And a removal submission event is logged for it

  @happy @AA-5.2
  Scenario: A removed Application is never submitted and uses no cap slot
    Given the Activation Gate has passed
    And automatic submission is enabled
    And today in WAT is "2026-10-29"
    And today's automatic submission count is 2
    And the Candidate removed the Application for requisition "R-4404" from the queue
    When the submission job runs
    Then no submission attempt starts for requisition "R-4404"
    And today's automatic submission count is still 2

  @happy @AA-5.2
  Scenario: The daily summary does not list a removed Application as skipped or dropped
    Given the Candidate's notification address is "ada.okafor@gmail.com"
    And on WAT day "2026-10-29" the Candidate removed "Frontend Lead at Initech" from the queue
    When that day's discovery and submissions finish
    Then the daily summary for "2026-10-29" does not list "Frontend Lead at Initech" under "Skipped"
    And it does not list "Frontend Lead at Initech" as dropped

  @happy @AA-5.2
  Scenario: Cancelling the remove dialog leaves the Application queued
    Given the Application for requisition "R-4405" is queued
    And the Candidate has pressed "Remove from queue"
    When the Candidate presses "Cancel"
    Then the Application for requisition "R-4405" is still queued

  @concurrent @AA-5.3
  Scenario Outline: Removing after the claim got there first is refused and changes nothing
    Given the Application for requisition "R-4406" was queued
    And the submission job has moved it to "<state>"
    When a Remove from queue request for that Application arrives
    Then the request is refused with 409 application_state_conflict
    And the Application is still in "<state>"
    And the page shows the toast C-AA-30 and the current status

    Examples:
      | state          |
      | submit_claimed |
      | submitting     |

  @concurrent @AA-5.3
  Scenario: Remove and claim racing on the same Application never both succeed
    Given the Application for requisition "R-4407" is queued
    When a Remove from queue request and the submission claim for it arrive at the same time
    Then exactly one of them succeeds
    And if the removal succeeded, no submission attempt starts for requisition "R-4407"
    And if the claim succeeded, the removal is refused with 409 application_state_conflict

  @sad @AA-5.3
  Scenario Outline: Removing an Application in any other state is refused
    Given the Application for requisition "R-4408" is <state>
    When a Remove from queue request for that Application arrives
    Then the request is refused with 409 application_state_conflict
    And the Application is unchanged

    Examples:
      | state                     |
      | a Confirmed Submission    |
      | an Uncertain Submission   |
      | a Blocked Application     |
      | a Manual Application      |
      | not submitted             |
      | declined                  |

  @duplicate @AA-5.3
  Scenario: A second removal after a successful one answers with the current state
    Given the Candidate removed the Application for requisition "R-4409" from the queue
    When a second Remove from queue request for that Application arrives from another tab
    Then the request succeeds with 200 and the current state documents ready, not queued
    And only one removal submission event is logged

  @happy @AA-5.4
  Scenario Outline: Remove from queue works while automation is paused
    Given the Application for requisition "R-4410" is queued and shown as "Queued until you resume"
    And the <pause> is on
    When the Candidate presses "Remove from queue" and confirms the dialog C-AA-25
    Then the Application has application state "documents_ready" and no submission state
    And the <pause> is still on

    Examples:
      | pause        |
      | global pause |
      | cost pause   |

  @happy @AA-5.5
  Scenario: A removed Application can be queued again only through an existing queue path
    Given the Candidate removed the Application for requisition "R-4411" from the queue
    When the Candidate opens the Application detail
    Then no web control queues the Application
    When a queue request for that Application arrives through the existing queue path
    Then the Application is queued for automatic submission

  @sad @AA-5.5
  Scenario: A removed Uncertain fresh attempt keeps its one fresh attempt as its only one
    Given the Application for requisition "R-3003" was an Uncertain Submission with attempt number 1
    And the Candidate marked it "not submitted", so it is queued shown as "Queued again"
    And the Candidate removed it from the queue
    And a queue request for that Application arrived through the existing queue path
    When the fresh attempt runs and again ends without confirmation evidence
    Then the Application has attempt number 2
    And marking it "not submitted" again makes it final "Not submitted" with no further attempt

  @permission @AA-5.3
  Scenario: An unauthenticated request cannot remove an Application from the queue
    Given the Application for requisition "R-4412" is queued
    When an unauthenticated Remove from queue request for that Application arrives
    Then the request is refused with 401
    And the Application is still queued

  # ════════════════════════════════════════════════════════════
  # AA-6. Posting that already has an Application
  # ════════════════════════════════════════════════════════════

  @happy @AA-6.1
  Scenario Outline: "Prepare documents anyway" marks an existing unsent Application as an override
    Given the visible Job Posting with requisition ID "R-4501" is skipped with skip reason "weak_core_match"
    And an Application for requisition "R-4501" exists that is <existing>
    And it is not a sample and its detailed records exist
    When the Candidate presses "Prepare documents anyway" and confirms the override dialog
    Then still exactly one Application exists for requisition "R-4501"
    And it has an override storing status "skipped" and skip reason "weak_core_match"
    And its documents and submission state are unchanged

    Examples:
      | existing                                                         |
      | in documents ready, not queued, created while the posting was ranked |
      | queued, created while the posting was ranked                     |
      | in documents ready, not queued, with a legacy override           |
      | in documents ready, not queued, with an override that no longer applies |
      | queued for tomorrow with an override that no longer applies      |

  @happy @AA-6.1 @AA-2.3
  Scenario: A queued Application marked by "anyway" is then sent while its decision matches
    Given the Activation Gate has passed
    And automatic submission is enabled
    And the Application for requisition "R-4502" was created while its posting was ranked and is queued
    And the posting is now visible and skipped with skip reason "weak_core_match"
    And the Candidate pressed "Prepare documents anyway" and confirmed the override dialog before the next check
    When the submission job runs
    Then the form for requisition "R-4502" is submitted

  @sad @AA-6.3
  Scenario Outline: An existing Application past the queue blocks the override
    Given the visible Job Posting with requisition ID "R-4503" is skipped with skip reason "weak_core_match"
    And the Application for requisition "R-4503" is <state>
    When the Candidate opens the posting detail
    Then the posting detail does not offer "Prepare documents anyway"
    When a create request for requisition "R-4503" arrives with the acknowledgement status "skipped", skip reason "weak_core_match", skip detail "none" and violated rules "none"
    Then the request is refused with 409 and the message C-AA-11
    And the Application for requisition "R-4503" is unchanged

    Examples:
      | state                                      |
      | claimed for submission                     |
      | being submitted                            |
      | a Confirmed Submission                     |
      | an Uncertain Submission                    |
      | a Blocked Application                      |
      | a Manual Application                       |
      | not submitted                              |
      | declined at same-company review            |
      | an Activation Gate sample awaiting review  |
      | a minimal record with detailed records deleted |

  @happy @AA-6.4
  Scenario: A ranked posting with an existing Application offers no "anyway" action
    Given the visible Job Posting with requisition ID "R-4504" is ranked
    And an Application for requisition "R-4504" exists in documents ready, not queued
    When the Candidate opens the posting detail
    Then the posting detail does not offer "Prepare documents anyway"
    And it does not offer "Prepare documents"

  @duplicate @AA-6.1
  Scenario: Pressing "anyway" twice on the same decision keeps one Application and one override
    Given the visible Job Posting with requisition ID "R-4505" is skipped with skip reason "weak_core_match"
    And the Candidate pressed "Prepare documents anyway" and confirmed the override dialog
    When a second create request for requisition "R-4505" arrives with the same acknowledgement
    Then exactly one Application exists for requisition "R-4505"
    And it has one override storing skip reason "weak_core_match"

  # ════════════════════════════════════════════════════════════
  # AA-7. Follow-ups from the #55 reviews
  # ════════════════════════════════════════════════════════════

  @happy @AA-7.1
  Scenario Outline: Deleting detailed records clears every override field
    Given the Application for requisition "R-4601" has an override storing status "skipped", skip reason "weak_core_match", skip detail "none" and violated rules "none"
    When its detailed records are deleted <how>
    Then the minimal requisition record for "R-4601" has no override time, status, skip reason, skip detail or violated rules

    Examples:
      | how                                          |
      | by the Candidate                             |
      | by automatic expiry 12 months after creation |

  @sad @AA-7.2
  Scenario: A hidden posting refusal shows the hidden-posting message, not the generic toast
    Given the visible Job Posting with requisition ID "LU-63" is skipped with skip reason "weak_core_match"
    And the Candidate has pressed "Prepare documents anyway"
    And the posting becomes hidden for the Candidate in another tab
    When the Candidate confirms the override dialog
    Then the posting detail shows "This Job Posting is hidden from your board. Eve won't start a new Application or sample from it. Reload the page to see why."
    And the toast "Couldn't prepare the Application. Nothing changed. Try again." is not shown

  @sad @AA-7.2
  Scenario Outline: Every refusal of "anyway" shows its own message instead of the generic toast
    Given the Candidate has confirmed the override dialog for requisition "R-4602"
    When the create request is refused with <refusal>
    Then the posting detail shows <message>
    And the posting's decision is reloaded
    And the toast "Couldn't prepare the Application. Nothing changed. Try again." is not shown

    Examples:
      | refusal                         | message                                                                                                |
      | the decision changed            | C-AA-9                                                                                                 |
      | the rule can't be overridden    | C-AA-10                                                                                                |
      | the existing Application state  | C-AA-11                                                                                                |
      | the acknowledgement missing     | C-AA-12                                                                                                |
      | application_not_eligible        | "This Job Posting is still being checked or couldn't be checked, so it can't become an Application yet." |

  @contract @AA-7.3
  Scenario: The contract lists every create refusal and every drop reason
    When the API contract for creating an Application is read
    Then it lists a refusal for checking, waiting_to_be_checked, not_checked, evaluation_failed, hidden, not overridable, decision changed, acknowledgement missing and existing-Application state
    And it lists every reason a queued Application is dropped at a check, including a posting being re-checked at claim time

  @contract @AA-7.4
  Scenario Outline: The mock create handler decides from the posting and the acknowledgement
    Given the mock posting for requisition "R-4603" is <posting>
    When the mock receives a create request <ack>
    Then it answers <answer>

    Examples:
      | posting                                         | ack                                       | answer                                    |
      | ranked                                          | with no acknowledgement                   | a created Application with a null override |
      | skipped with skip reason "weak_core_match"      | with a matching acknowledgement           | a created Application with an override    |
      | skipped with skip reason "weak_core_match"      | with no acknowledgement                   | 409 with the message C-AA-12              |
      | skipped with skip reason "weak_core_match"      | with an acknowledgement for "no_core_responsibilities" | 409 with the message C-AA-9   |
      | excluded with violated rules "location"         | with a matching acknowledgement           | 409 with the message C-AA-10              |
      | hidden                                          | with a matching acknowledgement           | 409 posting_hidden                        |

  @concurrent @AA-7.5 @AA-2.1 @AA-2.2
  Scenario Outline: A create racing a Job criteria save stores the decision of whichever committed first
    Given the visible Job Posting with requisition ID "R-4604" is skipped with skip reason "uncovered_mandatory_prerequisite" and skip detail "Active security clearance"
    And a Job criteria save that re-decides the posting as skipped with skip reason "weak_core_match" runs at the same time as a create request with the acknowledgement for "uncovered_mandatory_prerequisite"
    When <winner> takes the Job criteria lock first
    Then <outcome>

    Examples:
      | winner         | outcome                                                                                                     |
      | the create     | the Application has an override storing skip reason "uncovered_mandatory_prerequisite", and the posting is then skipped with "weak_core_match" |
      | the save       | the create is refused with 409 and the message C-AA-9, and no Application exists for requisition "R-4604"   |

  @manual @AA-7.6
  Scenario: The release notes describe rollback and rolling-deploy behaviour
    When the release notes for this change are read
    Then they state that an older image ignores the new override fields and drops every queued override to not_submitted
    And they state that the migration's down step removes the stored decisions
    And they state that overrides made before this change never apply

  # ── Permission ──────────────────────────────────────────────

  @permission @AA-2.1
  Scenario: An unauthenticated create with an acknowledgement is refused
    Given the visible Job Posting with requisition ID "R-4701" is skipped with skip reason "weak_core_match"
    When an unauthenticated create request for requisition "R-4701" arrives with a matching acknowledgement
    Then the request is refused with 401
    And no Application exists for requisition "R-4701"

  @permission @AA-5.3
  Scenario: Another Candidate cannot remove this Candidate's Application from the queue
    Given the Application for requisition "R-4702" belongs to Ada and is queued
    When Kofi, signed in, sends a Remove from queue request for that Application
    Then the request is refused with 404
    And the Application is still queued

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   99  (98 automated, 1 @manual; 2 @contract are repository checks)
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state (n/a: no list is new), concurrent
# Gaps:              None for AA-1.1 to AA-7.6 (AA-4.3/AA-4.5 per PRD Revisions r1 and r2).
# ─────────────────────────────────────────────────────────────────────
