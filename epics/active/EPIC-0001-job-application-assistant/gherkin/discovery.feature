# Source: prd.r2.md — User story 3; Acceptance criteria 1.7, 3.1–3.4
# r2: UI copy from design-spec.r1.md (C-LINK-*, C-VAL-LINK-*, C-SRC-3, C-SKIP-3). Closes OQ-G1 here.
# A pasted link refused by a full daily cap joins tomorrow's queue: see daily-cap-and-duplicates.feature.
# r3: Candidate decision "the Candidate can paste links while automation is paused. They are evaluated
#     and queued, and submitted only after resume." Applies to the global pause and the cost pause.
#     Replaces the r2 outline that made the paste field unavailable while paused (C-LINK-3, C-LINK-4).
#     design-spec.r1.md has no copy for a link accepted while paused, so these scenarios assert
#     behaviour, not message text (OPEN[designer]).
# r4: Candidate decision (r3, 2026-10-17) "during a cost-ceiling pause, pasted links are saved but not
#     evaluated. Evaluation, which is a paid AI call, waits until the cost pause ends. During a global
#     pause only, pasted links are evaluated and queued as before." Resolves design-spec OQ-D22 against
#     its default. The global-pause-only case uses C-LINK-5 and C-LINK-8 from design-spec.r2.md. For the
#     cost pause, C-LINK-6, C-LINK-7, C-LINK-8a, C-LINK-8b and C-LINK-9 still say the link is checked now,
#     so cost-pause scenarios assert behaviour and the "Checking" status that OQ-D22 names for this
#     answer, not toast or line text (OPEN[designer]). Storing a pasted URL once (AC 3.2) is not
#     evaluation, so an already stored URL is still recognised during the cost pause (reading).
# r4b: copy from design-spec.r3.md F3 (authoritative). A link saved during the cost pause shows the
#     badge "Waiting to be checked" with C-LINK-10, or C-LINK-10a after only the global pause ends, never
#     "Checking". Toasts: C-LINK-6 (cost pause only), C-LINK-7 (both pauses). Ranked-tab notice C-LINK-11.
#     The r4 note above about C-LINK-6/7 and "Checking" is superseded. "Checking" is shown only once the
#     cost pause ends and a check is actually running.
# r5: prd.r4.md AC 1.8 to 1.10 and 3.1 to 3.2. The scheduled 8:00 a.m. discovery job stays off until the
#     Candidate approves the starter employer list (20 to 30 remote-friendly companies on Greenhouse,
#     Lever or Ashby). Before that, pasted links work as usual. Scenarios that rely on the scheduled
#     8:00 a.m. run now state that the list is approved. Remote-job boards are verified in the order
#     Himalayas, Remote OK, Remotive, We Work Remotely; a board whose terms forbid automated access or use
#     is not added. design-spec.r3.md has no copy for the list approval or the dropped board, so those
#     scenarios assert behaviour (OPEN[designer]). Running discovery against the draft list in
#     development and test environments is an engineering arrangement and has no scenario.
#     The terms in the "forbid automated use" outline are test fixtures, not findings about the real
#     boards; the real verification result for each board is recorded on its Job Source.

