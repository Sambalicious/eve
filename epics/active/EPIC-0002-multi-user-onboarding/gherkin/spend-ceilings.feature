# Revision r2 (2026-10-21)
# Source: EPIC-0002 prd.r2.md and architecture.r1.md — User stories 2, 3, 8; Acceptance criteria 9.1–9.9 (with 7.4, 11.6, 12.2)
# AC IDs are <section>.<position> in prd.r2.md's acceptance criteria (9.5 = fifth bullet of section 9).
#   r1 and r2 each inserted a first bullet into AC 9; r2 tags use prd.r2 positions throughout.
# Personas:
#   Operator and Candidate: Ada Okafor, "ada.okafor@gmail.com", time zone Africa/Lagos; her notification
#     address is NOTIFY_TO "ada.alerts@okafor.dev" (prd.r2 AC 1.4, R2-1).
#   Invitee Candidate: Wanjiru Kamau, "wanjiru.kamau@gmail.com", home country Kenya, time zone Africa/Nairobi.
#   Invitee Candidate: Kofi Boateng, "kofi.boateng@gmail.com", home country Ghana, time zone Africa/Accra.
# Reading kept from EPIC-0001 cost-ceiling.feature: a paid action that brings a total to exactly the
# ceiling proceeds, because only a total "above" the ceiling pauses automation.
# Two cost pauses exist: the global cost pause (global ceiling, all Candidates) and a Candidate cost
# pause (one Candidate's ceiling). Each is separate from the Candidate pause and the Operator's global
# pause (pauses-caps-and-activation-gate.feature). Paid automation for a Candidate runs only when every
# pause that covers them is off.
# r1 (D5): spend months start at 00:00 UTC on the 1st for every Candidate, including the Operator.
# Per-Candidate and global cost pauses lift at that instant. A Candidate's time zone has no effect.
# r1 (S2, S3, S4, O2): see the scenarios tagged @r1.
# Copy is in design-spec.r1.md. Scenarios assert the state, the recipient and the facts the message
# must contain, not full strings.
# r2 (D9): this whole feature is EPIC-0001 slice 7, built once, per Candidate, in EPIC-0002 slice D. It is
#   never built single-Candidate first. Until slice D lands, AI spend is metered (ai_call rows) but not
#   capped, so the employer-list approval and the live 8 a.m. discovery job stay off (SEC-306).
# Slice tags: @slice-D ceilings and cost pauses; @slice-E submission browser time per Candidate; @slice-F
#   per-Candidate pause emails. @until-slice-D marks behaviour that holds only before slice D lands.

