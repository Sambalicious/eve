# Source: EPIC-0009 prd.md, user story 3; acceptance criteria AC-5 to AC-8. Owner decision on PRD Q1: revise the
#   refused-Enable message C-SRC-3 in place (one message, not two). Layout: design-spec.md S2.
#
# Copy slot keys (design-spec.md):
#   C-EH-SRC-HELP            Always-visible help line for the Remote-job boards section.
#   C-EH-SRC-WHY-TRIGGER-SR  Accessible name of the section's one (i) trigger; starts with "Why".
#   C-EH-SRC-WHY-TITLE       Title that labels the section popover.
#   C-EH-SRC-WHY-P1          The reason in more depth.
#   C-EH-SRC-WHY-P2          What happens after verification: you can enable the board; discovery reads it daily at 08:00 WAT.
#   C-EH-SRC-WHY-NOTE        Disclaimer note, last in the body.
#   C-SRC-3 (revised)        Refused-Enable message: what to do plus why, then the existing "Mark verified" action.
#   C-EH-POPOVER-CLOSE       Accessible name of the popover's close button.
# The old C-SRC-3 text "Verify this Job Source for permitted use before enabling it." is no longer shown in the UI.
# The API keeps its job_source_not_verified message unchanged (AC-18): the page shows the revised C-SRC-3 for both
#   the browser-side refusal and the backend's job_source_not_verified refusal, as it shows C-SRC-3 for both today.
#
# Fixtures (draftSources): Himalayas verified 2026-10-19 "Terms clauses 30A and 113 allow API use with credit.";
#   Remote OK verified 2026-10-19 "API terms allow use with a link back."; Remotive unavailable with reason
#   "Remotive's terms (section 8) require written permission for automated access. The Candidate must obtain it first.";
#   We Work Remotely not verified.
# Candidate: "ada@example.com" (Operator), signed in.

