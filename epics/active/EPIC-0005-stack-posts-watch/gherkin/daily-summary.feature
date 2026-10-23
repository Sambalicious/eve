# Source: EPIC-0005 prd.r1.md — User story 6; Acceptance criteria 8.1-8.5 (plus 1.4, 2.8, 2.9, 7.4)
# The daily summary is the existing renderDailySummary email, sent only when NOTIFY_DAILY_SUMMARY_ENABLED=1,
#   on the existing DAILY_SUMMARY_CRON schedule (21:00 WAT). This feature adds a "Stack posts" section only.
# r1: "New" Stack posts = first seen after the last daily summary actually sent; with none ever sent, the
#   past 24 hours (AC 8.2; D-E5-3). In this file "the previous summary" is the Background's sent summary.
#   The first-ever, skipped and failed-send cases are in daily-summary-new-posts.feature.
# r1: The email shows no snippets (AC 8.2, 8.4; D-E5-4).
# Group link presentation may be collapsed per PRD open question 5; every link must still be present.
# Untrusted text handling follows untrusted() in email-content.ts (AC 8.4).
# r2: Email copy quotes copy-deck.md and cites its C-SP-EMAIL-* key. A stored failure is named by its reason
#   code (snake_case, see alert-feeds.feature header); the email shows the sentence-case phrase (C-SP-FAIL-*).
#   r3: C-SP-EMAIL-FAIL-LINE is final (D-E5-11): "{name} ({mask}): {reason}" on every line, labelled or not.
#   Older steps that assert only the label and phrase stay valid.
# r3: The text/plain part ends with C-SP-EMAIL-TEXT-SUMMARY "{skipped} skipped, {failed} failed,
#   {uncertain} uncertain, {count}." where {count} is C-SP-EMAIL-SUMMARY-COUNT "{n} new Stack posts" ("1 new
#   Stack post" for one). Without a verification ", {count}" is left out. It follows "Open your dashboard: {url}"
#   after a blank line, so it is the last line, and is byte for byte the HTML preheader (D-E5-14, AC 8.5).

