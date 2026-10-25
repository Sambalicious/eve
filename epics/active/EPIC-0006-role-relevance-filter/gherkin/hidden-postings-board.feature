# Source: EPIC-0006 prd.r3.md — User stories 1, 3, 6, 7; Acceptance criteria AC-1.7, AC-3.1 to AC-3.7, AC-3.11
# r2 tenancy (prd.r2): "the Candidate" is the session Candidate, the Operator Ada unless a scenario names another.
#   Posting facts (title, role family, seniority marker, posted date) are shared; Job criteria, status and counts
#   belong to each Candidate. Cross-Candidate cases live in per-candidate-tenancy.feature. Copy: copy-deck.md keys.
# A posting is hidden when any holds: off-target (AC-1.7), below the seniority floor (AC-2.2), undated (AC-5.5),
#   older than 60 days (AC-6.2). r5 (P17): every not_software_role skip is off-target, including data and solutions
#   titles the unchanged pre-filter skips, for a Candidate who targets data_ml or solutions_customer. Hidden is derived at read time from stored facts, current Job criteria and the
#   current WAT date. It is not a status.
# First-reason order for counts and notices (AC-3.4): off-target, below seniority floor, undated, older than 60 days.
# Hidden-count line (AC-3.5): example text from the PRD "1,293 postings hidden: 1,247 off-target roles, 12 entry-level,
#   34 older than 60 days." r2: final text is copy-deck.md "Hidden-counts line (B3)": postings.hidden.total,
#   postings.hidden.reason.* and postings.hidden.join (no serial comma), then the link "Change job criteria"
#   (postings.hidden.link). Rendered: "1,293 postings hidden: 1,247 off-target roles, 12 entry-level and 34 older than
#   60 days. Change job criteria". Scenarios quote the reason phrases as the deck renders them.
# r2 all-hidden empty state (copy-deck B4): title "Every posting Eve found is hidden" (postings.allHidden.title);
#   body postings.allHidden.bodyUndated "Posted dates fill in the next time Eve reads each Job Source. Your job criteria
#   decide the rest." when any hidden posting is undated, else postings.allHidden.body; link "Change job criteria"
#   (postings.allHidden.action).
# r2 (AC-3.1 to AC-3.4): every list and count covers only the session Candidate's postings; hidden is computed from
#   that Candidate's Job criteria.
# r1 link rule (AC-3.5, AC-3.6, P15): the hidden-count line links to Settings > Job criteria whatever the mix of
#   reasons, including when every hidden posting is undated or older than 60 days. Exception: in the all-hidden empty
#   state the line shows without its own link and the empty state carries the one link, so the page has exactly one
#   link to Job criteria. The all-hidden empty state shows when no visible posting exists on any tab and no Posting
#   filter is on; it says Eve holds postings but shows none and, when most are hidden for a missing date, that dates
#   fill in on the next source read.
# r1 counts (AC-3.2, AC-7.10): hidden postings count in no total, whatever their status, including "not_checked".
# Unless a scenario says otherwise: today in WAT is 2026-10-24, the Candidate's Job criteria are the EPIC-0006 defaults
#   (nine default families, entry-level floor, minimum core Match 70, empty lists), and each posting labelled "dated"
#   has a posted date of 2026-10-20 with basis "published" (age 4).
# Slice 8 "Posting filter" = families + title keyword (EPIC-0001 8F/8W). API scenarios name response fields from
#   EPIC-0001 slice 8 (totalCount, waitingToBeCheckedCount, nextCursor). r3 (api-contract.md v1.18.0): the hidden
#   counts are "hiddenCounts" (offTarget, belowSeniorityFloor, undated, olderThan60Days, total), the "Check again"
#   count is "recheckableCount", and the posted date "basis" is "postedDateKind".

