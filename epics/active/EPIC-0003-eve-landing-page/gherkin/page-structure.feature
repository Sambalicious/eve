# PRD AC 1.1 to 1.8 (r2: AC 1.2 item 6 and AC 1.4). r2 of this file: design-spec.r3.md S1 changes 1 to 6 (grounds, display type, Persuade tokens).
# Visible text uses copy-deck.md keys; the quoted string is the key's exact copy.
Feature: Landing page structure and sections
  As a prospective invitee
  I want one plain page that explains Eve in order
  So that I can decide whether to accept the invite

  Background:
    Given the visitor has no session
    And the visitor opens "/" at 1280 by 800

  # ── Happy path ──────────────────────────────────────────────

  @happy
  Scenario: The page renders outside the app shell
    Then the landing page is shown
    And the app sidebar, app header and inset panel are absent from the page

  @happy
  Scenario: Sections appear in the required order
    Then the page regions appear in this order:
      | order | region                  | heading                                    |
      | 1     | header                  |                                            |
      | 2     | hero                    | "Applies for you. Asks instead of guessing." |
      | 3     | How Eve works           | "How Eve works"                            |
      | 4     | When Eve stops and asks | "When Eve stops and asks"                  |
      | 5     | Limits you control      | "Limits you control"                       |
      | 6     | How access works        | "How access works"                         |
      | 7     | footer                  |                                            |

  @happy
  Scenario: Sections are divided by a ground change or one hairline, never both, and none is boxed
    Then the section grounds run in this order:
      | section                 | ground                             |
      | hero                    | hero colour field                  |
      | hero frame and steps    | background                         |
      | When Eve stops and asks | persuade tint, full bleed          |
      | Limits you control      | background                         |
      | How access works        | persuade tint with a faint field   |
      | footer                  | background                         |
    And the steps section starts with exactly one 1px top rule in the border token colour
    And no section whose ground differs from the one above starts with a top rule
    And no section sits inside a card, panel border or shadow

  @happy
  Scenario: The header holds the wordmark and an outline Sign in button
    Then the header shows the Eve wordmark set in Bricolage Grotesque
    And the header shows the link "How access works" (landing.header.access_link)
    And the header shows the button "Sign in" (landing.header.sign_in) in the outline style

  @happy
  Scenario: The hero holds the headline, subhead, actions, note and frame
    Then the only level-1 heading reads "Applies for you. Asks instead of guessing." (landing.hero.headline)
    And the subhead reads "Eve finds roles you can be hired for and writes resumes from your record. At most five applications a day." (landing.hero.subhead)
    And the hero shows the filled button "Sign in" (landing.hero.cta)
    And the hero shows the link "How access works" (landing.hero.access_link)
    And the hero note reads "Access is by invite only. There is no sign-up." (landing.hero.note)
    And the hero product frame sits below the hero text

  @happy
  Scenario: How Eve works lists five numbered steps
    Then the How Eve works section lists these steps in order:
      | number | title                       | key                          |
      | 01     | Find postings               | landing.steps.step_1_title   |
      | 02     | Check Eligibility and Match | landing.steps.step_2_title   |
      | 03     | Write Tailored Documents    | landing.steps.step_3_title   |
      | 04     | Apply                       | landing.steps.step_4_title   |
      | 05     | Report by email             | landing.steps.step_5_title   |
    And each step shows the one sentence from its matching landing.steps.step_N_body key

  @happy
  Scenario: When Eve stops and asks lists all nine Blocked reasons
    Then the section intro reads "Some answers belong to you. When Eve reaches one, it pauses that Application, marks it Blocked and emails you. It doesn't guess." (landing.stops.intro)
    And the section lists exactly these items in order:
      | item                                                              |
      | A required question with no Approved Answer yet                   |
      | A login to an employer site                                       |
      | Email verification                                                |
      | A CAPTCHA                                                         |
      | An assessment or test                                             |
      | A declaration you would have to sign                              |
      | A request for personal data, such as bank details or an ID number |
      | A second application at the same company                          |
      | A form it can't finish                                            |
    And the closing line reads "Eve doesn't create accounts, solve CAPTCHAs, take assessments or sign declarations for you." (landing.stops.close)

  @happy
  Scenario: Limits you control lists five limits
    Then the section intro reads "Nothing goes out on its own until you've checked Eve's work." (landing.limits.intro)
    And the section lists these terms and values:
      | term            | value                                                                                                        |
      | Daily cap       | Up to five automatic Applications a day. It's a ceiling, not a target.                                       |
      | Activation Gate | You approve your Career Profile and five complete sample Applications before Eve sends anything by itself.  |
      | Pause           | One switch stops all of your automation until you turn it back on.                                           |
      | Cost ceiling    | Running costs are capped at USD 50 a month. Paid automation pauses before that limit is crossed.             |
      | Outcomes        | You record replies from employers yourself. Eve doesn't read your inbox.                                     |

  @happy
  Scenario: How access works explains invite-only access and ends with Sign in
    Then the section shows "Eve is invite-only. The person who runs this installation invites people by their Google account email." (landing.access.invite)
    And the section shows "There's no sign-up form and no waitlist. Without an invite, sign-in won't let you in." (landing.access.no_signup)
    And the section shows landing.access.request_note followed by the outline button "Request access" (landing.access.request_button)
    And the section shows "Got an invite? Sign in with the Google account it was sent to." (landing.access.signed_invite)
    And the section ends with the filled button "Sign in" (landing.access.cta)

  @happy
  Scenario: The footer holds only the wordmark and a Privacy link
    Then the footer shows the Eve wordmark linking to "/"
    And the footer shows the link "Privacy" (landing.footer.privacy) to "/privacy"
    And the footer holds no other link or control

  # ── Primary actions and outbound links ──────────────────────

  @happy
  Scenario Outline: Every Sign in control goes to the sign-in page
    When the visitor activates the "Sign in" control in the <location>
    Then the browser shows "/sign-in"

    Examples:
      | location  |
      | header    |
      | hero      |
      | section 6 |

  @happy
  Scenario: The page offers only sign-in, in-page jumps, Privacy and Request access as actions
    Then every link on the page goes to one of "/sign-in", "/", "/privacy" or "#access"
    And the only button that leaves no URL is "Request access" (landing.access.request_button), which opens the request dialog
    And the page holds no "mailto:" link
    And no control offers sign-up, a waitlist, pricing or payment

  @happy
  Scenario: The hero access link jumps to section 6 and moves focus to its heading
    When the visitor activates the hero link "How access works"
    Then the How access works section is in view below the sticky header
    And focus is on the heading "How access works" (landing.access.title)

  # ── Boundary ────────────────────────────────────────────────

  @boundary
  Scenario Outline: At most one filled button is visible at any scroll position
    Given the visitor opens "/" at <width> by <height>
    When the visitor scrolls the page from top to bottom in 100px steps
    Then at every step at most one filled button is inside the viewport
    And the header button is in the outline style at every step

    Examples:
      | width | height |
      | 360   | 780    |
      | 768   | 1024   |
      | 1280  | 800    |
      | 1280  | 1600   |

  @boundary
  Scenario: Text blocks stay within the reading width
    Given the visitor opens "/" at 1440 by 900
    Then every heading and paragraph block is at most 760px wide
    And the hero frame and the step columns are at most 1120px wide

  # ── Visual system ───────────────────────────────────────────

  @happy
  Scenario: The page uses only design-system tokens and faces
    Then every colour on the page resolves to a DESIGN.md token or a landing Persuade token
    And Persuade tokens are defined only inside the landing page, not on the app root
    And cobalt appears only on the primary button, links, focus indicators, illustration strokes, the stops icon discs and the headline's second line
    And the azure accent appears on no text, link or control
    And every text element is set in Geist except the wordmark and display headings, which use Bricolage Grotesque
    And no content element has a gradient or a drop shadow, except the hero colour field and the hero fragments

  @happy
  Scenario Outline: Display headings use the Persuade sizes
    Given the viewport is <width> by 900
    When the visitor opens "/"
    Then the headline is <h1> px in Bricolage Grotesque
    And each section heading is <h2> px, within 1 px

    Examples:
      | width | h1 | h2 |
      | 375   | 40 | 28 |
      | 1280  | 76 | 42 |

  @happy
  Scenario: Stops reasons show cobalt icons in tinted discs
    When the visitor scrolls to "When Eve stops and asks"
    Then each of the nine reasons shows its icon in cobalt inside a 32 px tinted disc
    And each icon is hidden from assistive technology

  @happy
  Scenario: The decorative footer wordmark reserves its space and is hidden from assistive tech
    Then the outline footer wordmark is hidden from assistive technology
    And the outline footer wordmark has explicit width and height before the page loads
    And the outline footer wordmark does not move after first paint

  @happy
  Scenario Outline: The page follows the stored or system theme
    Given the visitor's <source> is "<theme>"
    When the visitor opens "/"
    Then the page renders in the <theme> theme tokens
    And the page shows no theme toggle

    Examples:
      | source            | theme |
      | stored theme      | light |
      | stored theme      | dark  |
      | system preference | light |
      | system preference | dark  |

  # ── Empty state ─────────────────────────────────────────────

  @sad
  Scenario: The page has no loading or error state of its own
    Given the API is unreachable
    When the visitor opens "/"
    Then the full landing page content is shown
    And no error message is shown

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   21  (21 automated, 0 @manual)
# Path coverage:     happy, sad, boundary, empty-state
# Gaps:              None for AC 1. The request row and dialog live in request-access.feature.
# ─────────────────────────────────────────────────────────────────────
