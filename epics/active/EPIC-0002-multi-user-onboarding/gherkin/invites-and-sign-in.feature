# Revision r4 (2026-10-21)
# Revision r3 (2026-10-21)
# Revision r2 (2026-10-21)
# Source: EPIC-0002 prd.r4.md — User story 1; Acceptance criteria 2.1–2.13 (with 7.1 for console access, 12.10 for
#   re-invite after deletion)
# AC IDs are <section>.<position> in prd.r4.md's acceptance criteria (2.3 = third bullet of section 2).
#   r2 retagged from r0 positions to prd.r2 positions; r3 retagged to prd.r3. Scenarios for r1 owner decisions also carry the
#   decision ID in lower case (@d3 restore on re-invite, now also tagged @ac-2.8).
# Slice tags: @slice-E marks queued submission behaviour, per Candidate from EPIC-0002 slice E.
# Personas:
#   Operator  Ada Okafor      sub "google-sub-ada-0001"     email "ada.okafor@gmail.com"
#   Invitee   Kofi Mensah     sub "google-sub-kofi-0101"    email "kofi.mensah@gmail.com"
#   Invitee   Wanjiru Kamau   sub "google-sub-wanjiru-0201" email "wanjiru.kamau@gmail.com"
#   Stranger  Tunde Bello     sub "google-sub-tunde-0301"   email "tunde.bello@gmail.com"
# r1: prd.r1.md AC 2 (D3, D4, G2, G3, G5, A1), architecture.r1.md "Auth" and "API fields (UI-API)",
#   design-spec.r1.md copy C-SIGNIN-R1..R5, C-RESTORE-1, C-INV-FULL, C-VAL-INV-*, C-VAL-SEATS-*.
#   Sign-in refusals now name a specific reason (D4) and replace the EPIC-0001 C-AUTH-3 alert.
#   An invite is expired from the exact instant 14 x 24 h after creation (G2). Matching is exact after
#   lower-casing and trimming; Gmail dot and "+tag" variants are different addresses (G3).
#   Seats = active Candidates + pending unexpired invites (including restore invites). Revoked, undeleted
#   Candidates, expired, revoked and consumed invites, and deleted Candidates do not count.
#   Revocation sets the Operator pause and discards queued emails; restore keeps all pauses set (D3).
# Times are UTC.

