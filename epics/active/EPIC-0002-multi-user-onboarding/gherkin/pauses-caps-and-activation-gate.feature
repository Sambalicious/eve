# Source: EPIC-0002 prd.r1.md and architecture.r1.md — User stories 7, 8; Acceptance criteria 10.1–10.5 (with 4.13, 6.5, 7.4, 2.8)
# AC IDs are <section>.<position> in the PRD's acceptance criteria (10.2 = second bullet of section 10).
# Personas:
#   Operator and Candidate: Ada Okafor, "ada.okafor@gmail.com", time zone Africa/Lagos (UTC+1, no DST), cap 5.
#   Invitee Candidate: Wanjiru Kamau, "wanjiru.kamau@gmail.com", time zone Africa/Nairobi (UTC+3, no DST), cap 3.
#   Invitee Candidate: Daniel Reyes, "daniel.reyes@gmail.com", time zone America/New_York
#     (UTC-4 until 2026-11-01T02:00 local, then UTC-5), cap 2.
# "Cap day" = the calendar day 00:00–23:59:59 in the Candidate's current Job Preferences time zone.
# The EPIC-0001 cap rules (Uncertain Submissions, carry-over, Manual Applications) apply per Candidate
# with "WAT day" read as "the Candidate's cap day".
# r1 (O6/P4): three pauses per Candidate, each lifted only by its owner:
#   Candidate pause (the Candidate's own control; only that Candidate lifts it),
#   Operator pause (the Operator's pause on that Candidate; only the Operator lifts it),
#   consent pause (set when a newer consent text exists; accepting that text lifts it).
# Plus the global pause (Operator, all Candidates) and the two cost pauses in spend-ceilings.feature.
# Automation runs for a Candidate only when none of these applies.
# r1 (P1, architecture.r1.md): one dispatcher picks each submission. Eligible Candidates are those
#   with a queued submission ticket, the gate passed, no pause applying, terms approved and today's
#   count below their cap. The one with the oldest last served time goes next (never served first).
#   A capped Candidate keeps their last served time. There is no global daily submission cap.
# r1 (P3): each submission keeps the cap day it was counted under. Cap checks use today's date in the
#   current time zone. At most one time zone change per 24 hours.
# r1 (P2, P5) confirmed as assumed. Copy is in design-spec.r1.md; scenarios assert state, not strings.
# Submission, the Activation Gate and the cap are EPIC-0001 slice 5; the daily summary is slice 6;
# pauses are slice 7. Tagged accordingly.

