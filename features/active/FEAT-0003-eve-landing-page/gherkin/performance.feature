# PRD AC 7.1 to 7.8, AC 10.3, AC 3.12. Budgets measured against a production build.
# r2: design-spec.r3.md Budget impact. Budgets are unchanged (route 50 KB, first load 400 KB, entry closure 245.1 KB);
# illustrations count against the route, Sonner against the entry closure. New: the 46 KB split rule and the entry-closure check.
Feature: Performance budgets and network hygiene
  As a prospective invitee on a mid-range phone
  I want the page to load fast and stay smooth
  So that I read the point before I give up

  Background:
    Given a production build of the web app is served
    And the visitor has no session

  # ── Happy path ──────────────────────────────────────────────

  @happy
  Scenario: LCP is under 2.5 seconds on mid-range mobile
    When Lighthouse runs the mobile preset with Slow 4G and 4x CPU slowdown on "/" 5 times
    Then the median largest contentful paint is under 2500 ms
    And the LCP element in every run is the headline or the subhead, never an illustration, hero fragment or the hero field

  @happy
  Scenario: CLS stays under 0.05 through load, sequence and scroll
    When the visitor opens "/" at 360 by 780
    And the sequence plays to its end state
    And the visitor scrolls to the footer
    Then the cumulative layout shift for the whole visit is under 0.05

  @happy
  Scenario: The hero frame contributes no layout shift
    When the visitor opens "/" at 1280 by 800 and the sequence finishes
    Then the layout shift attributed to the hero frame and its neighbours is 0

  @happy
  Scenario: No dropped frames or long tasks during motion
    Given Chrome performance tracing runs with 4x CPU slowdown
    When the visitor opens "/" at 1280 by 800, lets the sequence finish and scrolls to the footer
    Then the trace shows no frame dropped because of page work during the sequence, the fragment drift, the scroll effect or the reveals
    And the trace shows no task longer than 50 ms after LCP

  @happy
  Scenario: The landing route stays within its JavaScript budget with the illustrations
    When the production bundle report is generated
    Then the landing route's own JavaScript, including every illustration and the hero fragment code, is at most 50 KB gzipped, excluding the shared React, router and query runtime

  @boundary
  Scenario: Over 46 KB, the stops and limits illustrations move to their own chunk
    Given the production bundle report shows the landing route above 46 KB gzipped
    When the visitor opens "/" and stays in the first viewport
    Then the I-STOPS and I-LIMITS illustrations have not been requested
    When the visitor scrolls to within 600 px of the "When Eve stops and asks" section
    Then their chunk is requested
    And the illustrations appear in their reserved space with no layout shift

  @happy
  Scenario: The toast library fits the entry-closure budget
    When the production bundle report is generated
    Then the entry closure, including the toast library, is at most 245.1 KB gzipped
    And the toast library is not part of the landing route's own JavaScript

  @happy
  Scenario: First-load transfer stays within 400 KB
    When the visitor opens "/" with an empty cache at 1280 by 800 and scrolls to the footer
    Then the total compressed transfer until the network is idle is at most 400 KB, including the illustrations, the toast library and the landing styles

  @happy
  Scenario: No dashboard code loads before LCP for a signed-out visitor
    When the visitor opens "/"
    Then no dashboard page chunk is requested before LCP
    And dashboard preloading starts only after the page load event and an idle period

  @happy
  Scenario: Only the self-hosted fonts load and the two key files are preloaded
    When the visitor opens "/"
    Then font requests go only to the page's own origin for Geist and Bricolage Grotesque
    And the HTML preloads "geist-latin-wght-normal.woff2" and "bricolage-grotesque-latin-opsz-normal.woff2"

  @happy
  Scenario: The page uses no video, GIF, Lottie or autoplay media
    When the visitor opens "/"
    Then no request has a video, GIF or Lottie content type
    And every image on the page is SVG or a modern format with explicit width and height

  @happy
  Scenario: No new animation library ships
    When the production dependency list is compared with the main branch
    Then no animation library has been added

  # ── Third parties ───────────────────────────────────────────

  @happy
  Scenario: The page makes no third-party requests
    When the visitor opens "/", lets the sequence finish and scrolls to the footer
    Then every network request goes to the page's own origin

  @happy
  Scenario: The page sets no cookie beyond the existing session cookie
    When the visitor opens "/" with no cookies
    Then the browser holds no new cookie after the visit

  @sad
  Scenario: Third-party hosts are blocked and nothing breaks
    Given every request to a host other than the page's origin is blocked
    When the visitor opens "/"
    Then the page renders in full
    And the browser console shows no failed request

  # ── Sad path ────────────────────────────────────────────────

  @sad
  Scenario: Font files fail to load
    Given every font file request fails
    When the visitor opens "/" at 360 by 780
    Then the headline and all text render in the metric-matched fallback faces
    And all text is readable with no invisible text period
    And the cumulative layout shift is under 0.05

  @sad
  Scenario: Late font swap causes no layout shift
    Given font files arrive 3 seconds after the HTML
    When the visitor opens "/" at 1280 by 800
    Then the swap from fallback to web font shifts no element
    And the sequence does not start until fonts are ready or 300 ms have passed

  @sad
  Scenario: Slow JavaScript still paints the headline at full opacity
    Given the landing route script takes 8 seconds to arrive
    When the visitor opens "/" with a prerendered or server-sent HTML shell
    Then the headline, subhead and section text are painted and readable before the script runs

  @sad
  Scenario: A signed-in redirect does not slow the signed-out LCP
    Given the session check takes 1500 ms to respond for a visitor with no session
    When Lighthouse runs the mobile preset on "/" 5 times
    Then the median largest contentful paint is under 2500 ms

  # ── Boundary ────────────────────────────────────────────────

  @boundary
  Scenario: Animation layer hints exist only while needed
    When the sequence has finished
    Then no frame element keeps a will-change hint
    And only the drift wrappers of visible hero fragments carry a will-change hint, at most 4

  @boundary
  Scenario: The hero field costs no paint after LCP
    Given Chrome performance tracing runs with 4x CPU slowdown
    When the visitor opens "/" at 1280 by 800 and waits 10 seconds after the sequence finishes
    Then the trace shows no repaint of the hero field after LCP
    And no hero field, illustration or hero fragment uses a blur filter or backdrop blur

  @happy
  Scenario: Leaving the page stops the fragment drift and scroll handling
    Given the fragments are drifting
    When the visitor activates the hero "Sign in" button
    Then no fragment animation, observer or scroll listener from the landing page remains active on "/sign-in"

  @boundary
  Scenario: Leaving the page tears down the player
    Given the sequence is at 1500 ms
    When the visitor activates the hero "Sign in" button
    Then no frame animation, observer or listener from the landing page remains active on "/sign-in"

  @manual
  Scenario: The hero sequence looks smooth on a real mid-range phone
    Given a mid-range Android phone on a throttled 4G connection
    When the tester opens "/" and watches the sequence twice using Replay
    Then the sequence shows no visible stutter or jump

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   24  (23 automated, 1 @manual)
# Path coverage:     happy, sad, boundary
# Gaps:              "Slow JavaScript" content readability depends on the Architect's prerender choice (PRD assumption). If "/" stays client-rendered, that scenario cannot pass and becomes BLOCKER[architect].
# ─────────────────────────────────────────────────────────────────────
