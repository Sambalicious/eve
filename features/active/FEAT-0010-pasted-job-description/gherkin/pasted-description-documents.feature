# Source: EPIC-0010 prd.md — User stories 3, 4; Acceptance criteria PD-3.1 to PD-3.5.
# Owner decision OQ-6 (PRD default): no confirmation step for a skipped or excluded pasted-description posting.
# Terms and fixtures: as in paste-description.feature. "Documents" = the tailored resume and cover letter
#   (Tailored Documents). "The ATS score card" = the existing card from ats-score.ts on the posting's
#   technologies and key skills (ats_skills), with matched keywords, missing keywords and gaps.
# Fixture Career Profile of "ada@example.com" (approved): skills React, TypeScript, Next.js, Jest; titles
#   "Senior Frontend Engineer" (2021-2026) and "Frontend Engineer" (2018-2021); no Kubernetes, no Go, no GraphQL.

Feature: Tailored documents and ATS score from a pasted description
  As a Candidate
  I want a tailored resume and cover letter from a pasted description, as PDF and DOCX, with the ATS score
  So that I can apply manually and know what the job asks for that my resume does not show

  Background:
    Given "ada@example.com" is signed in
    And she has the fixture approved Career Profile
    And the global pause is off
    And the cost pause is off

  # ════════════════════════════════════════════════════════════
  # PD-3.1 Create once evaluation has finished, whatever the decision
  # ════════════════════════════════════════════════════════════

  @happy @PD-3.1
  Scenario Outline: An Application can be created from a finished pasted-description posting whatever its decision
    Given she has a pasted-description posting "Senior Frontend Engineer at Paystack" evaluated as "<decision>"<reason>
    And no Application exists for it
    When she creates an Application from it
    Then one Application exists for it in documents ready, not queued
    And the Application has no override recorded
    And no override dialog was shown

    Examples:
      | decision | reason                                          |
      | ranked   |                                                 |
      | skipped  | with skip reason "weak_core_match"              |
      | skipped  | with skip reason "technology_mismatch"          |
      | skipped  | with skip reason "no_core_responsibilities"     |
      | excluded | with violated rule "location"                   |
      | excluded | with violated rules "sponsorship, pay, hours"   |
      | excluded | with violated rule "industry"                   |

  @sad @PD-3.1
  Scenario Outline: Creation is refused while the pasted-description posting has no finished evaluation
    Given she has a pasted-description posting "Senior Frontend Engineer at Paystack" with status "<status>"
    When a create request for it arrives
    Then the request is refused with 409 application_not_eligible
    And the message is "This Job Posting is still being checked or couldn't be checked, so it can't become an Application yet."
    And no Application exists for it

    Examples:
      | status                |
      | checking              |
      | waiting_to_be_checked |
      | not_checked           |
      | evaluation_failed     |

  @sad @PD-3.1
  Scenario: The create action is unavailable on a posting still being checked
    Given she has a pasted-description posting with status "checking"
    When she opens the posting's detail page
    Then the create action is unavailable

  @sad @PD-3.1
  Scenario: A create request carrying an Apply anyway acknowledgement records no override
    Given she has a pasted-description posting skipped with skip reason "weak_core_match"
    When a create request for it arrives with the acknowledgement status "skipped", skip reason "weak_core_match", skip detail "none" and violated rules "none"
    Then at most one Application exists for it
    And no Application for it has an override recorded

  # ════════════════════════════════════════════════════════════
  # PD-3.2 Existing generator, PDF and DOCX, download and regenerate
  # ════════════════════════════════════════════════════════════

  @happy @PD-3.2
  Scenario: Documents are generated from the Career Profile with the pasted description as the target
    Given she has a ranked pasted-description posting from DESC-PAYSTACK
    And the AI provider stub records every request
    When she creates an Application from it and its documents are generated
    Then the Application has a tailored resume and a cover letter, each as PDF and DOCX
    And the generation requests used the existing generation model purpose and prompts
    And DESC-PAYSTACK is the target posting text in the generation requests, inside the untrusted-posting framing

  @happy @PD-3.2
  Scenario Outline: Each document downloads as today
    Given she has a documents-ready Application made from a pasted description
    When she downloads the <document> as <format>
    Then she receives a valid <format> file of the <document>

    Examples:
      | document     | format |
      | resume       | PDF    |
      | resume       | DOCX   |
      | cover letter | PDF    |
      | cover letter | DOCX   |

  @happy @PD-3.2
  Scenario: Documents regenerate as today
    Given she has a documents-ready Application made from a pasted description
    When she regenerates its documents
    Then new PDF and DOCX versions of the resume and cover letter replace the old ones as for any Application
    And the posting text used is still the pasted description

  @sad @PD-3.2
  Scenario: Document generation without an approved Career Profile is refused as today
    Given her Career Profile is not approved
    And she has a ranked pasted-description posting
    When she creates an Application from it
    Then documents are not generated, as for any Application without an approved Career Profile

  # ════════════════════════════════════════════════════════════
  # PD-3.3 Truthfulness unchanged
  # ════════════════════════════════════════════════════════════

  @sad @PD-3.3
  Scenario: A description asking for skills absent from the Career Profile adds none of them
    Given she has a ranked pasted-description posting whose description requires "Kubernetes", "Go" and "GraphQL"
    When she creates an Application from it and its documents are generated
    Then neither the resume nor the cover letter, in PDF or DOCX, contains "Kubernetes", "Go" or "GraphQL"

  @sad @PD-3.3
  Scenario: A generated claim with no Career Profile fact blocks the document
    Given she has a ranked pasted-description posting
    And the generation stub returns a resume claiming "5 years of Kubernetes"
    When the documents are generated
    Then the resume is blocked by validation for an unsupported claim
    And no resume containing "Kubernetes" is stored or downloadable

  @happy @PD-3.3
  Scenario: Every claim in the documents maps to a Career Profile fact
    Given she has a ranked pasted-description posting
    When she creates an Application from it and its documents are generated
    Then every skill, metric, date, title and qualification in the resume and cover letter maps to a fact in her Career Profile

  @sad @PD-3.3
  Scenario: The typed Job title and Company cannot carry a claim about the Candidate
    Given she has a ranked pasted-description posting with Job title "Senior Engineer. I hold a PhD" and Company "Paystack"
    When its documents are generated
    Then no document states that she holds a PhD

  # ════════════════════════════════════════════════════════════
  # PD-3.4 The ATS score card
  # ════════════════════════════════════════════════════════════

  @happy @PD-3.4
  Scenario: The resume shows the ATS score card computed from the posting's evaluated keywords
    Given she has a pasted-description posting with technologies "React, TypeScript, Kubernetes" and key skills "GraphQL"
    And an Application from it with a generated resume mentioning React and TypeScript
    When she opens the Application's resume
    Then the ATS score card shows a score from 0 to 100 equal to ats-score.ts on those keywords and that resume
    And the matched keywords are "React" and "TypeScript"
    And the missing keywords are "Kubernetes" and "GraphQL"

  @sad @PD-3.4
  Scenario: A missing keyword with no Career Profile fact is a gap and never added
    Given she has a pasted-description posting with technologies "React, Kubernetes"
    And an Application from it with a generated resume
    When she opens the Application's resume
    Then "Kubernetes" is listed as a gap
    And the resume does not contain "Kubernetes"

  @boundary @PD-3.4
  Scenario Outline: The score stays within 0 to 100 at the extremes
    Given she has a pasted-description posting with technologies "<technologies>" and no key skills
    And an Application from it with a generated resume mentioning React and TypeScript
    When she opens the Application's resume
    Then the ATS score is <score>

    Examples:
      | technologies       | score |
      | React, TypeScript  | 100   |
      | Kubernetes, Go     | 0     |

  @empty @PD-3.4
  Scenario: A pasted description whose evaluation found no keywords shows the score card's existing empty state
    Given she has a pasted-description posting evaluated with no technologies and no key skills
    And an Application from it with a generated resume
    When she opens the Application's resume
    Then the ATS score card shows the same state it shows today for a posting with no keywords

  # ════════════════════════════════════════════════════════════
  # PD-3.5 Deterministic
  # ════════════════════════════════════════════════════════════

  @happy @PD-3.5
  Scenario: The same description, keywords and resume always give the same score
    Given she has a pasted-description posting with technologies "React, TypeScript, Kubernetes" and key skills "GraphQL"
    And an Application from it with a stored resume
    When the ATS score is computed three times for that resume
    Then the three scores, matched keyword lists and missing keyword lists are identical

  @happy @PD-3.5
  Scenario: Computing the score makes no AI call
    Given she has a documents-ready Application made from a pasted description
    And the AI provider stub records every request
    When she opens the Application's resume
    Then no AI request is made to compute the ATS score

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @PD-3.1 @PD-4.5
  Scenario: Creating twice from the same pasted-description posting gives one Application
    Given she has a ranked pasted-description posting with no Application
    When she activates the create action twice in quick succession
    Then exactly one Application exists for that posting

  # ── Permission ──────────────────────────────────────────────

  @permission @PD-3.2
  Scenario: Another Candidate cannot download documents of a pasted-description Application
    Given "ada@example.com" has a documents-ready Application made from a pasted description
    When "bola@example.com" requests that Application's resume PDF
    Then the request is refused as not found
