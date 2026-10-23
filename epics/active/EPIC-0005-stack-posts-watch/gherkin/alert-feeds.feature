# Source: EPIC-0005 prd.r1.md — User stories 4, 7; Acceptance criteria 4.1-4.9, 6.1-6.3, 6.6, 7.4
# Valid feed URL pattern (AC 4.2): https://www.google.com/alerts/feeds/{digits}/{digits}, nothing else.
# Example URLs used below (all synthetic):
#   FEED_A = https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321  (last 6: "654321")
#   FEED_B = https://www.google.com/alerts/feeds/01234567890123456789/1111111111111222333  (last 6: "222333")
# r1: Registration and scheduled reads share one set of reasons (AC 4.4, 6.2; D-E5-1): not reachable,
#   "Unexpected response" (non-200, non-redirect), "Redirected (not followed)" (3xx), not a feed, too large,
#   timed out. The two quoted reasons are fixed by the PRD; r2 quotes the deck's phrases for the other four.
# r2: Reason codes vs reason phrases (copy-deck.md C-SP-FAIL-*). A step about stored state names the reason
#   code (snake_case: not_reachable, unexpected_response, redirected, not_a_feed, too_large, timed_out; the
#   Architect may rename them, the mapping stays one to one). A step about displayed text quotes the
#   sentence-case phrase: "Not reachable", "Unexpected response", "Redirected (not followed)", "Not a feed",
#   "Too large", "Timed out". Registration field errors quote the full C-SP-FEED-ERR-* string, which starts
#   with that phrase. Other displayed copy quotes copy-deck.md and cites its C-SP-* key.
# r1: Masked URL = last 6 digits of the whole URL, slashes ignored (AC 7.4; D-E5-2).
# The size cap and timeout values are the Architect's (AC 6.3), no looser than board-http.ts. Scenarios use
#   CAP and TIMEOUT for them.
# Retry backoff is the board readers' bounded backoff (AC 4.7). Scenarios use "the board readers' retry limit".
# r1: Scheduled runs are at fixed times 02:00, 08:00, 14:00 and 20:00 WAT (AC 4.5; D-E5-8).
# All feed responses come from fixtures and stubs (AC 6.7).
# r3: architecture.r1.md item 4 (CR-E5-04, SEC-E5-06). Label length is counted in Unicode code points after
#   trimming, the same in the form, the API and the database: "😀" (U+1F600) counts 1, the flag "🇳🇬" counts 2.
#   A label may hold no character in U+0000 to U+001F or U+007F, tab and line breaks included; such a label is
#   refused with field problem `invalid_characters` and C-SP-FEED-LABEL-ERR-CHARS "The label has a tab or
#   hidden character. Type it again." before any request to the feed. Per field: invalid_characters before too_long.
# r3: architecture.r1.md item 2 (CR-E5-03). An internal error in a scheduled read (anything other than one of
#   the six fetch reasons) leaves the feed's stored state unchanged and is counted in the run's feeds_failed.
# r4: architecture.r1.md "Revision r4" (contract v1.15.2).
#   Item 4 (SEC-E5F-02): the label also refuses C1 controls (U+0080 to U+009F), bidi controls (U+061C, U+200E,
#   U+200F, U+202A to U+202E, U+2066 to U+2069) and U+200B, U+2060, U+FEFF as `invalid_characters`, same copy.
#   U+200C (ZWNJ), U+200D (ZWJ) and U+00A0 stay allowed.
#   Item 4 (SEC-E5F-03): the file:line in an internal-error log line comes from the error's stack frames after
#   V8's header line, never from a line of the error message; when the frames cannot be told apart it is "unknown".
#   Item 3 (SEC-E5F-04): a registration whose database lock wait passes its 3-second bound is refused with
#   503 "service_unavailable" and header Retry-After: 5, stores nothing and is not retried by the server. The
#   form shows C-SP-FEED-ERR-BUSY "Eve was busy for a moment. Nothing was saved. Try again in a few seconds."

