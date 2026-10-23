# Revision r4 (2026-10-21)
# Revision r3 (2026-10-21)
# Revision r2 (2026-10-21)
# Source: EPIC-0002 prd.r4.md — User story 4; Acceptance criteria 1.2–1.21 (with 3.9, 5.18, 5.19, 6.6, 7.7, 10.4, 11.3)
# AC IDs are <section>.<position> in prd.r4.md's acceptance criteria (1.3 = third bullet of section 1).
# Personas: the Operator is Ada Okafor, Google sub "google-sub-ada-0001", Google sign-in email
#   "ada.okafor@gmail.com". Her slice 6 notification address NOTIFY_TO is "ada.alerts@okafor.dev".
# Exact UI and boot error copy is not defined by the PRD (GAP-G1). Scenarios assert the refusal,
#   the named key or setting, and unchanged state, not full message strings.
# r2: the built state the migration carries over (main fbe2b50; slice/06-notifications f086dc9):
#   - (r4, prd.r4.md AC 1.1, C27) main has 0010-cost-ceiling (slice 7) and 0011-postings-paging-filter (slice 8);
#     EPIC-0003 renumbers its access-request migration to 0012. The tenancy migration takes the next free number
#     when A1 starts: expected 0013-multi-candidate, with the D11 cutover at 0014-spend-per-candidate. Scenarios
#     use those expected values and "0014-access-request" as the schema before tenancy; if EPIC-0003 has not
#     merged, read 0011-postings-paging-filter, 0012 and 0013. r3 said 0011 and 0012; r2 said 0009 and 0010.
#   - slice 5 tables: existing_application, activation_state (singleton), submission_day (one row per
#     WAT day, key wat_day), submission_event, application_form_read, and the application submission
#     columns (submitted_wat_day, queued_for_wat_day).
#   - slice 6 tables: notification_outbox (kind, status pending|sending|sent|failed|skipped, attempts,
#     next_attempt_at, last_error, wat_day), notification_sender_state (stays installation-wide).
# r2 alignment (architecture.r2.md migration column map, final; r4: the migration is 0013): the tenancy migration renames
#   submission_day.wat_day -> day, application.submitted_wat_day -> submitted_local_day,
#   application.queued_for_wat_day -> queued_for_local_day, notification_outbox.wat_day -> local_day,
#   and adds application.submitted_local_day_zone = "Africa/Lagos" for existing rows. Values are copied
#   unchanged; "equal the recorded values" compares through this column map.
#   - env keys: GMAIL_SMTP_USER, GMAIL_SMTP_APP_PASSWORD, NOTIFY_TO, PUBLIC_ORIGIN,
#     NOTIFY_DAILY_SUMMARY_ENABLED; editable settings evaluation_setting.hours_time_zone and
#     hours_cutoff, candidate_setting.work_authorization.
#   R2-6: the migration refuses, naming the setting, when hours_cutoff is "00:00" or work_authorization
#     is not one of the texts the slice 5 classifier reads as Nigeria only.
# The migration feature is EPIC-0002 slice A. The golden snapshots it compares against are slice A0.
# r3 (prd.r4.md AC 1.2, 1.10 to 1.12, 1.21; architecture.r4.md "Migration of the owner"): the built slice 7 state.
#   - spend_entry (id, month, category hosting|ai|browser|discovery|email, sub_budget form_agent, purpose,
#     status reserved|settled|released, reserved and actual micro-USD, application and attempt links,
#     created_at, settled_at). ai and browser rows become Ada's; hosting, discovery and email rows are shared
#     and carry no Candidate ID. A month's spend is settled actual plus open reservations, in micro-USD.
#   - spend_month (one row per WAT month, ceiling, raised_at) and the slice 7 control_state columns (global
#     pause and its time; cost pause, its month, refused action, estimate, last cleared time) stay
#     installation-wide and untouched until slice D (cutover migration, expected 0014, spend-ceilings.feature).
#   - notification_outbox kind cost_pause (E4, with payload) becomes Ada's; outcome rows become Ada's;
#     application.details_deleted_at and final_status are copied, and a minimal record keeps blocking.
#   - Form-agent caps as built: USD 0.03 per attempt, USD 5.00 per month. Until slice D they count the
#     whole installation, which after migration is still only Ada's form-agent rows.

