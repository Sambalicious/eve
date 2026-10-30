# Source: EPIC-0008 prd.md — User stories 1, 2, 7; Acceptance criteria 1.1-1.6, 6.2, 8.1
# Owner decisions: EPIC-0007 D12 ("There is no operator to validate anything") and D15 (Stack posts Alert feeds
#   move to a per-Candidate permitted-use record), confirmed 2026-10-27 22:11Z. Provisional: OD-4 (Stack posts and
#   Hiring records stay separate), OD-5 (same save, same body, same response shape).
# Terms used in every EPIC-0008 file:
#   - "her own Stack posts record": the Candidate's own Stack posts permitted-use record (verified date, basis,
#     update time; at most one per Candidate; no delete). It alone gates her Stack posts Alert feed registration,
#     her scheduled Stack posts reads and the Stack posts parts of her daily summary.
#   - "her own Hiring record": the EPIC-0007 Phase 3 Hiring feed permitted-use record. Unchanged by this epic.
#   - "the legacy shared record": the EPIC-0005 installation-wide Alert feed verification row. After EPIC-0008 it
#     is kept for one release (OD-3) and no application code reads or writes it.
#   - "the Stack posts permitted-use save": the save of her own Stack posts record (session, CSRF, both fields).
# People: "ada@example.com" is the Operator (role operator); "bola@example.com" and "chidi@example.com" are
#   invited Candidates. All three are active unless a scenario says otherwise.
# Field rules are EPIC-0005's, unchanged (AC 1.2): EPIC-0005 alert-feed-verification.feature is the full depth
#   reference (code points, control, C1, bidi and invisible characters, the 375px dialog). This file proves they
#   hold for every Candidate and adds what is new: no role check, per-Candidate scope, separation from Hiring.
# Copy: slot keys follow ../design-spec.md "Copy slots" (OD-D5, OD-D8). Quoted text for new or changed slots is the
#   design spec's placeholder intent, mirrored from the built Hiring strings (for example "Record permitted use",
#   "Permitted use recorded 21 Oct 2026", "Permitted use saved."). Reused slots quote the built EPIC-0005 text. The
#   EPIC-0008 copy deck wins for the quoted text; the slot key stays the assertion (GH-1, provisional). Retired slots
#   (C-SP-VERIFY-SOURCE, -NONE, -DONE, -WHY, -RECORD, -ACTION) are never shown.

