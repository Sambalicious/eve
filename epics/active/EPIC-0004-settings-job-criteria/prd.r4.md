# EPIC-0004 Job criteria in Settings: PRD (r4)

### Problem statement

Eve decides which Job Postings reach the Candidate's Ranked tab using a strong core Match line that only the backend can change (`evaluation_setting.match_threshold`, default 70%). Eve also knows nothing about the frameworks and technologies a posting asks for. As a result, the Ranked tab holds roles built on stacks the Candidate does not want, and the only way to make Eve stricter or looser is a database edit. The Candidate wants to state their criteria once, in Settings: a minimum core-responsibility Match % and the frameworks and technologies they work with. The Postings page then shows only roles that meet those criteria, with no Job criteria controls of its own. This matters now because Eve creates Applications and Activation Gate samples only from ranked postings (`documents.service.ts`, `sample.repository.ts`). Each ranked posting the Candidate would never take wastes their review time and AI spend.

### Goals

- The Candidate sets a minimum core Match % and lists of frameworks and technologies in a new **Job criteria** section of Settings, and saves them like the other sections.
- After a save, the Ranked tab holds only postings that meet both criteria. Every other posting that failed only because of the criteria is in the Skipped tab with a reason line that names the cause.
- A save re-decides stored postings from their stored evidence in under 5 seconds, with no new AI calls.
- Technologies are extracted in the existing single model call per posting, verified by quote. AI cost per posting stays within +15% of today's average.
- No Candidate-visible change until the Candidate edits Job criteria: the migrated value is 70% with empty lists, so every current verdict stays the same.

### Non-goals

- Job criteria controls (minimum core Match, frameworks, technologies) on the Postings page. The Postings page keeps its Ranked, Skipped and All tabs. Slice 8's role-family and title-keyword list navigation (already on `main`) stays and is not part of Job criteria (AC 6.1).
- Excluding postings by technology (a "never show me PHP" list), or weighting and ranking by technology. Role Preference ranking is unchanged.
- Per-Candidate criteria for several Candidates. The current system has one Candidate and singleton settings rows. EPIC-0002 owns multi-Candidate Job Preferences.
- Re-extracting postings evaluated before this epic. See AC 4.5 and Open question 1.

### Future backlog

- **Exclusion list ("must not mention")** — Skip postings that mention a technology the Candidate refuses to work with.
  - *Why it was deferred*: Mandatory prerequisites already skip roles the Candidate cannot do. Exclusion is a second rule with its own edge cases, for example a stack named only as "migrating away from".
  - *Why it's worth picking up*: It is the next most common request after inclusion. It removes legacy-stack roles that still match on core responsibilities.
  - *Rough prerequisite*: This epic's technology extraction and its observed precision.
- **Technology backfill for older postings** — A one-time, cost-capped re-extraction of open postings that have no technology data.
  - *Why it was deferred*: It costs one AI call per posting and needs a cost estimate against the USD 50 monthly ceiling.
  - *Why it's worth picking up*: Older postings currently skip the technology rule (AC 4.5).
  - *Rough prerequisite*: Slice 7 cost ceiling, and a count of open postings with no technology data.
- **Criteria preview** — Before saving, show "This would rank N and skip M of your current postings".
  - *Why it was deferred*: It adds a dry-run endpoint and UI state that v1 does not need.
  - *Why it's worth picking up*: The Candidate can tune the threshold without trial and error.
  - *Rough prerequisite*: The deterministic re-decide from AC 5.
- **Suggested technologies** — Offer chips for technologies that appear in the approved Career Profile and recent postings.
  - *Why it was deferred*: Free-text entry with alias matching is enough for one Candidate.
  - *Why it's worth picking up*: It removes typos and helps invitees under EPIC-0002.
  - *Rough prerequisite*: Stored technology lists across postings and Career Profile skills.
- **Match % on posting rows** — Show "Core Match 8 of 10 (80%)" on every Ranked and Skipped row.
  - *Why it was deferred*: It is a display change, and the detail page already shows Match evidence.
  - *Why it's worth picking up*: It shows the Candidate how close a skipped posting came to the line.
  - *Rough prerequisite*: None beyond this epic.
- **Job criteria as part of Job Preferences** — Move these fields into EPIC-0002's per-Candidate, versioned Job Preferences at `/settings#preferences`.
  - *Why it was deferred*: EPIC-0002 is planned, not built.
  - *Why it's worth picking up*: Each invitee needs their own threshold and stack.
  - *Rough prerequisite*: EPIC-0002 slices A (tenancy) and B (Job Preferences in rules).

