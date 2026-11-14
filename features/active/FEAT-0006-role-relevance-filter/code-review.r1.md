# EPIC-0006 independent code review r1 (step [8], repair wave 2)

Reviewer: a fresh independent session. I wrote none of the EPIC-0006 code, tests, specs or earlier reports. I stayed read-only on code and wrote only this file. The earlier review (`code-review.md` @ `9d82aa8`) was context only. I verified CR-1 and CR-2 myself.

## Findings

No blocking findings in the reviewed scope.

### CR-1 (High, earlier review): resolved

- **Fix:** `apps/api/src/discovery/discovery.repository.ts:507-516`, in `recordEvaluationOnce`. The verdict transaction reads `job_posting.role_family` `FOR UPDATE`, then writes `reconcileRoleFamily(storedFamily(current), record.roleFamily)`. `reconcileRoleFamily` is defined at `rules/ranking.ts:116-120`.
- **Checked against prd.r3 AC-1.8 and architecture.r1:307:**
  - A move happens only when both the stored and the evaluated family are in {`technical_lead`, `people_management`}.
  - A null stored family (untitled) takes the evaluated family.
  - Any other stored family is kept.
- **Lock order:** the transaction takes criteria `FOR SHARE`, upserts `eligibility_result` and `match_evidence`, updates `candidate_posting`, then takes the `job_posting` row lock. Before the fix, the final `UPDATE job_posting` took the same row lock at the same point, so the order did not change. Two evaluations of one posting for different Candidates serialise on that lock, and the second reconciles against the first one's write.
- **Other writers:** `grep role_family apps/api/src` finds no other production writer. Store time (`:644`) writes `classifyTitle` for titled rows that pass the pre-filter, and null otherwise. Migration 0020 is frozen SQL.
- **Out-of-catalog values:** `storedFamily` maps a value outside the catalog to null, so it takes the evaluated family. After 0020 every value is in the catalog, so this cannot occur.
- **Types:** `EvaluationRecord.roleFamily` is now `RoleFamilyValue`.

### CR-2 (Medium, earlier review): resolved

