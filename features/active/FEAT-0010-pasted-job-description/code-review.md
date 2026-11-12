# EPIC-0010 independent code review (run epic-0010-c, task review, check independent-review)

**Verdict: APPROVE WITH NOTES** (skill gate: `PASS`, with advisory findings). No blocking findings.

Reviewer: fresh independent session; authored none of the candidate. Read-only; no repository file edited.

## Findings

No Critical, High or blocking findings were found in the reviewed scope. Every finding below is advisory.

### CR-01 (Low, advisory): `hasJobBody` misjudges an empty ATS body when the title or location spans lines
- **Where:** `apps/api/src/discovery/sources/ats-lookup.ts:44-49`, used at `apps/api/src/discovery/discovery-pipeline.ts:240`.
- **Trigger:** the lookup returns a title or location that contains `\n` (for example a Greenhouse title "Senior Engineer\nPayments", or a Lever `categories.location` "Lagos\nRemote") and an empty description. `text = joinText(title, "Location: …", "")`, so `lines[0]` is only the first part of the title and is not removed, or the second location line survives.
- **Evidence:** a verbatim copy of the function run under node returns `true` (has a body) for both shapes when no body exists.
- **Impact:** RP:96 ("no job content" falls back to the pasted text) fails for those postings. The description is discarded, the posting is stored as a `pasted_link` with only header text, and the answer is `employer_page_used`. Later re-pastes of that link also answer `employer_page_used`, because the held row has non-empty text, so the Candidate cannot attach their description. Likelihood is low because ATS titles and locations are single-line in practice, which is why this is advisory.
- **Fix:** judge the body directly, not by re-parsing the joined text. Options: have the lookup carry the body parts, compare `posting.text.trim()` with `joinText(title, location).trim()`, or strip `posting.title` as a prefix rather than as the first line. Add a unit case with a multi-line title.
- **Owner:** backend-engineer.

### CR-02 (Low, advisory, for Security and the architect): the `job_posting_owner` policy does not use the 0022 Candidate binding
- **Where:** `apps/api/src/db/migrations/0031-pasted-description.ts:41,72-74`.
- **Observation:** every `<table>_candidate` policy since 0022 admits a row only when `candidate_id = bound_candidate() AND candidate_id = eve.candidate_id`, so changing the setting inside a transaction can only narrow what is visible (F-SEC-10). `job_posting_owner` compares with `current_setting('eve.candidate_id')` alone. Code inside Candidate A's transaction that ran `set_config('eve.candidate_id', B)` would see B's private `job_posting` rows (pasted text, typed names), although B's `candidate_posting` rows would stay hidden.
- **Why advisory:** the policy text matches architecture.r1 line 94 and threat-model C-01 exactly. No app code changes the setting except `operatorStepWithin`, which binds the Operator, and the raw-SQL lint narrows the risk.
- **Suggestion:** a follow-up migration that adds `owner_candidate_id = (select public.bound_candidate())` to the owned branch. The Security candidate review should rule on whether it is needed now.
- **Owner:** architect (spec), then backend-engineer.

### CR-03 (Low, advisory): "pasted" is inferred from the requisition prefix, which the employer controls for ATS postings
- **Where:** `apps/api/src/documents/documents.service.ts:445` (`isPastedRequisition`) and `apps/api/src/submission/submission.repository.ts:492` (the `"pasted:"` literal, duplicated).
- **Observation:** Greenhouse `requisition_id` is free text set by the employer (`ats-lookup.ts:84`). A real posting whose requisition starts with `pasted:` would be reported as `pastedDescription: true` and `manualOnly: true`, with its override hidden and its requisition hidden. Every effect is fail-safe (it is never auto-submitted), and the case is very unlikely.
- **Suggestion:** derive the flag from `job_posting.origin` where the posting still exists, keep the prefix only for minimal records, and share one helper.
- **Owner:** backend-engineer.

### CR-04 (Low, advisory): `manualOnly` is false for non-pasted manual postings on the submissions and sample lists
- **Where:** `apps/api/src/submission/submission-state.service.ts:117` and `apps/api/src/submission/sample.service.ts:79` call `summaryOf` without `manualPostings`.
- **Observation:** contract r1 line 237 says `manualOnly` holds on every route that returns `ApplicationSummary`, including `GET /v1/submissions`. A non-pasted Application on a manual posting would report `false` there. Such Applications cannot be created today: manual postings are pre-filter skipped with `unsupported_application_system`, which is not overridable. So this is a latent inconsistency with no reachable failure.
- **Suggestion:** pass `manualPostingIds` on these lists too, or narrow the contract wording.
- **Owner:** backend-engineer.

### CR-05 (Low, maintainability): a SQL predicate is smuggled into the `statuses` fragment
- **Where:** `apps/api/src/documents/documents.repository.ts:244`.
- **Observation:** `cp.status in ${statuses}` expands to `('ranked','skipped','excluded') and p.origin = 'pasted_description'`. It is correct today because the surrounding SQL uses only `and`, but a later `or` in that `where` clause would silently change the precedence.
- **Suggestion:** use a separate `originFilter` fragment.
- **Owner:** backend-engineer.

### Notes
- **N-1.** Waiting postings are released only as the Operator (`worker/discovery-jobs.ts:113`, which existed before this change). A converted invitee's pasted description saved during a cost pause stays `waiting_to_be_checked`. This is the same as their pasted links today and is not introduced here.
- **N-2.** `RemoveFromQueueAction` is hidden for any `manualOnly` Application (`application-detail-page.tsx:238`). Because the server refuses to queue them, none should be queued, so this has no effect.

