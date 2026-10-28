# EPIC-0002 r6 addendum: Job criteria fold into Job Preferences

Revision round 6. This note amends `prd.r4.md` and `r5-addendum.md`. It does not replace them. Where this note disagrees with either, this note wins. It also supersedes the EPIC-0004 ACs it names, for EPIC-0002 slice B onward.

Inputs: owner decision D20 (`owner-decision-d20.md`, 2026-10-23); r5 Open question 11; `architecture.r4.md` ("Job Postings per Candidate", B rows, D15 to D17); `gherkin/job-preferences.feature` and `gherkin/eligibility-under-job-preferences.feature`; EPIC-0004 `prd.r4.md`; `main` at `86637ae`; branch `epic-0002/slice-a0-a1` for `job_preferences`.

Facts checked in code:

- Built on `main`: `job_criteria` singleton (`0012`), `JobCriteriaService.save` and `JobCriteriaRepository.saveAndRedecide` (one transaction: bump `version`, re-decide every `ranked` or `skipped` posting with Match evidence through `decideJobCriteria`, stamp `match_evidence.threshold`, `criteria_version` and `criteria_technologies`). `decideJobCriteria` (`discovery/rules/job-criteria.ts`) checks the minimum core Match first and `technology_mismatch` second. SEC-014: `dropQueuedUnlessRanked` takes `job_criteria` `FOR SHARE` and drops a queued Application whose posting is not `ranked`, logging `queued_posting_dropped`. Stack posts read `job_criteria.frameworks` and `technologies` (`stack-posts.repository.ts:104`, `stack-posts-summary.ts:47`).
- Built on the A1 branch only, not on `main`: `job_preferences` (current values as jsonb plus `version`) and `job_preferences_version` history, owner version 1 from `0017-owner-preferences.ts`, with `titleKeyword: null` and no criteria fields. Its comment already says slice B folds `job_criteria` in.
- Planned, not built anywhere: `GET/PUT /me/preferences`, `baseVersion`, `keywordRule`, `keyword_mismatch`, `excluded_role_family`, the `excluded_family` tab, `candidate_posting.preferences_version`, `queued_posting_preferences_changed`.

### Decisions (r6)

D20 (owner, binding): Job criteria fold into Job Preferences. One record, one version, one save, shown in wizard step 3.

### Decisions (owner, 2026-10-23)

Binding. Source: `.runs/epic-0002-night-1023/overnight-decisions.md`, 21:00Z question round.

- **D21** A change to an Eligibility field does not re-decide stored postings at the save, in slice B1 or B2. r4 AC 4.23 stands. Answers Owner question 1.
- **D22** Slice B splits into B1 (rules read Job Preferences; keyword and family skip at save; L) and B2 (Job criteria fold; M), as `architecture.r6.md` proposed.
- **D23** The fold migration refuses with preflight error `fold_preflight_unfinished_wizard` when a Candidate with no Job Preferences has non-default criteria. No carry-over logic.
- **D24** From slice C, the API returns `verificationBasis: null` to every Candidate except the Operator.
- **D25** Copy fits its limits. The after-save line is at most 25 words and may split into two lines.

PM decisions. The owner can overturn any of them.

**R6-1 Both rules stay: the saved title keyword and the technology lists.** They read different evidence and fail in different ways. The keyword tests the stored folded title, costs nothing, and runs before any paid step. The technology rule tests technologies the model extracted and verified by quote, so it catches "React" in the body of a posting titled "Software Engineer", which a title keyword never sees. Dropping the keyword overturns D15, an owner decision. Dropping the lists changes the owner's live verdicts if they saved lists after EPIC-0004 merged, and A0 now pins those verdicts under the second criteria set (r5). Overlap is acceptable: a Candidate with keyword "react" and "React" in Technologies gets two rules that both have to pass, which is what they asked for. The form says what each one tests (Copywriter).

**R6-2 One evaluation order, and `technology_mismatch` goes on "Skipped by rules".** For each Candidate and posting, first skip wins and decides the one stored reason:

1. Shared pre-filter skip (copied, never re-run).
2. Excluded role family (`excluded_role_family`).
3. Saved title keyword (`keyword_mismatch`).
4. Eligibility rules (status `excluded`).
5. Uncovered mandatory prerequisite.
6. No core responsibilities.
7. Below the Candidate's minimum core Match (`weak_core_match`).
8. Technology rule, when either list is non-empty and the posting has technology data (`technology_mismatch`).
9. Otherwise ranked.

