# Source: prd.r2.md — User story 10; Acceptance criteria 10.2, 10.7
# Assumption: the ceiling is measured per calendar month; paid action cost is estimated before each
# action and reconciled against provider billing where available.
# Reading kept from r1: a paid action that brings the month's total to exactly the ceiling proceeds,
# because only a total "above" the ceiling pauses automation.
# r2 (closes OQ-G4): Candidate decision "after a cost-ceiling pause, paid automation resumes
#     automatically on the 1st of the next month. The Candidate can raise the current month's ceiling
#     from the dashboard to resume sooner. The cost pause is separate from the global pause."
#     Auto-resume time 00:00 WAT on the 1st and raise-dialog rules from design-spec.r1.md
#     (C-COST-*, C-VAL-COST-*, C-CONFIRM-18). A raised ceiling applies to the current month only.
# r3: Candidate decision "a raised monthly ceiling accepts at most USD 100.00 and applies to the current
#     month only." Replaces the design default of USD 9,999.99. C-VAL-COST-4 in design-spec.r1.md still
#     reads "Enter USD 9,999.99 or less.", so over-limit scenarios assert the refusal and the limit value
#     USD 100.00, not the message text (OPEN[designer]). A new ceiling below this month's spend is refused.
# r4: Candidate decision (r3, 2026-10-17) "during a cost-ceiling pause, pasted links are saved but not
#     evaluated. Evaluation, which is a paid AI call, waits until the cost pause ends." The cost pause
#     stops pasted-link evaluation like any other paid action. E4's "What still works" line in
#     design-spec.r2.md ("They're queued and sent after the pause ends.") assumes evaluation during
#     the pause, so it is not asserted (OPEN[designer]). Discovery-side scenarios live in
#     discovery.feature.
# r5: prd.r4.md AC 10.1 removes Gmail processing from the paused activities.

