# Source: EPIC-0002 prd.md — User stories 8 and 9; Acceptance criteria 11.1–11.7 (with 2.5, 6.6, 9.2, 9.3, 10.4)
# AC IDs are <section>.<position> in the PRD's acceptance criteria (11.4 = fourth bullet of section 11).
# Personas:
#   Operator: Ada Okafor, Google sub "google-sub-ada-0001", verified email "ada.okafor@gmail.com".
#   Invitee:  Kofi Mensah, Google sub "google-sub-kofi-0101", verified email "kofi.mensah@gmail.com",
#             time zone Africa/Nairobi.
#   Invitee:  Wanjiru Kamau, Google sub "google-sub-wanjiru-0202", verified email "wanjiru.kamau@gmail.com".
# Notification emails are EPIC-0001 slice 6; Confirmed Submissions and Blocked Applications come from
# slice 5; cost pause emails come from slice 7. Scenarios that need them carry @depends-on-epic-0001-slice-N.
# Scenarios assert the PRD's example phrases ("1 Confirmed Submission", "1 Blocked Application: missing
# Approved Answer") and the presence of the Operator's-Gmail statement, not full templates (GAP-N1).
# r1: prd.r1.md AC 11 (N1, N4) and architecture.r1.md email admission. Four priority bands:
#   band 1 account and safety (deletion confirmation, cost-pause and global-pause notices, consent or
#          AI-terms lapse, Operator 300/day alert); band 2 Blocked Application; band 3 Confirmed
#          Submission; band 4 daily summary.
#   Rolling 24 hours count across all Candidates: < 360 all bands; 360–389 bands 1–2; 390–399 band 1;
#   >= 400 none. A held email is dropped, never queued for later. Sends are at least 2 s apart.
#   The notification address is the verified email captured at first sign-in (N4).
#   Revocation and deletion discard that Candidate's unsent emails.
#   D1 build order: EPIC-0001 slices run 7, 5, 6 after EPIC-0002 groundwork; tags are unchanged.

