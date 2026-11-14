# Source: prd.r2.md — User story 4; Acceptance criteria 4.1–4.9, 10.7 (Eligibility in backend code)
# r2 (closes OQ-G2): "sponsorship is not applicable to remote-from-Nigeria postings. A posting that
#     requires moving is treated as relocation." UI copy C-ELIG-1 from design-spec.r1.md.
# Assumptions: WAT = UTC+1, no DST. Pay normalized to monthly gross: annual / 12;
# hourly x 40 h x 52 weeks / 12 (r1: hourly converts to monthly at 40 hours a week).
# Non-USD pay converts to USD at a published exchange rate on the evaluation day (r1).

Feature: Eligibility evaluation
  As the Candidate
  I want each Job Posting checked against location, sponsorship, pay, hours, and industry rules
  So that my daily slots go only to roles I can actually be hired for

  Background:
    Given the work authorization is "none outside Nigeria"
    And the hours cutoff setting is "23:00" in time zone "WAT (UTC+1)"
    And the pay floor is "USD 2,000 per month gross"

  # ── Happy path ──────────────────────────────────────────────

  @happy @ac-4.1
  Scenario: Every Eligibility rule gets a result with supporting posting text
    Given a Job Posting "Senior Frontend Engineer" at "Acme Payments" says "Remote, open to candidates in Nigeria. Salary USD 60,000–80,000 per year. Core hours 10:00–18:00 WAT. Acme builds payment APIs for merchants."
    When the assistant evaluates Eligibility for the Job Posting
    Then the location rule result is "met" with the supporting text "Remote, open to candidates in Nigeria"
    And the pay rule result is "met" with the supporting text "Salary USD 60,000–80,000 per year"
    And the hours rule result is "met" with the supporting text "Core hours 10:00–18:00 WAT"
    And the industry rule result is "met" with the supporting text "Acme builds payment APIs for merchants"
    And the sponsorship rule result is "Not applicable"
    And the dashboard shows each result with its supporting text

  # ── Location ────────────────────────────────────────────────

  @sad @ac-4.2
  Scenario Outline: Remote postings that explicitly exclude Nigeria are violated
    Given a remote Job Posting says "<text>"
    When the assistant evaluates Eligibility for the Job Posting
    Then the location rule result is "violated"
    And the Job Posting is excluded

    Examples:
      | text                                                 |
      | Remote, US only                                      |
      | Remote within the EU; we cannot hire in Nigeria      |
      | Remote (excluding Nigeria and Ghana)                 |

  @happy @ac-4.2
  Scenario Outline: Remote posting location results
    Given a remote Job Posting says "<text>"
    When the assistant evaluates Eligibility for the Job Posting
    Then the location rule result is "<result>"

    Examples:
      | text                                   | result     |
      | Remote, anywhere in the world          | Unverified |
      | Remote                                 | Unverified |
      | Remote, open to candidates in Nigeria  | met        |

  @sad @ac-4.3
  Scenario Outline: Relocation to an excluded country is violated
    Given a relocation Job Posting to "<country>" with "visa sponsorship provided"
    When the assistant evaluates Eligibility for the Job Posting
    Then the location rule result is "violated"
    And the Job Posting is excluded

    Examples:
      | country  |
      | Oman     |
      | Turkey   |
      | Jordan   |
      | Lebanon  |
      | Thailand |

  @happy @ac-4.3
  Scenario Outline: Relocation to any other country is not violated for its destination
    Given a relocation Job Posting to "<country>" with "visa sponsorship provided"
    When the assistant evaluates Eligibility for the Job Posting
    Then the location rule result is not "violated"

    Examples:
      | country              |
      | Germany              |
      | United Arab Emirates |
      | Canada               |

  @happy @ac-4.3
  Scenario Outline: Employer headquarters in an excluded country does not exclude a remote posting
    Given a remote Job Posting open to Nigeria from an employer headquartered in "<country>"
    When the assistant evaluates Eligibility for the Job Posting
    Then the location rule result is "met"

    Examples:
      | country  |
      | Turkey   |
      | Thailand |

  # ── Sponsorship ─────────────────────────────────────────────

  @sad @ac-4.4
  Scenario Outline: Relocation postings that refuse sponsorship are violated
    Given a relocation Job Posting to "Netherlands" says "<text>"
    When the assistant evaluates Eligibility for the Job Posting
    Then the sponsorship rule result is "violated"
    And the Job Posting is excluded

    Examples:
      | text                                              |
      | We are unable to sponsor visas for this role      |
      | Visa sponsorship is not available                 |

  @happy @ac-4.4
  Scenario Outline: Relocation sponsorship results
    Given a relocation Job Posting to "Netherlands" says "<text>"
    When the assistant evaluates Eligibility for the Job Posting
    Then the sponsorship rule result is "<result>"

    Examples:
      | text                                        | result     |
      | Visa sponsorship and relocation package     | met        |
      | Relocation to Amsterdam required            | Unverified |

  @happy @ac-4.4 @r2
  Scenario Outline: Sponsorship is not applicable to a remote-from-Nigeria posting
    Given a remote Job Posting that requires no move says "<text>"
    When the assistant evaluates Eligibility for the Job Posting
    Then the sponsorship rule result is "Not applicable"
    And the Sponsorship row shows the badge "Not applicable" and the line "Remote from Nigeria, so sponsorship doesn't apply."

    Examples:
      | text                                                            |
      | Remote, open to candidates in Nigeria                           |
      | Remote, anywhere in the world. We do not sponsor visas.         |
      | Remote                                                          |

  @happy @ac-4.4 @ac-4.9 @r2
  Scenario: A not-applicable sponsorship result is neither met, violated, nor an Unverified label
    Given a remote Job Posting that requires no move says "Remote. We do not sponsor visas."
    And the location, pay, hours, and industry rule results are "met"
    And the Job Posting has a strong core Match
    When the assistant decides whether the Job Posting is eligible
    Then the Job Posting is eligible
    And the Application shows no "Unverified: sponsorship" label

  @sad @ac-4.4 @r2
  Scenario Outline: A remote posting that requires moving is evaluated as relocation
    Given a Job Posting labelled "Remote" says "<text>"
    When the assistant evaluates Eligibility for the Job Posting
    Then the Job Posting is evaluated as a relocation posting to "<country>"
    And the <rule> rule result is "<result>"

    Examples:
      | text                                                                       | country     | rule        | result     |
      | Remote at first, then you must relocate to Berlin. We cannot sponsor visas. | Germany     | sponsorship | violated   |
      | Remote role; relocation to Dubai required within 3 months                  | United Arab Emirates | sponsorship | Unverified |
      | Remote role; must move to Istanbul. Visa sponsorship provided.             | Turkey      | location    | violated   |
      | Remote onboarding, then relocation to Toronto with visa sponsorship        | Canada      | sponsorship | met        |

  # ── Pay ─────────────────────────────────────────────────────

  @boundary @ac-4.5
  Scenario Outline: Pay range maximum against the USD 2,000 monthly gross floor
    Given a Job Posting publishes the pay range "<range>"
    When the assistant evaluates Eligibility for the Job Posting
    Then the pay rule result is "<result>"

    Examples:
      | range                           | result   |
      | USD 1,500–2,000 per month gross | met      |
      | USD 1,500–1,999 per month gross | violated |
      | USD 18,000–24,000 per year      | met      |
      | USD 18,000–23,999 per year      | violated |
      | USD 2,500–4,000 per month gross | met      |

  @boundary @ac-4.5
  Scenario Outline: Hourly pay converts to monthly at 40 hours a week
    Given a Job Posting publishes the pay range "<range>"
    When the assistant evaluates Eligibility for the Job Posting
    Then the normalized monthly gross maximum is "<monthly>"
    And the pay rule result is "<result>"

    Examples:
      | range                 | monthly       | result   |
      | USD 10.00–11.54 per hour | USD 2,000.27 | met      |
      | USD 10.00–11.53 per hour | USD 1,998.53 | violated |
      | USD 30–40 per hour       | USD 6,933.33 | met      |

  @boundary @ac-4.5
  Scenario Outline: Non-USD pay converts to USD at the evaluation-day exchange rate
    Given the published exchange rate on "2026-10-20" is "<rate>"
    And a Job Posting evaluated on "2026-10-20" publishes the pay range "<range>"
    When the assistant evaluates Eligibility for the Job Posting
    Then the normalized monthly gross maximum is "<monthly>"
    And the pay rule result is "<result>"

    Examples:
      | rate              | range                     | monthly      | result   |
      | 1 EUR = 1.25 USD  | EUR 15,000–19,200 per year | USD 2,000.00 | met      |
      | 1 EUR = 1.25 USD  | EUR 15,000–19,199 per year | USD 1,999.90 | violated |
      | 1 GBP = 1.30 USD  | GBP 40,000–55,000 per year | USD 5,958.33 | met      |

  @happy @ac-4.5
  Scenario: Undisclosed pay is Unverified
    Given a Job Posting publishes no pay information
    When the assistant evaluates Eligibility for the Job Posting
    Then the pay rule result is "Unverified"

  # ── Hours ───────────────────────────────────────────────────

  @boundary @ac-4.6
  Scenario Outline: Required regular work ending after 11:00 p.m. WAT is violated
    Given a Job Posting requires regular working hours "<hours>"
    When the assistant evaluates Eligibility for the Job Posting
    Then the hours rule result is "<result>"

    Examples:
      | hours                     | result   |
      | 14:00–23:00 WAT           | met      |
      | 14:01–23:01 WAT           | violated |
      | 09:00–17:00 UTC-5         | met      |
      | 10:00–18:00 UTC-5         | violated |
      | 09:00–17:00 UTC-8         | violated |
      | 09:00–17:00 UTC+1         | met      |

  @happy @ac-4.6
  Scenario: Unstated hours are Unverified
    Given a Job Posting states no working hours
    When the assistant evaluates Eligibility for the Job Posting
    Then the hours rule result is "Unverified"

  @happy @ac-4.6
  Scenario: The hours cutoff and time zone are editable settings
    Given the Candidate is signed in to the dashboard with their Google account
    When the Candidate changes the hours cutoff setting to "22:00" in time zone "WAT (UTC+1)"
    And a Job Posting requiring regular working hours "14:00–22:30 WAT" is evaluated
    Then the hours rule result is "violated"

  # ── Industry ────────────────────────────────────────────────

  @sad @ac-4.7
  Scenario Outline: Employers in excluded industries are violated, judged by the employer's business
    Given a Job Posting for the role "Senior Frontend Engineer" at an employer whose business is "<business>"
    When the assistant evaluates Eligibility for the Job Posting
    Then the industry rule result is "violated"
    And the Job Posting is excluded

    Examples:
      | business                          |
      | adult content streaming           |
      | mobile video game studio          |
      | online gaming platform            |
      | online casino                     |
      | sports betting                    |

  @happy @ac-4.7
  Scenario: A role mentioning games at an employer outside excluded industries is not excluded for industry
    Given a Job Posting for the role "Frontend Engineer, Gamified Learning" at an employer whose business is "K-12 education software"
    When the assistant evaluates Eligibility for the Job Posting
    Then the industry rule result is "met"

  # ── Employment type ─────────────────────────────────────────

  @happy @ac-4.8
  Scenario Outline: All three employment types are accepted and recorded
    Given an eligible Job Posting offers the employment type "<type>"
    When the assistant creates an Application for the Job Posting
    Then the Application is not excluded for its employment type
    And the Application records the employment type "<type>"

    Examples:
      | type                         |
      | direct employment            |
      | employer-of-record employment |
      | independent contracting      |

  # ── Combined outcome ────────────────────────────────────────

  # r-AA: hours can never be overridden (prd-apply-anyway.md AA-1.2); precondition makes the default rule explicit
  @sad @ac-4.9
  Scenario: Any single violated rule excludes the posting
    Given a Job Posting has location "met", sponsorship "met", pay "met", hours "violated", and industry "met"
    And the Job Posting has no Application with a Candidate override
    When the assistant decides whether the Job Posting is eligible
    Then the Job Posting is excluded
    And no Application is submitted for it

  @happy @ac-4.9
  Scenario: Unverified rules do not block and appear as labels
    Given a relocation Job Posting has location "met", sponsorship "Unverified", pay "Unverified", hours "Unverified", and industry "met"
    And the Job Posting has a strong core Match
    When the assistant decides whether the Job Posting is eligible
    Then the Job Posting is eligible
    And the Application shows the labels "Unverified: sponsorship", "Unverified: pay", and "Unverified: hours"

  @sad @ac-10.7
  Scenario: A model output claiming eligibility cannot override a violated rule
    Given a relocation Job Posting to "Thailand" with "visa sponsorship provided"
    And the model output states "this posting is eligible"
    When the assistant decides whether the Job Posting is eligible
    Then the Job Posting is excluded

  # ── Empty state ─────────────────────────────────────────────

  @empty-state @ac-4.1
  Scenario: A posting that addresses no rule is eligible with every rule Unverified
    Given a remote Job Posting says only "Remote Frontend Engineer. Build our React app." at an employer whose business is "project management software"
    When the assistant evaluates Eligibility for the Job Posting
    Then the location, pay, and hours rule results are "Unverified"
    And the sponsorship rule result is "Not applicable"
    And the Job Posting is eligible
