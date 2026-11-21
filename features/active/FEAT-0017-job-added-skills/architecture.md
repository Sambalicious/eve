# FEAT-0017 Job added skills: architecture (r1)

Inputs: `prd.r1.md` (approved), `run-brief.md` (OD-1 to OD-15), `CONTEXT.md`, EPIC-0012 `scope.md` (a) (b). Code read in the shared checkout at HEAD `2873d07b`. Paths are relative to the repository root. Role: Architect (lead tier).

## Core technical problem

The truth guard has one invariant today: every document line cites a fact id that is in the approved Career Profile version, and every claim in the line appears in the cited facts. FEAT-0017 adds a second, Application-scoped source of facts that the Candidate typed or ticked, with no source quote, and keeps that invariant intact. Three things make this hard. (1) The new facts are of two trust levels: a ticked posting term says only "I have used this" and must never be read as a statement about an employer, period or outcome, while a one-liner may. That has to be enforced in code on every document line and not only in the prompt. (2) Match is computed by a model call that assigns a covering fact id to each requirement; the Application Match must be recomputed with no AI call, so added facts need a deterministic covering rule that is conservative enough not to turn a weak posting into a sent Application on a stray word. (3) Documents, Match and the queue must agree on one "set of added facts" at one moment: a fact changing after generation must make the documents stale and void the one-tap confirmation, and the queue must never send documents from a different set than the one the Candidate confirmed.

## Architecture decision

Stay in the existing modular monolith (NestJS api, the same code run by the worker, Postgres with forced RLS). One new Candidate table, `application_added_fact`, and a few additive columns. No new service, queue or cache. The key mechanisms:

- **Distinct id namespace carrying the kind.** In memory, an added fact's id is `added:s:<uuid>` (skill-only) or `added:o:<uuid>` (one-liner). Profile ids are UUIDs, so no collision. The kind travels in the id string, so `checkLine` can enforce placement without a new parameter at its ~15 call sites. A call site cannot forget it, so there is no fail-open path. The model only ever sees aliases (`F1..Fn`), never these ids.
- **Validation map = approved facts + this Application's added facts**, built per generation. Another Application's id, a removed fact's id or a forged id is absent from the map and fails `unknown_fact` with no new code.
- **Stale and confirmation by one monotonic counter**, `application.added_facts_version`, bumped in the same transaction as every change. Documents record the counter they were generated against; the confirmation records the counter it covers. "Same set" is counter equality, so a remove then re-add is conservatively stale.
- **Application Match is computed live, in pure code, from stored posting Match items plus the current added facts and current Job criteria**, and reuses `matchVerdict` and `decideJobCriteria`. Gating never trusts a stored copy; the stored snapshot is for audit and display only.
- **Enforcement at the existing single choke point.** The submit-time locked check (`SubmissionRepository.dropDetail` / `dropOf`) gains two drop details (`documents_stale`, `added_facts_unconfirmed`) and one new submittable basis (confirmed lift). `queue()`, `approveSample()` and `requeueAtsHeld` get matching early refusals for convenience.
- **Behind `ADDED_FACTS_ENABLED=1`**, off by default like `DOCUMENT_BRIDGES_ENABLED`. With the flag off, endpoints answer `feature_not_available`, generation reads no added facts, the prompt is byte-identical to today, and AC 10.1 holds by construction.

Ruled out: (a) writing added facts into the Career Profile version in use (violates OD-1, mutates a versioned approved record); (b) a model call to recompute Match (PRD 7.1 says none; costs against the monthly ceiling); (c) a validator parameter object threaded through every call (fail-open risk, large diff in a 979-line file); (d) hashing the fact set (a counter is simpler, cheaper and stricter).

## System context diagram

```
Candidate (web, behind auth)
   |  tick / sentence / role / affirm / save-to-profile / confirm
   v
+--------------------------- api (modular monolith) ----------------------------+
|  AddedFactsController  /v1/applications/:id/added-facts...                     |
|        |                                                                       |
|  AddedFactsService --rules--> added-facts-rules.ts (text, aspiration, limits,  |
|        |                         editable/frozen, gap membership)              |
|        |--tx--> application (row lock, added_facts_version++, confirm void,    |
|        |         drop from queue) + application_added_fact                     |
|        |--then--> CareerProfileService.addFactsToDraft (version lock, draft)   |
|        '--read--> application-match.ts (pure) <-- match_evidence.items,        |
|                                                    job_criteria, job_posting   |
|  DocumentsService.generate                                                     |
|        reads added facts (+version) -> aliases F(n+1).. -> <added_facts> block |
|        validation map += added facts; checkLine enforces placement by id       |
|        recordDocuments(CAS on added_facts_version, stores snapshot)            |
|  SubmissionRepository.dropDetail (locked): stale? unconfirmed lift? lift basis |
+---------+--------------------------------------------------------------+------+
          |                                                              |
   Postgres (RLS)                                          AI provider (generation
   application_added_fact, application.*, tailored_document.*              only, existing approval)
```

Boundaries: added facts never leave the Application row set except (a) the generation request for that Application, (b) the explicit save-to-profile draft, (c) the Confirmed Submission email line list (see BLOCKER 3). Outreach (`apps/api/src/outreach/`) is untouched and keeps its source guard.

## Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Store | New table `application_added_fact` (one row per fact), RLS `_candidate` policy, cascade from `application` | Rows are individually editable and countable; jsonb on `application` would make caps, uniqueness and delete-with-details awkward | Hard (data shape) |
| Fact id namespace | `added:s:<uuid>` / `added:o:<uuid>`, built in memory from `kind` | Kind enforceable on every line with no new parameter; no collision with profile UUIDs | Hard (id strings are stored in the document snapshot) |
| Skill-only creation | Only for a term in the Application's current ATS gap list, validated server side | A skill-only fact has no sentence, so free text must not be able to enter through it | Easy |
| One-liner role | `role_section_id` of an `experience` section of the Career Profile version in use, plus a stored label snapshot | Placement through the existing `withRoleHeadings` machinery; label survives profile edits | Hard |
| Placement of a one-liner in generation | Append it as a fact of its role's section in the validation-side section list (not in the prompt's profile block) | `factsOf` then gives support text "fact. title, employer, period"; `withRoleHeadings` prints the role's own heading; no new resume shape | Easy |
| Skill-only in validation | One synthetic `skills` section with empty title, so support text is the term alone | Heading words never widen support | Easy |
| Skill-only placement rule | Hard fail `skill_only_in_bullet` in `checkLine` for any kind except `skills` and `letter_paragraph`; a letter paragraph that cites a skill-only fact may cite skill-only facts only | Settles PRD 5.3 and 5.4 without a judge. In the letter, per-paragraph citations mean a mixed paragraph could credit a skill to an employer by association, so mixed is refused | Easy |
| Repair vs block of misplaced citations | A deterministic pre-validation strip removes skill-only ids from lines where they are not allowed (a line left with no ids is dropped); `checkLine` still hard-fails as the backstop | Citation removal never adds support. Without it, one model slip blocks the whole resume. Matches how existing hard fails get a repair path | Easy |
| Gap list | `PostingGuard.gaps` stays profile-only. Ticked terms stay "gaps" for the validator, so a line using the term must cite a fact that states it | PRD 5.9: a posting keyword is citable only because the Candidate ticked or wrote it; AC 10.3 follows | Easy |
| ATS gaps shown to the Candidate | Live list = stored `ats.gaps` minus terms closed by added facts, computed on read; `scoreAts` gets `profileText + added text` at the next generation | PRD 1.3, no AI | Easy |
| Application Match | Live pure function, plus audit snapshot on change and on confirm | No staleness class; follows current Job criteria | Easy |
| Confirmation and stale | `added_facts_version` counter; `added_facts_confirmed_version`; document `added_facts_version` | One comparison everywhere | Hard (column semantics) |
| Feature flag | `ADDED_FACTS_ENABLED`, default off | Rollback and 10.1 by construction | Easy |

## Data model and migration (`0042-added-facts`)

Registered in `apps/api/src/db/migrations/index.ts` (static list and header comment), `schema-markers.ts`, `qa-migration-numbers.spec.ts`, `apps/api/src/db/schema.ts`, and every list that names `outreach_message` (see the path table). Additive; no backfill; `down` is development only.

**Table `application_added_fact`** (forced RLS, `_candidate` policy copied from 0040; grants come from `migrate-and-grant`):

| Column | Type | Rule |
|---|---|---|
| `id` | uuid pk | |
| `candidate_id` | uuid not null | FK `candidate` on delete cascade |
| `application_id` | uuid not null | FK `application` on delete cascade |
| `kind` | text not null | check in (`skill_only`, `one_liner`) |
| `text` | text not null | `char_length` 1 to 300, trimmed, no control characters (same class as 0040), no default-ignorable or bidi control code points |
| `text_key` | text generated stored | `lower(btrim(text))` |
| `term` | text null | the gap term answered, as the posting words it |
| `role_section_id` | text null | Career Profile section id |
| `role_label` | text null | snapshot of "title, employer, period" at write |
| `role_profile_version` | int null | version the role was picked from |
| `affirmed_at` | timestamptz not null | the Affirmation, stored with the fact (PRD 3.2) |
| `save_to_profile` | boolean not null default false | |
| `profile_draft_version` | int null | draft the fact was appended to, for "also in version n" |
| `created_at`, `updated_at` | timestamptz not null | |

Constraints: unique `(candidate_id, application_id, text_key)` (also the leading `candidate_id` index ADR 0009 wants); `(kind = 'skill_only' and term is not null and role_section_id is null and role_label is null) or (kind = 'one_liner' and role_section_id is not null and role_label is not null)`; `kind <> 'skill_only' or text = term`. Skill-only text equals the term byte for byte, so a skill-only fact can never carry a sentence.

**Columns on `application`:** `added_facts_version int not null default 0`; `added_facts_confirmed_version int null`; `added_facts_confirmed_at timestamptz null`; `added_facts_match jsonb null` (audit snapshot: verdict, covered and total counts, per-item cover, profile version, criteria version, version counter); check `(added_facts_confirmed_version is null) = (added_facts_confirmed_at is null)`.

**Columns on `tailored_document`:** `added_facts_version int not null default 0`; `added_facts jsonb not null default '{"available":[],"cited":[]}'` holding `available: [{id, kind, text, role}]` and `cited: [id]` (PRD 5.10). Existing rows are version 0 against application version 0, so nothing becomes stale on deploy.

**Blocked-claim cause:** drop and re-add `application_blocked_claim_cause_check` with an eighth value `skill_only_in_bullet` (the Architect's name for PRD 5.3's distinct failure kind). The terms constraints are unchanged: this cause shows no list.

**Frozen rules.** One pure function `addedFactsEditable(row)` in `added-facts-rules.ts`, evaluated under `application ... FOR UPDATE` in every mutation. Editable only when `details_deleted_at is null`, `manual_completed_at is null`, `state <> 'generating'`, `submission_state` is null, `queued`, `blocked` or `not_submitted`, and `sample_state` is null, `awaiting_review` or `rejected`. Frozen: `submit_claimed`, `submitting`, `confirmed`, `uncertain`, `manual`, an approved sample (even before its job runs), a deleted Application. `markNotSubmitted` (uncertain to `queued` or `not_submitted`) therefore re-opens editing with no extra code (PRD 4.3, OD-10). The API returns `editable` and `frozenReason`; the web never derives it.

**Delete with detailed records.** `deleteDetailsLocked` (`apps/api/src/records/details-deletion.ts`) adds `application_added_fact` to its delete list and nulls `added_facts_confirmed_*` and `added_facts_match`; the document snapshot goes with `tailored_document`. Candidate deletion cascades by FK. Expiry and bulk delete use the same function. The Career Profile draft or version is not touched.

**Mutation transaction** (all of add, edit, remove, un-tick): lock the Application row, check editable, check `expectedVersion` equals `added_facts_version` (else `added_facts_conflict`, PRD 4.5), enforce limits by counting rows under that lock (10 one-liners, 40 total; skill-only is further bounded by the gap list), write rows, `added_facts_version + 1`, null the confirmation, recompute and store `added_facts_match`, and if `submission_state = 'queued'` take it out of the queue with a `submission_event` `queued_posting_dropped` detail `documents_stale`. No AI call.

