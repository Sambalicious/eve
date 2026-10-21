# Revision r2 (2026-10-21)
# Source: EPIC-0002 prd.r2.md — User story 4; Acceptance criteria 1.1–1.15 (with 3.9, 5.15, 5.16, 6.6, 7.7, 10.3, 11.3)
# AC IDs are <section>.<position> in prd.r2.md's acceptance criteria (1.3 = third bullet of section 1).
# Personas: the Operator is Ada Okafor, Google sub "google-sub-ada-0001", Google sign-in email
#   "ada.okafor@gmail.com". Her slice 6 notification address NOTIFY_TO is "ada.alerts@okafor.dev".
# Exact UI and boot error copy is not defined by the PRD (GAP-G1). Scenarios assert the refusal,
#   the named key or setting, and unchanged state, not full message strings.
# r2: the built state the migration carries over (main fbe2b50; slice/06-notifications f086dc9):
#   - schema is at 0009-notification-sender; the tenancy migration takes the next free number (0010).
#   - slice 5 tables: existing_application, activation_state (singleton), submission_day (one row per
#     WAT day, key wat_day), submission_event, application_form_read, and the application submission
#     columns (submitted_wat_day, queued_for_wat_day).
#   - slice 6 tables: notification_outbox (kind, status pending|sending|sent|failed|skipped, attempts,
#     next_attempt_at, last_error, wat_day), notification_sender_state (stays installation-wide).
# r2 alignment (architecture.r2.md migration column map, final): migration 0010 renames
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

