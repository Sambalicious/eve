# Source: prd.r2.md — User story 2; Acceptance criteria 2.1–2.5, 1.6 (enable precondition);
# Assumption "Candidate decision (r1): approving an Activation Gate sample submits it immediately."
# r2: UI copy from design-spec.r1.md (C-GATE-*, C-SAMPLE-*, C-VAL-SAMPLE-1, C-CONFIRM-3/4).
#     Seventh Blocked reason and CAPTCHA-after-submit apply to samples too.
# r3: Candidate decision "an approved sample counts toward the five only if it reached Confirmed or
#     Uncertain Submission. A sample that ends ineligible, duplicate, or blocked does not count."
#     "The approved sample count" is the number of samples counting toward the five. In Givens,
#     "N samples have been approved" means N approved samples that reached Confirmed or Uncertain
#     Submission.
# r4: C-GATE-3 singular form from design-spec.r2.md ("approve 1 more sample Application" when one is
#     missing). Candidate decision (r3, 2026-10-17) "a sample that counted toward the Activation Gate's
#     five as an Uncertain Submission stops counting if the Candidate later marks it 'not submitted'."
#     Resolves design-spec OQ-D19. design-spec.r2.md has no copy for the count dropping, so those
#     scenarios assert the count and the gate state, not a message. (Both r4 open items are closed: the
#     copy arrived in design-spec.r3.md, and the attempt question is answered in r5 below.)
# r4b: copy from design-spec.r3.md F2: a sample's "Mark not submitted" opens C-CONFIRM-8s (not
#     C-CONFIRM-8), the toast is C-SAMPLE-11 (before-gate or after-gate form, not C-UNC-3), the status
#     line is C-UNC-10, and the Approved-tab row shows C-SAMPLE-12 with the "Doesn't count" badge.
#     C-UNC-10 promises no further attempt (design default for OQ-D23); no retry is asserted either way.
# r5: prd.r4.md AC 2.6 and Candidate decision (r4, OQ-D23): "a sample marked 'not submitted' before the gate
#     passes gets no further attempt. The assistant never sends it again on its own." Now asserted.