## How added facts enter generation and the validator

`DocumentsService.generate` (`apps/api/src/documents/documents.service.ts`), flag on:

1. Read added facts and `added_facts_version` in the same read as the Application. One-liners whose `role_section_id` is not an `experience` section of the approved version being used are **orphaned**: not citable, listed to the Candidate as "pick another role", and the counter does not change (the set the documents used simply excludes them; it is recorded in `available` with `role: null` so the audit is true). Any fact whose text now holds a contact detail (`containsContactDetail`) is dropped the same way, as `withoutContactFacts` does for profile facts.
2. **Prompt.** `aliasFacts` runs on the profile sections as today (F1..Fn). A new `aliasAddedFacts(startAt, facts)` continues numbering and its `realId` maps alias to `added:s:`/`added:o:` ids. `buildGenerationPrompt` gets an optional `added` argument and appends, after `<career_profile>`, a `<added_facts>` block: one line per fact `F12 [skill_only]: Figma`, or `F13 [one_liner, role: Senior Engineer, Acme, 2021-2023]: Set up GitHub Actions CI/CD at Acme`. Text passes the same `neutral()` angle-bracket neutraliser and whitespace collapse as profile text. `generationSystemPrompt` gets a third option `addedFacts: boolean`, true only when at least one effective added fact exists; the extra lines (Candidate-stated experience, placement rules in 5.3 to 5.5, no hedge wording in 3.4, "skill-only facts may only appear in a skills line or in their own short letter paragraph that cites skill-only facts only") are added only then, so every Application without added facts sends the same prompt as today and the prompt specs (`document-generation.spec.ts` asserts) hold.
3. **ATS targets.** `<ats_keywords>` lists a keyword with the alias of each fact that states it, now including added facts, so the model uses a ticked term. `scoreAts(keywords, documentText, profileText)` is called with `profileText + added text`, so ticked terms leave `gaps` in the stored score. `postingGuard(...)` is built exactly as today from the profile text only (gaps stay profile-only).
4. **Validation maps.** `claimSections` = profile sections, with each one-liner appended as a fact of its role's section, plus one synthetic section `{id: "added-skills", kind: "skills", title: "", organization: null, period: null, facts: skill-only}`. `facts = new Map(claimSections.flatMap(factsOf))`, `wording`, `sectionOfFact` and the section list given to `withRoleHeadings` all derive from `claimSections`. Effects: a one-liner's support text includes its role heading, so "at Acme" is claim-checked against the role it was written for; a bullet citing it is owned by exactly that section, so `withRoleHeadings` prints it under the picked role in that role's position (PRD 5.5, OD-9); an empty skill-only heading adds no words to the support text.
5. **Placement rule in code** (`apps/api/src/documents/added-fact-claims.ts`, called from `checkLine` right after the `unknown_fact` test and before `names_target`):
   - `skillOnlyIds(line.factIds)` = ids starting `added:s:`.
   - If any and `kind` is not `skills` or `letter_paragraph`: return hard fail `skill_only_in_bullet`. This covers summary, experience heading, experience bullet and education, alone or with other facts.
   - If any and `kind = letter_paragraph` and at least one cited id is not skill-only: hard fail `skill_only_in_bullet`. A letter paragraph about added skills cites skill-only facts only, so its support text is the terms alone and any employer, number, title or level in it fails the existing claim check (PRD 5.4, 10.4).
   - Skills lines may cite skill-only facts with profile facts; a skills line states no employer.
6. **Strip repair** (`stripMisplacedSkillOnly(resume, letter)`, run on the draft before `hardFailCounts`): removes skill-only ids from lines where the rule above forbids them; a line left with zero ids is dropped (a letter paragraph only while another remains, an experience entry keeps its heading). Count logged as `documents.skill_only_stripped`. After the strip, a line that still names the skill fails `gap` or `claim_word` and takes today's repair or block path, so nothing untrue is waved through. `validateDocument` still hard-fails if anything slips past, so the control does not depend on the strip. `describeBlock`/`causeOf` map `skill_only_in_bullet` to the new cause of the same name.
7. **Hedge words.** A second deterministic check in the same module, for lines citing any added fact: a phrase from `ASPIRATION_PHRASES` that is in the line and not in the cited facts' text is hard fail `added_fact_hedge` (mapped to cause `unsupported_terms`, term shown). Fallback to fact wording repairs a bullet. This implements PRD 3.4 and 10.7 beyond the meaning check.
8. **Everything else is unchanged:** `names_target`, `contact_detail`, `posting_term`, `borrowed_name`, number order, support inflation, the meaning check and its prompt, `unsourced_quote` (a cited added fact's text is a legal quote source, like a profile fact's).
9. **Record.** `recordDocuments(id, version, documents, at, addedSnapshot)` stores `added_facts_version` and the snapshot on both rows. Inside the existing `lockLive` transaction it compares the Application's current counter to the one read at the start; a mismatch discards the new files and returns `recorded: false`, and the service marks the generation `interrupted` (retryable). Mutations are refused while `state = 'generating'` (PRD 4.4), so this is defence only. `cited` = added ids in each document's final line `factIds`.
10. `startGenerating` is unchanged except that the clearing of block columns also leaves added facts alone (PRD 5.12).

**Deterministic checks, summary table**

| Check | Where | Result |
|---|---|---|
| Skill-only cited outside skills or letter | `checkLine` | hard fail `skill_only_in_bullet` |
| Mixed skill-only plus other fact in a letter paragraph | `checkLine` | hard fail `skill_only_in_bullet` |
| Unknown, removed, other-Application added id | `checkLine` (map membership) | `unknown_fact` |
| Hedge phrase not in cited facts | `checkLine` | hard fail `added_fact_hedge` |
| Gap term used without a citing fact that states it | `gapKeywordIn` (unchanged) | `gap` |
| Add-time aspiration, contact detail, term naming, caps, duplicates | `added-facts-rules.ts` | 422 with field code |