Feature: Each Candidate records and updates her own Stack posts permitted-use check
  As a Candidate, Operator or invitee
  I want to record and update my own check that reading Google Alerts feeds is permitted for my Stack posts Alert feeds
  So that I can add my feeds without waiting for anyone else

  Background:
    Given EPIC-0008 has shipped

  # ── Happy path: record (AC 1.1, 1.3) ────────────────────────

  @happy @ac-1.1 @ac-1.3
  Scenario Outline: Any Candidate records her own Stack posts check from the Alert feeds section
    Given "<candidate>" has no Stack posts record of her own
    And today in WAT is 2026-10-28
    And "<candidate>" is on the Stack posts page
    When she activates "Record permitted use" (C-SP-VERIFY-MISSING-ACTION) in the "Alert feeds" section
    And she enters the date 2026-10-27 and the basis "Read Google's Alerts RSS terms on 27 Oct." and activates "Save permitted use" (C-SP-VERIFY-SUBMIT)
    Then the save is accepted
    And a success toast "Permitted use saved." (C-SP-VERIFY-SAVED) is shown
    And the "Alert feeds" section shows "Permitted use recorded 27 Oct 2026" (C-SP-VERIFY-RECORDED) and the button "Update" (C-SP-VERIFY-UPDATE)
    And the Alert feed registration form is available

    Examples:
      | candidate         |
      | ada@example.com   |
      | bola@example.com  |

  @happy @ac-1.1
  Scenario: "Record permitted use" opens the EPIC-0005 dialog with an empty basis
    Given "bola@example.com" has no Stack posts record of her own
    And today in WAT is 2026-10-28
    And she is on the Stack posts page
    When she activates "Record permitted use"
    Then a dialog titled "Permitted use for your Alert feeds" (C-SP-VERIFY-DIALOG-TITLE) opens
    And it shows the help line C-SP-VERIFY-DIALOG-HELP as its description
    And "Verification date (Required)" holds 2026-10-28 and "Basis for permitted use (Required)" is empty
    And the basis counter shows "0 of 500" (C-SP-VERIFY-BASIS-COUNT)
    And its submit button reads "Save permitted use"
    And it offers no action to delete or clear a record

  @happy @ac-1.3
  Scenario: The basis is stored trimmed
    Given "bola@example.com" has no Stack posts record of her own
    When she saves her Stack posts record dated 2026-10-20 with the basis "   Reviewed Google Alerts terms.   "
    Then her own Stack posts record has the basis "Reviewed Google Alerts terms."

  # ── Happy path: update (AC 1.1, 1.3) ────────────────────────

  @happy @ac-1.1
  Scenario: With her own record the section shows her date and an Update button, and not the basis
    Given "bola@example.com" recorded her own Stack posts record dated 2026-10-21 with the basis "Read Google's terms on 21 Oct."
    When she opens the Stack posts page
    Then the "Alert feeds" section shows "Permitted use recorded 21 Oct 2026" (C-SP-VERIFY-RECORDED)
    And it shows the button "Update" (C-SP-VERIFY-UPDATE) with the accessible name C-SP-VERIFY-UPDATE-SR
    And the page text does not contain "Read Google's terms on 21 Oct."
    And it shows no "Record permitted use" button

  @happy @ac-1.1
  Scenario: "Update" opens the dialog pre-filled with her own record
    Given "bola@example.com" recorded her own Stack posts record dated 2026-10-21 with the basis "Read Google's terms on 21 Oct."
    And she is on the Stack posts page
    When she activates "Update"
    Then a dialog titled "Permitted use for your Alert feeds" opens
    And it holds the date 2026-10-21 and the basis "Read Google's terms on 21 Oct."

  @happy @ac-1.3
  Scenario Outline: A save from "Update" replaces her earlier record
    Given "<candidate>" recorded her own Stack posts record dated 2026-10-15 with the basis "Basis one."
    And today in WAT is 2026-10-28
    When she updates it to the date 2026-10-28 and the basis "Re-read the Alerts terms on 28 Oct."
    Then a success toast "Permitted use saved." is shown
    And she has exactly one Stack posts record, dated 2026-10-28 with the basis "Re-read the Alerts terms on 28 Oct."
    And the section shows "Permitted use recorded 28 Oct 2026"

    Examples:
      | candidate         |
      | ada@example.com   |
      | bola@example.com  |

  @happy @ac-1.3
  Scenario: Updating her record keeps her Stack posts Alert feeds and Stack posts
    Given "bola@example.com" has her own Stack posts record dated 2026-10-15
    And she has the Alert feed labelled "React posts" and 3 Stack posts
    When she updates her Stack posts record to the date 2026-10-20
    Then the save answers with her updated record and the feed "React posts", masked
    And the Alert feed "React posts" is still registered
    And she still has 3 Stack posts

  @happy @ac-1.1
  Scenario: Cancel discards edits in the dialog
    Given "bola@example.com" recorded her own Stack posts record with the basis "Read terms."
    And she has opened the dialog from "Update" and changed the basis to "Something else"
    When she activates "Cancel"
    Then the dialog closes and no save is sent
    And her own Stack posts record still has the basis "Read terms."

  # ── Response of the Alert feeds list (AC 1.5) ───────────────

  @happy @ac-1.5
  Scenario: The Alert feeds list returns her own record as verification
    Given "bola@example.com" recorded her own Stack posts record dated 2026-10-21 with the basis "Bola's basis" at 2026-10-21T09:00:00Z
    When she requests her Stack posts Alert feeds list
    Then its verification is verifiedOn "2026-10-21", verificationBasis "Bola's basis" and updatedAt "2026-10-21T09:00:00.000Z"

  @empty-state @ac-1.5
  Scenario Outline: The Alert feeds list returns verification null when she has no record, whatever other records exist
    Given "bola@example.com" has no Stack posts record of her own
    And <other records>
    When she requests her Stack posts Alert feeds list
    Then its verification is null
    And the "Alert feeds" section shows "You haven't recorded permitted use" (C-SP-VERIFY-MISSING-TITLE) and the button "Record permitted use" (C-SP-VERIFY-MISSING-ACTION)
    And the Alert feed registration form is unavailable

    Examples:
      | other records                                                          |
      | no other record exists                                                 |
      | "ada@example.com" has her own Stack posts record                       |
      | "bola@example.com" has her own Hiring record                           |
      | the legacy shared record exists                                        |
      | all three of the above hold                                            |

  @happy @ac-1.5 @ac-6.2 @r2
  Scenario: The Alert feeds list has exactly the fields verification, feeds, limit and globalPaused and no role field
    Given neither "ada@example.com" nor "bola@example.com" has a Stack posts record of her own
    When each requests her Stack posts Alert feeds list
    Then each response holds exactly the fields verification, feeds, limit and globalPaused
    And neither response holds canRecordVerification, role, isOperator or any other role field
    And neither response holds globalPausedAt, the cost pause or any spend figure

  @happy @ac-1.5 @r2
  Scenario Outline: The Alert feeds list carries the global pause flag for every Candidate
    Given <pause state>
    And "bola@example.com" (invited, without the spend feature) is signed in
    When she requests her Stack posts Alert feeds list
    Then the response has globalPaused <flag>

    Examples:
      | pause state                                                       | flag  |
      | the global pause is on                                            | true  |
      | the global pause is off                                           | false |
      | the global pause is off and the cost ceiling has paused paid work | false |

  @happy @ac-1.5
  Scenario: Another Candidate's update never changes her Alert feeds list
    Given "bola@example.com" recorded her own Stack posts record dated 2026-10-21 with the basis "Bola's basis"
    And "ada@example.com" recorded her own Stack posts record dated 2026-10-01 with the basis "Ada's basis"
    When "ada@example.com" updates her own record to 2026-10-28 with the basis "Ada's new basis"
    Then "bola@example.com"'s Alert feeds list still has verifiedOn "2026-10-21", verificationBasis "Bola's basis" and the same updatedAt

  # ── No role check (AC 1.4) ──────────────────────────────────

  @permission @ac-1.4
  Scenario: The Stack posts permitted-use save has no role check
    Given neither "ada@example.com" (Operator) nor "bola@example.com" nor "chidi@example.com" (invited) has a Stack posts record of her own
    When each saves her own Stack posts record with a valid CSRF token
    Then all three saves answer 200 with the saver's own record
    And no save answers 404 "not_found" or 403

  @permission @ac-1.4
  Scenario: An invited Candidate who saves a valid record is not told the record was not found
    Given "bola@example.com" has no Stack posts record of her own
    And she has opened the dialog from "Record permitted use"
    When she enters the date 2026-10-21 and the basis "Read terms." and activates "Save permitted use"
    Then the dialog closes and "Permitted use saved." is shown
    And the dialog shows no "not found" text and no API error

  @validation @ac-1.2 @ac-1.4
  Scenario Outline: Field errors are returned to every Candidate, Operator or invitee
    Given "<candidate>" has no Stack posts record of her own
    And today in WAT is 2026-10-24
    When a client in her session sends a Stack posts permitted-use save with a valid CSRF token and the body <body>
    Then the response is 400 "bad_request" with the field errors exactly <fieldErrors>
    And the response is not 404 "not_found"
    And she has no Stack posts record

    Examples:
      | candidate        | body                                                                    | fieldErrors                                         |
      | bola@example.com | verifiedOn missing, verificationBasis "Read terms."                     | verifiedOn / missing                                |
      | bola@example.com | verifiedOn "2026-02-30", verificationBasis "Read terms."                | verifiedOn / invalid                                |
      | bola@example.com | verifiedOn "2026-10-25", verificationBasis "Read terms."                | verifiedOn / future_date                            |
      | bola@example.com | verifiedOn "2026-10-21", verificationBasis "  \t "                      | verificationBasis / missing                         |
      | bola@example.com | verifiedOn "2026-10-21", verificationBasis "Read\u0007terms"            | verificationBasis / invalid_characters              |
      | bola@example.com | verifiedOn "2026-10-21", verificationBasis "Read\u202Eterms"            | verificationBasis / invalid_characters              |
      | bola@example.com | verifiedOn "2026-10-21", verificationBasis 501 "a" characters           | verificationBasis / too_long                        |
      | bola@example.com | verifiedOn "2026-10-25", verificationBasis "   "                        | verifiedOn / future_date and verificationBasis / missing |
      | ada@example.com  | verifiedOn "2026-10-25", verificationBasis "   "                        | verifiedOn / future_date and verificationBasis / missing |
      | ada@example.com  | verifiedOn missing, verificationBasis missing                           | verifiedOn / missing and verificationBasis / missing     |

  # ── Validation in the dialog (AC 1.2) ───────────────────────

  @validation @ac-1.2
  Scenario Outline: A refused field shows its error in the dialog, keeps the input and saves nothing
    Given "bola@example.com" has no Stack posts record of her own
    And today in WAT is 2026-10-24
    And she has opened the dialog from "Record permitted use"
    When she enters the date <date> and the basis <basis> and activates "Save permitted use"
    Then the <field> field shows <message>
    And the dialog still holds the date <date> and the basis <basis>
    And she has no Stack posts record

    Examples:
      | date       | basis                              | field                   | message                                                                                                            |
      | (empty)    | "Read Google's terms."             | Verification date       | "Enter the verification date." (C-SP-VERIFY-DATE-ERR)                                                              |
      | 2026-10-25 | "Read Google's terms."             | Verification date       | "Enter today or an earlier date." (C-SP-VERIFY-DATE-FUTURE)                                                        |
      | 2026-10-21 | ""                                 | Basis for permitted use | "Enter the basis for permitted use." (C-SP-VERIFY-BASIS-ERR)                                                       |
      | 2026-10-21 | "   " (spaces only)                | Basis for permitted use | "Enter the basis for permitted use." (C-SP-VERIFY-BASIS-ERR)                                                       |
      | 2026-10-21 | 501 "a" characters                 | Basis for permitted use | "Use 500 characters or fewer." (C-SP-VERIFY-BASIS-LONG)                                                            |
      | 2026-10-21 | "Read\u202Eterms" (a bidi control) | Basis for permitted use | "The basis has hidden characters Eve can't save. Type it again or paste it as plain text." (C-SP-VERIFY-BASIS-ERR-CHARS) |

  @validation @ac-1.2
  Scenario: Every field error is shown at once after one submit
    Given "bola@example.com" has no Stack posts record of her own
    And today in WAT is 2026-10-24
    And she has opened the dialog from "Record permitted use"
    When she enters the date 2026-10-25 and the basis "   " and activates "Save permitted use"
    Then the dialog shows "Enter today or an earlier date." and "Enter the basis for permitted use." together
    And both errors are shown without a second submit

  @validation @ac-1.2 @ac-1.3
  Scenario: An invalid update keeps her earlier record
    Given "bola@example.com" recorded her own Stack posts record dated 2026-10-15 with the basis "Read terms."
    When she updates it to the date 2026-02-30
    Then the date field shows "Enter the verification date."
    And the date field still holds 2026-02-30
    And her own Stack posts record is still dated 2026-10-15 with the basis "Read terms."

  @validation @ac-1.2
  Scenario Outline: A malformed save body is refused as a plain bad request
    Given "bola@example.com" has no Stack posts record of her own
    When a client in her session sends a Stack posts permitted-use save with a valid CSRF token and <body>
    Then the response is 400 "bad_request"
    And she has no Stack posts record
    And "ada@example.com"'s Stack posts record is unchanged

    Examples:
      | body                                                                                  |
      | the JSON array ["2026-10-21", "Read terms."]                                          |
      | the JSON string "2026-10-21"                                                          |
      | a valid date and basis plus the unknown key "candidateId" set to ada's Candidate id   |
      | a valid date and basis plus the unknown key "singleton" set to true                   |

  # ── Boundary (AC 1.2) ───────────────────────────────────────

  @boundary @ac-1.2
  Scenario Outline: The date may be today in WAT but not tomorrow in WAT
    Given "bola@example.com" has no Stack posts record of her own
    And the time is <now>
    When she saves her Stack posts record dated <date> with the basis "Read terms."
    Then the save is <result>

    Examples:
      | now                  | date       | result                                |
      | 2026-10-24T22:59:00Z | 2026-10-24 | accepted                              |
      | 2026-10-24T22:59:00Z | 2026-10-25 | refused with verifiedOn / future_date |
      | 2026-10-24T23:00:00Z | 2026-10-25 | accepted                              |
      | 2026-10-24T23:01:00Z | 2026-10-26 | refused with verifiedOn / future_date |
      | 2026-10-24T23:01:00Z | 2024-02-29 | accepted                              |

  @boundary @ac-1.2
  Scenario Outline: Basis length is measured in code points after trimming
    Given "bola@example.com" has no Stack posts record of her own
    When she saves her Stack posts record dated 2026-10-21 with the basis <basis>
    Then the save is <result>

    Examples:
      | basis                                              | result                                          |
      | 1 "a" character                                    | accepted                                        |
      | 500 "a" characters                                 | accepted                                        |
      | 500 "a" characters with 3 spaces before and after  | accepted and stored as the 500 "a" characters   |
      | 500 "😀" (500 code points)                          | accepted                                        |
      | 501 "a" characters                                 | refused with verificationBasis / too_long       |
      | 499 "a" characters then "🇳🇬" (2 code points)       | refused with verificationBasis / too_long       |
      | "Line one\nLine two\tend"                          | accepted with the line break and tab kept       |

  # ── Sad path: failed saves (AC 1.2) ─────────────────────────

  @sad @ac-1.2
  Scenario Outline: A failed save shows the right message, keeps the input and changes nothing
    Given "bola@example.com" recorded her own Stack posts record with the basis "Read terms."
    And she has changed the basis to "Read the terms again." in the dialog from "Update"
    When the save <outcome>
    Then the dialog shows <message>
    And the dialog still holds the basis "Read the terms again."
    And her own Stack posts record still has the basis "Read terms."

    Examples:
      | outcome                                              | message                                                                        |
      | fails because the network is unavailable             | "Couldn't save permitted use. Nothing changed. Try again." (C-SP-VERIFY-ERR-NET) |
      | answers 500 internal_error                           | "Couldn't save permitted use. Nothing changed. Try again." (C-SP-VERIFY-ERR-NET) |
      | answers a 4xx with the message "Something is wrong." | "Something is wrong." verbatim (C-SP-ERR-API)                                  |
      | answers a 4xx without a message                      | "Couldn't save permitted use. Nothing changed. Try again." (C-SP-VERIFY-ERR-NET) |

  # ── Permission: session and CSRF (AC 1.3) ───────────────────

  @permission @ac-1.3
  Scenario Outline: A save without a session or a valid CSRF token is refused and records nothing
    Given "bola@example.com" has no Stack posts record of her own
    When a client sends a valid Stack posts permitted-use save <condition>
    Then the request is refused with code <code> and message <message>
    And she has no Stack posts record

    Examples:
      | condition                                          | code              | message                                      |
      | with no session and a valid-looking CSRF token     | "unauthenticated" | "Sign in to continue."                       |
      | in her session with no CSRF token                  | "csrf_invalid"    | "The request is missing a valid CSRF token." |
      | in her session with another session's CSRF token   | "csrf_invalid"    | "The request is missing a valid CSRF token." |

  @permission @ac-1.3 @r1
  Scenario: A save with an expired session is refused and records nothing
    Given "bola@example.com" has no Stack posts record of her own
    And her session has expired
    When a client sends a valid Stack posts permitted-use save with that session's cookie and CSRF token
    Then the response is 401 with code "session_expired" and message "Your session ended. Sign in with Google again to continue where you left off."
    And she has no Stack posts record

  @permission @ac-1.3 @r1
  Scenario: A Candidate whose access is revoked cannot save a Stack posts record
    Given "bola@example.com" has no Stack posts record of her own
    And her identity state is revoked under EPIC-0002, which ends her sessions
    When a client sends a valid Stack posts permitted-use save with her old session cookie and CSRF token
    Then the response is 401 with code "session_expired"
    And she has no Stack posts record

  @permission @ac-1.5
  Scenario: The Stack posts Alert feeds list without a session is refused
    Given nobody is signed in
    When a client requests the Stack posts Alert feeds list
    Then the request is refused with code "unauthenticated"

  # ── No delete (AC 1.3) ──────────────────────────────────────

  @boundary @ac-1.3 @r1
  Scenario: Her recorded Stack posts check cannot be deleted
    Given "bola@example.com" recorded her own Stack posts record dated 2026-10-21 with the basis "Read terms."
    When she opens the Stack posts page and the dialog from "Update"
    Then neither offers an action to delete or clear the record
    And a DELETE to the Stack posts permitted-use path in her session with a valid CSRF token answers 400 "bad_request" with no field errors
    And a POST and a PATCH to that path in her session with a valid CSRF token each answer 404 "not_found"
    And a save with no date and no basis is refused with 400 "bad_request" and the field errors verifiedOn / missing and verificationBasis / missing
    And a save with a null date and a null basis is refused with 400 "bad_request" and the field errors verifiedOn / missing and verificationBasis / missing
    And after all of these her record is still dated 2026-10-21 with the basis "Read terms." and the same update time

  # ── Pauses, no outbound, no AI (AC 1.3, 8.1) ────────────────

  @happy @ac-1.3
  Scenario Outline: The Stack posts permitted-use save works during both pauses
    Given "bola@example.com" has no Stack posts record of her own
    And <pause>
    When she records her own Stack posts check
    Then the save is accepted and "Permitted use saved." is shown

    Examples:
      | pause                                  |
      | the global pause is on                 |
      | the cost ceiling has paused paid work  |

  @happy @ac-1.3 @ac-8.1
  Scenario: Recording or updating the check makes no outbound request, calls no AI and spends nothing
    Given outbound requests are recorded with live network blocked
    And "bola@example.com" has no Stack posts record of her own
    When she records her Stack posts check and then updates it
    Then no outbound request was made
    And no AI provider is called
    And no spend is recorded

  # ── Basis privacy (AC 1.6) ──────────────────────────────────

  @permission @ac-1.6
  Scenario: The basis is never logged
    Given log output is captured
    When "bola@example.com" records her Stack posts check with the basis "Basis-marker-3d7a"
    And she updates it with the basis "Basis-marker-8b1c"
    And her Stack posts Alert feeds list is read and the next scheduled run reads her feeds
    Then no log line contains "Basis-marker-3d7a" or "Basis-marker-8b1c"
    And the log records a Stack posts verification save with her Candidate id

  @permission @ac-1.6 @ac-6.1
  Scenario: The basis is returned only to its author
    Given "bola@example.com" recorded her own Stack posts record with the basis "Bola's Stack basis"
    And "ada@example.com" recorded her own Stack posts record with the basis "Ada's Stack basis"
    When each requests her Stack posts Alert feeds list and her Stack posts list, and each daily summary is rendered
    Then only "bola@example.com"'s Alert feeds response contains "Bola's Stack basis"
    And only "ada@example.com"'s Alert feeds response contains "Ada's Stack basis"
    And neither summary and neither Stack posts list response contains either basis

  @permission @ac-1.6
  Scenario: The success toast does not contain the basis
    Given "bola@example.com" has no Stack posts record of her own
    When she records her Stack posts check with the basis "Toast-marker-55e0"
    Then the toast reads "Permitted use saved." and does not contain "Toast-marker-55e0"

  # ── Separate from the Hiring record (AC 6.2, OD-4) ──────────

  @happy @ac-6.2
  Scenario: Saving her Stack posts record never creates or changes her Hiring record
    Given "bola@example.com" has no Stack posts record and no Hiring record of her own
    When she records her Stack posts check dated 2026-10-21
    Then she still has no Hiring record
    And the Hiring view still shows "You haven't recorded permitted use" (C-HP-VERIFY-MISSING-TITLE)
    And her Hiring Alert feed registration is still refused with "409 alert_feeds_not_verified"

  @happy @ac-6.2
  Scenario: Updating her Stack posts record leaves her Hiring record unchanged
    Given "bola@example.com" has her own Hiring record dated 2026-10-01 with the basis "Hiring basis" and her own Stack posts record dated 2026-10-02
    When she updates her Stack posts record to 2026-10-21 with the basis "Stack basis"
    Then her Hiring record is still dated 2026-10-01 with the basis "Hiring basis" and the same update time
    And the Hiring view still shows "Permitted use recorded 1 Oct 2026" (C-HP-VERIFY-DONE)

  @happy @ac-6.2
  Scenario: Saving her Hiring record never creates or changes her Stack posts record
    Given "bola@example.com" has no Stack posts record and no Hiring record of her own
    When she records her own Hiring permitted use from the Hiring view
    Then she still has no Stack posts record
    And the Stack posts "Alert feeds" section still shows "You haven't recorded permitted use" and "Record permitted use"
    And her Stack posts Alert feed registration is still refused with "409 alert_feeds_not_verified"

  @happy @ac-6.2
  Scenario: Updating her Hiring record leaves her Stack posts record unchanged
    Given "bola@example.com" has her own Stack posts record dated 2026-10-02 with the basis "Stack basis" and her own Hiring record dated 2026-10-01
    When she updates her Hiring record to 2026-10-21
    Then her Stack posts record is still dated 2026-10-02 with the basis "Stack basis" and the same update time

  @happy @ac-6.2
  Scenario Outline: Each list's section state follows only its own record
    Given "bola@example.com" <stack> and <hiring>
    When she opens the Stack posts view and the Hiring view
    Then the Stack posts "Alert feeds" section shows <stack state>
    And the "Hiring Alert feeds" section shows <hiring state>

    Examples:
      | stack                                  | hiring                         | stack state                       | hiring state                                         |
      | has her own Stack posts record         | has her own Hiring record      | "Permitted use recorded" and the form         | "Permitted use recorded" and the form                |
      | has her own Stack posts record         | has no Hiring record           | "Permitted use recorded" and the form         | "You haven't recorded permitted use" and no form     |
      | has no Stack posts record              | has her own Hiring record      | "You haven't recorded permitted use" and no form        | "Permitted use recorded" and the form                |
      | has no Stack posts record              | has no Hiring record           | "You haven't recorded permitted use" and no form        | "You haven't recorded permitted use" and no form     |

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-1.3
  Scenario: Saving the same record twice leaves one record with a newer update time
    Given "bola@example.com" saved her Stack posts record dated 2026-10-21 with the basis "Read terms." at 10:00 WAT
    When she saves the same date and basis again at 10:05 WAT
    Then she has exactly one Stack posts record, dated 2026-10-21 with the basis "Read terms."
    And its update time is 10:05 WAT

  @duplicate @ac-1.3
  Scenario: Double-activating "Save permitted use" leaves one record
    Given "bola@example.com" has no Stack posts record of her own
    And she has filled the dialog with the date 2026-10-21 and the basis "Read terms."
    When she activates "Save permitted use" twice in quick succession
    Then she has exactly one Stack posts record
    And at most one "Permitted use saved." toast is shown

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-1.3
  Scenario: When two saves of her record race, the last successful save wins with no conflict prompt
    Given "bola@example.com" has the Stack posts page open in tab A and tab B
    When she saves the basis "From tab A" in tab A and then the basis "From tab B" in tab B
    Then both saves show "Permitted use saved."
    And she has exactly one Stack posts record, with the basis "From tab B"
    And neither tab shows a conflict prompt

  @concurrent @ac-1.3 @ac-6.1
  Scenario: Two Candidates saving at the same moment each get only their own record
    Given neither "ada@example.com" nor "bola@example.com" has a Stack posts record of her own
    When both save their own Stack posts record at the same moment, with the bases "Ada at once" and "Bola at once"
    Then "ada@example.com" has exactly one Stack posts record, with the basis "Ada at once"
    And "bola@example.com" has exactly one Stack posts record, with the basis "Bola at once"
    And neither save waited on the other for longer than 1 second

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   42  (42 automated, 0 @manual) — 13 are Scenario Outlines; r1 changed 3 (tag @r1);
#                    r2 changed 1 and added 1 (tag @r2, OWN-1)
# Path coverage:     happy, sad, validation, boundary, permission, duplicate, empty-state, concurrent
# Gaps:              None for AC 1.1-1.6 and 6.2. Full field-rule depth stays in EPIC-0005
#                    alert-feed-verification.feature, which now runs per Candidate (see README).
# ─────────────────────────────────────────────────────────────────────
