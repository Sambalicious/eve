# Revision r4 (2026-10-21)
# Revision r3 (2026-10-21)
# Revision r2 (2026-10-21)
# Source: EPIC-0002 prd.r4.md — User stories 5, 6; Acceptance criteria 3.1–3.14 (with 8.2, 8.4 for step 2 and
#   EPIC-0001 AC 1 resume rules for step 4, 13.3 for Job Source defaults)
# AC IDs are <section>.<position> in prd.r4.md's acceptance criteria (3.4 = fourth bullet of section 3).
# r2 (C12): step 6 is the built slice 5 existing-applications feature, scoped to the Candidate. Completing
#   step 6 is the built "mark complete" action (existing_applications_completed_at); skipping leaves it
#   unset, so that Candidate's Activation Gate stays unmet.
# Personas:
#   Operator  Ada Okafor   sub "google-sub-ada-0001"   email "ada.okafor@gmail.com"
#   Invitee   Kofi Mensah  sub "google-sub-kofi-0101"  email "kofi.mensah@gmail.com"
#   Invitee   Wanjiru Kamau sub "google-sub-wanjiru-0201" email "wanjiru.kamau@gmail.com"
# Steps: (1) Welcome and consent; (2) AI provider approval; (3) Job Preferences; (4) Resume upload and Career
#   Profile approval; (5) Contact details, salary policy and Approved Answers; (6) Existing applications;
#   (7) Job Sources.
# r1: prd.r1.md AC 3 (W1–W5, D6), architecture.r1.md "API fields (UI-API)" (step states locked | available |
#   completed | skipped; consent mustAccept; aiTerms none_recorded; 409 step_not_skippable, consent_required),
#   design-spec.r1.md F2a and copy C-WIZ-*, C-CONSENT-*. Steps 5, 6 and 7 each have "Do this later", which marks
#   the step "Skipped" and opens the next step (W1). Completing or skipping step 7 ends the wizard. Steps 1 to
#   4 are never skipped. A wizard that ends during a discovery run is first evaluated in the next run (W5).
#   r0 "deferred" wording is now "skipped".
# Slice tags name the EPIC-0002 slice that delivers the behaviour: @slice-E per-Candidate submission and
#   Activation Gate status, @slice-D pauses (EPIC-0001 slice 7, built per Candidate). Untagged scenarios
#   need slices A to C only. The untagged @ac-3.9 scenarios hold from slice C: architecture.r2.md keeps the
#   existing-applications routes unguarded and scoped per Candidate from slice A, so invitees use them as
#   soon as they can sign in. Completing step 6 before slice E sets the completed time, but the gate cannot
#   pass until slice E, because samples are refused for non-Operators until then (@slice-E scenarios).
# r4 (prd.r4.md AC 3.7, R4-5, C33): the step 2 not-ready message names no address, because EPIC-0003 AC 11.22
#   keeps the Operator's address out of every browser. Copy is slot C-WIZ-S2-NONE in copy-deck.r4.md.
# Background states AI terms version 1 recorded; the step 2 scenarios with no terms recorded override it
#   explicitly with "Ada's terms record is absent".
# Job Preferences field validation lives in job-preferences.feature; this file covers step order and saving.
# r3 (prd.r4.md AC 3.12, 3.13, R3-3): step 4 drafting is a paid AI call. From slice C it is metered as the
#   Candidate's spend against the installation's built slice 7 ceiling, and the built cost pause refuses it.
#   Discovery evaluation for an invitee waits until slice D: after the wizard ends, discovery skips them and
#   pasted links are saved as "waiting to be checked". Scenarios that evaluate an invitee's postings after
#   the wizard now carry @slice-D; the interim behaviour carries @until-slice-D.

