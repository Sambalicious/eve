# Revision r4 (2026-10-21)
# Revision r3 (2026-10-21)
# Revision r2 (2026-10-21)
# Source: EPIC-0002 prd.r4.md — User stories 8 and 9; Acceptance criteria 11.1–11.14 (with 1.5, 2.7, 2.13,
#   6.6, 9.4, 9.5, 10.5)
# AC IDs are <section>.<position> in prd.r4.md's acceptance criteria (11.4 = fourth bullet of section 11).
# Personas:
#   Operator: Ada Okafor, Google sub "google-sub-ada-0001", verified email "ada.okafor@gmail.com",
#             NOTIFY_TO "ada.alerts@okafor.dev" (R2-1: the Operator's notification address).
#   Invitee:  Kofi Mensah, Google sub "google-sub-kofi-0101", verified email "kofi.mensah@gmail.com",
#             time zone Africa/Nairobi.
#   Invitee:  Wanjiru Kamau, Google sub "google-sub-wanjiru-0202", verified email "wanjiru.kamau@gmail.com".
# r2: EPIC-0001 slice 6 is built single-Candidate (one Gmail sender from the worker environment, an outbox
#   written with the Application change, retries after 1, 5, 15 and 60 minutes, give-up after 5 attempts,
#   a crash-interrupted send marked failed and never resent, E1/E2/E3 content, Uncertain Submissions only
#   in the daily summary, the dashboard send-failure alert C-NOTIFY-1). EPIC-0002 slice F converts it.
# Slice tags name the EPIC-0002 slice that delivers the behaviour: @slice-D spend ceilings and pauses
#   (EPIC-0001 slice 7, built per Candidate), @slice-E submission and the Activation Gate per Candidate,
#   @slice-F notification emails per Candidate. @until-slice-F marks fail-closed behaviour that holds only
#   before slice F lands (AC 6.6, R2-7).
# Invitee template copy is owned by design-spec.r2.md: templates E1-I, E2-I, E3-I, E4-I and E4-G, the invitee
#   send-failure alert C-NOTIFY-2 and the pre-slice-F notice C-PRE-F-1. Scenarios name those IDs and assert
#   facts, not strings, because the r2 copy may still change.
# Scenarios assert the PRD's example phrases ("1 Confirmed Submission", "1 Blocked Application: missing
# Approved Answer") and the presence of the Operator's-Gmail statement, not full templates (GAP-N1).
# r1: prd.r1.md AC 11 (N1, N4) and architecture.r1.md email admission. Four priority bands:
#   band 1 account and safety (deletion confirmation, Candidate and global cost-pause notices, consent
#          or AI-terms lapse, Operator 300/day alert); band 2 Blocked Application; band 3 Confirmed
#          Submission; band 4 daily summary. (r2) The PRD's "global-pause notices" means the global cost
#          pause. The Operator's manual global pause sends no email (architecture.r2.md bands).
#   Rolling 24 hours count across all Candidates: < 360 all bands; 360–389 bands 1–2; 390–399 band 1;
#   >= 400 none. A held email is dropped, never queued for later. Sends are at least 2 s apart.
# r3 (prd.r4.md AC 11.5; architecture.r4.md "Emails in D"): slice 7 built the E4 cost-pause email (one per
#   pause, outbox kind cost_pause with a payload, raise link, USD 100.00 limit variant) and the E3 "Spend"
#   section and "new month" line. They stay the Operator's. After slice D, E4 and the E3 Spend section
#   report the global ceiling and the installation's total. The one allowed text change is D11: "00:00 WAT"
#   becomes the UTC time with its WAT equivalent (design-spec.r3.md owns the copy).
#   An invitee's notification address is the verified email captured at first sign-in (N4). The
#   Operator's is NOTIFY_TO, or her captured email when NOTIFY_TO is empty (AC 1.5, R2-1).
#   R2-5: the cap is checked before every send attempt, retries included. A retry the cap refuses is
#   dropped and never resent. A crash-interrupted send counts toward the 400. Skipped rows count for nothing.
#   (r2, architecture.r2.md) The rolling count is send attempts, not delivered emails. An attempt counts
#   when it is sent, fails with send_refused, timeout or unknown, or is interrupted by a crash. An attempt
#   that fails with auth_failed or connection_failed never reached Gmail and does not count. Outbox
#   statuses: pending, sending, sent, failed, skipped, dropped (refused by the cap, never resent) and
#   discarded (cancelled by revocation or deletion before any attempt, never sent).
#   R2-2, R2-3: each Candidate's daily summary goes out at 21:00 in their time zone, only while the
#   installation switch NOTIFY_DAILY_SUMMARY_ENABLED is on (off by default).
#   Revocation and deletion discard that Candidate's unsent emails.

