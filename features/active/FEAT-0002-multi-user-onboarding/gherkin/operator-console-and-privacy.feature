# Revision r4 (2026-10-21)
# Revision r3 (2026-10-21)
# Revision r2 (2026-10-21)
# Source: EPIC-0002 prd.r4.md — User stories 3, 9; Acceptance criteria 7.1–7.10 (with 3.2 for the Privacy page text,
# 12.5 and 12.9 for Operator deletion) and PM decisions O2, O5, O6, A4, D6; architecture.r1.md UI-API console fields.
# AC IDs are <section>.<position> in prd.r4.md's acceptance criteria (7.3 = third bullet of section 7).
# r2: O4 is obsolete (AC 7.7). Slice 5 is built and slice A carries the owner's gate state over, so the
#   console shows each Candidate's real gate state from its first release. The r1 scenario
#   "Activation Gate passed shows "no" before EPIC-0001 slice 5 exists" is replaced.
# Slice tags name the EPIC-0002 slice that delivers the behaviour: @slice-D spend ceilings and pauses
#   (EPIC-0001 slice 7, built per Candidate), @slice-E submission and the Activation Gate per Candidate,
#   @slice-F notification emails per Candidate. Untagged scenarios need slices A to C only.
# Personas:
#   Operator:    Ada Okafor,    Google sub "google-sub-ada-0001",     email "ada.okafor@gmail.com"
#   Candidate:   Kofi Mensah,   Google sub "google-sub-kofi-0101",    email "kofi.mensah@gmail.com"
#   Candidate:   Wanjiru Kamau, Google sub "google-sub-wanjiru-0102", email "wanjiru.kamau@gmail.com"
#   Pending:     invite for "kwame.asante@gmail.com", created 2026-10-15
# Field labels and copy live in design-spec.r1.md. Scenarios assert fields and values, not full UI copy.
# Rows that need a later EPIC-0002 slice are split into tagged Examples blocks or tagged scenarios.

