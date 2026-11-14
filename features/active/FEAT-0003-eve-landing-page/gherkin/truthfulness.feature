# PRD AC 2.1 to 2.9. Claims table is design-spec section 3.3. Banned words from copy-deck.md.
Feature: Copy truthfulness
  As the Operator
  I want every claim on the page to be true to the shipped product
  So that no invitee is misled

  Background:
    Given the visitor has no session
    And the visitor opens "/" and the sequence has finished

  # ── Happy path ──────────────────────────────────────────────

  @happy
  Scenario: Every visible string comes from the copy deck
    Then every visible string on the page matches a landing.* key in copy-deck.md exactly
    And no string substitutes a value from deploy config
    And no visible or accessible string contains an email address other than the example address in landing.request.email_placeholder

  @happy
  Scenario: Every product claim maps to a row in the claims table
    Then every sentence outside the labelled frame that states what Eve does maps to a claim ID in design-spec section 3.3

  @manual
  Scenario Outline: QA confirms each claim against the running app
    Given the claims table row "<claim>"
    When QA checks the capability in the running app on the release candidate
    Then the capability behaves as the row's exact copy says

    Examples:
      | claim      |
      | K-DISC     |
      | K-PASTE    |
      | K-ELIG     |
      | K-UNVER    |
      | K-MATCH    |
      | K-DOCS     |
      | K-SUBMIT   |
      | K-CAP      |
      | K-CONFIRM  |
      | K-EMAIL    |
      | K-ASK      |
      | K-BLOCKED  |
      | K-NEVER    |
      | K-GATE     |
      | K-PAUSE    |
      | K-COST     |
      | K-OUTCOME  |
      | K-AI       |
      | K-INVITE   |
      | K-NOSIGNUP |
      | K-REQUEST  |
      | K-RETAIN   |

  @happy
  Scenario: Domain terms match the app's labels
    Then the page uses the terms "Blocked", "Confirmed Submission", "Activation Gate", "Career Profile", "Eligibility", "Match", "Unverified" and "Approved Answer" with the same capitalisation as the app

  # ── Release gate ────────────────────────────────────────────

  @permission
  Scenario: The page cannot release while invite sign-in is unshipped
    Given claim "K-INVITE" is marked not shipped in the claims table
    When the release checklist runs for the production domain
    Then the release is blocked with the reason "K-INVITE unshipped"

  @permission
  Scenario: The page cannot release while any other claim is unshipped and still on the page
    Given claim "K-GATE" is marked not shipped for invitees
    And the page still shows "You approve your Career Profile and five complete sample Applications before Eve sends anything by itself."
    When the release checklist runs for the production domain
    Then the release is blocked with the reason "K-GATE unshipped"

  # ── Sad path: forbidden content ─────────────────────────────

  @sad
  Scenario: No metrics, testimonials, logos or press appear
    Then the page shows no testimonial, quote attributed to a person, customer logo, employer logo or press mention
    And outside the labelled example frame no number appears except "five", "USD 50" and step numbers 01 to 05

  @sad
  Scenario: Application Systems appear as plain text, not logos
    Then "Greenhouse", "Lever" and "Ashby" appear only as text
    And the page has no image of any Application System brand

  @sad
  Scenario: The owner's real data appears nowhere
    Then the page, meta tags and social image contain no figure, name or employer from the owner's account
    And the frame shows only the fictional Quillmoor example

  @validation
  Scenario Outline: Forbidden words and promises are absent
    Then the page text, frame text and meta tags contain no case-insensitive whole-word match for "<phrase>"

    Examples:
      | phrase              |
      | sign up             |
      | join                |
      | free                |
      | trial               |
      | pricing             |
      | plan                |
      | team                |
      | interview guaranteed|
      | faster              |
      | save time           |
      | LinkedIn            |
      | Workday             |
      | browser extension   |
      | testimonial         |
      | AI-powered          |
      | autopilot           |

  @validation
  Scenario: "waitlist" appears only as "no waitlist"
    Then every occurrence of "waitlist" on the page is in the string "There's no sign-up form and no waitlist."

  @validation
  Scenario: "sign-up" appears only as a noun in a negation
    Then every occurrence of "sign-up" is in "There is no sign-up." or "There's no sign-up form and no waitlist."

  @validation
  Scenario: The page never claims capabilities Eve lacks
    Then the page states or implies none of these capabilities:
      | capability                                   |
      | CAPTCHA solving                              |
      | creating accounts on employer sites          |
      | reading the visitor's inbox                  |
      | sending auto-replies                         |
      | browser handoff                              |
      | Application Systems other than Greenhouse, Lever and Ashby |
      | a price, a free trial or a team plan         |

  @validation
  Scenario: The page promises no results
    Then the page promises no interviews, offers, response rates or time saved

  @validation
  Scenario: No remote board is named unless it is live in production
    Given no remote board has been confirmed active in production on the release date
    Then the page names no specific remote job board
    And step 01 reads "Eve reads employer job boards on Greenhouse, Lever and Ashby, remote job boards, and any link you paste." (landing.steps.step_1_body)

  # ── Style ───────────────────────────────────────────────────

  @validation
  Scenario: Copy contains no em dashes or exclamation marks
    Then the page text and meta tags contain no em dash character and no "!"

  @validation
  Scenario: The cap is framed as a ceiling
    Then every mention of the daily limit uses "up to five" or "at most five"
    And "Daily cap" reads "Up to five automatic Applications a day. It's a ceiling, not a target." (landing.limits.cap_value)

  # ── Boundary: fictional frame numbers ───────────────────────

  @boundary
  Scenario: Numbers inside the frame sit under the Example label
    Then every number in the frame ("QM-2047", "USD 4,800 to 6,200", "80%", "1.4 MB", "610 KB", "10:42") is inside the element labelled "Example. Made-up company and role."

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   18  (17 automated, 1 @manual outline)
# Path coverage:     happy, sad, validation, boundary, permission (release gate)
# Gaps:              Frame numbers vs AC 2.5 is design-spec open question 3; the boundary scenario encodes the default (keep them, labelled). Session-only route list and release checklist mechanism belong to Architect/DevOps.
# ─────────────────────────────────────────────────────────────────────
