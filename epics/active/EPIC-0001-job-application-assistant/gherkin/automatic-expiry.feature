# Source: prd-12-month-expiry.md (sha256 0142c95c…), addendum to prd.r4.md, ACs E1.1–E6.4.
# Specs only (overnight decision N7, 2026-10-22). Nothing here is built yet: every scenario is
# tagged @pending-build until the expiry job ships.
# Decisions:
#   PENDING-1 (always on vs a Candidate setting) and PENDING-2 (skip pending decisions until
#   resolved) are blocking for build. Scenarios that depend on them carry @pending-decision and
#   the decision ID tag (@PENDING-1, @PENDING-2). They follow the PRD recommendation.
#   PROPOSAL-1..7 are non-blocking and written as proposed; their tag names the proposal.
# Copy: new Candidate-visible strings are owned by the Copywriter (E5.1). Only strings the PRD
#   quotes verbatim are asserted exactly ("You", "Automatic, 12 months", the E5.5 and E6.4 lines).
#   Other text is asserted by meaning.
# Clock: all dates are WAT (Africa/Lagos, UTC+1, no daylight saving) unless written with "Z".
# Fixtures: the Candidate is Ada Okafor, ada.okafor@gmail.com. The release date of the expiry job
#   is "2026-06-01" in every scenario except the launch-grace ones, so the 30-day grace (E4.6) has
#   ended before "2026-10-20".

