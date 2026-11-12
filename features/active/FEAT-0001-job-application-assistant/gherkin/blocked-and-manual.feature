# Source: prd.r2.md — User story 6 and 9; Acceptance criteria 6.12, 6.2, 6.14, 7.2, 9.4, 3.4, 10.7
# Assumption: after the Candidate adds a missing Approved Answer, the Blocked Application can go back
# to automatic submission and counts toward the cap on the day it is submitted.
# r2: Candidate decision "automation could not complete the form" is a seventh Blocked reason covering
#     an exhausted step or token budget, a redirect off the application host, a caught submit attempt,
#     or a field value the backend did not assign. Never submitted; Candidate emailed (E2) to apply
#     manually; Manual Application path only; no automatic retry. ADR 0008 submit fence and
#     per-attempt budgets (10 agent steps, 80k input tokens, 6k output tokens, 180 s, USD 0.03).
# Reason labels and detail copy from design-spec.r1.md (C-BLOCK-*, C-CONFIRM-5, C-EMPTY-3).
# The E2 email for the seventh reason lives in notifications.feature.
# r3: Candidate decision "a same-company review can be approved or declined. Declining drops that posting
#     and records the reason." The same-company review card (C-BLOCK-6) gains a decline action next to
#     "Approve submission" and "Mark completed manually". design-spec.r1.md has no decline action label,
#     dialog, reason field, or dropped-state copy, so scenarios assert behaviour (OPEN[designer]).
#     Queue and cap effects of a decline live in daily-cap-and-duplicates.feature.
# r5: prd.r4.md confirms the spec defaults. OQ-D16 (AC 6.12): the assistant never creates an account; a
#     step that asks for one blocks with the reason "Login", and automated account creation is in the
#     Future backlog. OQ-D14 (AC 6.15): custom screening questions are answered only from
#     custom-question Approved Answers; one with no Approved Answer blocks as "Missing Approved Answer".
#     The r3 OPEN[designer] note above is resolved by design-spec.r2.md and later (decline copy).

