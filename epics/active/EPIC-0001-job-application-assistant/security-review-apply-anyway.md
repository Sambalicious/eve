# Security review: apply anyway (candidate pass)

- **Candidate:** commit `c24d4f1` on `main` (PR #55, merge of `b8ddf5b` and `1df4775`). The diff is `git diff d21e81c c24d4f1`.
- **Contract:** `api-contract.md` v1.23.0.
- **Threat model reused:** the slice 5 submission checks (SEC-014, SEC-017, SEC-503, CHK-33), EPIC-0004 `security-review.r1.md` (SEC-003), and EPIC-0006 visibility (AC-3.9). This change had no threat-model pass of its own, so this review adds one. The session that wrote this review wrote no threat model for the change.
- **Evidence:** I read the code at `c24d4f1` with `git show` and ran no tests, as instructed. Execution evidence comes from the coordinator: the API suite passed except 13 tests in `qa-stack-feed-migration.int-spec.ts`, which fail on migration order, not on security. Playwright passed 276/276 and the image smoke test passed. I read `test-plan-apply-anyway.md` and `code-review-apply-anyway.md`, but the verdict below is my own.

### Threat model

| Actor | Attack vector | Potential impact | Likelihood |
|---|---|---|---|
| A hostile or scam employer posting (untrusted scraped content) | It words itself so that it is skipped or excluded, then waits for an override. Or it changes after the Candidate overrides it, because the override is a sticky timestamp that is not tied to the reason the Candidate saw. | An irreversible application to an employer the Candidate's own rules (industry, excluded relocation countries, refusal of Nigeria, pay floor) were meant to block. | Low today: a human click is always needed. Medium once an override can be queued from the UI. |
| The Candidate, by accident | Clicks "Prepare documents anyway" without understanding that it marks the Application as automatically submittable. Later, a queue action (API today, maybe UI later) sends it. No confirmation step names the violated rule. | An unintended real submission that can't be undone. | Medium |
| A second signed-in Candidate (multi-Candidate install, EPIC-0002) | Sends `POST /v1/applications` with another Candidate's `jobPostingId`. | An override on someone else's posting. | Low: blocked (see the authorization review). |
| A cross-site attacker | Forges `POST /v1/applications` or `POST …/queue` from another origin. | An override created and queued without the Candidate acting. | Low: blocked by the session cookie and the `x-csrf-token` check. |
| Concurrency, TOCTOU | A criteria save or re-evaluation changes the posting between the create, the claim, the pre-attempt check and the pre-click check. | A submission after the posting moved to a state the Candidate never saw. | Low |

### Answers to the specific questions

**1. Authorization and tenant scope. The controls hold.**
- `POST /v1/applications` is covered by the global `AuthGuard`. It needs a live session and a matching `x-csrf-token` on every non-safe method (`apps/api/src/auth/auth.guard.ts:47-53`). The controller adds no public flag (`apps/api/src/documents/documents.controller.ts:39-45`), and the body is strict `{ jobPostingId: uuid }` (`packages/contracts/src/documents.ts:111`).
- The create runs in the caller's `TenantDatabase` scope. It joins `candidate_posting` on `cp.candidate_id = ${candidateId}` and inserts `cp.candidate_id`, never a client value (`apps/api/src/documents/documents.repository.ts:103-117`). A posting the caller doesn't hold returns `404` before the hidden check (`:86`), so there is no existence oracle. RLS on `application` covers the new column (migration `0025-apply-anyway.ts:17-24`).
- **Writers of `candidate_override_at`:** exactly one, the `case when cp.status = 'ranked' then null else ${at}` in `insertOnce` (`documents.repository.ts:112`). `git grep candidate_override_at` at `c24d4f1` finds no other writer. Discovery, the evaluator, the criteria re-decide (`job-criteria/redecide.ts`), the worker, `samples/prepare` and the retention job never set it. The migration adds a nullable column with no backfill (`0025-apply-anyway.ts:23-26`). `insertOnce` has one caller, `createIfRanked` (`documents.repository.ts:90`), and that has one caller, the Candidate's `POST /v1/applications` (`documents.service.ts:84`).

**2. Untrusted content, and what `excluded` and `skipped` mean. No safety exclusion is lost, but the override is too broad and too sticky (SEC-AA-01).**
- `excluded` has one source: a violated Eligibility rule, `{ kind: "excluded", skipReason: "violated_rule" }` (`apps/api/src/discovery/posting-verdict.ts:97`). The rules are location, sponsorship, pay, hours and industry (`discovery/rules/rule-result.ts:6`). These are the Candidate's own hiring constraints. They cover gambling, betting, adult and gaming employers, relocation to Oman, Turkey, Jordan, Lebanon or Thailand, explicit refusal of Nigeria or of sponsorship, pay below the floor, and hours past 11 p.m. WAT. **None is a scam, phishing, blocked-domain, unsafe-URL or prompt-injection detector.** The codebase has no such status.
- `skipped` reasons:
  - `uncovered_mandatory_prerequisite` and `no_core_responsibilities` (`posting-verdict.ts:98-99`).
  - `weak_core_match` and `technology_mismatch` (`rules/job-criteria.ts:65,70`).
  - `not_software_role`, the title pre-filter. It also sets `prefilter_skip`, so the posting is **hidden** (`off_target`, `discovery/visibility.ts`), and both the create (`documents.repository.ts:88`) and the submission checks (`submission.repository.ts:369`) refuse hidden postings.
  - `unsupported_application_system` (`discovery/pre-filters.ts:130`). An override can be created, but `submit` refuses anything with `apply_mode !== "automatic"` (`submission.service.ts:169`).
- **The safety controls that matter for hostile pages are independent of posting status and still apply to overrides.** They are: host pinning before and after the click (`submission.service.ts:213`, SEC-502), the egress allowlist and isolated browser (ADR 0008), the form agent's restricted tools, page blocks (`detectPageBlock`), personal-data-request blocks, and the backend-only submit click.
- A posting cannot steer itself into submission. It can make itself excluded or skipped, but only the Candidate's authenticated click marks an override.
- **Two weaknesses remain.**
  - The override records *that* the Candidate chose, not *what* they chose against. A posting overridden for `weak_core_match` that is re-evaluated as `excluded` for industry or location stays submittable (`isSubmittableStatus`, `submission.repository.ts:22-25`). QA TC-008 shows skipped → ranked → excluded still confirms.
  - The override covers every Eligibility rule, including the ones CONTEXT.md states as non-negotiable ("Excluded industries…", the relocation exclusions).

**3. Consent and accidental submission.**
- **The click alone does not submit at `c24d4f1`.** "Prepare documents anyway" creates a `prepared` Application (`documents.repository.ts:110`). Documents are a second explicit action (`POST …/documents/generate`). Automatic submission needs `submission_state = 'queued'`, which only `queue()`, `markNotSubmitted()` and `approveSameCompany()` set (`submission-state.service.ts:182-198, 228-250, 273-292`). Nothing auto-queues a `documents_ready` Application. The only web caller of `POST …/queue` is the Blocked card after an Approved Answer is saved (`apps/web/src/features/resolve-submission/model/use-blocked-card.ts:96`), and that Application had to be queued already.
- **The authenticated API does submit.** `queue()` has no status or override check (`submission-state.service.ts:182-198`), so a direct `POST …/queue` on an override sends it on the next 09:00 run. The contract (v1.23.0) states that overrides are meant to be submitted. Gherkin `discovery.feature:209,298` expects eligible postings to be queued automatically. So the first auto-queue or "Queue" button to ship makes this one or two clicks, with no warning (SEC-AA-03).
- **No confirmation, and no disclosure.**
  - The button reads "Prepare documents anyway" (`prepare-documents-button.tsx:22-36`). It says nothing about automatic submission or about which rule is bypassed.
  - The override is not exposed in `ApplicationSummary` or `Submission`, so the Application page, the queue line (`C-QUEUE-1`) and the Confirmed Submission email can't show that this Application breaks an Eligibility rule.
  - The daily summary still lists the posting under Skipped (`notification/notification.repository.ts:299-308`) after it was submitted.
- **Cancel before submission:** there is no un-queue endpoint. The Candidate can stop it with the global pause (re-checked under lock at claim, `submission.repository.ts:184-185`), or by deleting detailed records. Manual deletion is allowed for `queued` (`records/records.service.ts:88-91`), and the claim refuses `details_deleted_at` (`submission.repository.ts:182`). Both work, but neither is offered as "cancel".
- **Double click and races:** the button is disabled while pending (`prepare-documents-button.tsx:31`). The insert uses `on conflict (candidate_id, application_url, requisition_id) do nothing` and returns the winner (`documents.repository.ts:116-128`). Queue actions lock the row `FOR UPDATE`, and a second `queue` is a no-op (`submission-state.service.ts:184-186`). The result is one Application and at most one submission.

**4. TOCTOU and the other submission rules. The controls hold.**
- All three automatic checks use the same predicate, `isSubmittableStatus(status, candidate_override_at) && hiddenReason(...) === null`, under the Job criteria `FOR SHARE` lock:
  - the claim (`submission.repository.ts:178-183`),
  - the pre-attempt drop (`dropQueuedUnlessRanked`, `:316-322`, called at `submission.service.ts:196`),
  - the point of no return (`markSubmitting`, `:436-451`).
- The unlocked early check (`submission.service.ts:170`) is consistent with them.
- An override is dropped when the posting becomes `evaluation_failed`, `checking`, `waiting_to_be_checked` or `not_checked` (fail-closed), or hidden.
- The claim still re-checks the global and cost pause, gate passed, automatic enabled, existing-application duplicate, same-company (with the advisory lock), and the cap under the `submission_day` row lock (`submission.repository.ts:184-200`). This change touches none of them.
- Residual (pre-existing): `candidate_posting` is read without a row lock, so the evaluator's `moveToChecking` or `markFailed` (`discovery.repository.ts:417-437`) can land just after `markSubmitting` reads `excluded`. This existed for ranked postings before and is bounded to milliseconds before the click.

**5. Data and privacy.**
- The new column is a timestamp with no PII.
- `deleteDetailsLocked` (`records/details-deletion.ts:56-73`) does not clear it, so the minimal requisition record keeps the fact "applied despite an Eligibility rule". That is a small residual record that duplicate prevention doesn't need (SEC-AA-05).
- "Clear record" deletes the whole row (`records.service.ts:135`).
- Expiry skips `queued` (`details-deletion.ts:15`).
- No new log lines. Drops log the existing `queued_posting_dropped` event with no detail.

**6. Error messages.** The new `application_not_eligible` text names no posting, Candidate or rule (`http/api-exception.ts:82`). The order is `404` (not held), then `409 posting_hidden`, then `409 application_not_eligible`, so nothing reveals another Candidate's postings. One cosmetic gap: `not_checked` also returns "still being checked". There is no leak.

### Vulnerability findings

| ID | Severity | Component | Description | Recommended fix |
|---|---|---|---|---|
| SEC-AA-01 | Medium | `submission/submission.repository.ts:22-25` (`isSubmittableStatus`), `documents/documents.repository.ts:112` | The override is a bare timestamp. It isn't bound to the status, `skip_reason` or `skip_detail` the Candidate saw when they clicked. It lasts forever and covers every skip and exclusion reason. Example: an override made for `weak_core_match` stays submittable after re-evaluation finds a violated industry or relocation-country rule (QA TC-008: skipped → ranked → excluded confirms). The Candidate never consented to that decision. | Store the decision the Candidate overrode: `candidate_override_status`, `candidate_override_skip_reason` and `candidate_override_rule` (for example `violated_rules[0]`), copied from `cp` in the same `insert … select`. In `isSubmittableStatus`, accept a non-ranked status only when the current status, reason and rule equal the snapshot. Otherwise drop with `queued_posting_dropped` and let the Candidate re-confirm. Add tests for the claim, pre-attempt and `markSubmitting` paths. Also record a product decision on whether `industry` and the relocation-country exclusions are overridable. If not, refuse them in `createIfRanked` and in the predicate. |
| SEC-AA-02 | Medium | `submission/submission-state.service.ts:121-133, 146-160` | The Activation Gate sample path handles overrides differently from the automatic path. `makeSample` checks only hidden. `approveSample` refuses `excluded` but submits a **skipped** override at once, with no status re-check (O6), and the sample counts toward the gate's five. An override can therefore be submitted without the cap and help pass the gate that is meant to validate ranked-quality Applications. Reachable through the API (no web caller of `POST …/sample` at `c24d4f1`). | In `makeSample` refuse any Application with `candidate_override_at is not null` (`409 application_state_conflict`), or require `candidate_posting.status = 'ranked'`, which matches `samples/prepare` (`sample.repository.ts:115`). Add a test and a contract line. |
| SEC-AA-03 | Medium | `apps/web/src/features/prepare-application/ui/prepare-documents-button.tsx:22-36`, `pages/posting-detail/ui/posting-detail-page.tsx:103,131`, `submission-state.service.ts:182-198`, contracts `ApplicationSummary`/`Submission` | There is no informed consent for an irreversible action. The label doesn't say the Application can be sent automatically against a violated rule, and there is no confirmation. The override isn't exposed in the API, so the Application page, queue line and Confirmed email can't show it. `queue()` doesn't check the override, so any future auto-queue or "Queue" button sends overrides silently. There is no explicit cancel. | (1) Expose `candidateOverride: { at, status, reason, rule } \| null` on `ApplicationSummary` and `Submission`. (2) Before creating an override, show a confirmation dialog that names the violated rule or skip reason and says the Application may be submitted automatically under the daily cap. (3) Badge overrides on the Application page and queue line, and mark them in the Confirmed Submission email and daily summary. (4) Require an explicit per-Application "Submit automatically despite {rule}" step: either `queue()` refuses overrides without an `acknowledgeOverride: true` body, or overrides are never auto-queued. (5) Offer "Remove from queue" (`queued` → `null`), or document pause and delete as the cancel paths. |
| SEC-AA-04 | Low | `documents/documents.repository.ts:116-128` | Pressing "anyway" when an Application already exists from a ranked period returns that Application without setting the override. The Application is then dropped at submission (QA F-03, CR-AA-03). This fails closed and is safe, but the UI suggests the Candidate's choice took effect. | Decide with the product owner. If the existing Application is updated, set the override with the SEC-AA-01 snapshot and only for `prepared` or `documents_ready` states, and keep it fail-closed for in-flight states. Otherwise hide the button when an Application exists. |
| SEC-AA-05 | Low | `records/details-deletion.ts:56-73` | Deleting detailed records keeps `candidate_override_at` in the minimal record. That is a small residual record about the Candidate's choices that duplicate prevention doesn't need. | Add `candidate_override_at: null` (and the SEC-AA-01 snapshot columns) to the cleared columns in `deleteDetailsLocked`. |
| SEC-AA-06 | Low | `submission/submission.repository.ts:357-369`, `discovery/discovery.repository.ts:417-437` | Residual TOCTOU, pre-existing and not widened: `candidate_posting.status` is read without a row lock, so a re-evaluation can start right after `markSubmitting` reads an overridable status. | Read `candidate_posting` `FOR SHARE` in `isRanked`, and take `FOR UPDATE` in `moveToChecking` and `markFailed`. Optional. |
| SEC-AA-07 | Low (info) | `db/migrations/0025-apply-anyway.ts:29-31` | `down`, and the previous image during a rolling deploy, ignore overrides. Queued overrides are then dropped. This fails closed. | No security fix needed. Note it in the deploy runbook. |

Coverage notes:
- Authentication, authorization and CSRF: checked, no finding.
- Input validation: strict zod schema, no finding.
- Secrets: none touched.
- Dependencies: none added.
- Infrastructure exposure: unchanged.
- Logging: unchanged, with no override event. SEC-AA-03 asks for one in the user-visible trail.

### Authentication and authorization review

- **Sessions:** this change doesn't alter them. Every write needs the session cookie plus `x-csrf-token`, compared in constant time (`auth.guard.ts:47-67`).
- **Credentials:** none involved.
- **Authorization decisions:** `TenantDatabase.run` scopes to the session Candidate, and every statement names that Candidate. The override insert joins `candidate_posting` on that Candidate (`documents.repository.ts:113-115`). The submission checks read only that Candidate's `candidate_posting` row (`submission.repository.ts:357-368`). RLS on `application` is a second wall. I found no bypass.
- **Elevated flows:** none. The worker never sets overrides. It only reads them inside the Candidate's scope (`tenant.eachCandidate`).
- **Weak point:** an authorization *intent* gap, not an access-control gap. The Candidate's authorization for "this override" isn't bound to the facts they authorized (SEC-AA-01). It isn't re-confirmed at the moment that leads to submission (SEC-AA-03).

### Secrets and credentials review

The change adds no secret, key or credential, and touches no environment variable. The Anthropic key and the Gmail app password are unaffected. Override Applications send the posting text to the approved AI provider during document generation, exactly as ranked ones do. Spend is still metered by the cost ceiling.

### Dependency and supply chain risks

None. The diff adds no package and doesn't change the lockfile.

### Data handling and privacy

- **New data:** `application.candidate_override_at` (timestamptz), per Candidate, under RLS.
- **Sensitivity:** low on its own. Together with the posting it records that the Candidate applied despite, for example, a refusal of Nigeria or of sponsorship. That is mildly sensitive in a job search.
- **Retention:** it follows the Application. Expiry and manual deletion leave it on the minimal record (SEC-AA-05). Clear record removes it.
- **Not logged.** API responses don't return it (see SEC-AA-03 for why they should, to the owner only).

### Security checklist

- [x] TLS, secrets in env vars, dependency scanning, rate limiting, backups: unchanged by this diff.
- [x] `POST /v1/applications` requires a session and CSRF, and the insert is tenant-scoped (verified in code).
- [x] Only the Candidate's create action sets `candidate_override_at`. No migration backfill and no worker writer (verified).
- [x] Hidden postings (including `not_software_role`) are refused at create and dropped at every submission check (verified).
- [x] Manual-apply postings are never submitted automatically (`submission.service.ts:169`).
- [x] Pause, gate, automatic enabled, duplicate, same company and cap are re-checked at the claim for overrides (verified, unchanged code).
- [x] Off-origin, egress, personal-data and form-agent containment are unchanged and status-independent.
- [ ] Override bound to the reason and rule the Candidate saw, and dropped when they change (SEC-AA-01).
- [ ] Policy on non-overridable rules recorded (industry, relocation-country exclusions) (SEC-AA-01).
- [ ] Sample path refuses overrides (SEC-AA-02).
- [ ] Override shown in the API, the UI and emails. Explicit confirmation before an override can be submitted. Cancel path offered (SEC-AA-03).
- [ ] Minimal record clears the override (SEC-AA-05).
- [ ] Tests for the pre-attempt and pre-click checks on overrides. Today only the end-to-end `submit` path is tested (`apps/api/test/submission.int-spec.ts:574-590`).

### Overall risk rating

**Medium.** No attacker gains anything new. Authorization, CSRF and tenant scope hold, scraped content can't create or steer an override, and every existing submission control (cap, pause, gate, duplicates, same company, host pinning, egress) still applies. The risk is to the Candidate and comes from the Candidate. A single, uninformed, permanent choice turns the hard Eligibility rules into advisory ones for that posting, and the result is an irreversible employer submission. At `c24d4f1` the shipped web UI can't queue an override: the only routes are a direct authenticated `POST …/queue` or `POST …/sample`. That is why I rate this Medium and not High. It becomes High as soon as any UI or automatic path queues `documents_ready` Applications, which the contract and Gherkin intend.

### TL;DR for the engineering manager

Apply anyway is not an access-control hole. Only the signed-in Candidate, through a CSRF-protected request, can mark an override, and only on their own posting. No worker, migration or scraped posting can set it. Every existing submission guard still applies, and the click alone does not submit anything today: it creates a prepared Application, and queueing is a separate step that the web app doesn't offer yet. The danger is consent. `excluded` means only "violates the Candidate's Eligibility rules" (industry, location, sponsorship, pay, hours). It never meant a scam or an unsafe site, and those protections are unaffected. But the override is a permanent flag that ignores why the posting was excluded, so it survives a re-evaluation that finds a worse problem. The Candidate is never told the Application may be sent automatically, and the override isn't shown anywhere afterwards. Before any UI or automatic queueing ships, do three things: bind each override to the exact rule it bypasses and drop it when that changes (SEC-AA-01); stop samples from using overrides (SEC-AA-02); and add a confirmation, visible override labels and a cancel path (SEC-AA-03). The PRD conflict raised by QA and code review (prd.r4.md:160) is a product decision. It is outside this verdict, but the same fixes would reduce it.

### Verdict

**Approve with findings.** No Critical or High security finding exists at `c24d4f1`. SEC-AA-01 to SEC-AA-03 (Medium) are required before any web or automatic path can queue an override Application. The owners below should treat that condition as binding.

### Blockers

These block the next change that queues `documents_ready` Applications automatically or adds a queue control in the web app. They do not block `c24d4f1` as merged.

- BLOCKER[backend-engineer]: SEC-AA-01. `isSubmittableStatus` (`apps/api/src/submission/submission.repository.ts:22-25`) accepts any skipped or excluded status for an override, and the override (`documents.repository.ts:112`) records no status, reason or rule. Snapshot the overridden status, reason and rule at create, and drop the queued override at claim, pre-attempt and pre-click when they differ. Tests for all three checks.
- BLOCKER[product-manager]: SEC-AA-01. Decide whether violated `industry` and relocation-country exclusions (CONTEXT.md "Eligibility") can be overridden at all. Record the decision in a PRD revision with acceptance IDs.
- BLOCKER[backend-engineer]: SEC-AA-02. `makeSample` (`apps/api/src/submission/submission-state.service.ts:121-133`) accepts override Applications, and `approveSample` (`:146-160`) submits skipped overrides at once with no cap. Refuse overrides as samples and add a test.
- BLOCKER[designer]: SEC-AA-03. "Prepare documents anyway" (`apps/web/src/features/prepare-application/ui/prepare-documents-button.tsx:22-36`) has no confirmation and no disclosure of automatic submission. Specify a confirmation naming the violated rule, an override badge on the Application page and queue line, and a cancel path.
- BLOCKER[backend-engineer]: SEC-AA-03. Expose the override on `ApplicationSummary` and `Submission`. Require an explicit acknowledgement before `queue()` (`submission-state.service.ts:182-198`) accepts an override, and mark overrides in the Confirmed Submission email and daily summary.
