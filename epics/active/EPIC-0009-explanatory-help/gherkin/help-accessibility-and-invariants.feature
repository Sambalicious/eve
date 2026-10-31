# Source: EPIC-0009 prd.md, user story 6; acceptance criteria AC-13 to AC-16, AC-17 (all surfaces), AC-18, AC-19.
#   Pattern and interaction: design-spec.md "Shared component: HelpPopover", Accessibility requirements, Responsive behavior.
#
# The three help surfaces, used in every Examples table below:
#   | surface      | page                       | how to reach the trigger                              | trigger name key           | popover title key      |
#   | Mark verified| /sources                   | open the Mark verified dialog for "We Work Remotely"  | C-EH-VERIFY-WHY-TRIGGER-SR | C-EH-VERIFY-WHY-TITLE  |
#   | Job Sources  | /sources                   | (none: in the "Remote-job boards" section)            | C-EH-SRC-WHY-TRIGGER-SR    | C-EH-SRC-WHY-TITLE     |
#   | Hiring view  | /stack-posts?view=hiring   | (none: under the view tabs)                           | C-EH-HIRING-WHY-TRIGGER-SR | C-EH-HIRING-WHY-TITLE  |
# Help lines: C-EH-VERIFY-DESC, C-EH-VERIFY-BASIS-HELP, C-EH-SRC-HELP, C-EH-HIRING-LINE. Close button: C-EH-POPOVER-CLOSE.
# Every slot key in this epic is defined in design-spec.md "Copy slots". Not asserted anywhere: who else can see a
#   recorded basis (PRD Q2).
# Candidate: "ada@example.com" (Operator), signed in, unless a scenario says otherwise.