Feature: Blocked Applications and Manual Applications
  As the Candidate
  I want the assistant to stop and hand me any step that belongs to me
  So that nothing is guessed, bypassed, or created in my name without approval

  Background:
    Given the Activation Gate has passed
    And the global pause is off
    And the cost pause is off
    And an eligible Job Posting "Frontend Lead" at "Northwind Health" with requisition ID "NW-55" has a strong core Match
    And Tailored Documents are prepared for that Application

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-9.4
  Scenario: The Candidate completes a Blocked Application manually
    Given the Application for requisition "NW-55" is a Blocked Application with the reason "Login"
    When the Candidate marks the Blocked Application as completed manually and confirms the dialog "Mark as completed manually?"
    Then the Application is recorded as a Manual Application
    And the toast "Recorded as a Manual Application." is shown

  @happy @ac-6.12
  Scenario: The Candidate can use the prepared documents for a Manual Application
    Given the Application for requisition "NW-55" is a Blocked Application with the reason "CAPTCHA"
    When the Candidate opens the Blocked Application in the dashboard
    Then the tailored resume and cover letter are available to download

  @happy @ac-6.2 @ac-9.4
  Scenario: A Manual Application does not count toward the cap
    Given today in WAT is "2026-10-20"
    And today's automatic submission count is 2
    And the Application for requisition "NW-55" is a Blocked Application with the reason "Assessment"
    When the Candidate marks the Blocked Application as completed manually on "2026-10-20"
    Then today's automatic submission count is still 2

  @happy @ac-6.7
  Scenario: Adding the missing Approved Answer returns a Blocked Application to automatic submission
    Given today in WAT is "2026-10-21"
    And the Application for requisition "NW-55" was blocked on "2026-10-20" with the reason "Missing Approved Answer" for "Notice period"
    And today's automatic submission count is 1
    When the Candidate creates the Approved Answer for "notice period" with the value "4 weeks"
    And the assistant submits the Application and it becomes a Confirmed Submission on "2026-10-21"
    Then the automatic submission count for "2026-10-21" is 2
    And the automatic submission count for "2026-10-20" is unchanged

  @happy @ac-6.7
  Scenario: Saving the missing Approved Answer from a Blocked Application explains what happens next
    Given the Application for requisition "NW-55" is a Blocked Application with the reason "Missing Approved Answer" for "Notice period"
    When the Candidate adds the Approved Answer "4 weeks" from the Blocked Application card
    Then the card shows "Answer saved. This Application goes back to automatic submission and counts toward the cap on the day it's sent."

  @happy @ac-6.12 @ac-9.4 @r2
  Scenario: An Application whose form automation could not complete is completed manually
    Given the Application for requisition "NW-55" is a Blocked Application with the reason "Automation couldn't complete the form"
    When the Candidate marks the Blocked Application as completed manually
    Then the Application is recorded as a Manual Application

  # ── Same-company review: approve or decline (r3) ────────────

  @happy @ac-6.6 @ac-9.2 @r3
  Scenario: A same-company review offers approve, decline, and manual completion
    Given the Candidate is signed in to the dashboard with their Google account
    And "Northwind Health" has an active Application for requisition "NW-12" for "Senior Frontend Engineer"
    And the Application for requisition "NW-55" is a Blocked Application with the reason "Same-company review"
    When the Candidate opens the Blocked Application
    Then the card shows "You have an active Application at Northwind Health for Senior Frontend Engineer. Approve this one to submit it under the normal rules."
    And the available actions include approving the submission, declining the posting, and marking it completed manually

  @happy @ac-6.6 @r3
  Scenario: Declining a same-company review drops the posting and records the reason
    Given the Candidate is signed in to the dashboard with their Google account
    And "Northwind Health" has an active Application for requisition "NW-12"
    And the Application for requisition "NW-55" is a Blocked Application with the reason "Same-company review"
    When the Candidate declines it with the reason "Already in process with Northwind Health"
    Then the posting for requisition "NW-55" is dropped
    And the decline reason "Already in process with Northwind Health" is stored with it
    And the form for requisition "NW-55" is not submitted
    And it leaves the Blocked Applications list

  @happy @ac-6.6 @ac-9.5 @r3
  Scenario: A declined same-company posting shows its decline reason in Application history
    Given the Candidate is signed in to the dashboard with their Google account
    And the Candidate declined the same-company review for requisition "NW-55" with the reason "Already in process with Northwind Health"
    When the Candidate opens the record for requisition "NW-55"
    Then the record shows it was declined at same-company review
    And the record shows the reason "Already in process with Northwind Health"

  @sad @ac-6.6 @ac-6.1 @r3
  Scenario: A declined same-company posting does not count toward the cap
    Given today's automatic submission count is 3
    And the Application for requisition "NW-55" is a Blocked Application with the reason "Same-company review"
    When the Candidate declines it with the reason "Already in process with Northwind Health"
    Then today's automatic submission count is still 3

  @validation @ac-6.6 @r3
  Scenario: Declining a same-company review without a reason is refused
    Given the Candidate is signed in to the dashboard with their Google account
    And the Application for requisition "NW-55" is a Blocked Application with the reason "Same-company review"
    When the Candidate declines it with an empty reason
    Then the decline is refused
    And the Application is still a Blocked Application with the reason "Same-company review"

  @sad @ac-6.6 @r3
  Scenario: A declined same-company posting cannot then be approved
    Given the Candidate declined the same-company review for requisition "NW-55" with the reason "Already in process with Northwind Health"
    When a request asks to approve the submission for requisition "NW-55"
    Then the request is refused
    And the form for requisition "NW-55" is not submitted

  @permission @ac-6.6 @r3
  Scenario: An unauthenticated request cannot decline a same-company review
    Given the Application for requisition "NW-55" is a Blocked Application with the reason "Same-company review"
    And the request is not authenticated
    When the request attempts to decline it with the reason "Not interested"
    Then the request is refused
    And the Application is still a Blocked Application with the reason "Same-company review"

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-6.12
  Scenario Outline: Login, verification, CAPTCHA, and assessment steps block the Application
    Given the Application form for requisition "NW-55" presents <step> before any submit click
    When the assistant reaches that step
    Then the Application is a Blocked Application with the reason "<reason>"
    And the form is not submitted
    And the assistant does not attempt to complete the step
    And the Blocked Application shows "<detail>"

    Examples:
      | step                                             | reason             | detail                                                                                          |
      | a sign-in page requiring an existing account     | Login              | The form needs you to sign in to an account. The assistant doesn't sign in or create accounts. |
      | a prompt to verify the email address with a code | Email verification | The form asks to verify an email address. The assistant doesn't complete verification.         |
      | a CAPTCHA challenge                              | CAPTCHA            | The form shows a CAPTCHA. The assistant doesn't solve CAPTCHAs.                                 |
      | a required skills assessment "Frontend skills test" | Assessment      | The form includes an assessment: "Frontend skills test". Only you can take it.                 |

  @sad @ac-6.12
  Scenario: The assistant never creates an account without explicit approval
    Given the Application form for requisition "NW-55" offers "Create an account to continue"
    And the Candidate has not explicitly approved account creation for "Northwind Health"
    When the assistant reaches that step
    Then no account is created
    And the Application is a Blocked Application with the reason "Login"

  @sad @ac-6.12 @r5
  Scenario: A form that requires a new account blocks as "Login" even when account creation looks automatable
    Given the Application form for requisition "NW-55" requires "Create an account" with only an email and a password field
    When the assistant reaches that step
    Then no account is created
    And no password is generated or entered
    And the Application is a Blocked Application with the reason "Login"
    And the Candidate can complete it as a Manual Application from the prepared documents

  @happy @ac-6.15 @ac-1.3 @r5
  Scenario: A custom screening question is answered from its custom-question Approved Answer
    Given a custom-question Approved Answer exists for "Why do you want to work at Northwind Health?" with the value "I want to build patient-facing tools that ship weekly."
    And the form asks the required question "Why do you want to work at Northwind Health?"
    When the assistant fills the Application form
    Then that question's field contains "I want to build patient-facing tools that ship weekly."

  @sad @ac-6.15 @ac-6.7 @r5
  Scenario: A custom screening question with no custom-question Approved Answer blocks the Application
    Given no custom-question Approved Answer exists for "What is your favourite design system and why?"
    And the form asks the required question "What is your favourite design system and why?"
    When the assistant fills the Application form
    Then the Application is a Blocked Application with the reason "Missing Approved Answer"
    And no answer is entered for that question
    And the form is not submitted

  @sad @ac-6.15 @ac-10.8 @r5
  Scenario: A model-written answer is never used for a custom screening question
    Given no custom-question Approved Answer exists for "Describe a project you are proud of."
    And the form asks the required question "Describe a project you are proud of."
    And the model output proposes an answer drawn from the Career Profile
    When the assistant fills the Application form
    Then no answer is entered for that question
    And the Application is a Blocked Application with the reason "Missing Approved Answer"

  @sad @ac-6.12 @ac-6.1
  Scenario: A Blocked Application does not count toward the cap
    Given today's automatic submission count is 3
    When the Application for requisition "NW-55" becomes a Blocked Application with the reason "CAPTCHA"
    Then today's automatic submission count is still 3

  @sad @ac-3.4
  Scenario: A posting on an unsupported Application System can be prepared as a Manual Application
    Given an eligible Job Posting at "https://acme.wd1.myworkdayjobs.com/en-US/careers/12" on "Workday" was skipped for automatic submission
    When the Candidate chooses to prepare it as a Manual Application
    Then Tailored Documents are prepared for it
    And it is not submitted automatically

  # ── Seventh reason: automation could not complete the form ──

  @sad @ac-6.12 @ac-10.7 @r2
  Scenario Outline: A pre-click automation failure blocks the Application with a sub-reason
    Given backend code has filled the recognised fields of the form for requisition "NW-55"
    And <condition>
    When the submission attempt ends before the submit click
    Then the Application is a Blocked Application with the reason "Automation couldn't complete the form"
    And the form is not submitted
    And the Blocked Application shows "<sub-reason>"
    And the Blocked Application shows "The assistant stopped before the submit button, so the employer received nothing. Apply yourself with the prepared documents, then mark it completed manually. The assistant won't try this form again."

    Examples:
      | condition                                                                                                   | sub-reason                                                                                             |
      | the form agent uses up its per-attempt budget before every field is filled                                  | It used up its time or effort limit for this form before every field was filled.                       |
      | the page redirects the browser to "apply.thirdparty-forms.example"                                          | The form sent the browser to apply.thirdparty-forms.example, which isn't the employer's application site. |
      | the submit guard catches a submit attempt the backend did not start                                         | Something on the page tried to submit the form early. The assistant stopped it.                        |
      | fill verification finds the "LinkedIn profile" field holds a value the backend did not assign               | The "LinkedIn profile" field didn't hold the value the assistant set, so it didn't submit.             |

  @sad @ac-6.12 @ac-10.7 @r2
  Scenario Outline: Each per-attempt form-agent budget limit ends the attempt as budget used up
    Given the form for requisition "NW-55" has a required field that backend code could not classify
    And the form agent is filling the leftover fields
    When the form agent reaches <limit>
    Then the form agent's run is stopped before any submit click
    And the Application is a Blocked Application with the reason "Automation couldn't complete the form"
    And the Blocked Application shows "It used up its time or effort limit for this form before every field was filled."

    Examples:
      | limit                                |
      | its 10th step without finishing      |
      | 80,000 input tokens                  |
      | 6,000 output tokens                  |
      | 180 seconds of wall time             |
      | USD 0.03 of estimated cost           |

  @sad @ac-6.12 @r2
  Scenario Outline: The sub-reason line falls back when the host or field label is unknown
    Given the Application for requisition "NW-55" was blocked with the reason "Automation couldn't complete the form" and the sub-reason "<sub-reason>"
    And the <detail> is not known
    When the Candidate opens the Blocked Application
    Then the Blocked Application shows "<fallback>"

    Examples:
      | sub-reason               | detail        | fallback                                                                     |
      | redirected off host      | redirect host | The form sent the browser away from the employer's application site.        |
      | field value didn't match | field label   | A field didn't hold the value the assistant set, so it didn't submit.       |

  @sad @ac-6.12 @r2
  Scenario: A Blocked Application for the seventh reason offers only the Manual Application path
    Given the Application for requisition "NW-55" is a Blocked Application with the reason "Automation couldn't complete the form"
    When the Candidate opens the Blocked Application
    Then the available actions are "Open employer form", "Download resume", "Download cover letter", and "Mark completed manually"
    And no action returns the Application to automatic submission

  @sad @ac-6.12 @ac-6.14 @r2
  Scenario: The assistant never retries a form it could not complete
    Given the Application for requisition "NW-55" was blocked on "2026-10-20" with the reason "Automation couldn't complete the form"
    When the submission job runs on "2026-10-21"
    Then no submission attempt starts for requisition "NW-55"
    And the Application is still a Blocked Application

  @sad @ac-6.12 @ac-6.1 @r2
  Scenario: A form the automation could not complete does not count toward the cap
    Given today's automatic submission count is 3
    When the Application for requisition "NW-55" becomes a Blocked Application with the reason "Automation couldn't complete the form"
    Then today's automatic submission count is still 3

  @sad @ac-6.12 @r2
  Scenario: A redirect off the application host is detected even when the page loads normally
    Given the employer application host for requisition "NW-55" is "boards.greenhouse.io"
    And a click by backend code on a fillable control causes the page to load "careers.northwind-health.example/apply"
    When backend code checks the top-level origin after that call
    Then the attempt is aborted before any submit click
    And the Application is a Blocked Application with the reason "Automation couldn't complete the form"

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-9.4
  Scenario: An unauthenticated request cannot mark a Blocked Application completed
    Given the Application for requisition "NW-55" is a Blocked Application with the reason "Login"
    And the request is not authenticated
    When the request attempts to mark it completed manually
    Then the request is refused
    And the Application is still a Blocked Application

  @permission @ac-6.12 @r2
  Scenario: A request cannot return a seventh-reason Blocked Application to automatic submission
    Given the Candidate is signed in to the dashboard with their Google account
    And the Application for requisition "NW-55" is a Blocked Application with the reason "Automation couldn't complete the form"
    When a request asks to return the Application to automatic submission
    Then the request is refused
    And the Application is still a Blocked Application

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-9.4
  Scenario: Marking the same Blocked Application completed twice records one Manual Application
    Given the Application for requisition "NW-55" has been marked completed manually
    When the Candidate marks it completed manually again
    Then exactly one Manual Application exists for requisition "NW-55"

  @duplicate @ac-6.5
  Scenario: A Manual Application still blocks duplicate submission of its requisition
    Given the Application for requisition "NW-55" is a Manual Application
    When the assistant later finds the same Job Posting for requisition "NW-55"
    Then the new Application is refused as a duplicate requisition

  @duplicate @ac-6.5 @r2
  Scenario: A seventh-reason Blocked Application still blocks a second Application for its requisition
    Given the Application for requisition "NW-55" is a Blocked Application with the reason "Automation couldn't complete the form"
    When the assistant later finds the same Job Posting for requisition "NW-55"
    Then the new Application is refused as a duplicate requisition

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-9.2
  Scenario: No Blocked Applications shows an empty list
    Given no Blocked Application exists
    When the Candidate opens the Blocked Applications list
    Then the Blocked Applications list shows "No Blocked Applications"
