# Source: EPIC-0006 prd.r2.md — User stories 5, 6; Acceptance criteria AC-6.1 to AC-6.6 (D9, D10)
# r3 (api-contract.md v1.18.0): the posted date "basis" in step text is the response field "postedDateKind"
#   ("published" or "updated"); postedAt, postedOn, postedDateKind and ageDays are all null or all set.
# r2 tenancy (prd.r2): "the Candidate" is the session Candidate, the Operator Ada unless a scenario names another.
#   Posting facts (title, role family, seniority marker, posted date) are shared; Job criteria, status and counts
#   belong to each Candidate. Cross-Candidate cases live in per-candidate-tenancy.feature. Copy: copy-deck.md keys.
# Age in days = calendar days between the posted date's WAT date and today's WAT date (Africa/Lagos, UTC+1, no DST).
#   The server computes it; the browser's time zone has no effect.
# Visible up to age 60; hidden at age 61 or more (AC-6.2). Label from age 31 on rows, cards and detail (AC-6.3).
# r2 label text is fixed in copy-deck.md: "Posted {n} days ago" (posting.age.posted) and "Updated {n} days ago"
#   (posting.age.updated); detail fact labels "Posted" / "Updated" (postingDetail.posted.label / .updated.label).
# "Card" = the mobile layout of the Job Postings list (PRD Assumptions), checked at 375 px width.
# Every posting here has a target Role family and a title with no entry-level marker, so age is the only variable.