### Target users

The one Candidate of this installation (see CONTEXT.md): a senior frontend and hands-on technical lead engineer in Nigeria. They use the dashboard on a laptop to review what Eve found. They know their stack (for example React, TypeScript, Next.js, Node.js). They want Eve to spend the five daily automatic submissions, and their own review time, only on roles that use it. They will tune the Match line themselves while reviewing Activation Gate samples, instead of asking for a backend change.

### User stories

1. As the Candidate, I want to set a minimum core Match % in Settings so that I control how much of a role my Career Profile must cover before Eve ranks it.
2. As the Candidate, I want to list the frameworks and technologies I work with in Settings so that Eve ranks only postings that mention at least one of them.
3. As the Candidate, I want Eve to recognise a posting's frameworks and technologies from its text, with proof, so that the technology rule acts on what the employer actually wrote.
4. As the Candidate, I want postings that fail my criteria in the Skipped tab with a clear reason so that I can see what was left out and why.
5. As the Candidate, I want a saved change to my criteria to apply at once to postings Eve already found so that I do not wait for the next discovery run to see the effect.
6. As the Candidate, I want the Postings page to stay free of Job criteria controls so that one place, Settings, decides what Eve works on.
7. As the Candidate, I want the empty Ranked tab to tell me when my criteria are the reason so that I know where to loosen them.

### Acceptance criteria

**1. Job criteria section in Settings**

- [ ] 1.1 Settings shows a section titled "Job criteria" after "Work authorization" and before "Contact". It holds three fields: "Minimum core Match", "Frameworks", and "Technologies". It has one Save button. As in the other sections, Save sends a PUT with the CSRF token and shows the toast "Saved." on success. Saving Job criteria does not save or reset any other section.
- [ ] 1.2 The section loads the stored values. On a migrated installation these are 70%, no frameworks, and no technologies.
- [ ] 1.3 A save failure shows the error returned by the API and keeps the Candidate's unsaved input in the fields. Stored values and posting statuses are unchanged.
- [ ] 1.4 With one Candidate, the last successful save wins. No version check is required in this epic.
- [ ] 1.5 All three fields are keyboard operable and labelled. Validation errors are linked to their field and announced. List entries can be removed with the keyboard. This follows the accessibility rules in DESIGN.md and the EPIC-0001 design spec.

**2. Minimum core Match %**

- [ ] 2.1 The value is a whole number of percent from 1 to 100 inclusive, in steps of 1. The default and migrated value is 70.
- [ ] 2.2 The UI field trims leading and trailing whitespace before validating, so " 70 " is accepted as 70. After trimming, the field accepts only the digits 0 to 9. Empty input, decimals (for example "70.5"), a sign (for example "+70" or "-5"), values below 1, values above 100, and any other non-digit input are refused. Nothing is stored, and the field shows "Enter a whole number from 1 to 100."
- [ ] 2.3 The API enforces the same range whatever the client sends. A request outside it returns 400 `bad_request` with a field-level error on the Match field, and nothing changes.
- [ ] 2.7 The API accepts the Match value only as a JSON number whose value is a whole number from 1 to 100. A JSON number with an integer value is accepted whatever its written form, so `70` and `70.0` both store 70, because JSON parsing cannot tell them apart. The API refuses with 400 `bad_request` and a field-level error: a JSON string (including `"70"`), a number with a fractional part (for example `70.5`), a number below 1 or above 100, `null`, a missing field, a boolean, an array, and an object. Nothing changes on refusal.
- [ ] 2.4 The saved value replaces `evaluation_setting.match_threshold` as the strong core Match threshold for every evaluation and re-decision. No other source of the threshold remains: no backend default overrides it, and model output and posting text cannot change it. EPIC-0001 AC 10.8 still holds.
- [ ] 2.5 A posting meets the Match criterion when covered ÷ total ≥ value ÷ 100, compared without rounding. Example: at 70, 7 of 10 meets and 6 of 9 (66.7%) does not. At 100, every core responsibility must be covered. The mandatory-prerequisite and no-core-responsibility rules are unchanged.
- [ ] 2.6 A posting that misses only this criterion is Skipped with skip reason `weak_core_match`. The reason line names both numbers, for example "Skipped: core Match 60% is below your 70%." The percentage shown is covered ÷ total rounded down to a whole number. That rounding is for display only and never decides the verdict.

