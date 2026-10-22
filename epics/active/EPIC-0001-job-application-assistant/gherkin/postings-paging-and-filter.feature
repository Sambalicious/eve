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
# r1 (run epic-0001-slice-08d): prd-slice-08d-postings-follow-ups.md (sha256
#     56613cc6340fdf1f9d15c9058c97ceaa79447dafecc974fce3e46adda7cffda8), ACs 8d.7 to 8d.14, 8d.19, 8d.21,
#     8d.26. PF-66 to PF-80 added after PF-65 so no ID shifts; each is tagged @slice-8d. The SUMMARY below
#     now covers slice 8 and slice 8d. The slice 8d reader-order tests that make PF-57 executable are
#     RF-27 to RF-31 (role-family-classification.feature).
# Slice 8d notation: "keyword=%E2%80%8B" is the raw query string, percent-encoded as sent. A "MAC-valid
#     cursor" is one the test builds and signs with the test key, so only its content is wrong. "micros" is
#     the cursor's timestamp field in microseconds since 1970-01-01T00:00:00Z, in both the newest and ranked
#     key forms. The bounds are -62135596800000000 (0001-01-01T00:00:00Z) and 253402300799999999
#     (9999-12-31T23:59:59.999999Z), both inclusive.
# r2 (repair wave 1, run epic-0001-slice-08d-b, CR8D-01, SEC-8D-01): PF-66 gains an Examples block of
#     MAC-valid cursors whose micros is not a decimal integer string, and a step that the server log never
#     echoes the micros value. A micros cell is the exact string placed in the signed cursor. No scenario
#     was added or moved.
# "the generic error envelope" is the existing 500 body { "error": { "code": "internal_error",
#     "message": "Something went wrong." } } with no postings. Scenarios tagged @technical have no
#     Candidate-visible behaviour beyond "no 500 for bad input" and are run as repo integration or unit tests.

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

  # ══ Slice 8d (r1) ═══════════════════════════════════════════

  # ── Out-of-range cursor timestamp (8d.7, 8d.8) ──────────────

  @slice-8d @validation @ac-8d.7 @ac-8d.8 @ac-8P.10
  Scenario Outline: A MAC-valid cursor whose timestamp is outside year 0001 to 9999 or not a number is refused, never a 500
    Given the Candidate has an authenticated dashboard session
    And 40 ranked and 20 skipped Job Postings exist
    When the list is requested with tab "<tab>" and a MAC-valid <form> cursor whose micros is <micros>
    Then the response is 400 bad_request with the message "The request is not valid."
    And the response is never 500
    And no database query is run for the page
    And the server log does not contain the cursor's micros value

    Examples: Out of range
      | tab     | form   | micros                |
      | ranked  | ranked | 9223372036854775807   |
      | ranked  | ranked | 9999999999999999999   |
      | ranked  | ranked | -9223372036854775808  |
      | ranked  | ranked | 253402300800000000    |
      | ranked  | ranked | -62135596800000001    |
      | all     | newest | 9223372036854775807   |
      | all     | newest | 9999999999999999999   |
      | skipped | newest | -9223372036854775808  |
      | all     | newest | 253402300800000000    |
      | skipped | newest | -62135596800000001    |

    Examples: Not a decimal integer (r2, CR8D-01)
      | tab     | form   | micros |
      | ranked  | ranked | abc    |
      | ranked  | ranked | 1.5    |
      | ranked  | ranked | 1e5    |
      | ranked  | ranked | -      |
      | ranked  | ranked | --1    |
      | ranked  | ranked | 12 34  |
      | all     | newest | abc    |
      | all     | newest | 1.5    |
      | skipped | newest | 1e5    |
      | all     | newest | -      |
      | skipped | newest | --1    |
      | all     | newest | 12 34  |

  @slice-8d @boundary @ac-8d.7 @ac-8d.8
  Scenario Outline: A MAC-valid cursor at or just inside a timestamp bound is accepted
    Given the Candidate has an authenticated dashboard session
    And 40 ranked and 20 skipped Job Postings exist
    When the list is requested with tab "<tab>" and a MAC-valid <form> cursor whose micros is <micros>
    Then the response is a success
    And "totalCount" is <total>

    Examples:
      | tab     | form   | micros              | total |
      | ranked  | ranked | 253402300799999999  | 40    |
      | ranked  | ranked | 253402300799999998  | 40    |
      | ranked  | ranked | -62135596800000000  | 40    |
      | ranked  | ranked | -62135596799999999  | 40    |
      | all     | newest | 253402300799999999  | 60    |
      | all     | newest | 253402300799999998  | 60    |
      | skipped | newest | -62135596800000000  | 20    |
      | skipped | newest | -62135596799999999  | 20    |

  @slice-8d @validation @ac-8d.8
  Scenario: One out-of-range cursor sent over HTTP gets 400 and the api keeps serving
    Given the Candidate has an authenticated dashboard session
    And 30 ranked Job Postings exist
    When the list is requested over HTTP with tab "ranked" and a MAC-valid ranked cursor whose micros is 9223372036854775807
    Then the response is 400 bad_request
    And the next list request with tab "ranked" and no cursor returns 25 postings

  # ── Invisible-character keyword (8d.13, 8d.14) ──────────────

  @slice-8d @validation @ac-8d.13 @ac-8d.14 @ac-8F.4
  Scenario Outline: A keyword made only of invisible characters is no keyword
    Given the Candidate has an authenticated dashboard session
    And these Job Postings exist:
      | label | title                   | status  |
      | P1    | Senior React Engineer   | ranked  |
      | P2    | Kotlin Developer        | ranked  |
      | P3    | (null)                  | ranked  |
      | P4    | Sales Engineer          | skipped |
    And the list for tab "<tab>" without a keyword has been recorded
    When the list is requested with tab "<tab>" and the raw query "keyword=<encoded>"
    Then the response is 200
    And its postings, their order, their ranks and "totalCount" equal the recorded list without a keyword
    And the untitled posting "P3" is included

    Examples:
      | tab    | encoded              |
      | ranked | %E2%80%8B            |
      | ranked | %C2%AD               |
      | ranked | %E2%81%A0%E2%80%8B   |
      | ranked | %CC%81               |
      | all    | %E2%80%8B            |
      | all    | %CC%81               |

  @slice-8d @validation @ac-8d.13
  Scenario Outline: Every character the fold removes counts as no keyword, alone or mixed with whitespace
    Given the Candidate has an authenticated dashboard session
    And 3 titled and 1 untitled ranked Job Postings exist
    When the list is requested with tab "ranked" and a keyword made only of <characters>
    Then the response is 200 with all 4 postings
    And "totalCount" is 4

    Examples:
      | characters                                                     |
      | U+00AD (soft hyphen)                                           |
      | U+034F (combining grapheme joiner)                             |
      | U+180E (Mongolian vowel separator)                             |
      | U+200B, U+200C, U+200D, U+200E and U+200F                      |
      | U+202A, U+202B, U+202C, U+202D and U+202E                      |
      | U+2060, U+2061, U+2062, U+2063 and U+2064                      |
      | U+FEFF (byte order mark)                                       |
      | U+FE0F (variation selector 16)                                 |
      | U+0301 (combining acute accent)                                |
      | U+200B surrounded by two spaces on each side                   |

  @slice-8d @validation @ac-8d.13
  Scenario Outline: A control character with invisible characters is still refused
    Given the Candidate has an authenticated dashboard session
    When the list is requested with tab "ranked" and the raw query "keyword=<encoded>"
    Then the response is 400 bad_request

    Examples:
      | encoded          |
      | %E2%80%8B%00     |
      | %01%C2%AD        |
      | %7F%CC%81        |

  @slice-8d @boundary @ac-8d.13
  Scenario: A visible letter with invisible characters is still a keyword
    Given the Candidate has an authenticated dashboard session
    And ranked Job Postings "Senior React Engineer" and "Kotlin Developer" exist
    When the list is requested with tab "ranked" and the raw query "keyword=%E2%80%8Bk%C2%AD"
    Then the response contains "Kotlin Developer" only
    And "totalCount" is 1

  @slice-8d @validation @ac-8d.14 @ac-8P.9
  Scenario Outline: A cursor from the list without a keyword is accepted with an invisible keyword, and the reverse
    Given the Candidate has an authenticated dashboard session
    And 40 ranked Job Postings exist
    And the list for tab "ranked" with limit 25 and <first> returned a "nextCursor"
    When the list is requested with tab "ranked", limit 25, that cursor and <second>
    Then the response is 200 with the 26th to 40th ranked postings

    Examples:
      | first                           | second                          |
      | no keyword                      | the raw query "keyword=%E2%80%8B" |
      | the raw query "keyword=%E2%80%8B" | no keyword                    |
      | the raw query "keyword=%C2%AD"  | the raw query "keyword=%CC%81"  |

  @slice-8d @technical @ac-8d.14
  Scenario: The API and the web use one shared "folds to empty" rule
    Given the shared contracts package
    Then it exports one function that tells whether a keyword is empty after folding
    And the Job Postings query schema and the web's postings URL parser both call that function
    And for each keyword in PF-69 and PF-70 the function, the API and the web URL parser all treat it as no keyword

  # ── Statement timeout (8d.9 to 8d.12) ───────────────────────

  @slice-8d @technical @ac-8d.9 @ac-8d.11
  Scenario Outline: Each process's database pool has its own statement timeout
    Given a Postgres database with the runtime, owner and admin roles provisioned
    When the <process> creates its database pool and runs "show statement_timeout"
    Then the result is "<value>"

    Examples:
      | process                | value |
      | api                    | 5s    |
      | worker                 | 1min  |
      | migrate step           | 0     |
      | role provisioning step | 0     |

  @slice-8d @technical @ac-8d.11
  Scenario: A 6-second query on the api's pool is cancelled at 5 seconds and the pool keeps working
    Given the api's database pool
    When it runs "select pg_sleep(6)"
    Then the query fails with SQLSTATE "57014" after about 5 seconds and before 6 seconds
    And the next query on the same pool, "select 1", succeeds

  @slice-8d @technical @ac-8d.9 @ac-8d.10
  Scenario Outline: The worker and the migrate step allow statements longer than 5 seconds
    Given the <process>'s database pool
    When it runs "select pg_sleep(6)"
    Then the query succeeds

    Examples:
      | process      |
      | worker       |
      | migrate step |

  @slice-8d @technical @ac-8d.10
  Scenario: The timeout is a connection setting, not a role setting or a migration
    Given a Postgres database after every migration has run
    Then no role has a stored "statement_timeout" setting
    And no migration sets "statement_timeout"

  @slice-8d @sad @ac-8d.12
  Scenario: A list request whose query is cancelled by the timeout returns the generic error and the api keeps serving
    Given the Candidate has an authenticated dashboard session
    And 30 ranked Job Postings exist
    And the test makes the Job Postings page query sleep 6 seconds once
    When the Job Postings list is requested with tab "ranked"
    Then within 6 seconds the response is 500 with the generic error envelope
    And the server log records the error code "57014" for that request
    And the log entry holds neither the SQL text nor its parameters
    And the next list request with tab "ranked" returns 25 postings within 1 second

  # ── Documentation (8d.19, 8d.21, 8d.26) ─────────────────────

  @slice-8d @technical @ac-8d.19 @ac-8d.21 @ac-8d.26
  Scenario: The API contract states the slice 8d rules and no stale keyword sentence
    Given the API contract after slice 8d and slice 8d's API contract handoff
    Then the contract states the cursor timestamp bound, the invisible-character keyword rule, the api and worker statement timeouts and the title fold backfill rule
    And the keyword fold's source comment states that any change to the fold ships a migration that recomputes every titled row's stored folded title
    And neither document says that the web's postings URL parser checks only the keyword length

