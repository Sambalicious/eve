# Source: EPIC-0006 prd.r2.md — User story 3; Acceptance criteria AC-7.1, AC-7.10 (with AC-7.8)
# r2 tenancy (prd.r2): "the Candidate" is the session Candidate, the Operator Ada unless a scenario names another.
#   Posting facts (title, role family, seniority marker, posted date) are shared; Job criteria, status and counts
#   belong to each Candidate. Cross-Candidate cases live in per-candidate-tenancy.feature. Copy: copy-deck.md keys.
# Every evaluation path checks visibility immediately before the model call: discovery run, pasted link, cost-pause
#   release, "Check again". Hidden then: no model call, no spend reservation, and the posting's status and evaluation
#   data are left as they were before the attempt (r1, AC-7.1):
#   - queued from "evaluation_failed"            → returns to "evaluation_failed" with its failure kind
#   - queued from "not_checked", or newly stored → returns to (or gets) "not_checked"
#   - "waiting_to_be_checked"                    → stays "waiting_to_be_checked"
#   A model call already in flight when its posting becomes hidden finishes and its verdict is recorded normally.
# All model calls go through the existing model gateway fake (AC-7.8, D12). No live Anthropic call, no real spend.
# Unless stated: today in WAT is 2026-10-24; Job criteria are the EPIC-0006 defaults; the Career Profile is approved;
#   the Anthropic provider is approved and configured in the fake; the global and cost pauses are off.

