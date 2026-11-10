# Source: EPIC-0009 prd.md — User stories 1–7; Acceptance criteria 1.1–8.8.
# Revises: EPIC-0001 gherkin/tailored-documents.feature, @ac-5.3 sad-path outline (see checklist at the end).
#
# Expected failing terms in this file were not assumed. Each paragraph below was run through
# validateDocument at 1df47755 (feat/apply-anyway, document-claims.ts and claim-check.ts unmodified)
# on 2026-11-10, in a scratch copy outside the repo. The validator's internal form is shown in
# comments where it differs from the as-written term. Backend tests must still confirm them (AC 8.8).
#
# Glossary used by every step:
# - "failure kind": one of unsupported_terms, number_order, no_fact, contact_detail, names_target,
#   unknown_fact, or none (PRD "Terms used below"). The field names that hold the kind and the terms
#   in storage and in the Application detail response are the Architect's; steps name the meaning only.
# - "the alert": the C-DOC-3 destructive alert on the Application detail page.
# - "the alert's failing terms": the terms the alert identifies as failing, read from its accessible
#   text in reading order. The Designer may list them separately or mark them inside the claim line
#   (AC 1.7, open question 2); either way QA reads the identified terms, in order, as exact strings.
# - "the alert shows no term list": the alert identifies no failing term, and shows no term label,
#   no empty list and no empty quotes.
# - "a valid resume" / "a valid cover letter": the GOOD fixture in apps/api/test/documents.int-spec.ts,
#   which passes validation against facts F1–F4.
# - <copy:…>: a copy slot filled by the Copywriter. {document} is "resume" or "cover letter".
#   In a Scenario Outline the runner leaves <copy:…> untouched because no Examples column has that name.