`ASPIRATION_PHRASES` (Architect-owned, PRD 3.3): `learning`, `want to learn`, `wants to learn`, `will learn`, `going to learn`, `plan to`, `planning to`, `hope to`, `looking to`, `aspire`/`aspiring`, `interested in`, `familiar with`, `familiarity with`, `exposure to`, `currently studying`. Matched as whole words, case-insensitive, after the same fold as `foldWords`. Past tense ("learned", "studied") is real experience and is allowed. Refusal message per PRD: "Write only what you have done." Not run on skill-only text (it is a posting term already in the gap list).

**Keyword matcher reuse.** `gapWords`, `keywordInWords` and `singular` in `document-claims.ts` move unchanged to `apps/api/src/documents/keyword-match.ts` and are exported as `keywordNamed(text, term)`; `document-claims.ts` imports them. Its existing 1004-line spec must pass untouched. `keywordNamed` serves the OD-12 rule and the PRD 2.3 "names the term" rule; the ATS display uses `containsKeyword` from `ats/ats-score.ts` (stricter: whole word forms), so anything the page treats as closed the validator also accepts.

## Application Match recompute (OD-3, OD-12, no AI)

`apps/api/src/added-facts/application-match.ts`, pure:

Input: the posting's `match_evidence.items` (`group`, `text`, `factId`), `match_evidence` covered and total counts, the approved profile sections (for `tenureMonths(sections, now)` and fact ids), the Candidate's current Job criteria (`decisionCriteria`), `job_posting.technologies`, and the Application's effective added facts.

Algorithm:

1. Start from the stored items. Items with a profile `factId` that is still in the approved profile stay covered (as `evaluateMatch` keeps them). `byTenure` is not stored, so recompute it: a mandatory item with no fact is covered by tenure when `requirementYears(text)` is not null and `tenureMonths` reaches it, exactly the `coveredByTenure` rule.
2. For each remaining uncovered `core` or `mandatory` item, an added fact covers it when:
   - **Skill-only** (OD-12): `keywordNamed(item.text, fact.text)` is true. Nothing else. "Own the design process end to end" is never covered by "Figma".
   - **One-liner** (counts in full, PRD 7.2): either its gap term is named by the item (`keywordNamed`), or the item and the sentence share at least `min(2, n)` significant stems, where significant stems are the stems (`stem(singular(word))`) of words that are not in `GAP_STOPWORDS` or the generic section words and are longer than 2 characters, and `n` is the item's count of them (at least 1). A one-liner that matches nothing changes nothing.
   `nice_to_have` items never count (as today).
3. `coveredCount` = covered core items; `unmetMandatory` = mandatory items still uncovered. Verdict is `matchVerdict({covered, total, unmetMandatory}, criteria.minCoreMatchPercent)`.
4. **Lift** (the only case that changes behaviour): the Application's posting is `skipped` for `weak_core_match` or `uncovered_mandatory_prerequisite`, `matchVerdict` is strong, and `decideJobCriteria({covered, total, technologyNames}, criteria).status === 'ranked'` (so the technology criterion still applies, exactly as the evaluator does). `no_core_responsibilities`, `technology_mismatch`, excluded and every Eligibility or Role Preference skip are never lifted (PRD 7.5). A ranked posting has Posting Match strong, so `lifted` is false and no confirmation is ever needed (PRD 7.12).
5. Output: both numbers, per-item cover `{by: 'profile' | 'one_liner' | 'skill_only', factId}`, `lifted`, `criteriaVersion`, `profileVersion`, `addedFactsVersion`. `match_evidence`, `candidate_post​ing`, ranking, discovery and the Postings page are never written or read differently (PRD 7.1, 7.11, 7.12).

Honest limit, for the owner: the Posting Match uses a model to say which fact covers a requirement; the one-liner rule here is a stem-overlap approximation and will under-count compared with the model. It errs toward "not covered", so it can only fail to lift an Application, never lift one wrongly by a model's generosity. See NOTE 1.

## Queue gate, confirmation and voiding (OD-7)

How an Application gets into the queue today: `SubmissionStateService.queue(id)` (a Candidate tap on a `documents_ready` Application), `requeueAtsHeld`, `approveSameCompany`, and `markNotSubmitted` for a fresh automatic attempt. The submit-time locked check `dropDetail`/`dropOf` in `apps/api/src/submission/submission.repository.ts` is the authority and runs under the criteria share lock. An Application for a weak-skipped posting exists only through an Override (`createIfRanked` refuses it otherwise) or because a ranked posting was later re-decided weak; either way the posting is not `ranked`.

New pure function `addedFactsGate` (in `added-facts/added-facts-gate.ts`), called inside `dropDetail` after the existing result:

1. **Stale first** (all Applications, PRD 5.6 and 5.7): the resume document's `added_facts_version` differs from `application.added_facts_version` gives drop detail `documents_stale`.
2. If the posting is `ranked`: no further objection.
3. Compute the live Application Match. If not `lifted`: no objection from this gate; the existing override or `not_ranked` result stands.
4. If `lifted` and `added_facts_confirmed_version` is not equal to `added_facts_version`: drop detail `added_facts_unconfirmed`.
5. If `lifted`, confirmed, and the existing result was `not_ranked` or `override_mismatch`: the Application is **submittable on the lift basis**. `dropOf`'s Eligibility re-check still runs, and the Override is never rewritten (PRD 7.8). If the Application Match later weakens (a fact removed), step 3 is false and the earlier decision stands: an Override that no longer applies drops it as today.

Entry points:

- `POST /v1/applications/:id/added-facts/confirm` (shape in the endpoints section) records `added_facts_confirmed_version` and `added_facts_confirmed_at` under the row lock and queues the Application in the same transaction by calling the same code as `queue()`. It refuses `documents_stale` (regenerate first), `added_facts_not_lifted` (nothing to confirm) and any state `queue()` refuses. This is the "Submit with your added skills" tap: one request, one transaction.
- `queue()` refuses with `added_facts_confirmation_required` when the live Application Match is lifted and the confirmation does not cover the current counter, and with `documents_stale` when stale. `requeueAtsHeld` skips stale Applications. `approveSample` and `makeSample` refuse stale with `documents_stale`.
- **Voiding.** Every mutation nulls the confirmation and, if queued, removes the Application from the queue with event detail `documents_stale` (see mutation transaction). The Candidate regenerates and confirms again. The queue therefore cannot send documents from a set other than the confirmed one: three independent checks (mutation void, `queue()` refusal, locked submit-time check) agree.
- The cap, the Activation Gate (`claim` still refuses `gate_not_passed`) and the pauses are untouched (PRD 7.10).

