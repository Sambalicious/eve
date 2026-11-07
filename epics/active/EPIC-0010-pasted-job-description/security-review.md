# EPIC-0010 Security candidate review (step 7)

Run `epic-0010-c`, task `security`, check `security-review`. Mode: candidate pass. I did not write the threat model or any product code.

- **Candidate:** `083748bdb61e8f9d11c1c1d93c4228928ac1522f`. Product diff reviewed: `git diff 1f716c85 083748bd -- apps packages` (115 files). Worktree `epic-0010-qag2` at `183217d7` = candidate + QA gate report + 3 gate tests (no product change).
- **Inputs:** `threat-model.md` (C-01..C-48), `api-contract.r1.md` (error table, queue/sample rules), `CURRENT.md`, QA evidence `test-plan.r1.md` (PASS; integration 4622/4622, e2e 501 pass). DevOps was skipped by scope, so there is no DevOps config to review.
- **Tests I ran myself on the candidate** (testcontainers on random ports, no change to the live `eve-*` stack; ryuk removes the containers):
  - `qa-epic-0010-{isolation,manual-only,safety,gate-gaps}` and `pasted-description-migration`: 5 files, **64/64 pass**.
  - `qa-epic-0010-{paste-outcomes,paste-validation,lifecycle,documents,email,gate-r1}`, `pasted-description` and `row-level-security`: 8 files, **213/213 pass**.

## Verdict

**PASS WITH NOTES.** No blocking findings. All 48 threat-model checks pass. Seven of them (C-24, C-28, C-30, C-36, C-38, C-39, C-47) pass with a note, explained below.

### Threat model

| Actor | Attack vector | Potential impact | Likelihood |
|---|---|---|---|
| Malicious invited Candidate | Reads another Candidate's private posting by id, through a list, or through a raw-SQL join | Another Candidate's pasted text and job targets leak | Low: forced RLS, verified; every route joins the caller's hold |
| Malicious invited Candidate | Gets typed text written onto a shared `job_posting` row | Injection and integrity damage for every holder of that row | Low: the only `job_posting` UPDATE on the paste path is pinned to the owner; shared rows are only deleted, and only when no one else holds them |
| Hostile job-description author | Prompt injection in pasted text or typed names | Wrong decision or claims in the Candidate's own documents | Medium input, Low impact: prompts unchanged; deterministic rules and claim validation verified with an obeying stub |
| Candidate or bug | A pasted Application gets queued, sampled, approved, claimed or overridden | Eve submits to an unknown host | Low: DB CHECK plus four code refusals verified |
| Malicious Candidate | Floods distinct pastes | Spend up to the ceiling; evaluation slots starved | Medium: accepted POST-LAUNCH (no per-Candidate rate limit) |

### Threat-model checks

