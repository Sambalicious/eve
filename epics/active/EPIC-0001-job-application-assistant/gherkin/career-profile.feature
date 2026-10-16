# Source: prd.r2.md — User story 1; Acceptance criteria 1.1, 1.3, 1.4, 1.5
# r2: Candidate decision "the Candidate can edit the approved Career Profile. Edits create a new
#     version that needs approval before new Tailored Documents use it; sent Applications keep
#     the version they used." UI copy from design-spec.r1.md (C-PROFILE-*, C-CONFIRM-1/16/17,
#     C-VAL-PROFILE-*).
# AC 1.2 (AI provider approval) lives in data-retention-and-privacy.feature.
# AC 1.6 (existing applications) lives in daily-cap-and-duplicates.feature and activation-gate.feature.
# AC 1.7 (Job Source verification) lives in discovery.feature.

Feature: Career Profile and Approved Answers setup
  As the Candidate
  I want to set up my Career Profile, Approved Answers, salary policy, and work authorization
  So that the assistant only works from facts and answers I have approved

  Background:
    Given the Candidate is signed in to the dashboard with their Google account
    And the Candidate has approved the AI provider "Anthropic" with its retention and training terms recorded

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-1.1
  Scenario: Uploading a resume drafts a Career Profile awaiting approval
    Given no Career Profile exists
    When the Candidate uploads the resume "ada-okafor-resume.pdf"
    Then a draft Career Profile version 1 is created from the resume
    And the Career Profile shows the "Draft" badge and the notice "This is a draft. Nothing in it is used for documents or answers until you approve it. Check every fact: documents can only claim what's here."

  @happy @ac-1.1
  Scenario: An approved Career Profile becomes the source for Tailored Documents
    Given a draft Career Profile version 1 contains the fact "Led a team of 4 frontend engineers at Brightwave Ltd, 2021–2024"
    When the Candidate approves the Career Profile
    Then the Career Profile version 1 status is "Approved"
    And Career Profile version 1 is the source for new Tailored Documents

  @happy @ac-1.1 @r2
  Scenario: Editing an approved Career Profile creates a new draft version
    Given Career Profile version 1 is approved
    When the Candidate edits the fact "Led a team of 4 frontend engineers at Brightwave Ltd, 2021–2024" to "Led a team of 5 frontend engineers at Brightwave Ltd, 2021–2024" and saves the draft
    Then Career Profile version 2 exists with status "Draft"
    And the page shows "Version 2 is a draft. Version 1 stays in use until you approve this one. Applications already sent keep the version they used."

  @happy @ac-1.1 @r2
  Scenario: A draft version has no effect until it is approved
    Given Career Profile version 1 is approved
    And Career Profile version 2 is a draft containing the fact "Led a team of 5 frontend engineers at Brightwave Ltd, 2021–2024"
    When the assistant generates Tailored Documents for the Job Posting "Senior Frontend Engineer" at "Acme Payments"
    Then the Tailored Documents are generated from Career Profile version 1
    And the fact "Led a team of 5 frontend engineers at Brightwave Ltd, 2021–2024" appears in no document

  @happy @ac-1.1 @r2
  Scenario: Approving a later version makes it the source for new Tailored Documents
    Given Career Profile version 1 is approved
    And Career Profile version 2 is a draft
    When the Candidate approves version 2 and confirms the dialog "Approve version 2?"
    Then Career Profile version 2 status is "Approved"
    And Career Profile version 1 status is "Replaced"
    And new Tailored Documents are generated from Career Profile version 2

  @happy @ac-1.1 @r2
  Scenario: Sent Applications keep the Career Profile version they used
    Given Career Profile version 1 is approved
    And the Application "Senior Frontend Engineer" at "Acme Payments" is a Confirmed Submission generated from Career Profile version 1
    And Career Profile version 2 is a draft
    When the Candidate approves version 2
    Then the Application "Senior Frontend Engineer" at "Acme Payments" still shows "Career Profile version 1"
    And its stored Tailored Documents are unchanged

  @happy @ac-1.1 @r2
  Scenario: Discarding a draft version leaves the approved version in use
    Given Career Profile version 1 is approved
    And Career Profile version 2 is a draft
    When the Candidate discards the draft and confirms the dialog "Discard draft version 2?"
    Then Career Profile version 2 no longer exists
    And Career Profile version 1 is the source for new Tailored Documents

  @happy @ac-1.3
  Scenario Outline: Creating a standard Approved Answer
    When the Candidate creates an Approved Answer for "<topic>" with the value "<value>"
    Then the Approved Answer for "<topic>" is stored with the value "<value>"

    Examples:
      | topic                  | value                                   |
      | notice period          | 4 weeks                                 |
      | start date             | 2026-12-01                              |
      | skill years: React     | 7                                       |
      | profile links          | https://github.com/ada-okafor           |
      | relocation willingness | Yes, with employer visa sponsorship     |

  @happy @ac-1.3
  Scenario Outline: Creating a sensitive-question Approved Answer
    When the Candidate creates an Approved Answer for the sensitive question "<question>" with the value "<value>"
    Then the Approved Answer for "<question>" is stored with the value "<value>"

    Examples:
      | question         | value                     |
      | demographic      | Black or African          |
      | disability       | I do not wish to answer   |
      | veteran status   | I am not a veteran        |

  @happy @ac-1.3
  Scenario: Editing an Approved Answer
    Given an Approved Answer for "notice period" has the value "4 weeks"
    When the Candidate edits the Approved Answer for "notice period" to "2 weeks"
    Then the Approved Answer for "notice period" has the value "2 weeks"

  @happy @ac-1.3
  Scenario: Deleting an Approved Answer
    Given an Approved Answer for "start date" has the value "2026-12-01"
    When the Candidate deletes the Approved Answer for "start date" and confirms the dialog "Delete this Approved Answer?"
    Then no Approved Answer exists for "start date"

  @happy @ac-1.4
  Scenario: Setting the gross-salary Approved Answer policy
    When the Candidate sets the gross-salary Approved Answer policy to answer "USD 48,000 per year"
    Then the gross-salary Approved Answer policy is stored as "USD 48,000 per year"

  @happy @ac-1.4
  Scenario: The net pay preference is stored separately from the gross-salary policy
    Given the gross-salary Approved Answer policy is "USD 48,000 per year"
    When the Candidate records the preferred pay as "USD 5,000 per month net"
    Then the preferred pay is stored as "USD 5,000 per month net"
    And the gross-salary Approved Answer policy is still "USD 48,000 per year"

  @happy @ac-1.5
  Scenario: Work authorization defaults to none outside Nigeria
    Given the Candidate has not changed the work authorization setting
    When the Candidate opens the settings
    Then the work authorization is "none outside Nigeria"

  @happy @ac-1.5
  Scenario: The Candidate changes the work authorization setting
    Given the work authorization is "none outside Nigeria"
    When the Candidate changes the work authorization to "Nigeria and Canada"
    Then the work authorization is "Nigeria and Canada"

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-1.1
  Scenario: A draft Career Profile has no effect on generated documents
    Given a draft Career Profile version 1 exists that the Candidate has not approved
    And no Career Profile version is approved
    And an eligible Job Posting "Senior Frontend Engineer" at "Acme Payments" is ready for document generation
    When the assistant attempts to generate Tailored Documents for that Job Posting
    Then no Tailored Document is generated
    And no fact from the draft Career Profile appears in any document

  @sad @ac-1.4
  Scenario: The net pay preference is never written into a gross-salary field
    Given the gross-salary Approved Answer policy is "USD 48,000 per year"
    And the preferred pay is "USD 5,000 per month net"
    And an Application form at "Acme Payments" asks "What is your expected gross annual salary?"
    When the assistant fills the Application form
    Then the gross-salary field contains "USD 48,000 per year"
    And the value "USD 5,000 per month net" appears in no form field

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-1.1
  Scenario: Uploading a file that is not a PDF or DOCX resume is refused
    Given no Career Profile exists
    When the Candidate uploads the file "ada-okafor-resume.png"
    Then the error "Upload a PDF or DOCX resume up to 5 MB." is shown
    And no Career Profile is created

  @validation @ac-1.1 @r2
  Scenario: Approving a draft version with an empty fact is refused
    Given Career Profile version 1 is approved
    And Career Profile version 2 is a draft with one fact left empty
    When the Candidate attempts to approve version 2
    Then the error "Enter the fact or remove it." is shown on the empty fact
    And Career Profile version 2 status is still "Draft"
    And Career Profile version 1 is the source for new Tailored Documents

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-1.1 @r2
  Scenario: Only one draft version exists at a time
    Given Career Profile version 1 is approved
    And Career Profile version 2 is a draft
    When the Candidate edits another fact and saves the draft
    Then Career Profile version 2 holds both edits
    And no Career Profile version 3 exists

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-1.3
  Scenario: A new installation has no Approved Answers
    Given no Approved Answers exist
    When the Candidate opens the Approved Answers list
    Then the Approved Answers list shows "No Approved Answers yet"
    And the work authorization is "none outside Nigeria"

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-1.1
  Scenario: An unauthenticated request cannot approve a Career Profile
    Given a draft Career Profile exists
    And the request is not authenticated
    When the request attempts to approve the Career Profile
    Then the request is refused
    And the Career Profile status is still "Draft"

  @permission @ac-1.1 @r2
  Scenario: An unauthenticated request cannot edit an approved Career Profile
    Given Career Profile version 1 is approved
    And the request is not authenticated
    When the request attempts to save an edited Career Profile draft
    Then the request is refused
    And no Career Profile version 2 exists