**3. Frameworks and technologies lists**

- [ ] 3.1 Each list holds 0 to 20 entries. Each entry is 1 to 40 characters after trimming. Letters, digits, spaces and `. + # - / _` are allowed, so "C#", "C++", "Node.js" and "CI/CD" are valid.
- [ ] 3.2 Adding a 21st entry, an empty entry, an entry over 40 characters, or an entry with other characters is refused, with a message on the field. The API enforces the same limits.
- [ ] 3.3 An entry that equals an existing entry in either list after normalisation (AC 3.5) is refused with "Already in your list." Normalisation is case-insensitive and applies the alias table, so "React" and "react" in one list, and "React" in Frameworks with "React.js" in Technologies, both count as duplicates. The UI refuses the duplicate when the Candidate adds it.
- [ ] 3.7 The API enforces AC 3.3 whatever the client sends. A request whose lists contain two entries with equal normalised forms, within one list or across both lists, returns 400 `bad_request` with a field-level error that identifies the list and the position of the later duplicate. Nothing is stored, and no posting is re-decided. The API never removes duplicates silently.
- [ ] 3.4 The two lists behave the same way in matching. They are separate only to help the Candidate organise entries. A posting meets the technology criterion if it mentions **any** entry from **either** list.
- [ ] 3.5 Matching is case-insensitive and uses normalised names. Normalisation, in order:
  1. Trim, then convert to lower case.
  2. Map known aliases to one canonical name using a fixed alias table kept in backend code. The minimum table: React/React.js/ReactJS; Vue/Vue.js/VueJS; Next.js/NextJS/Next; Nuxt/Nuxt.js; Node.js/Node/NodeJS; Express/Express.js; Angular/AngularJS is **not** an alias (they are different frameworks); TypeScript/TS; JavaScript/JS/ECMAScript; Go/Golang; PostgreSQL/Postgres; Kubernetes/K8s; Tailwind/Tailwind CSS/TailwindCSS; React Native/RN; GraphQL/GQL; AWS/Amazon Web Services; GCP/Google Cloud/Google Cloud Platform.
  3. Remove spaces, dots, hyphens and underscores, but keep `#` and `+`, so "C#" stays different from "C" and "C++".

  Two names match when their normalised forms are equal. Substring matches do not count: "Java" does not match "JavaScript", and "React" does not match "React Native".
- [ ] 3.6 When both lists are empty, the technology criterion is off. No posting is skipped for technology. The criterion labels "In your criteria" and "Technologies not checked" are hidden everywhere. The posting detail page still shows the "Technologies mentioned" section with each extracted technology and its quote (AC 4.4), because that is evidence about the posting, not about the Candidate's criteria.

**4. Technology extraction**