| Check | Result | Evidence |
|---|---|---|
| C-01 policy text, `for all`, force RLS, created last | PASS (as specified; see SEC-R-06: the specified text itself lacks the 0022 binding) | `apps/api/src/db/migrations/0031-pasted-description.ts:61-65`: enable + force + `job_posting_owner for all`, with `using` = `with check` = `owner_candidate_id is null or owner_candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid`. Only `recordSchemaMarker` runs after it. |
| C-02 RLS flags, no BYPASSRLS, cross-scope 0 rows | PASS | `qa-epic-0010-isolation.int-spec.ts:77-95` (my run: pass); `pasted-description-migration.int-spec.ts:72-97`. |
| C-03 HTTP as B with A's id → 404; B's lists clean | PASS | `qa-epic-0010-isolation.int-spec.ts:96-135` (job-postings, applications, download, queue, sample, approve). `findPosting`/`findByUrl` join the caller's hold (`discovery.repository.ts:258-281`). |
| C-04 same LinkedIn link, different text | PASS | `qa-epic-0010-isolation.int-spec.ts:137`. |
| C-05 owner-pinned UPDATE; none on attach or employer_page_used | PASS | `pasted-description-store.ts:124-130`: the only `job_posting` UPDATE, with `id`, `owner_candidate_id` and `origin='pasted_description'`. Attach (`:104-109`) inserts a private row, deletes the caller's hold and deletes the shared row in an FK savepoint; it never updates it. `employer_page_used` stores ATS data only (`discovery.service.ts:286-291`, `discovery-pipeline.ts:164-168`). |
| C-06 shared row byte-identical after A's attach | PASS | `qa-epic-0010-isolation.int-spec.ts:183`. |
| C-07 typed "INJECTED" title does not reach the shared ATS row | PASS | `qa-epic-0010-paste-outcomes.int-spec.ts:184,192`. |
| C-08 evaluating a private row leaves shared rows unchanged | PASS | `qa-epic-0010-isolation.int-spec.ts:216`. The evaluator updates by the evaluated id only (`discovery.repository.ts:617-621`). |
| C-09 no `forShared`/installation path needs private rows | PASS | Every `forShared` use reads or writes only `control_state`, spend or sender rows (`retention-runner.ts:205`, `model-gateway.ts:170`, `spend-ledger.ts`, `controls.service.ts`, `notification.repository.ts:192`). `forInstallation` touches only access-request tables. Background Candidate work runs `asOperator` or in `CandidateJobRunner` scope. See QA note 2 below. |
| C-10 pause release reaches a pasted row (real DB) | PASS | `qa-epic-0010-safety.int-spec.ts:274` (SAFE:166), `qa-epic-0010-gate-r1.int-spec.ts:80`. |
| C-11 job payload is ids only | PASS | `discovery-jobs.ts:117`: `sendForCandidate(EVALUATE_POSTING, candidateId, { postingId })`. The paste route evaluates in-process by id (`discovery.service.ts:330-339`). |
| C-12 no prompt, limit, `neutral()` or ModelGateway change | PASS | The diff contains no change to `posting-extraction.ts`, `document-generation.ts` or `apps/api/src/ai/`. |
| C-13 injection with an obeying stub | PASS | `qa-epic-0010-safety.int-spec.ts:97-215` (SAFE:46/55/65/74/84/92): all pass. |
| C-14 exactly one `<posting>` frame | PASS | `qa-epic-0010-gate-gaps.int-spec.ts:98` (EV:66). |
| C-15 typed title cannot add a claim | PASS | `qa-epic-0010-documents.int-spec.ts:161` (DOC:136). |
| C-16 unverified keyword dropped; claim validation | PASS | `qa-epic-0010-documents.int-spec.ts:99,118,173` (DOC:116/122/155). |
| C-17 manual-only check under the row lock, before any write | PASS | `submission-state.service.ts:138-139` (sample, after `not_found`/`posting_hidden`), `:169-170` (approve, before any write), `:211-212` (queue, before state checks), `submission.repository.ts:195-196` (claim → `not_claimable`). `manualOnly` (`submission.repository.ts:491-495`) is true for a `pasted:` requisition or a manual `apply_mode`. |
| C-18 the three routes → 409 and nothing changes | PASS | `qa-epic-0010-manual-only.int-spec.ts:138-180`; `pasted-description.int-spec.ts:448`. |
| C-19 DB refuses `apply_mode='automatic'` | PASS | `0031:56` CHECK; `qa-epic-0010-manual-only.int-spec.ts:181`. |
| C-20 claim refuses a queued fixture | PASS | `pasted-description.int-spec.ts:448` (MO:29/46/60 including the worker claim); `qa-epic-0010-lifecycle.int-spec.ts:74`. |
| C-21 acknowledgement → `override_not_allowed`, no row | PASS | `documents.repository.ts:160-172` (`createPasted` refuses before any read or write); `qa-epic-0010-manual-only.int-spec.ts:106`. |
| C-22 strict schema with four caps; body limit unchanged | PASS | `packages/contracts/src/discovery.ts`: `pasteJobLinkRequestSchema` is `.strict()` with url 2048, description 65,536, title 1,000, company 1,000. `create-http-app.ts` is not in the diff. |
| C-23 size bounds; NUL flood is fast | PASS | `qa-epic-0010-paste-validation.int-spec.ts:95-182` (C-23 at :172). |
| C-24 ceiling before each paid call | PASS (note) | `SpendLedger` is unchanged. SAFE:131/142/92(3) pass (`qa-epic-0010-safety.int-spec.ts:204,246,259`). The 5-concurrent-pastes variant is not tested separately: N1. |
| C-25 no ReDoS | PASS | The regexes are `DESCRIPTION_STRIPPED` (one character class), `\r\n?`, `NAME_NON_PRINTING` (one alternation, no quantifier nesting) and `\s+`. All are linear. |
| C-26 no HTML sinks on posting text | PASS | No `dangerouslySetInnerHTML`, `innerHTML`, Markdown or linkify in the web diff. `posting-text.tsx` renders `{text}` in a `<p>` with `whitespace-pre-line`. New `href`s are all API-checked URLs, guarded for null. |
| C-27 markup renders as literal text | PASS | `apps/web/src/app/__tests__/pasted-description-records.test.tsx:115-123` (`<script>`, `<b>`, Markdown are literal; no element created). |
| C-28 `apply_url` is the checked link | PASS (note) | `discovery.service.ts:279-281`: `raw: check.url` from `checkPastedLink`, stored at `pasted-description-store.ts:182`. Test `qa-epic-0010-paste-outcomes.int-spec.ts:107`. The field name `raw` is misleading: N6. |
| C-29 control/bidi stripping; `\r\n` → `\n`; title bidi → space | PASS | `qa-epic-0010-paste-validation.int-spec.ts:343-355`. |
| C-30 filename has no quote or semicolon | PASS (code) | `documents.service.ts:536-542`: `safe()` keeps ASCII only and strips `"\/:*?<>|;`. There is no dedicated hostile-company test: N1. |
| C-31 no new log carries text, title, company or body | PASS | The three new log lines log `error.name`, or `{event, postingId, outcome}` (`discovery-pipeline.ts:157`, `discovery.service.ts:298,334`). |
| C-32 marker absent from logs and emails | PASS | `qa-epic-0010-gate-gaps.int-spec.ts:38-95`; `qa-epic-0010-email.int-spec.ts:72`; `qa-epic-0010-gate-r1.int-spec.ts:99`. |
| C-33 422 bodies echo no submitted value | PASS | `pasteFieldErrorSchema` is `{field, position:null, problem}` strict; `qa-epic-0010-paste-validation.int-spec.ts:259`. |
| C-34 `paste_fingerprint`/`owner_candidate_id` never returned | PASS | Absent from every contract schema. `CandidatePostingView` omits both (`job-postings-query.ts:56`), and the summary builder maps fields one by one (`discovery.service.ts:429-440`). |
| C-35 `pg_advisory_xact_lock` on (Candidate, key), before the find | PASS | `pasted-description-store.ts:72` (first statement after scope binding; key = `sha256(eve/paste/<candidate>/<key>)`). Session advisory functions are refused by `db/scoped-statement.ts:121-122`. |
| C-36 races: one row, one evaluation, never 5xx | PASS (note) | `qa-epic-0010-paste-outcomes.int-spec.ts:452,468,483` (10 parallel identical, link race, attach race). Replace vs create serialises by code: create holds the posting row FOR SHARE (`documents.repository.ts:166-171`); replace holds it FOR UPDATE and checks for an Application again (`pasted-description-store.ts:113-123`). There is no explicit parallel replace + create test: N1. |
| C-37 no stale verdict after a replace | PASS | Replace is refused while `checking` (`pasted-description-store.ts:100,121`). `moveToChecking` precedes `findPosting` (`posting-evaluator.ts:80-83`). The verdict write requires `status='checking'` (`discovery.repository.ts:648`). |
| C-38 recovery of a row stuck in `checking` | NOTE (Medium, non-blocking per the model) | Nothing recovers it. `checkAgain` claims only `evaluation_failed`/`not_checked` (`discovery.repository.ts:345`), and the paste route evaluates in-process (`discovery.service.ts:330`). An api restart mid-evaluation leaves the pasted row `checking`: re-paste returns `409 posting_still_checking` and create returns `not_eligible` indefinitely. Same as pasted links today. See SEC-R-02. |
| C-39 no fetch of pasted hosts | PASS (note) | Lookup only when `locateAts` is non-null and the caller holds no posting for the link (`discovery.service.ts:284-285`). Tests: `qa-epic-0010-paste-outcomes.int-spec.ts:95-131` (LinkedIn, Google, Greenhouse look-alike `boards.greenhouse.io.evil.com`, non-ATS) and `pasted-description.int-spec.ts:176`. These tests assert on the injected `BoardHttp` fake, not a socket-level `disableNetConnect`: N1. |
| C-40 URN produced once and mapped to null everywhere | PASS | Produced only at `pasted-description-store.ts:175`. `publicLink` is used in the posting summary/detail (`discovery.service.ts:434,437`), `summaryOf` (ApplicationSummary, submissions, samples: `documents.service.ts:462`) and minimal records (`records.service.ts:116`). Emails link to `/applications/{id}` only. |
| C-41 BoardHttp allowlist and `locateAts` unchanged | PASS | `board-http.ts` and `application-url.ts` are not in the diff. `ats-lookup.ts` only adds the pure `hasJobBody`. |
| C-42 no `pasted:` requisition in the filename | PASS | `documents.service.ts:545`; unit test `pasted-description-store.spec.ts` (DOC:85). |
| C-43 no `@Public`; guard unchanged | PASS | The `discovery.controller.ts` diff changes only the parser. `apps/api/src/auth/` is not in the diff. |
| C-44 401/403 before the body | PASS | `qa-epic-0010-paste-validation.int-spec.ts:71-93`. |
| C-45 extra keys → 400 | PASS | `.strict()` schema; `qa-epic-0010-paste-validation.int-spec.ts:95-115`. |
| C-46 deletion lifecycle (resolved: PD-6.5 parity, removed on clearing the minimal record) | PASS | `records.service.ts:132-142` → `deleteUnheldPosting`; `qa-epic-0010-lifecycle.int-spec.ts:214` (SAFE:244). The threat-model architect blocker was resolved by Gherkin r1 and contract r1 (`CURRENT.md:32`). |
| C-47 down → up | PASS (note) | `pasted-description-migration.int-spec.ts:98` (rows kept, `pasted_link`, `manual`; up again succeeds). After re-up, former pasted rows stay shared `pasted_link` (owner null); the test does not assert this. Accepted by ADR 0013. |
| C-48 no duplicate oracle | PASS | Both partial unique indexes lead with `owner_candidate_id` (`0031:58-59`), the lock key includes the Candidate, and `heldForLink`/`findByUrl` read the caller's holds only. Tests: `qa-epic-0010-isolation.int-spec.ts:165,173`. |