Feature: Hidden postings never reach the model
  As the Candidate
  I want hidden postings to cost no AI evaluation
  So that the spend ceiling goes to roles I might take

  Background:
    Given today in WAT is 2026-10-24
    And the Candidate's Job criteria are the EPIC-0006 defaults
    And the Career Profile is approved
    And the model gateway fake records every call and every spend reservation

  # ── Happy path: each path skips hidden postings ─────────────

  @happy @AC-7.1
  Scenario Outline: A discovery run makes no model call for a newly stored hidden posting
    Given a discovery run finds a new posting titled "<title>" with posted date <posted>
    When the run stores and processes it
    Then the model gateway fake recorded no call for it
    And no spend was reserved for it
    And the posting is stored as hidden because "<reason>"
    And its status is "not_checked"

    Examples:
      | title                     | posted               | reason              |
      | Solutions Architect       | 2026-10-20T10:00:00Z | off-target          |
      | Senior Data Engineer      | 2026-10-20T10:00:00Z | off-target          |
      | Junior Frontend Developer | 2026-10-20T10:00:00Z | below seniority floor |
      | Senior Frontend Engineer  | (none)               | undated             |
      | Senior Frontend Engineer  | 2026-08-01T10:00:00Z | older than 60 days  |

  @happy @AC-7.1
  Scenario: A discovery run evaluates a visible new posting normally
    Given a discovery run finds a new posting titled "Senior Frontend Engineer" with posted date 2026-10-20T10:00:00Z
    When the run stores and processes it
    Then the model gateway fake recorded exactly one call for it
    And one spend reservation was made against the monthly ceiling

  @happy @AC-7.1
  Scenario: A hidden pasted link makes no model call
    Given the Candidate is signed in to the dashboard with their Google account
    And the Lever lookup for "https://jobs.lever.co/globex/sa-1" returns a posting titled "Solutions Architect" with createdAt 2026-10-20T12:00:00Z
    When the Candidate pastes the link "https://jobs.lever.co/globex/sa-1"
    Then the model gateway fake recorded no call for it
    And no spend was reserved
    And the stored posting's status is "not_checked"

  @happy @AC-7.1
  Scenario: A cost-pause release skips a pasted link that became hidden while it waited
    Given the link "https://jobs.lever.co/globex/pe-1" for "Senior Platform Engineer" dated 2026-10-20 with role family "platform_engineering" was saved unevaluated during the cost pause
    And the Candidate then unchecked "Platform engineering" and saved the Job criteria section
    When the cost pause ends and saved links are released for evaluation
    Then the model gateway fake recorded no call for that posting
    And no spend was reserved for it
    And its status is still "waiting_to_be_checked"

  @happy @AC-7.1
  Scenario: A cost-pause release skips a waiting posting that aged past 60 days while it waited
    Given the link "https://jobs.lever.co/globex/fe-old" for "Senior Frontend Engineer" posted 2026-08-25 was saved unevaluated during the cost pause
    And today in WAT becomes 2026-10-25
    When the cost pause ends and saved links are released for evaluation
    Then the model gateway fake recorded no call for that posting
    And its status is still "waiting_to_be_checked"

  @happy @AC-7.1 @AC-7.3
  Scenario: "Check again" never sends a hidden failed posting
    Given the dated Job Posting "Solutions Architect at Acme" with role family "solutions_customer" has status "evaluation_failed" with failure kind "not_configured"
    And the dated Job Posting "Senior Frontend Engineer at Globex" has status "evaluation_failed" with failure kind "not_configured"
    When the Candidate confirms "Check again"
    Then the model gateway fake recorded exactly one call, for "Senior Frontend Engineer at Globex"
    And "Solutions Architect at Acme" still has status "evaluation_failed" with failure kind "not_configured"

  # ── Sad path: hidden between queue and call ─────────────────

  @sad @AC-7.1 @AC-7.10
  Scenario Outline: A posting hidden after it was queued but before its model call returns to its state before the attempt
    Given the dated Job Posting "Senior Data Engineer at Initech" with role family "data_ml" had status "<status before>" <failure>
    And it was queued for evaluation through <path> while "data_ml" was targeted
    And its evaluation data are recorded
    When the Candidate unchecks "Data and ML" and saves the Job criteria section before the worker reaches it
    And the worker reaches that posting
    Then the model gateway fake recorded no call for it
    And no spend was reserved for it
    And its status is "<status after>" <failure>
    And its evaluation data equal the recorded values

    Examples:
      | path                              | status before         | failure                              | status after          |
      | a discovery run (newly stored)    | (new)                 |                                      | not_checked           |
      | a discovery backfill              | not_checked           |                                      | not_checked           |
      | a pasted link (newly stored)      | (new)                 |                                      | not_checked           |
      | "Check again"                     | not_checked           |                                      | not_checked           |
      | "Check again"                     | evaluation_failed     | with failure kind "provider_error"   | evaluation_failed     |
      | "Check again"                     | evaluation_failed     | with failure kind "not_configured"   | evaluation_failed     |

  @sad @AC-7.1
  Scenario: A waiting posting found hidden at a cost-pause release stays waiting
    Given the dated Job Posting "Senior Data Engineer at Initech" with role family "data_ml" has status "waiting_to_be_checked" while "data_ml" is targeted
    And the Candidate unchecks "Data and ML" and saves the Job criteria section
    When the cost pause ends and waiting postings are released for evaluation
    Then the model gateway fake recorded no call for it
    And its status is still "waiting_to_be_checked"
    And it is counted in no "waitingToBeCheckedCount" while hidden

  @sad @AC-7.1
  Scenario: A failed posting queued by "Check again" that ages past 60 days before its call returns to failed
    Given the Job Posting "Senior Frontend Engineer at Acme" posted 2026-08-25 WAT had status "evaluation_failed" with failure kind "timed_out"
    And it was queued by "Check again" at 2026-10-24T23:58:00+01:00
    When the worker reaches it at 2026-10-25T00:01:00+01:00
    Then the model gateway fake recorded no call for it
    And its status is "evaluation_failed" with failure kind "timed_out"

  @sad @AC-7.1
  Scenario: A not-checked posting queued by "Check again" that ages past 60 days before its call returns to not checked
    Given the Job Posting "Senior Frontend Engineer at Acme" posted 2026-08-25 WAT had status "not_checked"
    And it was queued by "Check again" at 2026-10-24T23:58:00+01:00
    When the worker reaches it at 2026-10-25T00:01:00+01:00
    Then the model gateway fake recorded no call for it
    And its status is "not_checked"

  @sad @AC-7.1 @AC-7.10
  Scenario: A posting returned to not checked counts toward "Check again" again once it is visible
    Given the dated Job Posting "Senior Data Engineer at Initech" with role family "data_ml" was queued by "Check again" from "not_checked"
    And a Job criteria save hid it before the worker reached it, so it returned to "not_checked"
    When the Candidate checks "Data and ML" and saves the Job criteria section
    And opens the Job Postings page
    Then "Senior Data Engineer at Initech" is listed only on the All tab with the "Not checked yet" state
    And the "Check again" count includes it

  @sad @AC-7.1
  Scenario: A skipped evaluation of a hidden posting leaves an earlier failure kind unchanged
    Given the dated Job Posting "Senior Data Engineer at Initech" with role family "data_ml" has status "evaluation_failed" with failure kind "provider_error"
    And it was queued for evaluation while "data_ml" was targeted
    When the Candidate unchecks "Data and ML" and saves before the worker reaches it
    And the worker reaches it
    Then its status is "evaluation_failed" with failure kind "provider_error"

  # ── Concurrent / race ───────────────────────────────────────

  @AC-7.1
  Scenario: A model call already in flight when its posting becomes hidden finishes and its verdict is recorded
    Given the model call for the dated Job Posting "Senior Data Engineer at Initech" with role family "data_ml" is in flight
    When the Candidate unchecks "Data and ML" and saves the Job criteria section
    And the model call returns an eligible strong-Match verdict
    Then the verdict is recorded and the posting's status is "ranked"
    And the spend for that call is recorded
    And the posting is hidden as off-target

  @AC-7.1
  Scenario: A model call in flight whose posting ages past 60 days at midnight records its verdict
    Given the model call for the Job Posting "Senior Frontend Engineer at Acme" posted 2026-08-25 WAT started at 2026-10-24T23:59:50+01:00
    When the call returns at 2026-10-25T00:00:05+01:00 with an eligible strong-Match verdict
    Then the posting's status is "ranked"
    And the posting is hidden as older than 60 days

  # ── No live calls (AC-7.8) ──────────────────────────────────

  @happy @AC-7.8
  Scenario: The epic's test suites make no live Anthropic call and record no real spend
    Given the test environment has no real Anthropic key
    When every test and verification step of this epic runs
    Then every model call goes to the model gateway fake
    And no request reaches the Anthropic API host
    And no real spend is recorded

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   15  (15 automated, 0 @manual) — 2 Scenario Outlines
# Path coverage:     happy, sad, concurrent
# Gaps:              None.
# ─────────────────────────────────────────────────────────────────────
