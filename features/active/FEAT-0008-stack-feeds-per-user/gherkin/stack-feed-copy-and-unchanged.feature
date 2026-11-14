# Source: EPIC-0008 prd.md — User story 1 and owner decision D12; Acceptance criteria 7.1-7.3, 8.1, and the
#   non-goal "Changing Hiring Alert feeds, Hiring posts or hiring_feed_verification in any way".
# Terms, people and copy rule: see stack-feed-own-record.feature header.
# Banned wording on Stack posts surfaces (AC 7.1), matched case-insensitively (provisional GH-2):
#   "Operator", "the person who runs your Eve", "the person who runs Eve", "admin", "administrator",
#   "shared record", "shared verification", "shared with Hiring", "on behalf of", "owner", "team", "installation",
#   "Job Source" (C-SP-VERIFY-WHY's shared-catalog comparison, OD-D8), and any wording that someone else
#   "confirms", "approves", "validates" or "enables" the Candidate's feeds. The words "confirm", "approve",
#   "validate" and "enable" are banned only where their subject is a person other than the Candidate.
# Stack posts surfaces: the Stack posts page (search links, Alert feeds, Posts), the verification dialog, every
#   Stack posts toast and field or form error, the posts empty states, the 409 alert_feeds_not_verified message,
#   and the Stack posts parts of the daily summary email (HTML and plain text).
# Slot keys follow ../design-spec.md. The EPIC-0008 Copywriter deck decides the final strings; the not-recorded
#   meaning (AC 7.2) is asserted by slot. The design spec's own banned list (owner, team, shared, installation)
#   is added to GH-2 below for the slots it names.

