# Source: prd.r2.md — User story 8; Acceptance criteria 8.1–8.5, 1.2 (provider approval), 6.14
# r2: UI copy from design-spec.r1.md (C-GMAIL-*, C-UNM-3, C-CONFIRM-9, C-EMPTY-5). A CAPTCHA-after-submit
#     Uncertain Submission converts on a later confirmation email like any other.
# r5: prd.r4.md Candidate decision (r4, 2026-10-18) "Gmail Outcome tracking is deferred to after the MVP.
#     There is no gmail.readonly at launch and no Unmatched Messages. The Candidate records Outcomes by
#     hand on the dashboard." Every Gmail-reading scenario is tagged @post-mvp and stays as the backlog
#     spec (r3 AC 8, now "Gmail Outcome tracking" in the Future backlog). Gmail consent moved from the
#     Background into each @post-mvp scenario, so the MVP scenarios run without it. MVP scenarios cover
#     r4 AC 8.1-8.3: manual Outcomes (recording also lives in dashboard.feature), editing keeps the
#     excerpt (OQ-D15), and no Gmail permission or automatic Outcome. @post-mvp scenarios keep their r3
#     AC tags; new @r5 tags use prd.r4.md numbering.

Feature: Outcome tracking
  As the Candidate
  I want to record each employer response by hand as an Outcome on the right Application, and correct it later
  So that my history shows confirmations, rejections, interview invitations, and requests for action

  Background:
    Given the global pause is off
    And an Application exists for "Senior Frontend Engineer" at "Acme Payments" with requisition ID "R-1042"

  # ── Manual Outcomes (MVP, r5) ───────────────────────────────

  @happy @ac-8.1 @ac-9.3 @r5
  Scenario: The Candidate records an Outcome by hand without any Gmail connection
    Given the Candidate is signed in to the dashboard with their Google account
    And no Gmail permission has been requested or granted
    When the Candidate records the Outcome "interview invitation" on the Application for requisition "R-1042"
    Then the Application for requisition "R-1042" shows the Outcome "interview invitation"
    And the Outcome is recorded as entered by the Candidate

  @happy @ac-8.2 @r5
  Scenario: Editing an Outcome's type keeps its stored excerpt
    Given the Candidate is signed in to the dashboard with their Google account
    And the Application for requisition "R-1042" has the Outcome "confirmation" with the stored excerpt "Thanks for applying to Acme Payments. We received your application for Senior Frontend Engineer."
    When the Candidate edits that Outcome's type to "rejection"
    Then the Application for requisition "R-1042" shows the Outcome "rejection"
    And the Outcome's stored excerpt is still "Thanks for applying to Acme Payments. We received your application for Senior Frontend Engineer."

  @happy @ac-8.2 @r5
  Scenario: Editing a manual Outcome's type replaces the type and keeps one Outcome
    Given the Candidate is signed in to the dashboard with their Google account
    And the Application for requisition "R-1042" has the manual Outcome "request for action"
    When the Candidate edits that Outcome's type to "interview invitation"
    Then the Application for requisition "R-1042" has exactly one Outcome
    And that Outcome's type is "interview invitation"

  @sad @ac-8.3 @ac-1.11 @r5
  Scenario: The MVP requests no Gmail permission and records no Outcome on its own
    Given the Candidate has completed setup
    And an employer has emailed "ada.okafor@gmail.com" about requisition "R-1042"
    When a full day of scheduled jobs has run
    Then no Gmail permission has been requested
    And no mailbox has been read
    And no Outcome is recorded on the Application for requisition "R-1042"

  @permission @ac-8.2 @r5
  Scenario: An unauthenticated request cannot edit an Outcome
    Given the Application for requisition "R-1042" has the manual Outcome "confirmation"
    And the request is not authenticated
    When the request attempts to change that Outcome's type to "rejection"
    Then the request is refused
    And the Outcome's type is still "confirmation"

  # ── Gmail Outcome tracking (post-MVP) ───────────────────────

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-8.1 @post-mvp
  Scenario: Gmail access is granted through an explicit consent step with the read-only scope
    Given Gmail consent has not been granted
    When the Candidate completes the Gmail consent step in setup
    Then the granted scope is exactly "gmail.readonly"
    And the Gmail card shows "Connected to ada.okafor@gmail.com. Access: gmail.readonly."

  @sad @ac-8.1 @r2 @post-mvp
  Scenario: A cancelled or refused Gmail consent leaves Gmail unconnected
    Given Gmail consent has not been granted
    When the Candidate cancels the Gmail consent on Google's screen
    Then no Gmail access is stored
    And the Gmail card shows "Gmail wasn't connected. Google didn't grant access. Try again."

  @happy @ac-8.3 @post-mvp
  Scenario Outline: A clearly matched message is recorded as an Outcome
    Given the Candidate has granted Gmail consent with the scope "gmail.readonly" for "ada.okafor@gmail.com"
    And a message from "careers@acmepayments.com" with the subject "<subject>" references <evidence>
    When the assistant processes the message
    Then an Outcome of type "<type>" is recorded on the Application for requisition "R-1042"

    Examples:
      | subject                                         | evidence                                      | type                   |
      | Application received: Senior Frontend Engineer  | requisition ID "R-1042"                       | confirmation           |
      | Update on your application                      | company "Acme Payments" and role "Senior Frontend Engineer" | rejection    |
      | Re: Your application to Acme Payments           | a reply to the known confirmation email       | interview invitation   |
      | Action needed: complete your profile            | requisition ID "R-1042"                       | request for action     |

  @happy @ac-8.4 @post-mvp
  Scenario: The Candidate links an Unmatched Message to an Application
    Given the Candidate has granted Gmail consent with the scope "gmail.readonly" for "ada.okafor@gmail.com"
    And an Unmatched Message "Thanks for your interest" from "talent@globex.com" exists
    And an Application exists for requisition "L-77" at "Globex"
    And the Application for requisition "L-77" is "Frontend Lead" at "Globex"
    When the Candidate links the Unmatched Message to the Application for requisition "L-77" as "rejection"
    Then the message is recorded as a "rejection" Outcome on the Application for requisition "L-77"
    And it is removed from the Unmatched Messages list
    And the toast "Linked to Frontend Lead at Globex as rejection." is shown

  @happy @ac-8.4 @post-mvp
  Scenario: The Candidate dismisses an Unmatched Message
    Given the Candidate has granted Gmail consent with the scope "gmail.readonly" for "ada.okafor@gmail.com"
    And an Unmatched Message "We received many applications" from "noreply@jobs.example.com" exists
    When the Candidate dismisses the Unmatched Message and confirms the dialog "Dismiss this message?"
    Then it is removed from the Unmatched Messages list
    And no Outcome is recorded from it

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-8.4 @post-mvp
  Scenario: A message matching two Applications becomes an Unmatched Message
    Given the Candidate has granted Gmail consent with the scope "gmail.readonly" for "ada.okafor@gmail.com"
    And an Application also exists for "Frontend Tech Lead" at "Acme Payments" with requisition ID "R-2077"
    And a message from "careers@acmepayments.com" says "Thank you for applying to Acme Payments" with no role or requisition ID
    When the assistant processes the message
    Then the message becomes an Unmatched Message
    And no Outcome is recorded on either Application

  @sad @ac-8.4 @post-mvp
  Scenario: An application-related message with no clear evidence becomes an Unmatched Message
    Given the Candidate has granted Gmail consent with the scope "gmail.readonly" for "ada.okafor@gmail.com"
    And an application-related message from "hr@unknown-startup.io" says "We'd like to move forward with you"
    And it names no company, role, or requisition ID of any Application
    When the assistant processes the message
    Then the message becomes an Unmatched Message

  @sad @ac-8.2 @post-mvp
  Scenario: A non-application message is not stored and never reaches an AI provider
    Given the Candidate has granted Gmail consent with the scope "gmail.readonly" for "ada.okafor@gmail.com"
    And a message from "mum@example.com" with the subject "Sunday lunch" arrives
    When the assistant processes the mailbox
    Then the message is not stored
    And its content is sent to no AI provider

  @sad @ac-8.5 @post-mvp
  Scenario Outline: The assistant never acts on mail beyond reading it
    Given the Candidate has granted Gmail consent with the scope "gmail.readonly" for "ada.okafor@gmail.com"
    And an interview invitation for requisition "R-1042" arrives from "careers@acmepayments.com" with an attachment "schedule.pdf"
    When the assistant processes the message
    Then the assistant does not <action>

    Examples:
      | action                       |
      | send any message             |
      | reply to the message         |
      | apply a label to the message |
      | delete the message           |
      | open the attachment          |

  @sad @ac-1.2 @post-mvp
  Scenario: Application-related mail is not sent to an AI provider without an approved provider
    Given the Candidate has granted Gmail consent with the scope "gmail.readonly" for "ada.okafor@gmail.com"
    And no AI provider is approved
    And an application-related message for requisition "R-1042" arrives
    When the assistant processes the message
    Then zero outbound AI provider calls are made

  @sad @ac-10.1 @post-mvp
  Scenario: Gmail processing stops while the global pause is on
    Given the Candidate has granted Gmail consent with the scope "gmail.readonly" for "ada.okafor@gmail.com"
    And the global pause is on
    And an application-related message for requisition "R-1042" arrives
    When the Gmail processing schedule is due
    Then the message is not processed

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-8.4 @post-mvp
  Scenario: An unauthenticated request cannot link an Unmatched Message
    Given the Candidate has granted Gmail consent with the scope "gmail.readonly" for "ada.okafor@gmail.com"
    And an Unmatched Message "Thanks for your interest" exists
    And the request is not authenticated
    When the request attempts to link it to the Application for requisition "R-1042"
    Then the request is refused
    And the message is still an Unmatched Message

  @sad @ac-8.1 @post-mvp
  Scenario: Without Gmail consent no mailbox is read
    Given Gmail consent has not been granted
    When the Gmail processing schedule is due
    Then no message is read from "ada.okafor@gmail.com"
    And Home shows "Gmail isn't connected, so employer replies aren't tracked."

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-8.3 @post-mvp
  Scenario: Processing the same message twice records one Outcome
    Given the Candidate has granted Gmail consent with the scope "gmail.readonly" for "ada.okafor@gmail.com"
    And a rejection message for requisition "R-1042" has been recorded as an Outcome
    When the assistant processes the same message again
    Then exactly one Outcome from that message exists on the Application for requisition "R-1042"

  @happy @ac-6.14 @ac-8.3 @r2 @post-mvp
  Scenario: A confirmation email converts an Uncertain Submission left by a CAPTCHA after the submit click
    Given the Candidate has granted Gmail consent with the scope "gmail.readonly" for "ada.okafor@gmail.com"
    And the Application for requisition "R-1042" is an Uncertain Submission with the badge "CAPTCHA after submit"
    When a confirmation email from "careers@acmepayments.com" for requisition "R-1042" is processed
    Then the Application is a Confirmed Submission
    And the confirmation email is stored as its evidence

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-8.4 @post-mvp
  Scenario: No Unmatched Messages shows an empty list
    Given the Candidate has granted Gmail consent with the scope "gmail.readonly" for "ada.okafor@gmail.com"
    And no Unmatched Message exists
    When the Candidate opens the Unmatched Messages list
    Then the Unmatched Messages list shows "No Unmatched Messages"

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @manual @ac-6.14 @ac-8.3 @post-mvp
  Scenario: A confirmation email arriving while the Candidate marks the same Uncertain Submission
    Given the Candidate has granted Gmail consent with the scope "gmail.readonly" for "ada.okafor@gmail.com"
    And the Application for requisition "R-1042" is an Uncertain Submission
    When a confirmation email for "R-1042" is processed at the same moment the Candidate marks it "confirmed"
    Then the Application is a Confirmed Submission
    And exactly one success email exists for requisition "R-1042"