@pending-build
Feature: Automatic 12-month expiry of detailed Application records
  As the Candidate
  I want detailed records deleted automatically 12 months after creation, keeping the minimal requisition record
  So that my stored career data stays bounded and Eve still never applies to the same requisition twice

  # ── E1 Expiry date: happy path and boundary ────────────────

  @happy @boundary @ac-E1.1 @ac-E1.2 @ac-E1.5
  Scenario Outline: An Application is due from 00:00 WAT on the same date one year after creation
    Given the Application for requisition "R-1042" at "Acme Payments" was created at "2025-10-20T09:15:00+01:00"
    And it has a Tailored Document, a stored form read, and an Outcome
    And the global pause is off
    When automatic expiry runs at "<run time>"
    Then the detailed records of "R-1042" are "<state>"

    Examples:
      | run time                  | state   |
      | 2026-10-19T03:00:00+01:00 | kept    |
      | 2026-10-19T23:59:59+01:00 | kept    |
      | 2026-10-20T00:00:00+01:00 | deleted |
      | 2026-10-20T03:00:00+01:00 | deleted |
      | 2026-10-21T03:00:00+01:00 | deleted |

  @boundary @ac-E1.1 @ac-E1.4
  Scenario Outline: The WAT creation date governs, not the UTC date
    Given the Application for requisition "L-77" was created at "<created>"
    When the expiry date of "L-77" is computed
    Then its creation date is "<creation date>"
    And its expiry date is "<expiry date>"

    Examples:
      | created              | creation date | expiry date |
      | 2025-10-19T23:30:00Z | 2025-10-20    | 2026-10-20  |
      | 2025-10-19T22:59:59Z | 2025-10-19    | 2026-10-19  |
      | 2025-10-19T23:00:00Z | 2025-10-20    | 2026-10-20  |
      | 2025-12-31T23:30:00Z | 2026-01-01    | 2027-01-01  |
      | 2025-12-31T22:30:00Z | 2025-12-31    | 2026-12-31  |

  @boundary @ac-E1.4 @ac-E1.5
  Scenario Outline: A creation just after midnight WAT is kept on the UTC anniversary until WAT midnight
    Given the Application for requisition "L-77" was created at "2025-10-19T23:30:00Z"
    And the global pause is off
    When automatic expiry runs at "<run time>"
    Then the detailed records of "L-77" are "<state>"

    Examples:
      | run time             | state   |
      | 2026-10-19T22:59:59Z | kept    |
      | 2026-10-19T23:00:00Z | deleted |

  @boundary @ac-E1.3 @PROPOSAL-1
  Scenario Outline: A 29 February creation date expires on 28 February of the next year
    Given the Application for requisition "A-9" was created at "<created>"
    When the expiry date of "A-9" is computed
    Then its expiry date is "<expiry date>"

    Examples:
      | created                   | expiry date |
      | 2024-02-29T10:00:00+01:00 | 2025-02-28  |
      | 2028-02-29T10:00:00+01:00 | 2029-02-28  |
      | 2024-02-28T10:00:00+01:00 | 2025-02-28  |
      | 2024-03-01T10:00:00+01:00 | 2025-03-01  |
      | 2027-02-28T10:00:00+01:00 | 2028-02-28  |

  @boundary @ac-E1.3 @ac-E1.5 @PROPOSAL-1
  Scenario Outline: A 29 February Application is deleted on 28 February, not 1 March
    Given the Application for requisition "A-9" was created at "2024-02-29T10:00:00+01:00"
    And the release date of the expiry job is "2024-06-01"
    And the global pause is off
    When automatic expiry runs at "<run time>"
    Then the detailed records of "A-9" are "<state>"

    Examples:
      | run time                  | state   |
      | 2025-02-27T03:00:00+01:00 | kept    |
      | 2025-02-28T03:00:00+01:00 | deleted |

  @boundary @ac-E1.3 @ac-E1.4 @PROPOSAL-1
  Scenario: A 29 February WAT creation that is 28 February in UTC expires on 28 February
    Given the Application for requisition "A-9" was created at "2024-02-28T23:30:00Z"
    When the expiry date of "A-9" is computed
    Then its creation date is "2024-02-29"
    And its expiry date is "2025-02-28"

  @boundary @ac-E1.7
  Scenario: The expiry date depends only on the creation instant and the clock
    Given the Application for requisition "R-1042" was created at "2025-10-20T09:15:00+01:00"
    And the server's local time zone is "America/New_York"
    When the expiry date of "R-1042" is computed
    Then its expiry date is "2026-10-20"

  @boundary @ac-E1.6
  Scenario: An Application whose details are already deleted is never due
    Given the Application for requisition "R-1042" was created at "2025-10-20T09:15:00+01:00"
    And the Candidate deleted its detailed records on "2026-03-02"
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then the run counts 0 Applications due
    And the minimal requisition record for "R-1042" still shows it was deleted by the Candidate on "2026-03-02"

  # ── E2 What is deleted and what stays ──────────────────────

  @happy @ac-E2.1
  Scenario: Automatic expiry deletes the same detailed records as manual deletion
    Given the Application for requisition "R-1042" at "Acme Payments" was created at "2025-10-20T09:15:00+01:00"
    And it has a tailored resume with a PDF file and a DOCX file
    And it has a stored form read with 6 questions
    And it has an Outcome "interview" with the excerpt "We'd like to invite you to interview"
    And it has 2 queued notifications and 4 submission events
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then "R-1042" has no Tailored Document, no PDF or DOCX file, no stored form read, and no Outcome
    And "R-1042" has no notification and no submission event

  @happy @ac-E2.2
  Scenario: Automatic expiry clears the detailed fields of the Application
    Given the Application for requisition "R-1042" was created at "2025-10-20T09:15:00+01:00"
    And it has role title "Senior Backend Engineer", a blocked claim, a blocked detail, a blocked question, evidence text, a sample reject reason, a declined reason, and a failure message
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then the role title, blocked claim, blocked detail, blocked question, evidence text, sample reject reason, declined reason, and failure message of "R-1042" are empty

  @happy @ac-E2.3
  Scenario Outline: The final status follows the same rule as manual deletion
    Given the Application for requisition "R-1042" was created at "2025-10-20T09:15:00+01:00"
    And its latest Outcome is "<latest outcome>"
    And its submission state is "<submission state>"
    And its state is "<state>"
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then the minimal requisition record for "R-1042" has final status "<final status>"
    And its details deletion time is "2026-10-20T03:00:00+01:00"

    Examples:
      | latest outcome | submission state | state     | final status |
      | rejected       | confirmed        | submitted | rejected     |
      | none           | confirmed        | submitted | confirmed    |
      | none           | none             | declined  | declined     |
      | none           | failed           | ready     | failed       |

  @happy @ac-E2.4
  Scenario: The minimal requisition record stays and is listed like a manually deleted one
    Given the Application for requisition "R-1042" at "Acme Payments" with URL "https://boards.greenhouse.io/acme/jobs/1042" was created at "2025-10-20T09:15:00+01:00"
    And it has final status "rejected"
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then a minimal requisition record remains with company "Acme Payments", URL "https://boards.greenhouse.io/acme/jobs/1042", requisition ID "R-1042", date "2025-10-20", and final status "rejected"
    And the minimal requisition records list includes "R-1042"

  @sad @ac-E2.4
  Scenario: An automatically expired requisition still blocks a duplicate Application
    Given the detailed records of requisition "R-1042" at "https://boards.greenhouse.io/acme/jobs/1042" were deleted by automatic expiry on "2026-10-20"
    When discovery finds requisition "R-1042" at "https://boards.greenhouse.io/acme/jobs/1042" again on "2026-10-21"
    Then no second Application is created for requisition "R-1042"

  @sad @ac-E2.5
  Scenario Outline: An automatically expired Application refuses further work like a manually deleted one
    Given the detailed records of requisition "R-1042" were deleted by automatic expiry on "2026-10-20"
    When <action> for requisition "R-1042"
    Then <result>

    Examples:
      | action                                         | result                                                  |
      | the Candidate asks to generate documents       | no document is generated for "R-1042"                   |
      | the Candidate asks to submit the Application   | no submission is queued for "R-1042"                    |
      | the Candidate records the Outcome "interview"  | the request is refused with "application_state_conflict" |

  @happy @ac-E2.1 @ac-E2.6
  Scenario: Manual and automatic deletion of identical Applications leave identical results
    Given two identical Applications exist for requisitions "R-1042" and "R-1043", each with documents, a form read, an Outcome, notifications, and submission events
    When the Candidate deletes the detailed records of "R-1042" at "2026-10-20T03:00:00+01:00"
    And automatic expiry deletes the detailed records of "R-1043" at "2026-10-20T03:00:00+01:00"
    Then the remaining rows and files of "R-1042" and "R-1043" are identical apart from the requisition and the record of who deleted them
    And "R-1042" is recorded as deleted by "candidate" and "R-1043" as deleted by "expiry"

  @happy @ac-E2.1
  Scenario: Automatic expiry keeps the data that manual deletion keeps
    Given the Application for requisition "R-1042" was created at "2025-10-20T09:15:00+01:00"
    And its Job Posting has posting text, an Eligibility result, and Match evidence
    And it has AI call rows and spend entries
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then the Job Posting text, Eligibility result, Match evidence, AI call rows, and spend entries of "R-1042" remain

  @happy @ac-E2.1
  Scenario: Automatic expiry keeps the Candidate's settings and profile data
    Given the Candidate has Career Profile version 2, 14 Approved Answers, an uploaded resume, and a recorded existing application at "Globex"
    And the Application for requisition "R-1042" was created at "2025-10-20T09:15:00+01:00"
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then Career Profile version 2, the 14 Approved Answers, the uploaded resume, and the existing application at "Globex" remain

  # ── E3 When it runs ────────────────────────────────────────

  @happy @ac-E3.1 @PROPOSAL-2
  Scenario: Automatic expiry runs once a day at 03:00 WAT
    Given the worker is running
    When the WAT day "2026-10-20" passes
    Then automatic expiry starts once, at "2026-10-20T03:00:00+01:00"
    And a failed run is not retried the same day

  @duplicate @ac-E3.1 @PROPOSAL-2
  Scenario: A second start while a run is in progress does not start a parallel run
    Given automatic expiry started at "2026-10-20T03:00:00+01:00" and is still running
    When another automatic expiry start is requested at "2026-10-20T03:00:30+01:00"
    Then only one automatic expiry run is in progress

  @happy @ac-E3.2
  Scenario: A run catches up Applications missed by earlier runs
    Given Applications were created for requisitions "R-1042" on "2025-10-17", "L-77" on "2025-10-18", and "A-9" on "2025-10-20"
    And automatic expiry did not run on "2026-10-17", "2026-10-18", or "2026-10-19"
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then the detailed records of "R-1042", "L-77", and "A-9" are deleted
    And the run counts 3 Applications due and 3 deleted

  @happy @ac-E3.2
  Scenario: A run does not delete an Application due tomorrow
    Given the Application for requisition "B-5" was created on "2025-10-21"
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then the detailed records of "B-5" are kept

  # ── E3 Global pause and cost pause ─────────────────────────

  @sad @ac-E3.3 @ac-E6.2 @PROPOSAL-3
  Scenario: The global pause stops automatic expiry
    Given the Application for requisition "R-1042" was created on "2025-10-20"
    And the global pause is on
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then the detailed records of "R-1042" are kept
    And the run for "2026-10-20" is recorded with outcome "skipped_global_paused"

  @happy @ac-E3.3 @ac-E3.2 @PROPOSAL-3
  Scenario: The first run after the global pause ends catches up
    Given the Application for requisition "R-1042" was created on "2025-10-20"
    And the global pause was on from "2026-10-19" to "2026-10-22T18:00:00+01:00"
    And the runs on "2026-10-20", "2026-10-21", and "2026-10-22" were recorded as "skipped_global_paused"
    When automatic expiry runs at "2026-10-23T03:00:00+01:00"
    Then the detailed records of "R-1042" are deleted

  @boundary @ac-E3.3 @PROPOSAL-3
  Scenario: A global pause turned on during a run stops later batches
    Given 250 Applications are due on "2026-10-20"
    And automatic expiry started at "2026-10-20T03:00:00+01:00" and committed its first batch of 100
    When the Candidate turns the global pause on before the second batch starts
    Then the first 100 Applications stay deleted
    And the remaining 150 Applications are kept until the first run after the pause ends

  @happy @ac-E3.4
  Scenario: The cost pause does not stop automatic expiry
    Given the Application for requisition "R-1042" was created on "2025-10-20"
    And the global pause is off
    And the cost ceiling for October 2026 has been reached and the cost pause is on
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then the detailed records of "R-1042" are deleted

  @happy @ac-E3.4
  Scenario: Automatic expiry spends nothing and contacts no outside service
    Given 3 Applications are due on "2026-10-20"
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then no AI call, browser attempt, discovery request, or email is made by the run
    And no spend is reserved or recorded by the run

  # ── E3 Skipped states ──────────────────────────────────────

  @sad @ac-E3.5 @ac-E3.7
  Scenario Outline: An Application that is in flight is skipped and retried on the next run
    Given the Application for requisition "R-1042" was created on "2025-10-20"
    And it is <in flight state>
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then the detailed records of "R-1042" are kept
    And the run counts 1 Application skipped as in flight

    Examples:
      | in flight state                           |
      | generating documents                      |
      | claimed for submission                    |
      | being submitted in the browser            |

  @happy @ac-E3.5
  Scenario: An Application that was in flight is deleted on the first run after it finishes
    Given the Application for requisition "R-1042" was created on "2025-10-20"
    And it was being submitted in the browser during the run on "2026-10-20"
    And its submission was confirmed at "2026-10-20T09:40:00+01:00"
    When automatic expiry runs at "2026-10-21T03:00:00+01:00"
    Then the detailed records of "R-1042" are deleted
    And its minimal requisition record has final status "confirmed"

  @sad @ac-E3.6 @ac-E3.7 @pending-decision @PENDING-2
  Scenario Outline: An Application waiting on a Candidate decision is skipped
    Given the Application for requisition "R-1042" was created on "2025-10-20"
    And it is <pending state>
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then the detailed records of "R-1042" are kept
    And the run counts 1 Application skipped as pending decision

    Examples:
      | pending state                                 |
      | an Uncertain Submission                       |
      | a Blocked Application                         |
      | queued for submission                         |
      | a sample awaiting the Candidate's review      |

  @happy @ac-E3.6 @pending-decision @PENDING-2
  Scenario Outline: A pending Application is deleted on the first run after the Candidate resolves it
    Given the Application for requisition "R-1042" was created on "2025-10-20"
    And it was <pending state> during the runs on "2026-10-20" and "2026-10-21"
    And on "2026-10-21" at 14:00 WAT the Candidate <resolution>
    When automatic expiry runs at "2026-10-22T03:00:00+01:00"
    Then the detailed records of "R-1042" are deleted

    Examples:
      | pending state                            | resolution                                    |
      | an Uncertain Submission                  | marks it as submitted                         |
      | a Blocked Application                    | declines it                                   |
      | queued for submission                    | cancels the queued submission                 |
      | a sample awaiting the Candidate's review | rejects the sample with a reason              |

  @happy @ac-E3.7 @pending-decision @PENDING-2
  Scenario: Skipped Applications do not stop the rest of the run
    Given Applications due on "2026-10-20" exist for requisitions "R-1042", "L-77", "A-9", and "B-5"
    And "L-77" is generating documents
    And "A-9" is a Blocked Application
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then the detailed records of "R-1042" and "B-5" are deleted
    And the run counts 4 due, 2 deleted, 1 skipped as in flight, and 1 skipped as pending decision

  @happy @ac-E3.1 @pending-decision @PENDING-1
  Scenario: Automatic expiry is always on
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate opens Data and privacy
    Then no setting is offered to turn automatic expiry off

  # ── E4 Idempotency ─────────────────────────────────────────

  @duplicate @ac-E4.1
  Scenario: Running twice on the same day deletes nothing the second time
    Given Applications due on "2026-10-20" exist for requisitions "R-1042" and "L-77"
    And automatic expiry ran at "2026-10-20T03:00:00+01:00" and deleted both
    When automatic expiry runs again at "2026-10-20T11:00:00+01:00"
    Then the run counts 0 Applications due and 0 deleted
    And the minimal requisition records of "R-1042" and "L-77" keep the deletion time "2026-10-20T03:00:00+01:00"

  @boundary @ac-E4.1 @ac-E3.5
  Scenario: The state is checked again under the row lock before deletion
    Given the Application for requisition "R-1042" was created on "2025-10-20"
    And it was not in flight when automatic expiry selected it at "2026-10-20T03:00:00+01:00"
    And document generation started for it before automatic expiry locked it
    When automatic expiry locks and re-checks "R-1042"
    Then the detailed records of "R-1042" are kept
    And the run counts 1 Application skipped as in flight

  # ── E4 Concurrent / race ───────────────────────────────────

  @concurrent @ac-E4.2
  Scenario Outline: An Application locked by other work is skipped and retried next run
    Given the Application for requisition "R-1042" was created on "2025-10-20"
    And <other work> holds the lock on "R-1042" during the run at "2026-10-20T03:00:00+01:00"
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then automatic expiry does not wait for the lock
    And the run counts 1 Application skipped as locked
    And "R-1042" is still due on the run at "2026-10-21T03:00:00+01:00"

    Examples:
      | other work                              |
      | a manual deletion by the Candidate      |
      | recording an Outcome                    |
      | a submission claim                      |

  @concurrent @ac-E4.2
  Scenario: An Application the Candidate deleted during the run is not counted
    Given the Application for requisition "R-1042" was created on "2025-10-20"
    And automatic expiry selected "R-1042" at "2026-10-20T03:00:00+01:00"
    And the Candidate's manual deletion of "R-1042" committed before automatic expiry locked it
    When automatic expiry reaches "R-1042"
    Then the run does not count "R-1042" as deleted, skipped, or failed
    And the minimal requisition record of "R-1042" is recorded as deleted by "candidate"

  @concurrent @ac-E4.2 @ac-E2.5
  Scenario: An Outcome recorded after automatic expiry commits is refused
    Given automatic expiry deleted the detailed records of requisition "R-1042" at "2026-10-20T03:00:00+01:00"
    When an Outcome "rejected" for "R-1042" is recorded at "2026-10-20T03:00:01+01:00"
    Then the request is refused with "application_state_conflict"

  # ── E4 Batches and failure ─────────────────────────────────

  @boundary @ac-E4.3
  Scenario Outline: Due Applications are deleted in batches of at most 100
    Given <due> Applications are due on "2026-10-20"
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then the run commits <batches> batches
    And no batch holds more than 100 Applications
    And the run counts <due> deleted

    Examples:
      | due | batches |
      | 1   | 1       |
      | 100 | 1       |
      | 101 | 2       |
      | 250 | 3       |

  @sad @ac-E4.3 @ac-E6.2
  Scenario: A failed batch rolls back alone and later batches still run
    Given 250 Applications are due on "2026-10-20"
    And the second batch of 100 fails before it commits
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then the first 100 Applications and the last 50 Applications are deleted
    And the 100 Applications of the second batch are untouched and still due
    And the run counts 250 due, 150 deleted, and 100 failed

  @sad @ac-E4.4 @ac-E6.2
  Scenario: A file that cannot be removed does not undo the deletion
    Given the Application for requisition "R-1042" was created on "2025-10-20"
    And it has a tailored resume with a PDF file and a DOCX file
    And the PDF file cannot be removed
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then the detailed records of "R-1042" are deleted
    And the DOCX file is removed
    And the run counts 1 file not removed

  @happy @ac-E4.4 @PROPOSAL-4
  Scenario Outline: The run removes old document files that no Tailored Document refers to
    Given a document file "<file>" that no Tailored Document refers to was written at "<written>"
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then the file "<file>" is "<state>"

    Examples:
      | file                           | written                   | state   |
      | 9d1c-resume-left-behind.pdf    | 2026-10-19T02:59:59+01:00 | removed |
      | 9d1c-resume-left-behind.docx   | 2026-10-19T03:00:01+01:00 | kept    |

  @happy @ac-E4.4 @PROPOSAL-4
  Scenario: The sweep keeps document files that a Tailored Document refers to
    Given the Application for requisition "L-77" was created on "2026-01-10"
    And its tailored resume PDF file was written on "2026-01-10"
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then the tailored resume PDF file of "L-77" is kept

  @sad @ac-E4.5
  Scenario: A crash mid-run leaves each Application fully deleted or untouched
    Given 250 Applications are due on "2026-10-20"
    And the worker stops after the first batch of 100 commits and during the second batch
    When the worker restarts and automatic expiry runs at "2026-10-21T03:00:00+01:00"
    Then no Application has some detailed records deleted and others kept
    And all 250 Applications have their detailed records deleted

  # ── E4 Launch grace ────────────────────────────────────────

  @boundary @ac-E4.6 @PROPOSAL-5
  Scenario Outline: Applications already past 12 months at launch wait 30 days
    Given the expiry job is released on "2026-11-01"
    And the Application for requisition "R-1042" was created on "2025-09-15"
    When automatic expiry runs at "<run time>"
    Then the detailed records of "R-1042" are "<state>"

    Examples:
      | run time                  | state   |
      | 2026-11-01T03:00:00+01:00 | kept    |
      | 2026-11-30T03:00:00+01:00 | kept    |
      | 2026-12-01T03:00:00+01:00 | deleted |

  @boundary @ac-E4.6 @PROPOSAL-5
  Scenario Outline: An expiry date inside the grace period moves to the end of the grace
    Given the expiry job is released on "2026-11-01"
    And the Application for requisition "L-77" was created on "<created>"
    When the expiry date of "L-77" is computed
    Then its expiry date is "<expiry date>"

    Examples:
      | created    | expiry date |
      | 2025-11-15 | 2026-12-01  |
      | 2025-11-30 | 2026-12-01  |
      | 2025-12-01 | 2026-12-01  |
      | 2025-12-02 | 2026-12-02  |

  @boundary @ac-E4.6 @PROPOSAL-5
  Scenario: Nothing is deleted in the first 30 days after release
    Given the expiry job is released on "2026-11-01"
    And 40 Applications were created between "2024-01-05" and "2025-11-30"
    When automatic expiry runs every day from "2026-11-01" to "2026-11-30"
    Then no detailed record is deleted

  # ── E5 What the Candidate sees ─────────────────────────────

  @happy @ac-E5.1
  Scenario: The Retention section says detailed records are deleted automatically
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate opens Data and privacy
    Then the Retention section says detailed records are deleted automatically 12 months after creation, on the same date one year later
    And the Retention section says minimal requisition records stay
    And the Retention section no longer says "Nothing is deleted automatically."

  @happy @ac-E5.2 @PROPOSAL-6
  Scenario: The Retention section shows how many Applications are due in the next 30 days
    Given the Candidate is signed in to the dashboard with their Google account
    And today is "2026-10-20"
    And Applications with details exist with expiry dates "2026-10-24", "2026-11-03", "2026-11-19", and "2026-11-20"
    When the Candidate opens Data and privacy
    Then the Retention section shows 3 Applications due in the next 30 days
    And the Retention section shows the earliest expiry date "24 Oct 2026"

  @empty-state @ac-E5.2 @PROPOSAL-6
  Scenario: The Retention section shows a no-records line when nothing is due in the next 30 days
    Given the Candidate is signed in to the dashboard with their Google account
    And today is "2026-10-20"
    And the only Application with details has expiry date "2026-11-20"
    When the Candidate opens Data and privacy
    Then the Retention section says no records are due in the next 30 days
    And no earliest expiry date is shown

  @empty-state @ac-E5.2 @PROPOSAL-6
  Scenario: A new Candidate with no Applications sees the no-records line
    Given the Candidate is signed in to the dashboard with their Google account
    And no Application exists
    When the Candidate opens Data and privacy
    Then the Retention section says no records are due in the next 30 days

  @happy @ac-E5.2 @ac-E5.6
  Scenario: An Application record shows its expiry date while its details exist
    Given the Candidate is signed in to the dashboard with their Google account
    And the Application for requisition "R-1042" was created at "2025-10-19T23:30:00Z"
    When the Candidate opens the Application record for requisition "R-1042"
    Then the record shows the expiry date "20 Oct 2026"

  @happy @ac-E5.2 @ac-E5.6
  Scenario: A deleted Application shows no expiry date
    Given the Candidate is signed in to the dashboard with their Google account
    And the detailed records of requisition "R-1042" were deleted by automatic expiry on "2026-10-20"
    When the Candidate opens the Application record for requisition "R-1042"
    Then the record shows the minimal record view
    And no expiry date is shown

  @happy @ac-E5.3 @ac-E6.1
  Scenario: The minimal requisition records list shows who deleted each record
    Given the Candidate is signed in to the dashboard with their Google account
    And the Candidate deleted the detailed records of requisition "L-77" on "2026-03-02"
    And automatic expiry deleted the detailed records of requisition "R-1042" on "2026-10-20"
    When the Candidate opens the minimal requisition records on Data and privacy
    Then the row for "L-77" shows deleted by "You"
    And the row for "R-1042" shows deleted by "Automatic, 12 months"

  @happy @ac-E5.3 @ac-E6.1
  Scenario: Records deleted before the change show "You"
    Given the detailed records of requisition "A-9" were deleted by the Candidate on "2026-05-11", before the record of who deleted them existed
    When the record of who deleted them is added
    Then "A-9" is recorded as deleted by "candidate"
    And the minimal requisition records list shows "A-9" deleted by "You"

  @happy @ac-E5.4 @PROPOSAL-7
  Scenario: The daily summary reports how many records were deleted automatically
    Given automatic expiry deleted the detailed records of 3 Applications at "2026-10-20T03:00:00+01:00"
    When the daily summary for "2026-10-20" is sent to "ada.okafor@gmail.com"
    Then it contains one line with the count 3 of Applications deleted automatically
    And it names no company, role, or requisition for those Applications
    And no separate email about automatic deletion is sent

  @empty-state @ac-E5.4 @PROPOSAL-7
  Scenario: The daily summary has no automatic-deletion line when nothing was deleted
    Given automatic expiry deleted no Application on "2026-10-20"
    When the daily summary for "2026-10-20" is sent to "ada.okafor@gmail.com"
    Then it has no line about automatic deletion

  @boundary @ac-E5.5 @pending-decision @PENDING-2
  Scenario Outline: Records waiting on a decision 30 days past expiry are counted in the Retention section
    Given the Candidate is signed in to the dashboard with their Google account
    And today is "<today>"
    And the Blocked Application for requisition "R-1042" had expiry date "2026-10-20" and has been skipped as pending decision
    When the Candidate opens Data and privacy
    Then <result>

    Examples:
      | today      | result                                                                                         |
      | 2026-11-18 | the Retention section shows no line about records waiting for a decision                       |
      | 2026-11-19 | the Retention section shows "1 records are past 12 months and wait for your decision"          |

  @happy @ac-E5.5 @pending-decision @PENDING-2
  Scenario: The waiting-records line links to the filtered Application list
    Given the Candidate is signed in to the dashboard with their Google account
    And today is "2026-12-01"
    And the Uncertain Submission for "R-1042" and the Blocked Application for "L-77" had expiry date "2026-10-20" and are still skipped as pending decision
    And the Application for "A-9" had expiry date "2026-10-20" and is generating documents
    When the Candidate opens Data and privacy
    And the Candidate follows the link in "2 records are past 12 months and wait for your decision"
    Then the Application list shows "R-1042" and "L-77"
    And the Application list does not show "A-9"

  @happy @ac-E5.6
  Scenario: Retention information introduces no new error
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate opens Data and privacy and an Application record
    Then each response uses only the existing error codes

  # ── E6 Audit and logging ───────────────────────────────────

  @happy @ac-E6.2 @pending-decision @PENDING-2
  Scenario: Each run records one row of counts
    Given Applications due on "2026-10-20" exist for requisitions "R-1042", "L-77", "A-9", "B-5", and "C-3"
    And "L-77" is generating documents
    And "A-9" is a Blocked Application
    And "B-5" is locked by a manual deletion during the run
    And the PDF file of "C-3" cannot be removed
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then one run row is recorded for "2026-10-20" with outcome "completed"
    And it records a start time and a finish time
    And it counts 5 due, 2 deleted, 1 skipped as in flight, 1 skipped as pending decision, 1 skipped as locked, 0 failed, and 1 file not removed

  @happy @ac-E6.2 @ac-E6.3
  Scenario: The run row and the logs hold no career data
    Given the Application for requisition "R-1042" at "Acme Payments" with role "Senior Backend Engineer" and URL "https://boards.greenhouse.io/acme/jobs/1042" is due on "2026-10-20"
    And its tailored resume is named "Ada-Okafor-Acme-Payments.pdf"
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then neither the run row nor the run's logs contain "Acme Payments", "Senior Backend Engineer", "https://boards.greenhouse.io/acme/jobs/1042", "R-1042", or "Ada-Okafor-Acme-Payments.pdf"

  @sad @ac-E6.3
  Scenario: An Application identifier is logged only when it fails
    Given 150 Applications are due on "2026-10-20"
    And the second batch of 50 fails before it commits
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then a warning lists the 50 Application identifiers of the failed batch
    And no Application identifier is logged for the 100 deleted Applications

  @sad @ac-E6.4 @ac-E6.2
  Scenario: A failed run is shown in the Retention section until a later run completes
    Given the Candidate is signed in to the dashboard with their Google account
    And the run on "2026-10-20" was recorded with outcome "failed"
    When the Candidate opens Data and privacy on "2026-10-20"
    Then the Retention section shows "Automatic deletion failed on 20 Oct 2026. It will try again tomorrow."

  @happy @ac-E6.4
  Scenario: The failure line clears once a later run completes
    Given the Candidate is signed in to the dashboard with their Google account
    And the run on "2026-10-20" was recorded with outcome "failed"
    And the run on "2026-10-21" was recorded with outcome "completed"
    When the Candidate opens Data and privacy on "2026-10-21"
    Then the Retention section shows no automatic deletion failure

  @boundary @ac-E6.4 @PROPOSAL-3
  Scenario: A paused run does not clear the failure line
    Given the Candidate is signed in to the dashboard with their Google account
    And the run on "2026-10-20" was recorded with outcome "failed"
    And the run on "2026-10-21" was recorded with outcome "skipped_global_paused"
    When the Candidate opens Data and privacy on "2026-10-21"
    Then the Retention section shows "Automatic deletion failed on 20 Oct 2026. It will try again tomorrow."

  # ── Empty state ────────────────────────────────────────────

  @empty-state @ac-E3.2 @ac-E6.2
  Scenario: A run with nothing due completes and records zero counts
    Given every Application was created after "2025-10-20"
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then no detailed record is deleted
    And one run row is recorded for "2026-10-20" with outcome "completed" and 0 due

  @empty-state @ac-E6.2
  Scenario: A run with no Applications at all completes
    Given no Application exists
    When automatic expiry runs at "2026-10-20T03:00:00+01:00"
    Then one run row is recorded for "2026-10-20" with outcome "completed" and 0 due

  # ── Permission ─────────────────────────────────────────────

  @permission @ac-E5.2
  Scenario: An unauthenticated request cannot read retention information
    Given the request is not authenticated
    When the request asks for the retention information
    Then the request is refused
    And no count or expiry date is returned

  @permission @ac-E3.1
  Scenario: Automatic expiry cannot be started by a dashboard request
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate looks for a way to run automatic expiry now
    Then no action to start automatic expiry is offered

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   69  (all automated, 0 @manual; outlines expand to 108 test cases)
# Path coverage:     happy, sad, boundary, permission, duplicate, empty-state, concurrent.
#                    No validation path: the job takes no Candidate input.
# Pending:           @pending-decision @PENDING-1 (always on), @PENDING-2 (skip pending decisions).
# Gaps:              E1.7 unit tests and E2.6 fixture test are engineering tests; the scenarios
#                    state the behaviour they prove. E5.1/E5.2 copy is by meaning until the
#                    Copywriter replaces C-DATA-1.
# ─────────────────────────────────────────────────────────────────────