Feature: Stack posts wording names no one else, and everything else is unchanged
  As a Candidate
  I want the Stack posts screens and emails to speak only about my own check
  So that I never think someone else must approve my feeds

  Background:
    Given EPIC-0008 has shipped

  # ── Banned wording (AC 7.1, 7.3) ────────────────────────────

  @permission @ac-7.1 @ac-7.3
  Scenario Outline: No Stack posts surface names another person or a shared record
    Given "<candidate>" <state>
    When she <action>
    Then no visible text and no accessible name on that surface contains the banned wording

    Examples:
      | candidate        | state                                                    | action                                                                   |
      | bola@example.com | has no Stack posts record of her own                     | opens the Stack posts page                                               |
      | bola@example.com | has no Stack posts record of her own                     | opens the dialog from "Record permitted use"                              |
      | bola@example.com | has no Stack posts record of her own                     | saves a dialog with the date 2026-10-25 and an empty basis               |
      | bola@example.com | has no Stack posts record of her own                     | saves her record and reads the success toast                             |
      | bola@example.com | has her own Stack posts record                           | opens the Stack posts page and the dialog from "Update"     |
      | bola@example.com | has no Stack posts record of her own and no Stack posts  | reads the "Posts" section empty state                                    |
      | bola@example.com | has the Stack posts page open from stale data with no record | submits a feed registration and reads the refusal                    |
      | ada@example.com  | has no Stack posts record of her own                     | opens the Stack posts page                                               |
      | ada@example.com  | has her own Stack posts record                           | opens the Stack posts page and the dialog from "Update"     |

  @permission @ac-7.1
  Scenario: The 409 alert_feeds_not_verified message names no other person or shared record
    Given "bola@example.com" has no Stack posts record of her own
    When a client in her session sends a Stack posts Alert feed registration with a valid CSRF token
    Then the response is 409 "alert_feeds_not_verified"
    And its message does not contain the banned wording
    And its message tells her to record her own permitted-use check

  @permission @ac-7.1
  Scenario Outline: The Stack posts parts of the daily summary name no other person or shared record
    Given "ada@example.com" <state>
    When her daily summary is rendered
    Then neither the HTML nor the plain-text Stack posts section contains the banned wording

    Examples:
      | state                                                                |
      | has her own Stack posts record, 2 new Stack posts and a failing feed |
      | has her own Stack posts record and no new Stack posts                |
      | has no Stack posts record of her own                                 |

  @permission @ac-7.1
  Scenario: The Stack posts copy object holds no banned wording
    Given the built Stack posts copy strings for the page, dialog, toasts, errors and empty states
    When each string is checked against the banned wording
    Then none matches

  @permission @ac-7.1
  Scenario: The Stack posts Alert feeds section has no control or link that points to another person or the Hiring record
    Given "bola@example.com" has no Stack posts record of her own
    When she opens the Stack posts page
    Then no control in the "Alert feeds" section links to the Hiring view's permitted-use panel
    And no control offers to ask, notify or request anyone

  # ── Not-recorded state (AC 7.2) ─────────────────────────────

  @empty-state @ac-7.2
  Scenario: The not-recorded state says she has not recorded her own check and offers the record action
    Given "bola@example.com" has no Stack posts record of her own
    When she opens the Stack posts page
    Then the "Alert feeds" section shows the not-recorded title C-SP-VERIFY-MISSING-TITLE, which says she has not yet recorded her own permitted use
    And its body C-SP-VERIFY-MISSING-BODY addresses her as the one who records the check
    And it offers the filled record action C-SP-VERIFY-MISSING-ACTION "Record permitted use", enabled for her
    And the registration form is unavailable
    And none of the retired slots C-SP-VERIFY-SOURCE, C-SP-VERIFY-NONE, C-SP-VERIFY-DONE, C-SP-VERIFY-WHY, C-SP-VERIFY-RECORD or C-SP-VERIFY-ACTION is shown

  @empty-state @ac-7.2
  Scenario: The Posts empty state before her own record points to her own record action
    Given "bola@example.com" has no Stack posts record of her own and no Stack posts
    When she opens the Stack posts page
    Then the "Posts" section shows the unverified empty state (C-SP-POSTS-EMPTY-UNVERIFIED-TITLE and -BODY)
    And its title says the posts start after she records permitted use
    And its body does not say "then add a feed"
    And its link "Go to Alert feeds" (C-SP-POSTS-EMPTY-UNVERIFIED-ACTION) moves focus to the "Alert feeds" heading
    And the page shows exactly one "Record permitted use" control

  @permission @ac-7.1
  Scenario: The global pause note does not tell an invitee to resume automation
    Given the global pause is on
    And "bola@example.com" has her own Stack posts record
    When she opens the Stack posts page
    Then the "Alert feeds" section shows the pause note C-SP-PAUSED
    And it says reads restart at the next scheduled time after automation resumes
    And it does not say "after you resume automation"

  @happy @ac-7.1 @r2
  Scenario Outline: The Alert feeds and Hiring Alert feeds pause notes follow the header pause control without a reload
    Given <before>
    And "ada@example.com" (Operator) has her own Stack posts record and her own Hiring record
    And she is on the <view> of the Stack posts page
    When she <action> from the header pause control
    Then the <section> section <after> without a page reload, focus change or navigation
    And the note agrees with the header pause control

    Examples:
      | before                  | view             | action                                     | section              | after                                      |
      | the global pause is off | Stack posts view | pauses automation                          | "Alert feeds"        | shows the pause note C-SP-PAUSED           |
      | the global pause is on  | Stack posts view | resumes automation and confirms the resume | "Alert feeds"        | no longer shows the pause note C-SP-PAUSED |
      | the global pause is off | Hiring view      | pauses automation                          | "Hiring Alert feeds" | shows the pause note C-HP-PAUSED           |
      | the global pause is on  | Hiring view      | resumes automation and confirms the resume | "Hiring Alert feeds" | no longer shows the pause note C-HP-PAUSED |

  @permission @ac-7.2
  Scenario: The Operator and an invited Candidate without a record see the same not-recorded text and action
    Given neither "ada@example.com" (Operator) nor "bola@example.com" (invited) has a Stack posts record of her own
    When each opens the Stack posts page
    Then both see the same "Alert feeds" text and the same enabled "Record permitted use" action
    And neither sees a disabled record action or a role-specific note

  # ── Outbound, AI and spend unchanged (AC 8.1) ───────────────

  @happy @ac-8.1
  Scenario Outline: Across every Stack posts action the only outbound host is the Google Alerts feed host
    Given outbound requests are recorded
    And "bola@example.com" has her own Stack posts record
    When she <action>
    Then every outbound request went to a URL matching the Google Alerts feed pattern on "www.google.com"
    And no request went to "linkedin.com" or a Google results page

    Examples:
      | action                                                        |
      | records and updates her Stack posts check                     |
      | registers SFEED_B                                             |
      | has her feeds read by the 08:00 WAT run                       |
      | opens the Stack posts page and copies a search link           |

  @happy @ac-8.1
  Scenario: The EPIC-0008 changes call no AI and record no spend
    Given "ada@example.com" and "bola@example.com" each have their own Stack posts record and one Alert feed
    When each saves her record, registers a feed, the 08:00 WAT run reads both and the daily summary is rendered
    Then no AI provider is called
    And no spend is recorded

  @happy @ac-8.1
  Scenario: The outbound allowlist and separation tests pass unchanged
    Given the EPIC-0005 and EPIC-0007 outbound and separation suites
    When they run against the EPIC-0008 candidate
    Then they pass without edits

  # ── Hiring unaffected (non-goal, AC 6.2) ────────────────────

  @happy @ac-6.2
  Scenario: Hiring Alert feed registration still follows only her own Hiring record
    Given "bola@example.com" has her own Stack posts record and no Hiring record of her own
    When a client in her session sends a Hiring Alert feed registration for HFEED_A with a valid CSRF token
    Then the response is 409 "alert_feeds_not_verified"
    And no request was made to HFEED_A

  @happy @ac-6.2
  Scenario: Hiring reads still follow only her own Hiring record
    Given "bola@example.com" has her own Stack posts record, no Hiring record of her own and the Hiring Alert feed HFEED_B stored by a fixture
    When the 08:00 WAT run completes
    Then no request is made to HFEED_B
    And her Hiring read run is recorded as skipped_unverified

  @happy @ac-6.2 @r2
  Scenario: The Hiring permitted-use panel, save and response are unchanged
    Given "bola@example.com" has no Hiring record of her own
    When she opens the Hiring view and records her own Hiring permitted use
    Then the panel shows "You haven't recorded permitted use" before and "Permitted use recorded" after, as in EPIC-0007
    And the toast is "Permitted use saved." (C-HP-VERIFY-SAVED)
    And the Hiring Alert feeds response holds exactly verification, feeds, limit and globalPaused

  @happy @ac-6.2
  Scenario: The EPIC-0008 migration changes no Hiring record, Hiring Alert feed or Hiring post
    Given "ada@example.com" has her own Hiring record, 2 Hiring Alert feeds and 6 Hiring posts
    And "bola@example.com" has no Hiring record and 1 Hiring Alert feed
    When the EPIC-0008 migration runs
    Then every Hiring record, Hiring Alert feed, Hiring read run and Hiring post is unchanged

  @happy @ac-6.2
  Scenario: The EPIC-0007 Hiring suites pass unchanged except the shared-record scenarios EPIC-0008 supersedes
    Given the EPIC-0007 hiring-alert-feeds and daily-summary-hiring suites
    When they run against the EPIC-0008 candidate
    Then every test passes, except those listed as rewritten in the EPIC-0008 test plan
    And the rewritten list contains only tests whose Given or Then names the shared EPIC-0005 record or its Operator-only write

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   18  (18 automated, 0 @manual) — 4 are Scenario Outlines; r2 changed 1 and added 1
#                    (tag @r2, OWN-1 and CR-F1)
# Path coverage:     happy, permission, empty-state
# Gaps:              None for AC 7.1-7.3 and 8.1. Final strings are the Copywriter's; scenarios assert slots and
#                    the banned list, not exact new text.
# ─────────────────────────────────────────────────────────────────────