Feature: Job Sources explains why a remote-job board must be verified before it can be enabled
  As a Candidate
  I want Job Sources to say why an unverified board cannot be enabled
  So that a refusal does not surprise me

  Background:
    Given "ada@example.com" is signed in
    And the Job Sources data has the draftSources fixture

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-5
  Scenario: The Remote-job boards section shows one help line under its heading
    When she opens the Job Sources page
    Then the "Remote-job boards" section shows the text of C-EH-SRC-HELP directly under its heading
    And the text of C-EH-SRC-HELP appears exactly once on the page
    And it is visible without any interaction

  @happy @ac-6
  Scenario: The section has exactly one (i) trigger, not one per row
    When she opens the Job Sources page
    Then the "Remote-job boards" section contains exactly one button whose name is the text of C-EH-SRC-WHY-TRIGGER-SR
    And that name starts with "Why"
    And none of the rows "Himalayas", "Remote OK", "Remotive" and "We Work Remotely" contains that button
    And the button follows the text of C-EH-SRC-HELP in reading order
    And the button is outside the "Remote-job boards" heading

  @happy @ac-6
  Scenario: The section popover gives the reason and what happens after verification
    Given she is on the Job Sources page
    When she activates the button named by C-EH-SRC-WHY-TRIGGER-SR
    Then content labelled by the text of C-EH-SRC-WHY-TITLE opens
    And it shows, in order, C-EH-SRC-WHY-P1, C-EH-SRC-WHY-P2 and C-EH-SRC-WHY-NOTE
    And the button reports that it is expanded

  @happy @ac-7
  Scenario: Enabling an unverified board is refused with the revised reason and the Mark verified action
    Given she is on the Job Sources page
    When she toggles "Enabled" on the "We Work Remotely" row
    Then the "We Work Remotely" row shows an alert with the text of C-SRC-3 (revised) followed by the action "Mark verified"
    And the "Enabled" switch on the "We Work Remotely" row is off
    And the switch's accessible description is the alert's text
    And no request is sent

  @happy @ac-7
  Scenario: The backend's job_source_not_verified refusal shows the same revised message
    Given she is on the Job Sources page
    And enabling "Remote OK" will be refused by the server with job_source_not_verified
    When she toggles "Enabled" on the "Remote OK" row
    Then the "Remote OK" row shows an alert with the text of C-SRC-3 (revised) followed by the action "Mark verified"
    And the switch on the "Remote OK" row is described by that alert

  @happy @ac-7
  Scenario: The refusal's "Mark verified" action opens the dialog for that board
    Given she has toggled "Enabled" on the "We Work Remotely" row and the revised C-SRC-3 alert is shown
    When she activates "Mark verified" in the alert
    Then the dialog named "Mark verified: We Work Remotely" opens
    And it shows the text of C-EH-VERIFY-DESC

  @happy @ac-7
  Scenario: After verifying, the board can be enabled and the refusal is gone
    Given she has toggled "Enabled" on the "We Work Remotely" row and the revised C-SRC-3 alert is shown
    And she has marked "We Work Remotely" verified on "2026-10-28" with the basis "API policy page allows public feed use"
    When she toggles "Enabled" on the "We Work Remotely" row
    Then the "Enabled" switch on the "We Work Remotely" row is on
    And the "We Work Remotely" row shows no refusal alert

  @happy @ac-8
  Scenario Outline: Existing row states render the same text as before
    When she opens the Job Sources page
    Then the "<board>" row shows "<text>"

    Examples:
      | board            | text                                                                                                             |
      | Himalayas        | Verified 19 Oct 2026: Terms clauses 30A and 113 allow API use with credit.                                       |
      | Remote OK        | Verified 19 Oct 2026: API terms allow use with a link back.                                                      |
      | Remotive         | Remotive's terms (section 8) require written permission for automated access. The Candidate must obtain it first. |
      | We Work Remotely | Not verified                                                                                                     |

  @happy @ac-8
  Scenario: Row labels and controls are unchanged
    When she opens the Job Sources page
    Then every row shows the type "Remote-job board"
    And the rows "Himalayas", "Remote OK" and "We Work Remotely" each have a "Mark verified" button and an "Enabled" switch
    And the "Remotive" row has neither a "Mark verified" button nor an "Enabled" switch

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-7
  Scenario: The revised refusal replaces the old message rather than adding a second one
    Given she is on the Job Sources page
    When she toggles "Enabled" on the "We Work Remotely" row
    Then the "We Work Remotely" row shows exactly one alert
    And the page does not show "Verify this Job Source for permitted use before enabling it."

  @sad @ac-6 @ac-7
  Scenario: The section popover and a refusal can be shown together without losing either
    Given she has toggled "Enabled" on the "We Work Remotely" row and the revised C-SRC-3 alert is shown
    When she activates the button named by C-EH-SRC-WHY-TRIGGER-SR
    Then the popover labelled by C-EH-SRC-WHY-TITLE is open
    And the revised C-SRC-3 alert is still shown on the "We Work Remotely" row

  @sad @ac-5
  Scenario: While Job Sources data is loading or failed, the existing loading and error states are unchanged
    Given the Job Sources data will fail to load
    When she opens the Job Sources page
    Then the existing load error is shown
    And no popover is open

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-7
  Scenario: The revised C-SRC-3 fits within two lines at 375px
    Given the viewport is 375px wide
    And she is on the Job Sources page
    When she toggles "Enabled" on the "We Work Remotely" row
    Then the alert text and its "Mark verified" action span at most two lines
    And the page has no horizontal scroll

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-7
  Scenario: Only one refusal is shown at a time when two unverified boards are refused in turn
    Given "Remote OK" is also not verified
    And she is on the Job Sources page
    When she toggles "Enabled" on the "We Work Remotely" row
    And she toggles "Enabled" on the "Remote OK" row
    Then only the "Remote OK" row shows the revised C-SRC-3 alert
    And the "We Work Remotely" switch has no accessible description from a refusal

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-7
  Scenario: Toggling an unverified board twice shows one refusal and sends nothing
    Given she is on the Job Sources page
    When she toggles "Enabled" on the "We Work Remotely" row twice
    Then the "We Work Remotely" row shows exactly one revised C-SRC-3 alert
    And no request is sent

  # ── Empty state ─────────────────────────────────────────────

  @empty @ac-5 @ac-6
  Scenario: With every board verified the help line and trigger still show
    Given every available Remote-job board is verified
    When she opens the Job Sources page
    Then the text of C-EH-SRC-HELP is shown under "Remote-job boards"
    And exactly one button named by C-EH-SRC-WHY-TRIGGER-SR is shown

  # ── Permission / Concurrent ─────────────────────────────────
  # Permission: Job Sources is an authenticated route; see help-accessibility-and-invariants.feature.
  # Concurrent: not applicable; the help is static text.

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   16  (16 automated, 0 @manual)
# Path coverage:     happy, sad, validation, boundary, duplicate, empty-state; permission, concurrent noted
# Gaps:              None for AC-5 to AC-8
# ─────────────────────────────────────────────────────────────────────
