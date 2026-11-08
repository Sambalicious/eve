# Source: EPIC-0011 prd.r1.md — R6 (AC-6.1 to AC-6.8), OQ-2, OQ-8, [API-C1], [API-C3], story 6.
# r1: aligned to api-contract.md v1.28.0 (list-row fields only on GET /v1/applications; no Outcome delete; Operator-only blocked path) and copy-deck.md labels.
# Shared fixtures: see navigation.feature header. "bisi@example.com" is a non-Operator with a profile in use.
# Copy not fixed by the PRD is PENDING-COPY(<meaning>); QA asserts the copy-deck text.

Feature: Applications board
  As a user
  I want a board with Draft, Applied, Interview, Offer and Closed
  So that I can track my applications by moving them along

  Background:
    Given "bisi@example.com" is signed in with Advanced off

  # ── Columns ─────────────────────────────────────────────────

  @happy @AC-6.1
  Scenario: The board shows five columns
    When she opens Applications
    Then the columns are "Draft", "Applied", "Interview", "Offer", "Closed" in that order

  @happy @AC-6.1
  Scenario: The List view keeps the table and the delete-records toolbar
    When she switches to the "List" view
    Then the current table is shown with its delete-records toolbar

  @happy @AC-6.1
  Scenario Outline: Sending and Needs you columns show only when they hold items and Advanced is on
    Given "tolu@example.com" with Advanced <advanced> has <items> in <column>
    When he opens Applications
    Then the column "<column>" is <visibility>

    Examples:
      | advanced | items | column    | visibility |
      | on       | 1     | Sending   | shown      |
      | on       | 0     | Sending   | not shown  |
      | on       | 1     | Needs you | shown      |
      | on       | 0     | Needs you | not shown  |
      | off      | 1     | Sending   | not shown  |

  @happy @AC-6.1 @AC-3.7
  Scenario: Needs you column shows with Advanced off when the safety rule applies
    Given she has 1 Blocked Application
    When she opens Applications
    Then a "Needs you" column holds it

  @empty @AC-6.1
  Scenario: An empty board says what will appear
    Given she has no applications
    When she opens Applications
    Then each empty column or one empty state says PENDING-COPY(what will appear) and gives one action to fill it

  @happy @AC-6.2
  Scenario Outline: Placement derives from existing data
    Given an Application with <data>
    When she opens Applications
    Then the card is in "<column>"

    Examples:
      | data                                                          | column    |
      | ApplicationState prepared, no submission                      | Draft     |
      | submissionState manual                                        | Applied   |
      | Outcome confirmation                                          | Applied   |
      | Outcome interview_invitation                                  | Interview |
      | Outcome offer                                                 | Offer     |
      | Outcome rejection                                             | Closed    |
      | submissionState declined                                      | Closed    |
      | submissionState not_submitted                                 | Closed    |
      | Outcome confirmation then interview_invitation                | Interview |
      | Outcome interview_invitation then offer                       | Offer     |
      | Outcome offer then rejection                                  | Closed    |
      | submissionState confirmed and Outcome rejection               | Closed    |

  # ── Moves ───────────────────────────────────────────────────

  @happy @AC-6.3 @API-C3
  Scenario: I applied moves a Draft to Applied after a confirm
    Given a Draft card
    When she chooses "I applied"
    Then a confirm dialog says the move can't be undone
    When she confirms
    Then POST /v1/applications/:id/manual-complete is sent
    And the card is in "Applied"

  @sad @AC-6.3
  Scenario: Cancelling the confirm changes nothing
    Given a Draft card
    When she chooses "I applied" and cancels
    Then no request is sent
    And the card is still in "Draft"

  @happy @AC-6.3 @API-C3
  Scenario: manual-complete accepts a prepared Draft with no submission state, for any signed-in user
    Given an Application with no submission state, no sample state and its details kept
    When "bisi@example.com" (a non-Operator) requests manual-complete
    Then the response is 200 with state "manual" and kind null
    And the Application becomes a Manual Application with manual_completed_at set
    And it does not count toward the daily cap

  @sad @AC-6.3 @API-C3
  Scenario Outline: manual-complete on a Draft that cannot be completed is refused
    Given a Draft Application that is <case>
    When manual-complete is requested
    Then the response is 409 "application_state_conflict"
    And nothing changes

    Examples:
      | case                                                    |
      | a minimal record (details deleted)                      |
      | a sample awaiting review                                |
      | a sample approved and waiting to be sent                |
      | a sample that was rejected                              |

  @happy @AC-6.3 @API-C3
  Scenario: manual-complete on a blocked Application still works as before for the Operator
    Given "tolu@example.com" has a blocked Application
    When he requests manual-complete
    Then the existing behaviour is unchanged
    And the response is 200

  @permission @AC-6.3 @API-C3
  Scenario: A non-Operator cannot manually complete a blocked Application
    Given "bisi@example.com" has a blocked Application, set up directly in the database by the test
    When she requests manual-complete
    Then the response is 409 "feature_not_yet_available" with feature "submission"
    And nothing changes

  @sad @AC-6.3 @API-C3
  Scenario Outline: manual-complete on a queued or in-flight Application is refused
    Given an Application in submission state <state>
    When manual-complete is requested
    Then the response is 409 "application_state_conflict"
    And nothing changes

    Examples:
      | state          |
      | queued         |
      | submit_claimed |
      | submitting     |

  @sad @AC-6.3 @API-C3
  Scenario: manual-complete twice is idempotent without a double record
    Given a Draft Application already completed manually
    When manual-complete is requested again
    Then the response is 200 with the same manualCompletedAt
    And no second Manual Application record is created

  @permission @AC-6.3 @API-C3
  Scenario: Another user's Application cannot be completed
    Given an Application owned by "tolu@example.com"
    When "bisi@example.com" requests manual-complete for it
    Then the response is 404 "not_found"
    And nothing changes

  @happy @AC-6.4 @API-C1
  Scenario Outline: Applied moves to Interview, Offer or Closed by recording an Outcome
    Given an Applied card
    When she moves it to "<column>"
    Then the Outcome endpoint records type "<type>"
    And the card is in "<column>"

    Examples:
      | column    | type                  |
      | Interview | interview_invitation  |
      | Offer     | offer                 |
      | Closed    | rejection             |

  @happy @API-C1 @AC-6.4
  Scenario: The Outcome endpoints accept offer
    When an Outcome of type "offer" is recorded with POST /v1/applications/:id/outcomes
    Then the response is 201 with type "offer"
    And editing an Outcome to "offer" with PATCH /v1/outcomes/:id returns 200
    And the Outcomes list and the Application list row read it back as "offer"

  @validation @API-C1 @AC-6.4
  Scenario: An unknown Outcome type is still rejected
    When an Outcome of type "promotion" is recorded
    Then the response is 400

  @happy @AC-6.5
  Scenario: Moving back edits the Outcome that placed the card
    # r1: no Outcome delete endpoint exists (contract v1.28.0). A backward move edits the placing Outcome.
    Given a card in "Interview" placed by an Outcome
    When she moves it back to "Applied"
    Then the placing Outcome is edited with PATCH /v1/outcomes/:id to the type "confirmation"
    And no Outcome is deleted
    And the card is in "Applied"

  @happy @AC-6.4 @API-C1
  Scenario Outline: Closed from Interview or Offer records a rejection Outcome
    # r1: owner decision, overnight-decisions.md
    Given a card in "<from>"
    When she moves it to "Closed"
    Then the Outcome endpoint records type "rejection"
    And the card is in "Closed"

    Examples:
      | from      |
      | Interview |
      | Offer     |

  @happy @AC-6.2 @API-C4
  Scenario: Only the Application list carries the board fields
    When the Application list is read with GET /v1/applications
    Then each row carries submissionState, submissionKind, sampleState, latestOutcome and requestForAction
    And GET /v1/applications/:id and POST /v1/applications keep their v1.27.0 shapes without those fields

  @happy @AC-6.5
  Scenario: Offer back to Interview edits the Outcome
    Given a card in "Offer"
    When she moves it back to "Interview"
    Then the placing Outcome is edited with PATCH /v1/outcomes/:id to the type "interview_invitation"
    And the newest Outcome is interview_invitation

  @sad @AC-6.5
  Scenario: A card cannot move back from Applied to Draft
    Given a card in "Applied"
    When she opens the "Move to…" menu
    Then "Draft" is not offered
    And one line explains that the submission record can't be undone

  @happy @AC-6.6
  Scenario: Cards move with a keyboard-accessible menu
    Given a card has keyboard focus
    When she opens "Move to…" with the keyboard and picks "Interview"
    Then the card moves without drag

  @happy @AC-6.6
  Scenario: Drag is optional
    Then every move available by drag is available through "Move to…"

  @happy @AC-6.7
  Scenario Outline: Automatic Applications cannot be moved into or out of Sending or Needs you by hand
    Given "tolu@example.com" with Advanced on and an automatic Application in <column>
    When he opens its "Move to…" menu
    Then "Sending" and "Needs you" are not offered as targets
    And no move out of <column> is offered

    Examples:
      | column    |
      | Sending   |
      | Needs you |

  @happy @AC-6.7
  Scenario: Actions for automatic Applications stay on Blocked and Uncertain pages
    Given an automatic Application in "Needs you"
    Then the card links to "/blocked" or "/uncertain" for its actions

  @happy @AC-6.8 @OQ-8
  Scenario: Each card links to the Application detail, which links to its documents
    When she follows a card
    Then the Application detail opens
    And it links to the Application's tailored documents

  @happy @AC-6.8
  Scenario: Documents route keeps resolving
    When she opens "/documents"
    Then the page loads

  @sad @AC-6.3
  Scenario: A failed move rolls back the card
    Given a Draft card
    When she confirms "I applied" and the request fails
    Then the card is back in "Draft"
    And an error says PENDING-COPY(could not move)

  @concurrent @AC-6.2
  Scenario: A card changed elsewhere refreshes before moving
    Given a card she sees in "Applied" was moved to "Closed" on another device
    When she moves it to "Interview"
    Then the board reloads to the newest state before applying or refuses with a conflict message

  @permission @AC-6.1
  Scenario: Signed-out visitor is sent to sign in
    Given no one is signed in
    When the visitor opens "/applications"
    Then the visitor is sent to sign in
