# Revision r4 (2026-10-21)
# Revision r3 (2026-10-21)
# Revision r2 (2026-10-21)
# Source: EPIC-0002 prd.r4.md — User stories 2, 6, 9; Acceptance criteria 8.1–8.5 (with 1.9, 3.1, 3.6, 5.21, 6.9, 7.1, 7.2, 7.4)
# AC IDs are <section>.<position> in prd.r4.md's acceptance criteria (8.2 = second bullet of section 8).
#   r2 changed only cross-references to other sections; section 8 is unchanged.
# Personas:
#   Operator and Candidate: Ada Okafor, "ada.okafor@gmail.com".
#   Invitee Candidates: Wanjiru Kamau, "wanjiru.kamau@gmail.com"; Kofi Boateng, "kofi.boateng@gmail.com".
# The terms record is the one shared record the Operator keeps: provider (Anthropic), date checked,
# training line, retention line and what is sent. Each change creates a new version.
# "Career data" = resume text, Career Profile, Approved Answers, salary answers, Job Preferences,
# contact details, existing applications, and any document or form content derived from them.
# "Paid AI work" for a Candidate = resume drafting, Match, Tailored Documents and form filling.
# Copy is in design-spec.r1.md; scenarios assert state, not strings. The EPIC-0001 terms text is used
# as version 1's training and retention lines.
# r1 decisions: A1 no new AI request after a lapse, running requests finish; A2 recording new terms is
# not the Operator's approval, so shared extraction stops until the Operator approves as a Candidate;
# A3 every terms field required, "date checked" not in the future; A4 the console shows approval state;
# A5 an identical save creates no new version.
# Match, documents and resume drafting exist today. Form filling is built in EPIC-0001 slice 5 and runs per
#   Candidate from EPIC-0002 slice E; scenarios that need it carry @slice-E.

