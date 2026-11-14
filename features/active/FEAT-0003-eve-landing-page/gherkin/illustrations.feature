# Design spec r3 (approved 2026-10-21): S1 changes 1 to 6, Illustration system (I-HERO, I-STEP-1 to 5, I-STOPS, I-LIMITS),
# Budget impact, Worst-case data, Accessibility > Illustrations and Motion, Responsive behavior, Motion r3 landing additions.
# Fragment labels use keys from copy-deck.r3.md (landing.hero.fragment_eligibility, _match, _confirmed); QA reads the text there.
# Hero frame timeline (unchanged): scene 2 ends at 900 ms, scene 3 at 1380 ms, scene 5 at 2800 ms, scene 6 at 3260 ms.
Feature: Landing illustrations and hero fragments
  As a prospective invitee
  I want the page to show what Eve does with pictures that sit beside the words
  So that the page reads at a glance without hiding or delaying anything I need

  Background:
    Given the visitor has no session

  # ── Presence and accessibility ──────────────────────────────

  @happy
  Scenario Outline: Each illustration is on the page and hidden from assistive tech
    Given the viewport is 1280 by 800
    When the visitor opens "/" and scrolls to the footer
    Then <illustration> is visible <where>
    And it is hidden from assistive technology
    And it cannot receive focus
    And it carries no title, label or image role

    Examples:
      | illustration                    | where                                          |
      | the I-STEP-1 spot illustration  | above step 01 "Find postings"                  |
      | the I-STEP-2 spot illustration  | above step 02                                  |
      | the I-STEP-3 spot illustration  | above step 03 "Write Tailored Documents"       |
      | the I-STEP-4 spot illustration  | above step 04                                  |
      | the I-STEP-5 spot illustration  | above step 05                                  |
      | the I-STOPS illustration        | in the "When Eve stops and asks" section       |
      | the I-LIMITS illustration       | in the "Limits you control" section            |
      | hero fragment F1 (Eligibility)  | beside the hero frame                          |
      | hero fragment F2 (Match)        | beside the hero frame                          |
      | hero fragment F3 (Confirmed)    | beside the hero frame                          |
      | hero fragment F4 (envelope)     | beside the hero frame                          |

  @happy
  Scenario: Fragment labels show the copy-deck text
    Given the viewport is 1280 by 800
    When the visitor opens "/" and the sequence finishes
    Then fragment F1 shows landing.hero.fragment_eligibility
    And fragment F2 shows landing.hero.fragment_match
    And fragment F3 shows landing.hero.fragment_confirmed
    And fragment F4 shows no text

  @happy
  Scenario: The screen-reader reading order is the same as before the illustrations
    Given the viewport is 1280 by 800
    When assistive technology reads "/" from top to bottom
    Then it reads no text from any illustration or hero fragment
    And it never reads landing.hero.fragment_eligibility, landing.hero.fragment_match or landing.hero.fragment_confirmed
    And the order of headings, text and controls matches page-structure.feature

  @happy
  Scenario: Tabbing through the page never lands on an illustration
    Given the viewport is 1280 by 800
    When the visitor presses Tab from "Skip to content" to the footer "Privacy" link
    Then focus never lands on an illustration or a hero fragment

  @boundary
  Scenario: A hero fragment over the frame does not block the frame's controls
    Given the viewport is 1280 by 800
    And the sequence has finished
    When the visitor clicks the centre of "Replay"
    Then a new run starts
    And no hero fragment received the click

  @happy
  Scenario: Every illustration is inline vector markup
    When the visitor opens "/" and scrolls to the footer
    Then every illustration and hero fragment is inline SVG or HTML in the page
    And no illustration loads an image, font or other file

  @happy
  Scenario: Illustrations use the theme's colours in both themes
    Given the visitor's system theme is "dark"
    When the visitor opens "/" and scrolls to the footer
    Then every illustration's fills and strokes resolve to the dark theme tokens
    And no illustration uses a status colour except fragments F1 and F3

  # ── Breakpoints and layout ──────────────────────────────────

  @happy
  Scenario Outline: The visible hero fragments depend on the viewport width
    Given the viewport is <viewport>
    When the visitor opens "/" and the sequence finishes
    Then hero fragments <visible> are visible
    And hero fragments <hidden> are not rendered visibly

    Examples:
      | viewport    | visible          | hidden    |
      | 375 by 812  | F2 and F4        | F1 and F3 |
      | 768 by 1024 | F2, F3 and F4    | F1        |
      | 1280 by 800 | F1, F2, F3 and F4 | none     |

  @boundary
  Scenario: A landscape phone hides every hero fragment
    Given the viewport is 740 by 360
    When the visitor opens "/" and the sequence finishes
    Then no hero fragment is visible

  @boundary
  Scenario Outline: Hero fragments never cover the frame's readable text
    Given the viewport is <viewport>
    When the visitor opens "/" and the sequence finishes
    Then no hero fragment overlaps any text inside the hero frame body

    Examples:
      | viewport    |
      | 375 by 812  |
      | 768 by 1024 |
      | 1024 by 768 |
      | 1280 by 800 |

  @boundary
  Scenario Outline: Illustrations cause no horizontal overflow
    Given the viewport is <width> by 900
    When the visitor opens "/", lets the sequence finish, waits 10 seconds and scrolls to the footer
    Then the page has no horizontal scroll at any point
    And no illustration or hero fragment extends past the viewport's left or right edge

    Examples:
      | width |
      | 320   |
      | 375   |
      | 768   |
      | 1280  |

  @boundary
  Scenario Outline: Spot illustrations take their size for the width
    Given the viewport is <viewport>
    When the visitor opens "/" and scrolls to the steps
    Then each step's spot illustration is <size> and <position>

    Examples:
      | viewport    | size        | position                       |
      | 375 by 812  | 56 by 56 px | to the left of the step text   |
      | 768 by 1024 | 72 by 72 px | above the step title           |
      | 1280 by 800 | 96 by 96 px | at the top of the step column  |

  @happy
  Scenario: Illustrations reserve their space so nothing shifts
    Given the viewport is 360 by 780
    When the visitor opens "/" and scrolls to the footer
    Then every illustration's box has its final size before its drawing paints
    And the layout shift attributed to illustrations is 0

  @sad
  Scenario: A fragment with no label is hidden whole
    Given the copy for landing.hero.fragment_match is empty
    And the viewport is 1280 by 800
    When the visitor opens "/" and the sequence finishes
    Then fragment F2 is not visible
    And fragments F1, F3 and F4 are visible

  @boundary
  Scenario: A long fragment label is cut off with an ellipsis at 200 px
    Given the copy for landing.hero.fragment_eligibility is 60 characters long
    And the viewport is 1280 by 800
    When the visitor opens "/" and the sequence finishes
    Then fragment F1 is at most 200 px wide
    And its label ends with an ellipsis

  # ── Hero ground and display type ────────────────────────────

  @happy
  Scenario: The hero sits on a static colour field and the headline's second line is deep cobalt
    Given the viewport is 1280 by 800
    When the visitor opens "/"
    Then the hero area shows the cobalt and azure colour field behind the header, headline and frame top
    And the headline's second line, "Asks instead of guessing.", uses the persuade ink colour
    And the colour field never animates

  @happy
  Scenario Outline: Headline and subhead keep their contrast on the hero field
    Given the visitor's system theme is "<theme>"
    When the visitor opens "/"
    Then both headline lines have at least 7:1 contrast against the field behind them
    And the subhead has at least 4.5:1 contrast against the field at its left edge

    Examples:
      | theme |
      | light |
      | dark  |

  @happy
  Scenario: Reduced transparency removes the hero field
    Given reduced transparency is requested
    When the visitor opens "/"
    Then the hero area is the plain background colour
    And the tinted section grounds still show

  @happy
  Scenario: Forced colours draw illustrations as outlines and remove the tints
    Given forced colours are active
    When the visitor opens "/" and scrolls to the footer
    Then every illustration draws in the system canvas and text colours
    And the hero field and the tinted section grounds are removed
    And each section boundary shows a hairline rule

  # ── Hero fragment motion ────────────────────────────────────

  @happy
  Scenario: Each hero fragment appears as its scene completes
    Given reduced motion is not requested
    And the viewport is 1280 by 800
    When the visitor opens "/" and the sequence plays
    Then the fragments appear at these times after the sequence starts:
      | fragment | appears at |
      | F1       | 900 ms     |
      | F2       | 1380 ms    |
      | F3       | 2800 ms    |
      | F4       | 3260 ms    |
    And each entrance fades from opacity 0 to 1 and rises 8 px from a scale of 0.96 over 320 ms

  @happy
  Scenario: Replay re-runs the fragment entrances with the frame
    Given reduced motion is not requested
    And the viewport is 1280 by 800
    And the sequence has finished
    When the visitor presses "Replay"
    Then every visible fragment hides and enters again at its scene time

  @happy
  Scenario: Hero fragments drift slowly and out of step after their entrance
    Given reduced motion is not requested
    And the viewport is 1280 by 800
    When the visitor opens "/" and waits 10 seconds after the sequence finishes
    Then each fragment moves up and down by between 4 and 8 px
    And each half cycle lasts between 6 and 10 seconds
    And no two fragments reach their highest point at the same moment
    And the drift changes only the transform property

  @happy
  Scenario: Drift stops by itself after 60 seconds on screen
    Given reduced motion is not requested
    And the viewport is 1280 by 800
    And the hero has stayed in view since the sequence finished
    When 60 seconds of drift have passed
    Then every fragment eases to its rest position within 600 ms
    And no fragment moves for the next 30 seconds

  @boundary
  Scenario: Drift is still running at 59 seconds
    Given reduced motion is not requested
    And the viewport is 1280 by 800
    And the hero has stayed in view since the sequence finished
    When 59 seconds of drift have passed
    Then at least one fragment is still moving

  @happy
  Scenario: Drift runs for another 60 seconds after the hero comes back into view
    Given reduced motion is not requested
    And the viewport is 1280 by 800
    And drift has stopped after 60 seconds
    When the visitor scrolls the hero out of view and back into view
    Then the fragments drift again
    And the drift stops again 60 seconds later

  @sad
  Scenario: Drift pauses while the hero is off-screen
    Given reduced motion is not requested
    And the viewport is 1280 by 800
    And the fragments are drifting
    When the visitor scrolls until the hero is fully outside the viewport
    Then every fragment's drift is paused
    And no fragment keeps a layer hint while the hero is outside the viewport

  @sad
  Scenario: Drift pauses while the tab is hidden
    Given reduced motion is not requested
    And the fragments are drifting
    When the tab becomes hidden for 10 seconds
    Then every fragment's drift is paused during that time

  @sad
  Scenario: Hovering the hero frame pauses drift on a mouse
    Given reduced motion is not requested
    And the visitor uses a mouse
    And the fragments are drifting
    When the pointer moves over the hero frame
    Then every fragment's drift is paused
    When the pointer leaves the hero frame
    Then the fragments drift again

  @happy
  Scenario: Parallax on scroll moves fragments by transform only and at most 24 px
    Given reduced motion is not requested
    And the viewport is 1280 by 800
    And the sequence has finished
    When the visitor scrolls the page from 0 to 800 px in 100 px steps
    Then each fragment shifts vertically against the frame by a different amount
    And no fragment shifts more than 24 px from its rest position
    And the scroll effect changes only the transform property
    And no element's layout position changes

  @boundary
  Scenario: The scroll effect runs where the browser lacks scroll-linked animation
    Given reduced motion is not requested
    And the browser does not support scroll-linked animation timelines
    And the viewport is 1280 by 800
    When the visitor scrolls the page from 0 to 400 px
    Then the fragments still shift by transform only and at most 24 px
    And the scroll handling stops once the hero is outside the viewport
    And the styles changed by scrolling apply only inside the hero

  # ── Reduced motion and no script ────────────────────────────

  @happy
  Scenario: Reduced motion shows every fragment at rest at once
    Given reduced motion is requested
    And the viewport is 1280 by 800
    When the visitor opens "/" and scrolls from 0 to 800 px
    Then fragments F1 to F4 are visible at rest in the first painted frame
    And no fragment entrance, drift or scroll movement runs

  @happy
  Scenario: Turning reduced motion on while fragments drift puts them at rest
    Given reduced motion is not requested
    And the fragments are drifting
    When the visitor turns on reduced motion in the system settings
    Then every fragment is at rest by the next frame
    And scrolling no longer moves any fragment

  @sad
  Scenario: Without JavaScript the fragments are visible at rest
    Given JavaScript is disabled
    And the viewport is 1280 by 800
    When the visitor opens "/"
    Then fragments F1 to F4 are visible at their rest positions

  @happy
  Scenario: Spot illustrations reveal with their section and have no motion of their own
    Given reduced motion is not requested
    When the visitor scrolls to each step, the stops section and the limits section
    Then each spot illustration becomes visible together with its step or section
    And no illustration runs an animation of its own

  # ── Network and cost ────────────────────────────────────────

  @happy
  Scenario: Illustrations make no third-party request
    Given the viewport is 1280 by 800
    When the visitor opens "/", lets the sequence finish, waits 60 seconds and scrolls to the footer
    Then every network request goes to the page's own origin
    And no request was made for an illustration file

  @sad
  Scenario: Illustrations still render with every other host blocked
    Given every request to a host other than the page's origin is blocked
    When the visitor opens "/" and scrolls to the footer
    Then every illustration and hero fragment for the viewport is visible

  @happy
  Scenario: Drifting fragments keep the page at full frame rate
    Given Chrome performance tracing runs with 4x CPU slowdown
    And the viewport is 1280 by 800
    When the visitor watches the fragments drift for 10 seconds and then scrolls to the footer
    Then the trace shows no frame dropped because of page work
    And the drift and scroll effect cause no layout or repaint of the fragments
    And at most 4 fragment layers carry a layer hint

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   37  (31 scenarios, 6 outlines) expanding to 58 cases (all automated, 0 @manual)
# Path coverage:     happy, sad, boundary; permission, duplicate and concurrent do not apply to decoration
# Gaps:              Fragment label text lives in copy-deck.r3.md (in progress); steps cite keys.
#                    "Hover pauses drift" follows design-spec r3 Accessibility > Motion; touch has no hover pause.
# ─────────────────────────────────────────────────────────────────────
