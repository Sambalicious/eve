# EPIC-0007 owner decisions (2026-10-24 16:19 UTC)

The Candidate answered the PRD open questions. Every answer matches the PRD's recommended answer, so `prd.md` stands as approved with these decisions binding.

| ID | Question | Decision |
|---|---|---|
| D1 | PRD approval | Approved. Proceed to Gherkin, Architect and Designer. |
| D2 | Is reading Google Alerts feeds permitted? (OQ1) | Build Phase 3 and test it with fixtures. Ingestion stays off until the Operator records the permitted-use verification. |
| D3 | Phase 1 depends on EPIC-0006 (OQ5) | Ship Phase 2 (Check this job) first. Start Phase 1 after EPIC-0006 merges. Phase 3 is last. |
| D4 | Hiring query length (OQ4) | The Architect measures. If a hiring query is over about 32 words, hiring links use groups of 4 technologies. Practitioner links keep groups of 8. |
| D5 | Hiring Alert feed limit (OQ2) | Each Candidate has their own limit of 10 Hiring Alert feeds, separate from the 10 practitioner Alert feeds. |
| D6 | Role family in the daily summary (OQ3) | The first target Role family in display order. Showing every family stays in the backlog. |
| D7 | linkedin.com URL in Check this job (OQ6) | Warn and allow. The server result is the same as the existing paste form. |

| D8 | Hiring post row height at 375px (design-spec) | Accept up to 7 lines so the per-row Check this job button stays visible. (2026-10-24 17:00 UTC) |
| D9 | Filled button in the Hiring view (design-spec) | Only Check this job is filled; Add hiring feed is outline. Stack posts keeps its filled Add feed. (2026-10-24 17:00 UTC) |

| D10 | Hiding rules for pasted links (QA-P1-R-01; EPIC-0006 proposal P2) | Keep EPIC-0006's default. A link pasted through Check this job follows the undated and off-target rules. A hidden result shows the EPIC-0006 B7 line "Saved, but hidden: {reason}" instead of "Job Posting saved.". No product change. (2026-10-25 ~08:50 UTC) |
| D11 | Same link pasted by two Candidates (QA-P1-R-02, CTJ:183) | Follows EPIC-0002 D13: the Operator's posting is evaluated, and an invitee's stays waiting until EPIC-0002 slice D. Each Candidate gets their own row, and nothing leaks between them. (2026-10-25 ~08:50 UTC) |

