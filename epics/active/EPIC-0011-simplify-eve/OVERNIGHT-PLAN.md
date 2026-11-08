# EPIC-0011 overnight plan

Check-in: about every 45 minutes. Wakeup mechanism: Claude Code scheduled task (CronCreate); work stops when the session ends if the schedule cannot fire. Never sleep or poll.
Models (AGENTS.md tiers): lead=sonnet builds; advisor=opus for Gherkin, Architect, Designer, API contract, QA gate, Security, code review; swarm=haiku for read-only sweeps.

| # | Step | Owner (tier) | Depends on |
|---|------|--------------|-----------|
| 0 | Commit PRD, overnight files; record fast-lane decisions: Copywriter=RUN (many user-visible strings), SEO=SKIP (no public route changes) | orchestrator | - |
| 1 | Gherkin spec, Architect, Designer spec (parallel) | opus | prd.r1.md |
| 2 | Copywriter keyed copy deck (PROPOSAL) | sonnet | Gherkin, design spec |
| 3 | API contract (3 additive changes: offer Outcome, Advanced flag, manual-complete from Draft) | opus | 1 |
| 4 | Controller init; parallel: Backend, Frontend (MSW from contract; Designer preview), Security threat model, QA test authoring, DevOps only if infra changes | sonnet / opus | 3 (+2) |
| 5 | Integrate candidate; merge origin/main; check migration numbers | orchestrator | 4 |
| 6 | QA gate (separate session) + Designer review (UI changed) | opus | 5 |
| 7 | Security candidate review + fresh independent code review (parallel) | opus | 6 |
| 8 | Repair waves (max 3), reuse builder sessions | sonnet | findings |
| 9 | Open PR (no merge), write MORNING-SUMMARY.md | orchestrator | VERIFIED |

Stop conditions: gate still failing after 3 repair waves -> one corrected run (authorized), then stop and report BLOCKER[agent]. Anything not in overnight-decisions.md becomes a morning item; continue with independent work.
Risk: the 5-hour usage limit; resume after reset (authorized).

