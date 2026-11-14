# PRD AC 9.1 to 9.4. Copy keys landing.meta.*. Domain is PRD open question 4; scenarios use "https://eve.example" as a stand-in.
Feature: Meta tags and indexing
  As the Candidate sharing a link in a chat
  I want link previews and search engines to see the right title and description
  So that the shared link explains Eve before anyone opens it

  Background:
    Given the production domain is configured as "https://eve.example"

  # ── Happy path ──────────────────────────────────────────────

  @happy
  Scenario: The initial HTML holds the title, description and language without JavaScript
    When a client that runs no JavaScript requests "/"
    Then the HTML title is "Eve, the job assistant that asks instead of guessing" (landing.meta.title)
    And the meta description is "Eve finds roles you can be hired for, writes resumes from your own record and applies up to five times a day. Access is by invite." (landing.meta.description)
    And the document language is "en"
    And the HTML holds the light and dark theme-color tags

  @happy
  Scenario: The initial HTML holds Open Graph and Twitter card tags
    When a client that runs no JavaScript requests "/"
    Then the HTML holds these tags:
      | tag                  | value                                                                                                                         |
      | og:title             | Eve, the job assistant that asks instead of guessing                                                                          |
      | og:description       | Eve finds roles you can be hired for, writes resumes from your own record and applies up to five times a day. Access is by invite. |
      | og:type              | website                                                                                                                       |
      | og:url               | https://eve.example/                                                                                                          |
      | og:image:alt         | The Eve wordmark above the line "Applies for you. Asks instead of guessing."                                                  |
      | twitter:title        | Eve, the job assistant that asks instead of guessing                                                                          |
      | twitter:description  | Eve finds roles you can be hired for, writes resumes from your own record and applies up to five times a day. Access is by invite. |
      | twitter:image:alt    | The Eve wordmark above the line "Applies for you. Asks instead of guessing."                                                  |

  @happy
  Scenario: The social image is a static 1200 by 630 image on the configured domain
    When a client requests the og:image URL from "/"
    Then the image URL starts with "https://eve.example/"
    And the image is 1200 by 630 pixels
    And the image shows the Eve wordmark and "Applies for you. Asks instead of guessing." with no numbers

  @happy
  Scenario: The canonical link uses the configured domain
    When a client requests "/"
    Then the canonical link is "https://eve.example/"

  @happy
  Scenario: The favicon is the existing SVG
    When a client requests "/"
    Then the page icon link points to "favicon.svg"

  # ── Indexing ────────────────────────────────────────────────

  @happy
  Scenario Outline: Public pages are indexable
    When a client requests "<route>"
    Then the response carries no noindex directive in headers or meta tags

    Examples:
      | route    |
      | /        |
      | /privacy |

  @permission
  Scenario Outline: Sign-in and session-only routes send noindex
    When a client requests "<route>"
    Then the response carries a noindex directive

    Examples:
      | route         |
      | /sign-in      |
      | /dashboard    |
      | /applications |
      | /settings     |

  @boundary
  Scenario: The about page is not a duplicate indexable copy
    When a client requests "/about"
    Then the canonical link is "https://eve.example/"

  @happy
  Scenario: robots.txt allows the public pages
    When a client requests "/robots.txt"
    Then the file allows "/" and "/privacy"
    And the file disallows the request-access endpoint path

  # ── Boundary ────────────────────────────────────────────────

  @boundary
  Scenario: The meta description is under 160 characters
    Then landing.meta.description is 131 characters long
    And it is under 160 characters

  @boundary
  Scenario: The title is within 60 characters
    Then landing.meta.title is 52 characters long

  # ── Validation ──────────────────────────────────────────────

  @validation
  Scenario: Social preview copy passes the truthfulness rules
    Then the title, description, image text and image alt contain none of the forbidden phrases in truthfulness.feature
    And they contain no number other than "five"

  # ── Sad path ────────────────────────────────────────────────

  @sad
  Scenario: Release is blocked while the domain is undecided
    Given no production domain is configured
    When the release checklist runs for the production domain
    Then the release is blocked with the reason "domain not set: og:url, canonical, og:image and robots.txt"

  @sad
  Scenario: A scraper with a signed-in cookie still gets the landing meta
    Given the request to "/" carries a valid session cookie
    When a client that runs no JavaScript requests "/"
    Then the HTML title is "Eve, the job assistant that asks instead of guessing"

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   14  (14 automated, 0 @manual)
# Path coverage:     happy, sad, boundary, validation, permission
# Gaps:              Domain (PRD open question 4) is a stand-in. /about canonical is an assumption, not in PRD; confirm with Architect.
# ─────────────────────────────────────────────────────────────────────
