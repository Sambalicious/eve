# PRD AC 10.1 to 10.6.
Feature: Routing for the landing page
  As the Candidate
  I want "/" to send me to my dashboard when I'm signed in, and "/about" to show the page anyway
  So that the landing page never gets in my way and I can still demo it

  # ── Happy path ──────────────────────────────────────────────

  @happy
  Scenario: A signed-out visitor sees the landing page at the root
    Given the visitor has no session
    When the visitor opens "/"
    Then the landing page is shown
    And the browser address is "/"

  @happy
  Scenario: A signed-in Candidate opening the root lands on the dashboard
    Given the Candidate "owner@example.com" has a valid session
    When the Candidate opens "/"
    Then the browser shows "/dashboard"

  @happy
  Scenario: Back from the dashboard does not return to the root
    Given the Candidate "owner@example.com" has a valid session
    And the Candidate was on "https://example.org/start" before
    When the Candidate opens "/"
    And the browser shows "/dashboard"
    And the Candidate presses Back
    Then the browser shows "https://example.org/start"

  @happy
  Scenario: A signed-in Candidate sees the hero for at most one frame before the redirect
    Given the Candidate "owner@example.com" has a valid session
    When the Candidate opens "/" with frame-by-frame screen capture
    Then the hero headline "Applies for you. Asks instead of guessing." appears in at most 1 captured frame

  @happy
  Scenario: The about page shows the landing page to a signed-in Candidate with no redirect
    Given the Candidate "owner@example.com" has a valid session
    When the Candidate opens "/about"
    Then the landing page is shown
    And the browser address is "/about"

  @happy
  Scenario: On the about page a signed-in Candidate gets dashboard buttons
    Given the Candidate "owner@example.com" has a valid session
    When the Candidate opens "/about"
    Then the header button reads "Open dashboard" (landing.header.dashboard) and goes to "/dashboard"
    And the hero filled button reads "Open dashboard" (landing.hero.cta_dashboard) and goes to "/dashboard"
    And the section 6 filled button reads "Open dashboard" (landing.access.cta_dashboard) and goes to "/dashboard"

  @happy
  Scenario: On the about page a signed-out visitor gets Sign in buttons
    Given the visitor has no session
    When the visitor opens "/about"
    Then the header, hero and section 6 buttons each read "Sign in" and go to "/sign-in"
    And the browser address is "/about"

  @happy
  Scenario Outline: Public pages link back to the root through the wordmark
    Given the visitor has no session
    And the visitor is on "<page>"
    When the visitor activates the Eve wordmark
    Then the browser shows "/"

    Examples:
      | page     |
      | /sign-in |
      | /privacy |

  # ── Sad path ────────────────────────────────────────────────

  @sad
  Scenario: An expired session at the root shows the landing page with no error
    Given the visitor's session cookie expired at "2026-10-20T09:00:00Z"
    When the visitor opens "/"
    Then the landing page is shown
    And the browser address is "/"
    And no error message is shown

  @sad
  Scenario: A malformed session cookie at the root shows the landing page
    Given the visitor sends the session cookie value "not-a-valid-token"
    When the visitor opens "/"
    Then the landing page is shown
    And no error message is shown

  @sad
  Scenario: The root never sends a signed-out visitor to sign-in
    Given the visitor has no session
    When the visitor opens "/"
    Then the browser never shows "/sign-in" during the load

  @sad
  Scenario: The session check fails at the root
    Given the visitor has no session
    And the session check service returns a server error
    When the visitor opens "/"
    Then the landing page is shown
    And no error message is shown

  # ── Permission ──────────────────────────────────────────────

  @permission
  Scenario Outline: Session-only routes keep sending signed-out visitors to sign-in
    Given the visitor has no session
    When the visitor opens "<route>"
    Then the browser shows "/sign-in" with next set to "<route>"

    Examples:
      | route         |
      | /dashboard    |
      | /applications |
      | /settings     |

  @permission
  Scenario: The about page never redirects a signed-out visitor
    Given the visitor has no session
    When the visitor opens "/about"
    Then the browser never shows "/sign-in" during the load

  # ── Duplicate / idempotency ─────────────────────────────────

  @boundary
  Scenario: Reloading the root while signed out keeps the landing page
    Given the visitor has no session
    And the visitor is on "/"
    When the visitor reloads the page
    Then the landing page is shown
    And the browser address is "/"

  @boundary
  Scenario: A root URL with a hash keeps the hash for a signed-out visitor
    Given the visitor has no session
    When the visitor opens "/#access"
    Then the How access works section is in view below the sticky header
    And the browser address is "/#access"

  # ── Concurrent / race ───────────────────────────────────────

  @manual
  Scenario: Signing out in another tab, then opening the root, shows the landing page
    Given the Candidate "owner@example.com" is signed in in tab A and tab B
    And the Candidate signs out in tab B
    When the Candidate opens "/" in tab A
    Then the landing page is shown in tab A
    And no error message is shown

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   17  (16 automated, 1 @manual)
# Path coverage:     happy, sad, boundary, permission, duplicate, concurrent
# Gaps:              None for AC 10. Session-only route list in the outline is illustrative; QA uses routes.tsx.
# ─────────────────────────────────────────────────────────────────────