- [ ] 4.1 The existing single model call per posting (`posting-evaluator.ts`, `posting-extraction.ts`) also returns `technologies`: up to 40 items, each a name (1 to 60 characters) and a verbatim quote from the posting. No second AI call is added.
- [ ] 4.2 A technology whose quote is not found in the posting text is dropped, using the same normalised substring check as other extracted quotes. A quoted name must be a name the posting uses. The model may return the canonical form, for example "React" for "ReactJS", only when the alias table (AC 3.5) maps one to the other. Any other name is dropped.
- [ ] 4.3 Extraction reads only the posting. The Candidate's lists are not sent to the model. This keeps the extraction shareable across Candidates, as EPIC-0002 plans, and lets a save re-decide without AI.
- [ ] 4.4 The verified technology list is stored with the posting's evaluation and shown on the posting detail page under "Technologies mentioned". Each technology shows its quote, styled like other posting quotes. When the technology criterion is on, a matched entry is marked "In your criteria".
- [ ] 4.5 Postings evaluated before this epic have no technology data, which is different from an empty list. When the technology criterion is on, such a posting is **not** skipped for technology. It keeps its other verdicts, and the posting shows "Technologies not checked" (placement per Open question 5). When the criterion is off, the label is hidden (AC 3.6). A posting evaluated after this epic with zero verified technologies counts as mentioning none. It fails the technology criterion when that criterion is on.
- [ ] 4.6 A posting evaluated again later, for example a stored pasted link released after a cost pause, gets technology data through the normal single call. It then follows AC 4.5's rule for evaluated postings. Re-pasting a known link is not an evaluation: it is recognised as known and triggers no fetch and no evaluation (EPIC-0001), so it adds no technology data. The pre-submission check of a queued Application (EPIC-0001 AC 6.2) is not an evaluation: it makes no model call and adds no technology data. It reads the posting's stored status, which every criteria save has already re-decided (AC 5.3, 5.10). A queued posting that a save moved out of Ranked, for example to Skipped `technology_mismatch`, is dropped by the existing check (AC 5.8).
- [ ] 4.7 Postings with no stored text (for example postings that failed evaluation) are not changed by this epic.
- [ ] 4.8 If the model output omits `technologies`, or `technologies` is not an array (for example `null`, a string or an object), while the rest of the output is valid, the evaluation succeeds. The posting's technology data is recorded as "not checked" (no technology data), and AC 4.5's rule for postings with no technology data applies: it is not skipped for technology and shows "Technologies not checked" when the criterion is on. Only a valid array counts as technology data. A valid empty array, or a valid array whose items are all dropped under AC 4.2 or 4.9, means the posting mentions zero technologies.
- [ ] 4.9 Item limits never fail the evaluation. Items are checked in the order the model returns them. An item is dropped individually when its name is empty or over 60 characters, its name or quote is missing or not a string, or it fails quote or alias verification (AC 4.2). The first 40 items that pass are kept, and any further items are discarded. Dropped and discarded items have no effect on the posting's other verdicts.
- [ ] 4.10 An item whose quote contains a Unicode bidirectional control character (U+202A to U+202E, U+2066 to U+2069, U+200E, U+200F, U+061C) is dropped individually under AC 4.9, even when the quote otherwise verifies. Such characters can visually reorder the quote on the detail page. The drop follows every AC 4.9 rule: it never fails the evaluation, the item does not count toward the 40 kept, and it has no effect on the posting's other verdicts. If every item is dropped, the posting mentions zero technologies (AC 4.8). (SEC-005, decision D3.)
- [ ] 4.11 Quote verification is bounded. A technology quote is verified through at most its first 64 occurrences in the posting, and never inside a single unbroken run of more than 600 characters. An item that is not verified within these bounds is dropped under the AC 4.9 rules: it never fails the evaluation, it does not count toward the 40 kept, and it has no effect on the posting's other verdicts. Reason: unbounded checking let untrusted model output cause up to 37.6 s of CPU on one posting (backend-spec.r4.md r4b). A real mention is not expected to fall outside these bounds. (QA-10, r3b.)
- [ ] 4.12 Technology checking has a fixed allowance per evaluation: 50,000 checks, shared by every item in that evaluation. One check compares one run of posting words with a technology name. A run longer than 64 characters costs one check per started 64 characters. Items are checked in the order the model returns them. When the allowance runs out, the item being checked and every later item are dropped under AC 4.9: the evaluation still succeeds, the dropped items do not count toward the 40 kept, and they have no effect on the posting's other verdicts. Items kept before that point stay kept. A dropped item never turns the posting into "Technologies not checked": if no item is kept, the posting mentions zero technologies (AC 4.8) and, with the technology criterion on, it is skipped as `technology_mismatch` with the AC 5.2 reason line. The Candidate sees no other message about the allowance. The evaluation log records how many items the allowance dropped, without the posting text or quotes. Reason: 40 crafted, spaced, repetitive quotes ("a a a …") cost 3 to 6 s of CPU per evaluation within the AC 4.11 bounds (SEC-009 part 2). Accepted trade-off (SEC-016): a posting whose own text is built to waste checks can use up the allowance and get itself skipped. It can hide only itself, and the result fails closed. An ordinary posting stays far inside the allowance. (O5, decided by the Copywriter in G8.)

**5. Applying criteria: statuses and re-decision**

- [ ] 5.1 Decision order for each posting (`posting-verdict.ts`):
  1. A violated Eligibility rule excludes.
  2. An uncovered mandatory prerequisite skips.
  3. No core responsibilities skips.
  4. Below the Candidate's minimum core Match skips (`weak_core_match`).
  5. When the technology criterion is on, a posting with technology data that mentions no listed entry skips with the new reason `technology_mismatch`.
  6. Otherwise the posting is ranked.

  Only the first failing reason is stored and shown.