Feature: AI provider approval per Candidate
  As a Candidate
  I want my career data sent to the AI provider only after I approve the Operator's current terms record
  So that I decide whether my resume and answers leave the server

  Background:
    Given Ada is the Operator and a Candidate
    And the Anthropic API key is set in the server environment
    And the terms record version 1 lists provider "Anthropic", date checked "2026-10-16", the training line "Training: Anthropic doesn't train on API inputs and outputs by default. Thumbs-up or thumbs-down feedback is kept for 5 years and may be used.", the retention line "Retention: inputs and outputs are deleted within 30 days, except content flagged under Anthropic's Usage Policy, which can be kept up to 2 years." and a "What's sent" line

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-7.4 @ac-8.1
  Scenario: The Operator records the provider terms once as the shared terms record
    Given Ada is signed in to the Operator console
    When Ada records a new terms record with provider "Anthropic", date checked "2026-10-20", a training line, a retention line and a "What's sent" line
    Then the current terms record is version 2 dated "2026-10-20"
    And exactly one current terms record exists for the installation
    And an audit log entry records the action, the time, and old version 1 and new version 2

  @happy @ac-3.1 @ac-8.2
  Scenario: An invitee approves the current terms record in onboarding step 2
    Given Wanjiru has accepted an invite and completed onboarding step 1
    And Wanjiru has not approved any terms record
    When Wanjiru approves the terms record version 1 in onboarding step 2 on "2026-10-20"
    Then Wanjiru's approval is stored with terms record version 1 and the time of approval
    And onboarding step 2 is complete for Wanjiru

  @happy @ac-8.2
  Scenario: A Candidate approves the current terms record from Settings
    Given Wanjiru's approval lapsed when the terms record changed to version 2
    And Wanjiru is signed in to the dashboard
    When Wanjiru approves the terms record version 2 from Settings
    Then Wanjiru's approval is stored with terms record version 2
    And Wanjiru's paid AI work may start again

  @happy @ac-6.9 @ac-8.2
  Scenario: After approval, a Candidate's career data goes to the provider in prompts containing only their data
    Given Wanjiru approved terms record version 1
    And Kofi approved terms record version 1
    When Eve drafts a Career Profile from Wanjiru's resume "wanjiru-kamau-resume.pdf"
    Then the request goes to "Anthropic"
    And the request contains no fact, answer or preference of Kofi or Ada

  @happy @ac-8.4
  Scenario: Changing the terms record lapses every Candidate's approval
    Given Ada, Wanjiru and Kofi each approved terms record version 1
    When Ada records terms record version 2
    Then Ada's approval has lapsed
    And Wanjiru's approval has lapsed
    And Kofi's approval has lapsed

  @happy @ac-8.4
  Scenario Outline: A Candidate whose approval lapsed sees a banner asking them to review the new terms
    Given <candidate> approved terms record version 1
    And Ada has recorded terms record version 2
    When <candidate> signs in and opens Home
    Then a banner asks <candidate> to review the AI provider terms version 2
    And the banner links to the AI provider approval in Settings

    Examples:
      | candidate |
      | Ada       |
      | Wanjiru   |

  @happy @ac-5.21 @ac-8.5
  Scenario: Shared posting fact extraction runs under the Operator's approval and carries no Candidate data
    Given Ada approved terms record version 1
    And Wanjiru and Kofi have not approved any terms record
    When discovery extracts posting facts for the Job Posting "Senior Backend Engineer" at "Paystack"
    Then the extraction request goes to "Anthropic"
    And the request contains only the posting's own text and URL
    And the request contains no Career Profile fact, Approved Answer, Job Preference or contact detail of any Candidate

  @happy @ac-5.21 @ac-8.5
  Scenario: Shared extraction results are reused for every Candidate, including ones who have not approved
    Given Ada approved terms record version 1
    And the posting facts for "Senior Backend Engineer" at "Paystack" were extracted once
    When Kofi approves terms record version 1 and his evaluation runs
    Then Kofi's Eligibility evaluation uses the stored posting facts
    And no second extraction request is made for that posting

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-8.2 @ac-8.3
  Scenario Outline: With no approval, no request containing that Candidate's data leaves the server
    Given Ada and Kofi approved terms record version 1
    And Wanjiru has not approved any terms record
    When Eve attempts to <action> for Wanjiru
    Then zero outbound provider requests containing Wanjiru's data are made
    And the action does not proceed for Wanjiru

    Examples:
      | action                                                         |
      | draft a Career Profile from "wanjiru-kamau-resume.pdf"         |
      | run Match for a Job Posting against her Career Profile         |
      | generate Tailored Documents                                    |
      | match Approved Answers to form questions                       |

  @sad @ac-8.3
  Scenario: Over a full discovery run, zero provider requests contain an unapproved Candidate's data
    Given the Anthropic API key is set
    And Ada and Kofi approved terms record version 1
    And Wanjiru has not approved any terms record
    And Wanjiru has a saved Career Profile draft, Approved Answers and Job Preferences
    When discovery, Match and document generation run for every Candidate
    Then the count of outbound provider requests containing any of Wanjiru's data is 0
    And provider requests for Ada and Kofi are made

  @sad @ac-8.4 @slice-E
  Scenario Outline: Paid AI work stops for a Candidate whose approval lapsed
    Given Wanjiru approved terms record version 1
    And Ada has recorded terms record version 2
    And Wanjiru has not approved version 2
    When Eve attempts <work> for Wanjiru
    Then the work does not start
    And zero outbound provider requests containing Wanjiru's data are made

    Examples:
      | work                         |
      | Match                        |
      | Tailored Documents           |
      | form filling                 |

  @sad @ac-8.4 @slice-E @r1
  Scenario: A lapsed approval mid form filling lets the running request finish and starts no new one
    Given Eve is filling the form for Wanjiru's requisition "FW-221" and has not clicked submit
    And one provider request for that form is running
    When Ada records terms record version 2 and Wanjiru's approval lapses
    Then the running provider request finishes
    And no new provider request containing Wanjiru's data starts for that attempt
    And Wanjiru's Application for requisition "FW-221" is not submitted

  @sad @ac-8.4 @r1
  Scenario: A Match request already running when approval lapses finishes
    Given Wanjiru approved terms record version 1
    And a Match request for Wanjiru's Job Posting "Senior Backend Engineer" at "Paystack" is running
    When Ada records terms record version 2 and Wanjiru's approval lapses
    Then the running Match request finishes
    And no new provider request containing Wanjiru's data starts

  @sad @ac-8.4 @ac-8.5 @r1
  Scenario: Recording new terms is not the Operator's approval of them
    Given Ada approved terms record version 1
    When Ada records terms record version 2
    Then Ada has no approval for version 2
    And Ada sees the banner asking her to review the AI provider terms version 2

  @sad @ac-8.4 @ac-8.5 @r1
  Scenario: Shared posting extraction stops until the Operator approves the new terms version
    Given Ada approved terms record version 1
    And Wanjiru approved terms record version 1
    And Ada has recorded terms record version 2
    And Wanjiru has approved version 2
    And Ada has not approved version 2
    When discovery attempts to extract posting facts for a new Job Posting
    Then the extraction does not start
    And zero outbound provider requests are made for that posting

  @happy @ac-8.5 @r1
  Scenario: Shared posting extraction resumes once the Operator approves the new version
    Given Ada has recorded terms record version 2 and has not approved it
    And 3 new Job Postings are waiting for posting fact extraction
    When Ada approves terms record version 2 as a Candidate
    Then posting facts are extracted for the 3 waiting Job Postings

  @sad @ac-3.6 @ac-8.2
  Scenario: Resume upload is unavailable until the Candidate approves the terms record
    Given Wanjiru has completed onboarding step 1
    And Wanjiru has not approved any terms record
    When a request from Wanjiru's session asks to upload "wanjiru-kamau-resume.pdf"
    Then the upload is refused
    And no file is stored for Wanjiru
    And zero outbound provider requests containing Wanjiru's data are made

  @sad @ac-8.2
  Scenario: Cancelling the approval leaves the Candidate unapproved
    Given Wanjiru is on onboarding step 2
    When Wanjiru selects approve and cancels the confirmation
    Then Wanjiru has no stored approval
    And onboarding step 2 is still incomplete

  @sad @ac-8.2
  Scenario: Approving a superseded version is refused
    Given Ada has recorded terms record version 2
    And Wanjiru's page still shows version 1
    When Wanjiru submits an approval for terms record version 1
    Then the approval is refused because a newer terms record exists
    And Wanjiru has no approval for version 2
    And Wanjiru is shown terms record version 2

  @sad @ac-8.1
  Scenario: The API key never appears in the dashboard, the terms record or the console
    Given Ada is signed in to the Operator console
    When Ada opens the AI provider terms record
    Then the page and its API response contain no Anthropic API key
    And the terms record form offers no field for an API key

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-8.1 @r1
  Scenario Outline: A terms record with a missing field is refused
    Given Ada is signed in to the Operator console
    When Ada records a new terms record with <field> left empty
    Then the record is refused with a message naming the <field> field
    And the current terms record is still version 1
    And no Candidate's approval lapses

    Examples:
      | field          |
      | provider       |
      | date checked   |
      | training line  |
      | retention line |
      | What's sent    |

  @validation @ac-8.1
  Scenario: A terms record naming a provider other than Anthropic is refused
    Given Ada is signed in to the Operator console
    When Ada records a new terms record with provider "OpenAI"
    Then the record is refused
    And the current terms record is still version 1

  @validation @boundary @ac-8.1 @r1
  Scenario Outline: The terms record "date checked" cannot be in the future
    Given Ada is signed in to the Operator console
    And today in UTC is "2026-10-20"
    When Ada records a new terms record with date checked "<date>" and every other field filled
    Then the record is "<result>"

    Examples:
      | date       | result   |
      | 2026-10-19 | accepted |
      | 2026-10-20 | accepted |
      | 2026-10-21 | refused  |

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-8.4
  Scenario: Approval lapses exactly when the new version is recorded
    Given Wanjiru approved terms record version 1
    And Ada records terms record version 2 at "2026-10-20T10:00:00Z"
    When Eve attempts Match for Wanjiru at "2026-10-20T10:00:01Z"
    Then the Match does not start

  @boundary @ac-8.2 @ac-8.4
  Scenario: Approving the new version restores paid AI work immediately
    Given Wanjiru's approval lapsed when Ada recorded terms record version 2
    When Wanjiru approves version 2 at "2026-10-20T11:00:00Z"
    And Eve attempts Match for Wanjiru at "2026-10-20T11:00:01Z"
    Then the Match proceeds
    And the banner asking Wanjiru to review the terms is no longer shown

  @boundary @ac-1.9 @ac-8.4
  Scenario: The migrated Operator's carried-over approval is bound to terms record version 1
    Given the multi-Candidate migration has run
    And before migration the singleton AI provider approval was dated "2026-10-18"
    When Ada opens Settings
    Then Ada's approval is stored with terms record version 1
    And Ada's paid AI work proceeds without a banner

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-7.1 @ac-8.1
  Scenario: A Candidate who is not the Operator cannot change the terms record
    Given Wanjiru is signed in to the dashboard
    When a request from Wanjiru's session asks to record a new terms record
    Then the request returns "404"
    And the current terms record is still version 1
    And no Candidate's approval lapses

  @permission @ac-6.2 @ac-8.2
  Scenario: A Candidate cannot approve the terms on another Candidate's behalf
    Given Kofi is signed in to the dashboard
    And Wanjiru has not approved any terms record
    When a request from Kofi's session asks to approve terms record version 1 for Wanjiru
    Then the request returns "404"
    And Wanjiru has no stored approval

  @permission @ac-7.4 @ac-8.2
  Scenario: The Operator cannot approve the terms on a Candidate's behalf
    Given Ada is signed in to the Operator console
    And Wanjiru has not approved any terms record
    When a request from Ada's session asks to approve terms record version 1 for Wanjiru
    Then the request returns "404"
    And Wanjiru has no stored approval

  @permission @ac-8.2
  Scenario: An unauthenticated request cannot approve the terms
    Given the request is not authenticated
    When the request attempts to approve terms record version 1
    Then the request is refused

  @permission @ac-7.2 @ac-8.2 @r1
  Scenario Outline: The Operator console shows each Candidate's AI terms approval state, never their career data
    Given the current terms record is version 2
    And <setup>
    When Ada opens the Operator console
    Then Wanjiru's row shows AI terms approval "<state>"
    And the console response for Wanjiru contains no Career Profile, resume, Approved Answer or preference value

    Examples:
      | setup                                       | state                            |
      | Wanjiru approved terms record version 2     | approved for the current version |
      | Wanjiru approved only terms record version 1 | lapsed                           |
      | Wanjiru has never approved a terms record   | never approved                   |

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-8.2
  Scenario: Approving the same version twice keeps one approval
    Given Wanjiru approved terms record version 1 at "2026-10-20T09:00:00Z"
    When Wanjiru approves terms record version 1 again at "2026-10-20T09:05:00Z"
    Then Wanjiru has exactly one approval for version 1
    And its time is "2026-10-20T09:00:00Z"

  @duplicate @ac-8.1 @ac-8.4 @r1
  Scenario: Re-saving an unchanged terms record creates no new version
    Given Ada is signed in to the Operator console
    And Ada and Wanjiru approved terms record version 1
    When Ada saves the terms record with every field unchanged
    Then the current terms record is still version 1
    And Ada's approval has not lapsed
    And Wanjiru's approval has not lapsed
    And shared posting extraction continues

  @boundary @ac-8.1 @ac-8.4 @r1
  Scenario: Changing one character of one field creates a new version and lapses every approval
    Given Ada is signed in to the Operator console
    And Wanjiru approved terms record version 1
    When Ada saves the terms record with only the retention line changed from "30 days" to "31 days"
    Then the current terms record is version 2
    And Wanjiru's approval has lapsed

  @duplicate @ac-8.4
  Scenario: Two terms changes before a Candidate re-approves need only approval of the latest
    Given Wanjiru approved terms record version 1
    And Ada has recorded terms record versions 2 and 3
    When Wanjiru approves terms record version 3
    Then Wanjiru's paid AI work may start
    And Wanjiru has no approval for version 2

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-8.2
  Scenario: A new Candidate starts with no approval and no paid AI work
    Given Kofi has just accepted an invite
    When Kofi signs in for the first time
    Then Kofi has no stored approval
    And no provider request containing Kofi's data has been made

  @empty-state @ac-8.3 @ac-8.5 @r1
  Scenario: With no invitee approved, shared extraction still runs under the Operator's approval
    Given Ada approved terms record version 1
    And Wanjiru and Kofi have not approved any terms record
    And Ada's Candidate pause is on
    When the shared fetch at "2026-10-20T07:00:00Z" finds 12 new Job Postings
    Then posting facts are extracted for the 12 Job Postings
    And no provider request contains Wanjiru's or Kofi's data

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-8.3 @ac-8.4 @r1
  Scenario: A terms change during a running discovery run stops new requests for lapsed Candidates
    Given Wanjiru approved terms record version 1
    And Match is running for Wanjiru across 10 Job Postings
    When Ada records terms record version 2 while the 5th posting's Match request is running
    Then the 5th posting's Match request finishes
    And no provider request containing Wanjiru's data starts after version 2 is recorded
    And postings 6 to 10 wait until Wanjiru approves version 2

  @concurrent @manual @ac-8.2 @ac-8.4
  Scenario: A Candidate approving while the Operator records a new version ends unapproved for the new version
    Given Wanjiru is viewing terms record version 1
    When Wanjiru approves version 1 at the same moment Ada records version 2
    Then Wanjiru has no approval for version 2
    And Wanjiru's paid AI work does not start until she approves version 2

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   39  (38 automated, 1 @manual)
# Path coverage:     happy, sad, validation, boundary, permission,
#                    duplicate, empty-state, concurrent
# Gaps:              None open. A1 to A5 closed in r1 (prd.r1.md). Copy is in design-spec.r1.md;
#                    scenarios assert state, not strings.
# ─────────────────────────────────────────────────────────────────────
