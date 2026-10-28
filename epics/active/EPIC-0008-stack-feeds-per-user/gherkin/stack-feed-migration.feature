# Source: EPIC-0008 prd.md — User story 6; Acceptance criteria 5.1-5.7, plus 6.3
# Provisional decisions (overnight-decisions.md): OD-1 copy the legacy shared record into the Operator's own row
#   only when the shared row exists and exactly one Candidate has role operator; OD-2 no copy to anyone else;
#   OD-3 keep the legacy shared table unchanged and unread for one release; OD-7 keep invitees' feeds registered
#   before the migration.
# Terms, people and copy rule: see stack-feed-own-record.feature header.
# "The EPIC-0008 migration" is the next-free migration at merge (expected 0022). The new table name is the
#   Architect's (recommended alert_feed_candidate_verification); scenarios say "the per-Candidate Stack posts
#   verification table". Database facts here are asserted by migration and integration tests, not the UI.
# Legacy row used below: verified_on 2026-09-30, verification_basis "Reviewed Google Alerts terms on 30 Sep.",
#   updated_at 2026-09-30T10:15:00Z.

Feature: Migrating the shared Stack posts record into the Operator's own record
  As the Operator
  I want my existing record and feeds to keep working after the change
  So that I don't lose a read or have to record my check again

  # ── Happy path: copy into the Operator only (AC 5.2, 5.3) ───

  @happy @ac-5.2
  Scenario: The legacy row is copied unchanged into the single Operator's own record
    Given the legacy shared record exists with verified_on 2026-09-30, the basis "Reviewed Google Alerts terms on 30 Sep." and updated_at 2026-09-30T10:15:00Z
    And exactly one Candidate, "ada@example.com", has role operator
    And "bola@example.com" and "chidi@example.com" are invited Candidates
    When the EPIC-0008 migration runs
    Then "ada@example.com" has exactly one Stack posts record, with verified_on 2026-09-30, the basis "Reviewed Google Alerts terms on 30 Sep." and updated_at 2026-09-30T10:15:00Z
    And the per-Candidate Stack posts verification table holds exactly one row

  @happy @ac-5.2
  Scenario Outline: No invited Candidate gets a copied record
    Given the legacy shared record exists
    And exactly one Candidate, "ada@example.com", has role operator
    And "<invitee>" is an invited Candidate in state <state>
    When the EPIC-0008 migration runs
    Then "<invitee>" has no Stack posts record

    Examples:
      | invitee            | state    |
      | bola@example.com   | active   |
      | chidi@example.com  | revoked  |

  @happy @ac-5.3
  Scenario: After the migration the Operator's section shows her original date and basis
    Given the legacy shared record exists with verified_on 2026-09-30 and the basis "Reviewed Google Alerts terms on 30 Sep."
    And exactly one Candidate, "ada@example.com", has role operator
    And the EPIC-0008 migration has run
    When "ada@example.com" opens the Stack posts page
    Then the "Alert feeds" section shows "Permitted use recorded 30 Sep 2026" (C-SP-VERIFY-RECORDED)
    And it shows the button "Update"
    And the Alert feed registration form is available

  @happy @ac-5.3
  Scenario: The Operator's live feeds are read at the next scheduled run with no action from her
    Given the legacy shared record exists
    And exactly one Candidate, "ada@example.com", has role operator, with the Alert feeds SFEED_A and SFEED_B read before the deploy
    And the EPIC-0008 migration has run at 10:00 WAT
    And "ada@example.com" has made no request since the deploy
    When the 14:00 WAT run completes
    Then SFEED_A and SFEED_B each received exactly 1 request
    And "ada@example.com"'s Stack posts read run is recorded as completed, not skipped_unverified

  @happy @ac-5.3
  Scenario: The Operator can still register a new feed after the migration with no new record
    Given the legacy shared record exists
    And exactly one Candidate, "ada@example.com", has role operator, with 3 Alert feeds
    And the EPIC-0008 migration has run
    And SFEED_C answers with a valid Atom feed
    When she registers SFEED_C as a Stack posts Alert feed
    Then her Alert feed SFEED_C is stored

  @happy @ac-5.2 @ac-5.3
  Scenario: The Operator's copied record does not touch her Hiring record
    Given the legacy shared record exists
    And exactly one Candidate, "ada@example.com", has role operator and has no Hiring record
    When the EPIC-0008 migration runs
    Then she still has no Hiring record
    And her Hiring Alert feed registration is still refused with "409 alert_feeds_not_verified"

  # ── Sad path: nothing to copy (AC 5.2, 5.7) ─────────────────

  @sad @ac-5.2 @ac-5.7
  Scenario: With no legacy row the migration creates no record
    Given the legacy shared record does not exist
    And exactly one Candidate, "ada@example.com", has role operator
    When the EPIC-0008 migration runs
    Then the per-Candidate Stack posts verification table is empty
    And "ada@example.com" sees "You haven't recorded permitted use" and "Record permitted use" in the Stack posts "Alert feeds" section

  @sad @ac-5.2
  Scenario Outline: With other than exactly one Operator the migration copies nothing
    Given the legacy shared record exists
    And <operators>
    When the EPIC-0008 migration runs
    Then the per-Candidate Stack posts verification table is empty
    And the migration completes without error

    Examples:
      | operators                                                                 |
      | no Candidate has role operator                                            |
      | "ada@example.com" and "bola@example.com" both have role operator          |
      | no Candidate exists                                                       |

  @sad @ac-5.2
  Scenario: Without a copied record the Operator records her check once, like everyone else
    Given the legacy shared record exists
    And no Candidate has role operator when the EPIC-0008 migration runs
    And later "ada@example.com" has role operator and the Alert feed SFEED_A
    When the 08:00 WAT run completes
    Then no request is made to SFEED_A and her run is recorded as skipped_unverified
    And after she records her own Stack posts check, the 14:00 WAT run makes exactly 1 request to SFEED_A

  @sad @ac-5.2
  Scenario: An Operator whose identity state is not active still gets the copy
    Given the legacy shared record exists
    And exactly one Candidate, "ada@example.com", has role operator and identity state revoked
    When the EPIC-0008 migration runs
    Then "ada@example.com" has exactly one Stack posts record copied from the legacy row

  # ── Invitees' legacy feeds wait (AC 5.4, OD-7) ──────────────

  @happy @ac-5.4
  Scenario: An invitee's feeds registered before the migration are kept and are not read
    Given the legacy shared record exists
    And exactly one Candidate, "ada@example.com", has role operator
    And "bola@example.com" registered the Alert feeds SFEED_B and SFEED_C before EPIC-0008, while the legacy shared record existed
    And the EPIC-0008 migration has run
    When the 08:00 WAT run completes
    Then "bola@example.com" still has the Alert feeds SFEED_B and SFEED_C
    And no request is made to SFEED_B or SFEED_C
    And her Stack posts read run is recorded as skipped_unverified

  @happy @ac-5.4 @ac-7.2
  Scenario: An invitee with legacy feeds sees the saved-feeds panel and a read-only feed list
    Given "bola@example.com" registered SFEED_B labelled "Bola React" and SFEED_C labelled "Bola Go" before EPIC-0008
    And the EPIC-0008 migration has run
    When she opens the Stack posts page
    Then the "Alert feeds" section shows C-SP-VERIFY-MISSING-TITLE, the body C-SP-VERIFY-MISSING-BODY-HASFEEDS filled with 2, and the filled button "Record permitted use"
    And "Your feeds" lists "Bola React" with "222333" and "Bola Go" with "444555", each with a Remove button
    And the section shows no Feed URL field, no "Add feed" button and no C-SP-FEEDS-CHANGE-HELP
    And neither row shows the failing state

  @happy @ac-5.4
  Scenario Outline: The saved-feeds panel body counts her feeds, singular and plural
    Given "bola@example.com" has no Stack posts record of her own and <n> Alert feeds registered before EPIC-0008
    When she opens the Stack posts page
    Then the panel body is C-SP-VERIFY-MISSING-BODY-HASFEEDS with {n} = <n>, worded correctly for <n>

    Examples:
      | n  |
      | 1  |
      | 2  |
      | 10 |

  @happy @ac-5.4
  Scenario: Removing a legacy feed without a record works, and removing the last one switches the panel body
    Given "bola@example.com" has no Stack posts record of her own and the single legacy Alert feed "Bola React"
    When she removes "Bola React" and confirms
    Then the toast C-SP-REMOVE-DONE is shown
    And the "Your feeds" list is gone and the panel body is C-SP-VERIFY-MISSING-BODY
    And focus moves to the "Record permitted use" button

  @happy @ac-5.4
  Scenario: After she records her check, the read-only list gains the form
    Given "bola@example.com" has no Stack posts record of her own and the legacy Alert feed "Bola React"
    When she records her own Stack posts check
    Then the section shows "Permitted use recorded" with "Update", "Your feeds" with "Bola React", C-SP-FEEDS-CHANGE-HELP and the registration form
    And focus moves to the Feed URL field

  @happy @ac-5.4
  Scenario: Legacy Stack posts without a record show a note above the list on every page
    Given "bola@example.com" has no Stack posts record of her own and 60 Stack posts stored at registration before EPIC-0008
    When she opens the Stack posts page and then page 2 of "Posts"
    Then on each page a note C-SP-POSTS-UNVERIFIED-NOTE with the link "Go to Alert feeds" (C-SP-POSTS-EMPTY-UNVERIFIED-ACTION) is shown above the first row
    And activating the link moves focus to the "Alert feeds" heading

  @happy @ac-5.4
  Scenario: With her own record the Posts note is not shown
    Given "bola@example.com" has her own Stack posts record and 3 Stack posts
    When she opens the Stack posts page
    Then the "Posts" section shows no C-SP-POSTS-UNVERIFIED-NOTE

  @happy @ac-5.4
  Scenario: After the invitee records her own check, the next scheduled run reads her legacy feeds
    Given "bola@example.com" registered SFEED_B before EPIC-0008
    And the EPIC-0008 migration has run
    And the 08:00 WAT run made no request to SFEED_B
    When she records her own Stack posts check at 09:00 WAT
    And the 14:00 WAT run completes
    Then SFEED_B received exactly 1 request in the 14:00 WAT run
    And its new entries are stored as her Stack posts

  @happy @ac-5.4
  Scenario: An invitee's legacy feeds count toward her limit of 10
    Given "bola@example.com" registered 10 Alert feeds before EPIC-0008
    And the EPIC-0008 migration has run
    And she has recorded her own Stack posts check
    When she registers an 11th valid Alert feed
    Then it is refused with the EPIC-0005 limit refusal

  @happy @ac-5.4
  Scenario: The migration deletes no Alert feed, Stack post or read run
    Given "ada@example.com" has 3 Alert feeds and 40 Stack posts and "bola@example.com" has 2 Alert feeds and 5 Stack posts
    When the EPIC-0008 migration runs
    Then "ada@example.com" still has 3 Alert feeds and 40 Stack posts
    And "bola@example.com" still has 2 Alert feeds and 5 Stack posts
    And every Stack posts read run row is unchanged

  # ── Legacy shared table kept and unused (AC 5.5) ────────────

  @happy @ac-5.5
  Scenario: The legacy shared row is left unchanged by the migration
    Given the legacy shared record exists with verified_on 2026-09-30 and updated_at 2026-09-30T10:15:00Z
    When the EPIC-0008 migration runs
    Then the legacy shared record still exists with verified_on 2026-09-30 and updated_at 2026-09-30T10:15:00Z

  @happy @ac-5.5
  Scenario: No application request or job reads or writes the legacy shared record after EPIC-0008
    Given the EPIC-0008 migration has run
    And the legacy shared record exists
    And database statements are recorded
    When "bola@example.com" lists her Alert feeds, saves her own Stack posts record, registers a feed and removes it
    And the 08:00 WAT run completes and the daily summary is rendered
    Then no recorded statement reads or writes the legacy shared record

  @happy @ac-5.5
  Scenario: A save of her own record never changes the legacy shared row
    Given the legacy shared record exists with the basis "Reviewed Google Alerts terms on 30 Sep."
    And "ada@example.com" has her copied Stack posts record
    When she updates her own Stack posts record to the basis "Re-read the terms on 28 Oct."
    Then the legacy shared record still has the basis "Reviewed Google Alerts terms on 30 Sep."

  @happy @ac-5.5
  Scenario: Deleting the legacy shared row has no effect on any Candidate after EPIC-0008
    Given the EPIC-0008 migration has copied the legacy row to "ada@example.com"
    And "ada@example.com" has the Alert feed SFEED_A
    When the legacy shared row is deleted directly in the database
    And the 08:00 WAT run completes
    Then SFEED_A received exactly 1 request
    And "ada@example.com" still sees "Permitted use recorded 30 Sep 2026" in her Stack posts section

  # ── Down migration (AC 5.6) ─────────────────────────────────

  @happy @ac-5.6
  Scenario: The down migration drops the new table and leaves the legacy row as it was
    Given the legacy shared record exists with verified_on 2026-09-30
    And the EPIC-0008 migration has run and "bola@example.com" has since saved her own Stack posts record
    When the EPIC-0008 migration is rolled back in development
    Then the per-Candidate Stack posts verification table no longer exists
    And the legacy shared record still exists with verified_on 2026-09-30

  @happy @ac-5.6
  Scenario: Up, down, up leaves the same copied record
    Given the legacy shared record exists
    And exactly one Candidate, "ada@example.com", has role operator
    When the EPIC-0008 migration runs, is rolled back and runs again in development
    Then "ada@example.com" has exactly one Stack posts record copied from the legacy row

  # ── New table rules (AC 5.1, 6.3) ───────────────────────────

  @validation @ac-5.1
  Scenario Outline: The per-Candidate table enforces the EPIC-0005 column rules
    Given the EPIC-0008 migration has run
    When a direct insert in "bola@example.com"'s scope stores a Stack posts record with <values>
    Then the database refuses the insert
    And she has no Stack posts record

    Examples:
      | values                                                      |
      | no verified_on                                              |
      | no verification_basis                                       |
      | a verification_basis of "" after trimming                   |
      | a verification_basis of 501 code points                     |
      | a candidate_id that matches no Candidate                    |

  @duplicate @ac-5.1
  Scenario: The table holds at most one row per Candidate
    Given the EPIC-0008 migration has run
    And "bola@example.com" has her own Stack posts record
    When a direct insert in her scope stores a second Stack posts record for her
    Then the database refuses the insert with the primary key on candidate_id
    And she still has exactly one Stack posts record

  @happy @ac-5.1 @ac-6.3
  Scenario: Deleting a Candidate deletes her Stack posts record
    Given "bola@example.com" has her own Stack posts record
    When EPIC-0002 Candidate deletion completes for "bola@example.com"
    Then no Stack posts record with her Candidate id exists
    And "ada@example.com"'s Stack posts record is unchanged

  @permission @ac-5.1 @ac-6.1
  Scenario: The per-Candidate table has forced row-level security with one Candidate policy
    Given the EPIC-0008 migration has run
    When the table's security settings are read
    Then row-level security is enabled and forced
    And it has exactly one policy, equal in its Candidate condition to the Stack posts table's policy
    And the runtime role's grants on it come from migrate-and-grant

  # ── Live deploy (AC 5.7) ────────────────────────────────────

  @happy @ac-5.7
  Scenario: The migration runs in the normal deploy with no manual step
    Given a database at the migration before EPIC-0008 with the legacy shared record and one Operator
    When the normal deploy command runs migrate-and-grant
    Then the EPIC-0008 migration is applied
    And the Operator has her copied Stack posts record
    And no manual SQL or script was run

  @duplicate @ac-5.7
  Scenario: Running migrations again after EPIC-0008 changes nothing
    Given the EPIC-0008 migration has run and copied the legacy row to "ada@example.com"
    And "ada@example.com" has since updated her record to verified_on 2026-10-28
    When migrate-and-grant runs again
    Then "ada@example.com"'s Stack posts record still has verified_on 2026-10-28
    And no other Candidate has a Stack posts record

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @ac-5.3
  Scenario: A scheduled run that starts while the deploy migrates reads the Operator either on the old rule or the new, never neither
    Given the legacy shared record exists and "ada@example.com" is the only Operator with the Alert feed SFEED_A
    When the 08:00 WAT run and the EPIC-0008 deploy overlap
    Then SFEED_A receives exactly 1 request in the 08:00 WAT run or in the next run after the deploy
    And SFEED_A receives at most 1 request per scheduled time

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   33  (33 automated, 0 @manual) — 4 are Scenario Outlines
# Path coverage:     happy, sad, validation, permission, duplicate, concurrent
# Gaps:              None for AC 5.1-5.7. The overlap scenario's exact guarantee depends on the Architect's deploy
#                    order (migrate before the worker starts); flagged in the README.
# ─────────────────────────────────────────────────────────────────────