# ── SUMMARY: slice 8 and slice 8d coverage (all four slice 8 files) ─
# Scenario ids are file prefix plus position of the Scenario or Scenario Outline in that file:
#   PF  = postings-paging-and-filter.feature  (80: 65 slice 8, PF-66 to PF-80 slice 8d)
#   WEB = postings-page-filter.feature        (51: 46 slice 8, WEB-47 to WEB-51 slice 8d)
#   RF  = role-family-classification.feature  (35: 25 slice 8, RF-26 to RF-35 slice 8d)
#   PRE = pre-filter-titles.feature           (22: 11 slice 8, PRE-12 to PRE-22 slice 8d)
# Slice 8d appended every new scenario after the last slice 8 one, so no slice 8 id changed.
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
# | 8P.9   | PF-24, PF-25, PF-26, PF-27, PF-63, PF-73, WEB-27
# | 8P.10  | PF-28, PF-29, PF-66
# | 8P.11  | PF-35, WEB-39
# | 8P.12  | PF-32, PF-33, PF-34
# | 8P.13  | PF-36
# | 8F.1   | PF-20, PF-21, PF-37, PF-38, PF-39, PF-62, RF-25
# | 8F.2   | PF-25, PF-40, PF-41, PF-42, PF-43
# | 8F.3   | PF-38, PF-44
# | 8F.4   | PF-26, PF-45, PF-46, PF-69
# | 8F.5   | PF-47, PF-48, PF-49
# | 8F.6   | PF-50, PF-51
# | 8F.7   | PF-52, PF-53
# | 8F.8   | PF-07, PF-54, PF-55
# | 8F.9   | PF-56, PF-57, RF-29
# | 8K.1   | PF-10, PF-58, PF-60, PF-61, WEB-30
# | 8K.2   | PF-58, PF-59
# | 8K.3   | PF-60
# | 8R.1   | PF-39, RF-07, RF-08, RF-13
# | 8R.2   | RF-09, RF-10, RF-11, RF-12, RF-27, RF-28, RF-29, RF-30, RF-31
# | 8R.3   | RF-01, RF-07
# | 8R.4   | RF-03, RF-05, RF-06
# | 8R.5   | RF-01, RF-02, RF-04
# | 8R.6   | RF-01
# | 8R.7   | WEB-01, WEB-02, WEB-03
# | 8M.1   | RF-14, RF-15, RF-16, RF-24, RF-32, RF-33
# | 8M.2   | RF-14, RF-17, RF-25
# | 8M.3   | RF-13, RF-14, RF-18, RF-19
# | 8M.4   | RF-20
# | 8M.5   | RF-21, RF-22, RF-29
# | 8M.6   | RF-23
# | 8S.1   | PRE-01, PRE-02
# | 8S.2   | PRE-01, PRE-03
# | 8S.3   | PRE-04, PRE-16 (8S.3 as revised by 8d.3)
# | 8S.4   | PRE-01, PRE-12 (8d.4 rows added, revision item 2)
# | 8S.5   | PRE-07, PRE-08, PRE-09, PRE-10
# | 8S.6   | PRE-05, PRE-06, PRE-07, PRE-11, PRE-21 (business-development list, revision item 3)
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
# | 8W.14  | WEB-40, WEB-41, WEB-42, WEB-43, WEB-46, WEB-48
# | 8W.15  | WEB-44
# | 8D.1   | none: documentation deliverable, checked by review (these files are part of it)
# | 8D.2   | none: CONTEXT.md glossary change, checked by review
# |        |
# | 8d.1   | PRE-12, PRE-13, PRE-15, PRE-19
# | 8d.2   | PRE-12, PRE-14, PRE-21
# | 8d.3   | PRE-12, PRE-16
# | 8d.4   | PRE-12 (all 32 rows, pre-filter level), RF-26 (the five F-QA8-03 rows through discovery, with family)
# | 8d.5   | PRE-17, PRE-18, PRE-19
# | 8d.6   | PRE-20, PRE-21, PRE-22, RF-26
# | 8d.7   | PF-66 (out of range and, r2, non-numeric micros), PF-67
# | 8d.8   | PF-66, PF-67 (unit: the three extremes and each bound plus and minus one), PF-68 (HTTP integration)
# | 8d.9   | PF-75, PF-77
# | 8d.10  | PF-77, PF-78
# | 8d.11  | PF-75, PF-76
# | 8d.12  | PF-79, WEB-49
# | 8d.13  | PF-69, PF-70, PF-71, PF-72
# | 8d.14  | PF-69, PF-73, PF-74
# | 8d.15  | WEB-16 (4 new rows), WEB-47
# | 8d.16  | RF-27, RF-28
# | 8d.17  | RF-29 (PF-57 and RF-22 variants), RF-30 (RF-11), RF-31 (a broken tier fails the test)
# | 8d.18  | RF-32, RF-33, RF-34
# | 8d.19  | PF-80
# | 8d.20  | RF-35
# | 8d.21  | PF-80
# | 8d.22  | WEB-48 (375 and 1280 px, keyboard only; the unit test is the same behaviour at component level)
# | 8d.23  | WEB-50 (confirms 28 × 28 fine, 40 × 40 coarse; no change)
# | 8d.24  | WEB-39 (role "status"), WEB-49 (the load error keeps role "alert")
# | 8d.25  | WEB-51 (required since PRD r1, N4)
# | 8d.26  | PF-80 (contract content); the addendum and these files themselves are checked by review
#
# Slice 8d executable reader order: PF-57, RF-11 and RF-22 stay as written; RF-27 to RF-31 are the
#     in-repo tests that run them (8d.16, 8d.17).
#
# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          4 (slice 8, revised for slice 8d)
# Total scenarios:   188  (187 automated, 1 @manual; 147 slice 8, 41 slice 8d)
#                    @technical (repo tests, no Candidate-visible behaviour): 16 of the slice 8d ones
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent (@manual)
# Gaps:              8D.1 and 8D.2 are documentation ACs with no behaviour. None for behavioural ACs.
#                    Slice 8d: none; all 26 ACs (8d.1 to 8d.26) map to at least one scenario.
# r2 (PRD addendum r1, 44f6807d…): PRE-12, PRE-13, PRE-14 and PF-66 gained Examples rows; WEB-51 is
#                    required. Scenario counts and ids are unchanged.
# ─────────────────────────────────────────────────────────────────────