- **Tests through `PostingEvaluator`, real Postgres and the fake Anthropic endpoint:**
  - `apps/api/test/ingestion-and-evaluation.epic-0006.int-spec.ts:879-945`:
    - `:338`;
    - `:345` ("Head of Engineering": the title rule keeps `people_management`, which matches the scenario's "the one classifyRoleFamily gives");
    - a lead↔management round trip;
    - the four `:351` rows plus Senior Frontend and Senior Backend with management-only duties;
    - untitled.
  - `apps/api/test/evaluation-role-family.int-spec.ts:105-126`: six cases, including Senior Software Engineer with management duties.
- **Red/green:** QA reports the tests red when `discovery.repository.ts` is reverted to `bb4d6f9` (`test-plan.r3.md:85,198`). I did not repeat the revert, because the worktree is shared. A direct code read confirms that the IC rows would store `people_management` without the reconcile.

### SEC-601 fix review: conforms, no finding

- **What changed:**
  - `apps/api/src/shared/semaphore.ts`: a FIFO counting semaphore. A slot passes straight to the next waiter, and `finally` releases it on a throw.
  - `posting-evaluator.ts:32,51,60`: a slot is taken before `exclusiveEvaluation`, so a waiter holds no connection.
  - `create-database.ts:30-34,53` and `database.module.ts:95`: a 10 s `connectionTimeoutMillis` on the api and worker pools only. The migrate and provision CLIs keep pg's defaults.
- **Connection budget:** the "at most 2 connections per evaluation" claim holds. `tryWithSessionLock` holds one connection (`tenant-database.ts:117-127`). Inside it, every `tenant.run` and `forShared` call (gate, claim, ledger reserve and settle, verdict) is sequential and not nested, so 4 slots use at most 8 of the 10 connections.
- **Process scope:** `PostingEvaluator` is a singleton in each process: `DiscoveryModule` in the api and `DiscoveryWorkerModule` in the worker. The worker's `evaluate.posting` handler loops sequentially (`discovery-jobs.ts:70-72`).
- **TM-04:** unchanged (same key, same session lock). This is re-tested at `evaluation-concurrency.int-spec.ts:119-136`.

### Advisory (non-blocking)

- **A-5 (Low): SEC-604, rows stuck in `checking` after an early failure on the paste path.** I do not consider it blocking.
  - **Where:** `posting-evaluator.ts:59-84` and `:176` (`markFailed(...).catch(() => undefined)`), and `discovery.service.ts:238-242`.
  - **Trigger:** an error before the evaluator's `try`: pool wait timeout, lock connection, `deferIfNotAllowed`, `hideIfHidden`, `readControl` or `moveToChecking`. The row stays `checking` with no failure kind. Check again claims only `evaluation_failed` and `not_checked`, so the posting shows "Checking" until a later paste or discovery path moves it.
  - **Why it is not blocking:**
    - The pattern predates the epic. At `c01f56b`, `evaluate` called `readControl` and `moveToChecking` outside the `try`, and the paste catch only logged.
    - No AC states a recovery guarantee for this path.
    - It causes no spend, data loss or tenancy impact.
    - The 4-slot bound keeps 2 connections free, so a pool timeout needs starvation from some other cause.
  - **Correction to `backend-spec.md:240`:** it says "the paste evaluation catch marks the posting `provider_error`". That is true only for errors inside the `try`.
  - **Suggested follow-up (backend-engineer, owner decision):** in the paste catch, best-effort `markFailed(id, "provider_error")` when the row is still `checking`. Alternatively, let Check again also claim visible `checking` rows older than N minutes.
- **A-1 (Low, still present)** `discovery.repository.ts:237-239`: `listPage` reads `criteriaRow` and `visibilityContext` as two statements under READ COMMITTED. Build the context from `row`.
- **A-2 (Low, still present)** `0020-role-relevance.ts:133,147`: the migration's `btrim(title) <> ''` and the store path's JS `trim()` can disagree on non-ASCII whitespace. This is unlikely after `cleanPostingName`.

### Nits

- **N-1** `discovery.repository.ts:735-737`: `storedFamily` was inserted between `evaluationLockKey` and its JSDoc, so the lock-key comment now documents `storedFamily`. Move the comment back to `:742`.
- **N-2 (A-3, still present)** `postings-page.tsx:93`: `page.waitingReason ?? "cost_pause"` is unreachable by contract. If it ever applied, it would show Operator copy to an invitee.
- **N-3 (A-4, still present)** `worker/discovery-jobs.ts:80-86`: the `spendTick` JSDoc sits above `evaluateJob`. There is also a double blank line at `:45-46`.
- **N-4 (QA, from the gate)** stale "expected red" labels on tests that now pass:
  - `ingestion-and-evaluation.epic-0006.int-spec.ts:930-933` (title and comment);
  - `daily-summary.epic-0006.int-spec.ts:136`;
  - `qa-tests.md:180,187,226,238`.
  These are labels only, with no effect on the assertions. Owner: qa.

## Verdict and scope

- **Verdict: `PASS`.** The earlier blockers CR-1 and CR-2 are resolved and independently verified. The repair-wave-2 delta introduced no new blocking defect. The required evidence is verified: the QA gate r3 on the exact tree, plus my targeted reruns below.
- **Repository:** job-assistant, worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0006`, branch `epic-0006/role-relevance`.
- **Candidate:** `8e9c258c987fff8c4718eb5853b693b619200c12`, tree `b8c8df9b5ffbec623d70f5d63169c2f33737023f`. HEAD at review time was `0fdd381`, which adds only `test-plan.r3.md`: `git diff --stat 8e9c258 0fdd381` shows 1 file.
- **Base:** the destination is `origin/main` = `c01f56b92c1b71f67b78475742ccd0ad5fd974de`. `merge-base(origin/main, 8e9c258)` is the destination itself, so the review covers `git diff c01f56b...8e9c258`: 209 files, +25214 / −534, diff sha256 prefix `17151b0f313505b3`.
- **Delta focus:** `git diff bb4d6f9 8e9c258`, 16 files, +1393 / −7. I line-reviewed all `apps/api/src` changes and the five new or changed integration specs.
- **Rest of the epic diff:** the earlier review line-reviewed it. Outside the delta it is unchanged since `bb4d6f9`: `git diff --stat bb4d6f9 8e9c258` touches no other product path. I re-checked the visibility module, the store-time family path, the Check again claim, the worker job check and the Check again web feature against the authority.
- **Timestamp:** 2026-10-24T21:31Z.
- **Worktree:** clean (`git status --porcelain` empty) at the start and end of the review. The `zz-secprobe` file noted earlier is gone.
- **Not line-reviewed:**
  - the epic markdown under `epics/` (used as authority only);
  - generated golden snapshot JSON (unchanged in the delta).
- **Drift check:** at the end of the review, HEAD was still `0fdd381` and the authority hashes below were unchanged.

## Standards and spec coverage

- **Rules:** `AGENTS.md`, `CONTEXT.md` and the repository rules it points to.
- **Authority (sha256 prefix):**
  - `prd.r3.md` `bb72ac7962967426`
  - `api-contract.r1.md` `1ac5770039dbf351`
  - `architecture.r1.md` `5accf31b2b5be780`
  - `design-spec.r2.md` `b7fc814adc7d70ca`
  - `copy-deck.r1.md` `da3e7a3237772c93`
  - `test-plan.r3.md` `6ddcb98e12982fa3`
  - Gherkin r6 (folder)
  The first five are identical to the earlier review's.
- **AC-1.8:** conforms (see CR-1). The architecture places the reconcile in `posting-verdict.ts`. The code puts it in the repository transaction, where the stored value is read under the row lock. That is a better fit for the stated race behaviour and is not a deviation in behaviour.
- **TM-04 / SEC-601:** conforms, as above. The design trade-off (semaphore plus pool timeout instead of a transaction-scoped lock) is documented in `backend-spec.md:242`. It is one of the alternatives the security review accepted.
- **Gherkin:** `role-family-catalog.feature:337-368` maps to the tests above. The `:364` pre-filter case is covered by store-time tests that the earlier review checked.
- **Partial:** I did not check design pixel fidelity; Designer review [6b] owns it.

## Verification

- **Local runs on the exact candidate tree (clean worktree, HEAD `0fdd381` = `8e9c258` plus one markdown file):**
  - `cd apps/api && npx vitest run --project unit --maxWorkers=4 src/shared/semaphore.spec.ts src/discovery/rules/role-family-catalog.spec.ts src/discovery/visibility.spec.ts`: exit 0, 3 files, 119/119.
  - `cd apps/api && npx vitest run --project integration --maxWorkers=4 test/evaluation-role-family.int-spec.ts test/evaluation-concurrency.int-spec.ts test/check-again-and-criteria.epic-0006.int-spec.ts test/ingestion-and-evaluation.epic-0006.int-spec.ts test/role-relevance-migration.epic-0006.int-spec.ts`: exit 0, 5 files, 267/267, 60 s. This ran on Testcontainers Postgres and did not touch `eve-*` containers or the live DB.
- **QA evidence (lead, checked for binding):** `test-plan.r3.md` binds to `8e9c258` / tree `b8c8df9`, which matches. It reports:
  - typecheck and lint pass;
  - api unit 3941, web 2295, contracts 730;
  - integration 2353/2353;
  - the HTTP e2e journeys, including 12 parallel pastes, run twice.
  I did not re-run the full suites. There is no CI run for this SHA; all evidence is local.
- **Manual checks still pending (QA):** AC-8.6, AC-9.1 (VPS p95) and `hidden-postings-board:534`. These are pending, not failed, and are outside code review.

## Risks and handoff

- **Residual risks:**
  - SEC-604 / A-5: Low, pre-existing pattern, owner decision.
  - The 4-slot bound slows a paste burst. 12 pastes run in about 3 model-call rounds, as accepted in `backend-spec.md:244`.
  - SEC-602 (no paste rate limit) remains accepted risk.
- **Optional follow-ups:**
  - backend-engineer: A-5 (if the owner chooses), A-1, N-1, N-2, N-3;
  - qa: N-4.
  None of these is required for this gate.
- **Security:** the parallel Security candidate review stays a separate required gate.
- **Approval:** this PASS grants no merge or deploy permission and does not replace QA, Security or the pending manual signoffs.

## TL;DR

`PASS` on `8e9c258` (diff from `c01f56b`, delta from `bb4d6f9`).
- **CR-1:** fixed. The verdict transaction now reconciles the evaluated family against the stored one under the row lock. Only lead↔management moves, and untitled rows take the evaluated family.
- **CR-2:** fixed. Evaluator-level AC-1.8 integration tests exist and pass.
- **SEC-601:** the semaphore (4 slots) and the 10 s pool wait are correct and tested.
- **SEC-604:** Low and non-blocking (a pre-existing early-failure path leaves a pasted row in `checking`). Recommended as a follow-up.
- **Nits:** stale "expected red" labels, and a displaced JSDoc.

Next step: Security's verdict and the pending manual signoffs. This report gives no merge or deploy approval.
