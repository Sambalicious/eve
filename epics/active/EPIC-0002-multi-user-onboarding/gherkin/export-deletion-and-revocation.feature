# Revision r4 (2026-10-21)
# Revision r3 (2026-10-21)
# Revision r2 (2026-10-21)
# Source: EPIC-0002 prd.r4.md — User stories 1, 9 and 10; Acceptance criteria 12.1–12.13 (with 2.3, 2.5, 2.8,
#   2.11–2.13, 3.2, 7.4, 7.5, 7.8, 9.3)
# AC IDs are <section>.<position> in prd.r4.md's acceptance criteria (12.3 = third bullet of section 12).
# Personas:
#   Operator: Ada Okafor, Google sub "google-sub-ada-0001", verified email "ada.okafor@gmail.com".
#   Invitee:  Kofi Mensah, Google sub "google-sub-kofi-0101", verified email "kofi.mensah@gmail.com".
#   Invitee:  Wanjiru Kamau, Google sub "google-sub-wanjiru-0202", verified email "wanjiru.kamau@gmail.com".
# Scenarios assert the refusal, the named reason and unchanged state, not full message strings (GAP-D1).
# r1: prd.r1.md AC 2 (D3 restore, queued email discard), AC 12 (X1 deletion job, export layout,
#     anonymised audit and spend, requisition records removed), A1 (running AI requests finish) and
#     architecture.r1.md deletion and export sections.
# r2 (AC 12.7): export and deletion cover the built slice 5 and slice 6 data. Submission state, evidence and
#   Blocked reason are exported with each Application; outbox rows are deleted and never exported.
#   (r3, owner 2026-10-21) prd.r4.md D14: evidence is names only. The export lists evidence file names and holds no
#   evidence file; deletion removes the names. Files on the browser tmpfs are lost on restart. Export, deletion and the end-to-end check are EPIC-0002 slice G.
# Slice tags name the slice whose per-Candidate behaviour a scenario needs: @slice-D spend entries (EPIC-0001
#   slice 7, built per Candidate), @slice-E submission jobs, @slice-F the deletion confirmation email.
# r2 alignment (architecture.r2.md): the deletion confirmation (E8) ships in slice G. It does not use the
#   outbox; the deletion job sends it after taking a band 1 slot from slice F's cap, so it needs slice F
#   and keeps @slice-F. Revocation and deletion mark the Candidate's unsent outbox rows "discarded".
# r3 (prd.r4.md AC 12.8, R3-4; architecture.r4.md "Slice 7 data in G"): export adds outcomes.json,
#   minimal-records.json and spend.json (the Candidate's own spend entries by month and category). Account
#   deletion removes Outcomes and minimal records. The built per-Application "delete detailed records"
#   stays beside account deletion for every Candidate: it keeps a minimal record that blocks re-application,
#   while account deletion removes minimal records too.

