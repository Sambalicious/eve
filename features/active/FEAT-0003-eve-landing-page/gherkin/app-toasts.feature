# Design spec r3 (approved 2026-10-21): F10, Interaction patterns > Toasts, feedback matrix (app rows), Accessibility > Toasts.
# Sonner replaces the Base UI toast app-wide. Call sites and their wording do not change; only the renderer does.
# Fixed strings below come from the app's existing copy (submission-copy.ts, action-failed.ts C-ERR-2).
# New r3 keys app.toast.region_label and app.toast.close_label are written in copy-deck.r3.md; QA reads their text there.
Feature: App-wide toasts
  As a signed-in Candidate
  I want every app notice to look the same, be read out once and go away predictably
  So that I notice what happened without losing my place

  Background:
    Given the Candidate has a valid session
    And the Candidate is on the dashboard at 1280 by 800

  # ── Existing toasts keep their wording ──────────────────────

  @happy
  Scenario Outline: Existing toasts keep their text and trigger
    When <trigger>
    Then one toast shows "<text>" in the <tone> tone

    Examples:
      | trigger                                                          | text                                                  | tone        |
      | approving the Anthropic provider fails                           | Couldn't approve Anthropic. Nothing changed. Try again. | destructive |
      | the Candidate records a Blocked card as a Manual Application     | Recorded as a Manual Application.                     | success     |

  @happy
  Scenario: Every app toast has a close control
    When approving the Anthropic provider fails
    Then the toast has a close control named by app.toast.close_label
    And no toast control is named "Close toast"

  # ── Announcement ────────────────────────────────────────────

  @happy
  Scenario Outline: Toasts are announced once through one polite named region
    When <trigger>
    Then the toast region named app.toast.region_label announces "<text>" politely
    And the text is announced once
    And no other live region announces it

    Examples:
      | trigger                                                      | text                                                  |
      | approving the Anthropic provider fails                       | Couldn't approve Anthropic. Nothing changed. Try again. |
      | the Candidate records a Blocked card as a Manual Application | Recorded as a Manual Application.                     |

  @happy
  Scenario: The app has exactly one app toast region when no dialog is open
    When the dashboard has loaded
    Then the page holds one toast region named by app.toast.region_label

  # ── Timing and dismissal ────────────────────────────────────

  @happy
  Scenario Outline: Timed toasts close on their own after their duration
    When a <tone> toast without an action appears
    Then it is visible <before> after it appears
    And it is gone <after> after it appears

    Examples:
      | tone        | before  | after   |
      | success     | 3.5 s   | 4.5 s   |
      | info        | 3.5 s   | 4.5 s   |
      | warning     | 5.5 s   | 6.5 s   |
      | destructive | 7.5 s   | 8.5 s   |

  @happy
  Scenario: An error toast with an action stays until closed
    Given an app error toast with an action is visible
    When 60 seconds pass
    Then the toast is still visible

  @happy
  Scenario: Hovering a toast holds its timer
    Given the Candidate uses a mouse
    And a success toast appeared 2 seconds ago
    When the pointer rests on the toast for 10 seconds
    Then the toast is still visible
    When the pointer leaves the toast
    Then the toast closes within the remaining 2 seconds plus 0.5 s

  @happy
  Scenario: Focus inside a toast holds its timer
    Given an error toast without an action appeared 2 seconds ago
    When the Candidate moves focus into the toast and waits 15 seconds
    Then the toast is still visible

  @sad
  Scenario: A hidden tab holds the toast timer
    Given a success toast appeared 1 second ago
    When the tab is hidden for 10 seconds and then shown
    Then the toast is still visible
    And it closes within 3.5 seconds after the tab is shown

  @happy
  Scenario: The close control removes the toast at once
    Given an error toast is visible
    When the Candidate presses its close control
    Then the toast is gone

  # ── Keyboard ────────────────────────────────────────────────

  @happy
  Scenario: Alt+T moves focus to the newest toast
    Given an error toast is visible
    And focus is in the main content
    When the Candidate presses Alt+T
    Then focus is inside the newest toast

  @happy
  Scenario: Escape on a focused toast dismisses it and returns focus
    Given focus was on the "Save" button before an error toast appeared
    And the Candidate has moved focus into the toast with Alt+T
    When the Candidate presses Escape
    Then the toast is gone
    And focus returns to the "Save" button

  @happy
  Scenario: A toast never takes focus when it appears
    Given focus is in a text field
    When an error toast appears
    Then focus is still in the text field
    And the text the Candidate types continues in that field

  # ── Stacking and position ───────────────────────────────────

  @boundary
  Scenario: At most 3 toasts show and later ones wait
    When 5 error toasts without actions appear within 1 second
    Then 3 toasts are visible, stacked
    And the other 2 show only as earlier toasts close

  @happy
  Scenario Outline: The app toaster sits bottom right on wide screens and bottom centre on narrow ones
    Given the viewport is <viewport>
    When a success toast appears
    Then the toast sits at the <position> of the viewport

    Examples:
      | viewport    | position                                          |
      | 1280 by 800 | bottom right, 24 px from each edge                |
      | 600 by 800  | bottom right, 24 px from each edge                |
      | 599 by 800  | bottom centre, the viewport width less 32 px      |
      | 375 by 812  | bottom centre, the viewport width less 32 px      |

  @permission
  Scenario: An app toast raised while a modal is open shows after the modal closes
    Given a modal dialog is open in the app
    When an app success toast is raised
    Then no app toast is visible over the dialog's backdrop
    When the Candidate closes the dialog
    Then the success toast is visible

  # ── Look, theme and motion ──────────────────────────────────

  @happy
  Scenario Outline: Toasts use the neutral surface with a tone edge and tone icon
    Given the Candidate's theme is "<theme>"
    When a <tone> toast appears
    Then the toast surface is the popover surface with foreground text
    And its leading edge and icon use the <tone> tone
    And the toast is not filled with a status colour

    Examples:
      | theme | tone        |
      | light | destructive |
      | dark  | destructive |
      | light | success     |
      | dark  | success     |

  @happy
  Scenario: Toasts follow a theme change while visible
    Given the Candidate's theme is "light"
    And an error toast with an action is visible
    When the Candidate switches the theme to "dark"
    Then the toast renders in the dark theme tokens

  @happy
  Scenario: Reduced motion shows and hides toasts without movement
    Given reduced motion is requested
    When a success toast appears and closes
    Then it changes no transform and fades by opacity alone within 100 ms

  @happy
  Scenario: Toast motion changes only transform and opacity
    Given reduced motion is not requested
    When a success toast appears and closes
    Then every toast animation changes only the transform and opacity properties

  @happy
  Scenario: Forced colours keep the toast border and tone edge visible
    Given forced colours are active
    When an error toast appears
    Then the toast shows a solid border in the system text colour
    And a 3 px leading edge in the system highlight colour

  # ── Regression ──────────────────────────────────────────────

  @happy
  Scenario: The old toast renderer is gone
    When the production build is inspected
    Then the web app ships one toast library
    And the old Base UI toast module is not in any shipped chunk

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   22  (17 scenarios, 5 outlines) expanding to 33 cases (all automated, 0 @manual)
# Path coverage:     happy, sad, boundary, permission (modal backdrop); duplicate and concurrent covered by the stacking scenario
# Gaps:              Only two existing call sites are named as examples; the rest share the facade and are covered by the generic scenarios.
#                    "Escape returns focus" relies on Sonner restoring focus; QA verifies (design-spec r3 Toasts > Announcements).
#                    app.toast.region_label and app.toast.close_label text pending in copy-deck.r3.md.
# ─────────────────────────────────────────────────────────────────────