This is r4's order with EPIC-0004 AC 5.1 steps 2 to 6 placed where "Match" stood, unchanged inside. A posting below the Match line that also misses the technologies stays `weak_core_match`, as built, so the owner's stored reasons do not move. `technology_mismatch` and `weak_core_match` show on Skipped by rules and on All, like every rule skip, by D17's own test: Excluded families holds only the rows All leaves out.

I considered moving the technology rule before Match, since technologies are a shared posting fact and the move would save Match calls. It reorders reasons for the owner and breaks A0, so it goes to the backlog.

**R6-3 One re-decision rule for a save: decide now what stored data can decide; send to waiting only what needs a new evaluation.** Inside the save's transaction, for every posting of that Candidate except those waiting to be checked, those with a pre-filter skip, and those with a failed evaluation:

- If the posting now fails step 2 or 3 (newly excluded family, or a title without the new keyword), it is skipped at once with that reason, from the stored `role_family` and `title_folded`. No AI call.
- If it was skipped at step 2 or 3 and now passes both, it returns to "waiting to be checked" and is evaluated at the next release, as r4 says. Steps 4 to 8 never ran for it under these preferences, and step 7 may need a paid Match call.
- If it passes steps 2 and 3 and has stored Match evidence, steps 7 and 8 are re-decided at once from that evidence under the new minimum and lists, exactly as EPIC-0004 AC 5.3, 5.4 and 5.11 do today.
- Everything else keeps its status.

So a Candidate who changes the keyword and the technologies in one sitting sees one result on the next page load: every posting that stored data can settle is settled, and only postings that need a fresh Match say "waiting to be checked". The save makes no AI call, no fetch and no spend entry. The only change from r4 is that a newly excluded family or a new keyword skips ranked postings at the save, not at the next queued re-check. The owner has no keyword and excludes nothing, so their result equals today's.

Eligibility fields (pay floor, industries, countries, hours, seniority, employment type) keep r4 AC 4.23: they apply to the next evaluation and to the queued re-check, and a save does not re-run them over stored postings (D21).

**R6-4 A save drops queued Applications that no longer pass, through the existing pre-submission check, kept atomic under SEC-014.** Before each automatic attempt, under a share lock on the Candidate's `job_preferences` row (replacing today's `job_criteria` share lock), a queued Application is dropped when its posting is not `ranked` for that Candidate, or when r4's Eligibility re-check against the current version finds a violated rule. A save takes the same row for update, so a claim never runs on a decision a concurrent save is about to change. A drop caused by the Candidate's preferences logs `queued_posting_preferences_changed`; a posting that closed keeps `queued_posting_dropped`. That renames the event for criteria-caused drops, which the EPIC-0004 build logs as `queued_posting_dropped`; no A0 snapshot records event names (Architect to confirm against the readers). Submitted, Uncertain, Blocked and Manual Applications and samples already shown for review are untouched (EPIC-0004 AC 5.8 stands).

**R6-5 Migration, retirement and invitee defaults.**