Feature: Activation Gate
  As the Candidate
  I want to review five complete sample Applications before automatic submission turns on
  So that I can check document quality and answers before anything is sent in my name

  Background:
    Given the Candidate is signed in to the dashboard with their Google account
    And the global pause is off
    And the cost pause is off

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-2.1
  Scenario: A sample Application shows every element for review
    Given a sample Application is prepared for the Job Posting "Senior Frontend Engineer" at "Acme Payments" with requisition ID "R-1042"
    When the Candidate opens the sample Application
    Then the sample shows the Job Posting
    And the sample shows the Eligibility result and the Match result
    And the sample shows the tailored resume, the cover letter, and every form answer

  @happy @ac-2.3 @r3
  Scenario: Approving a sample submits it immediately as a Candidate-approved submission
    Given the Career Profile is approved
    And a sample Application for requisition "R-1042" at "Acme Payments" has no violated Eligibility rule
    And every required question on its form has an Approved Answer
    And no Application or existing application is recorded for requisition "R-1042"
    And the employer form shows a confirmation page after submission
    When the Candidate approves the sample and confirms the dialog "Approve and submit this Application?"
    Then the sample is submitted immediately
    And the Application is recorded as a Candidate-approved submission, not an automatic submission
    And the Application is a Confirmed Submission
    And the approved sample count increases by 1

  @happy @ac-2.3 @ac-6.13
  Scenario: A confirmed sample shows its result
    Given 2 samples have been approved
    And a sample Application for requisition "R-1042" at "Acme Payments" is awaiting review
    And the employer form shows a confirmation page after submission
    When the Candidate approves the sample
    Then the page shows "Submitted to Acme Payments. Confirmed by Confirmation page. 3 of 5 samples approved."

  @happy @ac-2.3 @ac-6.1
  Scenario: Approved samples do not use the automatic daily cap
    Given today in WAT is "2026-10-20"
    And today's automatic submission count is 0
    When the Candidate approves a sample that is submitted on "2026-10-20" at 10:15 WAT
    Then today's automatic submission count is still 0

  @happy @ac-2.1 @ac-2.5
  Scenario: The gate passes after the Career Profile and five samples are approved
    Given the Career Profile is approved
    And the Candidate has marked the existing-applications step complete
    And 4 samples have been approved
    When the Candidate approves a 5th sample on "2026-10-21" at 14:30 WAT
    Then the Activation Gate is recorded as passed with the timestamp "2026-10-21T14:30+01:00"
    And the gate card shows "Activation Gate passed on 21 Oct 2026, 14:30 WAT. You can turn on automatic submission."

  @happy @ac-2.1
  Scenario: Turning on automatic submission after the gate passes
    Given the Activation Gate passed on "2026-10-21T14:30+01:00"
    And automatic submission is disabled
    When the Candidate turns on automatic submission and confirms the dialog "Turn on automatic submission?"
    Then automatic submission is enabled
    And the Automation status card shows "The assistant submits up to 5 Applications per WAT day. Pause any time."

  @happy @ac-2.5
  Scenario: Pausing and unpausing does not require the gate again
    Given the Activation Gate passed on "2026-10-21T14:30+01:00"
    And automatic submission is enabled
    When the Candidate turns the global pause on
    And the Candidate turns the global pause off
    Then automatic submission is enabled
    And the Activation Gate passed timestamp is still "2026-10-21T14:30+01:00"

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-2.2
  Scenario: An automatic submission attempt before the gate passes is refused and logged
    Given the Activation Gate has not passed
    And an eligible Job Posting "Frontend Lead" at "Northwind Health" is ready to submit
    When the assistant attempts an automatic submission for that Job Posting
    Then the submission is refused with an error
    And the refused attempt is logged
    And no form is submitted to "Northwind Health"

  @sad @ac-2.4
  Scenario: Rejecting a sample with a reason
    Given 2 samples have been approved
    And a sample Application for requisition "L-77" at "Globex" is awaiting review
    When the Candidate rejects the sample with the reason "Cover letter overstates team size"
    Then the sample is not submitted
    And the rejection reason "Cover letter overstates team size" is stored with the sample
    And the toast "Sample rejected. It wasn't submitted and doesn't count toward the 5." is shown
    And the approved sample count is still 2

  @sad @ac-2.3 @r3
  Scenario Outline: Approving a sample still obeys Eligibility, duplicate, and Approved Answer rules
    Given 2 samples have been approved
    And a sample Application for requisition "R-2001" at "Initech" is awaiting review
    And <condition>
    When the Candidate approves the sample
    Then the sample is not submitted
    And the page shows "<result>"
    And the approved sample count is still 2

    Examples:
      | condition                                                                | result                                                                                                  |
      | the Job Posting has a violated location rule                             | Not submitted. This Job Posting has a violated Eligibility rule: location.                              |
      | an existing application is recorded for requisition "R-2001"             | Not submitted. You already have an Application or existing application for requisition R-2001.          |
      | the form has a required question "Notice period" with no Approved Answer | Not submitted. It's now a Blocked Application: Missing Approved Answer.                                 |

  @sad @ac-2.3 @ac-6.12 @r2 @r3
  Scenario: A sample whose form automation cannot complete becomes a Blocked Application
    Given 2 samples have been approved
    And a sample Application for requisition "R-2002" at "Initech" is awaiting review
    And the form agent will use up its per-attempt budget before every field is filled
    When the Candidate approves the sample
    Then the sample is not submitted
    And the page shows "Not submitted. It's now a Blocked Application: Automation couldn't complete the form."
    And the approved sample count is still 2

  @sad @ac-2.3 @ac-6.14 @r2 @r3
  Scenario: A sample that meets a CAPTCHA after the submit click becomes an Uncertain Submission
    Given 2 samples have been approved
    And a sample Application for requisition "R-2003" at "Initech" is awaiting review
    And the employer form shows a CAPTCHA only after the submit click
    When the Candidate approves the sample
    Then the Application is an Uncertain Submission
    And the page shows "The form was submitted, then a CAPTCHA appeared, so no confirmation was seen. It's now an Uncertain Submission and won't be retried."
    And the approved sample count is 3

  @happy @ac-2.1 @ac-2.3 @r3
  Scenario Outline: An approved sample counts toward the five only when it reaches Confirmed or Uncertain Submission
    Given 2 samples have been approved
    And a sample Application for requisition "R-3001" at "Globex" is awaiting review
    And <condition>
    When the Candidate approves the sample
    Then the Application ends as "<end state>"
    And the approved sample count is <count>

    Examples:
      | condition                                                               | end state                 | count |
      | the employer form shows a confirmation page after submission            | Confirmed Submission      | 3     |
      | no confirmation page, application ID, or confirmation email is observed | Uncertain Submission      | 3     |
      | the Job Posting has a violated pay rule                                 | Not submitted, ineligible | 2     |
      | an Application is recorded for requisition "R-3001"                     | Not submitted, duplicate  | 2     |
      | the form shows a sign-in page requiring an existing account             | Blocked Application       | 2     |

  @boundary @ac-2.1 @ac-2.5 @r3
  Scenario Outline: A fifth approved sample passes the gate only if it reaches Confirmed or Uncertain Submission
    Given the Career Profile is approved
    And the Candidate has marked the existing-applications step complete
    And 4 samples have been approved
    And a sample Application for requisition "R-3002" at "Globex" is awaiting review
    And <condition>
    When the Candidate approves the sample on "2026-10-21" at 14:30 WAT
    Then the Activation Gate is "<gate>"

    Examples:
      | condition                                                               | gate       |
      | the employer form shows a confirmation page after submission            | passed     |
      | no confirmation page, application ID, or confirmation email is observed | passed     |
      | the form has a required question "Notice period" with no Approved Answer | not passed |
      | an existing application is recorded for requisition "R-3002"            | not passed |

  @boundary @ac-2.1 @r3 @r4
  Scenario: Approved samples that ended blocked do not count when enabling automatic submission
    Given the Career Profile is approved
    And the Candidate has marked the existing-applications step complete
    And 4 approved samples reached Confirmed Submission
    And 3 approved samples ended as Blocked Applications
    When the Candidate tries to enable automatic submission
    Then automatic submission stays disabled
    And the message "Automatic submission can't be turned on yet. Still needed: approve 1 more sample Application." is shown

  @sad @ac-1.6
  Scenario: Automatic submission cannot be enabled before the existing-applications step is complete
    Given the Career Profile is approved
    And 5 samples have been approved
    And the Candidate has not marked the existing-applications step complete
    When the Candidate tries to enable automatic submission
    Then automatic submission stays disabled
    And the message "Automatic submission can't be turned on yet. Still needed: mark existing applications complete." is shown

  @sad @ac-2.1
  Scenario: Automatic submission stays disabled while the Career Profile is unapproved
    Given the Career Profile is a draft
    And the Candidate has marked the existing-applications step complete
    And 5 samples have been approved
    When the Candidate tries to enable automatic submission
    Then automatic submission stays disabled
    And the message "Automatic submission can't be turned on yet. Still needed: approve your Career Profile." is shown

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-2.4
  Scenario: Rejecting a sample without a reason is refused
    Given a sample Application for requisition "L-77" at "Globex" is awaiting review
    When the Candidate rejects the sample with an empty reason
    Then the error "Enter a reason for rejecting this sample." is shown
    And the sample is still awaiting review

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-2.1
  Scenario Outline: The gate needs exactly five approved samples
    Given the Career Profile is approved
    And the Candidate has marked the existing-applications step complete
    And <approved> samples have been approved
    And <rejected> samples have been rejected
    When the Candidate tries to enable automatic submission
    Then automatic submission is "<state>"

    Examples:
      | approved | rejected | state    |
      | 4        | 0        | disabled |
      | 4        | 3        | disabled |
      | 5        | 0        | enabled  |
      | 5        | 2        | enabled  |

  @boundary @ac-2.1 @r4
  Scenario: Four approved samples names the one still needed
    Given the Career Profile is approved
    And the Candidate has marked the existing-applications step complete
    And 4 samples have been approved
    When the Candidate tries to enable automatic submission
    Then the message "Automatic submission can't be turned on yet. Still needed: approve 1 more sample Application." is shown

  @boundary @ac-2.5
  Scenario: Passing the gate is a one-time event
    Given the Activation Gate passed on "2026-10-21T14:30+01:00"
    When the Candidate approves another sample on "2026-10-25"
    Then the Activation Gate passed timestamp is still "2026-10-21T14:30+01:00"

  # ── Uncertain sample marked "not submitted" (r4) ────────────

  @sad @ac-2.1 @ac-6.14 @r4
  Scenario: An Uncertain Submission sample stops counting when the Candidate marks it not submitted
    Given the Activation Gate has not passed
    And 3 samples have been approved
    And the approved sample for requisition "R-2003" at "Initech" is an Uncertain Submission
    And the sample for requisition "R-2003" is one of the 3 counted samples
    When the Candidate marks the Application for requisition "R-2003" "not submitted" on "2026-10-20" and confirms the dialog "Mark this sample as not submitted?"
    Then the approved sample count is 2
    And the sample for requisition "R-2003" no longer counts toward the five
    And the toast "Marked as not submitted. This sample no longer counts toward the 5. 2 of 5 samples approved." is shown

  @sad @ac-2.1 @ac-6.14 @r4
  Scenario: A sample marked not submitted shows why it no longer counts
    Given the approved sample for requisition "R-2003" at "Initech" was an Uncertain Submission
    And the Candidate marked it "not submitted" on "2026-10-20"
    When the Candidate opens the Approved tab of the Activation Gate
    Then the sample row for requisition "R-2003" shows the badge "Doesn't count" with "You marked this sample not submitted on 20 Oct 2026, so it no longer counts toward the 5."
    And the Application for requisition "R-2003" shows the badge "Not submitted" with "You marked this sample not submitted on 20 Oct 2026. It doesn't count toward the 5, and the assistant won't send it again on its own. You can still apply on the employer site yourself."

  @sad @ac-2.1 @ac-2.5 @r4
  Scenario: Marking a counted Uncertain sample not submitted before the gate passes leaves the gate pending
    Given the Career Profile is approved
    And the Candidate has marked the existing-applications step complete
    And 4 samples have been approved
    And the approved sample for requisition "R-2004" at "Initech" is an Uncertain Submission and is one of the 4 counted samples
    When the Candidate marks the Application for requisition "R-2004" "not submitted" and confirms the dialog "Mark this sample as not submitted?"
    And the Candidate tries to enable automatic submission
    Then automatic submission stays disabled
    And the approved sample count is 3
    And the message "Automatic submission can't be turned on yet. Still needed: approve 2 more sample Applications." is shown

  @happy @ac-2.1 @ac-6.14 @r4
  Scenario: A confirmed Uncertain sample keeps counting
    Given 3 samples have been approved
    And the approved sample for requisition "R-2003" at "Initech" is an Uncertain Submission and is one of the 3 counted samples
    When the Candidate marks the Application for requisition "R-2003" "confirmed" and confirms the dialog "Mark as confirmed?"
    Then the approved sample count is still 3
    And the Application for requisition "R-2003" is a Confirmed Submission

  @sad @ac-2.6 @ac-6.14 @r5
  Scenario Outline: A sample marked not submitted before the gate passes gets no further attempt
    Given the Activation Gate has not passed
    And the approved sample for requisition "R-2003" at "Initech" was an Uncertain Submission
    And the Candidate marked it "not submitted" on "2026-10-20"
    When <event>
    Then no submission attempt starts for requisition "R-2003"
    And the Application for requisition "R-2003" is not queued for automatic submission

    Examples:
      | event                                                             |
      | the submission job runs on "2026-10-21"                           |
      | the Activation Gate passes on "2026-10-22"                        |
      | the Candidate turns automatic submission on after the gate passes |
      | the Candidate turns the global pause off after a global pause     |

  @sad @ac-2.1 @r4
  Scenario: The not-submitted dialog for a sample says the count will drop before the Candidate confirms
    Given the Activation Gate has not passed
    And 4 samples have been approved
    And the approved sample for requisition "R-2004" at "Initech" is an Uncertain Submission and is one of the 4 counted samples
    When the Candidate selects "Mark not submitted" on the Uncertain Submission for requisition "R-2004"
    Then the dialog "Mark this sample as not submitted?" shows "Do this only if you're sure Initech didn't receive it. It will stop counting toward the 5, so you'll need 2 more sample Applications to pass the Activation Gate."
    And the approved sample count is still 4

  @boundary @ac-2.5 @r4
  Scenario: Marking a counted Uncertain sample not submitted after the gate passed does not undo the gate
    Given the Activation Gate passed on "2026-10-21T14:30+01:00"
    And the approved sample for requisition "R-2003" at "Initech" was an Uncertain Submission counted toward the gate
    When the Candidate marks the Application for requisition "R-2003" "not submitted" on "2026-10-23" and confirms the dialog "Mark this sample as not submitted?"
    Then the Activation Gate passed timestamp is still "2026-10-21T14:30+01:00"
    And automatic submission stays in its current state
    And the toast "Marked as not submitted. It no longer counts as a sample, but the Activation Gate stays passed." is shown

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-2.3
  Scenario: An unauthenticated request cannot approve a sample
    Given a sample Application for requisition "R-1042" is awaiting review
    And the request is not authenticated
    When the request attempts to approve the sample
    Then the request is refused
    And the sample is not submitted

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-2.3
  Scenario: Approving the same sample twice submits it once
    Given a sample Application for requisition "R-1042" at "Acme Payments" is approved and submitted
    When the Candidate approves the same sample again
    Then the form for requisition "R-1042" has been submitted exactly once
    And the page shows "This sample was already approved. It was submitted once."
    And the approved sample count is unchanged

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-2.1
  Scenario: A new installation has the gate pending with zero samples approved
    Given no sample has been approved
    When the Candidate opens the Activation Gate status
    Then the approved sample count is 0
    And the Automation status card shows "Automatic submission stays off until you approve your Career Profile, mark existing applications complete, and approve 5 sample Applications."

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @manual @ac-2.3
  Scenario: Two simultaneous approvals of the same sample submit it once
    Given a sample Application for requisition "R-1042" is awaiting review
    When two approval requests for that sample arrive at the same time
    Then the form for requisition "R-1042" is submitted exactly once
