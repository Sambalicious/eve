# Source: EPIC-0007 prd.md — User stories 1, 2, 3, 10; Acceptance criteria 2.1-2.6, 3.1-3.9 (Phase 1)
# Owner decision D4, measured in architecture.r1.md (SA-1): hiring links use groups of 4 technologies
#   (HIRING_GROUP = 4); practitioner links keep 8. 40 terms give 10 hiring groups. r1 dropped the
#   group-size-8 rows for hiring links.
# Names used below:
#   HIRING_CLAUSE = ("we're hiring" OR "we are hiring" OR "now hiring" OR "join our team")
#   LINKEDIN_HIRING = ("we're hiring" OR "now hiring"), LINKEDIN_ROLE = the first two role phrases
#     (D17/D18: free LinkedIn caps boolean operators, so the LinkedIn link drops the hint clause and,
#      whenever the row has technologies, the role clause too; the technologies name the role)
#   FRONTEND      = ("frontend engineer" OR "frontend developer" OR "front-end engineer")
#   HINTS_ALL     = ("remote" OR "relocation" OR "visa sponsorship")
#   A clause is quoted terms joined with " OR " inside parentheses (AC 3.2).
#   LinkedIn joins its loosened clauses with " AND "; Google and Google Alerts join every clause
#     with one space.
# Parameter values are asserted after percent-decoding, plus checks that reserved characters arrive
#   encoded (same convention as EPIC-0005 search-links.feature).
# Role families use EPIC-0006 keys and display labels (EPIC-0006 AC-1.2). "Target Role families" are the
#   families checked in the Candidate's Job criteria (EPIC-0006 AC-1.5).
# r1: copy follows ../copy-deck.md; steps name deck keys and quote deck text. Scenarios changed in r1 carry @r1.
# r5 (QA-P3-T-01): the current build has Phases 1, 2 and 3 shipped, so "Phase 3 has not shipped" is unreachable.
#   The scenario "Before Phase 3 ships the instruction does not point to a Hiring Alert feeds section" is removed;
#   the "Open Google Alerts" scenario no longer assumes Phase 3 is absent and leaves the instruction text to the
#   C-HP-ALERTQ-HOWTO-FEEDS scenario. C-HP-ALERTQ-HOWTO is no longer shown in this build. Changed: @r5.

