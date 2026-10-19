# Source: prd.r2.md — User story 10; Acceptance criteria 10.1, 2.5
# r2: the cost pause is separate from the global pause (cost-ceiling.feature covers their interaction).
#     A pause before the backend's submit click aborts the attempt cleanly; a pause after it waits for
#     evidence and never retries (architecture.r1.md journey 2). UI copy from design-spec.r1.md
#     (C-PAUSE-1..3, C-CONFIRM-10).
# r5: prd.r4.md AC 10.1 "A global pause stops discovery, document generation, and submission within one
#     minute" (Gmail processing removed; the MVP has none). The banner keeps design-spec.r3.md C-PAUSE-2
#     verbatim, which still names Gmail processing, so the banner step asserts only its start
#     (OPEN[designer]: drop "or Gmail processing" from C-PAUSE-2).

Feature: Global pause
  As the Candidate
  I want one control that stops all automation
  So that nothing runs in my name until I say so

  Background:
    Given the Activation Gate has passed
    And the Candidate is signed in to the dashboard with their Google account

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-10.1 @r5
  Scenario Outline: The global pause stops each automated activity within one minute
    Given the global pause is off
    And <activity> is in progress
    When the Candidate turns the global pause on at "2026-10-20T09:00:00+01:00"
    Then <activity> has stopped by "2026-10-20T09:01:00+01:00"

    Examples:
      | activity            |
      | discovery           |
      | document generation |
      | submission          |

  @happy @ac-10.1 @r2 @r5
  Scenario: Pausing shows a toast and a banner on every page
    Given the global pause is off
    When the Candidate turns the global pause on
    Then the toast "Automation paused. Running work stops within a minute." is shown
    And every page shows a banner starting "Automation is paused. No discovery, document generation, submission"

  @happy @ac-10.1 @r5
  Scenario: Nothing resumes until the Candidate unpauses
    Given the global pause is on since "2026-10-20T09:00+01:00"
    When the time reaches "2026-10-21T08:00+01:00"
    Then no discovery, document generation, or submission has started since the pause

  @happy @ac-10.1 @ac-2.5
  Scenario: Unpausing resumes automation without the Activation Gate again
    Given the global pause is on
    And the cost pause is off
    When the Candidate turns the global pause off and confirms the dialog "Resume automation?"
    Then automatic submission is enabled
    And the Activation Gate is still recorded as passed
    And the toast "Automation resumed." is shown

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-10.1 @r2
  Scenario: Pausing before the backend's submit click aborts the attempt without submitting
    Given the global pause is off
    And the form agent is filling leftover fields for requisition "R-1042"
    And the backend has not clicked submit
    When the Candidate turns the global pause on
    Then the form agent's run is stopped before any submit click
    And the form for requisition "R-1042" has not been submitted
    And the Application for requisition "R-1042" is ready for submission again

  @sad @ac-10.1 @r2
  Scenario: Cancelling the resume confirmation keeps automation paused
    Given the global pause is on
    When the Candidate selects "Resume automation" and cancels the dialog "Resume automation?"
    Then the global pause is still on

  @sad @ac-10.1 @ac-10.2 @r2
  Scenario: The global pause does not clear the cost pause when resumed
    Given the global pause is on
    And paid automation is paused for cost
    When the Candidate turns the global pause off
    Then the global pause is off
    And the cost pause is still on

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-10.1
  Scenario: Submission is stopped exactly one minute after the pause
    Given the global pause is off
    And submission is in progress
    When the Candidate turns the global pause on at "2026-10-20T09:00:00+01:00"
    Then submission is stopped at "2026-10-20T09:01:00+01:00"

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-10.1
  Scenario: An unauthenticated request cannot change the global pause
    Given the global pause is on
    And the request is not authenticated
    When the request attempts to turn the global pause off
    Then the request is refused
    And the global pause is still on

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-10.1
  Scenario: Turning the pause on twice keeps it on
    Given the global pause is on
    When the Candidate turns the global pause on again
    Then the global pause is on

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @manual @ac-10.1 @ac-6.14
  Scenario: Pausing during a submit step does not create a blind retry later
    Given the backend has clicked submit for requisition "R-1042" and is waiting for confirmation
    When the Candidate turns the global pause on
    And the Candidate later turns the global pause off
    Then the form for requisition "R-1042" has been submitted at most once
    And the assistant schedules no automatic retry for requisition "R-1042"