Feature: Discovery of Job Postings
  As the Candidate
  I want the assistant to discover Job Postings every morning from verified Job Sources and from links I paste
  So that I see new roles without searching

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-3.1 @r5
  Scenario: Daily discovery starts at 8:00 a.m. WAT across all enabled Job Sources
    Given the Candidate has approved the starter employer list
    And the enabled Job Sources are "Acme Payments careers board" and "Remote Board X"
    And the global pause is off
    When the time reaches "2026-10-20T08:00+01:00"
    Then a discovery run starts for "Acme Payments careers board"
    And a discovery run starts for "Remote Board X"

  @happy @ac-3.1 @manual @r5
  Scenario: Discovery runs while the Candidate's computer is off
    Given the Candidate has approved the starter employer list
    And the Candidate's computer is powered off
    And at least one Job Source is enabled
    When the time reaches "2026-10-20T08:00+01:00"
    Then the discovery run starts on the backend

  @happy @ac-3.2
  Scenario: A discovered Job Posting is stored with its URL and requisition ID
    Given the enabled Job Source "Acme Payments careers board" lists a posting at "https://boards.greenhouse.io/acme/jobs/1042" with requisition ID "R-1042"
    When discovery runs
    Then a Job Posting is stored with the employer application URL "https://boards.greenhouse.io/acme/jobs/1042" and requisition ID "R-1042"

  @happy @ac-3.3
  Scenario: A pasted link is processed on demand through the same rules
    Given the Candidate is signed in to the dashboard with their Google account
    And the global pause is off
    And the cost pause is off
    When the Candidate pastes the link "https://jobs.lever.co/globex/abc-123"
    Then the Job Posting at "https://jobs.lever.co/globex/abc-123" is processed immediately
    And it goes through the Eligibility, Match, duplicate, and daily cap rules
    And the toast "Checking the link. It goes through the same Eligibility, Match, duplicate and cap rules as discovered postings." is shown

  @happy @ac-1.7
  Scenario: A verified Job Source can be enabled
    Given the Candidate is signed in to the dashboard with their Google account
    And the Job Source "Remote Board X" is marked verified for permitted use on "2026-10-17" with the basis "Terms of service section 4 permits automated access"
    When the Candidate enables the Job Source "Remote Board X"
    Then the Job Source "Remote Board X" is enabled
    And its verification date "2026-10-17" and basis are recorded

  @happy @ac-1.7
  Scenario Outline: The Candidate can select both kinds of Job Source
    Given the Candidate is signed in to the dashboard with their Google account
    And the Job Source "<source>" of type "<type>" is marked verified for permitted use
    When the Candidate selects the Job Source "<source>"
    Then the Job Source "<source>" is in the selected list

    Examples:
      | source                      | type             |
      | Acme Payments careers board | employer job board |
      | Remote Board X              | remote-job board   |

  # ── Sad path ────────────────────────────────────────────────

  @sad @ac-1.7
  Scenario: An unverified Job Source cannot be enabled
    Given the Candidate is signed in to the dashboard with their Google account
    And the Job Source "Remote Board Y" is not marked verified for permitted use
    When the Candidate tries to enable the Job Source "Remote Board Y"
    Then the Job Source "Remote Board Y" stays disabled
    And the message "Verify this Job Source for permitted use before enabling it." is shown

  @sad @ac-3.4
  Scenario Outline: Postings on an unsupported Application System are skipped and offered as Manual Applications
    Given discovery finds an eligible posting at "<url>" hosted on "<system>"
    When the assistant evaluates the posting for automatic submission
    Then the posting is not submitted automatically
    And the daily summary lists it as skipped with the reason "unsupported Application System"
    And the posting shows "Not submitted automatically: <system> isn't a supported Application System. You can prepare it as a Manual Application."

    Examples:
      | url                                                  | system          |
      | https://acme.wd1.myworkdayjobs.com/en-US/careers/12 | Workday         |
      | https://jobs.smartrecruiters.com/Initech/998        | SmartRecruiters |

  @happy @ac-3.4
  Scenario Outline: Postings on supported Application Systems are candidates for automatic submission
    Given discovery finds an eligible posting at "<url>"
    When the assistant evaluates the posting for automatic submission
    Then the posting is not skipped for its Application System

    Examples:
      | url                                         |
      | https://boards.greenhouse.io/acme/jobs/1042 |
      | https://jobs.lever.co/globex/abc-123        |
      | https://jobs.ashbyhq.com/umbrella/5f2e      |

  # ── Validation ──────────────────────────────────────────────

  @validation @ac-3.3
  Scenario Outline: A malformed pasted link is refused
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate pastes the link "<input>"
    Then the error "<error>" is shown
    And no Job Posting is created

    Examples:
      | input               | error                                                    |
      |                     | Paste a job link.                                        |
      | not a url           | Enter a full link that starts with https:// or http://. |
      | ftp://example.com/1 | Enter a full link that starts with https:// or http://. |

  # ── Starter employer list and remote boards (r5) ───────────

  @sad @ac-3.2 @ac-1.10 @r5
  Scenario: The scheduled 8:00 a.m. discovery stays off until the starter employer list is approved
    Given the starter employer list has not been approved
    And at least one Job Source is enabled
    And the global pause is off
    When the time reaches "2026-10-20T08:00+01:00"
    Then no scheduled discovery run starts

  @happy @ac-3.2 @ac-1.10 @r5
  Scenario: Approving the starter employer list turns on the scheduled discovery
    Given the starter employer list has not been approved
    And at least one Job Source is enabled
    And the global pause is off
    When the Candidate approves the starter employer list on "2026-10-19"
    And the time reaches "2026-10-20T08:00+01:00"
    Then a scheduled discovery run starts

  @happy @ac-3.2 @ac-3.4 @r5
  Scenario: A pasted link is processed before the starter employer list is approved
    Given the Candidate is signed in to the dashboard with their Google account
    And the starter employer list has not been approved
    And the global pause is off
    And the cost pause is off
    When the Candidate pastes the link "https://jobs.lever.co/globex/abc-123"
    Then the Job Posting at "https://jobs.lever.co/globex/abc-123" is processed immediately
    And it goes through the Eligibility, Match, duplicate, and daily cap rules

  @happy @ac-1.9 @r5
  Scenario: Remote-job boards are verified in a fixed order
    Given no remote-job board has been verified
    When the remote-job boards are verified for permitted automated use
    Then they are verified in the order "Himalayas", "Remote OK", "Remotive", "We Work Remotely"

  @sad @ac-1.9 @r5
  Scenario Outline: A remote-job board whose terms forbid automated use is not added
    Given the terms of "<board>" <terms>
    When "<board>" is verified for permitted automated use
    Then "<board>" is <result> as a Job Source

    Examples:
      | board            | terms                                         | result    |
      | Himalayas        | permit automated access to its job listings   | added     |
      | Remote OK        | forbid automated access to its job listings   | not added |
      | Remotive         | forbid automated use of its job listings      | not added |
      | We Work Remotely | permit automated access to its job listings   | added     |

  @sad @ac-1.9 @ac-1.8 @r5
  Scenario: A remote-job board dropped for its terms cannot be enabled
    Given the Candidate is signed in to the dashboard with their Google account
    And "Remote OK" was not added because its terms forbid automated use
    When the Candidate looks for "Remote OK" among the Job Sources to enable
    Then "Remote OK" is not offered as a Job Source

  # ── Pasting while paused (r3) ───────────────────────────────

  @happy @ac-3.3 @ac-10.1 @r3 @r4
  Scenario: A link pasted during the global pause only is evaluated and queued
    Given the Candidate is signed in to the dashboard with their Google account
    And the Activation Gate has passed
    And the global pause is on
    And the cost pause is off
    When the Candidate pastes the link "https://jobs.lever.co/globex/abc-123" for an eligible strong-Match posting
    Then a Job Posting is stored for "https://jobs.lever.co/globex/abc-123"
    And its Eligibility and Match results are recorded
    And the posting is queued for automatic submission
    And no Application is submitted for "https://jobs.lever.co/globex/abc-123"

  @happy @ac-3.3 @ac-10.1 @r4
  Scenario: A link pasted during the global pause only shows the global-pause toast and queued line
    Given the Candidate is signed in to the dashboard with their Google account
    And the global pause is on
    And the cost pause is off
    When the Candidate pastes the link "https://jobs.lever.co/globex/abc-123" for an eligible strong-Match posting
    Then the toast "Checking the link. Automation is paused, so if it qualifies it waits in the queue until you resume." is shown
    And after evaluation the posting shows the badge "Queued until you resume" with "Pasted while automation was paused. It's eligible and queued, and goes into the normal queue when you resume automation."

  @sad @ac-3.3 @ac-10.2 @r4
  Scenario: A link pasted during the cost pause is saved but not evaluated
    Given the Candidate is signed in to the dashboard with their Google account
    And the Activation Gate has passed
    And the global pause is off
    And paid automation was paused for the cost ceiling on "2026-10-25"
    When the Candidate pastes the link "https://jobs.lever.co/globex/abc-123" on "2026-10-26"
    Then a Job Posting is stored for "https://jobs.lever.co/globex/abc-123"
    And no Eligibility or Match result is recorded for it
    And no paid AI call is made for it
    And the posting shows the badge "Waiting to be checked"
    And the posting does not show the status "Checking"
    And the posting is not queued for automatic submission

  @sad @ac-3.3 @ac-10.2 @r4
  Scenario: A link pasted during the cost pause shows the saved-link toast and waiting line
    Given the Candidate is signed in to the dashboard with their Google account
    And the global pause is off
    And paid automation was paused for the cost ceiling on "2026-10-25"
    When the Candidate pastes the link "https://jobs.lever.co/globex/abc-123" on "2026-10-26"
    Then the toast "Link saved. Checking it is a paid AI call, so it waits until the cost pause ends on 1 Nov 2026 or you raise this month's ceiling." is shown
    And the posting shows the badge "Waiting to be checked" with "Saved on 26 Oct 2026 while paid automation was paused for cost. It hasn't been checked for Eligibility or Match yet. That happens on 1 Nov 2026, or sooner if you raise this month's ceiling."

  @sad @ac-3.3 @ac-10.2 @r4
  Scenario: The Ranked tab says how many saved links are not checked yet
    Given the Candidate is signed in to the dashboard with their Google account
    And paid automation was paused for the cost ceiling on "2026-10-25"
    And 2 links were pasted and saved unevaluated during the cost pause
    When the Candidate opens the Ranked tab of Job Postings
    # Notice text superseded by EPIC-0006 (copy-deck.r1.md postings.waitingNotice.text); was "2 saved link(s) aren't checked yet. ..."
    Then the notice "2 postings are waiting to be checked. Eve checks them when the cost pause ends, then ranks them with the rest." (postings.waitingNotice.text) is shown with the link "See them"
    And neither saved link is listed on the Ranked tab

  @sad @ac-3.3 @ac-10.1 @ac-10.2 @r4
  Scenario: A link pasted during both pauses is saved but not evaluated
    Given the Candidate is signed in to the dashboard with their Google account
    And the global pause is on
    And paid automation was paused for the cost ceiling on "2026-10-25"
    When the Candidate pastes the link "https://jobs.lever.co/globex/abc-123" on "2026-10-26"
    Then a Job Posting is stored for "https://jobs.lever.co/globex/abc-123"
    And no Eligibility or Match result is recorded for it
    And no paid AI call is made for it
    And the toast "Link saved. It's checked when the cost pause ends, and it can't be submitted until you also resume automation." is shown
    And the posting shows the badge "Waiting to be checked"

  @sad @ac-3.3 @ac-10.1 @r3 @r4
  Scenario: A link pasted during the global pause only is not submitted until the Candidate resumes
    Given the Activation Gate has passed
    And the global pause is on
    And the cost pause is off
    And a link pasted for an eligible strong-Match posting with requisition ID "L-77" is queued
    When the submission job runs
    Then no submission attempt starts for requisition "L-77"
    And the posting for requisition "L-77" is still queued

  @happy @ac-3.3 @ac-10.1 @r3
  Scenario: A link pasted during the global pause is submitted after the Candidate resumes
    Given the Activation Gate has passed
    And automatic submission is enabled
    And the cost pause is off
    And the global pause is on
    And a link pasted for an eligible strong-Match posting with requisition ID "L-77" is queued
    And today's automatic submission count is 0
    When the Candidate turns the global pause off and confirms the dialog "Resume automation?"
    And the submission job runs
    Then a submission attempt starts for requisition "L-77"

  @happy @ac-3.3 @ac-10.2 @r3 @r4
  Scenario: A link saved during the cost pause is evaluated when the cost pause clears, then submitted
    Given the Activation Gate has passed
    And automatic submission is enabled
    And the global pause is off
    And paid automation was paused for the cost ceiling on "2026-10-25"
    And a link for an eligible strong-Match posting with requisition ID "L-77" was pasted and saved unevaluated on "2026-10-26"
    And today's automatic submission count on "2026-11-01" is 0
    When the time reaches "2026-11-01T00:00:00+01:00"
    Then the posting for requisition "L-77" is evaluated through the Eligibility, Match, duplicate, and daily cap rules
    And the posting for requisition "L-77" is queued for automatic submission
    When the submission job runs
    Then a submission attempt starts for requisition "L-77"

  @sad @ac-3.3 @ac-4.9 @ac-10.2 @r4
  Scenario: A link saved during the cost pause that turns out ineligible is excluded after the pause ends
    Given the global pause is off
    And paid automation was paused for the cost ceiling on "2026-10-25"
    And the link "https://jobs.ashbyhq.com/umbrella/5f2e" for a posting with a violated location rule was pasted and saved unevaluated on "2026-10-26"
    When the time reaches "2026-11-01T00:00:00+01:00"
    Then the Job Posting is excluded with the violated rule "location"
    And the posting is not queued for automatic submission

  @duplicate @ac-3.2 @ac-3.3 @ac-10.2 @r4
  Scenario: Pasting an already stored link during the cost pause does not create a second Job Posting
    Given the Candidate is signed in to the dashboard with their Google account
    And paid automation was paused for the cost ceiling on "2026-10-25"
    And a Job Posting is stored for "https://jobs.lever.co/globex/abc-123"
    When the Candidate pastes the link "https://jobs.lever.co/globex/abc-123"
    Then exactly one Job Posting exists for "https://jobs.lever.co/globex/abc-123"
    And the message "You already have this Job Posting." is shown
    And no paid AI call is made for it

  @sad @ac-3.3 @ac-10.1 @ac-10.2 @r3 @r4
  Scenario: Resuming only the global pause leaves a link pasted during both pauses unevaluated
    Given the Activation Gate has passed
    And the global pause is on
    And paid automation was paused for the cost ceiling on "2026-10-25"
    And a link for an eligible strong-Match posting with requisition ID "L-77" was pasted and saved unevaluated on "2026-10-26"
    When the Candidate turns the global pause off
    And the submission job runs
    Then no Eligibility or Match result is recorded for requisition "L-77"
    And no submission attempt starts for requisition "L-77"
    And the posting for requisition "L-77" shows the badge "Waiting to be checked" with "Saved on 26 Oct 2026. It's still waiting for the cost pause to end on 1 Nov 2026, or for you to raise this month's ceiling. Resuming automation doesn't check it."

  @sad @ac-3.3 @ac-10.1 @ac-10.2 @r4
  Scenario: A link pasted during the global pause only and queued is not released by the cost pause clearing alone
    Given the Activation Gate has passed
    And the global pause is on
    And the cost pause is off
    And a link pasted for an eligible strong-Match posting with requisition ID "L-77" is queued
    And paid automation was later paused for the cost ceiling on "2026-10-27"
    When the time reaches "2026-11-01T00:00:00+01:00"
    And the submission job runs
    Then no submission attempt starts for requisition "L-77"
    And the posting for requisition "L-77" is still queued

  @sad @ac-3.3 @ac-4.9 @r3 @r4
  Scenario: An ineligible link pasted during the global pause only is excluded, not queued
    Given the Candidate is signed in to the dashboard with their Google account
    And the global pause is on
    And the cost pause is off
    When the Candidate pastes the link "https://jobs.ashbyhq.com/umbrella/5f2e" for a posting with a violated location rule
    Then the Job Posting is excluded with the violated rule "location"
    And the posting is not queued for automatic submission

  @duplicate @ac-3.3 @ac-6.5 @r3
  Scenario: A link pasted while paused for an already applied requisition is refused as a duplicate
    Given the global pause is on
    And an Application exists for "https://boards.greenhouse.io/acme/jobs/1042" with requisition ID "R-1042"
    When the Candidate pastes the link "https://boards.greenhouse.io/acme/jobs/1042"
    Then no second Application is queued for requisition "R-1042"
    And the message "You already have this Job Posting." is shown

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-3.1 @r5
  Scenario Outline: Discovery triggers at 8:00 a.m. WAT, not before
    Given the Candidate has approved the starter employer list
    And at least one Job Source is enabled
    And no discovery run has started on "2026-10-20"
    When the time reaches "<time>"
    Then the daily discovery run has "<state>"

    Examples:
      | time                      | state       |
      | 2026-10-20T07:59:59+01:00 | not started |
      | 2026-10-20T08:00:00+01:00 | started     |
      | 2026-10-20T07:00:00+00:00 | started     |

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-3.3
  Scenario: An unauthenticated request cannot submit a pasted link
    Given the request is not authenticated
    When the request pastes the link "https://jobs.lever.co/globex/abc-123"
    Then the request is refused
    And no Job Posting is created

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-3.2
  Scenario: The same requisition found on two Job Sources is stored once
    Given "Acme Payments careers board" lists "https://boards.greenhouse.io/acme/jobs/1042" with requisition ID "R-1042"
    And "Remote Board X" lists a posting that resolves to "https://boards.greenhouse.io/acme/jobs/1042" with requisition ID "R-1042"
    When discovery runs
    Then exactly one Job Posting exists for "https://boards.greenhouse.io/acme/jobs/1042" with requisition ID "R-1042"

  @duplicate @ac-3.2 @ac-3.3
  Scenario: Pasting a link for an already stored Job Posting does not create a second one
    Given a Job Posting is stored for "https://jobs.lever.co/globex/abc-123" with requisition ID "L-77"
    When the Candidate pastes the link "https://jobs.lever.co/globex/abc-123"
    Then exactly one Job Posting exists for "https://jobs.lever.co/globex/abc-123" with requisition ID "L-77"
    And the message "You already have this Job Posting." is shown

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-3.1
  Scenario: Discovery with no enabled Job Sources discovers nothing
    Given no Job Source is enabled
    When the time reaches "2026-10-20T08:00+01:00"
    Then no Job Posting is discovered from Job Sources

  @empty-state @ac-3.1
  Scenario: A discovery run that finds no new postings stores nothing new
    Given the enabled Job Source "Acme Payments careers board" lists no postings
    When discovery runs
    Then no new Job Posting is stored

  @sad @ac-3.1 @ac-10.1 @r5
  Scenario: Discovery does not start while the global pause is on
    Given the Candidate has approved the starter employer list
    And the global pause is on
    And at least one Job Source is enabled
    When the time reaches "2026-10-20T08:00+01:00"
    Then no discovery run starts

  # ── Concurrent / race ───────────────────────────────────────

  @concurrent @manual @ac-3.2
  Scenario: Discovery and a pasted link for the same requisition at the same moment store one Job Posting
    Given a discovery run is processing "https://jobs.ashbyhq.com/umbrella/5f2e" with requisition ID "A-9"
    When the Candidate pastes "https://jobs.ashbyhq.com/umbrella/5f2e" at the same moment
    Then exactly one Job Posting exists for "https://jobs.ashbyhq.com/umbrella/5f2e" with requisition ID "A-9"