Feature: Blocked claim detail
  As the Candidate
  I want the "Document blocked" alert to say which words or numbers failed and why, truthfully for every reason
  So that I can tell at a glance whether my Career Profile is missing something, the model made a mistake, or Eve applied a rule

  Background:
    Given the Candidate "sam@example.com" is signed in
    And Career Profile version 1 is approved
    And Career Profile version 1 contains the facts:
      | fact id | fact                                                                                         |
      | F1      | Built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd |
      | F2      | Senior Frontend Engineer at Brightwave Ltd, 2021–2024                                        |
      | F3      | Mentored 6 junior developers                                                                 |
      | F4      | Cut release cycle from 2 weeks to 3 days                                                     |
    And the Candidate has the Application "Frontend Engineer, Ads" at "Reddit" in state "prepared"

  # ════════════════════════════════════════════════════════════════════════════
  Rule: 1. Unsupported words or numbers are shown as written (story 1)
  # ════════════════════════════════════════════════════════════════════════════

    # ── Happy path ──────────────────────────────────────────────

    @happy @ac-1.1
    Scenario: An unsupported word blocks the resume and the alert shows the reason, the claim and the term
      Given the model's next reply contains a valid cover letter
      And the model's next reply contains a resume whose summary line is "Built a React and TypeScript merchant dashboard at Brightwave Ltd on the Zorvex platform." citing fact "F1"
      When the Candidate generates Tailored Documents for the Application
      And the Candidate opens the Application detail page
      Then the alert titled <copy:blocked.title> is shown with the message <copy:blocked.reason.unsupported_terms> where {document} is "resume"
      And the alert's claim line is <copy:blocked.claim> where {claim} is "Built a React and TypeScript merchant dashboard at Brightwave Ltd on the Zorvex platform."
      And the alert's failing terms are exactly "Zorvex", labelled <copy:blocked.terms.label.one>

    @happy @ac-1.2
    Scenario Outline: Failing terms are shown as written in the paragraph, never in claim-check's internal form
      Given the model's next reply contains a valid cover letter
      And the model's next reply contains a resume whose summary line is "<paragraph>" citing fact "F1"
      When the Candidate generates Tailored Documents for the Application
      Then the Application is in state "documents_blocked" with failure kind "unsupported_terms"
      And the Application's failing terms are exactly, in order: <shown terms>
      And every failing term occurs in "<paragraph>" when compared case-insensitively

      # Internal forms, never shown: row 1 → lagos, 6, present, 1500000; row 2 → 25.
      Examples:
        | paragraph                                                                                    | shown terms                                                              |
        | I led the Lagos office migration from June 2021 to Present and saved 1.5m in costs.         | "Lagos", "office", "migration", "June", "2021", "Present", "1.5m"        |
        | Built a React and TypeScript merchant dashboard at Brightwave Ltd for twenty-five clients.   | "twenty-five", "clients"                                                 |

    @happy @ac-1.3
    Scenario Outline: Failing terms are de-duplicated case-insensitively and kept in first-appearance order
      Given the model's next reply contains a valid cover letter
      And the model's next reply contains a resume whose summary line is "<paragraph>" citing fact "F1"
      When the Candidate generates Tailored Documents for the Application
      And the Candidate opens the Application detail page
      Then the alert's failing terms are exactly, in reading order: <shown terms>
      And the alert's failing terms are labelled <copy:blocked.terms.label.other>

      Examples:
        | paragraph                                                                                                                     | shown terms                                          |
        | I ran Kubernetes for 14 teams at Brightwave Ltd and kept kubernetes and Terraform upgrades on a 14 day cycle.                | "Kubernetes", "14", "Terraform", "upgrades", "cycle" |
        | Built a React and TypeScript merchant dashboard on Kubernetes for 14 teams at Brightwave Ltd, moving KUBERNETES clusters to Terraform. | "Kubernetes", "14", "clusters", "Terraform"          |

    # ── Boundary ────────────────────────────────────────────────

    @boundary @ac-1.4
    Scenario Outline: A failing term that cannot be found in the paragraph is left out
      # The validator is replaced for this test only, because every term the real validator returns
      # today can be found. This pins what happens if one ever cannot be.
      Given the validator is replaced for this test by one that returns reason "unsupported_claim" for the cover-letter paragraph "I work well in remote teams." with failing terms <validator terms>
      And the model's next reply contains a valid resume
      And the model's next reply contains a cover letter whose only paragraph is "I work well in remote teams." citing fact "F1"
      When the Candidate generates Tailored Documents for the Application
      Then the Application is in state "documents_blocked" with failure kind "unsupported_terms"
      And the Application's failing terms are exactly: <stored terms>

      Examples:
        | validator terms   | stored terms |
        | "remote", "6"     | "remote"     |
        | "6", "1500000"    | (none)       |

    @boundary @ac-1.4
    Scenario: A block with no failing term that can be found shows the reason and claim with no term list
      Given the Application is stored in state "documents_blocked" with:
        | blocked document | cover_letter                  |
        | blocked claim    | I work well in remote teams.  |
        | failure kind     | unsupported_terms             |
        | failing terms    | (empty list)                  |
      When the Candidate opens the Application detail page
      Then the alert shows the message <copy:blocked.reason.unsupported_terms> where {document} is "cover letter"
      And the alert's claim line is <copy:blocked.claim> where {claim} is "I work well in remote teams."
      And the alert shows no term list

    # ── Owner's reproduction ────────────────────────────────────

    @happy @ac-1.5
    Scenario: Owner's reproduction — the Reddit cover letter is blocked on the single word "remote"
      # Fact ids in run-brief.md: FA = 5f16a8f4-fed8-47df-91ad-13011913ba97, FB = 9612468c-…
      Given Career Profile version 2 is approved and contains facts F1 to F4 and the facts:
        | fact id | fact                                                                                                                                                                                                                       |
        | FA      | Acted as the primary frontend partner to product, backend and testing teams, translating ambiguous product requirements into clear technical solutions while identifying scope risks trade offs and reducing implementation rework by 50%. |
        | FB      | Identified and resolved stability issues, leading to a 25% reduction in production crashes and improved error observability across critical user journeys                                                                  |
      And the model's next reply contains a valid resume
      And the model's next reply contains a cover letter whose only paragraph is "I work well in remote teams. I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%." citing facts "FA" and "FB"
      When the Candidate generates Tailored Documents for the Application
      And the Candidate opens the Application detail page
      Then the Application is in state "documents_blocked" with blocked document "cover_letter" and failure kind "unsupported_terms"
      And the alert's failing terms are exactly "remote", labelled <copy:blocked.terms.label.one>
      And the alert's claim line is <copy:blocked.claim> where {claim} is "I work well in remote teams. I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%."

    @happy @ac-1.5 @ac-7.1
    Scenario: Owner's reproduction — the same paragraph without the "remote" sentence passes
      Given Career Profile version 2 is approved and contains facts F1 to F4, "FA" and "FB" as in the scenario above
      And the model's next reply contains a valid resume
      And the model's next reply contains a cover letter whose only paragraph is "I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%." citing facts "FA" and "FB"
      When the Candidate generates Tailored Documents for the Application
      Then the Application is in state "documents_ready"
      And the alert is not shown

    # ── Boundary: term cap ──────────────────────────────────────

    @boundary @ac-1.6
    Scenario: Ten failing terms are all stored and shown, with no overflow line
      Given the model's next reply contains a valid cover letter
      And the model's next reply contains a resume whose summary line is "Built a React and TypeScript merchant dashboard at Brightwave Ltd with Kubernetes, Terraform, Ansible, Docker, Kafka, Redis, Postgres, GraphQL, Svelte and Flutter." citing fact "F1"
      When the Candidate generates Tailored Documents for the Application
      And the Candidate opens the Application detail page
      Then the alert's failing terms are exactly, in reading order: "Kubernetes", "Terraform", "Ansible", "Docker", "Kafka", "Redis", "Postgres", "GraphQL", "Svelte", "Flutter"
      And the alert's failing terms are labelled <copy:blocked.terms.label.other>
      And the alert does not show <copy:blocked.terms.overflow>

    @boundary @ac-1.6
    Scenario: More failing terms than the stored-term cap shows the first terms up to the cap and the overflow line
      # N is the Architect's cap (at least 10). The fixture below gives 30 terms (probed), so it works for
      # any N from 10 to 29. If N is 30 or more, add more distinct skill names that no fact contains.
      Given the stored-term cap chosen by the Architect is N
      And the model's next reply contains a valid cover letter
      And the model's next reply contains a resume whose summary line is "Built a React and TypeScript merchant dashboard at Brightwave Ltd with Kubernetes, Terraform, Ansible, Docker, Kafka, Redis, Postgres, GraphQL, Svelte, Flutter, Solidity, PyTorch, TensorFlow, Django, Flask, Laravel, Rails, Scala, Kotlin, Swift, Angular, Vue, MongoDB, MySQL, Elasticsearch, Spark, Hadoop, Linux, Android and Azure." citing fact "F1"
      When the Candidate generates Tailored Documents for the Application
      And the Candidate opens the Application detail page
      Then the alert's failing terms are the first N of those 30 skill names, in the order they appear in the paragraph
      And the alert shows <copy:blocked.terms.overflow>, with {count} equal to 30 minus N if the slot takes a count

    # ── Accessibility ───────────────────────────────────────────

    @happy @ac-1.7
    Scenario: Failing terms can be identified without colour and are read in order by a screen reader
      Given the Application is stored in state "documents_blocked" with:
        | blocked document | cover_letter                                       |
        | blocked claim    | I work well in remote teams with Zorvex tooling.   |
        | failure kind     | unsupported_terms                                  |
        | failing terms    | "remote", "Zorvex"                                 |
      When the Candidate opens the Application detail page
      Then the alert's accessibility tree reads, in order: the title, the reason message, the claim line, and the failing terms "remote" then "Zorvex"
      And the failing terms are identified by text (the label <copy:blocked.terms.label.other> or the accessible name <copy:blocked.terms.a11y_name>), not by colour alone
      And every text in the alert meets the existing C-DOC-3 contrast rules in light and dark appearance

    # ── No fact cited ───────────────────────────────────────────

    @happy @ac-1.8
    Scenario Outline: A paragraph that cites no fact is shown as failure kind "no_fact" with its terms as written
      Given the model's next reply contains a valid cover letter
      And the model's next reply contains a resume whose summary line is "<paragraph>" citing no fact
      When the Candidate generates Tailored Documents for the Application
      And the Candidate opens the Application detail page
      Then the Application is in state "documents_blocked" with failure kind "no_fact"
      And the alert shows the message <copy:blocked.reason.no_fact> where {document} is "resume"
      And the alert's failing terms are exactly, in reading order: <shown terms>

      # Row 2 internal form of "Ltd" is "limited"; it must be shown as "Ltd".
      Examples:
        | paragraph                                                              | shown terms                                                 |
        | I am a certified Kubernetes engineer.                                  | "certified", "Kubernetes"                                   |
        | Built a React and TypeScript merchant dashboard at Brightwave Ltd.     | "React", "TypeScript", "merchant", "Brightwave", "Ltd"      |

  # ════════════════════════════════════════════════════════════════════════════
  Rule: 2. A number-order block is explained as a number-order problem (story 2)
  # ════════════════════════════════════════════════════════════════════════════

    @happy @ac-2.1 @ac-2.3
    Scenario: Swapped numbers are recorded as failure kind "number_order" while the validator reason stays "unsupported_claim"
      Given Career Profile version 2 is approved and contains facts F1 to F4 and the fact "F6" "Cut our release cycle from 3 weeks to 2 days"
      And the model's next reply contains a valid cover letter
      And the model's next reply contains a resume whose summary line is "I cut our release cycle from 2 days to 3 weeks" citing fact "F6"
      When the Candidate generates Tailored Documents for the Application
      Then validateDocument returned reason "unsupported_claim" for the claim "I cut our release cycle from 2 days to 3 weeks"
      And the Application is in state "documents_blocked" with failure kind "number_order"
      And the Application's failing terms are exactly, in order: "2", "3"

    @happy @ac-2.2
    Scenario: The number-order alert shows its own message and the paragraph's numbers
      Given the Application is stored in state "documents_blocked" with:
        | blocked document | resume                                          |
        | blocked claim    | I cut our release cycle from 2 days to 3 weeks  |
        | failure kind     | number_order                                    |
        | failing terms    | "2", "3"                                        |
      When the Candidate opens the Application detail page
      Then the alert shows the message <copy:blocked.reason.number_order> where {document} is "resume"
      And the alert's failing terms are exactly "2" then "3", labelled <copy:blocked.terms.label.numbers>
      And the alert's text includes neither <copy:blocked.reason.unsupported_terms> nor <copy:blocked.reason.no_fact>

  # ════════════════════════════════════════════════════════════════════════════
  Rule: 3. A contact-detail block says it was about contact details (story 3)
  # ════════════════════════════════════════════════════════════════════════════

    @sad @ac-3.1
    Scenario Outline: A paragraph with contact details is recorded as "contact_detail" with no failing terms
      Given the model's next reply contains a valid resume
      And the model's next reply contains a cover letter whose only paragraph is "<paragraph>" citing fact "F1"
      When the Candidate generates Tailored Documents for the Application
      Then the Application is in state "documents_blocked" with blocked document "cover_letter" and failure kind "contact_detail"
      And the Application's failing terms are empty

      Examples:
        | paragraph                                                                 |
        | You can reach me at sam@example.com for references from Brightwave Ltd.  |
        | Call me on +44 7700 900123 about the React dashboard I built.            |

    @sad @ac-3.2
    Scenario: The contact-detail alert shows its own message and the claim, with no term list
      Given the Application is stored in state "documents_blocked" with:
        | blocked document | cover_letter                                                             |
        | blocked claim    | You can reach me at sam@example.com for references from Brightwave Ltd. |
        | failure kind     | contact_detail                                                           |
        | failing terms    | (empty list)                                                             |
      When the Candidate opens the Application detail page
      Then the alert shows the message <copy:blocked.reason.contact_detail> where {document} is "cover letter"
      And the alert's claim line is <copy:blocked.claim> where {claim} is "You can reach me at sam@example.com for references from Brightwave Ltd."
      And the alert shows no term list
      And the alert's text includes neither <copy:blocked.reason.unsupported_terms> nor <copy:blocked.reason.no_fact>

  # ════════════════════════════════════════════════════════════════════════════
  Rule: 4. A target-name block says it named the employer or role (story 4)
  # ════════════════════════════════════════════════════════════════════════════

    @sad @ac-4.1
    Scenario Outline: A cover-letter paragraph naming the employer or the role is recorded as "names_target" with no failing terms
      Given the model's next reply contains a valid resume
      And the model's next reply contains a cover letter whose only paragraph is "<paragraph>" citing fact "F1"
      When the Candidate generates Tailored Documents for the Application
      Then the Application is in state "documents_blocked" with blocked document "cover_letter" and failure kind "names_target"
      And the Application's failing terms are empty

      Examples:
        | names    | paragraph                                                                                                   |
        | employer | I built a React and TypeScript merchant dashboard at Brightwave Ltd and would bring that to Reddit.         |
        | role     | As a Frontend Engineer, Ads candidate, I built a React and TypeScript merchant dashboard at Brightwave Ltd. |

    @sad @ac-4.2
    Scenario Outline: The target-name alert gives the same message whichever of employer or role matched
      Given the Application is stored in state "documents_blocked" with:
        | blocked document | cover_letter    |
        | blocked claim    | <paragraph>     |
        | failure kind     | names_target    |
        | failing terms    | (empty list)    |
      When the Candidate opens the Application detail page
      Then the alert shows the message <copy:blocked.reason.names_target> where {document} is "cover letter", filled from company "Reddit" and role "Frontend Engineer, Ads" if the slot uses them
      And the message text is identical in both rows of this outline
      And the alert shows no term list

      Examples:
        | names    | paragraph                                                                                                   |
        | employer | I built a React and TypeScript merchant dashboard at Brightwave Ltd and would bring that to Reddit.         |
        | role     | As a Frontend Engineer, Ads candidate, I built a React and TypeScript merchant dashboard at Brightwave Ltd. |

  # ════════════════════════════════════════════════════════════════════════════
  Rule: 5. An unknown-fact block says a fact outside the approved version was cited (story 5)
  # ════════════════════════════════════════════════════════════════════════════

    @sad @ac-5.1
    Scenario: A paragraph citing a draft fact is recorded as "unknown_fact" with no failing terms
      Given Career Profile version 2 is a draft containing the fact "F9" "Staff Engineer at Brightwave Ltd, 2021–2024"
      And the model's next reply contains a valid cover letter
      And the model's next reply contains a resume whose summary line is "Staff Engineer at Brightwave Ltd, 2021–2024" citing facts "F2" and "F9"
      When the Candidate generates Tailored Documents for the Application
      Then the Application is in state "documents_blocked" with blocked document "resume" and failure kind "unknown_fact"
      And the Application's failing terms are empty

    @sad @ac-5.2
    Scenario: The unknown-fact alert shows its own message and the claim, with no term list
      Given the Application is stored in state "documents_blocked" with:
        | blocked document | resume                                       |
        | blocked claim    | Staff Engineer at Brightwave Ltd, 2021–2024  |
        | failure kind     | unknown_fact                                 |
        | failing terms    | (empty list)                                 |
      When the Candidate opens the Application detail page
      Then the alert shows the message <copy:blocked.reason.unknown_fact> where {document} is "resume"
      And the alert shows no term list
      And the alert's text includes neither <copy:blocked.reason.unsupported_terms> nor <copy:blocked.reason.no_fact>

    # ── Copy review (applies to 1.8, 2.2, 3.2, 4.2, 5.2, 6.1) ───

    @manual @ac-1.8 @ac-2.2 @ac-3.2 @ac-4.2 @ac-5.2 @ac-6.1
    Scenario Outline: Each reason message says what the PRD requires and nothing untrue
      Given the copy deck entry for <slot>
      When the Designer reviewer reads it with {document} set to "resume" and to "cover letter"
      Then it states: <must say>
      And it does not state: <must not say>

      Examples:
        | slot                                 | must say                                                                                                   | must not say                                                                                           |
        | <copy:blocked.reason.no_fact>        | the paragraph pointed to no Career Profile fact                                                            | that a specific fact is wrong                                                                          |
        | <copy:blocked.reason.number_order>   | the numbers have to come from one fact, in the order that fact gives them                                 | that any number is missing from the Career Profile                                                     |
        | <copy:blocked.reason.contact_detail> | the paragraph contained contact details (email, phone number or contact line); Eve adds them only in the header | that a Career Profile fact is missing                                                             |
        | <copy:blocked.reason.names_target>   | the paragraph named the employer or role the letter is addressed to; Eve writes that itself               | that a Career Profile fact is missing; which of employer or role matched                               |
        | <copy:blocked.reason.unknown_fact>   | the paragraph cited a fact that is not in the approved Career Profile version the documents came from     | that the claim has no matching fact; that the Candidate should add a fact                              |
        | <copy:blocked.reason.fallback>       | something true for all five reasons (a paragraph failed Eve's document check)                             | anything only true for some reasons (missing fact, contact details, employer name, number order)       |

  # ════════════════════════════════════════════════════════════════════════════
  Rule: 6. Applications blocked before this release still make sense (story 6)
  # ════════════════════════════════════════════════════════════════════════════

    @boundary @ac-6.1
    Scenario: A pre-change blocked Application with a stored claim shows the fallback message, the claim and no term list
      Given the Application was stored in state "documents_blocked" by the release at 1df47755 with:
        | blocked document | resume                            |
        | blocked claim    | Staff Engineer at Brightwave Ltd  |
      And this release's migrations have run
      When the Candidate opens the Application detail page
      Then the alert titled <copy:blocked.title> is shown with the message <copy:blocked.reason.fallback> where {document} is "resume"
      And the alert's claim line is <copy:blocked.claim> where {claim} is "Staff Engineer at Brightwave Ltd"
      And the alert shows no term list

    @boundary @ac-6.2
    Scenario: A pre-change blocked Application with no stored claim shows the fallback message with no claim line
      Given the Application was stored in state "documents_blocked" by the release at 1df47755 with:
        | blocked document | cover_letter |
        | blocked claim    | (null)       |
      And this release's migrations have run
      When the Candidate opens the Application detail page
      Then the alert shows the message <copy:blocked.reason.fallback> where {document} is "cover letter"
      And the alert shows no claim line
      And the alert shows no term list

    @boundary @ac-6.3
    Scenario: Migrating leaves pre-change blocked rows exactly as they were
      Given the Application was stored in state "documents_blocked" by the release at 1df47755 with:
        | blocked document | resume                            |
        | blocked claim    | Staff Engineer at Brightwave Ltd  |
        | updated at       | 2026-11-01T09:00:00Z              |
      When this release's migrations run
      Then the Application's state, blocked document, blocked claim and updated at are unchanged
      And the Application's failure kind and failing terms are null
      And no Tailored Document is created or validated for it

    @boundary @ac-6.4
    Scenario Outline: The API returns null for an old row, and the web treats null and absent the same
      Given the Application was stored in state "documents_blocked" by the release at 1df47755 with blocked document "resume" and blocked claim "Staff Engineer at Brightwave Ltd"
      When the Candidate requests the Application detail
      Then the response reports failure kind null and failing terms null, or omits both
      And when the web renders a response where the two fields are <shape>, the alert shows <copy:blocked.reason.fallback>, the claim line and no term list

      Examples:
        | shape   |
        | null    |
        | absent  |

    @boundary @ac-6.5
    Scenario: A web build and an API build from either side of the change work together
      # applicationSummarySchema is .strict(); the Architect states the deploy order or schema change.
      Given the Architect's design records how an older web build handles the new response fields
      When the web build at 1df47755 reads an Application detail response from this release for a blocked Application
      Then the older web renders the pre-change C-DOC-3 alert with the claim line, or the recorded deploy order makes that pairing impossible, and QA verifies whichever the design records
      And the web build from this release reading a response from the release at 1df47755 renders <copy:blocked.reason.fallback>, the claim line and no term list

  # ════════════════════════════════════════════════════════════════════════════
  Rule: 7. The validator blocks exactly what it blocked before (story 7)
  # ════════════════════════════════════════════════════════════════════════════

    @happy @ac-7.1 @ac-7.4
    Scenario Outline: Validator regression table — ok, reason and claim match the pre-change values for each failure kind
      Given the Career Profile facts F1 to F4, plus "F6" "Cut our release cycle from 3 weeks to 2 days" for the number_order row
      And the letter target is employer "Reddit" and role "Frontend Engineer, Ads" for cover-letter rows
      When validateDocument checks a <document> whose only claim line is "<line>" citing <facts>
      Then it returns ok <ok> and reason "<reason>"
      And when ok is false, its claim is exactly "<line>"
      And this release reports failure kind "<kind>"

      # Values captured from validateDocument at 1df47755 on 2026-11-10.
      Examples:
        | kind              | document     | line                                                                                                     | facts           | ok    | reason            |
        | (none, passes)    | resume       | Shipped a merchant dashboard from zero to production in React and TypeScript                             | "F1"            | true  | (none)            |
        | (none, passes)    | cover letter | I cut our release cycle from 2 weeks to 3 days and mentored 6 junior developers.                         | "F3", "F4"      | true  | (none)            |
        | unsupported_terms | resume       | Built a React and TypeScript merchant dashboard at Brightwave Ltd on the Zorvex platform.                | "F1"            | false | unsupported_claim |
        | number_order      | resume       | I cut our release cycle from 2 days to 3 weeks                                                           | "F6"            | false | unsupported_claim |
        | no_fact           | resume       | I am a certified Kubernetes engineer.                                                                    | no fact         | false | no_fact           |
        | contact_detail    | cover letter | You can reach me at sam@example.com for references from Brightwave Ltd.                                 | "F1"            | false | contact_detail    |
        | names_target      | cover letter | I built a React and TypeScript merchant dashboard at Brightwave Ltd and would bring that to Reddit.     | "F1"            | false | names_target      |
        | unknown_fact      | resume       | Staff Engineer at Brightwave Ltd, 2021–2024                                                              | "F2", "F9"      | false | unknown_fact      |

    @happy @ac-7.2
    Scenario Outline: The check order is unchanged when a line fails more than one check
      Given the Career Profile facts F1 to F4, and "F9" is not an approved fact
      And the letter target is employer "Reddit" and role "Frontend Engineer, Ads"
      When validateDocument checks a cover letter whose only paragraph is "<line>" citing <facts>
      Then it returns reason "<reason>"

      # Captured at 1df47755. Order: contact detail, unknown fact, target name, unsupported terms, number order.
      Examples:
        | line                                                             | facts       | fails                              | reason            |
        | Reach me at sam@example.com about Staff work.                    | "F9"        | contact + unknown fact + terms     | contact_detail    |
        | I built a React and TypeScript merchant dashboard for Reddit.    | "F1", "F9"  | unknown fact + target name         | unknown_fact      |
        | I would bring Kubernetes to Reddit.                              | "F1"        | target name + unsupported terms    | names_target      |
        | I cut release cycle from 3 days to 2 weeks with Kubernetes.      | "F4"        | unsupported terms + number order   | unsupported_claim |

    @happy @ac-7.2
    Scenario: Word lists and thresholds in claim-check are byte-identical to the pre-change version
      Given the branch for this epic
      When the reviewer compares apps/api/src/career-profile/claim-check.ts and everyday-words.ts with commit 1df47755
      Then OPENING_WORDS, TITLE_WORDS, QUALIFICATION_WORDS, DOCUMENT_CLAIM_WORDS, EVERYDAY_WORDS, CONTRACTION_FRAGMENTS, GENERIC_SECTION_WORDS, HEADING_STOPWORDS, ABBREVIATIONS, MAGNITUDES, the number and count tables, and every regular expression are unchanged
      And the order of checks in checkLine in document-claims.ts is unchanged

    @happy @ac-7.3
    Scenario: Existing validator and claim-check tests keep their expected ok and reason values
      Given the branch for this epic
      When the reviewer compares every existing test file for document-claims and claim-check with commit 1df47755
      Then no existing assertion on ok, reason or claim was removed or changed
      And every change to those files only adds assertions on new output, such as failure kind or term positions

    @sad @ac-7.5
    Scenario: Generation still stops at the first failing paragraph of the first failing document and keeps no blocked file
      Given the model's next reply contains a resume whose summary lines are, in order:
        | line                              | facts      |
        | Mentored 6 junior developers.     | "F3"       |
        | Staff Engineer at Brightwave Ltd  | "F1", "F2" |
        | Increased revenue by 40%          | "F1"       |
      And the model's next reply contains a cover letter whose only paragraph is "I led a team of 15 engineers." citing fact "F3"
      When the Candidate generates Tailored Documents for the Application
      Then the Application is in state "documents_blocked" with blocked document "resume", blocked claim "Staff Engineer at Brightwave Ltd" and failing terms exactly "Staff"
      And the Application has no stored Tailored Document
      And downloading the resume PDF for the Application is refused with error code "document_not_available"

  # ════════════════════════════════════════════════════════════════════════════
  Rule: 8. Storage, scope and copy slots (all stories)
  # ════════════════════════════════════════════════════════════════════════════

    # ── Duplicate / replacement ─────────────────────────────────

    @happy @ac-8.1
    Scenario: A new block replaces the document, claim, failure kind and terms together
      Given the Application is in state "documents_blocked" after a generation that blocked the resume line "Built a React and TypeScript merchant dashboard at Brightwave Ltd on the Zorvex platform." with failure kind "unsupported_terms" and failing terms "Zorvex"
      And the model's next reply contains a valid resume
      And the model's next reply contains a cover letter whose only paragraph is "You can reach me at sam@example.com for references from Brightwave Ltd." citing fact "F1"
      When the Candidate chooses "Generate again" on the Application detail page
      Then the Application is in state "documents_blocked" with blocked document "cover_letter", blocked claim "You can reach me at sam@example.com for references from Brightwave Ltd.", failure kind "contact_detail" and empty failing terms
      And the alert shows <copy:blocked.reason.contact_detail> where {document} is "cover letter", and shows neither "Zorvex" nor the resume line

    @manual @ac-8.1
    Scenario: The kind and terms are written in the same statement as the blocked document and claim
      Given the backend change for this epic
      When the reviewer reads the repository method that records a block
      Then the blocked document, blocked claim, failure kind and failing terms are set in one UPDATE, with no other write to those four columns anywhere in the api
      # Concurrent / race: startGenerating already refuses a second generation while one is running.

    @happy @ac-8.2
    Scenario Outline: After "Generate again", no old reason or terms are shown
      Given the Application is in state "documents_blocked" with blocked document "cover_letter", failure kind "unsupported_terms" and failing terms "remote"
      And the model's next reply is <next reply>
      When the Candidate chooses "Generate again" on the Application detail page
      Then the Application is in state "<state>"
      And the Application's failure kind and failing terms are <stored after>
      And the alert <alert>

      Examples:
        | next reply                                                                 | state             | stored after                     | alert                                                         |
        | a valid resume and a valid cover letter                                    | documents_ready   | null                             | is not shown                                                  |
        | a reply that cannot be turned into a resume and cover letter               | documents_failed  | null                             | is not shown                                                  |
        | a valid resume and the cover-letter paragraph "I would bring Kubernetes to Reddit." citing "F1" | documents_blocked | "names_target" and empty | shows <copy:blocked.reason.names_target> and not "remote" |

    @happy @ac-8.2
    Scenario: While a generation is running the blocked alert is hidden
      Given the Application is in state "documents_blocked" with failure kind "unsupported_terms" and failing terms "remote"
      And the model's reply is held so the generation stays running
      When the Candidate chooses "Generate again" on the Application detail page
      Then the Application is in state "generating"
      And the alert is not shown

    @happy @ac-8.3
    Scenario: The new fields are separate from the submission-block fields
      Given the Application has submission-block fields blocked_reason, blocked_sub_reason and blocked_detail all null
      And the model's next reply contains a valid cover letter
      And the model's next reply contains a resume whose summary line is "Built a React and TypeScript merchant dashboard at Brightwave Ltd on the Zorvex platform." citing fact "F1"
      When the Candidate generates Tailored Documents for the Application
      Then the Application's failure kind is "unsupported_terms" and its failing terms are "Zorvex"
      And blocked_reason, blocked_sub_reason and blocked_detail are still null
      And the names the Architect gave the new columns and response fields are neither blocked_reason, blocked_sub_reason, blocked_detail, blockedReason, blockedSubReason nor blockedDetail

    @happy @ac-8.4
    Scenario: Deleting an Application's detailed records clears the failure kind and terms with the claim
      Given the Application is in state "documents_blocked" with blocked claim "I work well in remote teams.", failure kind "unsupported_terms" and failing terms "remote"
      When the Candidate deletes the Application's detailed records
      Then the Application's blocked claim, failure kind and failing terms are null
      And the Application detail response contains neither "remote" nor "I work well in remote teams."

    # ── Permission ──────────────────────────────────────────────

    @permission @ac-8.5
    Scenario Outline: Only the owning Candidate can read the failure kind and terms
      Given the Application is in state "documents_blocked" with failure kind "unsupported_terms" and failing terms "Zorvex"
      And the Candidate "alex@example.com" also has an account
      When <requester> requests the Application detail for that Application
      Then <result>

      Examples:
        | requester                                           | result                                                                    |
        | the Candidate "alex@example.com"                    | the Application is reported as not found, and no response contains "Zorvex" |
        | a request with no session                           | the request is refused as unauthenticated                                 |
        | a database query under "alex@example.com"'s tenant  | no row of that Application is returned                                    |

    @permission @ac-8.5
    Scenario: The failing paragraph and terms stay out of logs, emails and the daily summary
      Given the model's next reply contains a valid cover letter
      And the model's next reply contains a resume whose summary line is "Built a React and TypeScript merchant dashboard at Brightwave Ltd on the Zorvex platform." citing fact "F1"
      When the Candidate generates Tailored Documents for the Application
      And the daily summary email for "sam@example.com" is built
      Then the api log output for the generation contains neither "Zorvex" nor "unsupported_terms"
      And the daily summary email contains the existing line "document validation blocked" and contains neither "Zorvex" nor the paragraph

    # ── Plain-text rendering ────────────────────────────────────

    @sad @ac-8.6
    Scenario: Markup the model wrote in a blocked paragraph is shown as plain text
      Given the model's next reply contains a valid cover letter
      And the model's next reply contains a resume whose summary line is "Built a React and TypeScript merchant dashboard at Brightwave Ltd using <b>Kubernetes</b> and **Terraform**." citing fact "F1"
      When the Candidate generates Tailored Documents for the Application
      And the Candidate opens the Application detail page
      Then the alert's claim line shows the literal characters "<b>Kubernetes</b>" and "**Terraform**", and the alert contains no bold or strong element
      And the alert's failing terms are exactly, in reading order: "b", "Kubernetes", "Terraform"

    @sad @ac-8.6
    Scenario: A stored claim or term that looks like HTML runs no script and adds no element
      Given the Application is stored in state "documents_blocked" with:
        | blocked document | resume                                       |
        | blocked claim    | <img src=x onerror="window.__xss=1"> Zorvex  |
        | failure kind     | unsupported_terms                            |
        | failing terms    | "<img src=x onerror=\"window.__xss=1\">"     |
      When the Candidate opens the Application detail page
      Then the alert shows the text "<img src=x onerror="window.__xss=1">" literally in the claim line and in the failing terms
      And the alert contains no img element, and window.__xss is undefined

    # ── Copy slots ──────────────────────────────────────────────

    @happy @ac-8.7
    Scenario Outline: Each failure kind uses its copy slots from the copy deck
      Given the Application is stored in state "documents_blocked" with blocked document "<document>", blocked claim "<claim>", failure kind "<kind>" and failing terms <terms>
      When the Candidate opens the Application detail page
      Then the alert title is <copy:blocked.title> and the message is <message slot> where {document} is "<shown document>"
      And the term label is <label slot>
      And every string in the alert comes from a copy-deck slot listed at the end of this file, or is the stored claim or a stored term

      Examples:
        | kind              | document     | shown document | claim                                                                    | terms              | message slot                          | label slot                         |
        | unsupported_terms | resume       | resume         | Built a React and TypeScript merchant dashboard at Brightwave Ltd on the Zorvex platform. | "Zorvex"  | <copy:blocked.reason.unsupported_terms> | <copy:blocked.terms.label.one>     |
        | unsupported_terms | cover_letter | cover letter   | I ran Kubernetes for 14 teams.                                           | "Kubernetes", "14" | <copy:blocked.reason.unsupported_terms> | <copy:blocked.terms.label.other>   |
        | number_order      | resume       | resume         | I cut our release cycle from 2 days to 3 weeks                           | "2", "3"           | <copy:blocked.reason.number_order>    | <copy:blocked.terms.label.numbers> |
        | no_fact           | resume       | resume         | I am a certified Kubernetes engineer.                                    | "certified", "Kubernetes" | <copy:blocked.reason.no_fact>  | <copy:blocked.terms.label.other>   |
        | contact_detail    | cover_letter | cover letter   | You can reach me at sam@example.com for references from Brightwave Ltd. | (empty list)       | <copy:blocked.reason.contact_detail>  | (none)                             |
        | names_target      | cover_letter | cover letter   | I would bring Kubernetes to Reddit.                                      | (empty list)       | <copy:blocked.reason.names_target>    | (none)                             |
        | unknown_fact      | resume       | resume         | Staff Engineer at Brightwave Ltd, 2021–2024                              | (empty list)       | <copy:blocked.reason.unknown_fact>    | (none)                             |
        | (null)            | resume       | resume         | Staff Engineer at Brightwave Ltd                                         | (null)             | <copy:blocked.reason.fallback>        | (none)                             |

    @happy @ac-8.7
    Scenario: The status badge C-DOC-7 is unchanged
      Given the Application is in state "documents_blocked" with failure kind "unsupported_terms" and failing terms "Zorvex"
      When the Candidate opens the Applications list
      Then the Application's status badge reads "Document blocked", as at 1df47755

    # ── EPIC-0001 revision ──────────────────────────────────────

    @sad @ac-8.8 @ac-5.3
    Scenario Outline: The EPIC-0001 unsourced-claim examples are shown with their failure kind and terms
      # Same setup as apps/api/test/documents.int-spec.ts: one Skills line citing F1 and F2.
      # Terms probed at 1df47755; the backend test must assert them (AC 8.8).
      Given the model's next reply contains a valid cover letter
      And the model's next reply contains a valid resume whose Skills line is replaced by "<claim>" citing facts "F1" and "F2"
      When the Candidate generates Tailored Documents for the Application
      And the Candidate opens the Application detail page
      Then the Application is in state "documents_blocked" with blocked document "resume" and failure kind "unsupported_terms"
      And the alert shows <copy:blocked.reason.unsupported_terms> where {document} is "resume", and the claim line with "<claim>"
      And the alert's failing terms are exactly, in reading order: <shown terms>

      # Internal forms: kubernetes, revenue, aws, certified, solutions, architect, staff (lower case).
      Examples:
        | claim                                 | shown terms                                         |
        | 10 years of Kubernetes experience     | "10", "Kubernetes"                                  |
        | Increased revenue by 40%              | "revenue", "40"                                     |
        | Senior Frontend Engineer, 2018–2024   | "2018"                                              |
        | AWS Certified Solutions Architect     | "AWS", "Certified", "Solutions", "Architect"        |
        | Staff Engineer at Brightwave Ltd      | "Staff"                                             |


# ── Copy slots referenced (Copywriter fills; Designer may rename, keep IDs stable) ──────
# <copy:blocked.title>                    Alert title. Today "Document blocked"; keep unless the Copywriter changes it (AC 8.7).
# <copy:blocked.reason.unsupported_terms> Reason message, failure kind unsupported_terms. Takes {document}.
# <copy:blocked.reason.number_order>      Reason message, number_order (CR4-01). Takes {document}. Must not say a number is missing (AC 2.2).
# <copy:blocked.reason.no_fact>           Reason message, no_fact: the paragraph pointed to no Career Profile fact. Takes {document} (AC 1.8).
# <copy:blocked.reason.contact_detail>    Reason message, contact_detail (SEC-401). Takes {document} (AC 3.2).
# <copy:blocked.reason.names_target>      Reason message, names_target (SEC-403 r2). Takes {document}; may take {company}, {role}; never says which matched (AC 4.2).
# <copy:blocked.reason.unknown_fact>      Reason message, unknown_fact. Takes {document}. No "add a fact" instruction (AC 5.2).
# <copy:blocked.reason.fallback>          Message when no failure kind is stored (blocked before this release). True for all five reasons. Takes {document} (AC 6.1).
# <copy:blocked.terms.label.one>          Label before a single failing word or number (unsupported_terms, no_fact).
# <copy:blocked.terms.label.other>        Label before two or more failing words or numbers (unsupported_terms, no_fact).
# <copy:blocked.terms.label.numbers>      Label before the numbers of a number_order block (always two or more numbers).
# <copy:blocked.terms.overflow>           Line saying more failing terms exist than are shown; may take {count} (AC 1.6).
# <copy:blocked.terms.a11y_name>          Accessible name for the failing-terms group or marks, if the Designer's treatment needs one (AC 1.7).
# <copy:blocked.claim>                    Existing claim line, today `Claim: "{claim}"`; kept or revised (AC 8.7).
# Not a new slot: C-DOC-7 badge "Document blocked" (unchanged) and C-DOC-13 "Generate again" (unchanged).


# ── Checklist for the orchestrator: EPIC-0001 edits still owed (do after the copy deck exists) ──
# File: epics/active/EPIC-0001-job-application-assistant/gherkin/tailored-documents.feature
#
# [ ] 1. OWED (AC 8.8). Line 81, @sad @ac-5.3
#        Scenario Outline: A document containing an unsourced claim is blocked
#        Line 87, current assertion, to be replaced with the new copy:
#          And the Application shows the alert "Document blocked" with the text "The resume included a claim
#          with no matching Career Profile fact, so this Application didn't go ahead."
#        Replace it with: title = final text of <copy:blocked.title>; message = final text of
#        <copy:blocked.reason.unsupported_terms> with {document} = "resume"; claim line = <copy:blocked.claim>
#        with "<claim>"; and a new Examples column "shown terms", using the values in the @ac-8.8 outline
#        above ("10","Kubernetes" | "revenue","40" | "2018" | "AWS","Certified","Solutions","Architect" | "Staff").
# [ ] 2. OWED (same outline). Line 83, current step:
#          And no Career Profile fact supports "<claim>"
#        Make it concrete: the claim is the resume Skills line citing facts "F1" and "F2" (as the
#        integration test does). The shown terms depend on which facts are cited.
# [ ] 3. Optional, no copy assertion today. Line 121, @boundary @ac-5.3
#        "A single unsourced claim among many sourced claims still blocks the document" (claim
#        "Led a team of 15 engineers"). May add: failure kind "unsupported_terms", term "15" (probed citing F3).
# [ ] 4. Optional, no copy assertion today. Line 112, @sad @ac-5.1 @ac-1.1 @r2
#        "Facts in an unapproved draft version never reach a document". If the model cites the draft
#        fact, the block is now failure kind "unknown_fact"; may add that assertion.
#
# Outside Gherkin, same sentence still in use (owned by Designer / Frontend, listed so nothing is missed):
#   apps/web/src/entities/application/model/copy.ts (blocked.text), apps/web/src/app/__tests__/application-detail.test.tsx,
#   packages/contracts/src/documents.ts (comment), EPIC-0001 design-spec.r4.md C-DOC-3 (line 1025).
#
# Risk for the Architect (found while writing @ac-8.1/@ac-8.2, not run):
#   documents.repository.ts startGenerating moves documents_blocked → generating without clearing
#   blocked_document, but migration 0005 has CHECK application_blocked_pair
#   ((state = 'documents_blocked') = (blocked_document is not null)). That looks like "Generate again" from
#   a blocked Application would violate the constraint. No existing test covers blocked → Generate again.
#   @ac-8.1 and @ac-8.2 exercise that path and will fail until it is resolved.


# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1 (8 Rules, one per PRD section)
# Total scenarios:   43 (outlines counted once; 41 automated, 2 @manual)
# Path coverage:     happy, sad, boundary, permission, duplicate/replacement (8.1, 8.2),
#                    empty-state (1.4 empty list, 6.2 no claim), concurrent (8.1 @manual note)
# Gaps:              None. Every AC 1.1–8.8 has at least one tagged scenario.
# ─────────────────────────────────────────────────────────────────────
