# Revision r4 (2026-10-21)
# Revision r3 (2026-10-21)
# Revision r2 (2026-10-21)
# Source: EPIC-0002 prd.r4.md and architecture.r4.md (r1 before r3) — User stories 2, 3, 8; Acceptance criteria 9.1–9.14 (with 1.11, 3.12, 6.7, 6.8, 7.4, 11.7, 12.2)
# AC IDs are <section>.<position> in prd.r4.md's acceptance criteria (9.5 = fifth bullet of section 9).
#   r1 and r2 each inserted a first bullet into AC 9; r3 retagged every tag to prd.r4 positions.
# Personas:
#   Operator and Candidate: Ada Okafor, "ada.okafor@gmail.com", time zone Africa/Lagos; her notification
#     address is NOTIFY_TO "ada.alerts@okafor.dev" (prd.r4 AC 1.5, R2-1).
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
# r2 (D9, superseded by D10 in r3): slice 7 was to be built once, per Candidate, in slice D.
# r3 (D10, D11, R3-1 to R3-5; architecture.r4.md "Spend ledger and ceilings" and "Spend month cutover"):
#   EPIC-0001 slice 7 is built single-Candidate (candidate 26c498c, migration 0010-cost-ceiling) and merges
#   first. Built: one micro-USD ledger (reserve before, settle after), one ceiling USD 50.00 (server may set
#   it lower), a raise up to USD 100.00 for the current month only, one cost pause with one E4 email, one
#   global pause, form-agent caps USD 0.03 per attempt and USD 5.00 per month, WAT calendar months.
#   SEC-306 is closed by slice 7. Slices A to C keep that ceiling as the installation's single ceiling:
#   invitee Career Profile drafting is metered as the invitee's spend against it, invitee posting
#   evaluation waits (pasted links saved as "waiting to be checked"), and the dashboard's controls routes
#   refuse invitees with 409 "feature_not_yet_available", feature "spend" (R3-3).
#   Slice D converts the built ledger (no second ledger): the built ceiling becomes the global ceiling,
#   the built cost pause the global cost pause, plus per-Candidate ceilings and cost pauses, per-Candidate
#   form-agent caps (R3-2), the Operator's own ceiling following the global ceiling (R3-1), and migration
#   0014-spend-per-candidate (r4 numbering rule; r3 said 0012), which moves spend months from WAT to UTC (D11). After D the controls routes are the Operator's
#   and return 404 to everyone else; a Candidate reads their own spend through their own spend view.
#   Copy: design-spec.r3.md, referenced by component ID only (C-SPEND-*, C-COST-*, C-PRE-D-*, C-GPAUSE-*).
# Slice tags: @slice-D ceilings and cost pauses; @slice-E submission browser time per Candidate; @slice-F
#   per-Candidate pause emails. @until-slice-D marks behaviour that holds only before slice D lands.
#   @r3 marks scenarios added or rewritten in r3.

