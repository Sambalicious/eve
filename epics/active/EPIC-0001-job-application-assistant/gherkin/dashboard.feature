# Source: prd.r2.md — User story 9; Acceptance criteria 9.1–9.5, 4.1 (results shown), 6.1 (count shown)
# r2 (closes OQ-G7): ADR 0007 — sign in with Google, accepted only for the Google account bound to the
#     Candidate at installation; server-side session with a 14-day idle expiry; email links carry no token.
#     Sign-in copy C-AUTH-0..3 from design-spec.r1.md.
# r5: prd.r4.md AC 9.2 removes Unmatched Messages from the MVP dashboard. The only email credential is the
#     Gmail SMTP app password, held in the server environment (AC 7.6); there is no Gmail token.

Feature: Private dashboard
  As the Candidate
  I want a private dashboard for settings, documents, Blocked Applications, Uncertain Submissions, history, and manual Outcomes
  So that I can manage everything in one place

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-9.2 @r5
  Scenario Outline: The authenticated dashboard shows each area
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate opens "<area>"
    Then the "<area>" view is shown

    Examples:
      | area                  |
      | settings              |
      | Career Profile        |
      | documents             |
      | Blocked Applications  |
      | Uncertain Submissions |
      | Application history   |

  @happy @ac-9.2 @r5
  Scenario: The MVP dashboard has no Unmatched Messages area
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate opens the navigation
    Then the navigation lists no "Unmatched Messages" area

  @happy @ac-9.2
  Scenario: The dashboard shows today's automatic submission count against the cap
    Given the Candidate is signed in to the dashboard with their Google account
    And today's automatic submission count is 3
    When the Candidate opens the dashboard home
    Then the dashboard shows today's automatic submission count 3 against the cap of 5

  @happy @ac-9.3
  Scenario Outline: The Candidate records or edits an Outcome by hand
    Given the Candidate is signed in to the dashboard with their Google account
    And the Application for requisition "R-1042" at "Acme Payments" has <existing>
    When the Candidate sets the Outcome on that Application to "<outcome>"
    Then the Application shows the Outcome "<outcome>"

    Examples:
      | existing                         | outcome              |
      | no Outcome                       | interview invitation |
      | the Outcome "confirmation"       | rejection            |
      | the Outcome "request for action" | interview invitation |

  @happy @ac-9.5 @ac-4.1
  Scenario: An Application record shows every required detail
    Given the Candidate is signed in to the dashboard with their Google account
    And the Application for requisition "R-1042" at "Acme Payments" has been submitted
    When the Candidate opens the Application record
    Then the record shows the Eligibility result and supporting posting text for each rule
    And the record shows the Unverified labels and the Match evidence
    And the record shows the employment type, Tailored Documents, answers used, status, and Outcomes
    And the record shows the Career Profile version its Tailored Documents used

  @happy @ac-9.1 @r2
  Scenario: The Candidate signs in with the Google account bound at installation
    Given the Google account "ada.okafor@gmail.com" was bound to the Candidate at installation
    And the Candidate has no dashboard session
    When the Candidate signs in with Google as "ada.okafor@gmail.com"
    Then a dashboard session is created
    And the Candidate lands on Home

  @happy @ac-9.1 @r2
  Scenario: The sign-in page offers only Google sign-in
    Given the Candidate has no dashboard session
    When the Candidate opens the sign-in page
    Then the page shows "Use the Google account you set up Job Assistant with."
    And the only sign-in action is "Sign in with Google"
    And the page has no email or password field

  @happy @ac-9.1 @ac-7.4 @r2
  Scenario: After sign-in the Candidate returns to the page they asked for
    Given the Candidate has no dashboard session
    When the Candidate opens the Application record for requisition "R-1042"
    And the Candidate signs in with Google as "ada.okafor@gmail.com"
    Then the Application record for requisition "R-1042" is shown

  # ── Permission ──────────────────────────────────────────────

  @permission @ac-9.1 @r5
  Scenario Outline: Unauthenticated requests receive no data
    Given the request is not authenticated
    When the request asks for "<area>"
    Then the request is refused
    And no data is returned

    Examples:
      | area                  |
      | settings              |
      | Career Profile        |
      | documents             |
      | Blocked Applications  |
      | Application history   |
      | Approved Answers      |

  @permission @ac-9.1 @ac-7.6 @r5
  Scenario: The dashboard holds no credentials
    Given the dashboard application bundle is built for deployment
    When the bundle is inspected for secrets
    Then it contains no AI provider key, SMTP app password, or hosting credential

  @permission @ac-9.1 @r2
  Scenario: A Google account other than the Candidate's is refused
    Given the Google account "ada.okafor@gmail.com" was bound to the Candidate at installation
    And the Candidate has no dashboard session
    When someone signs in with Google as "someone.else@gmail.com"
    Then no dashboard session is created
    And no dashboard data is returned
    And the sign-in page shows the alert "This Google account can't open Job Assistant" with the text "You signed in as someone.else@gmail.com. This dashboard opens only for the Google account it was set up with. Choose that account and try again."

  @permission @ac-9.1 @r2
  Scenario: A cancelled Google sign-in creates no session
    Given the Candidate has no dashboard session
    When the Candidate cancels on Google's account screen
    Then no dashboard session is created
    And the sign-in page shows "Sign-in didn't finish. Try again."

  @permission @ac-9.1 @r2
  Scenario: An expired session sends the Candidate to sign in again
    Given the Candidate signed in with Google and was last active on "2026-10-01T09:00+01:00"
    When the Candidate opens Blocked Applications on "2026-10-16T09:00+01:00"
    Then no dashboard data is returned
    And the sign-in page shows "Your session ended. Sign in with Google again to continue where you left off."
    And after signing in with Google the Candidate returns to Blocked Applications

  @permission @ac-9.3
  Scenario: An unauthenticated request cannot record an Outcome
    Given the request is not authenticated
    When the request attempts to set the Outcome on the Application for requisition "R-1042" to "rejection"
    Then the request is refused
    And the Application's Outcomes are unchanged

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-9.2
  Scenario: A new installation shows empty lists and zero submissions
    Given the Candidate is signed in to the dashboard with their Google account
    And no Application exists
    When the Candidate opens Application history
    Then Application history is empty
    And the dashboard shows today's automatic submission count 0 against the cap of 5

  # ── Boundary ────────────────────────────────────────────────

  @boundary @ac-9.1 @r2
  Scenario Outline: The session idle expiry is 14 days
    Given the Candidate signed in with Google and was last active on "2026-10-01T09:00+01:00"
    When the Candidate opens Home at "<time>"
    Then the session is "<state>"

    Examples:
      | time                      | state   |
      | 2026-10-15T08:59:59+01:00 | valid   |
      | 2026-10-15T09:00:01+01:00 | expired |

  @boundary @ac-9.2 @ac-6.3
  Scenario: Today's count can show more than five after a late confirmation
    Given the Candidate is signed in to the dashboard with their Google account
    And today's automatic submission count is 5
    When an Uncertain Submission from earlier today is confirmed
    Then the dashboard shows today's automatic submission count 6 against the cap of 5

  # ── Duplicate / idempotency ─────────────────────────────────

  @duplicate @ac-9.1 @r2
  Scenario: A signed-in Candidate opening the sign-in page goes to Home
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate opens the sign-in page
    Then the Candidate lands on Home
    And no second session is created
