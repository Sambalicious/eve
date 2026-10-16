# Source: prd.r2.md — User story 8; Acceptance criteria 8.1–8.5, 1.2 (provider approval), 6.14
# r2: UI copy from design-spec.r1.md (C-GMAIL-*, C-UNM-3, C-CONFIRM-9, C-EMPTY-5). A CAPTCHA-after-submit
#     Uncertain Submission converts on a later confirmation email like any other.

Feature: Gmail Outcome tracking
  As the Candidate
  I want employer emails in my Gmail tied to the right Application as Outcomes
  So that my history shows confirmations, rejections, interview invitations, and requests for action

  Background:
    Given the Candidate has granted Gmail consent with the scope "gmail.readonly" for "ada.okafor@gmail.com"
    And the global pause is off
    And an Application exists for "Senior Frontend Engineer" at "Acme Payments" with requisition ID "R-1042"

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-8.1
  Scenario: Gmail access is granted through an explicit consent step with the read-only scope
    Given Gmail consent has not been granted
    When the Candidate completes the Gmail consent step in setup
    Then the granted scope is exactly "gmail.readonly"
    And the Gmail card shows "Connected to ada.okafor@gmail.com. Access: gmail.readonly."

  @sad @ac-8.1 @r2
  Scenario: A cancelled or refused Gmail consent leaves Gmail unconnected
    Given Gmail consent has not been granted
    When the Candidate cancels the Gmail consent on Google's screen
    Then no Gmail access is stored
    And the Gmail card shows "Gmail wasn't connected. Google didn't grant access. Try again."

  @happy @ac-8.3
  Scenario Outline: A clearly matched message is recorded as an Outcome
    Given a message from "careers@acmepayments.com" with the subject "<subject>" references <evidence>
    When the assistant processes the message
    Then an Outcome of type "<type>" is recorded on the Application for requisition "R-1042"

    Examples:
      | subject                                         | evidence                                      | type                   |
      | Application received: Senior Frontend Engineer  | requisition ID "R-1042"                       | confirmation           |
      | Update on your application                      | company "Acme Payments" and role "Senior Frontend Engineer" | rejection    |
      | Re: Your application to Acme Payments           | a reply to the known confirmation email       | interview invitation   |
      | Action needed: complete your profile            | requisition ID "R-1042"                       | request for action     |

  @happy @ac-8.4
  Scenario: The Candidate links an Unmatched Message to an Application
    Given an Unmatched Message "Thanks for your interest" from "talent@globex.com" exists
    And an Application exists for requisition "L-77" at "Globex"
    And the Application for requisition "L-77" is "Frontend Lead" at "Globex"
    When the Candidate links the Unmatched Message to the Application for requisition "L-77" as "rejection"
    Then the message is recorded as a "rejection" Outcome on the Application for requisition "L-77"
    And it is removed from the Unmatched Messages list
    And the toast "Linked to Frontend Lead at Globex as rejection." is shown

  @happy @ac-8.4
  Scenario: The Candidate dismisses an Unmatched Message
    Given an Unmatched Message "We received many applications" from "noreply@jobs.example.com" exists
    When the Candidate dismisses the Unmatched Message and confirms the dialog "Dismiss this message?"
    Then it is removed from the Unmatched Messages list
    And no Outcome is recorded from it

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-8.4
  Scenario: A message matching two Applications becomes an Unmatched Message
    Given an Application also exists for "Frontend Tech Lead" at "Acme Payments" with requisition ID "R-2077"
    And a message from "careers@acmepayments.com" says "Thank you for applying to Acme Payments" with no role or requisition ID
    When the assistant processes the message
    Then the message becomes an Unmatched Message
    And no Outcome is recorded on either Application

  @sad @ac-8.4
  Scenario: An application-related message with no clear evidence becomes an Unmatched Message
    Given an application-related message from "hr@unknown-startup.io" says "We'd like to move forward with you"
    And it names no company, role, or requisition ID of any Application
    When the assistant processes the message
    Then the message becomes an Unmatched Message

  @sad @ac-8.2
  Scenario: A non-application message is not stored and never reaches an AI provider
    Given a message from "mum@example.com" with the subject "Sunday lunch" arrives
    When the assistant processes the mailbox
    Then the message is not stored
    And its content is sent to no AI provider

  @sad @ac-8.5
  Scenario Outline: The assistant never acts on mail beyond reading it
    Given an interview invitation for requisition "R-1042" arrives from "careers@acmepayments.com" with an attachment "schedule.pdf"
    When the assistant processes the message
    Then the assistant does not <action>

    Examples:
      | action                       |
      | send any message             |
      | reply to the message         |
      | apply a label to the message |
      | delete the message           |
      | open the attachment          |

  @sad @ac-1.2
  Scenario: Application-related mail is not sent to an AI provider without an approved provider
    Given no AI provider is approved
    And an application-related message for requisition "R-1042" arrives
    When the assistant processes the message
    Then zero outbound AI provider calls are made

  @sad @ac-10.1
  Scenario: Gmail processing stops while the global pause is on
    Given the global pause is on
    And an application-related message for requisition "R-1042" arrives
    When the Gmail processing schedule is due
    Then the message is not processed

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-8.4
  Scenario: An unauthenticated request cannot link an Unmatched Message
    Given an Unmatched Message "Thanks for your interest" exists
    And the request is not authenticated
    When the request attempts to link it to the Application for requisition "R-1042"
    Then the request is refused
    And the message is still an Unmatched Message

  @sad @ac-8.1
  Scenario: Without Gmail consent no mailbox is read
    Given Gmail consent has not been granted
    When the Gmail processing schedule is due
    Then no message is read from "ada.okafor@gmail.com"
    And Home shows "Gmail isn't connected, so employer replies aren't tracked."

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-8.3
  Scenario: Processing the same message twice records one Outcome
    Given a rejection message for requisition "R-1042" has been recorded as an Outcome
    When the assistant processes the same message again
    Then exactly one Outcome from that message exists on the Application for requisition "R-1042"

  @happy @ac-6.14 @ac-8.3 @r2
  Scenario: A confirmation email converts an Uncertain Submission left by a CAPTCHA after the submit click
    Given the Application for requisition "R-1042" is an Uncertain Submission with the badge "CAPTCHA after submit"
    When a confirmation email from "careers@acmepayments.com" for requisition "R-1042" is processed
    Then the Application is a Confirmed Submission
    And the confirmation email is stored as its evidence

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-8.4
  Scenario: No Unmatched Messages shows an empty list
    Given no Unmatched Message exists
    When the Candidate opens the Unmatched Messages list
    Then the Unmatched Messages list shows "No Unmatched Messages"

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @manual @ac-6.14 @ac-8.3
  Scenario: A confirmation email arriving while the Candidate marks the same Uncertain Submission
    Given the Application for requisition "R-1042" is an Uncertain Submission
    When a confirmation email for "R-1042" is processed at the same moment the Candidate marks it "confirmed"
    Then the Application is a Confirmed Submission
    And exactly one success email exists for requisition "R-1042"