Feature: Operator console and privacy
  As the Operator
  I want a console showing each Candidate's account state, spend and pause status without their career data
  So that I can run the installation without reading anyone's job search

  Background:
    Given the multi-Candidate migration has run and Ada is the Operator
    And Kofi and Wanjiru are active Candidates who have completed onboarding
    And a pending invite exists for "kwame.asante@gmail.com" created on "2026-10-15"

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-7.1
  Scenario: The Operator reaches the console as a separate dashboard area
    Given Ada is signed in
    When Ada opens the Operator console
    Then the Operator console is shown
    And it lists Ada, Kofi, Wanjiru and the invite for "kwame.asante@gmail.com"

  @happy @ac-7.2
  Scenario: The console shows account metadata for an active Candidate
    Given Kofi accepted his invite on "2026-10-12" and last signed in on "2026-10-19"
    And Kofi has completed onboarding
    And Ada is signed in
    When Ada opens Kofi's row in the Operator console
    Then the row shows:
      | field                   | value                    |
      | email                   | kofi.mensah@gmail.com    |
      | invite state            | accepted                 |
      | invite accepted date    | 2026-10-12               |
      | Candidate state         | active                   |
      | last sign-in date       | 2026-10-19               |
      | onboarding step reached | complete                 |

  @happy @ac-7.2 @r1
  Scenario: The console shows a pending invite's state and dates
    Given Ada is signed in
    When Ada opens the invite row for "kwame.asante@gmail.com"
    Then the row shows invite state "pending", created "2026-10-15" and expires "2026-10-29"
    And the row shows no accepted date and no revoked date
    And the row shows no Candidate state, spend or counts

  @happy @ac-7.2 @r1
  Scenario Outline: The console shows created, expires, accepted and revoked invite dates
    Given the invite for "<email>" was created on "<created>" and is "<state>"
    And Ada is signed in
    When Ada opens the row for "<email>"
    Then the row shows created "<created>", expires "<expires>", accepted "<accepted>" and revoked "<revoked>"

    Examples:
      | email                   | state    | created    | expires    | accepted   | revoked    |
      | kofi.mensah@gmail.com   | accepted | 2026-10-05 | 2026-10-19 | 2026-10-12 | none       |
      | esi.boateng@gmail.com   | revoked  | 2026-10-10 | 2026-10-24 | none       | 2026-10-11 |
      | yaw.darko@gmail.com     | expired  | 2026-10-01 | 2026-10-15 | none       | none       |

  @happy @ac-7.2 @r1
  Scenario Outline: The console shows each Candidate's AI terms approval state
    Given the current AI terms record is version 3
    And Kofi's AI terms approval is "<approval>"
    And Ada is signed in
    When Ada opens Kofi's row in the Operator console
    Then the row shows AI terms approval state "<state>"

    Examples:
      | approval                   | state                 |
      | version 3                  | approved              |
      | version 2                  | lapsed                |
      | none                       | never approved        |

  @happy @ac-1.3 @ac-7.2 @ac-7.7 @r2
  Scenario: The Operator's row shows her real carried-over gate state from the first console release
    Given before migration Ada's Activation Gate passed at "2026-10-18T16:20:00+01:00"
    And the multi-Candidate migration has run
    And Ada is signed in
    When Ada opens her own row in the Operator console
    Then the row shows Activation Gate passed "yes" on "2026-10-18"

  @happy @ac-7.2 @ac-7.7 @r2
  Scenario Outline: Activation Gate passed shows each Candidate's real gate state
    Given Kofi's Activation Gate is "<gate>"
    And Ada is signed in
    When Ada opens Kofi's row in the Operator console
    Then the row shows Activation Gate passed "<shown>"

    Examples:
      | gate                                                   | shown              |
      | pending with existing applications not marked complete | no                 |

    @slice-E
    Examples: Gate progress needs per-Candidate samples
      | gate                                                   | shown              |
      | pending with 4 approved samples                        | no                 |
      | passed at 2026-10-24T11:05:00+00:00                    | yes, on 2026-10-24 |

  @sad @ac-7.7 @r2
  Scenario: The console never shows a placeholder "no" for a Candidate whose gate passed
    Given Ada's Activation Gate passed before migration
    And the console release is the first one after the multi-Candidate migration
    When Ada opens the Operator console
    Then Ada's row does not show Activation Gate passed "no"
    And the gate passed date shown equals Ada's recorded gate passed time

  @happy @ac-7.2 @slice-D @r1
  Scenario: The console shows gate, pause, spend and this month's counts for a Candidate
    Given Wanjiru passed her Activation Gate on "2026-10-14"
    And no pause applies to Wanjiru
    And Wanjiru's month-to-date spend is "USD 2.40" against a ceiling of "USD 5.00"
    And this month Wanjiru has 7 Confirmed Submissions, 1 Uncertain Submission and 2 Blocked Applications
    And Ada is signed in
    When Ada opens Wanjiru's row in the Operator console
    Then the row shows Activation Gate passed "yes" on "2026-10-14"
    And the row shows no pause kinds
    And the row shows spend "USD 2.40 of USD 5.00"
    And the row shows 7 Confirmed Submissions, 1 Uncertain Submission and 2 Blocked Applications

  @happy @ac-7.2 @ac-9.8 @slice-D @r3
  Scenario: The console shows the Operator's own ceiling as following the global ceiling
    Given the October 2026 global ceiling is "USD 50.00"
    And Ada has not set her own monthly ceiling and her own October spend is "USD 18.40"
    When Ada opens her own row in the Operator console
    Then the row shows spend "USD 18.40 of USD 50.00"
    And the row says the ceiling follows the global ceiling

  @happy @ac-7.2
  Scenario Outline: The console shows the onboarding step a Candidate has reached
    Given Kwame accepted his invite and has completed onboarding steps up to "<last completed>"
    And Ada is signed in
    When Ada opens Kwame's row in the Operator console
    Then the row shows onboarding step reached "<shown>"

    Examples:
      | last completed               | shown                              |
      | none                         | 1 Welcome and consent              |
      | 2 AI provider approval       | 3 Job Preferences                  |
      | 6 Existing applications      | 7 Job Sources                      |
      | 7 Job Sources                | complete                           |

  # ── Privacy: fields the console never shows ─────────────────

  @permission @ac-7.3
  Scenario Outline: The console shows no career data of any Candidate
    Given Kofi's "<data kind>" contains "<value>"
    And Ada is signed in
    When Ada opens every page of the Operator console
    Then the text "<value>" appears nowhere in the console

    Examples:
      | data kind                | value                                          |
      | Career Profile fact      | Led migration of Hubtel checkout to React Native |
      | resume file name         | kofi-mensah-resume.pdf                         |
      | Approved Answer          | Ghanaian citizen, no visa required             |
      | Job Preferences value    | Africa/Accra                                   |
      | contact detail           | +233 24 555 0142                               |
      | posting title            | Senior Backend Engineer                        |
      | company name             | Paystack                                       |
      | Tailored Document text   | Dear Paystack hiring team                      |

    @slice-E
    Examples: Outcome data
      | data kind                | value                                          |
      | Outcome                  | Interview invitation from Paystack             |

  @sad @ac-1.6 @r2
  Scenario: The Operator's email shows "not recorded yet" until her first sign-in after migration
    Given the multi-Candidate migration has run
    And Ada has not signed in since the migration
    When Ada opens the Operator console with her session from before the migration
    Then Ada's row shows email "Not recorded yet"
    And after Ada signs in with verified email "ada.okafor@gmail.com" her row shows "ada.okafor@gmail.com"

  @permission @ac-7.3 @r1
  Scenario: Console API responses match a schema with no career-data fields
    Given the console response schema allows only email, invite state, invite created, expires, accepted and revoked dates, Candidate state, last sign-in date, onboarding step, Activation Gate passed and date, AI terms approval state, pause kinds, queued submission count, month-to-date spend, ceiling, and this month's three counts
    When an automated test calls every console route as Ada
    Then every response validates against that schema
    And no response contains an additional field

  @permission @ac-7.3
  Scenario: The build fails when a console route returns a field outside the allowed schema
    Given a console route returns the field "company name" for a Candidate
    When the build runs
    Then the console response schema test fails
    And the failure names the field "company name"

  @permission @ac-7.3
  Scenario Outline: The Operator gets a 404 for another Candidate's career-data resources
    Given Ada is signed in
    When Ada requests Kofi's "<resource>" with ID "<id>"
    Then the response is a 404 not-found response

    Examples:
      | resource               | id               |
      | Career Profile version | cpv_kofi_0001    |
      | resume upload          | res_kofi_0001    |
      | Approved Answer        | ans_kofi_0003    |
      | Job Preferences        | prf_kofi_0001    |
      | Tailored Document      | doc_kofi_0012    |
      | Eligibility result     | elg_kofi_0040    |

    @slice-E
    Examples: Submission resources
      | resource               | id               |
      | Application            | app_kofi_0005    |
      | Outcome                | out_kofi_0002    |

  @permission @ac-7.3
  Scenario: The console offers no view-as or impersonation action
    Given Ada is signed in
    When Ada opens Kofi's row in the Operator console
    Then the available actions are revoke access, set monthly ceiling and pause or unpause
    And no action opens Kofi's dashboard, Career Profile or Applications

  # ── Operator actions ────────────────────────────────────────

  @happy @ac-7.4 @r1
  Scenario Outline: The Operator can perform each console action
    Given Ada is signed in
    When Ada performs "<action>" in the Operator console
    Then "<result>"

    Examples:
      | action                                              | result                                                       |
      | create an invite for "esi.boateng@gmail.com"        | a pending invite exists for "esi.boateng@gmail.com"          |
      | revoke the invite for "kwame.asante@gmail.com"      | the invite for "kwame.asante@gmail.com" is revoked           |
      | revoke Kofi's access                                | Kofi's Candidate state is "revoked"                          |
      | set seats to 7                                      | the seat limit is 7                                          |
      | add the employer board "Moniepoint" to the catalog  | the shared Job Source catalog includes "Moniepoint"          |
      | record the AI provider terms dated "2026-10-20"     | the current terms record is dated "2026-10-20"               |

    @slice-D
    Examples: Ceiling and pause actions
      | action                                              | result                                                       |
      | set Wanjiru's monthly ceiling to USD 8.00           | Wanjiru's ceiling is "USD 8.00"                              |
      | set the global monthly ceiling to USD 80.00         | the global ceiling for this month is "USD 80.00"             |
      | pause Wanjiru's automation                          | Wanjiru's Operator pause is "on"                             |
      | unpause Wanjiru's automation                        | Wanjiru's Operator pause is "off"                            |
      | turn on the global pause                            | the global pause is "on"                                     |

  @happy @ac-7.4 @ac-12.5 @ac-12.11 @r1
  Scenario: The Operator deletes a revoked Candidate's data after typing their email
    Given Kofi's access was revoked on "2026-10-18"
    And Ada is signed in
    When Ada deletes Kofi's data from the Operator console and types "kofi.mensah@gmail.com" to confirm
    Then Kofi's data deletion starts
    And Kofi's row shows the state "deleted" after deletion completes

  @happy @ac-12.11 @r1
  Scenario: The deleted Candidate is emailed that the Operator deleted the account
    Given Kofi's access was revoked on "2026-10-18"
    And Ada deleted Kofi's data from the Operator console after typing "kofi.mensah@gmail.com"
    When the deletion finishes
    Then exactly one confirmation email is sent to "kofi.mensah@gmail.com"
    And the email says the Operator deleted the account

  @validation @ac-12.5 @ac-12.11 @r1
  Scenario Outline: Operator deletion is refused unless the typed email matches the Candidate's
    Given Kofi's access was revoked on "2026-10-18"
    And Ada is signed in
    When Ada deletes Kofi's data from the Operator console and types "<typed>" to confirm
    Then the deletion does not start
    And Kofi's data is unchanged

    Examples:
      | typed                    |
      |                          |
      | kofi.mensah@gmail.co     |
      | ada.okafor@gmail.com     |
      | wanjiru.kamau@gmail.com  |

  @happy @ac-7.5 @ac-12.11 @r1
  Scenario: Audit entries about a deleted Candidate are kept with the ID replaced
    Given the audit log has 3 entries targeting Kofi
    And Ada deleted Kofi's data after he was revoked
    When Ada opens the audit log
    Then the 3 entries are still listed with target "deleted"
    And their values are limited to console fields

  @sad @ac-7.4
  Scenario: The Operator cannot delete an active Candidate's data
    Given Wanjiru is active
    And Ada is signed in
    When Ada requests deletion of Wanjiru's data
    Then the request is refused with a message that Wanjiru must be revoked first
    And Wanjiru's data is unchanged

  @sad @ac-7.4
  Scenario: The Operator cannot revoke their own access
    Given Ada is signed in
    When Ada requests to revoke her own access
    Then the request is refused
    And Ada's Candidate state is "active"

  # ── Operator pause on one Candidate (r1 O6/P4) ──────────────

  @happy @ac-7.4 @r1 @slice-D
  Scenario: An Operator pause on a Candidate stops that Candidate's automation only
    Given Ada is signed in
    When Ada pauses Wanjiru's automation from the Operator console
    Then Wanjiru's automation status shows the pause "Operator pause", liftable by "the Operator"
    And Wanjiru's automation is not running
    And Kofi's automation is still running

  @permission @ac-7.4 @r1 @slice-D
  Scenario: A Candidate cannot lift an Operator pause on themselves
    Given Ada has paused Wanjiru's automation
    And Wanjiru is signed in
    When Wanjiru attempts to lift the Operator pause
    Then the request is refused
    And Wanjiru's automation status still shows "Operator pause"

  @permission @ac-7.4 @r1 @slice-D
  Scenario: Lifting her own pause leaves the Operator pause in force
    Given Wanjiru has set her own pause
    And Ada has paused Wanjiru's automation
    And Wanjiru is signed in
    When Wanjiru lifts her own pause
    Then Wanjiru's own pause is off
    And Wanjiru's automation is not running because "Operator pause" still applies

  @permission @ac-7.4 @r1 @slice-D
  Scenario: The Operator cannot lift a Candidate's own pause
    Given Wanjiru has set her own pause
    And Ada is signed in
    When Ada attempts to lift Wanjiru's own pause from the Operator console
    Then the request is refused
    And Wanjiru's own pause is still on

  @happy @ac-7.4 @r1 @slice-D
  Scenario: Only the Operator lifting the Operator pause resumes automation when no other pause applies
    Given Ada has paused Wanjiru's automation
    And no other pause applies to Wanjiru
    And Ada is signed in
    When Ada lifts the Operator pause on Wanjiru
    Then Wanjiru's automation is running

  @happy @ac-7.2 @r1 @slice-D
  Scenario: The console lists which pause kinds apply to a Candidate, without reasons beyond the kind
    Given Wanjiru has set her own pause
    And Ada has paused Wanjiru's automation
    And Ada is signed in
    When Ada opens Wanjiru's row in the Operator console
    Then the row shows the pause kinds "own" and "operator"

  @validation @ac-7.4 @slice-D
  Scenario Outline: Ceiling values outside the allowed range are refused
    Given the global monthly ceiling is "USD 50.00"
    And Ada is signed in
    When Ada sets "<ceiling>" to "<value>"
    Then the change is refused with a message naming "<ceiling>"
    And the ceiling is unchanged

    Examples:
      | ceiling                    | value      |
      | Wanjiru's monthly ceiling  | -1.00      |
      | Wanjiru's monthly ceiling  | 50.01      |
      | Wanjiru's monthly ceiling  | 5.001      |
      | global monthly ceiling     | 100.01     |

  @boundary @ac-7.4 @r1 @slice-D
  Scenario Outline: Ceiling values at the edges are accepted
    Given the global monthly ceiling is "USD 50.00"
    And this month's spend is "USD 0.00" for Wanjiru and for the installation
    And Ada is signed in
    When Ada sets "<ceiling>" to "<value>"
    Then "<ceiling>" is "<value>"

    Examples:
      | ceiling                    | value   |
      | Wanjiru's monthly ceiling  | 0.00    |
      | Wanjiru's monthly ceiling  | 50.00   |
      | global monthly ceiling     | 100.00  |

  # ── Audit log ───────────────────────────────────────────────

  @happy @ac-7.5 @slice-D
  Scenario: Every Operator action is written to the audit log with old and new values
    Given Wanjiru's monthly ceiling is "USD 5.00"
    And Ada is signed in
    When Ada sets Wanjiru's monthly ceiling to "USD 8.00" at "2026-10-20T11:02:00Z"
    Then the audit log has an entry with action "set Candidate ceiling", target "cand_wanjiru_0102", time "2026-10-20T11:02:00Z", old value "USD 5.00" and new value "USD 8.00"

  @happy @ac-7.5
  Scenario: Revoking access is written to the audit log
    Given Ada is signed in
    When Ada revokes Kofi's access
    Then the audit log has an entry with action "revoke access", target "cand_kofi_0101", old value "active" and new value "revoked"

  @permission @ac-7.5
  Scenario: Audit entry values are limited to console fields
    Given Ada is signed in
    When Ada revokes Kofi's access
    Then the audit entry contains no Career Profile, answer, preference, posting, company, document or Outcome value

  @happy @ac-7.5
  Scenario: The Operator can read the full audit log
    Given the audit log has entries about Kofi, Wanjiru and the invite for "kwame.asante@gmail.com"
    And Ada is signed in
    When Ada opens the audit log
    Then every entry is listed, newest first

  @permission @ac-7.5
  Scenario: A Candidate reads only the audit entries about themselves
    Given the audit log has 2 entries targeting Kofi and 3 entries targeting Wanjiru
    And Kofi is signed in
    When Kofi opens his audit entries
    Then Kofi sees exactly the 2 entries targeting him
    And no entry targeting Wanjiru appears

  @permission @ac-7.5
  Scenario: A Candidate requesting another Candidate's audit entry gets a 404
    Given the audit entry "aud_0042" targets Wanjiru
    And Kofi is signed in
    When Kofi requests the audit entry "aud_0042"
    Then the response is a 404 not-found response

  @sad @ac-7.5 @r1
  Scenario Outline: A refused Operator action is audited with its refusal reason
    Given <state>
    And Ada is signed in
    When Ada attempts to "<action>" and is refused
    Then the audit log has an entry with action "<logged action>", outcome "refused" and the refusal reason "<reason>"
    And the target's state is unchanged

    Examples:
      | state                                                     | action                                        | logged action         | reason                                     |
      | Wanjiru is active                                         | delete Wanjiru's data                         | delete Candidate data | Candidate must be revoked first            |
      | all 5 seats are in use                                    | create an invite for "esi.boateng@gmail.com"  | create invite         | seat limit reached                         |
      | Ada is the Operator                                       | revoke her own access                         | revoke access         | Operator cannot revoke own access          |

    @slice-D
    Examples: Ceiling refusals
      | state                                                     | action                                        | logged action         | reason                                     |
      | Wanjiru's month-to-date spend is "USD 3.20"               | set Wanjiru's monthly ceiling to USD 3.00     | set Candidate ceiling | below this month's spend of USD 3.20       |

  @permission @ac-7.5 @r1
  Scenario: A refused-action audit entry holds no career data
    Given all 5 seats are in use
    And Ada is signed in
    When Ada attempts to create an invite for "esi.boateng@gmail.com" and is refused
    Then the audit entry contains only the action, target, time, outcome, refusal reason and console-field values

  # ── Operator as Candidate ───────────────────────────────────

  @happy @ac-7.6
  Scenario: The Operator's own Candidate data appears in their normal dashboard
    Given Ada has 9 Applications, 14 Approved Answers and an approved Career Profile
    And Ada is signed in
    When Ada opens Home, Applications and Career Profile in the normal dashboard
    Then Ada sees her own 9 Applications, 14 Approved Answers and Career Profile
    And she sees no record of Kofi or Wanjiru

  @happy @ac-7.6
  Scenario: The console row for the Operator shows the same metadata as any Candidate
    Given Ada is signed in
    When Ada opens her own row in the Operator console
    Then the row shows metadata fields only
    And it shows none of Ada's own career data

  # ── Permission: non-Operators ───────────────────────────────

  @permission @ac-7.1
  Scenario Outline: A non-Operator Candidate gets 404 on every console route and API
    Given Kofi is signed in
    When Kofi requests the console "<area>"
    Then the response is a 404 not-found response

    Examples:
      | area                    |
      | console home            |
      | Candidate list          |
      | invite list             |
      | create invite           |
      | revoke access           |
      | seat setting            |
      | Candidate ceiling       |
      | global ceiling          |
      | global pause            |
      | Candidate deletion      |
      | Job Source catalog edit |
      | AI provider terms edit  |
      | full audit log          |

  @permission @ac-7.1
  Scenario: The console entry point is absent from a non-Operator's navigation
    Given Kofi is signed in
    When Kofi opens Home
    Then the navigation offers no Operator console entry

  @permission @ac-7.1
  Scenario: An unauthenticated visitor cannot reach the console
    Given no one is signed in
    When a visitor requests the console home
    Then the visitor is sent to sign-in
    And no console data is returned

  @permission @ac-7.1
  Scenario: A revoked Candidate's former session cannot reach console routes
    Given Kofi's access was revoked more than 1 minute ago
    When a request with Kofi's former session asks for the Candidate list
    Then the request is refused as unauthenticated

  # ── r4: EPIC-0003 access-request alert and emails (AC 7.8, 7.9, C34) ──

  @happy @ac-7.8 @r4
  Scenario: The Operator's notification status carries the access-request counts
    Given EPIC-0003 stores 2 waiting and 1 failed access-request emails
    And Ada is signed in
    When Ada's dashboard reads the notification status
    Then it holds access-request counts of 2 waiting and 1 failed
    And Home shows the EPIC-0003 access-request alert

  @permission @ac-6.11 @ac-7.8 @r4
  Scenario Outline: A Candidate other than the Operator never gets the access-request field or alert
    Given EPIC-0003 stores 2 waiting and 1 failed access-request emails
    And <candidate> is signed in
    When the dashboard reads the notification status and opens Home
    Then the notification status has no access-request field
    And Home shows no access-request alert

    Examples:
      | candidate                                        |
      | Kofi                                             |
      | Wanjiru, whose onboarding is at step 3           |
      | Kofi, whose access was restored after revocation |

  @permission @ac-7.8 @r4
  Scenario: An invitee's notification status is the same with and without waiting access requests
    Given Kofi is signed in
    And Kofi's notification status is read while no access request is stored
    When 4 access requests are stored and Kofi's notification status is read again
    Then the two responses are byte-equal

  @permission @ac-7.8 @r4
  Scenario: The web alert needs both the field and the Operator role
    Given Kofi is signed in
    And a test makes Kofi's notification status carry access-request counts
    When Kofi opens Home
    Then Home shows no access-request alert

  @empty-state @ac-7.8 @r4
  Scenario: The Operator sees no alert when no access-request email is waiting or failed
    Given EPIC-0003 stores 3 access requests whose emails were all sent
    And Ada is signed in
    When Ada opens Home
    Then Home shows no access-request alert

  @happy @ac-7.8 @until-slice-C @r4
  Scenario: Before slice C the alert shows to every signed-in session, as EPIC-0003 built it
    Given slice C is not built and EPIC-0003 has merged
    And 1 access-request email is waiting
    When the single signed-in Candidate opens Home
    Then Home shows the EPIC-0003 access-request alert

  @happy @ac-7.9 @r4
  Scenario Outline: Access-request emails go to the Operator's notification address only
    Given "NOTIFY_TO" is "<notify to>" and Ada's captured sign-in email is "ada.okafor@gmail.com"
    And Kofi and Wanjiru are active Candidates
    When the visitor "tunde.bello@gmail.com" sends an access request and the sender runs
    Then the access-request email is addressed to "<recipient>" only
    And no email about the request is addressed to Kofi, Wanjiru or "tunde.bello@gmail.com"

    Examples:
      | notify to              | recipient              |
      | ada.alerts@okafor.dev  | ada.alerts@okafor.dev  |
      | (empty)                | ada.okafor@gmail.com   |

  @sad @ac-7.9 @r4
  Scenario: With no Operator address yet an access-request email waits as pending
    Given "NOTIFY_TO" is empty and Ada has not signed in since the migration
    When a visitor sends an access request and the sender runs
    Then the access-request email stays pending
    And no email is sent to any Candidate

  @happy @ac-7.9 @r4
  Scenario: Access-request emails keep their EPIC-0003 content
    Given the EPIC-0003 access-request email render for a request is recorded before slice A1
    When the same request's email is rendered after slice F
    Then the render is byte-equal to the recorded one

  @permission @ac-7.9 @r4
  Scenario: The Operator's address never reaches an api response
    Given "NOTIFY_TO" is "ada.alerts@okafor.dev"
    When Ada and Kofi each read their profile, notification settings and notification status
    Then no response contains "ada.alerts@okafor.dev"

  # ── Privacy page ────────────────────────────────────────────

  @happy @ac-3.2 @ac-7.10 @r1
  Scenario Outline: The Privacy page states the same facts as onboarding step 1
    Given no one is signed in
    When a visitor opens the Privacy page
    Then the page states "<fact>"

    Examples:
      | fact                                                                                                           |
      | the Operator is the data controller for data on this installation                                              |
      | the Operator can see account metadata: email, sign-in dates, onboarding step, Activation Gate state, spend and counts |
      | the Operator sees no career data in the dashboard                                                              |
      | the Operator administers the server and could technically access stored data from the host                    |
      | notification emails are sent from the Operator's Gmail and a copy stays in the Operator's Sent folder          |
      | AI calls run under the Operator's Anthropic account                                                            |
      | deleted data remains in server backups for up to 30 days                                                       |

  @happy @ac-3.3 @ac-7.10 @r1
  Scenario: The Privacy page shows the current consent text version
    Given the consent text version is "consent-2026-10-20"
    When a visitor opens the Privacy page
    Then the page shows the consent text version "consent-2026-10-20"
    And its facts match onboarding step 1 for version "consent-2026-10-20"

  @permission @ac-7.10 @r1
  Scenario Outline: The Privacy page is public and the same for every visitor
    Given <visitor>
    When the Privacy page is opened
    Then the Privacy page is shown without a sign-in prompt
    And it names the Operator as the data controller

    Examples:
      | visitor                                                         |
      | no one is signed in                                             |
      | "kwame.asante@gmail.com" holds a pending invite and has not signed in |
      | Kofi is signed in                                               |
      | Ada is signed in                                                |

  @permission @ac-7.10 @r1
  Scenario: The public Privacy page contains no Candidate or account data
    Given no one is signed in
    When a visitor opens the Privacy page
    Then the page contains no Candidate email, name, count or spend

  @happy @ac-7.10 @r4
  Scenario: The Privacy page keeps EPIC-0003's paragraph on access requests
    Given EPIC-0003 has merged
    When a visitor who is not signed in opens the Privacy page
    Then the page holds EPIC-0003's paragraph on access requests

  @permission @ac-7.10 @r4
  Scenario: The Privacy page opens for a visitor with no session and no redirect to sign-in
    Given no session cookie is sent
    When the Privacy page route is requested
    Then the response status is 200
    And the response is not a redirect

  @happy @ac-7.10 @r4
  Scenario Outline: Search-engine settings for Privacy, consent and sign-in
    When the "<page>" is fetched by a crawler with no session
    Then its robots setting is "<robots>"

    Examples:
      | page                       | robots  |
      | Privacy page               | index   |
      | onboarding consent page    | noindex |
      | sign-in page               | noindex |

  @happy @ac-7.10 @r4
  Scenario: The landing page's Privacy link opens the public Privacy page
    Given EPIC-0003 has merged
    When a visitor who is not signed in follows the Privacy link on the landing page
    Then the Privacy page is shown without a sign-in prompt

  @happy @ac-7.10 @r4
  Scenario: The Privacy page's canonical address is consistent with EPIC-0003's search-engine rules
    When a crawler fetches the Privacy page
    Then its canonical address is the Privacy page's public address
    And the crawler rules file does not disallow the Privacy page

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-7.4 @slice-D @r1
  Scenario: Pausing an already paused Candidate changes nothing and writes no second change
    Given Wanjiru's Operator pause is "on"
    And Ada is signed in
    When Ada pauses Wanjiru's automation again
    Then Wanjiru's Operator pause is "on"
    And the audit log has no new entry with old value "off" and new value "on"

  @duplicate @ac-7.4
  Scenario: Revoking an already revoked Candidate is refused without a new audit entry
    Given Kofi's access is revoked
    And Ada is signed in
    When Ada revokes Kofi's access again
    Then Kofi's Candidate state is "revoked"
    And no new "revoke access" audit entry targets Kofi

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-7.2
  Scenario: A console with only the Operator and no invites shows one row
    Given no other Candidate and no invite exists
    And Ada is signed in
    When Ada opens the Operator console
    Then the console lists only Ada's row
    And the console offers the create invite action

  @empty-state @ac-7.2 @slice-E @slice-D
  Scenario: A Candidate with no activity this month shows zero counts and zero spend
    Given Kofi has no spend and no Applications this month
    And Ada is signed in
    When Ada opens Kofi's row in the Operator console
    Then the row shows spend "USD 0.00 of USD 5.00"
    And the row shows 0 Confirmed Submissions, 0 Uncertain Submissions and 0 Blocked Applications
    And the row shows Activation Gate passed "no"

  @empty-state @ac-7.5
  Scenario: A Candidate with no audit entries sees an empty audit list
    Given no audit entry targets Wanjiru
    And Wanjiru is signed in
    When Wanjiru opens her audit entries
    Then the list is empty

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-7.5 @slice-D
  Scenario: Two quick ceiling changes are both audited in order
    Given Wanjiru's monthly ceiling is "USD 5.00"
    And Ada is signed in in two browser tabs
    When Ada sets the ceiling to "USD 6.00" in one tab and "USD 7.00" in the other at the same moment
    Then Wanjiru's ceiling is the value of the later committed change
    And the audit log holds two entries whose old and new values chain from "USD 5.00" to the final value

  @concurrent @manual @ac-7.3 @slice-E
  Scenario: Console counts refresh without exposing the records behind them
    Given Ada has the Operator console open
    When Wanjiru gets a new Confirmed Submission
    And Ada reloads the console
    Then Wanjiru's Confirmed Submission count rises by 1
    And no company name or role title appears
    # Manual: depends on slice 5 submissions and real-time reload behaviour.

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   57  (56 automated, 1 @manual; 1 tagged @r3 in r3). Earlier: 56  (55 automated, 1 @manual; 4 tagged @r2)
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# r1:                O1 copy in design-spec.r1; O2 refused actions audited with reason; O3 Privacy
#                    page public, names the data controller (D6); O4 obsolete in r2 (real gate state, AC 7.7);
#                    O5 all four invite dates; O6 Operator pause lifted only by the Operator;
#                    A4 AI terms approval state; AC 12.4 typed-email Operator deletion + notice.
# Gaps:              None
# ─────────────────────────────────────────────────────────────────────
