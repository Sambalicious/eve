# Source: EPIC-0008 prd.md — User story 3; Acceptance criteria 2.1-2.3, 6.1, 7.2
# Terms, people and copy rule: see stack-feed-own-record.feature header.
# Example URLs (synthetic):
#   SFEED_A = https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321  (last 6: "654321")
#   SFEED_B = https://www.google.com/alerts/feeds/01234567890123456789/1111111111111222333  (last 6: "222333")
#   HFEED_A = https://www.google.com/alerts/feeds/01234567890123456789/5555555555555123456  (a Hiring Alert feed)
# Check order on the Stack posts registration (unchanged from EPIC-0005 and EPIC-0007 Phase 3, AC 2.1):
#   session, CSRF, field errors, 409 alert_feeds_not_verified (now the caller's own Stack posts record), limit,
#   duplicate, in_other_list, one fetch, then the locked insert that re-checks all four under the per-Candidate
#   registration lock.
# The 409 message (C-SP-ERR-NOT-VERIFIED, server-owned, shared with the Hiring endpoint, OD-D7) is the built text
#   "Record the permitted-use verification for Google Alerts feeds before registering a feed." The Copywriter may
#   revise it only list-neutrally; the code "alert_feeds_not_verified" and
#   status 409 stay the assertion.