| D12 | Owner statement (2026-10-25 11:23 UTC) | "Individual users can paste links they want to apply for. This app is not an application marketplace. Links are only relevant to the individual posting and show in their dashboard. There is no operator to validate anything." Every pasted link and every Hiring post belongs to one Candidate and shows only on their dashboard. Nobody approves or validates another user's links. |
| D13 | Invitee pasted links before EPIC-0002 slice D (CTJ:269, QA finding CTJ-24) | Keep EPIC-0002 D13: an invitee's pasted link is saved to their own dashboard and is not checked by AI until per-user spend limits exist (slice D). The paste result must show "Waiting to be checked" right away, not "Checking". Backend stores and returns an invitee's new pasted row as `waiting_to_be_checked`. |
| D14 | Phase 3 permitted-use record (supersedes D2's single shared Operator record, PRD Decision 9 and architecture.r1 "one shared verification record") | Each user records their own permitted-use check before adding their own Hiring Alert feeds. Phase 3 needs an architecture, contract, design and Gherkin revision before it is built. |

| D15 | OQ-R2-1: EPIC-0005 Stack posts Alert feeds still use one shared record that only the Operator writes (provisional) | Recommended default, applied because the owner dismissed the question (2026-10-25). Logged as a separate follow-up epic. EPIC-0005 stays as built, and EPIC-0007 does not depend on it. The owner can overturn this. |
| D16 | OQ-R2-2: copy the Operator's existing record into their Hiring feeds record (provisional) | Recommended default, applied because the owner dismissed the question. No copy: everyone, the Operator included, records their own check once (D14). The owner can overturn this. |

D15 and D16 confirmed by the owner 2026-10-27 22:11Z (no longer provisional). The D15 follow-up is EPIC-0008 (`epics/active/EPIC-0008-stack-feeds-per-user/`).

Ship order: Phase 2, then Phase 1, then Phase 3.

## Open blocker after step 3

- BLOCKER[architect] (from design-spec.md, Phase 3 front end only): the architecture covers `in_other_list` and the shared verification read, but must also add (a) the verification state and date to the hiring feed list response, (b) an `isOperator` session field (or equivalent) so only the Operator sees the record-verification link, and (c) a total count on the Hiring posts list response. Resolve in `architecture.r1.md` before the Phase 3 API contract. Copywriter, Phase 2 and Phase 1 proceed.

## D17: the LinkedIn hiring link is loosened for recall (2026-12-02)

The owner reported that the LinkedIn link on Find jobs returned "No results found" for the role-family groups. Free LinkedIn silently caps boolean operators and answers an over-long string with "No results found" rather than an error, and the link carried four `AND`ed clause groups (about thirteen operators), including a hint clause that required a post to say "remote", "relocation" or "visa sponsorship".

Decision, applied to role-family groups only:

- `keywords` keeps the hiring clause and the role clause at two phrases each, keeps the technology clause whole, and drops the hint clause: about seven operators.
- The two hiring phrases are "we're hiring" and "now hiring". "we're hiring" and "we are hiring" differ by one apostrophe and match the same posts.
- Google `q` and the Google Alerts query string keep every clause, because Google has no such cap and the alert query is the Candidate's to edit.
- The broad hiring search keeps all four hiring phrases (its row lists them) and still has no role or hint clause.
- `linkedinExpression` stays equal to the decoded `keywords`, so the invariant survives.

`features/active/FEAT-0007-hiring-posts/gherkin/hiring-search-links.feature`, `api-contract.md` and `prd.md` AC 3.2/3.4 are updated with the same rule. This is the one decision the LinkedIn link quality depends on; no other clause set was measured against a signed-in LinkedIn session.

## D18: with technologies saved, the LinkedIn link drops the role clause too (2026-12-02)

The owner asked again for the LinkedIn hiring link to return posts: matching the role title as well as the hiring phrase and the technology still asked a post to say all three, and short role phrases such as "frontend engineer" are the part a hiring post most often omits ("we're hiring React engineers").

Decision, applied to role-family groups only:

- `keywords` keeps the hiring clause at two phrases and the technology clause whole, and drops the role clause whenever the row has at least one framework or technology: three clauses, five to seven operators.
- With no technologies saved the row keeps its two-phrase role clause instead, because there is nothing else to narrow the search.
- Google `q`, the Google Alerts query string, and the broad hiring search are unchanged: they keep every clause.
- The reason is not only the operator cap. A post that names one of the Candidate's technologies is the kind of role the Candidate wants whatever its title says, so the technology is the better signal on LinkedIn's shallow keyword matching.

`gherkin/hiring-search-links.feature`, `api-contract.md`, `prd.md` AC 3.2/3.4 and `copy-deck.r3.md` C-HP-LINKEDIN-CAP are updated with the same rule. Still not measured against a signed-in LinkedIn session: free LinkedIn silently returns "No results found" instead of an error, so a manual check with the Candidate signed in is the only proof.

## D19: Google links ignore the Candidate's excluded relocation countries (2026-12-02)

The owner asked whether the hiring links could ignore some countries. LinkedIn's post search has no location filter: its ten filters are sort, date posted, content type, from member, from company, posted by, mentioning member/company, author industry and author company. A free account's boolean cap also leaves no room for a negation group, so the LinkedIn link cannot carry one.

Decision, Google and Google Alerts only:

- The Google `q` and the Alerts query end with one negation group built from the Candidate's `excludedRelocationCountries`, by display name in stored order: `-("Oman" OR "Turkey")`. The group is left out when no country is excluded.
- The LinkedIn link never carries it, and its expression stays byte-identical to D18's.
- `googleExpression` stays the positive clauses; the negation group is appended to `alertsQuery` and the `q` value after it, so the AC 3.6 equality (decoded `q` = `alertsQuery`) still holds.
- This is a text match, not a location filter: it hides a post that names the country even when the job is elsewhere, and misses a post that gives only a city not in the catalog. The exact rule stays where location is verifiable: `excludedRelocationCountries` still makes a relocation posting to that country a violation when Eve checks a job.
- The names come from the api's `PLACES` catalog, read through `GET /v1/stack-posts/hiring-search-inputs`'s new `excludedCountryTerms` field (contract v1.33.0).

`prd.md` AC 3.2/3.5, `api-contract.md` and `gherkin/hiring-search-links.feature` carry the same rule.

## D20: searched countries target the hiring links (2026-12-02)

The owner asked for Saudi Arabia, UAE and Qatar to be in "my list" so the search includes them. The links had no country filter at all: they searched worldwide. Adding a positive group is the only way a search URL can target a place.

Decision:

- Job Preferences gains `targetCountries`, a country list stored in saved order. Empty means no country filter, exactly today's behaviour. It is optional on the `PUT` wire and reads as `[]` when absent, so older rows and clients keep working.
- When set, the Google `q` and the Alerts query gain one positive group after the hint clause: the countries' display names and their main city aliases, plus `remote` when the Candidate accepts remote work (`("Saudi Arabia" OR "riyadh" OR "jeddah" OR ... OR "remote")`). City names matter because Gulf posts usually name the city.
- LinkedIn never carries the searched country group. It stays the D17/D18 link: two hiring phrases and the technology clause (`("we're hiring" OR "now hiring") AND (techs)`), five operators, six quoted terms, with the two-phrase role clause when no technologies are saved. Google and the Alerts query carry the countries, their cities and `"remote"`. Revised 2026-12-04: the link had dropped the hiring phrases, so the search found posts that merely named the stack. Revised 2026-12-09: putting the countries back with a hiring phrase returned "No results found" at eight terms and seven operators, and again at eight terms and seven operators with one phrase and no `"remote"`, so any country clause on LinkedIn is out.
- The D19 exclusion group still ends the Google query; a country cannot be both searched and excluded in one request (the UI does not prevent it, and the search wins on Google, the exclusion wins on Google too, so a post naming it is dropped).
- The daily summary reads the same inputs through `GET /v1/stack-posts/hiring-search-inputs`'s new `targetCountries` groups (contract v1.34.0).
- The field is documented for the Job Preferences form in `copy-deck.r6.md` and `owner-decision-d22.md` (EPIC-0002).

`prd.md` AC 3.2/3.5, `api-contract.md` and `gherkin/hiring-search-links.feature` carry the same rule.
