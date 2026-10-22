# Source: prd-slice-08-postings-paging-filter.md (slice 8 addendum to prd.r4.md,
#     sha256 b0b6918da857fc7c8b8e25ab268a136eebe4f4cfe77769fad59694f919da85df).
#     User stories 4 and 5. Acceptance criteria 8R.1 to 8R.6 and 8M.1 to 8M.6. Display labels (8R.7) are
#     asserted in postings-page-filter.feature. Decisions D8-8 to D8-12.
# Relation to match-and-ranking.feature: AC 4.11 and 4.12 are unchanged. The five existing families keep
#     their rules, order and tiers. Classification examples use empty core responsibilities unless a
#     scenario names duties, as the PRD's 8R.6 table was checked that way.
# Family keys are contract values. "the classifier" is the deterministic backend rule (no AI call).
# Every scenario is independent: it states its own data.
# r1 (run epic-0001-slice-08d): prd-slice-08d-postings-follow-ups.md (sha256
#     56613cc6340fdf1f9d15c9058c97ceaa79447dafecc974fce3e46adda7cffda8), ACs 8d.4 (discovery rows), 8d.16,
#     8d.17, 8d.18, 8d.20; revision item 6 (8R.6 note). RF-26 to RF-30 added after RF-25 so no ID shifts;
#     each is tagged @slice-8d. RF-01 to RF-25 are unchanged: the classifier and TIER stay as in 121802c.
# Note (revision item 6): the 8R.6 table in RF-01 describes the classifier. Since slice 8d the "Head of
#     Infrastructure" row and the other F-QA8-03 titles also reach the classifier through discovery (RF-26).
# The PRD's Gherkin list asks to add the five F-QA8-03 titles as "passes" to "the 8S.3 outline" in this
#     file. That outline is PRE-04 in pre-filter-titles.feature, and this file has none; the five titles
#     are asserted as "passes" in PRE-12 (the 8d.4 table) instead, because PRE-04 lists behaviour unchanged
#     since before slice 8 and these titles were skipped then.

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

  # ══ Slice 8d (r1) ═══════════════════════════════════════════

  # ── F-QA8-03 titles through discovery (8d.4) ────────────────

  @slice-8d @happy @ac-8d.4 @ac-8d.6
  Scenario Outline: An F-QA8-03 title found on an employer board is evaluated and ranked with its family
    Given the Career Profile is approved
    And the enabled fake Job Source "Hooli careers board" lists one posting "<title>" that passes Eligibility with a strong core Match
    When the assistant runs discovery
    Then a Job Posting "<title>" is stored with status "ranked"
    And its stored role family is "<family>"
    And exactly one evaluation AI call was made for it

    Examples:
      | title                           | family          |
      | Head of Infrastructure          | devops_platform |
      | Site Reliability Specialist     | devops_platform |
      | Infrastructure Specialist       | devops_platform |
      | Cloud Infrastructure Specialist | devops_platform |
      | DÉVELOPPEUR MOBILE              | mobile          |

  # ── Reader order pinned by repo tests (8d.16, 8d.17; makes RF-11, RF-22 and PF-57 executable) ─

  @slice-8d @technical @ac-8d.16 @ac-8R.2
  Scenario: The submission queue attempts postings in exactly the Ranked tab order
    Given the Activation Gate has passed and automatic submission is on, with submission recorded and not executed
    And 14 eligible strong-Match Job Postings stored across the families "senior_frontend", "fullstack", "backend", "mobile", "devops_platform" and "other", from employer boards and remote boards, with 4 pairs of tied Match coverage
    And the Ranked tab order is read by requesting the Job Postings list with tab "ranked" and limit 5, following "nextCursor" to the end
    When the daily submission run attempts every posting
    Then the order of attempted postings equals the Ranked tab order

  @slice-8d @technical @ac-8d.16 @ac-8R.2
  Scenario: The Activation Gate sample queue picks the Ranked top 5 under its one-per-company rule
    Given 14 eligible strong-Match Job Postings stored across six families and both origins, where the Ranked ranks 2 and 3 are at the same company "Globex"
    And the Ranked tab order is read by requesting the Job Postings list with tab "ranked" and limit 5, following "nextCursor" to the end
    When the samples are prepared
    Then the 5 sampled postings are the first 5 postings of the Ranked tab order after dropping each posting whose company already has a sample
    And they are in Ranked tab order

  @slice-8d @technical @ac-8d.17 @ac-8F.9 @ac-8M.5 @ac-8R.2
  Scenario Outline: The three readers agree in every variant
    Given 14 eligible strong-Match Job Postings stored across six families and both origins, with tied Match coverage
    And <variant>
    When the Ranked tab order, the submission queue order and the sample queue are each read
    Then the submission queue order equals the Ranked tab order
    And the sample queue is the Ranked top 5 under the one-per-company rule

    Examples:
      | variant                                                                                                                                                        |
      | no list request is made between submissions                                                                                                                    |
      | before each submission the list is requested with assorted tabs, families, keywords and cursors (PF-57)                                                        |
      | 4 of them are stored as "other" with titles "Senior Backend Engineer", "Flutter Developer", "DevOps Engineer" and "Software Engineer", and the reclassification has run (RF-22) |

  @slice-8d @technical @ac-8d.17 @ac-8R.2
  Scenario: A backend, a mobile and a DevOps and platform posting hold the same place in all three readers
    Given eligible strong-Match Job Postings "Senior Backend Engineer at Acme" (backend, 100%), "iOS Engineer at Globex" (mobile, 90%), "SRE at Initech" (devops_platform, 80%) and "Fullstack Engineer at Hooli" (fullstack, 70%), all from employer boards
    When the Ranked tab, the submission queue and the sample queue each order them
    Then each reader gives the order "Fullstack Engineer at Hooli, Senior Backend Engineer at Acme, iOS Engineer at Globex, SRE at Initech"

  @slice-8d @technical @ac-8d.17
  Scenario: The reader-order test fails when one reader's tier table is changed
    Given the reader-order test suite of RF-27 to RF-30
    When the tier of "backend" is changed to 0 for the submission queue only
    Then the reader-order test suite fails

  # ── Migration 0011 frozen (8d.18) ───────────────────────────

  @slice-8d @technical @ac-8d.18 @ac-8M.1
  Scenario: Migration 0011 carries its own fold and classifier and imports neither live function
    Given the source of migration 0011
    Then it defines its own copies of the slice 8 fold and of the classifier steps it uses
    And it imports neither the keyword fold nor the role family classifier from application code

  @slice-8d @technical @ac-8d.18 @ac-8M.1
  Scenario: The frozen copies agree with the live functions today
    Given every title in role-family-classification.feature and pre-filter-titles.feature, plus 500 generated titles
    When each title is folded and classified by migration 0011's frozen copies and by the live functions of 121802c
    Then both give the same folded title and the same role family for every title

  @slice-8d @technical @ac-8d.18
  Scenario: An installation that already applied 0011 does not run it again
    Given an installation whose migration record lists "0011"
    And one stored ranked Job Posting "Software Engineer" with stored role family "other"
    When the migrations run after slice 8d
    Then migration 0011 is not applied again
    And the posting's role family is still "other"

  # ── Housekeeping (8d.20) ────────────────────────────────────

  @slice-8d @technical @ac-8d.20
  Scenario: The unused tier helper is gone and the tier table is unchanged
    Given the repository after slice 8d
    When the source is searched for "tierOf"
    Then there is no match
    And the tier table gives tier 0 to "senior_frontend" and "technical_lead", tier 1 to "fullstack" and "product_engineering", and tier 2 to "backend", "mobile", "devops_platform", "people_management" and "other"

# ── TL;DR ────────────────────────────────────────────────────────────
# Slice 8 coverage table (AC to scenario) and totals: see the SUMMARY at the end of
# postings-paging-and-filter.feature.
# Scenarios in this file: 35 (25 slice 8, 10 slice 8d: RF-26 to RF-35). Gaps: none for its ACs.
# ─────────────────────────────────────────────────────────────────────
