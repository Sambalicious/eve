# Source: EPIC-0010 prd.md — User story 7; Acceptance criteria PD-5.1 to PD-5.5.
# Owner decisions (.runs/epic-0010/scope.md):
#   - OQ-3 "Employer's page": a description sent with a Greenhouse, Lever or Ashby link whose lookup succeeds
#     uses the employer's text from the public API. The pasted description is not stored. The result tells
#     the Candidate Eve used the employer's page. The posting follows today's rules (origin pasted_link,
#     EPIC-0006 hiding, Apply anyway bounds) and is not manual-only. If the lookup fails, the pasted
#     description is used and the posting is manual-only (PD-4).
#   - OQ-4 "Update unless applied": (a) a known link whose posting has no text: the description attaches and
#     the posting becomes a pasted-description posting and is evaluated. (b) a known link with a pasted
#     description and no Application: the new description replaces it and the posting is evaluated again.
#     (c) a known link with an Application: refused under PD-5.3. (d) a description-only paste whose
#     normalised text, title and company exactly match an earlier description-only paste returns that
#     posting with "You already have this Job Posting." (existing copy); any other creates a new posting.
# Copy: "the message that the employer's page was used" and "the message that the posting already has an
#   Application" are named by meaning (Copywriter). "You already have this Job Posting." is existing copy.
# Terms and fixtures: as in paste-description.feature. DESC-PAYSTACK-V2 = DESC-PAYSTACK with one added
#   sentence "Experience with Storybook is a plus." (1,276 characters).
# Interpretations (flagged in SUMMARY.md):
#   - I-3: "normalised text" (OQ-4 d) means at least: trimmed, with runs of whitespace collapsed. Case is kept.
#     Title and company compare after cleanPostingName. The Architect names the exact normalisation.
#   - I-4: a known ATS link whose stored posting already has the employer's text, sent with a description,
#     returns the existing posting unchanged and the description is not stored (OQ-3 applied to a known link;
#     no lookup is made, as today for a known link).
#   - I-6: Job title and Company are optional with an ATS link. If its lookup fails and either is missing, the
#     request is refused and nothing is stored (BLOCKER[product-manager] in SUMMARY.md: OQ-1 names only
#     non-ATS links).
#   - I-5: a refused re-paste (PD-5.3) stores nothing and is a refusal, not a success; the result links to
#     the existing Application.

