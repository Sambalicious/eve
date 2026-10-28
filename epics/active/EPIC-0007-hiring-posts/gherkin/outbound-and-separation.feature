# Source: EPIC-0007 prd.md — User story 10; Acceptance criteria 10.1-10.5 (all phases), plus 3.9, 5.7, 7.1
# Outbound host audit: every test runs with live network blocked (AC 10.5). Allowed outbound hosts are:
#   - the restricted allowlist: https://www.google.com/alerts/feeds/ paths only (Phase 3);
#   - the existing ATS public APIs for Greenhouse, Lever and Ashby (Phase 2 pasting only, as today);
#   - the existing notification sender (daily summary).
#   Everything else, including any linkedin.com host and any www.google.com/search, /url or results page,
#   fails the test.
# r3 (owner decision D10, QA-P1-R-01): a pasted link follows EPIC-0006's hiding rules (EPIC-0006 prd.r3 AC-5.5,
#   AC-5.7). Paste scenarios that expect a posting to be evaluated or the pre-EPIC-0007 messages state a visible
#   posting (dated within 60 days, title in a target family, not below the seniority setting). The current build
#   has Phases 1 and 2 shipped. Scenarios changed in r3 carry @r3.
# Fixtures: HFEED_A (Hiring Alert feed), POST_1 (LinkedIn post URL) as in hiring-alert-feeds.feature.
# r4 (D14): "the Alert feed verification is recorded" in Phase 3 Givens is now the Candidate's own
#   permitted-use record (hiring-alert-feeds.feature header). The outbound audit adds the permitted-use save
#   (no host). Changed scenarios carry @r4.
# r5 (QA-P3-T-01, QA-P3-T-02): the current build has Phases 1, 2 and 3 shipped; "Phases 2 and 1 have shipped"
#   Givens still hold. A stored Hiring Alert feed URL outside the feed path is impossible (table check), so that
#   Outline row is replaced by a scenario: registration refuses it, the database refuses it, the reader never
#   requests it. Changed scenarios carry @r5.

