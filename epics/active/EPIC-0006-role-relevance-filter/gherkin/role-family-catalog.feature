# Source: EPIC-0006 prd.r3.md — User story 1; Acceptance criteria AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.7, AC-1.8
# r2 tenancy (prd.r2): "the Candidate" is the session Candidate, the Operator Ada unless a scenario names another.
#   Posting facts (title, role family, seniority marker, posted date) are shared; Job criteria, status and counts
#   belong to each Candidate. Cross-Candidate cases live in per-candidate-tenancy.feature. Copy: copy-deck.md keys.
# PROPOSAL items P1–P9 are treated as approved defaults (P8: devops_platform keeps its key and narrows to
#   DevOps and SRE; P9: data_ml and solutions_customer precede the lead and management rules).
# Family keys are the PRD's proposed names. If the Architect renames a key before the contract, QA renames it here;
#   the behaviour does not change.
# Labels are AC-1.2's and match copy-deck.md family.<key> byte for byte (fixed).
# r2 (AC-1.8): role family is a shared posting fact; a lead/management flip applies to every Candidate who holds the
#   posting (cross-Candidate case in per-candidate-tenancy.feature).
# "Classified" means the backend title classifier, with no AI call (CONTEXT.md "Role family").
# r5 (prd.r3, PROPOSAL P17): the title pre-filter is unchanged in this epic. The classifier runs only on titles that
#   pass it, and the AC-1.3 fixture table asserts the STORED family, so every fixture title passes the pre-filter.
#   Titles it skips ("Data Scientist", "Head of Data Science", "Technical Account Manager", "TAM", "Sales Architect",
#   "Solutions Engineer", "Member of Technical Staff") are stored as not_software_role with a null family and are
#   off-target for every Candidate (AC-1.7). Checked against the candidate's isSoftwareTitle on 2026-10-24.
#   "Classifier assigns" scenarios (precedence, folding, duties) use only titles that pass the pre-filter.

# B1 copy (EPIC-0002 slice B1, copy-deck.r6.md "B1 interim", Copywriter 05a2881; design-spec.r6.md "B1 interim Settings",
#   Designer 498caad). In steps below, the Job criteria strings read as B1 renames them; each changed step carries a
#   "was" note. Legend "Role families" is "Families on your board" (settings.jc.b1.families.legend); legend "Seniority"
#   is "Entry-level roles on your board" (settings.jc.b1.seniority.legend); button "Save changes" is "Save job criteria"
#   (settings.jc.b1.save); toast "Saved." is "Job criteria saved." (settings.jc.b1.saved). Behaviour is unchanged.
#   B2 removes the Job criteria section (EPIC-0002 design-spec.r6.md F23); these scenarios are then superseded again.
#   Scenarios B1 contradicts in behaviour carry @superseded-by-B1 and are not renamed.

