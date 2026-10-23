# Revision r6 (2026-10-23): prd.r6.md D20 answers Open question 11 and architecture.r6.md folds Job criteria
#   into Job Preferences in slice B2. Scenarios that name the separate Job criteria record, its version or its
#   endpoints are tagged @until-slice-B2 and retire when B2 merges; their B2 replacements are in
#   job-criteria-in-preferences.feature. The invitee verification row and null basis (slice C) are there too.
# Revision r5 (2026-10-23)
# Source: EPIC-0002 r5-addendum.md (D18, D19, R5-1 to R5-4, K6 to K10) on prd.r4.md AC 1, 6 and 12;
#   EPIC-0004 prd.r4.md AC 5.1 (Job criteria); EPIC-0005 prd.r1.md AC 3 to 8 (Stack posts).
# AC IDs are <section>.<position> in prd.r4.md, as in the other files. Every scenario is tagged @r5.
# Personas (same as data-isolation.feature):
#   Operator:    Ada Okafor,    Google sub "google-sub-ada-0001"
#   Candidate A: Kofi Mensah,   Google sub "google-sub-kofi-0101"
#   Candidate B: Wanjiru Kamau, Google sub "google-sub-wanjiru-0102"
# Feed URLs are illustrative Google Alerts feed URLs of the pattern EPIC-0005 AC 4.2 accepts.
# Slice tags: @slice-A0 golden capture, @slice-A1 tenancy migration, @slice-C invitees and the per-Candidate
#   feed read, @slice-F per-Candidate summary, @slice-G export and deletion. Untagged scenarios hold from A1
#   and need a second Candidate, so they run end to end from slice C and as repository tests before it.
# Copy is quoted from EPIC-0004 copy-deck.md (C-JC-SKIP-TECH) and EPIC-0005 copy-deck.md (C-SP-*).
# (r6) Open question 11 is answered by D20; the keyword and technology rules are specified in
#   job-criteria-in-preferences.feature (R6-2).