Feature: Migration of the existing Candidate and Operator bootstrap
  As the Operator
  I want my existing Career Profile, Approved Answers, settings, Applications, submissions, emails and approvals carried over unchanged
  So that inviting others does not change how Eve works for me

  Background:
    Given a single-Candidate installation at schema "0009-notification-sender" where "CANDIDATE_GOOGLE_SUB" is "google-sub-ada-0001"
    And the installation holds Ada's resume upload, Career Profile versions 1 and 2, 14 Approved Answers, salary answers, preferred pay, contact details, settings, AI provider approval, 212 Job Postings with Eligibility results and Match evidence, 9 Applications with Tailored Documents, AI call records and 1 active session
    And "evaluation_setting" holds time zone "Africa/Lagos" and latest work hour "23:00"
    And "candidate_setting" holds work authorization "none outside Nigeria"

  # ── Happy path: Candidate and row ownership ─────────────────

  @happy @ac-1.1
  Scenario: The migration creates one Candidate for the owner with the Operator role
    When the multi-Candidate migration runs
    Then exactly one Candidate exists
    And that Candidate is bound to Google sub "google-sub-ada-0001"
    And that Candidate has the Operator role

  @happy @ac-1.1 @r2
  Scenario: The tenancy migration takes the next free number after 0009
    When the list of applied migrations is read after the multi-Candidate migration runs
    Then the multi-Candidate migration is recorded as "0010" immediately after "0009-notification-sender"
    And no migration numbered "0006" to "0009" was replaced

  @happy @ac-1.1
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

  @happy @ac-1.1 @r2
  Scenario: The pause flags become the installation's global pause and global cost pause
    Given before migration "control_state" has "global_paused" true and "cost_paused" false
    When the multi-Candidate migration runs
    Then the installation's global pause is on
    And the installation's global cost pause is off
    And no Candidate pause, Operator pause or Candidate cost pause is set for Ada

  @happy @ac-1.1 @r2
  Scenario: The notification sender state stays installation-wide
    Given before migration "notification_sender_state" records the sender as configured
    When the multi-Candidate migration runs
    Then exactly one sender state record exists for the installation
    And it records the sender as configured
    And it carries no Candidate ID

  # ── Happy path: slice 5 state is unchanged ──────────────────

  @happy @ac-1.2 @r2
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

  @happy @ac-1.2 @r2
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

  @happy @ac-1.2 @r2
  Scenario: Existing applications keep their normalised URLs and still block duplicates
    Given before migration Ada recorded the existing application "Frontend Engineer" at "Acme Payments" with URL "https://boards.greenhouse.io/acme/jobs/4471?gh_src=li"
    And its stored URL is the normalised form "https://boards.greenhouse.io/acme/jobs/4471"
    When the multi-Candidate migration runs
    And Discovery finds a Job Posting for Ada whose application URL is "https://boards.greenhouse.io/acme/jobs/4471?utm_source=x"
    Then the existing application's stored URL is still "https://boards.greenhouse.io/acme/jobs/4471"
    And the posting is refused for Ada as a duplicate of her existing application

  @happy @ac-1.2 @r2
  Scenario: Today's automatic count is the same before and after migration
    Given today in "Africa/Lagos" is "2026-10-22"
    And before migration Ada has 3 automatic submissions with "submitted_wat_day" "2026-10-22"
    When the multi-Candidate migration runs at "2026-10-22T11:30:00+01:00"
    Then Ada has 3 automatic submissions with "submitted_local_day" "2026-10-22" and "submitted_local_day_zone" "Africa/Lagos"
    And Ada's automatic submission count for "2026-10-22" is 3
    And Ada can have exactly 2 more automatic submissions on "2026-10-22"

  @happy @ac-1.2 @r2
  Scenario: Past cap days carry over unchanged for the owner
    Given before migration "submission_day" has rows with "wat_day" "2026-10-20" and "2026-10-21"
    And the submission day counts are "2026-10-20": 5 and "2026-10-21": 4
    When the multi-Candidate migration runs
    Then "submission_day" has Ada's rows with "day" "2026-10-20" and "2026-10-21"
    And Ada's automatic submission count for "2026-10-20" is 5
    And Ada's automatic submission count for "2026-10-21" is 4

  # ── Happy path: slice 6 state is unchanged ──────────────────

  @happy @ac-1.3 @r2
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

  @happy @ac-1.3 @r2
  Scenario: A pending email from before migration is sent exactly once after it
    Given before migration Ada's Confirmed Submission email for requisition "R-1004" is pending with 0 attempts
    And the Gmail sender is configured
    When the multi-Candidate migration runs
    And the sender runs twice
    Then exactly one success email for requisition "R-1004" is sent
    And the outbox row is "sent"

  @happy @ac-1.3 @r2
  Scenario: A retry scheduled before migration continues on its schedule
    Given before migration Ada's blocked email for requisition "R-1006" failed its 2nd attempt and its next attempt is "2026-10-22T10:20:00+01:00"
    When the multi-Candidate migration runs at "2026-10-22T10:05:00+01:00"
    And the sender runs at "2026-10-22T10:10:00+01:00"
    Then the blocked email for requisition "R-1006" is not attempted
    And when the sender runs at "2026-10-22T10:20:00+01:00" its 3rd attempt is made

  @happy @ac-1.3 @r2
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

  @happy @ac-1.3 @r2
  Scenario: A daily summary written before migration blocks a second summary for that day
    Given "NOTIFY_DAILY_SUMMARY_ENABLED" is "1"
    And before migration a daily summary outbox row exists with "wat_day" "2026-10-21"
    When the multi-Candidate migration runs on "2026-10-21" at 21:30 WAT
    And the daily summary job runs again for "2026-10-21"
    Then that row belongs to Ada with "local_day" "2026-10-21"
    And exactly one daily summary row exists for Ada for "2026-10-21"

  @happy @ac-1.3 @r2
  Scenario: The Gmail sender keeps reading its settings from the server environment
    Given the worker environment sets "GMAIL_SMTP_USER" to "ada.okafor@gmail.com" and "GMAIL_SMTP_APP_PASSWORD" to an app password
    When the multi-Candidate migration runs and the worker starts
    Then the sender is configured
    And emails are sent through Gmail SMTP signed in as "ada.okafor@gmail.com"
    And no database row holds the app password

  @happy @ac-1.3 @ac-10.5 @r2
  Scenario Outline: The daily summary switch keeps its meaning after migration
    Given "NOTIFY_DAILY_SUMMARY_ENABLED" is "<value>"
    When the multi-Candidate migration runs and the worker starts
    Then the daily summary for Ada is "<schedule>"

    Examples:
      | value | schedule                         |
      | 1     | scheduled for 21:00 Africa/Lagos |
      | 0     | not scheduled                    |
      |       | not scheduled                    |

  # ── Happy path: the Operator's notification address ─────────

  @happy @ac-1.4 @ac-11.3 @r2
  Scenario: The Operator's emails keep going to NOTIFY_TO
    Given the worker environment sets "NOTIFY_TO" to "ada.alerts@okafor.dev"
    And the multi-Candidate migration has run
    When Ada's Application for requisition "R-1042" becomes a Confirmed Submission
    Then exactly one success email is sent
    And its only recipient is "ada.alerts@okafor.dev"

  @happy @ac-1.4 @r2
  Scenario: With NOTIFY_TO empty the Operator's emails go to the email captured at her first sign-in
    Given the worker environment sets "NOTIFY_TO" to ""
    And the multi-Candidate migration has run
    And Ada has signed in once since the migration with verified email "ada.okafor@gmail.com"
    When Ada's Application for requisition "R-1042" becomes a Confirmed Submission
    Then exactly one success email is sent
    And its only recipient is "ada.okafor@gmail.com"

  @happy @ac-1.5 @r2
  Scenario: The owner's account email is captured at her first sign-in after migration
    Given the multi-Candidate migration has run
    When Ada signs in with Google sub "google-sub-ada-0001" and verified email "ada.okafor@gmail.com"
    Then Ada's account email is "ada.okafor@gmail.com"
    And the Operator console shows "ada.okafor@gmail.com" for Ada

  # ── Happy path: Job Preferences ─────────────────────────────

  @happy @ac-1.6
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
      | role families tier 3           | backend, mobile, people management, other                                                      |
      | seniority levels               | junior, mid, senior, staff, principal                                                          |
      | employment types               | direct, employer of record, contract                                                           |
      | daily cap                      | 5                                                                                              |
      | document emphasis themes       | building projects from scratch to production; accelerating team delivery; mentoring developers |

  @happy @ac-1.7 @r2
  Scenario: Time zone and latest work hour are read from the editable evaluation settings
    Given "evaluation_setting" holds time zone "Africa/Accra" and latest work hour "22:30"
    When the multi-Candidate migration runs
    Then Ada's Job Preferences time zone is "Africa/Accra"
    And Ada's Job Preferences latest work hour is "22:30"

  @happy @ac-1.7 @r2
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

  @happy @ac-1.8
  Scenario: The owner's onboarding is marked complete and the wizard never appears
    Given the multi-Candidate migration has run
    When Ada signs in with Google account sub "google-sub-ada-0001"
    Then Ada lands on Home
    And Ada's onboarding is marked complete
    And the onboarding wizard is not shown

  @happy @ac-1.8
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

  @happy @ac-1.9
  Scenario: The regression set gives the migrated owner identical results
    Given a regression set of 30 fixture postings covering every EPIC-0001 AC 4 Eligibility rule outcome
    And the pre-migration code's verdicts, Unverified labels, Match results and ranking order are recorded for that set
    When the regression set is evaluated for Ada after migration
    Then every posting has the same verdict per rule as recorded
    And every posting has the same Unverified labels as recorded
    And every posting has the same Match result as recorded
    And the ranking order is identical to the recorded order

  @happy @ac-1.9 @ac-5.12 @ac-5.13
  Scenario: The new seniority and employment type rules add no label for the migrated owner
    Given the multi-Candidate migration has run
    When the regression set is evaluated for Ada
    Then the seniority rule result is "Not applicable" for every posting
    And the employment type rule result is "Not applicable" for every posting
    And no posting gains an Unverified label it did not have before migration

  @happy @ac-1.9 @ac-5.16 @r2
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

  @boundary @ac-1.9 @r2
  Scenario: The work-question regression set holds at least five labels for each classifier outcome
    Given the work-question regression fixture set captured in slice A0
    When the fixture set is inspected
    Then it holds at least 5 labels for each outcome "authorized", "not authorized", "sponsorship", "unclear" and "not a work question"

  @boundary @ac-1.9 @r2
  Scenario: The work-question regression set includes every label the slice 5 tests already use
    Given the work-question regression fixture set captured in slice A0
    And the labels used in the slice 5 work-question unit tests, the fake ATS forms and the browser submission check
    When the two sets are compared
    Then every label from the slice 5 tests, including the SEC-509, SEC-513 and SEC-514 hostile labels, is in the fixture set
    And the extraction script checked in beside the fixture set produces the same list when rerun

  @boundary @ac-1.9 @r2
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

  @boundary @ac-1.9 @r2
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

  @boundary @ac-1.9 @ac-5.16 @r2
  Scenario Outline: The regression snapshot records the answer path for schema-matched and page-read fields
    Given the work-question regression fixture set captured in slice A0
    When the label "Are you legally authorized to work in Nigeria?" is recorded for a "<field>" field
    Then the recorded answer outcome is "<outcome>"

    Examples:
      | field                                      | outcome                       |
      | schema-matched                             | answered "Yes"                |
      | page-read with no custom Approved Answer   | blocked for manual completion |

  @happy @ac-1.9 @r2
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

  # ── Happy path: re-bind and files ───────────────────────────

  @happy @ac-1.11
  Scenario: A host-shell command re-binds the Operator's Google sub
    Given the multi-Candidate migration has run
    And Ada's Candidate is bound to Google sub "google-sub-ada-0001"
    When the host-shell re-bind command runs with Google sub "google-sub-ada-0002"
    Then Ada's Candidate is bound to Google sub "google-sub-ada-0002"
    And Ada's Career Profile, Approved Answers, Applications and Job Preferences are unchanged
    And a Google account with sub "google-sub-ada-0001" can no longer sign in

  @happy @ac-1.12
  Scenario: Stored files move to per-Candidate locations with unchanged checksums
    Given before migration the resume "ada-okafor-resume.pdf" has SHA-256 "9f2c6e0b1d4a7c3e5f8a2b6d0c4e7f1a3b5d9e2c6f0a4b8d1e3c5a7f9b2d4e6a"
    When the multi-Candidate migration runs
    Then "ada-okafor-resume.pdf" is stored under Ada's per-Candidate location
    And Ada can open "ada-okafor-resume.pdf" from her dashboard
    And its SHA-256 is "9f2c6e0b1d4a7c3e5f8a2b6d0c4e7f1a3b5d9e2c6f0a4b8d1e3c5a7f9b2d4e6a"

  @happy @ac-1.12
  Scenario: Every Tailored Document file stays readable by the owner after migration
    Given before migration 18 Tailored Document files exist with recorded SHA-256 values
    When the multi-Candidate migration runs
    Then all 18 files are stored under Ada's per-Candidate location
    And each file opens from Ada's dashboard with its recorded SHA-256

  # (r2) Pending prd.r2 Open question 5 (names-only evidence export, or persistent evidence storage). Blocking for slice G only.
  @happy @ac-1.13 @r2 @pending-evidence-decision
  Scenario: Submission evidence files from before migration belong to the owner
    Given before migration the submission event for attempt "att-0007" names the evidence files "att-0007-confirm.yml" and "att-0007-confirm.png"
    And both files exist with recorded SHA-256 values
    When the multi-Candidate migration runs
    Then both evidence files belong to Ada's Candidate
    And each opens for Ada with its recorded SHA-256
    And a request for either file from another Candidate's session returns a 404 not-found response

  # (r2) Pending prd.r2 Open question 5 (names-only evidence export, or persistent evidence storage). Blocking for slice G only.
  @happy @ac-1.13 @ac-6.4 @r2 @slice-E @pending-evidence-decision
  Scenario: Evidence files from later attempts are kept per Candidate
    Given the multi-Candidate migration has run and Kofi is an active Candidate
    When a submission attempt for Kofi records evidence files
    Then the evidence files are stored under Kofi's per-Candidate location
    And they are not readable from Ada's session

  # ── Happy path: the migration test ──────────────────────────

  @happy @ac-1.15 @r2
  Scenario Outline: The seeded schema 0009 migration test keeps every value and every count
    Given a database at schema "0009" seeded with rows in every slice 5 and slice 6 table
    And the seed holds an Application in each submission state, outbox rows in every status and a daily summary row
    And the seed's Activation Gate is "<gate>"
    And the row count and every r2 AC 1 value per table are recorded
    When the multi-Candidate migration runs
    Then every seeded row carries Ada's Candidate ID
    And every recorded value is unchanged
    And the row count per table equals the recorded count

    Examples:
      | gate     |
      | passed   |
      | unpassed |

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-1.14
  Scenario: A failed migration leaves the database unchanged
    Given the database row count per table is recorded
    And the migration is forced to fail while assigning Application rows
    When the multi-Candidate migration runs
    Then the database row count per table equals the recorded counts
    And no Candidate record exists
    And no row carries an owning Candidate

  @sad @ac-1.14 @r2
  Scenario: A migration failing on the outbox leaves slice 5 and slice 6 rows untouched
    Given every slice 5 and slice 6 row is recorded
    And the migration is forced to fail while assigning notification outbox rows
    When the multi-Candidate migration runs
    Then every slice 5 and slice 6 row equals its recorded value
    And the schema is still at "0009-notification-sender"

  @sad @ac-1.14
  Scenario Outline: After a failed migration the services refuse to start
    Given the multi-Candidate migration failed
    When the "<service>" starts
    Then the "<service>" refuses to start
    And its startup log states that the multi-Candidate migration has not completed

    Examples:
      | service |
      | api     |
      | worker  |

  @sad @ac-1.14 @r2
  Scenario: No email is sent and no submission starts while the migration has failed
    Given Ada has 1 pending outbox row and 1 queued Application
    And the multi-Candidate migration failed
    When the worker is started
    Then the worker refuses to start
    And the pending outbox row is still pending with 0 attempts
    And the queued Application is still queued

  @sad @ac-1.10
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

  @sad @ac-1.10
  Scenario: A stale CANDIDATE_GOOGLE_SUB cannot re-bind access
    Given the multi-Candidate migration has run
    And Ada's Candidate is bound to Google sub "google-sub-ada-0002" after a re-bind
    And "CANDIDATE_GOOGLE_SUB" is removed from the server environment
    When a Google account with sub "google-sub-ada-0001" signs in
    Then the sign-in is refused
    And no session is created

  @sad @ac-1.4 @r2
  Scenario: The Operator's emails wait as pending until an address exists
    Given the worker environment sets "NOTIFY_TO" to ""
    And the multi-Candidate migration has run
    And Ada has not signed in since the migration
    When Ada's Application for requisition "R-1042" becomes a Confirmed Submission
    And the sender runs
    Then no email is sent for requisition "R-1042"
    And its outbox row is "pending" with 0 attempts
    And after Ada signs in with verified email "ada.okafor@gmail.com" the next sender run sends it to "ada.okafor@gmail.com"

  @sad @ac-1.5 @r2
  Scenario: Before the owner signs in again the console shows her email as not recorded yet
    Given the multi-Candidate migration has run
    And Ada's existing session from before the migration is still valid
    When Ada opens the Operator console with that session
    Then Ada's row shows the email as "Not recorded yet"

  # ── Validation: R2-6 migration refusals ─────────────────────

  @validation @ac-1.7 @r2
  Scenario: The migration refuses a latest work hour of 00:00 and names the setting
    Given "evaluation_setting" holds latest work hour "00:00"
    And the database row count per table is recorded
    When the multi-Candidate migration runs
    Then the migration stops before any change
    And its error names the setting "hours_cutoff"
    And the database row count per table equals the recorded counts
    And the schema is still at "0009-notification-sender"

  @validation @ac-1.7 @r2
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

  @validation @ac-1.7 @r2
  Scenario: Both unsupported settings are named in one refusal
    Given "evaluation_setting" holds latest work hour "00:00"
    And "candidate_setting" holds work authorization "Nigeria and Ghana"
    When the multi-Candidate migration runs
    Then the migration stops before any change
    And its error names the settings "hours_cutoff" and "work_authorization"

  @validation @ac-1.7 @r2
  Scenario: After the owner corrects the setting the migration runs
    Given the multi-Candidate migration stopped naming "work_authorization"
    When Ada changes her work authorization setting to "Nigeria only" in the dashboard
    And the multi-Candidate migration runs again
    Then the migration completes
    And Ada's Job Preferences work authorization is "Nigeria"

  @validation @ac-1.11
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

  @boundary @ac-1.9
  Scenario: The regression set has at least 30 postings and covers every rule outcome
    Given the regression fixture set
    When the fixture set is inspected
    Then it holds at least 30 postings
    And every EPIC-0001 AC 4 rule has at least one posting with result "met", one with "Unverified" and one with "violated", where the rule allows that result

  @boundary @ac-1.7 @r2
  Scenario Outline: Latest work hour values at the edge of what the migration accepts
    Given "evaluation_setting" holds latest work hour "<value>"
    When the multi-Candidate migration runs
    Then the migration "<result>"

    Examples:
      | value | result                            |
      | 00:00 | stops naming "hours_cutoff"       |
      | 01:00 | completes with latest work hour 01:00 |
      | 23:59 | completes with latest work hour 23:59 |

  @boundary @ac-1.2 @r2
  Scenario: An owner at the cap of 5 for today stays at the cap after migration
    Given today in "Africa/Lagos" is "2026-10-22"
    And before migration Ada has 5 automatic submissions counted for "2026-10-22"
    And Ada has a posting queued for automatic submission
    When the multi-Candidate migration runs at "2026-10-22T13:00:00+01:00"
    And Eve attempts an automatic submission for Ada on "2026-10-22"
    Then the submission does not start
    And the posting is queued for Ada's cap day "2026-10-23"

  @boundary @ac-1.2 @r2
  Scenario: A migration that runs across WAT midnight counts the next day from zero
    Given before migration Ada has 5 automatic submissions counted for "2026-10-22"
    When the multi-Candidate migration completes at "2026-10-23T00:00:30+01:00"
    Then Ada's automatic submission count for "2026-10-22" is 5
    And Ada's automatic submission count for "2026-10-23" is 0

  @boundary @ac-1.3 @r2
  Scenario: A row that used its last allowed attempt before migration is not retried
    Given before migration Ada's blocked email for requisition "R-1006" has status "failed" after 5 attempts
    When the multi-Candidate migration runs
    And the sender runs
    Then no attempt is made for requisition "R-1006"
    And its attempts are still 5

  @boundary @ac-1.3 @r2
  Scenario: A row left sending by a crash before migration is marked failed, not resent
    Given before migration Ada's success email for requisition "R-1004" has status "sending"
    When the multi-Candidate migration runs and the worker starts
    Then the row's status is "failed" with last error "interrupted"
    And no email is sent for requisition "R-1004"

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-1.11
  Scenario: The re-bind cannot be performed from the dashboard or API
    Given the multi-Candidate migration has run
    And Ada is signed in to the dashboard as the Operator
    When a request from the dashboard asks to re-bind the Operator's Google sub to "google-sub-ada-0002"
    Then the request returns "404"
    And Ada's Candidate is still bound to Google sub "google-sub-ada-0001"

  @permission @ac-1.10
  Scenario: After migration CANDIDATE_GOOGLE_SUB is not read at runtime
    Given the multi-Candidate migration has run
    And "CANDIDATE_GOOGLE_SUB" is removed from the server environment
    When Ada signs in with Google account sub "google-sub-ada-0001"
    Then the sign-in succeeds
    And access was decided by the sub bound to Ada's Candidate record

  @permission @ac-1.4 @r2
  Scenario: NOTIFY_TO never addresses another Candidate's email
    Given the worker environment sets "NOTIFY_TO" to "ada.alerts@okafor.dev"
    And Kofi is an active Candidate with notification address "kofi.mensah@gmail.com"
    When Kofi's Application for requisition "BE-771" becomes a Confirmed Submission
    Then the success email's only recipient is "kofi.mensah@gmail.com"
    And no email for Kofi is addressed to "ada.alerts@okafor.dev"

  @permission @ac-1.5 @r2
  Scenario: The captured owner email comes only from a verified ID token
    Given the multi-Candidate migration has run
    When Ada signs in with Google sub "google-sub-ada-0001" and an ID token whose email "ada.okafor@gmail.com" is not verified
    Then Ada's account email is still not recorded

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-1.1
  Scenario: Running the migration a second time changes nothing
    Given the multi-Candidate migration has run
    And the database row count per table is recorded
    When the multi-Candidate migration runs again
    Then exactly one Candidate exists
    And the database row count per table equals the recorded counts

  @duplicate @ac-1.5 @r2
  Scenario: A second sign-in with a changed Google email keeps the first captured email
    Given Ada's account email was captured as "ada.okafor@gmail.com" at her first sign-in after migration
    When Ada signs in again with Google sub "google-sub-ada-0001" and verified email "ada.o@okafor.dev"
    Then Ada's account email is still "ada.okafor@gmail.com"

  @duplicate @ac-1.2 @r2
  Scenario: An existing application recorded twice before migration still blocks once
    Given before migration Ada's existing application URL "https://jobs.lever.co/acme/7f3c" is stored once
    When the multi-Candidate migration runs
    And Ada records the existing application "https://jobs.lever.co/acme/7f3c" again
    Then Ada has exactly one existing application for "https://jobs.lever.co/acme/7f3c"

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-1.1 @ac-1.8
  Scenario: Migrating an owner with no Applications and no gate progress
    Given a single-Candidate installation where "CANDIDATE_GOOGLE_SUB" is "google-sub-ada-0001"
    And the installation holds no Applications and no Activation Gate samples
    When the multi-Candidate migration runs
    Then Ada's Candidate exists with the Operator role
    And Ada's onboarding is marked complete
    And Ada's Activation Gate is pending with 0 samples counted

  @empty-state @ac-1.2 @ac-1.3 @r2
  Scenario: Migrating with empty slice 5 and slice 6 tables
    Given the slice 5 and slice 6 tables hold no rows and "activation_state" has no row
    When the multi-Candidate migration runs
    Then the migration completes
    And Ada has no existing applications, no submission day counts, no submission events and no outbox rows
    And Ada's Activation Gate has no existing applications completed time, no gate passed time and automatic submission off

  @empty-state @ac-1.3 @r2
  Scenario: Migrating with no Gmail settings leaves the sender unconfigured and emails waiting
    Given the worker environment sets none of "GMAIL_SMTP_USER", "GMAIL_SMTP_APP_PASSWORD" and "NOTIFY_TO"
    And before migration Ada has 2 pending outbox rows
    When the multi-Candidate migration runs and the worker starts
    Then the sender is not configured
    And both outbox rows are still pending with 0 attempts

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @manual @ac-1.14
  Scenario: The worker cannot process jobs while the migration is in progress
    Given the multi-Candidate migration is running
    When the worker attempts to start a discovery job
    Then the worker does not start the job
    And the job runs only after the migration has completed

  @concurrent @manual @ac-1.2 @ac-1.3 @r2
  Scenario: The migration waits for in-flight submission and send work to stop
    Given the worker is stopped for the migration while Ada's 09:00 WAT submission run has one Application "submitting"
    When the multi-Candidate migration runs and the worker starts
    Then that Application follows EPIC-0001 boot recovery and becomes an Uncertain Submission
    And it is never re-queued
    And no outbox row is claimed by two senders

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   71  (69 automated, 2 @manual; 50 tagged @r2); Outline rows not counted separately
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              GAP-G1 boot and migration error copy not in the PRD (scenarios assert the named key
#                    or setting). Evidence-file storage is pending prd.r2 Open question 5 (r2);
#                    AC 1.13 scenarios assert ownership and readability only.
# ─────────────────────────────────────────────────────────────────────
