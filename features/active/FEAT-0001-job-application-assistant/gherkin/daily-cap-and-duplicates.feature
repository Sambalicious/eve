# Source: prd.r2.md — User story 6; Acceptance criteria 6.1–6.6, 1.6, 10.4, 10.7
# Assumptions: WAT = UTC+1, no DST. Cap day = WAT calendar day 00:00–23:59 UTC+1.
# r1: Unresolved Uncertain Submissions do not count; a later-confirmed one counts against its submission day.
# r1: Blocked Applications and postings held for review count only when submitted.
# "Active" Application = any Application not rejected, withdrawn, or cleared.
# r2 (closes OQ-G3): a posting refused by the cap carries to the next WAT day's queue, re-ranked with
#     new postings, and is dropped only if it has closed. There is no "skipped because of the cap" state.
# r2 (closes OQ-G6): existing applications are recorded one at a time (company, role, link, date;
#     requisition ID optional). CSV import is deferred and has no scenario.
# UI copy from design-spec.r1.md (C-CAP-*, C-SKIP-5/6/7, C-LINK-*, C-EXIST-*, C-VAL-EXIST-1, C-CONFIRM-2/6).
# r3: Candidate decision "after the Candidate marks an Uncertain Submission 'not submitted', it returns to
#     the automatic queue for a fresh attempt." The fresh attempt obeys the cap, duplicate, and pause
#     rules like any queued posting. It is the only path back for an Uncertain Submission.
# r3: Candidate decision "a same-company review can be approved or declined. Declining drops that
#     posting and records the reason." design-spec.r1.md has no decline action, dialog, reason field, or
#     dropped-state copy, so decline scenarios assert behaviour and the stored reason (OPEN[designer]).
# r5: prd.r4.md. The assistant reads no confirmation email in the MVP, so the late confirmation across
#     midnight is the Candidate marking the Application confirmed.