Feature: Stack posts Alert feed registration is gated by the caller's own record
  As a Candidate
  I want Eve to register my Stack posts Alert feeds only on my own record
  So that nobody else's choice turns my feeds on or off

  Background:
    Given EPIC-0008 has shipped

  # ── Happy path (AC 2.1) ─────────────────────────────────────

  @happy @ac-2.1
  Scenario Outline: A Candidate with her own Stack posts record registers a Stack posts Alert feed
    Given "<candidate>" has her own Stack posts record
    And "<candidate>" is signed in
    And SFEED_A answers with HTTP 200 and a valid Atom feed of 2 LinkedIn post entries
    When she registers SFEED_A in "Alert feeds" with the label "React posts"
    Then the Alert feed is stored for her and the EPIC-0005 success toast "Alert feed added." (C-SP-FEED-ADDED) is shown
    And the "Alert feeds" section lists "React posts" with "654321"
    And exactly one request was made to SFEED_A

    Examples:
      | candidate         |
      | ada@example.com   |
      | bola@example.com  |

  @happy @ac-2.1 @ac-2.3
  Scenario: An invited Candidate registers with her own record while the legacy shared record does not exist
    Given the legacy shared record does not exist
    And "bola@example.com" has her own Stack posts record
    And SFEED_A answers with a valid Atom feed
    When she registers SFEED_A as a Stack posts Alert feed
    Then her Alert feed SFEED_A is stored

  @happy @ac-2.1
  Scenario: Recording her own check unlocks registration without a reload
    Given "bola@example.com" has no Stack posts record of her own
    And she is on the Stack posts page with the registration form unavailable
    When she records her Stack posts check from "Record permitted use"
    Then the Alert feed registration form becomes available
    And focus moves to the Feed URL field

  # ── Sad path: no own record (AC 2.1, 2.3) ───────────────────

  @sad @ac-2.1
  Scenario: Registering without her own record is refused with 409 and nothing is fetched
    Given "bola@example.com" has no Stack posts record of her own
    When a client in her session sends a Stack posts Alert feed registration for SFEED_A with a valid CSRF token
    Then the response is 409 "alert_feeds_not_verified" with the message "Record the permitted-use verification for Google Alerts feeds before registering a feed."
    And no request was made to SFEED_A
    And no Alert feed and no Stack post is stored

  @sad @ac-2.1 @ac-7.2
  Scenario: Without her own record the registration form is unavailable and the section offers the record action
    Given "bola@example.com" has no Stack posts record of her own
    When she opens the Stack posts page
    Then the Alert feed registration form is unavailable
    And the "Alert feeds" section offers "Record permitted use"
    And it explains that Eve reads her Alert feeds only after she records that reading them is permitted (C-SP-VERIFY-MISSING-BODY)

  @sad @ac-2.1
  Scenario: A registration refused for no own record from a stale page shows the API message and re-reads the list
    Given "bola@example.com" has the Stack posts page open with a registration form from stale data
    And she has no Stack posts record of her own
    And she has typed SFEED_A into the Feed URL field
    When she activates "Add feed"
    Then the form shows "Record the permitted-use verification for Google Alerts feeds before registering a feed." (C-SP-ERR-API) and keeps SFEED_A
    And her Stack posts Alert feeds list is read again
    And the section then shows "You haven't recorded permitted use" and "Record permitted use" in place of the form

  @sad @ac-2.3 @ac-6.1
  Scenario Outline: No record other than her own enables her registration
    Given "bola@example.com" has no Stack posts record of her own
    And <other record>
    When a client in her session sends a Stack posts Alert feed registration for SFEED_A with a valid CSRF token
    Then the response is 409 "alert_feeds_not_verified"
    And no request was made to SFEED_A
    And no Alert feed is stored for her

    Examples:
      | other record                                                                 |
      | "ada@example.com" (the Operator) has her own Stack posts record              |
      | "chidi@example.com" has his own Stack posts record                           |
      | "bola@example.com" has her own Hiring record                                 |
      | the legacy shared record exists                                              |
      | the legacy shared record exists and every other Candidate has both records   |

  @sad @ac-2.3
  Scenario: The Operator is refused like anyone else when she has no Stack posts record of her own
    Given the legacy shared record does not exist
    And "ada@example.com" (the Operator) has no Stack posts record of her own
    When a client in her session sends a Stack posts Alert feed registration for SFEED_A with a valid CSRF token
    Then the response is 409 "alert_feeds_not_verified"
    And no request was made to SFEED_A

  # ── Refusal check order (AC 2.1) ────────────────────────────

  @validation @ac-2.1
  Scenario Outline: When several refusals apply, the own-record 409 comes before limit, duplicate and in_other_list
    Given <state>
    And "bola@example.com" is signed in
    When she registers <url> as a Stack posts Alert feed
    Then the registration is refused with <refusal>
    And no request was made to <url>
    And nothing is stored

    Examples:
      | state                                                                                                                                                  | url     | refusal                                                 |
      | she has no Stack posts record of her own and 10 Alert feeds stored by a fixture, one of them SFEED_A                                                    | SFEED_A | "409 alert_feeds_not_verified"                          |
      | she has no Stack posts record of her own, her own Hiring record and HFEED_A as a Hiring Alert feed                                                      | HFEED_A | "409 alert_feeds_not_verified"                          |
      | she has her own Stack posts record and 10 Alert feeds, and HFEED_A is one of her Hiring Alert feeds                                                     | HFEED_A | the EPIC-0005 limit refusal                             |
      | she has her own Stack posts record, SFEED_A is one of her 3 Alert feeds and also a fixture Hiring Alert feed                                             | SFEED_A | problem "duplicate" and the EPIC-0005 duplicate message |
      | she has her own Stack posts record and 3 Alert feeds, HFEED_A is one of her Hiring Alert feeds and HFEED_A would time out                                | HFEED_A | problem "in_other_list" and C-SP-FEED-ERR-OTHER-LIST    |

  @validation @ac-2.1
  Scenario: A registration with both a field error and no own record is refused for the field error first
    Given "bola@example.com" has no Stack posts record of her own
    When a client in her session sends a Stack posts Alert feed registration for "https://www.google.com/alerts/feeds/0123" with a valid CSRF token
    Then the registration is refused with the EPIC-0005 URL format error, not "409 alert_feeds_not_verified"
    And no outbound request is made

  @permission @ac-2.1
  Scenario Outline: Session and CSRF refusals come before the own-record refusal
    Given "bola@example.com" has no Stack posts record of her own
    When a client sends a Stack posts Alert feed registration for SFEED_A <condition>
    Then the request is refused with code <code>
    And no request was made to SFEED_A

    Examples:
      | condition                                  | code              |
      | with no session                            | "unauthenticated" |
      | in her session without a valid CSRF token  | "csrf_invalid"    |

  # ── Boundary: limit counts only her feeds (AC 2.1) ──────────

  @boundary @ac-2.1
  Scenario: An invited Candidate with her own record reaches the 10th feed and is refused the 11th
    Given "bola@example.com" has her own Stack posts record and 9 Alert feeds
    When she registers a 10th valid Alert feed and then an 11th
    Then she has 10 Alert feeds
    And the 11th is refused with the EPIC-0005 limit refusal and no request was made to its URL

  @boundary @ac-2.1 @ac-6.1
  Scenario: Another Candidate's 10 feeds do not count toward her limit
    Given "ada@example.com" and "bola@example.com" each have their own Stack posts record
    And "ada@example.com" has 10 Alert feeds
    And "bola@example.com" has none
    When "bola@example.com" registers a valid Alert feed
    Then her registration is accepted

  # ── Locked re-check (AC 2.2) ────────────────────────────────

  @concurrent @ac-2.2
  Scenario: A registration racing her first Stack posts save never stores a feed without her record
    Given "bola@example.com" has no Stack posts record of her own
    And SFEED_A answers with a valid Atom feed
    When a client in her session sends her first Stack posts permitted-use save and a registration for SFEED_A at the same moment
    Then either the registration is refused with "409 alert_feeds_not_verified" and no feed is stored, or her record exists and SFEED_A is stored
    And no Alert feed of hers exists without her own Stack posts record
    And when the registration is accepted, the fetch of SFEED_A happened after her record was stored

  @concurrent @ac-2.2
  Scenario: Over 20 simultaneous save-and-register pairs, a feed is never half-stored
    Given SFEED_A answers with a valid Atom feed
    When 20 fresh invited Candidates each send their first Stack posts permitted-use save and a registration for SFEED_A at the same moment
    Then for each Candidate the registration is either refused with 409 and nothing stored, or accepted with her record stored before the fetch
    And no round ends with a 500 or a deadlock error

  @concurrent @ac-2.2
  Scenario: Registrations of different Candidates never wait on each other
    Given "ada@example.com" and "bola@example.com" each have their own Stack posts record
    And a database session holds "ada@example.com"'s per-Candidate registration lock open for 5 seconds
    And SFEED_B answers with a valid Atom feed
    When "bola@example.com" registers SFEED_B as a Stack posts Alert feed during that hold
    Then her registration is accepted within 2 seconds
    And it is not refused with 503 "service_unavailable"

  @concurrent @ac-2.2
  Scenario: The registration no longer locks the legacy shared record
    Given the legacy shared record exists
    And a database session holds a row lock on the legacy shared record for 5 seconds
    And "bola@example.com" has her own Stack posts record
    And SFEED_A answers with a valid Atom feed
    When she registers SFEED_A as a Stack posts Alert feed during that hold
    Then her registration is accepted within 2 seconds

  @concurrent @ac-2.2
  Scenario: The cross-list race between Stack posts and Hiring registration stays closed
    Given "bola@example.com" has her own Stack posts record and her own Hiring record
    And HFEED_A answers with a valid Atom feed
    When the pair "register HFEED_A as a Stack posts Alert feed" and "register HFEED_A as a Hiring Alert feed" is sent at the same moment 50 times, removing whichever feed was stored between rounds
    Then every round ends with HFEED_A in exactly one list and the other request refused with problem "in_other_list"
    And no round ends with a 500 or a deadlock error
    And any round that waited more than 3 seconds for the registration lock answered 503 "service_unavailable" with Retry-After 5 and stored nothing

  @concurrent @ac-2.2
  Scenario: Two registrations competing for her 10th slot leave at most 10 Alert feeds
    Given "bola@example.com" has her own Stack posts record and 9 Alert feeds
    When she sends two registrations of different valid URLs at the same moment
    Then she has exactly 10 Alert feeds
    And the other registration is refused with the EPIC-0005 limit refusal

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-2.1
  Scenario: Double-submitting a registration with her own record stores one feed
    Given "bola@example.com" has her own Stack posts record
    And SFEED_A answers with a valid Atom feed
    When she activates "Add feed" twice in quick succession with SFEED_A
    Then exactly one Alert feed with SFEED_A is stored for her

  @duplicate @ac-2.1 @ac-6.1
  Scenario: The same feed URL registered by two Candidates on their own records is stored for each
    Given "ada@example.com" and "bola@example.com" each have their own Stack posts record
    And "ada@example.com" has registered SFEED_A
    And SFEED_A answers with a valid Atom feed
    When "bola@example.com" registers SFEED_A
    Then her Alert feed is stored
    And no message mentions that another Candidate uses that URL

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   21  (21 automated, 0 @manual) — 4 are Scenario Outlines
# Path coverage:     happy, sad, validation, boundary, permission, duplicate, concurrent
# Gaps:              None for AC 2.1-2.3.
# ─────────────────────────────────────────────────────────────────────