Feature: Onboarding wizard
  As an invitee
  I want a guided onboarding that saves each step and lets me leave and come back
  So that I can set Eve up across several sittings

  Background:
    Given the multi-Candidate migration has run
    And Ada, the Operator, has recorded AI provider terms record version 1
    And Kofi accepted the invite for "kofi.mensah@gmail.com" and is a Candidate bound to Google sub "google-sub-kofi-0101"

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-3.1
  Scenario: A new Candidate's first sign-in opens the onboarding wizard at step 1
    Given Kofi has completed no onboarding step
    When Kofi signs in with Google
    Then the onboarding wizard opens at step 1 "Welcome and consent"
    And the wizard's step list shows, in order: "Welcome and consent", "AI provider approval", "Job Preferences", "Resume upload and Career Profile approval", "Contact details, salary policy and Approved Answers", "Existing applications", "Job Sources"

  @happy @ac-3.2 @r1
  Scenario Outline: Step 1 states each required fact before any data is entered
    Given Kofi is on onboarding step 1
    When Kofi reads the step 1 screen
    Then the screen states "<fact>"
    And the screen has no field for career data

    Examples:
      | fact                                                                                                                                  |
      | the Operator is the data controller for data stored on the installation and administers the server                                  |
      | what Eve does                                                                                                                         |
      | the Operator can see account metadata: email, sign-in dates, onboarding step, Activation Gate state, spend and counts                 |
      | the Operator sees no career data in the dashboard                                                                                     |
      | the Operator administers the server and could technically access stored data from the host                                          |
      | notification emails are sent from the Operator's Gmail and a copy stays in the Operator's Sent folder                                |
      | AI calls run under the Operator's Anthropic account                                                                                   |
      | deleted data remains in server backups for up to 30 days                                                                              |

  @happy @ac-3.2
  Scenario: Accepting step 1 stores the acceptance with a timestamp and text version
    Given Kofi is on onboarding step 1 showing consent text version "consent-2026-10-20"
    When Kofi accepts at "2026-10-21T08:05:00Z"
    Then Kofi's consent is stored with time "2026-10-21T08:05:00Z" and text version "consent-2026-10-20"
    And the wizard moves to step 2 "AI provider approval"

  @happy @ac-3.1 @ac-8.2
  Scenario: Step 2 records Kofi's approval of the current AI provider terms
    Given Kofi has completed step 1
    And Kofi is on onboarding step 2
    When Kofi approves AI provider terms record version 1
    Then Kofi's AI provider approval is stored for terms record version 1
    And the wizard moves to step 3 "Job Preferences"

  @happy @ac-3.1
  Scenario: Step 3 saves Kofi's Job Preferences and moves on
    Given Kofi has completed steps 1 and 2
    And Kofi is on onboarding step 3
    When Kofi saves Job Preferences with home country "Kenya", work arrangement "remote only", pay floor "EUR 4,000.00 per month gross", backend in tier 1 and daily cap 3
    Then Kofi's Job Preferences record holds those values
    And the wizard moves to step 4 "Resume upload and Career Profile approval"

  @happy @ac-3.1 @ac-3.6
  Scenario: Step 4 uploads a resume and approves the first Career Profile draft as drafted
    Given Kofi has completed steps 1 to 3
    And Kofi is on onboarding step 4
    When Kofi uploads "kofi-mensah-resume.pdf" of 3 pages and 9,400 characters
    And Kofi approves the drafted Career Profile without edits
    Then Kofi's Career Profile version 1 is approved
    And the wizard moves to step 5 "Contact details, salary policy and Approved Answers"

  @happy @ac-3.1 @ac-3.10
  Scenario: Completing steps 5 to 7 in the wizard ends the wizard on the dashboard
    Given Kofi has completed steps 1 to 4
    When Kofi completes step 5 with contact details, a salary policy and 10 Approved Answers
    And Kofi completes step 6 with 2 existing applications marked complete
    And Kofi completes step 7 keeping all catalog boards and verified remote boards enabled
    Then Kofi's onboarding is marked complete
    And Kofi lands on the dashboard Home

  @happy @ac-3.10 @slice-E
  Scenario: After the wizard ends the dashboard's Activation Gate status shows what is still missing
    Given Kofi completed steps 1 to 7 with 2 existing applications marked complete
    And Kofi has 0 approved Activation Gate samples
    When Kofi lands on the dashboard Home
    Then the Activation Gate status shows the approved Career Profile as done
    And the Activation Gate status shows existing applications as done
    And the Activation Gate status shows "0 of 5" approved samples as missing

  @happy @ac-3.9 @r2
  Scenario: Completing step 6 is the built mark-complete action for the Candidate
    Given Kofi has completed steps 1 to 5
    And Kofi has recorded 2 existing applications in step 6
    When Kofi completes step 6
    Then Kofi's existing applications completed time is set to the time of completion
    And Ada's existing applications completed time is unchanged

  @happy @ac-3.9 @r2
  Scenario: Existing applications recorded in step 6 belong to the Candidate
    Given Kofi has completed steps 1 to 5
    When Kofi records the existing application "Backend Engineer" at "Paystack" with URL "https://boards.greenhouse.io/paystack/jobs/5512"
    Then the existing application belongs to Kofi
    And it is listed in Kofi's existing applications and not in Ada's

  @sad @ac-3.9 @r2
  Scenario: Skipping step 6 leaves the Candidate's existing applications completed time unset
    Given Kofi has completed steps 1 to 5
    When Kofi chooses "Do this later" on step 6
    Then Kofi's existing applications completed time is unset
    And Kofi's Activation Gate is unmet

  @sad @ac-3.9 @slice-E @r2
  Scenario: A Candidate who skipped step 6 cannot pass the gate with five approved samples
    Given Kofi ended the wizard with step 6 skipped
    And Kofi's Career Profile is approved
    When Kofi approves a 5th sample
    Then Kofi's Activation Gate is not passed
    And the Activation Gate status shows existing applications as missing

  @duplicate @ac-3.9 @r2
  Scenario: Completing step 6 twice keeps the first completed time
    Given Kofi completed step 6 at "2026-10-22T10:00:00+03:00"
    When Kofi completes step 6 again from the step list at "2026-10-22T11:00:00+03:00"
    Then Kofi's existing applications completed time is still "2026-10-22T10:00:00+03:00"

  @permission @ac-3.9 @ac-6.2 @r2
  Scenario: A Candidate cannot mark another Candidate's existing applications complete
    Given Wanjiru has not completed step 6
    And Kofi is signed in to the dashboard
    When a request from Kofi's session marks existing applications complete and names Wanjiru's Candidate ID
    Then Wanjiru's existing applications completed time is still unset

  @sad @ac-3.9 @ac-6.5 @r2
  Scenario: Another Candidate's existing application for the same URL does not block the Candidate
    Given Ada recorded the existing application URL "https://boards.greenhouse.io/paystack/jobs/5512"
    When Kofi records the same URL in step 6
    Then Kofi's existing application is stored
    And Ada's existing application is unchanged

  @happy @ac-3.5 @ac-3.10 @r1 @w1
  Scenario Outline: A step from 5 to 7 can be skipped and finished later from the dashboard
    Given Kofi has completed steps 1 to 4
    And Kofi has reached step <step>
    When Kofi chooses "Do this later" on step <step>
    Then step <step> is recorded as skipped
    And the wizard moves to the next step, or ends when step <step> is 7

    Examples:
      | step |
      | 5    |
      | 6    |
      | 7    |

  @happy @ac-3.5 @ac-3.10 @r1 @w1
  Scenario: Skipping steps 5 to 7 ends the wizard and lands on the dashboard
    Given Kofi has completed steps 1 to 4
    When Kofi chooses "Do this later" on steps 5, 6 and 7
    Then Kofi's onboarding is marked complete with steps 5, 6 and 7 skipped
    And Kofi lands on the dashboard Home

  @happy @ac-3.5 @ac-3.10 @slice-E
  Scenario: Skipped steps appear as missing in the Activation Gate status
    Given Kofi ended the wizard with steps 5, 6 and 7 skipped
    When Kofi opens the dashboard Home
    Then the Activation Gate status shows existing applications as missing
    And automatic submission stays disabled for Kofi

  @happy @ac-3.5 @ac-3.10
  Scenario Outline: A skipped step is completed later from the dashboard
    Given Kofi ended the wizard with step <step> skipped
    When Kofi completes "<area>" from the dashboard
    Then step <step> is recorded as complete
    And Kofi's onboarding stays complete

    Examples:
      | step | area                                               |
      | 5    | Contact details, salary policy and Approved Answers |
      | 6    | Existing applications                              |
      | 7    | Job Sources                                        |

  @happy @ac-3.5 @ac-3.10 @ac-3.13 @ac-13.3 @r1 @w1 @slice-D
  Scenario: Skipping step 7 leaves every catalog board enabled and starts discovery
    Given Kofi has completed steps 1 to 6
    When Kofi chooses "Do this later" on step 7 at "2026-10-21T18:00:00Z"
    Then every catalog board and verified remote board is enabled for Kofi
    And postings are evaluated for Kofi in the shared discovery run at "2026-10-22T07:00:00Z"

  @happy @ac-3.11 @ac-3.13 @slice-D
  Scenario: After the wizard ends discovery evaluates postings for the Candidate
    Given Kofi's onboarding was marked complete at "2026-10-21T18:00:00Z"
    When the shared discovery fetch runs at "2026-10-22T07:00:00Z"
    Then postings are evaluated for Kofi under his Job Preferences

  @happy @ac-3.12 @r3
  Scenario: Step 4 drafting is metered as the Candidate's own spend
    Given Kofi has completed steps 1 to 3
    When Kofi uploads "kofi-mensah-resume.pdf" in step 4 and the draft is produced at a cost of "USD 0.06"
    Then one "ai" spend entry of "USD 0.06" with purpose "career_profile_extraction" carries Kofi's Candidate ID
    And no spend entry for the drafting carries Ada's Candidate ID

  @happy @ac-3.12 @ac-3.13 @until-slice-D @r3
  Scenario: Before slice D the wizard ends but discovery does not evaluate the invitee's postings
    Given slices A to C are built and slice D is not
    And Kofi ended the wizard at "2026-10-21T18:00:00Z"
    When the shared discovery fetch runs at "2026-10-22T07:00:00Z"
    Then no posting is evaluated for Kofi
    And no Eligibility result, Match evidence or spend entry from evaluation is recorded for Kofi
    And Kofi's Home shows the pre-slice-D discovery line "C-PRE-D-DISC"

  @happy @ac-3.13 @until-slice-D @r3
  Scenario: Before slice D a link pasted after the wizard ends is saved and waits
    Given slices A to C are built and slice D is not
    And Kofi ended the wizard at "2026-10-21T18:00:00Z"
    When Kofi pastes the link "https://boards.greenhouse.io/acme/jobs/1042"
    Then the link is saved for Kofi with the status "waiting to be checked"
    And Kofi sees the toast "C-PRE-D-TOAST"
    And no AI request is sent for that link

  @happy @ac-3.13 @until-slice-D @r3
  Scenario: Before slice D step 7 saves the Job Source selection for later
    Given slices A to C are built and slice D is not
    And Kofi has completed steps 1 to 6
    When Kofi disables the board "Lagos Ledger" and completes step 7
    Then Kofi's Job Source selection is saved
    And the wizard ends and Kofi lands on the dashboard

  @happy @ac-3.4
  Scenario: Signing out after a completed step resumes at the first incomplete step
    Given Kofi has completed steps 1 to 3
    And Kofi signs out
    When Kofi signs in with Google again
    Then the onboarding wizard opens at step 4 "Resume upload and Career Profile approval"
    And steps 1 to 3 are shown as complete in the step list

  @happy @ac-3.5
  Scenario: A completed step can be revisited from the step list
    Given Kofi has completed steps 1 to 4
    And Kofi is on onboarding step 5
    When Kofi opens step 3 "Job Preferences" from the step list
    Then step 3 shows Kofi's saved Job Preferences
    And step 5 is still the first incomplete step

  @happy @ac-3.5
  Scenario: Editing the Career Profile from a revisited step 4 creates a new version
    Given Kofi has completed steps 1 to 4 with Career Profile version 1 approved
    When Kofi revisits step 4 and edits a Career Profile fact
    Then Kofi's Career Profile version 2 is created
    And version 1 is kept

  @happy @ac-3.5
  Scenario: Editing Job Preferences from a revisited step 3 is stored as a preference change
    Given Kofi has completed steps 1 to 4 with daily cap 3
    When Kofi revisits step 3 and sets the daily cap to 2
    Then Kofi's Job Preferences show daily cap 2
    And a preference change is stored with a timestamp and the previous value 3

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-3.2 @r1
  Scenario: Step 1 cannot be passed without accepting
    Given Kofi is on onboarding step 1
    When Kofi tries to continue without accepting
    Then the wizard stays on step 1
    And the checkbox shows "Tick the box to continue."
    And no consent is stored for Kofi

  @sad @ac-3.2
  Scenario: Declining consent leaves the Candidate at step 1 with nothing stored
    Given Kofi is on onboarding step 1
    When Kofi signs out from step 1 without accepting
    And Kofi signs in with Google again
    Then the onboarding wizard opens at step 1
    And no Job Preferences, resume or Career Profile exists for Kofi

  @sad @ac-3.4
  Scenario: Closing the browser mid-step loses only the step in progress
    Given Kofi has completed steps 1 and 2
    And Kofi has filled in home country "Kenya" on step 3 without saving
    When Kofi closes the browser
    And Kofi signs in with Google again
    Then the onboarding wizard opens at step 3
    And step 3 shows no saved home country
    And steps 1 and 2 are still complete

  @sad @ac-3.4
  Scenario: A step submitted while the connection is lost is not marked complete
    Given Kofi has completed steps 1 to 3
    And Kofi is on onboarding step 5 after completing step 4
    When the connection drops while Kofi saves step 5
    Then step 5 is not recorded as complete
    And on reconnecting Kofi is told step 5 was not saved
    And steps 1 to 4 are still complete

  @sad @ac-3.6
  Scenario: Step 4 is unavailable until step 2 is complete
    Given Kofi has completed step 1 only
    When Kofi opens step 4 from the step list
    Then step 4 is unavailable
    And no resume can be uploaded

  @sad @ac-3.6 @ac-8.4
  Scenario: A terms change after step 2 makes step 4 unavailable until Kofi re-approves
    Given Kofi has completed steps 1 to 3 with approval of terms record version 1
    And Ada records AI provider terms record version 2
    When Kofi opens step 4
    Then step 4 is unavailable
    And Kofi sees a banner asking him to review the AI provider terms
    And no resume drafting request is sent for Kofi

  @sad @ac-3.6 @ac-8.4
  Scenario: Re-approving the new terms makes step 4 available again
    Given Kofi's approval of terms record version 1 lapsed because Ada recorded version 2
    When Kofi approves AI provider terms record version 2 from step 2
    Then step 4 is available

  @sad @ac-3.1 @ac-3.7 @ac-8.2 @r1 @w3 @r4
  Scenario: Step 2 is blocked while the Operator has recorded no AI terms
    Given Ada's terms record is absent
    And Kofi has completed step 1
    When Kofi opens step 2
    Then step 2 shows the title and the body of copy slot C-WIZ-S2-NONE as separate elements
    And the "Approve Anthropic" action is unavailable
    And steps 3 to 7 are locked

  @permission @ac-3.7 @r4
  Scenario: The step 2 not-ready page shows no Operator address
    Given Ada's terms record is absent
    And Ada's captured sign-in email is "ada.okafor@gmail.com" and "NOTIFY_TO" is "ada.alerts@okafor.dev"
    And Kofi has completed step 1
    When Kofi opens step 2
    Then the page text contains neither "ada.okafor@gmail.com" nor "ada.alerts@okafor.dev"
    And the page names no email address

  @permission @ac-3.7 @r4
  Scenario Outline: No api response to an invitee carries the Operator's email
    Given Ada's terms record is absent
    And Ada's captured sign-in email is "ada.okafor@gmail.com"
    And Kofi is on onboarding step 2
    When Kofi's dashboard requests "<surface>"
    Then the response does not contain "ada.okafor@gmail.com"

    Examples:
      | surface                         |
      | his profile and capabilities    |
      | his onboarding step states      |
      | the AI terms state              |
      | the consent text                |
      | the step 2 approval refusal     |

  @sad @ac-3.1 @ac-3.7 @r1 @w3
  Scenario: A request to complete step 2 with no terms recorded is refused
    Given Ada's terms record is absent
    And Kofi has completed step 1
    When a request approves AI provider terms for Kofi
    Then the request is refused
    And step 2 is not recorded as complete
    And Kofi's AI terms state is "none_recorded"

  @happy @ac-3.1 @ac-3.7 @r1 @w3
  Scenario: Step 2 opens for approval once the Operator records terms
    Given Ada's terms record is absent
    And Kofi is on onboarding step 2 showing "Eve isn't ready for AI yet"
    When Ada records AI provider terms record version 1
    And Kofi's page next checks for terms
    Then step 2 shows the terms record version 1 with the "Approve Anthropic" action available

  @sad @ac-3.6 @ac-3.8 @r1 @w4
  Scenario Outline: A resume upload that produced no draft does not count, so Kofi can upload again
    Given Kofi has completed steps 1 to 3
    And Kofi's upload of "kofi-mensah-resume.pdf" <failure>
    When Kofi uploads "kofi-mensah-resume.pdf" of 3 pages and 9,400 characters
    Then the upload is accepted
    And a Career Profile draft is produced for Kofi

    Examples:
      | failure                                                |
      | was interrupted by a lost connection                   |
      | was refused for having 21 pages                        |
      | was refused for having 60,001 characters               |
      | was refused as an unreadable file                      |
      | failed before a draft was produced                     |

  @sad @ac-3.6 @ac-3.8 @r1 @w4
  Scenario: Once a draft exists, step 4 shows only the draft for approval
    Given Kofi has completed steps 1 to 3
    And Kofi uploaded "kofi-mensah-resume.pdf" and a Career Profile draft was produced
    And Kofi signed out before approving it
    When Kofi signs in with Google again
    Then the onboarding wizard opens at step 4 showing the draft for approval
    And no resume upload action is available

  @sad @ac-3.6
  Scenario: A Career Profile draft cannot be edited before its first approval
    Given Kofi is on onboarding step 4 with a drafted Career Profile
    When Kofi attempts to edit a drafted fact before approving
    Then the edit is unavailable
    And the approve-as-drafted action is available

  @sad @ac-3.6 @ac-3.8
  Scenario: A second resume cannot replace the first one
    Given Kofi has completed step 4 with "kofi-mensah-resume.pdf"
    When Kofi revisits step 4 and attempts to upload "kofi-mensah-resume-v2.pdf"
    Then the upload is refused
    And Kofi's resume is still "kofi-mensah-resume.pdf"

  @sad @ac-3.11 @r1
  Scenario: A pasted link before the wizard ends is refused with a pointer to the wizard
    Given Kofi has completed steps 1 to 4 and has not ended the wizard
    When Kofi pastes the link "https://boards.greenhouse.io/acme/jobs/1042"
    Then the link is refused with "Finish setup before adding job links." and the action "Go to setup"
    And no posting is saved or evaluated for Kofi

  @sad @ac-3.11
  Scenario: Discovery does not evaluate postings for a Candidate whose wizard has not ended
    Given Kofi has completed steps 1 to 6 and has not ended the wizard
    When the shared discovery fetch runs at "2026-10-22T07:00:00Z"
    Then no posting is evaluated for Kofi
    And no Eligibility result, Match evidence or AI call is recorded for Kofi

  @sad @ac-3.11 @slice-E
  Scenario: Nothing is submitted for a Candidate whose wizard has not ended
    Given Kofi has completed steps 1 to 6 and has not ended the wizard
    When the submission worker runs
    Then no submission is started for Kofi

  @sad @ac-3.12 @until-slice-D @r3
  Scenario: Before slice D the built cost pause refuses step 4 drafting
    Given slices A to C are built and slice D is not
    And the installation's built cost pause is on
    And Kofi has completed steps 1 to 3
    When Kofi uploads "kofi-mensah-resume.pdf" in step 4
    Then no drafting request is sent to the AI provider
    And the upload does not count as Kofi's resume
    And Kofi can upload again once the cost pause lifts

  @sad @ac-3.12 @slice-D @r3
  Scenario: From slice D the Candidate's own cost pause refuses step 4 drafting
    Given Kofi's Candidate cost pause is on
    And Kofi has completed steps 1 to 3
    When Kofi uploads "kofi-mensah-resume.pdf" in step 4
    Then no drafting request is sent to the AI provider
    And Kofi can upload again once his cost pause lifts

  # ── Consent re-accept (r1, W2) ──────────────────────────────

  @sad @ac-3.2 @ac-3.3 @r1 @w2
  Scenario: A new consent version must be accepted at the next sign-in before any other page
    Given Kofi's onboarding is complete and he accepted consent version "consent-2026-10-20"
    And Ada publishes consent version "consent-2026-11-02"
    When Kofi signs in with Google
    Then Kofi is shown the page "Updated terms for using Eve"
    And the page lists the changed paragraphs marked "Changed" above the full current text
    And no other dashboard page opens until Kofi agrees

  @sad @ac-3.2 @ac-3.3 @r1 @w2 @slice-D
  Scenario: Kofi's automation pauses until he accepts the new consent version
    Given Kofi's onboarding is complete and his automation is running
    When Ada publishes consent version "consent-2026-11-02"
    Then a consent pause is set on Kofi
    And no discovery evaluation, document generation or submission starts for Kofi
    And the consent page states "Automation is paused until you agree. Nothing is checked or sent."

  @happy @ac-3.2 @ac-3.3 @r1 @w2 @slice-D
  Scenario: Accepting the new consent version lifts only the consent pause
    Given a consent pause and Kofi's own pause are set on Kofi
    When Kofi ticks the box and chooses "Agree and continue" on consent version "consent-2026-11-02" at "2026-11-03T08:00:00Z"
    Then Kofi's acceptance is stored with version "consent-2026-11-02" and time "2026-11-03T08:00:00Z"
    And the consent pause is lifted
    And Kofi's own pause is still set
    And Kofi sees the toast "Thanks. Your automation can run again."

  @sad @ac-3.2 @ac-3.3 @r1 @w2
  Scenario: Declining the new consent version leaves only export, deletion and sign-out
    Given Ada published consent version "consent-2026-11-02" after Kofi accepted "consent-2026-10-20"
    When Kofi chooses "Not now" on the consent page
    Then Kofi stays signed in on the "Your data" settings
    And the banner "You haven't agreed to the updated terms, so Eve is paused and only your data settings are available." is shown with the action "Review and agree"
    And export, account deletion, the Privacy page and sign-out are available

  @permission @ac-3.2 @r1 @w2
  Scenario Outline: Until Kofi accepts, other Candidate requests are refused with consent required
    Given Kofi has not accepted consent version "consent-2026-11-02"
    When Kofi's browser requests "<area>"
    Then the request returns "409" with the code "consent_required"
    And no data from "<area>" is returned

    Examples:
      | area                 |
      | Job Preferences      |
      | Career Profile       |
      | Application history  |
      | paste a job link     |

  @permission @ac-3.2 @r1 @w2
  Scenario: An open tab is sent to the consent page when a new version is published
    Given Kofi has Application history open
    When Ada publishes consent version "consent-2026-11-02"
    And Kofi navigates to Blocked Applications
    Then Kofi is shown the page "Updated terms for using Eve"

  @permission @ac-3.2 @r1 @w2
  Scenario: The Operator never sees the consent re-accept gate
    Given Ada publishes consent version "consent-2026-11-02"
    When Ada signs in with Google
    Then Ada lands on Home
    And no consent pause is set on Ada

  @empty-state @ac-3.2 @r1 @w2
  Scenario: A Candidate mid-wizard accepts the new version before the wizard resumes
    Given Kofi has completed steps 1 and 2 with consent version "consent-2026-10-20"
    When Ada publishes consent version "consent-2026-11-02"
    And Kofi signs in with Google
    Then Kofi is shown the page "Updated terms for using Eve" before the wizard resumes at step 3

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-3.6
  Scenario Outline: EPIC-0001 resume limits apply unchanged in step 4
    Given Kofi has completed steps 1 to 3
    When Kofi uploads "<file>" with <pages> pages and <characters> characters
    Then the upload is "<result>"

    Examples:
      | file                       | pages | characters | result   |
      | kofi-mensah-resume.pdf     | 20    | 60,000     | accepted |
      | kofi-mensah-resume-21p.pdf | 21    | 58,000     | refused  |
      | kofi-mensah-resume-long.pdf| 12    | 60,001     | refused  |

  @validation @ac-3.6
  Scenario: A non-PDF resume is refused in step 4
    Given Kofi has completed steps 1 to 3
    When Kofi uploads "kofi-mensah-resume.docx"
    Then the upload is refused
    And step 4 stays incomplete

  @validation @ac-3.4 @r1
  Scenario: Invalid Job Preferences in step 3 do not complete the step
    Given Kofi has completed steps 1 and 2
    When Kofi saves step 3 with latest work hour "00:00"
    Then the latest work hour field shows "Choose a time from 01:00 to 23:59."
    And step 3 is not recorded as complete

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-3.5 @r1 @w1
  Scenario Outline: Steps cannot be skipped forward
    Given Kofi has completed steps 1 to <completed>
    When Kofi's onboarding step states are read
    Then step <target> has the state "<state>"

    Examples:
      | completed | target | state     |
      | 1         | 1      | completed |
      | 1         | 2      | available |
      | 1         | 3      | locked    |
      | 2         | 4      | locked    |
      | 3         | 4      | available |
      | 3         | 7      | locked    |
      | 4         | 5      | available |
      | 4         | 6      | locked    |

  @boundary @ac-3.5 @r1 @w1
  Scenario: A skipped step shows as skipped and can be revisited from the step list
    Given Kofi has completed steps 1 to 4 and skipped step 5
    When Kofi opens step 5 from the step list
    Then step 5 has the state "skipped"
    And step 5 opens for editing
    And step 6 has the state "available"

  @boundary @ac-3.5
  Scenario: A direct link to a later step opens the first incomplete step instead
    Given Kofi has completed steps 1 and 2
    When Kofi opens a direct link to onboarding step 6
    Then the onboarding wizard opens at step 3

  @boundary @ac-3.5
  Scenario: A request to save a later step out of order is refused
    Given Kofi has completed steps 1 and 2
    When a request saves step 6 with 1 existing application for Kofi
    Then the request is refused
    And no existing application is stored for Kofi

  @boundary @ac-3.5 @ac-3.10 @r1 @w1
  Scenario: Skipping is unavailable on steps 1 to 4
    Given Kofi has completed steps 1 to 3
    When Kofi is on onboarding step 4
    Then the "Do this later" action is unavailable

  @boundary @ac-3.5 @ac-3.10 @r1 @w1
  Scenario Outline: A request to skip a required step is refused
    Given Kofi has completed steps 1 to <completed>
    When a request skips step <step> for Kofi
    Then the request returns "409" with the code "step_not_skippable"
    And step <step> is not recorded as skipped

    Examples:
      | completed | step |
      | 0         | 1    |
      | 1         | 2    |
      | 2         | 3    |
      | 3         | 4    |

  @boundary @ac-3.4
  Scenario: Resuming after the last required step lands on step 5
    Given Kofi has completed steps 1 to 4 and nothing more
    When Kofi signs in with Google again
    Then the onboarding wizard opens at step 5

  @boundary @ac-3.14
  Scenario Outline: Every wizard step is usable at 360 px width
    Given Kofi's browser viewport is 360 px wide
    And Kofi has reached step <step>
    When Kofi opens step <step>
    Then every field and action on step <step> is reachable without horizontal scrolling
    And no text or control is clipped

    Examples:
      | step |
      | 1    |
      | 2    |
      | 3    |
      | 4    |
      | 5    |
      | 6    |
      | 7    |

  @boundary @ac-3.14
  Scenario: The whole wizard can be completed with the keyboard only
    Given Kofi uses the keyboard only
    When Kofi completes steps 1 to 7
    Then every field, choice, file picker and action was reachable and operable by keyboard
    And keyboard focus was visible at every step
    And Kofi's onboarding is marked complete

  @boundary @ac-3.12 @until-slice-D @r3
  Scenario Outline: Before slice D an invitee's drafting at the built ceiling proceeds and above it pauses everyone
    Given slices A to C are built and slice D is not
    And the October 2026 installation spend is "USD 49.90" against the built ceiling "USD 50.00"
    When Eve estimates Kofi's step 4 drafting at "<estimate>"
    Then the drafting "<result>"

    Examples:
      | estimate | result                                                 |
      | USD 0.10 | proceeds                                               |
      | USD 0.11 | does not start and the installation's cost pause is on |

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-1.9 @ac-3.1
  Scenario: The Operator never sees the onboarding wizard
    Given Ada signs in with Google as the Operator
    When Ada opens the onboarding wizard address directly
    Then Ada is shown the dashboard Home
    And no onboarding step is recorded for Ada

  @permission @ac-3.1
  Scenario: A Candidate whose wizard has not ended is sent back to the wizard
    Given Kofi has completed steps 1 and 2
    When Kofi opens Application history
    Then the onboarding wizard opens at step 3

  @permission @ac-3.4
  Scenario: Another Candidate cannot read or change Kofi's onboarding progress
    Given Wanjiru is a Candidate signed in to the dashboard
    And Kofi has completed steps 1 to 3
    When Wanjiru requests Kofi's onboarding progress by Kofi's Candidate ID
    Then the request returns "404"
    And Kofi's onboarding progress is unchanged

  @permission @ac-3.4
  Scenario: The Operator console shows the onboarding step reached and no step content
    Given Kofi has completed steps 1 to 3
    When Ada opens Kofi's entry in the Operator console
    Then the console shows onboarding step 4 reached
    And the console shows no Job Preferences value, consent text or resume

  @permission @ac-3.1
  Scenario: An unauthenticated request cannot save a wizard step
    Given the request is not authenticated
    When the request attempts to save onboarding step 3
    Then the request is refused
    And no data is returned

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-3.2
  Scenario: Accepting step 1 twice keeps the first acceptance
    Given Kofi accepted consent text version "consent-2026-10-20" at "2026-10-21T08:05:00Z"
    When the same acceptance is submitted again at "2026-10-21T08:05:02Z"
    Then Kofi has one consent acceptance stored at "2026-10-21T08:05:00Z"

  @duplicate @ac-3.4
  Scenario: Saving the same step twice records it complete once
    Given Kofi is on onboarding step 3
    When Kofi saves step 3 twice with the same Job Preferences
    Then step 3 is recorded as complete once
    And Kofi has exactly one Job Preferences record

  @duplicate @ac-3.10
  Scenario: Completing step 7 again after the wizard ended does not reopen the wizard
    Given Kofi's onboarding is complete
    When Kofi changes his Job Sources from the dashboard
    Then Kofi's onboarding stays complete
    And the onboarding wizard does not open on Kofi's next sign-in

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-3.1
  Scenario: A new Candidate starts with no data and step 1 incomplete
    Given Kofi has just completed his first sign-in
    When Kofi's onboarding progress is read
    Then no step is complete
    And Kofi has no Job Preferences, resume, Career Profile, Approved Answers or existing applications

  @empty-state @ac-3.9 @ac-3.10
  Scenario: Completing step 6 with zero existing applications is allowed
    Given Kofi has completed steps 1 to 5
    When Kofi completes step 6 stating he has no existing applications
    Then step 6 is recorded as complete
    And Kofi has 0 existing applications

  @empty-state @ac-3.10
  Scenario: Completing step 7 with every board disabled is allowed and warns of no discovery
    Given Kofi has completed steps 1 to 6
    When Kofi completes step 7 with every catalog board and verified remote board disabled
    Then step 7 is recorded as complete
    And step 7 states that discovery will find no postings for Kofi until a board is enabled

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-3.4 @r1
  Scenario: The same step saved from two browser tabs keeps one consistent result
    Given Kofi has step 3 open in 2 browser tabs, both loaded at preferences version 1
    When Kofi saves daily cap 3 in one tab and daily cap 4 in the other at the same instant
    Then exactly one save is applied and Kofi's preferences are at version 2
    And the other tab shows "Your preferences changed in another tab. Reload to see the latest. Your edits here aren't saved."

  @concurrent @ac-3.5
  Scenario: Progressing in one tab does not let a stale tab skip forward
    Given Kofi has completed steps 1 and 2 and has the wizard open in 2 browser tabs
    When Kofi completes step 3 in the first tab
    And Kofi tries to save step 5 from the second tab
    Then the save is refused because step 4 is incomplete

  @concurrent @ac-3.11 @ac-3.13 @r1 @w5 @slice-D
  Scenario: A wizard ending during a discovery run is first evaluated in the next run
    Given the shared discovery fetch started at "2026-10-22T07:00:00Z" and is evaluating Candidates
    When Kofi ends the wizard at "2026-10-22T07:02:00Z"
    Then no posting from the "2026-10-22T07:00:00Z" run is evaluated for Kofi
    And Kofi's postings are first evaluated in the shared discovery run at "2026-10-23T07:00:00Z"

  @concurrent @ac-3.11 @ac-3.13 @r1 @w5 @slice-D
  Scenario: A link pasted right after the wizard ends mid-run is evaluated immediately
    Given the shared discovery fetch started at "2026-10-22T07:00:00Z" and is evaluating Candidates
    And Kofi ended the wizard at "2026-10-22T07:02:00Z"
    When Kofi pastes the link "https://boards.greenhouse.io/acme/jobs/1042" at "2026-10-22T07:03:00Z"
    Then the posting is evaluated for Kofi without waiting for the next discovery run

  @concurrent @manual @ac-3.4 @r1 @w4
  Scenario: Losing power on the device mid-upload in step 4 resumes cleanly
    Given Kofi has completed steps 1 to 3
    When Kofi's device loses power while "kofi-mensah-resume.pdf" is uploading
    And Kofi signs in with Google again on another device
    Then the onboarding wizard opens at step 4
    And Kofi can upload "kofi-mensah-resume.pdf" without a duplicate-resume refusal

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   85  (84 automated, 1 @manual; 7 tagged @r3 in r3). Earlier: 78 scenarios/outlines (77 automated, 1 @manual); 28 tagged @r1, 7 tagged @r2
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              None
# ─────────────────────────────────────────────────────────────────────
