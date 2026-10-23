# Source: EPIC-0005 prd.r1.md — User stories 7, 8; Acceptance criteria 6.4, 6.5, 6.7, 9.1-9.3
# Path-level allowlist, redirects, timeouts and pause behaviour for feed reads live in alert-feeds.feature
#   (AC 6.1-6.3, 6.6). This file holds the cross-cutting guarantees.
# "The allowlist" = host www.google.com, https, path starting /alerts/feeds/ (AC 6.1).
# "The existing notification sender" = the EPIC-0001 email sender host.
# AC 6.7 is a test-suite property; it is asserted here as a suite-level scenario.

Feature: No LinkedIn or Google results access, no spend, and separation from Job Postings
  As the Candidate
  I want Eve never to contact LinkedIn, never to spend money on this feature, and to keep Stack posts apart from Job Postings and Applications
  So that the feature stays inside my existing rules and budget and never changes what Eve applies to

  # ── Outbound hosts ──────────────────────────────────────────

  @happy @ac-6.4
  Scenario: Across every Stack posts action the only outbound hosts are the allowlist and the notification sender
    Given outbound network requests are recorded
    And the stored frameworks are "React" and the stored technologies are "TypeScript"
    And the Alert feed verification is recorded
    When the Candidate loads the Stack posts page
    And Eve builds the search links
    And the Candidate registers an Alert feed whose fixture entries link through Google redirects to LinkedIn posts
    And a scheduled 6-hour feed read runs
    And the daily summary is rendered and sent
    Then every recorded request went to an https URL on "www.google.com" whose path starts "/alerts/feeds/", or to the existing notification sender
    And no request went to any "linkedin.com" host
    And no request went to "www.google.com/search", "www.google.com/url" or any other "www.google.com" path

  @sad @ac-6.4
  Scenario Outline: A stored or fixture value that points at LinkedIn or Google results is never requested
    Given outbound network requests are recorded
    And the Alert feed verification is recorded
    And an Alert feed fixture has one entry linking to "<link>"
    When a scheduled 6-hour feed read runs
    Then no request went to "<link>"
    And no request went to any "linkedin.com" host

    Examples:
      | link                                                                                           |
      | https://www.google.com/url?url=https%3A%2F%2Fwww.linkedin.com%2Fposts%2Fada-obi_x-1           |
      | https://www.linkedin.com/posts/ada-obi_x-1                                                    |
      | https://www.google.com/search?q=react                                                         |
      | https://ng.linkedin.com/pulse/typescript-at-scale-chidi-eze                                   |

  # ── No AI, no spend ─────────────────────────────────────────

  @happy @ac-6.5
  Scenario: Registration, scheduled reads and the email section make no AI call and record no spend
    Given the AI provider client records every call
    And the spend ledger total is USD 12.40
    And the Alert feed verification is recorded
    When the Candidate registers an Alert feed
    And a scheduled 6-hour feed read stores 5 Stack posts
    And the daily summary is rendered
    Then the AI provider client recorded no call
    And the spend ledger total is still USD 12.40

  @happy @ac-6.5
  Scenario: Stack posts work continues while the cost ceiling has paused paid work
    Given the monthly cost ceiling is reached and paid steps are paused
    And the global pause is off
    And the Alert feed verification is recorded
    And the Alert feed labelled "React posts" is registered
    When a scheduled 6-hour feed read runs
    Then "React posts" is read
    And the Candidate can still register another Alert feed
    And the Stack posts page still shows search links

  @permission @ac-6.6
  Scenario: The global pause leaves search links and the posts list available
    Given the global pause is on
    And the stored frameworks are "React"
    And the Alert feed verification is recorded
    And 3 Stack posts are stored
    When the Candidate opens the Stack posts page
    Then the "Search links" section shows the links for "React"
    And the "Posts" section lists 3 posts

  # ── Fixtures only ───────────────────────────────────────────

  @happy @ac-6.7
  Scenario: The Stack posts test suite runs with every live network call blocked
    Given live network access to Google, LinkedIn, Gmail and Anthropic is blocked in the test environment
    When the Stack posts automated tests run
    Then every test passes using fixtures and stubs
    And no test attempted a live call to Google, LinkedIn, Gmail or Anthropic

  # ── Separation from Job Postings ────────────────────────────

  @happy @ac-9.1
  Scenario: Stored Stack posts never become Job Postings or Applications
    Given the Alert feed verification is recorded
    And the Job Posting count is 12 and the Application count is 3
    When a scheduled 6-hour feed read stores 5 Stack posts
    Then the Job Posting count is still 12
    And the Application count is still 3
    And no Stack post is listed on the Postings page

  @happy @ac-9.1
  Scenario: Stack posts do not count toward the daily cap
    Given the daily cap is 5 and 4 Applications were submitted today
    And the Alert feed verification is recorded
    When a scheduled 6-hour feed read stores 20 Stack posts
    Then 1 Application slot remains today

  @happy @ac-9.1
  Scenario: Stack posts are never Activation Gate samples
    Given the Activation Gate is collecting samples
    And 10 Stack posts are stored
    When the Activation Gate sample set is built
    Then no Stack post is in the sample set

  @happy @ac-9.1
  Scenario: Discovery, evaluation, ranking and submission do not read Stack posts
    Given 10 Stack posts are stored
    When discovery, evaluation, ranking and submission each run once
    Then none of them reads the Stack posts store
    And their results equal the results of the same runs with no Stack posts stored

  @happy @ac-9.1
  Scenario: A Stack post URL is not treated as a pasted job link
    Given the Stack post "https://www.linkedin.com/posts/ada-obi_x-1" is stored
    When the Candidate opens the Stack posts page
    Then the row offers no action to turn the post into a Job Posting, pasted link or Application

  @happy @ac-9.2
  Scenario: Alert feeds do not appear on the Job sources page
    Given the Alert feed verification is recorded
    And the Alert feed labelled "React posts" is registered
    When the Candidate opens the Job sources page
    Then no Alert feed or Google Alerts entry is listed

  @happy @ac-9.2
  Scenario: Job Sources do not appear under Alert feeds
    Given the remote board "Remotive" is verified and enabled
    And the employer list is approved
    When the Candidate opens the Stack posts page
    Then the "Alert feeds" section lists no Job Source

  @happy @ac-9.2
  Scenario: Disabling a Job Source does not affect Alert feeds
    Given the remote board "Remotive" is enabled
    And the Alert feed labelled "React posts" is registered
    When the Candidate disables "Remotive"
    Then "React posts" is still registered and read on the next scheduled run

  @happy @ac-9.3
  Scenario: Existing discovery, ranking, submission and notification tests pass unchanged
    Given the test files for discovery, ranking, submission and notifications as they were before EPIC-0005
    When the full test suite runs on the EPIC-0005 candidate
    Then those tests pass
    And the only changed notification tests are the daily summary additions for AC 8

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-9.1
  Scenario: With no Stack posts, Job Posting behaviour is unchanged
    Given no Stack post is stored and no Alert feed is registered
    When discovery runs once
    Then it ranks and skips the same Job Postings as before EPIC-0005

  # ── Concurrent / race ───────────────────────────────────────

  # r4: @manual removed. Automated in apps/api/test/stack-posts-races.int-spec.ts,
  #   describe "outbound-and-separation.feature @concurrent @ac-9.1 (a feed read during a discovery run)":
  #   - "discovery runs while the feed read is parked inside its storing transaction: both results equal their solo runs"
  @concurrent @ac-9.1
  Scenario: A feed read running at the same time as discovery changes no discovery result
    Given the Alert feed labelled "React posts" is registered
    When a scheduled 6-hour feed read and a discovery run execute at the same time
    Then the discovery run's ranked and skipped Job Postings equal those of a discovery run without the feed read
    And the feed read's Stack posts equal those of a feed read without discovery

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   17  (17 automated, 0 @manual) — 1 is a Scenario Outline
# Path coverage:     happy, sad, permission, empty-state, concurrent
# Gaps:              None.
# ─────────────────────────────────────────────────────────────────────