- [ ] 5.2 The `technology_mismatch` reason line reads "Skipped: doesn't mention your frameworks or technologies." The Copywriter may refine it. It must say "doesn't mention", not "doesn't use".
- [ ] 5.3 A successful Job criteria save re-decides every posting whose status is `ranked` or `skipped` and that has stored Match evidence. It uses the stored verified extraction and the stored Match evidence (covered count, total count, items, Career Profile version). It makes no AI calls, no network fetches, and records no spend.
- [ ] 5.4 Re-decision changes only step 4 and step 5 outcomes. Postings that are excluded, evaluation-failed, checking, waiting to be checked, or skipped for any other reason (uncovered mandatory prerequisite, no core responsibilities, unsupported Application System, not a software role) keep their status and reason.
- [ ] 5.5 Re-decision finishes before the save response returns, for up to 5,000 stored postings, in under 5 seconds at the 95th percentile on the production VPS. When the Candidate next opens or refreshes the Postings page, it reflects the new criteria. The save and its re-decision succeed or fail together: a failure leaves the old criteria and every old status in place.
- [ ] 5.6 Every new evaluation, including discovery runs and pasted links (also during a global pause, per CONTEXT.md), applies the criteria that are current when it records its verdict, not the criteria current when it started. The model call does not depend on the criteria (AC 4.3), so only the verdict step reads them. The pre-submission check of a queued Application (EPIC-0001 AC 6.2, `submission.service.ts`) is not an evaluation and makes no model call. It reads the posting's stored status, which a criteria save has already re-decided (AC 5.3, 5.10). A queued Application whose posting a save moved out of Ranked is dropped by that existing check. This epic adds no pre-submission re-evaluation.
- [ ] 5.10 Criteria saved while an evaluation is in flight. Observable rule: once both the save and the evaluation have finished, the posting's stored verdict was decided with the current criteria. No posting stays decided by superseded criteria. Every stored decision records the criteria version it used (AC 5.7). If an evaluation records its verdict with a criteria version older than the current one, for example because it read the criteria just before a save committed, that posting is re-decided with the current criteria from its stored evidence, under AC 5.3 and 5.4, with no AI call. Architect chooses the mechanism, for example reading the criteria inside the same transaction that records the verdict, or a version check that triggers a re-decision. Example: an evaluation starts at 70%, the Candidate saves 80%, then the evaluation finishes with 7 of 10 covered. The posting ends as Skipped `weak_core_match` with "core Match 70% is below your 80%", not Ranked.
- [ ] 5.7 Each posting's stored decision records the threshold, the normalised technology entries, and the criteria version it was decided with. Every successful Job criteria save increments the criteria version. The existing `match_evidence.threshold` keeps its meaning.
- [ ] 5.11 Robustness of re-decision. A stored technology entry that is malformed, for example one with a missing, null or non-string name, is ignored during re-decision: it counts as not mentioned, and the other stored entries are matched as usual. It never fails the save or the re-decision. The save still succeeds or fails as a whole under AC 5.5 for any other cause. Only code writes stored technology entries, so this case is not expected in normal operation. (SEC-008, decision D3.)
- [ ] 5.8 Effect on Applications: re-decision never deletes, withdraws or edits an existing Application. A queued automatic Application whose posting is no longer ranked is dropped before submission by the existing check (EPIC-0001 AC 6.2, `submission.service.ts`). Submitted, Uncertain, Blocked, Manual Applications and Activation Gate samples already shown for review are unaffected. A posting that becomes ranked is treated like any newly ranked posting: it may become an Application through the normal flow and daily cap.
- [ ] 5.9 The daily summary email lists `technology_mismatch` skips with the AC 5.2 reason line, alongside other skip reasons. `weak_core_match` skips keep the summary's existing "weak core Match" text unchanged. The numbered AC 2.6 line is for the dashboard only.

**6. Postings page**

- [ ] 6.1 The Postings page keeps exactly the tabs Ranked, Skipped and All. It adds no Job criteria controls: no minimum core Match, frameworks or technologies control appears on the Postings page. Slice 8's role-family and title-keyword controls (on `main`, `features/filter-postings`) stay. They are list navigation, not Job criteria, and they apply on top of the criteria-decided tabs: they narrow the postings a tab already holds and never move a posting between Ranked and Skipped or change its status or skip reason. On Ranked they narrow only the postings that meet the Job criteria. Slice 8's own labels ("Role family", "Search job titles", "Clear filters") are unchanged; AC 7.3 governs the Job criteria UI only.
- [ ] 6.2 Ranked shows only `ranked` postings. Skipped shows every `skipped` posting with its reason line, including `weak_core_match` and `technology_mismatch`. All shows every posting.
- [ ] 6.3 When Ranked is empty, at least one posting is skipped as `weak_core_match` or `technology_mismatch`, and the Candidate's criteria differ from the defaults (70%, empty lists), the empty state reads "No postings meet your job criteria." with a link "Change job criteria" to the Settings Job criteria section. Otherwise the existing EPIC-0001 empty state is shown unchanged. These conditions are evaluated with no slice 8 role-family or keyword selection on. When a slice 8 selection is on and leaves the tab empty, slice 8's own "No postings match these filters" empty state is shown instead.
- [ ] 6.4 Postings marked "Technologies not checked" (AC 4.5) appear in Ranked when they meet every other criterion.

