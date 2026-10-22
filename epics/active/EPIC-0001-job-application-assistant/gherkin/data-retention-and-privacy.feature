# Source: prd.r2.md — User stories 1 and 10; Acceptance criteria 1.2, 10.3, 10.4
# r2: Candidate decision "AI provider is Anthropic (paid API, cheapest model)". There is no provider
#     picker or free-text terms form: approving records the terms summary exactly as shown (C-AI-3).
#     UI copy from design-spec.r1.md (C-AI-*, C-CONFIRM-11/12/13/15, C-DATA-*).
# r5: prd.r4.md Candidate decision (r4, 2026-10-18) "the automatic 12-month expiry job is deferred to
#     after the MVP. The manual deletion controls ... stay." AC 10.3: detailed records are the
#     Application record, documents, answers and Outcomes, and stay until the Candidate deletes them.
#     The two automatic-expiry scenarios are tagged @post-mvp and kept as the backlog spec. Manual
#     deletion scenarios stay in the MVP with "email excerpts" replaced by "Outcomes". Dialog titles are
#     unchanged; their bodies still mention email excerpts in design-spec.r3.md and are not asserted.
# r6: prd-12-month-expiry.md (sha256 0142c95c…, specs only, decision N7 2026-10-22) brings automatic
#     expiry back as a specified, not yet built, feature; automatic-expiry.feature holds its full spec.
#     The two automatic-expiry scenarios lose @post-mvp and gain @pending-build; "email excerpts" is
#     now "Outcomes". The @r5 outline "Detailed records are kept until the Candidate deletes them"
#     contradicts the addendum on 2026-10-20 and 2027-10-21. It stays as today's MVP behaviour,
#     tagged @pending-build @retire-on-build: delete it in the same change that builds the expiry job.

