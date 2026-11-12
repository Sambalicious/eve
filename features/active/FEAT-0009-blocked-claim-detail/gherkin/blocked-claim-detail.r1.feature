# Source: EPIC-0009 prd.r2.md (user stories 1–10; AC 1.1–1.11, 2.1–2.3, 3.1–3.2, 4.1–4.2, 5.1–5.2,
#         6.1–6.6, 7.1–7.7, 8.1–8.11, 9.1–9.6, 10.1, 10.9–10.12, 11.1–11.8), owner-decisions.md (OD-1 to
#         OD-4, binding), architecture.r2.md (D1, D2, D2a, D3, D4, D5, D6), design-spec.r2.md (copy slot IDs).
# Revision 1 of blocked-claim-detail.feature. That file was written against feat/apply-anyway (1df47755)
# and 14 kinds. It is left untouched and superseded by this one.
# Base: origin/main 3d36603b (OD-3).
#
# ── How every expected value in this file was obtained ─────────────────────────────────────────────────
# Nothing below is guessed. Each scenario carries one of these marks in a comment:
#   [V]  Validator output (ok, reason, hardFail, unsupported) from actually running validateDocument at
#        3d36603b. Method: `git archive 3d36603b apps/api/src` was extracted into /tmp/epic0009-verify,
#        which is outside the worktree, and run under vitest 5.0.5 with a probe that called validateDocument
#        directly. The scratch copy was deleted afterwards. The facts map held each fact's own text. The
#        service appends the section heading ("text. heading"), so backend tests must confirm each [V] row
#        with real headings (AC 1.5, 8.8).
#   [L]  As-written terms. These come from running the [V] result through a scratch copy of the
#        architecture.r2 D1 locator: a span-recording copy of claim-check `tokenise` (`writtenClaims`), then
#        the token match, the literal match, sort by position, case-insensitive de-duplication, the 120-unit
#        rule and the 20 cap. The 120-unit rule follows OD-4: a term over 120 units is left out but counted.
#        writtenClaims and locateTerms do not exist on origin/main, so [L] values pin the D1 design and are
#        not existing behaviour. On every probed line, the tokeniser-equivalence check held:
#        writtenClaims words = claimWords, numbers = numbersIn, and every written span occurs in the line.
#   [F]  Generation-flow check. The line was run through the repair step that would act on it first
#        (dropUnsupportedSentences for a letter, fallBackToFactWording for a resume) and then through
#        validateDocument, at 3d36603b, with no meaning-check verdict. The meaning check, keyword cap and
#        settleCappedLetter were not run, so backend integration tests must confirm the end state.
#        Finding: on this base a failing `unsupported_claim` resume *summary* line is dropped by the repair
#        step and the resume passes. End-to-end blocks below therefore use a one-paragraph cover letter, or a
#        resume line that fails `no_fact`, `contact_detail` or `unknown_fact`, all of which survive repair.
#   [S]  A synthetic validator result fed straight to the describer, for a case no input on this base
#        produces. The expected output follows from the rule cited. No validator run is implied.
#   [—]  No term or validator value is asserted.
#
# ── Glossary (applies to every step) ───────────────────────────────────────────────────────────────────
# - "failure kind": the stored cause, one of the seven values in OD-1 rows 1–7. "No failure kind is
#   stored" means the cause is null. The fallback (OD-1 row 8) is never stored; it is what the alert shows
#   for a null, absent or unrecognised cause.
# - "stored failing terms" / "stored more-terms count": the as-written terms and the overflow count kept
#   with the block. "No failing terms are stored" means both are null (architecture D2a), which is not the
#   same as an empty list with count 0.
# - "the alert": the C-DOC-3 destructive alert on the Application detail page, read in DOM order.
# - "the alert's term list ... lists exactly": the items under the term label, in order, as exact strings.
# - "the alert shows no term list": no term label, no list, no empty list and no empty quotes.
# - "the alert shows no overflow line": the overflow slot is not rendered.
# - <copy:ID>: the design-spec.r2 copy slot with that ID, filled by the Copywriter. No final string appears
#   in this file. {document} is "resume" or "cover letter". {count} is an integer.
# - "the next generation writes the cover letter paragraph X citing Y": the model's reply holds a cover
#   letter whose only body paragraph is X, citing Y. Every resume line is the GOOD fixture from
#   apps/api/test/documents.int-spec.ts. "the next generation writes the resume summary line X citing Y" is
#   the mirror case.
# - Meaning check: unless a step says the meaning check confirms a line, the check runs, returns no
#   "supported" verdict for any line, and does not fail. That keeps R16's provider_error path out of play.
# - Posting setups for the Verdant Application, as EPIC-0012's postingGuard builds them:
#   "flags off" (no posting terms lent, no direction quote), "bridges on" (posting terms lent, no direction
#   quote), "direction on" (posting terms lent, direction quote "We will halve operational emissions by
#   2030").
#
# Copy slots: design-spec.r2.md exists, so every <copy:…> below uses its slot ID verbatim.

