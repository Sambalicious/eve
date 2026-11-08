# Source: EPIC-0011 prd.r1.md — R2 (AC-2.1 to AC-2.7, AC-2.2a), OQ-5, stories 1, 3.
# Shared fixtures: see navigation.feature header ("tolu@example.com" Operator; "bisi@example.com" invited non-Operator with a profile in use;
#   "new.invitee@example.com" invited non-Operator with no profile; Advanced = per-user flag [API-C2]).
# Copy not fixed by the PRD is PENDING-COPY(<meaning>); QA asserts the copy-deck text.

Feature: Two-step onboarding then Improve your results
  As a new user
  I want to sign in and upload my resume and nothing more
  So that I can try Eve in minutes

  @happy @AC-2.1
  Scenario: First sign-in with no profile lands on the Upload screen
    Given "new.invitee@example.com" signs in for the first time
    Then the Upload screen opens
    And it holds the resume upload and the AI-provider consent line
    And no other setup step is required before Home's paste works

  @happy @AC-2.1
  Scenario: After drafting the Upload screen holds the profile confirmation
    Given "new.invitee@example.com" uploaded "resume.pdf" and the profile was drafted
    Then the same Upload screen shows the drafted facts for review

  @happy @AC-2.2
  Scenario: The Operator sees one consent line with a link to the terms
    Given "tolu@example.com" is on the Upload screen and has not approved the AI provider
    Then the screen shows one short consent line with a link to the full terms
    And consent is not a separate setup item
    When he approves
    Then POST /v1/ai-provider/approval is sent
    And no career data was sent to the AI provider before that

  @sad @AC-2.2
  Scenario: Without approval no resume text goes to the AI provider
    Given the AI provider is not approved
    When "tolu@example.com" uploads "resume.pdf" without approving
    Then drafting does not start
    And no request reaches the AI provider

  @happy @AC-2.2a
  Scenario: A non-Operator sees a truthful consent line and no failing control
    Given "bisi@example.com" is on the Upload screen
    Then the consent line says PENDING-COPY(the person who runs your Eve has approved the AI provider for this Eve) with a link to the terms
    And no approve control is shown

  @sad @AC-2.2a
  Scenario: A non-Operator never meets an approve control that returns 403
    Given the AI provider is not yet approved and "bisi@example.com" is on the Upload screen
    Then no approve control is shown
    And the screen says PENDING-COPY(approval is pending from the person who runs your Eve)

  @happy @AC-2.3
  Scenario: Use this profile makes the drafted profile the one in use
    Given "new.invitee@example.com" has a drafted profile on the Upload screen
    When the user chooses "Use this profile"
    Then the existing approval endpoint is called
    And the profile is in use
    And the user is sent to Home

  @sad @AC-2.3
  Scenario: The profile is never made in use implicitly
    Given a drafted profile is shown on the Upload screen
    When the user leaves without choosing "Use this profile" and opens Home
    Then no profile is in use
    And Home shows the single link back to the Upload step

  @sad @AC-2.3
  Scenario: Drafting fails
    Given the resume cannot be read
    When the user uploads it
    Then the Upload screen shows PENDING-COPY(could not read your resume) and offers another upload

  @validation @AC-2.1
  Scenario Outline: Upload validation
    When the user uploads <file>
    Then the screen shows <message>

    Examples:
      | file                      | message                                  |
      | an empty file             | PENDING-COPY(file is empty)              |
      | a file over the size limit | PENDING-COPY(file too large)            |
      | "notes.exe"               | PENDING-COPY(unsupported file type)      |

  @happy @AC-2.4
  Scenario: Improve your results replaces the checklist when Advanced is off
    Given "bisi@example.com" with Advanced off
    When she opens Home
    Then the "Set up Eve" checklist and its "Required for automatic submission" tags are not shown
    And "Improve your results" lists, each skippable and linking to its existing screen:
      | Job preferences                        |
      | Job criteria                           |
      | Contact details                        |
      | Jobs you've already applied to         |
      | Set up job alerts                      |

  @happy @AC-2.4
  Scenario: The Job preferences item says defaults apply
    When "bisi@example.com" with unset Job preferences opens Home
    Then the Job preferences item says PENDING-COPY(the defaults apply until you set these)

  @happy @AC-2.4
  Scenario Outline: Each Improve item links to its existing screen
    When "bisi@example.com" follows "<item>"
    Then the screen at "<target>" opens

    Examples:
      | item                           | target                      |
      | Job preferences                | /settings                   |
      | Job criteria                   | /settings                   |
      | Contact details                | /settings                   |
      | Jobs you've already applied to | /existing-applications      |
      | Set up job alerts              | the Set up alerts section of Find jobs |

  @happy @AC-2.5
  Scenario Outline: Items show Done or Not done from the existing derivations
    Given the derivation in setup-items.ts for "<item>" is <state>
    When "bisi@example.com" opens Home
    Then the "<item>" item shows "<shown>"

    Examples:
      | item                           | state | shown    |
      | Job preferences                | met   | Done     |
      | Job preferences                | unmet | Not done |
      | Job criteria                   | met   | Done     |
      | Job criteria                   | unmet | Not done |
      | Contact details                | met   | Done     |
      | Contact details                | unmet | Not done |
      | Jobs you've already applied to | met   | Done     |
      | Jobs you've already applied to | unmet | Not done |
      | Set up job alerts              | met   | Done     |
      | Set up job alerts              | unmet | Not done |

  @happy @AC-2.5
  Scenario: Dismissing the whole list hides it and it stays dismissed
    When "bisi@example.com" dismisses "Improve your results"
    And she reloads Home
    Then the list is not shown

  @boundary @AC-2.5
  Scenario: Dismissal needs no contract change, or the change is flagged
    Given the Architect chose where dismissal is stored
    Then either no API contract change exists for it or it is listed as an additive flag in the API contract handoff

  @empty @AC-2.5
  Scenario: Every item done still lets the user dismiss
    Given every Improve item is Done
    When "bisi@example.com" opens Home
    Then the list is shown with all items Done and a dismiss action

  @happy @AC-2.6
  Scenario: With Advanced on the existing checklist returns as its own section
    Given "tolu@example.com" with Advanced on
    When he opens Home
    Then the setup checklist shows the same items, states and "Required for automatic submission" tags as before the upgrade
    And the items include "Approved Answers" and employer-list approval

  @happy @AC-2.6
  Scenario: Turning Advanced off removes the checklist and keeps Improve your results
    Given "tolu@example.com" turns Advanced off
    When he opens Home
    Then the checklist section is not shown

  @happy @AC-2.7
  Scenario: A user with a profile in use never sees Upload again
    Given "bisi@example.com" has a profile in use
    When she signs in
    Then she lands on Home

  @sad @AC-2.7
  Scenario: Direct visit to Upload with a profile in use redirects away
    Given "bisi@example.com" has a profile in use
    When she opens the Upload screen URL
    Then she is sent to Home

  @permission @AC-2.1
  Scenario: A Google account with no invite cannot sign in
    When "stranger@example.com" with no Candidate row tries to sign in
    Then sign-in is refused
    And no Upload screen is shown
