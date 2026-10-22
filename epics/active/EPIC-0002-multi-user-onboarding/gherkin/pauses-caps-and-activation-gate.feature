# Revision r4 (2026-10-21)
# Revision r3 (2026-10-21)
# Revision r2 (2026-10-21)
# Source: EPIC-0002 prd.r4.md and architecture.r1.md — User stories 7, 8; Acceptance criteria 10.1–10.9
#   (with 2.11, 4.19, 6.5, 6.6, 7.4)
# AC IDs are <section>.<position> in prd.r4.md's acceptance criteria (10.3 = third bullet of section 10).
# Personas:
#   Operator and Candidate: Ada Okafor, "ada.okafor@gmail.com", NOTIFY_TO "ada.alerts@okafor.dev",
#     time zone Africa/Lagos (UTC+1, no DST), cap 5.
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
# r2: slice 5 is built single-Candidate (one activation_state, one automatic switch, DAILY_CAP 5 per WAT
#   day in submission_day, one 09:00 WAT run, BrowserMutex). Slice 6 is built with one 21:00 WAT daily
#   summary behind NOTIFY_DAILY_SUMMARY_ENABLED (off by default). (r3) Slice 7 is built single-Candidate
#   (candidate 26c498c): one global pause control in the dashboard header that stops discovery, document
#   generation and submission within 1 minute, never lifts on its own, and keeps its first time when set
#   twice. Slice D makes it the Operator's global pause (AC 10.2) and adds each Candidate's own pause,
#   the Operator's pause on a Candidate and the consent pause (AC 10.3). Every built check point checks
#   the Candidate's pauses, the global pause, the Candidate's cost pause and the global cost pause.
#   R2-2, R2-3: each Candidate's daily summary goes out at 21:00 local time while the installation switch
#   is on; with it off, no Candidate gets one. R2-4: automatic submissions for a local day start no
#   earlier than 09:00 local time. R2-7: before slice E, built submission code serves the Operator only.
# r2 alignment (architecture.r2.md, final): the pre-slice-E refusal is 409 "feature_not_yet_available".
#   The renamed local-day columns are submitted_local_day (with submitted_local_day_zone) and
#   queued_for_local_day on the Application and day on submission_day; "cap day" below is that day.
#   A daily summary row is written by a job that runs every 15 minutes once 21:00 local has passed, so
#   scenarios say it is due at 21:00, not sent to the second.
# Slice tags name the EPIC-0002 slice that delivers the behaviour: @slice-D pauses (EPIC-0001 slice 7,
#   converted per Candidate), @slice-E submission, cap and Activation Gate per Candidate, @slice-F the daily
#   summary per Candidate. @until-slice-E marks fail-closed behaviour that holds only before slice E.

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

  @happy @ac-10.3 @slice-D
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

  @happy @ac-10.3 @slice-D
  Scenario: A Candidate's pause leaves other Candidates' automation running
    Given document generation is in progress for Ada and for Daniel
    When Wanjiru turns her Candidate pause on at "2026-10-20T09:00:00Z"
    Then document generation for Ada is still running at "2026-10-20T09:01:00Z"
    And document generation for Daniel is still running at "2026-10-20T09:01:00Z"

  @happy @ac-7.4 @ac-10.2 @ac-10.3 @slice-D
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

  @happy @ac-10.3 @slice-D
  Scenario: Turning a Candidate's pause off resumes their automation without the Activation Gate again
    Given Wanjiru's Activation Gate passed on "2026-10-18T11:00:00+03:00"
    And Wanjiru's Candidate pause is on
    And the global pause is off
    When Wanjiru turns her Candidate pause off
    Then Wanjiru's automatic submission is enabled
    And Wanjiru's Activation Gate passed timestamp is still "2026-10-18T11:00:00+03:00"

  @happy @ac-7.4 @ac-10.3 @slice-D @r1
  Scenario: The Operator pauses one Candidate's automation from the console
    Given Ada is signed in to the Operator console
    And no pause applies to Daniel
    When Ada pauses Daniel's automation
    Then the Operator pause on Daniel is on
    And Daniel's Candidate pause is still off
    And an audit log entry records the action, Daniel's Candidate ID, the time, old value "off" and new value "on"
    And Daniel can read that audit entry about himself

  @sad @ac-10.3 @slice-D @r1
  Scenario: A Candidate cannot lift the Operator's pause on them
    Given the Operator pause on Daniel is on
    And Daniel is signed in to the dashboard
    When a request from Daniel's session asks to lift the Operator pause on him
    Then the request is refused
    And the Operator pause on Daniel is still on
    And no automation runs for Daniel

  @sad @ac-10.3 @slice-D @r1
  Scenario: The Operator cannot lift a Candidate's own pause
    Given Daniel's Candidate pause is on
    And Ada is signed in to the Operator console
    When a request from Ada's session asks to lift Daniel's Candidate pause
    Then the request is refused
    And Daniel's Candidate pause is still on

  @happy @ac-10.3 @slice-D @r1
  Scenario: Automation resumes only after both the Candidate and the Operator lift their own pauses
    Given Daniel's Candidate pause is on
    And the Operator pause on Daniel is on
    And Ada has lifted the Operator pause on Daniel and no automation runs for Daniel
    When Daniel lifts his Candidate pause
    Then Daniel's automation may run

  @sad @ac-3.2 @ac-3.3 @ac-10.3 @slice-D @r1
  Scenario: A consent pause holds automation until the Candidate accepts the new consent text
    Given Wanjiru accepted consent text version 1
    When consent text version 2 is published
    Then the consent pause applies to Wanjiru
    And no automation runs for Wanjiru
    And after Wanjiru accepts consent text version 2 the consent pause no longer applies to her

  @sad @ac-3.2 @ac-3.3 @ac-10.3 @slice-D @r1
  Scenario: Neither the Candidate pause control nor the Operator can lift a consent pause
    Given the consent pause applies to Wanjiru
    When Wanjiru turns her Candidate pause off
    And Ada lifts any Operator pause on Wanjiru
    Then the consent pause still applies to Wanjiru
    And no automation runs for Wanjiru

  @happy @ac-10.3 @slice-D @r1
  Scenario: The dashboard shows which pauses apply and who can lift each
    Given Daniel's Candidate pause is on
    And the Operator pause on Daniel is on
    When Daniel opens Home
    Then Home lists the Candidate pause as liftable by Daniel
    And Home lists the Operator pause as liftable only by the Operator

  @happy @ac-10.3 @slice-D @r1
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

  @happy @ac-4.19 @ac-10.4 @slice-E
  Scenario: The last automatic submission within a Candidate's own cap starts
    Given Wanjiru's Activation Gate has passed and her automatic submission is enabled
    And Wanjiru's daily cap is 3
    And today in "Africa/Nairobi" is "2026-10-20"
    And Wanjiru's automatic submission count for "2026-10-20" is 2
    When Eve attempts an automatic submission for Wanjiru's requisition "FW-221"
    Then the submission starts

  @happy @ac-6.5 @ac-10.4 @slice-E
  Scenario: Each Candidate's cap counts only their own submissions
    Given Ada's and Wanjiru's Activation Gates have passed and automatic submission is enabled for both
    And Ada's automatic submission count for "2026-10-20" in "Africa/Lagos" is 5
    And Wanjiru's automatic submission count for "2026-10-20" in "Africa/Nairobi" is 0
    When Eve attempts an automatic submission for Wanjiru's requisition "FW-221"
    Then the submission starts
    And Ada's automatic submission count for "2026-10-20" is still 5

  @happy @ac-10.4 @slice-E
  Scenario: A Candidate's Manual Application does not count toward their cap
    Given Wanjiru's automatic submission count for "2026-10-20" is 1
    When Wanjiru records a Manual Application for requisition "W-12" at "Andela" on "2026-10-20"
    Then Wanjiru's automatic submission count for "2026-10-20" is still 1

  @happy @ac-10.4 @slice-E
  Scenario: A posting refused by a Candidate's cap carries to that Candidate's next day
    Given Wanjiru's daily cap is 3
    And today in "Africa/Nairobi" is "2026-10-20"
    And Wanjiru's automatic submission count for "2026-10-20" is 3
    When Eve attempts an automatic submission for Wanjiru's requisition "FW-221"
    Then the submission does not start
    And Wanjiru's posting for requisition "FW-221" is queued for her cap day "2026-10-21"
    And no other Candidate's queue changes

  @happy @ac-10.4 @slice-E
  Scenario: A later-confirmed Uncertain Submission counts against the Candidate's own submission day
    Given Daniel's daily cap is 2
    And Daniel's Uncertain Submission for requisition "NY-88" was submitted at "2026-10-20T21:00:00-04:00"
    And Daniel's automatic submission count for "2026-10-20" is 2
    When Daniel marks it confirmed at "2026-10-21T08:00:00-04:00"
    Then Daniel's automatic submission count for "2026-10-20" is 3
    And Daniel's automatic submission count for "2026-10-21" is unchanged

  # ── Happy path: Activation Gate ─────────────────────────────

  @happy @ac-10.5 @slice-E
  Scenario: A Candidate passes their own Activation Gate with their own five samples
    Given Wanjiru's Career Profile is approved
    And Wanjiru has marked her existing-applications step complete
    And 4 of Wanjiru's samples have been approved
    When Wanjiru approves a 5th sample on "2026-10-21" at 14:30 in "Africa/Nairobi"
    Then Wanjiru's Activation Gate is recorded as passed with the timestamp "2026-10-21T14:30:00+03:00"
    And Wanjiru can turn on automatic submission

  @happy @ac-10.5 @slice-E
  Scenario: One Candidate passing the gate enables automatic submission for that Candidate only
    Given Daniel's Activation Gate has not passed
    When Wanjiru's Activation Gate passes and she turns on automatic submission
    Then Wanjiru's automatic submission is enabled
    And Daniel's automatic submission stays disabled
    And Eve refuses and logs an automatic submission attempt for Daniel

  @happy @ac-1.9 @ac-10.5 @slice-E
  Scenario: The Operator's carried-over gate progress stays separate from invitees'
    Given Ada's Activation Gate is pending with 3 samples counted after migration
    And Wanjiru has 0 approved samples
    When Wanjiru approves her first sample and it becomes a Confirmed Submission
    Then Wanjiru's approved sample count is 1
    And Ada's approved sample count is still 3

  # ── Happy path: daily summary ───────────────────────────────

  @happy @ac-10.6 @slice-F @r2
  Scenario Outline: The daily summary goes out at 21:00 in each Candidate's own time zone
    Given "NOTIFY_DAILY_SUMMARY_ENABLED" is "1"
    When the clock passes "<instant>"
    Then exactly one daily summary for "<day>" goes to "<email>"
    And it covers <who>'s day "<day>" in "<zone>"

    Examples:
      | who     | zone             | day        | instant              | email                   |
      | Ada     | Africa/Lagos     | 2026-10-20 | 2026-10-20T20:00:00Z | ada.alerts@okafor.dev   |
      | Wanjiru | Africa/Nairobi   | 2026-10-20 | 2026-10-20T18:00:00Z | wanjiru.kamau@gmail.com |
      | Daniel  | America/New_York | 2026-10-20 | 2026-10-21T01:00:00Z | daniel.reyes@gmail.com  |

  @happy @ac-10.6 @slice-F @r2
  Scenario: The Operator's converted daily summary keeps the built 21:00 WAT time
    Given "NOTIFY_DAILY_SUMMARY_ENABLED" is "1"
    When it is "2026-10-20T20:59:00Z"
    Then no daily summary for "2026-10-20" has been sent to Ada
    And at "2026-10-20T21:00:00+01:00" exactly one daily summary for "2026-10-20" is sent to "ada.alerts@okafor.dev"

  @sad @ac-10.6 @slice-F @r2
  Scenario: A Candidate's daily summary does not wait for another Candidate's submissions
    Given "NOTIFY_DAILY_SUMMARY_ENABLED" is "1"
    And Daniel's submissions are still running at "2026-10-20T18:00:00Z"
    When it is 21:00 on "2026-10-20" in "Africa/Nairobi"
    Then Wanjiru's daily summary for "2026-10-20" is sent
    And Daniel's daily summary for "2026-10-20" has not been sent

  @happy @ac-10.6 @slice-F @r2
  Scenario Outline: The installation switch turns every Candidate's daily summary on or off
    Given "NOTIFY_DAILY_SUMMARY_ENABLED" is "<value>"
    When 21:00 passes on "2026-10-20" in every Candidate's time zone
    Then <result>

    Examples:
      | value | result                                                          |
      | 1     | Ada, Wanjiru and Daniel each get exactly one daily summary       |
      | 0     | no Candidate gets a daily summary                               |
      |       | no Candidate gets a daily summary                               |

  @validation @ac-10.6 @r2
  Scenario: A Candidate has no daily summary switch of their own
    Given Wanjiru is signed in to the dashboard
    When a request from Wanjiru's session asks to turn her daily summary off
    Then the request is refused
    And Wanjiru's Settings show no daily summary switch

  @permission @ac-10.6 @r2
  Scenario: The daily summary switch is set only in the server environment
    Given Ada is signed in to the dashboard as the Operator
    When Ada looks for a daily summary switch in the Operator console
    Then the console offers no control for "NOTIFY_DAILY_SUMMARY_ENABLED"

  @boundary @ac-10.6 @slice-F @r2
  Scenario Outline: The daily summary is due at 21:00 local time and not before
    Given "NOTIFY_DAILY_SUMMARY_ENABLED" is "1"
    When the clock reaches <time> on "2026-10-20" in "Africa/Nairobi"
    Then Wanjiru's daily summary for "2026-10-20" is "<state>"

    Examples:
      | time     | state   |
      | 20:59:59 | not due |
      | 21:00:00 | due     |
      | 23:59:59 | due     |

  @boundary @ac-10.6 @slice-F @r2
  Scenario: Activity after 21:00 local time sends no second summary for that day
    Given "NOTIFY_DAILY_SUMMARY_ENABLED" is "1"
    And Wanjiru's daily summary for "2026-10-20" was sent at 21:00 Africa/Nairobi
    When Wanjiru's Application becomes a Blocked Application at 22:30 on "2026-10-20" in "Africa/Nairobi"
    Then no second daily summary for "2026-10-20" is sent
    And the Blocked Application's own blocked email is still sent

  # ── Happy path: shared browser capacity ─────────────────────

  @happy @ac-10.8 @slice-E
  Scenario: Submissions run one at a time across the server
    Given Ada, Wanjiru and Daniel each have 2 postings queued for automatic submission
    When the submission worker runs
    Then at most one submission browser session is active at any moment

  @happy @ac-10.7 @ac-10.8 @slice-E @r1
  Scenario: The Candidate served longest ago goes next
    Given Ada, Wanjiru and Daniel are each eligible with queued submission tickets
    And Ada was last served at "2026-10-20T09:10:00Z"
    And Wanjiru was last served at "2026-10-20T08:40:00Z"
    And Daniel was last served at "2026-10-20T09:00:00Z"
    When the dispatcher picks the next submission
    Then it picks one of Wanjiru's tickets
    And Wanjiru's last served time becomes the time of that pick

  @happy @ac-10.7 @ac-10.8 @slice-E @r1
  Scenario: A Candidate never served goes before every Candidate already served
    Given Ada was last served at "2026-10-20T08:00:00Z" and has queued tickets
    And Daniel has never been served and has 1 queued ticket
    When the dispatcher picks the next submission
    Then it picks Daniel's ticket

  @happy @ac-10.7 @ac-10.8 @slice-E @r1
  Scenario: A long queue does not starve Candidates with one queued posting each
    Given Ada has 10 queued tickets, Wanjiru has 1 and Daniel has 1
    And none of them has been served today and their caps are 5, 3 and 2
    And Ada's last served time is the oldest, then Wanjiru's, then Daniel's
    When the dispatcher picks the next 5 submissions
    Then the service order is Ada, Wanjiru, Daniel, Ada, Ada

  @happy @ac-10.8 @slice-E @r1
  Scenario: Within one Candidate, the ticket is chosen by that Candidate's ranking
    Given Wanjiru is picked by the dispatcher
    And Wanjiru's queued tickets are a tier 2 posting enqueued at "2026-10-20T08:00:00Z" and a tier 1 posting enqueued at "2026-10-20T09:00:00Z"
    When the dispatcher picks Wanjiru's ticket
    Then it picks the tier 1 posting

  @sad @ac-10.4 @ac-10.7 @ac-10.8 @slice-E @r1
  Scenario: A Candidate at their cap sits out while others are served
    Given Ada has 10 queued tickets and her daily cap is set to 2 for this test
    And Wanjiru and Daniel each have 1 queued ticket
    And Ada has already had 2 automatic submissions today
    When the dispatcher picks the next 2 submissions
    Then Wanjiru and Daniel are each served once
    And Ada's tickets stay queued

  @boundary @ac-10.4 @ac-10.7 @ac-10.8 @slice-E @r1
  Scenario: A capped Candidate keeps their place and is first when their day rolls over
    Given Wanjiru reached her cap of 3 on her day "2026-10-20" with her last served time "2026-10-20T14:00:00Z"
    And Ada and Daniel were each served after "2026-10-20T14:00:00Z"
    And Ada, Wanjiru and Daniel all have queued tickets and none is at their cap
    When Wanjiru's day "2026-10-21" starts in "Africa/Nairobi" and the dispatcher picks the next submission
    Then it picks one of Wanjiru's tickets

  @happy @ac-10.8 @slice-E @r1
  Scenario: No global daily submission cap limits the server
    Given 10 Candidates each have a daily cap of 5 and at least 5 queued tickets
    When every Candidate's day passes with the dispatcher running
    Then each Candidate gets up to 5 automatic submissions
    And the server total of 50 automatic submissions is not refused by any server-wide daily limit

  @sad @ac-10.7 @ac-10.8 @slice-E @r1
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

  # ── r2: built state and conversion (AC 10.1) ───────────────

  @happy @ac-10.1 @slice-E @r2
  Scenario Outline: Each built single-Candidate control becomes one per Candidate
    Given Ada and Wanjiru are active Candidates after slice E
    When "<control>" is read for Ada and for Wanjiru
    Then each has their own value
    And changing Wanjiru's value leaves Ada's unchanged

    Examples:
      | control                     |
      | Activation Gate state       |
      | automatic submission switch |
      | today's automatic count     |
      | daily cap                   |

  @happy @ac-10.1 @ac-10.5 @slice-E @r2
  Scenario: The automatic submission switch acts on the session's Candidate only
    Given Ada's and Wanjiru's Activation Gates have passed and both automatic switches are off
    When Wanjiru turns automatic submission on from her dashboard
    Then Wanjiru's automatic submission switch is on
    And Ada's automatic submission switch is still off

  @permission @ac-6.2 @ac-10.5 @slice-E @r2
  Scenario: A Candidate ID in the automatic switch request is ignored
    Given Daniel is signed in to the dashboard
    When a request from Daniel's session turns automatic submission on and names Wanjiru's Candidate ID
    Then the request is refused because Daniel's Activation Gate has not passed
    And Wanjiru's automatic submission switch is unchanged

  @happy @ac-10.3 @slice-D @r2
  Scenario Outline: Every built pause check also checks the Candidate's pauses
    Given Wanjiru's Candidate pause turns on while "<point>" is reached for her Application "FW-221"
    When the check at "<point>" runs
    Then the attempt for "FW-221" stops before any submit click
    And Ada's attempt at the same point is not stopped

    Examples:
      | point                                     |
      | the claim of the next queued Application  |
      | the check after a browser call            |
      | the form agent step                       |
      | the sample approval                       |

    @r3
    Examples: Built slice 7 check points
      | point                                     |
      | the check before the browser lock         |
      | the form read                             |
      | the sample preparation                    |
      | the browser reservation after the claim   |

  # ── r3: the built global pause becomes the Operator's (AC 10.1, 10.2) ──

  @happy @ac-10.1 @ac-10.2 @slice-D @r3
  Scenario: The built global pause state carries into the Operator's global pause
    Given before slice D the built global pause has been on since "2026-10-20T08:12:00+01:00"
    When slice D is deployed
    Then the Operator's global pause is on since "2026-10-20T08:12:00+01:00"
    And no automation runs for Ada, Wanjiru or Daniel

  @duplicate @ac-10.2 @slice-D @r3
  Scenario: Turning the Operator's global pause on twice keeps the first time
    Given the global pause has been on since "2026-10-20T09:00:00Z"
    When Ada turns the global pause on again at "2026-10-20T09:30:00Z"
    Then the global pause is on since "2026-10-20T09:00:00Z"

  @happy @ac-10.2 @slice-D @r3
  Scenario: The Operator's global pause never lifts on its own
    Given the global pause has been on since "2026-10-20T09:00:00Z"
    When the time reaches "2026-11-01T00:00:00Z"
    Then the global pause is still on
    And no automation runs for any Candidate

  @sad @ac-10.2 @slice-D @r3
  Scenario Outline: Turning the Operator's global pause off leaves the cost pauses and every Activation Gate alone
    Given the global pause is on
    And <cost pause> is on
    And Wanjiru's Activation Gate passed on "2026-10-18T11:00:00+03:00"
    When Ada turns the global pause off
    Then <cost pause> is still on
    And Wanjiru's Activation Gate passed timestamp is still "2026-10-18T11:00:00+03:00"

    Examples:
      | cost pause                    |
      | the global cost pause         |
      | Wanjiru's Candidate cost pause |

  @permission @ac-10.2 @slice-D @r3
  Scenario: Only the Operator sees the global pause control
    Given Wanjiru is signed in to the dashboard
    When Wanjiru opens Home
    Then the dashboard header shows Wanjiru's own pause control
    And it shows no global pause control

  @happy @ac-10.2 @ac-10.3 @slice-D @r3
  Scenario: The Operator has both the global pause and her own pause
    Given Ada is signed in to the dashboard
    When Ada turns her own pause on
    Then Ada's automation stops within 1 minute
    And Wanjiru's and Daniel's automation keeps running
    And the global pause is still off

  @happy @ac-10.2 @until-slice-D @r3
  Scenario: Before slice D the built global pause stops the Operator's automation as built
    Given slices A to C are built and slice D is not
    And document generation is in progress for Ada
    When Ada turns the built global pause on at "2026-10-20T09:00:00Z"
    Then document generation for Ada has stopped by "2026-10-20T09:01:00Z"

  @happy @ac-10.4 @slice-E @r2
  Scenario: For the Operator the converted cap is the built WAT-day rule
    Given Ada's time zone is "Africa/Lagos" and her daily cap is 5
    And the built code's counts and carry-over dates for Ada's queue from "2026-10-20" to "2026-10-22" are recorded
    When the same queue runs on the converted code
    Then Ada's automatic count for each day equals the recorded count
    And every carried-over posting is queued for the recorded date

  @happy @ac-10.8 @slice-E @r2
  Scenario: Boot recovery applies to every Candidate's in-flight attempts
    Given Ada's Application "R-1042" and Wanjiru's sample Application "FW-221" were past their submit click when the worker stopped
    When the worker starts again
    Then both Applications are Uncertain Submissions
    And neither is re-queued

  @happy @ac-10.8 @slice-E @r2
  Scenario: Approved samples and automatic submissions share the one browser
    Given Wanjiru approves a sample at "2026-10-20T09:00:10+03:00"
    And Ada's automatic submission is running in the browser at that moment
    When the sample is dispatched
    Then the sample starts only after Ada's submission releases the browser
    And at most one submission browser session is active at any moment

  # ── r2: 09:00 local start (AC 10.9, R2-4) ───────────────────

  @happy @ac-10.9 @slice-E @r2
  Scenario Outline: A Candidate's automatic submissions for a local day start no earlier than 09:00 local time
    Given <who>'s Activation Gate has passed, automatic submission is on and a posting is queued for their day "2026-10-21"
    When the dispatcher runs at "<instant>"
    Then <result>

    Examples:
      | who     | instant                   | result                                              |
      | Ada     | 2026-10-21T07:59:59Z      | no automatic submission starts for Ada              |
      | Ada     | 2026-10-21T08:00:00Z      | an automatic submission starts for Ada              |
      | Wanjiru | 2026-10-21T05:59:59Z      | no automatic submission starts for Wanjiru          |
      | Wanjiru | 2026-10-21T06:00:00Z      | an automatic submission starts for Wanjiru          |
      | Daniel  | 2026-10-21T12:59:59Z      | no automatic submission starts for Daniel           |
      | Daniel  | 2026-10-21T13:00:00Z      | an automatic submission starts for Daniel           |

  @happy @ac-10.9 @slice-E @r2
  Scenario: For the Operator the 09:00 start is the built 09:00 WAT run
    Given Ada has 3 postings queued for her day "2026-10-21"
    When it is "2026-10-21T09:00:00+01:00"
    Then Ada's first automatic submission for "2026-10-21" can start

  @happy @ac-10.8 @ac-10.9 @slice-E @r2
  Scenario: An approved sample is submitted on approval, before 09:00 local time
    Given Wanjiru's Activation Gate has not passed
    When Wanjiru approves a sample at "2026-10-21T07:30:00+03:00"
    Then the sample submission is dispatched without waiting for 09:00 local time
    And it waits only for the browser to be free

  @sad @ac-10.7 @ac-10.9 @slice-E @r2
  Scenario: A Candidate whose 09:00 has not come is skipped while others are served
    Given Ada and Wanjiru each have a posting queued for their day "2026-10-21"
    When the dispatcher runs at "2026-10-21T07:00:00Z"
    Then Wanjiru's posting is picked
    And Ada's posting stays queued until "2026-10-21T08:00:00Z"

  @boundary @ac-10.9 @slice-E @r2
  Scenario: The 09:00 start follows daylight saving time in the Candidate's zone
    Given Daniel's time zone is "America/New_York" and a posting is queued for his day "2026-11-02"
    When the dispatcher runs at "2026-11-02T13:59:59Z"
    Then no automatic submission starts for Daniel
    And at "2026-11-02T14:00:00Z" an automatic submission starts for Daniel

  @boundary @ac-10.4 @ac-10.9 @slice-E @r2
  Scenario: A posting carried over by the cap waits for 09:00 on the Candidate's next day
    Given Wanjiru reached her cap of 3 on "2026-10-20" and one posting carried over to "2026-10-21"
    When the dispatcher runs at "2026-10-21T00:30:00+03:00"
    Then the carried-over posting does not start
    And it can start at "2026-10-21T09:00:00+03:00"

  # ── r2: fail closed before slice E (AC 6.6, R2-7) ───────────

  @sad @ac-6.6 @until-slice-E @r2
  Scenario Outline: Before slice E built submission paths refuse a Candidate who is not the Operator
    Given slices A to D are built and slice E is not
    And Wanjiru has finished onboarding
    When Wanjiru <action>
    Then the request returns "409" with the code "feature_not_yet_available" and the feature "submission"
    And Wanjiru sees the pre-slice-E refusal "C-PRE-E-5"
    And no browser session starts for Wanjiru

    Examples:
      | action                                         |
      | approves a sample Application                  |
      | turns automatic submission on                  |
      | asks Eve to submit an Application              |

  @sad @ac-6.6 @until-slice-E @r2
  Scenario: Before slice E the daily submission run takes nothing from a non-Operator Candidate's queue
    Given slices A to D are built and slice E is not
    And Wanjiru has 2 Applications ready for submission
    When the 09:00 WAT submission run starts
    Then no Application of Wanjiru's is claimed
    And no Activation Gate, cap count or submission event is written for Wanjiru

  @happy @ac-6.6 @until-slice-E @r2
  Scenario: Before slice E the Operator's 09:00 WAT run, sample queue and cap keep working as built
    Given slices A to D are built and slice E is not
    And Ada's Activation Gate has passed and automatic submission is on
    And Ada has 6 postings queued for "2026-10-21"
    When the 09:00 WAT submission run completes on "2026-10-21"
    Then exactly 5 automatic submissions are made for Ada
    And 1 posting is carried over to "2026-10-22"

  @sad @ac-6.6 @until-slice-E @r2
  Scenario: Before slice E a sample approval from a non-Operator never runs on the Operator's gate
    Given slices A to D are built and slice E is not
    And Ada's Activation Gate is pending with 3 approved samples
    When Wanjiru attempts to approve a sample Application
    Then the approval is refused
    And Ada's approved sample count is still 3

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-10.3 @slice-E @slice-D
  Scenario: A Candidate pause before the submit click aborts the attempt without submitting
    Given Eve is filling the form for Wanjiru's requisition "FW-221" and has not clicked submit
    When Wanjiru turns her Candidate pause on
    Then the attempt is stopped before any submit click
    And Wanjiru's Application for requisition "FW-221" is ready for submission again

  @sad @ac-10.2 @ac-10.3 @slice-D
  Scenario: Turning the global pause off does not clear a Candidate's own pause
    Given Wanjiru's Candidate pause is on
    And the global pause is on
    When Ada turns the global pause off
    Then the global pause is off
    And Wanjiru's Candidate pause is still on
    And no automation runs for Wanjiru

  @sad @ac-10.2 @ac-10.3 @slice-D
  Scenario: Turning a Candidate's pause off does not override the global pause
    Given the global pause is on
    And Wanjiru's Candidate pause is on
    When Wanjiru turns her Candidate pause off
    Then Wanjiru's Candidate pause is off
    And no automation runs for Wanjiru while the global pause is on
    And Wanjiru's dashboard states that the Operator has paused all automation

  @sad @ac-9.7 @ac-10.3 @slice-D
  Scenario: Turning a Candidate's pause off does not clear their cost pause
    Given Wanjiru's Candidate pause is on
    And Wanjiru's Candidate cost pause is on
    When Wanjiru turns her Candidate pause off
    Then Wanjiru's Candidate cost pause is still on
    And no paid action starts for Wanjiru

  @sad @ac-10.4 @slice-E
  Scenario: Lowering the cap below today's count stops further automatic submissions that day
    Given Wanjiru's daily cap is 3
    And today in "Africa/Nairobi" is "2026-10-20"
    And Wanjiru's automatic submission count for "2026-10-20" is 2
    When Wanjiru changes her daily cap to 1
    And Eve attempts an automatic submission for Wanjiru's requisition "FW-221"
    Then the submission does not start
    And Wanjiru's automatic submission count for "2026-10-20" is still 2
    And Wanjiru's posting for requisition "FW-221" is queued for her cap day "2026-10-21"

  @sad @ac-10.4 @slice-E
  Scenario: Unresolved Uncertain Submissions do not count toward a Candidate's cap
    Given Daniel's daily cap is 2
    And Daniel has 1 Confirmed Submission and 2 unresolved Uncertain Submissions on "2026-10-20"
    When Eve attempts an automatic submission for Daniel
    Then the submission starts

  @sad @ac-10.5 @slice-E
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

  @sad @ac-6.5 @ac-10.5 @slice-E
  Scenario: A sample approved for one Candidate does not count for another applying to the same requisition
    Given Ada approved a sample for requisition "R-1042" at "Acme Payments" that became a Confirmed Submission
    And Wanjiru has a sample for requisition "R-1042" at "Acme Payments" awaiting review
    When Wanjiru opens her Activation Gate status
    Then Wanjiru's approved sample count is 0
    And Wanjiru's sample for requisition "R-1042" is not refused as a duplicate requisition

  @sad @ac-10.3 @ac-10.6 @slice-F @slice-D @r1
  Scenario: A paused Candidate's daily summary still goes out once that day
    Given Wanjiru's Candidate pause and the Operator pause on Wanjiru are on for all of her day "2026-10-20"
    And "NOTIFY_DAILY_SUMMARY_ENABLED" is "1"
    When 21:00 passes on "2026-10-20" in "Africa/Nairobi"
    Then exactly one daily summary for "2026-10-20" goes to "wanjiru.kamau@gmail.com"
    And it names the Candidate pause and the Operator pause as the pauses that apply

  @sad @ac-10.3 @ac-10.6 @slice-D @r2
  Scenario: With the switch off a paused Candidate gets no summary and the dashboard shows the pauses
    Given "NOTIFY_DAILY_SUMMARY_ENABLED" is "0"
    And Wanjiru's Candidate pause is on for all of her day "2026-10-20"
    When 21:00 passes on "2026-10-20" in "Africa/Nairobi"
    Then no daily summary is sent to "wanjiru.kamau@gmail.com"
    And Wanjiru's Home lists her Candidate pause and who can lift it

  @sad @ac-2.11 @ac-2.12 @ac-10.4 @slice-E
  Scenario: A revoked Candidate's queued postings do not take a submission slot
    Given Wanjiru has 2 postings queued for automatic submission
    And Daniel has 1 posting queued for automatic submission
    When Ada revokes Wanjiru's access at "2026-10-20T09:00:00Z"
    Then no submission for Wanjiru starts after "2026-10-20T09:01:00Z"
    And Daniel's posting is attempted

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-4.19 @ac-10.4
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

  @boundary @ac-10.4 @slice-E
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

  @boundary @ac-10.4 @slice-E
  Scenario: The same UTC instant falls on different cap days for different Candidates
    When automatic Confirmed Submissions for Ada, Wanjiru and Daniel are each made at "2026-10-20T23:30:00Z"
    Then Ada's submission counts against her day "2026-10-21"
    And Wanjiru's submission counts against her day "2026-10-21"
    And Daniel's submission counts against his day "2026-10-20"

  @boundary @ac-10.4 @slice-E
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

  @boundary @ac-10.4 @slice-E
  Scenario: A cap day across the end of daylight saving time is 25 hours long
    Given Daniel's time zone is "America/New_York"
    And Daniel's daily cap is 2
    And 2 automatic Confirmed Submissions for Daniel were made at "2026-11-01T00:30:00-04:00" and "2026-11-01T01:30:00-04:00"
    When Eve attempts an automatic submission for Daniel at "2026-11-01T23:30:00-05:00"
    Then the submission does not start
    And both earlier submissions count against Daniel's day "2026-11-01"

  @boundary @ac-10.4 @slice-E
  Scenario Outline: The repeated hour at the end of daylight saving time stays on the same cap day
    Given Daniel's time zone is "America/New_York"
    When an automatic Confirmed Submission for Daniel is made at "<time>"
    Then it counts against Daniel's day "2026-11-01"

    Examples:
      | time                      |
      | 2026-11-01T01:15:00-04:00 |
      | 2026-11-01T01:15:00-05:00 |

  @boundary @ac-10.4 @slice-E
  Scenario: A cap day across the start of daylight saving time is 23 hours long
    Given Daniel's time zone is "America/New_York"
    When automatic Confirmed Submissions for Daniel are made at "2027-03-14T01:59:00-05:00" and "2027-03-14T03:01:00-04:00"
    Then both count against Daniel's day "2027-03-14"
    And a submission at "2027-03-15T00:00:00-04:00" counts against his day "2027-03-15"

  @boundary @ac-10.4 @ac-10.7 @slice-E @r1
  Scenario: Moving west mid-day keeps today's submissions counted
    Given Wanjiru's time zone is "Africa/Nairobi" and her daily cap is 3
    And 2 automatic Confirmed Submissions for Wanjiru were counted on her day "2026-10-20" in "Africa/Nairobi"
    When Wanjiru changes her time zone to "Europe/London" at "2026-10-20T12:00:00+03:00"
    And Eve attempts automatic submissions for Wanjiru at "2026-10-20T15:00:00+01:00" and "2026-10-20T16:00:00+01:00"
    Then exactly one of those attempts starts
    And Wanjiru's automatic submission count for "2026-10-20" is 3
    And the 2 earlier submissions still record cap day "2026-10-20" in zone "Africa/Nairobi"

  @boundary @ac-10.4 @ac-10.7 @slice-E @r1
  Scenario: Moving east late in the day starts a fresh cap day in the new zone
    Given Ada's time zone is "Africa/Lagos" and her daily cap is 5
    And 5 automatic Confirmed Submissions for Ada were counted on her day "2026-10-20" in "Africa/Lagos"
    When Ada changes her time zone to "Africa/Nairobi" at "2026-10-20T23:30:00+01:00"
    And Eve attempts an automatic submission for Ada at "2026-10-21T01:35:00+03:00"
    Then the submission starts
    And it records cap day "2026-10-21" in zone "Africa/Nairobi"
    And the 5 earlier submissions still record cap day "2026-10-20" in zone "Africa/Lagos"

  @boundary @ac-10.4 @ac-10.7 @slice-E @r1
  Scenario: A time zone change with zero submissions that day gives the full cap in the new zone
    Given Daniel's time zone is "America/New_York" and his daily cap is 2
    And Daniel has no automatic submission counted on any day
    When Daniel changes his time zone to "Asia/Tokyo" at "2026-10-20T20:00:00-04:00"
    And Eve attempts automatic submissions for Daniel at "2026-10-21T09:05:00+09:00", "2026-10-21T10:05:00+09:00" and "2026-10-21T11:05:00+09:00"
    Then exactly two of those attempts start
    And both record cap day "2026-10-21" in zone "Asia/Tokyo"

  @boundary @ac-10.4 @ac-10.7 @slice-E @r1
  Scenario: A time zone change at local midnight is checked against the date in the new zone
    Given Wanjiru's time zone is "Africa/Nairobi" and her daily cap is 3
    And 3 automatic Confirmed Submissions for Wanjiru were counted on her day "2026-10-20" in "Africa/Nairobi"
    When Wanjiru changes her time zone to "Africa/Lagos" at "2026-10-21T00:00:00+03:00"
    And Eve attempts an automatic submission for Wanjiru at "2026-10-20T22:05:00+01:00"
    Then the submission does not start
    And Wanjiru's posting stays queued for her cap day "2026-10-21" in "Africa/Lagos"

  @validation @ac-10.7 @r1
  Scenario: A second time zone change within 24 hours is refused
    Given Wanjiru changed her time zone from "Africa/Nairobi" to "Europe/London" at "2026-10-20T09:00:00Z"
    When Wanjiru changes her time zone to "Asia/Dubai" at "2026-10-21T08:59:59Z"
    Then the change is refused with the message "You can change your time zone once a day"
    And Wanjiru's time zone is still "Europe/London"

  @boundary @ac-10.7 @r1
  Scenario Outline: The time zone change limit is one per 24 hours
    Given Wanjiru changed her time zone from "Africa/Nairobi" to "Europe/London" at "2026-10-20T09:00:00Z"
    When Wanjiru changes her time zone to "Asia/Dubai" at "<time>"
    Then the change is "<result>"

    Examples:
      | time                 | result   |
      | 2026-10-21T08:59:59Z | refused  |
      | 2026-10-21T09:00:00Z | accepted |

  @happy @ac-10.7 @r1
  Scenario: Saving other preferences within 24 hours of a time zone change is allowed
    Given Wanjiru changed her time zone to "Europe/London" at "2026-10-20T09:00:00Z"
    When Wanjiru changes her daily cap to 2 at "2026-10-20T10:00:00Z"
    Then Wanjiru's daily cap is 2
    And Wanjiru's time zone is still "Europe/London"

  @boundary @ac-10.6 @slice-F
  Scenario: The daily summary across the end of daylight saving time is sent once
    Given Daniel's time zone is "America/New_York"
    And "NOTIFY_DAILY_SUMMARY_ENABLED" is "1"
    When 21:00 passes on Daniel's day "2026-11-01", which is 25 hours long
    Then exactly one daily summary for "2026-11-01" goes to "daniel.reyes@gmail.com"
    And it is sent at "2026-11-02T02:00:00Z"

  @boundary @ac-10.3 @slice-D
  Scenario: Submission is stopped exactly 1 minute after the Candidate pause
    Given submission is in progress for Wanjiru
    When Wanjiru turns her Candidate pause on at "2026-10-20T09:00:00Z"
    Then Wanjiru's submission is stopped at "2026-10-20T09:01:00Z"

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-6.2 @ac-10.3 @slice-D
  Scenario: A Candidate cannot change another Candidate's pause
    Given Daniel is signed in to the dashboard
    And Wanjiru's Candidate pause is off
    When a request from Daniel's session asks to turn Wanjiru's Candidate pause on
    Then the request returns "404"
    And Wanjiru's Candidate pause is still off

  @permission @ac-7.1 @ac-10.2 @ac-10.3 @slice-D
  Scenario: A Candidate cannot use the global pause
    Given Wanjiru is signed in to the dashboard
    And the global pause is on
    When a request from Wanjiru's session asks to turn the global pause off
    Then the request returns "404"
    And the global pause is still on

  @permission @ac-10.3 @slice-D
  Scenario: An unauthenticated request cannot change any pause
    Given the request is not authenticated
    When the request attempts to turn Wanjiru's Candidate pause off
    Then the request is refused

  @permission @ac-6.2 @ac-10.5 @slice-E
  Scenario: A Candidate cannot approve another Candidate's sample
    Given Wanjiru has a sample for requisition "FW-221" awaiting review
    And Daniel is signed in to the dashboard
    When a request from Daniel's session asks to approve Wanjiru's sample for requisition "FW-221"
    Then the request returns "404"
    And Wanjiru's sample is not submitted

  @permission @ac-7.3 @ac-10.5 @slice-E
  Scenario: The Operator sees a Candidate's gate state but not their samples
    Given Wanjiru's Activation Gate passed on "2026-10-21T14:30:00+03:00"
    When Ada opens the Operator console
    Then Wanjiru's row shows Activation Gate passed "yes" with the date "2026-10-21"
    And a request from Ada's session for Wanjiru's sample Applications returns "404"

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-10.3 @slice-D
  Scenario: Turning a Candidate's pause on twice keeps it on
    Given Wanjiru's Candidate pause is on
    When Wanjiru turns her Candidate pause on again
    Then Wanjiru's Candidate pause is on

  @duplicate @ac-10.4 @slice-E
  Scenario: Re-running the submission job on a Candidate's cap day does not exceed their cap
    Given Wanjiru's daily cap is 3
    And Wanjiru's automatic submission count for today is 3
    When the submission job runs again on Wanjiru's same cap day
    Then no new automatic submission starts for Wanjiru

  @duplicate @ac-10.6 @slice-F
  Scenario: Re-running the daily summary job sends one summary per Candidate per day
    Given Wanjiru's daily summary for "2026-10-20" has been sent
    When the daily summary job runs again on "2026-10-20"
    Then exactly one daily summary for "2026-10-20" exists for "wanjiru.kamau@gmail.com"

  @duplicate @ac-10.5 @slice-E
  Scenario: Passing the gate is a one-time event per Candidate
    Given Wanjiru's Activation Gate passed on "2026-10-21T14:30:00+03:00"
    When Wanjiru approves another sample on "2026-10-25"
    Then Wanjiru's Activation Gate passed timestamp is still "2026-10-21T14:30:00+03:00"

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-10.5 @slice-E
  Scenario: A newly onboarded Candidate's gate is pending with zero samples
    Given Wanjiru has just finished onboarding
    When Wanjiru opens her Activation Gate status
    Then Wanjiru's approved sample count is 0
    And Wanjiru's automatic submission is disabled

  @empty-state @ac-10.4 @slice-E
  Scenario: A Candidate with no eligible postings submits nothing that day
    Given Daniel has no eligible strong-Match Job Posting on his day "2026-10-20"
    When Eve runs submissions for Daniel's day "2026-10-20"
    Then Daniel's automatic submission count for "2026-10-20" is 0

  @empty-state @ac-10.8 @slice-E
  Scenario: The submission worker idles when no Candidate has queued work
    Given no Candidate has a posting queued for automatic submission
    When the submission worker runs
    Then no submission browser session starts

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-10.4 @slice-E
  Scenario: Two concurrent submission attempts at one below a Candidate's cap start only one
    Given Wanjiru's daily cap is 3
    And Wanjiru's automatic submission count for today is 2
    When two automatic submission attempts for Wanjiru start at the same moment
    Then exactly one submission starts

  @concurrent @ac-6.3 @ac-10.8 @slice-E
  Scenario: Simultaneous queues from several Candidates share one browser without crossing data
    Given Ada, Wanjiru and Daniel each have 1 posting queued at "2026-10-20T09:00:00Z"
    When the submission worker runs
    Then each submission uses only its own Candidate's Approved Answers and Tailored Documents
    And at most one submission browser session is active at any moment

  @concurrent @manual @ac-10.3 @slice-E @slice-D
  Scenario: A Candidate pause during a submit step does not create a blind retry later
    Given Eve has clicked submit for Wanjiru's requisition "FW-221" and is waiting for confirmation
    When Wanjiru turns her Candidate pause on
    And Wanjiru later turns her Candidate pause off
    Then the form for requisition "FW-221" has been submitted at most once
    And Eve schedules no automatic retry for requisition "FW-221"

  @concurrent @manual @ac-10.4 @slice-E
  Scenario: Lowering the cap while a submission is starting
    Given Wanjiru's daily cap is 3 and her count for today is 2
    When Wanjiru changes her daily cap to 2 at the same moment a submission for Wanjiru starts
    Then Wanjiru's count for today ends at most 3
    And no further automatic submission starts for Wanjiru today

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   104  (102 automated, 2 @manual; 7 tagged @r3 in r3). Earlier: 97  (95 automated, 2 @manual; 26 tagged @r2); Outline rows not counted separately
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              None open. The fail-closed dashboard copy before slice E is the Designer's (prd.r2
#                    BLOCKER[designer]); scenarios assert the refusal and that the dashboard says why.
# ─────────────────────────────────────────────────────────────────────
