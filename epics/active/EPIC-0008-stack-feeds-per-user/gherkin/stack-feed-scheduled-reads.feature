# Source: EPIC-0008 prd.md — User stories 3, 4; Acceptance criteria 3.1-3.5, 6.1, 6.4, 8.1
# Terms, people and copy rule: see stack-feed-own-record.feature header.
# Example URLs (synthetic): SFEED_A (last 6 "654321"), SFEED_B (last 6 "222333"),
#   SFEED_C = https://www.google.com/alerts/feeds/01234567890123456789/3333333333333444555 (last 6 "444555"),
#   HFEED_A and HFEED_B as in EPIC-0007 hiring-alert-feeds.feature.
# A "Stack posts read run" is the EPIC-0005 read-run row, now one per active Candidate per scheduled time, in
#   that Candidate's scope. Outcomes: completed, skipped_global_pause, skipped_unverified.
# Read order inside one scheduled time follows OD-6 (provisional): the Stack posts loop over every active
#   Candidate, then the Hiring loop. Scenarios assert isolation and counts, not the interleave, so an Architect
#   choice of a per-Candidate interleave keeps them valid (AC 3.3). "Fails with an internal error before its first
#   request" is injected by a test double; the reader's own fetch reasons are EPIC-0005's.
# Fetch retries, timeout, size cap, redirects, masking, retention and the allowlist are EPIC-0005's (AC 3.2).
# r3 (CR-E8-02, owner decisions 2026-10-29 and OWN-2): a skipped read (no own record, global pause) still applies
#   EPIC-0005 retention for that active Candidate and records the deleted count. Added scenarios carry @r3.

