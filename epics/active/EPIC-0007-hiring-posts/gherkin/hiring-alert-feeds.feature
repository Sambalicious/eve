# Source: EPIC-0007 prd.r2.md — User stories 7, 10, 11; Acceptance criteria 6.1-6.6 (Phase 3), plus 10.2 and 10.3
# Owner decisions: D5 (own limit of 10 Hiring Alert feeds per Candidate), D12 (every feed, post and record is
#   one Candidate's own; nobody approves another's), D14 (each Candidate records their own permitted-use
#   check; supersedes D2's shared Operator record for Hiring Alert feeds), D15 (EPIC-0005's shared record and
#   its Operator-only write are unchanged and govern Stack posts only), D16 (no record is copied or backfilled).
# Feed URL pattern, label rules, registration fetch, reasons, read times, retries, allowlist, redirects,
#   timeout, size cap, pause rule and masking are EPIC-0005's, unchanged (AC 6.4). EPIC-0005
#   alert-feeds.feature is the full reference; this file proves each rule also holds for Hiring Alert feeds
#   and adds what is new: the separate list, the cross-list refusal, the own cap and tenancy.
# Example URLs (synthetic):
#   HFEED_A = https://www.google.com/alerts/feeds/01234567890123456789/5555555555555123456  (last 6: "123456")
#   HFEED_B = https://www.google.com/alerts/feeds/01234567890123456789/5555555555555777888  (last 6: "777888")
#   SFEED_A = https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321  (a Stack posts Alert feed)
# r4 terms:
#   - "her own permitted-use record" is the Candidate's own Hiring feed record (date and basis; one per
#     Candidate; recorded and updated from the Hiring view; no delete). It alone gates that Candidate's
#     Hiring Alert feed registration, scheduled Hiring reads and summary "Hiring posts" part.
#   - "the shared EPIC-0005 Alert feed verification" is the installation-wide record that only the Operator
#     "ada@example.com" writes. It gates Stack posts Alert feeds only and never Hiring Alert feeds (D15).
#   - "the permitted-use save" is the Hiring record write (any Candidate, CSRF, every field error at once).
# Reason codes as in EPIC-0005: not_reachable, unexpected_response, redirected, not_a_feed, too_large, timed_out.
# r1: copy follows ../copy-deck.md; steps name deck keys and quote deck text. Scenarios changed or added
#   in r1 carry @r1. (r1's shared verification date and canRecordVerification are withdrawn in r4.)
#   Refusals on both registration forms run in the order not verified, limit, duplicate, in_other_list,
#   then the fetch refusals.
# r2: removing another Candidate's Hiring Alert feed returns the same 204 as an unknown id and keeps
#   that Candidate's row (EPIC-0002 R5-2, architecture.r1.md, api-contract.md). Changed scenarios carry @r2.
# r4 (prd.r2.md, architecture.r2.md, api-contract.r1.md, design-spec.r2.md H6 and H6b, copy-deck.r2.md):
#   every Phase 3 Given now names the Candidate's own record, plus the shared record only where a Stack posts
#   registration is part of the scenario. The r1 verification-gate section (Operator/invitee wording,
#   canRecordVerification, "shared with Stack posts", one shared record for both lists) is replaced by own-
#   record panel, record/update dialog, PUT rules, per-Candidate gates, D15/D16 and per-Candidate reads.
#   Check order on the Hiring form: session, CSRF, field errors, 409 (caller's own record), limit, duplicate,
#   in_other_list, fetch. Changed or added scenarios carry @r4.
# r5 (QA-P3-T-02): the hiring_alert_feed table check (api-contract.r1.md migration, url ~
#   '^https://www\.google\.com/alerts/feeds/[0-9]+/[0-9]+$') makes a stored non-feed URL impossible, so no
#   scenario starts from one. The outbound-allowlist scenario now asserts that the database refuses such a row
#   and the reader never requests it; registration refuses it earlier (URL format Outline, new row).
#   Changed scenarios carry @r5.
# r7 (EPIC-0008 OWN-1, EPIC-0008 api-contract.md r2; code review CR-F1 and CR-F2): the Hiring Alert feeds list
#   also carries globalPaused, the global pause flag only (no pause time, cost pause or spend data), for every
#   Candidate. The "Hiring Alert feeds" pause note C-HP-PAUSED reads that flag and follows the header pause
#   control without a reload. Changed or added scenarios carry @r7.

