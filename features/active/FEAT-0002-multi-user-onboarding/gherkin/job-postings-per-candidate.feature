# Revision r6 (2026-10-23): prd.r6.md R6-2, R6-3. A save now skips newly excluded-family and newly
#   keyword-mismatched postings at once (no AI call); returning postings still wait. Changed scenarios are tagged
#   @r6 and @slice-B1. The full R6 set is in job-criteria-in-preferences.feature.
# Revision r4 (2026-10-21)
# Source: EPIC-0002 prd.r4.md — User stories 7, 8, 9; Acceptance criteria 4.12 to 4.16, 5.14 to 5.17
#   (with 1.13, 4.11, 4.23, 6.2), decisions D15, R4-1, R4-3, R4-6 and conflicts C28 to C32, C39 to C42.
#   (r4, D16, D17) AC 4.11, 4.14, 4.16, 5.14, 5.16 and 5.23, decisions D16 and D17, conflicts C45 and C46;
#   architecture.r4.md "B: four tabs" and "B: family label".
#   architecture.r4.md "Job Postings per Candidate (r4; slice 8 conversion)", "B: evaluation order" and
#   "B: saved keyword as a skip rule".
# AC IDs are <section>.<position> in prd.r4.md's acceptance criteria (5.16 = sixteenth bullet of section 5).
# Built base: EPIC-0001 slice 8 (main 4ab4dc1, contract v1.12.1). Its list read, paging, cursor, filter, family
#   classifier and pre-filter are specified for one Candidate in EPIC-0001 gherkin/postings-paging-and-filter.feature,
#   postings-page-filter.feature, role-family-classification.feature and pre-filter-titles.feature. This file
#   specifies only what changes when several Candidates share the installation; every slice 8 scenario still
#   holds for each Candidate over their own postings (AC 13.1, invitee-end-to-end.feature).
# Personas:
#   Operator:  Ada Okafor,    Google sub "google-sub-ada-0001",     email "ada.okafor@gmail.com"
#   Candidate: Kofi Mensah,   Google sub "google-sub-kofi-0101",    email "kofi.mensah@gmail.com"
#   Candidate: Wanjiru Kamau, Google sub "google-sub-wanjiru-0102", email "wanjiru.kamau@gmail.com"
# Family keys are slice 8's nine (R4-1): senior_frontend, tech_lead, fullstack, product_engineering, backend,
#   mobile, devops_platform, people_management, other. Labels are slice 8's, except that (r4, D16) from slice B
#   senior_frontend is labelled "Frontend" (postings.family.senior_frontend); the key never changes. Copy is referenced by the
#   copy-deck.r4.md slot keys only: postings.list.skipExcludedFamily, postings.list.skipKeyword,
#   postingDetail.skipExcludedFamily, postingDetail.skipKeyword, prefs.keyword.label, prefs.keyword.* errors
#   and the zero-width-only information line; (r4, D17) postings.tabs.*, postings.skippedEmpty.*,
#   postings.excludedEmpty.none.*, postings.excludedEmpty.some.*, postings.allExcludedHint, postings.rankedEmpty.text,
#   postings.count.*, postings.announce.restarted and postingDetail.changePrefs. Scenarios assert the stored reason
#   and the slot, not the string.
# (r4, D17) Tab values from slice B: "ranked", "skipped" (Skipped by rules: pre-filter, Eligibility, Match and
#   keyword_mismatch), "excluded_family" (Excluded families: excluded_role_family only) and "all" (everything
#   except excluded_role_family). A1 scenarios use slice 8's three values; "skipped" there still holds every
#   skipped and excluded status, because no Candidate can exclude a family before B.
# "the response is 400 bad_request" means the existing error envelope with code "bad_request" and no postings.
# Slice tags: @slice-A1 scope by Candidate (counts, ranks, cursor version 2 and the SEC-801 time bound),
#   @slice-A2 the 5 s statement timeout (SEC-803), @slice-B tiers, excluded families, the evaluation order and
#   the saved keyword (D15). Until slice D a non-Operator Candidate's postings are not evaluated (AC 6.7, R3-3);
#   scenarios that evaluate a non-Operator's postings run end to end from slice D and at A1 and B as repository
#   and rule tests with that Candidate's seeded candidate postings and Job Preferences.
# D15 (owner 2026-10-21) answered Open question 9: the saved title keyword is a skip rule with reason
#   "keyword_mismatch", not a view filter, and not the default on-screen filter. No scenario is tagged
#   @pending-q9.