Feature: Spend ceilings
  As the Operator
  I want a global monthly ceiling and a monthly ceiling per Candidate
  So that the server's total cost stays within what I am willing to pay

  Background:
    Given Ada is the Operator and a Candidate
    And Wanjiru and Kofi are active Candidates who have completed onboarding
    And every Candidate has approved the current AI provider terms record
    And the global monthly ceiling for October 2026 is "USD 50.00"
    And Wanjiru's and Kofi's monthly ceilings are "USD 5.00" and Ada's own ceiling follows the global ceiling
    And no pause of any kind is on

  # ── r3: built slice 7 and slices A to C (AC 9.1, 9.2, R3-3) ──

  @happy @ac-9.1 @slice-D @r3
  Scenario: Slice D converts the built ledger instead of building a second one
    Given slice 7 spend entries exist for October 2026 with a total of "USD 31.20"
    When slice D is deployed
    Then the October 2026 global total is still "USD 31.20"
    And every per-Candidate and shared spend entry is read from the same ledger
    And the installation has one global monthly ceiling and one monthly ceiling per Candidate

  @happy @ac-9.1 @ac-9.2 @until-slice-D @r3
  Scenario: Before slice D the built ceiling is the installation's single ceiling for every paid action
    Given slices A to C are built and slice D is not
    And the October 2026 ceiling is "USD 50.00" and October spend is "USD 49.90"
    When Eve estimates Career Profile drafting for Kofi at "USD 0.15"
    Then the drafting does not start
    And the installation's cost pause is on with refused action "Career Profile drafting"
    And exactly one cost pause email is queued for Ada

  @happy @ac-9.2 @r3
  Scenario Outline: Once slice 7 merges the Operator may turn on the jobs SEC-306 held back
    Given slice 7 is merged and EPIC-0002 slice D is not built
    When Ada attempts to "<action>"
    Then the action succeeds

    Examples:
      | action                                |
      | approve the employer list             |
      | turn on the live 8 a.m. discovery job |

  @happy @ac-9.2 @r3
  Scenario: A discovery run reserves against the ceiling before any source is read
    Given the October 2026 spend is "USD 49.99" against a ceiling of "USD 50.00"
    And a discovery run is estimated at "USD 0.02"
    When the 8 a.m. discovery job starts
    Then no Job Source is read
    And the installation's cost pause is on with refused action "discovery run"

  @happy @ac-6.7 @ac-9.2 @until-slice-D @r3
  Scenario: Before slice D discovery evaluates postings for the Operator only
    Given slices A to C are built and slice D is not
    And Kofi has finished onboarding with every catalog board enabled
    When the shared discovery run fetches 12 new Job Postings
    Then postings are evaluated for Ada under her Job Preferences
    And no posting is evaluated for Kofi
    And no spend entry is recorded for Kofi by the discovery run

  @happy @ac-3.12 @ac-6.7 @until-slice-D @r3
  Scenario: Before slice D an invitee's Career Profile drafting is metered as their spend against the built ceiling
    Given slices A to C are built and slice D is not
    And the October 2026 spend is "USD 12.00" against the installation's ceiling of "USD 50.00"
    When Kofi's resume drafting call completes at a cost of "USD 0.06"
    Then one "ai" spend entry of "USD 0.06" carrying Kofi's Candidate ID is recorded for October 2026
    And the October 2026 installation spend is "USD 12.06"
    And no per-Candidate ceiling is checked for Kofi

  @sad @ac-3.12 @ac-6.7 @until-slice-D @r3
  Scenario: Before slice D the built cost pause refuses an invitee's Career Profile drafting
    Given slices A to C are built and slice D is not
    And the installation's cost pause is on
    When Kofi uploads his resume in onboarding step 4
    Then no drafting request is sent to the AI provider
    And Kofi sees the refused action "Career Profile drafting" with the cost-pause copy for invitees
    And Kofi may upload again after the cost pause lifts

  @sad @ac-6.7 @ac-9.12 @until-slice-D @r3
  Scenario: Before slice D an invitee's pasted link is saved and waits, with no paid call
    Given slices A to C are built and slice D is not
    And Kofi has finished onboarding
    When Kofi pastes the link "https://jobs.lever.co/flutterwave/be-221"
    Then the link is saved for Kofi with the status "waiting to be checked"
    And the AI provider receives no request for that link
    And Kofi sees the waiting state "C-PRE-D-WAIT" and no cost pause, date or raise

  @happy @ac-6.7 @slice-D @r3
  Scenario: Slice D releases an invitee's links saved before it
    Given Kofi's link "https://jobs.lever.co/flutterwave/be-221" was saved and is waiting from before slice D
    When slice D is deployed and the first spend tick runs
    Then the link is evaluated for Kofi under his Job Preferences
    And its Match call is recorded as Kofi's spend

  @permission @ac-6.7 @ac-9.14 @until-slice-D @r3
  Scenario Outline: Before slice D the built controls routes refuse an invitee with 409
    Given slices A to C are built and slice D is not
    And Kofi is signed in to the dashboard
    When a request from Kofi's session asks to <action>
    Then the request returns "409" with the code "feature_not_yet_available" and the feature "spend"
    And the response contains no spend figure, ceiling or pause time
    And nothing is changed for the installation

    Examples:
      | action                             |
      | read the controls                  |
      | turn the global pause on           |
      | raise this month's ceiling to 80   |

  @permission @ac-6.7 @ac-9.14 @until-slice-D @r3
  Scenario: Before slice D an invitee sees no spend card, cost section, raise dialog or global pause control
    Given slices A to C are built and slice D is not
    And Kofi is signed in to the dashboard
    When Kofi opens Home and Settings
    Then no spend card, cost section, raise action or global pause control is shown to Kofi

  @happy @ac-6.7 @until-slice-D @r3
  Scenario: Before slice D the Operator's built controls keep working as built
    Given slices A to C are built and slice D is not
    And Ada is signed in to the dashboard
    When Ada reads the controls
    Then she sees the installation's month spend, ceiling, category breakdown, cost pause and global pause
    And the month is the current WAT month

  @happy @ac-9.1 @until-slice-D @r3
  Scenario Outline: Before slice D the Operator's built flows keep working
    Given slices A to C are built and slice D is not
    And Ada's Activation Gate has passed and automatic submission is on
    When "<flow>" runs for Ada
    Then it runs as built in EPIC-0001 slices 5 and 7, reserving its spend first

    Examples:
      | flow                                      |
      | a pasted link                             |
      | an approved Activation Gate sample        |
      | the 09:00 WAT submission run              |

  # ── r3: the Operator's ceiling follows the global ceiling (AC 9.8, R3-1) ──

  @happy @ac-9.8 @slice-D @r3
  Scenario: When slice D lands the Operator's own ceiling equals the global ceiling
    Given before slice D the October 2026 ceiling was raised to "USD 80.00"
    When slice D is deployed on "2026-10-22"
    Then Ada's own monthly ceiling for October 2026 is "USD 80.00"
    And Wanjiru's and Kofi's monthly ceilings for October 2026 are "USD 5.00"

  @happy @ac-9.8 @slice-D @r3
  Scenario: The Operator's automation is limited by the global ceiling only
    Given the October 2026 global ceiling is "USD 50.00" and the global total is "USD 30.00"
    And Ada's own October 2026 spend is "USD 22.00"
    When Eve estimates a paid Tailored Documents action for Ada at "USD 0.40"
    Then the paid action proceeds
    And Ada's Candidate cost pause is off

  @happy @ac-9.8 @slice-D @r3
  Scenario: The Operator's own ceiling follows a raise of the global ceiling
    Given Ada has not set her own monthly ceiling
    When Ada raises the global monthly ceiling for October 2026 to "70.00"
    Then Ada's own monthly ceiling for October 2026 is "USD 70.00"
    And Wanjiru's monthly ceiling is still "USD 5.00"

  @happy @ac-9.8 @slice-D @r3
  Scenario: The Operator's own ceiling returns with the global ceiling's default on the 1st
    Given the global monthly ceiling for October 2026 was raised to "USD 70.00"
    And Ada has not set her own monthly ceiling
    When the time reaches "2026-11-01T00:00:00Z"
    Then Ada's own monthly ceiling for November 2026 is "USD 50.00"

  @happy @ac-9.8 @slice-D @r3
  Scenario: A lower ceiling the Operator sets for herself applies and can pause her alone
    Given Ada set her own monthly ceiling to "USD 20.00"
    And Ada's own October 2026 spend is "USD 19.80" and the global total is "USD 30.00"
    When Eve estimates a paid Tailored Documents action for Ada at "USD 0.40"
    Then the paid action does not start
    And Ada's Candidate cost pause is on
    And the global cost pause is off
    And one cost pause email with Ada's own-ceiling figures is queued to "ada.alerts@okafor.dev"

  @boundary @ac-9.8 @slice-D @r3
  Scenario Outline: The global cost pause is the one that stops the Operator at the global ceiling
    Given Ada has not set her own monthly ceiling
    And the October 2026 global total is "<total>" and Ada's own spend is "<own>"
    When Eve estimates a paid Match action for Ada at "USD 0.50"
    Then the paid action "<result>"
    And Ada's Candidate cost pause is off

    Examples:
      | total     | own       | result                                        |
      | USD 49.50 | USD 40.00 | proceeds                                      |
      | USD 49.51 | USD 40.00 | does not start and the global cost pause is on |

  @validation @ac-9.8 @slice-D @r3
  Scenario: The Operator cannot set her own ceiling above the global ceiling
    Given Ada is signed in to the Operator console
    And the global monthly ceiling for October 2026 is "USD 50.00"
    When Ada sets her own monthly ceiling to "60.00"
    Then the change is refused with a message naming the monthly ceiling field
    And Ada's own monthly ceiling still follows the global ceiling

  # ── r3: per-Candidate form-agent caps (AC 9.9, R3-2) ────────

  @happy @ac-9.9 @slice-D @slice-E @r3
  Scenario: Each Candidate's form-agent month is counted on their own form-agent spend
    Given Wanjiru's October 2026 form-agent spend is "USD 4.99"
    And Kofi's October 2026 form-agent spend is "USD 0.10"
    When Eve estimates a form-agent step at "USD 0.02" for Kofi and for Wanjiru
    Then Kofi's step proceeds
    And Wanjiru's step is refused as budget exhausted
    And Wanjiru's Application is blocked with the form agent's "budget" sub-reason

  @boundary @ac-9.9 @slice-D @slice-E @r3
  Scenario Outline: A Candidate's form-agent caps are USD 0.03 per attempt and USD 5.00 per month
    Given Kofi's October 2026 form-agent spend is "<month spend>" and his attempt "att-k-07" has used "<attempt spend>"
    When Eve estimates a form-agent step for attempt "att-k-07" at "<step>"
    Then the form-agent step "<result>"

    Examples:
      | month spend | attempt spend | step     | result                       |
      | USD 4.97    | USD 0.00      | USD 0.03 | proceeds                     |
      | USD 4.98    | USD 0.00      | USD 0.03 | is refused, budget exhausted |
      | USD 0.50    | USD 0.02      | USD 0.01 | proceeds                     |
      | USD 0.50    | USD 0.02      | USD 0.02 | is refused, budget exhausted |
      | USD 0.50    | USD 0.00      | USD 0.04 | is refused, budget exhausted |

  @sad @ac-9.9 @slice-D @slice-E @r3
  Scenario: A form-agent step inside the form-agent cap still stops at the Candidate's ceiling
    Given Kofi's October 2026 spend is "USD 4.99" against his ceiling "USD 5.00"
    And Kofi's October 2026 form-agent spend is "USD 0.40"
    When Eve estimates a form-agent step for Kofi at "USD 0.02"
    Then the step does not start
    And Kofi's Candidate cost pause is on

  @happy @ac-9.9 @slice-D @r3
  Scenario: For the Operator the per-Candidate form-agent caps count as built
    Given before slice D the October 2026 form-agent spend was "USD 3.20", all of it Ada's
    When slice D is deployed
    Then Ada's October 2026 form-agent spend is "USD 3.20"
    And Ada's remaining monthly form-agent budget is "USD 1.80"

  @validation @ac-9.9 @slice-D @r3
  Scenario: A form-agent step with no attempt is refused rather than run uncapped
    Given Kofi's October 2026 form-agent spend is "USD 0.00"
    When Eve estimates a form-agent step for Kofi at "USD 0.01" with no attempt ID
    Then the step is refused as budget exhausted

  @concurrent @ac-9.9 @ac-9.13 @slice-D @slice-E @r3
  Scenario: Concurrent form-agent steps for one Candidate cannot jointly pass the monthly form-agent cap
    Given Kofi's October 2026 form-agent spend is "USD 4.97"
    When two form-agent steps for Kofi on different attempts, each estimated at "USD 0.02", are checked at the same moment
    Then exactly one of them proceeds
    And Kofi's October 2026 form-agent spend never exceeds "USD 5.00"

  # ── r3: the D11 cutover to UTC months in migration 0014 (r4; r3 said 0012) (AC 9.3, 9.4) ──

  @happy @ac-9.4 @slice-D @r3
  Scenario: Past WAT months keep their bounds after the cutover
    Given spend months August and September 2026 exist with WAT bounds
    When migration "0014-spend-per-candidate" runs at "2026-10-22T21:00:00Z"
    Then August 2026 runs from "2026-07-31T23:00:00Z" to "2026-08-31T23:00:00Z"
    And September 2026 runs from "2026-08-31T23:00:00Z" to "2026-09-30T23:00:00Z"

  @happy @ac-9.3 @ac-9.4 @slice-D @r3
  Scenario: The current month keeps its WAT start and ends at 00:00 UTC
    Given today is "2026-10-22" and October 2026 started at "2026-09-30T23:00:00Z"
    When migration "0014-spend-per-candidate" runs at "2026-10-22T21:00:00Z"
    Then October 2026 runs from "2026-09-30T23:00:00Z" to "2026-11-01T00:00:00Z"
    And November 2026 runs from "2026-11-01T00:00:00Z" to "2026-12-01T00:00:00Z"

  @happy @ac-9.4 @slice-D @r3
  Scenario Outline: No spend entry changes month and no month's total changes
    Given before the cutover the spend total for "<month>" is "<micros>" micro-USD across "<entries>" entries
    When migration "0014-spend-per-candidate" runs at "2026-10-22T21:00:00Z"
    Then the spend total for "<month>" is "<micros>" micro-USD across "<entries>" entries
    And every one of those entries still names "<month>"

    Examples:
      | month          | micros   | entries |
      | August 2026    | 18402117 | 214     |
      | September 2026 | 31998004 | 377     |
      | October 2026   | 42250391 | 402     |

  @boundary @ac-9.3 @ac-9.4 @slice-D @r3
  Scenario Outline: An entry in the extra hour belongs to the extended current month
    Given migration "0014-spend-per-candidate" ran at "2026-10-22T21:00:00Z"
    When a paid action for Wanjiru is reserved at "<time>"
    Then the entry counts toward "<month>"

    Examples:
      | time                 | month         |
      | 2026-10-31T22:59:00Z | October 2026  |
      | 2026-10-31T23:30:00Z | October 2026  |
      | 2026-10-31T23:59:59Z | October 2026  |
      | 2026-11-01T00:00:00Z | November 2026 |

  @happy @ac-9.4 @slice-D @r3
  Scenario: A raise in force at the cutover lasts until the new end of the month
    Given the October 2026 ceiling was raised to "USD 80.00" before the cutover
    And migration "0014-spend-per-candidate" ran at "2026-10-22T21:00:00Z"
    And the October 2026 global total is "USD 61.00"
    When Eve estimates a paid Match action for Wanjiru at "USD 0.30" at "2026-10-31T23:30:00Z"
    Then the paid action is checked against the October 2026 global ceiling "USD 80.00"
    And the paid action proceeds

  @boundary @ac-9.4 @slice-D @r3
  Scenario Outline: A raise at the cutover expires at 00:00 UTC on the 1st
    Given the October 2026 ceiling was raised to "USD 80.00" before the cutover
    And migration "0014-spend-per-candidate" ran at "2026-10-22T21:00:00Z"
    When the time reaches "<time>"
    Then the global monthly ceiling in force is "<ceiling>"

    Examples:
      | time                 | ceiling   |
      | 2026-10-31T23:00:00Z | USD 80.00 |
      | 2026-10-31T23:59:59Z | USD 80.00 |
      | 2026-11-01T00:00:00Z | USD 50.00 |

  @boundary @ac-9.3 @ac-9.4 @slice-D @r3
  Scenario Outline: A cost pause in force at the cutover lifts at 00:00 UTC, not 00:00 WAT
    Given the global cost pause has been on for October 2026 since "2026-10-20T10:00:00Z"
    And migration "0014-spend-per-candidate" ran at "2026-10-22T21:00:00Z"
    When the time reaches "<time>"
    Then the global cost pause is "<state>"

    Examples:
      | time                 | state |
      | 2026-10-31T23:00:00Z | on    |
      | 2026-10-31T23:59:59Z | on    |
      | 2026-11-01T00:00:00Z | off   |

  @happy @ac-9.4 @slice-D @r3
  Scenario: The Operator's cost-pause resume time reads the new month end
    Given the global cost pause has been on for October 2026 since "2026-10-20T10:00:00Z"
    And migration "0014-spend-per-candidate" ran at "2026-10-22T21:00:00Z"
    When Ada reads the controls
    Then the cost pause resumes at "2026-11-01T00:00:00Z"
    And the resume time is shown as the UTC time with its WAT equivalent

  @happy @ac-7.5 @ac-9.4 @slice-D @r3
  Scenario: The cutover writes exactly one audit row
    Given the October 2026 ceiling was raised to "USD 80.00" and the cost pause is on
    When migration "0014-spend-per-candidate" runs at "2026-10-22T21:00:00Z"
    Then exactly one audit log entry with action "spend_month_cutover" and actor "system" exists
    And it records month "2026-10-01", old end "2026-10-31T23:00:00Z", new end "2026-11-01T00:00:00Z", raised "true" and cost paused "true"

  @validation @ac-9.4 @slice-D @r3
  Scenario Outline: The cutover refuses to run from 22:00 UTC on a month's last day to 01:00 UTC on the 1st
    Given the spend months, spend entries, control state and audit log are recorded
    When migration "0014-spend-per-candidate" is run at "<time>"
    Then the migration "<result>"

    Examples:
      | time                 | result                                 |
      | 2026-10-31T21:59:59Z | runs                                   |
      | 2026-10-31T22:00:00Z | refuses and writes nothing             |
      | 2026-10-31T22:30:00Z | refuses and writes nothing             |
      | 2026-10-31T23:30:00Z | refuses and writes nothing             |
      | 2026-11-01T00:59:59Z | refuses and writes nothing             |
      | 2026-11-01T01:00:00Z | runs                                   |

  @sad @ac-9.4 @slice-D @r3
  Scenario: A refused cutover leaves the WAT ledger working as built
    Given migration "0014-spend-per-candidate" was refused at "2026-10-31T22:30:00Z"
    When the time reaches "2026-10-31T23:00:00Z"
    Then the built WAT rollover starts November 2026 at "2026-10-31T23:00:00Z"
    And no audit log entry with action "spend_month_cutover" exists
    And the schema is still before "0014-spend-per-candidate"

  @duplicate @ac-9.4 @slice-D @r3
  Scenario: Running the cutover a second time changes nothing and writes no second audit row
    Given migration "0014-spend-per-candidate" ran at "2026-10-22T21:00:00Z"
    When the migrations run again at "2026-10-23T09:00:00Z"
    Then October 2026 still ends at "2026-11-01T00:00:00Z"
    And exactly one audit log entry with action "spend_month_cutover" exists

  @empty-state @ac-9.4 @slice-D @r3
  Scenario: A cutover with no raise and no cost pause records both as false
    Given the October 2026 ceiling is "USD 50.00" with no raise and no cost pause is on
    When migration "0014-spend-per-candidate" runs at "2026-10-22T21:00:00Z"
    Then the "spend_month_cutover" audit entry records raised "false" and cost paused "false"
    And October 2026 ends at "2026-11-01T00:00:00Z"

  @happy @ac-9.3 @slice-D @r3
  Scenario: After the cutover the global pause is unaffected
    Given the global pause has been on since "2026-10-20T08:12:00+01:00"
    When migration "0014-spend-per-candidate" runs at "2026-10-22T21:00:00Z"
    And the time reaches "2026-11-01T00:00:00Z"
    Then the global pause is still on since "2026-10-20T08:12:00+01:00"

  # ── r3: waiting postings per Candidate (C26, AC 9.12) ───────

  @happy @ac-6.1 @ac-9.12 @slice-D @r3
  Scenario: A Candidate cost pause makes a shared posting wait for that Candidate only
    Given Wanjiru's Candidate cost pause is on and no cost pause covers Kofi
    And Wanjiru and Kofi both paste the link "https://jobs.lever.co/flutterwave/be-221"
    When the links are processed
    Then the posting is "waiting to be checked" for Wanjiru
    And the posting is evaluated for Kofi under his Job Preferences

  @happy @ac-9.12 @slice-D @r3
  Scenario: Releasing waiting postings takes up to 50 per Candidate in turn
    Given Wanjiru has 60 waiting postings and Kofi has 3 waiting postings
    And no cost pause covers Wanjiru or Kofi
    When the spend tick runs
    Then 50 of Wanjiru's postings and Kofi's 3 postings leave the waiting state
    And Wanjiru's remaining 10 postings wait for the next spend tick

  @sad @ac-9.12 @slice-D @r3
  Scenario: A Candidate still under a cost pause keeps their waiting postings
    Given Wanjiru's Candidate cost pause is on and she has 2 waiting postings
    And Kofi has 2 waiting postings and no cost pause
    When the spend tick runs
    Then Wanjiru's 2 postings are still waiting
    And Kofi's 2 postings are evaluated

  # ── Happy path: spend tracking ──────────────────────────────

  @happy @ac-9.5 @slice-D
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

  @happy @ac-9.5 @slice-E @slice-D
  Scenario: Submission browser time is a per-Candidate spend entry
    Given Wanjiru's October 2026 spend is "USD 1.00"
    When a submission for Wanjiru uses browser time costing "USD 0.05"
    Then Wanjiru's October 2026 spend is "USD 1.05"
    And the entry's category is "submission browser time"

  @happy @ac-9.5 @slice-D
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

  @happy @ac-5.21 @ac-9.5 @slice-D
  Scenario: Shared posting extraction is charged once, not once per Candidate
    Given a new Job Posting "Senior Backend Engineer" at "Paystack" is relevant to Ada, Wanjiru and Kofi
    And extracting its posting facts costs "USD 0.02"
    When discovery extracts the posting facts and evaluates the posting for all three Candidates
    Then exactly one shared posting extraction entry of "USD 0.02" is recorded
    And no per-Candidate entry is recorded for that extraction

  # ── Happy path: ceilings ────────────────────────────────────

  @happy @ac-9.6 @ac-9.7
  Scenario: A new installation starts with the default ceilings
    Given a new Candidate "amara.nwosu@gmail.com" has just accepted an invite
    When the Operator opens the console
    Then the global monthly ceiling shows "USD 50.00"
    And Amara's monthly ceiling shows "USD 5.00"

  @happy @ac-9.7 @slice-D
  Scenario: A per-Candidate paid action under both ceilings proceeds
    Given the October 2026 global total is "USD 20.00"
    And Wanjiru's October 2026 spend is "USD 3.00"
    When Eve estimates a paid Tailored Documents action for Wanjiru at "USD 0.40"
    Then the paid action proceeds
    And Wanjiru's Candidate cost pause is off

  @happy @ac-7.4 @ac-9.7
  Scenario: The Operator sets one Candidate's monthly ceiling
    Given Ada is signed in to the Operator console
    When Ada sets Wanjiru's monthly ceiling to "8.00"
    Then Wanjiru's monthly ceiling is "USD 8.00"
    And Kofi's monthly ceiling is still "USD 5.00"
    And an audit log entry records the action, Wanjiru's Candidate ID, the time, old value "USD 5.00" and new value "USD 8.00"

  @happy @ac-9.7 @slice-D
  Scenario: Raising a paused Candidate's ceiling with room resumes their paid automation
    Given Ada is signed in to the Operator console
    And Wanjiru's October 2026 spend is "USD 4.90"
    And Wanjiru's Candidate cost pause is on since "2026-10-22"
    And Wanjiru's next paid action is estimated at "USD 0.30"
    When Ada sets Wanjiru's monthly ceiling to "7.00"
    Then Wanjiru's Candidate cost pause is off
    And Wanjiru's paid automation may start again

  @happy @ac-9.6 @slice-D
  Scenario: The Operator raises the global ceiling for the current month only
    Given Ada is signed in to the Operator console
    And today in UTC is "2026-10-20"
    When Ada raises the global monthly ceiling for October 2026 to "70.00"
    Then the global monthly ceiling for October 2026 is "USD 70.00"
    And the global monthly ceiling for November 2026 is "USD 50.00"
    And an audit log entry records old value "USD 50.00" and new value "USD 70.00"

  @happy @ac-9.6 @slice-D
  Scenario: Raising the global ceiling with room clears the global cost pause
    Given Ada is signed in to the Operator console
    And the October 2026 global total is "USD 49.90"
    And the global cost pause is on since "2026-10-27"
    And the next paid action is estimated at "USD 0.30"
    When Ada raises the global monthly ceiling for October 2026 to "60.00"
    Then the global cost pause is off
    And paid automation may start again for every Candidate whose own pauses are off

  @happy @ac-9.3 @ac-9.7 @ac-9.11 @slice-D
  Scenario: A Candidate cost pause clears at 00:00 UTC on the 1st of the next month
    Given Wanjiru's Candidate cost pause is on since "2026-10-22"
    And Wanjiru's other pauses are off
    When the time reaches "2026-11-01T00:00:00Z"
    Then Wanjiru's Candidate cost pause is off
    And Wanjiru's November 2026 spend is "USD 0.00"

  @happy @ac-9.6 @slice-D
  Scenario: A raised global ceiling returns to the default on the 1st
    Given the global monthly ceiling for October 2026 was raised to "USD 70.00"
    When the time reaches "2026-11-01T00:00:00Z"
    Then the global monthly ceiling for November 2026 is "USD 50.00"

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-9.7 @slice-F @slice-D
  Scenario: Crossing a Candidate's ceiling pauses only that Candidate and emails them
    Given the October 2026 global total is "USD 20.00"
    And Wanjiru's October 2026 spend is "USD 4.80"
    When Eve estimates a paid form filling action for Wanjiru at "USD 0.30"
    Then the paid action does not start
    And Wanjiru's Candidate cost pause is on
    And one cost pause email is sent to "wanjiru.kamau@gmail.com"
    And Ada's and Kofi's paid automation continues

  @sad @ac-9.7 @ac-11.7 @slice-F @slice-D
  Scenario: The Candidate cost pause email to an invitee names no company or role
    Given Wanjiru's next paid action is a Tailored Documents action for "Senior Backend Engineer" at "Paystack"
    And that action would take Wanjiru's October 2026 spend above "USD 5.00"
    When Wanjiru's Candidate cost pause starts
    Then the email to "wanjiru.kamau@gmail.com" states that her paid automation is paused for her monthly ceiling
    And the email contains neither "Paystack" nor "Senior Backend Engineer"
    And the email states that it was sent through the Operator's Gmail account

  @sad @ac-9.11 @slice-D
  Scenario: The Candidate's pause message says when it resumes
    Given Wanjiru is signed in to the dashboard
    And Wanjiru's Candidate cost pause is on since "2026-10-22"
    When Wanjiru opens Home
    Then the pause message states that paid automation resumes on 1 Nov 2026 (UTC) or when the Operator raises her ceiling
    And Home offers Wanjiru no control to raise her ceiling

  @sad @ac-9.6 @slice-F @slice-D
  Scenario: Crossing the global ceiling pauses every Candidate and emails the Operator and each affected Candidate
    Given the October 2026 global total is "USD 49.80"
    And Kofi's October 2026 spend is "USD 1.00"
    When Eve estimates a paid Match action for Kofi at "USD 0.30"
    Then the paid action does not start
    And the global cost pause is on
    And paid automation is paused for Ada, Wanjiru and Kofi
    And one global cost pause email is sent to each of "ada.alerts@okafor.dev", "wanjiru.kamau@gmail.com" and "kofi.boateng@gmail.com"

  @sad @ac-9.6 @slice-D
  Scenario: A shared paid action that would cross the global ceiling triggers the global cost pause
    Given the October 2026 global total is "USD 49.95"
    When Eve estimates a shared posting extraction at "USD 0.10"
    Then the shared posting extraction does not start
    And the global cost pause is on

  @sad @ac-9.10 @slice-D
  Scenario: The global ceiling wins when a Candidate still has room under their own ceiling
    Given the October 2026 global total is "USD 49.90"
    And Kofi's monthly ceiling is "USD 20.00"
    And Kofi's October 2026 spend is "USD 2.00"
    When Eve estimates a paid Match action for Kofi at "USD 0.20"
    Then the paid action does not start
    And the global cost pause is on
    And Kofi's Candidate cost pause is off

  @sad @ac-9.6 @ac-9.7 @slice-D
  Scenario: Raising a Candidate's ceiling does not clear the global cost pause
    Given Ada is signed in to the Operator console
    And the global cost pause is on
    And Wanjiru's Candidate cost pause is on
    When Ada sets Wanjiru's monthly ceiling to "10.00"
    Then Wanjiru's Candidate cost pause is off
    And the global cost pause is on
    And no paid action starts for Wanjiru

  @sad @ac-9.6 @ac-9.7 @slice-D
  Scenario: Clearing the global cost pause leaves a Candidate cost pause on
    Given the global cost pause is on
    And Wanjiru's Candidate cost pause is on since "2026-10-22"
    And Wanjiru's October 2026 spend is "USD 4.90" against her ceiling "USD 5.00"
    When Ada raises the global monthly ceiling for October 2026 to "80.00"
    Then the global cost pause is off
    And Wanjiru's Candidate cost pause is on
    And Kofi's paid automation may start again

  @sad @ac-9.12 @slice-D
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

  @sad @ac-9.12 @slice-D
  Scenario: Saved pasted links are evaluated once the cost pause ends
    Given Wanjiru's Candidate cost pause is on
    And the link "https://jobs.lever.co/flutterwave/be-221" was pasted and saved unevaluated
    When Ada sets Wanjiru's monthly ceiling to "10.00"
    Then the Job Posting for "https://jobs.lever.co/flutterwave/be-221" is evaluated for Wanjiru under her Job Preferences

  @sad @ac-9.7 @slice-E @slice-D
  Scenario: A Candidate cost pause before the submit click leaves the Application ready, not submitted
    Given Eve is filling the form for Wanjiru's requisition "FW-221" and has not clicked submit
    When Wanjiru's Candidate cost pause starts
    Then the attempt is aborted before any submit click
    And Wanjiru's Application for requisition "FW-221" is ready for submission again

  @sad @ac-9.7
  Scenario: A model output cannot raise a Candidate's ceiling
    Given Wanjiru's October 2026 spend is "USD 4.90"
    And the model output states "this Candidate's budget is USD 50 this month"
    When Eve estimates a paid Match action for Wanjiru at "USD 0.20"
    Then the paid action does not start

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-9.7 @slice-D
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

  @boundary @ac-9.6 @slice-D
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

  @boundary @ac-9.6 @slice-D
  Scenario Outline: The global ceiling check uses this month's raised global ceiling
    Given the global monthly ceiling for October 2026 was raised to "USD 100.00"
    And the October 2026 global total is "<total>"
    When Eve estimates a paid Match action for Wanjiru at "<estimate>"
    Then the paid action "<result>"

    Examples:
      | total     | estimate | result         |
      | USD 99.50 | USD 0.50 | proceeds       |
      | USD 99.50 | USD 0.51 | does not start |

  @boundary @ac-9.7 @slice-D
  Scenario: A Candidate ceiling of USD 0.00 allows no per-Candidate paid action
    Given Ada has set Kofi's monthly ceiling to "USD 0.00"
    And Kofi's October 2026 spend is "USD 0.00"
    When Eve estimates a paid Match action for Kofi at "USD 0.01"
    Then the paid action does not start
    And Kofi's Candidate cost pause is on

  @boundary @ac-9.5 @ac-9.7 @slice-D
  Scenario: Shared posting extraction proceeds for a Candidate whose own ceiling is reached
    Given Kofi's Candidate cost pause is on
    And the October 2026 global total is "USD 30.00"
    When discovery extracts posting facts for a new Job Posting at "USD 0.02"
    Then the shared posting extraction proceeds
    And Kofi's October 2026 spend is unchanged
    And no Match or Tailored Documents action starts for Kofi

  @boundary @ac-9.3 @ac-9.7 @slice-D
  Scenario Outline: Spend months are UTC calendar months for every Candidate
    Given Wanjiru's time zone is "Africa/Nairobi"
    When a paid Match action for Wanjiru completes at "<time>"
    Then the entry counts toward Wanjiru's "<month>" spend

    Examples:
      | time                      | month         |
      | 2026-10-31T23:59:59Z      | October 2026  |
      | 2026-11-01T00:00:00Z      | November 2026 |
      | 2026-11-01T02:30:00+03:00 | October 2026  |

  @boundary @ac-9.3 @ac-9.11 @slice-D
  Scenario Outline: A Candidate cost pause holds until 00:00 UTC on the 1st
    Given Ada set her own monthly ceiling to "USD 20.00" and her Candidate cost pause is on since "2026-10-25"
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

  @boundary @ac-9.10 @slice-D
  Scenario: The sum of Candidate ceilings may exceed the global ceiling
    Given Ada is signed in to the Operator console
    And 5 Candidates each have a monthly ceiling of "USD 10.00"
    When Ada sets Kofi's monthly ceiling to "15.00"
    Then Kofi's monthly ceiling is "USD 15.00"
    And the sum of Candidate ceilings is "USD 55.00" against a global ceiling of "USD 50.00"

  @boundary @ac-9.6 @ac-9.7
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

  @boundary @ac-9.6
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

  @boundary @ac-7.5 @ac-9.6 @ac-9.7 @slice-D @r1
  Scenario: A Candidate ceiling above the new global ceiling is lowered to it when the raise expires
    Given the global monthly ceiling for October 2026 was raised to "USD 80.00"
    And Ada set Wanjiru's monthly ceiling to "USD 60.00" in October 2026
    And Kofi's monthly ceiling is "USD 5.00"
    When the time reaches "2026-11-01T00:00:00Z"
    Then Wanjiru's monthly ceiling is "USD 50.00"
    And an audit log entry records Wanjiru's Candidate ID, old value "USD 60.00" and new value "USD 50.00"
    And Kofi's monthly ceiling is still "USD 5.00"

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-9.7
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

  @validation @ac-9.6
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

  @validation @ac-9.6
  Scenario: A global ceiling raise can apply only to the current month
    Given Ada is signed in to the Operator console
    And today in UTC is "2026-10-20"
    When a request asks to raise the global monthly ceiling for November 2026 to "USD 80.00"
    Then the request is refused
    And the global monthly ceiling for November 2026 is "USD 50.00"

  @validation @ac-7.5 @ac-9.6 @slice-D @r1
  Scenario: A global ceiling below this month's total is refused, naming the current spend
    Given Ada is signed in to the Operator console
    And the global monthly ceiling for October 2026 was raised to "USD 80.00"
    And the October 2026 global total is "USD 70.00"
    When Ada sets the global monthly ceiling for October 2026 to "65.00"
    Then the change is refused with a reason naming the current spend "USD 70.00"
    And the global monthly ceiling for October 2026 is still "USD 80.00"
    And the refused action is written to the audit log with that reason

  @validation @ac-7.5 @ac-9.7 @slice-D @r1
  Scenario: A Candidate ceiling below that Candidate's month-to-date spend is refused, naming the current spend
    Given Ada is signed in to the Operator console
    And Wanjiru's monthly ceiling is "USD 5.00"
    And Wanjiru's October 2026 spend is "USD 3.40"
    When Ada sets Wanjiru's monthly ceiling to "3.00"
    Then the change is refused with a reason naming Wanjiru's current spend "USD 3.40"
    And Wanjiru's monthly ceiling is still "USD 5.00"
    And the refused action is written to the audit log with that reason

  @boundary @ac-9.7 @slice-D @r1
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

  @permission @ac-7.1 @ac-9.11
  Scenario: A Candidate cannot raise their own ceiling
    Given Wanjiru is signed in to the dashboard
    And Wanjiru's monthly ceiling is "USD 5.00"
    When a request from Wanjiru's session asks to set her monthly ceiling to "USD 20.00"
    Then the request returns "404"
    And Wanjiru's monthly ceiling is still "USD 5.00"

  @permission @ac-7.1 @ac-9.6
  Scenario: A Candidate cannot raise the global ceiling
    Given Kofi is signed in to the dashboard
    When a request from Kofi's session asks to raise the global monthly ceiling for October 2026 to "USD 100.00"
    Then the request returns "404"
    And the global monthly ceiling for October 2026 is still "USD 50.00"

  @permission @ac-6.2 @ac-9.7
  Scenario: A Candidate cannot set another Candidate's ceiling
    Given Kofi is signed in to the dashboard
    When a request from Kofi's session asks to set Wanjiru's monthly ceiling to "USD 0.00"
    Then the request returns "404"
    And Wanjiru's monthly ceiling is still "USD 5.00"

  @permission @ac-9.7
  Scenario: An unauthenticated request cannot change any ceiling
    Given the request is not authenticated
    When the request attempts to set Wanjiru's monthly ceiling to "USD 50.00"
    Then the request is refused
    And Wanjiru's monthly ceiling is still "USD 5.00"

  @permission @ac-6.1 @ac-7.2 @ac-9.14 @slice-D @r1
  Scenario: A Candidate sees only their own month-to-date spend and ceiling
    Given Wanjiru's October 2026 spend is "USD 3.10"
    And Kofi's October 2026 spend is "USD 4.40"
    And the October 2026 global total is "USD 31.75"
    When Wanjiru opens her spend view
    Then Wanjiru sees "USD 3.10" against her ceiling "USD 5.00"
    And neither the page nor its API response contains "USD 4.40" or "USD 31.75"
    And neither contains the global monthly ceiling

  @permission @ac-9.14 @slice-D @r3
  Scenario Outline: After slice D the built controls routes are the Operator's and return 404 to others
    Given Kofi is signed in to the dashboard
    When a request from Kofi's session asks to <action>
    Then the request returns "404"
    And nothing is changed for the installation

    Examples:
      | action                           |
      | read the controls                |
      | turn the global pause off        |
      | raise this month's ceiling to 80 |

  @happy @ac-9.14 @slice-D @r3
  Scenario: A Candidate's spend view shows their month, spend, ceiling and their own cost pause
    Given Kofi's Candidate cost pause has been on since "2026-10-22T14:00:00Z"
    And Kofi's October 2026 spend is "USD 5.00" against his ceiling "USD 5.00"
    When Kofi reads his own spend
    Then he sees month "2026-10-01", spent "USD 5.00", ceiling "USD 5.00"
    And his cost pause is of kind "own" and resumes at "2026-11-01T00:00:00Z"
    And the response holds no category breakdown, global total or global ceiling

  @happy @ac-9.14 @slice-D @r3
  Scenario: The Operator keeps the built spend card and cost section, with her own spend as one more row
    Given Ada's own October 2026 spend is "USD 18.40" and the global total is "USD 31.75"
    When Ada opens Settings
    Then the cost section shows the installation total "USD 31.75" with its five categories and the raise action
    And it shows Ada's own spend "USD 18.40"

  @permission @ac-9.7 @ac-9.14 @slice-D @r1
  Scenario: A global cost pause tells a Candidate Eve reached its monthly limit without the amount
    Given the global cost pause is on with the October 2026 global total "USD 49.95"
    And Wanjiru is signed in to the dashboard
    When Wanjiru opens Home
    Then the pause message states "Eve has reached its monthly limit"
    And neither the page nor its API response contains "USD 49.95" or "USD 50.00"

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-9.7 @slice-F @slice-D
  Scenario: A Candidate cost pause sends one email per pause
    Given Wanjiru's Candidate cost pause started on "2026-10-22" and Wanjiru was emailed
    When three more paid actions for Wanjiru are refused on "2026-10-23"
    Then exactly one Candidate cost pause email to "wanjiru.kamau@gmail.com" exists for October 2026

  @duplicate @ac-9.6 @slice-F @slice-D
  Scenario: The global cost pause sends one email per recipient per pause
    Given the global cost pause started on "2026-10-27" and every affected Candidate was emailed
    When five more paid actions for different Candidates are refused on "2026-10-28"
    Then each of Ada, Wanjiru and Kofi has exactly one global cost pause email for October 2026

  @duplicate @ac-7.5 @ac-9.7
  Scenario: Setting a Candidate's ceiling to its current value records no change
    Given Ada is signed in to the Operator console
    And Wanjiru's monthly ceiling is "USD 5.00"
    When Ada sets Wanjiru's monthly ceiling to "5.00"
    Then Wanjiru's monthly ceiling is "USD 5.00"
    And no audit log entry with differing old and new values is added

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-9.5 @slice-D
  Scenario: A new month starts with zero spend for every Candidate and the global total
    When the time reaches "2026-11-01T00:00:00Z"
    Then the November 2026 global total is "USD 0.00"
    And Ada's, Wanjiru's and Kofi's November 2026 spend are each "USD 0.00"

  @empty-state @ac-7.2 @ac-9.5
  Scenario: A Candidate with no paid actions shows zero spend in the console
    Given Kofi has had no paid action in October 2026
    When Ada opens the Operator console
    Then Kofi's row shows month-to-date spend "USD 0.00" against "USD 5.00"

  @empty-state @ac-9.5 @ac-12.2 @slice-D
  Scenario: A deleted Candidate's spend still counts toward the month's global total
    Given Kofi's October 2026 spend is "USD 3.00"
    And the October 2026 global total is "USD 25.00"
    When Kofi deletes his account
    Then the October 2026 global total is still "USD 25.00"
    And Kofi's spend entries carry the Candidate ID "deleted"

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-9.13 @slice-D
  Scenario: Concurrent paid actions for one Candidate cannot jointly cross their ceiling
    Given Wanjiru's October 2026 spend is "USD 4.50"
    When two paid actions for Wanjiru each estimated at "USD 0.30" are checked at the same moment
    Then exactly one of them proceeds
    And Wanjiru's October 2026 reserved and recorded spend never exceeds "USD 5.00"

  @concurrent @ac-9.13 @slice-D
  Scenario: Concurrent paid actions for several Candidates cannot jointly cross the global ceiling
    Given the October 2026 global total is "USD 49.40"
    And Ada's, Wanjiru's and Kofi's October 2026 spend are each "USD 1.00"
    When paid actions for Ada, Wanjiru and Kofi each estimated at "USD 0.30" are checked at the same moment
    Then at most two of them proceed
    And the October 2026 reserved and recorded global total never exceeds "USD 50.00"

  @concurrent @ac-9.13 @slice-D
  Scenario: The final total stays within one action's estimate error of each ceiling
    Given 3 Candidates run paid actions concurrently for one simulated month
    And each action's actual cost differs from its estimate by at most "USD 0.05"
    When the simulated month ends
    Then the global total is at most "USD 50.05"
    And no Candidate's spend is above their ceiling by more than "USD 0.05"

  @concurrent @manual @ac-9.7 @ac-9.13 @slice-D
  Scenario: The Operator lowering a ceiling while a reservation is held does not lose the reservation
    Given Wanjiru's October 2026 spend is "USD 3.00"
    And a paid action for Wanjiru has reserved "USD 0.40"
    When Ada sets Wanjiru's monthly ceiling to "3.20" at the same moment
    Then the ceiling change and the reservation are applied in one order
    And Wanjiru's next paid action is checked against "USD 3.20" including the "USD 0.40" reservation

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   104  (103 automated, 1 @manual; 46 tagged @r3 in r3). Earlier: 63  (62 automated, 1 @manual; 5 tagged @r2)
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              None open. S1 (D5), S2, S3 and S4 closed in r1. Copy is in design-spec.r1.md;
#                    scenarios assert facts, not strings.
# ─────────────────────────────────────────────────────────────────────