### Vulnerability findings

| ID | Severity | Component | Description | Recommended fix |
|---|---|---|---|---|
| SEC-R-01 | Low | `apps/api/src/discovery/sources/ats-lookup.ts:44-49` `hasJobBody` (QA note 1) | The title header is dropped only when line 1 equals the whole trimmed title. If an ATS title contains a newline, its second line survives, so a posting with an empty description counts as "readable". The Candidate's description is then discarded (`employer_page_used`), and later re-pastes also return `employer_page_used`. Only the employer can trigger this, through their own ATS title. Impact is one Candidate's availability; no exposure or integrity loss. | Judge the body from the source fields rather than the composed text: have the readers expose the description body, or strip a `text.startsWith(title)` prefix, or collapse whitespace in the title when composing `text`. Add a unit case for a title with `\n`. |
| SEC-R-02 | Medium (availability) | Pasted rows left in `checking` (C-38, carried over from SEC-PD-05) | No sweep or restart recovery. A pasted posting caught by an api restart cannot be re-pasted (`409 posting_still_checking`) or turned into an Application, with no way out for the Candidate. Pre-existing for pasted links. | POST-LAUNCH: on api start (or in the spend tick), move this process's `checking` rows older than N minutes to `evaluation_failed` so that Check again can pick them up. |
| SEC-R-03 | Low | `manualOnly`, `isPastedRequisition` (`submission.repository.ts:492`, `documents.service.ts:445-447`) | "Pasted" is inferred from the `pasted:` requisition prefix. A shared posting whose external requisition id happens to start with `pasted:` would be treated as pasted: manual-only, override null, requisition left out of the filename. This fails closed, with no exposure. | Optional: derive `pastedDescription` from the posting origin, or reject `pasted:`-prefixed requisitions at ingest. |
| SEC-R-04 | Medium (accepted) | Paste route | No per-Candidate rate limit (SEC-PD-03): distinct pastes each cost one evaluation, bounded by the spend ceilings. | Accepted POST-LAUNCH by the architecture. Unchanged. |
| SEC-R-06 | Medium (defence in depth; non-blocking) | `0031-pasted-description.ts:41,61-65` `job_posting_owner` policy (code review CR-02) | The policy omits the 0022 `bound_candidate()` conjunct that every Candidate policy carries, so re-pointing `eve.candidate_id` inside a transaction (or setting it on an unbound connection) would reveal another Candidate's private postings. It is mitigated today by ScopeGuard, the statement refusals and the absence of raw SQL. | Add `owner_candidate_id = (select public.bound_candidate()) and` to both clauses (amend 0031 before merge, or ship 0032), and add a binding test. Owner: architect, then backend-engineer. See the ruling above. |
| SEC-R-05 | Low (accepted) | `normalisePastedDescription` | LRM/RLM/ALM, zero-width and U+2028/2029 are kept in descriptions (SEC-PD-04). Typed names do strip `\p{Cf}`. Spoofing affects only the Candidate's own view. | Optional, as in the threat model. |

