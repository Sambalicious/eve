# Source: EPIC-0006 prd.r2.md — User story 2; Acceptance criteria AC-2.2, AC-2.3, AC-2.4 (with AC-1.7, AC-3.1)
# r2 tenancy (prd.r2): "the Candidate" is the session Candidate, the Operator Ada unless a scenario names another.
#   Posting facts (title, role family, seniority marker, posted date) are shared; Job criteria, status and counts
#   belong to each Candidate. Cross-Candidate cases live in per-candidate-tenancy.feature. Copy: copy-deck.md keys.
# "Below the seniority floor" (AC-2.2): the floor hides entry levels AND the title, after foldForKeywords, holds an
#   entry-level marker as a whole word AND holds no mid-or-higher marker as a whole word.
# Entry-level markers: intern, internship, junior, jr, graduate, grad, new grad, entry level, entry-level, apprentice,
#   apprenticeship, trainee, stagiaire, alternance, becario, becaria, pasante, praktikant, praktikantin, werkstudent,
#   werkstudentin. Mid-or-higher markers: mid, mid-level, intermediate, senior, sr, staff, principal, lead.
# PROPOSAL P1 (approved default): "Associate" and level "I" titles stay visible.
# Every posting in this file has a valid posted date within 30 days and a target Role family unless stated, so the
#   seniority floor is the only reason a posting can be hidden.

