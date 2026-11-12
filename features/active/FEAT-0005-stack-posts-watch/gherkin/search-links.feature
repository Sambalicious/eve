# Source: EPIC-0005 prd.r1.md — User stories 1, 2; Acceptance criteria 2.1-2.10 (plus 1.4, 6.4, 6.5)
# Terms come from EPIC-0004 Job criteria: Frameworks then Technologies, order saved, form entered.
# EPIC-0004 AC 3.1 forbids double quotes in entries; AC 3.3/3.7 make entries unique after normalisation;
#   the EPIC-0004 maximum is 40 entries across both lists.
# Parameter values are asserted after percent-decoding, plus a check that reserved characters arrive
#   encoded. The PRD fixes "percent-encoded" but not the space form (%20 or +); either decodes the same.
# A "group" is up to 8 consecutive terms (AC 2.2). Each group has one LinkedIn link, two Google links
#   (posts, articles) and two Google Alerts query strings (posts, articles).
# r2: Empty-state, hint and Alerts instruction text quotes copy-deck.md and cites its C-SP-* key.

Feature: Search links built from Job criteria
  As the Candidate
  I want Eve to build LinkedIn and Google search links and Google Alerts query strings from my saved frameworks and technologies
  So that I can open a fresh search for stack posts in one click and create matching alerts without writing operators

  Background:
    Given the Candidate is signed in to the dashboard with their Google account

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-2.1 @ac-2.3
  Scenario: Terms are Frameworks then Technologies, each quoted, joined with OR in parentheses
    Given the stored frameworks are "Next.js" and "NestJS"
    And the stored technologies are "TypeScript"
    When the Candidate opens the Stack posts page
    Then the "Search links" section shows 1 group
    And the group expression is ("Next.js" OR "NestJS" OR "TypeScript")

  @happy @ac-2.1
  Scenario: Terms keep the saved order and the entered form
    Given the stored frameworks, in saved order, are "nestjs" and "React"
    And the stored technologies, in saved order, are "postgreSQL" and "AWS"
    When the Candidate opens the Stack posts page
    Then the group expression is ("nestjs" OR "React" OR "postgreSQL" OR "AWS")

  @happy @ac-2.2
  Scenario: A group is labelled by its terms
    Given the stored frameworks are "React" and "Next.js"
    And the stored technologies are "TypeScript"
    When the Candidate opens the Stack posts page
    Then the group is labelled "React, Next.js, TypeScript"

  @happy @ac-2.4
  Scenario: The LinkedIn content search link for a group
    Given the stored frameworks are "Next.js" and "NestJS"
    And no technologies are stored
    When the Candidate opens the Stack posts page
    Then the group's LinkedIn link has the base "https://www.linkedin.com/search/results/content/"
    And its decoded "keywords" parameter is ("Next.js" OR "NestJS") NOT hiring
    And its decoded "sortBy" parameter is "date_posted" including the double quotes
    And its decoded "datePosted" parameter is "past-week" including the double quotes

  @happy @ac-2.5
  Scenario: The Google posts search link for a group
    Given the stored frameworks are "Next.js" and "NestJS"
    And no technologies are stored
    When the Candidate opens the Stack posts page
    Then the group's Google posts link has the base "https://www.google.com/search"
    And its decoded "q" parameter is site:linkedin.com/posts ("Next.js" OR "NestJS") -hiring -job
    And its "tbs" parameter is "qdr:w"

  @happy @ac-2.5
  Scenario: The Google articles search link for a group
    Given the stored frameworks are "Next.js" and "NestJS"
    And no technologies are stored
    When the Candidate opens the Stack posts page
    Then the group's Google articles link has the base "https://www.google.com/search"
    And its decoded "q" parameter is site:linkedin.com/pulse ("Next.js" OR "NestJS") -hiring -job
    And its "tbs" parameter is "qdr:w"

  @happy @ac-2.6
  Scenario: Two copyable Google Alerts query strings per group, without URL or time filter
    Given the stored frameworks are "Next.js" and "NestJS"
    And no technologies are stored
    When the Candidate opens the Stack posts page
    Then the group shows the plain-text query string site:linkedin.com/posts ("Next.js" OR "NestJS") -hiring -job
    And the group shows the plain-text query string site:linkedin.com/pulse ("Next.js" OR "NestJS") -hiring -job
    And each query string has its own copy button
    And neither query string contains "https://", "tbs" or "qdr:w"

  @happy @ac-2.6
  Scenario Outline: Copying a Google Alerts query string puts exactly that string on the clipboard
    Given the stored frameworks are "Next.js" and "NestJS"
    And no technologies are stored
    When the Candidate activates the copy button for the <kind> query string
    Then the clipboard holds exactly <text>

    Examples:
      | kind     | text                                                            |
      | posts    | site:linkedin.com/posts ("Next.js" OR "NestJS") -hiring -job    |
      | articles | site:linkedin.com/pulse ("Next.js" OR "NestJS") -hiring -job    |

  # r2: instruction text C-SP-ALERTQ-HOWTO, link text C-SP-ALERTQ-OPEN
  @happy @ac-2.6 @ac-1.4
  Scenario: The page links to Google Alerts and explains how to create an RSS alert
    Given the stored frameworks are "React"
    When the Candidate opens the Stack posts page
    And expands "Google Alerts queries" for the group "React"
    Then next to the query strings there is a link "Open Google Alerts" to "https://www.google.com/alerts"
    And the instruction reads "Create an alert with a query, set "Deliver to" to "RSS feed", then paste the feed URL under Alert feeds."

  # r2: hint text C-SP-LINKS-DESC
  @happy @ac-2.7
  Scenario: The page says excluding hiring posts is a hint, not a guarantee
    Given the stored frameworks are "React"
    When the Candidate opens the Stack posts page
    Then the "Search links" section shows "Past-week searches from your job criteria. Excluding hiring posts is a hint to LinkedIn and Google, so some results will still be hiring posts or job ads."

  @happy @ac-2.8
  Scenario: After a Job criteria save the next page load uses the new terms
    Given the stored frameworks are "React"
    And the Candidate has loaded the Stack posts page showing the group "React"
    When the Candidate saves Job criteria with frameworks "Vue" and "Nuxt"
    And loads the Stack posts page again
    Then the only group is labelled "Vue, Nuxt"
    And no link or query string contains "React"

  @happy @ac-2.8
  Scenario: An already-open page keeps the terms it loaded with until reloaded
    Given the stored frameworks are "React"
    And the Candidate has loaded the Stack posts page in tab A showing the group "React"
    When the Candidate saves Job criteria with frameworks "Vue" in tab B
    Then tab A still shows the group "React" until it is reloaded

  @happy @ac-2.8 @ac-5.6
  Scenario: Changing Job criteria leaves stored Stack posts and registered Alert feeds unchanged
    Given the stored frameworks are "React"
    And the Alert feed labelled "React posts" is registered
    And the Stack post "https://www.linkedin.com/posts/ada-obi_react-activity-7250000000000000000-abcd" is stored with matched technologies "React"
    When the Candidate saves Job criteria with frameworks "Vue" and no technologies
    Then the Alert feed "React posts" is still registered with the same URL and label
    And the Stack post still has matched technologies "React"
    And the number of stored Stack posts is unchanged

  # ── Encoding ────────────────────────────────────────────────

  @happy @ac-2.4 @ac-2.5
  Scenario Outline: Terms with reserved URL characters survive encoding in every link
    Given the stored frameworks are "<term>"
    And no technologies are stored
    When the Candidate opens the Stack posts page
    Then the raw LinkedIn "keywords" value contains "<encoded>" and no literal "<raw char>"
    And the decoded LinkedIn "keywords" parameter is ("<term>") NOT hiring
    And the decoded Google posts "q" parameter is site:linkedin.com/posts ("<term>") -hiring -job
    And the decoded Google articles "q" parameter is site:linkedin.com/pulse ("<term>") -hiring -job

    Examples:
      | term   | raw char | encoded |
      | C#     | #        | %23     |
      | C++    | +        | %2B     |
      | CI/CD  | /        | %2F     |
      | .NET   | "        | %22     |

  @happy @ac-2.4
  Scenario: Every LinkedIn parameter value is percent-encoded, including the quotes in sortBy and datePosted
    Given the stored frameworks are "React"
    When the Candidate opens the Stack posts page
    Then the raw LinkedIn "sortBy" value is "%22date_posted%22"
    And the raw LinkedIn "datePosted" value is "%22past-week%22"

  @happy @ac-2.6
  Scenario: A Google Alerts query string shows the term unencoded
    Given the stored technologies are "C#" and "CI/CD"
    And no frameworks are stored
    When the Candidate opens the Stack posts page
    Then the posts query string is site:linkedin.com/posts ("C#" OR "CI/CD") -hiring -job

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-2.2
  Scenario Outline: Terms are split in order into groups of up to 8
    Given <frameworks> frameworks named "F1" to "F<frameworks>" are stored in that order
    And <technologies> technologies named "T1" to "T<technologies>" are stored in that order
    When the Candidate opens the Stack posts page
    Then the "Search links" section shows <groups> groups
    And the last group holds <last size> terms

    Examples:
      | frameworks | technologies | groups | last size |
      | 1          | 0            | 1      | 1         |
      | 0          | 1            | 1      | 1         |
      | 8          | 0            | 1      | 8         |
      | 9          | 0            | 2      | 1         |
      | 5          | 4            | 2      | 1         |
      | 16         | 0            | 2      | 8         |
      | 17         | 0            | 3      | 1         |
      | 20         | 19           | 5      | 7         |
      | 20         | 20           | 5      | 8         |

  @boundary @ac-2.1 @ac-2.2
  Scenario: A group can span the boundary between Frameworks and Technologies
    Given the stored frameworks, in order, are "React", "Next.js", "Vue", "Nuxt", "Svelte", "Angular"
    And the stored technologies, in order, are "TypeScript", "GraphQL", "PostgreSQL"
    When the Candidate opens the Stack posts page
    Then group 1 is labelled "React, Next.js, Vue, Nuxt, Svelte, Angular, TypeScript, GraphQL"
    And group 2 is labelled "PostgreSQL"

  @boundary @ac-2.2
  Scenario: At the 40-term maximum every group has its full set of links and query strings
    Given 40 Job criteria terms are stored across Frameworks and Technologies
    When the Candidate opens the Stack posts page
    Then the "Search links" section shows 5 groups
    And each group has 1 LinkedIn link, 2 Google links and 2 copyable Google Alerts query strings
    And every one of the 40 terms appears in exactly one group

  @boundary @ac-2.1
  Scenario: Only Frameworks stored
    Given the stored frameworks are "React" and "Vue"
    And no technologies are stored
    When the Candidate opens the Stack posts page
    Then the group expression is ("React" OR "Vue")

  @boundary @ac-2.1
  Scenario: Only Technologies stored
    Given no frameworks are stored
    And the stored technologies are "Go" and "Kubernetes"
    When the Candidate opens the Stack posts page
    Then the group expression is ("Go" OR "Kubernetes")

  @boundary @ac-2.3
  Scenario: A single-term group is still quoted and parenthesised
    Given the stored frameworks are "React"
    And no technologies are stored
    When the Candidate opens the Stack posts page
    Then the group expression is ("React")

  @boundary @ac-2.3
  Scenario: A term containing spaces stays one quoted term
    Given the stored technologies are "Google Cloud" and "React Native"
    And no frameworks are stored
    When the Candidate opens the Stack posts page
    Then the group expression is ("Google Cloud" OR "React Native")

  # ── Duplicate ───────────────────────────────────────────────

  @duplicate @ac-2.1
  Scenario: The same term in Frameworks and Technologies cannot be stored, so no term repeats in links
    Given the stored frameworks are "React"
    When the Candidate tries to save Job criteria with technology "react"
    Then EPIC-0004 refuses the save as a duplicate
    And the group expression on the Stack posts page is still ("React")

  @duplicate @ac-2.10
  Scenario: Loading the page twice builds identical links and writes nothing
    Given the stored frameworks are "React" and the stored technologies are "TypeScript"
    When the Candidate opens the Stack posts page twice
    Then both loads show identical links and query strings
    And no database row is created or changed

  # ── Empty state ─────────────────────────────────────────────

  # r2: empty-state copy C-SP-LINKS-EMPTY-TITLE, -BODY, -ACTION
  @empty-state @ac-2.9
  Scenario: With no frameworks and no technologies the section explains why and links to Settings
    Given no frameworks and no technologies are stored
    When the Candidate opens the Stack posts page
    Then the "Search links" section shows no LinkedIn link, no Google link and no query string
    And it shows the empty state "No frameworks or technologies saved"
    And the empty state shows "Search links are built from the Frameworks and Technologies in your job criteria."
    And its link "Add job criteria" leads to the Job criteria section in Settings

  # r2: link text C-SP-LINKS-EMPTY-ACTION
  @empty-state @ac-2.9
  Scenario: The empty-state link opens the Job criteria section in Settings
    Given no frameworks and no technologies are stored
    And the Candidate is on the Stack posts page
    When the Candidate follows the empty-state link "Add job criteria"
    Then Settings opens at the Job criteria section

  # r2: empty-state copy C-SP-LINKS-EMPTY-TITLE, -ACTION
  @empty-state @ac-2.9 @ac-2.8
  Scenario: Clearing every term turns the links into the empty state on the next load
    Given the stored frameworks are "React"
    When the Candidate saves Job criteria with no frameworks and no technologies
    And opens the Stack posts page
    Then the "Search links" section shows the empty state "No frameworks or technologies saved"
    And its link "Add job criteria" leads to the Job criteria section in Settings

  @empty-state @ac-2.9
  Scenario: Empty Job criteria do not hide the Alert feeds or Posts sections
    Given no frameworks and no technologies are stored
    And the Alert feed verification is recorded
    And the Alert feed labelled "React posts" is registered
    When the Candidate opens the Stack posts page
    Then the "Alert feeds" section lists "React posts"
    And the "Posts" section is shown

  # ── No fetch, no AI, no write ───────────────────────────────

  @happy @ac-2.10 @ac-6.4
  Scenario: Building links makes no network request
    Given the stored frameworks are "React" and the stored technologies are "TypeScript"
    When Eve builds the search links for the Stack posts page
    Then Eve makes no outbound network request

  @happy @ac-2.10 @ac-6.5
  Scenario: Building links makes no AI call and records no spend
    Given the stored frameworks are "React" and the stored technologies are "TypeScript"
    When Eve builds the search links for the Stack posts page
    Then no AI provider is called
    And no spend is recorded

  @happy @ac-2.10
  Scenario: Building links writes nothing to the database
    Given the stored frameworks are "React" and the stored technologies are "TypeScript"
    When Eve builds the search links for the Stack posts page
    Then no database row is created, changed or deleted

  @happy @ac-2.10
  Scenario: Search links are shown without a recorded Alert feed verification
    Given the stored frameworks are "React"
    And no Alert feed verification is recorded
    When the Candidate opens the Stack posts page
    Then the "Search links" section shows the LinkedIn link, the two Google links and the two query strings for "React"

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-2.8
  Scenario: A page load during a Job criteria save shows either the old or the new terms, never a mix
    Given the stored frameworks are "React" and "Vue"
    When the Candidate saves Job criteria with frameworks "Svelte" and "Angular" while the Stack posts page loads in another tab
    Then that tab's groups are either exactly "React, Vue" or exactly "Svelte, Angular"

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   34  (34 automated, 0 @manual) — 3 are Scenario Outlines
# Path coverage:     happy, validation (via encoding), boundary, duplicate, empty-state, concurrent
# Gaps:              Percent-encoding space form (%20 vs +) not fixed by the PRD; asserted after decoding.
#                    Permission covered in stack-posts-page.feature.
# ─────────────────────────────────────────────────────────────────────