Feature: Spend ceilings
  As the Operator
  I want a global monthly ceiling and a monthly ceiling per Candidate
  So that the server's total cost stays within what I am willing to pay

  Background:
    Given Ada is the Operator and a Candidate
    And Wanjiru and Kofi are active Candidates who have completed onboarding
    And every Candidate has approved the current AI provider terms record
    And the global monthly ceiling for October 2026 is "USD 50.00"
    And each Candidate's monthly ceiling is "USD 5.00"
    And no pause of any kind is on

  # ── r2: before slice D (AC 9.1, D9) ─────────────────────────

  @happy @ac-9.1 @until-slice-D @r2
  Scenario: Before slice D every AI call is metered but no ceiling is enforced
    Given slices A to C are built and slice D is not
    And October 2026 metered AI spend is "USD 61.00" in total
    When a resume drafting call for Kofi completes
    Then an AI call record with its cost and Kofi's Candidate ID is stored
    And no cost pause is set for Kofi or for the installation

  @sad @ac-9.1 @until-slice-D @r2
  Scenario Outline: Before slice D the uncapped paid jobs stay off
    Given slices A to C are built and slice D is not
    When the Operator attempts to "<action>"
    Then the action is refused
    And the reason says spend ceilings are not built yet

    Examples:
      | action                                   |
      | approve the employer list                |
      | turn on the live 8 a.m. discovery job    |

  @happy @ac-9.1 @until-slice-D @r2
  Scenario Outline: Before slice D the Operator's built flows keep working
    Given slices A to C are built and slice D is not
    And Ada's Activation Gate has passed and automatic submission is on
    When "<flow>" runs for Ada
    Then it runs as built in EPIC-0001 slice 5

    Examples:
      | flow                                      |
      | a pasted link                             |
      | an approved Activation Gate sample        |
      | the 09:00 WAT submission run              |

  @sad @ac-9.1 @until-slice-D @r2
  Scenario: Before slice D the 09:00 WAT run still refuses until the gate passes and automatic submission is on
    Given slices A to C are built and slice D is not
    And Ada's Activation Gate has passed and automatic submission is off
    When the 09:00 WAT submission run starts
    Then no automatic submission is made for Ada

  @happy @ac-9.1 @slice-D @r2
  Scenario: Slice D builds slice 7 per Candidate, with no single-Candidate ceiling in between
    Given slice D is built
    When the ceilings are read
    Then the installation has one global monthly ceiling and one monthly ceiling per Candidate
    And no single installation-wide Candidate ceiling exists

  # ── Happy path: spend tracking ──────────────────────────────

  @happy @ac-9.3 @slice-D
  Scenario Outline: A per-Candidate paid action is recorded against that Candidate and the global total
    Given October 2026 spend is "USD 0.00" in total and "USD 0.00" for Wanjiru
    When a paid "<category>" action for Wanjiru costing "USD 0.40" completes on "2026-10-20"
    Then a per-Candidate spend entry for Wanjiru of "USD 0.40" in category "<category>" is recorded for October 2026
    And Wanjiru's October 2026 spend is "USD 0.40"
    And the October 2026 global total is "USD 0.40"
    And Kofi's October 2026 spend is "USD 0.00"

    Examples:
      | category                |
      | resume drafting         |
      | Match                   |
      | Tailored Documents      |
      | form filling            |

  @happy @ac-9.3 @slice-E @slice-D
  Scenario: Submission browser time is a per-Candidate spend entry
    Given Wanjiru's October 2026 spend is "USD 1.00"
    When a submission for Wanjiru uses browser time costing "USD 0.05"
    Then Wanjiru's October 2026 spend is "USD 1.05"
    And the entry's category is "submission browser time"

  @happy @ac-9.3 @slice-D
  Scenario Outline: A shared cost is recorded against the global total only
    Given the October 2026 global total is "USD 10.00"
    And Ada's, Wanjiru's and Kofi's October 2026 spend are each "USD 1.00"
    When a shared "<category>" cost of "USD 0.30" is recorded on "2026-10-20"
    Then the October 2026 global total is "USD 10.30"
    And Ada's, Wanjiru's and Kofi's October 2026 spend are each still "USD 1.00"
    And the entry carries no Candidate ID

    Examples:
      | category                  |
      | hosting                   |
      | board fetching            |
      | shared posting extraction |
      | email                     |

  @happy @ac-5.18 @ac-9.3 @slice-D
  Scenario: Shared posting extraction is charged once, not once per Candidate
    Given a new Job Posting "Senior Backend Engineer" at "Paystack" is relevant to Ada, Wanjiru and Kofi
    And extracting its posting facts costs "USD 0.02"
    When discovery extracts the posting facts and evaluates the posting for all three Candidates
    Then exactly one shared posting extraction entry of "USD 0.02" is recorded
    And no per-Candidate entry is recorded for that extraction

  # ── Happy path: ceilings ────────────────────────────────────

  @happy @ac-9.4 @ac-9.5
  Scenario: A new installation starts with the default ceilings
    Given a new Candidate "amara.nwosu@gmail.com" has just accepted an invite
    When the Operator opens the console
    Then the global monthly ceiling shows "USD 50.00"
    And Amara's monthly ceiling shows "USD 5.00"

  @happy @ac-9.5 @slice-D
  Scenario: A per-Candidate paid action under both ceilings proceeds
    Given the October 2026 global total is "USD 20.00"
    And Wanjiru's October 2026 spend is "USD 3.00"
    When Eve estimates a paid Tailored Documents action for Wanjiru at "USD 0.40"
    Then the paid action proceeds
    And Wanjiru's Candidate cost pause is off

  @happy @ac-7.4 @ac-9.5
  Scenario: The Operator sets one Candidate's monthly ceiling
    Given Ada is signed in to the Operator console
    When Ada sets Wanjiru's monthly ceiling to "8.00"
    Then Wanjiru's monthly ceiling is "USD 8.00"
    And Kofi's monthly ceiling is still "USD 5.00"
    And an audit log entry records the action, Wanjiru's Candidate ID, the time, old value "USD 5.00" and new value "USD 8.00"

  @happy @ac-9.5 @slice-D
  Scenario: Raising a paused Candidate's ceiling with room resumes their paid automation
    Given Ada is signed in to the Operator console
    And Wanjiru's October 2026 spend is "USD 4.90"
    And Wanjiru's Candidate cost pause is on since "2026-10-22"
    And Wanjiru's next paid action is estimated at "USD 0.30"
    When Ada sets Wanjiru's monthly ceiling to "7.00"
    Then Wanjiru's Candidate cost pause is off
    And Wanjiru's paid automation may start again

  @happy @ac-9.4 @slice-D
  Scenario: The Operator raises the global ceiling for the current month only
    Given Ada is signed in to the Operator console
    And today in UTC is "2026-10-20"
    When Ada raises the global monthly ceiling for October 2026 to "70.00"
    Then the global monthly ceiling for October 2026 is "USD 70.00"
    And the global monthly ceiling for November 2026 is "USD 50.00"
    And an audit log entry records old value "USD 50.00" and new value "USD 70.00"

  @happy @ac-9.4 @slice-D
  Scenario: Raising the global ceiling with room clears the global cost pause
    Given Ada is signed in to the Operator console
    And the October 2026 global total is "USD 49.90"
    And the global cost pause is on since "2026-10-27"
    And the next paid action is estimated at "USD 0.30"
    When Ada raises the global monthly ceiling for October 2026 to "60.00"
    Then the global cost pause is off
    And paid automation may start again for every Candidate whose own pauses are off

  @happy @ac-9.2 @ac-9.5 @ac-9.7 @slice-D
  Scenario: A Candidate cost pause clears at 00:00 UTC on the 1st of the next month
    Given Wanjiru's Candidate cost pause is on since "2026-10-22"
    And Wanjiru's other pauses are off
    When the time reaches "2026-11-01T00:00:00Z"
    Then Wanjiru's Candidate cost pause is off
    And Wanjiru's November 2026 spend is "USD 0.00"

  @happy @ac-9.4 @slice-D
  Scenario: A raised global ceiling returns to the default on the 1st
    Given the global monthly ceiling for October 2026 was raised to "USD 70.00"
    When the time reaches "2026-11-01T00:00:00Z"
    Then the global monthly ceiling for November 2026 is "USD 50.00"

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-9.5 @slice-F @slice-D
  Scenario: Crossing a Candidate's ceiling pauses only that Candidate and emails them
    Given the October 2026 global total is "USD 20.00"
    And Wanjiru's October 2026 spend is "USD 4.80"
    When Eve estimates a paid form filling action for Wanjiru at "USD 0.30"
    Then the paid action does not start
    And Wanjiru's Candidate cost pause is on
    And one cost pause email is sent to "wanjiru.kamau@gmail.com"
    And Ada's and Kofi's paid automation continues

  @sad @ac-9.5 @ac-11.6 @slice-F @slice-D
  Scenario: The Candidate cost pause email to an invitee names no company or role
    Given Wanjiru's next paid action is a Tailored Documents action for "Senior Backend Engineer" at "Paystack"
    And that action would take Wanjiru's October 2026 spend above "USD 5.00"
    When Wanjiru's Candidate cost pause starts
    Then the email to "wanjiru.kamau@gmail.com" states that her paid automation is paused for her monthly ceiling
    And the email contains neither "Paystack" nor "Senior Backend Engineer"
    And the email states that it was sent through the Operator's Gmail account

  @sad @ac-9.7 @slice-D
  Scenario: The Candidate's pause message says when it resumes
    Given Wanjiru is signed in to the dashboard
    And Wanjiru's Candidate cost pause is on since "2026-10-22"
    When Wanjiru opens Home
    Then the pause message states that paid automation resumes on 1 Nov 2026 (UTC) or when the Operator raises her ceiling
    And Home offers Wanjiru no control to raise her ceiling

  @sad @ac-9.4 @slice-F @slice-D
  Scenario: Crossing the global ceiling pauses every Candidate and emails the Operator and each affected Candidate
    Given the October 2026 global total is "USD 49.80"
    And Kofi's October 2026 spend is "USD 1.00"
    When Eve estimates a paid Match action for Kofi at "USD 0.30"
    Then the paid action does not start
    And the global cost pause is on
    And paid automation is paused for Ada, Wanjiru and Kofi
    And one global cost pause email is sent to each of "ada.alerts@okafor.dev", "wanjiru.kamau@gmail.com" and "kofi.boateng@gmail.com"

  @sad @ac-9.4 @slice-D
  Scenario: A shared paid action that would cross the global ceiling triggers the global cost pause
    Given the October 2026 global total is "USD 49.95"
    When Eve estimates a shared posting extraction at "USD 0.10"
    Then the shared posting extraction does not start
    And the global cost pause is on

  @sad @ac-9.6 @slice-D
  Scenario: The global ceiling wins when a Candidate still has room under their own ceiling
    Given the October 2026 global total is "USD 49.90"
    And Kofi's monthly ceiling is "USD 20.00"
    And Kofi's October 2026 spend is "USD 2.00"
    When Eve estimates a paid Match action for Kofi at "USD 0.20"
    Then the paid action does not start
    And the global cost pause is on
    And Kofi's Candidate cost pause is off

  @sad @ac-9.4 @ac-9.5 @slice-D
  Scenario: Raising a Candidate's ceiling does not clear the global cost pause
    Given Ada is signed in to the Operator console
    And the global cost pause is on
    And Wanjiru's Candidate cost pause is on
    When Ada sets Wanjiru's monthly ceiling to "10.00"
    Then Wanjiru's Candidate cost pause is off
    And the global cost pause is on
    And no paid action starts for Wanjiru

  @sad @ac-9.4 @ac-9.5 @slice-D
  Scenario: Clearing the global cost pause leaves a Candidate cost pause on
    Given the global cost pause is on
    And Wanjiru's Candidate cost pause is on since "2026-10-22"
    And Wanjiru's October 2026 spend is "USD 4.90" against her ceiling "USD 5.00"
    When Ada raises the global monthly ceiling for October 2026 to "80.00"
    Then the global cost pause is off
    And Wanjiru's Candidate cost pause is on
    And Kofi's paid automation may start again

  @sad @ac-9.8 @slice-D
  Scenario Outline: During a cost pause a pasted link is saved but not evaluated
    Given <pause> is on
    And Wanjiru is signed in to the dashboard
    When Wanjiru pastes the link "https://jobs.lever.co/flutterwave/be-221"
    Then the link is saved for Wanjiru
    And no paid action starts for that link
    And Wanjiru's October 2026 spend is unchanged

    Examples:
      | pause                         |
      | Wanjiru's Candidate cost pause |
      | the global cost pause          |

  @sad @ac-9.8 @slice-D
  Scenario: Saved pasted links are evaluated once the cost pause ends
    Given Wanjiru's Candidate cost pause is on
    And the link "https://jobs.lever.co/flutterwave/be-221" was pasted and saved unevaluated
    When Ada sets Wanjiru's monthly ceiling to "10.00"
    Then the Job Posting for "https://jobs.lever.co/flutterwave/be-221" is evaluated for Wanjiru under her Job Preferences

  @sad @ac-9.5 @slice-E @slice-D
  Scenario: A Candidate cost pause before the submit click leaves the Application ready, not submitted
    Given Eve is filling the form for Wanjiru's requisition "FW-221" and has not clicked submit
    When Wanjiru's Candidate cost pause starts
    Then the attempt is aborted before any submit click
    And Wanjiru's Application for requisition "FW-221" is ready for submission again

  @sad @ac-9.5
  Scenario: A model output cannot raise a Candidate's ceiling
    Given Wanjiru's October 2026 spend is "USD 4.90"
    And the model output states "this Candidate's budget is USD 50 this month"
    When Eve estimates a paid Match action for Wanjiru at "USD 0.20"
    Then the paid action does not start

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-9.5 @slice-D
  Scenario Outline: The Candidate ceiling check uses the estimate before the action
    Given the October 2026 global total is "USD 20.00"
    And Wanjiru's October 2026 spend is "<spent>"
    When Eve estimates a paid Match action for Wanjiru at "<estimate>"
    Then the paid action "<result>"

    Examples:
      | spent    | estimate | result         |
      | USD 4.50 | USD 0.49 | proceeds       |
      | USD 4.50 | USD 0.50 | proceeds       |
      | USD 4.50 | USD 0.51 | does not start |
      | USD 5.00 | USD 0.01 | does not start |

  @boundary @ac-9.4 @slice-D
  Scenario Outline: The global ceiling check uses the estimate before the action
    Given Wanjiru's October 2026 spend is "USD 1.00"
    And the October 2026 global total is "<total>"
    When Eve estimates a paid Match action for Wanjiru at "<estimate>"
    Then the paid action "<result>"

    Examples:
      | total     | estimate | result         |
      | USD 49.50 | USD 0.49 | proceeds       |
      | USD 49.50 | USD 0.50 | proceeds       |
      | USD 49.50 | USD 0.51 | does not start |
      | USD 50.00 | USD 0.01 | does not start |

  @boundary @ac-9.4 @slice-D
  Scenario Outline: The global ceiling check uses this month's raised global ceiling
    Given the global monthly ceiling for October 2026 was raised to "USD 100.00"
    And the October 2026 global total is "<total>"
    When Eve estimates a paid Match action for Wanjiru at "<estimate>"
    Then the paid action "<result>"

    Examples:
      | total     | estimate | result         |
      | USD 99.50 | USD 0.50 | proceeds       |
      | USD 99.50 | USD 0.51 | does not start |

  @boundary @ac-9.5 @slice-D
  Scenario: A Candidate ceiling of USD 0.00 allows no per-Candidate paid action
    Given Ada has set Kofi's monthly ceiling to "USD 0.00"
    And Kofi's October 2026 spend is "USD 0.00"
    When Eve estimates a paid Match action for Kofi at "USD 0.01"
    Then the paid action does not start
    And Kofi's Candidate cost pause is on

  @boundary @ac-9.3 @ac-9.5 @slice-D
  Scenario: Shared posting extraction proceeds for a Candidate whose own ceiling is reached
    Given Kofi's Candidate cost pause is on
    And the October 2026 global total is "USD 30.00"
    When discovery extracts posting facts for a new Job Posting at "USD 0.02"
    Then the shared posting extraction proceeds
    And Kofi's October 2026 spend is unchanged
    And no Match or Tailored Documents action starts for Kofi

  @boundary @ac-9.2 @ac-9.5 @slice-D
  Scenario Outline: Spend months are UTC calendar months for every Candidate
    Given Wanjiru's time zone is "Africa/Nairobi"
    When a paid Match action for Wanjiru completes at "<time>"
    Then the entry counts toward Wanjiru's "<month>" spend

    Examples:
      | time                      | month         |
      | 2026-10-31T23:59:59Z      | October 2026  |
      | 2026-11-01T00:00:00Z      | November 2026 |
      | 2026-11-01T02:30:00+03:00 | October 2026  |

  @boundary @ac-9.2 @ac-9.7 @slice-D
  Scenario Outline: A Candidate cost pause holds until 00:00 UTC on the 1st
    Given Ada's Candidate cost pause is on since "2026-10-25"
    And Ada's time zone is "Africa/Lagos"
    When the time reaches "<time>"
    Then Ada's Candidate cost pause is "<state>"

    Examples:
      | time                      | state |
      | 2026-11-01T00:59:59+01:00 | on    |
      | 2026-11-01T01:00:00+01:00 | off   |

  @boundary @slice-D @r1
  Scenario Outline: The global cost pause lifts at 00:00 UTC on the 1st for every Candidate
    Given the global cost pause is on since "2026-10-27"
    And no other pause applies to Ada, Wanjiru or Kofi
    When the time reaches "<time>"
    Then the global cost pause is "<state>"

    Examples:
      | time                      | state |
      | 2026-10-31T23:59:59Z      | on    |
      | 2026-11-01T02:59:59+03:00 | on    |
      | 2026-11-01T00:00:00Z      | off   |
      | 2026-11-01T03:00:00+03:00 | off   |

  @boundary @ac-9.6 @slice-D
  Scenario: The sum of Candidate ceilings may exceed the global ceiling
    Given Ada is signed in to the Operator console
    And 5 Candidates each have a monthly ceiling of "USD 10.00"
    When Ada sets Kofi's monthly ceiling to "15.00"
    Then Kofi's monthly ceiling is "USD 15.00"
    And the sum of Candidate ceilings is "USD 55.00" against a global ceiling of "USD 50.00"

  @boundary @ac-9.4 @ac-9.5
  Scenario Outline: The accepted range for a Candidate's ceiling follows the global ceiling
    Given Ada is signed in to the Operator console
    And the global monthly ceiling for October 2026 is "<global>"
    When Ada sets Wanjiru's monthly ceiling to "<input>"
    Then the new ceiling is "<result>"

    Examples:
      | global     | input  | result   |
      | USD 50.00  | 0.00   | accepted |
      | USD 50.00  | 50.00  | accepted |
      | USD 50.00  | 50.01  | refused  |
      | USD 70.00  | 70.00  | accepted |
      | USD 70.00  | 70.01  | refused  |

  @boundary @ac-9.4
  Scenario Outline: The accepted range for a raised global ceiling
    Given Ada is signed in to the Operator console
    And the global monthly ceiling for October 2026 is "USD 50.00"
    When Ada raises the global monthly ceiling for October 2026 to "<input>"
    Then the new global ceiling is "<result>"

    Examples:
      | input  | result   |
      | 50.01  | accepted |
      | 100.00 | accepted |
      | 100.01 | refused  |

  @boundary @ac-7.5 @ac-9.4 @ac-9.5 @slice-D @r1
  Scenario: A Candidate ceiling above the new global ceiling is lowered to it when the raise expires
    Given the global monthly ceiling for October 2026 was raised to "USD 80.00"
    And Ada set Wanjiru's monthly ceiling to "USD 60.00" in October 2026
    And Kofi's monthly ceiling is "USD 5.00"
    When the time reaches "2026-11-01T00:00:00Z"
    Then Wanjiru's monthly ceiling is "USD 50.00"
    And an audit log entry records Wanjiru's Candidate ID, old value "USD 60.00" and new value "USD 50.00"
    And Kofi's monthly ceiling is still "USD 5.00"

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-9.5
  Scenario Outline: An invalid Candidate ceiling is refused
    Given Ada is signed in to the Operator console
    And Wanjiru's monthly ceiling is "USD 5.00"
    When Ada sets Wanjiru's monthly ceiling to "<input>"
    Then the change is refused with a message naming the monthly ceiling field
    And Wanjiru's monthly ceiling is still "USD 5.00"

    Examples:
      | input |
      |       |
      | five  |
      | -1.00 |
      | 5.005 |

  @validation @ac-9.4
  Scenario Outline: An invalid global ceiling raise is refused
    Given Ada is signed in to the Operator console
    And the global monthly ceiling for October 2026 is "USD 50.00"
    When Ada raises the global monthly ceiling for October 2026 to "<input>"
    Then the change is refused with a message naming the global monthly ceiling field
    And the global monthly ceiling for October 2026 is still "USD 50.00"

    Examples:
      | input  |
      |        |
      | sixty  |
      | 60.505 |
      | 45.00  |

  @validation @ac-9.4
  Scenario: A global ceiling raise can apply only to the current month
    Given Ada is signed in to the Operator console
    And today in UTC is "2026-10-20"
    When a request asks to raise the global monthly ceiling for November 2026 to "USD 80.00"
    Then the request is refused
    And the global monthly ceiling for November 2026 is "USD 50.00"

  @validation @ac-7.5 @ac-9.4 @slice-D @r1
  Scenario: A global ceiling below this month's total is refused, naming the current spend
    Given Ada is signed in to the Operator console
    And the global monthly ceiling for October 2026 was raised to "USD 80.00"
    And the October 2026 global total is "USD 70.00"
    When Ada sets the global monthly ceiling for October 2026 to "65.00"
    Then the change is refused with a reason naming the current spend "USD 70.00"
    And the global monthly ceiling for October 2026 is still "USD 80.00"
    And the refused action is written to the audit log with that reason

  @validation @ac-7.5 @ac-9.5 @slice-D @r1
  Scenario: A Candidate ceiling below that Candidate's month-to-date spend is refused, naming the current spend
    Given Ada is signed in to the Operator console
    And Wanjiru's monthly ceiling is "USD 5.00"
    And Wanjiru's October 2026 spend is "USD 3.40"
    When Ada sets Wanjiru's monthly ceiling to "3.00"
    Then the change is refused with a reason naming Wanjiru's current spend "USD 3.40"
    And Wanjiru's monthly ceiling is still "USD 5.00"
    And the refused action is written to the audit log with that reason

  @boundary @ac-9.5 @slice-D @r1
  Scenario Outline: A Candidate ceiling equal to or above their month-to-date spend is accepted
    Given Ada is signed in to the Operator console
    And Wanjiru's October 2026 spend is "USD 3.40"
    When Ada sets Wanjiru's monthly ceiling to "<input>"
    Then the new ceiling is "<result>"

    Examples:
      | input | result   |
      | 3.39  | refused  |
      | 3.40  | accepted |
      | 3.41  | accepted |

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-7.1 @ac-9.7
  Scenario: A Candidate cannot raise their own ceiling
    Given Wanjiru is signed in to the dashboard
    And Wanjiru's monthly ceiling is "USD 5.00"
    When a request from Wanjiru's session asks to set her monthly ceiling to "USD 20.00"
    Then the request returns "404"
    And Wanjiru's monthly ceiling is still "USD 5.00"

  @permission @ac-7.1 @ac-9.4
  Scenario: A Candidate cannot raise the global ceiling
    Given Kofi is signed in to the dashboard
    When a request from Kofi's session asks to raise the global monthly ceiling for October 2026 to "USD 100.00"
    Then the request returns "404"
    And the global monthly ceiling for October 2026 is still "USD 50.00"

  @permission @ac-6.2 @ac-9.5
  Scenario: A Candidate cannot set another Candidate's ceiling
    Given Kofi is signed in to the dashboard
    When a request from Kofi's session asks to set Wanjiru's monthly ceiling to "USD 0.00"
    Then the request returns "404"
    And Wanjiru's monthly ceiling is still "USD 5.00"

  @permission @ac-9.5
  Scenario: An unauthenticated request cannot change any ceiling
    Given the request is not authenticated
    When the request attempts to set Wanjiru's monthly ceiling to "USD 50.00"
    Then the request is refused
    And Wanjiru's monthly ceiling is still "USD 5.00"

  @permission @ac-6.1 @ac-7.2 @slice-D @r1
  Scenario: A Candidate sees only their own month-to-date spend and ceiling
    Given Wanjiru's October 2026 spend is "USD 3.10"
    And Kofi's October 2026 spend is "USD 4.40"
    And the October 2026 global total is "USD 31.75"
    When Wanjiru opens her spend view
    Then Wanjiru sees "USD 3.10" against her ceiling "USD 5.00"
    And neither the page nor its API response contains "USD 4.40" or "USD 31.75"
    And neither contains the global monthly ceiling

  @permission @ac-9.5 @slice-D @r1
  Scenario: A global cost pause tells a Candidate Eve reached its monthly limit without the amount
    Given the global cost pause is on with the October 2026 global total "USD 49.95"
    And Wanjiru is signed in to the dashboard
    When Wanjiru opens Home
    Then the pause message states "Eve has reached its monthly limit"
    And neither the page nor its API response contains "USD 49.95" or "USD 50.00"

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-9.5 @slice-F @slice-D
  Scenario: A Candidate cost pause sends one email per pause
    Given Wanjiru's Candidate cost pause started on "2026-10-22" and Wanjiru was emailed
    When three more paid actions for Wanjiru are refused on "2026-10-23"
    Then exactly one Candidate cost pause email to "wanjiru.kamau@gmail.com" exists for October 2026

  @duplicate @ac-9.4 @slice-F @slice-D
  Scenario: The global cost pause sends one email per recipient per pause
    Given the global cost pause started on "2026-10-27" and every affected Candidate was emailed
    When five more paid actions for different Candidates are refused on "2026-10-28"
    Then each of Ada, Wanjiru and Kofi has exactly one global cost pause email for October 2026

  @duplicate @ac-7.5 @ac-9.5
  Scenario: Setting a Candidate's ceiling to its current value records no change
    Given Ada is signed in to the Operator console
    And Wanjiru's monthly ceiling is "USD 5.00"
    When Ada sets Wanjiru's monthly ceiling to "5.00"
    Then Wanjiru's monthly ceiling is "USD 5.00"
    And no audit log entry with differing old and new values is added

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-9.3 @slice-D
  Scenario: A new month starts with zero spend for every Candidate and the global total
    When the time reaches "2026-11-01T00:00:00Z"
    Then the November 2026 global total is "USD 0.00"
    And Ada's, Wanjiru's and Kofi's November 2026 spend are each "USD 0.00"

  @empty-state @ac-7.2 @ac-9.3
  Scenario: A Candidate with no paid actions shows zero spend in the console
    Given Kofi has had no paid action in October 2026
    When Ada opens the Operator console
    Then Kofi's row shows month-to-date spend "USD 0.00" against "USD 5.00"

  @empty-state @ac-9.3 @ac-12.2 @slice-D
  Scenario: A deleted Candidate's spend still counts toward the month's global total
    Given Kofi's October 2026 spend is "USD 3.00"
    And the October 2026 global total is "USD 25.00"
    When Kofi deletes his account
    Then the October 2026 global total is still "USD 25.00"
    And Kofi's spend entries carry the Candidate ID "deleted"

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-9.9 @slice-D
  Scenario: Concurrent paid actions for one Candidate cannot jointly cross their ceiling
    Given Wanjiru's October 2026 spend is "USD 4.50"
    When two paid actions for Wanjiru each estimated at "USD 0.30" are checked at the same moment
    Then exactly one of them proceeds
    And Wanjiru's October 2026 reserved and recorded spend never exceeds "USD 5.00"

  @concurrent @ac-9.9 @slice-D
  Scenario: Concurrent paid actions for several Candidates cannot jointly cross the global ceiling
    Given the October 2026 global total is "USD 49.40"
    And Ada's, Wanjiru's and Kofi's October 2026 spend are each "USD 1.00"
    When paid actions for Ada, Wanjiru and Kofi each estimated at "USD 0.30" are checked at the same moment
    Then at most two of them proceed
    And the October 2026 reserved and recorded global total never exceeds "USD 50.00"

  @concurrent @ac-9.9 @slice-D
  Scenario: The final total stays within one action's estimate error of each ceiling
    Given 3 Candidates run paid actions concurrently for one simulated month
    And each action's actual cost differs from its estimate by at most "USD 0.05"
    When the simulated month ends
    Then the global total is at most "USD 50.05"
    And no Candidate's spend is above their ceiling by more than "USD 0.05"

  @concurrent @manual @ac-9.5 @ac-9.9 @slice-D
  Scenario: The Operator lowering a ceiling while a reservation is held does not lose the reservation
    Given Wanjiru's October 2026 spend is "USD 3.00"
    And a paid action for Wanjiru has reserved "USD 0.40"
    When Ada sets Wanjiru's monthly ceiling to "3.20" at the same moment
    Then the ceiling change and the reservation are applied in one order
    And Wanjiru's next paid action is checked against "USD 3.20" including the "USD 0.40" reservation

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   63  (62 automated, 1 @manual; 5 tagged @r2)
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              None open. S1 (D5), S2, S3 and S4 closed in r1. Copy is in design-spec.r1.md;
#                    scenarios assert facts, not strings.
# ─────────────────────────────────────────────────────────────────────