### Rulings requested by the orchestrator (code review CR-02, CR-01)

**CR-02: the `job_posting_owner` policy skips the 0022 `bound_candidate()` check. Ruling: valid finding (SEC-R-06), Medium, non-blocking for this verdict; fix before merge is recommended. Owner: architect (the policy text in architecture.r1 and threat-model C-01 is wrong), then backend-engineer (migration).**

- **What is true:**
  - Since 0022, every `<table>_candidate` policy admits a row only when `candidate_id = (select public.bound_candidate()) AND candidate_id = eve.candidate_id`. So re-pointing the setting inside a transaction can only narrow visibility (F-SEC-10; `0022-candidate-binding.ts:24-26`, copied by `0024:35-51`).
  - `0031:41,61-65` keys only on `current_setting('eve.candidate_id')`. Suppose any statement inside Candidate A's transaction ran `set_config('eve.candidate_id', '<B>', true)`, or any connection outside `TenantDatabase` set the GUC without `bind_candidate`. Then B's private `job_posting` rows would satisfy the policy. That exposes pasted text and typed names, the most sensitive new data. B's `candidate_posting`, Eligibility and Match rows stay hidden.
  - This was a gap in the threat model: C-01 prescribed this exact text, and I hold that check to the stronger 0022 standard.
- **Why it does not block:**
  - Exploitation needs attacker-controlled SQL running as the runtime role. No such path exists: Kysely parameterises everything, the `no-raw-sql` lint applies, and `scoped-statement.ts` refuses session-level `set_config` and dynamic SQL.
  - The independent `ScopeGuard` (`tenant-database.ts:89ff`, `READ_KEY` at `:60`) re-reads `eve.candidate_id` after every scoped statement and before commit. On a mismatch it withholds that statement's rows, fails the scope and rolls back. So even a single-statement `set_config` + `select` cannot return B's rows through the API.
  - The only app code that re-points the setting, `operatorStepWithin`, binds the Operator. Clearing the setting hides private rows, which fails closed.
  - What remains is defence in depth against a future SQL-injection-class bug, or a non-`TenantDatabase` connection setting the GUC. That is a real weakening of an established invariant for Candidate-private data, but there is no present exploit.
