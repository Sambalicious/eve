# Source: EPIC-0005 prd.r1.md — User story 5; Acceptance criteria 7.1-7.4 (plus 1.4, 4.8, 5.6, 5.7)
# Dates are shown in WAT (Africa/Lagos, UTC+1). Date format follows the existing dashboard format; the
#   examples use "20 Oct 2026" as the EPIC-0001 design spec does.
# r2: The stored kind is the code "post" or "article"; the row badge shows "Post" or "Article"
#   (C-SP-KIND-POST, C-SP-KIND-ARTICLE). Empty-state text quotes copy-deck.md (C-SP-POSTS-EMPTY-*).

Feature: Posts list on the Stack posts page
  As the Candidate
  I want a list of the LinkedIn posts and articles my Alert feeds find, newest first, with the technologies each one mentions
  So that I can choose what to read

  Background:
    Given the Candidate is signed in to the dashboard with their Google account

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-7.1
  Scenario: Stack posts are listed newest first by published date
    Given the Alert feed verification is recorded
    And these Stack posts are stored:
      | title              | published            | first seen           |
      | Hooks in practice  | 2026-10-18T09:00:00Z | 2026-10-21T07:00:00Z |
      | RSC deep dive      | 2026-10-20T09:00:00Z | 2026-10-20T13:00:00Z |
      | TypeScript at scale| 2026-10-19T09:00:00Z | 2026-10-20T13:00:00Z |
    When the Candidate opens the Stack posts page
    Then the "Posts" section lists "RSC deep dive", "TypeScript at scale", "Hooks in practice" in that order

  @happy @ac-7.1 @ac-5.7
  Scenario: A post with no readable date sorts by its first-seen time as its date
    Given the Alert feed verification is recorded
    And these Stack posts are stored:
      | title       | published            | first seen           |
      | Dated post  | 2026-10-20T09:00:00Z | 2026-10-20T13:00:00Z |
      | Undated post| (first seen used)    | 2026-10-21T07:00:00Z |
    When the Candidate opens the Stack posts page
    Then the "Posts" section lists "Undated post", "Dated post" in that order

  @happy @ac-7.1
  Scenario: Ties on published date are broken by first-seen time, newest first
    Given the Alert feed verification is recorded
    And these Stack posts are stored:
      | title    | published            | first seen           |
      | Earlier  | 2026-10-20T09:00:00Z | 2026-10-20T13:00:00Z |
      | Later    | 2026-10-20T09:00:00Z | 2026-10-21T01:00:00Z |
    When the Candidate opens the Stack posts page
    Then the "Posts" section lists "Later", "Earlier" in that order

  # r2: kind badge text C-SP-KIND-POST
  @happy @ac-7.2
  Scenario: A row shows title link, kind, snippet, WAT date, matched technologies and source label
    Given the Alert feed verification is recorded
    And the Alert feed labelled "React posts" is registered
    And a Stack post is stored with:
      | field                | value                                                                 |
      | canonical URL        | https://www.linkedin.com/posts/ada-obi_react-activity-1-abcd          |
      | kind                 | post                                                                  |
      | title                | Hooks in practice                                                     |
      | snippet              | What we learned moving a large app to React hooks and TypeScript.     |
      | published            | 2026-10-20T23:30:00Z                                                  |
      | matched technologies | React, TypeScript                                                     |
      | source feed          | React posts                                                           |
    When the Candidate opens the Stack posts page
    Then the row's title "Hooks in practice" links to "https://www.linkedin.com/posts/ada-obi_react-activity-1-abcd"
    And the row shows the kind badge "Post"
    And the row shows the snippet "What we learned moving a large app to React hooks and TypeScript."
    And the row shows the date "21 Oct 2026" labelled "Posted"
    And the row shows the matched technologies "React" and "TypeScript"
    And the row shows the source "React posts"

  # r1: 2-line snippet kept at 375px (D-E5-7)
  @boundary @ac-7.2
  Scenario Outline: A long snippet is clamped to 2 lines and stays in the row at each width
    Given the Alert feed verification is recorded
    And a Stack post is stored with a 1,000-character snippet
    And the viewport is <width>px wide
    When the Candidate opens the Stack posts page
    Then the row shows the snippet clamped to 2 lines
    And the full snippet text is present in the row for assistive technology

    Examples:
      | width |
      | 375   |
      | 1280  |

  # r1: a short snippet is not padded to 2 lines (D-E5-7)
  @boundary @ac-7.2
  Scenario: A one-line snippet at 375px takes one line
    Given the Alert feed verification is recorded
    And a Stack post is stored with the snippet "React 19 notes."
    And the viewport is 375px wide
    When the Candidate opens the Stack posts page
    Then the row shows the snippet "React 19 notes." on one line

  # r2: stored kind code "article", badge text C-SP-KIND-ARTICLE; title kept so the AC map stays stable
  @happy @ac-7.2
  Scenario: An article row shows the kind "article"
    Given the Alert feed verification is recorded
    And a Stack post of kind "article" with canonical URL "https://www.linkedin.com/pulse/why-we-moved-to-nextjs-ada-obi" is stored
    When the Candidate opens the Stack posts page
    Then the row shows the kind badge "Article"

  # r3: D-E5-10, C-SP-UNTITLED-POST / C-SP-UNTITLED-ARTICLE are final; C-SP-NEWTAB in the accessible name
  @empty-state @ac-7.2 @ac-1.3
  Scenario Outline: A row with an empty title shows the untitled link text
    Given the Alert feed verification is recorded
    And a Stack post of kind "<kind>" with an empty title and canonical URL "<url>" is stored
    When the Candidate opens the Stack posts page
    Then the row's title link reads "<text>" in muted text and points to "<url>"
    And the title link's accessible name is "<text> (opens in a new tab)"

    Examples:
      | kind    | url                                                 | text                      |
      | post    | https://www.linkedin.com/posts/ada-obi_x-1          | Untitled LinkedIn post    |
      | article | https://www.linkedin.com/pulse/why-we-moved-ada-obi | Untitled LinkedIn article |

  @happy @ac-7.2 @ac-1.4
  Scenario: The title link opens the canonical URL in a new tab without opener or referrer
    Given the Alert feed verification is recorded
    And a Stack post with canonical URL "https://www.linkedin.com/posts/ada-obi_x-1" is stored
    When the Candidate opens the Stack posts page
    Then the row's title link points to "https://www.linkedin.com/posts/ada-obi_x-1"
    And it opens in a new tab or window with rel "noopener noreferrer"

  @happy @ac-7.2 @ac-5.7
  Scenario: A post whose date fell back to first-seen says "Found"
    Given the Alert feed verification is recorded
    And a Stack post with no readable published or updated date was first seen "2026-10-21T07:00:00Z"
    When the Candidate opens the Stack posts page
    Then the row shows the date "21 Oct 2026" labelled "Found"

  @happy @ac-7.2 @ac-5.6
  Scenario: A row with no matched technology says so
    Given the Alert feed verification is recorded
    And a Stack post with no matched technologies is stored
    When the Candidate opens the Stack posts page
    Then the row shows "No listed technology in the snippet"

  @happy @ac-7.2 @ac-4.8
  Scenario: A row from a removed feed shows "Removed feed" as its source
    Given the Alert feed verification is recorded
    And a Stack post stored from the feed "React posts" which has since been removed
    When the Candidate opens the Stack posts page
    Then the row shows the source "Removed feed"

  # r1: mask per D-E5-2
  @happy @ac-7.2 @ac-4.1
  Scenario: A row from an unlabelled feed shows "Alert feed" with the last 6 digits as its source
    Given the Alert feed verification is recorded
    And the Alert feed "https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321" with no label is registered
    And a Stack post from that feed is stored
    When the Candidate opens the Stack posts page
    Then the row shows the source "Alert feed" with "654321"

  # ── Boundary: paging ────────────────────────────────────────

  @boundary @ac-7.1
  Scenario Outline: The list shows 50 posts per page with next and previous controls
    Given the Alert feed verification is recorded
    And <count> Stack posts are stored
    When the Candidate opens the Stack posts page
    Then the first page lists <first page> posts
    And the next-page control is <next>
    And the previous-page control is unavailable

    Examples:
      | count | first page | next        |
      | 1     | 1          | unavailable |
      | 49    | 49         | unavailable |
      | 50    | 50         | unavailable |
      | 51    | 50         | available   |
      | 2000  | 50         | available   |

  @boundary @ac-7.1
  Scenario: The next page continues the order and the previous page returns
    Given the Alert feed verification is recorded
    And 51 Stack posts are stored with distinct published dates
    When the Candidate opens the Stack posts page
    And moves to the next page
    Then the page lists 1 post, the oldest of the 51
    And the next-page control is unavailable
    And the previous-page control is available
    When the Candidate moves to the previous page
    Then the page lists the newest 50 posts

  @boundary @ac-7.1
  Scenario: The last of 2,000 posts is reachable on page 40
    Given the Alert feed verification is recorded
    And 2,000 Stack posts are stored
    When the Candidate pages forward to page 40
    Then the page lists 50 posts
    And the next-page control is unavailable

  @sad @ac-7.1
  Scenario: Requesting a page beyond the last returns no posts
    Given the Alert feed verification is recorded
    And 10 Stack posts are stored
    When the stored Stack posts are requested for page 3
    Then no Stack post is returned

  @validation @ac-7.1
  Scenario Outline: An invalid page request is refused
    Given the Alert feed verification is recorded
    When the stored Stack posts are requested for page "<page>"
    Then the request is refused with 400 "bad_request"

    Examples:
      | page |
      | 0    |
      | -1   |
      | abc  |
      | 1.5  |

  # ── Empty states ────────────────────────────────────────────

  # r2: copy C-SP-POSTS-EMPTY-UNVERIFIED-TITLE, -BODY, -ACTION
  @empty-state @ac-7.3
  Scenario: No verification yet points to the verification step
    Given no Alert feed verification is recorded
    When the Candidate opens the Stack posts page
    Then the "Posts" section shows the empty state "Posts start after verification"
    And the empty state shows "Record permitted use under Alert feeds, then add a feed."
    And its link "Go to Alert feeds" leads to the permitted-use verification in "Alert feeds"

  # r2: copy C-SP-POSTS-EMPTY-NOFEEDS-TITLE, -BODY
  @empty-state @ac-7.3
  Scenario: Verified with no feeds points to the Alert query strings and feed registration
    Given the Alert feed verification is recorded
    And no Alert feed is registered
    And no Stack post is stored
    When the Candidate opens the Stack posts page
    Then the "Posts" section shows the empty state "No Alert feeds yet"
    And the empty state shows "Create an alert from a query in Search links, then add its feed URL under Alert feeds."

  # r2: copy C-SP-POSTS-EMPTY-WAITING-TITLE, -BODY
  @empty-state @ac-7.3
  Scenario: Feeds registered but no posts yet
    Given the Alert feed verification is recorded
    And the Alert feed labelled "React posts" is registered
    And no Stack post is stored
    When the Candidate opens the Stack posts page
    Then the "Posts" section shows the empty state "No posts yet"
    And the empty state shows "Eve reads your feeds at 02:00, 08:00, 14:00 and 20:00 WAT and keeps only LinkedIn posts and articles."

  @empty-state @ac-7.3 @ac-4.8
  Scenario: Posts from removed feeds are still listed when no feed is registered
    Given the Alert feed verification is recorded
    And no Alert feed is registered
    And 2 Stack posts from a removed feed are stored
    When the Candidate opens the Stack posts page
    Then the "Posts" section lists the 2 posts
    And no empty state is shown in "Posts"

  # r2: names the shown and hidden empty-state titles (C-SP-POSTS-EMPTY-*)
  @empty-state @ac-7.3
  Scenario: Exactly one empty state is shown at a time
    Given the Alert feed verification is recorded
    And no Alert feed is registered
    And no Stack post is stored
    When the Candidate opens the Stack posts page
    Then the "Posts" section shows one empty state, "No Alert feeds yet"
    And neither "Posts start after verification" nor "No posts yet" is shown

  # ── Private feed URLs ───────────────────────────────────────

  @happy @ac-7.4
  Scenario: The posts list never shows a full feed URL
    Given the Alert feed verification is recorded
    And the Alert feed "https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321" with no label is registered
    And 3 Stack posts from that feed are stored
    When the stored Stack posts are requested
    Then the response does not contain "01234567890123456789/9876543210987654321"
    And the page text does not contain "01234567890123456789/9876543210987654321"

  # r1: the feed list never returns the full URL (D-E5-5)
  @happy @ac-7.4
  Scenario: Listing registered Alert feeds returns only labels and last 6 digits
    Given the Alert feed verification is recorded
    And the Alert feed "https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321" labelled "React posts" is registered
    When the registered Alert feeds are requested
    Then the response does not contain "01234567890123456789/9876543210987654321"
    And the response contains "React posts" and "654321"

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-7.1
  Scenario: New posts stored while the Candidate is on page 2 appear only after reload
    Given the Alert feed verification is recorded
    And 60 Stack posts are stored
    And the Candidate is viewing page 2 of the posts list
    When a scheduled read stores 3 new Stack posts
    Then page 2 is unchanged until the Candidate reloads or changes page

  # r4: @manual removed. Automated in apps/api/test/stack-posts-races.int-spec.ts,
  #   describe "posts-list.feature @concurrent @ac-7.1 (paging while retention deletes)":
  #   - "retention's delete of the 10 oldest is uncommitted while page 40 is served, then committed: no duplicate either time"
  #   - "the real retention (2,010 to 2,000) runs concurrently with 20 page-40 requests: every page is duplicate-free and matches its own total"
  @concurrent @ac-7.1
  Scenario: Paging while retention deletes rows never shows the same post twice on one page
    Given the Alert feed verification is recorded
    And 2,010 Stack posts are stored
    When retention deletes the 10 oldest while the Candidate requests page 40
    Then the returned page contains no duplicate post

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   27  (27 automated, 0 @manual) — 4 are Scenario Outlines
# Path coverage:     happy, sad, validation, boundary, empty-state, concurrent
# Gaps:              None from the PRD. r1 applied D-E5-5 (feed list has no full URL) and D-E5-7
#                    (2-line snippet at 375px).
# ─────────────────────────────────────────────────────────────────────
