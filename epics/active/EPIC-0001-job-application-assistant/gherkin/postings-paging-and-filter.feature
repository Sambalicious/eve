# Source: prd-slice-08-postings-paging-filter.md (slice 8 addendum to prd.r4.md,
#     sha256 b0b6918da857fc7c8b8e25ab268a136eebe4f4cfe77769fad59694f919da85df).
#     User stories 1, 2, 3, 5. Acceptance criteria 8P.1 to 8P.13, 8F.1 to 8F.9, 8K.1 to 8K.3.
#     Decisions D8-1 to D8-7.
# Slice 8 files: this file (the Job Postings list read), postings-page-filter.feature (8W, the web page),
#     role-family-classification.feature (8R, 8M), pre-filter-titles.feature (8S).
# Names: "limit", "cursor", "families", "keyword", "nextCursor" and "totalCount" are the PRD's proposed
#     names. Backend owns the contract and may rename them; the scenarios then follow the contract names.
#     "tab" and "waitingToBeCheckedCount" are existing names.
# Notation: a table cell "a×100" means the character "a" repeated 100 times. "(none)" means the parameter
#     is not sent at all. A cell with "" means the parameter is sent with an empty value.
# "the response is 400 bad_request" means the existing error envelope with code "bad_request" and no postings.
# Posting fixtures name each posting by a short label (for example "R03"). Ranked fixtures list postings in
#     their Role Preference order, so "R03" is rank 3 unless the scenario says otherwise.
# Every scenario is independent: it states its own session and data.
# Interpretation (QUESTION[backend-engineer] in the handoff): a cursor is bound to the normalised filter,
#     so the same family set in another order or with a repeat, and the same keyword with extra leading or
#     trailing whitespace, are the same filter (8F.2 "counts once", 8F.4 "trims"). Keyword case is not
#     asserted for cursor binding.