- **Required correction (recommended before merge; cheap):**
  - 0031 is not yet on main. Prefer amending it before merge; otherwise ship a follow-up 0032.
  - Policy, for both `using` and `with check`: `owner_candidate_id is null or (owner_candidate_id = (select public.bound_candidate()) and owner_candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid)`.
  - Extend `qa-epic-0010-isolation` C-02: inside A's bound transaction (raw, unguarded connection), `set_config('eve.candidate_id', B, true)` and then select B's private row → 0 rows. Also check that an unbound transaction with the GUC set to B sees 0 private rows.
  - Confirm that `down`/migrations still run unscoped (the policy is dropped first in `down`).
- **If the owner defers it:** record it as a known risk in ADR 0013 and keep it on the POST-LAUNCH list. Do not raise it as a new blocker.

**CR-01: `hasJobBody` and multi-line titles or locations. Ruling: no meaningful security angle; Low availability only (same as SEC-R-01).**

- The trigger is employer-controlled ATS data (the title or `Location:` line contains `\n`, and the body is empty). The effect is that one Candidate's own paste is discarded in favour of the employer page (`employer_page_used`), and re-pastes keep landing there.
- Nothing crosses tenants or exposes data:
  - The shared row stores only ATS-sourced fields; no typed text is written (C-07 holds).
  - No new outbound request: the lookup is the same allowlisted ATS call.
  - No spend beyond one normal evaluation.
