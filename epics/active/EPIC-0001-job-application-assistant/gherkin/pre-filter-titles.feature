# Source: prd-slice-08-postings-paging-filter.md (slice 8 addendum to prd.r4.md,
#     sha256 b0b6918da857fc7c8b8e25ab268a136eebe4f4cfe77769fad59694f919da85df).
#     User story 6. Acceptance criteria 8S.1 to 8S.6. Decisions D8-13 to D8-15.
# Relation to discovery.feature and eligibility.feature: the pre-filter still runs before any AI cost, and
#     unknown titles still pass. "skipped" means status "skipped" with skip reason "not_software_role",
#     no role family, and no AI call. "passes" means the posting goes on to evaluation as before.
# The Candidate-facing line for this reason is the existing one in the dashboard
#     ("Skipped: not a software engineering role."); slice 8 does not change it.
# Every scenario is independent: it states its own data.

@slice-8
Feature: Pre-filter skips sales, support, solutions and field engineer titles
  As the Candidate
  I want sales, support, customer, solutions and field engineer roles skipped before evaluation
  So that they cost no AI call and stay out of my Ranked tab

  # ── Happy path: the title table (8S.4) ──────────────────────

  @happy @ac-8S.1 @ac-8S.2 @ac-8S.4
  Scenario Outline: Titles give the pre-filter result shown
    Given a newly discovered Job Posting titled "<title>"
    When the pre-filter checks the posting
    Then the posting <result>

    Examples: Skipped
      | title                            | result  |
      | Sales Engineer                   | is skipped as "not_software_role" |
      | Senior Sales Engineer, EMEA      | is skipped as "not_software_role" |
      | Sales Engineering Manager        | is skipped as "not_software_role" |
      | Pre-Sales Engineer               | is skipped as "not_software_role" |
      | Presales Engineer                | is skipped as "not_software_role" |
      | Support Engineer                 | is skipped as "not_software_role" |
      | Technical Support Engineer       | is skipped as "not_software_role" |
      | Customer Support Engineer        | is skipped as "not_software_role" |
      | Customer Success Engineer        | is skipped as "not_software_role" |
      | Customer Engineer                | is skipped as "not_software_role" |
      | Solutions Engineer               | is skipped as "not_software_role" |
      | Solution Engineer                | is skipped as "not_software_role" |
      | Field Engineer                   | is skipped as "not_software_role" |
      | Field Applications Engineer      | is skipped as "not_software_role" |
      | HR Business Partner, Engineering | is skipped as "not_software_role" |
      | Head of HR                       | is skipped as "not_software_role" |
      | HR                               | is skipped as "not_software_role" |

    Examples: Passes
      | title                                     | result |
      | Software Engineer, HR Tech                | passes |
      | Software Engineer, Sales Platform         | passes |
      | Frontend Engineer, Customer Support Tools | passes |
      | Salesforce Developer                      | passes |
      | Forward Deployed Engineer                 | passes |
      | Implementation Engineer                   | passes |
      | Solutions Architect                       | passes |
      | Senior Frontend Engineer                  | passes |

  @happy @ac-8S.1
  Scenario Outline: Every listed phrase is skipped, after folding
    Given a newly discovered Job Posting titled "<title>"
    When the pre-filter checks the posting
    Then the posting is skipped as "not_software_role"

    Examples:
      | title                              |
      | Pre Sales Engineer                 |
      | Support Engineering Lead           |
      | Solutions Engineering Manager      |
      | Field Application Engineer         |
      | SALES ENGINEER                     |
      | Sales Engineer (Remote, Lagos)     |
      | Senior Support Engineer – APAC     |
      | Ingénieur Sales Engineer           |
      | Pre‐Sales Engineer                 |
      | Customer   Success   Engineer      |

  # ── HR whole-word fix (8S.2, D8-14) ─────────────────────────

  @sad @ac-8S.2
  Scenario Outline: "hr" and "human resources" match as whole words
    Given a newly discovered Job Posting titled "<title>"
    When the pre-filter checks the posting
    Then the posting <result>

    Examples:
      | title                                | result                             |
      | Head of HR, Engineering              | is skipped as "not_software_role"  |
      | HR Engineering Partner               | is skipped as "not_software_role"  |
      | Engineering HR Lead                  | is skipped as "not_software_role"  |
      | Human Resources Engineering Manager  | is skipped as "not_software_role"  |
      | HR Systems Developer                 | passes                             |
      | Human Resources Software Engineer    | passes                             |
      | Senior Engineer (HR)                 | passes                             |
      | HR, Web Platform                     | is skipped as "not_software_role"  |
      | Chrome Web Architect                 | passes                             |
      | Three.js Web Specialist              | passes                             |

  # ── Unchanged pre-filter behaviour (8S.3) ───────────────────

  @happy @ac-8S.3
  Scenario Outline: Other pre-filter rules behave as before slice 8
    Given a newly discovered Job Posting titled <title>
    When the pre-filter checks the posting
    Then the posting <result>

    Examples:
      | title                         | result                            |
      | "Senior Product Designer"     | is skipped as "not_software_role" |
      | "Account Executive"           | is skipped as "not_software_role" |
      | "Technical Recruiter"         | is skipped as "not_software_role" |
      | "Marketing Manager"           | is skipped as "not_software_role" |
      | "Registered Nurse"            | is skipped as "not_software_role" |
      | "Office Manager"              | is skipped as "not_software_role" |
      | "Backend Developer"           | passes                            |
      | "DevOps Engineer"             | passes                            |
      | "Site Reliability Engineer"   | passes                            |
      | "Staff Software Architect"    | passes                            |
      | null                          | passes                            |
      | ""                            | passes                            |
      | "   "                         | passes                            |

  # ── Cost and display (8S.6) ─────────────────────────────────

  @happy @ac-8S.6
  Scenario: A posting skipped by the new rules makes no AI call and has no role family
    Given the Career Profile is approved
    And the enabled Job Source "Acme Payments careers board" lists a posting "Solutions Engineer"
    When the assistant runs discovery
    Then a Job Posting "Solutions Engineer" is stored with status "skipped" and skip reason "not_software_role"
    And no AI call is made for it
    And its role family is null

  @happy @ac-8S.6
  Scenario: A posting skipped by the new rules shows on the Skipped and excluded tab with the existing reason
    Given the Candidate is signed in to the dashboard with their Google account
    And a newly discovered Job Posting "Customer Success Engineer at Globex" was skipped by the pre-filter
    When the Candidate opens the "Skipped and excluded" tab of Job Postings
    Then "Customer Success Engineer at Globex" is listed with "Skipped: not a software engineering role."
    And it is not listed on the Ranked tab

  @happy @ac-8S.5 @ac-8S.6
  Scenario: A pasted link to a sales engineer posting is skipped by the same rules
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate pastes the link "https://jobs.lever.co/globex/sales-eng-1" whose posting title is "Sales Engineer"
    Then the Job Posting is stored with status "skipped" and skip reason "not_software_role"
    And no AI call is made for it

  # ── New postings only (8S.5, D8-15) ─────────────────────────

  @sad @ac-8S.5
  Scenario: A stored ranked Sales Engineer stays ranked
    Given a Job Posting "Sales Engineer at Initech" was stored before slice 8 with status "ranked" and rank 6
    When slice 8 is deployed and its reclassification runs
    Then "Sales Engineer at Initech" still has status "ranked"
    And its rank is still 6

  @sad @ac-8S.5
  Scenario: Stored postings keep their status and skip reason after the change
    Given these Job Postings were stored before slice 8:
      | title                           | status   | skip reason      |
      | Support Engineer at Acme        | ranked   |                  |
      | Head of HR, Engineering at Hooli| skipped  | weak_core_match  |
      | Solutions Engineer at Umbrella  | excluded | violated_rule    |
    When slice 8 is deployed and discovery runs the next morning
    Then each posting keeps its stored status and skip reason
    And none of them is evaluated again

  @duplicate @ac-8S.5
  Scenario: A stored posting found again by discovery is not re-checked by the new rules
    Given a Job Posting "Support Engineer at Acme" with requisition ID "R-88" was stored before slice 8 with status "ranked"
    When discovery finds the same requisition "R-88" again after slice 8
    Then no second Job Posting is stored
    And "Support Engineer at Acme" still has status "ranked"

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-8S.6
  Scenario: A discovery run that finds only sales and support titles ranks nothing and spends nothing
    Given the Career Profile is approved
    And the enabled Job Sources list only "Sales Engineer", "Support Engineer" and "Field Engineer"
    When the assistant runs discovery
    Then 3 Job Postings are stored as skipped with reason "not_software_role"
    And no AI call is made
    And the Ranked tab has no new posting

# ── TL;DR ────────────────────────────────────────────────────────────
# Slice 8 coverage table (AC to scenario) and totals: see the SUMMARY at the end of
# postings-paging-and-filter.feature.
# Scenarios in this file: 11. Gaps: none for its ACs.
# ─────────────────────────────────────────────────────────────────────