Feature: Registering and reading Hiring Alert feeds
  As a Candidate
  I want to register Google Alerts feeds for my hiring queries, kept apart from my Stack posts feeds
  So that Eve collects new hiring posts for me on a schedule

  Background:
    Given Phase 3 has shipped

  # ── Happy path: registration (AC 6.1, 6.4) ──────────────────

  @happy @phase3 @ac-6.1 @ac-6.4 @r1 @r4
  Scenario: A Candidate registers a Hiring Alert feed with a label
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" is signed in
    And HFEED_A answers with HTTP 200 and a valid Atom feed of 3 entries
    When she registers HFEED_A in "Hiring Alert feeds" with the label "Frontend hiring"
    Then a success toast "Hiring Alert feed added." (C-HP-FEED-ADDED) is shown
    And the "Hiring Alert feeds" section lists "Frontend hiring"
    And exactly one request was made to HFEED_A

  @happy @phase3 @ac-6.1 @r4
  Scenario: A Hiring Alert feed is listed only in the Hiring view
    Given "ada@example.com" has her own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" has registered HFEED_A as a Hiring Alert feed labelled "Frontend hiring"
    When she opens the Stack posts view
    Then the "Alert feeds" section does not list "Frontend hiring"
    And the Stack posts Alert feed count is unchanged

  @happy @phase3 @ac-6.1 @r4
  Scenario: A Stack posts Alert feed is not listed under Hiring Alert feeds
    Given "ada@example.com" has her own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" has registered SFEED_A as an Alert feed labelled "React posts"
    When she opens the Hiring view
    Then the "Hiring Alert feeds" section does not list "React posts"

  @happy @phase3 @ac-6.4 @r1 @r4
  Scenario: A Hiring Alert feed with no label is shown as a feed with the last 6 digits of its URL
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" is signed in
    And HFEED_A answers with HTTP 200 and a valid Atom feed
    When she registers HFEED_A with no label
    Then the "Hiring Alert feeds" section lists it as "Hiring Alert feed" (C-HP-FEED-FALLBACK-NAME) followed by "123456"

  @happy @phase3 @ac-6.4 @r4
  Scenario: Items from the registration fetch are stored as Hiring posts without a second request
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" is signed in
    And HFEED_A answers with a valid Atom feed of 2 LinkedIn post entries
    When she registers HFEED_A
    Then 2 Hiring posts are stored for her
    And no Stack post is stored
    And exactly one request was made to HFEED_A

  # ── Cross-list refusal (AC 6.1) ─────────────────────────────

  @sad @phase3 @ac-6.1 @r1 @r4
  Scenario: A URL registered as a Stack posts Alert feed is refused as a Hiring Alert feed with a message naming that list
    Given "ada@example.com" has her own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" has registered SFEED_A as an Alert feed
    When she registers SFEED_A as a Hiring Alert feed
    Then the registration is refused with problem "in_other_list" on field "url"
    And the URL field shows "This feed is already an Alert feed under Stack posts. Remove it there to add it here." (C-HP-FEED-ERR-OTHER-LIST)
    And no request was made to SFEED_A
    And no Hiring Alert feed is stored

  @sad @phase3 @ac-6.1 @r1 @r4
  Scenario: A URL registered as a Hiring Alert feed is refused as a Stack posts Alert feed with a message naming that list
    Given "ada@example.com" has her own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" has registered HFEED_A as a Hiring Alert feed
    When she registers HFEED_A as an Alert feed in the Stack posts view
    Then the registration is refused with problem "in_other_list" on field "url"
    And the Stack posts Alert feeds form shows under its URL field "This feed is already a Hiring Alert feed. Remove it from the Hiring view to add it here." (C-SP-FEED-ERR-OTHER-LIST)
    And no request was made to HFEED_A
    And no Alert feed is stored

  @sad @phase3 @ac-6.1 @r1 @r4
  Scenario: The Stack posts form shows the in_other_list error where it shows the duplicate error and keeps the input
    Given "ada@example.com" has her own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" has registered HFEED_A as a Hiring Alert feed
    And she is on the Stack posts view with HFEED_A in the Alert feeds URL field and the label "React posts"
    When she activates "Add feed"
    Then C-SP-FEED-ERR-OTHER-LIST is shown in the same place as the EPIC-0005 duplicate error, linked to the URL field
    And focus moves to the URL field
    And the URL field still holds HFEED_A and the label field still holds "React posts"
    And the text of C-HP-FEED-ERR-OTHER-LIST is not shown

  @sad @phase3 @ac-6.1 @ac-6.4 @r1 @r4
  Scenario: The Stack posts cross-list check compares the trimmed URL
    Given "ada@example.com" has her own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" has registered HFEED_A as a Hiring Alert feed
    When she registers "  " + HFEED_A + "  " as an Alert feed in the Stack posts view
    Then the URL field shows "This feed is already a Hiring Alert feed. Remove it from the Hiring view to add it here." (C-SP-FEED-ERR-OTHER-LIST)
    And no request was made to HFEED_A

  @happy @phase3 @ac-6.1 @ac-10.4 @r1 @r4
  Scenario: A Stack posts Alert feed registration that is in no other list behaves exactly as in EPIC-0005
    Given "ada@example.com" has her own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" has no Hiring Alert feeds
    And SFEED_A answers with a valid Atom feed
    When she registers SFEED_A as an Alert feed in the Stack posts view
    Then the Alert feed is stored and the EPIC-0005 success toast is shown
    And the text of C-SP-FEED-ERR-OTHER-LIST is not shown

  @sad @phase3 @ac-6.1 @ac-6.4 @r1 @r4
  Scenario: The cross-list check compares the trimmed URL
    Given "ada@example.com" has her own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" has registered SFEED_A as an Alert feed
    When she registers "  " + SFEED_A + "  " as a Hiring Alert feed
    Then the URL field shows "This feed is already an Alert feed under Stack posts. Remove it there to add it here." (C-HP-FEED-ERR-OTHER-LIST)

  @happy @phase3 @ac-6.1 @r4
  Scenario: After removing a Stack posts Alert feed its URL can be registered as a Hiring Alert feed
    Given "ada@example.com" has her own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" registered SFEED_A as an Alert feed and then removed it
    And SFEED_A answers with a valid Atom feed
    When she registers SFEED_A as a Hiring Alert feed
    Then the "Hiring Alert feeds" section lists it

  @permission @phase3 @ac-6.1 @ac-6.5 @r4
  Scenario: Another Candidate's Stack posts Alert feed URL does not block registration and is not revealed
    Given "ada@example.com" and "bola@example.com" each have their own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" has registered SFEED_A as an Alert feed
    And "bola@example.com" is signed in
    And SFEED_A answers with a valid Atom feed
    When she registers SFEED_A as a Hiring Alert feed
    Then her Hiring Alert feed is stored
    And no message mentions that another Candidate uses that URL

  @concurrent @phase3 @ac-6.1 @r1 @r4
  Scenario: Registering one URL in both lists at the same moment stores it in at most one list
    Given "ada@example.com" has her own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" is signed in
    And HFEED_A answers with a valid Atom feed
    When she registers HFEED_A as an Alert feed and as a Hiring Alert feed at the same moment
    Then HFEED_A is stored in exactly one of the two lists
    And the other registration is refused with problem "in_other_list"
    And the refused form shows its own line: C-SP-FEED-ERR-OTHER-LIST in the Stack posts form, C-HP-FEED-ERR-OTHER-LIST in the Hiring Alert feeds form

  @concurrent @phase3 @ac-6.1 @r4
  Scenario: The cross-list race stays closed over many repeats, with no deadlock and no partial row
    Given "ada@example.com" has her own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And HFEED_A answers with a valid Atom feed
    When the pair "register HFEED_A as a Stack posts Alert feed" and "register HFEED_A as a Hiring Alert feed" is sent at the same moment 50 times, removing whichever feed was stored between rounds
    Then every round ends with HFEED_A in exactly one list and the other request refused with problem "in_other_list"
    And no round ends with a 500 or a deadlock error
    And any round that waited more than 3 seconds for the registration lock answered 503 "service_unavailable" with Retry-After 5 and stored nothing

  # ── Refusal check order (api-contract.r1.md, POST hiring-feeds steps 4 to 9) ──

  @validation @phase3 @ac-6.1 @ac-6.2 @ac-6.3 @r1 @r4
  Scenario Outline: When several refusals apply to a Hiring Alert feed registration, the first in check order wins
    Given <state>
    And "ada@example.com" is signed in
    When she registers <url> as a Hiring Alert feed
    Then the registration is refused with <refusal>
    And no request was made to <url>
    And nothing is stored

    Examples:
      | state                                                                                                                                      | url     | refusal                                                 |
      | she has no permitted-use record of her own, the shared EPIC-0005 verification is recorded and she has 10 Hiring Alert feeds, one of them HFEED_A (fixture) | HFEED_A | "409 alert_feeds_not_verified"                          |
      | she has no permitted-use record of her own and SFEED_A is one of her Stack posts Alert feeds                                                | SFEED_A | "409 alert_feeds_not_verified"                          |
      | she has her own record and 10 Hiring Alert feeds, one of them HFEED_A                                                                       | HFEED_A | problem "limit_reached" and C-HP-FEED-ERR-LIMIT         |
      | she has her own record, 10 Hiring Alert feeds and SFEED_A as a Stack posts Alert feed                                                        | SFEED_A | problem "limit_reached" and C-HP-FEED-ERR-LIMIT         |
      | she has her own record, HFEED_A is one of her 3 Hiring Alert feeds and also a fixture Stack posts Alert feed                                 | HFEED_A | problem "duplicate" and the EPIC-0005 duplicate message |
      | she has her own record, 3 Hiring Alert feeds and SFEED_A as a Stack posts Alert feed, and SFEED_A would time out                             | SFEED_A | problem "in_other_list" and C-HP-FEED-ERR-OTHER-LIST    |

  @validation @phase3 @ac-6.3 @r4
  Scenario: A Hiring Alert feed registration with both a field error and no own record is refused for the field error first
    Given "ada@example.com" has no permitted-use record of her own
    And "ada@example.com" is signed in
    When a client in her session sends a Hiring Alert feed registration for "https://www.google.com/alerts/feeds/0123" with a valid CSRF token
    Then the registration is refused with the same URL format error EPIC-0005 gives, not "409 alert_feeds_not_verified"
    And no outbound request is made

  @permission @phase3 @ac-6.3 @r4
  Scenario Outline: Session and CSRF refusals come before the own-record refusal
    Given "bola@example.com" has no permitted-use record of her own
    When a client sends a Hiring Alert feed registration for HFEED_A <condition>
    Then the request is refused with code <code>
    And no request was made to HFEED_A

    Examples:
      | condition                                  | code              |
      | with no session                            | "unauthenticated" |
      | in her session without a valid CSRF token  | "csrf_invalid"    |

  @validation @phase3 @ac-6.1 @ac-6.2 @ac-6.3 @r1 @r4
  Scenario Outline: When several refusals apply to a Stack posts Alert feed registration, the first in check order wins
    Given <state>
    And "ada@example.com" is signed in
    When she registers <url> as an Alert feed in the Stack posts view
    Then the registration is refused with <refusal>
    And no request was made to <url>
    And nothing is stored

    Examples:
      | state                                                                                                                         | url     | refusal                                                 |
      | the shared EPIC-0005 verification is not recorded, she has her own permitted-use record and HFEED_A is one of her Hiring Alert feeds | HFEED_A | "409 alert_feeds_not_verified"                          |
      | the shared verification is recorded, she has 10 Alert feeds and HFEED_A is one of her Hiring Alert feeds                       | HFEED_A | the EPIC-0005 limit refusal                             |
      | the shared verification is recorded, SFEED_A is one of her Alert feeds and also a fixture Hiring Alert feed                    | SFEED_A | problem "duplicate" and the EPIC-0005 duplicate message |
      | the shared verification is recorded, HFEED_A is one of her Hiring Alert feeds and HFEED_A would time out                       | HFEED_A | problem "in_other_list" and C-SP-FEED-ERR-OTHER-LIST    |

  # ── Cap of 10 (AC 6.2, D5) ──────────────────────────────────

  @boundary @phase3 @ac-6.2 @r4
  Scenario: The 10th Hiring Alert feed is accepted
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" has 9 Hiring Alert feeds
    When she registers a 10th valid Hiring Alert feed
    Then she has 10 Hiring Alert feeds

  @boundary @phase3 @ac-6.2 @r1 @r4
  Scenario: An 11th Hiring Alert feed is refused with a message naming the limit of 10
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" has 10 Hiring Alert feeds
    When she registers an 11th valid Hiring Alert feed
    Then the URL field shows "The limit is 10 Hiring Alert feeds. Remove one to add another." (C-HP-FEED-ERR-LIMIT)
    And no request was made to the 11th feed's URL
    And she still has 10 Hiring Alert feeds

  @boundary @phase3 @ac-6.2 @r4
  Scenario: 10 Stack posts Alert feeds do not block Hiring Alert feeds
    Given "ada@example.com" has her own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" has 10 Stack posts Alert feeds
    When she registers a valid Hiring Alert feed
    Then she has 1 Hiring Alert feed
    And she still has 10 Stack posts Alert feeds

  @boundary @phase3 @ac-6.2 @r4
  Scenario: 10 Hiring Alert feeds do not block Stack posts Alert feeds
    Given "ada@example.com" has her own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" has 10 Hiring Alert feeds and 9 Stack posts Alert feeds
    When she registers a 10th Stack posts Alert feed
    Then she has 10 Stack posts Alert feeds and 10 Hiring Alert feeds

  @boundary @phase3 @ac-6.2 @ac-6.4 @r4
  Scenario: After removing one of 10 Hiring Alert feeds a new one can be registered
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" has 10 Hiring Alert feeds
    When she removes one and registers a new valid Hiring Alert feed
    Then she has 10 Hiring Alert feeds

  @permission @phase3 @ac-6.2 @ac-6.5 @r4
  Scenario: The cap counts only the session Candidate's Hiring Alert feeds
    Given "ada@example.com" and "bola@example.com" each have their own permitted-use record
    And "ada@example.com" has 10 Hiring Alert feeds
    And "bola@example.com" has none
    When "bola@example.com" registers a valid Hiring Alert feed
    Then her registration is accepted

  @concurrent @phase3 @ac-6.2 @r1 @r4
  Scenario: Two registrations competing for the 10th slot leave at most 10 Hiring Alert feeds
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" has 9 Hiring Alert feeds
    When she sends two registrations of different valid URLs at the same moment
    Then she has exactly 10 Hiring Alert feeds
    And the other registration is refused with problem "limit_reached" and "The limit is 10 Hiring Alert feeds. Remove one to add another." (C-HP-FEED-ERR-LIMIT)

  # ── Own permitted-use record: section states (AC 6.3, 6.6, D12, D14) ──
  # r4: replaces the r1 shared-record scenarios (Operator/invitee wording, canRecordVerification,
  #   "shared with Stack posts", "Record it under Stack posts", one shared record for both lists).

  @sad @phase3 @ac-6.3 @ac-6.6 @r4
  Scenario Outline: A Candidate with no permitted-use record of her own sees the not-recorded panel, whatever the shared record says
    Given "<candidate>" has no permitted-use record of her own
    And the shared EPIC-0005 Alert feed verification is <shared>
    And "<candidate>" is signed in
    When she opens the Hiring view
    Then the Hiring Alert feeds list she receives has verification null and no feeds
    And the "Hiring Alert feeds" section shows "You haven't recorded permitted use" (C-HP-VERIFY-MISSING-TITLE)
    And it says "Eve reads your Hiring Alert feeds only after you record that reading them is permitted. Hiring search links and Check this job still work." (C-HP-VERIFY-MISSING-BODY)
    And it shows the button "Record permitted use" (C-HP-VERIFY-MISSING-ACTION)
    And the registration form is unavailable

    Examples:
      | candidate        | shared       |
      | ada@example.com  | recorded     |
      | ada@example.com  | not recorded |
      | bola@example.com | recorded     |
      | bola@example.com | not recorded |

  @sad @phase3 @ac-6.3 @r4
  Scenario: The Hiring Alert feeds section names no other person and no shared record
    Given "bola@example.com" has no permitted-use record of her own
    And "bola@example.com" is signed in
    When she opens the Hiring view, records her permitted use and opens the Update dialog
    Then no text in the "Hiring Alert feeds" section or the dialog contains "the person who runs your Eve", "Operator", "shared with Stack posts" or "Record it under Stack posts"
    And no control in the section links to the Stack posts Alert feeds section

  @happy @phase3 @ac-6.6 @r4
  Scenario: With her own record the section shows its date and an Update button, and the form
    Given "bola@example.com" recorded her own permitted use dated 2026-10-21 with the basis "Read Google's terms for Alerts RSS on 21 Oct."
    And "bola@example.com" is signed in
    When she opens the Hiring view
    Then the Hiring Alert feeds list she receives has verification verifiedOn 2026-10-21 and verificationBasis "Read Google's terms for Alerts RSS on 21 Oct."
    And the "Hiring Alert feeds" section shows "Permitted use recorded 21 Oct 2026" (C-HP-VERIFY-DONE)
    And it shows the button "Update" (C-HP-VERIFY-UPDATE) with the accessible name "Update permitted use for Hiring Alert feeds" (C-HP-VERIFY-UPDATE-SR)
    And the page text does not contain "Read Google's terms for Alerts RSS on 21 Oct."
    And the registration form is available

  @permission @phase3 @ac-6.3 @ac-6.6 @r4 @r7
  Scenario: The Hiring Alert feeds response has no role field, and the Operator and an invited Candidate see the same panel
    Given neither "ada@example.com" (Operator) nor "bola@example.com" (invited) has a permitted-use record of her own
    When each requests the Hiring Alert feeds list and opens the Hiring view
    Then each response holds exactly the fields verification, feeds, limit and globalPaused
    And neither response holds canRecordVerification or any other role field
    And neither response holds globalPausedAt, the cost pause or any spend figure
    And both see the same not-recorded panel text and the same "Record permitted use" button

  # ── Record and update the check (AC 6.6) ────────────────────

  @happy @phase3 @ac-6.6 @r4
  Scenario: "Record permitted use" opens the permitted-use dialog empty
    Given "bola@example.com" has no permitted-use record of her own
    And today in WAT is 2026-10-24
    And she is on the Hiring view
    When she activates "Record permitted use"
    Then a dialog titled "Permitted use for Hiring Alert feeds" (C-HP-VERIFY-DIALOG-TITLE) opens
    And it says "This record is yours and covers only your Hiring Alert feeds. Eve reads them only after it's saved. Only you see the basis." (C-HP-VERIFY-DIALOG-HELP)
    And "Verification date (Required)" holds 2026-10-24 and "Basis for permitted use (Required)" is empty
    And its submit button reads "Save permitted use" (C-HP-VERIFY-SUBMIT)
    And it offers no action to delete or clear a record

  @happy @phase3 @ac-6.6 @r4
  Scenario: Any Candidate records her own permitted use and the registration form appears
    Given "bola@example.com" has no permitted-use record of her own
    And today in WAT is 2026-10-24
    And she has opened the permitted-use dialog from "Record permitted use"
    When she enters the date 2026-10-21 and the basis "Read Google's terms for Alerts RSS on 21 Oct." and activates "Save permitted use"
    Then the save is accepted with a valid CSRF token and answers with verification verifiedOn 2026-10-21
    And a success toast "Permitted use saved." (C-HP-VERIFY-SAVED) is shown
    And the section shows "Permitted use recorded 21 Oct 2026" (C-HP-VERIFY-DONE), "Your feeds" (C-HP-FEEDS-TITLE) and the registration form
    And focus moves to the Feed URL field
    And the toast does not contain the basis

  @happy @phase3 @ac-6.6 @r4
  Scenario: "Update" opens the dialog pre-filled with her own record
    Given "bola@example.com" recorded her own permitted use dated 2026-10-21 with the basis "Read Google's terms for Alerts RSS on 21 Oct."
    And she is on the Hiring view
    When she activates "Update"
    Then a dialog titled "Permitted use for Hiring Alert feeds" (C-HP-VERIFY-DIALOG-TITLE) opens
    And it holds the date 2026-10-21 and the basis "Read Google's terms for Alerts RSS on 21 Oct."
    And its submit button reads "Save permitted use" (C-HP-VERIFY-SUBMIT)

  @happy @phase3 @ac-6.6 @r4
  Scenario: A save from "Update" replaces her earlier record
    Given "bola@example.com" recorded her own permitted use dated 2026-10-21 with the basis "Read Google's terms for Alerts RSS on 21 Oct."
    And today in WAT is 2026-10-24
    And she has opened the dialog from "Update"
    When she changes the date to 2026-10-24 and the basis to "Re-read the Alerts terms on 24 Oct." and activates "Save permitted use"
    Then a success toast "Permitted use saved." (C-HP-VERIFY-SAVED) is shown
    And the section shows "Permitted use recorded 24 Oct 2026" (C-HP-VERIFY-DONE)
    And she has exactly one permitted-use record, dated 2026-10-24 with the basis "Re-read the Alerts terms on 24 Oct."
    And focus returns to the "Update" button

  @happy @phase3 @ac-6.6 @r4
  Scenario: Updating the record keeps her Hiring Alert feeds
    Given "ada@example.com" has her own permitted-use record and the Hiring Alert feeds HFEED_A and HFEED_B
    When she updates her permitted use with a new date and basis
    Then the save answers with her updated record and the feeds HFEED_A and HFEED_B, masked
    And she still has 2 Hiring Alert feeds

  @happy @phase3 @ac-6.6 @r4
  Scenario: Cancel discards edits in the permitted-use dialog
    Given "bola@example.com" recorded her own permitted use dated 2026-10-21 with the basis "Read Google's terms for Alerts RSS on 21 Oct."
    And she has opened the dialog from "Update" and changed the basis to "Something else"
    When she activates "Cancel"
    Then the dialog closes and no save is sent
    And her record still has the basis "Read Google's terms for Alerts RSS on 21 Oct."
    And focus returns to the "Update" button

  @validation @phase3 @ac-6.6 @r4
  Scenario Outline: A refused permitted-use field shows its error in the dialog, keeps the input and saves nothing
    Given "bola@example.com" has no permitted-use record of her own
    And today in WAT is 2026-10-24
    And she has opened the permitted-use dialog
    When she enters the date <date> and the basis <basis> and activates "Save permitted use"
    Then the <field> field shows <message>
    And focus moves to the <field> field
    And the dialog still holds the date <date> and the basis <basis>
    And she has no permitted-use record

    Examples:
      | date       | basis                                       | field                     | message                                                                                               |
      | (empty)    | "Read Google's terms."                      | Verification date         | "Enter the verification date." (C-SP-VERIFY-DATE-ERR)                                                 |
      | 2026-10-25 | "Read Google's terms."                      | Verification date         | "Enter today or an earlier date." (C-SP-VERIFY-DATE-FUTURE)                                           |
      | 2026-10-21 | ""                                          | Basis for permitted use   | "Enter the basis for permitted use." (C-SP-VERIFY-BASIS-ERR)                                          |
      | 2026-10-21 | "   " (spaces only)                         | Basis for permitted use   | "Enter the basis for permitted use." (C-SP-VERIFY-BASIS-ERR)                                          |
      | 2026-10-21 | 501 "a" characters                          | Basis for permitted use   | "Use 500 characters or fewer." (C-SP-VERIFY-BASIS-LONG)                                               |
      | 2026-10-21 | "Read\u202Eterms" (a bidi control)          | Basis for permitted use   | "The basis has hidden characters Eve can't save. Type it again or paste it as plain text." (C-SP-VERIFY-BASIS-ERR-CHARS) |

  @validation @phase3 @ac-6.6 @r4
  Scenario Outline: The permitted-use save refuses each invalid field with its problem code and saves nothing
    Given "bola@example.com" has no permitted-use record of her own
    And today in WAT is 2026-10-24
    When a client in her session sends a permitted-use save with a valid CSRF token and the body <body>
    Then the response is 400 "bad_request" with the message "The request is not valid."
    And its field errors are exactly <fieldErrors>
    And she has no permitted-use record

    Examples:
      | body                                                                      | fieldErrors                                    |
      | verifiedOn missing, verificationBasis "Read terms."                       | verifiedOn / missing                           |
      | verifiedOn null, verificationBasis "Read terms."                          | verifiedOn / missing                           |
      | verifiedOn "2026-02-30", verificationBasis "Read terms."                  | verifiedOn / invalid                           |
      | verifiedOn "21/10/2026", verificationBasis "Read terms."                  | verifiedOn / invalid                           |
      | verifiedOn 20261021 (a number), verificationBasis "Read terms."           | verifiedOn / invalid                           |
      | verifiedOn "2026-10-25", verificationBasis "Read terms."                  | verifiedOn / future_date                       |
      | verifiedOn "2026-10-21", verificationBasis missing                        | verificationBasis / missing                    |
      | verifiedOn "2026-10-21", verificationBasis "  \t "                        | verificationBasis / missing                    |
      | verifiedOn "2026-10-21", verificationBasis 42 (a number)                  | verificationBasis / invalid                    |
      | verifiedOn "2026-10-21", verificationBasis "Read\u0007terms" (BEL)         | verificationBasis / invalid_characters         |
      | verifiedOn "2026-10-21", verificationBasis "Read\u200Bterms" (ZWSP)        | verificationBasis / invalid_characters         |
      | verifiedOn "2026-10-21", verificationBasis 501 "a" characters              | verificationBasis / too_long                   |
      | verifiedOn "2026-10-21", verificationBasis 501 "\u0007" characters         | verificationBasis / invalid_characters         |

  @validation @phase3 @ac-6.6 @r4
  Scenario: Every field error of a permitted-use save is returned and shown at once
    Given "bola@example.com" has no permitted-use record of her own
    And today in WAT is 2026-10-24
    And she has opened the permitted-use dialog
    When she enters the date 2026-10-25 and an empty basis and activates "Save permitted use"
    Then the response field errors are verifiedOn / future_date and verificationBasis / missing
    And the dialog shows "Enter today or an earlier date." and "Enter the basis for permitted use." together
    And focus moves to the Verification date field

  @validation @phase3 @ac-6.6 @r4
  Scenario Outline: A malformed permitted-use body is refused as a plain bad request
    Given "bola@example.com" has no permitted-use record of her own
    When a client in her session sends a permitted-use save with a valid CSRF token and <body>
    Then the response is 400 "bad_request" with no field errors
    And she has no permitted-use record

    Examples:
      | body                                                                              |
      | the JSON array ["2026-10-21", "Read terms."]                                      |
      | the JSON string "2026-10-21"                                                      |
      | a valid date and basis plus the unknown key "candidateId" set to ada's id         |

  @boundary @phase3 @ac-6.6 @r4
  Scenario Outline: The permitted-use date may be today in WAT but not tomorrow in WAT
    Given "bola@example.com" has no permitted-use record of her own
    And the time is <now>
    When she saves her permitted use dated <date> with the basis "Read terms."
    Then the save is <result>

    Examples:
      | now                    | date       | result                                   |
      | 2026-10-24T22:59:00Z   | 2026-10-24 | accepted                                 |
      | 2026-10-24T22:59:00Z   | 2026-10-25 | refused with verifiedOn / future_date    |
      | 2026-10-24T23:01:00Z   | 2026-10-25 | accepted                                 |
      | 2026-10-24T23:01:00Z   | 2026-10-26 | refused with verifiedOn / future_date    |
      | 2026-10-24T23:01:00Z   | 1999-01-01 | accepted                                 |

  @boundary @phase3 @ac-6.6 @r4
  Scenario Outline: Basis length is measured in code points after trimming
    Given "bola@example.com" has no permitted-use record of her own
    When she saves her permitted use dated 2026-10-21 with the basis <basis>
    Then the save is <result>

    Examples:
      | basis                                                       | result                                           |
      | 1 "a" character                                             | accepted                                         |
      | 500 "a" characters                                          | accepted                                         |
      | 500 "a" characters with 3 spaces before and after           | accepted and stored as the 500 "a" characters    |
      | 500 "é" characters (500 code points)                        | accepted                                         |
      | 501 "a" characters                                          | refused with verificationBasis / too_long        |
      | "Line one\nLine two\tend" (a line break and a tab)          | accepted with the line break and tab kept        |

  @sad @phase3 @ac-6.6 @r4
  Scenario: A network failure while saving shows the retry error and keeps the input
    Given "bola@example.com" has no permitted-use record of her own
    And she has entered the date 2026-10-21 and the basis "Read terms." in the permitted-use dialog
    When the save fails because the network is unavailable
    Then the dialog shows "Couldn't save permitted use. Nothing changed. Try again." (C-HP-VERIFY-ERR-NET)
    And focus moves to that message
    And the dialog still holds the date 2026-10-21 and the basis "Read terms."
    And the section still shows "You haven't recorded permitted use"

  @sad @phase3 @ac-6.6 @r4
  Scenario Outline: A failed save shows the right message and keeps the input
    Given "bola@example.com" recorded her own permitted use dated 2026-10-21 with the basis "Read terms."
    And she has changed the basis to "Read the terms again." in the Update dialog
    When the save answers <response>
    Then the dialog shows <message>
    And the dialog still holds the basis "Read the terms again."
    And her record still has the basis "Read terms."

    Examples:
      | response                                    | message                                                                       |
      | 500 internal_error                          | "Couldn't save permitted use. Nothing changed. Try again." (C-HP-VERIFY-ERR-NET) |
      | a 4xx with the message "Something is wrong." | "Something is wrong." verbatim (C-SP-ERR-API)                                 |
      | a 4xx without a message                     | "Couldn't save permitted use. Nothing changed. Try again." (C-HP-VERIFY-ERR-NET) |

  @permission @phase3 @ac-6.6 @r4
  Scenario Outline: A permitted-use save without a session or a valid CSRF token is refused and records nothing
    Given "bola@example.com" has no permitted-use record of her own
    When a client sends a valid permitted-use save <condition>
    Then the request is refused with code <code> and message <message>
    And she has no permitted-use record

    Examples:
      | condition                                                    | code              | message                                         |
      | with no session and a valid-looking CSRF token               | "unauthenticated" | "Sign in to continue."                          |
      | in her session with no CSRF token                            | "csrf_invalid"    | "The request is missing a valid CSRF token."    |
      | in her session with another session's CSRF token             | "csrf_invalid"    | "The request is missing a valid CSRF token."    |

  @permission @phase3 @ac-6.6 @r4
  Scenario: The permitted-use save has no role check
    Given neither "ada@example.com" (Operator) nor "bola@example.com" (invited) has a permitted-use record of her own
    When each saves her own permitted use with a valid CSRF token
    Then both saves answer 200 with the saver's own record
    And neither save answers 404 or 403

  @duplicate @phase3 @ac-6.6 @r4
  Scenario: Saving the same permitted use twice leaves one record with a newer update time
    Given "bola@example.com" saved her permitted use dated 2026-10-21 with the basis "Read terms." at 10:00 WAT
    When she saves the same date and basis again at 10:05 WAT
    Then she has exactly one permitted-use record, dated 2026-10-21 with the basis "Read terms."
    And its update time is 10:05 WAT

  @concurrent @phase3 @ac-6.6 @r4
  Scenario: When two saves of her record race, the last successful save wins with no conflict prompt
    Given "bola@example.com" has the Hiring view open in tab A and tab B
    When she saves the basis "From tab A" in tab A and then the basis "From tab B" in tab B
    Then she has exactly one permitted-use record, with the basis "From tab B"
    And neither tab shows a conflict prompt
    And tab A shows the "From tab B" basis the next time its Update dialog opens after a reload

  @boundary @phase3 @ac-6.6 @r4
  Scenario: A recorded permitted use cannot be deleted
    Given "bola@example.com" recorded her own permitted use dated 2026-10-21 with the basis "Read terms."
    When she opens the Hiring view and its Update dialog
    Then neither offers an action to delete or clear the record
    And a client request to delete her record by any method is not served and leaves the record unchanged
    And a save with an empty date and an empty basis is refused and leaves the record unchanged

  @happy @phase3 @ac-6.6 @ac-10.2 @r4
  Scenario Outline: The permitted-use save works during both pauses
    Given "bola@example.com" has no permitted-use record of her own
    And <pause>
    When she records her own permitted use
    Then the save is accepted and "Permitted use saved." is shown
    And the dialog shows no pause note

    Examples:
      | pause                                    |
      | the global pause is on                   |
      | the cost ceiling has paused paid work    |

  @happy @phase3 @ac-6.6 @ac-10.2 @ac-10.3 @r4
  Scenario: Recording or updating permitted use makes no outbound request, calls no AI and spends nothing
    Given outbound requests are recorded with live network blocked
    And "bola@example.com" has no permitted-use record of her own
    When she records her permitted use and then updates it
    Then no outbound request was made
    And no AI provider is called
    And no spend is recorded

  @permission @phase3 @ac-6.6 @r4
  Scenario: The basis is never logged
    Given log output is captured
    When "bola@example.com" records her permitted use with the basis "Basis-marker-7c1f"
    And she updates it with the basis "Basis-marker-9e2a"
    And the Hiring Alert feeds list is read for her
    Then no log line contains "Basis-marker-7c1f" or "Basis-marker-9e2a"
    And the log records a hiring feed verification save with her Candidate id

  @permission @phase3 @ac-6.5 @ac-6.6 @r4
  Scenario: The basis is returned only to its author
    Given "bola@example.com" recorded her own permitted use with the basis "Bola's basis"
    And "ada@example.com" recorded her own permitted use with the basis "Ada's basis"
    When each requests the Hiring Alert feeds list and the Hiring posts list, and each daily summary is rendered
    Then only "bola@example.com"'s Hiring Alert feeds response contains "Bola's basis"
    And only "ada@example.com"'s Hiring Alert feeds response contains "Ada's basis"
    And neither summary and neither Hiring posts response contains either basis

  # ── Registration and reads gated by the caller's own record (AC 6.3, 6.5) ──

  @sad @phase3 @ac-6.3 @r4
  Scenario: Registering a Hiring Alert feed without her own record is refused and nothing is fetched
    Given "bola@example.com" has no permitted-use record of her own
    When a client in her session sends a Hiring Alert feed registration for HFEED_A with a valid CSRF token
    Then the response is 409 "alert_feeds_not_verified" with the message "Record the permitted-use verification for Google Alerts feeds before registering a feed."
    And no request was made to HFEED_A
    And no Hiring Alert feed is stored

  @sad @phase3 @ac-6.3 @r4
  Scenario: A registration refused for no own record shows the not-recorded panel when the page was stale
    Given "bola@example.com" has the Hiring view open with a registration form from stale data
    And she has no permitted-use record of her own
    And she has typed HFEED_A into the Feed URL field
    When she activates "Add feed"
    Then the form shows "Record the permitted-use verification for Google Alerts feeds before registering a feed." (C-SP-ERR-API) and keeps HFEED_A
    And the Hiring Alert feeds list is read again
    And the section then shows "You haven't recorded permitted use" in place of the form

  @permission @phase3 @ac-6.3 @ac-6.5 @r4
  Scenario: One Candidate's own record never enables another Candidate's registration
    Given "ada@example.com" has her own permitted-use record
    And "bola@example.com" has no permitted-use record of her own
    When a client in "bola@example.com"'s session sends a Hiring Alert feed registration for HFEED_A with a valid CSRF token
    Then the response is 409 "alert_feeds_not_verified"
    And "bola@example.com" sees "You haven't recorded permitted use" in the Hiring view

  @permission @phase3 @ac-6.5 @ac-6.6 @r4
  Scenario: Saving one Candidate's record never changes another Candidate's record
    Given "ada@example.com" recorded her own permitted use dated 2026-10-01 with the basis "Ada's basis"
    And "bola@example.com" has no permitted-use record of her own
    When "bola@example.com" records her permitted use dated 2026-10-21 with the basis "Bola's basis"
    Then "ada@example.com"'s record is still dated 2026-10-01 with the basis "Ada's basis" and the same update time
    And "ada@example.com" sees "Permitted use recorded 1 Oct 2026"
    And "bola@example.com" sees "Permitted use recorded 21 Oct 2026"

  @permission @phase3 @ac-6.5 @r4
  Scenario: Permitted-use records are protected by forced row-level security
    Given "ada@example.com" and "bola@example.com" each have their own permitted-use record
    When a database session scoped to "bola@example.com" reads permitted-use records for Hiring Alert feeds
    Then it reads exactly one row, hers
    And a query without a Candidate scope returns no rows
    And a write in her scope that names "ada@example.com"'s Candidate id is refused

  @happy @phase3 @ac-6.3 @r4
  Scenario: The shared EPIC-0005 record neither enables Hiring Alert feeds for the Operator nor for anyone else
    Given the Operator "ada@example.com" recorded the shared EPIC-0005 Alert feed verification
    And neither "ada@example.com" nor "bola@example.com" has a permitted-use record of her own
    When each sends a Hiring Alert feed registration for HFEED_A with a valid CSRF token
    Then both responses are 409 "alert_feeds_not_verified"
    And no request was made to HFEED_A

  @happy @phase3 @ac-6.3 @r4
  Scenario: The missing shared EPIC-0005 record does not block a Candidate's own Hiring Alert feeds
    Given the shared EPIC-0005 Alert feed verification is not recorded
    And "bola@example.com" has her own permitted-use record
    And HFEED_A answers with a valid Atom feed
    And SFEED_A answers with a valid Atom feed
    When she registers HFEED_A as a Hiring Alert feed and SFEED_A as a Stack posts Alert feed
    Then her Hiring Alert feed HFEED_A is stored
    And the Stack posts registration of SFEED_A is refused with "409 alert_feeds_not_verified", as in EPIC-0005
    And no request was made to SFEED_A

  @happy @phase3 @ac-6.3 @ac-6.6 @r4
  Scenario: Recording her own permitted use never changes the shared EPIC-0005 record
    Given the shared EPIC-0005 Alert feed verification is not recorded
    And "ada@example.com", the Operator, has no permitted-use record of her own
    When she records her own permitted use from the Hiring view
    Then the shared EPIC-0005 Alert feed verification is still not recorded
    And the Stack posts view still shows the EPIC-0005 not-verified state and "Record verification"
    And her Stack posts Alert feed registration is still refused with "409 alert_feeds_not_verified"

  @permission @phase3 @ac-6.3 @r4
  Scenario: The shared EPIC-0005 verification write stays Operator-only
    Given the shared EPIC-0005 Alert feed verification is not recorded
    And "bola@example.com" has her own permitted-use record dated 2026-10-21
    When a client in "bola@example.com"'s session sends a write of the shared EPIC-0005 verification with a valid CSRF token
    Then it is refused with 404 "not_found", as in EPIC-0005
    And the shared EPIC-0005 Alert feed verification is still not recorded
    And her own permitted-use record is still dated 2026-10-21

  @happy @phase3 @ac-6.3 @r4
  Scenario: The Operator's EPIC-0005 verification write is unchanged and leaves every Hiring record alone
    Given neither "ada@example.com" nor "bola@example.com" has a permitted-use record of her own
    When "ada@example.com", the Operator, records the shared EPIC-0005 Alert feed verification from the Stack posts view
    Then the shared verification is recorded and "Verification saved." is shown, as in EPIC-0005
    And neither "ada@example.com" nor "bola@example.com" has a permitted-use record of her own

  @happy @phase3 @ac-6.3 @r4
  Scenario: The Operator's existing EPIC-0005 record is not copied into a Hiring record when Phase 3 ships
    Given the Operator "ada@example.com" recorded the shared EPIC-0005 Alert feed verification on 2026-09-30 before Phase 3
    When the Phase 3 migration runs
    Then no Candidate has a permitted-use record for Hiring Alert feeds
    And "ada@example.com" sees "You haven't recorded permitted use" in the Hiring view
    And her Hiring Alert feed registration is refused with "409 alert_feeds_not_verified" until she records her own

  @concurrent @phase3 @ac-6.3 @r4
  Scenario: A registration racing her first permitted-use save never stores a feed without her record
    Given "bola@example.com" has no permitted-use record of her own
    And HFEED_A answers with a valid Atom feed
    When a client in her session sends her first permitted-use save and a Hiring Alert feed registration for HFEED_A at the same moment
    Then either the registration is refused with "409 alert_feeds_not_verified" and no feed is stored, or her record exists and HFEED_A is stored
    And no Hiring Alert feed of hers exists without her permitted-use record

  @concurrent @phase3 @ac-6.1 @ac-6.5 @r4
  Scenario: Registrations of different Candidates do not change each other's result
    Given "ada@example.com" and "bola@example.com" each have their own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And each has 9 Hiring Alert feeds
    And HFEED_A and HFEED_B answer with a valid Atom feed
    When "ada@example.com" registers HFEED_A and "bola@example.com" registers HFEED_A as a Stack posts Alert feed and HFEED_B as a Hiring Alert feed, all at the same moment
    Then "ada@example.com" has 10 Hiring Alert feeds including HFEED_A
    And "bola@example.com" has 10 Hiring Alert feeds including HFEED_B and the Stack posts Alert feed HFEED_A
    And no registration was refused with "in_other_list" or "limit_reached"

  # ── Scheduled reads per Candidate (AC 6.3, 6.4, 6.5) ────────

  @sad @phase3 @ac-6.3 @r4
  Scenario: A scheduled run reads no Hiring Alert feed when no Candidate has her own record
    Given the shared EPIC-0005 Alert feed verification is recorded
    And neither "ada@example.com" nor "bola@example.com" has a permitted-use record of her own
    And each has a Hiring Alert feed stored by a fixture, HFEED_A and HFEED_B
    When the scheduled read run at 08:00 WAT completes
    Then no request is made to HFEED_A or HFEED_B
    And no Hiring post is stored
    And each Candidate's Hiring read run is recorded as skipped_unverified

  @happy @phase3 @ac-6.3 @ac-6.5 @r4
  Scenario: A scheduled run reads only the Hiring Alert feeds of Candidates with their own record
    Given "ada@example.com" has her own permitted-use record and the Hiring Alert feed HFEED_A
    And "bola@example.com" has no permitted-use record of her own and the Hiring Alert feed HFEED_B stored by a fixture
    When the scheduled read run at 08:00 WAT completes
    Then HFEED_A received exactly 1 request and its new entries are stored as her Hiring posts
    And no request is made to HFEED_B
    And "bola@example.com"'s Hiring read run is recorded as skipped_unverified

  @happy @phase3 @ac-6.3 @r4
  Scenario: A Candidate's Hiring Alert feeds are read from the first scheduled run after she records her check
    Given "bola@example.com" has no permitted-use record of her own and the Hiring Alert feed HFEED_B stored by a fixture
    And the 08:00 WAT run made no request to HFEED_B
    When she records her own permitted use at 09:00 WAT
    And the 14:00 WAT run completes
    Then HFEED_B received exactly 1 request in the 14:00 WAT run
    And no request was made to HFEED_B between 09:00 and 14:00 WAT

  @sad @phase3 @ac-6.3 @ac-6.4 @r4
  Scenario: A failure in one Candidate's Hiring read does not stop another Candidate's read
    Given "ada@example.com" and "bola@example.com" each have their own permitted-use record
    And "ada@example.com" has the Hiring Alert feed HFEED_A and "bola@example.com" has the Hiring Alert feed HFEED_B
    And "ada@example.com"'s Hiring read fails with an internal error before its first request
    When the 08:00 WAT run completes
    Then HFEED_B received exactly 1 request and its new entries are stored as "bola@example.com"'s Hiring posts
    And "bola@example.com"'s Hiring read run is recorded as completed

  @sad @phase3 @ac-6.4 @r4
  Scenario Outline: A failure in the Stack posts read does not stop Hiring reads, and a Hiring read failure does not stop the Stack posts read
    Given the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" has her own permitted-use record, the Stack posts Alert feed SFEED_A and the Hiring Alert feed HFEED_A
    And "bola@example.com" has her own permitted-use record and the Hiring Alert feed HFEED_B
    And <failing> fails with an internal error before its first request
    When the 08:00 WAT run completes
    Then <read> each received exactly 1 request

    Examples:
      | failing                                      | read                |
      | the Stack posts read                         | HFEED_A and HFEED_B |
      | "ada@example.com"'s Hiring read              | SFEED_A and HFEED_B |

  @permission @phase3 @ac-6.3 @r4
  Scenario: A Candidate whose account is not active is not read, even with her own record
    Given "bola@example.com" has her own permitted-use record and the Hiring Alert feed HFEED_B
    And her account is not active under EPIC-0002
    When the 08:00 WAT run completes
    Then no request is made to HFEED_B

  # ── EPIC-0005 feed rules, unchanged (AC 6.4) ────────────────

  @validation @phase3 @ac-6.4 @r4 @r5
  Scenario Outline: A URL that does not match the Alert feed pattern exactly is refused before any request
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" is signed in
    When she registers <url> as a Hiring Alert feed
    Then the registration is refused with the same URL format error EPIC-0005 gives
    And no outbound request is made

    Examples:
      | url                                                                                     |
      | "http://www.google.com/alerts/feeds/0123/4567"                                          |
      | "https://google.com/alerts/feeds/0123/4567"                                             |
      | "https://www.google.com/alerts/feeds/0123"                                              |
      | "https://www.google.com/alerts/feeds/0123/4567/extra"                                   |
      | "https://www.google.com/alerts/feeds/0123/45a7"                                         |
      | "https://www.google.com/search?q=site:linkedin.com/posts"                               |
      | "https://www.google.com/search?q=hiring"                                                |
      | "https://www.linkedin.com/search/results/content/?keywords=hiring"                      |
      | "https://www.google.com/alerts/feeds/0123/4567?x=1"                                     |

  @validation @phase3 @ac-6.4 @r4
  Scenario Outline: The label follows the EPIC-0005 rules
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" is signed in
    And HFEED_A answers with a valid Atom feed
    When she registers HFEED_A with the label <label>
    Then the result is <result>

    Examples:
      | label                       | result                                            |
      | 60 "a" characters           | accepted                                          |
      | 61 "a" characters           | refused with the EPIC-0005 label-too-long error   |
      | "   " (spaces only)         | accepted as no label                              |
      | "  Frontend hiring  "       | accepted and stored as "Frontend hiring"          |
      | "Hiring\tposts" (a tab)     | refused with the EPIC-0005 invalid-characters error |

  @duplicate @phase3 @ac-6.4 @r4
  Scenario: A URL already registered as a Hiring Alert feed is refused as a duplicate
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" has registered HFEED_A as a Hiring Alert feed
    When she registers HFEED_A as a Hiring Alert feed again
    Then the registration is refused with the EPIC-0005 duplicate message
    And no request was made to HFEED_A

  @duplicate @phase3 @ac-6.4 @r4
  Scenario: Double-submitting a Hiring Alert feed registration stores one feed
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" is signed in
    And HFEED_A answers with a valid Atom feed
    When she activates register twice in quick succession with HFEED_A
    Then exactly one Hiring Alert feed with HFEED_A is stored for her

  @sad @phase3 @ac-6.4 @r4
  Scenario Outline: A failing registration fetch stores nothing and gives the EPIC-0005 reason
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" is signed in
    And HFEED_A <response>
    When she registers HFEED_A as a Hiring Alert feed
    Then the registration is refused with reason code <code>
    And no Hiring Alert feed and no Hiring post is stored

    Examples:
      | response                                 | code                |
      | is not reachable                          | not_reachable       |
      | answers with HTTP 500                     | unexpected_response |
      | answers with HTTP 302 to another URL      | redirected          |
      | answers with HTTP 200 and an HTML page    | not_a_feed          |
      | streams more than CAP bytes               | too_large           |
      | does not answer within TIMEOUT            | timed_out           |

  @happy @phase3 @ac-6.4 @r4
  Scenario: Hiring Alert feeds are read at 02:00, 08:00, 14:00 and 20:00 WAT, one GET per feed per run
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" has Hiring Alert feeds HFEED_A and HFEED_B
    When the scheduled runs at 02:00, 08:00, 14:00 and 20:00 WAT complete
    Then each of HFEED_A and HFEED_B received exactly 4 requests, one per run

  @happy @phase3 @ac-6.4 @r4
  Scenario: Stack posts Alert feeds and Hiring Alert feeds are read on the same schedule without double reads
    Given "ada@example.com" has her own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" has the Alert feed SFEED_A and the Hiring Alert feed HFEED_A
    When the 14:00 WAT run completes
    Then SFEED_A received exactly 1 request and its items became Stack posts only
    And HFEED_A received exactly 1 request and its items became Hiring posts only

  @sad @phase3 @ac-6.4 @r4
  Scenario: A failed read marks the Hiring Alert feed failing with reason and time, and the others continue
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" has Hiring Alert feeds HFEED_A and HFEED_B
    And HFEED_A answers with HTTP 500 on every attempt in the 08:00 WAT run
    And HFEED_B answers with a valid Atom feed
    When the 08:00 WAT run completes
    Then HFEED_A shows the failing state with "Unexpected response" and the failure time in WAT
    And HFEED_B's new entries are stored as Hiring posts

  @sad @phase3 @ac-6.4 @r4
  Scenario: A failed Hiring Alert feed read is retried with the board readers' bounded backoff
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" has the Hiring Alert feed HFEED_A
    And HFEED_A times out on the first attempt and answers with a valid feed on the second
    When the 08:00 WAT run completes
    Then HFEED_A is not marked failing
    And the number of attempts did not exceed the board readers' retry limit

  @happy @phase3 @ac-6.4 @r1 @r4
  Scenario: Removing a Hiring Alert feed stops reading it and keeps its Hiring posts
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" has the Hiring Alert feed HFEED_A labelled "Frontend hiring" with 3 Hiring posts
    When she removes "Frontend hiring"
    Then a success toast "Hiring Alert feed removed." (C-HP-REMOVE-DONE) is shown
    And the next scheduled run makes no request to HFEED_A
    And her 3 Hiring posts are still listed, with the removed-feed source label

  @duplicate @phase3 @ac-6.4 @r4
  Scenario: Removing a Hiring Alert feed that was already removed changes nothing
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" removed the Hiring Alert feed HFEED_A in another tab
    When she removes it again from this tab
    Then no other feed is removed
    And the list shows no HFEED_A after reload

  @sad @phase3 @ac-6.4 @ac-10.3 @r4
  Scenario: A redirect during a scheduled read of a Hiring Alert feed is not followed
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" has the Hiring Alert feed HFEED_A
    And HFEED_A answers with HTTP 302 to "https://www.google.com/url?q=https://www.linkedin.com/posts/x"
    When the 08:00 WAT run completes
    Then no request is made to the redirect target
    And HFEED_A shows the failing state with "Redirected (not followed)"

  @sad @phase3 @ac-6.4 @ac-10.3 @r4 @r5
  Scenario: A Hiring Alert feed URL outside the Google Alerts feed path cannot be stored, so Eve never requests a Google search page
    Given "ada@example.com" has her own permitted-use record
    And outbound requests are recorded
    When a direct database insert tries to store the Hiring Alert feed URL "https://www.google.com/search?q=hiring" for "ada@example.com"
    And the 08:00 WAT run then completes
    Then the database refuses the insert with the hiring_alert_feed URL check
    And "ada@example.com" has no Hiring Alert feed with that URL
    And no request is made to "https://www.google.com/search?q=hiring" or to any other Google search page

  @happy @phase3 @ac-6.4 @r4
  Scenario: A scheduled run during the global pause reads no Hiring Alert feed
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" has the Hiring Alert feed HFEED_A
    And the global pause is on
    When the 14:00 WAT run time arrives
    Then no request is made to HFEED_A
    And the run is recorded as skipped

  @happy @phase3 @ac-6.4 @r7
  Scenario Outline: The Hiring Alert feeds list carries the global pause flag for every Candidate
    Given <pause state>
    And "bola@example.com" (invited, without the spend feature) is signed in
    When she requests the Hiring Alert feeds list
    Then the response has globalPaused <flag>

    Examples:
      | pause state                                                       | flag  |
      | the global pause is on                                            | true  |
      | the global pause is off                                           | false |
      | the global pause is off and the cost ceiling has paused paid work | false |

  @happy @phase3 @ac-6.4 @r7
  Scenario Outline: The Hiring Alert feeds pause note follows the header pause control without a reload
    Given <before>
    And "ada@example.com" (Operator) has her own permitted-use record
    And she is on the Hiring view
    When she <action> from the header pause control
    Then the "Hiring Alert feeds" section <after> without a page reload, focus change or navigation
    And the note agrees with the header pause control

    Examples:
      | before                  | action                                     | after                                      |
      | the global pause is off | pauses automation                          | shows the pause note C-HP-PAUSED           |
      | the global pause is on  | resumes automation and confirms the resume | no longer shows the pause note C-HP-PAUSED |

  @happy @phase3 @ac-6.4 @r4
  Scenario: Hiring Alert feed registration follows the EPIC-0005 global pause rule
    Given "ada@example.com" has her own permitted-use record
    And the global pause is on
    And "ada@example.com" is signed in
    And HFEED_A answers with a valid Atom feed
    When she registers HFEED_A as a Hiring Alert feed
    Then the outcome equals EPIC-0005's outcome for registering an Alert feed during a global pause

  @happy @phase3 @ac-6.4 @ac-10.2 @r4
  Scenario: A cost-ceiling pause does not stop Hiring Alert feed reads
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" has the Hiring Alert feed HFEED_A
    And the cost ceiling has paused paid work
    When the 08:00 WAT run completes
    Then HFEED_A received exactly 1 request
    And its new entries are stored as Hiring posts

  @happy @phase3 @ac-6.4 @r4
  Scenario: After registration no response, page or log shows the full Hiring Alert feed URL again
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" has registered HFEED_A labelled "Frontend hiring"
    When she loads the Hiring view and the server writes read-run logs
    Then the list shows "Frontend hiring" and "123456" only
    And no list response, page or log line contains the full HFEED_A

  @happy @phase3 @ac-6.4 @r4
  Scenario: The full Hiring Alert feed URL appears only in the response that registers it
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" is signed in
    And HFEED_A answers with a valid Atom feed
    When she registers HFEED_A
    Then the registration response contains the full HFEED_A
    And every later response about that feed shows only its label and "123456"

  # ── Tenancy (AC 6.5) ────────────────────────────────────────

  @permission @phase3 @ac-6.5 @r4
  Scenario: A Candidate never sees another Candidate's Hiring Alert feeds
    Given "ada@example.com" and "bola@example.com" each have their own permitted-use record
    And "ada@example.com" has the Hiring Alert feed labelled "Ada frontend hiring"
    And "bola@example.com" has the Hiring Alert feed labelled "Bola backend hiring"
    When "bola@example.com" opens the Hiring view
    Then the "Hiring Alert feeds" section lists only "Bola backend hiring"

  @permission @phase3 @ac-6.5 @r2 @r4
  Scenario: A Candidate cannot remove another Candidate's Hiring Alert feed by its id
    Given "ada@example.com" and "bola@example.com" each have their own permitted-use record
    And "ada@example.com" has a Hiring Alert feed with id F1
    And "bola@example.com" is signed in
    When she sends a removal for feed id F1 with a valid CSRF token
    Then the response is 204, the same as for an unknown id
    And "ada@example.com" still has feed F1

  @permission @phase3 @ac-6.5 @r4
  Scenario: Hiring Alert feed rows are protected by forced row-level security
    Given "ada@example.com" and "bola@example.com" each have their own permitted-use record
    And "ada@example.com" and "bola@example.com" each have 2 Hiring Alert feeds
    When a database session scoped to "bola@example.com" counts Hiring Alert feeds and their read runs
    Then it counts 2 feeds and only her read runs
    And a query without a Candidate scope returns no rows

  @permission @phase3 @ac-6.5 @r4
  Scenario: One Candidate's failing Hiring Alert feed is never shown to another
    Given "ada@example.com" and "bola@example.com" each have their own permitted-use record
    And "ada@example.com" has a failing Hiring Alert feed
    When "bola@example.com" opens the Hiring view
    Then no failing feed is shown to her

  @permission @phase3 @ac-6.5 @r4
  Scenario: The same feed URL registered by two Candidates is stored and read for each separately
    Given "ada@example.com" and "bola@example.com" each have their own permitted-use record
    And "ada@example.com" and "bola@example.com" have both registered HFEED_A as a Hiring Alert feed
    When the 08:00 WAT run completes
    Then each Candidate's feed has its own last-read state
    And each Candidate has her own Hiring posts from HFEED_A

  @permission @phase3 @ac-6.5
  Scenario: Hiring Alert feed data without a session is refused
    Given nobody is signed in
    When a client requests the list of Hiring Alert feeds
    Then the request is refused with code "unauthenticated"

  # ── No AI, no spend (AC 10.2) ───────────────────────────────

  @happy @phase3 @ac-10.2 @r4
  Scenario: Registration and scheduled reads make no AI call and record no spend
    Given "ada@example.com" has her own permitted-use record
    And "ada@example.com" is signed in
    When she registers HFEED_A and the 08:00 WAT run reads it
    Then no AI provider is called
    And no spend is recorded

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   99  (99 automated, 0 @manual) — 18 are Scenario Outlines
#                    r4: 58 → 97. The 10 r1 shared-record scenarios are removed; 2 check-order, 1 cross-list
#                    race and 46 own-record scenarios are added (panel, dialog, PUT rules, D15/D16, per-Candidate reads).
#                    r5: 97 (no change). The stored-URL allowlist scenario now asserts the table check; the URL
#                    format Outline gains the row "https://www.google.com/search?q=hiring".
#                    r7: 97 → 99. The no-role-field scenario also expects globalPaused; 2 Outlines added
#                    (globalPaused flag per pause state; pause note follows the header control).
# Path coverage:     happy, sad, validation, boundary, permission, duplicate, concurrent
# Gaps:              EPIC-0005's full feed-rule depth (code points, control characters, busy 503, log frames)
#                    is asserted by reference to EPIC-0005 behaviour, not repeated case by case. The Architect
#                    should state whether the EPIC-0005 tests are parameterised over both feed kinds.
#                    r4: none for AC 6.3, 6.5 and 6.6.
# ─────────────────────────────────────────────────────────────────────
