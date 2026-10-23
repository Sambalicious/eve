# PRD AC 8.1 to 8.5, AC 6.7. Layouts from design-spec 2.3 to 2.5.
Feature: Responsive layout
  As a prospective invitee who opened the link on a phone
  I want the page to fit my screen and read well
  So that I don't give up before the point lands

  Background:
    Given the visitor has no session

  # ── Happy path ──────────────────────────────────────────────

  @happy
  Scenario Outline: No horizontal overflow, clipped text or overlap at checked widths
    When the visitor opens "/" at <width> by <height>
    And the visitor scrolls to the footer after the sequence finishes
    Then the page has no horizontal scroll
    And no text is clipped
    And no two elements overlap

    Examples:
      | width | height |
      | 320   | 640    |
      | 360   | 780    |
      | 768   | 1024   |
      | 1024  | 768    |
      | 1280  | 800    |
      | 1440  | 900    |

  @happy
  Scenario: At 360px the page is one column with a full-width primary button
    When the visitor opens "/" at 360 by 780
    Then the hero text is left-aligned in one column with the frame below it
    And the hero "Sign in" button spans the container width and is at least 44px tall
    And the How Eve works steps stack in rows separated by hairlines

  @happy
  Scenario: At 360px the frame shows three rules and the same six-scene story
    When the visitor opens "/" at 360 by 780
    And the sequence has finished
    Then the frame shows the rules "Location / Met", "Pay / Met" and "Hours / Unverified"
    And the rules "Sponsorship / Not applicable" and "Industry / Met" are not shown
    And the frame still shows the posting, Match, fact and tailored line, "Confirmed Submission" and the email

  @happy
  Scenario: At 360px the header fits on one line
    When the visitor opens "/" at 360 by 780
    Then the wordmark, "How access works" and "Sign in" sit on one line in the header

  @happy
  Scenario: At 768px the hero stays stacked
    When the visitor opens "/" at 768 by 1024
    Then the hero frame sits below the hero text
    And the frame shows five rules in two columns

  @happy
  Scenario: At 1280px the hero is centred with the frame below and steps in one row
    When the visitor opens "/" at 1280 by 800
    Then the hero text is centred with the frame directly below
    And the five steps sit in one row of hairline-ruled columns

  @happy
  Scenario: At 1280 by 800 the sequence starts without scrolling
    When the visitor opens "/" at 1280 by 800
    Then at least half of the frame is inside the viewport on load
    And the sequence starts without the visitor scrolling

  @happy
  Scenario: At 360 by 780 the sequence waits for a short scroll
    When the visitor opens "/" at 360 by 780
    Then the sequence has not started on load
    When the visitor scrolls until half of the frame is in view
    Then the sequence starts

  # ── Boundary ────────────────────────────────────────────────

  @boundary
  Scenario: At 320px the header link hides and the header stays on one line
    When the visitor opens "/" at 320 by 640
    Then the header shows only the wordmark and the "Sign in" button on one line
    And the hero link "How access works" is still shown

  @boundary
  Scenario: At 359px the header link is hidden, at 360px it shows
    When the visitor opens "/" at 359 by 700
    Then the header link "How access works" is not shown
    When the window is resized to 360 by 700
    Then the header link "How access works" is shown

  @boundary
  Scenario: At 767px and 768px the frame switches between three and five rules
    When the visitor opens "/" at 767 by 900
    Then the frame shows three rules
    When the window is resized to 768 by 900
    Then the frame shows five rules

  @boundary
  Scenario: A landscape phone starts the sequence even though half the frame never fits
    When the visitor opens "/" at 780 by 304
    And the visitor scrolls until the frame fills at least half of the viewport height
    Then the sequence starts

  @boundary
  Scenario: Browser zoom at 200% keeps content readable without horizontal scroll
    Given the visitor opens "/" at 1280 by 800
    When the visitor zooms to 200%
    Then the page has no horizontal scroll
    And the header fits on one line
    And no text is clipped

  @boundary
  Scenario: Text-only zoom at 200% clips nothing
    Given the visitor opens "/" at 1280 by 800
    When the visitor sets the browser text size to 200%
    Then no text on the page or in the frame is clipped
    And the page has no horizontal scroll

  @boundary
  Scenario: The headline wraps as designed at each width
    Then the headline breaks into these line counts:
      | width | lines |
      | 360   | 3     |
      | 768   | 2     |
      | 1280  | 2     |

  # ── Sad path ────────────────────────────────────────────────

  @sad
  Scenario: Rotating a phone mid-sequence causes no layout shift
    Given the visitor opens "/" at 390 by 844
    And the sequence is at 1500 ms
    When the device rotates to 844 by 390
    Then the cumulative layout shift caused by the frame stays 0
    And the frame keeps its reserved size for the new width

  @sad
  Scenario: Resizing the window repeatedly causes no layout shift from the frame
    Given the visitor opens "/" at 1280 by 800
    When the window is resized to 1000, 768, 600 and back to 1280 wide
    Then the frame causes no layout shift at any step

  @boundary
  Scenario Outline: Motion rules hold at every checked width
    When the visitor opens "/" at <width> by 900
    And the sequence plays and the visitor scrolls to the footer
    Then every frame and reveal animation changes only transform and opacity
    And the frame reaches its end state within 5000 ms of the start

    Examples:
      | width |
      | 360   |
      | 768   |
      | 1280  |

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   18  (18 automated, 0 @manual)
# Path coverage:     happy, sad, boundary
# Gaps:              None for AC 8. 400% zoom reflow lives in a11y-keyboard.feature.
# ─────────────────────────────────────────────────────────────────────