Feature: Pauses, caps and the Activation Gate per Candidate
  As a Candidate
  I want my own pause, my own daily cap in my own time zone and my own Activation Gate
  So that Eve submits for me at my pace and only after I have checked its work

  Background:
    Given Ada is the Operator and a Candidate
    And Wanjiru and Daniel are active Candidates who have completed onboarding
    And every Candidate has approved the current AI provider terms record
    And no cost pause is on

  # ── Happy path: pauses ──────────────────────────────────────

  @happy @ac-10.1 @depends-on-epic-0001-slice-7
  Scenario Outline: A Candidate's pause stops their own automated activity within 1 minute
    Given Wanjiru's Candidate pause is off
    And <activity> is in progress for Wanjiru
    When Wanjiru turns her Candidate pause on at "2026-10-20T09:00:00Z"
    Then <activity> for Wanjiru has stopped by "2026-10-20T09:01:00Z"

    Examples:
      | activity                       |
      | discovery evaluation           |
      | document generation            |
      | submission                     |

  @happy @ac-10.1 @depends-on-epic-0001-slice-7
  Scenario: A Candidate's pause leaves other Candidates' automation running
    Given document generation is in progress for Ada and for Daniel
    When Wanjiru turns her Candidate pause on at "2026-10-20T09:00:00Z"
    Then document generation for Ada is still running at "2026-10-20T09:01:00Z"
    And document generation for Daniel is still running at "2026-10-20T09:01:00Z"

  @happy @ac-10.1 @ac-7.4 @depends-on-epic-0001-slice-7
  Scenario Outline: The Operator's global pause stops every Candidate's automation within 1 minute
    Given the global pause is off
    And <activity> is in progress for Ada, Wanjiru and Daniel
    When Ada turns the global pause on at "2026-10-20T09:00:00Z"
    Then <activity> has stopped for Ada, Wanjiru and Daniel by "2026-10-20T09:01:00Z"

    Examples:
      | activity             |
      | discovery evaluation |
      | document generation  |
      | submission           |

  @happy @ac-10.1 @depends-on-epic-0001-slice-7
  Scenario: Turning a Candidate's pause off resumes their automation without the Activation Gate again
    Given Wanjiru's Activation Gate passed on "2026-10-18T11:00:00+03:00"
    And Wanjiru's Candidate pause is on
    And the global pause is off
    When Wanjiru turns her Candidate pause off
    Then Wanjiru's automatic submission is enabled
    And Wanjiru's Activation Gate passed timestamp is still "2026-10-18T11:00:00+03:00"

  @happy @ac-10.1 @ac-7.4 @depends-on-epic-0001-slice-7 @r1
  Scenario: The Operator pauses one Candidate's automation from the console
    Given Ada is signed in to the Operator console
    And no pause applies to Daniel
    When Ada pauses Daniel's automation
    Then the Operator pause on Daniel is on
    And Daniel's Candidate pause is still off
    And an audit log entry records the action, Daniel's Candidate ID, the time, old value "off" and new value "on"
    And Daniel can read that audit entry about himself

  @sad @ac-10.1 @depends-on-epic-0001-slice-7 @r1
  Scenario: A Candidate cannot lift the Operator's pause on them
    Given the Operator pause on Daniel is on
    And Daniel is signed in to the dashboard
    When a request from Daniel's session asks to lift the Operator pause on him
    Then the request is refused
    And the Operator pause on Daniel is still on
    And no automation runs for Daniel

  @sad @ac-10.1 @depends-on-epic-0001-slice-7 @r1
  Scenario: The Operator cannot lift a Candidate's own pause
    Given Daniel's Candidate pause is on
    And Ada is signed in to the Operator console
    When a request from Ada's session asks to lift Daniel's Candidate pause
    Then the request is refused
    And Daniel's Candidate pause is still on

  @happy @ac-10.1 @depends-on-epic-0001-slice-7 @r1
  Scenario: Automation resumes only after both the Candidate and the Operator lift their own pauses
    Given Daniel's Candidate pause is on
    And the Operator pause on Daniel is on
    When Ada lifts the Operator pause on Daniel
    Then no automation runs for Daniel
    When Daniel lifts his Candidate pause
    Then Daniel's automation may run

  @sad @ac-3.2 @ac-10.1 @depends-on-epic-0001-slice-7 @r1
  Scenario: A consent pause holds automation until the Candidate accepts the new consent text
    Given Wanjiru accepted consent text version 1
    And consent text version 2 has been published
    Then the consent pause applies to Wanjiru
    And no automation runs for Wanjiru
    When Wanjiru accepts consent text version 2
    Then the consent pause no longer applies to Wanjiru

  @sad @ac-3.2 @ac-10.1 @depends-on-epic-0001-slice-7 @r1
  Scenario: Neither the Candidate pause control nor the Operator can lift a consent pause
    Given the consent pause applies to Wanjiru
    When Wanjiru turns her Candidate pause off
    And Ada lifts any Operator pause on Wanjiru
    Then the consent pause still applies to Wanjiru
    And no automation runs for Wanjiru

  @happy @ac-10.1 @depends-on-epic-0001-slice-7 @r1
  Scenario: The dashboard shows which pauses apply and who can lift each
    Given Daniel's Candidate pause is on
    And the Operator pause on Daniel is on
    When Daniel opens Home
    Then Home lists the Candidate pause as liftable by Daniel
    And Home lists the Operator pause as liftable only by the Operator

  @happy @ac-10.1 @depends-on-epic-0001-slice-7 @r1
  Scenario Outline: Links pasted during a Candidate or Operator pause are evaluated and queued, then submitted after the pauses lift
    Given <pause> is on
    And Wanjiru's Activation Gate has passed
    When Wanjiru pastes the link "https://jobs.lever.co/flutterwave/be-221" for an eligible strong-Match posting
    Then the posting is evaluated for Wanjiru under her Job Preferences
    And it is queued for Wanjiru and not submitted while <pause> is on

    Examples:
      | pause                         |
      | Wanjiru's Candidate pause     |
      | the Operator pause on Wanjiru |

  # ── Happy path: daily cap ───────────────────────────────────

  @happy @ac-10.2 @ac-4.13 @depends-on-epic-0001-slice-5
  Scenario: The last automatic submission within a Candidate's own cap starts
    Given Wanjiru's Activation Gate has passed and her automatic submission is enabled
    And Wanjiru's daily cap is 3
    And today in "Africa/Nairobi" is "2026-10-20"
    And Wanjiru's automatic submission count for "2026-10-20" is 2
    When Eve attempts an automatic submission for Wanjiru's requisition "FW-221"
    Then the submission starts

  @happy @ac-10.2 @ac-6.5 @depends-on-epic-0001-slice-5
  Scenario: Each Candidate's cap counts only their own submissions
    Given Ada's and Wanjiru's Activation Gates have passed and automatic submission is enabled for both
    And Ada's automatic submission count for "2026-10-20" in "Africa/Lagos" is 5
    And Wanjiru's automatic submission count for "2026-10-20" in "Africa/Nairobi" is 0
    When Eve attempts an automatic submission for Wanjiru's requisition "FW-221"
    Then the submission starts
    And Ada's automatic submission count for "2026-10-20" is still 5

  @happy @ac-10.2 @depends-on-epic-0001-slice-5
  Scenario: A Candidate's Manual Application does not count toward their cap
    Given Wanjiru's automatic submission count for "2026-10-20" is 1
    When Wanjiru records a Manual Application for requisition "W-12" at "Andela" on "2026-10-20"
    Then Wanjiru's automatic submission count for "2026-10-20" is still 1

  @happy @ac-10.2 @depends-on-epic-0001-slice-5
  Scenario: A posting refused by a Candidate's cap carries to that Candidate's next day
    Given Wanjiru's daily cap is 3
    And today in "Africa/Nairobi" is "2026-10-20"
    And Wanjiru's automatic submission count for "2026-10-20" is 3
    When Eve attempts an automatic submission for Wanjiru's requisition "FW-221"
    Then the submission does not start
    And Wanjiru's posting for requisition "FW-221" is queued for her cap day "2026-10-21"
    And no other Candidate's queue changes

  @happy @ac-10.2 @depends-on-epic-0001-slice-5
  Scenario: A later-confirmed Uncertain Submission counts against the Candidate's own submission day
    Given Daniel's daily cap is 2
    And Daniel's Uncertain Submission for requisition "NY-88" was submitted at "2026-10-20T21:00:00-04:00"
    And Daniel's automatic submission count for "2026-10-20" is 2
    When Daniel marks it confirmed at "2026-10-21T08:00:00-04:00"
    Then Daniel's automatic submission count for "2026-10-20" is 3
    And Daniel's automatic submission count for "2026-10-21" is unchanged

  # ── Happy path: Activation Gate ─────────────────────────────

  @happy @ac-10.3 @depends-on-epic-0001-slice-5
  Scenario: A Candidate passes their own Activation Gate with their own five samples
    Given Wanjiru's Career Profile is approved
    And Wanjiru has marked her existing-applications step complete
    And 4 of Wanjiru's samples have been approved
    When Wanjiru approves a 5th sample on "2026-10-21" at 14:30 in "Africa/Nairobi"
    Then Wanjiru's Activation Gate is recorded as passed with the timestamp "2026-10-21T14:30:00+03:00"
    And Wanjiru can turn on automatic submission

  @happy @ac-10.3 @depends-on-epic-0001-slice-5
  Scenario: One Candidate passing the gate enables automatic submission for that Candidate only
    Given Daniel's Activation Gate has not passed
    When Wanjiru's Activation Gate passes and she turns on automatic submission
    Then Wanjiru's automatic submission is enabled
    And Daniel's automatic submission stays disabled
    And Eve refuses and logs an automatic submission attempt for Daniel

  @happy @ac-10.3 @ac-1.3 @depends-on-epic-0001-slice-5
  Scenario: The Operator's carried-over gate progress stays separate from invitees'
    Given Ada's Activation Gate is pending with 3 samples counted after migration
    And Wanjiru has 0 approved samples
    When Wanjiru approves her first sample and it becomes a Confirmed Submission
    Then Wanjiru's approved sample count is 1
    And Ada's approved sample count is still 3

  # ── Happy path: daily summary ───────────────────────────────

  @happy @ac-10.4 @depends-on-epic-0001-slice-6
  Scenario Outline: The daily summary goes out once per calendar day in each Candidate's time zone
    Given the shared fetch ran at "2026-10-20T07:00:00Z"
    And each Candidate's evaluation and submissions for their day "2026-10-20" have finished
    When the daily summaries for "2026-10-20" are sent
    Then exactly one daily summary for "2026-10-20" goes to "<email>"
    And it is sent no earlier than the end of that Candidate's evaluation and submissions

    Examples:
      | email                   |
      | ada.okafor@gmail.com    |
      | wanjiru.kamau@gmail.com |
      | daniel.reyes@gmail.com  |

  @happy @ac-10.4 @depends-on-epic-0001-slice-6
  Scenario: A Candidate's daily summary waits for their own submissions to finish
    Given Ada's evaluation and submissions for "2026-10-20" finished at "2026-10-20T08:10:00Z"
    And Wanjiru's submissions for "2026-10-20" are still running at "2026-10-20T08:30:00Z"
    When the time reaches "2026-10-20T08:30:00Z"
    Then Ada's daily summary for "2026-10-20" has been sent
    And Wanjiru's daily summary for "2026-10-20" has not been sent

  # ── Happy path: shared browser capacity ─────────────────────

  @happy @ac-10.5 @depends-on-epic-0001-slice-5
  Scenario: Submissions run one at a time across the server
    Given Ada, Wanjiru and Daniel each have 2 postings queued for automatic submission
    When the submission worker runs
    Then at most one submission browser session is active at any moment

  @happy @ac-10.5 @depends-on-epic-0001-slice-5 @r1
  Scenario: The Candidate served longest ago goes next
    Given Ada, Wanjiru and Daniel are each eligible with queued submission tickets
    And Ada was last served at "2026-10-20T09:10:00Z"
    And Wanjiru was last served at "2026-10-20T08:40:00Z"
    And Daniel was last served at "2026-10-20T09:00:00Z"
    When the dispatcher picks the next submission
    Then it picks one of Wanjiru's tickets
    And Wanjiru's last served time becomes the time of that pick

  @happy @ac-10.5 @depends-on-epic-0001-slice-5 @r1
  Scenario: A Candidate never served goes before every Candidate already served
    Given Ada was last served at "2026-10-20T08:00:00Z" and has queued tickets
    And Daniel has never been served and has 1 queued ticket
    When the dispatcher picks the next submission
    Then it picks Daniel's ticket

  @happy @ac-10.5 @depends-on-epic-0001-slice-5 @r1
  Scenario: A long queue does not starve Candidates with one queued posting each
    Given Ada has 10 queued tickets, Wanjiru has 1 and Daniel has 1
    And none of them has been served today and their caps are 5, 3 and 2
    And Ada's last served time is the oldest, then Wanjiru's, then Daniel's
    When the dispatcher picks the next 5 submissions
    Then the service order is Ada, Wanjiru, Daniel, Ada, Ada

  @happy @ac-10.5 @depends-on-epic-0001-slice-5 @r1
  Scenario: Within one Candidate, the ticket is chosen by that Candidate's ranking
    Given Wanjiru is picked by the dispatcher
    And Wanjiru's queued tickets are a tier 2 posting enqueued at "2026-10-20T08:00:00Z" and a tier 1 posting enqueued at "2026-10-20T09:00:00Z"
    When the dispatcher picks Wanjiru's ticket
    Then it picks the tier 1 posting

  @sad @ac-10.2 @ac-10.5 @depends-on-epic-0001-slice-5 @r1
  Scenario: A Candidate at their cap sits out while others are served
    Given Ada has 10 queued tickets and her daily cap is set to 2 for this test
    And Wanjiru and Daniel each have 1 queued ticket
    And Ada has already had 2 automatic submissions today
    When the dispatcher picks the next 2 submissions
    Then Wanjiru and Daniel are each served once
    And Ada's tickets stay queued

  @boundary @ac-10.2 @ac-10.5 @depends-on-epic-0001-slice-5 @r1
  Scenario: A capped Candidate keeps their place and is first when their day rolls over
    Given Wanjiru reached her cap of 3 on her day "2026-10-20" with her last served time "2026-10-20T14:00:00Z"
    And Ada and Daniel were each served after "2026-10-20T14:00:00Z"
    And Ada, Wanjiru and Daniel all have queued tickets and none is at their cap
    When Wanjiru's day "2026-10-21" starts in "Africa/Nairobi" and the dispatcher picks the next submission
    Then it picks one of Wanjiru's tickets

  @happy @ac-10.5 @depends-on-epic-0001-slice-5 @r1
  Scenario: No global daily submission cap limits the server
    Given 10 Candidates each have a daily cap of 5 and at least 5 queued tickets
    When every Candidate's day passes with the dispatcher running
    Then each Candidate gets up to 5 automatic submissions
    And the server total of 50 automatic submissions is not refused by any server-wide daily limit

  @sad @ac-10.5 @depends-on-epic-0001-slice-5 @r1
  Scenario Outline: An ineligible Candidate is skipped by the dispatcher and keeps their tickets queued
    Given Wanjiru has the oldest last served time and 1 queued ticket
    And Daniel has 1 queued ticket
    And <condition>
    When the dispatcher picks the next submission
    Then it picks Daniel's ticket
    And Wanjiru's ticket stays queued

    Examples:
      | condition                                       |
      | Wanjiru's Candidate pause is on                 |
      | the Operator pause on Wanjiru is on             |
      | the consent pause applies to Wanjiru            |
      | Wanjiru's Candidate cost pause is on            |
      | Wanjiru's AI terms approval has lapsed          |
      | Wanjiru's Activation Gate has not passed        |

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-10.1 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-7
  Scenario: A Candidate pause before the submit click aborts the attempt without submitting
    Given Eve is filling the form for Wanjiru's requisition "FW-221" and has not clicked submit
    When Wanjiru turns her Candidate pause on
    Then the attempt is stopped before any submit click
    And Wanjiru's Application for requisition "FW-221" is ready for submission again

  @sad @ac-10.1 @depends-on-epic-0001-slice-7
  Scenario: Turning the global pause off does not clear a Candidate's own pause
    Given Wanjiru's Candidate pause is on
    And the global pause is on
    When Ada turns the global pause off
    Then the global pause is off
    And Wanjiru's Candidate pause is still on
    And no automation runs for Wanjiru

  @sad @ac-10.1 @depends-on-epic-0001-slice-7
  Scenario: Turning a Candidate's pause off does not override the global pause
    Given the global pause is on
    And Wanjiru's Candidate pause is on
    When Wanjiru turns her Candidate pause off
    Then Wanjiru's Candidate pause is off
    And no automation runs for Wanjiru while the global pause is on
    And Wanjiru's dashboard states that the Operator has paused all automation

  @sad @ac-10.1 @ac-9.3 @depends-on-epic-0001-slice-7
  Scenario: Turning a Candidate's pause off does not clear their cost pause
    Given Wanjiru's Candidate pause is on
    And Wanjiru's Candidate cost pause is on
    When Wanjiru turns her Candidate pause off
    Then Wanjiru's Candidate cost pause is still on
    And no paid action starts for Wanjiru

  @sad @ac-10.2 @depends-on-epic-0001-slice-5
  Scenario: Lowering the cap below today's count stops further automatic submissions that day
    Given Wanjiru's daily cap is 3
    And today in "Africa/Nairobi" is "2026-10-20"
    And Wanjiru's automatic submission count for "2026-10-20" is 2
    When Wanjiru changes her daily cap to 1
    And Eve attempts an automatic submission for Wanjiru's requisition "FW-221"
    Then the submission does not start
    And Wanjiru's automatic submission count for "2026-10-20" is still 2
    And Wanjiru's posting for requisition "FW-221" is queued for her cap day "2026-10-21"

  @sad @ac-10.2 @depends-on-epic-0001-slice-5
  Scenario: Unresolved Uncertain Submissions do not count toward a Candidate's cap
    Given Daniel's daily cap is 2
    And Daniel has 1 Confirmed Submission and 2 unresolved Uncertain Submissions on "2026-10-20"
    When Eve attempts an automatic submission for Daniel
    Then the submission starts

  @sad @ac-10.3 @depends-on-epic-0001-slice-5
  Scenario Outline: A Candidate's gate is not satisfied by another Candidate's progress
    Given Ada's Career Profile is approved, her existing applications are marked complete and her Activation Gate has passed
    And <wanjiru state>
    When Wanjiru tries to enable automatic submission
    Then Wanjiru's automatic submission stays disabled

    Examples:
      | wanjiru state                                                                 |
      | Wanjiru's Career Profile is a draft                                           |
      | Wanjiru has not marked her existing-applications step complete                |
      | Wanjiru has 4 approved samples                                                |

  @sad @ac-10.3 @ac-6.5 @depends-on-epic-0001-slice-5
  Scenario: A sample approved for one Candidate does not count for another applying to the same requisition
    Given Ada approved a sample for requisition "R-1042" at "Acme Payments" that became a Confirmed Submission
    And Wanjiru has a sample for requisition "R-1042" at "Acme Payments" awaiting review
    When Wanjiru opens her Activation Gate status
    Then Wanjiru's approved sample count is 0
    And Wanjiru's sample for requisition "R-1042" is not refused as a duplicate requisition

  @sad @ac-10.4 @ac-10.1 @depends-on-epic-0001-slice-6 @depends-on-epic-0001-slice-7 @r1
  Scenario: A paused Candidate's daily summary still goes out once that day
    Given Wanjiru's Candidate pause and the Operator pause on Wanjiru are on for all of her day "2026-10-20"
    When Wanjiru's day "2026-10-20" evaluation window ends
    Then exactly one daily summary for "2026-10-20" goes to "wanjiru.kamau@gmail.com"
    And it names the Candidate pause and the Operator pause as the pauses that apply

  @sad @ac-10.2 @ac-2.8 @depends-on-epic-0001-slice-5
  Scenario: A revoked Candidate's queued postings do not take a submission slot
    Given Wanjiru has 2 postings queued for automatic submission
    And Daniel has 1 posting queued for automatic submission
    When Ada revokes Wanjiru's access at "2026-10-20T09:00:00Z"
    Then no submission for Wanjiru starts after "2026-10-20T09:01:00Z"
    And Daniel's posting is attempted

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-10.2 @ac-4.13
  Scenario Outline: An out-of-range daily cap is refused
    Given Wanjiru is signed in to the dashboard
    And Wanjiru's daily cap is 3
    When Wanjiru sets her daily cap to "<input>"
    Then the change is refused with a message naming the daily cap field
    And Wanjiru's daily cap is still 3

    Examples:
      | input |
      | 0     |
      | 6     |
      | 2.5   |
      |       |
      | three |

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-10.2 @depends-on-epic-0001-slice-5
  Scenario Outline: The cap day boundary is midnight in the Candidate's own time zone
    Given Wanjiru's daily cap is 3 and her time zone is "Africa/Nairobi"
    And 3 automatic Confirmed Submissions for Wanjiru were made on her day "2026-10-20"
    When Eve attempts an automatic submission for Wanjiru at "<time>"
    Then the submission "<result>"

    Examples:
      | time                      | result         |
      | 2026-10-20T23:59:59+03:00 | does not start |
      | 2026-10-21T00:00:00+03:00 | starts         |
      | 2026-10-20T20:59:59Z      | does not start |
      | 2026-10-20T21:00:00Z      | starts         |

  @boundary @ac-10.2 @depends-on-epic-0001-slice-5
  Scenario: The same UTC instant falls on different cap days for different Candidates
    When automatic Confirmed Submissions for Ada, Wanjiru and Daniel are each made at "2026-10-20T23:30:00Z"
    Then Ada's submission counts against her day "2026-10-21"
    And Wanjiru's submission counts against her day "2026-10-21"
    And Daniel's submission counts against his day "2026-10-20"

  @boundary @ac-10.2 @depends-on-epic-0001-slice-5
  Scenario Outline: The cap value range is 1 to 5
    Given Daniel's automatic submission count for today is <count>
    And Daniel's daily cap is <cap>
    When Eve attempts an automatic submission for Daniel
    Then the submission "<result>"

    Examples:
      | cap | count | result         |
      | 1   | 0     | starts         |
      | 1   | 1     | does not start |
      | 5   | 4     | starts         |
      | 5   | 5     | does not start |

  @boundary @ac-10.2 @depends-on-epic-0001-slice-5
  Scenario: A cap day across the end of daylight saving time is 25 hours long
    Given Daniel's time zone is "America/New_York"
    And Daniel's daily cap is 2
    And 2 automatic Confirmed Submissions for Daniel were made at "2026-11-01T00:30:00-04:00" and "2026-11-01T01:30:00-04:00"
    When Eve attempts an automatic submission for Daniel at "2026-11-01T23:30:00-05:00"
    Then the submission does not start
    And both earlier submissions count against Daniel's day "2026-11-01"

  @boundary @ac-10.2 @depends-on-epic-0001-slice-5
  Scenario Outline: The repeated hour at the end of daylight saving time stays on the same cap day
    Given Daniel's time zone is "America/New_York"
    When an automatic Confirmed Submission for Daniel is made at "<time>"
    Then it counts against Daniel's day "2026-11-01"

    Examples:
      | time                      |
      | 2026-11-01T01:15:00-04:00 |
      | 2026-11-01T01:15:00-05:00 |

  @boundary @ac-10.2 @depends-on-epic-0001-slice-5
  Scenario: A cap day across the start of daylight saving time is 23 hours long
    Given Daniel's time zone is "America/New_York"
    When automatic Confirmed Submissions for Daniel are made at "2027-03-14T01:59:00-05:00" and "2027-03-14T03:01:00-04:00"
    Then both count against Daniel's day "2027-03-14"
    And a submission at "2027-03-15T00:00:00-04:00" counts against his day "2027-03-15"

  @boundary @ac-10.2 @ac-4.16 @depends-on-epic-0001-slice-5 @r1
  Scenario: Moving west mid-day keeps today's submissions counted
    Given Wanjiru's time zone is "Africa/Nairobi" and her daily cap is 3
    And 2 automatic Confirmed Submissions for Wanjiru were counted on her day "2026-10-20" in "Africa/Nairobi"
    When Wanjiru changes her time zone to "Europe/London" at "2026-10-20T12:00:00+03:00"
    And Eve attempts automatic submissions for Wanjiru at "2026-10-20T15:00:00+01:00" and "2026-10-20T16:00:00+01:00"
    Then exactly one of those attempts starts
    And Wanjiru's automatic submission count for "2026-10-20" is 3
    And the 2 earlier submissions still record cap day "2026-10-20" in zone "Africa/Nairobi"

  @boundary @ac-10.2 @ac-4.16 @depends-on-epic-0001-slice-5 @r1
  Scenario: Moving east late in the day starts a fresh cap day in the new zone
    Given Ada's time zone is "Africa/Lagos" and her daily cap is 5
    And 5 automatic Confirmed Submissions for Ada were counted on her day "2026-10-20" in "Africa/Lagos"
    When Ada changes her time zone to "Africa/Nairobi" at "2026-10-20T23:30:00+01:00"
    And Eve attempts an automatic submission for Ada at "2026-10-21T01:35:00+03:00"
    Then the submission starts
    And it records cap day "2026-10-21" in zone "Africa/Nairobi"
    And the 5 earlier submissions still record cap day "2026-10-20" in zone "Africa/Lagos"

  @boundary @ac-10.2 @ac-4.16 @depends-on-epic-0001-slice-5 @r1
  Scenario: A time zone change with zero submissions that day gives the full cap in the new zone
    Given Daniel's time zone is "America/New_York" and his daily cap is 2
    And Daniel has no automatic submission counted on any day
    When Daniel changes his time zone to "Asia/Tokyo" at "2026-10-20T20:00:00-04:00"
    And Eve attempts automatic submissions for Daniel at "2026-10-21T09:05:00+09:00", "2026-10-21T10:05:00+09:00" and "2026-10-21T11:05:00+09:00"
    Then exactly two of those attempts start
    And both record cap day "2026-10-21" in zone "Asia/Tokyo"

  @boundary @ac-10.2 @ac-4.16 @depends-on-epic-0001-slice-5 @r1
  Scenario: A time zone change at local midnight is checked against the date in the new zone
    Given Wanjiru's time zone is "Africa/Nairobi" and her daily cap is 3
    And 3 automatic Confirmed Submissions for Wanjiru were counted on her day "2026-10-20" in "Africa/Nairobi"
    When Wanjiru changes her time zone to "Africa/Lagos" at "2026-10-21T00:00:00+03:00"
    And Eve attempts an automatic submission for Wanjiru at "2026-10-20T22:05:00+01:00"
    Then the submission does not start
    And Wanjiru's posting stays queued for her cap day "2026-10-21" in "Africa/Lagos"

  @validation @ac-4.16 @r1
  Scenario: A second time zone change within 24 hours is refused
    Given Wanjiru changed her time zone from "Africa/Nairobi" to "Europe/London" at "2026-10-20T09:00:00Z"
    When Wanjiru changes her time zone to "Asia/Dubai" at "2026-10-21T08:59:59Z"
    Then the change is refused with the message "You can change your time zone once a day"
    And Wanjiru's time zone is still "Europe/London"

  @boundary @ac-4.16 @r1
  Scenario Outline: The time zone change limit is one per 24 hours
    Given Wanjiru changed her time zone from "Africa/Nairobi" to "Europe/London" at "2026-10-20T09:00:00Z"
    When Wanjiru changes her time zone to "Asia/Dubai" at "<time>"
    Then the change is "<result>"

    Examples:
      | time                 | result   |
      | 2026-10-21T08:59:59Z | refused  |
      | 2026-10-21T09:00:00Z | accepted |

  @happy @ac-4.16 @r1
  Scenario: Saving other preferences within 24 hours of a time zone change is allowed
    Given Wanjiru changed her time zone to "Europe/London" at "2026-10-20T09:00:00Z"
    When Wanjiru changes her daily cap to 2 at "2026-10-20T10:00:00Z"
    Then Wanjiru's daily cap is 2
    And Wanjiru's time zone is still "Europe/London"

  @boundary @ac-10.4 @depends-on-epic-0001-slice-6
  Scenario: The daily summary across the end of daylight saving time is sent once
    Given Daniel's time zone is "America/New_York"
    When Daniel's evaluation and submissions for his day "2026-11-01" finish
    Then exactly one daily summary for "2026-11-01" goes to "daniel.reyes@gmail.com"

  @boundary @ac-10.1 @depends-on-epic-0001-slice-7
  Scenario: Submission is stopped exactly 1 minute after the Candidate pause
    Given submission is in progress for Wanjiru
    When Wanjiru turns her Candidate pause on at "2026-10-20T09:00:00Z"
    Then Wanjiru's submission is stopped at "2026-10-20T09:01:00Z"

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-10.1 @ac-6.2 @depends-on-epic-0001-slice-7
  Scenario: A Candidate cannot change another Candidate's pause
    Given Daniel is signed in to the dashboard
    And Wanjiru's Candidate pause is off
    When a request from Daniel's session asks to turn Wanjiru's Candidate pause on
    Then the request returns "404"
    And Wanjiru's Candidate pause is still off

  @permission @ac-10.1 @ac-7.1 @depends-on-epic-0001-slice-7
  Scenario: A Candidate cannot use the global pause
    Given Wanjiru is signed in to the dashboard
    And the global pause is on
    When a request from Wanjiru's session asks to turn the global pause off
    Then the request returns "404"
    And the global pause is still on

  @permission @ac-10.1 @depends-on-epic-0001-slice-7
  Scenario: An unauthenticated request cannot change any pause
    Given the request is not authenticated
    When the request attempts to turn Wanjiru's Candidate pause off
    Then the request is refused

  @permission @ac-10.3 @ac-6.2 @depends-on-epic-0001-slice-5
  Scenario: A Candidate cannot approve another Candidate's sample
    Given Wanjiru has a sample for requisition "FW-221" awaiting review
    And Daniel is signed in to the dashboard
    When a request from Daniel's session asks to approve Wanjiru's sample for requisition "FW-221"
    Then the request returns "404"
    And Wanjiru's sample is not submitted

  @permission @ac-10.3 @ac-7.3 @depends-on-epic-0001-slice-5
  Scenario: The Operator sees a Candidate's gate state but not their samples
    Given Wanjiru's Activation Gate passed on "2026-10-21T14:30:00+03:00"
    When Ada opens the Operator console
    Then Wanjiru's row shows Activation Gate passed "yes" with the date "2026-10-21"
    And a request from Ada's session for Wanjiru's sample Applications returns "404"

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-10.1 @depends-on-epic-0001-slice-7
  Scenario: Turning a Candidate's pause on twice keeps it on
    Given Wanjiru's Candidate pause is on
    When Wanjiru turns her Candidate pause on again
    Then Wanjiru's Candidate pause is on

  @duplicate @ac-10.2 @depends-on-epic-0001-slice-5
  Scenario: Re-running the submission job on a Candidate's cap day does not exceed their cap
    Given Wanjiru's daily cap is 3
    And Wanjiru's automatic submission count for today is 3
    When the submission job runs again on Wanjiru's same cap day
    Then no new automatic submission starts for Wanjiru

  @duplicate @ac-10.4 @depends-on-epic-0001-slice-6
  Scenario: Re-running the daily summary job sends one summary per Candidate per day
    Given Wanjiru's daily summary for "2026-10-20" has been sent
    When the daily summary job runs again on "2026-10-20"
    Then exactly one daily summary for "2026-10-20" exists for "wanjiru.kamau@gmail.com"

  @duplicate @ac-10.3 @depends-on-epic-0001-slice-5
  Scenario: Passing the gate is a one-time event per Candidate
    Given Wanjiru's Activation Gate passed on "2026-10-21T14:30:00+03:00"
    When Wanjiru approves another sample on "2026-10-25"
    Then Wanjiru's Activation Gate passed timestamp is still "2026-10-21T14:30:00+03:00"

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-10.3 @depends-on-epic-0001-slice-5
  Scenario: A newly onboarded Candidate's gate is pending with zero samples
    Given Wanjiru has just finished onboarding
    When Wanjiru opens her Activation Gate status
    Then Wanjiru's approved sample count is 0
    And Wanjiru's automatic submission is disabled

  @empty-state @ac-10.2 @depends-on-epic-0001-slice-5
  Scenario: A Candidate with no eligible postings submits nothing that day
    Given Daniel has no eligible strong-Match Job Posting on his day "2026-10-20"
    When Eve runs submissions for Daniel's day "2026-10-20"
    Then Daniel's automatic submission count for "2026-10-20" is 0

  @empty-state @ac-10.5 @depends-on-epic-0001-slice-5
  Scenario: The submission worker idles when no Candidate has queued work
    Given no Candidate has a posting queued for automatic submission
    When the submission worker runs
    Then no submission browser session starts

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-10.2 @depends-on-epic-0001-slice-5
  Scenario: Two concurrent submission attempts at one below a Candidate's cap start only one
    Given Wanjiru's daily cap is 3
    And Wanjiru's automatic submission count for today is 2
    When two automatic submission attempts for Wanjiru start at the same moment
    Then exactly one submission starts

  @concurrent @ac-10.5 @ac-6.3 @depends-on-epic-0001-slice-5
  Scenario: Simultaneous queues from several Candidates share one browser without crossing data
    Given Ada, Wanjiru and Daniel each have 1 posting queued at "2026-10-20T09:00:00Z"
    When the submission worker runs
    Then each submission uses only its own Candidate's Approved Answers and Tailored Documents
    And at most one submission browser session is active at any moment

  @concurrent @manual @ac-10.1 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-7
  Scenario: A Candidate pause during a submit step does not create a blind retry later
    Given Eve has clicked submit for Wanjiru's requisition "FW-221" and is waiting for confirmation
    When Wanjiru turns her Candidate pause on
    And Wanjiru later turns her Candidate pause off
    Then the form for requisition "FW-221" has been submitted at most once
    And Eve schedules no automatic retry for requisition "FW-221"

  @concurrent @manual @ac-10.2 @depends-on-epic-0001-slice-5
  Scenario: Lowering the cap while a submission is starting
    Given Wanjiru's daily cap is 3 and her count for today is 2
    When Wanjiru changes her daily cap to 2 at the same moment a submission for Wanjiru starts
    Then Wanjiru's count for today ends at most 3
    And no further automatic submission starts for Wanjiru today

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   73  (71 automated, 2 @manual)
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              None open. P1 to P5 closed in r1 (prd.r1.md, architecture.r1.md). Copy is in
#                    design-spec.r1.md; scenarios assert state, except the time zone refusal message.
# ─────────────────────────────────────────────────────────────────────
