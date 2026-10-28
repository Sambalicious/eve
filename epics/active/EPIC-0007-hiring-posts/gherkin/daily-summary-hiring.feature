# Source: EPIC-0007 prd.md — User story 4; Acceptance criteria 4.1-4.2 (Phase 1), 9.1-9.2 (Phase 3), 10.4
# Owner decision D6: the summary shows hiring links for the first target Role family in EPIC-0006 display order.
# The summary's existing "Stack posts" section (EPIC-0005 AC 8) gains, in order after its search links:
#   a "Hiring search links" part (Phase 1) and a "Hiring posts" part (Phase 3, only when the summary
#   Candidate has her own permitted-use record; r4, D14).
# "New" uses the EPIC-0005 AC 8.2 boundary: first seen after the last summary actually sent, else the past
#   24 hours. Untrusted titles are escaped and capped as in EPIC-0005 AC 8.4.
# Which non-Operator Candidates receive the summary is EPIC-0002 slice F's rule; scenarios below use the
#   Operator "ada@example.com" unless they test per-Candidate separation.
# r1: email copy follows ../copy-deck.md (C-HP-EMAIL-*). Steps name deck keys and quote deck text.
#   Scenarios changed in r1 carry @r1.
# r4 (prd.r2.md AC 9.1, 9.2; api-contract.r1.md "Daily summary"; D14, D15): the "Hiring posts" part and the
#   plain-text Hiring posts count follow the summary Candidate's own permitted-use record only. The shared
#   EPIC-0005 record still governs the Stack posts parts and neither adds nor removes the Hiring part.
#   Another Candidate's record has no effect. Changed or added scenarios carry @r4.

