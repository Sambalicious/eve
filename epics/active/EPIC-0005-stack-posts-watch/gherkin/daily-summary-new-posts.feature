# Source: EPIC-0005 prd.r1.md — User story 6; Acceptance criteria 8.2, 8.5 (r1, decision D-E5-3)
# r1: A Stack post is "new" in the daily summary when it was first seen after the last daily summary that was
#   actually sent. A disabled, skipped or failed send does not move the boundary. When no summary has ever
#   been sent, "new" means first seen in the 24 hours before the render.
# These scenarios need control over the summary send history, so they have no shared Background with
#   daily-summary.feature, whose Background has a summary was sent at "2026-10-20T20:00:00Z".
# The daily summary renders at 21:00 WAT ("...T20:00:00Z").

Feature: Which Stack posts count as new in the daily summary
  As the Candidate
  I want each daily summary to list the Stack posts I have not been sent yet
  So that no post is hidden by a missed email and the first email is not flooded

  Background:
    Given the daily summary is enabled with NOTIFY_DAILY_SUMMARY_ENABLED=1
    And the Alert feed verification is recorded

  # ── First summary ever ──────────────────────────────────────

  # r1: no summary ever sent -> past 24 hours (D-E5-3)
  @happy @ac-8.2 @ac-8.5
  Scenario: The first summary ever lists posts first seen in the past 24 hours
    Given no daily summary has ever been sent
    And these Stack posts are stored:
      | title         | first seen           |
      | Two days old  | 2026-10-19T20:00:00Z |
      | Yesterday     | 2026-10-20T21:00:00Z |
      | This morning  | 2026-10-21T07:00:00Z |
    When the daily summary is rendered at "2026-10-21T20:00:00Z"
    Then the new posts listed are "This morning", "Yesterday" in that order
    And "Two days old" is not listed
    And the plain-text summary line includes the count 2 of new Stack posts

  # r1: 24-hour window edges (D-E5-3)
  @boundary @ac-8.2
  Scenario Outline: The first summary's 24-hour window edges
    Given no daily summary has ever been sent
    And a Stack post was first seen at "<first seen>"
    When the daily summary is rendered at "2026-10-21T20:00:00Z"
    Then that post is <outcome> as new

    Examples:
      | first seen           | outcome    |
      | 2026-10-20T19:59:59Z | not listed |
      | 2026-10-20T20:00:01Z | listed     |
      | 2026-10-21T19:59:59Z | listed     |

  # r1: a large backlog at deploy still caps at 10 and counts only the 24-hour window (D-E5-3)
  @boundary @ac-8.2 @ac-8.5
  Scenario: A first summary after a long backlog counts only the past 24 hours
    Given no daily summary has ever been sent
    And 300 Stack posts were first seen more than 24 hours before the render
    And 15 Stack posts were first seen in the 24 hours before the render
    When the daily summary is rendered
    Then 10 new posts are listed
    And the remaining-count line shows the count 5
    And the plain-text summary line includes the count 15 of new Stack posts

  # r1: after the first send, the boundary is that send (D-E5-3)
  @happy @ac-8.2
  Scenario: The second summary counts from the first summary's send
    Given no daily summary has ever been sent
    And the daily summary is rendered and sent at "2026-10-21T20:00:00Z"
    And a Stack post "Late" was first seen at "2026-10-21T21:00:00Z"
    And a Stack post "Already sent" was first seen at "2026-10-21T08:00:00Z"
    When the daily summary is rendered at "2026-10-22T20:00:00Z"
    Then the new posts listed are "Late"
    And "Already sent" is not listed

  # ── Missed sends ────────────────────────────────────────────

  # r1: a failed send does not move the boundary (D-E5-3)
  @sad @ac-8.2
  Scenario: Posts from a day whose summary failed to send appear in the next summary
    Given a daily summary was sent at "2026-10-19T20:00:00Z"
    And the daily summary at "2026-10-20T20:00:00Z" was rendered but the send failed
    And a Stack post "Missed" was first seen at "2026-10-20T10:00:00Z"
    And a Stack post "Today" was first seen at "2026-10-21T10:00:00Z"
    When the daily summary is rendered at "2026-10-21T20:00:00Z"
    Then the new posts listed are "Today", "Missed" in that order

  # r1: a disabled period does not move the boundary (D-E5-3)
  @sad @ac-8.2
  Scenario: Posts first seen while the summary was disabled appear in the first summary after it is enabled again
    Given a daily summary was sent at "2026-10-18T20:00:00Z"
    And NOTIFY_DAILY_SUMMARY_ENABLED was not "1" from "2026-10-19" to "2026-10-20"
    And a Stack post "While disabled" was first seen at "2026-10-19T12:00:00Z"
    When the daily summary is rendered at "2026-10-21T20:00:00Z"
    Then "While disabled" is listed as new

  # r1: a send that never happened is not "sent", even if no summary was ever sent before (D-E5-3)
  @sad @ac-8.2
  Scenario: A first summary whose send failed leaves the next summary on the 24-hour rule
    Given no daily summary has ever been sent
    And the daily summary at "2026-10-20T20:00:00Z" was rendered but the send failed
    And a Stack post "Two days old" was first seen at "2026-10-19T22:00:00Z"
    And a Stack post "Recent" was first seen at "2026-10-21T09:00:00Z"
    When the daily summary is rendered at "2026-10-21T20:00:00Z"
    Then the new posts listed are "Recent"
    And "Two days old" is not listed

  # ── Duplicate ───────────────────────────────────────────────

  # r1: a post is new in exactly one sent summary (D-E5-3)
  # r2: copy C-SP-EMAIL-NONE-NEW
  @duplicate @ac-8.2
  Scenario: A post listed in a sent summary is not listed again in the next one
    Given a daily summary was sent at "2026-10-20T20:00:00Z" listing the Stack post "Hooks in practice"
    And no Stack post was first seen after "2026-10-20T20:00:00Z"
    When the daily summary is rendered at "2026-10-21T20:00:00Z"
    Then the "Stack posts" section shows "No new Stack posts."
    And "Hooks in practice" is not listed

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   8  (8 automated, 0 @manual) — 1 is a Scenario Outline
# Path coverage:     happy, sad, boundary, duplicate
# Gaps:              None. Covers D-E5-3: first summary (24 hours), the boundary moving on a real send,
#                    and failed and disabled sends leaving it in place.
# ─────────────────────────────────────────────────────────────────────