Feature: Scheduled Stack posts reads run once per active Candidate on her own record
  As a Candidate
  I want my verified Stack posts Alert feeds read on the normal schedule even though I am not the Operator
  So that my Stack posts list fills without me doing anything

  Background:
    Given EPIC-0008 has shipped
    And the global pause is off

  # ── Happy path: every active Candidate (AC 3.1) ─────────────

  @happy @ac-3.1 @ac-6.4
  Scenario: An invited Candidate's verified feeds are read in the same run as the Operator's, each into her own posts
    Given "ada@example.com" has her own Stack posts record and the Alert feed SFEED_A
    And "bola@example.com" has her own Stack posts record and the Alert feed SFEED_B
    And SFEED_A answers with 2 new LinkedIn post entries and SFEED_B with 3 new LinkedIn post entries
    When the scheduled read run at 08:00 WAT completes
    Then SFEED_A and SFEED_B each received exactly 1 request
    And "ada@example.com" has 2 new Stack posts and "bola@example.com" has 3 new Stack posts
    And each Candidate has exactly one Stack posts read run for 08:00 WAT, recorded as completed

  @happy @ac-3.1
  Scenario: Reads run at 02:00, 08:00, 14:00 and 20:00 WAT for every verified Candidate, one GET per feed per run
    Given "ada@example.com" has her own Stack posts record and the Alert feed SFEED_A
    And "bola@example.com" has her own Stack posts record and the Alert feeds SFEED_B and SFEED_C
    When the scheduled runs at 02:00, 08:00, 14:00 and 20:00 WAT complete
    Then each of SFEED_A, SFEED_B and SFEED_C received exactly 4 requests, one per run
    And no request was made to any of them between those times

  @happy @ac-3.1
  Scenario: Candidates' Stack posts reads run one after another, not in parallel
    Given "ada@example.com", "bola@example.com" and "chidi@example.com" each have their own Stack posts record and one Alert feed
    And each feed answers after 2 seconds
    When the 08:00 WAT run completes
    Then no two of the three feed requests were in flight at the same time

  @happy @ac-3.1 @ac-3.2
  Scenario: Within a Candidate's run the feeds are read with the EPIC-0005 order and finish
    Given "bola@example.com" has her own Stack posts record and the Alert feeds SFEED_B and SFEED_C
    And she has 2,005 Stack posts, the oldest 5 beyond the EPIC-0005 retention limit
    When the 08:00 WAT run completes
    Then her Stack posts read run was started before the first request to her feeds
    And SFEED_B and SFEED_C each received exactly 1 request
    And EPIC-0005 retention leaves her newest 2,000 Stack posts
    And her run is finished as completed with 2 feeds read

  # ── Gated by her own record (AC 3.2, 3.4) ───────────────────

  @sad @ac-3.2
  Scenario: A Candidate without her own record is skipped_unverified with no request
    Given "bola@example.com" has no Stack posts record of her own and the Alert feed SFEED_B stored by a fixture
    And "ada@example.com" has her own Stack posts record and the Alert feed SFEED_A
    When the 08:00 WAT run completes
    Then no request is made to SFEED_B
    And "bola@example.com"'s Stack posts read run is recorded as skipped_unverified
    And SFEED_A received exactly 1 request

  @sad @ac-3.4 @ac-6.1
  Scenario Outline: No record other than her own lets Eve read her feeds
    Given "bola@example.com" has no Stack posts record of her own and the Alert feed SFEED_B stored by a fixture
    And <other record>
    When the 08:00 WAT run completes
    Then no request is made to SFEED_B
    And "bola@example.com"'s Stack posts read run is recorded as skipped_unverified
    And she has no Stack post from SFEED_B

    Examples:
      | other record                                                          |
      | "ada@example.com" (the Operator) has her own Stack posts record       |
      | "chidi@example.com" has his own Stack posts record                    |
      | "bola@example.com" has her own Hiring record                          |
      | the legacy shared record exists                                       |

  @sad @ac-3.4
  Scenario: The Operator's feeds are not read on the legacy shared record alone
    Given the legacy shared record exists
    And "ada@example.com" (the Operator) has no Stack posts record of her own and the Alert feed SFEED_A stored by a fixture
    When the 08:00 WAT run completes
    Then no request is made to SFEED_A
    And "ada@example.com"'s Stack posts read run is recorded as skipped_unverified

  @happy @ac-3.1 @ac-3.2
  Scenario: Her feeds are read from the first scheduled run after she records her check
    Given "bola@example.com" has no Stack posts record of her own and the Alert feed SFEED_B
    And the 08:00 WAT run made no request to SFEED_B
    When she records her own Stack posts check at 09:00 WAT
    And the 14:00 WAT run completes
    Then SFEED_B received exactly 1 request in the 14:00 WAT run
    And no request was made to SFEED_B between 09:00 and 14:00 WAT

  @happy @ac-3.2
  Scenario: Updating her record keeps her feeds read on schedule
    Given "bola@example.com" has her own Stack posts record dated 2026-10-15 and the Alert feed SFEED_B
    When she updates her record to 2026-10-27 at 09:00 WAT
    And the 14:00 WAT run completes
    Then SFEED_B received exactly 1 request in the 14:00 WAT run

  @empty-state @ac-3.1 @ac-3.2
  Scenario: A Candidate with her own record and no feeds gets a completed run and no request
    Given "bola@example.com" has her own Stack posts record and no Alert feeds
    When the 08:00 WAT run completes
    Then her Stack posts read run is recorded as completed with 0 feeds read
    And no request is made to "www.google.com" on her behalf

  @empty-state @ac-3.1
  Scenario: A run where no Candidate has her own record makes no request
    Given no Candidate has a Stack posts record of her own
    And "ada@example.com" and "bola@example.com" each have an Alert feed stored by a fixture
    When the 08:00 WAT run completes
    Then no request is made to "www.google.com" for Stack posts
    And each active Candidate's Stack posts read run is recorded as skipped_unverified

  # ── Retention on a skipped read (CR-E8-02, OWN-2) ───────────

  @boundary @ac-3.2 @r3
  Scenario: A Candidate without her own record still has her Stack posts aged out, with no request
    Given "bola@example.com" has no Stack posts record of her own and the Alert feed SFEED_B stored by a fixture
    And she has 3 Stack posts first seen 95 days before the 08:00 WAT run and 2,004 first seen within the past 90 days
    When the 08:00 WAT run completes
    Then no request is made to SFEED_B
    And she has 2,000 Stack posts, none first seen more than 90 days ago
    And her Stack posts read run is recorded as skipped_unverified with 7 posts deleted

  @boundary @ac-3.2 @r3
  Scenario: A skipped read keeps a Candidate's Stack posts that are within the retention limits
    Given "bola@example.com" has no Stack posts record of her own
    And she has 12 Stack posts first seen 1 day ago
    When the 08:00 WAT run completes
    Then she still has 12 Stack posts
    And her Stack posts read run is recorded as skipped_unverified with 0 posts deleted

  @permission @ac-3.2 @ac-6.1 @r3
  Scenario: Retention on a skipped read deletes only that Candidate's Stack posts
    Given "bola@example.com" has no Stack posts record of her own and 2 Stack posts first seen 95 days ago
    And "chidi@example.com" is revoked under EPIC-0002 and has 2 Stack posts first seen 95 days ago
    When the 08:00 WAT run completes
    Then "bola@example.com" has no Stack posts
    And "chidi@example.com" still has 2 Stack posts and no Stack posts read run for 08:00 WAT

  @happy @ac-3.2 @r3
  Scenario: During the global pause each active Candidate's Stack posts still age out, with no request
    Given the global pause is on
    And "ada@example.com" has her own Stack posts record, the Alert feed SFEED_A, 2 Stack posts first seen 95 days ago and 1 first seen 1 day ago
    And "bola@example.com" has no Stack posts record of her own and 4 Stack posts first seen 95 days ago
    When the 08:00 WAT run time arrives
    Then no request is made to "www.google.com"
    And "ada@example.com" has 1 Stack post and her run is recorded as skipped_global_pause with 2 posts deleted
    And "bola@example.com" has no Stack posts and her run is recorded as skipped_global_pause with 4 posts deleted

  # ── Active Candidates only (AC 3.1) ─────────────────────────

  @permission @ac-3.1
  Scenario Outline: A Candidate who is not active is skipped with no run row and no request
    Given "bola@example.com" has her own Stack posts record and the Alert feed SFEED_B
    And her identity state is <state> under EPIC-0002
    And "ada@example.com" has her own Stack posts record and the Alert feed SFEED_A
    When the 08:00 WAT run completes
    Then no request is made to SFEED_B
    And "bola@example.com" has no Stack posts read run for 08:00 WAT
    And SFEED_A received exactly 1 request

    Examples:
      | state    |
      | revoked  |
      | deleting |

  @happy @ac-3.1
  Scenario: A Candidate restored to active is read again at the next run
    Given "bola@example.com" has her own Stack posts record and the Alert feed SFEED_B
    And her identity state was revoked during the 08:00 WAT run
    When her identity state becomes active at 10:00 WAT
    And the 14:00 WAT run completes
    Then SFEED_B received exactly 1 request in the 14:00 WAT run and none in the 08:00 WAT run

  # ── Global pause and cost ceiling (AC 3.2) ──────────────────

  @happy @ac-3.2
  Scenario: During the global pause each active Candidate's run is skipped_global_pause before her record is checked
    Given the global pause is on
    And "ada@example.com" has her own Stack posts record and the Alert feed SFEED_A
    And "bola@example.com" has no Stack posts record of her own and the Alert feed SFEED_B stored by a fixture
    When the 14:00 WAT run time arrives
    Then no request is made to SFEED_A or SFEED_B
    And both Candidates' Stack posts read runs are recorded as skipped_global_pause

  @happy @ac-3.2
  Scenario: A cost-ceiling pause does not stop per-Candidate Stack posts reads
    Given the cost ceiling has paused paid work
    And "bola@example.com" has her own Stack posts record and the Alert feed SFEED_B
    When the 08:00 WAT run completes
    Then SFEED_B received exactly 1 request
    And no AI provider is called and no spend is recorded

  # ── Failure isolation (AC 3.3) ──────────────────────────────

  @sad @ac-3.3
  Scenario Outline: One Candidate's Stack posts read failure does not stop another Candidate's Stack posts read
    Given "ada@example.com", "bola@example.com" and "chidi@example.com" each have their own Stack posts record
    And they have the Alert feeds SFEED_A, SFEED_B and SFEED_C respectively
    And <failing>'s Stack posts read fails with an internal error before its first request
    When the 08:00 WAT run completes
    Then <read> each received exactly 1 request and their entries are stored as their owners' Stack posts
    And those Candidates' Stack posts read runs are recorded as completed

    Examples:
      | failing             | read                  |
      | "ada@example.com"   | SFEED_B and SFEED_C   |
      | "bola@example.com"  | SFEED_A and SFEED_C   |
      | "chidi@example.com" | SFEED_A and SFEED_B   |

  @sad @ac-3.3
  Scenario Outline: Stack posts read failures and Hiring read failures never stop each other
    Given "ada@example.com" has her own Stack posts record, her own Hiring record, the Alert feed SFEED_A and the Hiring Alert feed HFEED_A
    And "bola@example.com" has her own Stack posts record, her own Hiring record, the Alert feed SFEED_B and the Hiring Alert feed HFEED_B
    And <failing> fails with an internal error before its first request
    When the 08:00 WAT run completes
    Then <read> each received exactly 1 request

    Examples:
      | failing                                         | read                                  |
      | "ada@example.com"'s Stack posts read            | SFEED_B, HFEED_A and HFEED_B          |
      | every Candidate's Stack posts read              | HFEED_A and HFEED_B                   |
      | "ada@example.com"'s Hiring read                 | SFEED_A, SFEED_B and HFEED_B          |
      | every Candidate's Hiring read                   | SFEED_A and SFEED_B                   |

  @sad @ac-3.3
  Scenario: Listing the active Candidates for the Stack posts loop fails, and the Hiring reads still run
    Given "ada@example.com" has her own Hiring record and the Hiring Alert feed HFEED_A
    And listing active Candidates for the Stack posts reads fails with an internal error
    When the 08:00 WAT run completes
    Then HFEED_A received exactly 1 request
    And the log records that the Stack posts reads failed

  @sad @ac-3.3
  Scenario: A Candidate's failed read is logged with her Candidate id and no feed URL or basis
    Given log output is captured
    And "bola@example.com" has her own Stack posts record with the basis "Basis-marker-4f2e" and the Alert feed SFEED_B
    And her Stack posts read fails with an internal error after the request to SFEED_B
    When the 08:00 WAT run completes
    Then a log line reports that the Stack posts read for her Candidate id failed
    And no log line contains the full SFEED_B or "Basis-marker-4f2e"
    And the log names the failing feed only by its id and "222333"

  @sad @ac-3.3
  Scenario: A failing feed of one Candidate is marked failing for her only and the others continue
    Given "ada@example.com" and "bola@example.com" each have their own Stack posts record
    And both have registered SFEED_A, and "bola@example.com" also has SFEED_B
    And SFEED_A answers with HTTP 500 on every attempt in "ada@example.com"'s 08:00 WAT read and with a valid feed in "bola@example.com"'s
    When the 08:00 WAT run completes
    Then "ada@example.com"'s SFEED_A shows the failing state with "Unexpected response"
    And "bola@example.com"'s SFEED_A and SFEED_B are not failing and their entries are stored as her Stack posts

  @sad @ac-3.3
  Scenario: A Candidate whose read failed is read again at the next run
    Given "bola@example.com" has her own Stack posts record and the Alert feed SFEED_B
    And her Stack posts read failed with an internal error in the 08:00 WAT run
    When the 14:00 WAT run completes
    Then SFEED_B received exactly 1 request in the 14:00 WAT run

  # ── Tenancy (AC 3.1, 6.1, 6.4) ──────────────────────────────

  @permission @ac-6.1 @ac-6.4
  Scenario: The same feed URL registered by two Candidates is read once for each, into separate posts and state
    Given "ada@example.com" and "bola@example.com" each have their own Stack posts record
    And both have registered SFEED_A
    And SFEED_A answers with 2 new LinkedIn post entries
    When the 08:00 WAT run completes
    Then SFEED_A received exactly 2 requests, one in each Candidate's scope
    And each Candidate has her own 2 Stack posts from SFEED_A
    And each Candidate's feed has its own last-read time

  @permission @ac-6.1
  Scenario: A Candidate's run reads and writes only her own scope
    Given "ada@example.com" and "bola@example.com" each have their own Stack posts record and 2 Alert feeds
    When the 08:00 WAT run completes
    Then every Stack posts read run row, feed state change and new Stack post written in "bola@example.com"'s run carries her Candidate id
    And a database session scoped to "bola@example.com" counts only her own read runs

  # ── Outbound and AI unchanged (AC 8.1) ──────────────────────

  @happy @ac-8.1
  Scenario: Per-Candidate reads request only the allowed Google Alerts feed host
    Given outbound requests are recorded
    And "ada@example.com" and "bola@example.com" each have their own Stack posts record and one Alert feed
    And "bola@example.com"'s feed entry links to "https://www.linkedin.com/posts/x" through "https://www.google.com/url?q=..."
    When the 08:00 WAT run completes
    Then the only outbound requests are to the two feed URLs on "www.google.com"
    And no request is made to "linkedin.com" or to a Google results page
    And no AI provider is called and no spend is recorded

  # ── Documentation (AC 3.5) ──────────────────────────────────

  @happy @ac-3.5
  Scenario: No code comment or document says the Stack posts read is Operator-only
    Given the EPIC-0008 candidate source tree
    When the scheduled job, the Stack posts reader and the API and architecture documents are searched for statements about the Stack posts read scope
    Then none says the Stack posts read runs only in the Operator's scope or waits for invitees to register feeds
    And the scheduled job's comment says the Stack posts read runs once for each active Candidate on her own record

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-3.1
  Scenario: A scheduled time that fires twice does not read a Candidate's feeds twice in one window
    Given "bola@example.com" has her own Stack posts record and the Alert feed SFEED_B
    When the 08:00 WAT job is triggered twice within one minute
    Then SFEED_B received at most 1 request for the 08:00 WAT window
    And her new entries are stored once

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-3.2
  Scenario: A record saved while the run is reading another Candidate takes effect in the same run or the next, never half
    Given "ada@example.com" has her own Stack posts record and the Alert feed SFEED_A that answers after 3 seconds
    And "bola@example.com" has no Stack posts record of her own and the Alert feed SFEED_B
    When "bola@example.com" records her own Stack posts check while the 08:00 WAT run is reading SFEED_A
    Then either her 08:00 WAT run is skipped_unverified with no request to SFEED_B, or it is completed with exactly 1 request to SFEED_B
    And the 14:00 WAT run makes exactly 1 request to SFEED_B

  @concurrent @ac-3.2
  Scenario: A feed removed during her run is not read after its removal
    Given "bola@example.com" has her own Stack posts record and the Alert feeds SFEED_B and SFEED_C
    When she removes SFEED_C while her 08:00 WAT run is reading SFEED_B
    Then no request is made to SFEED_C after its removal
    And no Stack post from SFEED_C is stored after its removal

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   32  (32 automated, 0 @manual) — 4 are Scenario Outlines
#                    r3: 28 → 32 (+4 retention on a skipped read).
# Path coverage:     happy, sad, boundary, permission, duplicate, empty-state, concurrent
# Gaps:              None for AC 3.1-3.5. The duplicate-trigger scenario assumes the existing job lock; the
#                    Architect confirms the guard (it is EPIC-0005 behaviour, unchanged).
# ─────────────────────────────────────────────────────────────────────