Feature: Notification emails per Candidate
  As a Candidate
  I want my notifications sent only to my own verified Google email, with invitee emails that name no company or role
  So that I learn what Eve did for me without the Operator's Sent folder revealing where I applied

  Background:
    Given the multi-Candidate migration has run and Ada is the Operator
    And Kofi and Wanjiru are active Candidates who have completed onboarding
    And the server environment holds the Gmail SMTP sender "ada.okafor@gmail.com" and its app password
    And the global pause is off

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-11.1 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario: An invitee's notification is sent through the Operator's Gmail SMTP
    When Kofi's Application for requisition "BE-771" becomes a Confirmed Submission
    Then the success email is sent through Gmail SMTP signed in as "ada.okafor@gmail.com" with the app password from the server environment
    And its sender is "ada.okafor@gmail.com"
    And no other email service is contacted

  @happy @ac-11.2 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario: An invitee's notification goes only to their bound Google account's verified email
    When Kofi's Application for requisition "BE-771" becomes a Confirmed Submission
    Then exactly one success email is sent
    And its only recipient is "kofi.mensah@gmail.com"
    And no copy is addressed to "ada.okafor@gmail.com" or "wanjiru.kamau@gmail.com"

  @happy @ac-11.3 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario: The Operator's own success email keeps EPIC-0001 content
    When Ada's Application "Senior Frontend Engineer" at "Acme Payments" with requisition ID "R-1042" becomes a Confirmed Submission
    Then exactly one success email is sent to "ada.okafor@gmail.com"
    And the email names the company "Acme Payments", the role "Senior Frontend Engineer", and the requisition ID "R-1042"
    And the email links to the exact resume, cover letter, and answers used for that Application

  @happy @ac-11.3 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario: The Operator's own blocked email keeps EPIC-0001 content
    When Ada's Application "Frontend Lead" at "Northwind Health" with requisition ID "NW-55" becomes a Blocked Application with the reason "Login"
    Then exactly one blocked email is sent to "ada.okafor@gmail.com"
    And the email subject is "Needs you: Frontend Lead at Northwind Health (Login)"

  @happy @ac-11.4 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario: An invitee's success email states what happened without naming the posting
    When Kofi's Application "Senior Backend Engineer" at "Savanna Logistics" with requisition ID "BE-771" becomes a Confirmed Submission
    Then exactly one success email is sent to "kofi.mensah@gmail.com"
    And the email states "1 Confirmed Submission"
    And the email links to the Application's page in the authenticated dashboard

  @happy @ac-11.4 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario Outline: An invitee's blocked email states the reason without naming the posting
    When Kofi's Application for requisition "BE-802" at "Savanna Logistics" becomes a Blocked Application with the reason "<reason>"
    Then exactly one blocked email is sent to "kofi.mensah@gmail.com"
    And the email states "1 Blocked Application: <reason in email>"
    And the email links to the Blocked Application's page in the authenticated dashboard

    Examples:
      | reason                                | reason in email                        |
      | Missing Approved Answer               | missing Approved Answer                |
      | Login                                 | login                                  |
      | Email verification                    | email verification                     |
      | CAPTCHA                               | CAPTCHA                                |
      | Assessment                            | assessment                             |
      | Same-company review                   | same-company review                    |
      | Declaration                           | declaration                            |
      | Personal data request                 | personal data request                  |
      | Automation couldn't complete the form | automation could not complete the form |

  @happy @ac-11.4 @ac-10.4 @depends-on-epic-0001-slice-6
  Scenario: An invitee's daily summary gives counts by reason only
    Given on Africa/Nairobi day "2026-11-03" Kofi's evaluation and submissions produced:
      | event                | posting                                  | reason                           |
      | skipped              | Backend Engineer at Contoso              | uncovered mandatory prerequisite |
      | skipped              | Platform Engineer at Contoso             | uncovered mandatory prerequisite |
      | skipped              | Senior Backend Engineer at Lucky Odds    | violated industry rule           |
      | failure              | Backend Lead at Initech                  | document validation blocked      |
      | Uncertain Submission | Backend Engineer at Umbrella             |                                  |
    When Kofi's evaluation and submissions for "2026-11-03" finish
    Then exactly one daily summary for "2026-11-03" is sent to "kofi.mensah@gmail.com"
    And it states 2 skipped for "uncovered mandatory prerequisite" and 1 skipped for "violated industry rule"
    And it states 1 failure for "document validation blocked" and 1 Uncertain Submission
    And it links to the authenticated dashboard page for that day

  @happy @ac-11.5 @depends-on-epic-0001-slice-6
  Scenario Outline: Every email to an invitee states it was sent through the Operator's Gmail account
    When Kofi is sent a "<email kind>"
    Then the email states that it was sent through the Operator's Gmail account

    Examples:
      | email kind                         |
      | success email                      |
      | blocked email                      |
      | daily summary                      |
      | Candidate cost pause email         |
      | global cost pause email            |
      | account deletion confirmation      |

  @happy @ac-11.6 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario: An invitee signed in as themselves opens their email link and sees the Application
    Given Kofi received a success email for requisition "BE-771"
    And Kofi is signed in to the dashboard with Google sub "google-sub-kofi-0101"
    When Kofi opens the link in that email
    Then Kofi's Application for requisition "BE-771" is shown

  @happy @ac-11.6 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario: An invitee without a session lands on the email link's target after Google sign-in
    Given Kofi received a success email for requisition "BE-771"
    And Kofi has no dashboard session
    When Kofi opens the link and signs in with Google sub "google-sub-kofi-0101"
    Then Kofi's Application for requisition "BE-771" is shown

  @happy @ac-11.7 @depends-on-epic-0001-slice-6
  Scenario: Under normal volume every notification is sent
    Given 52 notification emails across all Candidates were sent in the last 24 hours
    When Wanjiru's daily summary for "2026-11-03" is due
    Then the daily summary is sent to "wanjiru.kamau@gmail.com"

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-11.7 @depends-on-epic-0001-slice-6 @r1
  Scenario: A held email is dropped and recorded with band, Candidate ID and time only
    Given 365 notification emails were sent in the rolling 24 hours ending now
    When Kofi's Application for requisition "BE-771" becomes a Confirmed Submission at "2026-11-03T10:00:00Z"
    Then no success email is sent for requisition "BE-771"
    And a dropped record exists with band 3, Kofi's Candidate ID and time "2026-11-03T10:00:00Z"
    And the dropped record contains no company name, role title, requisition ID or email content

  @sad @ac-11.7 @depends-on-epic-0001-slice-6 @r1
  Scenario: The next sent daily summary opens with the dropped count by kind
    Given since Kofi's last daily summary 1 Confirmed Submission email and 2 daily summary emails of his were dropped
    When Kofi's next daily summary is sent
    Then it opens with "3 emails were not sent because the server's daily email limit was reached"
    And it lists "Confirmed Submission: 1" and "daily summary: 2"

  @sad @ac-11.7 @depends-on-epic-0001-slice-6 @r1
  Scenario: The dashboard shows the dropped-email notice until the Candidate dismisses it
    Given 3 of Kofi's emails were dropped since his last daily summary
    And Kofi is signed in to the dashboard
    When Kofi opens Home
    Then Home shows "3 emails were not sent because the server's daily email limit was reached"
    And after Kofi dismisses the notice it is no longer shown

  @sad @ac-11.7 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6 @r1
  Scenario Outline: A dropped email's event stays visible on the dashboard unchanged
    Given 395 notification emails were sent in the rolling 24 hours ending now
    And the "<email kind>" for Kofi's Application for requisition "BE-771" was dropped
    When Kofi opens that Application in the dashboard
    Then it shows "<state>"

    Examples:
      | email kind    | state                                                |
      | blocked email | Blocked Application with the reason "Login"          |
      | success email | Confirmed Submission                                 |

  @sad @ac-11.7 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario: A dropped email never resubmits or changes the Application
    Given 400 notification emails were sent in the rolling 24 hours ending now
    When Kofi's Application for requisition "BE-771" becomes a Confirmed Submission
    Then the form for requisition "BE-771" has been submitted exactly once
    And the Application is still a Confirmed Submission

  @sad @ac-11.7 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario Outline: An SMTP failure for an invitee never resubmits or changes the Application
    Given Gmail SMTP <failure>
    And Kofi's Application for requisition "BE-802" is a Blocked Application with the reason "Login"
    When the blocked email for requisition "BE-802" is attempted
    Then the failure is logged with Kofi's Candidate ID and without the app password
    And Kofi's Application for requisition "BE-802" is still a Blocked Application with the reason "Login"
    And no submission attempt starts for requisition "BE-802"

    Examples:
      | failure                                       |
      | refuses the sign-in with the app password     |
      | accepts the sign-in and then refuses the send |
      | times out before the send completes           |

  @sad @ac-11.4 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario Outline: An invitee email never contains posting, career or answer content
    Given Kofi's Application "Senior Backend Engineer" at "Savanna Logistics" with requisition ID "BE-771" used the Approved Answer "https://github.com/kofi-mensah" and a cover letter beginning "I led the migration of Savanna-scale freight APIs"
    And Kofi's Career Profile contains the fact "Built a payments ledger in Go serving 2 million transactions a day"
    When Kofi is sent a "<email kind>" about requisition "BE-771"
    Then the email subject, preheader, body and link text contain none of:
      | Savanna Logistics                                                   |
      | Senior Backend Engineer                                             |
      | BE-771                                                              |
      | https://github.com/kofi-mensah                                      |
      | I led the migration of Savanna-scale freight APIs                   |
      | Built a payments ledger in Go serving 2 million transactions a day  |

    Examples:
      | email kind    |
      | success email |
      | blocked email |
      | daily summary |

  @sad @ac-11.4 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario: An invitee email link path reveals no company, role or requisition
    When Kofi's Application "Senior Backend Engineer" at "Savanna Logistics" with requisition ID "BE-771" becomes a Confirmed Submission
    Then the link in the success email identifies the Application by an opaque ID only
    And the link URL contains none of "savanna", "backend-engineer" or "BE-771"

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-11.2
  Scenario: A Candidate cannot set a different notification address
    Given Kofi is signed in to the dashboard
    When Kofi opens the notification settings
    Then the notification address is shown as "kofi.mensah@gmail.com"
    And the notification address is read-only

  @validation @ac-11.2
  Scenario: A request to change a Candidate's notification address is refused
    Given Kofi is signed in to the dashboard
    When a request from Kofi's session asks to set his notification address to "kofi.work@example.com"
    Then the request is refused
    And Kofi's notifications still go to "kofi.mensah@gmail.com"

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-11.7 @depends-on-epic-0001-slice-6 @r1
  Scenario Outline: Admission by priority band at each threshold of the rolling 24 hours count
    Given <count> notification emails were sent in the rolling 24 hours ending now
    When a band <band> email for Kofi is due
    Then the email is "<result>"

    Examples:
      | count | band | result  |
      | 359   | 4    | sent    |
      | 359   | 3    | sent    |
      | 360   | 4    | dropped |
      | 360   | 3    | dropped |
      | 360   | 2    | sent    |
      | 360   | 1    | sent    |
      | 389   | 2    | sent    |
      | 390   | 2    | dropped |
      | 390   | 1    | sent    |
      | 399   | 1    | sent    |
      | 400   | 1    | dropped |

  @boundary @ac-11.7 @depends-on-epic-0001-slice-6 @r1
  Scenario Outline: Each email kind maps to its priority band
    When a "<email kind>" is classified for admission
    Then its band is <band>

    Examples:
      | email kind                       | band |
      | account deletion confirmation    | 1    |
      | Candidate cost pause email       | 1    |
      | global cost pause email          | 1    |
      | global pause notice              | 1    |
      | consent lapse notice             | 1    |
      | AI terms lapse notice            | 1    |
      | Operator 300 per day alert       | 1    |
      | blocked email                    | 2    |
      | success email                    | 3    |
      | daily summary                    | 4    |

  @boundary @ac-11.7 @depends-on-epic-0001-slice-6 @r1
  Scenario: Sending resumes by band as the oldest sends leave the rolling 24 hours window
    Given 400 notification emails were sent between "2026-11-02T08:00:00Z" and "2026-11-02T20:00:00Z"
    And 41 of them were sent at "2026-11-02T08:00:00Z"
    When Kofi's Application for requisition "BE-771" becomes a Confirmed Submission at "2026-11-03T08:00:01Z"
    Then the rolling 24 hours count is 359
    And the success email for requisition "BE-771" is sent

  @boundary @ac-11.7 @depends-on-epic-0001-slice-6 @r1
  Scenario: The limit counts emails from every Candidate including the Operator
    Given in the rolling 24 hours ending now Ada was sent 200 emails, Kofi 150 and Wanjiru 50
    When Ada's Application for requisition "R-1042" becomes a Confirmed Submission
    Then no success email is sent for requisition "R-1042"
    And a dropped record exists with band 3 and Ada's Candidate ID

  @boundary @ac-11.7 @depends-on-epic-0001-slice-6 @r1
  Scenario: Consecutive sends are spaced at least 2 seconds apart
    Given 5 notification emails for different Candidates are due at "2026-11-03T09:00:00Z"
    When the emails are sent
    Then every send starts at least 2 seconds after the previous send

  @boundary @ac-11.7 @depends-on-epic-0001-slice-6 @r1
  Scenario Outline: The Operator gets one alert email per UTC day once the count passes 300
    Given <count> notification emails were sent in the rolling 24 hours ending now on UTC day "2026-11-03"
    And <prior> Operator 300 per day alerts were sent on UTC day "2026-11-03"
    When one more notification email is sent
    Then <alerts> Operator 300 per day alert is sent to "ada.okafor@gmail.com"

    Examples:
      | count | prior | alerts |
      | 299   | 0     | no     |
      | 300   | 0     | one    |
      | 340   | 1     | no     |

  @boundary @ac-11.7 @r1
  Scenario: The Operator console shows the rolling count and dropped counts by band without content
    Given 372 notification emails were sent in the rolling 24 hours ending now
    And 4 band 4 and 2 band 3 emails were dropped in that window
    When Ada opens the Operator console
    Then it shows a rolling 24 hours count of 372
    And it shows dropped counts "band 3: 2" and "band 4: 4"
    And it shows no recipient, subject or body of any email

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-11.6 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario: Email links carry no token
    When Kofi's Application for requisition "BE-771" becomes a Confirmed Submission
    Then the link in the success email contains no session, sign-in or access token
    And the link opens nothing until the request is signed in as Kofi

  @permission @ac-11.6 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario: An unauthenticated request to an invitee's email link requires sign-in
    Given Kofi received a success email for requisition "BE-771"
    And the request is not authenticated
    When the request opens the link
    Then the dashboard requires authentication
    And no Application content is returned

  @permission @ac-11.6 @ac-6.2 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario Outline: Opening another Candidate's email link while signed in returns 404
    Given <owner> received a success email linking to their Application
    And <viewer> is signed in to the dashboard
    When <viewer> opens <owner>'s link
    Then the response is "404"
    And the response reveals nothing about whether the Application exists

    Examples:
      | owner   | viewer  |
      | Kofi    | Wanjiru |
      | Wanjiru | Kofi    |
      | Kofi    | Ada     |
      | Ada     | Kofi    |

  @permission @ac-11.6 @ac-2.8 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario: A revoked Candidate's email link no longer opens
    Given Kofi received a success email for requisition "BE-771"
    And Ada has revoked Kofi's access
    When Kofi opens the link and signs in with Google sub "google-sub-kofi-0101"
    Then the sign-in is refused
    And no Application content is returned

  @permission @ac-11.2 @ac-2.5 @depends-on-epic-0001-slice-6
  Scenario: A different Google account with the invitee's email address receives no access through an email link
    Given Kofi received a success email for requisition "BE-771"
    When a Google account with sub "google-sub-impostor-9999" and verified email "kofi.mensah@gmail.com" opens the link and signs in
    Then the sign-in is refused
    And no Application content is returned

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-11.4 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6
  Scenario: A Confirmed Submission evidenced twice sends one invitee email
    Given Kofi's Application for requisition "BE-771" became a Confirmed Submission from its confirmation page
    When the application ID "GH-7731" for requisition "BE-771" is also recorded as evidence
    Then exactly one success email exists for requisition "BE-771"

  @duplicate @ac-10.4 @depends-on-epic-0001-slice-6
  Scenario: Only one daily summary is sent per calendar day in the Candidate's time zone
    Given Kofi's daily summary for Africa/Nairobi day "2026-11-03" has been sent
    When the summary job runs again for Kofi on "2026-11-03"
    Then exactly one daily summary for "2026-11-03" has been sent to "kofi.mensah@gmail.com"

  @duplicate @ac-11.7 @depends-on-epic-0001-slice-6
  Scenario: A dropped email is not sent later when capacity returns
    Given Kofi's success email for requisition "BE-771" was dropped by the send limit
    When the rolling 24 hours window frees capacity
    Then no success email for requisition "BE-771" is sent

  @duplicate @ac-2.8 @ac-11.7 @depends-on-epic-0001-slice-6 @r1
  Scenario: Queued unsent emails for a revoked Candidate are discarded
    Given 2 of Kofi's notification emails are queued and unsent
    When Ada revokes Kofi's access
    Then both of Kofi's queued emails are marked discarded
    And no email is sent to "kofi.mensah@gmail.com" for events before the revocation

  @happy @ac-2.8 @ac-2.5 @depends-on-epic-0001-slice-5 @depends-on-epic-0001-slice-6 @r1
  Scenario: Emails for events after a restored Candidate's restoration are sent normally
    Given Ada revoked Kofi's access and then restored it by re-invite accepted with Google sub "google-sub-kofi-0101"
    And Kofi has lifted his pauses
    When Kofi's Application for requisition "BE-901" becomes a Confirmed Submission
    Then exactly one success email is sent to "kofi.mensah@gmail.com"

  @validation @ac-11.2 @r1
  Scenario: The notification address stays the email captured at first sign-in after a Google email change
    Given Kofi first signed in with Google sub "google-sub-kofi-0101" and verified email "kofi.mensah@gmail.com"
    And Kofi's Google account now reports verified email "kofi.m.new@gmail.com"
    When Kofi signs in again with Google sub "google-sub-kofi-0101"
    Then Kofi's notification address is still "kofi.mensah@gmail.com"

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-11.4 @ac-10.4 @depends-on-epic-0001-slice-6
  Scenario: An invitee with no activity still gets one daily summary with zero counts
    Given on Africa/Nairobi day "2026-11-03" nothing was skipped, nothing failed and no Uncertain Submission exists for Kofi
    When Kofi's evaluation and submissions for "2026-11-03" finish
    Then exactly one daily summary for "2026-11-03" is sent to "kofi.mensah@gmail.com"
    And it states "Nothing was skipped.", "Nothing failed." and "No Uncertain Submissions."

  @empty-state @ac-3.7 @depends-on-epic-0001-slice-6
  Scenario: A Candidate still in onboarding receives no daily summary
    Given Wanjiru's onboarding wizard is at step 4
    When the daily summary job runs for Wanjiru's calendar day "2026-11-03"
    Then no daily summary is sent to "wanjiru.kamau@gmail.com"

  # ── Cost pause emails (invitee content rule) ────────────────

  @happy @ac-9.3 @ac-11.4 @depends-on-epic-0001-slice-7
  Scenario: An invitee's Candidate cost pause email names no posting and says when it resumes
    Given Kofi's month-to-date spend is USD 4.98 against his USD 5.00 ceiling
    When a paid action for Kofi estimated at USD 0.05 is about to start
    Then Kofi's paid automation pauses
    And exactly one Candidate cost pause email is sent to "kofi.mensah@gmail.com"
    And it states that automation resumes on 1 Dec 2026 (UTC) or when the Operator raises his ceiling
    And it names no company, role or requisition

  @happy @ac-9.2 @depends-on-epic-0001-slice-7
  Scenario: A global cost pause emails the Operator and every affected Candidate once each
    Given the month's total spend is USD 49.97 against the USD 50.00 global ceiling
    When a paid action estimated at USD 0.05 is about to start
    Then all paid automation pauses
    And exactly one global cost pause email is sent to each of "ada.okafor@gmail.com", "kofi.mensah@gmail.com" and "wanjiru.kamau@gmail.com"
    And each email has exactly one recipient

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-11.7 @depends-on-epic-0001-slice-6 @r1
  Scenario: Simultaneous sends from several Candidates never exceed the limit
    Given 398 notification emails were sent in the rolling 24 hours ending now
    When Ada, Kofi and Wanjiru each trigger one band 1 email at the same moment
    Then exactly 2 of the 3 emails are sent
    And exactly 1 is dropped and recorded with its band, Candidate ID and time
    And 400 notification emails have been sent in the rolling 24 hours ending now

  @concurrent @manual @ac-11.2 @ac-11.6 @depends-on-epic-0001-slice-6
  Scenario: Notifications built for two Candidates at once never cross recipients or links
    Given Kofi and Wanjiru each have a Confirmed Submission recorded in the same second
    When both success emails are built and sent
    Then the email to "kofi.mensah@gmail.com" links only to Kofi's Application
    And the email to "wanjiru.kamau@gmail.com" links only to Wanjiru's Application

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   45  (44 automated, 1 @manual; 15 tagged @r1); Outline rows not counted separately
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              GAP-N1 full invitee email templates and the Operator's-Gmail statement wording are
#                      not in prd.r1.md; only the dropped-email notice copy is fixed. Design spec owns it.
# r1 resolved:       spacing (2 s), priority bands 360/390/400, drop-and-report, Operator 300/day alert,
#                    notification address captured at first sign-in, discard on revocation.
# ─────────────────────────────────────────────────────────────────────
