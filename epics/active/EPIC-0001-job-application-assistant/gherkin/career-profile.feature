# Source: prd.r2.md — User story 1; Acceptance criteria 1.1, 1.3, 1.4, 1.5
# r2: Candidate decision "the Candidate can edit the approved Career Profile. Edits create a new
#     version that needs approval before new Tailored Documents use it; sent Applications keep
#     the version they used." UI copy from design-spec.r1.md (C-PROFILE-*, C-CONFIRM-1/16/17,
#     C-VAL-PROFILE-*).
# r4: sources prd.r3.md (AC 1.1, 1.4, Goals line 8, Candidate decision (r3, 2026-10-18) on resume
#     limits), CONTEXT.md ("never invent skills, metrics, dates, titles, or qualifications"; resumes over
#     20 PDF pages or 60,000 characters are refused and the message names the reason), api-contract.md
#     v1.2.1 (resume_file_invalid, resume_unreadable and its parsing limits, resume_storage_unavailable,
#     drafting.failureReason, sourceQuote, droppedFactCount, salary amounts "at most 2 decimals"), and
#     the slice 2 QA, code review (CR2-02, CR2-03) and security (SEC-203) reports.
#     - Drafted facts must cite resume text. A fact or section whose quote is not in the resume is
#       dropped and counted (QA TC-105, TC-106).
#     - Fact-to-quote consistency (CR2-02, SEC-203): a drafted fact is kept only if its text is supported
#       by its quote. A section's title, employer and dates must appear in, or match, its section quote.
#       "Supported" means every number, date, title, employer and other proper noun in the text appears
#       in the quote, after the same normalisation used for quote matching (typographic dashes and quotes,
#       case, spacing). Rephrasing is allowed. An unsupported fact or heading is dropped and counted
#       (r4b, see below). A quote copied from an instruction line inside the resume (SEC-203 case B) can contain every
#       name the invented fact uses, so this rule does not catch it; the Candidate's review of each
#       fact beside its quote is the control (closed in r5 by prd.r4.md AC 10.6, not asserted).
#     - Resume limits: PDF at most 20 pages, extracted text at most 60,000 characters, plus the DOCX
#       limits in api-contract.md v1.2.1. The refusal names the reason: too many pages, too long, or
#       unreadable.
#     - Salary amounts with at most 2 decimals are accepted (CR2-03), including 0.07, 0.29 and 4800.10.
# r4b: Candidate decisions (r3, 2026-10-18) "a drafted fact or section heading whose text isn't supported
#     by its quote ... is dropped before the Candidate sees the draft, and counted. It is not shown
#     flagged for review" and "salary amounts must be greater than zero, with at most 2 decimals". The
#     flagged-for-review option is deleted. Copy from design-spec.r3.md (authoritative):
#     - Refusals: C-PROFILE-4a (over 20 pages), C-PROFILE-4b (over 60,000 characters), C-PROFILE-4c (DOCX
#       zip limits), C-PROFILE-4d (parsing over 5 s or 384 MB), C-PROFILE-4 (no usable text), each with
#       the action "Choose another file".
#     - Storage failure: C-PROFILE-10 with C-PROFILE-10a and "Try again", on upload and after reload.
#     - Drafting failures (design-spec.r3.md F1 table): an Anthropic error shows C-PROFILE-11; a reply
#       with no fact that matches the resume shows C-PROFILE-4e. C-PROFILE-4 now means "no usable text"
#       only, so the r4 drafting-failure scenarios move to these IDs.
#     - Dropped count: C-PROFILE-23, which counts each dropped fact; a dropped heading drops its facts
#       and every one is counted (as slice 2 does for an invented section quote). Quote label: C-PROFILE-Q1 "From your resume". Candidate-written or
#       edited text: C-PROFILE-Q2 "Written by you".
#     - Salary, first match wins: C-VAL-SAL-1 (empty or not a number), C-VAL-SAL-2 (zero or negative),
#       C-VAL-SAL-3 (more than 2 decimals), C-VAL-SAL-4 (over 100,000,000).
# r5: prd.r4.md. New @r5 tags use r4 AC numbering (1.4 is the first-draft rule).
#     - OQ-D8 (AC 1.4): the first drafted Career Profile is approved as drafted; it offers no edit before
#       approval, and edits after approval create version 2. Once a Career Profile exists the resume
#       cannot be replaced to redraft it.
#     - draft_exists (QA-2B-03, api-contract.md v1.3.0): when a draft is saved while a resume is being
#       drafted, the resume isn't used. The draft view shows C-PROFILE-17 (info, not an error) with
#       "Discard draft", which opens C-CONFIRM-17. The notice goes when the draft is discarded or
#       approved, or a new upload starts. Discarding a first draft leaves no Career Profile, so uploading
#       again is allowed under OQ-D8. OPEN[product-manager]: with no Career Profile yet, a draft save
#       during the first drafting is an edit before approval, which AC 1.4 rules out; the backend still
#       accepts it (CR2-06 race), so the scenario states the save was accepted and asserts the notice.
#     - SEC-213: a capitalised title, skill or employer that opens a fact or follows a colon (or a period)
#       is a claim like any other and must appear in the quote; it is dropped and counted otherwise. A
#       common opening verb such as "Led" or "Built" is not a claim, so a supported fact that starts with
#       one is kept.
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

  # SUPERSEDED from EPIC-0002 slice B1 (architecture.r4.md "Work-authorization and sponsorship answers under Job
  #   Preferences"; design-spec.r6.md "B1 interim Settings" decision 3): the free-text setting is no longer shown or
  #   read. Work authorization is the home country plus the countries in Job Preferences. Replaced by EPIC-0002
  #   gherkin/settings-b1.feature "Settings has no Location and work authorization section" and
  #   eligibility-under-job-preferences.feature "The Operator's work answers come from her Job Preferences, not the
  #   old free-text setting". Kept unedited as the pre-B1 record.
  @happy @ac-1.5 @superseded-by-B1
  Scenario: Work authorization defaults to none outside Nigeria
    Given the Candidate has not changed the work authorization setting
    When the Candidate opens the settings
    Then the work authorization is "none outside Nigeria"

  # SUPERSEDED from EPIC-0002 slice B1, as the scenario above: the Candidate changes work authorization in Job
  #   Preferences (EPIC-0002 job-preferences.feature, home country and work authorization scenarios). Replaced by
  #   EPIC-0002 gherkin/settings-b1.feature "Settings has no Location and work authorization section". Kept unedited.
  @happy @ac-1.5 @superseded-by-B1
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

  @sad @ac-1.1 @r4
  Scenario: A drafted fact whose quote is not in the resume is dropped and counted
    Given no Career Profile exists
    And the resume "ada-okafor-resume.pdf" does not contain the text "Managed a budget of USD 2 million across three product lines"
    And the drafting model proposes 5 facts, one of them "Managed a budget of USD 2 million" quoting "Managed a budget of USD 2 million across three product lines"
    When the Candidate uploads the resume "ada-okafor-resume.pdf"
    Then a draft Career Profile version 1 is created with 4 facts
    And the fact "Managed a budget of USD 2 million" is not in the draft
    And the draft records 1 dropped fact
    And the draft shows "The assistant left out 1 fact(s) or heading(s) it couldn't match to your resume: the quoted text wasn't in your resume, or it didn't contain every number, date, title, employer and name they stated. If something from your resume is missing below, add it with Edit Career Profile."
    And every kept fact shows its source quote under the label "From your resume"

  @sad @ac-1.1 @r4
  Scenario: A drafted section whose own quote is not in the resume is dropped with all its facts
    Given no Career Profile exists
    And the resume "ada-okafor-resume.pdf" does not mention "Imaginary Corp"
    And the drafting model proposes a section "Staff Engineer" at "Imaginary Corp" quoting "Imaginary Corp, Staff Engineer, 2019-2021" with 2 facts
    When the Candidate uploads the resume "ada-okafor-resume.pdf"
    Then the draft Career Profile has no section for "Imaginary Corp"
    And neither of its 2 facts is in the draft
    And the draft records 2 dropped facts
    And the draft shows "The assistant left out 2 fact(s) or heading(s) it couldn't match to your resume: the quoted text wasn't in your resume, or it didn't contain every number, date, title, employer and name they stated. If something from your resume is missing below, add it with Edit Career Profile."

  @sad @ac-1.1 @r4
  Scenario: Drafting that fails shows the failure state with "Try again"
    Given no Career Profile exists
    And Anthropic will return an error for the next drafting request
    When the Candidate uploads the resume "ada-okafor-resume.pdf"
    Then the Career Profile page shows "Couldn't reach Anthropic to draft your Career Profile, so no draft was made. Your file is fine. Try again in a few minutes." with the action "Try again"
    And no Career Profile version is created

  @sad @ac-1.1 @r4
  Scenario: "Try again" after a drafting failure drafts the Career Profile
    Given no Career Profile exists
    And the last drafting attempt for "ada-okafor-resume.pdf" failed
    And Anthropic will return a valid draft for the next drafting request
    When the Candidate selects "Try again" with the resume "ada-okafor-resume.pdf"
    Then a draft Career Profile version 1 is created from the resume
    And the page no longer shows "Couldn't reach Anthropic to draft your Career Profile, so no draft was made. Your file is fine. Try again in a few minutes."

  @sad @ac-1.1 @r4
  Scenario: Drafting that keeps no verified fact shows the failure state with "Try again"
    Given no Career Profile exists
    And no quote the drafting model proposes for "ada-okafor-resume.pdf" appears in the resume
    When the Candidate uploads the resume "ada-okafor-resume.pdf"
    Then the Career Profile page shows "Couldn't draft a Career Profile from this resume. Anthropic's reply had no facts the assistant could match to your resume text. Try again, or upload a version with plainer formatting." with the action "Try again"
    And no Career Profile version is created

  @sad @ac-1.1 @ac-1.2 @r4
  Scenario: A storage failure shows the storage error and makes no Anthropic call
    Given no Career Profile exists
    And the server cannot store uploaded resume files
    When the Candidate uploads the resume "ada-okafor-resume.pdf"
    Then the error "Couldn't save your resume on the server. Nothing was sent to Anthropic. Try again later." is shown with the action "Try again"
    And under it the line "Your file is fine. The server's storage needs fixing, so another try may fail the same way until it is." is shown
    And the page does not show "Couldn't draft a Career Profile from this file."
    And no request is sent to Anthropic
    And no Career Profile version is created

  @sad @ac-1.1 @r4
  Scenario: After a storage failure the failed attempt still shows the storage error with "Try again"
    Given no Career Profile exists
    And the last upload of "ada-okafor-resume.pdf" failed because the server could not store the file
    When the Candidate opens the Career Profile page
    Then the error "Couldn't save your resume on the server. Nothing was sent to Anthropic. Try again later." is shown with the action "Try again"
    And under it the line "Your file is fine. The server's storage needs fixing, so another try may fail the same way until it is." is shown
    And the page does not show "Couldn't draft a Career Profile from this file."

  # ── Fact-to-quote consistency (r4, CR2-02, SEC-203) ─────────

  @happy @ac-1.1 @r4
  Scenario: A drafted fact that rephrases its quote without adding claims is kept
    Given no Career Profile exists
    And the quote "Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024" appears in the resume "ada-okafor-resume.pdf"
    And the drafting model proposes the fact "Led 4 frontend engineers at Brightwave Ltd from 2021 to 2024" quoting "Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024"
    When the Candidate uploads the resume "ada-okafor-resume.pdf"
    Then the draft contains the fact "Led 4 frontend engineers at Brightwave Ltd from 2021 to 2024"
    And the draft records 0 dropped facts

  @happy @ac-1.1 @r4
  Scenario: A drafted section whose title, employer and dates match its quote is kept
    Given no Career Profile exists
    And the quote "Brightwave Ltd, Senior Frontend Engineer, 2021-2024" appears in the resume "ada-okafor-resume.pdf"
    And the drafting model proposes a section with title "Senior Frontend Engineer", employer "Brightwave Ltd" and dates "2021–2024" quoting "Brightwave Ltd, Senior Frontend Engineer, 2021-2024"
    When the Candidate uploads the resume "ada-okafor-resume.pdf"
    Then the draft contains the section "Senior Frontend Engineer" at "Brightwave Ltd", "2021–2024"

  @happy @ac-1.1 @r4
  Scenario: Each section and each fact shows its source quote on review
    Given a draft Career Profile version 1 has the section "Senior Frontend Engineer" at "Brightwave Ltd" quoting "Brightwave Ltd, Senior Frontend Engineer, 2021-2024"
    And that section has the fact "Led a team of 4 frontend engineers at Brightwave Ltd, 2021–2024" quoting "Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024"
    When the Candidate opens the Career Profile
    Then the section heading "Senior Frontend Engineer" shows the label "From your resume" above the quote "Brightwave Ltd, Senior Frontend Engineer, 2021-2024"
    And the fact shows the label "From your resume" above the quote "Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024"

  @happy @ac-1.1 @r4
  Scenario: A fact the Candidate writes or edits has no source quote and is not checked against one
    Given Career Profile version 1 is approved
    When the Candidate edits the fact "Led a team of 4 frontend engineers at Brightwave Ltd, 2021–2024" to "Led a team of 5 frontend engineers at Brightwave Ltd, 2021–2024" and saves the draft
    Then Career Profile version 2 contains the fact "Led a team of 5 frontend engineers at Brightwave Ltd, 2021–2024"
    And that fact has no source quote
    And that fact shows "Written by you" where the quote would be

  @sad @ac-1.1 @r4
  Scenario Outline: A drafted fact whose text the quote does not support is dropped and counted
    Given no Career Profile exists
    And the quote "<quote>" appears in the resume "ada-okafor-resume.pdf"
    And the drafting model proposes 5 facts, one of them "<fact>" quoting "<quote>"
    When the Candidate uploads the resume "ada-okafor-resume.pdf"
    Then the fact "<fact>" is not in the draft
    And the draft records 1 dropped fact
    And a draft Career Profile version 1 is created with 4 facts
    And the draft shows "The assistant left out 1 fact(s) or heading(s) it couldn't match to your resume: the quoted text wasn't in your resume, or it didn't contain every number, date, title, employer and name they stated. If something from your resume is missing below, add it with Edit Career Profile."

    Examples:
      | fact                                                            | quote                                                           | unsupported claim |
      | Holds a PhD in Computer Science from MIT                        | BSc Computer Science, University of Lagos, 2014                 | qualification     |
      | Led a team of 12 frontend engineers at Brightwave Ltd           | Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024 | number            |
      | Led a team of 4 frontend engineers at Kora Payments, 2021-2024  | Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024 | employer          |
      | Led a team of 4 frontend engineers at Brightwave Ltd, 2018-2024 | Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024 | dates             |
      | Engineering Manager for 4 frontend engineers at Brightwave Ltd  | Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024 | title             |

  @sad @ac-1.1 @r4
  Scenario Outline: A drafted section whose heading the section quote does not support is dropped with its facts
    Given no Career Profile exists
    And the quote "Brightwave Ltd, Senior Frontend Engineer, 2021-2024" appears in the resume "ada-okafor-resume.pdf"
    And the drafting model proposes a section with title "<title>", employer "<employer>" and dates "<dates>" quoting "Brightwave Ltd, Senior Frontend Engineer, 2021-2024" with 3 facts
    When the Candidate uploads the resume "ada-okafor-resume.pdf"
    Then the draft has no section titled "<title>" at "<employer>"
    And the draft records 3 dropped facts
    And the draft shows "The assistant left out 3 fact(s) or heading(s) it couldn't match to your resume: the quoted text wasn't in your resume, or it didn't contain every number, date, title, employer and name they stated. If something from your resume is missing below, add it with Edit Career Profile."

    Examples:
      | title                    | employer       | dates     | mismatch |
      | Engineering Manager      | Brightwave Ltd | 2021-2024 | title    |
      | Senior Frontend Engineer | Brightwave Inc | 2021-2024 | employer |
      | Senior Frontend Engineer | Brightwave Ltd | 2019-2024 | dates    |

  # ── SEC-213: claims at a sentence start or after a colon (r5) ─

  @sad @ac-1.1 @r5
  Scenario Outline: An invented claim at a sentence start or after a colon is dropped and counted
    Given no Career Profile exists
    And the quote "<quote>" appears in the resume "ada-okafor-resume.pdf"
    And the drafting model proposes 5 facts, one of them "<fact>" quoting "<quote>"
    When the Candidate uploads the resume "ada-okafor-resume.pdf"
    Then the fact "<fact>" is not in the draft
    And the draft records 1 dropped fact
    And the draft shows "The assistant left out 1 fact(s) or heading(s) it couldn't match to your resume: the quoted text wasn't in your resume, or it didn't contain every number, date, title, employer and name they stated. If something from your resume is missing below, add it with Edit Career Profile."

    Examples:
      | fact                                                                           | quote                                                           | position       | invented |
      | Director of 4 frontend engineers at Brightwave Ltd, 2021-2024                  | Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024 | sentence start | title    |
      | Kubernetes clusters run by a team of 4 frontend engineers at Brightwave Ltd    | Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024 | sentence start | skill    |
      | Employer: Google                                                               | Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024 | after a colon  | employer |
      | Led a team of 4 frontend engineers at Brightwave Ltd. Google acquired the team | Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024 | after a period | employer |

  @happy @ac-1.1 @r5
  Scenario Outline: A supported fact that opens with a common verb is kept
    Given no Career Profile exists
    And the quote "<quote>" appears in the resume "ada-okafor-resume.pdf"
    And the drafting model proposes the fact "<fact>" quoting "<quote>"
    When the Candidate uploads the resume "ada-okafor-resume.pdf"
    Then the draft contains the fact "<fact>"
    And the draft records 0 dropped facts

    Examples:
      | fact                                                  | quote                                                             |
      | Led 4 frontend engineers at Brightwave Ltd, 2021-2024 | Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024   |
      | Built a React merchant dashboard at Brightwave Ltd    | Built a React and TypeScript merchant dashboard at Brightwave Ltd |
      | Mentored 6 junior developers                          | Mentored 6 junior developers across two squads                    |
      | Stack: React and TypeScript                           | Built a React and TypeScript merchant dashboard at Brightwave Ltd |

  # ── Resume not used because edits were saved first (r5) ─────

  @sad @ac-1.1 @r5
  Scenario: A draft saved while the resume is being drafted means the resume isn't used
    Given no Career Profile exists
    And the Candidate uploaded the resume "ada-okafor-resume.pdf" and drafting is in progress
    When a Career Profile draft save from the Candidate is accepted before drafting finishes
    And drafting finishes
    Then Career Profile version 1 holds the Candidate's saved draft
    And no fact drafted from "ada-okafor-resume.pdf" is in version 1
    And the draft view shows "Your resume ada-okafor-resume.pdf wasn't used, because you saved edits first. To draft from the resume instead, discard this draft and upload the resume again." with the action "Discard draft"
    And the page shows no drafting failure alert

  @sad @ac-1.1 @r5
  Scenario: The resume-not-used notice is still shown after a reload
    Given Career Profile version 1 is a draft the Candidate saved while "ada-okafor-resume.pdf" was being drafted
    When the Candidate reloads the Career Profile page
    Then the draft view shows "Your resume ada-okafor-resume.pdf wasn't used, because you saved edits first. To draft from the resume instead, discard this draft and upload the resume again." with the action "Discard draft"

  @happy @ac-1.1 @r5
  Scenario: "Discard draft" on the resume-not-used notice lets the Candidate draft from the resume
    Given Career Profile version 1 is a draft the Candidate saved while "ada-okafor-resume.pdf" was being drafted
    When the Candidate selects "Discard draft" on the notice and confirms the dialog "Discard draft version 1?"
    Then no Career Profile version exists
    And the notice "Your resume ada-okafor-resume.pdf wasn't used" is no longer shown
    And the Candidate can upload the resume "ada-okafor-resume.pdf" again

  @happy @ac-1.1 @r5
  Scenario Outline: The resume-not-used notice goes away
    Given Career Profile version 1 is a draft the Candidate saved while "ada-okafor-resume.pdf" was being drafted
    When <action>
    Then the notice "Your resume ada-okafor-resume.pdf wasn't used" is no longer shown

    Examples:
      | action                                                                                  |
      | the Candidate approves the draft and confirms the dialog "Approve your Career Profile?" |
      | the Candidate discards the draft and uploads "ada-okafor-resume.pdf" again              |

  @boundary @ac-1.1 @r5
  Scenario: The resume-not-used notice without a stored filename
    Given Career Profile version 1 is a draft the Candidate saved while a resume with no stored filename was being drafted
    When the Candidate opens the Career Profile page
    Then the draft view shows "Your resume wasn't used, because you saved edits first. To draft from the resume instead, discard this draft and upload the resume again." with the action "Discard draft"

  # ── First draft and resume replacement (r5, OQ-D8) ──────────

  @sad @ac-1.4 @r5
  Scenario: The first drafted Career Profile offers no edit before approval
    Given a draft Career Profile version 1 was drafted from the resume "ada-okafor-resume.pdf"
    And no Career Profile version is approved
    When the Candidate opens the Career Profile
    Then "Approve Career Profile" is offered
    And no "Edit Career Profile" action is offered

  @sad @ac-1.4 @r5
  Scenario: An approved Career Profile cannot be redrafted from a new resume
    Given Career Profile version 1 is approved
    And no draft version exists
    When the Candidate opens the Career Profile
    Then no resume upload is offered
    And "Edit Career Profile" is offered

  @sad @ac-1.4 @r5
  Scenario: A resume upload while a draft version exists is refused
    Given Career Profile version 1 is approved
    And Career Profile version 2 is a draft
    When a resume upload for "ada-okafor-resume-2026.pdf" is attempted
    Then the upload is refused with "You already have draft version 2. Approve or discard it before uploading a new resume." and the link "Go to the draft"
    And no request is sent to Anthropic
    And Career Profile version 2 is unchanged

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-1.1
  Scenario: Uploading a file that is not a PDF or DOCX resume is refused
    Given no Career Profile exists
    When the Candidate uploads the file "ada-okafor-resume.png"
    Then the error "Upload a PDF or DOCX resume up to 5 MB." is shown
    And no Career Profile is created

  @validation @ac-1.1 @r4
  Scenario Outline: A resume that breaches a resume limit is refused with its reason and sent nowhere
    Given no Career Profile exists
    When the Candidate uploads "<file>"
    Then the refusal "<message>" is shown with the action "Choose another file"
    And no request is sent to Anthropic
    And no Career Profile version is created

    Examples:
      | file                                                              | message                                                                                                                                                                                |
      | a PDF resume of 21 pages                                          | This PDF has more than 20 pages, the limit for a resume, so nothing was sent. Upload a shorter version without portfolios or case studies.                                             |
      | a DOCX resume whose extracted text is 60,001 characters           | This resume has more than 60,000 characters of text, so nothing was sent. Cut it down to the roles and facts you want employers to see, then upload it again.                          |
      | a PDF resume of 3 pages whose extracted text is 60,001 characters | This resume has more than 60,000 characters of text, so nothing was sent. Cut it down to the roles and facts you want employers to see, then upload it again.                          |
      | a scanned PDF resume with no extractable text                     | Couldn't draft a Career Profile from this file. It has no text the assistant can read, which usually means it's a scan or an image. Upload a PDF or DOCX with selectable text.         |
      | a DOCX resume with 201 zip entries                                | This Word file is too big to open safely once unpacked, so nothing was sent. Large images or embedded files usually cause this. Remove them or save it as a PDF, then upload it again. |
      | a DOCX resume whose entries total more than 20 MB uncompressed    | This Word file is too big to open safely once unpacked, so nothing was sent. Large images or embedded files usually cause this. Remove them or save it as a PDF, then upload it again. |
      | a DOCX resume with one entry over 8 MB uncompressed               | This Word file is too big to open safely once unpacked, so nothing was sent. Large images or embedded files usually cause this. Remove them or save it as a PDF, then upload it again. |
      | a DOCX resume with a 2 MB entry compressed more than 100:1        | This Word file is too big to open safely once unpacked, so nothing was sent. Large images or embedded files usually cause this. Remove them or save it as a PDF, then upload it again. |
      | a DOCX resume whose text extraction takes longer than 5 seconds   | This file took too long to read, so nothing was sent. Save it again as a PDF from your word processor, then upload it again.                                                           |
      | a PDF resume whose text extraction uses more than 384 MB          | This file took too long to read, so nothing was sent. Save it again as a PDF from your word processor, then upload it again.                                                           |

  @validation @ac-1.1 @r4
  Scenario: A refused resume names its reason, not only that drafting failed
    Given no Career Profile exists
    When the Candidate uploads a PDF resume of 21 pages
    Then the refusal "This PDF has more than 20 pages, the limit for a resume, so nothing was sent. Upload a shorter version without portfolios or case studies." is shown
    And the page does not show "Couldn't draft a Career Profile from this file."

  @validation @ac-1.4 @r4
  Scenario Outline: A salary amount that is empty, not above zero, over the maximum, or has more than 2 decimals is refused
    When the Candidate saves "<amount>" as the <card> amount
    Then the error "<error>" is shown
    And the <card> keeps its previous value

    Examples:
      | card                                | amount       | error                                       |
      | gross-salary Approved Answer policy |              | Enter an amount like 48000 or 4000.50.      |
      | gross-salary Approved Answer policy | forty        | Enter an amount like 48000 or 4000.50.      |
      | gross-salary Approved Answer policy | 0.00         | Enter an amount greater than 0.             |
      | gross-salary Approved Answer policy | 0            | Enter an amount greater than 0.             |
      | gross-salary Approved Answer policy | 4800.105     | Use at most 2 decimal places, like 4000.50. |
      | gross-salary Approved Answer policy | 0.075        | Use at most 2 decimal places, like 4000.50. |
      | gross-salary Approved Answer policy | 100000000.01 | Enter 100,000,000 or less.                  |
      | current salary                      | 0.00         | Enter an amount greater than 0.             |
      | current salary                      | 4800.105     | Use at most 2 decimal places, like 4000.50. |
      | preferred net pay                   | -1.00        | Enter an amount greater than 0.             |
      | preferred net pay                   | 0.00         | Enter an amount greater than 0.             |
      | preferred net pay                   | 0            | Enter an amount greater than 0.             |
      | preferred net pay                   | 4800.105     | Use at most 2 decimal places, like 4000.50. |

  @validation @ac-1.1 @r2
  Scenario: Approving a draft version with an empty fact is refused
    Given Career Profile version 1 is approved
    And Career Profile version 2 is a draft with one fact left empty
    When the Candidate attempts to approve version 2
    Then the error "Enter the fact or remove it." is shown on the empty fact
    And Career Profile version 2 status is still "Draft"
    And Career Profile version 1 is the source for new Tailored Documents

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-1.1 @r4
  Scenario Outline: A resume exactly at a limit is accepted
    Given no Career Profile exists
    When the Candidate uploads "<file>"
    Then the resume is accepted for drafting
    And exactly one drafting request is sent to Anthropic

    Examples:
      | file                                                            |
      | a PDF resume of exactly 20 pages                                |
      | a DOCX resume whose extracted text is exactly 60,000 characters |
      | a PDF resume of exactly 5,242,880 bytes                         |

  @boundary @ac-1.4 @r4
  Scenario Outline: A salary amount with at most 2 decimals is accepted
    When the Candidate saves "<amount>" as the <card> amount
    Then the <card> is stored with the amount <amount>

    Examples:
      | card                                | amount    |
      | gross-salary Approved Answer policy | 0.07      |
      | gross-salary Approved Answer policy | 0.29      |
      | gross-salary Approved Answer policy | 4800.10   |
      | gross-salary Approved Answer policy | 0.01      |
      | current salary                      | 0.07      |
      | current salary                      | 0.29      |
      | current salary                      | 4800.10   |
      | preferred net pay                   | 0.07      |
      | preferred net pay                   | 0.29      |
      | preferred net pay                   | 4800.10   |
      | preferred net pay                   | 4800      |
      | gross-salary Approved Answer policy | 100000000 |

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
    # From EPIC-0002 slice B1 the step below no longer holds (the free-text setting is gone; see the
    #   @superseded-by-B1 scenarios above). The rest of this scenario holds.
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
