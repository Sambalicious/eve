# Source: EPIC-0010 prd.md — User stories 2, 8; Acceptance criteria PD-2.1 to PD-2.6.
# Owner decisions (.runs/epic-0010/scope.md): OQ-5 pasted-description postings are exempt from the EPIC-0006
#   hiding rules and appear under their decision with a Pasted mark. Pasted links keep the current rule.
# Copy: the "pasted by the Candidate" note and the Pasted mark are named by meaning; the Copywriter writes them.
# Terms and fixtures: as in paste-description.feature ("a pasted-description posting", DESC-PAYSTACK,
#   "ada@example.com" Operator, "bola@example.com" invitee). "Decision" = status ranked, skipped or excluded
#   with its skip reason and Eligibility results.
# Fixture Candidate settings: "ada@example.com" targets Frontend with the default seniority setting, has an
#   approved Career Profile and Eligibility rules location "Remote from Nigeria", pay floor "USD 60,000 / year".
#   Today in WAT is 2026-11-02.

Feature: Check a pasted description with the normal rules
  As a Candidate
  I want Eve to check a pasted description with my normal Eligibility and Match rules
  So that I know how the job fits before I apply

  Background:
    Given "ada@example.com" is signed in
    And she has an approved Career Profile
    And the global pause is off
    And the cost pause is off

  # ════════════════════════════════════════════════════════════
  # PD-2.1 Origin is recorded and shown
  # ════════════════════════════════════════════════════════════

  @happy @PD-2.1
  Scenario: A posting made from a pasted description records an origin distinct from pasted_link
    When she sends DESC-PAYSTACK with Job title "Senior Frontend Engineer" and Company "Paystack"
    Then the stored posting's origin is the pasted-description origin
    And its origin is not "pasted_link"

  @happy @PD-2.1
  Scenario: A non-ATS link with a description records the pasted-description origin
    When she sends the link "https://www.linkedin.com/jobs/view/4012345678" with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Paystack"
    Then the stored posting's origin is the pasted-description origin

  @happy @PD-2.1
  Scenario: The posting detail and its Application show the description was pasted by the Candidate
    Given she has a ranked pasted-description posting "Senior Frontend Engineer at Paystack" with an Application
    When she opens the posting's detail page
    Then the page shows the note that the description was pasted by her
    When she opens the Application's detail page
    Then the page shows the note that the description was pasted by her

  @happy @PD-2.1
  Scenario: A pasted-link posting does not show the pasted-description note
    Given she has a posting with origin "pasted_link" from "https://boards.greenhouse.io/acme/jobs/4012345"
    When she opens the posting's detail page
    Then the note that the description was pasted by her is not shown

  # ════════════════════════════════════════════════════════════
  # PD-2.2 The existing evaluation runs on the pasted text
  # ════════════════════════════════════════════════════════════

  @happy @PD-2.2
  Scenario: The pasted description is evaluated by the existing evaluation
    Given the AI provider stub records every request
    When she sends DESC-PAYSTACK with Job title "Senior Frontend Engineer" and Company "Paystack"
    And the posting's evaluation completes
    Then the posting has extraction results, Eligibility results, a Match, technologies and key skills
    And every AI request used an existing evaluation model purpose
    And every AI request used the existing evaluation prompts

  @happy @PD-2.2
  Scenario: The pasted text reaches the model only inside the untrusted-posting framing
    Given the AI provider stub records every request
    When she sends DESC-PAYSTACK with Job title "Senior Frontend Engineer" and Company "Paystack"
    And the posting's evaluation completes
    Then every occurrence of DESC-PAYSTACK in an AI request sits inside the existing untrusted-posting framing
    And DESC-PAYSTACK appears in no system instruction

  @boundary @PD-2.2
  Scenario: The model reads at most POSTING_TEXT_LIMIT characters of a pasted description
    Given the AI provider stub records every request
    When she sends a 30,000-character description with Job title "Senior Frontend Engineer" and Company "Paystack"
    And the posting's evaluation completes
    Then the posting text in each AI request has at most 30,000 characters

  @happy @PD-2.2
  Scenario: Technologies and key skills come from the pasted text
    Given DESC-PAYSTACK asks for React, TypeScript and GraphQL
    When she sends DESC-PAYSTACK with Job title "Senior Frontend Engineer" and Company "Paystack"
    And the posting's evaluation completes with the stub returning technologies "React, TypeScript" and key skills "GraphQL"
    Then the posting's technologies are "React, TypeScript"
    And the posting's key skills are "GraphQL"

  @sad @PD-2.2
  Scenario: An evaluation that fails leaves the pasted-description posting as evaluation_failed
    Given the AI provider stub returns an error for every evaluation request
    When she sends DESC-PAYSTACK with Job title "Senior Frontend Engineer" and Company "Paystack"
    And the posting's evaluation finishes
    Then the posting has status "evaluation_failed"
    And it stays stored with DESC-PAYSTACK as its posting text

  # ════════════════════════════════════════════════════════════
  # PD-2.3 The unsupported-system skip does not stop evaluation
  # ════════════════════════════════════════════════════════════

  @happy @PD-2.3
  Scenario Outline: A pasted-description posting is evaluated whatever its link's host
    When she sends <link> with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Paystack"
    And the posting's pre-filter and evaluation complete
    Then the posting is not skipped as "unsupported_application_system"
    And it has Eligibility results and a Match

    Examples:
      | link                                                          |
      | no link                                                       |
      | the link "https://www.linkedin.com/jobs/view/4012345678"      |
      | the link "https://careers.flutterwave.com/jobs/senior-fe-42"  |
      | the link "https://acme.wd5.myworkdayjobs.com/en-US/job/R-77"  |

  @happy @PD-2.3
  Scenario: A non-ATS link pasted without a description is still skipped as unsupported
    When she submits "https://careers.flutterwave.com/jobs/senior-fe-42" with the description field blank
    Then the posting is skipped as "unsupported_application_system"
    And no AI call is made for it

  # ════════════════════════════════════════════════════════════
  # PD-2.4 The decision, each Eligibility result and supporting text are shown
  # ════════════════════════════════════════════════════════════

  @happy @PD-2.4
  Scenario Outline: The posting detail shows the decision and each Eligibility result with text from the description
    Given she has a pasted-description posting "Senior Frontend Engineer at Paystack" evaluated as "<decision>"
    And its location rule is "<location result>" supported by the description text "<support>"
    When she opens the posting's detail page
    Then the page shows the decision "<decision>"
    And the page shows each Eligibility result: location, pay, hours, sponsorship and industry
    And the location result "<location result>" shows the supporting text "<support>"

    Examples:
      | decision | location result | support                               |
      | ranked   | met             | Fully remote, open to candidates in Nigeria |
      | excluded | violated        | On-site in Berlin, five days a week   |

  @happy @PD-2.4
  Scenario: A skipped pasted-description posting shows its skip reason
    Given she has a pasted-description posting "Senior Frontend Engineer at Paystack" skipped as "weak_core_match" with core Match 55% against her 70%
    When she opens the posting's detail page
    Then the page shows the decision "skipped" with the weak-Match reason

  # ════════════════════════════════════════════════════════════
  # PD-2.5 Not hidden; listed under its decision with a Pasted mark (OQ-5)
  # ════════════════════════════════════════════════════════════

  @happy @PD-2.5
  Scenario Outline: A pasted-description posting is never hidden by the EPIC-0006 rules
    Given she has a pasted-description posting titled "<title>" with <posted> evaluated as "ranked"
    When she opens the Job Postings page
    Then the posting is listed on the "Ranked" tab with the Pasted mark
    And no hidden reason is shown for it

    Examples:
      | title                     | posted         |
      | Senior Frontend Engineer  | no posted date |
      | Senior Data Engineer      | no posted date |
      | Junior Frontend Developer | no posted date |

  @happy @PD-2.5
  Scenario Outline: A pasted-description posting is listed under its decision
    Given she has a pasted-description posting "Senior Frontend Engineer at Paystack" evaluated as "<decision>"
    When she opens the Job Postings page
    Then the posting is listed on the "<tab>" tab with the Pasted mark

    Examples:
      | decision | tab                  |
      | ranked   | Ranked               |
      | skipped  | Skipped and excluded |
      | excluded | Skipped and excluded |

  @happy @PD-2.5
  Scenario: The hiding rules never block documents for a pasted-description posting
    Given she has a pasted-description posting titled "Senior Data Engineer" with no posted date evaluated as "ranked"
    And no Application exists for it
    When she creates an Application from it
    Then one Application exists for it
    And the request is not refused as posting_hidden

  @happy @PD-2.5
  Scenario: The paste result links to the posting
    When she sends DESC-PAYSTACK with Job title "Senior Data Engineer" and Company "Paystack"
    Then the result shows the posting was saved with a link to its detail page
    And no hidden line is shown

  @sad @PD-2.5
  Scenario: A link-only paste keeps the current hiding rule
    When she submits "https://www.linkedin.com/jobs/view/4012345678" with the description field blank
    Then the posting is hidden for her with the hidden reason "no posted date"
    And it carries no Pasted mark

  # ════════════════════════════════════════════════════════════
  # PD-2.6 Candidate-only
  # ════════════════════════════════════════════════════════════

  @permission @PD-2.6
  Scenario: Two Candidates pasting the same link with descriptions each get their own posting
    Given "bola@example.com" may have her postings evaluated
    When "ada@example.com" sends the link "https://www.linkedin.com/jobs/view/4012345678" with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Paystack"
    And "bola@example.com" sends the same link with a different 900-character description, Job title "Frontend Engineer" and Company "Paystack"
    Then each of them has exactly one posting for that link
    And "ada@example.com"'s posting text is DESC-PAYSTACK
    And "bola@example.com"'s posting text is her own description

  @permission @PD-2.6
  Scenario: Another Candidate cannot read a pasted description
    Given "ada@example.com" has a pasted-description posting with DESC-PAYSTACK
    When "bola@example.com" requests that posting by its ID
    Then the request is refused as not found
    And DESC-PAYSTACK appears in none of "bola@example.com"'s postings, Applications or lists

  @permission @PD-2.6
  Scenario: A later paste of the same link by another Candidate does not copy the first description
    Given "ada@example.com" has a pasted-description posting for "https://www.linkedin.com/jobs/view/4012345678" with DESC-PAYSTACK
    When "bola@example.com" submits "https://www.linkedin.com/jobs/view/4012345678" with the description field blank
    Then "bola@example.com" has one posting for that link with origin "pasted_link" and empty posting text
    And it is skipped as "unsupported_application_system"

  @permission @PD-2.6
  Scenario: Another Candidate cannot create an Application from a pasted-description posting
    Given "ada@example.com" has a ranked pasted-description posting
    When "bola@example.com" sends a create request naming that posting
    Then the request is refused as not found
    And no Application exists for that posting