Feature: Every explanation works by mouse, keyboard, touch and screen reader, and changes nothing else
  As a keyboard, touch or screen-reader Candidate
  I want every explanation to be reachable and readable without hover
  So that no one depends on a mouse to understand Eve's rules

  # ── Happy path: trigger semantics (AC-13) ───────────────────

  @happy @ac-13
  Scenario Outline: Each (i) trigger is a button named for what it explains, collapsed by default
    Given "ada@example.com" is signed in
    And she is on "<page>" and has done: <reach>
    Then exactly one button named by <trigger> is shown on that surface
    And its name starts with "Why" and is not only "info", "Info" or "More information"
    And it reports that it is collapsed
    And it reports that it opens a popup

    Examples:
      | page                     | reach                                                 | trigger                    |
      | /sources                 | open the Mark verified dialog for "We Work Remotely"  | C-EH-VERIFY-WHY-TRIGGER-SR |
      | /sources                 | nothing                                               | C-EH-SRC-WHY-TRIGGER-SR    |
      | /stack-posts?view=hiring | nothing                                               | C-EH-HIRING-WHY-TRIGGER-SR |

  @happy @ac-13
  Scenario Outline: Each trigger opens on click, tap, Enter and Space
    Given "ada@example.com" is signed in
    And she is on "<page>" and has done: <reach>
    When she <activation> the button named by <trigger>
    Then the popover labelled by <title> is open
    And the button reports that it is expanded

    Examples:
      | page                     | reach                                                | trigger                    | title                 | activation              |
      | /sources                 | open the Mark verified dialog for "We Work Remotely" | C-EH-VERIFY-WHY-TRIGGER-SR | C-EH-VERIFY-WHY-TITLE | clicks                  |
      | /sources                 | open the Mark verified dialog for "We Work Remotely" | C-EH-VERIFY-WHY-TRIGGER-SR | C-EH-VERIFY-WHY-TITLE | taps                    |
      | /sources                 | open the Mark verified dialog for "We Work Remotely" | C-EH-VERIFY-WHY-TRIGGER-SR | C-EH-VERIFY-WHY-TITLE | focuses and presses Enter on |
      | /sources                 | open the Mark verified dialog for "We Work Remotely" | C-EH-VERIFY-WHY-TRIGGER-SR | C-EH-VERIFY-WHY-TITLE | focuses and presses Space on |
      | /sources                 | nothing                                              | C-EH-SRC-WHY-TRIGGER-SR    | C-EH-SRC-WHY-TITLE    | clicks                  |
      | /sources                 | nothing                                              | C-EH-SRC-WHY-TRIGGER-SR    | C-EH-SRC-WHY-TITLE    | taps                    |
      | /sources                 | nothing                                              | C-EH-SRC-WHY-TRIGGER-SR    | C-EH-SRC-WHY-TITLE    | focuses and presses Enter on |
      | /sources                 | nothing                                              | C-EH-SRC-WHY-TRIGGER-SR    | C-EH-SRC-WHY-TITLE    | focuses and presses Space on |
      | /stack-posts?view=hiring | nothing                                              | C-EH-HIRING-WHY-TRIGGER-SR | C-EH-HIRING-WHY-TITLE | clicks                  |
      | /stack-posts?view=hiring | nothing                                              | C-EH-HIRING-WHY-TRIGGER-SR | C-EH-HIRING-WHY-TITLE | taps                    |
      | /stack-posts?view=hiring | nothing                                              | C-EH-HIRING-WHY-TRIGGER-SR | C-EH-HIRING-WHY-TITLE | focuses and presses Enter on |
      | /stack-posts?view=hiring | nothing                                              | C-EH-HIRING-WHY-TRIGGER-SR | C-EH-HIRING-WHY-TITLE | focuses and presses Space on |

  # ── Sad path: no hover-only content (AC-13) ─────────────────

  @sad @ac-13
  Scenario Outline: Hovering a trigger or a help line opens nothing
    Given "ada@example.com" is signed in
    And she is on "<page>" and has done: <reach>
    When she hovers the pointer over the button named by <trigger> for 2 seconds
    And she hovers the pointer over the help line next to it for 2 seconds
    Then no popover labelled by <title> is open
    And the button reports that it is collapsed
    And no tooltip appears

    Examples:
      | page                     | reach                                                | trigger                    | title                 |
      | /sources                 | open the Mark verified dialog for "We Work Remotely" | C-EH-VERIFY-WHY-TRIGGER-SR | C-EH-VERIFY-WHY-TITLE |
      | /sources                 | nothing                                              | C-EH-SRC-WHY-TRIGGER-SR    | C-EH-SRC-WHY-TITLE    |
      | /stack-posts?view=hiring | nothing                                              | C-EH-HIRING-WHY-TRIGGER-SR | C-EH-HIRING-WHY-TITLE |

  @sad @ac-13
  Scenario: Every help explanation is readable without opening anything
    Given "ada@example.com" is signed in
    When she opens "/sources", the Mark verified dialog for "We Work Remotely", and "/stack-posts?view=hiring" in turn
    Then the texts of C-EH-SRC-HELP, C-EH-VERIFY-DESC, C-EH-VERIFY-BASIS-HELP and C-EH-HIRING-LINE are each visible with no popover open

  # ── Happy path: focus, closing, screen readers (AC-14, AC-15) ─

  @happy @ac-14 @ac-15
  Scenario Outline: Opening a popover moves focus into it so its title is announced first
    Given "ada@example.com" is signed in
    And she is on "<page>" and has done: <reach>
    When she focuses and presses Enter on the button named by <trigger>
    Then focus is inside the popover labelled by <title>
    And the popover is exposed to assistive technology as a dialog named by the text of <title>

    Examples:
      | page                     | reach                                                | trigger                    | title                 |
      | /sources                 | open the Mark verified dialog for "We Work Remotely" | C-EH-VERIFY-WHY-TRIGGER-SR | C-EH-VERIFY-WHY-TITLE |
      | /sources                 | nothing                                              | C-EH-SRC-WHY-TRIGGER-SR    | C-EH-SRC-WHY-TITLE    |
      | /stack-posts?view=hiring | nothing                                              | C-EH-HIRING-WHY-TRIGGER-SR | C-EH-HIRING-WHY-TITLE |

  @happy @ac-14
  Scenario Outline: Escape, outside click, outside tap, the close button and the trigger all close the popover and return focus
    Given "ada@example.com" is signed in
    And she is on "<page>" and has opened the popover labelled by <title>
    When she closes it by <close action>
    Then the popover is closed
    And focus is on the button named by <trigger>
    And the button reports that it is collapsed

    Examples:
      | page                     | title                 | trigger                    | close action                                   |
      | /sources                 | C-EH-SRC-WHY-TITLE    | C-EH-SRC-WHY-TRIGGER-SR    | pressing Escape                                |
      | /sources                 | C-EH-SRC-WHY-TITLE    | C-EH-SRC-WHY-TRIGGER-SR    | clicking outside the popover                   |
      | /sources                 | C-EH-SRC-WHY-TITLE    | C-EH-SRC-WHY-TRIGGER-SR    | tapping outside the popover                    |
      | /sources                 | C-EH-SRC-WHY-TITLE    | C-EH-SRC-WHY-TRIGGER-SR    | activating the button named by C-EH-POPOVER-CLOSE |
      | /sources                 | C-EH-SRC-WHY-TITLE    | C-EH-SRC-WHY-TRIGGER-SR    | activating the trigger again                   |
      | /stack-posts?view=hiring | C-EH-HIRING-WHY-TITLE | C-EH-HIRING-WHY-TRIGGER-SR | pressing Escape                                |
      | /stack-posts?view=hiring | C-EH-HIRING-WHY-TITLE | C-EH-HIRING-WHY-TRIGGER-SR | clicking outside the popover                   |
      | /stack-posts?view=hiring | C-EH-HIRING-WHY-TITLE | C-EH-HIRING-WHY-TRIGGER-SR | tapping outside the popover                    |
      | /stack-posts?view=hiring | C-EH-HIRING-WHY-TITLE | C-EH-HIRING-WHY-TRIGGER-SR | activating the button named by C-EH-POPOVER-CLOSE |
      | /stack-posts?view=hiring | C-EH-HIRING-WHY-TITLE | C-EH-HIRING-WHY-TRIGGER-SR | activating the trigger again                   |
  # The Mark verified surface's close actions, including Escape layered inside the dialog, are in mark-verified-help.feature.
  # The Hiring "Go to" links close the popover and move focus to the section heading instead; see hiring-view-help.feature.

  @happy @ac-15
  Scenario Outline: Tab reaches every link and the close button inside a popover
    Given "ada@example.com" is signed in
    And she is on "<page>" and has opened the popover labelled by <title> with the keyboard
    When she presses Tab repeatedly
    Then focus reaches, in order, <focusable controls>

    Examples:
      | page                     | title                 | focusable controls                                                                                                        |
      | /sources                 | C-EH-SRC-WHY-TITLE    | the button named by C-EH-POPOVER-CLOSE                                                                                    |
      | /stack-posts?view=hiring | C-EH-HIRING-WHY-TITLE | the button named by C-EH-POPOVER-CLOSE, then the links named by C-EH-HIRING-WHY-LINKS-GO, C-EH-HIRING-WHY-CHECK-GO and C-EH-HIRING-WHY-FEEDS-GO |

  @happy @ac-15
  Scenario: Popover body text is exposed to screen readers as text, not hidden
    Given "ada@example.com" is signed in
    And she has opened the popover labelled by C-EH-VERIFY-WHY-TITLE in the Mark verified dialog for "We Work Remotely"
    Then the accessibility tree inside that popover contains the texts of C-EH-VERIFY-WHY-P1, C-EH-VERIFY-WHY-P2, C-EH-VERIFY-WHY-EX-1, C-EH-VERIFY-WHY-EX-2, C-EH-VERIFY-WHY-EX-3 and C-EH-VERIFY-WHY-NOTE
    And the three examples are exposed as a list of 3 items

  @happy @ac-14
  Scenario: Only one help popover is open at a time on Job Sources
    Given "ada@example.com" is signed in
    And she is on "/sources" and has opened the popover labelled by C-EH-SRC-WHY-TITLE
    When she opens the Mark verified dialog for "We Work Remotely" and activates the button named by C-EH-VERIFY-WHY-TRIGGER-SR
    Then exactly one help popover is open, labelled by C-EH-VERIFY-WHY-TITLE

  # ── Boundary: viewport, touch targets, contrast, motion (AC-16) ─

  @boundary @ac-16
  Scenario Outline: Help lines wrap without horizontal scroll and popovers stay in the viewport
    Given "ada@example.com" is signed in
    And the viewport is <width>px wide and 800px tall
    And she is on "<page>" and has done: <reach>
    When she opens the popover labelled by <title>
    Then the page has no horizontal scroll
    And the help line next to the trigger wraps within its column
    And the trigger stays on the first line of the help line's row
    And the popover is fully inside the viewport with at least 16px to each side
    And the popover is <popover width> wide

    Examples:
      | width | page                     | reach                                                | title                 | popover width |
      | 375   | /sources                 | open the Mark verified dialog for "We Work Remotely" | C-EH-VERIFY-WHY-TITLE | 343px         |
      | 375   | /sources                 | nothing                                              | C-EH-SRC-WHY-TITLE    | 343px         |
      | 375   | /stack-posts?view=hiring | nothing                                              | C-EH-HIRING-WHY-TITLE | 343px         |
      | 1280  | /sources                 | open the Mark verified dialog for "We Work Remotely" | C-EH-VERIFY-WHY-TITLE | 352px         |
      | 1280  | /sources                 | nothing                                              | C-EH-SRC-WHY-TITLE    | 352px         |
      | 1280  | /stack-posts?view=hiring | nothing                                              | C-EH-HIRING-WHY-TITLE | 352px         |

  @boundary @ac-16
  Scenario: A long popover scrolls inside itself on a short viewport, with the title kept in view
    Given "ada@example.com" is signed in
    And the viewport is 375px wide and 560px tall
    And she is on "/stack-posts?view=hiring"
    When she opens the popover labelled by C-EH-HIRING-WHY-TITLE
    Then the popover is no taller than the space available in the viewport
    And its body scrolls inside the popover while the page does not scroll
    And the title and the button named by C-EH-POPOVER-CLOSE stay visible while the body scrolls

  @boundary @ac-16
  Scenario: Help lines still wrap at 320px and at 200% zoom
    Given "ada@example.com" is signed in
    And the viewport is 320px wide at 200% zoom
    When she opens "/sources" and then "/stack-posts?view=hiring"
    Then neither page has horizontal scroll caused by C-EH-SRC-HELP or C-EH-HIRING-LINE

  @boundary @ac-16
  Scenario Outline: Triggers, close buttons and Hiring links are at least 40px on coarse pointers
    Given "ada@example.com" is signed in
    And the device has a coarse pointer
    And she is on "<page>" and has opened the popover labelled by <title>
    Then the button named by <trigger> is at least 40px by 40px
    And the button named by C-EH-POPOVER-CLOSE is at least 40px by 40px
    And every link inside the popover is at least 40px tall

    Examples:
      | page                     | trigger                    | title                 |
      | /sources                 | C-EH-SRC-WHY-TRIGGER-SR    | C-EH-SRC-WHY-TITLE    |
      | /stack-posts?view=hiring | C-EH-HIRING-WHY-TRIGGER-SR | C-EH-HIRING-WHY-TITLE |

  @boundary @ac-16
  Scenario: The Mark verified trigger is at least 40px on a coarse pointer and at least 24px on a fine pointer
    Given "ada@example.com" is signed in
    And the Mark verified dialog for "We Work Remotely" is open
    Then on a coarse pointer the button named by C-EH-VERIFY-WHY-TRIGGER-SR is at least 40px by 40px
    And on a fine pointer it is at least 24px by 24px

  @boundary @ac-16
  Scenario Outline: Help text and the trigger icon meet WCAG 2.2 AA contrast in light and dark themes
    Given "ada@example.com" is signed in
    And the <theme> theme is active
    When she views each help line and each open popover on "/sources" and "/stack-posts?view=hiring"
    Then every help text has a contrast ratio of at least 4.5:1 against its background
    And every (i) icon has a contrast ratio of at least 3:1 against its background
    And an automated accessibility scan reports no violations on those surfaces

    Examples:
      | theme |
      | light |
      | dark  |

  @boundary @ac-16
  Scenario: With reduced motion the popover opens and closes without animation
    Given "ada@example.com" is signed in
    And the browser prefers reduced motion
    And she is on "/sources"
    When she activates the button named by C-EH-SRC-WHY-TRIGGER-SR
    Then the popover labelled by C-EH-SRC-WHY-TITLE appears with no transition
    And closing it removes it with no transition

  @manual @ac-14 @ac-15
  Scenario Outline: A screen reader announces the trigger state, the popover title and its content
    Given "ada@example.com" is signed in with <screen reader> on <platform>
    When she moves to and activates each of the three (i) triggers in turn
    Then the screen reader announces each trigger's "Why" name, that it is a button and that it is collapsed
    And after activation it announces the popover's title and then its content
    And after Escape it announces the trigger again

    Examples:
      | screen reader | platform           |
      | VoiceOver     | iOS Safari, 375px  |
      | VoiceOver     | macOS Safari, 1280px |
      | NVDA          | Windows Chrome, 1280px |

  # ── Safety and invariants (AC-17, AC-18, AC-19) ─────────────

  @sad @ac-17
  Scenario Outline: Opening and closing a help popover makes no network request
    Given "ada@example.com" is signed in
    And she is on "<page>" and has done: <reach>, and every query on the page has settled
    And every browser request from now on is recorded
    When she opens and then closes the popover labelled by <title>
    Then zero browser requests were made
    And zero requests went to a linkedin.com or google.com host

    Examples:
      | page                     | reach                                                | title                 |
      | /sources                 | open the Mark verified dialog for "We Work Remotely" | C-EH-VERIFY-WHY-TITLE |
      | /sources                 | nothing                                              | C-EH-SRC-WHY-TITLE    |
      | /stack-posts?view=hiring | nothing                                              | C-EH-HIRING-WHY-TITLE |

  @validation @ac-18
  Scenario: No server, contract or migration file changes
    Given the candidate branch feat/epic-0009-explanatory-help
    When its changed files are listed against origin/main 91109b4
    Then no changed file is under "apps/api", "packages/contracts" or a database migrations directory
    And the api's job_source_not_verified message is unchanged

  @validation @ac-18
  Scenario: New strings live in the entity copy files under their slot keys
    Given the candidate branch feat/epic-0009-explanatory-help
    Then every C-EH-VERIFY-*, C-EH-SRC-* string and the revised C-SRC-3 is defined in apps/web/src/entities/job-source/model/copy.ts
    And every C-EH-HIRING-* string is defined in apps/web/src/entities/stack-post/model/hiring-copy.ts
    And C-EH-POPOVER-CLOSE is defined in one copy file and reused by all three popovers
    And no help string is written inline in a component file

  @validation @ac-18
  Scenario: Existing Job Sources strings other than C-SRC-3 are unchanged
    Given the candidate's apps/web/src/entities/job-source/model/copy.ts
    When every existing jobSourceCopy string except C-SRC-3 is compared with origin/main 91109b4
    Then each compared string is identical byte for byte
    And the labels "Verification date" and "Basis for permitted use" are unchanged

  @validation @ac-18
  Scenario: The Alert feed verification dialogs are unchanged
    Given the candidate branch feat/epic-0009-explanatory-help
    Then verify-alert-source-dialog.tsx and its copy strings are unchanged from origin/main 91109b4
    And opening the Hiring Alert feeds permitted-use dialog shows no (i) trigger

  @manual @ac-19
  Scenario Outline: No help text claims permission, a terms check or legal advice
    Given the final copy deck and the candidate's copy files
    When the Copywriter and the independent code reviewer read every C-EH-* string and the revised C-SRC-3
    Then no string says or implies "<forbidden claim>"

    Examples:
      | forbidden claim                                              |
      | a named board permits automated access                       |
      | Google Alerts is permitted                                   |
      | Eve checked or verified a site's terms                       |
      | the help, the basis or the record is legal advice            |
      | who else can see the recorded basis                          |

  @validation @ac-19
  Scenario Outline: An automated copy check rejects forbidden phrases
    Given the candidate's C-EH-* strings and the revised C-SRC-3
    When they are scanned case-insensitively for "<phrase>"
    Then no string contains it

    Examples:
      | phrase           |
      | is permitted     |
      | are permitted    |
      | Eve checked      |
      | Eve verified     |
      | we checked       |
      | this is legal advice |

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-13
  Scenario Outline: A signed-out visitor never sees the help
    Given no one is signed in
    When the visitor opens "<page>"
    Then the visitor is sent to the sign-in page
    And none of the help lines or triggers are shown

    Examples:
      | page                     |
      | /sources                 |
      | /stack-posts?view=hiring |

  # ── Concurrent / race ───────────────────────────────────────
  # Not applicable: the help is static text with no shared state.

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   25  (23 automated, 2 @manual)
# Path coverage:     happy, sad, validation, boundary, permission; concurrent noted
# Gaps:              None for AC-13 to AC-19
# ─────────────────────────────────────────────────────────────────────
