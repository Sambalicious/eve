# Source: prd-slice-08-postings-paging-filter.md (slice 8 addendum to prd.r4.md,
#     sha256 b0b6918da857fc7c8b8e25ab268a136eebe4f4cfe77769fad59694f919da85df).
#     User story 6. Acceptance criteria 8S.1 to 8S.6. Decisions D8-13 to D8-15.
# Relation to discovery.feature and eligibility.feature: the pre-filter still runs before any AI cost, and
#     unknown titles still pass. "skipped" means status "skipped" with skip reason "not_software_role",
#     no role family, and no AI call. "passes" means the posting goes on to evaluation as before.
# The Candidate-facing line for this reason is the existing one in the dashboard
#     ("Skipped: not a software engineering role."); slice 8 does not change it.
# Every scenario is independent: it states its own data.
# r1 (run epic-0001-slice-08d): prd-slice-08d-postings-follow-ups.md (sha256
#     56613cc6340fdf1f9d15c9058c97ceaa79447dafecc974fce3e46adda7cffda8), ACs 8d.1 to 8d.6, D8d-1 to D8d-3.
#     PRE-12 to PRE-22 added after PRE-11 so no ID shifts; each is tagged @slice-8d. PRE-04's comment now
#     cites 8d.3. The 8d.4 "passes"/"skipped" values in PRE-12 to PRE-16 were checked by the Gherkin writer
#     against a copy of the slice 8 pre-filter with the 8d.1 and 8d.2 lists applied (as the PM did).
#     The five F-QA8-03 titles are added as passes in PRE-12 rather than to PRE-04, because PRE-04 asserts
#     behaviour unchanged since before slice 8 and these titles were skipped then.
# r2 (repair wave 1, run epic-0001-slice-08d-b): PRD addendum r1 (sha256
#     44f6807d95630e145a9b17c25a598941a881505fba01afed1f75a21955c59593), 8d.2 (r1) and the r1 rows of 8d.4
#     (N5, CR8D-02, CR8D-03, SEC-8D-02). PRE-12 gains the 4 r1 pass rows and the 16 r1 skip rows. PRE-14
#     gains further punctuation, space-form, inclusive and singular "negocio" variants. PRE-13 gains
#     inclusive software titles and near misses that still pass. No scenario was added or moved. Every
#     pass/skip value in PRE-12 to PRE-16 was checked against the PM's r1 rule copy
#     (.runs/slice-08d/logs/pm/pf.r1.mjs): all rows match, including every r0 row.
# r3 (run epic-0001-slice-08e): prd-slice-08e-prefilter-follow-ups.md (sha256
#     2f2219c579e07db0586c67fe4ed178a7d5ff9f435205eb6b123746117381ec35), ACs 8e.1 to 8e.9, D8e-1 to D8e-3.
#     New rows sit in new Examples blocks tagged @slice-8e and @ac-8e.N inside PRE-12, PRE-13, PRE-14 and
#     PRE-16 (a Gherkin row cannot carry a tag), so no scenario ID changes. PRE-23 (@technical, 8e.7
#     linear time) is added after PRE-22. U+2215, U+02B9, U+02C8, U+02CB, U+A78B and U+A78C are written as
#     the literal characters; a comment above each table names them. Every pass/skip value in PRE-12 to
#     PRE-16 was checked against .runs/slice-08e/logs/pm/pre-filters.8e.ts: all rows match, and no
#     existing row changes result against pre-filters.base.ts. 8e.10 (optional) is not specified here.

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

  # ── Unchanged pre-filter behaviour (8S.3, as revised by 8d.3) ─
  # Every rule here holds after slice 8d too (8d.3). The slice 8d additions are PRE-12 to PRE-16.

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

  # ══ Slice 8d (r1): pre-filter pass-through (8d.1 to 8d.6) ═══

  # ── Happy path: the 8d.4 title table ────────────────────────
  # check-prefilter:on

  @slice-8d @happy @ac-8d.1 @ac-8d.2 @ac-8d.3 @ac-8d.4
  Scenario Outline: Slice 8d titles give the pre-filter result shown
    Given a newly discovered Job Posting titled "<title>"
    When the pre-filter checks the posting
    Then the posting <result>

    Examples: Passes (F-QA8-03 titles)
      | title                           | result |
      | Head of Infrastructure          | passes |
      | Site Reliability Specialist     | passes |
      | Infrastructure Specialist       | passes |
      | Cloud Infrastructure Specialist | passes |
      | DÉVELOPPEUR MOBILE              | passes |

    Examples: Passes (French, Spanish, Portuguese and German developer titles)
      | title                             | result |
      | Développeuse React                | passes |
      | Développeur·euse Full Stack       | passes |
      | Ingénieure développement logiciel | passes |
      | Desarrollador Frontend Senior     | passes |
      | Desarrolladora Backend            | passes |
      | Ingeniero de Software Senior      | passes |
      | Desenvolvedora Mobile             | passes |
      | Engenheira de Software            | passes |
      | Softwareentwickler (m/w/d)        | passes |
      | Frontend-Entwickler               | passes |
      | Anwendungsentwickler (m/w/d)      | passes |
      | Programmierer                     | passes |

    Examples: Passes (r1: inclusive forms and "e-commerce" stay software titles)
      | title                      | result |
      | Développeur(se) Frontend   | passes |
      | Développeur-euse Backend   | passes |
      | Desarrollador/a Full Stack | passes |
      | Développeur e-commerce     | passes |

    Examples: Skipped
      | title                              | result                            |
      | Développeur commercial             | is skipped as "not_software_role" |
      | Développeuse commerciale           | is skipped as "not_software_role" |
      | Développeur d'affaires             | is skipped as "not_software_role" |
      | Ingénieur développement commercial | is skipped as "not_software_role" |
      | Desarrollador de Negocios          | is skipped as "not_software_role" |
      | Desarrolladora de ventas           | is skipped as "not_software_role" |
      | Desenvolvedor de Negócios          | is skipped as "not_software_role" |
      | Développeur marketing              | is skipped as "not_software_role" |
      | Head of Infrastructure Sales       | is skipped as "not_software_role" |
      | Infrastructure Project Manager     | is skipped as "not_software_role" |
      | IT Infrastructure Manager          | is skipped as "not_software_role" |
      | Data Center Technician             | is skipped as "not_software_role" |
      | Ingénieur civil                    | is skipped as "not_software_role" |
      | Produktentwickler                  | is skipped as "not_software_role" |
      | Sales Engineer                     | is skipped as "not_software_role" |

    Examples: Skipped (r1: space form, punctuation, inclusive forms, singular "negocio", dotless i)
      | title                          | result                            |
      | Développeur d affaires         | is skipped as "not_software_role" |
      | Développeuse d affaires        | is skipped as "not_software_role" |
      | Développeur daffaires          | is skipped as "not_software_role" |
      | Développeur d’affaires         | is skipped as "not_software_role" |
      | Développeur dʼaffaires         | is skipped as "not_software_role" |
      | Développeur d‘affaires         | is skipped as "not_software_role" |
      | Développeur d′affaires         | is skipped as "not_software_role" |
      | Développeur d`affaires         | is skipped as "not_software_role" |
      | Développeur-commercial         | is skipped as "not_software_role" |
      | Développeur·euse d'affaires    | is skipped as "not_software_role" |
      | Développeur(se) commercial(e)  | is skipped as "not_software_role" |
      | Développeur(e) d'affaires      | is skipped as "not_software_role" |
      | Desarrollador de negocio       | is skipped as "not_software_role" |
      | Desenvolvedor de negócio       | is skipped as "not_software_role" |
      | Desarrollador comercıal        | is skipped as "not_software_role" |
      | Desarrollador(a) de negocios   | is skipped as "not_software_role" |

    @slice-8e @ac-8e.1 @ac-8e.6
    Examples: Passes (8e: inclusive Ingénieur forms)
      | title                              | result |
      | Ingénieur(e) logiciel              | passes |
      | Ingénieur·e logiciel               | passes |
      | Ingénieur-e logiciel               | passes |
      | Ingénieur(e) développement         | passes |
      | Ingénieur·e développement logiciel | passes |
      | Ingénieur-e développement          | passes |

    @slice-8e @ac-8e.4 @ac-8e.6
    Examples: Skipped (8e: symbols and apostrophe-like letters)
      # Code points: "∕" is U+2215 (DIVISION SLASH), "ʹ" U+02B9, "ˈ" U+02C8, "ꞌ" U+A78C, "ˋ" U+02CB.
      | title                       | result                            |
      | Développeur+commercial      | is skipped as "not_software_role" |
      | Développeur~commercial      | is skipped as "not_software_role" |
      | Développeur\|commercial     | is skipped as "not_software_role" |
      | Développeur=commercial      | is skipped as "not_software_role" |
      | Développeur∕euse d'affaires | is skipped as "not_software_role" |
      | Développeur dʹaffaires      | is skipped as "not_software_role" |
      | Développeur dˈaffaires      | is skipped as "not_software_role" |
      | Développeur dꞌaffaires      | is skipped as "not_software_role" |
      | Développeur dˋaffaires      | is skipped as "not_software_role" |

  # ── Every added word or phrase passes, after folding (8d.1) ─

  @slice-8d @happy @ac-8d.1
  Scenario Outline: Every added software word or phrase lets the title through, whatever its case and accents
    Given a newly discovered Job Posting titled "<title>"
    When the pre-filter checks the posting
    Then the posting <result>

    Examples: English phrases
      | title                     | result |
      | Site Reliability Lead     | passes |
      | HEAD OF INFRASTRUCTURE    | passes |
      | infrastructure specialist | passes |

    Examples: French
      | title                    | result |
      | Développeur              | passes |
      | DEVELOPPEUSE             | passes |
      | Programmeur              | passes |
      | Programmeuse             | passes |
      | Ingénieur logiciel       | passes |
      | Ingénieure logiciel      | passes |
      | Ingénieur développement  | passes |
      | Ingenieure developpement | passes |

    Examples: Spanish
      | title                 | result |
      | Desarrollador Python  | passes |
      | Desarrolladora        | passes |
      | Programador           | passes |
      | Programadora          | passes |
      | Ingeniero de software | passes |
      | Ingeniera de Software | passes |

    Examples: Portuguese
      | title                    | result |
      | DESENVOLVEDOR FULL STACK | passes |
      | Desenvolvedora           | passes |
      | Engenheiro de Software   | passes |

    Examples: German
      | title                  | result |
      | Entwickler             | passes |
      | Entwicklerin           | passes |
      | Softwareentwicklerin   | passes |
      | Webentwickler          | passes |
      | Webentwicklerin        | passes |
      | Anwendungsentwicklerin | passes |
      | Programmiererin        | passes |
      | Softwareingenieur      | passes |
      | Softwareingenieurin    | passes |

    Examples: Inclusive forms and near misses of the business-development list (r1)
      | title                        | result |
      | Développeur(se) Full Stack   | passes |
      | Développeur·euse React       | passes |
      | Desarrollador/a Backend      | passes |
      | Desenvolvedor(a) Mobile      | passes |
      | Développeur affaires         | passes |
      | Développeur commerce         | passes |
      | Desarrollador de negociación | passes |
      | Desenvolvedor de negociação  | passes |

    @slice-8e @ac-8e.1 @ac-8e.6
    Examples: French (8e: inclusive Ingénieur forms, case and other separators)
      | title                        | result |
      | INGÉNIEUR(E) LOGICIEL SENIOR | passes |
      | Ingénieur.e logiciel         | passes |
      | Ingénieur/e développement    | passes |

    @slice-8e @ac-8e.4 @ac-8e.6
    Examples: Inclusive forms and near misses of the business-development list (8e: e-commerce, symbols, no word additions)
      | title                            | result |
      | Développeur E-Commerce           | passes |
      | Développeur e commerce           | passes |
      | Développeur Commercetools        | passes |
      | Développeur(se) e-commerce       | passes |
      | Développeur e+commerce           | passes |
      | Développeur Business             | passes |
      | Développeur Cial                 | passes |
      | Développeur d'affaire            | passes |
      | Desarrollador, negocios          | passes |
      | Desarrollador de nuevos negocios | passes |
      | Développeur+React                | passes |

  # ── Business-development titles are skipped (8d.2, D8d-2) ──

  @slice-8d @sad @ac-8d.2
  Scenario Outline: A business-development title with a developer word is skipped
    Given a newly discovered Job Posting titled "<title>"
    When the pre-filter checks the posting
    Then the posting <result>

    Examples:
      | title                        | result                            |
      | Développeur commercial React | is skipped as "not_software_role" |
      | Développeuse d’affaires      | is skipped as "not_software_role" |
      | Développeuse d'affaires      | is skipped as "not_software_role" |
      | Développeur daffaires        | is skipped as "not_software_role" |
      | Développement commercial     | is skipped as "not_software_role" |
      | Desarrollador comercial      | is skipped as "not_software_role" |
      | Desarrolladora comercial     | is skipped as "not_software_role" |
      | Desarrollador de ventas      | is skipped as "not_software_role" |
      | Desarrolladora de Negocios   | is skipped as "not_software_role" |
      | Desenvolvedor comercial      | is skipped as "not_software_role" |
      | Desenvolvedora comercial     | is skipped as "not_software_role" |
      | Desenvolvedor de Vendas      | is skipped as "not_software_role" |
      | Desenvolvedora de vendas     | is skipped as "not_software_role" |
      | Desenvolvedora de Negócios   | is skipped as "not_software_role" |

    Examples: Punctuation, space form, inclusive forms and singular "negocio" (r1)
      | title                         | result                            |
      | Développeuse-commerciale      | is skipped as "not_software_role" |
      | Développeur – commercial      | is skipped as "not_software_role" |
      | Développeur (e) commercial    | is skipped as "not_software_role" |
      | Développeuse(e) d'affaires    | is skipped as "not_software_role" |
      | Développeur·se commerciale    | is skipped as "not_software_role" |
      | Développeur d'affaires publiques | is skipped as "not_software_role" |
      | Desarrolladora de negocio     | is skipped as "not_software_role" |
      | Desarrollador(a) comercial    | is skipped as "not_software_role" |
      | Desenvolvedora de negócio     | is skipped as "not_software_role" |
      | Desenvolvedora(a) de negócios | is skipped as "not_software_role" |
      | Desenvolvedor/a de vendas     | is skipped as "not_software_role" |

    @slice-8e @ac-8e.2 @ac-8e.4 @ac-8e.6
    Examples: Separator variants (8e)
      # Code points: "Ꞌ" is U+A78B (LATIN CAPITAL LETTER SALTILLO).
      | title                                 | result                            |
      | Desarrollador+comercial               | is skipped as "not_software_role" |
      | Desenvolvedor\|de vendas              | is skipped as "not_software_role" |
      | Développeuse dꞋaffaires               | is skipped as "not_software_role" |
      | Ingénieur(e) développement commercial | is skipped as "not_software_role" |
      | Ingénieur-e développement commercial  | is skipped as "not_software_role" |

  # ── Boundary: whole words only (8d.1, D8d-2, D8d-3) ─────────

  @slice-8d @boundary @ac-8d.1
  Scenario Outline: A developer word inside a longer word, or an English phrase cut short, does not let the title through
    Given a newly discovered Job Posting titled "<title>"
    When the pre-filter checks the posting
    Then the posting <result>

    Examples:
      | title                      | result                            |
      | Produktentwickler          | is skipped as "not_software_role" |
      | Hardwareentwickler         | is skipped as "not_software_role" |
      | Desarrolladores            | is skipped as "not_software_role" |
      | Programadores              | is skipped as "not_software_role" |
      | Infrastructure Specialists | is skipped as "not_software_role" |
      | Infrastructure Lead        | is skipped as "not_software_role" |
      | Reliability Specialist     | is skipped as "not_software_role" |

  # ── Other rules unchanged for non-English titles (8d.3) ─────

  @slice-8d @sad @ac-8d.3
  Scenario Outline: Existing non-software, HR and customer-facing engineer rules still skip non-English developer titles
    Given a newly discovered Job Posting titled <title>
    When the pre-filter checks the posting
    Then the posting <result>

    Examples:
      | title                         | result                            |
      | "Développeur marketing"       | is skipped as "not_software_role" |
      | "Desarrolladora de marketing" | is skipped as "not_software_role" |
      | "Designer / Développeur"      | is skipped as "not_software_role" |
      | "Entwickler (m/w/d) Sales"    | is skipped as "not_software_role" |
      | "HR Entwickler"               | is skipped as "not_software_role" |
      | "Ingénieur Sales Engineer"    | is skipped as "not_software_role" |
      | "Softwareentwickler Vertrieb" | passes                            |
      | "Senior Product Designer"     | is skipped as "not_software_role" |
      | "Backend Developer"           | passes                            |
      | null                          | passes                            |
      | ""                            | passes                            |
      | "   "                         | passes                            |

    @slice-8e @ac-8e.2 @ac-8e.6
    Examples: Inclusive Ingénieur forms with no software phrase (8e)
      | title                    | result                            |
      | "Ingénieur(e) civil"     | is skipped as "not_software_role" |
      | "Ingénieur·e commercial" | is skipped as "not_software_role" |

  # check-prefilter:off

  # ── New postings only (8d.5) ────────────────────────────────

  @slice-8d @duplicate @ac-8d.5
  Scenario: A stored skipped "DÉVELOPPEUR MOBILE" stays skipped when discovery finds it again
    Given a Job Posting "DÉVELOPPEUR MOBILE at Acme" with requisition ID "R-301" was stored before slice 8d with status "skipped" and skip reason "not_software_role"
    When discovery finds the same requisition "R-301" again after slice 8d
    Then no second Job Posting is stored
    And "DÉVELOPPEUR MOBILE at Acme" still has status "skipped" and skip reason "not_software_role"
    And no AI call is made for it

  @slice-8d @sad @ac-8d.5
  Scenario: Postings stored before slice 8d keep their status and skip reason
    Given these Job Postings were stored before slice 8d:
      | title                                 | status  | skip reason       |
      | Head of Infrastructure at Hooli       | skipped | not_software_role |
      | Site Reliability Specialist at Globex | skipped | not_software_role |
      | Softwareentwickler (m/w/d) at Initech | skipped | not_software_role |
      | Desarrolladora Backend at Umbrella    | skipped | not_software_role |
    When slice 8d is deployed and discovery runs the next morning
    Then each posting keeps its stored status and skip reason
    And none of them is evaluated

  @slice-8d @happy @ac-8d.5 @ac-8d.1
  Scenario Outline: A newly found developer title passes the pre-filter from discovery or a pasted link
    Given the Career Profile is approved
    And a new <origin> Job Posting titled "Desarrolladora Backend" is found after slice 8d
    When the assistant stores it
    Then the posting goes on to evaluation
    And it is never stored with skip reason "not_software_role"

    Examples:
      | origin         |
      | employer board |
      | remote board   |
      | pasted link    |

  # ── Cost (8d.6) ─────────────────────────────────────────────

  @slice-8d @happy @ac-8d.6
  Scenario: A title that newly passes costs exactly one evaluation
    Given the Career Profile is approved
    And the enabled Job Source "Hooli careers board" lists one posting "Infrastructure Specialist"
    When the assistant runs discovery
    Then exactly one evaluation AI call is made for "Infrastructure Specialist"

  @slice-8d @happy @ac-8d.2 @ac-8d.6
  Scenario: A business-development title is skipped with no AI call
    Given the Career Profile is approved
    And the enabled Job Source "Globex careers board" lists a posting "Développeur d'affaires"
    When the assistant runs discovery
    Then a Job Posting "Développeur d'affaires" is stored with status "skipped" and skip reason "not_software_role"
    And no AI call is made for it
    And its role family is null

  @slice-8d @technical @ac-8d.6
  Scenario: The pre-filter makes no AI call and no network request for any slice 8d title
    Given the AI provider and all outbound network access fail every request
    When the pre-filter checks every title in the 8d.4 table
    Then every check returns the result in the table
    And no AI call and no outbound network request was made

  # ── Boundary: linear time on long separator runs (8e.7) ─────

  @slice-8e @technical @boundary @ac-8e.7
  Scenario: A 200,000-character title of separators is decided in under 1 second
    Given a title made of "Développeur ", then 200,000 "+" characters, then "commercial"
    When the pre-filter checks the title
    Then the result is returned in under 1 second
    And the posting is skipped as "not_software_role"

# ── TL;DR ────────────────────────────────────────────────────────────
# Slice 8 coverage table (AC to scenario) and totals: see the SUMMARY at the end of
# postings-paging-and-filter.feature.
# Scenarios in this file: 23 (11 slice 8, 11 slice 8d: PRE-12 to PRE-22, 1 slice 8e: PRE-23).
# Slice 8e: 8e.1 to 8e.4 and 8e.6 rows in PRE-12 to PRE-16; 8e.7 in PRE-23; 8e.5, 8e.8 and 8e.9 hold through
#     the unchanged PRE-17 to PRE-22. 8e.10 (optional) and 8e.11 (docs) have no scenario. Gaps: none.
# ─────────────────────────────────────────────────────────────────────