Feature: AI provider approval, data retention, and deletion
  As the Candidate
  I want career data to reach only an AI provider I approved, and to delete detailed records when I choose
  So that my personal data is processed and kept only on my terms

  # ── AI provider approval: happy path ────────────────────────

  @happy @ac-1.2
  Scenario: The Candidate approves an AI provider and records its terms
    Given the Candidate is signed in to the dashboard with their Google account
    And no AI provider is approved
    When the Candidate approves "Anthropic" on "2026-10-16" and confirms the dialog "Approve Anthropic?"
    Then "Anthropic" is the approved AI provider
    And the training line "Training: Anthropic doesn't train on API inputs and outputs by default. Thumbs-up or thumbs-down feedback is kept for 5 years and may be used." is recorded with the approval
    And the retention line "Retention: inputs and outputs are deleted within 30 days, except content flagged under Anthropic's Usage Policy, which can be kept up to 2 years." is recorded with the approval

  @happy @ac-1.2 @r2
  Scenario: The AI provider card before approval shows the terms summary
    Given the Candidate is signed in to the dashboard with their Google account
    And no AI provider is approved
    When the Candidate opens the AI provider section of Data and privacy
    Then the card shows the heading "AI provider: Anthropic (paid API)"
    And the card shows the training, retention, and "What's sent" lines of the terms summary
    And Home shows "Anthropic isn't approved yet, so no career data is processed. Resume drafting, documents and matching wait until you approve it."

  @happy @ac-1.2
  Scenario: Career data reaches only the approved AI provider
    Given "Anthropic" is the approved AI provider
    When the assistant drafts a Career Profile from the resume "ada-okafor-resume.pdf"
    Then the request containing career data goes to "Anthropic" only

  # ── AI provider approval: sad path ──────────────────────────

  @sad @ac-1.2
  Scenario Outline: With no approved AI provider, no career data leaves the backend
    Given no AI provider is approved
    When the assistant attempts to <action>
    Then zero outbound AI provider calls are made
    And the action does not proceed

    Examples:
      | action                                                        |
      | draft a Career Profile from the resume "ada-okafor-resume.pdf" |
      | generate Tailored Documents from the Career Profile           |
      | match Approved Answers to form questions                      |
      | analyse a Job Posting against the Career Profile              |

  @sad @ac-1.2 @ac-1.1 @r2
  Scenario: Resume upload is unavailable until Anthropic is approved
    Given the Candidate is signed in to the dashboard with their Google account
    And no AI provider is approved
    When the Candidate opens the Career Profile page
    Then the resume upload is unavailable
    And the page shows "Approve Anthropic before uploading your resume."

  @sad @ac-1.2 @r2
  Scenario: Cancelling the approval dialog leaves Anthropic unapproved
    Given the Candidate is signed in to the dashboard with their Google account
    And no AI provider is approved
    When the Candidate selects "Approve Anthropic" and cancels the dialog "Approve Anthropic?"
    Then no AI provider is approved
    And no terms are recorded

  @sad @ac-1.2
  Scenario: Career data does not reach a provider other than the approved one
    Given "Anthropic" is the approved AI provider
    And a second AI provider "Provider B" is configured in the backend but not approved
    When the assistant generates Tailored Documents
    Then zero outbound calls containing career data are made to "Provider B"

  @permission @ac-1.2
  Scenario: An unauthenticated request cannot approve an AI provider
    Given the request is not authenticated
    When the request attempts to approve "Anthropic"
    Then the request is refused
    And no AI provider is approved

  # ── Retention: happy path ───────────────────────────────────

  @happy @boundary @ac-10.3 @pending-build @r6
  Scenario Outline: Detailed records are deleted automatically 12 months after creation
    Given the Application for requisition "R-1042" at "Acme Payments" was created on "2025-10-20"
    And it has detailed records: Application record, documents, answers, and Outcomes
    When retention runs on "<date>"
    Then the detailed records are "<state>"

    Examples:
      | date       | state    |
      | 2026-10-19 | kept     |
      | 2026-10-20 | deleted  |
      | 2026-10-21 | deleted  |

  @happy @ac-10.3 @r5
  Scenario: The Candidate deletes one Application's detailed records early
    Given the Candidate is signed in to the dashboard with their Google account
    And the Application for requisition "R-1042" was created on "2026-10-01"
    When the Candidate deletes the detailed records of that Application on "2026-10-16" and confirms the dialog "Delete detailed records?"
    Then its Application record, documents, answers, and Outcomes are deleted
    And the Application shows the minimal record view with "Detailed records were deleted on 16 Oct 2026. This minimal record still blocks duplicate Applications."

  @happy @ac-10.3
  Scenario: The Candidate deletes detailed records in bulk
    Given the Candidate is signed in to the dashboard with their Google account
    And Applications exist for requisitions "R-1042", "L-77", and "A-9"
    When the Candidate bulk-deletes the detailed records of all three Applications and confirms the dialog "Delete detailed records for 3 Applications?"
    Then the detailed records of "R-1042", "L-77", and "A-9" are deleted
    And the toast "Detailed records deleted for 3 Application(s)." is shown

  @happy @ac-10.4 @r5
  Scenario: A minimal requisition record remains after detailed deletion
    Given the Application for requisition "R-1042" at "Acme Payments" with URL "https://boards.greenhouse.io/acme/jobs/1042" has final status "rejected"
    When its detailed records are deleted
    Then a minimal requisition record remains with company "Acme Payments", URL "https://boards.greenhouse.io/acme/jobs/1042", requisition ID "R-1042", its date, and final status "rejected"
    And the minimal record contains no document, answer, or Outcome

  @happy @ac-10.4
  Scenario: Clearing a minimal requisition record stops it blocking duplicates
    Given a minimal requisition record exists for requisition "R-1042" at "https://boards.greenhouse.io/acme/jobs/1042"
    When the Candidate clears the minimal requisition record and confirms the dialog "Clear this record?"
    Then no record blocks a new Application for requisition "R-1042"
    And the toast "Record cleared. This requisition is no longer blocked." is shown

  @happy @ac-10.3 @r2
  Scenario: Career Profile versions referenced by kept Applications stay readable
    Given the Application for requisition "R-1042" used Career Profile version 1
    And Career Profile version 2 is approved
    When the Candidate opens the Application record for requisition "R-1042"
    Then the record links to Career Profile version 1, read-only

  # Retire on build: contradicted by prd-12-month-expiry.md E1.5 for 2026-10-20 and 2027-10-21.
  @happy @boundary @ac-10.3 @r5 @pending-build @retire-on-build
  Scenario Outline: Detailed records are kept until the Candidate deletes them
    Given the Application for requisition "R-1042" at "Acme Payments" was created on "2025-10-20"
    And it has detailed records: Application record, documents, answers, and Outcomes
    And the Candidate has not deleted them
    When the date reaches "<date>"
    Then the detailed records are kept

    Examples:
      | date       |
      | 2026-10-19 |
      | 2026-10-20 |
      | 2027-10-21 |

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-10.3
  Scenario: An unauthenticated request cannot delete records
    Given the request is not authenticated
    When the request attempts to delete the detailed records of requisition "R-1042"
    Then the request is refused
    And the detailed records of requisition "R-1042" are kept

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-10.3
  Scenario: Deleting already-deleted detailed records leaves the minimal record intact
    Given the detailed records of requisition "R-1042" have been deleted
    When the Candidate deletes the detailed records of requisition "R-1042" again
    Then the minimal requisition record for "R-1042" remains

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-10.3 @pending-build @r6
  Scenario: Retention with no records older than 12 months deletes nothing
    Given every Application was created after "2025-10-20"
    When retention runs on "2026-10-20"
    Then no detailed record is deleted