## Activation Gate marking (OD-8): see BLOCKER 1

Today `SampleRepository.candidates` and `makeSample` allow only `candidate_posting.status = 'ranked'` with no Override, and `approvalRefusal` refuses a non-ranked posting. A lifted Application is, by definition, on a non-ranked posting, so it can never be a sample, and PRD 7.9's "strong only with added facts" sample cannot occur without changing Override and sample rules the PRD says it does not change. Default in this design (pending the owner): sample rules are unchanged; a lifted Application waits for the gate to pass like any queued Application; the review screen and the Application page show an "Added facts used" list for any sample whose documents cited added facts (data: `tailored_document.added_facts.cited`), with no "strong only with added facts" label.

## Stale-documents detection

`documentsStale = application.added_facts_version <> resume.added_facts_version` (resume row; both rows share it). Exposed on `ApplicationDetail.addedFacts.documentsStale`. Shown as the PRD 5.6 notice. Enforced at the locked submit-time check, `queue()`, `confirm`, `approveSample`. Regeneration is a Candidate action only (`POST .../generate` unchanged); nothing in this feature calls `startGeneration`, so no change can spend an AI call.

## Save to Career Profile (OD-1, OD-6)

Runs after the fact's transaction commits, as its own step, so the two lock orders never meet (Application row lock, then Career Profile advisory version lock `pg_advisory_xact_lock`). New `CareerProfileService.addFactsToDraft(entries)` in `apps/api/src/career-profile/`, under `inVersionLock`:

- Refuses with outcome `draft_unavailable` while a resume is drafting (`latestUpload.status = 'drafting'`).
- Base = the existing draft, else a copy of the approved version inserted as a new `source: 'edit'` draft (same as `saveDraft`). It appends directly through a new pure `appendFactsToSections(sections, entries, newId)` (`draft-append.ts`) and does not use `applyDraftEdits`, so the Candidate's other draft edits, ids and source quotes are untouched.
- Skill-only: a section `{kind: 'skills', title: 'Skills from applications'}`, created when absent. One-liner: a section `{kind: 'other', title: 'Added from applications'}`. Facts get `sourceQuote: null` and a new id. (The PRD fixes these homes; a one-liner would print better in the experience role, which can be a later change.)
- Dedupe: if the trimmed, case-folded text equals any fact in the draft or the approved version, no fact is added and the outcome is `already_there` (PRD 6.4).
- Limits (`CAREER_PROFILE_LIMITS`: 50 sections, 50 facts per section, 1000 text): over a limit, the draft is not changed and the outcome is `draft_full`; the Application's fact stays (PRD 6.3).
- Nothing is approved; `refreshAtsFit` is not called; the version in use does not change (PRD 6.2, 6.5, 6.7, 6.8).
- The added fact row keeps `profile_draft_version`; "also in Career Profile version n" is derived at read once that version is `approved` or `replaced` with a status of approved earlier. Removing or un-ticking an added fact never touches the profile (PRD 6.6).

A caveat the PRD should not promise: PRD 6.2 says a profile skill fact "cannot later be cited by a bullet in a way a skill-only fact may not". After approval it is an ordinary profile fact and the validator treats every profile fact alike; restricting skills-section facts would change decisions for existing inputs and break AC 10.1. The Candidate approved that fact; see NOTE 2.

## Endpoints (shape only; the API contract role writes the schemas)

All under the authenticated `/v1` prefix, session cookie plus CSRF as the other write routes, Candidate scope from `TenantDatabase`, strict zod bodies (no unknown keys), flag-gated. A foreign or unknown Application answers `404 not_found` before any other check (no existence oracle, as `makeSample` does).

| Method and path | Purpose | Body (shape) | Result |
|---|---|---|---|
| `GET /v1/applications/:id/added-facts` | Refresh the block | none | `AddedFactsView` |
| `POST /v1/applications/:id/added-facts` | Add one or several (tick several terms at once, or one free-entry fact) | `{expectedVersion, items: [{kind: 'skill_only', term, affirmed: true, saveToProfile} or {kind: 'one_liner', text, roleSectionId, term?, affirmed: true, saveToProfile}]}` | `AddedFactsView` plus `profileSave: [{index, outcome}]` |
| `PATCH /v1/applications/:id/added-facts/:factId` | Edit a one-liner, or add a sentence and role to a skill-only fact | `{expectedVersion, text?, roleSectionId?}` | `AddedFactsView` |
| `DELETE /v1/applications/:id/added-facts/:factId` | Remove or un-tick | query `expectedVersion` | `AddedFactsView` |
| `POST /v1/applications/:id/added-facts/confirm` | "Submit with your added skills": confirm and queue | `{expectedVersion}` | `Submission` |

`AddedFactsView`: `version`, `editable`, `frozenReason | null`, `facts[]` (`id`, `kind`, `text`, `term | null`, `role {sectionId, label, stillInProfile} | null`, `saveToProfile`, `alsoInProfileVersion | null`, `usedInDocuments`), `postingGaps[]` (live, per tickable alternative), `roles[]` (experience sections of the version in use, for the dropdown), `limits {oneLiner: 10, total: 40, textMax: 300}`, `documentsStale`, `match {posting {covered, total}, withAdded {covered, total}, verdict, lifted, items[]}`, `confirmation {required, covers: version | null}`. It is also embedded as `ApplicationDetail.addedFacts` so the page needs one fetch.

New error codes: `added_facts_frozen` (409), `added_facts_conflict` (409), `added_facts_limit` (422), `added_facts_invalid` (422, with a field and a code from: `affirmation_required`, `empty`, `too_long`, `contact_detail`, `aspiration_text`, `term_not_named`, `term_not_a_gap`, `duplicate`, `role_required`, `role_unknown`, `no_experience_role`, `unknown_term`), `added_facts_confirmation_required` (409), `added_facts_not_lifted` (409), `documents_stale` (409). The web maps them; nothing else renders server text.