## Status log
- Step 1-3 done: Gherkin (185 scenarios, .r1 files), architecture, design-spec.r1, copy-deck (PROPOSAL), api-contract v1.28.0 (C1-C4). Models: Architect/contract Opus, rest Sonnet.
- Contracts package schemas committed (816bc500). Fast-lane: Copywriter RAN, SEO SKIPPED (Public routes changed: no), DevOps SKIPPED (migration only, no infra).
- Step 4 started: worktrees epic-0011-be, -fe, -qa (branches epic-0011/be, /fe, /qa) from 816bc500a0b57875d253e99d1451ec1bc6592f3f; Security threat model in the epic folder.
- 06:23 WAT: usage limit reset (3:10). Resumed Backend, Frontend, QA builders.
- Backend DONE (epic-0011/be, 42fdf002): lint, typecheck, unit 5768, int 4772 pass (author checks). QA test authoring DONE (epic-0011/qa, 20f6b635, test-plan.md, tests not yet run). Threat model written (threat-model.md). Frontend still running (epic-0011/fe, 2f9b9ef4).
- Next: when Frontend finishes, integrate be+fe+qa, merge origin/main (check migration 0033), controller init, QA gate + Designer review.
- 07:50-08:30 WAT: Frontend DONE (epic-0011/fe, ddb27e00; check:budget fails on Home chunk drift, needs ruling). Dispatched integration (a508349a) and QA e2e legacy-spec update (a1bcc6a7). Both hit the 5-hour usage limit; resets 11:20am Africa/Lagos. Integration had found migration 0033 free on main and was about to run checks. Next after reset: SendMessage both to continue; then QA gate + Designer review.
- 11:59 WAT: limit reset. Resumed integration (a508349a; qa and origin/main already merged) and QA e2e legacy-spec update (a1bcc6a7). Next: QA gate + Designer review once integration.md lands.
- 13:xx WAT: integration done (75a00198: 6 API int failures were QA fixture defects, fixed; flaky FE test fixed). Fixes re-merged: candidate 06986f8c. Dispatched QA gate (Opus, a09f7623) and Designer review (Sonnet, aa840ecf) in parallel. Controller init still not done (spec/build ran pre-controller). Next: Security candidate review + fresh code review (Opus) after QA passes; check:budget Home chunk drift awaiting ruling.
- 13:xx WAT: repair wave 1 (F1 to F3) merged; candidate df96530c (ADRs 0014, 0015 added). QA gate (a09f7623) still running on 06986f8c. Flash worker tier in use (metrics.md). Leads for repair wave 2, to send with the gate findings: stale tab names in copy (job-posting/model/copy.ts:162 "Skipped by rules tab"; :134 link "Excluded families"; edit-job-preferences/model/copy.ts:80 "Excluded families tab"); open question for the gate/code review: old submission words (Blocked Application, Confirmed Submission, Uncertain Submission, Held for your review) on Application detail, /privacy minimal records and the Home email-failure alert are visible with Advanced off; Gherkin status-words line 216 allows reason/detail/Advanced-only labels, so confirm which reading holds.
- 13:xx WAT: QA gate (a09f7623) hit the 5-hour limit; resets 4:20pm Africa/Lagos. Its fixes are on epic-0011/qa-gate (b09934ff); it was adding an AI-approval fixture for FD:16 and PD:44. Resume it with SendMessage after the reset, on candidate df96530c (merge qa-gate first).
- Owner decisions (side chat), to act on only after the QA gate reports and the limit resets: (1) remove "Skipped by rules" and "Excluded families" references (job-posting/model/copy.ts:134, :162; edit-job-preferences/model/copy.ts:80) after confirming no Gherkin or design-spec slot requires them; if one does, stop and report. (2) Hide Blocked Application, Confirmed Submission, Uncertain Submission, Held for your review with Advanced off; needs Gherkin check and Designer review. (3) Keep the date-and-basis dialog after "I confirm". (4) Send the stale-tab fix (item 1) to the DeepSeek worker as a scoped brief (acceptance: grep for removed strings empty, affected web tests pass, lead re-reads diff); check orchestrator_capabilities first.
- Main moved: PR #79 (a03ecb22) merged optimised agent process; pull/merge main before the next step. Its CI was unfinished at handover and main was red before it (PR #78 run failed api integration, typecheck/lint/test). Fast lane does not apply to this pinned run without owner ruling.
- 17:45 WAT: QA gate on cc8fe5ff = NOT VERIFIED (test-plan.r1.md, branch epic-0011/qa-gate merged into candidate b83c333e). Passes: typecheck, lint, api unit 5768, api int 4870, web unit 3262, build, 114/116 EPIC-0011 e2e. Findings: F-01 NAV:89 Data and privacy missing; F-02 ADV:141 invited user turning Advanced on from /blocked gets generic error (409 not yet available); F-03 three unused strings; F-04 check:budget Home chunk 7,514 B vs allowance (feature-caused); Q-03/TD-RW1 111 old feeds e2e journeys broken by wave-1 one-step confirm; B-01 invited users missing job_criteria/candidate_setting/candidate_contact rows (GET /v1/applications/{id} 500; predates EPIC-0011); 5 scenarios without tests (NAV:129, BRD:273, ST:65, ST:202, ONB:144), UPG:60 unreachable.
- Repair wave 2 (of max 3) dispatched: Frontend (F-01, F-02 safe default, F-04 lazy-load, owner decision 2 submission words hidden with Advanced off), QA author (rewrite 111 journeys, superseded-scenarios.md, gap tests, flaky B1-P02), Flash worker (stale-tab copy, owner decision 1, on candidate branch). Decision 1 spec check: "skipped by rules" appears in Gherkin only as a backend-state input row, no UI string required. Decision 3: keep dialog. After wave 2: Designer review of the changed screens (needed for decision 2), fresh QA gate (delta), then Security + code review in parallel.
- Morning items: B-01 (invited-user rows) is a pre-existing backend bug to triage; Q-03 superseded old feeds scenarios need owner/Gherkin confirmation; F-02 wording for invited users on automation pages needs owner ruling; PR #78/main CI status unchecked.