Feature: Data export, account deletion and revocation
  As a Candidate
  I want to export all my data and delete my account, and as the Operator to revoke access without losing data
  So that a Candidate can leave with their records and nothing of theirs stays on the server longer than stated

  Background:
    Given the multi-Candidate migration has run and Ada is the Operator
    And Kofi is an active Candidate who has completed onboarding
    And Wanjiru is an active Candidate who has completed onboarding
    And Kofi has Career Profile versions 1 and 2, 12 Approved Answers, salary answers, Job Preferences, contact details, 3 existing applications, 7 Applications with Eligibility results, Match evidence and Outcomes, the resume "kofi-mensah-resume.pdf" and 14 Tailored Document files

  # ── Export: happy path ──────────────────────────────────────

  @happy @ac-12.1
  Scenario: A Candidate requests an export and receives one ZIP
    Given Kofi is signed in to the dashboard
    When Kofi requests a data export
    Then one ZIP file is generated for Kofi
    And Kofi can download it from the dashboard

  @happy @ac-12.1 @r1
  Scenario Outline: export.json contains every core Candidate record
    Given Kofi is signed in to the dashboard
    When Kofi requests a data export and opens "export.json" in the ZIP
    Then "export.json" contains all of Kofi's "<record kind>" records

    Examples:
      | record kind             |
      | Career Profile version  |
      | Approved Answer         |
      | salary answer           |
      | Job Preferences         |
      | contact details         |
      | existing application    |
      | Application             |
      | Eligibility result      |
      | Match evidence          |
      | Outcome                 |

  @happy @ac-12.9 @slice-B @r4
  Scenario: The export holds the saved title keyword and role family tiers in every preferences version
    Given Kofi saved preferences version 3 with title keyword "react" and "mobile" set to "excluded"
    And Kofi saved preferences version 4 with no title keyword and "mobile" in tier 2
    When Kofi requests a data export
    Then the preferences versions file holds version 3 with title keyword "react" and all nine family tiers including "mobile" "excluded"
    And it holds version 4 with no title keyword and "mobile" in tier 2

  @permission @ac-12.9 @ac-6.11 @r4
  Scenario: The export holds no access request, even one the Candidate sent as a visitor
    Given "kofi.mensah@gmail.com" sent an access request with the note "Saw the demo at DevFest" before Kofi was invited
    And EPIC-0003 stores 3 other access requests
    When Kofi requests a data export
    Then no file in the ZIP contains "Saw the demo at DevFest"
    And no file in the ZIP holds an access request, its status or a count of access requests

  @happy @ac-12.9 @r4
  Scenario: Account deletion leaves access requests to EPIC-0003's retention
    Given "kofi.mensah@gmail.com" sent an access request on "2026-10-25" before Kofi was invited
    When Kofi deletes his account and deletion completes
    Then the access request from "2026-10-25" is still stored
    And it is deleted by EPIC-0003's retention job 90 days after it was sent

  @happy @ac-12.1 @ac-12.10 @r1
  Scenario Outline: The export holds one JSON file per additional area
    Given Kofi is signed in to the dashboard
    When Kofi requests a data export
    Then the ZIP holds one JSON file containing all of Kofi's "<area>" records

    Examples:
      | area                        |
      | Job Source selections       |
      | consent acceptances         |
      | AI terms approvals          |
      | onboarding progress         |
      | Activation Gate state       |
      | preferences versions        |
      | audit entries about Kofi    |

  @happy @ac-12.1 @ac-12.10 @r1
  Scenario: The export ZIP includes a README.txt naming each file
    Given Kofi is signed in to the dashboard
    When Kofi requests a data export
    Then the ZIP contains "README.txt"
    And "README.txt" names "export.json", every per-area JSON file, the resume and every Tailored Document file in the ZIP
    And every file in the ZIP is named in "README.txt"

  @happy @ac-12.1
  Scenario: The export contains the resume and every Tailored Document file unchanged
    Given "kofi-mensah-resume.pdf" has SHA-256 "4b1e9c7a2d5f8e0b3c6a9d2f5e8b1c4a7d0e3f6b9c2a5d8e1f4b7c0a3d6e9f2b"
    And each of Kofi's 14 Tailored Document files has a recorded SHA-256
    When Kofi requests a data export
    Then the ZIP contains "kofi-mensah-resume.pdf" with SHA-256 "4b1e9c7a2d5f8e0b3c6a9d2f5e8b1c4a7d0e3f6b9c2a5d8e1f4b7c0a3d6e9f2b"
    And the ZIP contains all 14 Tailored Document files with their recorded SHA-256 values

  @happy @ac-6.1 @ac-12.1
  Scenario: The export contains no other Candidate's data
    Given Wanjiru has Approved Answer "notice period" set to "Four weeks, negotiable" and the resume "wanjiru-kamau-resume.pdf"
    And Ada has the Application for requisition "R-1042" at "Acme Payments"
    When Kofi requests a data export
    Then the ZIP contains no row, file or field owned by Wanjiru or Ada
    And the ZIP does not contain "Four weeks, negotiable", "wanjiru-kamau-resume.pdf", "R-1042" or "Acme Payments"

  @happy @ac-12.1
  Scenario: An export stays available for 24 hours behind sign-in
    Given Kofi requested a data export at "2026-11-03T09:00:00Z"
    And Kofi is signed in to the dashboard
    When Kofi downloads the export at "2026-11-04T08:59:00Z"
    Then the ZIP is returned

  @happy @ac-12.1
  Scenario: An export reflects the data at the time of the request
    Given Kofi requested a data export at "2026-11-03T09:00:00Z"
    And Kofi approved Career Profile version 3 at "2026-11-03T10:00:00Z"
    When Kofi requests a new data export at "2026-11-03T11:00:00Z"
    Then the new ZIP contains Career Profile version 3
    And the export from "2026-11-03T09:00:00Z" contains versions 1 and 2 only

  @happy @ac-12.7 @r2
  Scenario Outline: Each exported Application carries its built submission fields
    Given Kofi's Application for requisition "<requisition>" has submission state "<state>"
    And Kofi is signed in to the dashboard
    When Kofi requests a data export and opens "export.json" in the ZIP
    Then that Application's entry holds its submission state "<state>", submission kind, attempt number and evidence
    And it holds its Blocked reason and detail when it has one

    Examples:
      | requisition | state     |
      | BE-771      | confirmed |
      | BE-802      | blocked   |
      | BE-805      | uncertain |
      | BE-810      | manual    |

  @happy @ac-12.8 @r3
  Scenario: The export holds every Outcome
    Given Kofi has recorded Outcomes "interview_invitation" and "rejection" on his Application for requisition "HB-77"
    When Kofi requests a data export
    Then "outcomes.json" in the ZIP holds both Outcomes with their type, source and timestamps
    And "README.txt" names "outcomes.json"

  @happy @ac-12.8 @r3
  Scenario: The export holds every minimal record with its kept fields
    Given Kofi deleted the detailed records of his Application at "Hubtel" for requisition "HB-80" on "2026-10-25" with final status "rejection"
    When Kofi requests a data export
    Then "minimal-records.json" holds the record with company "Hubtel", its application URL, requisition ID "HB-80", its date, deletion date "2026-10-25" and final status "rejection"
    And it holds no document, answer or Outcome of that Application

  @happy @ac-12.8 @r3
  Scenario: The export holds the Candidate's own spend entries by month and category only
    Given Kofi's spend entries are "USD 0.06" ai in October 2026 and "USD 1.20" ai plus "USD 0.10" browser in November 2026
    And the November 2026 shared hosting entry is "USD 6.00"
    When Kofi requests a data export
    Then "spend.json" holds Kofi's entries grouped as October 2026 ai "USD 0.06", November 2026 ai "USD 1.20" and browser "USD 0.10"
    And it holds no shared entry, global total or other Candidate's spend

  @empty-state @ac-12.8 @r3
  Scenario: An export for a Candidate with no Outcomes, minimal records or spend holds empty files
    Given Wanjiru has finished onboarding with no Outcome, no minimal record and no spend entry
    When Wanjiru requests a data export
    Then "outcomes.json", "minimal-records.json" and "spend.json" each hold an empty list

  # (r3, owner 2026-10-21) D14: names only.
  @happy @ac-12.7 @r2 @r3
  Scenario: The export lists every submission evidence file name
    Given Kofi's submission events name 4 evidence files
    And Kofi is signed in to the dashboard
    When Kofi requests a data export
    Then the export lists all 4 evidence file names with their submission events
    And the ZIP holds no evidence file

  @sad @ac-12.7 @r2
  Scenario: Outbox rows are never exported
    Given Kofi has 3 notification outbox rows of kinds "confirmed", "blocked" and "daily_summary"
    And Kofi is signed in to the dashboard
    When Kofi requests a data export
    Then no file in the ZIP holds an outbox row, its status, attempts or last error
    And "README.txt" names no outbox file

  @happy @ac-12.7 @r2
  Scenario Outline: Deletion removes the built slice 5 and slice 6 records
    Given Kofi has at least one "<record kind>" record
    And Kofi has deleted his account
    When the deletion completes
    Then no "<record kind>" record owned by Kofi exists

    Examples:
      | record kind               |
      | submission event          |
      | evidence file name        |
      | application form read     |
      | per-day cap count         |
      | notification outbox row   |
      | automatic submission switch |

    @r3
    Examples: Built slice 7 records
      | record kind               |
      | Outcome                   |
      | minimal record            |

  @happy @ac-12.8 @r3
  Scenario: Per-Application deletion keeps a minimal record, account deletion removes it
    Given Kofi deleted the detailed records of his Application for requisition "HB-80"
    And Kofi has a minimal record for "HB-80"
    When Kofi deletes his account and the deletion completes
    Then no minimal record for "HB-80" owned by Kofi exists
    And no Outcome owned by Kofi exists

  @happy @ac-12.8 @r3
  Scenario: Per-Application deletion stays available beside account deletion
    Given Kofi has an Application for requisition "HB-77" with Tailored Documents and an Outcome
    When Kofi deletes the detailed records of the Application for "HB-77"
    Then Kofi's account is still active
    And Kofi has a minimal record for "HB-77" that blocks a second Application for it

  @sad @ac-12.8 @r3
  Scenario: Deleting an invitee leaves another Candidate's minimal records and Outcomes on the same posting
    Given Kofi and Wanjiru each have a minimal record for Paystack requisition "PSK-2291"
    And Wanjiru has an Outcome on another Application
    When Kofi's deletion completes
    Then Wanjiru's minimal record for "PSK-2291" and her Outcome are unchanged

  @sad @ac-6.6 @ac-12.7 @r2
  Scenario: Deleting an invitee leaves the Operator's built submission and outbox records untouched
    Given Ada has 4 submission events, 2 per-day cap counts and 3 outbox rows
    When Kofi's deletion completes
    Then Ada still has 4 submission events, 2 per-day cap counts and 3 outbox rows

  # (r3, owner 2026-10-21) D14: names only.
  @empty-state @ac-12.7 @r2 @r3
  Scenario: An export for a Candidate with no submissions lists no evidence file names
    Given Wanjiru has finished onboarding and has no Application with a submission attempt
    And Wanjiru is signed in to the dashboard
    When Wanjiru requests a data export
    Then the export lists no evidence file name
    And "README.txt" lists the evidence area as empty

  # ── Deletion: happy path ────────────────────────────────────

  @happy @ac-12.2
  Scenario: A Candidate deletes their account after typing their email to confirm
    Given Kofi is signed in to the dashboard
    When Kofi asks to delete his account and types "kofi.mensah@gmail.com" to confirm
    Then Kofi's account deletion starts
    And Kofi is signed out

  @happy @ac-12.2 @ac-12.6
  Scenario Outline: Deletion removes every row Kofi owns
    Given Kofi has deleted his account
    When the deletion completes
    Then no "<record kind>" record owned by Kofi exists

    Examples:
      | record kind             |
      | Candidate               |
      | Career Profile version  |
      | resume upload           |
      | Approved Answer         |
      | salary answer           |
      | Job Preferences         |
      | contact details         |
      | existing application    |
      | Job Source selection    |
      | Eligibility result      |
      | Match evidence          |
      | Application             |
      | Tailored Document       |
      | Outcome                 |
      | AI call                 |
      | pause state             |
      | Activation Gate state   |
      | onboarding progress     |
      | consent record          |
      | AI provider approval    |
      | session                 |
      | data export             |

    @r1
    Examples: Records removed by r1 (AC 12, X1)
      | record kind                  |
      | minimal requisition record   |
      | queued email                 |

  @happy @ac-6.4 @ac-12.2
  Scenario: Deletion removes every stored file Kofi owns
    Given Kofi has deleted his account
    When the deletion completes
    Then Kofi's per-Candidate storage location holds no files
    And "kofi-mensah-resume.pdf" and Kofi's 14 Tailored Document files cannot be read from the server's live storage

  @happy @ac-12.2 @ac-12.6 @slice-D
  Scenario: Spend entries are kept with the Candidate ID replaced by "deleted"
    Given Kofi's spend entries for November 2026 total USD 3.40
    And the month's total spend across all entries is USD 21.75
    When Kofi's deletion completes
    Then the spend entries totalling USD 3.40 remain with the Candidate ID "deleted"
    And the month's total spend is still USD 21.75
    And no spend entry carries Kofi's Candidate ID

  @happy @ac-2.5 @ac-12.2
  Scenario: Deletion frees the seat
    Given the seat limit is 5
    And Ada, Kofi, Wanjiru and 2 pending invites use 5 seats
    When Kofi's deletion completes
    Then 4 seats are in use
    And Ada can create an invite for "amara.obi@gmail.com"

  @happy @ac-7.5 @ac-12.2 @ac-12.6 @r1
  Scenario: Audit entries about the deleted Candidate are kept anonymised
    Given the audit log holds 4 entries about Kofi, including Ada's ceiling change from USD 5.00 to USD 8.00
    When Kofi's deletion completes
    Then the 4 audit entries remain with the Candidate ID replaced by "deleted"
    And their values are limited to Operator console fields
    And no audit entry carries Kofi's Candidate ID or email

  @happy @ac-12.2 @ac-12.6 @r1
  Scenario: No row anywhere holds the deleted Candidate's ID or email after deletion
    When Kofi's deletion job finishes and the confirmation email is sent
    Then no database row contains Kofi's Candidate ID or "kofi.mensah@gmail.com"
    And the only traces are spend and audit rows marked "deleted"

  @happy @ac-12.3 @ac-12.4 @slice-F @r1
  Scenario: Deletion completes within 1 hour and sends one band 1 confirmation email
    Given Kofi confirmed deletion at "2026-11-03T09:00:00Z"
    When the deletion runs
    Then the deletion is complete by "2026-11-03T10:00:00Z"
    And exactly one band 1 deletion confirmation email is sent to "kofi.mensah@gmail.com"
    And the email says Kofi deleted the account
    And the email names no company, role, requisition or Career Profile content

  @happy @ac-12.3 @ac-12.4 @r1
  Scenario: The deletion job record holds only the address, request time and job ID
    When Kofi confirms deletion at "2026-11-03T09:00:00Z"
    Then a deletion job record holds "kofi.mensah@gmail.com", the request time "2026-11-03T09:00:00Z" and a job ID
    And the deletion job record holds no Candidate ID and no other Candidate data

  @happy @ac-12.3 @ac-12.4 @slice-F @r1
  Scenario: The deletion job erases the address once the confirmation is sent
    Given Kofi's deletion job record holds "kofi.mensah@gmail.com"
    When Kofi's data is removed and the confirmation email is sent
    Then the deletion job record no longer holds "kofi.mensah@gmail.com"

  @happy @ac-3.2 @ac-7.10 @ac-12.4
  Scenario Outline: The 30-day backup retention is disclosed before deletion
    Given Kofi is signed in to the dashboard
    When Kofi opens "<place>"
    Then it states that deleted data remains in off-box server backups for up to 30 days

    Examples:
      | place                              |
      | onboarding step 1                  |
      | the Privacy page                   |
      | the account deletion confirmation  |

  @happy @ac-12.4
  Scenario: Deleted data leaves off-box backups once they age out
    Given Kofi's deletion completed on "2026-11-03"
    And off-box backups taken on or before "2026-11-03" contain Kofi's data
    When the backup retention job runs on "2026-12-04"
    Then no off-box backup contains Kofi's data

  @happy @ac-7.4 @ac-12.5 @ac-12.11 @r1
  Scenario: The Operator deletes a revoked Candidate's data by typing that Candidate's email
    Given Ada has revoked Kofi's access
    And Ada is signed in to the Operator console
    When Ada deletes Kofi's data and types "kofi.mensah@gmail.com" to confirm
    Then Kofi's deletion completes within 1 hour
    And no row or file owned by Kofi exists
    And Kofi's spend entries remain with the Candidate ID "deleted"

  @happy @ac-12.5 @ac-12.11 @slice-F @r1
  Scenario: A Candidate deleted by the Operator receives the confirmation saying the Operator deleted it
    Given Ada has revoked Kofi's access
    When Ada deletes Kofi's data and the deletion completes
    Then exactly one band 1 deletion confirmation email is sent to "kofi.mensah@gmail.com"
    And the email says the Operator deleted the account

  @validation @ac-12.5 @ac-12.11 @r1
  Scenario: The Operator's deletion is refused when the typed email is not the revoked Candidate's
    Given Ada has revoked Kofi's access
    When Ada deletes Kofi's data and types "ada.okafor@gmail.com" to confirm
    Then the deletion is refused with a message saying the email does not match
    And Kofi's data still exists

  @happy @ac-7.5 @ac-12.11
  Scenario: The Operator's deletion of a Candidate is written to the audit log
    Given Ada has revoked Kofi's access
    When Ada deletes Kofi's data
    Then the audit log records the action "delete Candidate data", Kofi's Candidate ID and the time
    And the audit entry contains no career data

  @happy @ac-12.12
  Scenario: Re-inviting a deleted Candidate's email creates a new, empty Candidate
    Given Kofi's deletion has completed
    And Ada creates an invite for "kofi.mensah@gmail.com"
    When a Google account with verified email "kofi.mensah@gmail.com" signs in for the first time
    Then a new Candidate is created with a Candidate ID different from Kofi's former ID
    And the new Candidate opens the onboarding wizard at step 1
    And the new Candidate has no Career Profile, Approved Answers, Applications, Job Preferences or files

  # ── Revocation: happy path ──────────────────────────────────

  @happy @ac-2.11
  Scenario: Revoking a Candidate ends sessions and refuses the next sign-in
    Given Kofi is signed in to the dashboard in 2 browsers
    When Ada revokes Kofi's access at "2026-11-03T09:00:00Z"
    Then both of Kofi's sessions end by "2026-11-03T09:01:00Z"
    And Kofi's next sign-in with Google sub "google-sub-kofi-0101" is refused

  @happy @ac-2.11 @ac-12.11
  Scenario: Revocation keeps the Candidate's data until it is deleted
    When Ada revokes Kofi's access
    Then Kofi's Career Profile, Approved Answers, Applications, Tailored Documents and files still exist
    And Kofi's seat is released
    And the Operator console shows Kofi as "revoked"

  @happy @ac-2.11 @ac-2.12 @slice-E
  Scenario Outline: A revoked Candidate's queued jobs stop within 1 minute
    Given Kofi has a queued "<job>" job
    When Ada revokes Kofi's access at "2026-11-03T09:00:00Z"
    Then Kofi's "<job>" job does not run after "2026-11-03T09:01:00Z"
    And no Application of Kofi's changes state after "2026-11-03T09:01:00Z"

    Examples:
      | job                  |
      | discovery evaluation |
      | document generation  |
      | submission           |

  @happy @ac-2.11 @ac-2.12 @slice-E
  Scenario: A revoked Candidate is excluded from the next discovery run
    Given Ada has revoked Kofi's access
    When the shared discovery fetch runs at 07:00 UTC
    Then no posting is evaluated for Kofi
    And no Application is created for Kofi

  @happy @ac-2.11 @ac-2.13 @slice-F @r1
  Scenario: Revocation discards the Candidate's queued unsent emails
    Given Kofi has 1 blocked email and 1 daily summary queued and unsent
    When Ada revokes Kofi's access
    Then both emails are marked discarded
    And neither email is sent later

  @happy @ac-2.11 @ac-2.12 @r1
  Scenario: AI requests already running at revocation finish and no new request starts
    Given a document generation AI request for Kofi is running
    When Ada revokes Kofi's access at "2026-11-03T09:00:00Z"
    Then the running request finishes
    And no new AI request for Kofi starts after "2026-11-03T09:00:00Z"

  @happy @ac-2.3 @ac-12.12 @r1
  Scenario: Re-inviting a revoked, undeleted Candidate restores the same account for the same Google sub
    Given Ada has revoked Kofi's access and Kofi's data was not deleted
    And a seat is free
    And Ada creates an invite for "kofi.mensah@gmail.com"
    When a Google account with sub "google-sub-kofi-0101" and verified email "kofi.mensah@gmail.com" signs in
    Then Kofi's existing Candidate becomes active with the same Candidate ID
    And Kofi's Career Profile, Approved Answers, Applications, Job Preferences, approvals and onboarding progress are unchanged
    And the invite is consumed

  @happy @ac-2.3 @ac-10.3 @slice-E @r1
  Scenario: A restored Candidate's queued work stays paused until the pauses are lifted
    Given Ada restored Kofi's account by re-invite
    And Kofi has 2 postings queued for submission
    When the submission queue runs
    Then no submission is made for Kofi
    And Kofi's dashboard shows the Operator pause, which only Ada can lift

  @sad @ac-2.3 @r1
  Scenario: A different Google account accepting a restore invite is refused as email mismatch
    Given Ada has revoked Kofi's access and Kofi's data was not deleted
    And Ada creates an invite for "kofi.mensah@gmail.com"
    When a Google account with sub "google-sub-impostor-9999" and verified email "kofi.mensah@gmail.com" signs in
    Then the sign-in is refused with the reason "email mismatch"
    And the invite stays pending
    And Kofi's Candidate stays revoked

  @boundary @ac-2.5 @r1
  Scenario: Restoring a revoked Candidate needs a free seat
    Given Ada has revoked Kofi's access and Kofi's data was not deleted
    And the seat limit is 5 and 5 seats are in use
    When Ada creates an invite for "kofi.mensah@gmail.com"
    Then the invite is refused because the seat limit is reached

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-12.1
  Scenario: An export older than 24 hours is no longer available
    Given Kofi requested a data export at "2026-11-03T09:00:00Z"
    And Kofi is signed in to the dashboard
    When Kofi tries to download that export at "2026-11-04T09:00:01Z"
    Then the export is unavailable
    And Kofi can request a new export

  @sad @ac-12.2
  Scenario: Deletion is refused when the typed email does not match
    Given Kofi is signed in to the dashboard
    When Kofi asks to delete his account and types "kofi.mensah@gmial.com" to confirm
    Then the deletion is refused with a message saying the email does not match
    And Kofi's account and data are unchanged

  @sad @ac-12.2 @slice-E
  Scenario: Deletion during a running submission stops the job without a later submission
    Given Kofi's submission for requisition "BE-771" is in progress in the browser
    When Kofi confirms deletion of his account
    Then no further submission attempt starts for Kofi
    And no Application, document or Outcome of Kofi's remains after the deletion completes

  @sad @ac-12.3 @ac-12.4 @slice-F @r1
  Scenario: A failed confirmation email is retried without undoing or repeating the deletion
    Given Gmail SMTP refuses the send
    When Kofi's deletion completes
    Then no row or file owned by Kofi exists
    And the deletion runs exactly once
    And the confirmation send is retried with backoff

  @sad @ac-12.3 @ac-12.4 @slice-F @r1
  Scenario: After 24 hours of failed sends the address is erased anyway
    Given Kofi's deletion finished at "2026-11-03T09:30:00Z"
    And every confirmation send has failed since then
    When the retry window ends at "2026-11-04T09:30:00Z"
    Then the deletion job record no longer holds "kofi.mensah@gmail.com"
    And the failure is logged without the address and without the app password
    And no further send is attempted

  @sad @ac-12.2
  Scenario: A deletion interrupted by a worker restart resumes and completes
    Given Kofi confirmed deletion at "2026-11-03T09:00:00Z"
    And the worker restarts after half of Kofi's files are removed
    When the worker starts again
    Then Kofi's deletion completes by "2026-11-03T10:00:00Z"
    And no row or file owned by Kofi exists

  @sad @ac-6.10 @ac-12.2
  Scenario: Logs from deletion contain no career data
    When Kofi's deletion completes
    Then the api and worker logs for the deletion contain Kofi's former Candidate ID
    And they contain no Career Profile fact, Approved Answer, document text or file name of Kofi's

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-2.2 @ac-12.2
  Scenario Outline: The typed confirmation email is compared lower-cased and trimmed
    Given Kofi is signed in to the dashboard
    When Kofi asks to delete his account and types "<typed>" to confirm
    Then the deletion "<result>"

    Examples:
      | typed                     | result       |
      | kofi.mensah@gmail.com     | starts       |
      | KOFI.MENSAH@GMAIL.COM     | starts       |
      |   kofi.mensah@gmail.com   | starts       |
      |                           | is refused   |
      | wanjiru.kamau@gmail.com   | is refused   |
      | ada.okafor@gmail.com      | is refused   |

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-12.1
  Scenario: An export is still available at exactly 24 hours
    Given Kofi requested a data export at "2026-11-03T09:00:00Z"
    And Kofi is signed in to the dashboard
    When Kofi downloads the export at "2026-11-04T09:00:00Z"
    Then the ZIP is returned

  @boundary @ac-12.4
  Scenario: Deletion is complete at exactly 1 hour at the latest
    Given Kofi has 2,000 Applications and 4,000 Tailored Document files
    And Kofi confirmed deletion at "2026-11-03T09:00:00Z"
    When the deletion runs
    Then the deletion is complete no later than "2026-11-03T10:00:00Z"

  @boundary @ac-12.4
  Scenario: Backups from the day before deletion still hold data until day 30
    Given Kofi's deletion completed on "2026-11-03"
    When the off-box backups are inspected on "2026-12-02"
    Then a backup taken on "2026-11-02" may still contain Kofi's data
    And no backup taken after "2026-11-03T10:00:00Z" contains Kofi's data

  @boundary @ac-2.11
  Scenario: Revocation stops sessions at the 1 minute limit
    Given Kofi is signed in to the dashboard
    When Ada revokes Kofi's access at "2026-11-03T09:00:00Z"
    And Kofi's browser requests a dashboard page at "2026-11-03T09:01:00Z"
    Then the request requires sign-in

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-6.2 @ac-12.1
  Scenario: One Candidate cannot download another Candidate's export
    Given Kofi requested a data export
    And Wanjiru is signed in to the dashboard
    When Wanjiru requests Kofi's export by its ID
    Then the response is "404"
    And the response reveals nothing about whether the export exists

  @permission @ac-7.3 @ac-12.1
  Scenario: The Operator cannot download a Candidate's export
    Given Kofi requested a data export
    And Ada is signed in to the Operator console
    When Ada requests Kofi's export by its ID
    Then the response is "404"

  @permission @ac-12.1
  Scenario: An unauthenticated request cannot download an export
    Given Kofi requested a data export
    And the request is not authenticated
    When the request asks for Kofi's export by its ID
    Then the dashboard requires authentication
    And no ZIP content is returned

  @permission @ac-12.1
  Scenario: The Operator cannot export their own data from the dashboard
    Given Ada is signed in to the dashboard
    When Ada opens Data and privacy
    Then the data export action is unavailable
    And a request from Ada's session to create a data export is refused

  @permission @ac-12.11
  Scenario: The Operator cannot delete an active Candidate's data without revoking first
    Given Ada is signed in to the Operator console
    And Kofi is active
    When Ada asks to delete Kofi's data
    Then the deletion is refused with a message saying Kofi must be revoked first
    And Kofi's data is unchanged

  @permission @ac-2.11 @ac-12.13
  Scenario Outline: The Operator cannot delete or revoke their own account from the dashboard
    Given Ada is signed in to the dashboard
    When a request from Ada's session asks to "<action>" Ada's own account
    Then the request is refused
    And Ada's Candidate, data and sessions are unchanged

    Examples:
      | action |
      | delete |
      | revoke |

  @permission @ac-6.2 @ac-12.2
  Scenario: One Candidate cannot delete another Candidate's account
    Given Wanjiru is signed in to the dashboard
    When a request from Wanjiru's session asks to delete Kofi's account and confirms "kofi.mensah@gmail.com"
    Then the response is "404"
    And Kofi's account and data are unchanged

  @permission @ac-7.1 @ac-12.11
  Scenario: A non-Operator Candidate cannot use the Operator deletion or revocation path
    Given Ada has revoked Kofi's access
    And Wanjiru is signed in to the dashboard
    When Wanjiru requests the Operator deletion of Kofi's data
    Then the response is "404"
    And Kofi's data still exists

  @permission @ac-2.11 @ac-12.11
  Scenario: A revoked Candidate cannot export or delete their data themselves
    Given Ada has revoked Kofi's access
    When Kofi signs in with Google sub "google-sub-kofi-0101"
    Then the sign-in is refused
    And Kofi cannot reach the data export or account deletion actions

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-12.1
  Scenario: Requesting an export twice gives two independent exports
    Given Kofi is signed in to the dashboard
    And Kofi requested a data export at "2026-11-03T09:00:00Z"
    When Kofi requests another data export at "2026-11-03T09:05:00Z"
    Then a second ZIP is generated
    And each export expires 24 hours after its own request

  @duplicate @ac-12.2 @ac-12.4 @slice-F
  Scenario: Confirming deletion twice runs one deletion and sends one email
    Given Kofi confirmed deletion in one browser
    When the same confirmation is submitted again from a second browser
    Then exactly one deletion runs
    And exactly one deletion confirmation email is sent to "kofi.mensah@gmail.com"

  @duplicate @ac-2.11
  Scenario: Revoking an already revoked Candidate changes nothing
    Given Ada has revoked Kofi's access
    When Ada revokes Kofi's access again
    Then Kofi is still revoked
    And Kofi's data is unchanged
    And no second audit entry with changed values is written

  @duplicate @ac-2.3 @ac-12.12 @r1
  Scenario: A restore re-invite never creates a second Candidate
    Given Ada has revoked Kofi's access and Kofi's data was not deleted
    And Ada creates an invite for "kofi.mensah@gmail.com"
    When a Google account with sub "google-sub-kofi-0101" accepts the invite
    Then exactly one Candidate exists for Google sub "google-sub-kofi-0101"
    And Kofi's former data is never attached to a different Google sub

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-12.1
  Scenario: A Candidate who stopped during onboarding can export what exists
    Given Wanjiru's onboarding is at step 3 with consent, AI provider approval and partial Job Preferences saved
    And Wanjiru has no resume, Career Profile, Approved Answers or Applications
    When Wanjiru requests a data export
    Then the ZIP contains a JSON file with her Job Preferences and empty lists for every other record kind
    And the ZIP contains no resume or Tailored Document file

  @empty-state @ac-12.2
  Scenario: A Candidate who never finished onboarding can delete their account
    Given Wanjiru's onboarding is at step 2
    When Wanjiru deletes her account and types "wanjiru.kamau@gmail.com" to confirm
    Then Wanjiru's deletion completes within 1 hour
    And her seat is freed

  @empty-state @ac-12.2 @slice-D
  Scenario: Deleting a Candidate with no spend leaves monthly totals unchanged
    Given Wanjiru has no spend entries
    And the month's total spend is USD 21.75
    When Wanjiru's deletion completes
    Then the month's total spend is still USD 21.75
    And no spend entry has the Candidate ID "deleted" from Wanjiru

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-6.3 @ac-12.2
  Scenario: Deleting one Candidate while another Candidate's jobs run affects only the deleted Candidate
    Given Wanjiru's document generation and submission jobs are running
    When Kofi's deletion runs
    Then Wanjiru's jobs complete
    And Wanjiru's rows and files are unchanged

  @concurrent @ac-12.1 @ac-12.2
  Scenario: Deletion confirmed while an export is being generated removes the export
    Given Kofi's data export is being generated
    When Kofi confirms deletion of his account
    Then no export ZIP for Kofi exists after the deletion completes

  @concurrent @manual @ac-2.11 @ac-12.11
  Scenario: The Operator deletes a revoked Candidate's data while the revocation is still stopping jobs
    Given Ada revoked Kofi's access at "2026-11-03T09:00:00Z"
    And Kofi's submission job is still stopping
    When Ada deletes Kofi's data at "2026-11-03T09:00:20Z"
    Then no submission for Kofi completes after the deletion starts
    And no row or file owned by Kofi exists after the deletion completes

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   79  (78 automated, 1 @manual; 9 tagged @r3 in r3). Earlier: 72  (71 automated, 1 @manual; 20 tagged @r1, plus one @r1 Examples block; 6 tagged @r2);
#                    Outline rows not counted separately
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              GAP-D1 exact deletion dialog, mismatch, refusal and export copy are still undefined;
#                      design spec owns them.
# r1 resolved:       Operator export (none, confirmed), restore on re-invite (D3), export layout with
#                    README.txt, requisition records and queued emails removed, audit and spend rows
#                    anonymised, address-only deletion job (X1), Operator deletion confirmation, running
#                    AI requests finish on revocation (A1).
# ─────────────────────────────────────────────────────────────────────
