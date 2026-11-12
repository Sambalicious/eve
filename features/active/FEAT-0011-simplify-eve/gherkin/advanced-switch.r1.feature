# Source: EPIC-0011 prd.r1.md — R3 (AC-3.1 to AC-3.9, AC-3.2a), [API-C2], OQ-3, OQ-6, OQ-7.
# r1: aligned to api-contract.md v1.28.0 (list-row fields only on GET /v1/applications; no Outcome delete; Operator-only blocked path) and copy-deck.md labels.
# Nav-specific scenarios (six items, group, Needs you in the nav, first paint) live in navigation.feature.
# Shared fixtures: see navigation.feature header ("tolu@example.com" Operator; "bisi@example.com" invited non-Operator with a profile in use;
#   "new.invitee@example.com" invited non-Operator with no profile; Advanced = per-user flag [API-C2]).
# Copy not fixed by the PRD is PENDING-COPY(<meaning>); QA asserts the copy-deck text.

Feature: Advanced: automatic applying switch
  As a user
  I want automatic applying behind one switch
  So that I never meet caps, gates and pauses unless I want them

  Background:
    Given the global pause is off

  @happy @AC-3.1
  Scenario: Settings has the Advanced section with one switch and a two-sentence explanation
    Given "bisi@example.com" is signed in
    When she opens Settings
    Then a section "Advanced: automatic applying" shows one switch
    And the explanation is exactly two sentences PENDING-COPY(plain explanation)

  @happy @AC-3.1
  Scenario: The switch is off for a newly created account
    Given "new.invitee@example.com" is a newly created account
    When the user opens Settings
    Then the switch is off

  @happy @AC-3.2
  Scenario Outline: With the switch off these controls leave nav, Home and Settings
    Given "bisi@example.com" with Advanced off
    When she opens Home, the nav and Settings
    Then <control> is not shown anywhere

    Examples:
      | control                    |
      | Check first sends          |
      | Blocked Applications       |
      | Unsure sends               |
      | Form answers               |
      | Today's cap                |
      | the Monthly cost section   |
      | the global pause control   |
      | the automatic on/off control |
      | the sample controls        |

  @happy @AC-3.3
  Scenario Outline: Discovery is never hidden
    Given "bisi@example.com" with Advanced off
    When she opens Find jobs
    Then <area> is reachable

    Examples:
      | area                 |
      | search links         |
      | Hiring posts         |
      | Set up alerts        |
      | Alert feeds          |

  @happy @AC-3.4
  Scenario: Turning on shows everything hidden
    Given "tolu@example.com" with Advanced off
    When he turns Advanced on
    Then the Automatic applying nav group, the Home automation cards, the setup checklist, Today's cap, the Monthly cost section, the pause control, the automatic on/off control and sample controls are shown

  @happy @AC-3.4
  Scenario: Turning off hides them again
    Given "tolu@example.com" with Advanced on and automatic submission off
    When he turns Advanced off
    Then those items are hidden again

  @happy @AC-3.4
  Scenario: The switch changes nothing but visibility
    Given "tolu@example.com" has automaticEnabled false, gate passed, cap 5, a pause, a 20 EUR ceiling, 2 queued items
    When he turns Advanced on and then off
    Then automaticEnabled, the gate, the cap, the pause, the ceiling, the queue and every Application are unchanged

  @happy @AC-3.5
  Scenario: While automatic submission is on the switch is locked on
    Given "tolu@example.com" has automaticEnabled true and Advanced on
    When he opens Settings
    Then the switch is shown on and disabled
    And a note says PENDING-COPY(turn off automatic submission first) with a link to that control

  @happy @AC-3.5
  Scenario: Once automatic submission is off the switch unlocks
    Given "tolu@example.com" turns automatic submission off
    When he opens Settings
    Then the switch is enabled
    And he can turn it off

  @sad @AC-3.5
  Scenario: A user whose automatic submission is on stays locked
    # r1: a non-Operator cannot turn automatic submission on (PUT /v1/submission/automatic returns 409
    # feature_not_yet_available). The state is backend-seeded; the e2e flow that turns it on uses the Operator.
    Given "bisi@example.com" has Advanced on and automatic submission on, set up directly in the database by the test
    When she opens Settings
    Then the switch is locked on

  @happy @AC-3.5
  Scenario: The Operator who turns Advanced on then enables automatic submission stays locked
    Given "tolu@example.com" turns Advanced on and enables automatic submission
    Then the switch is locked on

  @sad @AC-3.9 @API-C2
  Scenario: The server refuses to turn the flag off while automatic submission is on
    Given "tolu@example.com" has automaticEnabled true
    When a request sets the Advanced flag to false
    Then the response is 409 "advanced_locked"
    And the flag is still true

  @happy @AC-3.9 @API-C2
  Scenario: The server accepts turning the flag off when automatic submission is off
    Given "tolu@example.com" has automaticEnabled false
    When a request sets the Advanced flag to false
    Then the response is 200 and the flag is false

  @boundary @AC-3.9 @API-C2
  Scenario: Setting true while automatic submission is on is idempotent
    Given "tolu@example.com" has automaticEnabled true and the flag true
    When a request sets the flag to true
    Then the response is 200 and the flag is true

  @happy @AC-3.6
  Scenario Outline: A hidden route still loads with a note and a Turn on Advanced action
    Given "bisi@example.com" with Advanced off
    When she opens "<route>" directly
    Then the page loads
    And a line says "This is part of Advanced: automatic applying."
    And a "Turn on Advanced" action is shown

    Examples:
      | route            |
      | /activation      |
      | /activation/abc123 |
      | /blocked         |
      | /uncertain       |
      | /answers         |

  @happy @AC-3.6
  Scenario: Turn on Advanced from a hidden route reveals the page for the Operator
    Given "tolu@example.com" with Advanced off opens "/blocked" from an email link
    When he chooses "Turn on Advanced"
    Then Advanced is on
    And the Blocked page content is shown

  @happy @AC-3.6
  Scenario: Turn on Advanced from a hidden route shows one not-available note to a non-Operator
    Given "bisi@example.com" with Advanced off opens "/blocked" from an email link
    When she chooses "Turn on Advanced"
    Then Advanced is on
    And the note "Automatic applying isn't available on your account yet." is shown
    And no load error is shown

  @happy @AC-3.6 @AC-7.5
  Scenario: An email link to a Blocked item works with Advanced off
    Given "tolu@example.com" with Advanced off has a Blocked Application
    When he follows the email link to "/blocked"
    Then the Blocked page loads and its items are visible

  @happy @AC-3.8 @API-C2
  Scenario: The flag is stored per user on the server and applies on every device
    Given "tolu@example.com" turns Advanced on from device A
    When he signs in on device B
    Then Advanced is on

  @permission @AC-3.8 @API-C2
  Scenario: Only the session Candidate reads or writes the flag
    Given "bisi@example.com" is signed in
    When she sends a PUT /v1/me/advanced whose body also carries another user's candidate id
    Then the response is 400 "bad_request" and nothing is written
    And "tolu@example.com" is unchanged
    And a valid request from her reads or writes only her own flag

  @permission @AC-3.8 @API-C2
  Scenario: A signed-out request for the flag is refused
    When an unauthenticated request reads the Advanced flag
    Then the response is 401

  @sad @AC-3.8
  Scenario: Failure to save the switch shows an error and keeps the old state
    Given "tolu@example.com" with Advanced off
    When he turns Advanced on and the write fails
    Then the switch returns to off
    And an error says PENDING-COPY(could not save)

  @permission @AC-3.7
  Scenario Outline: Needs you still appears with the switch off
    Given "bisi@example.com" with Advanced off and an Application that is <kind>
    When she opens Home
    Then Home shows "Needs you" with a count of 1
    And it links to the existing page

    Examples:
      | kind                          |
      | Blocked                       |
      | Uncertain                     |
      | held for same-company review  |
      | a sample awaiting review      |

  @regression @AC-7.4
  Scenario: Automatic submission with Advanced on behaves as before
    Given "tolu@example.com" with Advanced on, automaticEnabled true, gate passed, cap 5
    When the scheduler runs
    Then the queue, cap, pause, ceiling and emails behave as the existing automation suites require