Feature: Hiring search links built from saved settings
  As a Candidate
  I want Eve to build LinkedIn and Google hiring searches and Google Alerts query strings from my target Role families, frameworks, technologies and Job Preferences
  So that I can open a fresh search for hiring posts in one click and create matching alerts without writing operators

  Background:
    Given Phase 1 has shipped
    And "ada@example.com" is signed in

  # ── Happy path: the full PRD example (AC 3.2, 3.4, 3.5, 3.6) ─

  @happy @phase1 @ac-3.2 @ac-3.4
  Scenario: The LinkedIn content-search link for the PRD example
    Given her target Role families are Frontend only
    And her frameworks are "React" and her technologies are "TypeScript"
    And her Job Preferences accept remote work, accept relocation and need sponsorship for relocation
    When she opens the Hiring view
    Then the "Hiring search links" section shows 1 hiring group
    And the group's LinkedIn link has the base "https://www.linkedin.com/search/results/content/"
    And its decoded "keywords" parameter is ("we're hiring" OR "now hiring") AND ("React" OR "TypeScript")
    And its decoded "sortBy" parameter is "date_posted" including the double quotes
    And its decoded "datePosted" parameter is "past-week" including the double quotes

  @happy @phase1 @ac-3.2 @ac-3.5
  Scenario: The Google search link for the PRD example
    Given her target Role families are Frontend only
    And her frameworks are "React" and her technologies are "TypeScript"
    And her Job Preferences accept remote work, accept relocation and need sponsorship for relocation
    When she opens the Hiring view
    Then the group's Google link has the base "https://www.google.com/search"
    And its decoded "q" parameter is site:linkedin.com/posts ("we're hiring" OR "we are hiring" OR "now hiring" OR "join our team") ("frontend engineer" OR "frontend developer" OR "front-end engineer") ("React" OR "TypeScript") ("remote" OR "relocation" OR "visa sponsorship")
    And its "tbs" parameter is "qdr:w"

  @happy @phase1 @ac-3.5
  Scenario: A hiring group has one Google link and no articles link
    Given her target Role families are Frontend only
    And her frameworks are "React"
    When she opens the Hiring view
    Then the group has exactly 1 Google link
    And no link or query string in the section contains "linkedin.com/pulse"

  @happy @phase1 @ac-3.6
  Scenario: Each hiring group has one copyable Google Alerts query string equal to the Google q value
    Given her target Role families are Frontend only
    And her frameworks are "React" and her technologies are "TypeScript"
    And her Job Preferences accept remote work, accept relocation and need sponsorship for relocation
    When she opens the Hiring view
    Then the group shows exactly 1 plain-text query string
    And it reads site:linkedin.com/posts ("we're hiring" OR "we are hiring" OR "now hiring" OR "join our team") ("frontend engineer" OR "frontend developer" OR "front-end engineer") ("React" OR "TypeScript") ("remote" OR "relocation" OR "visa sponsorship")
    And it equals the decoded "q" parameter of the group's Google link
    And it contains no "https://", "tbs" or "qdr:w"

  @happy @phase1 @ac-3.6 @ac-1.3
  Scenario: Copying a hiring query string puts exactly that string on the clipboard
    Given her target Role families are Frontend only
    And her frameworks are "React"
    And she has no Job Preferences
    When she activates the copy button of the group's query string
    Then the clipboard holds exactly site:linkedin.com/posts ("we're hiring" OR "we are hiring" OR "now hiring" OR "join our team") ("frontend engineer" OR "frontend developer" OR "front-end engineer") ("React")

  @happy @phase1 @ac-3.6 @r1 @r5
  Scenario: The section links to Google Alerts next to the query string
    Given her target Role families are Frontend only
    And her frameworks are "React"
    When she opens the Hiring view and expands "Google Alerts query"
    Then next to the query string there is a link "Open Google Alerts" (C-SP-ALERTQ-OPEN) to "https://www.google.com/alerts"

  @happy @phase1 @phase3 @ac-3.6 @r1
  Scenario: Once Phase 3 ships the instruction names Hiring Alert feeds
    Given Phase 3 has shipped
    And her target Role families are Frontend only
    And her frameworks are "React"
    When she opens the Hiring view and expands "Google Alerts query"
    Then the instruction reads "Create an alert with this query, set "Deliver to" to "RSS feed", then paste the feed URL under Hiring Alert feeds." (C-HP-ALERTQ-HOWTO-FEEDS)
    And "Hiring Alert feeds" in it links to the "Hiring Alert feeds" section

  # ── Role title phrases (AC 2.1) ─────────────────────────────

  @happy @phase1 @ac-2.1 @ac-3.2
  Scenario Outline: Each Role family uses its fixed phrases as the role clause
    Given her target Role families are <label> only
    And her frameworks are "React"
    And she has no Job Preferences
    When she opens the Hiring view
    Then the group's Google Alerts query string is site:linkedin.com/posts ("we're hiring" OR "we are hiring" OR "now hiring" OR "join our team") <role clause> ("React")

    Examples:
      | label                               | role clause                                                                    |
      | Frontend                            | ("frontend engineer" OR "frontend developer" OR "front-end engineer")          |
      | Hands-on technical lead             | ("tech lead" OR "technical lead" OR "lead engineer")                           |
      | Fullstack                           | ("full stack engineer" OR "fullstack engineer" OR "full-stack developer")      |
      | Product engineering                 | ("product engineer")                                                           |
      | Software engineering                | ("software engineer" OR "software developer")                                  |
      | Backend                             | ("backend engineer" OR "backend developer" OR "back-end engineer")             |
      | Mobile                              | ("mobile engineer" OR "iOS engineer" OR "Android engineer")                    |
      | Platform engineering                | ("platform engineer")                                                          |
      | DevOps and SRE                      | ("DevOps engineer" OR "site reliability engineer" OR "SRE")                    |
      | Engineering management              | ("engineering manager" OR "head of engineering")                               |
      | Data and ML                         | ("data engineer" OR "machine learning engineer" OR "ML engineer")              |
      | Solutions and customer engineering  | ("solutions architect" OR "customer architect")                                |

  @happy @phase1 @ac-2.1
  Scenario: The phrase table is shared and identical for every Candidate
    Given "ada@example.com" and "bola@example.com" both target Fullstack
    When each opens the Hiring view with family "fullstack"
    Then both role clauses are ("full stack engineer" OR "fullstack engineer" OR "full-stack developer")

  @happy @phase1 @ac-2.1
  Scenario: No phrase carries a seniority word
    When the phrase table is read for every Role family
    Then no phrase contains "senior", "junior", "staff", "principal", "intern" or "lead" except where the PRD lists it ("tech lead", "technical lead", "lead engineer")

  @validation @phase1 @ac-2.1
  Scenario: No phrase contains a double quote
    When the phrase table is read for every Role family
    Then no phrase contains the character '"'

  @happy @phase1 @ac-2.1
  Scenario: The phrase table cannot be edited in the product
    Given "ada@example.com" is on Settings
    Then Settings offers no control to add, remove or change a role title phrase
    And the Hiring view offers no such control

  @happy @phase1 @ac-2.1
  Scenario: Role phrases are not read from the Career Profile
    Given her target Role families are Frontend only
    And her Career Profile lists the title "UI Engineer"
    And her frameworks are "React"
    When she opens the Hiring view
    Then no link or query string contains "UI Engineer"

  # ── Family choice (AC 2.2, user story 2) ────────────────────

  @happy @phase1 @ac-2.2
  Scenario: The family choice lists target families that have phrases, in EPIC-0006 display order
    Given her target Role families, checked in Settings, are Backend, Frontend, Other and Fullstack
    And her frameworks are "React"
    When she opens the Hiring view
    Then the Role family choice offers, in order, Frontend, Fullstack and Backend
    And Other is not offered

  @happy @phase1 @ac-2.2
  Scenario: With no family value the view uses the first family in display order
    Given her target Role families are Backend and Fullstack
    And her frameworks are "React"
    When she opens the Hiring view with no family value
    Then Fullstack is selected in the Role family choice
    And the role clause is ("full stack engineer" OR "fullstack engineer" OR "full-stack developer")

  @happy @phase1 @ac-2.2
  Scenario: Choosing a family puts it in the page URL and rebuilds the groups for it
    Given her target Role families are Frontend and Backend
    And her frameworks are "React"
    And she is on the Hiring view showing Frontend
    When she chooses Backend in the Role family choice
    Then the page URL carries the family value "backend" and the view value "hiring"
    And every hiring group's role clause is ("backend engineer" OR "backend developer" OR "back-end engineer")

  @happy @phase1 @ac-2.2
  Scenario: Opening the page URL with a valid family value shows that family
    Given her target Role families are Frontend and Fullstack
    And her frameworks are "React"
    When she opens the Hiring view with family "fullstack"
    Then Fullstack is selected
    And the role clause is ("full stack engineer" OR "fullstack engineer" OR "full-stack developer")

  @happy @phase1 @ac-2.2
  Scenario: Switching family makes no request beyond the page's normal data load
    Given her target Role families are Frontend, Fullstack and Backend
    And she has loaded the Hiring view
    When she switches the Role family choice to Fullstack and then to Backend
    Then the browser sends no request to the Eve API during the switches
    And the browser sends no request to any other host

  @happy @phase1 @ac-2.2
  Scenario: The family choice is not saved
    Given her target Role families are Frontend and Backend
    And she chose Backend on the Hiring view
    When she opens the Hiring view from the view choice with no family value
    Then Frontend is selected
    And no setting or database row records her family choice

  @validation @phase1 @ac-2.2
  Scenario Outline: A family value that is not a current target family with phrases falls back to the first family
    Given her target Role families are Fullstack, Backend and Other
    And her frameworks are "React"
    When she opens the Hiring view with family <value>
    Then Fullstack is selected
    And no error is shown

    Examples:
      | value              | why                                    |
      | ""                 | empty                                  |
      | "mobile"           | a real family she does not target      |
      | "other"            | a target family with no phrases        |
      | "Fullstack"        | wrong case                             |
      | "frontend_senior"  | not a family key                       |
      | "senior_frontend " | trailing space                         |
      | "%3Cscript%3E"     | markup                                 |

  @boundary @phase1 @ac-2.2
  Scenario: A single target family with phrases is shown as the only choice
    Given her target Role families are Frontend and Other
    When she opens the Hiring view
    Then the Role family choice offers only Frontend
    And Frontend is selected

  @boundary @phase1 @ac-2.2
  Scenario: All 12 families with phrases are offered when all 13 are targeted
    Given all 13 Role families are her target Role families
    When she opens the Hiring view
    Then the Role family choice offers 12 families in EPIC-0006 display order
    And Other is not offered

  @sad @phase1 @ac-2.2 @ac-3.8
  Scenario: A family value bookmarked before the family was untargeted falls back on the next load
    Given her target Role families are Frontend and Backend
    And she bookmarked the Hiring view with family "backend"
    When she saves Job criteria with target Role families Frontend only
    And she opens the bookmark
    Then Frontend is selected
    And no link contains a Backend phrase

  # ── Technology groups (AC 2.3) ──────────────────────────────

  @happy @phase1 @ac-2.3
  Scenario: Technology terms are Frameworks then Technologies in saved order and entered form
    Given her target Role families are Frontend only
    And her frameworks, in saved order, are "nestjs" and "React"
    And her technologies, in saved order, are "postgreSQL" and "AWS"
    When she opens the Hiring view
    Then the technology clause is ("nestjs" OR "React" OR "postgreSQL" OR "AWS")

  @happy @phase1 @ac-2.3
  Scenario: A hiring group is labelled by its technology terms
    Given her target Role families are Frontend only
    And her frameworks are "React" and "Next.js" and her technologies are "TypeScript"
    When she opens the Hiring view
    Then the hiring group is labelled "React, Next.js, TypeScript"

  @happy @phase1 @ac-2.3 @r1
  Scenario: Hiring groups hold 4 terms while the Stack posts groups keep 8
    Given her target Role families are Frontend only
    And she has 20 frameworks and 5 technologies
    When she opens the Hiring view and the Stack posts view
    Then the Hiring view shows 7 hiring groups, the first 6 holding 4 terms and the last holding 1
    And the Stack posts view shows 4 search groups, exactly as EPIC-0005 builds them

  @boundary @phase1 @ac-2.3 @r1
  Scenario Outline: Technology terms are split in order into groups of up to 4
    Given her target Role families are Frontend only
    And <frameworks> frameworks "F1" to "F<frameworks>" and <technologies> technologies "T1" to "T<technologies>" are stored in that order
    When she opens the Hiring view
    Then the section shows <groups> hiring groups
    And the last group holds <last> technology terms
    And every hiring group has 1 LinkedIn link, 1 Google link and 1 query string

    Examples:
      | frameworks | technologies | groups | last |
      | 1          | 0            | 1      | 1    |
      | 0          | 1            | 1      | 1    |
      | 4          | 0            | 1      | 4    |
      | 5          | 0            | 2      | 1    |
      | 3          | 2            | 2      | 1    |
      | 2          | 2            | 1      | 4    |
      | 20         | 19           | 10     | 3    |
      | 20         | 20           | 10     | 4    |

  @boundary @phase1 @ac-2.3 @r1
  Scenario: A hiring group can span the boundary between Frameworks and Technologies
    Given her target Role families are Frontend only
    And her frameworks, in order, are "React", "Next.js", "Vue"
    And her technologies, in order, are "TypeScript", "GraphQL"
    When she opens the Hiring view
    Then hiring group 1 is labelled "React, Next.js, Vue, TypeScript"
    And hiring group 2 is labelled "GraphQL"

  @boundary @phase1 @ac-2.3 @r1
  Scenario: Every hiring group repeats the same hiring clause, its own technologies and the hint clause
    Given her target Role families are Frontend only
    And she has 5 frameworks
    And her Job Preferences accept remote work only
    When she opens the Hiring view
    Then both hiring groups' LinkedIn expressions start with the hiring clause followed by AND and the group's technology clause
    And no LinkedIn expression contains "remote"
    And both query strings end with ("remote")

  @boundary @phase1 @ac-2.3
  Scenario: A term containing spaces stays one quoted term
    Given her target Role families are Frontend only
    And her technologies are "Google Cloud" and "React Native" and she has no frameworks
    When she opens the Hiring view
    Then the technology clause is ("Google Cloud" OR "React Native")

  # ── Hiring phrases (AC 2.4) ─────────────────────────────────

  @happy @phase1 @ac-2.4
  Scenario: Every hiring query starts with the fixed hiring clause in order
    Given her target Role families are Frontend and Backend
    And her frameworks are "React"
    When she opens the Hiring view for each of Frontend and Backend
    Then every LinkedIn expression begins with ("we're hiring" OR "now hiring")
    And every Google q value and query string begins with ("we're hiring" OR "we are hiring" OR "now hiring" OR "join our team")

  @happy @phase1 @ac-2.4
  Scenario Outline: No hiring query contains an exclusion of hiring posts
    Given her target Role families are Frontend only
    And she has 40 Job criteria terms
    And her Job Preferences accept remote work, accept relocation and need sponsorship for relocation
    When she opens the Hiring view
    Then no LinkedIn expression, Google q value or query string contains <term>

    Examples:
      | term          |
      | "NOT hiring"  |
      | "-hiring"     |
      | "-job"        |
      | " NOT "       |

  # ── Eligibility hint terms (AC 2.5, 2.6) ────────────────────

  @happy @phase1 @ac-2.5
  Scenario Outline: Hint terms follow the Candidate's Job Preferences
    Given her target Role families are Frontend only
    And her frameworks are "React"
    And her Job Preferences have remote accepted <remote>, relocation accepted <relocation> and sponsorship needed for relocation <sponsorship>
    When she opens the Hiring view
    Then the group's query string ends with <ending>

    Examples:
      | remote | relocation | sponsorship | ending                                              |
      | true   | true       | true        | ("React") ("remote" OR "relocation" OR "visa sponsorship") |
      | true   | true       | false       | ("React") ("remote" OR "relocation")                |
      | true   | false      | true        | ("React") ("remote")                                |
      | true   | false      | false       | ("React") ("remote")                                |
      | false  | true       | true        | ("React") ("relocation" OR "visa sponsorship")      |
      | false  | true       | false       | ("React") ("relocation")                            |
      | false  | false      | true        | ("React")                                           |
      | false  | false      | false       | ("React")                                           |

  @happy @phase1 @ac-2.5
  Scenario: The Operator's current Job Preferences give all three hint terms
    Given "ada@example.com" is the Operator with Job Preferences version 1 (all three values true)
    And her target Role families are Frontend only
    And her frameworks are "React"
    When she opens the Hiring view
    Then the hint clause is ("remote" OR "relocation" OR "visa sponsorship")

  @empty-state @phase1 @ac-2.5
  Scenario: A Candidate with no Job Preferences yet gets no hint clause
    Given "bola@example.com" is signed in and has not finished Onboarding, so she has no Job Preferences
    And her target Role families are Backend only
    And her frameworks are "Django"
    When she opens the Hiring view
    Then the LinkedIn expression ends with AND ("Django")
    And no link or query string contains "remote", "relocation" or "visa sponsorship"

  @happy @phase1 @ac-2.5
  Scenario: Hint terms are never shown or stored as an Eligibility result
    Given her target Role families are Frontend only
    And her Job Preferences accept remote work, accept relocation and need sponsorship for relocation
    When she opens the Hiring view
    Then the view labels no hiring group, link or term as eligible, met, unverified or violated
    And no Eligibility result is created or changed

  @happy @phase1 @ac-2.6 @ac-3.5
  Scenario: Pay floor, hours, excluded countries, excluded industries, employment types and seniority floor add no hint terms
    Given her target Role families are Frontend only
    And her frameworks are "React"
    And her Job Preferences accept no remote work and no relocation
    And her settings hold a pay floor of 80000 USD, hours "full-time", excluded relocation country "Oman", excluded industry "Gambling", employment type "contract" and a seniority floor of senior
    When she opens the Hiring view
    Then the query string is site:linkedin.com/posts ("we're hiring" OR "we are hiring" OR "now hiring" OR "join our team") ("frontend engineer" OR "frontend developer" OR "front-end engineer") ("React") -("Oman")
    And the decoded LinkedIn "keywords" is ("we're hiring" OR "now hiring") AND ("React")
    And no link or query string contains "80000", "full-time", "Gambling", "contract", "senior", "intern" or "junior"

  @happy @phase1 @ac-3.5 @ac-3.2
  Scenario: Excluded relocation countries are negated on Google, by display name, in stored order
    Given her target Role families are Frontend only
    And her frameworks are "React"
    And her Job Preferences exclude relocation to Oman, India and Pakistan
    When she opens the Hiring view
    Then the query string ends with ("React") -("Oman" OR "India" OR "Pakistan")
    And the decoded Google "q" contains the same negation group
    And the decoded LinkedIn "keywords" is ("we're hiring" OR "now hiring") AND ("React")
    And the LinkedIn link contains no country name

  # ── Clause rules (AC 3.2, 3.3) ──────────────────────────────

  @happy @phase1 @ac-3.5 @ac-3.2
  Scenario: Saved search countries target the links; LinkedIn keeps the technologies
    Given her target Role families are Frontend only
    And her frameworks are "React"
    And her saved search countries are Saudi Arabia, United Arab Emirates and Qatar
    And her Job Preferences accept remote work and no relocation
    When she opens the Hiring view
    Then the query string contains ("Saudi Arabia" OR "riyadh" OR "jeddah" OR "United Arab Emirates" OR "uae" OR "dubai" OR "abu dhabi" OR "Qatar" OR "doha" OR "remote")
    And the decoded LinkedIn "keywords" is ("React") AND ("Saudi Arabia" OR "United Arab Emirates" OR "Qatar" OR "remote")
    And no LinkedIn expression contains "we're hiring"

  @empty-state @phase1 @ac-3.5
  Scenario: No saved search countries leave every clause as it was
    Given her target Role families are Frontend only
    And her frameworks are "React"
    And she has saved no search countries
    When she opens the Hiring view
    Then the decoded LinkedIn "keywords" is ("we're hiring" OR "now hiring") AND ("React")
    And the query string is site:linkedin.com/posts ("we're hiring" OR "we are hiring" OR "now hiring" OR "join our team") ("frontend engineer" OR "frontend developer" OR "front-end engineer") ("React")

  @happy @phase1 @ac-3.2
  Scenario: Clauses appear in the order hiring, role, technology, hint
    Given her target Role families are Backend only
    And her technologies are "Go"
    And her Job Preferences accept relocation only
    When she opens the Hiring view
    Then the decoded LinkedIn "keywords" is ("we're hiring" OR "now hiring") AND ("Go")
    And the decoded Google "q" is site:linkedin.com/posts ("we're hiring" OR "we are hiring" OR "now hiring" OR "join our team") ("backend engineer" OR "backend developer" OR "back-end engineer") ("Go") ("relocation")

  @boundary @phase1 @ac-3.2
  Scenario: A single-phrase family gives a single-term role clause that is still quoted and parenthesised
    Given her target Role families are Product engineering only
    And her frameworks are "React"
    And she has no Job Preferences
    When she opens the Hiring view
    Then the decoded LinkedIn "keywords" is ("we're hiring" OR "now hiring") AND ("React")
    And the decoded Google "q" contains ("product engineer")

  @empty-state @phase1 @ac-3.3 @ac-3.2 @r1
  Scenario: With both technology lists empty the view shows exactly one group with no technology clause
    Given her target Role families are Frontend only
    And she has no frameworks and no technologies
    And her Job Preferences accept remote work only
    When she opens the Hiring view
    Then the section shows exactly 1 hiring group
    And the group is labelled "Any technology" (C-HP-GROUP-ANY)
    And its decoded LinkedIn "keywords" is ("we're hiring" OR "now hiring") AND ("frontend engineer" OR "frontend developer")
    And its query string is site:linkedin.com/posts ("we're hiring" OR "we are hiring" OR "now hiring" OR "join our team") ("frontend engineer" OR "frontend developer" OR "front-end engineer") ("remote")

  @empty-state @phase1 @ac-3.3 @r1
  Scenario: With both technology lists empty a note links to Settings Job criteria
    Given her target Role families are Frontend only
    And she has no frameworks and no technologies
    When she opens the Hiring view
    Then the section shows the note "No frameworks or technologies saved, so these links match any technology." (C-HP-ANYTECH-NOTE)
    And the note's link "Add job criteria" (C-HP-ANYTECH-NOTE-LINK) leads to the Job criteria section in Settings

  @empty-state @phase1 @ac-3.3 @ac-2.5
  Scenario: No technologies and no Job Preferences give hiring and role clauses only
    Given her target Role families are Frontend only
    And she has no frameworks, no technologies and no Job Preferences
    When she opens the Hiring view
    Then the decoded LinkedIn "keywords" is ("we're hiring" OR "now hiring") AND ("frontend engineer" OR "frontend developer")

  # ── Encoding (AC 3.1, 3.4, 3.5, 3.9) ────────────────────────

  @happy @phase1 @ac-3.4 @ac-3.5 @ac-3.9
  Scenario Outline: Terms with reserved URL characters survive encoding in every hiring link
    Given her target Role families are Software engineering only
    And her technologies are "<term>" and she has no frameworks
    And she has no Job Preferences
    When she opens the Hiring view
    Then the raw LinkedIn "keywords" value contains "<encoded>" and no literal "<raw char>"
    And the decoded LinkedIn "keywords" is ("we're hiring" OR "now hiring") AND ("<term>")
    And the decoded Google "q" is site:linkedin.com/posts ("we're hiring" OR "we are hiring" OR "now hiring" OR "join our team") ("software engineer" OR "software developer") ("<term>")

    Examples:
      | term   | raw char | encoded |
      | C#     | #        | %23     |
      | C++    | +        | %2B     |
      | CI/CD  | /        | %2F     |
      | .NET   | "        | %22     |

  @happy @phase1 @ac-3.4
  Scenario: The apostrophe in "we're hiring" is encoded in the LinkedIn and Google links
    Given her target Role families are Frontend only
    And her frameworks are "React"
    When she opens the Hiring view
    Then the raw LinkedIn "keywords" value and the raw Google "q" value contain no literal "'"
    And both decode to text containing "we're hiring" with a straight apostrophe

  @happy @phase1 @ac-3.4
  Scenario: Every LinkedIn parameter value is percent-encoded, including the quotes in sortBy and datePosted
    Given her target Role families are Frontend only
    And her frameworks are "React"
    When she opens the Hiring view
    Then the raw LinkedIn "sortBy" value is "%22date_posted%22"
    And the raw LinkedIn "datePosted" value is "%22past-week%22"

  @happy @phase1 @ac-3.6
  Scenario: A Google Alerts query string shows terms unencoded
    Given her target Role families are Software engineering only
    And her technologies are "C#" and "CI/CD" and she has no frameworks
    And she has no Job Preferences
    When she opens the Hiring view
    Then the query string is site:linkedin.com/posts ("we're hiring" OR "we are hiring" OR "now hiring" OR "join our team") ("software engineer" OR "software developer") ("C#" OR "CI/CD")

  # ── One function, Stack posts unchanged (AC 3.1) ────────────

  @happy @phase1 @ac-3.1
  Scenario: Stack posts links are byte-for-byte unchanged
    Given her frameworks are "React" and "Next.js" and her technologies are "TypeScript"
    And the Stack posts links recorded for these values before EPIC-0007
    When she opens the Stack posts view
    Then every Stack posts link and query string equals the recorded one
    And each Stack posts LinkedIn expression still ends with "NOT hiring"
    And each Stack posts Google q value still ends with "-hiring -job"

  @happy @phase1 @ac-3.1 @ac-4.1
  Scenario: The Hiring view and the daily summary build equal hiring links for the same inputs
    Given her target Role families are Frontend and Fullstack
    And her frameworks are "React" and her technologies are "TypeScript"
    And her Job Preferences accept remote work only
    When the Hiring view is loaded with no family value and her daily summary is rendered from the same stored settings
    Then every LinkedIn link and Google link in the summary's "Hiring search links" part equals the matching link on the Hiring view for Frontend

  # ── Freshness (AC 3.8) ──────────────────────────────────────

  @happy @phase1 @ac-3.8
  Scenario Outline: After a settings save the next page load uses the new values
    Given her target Role families are Frontend only, her frameworks are "React" and her Job Preferences accept remote work only
    And she has loaded the Hiring view
    When she saves <change>
    And she loads the Hiring view again
    Then <result>

    Examples:
      | change                                                  | result                                                        |
      | Job criteria with frameworks "Vue"                       | the only hiring group is labelled "Vue"                       |
      | Job criteria with target Role families Backend only      | the role clause is the Backend clause                         |
      | Job Preferences with relocation accepted and no remote   | the hint clause is ("relocation")                             |

  @happy @phase1 @ac-3.8
  Scenario: An already-open Hiring view keeps the values it loaded with until reloaded
    Given her frameworks are "React"
    And she has the Hiring view open in tab A showing the group "React"
    When she saves Job criteria with frameworks "Vue" in tab B
    Then tab A still shows the group "React" until it is reloaded

  @happy @phase1 @phase3 @ac-3.8 @r4
  Scenario: Changing settings never changes registered Hiring Alert feeds or stored Hiring posts
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    And she has a Hiring Alert feed labelled "Frontend hiring"
    And she has a stored Hiring post with matched technologies "React"
    When she saves Job criteria with frameworks "Vue", target Role families Backend only, and Job Preferences with no remote work
    Then the Hiring Alert feed "Frontend hiring" still has the same URL and label
    And the Hiring post still has matched technologies "React"
    And the number of her stored Hiring posts is unchanged

  @concurrent @phase1 @ac-3.8
  Scenario: A page load during a settings save shows either the old or the new values, never a mix
    Given her frameworks are "React" and "Vue" and her target Role families are Frontend only
    When she saves Job criteria with frameworks "Svelte" and target Role families Backend only while the Hiring view loads in another tab
    Then that tab shows either the Frontend clause with "React, Vue" or the Backend clause with "Svelte"

  # ── Empty state: no target family with phrases (AC 3.7) ─────

  @empty-state @phase1 @ac-3.7 @r1
  Scenario: With only Other targeted the section explains why and links to Settings Role families
    Given her target Role families are Other only
    And her frameworks are "React"
    When she opens the Hiring view
    Then the "Hiring search links" section shows the empty state "No role family to search for" (C-HP-NOFAMILY-TITLE)
    And it says "Hiring searches need job titles, and Other has none. Choose another role family in your job criteria." (C-HP-NOFAMILY-BODY)
    And its link "Choose role families" (C-HP-NOFAMILY-ACTION) leads to the Role families field in Settings Job criteria
    And the section shows no LinkedIn link, no Google link, no query string and no Role family choice

  @empty-state @phase1 @ac-3.7
  Scenario: The empty-state link opens Settings at Role families
    Given her target Role families are Other only
    And she is on the Hiring view
    When she follows the empty-state link
    Then Settings opens at the Role families field of Job criteria

  @empty-state @phase1 @ac-3.7 @ac-2.2 @r1
  Scenario: A family value in the URL does not override the empty state
    Given her target Role families are Other only
    When she opens the Hiring view with family "senior_frontend"
    Then the section shows the empty state "No role family to search for" (C-HP-NOFAMILY-TITLE)
    And no link or query string is shown

  @empty-state @phase1 @ac-3.7 @ac-3.3 @r1
  Scenario: No target family and no technologies shows only the no-family empty state
    Given her target Role families are Other only
    And she has no frameworks and no technologies
    When she opens the Hiring view
    Then the section shows the empty state "No role family to search for" (C-HP-NOFAMILY-TITLE)
    And the C-HP-ANYTECH-NOTE note is not shown

  @empty-state @phase1 @phase2 @ac-3.7 @r1 @r3
  Scenario: The no-family empty state does not hide "Check this job"
    Given Phases 2 and 1 have shipped
    And her target Role families are Other only
    When she opens the Hiring view
    Then the "Check this job" section is shown with its URL field
    And the C-HP-HINT note is not rendered
    And it shows the help text C-HP-CHECK-HELP-SOLO, not C-HP-CHECK-HELP (see hiring-view.feature)

  # ── Build, never fetch (AC 3.9, 10.2, 10.3) ─────────────────

  @happy @phase1 @ac-3.9 @ac-10.3
  Scenario: Building hiring links makes no network request
    Given her target Role families are Frontend only and her frameworks are "React"
    When Eve builds the hiring links for the Hiring view
    Then Eve makes no outbound network request

  @happy @phase1 @ac-3.9 @ac-10.2
  Scenario: Building hiring links makes no AI call and records no spend
    Given her target Role families are Frontend only and her frameworks are "React"
    When Eve builds the hiring links for the Hiring view
    Then no AI provider is called
    And no spend is recorded

  @happy @phase1 @ac-3.9
  Scenario: Building hiring links writes nothing to the database
    Given her target Role families are Frontend only and her frameworks are "React"
    When Eve builds the hiring links for the Hiring view
    Then no database row is created, changed or deleted

  @duplicate @phase1 @ac-3.9
  Scenario: Loading the Hiring view twice builds identical links and writes nothing
    Given her target Role families are Frontend only, her frameworks are "React" and her technologies are "TypeScript"
    When she opens the Hiring view twice
    Then both loads show identical links and query strings
    And no database row is created or changed

  @happy @phase1 @ac-3.9
  Scenario: Hiring links are shown without a recorded Alert feed verification
    Given no Alert feed verification is recorded
    And her target Role families are Frontend only and her frameworks are "React"
    When she opens the Hiring view
    Then the hiring group shows its LinkedIn link, its Google link and its query string

  @happy @phase1 @ac-3.9 @ac-10.2
  Scenario: Hiring links are shown during a cost-ceiling pause
    Given the cost ceiling has paused paid work
    And her target Role families are Frontend only and her frameworks are "React"
    When she opens the Hiring view
    Then the hiring group shows its LinkedIn link, its Google link and its query string

  @happy @phase1 @ac-3.9
  Scenario: Hiring links are shown during a global pause
    Given the global pause is on
    And her target Role families are Frontend only and her frameworks are "React"
    When she opens the Hiring view
    Then the hiring group shows its LinkedIn link, its Google link and its query string

  # ── Unit-test cases required by AC 3.9 ──────────────────────

  @happy @phase1 @ac-3.9 @r1
  Scenario Outline: The hiring link builder unit test covers the PRD's required inputs
    Given the hiring link builder is called directly with <inputs>
    Then it returns <result>
    And it performs no I/O

    Examples:
      | inputs                                                                     | result                                                                     |
      | the AC 3.4 example (Frontend, React, TypeScript, all three hints)           | the AC 3.4 LinkedIn expression and the matching Google q value             |
      | Frontend, no frameworks, no technologies, all three hints                   | 1 group with no technology clause                                          |
      | Frontend, "React", remote only                                              | a hint clause ("remote")                                                   |
      | Frontend, "React", no Job Preferences                                       | no hint clause                                                             |
      | Software engineering, technologies "C#", "C++", "CI/CD"                     | the terms quoted as entered and percent-encoded in each URL               |
      | Frontend, 40 technology terms                                               | 10 groups of 4                                                             |

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   65  (65 automated, 0 @manual) — 8 are Scenario Outlines (r5: "Before Phase 3 ships" removed, was 66)
# Path coverage:     happy, validation, boundary, sad, duplicate, empty-state, concurrent, permission (via
#                    tenancy in hiring-view.feature)
# Gaps:              None. r1: HIRING_GROUP is 4 (architecture.r1.md SA-1), so the 40-term maximum is
#                    10 hiring groups; AC 3.9's "(5 groups)" is superseded for hiring links.
# ─────────────────────────────────────────────────────────────────────