Feature: Job criteria and Stack posts belong to one Candidate
  As a Candidate
  I want my Job criteria, Alert feeds and Stack posts visible and changeable only by me
  So that another Candidate's stack and private feeds never shape what I see

  Background:
    Given the multi-Candidate migration has run and Ada is the Operator
    And Kofi is an active Candidate who has completed onboarding
    And Wanjiru is an active Candidate who has completed onboarding

  # ── Happy path ──────────────────────────────────────────────

  @happy @r5 @ac-1.2 @slice-A1
  Scenario: The owner's Job criteria become the Operator's own row with every value kept
    Given before migration the installation's Job criteria are a minimum core Match of 85% with Frameworks "React, Next.js" and Technologies "TypeScript" at version 3
    When the multi-Candidate migration runs
    Then Ada's Job criteria are a minimum core Match of 85% with Frameworks "React, Next.js" and Technologies "TypeScript" at version 3
    And the Job criteria record carries Ada's Candidate ID

  @happy @r5 @ac-1.2 @slice-A1
  Scenario Outline: The owner's Stack posts records become the Operator's with every value kept
    Given before migration the installation has <count> "<record kind>" records
    When the multi-Candidate migration runs
    Then Ada has <count> "<record kind>" records with values equal to before
    And every "<record kind>" record carries Ada's Candidate ID

    Examples:
      | record kind              | count |
      | Alert feed               | 2     |
      | Stack post               | 5     |
      | Stack post from a removed feed | 1 |
      | scheduled feed read run  | 4     |

  @happy @r5 @ac-1.2 @slice-A1
  Scenario: A posting's verified technologies stay a shared posting fact through migration
    Given before migration posting "PSK-2291" has verified technologies "React" and "TypeScript"
    And posting "FLW-0410" has no technology data checked
    And posting "AND-0077" was checked and mentions no technology
    When the multi-Candidate migration runs
    Then "PSK-2291" still has verified technologies "React" and "TypeScript"
    And "FLW-0410" still reads as not checked
    And "AND-0077" still reads as checked with none found

  @happy @r5 @ac-6.1
  Scenario: Each Candidate's Job criteria decide only that Candidate's postings
    Given Kofi's Job criteria list Technologies "Vue"
    And Wanjiru's Job criteria list Technologies "React"
    And posting "PSK-2291" mentions only "React" and is a strong core Match for both
    When both Candidates' evaluations of "PSK-2291" finish
    Then "PSK-2291" is skipped for Kofi with the reason "Skipped: doesn't mention your frameworks or technologies."
    And "PSK-2291" is ranked for Wanjiru

  @happy @r5 @ac-6.1 @until-slice-B2
  Scenario: Saving Job criteria re-decides only the saving Candidate's postings
    Given posting "PSK-2291" is ranked for both Kofi and Wanjiru with a core Match of 75%
    When Kofi saves a minimum core Match of 80%
    Then "PSK-2291" is skipped for Kofi as a weak core Match
    And "PSK-2291" is still ranked for Wanjiru
    And Wanjiru's Job criteria version is unchanged

  @happy @r5 @ac-6.1 @slice-C
  Scenario: Each Candidate's scheduled feed read stores posts for that Candidate only
    Given Kofi has registered the Alert feed "https://www.google.com/alerts/feeds/1101/2201"
    And Wanjiru has registered the Alert feed "https://www.google.com/alerts/feeds/1102/2202"
    When the 08:00 WAT scheduled feed read runs
    Then each post read from Kofi's feed is stored for Kofi only
    And each post read from Wanjiru's feed is stored for Wanjiru only
    And Kofi and Wanjiru each have one feed read run recorded for 08:00 WAT

  @happy @r5 @ac-6.1
  Scenario: Matched technologies on a Stack post come from its own Candidate's Job criteria
    Given Kofi's Job criteria list Technologies "Vue"
    And Wanjiru's Job criteria list Technologies "React"
    And both Candidates' feeds return the LinkedIn post "Shipping our React and Vue design system"
    When the scheduled feed read stores the post for both Candidates
    Then Kofi's copy of the post lists the matched technology "Vue" only
    And Wanjiru's copy of the post lists the matched technology "React" only

  @happy @r5 @ac-6.1 @slice-F
  Scenario: The Stack posts section of a daily summary holds the recipient's own posts and links
    Given Kofi has 3 new Stack posts and Wanjiru has 7 new Stack posts since their last summaries
    And Kofi's Job criteria list Frameworks "Vue" and Wanjiru's list Frameworks "React"
    When Kofi's daily summary is rendered
    Then its Stack posts section lists Kofi's 3 new posts and none of Wanjiru's
    And its search links are built from "Vue" and do not contain "React"

  @happy @r5 @ac-6.3 @slice-A0
  Scenario: The owner's Job criteria verdicts and Stack posts output are recorded before tenancy
    Given the golden capture runs against the code on main
    When it records the owner's postings under the criteria 80% with Frameworks "React" and Technologies "TypeScript"
    And it records the Stack posts parsed from the checked-in Alert feed fixture under the same criteria
    Then the snapshot holds a verdict for each posting with technologies not checked, checked with none found, and a verified list
    And the Stack posts snapshot holds each post's canonical URL, kind, title, snippet and matched technologies

  # ── Sad path ────────────────────────────────────────────────

  @sad @r5 @ac-6.3 @slice-A1
  Scenario: A Stack post naming another Candidate's Alert feed as its source is refused by the database
    Given Kofi has the Alert feed "feed-kofi-01"
    When a Stack post for Wanjiru is stored with source feed "feed-kofi-01"
    Then the store is refused
    And Wanjiru has no Stack post with source feed "feed-kofi-01"

  @sad @r5 @ac-6.2
  Scenario: Removing another Candidate's Alert feed by its ID looks like removing an unknown ID and changes nothing
    Given Kofi has the Alert feed "feed-kofi-01"
    When Wanjiru removes the Alert feed "feed-kofi-01"
    Then Wanjiru gets the same response as for removing an Alert feed ID that never existed
    And Kofi still has the Alert feed "feed-kofi-01"
    And Kofi's Stack posts from "feed-kofi-01" still show their source

  @sad @r5 @ac-6.3 @slice-C
  Scenario: A revoked Candidate's feeds are not read
    Given Kofi has registered the Alert feed "https://www.google.com/alerts/feeds/1101/2201"
    And Ada has revoked Kofi
    When the 14:00 WAT scheduled feed read runs
    Then no request is made to Kofi's feed URL
    And no feed read run is recorded for Kofi at 14:00 WAT

  # ── Validation ──────────────────────────────────────────────

  @validation @r5 @ac-6.1
  Scenario: A URL registered by another Candidate is accepted and reveals nothing
    Given Kofi has registered the Alert feed "https://www.google.com/alerts/feeds/1101/2201"
    When Wanjiru registers the Alert feed "https://www.google.com/alerts/feeds/1101/2201"
    Then Wanjiru's feed is registered
    And Wanjiru sees no error "This feed is already registered."
    And Wanjiru's feeds page shows no label, date or failure of Kofi's feed

  @validation @r5 @ac-6.1
  Scenario: A Candidate's own duplicate URL is still refused
    Given Wanjiru has registered the Alert feed "https://www.google.com/alerts/feeds/1102/2202"
    When Wanjiru registers the Alert feed "https://www.google.com/alerts/feeds/1102/2202" again
    Then the registration is refused with "This feed is already registered."

  # ── Boundary ────────────────────────────────────────────────

  @boundary @r5 @ac-6.1
  Scenario: The 10-feed limit counts only the Candidate's own feeds
    Given Kofi has registered 10 Alert feeds
    And Wanjiru has registered 9 Alert feeds
    When Wanjiru registers a tenth Alert feed
    Then Wanjiru's tenth feed is registered
    And Wanjiru's feed counter reads "10 of 10"

  @boundary @r5 @ac-6.1
  Scenario: The 11th feed is refused for the Candidate who already has 10
    Given Kofi has registered 10 Alert feeds
    And Wanjiru has registered no Alert feed
    When Kofi registers an 11th Alert feed
    Then the registration is refused with "The limit is 10 Alert feeds. Remove one to add another."

  @boundary @r5 @ac-6.1 @slice-C
  Scenario: Retention removes posts beyond 2,000 per Candidate, not per installation
    Given Kofi has 2,000 Stack posts
    And Wanjiru has 1,500 Stack posts
    When a scheduled feed read stores 1 new post for Wanjiru
    Then Wanjiru has 1,501 Stack posts
    And Kofi still has 2,000 Stack posts

  @boundary @r5 @ac-6.1 @slice-C @until-slice-B2
  Scenario: A new Candidate's Job criteria start at 70% with empty lists
    Given Ada has invited "ngozi.eze@gmail.com"
    When Ngozi accepts the invite and signs in
    Then Ngozi's Job criteria are a minimum core Match of 70% with no Frameworks and no Technologies at version 1
    And the Stack posts page shows Ngozi the empty state for empty Job criteria

  # ── Permission ──────────────────────────────────────────────

  @permission @r5 @ac-6.2 @until-slice-B2
  Scenario Outline: A Candidate's own-record views show only their own Job criteria and Stack posts data
    Given Kofi and Wanjiru each have "<record kind>" data holding the text "<marker>"
    When Wanjiru opens "<view>"
    Then the response holds Wanjiru's "<record kind>" data
    And the response does not contain Kofi's "<marker>"

    Examples:
      | view                 | record kind   | marker               |
      | Settings Job criteria | Job criteria | KOFI-ONLY-TECH       |
      | Stack posts list     | Stack post    | KOFI-ONLY-POST-TITLE |
      | Alert feeds page     | Alert feed    | KOFI-ONLY-FEED-LABEL |

  @permission @r5 @ac-6.2 @slice-A1
  Scenario: Only the Operator can record the Alert feeds permitted-use verification
    Given no Alert feeds verification is recorded
    When Kofi records the verification dated "2026-10-22" with basis "Read the Google terms."
    Then Kofi gets a 404 not-found response
    And no Alert feeds verification is recorded

  @permission @r5 @ac-6.2 @slice-A1
  Scenario: The Operator's verification applies to every Candidate's feeds
    Given Ada records the Alert feeds verification dated "2026-10-22" with basis "Read the Google terms."
    When Kofi opens the Alert feeds page
    Then Kofi sees the verification as "Verified"
    And Kofi can register an Alert feed

  @permission @r5 @ac-6.2 @slice-C
  Scenario: A Candidate sees no record action while the verification is missing
    Given no Alert feeds verification is recorded
    When Kofi opens the Alert feeds page
    Then Kofi sees the verification as "Not verified"
    And the record verification action is unavailable to Kofi

  @permission @r5 @ac-6.2 @until-slice-B2
  Scenario: The build fails when a Job criteria or Stack posts route has no cross-Candidate case
    Given the route table includes the seven Job criteria and Stack posts routes
    When the cross-Candidate registry test runs with the Alert feed removal case deleted
    Then the build fails naming the Alert feed removal route

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @r5 @ac-6.1
  Scenario: The same LinkedIn post is stored once per Candidate
    Given both Candidates' feeds return the post "https://www.linkedin.com/posts/ada-dev_react-activity-7101"
    When the scheduled feed read runs twice
    Then Kofi has exactly one Stack post with that URL
    And Wanjiru has exactly one Stack post with that URL

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @r5 @ac-6.1
  Scenario: A Candidate with no feeds sees no posts even when another Candidate has many
    Given Kofi has 40 Stack posts
    And Wanjiru has registered no Alert feed
    When Wanjiru opens the Stack posts list
    Then Wanjiru's list has 0 posts
    And Wanjiru sees the empty state for no registered feeds

  @empty-state @r5 @ac-12.1 @slice-G
  Scenario: Deleting a Candidate removes their Job criteria and Stack posts data and leaves the other Candidate's copy
    Given Kofi and Wanjiru each have the Stack post "https://www.linkedin.com/posts/ada-dev_react-activity-7101"
    And Ada has revoked Kofi
    When Ada deletes Kofi's data
    Then no Job criteria, Alert feed, Stack post or feed read run carries Kofi's Candidate ID
    And Wanjiru still has the Stack post "https://www.linkedin.com/posts/ada-dev_react-activity-7101"

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @r5 @ac-6.1 @until-slice-B2
  Scenario: Two Candidates saving Job criteria at the same moment each keep their own values
    Given Kofi's and Wanjiru's Job criteria are both at version 2
    When Kofi saves a minimum core Match of 60% and Wanjiru saves 90% at the same moment
    Then Kofi's Job criteria are 60% at version 3
    And Wanjiru's Job criteria are 90% at version 3

  @concurrent @r5 @ac-6.1 @slice-F
  Scenario: One Candidate's daily summary does not wait on another Candidate's feed write
    Given a feed read for Wanjiru is storing posts and has not committed
    When Kofi's daily summary claims and renders its Stack posts section
    Then Kofi's summary completes without waiting for Wanjiru's write
    And Kofi's summary lists none of Wanjiru's posts

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   28  (28 automated, 0 @manual); all tagged @r5; 2 outlines expand to 33 cases
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              Open question 11 (how the saved keyword and the technology rule combine,
#                    which tab technology_mismatch is on) has no scenario until the PM answers it.
#                    The export contents of Alert feeds (R5-4, masked URL) belong in
#                    export-deletion-and-revocation.feature at slice G.
# ─────────────────────────────────────────────────────────────────────