Feature: No LinkedIn or Google search requests, and Hiring kept apart from jobs
  As a Candidate
  I want none of the hiring features to contact LinkedIn, spend money, use AI or apply to anything by itself
  So that they stay inside my existing rules and budget

  # ── Outbound host audit (AC 10.3) ───────────────────────────

  @happy @phase1 @phase2 @phase3 @ac-10.3 @r4
  Scenario Outline: Across every hiring action the only outbound hosts are the allowed ones
    Given Phases 1, 2 and 3 have shipped and "ada@example.com" has her own permitted-use record
    And outbound requests are recorded with live network blocked
    And "ada@example.com" targets Frontend, has frameworks "React" and has the Hiring Alert feed HFEED_A
    When <action>
    Then every recorded outbound request went to <allowed>
    And no request went to any linkedin.com host
    And no request went to a Google search, results or redirect page

    Examples:
      | action                                                                     | allowed                                    |
      | she loads the Hiring view                                                  | no host                                    |
      | Eve builds hiring links for every target family                            | no host                                    |
      | she switches the Role family choice                                        | no host                                    |
      | she copies a Google Alerts query string                                    | no host                                    |
      | she pastes "https://boards.greenhouse.io/acme/jobs/4012345" in "Check this job" | the Greenhouse public API only        |
      | she pastes "https://www.linkedin.com/jobs/view/3999999999" anyway          | no host                                    |
      | she pastes "https://careers.example.org/jobs/123" in "Check this job"      | no host                                    |
      | she records and then updates her own permitted use                         | no host                                    |
      | she registers HFEED_A as a Hiring Alert feed                               | the Google Alerts feed allowlist only      |
      | the 08:00 WAT scheduled read runs                                          | the Google Alerts feed allowlist only      |
      | she opens a Hiring post row's "Check this job" field                       | no host                                    |
      | her daily summary is rendered and sent                                     | the existing notification sender only      |

  @happy @phase3 @ac-10.3 @ac-7.1 @r4
  Scenario: A feed entry pointing at LinkedIn and a Google redirect is never requested
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    And HFEED_A returns 20 entries whose links are Google redirect URLs to LinkedIn posts
    And outbound requests are recorded
    When the 08:00 WAT run reads HFEED_A
    Then exactly 1 outbound request was made, to HFEED_A

  @sad @phase1 @phase3 @ac-10.3 @r5
  Scenario Outline: A stored or fixture value that points at LinkedIn or Google results is never requested
    Given outbound requests are recorded
    And a fixture places <url> in <where>
    When <action>
    Then no request is made to <url>

    Examples:
      | url                                                          | where                               | action                                   |
      | "https://www.linkedin.com/posts/x-activity-1-a"              | a Hiring post's canonical URL       | the Hiring view and daily summary render |
      | "https://www.google.com/url?url=https://www.linkedin.com/posts/x" | a feed entry link              | the 08:00 WAT run reads the feed         |
      | "https://www.linkedin.com/search/results/content/?keywords=x" | a generated hiring link            | the daily summary is rendered and sent   |

  @sad @phase3 @ac-10.3 @r5
  Scenario: A Google search URL never becomes a Hiring Alert feed, so Eve never requests it
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    And outbound requests are recorded
    When she tries to register "https://www.google.com/search?q=hiring" as a Hiring Alert feed
    And a direct database insert tries to store the same URL as her Hiring Alert feed
    And the 08:00 WAT run then completes
    Then the registration is refused with the same URL format error EPIC-0005 gives
    And the database refuses the insert with the hiring_alert_feed URL check
    And no request is made to "https://www.google.com/search?q=hiring" or to any other Google search page

  # ── No AI, no spend, pauses (AC 10.2) ───────────────────────

  @happy @phase1 @phase3 @ac-10.2 @r4
  Scenario: Phases 1 and 3 make no AI call and record no spend
    Given Phases 1 and 3 have shipped and "ada@example.com" has her own permitted-use record
    When "ada@example.com" loads the Hiring view, registers HFEED_A, the 08:00 WAT run reads it and her daily summary is rendered
    Then no AI provider is called
    And no spend is recorded

  @happy @phase1 @phase3 @ac-10.2 @r4
  Scenario: Hiring links and Hiring Alert feed reads continue while the cost ceiling has paused paid work
    Given Phases 1 and 3 have shipped and "ada@example.com" has her own permitted-use record
    And the cost ceiling has paused paid work
    When "ada@example.com" loads the Hiring view and the 08:00 WAT run completes
    Then the Hiring view shows hiring links
    And HFEED_A was read and its new entries stored as Hiring posts

  @happy @phase2 @ac-10.2 @r3
  Scenario: Phase 2 spends only what the existing pasted-link evaluation spends, under the existing ceilings
    Given Phases 2 and 1 have shipped
    And "ada@example.com" targets Frontend with the default seniority setting and today in WAT is 2026-10-24
    And the Greenhouse stub returns a visible posting "Senior Frontend Engineer" at "Acme" with first_published "2026-10-20T10:00:00Z"
    And the cost ceiling has paused paid work
    When "ada@example.com" pastes "https://boards.greenhouse.io/acme/jobs/4012345" in "Check this job"
    Then the posting is saved but not evaluated until the cost pause ends
    And no spend is recorded for it during the pause

  # ── Separation from jobs (AC 10.1) ──────────────────────────

  @happy @phase3 @ac-10.1 @r4
  Scenario: Stored Hiring posts never become Job Postings, Job Sources or Applications
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    And "ada@example.com" has 25 Hiring posts
    When discovery, evaluation, ranking and submission each run once
    Then her Job Postings, Job Sources and Applications are the same as before the run

  @happy @phase3 @ac-10.1
  Scenario: Hiring posts are never Activation Gate samples
    Given Phase 3 has shipped and "ada@example.com" has 2 of 5 Activation Gate samples and 25 Hiring posts
    When the Activation Gate status is computed
    Then she still has 2 of 5 samples

  @happy @phase3 @ac-10.1
  Scenario: Hiring posts do not count toward the daily cap
    Given Phase 3 has shipped and "ada@example.com" has 3 submissions toward today's daily cap and 25 Hiring posts
    When the daily cap is computed
    Then the count is 3

  @happy @phase3 @ac-10.1
  Scenario: Hiring posts are never ranked
    Given Phase 3 has shipped and "ada@example.com" has 25 Hiring posts
    When the Job Postings ranking is computed
    Then no Hiring post appears in it
    And no Hiring post row shows a rank or score

  @happy @phase3 @ac-10.1
  Scenario: Discovery, evaluation, ranking and submission code reads neither Hiring posts nor Hiring Alert feeds
    Given Phase 3 has shipped
    When the build-time dependency check runs over discovery, evaluation, ranking and submission code
    Then none of it reads Hiring posts or Hiring Alert feeds

  @happy @phase3 @ac-10.1
  Scenario: Hiring Alert feeds do not appear as Job Sources
    Given Phase 3 has shipped and "ada@example.com" has the Hiring Alert feed "Frontend hiring"
    When she opens the Job sources page
    Then "Frontend hiring" is not listed

  @happy @phase2 @phase3 @ac-10.1
  Scenario: The only route from a hiring post to a Job Posting is the Candidate pasting a link
    Given Phases 2 and 3 have shipped and "ada@example.com" has the Hiring post POST_1
    When she pastes "https://boards.greenhouse.io/acme/jobs/4012345" from POST_1's row
    Then exactly one Job Posting is created, with origin "pasted_link" and URL "https://boards.greenhouse.io/acme/jobs/4012345"
    And no Job Posting has URL POST_1

  @concurrent @phase3 @ac-10.1 @r4
  Scenario: A Hiring Alert feed read running at the same time as discovery changes no discovery result
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    When the 08:00 WAT Hiring Alert feed run and a discovery run overlap
    Then the discovery result equals a discovery run with no Hiring Alert feed run

  @empty-state @phase3 @ac-10.1
  Scenario: With no Hiring posts, Job Posting behaviour is unchanged
    Given Phase 3 has shipped and "ada@example.com" has no Hiring posts
    When discovery, evaluation and ranking run on fixed inputs
    Then the result equals the recorded result from before EPIC-0007

  # ── Existing behaviour unchanged (AC 10.4) ──────────────────

  @happy @phase1 @phase2 @phase3 @ac-10.4
  Scenario: EPIC-0005 Stack posts tests and existing discovery, ranking, submission and notification tests pass unchanged
    Given each phase of EPIC-0007 is merged
    When the existing test suites for Stack posts, discovery, ranking, submission and notifications run
    Then they pass with no test changed except the daily summary tests for the AC 4 and AC 9 additions

  @happy @phase2 @ac-10.4 @r3
  Scenario Outline: The existing paste form behaves exactly as before
    Given Phases 2 and 1 have shipped
    And "ada@example.com" targets Frontend with the default seniority setting and today in WAT is 2026-10-24
    And the ATS stub is set as follows: <stub>
    And the result of this paste was recorded on origin/main with EPIC-0006 merged and EPIC-0007 not merged
    When "ada@example.com" pastes "<link>" through the existing paste form
    Then the request, the stored posting and the shown messages equal the recorded result
    And the shown message is <message>

    Examples:
      | link                                           | stub                                                                              | message |
      | https://boards.greenhouse.io/acme/jobs/4012345 | Greenhouse returns "Senior Frontend Engineer" with first_published "2026-10-20T10:00:00Z" | "Job Posting saved." with a "View it" link and a success toast |
      | https://careers.example.org/jobs/123           | none (host not fetched)                                                           | "Saved, but hidden: no posted date." (addJobLink.hidden.created) with "View it" and no success toast |

  # ── Fixtures only (AC 10.5) ─────────────────────────────────

  @happy @phase1 @phase2 @phase3 @ac-10.5
  Scenario: The EPIC-0007 test suite runs with every live network call blocked
    Given live network access is blocked for the test run
    When every EPIC-0007 test runs
    Then no test reaches a live Google, LinkedIn, ATS, Gmail or Anthropic host
    And every external response comes from a fixture or stub

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   19  (19 automated, 0 @manual) — 3 are Scenario Outlines (r3: :156 became an Outline;
#                    r5: +1, the stored Google search URL row became its own scenario)
# Path coverage:     happy, sad, empty-state, concurrent
# Gaps:              None
# ─────────────────────────────────────────────────────────────────────