Feature: Notification emails per Candidate
  As a Candidate
  I want my notifications sent only to my own verified Google email, with invitee emails that name no company or role
  So that I learn what Eve did for me without the Operator's Sent folder revealing where I applied

  Background:
    Given the multi-Candidate migration has run and Ada is the Operator
    And Kofi and Wanjiru are active Candidates who have completed onboarding
    And the worker environment holds the Gmail SMTP sender "ada.okafor@gmail.com", its app password and "NOTIFY_TO" "ada.alerts@okafor.dev"
    And "NOTIFY_DAILY_SUMMARY_ENABLED" is "1"
    And the global pause is off

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-11.2 @slice-E @slice-F
  Scenario: An invitee's notification is sent through the Operator's Gmail SMTP
    When Kofi's Application for requisition "BE-771" becomes a Confirmed Submission
    Then the success email is sent through Gmail SMTP signed in as "ada.okafor@gmail.com" with the app password from the server environment
    And its sender is "ada.okafor@gmail.com"
    And no other email service is contacted

  @happy @ac-11.3 @slice-E @slice-F
  Scenario: An invitee's notification goes only to their bound Google account's verified email
    When Kofi's Application for requisition "BE-771" becomes a Confirmed Submission
    Then exactly one success email is sent
    And its only recipient is "kofi.mensah@gmail.com"
    And no copy is addressed to "ada.okafor@gmail.com", "ada.alerts@okafor.dev" or "wanjiru.kamau@gmail.com"

  @happy @ac-11.4 @slice-E @slice-F
  Scenario: The Operator's own success email keeps EPIC-0001 content
    When Ada's Application "Senior Frontend Engineer" at "Acme Payments" with requisition ID "R-1042" becomes a Confirmed Submission
    Then exactly one success email is sent to "ada.alerts@okafor.dev"
    And the email names the company "Acme Payments", the role "Senior Frontend Engineer", and the requisition ID "R-1042"
    And the email links to the exact resume, cover letter, and answers used for that Application

  @happy @ac-11.4 @slice-E @slice-F
  Scenario: The Operator's own blocked email keeps EPIC-0001 content
    When Ada's Application "Frontend Lead" at "Northwind Health" with requisition ID "NW-55" becomes a Blocked Application with the reason "Login"
    Then exactly one blocked email is sent to "ada.alerts@okafor.dev"
    And the email subject is "Needs you: Frontend Lead at Northwind Health (Login)"

  @happy @ac-11.7 @slice-E @slice-F
  Scenario: An invitee's success email states what happened without naming the posting
    When Kofi's Application "Senior Backend Engineer" at "Savanna Logistics" with requisition ID "BE-771" becomes a Confirmed Submission
    Then exactly one success email is sent to "kofi.mensah@gmail.com"
    And the email states "1 Confirmed Submission"
    And the email links to the Application's page in the authenticated dashboard

  @happy @ac-11.7 @slice-E @slice-F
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

  @happy @ac-10.6 @ac-11.7 @slice-F
  Scenario: An invitee's daily summary gives counts by reason only
    Given on Africa/Nairobi day "2026-11-03" Kofi's evaluation and submissions produced:
      | event                | posting                                  | reason                           |
      | skipped              | Backend Engineer at Contoso              | uncovered mandatory prerequisite |
      | skipped              | Platform Engineer at Contoso             | uncovered mandatory prerequisite |
      | skipped              | Senior Backend Engineer at Lucky Odds    | violated industry rule           |
      | failure              | Backend Lead at Initech                  | document validation blocked      |
      | Uncertain Submission | Backend Engineer at Umbrella             |                                  |
    When it is 21:00 on "2026-11-03" in "Africa/Nairobi"
    Then exactly one daily summary for "2026-11-03" is sent to "kofi.mensah@gmail.com"
    And it states 2 skipped for "uncovered mandatory prerequisite" and 1 skipped for "violated industry rule"
    And it states 1 failure for "document validation blocked" and 1 Uncertain Submission
    And it links to the authenticated dashboard page for that day

  @happy @ac-5.23 @slice-B @r4
  Scenario: The daily summary's Skipped section leaves out excluded families and names keyword mismatches
    Given on WAT day "2026-11-03" Ada's evaluation produced:
      | event   | posting                                | reason                           |
      | skipped | Backend Engineer at Contoso            | uncovered mandatory prerequisite |
      | skipped | Senior Vue Engineer at Paystack        | keyword_mismatch                 |
      | skipped | Senior iOS Engineer at Kuda            | excluded_role_family             |
    When it is 21:00 on "2026-11-03" in "Africa/Lagos"
    Then the daily summary's Skipped section states 1 skipped for "uncovered mandatory prerequisite"
    And it states 1 skipped for "title doesn't contain your saved keyword"
    And it has no line for "excluded_role_family" and does not count that posting

  @happy @ac-11.8 @slice-F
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

  @happy @ac-11.10 @slice-E @slice-F
  Scenario: An invitee signed in as themselves opens their email link and sees the Application
    Given Kofi received a success email for requisition "BE-771"
    And Kofi is signed in to the dashboard with Google sub "google-sub-kofi-0101"
    When Kofi opens the link in that email
    Then Kofi's Application for requisition "BE-771" is shown

  @happy @ac-11.10 @slice-E @slice-F
  Scenario: An invitee without a session lands on the email link's target after Google sign-in
    Given Kofi received a success email for requisition "BE-771"
    And Kofi has no dashboard session
    When Kofi opens the link and signs in with Google sub "google-sub-kofi-0101"
    Then Kofi's Application for requisition "BE-771" is shown

  @happy @ac-11.11 @slice-F
  Scenario: Under normal volume every notification is sent
    Given 52 notification emails across all Candidates were sent in the last 24 hours
    When Wanjiru's daily summary for "2026-11-03" is due
    Then the daily summary is sent to "wanjiru.kamau@gmail.com"

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-11.11 @slice-F @r1
  Scenario: A held email is dropped and recorded with band, Candidate ID and time only
    Given 365 notification emails were sent in the rolling 24 hours ending now
    When Kofi's Application for requisition "BE-771" becomes a Confirmed Submission at "2026-11-03T10:00:00Z"
    Then no success email is sent for requisition "BE-771"
    And a dropped record exists with band 3, Kofi's Candidate ID and time "2026-11-03T10:00:00Z"
    And the dropped record contains no company name, role title, requisition ID or email content

  @sad @ac-11.13 @slice-F @r1
  Scenario: The next sent daily summary opens with the dropped count by kind
    Given since Kofi's last daily summary 1 Confirmed Submission email and 2 daily summary emails of his were dropped
    When Kofi's next daily summary is sent
    Then it opens with "3 emails were not sent because the server's daily email limit was reached"
    And it lists "Confirmed Submission: 1" and "daily summary: 2"

  @sad @ac-11.13 @slice-F @r1
  Scenario: The dashboard shows the dropped-email notice until the Candidate dismisses it
    Given 3 of Kofi's emails were dropped since his last daily summary
    And Kofi is signed in to the dashboard
    When Kofi opens Home
    Then Home shows "3 emails were not sent because the server's daily email limit was reached"
    And after Kofi dismisses the notice it is no longer shown

  @sad @ac-11.13 @slice-E @slice-F @r1
  Scenario Outline: A dropped email's event stays visible on the dashboard unchanged
    Given 395 notification emails were sent in the rolling 24 hours ending now
    And the "<email kind>" for Kofi's Application for requisition "BE-771" was dropped
    When Kofi opens that Application in the dashboard
    Then it shows "<state>"

    Examples:
      | email kind    | state                                                |
      | blocked email | Blocked Application with the reason "Login"          |
      | success email | Confirmed Submission                                 |

  @sad @ac-11.14 @slice-E @slice-F
  Scenario: A dropped email never resubmits or changes the Application
    Given 400 notification emails were sent in the rolling 24 hours ending now
    When Kofi's Application for requisition "BE-771" becomes a Confirmed Submission
    Then the form for requisition "BE-771" has been submitted exactly once
    And the Application is still a Confirmed Submission

  @sad @ac-11.14 @slice-E @slice-F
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

  @sad @ac-11.7 @slice-E @slice-F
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

  @sad @ac-11.7 @slice-E @slice-F
  Scenario: An invitee email link path reveals no company, role or requisition
    When Kofi's Application "Senior Backend Engineer" at "Savanna Logistics" with requisition ID "BE-771" becomes a Confirmed Submission
    Then the link in the success email identifies the Application by an opaque ID only
    And the link URL contains none of "savanna", "backend-engineer" or "BE-771"

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-11.3
  Scenario: A Candidate cannot set a different notification address
    Given Kofi is signed in to the dashboard
    When Kofi opens the notification settings
    Then the notification address is shown as "kofi.mensah@gmail.com"
    And the notification address is read-only

  @validation @ac-11.3
  Scenario: A request to change a Candidate's notification address is refused
    Given Kofi is signed in to the dashboard
    When a request from Kofi's session asks to set his notification address to "kofi.work@example.com"
    Then the request is refused
    And Kofi's notifications still go to "kofi.mensah@gmail.com"

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-11.11 @slice-F @r1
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

  @boundary @ac-11.11 @slice-F @r1
  Scenario Outline: Each email kind maps to its priority band
    When a "<email kind>" is classified for admission
    Then its band is <band>

    Examples:
      | email kind                       | band |
      | account deletion confirmation    | 1    |
      | Candidate cost pause email       | 1    |
      | global cost pause email          | 1    |
      | consent lapse notice             | 1    |
      | AI terms lapse notice            | 1    |
      | Operator 300 per day alert       | 1    |
      | blocked email                    | 2    |
      | success email                    | 3    |
      | daily summary                    | 4    |
      | access-request cap alert         | 1    |
      | access-request email             | 4    |

  @boundary @ac-11.11 @slice-F @r1
  Scenario: Sending resumes by band as the oldest sends leave the rolling 24 hours window
    Given 400 notification emails were sent between "2026-11-02T08:00:00Z" and "2026-11-02T20:00:00Z"
    And 41 of them were sent at "2026-11-02T08:00:00Z"
    When Kofi's Application for requisition "BE-771" becomes a Confirmed Submission at "2026-11-03T08:00:01Z"
    Then the rolling 24 hours count is 359
    And the success email for requisition "BE-771" is sent

  @boundary @ac-11.11 @slice-F @r1
  Scenario: The limit counts emails from every Candidate including the Operator
    Given in the rolling 24 hours ending now Ada was sent 200 emails, Kofi 150 and Wanjiru 50
    When Ada's Application for requisition "R-1042" becomes a Confirmed Submission
    Then no success email is sent for requisition "R-1042"
    And a dropped record exists with band 3 and Ada's Candidate ID

  @boundary @ac-11.11 @slice-F @r1
  Scenario: Consecutive sends are spaced at least 2 seconds apart
    Given 5 notification emails for different Candidates are due at "2026-11-03T09:00:00Z"
    When the emails are sent
    Then every send starts at least 2 seconds after the previous send

  @boundary @ac-11.13 @slice-F @r1
  Scenario Outline: The Operator gets one alert email per UTC day once the count passes 300
    Given <count> notification emails were sent in the rolling 24 hours ending now on UTC day "2026-11-03"
    And <prior> Operator 300 per day alerts were sent on UTC day "2026-11-03"
    When one more notification email is sent
    Then <alerts> Operator 300 per day alert is sent to "ada.alerts@okafor.dev"

    Examples:
      | count | prior | alerts |
      | 299   | 0     | no     |
      | 300   | 0     | one    |
      | 340   | 1     | no     |

  @boundary @ac-11.13 @r1
  Scenario: The Operator console shows the rolling count and dropped counts by band without content
    Given 372 notification emails were sent in the rolling 24 hours ending now
    And 4 band 4 and 2 band 3 emails were dropped in that window
    When Ada opens the Operator console
    Then it shows a rolling 24 hours count of 372
    And it shows dropped counts "band 3: 2" and "band 4: 4"
    And it shows no recipient, subject or body of any email

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-11.10 @slice-E @slice-F
  Scenario: Email links carry no token
    When Kofi's Application for requisition "BE-771" becomes a Confirmed Submission
    Then the link in the success email contains no session, sign-in or access token
    And the link opens nothing until the request is signed in as Kofi

  @permission @ac-11.10 @slice-E @slice-F
  Scenario: An unauthenticated request to an invitee's email link requires sign-in
    Given Kofi received a success email for requisition "BE-771"
    And the request is not authenticated
    When the request opens the link
    Then the dashboard requires authentication
    And no Application content is returned

  @permission @ac-6.2 @ac-11.10 @slice-E @slice-F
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

  @permission @ac-2.11 @ac-11.10 @slice-E @slice-F
  Scenario: A revoked Candidate's email link no longer opens
    Given Kofi received a success email for requisition "BE-771"
    And Ada has revoked Kofi's access
    When Kofi opens the link and signs in with Google sub "google-sub-kofi-0101"
    Then the sign-in is refused
    And no Application content is returned

  @permission @ac-2.7 @ac-11.3 @slice-F
  Scenario: A different Google account with the invitee's email address receives no access through an email link
    Given Kofi received a success email for requisition "BE-771"
    When a Google account with sub "google-sub-impostor-9999" and verified email "kofi.mensah@gmail.com" opens the link and signs in
    Then the sign-in is refused
    And no Application content is returned

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-11.7 @slice-E @slice-F
  Scenario: A Confirmed Submission evidenced twice sends one invitee email
    Given Kofi's Application for requisition "BE-771" became a Confirmed Submission from its confirmation page
    When the application ID "GH-7731" for requisition "BE-771" is also recorded as evidence
    Then exactly one success email exists for requisition "BE-771"

  @duplicate @ac-10.6 @slice-F
  Scenario: Only one daily summary is sent per calendar day in the Candidate's time zone
    Given Kofi's daily summary for Africa/Nairobi day "2026-11-03" has been sent
    When the summary job runs again for Kofi on "2026-11-03"
    Then exactly one daily summary for "2026-11-03" has been sent to "kofi.mensah@gmail.com"

  @duplicate @ac-11.11 @slice-F
  Scenario: A dropped email is not sent later when capacity returns
    Given Kofi's success email for requisition "BE-771" was dropped by the send limit
    When the rolling 24 hours window frees capacity
    Then no success email for requisition "BE-771" is sent

  @duplicate @ac-2.11 @ac-2.13 @ac-11.11 @slice-F @r1
  Scenario: Queued unsent emails for a revoked Candidate are discarded
    Given 2 of Kofi's notification emails are queued and unsent
    When Ada revokes Kofi's access
    Then both of Kofi's queued emails are marked discarded
    And no email is sent to "kofi.mensah@gmail.com" for events before the revocation

  @happy @ac-2.7 @ac-2.11 @slice-E @slice-F @r1
  Scenario: Emails for events after a restored Candidate's restoration are sent normally
    Given Ada revoked Kofi's access and then restored it by re-invite accepted with Google sub "google-sub-kofi-0101"
    And Kofi has lifted his pauses
    When Kofi's Application for requisition "BE-901" becomes a Confirmed Submission
    Then exactly one success email is sent to "kofi.mensah@gmail.com"

  @validation @ac-11.3 @r1
  Scenario: The notification address stays the email captured at first sign-in after a Google email change
    Given Kofi first signed in with Google sub "google-sub-kofi-0101" and verified email "kofi.mensah@gmail.com"
    And Kofi's Google account now reports verified email "kofi.m.new@gmail.com"
    When Kofi signs in again with Google sub "google-sub-kofi-0101"
    Then Kofi's notification address is still "kofi.mensah@gmail.com"

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-10.6 @ac-11.7 @slice-F
  Scenario: An invitee with no activity still gets one daily summary with zero counts
    Given on Africa/Nairobi day "2026-11-03" nothing was skipped, nothing failed and no Uncertain Submission exists for Kofi
    When it is 21:00 on "2026-11-03" in "Africa/Nairobi"
    Then exactly one daily summary for "2026-11-03" is sent to "kofi.mensah@gmail.com"
    And it states "Nothing was skipped.", "Nothing failed." and "No Uncertain Submissions."

  @empty-state @ac-3.11 @slice-F
  Scenario: A Candidate still in onboarding receives no daily summary
    Given Wanjiru's onboarding wizard is at step 4
    When the daily summary job runs for Wanjiru's calendar day "2026-11-03"
    Then no daily summary is sent to "wanjiru.kamau@gmail.com"

  # ── Cost pause emails (invitee content rule) ────────────────

  @happy @ac-9.7 @ac-11.7 @slice-D
  Scenario: An invitee's Candidate cost pause email names no posting and says when it resumes
    Given Kofi's month-to-date spend is USD 4.98 against his USD 5.00 ceiling
    When a paid action for Kofi estimated at USD 0.05 is about to start
    Then Kofi's paid automation pauses
    And exactly one Candidate cost pause email is sent to "kofi.mensah@gmail.com"
    And it states that automation resumes on 1 Dec 2026 (UTC) or when the Operator raises his ceiling
    And it names no company, role or requisition

  @happy @ac-9.6 @slice-D
  Scenario: A global cost pause emails the Operator and every affected Candidate once each
    Given the month's total spend is USD 49.97 against the USD 50.00 global ceiling
    When a paid action estimated at USD 0.05 is about to start
    Then all paid automation pauses
    And exactly one global cost pause email is sent to each of "ada.alerts@okafor.dev", "kofi.mensah@gmail.com" and "wanjiru.kamau@gmail.com"
    And each email has exactly one recipient

  # ── r2: built slice 6 behaviour kept for every Candidate (AC 11.1) ──

  @happy @ac-11.1 @slice-F @r2
  Scenario Outline: A failed send is retried after 1, 5, 15 and 60 minutes, then given up after 5 attempts
    Given <who>'s blocked email for requisition "<requisition>" is pending
    And Gmail SMTP times out on every attempt
    When the sender runs every minute from "2026-11-03T10:00:00Z" to "2026-11-03T11:30:00Z"
    Then attempts are made at "10:00", "10:01", "10:06", "10:21" and "11:21" UTC
    And the outbox row is "failed" after attempt 5
    And no 6th attempt is made

    Examples:
      | who  | requisition |
      | Ada  | NW-55       |
      | Kofi | BE-802      |

  @happy @ac-11.1 @slice-F @r2
  Scenario Outline: A send interrupted by a crash is marked failed and never resent, for every Candidate
    Given <who>'s success email for requisition "<requisition>" was "sending" when the worker crashed
    When the worker starts again
    Then the outbox row is "failed" with last error "interrupted"
    And no email is sent for requisition "<requisition>"

    Examples:
      | who  | requisition |
      | Ada  | R-1042      |
      | Kofi | BE-771      |

  @happy @ac-11.1 @slice-F @r2
  Scenario: An invitee's outbox row is written in the same transaction as the Application change
    Given Kofi's Application for requisition "BE-771" is being recorded as a Confirmed Submission
    When the Application change is rolled back
    Then no outbox row exists for requisition "BE-771"
    And when the change is committed instead exactly one outbox row of kind "confirmed" exists for Kofi

  @happy @ac-11.1 @slice-F @r2
  Scenario: An invitee's Uncertain Submission is only in the daily summary
    When Kofi's Application for requisition "BE-805" becomes an Uncertain Submission
    Then no email is sent for requisition "BE-805"
    And its outbox row is "skipped"
    And Kofi's next daily summary counts 1 Uncertain Submission

  # ── r2: the app password and sender state (AC 11.2) ─────────

  @permission @ac-11.2 @slice-F @r2
  Scenario Outline: The app password never appears outside the worker environment
    Given Kofi's success email for requisition "BE-771" has been sent and Ada's blocked email for "NW-55" failed with "auth_failed"
    When "<place>" is inspected
    Then the app password does not appear in it

    Examples:
      | place                                  |
      | every database table                   |
      | the api and worker logs                |
      | the notification status for Kofi       |
      | the notification status for Ada        |
      | the Operator console                   |
      | the api process environment            |

  @happy @ac-11.2 @ac-11.6 @slice-F @r2
  Scenario Outline: Whether the sender is configured is the same for every Candidate
    Given the worker recorded the sender as "<configured>"
    When <who> reads their notification status
    Then the status says the sender is "<configured>"

    Examples:
      | who  | configured     |
      | Ada  | configured     |
      | Kofi | configured     |
      | Kofi | not configured |

  # ── r2: recipients (AC 11.3, R2-1) ──────────────────────────

  @happy @ac-1.5 @ac-11.3 @slice-F @r2
  Scenario: The Operator's notifications go to NOTIFY_TO, not her Google sign-in email
    When Ada's Application for requisition "R-1042" becomes a Confirmed Submission
    Then the success email's only recipient is "ada.alerts@okafor.dev"
    And no email is addressed to "ada.okafor@gmail.com"

  @validation @ac-11.3 @r2
  Scenario: Neither the API nor the dashboard offers a recipient field to the Operator
    Given Ada is signed in to the dashboard
    When a request from Ada's session asks to set her notification address to "ada.new@okafor.dev"
    Then the request is refused
    And Ada's notifications still go to "ada.alerts@okafor.dev"

  # ── r2: the Operator's content is unchanged (AC 11.4) ───────

  @happy @ac-11.4 @slice-F @r2
  Scenario Outline: A snapshot test renders the Operator's built emails identically before and after conversion
    Given the "<template>" for Ada rendered by the built slice 6 code from fixture "<fixture>" is recorded
    When the same fixture is rendered for Ada by the converted code
    Then subject, preheader, text and HTML are byte-identical to the recording

    Examples:
      | template                  | fixture                                 |
      | E1 Confirmed Submission   | R-1042 confirmation page, automatic 3   |
      | E2 Blocked Application    | NW-55 Login                             |
      | E2 Blocked Application    | NW-55 automation incomplete, redirect   |
      | E3 daily summary          | 2026-11-03 with skips, failures, uncertain |
      | E3 daily summary          | 2026-11-04 empty day                    |
      | E3 daily summary          | 2026-11-05 cost pause on                |

  @happy @ac-11.5 @slice-D @r3
  Scenario Outline: A snapshot test renders the Operator's slice 7 emails identically except the UTC month end
    Given the "<template>" for Ada rendered by the built slice 7 code from fixture "<fixture>" is recorded
    When the same fixture is rendered for Ada by the converted code
    Then subject, preheader, text and HTML equal the recording except where "00:00 WAT" is replaced by the UTC time with its WAT equivalent

    Examples:
      | template                  | fixture                                        |
      | E4 cost pause             | October 2026, discovery run refused, can raise |
      | E4 cost pause             | October 2026, ceiling already USD 100.00       |
      | E3 Spend section          | 2026-10-27 with cost pause on                  |
      | E3 Spend section          | 2026-11-01 new month line                      |

  @happy @ac-11.5 @slice-D @r3
  Scenario: After slice D the Operator's E4 reports the global ceiling and the installation's total
    Given the October 2026 global ceiling is "USD 50.00" and the installation's total is "USD 49.95"
    And Ada's own October 2026 spend is "USD 21.00"
    When a paid action estimated at "USD 0.10" starts the global cost pause
    Then exactly one E4 cost pause email is queued to "ada.alerts@okafor.dev"
    And it reports spend "USD 49.95" against the ceiling "USD 50.00"
    And it holds the raise link

  @duplicate @ac-11.5 @slice-D @r3
  Scenario: The Operator gets one E4 per global cost pause
    Given the global cost pause started on "2026-10-27" and Ada's E4 was queued
    When four more paid actions are refused on "2026-10-28"
    Then exactly one E4 cost pause email for October 2026 exists for Ada

  @permission @ac-11.5 @slice-D @r3
  Scenario: An invitee never receives the Operator's E4 or the E3 Spend section
    Given the global cost pause is on and "NOTIFY_DAILY_SUMMARY_ENABLED" is "1"
    When the emails for the cost pause and the day's summaries are sent
    Then no email to "kofi.mensah@gmail.com" contains the installation's total, the category breakdown or the raise link

  @happy @ac-11.4 @slice-F @r2
  Scenario: The Operator's emails keep WAT times and "of 5"
    Given Ada's daily cap is 5 and her time zone is "Africa/Lagos"
    When Ada's automatic Application for requisition "R-1042" becomes a Confirmed Submission at "2026-11-03T09:15:00Z" as her 3rd automatic submission that day
    Then the success email says "Submitted: 3 Nov 2026, 10:15 WAT"
    And it says "Automatic submissions today: 3 of 5."

  # ── r2: per-Candidate send status (AC 11.6) ─────────────────

  @happy @ac-11.6 @slice-F @r2
  Scenario: The notification status returns only the session Candidate's pending count and latest failure
    Given Ada has 2 pending emails and her latest blocked email failed at "2026-11-03T10:21:00Z"
    And Kofi has 1 pending email and no failed email
    When Kofi reads his notification status
    Then the pending count is 1
    And the latest failure is empty

  @happy @ac-11.6 @slice-F @r2
  Scenario: An invitee's send-failure alert names no Gmail account
    Given Kofi's blocked email for requisition "BE-802" failed every attempt
    When Kofi opens Home
    Then Home shows the invitee send-failure alert "C-NOTIFY-2"
    And the alert says the email could not be sent
    And the alert contains neither "ada.okafor@gmail.com" nor "Gmail account" nor "app password"

  @happy @ac-11.6 @slice-F @r2
  Scenario: The Operator's send-failure alert stays the built alert
    Given Ada's blocked email for requisition "NW-55" failed every attempt with "auth_failed"
    When Ada opens Home
    Then Home shows the built send-failure alert "C-NOTIFY-1" pointing to the server's app password

  @permission @ac-6.2 @ac-11.6 @slice-F @r2
  Scenario: One Candidate's send failure never shows in another Candidate's alert
    Given Wanjiru's daily summary for "2026-11-03" failed every attempt
    When Kofi opens Home
    Then Home shows no send-failure alert

  @empty-state @ac-11.6 @slice-F @r2
  Scenario: A new invitee's notification status is empty
    Given Wanjiru has never had a notification
    When Wanjiru reads her notification status
    Then the pending count is 0
    And the latest failure is empty

  @happy @ac-11.6 @slice-F @r2
  Scenario: An invitee's retries and failures are their own
    Given Kofi's blocked email failed attempt 2 with "timeout" and Wanjiru's success email is pending
    When the sender runs
    Then Kofi's row keeps its own attempts and next attempt time
    And Wanjiru's row is attempted independently of Kofi's

  # ── r2: invitee templates (AC 11.9, C1, C8) ─────────────────

  @happy @ac-11.9 @slice-F @r2
  Scenario: An invitee's email prints times in the invitee's time zone and their own cap
    Given Kofi's time zone is "Africa/Nairobi" and his daily cap is 3
    When Kofi's automatic Application becomes a Confirmed Submission at "2026-11-03T09:15:00Z" as his 2nd automatic submission that day
    Then the success email uses the invitee template "E1-I"
    And it prints the submission time as 12:15 on 3 Nov 2026 in "Africa/Nairobi", not as a WAT time
    And it states "2 of 3" for today's automatic submissions

  @happy @ac-11.9 @slice-F @r2
  Scenario: An invitee's daily summary prints their own day, time zone and cap
    Given Kofi's time zone is "Africa/Nairobi" and his daily cap is 3
    And Kofi had 3 automatic submissions on his day "2026-11-03"
    When Kofi's daily summary for "2026-11-03" is sent
    Then it uses the invitee template "E3-I"
    And it states "3 of 3" for automatic submissions
    And no time in it is printed in WAT

  @happy @ac-9.11 @ac-11.9 @slice-D @slice-F @r2
  Scenario: An invitee's cost-pause line says when it lifts and never offers to raise the ceiling
    Given Kofi's Candidate cost pause is on in November 2026
    When Kofi's daily summary for "2026-11-03" is sent
    Then its cost-pause line says the pause lifts on 1 Dec 2026 (UTC) or when the Operator raises the ceiling
    And it does not say "or sooner if you raise this month's ceiling"

  @happy @ac-11.4 @ac-11.9 @slice-D @slice-F @r2
  Scenario: The Operator's cost-pause line keeps "or sooner if you raise this month's ceiling"
    Given the global cost pause is on in November 2026
    When Ada's daily summary for "2026-11-03" is sent
    Then its cost-pause line ends "or sooner if you raise this month's ceiling."

  @sad @ac-11.9 @slice-F @r2
  Scenario: An invitee email never uses a built Operator template
    When Kofi is sent a success email, a blocked email and a daily summary
    Then they use the invitee templates "E1-I", "E2-I" and "E3-I"
    And none contains "WAT" or "of 5"

  # ── r2: the 400 cap and the retry outbox (AC 11.11, R2-5) ───

  @sad @ac-11.11 @slice-F @r2
  Scenario: A retry refused by the cap is dropped, not retried
    Given Kofi's success email for requisition "BE-771" failed attempt 1 with "timeout" and is due for attempt 2
    And 365 notification emails were sent in the rolling 24 hours ending now
    When the sender reaches Kofi's success email
    Then no attempt is made
    And the outbox row is "dropped" with band 3, Kofi's Candidate ID and the time
    And no later sender run attempts it

  @sad @ac-11.11 @slice-F @r2
  Scenario: A dropped row is never resent, as a failed row is never resent
    Given Kofi's success email for requisition "BE-771" is "dropped"
    And the rolling 24 hours count falls to 12
    When the sender runs
    Then no email is sent for requisition "BE-771"
    And the row is still "dropped"

  @boundary @ac-11.11 @slice-F @r2
  Scenario: The cap is checked before every attempt, not only the first
    Given Kofi's blocked email for requisition "BE-802" made attempt 1 at a rolling count of 389
    And the rolling count is 390 when attempt 2 is due
    When the sender reaches the blocked email
    Then attempt 2 is not made
    And the row is "dropped" with band 2

  @boundary @ac-11.11 @slice-F @r2
  Scenario: A cap-refused attempt is not counted as a send attempt
    Given Kofi's blocked email for requisition "BE-802" has attempts 1
    And the rolling count is 390 when attempt 2 is due
    When the sender drops the row
    Then the row's attempts are still 1
    And the rolling 24 hours count is still 390

  @boundary @ac-11.11 @slice-F @r2
  Scenario: A send interrupted by a crash counts toward the 400
    Given 399 notification emails were sent in the rolling 24 hours ending now
    And Ada's success email for requisition "R-1042" was "sending" when the worker crashed
    When the worker starts again and marks it failed with "interrupted"
    Then the rolling 24 hours count is 400
    And Kofi's next band 1 email is dropped

  @boundary @ac-11.11 @slice-F @r2
  Scenario: A skipped Uncertain Submission row counts toward nothing
    Given 359 notification emails were sent in the rolling 24 hours ending now
    When Kofi's Application for requisition "BE-805" becomes an Uncertain Submission
    Then its outbox row is "skipped"
    And the rolling 24 hours count is still 359

  @concurrent @ac-11.11 @slice-F @r2
  Scenario: A retry and a new email racing for the last slot under the cap send exactly one
    Given 399 notification emails were sent in the rolling 24 hours ending now
    And Ada's band 1 global cost pause email is due for retry and Kofi's band 1 consent lapse notice is new
    When the sender handles both at the same moment
    Then exactly one is sent
    And the other is "dropped" with its band, Candidate ID and time

  @boundary @ac-11.11 @slice-F @r2
  Scenario Outline: An attempt that never reached Gmail does not count toward the 400
    Given 399 notification emails were counted in the rolling 24 hours ending now
    And Kofi's band 1 consent lapse notice is due for attempt 1
    When the attempt fails with "<error>"
    Then the rolling 24 hours count is <count>

    Examples:
      | error             | count |
      | auth_failed       | 399   |
      | connection_failed | 399   |
      | send_refused      | 400   |
      | timeout           | 400   |
      | unknown           | 400   |

  @boundary @ac-11.11 @slice-F @r2
  Scenario Outline: After an unreached attempt at 399 the next band 1 email is still admitted
    Given 399 notification emails were counted in the rolling 24 hours ending now
    And Kofi's band 1 consent lapse notice failed attempt 1 with "<error>"
    When Wanjiru's band 1 cost pause email is due
    Then Wanjiru's cost pause email is "<result>"

    Examples:
      | error             | result  |
      | auth_failed       | sent    |
      | connection_failed | sent    |
      | timeout           | dropped |

  @boundary @ac-11.11 @slice-F @r2
  Scenario: A retry after an unreached attempt is checked against the cap and counted only if it reaches Gmail
    Given 389 notification emails were counted in the rolling 24 hours ending now
    And Kofi's blocked email for requisition "BE-802" failed attempt 1 with "connection_failed"
    And its attempt 2 is due
    When attempt 2 is sent
    Then the rolling 24 hours count is 390
    And the row's attempts are 2

  @boundary @ac-11.11 @slice-F @r2
  Scenario: Gmail sign-in failing all day never uses up the 400
    Given the Gmail app password is wrong
    And 0 notification emails were counted in the rolling 24 hours ending now
    When 450 send attempts fail with "auth_failed" over 24 hours
    Then the rolling 24 hours count is 0
    And no email is dropped by the cap

  # ── r2: a manual global pause sends no email (architecture.r2.md bands) ──

  @happy @ac-10.2 @ac-10.3 @ac-11.11 @slice-D @slice-F @r2
  Scenario: Turning the global pause on or off sends no email to anyone
    Given the global pause is off
    When Ada turns the global pause on at "2026-11-03T09:00:00Z"
    And Ada turns the global pause off at "2026-11-03T10:00:00Z"
    Then no email is sent to "ada.alerts@okafor.dev", "kofi.mensah@gmail.com" or "wanjiru.kamau@gmail.com"
    And no outbox row is written for any Candidate
    And Kofi's dashboard shows the global pause banner while it is on

  # ── r2: the dropped notice when the summary switch is off (AC 11.13, C4) ──

  @sad @ac-10.6 @ac-11.13 @slice-F @r2
  Scenario: With the daily summary switch off the dropped-email notice is on the dashboard only
    Given "NOTIFY_DAILY_SUMMARY_ENABLED" is "0"
    And 2 of Kofi's emails were dropped by the send limit
    When Kofi opens Home
    Then Home shows "2 emails were not sent because the server's daily email limit was reached"
    And no daily summary is sent to "kofi.mensah@gmail.com"

  # ── r4: EPIC-0003 access-request emails in the 400 cap (AC 11.12) ──

  @boundary @ac-11.12 @slice-F @r4
  Scenario Outline: Access-request emails take their EPIC-0003 bands in the admission
    Given the rolling 24 hours count is <count>
    When an "<kind>" email is due
    Then it is <result>

    Examples:
      | kind               | count | result  |
      | access_request     | 359   | sent    |
      | access_request     | 360   | dropped |
      | access_request_cap | 399   | sent    |
      | access_request_cap | 400   | dropped |

  @happy @ac-11.12 @slice-F @r4
  Scenario: A sent access-request email counts toward the 400
    Given the rolling 24 hours count is 120
    When one "access_request" email is sent
    Then the rolling 24 hours count is 121

  @sad @ac-11.12 @slice-F @r4
  Scenario: A dropped access-request email leaves its request stored
    Given the rolling 24 hours count is 365
    And the visitor "tunde.bello@gmail.com" sends an access request
    When the sender reaches the "access_request" email
    Then the email is dropped and recorded with band 4 and no Candidate ID
    And the access request is still stored

  @permission @ac-11.12 @slice-F @r4
  Scenario: Dropped access-request emails never appear in a Candidate's dropped-email notice
    Given 3 "access_request" emails and 2 of Kofi's daily summaries were dropped in the last 24 hours
    When Kofi's next daily summary is sent and his dashboard notice is read
    Then the notice counts 2 dropped emails
    And it names no access-request email

  @happy @ac-11.12 @slice-F @r4
  Scenario: The console's dropped count by band includes access-request emails
    Given 3 "access_request" emails and 1 of Kofi's daily summaries were dropped in the last 24 hours
    And Ada is signed in
    When Ada opens the console email budget
    Then the band 4 dropped count is 4

  @happy @ac-11.12 @until-slice-F @r4
  Scenario: Before slice F access-request emails keep sending as EPIC-0003 built them
    Given slices A to E are built and slice F is not
    When a visitor sends an access request and the sender runs
    Then one access-request email is sent to the Operator's notification address within 2 minutes
    And no Candidate's notification outbox row is read in the installation scope

  # ── r2: fail closed before slice F (AC 6.6, R2-7) ───────────

  @sad @ac-6.6 @ac-11.3 @until-slice-F @r2
  Scenario: Before slice F an invitee's event sends no email and never reaches NOTIFY_TO
    Given slice E is built and slice F is not
    And Kofi's Activation Gate is passed
    When Kofi's Application for requisition "BE-771" becomes a Confirmed Submission
    Then no email for requisition "BE-771" is sent to "ada.alerts@okafor.dev"
    And no email for requisition "BE-771" is sent to any address
    And Kofi's Settings > Notifications shows "C-PRE-F-1"

  @happy @ac-6.6 @ac-11.1 @until-slice-F @r2
  Scenario: Before slice F the Operator's emails keep working as built
    Given slices A to E are built and slice F is not
    When Ada's Application for requisition "R-1042" becomes a Confirmed Submission
    Then exactly one success email is sent to "ada.alerts@okafor.dev" within 2 minutes
    And the built 21:00 WAT daily summary for Ada still runs while "NOTIFY_DAILY_SUMMARY_ENABLED" is "1"

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-11.11 @slice-F @r1
  Scenario: Simultaneous sends from several Candidates never exceed the limit
    Given 398 notification emails were sent in the rolling 24 hours ending now
    When Ada, Kofi and Wanjiru each trigger one band 1 email at the same moment
    Then exactly 2 of the 3 emails are sent
    And exactly 1 is dropped and recorded with its band, Candidate ID and time
    And 400 notification emails have been sent in the rolling 24 hours ending now

  @concurrent @manual @ac-11.3 @ac-11.10 @slice-F
  Scenario: Notifications built for two Candidates at once never cross recipients or links
    Given Kofi and Wanjiru each have a Confirmed Submission recorded in the same second
    When both success emails are built and sent
    Then the email to "kofi.mensah@gmail.com" links only to Kofi's Application
    And the email to "wanjiru.kamau@gmail.com" links only to Wanjiru's Application

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   85  (84 automated, 1 @manual; 4 tagged @r3 in r3). Earlier: 81  (80 automated, 1 @manual; 15 tagged @r1, 36 tagged @r2); Outline rows not counted separately
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              GAP-N1 full invitee E1/E2/E3 templates, the Operator's-Gmail statement, the invitee
#                      send-failure alert and the invitee cost-pause line are design-spec.r2.md's (prd.r2
#                      BLOCKER[designer]); scenarios assert facts, not strings. Only the dropped-email
#                      notice copy is fixed by the PRD.
# r1 resolved:       spacing (2 s), priority bands 360/390/400, drop-and-report, Operator 300/day alert,
#                    notification address captured at first sign-in, discard on revocation.
# r2 resolved:       Operator recipient NOTIFY_TO (R2-1); 21:00 local summary behind the installation
#                    switch (R2-2, R2-3); retries checked against the cap and dropped (R2-5); built slice 6
#                    retry and interruption rules kept per Candidate; per-Candidate status; Operator email
#                    snapshot; fail closed before slice F (R2-7).
# ─────────────────────────────────────────────────────────────────────
