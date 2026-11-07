# Source: EPIC-0011 prd.r1.md — R7 (AC-7.1 to AC-7.5, AC-7.2a), story 8, success metrics (0 changes, 0 broken URLs).
# r1: aligned to api-contract.md v1.28.0 (list-row fields only on GET /v1/applications; no Outcome delete; Operator-only blocked path) and copy-deck.md labels.
# Shared fixtures: see navigation.feature header. "bisi@example.com" is a non-Operator with a profile in use.
# Copy not fixed by the PRD is PENDING-COPY(<meaning>); QA asserts the copy-deck text.

Feature: Upgrade rules and compatibility for existing users
  As an existing user
  I want everything to keep working after the upgrade
  So that nothing is sent or held without my knowing

  @happy @AC-7.1
  Scenario: The upgrade changes no stored data
    Given a snapshot of Career Profiles, preferences, criteria, answers, sources, feeds, postings, Applications, Outcomes, spend and controls
    When the upgrade runs
    Then every one of those is identical to the snapshot
    And the only addition is the per-user Advanced flag [API-C2]

  @happy @AC-7.2 @API-C2
  Scenario: Advanced is on for the Operator at upgrade
    Given "tolu@example.com" has role operator
    When the upgrade runs
    Then his Advanced flag is true

  @happy @AC-7.2 @API-C2
  Scenario Outline: Advanced is off for every other account
    Given <account> exists before the upgrade
    When the upgrade runs
    Then the Advanced flag is false

    Examples:
      | account                               |
      | "bisi@example.com" (non-Operator)     |
      | an invited account with a profile and no automation |
      | an invited account with no profile    |

  @boundary @AC-7.2 @API-C2
  Scenario: No per-user detection logic exists
    Given a non-Operator whose data looks like automation
    When the upgrade runs
    Then the flag is still false

  @boundary @AC-7.2
  Scenario: A new account created after the upgrade has Advanced off
    When "new.invitee@example.com" signs in for the first time
    Then the flag is false

  @idempotent @AC-7.2 @API-C2
  Scenario: Running the upgrade twice does not change a flag a user already set
    Given "tolu@example.com" turned Advanced off after the upgrade
    When the upgrade runs again
    Then his flag is still false

  @happy @AC-7.2a
  Scenario: A non-Operator cannot use automation today
    Given "bisi@example.com"
    When she requests a submission or spend route
    Then the response is 409 "feature_not_yet_available"

  @happy @AC-7.2a @AC-3.7
  Scenario: A non-Operator with a future automation item still gets Needs you
    Given "bisi@example.com" has a Blocked Application and Advanced off
    When she opens Home
    Then "Needs you" shows with count 1

  @happy @AC-7.2a @AC-3.5
  Scenario: A non-Operator can turn Advanced on and is locked while automatic is on
    # r1: a non-Operator cannot turn automatic submission on (409 feature_not_yet_available), so "automatic is on"
    # is backend-seeded state for this scenario. The e2e flow that turns automatic on uses the Operator.
    Given "bisi@example.com" has turned Advanced on
    And automatic submission is on for her, set up directly in the database by the test
    When she opens Settings
    Then the switch is locked on

  @happy @AC-7.3
  Scenario: Existing accounts with Advanced off see the simpler note once
    Given "bisi@example.com" existed before the upgrade with Advanced off
    When she opens Home
    Then a note "Eve is simpler now" says automation moved to PENDING-COPY("Settings, Advanced")

  @happy @AC-7.3
  Scenario: The note can be dismissed and stays dismissed
    When "bisi@example.com" dismisses the note and reloads Home
    Then the note is not shown

  @boundary @AC-7.3
  Scenario Outline: The note does not show for these accounts
    Given <account>
    When the user opens Home
    Then no "Eve is simpler now" note is shown

    Examples:
      | account                                |
      | "tolu@example.com" with Advanced on    |
      | an account created after the upgrade   |

  @happy @AC-7.4
  Scenario: Automatic submission is unchanged after the upgrade
    Given "tolu@example.com" had automaticEnabled true, cap 5, a queue of 3, a pause and a 20 EUR ceiling
    When the upgrade runs
    Then all of those values are unchanged
    And the same submissions, queue order and emails occur

  @regression @AC-7.4
  Scenario Outline: The existing automation suites pass unchanged
    When the existing <suite> suite runs without edits
    Then it passes

    Examples:
      | suite                      |
      | submission                 |
      | Activation Gate            |
      | daily cap                  |
      | global pause               |
      | cost ceiling               |
      | Blocked handling           |
      | Uncertain handling         |
      | samples                    |
      | Override                   |

  @regression @AC-7.4
  Scenario: Automatic submission works with Advanced on and is not affected by Advanced off
    Given "tolu@example.com" has automaticEnabled true
    Then Advanced cannot be turned off
    And submissions continue exactly as before

  @happy @AC-7.5
  Scenario Outline: Every existing in-app route still resolves
    When "tolu@example.com" opens "<route>"
    Then the page loads or redirects to a page

    Examples:
      | route                   |
      | /dashboard              |
      | /postings               |
      | /applications           |
      | /documents              |
      | /stack-posts            |
      | /profile                |
      | /answers                |
      | /sources                |
      | /existing-applications  |
      | /settings               |
      | /privacy                |
      | /activation             |
      | /activation/abc123      |
      | /blocked                |
      | /uncertain              |

  @happy @AC-7.5
  Scenario Outline: Email links still work
    Given an email link to <target>
    When "tolu@example.com" opens it
    Then the page loads with its content

    Examples:
      | target                   |
      | the Blocked page         |
      | the Unsure sends page    |
      | an Application detail    |

  @sad @AC-7.5
  Scenario: An unknown route is still not found
    When "tolu@example.com" opens "/no-such-page"
    Then the not-found page is shown

  @permission @AC-7.5
  Scenario: An email link while signed out signs in then returns to the target
    Given no one is signed in
    When the visitor opens "/blocked"
    Then the visitor is sent to sign in and then returns to "/blocked"