Feature: Blocked claim detail
  As a Candidate whose Application stopped at "Document blocked"
  I want the alert to say truthfully what kind of problem stopped the document, show the flagged words or numbers when they help, and let me generate again
  So that I understand the block in seconds and am never stuck

  Background:
    Given the Candidate "sam@example.com" is signed in
    And Career Profile version 1 is approved
    And Career Profile version 1 contains the facts:
      | fact id | fact                                                                                                                                                                                                               |
      | F1      | Built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd                                                                                                                       |
      | F2      | Senior Frontend Engineer at Brightwave Ltd, 2021–2024                                                                                                                                                              |
      | F3      | Mentored 6 junior developers                                                                                                                                                                                       |
      | F4      | Cut release cycle from 2 weeks to 3 days                                                                                                                                                                           |
      | F5      | Cut our release cycle from 3 weeks to 2 days                                                                                                                                                                       |
      | R1      | Acted as the primary frontend partner to product, backend and testing teams, translating ambiguous product requirements into clear technical solutions while identifying scope risks trade offs and reducing implementation rework by 50%. |
      | R2      | Identified and resolved stability issues, leading to a 25% reduction in production crashes and improved error observability across critical user journeys                                                         |
      | WIND    | Built wind farm financial models for offshore projects, forecasting revenue and cost                                                                                                                               |
      | PAY     | Supported the payments migration                                                                                                                                                                                   |
      | MIG     | Moved the billing service to Kubernetes                                                                                                                                                                            |
    And fact "F9" exists only in the unapproved draft Career Profile version 2
    And the Candidate has the Application "Frontend Engineer, Ads" at "Reddit" in state "prepared"
    And the Candidate has the Application "Sustainability Consultant" at "Verdant Energy" in state "prepared", whose posting text is "Build models in Tableau. Carbon accounting matters. We will halve operational emissions by 2030. We seek a Sustainability Consultant. You bring stakeholder alignment, roadmap ownership and quarterly forecasting cadence." with ATS gap keyword "carbon accounting"

  # ══════════════════════════════════════════════════════════════════════════════════════════════════
  Rule: 1. The paragraph claims more than its cited facts support (stories 1, 10)
  # ══════════════════════════════════════════════════════════════════════════════════════════════════

    # [F] validateDocument → unsupported_claim / claim_word / ["zorvex"]; [L] shown "Zorvex".
    @happy @ac-1.1
    Scenario: An unsupported word blocks the cover letter and the alert shows the reason, the term and the paragraph
      Given the next generation writes the cover letter paragraph "I built a React and TypeScript merchant dashboard at Brightwave Ltd on the Zorvex platform." citing "F1"
      When the Candidate generates Tailored Documents for the Reddit Application
      And the Candidate opens the Reddit Application detail page
      Then the alert's title is <copy:application.blocked.title>
      And the alert's reason is <copy:application.blocked.reason.unsupportedTerms> with {document} "cover letter"
      And the alert's term list is labelled <copy:application.blocked.terms.label.one> and lists exactly: "Zorvex"
      And the alert shows no overflow line
      And the alert quotes "I built a React and TypeScript merchant dashboard at Brightwave Ltd on the Zorvex platform." under <copy:application.blocked.claim.label>

    # [V] internal column; [L] shown column.
    @happy @ac-1.2
    Scenario Outline: Failing terms are shown as written in the line, never in the validator's internal form
      Given the validator checks the resume <section> line "<line>" citing "<cites>" with posting setup "<posting>" and meaning check "<verdict>"
      And it returns the failing values <internal>
      When that result is recorded as the block of the Reddit Application's resume
      Then the stored failure kind is "<kind>"
      And the stored failing terms are exactly, in order: <shown>
      And every stored failing term occurs in "<line>", compared case-insensitively

      Examples:
        | section | line                                                                                | cites       | posting   | verdict   | kind              | internal                                                                    | shown                                                                    |
        | summary | I led the Lagos office migration from June 2021 to Present and saved 1.5m in costs. | F1          | none      | none      | unsupported_terms | "lagos", "office", "migration", "6", "2021", "present", "1500000"            | "Lagos", "office", "migration", "June", "2021", "Present", "1.5m"        |
        | summary | Staff Engineer at Brightwave Ltd                                                    | (none)      | none      | none      | no_fact           | "staff", "engineer", "brightwave", "limited"                                | "Staff", "Engineer", "Brightwave", "Ltd"                                 |
        | summary | Built wind farm models in Tableau, forecasting revenue and cost.                    | WIND        | flags off | confirmed | unsupported_terms | "tableau"                                                                   | "Tableau"                                                                |
        | summary | Built wind farm financial models for offshore projects with other Consultants.      | WIND        | flags off | confirmed | unsupported_terms | "consultants"                                                               | "Consultants"                                                            |
        | summary | Led the payments migration                                                          | PAY         | flags off | confirmed | unsupported_terms | "led"                                                                       | "Led"                                                                    |
        | summary | Increased revenue by 40%                                                            | F1,F2,F3,F4 | none      | none      | unsupported_terms | "revenue", "40"                                                             | "revenue", "40"                                                          |
        | summary | Senior Frontend Engineer, 2018–2024                                                 | F1,F2,F3,F4 | none      | none      | unsupported_terms | "2018"                                                                      | "2018"                                                                   |

    # [V] internal values; [L] shown.
    @happy @ac-1.3
    Scenario Outline: Terms are de-duplicated case-insensitively and listed in first-appearance order, words and numbers together
      Given the validator checks the resume summary line "<line>" citing "<cites>"
      And it returns the failing values <internal>
      When that result is recorded as the block of the Reddit Application's resume
      And the Candidate opens the Reddit Application detail page
      Then the alert's term list is labelled <copy:application.blocked.terms.label.other> and lists exactly: <shown>

      Examples:
        | line                                                                                                       | cites | internal                                                          | shown                                                             |
        | Built a React and TypeScript merchant dashboard with GraphQL, then graphql caching and Zorvex, then ZORVEX. | F1    | "graphql", "caching", "zorvex"                                    | "GraphQL", "caching", "Zorvex"                                    |
        | I led the Lagos office migration from June 2021 to Present and saved 1.5m in costs.                        | F1    | "lagos", "office", "migration", "6", "2021", "present", "1500000" | "Lagos", "office", "migration", "June", "2021", "Present", "1.5m" |

    # [V] a value the locator cannot find; [L] nothing located → no list.
    @boundary @ac-1.4
    Scenario Outline: A block whose only failing value cannot be found as written shows the reason and the line, with no term list
      Given the validator checks the resume summary line "<line>" citing "WIND" with posting setup "<posting>" and meaning check "confirmed"
      And it returns reason "unsupported_claim", hard fail "<hard fail>" and the failing values <internal>
      When that result is recorded as the block of the Reddit Application's resume
      And the Candidate opens the Reddit Application detail page
      Then the stored failure kind is "unsupported_terms"
      And the stored failing terms are an empty list with a more-terms count of 0
      And the alert's reason is <copy:application.blocked.reason.unsupportedTerms> with {document} "resume"
      And the alert shows no term list
      And the alert shows no overflow line
      And the alert quotes "<line>" under <copy:application.blocked.claim.label>

      Examples:
        | line                                                                         | posting                     | hard fail     | internal            |
        | Built wind farm models, accounting for carbon, forecasting revenue and cost. | flags off                   | gap           | "carbon accounting" |
        | Built wind farm models for E.S.G. reporting, forecasting revenue and cost.   | flags off, posting "E.S.G." | borrowed_name | "esg"               |
      # Row 2's posting is "Build models for E.S.G. reporting. We seek a Sustainability Consultant.", flags off.

    # [S] synthetic: no input on this base yields a mix of locatable and unlocatable values (D1: every
    # tokenised value is locatable; single-value rules are all-or-nothing). Rule: D1 step 3, AC 1.4.
    @boundary @ac-1.4
    Scenario: A failing value that cannot be found is left out and the rest are still shown
      Given a validator result with reason "unsupported_claim", hard fail "claim_word", claim "I built Zorvex dashboards." and failing values "zorvex", "kubra"
      When that result is recorded as the block of the Reddit Application's cover letter
      Then the stored failing terms are exactly: "Zorvex"
      And the stored more-terms count is 0

    # [F] the paragraph survives dropUnsupportedSentences and blocks with ["remote"]; [L] "remote".
    @happy @ac-1.5
    Scenario: The owner's reproduction blocks the Reddit cover letter on the single word "remote"
      Given the next generation writes the cover letter paragraph "I work well in remote teams. I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%." citing "R1, R2"
      And no posting guard applies
      When the Candidate generates Tailored Documents for the Reddit Application
      Then the validator's result is reason "unsupported_claim" with hard fail "claim_word" and failing values "remote"
      And the stored failure kind is "unsupported_terms"
      And the stored failing terms are exactly: "remote"
      And the stored more-terms count is 0

    # [V] all four rows. Note for the orchestrator: run-brief.md says that removing the first sentence makes
    # the paragraph valid. On 3d36603b that holds only with a meaning-check verdict; without one, the
    # paragraph is P11 (not_confirmed).
    @boundary @ac-1.5 @ac-7.1
    Scenario Outline: What the meaning check changes for the Reddit paragraph
      Given the validator checks the cover letter paragraph "<paragraph>" citing "R1, R2" for the Reddit Application with meaning check "<verdict>"
      Then it returns <result>

      Examples:
        | paragraph                                                                                                                                                                    | verdict   | result                                                                         |
        | I work well in remote teams. I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%. | none      | reason "unsupported_claim", hard fail "claim_word", failing values "remote"   |
        | I work well in remote teams. I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%. | confirmed | ok                                                                             |
        | I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%.        | none      | reason "unsupported_claim", no hard fail, no failing values                    |
        | I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%.        | confirmed | ok                                                                             |

    # [V] internal; [L] shown and the count. Cap 20 (architecture D6).
    @boundary @ac-1.6
    Scenario Outline: Up to 20 terms are listed and the rest are counted in the overflow line
      Given the validator checks the resume summary line "<line>" citing "F1"
      And it returns <returned> distinct failing values
      When that result is recorded as the block of the Reddit Application's resume
      And the Candidate opens the Reddit Application detail page
      Then the stored failing terms are the first <listed> as written, in order, starting "<first>" and ending "<last>"
      And the stored more-terms count is <more>
      And the alert's term list has <listed> items
      And the alert's overflow line is <overflow>

      Examples:
        | line                                                                                                                                                                                                                                                     | returned | listed | first     | last      | more | overflow                                                   |
        | I used Alpha Bravo Charlie Delta Echo Foxtrot Golf Hotel India Juliett daily.                                                                                                                                                                             | 10       | 10     | Alpha     | Juliett   | 0    | not shown                                                  |
        | I Zetaaword Zetabword Zetacword Zetadword Zetaeword Zetafword Zetagword Zetahword Zetaiword Zetajword Zetakword Zetalword Zetamword Zetanword Zetaoword Zetapword Zetaqword Zetarword Zetasword Zetatword daily.                                         | 20       | 20     | Zetaaword | Zetatword | 0    | not shown                                                  |
        | I Zetaaword Zetabword Zetacword Zetadword Zetaeword Zetafword Zetagword Zetahword Zetaiword Zetajword Zetakword Zetalword Zetamword Zetanword Zetaoword Zetapword Zetaqword Zetarword Zetasword Zetatword Zetauword daily.                               | 21       | 20     | Zetaaword | Zetatword | 1    | <copy:application.blocked.terms.overflow.one> with {count} 1   |
        | I Zetaaword Zetabword Zetacword Zetadword Zetaeword Zetafword Zetagword Zetahword Zetaiword Zetajword Zetakword Zetalword Zetamword Zetanword Zetaoword Zetapword Zetaqword Zetarword Zetasword Zetatword Zetauword Zetavword Zetawword daily.           | 23       | 20     | Zetaaword | Zetatword | 3    | <copy:application.blocked.terms.overflow.other> with {count} 3 |

    # [V] P4 returns the quoted span (120 and 121 UTF-16 units, measured); [L] with OD-4.
    @boundary @ac-1.6 @ac-10.12
    Scenario Outline: A term of up to 120 characters is listed; a longer term is left out but counted (OD-4)
      Given the validator checks the resume summary line "I said \"<span>\" to the group." citing "F3" with posting setup "flags off" and meaning check "confirmed"
      And it returns reason "unsupported_claim", hard fail "unsourced_quote" and the single failing value "<span>" of <length> characters
      When that result is recorded as the block of the Reddit Application's resume
      And the Candidate opens the Reddit Application detail page
      Then the stored failing terms are <stored>
      And the stored more-terms count is <more>
      And the alert's term list is <list>
      And the alert's overflow line is <overflow>
      And the alert's reason is <copy:application.blocked.reason.unsupportedTerms> with {document} "resume"

      Examples:
        | span                                                                                                                       | length | stored                 | more | list                                                                          | overflow                                                     |
        | we rebuilt every merchant dashboard screen for speed and clarity across the entire product, in all regions every quarter   | 120    | exactly the span       | 0    | labelled <copy:application.blocked.terms.label.one> and holds exactly the span | not shown                                                    |
        | we rebuilt every merchant dashboard screen for speed and clarity across the entire product, in all regions, every quarter  | 121    | an empty list          | 1    | not shown                                                                     | <copy:application.blocked.terms.overflow.one> with {count} 1, directly under the reason |

    # [—] Web component test over a stored block with three terms.
    @happy @ac-1.7
    Scenario: Flagged terms are identifiable without colour and read in order by a screen reader
      Given the API reports the Reddit Application as blocked on its cover letter with cause "unsupported_terms", stored terms "GraphQL", "caching", "Zorvex" and a more-terms count of 0
      When the Candidate opens the Reddit Application detail page with a screen reader
      Then the term list is announced as a list named by <copy:application.blocked.terms.label.other> with 3 items, read in the order "GraphQL", "caching", "Zorvex"
      And the term list comes after the reason and before the quoted paragraph in reading order
      And each term is a text node whose text and label still identify it in forced-colours mode
      And the label and terms meet the contrast rules in design-spec.r2 for light, dark and increased contrast

    # [F] both rows survive repair and block with reason no_fact; [L] shown.
    @happy @ac-1.8
    Scenario Outline: A line that cites no fact is recorded as "no_fact" and shows its terms as written
      Given the next generation writes the <document> <part> "<line>" citing no fact
      When the Candidate generates Tailored Documents for the Reddit Application
      And the Candidate opens the Reddit Application detail page
      Then the stored failure kind is "no_fact"
      And the alert's reason is <copy:application.blocked.reason.noFact> with {document} "<document>"
      And the alert's term list is labelled <copy:application.blocked.terms.label.other> and lists exactly: <shown>

      Examples:
        | document     | part         | line                                      | shown                                 |
        | cover letter | paragraph    | I have 10 years of Kubernetes experience. | "10", "Kubernetes"                    |
        | resume       | summary line | Expert in Kubernetes and Terraform        | "Expert", "Kubernetes", "Terraform"   |

    # [V] every row (meaning check confirmed the line, except the posting row); [L] shown.
    @happy @ac-1.9
    Scenario Outline: The "unsupported_terms" message stays true for what the meaning check cannot lend
      Given the validator checks the <section> "<line>" citing "<cites>" with posting setup "<posting>" and meaning check "<verdict>"
      And it returns reason "unsupported_claim", hard fail "claim_word" and the failing values <internal>
      When that result is recorded as the block of the <application> Application's <document>
      Then the stored failure kind is "unsupported_terms"
      And the stored failing terms are exactly: <shown>
      And the alert's reason is <copy:application.blocked.reason.unsupportedTerms>

      Examples:
        | sort                                     | section                  | line                                                                                                               | cites | posting    | verdict   | application | document     | internal                      | shown                         |
        | capitalised word after a verdict         | resume summary line      | Built a React and TypeScript merchant dashboard for Zorvex with real care                                          | F1    | none       | confirmed | Reddit      | resume       | "zorvex"                      | "Zorvex"                      |
        | listed skill after a verdict             | resume summary line      | Built a React and TypeScript merchant dashboard on kubernetes with real care                                       | F1    | none       | confirmed | Reddit      | resume       | "kubernetes"                  | "kubernetes"                  |
        | title word after a verdict               | resume summary line      | Built a senior React and TypeScript merchant dashboard with real care                                              | F1    | none       | confirmed | Reddit      | resume       | "senior"                      | "senior"                      |
        | number after a verdict                   | resume summary line      | Built a React and TypeScript merchant dashboard for 40 merchants with real care                                    | F1    | none       | confirmed | Reddit      | resume       | "40"                          | "40"                          |
        | posting words the judge did not accept   | cover letter paragraph   | I built wind farm financial models for offshore projects with stakeholder alignment, forecasting revenue and cost. | WIND  | bridges on | none      | Verdant     | cover letter | "stakeholder", "alignment"    | "stakeholder", "alignment"    |

    # [—] Copy check. The forbidden phrases are PRD 1.10's own words, not copy.
    @sad @ac-1.10
    Scenario Outline: The term-list labels are neutral
      Given the copy deck defines <copy:<slot>>
      When the label is rendered for a block of kind "<kind>"
      Then its text contains none of "no fact supports", "missing", "not in your Career Profile", "not stated", "unsupported", compared case-insensitively
      And a design reviewer confirms it says only that these are what the check flagged

      Examples:
        | slot                                       | kind              |
        | application.blocked.terms.label.one        | unsupported_terms |
        | application.blocked.terms.label.other      | no_fact           |
        | application.blocked.numbers.label.one      | number_order      |
        | application.blocked.numbers.label.other    | number_order      |

    # [—] Web component test. The payloads are valid under the contract (architecture D5), which is why
    # layer L4 exists.
    @boundary @ac-1.11
    Scenario Outline: Only the three terms kinds show a list, whatever the response holds
      Given the API reports the Reddit Application as blocked on its cover letter with cause <cause>, stored terms "led", "Zorvex" and a more-terms count of 3
      When the Candidate opens the Reddit Application detail page
      Then the alert's reason is <copy:<reason slot>>
      And the alert shows no term list
      And the alert shows no overflow line

      Examples:
        | cause              | reason slot                                  |
        | "contact_detail"   | application.blocked.reason.contactDetail     |
        | "names_target"     | application.blocked.reason.namesTarget       |
        | "unknown_fact"     | application.blocked.reason.unknownFact       |
        | "not_confirmed"    | application.blocked.reason.notConfirmed      |
        | absent             | application.blocked.reason.fallback          |
        | "some_future_kind" | application.blocked.reason.fallback          |

  # ══════════════════════════════════════════════════════════════════════════════════════════════════
  Rule: 2. Number order (story 2)
  # ══════════════════════════════════════════════════════════════════════════════════════════════════

    # [F] validateDocument → unsupported_claim / number / ["2","3"].
    @sad @ac-2.1
    Scenario: A number-order block is recorded as "number_order" while the validator reason stays "unsupported_claim"
      Given the next generation writes the cover letter paragraph "I cut our release cycle from 2 days to 3 weeks." citing "F5"
      When the Candidate generates Tailored Documents for the Reddit Application
      Then the validator's result is reason "unsupported_claim" with hard fail "number" and failing values "2", "3"
      And the stored failure kind is "number_order"

    # [V] both rows; [L] shown (row 2 de-duplicates "2","2" to "2").
    @sad @ac-2.2
    Scenario Outline: The number-order alert shows its own message and the paragraph's numbers as written
      Given the validator checks the resume summary line "<line>" citing "<cites>"
      And it returns reason "unsupported_claim", hard fail "number" and the failing values <internal>
      When that result is recorded as the block of the Reddit Application's resume
      And the Candidate opens the Reddit Application detail page
      Then the alert's reason is <copy:application.blocked.reason.numberOrder> with {document} "resume"
      And the alert's term list is labelled <copy:<label slot>> and lists exactly: <shown>
      And the alert quotes "<line>" under <copy:application.blocked.claim.label>

      Examples:
        | line                                           | cites | internal   | shown      | label slot                               |
        | I cut our release cycle from 2 days to 3 weeks | F5    | "2", "3"   | "2", "3"   | application.blocked.numbers.label.other  |
        | Cut release cycle from 2 days to 2 weeks       | F4    | "2", "2"   | "2"        | application.blocked.numbers.label.one    |

    # [V] the AC's own example; [L] shown.
    @sad @ac-2.3
    Scenario: The PRD's number-order example is path P13 on this base
      Given the validator checks the resume summary line "I cut our release cycle from 2 days to 3 weeks" citing "F5"
      Then it returns reason "unsupported_claim", hard fail "number" and the failing values "2", "3"
      And the derived failure kind is "number_order"
      And the as-written terms are exactly: "2", "3"

  # ══════════════════════════════════════════════════════════════════════════════════════════════════
  Rule: 3. Contact detail (story 3)
  # ══════════════════════════════════════════════════════════════════════════════════════════════════

    # [F] both rows survive repair and block with contact_detail, unsupported [].
    @sad @ac-3.1
    Scenario Outline: A line with contact details is recorded as "contact_detail" and shows no list
      Given the next generation writes the <document> <part> "<line>" citing "F1"
      When the Candidate generates Tailored Documents for the Reddit Application
      And the Candidate opens the Reddit Application detail page
      Then the stored failure kind is "contact_detail"
      And no failing terms are stored
      And the alert's reason is <copy:application.blocked.reason.contactDetail> with {document} "<document>"
      And the alert shows no term list
      And the alert quotes "<line>" under <copy:application.blocked.claim.label>

      Examples:
        | document     | part         | line                                                                   |
        | cover letter | paragraph    | You can reach me at sam@example.com for references from Brightwave Ltd. |
        | resume       | summary line | Call me on 07700 900123 about the Brightwave Ltd dashboard.            |

    # [—] Copy check against PRD 3.2 / T5.
    @sad @ac-3.2
    Scenario: The contact-detail message is about contact details and never about a missing fact
      Given the copy deck defines <copy:application.blocked.reason.contactDetail>
      When it is rendered with {document} "cover letter" and with {document} "resume"
      Then a design reviewer confirms each says the text contained contact details, which Eve adds only in the document header
      And neither mentions a missing fact or tells the Candidate to add one

  # ══════════════════════════════════════════════════════════════════════════════════════════════════
  Rule: 4. Target name (story 4)
  # ══════════════════════════════════════════════════════════════════════════════════════════════════

    # [V] both rows (target employer "Reddit", role "Frontend Engineer, Ads"); [F] row 1.
    @sad @ac-4.1
    Scenario Outline: A cover-letter paragraph naming the employer or the role is recorded as "names_target" with no list
      Given the next generation writes the cover letter paragraph "<paragraph>" citing "F1"
      When the Candidate generates Tailored Documents for the Reddit Application
      And the Candidate opens the Reddit Application detail page
      Then the validator's result is reason "names_target" with hard fail "names_target" and no failing values
      And the stored failure kind is "names_target"
      And no failing terms are stored
      And the alert's reason is <copy:application.blocked.reason.namesTarget> with {document} "cover letter"
      And the alert shows no term list

      Examples:
        | matched  | paragraph                                                                              |
        | employer | I built a React and TypeScript merchant dashboard and want to bring that to Reddit.    |
        | role     | As a Frontend Engineer, Ads I would build a React and TypeScript merchant dashboard.   |

    # [—] design-spec.r2 R2-2: one string, {document} only.
    @sad @ac-4.2
    Scenario: The target-name message is identical whichever of employer or role matched, and names neither
      Given a "names_target" block on the Reddit Application whose paragraph names the employer
      And a "names_target" block on the Reddit Application whose paragraph names the role
      When the Candidate opens the detail page for each
      Then both alerts show exactly the same reason text from <copy:application.blocked.reason.namesTarget>
      And a design reviewer confirms the text says the paragraph named the employer or the role, which Eve writes itself, without saying which matched, without mentioning a missing fact, and without telling the Candidate to add one

  # ══════════════════════════════════════════════════════════════════════════════════════════════════
  Rule: 5. Unknown fact (story 5)
  # ══════════════════════════════════════════════════════════════════════════════════════════════════

    # [F] survives repair; unknown_fact, unsupported [].
    @sad @ac-5.1
    Scenario: A line citing a draft fact is recorded as "unknown_fact" with no list
      Given the next generation writes the resume summary line "Staff Engineer at Brightwave Ltd" citing "F9"
      When the Candidate generates Tailored Documents for the Reddit Application
      And the Candidate opens the Reddit Application detail page
      Then the stored failure kind is "unknown_fact"
      And no failing terms are stored
      And the alert's reason is <copy:application.blocked.reason.unknownFact> with {document} "resume"
      And the alert shows no term list
      And the alert quotes "Staff Engineer at Brightwave Ltd" under <copy:application.blocked.claim.label>

    # [—] Copy check against PRD 5.2.
    @sad @ac-5.2
    Scenario: The unknown-fact message says the cited fact was not among those Eve generated from
      Given the copy deck defines <copy:application.blocked.reason.unknownFact>
      Then a design reviewer confirms it says the text cited a fact that was not among the approved Career Profile facts Eve generated from
      And it does not say "not in your approved version", does not say the claim has no matching fact, and does not tell the Candidate to add a fact

  # ══════════════════════════════════════════════════════════════════════════════════════════════════
  Rule: 6. Applications blocked before this release (story 6)
  # ══════════════════════════════════════════════════════════════════════════════════════════════════

    # [—] Seeded row as the pre-change code wrote it.
    @boundary @ac-6.1
    Scenario: A pre-release blocked Application with a stored paragraph shows the fallback, the paragraph and no list
      Given the Reddit Application was blocked before this release, in state "documents_blocked", blocked document "cover_letter", blocked claim "I work well in remote teams. I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%." and no stored failure kind or terms
      When the Candidate opens the Reddit Application detail page
      Then the alert's reason is <copy:application.blocked.reason.fallback> with {document} "cover letter"
      And the alert shows no term list
      And the alert shows no overflow line
      And the alert quotes that paragraph under <copy:application.blocked.claim.label>

    @boundary @ac-6.2
    Scenario: A pre-release blocked Application with no stored paragraph shows the fallback alone
      Given the Reddit Application was blocked before this release, in state "documents_blocked", blocked document "resume", no blocked claim, and no stored failure kind or terms
      When the Candidate opens the Reddit Application detail page
      Then the alert's reason is <copy:application.blocked.reason.fallback> with {document} "resume"
      And the alert shows no claim label and no quote
      And the alert shows no term list

    @boundary @ac-6.3
    Scenario: The migration leaves pre-release blocked rows exactly as they were
      Given the Reddit Application was blocked before this release with blocked document "cover_letter" and a stored paragraph
      When the database migrations for this release run
      Then the Reddit Application's state, blocked document and blocked claim are unchanged
      And it has no stored failure kind, no stored failing terms and no stored more-terms count
      And no migration step re-validates, backfills or starts a generation

    @boundary @ac-6.4
    Scenario Outline: The API omits or nulls the new fields for an old row, and the web treats both the same
      Given the API reports the Reddit Application as blocked on its cover letter with a stored paragraph and the cause, terms and count <shape>
      When the Candidate opens the Reddit Application detail page
      Then the response is accepted
      And the alert's reason is <copy:application.blocked.reason.fallback> with {document} "cover letter"
      And the alert shows no term list

      Examples:
        | shape         |
        | absent        |
        | set to null   |

    # [—] Deploy order per architecture D5: web first, then migrate, then api.
    @boundary @ac-6.5
    Scenario Outline: A web build and an API build from either side of the change work together in the deploy order
      Given the web build is <web> and the API build is <api>
      And the Reddit Application is blocked
      When the Candidate opens the Reddit Application detail page
      Then the page renders the alert with <expected>

      Examples:
        | web                    | api                    | expected                                                                             |
        | from this release      | from before the release | the fallback reason, the stored paragraph and no term list                           |
        | from this release      | from this release      | the stored kind's reason, its terms when it is a terms kind, and the stored paragraph |

    # [V] each claim below was checked at 3d36603b and blocks with the path shown; the row is seeded as an
    # old row with no stored kind.
    @boundary @ac-6.6
    Scenario Outline: Old rows blocked by the EPIC-0012 validator render the fallback whatever path blocked them
      Given the Reddit Application was blocked before this release with blocked document "<document>", blocked claim "<claim>" and no stored failure kind or terms
      When the Candidate opens the Reddit Application detail page
      Then the alert's reason is <copy:application.blocked.reason.fallback>
      And the alert shows no term list

      Examples:
        | path | document     | claim                                                                                                                       |
        | P4   | resume       | I will "cut water use by 40" for the group.                                                                                 |
        | P5   | cover_letter | Your plan to “halve operational emissions by 2030” is clear. I met the target. I built wind farm financial models for offshore projects, forecasting revenue and cost. |
        | P10  | resume       | Led the payments migration                                                                                                  |
        | P12  | resume       | Drove the move of the billing service to Kubernetes                                                                         |
        | P13  | cover_letter | I cut our release cycle from 2 days to 3 weeks.                                                                             |

  # ══════════════════════════════════════════════════════════════════════════════════════════════════
  Rule: 7. Validator decisions unchanged (story 7)
  # ══════════════════════════════════════════════════════════════════════════════════════════════════

    # [V] every row, exact output at 3d36603b. "terms stored" is the D2a rule (yes = non-null column).
    # Posting setups use the Verdant Application; letters target Reddit unless the posting is set.
    @happy @ac-7.1 @ac-7.4 @ac-7.6
    Scenario Outline: Path census: one input per path, the unchanged validator output, the derived kind and the reason slot
      Given the validator checks the <section> "<line>" citing "<cites>" with posting setup "<posting>" and meaning check "<verdict>"
      Then it returns ok false, reason "<reason>", hard fail "<hard fail>", claim equal to the line and failing values <unsupported>
      And the derived failure kind is "<kind>"
      And failing terms are stored: <terms stored>
      And the alert for that block uses <copy:<reason slot>>

      Examples:
        | path | section                  | line                                                                                                                                                                                             | cites  | posting      | verdict   | reason            | hard fail         | unsupported                                                | kind              | terms stored | reason slot                                   |
        | P1   | cover letter paragraph   | You can reach me at sam@example.com for references from Brightwave Ltd.                                                                                                                         | F1     | none         | none      | contact_detail    | (none)            | (none)                                                     | contact_detail    | no           | application.blocked.reason.contactDetail      |
        | P2   | resume summary line      | Staff Engineer at Brightwave Ltd                                                                                                                                                                 | F9     | none         | none      | unknown_fact      | (none)            | (none)                                                     | unknown_fact      | no           | application.blocked.reason.unknownFact        |
        | P3   | cover letter paragraph   | I built a React and TypeScript merchant dashboard and want to bring that to Reddit.                                                                                                              | F1     | none         | none      | names_target      | names_target      | (none)                                                     | names_target      | no           | application.blocked.reason.namesTarget        |
        | P4   | resume summary line      | I will "cut water use by 40" for the group.                                                                                                                                                      | F3     | flags off    | confirmed | unsupported_claim | unsourced_quote   | "cut water use by 40"                                      | unsupported_terms | yes          | application.blocked.reason.unsupportedTerms   |
        | P5   | cover letter paragraph   | Your plan to “halve operational emissions by 2030” is clear. I met the target. I built wind farm financial models for offshore projects, forecasting revenue and cost.                          | WIND   | direction on | confirmed | unsupported_claim | completion_word   | "met"                                                      | unsupported_terms | yes          | application.blocked.reason.unsupportedTerms   |
        | P6   | resume summary line      | Built wind farm models with carbon accounting, forecasting revenue and cost.                                                                                                                     | WIND   | flags off    | confirmed | unsupported_claim | gap               | "carbon accounting"                                        | unsupported_terms | yes          | application.blocked.reason.unsupportedTerms   |
        | P7   | resume summary line      | Built wind farm financial models for offshore projects as a sustainability consultant.                                                                                                           | WIND   | flags off    | confirmed | unsupported_claim | role_noun         | "consultant"                                               | unsupported_terms | yes          | application.blocked.reason.unsupportedTerms   |
        | P8   | resume summary line      | Built wind farm models in tableau, forecasting revenue and cost.                                                                                                                                 | WIND   | flags off    | confirmed | unsupported_claim | borrowed_name     | "tableau"                                                  | unsupported_terms | yes          | application.blocked.reason.unsupportedTerms   |
        | P9   | cover letter paragraph   | I built wind farm financial models for offshore projects with stakeholder alignment and roadmap work, forecasting revenue and cost.                                                              | WIND   | bridges on   | confirmed | unsupported_claim | posting_term      | "stakeholder", "alignment", "roadmap"                      | unsupported_terms | yes          | application.blocked.reason.unsupportedTerms   |
        | P10  | resume summary line      | Led the payments migration                                                                                                                                                                       | PAY    | flags off    | confirmed | unsupported_claim | support_inflation | "led"                                                      | unsupported_terms | yes          | application.blocked.reason.unsupportedTerms   |
        | P11  | resume summary line      | I mentored 6 junior developers through the year.                                                                                                                                                 | F3     | none         | none      | unsupported_claim | (none)            | (none)                                                     | not_confirmed     | no           | application.blocked.reason.notConfirmed       |
        | P12  | resume summary line      | Drove the move of the billing service to Kubernetes                                                                                                                                              | MIG    | none         | none      | unsupported_claim | (none)            | "drove"                                                    | not_confirmed     | no           | application.blocked.reason.notConfirmed       |
        | P13  | resume summary line      | I cut our release cycle from 2 days to 3 weeks                                                                                                                                                   | F5     | none         | none      | unsupported_claim | number            | "2", "3"                                                   | number_order      | yes          | application.blocked.reason.numberOrder        |
        | P14  | resume summary line      | Expert in Kubernetes and Terraform                                                                                                                                                               | (none) | none         | none      | no_fact           | (none)            | "expert", "kubernetes", "terraform"                        | no_fact           | yes          | application.blocked.reason.noFact             |
        | P15  | cover letter paragraph   | I work well in remote teams. I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%. | R1, R2 | none         | none      | unsupported_claim | claim_word        | "remote"                                                   | unsupported_terms | yes          | application.blocked.reason.unsupportedTerms   |
      # P5 and P9 target the Verdant Application ("Verdant Energy", "Sustainability Consultant").

    # [V] every row: the first check in AC 7.2's order wins.
    @happy @ac-7.2
    Scenario Outline: The check order is unchanged when a line fails more than one check
      Given the validator checks the <section> "<line>" citing "<cites>" with posting setup "<posting>" and meaning check "<verdict>"
      Then it returns reason "<reason>", hard fail "<hard fail>" and failing values <unsupported>

      Examples:
        | fails                               | section                | line                                                          | cites | posting   | verdict   | reason            | hard fail       | unsupported           |
        | contact + unknown fact + target     | cover letter paragraph | Reach me at sam@example.com about my Staff work at Reddit.     | F9    | none      | none      | contact_detail    | (none)          | (none)                |
        | unknown fact + target + word        | cover letter paragraph | I want to bring my Staff work to Reddit.                      | F9    | none      | none      | unknown_fact      | (none)          | (none)                |
        | target + word                       | cover letter paragraph | I want to bring my Zorvex work to Reddit.                     | F1    | none      | none      | names_target      | names_target    | (none)                |
        | quotation + word                    | resume summary line    | I will "cut water use by 40" with Zorvex.                     | F3    | flags off | confirmed | unsupported_claim | unsourced_quote | "cut water use by 40" |
        | gap + role noun                     | resume summary line    | Built wind farm models with carbon accounting as a consultant. | WIND  | flags off | confirmed | unsupported_claim | gap             | "carbon accounting"   |
        | scope verb + number order           | resume summary line    | Led the cut of our release cycle from 2 days to 3 weeks       | F5    | none      | none      | unsupported_claim | (none)          | "led"                 |

    @happy @ac-7.2
    Scenario: Word lists, limits and thresholds are byte-identical to origin/main 3d36603b
      When document-claims.ts, claim-check.ts, company-direction.ts and contact-detail.ts are compared with origin/main 3d36603b
      Then document-claims.ts, company-direction.ts and contact-detail.ts are unchanged
      And claim-check.ts differs only by the span-recording refactor of tokenise and the new writtenClaims export, with every list, regex and threshold unchanged

    @happy @ac-7.3
    Scenario: Existing validator suites pass without an edited expectation
      When the claim-check, document-claims, company-direction, tailoring-flags, realistic-lines and EPIC-0012 QA suites run
      Then every test passes
      And no expected ok, reason, unsupported or hardFail value in them differs from origin/main 3d36603b

    # [F] P1 letter paragraph blocks; the resume is valid.
    @sad @ac-7.5
    Scenario: Generation still stops at the first failing paragraph, keeps no blocked file and offers no download
      Given the next generation writes the cover letter paragraph "You can reach me at sam@example.com for references from Brightwave Ltd." citing "F1"
      When the Candidate generates Tailored Documents for the Reddit Application
      Then the Reddit Application is in state "documents_blocked" with blocked document "cover_letter"
      And no Tailored Document file is stored for the Reddit Application
      And the detail page offers no download for either document

    @sad @ac-7.5
    Scenario: An unjudged-only letter block after a failed meaning-check call is still a provider error, not a block
      Given the next generation writes the cover letter paragraph "I mentored 6 junior developers through the year." citing "F3"
      And the meaning-check call fails
      When the Candidate generates Tailored Documents for the Reddit Application
      Then the Reddit Application is in state "documents_failed" with failure "provider_error"
      And no failure kind and no failing terms are stored

    @happy @ac-7.7
    Scenario: The repair and counting functions that share checkLine return the same results, and the hard-fail log stays counts only
      When fallBackToFactWording, dropUnsupportedSentences, needsMeaningCheck, letterBlocksOnlyOnUnjudged, settleCappedLetter and hardFailCounts run over the existing fixtures
      Then each returns what it returns on origin/main 3d36603b
      And the documents.hard_fail log line carries counts per hard-fail code only, with no term and no line text

  # ══════════════════════════════════════════════════════════════════════════════════════════════════
  Rule: 8. Storage, scope and copy slots (all stories)
  # ══════════════════════════════════════════════════════════════════════════════════════════════════

    # [F] block A (claim_word "zorvex") and block B (contact_detail).
    @happy @ac-8.1
    Scenario: A new block replaces the paragraph, kind, terms and count together
      Given the Reddit Application is blocked on its cover letter paragraph "I built a React and TypeScript merchant dashboard at Brightwave Ltd on the Zorvex platform." with failure kind "unsupported_terms" and stored terms "Zorvex"
      And the next generation writes the cover letter paragraph "You can reach me at sam@example.com for references from Brightwave Ltd." citing "F1"
      When the Candidate presses "Generate again" on the Reddit Application and the generation finishes
      Then the Reddit Application is in state "documents_blocked" with blocked claim "You can reach me at sam@example.com for references from Brightwave Ltd."
      And the stored failure kind is "contact_detail"
      And no failing terms are stored
      And the detail response carries no terms and no more-terms count
      And the alert shows no term list and does not show "Zorvex"

    @boundary @ac-8.1
    Scenario: Storage refuses a block whose terms do not belong to its kind
      Given the Reddit Application is blocked on its cover letter
      When a write sets failure kind "not_confirmed" with an empty term list and a more-terms count of 0
      Then the write is refused by the "application_blocked_claim_terms_kind" check
      And the row keeps its previous block values

    @happy @ac-8.2
    Scenario Outline: After "Generate again", no old reason or terms appear in any later state
      Given the Reddit Application is blocked on its cover letter with failure kind "unsupported_terms" and stored terms "Zorvex"
      And the next generation ends in <outcome>
      When the Candidate presses "Generate again" on the Reddit Application
      Then while it is "generating" the detail page shows no blocked alert
      And when it reaches "<state>" the detail page shows no blocked alert and no "Zorvex"
      And the Reddit Application has no blocked document, blocked claim, failure kind, failing terms or more-terms count

      Examples:
        | outcome                                         | state           |
        | valid documents                                 | documents_ready |
        | a generation failure                            | documents_failed |
        | the cost pause, with documents already removed  | prepared        |

    @happy @ac-8.3
    Scenario: The new fields are separate from the submission-block fields
      Given the Reddit Application has submission-block reason, sub-reason and detail values from an earlier submission
      And it is blocked on its cover letter with failure kind "unsupported_terms"
      When the block is recorded
      Then the submission-block reason, sub-reason and detail are unchanged
      And no stored name for the failure kind, terms or count is the same as, or confusable with, blocked_reason, blocked_sub_reason, blocked_detail, blocked_at or blocked_question

    @happy @ac-8.4
    Scenario: Deleting an Application's detailed records clears the kind, terms and count with the paragraph
      Given the Reddit Application is blocked on its cover letter with failure kind "unsupported_terms" and stored terms "Zorvex"
      When the Candidate deletes the Reddit Application's detailed records
      Then the Reddit Application has no blocked claim, failure kind, failing terms or more-terms count
      And its state is still "documents_blocked" with blocked document "cover_letter"
      And the detail response carries no cause, terms or count

    @permission @ac-8.5
    Scenario Outline: Only the owning Candidate can read the failure kind and terms
      Given the Reddit Application of "sam@example.com" is blocked with failure kind "unsupported_terms" and stored terms "Zorvex"
      And the Candidate "alex@example.com" also has an account
      When <reader> requests the Reddit Application
      Then <outcome>

      Examples:
        | reader                                            | outcome                                                                   |
        | the Candidate "alex@example.com"                  | the Application is reported as not found, and no response contains "Zorvex" |
        | an unauthenticated request                        | the request is refused, and no response contains "Zorvex"                 |
        | a database query under "alex@example.com"'s tenant | no row of that Application is returned                                    |

    @permission @ac-8.5
    Scenario: The kind, terms and paragraph stay out of logs, emails, the daily summary and analytics
      Given the Reddit Application is blocked on its cover letter with failure kind "unsupported_terms" and stored terms "Zorvex"
      When the block is recorded and the daily summary email for "sam@example.com" is built
      Then no log line, event, metric, email or summary contains "Zorvex", "unsupported_terms" or the paragraph
      And the daily summary keeps its existing "document validation blocked" line unchanged

    # [F] both rows block as shown; [L] shown terms.
    @sad @ac-8.6
    Scenario Outline: Model output in the paragraph and the terms is shown as plain text
      Given the next generation writes the cover letter paragraph "<paragraph>" citing "F1"
      When the Candidate generates Tailored Documents for the Reddit Application
      And the Candidate opens the Reddit Application detail page
      Then the stored failure kind is "unsupported_terms"
      And the alert's term list lists exactly: <shown>
      And the alert quotes "<paragraph>" character for character, as text
      And the alert contains no element, link, emphasis or script created from the paragraph or the terms

      Examples:
        | paragraph                                                                                              | shown                                    |
        | I built a React and TypeScript merchant dashboard with **Zorvex** and [Kubra](https://kubra.example).  | "Zorvex", "Kubra", "https", "example"    |
        | I built a React and TypeScript merchant dashboard with Zorvex <script>alert(1)</script>                | "script>alert(1)</script"                |
      # Row 2: the validator reads <…> as a quotation, so the block is P4 (unsourced_quote) and the term is
      # the raw span between the marks, exactly as returned.

    # [—] Copy slots from design-spec.r2; reason slot per kind, label slot for terms kinds.
    @happy @ac-8.7
    Scenario Outline: Each kind uses its copy slots from the copy deck
      Given the API reports the Reddit Application as blocked on its <document> with cause <cause>, stored terms <terms> and a more-terms count of 0
      When the Candidate opens the Reddit Application detail page
      Then the alert's title is <copy:application.blocked.title>
      And the alert's reason is <copy:<reason slot>> with {document} "<document>"
      And the alert's term label is <label>
      And the alert's claim label is <copy:application.blocked.claim.label>

      Examples:
        | cause               | document     | terms              | reason slot                                 | label                                              |
        | "unsupported_terms" | cover letter | "remote"           | application.blocked.reason.unsupportedTerms | <copy:application.blocked.terms.label.one>         |
        | "number_order"      | resume       | "2", "3"           | application.blocked.reason.numberOrder      | <copy:application.blocked.numbers.label.other>     |
        | "no_fact"           | resume       | "10", "Kubernetes" | application.blocked.reason.noFact           | <copy:application.blocked.terms.label.other>       |
        | "contact_detail"    | cover letter | none               | application.blocked.reason.contactDetail    | not shown                                          |
        | "names_target"      | cover letter | none               | application.blocked.reason.namesTarget      | not shown                                          |
        | "unknown_fact"      | resume       | none               | application.blocked.reason.unknownFact      | not shown                                          |
        | "not_confirmed"     | cover letter | none               | application.blocked.reason.notConfirmed     | not shown                                          |
        | absent              | cover letter | none               | application.blocked.reason.fallback         | not shown                                          |

    @happy @ac-8.7
    Scenario: The status badge C-DOC-7 is unchanged
      Given the Reddit Application is blocked on its cover letter with failure kind "unsupported_terms"
      When the Candidate opens the Reddit Application detail page
      Then the header badge is C-DOC-7 exactly as in EPIC-0001 design-spec.r4

    # [V] each claim, cited as shown; [L] shown terms. These are the replacement rows for EPIC-0001's
    # outline (see the checklist at the end).
    @sad @ac-8.8 @ac-5.3
    Scenario Outline: The EPIC-0001 unsourced-claim examples are blocked with their kind and as-written terms
      Given the validator checks the resume summary line "<claim>" citing "<cites>"
      Then the derived failure kind is "<kind>"
      And the as-written terms are exactly: <shown>
      And the alert for that block uses <copy:<reason slot>> with {document} "resume"

      Examples: Citing every approved fact
        | claim                               | cites       | kind              | shown                                         | reason slot                                 |
        | 10 years of Kubernetes experience   | F1,F2,F3,F4 | unsupported_terms | "10", "Kubernetes"                            | application.blocked.reason.unsupportedTerms |
        | Increased revenue by 40%            | F1,F2,F3,F4 | unsupported_terms | "revenue", "40"                               | application.blocked.reason.unsupportedTerms |
        | Senior Frontend Engineer, 2018–2024 | F1,F2,F3,F4 | unsupported_terms | "2018"                                        | application.blocked.reason.unsupportedTerms |
        | AWS Certified Solutions Architect   | F1,F2,F3,F4 | unsupported_terms | "AWS", "Certified", "Solutions", "Architect"  | application.blocked.reason.unsupportedTerms |
        | Staff Engineer at Brightwave Ltd    | F1,F2,F3,F4 | unsupported_terms | "Staff"                                       | application.blocked.reason.unsupportedTerms |

      Examples: Citing no fact
        | claim                               | cites  | kind    | shown                                               | reason slot                       |
        | 10 years of Kubernetes experience   | (none) | no_fact | "10", "Kubernetes"                                  | application.blocked.reason.noFact |
        | Increased revenue by 40%            | (none) | no_fact | "revenue", "40"                                     | application.blocked.reason.noFact |
        | Senior Frontend Engineer, 2018–2024 | (none) | no_fact | "Senior", "Frontend", "Engineer", "2018", "2024"    | application.blocked.reason.noFact |
        | AWS Certified Solutions Architect   | (none) | no_fact | "AWS", "Certified", "Solutions", "Architect"        | application.blocked.reason.noFact |
        | Staff Engineer at Brightwave Ltd    | (none) | no_fact | "Staff", "Engineer", "Brightwave", "Ltd"            | application.blocked.reason.noFact |

    @boundary @ac-8.9
    Scenario Outline: The stored kind accepts exactly the seven values and null
      Given the Reddit Application is blocked on its cover letter
      When a write sets its failure kind to <value>, with terms only when the value is a terms kind
      Then the write is <outcome>

      Examples:
        | value               | outcome                                                           |
        | "unsupported_terms" | accepted                                                          |
        | "number_order"      | accepted                                                          |
        | "no_fact"           | accepted                                                          |
        | "contact_detail"    | accepted                                                          |
        | "names_target"      | accepted                                                          |
        | "unknown_fact"      | accepted                                                          |
        | "not_confirmed"     | accepted                                                          |
        | null                | accepted                                                          |
        | "fallback"          | refused by the "application_blocked_claim_cause_check" check      |
        | "goal_completion"   | refused by the "application_blocked_claim_cause_check" check      |
        | "unsourced_quote"   | refused by the "application_blocked_claim_cause_check" check      |

    @boundary @ac-8.10
    Scenario: No row outside "documents_blocked" carries a kind or terms
      Given the Reddit Application is blocked on its cover letter with failure kind "number_order" and stored terms "2", "3"
      And the next generation writes only valid lines
      When the Candidate presses "Generate again" on the Reddit Application and the generation finishes
      Then the Reddit Application is in state "documents_ready"
      And it has no blocked document, blocked claim, failure kind, failing terms or more-terms count
      And a write that sets failure kind "number_order" on a row whose blocked document is null is refused by the "application_blocked_claim_cause_blocked" check

    # [V] fixture per path from the census; [—] copy truth.
    @manual @ac-8.11
    Scenario Outline: Each kind's message is checked against its truth rules on a fixture from its paths
      Given the alert is rendered for the census fixture of path <path> with {document} "<document>"
      Then a design reviewer confirms <copy:<reason slot>> is true for that fixture under PRD T1 to T6
      And the automated render test asserts the alert uses <copy:<reason slot>> for that fixture

      Examples:
        | path | document     | reason slot                                 |
        | P1   | cover letter | application.blocked.reason.contactDetail    |
        | P2   | resume       | application.blocked.reason.unknownFact      |
        | P3   | cover letter | application.blocked.reason.namesTarget      |
        | P4   | resume       | application.blocked.reason.unsupportedTerms |
        | P5   | cover letter | application.blocked.reason.unsupportedTerms |
        | P6   | resume       | application.blocked.reason.unsupportedTerms |
        | P7   | resume       | application.blocked.reason.unsupportedTerms |
        | P8   | resume       | application.blocked.reason.unsupportedTerms |
        | P9   | cover letter | application.blocked.reason.unsupportedTerms |
        | P10  | resume       | application.blocked.reason.unsupportedTerms |
        | P11  | resume       | application.blocked.reason.notConfirmed     |
        | P12  | resume       | application.blocked.reason.notConfirmed     |
        | P13  | resume       | application.blocked.reason.numberOrder      |
        | P14  | resume       | application.blocked.reason.noFact           |
        | P15  | cover letter | application.blocked.reason.unsupportedTerms |
        | none | cover letter | application.blocked.reason.fallback         |

  # ══════════════════════════════════════════════════════════════════════════════════════════════════
  Rule: 9. Meaning not confirmed (story 9)
  # ══════════════════════════════════════════════════════════════════════════════════════════════════

    # [V] every row.
    @sad @ac-9.1
    Scenario Outline: P11 and P12 are recorded as "not_confirmed", whether or not the line cites facts
      Given the validator checks the <section> "<line>" citing "<cites>"
      And it returns reason "unsupported_claim", no hard fail, and failing values <unsupported>
      When that result is recorded as the block of the Reddit Application's <document>
      Then the stored failure kind is "not_confirmed"
      And no failing terms are stored

      Examples:
        | path | section                | line                                                | cites  | unsupported | document     |
        | P11  | resume summary line    | I mentored 6 junior developers through the year.    | F3     | (none)      | resume       |
        | P11  | cover letter paragraph | I am glad to write to you today.                    | (none) | (none)      | cover letter |
        | P12  | resume summary line    | Drove the move of the billing service to Kubernetes | MIG    | "drove"     | resume       |
        | P12  | resume summary line    | Built a React and TypeScript merchant dashboard with real care | F1 | "built" | resume     |

    # [F] the paragraph survives repair and blocks with no hard fail.
    @sad @ac-9.2
    Scenario: The not-confirmed alert shows its message and the paragraph
      Given the next generation writes the cover letter paragraph "I mentored 6 junior developers through the year." citing "F3"
      When the Candidate generates Tailored Documents for the Reddit Application
      And the Candidate opens the Reddit Application detail page
      Then the stored failure kind is "not_confirmed"
      And the alert's reason is <copy:application.blocked.reason.notConfirmed> with {document} "cover letter"
      And the alert quotes "I mentored 6 junior developers through the year." under <copy:application.blocked.claim.label>

    # [V] P12 returns "drove", which is never stored or shown.
    @sad @ac-9.3
    Scenario: A not-confirmed block never shows a list, even when the validator returned scope verbs
      Given the validator checks the resume summary line "Drove the move of the billing service to Kubernetes" citing "MIG"
      And it returns reason "unsupported_claim", no hard fail and the failing values "drove"
      When that result is recorded as the block of the Reddit Application's resume
      And the Candidate opens the Reddit Application detail page
      Then no failing terms are stored
      And the detail response carries no terms and no more-terms count
      And the alert shows no term list
      And the alert shows no overflow line
      And no part of the alert outside the quoted line shows "Drove"

    @sad @ac-9.4
    Scenario: The not-confirmed message never claims a word is missing, a fact is needed, or the check rejected the text
      Given the copy deck defines <copy:application.blocked.reason.notConfirmed>
      When it is rendered with {document} "resume" and with {document} "cover letter"
      Then its text contains none of "missing", "unsupported", "not stated", "Career Profile", "add", "rejected", "refused", "false", "passed", compared case-insensitively
      And a design reviewer confirms it does not say the text cites facts, does not say the rest passed, and does not point to a list

    # [V] (a), (b), (c), (d) on 3d36603b.
    @sad @ac-9.5
    Scenario Outline: The four not-confirmed test cases from PRD 9.5
      Given the validator checks the <section> "<line>" citing "<cites>" with meaning check "<verdict>"
      Then it returns <result>
      And the derived failure kind is <kind>

      Examples:
        | case | section                | line                                                | cites  | verdict   | result                                                             | kind              |
        | a    | resume summary line    | I mentored 6 junior developers through the year.    | F3     | none      | reason "unsupported_claim", no hard fail, no failing values        | "not_confirmed"   |
        | b    | resume summary line    | I mentored 6 junior developers through the year.    | F3     | confirmed | ok                                                                 | none              |
        | c    | resume summary line    | Drove the move of the billing service to Kubernetes | MIG    | none      | reason "unsupported_claim", no hard fail, failing values "drove"   | "not_confirmed"   |
        | d    | resume summary line    | I enjoy working with people.                        | (none) | none      | reason "unsupported_claim", no hard fail, no failing values        | "not_confirmed"   |

    @sad @ac-9.6
    Scenario: The not-confirmed message may mention generating again but adds no action and makes no promise
      Given the copy deck defines <copy:application.blocked.reason.notConfirmed>
      When the alert renders for a "not_confirmed" block on the Reddit Application
      Then the alert contains no link, button or other control
      And the existing "Generate again" control below the alert is the only action
      And a design reviewer confirms the text does not instruct a retry and does not promise that a retry will pass

  # ══════════════════════════════════════════════════════════════════════════════════════════════════
  Rule: 10. Rules folded into "unsupported_terms" (story 10)
  # ══════════════════════════════════════════════════════════════════════════════════════════════════

    # The outline OD-1 kind 1 asks for: every validator path folded into unsupported_terms gives the one
    # message, and a list wherever a term can be located.
    # [V] reason, hard fail and values; [L] shown terms and label.
    @happy @ac-10.1 @ac-10.9 @ac-1.1
    Scenario Outline: Every rule folded into "unsupported_terms" produces the same message, with a list where the term is found
      Given the validator checks the <section> "<line>" citing "<cites>" for the <application> Application with posting setup "<posting>" and meaning check "<verdict>"
      And it returns reason "unsupported_claim", hard fail "<hard fail>" and the failing values <internal>
      When that result is recorded as the block of the <application> Application's <document>
      And the Candidate opens the <application> Application detail page
      Then the stored failure kind is "unsupported_terms"
      And the alert's reason is <copy:application.blocked.reason.unsupportedTerms> with {document} "<document>"
      And the alert's term list is labelled <copy:<label slot>> and lists exactly: <shown>
      And no other reason slot is used

      Examples:
        | path | hard fail         | section                | line                                                                                                                                                         | cites  | application | posting      | verdict   | document     | internal                              | shown                                 | label slot                             |
        | P4   | unsourced_quote   | resume summary line    | I will "cut water use by 40" for the group.                                                                                                                  | F3     | Verdant     | flags off    | confirmed | resume       | "cut water use by 40"                 | "cut water use by 40"                 | application.blocked.terms.label.one    |
        | P5   | completion_word   | cover letter paragraph | Your plan to “halve operational emissions by 2030” is clear. I met the target. I built wind farm financial models for offshore projects, forecasting revenue and cost. | WIND | Verdant | direction on | confirmed | cover letter | "met"                                 | "met"                                 | application.blocked.terms.label.one    |
        | P6   | gap               | resume summary line    | Built wind farm models with carbon accounting, forecasting revenue and cost.                                                                                 | WIND   | Verdant     | flags off    | confirmed | resume       | "carbon accounting"                   | "carbon accounting"                   | application.blocked.terms.label.one    |
        | P7   | role_noun         | resume summary line    | Built wind farm financial models for offshore projects as a sustainability consultant.                                                                       | WIND   | Verdant     | flags off    | confirmed | resume       | "consultant"                          | "consultant"                          | application.blocked.terms.label.one    |
        | P8   | borrowed_name     | resume summary line    | Built wind farm models in Tableau, forecasting revenue and cost.                                                                                             | WIND   | Verdant     | flags off    | confirmed | resume       | "tableau"                             | "Tableau"                             | application.blocked.terms.label.one    |
        | P9   | posting_term      | cover letter paragraph | I built wind farm financial models for offshore projects with stakeholder alignment and roadmap work, forecasting revenue and cost.                          | WIND   | Verdant     | bridges on   | confirmed | cover letter | "stakeholder", "alignment", "roadmap" | "stakeholder", "alignment", "roadmap" | application.blocked.terms.label.other  |
        | P9   | posting_term      | resume skills line     | Financial models, forecasting, alignment                                                                                                                     | WIND   | Verdant     | bridges on   | confirmed | resume       | "alignment"                           | "alignment"                           | application.blocked.terms.label.one    |
        | P10  | support_inflation | resume summary line    | Led the payments migration                                                                                                                                   | PAY    | Verdant     | flags off    | confirmed | resume       | "led"                                 | "Led"                                 | application.blocked.terms.label.one    |
        | P15  | claim_word        | cover letter paragraph | I work well in remote teams. I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%. | R1, R2 | Reddit | none | none | cover letter | "remote" | "remote" | application.blocked.terms.label.one |
      # P9 rows: a letter paragraph with three posting terms (over POSTING_TERM_LIMIT 2), and a skills line
      # with one posting term (posting terms are not allowed in a skills line). Both use the one message
      # (AC 10.9).

    # [V] P6 with the keyword reordered and with its case changed; [L] located or not.
    @boundary @ac-10.11
    Scenario Outline: A gap keyword is shown only when it can be found as written, never in the posting's or the ATS form
      Given the validator checks the resume summary line "<line>" citing "WIND" for the Verdant Application with posting setup "flags off" and meaning check "confirmed"
      And it returns reason "unsupported_claim", hard fail "gap" and the failing values "carbon accounting"
      When that result is recorded as the block of the Verdant Application's resume
      And the Candidate opens the Verdant Application detail page
      Then the alert's reason is <copy:application.blocked.reason.unsupportedTerms> with {document} "resume"
      And the alert's term list is <list>

      Examples:
        | line                                                                          | list                                                                                    |
        | Built wind farm models with carbon accounting, forecasting revenue and cost.  | labelled <copy:application.blocked.terms.label.one> and lists exactly: "carbon accounting" |
        | Built wind farm models with Carbon Accounting, forecasting revenue and cost.  | labelled <copy:application.blocked.terms.label.one> and lists exactly: "Carbon Accounting" |
        | Built wind farm models, accounting for carbon, forecasting revenue and cost.  | not shown                                                                               |

    # [V] the quoted span is returned whole; [L] it is one item, unsplit.
    @boundary @ac-10.12
    Scenario: A quotation is shown as one item, as written, not split into words
      Given the validator checks the resume summary line "I will \"cut water use by 40\" for the group." citing "F3" for the Verdant Application with posting setup "flags off" and meaning check "confirmed"
      And it returns reason "unsupported_claim", hard fail "unsourced_quote" and the single failing value "cut water use by 40"
      When that result is recorded as the block of the Verdant Application's resume
      And the Candidate opens the Verdant Application detail page
      Then the alert's term list is labelled <copy:application.blocked.terms.label.one> and lists exactly one item: "cut water use by 40"
      And that item is not truncated

    # [S] a hard-fail code this build does not know. See the conflict note at the end about
    # unsupported_claim + names_target.
    @sad @ac-10.10
    Scenario: A reason and hard-fail combination outside the path table stores no kind and shows the fallback
      Given a validator result with reason "unsupported_claim", hard fail "future_code", claim "I built Zorvex dashboards." and failing values "zorvex"
      When that result is recorded as the block of the Reddit Application's cover letter
      Then the Reddit Application is in state "documents_blocked" with blocked claim "I built Zorvex dashboards."
      And no failure kind and no failing terms are stored
      And the alert's reason is <copy:application.blocked.reason.fallback> with {document} "cover letter"
      And the alert shows no term list

    @sad @ac-10.10
    Scenario: The web shows the fallback for a kind value it does not know, instead of failing to parse
      Given the API reports the Reddit Application as blocked on its cover letter with cause "some_future_kind", stored terms "Zorvex" and a more-terms count of 2
      And the Applications list response contains the Reddit Application and the Verdant Application
      When the Candidate opens the Applications list and then the Reddit Application detail page
      Then both responses are accepted and both Applications are listed
      And the alert's reason is <copy:application.blocked.reason.fallback>
      And the alert shows no term list
      And the alert shows no overflow line

  # ══════════════════════════════════════════════════════════════════════════════════════════════════
  Rule: 11. Generate again from a blocked Application (story 8, OD-2)
  # ══════════════════════════════════════════════════════════════════════════════════════════════════

    # Today this transition raises 23514 on application_blocked_pair. The repository test runs red first.
    @happy @ac-11.1
    Scenario: "Generate again" from a blocked Application starts a generation
      Given the Reddit Application is blocked on its cover letter with failure kind "unsupported_terms" and stored terms "Zorvex"
      When the Candidate presses "Generate again" on the Reddit Application
      Then the request is accepted and the response reports state "generating"
      And no error is shown

    # [F] the new-block row blocks as not_confirmed (P11).
    @happy @ac-11.2
    Scenario Outline: The generation after "Generate again" ends like any other
      Given the Reddit Application is blocked on its cover letter paragraph "I built a React and TypeScript merchant dashboard at Brightwave Ltd on the Zorvex platform." with failure kind "unsupported_terms" and stored terms "Zorvex"
      And the next generation <next>
      When the Candidate presses "Generate again" on the Reddit Application and the generation finishes
      Then the Reddit Application is in state "<state>"
      And <then>

      Examples:
        | next                                                                                                    | state             | then                                                                                                                   |
        | writes only valid lines                                                                                 | documents_ready   | both documents can be downloaded and there is no blocked claim, failure kind or failing terms                          |
        | writes the cover letter paragraph "I mentored 6 junior developers through the year." citing "F3"        | documents_blocked | the blocked claim is "I mentored 6 junior developers through the year.", the kind is "not_confirmed", and no terms are stored |
        | fails at the model provider                                                                             | documents_failed  | the failure is shown and there is no blocked claim, failure kind or failing terms                                      |
        | is stopped by the cost pause                                                                            | prepared          | there is no blocked claim, failure kind or failing terms and no model request was sent                                 |

    @boundary @ac-11.3
    Scenario: The block fields are cleared in the same update that moves the Application to "generating"
      Given the Reddit Application is blocked on its cover letter with failure kind "unsupported_terms" and stored terms "Zorvex"
      When "Generate again" moves it to "generating"
      Then in that one update the blocked document, blocked claim, failure kind, failing terms and more-terms count become null
      And no reader can see the row in "generating" with any block field set, or in "documents_blocked" without a blocked document

    @boundary @ac-11.3
    Scenario Outline: A refused start changes nothing
      Given the Reddit Application is blocked on its cover letter with failure kind "unsupported_terms" and stored terms "Zorvex"
      And <condition>
      When the Candidate presses "Generate again" on the Reddit Application
      Then the start is refused or returns the current summary as today
      And the Reddit Application is still in state "documents_blocked" with the same blocked claim, failure kind "unsupported_terms" and stored terms "Zorvex"
      And the alert is unchanged

      Examples:
        | condition                                       |
        | its detailed records were deleted               |
        | the Candidate's contact name is missing         |
        | the network request fails                       |

    # The owner's Reddit Application (da953cf4-b624-4ffe-977c-c44693c768f6) is in this state today.
    @happy @ac-11.4
    Scenario: An Application blocked before the fix recovers with no migration, backfill or repair
      Given the Reddit Application was blocked before this release, in state "documents_blocked", blocked document "cover_letter", the stored Reddit paragraph, and no stored failure kind or terms
      And the next generation writes only valid lines
      When the Candidate presses "Generate again" on the Reddit Application and the generation finishes
      Then the request is accepted with state "generating"
      And the Reddit Application reaches "documents_ready"
      And no migration, backfill or manual repair touched the row before the press

    @manual @ac-11.4
    Scenario: Owner acceptance: the owner's own Reddit Application regenerates on the local stack
      Given the owner's local stack runs this release, and Application "da953cf4-b624-4ffe-977c-c44693c768f6" is in "documents_blocked" with blocked document "cover_letter"
      When the owner presses "Generate again" on it
      Then it moves to "generating" without an error
      And it ends in "documents_ready", a new "documents_blocked" with its own kind, or another failure state
      And no agent, migration or deploy step starts that generation

    @boundary @ac-11.5
    Scenario Outline: The blocked-pair constraint is unchanged and still rejects inconsistent rows
      Given the Reddit Application in state "<state>"
      When a write sets the blocked document to <blocked document>
      Then the write is refused by the "application_blocked_pair" check

      Examples:
        | state             | blocked document |
        | documents_blocked | null             |
        | generating        | "cover_letter"   |
        | documents_ready   | "resume"         |

    @boundary @ac-11.5
    Scenario: Every other writer still satisfies the constraint unchanged
      When markBlocked, recordDocuments, markFailed, markPaused, resetInterrupted and the details deletion run in their existing tests
      Then none of them is refused by "application_blocked_pair"
      And no migration in this release drops, relaxes, defers or replaces "application_blocked_pair"

    @sad @ac-11.6
    Scenario Outline: The existing start conditions still apply to a blocked Application
      Given the Reddit Application is blocked on its cover letter
      And <condition>
      When the Candidate presses "Generate again" on the Reddit Application
      Then <outcome>

      Examples:
        | condition                                                       | outcome                                                    |
        | its detailed records were deleted                               | generation is refused as it is today, and nothing changes  |
        | its submission is blocked below the ATS minimum                 | generation starts                                          |
        | its submission is in any other blocking state                   | generation is refused as it is today, and nothing changes  |
        | its sample is awaiting review                                   | generation starts                                          |

    @sad @ac-11.7
    Scenario: A second start while one is running returns the current summary without starting another
      Given the Reddit Application was blocked and "Generate again" has moved it to "generating"
      When the Candidate presses "Generate again" again before the generation finishes
      Then the response is the current summary with state "generating"
      And exactly one generation runs

    @happy @ac-11.8
    Scenario: The "Generate again" control is unchanged and, once used, the page shows the generating state and no alert
      Given the Reddit Application is blocked on its cover letter with failure kind "unsupported_terms" and stored terms "Zorvex"
      When the Candidate opens the Reddit Application detail page
      Then the existing "Generate again" control is below the alert, with its existing label and placement
      When the Candidate presses "Generate again"
      Then the page shows the generating state from C-DOC-14 and the "Generating" badge
      And the page shows no blocked alert
      # Driven by a web test against a response shape taken from the real API change, not only the
      # test double in apps/web/src/shared/testing/documents-api.ts.

# ── Notes for the orchestrator ───────────────────────────────────────────────────────────────────────
# N1 Conflict, PRD vs architecture. PRD 10.10 gives `unsupported_claim` + hardFail `names_target` as an
#    example that stores no kind and shows the fallback. architecture.r2 R2-6 / D2 maps it to
#    `names_target`. The combination is unreachable on 3d36603b. The @ac-10.10 scenario above uses
#    "future_code" to avoid the conflict. One of the two documents must change before QA pins a test.
# N2 OD-4 wins over architecture.r2 D1 step 5, D6 and R2-10 ("not counted"). @ac-1.6 / @ac-10.12 expect a
#    121-character term to be counted (count 1, overflow line alone).
# N3 On 3d36603b, a failing `unsupported_claim` resume summary line is dropped by fallBackToFactWording, so
#    the resume passes. The first draft's @ac-1.1 scenario (resume summary "… on the Zorvex platform.")
#    would not block. [F] checked.
# N4 run-brief.md's "deleting the remote sentence makes the paragraph valid" holds only with a
#    meaning-check verdict. Without one, the paragraph is P11 / not_confirmed. [V] checked; see @ac-1.5.
# N5 Markup in angle brackets ("<b>…</b>", "<script>…</script>") is read as a quotation by
#    unsourcedQuotationIn, so it blocks as P4 with the raw span as the term. That is plain-text safe, but
#    QA should expect P4, not P15, for such fixtures.
# N6 The [V] runs passed each fact's own text as the facts map value. The service passes "text. heading".
#    AC 1.5 and 8.8 require backend tests to re-confirm with real headings.
#
# ── Copy slots referenced (design-spec.r2.md IDs, verbatim) ──────────────────────────────────────────
#   application.blocked.title
#   application.blocked.reason.unsupportedTerms
#   application.blocked.reason.numberOrder
#   application.blocked.reason.noFact
#   application.blocked.reason.contactDetail
#   application.blocked.reason.namesTarget
#   application.blocked.reason.unknownFact
#   application.blocked.reason.notConfirmed
#   application.blocked.reason.fallback
#   application.blocked.terms.label.one
#   application.blocked.terms.label.other
#   application.blocked.numbers.label.one
#   application.blocked.numbers.label.other
#   application.blocked.terms.overflow.one
#   application.blocked.terms.overflow.other
#   application.blocked.claim.label
# Existing, unchanged and quoted by their EPIC-0001 IDs only: C-DOC-7 (badge), C-DOC-13 ("Generate again",
# its existing label), C-DOC-14 (generating status line). No final string is written in this file.
#
# ── Checklist: edits still owed in EPIC-0001 gherkin/tailored-documents.feature ──────────────────────
# Nothing in that file was changed. Current lines are quoted exactly. AC 8.8 owns items 1 to 3.
#
# [ ] 1. Lines 2–3, header comment. Current:
#        "# r2: Career Profile edits create a new draft version; documents use only the approved version and"
#        "#     record which version they used. UI copy C-DOC-1/2/3 from design-spec.r1.md."
#        Append a line: "# C-DOC-3 revised by EPIC-0009 (design-spec.r2.md, application.blocked.* slots)."
#
# [ ] 2. Lines 80–95, @sad @ac-5.3 outline. Current:
#        "  Scenario Outline: A document containing an unsourced claim is blocked"
#        "    Given the generated resume contains the claim \"<claim>\""
#        "    And no Career Profile fact supports \"<claim>\""
#        "    When the validation step checks the resume"
#        "    Then the resume is blocked"
#        "    And the Application does not proceed"
#        "    And the Application shows the alert \"Document blocked\" with the text \"The resume included a claim with no matching Career Profile fact, so this Application didn't go ahead.\""
#        Examples: "10 years of Kubernetes experience", "Increased revenue by 40%",
#        "Senior Frontend Engineer, 2018–2024", "AWS Certified Solutions Architect", "Staff Engineer at Brightwave Ltd".
#        Owed:
#        a) Line 83: replace "And no Career Profile fact supports \"<claim>\"" with
#           "And the claim cites facts \"F1, F2, F3, F4\" and the line passes no meaning check". Per PRD T2 the
#           validator compares only cited facts, so the precondition must say which facts are cited.
#        b) Line 82: the step must say the claim is checked directly (validator level), or the resume line
#           must be a resume line that survives fallBackToFactWording. A failing `unsupported_claim` summary
#           line is dropped and the resume would not block (N3).
#        c) Line 87: replace the retired C-DOC-3 sentence assertion with
#           "And the Application shows the alert <copy:application.blocked.title> with the reason
#           <copy:application.blocked.reason.unsupportedTerms> where {document} is \"resume\"",
#           "And the alert lists exactly the terms <shown terms>", and
#           "And the alert quotes \"<claim>\" under <copy:application.blocked.claim.label>".
#        d) Add the Examples column "shown terms" with the values from this file's @ac-8.8 outline
#           ("Citing every approved fact"): "10", "Kubernetes" | "revenue", "40" | "2018" |
#           "AWS", "Certified", "Solutions", "Architect" | "Staff".
#
# [ ] 3. Lines 120–126, @boundary @ac-5.3. Current:
#        "    And it contains 1 claim \"Led a team of 15 engineers\" with no supporting fact"
#        No copy is asserted there, so nothing is wrong today. Optional: add
#        "And the alert lists exactly the terms \"15\"". [V] citing F1, F2, F3 or F4 → claim_word ["15"].
#        "Led" is not returned, because the word check fails first.
#
# [ ] 4. No change owed: lines 111–116 (@sad @ac-5.1 @ac-1.1 @r2, draft fact never reaches a document) and
#        lines 130–135 (@permission). Neither asserts C-DOC-3 copy.
#
# ── TL;DR ────────────────────────────────────────────────────────────────────────────────────────────
# Features:          1 (11 Rules)
# Total scenarios:   72 (outlines counted once; 70 automated, 2 @manual: @ac-8.11 review, @ac-11.4 owner)
# Path coverage:     happy, sad, validation (copy-truth checks), boundary (cap 20, 120/121, null, unknown
#                    cause), permission (RLS, unauthenticated, logs), duplicate (second start @ac-11.7,
#                    de-duplication @ac-1.3), empty-state (no terms, no claim @ac-6.2), concurrent (single
#                    update @ac-11.3)
# Gaps:              None. Every prd.r2 AC id has at least one scenario. N1 must be resolved before
#                    @ac-10.10 is pinned for unsupported_claim + names_target.
# ─────────────────────────────────────────────────────────────────────────────────────────────────────