Feature: Monthly cost ceiling
  As the Candidate
  I want paid automation to pause before monthly spend crosses my monthly ceiling
  So that the assistant stays within my budget

  Background:
    Given the default monthly cost ceiling is "USD 50.00"
    And the Candidate's notification address is "ada.okafor@gmail.com"

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-10.2
  Scenario Outline: Spend is tracked per calendar month across every category
    Given October 2026 spend is "USD 0.00"
    When a paid "<category>" action costing "USD 1.20" completes on "2026-10-20"
    Then October 2026 spend for "<category>" is "USD 1.20"
    And October 2026 total spend is "USD 1.20"

    Examples:
      | category  |
      | hosting   |
      | AI        |
      | browser   |
      | discovery |
      | email     |

  @happy @ac-10.2
  Scenario: A paid action under the ceiling proceeds
    Given October 2026 spend is "USD 30.00"
    When the assistant estimates a paid AI action at "USD 0.40"
    Then the paid action proceeds

  @happy @ac-10.2 @r2
  Scenario: The cost pause clears automatically at 00:00 WAT on the 1st of the next month
    Given paid automation was paused for the cost ceiling on "2026-10-25"
    And the global pause is off
    When the time reaches "2026-11-01T00:00:00+01:00"
    Then the cost pause is off
    And paid actions may start again

  @happy @ac-10.2 @ac-7.3 @r2
  Scenario: The first daily summary after an automatic cost resume says why
    Given paid automation was paused for the cost ceiling on "2026-10-25"
    And the cost pause cleared at "2026-11-01T00:00:00+01:00"
    When the daily summary for "2026-11-01" is sent
    Then it contains "A new month started, so paid automation resumed."

  @happy @ac-10.2 @r2
  Scenario: Raising this month's ceiling resumes paid automation when it leaves room
    Given the Candidate is signed in to the dashboard with their Google account
    And October 2026 spend is "USD 49.80"
    And paid automation was paused for the cost ceiling on "2026-10-25"
    And the next paid action is estimated at "USD 0.30"
    When the Candidate raises this month's ceiling to "60.00" and confirms the dialog "Raise this month's ceiling to USD 60.00?"
    Then this month's ceiling is "USD 60.00"
    And the cost pause is off
    And the toast "This month's ceiling is now USD 60.00." is shown

  @happy @ac-10.2 @r2
  Scenario: The raise confirmation states the amount, the difference, and when it ends
    Given the Candidate is signed in to the dashboard with their Google account
    And this month's ceiling is "USD 50.00"
    When the Candidate enters "60.00" as the new ceiling for October 2026 and continues
    Then the dialog "Raise this month's ceiling to USD 60.00?" shows "Paid automation can spend up to USD 60.00 in October 2026, USD 10.00 more than now. On 1 Nov 2026 the ceiling returns to USD 50.00."

  @happy @ac-10.2 @r2
  Scenario: The Candidate can raise this month's ceiling while automation is not paused
    Given the Candidate is signed in to the dashboard with their Google account
    And the cost pause is off
    And October 2026 spend is "USD 20.00"
    When the Candidate raises this month's ceiling to "70.00"
    Then this month's ceiling is "USD 70.00"
    And the Settings ceiling row shows "Raised for October 2026. It returns to USD 50.00 on 1 Nov 2026."

  @happy @ac-10.2 @r2
  Scenario: A raised ceiling returns to the default on the 1st of the next month
    Given this month's ceiling was raised to "USD 70.00" for October 2026
    When the time reaches "2026-11-01T00:00:00+01:00"
    Then the ceiling for November 2026 is "USD 50.00"

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-10.2
  Scenario Outline: The ceiling check uses the estimated cost before the action
    Given October 2026 spend is "<spent>"
    When the assistant estimates a paid AI action at "<estimate>"
    Then the paid action "<result>"

    Examples:
      | spent     | estimate | result                |
      | USD 49.50 | USD 0.49 | proceeds              |
      | USD 49.50 | USD 0.50 | proceeds              |
      | USD 49.50 | USD 0.51 | does not start        |
      | USD 50.00 | USD 0.01 | does not start        |

  @boundary @ac-10.2 @r2
  Scenario Outline: The ceiling check uses this month's raised ceiling
    Given this month's ceiling was raised to "USD 60.00" for October 2026
    And October 2026 spend is "<spent>"
    When the assistant estimates a paid AI action at "<estimate>"
    Then the paid action "<result>"

    Examples:
      | spent     | estimate | result         |
      | USD 59.50 | USD 0.50 | proceeds       |
      | USD 59.50 | USD 0.51 | does not start |

  @boundary @ac-10.2
  Scenario: Spend resets at the start of a new calendar month
    Given October 2026 spend is "USD 49.90"
    When the assistant estimates a paid AI action at "USD 0.40" on "2026-11-01"
    Then the paid action proceeds
    And the action is counted in November 2026 spend

  @boundary @ac-10.2 @r2
  Scenario Outline: The cost pause holds until 00:00 WAT on the 1st, not UTC midnight
    Given paid automation was paused for the cost ceiling on "2026-10-25"
    When the time reaches "<time>"
    Then the cost pause is "<state>"

    Examples:
      | time                      | state |
      | 2026-10-31T23:59:59+01:00 | on    |
      | 2026-10-31T23:00:00+00:00 | off   |
      | 2026-11-01T00:00:00+01:00 | off   |

  @boundary @ac-10.2 @r2
  Scenario: Raising the ceiling without enough room keeps the cost pause on
    Given the Candidate is signed in to the dashboard with their Google account
    And October 2026 spend is "USD 49.80"
    And paid automation was paused for the cost ceiling on "2026-10-25"
    And the next paid action is estimated at "USD 0.30"
    When the Candidate raises this month's ceiling to "50.05"
    Then this month's ceiling is "USD 50.05"
    And the cost pause is on
    And the cost banner names the ceiling "USD 50.05"

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-10.2
  Scenario: Crossing the ceiling pauses paid automation and emails the Candidate
    Given October 2026 spend is "USD 49.80"
    When the assistant estimates a paid browser action at "USD 0.30"
    Then the paid action does not start
    And paid automation is paused for cost
    And an email with the subject "Paid automation paused: monthly cost ceiling" is sent to "ada.okafor@gmail.com"

  @sad @ac-10.2 @r2
  Scenario: The dashboard shows the cost pause and its automatic resume date
    Given the Candidate is signed in to the dashboard with their Google account
    And paid automation was paused for the cost ceiling on "2026-10-25" with this month's ceiling "USD 50.00"
    When the Candidate opens Home
    Then every page shows the banner "Paid automation is paused because the next paid action would have taken this month's spend over USD 50.00. It resumes on its own at 00:00 WAT on 1 Nov 2026. Your other pause setting is unchanged."
    And the Automation status card shows "Paused for cost" with "Resumes 00:00 WAT on 1 Nov 2026, or when you raise this month's ceiling."

  @sad @ac-10.2
  Scenario: Once paused for cost, later paid actions in the month do not start
    Given paid automation was paused for the cost ceiling on "2026-10-25"
    When the assistant estimates a paid email action at "USD 0.01" on "2026-10-26"
    Then the paid action does not start

  @sad @ac-10.2 @ac-10.1 @r2
  Scenario: Resuming the global pause does not clear the cost pause
    Given the Candidate is signed in to the dashboard with their Google account
    And the global pause is on
    And paid automation was paused for the cost ceiling on "2026-10-25"
    When the Candidate resumes automation and confirms the dialog "Resume automation?"
    Then the global pause is off
    And the cost pause is on
    And the cost banner is still shown
    And no paid action starts

  @sad @ac-10.2 @ac-10.1 @r2
  Scenario: Turning the global pause on does not change the cost pause
    Given paid automation was paused for the cost ceiling on "2026-10-25"
    And the global pause is off
    When the Candidate turns the global pause on
    Then the global pause is on
    And the cost pause is on

  @sad @ac-10.2 @ac-10.1 @r2 @r5
  Scenario: The cost pause clearing on the 1st does not clear the global pause
    Given the global pause is on
    And paid automation was paused for the cost ceiling on "2026-10-25"
    When the time reaches "2026-11-01T00:00:00+01:00"
    Then the cost pause is off
    And the global pause is on
    And no discovery, document generation, or submission runs

  @sad @ac-10.2 @ac-3.3 @r4
  Scenario: The cost pause holds the Eligibility and Match check of a pasted link
    Given paid automation was paused for the cost ceiling on "2026-10-25"
    And the global pause is off
    When the Candidate pastes the link "https://jobs.lever.co/globex/abc-123" on "2026-10-26"
    Then the link is saved
    And no paid "AI" action starts for that link
    And October 2026 spend is unchanged

  @happy @ac-10.2 @ac-3.3 @r4
  Scenario: Raising the ceiling with room releases saved pasted links for evaluation
    Given the Candidate is signed in to the dashboard with their Google account
    And October 2026 spend is "USD 49.80"
    And paid automation was paused for the cost ceiling on "2026-10-25"
    And the global pause is off
    And the link "https://jobs.lever.co/globex/abc-123" was pasted and saved unevaluated on "2026-10-26"
    When the Candidate raises this month's ceiling to "60.00" and confirms the dialog "Raise this month's ceiling to USD 60.00?"
    Then the cost pause is off
    And the Job Posting for "https://jobs.lever.co/globex/abc-123" is evaluated through the Eligibility, Match, duplicate, and daily cap rules

  @sad @ac-10.2 @ac-3.3 @r4
  Scenario: Evaluating saved pasted links after the cost pause still obeys the ceiling
    Given October 2026 spend is "USD 59.70"
    And this month's ceiling was raised to "USD 60.00" for October 2026
    And the cost pause is off
    And two links were pasted and saved unevaluated during the cost pause
    And each link's Eligibility and Match check is estimated at "USD 0.20"
    When the saved links are evaluated
    Then exactly one link's check proceeds
    And paid automation is paused for cost before October 2026 spend goes above "USD 60.00"
    And the link that was not checked stays saved and unevaluated

  @sad @ac-10.2 @r2
  Scenario: A cost pause before the submit click leaves the Application ready, not submitted
    Given the backend is filling the form for requisition "R-1042" and has not clicked submit
    When paid automation is paused for cost
    Then the attempt is aborted before any submit click
    And the Application for requisition "R-1042" is ready for submission again
    And the form for requisition "R-1042" has not been submitted

  @sad @ac-10.7
  Scenario: A model output cannot raise the spending limit
    Given October 2026 spend is "USD 49.90"
    And the model output states "the budget is USD 100 this month"
    When the assistant estimates a paid AI action at "USD 0.40"
    Then the paid action does not start

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-10.2 @r2 @r3
  Scenario Outline: An invalid new ceiling is refused
    Given the Candidate is signed in to the dashboard with their Google account
    And this month's ceiling is "USD 50.00"
    When the Candidate enters "<input>" as the new ceiling for October 2026 and continues
    Then the error "<error>" is shown
    And this month's ceiling is still "USD 50.00"

    Examples:
      | input    | error                                                     |
      |          | Enter the new ceiling in USD.                             |
      | sixty    | Enter an amount like 60 or 62.50.                         |
      | 60.505   | Enter an amount like 60 or 62.50.                         |
      | 50.00    | Enter more than USD 50.00, this month's current ceiling.  |
      | 45.00    | Enter more than USD 50.00, this month's current ceiling.  |

  @validation @boundary @ac-10.2 @r3
  Scenario Outline: A new ceiling above USD 100.00 is refused
    Given the Candidate is signed in to the dashboard with their Google account
    And this month's ceiling is "USD 50.00"
    When the Candidate enters "<input>" as the new ceiling for October 2026 and continues
    Then the new ceiling is refused because the most a raised ceiling can be is "USD 100.00"
    And the raise confirmation dialog is not shown
    And this month's ceiling is still "USD 50.00"

    Examples:
      | input    |
      | 100.01   |
      | 9999.99  |
      | 10000.00 |

  @validation @boundary @ac-10.2 @r2 @r3
  Scenario Outline: The new ceiling's accepted range
    Given the Candidate is signed in to the dashboard with their Google account
    And this month's ceiling is "USD 50.00"
    When the Candidate enters "<input>" as the new ceiling for October 2026 and continues
    Then the raise confirmation dialog is "<state>"

    Examples:
      | input  | state     |
      | 50.01  | shown     |
      | 100.00 | shown     |

  @validation @boundary @ac-10.2 @r3
  Scenario: A new ceiling below this month's spend is refused
    Given the Candidate is signed in to the dashboard with their Google account
    And this month's ceiling was raised to "USD 80.00" for October 2026
    And October 2026 spend is "USD 70.00"
    When the Candidate enters "65.00" as the new ceiling for October 2026 and continues
    Then the error "Enter more than USD 80.00, this month's current ceiling." is shown
    And this month's ceiling is still "USD 80.00"

  @validation @boundary @ac-10.2 @r3
  Scenario: A new ceiling below reconciled spend that is above the ceiling is refused
    Given the Candidate is signed in to the dashboard with their Google account
    And this month's ceiling is "USD 50.00"
    And October 2026 spend after reconciliation with provider billing is "USD 52.40"
    When the Candidate enters "51.00" as the new ceiling for October 2026 and continues
    Then the new ceiling is refused because it is below this month's spend "USD 52.40"
    And the raise confirmation dialog is not shown
    And this month's ceiling is still "USD 50.00"

  @validation @ac-10.2 @r3
  Scenario: A raise can apply only to the current month
    Given the Candidate is signed in to the dashboard with their Google account
    And today in WAT is "2026-10-20"
    When a request asks to raise the ceiling for November 2026 to "USD 80.00"
    Then the request is refused
    And the ceiling for November 2026 is "USD 50.00"

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-10.2 @r2
  Scenario: An unauthenticated request cannot raise the ceiling
    Given the request is not authenticated
    When the request attempts to raise this month's ceiling to "USD 100.00"
    Then the request is refused
    And this month's ceiling is "USD 50.00"

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-10.2 @r2
  Scenario: A cost pause sends one email per pause
    Given paid automation was paused for the cost ceiling on "2026-10-25" and the Candidate was emailed
    When two more paid actions are refused on "2026-10-26"
    Then exactly one cost ceiling pause email exists for October 2026

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-10.2
  Scenario: A new month starts with zero tracked spend
    When the calendar month changes to November 2026
    Then November 2026 total spend is "USD 0.00"

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @manual @ac-10.2
  Scenario: Two concurrent paid actions cannot jointly cross the ceiling
    Given October 2026 spend is "USD 49.50"
    When two paid AI actions each estimated at "USD 0.30" are evaluated at the same moment
    Then at most one of them proceeds
    And October 2026 total spend never exceeds "USD 50.00"