Feature: Stack posts section in the daily summary email
  As the Candidate
  I want the daily summary email to include the search links, new Stack posts and any feed failures
  So that I see them without opening the dashboard

  Background:
    Given the daily summary is enabled with NOTIFY_DAILY_SUMMARY_ENABLED=1
    And the previous daily summary was sent at "2026-10-20T20:00:00Z"

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-8.1
  Scenario: The Stack posts section comes after the existing sections and before Spend
    Given the stored frameworks are "React"
    When the daily summary is rendered
    Then the email has a section "Stack posts"
    And "Stack posts" comes after every section the summary had before this epic, other than "Spend"
    And "Stack posts" comes immediately before "Spend"

  @happy @ac-8.1
  Scenario: No new email kind and no new schedule are added
    Given the stored frameworks are "React"
    When one day passes
    Then exactly one daily summary email is sent
    And no other email about Stack posts is sent

  @happy @ac-8.2 @ac-2.8
  Scenario: The section starts with each group's LinkedIn, Google posts and Google articles links
    Given 9 Job criteria terms are stored, "F1" to "F9"
    When the daily summary is rendered
    Then the "Stack posts" section first lists 2 groups, labelled "F1, F2, F3, F4, F5, F6, F7, F8" and "F9"
    And each group carries its LinkedIn link, Google posts link and Google articles link, in that order
    And each link equals the link the Stack posts page builds for that group

  @happy @ac-8.2
  Scenario: The section lists new Stack posts, newest first, with title link, date and matched technologies
    Given the Alert feed verification is recorded
    And these Stack posts are stored:
      | title              | published            | first seen           | matched           |
      | Old news           | 2026-10-19T09:00:00Z | 2026-10-20T13:00:00Z | React             |
      | Hooks in practice  | 2026-10-20T09:00:00Z | 2026-10-21T07:00:00Z | React, TypeScript |
      | RSC deep dive      | 2026-10-21T06:00:00Z | 2026-10-21T13:00:00Z | React             |
    When the daily summary is rendered at "2026-10-21T20:00:00Z"
    Then the new posts listed are "RSC deep dive", "Hooks in practice" in that order
    And "Old news" is not listed
    And each listed title links to its canonical URL
    And each listed post shows its date in WAT and its matched technologies

  # r1: no snippets in email (D-E5-4)
  @happy @ac-8.2 @ac-8.4
  Scenario: A new post in the email shows title, date and technologies but no snippet
    Given the Alert feed verification is recorded
    And a Stack post was first seen since the previous summary with:
      | field                | value                                                             |
      | title                | Hooks in practice                                                 |
      | snippet              | What we learned moving a large app to React hooks and TypeScript. |
      | matched technologies | React, TypeScript                                                 |
    When the daily summary is rendered
    Then the email lists "Hooks in practice" with its date and "React, TypeScript"
    And neither email part contains "What we learned moving a large app"

  # r2: stored code timed_out; email shows C-SP-EMAIL-FAIL-TITLE and the phrase C-SP-FAIL-TIMEOUT
  @happy @ac-8.2
  Scenario: Failing feeds are listed with label and reason
    Given the Alert feed verification is recorded
    And the Alert feed "React posts" is marked failing with reason code "timed_out"
    And the Alert feed "TS posts" is not failing
    When the daily summary is rendered
    Then the "Stack posts" section shows "Failing Alert feeds"
    And it lists the failing feed "React posts" with the reason "Timed out"
    And "TS posts" is not listed as failing

  # r2: stored code named; remaining-count and failure titles quoted (C-SP-EMAIL-MORE, C-SP-EMAIL-FAIL-TITLE)
  @happy @ac-8.2
  Scenario: The parts appear in the order links, new posts, remaining count, failing feeds
    Given the stored frameworks are "React"
    And the Alert feed verification is recorded
    And 12 Stack posts were first seen since the previous summary
    And the Alert feed "React posts" is marked failing with reason code "not_a_feed"
    When the daily summary is rendered
    Then the "Stack posts" section shows the search links, then 10 new posts, then "2 more on your Stack posts page", then "Failing Alert feeds"

  # r2: count text C-SP-EMAIL-SUMMARY-COUNT
  @happy @ac-8.5
  Scenario: The plain-text summary line adds the count of new Stack posts
    Given the Alert feed verification is recorded
    And 4 Stack posts were first seen since the previous summary
    When the daily summary is rendered
    Then the plain-text summary line at the end includes "4 new Stack posts"

  # r3: D-E5-14, AC 8.5; copy C-SP-EMAIL-TEXT-SUMMARY with C-SP-EMAIL-SUMMARY-COUNT
  @happy @ac-8.5
  Scenario Outline: The plain-text email ends with the summary line including the new-posts count
    Given <verification>
    And today's summary counts are 3 skipped, 0 failed and 1 uncertain
    And <new> Stack posts were first seen since the previous summary
    When the daily summary is rendered
    Then the last non-empty line of the text/plain part is "<line>"
    And the line before it is empty
    And the line before that starts with "Open your dashboard: "
    And the HTML part's preheader text is "<line>"
    And the HTML part shows no visible copy of "<line>"

    Examples:
      | verification                              | new | line                                                     |
      | the Alert feed verification is recorded   | 14  | 3 skipped, 0 failed, 1 uncertain, 14 new Stack posts.    |
      | the Alert feed verification is recorded   | 1   | 3 skipped, 0 failed, 1 uncertain, 1 new Stack post.      |
      | the Alert feed verification is recorded   | 0   | 3 skipped, 0 failed, 1 uncertain, 0 new Stack posts.     |
      | the Alert feed verification is recorded   | 57  | 3 skipped, 0 failed, 1 uncertain, 57 new Stack posts.    |
      | no Alert feed verification is recorded    | 4   | 3 skipped, 0 failed, 1 uncertain.                        |

  # r3: D-E5-10, C-SP-UNTITLED-POST and C-SP-UNTITLED-ARTICLE are final
  @empty-state @ac-8.2 @ac-8.4
  Scenario Outline: An untitled new post is listed in the email with the untitled link text
    Given the Alert feed verification is recorded
    And a Stack post of kind "<kind>" with an empty title and canonical URL "<url>" was first seen since the previous summary
    When the daily summary is rendered
    Then the email lists a link to "<url>" with the text "<text>"
    And the text/plain part shows "<text>" for that post

    Examples:
      | kind    | url                                                  | text                      |
      | post    | https://www.linkedin.com/posts/ada-obi_x-1           | Untitled LinkedIn post    |
      | article | https://www.linkedin.com/pulse/why-we-moved-ada-obi  | Untitled LinkedIn article |

  @happy @ac-8.1 @ac-6.5
  Scenario: Rendering the section makes no AI call and adds no spend
    Given the stored frameworks are "React"
    And the Alert feed verification is recorded
    And 3 Stack posts were first seen since the previous summary
    When the daily summary is rendered
    Then no AI provider is called
    And the "Spend" section total is the same as without the Stack posts section

  @happy @ac-1.4
  Scenario: Every LinkedIn and Google link in the email opens in a new tab without opener or referrer
    Given the stored frameworks are "React"
    And the Alert feed verification is recorded
    And 1 Stack post was first seen since the previous summary
    When the daily summary is rendered
    Then every link to "linkedin.com" or "google.com" in the email has target "_blank" and rel "noopener noreferrer"

  @happy @ac-6.4
  Scenario: Rendering and sending the summary requests no LinkedIn or Google URL
    Given the stored frameworks are "React"
    And the Alert feed verification is recorded
    And 1 Stack post was first seen since the previous summary
    When the daily summary is rendered and sent
    Then the only outbound host contacted is the existing notification sender

  # ── Boundary ────────────────────────────────────────────────

  # r2: remaining-count text C-SP-EMAIL-MORE
  @boundary @ac-8.2
  Scenario Outline: Up to 10 new posts are listed, with a remaining-count line beyond 10
    Given the Alert feed verification is recorded
    And <new> Stack posts were first seen since the previous summary
    When the daily summary is rendered
    Then <listed> new posts are listed
    And the remaining-count line is <remaining>

    Examples:
      | new | listed | remaining                                                   |
      | 1   | 1      | absent                                                      |
      | 9   | 9      | absent                                                      |
      | 10  | 10     | absent                                                      |
      | 11  | 10     | "1 more on your Stack posts page", linked to the Stack posts page  |
      | 57  | 10     | "47 more on your Stack posts page", linked to the Stack posts page |

  # r2: count text C-SP-EMAIL-SUMMARY-COUNT
  @boundary @ac-8.5
  Scenario: The plain-text count is the full number of new posts, not the 10 listed
    Given the Alert feed verification is recorded
    And 57 Stack posts were first seen since the previous summary
    When the daily summary is rendered
    Then the plain-text summary line includes "57 new Stack posts"

  @boundary @ac-8.2
  Scenario Outline: Posts first seen just before or just after the previous summary
    Given the Alert feed verification is recorded
    And a Stack post was first seen at "<first seen>"
    When the daily summary is rendered
    Then that post is <outcome> as new

    Examples:
      | first seen           | outcome    |
      | 2026-10-20T19:59:59Z | not listed |
      | 2026-10-20T20:00:01Z | listed     |

  @boundary @ac-8.2 @ac-2.2
  Scenario: At 40 terms the section carries all 15 search links
    Given 40 Job criteria terms are stored
    When the daily summary is rendered
    Then the "Stack posts" section has 5 groups
    And it carries 5 LinkedIn links, 5 Google posts links and 5 Google articles links

  # r1: titles only; the email has no snippets (D-E5-4)
  @boundary @ac-8.4
  Scenario Outline: Titles in email are escaped and capped as untrusted text
    Given the Alert feed verification is recorded
    And a Stack post with title "<title>" was first seen since the previous summary
    When the daily summary is rendered
    Then the email HTML shows the title as text "<shown>"
    And the email HTML contains no element created from the title

    Examples:
      | title                                  | shown                                  |
      | <script>alert(1)</script>React         | <script>alert(1)</script>React         |
      | Tom & Jerry's "React" tips             | Tom & Jerry's "React" tips             |
      | <img src=x onerror=alert(1)>           | <img src=x onerror=alert(1)>           |

  @boundary @ac-8.4
  Scenario: A long title in email is capped the way untrusted() caps role and company
    Given the Alert feed verification is recorded
    And a Stack post with a 300-character title was first seen since the previous summary
    When the daily summary is rendered
    Then the title in the email is no longer than the untrusted() length cap

  @boundary @ac-8.4
  Scenario: Untrusted text in the plain-text email part is capped too
    Given the Alert feed verification is recorded
    And a Stack post with a 300-character title was first seen since the previous summary
    When the daily summary is rendered
    Then the title in the plain-text part is no longer than the untrusted() length cap

  # ── Empty / partial states ──────────────────────────────────

  # r2: copy C-SP-EMAIL-LINKS-EMPTY, C-SP-EMAIL-LINKS-EMPTY-LINK
  @empty-state @ac-8.3 @ac-2.9
  Scenario: With empty Job criteria the section explains why there are no links
    Given no frameworks and no technologies are stored
    When the daily summary is rendered
    Then the "Stack posts" section shows "Search links need Frameworks or Technologies in your job criteria. Both lists are empty." instead of search links
    And it links "Add job criteria" to the Job criteria section in Settings

  # r2: copy C-SP-EMAIL-NONE-NEW
  @empty-state @ac-8.3
  Scenario: With no new posts the section says so
    Given the stored frameworks are "React"
    And the Alert feed verification is recorded
    And no Stack post was first seen since the previous summary
    When the daily summary is rendered
    Then the "Stack posts" section shows "No new Stack posts."

  # r2: names the absent title C-SP-EMAIL-FAIL-TITLE
  @empty-state @ac-8.3
  Scenario: With no failing feeds nothing about failures is shown
    Given the stored frameworks are "React"
    And the Alert feed verification is recorded
    And no Alert feed is marked failing
    When the daily summary is rendered
    Then the "Stack posts" section does not show "Failing Alert feeds"

  # r2: names the absent lines (C-SP-EMAIL-NEW-TITLE, C-SP-EMAIL-NONE-NEW, C-SP-EMAIL-FAIL-TITLE)
  @empty-state @ac-8.3
  Scenario: Without a verification the posts and failures parts are left out
    Given the stored frameworks are "React"
    And no Alert feed verification is recorded
    When the daily summary is rendered
    Then the "Stack posts" section shows the search links
    And it shows no "New Stack posts" line and no "No new Stack posts." line
    And it does not show "Failing Alert feeds"

  @empty-state @ac-8.3 @ac-8.5
  Scenario: Without a verification the plain-text line shows no Stack posts count
    Given no Alert feed verification is recorded
    When the daily summary is rendered
    Then the plain-text summary line does not mention Stack posts

  # r2: copy C-SP-EMAIL-LINKS-EMPTY, C-SP-EMAIL-LINKS-EMPTY-LINK
  @empty-state @ac-8.3
  Scenario: Empty criteria, no verification: the section holds only the empty-criteria explanation
    Given no frameworks and no technologies are stored
    And no Alert feed verification is recorded
    When the daily summary is rendered
    Then the "Stack posts" section holds only "Search links need Frameworks or Technologies in your job criteria. Both lists are empty." and its "Add job criteria" link

  @empty-state @ac-8.2
  Scenario: Posts from a removed feed still count as new
    Given the Alert feed verification is recorded
    And 2 Stack posts from a feed removed today were first seen since the previous summary
    When the daily summary is rendered
    Then 2 new posts are listed

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-8.1
  Scenario: With the daily summary disabled, no Stack posts email is sent
    Given the daily summary is disabled because NOTIFY_DAILY_SUMMARY_ENABLED is not "1"
    And the Alert feed verification is recorded
    And 3 Stack posts were first seen today
    When the daily summary time passes
    Then no email is sent

  @sad @ac-8.2 @ac-4.8
  Scenario: A removed failing feed is no longer listed as failing
    Given the Alert feed verification is recorded
    And the Alert feed "React posts" was marked failing and then removed
    When the daily summary is rendered
    Then "React posts" is not listed as failing

  # ── Private feed URLs ───────────────────────────────────────

  # r1: mask per D-E5-2
  # r2: stored code not_reachable; unlabelled line per C-SP-EMAIL-FAIL-LINE
  @happy @ac-7.4
  Scenario: The email shows only a failing feed's label and last 6 digits, never its full URL
    Given the Alert feed verification is recorded
    And the Alert feed "https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321" with no label is marked failing with reason code "not_reachable"
    When the daily summary is rendered
    Then the email lists the failing feed as "Alert feed (…654321): Not reachable"
    And neither email part contains "01234567890123456789/9876543210987654321"

  # ── Separation ──────────────────────────────────────────────

  @happy @ac-9.3 @ac-8.1
  Scenario: The existing summary sections are unchanged by the Stack posts section
    Given 2 Applications were submitted today and 3 Job Postings were ranked today
    And the Alert feed verification is recorded
    And 5 Stack posts were first seen since the previous summary
    When the daily summary is rendered
    Then every section before "Stack posts" shows the same content it shows with no Stack posts stored
    And no Stack post appears in those sections

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-8.2 @manual
  Scenario: A post stored while the summary is rendering appears in exactly one summary
    Given the Alert feed verification is recorded
    When a scheduled read stores a Stack post while the daily summary is rendering
    Then that post is listed as new in either this summary or the next one, never in both and never in neither

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   32  (31 automated, 1 @manual) — 5 are Scenario Outlines
# Path coverage:     happy, sad, boundary, empty-state, concurrent
# Gaps:              None from the PRD. r1 applied D-E5-3 (boundary, see daily-summary-new-posts.feature)
#                    and D-E5-4 (no snippets). r3 adds the final plain-text summary line (D-E5-14) and the
#                    final untitled-post link text (D-E5-10).
# ─────────────────────────────────────────────────────────────────────