Feature: Thirteen Role families classified from the title
  As the Candidate
  I want each Job Posting's title sorted into a Role family that separates software, platform, data and solutions roles
  So that I can target the families I want and the rest never reach my board

  # ── Happy path: the catalog (AC-1.1, AC-1.2) ────────────────

  @happy @AC-1.1
  Scenario: The catalog holds exactly thirteen family keys
    Given the Role family values in the contract after this epic
    Then they are exactly "senior_frontend", "technical_lead", "fullstack", "product_engineering", "software_engineering", "backend", "mobile", "platform_engineering", "devops_platform", "people_management", "data_ml", "solutions_customer" and "other"

  @happy @AC-1.1
  Scenario: The nine existing keys are still accepted wherever a family key was accepted before
    Given the Candidate has an authenticated dashboard session
    When the Job Postings list is requested with tab "all" and families "senior_frontend,technical_lead,fullstack,product_engineering,backend,mobile,devops_platform,people_management,other"
    Then the response is not refused as bad_request

  @happy @AC-1.2
  Scenario: Each family has one display label, in the catalog order
    Given the Role family catalog
    Then the families and labels are, in this order:
      | key                  | label                               |
      | senior_frontend      | Frontend                            |
      | technical_lead       | Hands-on technical lead             |
      | fullstack            | Fullstack                           |
      | product_engineering  | Product engineering                 |
      | software_engineering | Software engineering                |
      | backend              | Backend                             |
      | mobile               | Mobile                              |
      | platform_engineering | Platform engineering                |
      | devops_platform      | DevOps and SRE                      |
      | people_management    | Engineering management              |
      | data_ml              | Data and ML                         |
      | solutions_customer   | Solutions and customer engineering  |
      | other                | Other                               |

  @happy @AC-1.2
  Scenario Outline: The same label shows in every place a family label appears
    Given the Candidate is signed in to the dashboard with their Google account
    And the Candidate's target Role families include every family
    And a ranked Job Posting "<title>" dated 2026-10-20 with role family "<family>" exists
    And today in WAT is 2026-10-24
    When the Candidate views <place>
    Then the posting or option shows the role family label "<label>"

    Examples:
      | title                     | family               | label                              | place                                        |
      | Senior Frontend Engineer  | senior_frontend      | Frontend                           | the Ranked tab row                           |
      | Senior Frontend Engineer  | senior_frontend      | Frontend                           | the Ranked tab card at 375 px width          |
      | Senior Frontend Engineer  | senior_frontend      | Frontend                           | the posting's detail page                    |
      | Senior Frontend Engineer  | senior_frontend      | Frontend                           | the "Role family" option in the Posting filter panel |
      | Senior Frontend Engineer  | senior_frontend      | Frontend                           | the "Families on your board" field in Settings > Job criteria |
      # B1 copy (05a2881): row above was | Senior Frontend Engineer  | senior_frontend      | Frontend                           | the "Role families" field in Settings > Job criteria |
      | Site Reliability Engineer | devops_platform      | DevOps and SRE                     | the Ranked tab row                           |
      | Senior Platform Engineer  | platform_engineering | Platform engineering               | the posting's detail page                    |
      | Engineering Manager       | people_management    | Engineering management             | the Ranked tab row                           |
      | Senior Data Engineer      | data_ml              | Data and ML                        | the Ranked tab card at 375 px width          |
      | Solutions Architect       | solutions_customer   | Solutions and customer engineering | the posting's detail page                    |
      | Senior Software Engineer  | software_engineering | Software engineering               | the Ranked tab row                           |

  @happy @AC-1.2
  Scenario: The old labels "Senior frontend", "DevOps and platform" and "People management" no longer appear
    Given the Candidate is signed in to the dashboard with their Google account
    And the Candidate's target Role families include every family
    When the Candidate opens the Posting filter panel and Settings > Job criteria
    Then no family is labelled "Senior frontend", "DevOps and platform" or "People management"

  # ── Happy path: the classifier fixture table (AC-1.3) ───────

  @happy @AC-1.3
  Scenario Outline: A new posting is stored with the PRD fixture family for its title
    Given the model gateway fake records every call
    When the assistant stores a new Job Posting titled "<title>" with no core responsibilities
    Then it passes the pre-filter
    And its stored role family is "<family>"
    And no AI call is made to classify it

    Examples: AC-1.3 fixture table
      | title                                 | family               |
      | Solutions Architect                   | solutions_customer   |
      | TAM Architect                         | solutions_customer   |
      | Customer Architect                    | solutions_customer   |
      | Senior Data Engineer                  | data_ml              |
      | Lead Machine Learning Engineer        | data_ml              |
      | Senior Platform Engineer              | platform_engineering |
      | Site Reliability Engineer             | devops_platform      |
      | DevOps Engineer                       | devops_platform      |
      | Senior Software Engineer              | software_engineering |
      | Staff Engineer                        | software_engineering |
      | Principal Software Engineer           | software_engineering |
      | Staff Frontend Engineer               | senior_frontend      |
      | Senior Backend Engineer               | backend              |
      | Lead Engineer                         | technical_lead       |
      | Engineering Manager                   | people_management    |
      | Senior iOS Engineer                   | mobile               |
      | Product Engineer                      | product_engineering  |
      | Full Stack Developer                  | fullstack            |
      | QA Automation Engineer                | other                |
      | Hardware Engineer                     | other                |

    Examples: AC-1.1 example titles for the new families
      | title                     | family               |
      | Software Engineer         | software_engineering |
      | Senior Software Developer | software_engineering |
      | Principal Engineer        | software_engineering |
      | Développeur               | software_engineering |
      | Softwareentwickler        | software_engineering |
      | Platform Engineer         | platform_engineering |
      | Machine Learning Engineer | data_ml              |
      | ML Engineer               | data_ml              |
      | AI Engineer               | data_ml              |
      | Analytics Engineer        | data_ml              |
      | MLOps Engineer            | data_ml              |
      | Solution Architect        | solutions_customer   |

  @sad @AC-1.1 @AC-1.3 @AC-1.7
  Scenario Outline: A title the unchanged pre-filter skips is stored as not_software_role with no family
    # r5 (PROPOSAL P17): the pre-filter is unchanged; the family classifier never runs on these titles. Calling the
    #   classifier function directly may still return a family; only the stored fact is asserted here.
    Given the model gateway fake records every call
    When the assistant stores a new Job Posting titled "<title>"
    Then its status is "skipped" with skip reason "not_software_role"
    And its stored role family is null
    And no AI call is made for it

    Examples:
      | title                                 |
      | Data Scientist                        |
      | Lead Data Scientist                   |
      | Head of Data Science                  |
      | Technical Account Manager             |
      | Technical Account Manager, Enterprise |
      | Manager, Technical Account Management |
      | TAM                                   |
      | Sales Architect                       |
      | Solutions Engineer                    |
      | Member of Technical Staff             |

  # ── Precedence (AC-1.3, P9) ─────────────────────────────────

  @happy @AC-1.3
  Scenario Outline: Solutions and data families are decided before the people management and technical lead rules
    Given a Job Posting titled "<title>" with no core responsibilities
    When the classifier assigns its role family
    Then the role family is "<family>"

    Examples:
      | title                               | family             |
      | Data Engineering Lead               | data_ml            |
      | Lead Data Engineer                  | data_ml            |
      | Machine Learning Engineering Manager | data_ml           |
      | Head of Data Engineering            | data_ml            |
      | Solutions Architect Lead            | solutions_customer |
      | Solutions Architect Manager         | solutions_customer |

  @happy @AC-1.3
  Scenario Outline: The existing rules keep their order ahead of platform, DevOps and software engineering
    Given a Job Posting titled "<title>" with no core responsibilities
    When the classifier assigns its role family
    Then the role family is "<family>"

    Examples:
      | title                        | family              |
      | Engineering Manager, Platform | people_management  |
      | Lead Engineer, Platform      | technical_lead      |
      | Fullstack Platform Engineer  | fullstack           |
      | Frontend Platform Engineer   | senior_frontend     |
      | Backend Platform Engineer    | backend             |
      | Mobile Platform Engineer     | mobile              |
      | Staff Software Engineer, Frontend | senior_frontend |
      | Senior Software Engineer, Backend | backend        |

  @happy @AC-1.3
  Scenario Outline: Platform engineering precedes DevOps and SRE, which precedes software engineering
    Given a Job Posting titled "<title>" with no core responsibilities
    When the classifier assigns its role family
    Then the role family is "<family>"

    Examples:
      | title                          | family               |
      | Platform Engineer (DevOps)     | platform_engineering |
      | Platform Reliability Engineer  | platform_engineering |
      | DevOps Software Engineer       | devops_platform      |
      | Software Engineer, SRE         | devops_platform      |
      | Software Engineer              | software_engineering |

  @happy @AC-1.1
  Scenario Outline: devops_platform no longer holds platform engineering titles
    Given a Job Posting titled "<title>" with no core responsibilities
    When the classifier assigns its role family
    Then the role family is "<family>"

    Examples:
      | title                           | family               |
      | Platform Engineer               | platform_engineering |
      | Senior Platform Engineer        | platform_engineering |
      | Platform Engineering Specialist | platform_engineering |
      | Site Reliability Engineer       | devops_platform      |
      | SRE                             | devops_platform      |
      | Infrastructure Engineer         | devops_platform      |
      | Cloud Engineer                  | devops_platform      |

  # ── Boundary: folding and whole words ───────────────────────

  @boundary @AC-1.3
  Scenario Outline: New family words match after folding, whatever case or accents
    Given a Job Posting titled "<title>" with no core responsibilities
    When the classifier assigns its role family
    Then the role family is "<family>"

    Examples:
      | title                     | family               |
      | SENIOR DATA ENGINEER      | data_ml              |
      | solutions architect       | solutions_customer   |
      | DÉVELOPPEUR               | software_engineering |
      | Senior   Platform   Engineer | platform_engineering |

  @boundary @AC-1.3
  Scenario Outline: A family word inside a longer word does not select the new family
    Given a Job Posting titled "<title>" with no core responsibilities
    When the classifier assigns its role family
    Then the role family is not "<not family>"

    Examples:
      | title                          | not family         |
      | Metadata Platform Engineer     | data_ml            |
      | Taming Chaos Engineer          | solutions_customer |
      | Datadog Integrations Engineer  | data_ml            |

  @sad @AC-1.3
  Scenario Outline: Duties never decide a new family
    Given a Job Posting titled "<title>" with core responsibilities "<duties>"
    When the classifier assigns its role family
    Then the role family is "<family>"

    Examples:
      | title             | duties                                                  | family               |
      | Software Engineer | Train machine learning models and build data pipelines  | software_engineering |
      | Software Engineer | Act as a solutions architect for enterprise customers   | software_engineering |
      | QA Engineer       | Run the Kubernetes platform                             | other                |

  @sad @AC-1.3
  Scenario Outline: An untitled posting is other unless its duties make it people management
    Given a Job Posting with title <title> and core responsibilities "<duties>"
    When the classifier assigns its role family
    Then the role family is "<family>"

    Examples:
      | title | duties                                                          | family            |
      | null  | Build data pipelines and ML models                              | other             |
      | ""    | Solutions architecture for enterprise accounts                  | other             |
      | null  | Hiring, performance reviews and line management of 12 engineers | people_management |

  # ── Ranking tier (AC-1.4) ───────────────────────────────────

  @happy @AC-1.4
  Scenario: The four new families rank in the last tier with backend, mobile, DevOps and SRE, management and other
    Given the Candidate's target Role families include every family
    And these eligible strong-Match Job Postings, all dated 2026-10-20 and from employer boards:
      | posting                              | role family          | Match coverage |
      | Senior Software Engineer at Acme     | software_engineering | 100%           |
      | Senior Platform Engineer at Globex   | platform_engineering | 100%           |
      | Senior Data Engineer at Initech      | data_ml              | 100%           |
      | Solutions Architect at Umbrella      | solutions_customer   | 100%           |
      | Product Engineer at Hooli            | product_engineering  | 70%            |
      | Senior Frontend Engineer at Contoso  | senior_frontend      | 70%            |
    When the assistant ranks the Job Postings
    Then "Senior Frontend Engineer at Contoso" ranks first and "Product Engineer at Hooli" ranks second
    And the four new-family postings rank third to sixth

  @happy @AC-1.4
  Scenario: Within the last tier a new family is not read; coverage, origin, discovery time and id decide
    Given the Candidate's target Role families include every family
    And these eligible strong-Match Job Postings, all dated 2026-10-20 and from employer boards:
      | posting                            | role family          | Match coverage | discovered at        |
      | Senior Backend Engineer at Hooli   | backend              | 90%            | 2026-10-02T08:00:00Z |
      | Senior Software Engineer at Acme   | software_engineering | 80%            | 2026-10-01T08:00:00Z |
      | Senior Platform Engineer at Globex | platform_engineering | 80%            | 2026-10-03T08:00:00Z |
      | SRE at Initech                     | devops_platform      | 70%            | 2026-10-01T08:00:00Z |
    When the assistant ranks the Job Postings
    Then the order is "Senior Backend Engineer at Hooli, Senior Software Engineer at Acme, Senior Platform Engineer at Globex, SRE at Initech"

  @happy @AC-1.4
  Scenario: Every existing family keeps its tier
    Given the tier table after this epic
    Then "senior_frontend" and "technical_lead" are in the first tier
    And "fullstack" and "product_engineering" are in the second tier
    And "backend", "mobile", "devops_platform", "people_management", "other", "software_engineering", "platform_engineering", "data_ml" and "solutions_customer" are in the last tier

  @happy @AC-1.4
  Scenario Outline: Every ranking reader uses the last tier for the new families
    Given the Candidate's target Role families include every family
    And eligible strong-Match Job Postings dated 2026-10-20 "Senior Software Engineer at Acme" (software_engineering, 100%) and "Fullstack Engineer at Hooli" (fullstack, 70%)
    When the <reader> orders them
    Then "Fullstack Engineer at Hooli" comes before "Senior Software Engineer at Acme"

    Examples:
      | reader                       |
      | Job Postings Ranked tab      |
      | automatic submission queue   |
      | Activation Gate sample queue |

  # ── Store-time family (AC-1.8) ──────────────────────────────

  @happy @AC-1.8
  Scenario Outline: A posting's family is set from its title when first stored, before evaluation
    Given the Career Profile is approved
    And a new <origin> Job Posting titled "Senior Data Engineer" passes the pre-filter
    When the assistant stores it
    Then its stored role family is "data_ml" before any evaluation runs

    Examples:
      | origin         |
      | employer board |
      | remote board   |
      | pasted link    |

  @happy @AC-1.8
  Scenario: Evaluation may move a family from technical_lead to people_management by the core-responsibility rule
    Given the Candidate's target Role families are the defaults
    And a new Job Posting "Engineering Lead at Globex" dated 2026-10-20 is stored with role family "technical_lead"
    When its evaluation returns core responsibilities "Hiring, performance reviews and line management of 12 engineers"
    Then its stored role family is "people_management"

  @happy @AC-1.8
  Scenario: Evaluation may move a family from people_management to technical_lead by the core-responsibility rule
    Given a new Job Posting "Head of Engineering at Globex" dated 2026-10-20 is stored with role family "people_management"
    When its evaluation returns core responsibilities "Write React and TypeScript code daily and ship features hands-on"
    Then its stored role family is the one the existing classifyRoleFamily rule gives for that title and those duties

  @sad @AC-1.8
  Scenario Outline: No other evaluation output changes a stored family
    Given the Candidate's target Role families include every family
    And a new Job Posting "<title>" dated 2026-10-20 is stored with role family "<family>"
    When its evaluation returns core responsibilities "<duties>"
    Then its stored role family is still "<family>"

    Examples:
      | title                    | family               | duties                                                        |
      | Senior Software Engineer | software_engineering | Build React frontends and lead the team hands-on              |
      | Senior Data Engineer     | data_ml              | Hiring, performance reviews and line management of 6 engineers |
      | Solutions Architect      | solutions_customer   | Write TypeScript services and ship features                   |
      | Senior Platform Engineer | platform_engineering | Run SRE on-call and DevOps pipelines                          |

  @sad @AC-1.8
  Scenario: A posting skipped as not_software_role keeps a null family
    When a new Job Posting titled "Hotline Paralegal" is stored and skipped by the pre-filter as "not_software_role"
    Then its stored role family is null
    And no AI call is made for it

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   24  (24 automated, 0 @manual) — 14 Scenario Outlines
# Path coverage:     happy, sad, boundary
# Gaps:              None for AC-1.1–1.4, 1.8. Word lists are the Architect's; extra precedence rows beyond the
#                    PRD table follow AC-1.3's stated order and must be confirmed against the Architect's lists.
#                    r5 (P17): pre-filter-skipped titles are stored not_software_role with no family.
#                    Widening the pre-filter is backlog.
# ─────────────────────────────────────────────────────────────────────