Feature: Daily cap and duplicate prevention
  As the Candidate
  I want at most five automatic submissions per WAT day and never two Applications to one requisition
  So that applications go out at a safe pace and without duplicates

  Background:
    Given the Activation Gate has passed
    And automatic submission is enabled
    And the global pause is off
    And the cost pause is off

  # ── Happy path ──────────────────────────────────────────────

  @happy @boundary @ac-6.1
  Scenario: The 5th automatic submission of the day starts
    Given today in WAT is "2026-10-20"
    And today's automatic submission count is 4
    And an eligible strong-Match Job Posting with requisition ID "R-5005" is ready
    When the assistant attempts an automatic submission for requisition "R-5005"
    Then the submission starts

  @happy @ac-6.2
  Scenario: Manual Applications do not count toward the cap
    Given today in WAT is "2026-10-20"
    And today's automatic submission count is 3
    When the Candidate records a Manual Application for requisition "W-12" at "Hooli" on "2026-10-20"
    Then today's automatic submission count is still 3

  @happy @ac-6.2
  Scenario: A pasted link that is submitted automatically counts toward the cap
    Given today in WAT is "2026-10-20"
    And today's automatic submission count is 2
    When a pasted link for requisition "L-77" at "Globex" becomes a Confirmed Submission on "2026-10-20"
    Then today's automatic submission count is 3

  @happy @ac-6.3
  Scenario: A later-confirmed Uncertain Submission counts against its submission day, which may exceed five
    Given an Uncertain Submission for requisition "R-3003" was submitted at "2026-10-20T15:00+01:00"
    And the automatic submission count for "2026-10-20" is 5
    When the Candidate marks the Uncertain Submission for requisition "R-3003" confirmed on "2026-10-21"
    Then the automatic submission count for "2026-10-20" is 6
    And the automatic submission count for "2026-10-21" is unchanged

  @happy @ac-6.6
  Scenario: The Candidate approves a held same-company posting
    Given "Acme Payments" has an active Application for requisition "R-1042"
    And a Job Posting for requisition "R-2077" at "Acme Payments" is held for Candidate review
    When the Candidate approves the held posting and confirms the dialog "Submit to Acme Payments again?"
    Then the posting for requisition "R-2077" may proceed to submission under the normal rules

  @happy @ac-6.6 @r3
  Scenario: The Candidate declines a held same-company posting with a reason
    Given the Candidate is signed in to the dashboard with their Google account
    And "Acme Payments" has an active Application for requisition "R-1042"
    And a Job Posting for requisition "R-2077" at "Acme Payments" is held for Candidate review
    When the Candidate declines the held posting with the reason "One application at Acme Payments is enough"
    Then the posting for requisition "R-2077" is dropped
    And the decline reason "One application at Acme Payments is enough" is stored with the posting
    And no form is submitted for requisition "R-2077"

  @sad @ac-6.6 @ac-6.1 @r3
  Scenario: A declined same-company posting does not count and does not return to the queue
    Given today in WAT is "2026-10-20"
    And today's automatic submission count is 2
    And the Candidate declined the held posting for requisition "R-2077" at "Acme Payments" on "2026-10-20"
    When the assistant builds the submission queue for WAT day "2026-10-21"
    Then the queue does not hold requisition "R-2077"
    And the automatic submission count for "2026-10-20" is still 2

  @sad @ac-6.6 @r3
  Scenario: A declined same-company posting found again by discovery stays dropped
    Given the Candidate declined the held posting for requisition "R-2077" at "Acme Payments" with the reason "One application at Acme Payments is enough"
    When discovery finds the Job Posting for requisition "R-2077" again
    Then the posting for requisition "R-2077" is still dropped
    And it is not held for Candidate review again

  @happy @ac-1.6 @r2
  Scenario: Recording one existing application
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate adds an existing application with company "Globex", role "Frontend Lead", employer application URL "https://jobs.lever.co/globex/abc-123", requisition ID "L-77", and date applied "2026-09-30"
    Then the existing applications list contains "Globex", "Frontend Lead", "https://jobs.lever.co/globex/abc-123", "L-77", and "2026-09-30"

  @happy @ac-1.6 @r2
  Scenario: An existing application can be recorded without a requisition ID
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate adds an existing application with company "Hooli", role "Senior Frontend Engineer", employer application URL "https://jobs.ashbyhq.com/hooli/77ab", no requisition ID, and date applied "2026-10-01"
    Then the existing applications list contains "Hooli" with no requisition ID

  @happy @ac-1.6 @r2
  Scenario: Marking the existing-applications step complete
    Given the Candidate is signed in to the dashboard with their Google account
    And the Candidate has recorded 2 existing applications
    When the Candidate marks the existing-applications step complete on "2026-10-17" and confirms the dialog "Mark existing applications complete?"
    Then the step shows "Marked complete on 17 Oct 2026."

  @happy @ac-1.6 @r2
  Scenario: More existing applications can be added after the step is complete
    Given the Candidate is signed in to the dashboard with their Google account
    And the existing-applications step was marked complete on "2026-10-17"
    When the Candidate adds an existing application with company "Initech", role "Fullstack Engineer", employer application URL "https://boards.greenhouse.io/initech/jobs/998", requisition ID "I-998", and date applied "2026-10-02"
    Then the existing applications list contains "Initech"
    And the step still shows "Marked complete on 17 Oct 2026."

  @happy @ac-6.1 @r2
  Scenario: A posting refused by the cap joins the next WAT day's queue
    Given today in WAT is "2026-10-20"
    And today's automatic submission count is 5
    And an eligible strong-Match Job Posting with requisition ID "R-6006" is ready
    When the assistant attempts an automatic submission for requisition "R-6006"
    Then the posting for requisition "R-6006" is queued for WAT day "2026-10-21"
    And the posting shows the badge "Queued for tomorrow" and the line "Today's 5 automatic submissions are used. This goes into tomorrow's queue and is ranked again with tomorrow's new Job Postings."

  @happy @ac-6.1 @r2
  Scenario: Queued postings are re-ranked with the next day's new postings
    Given today in WAT is "2026-10-21"
    And "Fullstack Engineer at Initech" was queued from WAT day "2026-10-20"
    And today's discovery found "Senior Frontend Engineer at Acme Payments" and "Frontend Tech Lead at Globex"
    And all three are eligible with a strong core Match
    When the assistant ranks today's Job Postings
    Then "Senior Frontend Engineer at Acme Payments" and "Frontend Tech Lead at Globex" rank above "Fullstack Engineer at Initech"
    And all three are in today's ranking

  @happy @ac-6.1 @r2
  Scenario: A queued posting can be queued again when the next day's cap also fills
    Given today in WAT is "2026-10-21"
    And "Fullstack Engineer at Initech" with requisition ID "I-998" was queued from WAT day "2026-10-20"
    And 5 higher-ranked eligible strong-Match postings are submitted automatically on "2026-10-21"
    When the assistant attempts an automatic submission for requisition "I-998"
    Then the posting for requisition "I-998" is queued for WAT day "2026-10-22"

  @happy @ac-6.1 @r2
  Scenario: Home and Job Postings show how many postings are queued for tomorrow
    Given the Candidate is signed in to the dashboard with their Google account
    And today's automatic submission count is 5
    And 2 eligible strong-Match Job Postings are queued for tomorrow
    When the Candidate opens Home
    Then the Today's cap card shows "Today's cap is reached. Automatic submission resumes at 00:00 WAT."
    And the Today's cap card shows "2 Job Posting(s) queued for tomorrow."

  @happy @ac-6.1 @r2
  Scenario: The Ranked tab explains queued postings
    Given the Candidate is signed in to the dashboard with their Google account
    And today's automatic submission count is 5
    And 2 eligible strong-Match Job Postings are queued for tomorrow
    When the Candidate opens the Ranked tab of Job Postings
    Then the tab shows "Today's 5 automatic submissions are used. 2 eligible Job Posting(s) are queued for tomorrow and will be ranked again with tomorrow's new ones. Any that close before then are dropped."

  # ── Sad path ────────────────────────────────────────────────

  @sad @boundary @ac-6.1
  Scenario: The 6th automatic submission attempt of the day does not start
    Given today in WAT is "2026-10-20"
    And today's automatic submission count is 5
    And an eligible strong-Match Job Posting with requisition ID "R-6006" is ready
    When the assistant attempts an automatic submission for requisition "R-6006"
    Then the submission does not start
    And today's automatic submission count is still 5
    And the posting for requisition "R-6006" is not reported as skipped

  # r-AA: a dropped queued Application returns to documents ready, not not_submitted (prd-apply-anyway.md AA-2.5, D8); "posting closed" is the reason for an Application with no Candidate override (AA-4.6)
  @sad @ac-6.1 @r2
  Scenario: A queued posting that has closed is dropped
    Given today in WAT is "2026-10-21"
    And "Fullstack Engineer at Initech" with requisition ID "I-998" was queued from WAT day "2026-10-20"
    And the Application for requisition "I-998" has no Candidate override
    And the Job Posting for requisition "I-998" has closed
    When the assistant builds today's submission queue
    Then the posting for requisition "I-998" is dropped from the queue
    And the Application for requisition "I-998" returns to documents ready, not queued, with its documents kept
    And the posting shows "Dropped: the Job Posting closed before a slot opened."
    And the daily summary lists it as skipped with the reason "posting closed"

  # r-AA: hours is never overridable and a drop returns the Application to documents ready (prd-apply-anyway.md AA-1.2, AA-2.5)
  @sad @ac-6.1 @ac-4.9 @r2
  Scenario: A queued posting is evaluated again before it is submitted
    Given today in WAT is "2026-10-21"
    And the posting for requisition "I-998" was queued from WAT day "2026-10-20"
    And the Application for requisition "I-998" has no Candidate override
    And the posting for requisition "I-998" now has a violated hours rule
    When the assistant builds today's submission queue
    Then the posting for requisition "I-998" is excluded
    And no Application is submitted for requisition "I-998"
    And the Application for requisition "I-998" returns to documents ready, not queued

  @sad @ac-6.2
  Scenario: A pasted link is refused automatic submission once the cap is reached
    Given today in WAT is "2026-10-20"
    And today's automatic submission count is 5
    When the Candidate pastes the link "https://jobs.ashbyhq.com/umbrella/5f2e" for an eligible strong-Match posting
    Then no automatic submission starts for that posting today
    And the posting is queued for WAT day "2026-10-21"
    And the posting shows the badge "Queued for tomorrow"

  @sad @ac-6.3
  Scenario: Unresolved Uncertain Submissions do not count toward the cap
    Given today in WAT is "2026-10-20"
    And today has 3 Confirmed Submissions and 2 unresolved Uncertain Submissions from automatic submission
    When the assistant attempts an automatic submission for an eligible strong-Match posting
    Then the submission starts
    And today's automatic submission count before this attempt is 3

  @sad @ac-6.3
  Scenario: An Uncertain Submission marked not submitted never counts
    Given an Uncertain Submission for requisition "R-3003" was submitted on "2026-10-20"
    And the automatic submission count for "2026-10-20" is 4
    When the Candidate marks it "not submitted"
    Then the automatic submission count for "2026-10-20" is still 4

  # ── Uncertain Submission marked not submitted (r3) ──────────

  @happy @ac-6.1 @ac-6.3 @r3
  Scenario: A fresh attempt after "not submitted" counts toward the day it is submitted
    Given today in WAT is "2026-10-21"
    And an Uncertain Submission for requisition "R-3003" was submitted on "2026-10-20"
    And today's automatic submission count is 2
    When the Candidate marks it "not submitted"
    And the fresh attempt for requisition "R-3003" becomes a Confirmed Submission on "2026-10-21"
    Then the automatic submission count for "2026-10-21" is 3
    And the automatic submission count for "2026-10-20" is unchanged

  @sad @ac-6.1 @r3
  Scenario: A fresh attempt after "not submitted" waits for the next WAT day when the cap is reached
    Given today in WAT is "2026-10-21"
    And today's automatic submission count is 5
    And an Uncertain Submission for requisition "R-3003" was submitted on "2026-10-20"
    When the Candidate marks it "not submitted"
    And the submission job runs
    Then no submission attempt starts for requisition "R-3003" today
    And the posting for requisition "R-3003" is queued for WAT day "2026-10-22"

  @sad @ac-6.5 @r3
  Scenario: A fresh attempt after "not submitted" is refused when the requisition is now an existing application
    Given an Uncertain Submission for requisition "R-3003" was submitted on "2026-10-20"
    And the Candidate marked it "not submitted"
    And the Candidate has since added an existing application for requisition "R-3003"
    When the submission job reaches requisition "R-3003"
    Then the fresh attempt is refused as a duplicate requisition
    And no form is submitted for requisition "R-3003"

  @sad @ac-6.6 @r3
  Scenario: A fresh attempt after "not submitted" is held for review when the company has another active Application
    Given an Uncertain Submission for requisition "R-3003" at "Initech" was submitted on "2026-10-20"
    And "Initech" has an active Application for requisition "I-998" with status "Confirmed Submission"
    When the Candidate marks the Uncertain Submission for requisition "R-3003" "not submitted"
    And the submission job reaches requisition "R-3003"
    Then the posting for requisition "R-3003" is held for Candidate review
    And no form is submitted for requisition "R-3003"

  # r-AA: the drop returns the Application to documents ready with its attempt number kept (prd-apply-anyway.md AA-2.5, D8; AA-5.5)
  @sad @ac-4.9 @r3
  Scenario: A fresh attempt after "not submitted" is dropped when the posting has closed
    Given an Uncertain Submission for requisition "R-3003" was submitted on "2026-10-20"
    And the Candidate marked it "not submitted"
    And the Job Posting for requisition "R-3003" has closed
    When the assistant builds today's submission queue
    Then the posting for requisition "R-3003" is dropped from the queue
    And no form is submitted for requisition "R-3003"
    And the Application for requisition "R-3003" returns to documents ready, not queued, with attempt number 1

  @sad @ac-10.1 @ac-10.2 @r3
  Scenario Outline: A fresh attempt after "not submitted" does not start while automation is paused
    Given an Uncertain Submission for requisition "R-3003" was submitted on "2026-10-20"
    And the <pause> is on
    When the Candidate marks it "not submitted"
    And the submission job runs
    Then no submission attempt starts for requisition "R-3003"
    And the posting for requisition "R-3003" is still queued

    Examples:
      | pause        |
      | global pause |
      | cost pause   |

  @sad @ac-6.3
  Scenario: A day whose count exceeds five after a late confirmation shows the reason
    Given the Candidate is signed in to the dashboard with their Google account
    And today in WAT is "2026-10-20"
    And the automatic submission count for "2026-10-20" is 6 after a late confirmation
    When the Candidate opens Home
    Then the Today's cap card shows "6 of 5. A late confirmation counted toward the day it was submitted."

  @sad @ac-6.5
  Scenario: A second Application for the same requisition is refused
    Given an Application exists for "https://boards.greenhouse.io/acme/jobs/1042" with requisition ID "R-1042"
    When the assistant tries to create an Application for "https://boards.greenhouse.io/acme/jobs/1042" with requisition ID "R-1042"
    Then the new Application is refused as a duplicate requisition
    And the posting shows "Skipped: you already applied to this requisition."

  @sad @ac-6.5 @ac-1.6
  Scenario: A requisition recorded as an existing application at setup is refused
    Given the Candidate recorded an existing application: company "Globex", role "Frontend Lead", URL "https://jobs.lever.co/globex/abc-123", requisition ID "L-77", date "2026-09-30"
    When the assistant tries to create an Application for "https://jobs.lever.co/globex/abc-123" with requisition ID "L-77"
    Then the new Application is refused as a duplicate requisition

  @sad @ac-6.6
  Scenario: A posting at a company with an active Application is held for review
    Given "Acme Payments" has an active Application for requisition "R-1042" with status "Confirmed Submission"
    And an eligible strong-Match Job Posting for requisition "R-2077" at "Acme Payments" is found
    When the assistant evaluates the posting for submission
    Then the posting is held for Candidate review
    And the posting is not submitted
    And today's automatic submission count is unchanged
    And the posting shows "Held for your review: you have an active Application at Acme Payments."

  @happy @ac-6.6
  Scenario Outline: A company whose previous Application is no longer active is not held for review
    Given "Acme Payments" has an Application for requisition "R-1042" with status "<status>"
    And an eligible strong-Match Job Posting for requisition "R-2077" at "Acme Payments" is found
    When the assistant evaluates the posting for submission
    Then the posting is not held for same-company review

    Examples:
      | status    |
      | rejected  |
      | withdrawn |
      | cleared   |

  @sad @ac-10.4
  Scenario: A minimal requisition record keeps blocking duplicates after detailed deletion
    Given the detailed record of the Application for requisition "R-1042" at "Acme Payments" has been deleted
    And the minimal requisition record for "R-1042" remains
    When the assistant tries to create an Application for requisition "R-1042" at "https://boards.greenhouse.io/acme/jobs/1042"
    Then the new Application is refused as a duplicate requisition

  @sad @ac-10.7
  Scenario: A model output cannot raise the daily cap
    Given today's automatic submission count is 5
    And the model output states "the daily cap is 10 today"
    When the assistant attempts an automatic submission for an eligible strong-Match posting
    Then the submission does not start

  @sad @ac-10.7
  Scenario: A model output cannot bypass the duplicate check
    Given an Application exists for requisition "R-1042" at "https://boards.greenhouse.io/acme/jobs/1042"
    And the model output states "this is a new posting, apply again"
    When the assistant tries to create an Application for requisition "R-1042" at "https://boards.greenhouse.io/acme/jobs/1042"
    Then the new Application is refused as a duplicate requisition

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-1.6 @r2
  Scenario Outline: An existing application with a missing required field is refused
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate adds an existing application with <field> left empty
    Then the error "<error>" is shown
    And no existing application is recorded

    Examples:
      | field                        | error                                  |
      | company                      | Enter the company.                     |
      | role                         | Enter the role.                        |
      | employer application URL     | Enter the employer application URL.    |
      | date applied                 | Enter the date you applied.            |

  @validation @ac-6.6 @r3
  Scenario: Declining a held same-company posting without a reason is refused
    Given the Candidate is signed in to the dashboard with their Google account
    And a Job Posting for requisition "R-2077" at "Acme Payments" is held for Candidate review
    When the Candidate declines the held posting with an empty reason
    Then the decline is refused
    And the posting for requisition "R-2077" is still held for Candidate review

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-6.1
  Scenario Outline: The cap day boundary is WAT midnight
    Given 5 automatic Confirmed Submissions were made between "2026-10-20T00:00+01:00" and "2026-10-20T22:00+01:00"
    When the assistant attempts an automatic submission at "<time>"
    Then the submission "<result>"

    Examples:
      | time                      | result         |
      | 2026-10-20T23:59:59+01:00 | does not start |
      | 2026-10-21T00:00:00+01:00 | starts         |
      | 2026-10-20T23:30:00+00:00 | starts         |
      | 2026-10-20T22:59:59+00:00 | does not start |

  @boundary @ac-6.1
  Scenario: A submission at 00:30 WAT counts against the new WAT day, not the UTC day
    When an automatic Confirmed Submission is made at "2026-10-21T00:30+01:00"
    Then it counts against the WAT day "2026-10-21"

  @boundary @ac-6.1 @r2
  Scenario: A posting queued at 23:59 WAT is in the queue at 00:00 WAT the next day
    Given 5 automatic Confirmed Submissions were made on WAT day "2026-10-20"
    And an eligible strong-Match posting with requisition ID "R-7007" is refused by the cap at "2026-10-20T23:59:30+01:00"
    When the time reaches "2026-10-21T00:00:00+01:00"
    Then the posting for requisition "R-7007" is in the WAT day "2026-10-21" queue
    And it may start an automatic submission when it is reached in the ranking

  @boundary @ac-6.3 @r5
  Scenario: A late confirmation counts against the WAT submission day across midnight
    Given an Uncertain Submission was submitted at "2026-10-20T23:58+01:00"
    When the Candidate marks it confirmed at "2026-10-21T00:05+01:00"
    Then it counts against the WAT day "2026-10-20"

  @boundary @ac-6.5
  Scenario Outline: Duplicate identity is the URL plus requisition ID
    Given an Application exists for "https://boards.greenhouse.io/acme/jobs/1042" with requisition ID "R-1042"
    When the assistant evaluates a Job Posting at "<url>" with requisition ID "<req>"
    Then it is "<result>"

    Examples:
      | url                                         | req    | result                          |
      | https://boards.greenhouse.io/acme/jobs/1042 | R-1042 | refused as a duplicate requisition |
      | https://boards.greenhouse.io/acme/jobs/2077 | R-2077 | held for same-company review    |

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-6.1
  Scenario: Re-running today's submission job does not exceed the cap
    Given today's automatic submission count is 5
    When the submission job runs again on the same WAT day
    Then no new automatic submission starts

  @duplicate @ac-6.1 @r2
  Scenario: A posting refused by the cap twice in one day is queued once
    Given today in WAT is "2026-10-20"
    And today's automatic submission count is 5
    And the posting for requisition "R-6006" is queued for WAT day "2026-10-21"
    When the submission job runs again on the same WAT day
    Then the WAT day "2026-10-21" queue holds requisition "R-6006" exactly once

  @duplicate @ac-1.6 @ac-6.5 @r2
  Scenario: Recording the same existing application twice keeps one record
    Given the Candidate is signed in to the dashboard with their Google account
    And an existing application is recorded for "https://jobs.lever.co/globex/abc-123" with requisition ID "L-77"
    When the Candidate adds an existing application for "https://jobs.lever.co/globex/abc-123" with requisition ID "L-77" again
    Then exactly one existing application is recorded for "https://jobs.lever.co/globex/abc-123" with requisition ID "L-77"

  @duplicate @ac-6.6 @r3
  Scenario: Declining an already declined same-company posting keeps the first reason
    Given the Candidate declined the held posting for requisition "R-2077" at "Acme Payments" with the reason "One application at Acme Payments is enough"
    When a second decline for requisition "R-2077" arrives with the reason "Not interested"
    Then the posting for requisition "R-2077" is still dropped
    And the stored decline reason is "One application at Acme Payments is enough"

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-6.4
  Scenario: A day with no eligible postings submits nothing
    Given today in WAT is "2026-10-20"
    And no eligible strong-Match Job Posting exists
    When the assistant runs submissions for today
    Then today's automatic submission count is 0

  @empty-state @ac-1.6 @r2
  Scenario: A new installation shows no existing applications
    Given the Candidate is signed in to the dashboard with their Google account
    And no existing application is recorded
    When the Candidate opens Existing applications
    Then the page shows "No existing applications recorded"
    And the Candidate can mark the step complete with zero existing applications

  @empty-state @ac-6.1 @r2
  Scenario: A day that ends under the cap queues nothing for tomorrow
    Given today in WAT is "2026-10-20"
    And today's automatic submission count is 3
    And no eligible strong-Match posting remains unsubmitted
    When the WAT day "2026-10-20" ends
    Then the WAT day "2026-10-21" queue holds no carried-over posting

  @empty-state @ac-6.5
  Scenario: With no prior Applications or existing applications, a new requisition is not a duplicate
    Given no Application and no existing application are recorded
    When the assistant tries to create an Application for requisition "R-1042" at "https://boards.greenhouse.io/acme/jobs/1042"
    Then the Application is created

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-1.6 @r2
  Scenario: An unauthenticated request cannot record an existing application
    Given the request is not authenticated
    When the request attempts to add an existing application for "https://jobs.lever.co/globex/abc-123"
    Then the request is refused
    And no existing application is recorded

  @permission @ac-6.6 @r3
  Scenario: An unauthenticated request cannot decline a held same-company posting
    Given a Job Posting for requisition "R-2077" at "Acme Payments" is held for Candidate review
    And the request is not authenticated
    When the request attempts to decline the held posting with the reason "Not interested"
    Then the request is refused
    And the posting for requisition "R-2077" is still held for Candidate review

  @permission @ac-6.3 @r3
  Scenario: An unauthenticated request cannot return an Uncertain Submission to the queue
    Given an Uncertain Submission for requisition "R-3003" was submitted on "2026-10-20"
    And the request is not authenticated
    When the request attempts to mark it "not submitted"
    Then the request is refused
    And requisition "R-3003" is not queued for automatic submission

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @manual @ac-6.1
  Scenario: Two concurrent submission attempts at count 4 start only one
    Given today's automatic submission count is 4
    When two automatic submission attempts for different eligible postings start at the same moment
    Then exactly one submission starts
    And the other attempt does not start

  @concurrent @manual @ac-6.5
  Scenario: Two concurrent attempts for the same requisition create one Application
    Given no Application exists for requisition "R-1042"
    When a discovery run and a pasted link both try to create an Application for requisition "R-1042" at the same moment
    Then exactly one Application exists for requisition "R-1042"

  @concurrent @manual @ac-6.6 @r3
  Scenario: Approving and declining the same held posting at the same moment applies one decision
    Given a Job Posting for requisition "R-2077" at "Acme Payments" is held for Candidate review
    When an approval and a decline for requisition "R-2077" arrive at the same moment
    Then exactly one of the two decisions is recorded
    And the form for requisition "R-2077" is submitted at most once
