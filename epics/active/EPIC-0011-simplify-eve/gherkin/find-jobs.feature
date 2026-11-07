# Source: EPIC-0011 prd.r1.md — R5 (AC-5.1 to AC-5.7, AC-5.2a), OQ-4, OQ-8, NQ-3, story 5.
# Shared fixtures: see navigation.feature header ("tolu@example.com" Operator; "bisi@example.com" invited non-Operator with a profile in use;
#   Advanced = per-user flag [API-C2]). Copy not fixed by the PRD is PENDING-COPY(<meaning>); QA asserts the copy-deck text.
# Backend enums are unchanged (AC-4.4): the mapping is web copy only.

Feature: One Find jobs screen
  As a user
  I want one Find jobs screen
  So that I do not need to know Job Sources, Stack posts, Alert feeds and Hiring posts

  @happy @AC-5.1
  Scenario: Find jobs shows sections in order
    Given "bisi@example.com" is signed in
    When she opens Find jobs
    Then the sections appear in this order: search links, Hiring posts, Set up alerts

  @happy @AC-5.1
  Scenario: Search links cover hiring and practitioner searches
    When "bisi@example.com" opens Find jobs
    Then the search links include hiring and practitioner links

  @happy @AC-5.2
  Scenario: Set up alerts holds feeds, permitted use and last the former Job Sources content
    Given "tolu@example.com" opens Set up alerts
    Then it holds in order: Alert feeds and Hiring Alert feeds lists, the step "Confirm you may use these feeds", then the remote boards and employer-list approval
    And the word "Job Sources" does not appear on screen
    And the former Job Sources sub-section has the one line PENDING-COPY("Eve checks these job boards every morning")

  @happy @AC-5.2
  Scenario: Wording is plain
    When "bisi@example.com" opens Set up alerts
    Then each part is explained in the same or next sentence

  @permission @AC-5.2a
  Scenario: A non-Operator does not see the former Job Sources sub-section
    When "bisi@example.com" opens Set up alerts
    Then no remote boards or employer-list approval is shown

  @permission @AC-5.2a
  Scenario Outline: A non-Operator write to Job Sources is still refused
    When "bisi@example.com" sends <request>
    Then the response is 403

    Examples:
      | request                               |
      | an employer-list approval             |
      | a remote board verify                 |
      | a remote board enable                 |

  @happy @AC-5.2a
  Scenario: The Operator can still approve the employer list and enable a board
    When "tolu@example.com" approves the employer list and enables a verified remote board from Set up alerts
    Then both writes succeed with the existing behaviour

  @happy @AC-5.3
  Scenario: Stack posts stay available below Hiring posts
    When "bisi@example.com" opens Find jobs
    Then practitioner Stack posts with both tabs are reachable below Hiring posts or as a secondary view

  @happy @AC-5.4
  Scenario: An unconfirmed user sees the permitted-use step before adding a feed
    Given "bisi@example.com" has not confirmed permitted use
    When she opens Set up alerts
    Then the step "Confirm you may use these feeds" is shown first
    And adding a feed is refused until she confirms, with the same endpoint and refusal as before

  @sad @AC-5.4
  Scenario: Adding a feed without permitted use is refused
    Given "bisi@example.com" has not confirmed permitted use
    When she sends an add-feed request
    Then the request is refused as before EPIC-0011

  @happy @AC-5.4
  Scenario: After confirming she can add a feed
    Given "bisi@example.com" confirmed permitted use
    When she adds an Alert feed
    Then it is added

  @happy @AC-5.5
  Scenario: Employer-list approval stays the gate for the scheduled discovery
    Given the employer list is not approved
    When the 08:00 WAT discovery runs
    Then no employer-list source is fetched

  @happy @AC-5.5
  Scenario: Pasted jobs and search links work without the approval
    Given the employer list is not approved
    When "tolu@example.com" pastes a job link
    Then the job is accepted as before

  @happy @AC-5.5
  Scenario: No Job Sources data, route, endpoint or job is deleted
    When the API and database are compared with main
    Then every Job Sources table, endpoint and scheduled job still exists

  @happy @AC-5.6
  Scenario Outline: Old routes keep resolving into Find jobs
    Given "tolu@example.com" is signed in
    When he opens "<route>"
    Then Find jobs opens at <section>

    Examples:
      | route        | section                |
      | /stack-posts | the Stack posts section |
      | /sources     | Set up alerts          |

  @sad @AC-5.6
  Scenario: A non-Operator opening /sources lands on Set up alerts without the sub-section
    When "bisi@example.com" opens "/sources"
    Then Find jobs opens at Set up alerts
    And no former Job Sources content is shown

  @happy @AC-5.7
  Scenario: Jobs stays its own nav item
    When "bisi@example.com" opens Jobs
    Then the discovered and pasted jobs are ranked on "/postings"

  @empty @AC-5.1
  Scenario: Hiring posts empty state says what will appear and the one action
    Given no Hiring posts
    When "bisi@example.com" opens Find jobs
    Then the empty state says what will appear and offers one action PENDING-COPY(set up job alerts)

  @sad @AC-5.1
  Scenario: A section load failure does not break the screen
    Given the Hiring posts request fails
    When "bisi@example.com" opens Find jobs
    Then the Hiring posts section shows an error with retry
    And the other sections still render

  @permission @AC-5.1
  Scenario: Signed-out visitor is sent to sign in
    Given no one is signed in
    When the visitor opens Find jobs
    Then the visitor is sent to sign in