- A hostile employer can already put any content on their own posting, so this gives no extra leverage. Backend-engineer optional fix as in SEC-R-01 (cover the location line too: judge the body from the reader's description field, not the composed text).

### Authentication and authorization review

- **Sessions:** the `__Host-` session cookie and the global `AuthGuard` are unchanged. CSRF is checked before body parsing (C-44 tests). The paste route has no `@Public`/`@PublicWrite`.
- **Credentials:** none added.
- **Authorization:** three layers are verified.
  - The Candidate id comes only from the session scope (the strict body has no id fields).
  - Every read joins the caller's `candidate_posting` hold.
  - New forced RLS on `job_posting`, with the exact policy.
- **Where RLS does not protect:** writes to shared rows. Here the code predicates hold. There is one owner-pinned UPDATE, and shared rows are only deleted under an FK savepoint, which refuses while any other Candidate holds the row or has an Application on it.
- **Bypass points checked:** by-id reads, the raw-SQL joins (`heldForLink`, preferences/job-criteria effects, `checkAgain`), and the shared and installation scopes.
- **Elevated flows:** none new. Operator background jobs run in the Operator's own Candidate scope (`asOperator`) and see only the Operator's private rows. The backup role keeps `BYPASSRLS`, as for all Candidate data.
- **QA note 2 (forced RLS hides pasted rows outside a Candidate scope):** this is intended and fails closed.
  - `forInstallation` holds no Candidate rows by design.
  - Every `forShared` use touches only control, spend or sender rows.
  - All work that must reach a pasted row (evaluation, pause release, notifications, retention, clearing) runs in the owner's scope; this is verified by SAFE:166/268/244 on a real DB.
  - A future installation-scope job that needs posting text would silently see only shared rows. Document this in the RLS test inventory, as `row-level-security.int-spec.ts` now classifies `job_posting`.

### Secrets and credentials review

No new secret, environment key, token or outbound host appears in the diff. The AI key and board access go through the unchanged `ModelGateway` and `BoardHttp`. Acceptable.

### Dependency and supply chain risks

The product diff changes no `package.json` or `pnpm-lock.yaml`. No Markdown, sanitiser or linkify package was added. None.

### Data handling and privacy

- **New data:**
  - Pasted descriptions: up to 30,000 characters, which may hold recruiter contact details or salary.
  - Typed title and company.
  - A sha256 fingerprint.
  - Derived keywords, Eligibility and Match.
- **Where it lives:**
  - Candidate-owned `job_posting` rows behind forced RLS.
  - `eligibility_result` and `match_evidence`.
  - Generated documents.
  - Requests to the AI provider (existing processor).
  - Backups.
- **Who can access it:** the owner, through the API, and the backup role. Other Candidates and the Operator's product views cannot.
- **Not stored:** anything on a refusal, and the description when the employer's ATS page wins.
- **Lifecycle:** kept while held; removed with its Eligibility and Match when the minimal record is cleared (PD-6.5 parity, verified).
- **Never in:** logs, emails, job payloads or error bodies (marker tests).
- **Most harmful leak:** another Candidate's text together with their targets. That path is closed (C-01..C-04, C-48).

### Security checklist

- [x] TLS: unchanged.
- [x] Secrets in env vars: none added.
- [x] Dependency scanning: lockfile unchanged.
- [x] Input validation: strict schema with caps, normaliser, 200–30,000 bound, names ≤ 200 refused rather than cut.
- [ ] Rate limiting per Candidate: not present (accepted POST-LAUNCH). The spend ceiling is enforced before every paid call.
- [x] Logging: no text, title, company or body is logged (marker tests pass).
- [x] Backups: unchanged.
- [x] Access control: forced RLS with the exact policy; cross-Candidate tests pass.
- [x] Shared-row integrity: owner-pinned updates; shared rows are unchanged by pastes.
- [x] Manual-only: enforced by the DB CHECK plus queue, sample, approve, claim and the override refusal.
- [x] No fetch of pasted hosts; the URN never leaves the API.
- [x] Plain-text rendering only.
- [x] Re-paste races: transaction-scoped lock, never 5xx.
- [x] Deletion lifecycle matches the resolved design.
- [ ] Recovery of rows stuck in `checking`: missing (SEC-R-02, POST-LAUNCH).

### Overall risk rating

**Low to Medium (Medium only for accepted availability and spend items).** The isolation design holds in the code: forced RLS with the exact policy, a hold join on every route, one owner-pinned write and FK-guarded deletes. Tests on a real Postgres confirm that no Candidate reads another's pasted posting and that no paste changes a shared row. Manual-only is enforced at the database and at all four submission entry points. Injected instructions were tested with a model stub that obeys them and changed nothing. What remains is availability (stuck `checking`, no rate limit), already accepted for POST-LAUNCH, plus two Low edge cases.

### Non-blocking notes

- **N1 (test-evidence gaps, covered by code inspection):** C-24 has no 5-concurrent near-ceiling test; C-30 has no hostile-company filename test; C-36 has no explicit parallel replace + create test; C-39 asserts on the injected `BoardHttp` fake rather than a socket-level `disableNetConnect`. QA can add these if wanted. They do not block.
- **N2:** `manual_application_only` now applies to every manual-mode Application (for example LinkedIn pasted links), not only pasted ones. This matches contract r1 (`api-contract.r1.md:61,262`) and tightens security; noted for code review as a behaviour change for existing manual Applications.
- **N3:** a link sent with a description whose ATS link the caller does not hold triggers a lookup even if another Candidate already holds a readable shared row. This is the PD-1.6 allowlisted lookup, and there is no oracle (`findByUrl` is hold-scoped).
- **N4:** after a `down`/`up` cycle, former private rows remain shared `pasted_link` rows. Readable only through a hold; accepted by ADR 0013.
- **N5:** the test runs logged `MaxListenersExceededWarning` (TLSSocket `secureConnect`) from the test harness; no product impact seen.
- **N6:** `PastedDescriptionInput.link.raw` is the checked URL, not the raw request string. Renaming it (for example to `checked`) would prevent a future misuse.

### Cost reporting

Mode `reporting_only`. Estimate unavailable for this role (no pricing or token telemetry supplied). Actual cost unavailable.

### Blockers

None.

### TL;DR for the engineering manager

Pasted descriptions are safely private. Forced row-level security on `job_posting` uses the exact policy from the threat model, and every route also requires the caller's hold. Real-database tests show another Candidate gets 404 everywhere and that no paste ever changes a shared posting. Pasted Applications cannot be queued, sampled, approved, claimed or overridden: there is a database CHECK plus four code refusals. Injected instructions in pasted text change no decision, score or document claim, tested with a model stub that obeys them. Nothing pasted reaches logs, emails or job payloads. All 48 threat-model checks pass, and I re-ran 277 of the EPIC-0010 integration tests on the candidate, all green. Verdict: **PASS WITH NOTES**, no blockers. Follow-ups:
- Medium, POST-LAUNCH: recover pasted rows stuck in `checking` after an api restart.
- Low: harden `hasJobBody` against ATS titles that contain newlines.
- Low: optionally derive "pasted" from the origin instead of the requisition prefix.
- Medium, recommended before merge: add the 0022 `bound_candidate()` check to the `job_posting` RLS policy (CR-02 / SEC-R-06). It is defence in depth; today's ScopeGuard already blocks the exploit path.
