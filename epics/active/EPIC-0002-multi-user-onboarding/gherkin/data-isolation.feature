# Source: EPIC-0002 prd.md — User story 9; Acceptance criteria 6.1–6.7 (with 7.1, 12.1 where an isolation check touches them)
# AC IDs are <section>.<position> in the PRD's acceptance criteria (6.2 = second bullet of section 6).
# Personas:
#   Operator:    Ada Okafor,    Google sub "google-sub-ada-0001",     email "ada.okafor@gmail.com"
#   Candidate A: Kofi Mensah,   Google sub "google-sub-kofi-0101",    email "kofi.mensah@gmail.com",   home country Ghana
#   Candidate B: Wanjiru Kamau, Google sub "google-sub-wanjiru-0102", email "wanjiru.kamau@gmail.com", home country Kenya
# Resource IDs below are illustrative opaque IDs; the contract defines their real format.
# A "404 not-found response" means: status 404 and a body byte-identical to the response for an ID
# that never existed. It names no owner, no resource kind beyond the route, and no field of the resource.
# Rows that depend on unbuilt EPIC-0001 slices 5–7 are split into tagged Examples blocks.

Feature: Data isolation between Candidates
  As a Candidate
  I want my data visible only to me
  So that neither the Operator nor another Candidate can see my resume, answers or applications

  Background:
    Given the multi-Candidate migration has run and Ada is the Operator
    And Kofi is an active Candidate who has completed onboarding
    And Wanjiru is an active Candidate who has completed onboarding

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-6.1
  Scenario Outline: Every record holding Candidate data carries its owner's Candidate ID
    Given Kofi has a "<record kind>" record
    When the record is stored
    Then the record carries Kofi's Candidate ID
    And no stored "<record kind>" record lacks an owning Candidate ID

    Examples:
      | record kind            |
      | Career Profile version |
      | resume upload          |
      | Approved Answer        |
      | salary answer          |
      | Job Preferences        |
      | contact details        |
      | existing application   |
      | Job Source selection   |
      | Eligibility result     |
      | Match evidence         |
      | Tailored Document      |
      | AI call                |
      | onboarding progress    |

    @depends-on-epic-0001-slice-5
    Examples: Submission and Activation Gate records
      | record kind            |
      | Application            |
      | Outcome                |
      | Activation Gate state  |

    @depends-on-epic-0001-slice-7
    Examples: Cost and pause records
      | record kind            |
      | spend entry            |
      | pause state            |

  @happy @ac-6.1
  Scenario Outline: A Candidate's list views return only their own records
    Given Kofi has 3 "<record kind>" records
    And Wanjiru has 4 "<record kind>" records
    When Kofi opens his "<record kind>" list
    Then Kofi sees exactly his 3 records
    And none of Wanjiru's records appear

    Examples:
      | record kind            |
      | Career Profile version |
      | Approved Answer        |
      | existing application   |
      | Tailored Document      |
      | Eligibility result     |

    @depends-on-epic-0001-slice-5
    Examples: Submission records
      | record kind            |
      | Application            |
      | Outcome                |

  @happy @ac-6.1
  Scenario: A write is stored against the Candidate in the session
    Given Kofi is signed in
    When Kofi adds the Approved Answer "Notice period" with the text "4 weeks"
    Then the Approved Answer "Notice period" belongs to Kofi
    And Wanjiru's Approved Answers are unchanged

  # ── Permission: cross-Candidate API access ──────────────────

  @permission @ac-6.2
  Scenario Outline: Reading another Candidate's resource by ID returns a 404 not-found response
    Given Wanjiru owns the "<resource>" with ID "<id>"
    And Kofi is signed in
    When Kofi requests the "<resource>" with ID "<id>"
    Then the response is a 404 not-found response
    And the response is identical to Kofi's request for a "<resource>" ID that never existed

    Examples:
      | resource               | id                  |
      | Career Profile version | cpv_wanjiru_0002    |
      | resume upload          | res_wanjiru_0001    |
      | Approved Answer        | ans_wanjiru_0014    |
      | salary answer          | sal_wanjiru_0001    |
      | contact details        | cnt_wanjiru_0001    |
      | existing application   | exa_wanjiru_0007    |
      | Job Source selection   | jss_wanjiru_0003    |
      | Eligibility result     | elg_wanjiru_0212    |
      | Match evidence         | mte_wanjiru_0212    |
      | Tailored Document      | doc_wanjiru_0031    |
      | onboarding progress    | onb_wanjiru_0001    |

    @depends-on-epic-0001-slice-5
    Examples: Submission and Activation Gate resources
      | resource               | id                  |
      | Application            | app_wanjiru_0009    |
      | Outcome                | out_wanjiru_0004    |
      | Activation Gate sample | gts_wanjiru_0003    |
      | Blocked Application    | app_wanjiru_0011    |
      | Uncertain Submission   | app_wanjiru_0012    |

    @depends-on-epic-0001-slice-7
    Examples: Cost and pause resources
      | resource               | id                  |
      | spend entry            | spd_wanjiru_0040    |
      | pause state            | pse_wanjiru_0001    |

  @permission @ac-6.2
  Scenario Outline: Changing another Candidate's resource by ID returns 404 and changes nothing
    Given Wanjiru owns the "<resource>" with ID "<id>"
    And Kofi is signed in
    When Kofi attempts to "<action>" the "<resource>" with ID "<id>"
    Then the response is a 404 not-found response
    And Wanjiru's "<resource>" with ID "<id>" is unchanged

    Examples:
      | resource               | id               | action                  |
      | Approved Answer        | ans_wanjiru_0014 | edit                    |
      | Approved Answer        | ans_wanjiru_0014 | delete                  |
      | Career Profile version | cpv_wanjiru_0002 | approve                 |
      | Career Profile version | cpv_wanjiru_0002 | edit                    |
      | existing application   | exa_wanjiru_0007 | mark complete           |
      | Tailored Document      | doc_wanjiru_0031 | regenerate              |
      | Job Source selection   | jss_wanjiru_0003 | disable                 |

    @depends-on-epic-0001-slice-5
    Examples: Submission and Activation Gate actions
      | resource               | id               | action                  |
      | Activation Gate sample | gts_wanjiru_0003 | approve                 |
      | Blocked Application    | app_wanjiru_0011 | mark manually completed |
      | Uncertain Submission   | app_wanjiru_0012 | mark not submitted      |
      | Outcome                | out_wanjiru_0004 | edit                    |
      | Application            | app_wanjiru_0009 | approve same-company review |
      | Application            | app_wanjiru_0009 | delete detailed record  |

    @depends-on-epic-0001-slice-7
    Examples: Pause actions
      | resource               | id               | action                  |
      | pause state            | pse_wanjiru_0001 | unpause                 |

  @permission @ac-6.2 @ac-4.1
  Scenario: Job Preferences are reachable only as the signed-in Candidate's own record
    Given Kofi is signed in
    When Kofi requests Job Preferences with Wanjiru's Candidate ID "cand_wanjiru_0102" supplied as a parameter
    Then the response is a 404 not-found response
    And Kofi's own Job Preferences request returns Kofi's home country "Ghana"

  @permission @ac-6.2
  Scenario: Creating a record with another Candidate's ID in the payload stores it for the session Candidate
    Given Kofi is signed in
    When Kofi adds the Approved Answer "Start date" with the text "1 December 2026" and the owner field set to "cand_wanjiru_0102"
    Then the Approved Answer "Start date" belongs to Kofi
    And Wanjiru has no Approved Answer "Start date"

  @permission @ac-6.2 @r1
  Scenario Outline: A Candidate ID supplied anywhere in a request is never used for scoping
    Given Kofi is signed in
    When Kofi lists Approved Answers with Wanjiru's Candidate ID "cand_wanjiru_0102" supplied in the <location>
    Then the list holds only Kofi's Approved Answers

    Examples:
      | location |
      | body     |
      | query    |
      | path     |

  @permission @ac-6.2
  Scenario Outline: A 404 response reveals neither existence nor content
    Given Wanjiru owns the Approved Answer "ans_wanjiru_0014" with the text "Visa status: Kenyan citizen"
    And Kofi is signed in
    When Kofi requests the Approved Answer with ID "<id>"
    Then the response status is "404"
    And the response body contains no "Visa status", no "wanjiru" and no Candidate ID

    Examples:
      | id                 |
      | ans_wanjiru_0014   |
      | ans_never_existed  |

  @permission @ac-6.2
  Scenario: Response timing and headers do not distinguish another Candidate's resource from a missing one
    Given Wanjiru owns the Approved Answer "ans_wanjiru_0014"
    And Kofi is signed in
    When Kofi requests "ans_wanjiru_0014" and "ans_never_existed" 50 times each
    Then both sets of responses have identical status, headers apart from date and request ID, and body

  @permission @ac-6.2 @r1
  Scenario: The build fails when an authenticated route in the route table has no cross-Candidate test
    Given the API's route table at boot includes the authenticated route "export status"
    And the cross-Candidate test registry has no case for "export status"
    When the build runs
    Then the build fails
    And the failure names the route "export status"

  @permission @ac-6.2
  Scenario: The build passes when every authenticated endpoint has a cross-Candidate test
    Given every authenticated endpoint has a cross-Candidate 404 test
    When the build runs
    Then the cross-Candidate coverage check passes

  @permission @ac-6.2
  Scenario: An unauthenticated request for any Candidate's resource is refused without revealing it
    Given no one is signed in
    When a request asks for the Approved Answer with ID "ans_wanjiru_0014"
    Then the request is refused as unauthenticated
    And the response contains no field of the Approved Answer

  @permission @ac-6.2
  Scenario: A revoked Candidate's session can no longer read their own resources
    Given Kofi's access was revoked by the Operator more than 1 minute ago
    When a request with Kofi's former session asks for Kofi's Approved Answer "ans_kofi_0003"
    Then the request is refused as unauthenticated

  # ── Stored files ────────────────────────────────────────────

  @happy @ac-6.4
  Scenario: A Candidate's uploaded resume is stored under their own location
    Given Kofi is signed in
    When Kofi uploads the resume "kofi-mensah-resume.pdf"
    Then "kofi-mensah-resume.pdf" is stored under Kofi's per-Candidate location
    And Kofi can open "kofi-mensah-resume.pdf" from his dashboard

  @permission @ac-6.4
  Scenario Outline: Requesting another Candidate's file returns a 404 not-found response
    Given Wanjiru's resume "wanjiru-kamau-resume.pdf" has file ID "fil_wanjiru_0001"
    And Wanjiru's Tailored Document "wanjiru-kamau-acme-resume.pdf" has file ID "fil_wanjiru_0031"
    And Kofi is signed in
    When Kofi requests a file by <reference> "<value>"
    Then the response is a 404 not-found response
    And no file content is returned

    Examples:
      | reference | value                                    |
      | ID        | fil_wanjiru_0001                         |
      | ID        | fil_wanjiru_0031                         |
      | name      | wanjiru-kamau-resume.pdf                 |
      | name      | wanjiru-kamau-acme-resume.pdf            |
      | path      | ../cand_wanjiru_0102/resume/wanjiru-kamau-resume.pdf |
      | path      | %2e%2e%2fcand_wanjiru_0102%2fresume      |
      | path      | /cand_wanjiru_0102/documents/doc_wanjiru_0031.pdf    |

  @permission @ac-6.4
  Scenario: A file name shared by two Candidates resolves to the requester's own file
    Given Kofi and Wanjiru each uploaded a resume named "resume.pdf" with different content
    And Kofi is signed in
    When Kofi opens "resume.pdf"
    Then the file returned has the SHA-256 of Kofi's "resume.pdf"

  @permission @ac-6.4 @ac-12.1
  Scenario: A data export contains only the requesting Candidate's files and records
    Given Kofi has 1 resume and 6 Tailored Document files
    And Wanjiru has 1 resume and 9 Tailored Document files
    When Kofi generates his data export
    Then the export holds exactly Kofi's resume and his 6 Tailored Document files
    And the export JSON contains no record carrying Wanjiru's Candidate ID

  @permission @ac-6.4 @ac-12.1
  Scenario: Another Candidate's export download returns a 404 not-found response
    Given Wanjiru generated a data export with ID "exp_wanjiru_0001" less than 24 hours ago
    And Kofi is signed in
    When Kofi requests the export with ID "exp_wanjiru_0001"
    Then the response is a 404 not-found response

  # ── Worker jobs ─────────────────────────────────────────────

  @happy @ac-6.3
  Scenario Outline: Every worker job carries the Candidate ID it acts for
    When a "<job>" job is queued for Kofi
    Then the job carries Kofi's Candidate ID
    And the job loads only records carrying Kofi's Candidate ID

    Examples:
      | job                          |
      | Career Profile drafting      |
      | Eligibility evaluation       |
      | Match evaluation             |
      | Tailored Document generation |
      | pasted link processing       |

    @depends-on-epic-0001-slice-5
    Examples: Submission jobs
      | job                          |
      | submission                   |

    @depends-on-epic-0001-slice-6
    Examples: Notification jobs
      | job                          |
      | notification email           |
      | daily summary                |

    @depends-on-epic-0001-slice-7
    Examples: Cost jobs
      | job                          |
      | spend reservation            |

  @sad @ac-6.3
  Scenario: A worker job without a Candidate ID is refused
    Given a "Tailored Document generation" job is queued with no Candidate ID
    When the worker picks up the job
    Then the worker refuses the job
    And the job is logged as refused for a missing Candidate ID
    And no Candidate's record is read or written

  @sad @ac-6.3
  Scenario: A worker job referencing another Candidate's record loads nothing
    Given a "Tailored Document generation" job carries Kofi's Candidate ID
    And the job references Wanjiru's Job Posting evaluation "elg_wanjiru_0212"
    When the worker runs the job
    Then the job fails as not found
    And no Tailored Document is created for Kofi or Wanjiru

  @sad @ac-6.3
  Scenario: The shared posting extraction job carries no Candidate data
    Given the Job Posting "Senior Backend Engineer" at "Paystack" was fetched by the shared daily fetch
    When the shared posting fact extraction job runs
    Then the job carries no Candidate ID
    And the job reads no record carrying a Candidate ID

  @concurrent @ac-6.3
  Scenario: Discovery evaluation for two Candidates at once has no cross-Candidate reads or writes
    Given the shared daily fetch produced 40 Job Postings
    When Eligibility and Match evaluation runs for Kofi and Wanjiru at the same time
    Then every Eligibility result and Match evidence record written for Kofi carries Kofi's Candidate ID
    And every Eligibility result and Match evidence record written for Wanjiru carries Wanjiru's Candidate ID
    And the data access log for Kofi's jobs shows no read of a record carrying Wanjiru's Candidate ID
    And the data access log for Wanjiru's jobs shows no read of a record carrying Kofi's Candidate ID

  @concurrent @ac-6.3
  Scenario: Document generation for two Candidates at once uses each Candidate's own Career Profile
    Given Kofi and Wanjiru each have an eligible strong-Match Job Posting for "Senior Backend Engineer" at "Paystack"
    When Tailored Document generation runs for both at the same time
    Then Kofi's Tailored Documents contain only facts from Kofi's approved Career Profile
    And Wanjiru's Tailored Documents contain only facts from Wanjiru's approved Career Profile

  @concurrent @ac-6.3 @depends-on-epic-0001-slice-5
  Scenario: Submissions for two Candidates queued at once use each Candidate's own answers and documents
    Given Kofi and Wanjiru have each passed their own Activation Gate
    And both have an Application queued for the same Paystack requisition "PSK-2291"
    When the submission jobs for both Applications run
    Then Kofi's form is filled only with Kofi's Approved Answers, contact details and Tailored Documents
    And Wanjiru's form is filled only with Wanjiru's Approved Answers, contact details and Tailored Documents

  # ── Per-Candidate duplicate, cap and gate rules ─────────────

  @duplicate @ac-6.5 @depends-on-epic-0001-slice-5
  Scenario: Two Candidates may each apply once to the same requisition
    Given Kofi has a Confirmed Submission for Paystack requisition "PSK-2291"
    And Wanjiru has passed her Activation Gate
    When Wanjiru's evaluation ranks the Paystack requisition "PSK-2291" as eligible with a strong Match
    Then Wanjiru's Application for "PSK-2291" is queued for submission
    And it is not refused as a duplicate

  @duplicate @ac-6.5 @depends-on-epic-0001-slice-5
  Scenario: The duplicate requisition rule still refuses a Candidate's own second Application
    Given Kofi has a Confirmed Submission for Paystack requisition "PSK-2291"
    When Kofi pastes the link to Paystack requisition "PSK-2291"
    Then no second Application is created for Kofi
    And Kofi sees the existing Application for "PSK-2291"

  @happy @ac-6.5 @depends-on-epic-0001-slice-5
  Scenario: The same-company review considers only the Candidate's own Applications
    Given Kofi has an active Application at "Paystack" for requisition "PSK-2291"
    And Wanjiru has no Application at "Paystack"
    When Wanjiru's evaluation queues Paystack requisition "PSK-3010"
    Then Wanjiru's Application for "PSK-3010" needs no same-company review

  @boundary @ac-6.5 @depends-on-epic-0001-slice-5
  Scenario: One Candidate reaching their daily cap does not consume another Candidate's cap
    Given Kofi's daily cap is 3 and Kofi has 3 automatic submissions today in "Africa/Accra"
    And Wanjiru's daily cap is 5 and Wanjiru has 0 automatic submissions today in "Africa/Nairobi"
    When Wanjiru has 2 eligible queued Applications
    Then both of Wanjiru's Applications are submitted today
    And Kofi's next queued Application carries to his next day

  @permission @ac-6.5 @depends-on-epic-0001-slice-5
  Scenario: One Candidate passing the Activation Gate does not enable another's automatic submission
    Given Kofi has passed his Activation Gate
    And Wanjiru has 3 of 5 Activation Gate samples counted
    When Wanjiru's evaluation queues an eligible strong-Match Application
    Then Wanjiru's Application is not submitted automatically
    And Wanjiru's Activation Gate status shows 3 of 5 samples

  # ── AI prompts ──────────────────────────────────────────────

  @permission @ac-6.6
  Scenario Outline: An AI call made for one Candidate contains no other Candidate's data
    Given Kofi's Career Profile includes the fact "Led migration of Hubtel checkout to React Native"
    And Wanjiru's Career Profile includes the fact "Built M-Pesa reconciliation service in Go"
    And Wanjiru's Approved Answer "Notice period" is "60 days"
    And Wanjiru's pay floor is "EUR 4,000 per month gross"
    When a "<call>" AI call is made for Kofi
    Then the outbound prompt contains no fact, answer or preference of Wanjiru
    And the outbound prompt does not contain "M-Pesa reconciliation", "60 days" or "EUR 4,000"

    Examples:
      | call                         |
      | Career Profile drafting      |
      | Match evaluation             |
      | Tailored Document generation |

    @depends-on-epic-0001-slice-5
    Examples: Submission calls
      | call                         |
      | form filling                 |

  @permission @ac-6.6
  Scenario: The shared posting fact extraction prompt contains no Candidate's data
    Given Kofi and Wanjiru both have approved Career Profiles and Job Preferences
    When shared posting fact extraction runs for the Job Posting "Senior Backend Engineer" at "Paystack"
    Then the outbound prompt contains only the posting text and extraction instructions
    And it contains no Career Profile fact, Approved Answer or Job Preference of any Candidate

  # ── Logs and error reports ──────────────────────────────────

  @permission @ac-6.7
  Scenario Outline: Logs and error reports carry Candidate IDs, never career data
    Given Kofi's "<content kind>" contains the text "<text>"
    When a "<job>" job for Kofi fails with an error
    Then the log entry and error report contain Kofi's Candidate ID
    And they do not contain "<text>"

    Examples:
      | content kind               | text                                        | job                          |
      | Career Profile fact        | Led migration of Hubtel checkout             | Tailored Document generation |
      | Approved Answer            | Ghanaian citizen, no visa required           | Match evaluation             |
      | Tailored Document text     | Dear Paystack hiring team                    | Tailored Document generation |
      | Eligibility analysis       | Remote, open to candidates in Ghana          | Eligibility evaluation       |

  @permission @ac-6.7
  Scenario: A refused cross-Candidate request is logged without the requested resource's content
    Given Kofi is signed in
    When Kofi requests Wanjiru's Approved Answer "ans_wanjiru_0014"
    Then the access log records Kofi's Candidate ID, the route and status "404"
    And the access log contains no text of Wanjiru's Approved Answer

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-6.2
  Scenario: A new Candidate with no records sees empty lists, not another Candidate's records
    Given Kwame Asante has just accepted his invite and has no records
    And Kofi and Wanjiru each have 9 Applications and 14 Approved Answers
    When Kwame opens his Approved Answers list
    Then the list is empty
    And the empty state is shown

  @empty-state @ac-6.3
  Scenario: Evaluation for a Candidate with no enabled Job Sources reads no other Candidate's selections
    Given Kofi has disabled every catalog board and remote board
    And Wanjiru has every board enabled
    When the daily evaluation runs after the shared fetch
    Then Kofi receives no Eligibility results from catalog or remote boards
    And Wanjiru's evaluation proceeds over her enabled boards

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-6.1
  Scenario: Two Candidates signed in at the same time each see only their own data
    Given Kofi is signed in on one browser
    And Wanjiru is signed in on another browser
    When both open Home at the same time
    Then Kofi's Home shows only Kofi's records
    And Wanjiru's Home shows only Wanjiru's records

  @concurrent @ac-6.1
  Scenario: Simultaneous writes by two Candidates are each stored against their own Candidate
    Given Kofi and Wanjiru are both signed in
    When Kofi saves the Approved Answer "Notice period" as "4 weeks" and Wanjiru saves "Notice period" as "60 days" at the same moment
    Then Kofi's "Notice period" is "4 weeks"
    And Wanjiru's "Notice period" is "60 days"

  @concurrent @manual @ac-6.1
  Scenario: A session cookie copied into another browser is bound to its own Candidate only
    Given Kofi is signed in on one browser
    And Wanjiru is signed in on another browser
    When Wanjiru's session cookie is replaced with Kofi's in the second browser
    Then the second browser shows Kofi's data only
    And no request in either browser returns records of both Candidates
    # Manual: confirms session binding is by session, never by a client-supplied Candidate ID.

  @concurrent @ac-6.5 @depends-on-epic-0001-slice-5
  Scenario: Two Candidates submitting to the same requisition at the same moment each get one Application
    Given Kofi and Wanjiru each have an eligible Application queued for Paystack requisition "PSK-2291"
    When both submission jobs reach the duplicate check at the same moment
    Then Kofi has exactly one Application for "PSK-2291"
    And Wanjiru has exactly one Application for "PSK-2291"

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   41  (40 automated, 1 @manual); outlines expand across tagged Examples blocks
# Path coverage:     happy, sad, validation (worker refusal), boundary, permission,
#                    duplicate, empty-state, concurrent
# r1:                DI1 confirmed (timing is Security's call, not asserted); DI2 route-table
#                    registry per architecture.r1; DI3 confirmed (session Candidate always wins).
# Gaps:              None
# ─────────────────────────────────────────────────────────────────────
