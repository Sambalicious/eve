# PRD AC 5.1 to 5.5, AC 6.10. Design-spec 7.1 to 7.4 (Replay hidden under reduced motion).
Feature: Reduced motion, reduced transparency and more contrast
  As a visitor who has asked the system for less motion, less transparency or more contrast
  I want the page to honour those settings
  So that I can read it comfortably

  Background:
    Given the visitor has no session

  # ── Reduced motion: happy path ──────────────────────────────

  @happy
  Scenario: The hero frame shows its end state at once
    Given reduced motion is requested
    When the visitor opens "/" at 1280 by 800
    Then the hero frame shows its end state in the first painted frame
    And no frame animation runs

  @happy
  Scenario: Replay is removed from the page and the tab order
    Given reduced motion is requested
    When the visitor opens "/"
    Then the Replay button is not rendered as a visible or focusable control
    And tabbing from the hero "How access works" link moves focus into section 6

  @happy
  Scenario: Scroll reveals are off and all content is visible on load
    Given reduced motion is requested
    When the visitor opens "/" and scrolls to the footer
    Then sections 3 to 6 are at opacity 1 from first paint
    And no reveal transition runs

  @happy
  Scenario: Press feedback keeps colour and drops scale
    Given reduced motion is requested
    When the visitor presses and holds the hero "Sign in" button
    Then the button colour changes
    And the button scale stays 1

  @happy
  Scenario: Theme change is instant
    Given reduced motion is requested
    When the system theme switches from light to dark
    Then the page shows the dark theme tokens with no crossfade

  @happy
  Scenario: The header border shows at all times
    Given reduced motion is requested
    When the visitor opens "/" at the top of the page
    Then the header bottom border shows in the border token colour

  @happy
  Scenario: The in-page access jump is instant and the arrow does not nudge
    Given reduced motion is requested
    When the visitor activates the hero link "How access works"
    Then the page moves to section 6 with no smooth scroll
    And the hero link arrow does not move on hover

  @happy
  Scenario: The Paused label never shows
    Given reduced motion is requested
    And the visitor uses a mouse
    When the pointer moves over the frame
    Then "Paused" is not visible

  # ── Reduced motion: preference changes ──────────────────────

  @sad
  Scenario: Turning reduced motion on mid-sequence jumps to the end state without reload
    Given reduced motion is not requested
    And the sequence is at 1500 ms
    When the visitor turns reduced motion on in system settings
    Then the frame shows its end state at once
    And the Replay button disappears
    And the page did not reload

  @sad
  Scenario: Turning reduced motion on before scrolling disables pending reveals
    Given reduced motion is not requested
    And the visitor is at the top of the page
    When the visitor turns reduced motion on in system settings
    And the visitor scrolls to the footer
    Then sections 3 to 6 are at opacity 1 with no reveal transition

  @boundary
  Scenario: Turning reduced motion off shows Replay but does not replay on its own
    Given reduced motion is requested
    And the visitor is on "/"
    When the visitor turns reduced motion off in system settings
    Then the Replay button appears
    And the frame stays in its end state until the visitor activates Replay

  # ── Reduced transparency ────────────────────────────────────

  @happy
  Scenario: The header is solid under reduced transparency
    Given reduced transparency is requested
    When the visitor opens "/" and scrolls 200px
    Then the header background is the solid background token
    And the header has no backdrop blur

  @happy
  Scenario: The header is translucent by default
    Given no transparency preference is set
    When the visitor opens "/" and scrolls 200px
    Then the header background is 80% of the background token with a backdrop blur

  # ── More contrast ───────────────────────────────────────────

  @happy
  Scenario: Hairlines and quote rules strengthen under more contrast
    Given more contrast is requested
    When the visitor opens "/"
    Then every ledger rule uses the raised border token with at least 2.6:1 contrast against the background
    And the frame strip uses the background token with a hairline
    And the frame quote rules are solid cobalt

  @happy
  Scenario: Muted text strengthens under more contrast
    Given more contrast is requested
    When the visitor opens "/"
    Then muted text reaches at least 10:1 contrast against the background

  # ── Forced colours ──────────────────────────────────────────

  @boundary
  Scenario: Frame ring and badges survive forced colours
    Given forced colours are active
    When the visitor opens "/"
    Then the frame outline and hairlines are visible in the system text colour
    And every badge keeps its text and icon

  # ── Combined ────────────────────────────────────────────────

  @boundary
  Scenario: Reduced motion and more contrast together
    Given reduced motion is requested
    And more contrast is requested
    When the visitor opens "/"
    Then the hero frame shows its end state in the first painted frame
    And every ledger rule uses the raised border token

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   17  (17 automated, 0 @manual)
# Path coverage:     happy, sad, boundary
# Gaps:              None for AC 5 and the AC 6.10 preference clause.
# ─────────────────────────────────────────────────────────────────────