Feature: Migration of the existing Candidate and Operator bootstrap
  As the Operator
  I want my existing Career Profile, Approved Answers, settings, Applications, submissions, emails and approvals carried over unchanged
  So that inviting others does not change how Eve works for me

  Background:
    Given a single-Candidate installation at schema "0014-access-request" where "CANDIDATE_GOOGLE_SUB" is "google-sub-ada-0001"
    And the installation holds Ada's resume upload, Career Profile versions 1 and 2, 14 Approved Answers, salary answers, preferred pay, contact details, settings, AI provider approval, 212 Job Postings with Eligibility results and Match evidence, 9 Applications with Tailored Documents, AI call records and 1 active session
    And "evaluation_setting" holds time zone "Africa/Lagos" and latest work hour "23:00"
    And "candidate_setting" holds work authorization "none outside Nigeria"

  # ── Happy path: Candidate and row ownership ─────────────────

  @happy @ac-1.2
  Scenario: The migration creates one Candidate for the owner with the Operator role
    When the multi-Candidate migration runs
    Then exactly one Candidate exists
    And that Candidate is bound to Google sub "google-sub-ada-0001"
    And that Candidate has the Operator role

  @happy @ac-1.1 @ac-1.2 @r4
  Scenario Outline: The tenancy migration takes the next free number when slice A1 starts
    Given "main" ends at migration "<last on main>" when slice A1 starts
    When the list of applied migrations is read after the multi-Candidate migration runs
    Then the multi-Candidate migration is recorded as "<tenancy>" immediately after "<last on main>"
    And no earlier migration number was replaced or reused

    Examples:
      | last on main                | tenancy               |
      | 0014-access-request         | 0013-multi-candidate  |
      | 0011-postings-paging-filter | 0012-multi-candidate  |

  @happy @ac-1.1 @r4
  Scenario: With EPIC-0003 merged first the expected numbers are 0012, 0013 and 0014
    Given EPIC-0003 merged after slice 8 with its access-request migration renumbered to "0014-access-request"
    When slices A1 and D have both been applied
    Then the applied migrations end "0010-cost-ceiling", "0011-postings-paging-filter", "0014-access-request", "0013-multi-candidate", "0014-spend-per-candidate"

  @sad @ac-1.1 @r4
  Scenario: Two migrations with the same number are refused
    Given the migration list holds "0011-postings-paging-filter" and an unrenumbered "0011-access-request"
    When the migration list test runs
    Then the test fails naming the duplicate number "0011"

  @happy @ac-1.2
  Scenario Outline: Every existing row is assigned to the owner's Candidate
    When the multi-Candidate migration runs
    Then every "<record kind>" record belongs to Ada's Candidate
    And no "<record kind>" record lacks an owning Candidate

    Examples:
      | record kind            |
      | resume upload          |
      | Career Profile version |
      | Approved Answer        |
      | salary answer          |
      | preferred pay          |
      | contact details        |
      | settings               |
      | AI provider approval   |
      | Job Posting evaluation |
      | Eligibility result     |
      | Match evidence         |
      | Application            |
      | Tailored Document      |
      | AI call                |
      | session                |

    @r2
    Examples: Slice 5 and slice 6 records
      | record kind                  |
      | existing application         |
      | Activation Gate state        |
      | submission day count         |
      | submission event             |
      | application form read        |
      | notification outbox row      |

    @r3
    Examples: Slice 7 records
      | record kind                  |
      | Outcome                      |
      | minimal record               |
      | cost pause outbox row        |

  @happy @ac-1.2 @r3
  Scenario Outline: Slice 7 spend entries are split between the owner and shared spend by category
    Given before migration a "<category>" spend entry of "USD 0.40" exists for October 2026
    When the multi-Candidate migration runs
    Then that spend entry <owner>
    And its amount is still "USD 0.40"

    Examples:
      | category  | owner                          |
      | ai        | belongs to Ada's Candidate     |
      | browser   | belongs to Ada's Candidate     |
      | hosting   | is shared and has no Candidate |
      | discovery | is shared and has no Candidate |
      | email     | is shared and has no Candidate |

  @happy @ac-1.2 @r3
  Scenario: A posting evaluation entry from before migration is the owner's spend
    Given before migration an "ai" spend entry with purpose "job_posting_evaluation" exists
    When the multi-Candidate migration runs
    Then that spend entry belongs to Ada's Candidate
    And it counts toward Ada's spend for its month

  @happy @ac-1.2 @r3
  Scenario: The spend months and slice 7 pause state stay installation-wide until slice D
    Given before migration "spend_month" holds rows for August, September and October 2026
    And "control_state" holds the slice 7 global pause and cost pause columns
    When the multi-Candidate migration runs
    Then every "spend_month" row is unchanged and carries no Candidate ID
    And the slice 7 "control_state" columns are unchanged and carry no Candidate ID
    And no per-Candidate ceiling or Candidate cost pause exists

  @happy @ac-1.2 @r2
  Scenario: The pause flags become the installation's global pause and global cost pause
    Given before migration "control_state" has "global_paused" true and "cost_paused" false
    When the multi-Candidate migration runs
    Then the installation's global pause is on
    And the installation's global cost pause is off
    And no Candidate pause, Operator pause or Candidate cost pause is set for Ada

  @happy @ac-1.2 @r2
  Scenario: The notification sender state stays installation-wide
    Given before migration "notification_sender_state" records the sender as configured
    When the multi-Candidate migration runs
    Then exactly one sender state record exists for the installation
    And it records the sender as configured
    And it carries no Candidate ID

  # ── Happy path: slice 5 state is unchanged ──────────────────

  @happy @ac-1.3 @r2
  Scenario Outline: The owner's Activation Gate values carry over exactly
    Given before migration Ada's Activation Gate has existing applications completed at "<completed>", gate passed at "<passed>" and automatic submission "<automatic>"
    When the multi-Candidate migration runs
    Then Ada's existing applications completed time is "<completed>"
    And Ada's gate passed time is "<passed>"
    And Ada's automatic submission switch is "<automatic>"

    Examples:
      | completed                 | passed                    | automatic |
      | 2026-10-12T10:04:00+01:00 | 2026-10-18T16:20:00+01:00 | on        |
      | 2026-10-12T10:04:00+01:00 | 2026-10-18T16:20:00+01:00 | off       |
      | 2026-10-12T10:04:00+01:00 | none                      | off       |
      | none                      | none                      | off       |

  @happy @ac-1.3 @r2
  Scenario Outline: Every Application keeps its submission state and evidence
    Given before migration Ada's Application for requisition "<requisition>" has submission state "<state>" and its submission columns are recorded
    When the multi-Candidate migration runs
    Then that Application's submission state is "<state>"
    And its submission kind, attempt number, evidence kind and evidence detail equal the recorded values
    And its Blocked reason and detail, sample state, same-company approval and cover letter status equal the recorded values
    And its "submitted_local_day" and "queued_for_local_day" equal the recorded "submitted_wat_day" and "queued_for_wat_day"

    Examples:
      | requisition | state          |
      | R-1001      | queued         |
      | R-1002      | submit_claimed |
      | R-1003      | submitting     |
      | R-1004      | confirmed      |
      | R-1005      | uncertain      |
      | R-1006      | blocked        |
      | R-1007      | manual         |
      | R-1008      | not_submitted  |
      | R-1009      | declined       |

  @happy @ac-1.3 @r2
  Scenario: Existing applications keep their normalised URLs and still block duplicates
    Given before migration Ada recorded the existing application "Frontend Engineer" at "Acme Payments" with URL "https://boards.greenhouse.io/acme/jobs/4471?gh_src=li"
    And its stored URL is the normalised form "https://boards.greenhouse.io/acme/jobs/4471"
    When the multi-Candidate migration runs
    And Discovery finds a Job Posting for Ada whose application URL is "https://boards.greenhouse.io/acme/jobs/4471?utm_source=x"
    Then the existing application's stored URL is still "https://boards.greenhouse.io/acme/jobs/4471"
    And the posting is refused for Ada as a duplicate of her existing application

  @happy @ac-1.3 @r2
  Scenario: Today's automatic count is the same before and after migration
    Given today in "Africa/Lagos" is "2026-10-22"
    And before migration Ada has 3 automatic submissions with "submitted_wat_day" "2026-10-22"
    When the multi-Candidate migration runs at "2026-10-22T11:30:00+01:00"
    Then Ada has 3 automatic submissions with "submitted_local_day" "2026-10-22" and "submitted_local_day_zone" "Africa/Lagos"
    And Ada's automatic submission count for "2026-10-22" is 3
    And Ada can have exactly 2 more automatic submissions on "2026-10-22"

  @happy @ac-1.3 @r2
  Scenario: Past cap days carry over unchanged for the owner
    Given before migration "submission_day" has rows with "wat_day" "2026-10-20" and "2026-10-21"
    And the submission day counts are "2026-10-20": 5 and "2026-10-21": 4
    When the multi-Candidate migration runs
    Then "submission_day" has Ada's rows with "day" "2026-10-20" and "2026-10-21"
    And Ada's automatic submission count for "2026-10-20" is 5
    And Ada's automatic submission count for "2026-10-21" is 4

  # ── Happy path: slice 6 state is unchanged ──────────────────

  @happy @ac-1.4 @r2
  Scenario Outline: Every outbox row keeps its kind, status, attempts, next attempt and last error
    Given before migration an outbox row of kind "<kind>" has status "<status>", attempts <attempts>, next attempt "<next>" and last error "<error>"
    When the multi-Candidate migration runs
    Then that outbox row belongs to Ada's Candidate
    And its kind, status, attempts, next attempt time and last error equal the recorded values

    Examples:
      | kind          | status  | attempts | next                      | error             |
      | confirmed     | pending | 0        | none                      | none              |
      | blocked       | pending | 2        | 2026-10-22T10:20:00+01:00 | timeout           |
      | confirmed     | sending | 1        | none                      | none              |
      | confirmed     | sent    | 1        | none                      | none              |
      | blocked       | failed  | 5        | none                      | auth_failed       |
      | daily_summary | failed  | 1        | none                      | interrupted       |
      | uncertain     | skipped | 0        | none                      | none              |
      | daily_summary | sent    | 1        | none                      | none              |

  @happy @ac-1.4 @r2
  Scenario: A pending email from before migration is sent exactly once after it
    Given before migration Ada's Confirmed Submission email for requisition "R-1004" is pending with 0 attempts
    And the Gmail sender is configured
    When the multi-Candidate migration runs
    And the sender runs twice
    Then exactly one success email for requisition "R-1004" is sent
    And the outbox row is "sent"

  @happy @ac-1.4 @r2
  Scenario: A retry scheduled before migration continues on its schedule
    Given before migration Ada's blocked email for requisition "R-1006" failed its 2nd attempt and its next attempt is "2026-10-22T10:20:00+01:00"
    When the multi-Candidate migration runs at "2026-10-22T10:05:00+01:00"
    And the sender runs at "2026-10-22T10:10:00+01:00"
    Then the blocked email for requisition "R-1006" is not attempted
    And when the sender runs at "2026-10-22T10:20:00+01:00" its 3rd attempt is made

  @happy @ac-1.4 @r2
  Scenario Outline: Rows already finished before migration are not resent
    Given before migration Ada's outbox row of kind "<kind>" has status "<status>"
    When the multi-Candidate migration runs
    And the sender runs
    Then no email is sent for that row
    And its status is still "<status>"

    Examples:
      | kind      | status  |
      | confirmed | sent    |
      | blocked   | failed  |
      | uncertain | skipped |

  @happy @ac-1.4 @r2
  Scenario: A daily summary written before migration blocks a second summary for that day
    Given "NOTIFY_DAILY_SUMMARY_ENABLED" is "1"
    And before migration a daily summary outbox row exists with "wat_day" "2026-10-21"
    When the multi-Candidate migration runs on "2026-10-21" at 21:30 WAT
    And the daily summary job runs again for "2026-10-21"
    Then that row belongs to Ada with "local_day" "2026-10-21"
    And exactly one daily summary row exists for Ada for "2026-10-21"

  @happy @ac-1.4 @r2
  Scenario: The Gmail sender keeps reading its settings from the server environment
    Given the worker environment sets "GMAIL_SMTP_USER" to "ada.okafor@gmail.com" and "GMAIL_SMTP_APP_PASSWORD" to an app password
    When the multi-Candidate migration runs and the worker starts
    Then the sender is configured
    And emails are sent through Gmail SMTP signed in as "ada.okafor@gmail.com"
    And no database row holds the app password

  @happy @ac-1.4 @ac-10.6 @r2
  Scenario Outline: The daily summary switch keeps its meaning after migration
    Given "NOTIFY_DAILY_SUMMARY_ENABLED" is "<value>"
    When the multi-Candidate migration runs and the worker starts
    Then the daily summary for Ada is "<schedule>"

    Examples:
      | value | schedule                         |
      | 1     | scheduled for 21:00 Africa/Lagos |
      | 0     | not scheduled                    |
      |       | not scheduled                    |

  # ── r3: slice 7 spend is unchanged (AC 1.10) ─────────────────

  @happy @ac-1.10 @r3
  Scenario Outline: Every spend entry keeps every recorded value
    Given before migration a spend entry with status "<status>", category "<category>" and form-agent marker "<marker>" is recorded with every column
    When the multi-Candidate migration runs
    Then its ID, month, category, form-agent marker, purpose, status, reserved and actual amounts, Application and attempt links and timestamps equal the recorded values

    Examples:
      | status   | category  | marker     |
      | settled  | ai        | none       |
      | settled  | ai        | form_agent |
      | reserved | ai        | form_agent |
      | released | ai        | none       |
      | settled  | browser   | none       |
      | reserved | browser   | none       |
      | settled  | hosting   | none       |
      | settled  | discovery | none       |
      | settled  | email     | none       |

  @happy @ac-1.10 @r3
  Scenario Outline: Each month's spend total is equal to the micro-USD before and after migration
    Given before migration the spend total for "<month>" is "<micros>" micro-USD
    When the multi-Candidate migration runs
    Then the spend total for "<month>" is "<micros>" micro-USD

    Examples:
      | month        | micros     |
      | August 2026  | 18402117   |
      | September 2026 | 31998004 |
      | October 2026 | 42250391   |

  @happy @ac-1.10 @r3
  Scenario: A reservation open before migration still counts at its estimate until it is settled
    Given before migration a "reserved" ai entry of "USD 0.12" exists for October 2026 and the October total is "USD 42.25"
    When the multi-Candidate migration runs
    Then the October 2026 total is "USD 42.25"
    And when that entry is settled at "USD 0.07" the October 2026 total is "USD 42.20"

  @happy @ac-1.10 @r3
  Scenario: The owner's form-agent use this month is unchanged
    Given before migration the October 2026 form-agent spend is "USD 1.84"
    When the multi-Candidate migration runs
    Then Ada's October 2026 form-agent spend is "USD 1.84"
    And the remaining monthly form-agent budget is "USD 3.16"

  # ── r3: slice 7 ceiling and pauses are unchanged (AC 1.11) ──

  @happy @ac-1.11 @r3
  Scenario Outline: Every spend month keeps its ceiling and raise time
    Given before migration the "<month>" spend month has ceiling "<ceiling>" and raise time "<raised>"
    When the multi-Candidate migration runs
    Then the "<month>" spend month has ceiling "<ceiling>" and raise time "<raised>"

    Examples:
      | month          | ceiling    | raised                    |
      | September 2026 | USD 50.00  | none                      |
      | October 2026   | USD 80.00  | 2026-10-14T16:20:00+01:00 |

  @happy @ac-1.11 @r3 @until-slice-D
  Scenario: A raise for the current month still applies after migration
    Given today in "Africa/Lagos" is "2026-10-22"
    And before migration the October 2026 ceiling was raised to "USD 80.00" and October spend is "USD 61.00"
    When the multi-Candidate migration runs
    And Eve estimates a paid Tailored Documents action for Ada at "USD 0.40"
    Then the paid action proceeds
    And no cost pause is set

  @happy @ac-1.11 @r3
  Scenario Outline: The global pause keeps its value and the time it was set
    Given before migration the global pause is "<state>" with set time "<time>"
    When the multi-Candidate migration runs
    Then the installation's global pause is "<state>" with set time "<time>"

    Examples:
      | state | time                      |
      | on    | 2026-10-20T08:12:00+01:00 |
      | off   | none                      |

  @happy @ac-1.11 @r3
  Scenario: The cost pause keeps its month, refused action, estimate and times
    Given before migration the cost pause is on for October 2026 since "2026-10-27T10:05:00+01:00"
    And the refused action is "Eligibility and Match check" with estimate "USD 0.18"
    And the cost pause last cleared at "2026-10-01T00:00:00+01:00"
    When the multi-Candidate migration runs
    Then the installation's cost pause is on for October 2026 since "2026-10-27T10:05:00+01:00"
    And its refused action is "Eligibility and Match check" with estimate "USD 0.18"
    And its last cleared time is "2026-10-01T00:00:00+01:00"

  @happy @ac-1.11 @r3
  Scenario: A cost pause email already sent before migration is not resent
    Given before migration the October 2026 cost pause email has status "sent"
    When the multi-Candidate migration runs
    And the sender runs
    Then no cost pause email is sent
    And the October 2026 cost pause email row still has status "sent"

  @happy @ac-1.11 @r3
  Scenario: A cost pause email pending before migration is sent once to NOTIFY_TO
    Given before migration the October 2026 cost pause email has status "pending" with 0 attempts
    When the multi-Candidate migration runs
    And the sender runs twice
    Then exactly one cost pause email is sent to "ada.alerts@okafor.dev"
    And its payload equals the payload recorded before migration

  @happy @ac-1.11 @r3 @until-slice-D
  Scenario: Until slice D the built cost pause still lifts at 00:00 WAT on the 1st
    Given the multi-Candidate migration has run and slice D is not built
    And the installation's cost pause is on for October 2026
    When the time reaches "2026-11-01T00:00:00+01:00"
    Then the installation's cost pause is off
    And the installation's November 2026 ceiling is "USD 50.00"

  # ── r3: slice 7 records are unchanged (AC 1.12) ─────────────

  @happy @ac-1.12 @r3
  Scenario Outline: Every Outcome keeps its type, source, excerpt and timestamps
    Given before migration Ada's Application for requisition "R-1042" has an Outcome of type "<type>" recorded with every column
    When the multi-Candidate migration runs
    Then that Outcome belongs to Ada's Candidate
    And its type, source, excerpt, created time and updated time equal the recorded values

    Examples:
      | type                 |
      | confirmation         |
      | rejection            |
      | interview_invitation |
      | request_for_action   |

  @happy @ac-1.12 @r3
  Scenario: A minimal record keeps its deletion time and final status
    Given before migration the details of Ada's Application for requisition "R-1006" were deleted at "2026-10-12T15:40:00+01:00" with final status "rejection"
    When the multi-Candidate migration runs
    Then Ada's minimal records list holds requisition "R-1006" with deletion time "2026-10-12T15:40:00+01:00" and final status "rejection"
    And the record has no documents, answers, Outcomes or submission events

  @happy @ac-1.12 @r3
  Scenario: A minimal record still refuses a second Application for the same requisition by the owner
    Given before migration Ada has a minimal record for "https://boards.greenhouse.io/acme/jobs/1006" requisition "R-1006"
    When the multi-Candidate migration runs
    And Ada pastes the link "https://boards.greenhouse.io/acme/jobs/1006"
    Then no second Application is created for requisition "R-1006"
    And Ada still has exactly one record for requisition "R-1006"

  @happy @ac-1.12 @r3
  Scenario: Clearing a migrated minimal record lets the owner apply again
    Given before migration Ada has a minimal record for "https://boards.greenhouse.io/acme/jobs/1006" requisition "R-1006"
    And the multi-Candidate migration has run
    When Ada clears the minimal record for requisition "R-1006"
    And Ada pastes the link "https://boards.greenhouse.io/acme/jobs/1006"
    Then the link is accepted as a new Job Posting for Ada

  # ── Happy path: the Operator's notification address ─────────

  @happy @ac-1.5 @ac-11.3 @r2
  Scenario: The Operator's emails keep going to NOTIFY_TO
    Given the worker environment sets "NOTIFY_TO" to "ada.alerts@okafor.dev"
    And the multi-Candidate migration has run
    When Ada's Application for requisition "R-1042" becomes a Confirmed Submission
    Then exactly one success email is sent
    And its only recipient is "ada.alerts@okafor.dev"

  @happy @ac-1.5 @r2
  Scenario: With NOTIFY_TO empty the Operator's emails go to the email captured at her first sign-in
    Given the worker environment sets "NOTIFY_TO" to ""
    And the multi-Candidate migration has run
    And Ada has signed in once since the migration with verified email "ada.okafor@gmail.com"
    When Ada's Application for requisition "R-1042" becomes a Confirmed Submission
    Then exactly one success email is sent
    And its only recipient is "ada.okafor@gmail.com"

  @happy @ac-1.6 @r2
  Scenario: The owner's account email is captured at her first sign-in after migration
    Given the multi-Candidate migration has run
    When Ada signs in with Google sub "google-sub-ada-0001" and verified email "ada.okafor@gmail.com"
    Then Ada's account email is "ada.okafor@gmail.com"
    And the Operator console shows "ada.okafor@gmail.com" for Ada

  # ── Happy path: Job Preferences ─────────────────────────────

  @happy @ac-1.7 @r4
  Scenario: The owner's Job Preferences are created from the current values
    When the multi-Candidate migration runs
    Then Ada's Job Preferences are:
      | field                          | value                                                                                          |
      | home country                   | Nigeria                                                                                        |
      | time zone                      | Africa/Lagos                                                                                   |
      | latest work hour               | 23:00                                                                                          |
      | work authorization             | Nigeria                                                                                        |
      | work arrangement               | remote and relocation                                                                          |
      | sponsorship need               | yes                                                                                            |
      | excluded relocation countries  | Oman, Turkey, Jordan, Lebanon, Thailand                                                        |
      | excluded industries            | adult content; video games and gaming platforms; gambling; betting                             |
      | pay floor                      | USD 2,000.00 per month gross                                                                   |
      | preferred pay                  | USD 5,000.00 per month net                                                                     |
      | role families tier 1           | frontend, hands-on technical lead                                                              |
      | role families tier 2           | fullstack, product engineering                                                                 |
      | role families tier 3           | backend, mobile, DevOps and platform, people management, other                                 |
      | role families excluded         | none                                                                                           |
      | saved title keyword            | none                                                                                           |
      | seniority levels               | junior, mid, senior, staff, principal                                                          |
      | employment types               | direct, employer of record, contract                                                           |
      | daily cap                      | 5                                                                                              |
      | document emphasis themes       | building projects from scratch to production; accelerating team delivery; mentoring developers |

  @happy @ac-1.8 @r2
  Scenario: Time zone and latest work hour are read from the editable evaluation settings
    Given "evaluation_setting" holds time zone "Africa/Accra" and latest work hour "22:30"
    When the multi-Candidate migration runs
    Then Ada's Job Preferences time zone is "Africa/Accra"
    And Ada's Job Preferences latest work hour is "22:30"

  @happy @ac-1.8 @r2
  Scenario Outline: A work authorization text the classifier reads as Nigeria only becomes work authorization Nigeria
    Given "candidate_setting" holds work authorization "<text>"
    When the multi-Candidate migration runs
    Then Ada's Job Preferences work authorization is "Nigeria"

    Examples:
      | text                 |
      |                      |
      | none outside Nigeria |
      | Nigeria              |
      | Nigeria only         |
      | only Nigeria         |
      | NIGERIA ONLY.        |
      | None outside Nigeria. |

  # ── Happy path: onboarding, approvals, regression ───────────

  @happy @ac-1.9
  Scenario: The owner's onboarding is marked complete and the wizard never appears
    Given the multi-Candidate migration has run
    When Ada signs in with Google account sub "google-sub-ada-0001"
    Then Ada lands on Home
    And Ada's onboarding is marked complete
    And the onboarding wizard is not shown

  @happy @ac-1.9
  Scenario Outline: Approvals and gate state carry over to the owner
    Given before migration "<item>" was "<state>"
    When the multi-Candidate migration runs
    Then Ada's "<item>" is "<state>"

    Examples:
      | item                            | state                       |
      | AI provider approval            | approved on 2026-10-18      |
      | employer list approval          | approved on 2026-10-19      |
      | employer list approval          | not approved                |
      | approved Career Profile version | version 2                   |
      | Activation Gate                 | pending, 3 samples counted  |
      | Activation Gate                 | passed on 2026-10-18        |

  @happy @ac-1.15 @r4
  Scenario: The regression set gives the migrated owner identical results
    Given the A0 regression set of at least 40 fixture postings covering every EPIC-0001 AC 4 Eligibility rule outcome, every slice 8 role family and every pre-filter outcome
    And the pre-migration code's verdicts, Unverified labels, Match results and ranking order are recorded for that set
    When the regression set is evaluated for Ada after migration
    Then every posting has the same verdict per rule as recorded
    And every posting has the same Unverified labels as recorded
    And every posting has the same Match result as recorded
    And the ranking order is identical to the recorded order
    And every posting has the same pre-filter result, role family and folded title as recorded

  @happy @ac-1.15 @ac-5.12 @ac-5.13
  Scenario: The new seniority and employment type rules add no label for the migrated owner
    Given the multi-Candidate migration has run
    When the regression set is evaluated for Ada
    Then the seniority rule result is "Not applicable" for every posting
    And the employment type rule result is "Not applicable" for every posting
    And no posting gains an Unverified label it did not have before migration

  @happy @ac-1.15 @ac-5.19 @r2
  Scenario Outline: The work-question regression set gives the owner the same answers
    Given the pre-migration classifier's result for the label "<label>" with work authorization "none outside Nigeria" is recorded as "<result>"
    When the label is classified for Ada after migration
    Then the result is "<result>"

    Examples:
      | label                                                                    | result         |
      | Are you legally authorized to work in Nigeria?                           | authorized     |
      | Are you authorized to work in Nigeria without sponsorship?               | authorized     |
      | Are you authorized to work in the United States?                         | not authorized |
      | Are you legally authorized to work in any country other than Nigeria?    | not authorized |
      | Will you now or in the future require visa sponsorship?                  | sponsorship    |
      | Do you require sponsorship to work in Lagos?                             | unclear        |
      | Are you authorized to work in Nigeria and the United Kingdom?            | unclear        |
      | Are you not authorized to work in Nigeria?                               | unclear        |
      | Are you authorized to work in Africa?                                    | unclear        |
      | What is your notice period?                                              | not a work question |

  @boundary @ac-1.15 @r2
  Scenario: The work-question regression set holds at least five labels for each classifier outcome
    Given the work-question regression fixture set captured in slice A0
    When the fixture set is inspected
    Then it holds at least 5 labels for each outcome "authorized", "not authorized", "sponsorship", "unclear" and "not a work question"

  @boundary @ac-1.15 @r2
  Scenario: The work-question regression set includes every label the slice 5 tests already use
    Given the work-question regression fixture set captured in slice A0
    And the labels used in the slice 5 work-question unit tests, the fake ATS forms and the browser submission check
    When the two sets are compared
    Then every label from the slice 5 tests, including the SEC-509, SEC-513 and SEC-514 hostile labels, is in the fixture set
    And the extraction script checked in beside the fixture set produces the same list when rerun

  @boundary @ac-1.15 @r2
  Scenario Outline: The work-question regression set includes the required unclear labels
    Given the work-question regression fixture set captured in slice A0
    When the fixture set is inspected
    Then it holds a label of kind "<kind>" recorded as "unclear"

    Examples:
      | kind                                     |
      | Nigeria plus another country             |
      | negated                                  |
      | two questions                            |
      | Cyrillic look-alike letter               |
      | zero-width character                     |
      | sponsorship question naming Lagos        |
      | ECOWAS with "except Nigeria"             |

  @boundary @ac-1.15 @r2
  Scenario Outline: The recorded answers do not depend on which accepted owner text was set
    Given the pre-migration classifier is run on the work-question regression fixture set with work authorization "<text>"
    When its results are compared with the results recorded for "none outside Nigeria"
    Then every label has the same result

    Examples:
      | text                 |
      |                      |
      | none outside Nigeria |
      | Nigeria              |
      | Nigeria only         |
      | only Nigeria         |

  @boundary @ac-1.15 @ac-5.19 @r2
  Scenario Outline: The regression snapshot records the answer path for schema-matched and page-read fields
    Given the work-question regression fixture set captured in slice A0
    When the label "Are you legally authorized to work in Nigeria?" is recorded for a "<field>" field
    Then the recorded answer outcome is "<outcome>"

    Examples:
      | field                                      | outcome                       |
      | schema-matched                             | answered "Yes"                |
      | page-read with no custom Approved Answer   | blocked for manual completion |

  @happy @ac-1.15 @r2
  Scenario Outline: The EPIC-0001 test suites pass against the migrated owner
    Given the multi-Candidate migration has run
    When the EPIC-0001 "<suite>" runs with Ada as the Candidate
    Then every test in it passes

    Examples:
      | suite                                  |
      | slices 1 to 4 unit and integration suites |
      | slice 5 submission unit suite          |
      | slice 5 submission integration suite   |
      | slice 6 notification unit suite        |
      | slice 6 notification integration suite |

    @r3
    Examples: Slice 7 suites
      | suite                                  |
      | slice 7 spend and controls unit suite  |
      | slice 7 spend ledger integration suite |
      | slice 7 records integration suite      |

  # ── Happy path: re-bind and files ───────────────────────────

  @happy @ac-1.17
  Scenario: A host-shell command re-binds the Operator's Google sub
    Given the multi-Candidate migration has run
    And Ada's Candidate is bound to Google sub "google-sub-ada-0001"
    When the host-shell re-bind command runs with Google sub "google-sub-ada-0002"
    Then Ada's Candidate is bound to Google sub "google-sub-ada-0002"
    And Ada's Career Profile, Approved Answers, Applications and Job Preferences are unchanged
    And a Google account with sub "google-sub-ada-0001" can no longer sign in

  @happy @ac-1.18
  Scenario: Stored files move to per-Candidate locations with unchanged checksums
    Given before migration the resume "ada-okafor-resume.pdf" has SHA-256 "9f2c6e0b1d4a7c3e5f8a2b6d0c4e7f1a3b5d9e2c6f0a4b8d1e3c5a7f9b2d4e6a"
    When the multi-Candidate migration runs
    Then "ada-okafor-resume.pdf" is stored under Ada's per-Candidate location
    And Ada can open "ada-okafor-resume.pdf" from her dashboard
    And its SHA-256 is "9f2c6e0b1d4a7c3e5f8a2b6d0c4e7f1a3b5d9e2c6f0a4b8d1e3c5a7f9b2d4e6a"

  @happy @ac-1.18
  Scenario: Every Tailored Document file stays readable by the owner after migration
    Given before migration 18 Tailored Document files exist with recorded SHA-256 values
    When the multi-Candidate migration runs
    Then all 18 files are stored under Ada's per-Candidate location
    And each file opens from Ada's dashboard with its recorded SHA-256

  # (r3, owner 2026-10-21) D14: names only. The migration moves no evidence file.
  @happy @ac-1.19 @r2 @r3
  Scenario: Submission evidence file names from before migration belong to the owner
    Given before migration the submission event for attempt "att-0007" names the evidence files "att-0007-confirm.yml" and "att-0007-confirm.png"
    When the multi-Candidate migration runs
    Then the submission event for attempt "att-0007" belongs to Ada's Candidate
    And it still names the evidence files "att-0007-confirm.yml" and "att-0007-confirm.png"
    And a request for that submission event from another Candidate's session returns a 404 not-found response

  # (r3, owner 2026-10-21) D14: names only.
  @happy @ac-1.19 @ac-6.4 @r2 @r3 @slice-E
  Scenario: Evidence file names from later attempts are kept per Candidate
    Given the multi-Candidate migration has run and Kofi is an active Candidate
    When a submission attempt for Kofi records evidence files
    Then the submission event naming those evidence files carries Kofi's Candidate ID
    And the evidence file names are not readable from Ada's session

  # ── Happy path: the migration test ──────────────────────────

  @happy @ac-1.21 @r2 @r3
  Scenario Outline: The seeded pre-tenancy migration test keeps every value and every count
    Given a database at schema "0014-access-request" seeded with rows in every slice 5, slice 6 and slice 7 table
    And the seed holds an Application in each submission state, outbox rows in every status, a daily summary row, a pending and a sent cost pause row, spend entries in every category and status including form-agent rows and a reserved row, Outcomes of every type and a minimal record
    And the seed's Activation Gate is "<gate>", its cost pause is "<cost pause>" and its global pause is "<global pause>"
    And the seed holds a raised current month and an unraised earlier month
    And the row count and every r2 and r3 AC 1 value per table are recorded
    When the multi-Candidate migration runs
    Then every seeded Candidate-data row carries Ada's Candidate ID
    And every recorded value is unchanged
    And the row count per table equals the recorded count

    Examples:
      | gate     | cost pause | global pause |
      | passed   | on         | off          |
      | unpassed | off        | on           |

  @happy @ac-1.21 @r3
  Scenario: The seeded migration test leaves shared spend rows without a Candidate and keeps each month's total
    Given a database at schema "0014-access-request" seeded with hosting, discovery and email spend entries in August, September and October 2026
    And each month's spend total is recorded to the micro-USD
    When the multi-Candidate migration runs
    Then every hosting, discovery and email spend entry carries no Candidate ID
    And each month's spend total equals the recorded total

  # ── r4: slice 8 and EPIC-0003 state through the tenancy migration (AC 1.13, 1.14, 1.21) ──

  @happy @ac-1.13 @ac-1.21 @r4
  Scenario: The seeded migration test holds postings in every role family and status
    Given a database at schema "0014-access-request" seeded with postings in each of the nine role families and in every status, each with its folded title set
    And the seed holds one untitled posting, one posting relabelled from "other" by migration "0011-postings-paging-filter" and one pre-filter skip
    And every posting's title, folded title and role family are recorded
    When the multi-Candidate migration runs
    Then every posting's title, folded title and role family are byte-equal to the recorded values

  @happy @ac-1.13 @r4
  Scenario: The tenancy migration copies folded titles and role families and recomputes neither
    Given the stored posting "Platform Engineer" has folded title "platform engineer" and role family "devops_platform"
    And the title fold and the role family classifier would now give a different result for that title
    When the multi-Candidate migration runs
    Then the posting's folded title is still "platform engineer" and its role family is still "devops_platform"
    And the tenancy migration imports neither the title fold nor the role family classifier

  @happy @ac-1.13 @r4
  Scenario: Pre-filter skips stay skipped and are not re-run
    Given 6 stored postings were skipped by the pre-filter with the reason "not_software_role"
    When the multi-Candidate migration runs
    Then each of those 6 postings is still skipped for Ada with the reason "not_software_role"
    And each is marked as a shared pre-filter skip on the shared posting
    And the pre-filter did not run during the migration

  @happy @ac-1.13 @r4
  Scenario Outline: The owner's Job Postings pages are the same before and after migration
    Given Ada's "totalCount", first two pages in order and rank numbers for tab "<tab>" and filter "<filter>" were recorded before migration
    When the multi-Candidate migration runs
    Then Ada's "totalCount", first two pages in order and rank numbers for that tab and filter equal the recorded values

    Examples:
      | tab     | filter                      |
      | ranked  | none                        |
      | skipped | none                        |
      | all     | none                        |
      | ranked  | families senior_frontend    |
      | ranked  | families devops_platform    |
      | ranked  | families backend,mobile     |
      | all     | keyword react               |
      | all     | keyword Réact               |
      | all     | keyword engineer            |
      | skipped | families backend,mobile     |

  @happy @ac-1.14 @ac-1.21 @r4
  Scenario: Access-request rows are byte-equal and belong to no Candidate after migration
    Given EPIC-0003 has merged
    And the seed holds an access request with an IP hash, one whose IP hash was cleared, one silent-drop row, an "access_request" outbox row that is pending, one that is sent and an "access_request_cap" outbox row
    And every access-request row is recorded
    When the multi-Candidate migration runs
    Then every access-request row is byte-equal to its recorded value
    And none of them carries a Candidate ID

  @happy @ac-1.14 @r4
  Scenario: A waiting access-request email is sent once after migration and a sent one is not resent
    Given EPIC-0003 has merged
    And before migration one "access_request" outbox row is pending and one is sent
    When the multi-Candidate migration runs and the sender runs twice
    Then the pending row's email is sent exactly once
    And the sent row's email is not sent again

  @happy @ac-1.14 @ac-1.21 @r4
  Scenario: After migration the owner's scope reads no access-request row and the installation scope reads all
    Given EPIC-0003 has merged and the seed holds 2 access requests, 1 silent-drop row and 3 access-request outbox rows
    When the multi-Candidate migration runs
    Then code running in Ada's Candidate scope reads zero access-request rows
    And code running in the installation scope reads 2 access requests, 1 silent-drop row and 3 access-request outbox rows

  @happy @ac-1.14 @r4
  Scenario: Without EPIC-0003 merged the migration needs no access-request seed
    Given EPIC-0003 has not merged and the schema before tenancy is "0011-postings-paging-filter"
    When the multi-Candidate migration runs as "0012-multi-candidate"
    Then the migration completes
    And the migration test's access-request assertions are skipped with the reason that EPIC-0003 is not merged

  @happy @ac-1.13 @ac-1.15 @r4
  Scenario: The A0 Job Postings page snapshot equals the migrated owner's pages
    Given the A0 page snapshot "job-postings-page.snap.json" is committed
    When the A0 page spec runs against the migrated owner through the per-Candidate query
    Then every entry equals the snapshot

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-1.20
  Scenario: A failed migration leaves the database unchanged
    Given the database row count per table is recorded
    And the migration is forced to fail while assigning Application rows
    When the multi-Candidate migration runs
    Then the database row count per table equals the recorded counts
    And no Candidate record exists
    And no row carries an owning Candidate

  @sad @ac-1.20 @r2
  Scenario: A migration failing on the outbox leaves slice 5 and slice 6 rows untouched
    Given every slice 5 and slice 6 row is recorded
    And the migration is forced to fail while assigning notification outbox rows
    When the multi-Candidate migration runs
    Then every slice 5 and slice 6 row equals its recorded value
    And the schema is still at "0014-access-request"

  @sad @ac-1.20 @r3
  Scenario: A migration failing on the spend entries leaves slice 7 rows untouched
    Given every slice 7 row and each month's spend total are recorded
    And the migration is forced to fail while assigning spend entries
    When the multi-Candidate migration runs
    Then every slice 7 row equals its recorded value
    And no spend entry carries a Candidate ID
    And the schema is still at "0014-access-request"

  @sad @ac-1.20
  Scenario Outline: After a failed migration the services refuse to start
    Given the multi-Candidate migration failed
    When the "<service>" starts
    Then the "<service>" refuses to start
    And its startup log states that the multi-Candidate migration has not completed

    Examples:
      | service |
      | api     |
      | worker  |

  @sad @ac-1.20 @r2
  Scenario: No email is sent and no submission starts while the migration has failed
    Given Ada has 1 pending outbox row and 1 queued Application
    And the multi-Candidate migration failed
    When the worker is started
    Then the worker refuses to start
    And the pending outbox row is still pending with 0 attempts
    And the queued Application is still queued

  @sad @ac-1.16
  Scenario Outline: Boot fails while CANDIDATE_GOOGLE_SUB is still set after migration
    Given the multi-Candidate migration has run
    And the server environment still sets "CANDIDATE_GOOGLE_SUB" to "google-sub-ada-0001"
    When the "<service>" starts
    Then the "<service>" refuses to start
    And the startup error names the key "CANDIDATE_GOOGLE_SUB"

    Examples:
      | service |
      | api     |
      | worker  |

  @sad @ac-1.16
  Scenario: A stale CANDIDATE_GOOGLE_SUB cannot re-bind access
    Given the multi-Candidate migration has run
    And Ada's Candidate is bound to Google sub "google-sub-ada-0002" after a re-bind
    And "CANDIDATE_GOOGLE_SUB" is removed from the server environment
    When a Google account with sub "google-sub-ada-0001" signs in
    Then the sign-in is refused
    And no session is created

  @sad @ac-1.5 @r2
  Scenario: The Operator's emails wait as pending until an address exists
    Given the worker environment sets "NOTIFY_TO" to ""
    And the multi-Candidate migration has run
    And Ada has not signed in since the migration
    When Ada's Application for requisition "R-1042" becomes a Confirmed Submission
    And the sender runs
    Then no email is sent for requisition "R-1042"
    And its outbox row is "pending" with 0 attempts
    And after Ada signs in with verified email "ada.okafor@gmail.com" the next sender run sends it to "ada.okafor@gmail.com"

  @sad @ac-1.6 @r2
  Scenario: Before the owner signs in again the console shows her email as not recorded yet
    Given the multi-Candidate migration has run
    And Ada's existing session from before the migration is still valid
    When Ada opens the Operator console with that session
    Then Ada's row shows the email as "Not recorded yet"

  # ── Validation: R2-6 migration refusals ─────────────────────

  @validation @ac-1.8 @r2
  Scenario: The migration refuses a latest work hour of 00:00 and names the setting
    Given "evaluation_setting" holds latest work hour "00:00"
    And the database row count per table is recorded
    When the multi-Candidate migration runs
    Then the migration stops before any change
    And its error names the setting "hours_cutoff"
    And the database row count per table equals the recorded counts
    And the schema is still at "0014-access-request"

  @validation @ac-1.8 @r2
  Scenario Outline: The migration refuses a work authorization text the classifier does not read as Nigeria only
    Given "candidate_setting" holds work authorization "<text>"
    When the multi-Candidate migration runs
    Then the migration stops before any change
    And its error names the setting "work_authorization"
    And no Candidate record exists

    Examples:
      | text                          |
      | Nigeria and Ghana             |
      | Nigeria, United Kingdom       |
      | UK citizen                    |
      | Nigerian                      |
      | none outside Nigeria, EU blue card |
      | Nigeria only?                 |

  @validation @ac-1.8 @r2
  Scenario: Both unsupported settings are named in one refusal
    Given "evaluation_setting" holds latest work hour "00:00"
    And "candidate_setting" holds work authorization "Nigeria and Ghana"
    When the multi-Candidate migration runs
    Then the migration stops before any change
    And its error names the settings "hours_cutoff" and "work_authorization"

  @validation @ac-1.8 @r2
  Scenario: After the owner corrects the setting the migration runs
    Given the multi-Candidate migration stopped naming "work_authorization"
    When Ada changes her work authorization setting to "Nigeria only" in the dashboard
    And the multi-Candidate migration runs again
    Then the migration completes
    And Ada's Job Preferences work authorization is "Nigeria"

  @validation @ac-1.17
  Scenario Outline: The re-bind command refuses an invalid target
    Given the multi-Candidate migration has run
    When the host-shell re-bind command runs with Google sub "<sub>"
    Then the command exits with an error
    And Ada's Candidate is still bound to Google sub "google-sub-ada-0001"

    Examples:
      | sub                  |
      |                      |
      | google-sub-kofi-0101 |

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-1.15
  Scenario: The regression set has at least 30 postings and covers every rule outcome
    Given the regression fixture set
    When the fixture set is inspected
    Then it holds at least 30 postings
    And every EPIC-0001 AC 4 rule has at least one posting with result "met", one with "Unverified" and one with "violated", where the rule allows that result

  @boundary @ac-1.8 @r2
  Scenario Outline: Latest work hour values at the edge of what the migration accepts
    Given "evaluation_setting" holds latest work hour "<value>"
    When the multi-Candidate migration runs
    Then the migration "<result>"

    Examples:
      | value | result                            |
      | 00:00 | stops naming "hours_cutoff"       |
      | 01:00 | completes with latest work hour 01:00 |
      | 23:59 | completes with latest work hour 23:59 |

  @boundary @ac-1.3 @r2
  Scenario: An owner at the cap of 5 for today stays at the cap after migration
    Given today in "Africa/Lagos" is "2026-10-22"
    And before migration Ada has 5 automatic submissions counted for "2026-10-22"
    And Ada has a posting queued for automatic submission
    When the multi-Candidate migration runs at "2026-10-22T13:00:00+01:00"
    And Eve attempts an automatic submission for Ada on "2026-10-22"
    Then the submission does not start
    And the posting is queued for Ada's cap day "2026-10-23"

  @boundary @ac-1.3 @r2
  Scenario: A migration that runs across WAT midnight counts the next day from zero
    Given before migration Ada has 5 automatic submissions counted for "2026-10-22"
    When the multi-Candidate migration completes at "2026-10-23T00:00:30+01:00"
    Then Ada's automatic submission count for "2026-10-22" is 5
    And Ada's automatic submission count for "2026-10-23" is 0

  @boundary @ac-1.4 @r2
  Scenario: A row that used its last allowed attempt before migration is not retried
    Given before migration Ada's blocked email for requisition "R-1006" has status "failed" after 5 attempts
    When the multi-Candidate migration runs
    And the sender runs
    Then no attempt is made for requisition "R-1006"
    And its attempts are still 5

  @boundary @ac-1.4 @r2
  Scenario: A row left sending by a crash before migration is marked failed, not resent
    Given before migration Ada's success email for requisition "R-1004" has status "sending"
    When the multi-Candidate migration runs and the worker starts
    Then the row's status is "failed" with last error "interrupted"
    And no email is sent for requisition "R-1004"

  @boundary @ac-1.10 @r3 @until-slice-D
  Scenario Outline: The owner's form-agent caps keep their counts across migration
    Given before migration the October 2026 form-agent spend is "<month spend>" and the form-agent spend for attempt "att-0031" is "<attempt spend>"
    When the multi-Candidate migration runs
    And Eve estimates a form-agent step for Ada's attempt "att-0031" at "<step>"
    Then the form-agent step "<result>"

    Examples:
      | month spend | attempt spend | step     | result                          |
      | USD 4.97    | USD 0.00      | USD 0.03 | proceeds                        |
      | USD 4.98    | USD 0.00      | USD 0.03 | is refused, budget exhausted    |
      | USD 1.00    | USD 0.02      | USD 0.01 | proceeds                        |
      | USD 1.00    | USD 0.02      | USD 0.02 | is refused, budget exhausted    |

  @boundary @ac-1.11 @r3 @until-slice-D
  Scenario Outline: A spend total at the migrated ceiling proceeds and one above it pauses
    Given before migration the October 2026 ceiling is "USD 50.00" and October spend is "USD 49.60"
    When the multi-Candidate migration runs
    And Eve estimates a paid Tailored Documents action for Ada at "<estimate>"
    Then the paid action "<result>"

    Examples:
      | estimate | result                                    |
      | USD 0.40 | proceeds                                  |
      | USD 0.41 | does not start and the cost pause is set  |

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-1.17
  Scenario: The re-bind cannot be performed from the dashboard or API
    Given the multi-Candidate migration has run
    And Ada is signed in to the dashboard as the Operator
    When a request from the dashboard asks to re-bind the Operator's Google sub to "google-sub-ada-0002"
    Then the request returns "404"
    And Ada's Candidate is still bound to Google sub "google-sub-ada-0001"

  @permission @ac-1.16
  Scenario: After migration CANDIDATE_GOOGLE_SUB is not read at runtime
    Given the multi-Candidate migration has run
    And "CANDIDATE_GOOGLE_SUB" is removed from the server environment
    When Ada signs in with Google account sub "google-sub-ada-0001"
    Then the sign-in succeeds
    And access was decided by the sub bound to Ada's Candidate record

  @permission @ac-1.5 @r2
  Scenario: NOTIFY_TO never addresses another Candidate's email
    Given the worker environment sets "NOTIFY_TO" to "ada.alerts@okafor.dev"
    And Kofi is an active Candidate with notification address "kofi.mensah@gmail.com"
    When Kofi's Application for requisition "BE-771" becomes a Confirmed Submission
    Then the success email's only recipient is "kofi.mensah@gmail.com"
    And no email for Kofi is addressed to "ada.alerts@okafor.dev"

  @permission @ac-1.6 @r2
  Scenario: The captured owner email comes only from a verified ID token
    Given the multi-Candidate migration has run
    When Ada signs in with Google sub "google-sub-ada-0001" and an ID token whose email "ada.okafor@gmail.com" is not verified
    Then Ada's account email is still not recorded

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-1.2
  Scenario: Running the migration a second time changes nothing
    Given the multi-Candidate migration has run
    And the database row count per table is recorded
    When the multi-Candidate migration runs again
    Then exactly one Candidate exists
    And the database row count per table equals the recorded counts

  @duplicate @ac-1.6 @r2
  Scenario: A second sign-in with a changed Google email keeps the first captured email
    Given Ada's account email was captured as "ada.okafor@gmail.com" at her first sign-in after migration
    When Ada signs in again with Google sub "google-sub-ada-0001" and verified email "ada.o@okafor.dev"
    Then Ada's account email is still "ada.okafor@gmail.com"

  @duplicate @ac-1.3 @r2
  Scenario: An existing application recorded twice before migration still blocks once
    Given before migration Ada's existing application URL "https://jobs.lever.co/acme/7f3c" is stored once
    When the multi-Candidate migration runs
    And Ada records the existing application "https://jobs.lever.co/acme/7f3c" again
    Then Ada has exactly one existing application for "https://jobs.lever.co/acme/7f3c"

  @duplicate @ac-1.12 @r3
  Scenario: Deleting the details of a migrated minimal record again counts nothing
    Given before migration the details of Ada's Application for requisition "R-1006" were deleted
    And the multi-Candidate migration has run
    When Ada deletes the details of the Application for requisition "R-1006" again
    Then the deleted count is 0
    And the minimal record for requisition "R-1006" is unchanged

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-1.2 @ac-1.9
  Scenario: Migrating an owner with no Applications and no gate progress
    Given a single-Candidate installation where "CANDIDATE_GOOGLE_SUB" is "google-sub-ada-0001"
    And the installation holds no Applications and no Activation Gate samples
    When the multi-Candidate migration runs
    Then Ada's Candidate exists with the Operator role
    And Ada's onboarding is marked complete
    And Ada's Activation Gate is pending with 0 samples counted

  @empty-state @ac-1.3 @ac-1.4 @r2
  Scenario: Migrating with empty slice 5 and slice 6 tables
    Given the slice 5 and slice 6 tables hold no rows and "activation_state" has no row
    When the multi-Candidate migration runs
    Then the migration completes
    And Ada has no existing applications, no submission day counts, no submission events and no outbox rows
    And Ada's Activation Gate has no existing applications completed time, no gate passed time and automatic submission off

  @empty-state @ac-1.4 @r2
  Scenario: Migrating with no Gmail settings leaves the sender unconfigured and emails waiting
    Given the worker environment sets none of "GMAIL_SMTP_USER", "GMAIL_SMTP_APP_PASSWORD" and "NOTIFY_TO"
    And before migration Ada has 2 pending outbox rows
    When the multi-Candidate migration runs and the worker starts
    Then the sender is not configured
    And both outbox rows are still pending with 0 attempts

  @empty-state @ac-1.10 @ac-1.11 @ac-1.12 @r3
  Scenario: Migrating with empty slice 7 tables
    Given "spend_entry", "spend_month" and "outcome" hold no rows and no Application has deleted details
    When the multi-Candidate migration runs
    Then the migration completes
    And Ada has no spend entries, no Outcomes and no minimal records
    And the global pause and the cost pause are off

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @manual @ac-1.20
  Scenario: The worker cannot process jobs while the migration is in progress
    Given the multi-Candidate migration is running
    When the worker attempts to start a discovery job
    Then the worker does not start the job
    And the job runs only after the migration has completed

  @concurrent @manual @ac-1.3 @ac-1.4 @r2
  Scenario: The migration waits for in-flight submission and send work to stop
    Given the worker is stopped for the migration while Ada's 09:00 WAT submission run has one Application "submitting"
    When the multi-Candidate migration runs and the worker starts
    Then that Application follows EPIC-0001 boot recovery and becomes an Uncertain Submission
    And it is never re-queued
    And no outbox row is claimed by two senders

  @concurrent @manual @ac-1.10 @ac-1.20 @r3
  Scenario: The migration runs with the worker stopped and no reservation being written
    Given the worker is stopped for the migration
    And before migration one ai entry is "reserved" from a call that was cut off by the stop
    When the multi-Candidate migration runs and the worker starts
    Then that entry is still "reserved" and still counts at its estimate
    And no spend entry was written while the migration transaction was open

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   96  (93 automated, 3 @manual; 29 tagged @r3 in r3). Earlier: 71  (69 automated, 2 @manual; 50 tagged @r2); Outline rows not counted separately
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              GAP-G1 boot and migration error copy not in the PRD (scenarios assert the named key
#                    or setting). (r3, owner 2026-10-21) Evidence is names only
#                    (prd.r4.md D14); AC 1.19 scenarios check the names, not file hashes.
# ─────────────────────────────────────────────────────────────────────