Feature: Hiring parts of the daily summary
  As a Candidate
  I want hiring searches and new hiring posts in my daily summary email
  So that I can open them without visiting the dashboard

  # ── Hiring search links part (AC 4.1) ───────────────────────

  @happy @phase1 @ac-4.1
  Scenario: The Stack posts section gains a "Hiring search links" part after its search links
    Given Phase 1 has shipped
    And "ada@example.com" targets Frontend and Fullstack and has frameworks "React"
    When her daily summary is rendered
    Then the "Stack posts" section shows its EPIC-0005 search links first
    And the "Hiring search links" part follows them

  @happy @phase1 @ac-4.1 @r1
  Scenario: The part shows the first target family in display order and names it
    Given Phase 1 has shipped
    And "ada@example.com" targets Backend, Fullstack and Frontend and has frameworks "React"
    When her daily summary is rendered
    Then the "Hiring search links" part says "Past-week search hints for Frontend roles. Some results won't fit, and Eve can't check pay, hours or sponsorship from them." (C-HP-EMAIL-LINKS-INTRO)
    And every link's role clause is ("frontend engineer" OR "frontend developer" OR "front-end engineer")

  @happy @phase1 @ac-4.1
  Scenario: Each group shows its LinkedIn link and its Google link, and no query string
    Given Phase 1 has shipped
    And "ada@example.com" targets Frontend and has frameworks "React" and technologies "TypeScript"
    And her Job Preferences accept remote work, accept relocation and need sponsorship for relocation
    When her daily summary is rendered
    Then the part shows 1 group labelled "React, TypeScript"
    And the group has 1 LinkedIn link whose decoded "keywords" equals the AC 3.4 example
    And the group has 1 Google link whose decoded "q" starts with "site:linkedin.com/posts "
    And the email shows no plain-text Google Alerts query string for hiring

  @happy @phase1 @ac-4.1 @r1
  Scenario: A link to the Hiring view follows for other families
    Given Phase 1 has shipped
    And "ada@example.com" targets Frontend and Backend and has frameworks "React"
    When her daily summary is rendered
    Then after the groups the part shows a link "Searches for your other role families" (C-HP-EMAIL-OTHER) to the Stack posts page with view "hiring"
    And the plain-text email shows "Searches for your other role families: " followed by that URL

  @boundary @phase1 @ac-4.1 @ac-2.3 @r1
  Scenario: At 40 terms the part carries one LinkedIn and one Google link per hiring group
    Given Phase 1 has shipped
    And "ada@example.com" targets Frontend and has 40 Job criteria terms
    When her daily summary is rendered
    Then the part has 10 groups of 4 terms, the same groups the Hiring view shows for Frontend
    And each group has exactly 1 LinkedIn link and 1 Google link

  @happy @phase1 @ac-4.1 @ac-3.3 @r1
  Scenario: With empty technology lists the part shows the single no-technology group
    Given Phase 1 has shipped
    And "ada@example.com" targets Frontend and has no frameworks and no technologies
    When her daily summary is rendered
    Then the part shows 1 group labelled "Any technology" (C-HP-GROUP-ANY)
    And its LinkedIn expression has no technology clause

  @happy @phase1 @ac-4.1 @ac-1.3
  Scenario: Every hiring link in the email opens in a new tab without opener or referrer
    Given Phase 1 has shipped
    And "ada@example.com" targets Frontend and has frameworks "React"
    When her daily summary is rendered
    Then every linkedin.com and google.com link in the hiring parts has target "_blank" and rel "noopener noreferrer"

  @happy @phase1 @ac-4.1 @ac-3.8
  Scenario: The next summary after a settings save uses the new values
    Given Phase 1 has shipped
    And "ada@example.com" targets Frontend and has frameworks "React"
    When she saves Job criteria with target Role families Backend only and frameworks "Go"
    And her next daily summary is rendered
    Then the part names Backend
    And its group is labelled "Go"

  @happy @phase1 @ac-4.1
  Scenario: No new email kind and no new schedule are added
    Given Phase 1 has shipped
    When the notification kinds and schedules are listed
    Then they are the same as before EPIC-0007

  @happy @phase1 @ac-4.1 @ac-10.2
  Scenario: Rendering the hiring parts makes no AI call and adds no spend
    Given Phases 1 and 3 have shipped
    When "ada@example.com"'s daily summary is rendered
    Then no AI provider is called
    And no spend is recorded for the hiring parts

  # ── Empty and per-Candidate (AC 4.2) ────────────────────────

  @empty-state @phase1 @ac-4.2 @ac-3.7 @r1
  Scenario: With no target family that has phrases the part shows the explanation instead of links
    Given Phase 1 has shipped
    And "ada@example.com" targets only Other
    When her daily summary is rendered
    Then the "Hiring search links" part shows "Hiring searches need job titles, and Other has none. Choose another role family in your job criteria." (C-HP-EMAIL-NOFAMILY)
    And a link "Choose role families" (C-HP-EMAIL-NOFAMILY-LINK) to Settings Job criteria
    And it shows no hiring link

  @permission @phase1 @ac-4.2
  Scenario: Each Candidate's summary uses only her own settings
    Given Phase 1 has shipped
    And EPIC-0002 slice F sends the summary to "bola@example.com"
    And "ada@example.com" targets Frontend with frameworks "React"
    And "bola@example.com" targets Backend with frameworks "Django"
    When both summaries are rendered
    Then "bola@example.com"'s hiring links contain Backend phrases and "Django" only
    And none of her links contain "React" or a Frontend phrase

  @permission @phase1 @ac-4.2
  Scenario: A Candidate who does not receive the summary gets no hiring parts
    Given Phase 1 has shipped
    And EPIC-0002 slice F does not send the summary to "bola@example.com"
    When the daily summaries are sent
    Then no email with hiring parts is sent to "bola@example.com"

  @happy @phase1 @ac-4.2
  Scenario: With the daily summary disabled no hiring parts are sent
    Given Phase 1 has shipped
    And "ada@example.com" has the daily summary disabled
    When the daily summary time arrives
    Then no email is sent to her

  # ── Hiring posts part (AC 9.1) ──────────────────────────────

  @happy @phase3 @ac-9.1 @r4
  Scenario: With her own record the section gains a "Hiring posts" part after the hiring links part
    Given Phases 1 and 3 have shipped
    And "ada@example.com" has her own permitted-use record
    And "ada@example.com" has 2 new Hiring posts
    When her daily summary is rendered
    Then the "Hiring posts" part follows the "Hiring search links" part

  @happy @phase3 @ac-9.1 @r1 @r4
  Scenario: A new Hiring post shows title link, date, matched technologies and the not-checked label, with no snippet
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    And "ada@example.com" has a new Hiring post POST_1 titled "We're hiring a frontend engineer", dated 2026-10-24 09:30 WAT, matched "React", with snippet "Remote, React and TypeScript"
    When her daily summary is rendered
    Then the part lists "We're hiring a frontend engineer" linked to POST_1
    And its meta line is "Posted 24 Oct 2026 · React · Not vetted" (C-HP-EMAIL-POST-META)
    And the email does not contain "Remote, React and TypeScript"

  @boundary @phase3 @ac-9.1 @r1 @r4
  Scenario Outline: Up to 10 new Hiring posts are listed, newest first, with a remaining-count line beyond 10
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    And "ada@example.com" has <new> new Hiring posts
    When her daily summary is rendered
    Then the part lists <listed> Hiring posts, newest first
    And <remaining>

    Examples:
      | new | listed | remaining                                                                                  |
      | 1   | 1      | no remaining-count line is shown                                                           |
      | 10  | 10     | no remaining-count line is shown                                                           |
      | 11  | 10     | the line "1 more on the Hiring view" (C-HP-EMAIL-MORE) links to the Hiring posts section   |
      | 57  | 10     | the line "47 more on the Hiring view" (C-HP-EMAIL-MORE) links to the Hiring posts section  |

  @empty-state @phase3 @ac-9.1 @r1 @r4
  Scenario: With no new Hiring posts the part says so
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    And "ada@example.com" has no new Hiring posts
    When her daily summary is rendered
    Then the "Hiring posts" part shows "No new Hiring posts." (C-HP-EMAIL-NONE-NEW)

  @happy @phase3 @ac-9.1 @r4
  Scenario: "New" uses the EPIC-0005 boundary
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    And "ada@example.com"'s last summary was sent at 2026-10-23 20:30 WAT
    And she has Hiring posts first seen at 2026-10-23 20:29 WAT and 2026-10-23 20:31 WAT
    When her daily summary on 2026-10-24 is rendered
    Then only the Hiring post first seen at 20:31 WAT is listed as new

  @happy @phase3 @ac-9.1 @r4
  Scenario: A Hiring post listed in a sent summary is not listed again in the next one
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    And "ada@example.com"'s summary on 2026-10-23 listed the Hiring post POST_1 and was sent
    When her summary on 2026-10-24 is rendered
    Then POST_1 is not listed

  @happy @phase3 @ac-9.1 @r4
  Scenario: Every Hiring Alert feed whose last read failed is listed with label and reason
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    And "ada@example.com" has Hiring Alert feeds "Frontend hiring" failing with "Timed out" and "Backend hiring" healthy
    When her daily summary is rendered
    Then the "Hiring posts" part lists "Frontend hiring" with "Timed out" and its last 6 digits
    And it does not list "Backend hiring" as failing
    And the email never contains a full feed URL

  @happy @phase3 @ac-9.1 @r4
  Scenario: Failing Stack posts feeds and failing Hiring Alert feeds are listed in their own parts
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    And the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" has the failing Alert feed "React posts" and the failing Hiring Alert feed "Frontend hiring"
    When her daily summary is rendered
    Then "React posts" is listed among failing Stack posts feeds
    And "Frontend hiring" is listed among failing Hiring Alert feeds

  @validation @phase3 @ac-9.1 @r4
  Scenario: Hiring post titles in email are escaped and capped as untrusted text
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    And "ada@example.com" has a new Hiring post titled "<script>alert(1)</script>" followed by 400 "a" characters
    When her daily summary is rendered
    Then the HTML part shows the title escaped, not as markup
    And the title is capped as EPIC-0005 AC 8.4 caps untrusted text in both the HTML and plain-text parts

  @sad @phase3 @ac-9.1 @r4
  Scenario Outline: Without her own record the "Hiring posts" part is left out, whatever the shared record says
    Given Phases 1 and 3 have shipped
    And "ada@example.com" has no permitted-use record of her own
    And the shared EPIC-0005 Alert feed verification is <shared>
    And "ada@example.com" targets Frontend and has frameworks "React"
    And she has 2 Hiring posts first seen in the summary window and a failing Hiring Alert feed, all stored by fixtures
    When her daily summary is rendered
    Then the "Hiring search links" part is shown
    And no "Hiring posts" part and no failing Hiring Alert feed list is shown
    And the Stack posts parts are <stack>

    Examples:
      | shared       | stack                                   |
      | recorded     | shown as in EPIC-0005                   |
      | not recorded | left out as in EPIC-0005                |

  @happy @phase3 @ac-9.1 @r4
  Scenario: With her own record and no shared record the "Hiring posts" part is shown and the Stack posts parts are left out
    Given Phases 1 and 3 have shipped
    And the shared EPIC-0005 Alert feed verification is not recorded
    And "bola@example.com" has her own permitted-use record and 2 new Hiring posts
    And EPIC-0002 slice F sends the summary to "bola@example.com"
    When her daily summary is rendered
    Then the "Hiring posts" part lists her 2 new Hiring posts
    And the Stack posts new-posts and failing-feeds parts are left out, as in EPIC-0005 without the shared record
    And the plain-text summary line shows "2 new Hiring posts" in place of the Stack posts count

  @permission @phase3 @ac-9.1 @ac-6.5 @r4
  Scenario: Another Candidate's record does not add the "Hiring posts" part to a Candidate's summary
    Given Phase 3 has shipped
    And "ada@example.com" has her own permitted-use record
    And "bola@example.com" has no permitted-use record of her own and 1 Hiring post first seen in the summary window, stored by a fixture
    And EPIC-0002 slice F sends the summary to "bola@example.com"
    When "bola@example.com"'s daily summary is rendered
    Then it has no "Hiring posts" part and no Hiring posts count

  @permission @phase3 @ac-9.1 @ac-6.5 @r4
  Scenario: A Candidate's missing record does not remove the "Hiring posts" part from another Candidate's summary
    Given Phase 3 has shipped
    And "ada@example.com" has her own permitted-use record and 3 new Hiring posts
    And "bola@example.com" has no permitted-use record of her own
    When "ada@example.com"'s daily summary is rendered
    Then its "Hiring posts" part lists her 3 new Hiring posts

  @happy @phase3 @ac-9.1 @ac-10.4 @r4
  Scenario Outline: For a given shared-record state the Stack posts parts are byte-identical with or without her own record
    Given Phases 1 and 3 have shipped
    And the shared EPIC-0005 Alert feed verification is <shared>
    And a recorded summary for "ada@example.com" on fixed inputs from before EPIC-0007
    When her summary is rendered for the same inputs once with and once without her own permitted-use record
    Then the Stack posts parts of both renders equal the recorded summary's Stack posts parts

    Examples:
      | shared       |
      | recorded     |
      | not recorded |

  @permission @phase3 @ac-9.1 @ac-6.5 @r4
  Scenario: Each Candidate's summary lists only her own Hiring posts and failing feeds
    Given Phase 3 has shipped and "ada@example.com" and "bola@example.com" each have their own permitted-use record
    And EPIC-0002 slice F sends the summary to "bola@example.com"
    And "ada@example.com" has the new Hiring post POST_1 and the failing Hiring Alert feed "Ada hiring"
    And "bola@example.com" has the new Hiring post POST_2
    When "bola@example.com"'s daily summary is rendered
    Then it lists POST_2 only
    And it does not mention "Ada hiring"

  @concurrent @phase3 @ac-9.1 @r4
  Scenario: A Hiring post stored while the summary is rendering appears in exactly one summary
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    When the 20:00 WAT run stores a Hiring post while "ada@example.com"'s daily summary is rendering
    Then that Hiring post is listed in exactly one sent summary

  # ── Plain-text summary line (AC 9.2) ────────────────────────

  @happy @phase3 @ac-9.2 @r1 @r4
  Scenario: The plain-text summary line adds the count of new Hiring posts separately
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    And "ada@example.com" has 4 new Stack posts and 12 new Hiring posts
    When her daily summary is rendered
    Then the plain-text summary line shows "4 new Stack posts"
    And "12 new Hiring posts" (C-HP-EMAIL-SUMMARY-COUNT) follows it as a separate count

  @boundary @phase3 @ac-9.2 @r1 @r4
  Scenario Outline: The plain-text Hiring posts count is shown for zero and uses the singular and plural forms
    Given Phase 3 has shipped and "ada@example.com" has her own permitted-use record
    And "ada@example.com" has <n> new Hiring posts
    When her daily summary is rendered
    Then the plain-text summary line contains <count>

    Examples:
      | n  | count                 |
      | 0  | "0 new Hiring posts"  |
      | 1  | "1 new Hiring post"   |
      | 2  | "2 new Hiring posts"  |

  @sad @phase3 @ac-9.2 @r4
  Scenario: Without her own record the plain-text line shows no Hiring posts count, even with the shared record
    Given Phase 3 has shipped
    And the shared EPIC-0005 Alert feed verification is recorded
    And "ada@example.com" has no permitted-use record of her own and 3 new Stack posts
    When her daily summary is rendered
    Then the plain-text summary line shows "3 new Stack posts"
    And it has no Hiring posts count

  # ── Existing summary unchanged (AC 10.4) ────────────────────

  @happy @phase1 @phase3 @ac-10.4
  Scenario: The rest of the summary is unchanged apart from the hiring parts
    Given Phases 1 and 3 have shipped
    And a recorded summary for fixed inputs from before EPIC-0007
    When the summary is rendered for the same inputs
    Then removing the "Hiring search links" part, the "Hiring posts" part and the Hiring posts count leaves exactly the recorded summary

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   34  (34 automated, 0 @manual) — 4 are Scenario Outlines
#                    r4: 30 → 34 (own-record gate Outline over the shared record; own record without the shared
#                    record; two cross-Candidate gate cases; Stack posts parts byte-identical Outline).
# Path coverage:     happy, sad, validation, boundary, permission, empty-state, concurrent
# Gaps:              None. r1: the zero count is shown as "0 new Hiring posts" (copy-deck C-HP-EMAIL-SUMMARY-COUNT).
# ─────────────────────────────────────────────────────────────────────
