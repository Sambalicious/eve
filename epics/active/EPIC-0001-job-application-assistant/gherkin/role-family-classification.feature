# Source: prd-slice-08-postings-paging-filter.md (slice 8 addendum to prd.r4.md,
#     sha256 b0b6918da857fc7c8b8e25ab268a136eebe4f4cfe77769fad59694f919da85df).
#     User stories 4 and 5. Acceptance criteria 8R.1 to 8R.6 and 8M.1 to 8M.6. Display labels (8R.7) are
#     asserted in postings-page-filter.feature. Decisions D8-8 to D8-12.
# Relation to match-and-ranking.feature: AC 4.11 and 4.12 are unchanged. The five existing families keep
#     their rules, order and tiers. Classification examples use empty core responsibilities unless a
#     scenario names duties, as the PRD's 8R.6 table was checked that way.
# Family keys are contract values. "the classifier" is the deterministic backend rule (no AI call).
# Every scenario is independent: it states its own data.

@slice-8
Feature: Backend, mobile, and DevOps and platform role families
  As the Candidate
  I want backend, mobile, and DevOps and platform roles labelled as such, for new and stored postings
  So that the family filter and labels mean something for those roles, while ranks stay exactly as they are

  # ── Happy path: the classification table (8R.6) ─────────────

  @happy @ac-8R.3 @ac-8R.5 @ac-8R.6
  Scenario Outline: Titles classify into the family the precedence rules give
    Given a Job Posting titled "<title>" with no core responsibilities
    When the classifier assigns its role family
    Then the role family is "<family>"

    Examples: New families
      | title                          | family          |
      | Senior Backend Engineer        | backend         |
      | Back-End Developer             | backend         |
      | Server-Side Engineer (Node.js) | backend         |
      | Lead Backend Engineer          | backend         |
      | iOS Engineer                   | mobile          |
      | Senior Android Developer       | mobile          |
      | Flutter Developer              | mobile          |
      | Mobile Backend Engineer        | mobile          |
      | Site Reliability Engineer      | devops_platform |
      | SRE                            | devops_platform |
      | DevOps Engineer                | devops_platform |
      | Platform Engineer              | devops_platform |
      | Infrastructure Engineer        | devops_platform |
      | Cloud Engineer                 | devops_platform |
      | Backend Infrastructure Engineer | backend        |
      | Head of Infrastructure         | devops_platform |

    Examples: Existing rules keep precedence over the new families
      | title                              | family            |
      | Backend Tech Lead                  | technical_lead    |
      | Engineering Manager, Backend       | people_management |
      | Fullstack Engineer (Backend focus) | fullstack         |
      | Backend Engineer (React, Node)     | senior_frontend   |
      | Mobile Tech Lead                   | technical_lead    |
      | React Native Engineer              | senior_frontend   |
      | Frontend Platform Engineer         | senior_frontend   |
      | Lead Engineer, Platform            | technical_lead    |

    Examples: No family word
      | title             | family |
      | Software Engineer | other  |
      | Data Engineer     | other  |

  @happy @ac-8R.5
  Scenario Outline: Every listed title word or phrase selects its new family
    Given a Job Posting titled "<title>" with no core responsibilities
    When the classifier assigns its role family
    Then the role family is "<family>"

    Examples:
      | title                            | family          |
      | Senior iOS Developer             | mobile          |
      | Android Engineer                 | mobile          |
      | Mobile Developer                 | mobile          |
      | Flutter Engineer                 | mobile          |
      | SwiftUI Developer                | mobile          |
      | Senior React Native Developer    | senior_frontend |
      | Xamarin Developer                | mobile          |
      | Kotlin Multiplatform Engineer    | mobile          |
      | Backend Developer                | backend         |
      | Back-end Engineer                | backend         |
      | Back End Engineer                | backend         |
      | Server-side Developer            | backend         |
      | Server Side Engineer             | backend         |
      | DevOps Specialist                | devops_platform |
      | Dev Ops Engineer                 | devops_platform |
      | Site Reliability Specialist      | devops_platform |
      | SRE II                           | devops_platform |
      | Reliability Engineer             | devops_platform |
      | Senior Platform Engineer         | devops_platform |
      | Platform Engineering Specialist  | devops_platform |
      | Infrastructure Specialist        | devops_platform |
      | Infra Engineer                   | devops_platform |
      | Senior Cloud Engineer            | devops_platform |
      | Cloud Infrastructure Specialist  | devops_platform |

  @happy @ac-8R.4
  Scenario Outline: New families use the same folding as the classifier, so case and accents do not matter
    Given a Job Posting titled "<title>" with no core responsibilities
    When the classifier assigns its role family
    Then the role family is "<family>"

    Examples:
      | title                       | family          |
      | SENIOR BACKEND ENGINEER     | backend         |
      | Développeur Backend         | backend         |
      | DÉVELOPPEUR MOBILE          | mobile          |
      | Ingénieur DevOps            | devops_platform |
      | Back‐End Engineer           | backend         |
      | Senior   Android   Engineer | mobile          |

  # ── Boundary: whole words only (8R.5) ───────────────────────

  @boundary @ac-8R.5
  Scenario Outline: A family word inside a longer word does not select the family
    Given a Job Posting titled "<title>" with no core responsibilities
    When the classifier assigns its role family
    Then the role family is "other"

    Examples:
      | title                         |
      | Kiosk Software Engineer       |
      | Backendless Engineer          |
      | Automobile Engineer           |
      | Infrastructural Engineer      |
      | Androidology Engineer         |

  # ── Title only (8R.4, D8-8) ─────────────────────────────────

  @sad @ac-8R.4
  Scenario Outline: Duties never decide a new family
    Given a Job Posting titled "<title>" with core responsibilities "<duties>"
    When the classifier assigns its role family
    Then the role family is "<family>"

    Examples:
      | title             | duties                                                     | family |
      | Software Engineer | Build backend services in Go. Own the server-side APIs.    | other  |
      | Software Engineer | Ship the iOS and Android apps                              | other  |
      | Software Engineer | Run the Kubernetes platform and the DevOps pipeline         | other  |

  @sad @ac-8R.4
  Scenario Outline: An untitled posting is other unless its duties make it people management
    Given a Job Posting with title <title> and core responsibilities "<duties>"
    When the classifier assigns its role family
    Then the role family is "<family>"

    Examples:
      | title | duties                                                              | family            |
      | null  | Build backend services. Ship the iOS app.                           | other             |
      | ""    | Run the DevOps platform                                             | other             |
      | null  | Hiring, performance reviews and line management of 12 engineers     | people_management |

  # ── Existing families unchanged (8R.1, 8R.3) ────────────────

  @happy @ac-8R.1 @ac-8R.3
  Scenario: Every title the pre-slice-8 classifier puts in one of the five named families stays there
    Given a corpus of 500 titles and duties, including every 8R.6 title and every existing match-and-ranking fixture
    When each is classified by the pre-slice-8 classifier and by the slice 8 classifier
    Then every posting the pre-slice-8 classifier puts in "senior_frontend", "technical_lead", "fullstack", "product_engineering" or "people_management" gets the same family from the slice 8 classifier
    And every posting whose family changes was "other" before and is "backend", "mobile" or "devops_platform" after

  @happy @ac-8R.1
  Scenario: The existing family keys are unchanged in the contract
    Given the role family values in the contract after slice 8
    Then they are exactly "senior_frontend", "technical_lead", "fullstack", "product_engineering", "backend", "mobile", "devops_platform", "people_management" and "other"

  # ── Ranking tier (8R.2) ─────────────────────────────────────

  @happy @ac-8R.2
  Scenario: The new families rank below the first and second tiers whatever their Match coverage
    Given these eligible strong-Match Job Postings:
      | posting                           | role family         | Match coverage |
      | Senior Backend Engineer at Acme   | backend             | 100%           |
      | iOS Engineer at Globex            | mobile              | 100%           |
      | DevOps Engineer at Initech        | devops_platform     | 100%           |
      | Product Engineer at Umbrella      | product_engineering | 70%            |
      | Fullstack Engineer at Hooli       | fullstack           | 70%            |
    When the assistant ranks the Job Postings
    Then "Product Engineer at Umbrella" and "Fullstack Engineer at Hooli" rank above all three new-family postings

  @happy @ac-8R.2
  Scenario: Within the last tier the family name is not read; coverage, origin, discovery time and id decide
    Given these eligible strong-Match Job Postings, all from employer boards:
      | posting                          | role family       | Match coverage | discovered at        |
      | Software Engineer at Acme        | other             | 90%            | 2026-10-02T08:00:00Z |
      | Senior Backend Engineer at Hooli | backend           | 80%            | 2026-10-01T08:00:00Z |
      | Engineering Manager at Globex    | people_management | 80%            | 2026-10-03T08:00:00Z |
      | SRE at Initech                   | devops_platform   | 80%            | 2026-10-02T08:00:00Z |
      | Flutter Developer at Umbrella    | mobile            | 70%            | 2026-10-01T08:00:00Z |
    When the assistant ranks the Job Postings
    Then the order is "Software Engineer at Acme, Senior Backend Engineer at Hooli, SRE at Initech, Engineering Manager at Globex, Flutter Developer at Umbrella"

  @happy @ac-8R.2
  Scenario Outline: Every ranking reader uses the same tier for the new families
    Given eligible strong-Match Job Postings "Senior Backend Engineer at Acme" (backend, 100%) and "Fullstack Engineer at Hooli" (fullstack, 70%)
    When the <reader> orders them
    Then "Fullstack Engineer at Hooli" comes before "Senior Backend Engineer at Acme"

    Examples:
      | reader                           |
      | Job Postings Ranked tab          |
      | automatic submission queue       |
      | Activation Gate sample queue     |

  @happy @ac-8R.2
  Scenario: A new-family posting is ranked, never excluded, for its family
    Given an eligible strong-Match Job Posting "Senior Android Developer at Globex"
    When the assistant ranks the Job Postings
    Then it is ranked with role family "mobile"

  # ── New postings get the new family ─────────────────────────

  @happy @ac-8R.1 @ac-8M.3
  Scenario Outline: A newly found posting stores its new family, from discovery or a pasted link
    Given the Career Profile is approved
    And a new <origin> Job Posting titled "Senior Backend Engineer" passes the pre-filter, Eligibility and Match
    When the assistant evaluates and stores it
    Then its stored role family is "backend"

    Examples:
      | origin          |
      | employer board  |
      | remote board    |
      | pasted link     |

  # ── Reclassification of stored postings (8M) ────────────────

  @happy @ac-8M.1 @ac-8M.2 @ac-8M.3
  Scenario: The reclassification relabels stored "other" rows with the new rules
    Given these stored Job Postings:
      | label | title                     | stored role family |
      | P1    | Senior Backend Engineer   | other              |
      | P2    | iOS Engineer              | other              |
      | P3    | Site Reliability Engineer | other              |
      | P4    | Software Engineer         | other              |
      | P5    | Data Engineer             | other              |
    When the reclassification runs
    Then the stored role families are:
      | label | role family     |
      | P1    | backend         |
      | P2    | mobile          |
      | P3    | devops_platform |
      | P4    | other           |
      | P5    | other           |

  @happy @ac-8M.1
  Scenario: The reclassification makes no AI call and reads no network
    Given 50 stored Job Postings with stored role family "other"
    And the AI provider and all outbound network access fail every request
    When the reclassification runs
    Then it completes successfully
    And no AI call and no outbound network request was made

  @happy @ac-8M.1
  Scenario: The reclassification gives the same result on the same data every time
    Given a snapshot of 300 stored Job Postings across every family and status
    When the reclassification runs on one copy of the snapshot and again on a second copy
    Then both copies hold identical role families for every posting

  @sad @ac-8M.2
  Scenario: Rows stored with another family, or with no family, are not touched
    Given these stored Job Postings:
      | label | title                          | status                | stored role family |
      | P1    | Backend Engineer (React, Node) | ranked                | senior_frontend    |
      | P2    | Backend Tech Lead              | ranked                | technical_lead     |
      | P3    | React Native Engineer          | ranked                | senior_frontend    |
      | P4    | Engineering Manager, Backend   | ranked                | people_management  |
      | P5    | Senior Backend Engineer        | skipped               | (null)             |
      | P6    | DevOps Engineer                | checking              | (null)             |
      | P7    | iOS Engineer                   | waiting_to_be_checked | (null)             |
      | P8    | Sales Engineer                 | ranked                | other              |
    When the reclassification runs
    Then "P1", "P2", "P3" and "P4" keep their stored role family
    And "P5", "P6" and "P7" still have no role family
    And "P8" is still "other"

  @sad @ac-8M.3
  Scenario: A stored row and a new posting with the same title and duties get the same family
    Given a stored Job Posting titled "Mobile Backend Engineer" with stored role family "other" and no core responsibilities
    And a new Job Posting titled "Mobile Backend Engineer" with no core responsibilities
    When the reclassification runs and the new posting is classified
    Then both have role family "mobile"

  @sad @ac-8M.3
  Scenario: A stored "other" row with no title stays other
    Given a stored ranked Job Posting with title null and stored role family "other"
    When the reclassification runs
    Then its role family is "other"

  @happy @ac-8M.4
  Scenario: The reclassification changes no other field of any posting
    Given 200 stored Job Postings across every status, skip reason, evaluation failure and family, 40 of them "other" rows with backend, mobile or DevOps titles
    And every field of every posting except role family is recorded
    When the reclassification runs
    Then every posting's status, skip reason, skip detail, evaluation failure, Eligibility results, Match evidence, discoveredAt and evaluatedAt equal the recorded values

  @happy @ac-8M.5
  Scenario: Every ranked posting keeps its rank
    Given ranked Job Postings stored across all six pre-slice-8 families
    And among the "other" rows, at least one title moves to each of "backend", "mobile" and "devops_platform"
    And every ranked posting's rank is recorded
    When the reclassification runs
    Then every ranked posting has the same rank as recorded

  @happy @ac-8M.5
  Scenario: The submission queue order is the same after reclassification
    Given the Activation Gate has passed
    And 15 ranked Job Postings across all six pre-slice-8 families, 4 of them "other" rows with titles "Senior Backend Engineer", "Flutter Developer", "DevOps Engineer" and "Software Engineer"
    And the submission queue order is recorded
    When the reclassification runs
    Then the submission queue order equals the recorded order

  @duplicate @ac-8M.6
  Scenario: Running the reclassification a second time changes nothing
    Given 100 stored Job Postings across every family and status
    And the reclassification has run once
    And every field of every posting is recorded
    When the reclassification runs again
    Then every field of every posting equals the recorded values

  @empty-state @ac-8M.1
  Scenario: The reclassification on an installation with no postings succeeds and changes nothing
    Given no Job Posting is stored
    When the reclassification runs
    Then it completes successfully
    And no Job Posting exists

  @happy @ac-8M.2 @ac-8F.1
  Scenario: After reclassification a family filter finds relabelled stored postings
    Given the Candidate has an authenticated dashboard session
    And a stored ranked Job Posting "Senior Backend Engineer at Acme" with stored role family "other"
    And the reclassification has run
    When the Job Postings list is requested with tab "ranked" and families "backend"
    Then the response contains "Senior Backend Engineer at Acme"
    And its rank is the same as before the reclassification

# ── TL;DR ────────────────────────────────────────────────────────────
# Slice 8 coverage table (AC to scenario) and totals: see the SUMMARY at the end of
# postings-paging-and-filter.feature.
# Scenarios in this file: 25. Gaps: none for its ACs.
# ─────────────────────────────────────────────────────────────────────