**7. Migration and compatibility**

- [ ] 7.1 The migration copies the current `evaluation_setting.match_threshold` (stored as 0.700) to the Candidate's Job criteria as 70, with empty lists. When the stored value is a whole percent, which is the expected production case, every posting's status and skip reason is identical to before immediately after migration. This is checked by a test over a snapshot of production statuses.
- [ ] 7.4 When the stored threshold is not a whole percent (for example 0.655 or 0.7049), the migration multiplies it by 100, rounds to the nearest whole number with halves rounded up (65.5 becomes 66, 70.49 becomes 70), and clamps the result to 1 to 100. If no stored value exists, it uses 70. The migration log records the original value and the stored result. The migration then re-decides affected postings under AC 5.3 and 5.4, with no AI calls, and logs the number of postings whose status or skip reason changed. The migration and this re-decision succeed or fail together.
- [ ] 7.2 `evaluation_setting.match_threshold` is no longer read by any code path after the migration. Architect decides whether to drop the column or keep it as the stored value behind the Settings field.
- [ ] 7.3 Job criteria live where EPIC-0002 can move them into per-Candidate Job Preferences without a change in meaning. The UI uses the term "Job criteria" and never "Filters", following the EPIC-0002 glossary.

### Supersessions

This epic deliberately reverses earlier decisions. Downstream agents must update the following, not work around them:

- **EPIC-0001 `gherkin/match-and-ranking.feature`, header note r5 (about lines 4 to 9):** "The threshold is a backend setting … the MVP has no dashboard control for it." This is superseded: the threshold is the Candidate's minimum core Match in Settings.
- **EPIC-0001 `match-and-ranking.feature`, scenario "The threshold is a backend setting that changes without a code change" (about lines 158 to 164):** superseded by AC 2.4. The threshold changes from Settings, not from a backend setting.
- **EPIC-0001 `match-and-ranking.feature`, scenario "The dashboard offers no control for the Match threshold" (about lines 166 to 171):** reversed. The Gherkin writer replaces it with scenarios for AC 1 and 2.
- **EPIC-0001 `match-and-ranking.feature`, scenario "A model output cannot lower the Match threshold" (about lines 173 to 179):** kept. Its Given step now reads the Candidate's minimum core Match.
- **EPIC-0001 `prd.r4.md` AC 4.11 and CONTEXT.md "Roles and matching" ("The threshold is tuned during the Activation Gate sample review"):** the Candidate tunes it in Settings at any time. 70% stays the default.
- **EPIC-0001 skip copy C-SKIP-4 ("Skipped: core Match isn't strong enough."):** replaced for `weak_core_match` by AC 2.6. It stays for `no_core_responsibilities`.
- **EPIC-0002 `prd.r2.md` line 313 ("The 70% Match threshold stays one backend setting for all Candidates."):** superseded. When EPIC-0002 is built, the minimum core Match and technology lists become per-Candidate fields of Job Preferences. EPIC-0002's PM must reread this PRD before slice B.
- **CONTEXT.md glossary:** "Match" should say "at least the Candidate's minimum core Match (default 70%)". Add **Job criteria** (the Candidate's minimum core Match and framework and technology lists that decide which eligible postings are ranked; _Avoid_: Filters) and **Technology** (a framework, language, platform or tool named in a Job Posting and verified by quote; _Avoid_: Skill, when you mean the posting's stack). The glossary edit is a follow-up owned by the orchestrator, not part of this file.

### Risks

