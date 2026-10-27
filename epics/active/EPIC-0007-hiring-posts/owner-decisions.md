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