Feature: Posting age label and the 60-day limit
  As the Candidate
  I want an age label on postings over 30 days old and postings over 60 days old kept off my board
  So that I prioritise fresh roles and skip ones that are likely filled

  Background:
    Given the Candidate's Job criteria are the EPIC-0006 defaults
    And the Candidate is signed in to the dashboard with their Google account

  # ── Boundary: the PRD boundary table (AC-6.6) ───────────────

  @boundary @AC-6.6 @AC-6.2 @AC-6.3
  Scenario Outline: Visibility and label at the 30/31 and 60/61 day edges
    Given today in WAT is 2026-10-24
    And the ranked Job Posting "Senior Frontend Engineer at Acme" has posted date <posted> WAT with basis "published"
    When the Candidate opens the All tab
    Then the posting is <visibility>
    And its row shows <row label>

    Examples:
      | posted              | visibility | row label                    |
      | 2026-10-24 09:00    | listed     | no age label                 |
      | 2026-09-24 00:00    | listed     | no age label                 |
      | 2026-09-24 23:59    | listed     | no age label                 |
      | 2026-09-23 23:59    | listed     | the label "Posted 31 days ago" |
      | 2026-09-23 00:00    | listed     | the label "Posted 31 days ago" |
      | 2026-08-25 00:00    | listed     | the label "Posted 60 days ago" |
      | 2026-08-25 23:59    | listed     | the label "Posted 60 days ago" |
      | 2026-08-24 23:59    | not listed | no row                       |
      | 2026-08-24 00:00    | not listed | no row                       |
      | 2026-07-01 12:00    | not listed | no row                       |

  @boundary @AC-6.6 @AC-6.2
  Scenario Outline: The age boundaries through the API at today = 2026-10-24 WAT
    Given today in WAT is 2026-10-24
    And a ranked Job Posting has posted date <posted> WAT
    When the Job Postings list is requested with tab "all"
    Then the posting <in response>
    And the posting's age in days is <age>

    Examples:
      | posted       | in response    | age |
      | 2026-09-24   | is returned    | 30  |
      | 2026-09-23   | is returned    | 31  |
      | 2026-08-25   | is returned    | 60  |
      | 2026-08-24   | is not returned | 61 |

  # ── WAT day arithmetic (AC-6.1) ─────────────────────────────

  @happy @AC-6.1
  Scenario Outline: The PRD WAT example: age flips at 00:00 WAT, not UTC midnight
    Given a Job Posting has posted date 2026-09-23T23:30:00+01:00
    And the current instant is <now>
    When the posting's age is computed
    Then its age in days is <age>

    Examples:
      | now                        | age |
      | 2026-09-23T23:59:00+01:00  | 0   |
      | 2026-09-24T00:00:00+01:00  | 1   |
      | 2026-09-23T23:00:00Z       | 1   |
      | 2026-09-23T22:59:59Z       | 0   |

  @boundary @AC-6.1
  Scenario Outline: A posted instant near UTC midnight takes its WAT calendar date
    Given a Job Posting has posted date <posted instant>
    And today in WAT is 2026-10-24
    When the posting's age is computed
    Then its age in days is <age>

    Examples:
      | posted instant          | age |
      | 2026-09-23T23:00:00Z    | 30  |
      | 2026-09-23T22:59:59Z    | 31  |
      | 2026-08-24T23:00:00Z    | 60  |
      | 2026-08-24T22:59:59Z    | 61  |

  @boundary @AC-6.1
  Scenario Outline: The browser's time zone does not change age, label or visibility
    Given today in WAT is 2026-10-24 and the current instant is 2026-10-24T00:30:00+01:00
    And the ranked Job Posting "Senior Frontend Engineer at Acme" has posted date 2026-09-23T00:30:00+01:00
    When the Candidate opens the All tab in a browser set to the time zone "<zone>"
    Then the posting is listed with the label "Posted 31 days ago"

    Examples:
      | zone                |
      | Africa/Lagos        |
      | America/Los_Angeles |
      | Pacific/Kiritimati  |
      | UTC                 |

  @happy @AC-6.1
  Scenario: Age is computed by the server and returned with the posting
    Given today in WAT is 2026-10-24
    And a ranked Job Posting has posted date 2026-09-14 WAT
    When the Job Postings list is requested with tab "all"
    Then the posting carries its age in days 40, computed by the server

  # ── Age label (AC-6.3) ──────────────────────────────────────

  @happy @AC-6.3
  Scenario Outline: An aged posting shows its label on the row, the card and the detail page
    Given today in WAT is 2026-10-24
    And the ranked Job Posting "Senior Frontend Engineer at Acme" has posted date 2026-09-09 WAT with basis "<basis>"
    When the Candidate views <place>
    Then it shows the label "<label>"

    Examples:
      | basis     | place                                  | label               |
      | published | the All tab row at 1280 px width       | Posted 45 days ago  |
      | published | the All tab card at 375 px width       | Posted 45 days ago  |
      | published | the posting's detail page              | Posted 45 days ago  |
      | updated   | the All tab row at 1280 px width       | Updated 45 days ago |
      | updated   | the All tab card at 375 px width       | Updated 45 days ago |
      | updated   | the posting's detail page              | Updated 45 days ago |

  @happy @AC-6.3
  Scenario Outline: The age label shows on every tab where the posting is listed
    Given today in WAT is 2026-10-24
    And the Job Posting "Senior Frontend Engineer at Acme" posted 2026-09-09 WAT has status "<status>"
    When the Candidate opens the "<tab>" tab
    Then its row shows the label "Posted 45 days ago"

    Examples:
      | status  | tab                  |
      | ranked  | Ranked               |
      | skipped | Skipped and excluded |
      | ranked  | All                  |

  @boundary @AC-6.3
  Scenario: Age 30 shows no label on the row or card
    Given today in WAT is 2026-10-24
    And the ranked Job Posting "Senior Frontend Engineer at Acme" has posted date 2026-09-24 WAT
    When the Candidate views the All tab row and the All tab card at 375 px width
    Then neither shows an age label

  @happy @AC-6.3
  Scenario: The age label is text, not colour alone
    Given today in WAT is 2026-10-24
    And the ranked Job Posting "Senior Frontend Engineer at Acme" has posted date 2026-09-09 WAT
    When the Candidate views the All tab with colours removed or with a screen reader
    Then the label "Posted 45 days ago" is still conveyed as text

  # ── Detail page date (AC-6.4) ───────────────────────────────

  @happy @AC-6.4
  Scenario Outline: The detail page of every dated posting shows its posted date as a WAT calendar date
    Given today in WAT is 2026-10-24
    And the Job Posting "Senior Frontend Engineer at Acme" has posted date <posted instant> with basis "<basis>"
    When the Candidate opens the posting's detail page
    Then it shows the WAT calendar date <WAT date> for when it was <verb>

    Examples:
      | posted instant          | basis     | WAT date    | verb    |
      | 2026-10-24T08:00:00Z    | published | 24 Oct 2026 | posted  |
      | 2026-10-23T23:30:00Z    | published | 24 Oct 2026 | posted  |
      | 2026-10-23T22:30:00Z    | published | 23 Oct 2026 | posted  |
      | 2026-09-24T10:00:00Z    | updated   | 24 Sep 2026 | updated |
      | 2026-08-01T10:00:00Z    | published | 1 Aug 2026  | posted  |

  @happy @AC-6.4 @AC-3.8
  Scenario: A hidden over-60-day posting's detail page still shows its posted date
    Given today in WAT is 2026-10-24
    And the Job Posting "Staff Frontend at Umbrella" has posted date 2026-08-01T10:00:00Z
    When the Candidate opens the posting's detail page by direct link
    Then it shows the WAT calendar date "1 Aug 2026"
    And it shows the hidden notice for "posted more than 60 days ago"

  @sad @AC-6.4
  Scenario: An undated posting's detail page shows no posted date
    Given the Job Posting "Senior Frontend Engineer at Contoso" has no posted date
    When the Candidate opens the posting's detail page by direct link
    Then it shows no posted date
    And it shows the hidden notice for "no posted date"

  # ── Recompute on every read (AC-6.5) ────────────────────────

  @happy @AC-6.5
  Scenario: A posting gains its label when WAT day 31 starts, with no job run
    Given the ranked Job Posting "Senior Frontend Engineer at Acme" has posted date 2026-09-24 WAT
    And no scheduled job runs between the two page loads
    When the Candidate opens the All tab at 2026-10-24T23:59:00+01:00
    Then its row shows no age label
    When the Candidate opens the All tab at 2026-10-25T00:00:00+01:00
    Then its row shows the label "Posted 31 days ago"

  @happy @AC-6.5
  Scenario: A posting leaves the board when WAT day 61 starts, with no job run
    Given the ranked Job Posting "Senior Frontend Engineer at Acme" has posted date 2026-08-25 WAT
    And no scheduled job runs between the two page loads
    When the Candidate opens the Ranked tab at 2026-10-24T23:59:00+01:00
    Then "Senior Frontend Engineer at Acme" is listed with the label "Posted 60 days ago"
    When the Candidate opens the Ranked tab at 2026-10-25T00:00:00+01:00
    Then "Senior Frontend Engineer at Acme" is not listed
    And its status is still "ranked"

  @happy @AC-6.5
  Scenario: Ageing past 60 days writes nothing to the posting
    Given the ranked Job Posting "Senior Frontend Engineer at Acme" has posted date 2026-08-25 WAT
    And every column of that posting is recorded at 2026-10-24
    When today in WAT becomes 2026-10-25 and the Candidate loads the Ranked tab
    Then every column of that posting equals the recorded values

  @happy @AC-6.5
  Scenario: No scheduled job exists for posting age
    Given the worker's scheduled jobs after this epic
    Then none recomputes posting age or visibility at midnight

  # ── Older-than-60 hidden counts (AC-6.2 with AC-3.4) ────────

  @happy @AC-6.2 @AC-3.4
  Scenario: Over-60-day postings are counted under "older than 60 days"
    Given today in WAT is 2026-10-24
    And 3 ranked Job Postings with posted date 2026-08-24 WAT are stored
    And 2 ranked Job Postings with posted date 2026-08-25 WAT are stored
    When the Job Postings list is requested with tab "ranked"
    Then the hidden count for older than 60 days is 3
    And "totalCount" is 2

  @happy @AC-6.2 @AC-5.3
  Scenario: An updated-basis date over 60 days old hides the posting too
    Given today in WAT is 2026-10-24
    And the ranked Job Posting "Senior Frontend Engineer at Acme" has posted date 2026-08-01 WAT with basis "updated"
    When the Candidate opens the Ranked tab
    Then "Senior Frontend Engineer at Acme" is not listed

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   19  (19 automated, 0 @manual) — 8 Scenario Outlines
# Path coverage:     happy, sad, boundary
# Gaps:              None. Detail date format "24 Oct 2026" follows formatWatDate (copy-deck B2).
# ─────────────────────────────────────────────────────────────────────