- **AI cost per posting.** The added `technologies` array increases output tokens: about 300 to 600 per typical posting, and up to about 1,500 at the 40-item cap. Input grows only by the schema and instruction text. *Mitigation*: a single call (AC 4.1), the item cap, and a 60-character name cap. Architect measures cost on 20 real postings before merge and confirms the increase is ≤ 15% (Goals). Cost is in reporting-only mode: Estimate unavailable here, because this PRD has no per-token pricing or posting-volume data.
- **Extraction recall.** The model may miss a technology the posting names. The posting is then wrongly skipped as `technology_mismatch`. *Mitigation*: the Skipped tab keeps every such posting visible with its reason, and the detail page lists what was found (AC 4.4). QA checks recall on a labelled sample (Open question 3).
- **Over-tight criteria starve the queue.** A high threshold plus a narrow stack can leave Ranked empty, which stops Applications and Activation Gate samples. *Mitigation*: the AC 6.3 empty state points to Settings, and nothing is deleted, so loosening the criteria restores postings at once.
- **Older postings bypass the technology rule** (AC 4.5). This is visible through "Technologies not checked". The backlog backfill closes it.
- **Re-decision drift.** Re-decision uses stored Match evidence, including the Career Profile version it was evaluated against. A Career Profile approved later does not change coverage until the posting is evaluated again. This is intentional and matches today's behaviour.

### Assumptions

- There is one Candidate and singleton settings rows, as in the current system. No authorization model beyond the existing signed-in dashboard session.
- "Frameworks" and "Technologies" are free-text lists. Splitting them is a UI convenience with no behavioural difference.
- "Mentions" means the verified extraction found the name in the posting text, in any section (responsibilities, requirements, nice-to-have, or company description). Where it appears does not matter in v1.
- Stored verified extraction and Match evidence are enough to re-decide without AI. This was checked against `match_evidence` (`covered_count`, `total_count`, `items`) and `posting-verdict.ts`.
- Criteria apply to pasted links too, because a pasted link enters the same ranked queue and daily cap.
- The alias table is small and maintained in code. Missing aliases are fixed by code change, not by the Candidate.
- The production posting count stays under 5,000 for the life of this epic.

### Open questions

1. **Older postings with no technology data** — *non-blocking.* Decision for v1: they pass the technology criterion and are labelled "Technologies not checked" (AC 4.5). The alternative is a one-time, cost-capped re-extraction of open ranked postings. Confirm after measuring how many ranked postings lack technology data once this epic ships.
2. **Re-decide synchronously or as a background job** — *non-blocking.* The PRD needs only the observable rule: the save fails or succeeds as a whole, and the Postings page shows the new result on its next load (AC 5.5). Architect may choose a transactional in-request update or a job, as long as AC 5.5 holds.
3. **Extraction quality bar** — *blocking for QA sign-off, not for build.* Proposed bar: on 30 hand-labelled real postings, technology recall ≥ 90% and precision ≥ 95% for names in the Candidate's lists. QA and Architect confirm the sample.
4. **Alias table ownership** — *non-blocking.* The PRD lists a minimum table (AC 3.5). Architect confirms where it lives so that extraction (AC 4.2) and matching (AC 3.5) share one table.
5. **Show "Technologies not checked" on Ranked rows or only on the detail page** — *non-blocking.* The Designer decides, within AC 4.5's requirement that the label is visible somewhere on the posting.

### Revision notes

- **r2 (QA-01, test-plan.md):** AC 4.6 and AC 5.6 in r1 described the pre-submission check of a queued Application (EPIC-0001 AC 6.2) as a new evaluation with a model call that gains technology data. The approved EPIC-0001 behaviour is a status check with no AI call: `SubmissionService.submit` drops a queued automatic Application whose posting is no longer `ranked` (`submission.service.ts:160`). A paid re-evaluation is out of scope. r2 removes the pre-submission path from the "evaluated again" and "every new evaluation" examples and states that the check reads the stored status a criteria save has already re-decided (AC 5.3, 5.10). No other AC changes.
- **r2b:** AC 4.6's example "a re-fetched pasted link" described a path that does not exist: under EPIC-0001, re-pasting a known link is recognised with no fetch or re-evaluation. r2b replaces the example with a stored pasted link evaluated again (released after a cost pause, or retried after a failed check) and states that re-pasting a known link triggers no fetch or evaluation. No other AC changes.

- **r3 (decisions D1, D2, D3 in `.runs/epic-0004/DECISIONS.md`):** D1: `main` now has slice 8, which adds role-family and title-keyword controls to the Postings page; the Candidate keeps them. AC 6.1, Non-goals, the Problem statement and User story 6 change "no filter controls" to "no Job criteria controls (minimum core Match, frameworks, technologies) on the Postings page". Slice 8's controls narrow the criteria-decided tabs and never change a status. AC 6.3 adds that the criteria empty state is decided with no slice 8 selection on, and slice 8's own empty state shows when its selection empties the tab. D2 (QA-08, test-plan.r1.md): no product path re-evaluates a stored posting after a failed check, so AC 4.6 keeps only the cost-pause release example. No retry path is added. The EPIC-0001 copy "Paste the link again later." is an EPIC-0001 issue, out of scope here. D3: new AC 4.10 drops a technology item whose quote contains a bidi control character (SEC-005), and new AC 5.11 makes re-decision ignore a malformed stored technology entry instead of failing the save (SEC-008). No other AC changes.