Feature: Registering and reading Alert feeds
  As the Candidate
  I want to register my Google Alerts RSS feeds in Eve
  So that Eve reads them for me on a schedule

  Background:
    Given the Candidate is signed in to the dashboard with their Google account
    And the Alert feed verification is recorded with date "2026-10-20" and basis "Reviewed Google Alerts terms."

  # ── Happy path: registration ────────────────────────────────

  # r2: toast text C-SP-FEED-ADDED
  @happy @ac-4.1 @ac-4.4
  Scenario: The Candidate registers an Alert feed with a label
    Given FEED_A answers with HTTP 200 and a valid Atom feed of 3 entries
    When the Candidate registers FEED_A with the label "React posts"
    Then the toast "Alert feed added." is shown
    And the "Alert feeds" section lists "React posts"
    And exactly one request was made to FEED_A

  @happy @ac-4.1
  Scenario: A feed with no label is shown as "Alert feed" with the last 6 digits of its URL
    Given FEED_A answers with HTTP 200 and a valid Atom feed
    When the Candidate registers FEED_A with no label
    Then the "Alert feeds" section lists the feed as "Alert feed" with "654321"

  @happy @ac-4.1
  Scenario: A label that is empty after trimming counts as no label
    Given FEED_A answers with HTTP 200 and a valid Atom feed
    When the Candidate registers FEED_A with the label "    "
    Then the "Alert feeds" section lists the feed as "Alert feed" with "654321"

  @happy @ac-4.1
  Scenario: The label is stored trimmed
    Given FEED_A answers with HTTP 200 and a valid Atom feed
    When the Candidate registers FEED_A with the label "   React posts   "
    Then the stored label is "React posts"

  @happy @ac-4.2
  Scenario: Spaces around the URL are trimmed before validation
    Given FEED_A answers with HTTP 200 and a valid Atom feed
    When the Candidate registers "   https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321  " with the label "React posts"
    Then the feed is registered
    And the stored URL is FEED_A

  @happy @ac-4.4
  Scenario: Items from the registration fetch are stored without a second request
    Given FEED_A answers with HTTP 200 and a valid Atom feed whose 2 entries link to LinkedIn posts
    When the Candidate registers FEED_A with the label "React posts"
    Then 2 Stack posts are stored with source "React posts"
    And exactly one request was made to FEED_A

  @happy @ac-4.4
  Scenario: An RSS 2.0 feed is accepted if Google serves one
    Given FEED_A answers with HTTP 200 and a valid RSS 2.0 feed
    When the Candidate registers FEED_A with the label "React posts"
    Then the feed is registered

  @happy @ac-4.4
  Scenario: A valid feed with no entries registers and stores no Stack post
    Given FEED_A answers with HTTP 200 and a valid Atom feed with no entries
    When the Candidate registers FEED_A with the label "React posts"
    Then the feed is registered
    And no Stack post is stored

  @happy @ac-4.4 @ac-6.6
  Scenario: Registration still runs during a global pause
    Given the global pause is on
    And FEED_A answers with HTTP 200 and a valid Atom feed whose 1 entry links to a LinkedIn post
    When the Candidate registers FEED_A with the label "React posts"
    Then the feed is registered
    And 1 Stack post is stored
    And exactly one request was made to FEED_A

  # ── Happy path: scheduled reads ─────────────────────────────

  @happy @ac-4.5
  Scenario: Every registered feed is read once per 6-hour run
    Given FEED_A labelled "React posts" and FEED_B labelled "TS posts" are registered
    And both answer with HTTP 200 and a valid Atom feed
    When the scheduled 6-hour feed read runs
    Then exactly one request is made to FEED_A
    And exactly one request is made to FEED_B

  # r1: fixed WAT run times (D-E5-8)
  @happy @ac-4.5
  Scenario: Runs start at 02:00, 08:00, 14:00 and 20:00 WAT
    Given FEED_A labelled "React posts" is registered
    And the current time is "2026-10-21T00:30:00Z"
    When 24 hours pass with the global pause off
    Then 4 scheduled feed read runs have started
    And they started at 02:00, 08:00, 14:00 and 20:00 WAT
    And no run started at any other time

  # r1: fixed cron, not relative to deploy or registration time (D-E5-8)
  @boundary @ac-4.5
  Scenario: Registering a feed or restarting the worker does not shift the run times
    Given the current time is "2026-10-21T09:40:00Z"
    And FEED_A answers with HTTP 200 and a valid Atom feed
    When the Candidate registers FEED_A with the label "React posts"
    And the worker restarts at "2026-10-21T10:00:00Z"
    Then the next scheduled feed read run starts at "21 Oct 2026, 14:00" in WAT

  # r1: the 20:00 run precedes the 21:00 daily summary (D-E5-8)
  @happy @ac-4.5 @ac-8.2
  Scenario: Posts stored by the 20:00 WAT run are new in that evening's daily summary
    Given the Alert feed verification is recorded
    And the daily summary is enabled with NOTIFY_DAILY_SUMMARY_ENABLED=1
    And FEED_A labelled "React posts" is registered
    And FEED_A answers at the 20:00 WAT run with a valid Atom feed whose 1 entry links to a LinkedIn post not stored before
    When the 20:00 WAT feed read run completes and the 21:00 WAT daily summary is rendered
    Then that Stack post is listed as new in the summary

  @happy @ac-4.6
  Scenario: Each feed shows its label, masked URL and last successful read
    Given FEED_A labelled "React posts" is registered
    And its last successful read was at "2026-10-21T13:00:00Z"
    When the Candidate opens the Stack posts page
    Then the feed row shows "React posts"
    And it shows the URL masked to its last 6 digits "654321"
    And it shows the last successful read as "21 Oct 2026, 14:00" in WAT

  @happy @ac-4.6
  Scenario: A newly registered feed shows the registration fetch as its last successful read
    Given the current time is "2026-10-21T13:00:00Z"
    And FEED_A answers with HTTP 200 and a valid Atom feed
    When the Candidate registers FEED_A with the label "React posts"
    Then the feed row shows the last successful read as "21 Oct 2026, 14:00" in WAT
    And the feed is not marked failing

  # r2: stored reason named by code
  @happy @ac-4.6
  Scenario: A failing feed becomes healthy after a later successful read
    Given FEED_A labelled "React posts" is registered and marked failing with reason code "timed_out"
    And FEED_A now answers with HTTP 200 and a valid Atom feed
    When the scheduled 6-hour feed read runs
    Then the feed "React posts" is no longer marked failing
    And its last successful read is the time of this run

  @happy @ac-4.8
  Scenario: Removing a feed stops reading it at once
    Given FEED_A labelled "React posts" and FEED_B labelled "TS posts" are registered
    When the Candidate removes the feed "React posts"
    And the scheduled 6-hour feed read runs
    Then no request is made to FEED_A
    And exactly one request is made to FEED_B
    And "React posts" is no longer listed under "Alert feeds"

  @happy @ac-4.8
  Scenario: Stack posts from a removed feed stay and show "Removed feed" as their source
    Given FEED_A labelled "React posts" is registered
    And 2 Stack posts with source "React posts" are stored
    When the Candidate removes the feed "React posts"
    Then 2 Stack posts are still stored
    And each shows the source "Removed feed"

  @happy @ac-4.9
  Scenario: Registered feeds are installation-wide with no candidate identifier
    Given FEED_A answers with HTTP 200 and a valid Atom feed
    When the Candidate registers FEED_A with the label "React posts"
    Then the stored Alert feed row has no candidate identifier

  # ── Sad path: registration fetch ────────────────────────────

  # r1: non-200 is "Unexpected response", same as scheduled reads (D-E5-1)
  # r2: reason code plus the exact field error (C-SP-FEED-ERR-*)
  @sad @ac-4.4
  Scenario Outline: A registration fetch that fails stores nothing and gives a plain reason
    Given FEED_A <response>
    When the Candidate registers FEED_A with the label "React posts"
    Then the registration is refused with reason code "<code>"
    And the URL field shows "<field error>"
    And no Alert feed is stored
    And no Stack post is stored
    And the URL field still holds FEED_A
    And the label field still holds "React posts"

    Examples:
      | response                                                     | code                | field error                                                                                       |
      | cannot be reached because DNS fails                          | not_reachable       | Not reachable. Eve couldn't connect to Google. Nothing was saved. Try again shortly.              |
      | refuses the connection                                       | not_reachable       | Not reachable. Eve couldn't connect to Google. Nothing was saved. Try again shortly.              |
      | answers with HTTP 404                                        | unexpected_response | Unexpected response. Google didn't send the feed. Nothing was saved. Check the alert's RSS link.  |
      | answers with HTTP 500                                        | unexpected_response | Unexpected response. Google didn't send the feed. Nothing was saved. Check the alert's RSS link.  |
      | answers with HTTP 403                                        | unexpected_response | Unexpected response. Google didn't send the feed. Nothing was saved. Check the alert's RSS link.  |
      | answers with HTTP 204 and an empty body                      | unexpected_response | Unexpected response. Google didn't send the feed. Nothing was saved. Check the alert's RSS link.  |
      | answers with HTTP 200 and an HTML page                       | not_a_feed          | Not a feed. Google sent back a page, not a feed. Nothing was saved. Check the RSS link.           |
      | answers with HTTP 200 and malformed XML                      | not_a_feed          | Not a feed. Google sent back a page, not a feed. Nothing was saved. Check the RSS link.           |
      | answers with HTTP 200 and well-formed XML that is not a feed | not_a_feed          | Not a feed. Google sent back a page, not a feed. Nothing was saved. Check the RSS link.           |
      | answers with HTTP 200 and an empty body                      | not_a_feed          | Not a feed. Google sent back a page, not a feed. Nothing was saved. Check the RSS link.           |
      | answers with HTTP 200 and a body one byte over CAP           | too_large           | Too large. The feed is over Eve's size limit. Nothing was saved.                                  |
      | answers after TIMEOUT has passed                             | timed_out           | Timed out. Google didn't answer in time. Nothing was saved. Try again.                            |

  # r1: redirect reason fixed as "Redirected (not followed)" (D-E5-1)
  # r2: reason code plus the exact field error C-SP-FEED-ERR-REDIRECT
  @sad @ac-4.4 @ac-6.2
  Scenario Outline: A registration fetch that gets a redirect is not followed and stores nothing
    Given FEED_A answers with HTTP <status> to "https://accounts.google.com/ServiceLogin"
    When the Candidate registers FEED_A with the label "React posts"
    Then the registration is refused with reason code "redirected"
    And the URL field shows "Redirected (not followed). Google pointed Eve elsewhere. Nothing was saved. Copy the RSS link again from Google Alerts."
    And no request is made to "accounts.google.com"
    And no Alert feed is stored

    Examples:
      | status |
      | 301    |
      | 302    |
      | 307    |
      | 308    |

  # r1: the same fault gives the same reason at registration and on a read (D-E5-1)
  # r2: same code stored and returned; same phrase shown in the field error and the feed row
  @sad @ac-4.4 @ac-4.6
  Scenario Outline: Registration and a scheduled read report the same reason for the same response
    Given FEED_B labelled "TS posts" is registered
    And FEED_A and FEED_B both <response> on every attempt
    When the Candidate registers FEED_A with the label "React posts"
    And the scheduled 6-hour feed read runs
    Then the registration is refused with reason code "<code>"
    And "TS posts" is marked failing with reason code "<code>"
    And the URL field error starts with "<phrase>"
    And the feed row "TS posts" shows the reason "<phrase>"

    Examples:
      | response                                 | code                | phrase                    |
      | answers with HTTP 404                    | unexpected_response | Unexpected response       |
      | answers with HTTP 302 to another URL     | redirected          | Redirected (not followed) |

  # r4: SEC-E5F-04, architecture r4 item 3. A lock wait past its bound is a retryable 503; nothing is stored.
  @sad @ac-4.4 @ac-1.2
  Scenario Outline: A registration whose database lock wait times out is refused as busy and stores nothing
    Given FEED_A answers with HTTP 200 and a valid Atom feed whose 1 entry links to a LinkedIn post
    And <holder> for longer than 3 seconds
    When a request to register FEED_A with the label "React posts" is sent with the session's CSRF token
    Then the request is refused with 503 "service_unavailable" within 3 to 5 seconds
    And the response has the header "Retry-After" with value "5"
    And the response body has no retry-after field
    And no Alert feed is stored
    And no Stack post is stored
    And the server makes no second request to FEED_A

    Examples:
      | holder                                                                  |
      | another database session holds the daily summary's window lock          |
      | another database session holds the Alert feed verification row for update |

  # r4: SEC-E5F-04; form alert C-SP-FEED-ERR-BUSY (copy-deck r2), same placement and focus as C-SP-FEED-ERR-NET
  @sad @ac-4.4 @ac-1.2
  Scenario: A busy registration shows the try-again alert and keeps the typed URL and label
    Given FEED_A answers with HTTP 200 and a valid Atom feed
    And the server will answer the next registration with 503 "service_unavailable" and Retry-After 5
    When the Candidate registers FEED_A with the label "React posts"
    Then the form alert shows "Eve was busy for a moment. Nothing was saved. Try again in a few seconds."
    And keyboard focus moves to that alert
    And the URL field still holds FEED_A
    And the label field still holds "React posts"
    And "React posts" is not listed under "Alert feeds"
    And the page sends no second registration by itself

  # r4: SEC-E5F-04; only the 503 service_unavailable answer uses C-SP-FEED-ERR-BUSY
  @sad @ac-4.4 @ac-1.2
  Scenario Outline: Other Eve server errors on registration keep the generic retry alert
    Given the server will answer the next registration with <answer>
    When the Candidate registers FEED_A with the label "React posts"
    Then the form alert shows "Couldn't add the Alert feed. Nothing was saved. Try again."
    And the URL field still holds FEED_A

    Examples:
      | answer                         |
      | 500 "internal_error"           |
      | 502 with no JSON body          |
      | a network failure              |

  # r4: SEC-E5F-04; after the lock is free the same request succeeds
  @sad @ac-4.4
  Scenario: Retrying a busy registration after the lock is free registers the feed once
    Given FEED_A answers with HTTP 200 and a valid Atom feed
    And the Candidate's registration of FEED_A with the label "React posts" was refused with 503 "service_unavailable"
    And the daily summary's window lock is free
    When the Candidate registers FEED_A with the label "React posts" again
    Then the toast "Alert feed added." is shown
    And exactly one Alert feed with URL FEED_A is registered

  # ── Sad path: scheduled reads ───────────────────────────────

  @sad @ac-4.5
  Scenario: One feed's failure never stops the others
    Given FEED_A labelled "React posts" and FEED_B labelled "TS posts" are registered
    And FEED_A answers with HTTP 500 on every attempt
    And FEED_B answers with HTTP 200 and a valid Atom feed whose 1 entry links to a LinkedIn post
    When the scheduled 6-hour feed read runs
    Then FEED_B is read and 1 Stack post with source "TS posts" is stored
    And "React posts" is marked failing

  # r2: stored reason named by code
  @sad @ac-4.5
  Scenario: A feed that returns unparseable content does not stop the others
    Given FEED_A labelled "React posts" and FEED_B labelled "TS posts" are registered
    And FEED_A answers with HTTP 200 and malformed XML
    And FEED_B answers with HTTP 200 and a valid Atom feed
    When the scheduled 6-hour feed read runs
    Then "React posts" is marked failing with reason code "not_a_feed"
    And "TS posts" is not marked failing

  # r1: reason vocabulary per D-E5-1
  # r2: stored code, then the displayed badge and reason line (C-SP-FEED-FAILING, C-SP-FEED-FAIL-REASON, C-SP-FAIL-*)
  @sad @ac-4.6
  Scenario Outline: A failed read marks the feed failing with reason and time
    Given the current time is "2026-10-21T13:00:00Z"
    And FEED_A labelled "React posts" is registered with last successful read "2026-10-21T07:00:00Z"
    And FEED_A <response> on every attempt
    When the scheduled 6-hour feed read runs
    Then "React posts" is marked failing with reason code "<code>" at "2026-10-21T13:00:00Z"
    And the feed row "React posts" shows the badge "Failing"
    And the feed row "React posts" shows "<phrase> · 21 Oct 2026, 14:00 WAT"
    And its last successful read still shows "Last read 21 Oct 2026, 08:00 WAT"

    Examples:
      | response                                         | code                | phrase                    |
      | refuses the connection                           | not_reachable       | Not reachable             |
      | answers with HTTP 200 and an HTML page           | not_a_feed          | Not a feed                |
      | answers with HTTP 200 and a body over CAP        | too_large           | Too large                 |
      | answers after TIMEOUT has passed                 | timed_out           | Timed out                 |
      | answers with HTTP 500                            | unexpected_response | Unexpected response       |
      | answers with HTTP 404                            | unexpected_response | Unexpected response       |
      | answers with HTTP 301 to another URL             | redirected          | Redirected (not followed) |

  # r2: stored reason named by code; displayed phrase quoted
  @sad @ac-4.6
  Scenario: A feed stays failing across repeated failed runs until a read succeeds
    Given FEED_A labelled "React posts" is registered and marked failing with reason code "timed_out"
    And FEED_A answers with HTTP 200 and an HTML page on every attempt
    When the scheduled 6-hour feed read runs
    Then "React posts" is still marked failing
    And its failure reason code is now "not_a_feed" with this run's time
    And the feed row "React posts" shows the reason "Not a feed"

  @sad @ac-4.7
  Scenario: A failed read is retried with bounded backoff, then recorded
    Given FEED_A labelled "React posts" is registered
    And FEED_A answers with HTTP 503 on every attempt
    When the scheduled 6-hour feed read runs
    Then FEED_A is requested no more than the board readers' retry limit within this run
    And the attempts are spaced by the board readers' backoff
    And "React posts" is marked failing

  @sad @ac-4.7
  Scenario: A read that succeeds on a retry is not recorded as a failure
    Given FEED_A labelled "React posts" is registered
    And FEED_A answers with HTTP 503 on the first attempt and HTTP 200 with a valid Atom feed on the second
    When the scheduled 6-hour feed read runs
    Then "React posts" is not marked failing
    And its last successful read is the time of this run

  # r3: CR-E5-03 (architecture.r1.md item 2). No reason code and no copy for internal errors.
  @sad @ac-4.5 @ac-4.6 @ac-7.4
  Scenario Outline: An internal error during a scheduled read leaves the feed's stored state unchanged and is counted on the run
    Given FEED_A labelled "React posts" and FEED_B labelled "TS posts" are registered
    And FEED_A's stored state is <before>
    And FEED_A answers with HTTP 200 and a valid Atom feed whose 1 entry links to a LinkedIn post
    And FEED_B answers with HTTP 200 and a valid Atom feed whose 1 entry links to a LinkedIn post
    And <fault> while FEED_A's read is processed
    When the scheduled 6-hour feed read runs
    Then FEED_A's last successful read, failure reason code and failure time are exactly as before the run
    And FEED_A is not marked failing with reason code "unexpected_response"
    And the feed row "React posts" shows <row>
    And FEED_B is read and 1 Stack post with source "TS posts" is stored
    And the run is recorded as "completed" with feeds failed 1 and feeds read 1
    And one error log line names FEED_A's id and "…654321" and says "internal error" with the error name and a source file:line
    And no log line contains "01234567890123456789/9876543210987654321" or the thrown error's message

    Examples:
      | before                                                                          | fault                                                    | row                                                                    |
      | last successful read "2026-10-21T07:00:00Z" and not failing                     | the database refuses the write that records the read     | no "Failing" badge and "Last read 21 Oct 2026, 08:00 WAT"              |
      | last successful read "2026-10-21T07:00:00Z" and not failing                     | the entry-to-post step throws an unexpected error        | no "Failing" badge and "Last read 21 Oct 2026, 08:00 WAT"              |
      | failing with reason code "timed_out" at "2026-10-21T01:00:00Z"                  | the entry-to-post step throws an unexpected error        | the badge "Failing" and "Timed out · 21 Oct 2026, 02:00 WAT"           |
      | last successful read "2026-10-21T07:00:00Z" and not failing                     | the stored URL fails the outbound allowlist check        | no "Failing" badge and "Last read 21 Oct 2026, 08:00 WAT"              |

  # r4: SEC-E5F-03, the logged file:line is taken from the stack frames only
  @sad @ac-4.6 @ac-7.4
  Scenario Outline: A multi-line error message cannot choose the file:line in the internal-error log line
    Given FEED_A labelled "React posts" is registered
    And FEED_A answers with HTTP 200 and a valid Atom feed whose 1 entry links to a LinkedIn post
    And an error <error> is thrown inside Eve's code at "stack-post-ingest.ts" while FEED_A's read is processed
    When the scheduled 6-hour feed read runs
    Then one error log line names FEED_A's id and "…654321" and says "internal error"
    And that line's source file:line is <frame>
    And no log line contains "www.google.com.ts"

    Examples:
      | error                                                                                              | frame                               |
      | whose message is "boom\n    at x (/src/www.google.com.ts:1:1)"                                     | in "stack-post-ingest.ts"           |
      | whose name is "Error\n    at x (/src/www.google.com.ts:1:1)" and whose message is "boom"           | in "stack-post-ingest.ts"           |
      | whose message is changed to "boom\n    at x (/src/www.google.com.ts:1:1)" after its stack was read | "unknown"                           |
      | whose name getter throws                                                                           | "unknown"                           |

  # r3: CR-E5-03, a Google-side failure is still recorded as before
  @sad @ac-4.6
  Scenario: An internal error does not hide a real fetch failure in the same run
    Given FEED_A labelled "React posts" and FEED_B labelled "TS posts" are registered
    And FEED_A answers with HTTP 404 on every attempt
    And FEED_B answers with HTTP 200 and a valid Atom feed whose processing throws an unexpected error
    When the scheduled 6-hour feed read runs at "2026-10-21T13:00:00Z"
    Then "React posts" is marked failing with reason code "unexpected_response" at "2026-10-21T13:00:00Z"
    And FEED_B's stored state is exactly as before the run
    And the run is recorded with feeds failed 2

  @sad @ac-4.7
  Scenario: A failed run does not re-run early
    Given FEED_A labelled "React posts" is registered
    And the 08:00 WAT run failed to read FEED_A after its retries
    When the clock reaches 13:59 WAT
    Then no further request has been made to FEED_A since the 08:00 WAT run
    And the next request to FEED_A is made by the 14:00 WAT run

  # r1: redirect reason renamed "Redirected (not followed)" (D-E5-1)
  # r2: stored code plus displayed phrase
  @sad @ac-4.6 @ac-6.2
  Scenario: A redirect during a scheduled read is not followed
    Given FEED_A labelled "React posts" is registered
    And FEED_A answers with HTTP 302 to "https://www.google.com/sorry/index"
    When the scheduled 6-hour feed read runs
    Then no request is made to "https://www.google.com/sorry/index"
    And "React posts" is marked failing with reason code "redirected"
    And the feed row "React posts" shows the reason "Redirected (not followed)"

  # ── Validation: URL pattern ─────────────────────────────────

  # r2: field error text C-SP-FEED-URL-ERR-FORMAT
  @validation @ac-4.2
  Scenario Outline: A URL that does not match the Alert feed pattern exactly is refused before any request
    When the Candidate registers "<url>" with the label "React posts"
    Then the URL field shows "This isn't a Google Alerts feed URL. Those start with https://www.google.com/alerts/feeds/"
    And no Alert feed is stored
    And no outbound request is made

    Examples:
      | url                                                                                   | why                       |
      | http://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321          | scheme http               |
      | https://google.com/alerts/feeds/01234567890123456789/9876543210987654321             | host without www          |
      | https://www.google.co.uk/alerts/feeds/01234567890123456789/9876543210987654321       | other Google host         |
      | https://www.google.com.evil.example/alerts/feeds/01234567890123456789/98765432109876 | lookalike host            |
      | https://WWW.GOOGLE.COM/alerts/feeds/01234567890123456789/9876543210987654321         | host not exactly matching |
      | https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321/        | trailing slash            |
      | https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321?hl=en   | query string              |
      | https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321#top     | fragment                  |
      | https://user:pw@www.google.com/alerts/feeds/01234567890123456789/9876543210987654321 | user info                 |
      | https://www.google.com:443/alerts/feeds/01234567890123456789/9876543210987654321     | port                      |
      | https://www.google.com/alerts/feeds/01234567890123456789                             | one digit run             |
      | https://www.google.com/alerts/feeds/01234567890123456789/98765/4321                  | three digit runs          |
      | https://www.google.com/alerts/feeds//9876543210987654321                             | empty first run           |
      | https://www.google.com/alerts/feeds/0123456789abcdef/9876543210987654321             | non-digit characters      |
      | https://www.google.com/alerts/feeds/０１２３/9876543210987654321                       | non-ASCII digits          |
      | https://www.google.com/alerts/feed/01234567890123456789/9876543210987654321          | wrong path segment        |
      | https://www.google.com/Alerts/feeds/01234567890123456789/9876543210987654321         | path case differs         |
      | https://www.google.com/search?q=react                                                | search page               |
      | https://www.google.com/url?url=https://www.linkedin.com/posts/x                      | redirect page             |
      | https://www.linkedin.com/feed/                                                       | LinkedIn                  |
      | https://www.google.com/alerts/feeds/01234567890123456789/98765%2F43210               | encoded slash             |
      | www.google.com/alerts/feeds/01234567890123456789/9876543210987654321                 | no scheme                 |
      | (empty)                                                                               | empty                     |
      | "   "                                                                                 | blank after trim          |

  @validation @ac-4.2
  Scenario Outline: The API refuses a non-matching URL with 400 bad_request and makes no request
    When a request to register "<url>" is sent with the session's CSRF token
    Then the request is refused with 400 "bad_request" and a field-level error on the URL
    And no outbound request is made

    Examples:
      | url                                                                                 |
      | https://www.google.com/search?q=react                                              |
      | https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321/      |
      | http://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321        |
      | https://www.linkedin.com/posts/ada-obi_react-activity-7250000000000000000-abcd     |

  # r2: field error text C-SP-FEED-LABEL-ERR-LONG
  @validation @ac-4.1
  Scenario: A label longer than 60 characters after trimming is refused
    When the Candidate registers FEED_A with a label of 61 characters
    Then the label field shows "Use 60 characters or fewer."
    And no Alert feed is stored
    And no request is made to FEED_A

  @validation @ac-4.1
  Scenario: The API refuses a label longer than 60 characters after trimming
    When a request to register FEED_A with a label of 61 characters is sent with the session's CSRF token
    Then the request is refused with 400 "bad_request" and a field-level error on the label

  # r3: SEC-E5-06, control characters give a 400 field error, never a 500, and no fetch
  # r4: SEC-E5F-02, rows added for C1 controls, bidi controls, U+200B, U+2060 and U+FEFF
  @validation @ac-4.1
  Scenario Outline: The API refuses a label that contains a control character
    When a request to register FEED_A with the raw JSON label <label> is sent with the session's CSRF token
    Then the request is refused with 400 "bad_request"
    And "fieldErrors" contains field "label" with problem "invalid_characters"
    And the response is not a 500 "internal_error"
    And no Alert feed is stored
    And no request is made to FEED_A

    Examples:
      | label                       |
      | "lab\u0000el"               |
      | "React\tposts"              |
      | "React\nposts"              |
      | "React\rposts"              |
      | "React\u001b[2Jposts"       |
      | "React\u007fposts"          |
      | "React\u0085posts"          |
      | "React\u0080posts"          |
      | "React\u009fposts"          |
      | "React\u061cposts"          |
      | "React\u200eposts"          |
      | "React\u200fposts"          |
      | "React\u202aposts"          |
      | "\u202eReact posts"         |
      | "React\u2066posts"          |
      | "React\u2069posts"          |
      | "React\u200bposts"          |
      | "React\u2060posts"          |
      | "React\ufeffposts"          |
      | "\ufeffReact posts"         |

  # r3: SEC-E5-06; field error C-SP-FEED-LABEL-ERR-CHARS
  @validation @ac-4.1 @ac-1.3
  Scenario: Pasting a label with a tab shows the tab-or-hidden-character error
    When the Candidate pastes the label "React" + TAB + "posts" and registers FEED_A
    Then the label field shows "The label has a tab or hidden character. Type it again."
    And the label field is described by that error
    And the label field still holds the pasted text
    And no Alert feed is stored
    And no request is made to FEED_A

  # r3: SEC-E5-06, only U+0000-U+001F and U+007F are refused
  # r4: SEC-E5F-02. Retitled (was "Characters outside the C0 range and DEL are allowed in a label"); the U+0085
  #   row moved to the refused Outline; ZWNJ and a ZWJ emoji family added.
  @boundary @ac-4.1
  Scenario Outline: Printable characters, joiners and the no-break space are allowed in a label
    Given FEED_A answers with HTTP 200 and a valid Atom feed
    When a request to register FEED_A with the raw JSON label <label> is sent with the session's CSRF token
    Then the registration is accepted
    And the stored label is <label>

    Examples:
      | label                    |
      | "React\u00a0posts"       |
      | "\u0645\u06cc\u200c\u062e\u0648\u0627\u0647\u0645 posts" |
      | "Family \ud83d\udc68\u200d\ud83d\udc69\u200d\ud83d\udc67 posts" |
      | "Réact 🚀 posts"          |
      | "React posts 😀"          |

  # r3: CR-E5-01 applies to registration too: one 400 lists every bad field before any fetch
  @validation @ac-4.1 @ac-4.2
  Scenario: The API returns the URL and label errors of a registration together
    When a request to register "https://www.google.com/search?q=react" with the raw JSON label "lab\u0000el" is sent with the session's CSRF token
    Then the request is refused with 400 "bad_request"
    And "fieldErrors" holds exactly these items, in any order:
      | field | problem            |
      | url   | invalid_format     |
      | label | invalid_characters |
    And no outbound request is made

  # ── Boundary ────────────────────────────────────────────────

  # r3: CR-E5-04, code points with astral characters at the boundary; refusal text C-SP-FEED-LABEL-ERR-LONG
  @boundary @ac-4.1
  Scenario Outline: Label length is counted in code points, the same in the form, the API and the database
    Given FEED_A answers with HTTP 200 and a valid Atom feed
    When FEED_A is registered with the label <label> <via>
    Then the registration is <outcome>

    Examples:
      | label                                                | via                  | outcome                                                     |
      | of 60 "😀" (60 code points, 120 UTF-16 units)         | through the form     | accepted, and the stored label has 60 code points           |
      | of 60 "😀" (60 code points, 120 UTF-16 units)         | as a raw API request | accepted, and the stored label has 60 code points           |
      | of 61 "😀"                                            | through the form     | refused with "Use 60 characters or fewer." on the label     |
      | of 61 "😀"                                            | as a raw API request | refused with problem "too_long" on "label"; nothing fetched |
      | of 59 letters then "😀"                               | as a raw API request | accepted                                                    |
      | of 59 letters then "🇳🇬" (2 code points)              | as a raw API request | refused with problem "too_long" on "label"; nothing fetched |
      | of 60 "😀" surrounded by 4 spaces on each side        | as a raw API request | accepted                                                    |

  @boundary @ac-4.1
  Scenario Outline: Label length is measured after trimming
    Given FEED_A answers with HTTP 200 and a valid Atom feed
    When the Candidate registers FEED_A with a label of <length> characters surrounded by <padding> spaces on each side
    Then the registration is <outcome>

    Examples:
      | length | padding | outcome                                 |
      | 1      | 0       | accepted                                |
      | 60     | 0       | accepted                                |
      | 60     | 4       | accepted                                |
      | 61     | 0       | refused with a field error on the label |

  @boundary @ac-4.2
  Scenario Outline: Each digit run may be one or more ASCII digits
    Given "<url>" answers with HTTP 200 and a valid Atom feed
    When the Candidate registers "<url>" with no label
    Then the feed is registered

    Examples:
      | url                                                        |
      | https://www.google.com/alerts/feeds/1/2                    |
      | https://www.google.com/alerts/feeds/0/0                    |
      | https://www.google.com/alerts/feeds/12345678901234567890123456789/98765432109876543210987654321 |

  # r1: mask = last 6 digits of the whole URL, slashes ignored (D-E5-2)
  @boundary @ac-4.1 @ac-7.4
  Scenario Outline: A short final digit run is masked with digits from across the slash
    Given "<url>" answers with HTTP 200 and a valid Atom feed
    When the Candidate registers "<url>" with no label
    Then the feed is listed as "Alert feed" with "<masked>"

    Examples:
      | url                                             | masked  |
      | https://www.google.com/alerts/feeds/1/42        | 142     |
      | https://www.google.com/alerts/feeds/123456/7    | 234567  |
      | https://www.google.com/alerts/feeds/98765/4321  | 654321  |
      | https://www.google.com/alerts/feeds/1/2         | 12      |

  @boundary @ac-4.3
  Scenario: The 10th feed is accepted
    Given 9 Alert feeds are registered
    And FEED_A answers with HTTP 200 and a valid Atom feed
    When the Candidate registers FEED_A with the label "Tenth"
    Then the feed is registered
    And 10 Alert feeds are listed

  # r2: limit message C-SP-FEED-ERR-LIMIT
  @boundary @ac-4.3
  Scenario: An 11th feed is refused with a message naming the limit of 10
    Given 10 Alert feeds are registered
    When the Candidate registers FEED_A with the label "Eleventh"
    Then the URL field shows "The limit is 10 Alert feeds. Remove one to add another."
    And 10 Alert feeds are still registered
    And no request is made to FEED_A

  @boundary @ac-4.3 @ac-4.8
  Scenario: After removing one of 10 feeds, a new feed can be registered
    Given 10 Alert feeds are registered, one labelled "Old"
    And FEED_A answers with HTTP 200 and a valid Atom feed
    When the Candidate removes the feed "Old"
    And registers FEED_A with the label "New"
    Then the feed "New" is registered
    And 10 Alert feeds are listed

  @boundary @ac-4.4 @ac-6.3
  Scenario: A response exactly at the size cap is accepted
    Given FEED_A answers with HTTP 200 and a valid Atom feed of exactly CAP bytes
    When the Candidate registers FEED_A with the label "React posts"
    Then the feed is registered

  # r2: stored reason named by code
  @boundary @ac-6.3
  Scenario: A scheduled read that streams past the size cap is stopped and recorded as too large
    Given FEED_A labelled "React posts" is registered
    And FEED_A streams a body without a length header that grows past CAP
    When the scheduled 6-hour feed read runs
    Then Eve stops reading the response at the cap
    And "React posts" is marked failing with reason code "too_large"
    And no Stack post from that response is stored

  @boundary @ac-6.3
  Scenario: The size cap and timeout are no looser than the board readers'
    When the Alert feed reader's size cap and timeout are compared with the board readers' values in board-http
    Then the Alert feed size cap is less than or equal to the board readers' size cap
    And the Alert feed timeout is less than or equal to the board readers' timeout

  # ── Allowlist ───────────────────────────────────────────────

  @validation @ac-6.1
  Scenario Outline: The outbound allowlist refuses any URL outside www.google.com/alerts/feeds/ before a request
    When Eve's Alert feed reader is asked to fetch "<url>"
    Then the fetch is refused before any request is made

    Examples:
      | url                                                     |
      | https://www.google.com/search?q=react                   |
      | https://www.google.com/url?url=https://www.linkedin.com/posts/x |
      | https://www.google.com/alerts                           |
      | https://www.google.com/                                 |
      | http://www.google.com/alerts/feeds/1/2                  |
      | https://www.linkedin.com/posts/ada-obi_x                |
      | https://remotive.com/api/remote-jobs                    |

  @happy @ac-6.1
  Scenario: The board readers' allowlist does not gain www.google.com
    When a board reader is asked to fetch "https://www.google.com/alerts/feeds/1/2"
    Then the fetch is refused before any request is made

  # ── Permission / pause ──────────────────────────────────────

  @permission @ac-6.6
  Scenario: A scheduled run during the global pause reads nothing and records that it was skipped
    Given FEED_A labelled "React posts" is registered
    And the global pause is on
    When the scheduled 6-hour feed read runs
    Then no request is made to FEED_A
    And the run is recorded as skipped because of the pause
    And "React posts" is not marked failing

  @permission @ac-6.6
  Scenario: After resume, reading continues at the next 6-hour run, not at once
    Given FEED_A labelled "React posts" is registered
    And the global pause was on during the 08:00 WAT run
    When the Candidate resumes at 10:00 WAT
    Then no request is made to FEED_A before 14:00 WAT
    And the 14:00 WAT run makes one request to FEED_A

  @permission @ac-6.5
  Scenario: A cost-ceiling pause does not stop scheduled feed reads
    Given FEED_A labelled "React posts" is registered
    And the monthly cost ceiling has been reached and spend-driven work is paused
    And the global pause is off
    When the scheduled 6-hour feed read runs
    Then exactly one request is made to FEED_A

  # ── Masked URL ──────────────────────────────────────────────

  # r1: only the registration response carries the full URL (D-E5-5)
  @happy @ac-7.4
  Scenario: The full feed URL appears in the API response that registers that feed
    Given FEED_A answers with HTTP 200 and a valid Atom feed
    When a request to register FEED_A with the label "React posts" is sent with the session's CSRF token
    Then the response for that feed contains the full URL FEED_A

  # r1: never shown again after registration (D-E5-5)
  @happy @ac-7.4
  Scenario: After registration no response or page shows the full feed URL again
    Given FEED_A was registered with the label "React posts"
    When the Candidate reloads the Stack posts page and the registered Alert feeds are requested
    Then neither the page text nor any API response contains "01234567890123456789/9876543210987654321"
    And the registration form is empty

  # r1: change a URL by remove and re-add; no edit action (D-E5-5)
  @happy @ac-7.4 @ac-4.8
  Scenario: The Candidate changes a feed URL by removing the feed and registering the new URL
    Given FEED_A labelled "React posts" is registered
    And FEED_B answers with HTTP 200 and a valid Atom feed
    When the Candidate opens the Stack posts page
    Then the feed row "React posts" offers no action to edit or reveal its URL
    When the Candidate removes "React posts" and registers FEED_B with the label "React posts"
    Then the "Alert feeds" section lists "React posts" with "222333"
    And FEED_A is no longer read

  @happy @ac-7.4
  Scenario: The Alert feeds list on the page shows only the label and the last 6 digits
    Given FEED_A labelled "React posts" is registered
    When the Candidate opens the Stack posts page
    Then the page text does not contain "01234567890123456789/9876543210987654321"
    And the feed row shows "React posts" and "654321"

  @happy @ac-7.4
  Scenario Outline: Logs and error messages show only the label and last 6 digits
    Given FEED_A labelled "React posts" is registered
    And FEED_A <response> on every attempt
    When the scheduled 6-hour feed read runs
    Then no log line contains "01234567890123456789/9876543210987654321"
    And the failure reason shown for "React posts" does not contain the full URL

    Examples:
      | response                               |
      | answers with HTTP 500                  |
      | answers after TIMEOUT has passed       |
      | answers with HTTP 200 and malformed XML|

  @happy @ac-7.4
  Scenario: A refused registration does not echo a full feed URL into logs
    Given FEED_A answers with HTTP 404
    When the Candidate registers FEED_A with the label "React posts"
    Then no log line contains "01234567890123456789/9876543210987654321"

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-4.3
  Scenario: A URL already registered is refused
    Given FEED_A labelled "React posts" is registered
    When the Candidate registers FEED_A with the label "React again"
    Then the registration is refused with "This feed is already registered."
    And only one Alert feed with URL FEED_A is registered
    And no request is made to FEED_A by this registration

  @duplicate @ac-4.3 @ac-4.2
  Scenario: A URL that matches a registered one after trimming is refused as a duplicate
    Given FEED_A labelled "React posts" is registered
    When the Candidate registers "  https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321 " with no label
    Then the registration is refused with "This feed is already registered."

  @duplicate @ac-4.3
  Scenario: A duplicate URL is refused even when the 10-feed limit is also reached
    Given 10 Alert feeds are registered including FEED_A
    When the Candidate registers FEED_A with no label
    Then the registration is refused
    And 10 Alert feeds are still registered

  @duplicate @ac-4.3
  Scenario: The API refuses a duplicate registration
    Given FEED_A labelled "React posts" is registered
    When a request to register FEED_A is sent with the session's CSRF token
    Then the request is refused with an error carrying "This feed is already registered."
    And only one Alert feed with URL FEED_A is registered

  @duplicate @ac-4.8
  Scenario: Removing a feed that was already removed changes nothing
    Given FEED_A labelled "React posts" was registered and then removed
    When a request to remove that feed is sent again with the session's CSRF token
    Then no Alert feed is registered
    And the Stack posts from that feed still show "Removed feed"

  @duplicate @ac-4.8 @ac-4.3
  Scenario: A removed feed's URL can be registered again
    Given FEED_A labelled "React posts" was registered and then removed
    And FEED_A answers with HTTP 200 and a valid Atom feed
    When the Candidate registers FEED_A with the label "React posts v2"
    Then the feed "React posts v2" is registered

  @duplicate @ac-4.4
  Scenario: Double-submitting a registration stores one feed
    Given FEED_A answers with HTTP 200 and a valid Atom feed
    When the Candidate submits the registration of FEED_A twice in quick succession
    Then exactly one Alert feed with URL FEED_A is registered

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-4.5
  Scenario: A scheduled run with no registered feed makes no request
    Given no Alert feed is registered
    When the scheduled 6-hour feed read runs
    Then no request is made to "www.google.com"

  # r2: empty-state copy C-SP-FEEDS-NONE and C-SP-POSTS-EMPTY-NOFEEDS-TITLE
  @empty-state @ac-4.1 @ac-7.3
  Scenario: Verified with no feeds, the page invites the Candidate to create and register one
    Given no Alert feed is registered
    When the Candidate opens the Stack posts page
    Then the Alert feed registration action is available
    And the "Alert feeds" section shows "None added yet. Create an alert from a query in Search links."
    And the "Posts" section shows the empty state "No Alert feeds yet"

  # ── Concurrent / race ───────────────────────────────────────

  # r4: @manual removed. Automated in apps/api/test/stack-posts-races.int-spec.ts,
  #   describe "alert-feeds.feature @concurrent @ac-4.3 (two registrations of the same URL)":
  #   - "both pass the pre-checks and are parked at their one fetch; released together, one feed is stored and the other is refused as duplicate"
  @concurrent @ac-4.3
  Scenario: Two registrations of the same URL at the same moment store one feed
    Given FEED_A answers with HTTP 200 and a valid Atom feed
    When two registrations of FEED_A reach the server at the same moment
    Then exactly one Alert feed with URL FEED_A is registered
    And the other registration is refused with "This feed is already registered."

  # r2: limit message C-SP-FEED-ERR-LIMIT
  # r4: @manual removed. Automated in apps/api/test/stack-posts-races.int-spec.ts,
  #   describe "alert-feeds.feature @concurrent @ac-4.3 (two registrations for the 10th slot)":
  #   - it.each "both parked at the fetch with 9 feeds stored, %s: 10 feeds, the other refused as limit_reached"
  #     ("FEED_A released first", "FEED_B released first")
  #   - "both released together: exactly 10 feeds and one limit_reached"
  @concurrent @ac-4.3
  Scenario: Two registrations competing for the 10th slot leave at most 10 feeds
    Given 9 Alert feeds are registered
    And FEED_A and FEED_B both answer with HTTP 200 and a valid Atom feed
    When registrations of FEED_A and FEED_B reach the server at the same moment
    Then 10 Alert feeds are registered
    And the other registration is refused with "The limit is 10 Alert feeds. Remove one to add another."

  # r4: @manual removed. Automated in apps/api/test/stack-posts-races.int-spec.ts,
  #   describe "alert-feeds.feature @concurrent @ac-4.8 (removal while a scheduled run is between retries)":
  #   - "the feed is removed during the retry wait: no further request, not listed, no failure recorded"
  #   - "the feed is removed after the run picked it and before its fetch returns: the read is discarded, nothing stored"
  @concurrent @ac-4.8
  Scenario: Removing a feed while a scheduled run is reading it makes no further request to it
    Given FEED_A labelled "React posts" is registered
    And a scheduled run is between retries for FEED_A
    When the Candidate removes the feed "React posts"
    Then the run makes no further request to FEED_A
    And "React posts" is not listed under "Alert feeds"

  # r4: @manual removed. Automated in apps/api/test/stack-posts-races.int-spec.ts,
  #   describe "alert-feeds.feature @concurrent @ac-4.5 (a scheduled run and a registration of another feed)":
  #   - "the run is parked on FEED_A's fetch: FEED_B registers meanwhile; then the run reads FEED_A"
  #   - "the run is parked inside its storing transaction for FEED_A: FEED_B registers meanwhile; then the run commits"
  @concurrent @ac-4.5
  Scenario: A scheduled run and a registration fetch for different feeds do not block each other
    Given FEED_A labelled "React posts" is registered
    And FEED_B answers with HTTP 200 and a valid Atom feed
    When the Candidate registers FEED_B with the label "TS posts" while the scheduled run is reading FEED_A
    Then the feed "TS posts" is registered
    And FEED_A is read by the run

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   79  (79 automated, 0 @manual) — 18 are Scenario Outlines (r4: +5; races automated)
# Path coverage:     happy, sad, validation, boundary, permission, duplicate, empty-state, concurrent
# Gaps:              None from the PRD. r1 applied D-E5-1 (reasons), D-E5-2 (mask), D-E5-5 (full URL),
#                    D-E5-8 (fixed run times). r2 quotes copy-deck.md keys and splits reason codes from phrases.
#                    r3 adds label code points (CR-E5-04), control characters (SEC-E5-06), registration field
#                    errors together (CR-E5-01) and internal read errors (CR-E5-03).
#                    r4 adds the busy 503 (SEC-E5F-04), wider label refusals (SEC-E5F-02) and the log frame (SEC-E5F-03).
# ─────────────────────────────────────────────────────────────────────
