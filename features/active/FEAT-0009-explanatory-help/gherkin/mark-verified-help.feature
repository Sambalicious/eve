# Source: EPIC-0009 prd.md, user stories 1, 2, 6; acceptance criteria AC-1 to AC-4, AC-14 (dialog layering).
# Content requirements: prd.md "S1. Mark verified dialog". Layout and interaction: design-spec.md S1 and HelpPopover.
#
# Copy is not written yet. Steps name strings by the design-spec.md copy slot keys:
#   C-EH-VERIFY-DESC            Dialog description under the title (the dialog's accessible description).
#   C-EH-VERIFY-WHY-TRIGGER-SR  Accessible name of the dialog's one (i) trigger; starts with "Why".
#   C-EH-VERIFY-WHY-TITLE       Title that labels the (i) popover.
#   C-EH-VERIFY-WHY-P1, -P2     The "why" paragraphs.
#   C-EH-VERIFY-WHY-EXAMPLES    Lead-in for the basis examples.
#   C-EH-VERIFY-WHY-EX-1..EX-3  Three example basis formats.
#   C-EH-VERIFY-WHY-NOTE        Disclaimer note, last in the popover body.
#   C-EH-VERIFY-BASIS-HELP      Help line under the basis field, with one short example.
#   C-EH-POPOVER-CLOSE          Accessible name of the popover's close button.
# Existing strings reused verbatim (unchanged): title "Mark verified: {board}", labels "Verification date" and
#   "Basis for permitted use", "(Required)", C-VAL-SRC-1 "Enter the verification date." and
#   "Enter the basis for permitted use.", buttons "Cancel" and "Mark verified".
#
# Fixtures (shared/testing/discovery-api.ts draftSources): Himalayas and Remote OK verified 2026-10-19;
#   Remotive unavailable (needs written permission); We Work Remotely not verified. Today in WAT is 2026-10-30.
# Candidate: "ada@example.com" (Operator), signed in.
# Who else can see a recorded basis is not asserted anywhere (PRD Q2, the Architect confirms).