## Verdict and scope
- **Gate:** no substantiated blocking finding, and required QA evidence exists for the exact candidate. Verdict APPROVE WITH NOTES (`PASS` with advisories).
- **Repository:** job-assistant, worktree `job-assistant-worktrees/epic-0010-qag2`, branch `feat/epic-0010-pasted-description`.
- **Base:** `1f716c85aec2461ecc0f4bf9fa48f1d63c2e0fea` (origin/main before EPIC-0010, as directed). Direct diff to the head, limited to `apps packages`.
- **Candidate:** `083748bdb61e8f9d11c1c1d93c4228928ac1522f`. Reviewed head `183217d7614fd00b2a4ebb1ca00976f314804b1a`, which is the candidate plus `test-plan.r1.md` and `apps/api/test/qa-epic-0010-gate-r1.int-spec.ts` (both reviewed).
- **Timestamp:** 2026-11-07T17:31Z. Working tree clean. HEAD was re-checked at the end and had not drifted.
- **Read in full:** migration 0031, `pasted-description-store.ts`, `discovery.service.ts` paste flow, pipeline lookup, `ats-lookup.ts` `hasJobBody`, visibility exemption, evaluator change, documents create and summary, override-reader, submission manual-only guards, exception filter and codes, records, contracts (`discovery.ts`, `documents.ts`, `records.ts`), web paste feature (form, model, result line, hook), posting and Application detail pages, lists, documents page, changed existing tests (RLS catalog, migration inventories, CTJ-01 count, hiring copy).
- **Sampled:** the new QA test files beyond the gate file (trusted on QA gate evidence), MSW fakes and preview scenarios.

## Standards and spec coverage
- **Rules:** `.agents/rules/01-11`, AGENTS.md role and independence rules.
- **Authority:** `CURRENT.md`; `api-contract.r1.md` (v1.27.0, authoritative): processing order steps 1-7, re-paste table, response refinements and error codes checked against the code; `architecture.r1.md` (data model, RLS, re-paste, manual-only); `threat-model.md` T10-1, T10-2 and T10-10 predicates.
- **Gherkin r2:** PD:124 and CTJ-01 edit verified as only the button-count change; RP:96 checked.
- **Checked and conforming:**
  - The link-only path is unchanged apart from the three new keys.
  - A blank description with a link takes the link-only path.
  - `job_link_invalid` comes before the field checks.
  - Field order and codes; `employer_page_unreadable` with `required` entries (I-6).
  - An ATS link not held is looked up outside any transaction; success discards the description.
  - Re-paste rules: Application → `unchanged_has_application`; shared with text → `employer_page_used`; `checking` → 409; shared and empty → `attached` (hold deleted, eligibility and match cascade, and the shared row deleted only when unheld, through a savepoint on an FK violation); private → `replaced` under a FOR UPDATE hold and an Application recheck. The three-part update predicate (T10-2) is present.
  - Description-only fingerprint and `already_pasted`; the advisory lock on (Candidate, key).
  - The URN maps to null at every response boundary (`publicLink`).
  - Visibility exemption is in both the TS and SQL forms.
  - The manual-only guard covers queue, sample, approve and claim.
  - `pastedPrepareOffered`; the create refuses an acknowledgement and serialises with re-paste through FOR SHARE/FOR UPDATE.
  - The download name omits the synthetic requisition.
- **Forced RLS and scopes:** no `forShared`, `forInstallation` or raw-DB caller reads `job_posting` (only `control_state`, spend, outbox and access-request tables). Worker jobs run as the Operator. Retention and `clearMinimalRecord` run in Candidate scope. No gap found.

## Verification
- **Not run by this reviewer:** the test suites, because the QA gate holds the exact-SHA evidence. QA gate `test-plan.r1.md` on `083748bd` records a PASS: api integration 4622/4622, api unit 5767, web 3117, contracts 982, e2e 501 passed / 0 failed / 5 skipped by design, static checks clean. No CI run on this SHA was inspected.
- **Executed:** a node reproduction of `hasJobBody` (CR-01) printed `true` for both the multi-line title and the multi-line location with an empty body.
- **Gap:** RP:274 stays `@manual` and needs a named human (QA-owned).

## Risks and handoff
- No blocker. CR-01, CR-03, CR-04 and CR-05 are optional backend follow-ups. CR-02 goes to the Security candidate review and the architect for a ruling.
- Residual risks: forced RLS on `job_posting` means any future unscoped job silently sees no private rows (accepted in ADR 0013). There is also the documented race between a link-only and a description paste.
- This verdict grants no merge or deploy permission and does not replace the Security candidate review.

## TL;DR
APPROVE WITH NOTES for candidate `083748bd`, reviewed at `183217d7` with the QA gate files. The paste flow, re-paste rules, privacy boundary, manual-only guards and null-URL handling match contract r1 and architecture r1. There are no blockers. The main notes are:
- `hasJobBody` treats an empty ATS body as content when the title or location spans lines (CR-01, Low).
- The `job_posting` RLS policy skips the 0022 binding check, as the spec wrote it (CR-02, for Security).
- Three minor maintainability and consistency notes (CR-03 to CR-05).

Next: the Security candidate review. Nothing here authorizes merge or deploy.