Contract changes (`packages/contracts/src/`): new `added-facts.ts`; `documents.ts` (`ApplicationDetail.addedFacts`, optional `TailoredDocument.addedFactsUsed`, blocked cause `skill_only_in_bullet` in `BLOCKED_CLAIM_CAUSES`); `override.ts` (`queuedPostingDroppedDetailSchema` gains `documents_stale` and `added_facts_unconfirmed`; `latestDropReasonOf` already maps unknowns to `not_submittable`); `errors.ts`; `index.ts`. New response fields are optional or nullable. Strict objects such as `tailoredDocumentSchema` reject unknown keys in an old web build, so api, worker and web ship in one release (see deploy order).

## Security notes

- **Truth-guard surface.** Three new things can reach a document: the text of a one-liner, a skill-only term, and the id namespace. The text is Candidate-authored and has no source quote, so it is subject to every claim check a profile fact is (PRD 5.8) but nothing checks it against a resume; the Affirmation is the control and the aspiration phrase list is a guard against a slip, not proof. A skill-only term can only enter from the server-computed gap list; free text can never be skill-only. The placement rule is a hard fail no judge can release, enforced by id on every line, with a backstop after the repair. The validator's accept/block decisions for inputs that cite no added fact are unchanged (the only edit to `checkLine` is two early checks that return `null` when no added id is present, and the matcher move is behaviour-neutral).
- **Untrusted input.** Text is stored and rendered as plain text, escaped on the web. It is refused if it holds a contact detail (`containsContactDetail` with the Candidate's header), a control or bidi or default-ignorable code point, or exceeds 300 code points. In the prompt it sits only inside `<added_facts>`, angle brackets neutralised, newlines collapsed, referenced by alias. Instruction-like text is not screened (as CONTEXT.md accepts for resume quotes) because every line is still validated against its cited facts. The model never sees ids, term-to-fact links, or another Application.
- **Authorization.** Candidate scope and RLS on the new table; every statement also names `candidate_id`. `roleSectionId` must be an experience section of the version in use (read server side); the client never supplies a label. `term` must be in the live gap list. Counts, duplicates and caps are decided under the Application row lock with an `expectedVersion` check. Ownership failures are 404.
- **Privacy.** Added text and terms go to the AI provider only in that Application's generation request and only after the existing provider approval. They are never logged: events carry ids and counts only (`added_facts.changed`, `documents.skill_only_stripped`, `documents.hard_fail` counts). The Confirmed Submission email line list is the one exception (BLOCKER 3). Deleted with detailed records (documents, snapshot, confirmation, match audit, outbox rows).
- **Abuse.** Per-request cap of 40 items, a hard total cap per Application, text length 300; no AI work is triggered by any endpoint.
- Threat-model items for the Security role: forged `added:s:`/`added:o:` ids in model output (map membership), kind confusion by editing a skill-only fact into a one-liner (kind change is server-side and re-validated; text may then differ from term), concurrent mutation racing a generation (state check plus CAS), replay of `confirm` after a change (version check), confirmation reuse across Applications (row-scoped).

## Data flow (critical journeys)

1. **Tick and generate.** Candidate opens the Application with a stored ATS result; `GET` returns the live `postingGaps`. They tick "Figma, CI/CD pipelines" and save: one POST, one transaction (lock, editable, version, caps, insert 2 skill-only rows, version 0 to 1, confirmation voided, match audit written). ATS card shows the terms under "Added for this job", documents stale. Candidate taps generate; `generate` reads the 2 facts and version 1, aliases them F31 and F32, the model writes a Skills line citing them, `checkLine` passes, `recordDocuments` stores version 1 and the snapshot. Stale clears.
2. **One-liner under a role.** Candidate expands "Add a sentence" on CI/CD, picks "Senior Engineer, Acme", writes "Set up GitHub Actions CI/CD at Acme". PATCH: names the term (ATS matcher), no aspiration phrase, no contact detail, role is an experience section of the version in use; kind becomes `one_liner`, text and role stored, version 2. Generation appends the fact to that section's validation side; a bullet citing it passes only if its claims are in "Set up GitHub Actions CI/CD at Acme. Senior Engineer, Acme, period" and prints under that role.
3. **Lift and confirm.** Posting skipped `weak_core_match` (5 of 9 core, minimum 70), Application created by Override. Two one-liners cover two more core items: live match 7 of 9, strong, technology criterion passes: `lifted`. The page shows both numbers and "Submit with your added skills". Documents are fresh; the tap POSTs confirm with `expectedVersion = 2`; confirmation recorded, `queue()` code runs. The Candidate then removes a fact: version 3, confirmation voided, Application removed from the queue with `documents_stale`; they regenerate and confirm again. At submit time the locked check passes only with documents at version 3, confirmation 3, lift true.

## Scalability and constraints

Bounded by design: 40 rows per Application; a live Application Match is a few hundred string comparisons over about 30 stored items, cheap enough to run on read and under the submit lock (it reads `match_evidence`, `job_criteria`, `job_posting.technologies` and the added rows, all of which the check already reads or can read in the same transaction). First bottleneck: the submit-time locked check does more work per queued Application; negligible at one Candidate and a daily cap. The stem-overlap one-liner rule is the weak point in quality, not scale (NOTE 1). 10x Candidates: no change; everything is Candidate-scoped and indexed on `candidate_id`.

## Hard-to-reverse decisions

- The `added:s:`/`added:o:` id strings and the `tailored_document.added_facts` snapshot shape (stored in sent records). Why still: the kind in the id is what makes enforcement unforgettable.
- The `application_added_fact` constraints (skill-only text equals term). Why still: it is the structural reason a skill-only fact cannot carry a claim.
- Counter semantics of `added_facts_version` for stale and confirmation. Why still: simpler and stricter than a set hash.
- The eighth blocked-claim cause and the two new drop details (wire enums, additive).
- The skill-only letter rule (skill-only facts only in a letter paragraph). Why still: the alternative needs per-sentence citation, which the document model does not have.

## What this design defers

Model-assisted Match for one-liners; an Application Match shown on the Postings page or used in ranking (PRD 7.12); promoting a fact after the send; reuse across Applications; bulk tick; outreach texts using added facts (FEAT-0014 keeps its profile-only source guard, `outreach-source-guard.spec.ts`); a one-liner saved into the experience section instead of "Added from applications"; per-fact audit reporting.

## Path table (files to change or add)

Paths relative to the repository root. "New" is a file to add. Worker tier builds; the lead reviews.

| Area | Path | Change |
|---|---|---|
| Contracts | `packages/contracts/src/added-facts.ts` | New: view, request, error code and field-code schemas |
| Contracts | `packages/contracts/src/documents.ts` | `ApplicationDetail.addedFacts`, optional `addedFactsUsed` on documents, cause `skill_only_in_bullet` |
| Contracts | `packages/contracts/src/override.ts` | Drop details `documents_stale`, `added_facts_unconfirmed` |
| Contracts | `packages/contracts/src/errors.ts`, `index.ts` | New codes, export |
| Migration | `apps/api/src/db/migrations/0042-added-facts.ts` | New: table, columns, constraints, widened cause check |
| Migration | `apps/api/src/db/migrations/index.ts`, `schema-markers.ts`, `qa-migration-numbers.spec.ts` | Register 0042 |
| Schema | `apps/api/src/db/schema.ts` | `ApplicationAddedFactTable`; new columns on `ApplicationTable` and `TailoredDocumentTable`; `BlockedClaimCause` |
| Config | `apps/api/src/config/env.ts` | `ADDED_FACTS_ENABLED` |
| Module (new) | `apps/api/src/added-facts/added-facts.module.ts`, `.controller.ts`, `.service.ts`, `.repository.ts` | CRUD, profile-save orchestration, confirm; imports `CareerProfileModule` |
| Module (new) | `apps/api/src/added-facts/added-facts-rules.ts` | Text rules, aspiration list, limits, `addedFactsEditable`, gap membership, live gap list |
| Module (new) | `apps/api/src/added-facts/application-match.ts` | Pure Application Match and lift |
| Module (new) | `apps/api/src/added-facts/added-facts-gate.ts` | Pure stale and confirmation gate used by submission |
| Module (new) | `apps/api/src/added-facts/*.spec.ts` | Unit specs for each of the above |
| Documents | `apps/api/src/documents/added-fact-ids.ts` | New: prefixes, `isSkillOnlyId`, `isAddedId`, id builders |
| Documents | `apps/api/src/documents/added-fact-claims.ts` | New: placement check, hedge check, `stripMisplacedSkillOnly` |
| Documents | `apps/api/src/documents/keyword-match.ts` | New: moved `gapWords`, `keywordInWords`, `singular`, exported `keywordNamed` |
| Documents | `apps/api/src/documents/document-claims.ts` | Import moved matcher; two early checks in `checkLine`; `HardFailCode` gains `skill_only_in_bullet`, `added_fact_hedge` |
| Documents | `apps/api/src/documents/document-generation.ts` | `addedFacts` prompt option and lines, `aliasAddedFacts`, `<added_facts>` block, `AtsTarget` over added facts |
| Documents | `apps/api/src/documents/documents.service.ts` | `generate` per the generation section; `detail()` adds `addedFacts` and `documentsStale`; flag |
| Documents | `apps/api/src/documents/documents.repository.ts` | Read added facts and version; `recordDocuments` CAS and snapshot; `requeueAtsHeld` skips stale |
| Documents | `apps/api/src/documents/blocked-claim.ts` | `causeOf` maps the new hard fails |
| Documents | `apps/api/src/documents/documents.module.ts` | Import `AddedFactsModule` |
| Documents specs | `apps/api/src/documents/document-claims.spec.ts`, `document-generation.spec.ts`, new `added-fact-claims.spec.ts`, new `qa-feat-0017-*.spec.ts` | Add cases; existing cases and `realistic-lines.spec.ts` unchanged |
| Career Profile | `apps/api/src/career-profile/career-profile.service.ts`, `draft-append.ts` (new), `career-profile.module.ts`, spec | `addFactsToDraft`, `appendFactsToSections`; export service |
| Submission | `apps/api/src/submission/submission.repository.ts` | `dropDetail` and `dropOf` call the gate; read live inputs under the share lock |
| Submission | `apps/api/src/submission/submission-state.service.ts` | `queue`, `makeSample`, `approveSample` early refusals; `confirm` entry |
| Submission | `apps/api/src/submission/sample.repository.ts` | Only if BLOCKER 1 resolves to widening; otherwise no change |
| Submission | `apps/api/src/submission/submission.module.ts` | Import `AddedFactsModule` |
| Records | `apps/api/src/records/details-deletion.ts` (+ spec) | Delete rows, null columns |
| Notification | `apps/api/src/notification/email-content.ts` (+ spec) | Confirmed email lists cited added facts (BLOCKER 3) |
| Outreach | `apps/api/src/outreach/outreach-source-guard.spec.ts` | No change; must stay green (PRD 8.1) |
| App wiring | `apps/api/src/app.module.ts` | Register `AddedFactsModule` |
| Integration | `apps/api/test/added-facts.int-spec.ts` (new), `row-level-security.int-spec.ts`, `retention.int-spec.ts`, `documents.int-spec.ts` | RLS, delete, stale, queue gate, concurrency |
| Web entity | `apps/web/src/entities/application/api/added-facts-repository.ts` (new), `application-repository.ts`, `model/application.ts`, `model/added-facts.ts` (new), `model/copy.ts` | Calls, types, copy ids (Copywriter owns text) |
| Web component | `apps/web/src/components/application-record/ui/ats-score-card.tsx` | Tickable gap items, secondary profile link |
| Web component | `apps/web/src/components/application-record/ui/added-facts-block.tsx`, `added-fact-form.tsx`, `gap-term-ticks.tsx`, `match-with-facts.tsx` (new) | Block, forms, both Match numbers, stale notice, frozen read-only |
| Web component | `apps/web/src/components/application-record/ui/document-blocked-alert.tsx` | "Add a fact about {term}" for `unsupported_terms` only; new cause card |
| Web page | `apps/web/src/pages/application-detail/ui/*` | Mount the block; "Submit with your added skills" action |
| Web page | `apps/web/src/pages/sample-review/ui/*` | "Added facts used" list (not "strong only") |
| Web mocks | the MSW handlers that mock `/v1/applications` (grep for override mocks) | New endpoints and view |
| Docs | `docs/adr/0017-application-scoped-added-facts.md` (new) | ADR: second claim source, kind in id, placement rule, counter |
| Docs | `CONTEXT.md`, `docs/api-contract.md` | Lead applies the PRD amendments; API contract role writes the contract |
| Ops | `docs/ops/deploy.md` | `ADDED_FACTS_ENABLED` and order |

## Test hooks for QA (maps to PRD 10)

`checkLine` cases by id prefix (10.2 to 10.5); `application-match.ts` table tests including the "Figma never covers an unrelated responsibility" case (OD-12) and a lift that the technology criterion refuses; `addedFactsEditable` truth table over every `submission_state` and `sample_state`; counter and confirmation voiding through the service; `recordDocuments` CAS; `deleteDetailsLocked` removes the rows; prompt byte-identity with the flag off or with no added facts; RLS isolation on the new table.

## Deploy order

1. Migration 0042 (additive: new table, defaulted columns, widened check). Existing documents read as version 0 against version 0, so nothing is stale after it.
2. api and worker together (the worker runs the same submission repository code, so the gate must be in both), with `ADDED_FACTS_ENABLED` unset. Verify the existing documents and submission suites against production-like data.
3. web (it parses strict schemas, so it ships after the api and in the same release train).
4. Set `ADDED_FACTS_ENABLED=1` for the owner. Rollback is the flag first. Rolling back the api build while added facts exist leaves them inert, but an old build would not enforce the stale or confirmation gate for an Override Application; turn the flag off and clear confirmations before any code rollback.

## Public routes changed

`no`. Every new route is under authenticated `/v1/applications/:id/...`; the Application page is behind auth and is not crawled. No public route, rendering mode, metadata or crawl configuration changes. SEO is not triggered. Copywriter is triggered (new strings on the Application page, blocked-alert action and cause card, stale notice, Match lines, Affirmation, errors).

## Flags for the Product Manager

**BLOCKER[product-manager] 1: PRD 7.9 (Activation Gate sample) cannot occur under the rules the PRD keeps.** A lifted Application is on a posting that is not `ranked`, so it exists only through an Override (or a ranked posting re-decided weak), and Overrides and non-ranked postings are never samples (AA-3.1 and D4; enforced in `makeSample`, `SampleRepository.candidates`, `approvalRefusal`). A sample on a ranked posting is already strong on the Career Profile alone. Choose: (a) recommended, 7.9 becomes "an Application whose documents cite added facts may be a sample like any other and the review screen lists those facts", with no "strong only with added facts" label; or (b) allow confirmed lifted Applications as samples, which changes the Override and sample rules (non-goal).

**BLOCKER[product-manager] 2: PRD 7.6 premise.** "Skipped for weak Match, not queued until the tap" is already true: the Application exists only after an Override acknowledgement and is queued only by a Candidate tap. This design makes the tap the confirm for a lifted Application (one request that records the confirmation and queues) and refuses the plain queue action for it. Confirm that a lifted Override Application needs the added-facts confirmation on top of its existing acknowledgement.

**BLOCKER[product-manager] 3: PRD 9.3 and 9.5 contradict.** 9.3 says added facts are not in email text; 9.5 says the Confirmed Submission email lists them. This design follows 9.5 for the Confirmed email only (the Candidate's own text, sent to them) and keeps added facts out of the daily summary, every other email and every log. Confirm.

**NOTE 1 (not blocking): one-liner Match cover is deterministic.** PRD 7.2 says one-liners count like profile facts "when the covering rule says it does"; that rule is a model call, which PRD 7.1 forbids here. This design uses a conservative stem-overlap rule (above), which under-counts versus the model and can only fail to lift. If the owner finds it too strict, the later option is an owner-approved single AI call; not in this release.

**NOTE 2 (not blocking): PRD 6.2's clause on approved skills-section facts is unenforceable** without changing validator decisions for profile facts (AC 10.1). Drop the clause.

**NOTE 3 (not blocking): PRD 5.3 "blocked".** At validator level the rule blocks. In the pipeline, a model slip is first repaired by removing the skill-only citation (and dropping an emptied line), with the block as the backstop, as the existing hard fails are repaired before they block.

## TL;DR for downstream agents

Added facts live in one new Candidate table, `application_added_fact`, scoped to an Application, with a monotonic `added_facts_version` on the Application that documents record when generated and the one-tap confirmation records when given. Equality of those counters is the whole of "stale" and "confirmed set". In generation, added facts get aliases after the profile's, appear in a delimited `<added_facts>` block, and enter the validator map with in-memory ids `added:s:`/`added:o:` that carry the kind, so `checkLine` enforces on every line, with no new parameter, that a skill-only fact is cited only by a Skills line or by a letter paragraph that cites skill-only facts only (hard fail `skill_only_in_bullet`, no judge can release it), while a one-liner is appended to its picked role's section so its bullet prints under that role and is claim-checked against that role's heading. A deterministic strip repairs misplaced citations before the backstop blocks. Application Match is a pure live recompute from the posting's stored items plus added facts: a skill-only fact covers only a requirement that names it, a one-liner covers by a conservative stem-overlap, and a "lift" needs the same `matchVerdict` and `decideJobCriteria` the evaluator uses. The locked submit-time check in `SubmissionRepository.dropDetail` is the enforcement point for stale documents, unconfirmed lifts and the confirmed-lift basis; `queue()`, `confirm` and mutations repeat it early. Save-to-profile appends to a draft after the fact's own transaction, never approving anything. The whole feature is behind `ADDED_FACTS_ENABLED`, off until the owner flips it, and the prompt is byte-identical with it off. Engineer: build behind the flag, keep `document-claims.spec.ts` and `realistic-lines.spec.ts` unchanged, move the keyword matcher without changing it. DevOps: migration first, then api and worker together, then web. Security: the surfaces are the fact text, the id namespace and the placement rule; check forged ids, kind switching, the generation race and `confirm` replay. Public routes changed: no. Open items for the owner are BLOCKER 1 to 3 above.