- Slice B2's migration copies each Candidate's `job_criteria` row into their Job Preferences: minimum core Match percent, Frameworks and Technologies, byte-equal, list order kept. It writes them as a new version N+1 (the owner's is 2) with a history row, so version 1 stays as A1 wrote it. Every other value in N+1 equals version N.
- The criteria stamp becomes the preferences version. A `match_evidence` row whose `criteria_version` equals that Candidate's current `job_criteria.version` is stamped N+1. Any other row (only rows that were not ranked or skipped when the last criteria save ran, so never re-decided) is stamped 0, meaning "decided before the fold". `threshold` and `criteria_technologies` are copied untouched. The old criteria version is kept in the N+1 history row for audit.
- The migration changes no posting status or reason, makes no AI call, and drops no queued Application: version N+1 has the same Eligibility values as N, so the re-check passes whatever passed before.
- `GET` and `PUT /v1/candidate-settings/job-criteria` are removed in B2. They leave the 404 registry (r5 added them), and a request gets 404 like any unknown route. Their validation and the 10-saves-a-minute limit per session (SEC-006) move to `PUT /me/preferences`, because every save can now re-decide postings.
- The Settings "Job criteria" section is removed. Its three fields move into the Job Preferences form, in Settings and wizard step 3, as a group titled "Job criteria". One Save button saves the whole record. EPIC-0004 AC 1.1's "saving Job criteria does not save or reset any other section" and AC 1.4's "last save wins" are superseded by r4's one record with `baseVersion` and 409 `preferences_stale`.
- The `job_criteria` table is dropped in the same migration, after the copy, along with `evaluation_setting.match_threshold` (r5). Stack posts read the lists from Job Preferences.
- Invitees: wizard step 3 starts the group at 70% with empty Frameworks and Technologies (R5-1). A Candidate who has not finished step 3 has no Job Preferences and is not evaluated, as r4 says, so r5 K9's accept-invite `job_criteria` row is no longer needed once B2 has merged. If C merges before B2, K9 stands and the migration copies the invitee rows of Candidates with Job Preferences like the owner's. A Candidate with a `job_criteria` row at the defaults (70, empty lists) and no Job Preferences needs nothing: step 3 starts at the same values. If any Candidate with no Job Preferences has non-default criteria, the migration refuses before changing anything, with `fold_preflight_unfinished_wizard` (D23). The operator resolves it before B2 deploys. No carry-over. Stack posts for a Candidate with no Job Preferences show the R5-1 empty state (no search links).

### Supersessions (r6)

- PRD r4 AC 5 "The 70% threshold stays one backend setting shared by all Candidates" and Assumptions "The 70% Match threshold stays one backend setting": superseded (EPIC-0004 already said so; r6 makes it a Job Preferences field).
- PRD r4 AC 5 evaluation order (D15 line): replaced by R6-2.
- PRD r4 AC 4 (D15) "Changing or clearing the saved keyword returns every keyword-mismatch posting to waiting": narrowed by R6-3. Returning postings still wait; newly mismatched postings skip at the save.
- PRD r4 AC 4 "Saved role families filter by exclusion only": un-excluding still returns postings to waiting; excluding now skips at the save (R6-3).
- EPIC-0004 AC 1.1, 1.2, 1.4 (section and save), AC 6.2 (three tabs; replaced by D17's four), AC 6.3 link target (now the Job criteria group in Job Preferences), AC 7.x (Settings placement). AC 2.x, 3.x, 4.x, 5.1 steps 2 to 6, 5.3 to 5.11 and 6.4 carry over as written, per Candidate.

### Acceptance criteria (r6, slices B1, B2 and C)

Each AC names its slice (D22).

- [ ] R6-AC1 [B2] Each Candidate who has finished wizard step 3 has exactly one Job Preferences record, and it holds the minimum core Match percent, Frameworks and Technologies. No other table holds them. `job_criteria` does not exist after B's migration.
- [ ] R6-AC2 [B2] The migration copies every `job_criteria` row's percent and both lists byte-equal, in order, into a new Job Preferences version N+1 with a history row. Version N is unchanged. For the owner, N+1 is version 2 and differs from version 1 only in the three fields. When any Candidate with no Job Preferences has criteria other than 70 with empty lists, the migration fails with `fold_preflight_unfinished_wizard` and changes no schema or row (D23). Default rows pass and gain no Job Preferences.
- [ ] R6-AC3 [B2] After the migration, every Candidate's `candidate_posting` status and reason, every `match_evidence` verdict, threshold and `criteria_technologies`, and every queued Application are equal to before. Seeds: percent 85 with non-empty lists and criteria version 3; evidence stamped 3 and 0; postings with `technologies` `null`, `[]` and a list; one queued Application.
- [ ] R6-AC4 [B1, B2] Evidence stamped with the Candidate's current criteria version is stamped N+1; any other stamp becomes 0. An evaluation that records a verdict under a version older than current is re-decided under EPIC-0004 AC 5.10, reading the one preferences version. B1 widens the re-decision to the keyword and family steps its save introduces; B2 switches it to the single folded version and adds the stamp mapping (architecture.r6 "Evaluator").
- [ ] R6-AC5 [B2] `GET` and `PUT /v1/candidate-settings/job-criteria` return 404 and are absent from the route registry. `GET /me/preferences` returns `minCoreMatchPercent`, `frameworks` and `technologies`; `PUT /me/preferences` enforces EPIC-0004 AC 2.2, 2.3, 2.7, 3.1, 3.2, 3.3 and 3.7 for them, with the same field-level errors, and refuses the whole save on any error.
- [ ] R6-AC6 [B1, B2] `PUT /me/preferences` allows 10 saves a minute per session. The 11th returns 429 and changes nothing. One Candidate's limit never limits another.
- [ ] R6-AC7 [B2] Settings has no "Job criteria" section. The Job Preferences form in Settings and in wizard step 3 has a "Job criteria" group with the three fields, and one Save for the whole record. A save with a stale `baseVersion` returns 409 `preferences_stale`, keeps the edits on screen, and re-decides nothing.
- [ ] R6-AC8 [B1, B2] Evaluation follows R6-2. Tests: a posting both excluded-family and keyword-mismatched stores `excluded_role_family`; keyword-mismatched and Eligibility-violated stores `keyword_mismatch`; below the Match line and technology-mismatched stores `weak_core_match`; lists non-empty and `technologies` null is ranked with "Technologies not checked"; lists empty skips no posting for technology.
- [ ] R6-AC9 [B2] `technology_mismatch` and `weak_core_match` postings appear on Skipped by rules and All, never on Excluded families. Each tab's `totalCount` counts them under D17.
- [ ] R6-AC10 [B1, B2] A save re-decides per R6-3 in one transaction, with zero model calls, fetches and spend entries. Tests: setting a keyword skips a ranked posting whose title lacks it as `keyword_mismatch` at once; excluding a family skips its ranked postings as `excluded_role_family` at once; clearing the keyword or un-excluding returns those postings to "waiting to be checked"; raising the percent skips a ranked 7-of-10 posting as `weak_core_match` at once; changing keyword and Technologies in one save gives the result of applying both; a pay-floor change in the same save leaves stored Eligibility verdicts as they were (r4 AC 4.23).
- [ ] R6-AC11 [B1, B2] A save and its re-decision succeed or fail together. On failure, the record, its version and every posting are unchanged.
- [ ] R6-AC12 [B1, B2] A save by Candidate B re-decides only B's postings. A's record, version, posting statuses and queued Applications are byte-equal afterwards.
- [ ] R6-AC13 [B1, B2] A queued automatic Application whose posting is no longer ranked after a save, or that violates an Eligibility rule under the current version, is dropped before its next claim with event `queued_posting_preferences_changed`. A claim that starts while a save holds the record waits for it (SEC-014 tests ported to the `job_preferences` lock). A closed posting still logs `queued_posting_dropped`. B1 ships the `job_preferences` share lock, the split event and the drops caused by keyword, family and Eligibility changes; B2 adds the drops caused by Job criteria changes (Match percent, Frameworks, Technologies) once they live in Job Preferences.
- [ ] R6-AC14 [B2, C] An invitee's wizard step 3 starts the Job criteria group at 70 with empty lists. Saving step 3 unchanged stores those values.
- [ ] R6-AC15 [B2] The owner, with migrated values, gets A0 items 2 to 4 and r5's job criteria fixtures (70% empty lists, and 80% with `["React"]` and `["TypeScript"]`) byte-equal, and r5 A0 item 9 (Stack posts snapshot) byte-equal with the lists read from Job Preferences.
- [ ] R6-AC16 [B2] The Ranked empty state of EPIC-0004 AC 6.3 links to the Job criteria group of Job Preferences in Settings.
- [ ] R6-AC17 [G] The data export holds the three fields inside each preferences version (slice G, r4 AC 6).
- [ ] R6-AC18 [C] `GET /v1/stack-posts/alert-feeds` returns `verification.verificationBasis` as the stored text to the Operator and `null` to every other Candidate. `verifiedOn` and `updatedAt` are unchanged for both (D24).

### Future backlog (r6)

- **Technology rule before Match**: run step 8 before step 5, since technologies are a shared fact and a mismatch would then cost no Match call.
  - Why deferred: it changes stored reasons for postings that miss both rules, so the owner's A0 verdicts would move.
  - Why worth it: fewer paid Match calls for Candidates with narrow stacks.
  - Prerequisite: B shipped, a spend comparison, and an owner decision to re-baseline A0.
- **Eligibility re-decided at save**: run step 4 over stored facts when Eligibility fields change. Deferred by D21.

### Assumptions (r6)

- B1 and B2 merge before C, per the slice order. R6-5 covers the other order.
- A0 snapshots record no preferences version and no submission event names. Architect confirms (the version moves to 2 and one event name changes for criteria drops).
- Postings per Candidate stay within EPIC-0004's 5-second save budget after keyword and family join the re-decision. All three read stored columns.

### Cost reporting (r6)

Mode `reporting_only`. Estimate unavailable: the PM has no pricing or model assumptions for the slice B1 and B2 change. Actual cost unavailable for this pass.

### Owner questions (answered)

1. Answered by D21: no. Should a change to an Eligibility field (pay floor, industries, countries, hours, seniority, employment type) also re-decide stored postings at the save, like the Job criteria fields? **Recommendation: no, not in B.** r4 AC 4.23 promises submitted Applications keep the verdicts they were evaluated with, and Eligibility results are per posting today, so re-running them at save needs a per-Application verdict snapshot first. The queued re-check already stops a submission that a new value forbids. Non-blocking: B builds R6-3 as written either way.
2. Answered by D22: split B into B1 and B2 (raised in `architecture.r6.md`).
3. Answered by D23: refuse the fold by preflight; no carry-over (raised in `architecture.r6.md`).
4. Answered by D24: `verificationBasis` is null for non-Operators from slice C (raised in `architecture.r6.md`).

### Blockers

- RESOLVED: BLOCKER[product-manager] r5 Open question 11, by D20 and R6-1 to R6-5.
- BLOCKER[architect]: B migration (copy, version N+1, stamp mapping, drop `job_criteria` and `evaluation_setting.match_threshold`); R6-3 re-decision inside the preferences save; SEC-014 lock moved to `job_preferences`; route removal and registry; Stack posts readers; contract change for `/me/preferences`; update the B row and r5 K9; confirm the A0 assumptions above.
- BLOCKER[gherkin-spec-writer]: rewrite `eligibility-under-job-preferences.feature` "The 70% threshold is one shared backend setting" and "A Candidate has no setting to change the Match threshold"; add R6-AC1 to R6-AC18 scenarios tagged `@r6` and `@slice-B1`, `@slice-B2` or `@slice-C` (D22); update keyword and family scenarios for skip-at-save (R6-3).
- BLOCKER[designer]: Job criteria group inside the Job Preferences form (wizard step 3 and Settings) at 375 and 1280 px; removal of the Settings Job criteria section; R6-AC16 link target.
- BLOCKER[copywriter]: group title and help that tells the keyword (title only) apart from Technologies (posting text); the save description, since one save now re-checks found postings for keyword, families and Job criteria; carry `C-JC-*` strings into the form.

### TL;DR for downstream agents

D20 folds Job criteria into Job Preferences. D22 splits B into B1 (rules read preferences, keyword and family skip at save) and B2 (the fold): one record, one version, one `PUT /me/preferences`, and a "Job criteria" group in wizard step 3 and Settings. The keyword and the technology lists both stay (R6-1). Evaluation order is pre-filter, excluded family, keyword, Eligibility, mandatory prerequisite, no core responsibilities, minimum core Match, technologies, ranked; `technology_mismatch` shows on Skipped by rules and All (R6-2). A save decides at once whatever stored data can decide (new keyword or excluded family skips now, Match line and lists re-decide from evidence) and sends to waiting only postings that need a new Match; Eligibility fields still apply from the next evaluation (R6-3). Queued Applications that no longer pass are dropped at claim time under a share lock on the Candidate's preferences row, logging `queued_posting_preferences_changed` (R6-4; lock and event in B1, Job criteria drops in B2, R6-AC13). The B2 migration copies each `job_criteria` row byte-equal into version N+1, maps the criteria stamp, drops the table and the old endpoint, and refuses with `fold_preflight_unfinished_wizard` if a Candidate without Job Preferences has non-default criteria (D23). Invitees start at 70% with empty lists (R6-5). Eligibility changes never re-decide at save (D21). From C, only the Operator gets `verificationBasis` (D24, R6-AC18). Architect: migration, lock, re-decision, contract. Gherkin: replace the two "shared 70%" scenarios and cover R6-AC1 to 18. Designer: the group in the form and the removed section. Copywriter: help text that separates "title contains" from "posting mentions".