@slice-8
Feature: Job Postings list paging and the Posting filter
  As the Candidate
  I want every Job Posting reachable page by page, and each tab narrowed by role family and title keyword
  So that no high-ranked posting is hidden and I can review only the roles I care about right now

  # ── Happy path: paging ──────────────────────────────────────

  @happy @ac-8P.1 @ac-8P.2 @ac-8P.3
  Scenario: A first page without a limit returns 25 postings, a next cursor and the exact total
    Given the Candidate has an authenticated dashboard session
    And 60 Job Postings exist with any status
    When the Job Postings list is requested with tab "all" and no limit
    Then the response contains 25 postings
    And "nextCursor" is an opaque string
    And "totalCount" is 60

  @happy @ac-8P.2
  Scenario: Following nextCursor returns each next page until the last page has a null cursor
    Given the Candidate has an authenticated dashboard session
    And 60 Job Postings exist with any status
    When the Job Postings list is requested with tab "all" and limit 25
    And the list is requested again with the returned "nextCursor" until "nextCursor" is null
    Then 3 pages are returned with 25, 25 and 10 postings
    And the third page has "nextCursor" null

  @happy @ac-8P.2 @empty-state
  Scenario: A tab whose postings fit on one page has a null cursor on the first request
    Given the Candidate has an authenticated dashboard session
    And 7 ranked Job Postings exist
    When the Job Postings list is requested with tab "ranked" and limit 25
    Then the response contains 7 postings
    And "nextCursor" is null
    And "totalCount" is 7

  @happy @boundary @ac-8P.2
  Scenario: A tab with exactly one full page has a null cursor on that page
    Given the Candidate has an authenticated dashboard session
    And 25 ranked Job Postings exist
    When the Job Postings list is requested with tab "ranked" and limit 25
    Then the response contains 25 postings
    And "nextCursor" is null

  @happy @ac-8P.3
  Scenario: totalCount is the same on every page while the data does not change
    Given the Candidate has an authenticated dashboard session
    And 60 Job Postings exist with any status
    And no posting is added or changes between requests
    When the list for tab "all" with limit 25 is followed to the last page
    Then "totalCount" is 60 on page 1, page 2 and page 3

  @happy @boundary @ac-8P.3
  Scenario: totalCount is exact and not capped
    Given the Candidate has an authenticated dashboard session
    And 1,204 Job Postings exist with any status
    When the Job Postings list is requested with tab "all" and limit 25
    Then "totalCount" is 1204

  @happy @ac-8P.3 @ac-8F.8
  Scenario: totalCount counts only postings that match the tab and the Posting filter
    Given the Candidate has an authenticated dashboard session
    And these Job Postings exist:
      | label | title                     | status  | role family     |
      | P1    | Senior Backend Engineer   | ranked  | backend         |
      | P2    | Backend Engineer          | skipped | backend         |
      | P3    | iOS Engineer              | ranked  | mobile          |
      | P4    | Senior Frontend Engineer  | ranked  | senior_frontend |
    When the Job Postings list is requested with tab "ranked" and families "backend,mobile"
    Then "totalCount" is 2
    And the response contains "P1" and "P3" only

  # ── Happy path: the 500-row cap is gone ─────────────────────

  @happy @boundary @ac-8P.4
  Scenario: With 600 postings, the oldest highest-ranked posting is first on the Ranked tab
    Given the Candidate has an authenticated dashboard session
    And 600 Job Postings exist, discovered one minute apart
    And the oldest of them, "Frontend Tech Lead at Globex", is the highest ranked
    When the Job Postings list is requested with tab "ranked" and limit 25
    Then the first posting is "Frontend Tech Lead at Globex"
    And its rank is 1

  @happy @boundary @ac-8P.4 @ac-8P.6
  Scenario: Following nextCursor on the All tab reaches all 600 postings exactly once
    Given the Candidate has an authenticated dashboard session
    And 600 Job Postings exist, discovered one minute apart
    When the list for tab "all" with limit 100 is followed to the last page
    Then 6 pages are returned
    And the pages together contain 600 postings
    And each of the 600 stored postings appears exactly once

  @happy @boundary @ac-8P.4 @ac-8K.1
  Scenario: Following nextCursor on the Ranked tab reaches all 600 ranked postings with ranks 1 to 600
    Given the Candidate has an authenticated dashboard session
    And 600 ranked Job Postings exist
    When the list for tab "ranked" with limit 25 is followed to the last page
    Then the pages together contain 600 postings, each exactly once
    And their ranks read 1 to 600 in order with no gap

  # ── Happy path: order ───────────────────────────────────────

  @happy @ac-8P.5
  Scenario: The Ranked tab uses the Role Preference order across pages
    Given the Candidate has an authenticated dashboard session
    And these ranked Job Postings exist:
      | label | role family         | Match coverage | origin         | discovered at        | id                                   |
      | A     | fullstack           | 100%           | employer_board | 2026-10-01T08:00:00Z | 00000000-0000-4000-8000-00000000000a |
      | B     | senior_frontend     | 80%            | remote_board   | 2026-10-02T08:00:00Z | 00000000-0000-4000-8000-00000000000b |
      | C     | technical_lead      | 80%            | employer_board | 2026-10-03T08:00:00Z | 00000000-0000-4000-8000-00000000000c |
      | D     | senior_frontend     | 90%            | remote_board   | 2026-10-04T08:00:00Z | 00000000-0000-4000-8000-00000000000d |
      | E     | technical_lead      | 80%            | employer_board | 2026-10-01T08:00:00Z | 00000000-0000-4000-8000-00000000000e |
      | F     | backend             | 100%           | employer_board | 2026-10-01T08:00:00Z | 00000000-0000-4000-8000-00000000000f |
      | G     | technical_lead      | 80%            | employer_board | 2026-10-01T08:00:00Z | 00000000-0000-4000-8000-000000000001 |
    When the list for tab "ranked" with limit 2 is followed to the last page
    Then the postings across pages are in the order "D, G, E, C, B, A, F"
    And their ranks are 1, 2, 3, 4, 5, 6, 7

  @happy @ac-8P.5
  Scenario Outline: The Skipped and All tabs list newest first, then id ascending
    Given the Candidate has an authenticated dashboard session
    And these Job Postings exist:
      | label | status   | discovered at        | id                                   |
      | S1    | skipped  | 2026-10-20T08:00:00Z | 00000000-0000-4000-8000-000000000002 |
      | S2    | excluded | 2026-10-21T08:00:00Z | 00000000-0000-4000-8000-000000000005 |
      | S3    | skipped  | 2026-10-21T08:00:00Z | 00000000-0000-4000-8000-000000000003 |
      | S4    | skipped  | 2026-10-19T08:00:00Z | 00000000-0000-4000-8000-000000000004 |
      | R1    | ranked   | 2026-10-22T08:00:00Z | 00000000-0000-4000-8000-000000000001 |
    When the list for tab "<tab>" with limit 1 is followed to the last page
    Then the postings across pages are in the order "<order>"

    Examples:
      | tab     | order               |
      | skipped | S3, S2, S1, S4      |
      | all     | R1, S3, S2, S1, S4  |

  @happy @ac-8P.5 @ac-8P.6
  Scenario Outline: The order across pages equals the order of one unpaged list
    Given the Candidate has an authenticated dashboard session
    And 230 Job Postings exist across every status and every role family
    When the list for tab "<tab>" with limit <limit> is followed to the last page
    Then the concatenated pages equal the single list for tab "<tab>" requested with limit 100 and followed to the end
    And they equal the order the tab rule gives for all matching stored postings

    Examples:
      | tab     | limit |
      | ranked  | 1     |
      | ranked  | 7     |
      | ranked  | 100   |
      | skipped | 1     |
      | skipped | 25    |
      | all     | 1     |
      | all     | 26    |
      | all     | 100   |

  # ── Stable data: no duplicate, no gap ───────────────────────

  @happy @boundary @ac-8P.6
  Scenario Outline: Stable data pages to the end with no duplicate and no gap for every limit
    Given the Candidate has an authenticated dashboard session
    And 230 Job Postings exist across every status and every role family, including untitled postings
    And no posting is added, changes status or changes sort key between requests
    When the list for tab "<tab>" with families "<families>" and keyword "<keyword>" is followed to the end once for every limit from 1 to 100
    Then for every limit each matching posting appears exactly once
    And for every limit the number of postings returned equals that request's "totalCount"

    Examples:
      | tab     | families                 | keyword |
      | ranked  | (none)                   | (none)  |
      | skipped | (none)                   | (none)  |
      | all     | (none)                   | (none)  |
      | ranked  | technical_lead,fullstack | react   |
      | all     | backend,mobile           | (none)  |
      | skipped | (none)                   | engineer |
      | all     | devops_platform          | cloud   |

  # ── Changing data between pages (keyset, D8-3) ──────────────

  @sad @ac-8P.7
  Scenario: On the All tab a posting discovered after the first page never appears in later pages
    Given the Candidate has an authenticated dashboard session
    And 60 Job Postings exist with any status
    And the list for tab "all" with limit 25 returned page 1
    When a new Job Posting "Staff Frontend Engineer at Initech" is discovered
    And the list is requested with page 1's "nextCursor" until "nextCursor" is null
    Then "Staff Frontend Engineer at Initech" is on none of the later pages
    And the 3 pages together contain each of the 60 earlier postings exactly once
    And "totalCount" on page 2 is 61

  @sad @ac-8P.7
  Scenario: A posting discovered after the first page appears when the list is reloaded
    Given the Candidate has an authenticated dashboard session
    And 60 Job Postings exist with any status
    And the list for tab "all" with limit 25 returned page 1
    And a new Job Posting "Staff Frontend Engineer at Initech" was discovered after page 1 was served
    When the Job Postings list is requested again with tab "all", limit 25 and no cursor
    Then "Staff Frontend Engineer at Initech" is the first posting

  @sad @ac-8P.7
  Scenario: On the Skipped tab a posting skipped after the first page loaded never appears in later pages
    Given the Candidate has an authenticated dashboard session
    And 40 skipped Job Postings exist
    And the list for tab "skipped" with limit 25 returned page 1
    When a newly discovered Job Posting "Sales Engineer at Acme" is skipped as "not_software_role"
    And the list is requested with page 1's "nextCursor"
    Then page 2 contains the 15 older skipped postings, each once
    And "Sales Engineer at Acme" is not on page 2

  @sad @ac-8P.7
  Scenario: A posting whose status changes but whose sort key does not appears once and is not skipped
    Given the Candidate has an authenticated dashboard session
    And 30 Job Postings exist, the 27th newest of them "Frontend Engineer at Umbrella" with status "checking"
    And the list for tab "all" with limit 25 returned page 1
    When "Frontend Engineer at Umbrella" finishes evaluation with status "ranked"
    And the list is requested with page 1's "nextCursor"
    Then page 2 contains "Frontend Engineer at Umbrella" once, as the 2nd posting
    And page 2 contains 5 postings

  @sad @ac-8P.7
  Scenario: A newly ranked posting that sorts after the cursor appears in a later page in its place
    Given the Candidate has an authenticated dashboard session
    And 30 ranked Job Postings "R01" to "R30" exist
    And the list for tab "ranked" with limit 25 returned "R01" to "R25"
    When a Job Posting "N" finishes evaluation as ranked and sorts between "R27" and "R28"
    And the list is requested with page 1's "nextCursor"
    Then page 2 lists "R26, R27, N, R28, R29, R30"
    And "N" has rank 28

  @sad @ac-8P.7 @ac-8F.1
  Scenario: A posting that stops matching the tab is not returned by later pages
    Given the Candidate has an authenticated dashboard session
    And 30 ranked Job Postings "R01" to "R30" exist
    And the list for tab "ranked" with limit 25 returned "R01" to "R25"
    When "R28" closes before a slot opens and moves to Skipped and excluded
    And the list is requested with page 1's "nextCursor"
    Then page 2 lists "R26, R27, R29, R30"

  @sad @ac-8P.7 @ac-8F.1
  Scenario: A posting that starts matching the filter before the cursor does not appear in later pages
    Given the Candidate has an authenticated dashboard session
    And 30 ranked "backend" Job Postings "B01" to "B30" exist
    And the list for tab "ranked" with families "backend" and limit 25 returned "B01" to "B25"
    When a Job Posting "N" finishes evaluation as a ranked "backend" posting that sorts between "B02" and "B03"
    And the list is requested with page 1's "nextCursor" and families "backend"
    Then page 2 lists "B26, B27, B28, B29, B30"
    And no posting on page 2 was on page 1

  # ── Rank numbers on later pages (8P.8) ──────────────────────

  @sad @ac-8P.8
  Scenario: A ranked posting arriving before the cursor shifts later rank numbers up by one
    Given the Candidate has an authenticated dashboard session
    And 30 ranked Job Postings "R01" to "R30" exist
    And the list for tab "ranked" with limit 25 returned "R01" to "R25" with ranks 1 to 25
    When a Job Posting "N" finishes evaluation as ranked and sorts between "R02" and "R03"
    And the list is requested with page 1's "nextCursor"
    Then page 2 lists "R26, R27, R28, R29, R30" with ranks 27, 28, 29, 30, 31
    And no posting on page 2 was on page 1
    And "N" is on neither page

  @sad @ac-8P.8
  Scenario: A ranked posting leaving the tab before the cursor shifts later rank numbers down by one
    Given the Candidate has an authenticated dashboard session
    And 30 ranked Job Postings "R01" to "R30" exist
    And the list for tab "ranked" with limit 25 returned "R01" to "R25" with ranks 1 to 25
    When "R02" closes before a slot opens and moves to Skipped and excluded
    And the list is requested with page 1's "nextCursor"
    Then page 2 lists "R26, R27, R28, R29, R30" with ranks 25, 26, 27, 28, 29
    And no posting on page 2 was on page 1

  # ── Cursor binding (8P.9) ───────────────────────────────────

  @validation @ac-8P.9
  Scenario Outline: A cursor used with a different tab or Posting filter is refused
    Given the Candidate has an authenticated dashboard session
    And 30 ranked and 30 skipped Job Postings exist, each titled "Senior React Engineer" with role family "senior_frontend"
    And a "nextCursor" was issued with limit 10 for tab "<issued tab>", families "<issued families>" and keyword "<issued keyword>"
    When the list is requested with that cursor, tab "<tab>", families "<families>" and keyword "<keyword>"
    Then the response is 400 bad_request

    Examples:
      | issued tab | issued families | issued keyword | tab     | families        | keyword |
      | ranked     | (none)          | (none)         | all     | (none)          | (none)  |
      | all        | (none)          | (none)         | skipped | (none)          | (none)  |
      | ranked     | senior_frontend | (none)         | ranked  | senior_frontend,mobile | (none)  |
      | ranked     | senior_frontend | (none)         | ranked  | (none)          | (none)  |
      | ranked     | (none)          | (none)         | ranked  | senior_frontend | (none)  |
      | all        | (none)          | react          | all     | (none)          | vue     |
      | all        | (none)          | react          | all     | (none)          | (none)  |
      | all        | (none)          | (none)         | all     | (none)          | react   |
      | all        | (none)          | react          | all     | (none)          | reac    |

  @happy @ac-8P.9 @ac-8F.2
  Scenario Outline: A cursor is accepted with the same family set written another way
    Given the Candidate has an authenticated dashboard session
    And 30 "backend" and 30 "mobile" Job Postings exist
    And a "nextCursor" was issued with limit 10 for tab "all" and families "backend,mobile"
    When the list is requested with that cursor, tab "all" and families "<families>"
    Then the response is a page of postings in the "backend" or "mobile" family

    Examples:
      | families               |
      | backend,mobile         |
      | mobile,backend         |
      | backend,mobile,backend |

  @happy @ac-8P.9 @ac-8F.4
  Scenario: A cursor is accepted with the same keyword surrounded by whitespace
    Given the Candidate has an authenticated dashboard session
    And 60 Job Postings exist, all titled "Senior React Engineer"
    And a "nextCursor" was issued for tab "all" and keyword "react"
    When the list is requested with that cursor, tab "all" and keyword "  react  "
    Then the response is a page of postings

  @happy @ac-8P.9
  Scenario: The limit may change between pages
    Given the Candidate has an authenticated dashboard session
    And 60 Job Postings exist with any status
    And the list for tab "all" with limit 10 returned the 10 newest postings
    When the list is requested with page 1's "nextCursor" and limit 25
    Then the response contains the 11th to 35th newest postings
    And "nextCursor" is an opaque string

  # ── Cursor tampering (8P.10) ────────────────────────────────

  @validation @ac-8P.10
  Scenario Outline: A cursor the server did not issue is refused
    Given the Candidate has an authenticated dashboard session
    And 40 ranked and 20 skipped Job Postings exist
    And the list for tab "ranked" with limit 25 returned a "nextCursor"
    When the list is requested with tab "ranked" and the cursor <cursor>
    Then the response is 400 bad_request
    And the response is never 500
    And the response contains no postings

    Examples:
      | cursor                                                   |
      | "not-a-cursor"                                           |
      | the issued cursor with its last 4 characters removed     |
      | the issued cursor with one character changed             |
      | the issued cursor with its first character changed       |
      | "" (an empty "cursor=")                                  |
      | a string of 1,025 characters                             |
      | the issued cursor followed by 1,000 more characters      |
      | a cursor forged by the test to name tab "skipped"        |
      | a cursor forged by the test to name another position     |

  @validation @ac-8P.10
  Scenario: A tampered cursor never returns postings from another tab or in another order
    Given the Candidate has an authenticated dashboard session
    And 40 ranked and 40 skipped Job Postings exist
    And the list for tab "ranked" with limit 25 returned a "nextCursor"
    When each of 50 single-character edits of that cursor is sent with tab "ranked"
    Then every response is 400 bad_request
    And no response contains a posting

  # ── Validation: limit ───────────────────────────────────────

  @validation @ac-8P.1
  Scenario Outline: An out-of-range or non-integer limit is refused
    Given the Candidate has an authenticated dashboard session
    And 30 Job Postings exist with any status
    When the Job Postings list is requested with tab "all" and limit "<limit>"
    Then the response is 400 bad_request

    Examples:
      | limit |
      | 0     |
      | 101   |
      | -1    |
      | -25   |
      | 2.5   |
      | 25.0  |
      | ten   |
      | 1e2   |
      | 1000  |

  @boundary @ac-8P.1
  Scenario Outline: A limit from 1 to 100 returns at most that many postings
    Given the Candidate has an authenticated dashboard session
    And 150 Job Postings exist with any status
    When the Job Postings list is requested with tab "all" and limit "<limit>"
    Then the response contains <count> postings
    And "nextCursor" is an opaque string

    Examples:
      | limit | count |
      | 1     | 1     |
      | 2     | 2     |
      | 25    | 25    |
      | 99    | 99    |
      | 100   | 100   |

  # ── Validation: query parameters and tab (8P.12) ────────────

  @validation @ac-8P.12
  Scenario Outline: Unknown query parameters are refused
    Given the Candidate has an authenticated dashboard session
    When the Job Postings list is requested with tab "all" and the extra parameter "<parameter>"
    Then the response is 400 bad_request

    Examples:
      | parameter  |
      | page=2     |
      | offset=25  |
      | sort=rank  |
      | family=backend |
      | q=react    |

  @validation @ac-8P.12
  Scenario Outline: A tab value outside ranked, skipped and all is refused
    Given the Candidate has an authenticated dashboard session
    When the Job Postings list is requested with tab "<tab>"
    Then the response is 400 bad_request

    Examples:
      | tab      |
      | Ranked   |
      | excluded |
      | ALL      |

  @happy @ac-8P.12
  Scenario: A request with no tab lists the All tab
    Given the Candidate has an authenticated dashboard session
    And 3 ranked and 2 skipped Job Postings exist
    When the Job Postings list is requested with no tab
    Then the response contains all 5 postings
    And "totalCount" is 5

  # ── waitingToBeCheckedCount (8P.11) ─────────────────────────

  @happy @ac-8P.11
  Scenario Outline: waitingToBeCheckedCount ignores the tab, the Posting filter and the cursor
    Given the Candidate has an authenticated dashboard session
    And 40 ranked "backend" Job Postings titled "Senior Backend Engineer" exist
    And 2 Job Postings "Frontend Engineer at Acme" and an untitled pasted link have status "waiting_to_be_checked"
    When the list is requested with tab "<tab>", families "<families>", keyword "<keyword>" on page <page>
    Then "waitingToBeCheckedCount" is 2

    Examples:
      | tab     | families | keyword | page |
      | ranked  | (none)   | (none)  | 1    |
      | ranked  | (none)   | (none)  | 2    |
      | skipped | (none)   | (none)  | 1    |
      | all     | mobile   | (none)  | 1    |
      | ranked  | backend  | zzz     | 1    |
      | all     | backend  | backend | 2    |

  # ── JobPostingSummary unchanged (8P.13) ─────────────────────

  @happy @ac-8P.13
  Scenario: Each posting carries the same summary fields as before slice 8
    Given the Candidate has an authenticated dashboard session
    And a ranked Job Posting "Senior Backend Engineer at Initech" with role family "backend" exists
    When the Job Postings list is requested with tab "ranked"
    Then the posting has exactly the fields of the pre-slice-8 JobPostingSummary in api-contract.md, with the same types
    And its "roleFamily" is "backend"

  # ── Happy path: family filter (8F.1) ────────────────────────

  @happy @ac-8F.1
  Scenario: A family filter returns postings in any of the listed families
    Given the Candidate has an authenticated dashboard session
    And these Job Postings exist:
      | label | title                    | status | role family     |
      | P1    | Senior Backend Engineer  | ranked | backend         |
      | P2    | Flutter Developer        | ranked | mobile          |
      | P3    | DevOps Engineer          | ranked | devops_platform |
      | P4    | Senior Frontend Engineer | ranked | senior_frontend |
    When the Job Postings list is requested with tab "all" and families "backend,mobile"
    Then the response contains "P1" and "P2" only

  @happy @ac-8F.1 @ac-8F.3
  Scenario: Without a family filter every family and untitled or unclassified posting is listed
    Given the Candidate has an authenticated dashboard session
    And these Job Postings exist:
      | label | title                    | status                | role family     |
      | P1    | Senior Backend Engineer  | ranked                | backend         |
      | P2    | Senior Frontend Engineer | ranked                | senior_frontend |
      | P3    | Sales Engineer           | skipped               | (null)          |
      | P4    | (null)                   | waiting_to_be_checked | (null)          |
    When the Job Postings list is requested with tab "all"
    Then the response contains "P1", "P2", "P3" and "P4"

  @happy @ac-8F.1 @ac-8R.1
  Scenario Outline: Each role family key is accepted as a filter
    Given the Candidate has an authenticated dashboard session
    And one ranked Job Posting exists in each of the 9 role families
    When the Job Postings list is requested with tab "all" and families "<family>"
    Then the response contains exactly the one posting in family "<family>"

    Examples:
      | family              |
      | senior_frontend     |
      | technical_lead      |
      | fullstack           |
      | product_engineering |
      | backend             |
      | mobile              |
      | devops_platform     |
      | people_management   |
      | other               |

  # ── Validation: families (8F.2) ─────────────────────────────

  @validation @ac-8F.2
  Scenario Outline: An unknown, wrong-case or empty-item family list is refused
    Given the Candidate has an authenticated dashboard session
    When the Job Postings list is requested with tab "all" and families "<families>"
    Then the response is 400 bad_request

    Examples:
      | families             |
      | robotics             |
      | Backend              |
      | BACKEND              |
      | frontend             |
      | devops               |
      | backend,             |
      | ,backend             |
      | backend,,mobile      |
      | backend, mobile      |
      | senior-frontend      |
      | null                 |

  @duplicate @ac-8F.2
  Scenario: A repeated family key counts once
    Given the Candidate has an authenticated dashboard session
    And 3 "backend" and 2 "mobile" Job Postings exist
    When the Job Postings list is requested with tab "all" and families "backend,backend"
    Then the response contains the 3 "backend" postings, each once
    And "totalCount" is 3

  @boundary @ac-8F.2
  Scenario: An empty families value means no family filter
    Given the Candidate has an authenticated dashboard session
    And 3 "backend" and 2 "mobile" Job Postings exist
    When the Job Postings list is requested with tab "all" and families ""
    Then the response contains all 5 postings
    And "totalCount" is 5

  @boundary @ac-8F.2
  Scenario: All nine families listed together match every classified posting
    Given the Candidate has an authenticated dashboard session
    And one ranked Job Posting exists in each of the 9 role families
    And one Job Posting with status "checking" and no role family exists
    When the Job Postings list is requested with tab "all" and families "senior_frontend,technical_lead,fullstack,product_engineering,backend,mobile,devops_platform,people_management,other"
    Then "totalCount" is 9
    And the posting with status "checking" is not in the response

  # ── Null role family (8F.3) ─────────────────────────────────

  @sad @ac-8F.3
  Scenario Outline: A posting with no role family never matches a family filter
    Given the Candidate has an authenticated dashboard session
    And a Job Posting "Frontend Engineer at Acme" with status "<status>" and no role family exists
    When the Job Postings list is requested with tab "all" and families "other"
    Then the response contains no postings
    And "totalCount" is 0

    Examples:
      | status                |
      | checking              |
      | waiting_to_be_checked |
      | evaluation_failed     |
      | skipped               |

  # ── Keyword: validation and boundary (8F.4) ─────────────────

  @boundary @ac-8F.4
  Scenario Outline: The keyword is trimmed and must be 1 to 100 characters after trimming
    Given the Candidate has an authenticated dashboard session
    And these Job Postings exist:
      | label | title                  |
      | P1    | Senior React Engineer  |
      | P2    | Kotlin Developer       |
      | P3    | a×100 Engineer         |
    When the Job Postings list is requested with tab "all" and keyword <keyword>
    Then the result is "<result>"

    Examples:
      | keyword       | result                              |
      | ""            | P1, P2 and P3 (no keyword applied)  |
      | " "           | P1, P2 and P3 (no keyword applied)  |
      | "   \t  "     | P1, P2 and P3 (no keyword applied)  |
      | "k"           | P2 only                             |
      | " k "         | P2 only                             |
      | "  react  "   | P1 only                             |
      | a×100         | P3 only                             |
      | " " + a×100 + " " | P3 only                         |
      | a×101         | 400 bad_request                     |
      | " " + a×101 + " " | 400 bad_request                 |

  @boundary @ac-8F.4
  Scenario: A 100-character keyword surrounded by 10 spaces on each side is accepted
    Given the Candidate has an authenticated dashboard session
    When the Job Postings list is requested with tab "all" and a keyword of 10 spaces, a×100, then 10 spaces
    Then the response is a page of postings

  # ── Keyword: matching (8F.5) ────────────────────────────────

  @happy @ac-8F.5
  Scenario Outline: The keyword is a case- and accent-insensitive substring of the title
    Given the Candidate has an authenticated dashboard session
    And a Job Posting titled "<title>" exists
    When the Job Postings list is requested with tab "all" and keyword "<keyword>"
    Then the posting titled "<title>" is "<result>"

    Examples:
      | keyword         | title                       | result   |
      | react           | Senior React Engineer       | listed   |
      | react           | REACT NATIVE DEVELOPER      | listed   |
      | REACT           | Senior React Engineer       | listed   |
      | developpeur     | Développeur Frontend Senior | listed   |
      | Développeur     | Développeur Frontend Senior | listed   |
      | DÉVELOPPEUR     | Développeur Frontend Senior | listed   |
      | front           | Frontend Engineer           | listed   |
      | front           | Senior Front-End Engineer   | listed   |
      | lead   engineer | Lead Engineer               | listed   |
      | lead engineer   | Lead Engineer               | listed   |
      | gineer          | Lead Engineer               | listed   |
      | vue             | Senior React Engineer       | not listed |
      | react engineer  | Senior React Native Engineer | not listed |

  @sad @ac-8F.5
  Scenario: The keyword never matches the description
    Given the Candidate has an authenticated dashboard session
    And a Job Posting titled "Frontend Engineer" whose description says "You will build React and TypeScript features" exists
    When the Job Postings list is requested with tab "all" and keyword "react"
    Then the response contains no postings
    And "totalCount" is 0

  @sad @ac-8F.5
  Scenario: The keyword never matches the company
    Given the Candidate has an authenticated dashboard session
    And a Job Posting titled "Frontend Engineer" at company "Reactive Labs" exists
    When the Job Postings list is requested with tab "all" and keyword "reactive"
    Then the response contains no postings

  # ── Keyword: untitled postings (8F.6) ───────────────────────

  @sad @empty-state @ac-8F.6
  Scenario Outline: A posting with no title never matches a keyword
    Given the Candidate has an authenticated dashboard session
    And a pasted-link Job Posting with title <title> exists
    When the Job Postings list is requested with tab "all" and keyword "<keyword>"
    Then the response contains no postings

    Examples:
      | title  | keyword |
      | null   | a       |
      | null   | e       |
      | ""     | a       |

  @happy @ac-8F.6
  Scenario: An untitled posting is listed when no keyword is set
    Given the Candidate has an authenticated dashboard session
    And a pasted-link Job Posting with title null exists
    When the Job Postings list is requested with tab "all" and keyword "   "
    Then the response contains the untitled posting

  # ── Keyword: literal special characters (8F.7) ──────────────

  @validation @ac-8F.7
  Scenario Outline: The characters %, _ and \ in a keyword match only themselves
    Given the Candidate has an authenticated dashboard session
    And these Job Postings exist:
      | label | title                          |
      | P1    | 100% Remote Frontend Engineer  |
      | P2    | 100 Remote Engineers           |
      | P3    | Senior Front-End Engineer      |
      | P4    | Front_End Engineer             |
      | P5    | Backend\Platform Engineer      |
      | P6    | Backend Platform Engineer      |
    When the Job Postings list is requested with tab "all" and keyword "<keyword>"
    Then the response contains "<listed>" only

    Examples:
      | keyword    | listed |
      | 100%       | P1     |
      | %          | P1     |
      | front_end  | P4     |
      | _          | P4     |
      | \          | P5     |
      | backend\p  | P5     |

  @validation @ac-8F.7
  Scenario Outline: Wildcard-only keywords give a normal response, never a 500
    Given the Candidate has an authenticated dashboard session
    And 2,000 Job Postings exist whose titles contain none of "%", "_" or "\"
    When the Job Postings list is requested with tab "all" and keyword "<keyword>"
    Then the response is a normal success with no postings
    And "totalCount" is 0
    And the response takes no more than twice as long as the same request with keyword "zzzz"

    Examples:
      | keyword    |
      | %%%%       |
      | \\         |
      | _          |
      | %_%_\%     |
      | ____       |

  # ── Family AND keyword AND tab (8F.8) ───────────────────────

  @happy @ac-8F.8
  Scenario: Family filter, keyword and tab are combined with AND
    Given the Candidate has an authenticated dashboard session
    And these Job Postings exist:
      | label | title                          | status  | role family     |
      | P1    | React Tech Lead                | ranked  | technical_lead  |
      | P2    | Fullstack Engineer (React)     | ranked  | fullstack       |
      | P3    | Fullstack Engineer (Vue)       | ranked  | fullstack       |
      | P4    | Senior React Engineer          | ranked  | senior_frontend |
      | P5    | Lead Engineer, React Platform  | skipped | technical_lead  |
    When the Job Postings list is requested with tab "ranked", families "technical_lead,fullstack" and keyword "react"
    Then the response contains "P1" and "P2" only
    And "totalCount" is 2

  @empty-state @ac-8F.8
  Scenario: A Posting filter that matches nothing returns an empty last page
    Given the Candidate has an authenticated dashboard session
    And 30 ranked "senior_frontend" Job Postings exist
    When the Job Postings list is requested with tab "ranked", families "mobile" and keyword "flutter"
    Then the response contains no postings
    And "nextCursor" is null
    And "totalCount" is 0

  # ── The filter never changes what the assistant does (8F.9) ─

  @happy @ac-8F.9
  Scenario: Filtered list requests leave every posting's status, reason, family and rank unchanged
    Given the Candidate has an authenticated dashboard session
    And 50 Job Postings exist across every status and every role family
    And each posting's status, skip reason, Eligibility, Match, role family and rank are recorded
    When 20 list requests are made with different tabs, family filters, keywords and cursors
    Then each posting's status, skip reason, Eligibility, Match, role family and rank equal the recorded values

  @happy @ac-8F.9
  Scenario: Filtered list requests do not change the submission order
    Given the Activation Gate has passed
    And 12 eligible strong-Match Job Postings are ranked across several role families
    And the submission queue order without any list request is recorded
    When the same data is restored and the list is requested with tab "ranked", families "backend" and keyword "engineer" between each submission
    Then the assistant submits the same postings in the same order as recorded

  # ── Rank numbers under the filter (8K) ──────────────────────

  @happy @ac-8K.1 @ac-8K.2
  Scenario: A filtered Ranked list keeps global ranks, with gaps
    Given the Candidate has an authenticated dashboard session
    And 10 ranked Job Postings exist with these ranks and titles:
      | rank | title                           |
      | 1    | Senior React Engineer           |
      | 2    | Frontend Tech Lead              |
      | 3    | Senior Frontend Engineer        |
      | 4    | Fullstack Engineer (React)      |
      | 5    | Product Engineer                |
      | 6    | Fullstack Engineer (Vue)        |
      | 7    | Senior Backend Engineer         |
      | 8    | iOS Engineer                    |
      | 9    | Reactive Systems Engineer       |
      | 10   | DevOps Engineer                 |
    When the Job Postings list is requested with tab "ranked" and keyword "react"
    Then the response lists ranks 1, 4, 9 in that order

  @happy @ac-8K.2
  Scenario: A filtered Ranked list across pages is the unfiltered order with non-matching postings removed
    Given the Candidate has an authenticated dashboard session
    And 60 ranked Job Postings exist across every role family
    When the list for tab "ranked" with families "backend,mobile,devops_platform" and limit 3 is followed to the end
    Then the postings equal the unfiltered Ranked order with every other family removed
    And their ranks strictly increase down the list

  @happy @ac-8K.1 @ac-8K.3
  Scenario: The All tab shows global ranks under a filter and null rank for unranked postings
    Given the Candidate has an authenticated dashboard session
    And these Job Postings exist:
      | label | title                    | status            | rank |
      | P1    | Senior React Engineer    | ranked            | 1    |
      | P2    | Frontend Tech Lead       | ranked            | 2    |
      | P3    | React Native Engineer    | ranked            | 3    |
      | P4    | React Developer          | skipped           |      |
      | P5    | React Engineer           | evaluation_failed |      |
    When the Job Postings list is requested with tab "all" and keyword "react"
    Then "P1" has rank 1
    And "P3" has rank 3
    And "P4" and "P5" have rank null

  @happy @ac-8K.1
  Scenario: The same posting has the same rank in every view
    Given the Candidate has an authenticated dashboard session
    And a ranked Job Posting "Senior Backend Engineer at Initech" holds rank 7 among 40 ranked postings
    When the list is requested with tab "ranked", then tab "all", then tab "ranked" with families "backend", then tab "all" with keyword "backend"
    Then "Senior Backend Engineer at Initech" has rank 7 in every response

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-8P.1 @ac-8F.1
  Scenario Outline: An unauthenticated or expired request receives no postings
    Given the request <session>
    When the Job Postings list is requested with tab "ranked", families "backend", keyword "react" and limit 25
    Then the response is 401 "<code>"
    And no posting, count or cursor is returned

    Examples:
      | session                                   | code            |
      | has no session cookie                     | unauthenticated |
      | carries a session the server no longer holds | session_expired |

  @permission @ac-8P.9
  Scenario: A cursor issued to a session cannot be used without a session
    Given the Candidate had an authenticated dashboard session that received a "nextCursor" for tab "all"
    And the request has no session cookie
    When the list is requested with that cursor and tab "all"
    Then the response is 401 "unauthenticated"
    And no posting is returned

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-8P.2 @ac-8P.3
  Scenario Outline: A tab with no postings returns an empty page with a null cursor and zero total
    Given the Candidate has an authenticated dashboard session
    And no Job Posting exists
    When the Job Postings list is requested with tab "<tab>"
    Then the response contains no postings
    And "nextCursor" is null
    And "totalCount" is 0
    And "waitingToBeCheckedCount" is 0

    Examples:
      | tab     |
      | ranked  |
      | skipped |
      | all     |

  # ── Concurrent / race ───────────────────────────────────────

  @manual @ac-8P.7 @ac-8P.3
  Scenario: Discovery storing postings while the Candidate pages never yields a duplicate or a 500
    Given the Candidate has an authenticated dashboard session
    And 300 Job Postings exist
    When the scheduled discovery stores 40 new postings while the Candidate follows "nextCursor" on tab "all" with limit 25
    Then every response is a normal success
    And no posting that existed before page 1 appears twice across the loaded pages
    And none of the 40 new postings appears on a page after page 1

