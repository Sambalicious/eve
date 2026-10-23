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
# r3: API field names follow api-contract.md v1.14.x: `verifiedOn` and `verificationBasis` (camelCase in the
#   request and in `fieldErrors[].field`). The database columns stay verified_on / verification_basis.
# r3: architecture.r1.md item 4 (CR-E5-04, SEC-E5-06). "Characters" means Unicode code points after trimming
#   (`[...text].length`): an astral emoji such as "😀" (U+1F600, two UTF-16 code units) counts 1, a flag such as
#   "🇳🇬" (two code points) counts 2, and CRLF counts 2. The basis may hold TAB, LF and CR; any other character
#   in U+0000 to U+001F, or U+007F, is refused with field problem `invalid_characters` and the field error
#   C-SP-VERIFY-BASIS-ERR-CHARS "The basis has hidden characters Eve can't save. Type it again or paste it as
#   plain text." Per field the first that applies is reported: missing, then invalid_characters, then too_long.
# r3: CR-E5-01. A save with several bad fields returns one field error per bad field in the same 400 response.
# r4: architecture.r1.md "Revision r4" item 4 (SEC-E5F-02, contract v1.15.2). The basis also refuses C1 controls
#   (U+0080 to U+009F), bidi controls (U+061C, U+200E, U+200F, U+202A to U+202E, U+2066 to U+2069) and U+200B,
#   U+2060, U+FEFF with the same `invalid_characters` and the same copy. U+200C (ZWNJ), U+200D (ZWJ) and U+00A0
#   stay allowed. Values stored earlier are not rewritten.
# r4: design-spec.r2.md "Revision r2" item 1 (N-7). The verification dialog never grows past the viewport height
#   minus 32px; its title and its Cancel and Save actions stay on screen and the basis scrolls inside.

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

  # r3: field names per api-contract.md v1.14.x
  @validation @ac-3.1
  Scenario Outline: The API refuses a date without a basis or a basis without a date
    Given no Alert feed verification is recorded
    When a request to save the verification with <body> is sent with the session's CSRF token
    Then the request is refused with 400 "bad_request" and a field-level error on "<field>"
    And no verification is stored

    Examples:
      | body                                                   | field             |
      | date "2026-10-20" and no basis                         | verificationBasis |
      | basis "Reviewed Google Alerts terms." and no date      | verifiedOn        |

  # r3: CR-E5-01, all field errors in one response
  @validation @ac-3.1 @ac-3.2
  Scenario Outline: The API returns every field error of a verification save together
    Given the current time is "2026-10-21T12:00:00Z" UTC
    And no Alert feed verification is recorded
    When a request to save the verification with date <date> and basis <basis> is sent with the session's CSRF token
    Then the request is refused with 400 "bad_request"
    And "fieldErrors" holds exactly these items, in any order:
      | field             | problem          |
      | verifiedOn        | <date problem>   |
      | verificationBasis | <basis problem>  |
    And no verification is stored

    Examples:
      | date         | basis                             | date problem | basis problem      |
      | "2026-10-22" | "   "                             | future_date  | missing            |
      | "2026-02-30" | of 501 characters                 | invalid      | too_long           |
      | "2099-01-01" | "basis\u0000x"                    | future_date  | invalid_characters |
      | missing      | missing                           | missing      | missing            |

  # r3: CR-E5-01; field errors C-SP-VERIFY-DATE-FUTURE and C-SP-VERIFY-BASIS-ERR
  @validation @ac-3.1 @ac-3.2
  Scenario: The verification form shows the date and basis errors at the same time
    Given the current time is "2026-10-21T12:00:00Z" UTC
    And no Alert feed verification is recorded
    When the Candidate submits the verification with date "2026-10-22" and basis "   "
    Then the date field shows "Enter today or an earlier date."
    And the basis field shows "Enter the basis for permitted use."
    And both errors are shown after one submit, without a second submit
    And no verification is stored

  # r3: SEC-E5-06, control characters give a 400 field error, never a 500
  # r4: SEC-E5F-02, rows added for C1 controls, bidi controls, U+200B, U+2060 and U+FEFF
  @validation @ac-3.1
  Scenario Outline: The API refuses a basis that contains a control character other than tab or a line break
    Given no Alert feed verification is recorded
    When a request to save the verification with date "2026-10-20" and the raw JSON basis <basis> is sent with the session's CSRF token
    Then the request is refused with 400 "bad_request"
    And "fieldErrors" contains field "verificationBasis" with problem "<problem>"
    And the response is not a 500 "internal_error"
    And no verification is stored

    Examples:
      | basis                                  | problem            |
      | "basis\u0000x"                         | invalid_characters |
      | "\u0000"                               | invalid_characters |
      | "Reviewed\u0001 terms"                 | invalid_characters |
      | "Reviewed\u001b[31m terms"             | invalid_characters |
      | "Reviewed\u001f terms"                 | invalid_characters |
      | "Reviewed\u007f terms"                 | invalid_characters |
      | "Reviewed\u000b terms"                 | invalid_characters |
      | "Reviewed\u000c terms"                 | invalid_characters |
      | "Reviewed\u0085 terms"                 | invalid_characters |
      | "Reviewed\u0080 terms"                 | invalid_characters |
      | "Reviewed\u009f terms"                 | invalid_characters |
      | "Reviewed\u061c terms"                 | invalid_characters |
      | "Reviewed\u200e terms"                 | invalid_characters |
      | "Reviewed\u200f terms"                 | invalid_characters |
      | "Reviewed\u202a terms"                 | invalid_characters |
      | "Reviewed\u202e terms"                 | invalid_characters |
      | "Reviewed\u2066 terms"                 | invalid_characters |
      | "Reviewed\u2069 terms"                 | invalid_characters |
      | "Reviewed\u200b terms"                 | invalid_characters |
      | "Reviewed\u2060 terms"                 | invalid_characters |
      | "Reviewed\ufeff terms"                 | invalid_characters |
      | "\ufeffReviewed terms"                 | invalid_characters |
      | "   "                                  | missing            |
      | 500 letters followed by "\u0000"       | invalid_characters |
      | 501 letters followed by "\u0000"       | invalid_characters |

  # r3: SEC-E5-06, TAB, LF and CR are allowed in the basis only
  @boundary @ac-3.1
  Scenario Outline: A basis with tabs and line breaks is saved as typed
    Given no Alert feed verification is recorded
    When a request to save the verification with date "2026-10-20" and the raw JSON basis <basis> is sent with the session's CSRF token
    Then the verification is stored
    And the stored basis is <stored>

    Examples:
      | basis                                          | stored                                         |
      | "Reviewed Google Alerts terms.\nSee notes."    | "Reviewed Google Alerts terms.\nSee notes."    |
      | "Reviewed\r\nGoogle Alerts terms."             | "Reviewed\r\nGoogle Alerts terms."             |
      | "Reviewed\tGoogle Alerts terms."               | "Reviewed\tGoogle Alerts terms."               |
      | "\n\tReviewed terms.\r\n"                      | "Reviewed terms."                              |

  # r4: SEC-E5F-02, joiners and the no-break space stay allowed
  @boundary @ac-3.1
  Scenario Outline: A basis with a zero-width joiner, non-joiner or no-break space is saved as typed
    Given no Alert feed verification is recorded
    When a request to save the verification with date "2026-10-20" and the raw JSON basis <basis> is sent with the session's CSRF token
    Then the verification is stored
    And the stored basis is <basis>

    Examples:
      | basis                                                  |
      | "Reviewed\u00a0Google Alerts terms."                    |
      | "Reviewed terms with \u0645\u06cc\u200c\u062e\u0648\u0627\u0647\u0645" |
      | "Reviewed by the team \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67" |

  # r3: SEC-E5-06; field error C-SP-VERIFY-BASIS-ERR-CHARS
  @validation @ac-3.1 @ac-1.3
  Scenario: Pasting a basis with a hidden control character shows the hidden-characters error
    Given no Alert feed verification is recorded
    When the Candidate pastes a basis that contains the character U+0007 and submits the verification with date "2026-10-20"
    Then the basis field shows "The basis has hidden characters Eve can't save. Type it again or paste it as plain text."
    And the basis field is described by that error
    And the basis field still holds the pasted text
    And no verification is stored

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
    Then the request is refused with 400 "bad_request" and a field-level error on "verifiedOn"
    And no verification is stored

    Examples:
      | date        |
      | 2026-02-30  |
      | 2026-13-01  |
      | not-a-date  |
      | 2099-01-01  |

  # r3: field name per api-contract.md v1.14.x
  @validation @ac-3.1
  Scenario: The API refuses a basis longer than 500 characters after trimming
    Given no Alert feed verification is recorded
    When a request to save the verification with date "2026-10-20" and a basis of 501 characters is sent with the session's CSRF token
    Then the request is refused with 400 "bad_request" and a field-level error on "verificationBasis"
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

  # r4: N-7, design-spec.r2.md Revision r2 item 1. "On screen" means the whole element lies inside the viewport.
  @boundary @ac-3.1 @ac-1.3
  Scenario Outline: On a 375px phone the verification dialog keeps its title and actions on screen with a long basis
    Given no Alert feed verification is recorded
    And the browser viewport is <viewport>
    And the Candidate opened the verification dialog on the Stack posts page
    When the Candidate <content>
    Then the dialog is no taller than the viewport height minus 32px
    And the dialog title is on screen
    And the "Cancel" and "Save" actions are on screen and can be activated by pointer
    And the end of the basis text and every error shown can be reached by scrolling inside the dialog
    And scrolling inside the dialog leaves the title and the "Cancel" and "Save" actions where they were

    Examples:
      | viewport | content                                                                                                                   |
      | 375x667  | enters the date "2026-10-20" and a basis of 500 characters of prose                                                       |
      | 375x812  | enters the date "2026-10-20" and a basis of 500 characters of prose                                                       |
      | 375x667  | enters the date "2026-10-20" and a basis of 501 "😀" with no spaces                                                        |
      | 375x812  | enters the date "2026-10-20" and a basis of 501 "😀" with no spaces                                                        |
      | 375x667  | has a basis of 501 characters of prose, with the date error, the basis error and the dialog alert "Couldn't save the verification. Nothing changed. Try again." shown together |
      | 375x812  | has a basis of 501 characters of prose, with the date error, the basis error and the dialog alert "Couldn't save the verification. Nothing changed. Try again." shown together |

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

  # r3: CR-E5-04, code points with astral characters at the boundary; refusal text C-SP-VERIFY-BASIS-LONG
  @boundary @ac-3.1
  Scenario Outline: Basis length is counted in code points, the same in the form, the API and the database
    Given no Alert feed verification is recorded
    When the basis <basis> is submitted with date "2026-10-20" <via>
    Then the verification is <outcome>
    And the basis counter shows "<counter>" when submitted through the form

    Examples:
      | basis                                                       | via                    | outcome                                                  | counter    |
      | of 500 "😀" (500 code points, 1,000 UTF-16 units)            | through the form       | stored                                                   | 500 of 500 |
      | of 500 "😀" (500 code points, 1,000 UTF-16 units)            | as a raw API request   | stored                                                   | 500 of 500 |
      | of 501 "😀"                                                  | through the form       | refused with "Use 500 characters or fewer." on the basis | 501 of 500 |
      | of 501 "😀"                                                  | as a raw API request   | refused with problem "too_long" on "verificationBasis"   | 501 of 500 |
      | of 499 letters then "😀"                                     | as a raw API request   | stored                                                   | 500 of 500 |
      | of 499 letters then "🇳🇬" (2 code points)                    | as a raw API request   | refused with problem "too_long" on "verificationBasis"   | 501 of 500 |
      | of 498 letters then "\r\n" then 1 letter (CRLF counts 2)     | as a raw API request   | refused with problem "too_long" on "verificationBasis"   | 501 of 500 |
      | of 500 "😀" surrounded by 5 spaces on each side              | as a raw API request   | stored                                                   | 500 of 500 |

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

  # r4: @manual removed. Automated in apps/api/test/stack-posts-races.int-spec.ts,
  #   describe "alert-feed-verification.feature @concurrent @ac-3.3 (first verification vs a registration)":
  #   - "verification still uncommitted when the registration checks: refused 409, no feed stored, no fetch"
  #   - "verification committed before the registration's check: the fetch is made only after it is stored"
  #   - "20 simultaneous pairs: each is refused with nothing stored, or accepted with the verification stored before the fetch; never half-stored"
  @concurrent @ac-3.3
  Scenario: A registration sent in the same moment as the first verification is either refused or accepted, never half-stored
    Given no Alert feed verification is recorded
    When the first verification save and a feed registration reach the server at the same moment
    Then either the registration is refused with the not-verified error and no feed is stored
    Or the verification is stored before the registration fetch is made

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   37  (37 automated, 0 @manual) — 13 are Scenario Outlines (r4: +2; race automated)
# Path coverage:     happy, sad, validation, boundary, duplicate, empty-state, concurrent
# Gaps:              None. r3 adds all-field-errors (CR-E5-01), code-point lengths (CR-E5-04) and control characters
#                    (SEC-E5-06), and uses the contract field names verifiedOn / verificationBasis.
#                    r4 adds C1/bidi/invisible refusals and allowed joiners (SEC-E5F-02) and the 375px dialog (N-7).
# ─────────────────────────────────────────────────────────────────────
