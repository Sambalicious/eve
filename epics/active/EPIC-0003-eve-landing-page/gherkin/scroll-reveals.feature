# PRD AC 4.1 to 4.7. Values from design-spec section 5 and 6.
Feature: Scroll reveals and micro-interactions
  As a prospective invitee on a phone
  I want sections to arrive calmly and stay put
  So that the page reads as one document and never looks broken

  Background:
    Given the visitor has no session
    And reduced motion is not requested

  # ── Happy path ──────────────────────────────────────────────

  @happy
  Scenario Outline: Sections reveal once when they enter the viewport
    Given the visitor opens "/" at 1280 by 800
    When the visitor scrolls until the "<section>" section enters the viewport
    Then its items fade from opacity 0 to 1 and move up from <distance>px to 0
    And the reveal finishes within <finish> ms

    Examples:
      | section                 | distance | finish |
      | How Eve works           | 12       | 530    |
      | When Eve stops and asks | 10       | 380    |
      | Limits you control      | 8        | 320    |
      | How access works        | 8        | 300    |

  @happy
  Scenario: Reveal timings stay in budget
    When the visitor scrolls from top to bottom
    Then each reveal item animates for at most 300 ms
    And items within a section stagger between 30 and 80 ms
    And the total stagger delay in each section is under 400 ms

  @happy
  Scenario: Reveals change only transform and opacity with the ease-out curves
    When the visitor scrolls from top to bottom
    Then every reveal transition changes only the transform and opacity properties
    And opacity uses "cubic-bezier(0.25, 1, 0.5, 1)" and transform uses "cubic-bezier(0.23, 1, 0.32, 1)"

  @happy
  Scenario: The hero, header, footer and hairline rules never reveal
    When the visitor opens "/" and scrolls to the footer
    Then the hero, header, footer and every ledger rule are at full opacity from first paint

  # ── Duplicate / idempotency ─────────────────────────────────

  @boundary
  Scenario: Revealed sections never hide again on scroll up
    Given the visitor has scrolled to the footer
    When the visitor scrolls back to the top and down to the footer again
    Then sections 3 to 6 stay at full opacity throughout
    And no reveal plays a second time

  # ── Sad path ────────────────────────────────────────────────

  @sad
  Scenario: Content is visible when the reveal script fails to load
    Given the landing page script chunk fails to load
    When the visitor opens "/"
    Then sections 3 to 6 are fully visible at opacity 1

  @sad
  Scenario: Content is visible when the visibility observer is unavailable
    Given the browser has no IntersectionObserver
    When the visitor opens "/"
    Then sections 3 to 6 are fully visible at opacity 1
    And the hero frame shows its end state

  @sad
  Scenario: Content is visible with JavaScript disabled
    Given JavaScript is disabled
    When the visitor opens "/"
    Then sections 3 to 6 are fully visible at opacity 1

  @sad
  Scenario: Content is visible when printed
    Given the visitor opened "/" and scrolled nowhere
    When the visitor prints the page
    Then sections 3 to 6 are at opacity 1 in the print output

  @sad
  Scenario: Slow JavaScript leaves the static content readable
    Given the landing page script takes 8 seconds to load
    When the visitor opens "/"
    Then the headline, subhead and all section text are readable before the script runs
    And no section is at opacity 0 while the script is loading

  # ── Boundary ────────────────────────────────────────────────

  @boundary
  Scenario: Sections already in the viewport on load show at once
    Given the visitor opens "/" at 1280 by 2400
    Then every section inside the viewport on load is at opacity 1 in the first frame after the observer reports
    And no reveal transition runs on those sections

  @boundary
  Scenario: The in-page access link lands on finished content
    Given the visitor opens "/" at 1280 by 800
    When the visitor activates the hero link "How access works"
    Then the How access works section and every section above it are at opacity 1 with no reveal transition

  @boundary
  Scenario: Opening the page with the access hash shows finished content
    When the visitor opens "/#access" at 360 by 780
    Then the How access works section and every section above it are at opacity 1 with no reveal transition

  @boundary
  Scenario: The closing Sign in button is clickable while its section reveals
    Given the How access works section is mid-reveal
    When the visitor activates the closing "Sign in" button
    Then the browser shows "/sign-in"

  @boundary
  Scenario: A fast scroll through a revealing section retargets without restarting
    Given the How Eve works section is mid-reveal
    When the visitor scrolls past it and back within 200 ms
    Then the section items reach opacity 1 without jumping back to opacity 0

  # ── Micro-interactions ──────────────────────────────────────

  @happy
  Scenario: Buttons keep the design-system press feedback
    When the visitor presses and holds the hero "Sign in" button
    Then the button scales to 0.97 over 75 ms
    And on release it returns to scale 1 over 150 ms

  @happy
  Scenario: The header border fades in only when content scrolls under it
    Given the visitor opens "/" at the top of the page
    Then the header bottom border is transparent
    When the visitor scrolls down 32px
    Then the header bottom border shows in the border token colour

  @happy
  Scenario: Hover colour applies only on fine pointers
    Given the visitor uses a touch screen
    When the visitor taps the hero "Sign in" button and returns with Back
    Then the button shows its resting colour, not its hover colour

  @happy
  Scenario: The page adds no scroll effects
    When the visitor scrolls from top to bottom
    Then no element moves at a different rate from the scroll
    And no animation progress is tied to scroll position, apart from the header border
    And the scroll speed and cursor are the browser defaults

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   19  (19 automated, 0 @manual)
# Path coverage:     happy, sad, boundary, duplicate
# Gaps:              "JavaScript disabled" and "slow JavaScript" need "/" HTML to carry the content (prerender). If "/" stays client-rendered, they become BLOCKER[architect].
# ─────────────────────────────────────────────────────────────────────