# ── SUMMARY: slice 8 coverage (all four slice 8 files) ───────────────
# Scenario ids are file prefix plus position of the Scenario or Scenario Outline in that file:
#   PF  = postings-paging-and-filter.feature  (65)
#   WEB = postings-page-filter.feature        (46)
#   RF  = role-family-classification.feature  (25)
#   PRE = pre-filter-titles.feature           (11)
#
# | AC     | Scenarios
# | 8P.1   | PF-01, PF-30, PF-31, PF-62
# | 8P.2   | PF-01, PF-02, PF-03, PF-04, PF-64
# | 8P.3   | PF-01, PF-05, PF-06, PF-07, PF-64, PF-65
# | 8P.4   | PF-08, PF-09, PF-10
# | 8P.5   | PF-11, PF-12, PF-13
# | 8P.6   | PF-09, PF-13, PF-14
# | 8P.7   | PF-15, PF-16, PF-17, PF-18, PF-19, PF-20, PF-21, PF-65
# | 8P.8   | PF-22, PF-23
# | 8P.9   | PF-24, PF-25, PF-26, PF-27, PF-63, WEB-27
# | 8P.10  | PF-28, PF-29
# | 8P.11  | PF-35, WEB-39
# | 8P.12  | PF-32, PF-33, PF-34
# | 8P.13  | PF-36
# | 8F.1   | PF-20, PF-21, PF-37, PF-38, PF-39, PF-62, RF-25
# | 8F.2   | PF-25, PF-40, PF-41, PF-42, PF-43
# | 8F.3   | PF-38, PF-44
# | 8F.4   | PF-26, PF-45, PF-46
# | 8F.5   | PF-47, PF-48, PF-49
# | 8F.6   | PF-50, PF-51
# | 8F.7   | PF-52, PF-53
# | 8F.8   | PF-07, PF-54, PF-55
# | 8F.9   | PF-56, PF-57
# | 8K.1   | PF-10, PF-58, PF-60, PF-61, WEB-30
# | 8K.2   | PF-58, PF-59
# | 8K.3   | PF-60
# | 8R.1   | PF-39, RF-07, RF-08, RF-13
# | 8R.2   | RF-09, RF-10, RF-11, RF-12
# | 8R.3   | RF-01, RF-07
# | 8R.4   | RF-03, RF-05, RF-06
# | 8R.5   | RF-01, RF-02, RF-04
# | 8R.6   | RF-01
# | 8R.7   | WEB-01, WEB-02, WEB-03
# | 8M.1   | RF-14, RF-15, RF-16, RF-24
# | 8M.2   | RF-14, RF-17, RF-25
# | 8M.3   | RF-13, RF-14, RF-18, RF-19
# | 8M.4   | RF-20
# | 8M.5   | RF-21, RF-22
# | 8M.6   | RF-23
# | 8S.1   | PRE-01, PRE-02
# | 8S.2   | PRE-01, PRE-03
# | 8S.3   | PRE-04
# | 8S.4   | PRE-01
# | 8S.5   | PRE-07, PRE-08, PRE-09, PRE-10
# | 8S.6   | PRE-05, PRE-06, PRE-07, PRE-11
# | 8W.1   | WEB-01, WEB-02, WEB-04
# | 8W.2   | WEB-05, WEB-06, WEB-07, WEB-08, WEB-09, WEB-10
# | 8W.3   | WEB-04, WEB-07, WEB-09, WEB-11, WEB-12, WEB-13, WEB-45
# | 8W.4   | WEB-17, WEB-18
# | 8W.5   | WEB-14, WEB-15
# | 8W.6   | WEB-16
# | 8W.7   | WEB-19, WEB-20, WEB-21
# | 8W.8   | WEB-21, WEB-22, WEB-23, WEB-24, WEB-25, WEB-26, WEB-27
# | 8W.9   | WEB-28, WEB-29
# | 8W.10  | WEB-30
# | 8W.11  | WEB-31, WEB-32, WEB-33, WEB-34, WEB-35
# | 8W.12  | WEB-14, WEB-33, WEB-34, WEB-36, WEB-37, WEB-38
# | 8W.13  | WEB-39
# | 8W.14  | WEB-40, WEB-41, WEB-42, WEB-43, WEB-46
# | 8W.15  | WEB-44
# | 8D.1   | none: documentation deliverable, checked by review (these files are part of it)
# | 8D.2   | none: CONTEXT.md glossary change, checked by review
#
# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          4 (slice 8)
# Total scenarios:   147  (146 automated, 1 @manual)
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent (@manual)
# Gaps:              8D.1 and 8D.2 are documentation ACs with no behaviour.
#                    None for behavioural ACs.
# ─────────────────────────────────────────────────────────────────────