Feature: Re-pasting and duplicates
  As a Candidate
  I want pasting the same job again not to create duplicates
  So that my Postings and Applications stay clean

  Background:
    Given "ada@example.com" is signed in
    And she has an approved Career Profile
    And the global pause is off
    And the cost pause is off

  # ════════════════════════════════════════════════════════════
  # PD-5.1 A readable ATS link wins (OQ-3)
  # ════════════════════════════════════════════════════════════

  @happy @PD-5.1
  Scenario Outline: A readable ATS link sent with a description uses the employer's text
    Given she has no posting with URL "<link>"
    And the <system> public API stub returns the job "Senior Frontend Engineer" at "Acme" with a 2,400-character description and posted date "2026-10-28T09:00:00Z"
    When she sends the link "<link>" with DESC-PAYSTACK, Job title "Frontend Lead" and Company "Paystack"
    Then one Job Posting is stored for her with origin "pasted_link"
    And its posting text is the employer's 2,400-character description
    And its title is "Senior Frontend Engineer" and its company is "Acme"
    And DESC-PAYSTACK is stored nowhere
    And the result shows the message that the employer's page was used

    Examples:
      | system     | link                                                               |
      | Greenhouse | https://boards.greenhouse.io/acme/jobs/4012345                     |
      | Lever      | https://jobs.lever.co/acme/7f3c2a10-1111-2222-3333-444455556666    |
      | Ashby      | https://jobs.ashbyhq.com/beta/0a1b2c3d-0000-1111-2222-333344445555 |

  @happy @PD-5.1
  Scenario: A readable ATS posting follows today's rules and is not manual-only
    Given the Activation Gate has passed
    And the Greenhouse public API stub returns a ranked-quality job "Senior Frontend Engineer" at "Acme" posted "2026-10-28T09:00:00Z"
    When she sends the link "https://boards.greenhouse.io/acme/jobs/4012345" with DESC-PAYSTACK, Job title "Frontend Lead" and Company "Paystack"
    And the posting is evaluated as "ranked" and an Application is created from it
    Then the Application shows neither the manual-only mark nor the pasted mark
    And a queue request for that Application is accepted as for any ranked Application

  @sad @PD-5.1
  Scenario: A readable ATS posting that is hidden stays hidden as today
    Given the Lever public API stub returns the job "Senior Frontend Engineer" at "Acme" with no posted date
    When she sends the link "https://jobs.lever.co/acme/fe-undated-1" with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Acme"
    Then the posting is stored with origin "pasted_link" and the employer's text
    And it is hidden for her with the hidden reason "no posted date"
    And DESC-PAYSTACK is stored nowhere

  @sad @PD-5.1
  Scenario: A readable ATS posting excluded for location follows the Apply anyway bounds
    Given the Greenhouse public API stub returns a job whose evaluation excludes it with violated rule "location"
    When she sends the link "https://boards.greenhouse.io/acme/jobs/4012346" with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Acme"
    And the posting is evaluated
    Then a create request for it is refused as not overridable, as today
    And no Application exists for it

  @happy @PD-5.1 @interpretation
  Scenario: A readable ATS link sent with a description needs no Job title or Company
    Given the Ashby public API stub returns the job "Senior Frontend Engineer" at "Beta" posted "2026-10-28T09:00:00Z"
    When she sends the link "https://jobs.ashbyhq.com/beta/0a1b2c3d-0000-1111-2222-333344445555" with DESC-PAYSTACK, no Job title and no Company
    Then one Job Posting titled "Senior Frontend Engineer" at "Beta" is stored for her with origin "pasted_link"

  # ── PD-5.1 lookup failure falls back to the pasted text ──────

  @sad @PD-5.1
  Scenario Outline: An ATS link whose lookup fails falls back to the pasted description, manual-only
    Given she has no posting with URL "<link>"
    And the <system> public API stub <failure>
    When she sends the link "<link>" with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Paystack"
    Then one pasted-description posting with URL "<link>" is stored for her
    And its posting text is DESC-PAYSTACK
    And it is evaluated
    And an Application made from it is a manual-only pasted-description Application

    Examples:
      | system     | link                                                               | failure                         |
      | Greenhouse | https://boards.greenhouse.io/acme/jobs/4019999                     | returns 404                     |
      | Lever      | https://jobs.lever.co/acme/fe-missing-1                            | times out                       |
      | Ashby      | https://jobs.ashbyhq.com/beta/0a1b2c3d-0000-1111-2222-999999999999 | returns 500                     |
      | Greenhouse | https://boards.greenhouse.io/acme/jobs/4019998                     | returns a response with no job content |

  @validation @PD-5.1 @PD-1.4 @interpretation
  Scenario: An ATS link whose lookup fails with no Job title or Company is refused and stores nothing
    Given the Greenhouse public API stub returns 404
    When she sends the link "https://boards.greenhouse.io/acme/jobs/4019999" with DESC-PAYSTACK, no Job title and no Company
    Then the request is refused as a missing Job title and a missing Company
    And no Job Posting with that URL is stored for her

  @sad @PD-5.1
  Scenario: An ATS link pasted without a description whose lookup fails behaves as today
    Given the Greenhouse public API stub returns 404
    When she submits "https://boards.greenhouse.io/acme/jobs/4019999" with the description field blank
    Then one Job Posting is stored for her with origin "pasted_link", empty posting text and status "not_checked"

  # ════════════════════════════════════════════════════════════
  # PD-5.2 Known link sent with a description (OQ-4 a, b)
  # ════════════════════════════════════════════════════════════

  @happy @PD-5.2
  Scenario: (a) A description attaches to a known link whose posting has no text
    Given she has a posting with origin "pasted_link" for "https://www.linkedin.com/jobs/view/4012345678" with empty posting text, skipped as "unsupported_application_system"
    When she sends the link "https://www.linkedin.com/jobs/view/4012345678" with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Paystack"
    Then she still has exactly one posting for that link
    And that posting is a pasted-description posting with posting text DESC-PAYSTACK
    And it is evaluated
    And it is no longer skipped as "unsupported_application_system"

  @happy @PD-5.2
  Scenario: (a) A description attaches to a known ATS link whose earlier lookup failed
    Given she has a posting with origin "pasted_link" for "https://jobs.lever.co/acme/fe-missing-1" with empty posting text and status "not_checked"
    When she sends the link "https://jobs.lever.co/acme/fe-missing-1" with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Paystack"
    Then she still has exactly one posting for that link
    And that posting is a pasted-description posting with posting text DESC-PAYSTACK
    And it is evaluated
    And no request is made to the Lever API

  @happy @PD-5.2
  Scenario: (b) A new description replaces one that has no Application and the posting is evaluated again
    Given she has a pasted-description posting for "https://www.linkedin.com/jobs/view/4012345678" with DESC-PAYSTACK evaluated as "skipped" and no Application
    When she sends the link "https://www.linkedin.com/jobs/view/4012345678" with DESC-PAYSTACK-V2, Job title "Senior Frontend Engineer" and Company "Paystack"
    Then she still has exactly one posting for that link
    And its posting text is DESC-PAYSTACK-V2
    And it is evaluated again with DESC-PAYSTACK-V2

  @happy @PD-5.2 @interpretation
  Scenario: A known ATS link with the employer's text keeps it when sent with a description
    Given she has a posting with origin "pasted_link" for "https://boards.greenhouse.io/acme/jobs/4012345" holding the employer's text
    When she sends the link "https://boards.greenhouse.io/acme/jobs/4012345" with DESC-PAYSTACK, Job title "Frontend Lead" and Company "Paystack"
    Then she still has exactly one posting for that link with the employer's text
    And DESC-PAYSTACK is stored nowhere
    And no request is made to the Greenhouse API

  @happy @PD-5.2
  Scenario: A known link sent again without a description is unchanged
    Given she has a pasted-description posting for "https://www.linkedin.com/jobs/view/4012345678" with DESC-PAYSTACK
    When she submits "https://www.linkedin.com/jobs/view/4012345678" with the description field blank
    Then the result shows "You already have this Job Posting."
    And the posting text is still DESC-PAYSTACK
    And no evaluation starts

  @duplicate @PD-5.2
  Scenario: Two posting rows for the same link and Candidate are never created
    Given she has a posting with origin "pasted_link" for "https://www.linkedin.com/jobs/view/4012345678" with empty posting text
    When she sends that link with DESC-PAYSTACK, then with DESC-PAYSTACK-V2, then with the description field blank
    Then she has exactly one posting for "https://www.linkedin.com/jobs/view/4012345678"

  # ════════════════════════════════════════════════════════════
  # PD-5.3 Once there is an Application, nothing is replaced (OQ-4 c)
  # ════════════════════════════════════════════════════════════

  @sad @PD-5.3
  Scenario: (c) A new description for a link that already has an Application is refused
    Given she has a pasted-description posting for "https://www.linkedin.com/jobs/view/4012345678" with DESC-PAYSTACK
    And an Application from it with documents and an ATS score of 72
    When she sends the link "https://www.linkedin.com/jobs/view/4012345678" with DESC-PAYSTACK-V2, Job title "Senior Frontend Engineer" and Company "Paystack"
    Then the result shows the message that the posting already has an Application
    And the result links to the existing Application
    And the posting text is still DESC-PAYSTACK
    And the Application's documents are unchanged
    And the ATS score is still 72
    And no evaluation starts

  @sad @PD-5.3
  Scenario: A description sent with a no-text link that already has an Application changes nothing
    Given she has a pasted-description Application whose posting is "https://jobs.lever.co/acme/fe-missing-1"
    When she sends that link again with DESC-PAYSTACK-V2, Job title "Senior Frontend Engineer" and Company "Paystack"
    Then the posting text and the Application's documents are unchanged
    And the result links to the existing Application

  # ════════════════════════════════════════════════════════════
  # PD-5.4 Description-only duplicates (OQ-4 d)
  # ════════════════════════════════════════════════════════════

  @duplicate @PD-5.4
  Scenario: An identical description-only paste returns the earlier posting
    Given she has a description-only posting from DESC-PAYSTACK with Job title "Senior Frontend Engineer" and Company "Paystack"
    When she sends DESC-PAYSTACK with Job title "Senior Frontend Engineer" and Company "Paystack" and no link
    Then the result shows "You already have this Job Posting."
    And the result links to the earlier posting
    And she still has exactly one description-only posting with that text, title and company
    And no evaluation starts

  @duplicate @PD-5.4 @interpretation
  Scenario: Whitespace differences alone still match an earlier description-only paste
    Given she has a description-only posting from DESC-PAYSTACK with Job title "Senior Frontend Engineer" and Company "Paystack"
    When she sends DESC-PAYSTACK with two leading spaces, a trailing line break and a double space between two words, Job title " Senior Frontend Engineer " and Company "Paystack"
    Then the result shows "You already have this Job Posting."
    And she still has exactly one description-only posting with that title and company

  @happy @PD-5.4
  Scenario Outline: A description-only paste that differs in any part creates a new posting
    Given she has a description-only posting from DESC-PAYSTACK with Job title "Senior Frontend Engineer" and Company "Paystack"
    When she sends <description> with Job title "<title>" and Company "<company>" and no link
    Then a new pasted-description posting is stored for her
    And she has two description-only postings

    Examples:
      | description       | title                    | company     |
      | DESC-PAYSTACK-V2  | Senior Frontend Engineer | Paystack    |
      | DESC-PAYSTACK     | Staff Frontend Engineer  | Paystack    |
      | DESC-PAYSTACK     | Senior Frontend Engineer | Flutterwave |

  @happy @PD-5.4
  Scenario: A description-only paste does not match a posting that has a link
    Given she has a pasted-description posting for "https://www.linkedin.com/jobs/view/4012345678" with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Paystack"
    When she sends DESC-PAYSTACK with Job title "Senior Frontend Engineer" and Company "Paystack" and no link
    Then a new description-only pasted-description posting is stored for her

  @permission @PD-5.4 @PD-2.6
  Scenario: A description-only paste never matches another Candidate's paste
    Given "bola@example.com" may have her postings evaluated
    And "ada@example.com" has a description-only posting from DESC-PAYSTACK with Job title "Senior Frontend Engineer" and Company "Paystack"
    When "bola@example.com" sends DESC-PAYSTACK with Job title "Senior Frontend Engineer" and Company "Paystack" and no link
    Then a new pasted-description posting is stored for "bola@example.com"
    And the result does not show "You already have this Job Posting."

  # ════════════════════════════════════════════════════════════
  # PD-5.5 Concurrent identical pastes
  # ════════════════════════════════════════════════════════════

  @duplicate @PD-5.5
  Scenario: A double click on a description-only paste creates one posting and one evaluation
    Given she has no description-only posting
    When she sends DESC-PAYSTACK with Job title "Senior Frontend Engineer" and Company "Paystack" twice in quick succession
    Then she has exactly one description-only posting with that text, title and company
    And exactly one evaluation started for it
    And neither result is an error

  @duplicate @PD-5.5
  Scenario: Two concurrent pastes of the same link and description create one posting and one evaluation
    Given she has no posting for "https://www.linkedin.com/jobs/view/4012345678"
    When two requests sending that link with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Paystack" arrive at the same moment from two tabs
    Then she has exactly one posting for that link
    And exactly one evaluation started for it

  @duplicate @PD-5.5
  Scenario: Two concurrent descriptions attaching to the same known no-text link leave one posting and at most one evaluation running
    Given she has a posting with origin "pasted_link" for "https://www.linkedin.com/jobs/view/4012345678" with empty posting text
    When two requests sending that link with DESC-PAYSTACK arrive at the same moment
    Then she has exactly one posting for that link with posting text DESC-PAYSTACK
    And exactly one evaluation started for it

  @manual @PD-5.5
  Scenario: Two tabs pasting the same description in the browser show one posting
    Given she has the "Add a job link" form open in two browser tabs
    When she sends DESC-PAYSTACK with the same Job title and Company from both tabs within one second
    Then the Job Postings page lists exactly one posting titled "Senior Frontend Engineer" at "Paystack"
