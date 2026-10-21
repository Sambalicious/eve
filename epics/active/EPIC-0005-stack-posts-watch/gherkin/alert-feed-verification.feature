# Source: EPIC-0005 prd.r1.md — User story 3; Acceptance criteria 3.1-3.4 (plus 4.9, 7.3)
# The verification is one record for Google Alerts feeds as a source: verified_on + verification_basis,
#   both set together or neither (migration 0004 Job Source pattern).
# "Today" is the calendar date in WAT (Africa/Lagos, UTC+1, no daylight saving).
# API refusals are 400 `bad_request` with a field-level error; the code and field are asserted.
# The "not verified" refusal is `job_source_not_verified` (409) or an Architect-named equivalent (AC 3.3);
#   scenarios say "the not-verified error" so either name satisfies them.
# r2: Displayed copy quotes copy-deck.md and cites its C-SP-* key. Field errors: C-SP-VERIFY-DATE-ERR
#   "Enter the verification date.", C-SP-VERIFY-DATE-FUTURE "Enter today or an earlier date.",
#   C-SP-VERIFY-BASIS-ERR "Enter the basis for permitted use.", C-SP-VERIFY-BASIS-LONG "Use 500 characters or fewer."

Feature: Permitted-use verification for Alert feeds
  As the Candidate
  I want to record that reading Google Alerts feeds is permitted, with the date and basis, before Eve reads any feed
  So that the feature follows the same permitted-use rule as every Job Source

  Background:
    Given the Candidate is signed in to the dashboard with their Google account

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-3.1
  Scenario: The Alert feeds section starts with the verification record
    Given no Alert feed verification is recorded
    When the Candidate opens the Stack posts page
    Then the first item in the "Alert feeds" section is the verification record with a date field and a basis field

  # r2: toast text C-SP-VERIFY-SAVED
  @happy @ac-3.1 @ac-3.4
  Scenario: The Candidate records a verification
    Given today in WAT is "2026-10-21"
    And no Alert feed verification is recorded
    When the Candidate records the verification with date "2026-10-21" and basis "Reviewed Google Alerts terms on 2026-10-21; RSS delivery is a feature Google offers."
    Then the toast "Verification saved." is shown
    And the page shows the verification date "2026-10-21"
    And the page shows the basis "Reviewed Google Alerts terms on 2026-10-21; RSS delivery is a feature Google offers."

  @happy @ac-3.4
  Scenario: A recorded verification is shown after reload
    Given the Alert feed verification is recorded with date "2026-10-15" and basis "Reviewed Google Alerts terms."
    When the Candidate opens the Stack posts page
    Then the page shows the verification date "2026-10-15"
    And the page shows the basis "Reviewed Google Alerts terms."

  # r2: toast text C-SP-VERIFY-SAVED
  @happy @ac-3.4
  Scenario: The Candidate updates the date and basis of a recorded verification
    Given today in WAT is "2026-10-21"
    And the Alert feed verification is recorded with date "2026-10-15" and basis "Reviewed Google Alerts terms."
    When the Candidate updates the verification to date "2026-10-21" and basis "Re-read Google Alerts terms after their October update."
    Then the toast "Verification saved." is shown
    And the stored verification has date "2026-10-21" and basis "Re-read Google Alerts terms after their October update."

  @happy @ac-3.4
  Scenario: Updating the verification keeps registered Alert feeds and Stack posts
    Given the Alert feed verification is recorded with date "2026-10-15"
    And the Alert feed labelled "React posts" is registered
    And 3 Stack posts are stored
    When the Candidate updates the verification date to "2026-10-20"
    Then the Alert feed "React posts" is still registered
    And 3 Stack posts are still stored

  @happy @ac-3.1
  Scenario: The basis is stored trimmed
    Given no Alert feed verification is recorded
    When the Candidate records the verification with date "2026-10-20" and basis "   Reviewed Google Alerts terms.   "
    Then the stored basis is "Reviewed Google Alerts terms."

  # r2: copy C-SP-VERIFY-NONE and C-SP-VERIFY-WHY
  @happy @ac-3.3
  Scenario: Until verification is recorded the page explains that it is required and why
    Given no Alert feed verification is recorded
    When the Candidate opens the Stack posts page
    Then the verification record in "Alert feeds" shows the badge "Not verified"
    And it shows "Eve reads no Alert feed until you record that reading them is permitted, the same rule as every Job Source. Search links work without it."

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-3.3
  Scenario: Registering an Alert feed before verification is refused and nothing is fetched
    Given no Alert feed verification is recorded
    When a request to register "https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321" is sent with the session's CSRF token
    Then the request is refused with the not-verified error
    And no Alert feed is stored
    And no request is made to "www.google.com"

  # r2: reason copy C-SP-VERIFY-WHY
  @sad @ac-3.3
  Scenario: The registration form is unavailable until verification is recorded
    Given no Alert feed verification is recorded
    When the Candidate opens the Stack posts page
    Then the Alert feed registration action is unavailable
    And the "Alert feeds" section shows "Eve reads no Alert feed until you record that reading them is permitted, the same rule as every Job Source. Search links work without it."

  @sad @ac-3.3
  Scenario: Eve reads no feed when no verification is recorded
    Given no Alert feed verification is recorded
    And an Alert feed row "https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321" exists in storage
    When the scheduled 6-hour feed read runs
    Then no request is made to "www.google.com"
    And no Stack post is stored

  @sad @ac-3.4
  Scenario: The Candidate has no action to remove a recorded verification
    Given the Alert feed verification is recorded with date "2026-10-15" and basis "Reviewed Google Alerts terms."
    When the Candidate opens the Stack posts page
    Then the verification can be updated
    And no action to remove the verification is offered

  @sad @ac-3.1 @ac-3.4
  Scenario: The API refuses to clear a recorded verification
    Given the Alert feed verification is recorded with date "2026-10-15" and basis "Reviewed Google Alerts terms."
    When a request to save the verification with no date and no basis is sent with the session's CSRF token
    Then the request is refused with 400 "bad_request"
    And the stored verification still has date "2026-10-15" and basis "Reviewed Google Alerts terms."

  # ── Validation ──────────────────────────────────────────────

  # r2: field error text C-SP-VERIFY-BASIS-ERR, C-SP-VERIFY-DATE-ERR
  @validation @ac-3.1
  Scenario Outline: The date and basis must be set together
    Given no Alert feed verification is recorded
    When the Candidate submits the verification with date "<date>" and basis "<basis>"
    Then the <field> field shows "<error>"
    And no verification is stored

    Examples:
      | date       | basis                          | field | error                              |
      | 2026-10-20 |                                | basis | Enter the basis for permitted use. |
      |            | Reviewed Google Alerts terms.  | date  | Enter the verification date.       |

  @validation @ac-3.1
  Scenario Outline: The API refuses a date without a basis or a basis without a date
    Given no Alert feed verification is recorded
    When a request to save the verification with <body> is sent with the session's CSRF token
    Then the request is refused with 400 "bad_request" and a field-level error on "<field>"
    And no verification is stored

    Examples:
      | body                                                   | field              |
      | date "2026-10-20" and no basis                         | verification_basis |
      | basis "Reviewed Google Alerts terms." and no date      | verified_on        |

  # r2: field error text C-SP-VERIFY-BASIS-ERR
  @validation @ac-3.1
  Scenario Outline: A basis that is empty after trimming is refused
    Given no Alert feed verification is recorded
    When the Candidate submits the verification with date "2026-10-20" and basis "<basis>"
    Then the basis field shows "Enter the basis for permitted use."
    And no verification is stored

    Examples:
      | basis      |
      |            |
      | "   "      |
      | "\t\n "    |

  # r2: field error text C-SP-VERIFY-DATE-ERR
  @validation @ac-3.2
  Scenario Outline: The date must be a real calendar date
    Given no Alert feed verification is recorded
    When the Candidate submits the verification with date "<date>" and basis "Reviewed Google Alerts terms."
    Then the date field shows "Enter the verification date."
    And no verification is stored

    Examples:
      | date        |
      | 2026-02-30  |
      | 2026-13-01  |
      | 2025-02-29  |
      | 2026-00-10  |
      | 20-10-2026  |
      | yesterday   |

  @validation @ac-3.2
  Scenario Outline: The API refuses an invalid date with a field-level error
    Given no Alert feed verification is recorded
    When a request to save the verification with date "<date>" and basis "Reviewed Google Alerts terms." is sent with the session's CSRF token
    Then the request is refused with 400 "bad_request" and a field-level error on "verified_on"
    And no verification is stored

    Examples:
      | date        |
      | 2026-02-30  |
      | 2026-13-01  |
      | not-a-date  |
      | 2099-01-01  |

  @validation @ac-3.1
  Scenario: The API refuses a basis longer than 500 characters after trimming
    Given no Alert feed verification is recorded
    When a request to save the verification with date "2026-10-20" and a basis of 501 characters is sent with the session's CSRF token
    Then the request is refused with 400 "bad_request" and a field-level error on "verification_basis"
    And no verification is stored

  # r2: field error text C-SP-VERIFY-DATE-ERR
  @validation @ac-3.2 @ac-3.4
  Scenario: An invalid update keeps the previously recorded verification
    Given the Alert feed verification is recorded with date "2026-10-15" and basis "Reviewed Google Alerts terms."
    When the Candidate updates the verification date to "2026-02-30"
    Then the date field shows "Enter the verification date."
    And the stored verification still has date "2026-10-15" and basis "Reviewed Google Alerts terms."
    And the date field still holds "2026-02-30"

  # ── Boundary ────────────────────────────────────────────────

  # r2: refusal text C-SP-VERIFY-BASIS-LONG
  @boundary @ac-3.1
  Scenario Outline: Basis length limits are measured after trimming
    Given no Alert feed verification is recorded
    When the Candidate submits the verification with date "2026-10-20" and a basis of <length> characters surrounded by <padding> spaces on each side
    Then the verification is <outcome>

    Examples:
      | length | padding | outcome                                     |
      | 1      | 0       | stored                                      |
      | 1      | 3       | stored                                      |
      | 500    | 0       | stored                                      |
      | 500    | 5       | stored                                      |
      | 501    | 0       | refused with "Use 500 characters or fewer." on the basis |

  # r2: refusal text C-SP-VERIFY-DATE-FUTURE
  @boundary @ac-3.2
  Scenario Outline: The date may be today in WAT but not tomorrow in WAT
    Given the current time is "<now UTC>" UTC
    And no Alert feed verification is recorded
    When the Candidate submits the verification with date "<date>" and basis "Reviewed Google Alerts terms."
    Then the verification is <outcome>

    Examples:
      | now UTC              | date       | outcome                                 |
      | 2026-10-21T12:00:00Z | 2026-10-21 | stored                                  |
      | 2026-10-21T12:00:00Z | 2026-10-22 | refused with "Enter today or an earlier date." on the date |
      | 2026-10-21T23:30:00Z | 2026-10-22 | stored                                  |
      | 2026-10-21T22:59:59Z | 2026-10-22 | refused with "Enter today or an earlier date." on the date |
      | 2026-10-21T23:00:00Z | 2026-10-22 | stored                                  |

  @boundary @ac-3.2
  Scenario: A date far in the past is accepted
    Given no Alert feed verification is recorded
    When the Candidate records the verification with date "2020-01-01" and basis "Reviewed Google Alerts terms."
    Then the stored verification has date "2020-01-01"

  @boundary @ac-3.2
  Scenario: A leap-day date is accepted in a leap year
    Given today in WAT is "2026-10-21"
    And no Alert feed verification is recorded
    When the Candidate records the verification with date "2024-02-29" and basis "Reviewed Google Alerts terms."
    Then the stored verification has date "2024-02-29"

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-3.4
  Scenario: Saving the same verification twice leaves one record with those values
    Given no Alert feed verification is recorded
    When the Candidate records the verification with date "2026-10-20" and basis "Reviewed Google Alerts terms."
    And records the verification again with date "2026-10-20" and basis "Reviewed Google Alerts terms."
    Then exactly one Alert feed verification record exists
    And it has date "2026-10-20" and basis "Reviewed Google Alerts terms."

  @duplicate @ac-3.4 @ac-4.9
  Scenario: The verification is one installation-wide record with no candidate identifier
    Given no Alert feed verification is recorded
    When the Candidate records the verification with date "2026-10-20" and basis "Reviewed Google Alerts terms."
    Then exactly one Alert feed verification record exists for the installation
    And the record has no candidate identifier

  # ── Empty state ─────────────────────────────────────────────

  # r2: empty-state copy C-SP-POSTS-EMPTY-UNVERIFIED-TITLE, -BODY, -ACTION
  @empty-state @ac-3.3 @ac-7.3
  Scenario: Before verification the Posts section points to the verification step
    Given no Alert feed verification is recorded
    And no Stack post is stored
    When the Candidate opens the Stack posts page
    Then the "Posts" section shows the empty state "Posts start after verification"
    And the empty state shows "Record permitted use under Alert feeds, then add a feed."
    And its link "Go to Alert feeds" leads to the verification record in "Alert feeds"

  # ── Separation ──────────────────────────────────────────────

  @happy @ac-3.1 @ac-9.2
  Scenario: Recording the Alert feed verification changes no Job Source verification
    Given the remote board "Remotive" has no verification
    When the Candidate records the Alert feed verification with date "2026-10-20" and basis "Reviewed Google Alerts terms."
    Then the remote board "Remotive" still has no verification
    And the Job sources page lists no Google Alerts source

  # ── Concurrent / race ───────────────────────────────────────

  # r2: toast text C-SP-VERIFY-SAVED
  @concurrent @ac-3.4
  Scenario: Two tabs updating the verification leave the last successful save stored
    Given the Alert feed verification is recorded with date "2026-10-15" and basis "Basis A"
    And the Candidate opened the Stack posts page in tab A and tab B
    When the Candidate updates the basis to "Basis B" in tab A
    And then updates the basis to "Basis C" in tab B
    Then both saves show the toast "Verification saved."
    And the stored basis is "Basis C"

  @concurrent @ac-3.3 @manual
  Scenario: A registration sent in the same moment as the first verification is either refused or accepted, never half-stored
    Given no Alert feed verification is recorded
    When the first verification save and a feed registration reach the server at the same moment
    Then either the registration is refused with the not-verified error and no feed is stored
    Or the verification is stored before the registration fetch is made

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   29  (28 automated, 1 @manual) — 7 are Scenario Outlines
# Path coverage:     happy, sad, validation, boundary, duplicate, empty-state, concurrent
# Gaps:              r2 quotes copy-deck.md keys. API field names verified_on / verification_basis follow migration 0004; the Architect may rename.
# ─────────────────────────────────────────────────────────────────────
