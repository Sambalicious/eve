# Source: prd.r2.md — User story 7; Acceptance criteria 7.1–7.4, 6.15
# r2: AC 7.2 adds the seventh Blocked reason "automation could not complete the form" (design label
#     "Automation couldn't complete the form", E2 variant). Cap-refused postings are queued, not skipped.
#     A CAPTCHA after the submit click is an Uncertain Submission. Email copy from design-spec.r1.md
#     E1–E3 and C-BLOCK-10*.
# r5: prd.r4.md. AC 7.2 now lists nine reasons, including "Declaration" and "Personal data request"
#     (Candidate decision (r4, AC 7.2)); their rows sit in an @r5 Examples block, and the r2 contract-gap
#     note is removed. AC 7.5 to 7.7: every notification is sent through Gmail SMTP from the Candidate's
#     own Gmail account, authenticated with an app password read only from the server environment.
#     The assistant reads no confirmation email in the MVP, so "evidenced twice" uses a page plus an ID.
# Assumptions: the daily summary goes out once per WAT day after that day's discovery and submissions
# finish. Notifications go to the Candidate's personal Gmail address, sent from that same account
# through Gmail SMTP with an app password (r4; replaces "from a separate sending account").

Feature: Email notifications
  As the Candidate
  I want an email for every Confirmed Submission and every Blocked Application, plus a daily summary
  So that I know what was sent and what needs me without opening the dashboard

  Background:
    Given the Candidate's notification address is "ada.okafor@gmail.com"
    And the server environment holds the Gmail SMTP sender "ada.okafor@gmail.com" and its app password
    And the global pause is off

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-7.1
  Scenario: One email per Confirmed Submission with company, role, requisition, and links
    When the Application "Senior Frontend Engineer" at "Acme Payments" with requisition ID "R-1042" becomes a Confirmed Submission
    Then exactly one success email is sent to "ada.okafor@gmail.com" for requisition "R-1042"
    And the email names the company "Acme Payments", the role "Senior Frontend Engineer", and the requisition ID "R-1042"
    And the email links to the exact resume, cover letter, and answers used for that Application

  @happy @ac-7.2
  Scenario Outline: One email per Blocked Application stating the reason
    When the Application for requisition "NW-55" at "Northwind Health" becomes a Blocked Application with the reason "<reason>"
    Then exactly one blocked email is sent to "ada.okafor@gmail.com" for requisition "NW-55"
    And the email subject is "Needs you: Frontend Lead at Northwind Health (<reason>)"
    And the email states "Reason: <reason>"
    And the email links to the Blocked Application in the dashboard

    Examples:
      | reason                                |
      | Missing Approved Answer               |
      | Login                                 |
      | Email verification                    |
      | CAPTCHA                               |
      | Assessment                            |
      | Same-company review                   |
      | Automation couldn't complete the form |

    @r5
    Examples: Reasons added to AC 7.2 in r4
      | reason                |
      | Declaration           |
      | Personal data request |

  @happy @ac-7.2 @r2
  Scenario Outline: The email for the seventh reason names the sub-reason and asks the Candidate to apply manually
    When the Application "Frontend Lead" at "Northwind Health" with requisition ID "NW-55" becomes a Blocked Application with the reason "Automation couldn't complete the form" and the sub-reason "<sub-reason>"
    Then exactly one blocked email is sent to "ada.okafor@gmail.com" for requisition "NW-55"
    And the email preheader is "Nothing was submitted. Please apply to this one yourself."
    And the email contains "<line>"
    And the email contains "The assistant stopped before the submit button, so the employer received nothing."
    And the email contains "What you can do: Apply yourself on the employer site with the prepared documents, then mark it completed manually. The assistant won't try this form again."

    Examples:
      | sub-reason               | line                                                                                     |
      | budget used up           | It used up its time or effort limit for this form before every field was filled.         |
      | redirected off host      | The form sent the browser to apply.thirdparty-forms.example, which isn't the employer's application site. |
      | submit attempt stopped   | Something on the page tried to submit the form early. The assistant stopped it.          |
      | field value didn't match | The "LinkedIn profile" field didn't hold the value the assistant set, so it didn't submit. |

  @happy @ac-7.2 @r2
  Scenario: The seventh-reason email never contains an Approved Answer value
    Given the Approved Answer for "profile links" is "https://linkedin.com/in/ada-okafor"
    When the Application for requisition "NW-55" becomes a Blocked Application with the reason "Automation couldn't complete the form" because the "LinkedIn profile" field did not hold the value the backend set
    Then the blocked email names the field "LinkedIn profile"
    And the blocked email does not contain "https://linkedin.com/in/ada-okafor"

  @happy @ac-7.3
  Scenario: One daily summary lists skipped roles with reasons, failures, and Uncertain Submissions
    Given on WAT day "2026-10-20" these events occurred:
      | event                | posting                               | reason                          |
      | skipped              | Product Designer at Hooli             | uncovered mandatory prerequisite |
      | skipped              | Frontend Engineer at Contoso   | unsupported Application System  |
      | skipped              | Senior Frontend Engineer at Lucky Odds Ltd | violated industry rule      |
      | failure              | Frontend Lead at Initech              | document validation blocked     |
      | Uncertain Submission | Fullstack Engineer at Umbrella        |                                 |
    When that day's discovery and submissions finish
    Then exactly one daily summary for "2026-10-20" is sent to "ada.okafor@gmail.com"
    And it lists each skipped role with its reason
    And it lists the failure "Frontend Lead at Initech"
    And it lists the Uncertain Submission "Fullstack Engineer at Umbrella"

  @happy @ac-7.3 @r2
  Scenario: The daily summary describes an Uncertain Submission caused by a CAPTCHA after the submit click
    Given on WAT day "2026-10-20" the Application "Fullstack Engineer" at "Umbrella" became an Uncertain Submission at 10:15 WAT because a CAPTCHA appeared after the submit click
    When that day's discovery and submissions finish
    Then the daily summary for "2026-10-20" lists "Fullstack Engineer at Umbrella, submitted 10:15 WAT. A CAPTCHA appeared after the submit click, so receipt can't be confirmed; it won't be retried."

  # r-AA: a dropped override uses C-AA-35 instead (prd-apply-anyway.md AA-4.6); this scenario is the no-override case
  @happy @ac-7.3 @r2
  Scenario: The daily summary lists a queued posting that closed as skipped with the reason "posting closed"
    Given on WAT day "2026-10-21" the queued posting "Fullstack Engineer at Initech" was dropped because it closed
    And its Application had no Candidate override
    When that day's discovery and submissions finish
    Then the daily summary for "2026-10-21" lists "Fullstack Engineer at Initech: posting closed" under "Skipped"

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-7.1 @ac-6.13
  Scenario: No success email is sent for an Uncertain Submission
    When the Application for requisition "R-3003" becomes an Uncertain Submission
    Then no success email is sent for requisition "R-3003"

  @sad @ac-7.2 @ac-6.14 @r2
  Scenario: A CAPTCHA after the submit click sends no blocked email
    When the Application for requisition "R-3004" becomes an Uncertain Submission because a CAPTCHA appeared after the submit click
    Then no blocked email is sent for requisition "R-3004"
    And no success email is sent for requisition "R-3004"

  @sad @ac-7.3 @ac-6.1 @r2
  Scenario: A posting queued by the full cap is not listed as skipped in the daily summary
    Given on WAT day "2026-10-20" the cap of 5 was reached
    And the eligible posting "Frontend Engineer at Contoso" was queued for "2026-10-21"
    When that day's discovery and submissions finish
    Then the daily summary for "2026-10-20" does not list "Frontend Engineer at Contoso" under "Skipped"

  @sad @ac-7.3 @ac-10.2 @r2
  Scenario: The daily summary states the cost pause and when it ends
    Given paid automation is paused for the monthly cost ceiling on WAT day "2026-10-20"
    When that day's discovery and submissions finish
    Then the daily summary for "2026-10-20" contains "Paid automation is paused for the monthly cost ceiling. It resumes on 1 Nov 2026, or sooner if you raise this month's ceiling."

  @sad @ac-6.15 @r5
  Scenario: A failed success email does not resubmit the Application
    Given sending through Gmail SMTP is forced to fail
    When the Application for requisition "R-1042" becomes a Confirmed Submission
    Then the form for requisition "R-1042" has been submitted exactly once
    And the Application is still a Confirmed Submission

  @sad @ac-7.7 @ac-6.17 @r5
  Scenario Outline: An SMTP failure never resubmits or changes the Application
    Given Gmail SMTP <failure>
    And the Application for requisition "NW-55" at "Northwind Health" is a Blocked Application with the reason "Login"
    When the blocked email for requisition "NW-55" is attempted
    Then the failure is logged without the app password
    And the Application for requisition "NW-55" is still a Blocked Application with the reason "Login"
    And no submission attempt starts for requisition "NW-55"

    Examples:
      | failure                                       |
      | refuses the sign-in with the app password     |
      | accepts the sign-in and then refuses the send |
      | times out before the send completes           |

  @sad @ac-7.5 @r5
  Scenario: Notifications go only through the Candidate's own Gmail account
    When the Application for requisition "R-1042" becomes a Confirmed Submission
    Then the success email is sent through Gmail SMTP signed in as "ada.okafor@gmail.com"
    And its sender is "ada.okafor@gmail.com"
    And no other email service is contacted

  @permission @ac-7.6 @ac-9.1 @r5
  Scenario Outline: The app password never appears outside the server environment
    Given the app password in the server environment is "abcd efgh ijkl mnop"
    When <activity>
    Then "abcd efgh ijkl mnop" does not appear in <place>

    Examples:
      | activity                                                      | place                              |
      | a day of notifications is sent, including one failed send     | the api and worker logs            |
      | the Candidate opens every dashboard page                      | any dashboard page or API response |
      | the dashboard bundle is built                                 | the built dashboard bundle         |
      | the database is inspected after a day of notifications        | any database table                 |

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-7.4
  Scenario Outline: Email links require dashboard authentication
    Given a success email for requisition "R-1042" contains a link to the <target>
    And the request is not authenticated
    When the request opens the link
    Then the dashboard requires authentication
    And no document or answer content is returned

    Examples:
      | target       |
      | resume       |
      | cover letter |
      | answers used |

  @permission @ac-7.4
  Scenario: An authenticated Candidate opening an email link sees the exact document used
    Given a success email for requisition "R-1042" contains a link to the resume
    And the Candidate is signed in to the dashboard with their Google account
    When the Candidate opens the link
    Then the resume submitted for requisition "R-1042" is shown

  @permission @ac-7.4 @ac-9.1 @r2
  Scenario: An email link opened without a session lands on its target after Google sign-in
    Given a success email for requisition "R-1042" contains a link to the resume
    And the Candidate has no dashboard session
    When the Candidate opens the link and signs in with their Google account
    Then the resume submitted for requisition "R-1042" is shown

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-7.1 @r5
  Scenario: A Confirmed Submission evidenced twice triggers one success email
    Given the Application for requisition "R-1042" became a Confirmed Submission from its confirmation page
    When the application ID "GH-889201" for requisition "R-1042" is also recorded as evidence
    Then exactly one success email exists for requisition "R-1042"

  @duplicate @ac-7.3
  Scenario: Only one daily summary is sent per WAT day
    Given the daily summary for "2026-10-20" has been sent
    When the summary job runs again on "2026-10-20"
    Then exactly one daily summary for "2026-10-20" has been sent

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-7.3
  Scenario: A day with nothing skipped, failed, or uncertain still gets one summary
    Given on WAT day "2026-10-20" no role was skipped, nothing failed, and no Uncertain Submission exists
    When that day's discovery and submissions finish
    Then exactly one daily summary for "2026-10-20" is sent to "ada.okafor@gmail.com"
    And it contains "Nothing was skipped.", "Nothing failed.", and "No Uncertain Submissions."
