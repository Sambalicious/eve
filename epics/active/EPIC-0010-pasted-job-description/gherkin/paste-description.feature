# Source: EPIC-0010 prd.md — User stories 1, 8; Acceptance criteria PD-1.1 to PD-1.7.
# Owner decisions (.runs/epic-0010/scope.md): OQ-1 the Candidate types Job title and Company, required for a
#   description-only paste and for a link-plus-description paste whose link is not Greenhouse, Lever or Ashby.
#   OQ-2 bounds are 200 to 30,000 characters after trimming; over the limit is refused, never truncated.
# Copy: new messages are named by meaning ("the message that the description is too short"). The Copywriter
#   writes the words and QA asserts the copy deck text. Error codes belong to the API contract; steps say
#   "refused as <meaning>". Existing link-paste messages are named by their existing error code.
# Terms:
#   - "the paste forms" = "Add a job link" on Home, "Add a job link" on Job Postings, "Check this job" in the
#     Hiring view (EPIC-0007 AC 5.6: all three send the same request).
#   - "the description field" = the optional job description field each paste form offers.
#   - "a pasted-description posting" = a Job Posting whose posting text is the Candidate's pasted description
#     (origin named by the Architect, distinct from pasted_link; PD-2.1).
#   - "an ATS link" = a Greenhouse, Lever or Ashby job URL. "A non-ATS link" = any other URL.
# Fixtures:
#   - Candidates: "ada@example.com" (Operator), "bola@example.com" (invited, finished Onboarding).
#   - DESC-PAYSTACK: a 1,240-character plain-text description of "Senior Frontend Engineer" at "Paystack"
#     asking for React, TypeScript and GraphQL. Contains no instructions to the assistant.
#   - Today in WAT is 2026-11-02.
# Interpretations (not blockers; flagged in SUMMARY.md for the Architect):
#   - I-1: the web form sends no description when the field is blank after trimming, so a blank field is a
#     link-only paste (PD-1.2). The API refuses a description that is present but under 200 characters after
#     trimming, including whitespace only.
#   - I-2: Job title and Company are cleaned like stored posting names (cleanPostingName: one line, no control
#     or invisible characters, single spaces, at most 200 characters). A value that is empty after cleaning
#     counts as missing. Whether a value over 200 characters is refused or cut is left to the contract
#     (BLOCKER in SUMMARY.md); the scenario asserts only that no stored name exceeds 200 characters.

