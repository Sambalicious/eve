# Source: prd.r2.md — User story 5; Acceptance criteria 5.1–5.5, 1.1 (approved profile only)
# r2: Career Profile edits create a new draft version; documents use only the approved version and
#     record which version they used. UI copy C-DOC-1/2/3 from design-spec.r1.md.

Feature: Tailored Documents
  As the Candidate
  I want a truthful tailored resume and cover letter for each Application
  So that each submission fits the role without misrepresenting me

  Background:
    Given Career Profile version 1 is approved
    And Career Profile version 1 contains the facts:
      | fact id | fact                                                                 |
      | F1      | Built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd |
      | F2      | Senior Frontend Engineer at Brightwave Ltd, 2021–2024                |
      | F3      | Mentored 6 junior developers                                         |
      | F4      | Cut release cycle from 2 weeks to 3 days                             |

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-5.1
  Scenario: Each Application gets its own resume and cover letter
    Given eligible Job Postings "Senior Frontend Engineer at Acme Payments" and "Frontend Tech Lead at Globex"
    When the assistant generates Tailored Documents for both Applications
    Then each Application has its own resume
    And each Application has its own cover letter
    And no Tailored Document is shared between the two Applications

  @happy @ac-5.2
  Scenario Outline: Each document is produced as PDF and DOCX in the required layout
    When the assistant generates the <document> for the Application "Senior Frontend Engineer at Acme Payments"
    Then the <document> exists as a PDF file and a DOCX file
    And the <document> uses a single column with standard section headings
    And the PDF text is selectable

    Examples:
      | document     |
      | resume       |
      | cover letter |

  @happy @ac-5.2
  Scenario: Extracted PDF text matches the source content
    Given the assistant has generated the resume PDF for "Senior Frontend Engineer at Acme Payments"
    When the automated check extracts text from the PDF
    Then the extracted text matches the resume's source content

  @happy @ac-5.3
  Scenario: Every claim maps to a Career Profile fact
    When the assistant generates the resume for "Senior Frontend Engineer at Acme Payments"
    Then every skill, metric, date, title, and qualification in the resume maps to a Career Profile fact
    And the Application proceeds

  @happy @ac-5.3
  Scenario: Reordering and rephrasing facts is allowed
    When the assistant generates a resume that states "Shipped a merchant dashboard from zero to production in React and TypeScript"
    Then the claim maps to fact "F1"
    And the validation step passes

  @happy @ac-5.4
  Scenario: Documents emphasize supported strengths
    When the assistant generates Tailored Documents for "Frontend Tech Lead at Globex"
    Then the documents emphasize building from scratch to production using fact "F1"
    And the documents emphasize speeding up team delivery using fact "F4"
    And the documents emphasize mentoring developers using fact "F3"

  @happy @ac-5.5
  Scenario: A cover letter is uploaded where the form accepts one
    Given the Application form at "Acme Payments" has a cover letter upload field
    When the assistant fills the Application form
    Then the cover letter is uploaded
    And the Application's cover letter shows "Uploaded with the Application."

  @happy @ac-5.1 @r2
  Scenario: Tailored Documents record the Career Profile version they were generated from
    When the assistant generates Tailored Documents for "Senior Frontend Engineer at Acme Payments"
    Then the Application records "Career Profile version 1"

  # ── Sad path ────────────────────────────────────────────────

  # EPIC-0009 revised this outline: the alert now names the cause and lists the flagged terms
  # (copy deck `application.blocked.reason.*`, `terms.label`, `claim.label`). The claim text is checked
  # directly, because the generation flow drops an unsupported resume summary line before it can block;
  # the end-to-end block cases are in EPIC-0009's own feature file.
  @sad @ac-5.3
  Scenario Outline: A document containing an unsourced claim is blocked
    Given the generated resume line "<claim>" cites only the facts "<cited>"
    And no cited Career Profile fact states "<flagged>"
    When the validation step checks the resume
    Then the resume is blocked with cause "unsupported_terms"
    And the Application does not proceed
    And the Application shows the alert "Document blocked"
    And the alert reads "Part of the resume claims more than the facts it cites can back up, so the Application didn't go ahead."
    And the alert lists "<flagged>" under the label "Flagged by Eve"
    And the alert shows "<claim>" under the label "The part that was blocked"

    Examples:
      | claim                               | cited      | flagged    |
      | 10 years of Kubernetes experience   | F1         | Kubernetes |
      | Increased revenue by 40%            | F1         | 40         |
      | Senior Frontend Engineer, 2018–2024 | F1         | Senior     |
      | AWS Certified Solutions Architect   | F1         | AWS        |
      | Staff Engineer at Brightwave Ltd    | F1         | Staff      |

  @sad @ac-5.4
  Scenario: Emphasis is limited to what the Career Profile supports
    Given the Career Profile contains no fact about mentoring
    When the assistant generates Tailored Documents for "Frontend Tech Lead at Globex"
    Then the documents make no mentoring claim

  @sad @ac-5.5
  Scenario: A cover letter is stored but not submitted where the form has no cover letter field
    Given the Application form at "Initech" has no cover letter field
    When the assistant fills the Application form
    Then the cover letter is not uploaded
    And the cover letter is stored with the Application
    And the Application's cover letter shows "Not uploaded. The form had no cover letter field. Stored here for your records."

  @sad @ac-5.1 @ac-1.1 @r2
  Scenario: Facts in an unapproved draft version never reach a document
    Given Career Profile version 2 is a draft containing the fact "Staff Engineer at Brightwave Ltd, 2021–2024"
    When the assistant generates Tailored Documents for "Senior Frontend Engineer at Acme Payments"
    Then the documents are generated from Career Profile version 1
    And the claim "Staff Engineer at Brightwave Ltd" appears in no document

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-5.3
  Scenario: A single unsourced claim among many sourced claims still blocks the document
    Given the generated cover letter contains 12 claims that map to Career Profile facts
    And it contains 1 claim "Led a team of 15 engineers" with no supporting fact
    When the validation step checks the cover letter
    Then the cover letter is blocked
    And the Application does not proceed

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-5.1 @ac-7.4
  Scenario: An unauthenticated request cannot download a Tailored Document
    Given the resume for "Senior Frontend Engineer at Acme Payments" exists
    And the request is not authenticated
    When the request attempts to download the resume
    Then the request is refused
