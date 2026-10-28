# Source: EPIC-0006 prd.r2.md — User story 9; Acceptance criterion AC-7.7
# r2 tenancy (prd.r2): "the Candidate" is the session Candidate, the Operator Ada unless a scenario names another.
#   Posting facts (title, role family, seniority marker, posted date) are shared; Job criteria, status and counts
#   belong to each Candidate. Cross-Candidate cases live in per-candidate-tenancy.feature. Copy: copy-deck.md keys.
# Current lines (apps/web/src/entities/job-posting/model/copy.ts evaluationFailureLine) end provider_error,
#   invalid_output and timed_out with "Paste the link again later." This epic removes that phrase everywhere.
# The PRD example for provider_error is "Not checked: Anthropic didn't answer. Use Check again on Job Postings to retry."
#   r2: final text is copy-deck.md "Posting status and failure lines" (posting.failure.<kind>). Scenarios assert the
#   phrase is gone, "Check again" is named as the retry for the three transient kinds, and the cause is named for the
#   four precondition kinds; the provider_error line is quoted exactly.
# Unless stated: the posting is visible (dated 2026-10-20, target family) and today in WAT is 2026-10-24.

Feature: Failure lines name the action that actually retries a check
  As the Candidate
  I want a failed posting's message to tell me the action that retries it
  So that I am not told to paste a link Eve will not re-check

  Background:
    Given today in WAT is 2026-10-24
    And the Candidate's Job criteria are the EPIC-0006 defaults
    And the Candidate is signed in to the dashboard with their Google account

  # ── Happy path ──────────────────────────────────────────────

  @happy @AC-7.7
  Scenario Outline: Transient failure lines name "Check again" as the retry
    Given the visible Job Posting "Senior Frontend Engineer at Globex" has status "evaluation_failed" with failure kind "<kind>"
    When the Candidate views <place>
    Then the failure line names "Check again" as the way to retry
    And the failure line does not contain "Paste the link again later"

    Examples:
      | kind           | place                     |
      | provider_error | its All tab row           |
      | provider_error | its detail page           |
      | invalid_output | its All tab row           |
      | invalid_output | its detail page           |
      | timed_out      | its All tab row           |
      | timed_out      | its detail page           |

  @happy @AC-7.7
  Scenario: The provider_error line follows the PRD example
    Given the visible Job Posting "Senior Frontend Engineer at Globex" has status "evaluation_failed" with failure kind "provider_error"
    When the Candidate views its All tab row
    Then the failure line reads "Not checked: Anthropic didn't answer. Use Check again on Job Postings to retry." (posting.failure.provider_error)

  @happy @AC-7.7
  Scenario Outline: Precondition failure lines name the cause
    Given the visible Job Posting "Senior Frontend Engineer at Globex" has status "evaluation_failed" with failure kind "<kind>"
    When the Candidate views its All tab row
    Then the failure line names the cause "<cause>"
    And the failure line does not contain "Paste the link again later"

    Examples:
      | kind                | cause                                        |
      | not_configured      | the Anthropic API key isn't set on the server |
      | not_approved        | Anthropic isn't approved yet                 |
      | no_career_profile   | the Career Profile isn't approved            |
      | posting_unavailable | the posting couldn't be read                 |

  @happy @AC-7.7
  Scenario: The not_configured line does not imply the Candidate can fix it in the dashboard
    Given the visible Job Posting "Senior Frontend Engineer at Globex" has status "evaluation_failed" with failure kind "not_configured"
    When the Candidate views its All tab row
    Then the failure line names a server-side setup step
    And it offers no dashboard action or link that claims to configure the key

  @happy @AC-7.7
  Scenario: No failure line anywhere in the product says "Paste the link again later"
    Given one visible Job Posting exists for each of the seven failure kinds
    When the Candidate views every Job Postings row, card and detail page
    Then the phrase "Paste the link again later" appears nowhere
    And the web copy catalogue holds no string containing "Paste the link again later"

  # r6 (Q3-3, PROPOSAL P18): the daily summary's failure list holds only Application document failures.
  #   It never lists posting evaluation failures, and AC-3.10 adds no new summary line, so failure lines
  #   appear only on the dashboard.
  @happy @AC-7.7 @AC-3.10
  Scenario: The daily summary lists no posting evaluation failure
    Given on WAT day "2026-10-24" the visible Job Posting "Senior Frontend Engineer at Globex" failed with failure kind "timed_out"
    And no Application failed on WAT day "2026-10-24"
    When that day's daily summary is sent
    Then its failure list holds no entry for "Senior Frontend Engineer at Globex"
    And the summary does not contain "Paste the link again later"

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   6  (6 automated, 0 @manual) — 2 Scenario Outlines
# Path coverage:     happy
# Gaps:              None for text (copy-deck keys). r6 (P18): the daily summary lists no posting evaluation
#                    failure, so it carries no failure line.
# ─────────────────────────────────────────────────────────────────────
