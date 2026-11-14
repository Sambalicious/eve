# Source: EPIC-0005 prd.r1.md — User stories 1-5; Acceptance criteria 1.1-1.4
# AC IDs are the numbered criteria in prd.md (1.2 = section 1, second bullet).
# Auth and CSRF errors are the existing EPIC-0001 api-contract.md codes and text:
#   unauthenticated (401) "Sign in to continue.", session_expired (401), csrf_invalid (403)
#   "The request is missing a valid CSRF token."
# r2: Displayed copy quotes copy-deck.md and cites its C-SP-* key (toasts C-SP-VERIFY-SAVED, C-SP-FEED-ADDED,
#   C-SP-REMOVE-DONE; copy feedback C-SP-LIVE-COPIED, C-SP-COPY-ERR; removal failure C-SP-ERR-API for a 4xx with a
#   message, C-SP-REMOVE-ERR-NET for an Eve 5xx or network failure, per design-spec.r1.md error routing).
# Writes on this page: record/update verification (AC 3), register feed (AC 4.1-4.4), remove feed (AC 4.8).

Feature: Stack posts page
  As the Candidate
  I want a Stack posts page in the dashboard
  So that I can open stack searches, manage my Alert feeds and read the Stack posts Eve found in one place

  # ── Happy path ──────────────────────────────────────────────

  # r1: sidebar placement per D-E5-6
  @happy @ac-1.1
  Scenario: The sidebar has a "Stack posts" entry in the Work group after Documents that opens the Stack posts page
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate views the dashboard sidebar
    Then the Work group has an entry "Stack posts" with the Newspaper icon
    And it comes directly after "Documents"
    When the Candidate chooses "Stack posts" in the sidebar
    Then the Stack posts page is shown
    And the "Stack posts" sidebar entry is marked as the current page

  # r1: the entry is apart from Job Sources (D-E5-6, AC 9.2)
  @happy @ac-1.1 @ac-9.2
  Scenario: The "Stack posts" entry is not in the same group as Job Sources
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate views the dashboard sidebar
    Then "Stack posts" is in the Work group
    And "Job Sources" stays in the Setup group

  @happy @ac-1.1
  Scenario: The Stack posts page shows its three sections in order
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate opens the Stack posts page
    Then the page shows the sections "Search links", "Alert feeds" and "Posts" in that order

  @happy @ac-1.1
  Scenario: The three sections are shown even on a new installation
    Given the Candidate is signed in to the dashboard with their Google account
    And the stored Job criteria have no frameworks and no technologies
    And no Alert feed verification is recorded
    And no Alert feed is registered
    When the Candidate opens the Stack posts page
    Then the page shows the sections "Search links", "Alert feeds" and "Posts" in that order

  # r2: toast text per write (C-SP-VERIFY-SAVED, C-SP-FEED-ADDED, C-SP-REMOVE-DONE)
  @happy @ac-1.2
  Scenario Outline: A successful write on the page shows a success toast
    Given the Candidate is signed in to the dashboard with their Google account
    And <precondition>
    When the Candidate <write action>
    Then the toast "<toast>" is shown
    And the request carried the session's CSRF token

    Examples:
      | precondition                                                                                   | write action                                                                                                   | toast               |
      | no Alert feed verification is recorded                                                         | records the verification with date "2026-10-20" and basis "Reviewed Google Alerts terms; RSS delivery is offered for this use." | Verification saved. |
      | the Alert feed verification is recorded with date "2026-10-20"                                 | updates the verification date to "2026-10-21"                                                                  | Verification saved. |
      | the Alert feed verification is recorded and the feed URL answers with a valid Atom feed        | registers the Alert feed "https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321"        | Alert feed added.   |
      | the Alert feed "https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321" is registered | removes that Alert feed                                                                                        | Alert feed removed. |

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-1.2
  Scenario: A refused feed registration shows the API's error and keeps the typed URL and label
    Given the Candidate is signed in to the dashboard with their Google account
    And the Alert feed verification is recorded
    And the Alert feed "https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321" is registered
    When the Candidate enters the URL "https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321" and the label "React posts"
    And submits the Alert feed registration
    Then the error "This feed is already registered." is shown
    And the URL field still holds "https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321"
    And the label field still holds "React posts"

  @sad @ac-1.2
  Scenario: A refused verification shows the API's error and keeps the typed date and basis
    Given the Candidate is signed in to the dashboard with their Google account
    And no Alert feed verification is recorded
    And the server will refuse the next verification save with a field-level error on the date
    When the Candidate enters the date "2026-10-20" and the basis "Reviewed Google Alerts terms."
    And submits the verification
    Then the API's error is shown for the date field
    And the date field still holds "2026-10-20"
    And the basis field still holds "Reviewed Google Alerts terms."

  # r2: 4xx message verbatim (C-SP-ERR-API); Eve 5xx or network failure shows C-SP-REMOVE-ERR-NET
  @sad @ac-1.2
  Scenario Outline: A failed feed removal shows the API's error and keeps the feed listed
    Given the Candidate is signed in to the dashboard with their Google account
    And the Alert feed labelled "React posts" is registered
    And the server will answer the next feed removal with <failure>
    When the Candidate removes the Alert feed "React posts"
    Then the alert "<shown>" is shown
    And the Alert feed "React posts" is still listed
    And Eve still reads the Alert feed "React posts" on the next scheduled run

    Examples:
      | failure                                                      | shown                                                          |
      | a 4xx error with the stub message "Stub removal refusal."    | Stub removal refusal.                                          |
      | a 500 error with the message "Internal error"                | Couldn't remove the Alert feed. Eve still reads it. Try again. |
      | a network failure                                            | Couldn't remove the Alert feed. Eve still reads it. Try again. |

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-1.2
  Scenario: A visitor who is not signed in cannot open the Stack posts page
    Given the browser has no dashboard session
    When the visitor opens the Stack posts page
    Then the sign-in page is shown
    And no search links, Alert feeds or Stack posts are returned

  @permission @ac-1.2
  Scenario Outline: Reading Stack posts page data without a session is refused
    Given the browser has no dashboard session
    When the visitor requests <data>
    Then the request is refused with 401 "unauthenticated" and the message "Sign in to continue."

    Examples:
      | data                               |
      | the Alert feed verification        |
      | the registered Alert feeds         |
      | the stored Stack posts             |

  @permission @ac-1.2
  Scenario: An expired session is sent to sign in again
    Given the Candidate's dashboard session has expired
    When the Candidate opens the Stack posts page
    Then the request is refused with 401 "session_expired"
    And the sign-in page is shown

  @permission @ac-1.2
  Scenario Outline: A write without a valid CSRF token is refused and changes nothing
    Given the Candidate is signed in to the dashboard with their Google account
    And the Alert feed verification is recorded with date "2026-10-20" and basis "Reviewed Google Alerts terms."
    And the Alert feed labelled "React posts" is registered
    When a request to <write> is sent <token state>
    Then the request is refused with 403 "csrf_invalid" and the message "The request is missing a valid CSRF token."
    And the verification still has date "2026-10-20" and basis "Reviewed Google Alerts terms."
    And the registered Alert feeds are still only "React posts"
    And no request is made to "www.google.com"

    Examples:
      | write                                                                                                 | token state                    |
      | update the verification date to "2026-10-21"                                                          | without a CSRF token           |
      | update the verification date to "2026-10-21"                                                          | with a wrong CSRF token        |
      | register "https://www.google.com/alerts/feeds/11111111111111111111/22222222222222222222"              | without a CSRF token           |
      | register "https://www.google.com/alerts/feeds/11111111111111111111/22222222222222222222"              | with a wrong CSRF token        |
      | remove the Alert feed "React posts"                                                                   | without a CSRF token           |
      | remove the Alert feed "React posts"                                                                   | with a wrong CSRF token        |

  @permission @ac-1.2
  Scenario Outline: A write without a session is refused before the CSRF check
    Given the browser has no dashboard session
    When a request to <write> is sent with any CSRF token
    Then the request is refused with 401 "unauthenticated"
    And nothing is stored

    Examples:
      | write                                                                                     |
      | record the verification with date "2026-10-20" and basis "Reviewed Google Alerts terms."  |
      | register "https://www.google.com/alerts/feeds/11111111111111111111/22222222222222222222"  |
      | remove an Alert feed                                                                      |

  # ── Accessibility ───────────────────────────────────────────

  @happy @ac-1.3
  Scenario: Every control on the page is reachable and operable by keyboard alone
    Given the Candidate is signed in to the dashboard with their Google account
    And the stored frameworks are "React" and the stored technologies are "TypeScript"
    And the Alert feed verification is recorded
    And the Alert feed labelled "React posts" is registered
    And 51 Stack posts are stored
    When the Candidate moves through the Stack posts page using only the keyboard
    Then every link, copy button, form field, submit action, remove action and page control receives focus in reading order
    And each can be activated from the keyboard

  # r3: N-1, design-spec.r1.md "Motion": new feed row fades in 150ms, removed row fades out 120ms,
  #   siblings reflow without animation; all off under reduced motion
  @happy @ac-1.3
  Scenario Outline: Alert feed rows fade in and out only when reduced motion is not requested
    Given the Candidate is signed in to the dashboard with their Google account
    And the Alert feed verification is recorded
    And the Alert feed labelled "React posts" is registered
    And FEED_B answers with HTTP 200 and a valid Atom feed
    And the browser reports prefers-reduced-motion "<preference>"
    When the Candidate <action>
    Then the <row> <motion>
    And the other feed rows move to their new places without animation
    And the feed list ends in the same state with either preference

    Examples:
      | preference    | action                                                  | row                      | motion                                                        |
      | no-preference | registers FEED_B with the label "TS posts"              | new row "TS posts"       | fades in from opacity 0 to 1 over 150ms                       |
      | no-preference | removes the Alert feed "React posts"                    | removed row "React posts"| fades out from opacity 1 to 0 over 120ms, then leaves the list |
      | reduce        | registers FEED_B with the label "TS posts"              | new row "TS posts"       | appears at full opacity at once, with no transition            |
      | reduce        | removes the Alert feed "React posts"                    | removed row "React posts"| leaves the list at once, with no transition                    |

  # r3: N-1, focus and announcements do not wait for the fade
  @happy @ac-1.3
  Scenario: Removing a feed during its fade-out leaves focus and the list consistent
    Given the Candidate is signed in to the dashboard with their Google account
    And the Alert feed verification is recorded
    And the Alert feeds labelled "React posts" and "TS posts" are registered
    And the browser reports prefers-reduced-motion "no-preference"
    When the Candidate removes the Alert feed "React posts" using only the keyboard
    Then the toast "Alert feed removed." is shown
    And keyboard focus is on a control that stays in the page, not on the fading row
    And after 120ms the list shows only "TS posts"

  @happy @ac-1.3
  Scenario: Every control on the page has an accessible name
    Given the Candidate is signed in to the dashboard with their Google account
    And the stored frameworks are "React" and the stored technologies are "TypeScript"
    And the Alert feed labelled "React posts" is registered
    When the Candidate opens the Stack posts page
    Then every link, copy button, form field and action on the page has an accessible name
    And each copy button's accessible name identifies the query string it copies
    And each remove action's accessible name identifies the Alert feed it removes

  # r2: error text per field (C-SP-VERIFY-BASIS-ERR, C-SP-VERIFY-DATE-FUTURE, C-SP-FEED-URL-ERR-FORMAT, C-SP-FEED-LABEL-ERR-LONG)
  # r3: rows added for C-SP-VERIFY-BASIS-ERR-CHARS and C-SP-FEED-LABEL-ERR-CHARS (SEC-E5-06)
  @validation @ac-1.3
  Scenario Outline: A field validation error is linked to its field and announced
    Given the Candidate is signed in to the dashboard with their Google account
    And <precondition>
    When the Candidate submits <form> with <bad input>
    Then the error "<error>" is shown next to the <field> field
    And the <field> field is described by that error
    And the screen reader announces that error

    Examples:
      | precondition                               | form                       | bad input                                   | field | error                                                                                     |
      | no Alert feed verification is recorded     | the verification           | an empty basis                              | basis | Enter the basis for permitted use.                                                        |
      | no Alert feed verification is recorded     | the verification           | the date "2099-01-01"                       | date  | Enter today or an earlier date.                                                           |
      | the Alert feed verification is recorded    | the Alert feed registration| the URL "https://www.google.com/search?q=x" | URL   | This isn't a Google Alerts feed URL. Those start with https://www.google.com/alerts/feeds/ |
      | the Alert feed verification is recorded    | the Alert feed registration| a label of 61 characters                    | label | Use 60 characters or fewer.                                                               |
      | no Alert feed verification is recorded     | the verification           | a basis containing U+0000                   | basis | The basis has hidden characters Eve can't save. Type it again or paste it as plain text.  |
      | the Alert feed verification is recorded    | the Alert feed registration| a label containing a tab                    | label | The label has a tab or hidden character. Type it again.                                   |

  # r2: copy feedback C-SP-COPIED and C-SP-LIVE-COPIED
  @happy @ac-1.3
  Scenario: A copy button announces success to screen readers
    Given the Candidate is signed in to the dashboard with their Google account
    And the stored frameworks are "Next.js" and "NestJS" and no technologies are stored
    When the Candidate activates the copy button for the Google Alerts posts query string
    Then the clipboard holds "site:linkedin.com/posts (\"Next.js\" OR \"NestJS\") -hiring -job"
    And the copy button's label reads "Copied"
    And the screen reader announces "Posts query copied."

  # r2: failure copy C-SP-COPY-ERR; success copy C-SP-LIVE-COPIED is not used
  @sad @ac-1.3
  Scenario: A copy that the browser refuses is announced as failed, not as copied
    Given the Candidate is signed in to the dashboard with their Google account
    And the stored frameworks are "React"
    And the browser refuses clipboard access
    When the Candidate activates the copy button for the Google Alerts posts query string
    Then the screen reader announces "Couldn't copy. The query is selected, so press Ctrl+C or Cmd+C."
    And "Posts query copied." is not announced
    And the copy button's label does not read "Copied"

  # ── External links ──────────────────────────────────────────

  @happy @ac-1.4
  Scenario Outline: Every LinkedIn and Google link on the page opens in a new tab without referrer or opener
    Given the Candidate is signed in to the dashboard with their Google account
    And the stored frameworks are "React" and the stored technologies are "TypeScript"
    And the Alert feed verification is recorded
    And the Stack post "https://www.linkedin.com/posts/ada-obi_react-activity-7250000000000000000-abcd" is stored
    When the Candidate opens the Stack posts page
    Then the <link> opens in a new tab or window
    And the <link> carries rel "noopener noreferrer"

    Examples:
      | link                                           |
      | LinkedIn content search link                   |
      | Google posts search link                       |
      | Google articles search link                    |
      | link to "https://www.google.com/alerts"        |
      | Stack post title link                          |

  @happy @ac-1.4 @ac-6.4
  Scenario: Loading the page makes no request to LinkedIn or Google
    Given the Candidate is signed in to the dashboard with their Google account
    And the stored frameworks are "React" and the stored technologies are "TypeScript"
    And the Alert feed labelled "React posts" is registered
    And the Stack post "https://www.linkedin.com/posts/ada-obi_react-activity-7250000000000000000-abcd" is stored
    When the Candidate opens the Stack posts page
    Then Eve's server makes no request to any "linkedin.com" host
    And Eve's server makes no request to any "google.com" host

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-1.2
  Scenario: A write from a second tab is reflected after the first tab reloads
    Given the Candidate is signed in to the dashboard with their Google account
    And the Alert feed verification is recorded
    And the Candidate has the Stack posts page open in tab A and tab B with no Alert feed registered
    When the Candidate registers the Alert feed labelled "React posts" in tab B
    And reloads the Stack posts page in tab A
    Then tab A lists the Alert feed "React posts"

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   23  (23 automated, 0 @manual) — 8 are Scenario Outlines (r2: removal failure became an Outline)
# Path coverage:     happy, sad, validation, permission, concurrent (duplicate/boundary/empty in sibling files)
# Gaps:              None. r2 quotes copy-deck.md keys for toasts, field errors and copy feedback.
#                    r3 adds row fade-in/out with reduced motion (N-1) and the two hidden-character field errors.
# ─────────────────────────────────────────────────────────────────────
