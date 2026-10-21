# PRD AC 6.1 to 6.11. Keyboard order from design-spec section 9.
Feature: Accessibility and keyboard use
  As a prospective invitee using a keyboard or a screen reader
  I want to reach every control in visual order with a visible focus indicator
  So that I can read the page and sign in without a mouse

  Background:
    Given the visitor has no session
    And reduced motion is not requested

  # ── Landmarks and headings ──────────────────────────────────

  @happy
  Scenario: The page has one header, one main and one footer landmark
    When the visitor opens "/"
    Then the page has exactly one banner, one main and one contentinfo landmark
    And each of the hero, How Eve works, When Eve stops and asks, Limits you control and How access works sections is a region named by its heading

  @happy
  Scenario: Headings are in order with one level-1 heading
    When the visitor opens "/"
    Then the heading outline is:
      | level | text                                       |
      | 1     | Applies for you. Asks instead of guessing. |
      | 2     | How Eve works                              |
      | 3     | Find postings                              |
      | 3     | Check Eligibility and Match                |
      | 3     | Write Tailored Documents                   |
      | 3     | Apply                                      |
      | 3     | Report by email                            |
      | 2     | When Eve stops and asks                    |
      | 2     | Limits you control                         |
      | 2     | How access works                           |

  @happy
  Scenario: The page language is English
    When the visitor opens "/"
    Then the document language is "en"

  # ── Skip link ───────────────────────────────────────────────

  @happy
  Scenario: The skip link is the first focusable element and appears on focus
    When the visitor opens "/"
    And the visitor presses Tab once
    Then focus is on the link "Skip to content" (landing.skip.link)
    And the link is visible inside the header area

  @happy
  Scenario: The skip link moves focus to main content
    Given focus is on "Skip to content"
    When the visitor presses Enter
    Then focus is on the main landmark
    And the next Tab moves focus to the hero "Sign in" button

  @boundary
  Scenario: The skip link is hidden until focused
    When the visitor opens "/" without pressing any key
    Then "Skip to content" is not visible

  # ── Keyboard order ──────────────────────────────────────────

  @happy
  Scenario: Tab order follows visual order
    When the visitor opens "/" at 1280 by 800
    And the visitor presses Tab repeatedly
    Then focus visits these controls in order:
      | order | control                              |
      | 1     | Skip to content                      |
      | 2     | Eve, home (header wordmark)          |
      | 3     | How access works (header)            |
      | 4     | Sign in (header)                     |
      | 5     | Sign in (hero)                       |
      | 6     | How access works (hero)              |
      | 7     | Replay animation                     |
      | 8     | Request access                       |
      | 9     | Privacy page                         |
      | 10    | Sign in (section 6)                  |
      | 11    | Eve, home (footer wordmark)          |
      | 12    | Privacy (footer)                     |
    And nothing inside the frame, the steps or the lists receives focus

  @happy
  Scenario Outline: Tab order matches visual order at each width
    When the visitor opens "/" at <width> by 800
    And the visitor presses Tab repeatedly
    Then the focus order matches the top-to-bottom, left-to-right position of the controls on screen

    Examples:
      | width |
      | 360   |
      | 768   |
      | 1280  |

  @happy
  Scenario Outline: Every control works from the keyboard
    When the visitor focuses "<control>" and presses <key>
    Then <result>

    Examples:
      | control                  | key   | result                                   |
      | Sign in (hero)           | Enter | the browser shows "/sign-in"             |
      | How access works (hero)  | Enter | focus is on the heading "How access works" |
      | Replay animation         | Enter | the sequence starts again from scene 1   |
      | Replay animation         | Space | the sequence starts again from scene 1   |
      | Request access           | Enter | the Request access dialog opens with focus on the email field |
      | Request access           | Space | the Request access dialog opens with focus on the email field |
      | Privacy (footer)         | Enter | the browser shows "/privacy"             |

  # ── Focus visibility ────────────────────────────────────────

  @happy
  Scenario: Every focused control shows a visible ring
    When the visitor tabs through every control on the page
    Then each focused control shows a solid ring in the ring token colour with at least 3:1 contrast against its background
    And the ring appears with no transition

  @boundary
  Scenario: The sticky header never covers the focused control
    Given the visitor opens "/" at 360 by 640
    When the visitor tabs through every control on the page
    Then no focused control is hidden behind the sticky header, even in part

  @boundary
  Scenario: Shift+Tab from the footer reaches the same controls in reverse
    Given focus is on the footer "Privacy" link
    When the visitor presses Shift+Tab repeatedly
    Then focus visits the same controls in reverse order and stops at "Skip to content"

  # ── Contrast ────────────────────────────────────────────────

  @happy
  Scenario Outline: Text and indicators meet contrast in both themes
    Given the visitor's system theme is "<theme>"
    When the visitor opens "/" and the sequence has finished
    Then all body and muted text, including meaningful frame text, has at least 4.5:1 contrast
    And large text has at least 3:1 contrast
    And control boundaries and focus indicators have at least 3:1 contrast

    Examples:
      | theme |
      | light |
      | dark  |

  # ── Targets ─────────────────────────────────────────────────

  @boundary
  Scenario: Targets are at least 24 by 24 on a fine pointer
    Given the visitor uses a mouse
    When the visitor opens "/" at 1280 by 800
    Then every link and button has a target of at least 24 by 24 CSS px

  @boundary
  Scenario: Targets grow on a coarse pointer
    Given the visitor uses a touch screen
    When the visitor opens "/" at 360 by 780
    Then every button is at least 40 CSS px tall
    And every text link has a hit area at least 40 CSS px tall

  # ── Names ───────────────────────────────────────────────────

  @happy
  Scenario: Link and button names are specific
    When the visitor opens "/"
    Then every link and button has one of these accessible names:
      | name             |
      | Skip to content  |
      | Eve, home        |
      | How access works |
      | Sign in          |
      | Replay animation |
      | Privacy page     |
      | Privacy          |
      | Request access   |

  # ── Reflow and text spacing ─────────────────────────────────

  @boundary
  Scenario: The page reflows at 400% zoom on a 1280px viewport
    Given the visitor opens "/" at 1280 by 800
    When the visitor zooms to 400%
    Then the page has no horizontal scroll
    And the header fits on one line

  @boundary
  Scenario: Text spacing overrides clip nothing
    Given the visitor applies line height 1.5, paragraph spacing 2em, letter spacing 0.12em and word spacing 0.16em
    When the visitor opens "/" at 1280 by 800
    And the sequence has finished
    Then no text on the page or in the frame is clipped or overlaps other text

  # ── Automated and manual audits ─────────────────────────────

  @happy
  Scenario Outline: axe reports no serious or critical violations
    Given the visitor's system theme is "<theme>"
    When axe runs on "/" after the sequence has finished
    Then axe reports 0 serious and 0 critical violations

    Examples:
      | theme |
      | light |
      | dark  |

  @manual
  Scenario Outline: VoiceOver reads the page in a sensible order
    Given VoiceOver is running on <platform>
    When the tester reads "/" from top to bottom
    Then VoiceOver reads the skip link, header, headline, subhead, hero actions, note, frame summary, Replay, sections 3 to 6 and footer in that order
    And VoiceOver announces nothing while the sequence plays

    Examples:
      | platform |
      | macOS    |
      | iOS      |

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   20  (19 automated, 1 @manual outline)
# Path coverage:     happy, boundary, manual
# Gaps:              None for AC 6. AC 6.3 and 6.8 detail is in hero-frame.feature; AC 6.10 preferences in reduced-motion-preferences.feature.
# ─────────────────────────────────────────────────────────────────────
