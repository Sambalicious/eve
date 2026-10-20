# Source: EPIC-0002 prd.md — User story 4; Acceptance criteria 1.1–1.8
# AC IDs are <section>.<position> in the PRD's acceptance criteria (1.3 = third bullet of section 1).
# Personas: the Operator is Ada Okafor, Google sub "google-sub-ada-0001", email "ada.okafor@gmail.com".
# Exact UI and boot error copy is not defined by the PRD (GAP-G1). Scenarios assert the refusal,
# the named key, and unchanged state, not full message strings.

Feature: Migration of the existing Candidate and Operator bootstrap
  As the Operator
  I want my existing Career Profile, Approved Answers, settings, Applications and approvals carried over unchanged
  So that inviting others does not change how Eve works for me

  Background:
    Given a single-Candidate installation where "CANDIDATE_GOOGLE_SUB" is "google-sub-ada-0001"
    And the installation holds Ada's resume upload, Career Profile versions 1 and 2, 14 Approved Answers, salary answers, preferred pay, contact details, settings, AI provider approval, 212 Job Postings with Eligibility results and Match evidence, 9 Applications with Tailored Documents, AI call records and 1 active session

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-1.1
  Scenario: The migration creates one Candidate for the owner with the Operator role
    When the multi-Candidate migration runs
    Then exactly one Candidate exists
    And that Candidate is bound to Google sub "google-sub-ada-0001"
    And that Candidate has the Operator role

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

  @happy @ac-1.2
  Scenario: The owner's Job Preferences are created from the current hardcoded values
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

  @happy @ac-1.3
  Scenario: The owner's onboarding is marked complete and the wizard never appears
    Given the multi-Candidate migration has run
    When Ada signs in with Google account sub "google-sub-ada-0001"
    Then Ada lands on Home
    And Ada's onboarding is marked complete
    And the onboarding wizard is not shown

  @happy @ac-1.3
  Scenario Outline: Approvals and gate state carry over to the owner
    Given before migration "<item>" was "<state>"
    When the multi-Candidate migration runs
    Then Ada's "<item>" is "<state>"

    Examples:
      | item                           | state                       |
      | AI provider approval           | approved on 2026-10-18      |
      | employer list approval         | approved on 2026-10-19      |
      | approved Career Profile version | version 2                  |
      | Activation Gate                | pending, 3 samples counted  |

  @happy @ac-1.4
  Scenario: The regression set gives the migrated owner identical results
    Given a regression set of 30 fixture postings covering every EPIC-0001 AC 4 Eligibility rule outcome
    And the pre-migration code's verdicts, Unverified labels, Match results and ranking order are recorded for that set
    When the regression set is evaluated for Ada after migration
    Then every posting has the same verdict per rule as recorded
    And every posting has the same Unverified labels as recorded
    And every posting has the same Match result as recorded
    And the ranking order is identical to the recorded order

  @happy @ac-1.4 @ac-5.7 @ac-5.8
  Scenario: The new seniority and employment type rules add no label for the migrated owner
    Given the multi-Candidate migration has run
    When the regression set is evaluated for Ada
    Then the seniority rule result is "Not applicable" for every posting
    And the employment type rule result is "Not applicable" for every posting
    And no posting gains an Unverified label it did not have before migration

  @happy @ac-1.4
  Scenario: The EPIC-0001 test suite passes against the migrated owner
    Given the multi-Candidate migration has run
    When the EPIC-0001 test suite runs with Ada as the Candidate
    Then every EPIC-0001 test passes

  @happy @ac-1.6
  Scenario: A host-shell command re-binds the Operator's Google sub
    Given the multi-Candidate migration has run
    And Ada's Candidate is bound to Google sub "google-sub-ada-0001"
    When the host-shell re-bind command runs with Google sub "google-sub-ada-0002"
    Then Ada's Candidate is bound to Google sub "google-sub-ada-0002"
    And Ada's Career Profile, Approved Answers, Applications and Job Preferences are unchanged
    And a Google account with sub "google-sub-ada-0001" can no longer sign in

  @happy @ac-1.7
  Scenario: Stored files move to per-Candidate locations with unchanged checksums
    Given before migration the resume "ada-okafor-resume.pdf" has SHA-256 "9f2c6e0b1d4a7c3e5f8a2b6d0c4e7f1a3b5d9e2c6f0a4b8d1e3c5a7f9b2d4e6a"
    When the multi-Candidate migration runs
    Then "ada-okafor-resume.pdf" is stored under Ada's per-Candidate location
    And Ada can open "ada-okafor-resume.pdf" from her dashboard
    And its SHA-256 is "9f2c6e0b1d4a7c3e5f8a2b6d0c4e7f1a3b5d9e2c6f0a4b8d1e3c5a7f9b2d4e6a"

  @happy @ac-1.7
  Scenario: Every Tailored Document file stays readable by the owner after migration
    Given before migration 18 Tailored Document files exist with recorded SHA-256 values
    When the multi-Candidate migration runs
    Then all 18 files are stored under Ada's per-Candidate location
    And each file opens from Ada's dashboard with its recorded SHA-256

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-1.8
  Scenario: A failed migration leaves the database unchanged
    Given the database row count per table is recorded
    And the migration is forced to fail while assigning Application rows
    When the multi-Candidate migration runs
    Then the database row count per table equals the recorded counts
    And no Candidate record exists
    And no row carries an owning Candidate

  @sad @ac-1.8
  Scenario Outline: After a failed migration the services refuse to start
    Given the multi-Candidate migration failed
    When the "<service>" starts
    Then the "<service>" refuses to start
    And its startup log states that the multi-Candidate migration has not completed

    Examples:
      | service |
      | api     |
      | worker  |

  @sad @ac-1.5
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

  @sad @ac-1.5
  Scenario: A stale CANDIDATE_GOOGLE_SUB cannot re-bind access
    Given the multi-Candidate migration has run
    And Ada's Candidate is bound to Google sub "google-sub-ada-0002" after a re-bind
    And "CANDIDATE_GOOGLE_SUB" is removed from the server environment
    When a Google account with sub "google-sub-ada-0001" signs in
    Then the sign-in is refused
    And no session is created

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-1.6
  Scenario Outline: The re-bind command refuses an invalid target
    Given the multi-Candidate migration has run
    When the host-shell re-bind command runs with Google sub "<sub>"
    Then the command exits with an error
    And Ada's Candidate is still bound to Google sub "google-sub-ada-0001"

    Examples:
      | sub                 |
      |                     |
      | google-sub-kofi-0101 |

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-1.4
  Scenario: The regression set has at least 30 postings and covers every rule outcome
    Given the regression fixture set
    When the fixture set is inspected
    Then it holds at least 30 postings
    And every EPIC-0001 AC 4 rule has at least one posting with result "met", one with "Unverified" and one with "violated", where the rule allows that result

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-1.6
  Scenario: The re-bind cannot be performed from the dashboard or API
    Given the multi-Candidate migration has run
    And Ada is signed in to the dashboard as the Operator
    When a request from the dashboard asks to re-bind the Operator's Google sub to "google-sub-ada-0002"
    Then the request returns "404"
    And Ada's Candidate is still bound to Google sub "google-sub-ada-0001"

  @permission @ac-1.5
  Scenario: After migration CANDIDATE_GOOGLE_SUB is not read at runtime
    Given the multi-Candidate migration has run
    And "CANDIDATE_GOOGLE_SUB" is removed from the server environment
    When Ada signs in with Google account sub "google-sub-ada-0001"
    Then the sign-in succeeds
    And access was decided by the sub bound to Ada's Candidate record

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-1.1
  Scenario: Running the migration a second time changes nothing
    Given the multi-Candidate migration has run
    And the database row count per table is recorded
    When the multi-Candidate migration runs again
    Then exactly one Candidate exists
    And the database row count per table equals the recorded counts

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-1.1 @ac-1.3
  Scenario: Migrating an owner with no Applications and no gate progress
    Given a single-Candidate installation where "CANDIDATE_GOOGLE_SUB" is "google-sub-ada-0001"
    And the installation holds no Applications and no Activation Gate samples
    When the multi-Candidate migration runs
    Then Ada's Candidate exists with the Operator role
    And Ada's onboarding is marked complete
    And Ada's Activation Gate is pending with 0 samples counted

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @manual @ac-1.8
  Scenario: The worker cannot process jobs while the migration is in progress
    Given the multi-Candidate migration is running
    When the worker attempts to start a discovery job
    Then the worker does not start the job
    And the job runs only after the migration has completed
