# Source: EPIC-0008 prd.md — User story 5; Acceptance criteria 4.1-4.2, 6.1, 6.2
# Terms, people and copy rule: see stack-feed-own-record.feature header.
# The daily summary's "Stack posts" section (EPIC-0005 AC 8) holds, in order: its search links, the EPIC-0007
#   "Hiring search links" part, the Stack posts new-posts part (C-SP-EMAIL-NEW-TITLE / C-SP-EMAIL-NONE-NEW), the
#   failing Alert feeds part (C-SP-EMAIL-FAIL-TITLE), the EPIC-0007 "Hiring posts" part and its failing Hiring
#   Alert feeds. "The Stack posts parts" means the new-posts part, the failing Alert feeds part and the plain-text
#   "{n} new Stack posts" count (C-SP-EMAIL-SUMMARY-COUNT).
# Who receives a summary is unchanged (PRD non-goal; the job still runs in the Operator's scope). Scenarios that
#   render "bola@example.com"'s summary render it directly for that Candidate, as EPIC-0007 daily-summary-hiring
#   does ("EPIC-0002 slice F sends the summary to ..."), to prove the gate is per Candidate.
# "New" uses the EPIC-0005 AC 8.2 boundary, unchanged.

Feature: The Stack posts parts of a daily summary follow the summary Candidate's own record
  As a Candidate
  I want the Stack posts parts of my daily summary to follow my own record
  So that the email matches my dashboard

  Background:
    Given EPIC-0008 has shipped
    And "ada@example.com" targets Frontend and has frameworks "React"

  # ── Happy path (AC 4.1) ─────────────────────────────────────

  @happy @ac-4.1
  Scenario: With her own Stack posts record the summary shows her new posts and failing feeds
    Given "ada@example.com" has her own Stack posts record
    And she has 3 Stack posts first seen in the summary window and the failing Alert feed "React posts" ending "654321" with reason "Timed out"
    When her daily summary is rendered
    Then the "Stack posts" section shows "New Stack posts: 3" (C-SP-EMAIL-NEW-TITLE) and lists her 3 posts
    And it shows "Failing Alert feeds" (C-SP-EMAIL-FAIL-TITLE) with the line "React posts (654321): Timed out" (C-SP-EMAIL-FAIL-LINE)
    And the plain-text summary line shows "3 new Stack posts"

  @happy @ac-4.1
  Scenario: With her own Stack posts record and no new posts the part says so
    Given "ada@example.com" has her own Stack posts record and no Stack posts first seen in the summary window
    When her daily summary is rendered
    Then the "Stack posts" section shows "No new Stack posts." (C-SP-EMAIL-NONE-NEW)
    And the plain-text summary line shows "0 new Stack posts"

  @happy @ac-4.1
  Scenario: An invited Candidate's summary shows her Stack posts parts on her own record
    Given the legacy shared record does not exist
    And "bola@example.com" has her own Stack posts record and 2 Stack posts first seen in the summary window
    And EPIC-0002 slice F sends the summary to "bola@example.com"
    When her daily summary is rendered
    Then the "Stack posts" section shows "New Stack posts: 2" and lists her 2 posts

  # ── Sad path: no own record (AC 4.1, 4.2) ───────────────────

  @sad @ac-4.1 @ac-4.2
  Scenario Outline: Without her own Stack posts record the Stack posts parts are left out, whatever other records exist
    Given "ada@example.com" has no Stack posts record of her own
    And <other records>
    And she has 2 Stack posts first seen in the summary window and a failing Alert feed, all stored by fixtures
    When her daily summary is rendered
    Then the "Stack posts" section shows its search links
    And it shows no new-posts part, no "No new Stack posts." line and no failing Alert feeds part
    And the plain-text summary line has no Stack posts count

    Examples:
      | other records                                                      |
      | no other record exists                                             |
      | the legacy shared record exists                                    |
      | "bola@example.com" has her own Stack posts record                  |
      | "ada@example.com" has her own Hiring record                        |

  @sad @ac-4.2
  Scenario: The summary reads no shared verification row
    Given the legacy shared record exists
    And "ada@example.com" has her own Stack posts record
    And database statements are recorded while the summary renders
    When her daily summary is rendered
    Then no statement reads the legacy shared record
    And the Stack posts parts are shown

  @sad @ac-4.2
  Scenario: The summary renders when the legacy shared record is unreadable
    Given the runtime database role cannot read the legacy shared record
    And "ada@example.com" has her own Stack posts record and 1 new Stack post
    When her daily summary is rendered
    Then the summary is sent with "New Stack posts: 1"

  # ── Search links always built (AC 4.1) ──────────────────────

  @happy @ac-4.1
  Scenario Outline: The search links are built whatever the records say
    Given "ada@example.com" <stack record> and <hiring record>
    When her daily summary is rendered
    Then the "Stack posts" section starts with its EPIC-0005 search links
    And the "Hiring search links" part follows them

    Examples:
      | stack record                          | hiring record                |
      | has her own Stack posts record        | has her own Hiring record    |
      | has her own Stack posts record        | has no Hiring record         |
      | has no Stack posts record             | has her own Hiring record    |
      | has no Stack posts record             | has no Hiring record         |

  # ── Two records, two parts (AC 4.1, 6.2) ────────────────────

  @happy @ac-4.1 @ac-6.2
  Scenario Outline: The Stack posts parts follow only her Stack posts record and the Hiring posts part only her Hiring record
    Given "ada@example.com" <stack record> and <hiring record>
    And she has 2 new Stack posts and 3 new Hiring posts
    When her daily summary is rendered
    Then the Stack posts parts are <stack parts>
    And the "Hiring posts" part is <hiring part>
    And the plain-text summary line shows <counts>

    Examples:
      | stack record                     | hiring record              | stack parts | hiring part | counts                                              |
      | has her own Stack posts record   | has her own Hiring record  | shown       | shown       | "2 new Stack posts" and "3 new Hiring posts"        |
      | has her own Stack posts record   | has no Hiring record       | shown       | left out    | "2 new Stack posts" and no Hiring posts count       |
      | has no Stack posts record        | has her own Hiring record  | left out    | shown       | "3 new Hiring posts" and no Stack posts count       |
      | has no Stack posts record        | has no Hiring record       | left out    | left out    | neither count                                       |

  @happy @ac-4.1 @r1
  Scenario: With her own Stack posts record the Stack posts parts are byte-identical to EPIC-0005's verified output
    Given a recorded EPIC-0005 summary for "ada@example.com" on fixed inputs rendered with the shared record present
    And she has her own Stack posts record and no legacy shared record exists
    When her summary is rendered for the same inputs
    Then the summary's Stack posts data has the field "verified" set to true, under that name
    And the Stack posts parts equal the recorded summary's Stack posts parts

  @happy @ac-4.1 @r1
  Scenario: Without her own Stack posts record the summary is byte-identical to EPIC-0005's unverified output
    Given a recorded EPIC-0005 summary for "ada@example.com" on fixed inputs rendered with no shared record
    And she has no Stack posts record of her own and the legacy shared record exists
    When her summary is rendered for the same inputs
    Then the summary's Stack posts data has the field "verified" set to false, under that name
    And the Stack posts section equals the recorded summary's Stack posts section

  # ── Tenancy (AC 6.1) ────────────────────────────────────────

  @permission @ac-4.1 @ac-6.1
  Scenario: Another Candidate's Stack posts record does not add Stack posts parts to her summary
    Given "ada@example.com" has her own Stack posts record
    And "bola@example.com" has no Stack posts record of her own and 1 Stack post first seen in the summary window, stored by a fixture
    And EPIC-0002 slice F sends the summary to "bola@example.com"
    When "bola@example.com"'s daily summary is rendered
    Then it has no Stack posts new-posts part and no Stack posts count

  @permission @ac-4.1 @ac-6.1
  Scenario: Her missing record does not remove the Stack posts parts from another Candidate's summary
    Given "ada@example.com" has her own Stack posts record and 3 new Stack posts
    And "bola@example.com" has no Stack posts record of her own
    When "ada@example.com"'s daily summary is rendered
    Then it shows "New Stack posts: 3"

  @permission @ac-6.1
  Scenario: Each Candidate's summary lists only her own Stack posts and failing feeds
    Given "ada@example.com" and "bola@example.com" each have their own Stack posts record
    And EPIC-0002 slice F sends the summary to "bola@example.com"
    And "ada@example.com" has the new Stack post POST_A and the failing Alert feed "Ada React"
    And "bola@example.com" has the new Stack post POST_B
    When "bola@example.com"'s daily summary is rendered
    Then it lists POST_B only
    And it does not mention "Ada React"

  @permission @ac-1.6
  Scenario: No summary contains a permitted-use basis
    Given "ada@example.com" has her own Stack posts record with the basis "Summary-marker-1a9d"
    When her daily summary is rendered
    Then neither its HTML nor its plain-text part contains "Summary-marker-1a9d"

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-4.1
  Scenario: A record saved just before the summary is built gates that summary
    Given "ada@example.com" has no Stack posts record of her own and 1 Stack post first seen in the summary window
    When she records her Stack posts check at 20:59 WAT
    And her 21:00 WAT daily summary is rendered
    Then it shows "New Stack posts: 1"

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-4.1
  Scenario: A Stack post stored by her own read while her summary renders appears in exactly one summary
    Given "ada@example.com" has her own Stack posts record
    When the 20:00 WAT run stores a Stack post for her while her daily summary is rendering
    Then that Stack post is listed in exactly one sent summary

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   16  (16 automated, 0 @manual) — 3 are Scenario Outlines
# Path coverage:     happy, sad, boundary, permission, concurrent
# Gaps:              None for AC 4.1-4.2. Recipients are unchanged (non-goal); invitee summaries are rendered
#                    directly for the test, as in EPIC-0007.
# ─────────────────────────────────────────────────────────────────────
