# Source: EPIC-0011 prd.r1.md — R1 (AC-1.1 to AC-1.7, AC-1.6a), story 2, 9.
# Shared fixtures: see navigation.feature header ("tolu@example.com" Operator; "bisi@example.com" invited non-Operator with a profile in use;
#   "new.invitee@example.com" invited non-Operator with no profile; Advanced = per-user flag [API-C2]).
# Copy not fixed by the PRD is PENDING-COPY(<meaning>); QA asserts the copy-deck text.

Feature: Home is a paste-a-job front door
  As a new user
  I want Home to be a "paste a job" box that shows my Match and prepares my documents
  So that the main value is the first thing I see

  Background:
    Given "tolu@example.com" is signed in with a Career Profile in use and an approved AI provider
    And the global pause is off and the cost pause is off

  @happy @AC-1.1
  Scenario: Paste control leads Home and is the only filled button
    When he opens Home
    Then the first section is the paste control accepting a link or a pasted description
    And the paste action is the only filled primary button on the page

  @happy @AC-1.2
  Scenario: A pasted job shows status word, Match and a prepare action in place
    When he pastes the link "https://boards.greenhouse.io/acme/jobs/4012345" and the description is evaluated at 78% core responsibilities backed
    Then Home shows that job's result without leaving the page
    And the result shows the posting word "Good match"
    And the result shows "78% of core responsibilities backed by your profile"
    And the result offers "Prepare resume and cover letter"

  @happy @AC-1.2
  Scenario: Prepare uses the existing prepare request unchanged
    Given he has a "Good match" pasted job on Home
    When he chooses "Prepare resume and cover letter"
    Then one POST /v1/applications request is sent with the existing body shape
    And a Draft application appears under "Recent applications"

  @sad @AC-1.2
  Scenario: While the Match is not known the result shows Checking and no percentage
    When he pastes a job whose evaluation has not finished
    Then the result shows the posting word "Checking"
    And no Match percentage is shown

  @sad @AC-1.2
  Scenario: A failed check shows Couldn't check with a Check again action
    When he pastes a job whose evaluation failed
    Then the result shows the posting word "Couldn't check"
    And the result offers "Check again"

  @happy @AC-1.3
  Scenario: A Not a match job still offers to prepare, with a plain reason and one confirm
    Given Advanced is off for him
    When he pastes a job Eve rates "Not a match" because its core Match is below his minimum
    Then the result shows "Not a match" and the plain reason line
    And the result offers PENDING-COPY(prepare anyway) and a single confirm
    And the words "Override" and "Apply anyway" do not appear
    When he confirms
    Then the existing prepare request is sent with its Override recorded as before

  @sad @AC-1.3
  Scenario Outline: Exclusions that cannot be overridden offer no prepare action
    When he pastes a job excluded for <reason>
    Then the result shows "Not a match" with that reason line
    And no prepare action is offered

    Examples:
      | reason      |
      | location    |
      | sponsorship |
      | pay         |
      | hours       |

  @happy @AC-1.4
  Scenario: Home lists at most five recent applications with links to the board
    Given he has 7 prepared applications
    When he opens Home
    Then "Recent applications" lists exactly 5, newest first
    And a link opens the Applications board

  @empty @AC-1.4
  Scenario: With no applications the recent list explains what will appear
    Given he has no applications
    When he opens Home
    Then the recent section says PENDING-COPY(prepared applications appear here after you paste a job)

  @happy @AC-1.4
  Scenario: Improve your results shows until done or dismissed
    Given "Improve your results" has not been dismissed
    When he opens Home
    Then the "Improve your results" list is shown

  @happy @AC-1.5
  Scenario Outline: With Advanced off Home hides automation cards
    Given Advanced is off for him
    When he opens Home
    Then Home shows no <card>

    Examples:
      | card                  |
      | Automation status card |
      | Today's cap card      |
      | Spend card            |
      | samples line          |

  @happy @AC-1.5
  Scenario: With Advanced on Home shows the automation cards
    Given Advanced is on for him
    When he opens Home
    Then Home shows the Automation status card, Today's cap card, Spend card and the samples line

  @happy @AC-1.6
  Scenario Outline: A pause banner shows whatever the switch says
    Given Advanced is <advanced> for him
    And a <pause> is active until 2026-11-20
    When he opens Home
    Then one banner reads PENDING-COPY("Eve has paused checks until 2026-11-20. Your pasted job is saved.")
    And the banner links to the relevant control

    Examples:
      | advanced | pause        |
      | off      | global pause |
      | off      | cost pause   |
      | on       | global pause |
      | on       | cost pause   |

  @happy @AC-1.6
  Scenario: The banner link turns Advanced on for viewing when it is off
    Given Advanced is off for him and a global pause is active
    When he follows the banner link
    Then the pause control is shown
    And Advanced is on for him

  @boundary @AC-1.6
  Scenario: No pause means no banner
    When he opens Home
    Then no pause banner is shown

  @happy @AC-1.6a
  Scenario: A non-Operator's pasted job waits with a plain reason and can still be prepared
    Given "bisi@example.com" is signed in with a Career Profile in use
    When she pastes the link "https://boards.greenhouse.io/acme/jobs/4012345"
    Then the result shows the posting word "Checking"
    And the reason line says PENDING-COPY(waits until checks are turned on for your account)
    And no Match percentage is shown
    And "Prepare resume and cover letter" is offered where the API allows it
    And no text implies a Match is coming soon

  @sad @AC-1.6a
  Scenario: Where the API refuses prepare for a non-Operator no failing control is offered
    Given "bisi@example.com" is signed in and the prepare request would be refused
    When she pastes a job
    Then no prepare action is shown
    And the saved job is shown with its reason line

  @sad @AC-1.7
  Scenario Outline: Without consent or profile the paste control is replaced by one link
    Given "new.invitee@example.com" is signed in with <state>
    When the user opens Home
    Then the paste form is not rendered, not even disabled
    And a single link goes to the Upload step

    Examples:
      | state                                   |
      | no Career Profile in use                |
      | the AI provider not approved            |

  @permission @AC-1.1
  Scenario: A signed-out visitor to Home is sent to sign in
    Given no one is signed in
    When the visitor opens "/dashboard"
    Then the visitor is sent to sign in
