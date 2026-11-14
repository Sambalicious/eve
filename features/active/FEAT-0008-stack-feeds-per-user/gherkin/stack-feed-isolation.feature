# Source: EPIC-0008 prd.md — User story 7; Acceptance criteria 6.1-6.4, 8.2
# Terms, people and copy rule: see stack-feed-own-record.feature header.
# Asserted mostly by apps/api/test integration specs: the cross-Candidate isolation registry, the RLS coverage
#   test and apps/api/test/stack-posts-isolation.int-spec.ts (AC 6.4). The save route takes no id; its isolation
#   registry entry proves it writes only the caller's row (AC 6.3).

Feature: Each Candidate's Stack posts record is private Candidate data
  As a Candidate
  I want my Stack posts record kept private to me and separate from my Hiring Alert feeds record
  So that each list behaves as the page says

  Background:
    Given EPIC-0008 has shipped

  # ── Row-level security (AC 6.1) ─────────────────────────────

  @permission @ac-6.1
  Scenario: A Candidate-scoped database session sees only her own Stack posts record
    Given "ada@example.com", "bola@example.com" and "chidi@example.com" each have their own Stack posts record
    When a database session scoped to "bola@example.com" reads all Stack posts records
    Then it reads exactly one row, hers
    And counting Stack posts records in her scope returns 1

  @permission @ac-6.1
  Scenario: A database session with no Candidate scope reads no Stack posts record
    Given "ada@example.com" and "bola@example.com" each have their own Stack posts record
    When a database session with no Candidate scope reads Stack posts records as the runtime role
    Then it returns no rows

  @permission @ac-6.1
  Scenario Outline: A write in her scope that names another Candidate is refused
    Given "ada@example.com" has her own Stack posts record with the basis "Ada's basis"
    When a database session scoped to "bola@example.com" tries to <write> "ada@example.com"'s Stack posts record
    Then the write changes no row
    And "ada@example.com"'s record still has the basis "Ada's basis"

    Examples:
      | write                                       |
      | insert a row with the Candidate id of       |
      | update the basis of                         |
      | delete                                      |
      | change the Candidate id to hers on          |

  @permission @ac-6.1
  Scenario: The table owner role is not used at runtime to bypass the policy
    Given the EPIC-0008 migration has run
    When the runtime role's attributes are read
    Then it does not own the per-Candidate Stack posts verification table and does not bypass row-level security

  # ── Save writes only the caller's row (AC 6.3) ──────────────

  @permission @ac-6.3
  Scenario: The save takes no id and writes only the caller's row
    Given "ada@example.com" recorded her own Stack posts record dated 2026-10-01 with the basis "Ada's basis"
    And "bola@example.com" has no Stack posts record of her own
    When "bola@example.com" saves her Stack posts record dated 2026-10-21 with the basis "Bola's basis"
    Then "bola@example.com" has her own record dated 2026-10-21
    And "ada@example.com"'s record is still dated 2026-10-01 with the basis "Ada's basis" and the same update time
    And "ada@example.com"'s Stack posts registration gate and scheduled read are unchanged

  @permission @ac-6.3
  Scenario Outline: An attempt to aim the save at another Candidate is refused and changes nothing
    Given "ada@example.com" recorded her own Stack posts record with the basis "Ada's basis"
    And "bola@example.com" is signed in
    When a client in her session sends a Stack posts permitted-use save with a valid CSRF token <aim>
    Then the response is <response>
    And "ada@example.com"'s record still has the basis "Ada's basis"

    Examples:
      | aim                                                                           | response                                              |
      | and the body key "candidateId" set to ada's Candidate id                      | 400 "bad_request" and no record is saved for anyone   |
      | and the query parameter "candidateId" set to ada's Candidate id               | 200 with her own record only                          |
      | and the header "X-Candidate-Id" set to ada's Candidate id                     | 200 with her own record only                          |

  @permission @ac-6.1
  Scenario: The Alert feeds list never shows or counts another Candidate's record
    Given "ada@example.com" has her own Stack posts record and "bola@example.com" has none
    When "bola@example.com" requests her Stack posts Alert feeds list
    Then its verification is null
    And no part of the response reveals that another Candidate has a record

  # ── Separate from the Hiring record (AC 6.2) ────────────────

  @permission @ac-6.2
  Scenario: The Stack posts and Hiring records are stored separately per Candidate
    Given "bola@example.com" has her own Stack posts record with the basis "Stack basis" and her own Hiring record with the basis "Hiring basis"
    When her Stack posts Alert feeds list and her Hiring Alert feeds list are read
    Then the Stack posts list's verification has the basis "Stack basis"
    And the Hiring list's verification has the basis "Hiring basis"

  @permission @ac-6.2
  Scenario: A save of either record reads nothing from the other
    Given "bola@example.com" has her own Hiring record
    And database statements are recorded
    When she saves her own Stack posts record
    Then no recorded statement of that save reads or writes the Hiring permitted-use table

  # ── Candidate-data lists (AC 6.3) ───────────────────────────

  @permission @ac-6.3
  Scenario: The RLS coverage test lists the per-Candidate Stack posts verification table
    Given the EPIC-0008 migration has run
    When the RLS coverage test enumerates every table with a candidate_id column
    Then the per-Candidate Stack posts verification table is included and passes the forced-RLS check

  @permission @ac-6.3
  Scenario: The cross-Candidate isolation suite includes the Stack posts save and list
    Given the cross-Candidate isolation registry
    When it is enumerated
    Then it has an entry for the Stack posts permitted-use save and one for the Stack posts Alert feeds list
    And the save entry asserts that another Candidate's row and gate are unchanged after the call

  @permission @ac-6.3
  Scenario: EPIC-0002 Candidate deletion removes her Stack posts record with her other data
    Given "bola@example.com" has her own Stack posts record, 2 Alert feeds and 5 Stack posts
    When EPIC-0002 Candidate deletion completes for "bola@example.com"
    Then she has no Stack posts record, no Alert feed and no Stack post
    And "ada@example.com"'s Stack posts record, Alert feeds and Stack posts are unchanged

  # ── Two-Candidate isolation (AC 6.4) ────────────────────────

  @permission @ac-6.4
  Scenario: A records and B is still refused and not read on A's record
    Given neither "ada@example.com" nor "bola@example.com" has a Stack posts record of her own
    And "bola@example.com" has the Alert feed SFEED_B stored by a fixture
    When "ada@example.com" records her own Stack posts check
    And "bola@example.com" sends a Stack posts Alert feed registration for SFEED_C
    And the 08:00 WAT run completes
    Then the registration is refused with "409 alert_feeds_not_verified"
    And no request is made to SFEED_B or SFEED_C
    And "bola@example.com"'s Stack posts read run is recorded as skipped_unverified

  @permission @ac-6.4
  Scenario: B records and both are read in the same scheduled run, each into her own Stack posts
    Given "ada@example.com" has her own Stack posts record and the Alert feed SFEED_A
    And "bola@example.com" has no Stack posts record of her own and the Alert feed SFEED_B stored by a fixture
    When "bola@example.com" records her own Stack posts check
    And the 14:00 WAT run completes
    Then SFEED_A and SFEED_B each received exactly 1 request in that run
    And SFEED_A's entries are stored only as "ada@example.com"'s Stack posts
    And SFEED_B's entries are stored only as "bola@example.com"'s Stack posts

  @permission @ac-6.1 @ac-6.4
  Scenario: A Candidate never sees another Candidate's Stack posts or Alert feeds
    Given "ada@example.com" and "bola@example.com" each have their own Stack posts record
    And "ada@example.com" has the Alert feed "Ada React" and 4 Stack posts
    And "bola@example.com" has the Alert feed "Bola Go" and 1 Stack post
    When "bola@example.com" opens the Stack posts page
    Then the "Alert feeds" section lists only "Bola Go"
    And the "Posts" section lists only her 1 Stack post

  # ── Tests rewritten, not dropped (AC 8.2) ───────────────────

  @happy @ac-8.2
  Scenario: Tests that asserted the Operator-only save or the shared row now assert the per-Candidate rule
    Given the EPIC-0008 candidate test suites
    When they are run
    Then no test expects an invited Candidate's Stack posts permitted-use save to answer 404 "not_found"
    And no test expects the shared row to gate Stack posts registration, reads or summary parts
    And the races spec for the first verification against a registration still runs, now per Candidate
    And the EPIC-0008 test plan lists every rewritten test

  @happy @ac-8.2
  Scenario: Every EPIC-0005 and EPIC-0007 test that does not depend on the shared row or the Operator-only save passes unchanged
    Given the EPIC-0008 candidate
    When the EPIC-0005 and EPIC-0007 API, web and end-to-end suites run
    Then every test not listed as rewritten in the EPIC-0008 test plan passes without edits

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   17  (17 automated, 0 @manual) — 2 are Scenario Outlines
# Path coverage:     happy, permission
# Gaps:              None for AC 6.1-6.4 and 8.2.
# ─────────────────────────────────────────────────────────────────────