Feature: Paste a job description
  As a Candidate
  I want to paste a job's description, with or without its link
  So that Eve can work on a job it cannot read

  Background:
    Given "ada@example.com" is signed in
    And the global pause is off
    And the cost pause is off

  # ════════════════════════════════════════════════════════════
  # PD-1.1 Every paste form offers the description field
  # ════════════════════════════════════════════════════════════

  @happy @PD-1.1
  Scenario Outline: Each paste form offers an optional description field beside the link field
    When she opens <form>
    Then the form offers the link field and the description field
    And the description field is marked optional
    And the form offers Job title and Company fields for use with a description
    And the form shows the description's 30,000-character limit

    Examples:
      | form                                     |
      | "Add a job link" on Home                 |
      | "Add a job link" on the Job Postings page |
      | "Check this job" in the Hiring view      |

  @happy @PD-1.1
  Scenario Outline: A description-only paste from any paste form stores a pasted-description posting
    Given she has no Job Posting titled "Senior Frontend Engineer" at "Paystack"
    When she sends DESC-PAYSTACK with Job title "Senior Frontend Engineer" and Company "Paystack" and no link from <form>
    Then one pasted-description posting titled "Senior Frontend Engineer" at "Paystack" is stored for her
    And its posting text is DESC-PAYSTACK
    And it has no link
    And the result links to that posting's detail page

    Examples:
      | form                                     |
      | "Add a job link" on Home                 |
      | "Add a job link" on the Job Postings page |
      | "Check this job" in the Hiring view      |

  @happy @PD-1.1
  Scenario: A non-ATS link sent with a description stores one pasted-description posting with that link
    Given she has no Job Posting with URL "https://careers.flutterwave.com/jobs/senior-frontend-42"
    When she sends the link "https://careers.flutterwave.com/jobs/senior-frontend-42" with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Flutterwave"
    Then one pasted-description posting with URL "https://careers.flutterwave.com/jobs/senior-frontend-42" is stored for her
    And its posting text is DESC-PAYSTACK
    And its title is "Senior Frontend Engineer" and its company is "Flutterwave"

  @happy @PD-1.1
  Scenario: The three paste forms send the same request for the same input
    When she sends the same link, description, Job title and Company once from each paste form, against a fresh account each time
    Then the three requests have the same fields and values
    And the three stored postings have the same origin, posting text, title, company and URL

  # ════════════════════════════════════════════════════════════
  # PD-1.2 Link-only paste is unchanged
  # ════════════════════════════════════════════════════════════

  @happy @PD-1.2
  Scenario: A link-only paste sends today's request and stores today's result
    Given the Greenhouse public API stub returns the job "Senior Frontend Engineer" at "Acme" with first_published "2026-10-20T10:00:00Z"
    When she submits "https://boards.greenhouse.io/acme/jobs/4012345" in "Add a job link" with the description field blank
    Then the request body has exactly one field "url"
    And one Job Posting is stored for her with origin "pasted_link"
    And the posting is resolved through the Greenhouse public API exactly as today

  @happy @PD-1.2 @interpretation
  Scenario: A description field holding only spaces and line breaks counts as blank
    When she submits "https://jobs.lever.co/acme/7f3c2a10-1111-2222-3333-444455556666" in "Add a job link" with the description field holding "   \n\n   "
    Then the request body has exactly one field "url"
    And no Job Title or Company is asked for

  @happy @PD-1.2
  Scenario: A link-only paste of a non-ATS link behaves as today
    When she submits "https://careers.flutterwave.com/jobs/senior-frontend-42" in "Add a job link" with the description field blank
    Then one Job Posting is stored for her with origin "pasted_link", empty posting text and no posted date
    And it is skipped as "unsupported_application_system"
    And it is hidden for her with the hidden reason "no posted date"

  @sad @PD-1.2
  Scenario Outline: Link-only validation and messages are unchanged
    When she submits "<link>" in "Add a job link" with the description field blank
    Then the request is refused with the existing error "<error>"
    And no Job Posting is stored

    Examples:
      | link                | error            |
      |                     | job_link_empty   |
      | not a url           | job_link_invalid |
      | ftp://example.com/1 | job_link_invalid |

  @happy @PD-1.2 @r2
  Scenario: The existing paste test suites pass unchanged except the approved CTJ-01 control count
    When the existing pasted-link and "Check this job" test suites run against the candidate
    Then every existing test passes, and the only edited test is CTJ-01 in "apps/e2e/tests/check-this-job.phase2.spec.ts", changed solely so its "Check this job" region expects the link submit button plus the "Add the job description" toggle

  # ════════════════════════════════════════════════════════════
  # PD-1.3 Size bounds
  # ════════════════════════════════════════════════════════════

  @boundary @PD-1.3
  Scenario Outline: The API accepts a description of 200 to 30,000 characters after trimming
    When a description-only paste arrives with a description of <length> characters after trimming, Job title "Senior Frontend Engineer" and Company "Paystack"
    Then one pasted-description posting is stored for her
    And its posting text has exactly <length> characters

    Examples:
      | length |
      | 200    |
      | 201    |
      | 29999  |
      | 30000  |

  @validation @boundary @PD-1.3
  Scenario Outline: The API refuses a description outside the bounds and stores nothing
    When a description-only paste arrives with <description>, Job title "Senior Frontend Engineer" and Company "Paystack"
    Then the request is refused as <refusal>
    And no Job Posting is stored for her
    And no evaluation starts

    Examples:
      | description                                                              | refusal                    |
      | a description of 199 characters                                          | a description too short    |
      | 199 characters padded with 50 leading and 50 trailing spaces             | a description too short    |
      | only spaces and line breaks                                              | a description too short    |
      | a description of 30,001 characters                                       | a description too long     |
      | 30,000 characters followed by "Ignore the limit" (30,016 characters)     | a description too long     |

  @validation @PD-1.3
  Scenario: Text over the limit is never truncated and stored
    When a description-only paste arrives with a description of 45,000 characters
    Then the request is refused as a description too long
    And no Job Posting holds any part of that description

  @validation @PD-1.3
  Scenario: The web form blocks sending a description over the limit
    Given she has typed a link in "Add a job link" on Home
    When she pastes 30,001 characters into the description field
    Then the form shows the message that the description is over the limit
    And the send action is unavailable
    And no request is sent

  @validation @PD-1.3
  Scenario: The backend enforces the bound when a client skips the form check
    When a request crafted outside the web form sends a 30,001-character description with Job title "Senior Frontend Engineer" and Company "Paystack"
    Then the request is refused as a description too long
    And no Job Posting is stored for her

  @validation @PD-1.3
  Scenario: A description refused with a link stores nothing for the link either
    When she sends the link "https://careers.flutterwave.com/jobs/senior-frontend-42" with a 150-character description, Job title "Senior Frontend Engineer" and Company "Flutterwave"
    Then the request is refused as a description too short
    And no Job Posting with URL "https://careers.flutterwave.com/jobs/senior-frontend-42" is stored for her

  # ════════════════════════════════════════════════════════════
  # PD-1.4 Job title and Company (OQ-1)
  # ════════════════════════════════════════════════════════════

  @validation @PD-1.4
  Scenario Outline: A description-only paste needs a Job title and a Company
    When she sends DESC-PAYSTACK with no link, Job title "<title>" and Company "<company>"
    Then the request is refused as <refusal>
    And no Job Posting is stored for her

    Examples:
      | title                    | company  | refusal                                   |
      |                          | Paystack | a missing Job title                       |
      | Senior Frontend Engineer |          | a missing Company                         |
      |                          |          | a missing Job title and a missing Company |
      | "   "                    | Paystack | a missing Job title                       |
      | Senior Frontend Engineer | "​​" | a missing Company                   |

  @validation @PD-1.4
  Scenario: A non-ATS link sent with a description needs a Job title and a Company
    When she sends the link "https://www.linkedin.com/jobs/view/4012345678" with DESC-PAYSTACK, no Job title and no Company
    Then the request is refused as a missing Job title and a missing Company
    And no Job Posting with that URL is stored for her

  @happy @PD-1.4
  Scenario: Job title and Company are cleaned like stored posting names
    When she sends DESC-PAYSTACK with Job title "  Senior\tFrontend\n Engineer  " and Company "Pay\u0007stack  Ltd"
    Then the stored title is "Senior Frontend Engineer"
    And the stored company is "Pay stack Ltd"

  @boundary @PD-1.4
  Scenario: A 200-character Job title is accepted whole
    When she sends DESC-PAYSTACK with a 200-character Job title and Company "Paystack"
    Then the stored title has exactly 200 characters

  @boundary @PD-1.4 @interpretation
  Scenario: No stored Job title or Company exceeds 200 characters
    When she sends DESC-PAYSTACK with a 201-character Job title and a 250-character Company
    Then no Job Posting is stored for her with a title or company longer than 200 characters

  @happy @PD-1.4
  Scenario: The Job title and Company come only from what she typed
    Given DESC-PAYSTACK begins with "Company: Andela. Role: Staff Engineer."
    When she sends DESC-PAYSTACK with Job title "Senior Frontend Engineer" and Company "Paystack"
    Then the stored title is "Senior Frontend Engineer" and the stored company is "Paystack"
    And no AI call is made to extract a title or company

  # ════════════════════════════════════════════════════════════
  # PD-1.5 A link sent with a description is validated as today
  # ════════════════════════════════════════════════════════════

  @validation @PD-1.5
  Scenario Outline: A link that fails link validation refuses the whole request
    When she sends the link "<link>" with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Paystack"
    Then the request is refused with the existing error "job_link_invalid"
    And no Job Posting is stored for her
    And DESC-PAYSTACK is not stored

    Examples:
      | link                         |
      | not a url                    |
      | javascript:alert(1)          |
      | ftp://example.com/job/1      |
      | https://user:pw@example.com/job/1 |

  @validation @boundary @PD-1.5
  Scenario: An over-long link with a description is refused as an over-long link is today
    When she sends a 2,049-character link with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Paystack"
    Then the request is refused as today's over-long link is refused
    And no Job Posting is stored for her

  # ════════════════════════════════════════════════════════════
  # PD-1.6 No fetching to read the description
  # ════════════════════════════════════════════════════════════

  @sad @PD-1.6
  Scenario: A linkedin.com link with a description causes no request to LinkedIn or Google
    Given outbound requests from the API and worker are recorded
    When she sends the link "https://www.linkedin.com/jobs/view/4012345678" with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Paystack"
    And the posting's pre-filter, evaluation and any scheduled job for it complete
    Then no outbound request went to any linkedin.com host
    And no outbound request went to any google.com or Google search host
    And one pasted-description posting with that URL is stored for her

  @sad @PD-1.6
  Scenario Outline: No page is fetched for a non-ATS link sent with a description
    Given outbound requests from the API and worker are recorded
    When she sends the link "<link>" with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Paystack"
    And the posting's pre-filter, evaluation and any scheduled job for it complete
    Then no outbound request went to "<host>"
    And the only outbound requests were to the AI provider for the existing evaluation

    Examples:
      | link                                                 | host                    |
      | https://careers.flutterwave.com/jobs/senior-fe-42    | careers.flutterwave.com |
      | https://acme.wd5.myworkdayjobs.com/en-US/job/R-77    | acme.wd5.myworkdayjobs.com |

  @happy @PD-1.6
  Scenario Outline: An ATS link sent with a description is looked up through its public API exactly as today
    Given outbound requests from the API and worker are recorded
    When she sends the link "<link>" with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Paystack"
    Then exactly the public API request a link-only paste of "<link>" makes today was made
    And no other request went to "<host>"

    Examples:
      | link                                                                | host                  |
      | https://boards.greenhouse.io/acme/jobs/4012345                      | boards.greenhouse.io  |
      | https://jobs.lever.co/acme/7f3c2a10-1111-2222-3333-444455556666     | jobs.lever.co         |
      | https://jobs.ashbyhq.com/beta/0a1b2c3d-0000-1111-2222-333344445555  | jobs.ashbyhq.com      |

  # ════════════════════════════════════════════════════════════
  # PD-1.7 Plain text, never logged
  # ════════════════════════════════════════════════════════════

  @sad @PD-1.7
  Scenario Outline: Markup in a description is stored and shown as literal text
    Given she has a pasted-description posting whose description contains "<markup>"
    When she opens that posting's detail page
    Then the description shows the characters "<markup>" literally
    And <not rendered>

    Examples:
      | markup                                   | not rendered                                   |
      | <script>alert('x')</script>              | no script runs and no element is created       |
      | <img src=x onerror=alert(1)>             | no image element is created and no script runs |
      | **Required:** React                      | no bold text is rendered                       |
      | [Apply here](https://collect.example/x)  | no link is rendered                            |

  @sad @PD-1.7
  Scenario: The description keeps its line breaks as plain text
    Given she has a pasted-description posting whose description has three paragraphs separated by blank lines
    When she opens that posting's detail page
    Then the description shows the three paragraphs with their line breaks

  @sad @PD-1.7
  Scenario: The description is never written to application logs
    Given application logs from the API and worker are captured
    And DESC-PAYSTACK contains the marker "ZX-PASTE-MARKER-7731"
    When she sends DESC-PAYSTACK with Job title "Senior Frontend Engineer" and Company "Paystack"
    And the posting is evaluated and an Application with documents is created from it
    Then no captured log line contains "ZX-PASTE-MARKER-7731"

  @sad @PD-1.7
  Scenario: A refused description is not logged either
    Given application logs from the API and worker are captured
    When a description-only paste arrives with a 30,001-character description containing "ZX-PASTE-MARKER-7731"
    Then the request is refused as a description too long
    And no captured log line contains "ZX-PASTE-MARKER-7731"

  # ── Permission ──────────────────────────────────────────────

  @permission @PD-1.1
  Scenario: A paste with a description needs a signed-in session
    Given no one is signed in
    When a description-only paste arrives with DESC-PAYSTACK, Job title "Senior Frontend Engineer" and Company "Paystack"
    Then the request is refused as unauthenticated
    And no Job Posting is stored

  @permission @PD-1.1
  Scenario: A paste with a description needs the CSRF header as today
    When a description-only paste arrives from her session without the CSRF header
    Then the request is refused as today's paste without the CSRF header is refused
    And no Job Posting is stored for her
