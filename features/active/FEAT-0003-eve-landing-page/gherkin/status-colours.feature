# Design spec r3 (approved 2026-10-21): Style decisions P7, GitHub Primer success and danger tokens, app-wide.
# Contrast uses WCAG 2.x relative luminance. Light surfaces: background and popover (white), muted, the status muted grounds.
# Dark surfaces: background, popover, muted, the status muted grounds. Ratios in the spec are design targets; these scenarios set the floor.
Feature: GitHub success and danger colours
  As a Candidate or visitor reading a status
  I want success and error colours that read as GitHub's and stay legible
  So that I can tell what happened in either theme without straining

  # ── Text contrast ───────────────────────────────────────────

  @happy
  Scenario Outline: Success and destructive text meet 4.5:1 on every surface they sit on
    Given the app's colour tokens in the <theme> theme
    When <text token> is measured against <surface>
    Then the contrast ratio is at least 4.5:1

    Examples:
      | theme | text token           | surface              |
      | light | --success-text       | --background         |
      | light | --success-text       | --popover            |
      | light | --success-text       | --muted              |
      | light | --success-text       | --success-muted      |
      | light | --destructive-text   | --background         |
      | light | --destructive-text   | --popover            |
      | light | --destructive-text   | --muted              |
      | light | --destructive-text   | --destructive-muted  |
      | dark  | --success-text       | --background         |
      | dark  | --success-text       | --popover            |
      | dark  | --success-text       | --muted              |
      | dark  | --success-text       | --success-muted      |
      | dark  | --destructive-text   | --background         |
      | dark  | --destructive-text   | --popover            |
      | dark  | --destructive-text   | --muted              |
      | dark  | --destructive-text   | --destructive-muted  |

  @happy
  Scenario Outline: White text on filled success and destructive surfaces meets 4.5:1
    Given the app's colour tokens in the <theme> theme
    When <foreground> is measured against <fill>
    Then the contrast ratio is at least 4.5:1

    Examples:
      | theme | foreground                 | fill          |
      | light | --success-foreground       | --success     |
      | light | --destructive-foreground   | --destructive |
      | dark  | --success-foreground       | --success     |
      | dark  | --destructive-foreground   | --destructive |

  @happy
  Scenario Outline: Filled success and destructive marks meet 3:1 as graphics and borders
    Given the app's colour tokens in the <theme> theme
    When <fill> is measured against <surface>
    Then the contrast ratio is at least 3:1

    Examples:
      | theme | fill          | surface      |
      | light | --success     | --background |
      | light | --destructive | --background |
      | light | --destructive | --popover    |
      | dark  | --success     | --background |
      | dark  | --success     | --popover    |
      | dark  | --destructive | --background |
      | dark  | --destructive | --popover    |

  # ── Values ──────────────────────────────────────────────────

  @happy
  Scenario Outline: The tokens hold the GitHub Primer colours
    Given the app's colour tokens in the <theme> theme
    Then <token> renders as <hex> within 1 unit per sRGB channel

    Examples:
      | theme | token                | hex     |
      | light | --success-text       | #1a7f37 |
      | light | --success            | #1f883d |
      | light | --success-muted      | #dafbe1 |
      | light | --destructive-text   | #d1242f |
      | light | --destructive        | #cf222e |
      | light | --destructive-muted  | #ffebe9 |
      | dark  | --success-text       | #3fb950 |
      | dark  | --success            | #238636 |
      | dark  | --destructive-text   | #f85149 |
      | dark  | --destructive        | #da3633 |

  @happy
  Scenario Outline: Filled success and destructive surfaces carry white text in both themes
    Given the app's colour tokens in the <theme> theme
    Then --success-foreground and --destructive-foreground render as #ffffff

    Examples:
      | theme |
      | light |
      | dark  |

  @validation
  Scenario: Dark text tokens have their own values instead of copying the fill
    Given the app's colour tokens in the dark theme
    Then --success-text differs from --success
    And --destructive-text differs from --destructive

  @happy
  Scenario: Warning, info, cobalt and neutral tokens are unchanged
    Given the app's colour tokens before and after this change in both themes
    Then every warning, info, primary, ring and neutral token has the same value

  # ── Where the colours show ──────────────────────────────────

  @happy
  Scenario Outline: Rendered success and error text meets 4.5:1 in place
    Given the visitor's system theme is "<theme>"
    When <screen> shows <element>
    Then the element's text has at least 4.5:1 contrast against the surface directly behind it

    Examples:
      | theme | screen                                         | element                                              |
      | light | the Request access dialog                      | landing.request.email_error_format under the email field |
      | dark  | the Request access dialog                      | landing.request.email_error_format under the email field |
      | light | the Request access dialog with 501 note characters | landing.request.note_counter_over                |
      | dark  | the Request access dialog with 501 note characters | landing.request.note_counter_over                |
      | light | the landing hero frame at its end state        | the "Confirmed Submission" status badge              |
      | dark  | the landing hero frame at its end state        | the "Confirmed Submission" status badge              |
      | light | the landing hero at 1280 by 800                | hero fragment F3 label (landing.hero.fragment_confirmed) |
      | dark  | the landing hero at 1280 by 800                | hero fragment F3 label (landing.hero.fragment_confirmed) |
      | light | the signed-in dashboard                        | a success badge                                      |
      | dark  | the signed-in dashboard                        | a destructive badge                                  |

  @happy
  Scenario Outline: Toast icons use the text tokens and meet 3:1 on the toast surface
    Given the visitor's system theme is "<theme>"
    When a <tone> toast is visible
    Then its icon uses <text token>
    And the icon has at least 3:1 contrast against the toast surface
    And the toast text has at least 4.5:1 contrast against the toast surface

    Examples:
      | theme | tone    | text token         |
      | light | error   | --destructive-text |
      | dark  | error   | --destructive-text |
      | light | success | --success-text     |
      | dark  | success | --success-text     |

  @validation
  Scenario: Status colour is never the only signal
    When any success or destructive badge, field error or toast is shown
    Then it also shows an icon or text that names the state

  @boundary
  Scenario: Invalid field borders meet 3:1 in both themes
    Given the Request access dialog shows landing.request.email_error_format
    Then the email field border has at least 3:1 contrast against the dialog surface in the light theme
    And at least 3:1 in the dark theme

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   11  (4 scenarios, 7 outlines) expanding to 57 cases (all automated, 0 @manual)
# Path coverage:     happy, validation, boundary; colour tokens have no sad, permission or concurrent path
# Gaps:              "a success badge" and "a destructive badge" on the dashboard come from EPIC-0001 screens; QA picks any live instance.
# ─────────────────────────────────────────────────────────────────────