Feature: Invites and sign-in
  As the Operator
  I want to invite a person by their Google email address and revoke that invite or their access at any time
  So that only people I approve can sign in

  Background:
    Given the multi-Candidate migration has run
    And Ada is the Operator, bound to Google sub "google-sub-ada-0001"
    And the seat limit is 5

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-2.1
  Scenario: The Operator creates an invite for one email address
    Given Ada is signed in to the Operator console
    And 1 seat is in use
    When Ada creates an invite for "kofi.mensah@gmail.com" at "2026-10-20T10:00:00Z"
    Then a pending invite for "kofi.mensah@gmail.com" exists
    And the invite expires at "2026-11-03T10:00:00Z"
    And 2 seats are in use

  @happy @ac-2.1 @ac-2.2
  Scenario Outline: The invite address is stored lower-cased and trimmed
    Given Ada is signed in to the Operator console
    When Ada creates an invite for "<entered>"
    Then the pending invite is stored for "kofi.mensah@gmail.com"

    Examples:
      | entered                   |
      | Kofi.Mensah@Gmail.com     |
      |   kofi.mensah@gmail.com   |
      | KOFI.MENSAH@GMAIL.COM     |

  @happy @ac-2.10
  Scenario: The console shows the exact dashboard URL to share
    Given Ada is signed in to the Operator console
    When Ada creates an invite for "kofi.mensah@gmail.com"
    Then the console shows the dashboard URL "https://eve.ada-okafor.dev" to share with the invitee
    And the console shows a copy action for that URL

  @happy @ac-2.10
  Scenario: Eve sends no invite email
    Given Ada is signed in to the Operator console
    When Ada creates an invite for "kofi.mensah@gmail.com"
    Then no email is sent to "kofi.mensah@gmail.com"
    And no email is placed in the Operator's Sent folder

  @happy @ac-2.6
  Scenario: A first sign-in with a verified email matching a pending invite creates the Candidate
    Given a pending invite for "kofi.mensah@gmail.com" created at "2026-10-20T10:00:00Z"
    When Kofi signs in with Google at "2026-10-21T08:00:00Z" with sub "google-sub-kofi-0101", email "kofi.mensah@gmail.com" and email verified "true"
    Then a Candidate for "kofi.mensah@gmail.com" exists with the Candidate role
    And that Candidate is bound to Google sub "google-sub-kofi-0101"
    And the invite for "kofi.mensah@gmail.com" is consumed
    And a dashboard session is created for Kofi

  @happy @ac-2.6
  Scenario: Sign-in requests only openid and email scopes with PKCE
    Given a pending invite for "kofi.mensah@gmail.com"
    When Kofi starts sign-in with Google
    Then the authorization request asks for the scopes "openid email" only
    And the authorization request carries a PKCE code challenge

  @happy @ac-2.5 @ac-2.6
  Scenario: Accepting an invite does not change the number of seats in use
    Given 3 seats are in use, including a pending invite for "kofi.mensah@gmail.com"
    When Kofi completes his first sign-in with a verified email "kofi.mensah@gmail.com"
    Then 3 seats are in use

  @happy @ac-2.7
  Scenario: A returning Candidate is admitted by bound sub
    Given Kofi is a Candidate bound to Google sub "google-sub-kofi-0101"
    And Kofi has no dashboard session
    When Kofi signs in with Google with sub "google-sub-kofi-0101" and email "kofi.mensah@gmail.com"
    Then a dashboard session is created for Kofi
    And no invite is required or consumed

  @happy @ac-2.7
  Scenario: A later change of the Google account's email does not affect access
    Given Kofi is a Candidate bound to Google sub "google-sub-kofi-0101" who accepted an invite for "kofi.mensah@gmail.com"
    When Kofi signs in with Google with sub "google-sub-kofi-0101" and email "kofi@mensah.dev"
    Then a dashboard session is created for Kofi

  @happy @ac-2.3
  Scenario: The Operator revokes a pending invite
    Given Ada is signed in to the Operator console
    And a pending invite for "kofi.mensah@gmail.com"
    And 2 seats are in use
    When Ada revokes the invite for "kofi.mensah@gmail.com"
    Then the invite for "kofi.mensah@gmail.com" is revoked
    And 1 seat is in use

  @happy @ac-2.3 @ac-2.4
  Scenario Outline: The Operator re-invites an expired or revoked address
    Given Ada is signed in to the Operator console
    And the invite for "kofi.mensah@gmail.com" is "<state>"
    When Ada creates an invite for "kofi.mensah@gmail.com" at "2026-11-10T09:00:00Z"
    Then a pending invite for "kofi.mensah@gmail.com" exists
    And the new invite expires at "2026-11-24T09:00:00Z"
    And the earlier invite keeps the state "<state>"

    Examples:
      | state   |
      | expired |
      | revoked |

  @happy @ac-2.11
  Scenario: Revoking an active Candidate ends all their sessions within 1 minute
    Given Kofi is an active Candidate with dashboard sessions in 2 browsers
    And Ada is signed in to the Operator console
    When Ada revokes Kofi's access at "2026-10-25T12:00:00Z"
    Then by "2026-10-25T12:01:00Z" both of Kofi's sessions are ended
    And Kofi's next dashboard request is sent to the sign-in page

  @happy @ac-2.11
  Scenario: Revoking an active Candidate stops their discovery evaluation within 1 minute
    Given Kofi is an active Candidate whose discovery evaluation is running
    When Ada revokes Kofi's access at "2026-10-25T12:00:00Z"
    Then by "2026-10-25T12:01:00Z" no discovery evaluation job runs for Kofi
    And no new job is queued for Kofi

  @happy @ac-2.11 @ac-2.12 @slice-E
  Scenario: Revoking an active Candidate stops their queued submissions within 1 minute
    Given Kofi is an active Candidate with 2 postings queued for automatic submission
    When Ada revokes Kofi's access at "2026-10-25T12:00:00Z"
    Then by "2026-10-25T12:01:00Z" no submission is started for Kofi
    And both postings stay queued and unsubmitted

  @happy @ac-2.11
  Scenario: A revoked Candidate's data stays until deleted
    Given Kofi is an active Candidate with an approved Career Profile, 12 Approved Answers and 4 Applications
    When Ada revokes Kofi's access
    Then Kofi's Career Profile, Approved Answers and Applications still exist
    And Kofi's Candidate state is "revoked"

  @happy @ac-2.11 @ac-2.13 @r1
  Scenario: Revocation sets the Operator pause and discards queued emails
    Given Kofi is an active Candidate with 2 queued, unsent notification emails
    When Ada revokes Kofi's access
    Then the Operator pause is set on Kofi
    And both queued emails are discarded and never sent

  @happy @ac-2.11 @ac-2.12 @r1
  Scenario: An AI request already running at revocation finishes and no new one starts
    Given a Career Profile drafting request for Kofi is running
    When Ada revokes Kofi's access
    Then the running request finishes and its result is stored for Kofi
    And no new AI request starts for Kofi

  @happy @ac-2.8 @d3 @r1
  Scenario: The Operator restores a revoked, undeleted Candidate with a restore invite
    Given Kofi is a revoked Candidate whose data was not deleted
    And 3 of 5 seats are in use
    When Ada chooses "Restore access…" for "kofi.mensah@gmail.com" at "2026-10-26T09:00:00Z"
    Then a restore invite for "kofi.mensah@gmail.com" is pending and expires at "2026-11-09T09:00:00Z"
    And Kofi's row shows the state "Restore pending"
    And 4 seats are in use

  @happy @ac-2.8 @d3 @r1
  Scenario: The same Google account accepting a restore invite gets the same account back
    Given Kofi is a revoked Candidate bound to Google sub "google-sub-kofi-0101" with Career Profile version 2, 12 Approved Answers, Job Preferences version 4 and AI terms approval version 1
    And a restore invite for "kofi.mensah@gmail.com" is pending
    When Kofi signs in with Google with sub "google-sub-kofi-0101" and verified email "kofi.mensah@gmail.com"
    Then Kofi's existing Candidate is active again
    And no new Candidate is created
    And Kofi's Career Profile version 2, 12 Approved Answers, Job Preferences version 4 and AI terms approval are unchanged
    And the restore invite is consumed

  @happy @ac-2.8 @d3 @r1
  Scenario: A restored Candidate lands on Home with the restore notice and pauses still set
    Given Kofi was revoked with his own pause set and the Operator pause set by revocation
    When Kofi accepts a restore invite with Google sub "google-sub-kofi-0101"
    Then Kofi lands on Home with the notice "Welcome back. Your access is restored with your data and settings. Automation stays paused until the pauses below are lifted."
    And Kofi's own pause and the Operator pause are still set

  @happy @ac-2.8 @d3 @r1 @slice-E
  Scenario: Queued postings of a restored Candidate are not submitted until the pauses are lifted
    Given Kofi was revoked with 2 postings queued for automatic submission
    And Kofi accepted a restore invite
    When the submission worker runs
    Then neither posting is submitted
    And after Ada lifts the Operator pause and Kofi lifts his own pause, the postings are re-checked before their next submission attempt

  @happy @ac-2.8 @d3 @r1
  Scenario: A Candidate revoked mid-wizard resumes the wizard after restore
    Given Kofi was revoked after completing onboarding steps 1 to 3
    When Kofi accepts a restore invite with Google sub "google-sub-kofi-0101"
    Then the onboarding wizard opens at step 4

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-2.11 @r1
  Scenario: A revoked Candidate's next sign-in is refused as revoked
    Given Kofi is a Candidate bound to Google sub "google-sub-kofi-0101" whose access was revoked
    And no restore invite is pending for "kofi.mensah@gmail.com"
    When Kofi signs in with Google with sub "google-sub-kofi-0101" and verified email "kofi.mensah@gmail.com"
    Then no dashboard session is created
    And the sign-in page shows the alert "Your access to Eve has ended" with the text "Access for kofi.mensah@gmail.com was removed. Your data is kept until it's deleted. Contact the person who runs your Eve if you think this is a mistake."

  @sad @ac-2.6 @ac-2.9 @r1
  Scenario: A first sign-in whose verified email matches no invite is refused as not invited
    Given no invite exists for "tunde.bello@gmail.com"
    When Tunde signs in with Google with sub "google-sub-tunde-0301", email "tunde.bello@gmail.com" and email verified "true"
    Then no Candidate is created
    And no dashboard session is created
    And the sign-in page shows the alert "This Google account isn't invited" with the text "You signed in as tunde.bello@gmail.com. There's no invite for this address. Ask the person who runs your Eve to invite it, or choose another Google account."

  @sad @ac-2.6 @ac-2.9 @r1
  Scenario: A first sign-in with an email that differs from the invite is refused as not invited
    Given a pending invite for "kofi.mensah@gmail.com"
    When Kofi signs in with Google with sub "google-sub-kofi-0101", email "kofi.mensah@outlook.com" and email verified "true"
    Then no Candidate is created
    And the invite for "kofi.mensah@gmail.com" stays pending
    And the sign-in page shows the alert "This Google account isn't invited"

  @sad @ac-2.2 @ac-2.6 @ac-2.9 @r1
  Scenario Outline: Gmail dot and "+tag" variants do not match an invite
    Given a pending invite for "kofi.mensah@gmail.com"
    When someone signs in with Google with verified email "<signed-in email>"
    Then no Candidate is created
    And the invite for "kofi.mensah@gmail.com" stays pending
    And the sign-in page shows the alert "This Google account isn't invited"

    Examples:
      | signed-in email            |
      | kofimensah@gmail.com       |
      | kofi.mensah+jobs@gmail.com |
      | kofi.mensah@googlemail.com |

  @sad @ac-2.6 @ac-2.9 @r1
  Scenario: A first sign-in with an unverified email matching an invite is refused without showing the email
    Given a pending invite for "kofi.mensah@gmail.com"
    When someone signs in with Google with sub "google-sub-kofi-0999", email "kofi.mensah@gmail.com" and email verified "false"
    Then no Candidate is created
    And the invite for "kofi.mensah@gmail.com" stays pending
    And the sign-in page shows the alert "Verify your Google email first" with the text "Google hasn't confirmed this account's email address, so Eve can't match it to an invite. Verify it in your Google account, then sign in again."
    And the sign-in page does not display the address "kofi.mensah@gmail.com"

  @sad @ac-2.6 @ac-2.9
  Scenario: A first sign-in with an ID token that carries no email verification claim is refused
    Given a pending invite for "kofi.mensah@gmail.com"
    When someone signs in with Google with sub "google-sub-kofi-0999", email "kofi.mensah@gmail.com" and no email verified claim
    Then no Candidate is created
    And the sign-in page does not display the address "kofi.mensah@gmail.com"

  @sad @ac-2.3 @ac-2.4 @ac-2.6 @r1
  Scenario: A first sign-in against an expired invite is refused as invite expired
    Given a pending invite for "kofi.mensah@gmail.com" created at "2026-10-20T10:00:00Z"
    When Kofi signs in with Google at "2026-11-04T10:00:00Z" with verified email "kofi.mensah@gmail.com"
    Then no Candidate is created
    And the invite for "kofi.mensah@gmail.com" is expired
    And the sign-in page shows the alert "Your invite has expired" with the text "The invite for kofi.mensah@gmail.com expired on 3 November 2026. Invites last 14 days. Ask the person who runs your Eve to invite you again."

  @sad @ac-2.3 @ac-2.6 @r1
  Scenario: A first sign-in against a revoked invite is refused as revoked
    Given the invite for "kofi.mensah@gmail.com" was revoked
    When Kofi signs in with Google with verified email "kofi.mensah@gmail.com"
    Then no Candidate is created
    And the sign-in page shows the alert "Your access to Eve has ended"

  @sad @ac-2.7 @r1
  Scenario: A different Google account with the bound Candidate's email is refused as email mismatch
    Given Kofi is a Candidate bound to Google sub "google-sub-kofi-0101" who accepted an invite for "kofi.mensah@gmail.com"
    When someone signs in with Google with sub "google-sub-kofi-0555", email "kofi.mensah@gmail.com" and email verified "true"
    Then no dashboard session is created
    And no Candidate is created
    And Kofi's Candidate is still bound to Google sub "google-sub-kofi-0101"
    And the sign-in page shows the alert "Use the Google account you joined with" with the text "You signed in as kofi.mensah@gmail.com. Eve is linked to the Google account you first signed in with, even if its email has changed. Choose that account and try again."

  @sad @ac-2.8 @d3 @r1
  Scenario: A different Google account accepting a restore invite is refused as email mismatch
    Given Kofi is a revoked Candidate bound to Google sub "google-sub-kofi-0101"
    And a restore invite for "kofi.mensah@gmail.com" is pending
    When someone signs in with Google with sub "google-sub-kofi-0555" and verified email "kofi.mensah@gmail.com"
    Then no dashboard session is created
    And no Candidate is created
    And Kofi's Candidate is still revoked and bound to Google sub "google-sub-kofi-0101"
    And the restore invite for "kofi.mensah@gmail.com" stays pending
    And the sign-in page shows the alert "Use the Google account you joined with"

  @sad @ac-2.8 @d3 @r1
  Scenario: A revoked Candidate's email without a restore invite is refused for another Google account
    Given Kofi is a revoked Candidate bound to Google sub "google-sub-kofi-0101"
    And no invite is pending for "kofi.mensah@gmail.com"
    When someone signs in with Google with sub "google-sub-kofi-0555" and verified email "kofi.mensah@gmail.com"
    Then no Candidate is created
    And the sign-in page shows the alert "Use the Google account you joined with"

  @sad @ac-2.8 @d3 @r1
  Scenario: An expired restore invite does not restore the account
    Given Kofi is a revoked Candidate bound to Google sub "google-sub-kofi-0101"
    And a restore invite for "kofi.mensah@gmail.com" was created at "2026-10-26T09:00:00Z"
    When Kofi signs in with Google at "2026-11-09T09:00:00Z" with sub "google-sub-kofi-0101"
    Then Kofi's Candidate is still revoked
    And the sign-in page shows the alert "Your access to Eve has ended"

  @sad @ac-2.7
  Scenario: Another Candidate's former email does not admit a new Google account
    Given Kofi is a Candidate bound to Google sub "google-sub-kofi-0101"
    And Kofi's Google account email changed from "kofi.mensah@gmail.com" to "kofi@mensah.dev"
    When someone signs in with Google with sub "google-sub-kofi-0777" and verified email "kofi.mensah@gmail.com"
    Then no dashboard session is created
    And no Candidate is created

  @sad @ac-2.9
  Scenario: A cancelled Google sign-in creates no Candidate and consumes no invite
    Given a pending invite for "kofi.mensah@gmail.com"
    When Kofi cancels on Google's account screen
    Then no Candidate is created
    And the invite for "kofi.mensah@gmail.com" stays pending
    And the sign-in page shows "Sign-in didn't finish. Try again."

  @sad @ac-2.9 @r1
  Scenario Outline: A refused sign-in is logged with its reason code and without tokens
    Given the sign-in situation is "<situation>"
    When the sign-in is refused
    Then a refused sign-in is logged with the reason code "<reason>"
    And the log entry contains no ID token, access token, refresh token, authorization code or PKCE verifier
    And the log entry contains no email address

    Examples:
      | situation                                                  | reason           |
      | no invite for "tunde.bello@gmail.com"                      | not_invited      |
      | expired invite for "kofi.mensah@gmail.com"                 | invite_expired   |
      | Kofi's email signed in from sub "google-sub-kofi-0555"     | email_mismatch   |
      | Kofi revoked, signing in from sub "google-sub-kofi-0101"   | revoked          |
      | unverified email "kofi.mensah@gmail.com"                   | unverified_email |

  @sad @ac-2.9 @r1
  Scenario: The refusal reason reaches the sign-in page as a code, never as a token
    Given no invite exists for "tunde.bello@gmail.com"
    When Tunde's Google sign-in is refused
    Then the browser is sent to the signed-out page with the reason code "not_invited"
    And the address carries no token or authorization code

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-2.1 @r1
  Scenario Outline: An invite for a malformed address is refused
    Given Ada is signed in to the Operator console
    When Ada creates an invite for "<entered>"
    Then the email field shows "Enter an email address, like name@example.com."
    And no invite is created

    Examples:
      | entered               |
      |                       |
      | "   "                 |
      | kofi.mensah           |
      | kofi.mensah@          |
      | @gmail.com            |
      | kofi mensah@gmail.com |
      | kofi@gmail.com, wanjiru.kamau@gmail.com |

  @validation @ac-2.5 @r1
  Scenario Outline: A seat limit outside 1 to 10 or not a whole number is refused
    Given Ada is signed in to the Operator console
    And 2 seats are in use
    When Ada sets the seat limit to "<value>"
    Then the seat limit field shows "Choose a limit from 1 to 10."
    And the seat limit is still 5

    Examples:
      | value |
      | 0     |
      | 11    |
      | -1    |
      | 5.5   |
      |       |
      | five  |

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-2.3 @ac-2.4 @ac-2.6
  Scenario Outline: The 14-day invite expiry boundary
    Given a pending invite for "kofi.mensah@gmail.com" created at "2026-10-20T10:00:00Z"
    When Kofi signs in with Google at "<sign-in time>" with verified email "kofi.mensah@gmail.com"
    Then the first sign-in is "<result>"

    Examples:
      | sign-in time         | result   |
      | 2026-10-20T10:00:01Z | accepted |
      | 2026-11-03T09:59:59Z | accepted |
      | 2026-11-03T10:00:00Z | refused  |
      | 2026-11-03T10:00:01Z | refused  |

  @boundary @ac-2.3 @ac-2.4 @ac-2.5
  Scenario: An invite that expires frees its seat
    Given the seat limit is 5 and 5 seats are in use, including a pending invite for "kofi.mensah@gmail.com" created at "2026-10-20T10:00:00Z"
    When the time reaches "2026-11-03T10:00:00Z"
    Then 4 seats are in use
    And Ada can create an invite for "wanjiru.kamau@gmail.com"

  @boundary @ac-2.5 @ac-2.8 @d3 @r1
  Scenario: A revoked Candidate holds no seat and restoring needs a free one
    Given the seat limit is 5
    And 5 seats are in use and Kofi is a revoked, undeleted Candidate
    When Ada opens Kofi's row menu in the Operator console
    Then the "Restore access…" action is unavailable with the reason "All 5 seats are in use. Raise the limit or revoke an invite first."
    And no restore invite is created

  @boundary @ac-2.5 @ac-2.8 @d3 @r1
  Scenario: Restoring at one free seat uses the last seat
    Given the seat limit is 5 and 4 seats are in use
    And Kofi is a revoked, undeleted Candidate
    When Ada restores access for "kofi.mensah@gmail.com"
    Then a restore invite is pending
    And 5 seats are in use
    And creating an invite for "wanjiru.kamau@gmail.com" is refused with "All 5 seats are in use. Raise the limit or revoke an invite first."

  @boundary @ac-2.5
  Scenario: The default seat limit is 5
    Given a freshly migrated installation
    When Ada opens the seats setting in the Operator console
    Then the seat limit shows 5

  @boundary @ac-2.5
  Scenario Outline: Seats count active Candidates and pending invites, including the Operator
    Given the installation has <active> active Candidates including Ada, <pending> pending invites, <revoked> revoked Candidates and <expired> expired invites
    When Ada opens the seats setting in the Operator console
    Then <used> seats are shown in use

    Examples:
      | active | pending | revoked | expired | used |
      | 1      | 0       | 0       | 0       | 1    |
      | 2      | 2       | 0       | 0       | 4    |
      | 3      | 1       | 2       | 3       | 4    |

  @boundary @ac-2.5
  Scenario Outline: Creating an invite at, below and above the seat limit
    Given the seat limit is <limit>
    And <used> seats are in use
    When Ada creates an invite for "wanjiru.kamau@gmail.com"
    Then the invite is "<result>"

    Examples:
      | limit | used | result  |
      | 5     | 4    | created |
      | 5     | 5    | refused |
      | 10    | 9    | created |
      | 10    | 10   | refused |
      | 1     | 1    | refused |

  @boundary @ac-2.5 @r1
  Scenario: An invite refused at the limit says the seats are full
    Given the seat limit is 5 and 5 seats are in use
    When Ada creates an invite for "wanjiru.kamau@gmail.com"
    Then the invite is refused with "All 5 seats are in use. Raise the limit or revoke an invite first."
    And no invite is created

  @boundary @ac-2.5
  Scenario Outline: Setting the seat limit relative to current use
    Given 4 seats are in use
    When Ada sets the seat limit to <value>
    Then the change is "<result>"

    Examples:
      | value | result   |
      | 10    | accepted |
      | 4     | accepted |
      | 3     | refused  |
      | 1     | refused  |

  @boundary @ac-2.5 @r1
  Scenario: Lowering the seat limit below current use names the seats in use
    Given 4 seats are in use and the seat limit is 5
    When Ada sets the seat limit to 3
    Then the change is refused with "4 seats are in use. Revoke access or invites before lowering the limit to 3."
    And the seat limit is still 5

  @boundary @ac-2.5
  Scenario: A seat limit of 1 leaves only the Operator
    Given only Ada's Candidate is active and no invite is pending
    When Ada sets the seat limit to 1
    Then the seat limit is 1
    And creating any invite is refused

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-2.11
  Scenario: The Operator cannot revoke their own access
    Given Ada is signed in to the Operator console
    When Ada attempts to revoke her own access
    Then the action is refused
    And Ada's Candidate state is still "active"
    And Ada's session is unchanged

  @permission @ac-2.1 @ac-7.1
  Scenario Outline: A non-Operator Candidate cannot manage invites or seats
    Given Kofi is an active Candidate signed in to the dashboard
    When Kofi attempts to "<action>"
    Then the request returns "404"
    And no invite, seat or Candidate state changes

    Examples:
      | action                                       |
      | create an invite for "tunde.bello@gmail.com" |
      | revoke the invite for "wanjiru.kamau@gmail.com" |
      | revoke Ada's access                          |
      | set the seat limit to 10                     |
      | list invites                                 |

  @permission @ac-2.1
  Scenario: An unauthenticated request cannot create an invite
    Given the request is not authenticated
    When the request attempts to create an invite for "tunde.bello@gmail.com"
    Then the request is refused
    And no invite is created

  @permission @ac-2.9
  Scenario: A pending invite alone opens no dashboard data
    Given a pending invite for "kofi.mensah@gmail.com"
    And Kofi has not signed in
    When a request without a session asks for the Job Preferences of the invitee
    Then the request is refused
    And no data is returned

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-2.1 @r1
  Scenario Outline: An invite for an address with an active invite or active Candidate is refused, saying which
    Given Ada is signed in to the Operator console
    And "kofi.mensah@gmail.com" has <existing>
    When Ada creates an invite for "<entered>"
    Then the email field shows "<message>"
    And the number of invites for "kofi.mensah@gmail.com" is unchanged

    Examples:
      | existing                                     | entered                 | message                                                                  |
      | a pending invite expiring on 3 November 2026 | kofi.mensah@gmail.com   | kofi.mensah@gmail.com already has a pending invite. It expires on 3 November 2026. |
      | a pending invite expiring on 3 November 2026 | KOFI.Mensah@gmail.com   | kofi.mensah@gmail.com already has a pending invite. It expires on 3 November 2026. |
      | an active Candidate                          | kofi.mensah@gmail.com   | kofi.mensah@gmail.com already uses Eve.                                  |
      | an active Candidate                          |  kofi.mensah@gmail.com  | kofi.mensah@gmail.com already uses Eve.                                  |

  @duplicate @ac-2.1 @r1
  Scenario: An invite for the Operator's own address is refused as an active Candidate
    Given Ada is signed in to the Operator console
    When Ada creates an invite for "ada.okafor@gmail.com"
    Then the email field shows "ada.okafor@gmail.com already uses Eve."

  @duplicate @ac-2.8 @d3 @r1
  Scenario: A revoked, undeleted Candidate's row offers restore instead of a fresh invite
    Given Kofi is a revoked Candidate whose data was not deleted
    When Ada opens Kofi's row menu in the Operator console
    Then the "Restore access…" action is available
    And the "Invite again" action is unavailable

  @duplicate @ac-2.8 @d3 @r1
  Scenario: Restoring twice keeps one pending restore invite
    Given a restore invite for "kofi.mensah@gmail.com" is pending
    When Ada attempts to restore access for "kofi.mensah@gmail.com" again
    Then the email field shows "kofi.mensah@gmail.com already has a pending invite. It expires on 9 November 2026."
    And exactly one restore invite is pending for "kofi.mensah@gmail.com"

  @duplicate @ac-2.6
  Scenario: A consumed invite cannot admit a second Google account
    Given Kofi accepted the invite for "kofi.mensah@gmail.com" with sub "google-sub-kofi-0101"
    When someone signs in with Google with sub "google-sub-kofi-0555" and verified email "kofi.mensah@gmail.com"
    Then no Candidate is created
    And exactly one Candidate exists for "kofi.mensah@gmail.com"

  @duplicate @ac-2.6
  Scenario: Signing in again after acceptance creates no second Candidate
    Given Kofi accepted the invite for "kofi.mensah@gmail.com" with sub "google-sub-kofi-0101"
    When Kofi signs out and signs in with Google with sub "google-sub-kofi-0101"
    Then exactly one Candidate is bound to Google sub "google-sub-kofi-0101"

  @duplicate @ac-2.3
  Scenario: Revoking an already revoked invite changes nothing
    Given the invite for "kofi.mensah@gmail.com" was revoked at "2026-10-21T09:00:00Z"
    When Ada revokes the invite for "kofi.mensah@gmail.com" again
    Then the invite for "kofi.mensah@gmail.com" is revoked with revocation time "2026-10-21T09:00:00Z"
    And the seats in use are unchanged

  @duplicate @ac-2.3
  Scenario: A consumed invite cannot be revoked; the Candidate's access is revoked instead
    Given Kofi accepted the invite for "kofi.mensah@gmail.com"
    When Ada opens the entry for "kofi.mensah@gmail.com" in the Operator console
    Then the revoke-invite action is unavailable
    And the revoke-access action is available

  @duplicate @ac-2.11
  Scenario: Revoking a Candidate twice changes nothing
    Given Kofi's access was revoked at "2026-10-25T12:00:00Z"
    When Ada revokes Kofi's access again
    Then Kofi's Candidate state is "revoked" with revocation time "2026-10-25T12:00:00Z"

  @duplicate @ac-2.6 @ac-12.12
  Scenario: Re-inviting a deleted Candidate's email creates a new, empty Candidate
    Given Kofi's Candidate for "kofi.mensah@gmail.com" was revoked and deleted
    And Ada created a new invite for "kofi.mensah@gmail.com"
    When Kofi signs in with Google with sub "google-sub-kofi-0101" and verified email "kofi.mensah@gmail.com"
    Then a new Candidate is created and bound to Google sub "google-sub-kofi-0101"
    And the new Candidate has no Career Profile, Approved Answers, Applications or Job Preferences
    And the new Candidate opens onboarding step 1

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-2.1 @ac-2.10
  Scenario: The invite list is empty right after migration
    Given a freshly migrated installation
    When Ada opens the invites list in the Operator console
    Then the invites list shows no invites
    And the console shows 1 of 5 seats in use
    And the create-invite action is available

  @empty-state @ac-2.6 @r1
  Scenario: With no invites, only the Operator can sign in
    Given a freshly migrated installation with no invites
    When Kofi signs in with Google with verified email "kofi.mensah@gmail.com"
    Then no Candidate is created
    And the sign-in page shows the alert "This Google account isn't invited"

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-2.5
  Scenario: Two invites created at once for the last seat yield exactly one invite
    Given the seat limit is 5 and 4 seats are in use
    When Ada creates an invite for "kofi.mensah@gmail.com" and, at the same instant, an invite for "wanjiru.kamau@gmail.com"
    Then exactly one of the two invites is created
    And the other is refused with "All 5 seats are in use. Raise the limit or revoke an invite first."
    And 5 seats are in use

  @concurrent @ac-2.1
  Scenario: Two invites created at once for the same address yield exactly one invite
    Given Ada is signed in to the Operator console in 2 browser tabs
    When Ada creates an invite for "kofi.mensah@gmail.com" in both tabs at the same instant
    Then exactly one pending invite for "kofi.mensah@gmail.com" exists
    And the other request is refused with "kofi.mensah@gmail.com already has a pending invite. It expires on 3 November 2026."

  @concurrent @ac-2.6
  Scenario: Two simultaneous first sign-ins against the same invite create one Candidate
    Given a pending invite for "kofi.mensah@gmail.com", the last seat in use at the seat limit of 5
    When two Google accounts with subs "google-sub-kofi-0101" and "google-sub-kofi-0555", both with verified email "kofi.mensah@gmail.com", complete first sign-in at the same instant
    Then exactly one Candidate exists for "kofi.mensah@gmail.com"
    And it is bound to exactly one of the two subs
    And the other sign-in is refused with no session created
    And 5 seats are in use

  @concurrent @ac-2.3 @ac-2.6
  Scenario: Acceptance racing a revoke of the same invite ends in one consistent state
    Given a pending invite for "kofi.mensah@gmail.com"
    When Kofi completes first sign-in and Ada revokes the invite at the same instant
    Then either the invite is consumed and Kofi is an active Candidate, or the invite is revoked and no Candidate exists
    And when the invite is revoked, Kofi has no dashboard session

  @concurrent @ac-2.5 @ac-2.6
  Scenario: Acceptance racing a seat limit change keeps seats within the limit
    Given the seat limit is 5 and 5 seats are in use, including a pending invite for "kofi.mensah@gmail.com"
    When Kofi completes first sign-in and Ada sets the seat limit to 4 at the same instant
    Then Kofi's sign-in is accepted
    And the seat limit change is refused with "5 seats are in use. Revoke access or invites before lowering the limit to 4."

  @concurrent @ac-2.8 @d3 @r1
  Scenario: The same sub racing two restore sign-ins restores the account once
    Given Kofi is a revoked Candidate bound to Google sub "google-sub-kofi-0101"
    And a restore invite for "kofi.mensah@gmail.com" is pending
    When Kofi completes sign-in with sub "google-sub-kofi-0101" in 2 browsers at the same instant
    Then Kofi's Candidate is active
    And the restore invite is consumed once
    And no new Candidate is created

  @concurrent @manual @ac-2.11
  Scenario: A request in flight when access is revoked does not extend the session
    Given Kofi is an active Candidate with a long-running Career Profile edit request in flight
    When Ada revokes Kofi's access while that request is processing
    Then by 1 minute after the revocation Kofi has no valid session
    And no later request from Kofi's browser returns Kofi's data

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   74 scenarios/outlines (73 automated, 1 @manual); 32 tagged @r1
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              None
# ─────────────────────────────────────────────────────────────────────