Feature: Seniority floor hides entry-level titles
  As the Candidate
  I want intern, junior, graduate and entry-level roles hidden
  So that I review only roles at my level

  Background:
    Given today in WAT is 2026-10-24
    And the Candidate's target Role families include every family

  # ── Happy path: PRD fixtures (AC-2.3) ───────────────────────

  @happy @AC-2.2 @AC-2.3
  Scenario Outline: PRD fixture titles below the floor are hidden when the floor hides entry levels
    Given the Candidate's seniority floor hides entry levels
    And a Job Posting titled "<title>" dated 2026-10-20 is stored
    When the seniority rule reads it
    Then the posting is below the seniority floor
    And it is hidden

    Examples:
      | title                       |
      | Junior Frontend Developer   |
      | Jr. Software Engineer       |
      | Software Engineering Intern |
      | Graduate Software Engineer  |
      | Entry-Level Developer       |
      | Apprentice Developer        |

  @happy @AC-2.2 @AC-2.3
  Scenario Outline: PRD fixture titles that are not below the floor stay visible
    Given the Candidate's seniority floor hides entry levels
    And a Job Posting titled "<title>" dated 2026-10-20 is stored
    When the seniority rule reads it
    Then the posting is not below the seniority floor

    Examples:
      | title                           |
      | Internal Tools Engineer         |
      | International Payments Engineer |
      | Senior/Junior Developer         |
      | Mid-level Engineer              |
      | Software Engineer               |
      | Associate Software Engineer     |
      | Software Engineer I             |

  # ── Every marker word (AC-2.2) ──────────────────────────────

  @happy @AC-2.2
  Scenario Outline: Each entry-level marker alone puts the title below the floor
    Given the Candidate's seniority floor hides entry levels
    And a Job Posting titled "<title>" dated 2026-10-20 is stored
    When the seniority rule reads it
    Then the posting is below the seniority floor

    Examples:
      | title                               |
      | Frontend Intern                     |
      | Frontend Engineering Internship     |
      | Junior Backend Engineer             |
      | Jr Backend Engineer                 |
      | Graduate Developer                  |
      | Grad Software Engineer              |
      | New Grad Software Engineer          |
      | Entry Level Software Engineer       |
      | Entry-level Frontend Engineer       |
      | Apprentice Software Engineer        |
      | Software Engineering Apprenticeship |
      | Trainee Developer                   |
      | Stagiaire Développeur Web           |
      | Alternance Développeur Full Stack   |
      | Becario Desarrollo Frontend         |
      | Becaria Desarrollo Backend          |
      | Pasante de Desarrollo               |
      | Praktikant Softwareentwicklung      |
      | Praktikantin Frontend               |
      | Werkstudent Softwareentwicklung     |
      | Werkstudentin Frontend              |

  @happy @AC-2.2
  Scenario Outline: A mid-or-higher marker keeps a title with an entry-level marker visible
    Given the Candidate's seniority floor hides entry levels
    And a Job Posting titled "<title>" dated 2026-10-20 is stored
    When the seniority rule reads it
    Then the posting is not below the seniority floor

    Examples:
      | title                                   |
      | Junior to Mid Frontend Developer        |
      | Junior/Mid-level Engineer               |
      | Intermediate or Junior Developer        |
      | Senior Engineer, Graduate Program       |
      | Sr. Engineer (Intern Mentor)            |
      | Staff Engineer, Apprenticeship Platform |
      | Principal Engineer, Graduate Hiring     |
      | Lead Engineer, Intern Program           |

  @happy @AC-2.2
  Scenario Outline: Titles with no entry-level marker stay visible
    Given the Candidate's seniority floor hides entry levels
    And a Job Posting titled "<title>" dated 2026-10-20 is stored
    When the seniority rule reads it
    Then the posting is not below the seniority floor

    Examples:
      | title                         |
      | Frontend Engineer             |
      | Software Engineer II          |
      | Intermediate Developer        |
      | Senior Frontend Engineer      |
      | Staff Engineer                |
      | Engineering Manager           |

  # ── Boundary: folding and whole words ───────────────────────

  @boundary @AC-2.2
  Scenario Outline: Markers match after folding, whatever case, accents or punctuation
    Given the Candidate's seniority floor hides entry levels
    And a Job Posting titled "<title>" dated 2026-10-20 is stored
    When the seniority rule reads it
    Then the posting is <result>

    Examples:
      | title                            | result                         |
      | JUNIOR FRONTEND DEVELOPER        | below the seniority floor      |
      | junior frontend developer        | below the seniority floor      |
      | Jr. Developer                    | below the seniority floor      |
      | (Junior) Developer               | below the seniority floor      |
      | Junior-Developer                 | below the seniority floor      |
      | ENTRY LEVEL ENGINEER             | below the seniority floor      |
      | Stagiaire Développeur            | below the seniority floor      |
      | STAGIAIRE DÉVELOPPEUR            | below the seniority floor      |
      | Junior Developer (SENIOR team)   | not below the seniority floor  |
      | Junior Developer - Sr. track     | not below the seniority floor  |

  @boundary @AC-2.2
  Scenario Outline: A marker inside a longer word does not count
    Given the Candidate's seniority floor hides entry levels
    And a Job Posting titled "<title>" dated 2026-10-20 is stored
    When the seniority rule reads it
    Then the posting is <result>

    Examples:
      | title                              | result                         |
      | Internal Tools Engineer            | not below the seniority floor  |
      | International Payments Engineer    | not below the seniority floor  |
      | Interned Systems Engineer          | not below the seniority floor  |
      | Gradle Build Engineer              | not below the seniority floor  |
      | Upgrade Engineer                   | not below the seniority floor  |
      | Juniper Network Engineer           | not below the seniority floor  |
      | Leadership Development Intern      | below the seniority floor      |
      | Midwest Junior Developer           | below the seniority floor      |
      | Seniority Systems Junior Developer | below the seniority floor      |
      | Staffing Platform Intern           | below the seniority floor      |
      | Leader Junior Developer            | below the seniority floor      |

  @boundary @AC-2.3
  Scenario Outline: Associate and level "I" titles stay visible (P1)
    Given the Candidate's seniority floor hides entry levels
    And a Job Posting titled "<title>" dated 2026-10-20 is stored
    When the seniority rule reads it
    Then the posting is not below the seniority floor

    Examples:
      | title                        |
      | Associate Software Engineer  |
      | Associate Frontend Developer |
      | Software Engineer I          |
      | Frontend Engineer 1          |

  # ── "Show all levels" (AC-2.1) ──────────────────────────────

  @happy @AC-2.1 @AC-2.2
  Scenario Outline: With "Show all levels" no title is below the floor
    Given the Candidate's seniority floor is "show all levels"
    And a Job Posting titled "<title>" dated 2026-10-20 is stored
    When the seniority rule reads it
    Then the posting is not below the seniority floor
    And the posting is visible

    Examples:
      | title                       |
      | Junior Frontend Developer   |
      | Software Engineering Intern |
      | Werkstudent Frontend        |

  # ── Untitled (AC-2.4) ───────────────────────────────────────

  @sad @AC-2.4
  Scenario Outline: An untitled posting is never below the floor
    Given the Candidate's seniority floor hides entry levels
    And a Job Posting with title <title> and description "Junior developer internship" dated 2026-10-20 is stored
    When the seniority rule reads it
    Then the posting is not below the seniority floor

    Examples:
      | title |
      | null  |
      | ""    |
      | "   " |

  @sad @AC-2.2
  Scenario: The description and company never decide the floor
    Given the Candidate's seniority floor hides entry levels
    And a Job Posting titled "Frontend Engineer" at the company "Junior Achievement" with description "Great for interns and graduates" dated 2026-10-20 is stored
    When the seniority rule reads it
    Then the posting is not below the seniority floor

  # ── Store-time marker (AC-8.1 with AC-2.2) ──────────────────

  @happy @AC-2.2
  Scenario: The seniority rule makes no AI call
    Given the Candidate's seniority floor hides entry levels
    And the AI provider fails every request
    When a new Job Posting titled "Junior Frontend Developer" dated 2026-10-20 is stored by discovery
    Then it is below the seniority floor
    And no AI call is made for it

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   12  (12 automated, 0 @manual) — 10 Scenario Outlines
# Path coverage:     happy, sad, boundary
# Gaps:              None. Rows such as "Leader Junior Developer" assert whole-word matching for "lead" (leader is not
#                    a mid-or-higher marker); confirm with the Architect's word list.
# ─────────────────────────────────────────────────────────────────────