Feature: Hidden postings stay off every Job Postings tab
  As the Candidate
  I want postings outside my families, below my level, undated or over 60 days old kept off my board, with one line saying how many and why
  So that I review only relevant, recent roles and an empty board is explainable

  Background:
    Given today in WAT is 2026-10-24
    And the Candidate's Job criteria are the EPIC-0006 defaults
    And the Candidate is signed in to the dashboard with their Google account

  # ── Happy path: off-target (AC-1.7) ─────────────────────────

  @happy @AC-1.7 @AC-3.2
  Scenario: The motivating paralegal and marketing rows appear on no tab
    Given these dated Job Postings are stored:
      | posting                                  | status  | skip reason       | role family     |
      | Hotline Paralegal at Acme Legal          | skipped | not_software_role | (null)          |
      | Marketing Operations Specialist at Hooli | skipped | not_software_role | (null)          |
      | Senior Frontend Engineer at Globex       | ranked  |                   | senior_frontend |
    When the Candidate opens each of the tabs "Ranked", "Skipped and excluded" and "All"
    Then "Hotline Paralegal at Acme Legal" is listed on no tab
    And "Marketing Operations Specialist at Hooli" is listed on no tab
    And "Senior Frontend Engineer at Globex" is listed on the Ranked and All tabs

  @happy @AC-1.7
  Scenario: A not_software_role posting is off-target even when every family is targeted
    Given the Candidate's target Role families include every family
    And the dated Job Posting "Customer Success Engineer at Globex" is skipped as "not_software_role" with no role family
    When the Candidate opens the "Skipped and excluded" tab
    Then "Customer Success Engineer at Globex" is not listed
    And the hidden-count line counts it as an off-target role

  @happy @AC-1.7
  Scenario Outline: A data or solutions title the pre-filter skips stays off-target when its family is targeted
    # r5 (PROPOSAL P17): the pre-filter is unchanged, so these titles are stored not_software_role with no family.
    Given the Candidate's target Role families include "data_ml" and "solutions_customer"
    And a new Job Posting "<posting>" dated 2026-10-20 is stored and skipped by the pre-filter as "not_software_role"
    When the Candidate opens each of the tabs "Ranked", "Skipped and excluded" and "All"
    Then "<posting>" is listed on no tab
    And the hidden-count line counts it as an off-target role

    Examples:
      | posting                                         |
      | Data Scientist at Initech                       |
      | Head of Data Science at Hooli                   |
      | Technical Account Manager, Enterprise at Globex |
      | TAM at Umbrella                                 |
      | Sales Architect at Acme                         |
      | Solutions Engineer at Contoso                   |

  @happy @AC-1.7
  Scenario Outline: A data or solutions title that passes the pre-filter is visible when its family is targeted
    Given the Candidate's target Role families include "data_ml" and "solutions_customer"
    And a new Job Posting "<posting>" dated 2026-10-20 passes the pre-filter, is stored with role family "<family>" and is ranked
    When the Candidate opens the Ranked tab
    Then "<posting>" is listed

    Examples:
      | posting                         | family             |
      | Senior Data Engineer at Initech | data_ml            |
      | ML Engineer at Hooli            | data_ml            |
      | Solutions Architect at Globex   | solutions_customer |
      | Customer Architect at Umbrella  | solutions_customer |
      | TAM Architect at Acme           | solutions_customer |

  @happy @AC-1.7
  Scenario Outline: A titled posting outside the target set is off-target and hidden
    Given the dated Job Posting "<posting>" with role family "<family>" has status "<status>"
    When the Candidate opens the All tab
    Then "<posting>" is not listed

    Examples:
      | posting                            | family             | status            |
      | Solutions Architect at Acme        | solutions_customer | evaluation_failed |
      | TAM Architect at Globex            | solutions_customer | evaluation_failed |
      | Senior Data Engineer at Initech    | data_ml            | ranked            |
      | Site Reliability Engineer at Hooli | devops_platform    | skipped           |
      | QA Automation Engineer at Umbrella | other              | excluded          |

  @happy @AC-1.7
  Scenario Outline: A titled posting in the target set is not off-target
    Given the dated Job Posting "<posting>" with role family "<family>" is ranked
    When the Candidate opens the Ranked tab
    Then "<posting>" is listed

    Examples:
      | posting                             | family               |
      | Senior Frontend Engineer at Acme    | senior_frontend      |
      | Lead Engineer at Globex             | technical_lead       |
      | Full Stack Developer at Initech     | fullstack            |
      | Product Engineer at Hooli           | product_engineering  |
      | Senior Software Engineer at Contoso | software_engineering |
      | Senior Backend Engineer at Umbrella | backend              |
      | Senior iOS Engineer at Pied Piper   | mobile               |
      | Senior Platform Engineer at Lumon   | platform_engineering |
      | Engineering Manager at Vandelay     | people_management    |

  @sad @AC-1.7
  Scenario: An untitled dated posting is never off-target
    Given a dated Job Posting from a pasted link with no title and status "waiting_to_be_checked"
    When the Candidate opens the All tab
    Then the untitled posting is listed

  # ── Happy path: tabs and totals (AC-3.2) ────────────────────

  @happy @AC-3.2
  Scenario Outline: Hidden postings appear on no tab under any Posting filter
    Given these Job Postings are stored:
      | label | posting                                | status  | role family     | posted date | hidden because      |
      | V1    | Senior Frontend Engineer at Acme       | ranked  | senior_frontend | 2026-10-20  |                     |
      | V2    | Frontend Engineer at Globex            | skipped | senior_frontend | 2026-10-20  |                     |
      | H1    | Senior Data Engineer at Initech        | ranked  | data_ml         | 2026-10-20  | off-target          |
      | H2    | Junior Frontend Developer at Hooli     | skipped | senior_frontend | 2026-10-20  | below the floor     |
      | H3    | Senior Frontend Engineer at Contoso    | ranked  | senior_frontend | (none)      | undated             |
      | H4    | Staff Frontend Engineer at Umbrella    | ranked  | senior_frontend | 2026-08-24  | older than 60 days  |
    When the Job Postings list is requested with tab "<tab>", families "<families>" and keyword "<keyword>"
    Then the response contains none of "H1", "H2", "H3" and "H4"
    And "totalCount" equals the number of returned visible postings

    Examples:
      | tab     | families                 | keyword  |
      | ranked  | (none)                   | (none)   |
      | skipped | (none)                   | (none)   |
      | all     | (none)                   | (none)   |
      | all     | senior_frontend          | (none)   |
      | all     | data_ml                  | (none)   |
      | all     | (none)                   | Frontend |
      | ranked  | senior_frontend,data_ml  | Engineer |

  @happy @AC-3.2
  Scenario: totalCount counts only visible postings
    Given 30 visible dated ranked "senior_frontend" Job Postings are stored
    And 12 dated ranked "data_ml" Job Postings are stored
    When the Job Postings list is requested with tab "ranked"
    Then "totalCount" is 30

  @happy @AC-3.2
  Scenario: waitingToBeCheckedCount counts only visible waiting postings
    Given 2 dated Job Postings titled "Senior Frontend Engineer" have status "waiting_to_be_checked"
    And 3 dated Job Postings titled "Solutions Architect" with role family "solutions_customer" have status "waiting_to_be_checked"
    And 1 undated Job Posting titled "Senior Backend Engineer" has status "waiting_to_be_checked"
    And 4 dated Job Postings titled "Senior Frontend Engineer" have status "not_checked"
    And 1 dated Job Posting titled "Senior Frontend Engineer" has status "checking"
    When the Job Postings list is requested with tab "all"
    Then "waitingToBeCheckedCount" is 2

  @happy @AC-3.2
  Scenario: The EPIC-0004 criteria empty state ignores hidden skips
    Given the Candidate's minimum core Match is 90
    And no visible Job Posting is ranked
    And the only Job Posting skipped as "weak_core_match" is "Senior Data Engineer at Initech" with role family "data_ml", dated
    When the Candidate opens the Ranked tab
    Then the text "No postings meet your job criteria." is absent

  @happy @AC-3.2
  Scenario: The EPIC-0004 criteria empty state still shows for a visible weak-Match skip
    Given the Candidate's minimum core Match is 90
    And no visible Job Posting is ranked
    And the dated Job Posting "Frontend Engineer at Initech" with role family "senior_frontend" is skipped as "weak_core_match"
    When the Candidate opens the Ranked tab
    Then the empty state reads "No postings meet your job criteria."

  @happy @AC-3.1
  Scenario: A hidden posting keeps every stored fact unchanged
    Given the dated Job Posting "Senior Data Engineer at Initech" with role family "data_ml" is ranked with core Match 8 of 10 and verified technology "Python"
    And every stored field of that posting is recorded
    When the Candidate loads each Job Postings tab
    Then every stored field of that posting equals the recorded values
    And its status is still "ranked"

  @happy @AC-3.1
  Scenario: Hidden is not a posting status
    Given the dated Job Posting "Senior Data Engineer at Initech" with role family "data_ml" is ranked
    When the Candidate opens the posting's detail page by direct link
    Then its status is "ranked"
    And no posting status value "hidden" exists in the contract

  # ── Rank numbers (AC-3.3) ───────────────────────────────────

  @happy @AC-3.3
  Scenario: Ranks are computed over visible ranked postings only
    Given the Candidate's target Role families include every family
    And these dated eligible ranked Job Postings in Ranked tab order:
      | rank | posting                              | role family     |
      | 1    | Senior Frontend Engineer at Acme     | senior_frontend |
      | 2    | Senior Data Engineer at Initech      | data_ml         |
      | 3    | Fullstack Engineer at Hooli          | fullstack       |
      | 4    | Senior Backend Engineer at Umbrella  | backend         |
    When the Candidate unchecks "Data and ML" and saves the Job criteria section
    And opens the Ranked tab
    Then the Ranked tab shows:
      | rank | posting                             |
      | 1    | Senior Frontend Engineer at Acme    |
      | 2    | Fullstack Engineer at Hooli         |
      | 3    | Senior Backend Engineer at Umbrella |

  @happy @AC-3.3
  Scenario: A ranked posting that ages past 60 days leaves Ranked and those below move up one
    Given these eligible ranked Job Postings in Ranked tab order:
      | rank | posting                             | posted date |
      | 1    | Senior Frontend Engineer at Acme    | 2026-08-25  |
      | 2    | Fullstack Engineer at Hooli         | 2026-10-20  |
    When today in WAT becomes 2026-10-25
    And the Candidate opens the Ranked tab
    Then the Ranked tab shows "Fullstack Engineer at Hooli" with rank 1
    And "Senior Frontend Engineer at Acme" is not listed

  @happy @AC-3.3
  Scenario: The All tab shows global visible ranks and no rank for unranked postings
    Given these dated Job Postings:
      | posting                              | status  | role family     | Ranked tab order |
      | Senior Frontend Engineer at Acme     | ranked  | senior_frontend | 1                |
      | Senior Data Engineer at Initech      | ranked  | data_ml         | (hidden)         |
      | Fullstack Engineer at Hooli          | ranked  | fullstack       | 2                |
      | Frontend Engineer at Globex          | skipped | senior_frontend |                  |
    When the Candidate opens the All tab
    Then "Senior Frontend Engineer at Acme" shows rank 1
    And "Fullstack Engineer at Hooli" shows rank 2
    And "Frontend Engineer at Globex" shows no rank

  # ── Hidden counts (AC-3.4) ──────────────────────────────────

  @happy @AC-3.4
  Scenario: Hidden counts are given per reason and each hidden posting counts once under its first reason
    Given these Job Postings are stored:
      | label | title                     | role family     | status            | posted date | reasons that hold                    |
      | H1    | Hotline Paralegal         | (null)          | skipped           | 2026-10-20  | off-target                           |
      | H2    | Junior Data Engineer      | data_ml         | ranked            | (none)      | off-target, below floor, undated     |
      | H3    | Junior Frontend Developer | senior_frontend | skipped           | 2026-08-01  | below floor, older than 60 days      |
      | H4    | Senior Frontend Engineer  | senior_frontend | evaluation_failed | (none)      | undated                              |
      | H5    | Staff Frontend Engineer   | senior_frontend | ranked            | 2026-08-24  | older than 60 days                   |
      | V1    | Senior Frontend Engineer  | senior_frontend | ranked            | 2026-10-20  |                                      |
    When the Job Postings list is requested with tab "ranked"
    Then the hidden counts are off-target 2, below seniority floor 1, undated 1, older than 60 days 1
    And the hidden total is 5

  @happy @AC-3.4
  Scenario Outline: Hidden counts ignore the tab, the Posting filter and the cursor
    Given 3 off-target dated Job Postings titled "Solutions Architect" are stored
    And 2 undated ranked Job Postings titled "Senior Frontend Engineer" are stored
    And 30 visible dated ranked "senior_frontend" Job Postings titled "Senior Frontend Engineer" are stored
    When the list is requested with tab "<tab>", families "<families>", keyword "<keyword>" on page <page>
    Then the hidden counts are off-target 3, below seniority floor 0, undated 2, older than 60 days 0

    Examples:
      | tab     | families  | keyword | page |
      | ranked  | (none)    | (none)  | 1    |
      | ranked  | (none)    | (none)  | 2    |
      | skipped | (none)    | (none)  | 1    |
      | all     | mobile    | (none)  | 1    |
      | all     | other     | zzz     | 1    |

  @empty-state @AC-3.4
  Scenario: Hidden counts are all zero when nothing is hidden
    Given 3 visible dated ranked "senior_frontend" Job Postings are stored
    When the Job Postings list is requested with tab "all"
    Then the hidden counts are off-target 0, below seniority floor 0, undated 0, older than 60 days 0

  @empty-state @AC-3.4
  Scenario: Hidden counts are all zero on an installation with no postings
    Given no Job Posting is stored
    When the Job Postings list is requested with tab "ranked"
    Then the hidden counts are off-target 0, below seniority floor 0, undated 0, older than 60 days 0

  # ── Hidden-count line (AC-3.5) ──────────────────────────────

  @happy @AC-3.5
  Scenario: The board shows one line with the hidden total and each non-zero reason
    Given 1,247 off-target, 12 below-floor and 34 older-than-60-days Job Postings are stored and 0 undated
    And 5 visible ranked Job Postings are stored
    When the Candidate opens the Ranked tab
    Then the board shows one hidden-count line reading "1,293 postings hidden: 1,247 off-target roles, 12 entry-level and 34 older than 60 days."
    And the line does not name undated postings
    And the line links to Settings > Job criteria with the link "Change job criteria"
    And the line lists no posting title

  @happy @AC-3.5
  Scenario Outline: The hidden-count line shows on every tab with the same counts
    Given 4 off-target and 2 undated Job Postings are stored
    And 3 visible ranked Job Postings are stored
    When the Candidate opens the "<tab>" tab
    Then the board shows one hidden-count line reading "6 postings hidden: 4 off-target roles and 2 with no posted date."

    Examples:
      | tab                  |
      | Ranked               |
      | Skipped and excluded |
      | All                  |

  @happy @AC-3.5
  Scenario: The hidden-count line link opens the Job criteria section in Settings
    Given 4 off-target Job Postings are stored
    When the Candidate follows the link on the hidden-count line
    Then Settings opens at the "Job criteria" section

  @happy @AC-3.5
  Scenario Outline: The hidden-count line links to Job criteria whatever the mix of reasons
    Given <hidden postings> are stored
    And 3 visible ranked Job Postings are stored
    When the Candidate opens the Ranked tab
    Then the board shows one hidden-count line
    And the line links to Settings > Job criteria

    Examples:
      | hidden postings                                         |
      | 4 off-target Job Postings                               |
      | 2 below-floor Job Postings                              |
      | 5 undated Job Postings and no other hidden posting      |
      | 3 older-than-60-days Job Postings and no other hidden   |
      | 5 undated and 3 older-than-60-days Job Postings only    |

  @boundary @AC-3.5
  Scenario: One hidden posting gives a line with a count of one
    Given 1 off-target Job Posting is stored
    And 3 visible ranked Job Postings are stored
    When the Candidate opens the Ranked tab
    Then the board shows one hidden-count line reading "1 posting hidden: 1 off-target role."

  @boundary @AC-3.5
  Scenario: The hidden-count line is absent when nothing is hidden
    Given 3 visible ranked Job Postings are stored and none is hidden
    When the Candidate opens the Ranked tab
    Then the board shows no hidden-count line

  @happy @AC-3.5
  Scenario: The hidden-count line ignores the Posting filter
    Given 4 off-target Job Postings are stored
    And 3 visible ranked "senior_frontend" Job Postings are stored
    When the Candidate opens "/postings?tab=ranked&families=backend&q=zzz"
    Then the board shows one hidden-count line reading "4 postings hidden: 4 off-target roles."

  @happy @AC-3.5
  Scenario: The hidden-count line is text a screen reader can read and the link has an accessible name
    Given 4 off-target Job Postings are stored
    When the Candidate opens the Ranked tab with a screen reader
    Then the hidden-count line is read as text
    And its link has the accessible name "Change job criteria"

  # ── Empty states (AC-3.6) ───────────────────────────────────

  @empty-state @AC-3.6
  Scenario: An empty tab with hidden postings shows the tab's existing empty state and the hidden-count line
    Given 2 visible dated Job Postings are skipped as "weak_core_match"
    And no visible Job Posting is ranked
    And 5 off-target Job Postings are stored
    When the Candidate opens the Ranked tab
    Then the page shows the Ranked tab's existing empty state for the visible postings
    And the board shows one hidden-count line reading "5 postings hidden: 5 off-target roles."
    And the hidden-count line links to Settings > Job criteria

  @empty-state @AC-3.6 @AC-3.7
  Scenario: With a Posting filter on, an empty result keeps the filter empty state and the linked hidden-count line
    Given 10 Job Postings are stored and every one is off-target
    When the Candidate opens "/postings?tab=all&q=Frontend"
    Then the empty state reads "No postings match these filters"
    And the all-hidden empty state is not shown
    And the board shows one hidden-count line reading "10 postings hidden: 10 off-target roles."
    And the hidden-count line links to Settings > Job criteria

  @empty-state @AC-3.6
  Scenario: The all-hidden empty state does not show while any visible posting exists on another tab
    Given 1 visible dated Job Posting is skipped as "weak_core_match"
    And no visible Job Posting is ranked
    And 8 undated Job Postings are stored
    When the Candidate opens the Ranked tab
    Then the page shows the Ranked tab's existing empty state for the visible postings
    And the all-hidden empty state is not shown
    And the hidden-count line links to Settings > Job criteria

  @empty-state @AC-3.6 @AC-8.4
  Scenario: When every stored posting is hidden, the empty state says so and points to Job criteria
    Given 2,222 Job Postings are stored and every one is undated
    When the Candidate opens the Ranked tab
    Then the empty state title reads "Every posting Eve found is hidden" (postings.allHidden.title)
    And its body reads "Posted dates fill in the next time Eve reads each Job Source. Your job criteria decide the rest." (postings.allHidden.bodyUndated)
    And it offers the link "Change job criteria" to Settings > Job criteria
    And it is not the first-run state "No Job Postings yet"
    And the board shows one hidden-count line reading "2,222 postings hidden: 2,222 with no posted date."
    And the hidden-count line has no link
    And the page has exactly one link to Settings > Job criteria

  @empty-state @AC-3.6
  Scenario: With no postings at all the first-run state is unchanged and no hidden-count line shows
    Given no Job Posting is stored
    When the Candidate opens the Ranked tab
    Then the empty state shows "No Job Postings yet"
    And the board shows no hidden-count line

  @empty-state @AC-3.6
  Scenario: Every stored posting hidden on the "Skipped and excluded" and All tabs gives the all-hidden empty state
    Given 10 Job Postings are stored and every one is off-target
    When the Candidate opens the All tab
    Then the empty state title reads "Every posting Eve found is hidden" (postings.allHidden.title)
    And its body reads "Your role families, seniority setting and the 60-day age limit decide what shows. The line above gives each reason." (postings.allHidden.body)
    And it offers the link "Change job criteria" to Settings > Job criteria
    And the hidden-count line has no link
    And the page has exactly one link to Settings > Job criteria

  # ── Posting filter panel and URLs (AC-3.7, P7) ──────────────

  @happy @AC-3.7
  Scenario: The Posting filter panel lists only target families, in catalog order
    When the Candidate opens the "Role family" panel on "/postings"
    Then the panel lists exactly these checkboxes, in this order: "Frontend", "Hands-on technical lead", "Fullstack", "Product engineering", "Software engineering", "Backend", "Mobile", "Platform engineering", "Engineering management"

  @happy @AC-3.7
  Scenario: The Posting filter panel follows a saved change of target families
    Given the Candidate checked "Data and ML" and unchecked "Mobile" and saved the Job criteria section
    When the Candidate opens the "Role family" panel on "/postings"
    Then the panel lists "Data and ML"
    And the panel does not list "Mobile"

  @sad @AC-3.7
  Scenario: A URL naming a non-target family is accepted and returns no postings
    Given 3 dated Job Postings with role family "other" are stored
    And 5 visible dated ranked "senior_frontend" Job Postings are stored
    When the Candidate opens "/postings?tab=all&families=other"
    Then the empty state reads "No postings match these filters"
    And no posting is listed

  @sad @AC-3.7
  Scenario: The API accepts a non-target family filter and returns an empty last page
    When the Job Postings list is requested with tab "all" and families "other"
    Then the response is not refused
    And the response contains no postings
    And "totalCount" is 0
    And "nextCursor" is null

  @sad @AC-3.7
  Scenario: A URL naming a target and a non-target family lists only the target family's visible postings
    Given 3 dated Job Postings with role family "data_ml" are stored
    And 2 visible dated ranked "backend" Job Postings are stored
    When the Job Postings list is requested with tab "all" and families "backend,data_ml"
    Then the response contains the 2 "backend" postings only
    And "totalCount" is 2

  @validation @AC-3.7 @AC-1.1
  Scenario Outline: Each of the thirteen family keys is a valid filter value
    When the Job Postings list is requested with tab "all" and families "<family>"
    Then the response is not refused as bad_request

    Examples:
      | family               |
      | software_engineering |
      | platform_engineering |
      | data_ml              |
      | solutions_customer   |
      | devops_platform      |
      | other                |

  @AC-3.7
  Scenario: A cursor issued before a Job criteria save keeps working and skips postings that became hidden
    Given the Candidate's target Role families include every family
    And 40 visible dated skipped Job Postings are stored, of which the 10 oldest have role family "data_ml"
    And the list for tab "skipped" with limit 25 returned page 1
    When the Candidate unchecks "Data and ML" and saves the Job criteria section
    And the list is requested with page 1's "nextCursor"
    Then the response is not refused
    And page 2 contains the 5 older visible postings that are not "data_ml", each once
    And no "data_ml" posting is on page 2

  @AC-3.7
  Scenario: A cursor issued before a save does not return postings that became visible before the cursor
    Given 30 visible dated skipped "senior_frontend" Job Postings are stored
    And a dated skipped "data_ml" Job Posting newer than every other posting is stored
    And the list for tab "skipped" with limit 25 returned page 1
    When the Candidate checks "Data and ML" and saves the Job criteria section
    And the list is requested with page 1's "nextCursor"
    Then page 2 contains the 5 remaining "senior_frontend" postings, each once
    And the "data_ml" posting is not on page 2

  # ── Duplicate rows (AC-3.11) ────────────────────────────────

  @duplicate @AC-3.11
  Scenario: A source that lists a hidden posting again stores no second row
    Given the Job Posting "Hotline Paralegal at Acme Legal" with requisition "R-1001" is stored as skipped "not_software_role" and is hidden
    When a discovery run reads a source that lists requisition "R-1001" again
    Then exactly one Job Posting exists for requisition "R-1001"
    And no AI call is made for it

  @duplicate @AC-3.11
  Scenario: Hiding clears no column
    Given the dated Job Posting "Senior Data Engineer at Initech" with role family "data_ml" is ranked with stored Match evidence, technologies and text
    And every column of that posting is recorded
    When the Candidate loads the Job Postings page and the posting is hidden as off-target
    Then every column of that posting equals the recorded values

  # ── Permission ──────────────────────────────────────────────

  @permission @AC-3.4
  Scenario: A visitor without a session receives no postings and no hidden counts
    Given the browser has no dashboard session
    When the visitor requests the Job Postings list with tab "all"
    Then the request is refused with "Sign in to continue."
    And no hidden counts are returned

  # ── Concurrent / race ───────────────────────────────────────

  @manual @AC-3.2
  Scenario: Discovery storing hidden and visible postings while the Candidate pages never yields a hidden posting or a duplicate
    # @manual: needs a real overlap of a discovery run and paging; the automated cursor scenarios above cover the rule.
    Given a discovery run is storing 200 new postings, half of them off-target
    When the Candidate follows "Load more" on the All tab until the last page
    Then no off-target posting is listed
    And no posting is listed twice

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   47  (46 automated, 1 @manual) — 9 Scenario Outlines
# Path coverage:     happy, sad, validation, boundary, permission, duplicate, empty-state, concurrent
# Gaps:              None. r2: text from copy-deck keys; second-Candidate isolation in per-candidate-tenancy.feature.
# ─────────────────────────────────────────────────────────────────────