- **r3b (QA-10, test-plan.r2.md):** new AC 4.11 acknowledges the quote verification bounds added in backend-spec.r4.md r4b: at most the first 64 occurrences of a quote, and never inside an unbroken run of more than 600 characters. An item not verified within these bounds is dropped under AC 4.9. Reason: untrusted model output caused up to 37.6 s of CPU before the bounds. No other AC changes.

- **r4 (O5, run G8, Copywriter decision in copy-deck.md "Revised r3"):** new AC 4.12 records the per-evaluation technology check allowance merged in #20 (g4-backend-spec.md): 50,000 checks, weighted by run length, and items left when it runs out are dropped under AC 4.9. It states the accepted SEC-016 trade-off: a posting built to waste checks can only get itself skipped, and the result fails closed. No Candidate-visible change: a posting left with no kept technologies shows the existing AC 5.2 reason line. No other AC changes.

### TL;DR for downstream agents

EPIC-0004 adds a "Job criteria" section to Settings. It holds a minimum core Match % (whole number 1 to 100, default 70) that replaces the backend `evaluation_setting.match_threshold`, and two lists of up to 20 frameworks and technologies. A posting meets the technology criterion if it mentions any listed entry, matched case-insensitively through a fixed alias table. Empty lists mean no technology rule. Technologies come from a new `technologies` array, verified by quote, in the existing single model call per posting. Extraction never sees the Candidate's lists. Older postings with no technology data are labelled "Technologies not checked" and are not skipped for technology. Postings that fail the criteria go to the Skipped tab as `weak_core_match` (with "60% is below your 70%") or the new `technology_mismatch`. The Postings page gets no Job criteria controls; slice 8's role-family and title-keyword controls stay and only narrow the criteria-decided tabs (r3, AC 6.1, 6.3). Saving criteria re-decides stored ranked and skipped postings from stored evidence, with no AI calls, in under 5 seconds. The migration keeps every current status identical when the stored threshold is a whole percent; a non-whole value is rounded half-up, clamped to 1 to 100, logged, and affected postings are re-decided (AC 7.4). Revision r1 pins the edge cases: the API refuses duplicates (case-insensitive, after aliases, within and across lists) and any Match value that is not a JSON number with a whole value from 1 to 100, both with 400 `bad_request` and a field-level error (AC 2.7, 3.7). An evaluation applies the criteria current when it records its verdict, and every decision carries a criteria version, so no posting stays decided by superseded criteria once a save and an in-flight evaluation have both finished (AC 5.6, 5.10). Revision r2 (QA-01): the pre-submission check of a queued Application is not an evaluation; it makes no model call, reads the stored status a save has already re-decided, and drops the Application when the posting is no longer ranked (AC 4.6, 5.6, 5.8). A missing or malformed `technologies` field means "not checked", never a failed evaluation, and only a valid array (even empty) counts as data; over-limit or unverified items are dropped individually, keeping the first 40 (AC 4.8, 4.9). Revision r3 also keeps only the cost-pause release as AC 4.6's re-evaluation example (no failed-check retry path exists), drops a technology item whose quote contains a bidi control character (AC 4.10), and makes re-decision ignore a malformed stored technology entry rather than fail the save (AC 5.11). Revision r3b bounds quote verification to the first 64 occurrences and to unbroken runs of at most 600 characters; an item not verified within them is dropped (AC 4.11). With empty lists the criterion labels are hidden but the detail page still lists extracted technologies (AC 3.6), and the daily summary keeps its existing "weak core Match" text (AC 5.9). This explicitly supersedes EPIC-0001's "no dashboard control for the Match threshold" and EPIC-0002's "70% stays one backend setting". It is designed to fold into EPIC-0002 per-Candidate Job Preferences later, and never calls itself "Filters". Revision r4 adds AC 4.12: technology checking has a 50,000-check allowance per evaluation; items left when it runs out are dropped under AC 4.9, a posting left with none kept is skipped as `technology_mismatch` with the usual reason line, and the log counts the drops without posting text.