Feature: Job Postings per Candidate
  As a Candidate
  I want the Job Postings page, its counts, ranks and cursors computed over my own postings under my own tiers,
  excluded families and saved title keyword
  So that I see and Eve submits only what my Job Preferences allow, and nothing about another Candidate leaks

  Background:
    Given the multi-Candidate migration has run and Ada is the Operator
    And Kofi and Wanjiru are active Candidates who have completed onboarding

  # ── Happy path: counts and tabs per Candidate (A1) ──────────

  @happy @ac-5.16 @ac-6.2 @slice-A1 @r4
  Scenario: Each Candidate's totalCount counts only their own postings
    Given Kofi has 12 ranked candidate postings and Wanjiru has 30 ranked candidate postings
    And 8 of those postings are the same shared Job Postings for both
    When Kofi requests the Job Postings list with tab "ranked" and limit 25
    Then the response contains 12 postings
    And "totalCount" is 12
    And "nextCursor" is null

  @happy @ac-5.16 @slice-A1 @r4
  Scenario Outline: Every tab counts only the signed-in Candidate's postings
    Given Kofi has 10 ranked, 4 skipped and 2 waiting candidate postings
    And Wanjiru has 50 ranked, 40 skipped and 9 waiting candidate postings
    When Kofi requests the Job Postings list with tab "<tab>"
    Then "totalCount" is <total>
    And every returned posting is one of Kofi's candidate postings

    Examples:
      | tab     | total |
      | ranked  | 10    |
      | skipped | 4     |
      | all     | 16    |

  @happy @ac-5.16 @slice-A1 @r4
  Scenario: waitingToBeCheckedCount counts only the signed-in Candidate's waiting postings
    Given Kofi has 2 candidate postings with status "waiting_to_be_checked"
    And Wanjiru has 9 candidate postings with status "waiting_to_be_checked"
    And 1 shared Job Posting is waiting for both
    When Kofi requests the Job Postings list with tab "all"
    Then "waitingToBeCheckedCount" is 2

  @happy @ac-5.16 @slice-A1 @r4
  Scenario: The same shared posting has a different status on each Candidate's page
    Given the shared Job Posting "Senior Backend Engineer" at "Paystack" is ranked for Kofi
    And the same Job Posting is skipped for Wanjiru with the reason "violated_rule"
    When Kofi and Wanjiru each request the Job Postings list with tab "all"
    Then Kofi's page shows the posting with status "ranked"
    And Wanjiru's page shows the posting with status "skipped" and the reason "violated_rule"

  @happy @ac-5.16 @slice-A1 @r4
  Scenario: The family filter and keyword narrow only the signed-in Candidate's postings
    Given Kofi has 3 ranked "backend" postings titled "Backend Engineer"
    And Wanjiru has 20 ranked "backend" postings titled "Backend Engineer"
    When Kofi requests the Job Postings list with tab "ranked", families "backend" and keyword "engineer"
    Then "totalCount" is 3

  @happy @ac-5.16 @slice-A1 @r4
  Scenario: Discovery time on the All and Skipped tabs is the Candidate's own discovery time
    Given the shared Job Posting "Platform Engineer" at "Moniepoint" was first discovered for Wanjiru on "2026-11-02T07:05:00Z"
    And the same Job Posting was first discovered for Kofi on "2026-11-04T07:05:00Z"
    When Kofi requests the Job Postings list with tab "all"
    Then the posting's discovered time on Kofi's page is "2026-11-04T07:05:00Z"
    And it sorts among Kofi's postings by that time

  # ── Happy path: ranks per Candidate (A1, B) ─────────────────

  @happy @ac-5.16 @slice-A1 @r4
  Scenario: Rank numbers count only the signed-in Candidate's ranked postings
    Given Wanjiru has 40 ranked postings that all rank above every posting of Kofi's under the shared tiers
    And Kofi has 5 ranked postings
    When Kofi requests the Job Postings list with tab "ranked"
    Then Kofi's postings have ranks 1, 2, 3, 4 and 5

  @happy @ac-5.14 @ac-5.16 @slice-B @r4
  Scenario: The same two postings rank in opposite orders for Candidates with opposite tiers
    Given Kofi's tiers put "backend" in tier 1 and "senior_frontend" in tier 3
    And Wanjiru's tiers put "senior_frontend" in tier 1 and "backend" in tier 3
    And both have the ranked shared postings "Senior Backend Engineer" at "Paystack" and "Senior Frontend Engineer" at "Flutterwave", each with 80% Match coverage
    When Kofi and Wanjiru each request the Job Postings list with tab "ranked"
    Then on Kofi's page "Paystack" has rank 1 and "Flutterwave" has rank 2
    And on Wanjiru's page "Flutterwave" has rank 1 and "Paystack" has rank 2

  @happy @ac-5.14 @ac-5.16 @slice-B @r4
  Scenario: A Candidate's rank numbers are their submission order
    Given Kofi's tiers put "backend" in tier 1, "devops_platform" in tier 2 and every other family in tier 3
    And Kofi has 6 ranked postings across those families
    When Kofi requests the Job Postings list with tab "ranked"
    And the order of Kofi's queued postings for his next automatic submissions is read
    Then the rank numbers on Kofi's page follow that submission order exactly

  @happy @ac-5.14 @slice-B @r4
  Scenario Outline: Ties under a Candidate's tiers are broken as slice 8 built
    Given Kofi has two ranked postings in tier 1 with 80% Match coverage
    And they differ only in that <difference>
    When Kofi requests the Job Postings list with tab "ranked"
    Then "<first>" has rank 1

    Examples:
      | difference                                                                           | first           |
      | "Acme Backend" comes from an employer board and "Remote Backend" from a remote board | Acme Backend    |
      | "Acme Backend" is an employer-board posting and "Pasted Backend" is a pasted link    | Acme Backend    |
      | "Early Backend" was discovered for Kofi before "Late Backend"                        | Early Backend   |
      | they share a discovery time and "Backend A" has the lower ID                         | Backend A       |

  @happy @ac-5.14 @ac-5.16 @slice-B @r4
  Scenario: A filtered Ranked list keeps the Candidate's own ranks with gaps
    Given Kofi's tiers put "backend" in tier 1 and "mobile" in tier 2
    And Kofi has ranked postings "Backend One", "Mobile One", "Backend Two" in that order
    When Kofi requests the Job Postings list with tab "ranked" and families "mobile"
    Then the response contains "Mobile One" with rank 2

  @happy @ac-1.13 @ac-5.16 @slice-A1 @r4
  Scenario: The Operator's pages under migrated preferences equal the A0 page snapshot
    Given the A0 Job Postings page snapshot recorded against "main" before migration
    And the A0 posting fixtures are seeded for Ada and migrated
    When Ada requests every tab and filter of the A0 fixed set at limit 5
    Then each "totalCount", "waitingToBeCheckedCount", first two pages of IDs in order, rank numbers and null-or-not "nextCursor" equal the snapshot

  # ── Cursor version 2 (A1, SEC-801) ──────────────────────────

  @happy @ac-5.16 @slice-A1 @r4
  Scenario: A Candidate follows their own cursor to the end of their list
    Given Kofi has 12 ranked postings
    When Kofi requests the Job Postings list with tab "ranked" and limit 5
    And Kofi requests the list again with each returned "nextCursor" until it is null
    Then 3 pages are returned with 5, 5 and 2 postings
    And every one of Kofi's 12 ranked postings appears exactly once

  @permission @ac-5.16 @ac-6.2 @slice-A1 @r4
  Scenario Outline: A cursor issued to one Candidate is refused for every other Candidate
    Given <issuer> has 30 ranked postings and received a "nextCursor" for tab "<tab>" with limit 10
    And <user> has 30 ranked postings
    When <user> requests the Job Postings list with that cursor, tab "<tab>" and limit 10
    Then the response is 400 bad_request
    And the response contains no postings, no count and no cursor
    And the response body is byte-identical to the response for a cursor the server never issued

    Examples:
      | issuer  | user    | tab     |
      | Kofi    | Wanjiru | ranked  |
      | Wanjiru | Kofi    | all     |
      | Ada     | Kofi    | skipped |
      | Kofi    | Ada     | ranked  |

  @permission @ac-5.16 @slice-A1 @r4
  Scenario: A cursor refused for another Candidate reveals nothing about the issuer's postings
    Given Kofi received a "nextCursor" for tab "ranked" after a first page of 10 postings
    When Wanjiru requests the Job Postings list with Kofi's cursor
    Then the response is 400 bad_request
    And the response names no posting, rank, total, family or keyword of Kofi's

  @sad @ac-5.16 @slice-B @r4
  Scenario: A cursor issued before the Candidate's tiers change is refused
    Given Kofi received a "nextCursor" for tab "ranked" under preferences version 4
    And Kofi saves preferences version 5 moving "backend" from tier 1 to tier 2
    When Kofi requests the Job Postings list with that cursor and tab "ranked"
    Then the response is 400 bad_request
    And a request for the first page without a cursor returns Kofi's postings ranked under version 5

  @happy @ac-5.16 @slice-B @r4
  Scenario: A cursor stays valid after a preferences change that leaves the tiers alone
    Given Kofi received a "nextCursor" for tab "ranked" under preferences version 4
    And Kofi saves preferences version 5 changing only his pay floor
    When Kofi requests the Job Postings list with that cursor and tab "ranked"
    Then the response contains Kofi's next page of ranked postings

  @sad @ac-5.16 @slice-A1 @r4
  Scenario: A version 1 cursor issued before slice A1 deployed is refused once
    Given Ada received a slice 8 version 1 "nextCursor" for tab "ranked" before slice A1 deployed
    When Ada requests the Job Postings list with that cursor after slice A1 deployed
    Then the response is 400 bad_request
    And the Job Postings page reloads the first page of the Ranked tab

  @validation @ac-5.16 @slice-A1 @r4
  Scenario Outline: A validly signed cursor with an out-of-range time is 400, never 500
    Given Kofi has 30 ranked postings
    And the test signs a version 2 cursor for Kofi, tab "all" and no filter, with a valid signature and the time <time>
    When Kofi requests the Job Postings list with that cursor and tab "all"
    Then the response is 400 bad_request
    And the response is never 500
    And no database error is logged

    Examples:
      | time                                                  |
      | -1 microseconds (1969-12-31T23:59:59.999999Z)         |
      | 2200-01-01T00:00:00.000001Z                           |
      | 9223372036854775807 microseconds                      |
      | -9223372036854775808 microseconds                     |
      | 1.5 microseconds (not an integer)                     |

  @boundary @ac-5.16 @slice-A1 @r4
  Scenario Outline: A validly signed cursor at the edge of the time range is accepted
    Given Kofi has 30 postings on the All tab
    And the test signs a version 2 cursor for Kofi, tab "all" and no filter, with a valid signature, the time <time> and a valid posting ID
    When Kofi requests the Job Postings list with that cursor and tab "all"
    Then the response status is 200
    And the response contains only Kofi's postings that sort after that position

    Examples:
      | time                        |
      | 1970-01-01T00:00:00.000000Z |
      | 2200-01-01T00:00:00.000000Z |

  @permission @ac-5.16 @slice-A1 @r4
  Scenario: A cursor signed under the slice 8 key label is refused after slice A1
    Given the test signs a version 2 cursor for Kofi with the slice 8 key label instead of "eve/job-postings-cursor/v2"
    When Kofi requests the Job Postings list with that cursor
    Then the response is 400 bad_request

  # ── Statement timeout (A2, SEC-803) ─────────────────────────

  @sad @ac-5.16 @slice-A2 @r4
  Scenario: A Job Postings query that runs longer than 5 seconds is stopped with the generic error
    Given the api's database connections run with a statement timeout of 5 seconds
    And the test makes Kofi's ranked postings query take 6 seconds
    When Kofi requests the Job Postings list with tab "ranked"
    Then the response is 500 with the generic error envelope after about 5 seconds
    And the log entry for the stopped query names Kofi's Candidate ID
    And the log entry holds no posting title, company, keyword or Match evidence

  @boundary @ac-5.16 @slice-A2 @r4
  Scenario: A Job Postings query that finishes inside 5 seconds succeeds
    Given the api's database connections run with a statement timeout of 5 seconds
    And the test makes Kofi's ranked postings query take 4 seconds
    When Kofi requests the Job Postings list with tab "ranked"
    Then the response status is 200

  @concurrent @ac-5.16 @slice-A2 @r4
  Scenario: One Candidate's slow page does not hold another Candidate's page past the timeout
    Given the test makes Kofi's ranked postings query take 6 seconds
    When Kofi and Wanjiru request their Ranked tabs at the same moment
    Then Kofi's request ends with the generic error after about 5 seconds
    And Wanjiru's request returns her postings within her normal response time

  @happy @ac-5.16 @slice-A2 @r4
  Scenario Outline: Worker jobs and migrations run without the api statement timeout
    Given the "<process>" opens its database connection
    When the connection's statement timeout is read
    Then it is not 5 seconds

    Examples:
      | process                      |
      | worker                       |
      | migrate-and-grant command    |

  @happy @ac-5.16 @slice-A2 @r4
  Scenario: Ranking a 24,000-posting Candidate stays inside the timeout
    Given Kofi has 24,000 ranked postings and Wanjiru has 24,000 ranked postings
    When Kofi requests the last page of his Ranked tab by following "nextCursor" at limit 100
    Then every page returns within 5 seconds
    And the rank computation reads only Kofi's ranked rows

  # ── Shared pre-filter (AC 5.17) ─────────────────────────────

  @happy @ac-5.17 @slice-A1 @r4
  Scenario: The pre-filter runs once when a posting is first stored and its skip is shared
    Given discovery stores the new Job Posting "Senior Sales Engineer, EMEA" from a board both Kofi and Wanjiru use
    When the pre-filter checks the posting
    And the posting is evaluated for Kofi and for Wanjiru
    Then the pre-filter ran exactly once for that posting
    And the posting is skipped for Kofi and for Wanjiru with the reason "not_software_role"
    And no AI call was made for the posting

  @happy @ac-5.17 @slice-A1 @r4
  Scenario: A Candidate who first sees a pre-filtered posting later gets the stored skip without an AI call
    Given the Job Posting "Customer Success Engineer" was skipped by the pre-filter when it was stored on "2026-11-02"
    And Wanjiru enables that posting's board on "2026-11-05"
    When the posting is evaluated for Wanjiru
    Then the posting is skipped for Wanjiru with the reason "not_software_role"
    And the pre-filter did not run again
    And no AI call or spend reservation was made for Wanjiru

  @happy @ac-5.17 @slice-A1 @r4
  Scenario: A pasted pre-filtered title is skipped for the Candidate who pasted it
    Given Kofi pastes a link to the Job Posting "Field Engineer" that is not yet stored
    When the posting is stored and evaluated for Kofi
    Then the posting is skipped for Kofi with the reason "not_software_role"
    And no candidate posting exists for Wanjiru for that posting

  @happy @ac-5.15 @ac-5.17 @slice-B @r4
  Scenario: Job Preferences never change the pre-filter result
    Given Kofi's tiers put every family in tier 1 and his saved title keyword is "engineer"
    When the new Job Posting "Sales Engineer" is stored
    Then the posting is skipped with the reason "not_software_role" for every Candidate
    And it is not skipped with the reason "keyword_mismatch" or "excluded_role_family" for anyone

  # ── Evaluation order (B, AC 5.15) ───────────────────────────

  @happy @ac-5.15 @slice-B @r4
  Scenario Outline: The first rule that skips decides the single stored reason
    Given Kofi's tiers set "mobile" to "excluded", his saved title keyword is "react" and his pay floor is "EUR 4,000.00 per month gross"
    When the shared Job Posting "<posting>" is evaluated for Kofi
    Then the stored skip reason is "<reason>"
    And no other skip reason is stored for Kofi for that posting

    Examples:
      | posting                                                                  | reason               |
      | "Support Engineer" skipped by the pre-filter                             | not_software_role    |
      | "Senior Kotlin Engineer" classified "mobile"                             | excluded_role_family |
      | "React Native Engineer" classified "mobile"                              | excluded_role_family |
      | "Senior Vue Engineer" classified "senior_frontend"                       | keyword_mismatch     |
      | "React Engineer" classified "senior_frontend", maximum EUR 2,500 a month | violated_rule        |

  @happy @ac-5.15 @slice-B @r4
  Scenario: Only Match reserves spend in the evaluation order
    Given Kofi's saved title keyword is "react"
    And three shared Job Postings: one pre-filtered, one in an excluded family and one whose title lacks "react"
    When the three postings are evaluated for Kofi
    Then no Match call is made for Kofi
    And no spend entry is reserved for Kofi

  # ── Excluded families (B, R4-3) ─────────────────────────────

  @happy @ac-4.16 @ac-5.14 @slice-B @r4
  Scenario: A posting in an excluded family is skipped with the reason excluded_role_family
    Given Kofi's tiers set "mobile" to "excluded"
    And the shared Job Posting "Senior iOS Engineer" at "Kuda" is classified "mobile"
    When the posting is evaluated for Kofi
    Then Kofi's status for the posting is "skipped"
    And the skip reason is "excluded_role_family"
    And the Excluded families tab row uses copy slot postings.list.skipExcludedFamily naming the family "mobile"

  @happy @ac-5.14 @slice-B @r4
  Scenario: The posting detail for an excluded-family skip uses its detail slot
    Given Kofi has the skipped posting "Senior iOS Engineer" with the reason "excluded_role_family"
    When Kofi opens that posting's detail
    Then the detail shows copy slot postingDetail.skipExcludedFamily naming the family "mobile"
    And it links to Kofi's Job Preferences

  @happy @ac-4.16 @ac-5.14 @slice-B @r4
  Scenario: An excluded-family posting costs no Match call and reserves no spend
    Given Kofi's tiers set "mobile" to "excluded"
    And the shared Job Posting "Android Engineer" at "Kuda" is classified "mobile" with its shared facts extracted
    When the posting is evaluated for Kofi
    Then no Match call is made for Kofi
    And no spend entry is reserved for Kofi
    And the shared fact extraction is not repeated

  @happy @ac-4.16 @ac-5.14 @slice-B @r4
  Scenario Outline: An excluded-family posting appears on the Excluded families tab only
    Given Kofi's tiers set "mobile" to "excluded"
    And Kofi has the skipped posting "Senior iOS Engineer" with the reason "excluded_role_family"
    When Kofi requests the Job Postings list with tab "<tab>" and families "<families>"
    Then "Senior iOS Engineer" is <listed>

    Examples:
      | tab             | families | listed     |
      | excluded_family | (none)   | listed     |
      | excluded_family | mobile   | listed     |
      | skipped         | (none)   | not listed |
      | skipped         | mobile   | not listed |
      | ranked          | (none)   | not listed |
      | ranked          | mobile   | not listed |
      | all             | (none)   | not listed |
      | all             | mobile   | not listed |

  @happy @ac-4.16 @ac-5.14 @slice-B @r4
  Scenario: totalCount on the All tab leaves out excluded-family postings
    Given Kofi has 10 ranked postings, 3 postings skipped as "violated_rule" and 4 skipped as "excluded_role_family"
    When Kofi requests the Job Postings list with tab "all"
    Then "totalCount" is 13
    And Kofi's "skipped" tab "totalCount" is 3
    And Kofi's "excluded_family" tab "totalCount" is 4

  @happy @ac-5.14 @slice-B @r4
  Scenario: An excluded-family posting is never queued or submitted
    Given Kofi's tiers set "devops_platform" to "excluded"
    And the eligible shared Job Posting "Site Reliability Engineer" is classified "devops_platform"
    When Kofi's evaluation and the next automatic submission run complete
    Then no Application exists for Kofi for that posting
    And the posting has no rank on Kofi's pages

  @happy @ac-5.14 @slice-B @r4
  Scenario: Excluding a family for one Candidate leaves it ranked for another
    Given Kofi's tiers set "mobile" to "excluded"
    And Wanjiru's tiers put "mobile" in tier 1
    When the shared Job Posting "Senior Flutter Engineer" classified "mobile" is evaluated for both
    Then Kofi's status is "skipped" with the reason "excluded_role_family"
    And Wanjiru's status is "ranked"
    And the posting's role family is "mobile" for both

  @happy @ac-5.14 @slice-B @r4 @r6 @ac-R6-10 @slice-B1
  Scenario: Un-excluding a family returns its skipped postings to evaluation at the next release
    Given Kofi has 3 postings skipped with the reason "excluded_role_family" for family "mobile"
    When Kofi saves preferences moving "mobile" from "excluded" to tier 2
    Then those 3 postings have status "waiting_to_be_checked" for Kofi in the same save
    And the next release evaluates them under the new preferences version

  @happy @ac-5.14 @slice-B @r6 @ac-R6-10 @slice-B1
  Scenario: Excluding a family skips its ranked postings in the same save
    Given "Senior Flutter Engineer" classified "mobile" is ranked for Kofi with rank 2
    When Kofi saves preferences setting "mobile" to "excluded"
    Then "Senior Flutter Engineer" is skipped for Kofi with the reason "excluded_role_family" in the same save
    And it is listed on Kofi's Excluded families tab and not on his Ranked or All tabs
    And the save makes no Match call and reserves no spend

  @sad @ac-4.23 @ac-5.14 @slice-B @slice-E @r4 @r6 @ac-R6-13 @slice-B1
  Scenario: Excluding a family drops its queued Applications before their next attempt
    Given Kofi has a queued Application for "Senior Android Engineer" classified "mobile"
    When Kofi saves preferences setting "mobile" to "excluded"
    And the queued Application reaches its next submission attempt
    Then the Application is dropped with the event "queued_posting_preferences_changed"
    And nothing is submitted for it

  @happy @ac-5.14 @slice-B @r4
  Scenario: An Operator who excludes nothing sees an unchanged All tab
    Given Ada's migrated tiers exclude no family
    When Ada requests the Job Postings list with tab "all"
    Then the result equals the A0 page snapshot for tab "all" with no filter

  @happy @ac-5.14 @slice-B @r4
  Scenario: An excluded-family posting gets no Eligibility result and no Match evidence
    Given Kofi's tiers set "people_management" to "excluded"
    And the shared Job Posting "Head of Engineering" is classified "people_management"
    When the posting is evaluated for Kofi
    Then no Eligibility result is recorded for Kofi for that posting
    And no Match evidence is recorded for Kofi for that posting

  @validation @ac-4.11 @ac-4.16 @slice-B @r4
  Scenario Outline: Tiers cover exactly the nine slice 8 family keys
    When Kofi saves role family tiers <tiers>
    Then the save is <result>

    Examples:
      | tiers                                                                    | result                                       |
      | with all nine keys, each set to tier 1, 2, 3 or excluded                 | accepted                                     |
      | missing the key "devops_platform"                                        | refused with a message naming role families  |
      | with the key "frontend" instead of "senior_frontend"                     | refused with a message naming role families  |
      | with an extra key "data_engineering"                                     | refused with a message naming role families  |
      | with "backend" set to "tier 4"                                           | refused with a message naming role families  |

  @boundary @ac-4.11 @ac-4.16 @slice-B @r4
  Scenario: Eight excluded families and one in a tier is accepted
    When Kofi sets every family to "excluded" except "backend", which he sets to tier 1
    Then the save is accepted
    And only "backend" postings can be ranked for Kofi

  @validation @ac-4.11 @slice-B @r4
  Scenario: Excluding all nine families is refused
    When Kofi sets all nine role families to "excluded"
    Then the save is refused with a message naming role families
    And Kofi's preferences version is unchanged

  @happy @ac-4.16 @slice-B @r4
  Scenario: The on-screen family filter stays unsaved
    Given Kofi's tiers put "backend" and "mobile" in tier 1
    When Kofi filters the Job Postings page to families "mobile" and reloads the dashboard in a new session
    Then the page opens with no family filter
    And Kofi's Job Preferences tiers are unchanged

  @empty-state @ac-4.16 @slice-B @r4
  Scenario: A Candidate whose only postings are in an excluded family sees empty Ranked, Skipped by rules and All tabs
    Given Kofi's 5 candidate postings are all skipped with the reason "excluded_role_family"
    When Kofi requests the Job Postings list with tab "all"
    Then "totalCount" is 0
    And Kofi's "ranked" and "skipped" tabs each have "totalCount" 0
    And Kofi's "excluded_family" tab "totalCount" is 5

  # ── Four tabs: Skipped by rules and Excluded families (B, D17) ─

  @happy @ac-5.23 @slice-B @r4
  Scenario: Job Postings shows four tabs in order
    Given slice B has shipped
    When Kofi opens the Job Postings page
    Then the tabs are, in order, copy slots postings.tabs.ranked, postings.tabs.skipped, postings.tabs.excludedFamily and postings.tabs.all
    And no tab label shows a count

  @happy @ac-5.23 @ac-5.14 @slice-B @r4
  Scenario Outline: Each skip reason and status is listed on exactly the tabs D17 assigns
    Given Kofi's tiers set "mobile" to "excluded"
    And Kofi has one candidate posting "Posting X" with status "<status>" and skip reason "<reason>"
    When Kofi requests the Job Postings list for each of the tabs "ranked", "skipped", "excluded_family" and "all"
    Then on the "skipped" tab "Posting X" is <skipped>
    And on the "excluded_family" tab "Posting X" is <excluded>
    And on the "all" tab "Posting X" is <all>
    And on the "ranked" tab "Posting X" is not listed

    Examples:
      | status   | reason                           | skipped    | excluded   | all        |
      | skipped  | not_software_role                | listed     | not listed | listed     |
      | skipped  | unsupported_application_system   | listed     | not listed | listed     |
      | excluded | violated_rule                    | listed     | not listed | listed     |
      | skipped  | uncovered_mandatory_prerequisite | listed     | not listed | listed     |
      | skipped  | weak_core_match                  | listed     | not listed | listed     |
      | skipped  | no_core_responsibilities         | listed     | not listed | listed     |
      | skipped  | keyword_mismatch                 | listed     | not listed | listed     |
      | skipped  | excluded_role_family             | not listed | listed     | not listed |

  @boundary @ac-5.23 @slice-B @r4
  Scenario: A skipped posting with no stored reason stays on Skipped by rules
    Given Kofi has a candidate posting "Legacy Skip" with status "skipped" and no skip reason
    When Kofi requests the Job Postings list with tab "skipped"
    Then "Legacy Skip" is listed
    And "Legacy Skip" is not listed on Kofi's "excluded_family" tab

  @happy @ac-5.23 @ac-5.16 @slice-B @r4
  Scenario Outline: Each tab has its own totalCount for the same filter
    Given Kofi has 10 ranked "backend" postings, 2 "backend" postings skipped as "weak_core_match", 3 "backend" postings with status "excluded" and reason "violated_rule", 1 "backend" posting skipped as "keyword_mismatch" and 4 "mobile" postings skipped as "excluded_role_family"
    When Kofi requests the Job Postings list with families "<families>" for tab "<tab>"
    Then "totalCount" is <total>

    Examples:
      | tab             | families       | total |
      | ranked          | (none)         | 10    |
      | skipped         | (none)         | 6     |
      | excluded_family | (none)         | 4     |
      | all             | (none)         | 16    |
      | skipped         | backend        | 6     |
      | excluded_family | backend        | 0     |
      | excluded_family | mobile         | 4     |
      | all             | backend,mobile | 16    |

  @happy @ac-5.23 @slice-B @r4
  Scenario: Every posting is counted on exactly one of All and Excluded families
    Given Kofi has 37 candidate postings across every status and skip reason, 5 of them skipped as "excluded_role_family"
    When Kofi requests the "all" and "excluded_family" tabs with no filter
    Then the "all" tab "totalCount" is 32
    And the "excluded_family" tab "totalCount" is 5
    And no posting ID is returned by both tabs
  # (D46, owner 2026-10-31; F-QA-B1-02) Slice 8 design: opening on a tab shows the count line unannounced; a tab or filter change announces it.
  @happy @ac-5.23 @slice-B @r4
  Scenario Outline: The count line on each tab uses the slice 8 count slot with that tab's totalCount
    Given Kofi's "<tab>" tab has 60 postings and no filter is on
    When Kofi opens the Job Postings page on the tab "<tab>"
    Then the count line uses copy slot postings.count.partial with loaded 25 and total 60, and the status region does not announce it
    When Kofi selects the tab "<other>" and then the tab "<tab>" again
    Then once "<tab>" settles the status region announces that count line with copy slot postings.announce.viewSettled
    Examples:
      | tab             | other  |
      | ranked          | all    |
      | skipped         | ranked |
      | excluded_family | ranked |
      | all             | ranked |

  @happy @ac-5.23 @slice-B @r4
  Scenario: The All tab hides excluded-family postings whatever the on-screen filter
    Given Kofi's tiers set "mobile" to "excluded"
    And Kofi has 4 "mobile" postings titled "Mobile Engineer" skipped as "excluded_role_family"
    And Kofi has 2 "backend" postings titled "Backend Engineer" skipped as "weak_core_match"
    When Kofi requests the Job Postings list with tab "all", families "mobile,backend" and keyword "engineer"
    Then "totalCount" is 2
    And no returned posting has the skip reason "excluded_role_family"

  @happy @ac-5.23 @slice-B @r4
  Scenario: The All tab names the Excluded families tab while a family is excluded
    Given Kofi's tiers set "mobile" to "excluded"
    When Kofi opens the Job Postings page on the tab "all" with families "backend"
    Then the line with copy slot postings.allExcludedHint shows under the count line
    And its link opens "/postings?tab=excluded_family&families=backend"

  @happy @ac-5.23 @slice-B @r4
  Scenario: The All tab shows no hint when no family is excluded
    Given Kofi's tiers exclude no family
    When Kofi opens the Job Postings page on the tab "all"
    Then no line with copy slot postings.allExcludedHint is shown

  @happy @ac-5.23 @slice-B @r4
  Scenario: An old link to the Skipped tab opens Skipped by rules with its filter kept
    Given Kofi's tiers set "mobile" to "excluded"
    And Kofi has 2 postings skipped as "weak_core_match" and 3 skipped as "excluded_role_family"
    When Kofi opens "/postings?tab=skipped&families=backend,mobile&keyword=engineer"
    Then the selected tab is copy slot postings.tabs.skipped
    And the URL is still "/postings?tab=skipped&families=backend,mobile&keyword=engineer"
    And the family filter has "backend" and "mobile" checked and the title search holds "engineer"
    And no posting skipped as "excluded_role_family" is listed

  @happy @ac-5.23 @slice-B @r4
  Scenario: A link to the Excluded families tab opens it
    When Kofi opens "/postings?tab=excluded_family"
    Then the selected tab is copy slot postings.tabs.excludedFamily

  @validation @ac-5.23 @slice-B @r4
  Scenario Outline: An unknown tab value in the page URL opens Ranked as built
    When Kofi opens "/postings?tab=<value>"
    Then the selected tab is copy slot postings.tabs.ranked
    And the URL has no "tab" parameter

    Examples:
      | value             |
      | excluded          |
      | excluded_families |
      | Skipped           |

  @validation @ac-5.23 @slice-B @r4
  Scenario Outline: The list API accepts exactly the four tab values
    When Kofi requests the Job Postings list with tab "<value>"
    Then the request is <result>

    Examples:
      | value           | result                         |
      | ranked          | accepted                       |
      | skipped         | accepted                       |
      | excluded_family | accepted                       |
      | all             | accepted                       |
      | excluded        | refused with 400 bad_request   |
      | EXCLUDED_FAMILY | refused with 400 bad_request   |

  @duplicate @ac-5.23 @ac-5.16 @slice-B @r4
  Scenario Outline: A cursor issued for one tab is refused on any other tab
    Given Kofi has 30 postings on each of the tabs "skipped", "excluded_family" and "all"
    And Kofi received a "nextCursor" for tab "<issued>" with no filter and limit 25
    When Kofi requests the Job Postings list with that cursor and tab "<presented>"
    Then the response is 400 bad_request
    And the response contains no postings, no count and no cursor

    Examples:
      | issued          | presented       |
      | skipped         | excluded_family |
      | excluded_family | skipped         |
      | excluded_family | all             |
      | all             | excluded_family |
      | ranked          | excluded_family |

  @happy @ac-5.23 @slice-B @r4
  Scenario: A cursor followed on its own tab reaches the end of Excluded families
    Given Kofi has 30 postings skipped as "excluded_role_family"
    When Kofi follows "nextCursor" on the tab "excluded_family" at limit 25 until it is null
    Then Kofi receives exactly those 30 postings once each, newest first
  # (D46, owner 2026-10-31; F-QA-B1-03) Slice 8 design F4-8c: a refused cursor fails like any Load more; "Try again" then restarts from page 1.
  @sad @ac-5.23 @slice-B @r4
  Scenario: The page restarts from page 1 when a cursor from another tab is refused
    Given Kofi has loaded 2 pages of the "skipped" tab and the page holds a "nextCursor" whose tab binding is "excluded_family"
    When Kofi selects "Load more"
    Then the button reads copy slot postings.loadMore.retry under the error line with copy slot postings.loadMore.error, and the status region announces copy slot postings.announce.loadFailed
    When Kofi selects that button
    Then the list reloads page 1 of the "skipped" tab and the status region announces copy slot postings.announce.restarted

  @happy @ac-5.23 @slice-B @r4
  Scenario: A Skipped cursor issued before slice B still pages after it and leaves out excluded families
    Given Kofi received a "nextCursor" for tab "skipped" before slice B deployed
    And after slice B some of Kofi's postings older than that cursor are skipped as "excluded_role_family"
    When Kofi requests the Job Postings list with that cursor and tab "skipped"
    Then the response contains the next page of Kofi's Skipped by rules postings
    And no returned posting has the skip reason "excluded_role_family"

  @empty-state @ac-5.23 @slice-B @r4
  Scenario: Excluded families with no family excluded says how to exclude one
    Given Kofi's tiers exclude no family
    When Kofi opens the Job Postings page on the tab "excluded_family"
    Then the empty state uses copy slots postings.excludedEmpty.none.title and postings.excludedEmpty.none.text
    And it has the link postingDetail.changePrefs to "/settings#preferences"

  @empty-state @ac-5.23 @slice-B @r4
  Scenario: Excluded families with a family excluded but no posting in it shows no action
    Given Kofi's tiers set "people_management" to "excluded"
    And no posting is skipped for Kofi as "excluded_role_family"
    And Kofi has other postings on the "all" tab
    When Kofi opens the Job Postings page on the tab "excluded_family"
    Then the empty state uses copy slots postings.excludedEmpty.some.title and postings.excludedEmpty.some.text
    And the empty state has no action

  @empty-state @ac-5.23 @slice-B @r4
  Scenario: Skipped by rules with nothing skipped shows its own empty state
    Given Kofi has 4 ranked postings and nothing skipped or excluded
    When Kofi opens the Job Postings page on the tab "skipped"
    Then the empty state uses copy slots postings.skippedEmpty.title and postings.skippedEmpty.text
    And the empty state has no action

  @empty-state @ac-5.23 @slice-B @r4
  Scenario: The Ranked empty state names both skip tabs
    Given Kofi has postings but none is ranked
    When Kofi opens the Job Postings page on the tab "ranked"
    Then the empty state uses copy slots postings.rankedEmpty.title and postings.rankedEmpty.text

  @empty-state @ac-5.23 @slice-B @r4
  Scenario: Filtering Excluded families to a family that isn't excluded gives the filter empty state
    Given Kofi's tiers set "mobile" to "excluded" and Kofi has 3 postings skipped as "excluded_role_family"
    When Kofi opens the Job Postings page on the tab "excluded_family" with families "backend"
    Then the filter empty state uses copy slots postings.filterEmpty.title and postings.filterEmpty.text

  @happy @ac-1.13 @ac-5.23 @slice-B @r4
  Scenario: The Operator's Skipped by rules tab equals the A0 Skipped snapshot and Excluded families is empty
    Given Ada's migrated tiers exclude no family
    When Ada requests the "skipped" and "excluded_family" tabs for every filter of the A0 fixed set
    Then every "skipped" result equals the A0 page snapshot for tab "skipped" and that filter
    And every "excluded_family" result has "totalCount" 0 and no postings
    And Ada's Excluded families tab shows the empty state with copy slot postings.excludedEmpty.none.text

  @permission @ac-5.23 @ac-6.2 @slice-B @r4
  Scenario: One Candidate's Excluded families tab never lists another Candidate's postings
    Given Wanjiru has 6 postings skipped as "excluded_role_family" and Kofi has 1
    When Kofi requests the Job Postings list with tab "excluded_family"
    Then "totalCount" is 1
    And every returned posting is one of Kofi's candidate postings

  @concurrent @ac-5.23 @ac-5.14 @slice-B @r4
  Scenario: Excluding a family while paging Skipped by rules invalidates the open cursor
    Given Kofi has loaded page 1 of the "skipped" tab under preferences version 3
    When Kofi saves preferences version 4 setting "mobile" to "excluded" in another tab
    And Kofi requests the next page with the page 1 cursor and tab "skipped"
    Then the response is 400 bad_request
    And a request for page 1 of the "excluded_family" tab without a cursor succeeds

  # ── Family label "Frontend" (B, D16) ────────────────────────

  @happy @ac-4.11 @slice-B @r4
  Scenario Outline: The senior_frontend family is labelled "Frontend" everywhere a family label shows
    Given Kofi has a ranked posting "Senior React Engineer" classified "senior_frontend"
    When Kofi views <place>
    Then the family label is copy slot postings.family.senior_frontend, "Frontend"
    And the label "Senior frontend" is not shown

    Examples:
      | place                                                         |
      | the role family panel on the Job Postings page                |
      | the posting's row on the Ranked tab                           |
      | the posting's detail page                                     |
      | the role family tiers in Settings Job Preferences             |
      | the role family tiers in onboarding step 3                    |

  @happy @ac-4.11 @slice-B @r4
  Scenario: The label change keeps the key senior_frontend in URLs, the API and stored data
    Given Kofi has a ranked posting classified "senior_frontend"
    When Kofi checks "Frontend" in the role family panel
    Then the URL holds "families=senior_frontend"
    And the API request sends "families=senior_frontend"
    And the posting's stored role family is "senior_frontend"
    And Kofi's saved tiers use the key "senior_frontend"

  @validation @ac-4.11 @slice-B @r4
  Scenario: The family key "frontend" stays invalid after the label change
    When Kofi requests the Job Postings list with families "frontend"
    Then the response is 400 bad_request

  @happy @ac-1.13 @ac-4.11 @slice-B @r4
  Scenario: The label change leaves every A0 snapshot equal for the Operator
    Given the A0 snapshots recorded against "main" before migration
    When the A0 comparison runs after slice B
    Then every A0 posting and page snapshot is equal

  # ── Saved title keyword as a skip rule (B, D15) ─────────────

  @happy @ac-4.13 @slice-B @r4
  Scenario: A posting whose title lacks the saved keyword is skipped as keyword_mismatch
    Given Kofi's saved title keyword is "react"
    And the shared Job Posting "Senior Vue Engineer" at "Paystack" is classified "senior_frontend"
    When the posting is evaluated for Kofi
    Then Kofi's status for the posting is "skipped"
    And the skip reason is "keyword_mismatch"
    And the Skipped by rules tab row uses copy slot postings.list.skipKeyword

  @happy @ac-4.14 @slice-B @r4
  Scenario: The posting detail for a keyword mismatch names the saved keyword
    Given Kofi's saved title keyword is "react"
    And Kofi has the skipped posting "Senior Vue Engineer" with the reason "keyword_mismatch"
    When Kofi opens that posting's detail
    Then the detail shows copy slot postingDetail.skipKeyword with the keyword "react"
    And it links to Kofi's Job Preferences

  @happy @ac-4.13 @slice-B @r4
  Scenario: A keyword-mismatch posting costs no Match call and is never queued
    Given Kofi's saved title keyword is "react"
    And the eligible shared Job Posting "Senior Angular Engineer" has its shared facts extracted
    When Kofi's evaluation and the next automatic submission run complete
    Then no Match call is made for Kofi for that posting
    And no spend entry is reserved for Kofi for that posting
    And no Application exists for Kofi for that posting

  @happy @ac-4.14 @slice-B @r4
  Scenario Outline: A keyword-mismatch posting appears on the Skipped by rules and All tabs only
    Given Kofi's saved title keyword is "react"
    And Kofi has the skipped posting "Senior Vue Engineer" with the reason "keyword_mismatch"
    When Kofi requests the Job Postings list with tab "<tab>"
    Then "Senior Vue Engineer" is <listed>

    Examples:
      | tab             | listed     |
      | skipped         | listed     |
      | all             | listed     |
      | ranked          | not listed |
      | excluded_family | not listed |

  @happy @ac-4.12 @ac-4.13 @slice-B @r4
  Scenario Outline: The saved keyword matches the folded title case- and accent-insensitively as a substring
    Given Kofi's saved title keyword is "<keyword>"
    When the shared Job Posting titled "<title>" is evaluated for Kofi
    Then the keyword rule result is "<result>"

    Examples:
      | keyword  | title                              | result           |
      | react    | Senior React Engineer              | pass             |
      | REACT    | Senior React Engineer              | pass             |
      | Réact    | Senior React Engineer              | pass             |
      | react    | React Native Developer             | pass             |
      | act      | Senior React Engineer              | pass             |
      | backend  | Back-end Engineer                  | keyword_mismatch |
      | react    | Senior Frontend Engineer           | keyword_mismatch |

  @happy @ac-4.12 @slice-B @r4
  Scenario: The saved keyword is tested against the title only
    Given Kofi's saved title keyword is "react"
    And the shared Job Posting titled "Senior Frontend Engineer" has the company "React Labs" and a description that mentions React 12 times
    When the posting is evaluated for Kofi
    Then the skip reason is "keyword_mismatch"

  @happy @ac-4.12 @slice-B @r4
  Scenario: The keyword rule reads the stored folded title and never refolds the title
    Given the shared Job Posting "Senior Réact Engineer" has the stored folded title "senior react engineer"
    And Kofi's saved title keyword is "react"
    When the posting is evaluated for Kofi
    Then the keyword rule result is "pass"
    And the title fold function is not called during the evaluation

  @happy @ac-4.12 @slice-B @r4
  Scenario Outline: The characters %, _ and \ in a saved keyword match only themselves
    Given Kofi's saved title keyword is "<keyword>"
    When the shared Job Posting titled "<title>" is evaluated for Kofi
    Then the keyword rule result is "<result>"

    Examples:
      | keyword | title                         | result           |
      | %       | Senior Engineer               | keyword_mismatch |
      | _       | Senior Engineer               | keyword_mismatch |
      | \       | Senior Engineer               | keyword_mismatch |
      | C++_    | C++_Platform Engineer         | pass             |
      | 100%    | Engineer, 100% remote         | pass             |

  @sad @ac-4.13 @slice-B @r4
  Scenario: An untitled posting is a mismatch when a keyword is set
    Given Kofi's saved title keyword is "engineer"
    When a shared Job Posting with no title is evaluated for Kofi
    Then the skip reason is "keyword_mismatch"

  @happy @ac-4.12 @slice-B @r4
  Scenario: With no saved keyword an untitled posting goes on to Eligibility
    Given Kofi has no saved title keyword
    When a shared Job Posting with no title is evaluated for Kofi
    Then the keyword rule result is "not applicable"
    And the posting's Eligibility rules run for Kofi

  @happy @ac-4.12 @slice-B @r4
  Scenario Outline: A keyword that folds to nothing is stored as no keyword and applies no rule (CR8-01, CR8c-01)
    Given Kofi saves the title keyword <keyword>
    When the shared Job Posting titled "Senior Vue Engineer" is evaluated for Kofi
    Then the keyword rule result is "not applicable"
    And Kofi's stored title keyword is null

    Examples:
      | keyword                                             |
      | "\u200B" (one zero-width space)                     |
      | "\u200B\u200C\u200D" (three zero-width characters)  |
      | "\uFEFF" (a byte-order mark)                        |
      | "\u0301" (one combining acute accent)               |
      | "  \u200B  " (a zero-width space between spaces)    |
      | "\u2060\u00AD" (a word joiner and a soft hyphen)    |

  @happy @ac-4.12 @slice-B @r4
  Scenario: A zero-width-only keyword skips no untitled posting
    Given Kofi saves the title keyword "\u200B"
    When a shared Job Posting with no title is evaluated for Kofi
    Then the posting is not skipped with the reason "keyword_mismatch"

  @happy @ac-4.12 @slice-B @r4
  Scenario: Saving a zero-width-only keyword shows the no-rule information line
    When Kofi enters a title keyword made only of a zero-width space in Job Preferences and saves
    Then the save is accepted
    And the keyword field shows the zero-width-only information copy slot
    And Kofi's Job Preferences show no title keyword

  @happy @ac-4.12 @slice-B @r4
  Scenario Outline: A zero-width-only on-screen keyword behaves as no keyword
    Given Kofi has 7 postings on the All tab, 2 of them untitled
    When Kofi requests the Job Postings list with tab "all" and keyword <keyword>
    Then "totalCount" is 7
    And the 2 untitled postings are listed

    Examples:
      | keyword                         |
      | "\u200B"                        |
      | "\u0301"                        |
      | "\u200B\u200D"                  |

  @happy @ac-4.12 @slice-B @r4
  Scenario: A zero-width-only on-screen keyword gives the same cursor binding as no keyword
    Given Kofi received a "nextCursor" for tab "all" with no keyword
    When Kofi requests the Job Postings list with that cursor, tab "all" and keyword "\u200B"
    Then the response contains Kofi's next page

  @happy @ac-4.12 @ac-4.15 @slice-B @r4 @r6 @ac-R6-10 @slice-B1
  Scenario: A blank saved keyword means no keyword
    Given Kofi's saved title keyword is "react" and 2 postings are skipped for him as "keyword_mismatch"
    When Kofi clears the title keyword in Job Preferences and saves
    Then Kofi's stored title keyword is null
    And those 2 postings are "waiting_to_be_checked" for Kofi in the same save

  @validation @ac-4.12 @slice-B @r4
  Scenario Outline: The saved keyword is trimmed and must be 1 to 100 characters after trimming
    When Kofi saves the title keyword <keyword>
    Then the save is <result>

    Examples:
      | keyword                                     | result                                               |
      | "  react  "                                 | accepted and displayed as "react"                    |
      | "a"                                         | accepted                                             |
      | "a×100"                                     | accepted                                             |
      | "a×100" with 10 spaces on each side         | accepted and displayed as "a×100"                    |
      | "a×101"                                     | refused with the keyword length error slot           |
      | "react\u0007" (a bell control character)    | refused with the keyword control-character error slot |
      | "react\u0000" (a null character)            | refused with the keyword control-character error slot |

  @happy @ac-4.12 @slice-B @r4
  Scenario: The saved keyword keeps its display form beside the folded form
    When Kofi saves the title keyword "Réact Native"
    Then Kofi's Job Preferences form shows "Réact Native"
    And the keyword rule compares the folded form "react native"

  @boundary @ac-4.12 @slice-B @r4
  Scenario: A keyword of letters plus zero-width characters is kept and matched by its letters
    Given Kofi saves the title keyword "re\u200Bact"
    When the shared Job Posting titled "Senior React Engineer" is evaluated for Kofi
    Then the keyword rule result is "pass"

  @sad @ac-4.13 @ac-5.15 @slice-B @r4
  Scenario: A posting in an excluded family that also misses the keyword is stored as excluded_role_family only
    Given Kofi's tiers set "mobile" to "excluded" and his saved title keyword is "react"
    When the shared Job Posting "Senior Kotlin Engineer" classified "mobile" is evaluated for Kofi
    Then the skip reason is "excluded_role_family"
    And the posting is not listed on Kofi's All tab

  @happy @ac-4.15 @slice-B @r4 @r6 @ac-R6-10 @slice-B1
  Scenario: Changing the saved keyword returns keyword-mismatch postings that now match to evaluation at the next release
    Given Kofi's saved title keyword is "react" and 4 postings titled "... Engineer" are skipped for him as "keyword_mismatch"
    When Kofi saves the title keyword "engineer"
    Then those 4 postings have status "waiting_to_be_checked" for Kofi in the same save
    And the next release evaluates them under the new preferences version

  @happy @ac-4.15 @slice-B @r6 @ac-R6-10 @slice-B1
  Scenario: Setting or changing the saved keyword skips ranked postings that miss it in the same save
    Given Kofi's saved title keyword is "engineer"
    And "Senior React Engineer" and "React Developer" are ranked for Kofi
    When Kofi saves the title keyword "react engineer"
    Then "React Developer" is skipped for Kofi as "keyword_mismatch" in the same save
    And "Senior React Engineer" is still ranked
    And the save makes no Match call and reserves no spend

  @sad @ac-4.15 @ac-4.23 @slice-B @slice-E @r4 @r6 @ac-R6-13 @slice-B1
  Scenario: A queued Application whose title no longer matches the new keyword is dropped before its next attempt
    Given Kofi has a queued Application for "Senior Vue Engineer" and no saved keyword
    When Kofi saves the title keyword "react"
    And the queued Application reaches its next submission attempt
    Then the Application is dropped with the event "queued_posting_preferences_changed"
    And nothing is submitted for it

  @happy @ac-4.15 @slice-B @slice-E @r4
  Scenario: A submitted Application is not changed by a new keyword
    Given Kofi's Application for "Senior Vue Engineer" was submitted as a Confirmed Submission
    When Kofi saves the title keyword "react"
    Then the Application keeps its submission state and the preferences version it was evaluated with

  @happy @ac-4.14 @slice-B @r4
  Scenario: The saved keyword is not the default on-screen filter
    Given Kofi's saved title keyword is "react"
    When Kofi opens the Job Postings page
    Then the on-screen title filter is empty
    And the page shows no saved-filter indicator
    And postings skipped as "keyword_mismatch" are listed on the All tab with their reason

  @happy @ac-4.14 @slice-B @r4
  Scenario: The list response carries no saved-keyword field
    Given Kofi's saved title keyword is "react"
    When Kofi requests the Job Postings list with tab "all" and no keyword
    Then the response has the slice 8 fields only
    And the list applies no on-screen keyword

  @happy @ac-4.13 @slice-B @r4 @r6 @slice-B1
  Scenario: The saved keyword changes no rank among matching postings
    Given Kofi has ranked postings "React Engineer A" and "React Engineer B" with ranks 1 and 2 and no saved keyword
    When Kofi saves the title keyword "react"
    Then "React Engineer A" and "React Engineer B" keep ranks 1 and 2

  @happy @ac-1.7 @ac-4.12 @slice-B @r4
  Scenario: The migrated Operator has no saved keyword and no excluded family
    When Ada's migrated Job Preferences are read
    Then Ada has no saved title keyword
    And no family is set to "excluded"
    And no posting is skipped for Ada with the reason "keyword_mismatch" or "excluded_role_family"

  @permission @ac-4.13 @ac-6.2 @slice-B @r4
  Scenario: One Candidate's saved keyword never skips another Candidate's postings
    Given Kofi's saved title keyword is "react" and Wanjiru has no saved keyword
    When the shared Job Posting "Senior Vue Engineer" is evaluated for both
    Then the posting is skipped as "keyword_mismatch" for Kofi only
    And Wanjiru's status for the posting is not "skipped"

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-4.15 @ac-4.23 @slice-B @r4 @r6 @ac-R6-4 @slice-B1
  Scenario: A keyword saved during an evaluation run applies before the run records its verdicts
    Given Kofi's evaluation run started under preferences version 6 with no saved keyword
    When Kofi saves preferences version 7 with the title keyword "react" while the run is evaluating
    Then every Eligibility result in that run records the values read at its start
    And no posting the run records for Kofi is ranked with a title that lacks "react"
    And each recorded verdict is stamped with preferences version 7

  @concurrent @ac-5.16 @slice-A1 @r4
  Scenario: Two Candidates paging at the same time each reach only their own postings
    Given Kofi has 60 and Wanjiru has 90 postings on the All tab
    When Kofi and Wanjiru page through their All tabs at limit 25 at the same time
    Then Kofi receives exactly his 60 postings once each
    And Wanjiru receives exactly her 90 postings once each

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   see SUMMARY.md (all tagged @r4; 0 @manual; :273 automated per D33)
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate (cursor reuse across Candidates), empty-state, concurrent
# Gaps:              Copy is referenced by slot key; exact strings are in copy-deck.r4.md.
# ─────────────────────────────────────────────────────────────────────