Feature: Mark verified dialog explains why verification is needed and what to write as the basis
  As a Candidate
  I want the Mark verified dialog to say why verification is needed and what to put as the basis
  So that I understand what I am confirming before Eve reads a remote-job board

  Background:
    Given "ada@example.com" is signed in
    And today in WAT is 2026-10-30
    And the Remote-job board "We Work Remotely" is not verified

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-1
  Scenario Outline: The dialog shows its description under the title however it is opened
    Given she is on the Job Sources page
    When she opens the Mark verified dialog for "We Work Remotely" from <entry point>
    Then the dialog named "Mark verified: We Work Remotely" shows the text of C-EH-VERIFY-DESC directly under its title
    And the dialog's accessible description is the text of C-EH-VERIFY-DESC

    Examples:
      | entry point                                                         |
      | the row's "Mark verified" button                                    |
      | the "Mark verified" action that follows the revised C-SRC-3 refusal |

  @happy @ac-1
  Scenario: The description is the same for an already verified board
    Given she is on the Job Sources page
    When she opens the Mark verified dialog for "Himalayas"
    Then the dialog named "Mark verified: Himalayas" shows the text of C-EH-VERIFY-DESC under its title

  @happy @ac-1 @ac-4
  Scenario: Opening the dialog still puts focus on the date field
    Given she is on the Job Sources page
    When she opens the Mark verified dialog for "We Work Remotely"
    Then focus is on the "Verification date" field
    And the button named by C-EH-VERIFY-WHY-TRIGGER-SR does not have focus

  @happy @ac-2
  Scenario: The basis help line is visible without any interaction
    Given she is on the Job Sources page
    When she opens the Mark verified dialog for "We Work Remotely"
    Then the text of C-EH-VERIFY-BASIS-HELP is visible directly under the "Basis for permitted use" field
    And the text of C-EH-VERIFY-BASIS-HELP contains at least one example basis
    And the "Basis for permitted use" field's accessible description is the text of C-EH-VERIFY-BASIS-HELP

  @happy @ac-2
  Scenario: After a missing-basis error the field is described by both the help line and the error
    Given the Mark verified dialog for "We Work Remotely" is open with the date "2026-10-30" and an empty basis
    When she activates "Mark verified" in the dialog
    Then "Enter the basis for permitted use." is shown below the text of C-EH-VERIFY-BASIS-HELP
    And the "Basis for permitted use" field's accessible description contains the text of C-EH-VERIFY-BASIS-HELP followed by "Enter the basis for permitted use."
    And the text of C-EH-VERIFY-BASIS-HELP stays visible

  @happy @ac-1 @ac-2
  Scenario: The trigger's name is not part of the dialog description or the basis description
    Given the Mark verified dialog for "We Work Remotely" is open
    Then the dialog's accessible description does not contain the text of C-EH-VERIFY-WHY-TRIGGER-SR
    And the "Basis for permitted use" field's accessible description does not contain the text of C-EH-VERIFY-WHY-TRIGGER-SR

  @happy @ac-3
  Scenario: The dialog has exactly one (i) trigger, placed after the description
    Given she is on the Job Sources page
    When she opens the Mark verified dialog for "We Work Remotely"
    Then the dialog contains exactly one button whose name is the text of C-EH-VERIFY-WHY-TRIGGER-SR
    And that name starts with "Why"
    And the button follows the text of C-EH-VERIFY-DESC in reading order
    And the button reports that it is collapsed

  @happy @ac-3
  Scenario: Activating the (i) trigger opens the "why" with three basis examples
    Given the Mark verified dialog for "We Work Remotely" is open
    When she activates the button named by C-EH-VERIFY-WHY-TRIGGER-SR
    Then content labelled by the text of C-EH-VERIFY-WHY-TITLE opens
    And it shows, in order, C-EH-VERIFY-WHY-P1, C-EH-VERIFY-WHY-P2, C-EH-VERIFY-WHY-EXAMPLES, a list of C-EH-VERIFY-WHY-EX-1, C-EH-VERIFY-WHY-EX-2 and C-EH-VERIFY-WHY-EX-3, and C-EH-VERIFY-WHY-NOTE
    And the button reports that it is expanded

  @happy @ac-3 @ac-14
  Scenario Outline: Closing the popover keeps the typed date and basis and leaves the dialog open
    Given the Mark verified dialog for "We Work Remotely" is open
    And she has set the date to "2026-10-28"
    And she has typed the basis "Terms page section 4 allows API use with credit"
    And she has opened the popover named by C-EH-VERIFY-WHY-TITLE
    When she closes the popover by <close action>
    Then the popover is closed
    And the "Verification date" field shows "2026-10-28"
    And the "Basis for permitted use" field contains exactly "Terms page section 4 allows API use with credit"
    And the dialog named "Mark verified: We Work Remotely" is still open

    Examples:
      | close action                                                    |
      | pressing Escape                                                 |
      | activating the button named by C-EH-POPOVER-CLOSE               |
      | clicking inside the dialog outside the popover                  |
      | tapping inside the dialog outside the popover                   |
      | activating the button named by C-EH-VERIFY-WHY-TRIGGER-SR again |

  @happy @ac-14
  Scenario: Escape inside the popover closes only the popover and returns focus to the trigger
    Given the Mark verified dialog for "We Work Remotely" is open
    And she has typed the basis "Written permission email from support, 2026-10-27"
    And she has opened the popover named by C-EH-VERIFY-WHY-TITLE
    When she presses Escape
    Then the popover is closed
    And the dialog named "Mark verified: We Work Remotely" is still open
    And focus is on the button named by C-EH-VERIFY-WHY-TRIGGER-SR

  @happy @ac-14
  Scenario: With the popover closed, Escape closes the dialog as before
    Given the Mark verified dialog for "We Work Remotely" is open
    And she has opened and then closed the popover named by C-EH-VERIFY-WHY-TITLE
    When she presses Escape
    Then the dialog named "Mark verified: We Work Remotely" is closed
    And "We Work Remotely" stays "Not verified"
    And no verification request is sent

  @happy @ac-4
  Scenario: Submitting after reading the help sends exactly the date and the trimmed basis
    Given the Mark verified dialog for "We Work Remotely" is open
    And she has opened and closed the popover named by C-EH-VERIFY-WHY-TITLE
    When she sets the date to "2026-10-28"
    And she types the basis "  Terms page section 4 allows API use with credit  "
    And she activates "Mark verified" in the dialog
    Then exactly one verification request is sent for "weworkremotely"
    And its body is exactly { verifiedOn: "2026-10-28", basis: "Terms page section 4 allows API use with credit" }
    And the row shows "Verified 28 Oct 2026: Terms page section 4 allows API use with credit"

  @happy @ac-4
  Scenario: Submitting with the popover still open sends the same request
    Given the Mark verified dialog for "We Work Remotely" is open with the date "2026-10-28" and the basis "API policy page allows public feed use"
    And she has opened the popover named by C-EH-VERIFY-WHY-TITLE
    When she activates "Mark verified" in the dialog
    Then exactly one verification request is sent with body { verifiedOn: "2026-10-28", basis: "API policy page allows public feed use" }

  # ── Validation (unchanged behaviour) ────────────────────────

  @validation @ac-4
  Scenario Outline: Required-field errors and focus order are unchanged
    Given the Mark verified dialog for "We Work Remotely" is open
    And the date field holds "<date>" and the basis field holds "<basis>"
    When she activates "Mark verified" in the dialog
    Then the errors shown are <errors>
    And focus is on the "<focused>" field
    And no verification request is sent

    Examples:
      | date       | basis           | errors                                                                  | focused                 |
      |            |                 | "Enter the verification date." and "Enter the basis for permitted use." | Verification date       |
      |            | Terms section 4 | "Enter the verification date." only                                     | Verification date       |
      | 2026-10-28 |                 | "Enter the basis for permitted use." only                               | Basis for permitted use |
      | 2026-10-28 | "   "           | "Enter the basis for permitted use." only                               | Basis for permitted use |

  @validation @ac-4
  Scenario: The existing Mark verified test passes unmodified
    Given the existing test "Mark verified requires both fields, then records the date and basis" in apps/web/src/app/__tests__/job-sources.test.tsx
    When the web test suite runs on the candidate
    Then that test passes
    And its lines 122 to 145 are unchanged from origin/main 91109b4

  @validation @ac-3
  Scenario: Opening the popover while errors are shown keeps the errors and the typed values
    Given the Mark verified dialog for "We Work Remotely" is open with the date "2026-10-28" and an empty basis
    And she has activated "Mark verified" so "Enter the basis for permitted use." is shown
    When she opens and then closes the popover named by C-EH-VERIFY-WHY-TITLE
    Then "Enter the basis for permitted use." is still shown
    And the "Verification date" field shows "2026-10-28"
    And no verification request has been sent

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-4
  Scenario Outline: The basis length limit is unchanged at 2,000 characters
    Given the Mark verified dialog for "We Work Remotely" is open with the date "2026-10-28"
    When she enters a basis of <entered> characters
    Then the "Basis for permitted use" field holds <held> characters
    And the text of C-EH-VERIFY-BASIS-HELP stays visible

    Examples:
      | entered | held |
      | 1       | 1    |
      | 2000    | 2000 |
      | 2001    | 2000 |

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-3
  Scenario: Opening and closing the popover five times leaves one trigger and unchanged fields
    Given the Mark verified dialog for "We Work Remotely" is open
    And she has typed the basis "API policy page, public feed allowed"
    When she opens and closes the popover named by C-EH-VERIFY-WHY-TITLE five times
    Then the dialog still contains exactly one button named by C-EH-VERIFY-WHY-TRIGGER-SR
    And at most one popover labelled by C-EH-VERIFY-WHY-TITLE is present
    And the "Basis for permitted use" field contains exactly "API policy page, public feed allowed"

  @duplicate @ac-1
  Scenario: Reopening the dialog shows the help again with the popover closed
    Given she opened the Mark verified dialog for "We Work Remotely", opened its popover and then activated "Cancel"
    When she opens the Mark verified dialog for "We Work Remotely" again
    Then the texts of C-EH-VERIFY-DESC and C-EH-VERIFY-BASIS-HELP are shown
    And the button named by C-EH-VERIFY-WHY-TRIGGER-SR reports that it is collapsed

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-3
  Scenario: A failed save keeps the help and the typed values
    Given the Mark verified dialog for "We Work Remotely" is open with the date "2026-10-28" and the basis "Terms section 4"
    And the verification request will fail with a server error
    When she activates "Mark verified" in the dialog
    Then the existing failure feedback is shown
    And the texts of C-EH-VERIFY-DESC and C-EH-VERIFY-BASIS-HELP are still shown
    And the "Basis for permitted use" field contains exactly "Terms section 4"

  # ── Permission / Empty state / Concurrent ───────────────────
  # Permission: the dialog is reachable only on the authenticated Job Sources page; see help-accessibility-and-invariants.feature.
  # Empty state: Remotive (unavailable) has no "Mark verified" button, so no dialog; see job-sources-help.feature.
  # Concurrent: not applicable; the help is static text with no shared state.

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   20  (20 automated, 0 @manual)
# Path coverage:     happy, validation, boundary, duplicate, sad; permission, empty-state, concurrent noted
# Gaps:              None for AC-1 to AC-4 (AC-14 dialog layering also covered here)
# ─────────────────────────────────────────────────────────────────────
