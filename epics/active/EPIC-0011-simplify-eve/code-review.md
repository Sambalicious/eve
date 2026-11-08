# EPIC-0011 Simplify Eve: independent code review (step 8)

Reviewer: fresh independent code reviewer (Opus). I did not write, build or test any of this candidate. I followed `.agents/skills/code-review/SKILL.md`. Read-only: no code edits, no state-changing git commands, no test runs.

## Findings

### CR-01: enabling automatic applying does not refresh the viewer, so the Advanced lock is stale in the same session (Medium, blocking)

- **Where:** `apps/web/src/features/enable-automatic-submission/model/use-enable-automatic.ts:21-26` (onSuccess writes only the submission status cache). The MSW fake has the same gap: `apps/web/src/shared/testing/submission-api.ts:266-269` updates only `automaticEnabled` and never touches the `/v1/me` fixture.
- **Requirement:** api-contract.md v1.28.0 C2, `PUT /v1/submission/automatic`: "**Web:** after either call, invalidate the `viewer` query". MSW section: Operator `enabled: true` "also sets the `/v1/me` fixture's `advancedEnabled` and `advancedLocked` true". Gherkin ADV:101 ("The Operator who turns Advanced on then enables automatic submission stays locked"). AC-3.5 and the PRD "Silent automation" risk.
- **Trigger:** the Operator enables automatic on `/pause-and-cost#automatic` or the gate card on `/activation`. Both routes render their content with Advanced off too: `AppShell advancedOnly` only adds the note above `children` (`components/app-shell/ui/app-shell.tsx:95`). So the trigger works with Advanced on or off.
- **Impact:** the server commits `automatic_enabled = true` and `advanced_enabled = true` together, but the `viewer` cache (staleTime 5 minutes, `entities/viewer/model/viewer-query.ts:13`) keeps `advancedLocked: false`, plus `advancedEnabled: false` if it was off. For up to 5 minutes:
  - the Settings switch shows unlocked, with no lock note;
  - with Advanced off before the enable, the nav hides the Automatic applying group and Home hides the automation status, Today's cap and Spend cards, while Eve is sending.

  The PRD lists this window as the risk AC-3.5 exists to prevent. The server still refuses a switch-off, so the invariant holds on the server. Only the UI is wrong.
- **Why the tests miss it:** every lock e2e seeds automatic through the backend and then runs `page.goto`, which is a fresh `/v1/me` read (`apps/e2e/tests/simplify-eve.nav-advanced.e11.spec.ts:241-266`). No UI test enables automatic and then checks the switch in the same session.
- **Fix:** in `useEnableAutomatic` onSuccess, also `invalidateQueries({ queryKey: viewerQueryKey })`. Add the same invalidation to any future disable path. Update the MSW fake to set the `/v1/me` fixture as the contract says. Add one web test: enable automatic, open Settings in the same session, and expect the switch locked with the note.
- **Confidence:** high (read directly; the only caller of `setAutomaticSubmission`).

`BLOCKER[frontend-engineer]: CR-01; invalidate the viewer query after PUT /v1/submission/automatic, align the MSW fake with the contract, and add an in-session ADV:101 test; evidence use-enable-automatic.ts:21-26, contract C2 "Web: after either call, invalidate the viewer query".`

### CR-02: Application detail shows a pre-EPIC status badge, not the board word (Medium, advisory; designer and owner decision)

- **Where:** `apps/web/src/pages/application-detail/ui/application-detail-page.tsx:165-169`. With no submission it renders `ApplicationStatusBadge` ("Prepared for you", "Generating", "Not generated", "Document blocked"). Otherwise it renders `SubmissionStatusBadge` ("Manual Application", which `plainWords` does not map).
- **Trigger:** a non-Operator picks "I applied" (or records Interview or Offer) on the board, then opens the card. `GET /v1/applications/{id}/submission` is `@ConvertedFeature("submission")` (`submission.controller.ts:47-48`), so it answers 409. The page then still says "Prepared for you" for a card the board puts under Applied, Interview or Offer.
- **Authority conflict:** design-spec.r1.md line 342 says "Status shows the single board word" on detail, and AC-4.2 says "Every Application shows exactly one board column word". The contract (C4 scope, and Risks "The detail page cannot place a card on its own. That is fine for now") scoped the board fields to the list on purpose. The copy audit passes, because these strings are not on its retired list.
- **Options:** derive the word on detail from the cached `GET /v1/applications` row (no contract change), or record the design-spec line as deferred. Not a blocker, because the contract accepted the limitation, but it is the page every board card links to.

### CR-03: the lock note sends the user to a control that cannot turn automatic off (Medium, advisory; owner decision)

- **Where:** `features/toggle-advanced/ui/advanced-switch.tsx:36-45` links to `/pause-and-cost#automatic`. `features/enable-automatic-submission/ui/turn-on-automatic.tsx:18` shows only "is on" text once automatic is on.
- **Fact:** the web has no "turn automatic off" control. This is pre-existing: on main, `setAutomaticSubmission` is only ever called with `true`. AC-3.5 asks for "a note telling the user to turn automatic submission off first and a link to that control". The note's instruction cannot be followed in the UI, so once automatic is on, Advanced can never be switched off. The e2e for ADV:48 turns automatic off through the backend (`setAutomatic(ADA.email, false)`).
- **Decision for the owner:** add an off control (new UI, the API already supports `enabled: false`), or reword the note until one exists. Today only the Operator can reach this.

### CR-04: Recent applications on Home includes minimal records (Low)

- **Where:** `apps/web/src/components/recent-applications/model/use-recent-applications.ts:9-10` does not filter `detailsDeletedAt`. The board and List do (`pages/applications/ui/applications-page.tsx:76`).
- **Impact:** a record whose details were deleted can sit in the five recent rows. Its Outcomes are gone, so its word comes from the stored submission state alone (for example "Draft"), and it links to the minimal record view. It also takes a slot from a live application. The fix is a one-line filter.

### CR-05: an extra pooled connection is used while a transaction holds a row lock (Low)

- `apps/api/src/submission/submission-state.service.ts:332`: on the blocked path, `this.identities.isOperator(candidateId)` reads `candidate` through the root `db` (a second pool connection). Meanwhile the tenant transaction holds the Application row `FOR UPDATE`. Under pool saturation, N concurrent blocked-path calls can each hold one connection and wait for a second. The file's own convention avoids this ("a pooled Promise.all would need four connections"). Read the role inside `trx`, as `isOperatorIn(tx, …)` in `discovery.repository.ts:950` does.
- `apps/api/src/documents/documents.service.ts:128`: `Promise.all([summaries, latestOutcomes])` runs two tenant transactions at once for every `GET /v1/applications`. This is correct, but it doubles the connections the hottest list read uses. Running them in sequence costs one round trip.

### CR-06: with Advanced off, the shell cost banner still shows ceiling controls on default pages (Low)

- `apps/web/src/components/app-shell/ui/automation-banner.tsx:35-55`: off Home, a cost pause still shows "Raise this month's ceiling" and "See spend" (to the hidden `/pause-and-cost`). The global-pause Resume button is gated by `advanced`; the cost row is not. This touches AC-8.4 (no ceiling concept on the default path). Controls are `@ConvertedFeature("spend")`, so only the Operator with Advanced off sees it. A copy and design call.

### CR-07: the Home email-failure alert is now `role="alert"` (owner decision, not a defect)

- `apps/web/src/entities/notification/ui/notify-failure-alert.tsx:12-20`. design-spec.r4 said `role="status"`. The Designer review r1 proposed `alert`, and the code comment flags it for the owner.
- Two things for the owner to weigh. It applies on both the Advanced-off and Advanced-on paths, and design-spec.r1 line 151 says "notify-failure and access-request alerts exactly as today". It also re-announces on every Home mount while the failure is still the latest, because the alert reports a past event found on load.
- Recommend that the owner confirm `alert`, or keep `status`. No change is required from this review.

### CR-08: superseded-test coverage gap and weak assertions (Low)

- No test checks that the one-step "I confirm" sends a PUT only for the list that is still unconfirmed. For example, with Stack posts already recorded, confirming must not re-record or overwrite it. This was the surviving half of S-01 and S-02's intent ("never records the other list"). The code passes only `pending` lists (`confirm-feeds-step.tsx:34-36`). Add one web test asserting the request paths and count.
- `apps/api/test/simplify-eve-migration.int-spec.ts:119-126` asserts only that nothing throws. An RLS-hidden `update` would affect 0 rows silently. Assert the updated value.

### Pre-existing B-01 (not a finding against this candidate)

Answered under question 1 below.

## Answers to the specific questions

1. **Singleton rows for invited users after 0016 (QA B-01).**
   - **Not guaranteed.** 0016 seeds `candidate_setting`, `candidate_contact`, `activation_state` and `job_criteria` only for the Operator it creates (`0016-multi-candidate.ts:75, 169, 207`). No API path creates a Candidate (`insertInto("candidate")` appears only in tests), so invitees are provisioned out of band, and nothing seeds their singleton rows.
   - **Not specific to detail.** `visibilityContext` (`discovery/visibility.ts:90-98`, `executeTakeFirstOrThrow` on `job_criteria`) is also read by `storeOnce` (paste, `discovery.repository.ts:212`), `listPage` (Jobs, :313) and check-again (:344). So a Candidate without `job_criteria` fails at the **paste** on Home before they could ever prepare an Application and reach detail.
   - **What EPIC-0011 changes:** it does not add a reader of these rows. Detail is reachable for non-Operators as before (List rows, prepare navigation), plus the new board card and Recent applications links. But those links only exist once an Application exists, which needs a working paste. EPIC-0011 does make the failure *more visible*, because paste is now the front door for non-Operators.
   - **Recommendation:** a defaulted read only in detail would hide one symptom and leave paste and Jobs broken. The right fix is a separate provisioning change: seed the four singleton rows when an invitee is created, or default every reader. That is a backend bug for its own bounded run, not part of this epic. `OPEN[backend-engineer]`: file B-01 as a bug with the reader list above.
2. **`role=alert` on the Home email-failure alert:** owner decision, not a defect (CR-07).
3. **The three superseded skips:**
   - **S-01 (E8-27):** E8-27r covers the remaining intent (Stack record alone leaves Hiring gated and registration at 409). E8-29 covers all four record combinations.
   - **S-03 (HP-15):** HP-15r covers "No role family to search for" in the links section, which is where the action now lives.
   - **S-02 (E8-28):** has no UI replacement by design. Separation is held at the API (E8-29 seeds each list alone).
   - **Remaining gap:** a test that the one-step confirm writes only the pending list (CR-08). The intent is otherwise covered.

## Verdict and scope

**Verdict: CHANGES_REQUIRED** (one blocking finding, CR-01). Everything else is advisory or needs an owner decision.

- Repository: `job-assistant`, worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0011`, branch `epic-0011/simplify-eve`.
- Candidate head: `4a5f9ea521b1af283a9dde943329b92b0010a421`. Its non-epic tree is identical to the QA r3 candidate `8ff51401` (`git diff --stat 8ff51401 4a5f9ea5 -- . ':!epics'` is empty).
- Destination: `origin/main` = `a03ecb22efe29f9639e033fe356d3487db23e9cd`. Merge-base = `a03ecb22…` (the same), so the diff is `origin/main...4a5f9ea5`.
- Drift check: the branch tip moved to `b61142ca` during the review. `4a5f9ea5..b61142ca` changes only `epics/…/OVERNIGHT-PLAN.md` and `security-review.md` (docs), so the verdict covers the product code at `b61142ca` too. Working tree clean before this file. Timestamp 2026-11-08.
- **Reviewed in full:**
  - every API source change: migration 0033 with index, markers, schema, boot-marker and number specs; `me/*`; `submission-state.service.ts`; `submission.controller.ts`; `documents.*`; error code and messages; email copy;
  - every `packages/contracts` change;
  - the web core logic: viewer, router and `RequireSession`, legacy redirects, nav model and Needs-you counts, board column, move action and move runner, board UI and Move menu, Home, Advanced Home, Improve list and dismissal, pause banner, Advanced switch and hidden-route note, Settings, Pause and cost, detail page, plain words, posting words, consent line, notify alert.
- **Sampled, not read in full:**
  - Find jobs page and the alert-feed sections; paste and prepare-in-place components; welcome page;
  - preview scenarios (dev only, `vite build` excludes them);
  - about 15 of the 121 edited test files: the automation suites activation-gate, blocked, uncertain, cost-and-pause and home-submission, plus converted-feature, existing-applications, hiring-view, the email specs, the job-postings e2e, the stack-feeds e2e and hiring-posts e2e;
  - the new QA int-specs (titles and key bodies).
- No binary or generated files beyond the golden snapshot JSON (3 lines, content checked against AC-4.6).

## Standards and spec coverage

- **Rules:** `AGENTS.md` (role activation, cost reporting, independence) and the code-review skill.
- **Sources:**
  - prd.r1.md (approved 2026-11-07);
  - Gherkin r1 files plus the unchanged FD, ONB, FJ and EXP files;
  - api-contract.md v1.28.0 (authoritative over architecture.md on the C4 scope and the placement order);
  - architecture.md, design-spec.r1.md, copy-deck.md (PROPOSAL strings), superseded-scenarios.md.
- **Checked behaviour:**
  - **C1:** enum and DB check widened; readers via `Record<OutcomeType>` updated.
  - **C2:** response keys strict; `PUT` 400/409/200 and idempotency; dismiss upsert and coalesce; lock order `activation_state` then `candidate_view_setting` in both writers. Dismiss takes no activation lock, which is correct (single-row lock, no cycle). A concurrent race test exists (qa-c2 :317, :336).
  - **C3:** processing order matches steps 3 to 7. The blocked path is decided before the Draft path. Samples and minimal records are refused. The guard is removed from that route only, and the guarded-route list drops it.
  - **C4:** list-only keys; two `DISTINCT ON` queries ordered `(created_at desc, id desc)`; minimal records carry no Outcomes.
- **Placement (`board-column.ts`):** the safety override comes first, then the Outcome, then the submission state, then Draft, as the contract orders them. It is total with `assertNever`. `postingWord` is total with `assertNever`, and Hidden takes precedence. `draftReason` is exhaustive by its return type.
- **Move-to (`move-action.ts`):** conforms to the contract table.
  - Draft → Applied is offered only for null submission, null sample and kept details.
  - Forward moves create an Outcome. Backward moves, and moves out of an Outcome-placed Closed, PATCH the placing Outcome.
  - Applied → Draft and declined or not_submitted Closed are refused with a reason.
  - Sending and Needs you have no menu and link to their pages.
  - Undo edits the created or edited Outcome back. The stale check refetches before each write, and a 409 or 404 refetches too.
- **Migration 0033:**
  - The seed rule is `role = 'operator' or state = 'active'`, with `on conflict do nothing`.
  - The invariant check is a notice only.
  - The `outcome.type` constraint is found by name and must be unique.
  - `down` refuses when offer rows exist. It deletes the marker first, but the migrator runs it in one transaction, so a refusal rolls that back.
  - Markers and number specs are updated.
  - **Deviation:** the seed lifts FORCE RLS inside the transaction instead of binding per Candidate. The outcome is the same, and the int-specs cover it.
- **AC-4.7 audit:** with Advanced off, the retired words are removed from the default pages and the plain-words mapping covers the submission lines. Residual exceptions are CR-02 (detail badge words) and CR-06 (ceiling controls in the shell banner, Operator only).
- **Edited tests:**
  - In the sampled set, every edit is a label or route rename, or a behaviour change the spec mandates (the Find jobs merge, nav changes, `/settings#cost` moving to `/pause-and-cost`, email wording under AC-4.6).
  - No automation assertion was weakened. The Home cost-banner `role="status"` check moved to non-Home pages, because Home carries its own banner (AC-1.6).
  - `converted-feature.cases.ts` drops `manual-complete`, as the contract requires. The QA C3 int-specs replace that coverage, including non-Operator blocked → 409.
  - The removed hiring-view tab tests (HV:18 to :60) describe tabs that R5 removes.
  - AC-7.4's "unchanged" holds for behaviour, not for literal label strings.
- **Lazy Advanced Home:** loaded only with Advanced on (`dashboard-page.tsx:22, 80-84`), with a null fallback. A chunk-load failure throws to the route error element rather than degrading only that section. This is advisory.

## Verification

- **Executed by this reviewer:** none (read-only review). No CI run for this SHA was inspected.
- **QA evidence (test-plan.r3.md, on `8ff51401`, the same product tree):** these all pass:
  - contracts, typecheck and lint;
  - API integration (4870) and web unit (3272);
  - web build and check:budget;
  - the copy audit (24/24);
  - e2e: 624 passed, 8 skipped (5 wizard skips that are skipped on main too, 3 superseded skips).
- **API unit:** failed 1 of 5770 on the snapshot guard (B-02). The lead reports a rerun of 5770/5770 after the commit split. The split is visible: `518b446d` changes only the golden snapshot. I did not observe the rerun output myself.
- **Unrun:** ADV:101 through the UI in the same session (see CR-01) and UPG:60 (not automatable, per QA).
- **Security:** `security-review.md` (PASS) exists at `07cb6da0`. Not reviewed here.

## Risks and handoff

- **Required:** CR-01 → Frontend Engineer (reuse the builder session). Then the QA rerun must cover the changed web files: the enable-automatic feature, the MSW fake and the new test. Fresh code review should re-check CR-01. Security can reuse its review unless the fix grows beyond cache invalidation.
- **Owner decisions:**
  - CR-02: board word on detail;
  - CR-03: lock note with no off control;
  - CR-06: ceiling controls with Advanced off;
  - CR-07: `role=alert`;
  - Gherkin S-02 restatement (already open).
- **Optional follow-ups:** CR-04, CR-05 and CR-08 (Low), and B-01 as its own backend bug.
- This verdict grants no merge or deployment permission and replaces neither QA nor Security.

## TL;DR

**CHANGES_REQUIRED** on `epic-0011/simplify-eve` @ `4a5f9ea5` (product tree identical to the QA'd `8ff51401`; later commits are docs only).

- **One blocker, CR-01** `BLOCKER[frontend-engineer]`: enabling automatic applying never invalidates the `viewer` query (`use-enable-automatic.ts:21-26`), and the MSW fake has the same gap. The contract requires the invalidation. Until the next `/v1/me` read (up to 5 minutes), the Advanced switch looks unlocked and, if Advanced was off, the automation nav and Home cards stay hidden while Eve sends. The fix is one line plus an in-session ADV:101 test.
- **Server side is correct:** C1 to C4, migration 0033, the C3 guard split, the D4 lock order, the status-word totality and the Move-to semantics all conform to contract v1.28.0.
- **Owner decisions:**
  - CR-02: detail shows "Prepared for you" rather than the board word (design spec r1 vs the contract's list-only scope);
  - CR-03: the lock note links to a page that has no off control;
  - CR-07: `role=alert`.
- **Question answers:**
  - B-01 is a pre-existing provisioning gap: `job_criteria` is missing for out-of-band invitees and breaks paste and Jobs before detail. Fix it as a separate backend bug, not with a detail-only default.
  - The superseded skips are covered, except for one test that the confirm writes only the pending list (CR-08).
- **Next authorized step:** route CR-01 to Frontend, then run a targeted QA rerun and a fresh review recheck. No merge or deploy is implied.

## Delta check: CR-01 fix (`9b0427d6`)

Same independent reviewer. Scope: `git show 9b0427d6` (4 files, web only) and every web path that writes Advanced or automatic. The branch tip is `b508c741`. `9b0427d6..b508c741` changes only epic docs, so this check covers the product code at the tip.

**Verdict: APPROVE.** CR-01 is closed. No new blocker. CR-02, CR-03 and CR-07 stay owner decisions, and CR-04 to CR-06 and CR-08 stay as written above.

### What the fix does

- **Hook:** `apps/web/src/features/enable-automatic-submission/model/use-enable-automatic.ts:24-29`. onSuccess still writes the status cache and also calls `invalidateQueries({ queryKey: viewerQueryKey })`. This uses the same key as `viewerQueryOptions`, so the next render refetches `/v1/me` and the switch, nav and Home pick up `advancedEnabled: true` and `advancedLocked: true`. The `gate_requirements_unmet` path writes nothing on the server, so it rightly does not invalidate.
- **Fake:** `apps/web/src/shared/testing/submission-api.ts:155-165, 281-284`. With the new optional `viewer` link, `enabled: true` sets `advancedEnabled` and `advancedLocked` on the `/v1/me` fixture, as the contract's MSW section requires. The parameter is optional, so existing callers are unchanged. `epic-0011-helpers.tsx:52` passes `meApi.state`.
- **Test:** `apps/web/src/app/__tests__/epic-0011-cr01.test.tsx`. It starts with Advanced off and the gate passed on `/pause-and-cost`, then turns automatic on through the real dialog. Then, in the same session, it opens Settings by the nav link and asserts four things:
  - the switch is checked and `aria-disabled`;
  - the switch is described by the lock note;
  - the "Go to automatic applying" link points to `/pause-and-cost#automatic`;
  - the fixture holds both flags true.

  This is the right assertion for ADV:101.

### Would the test fail without the fix?

Yes, by inspection. The tests use the production query client (`renderApp` → `App`), and the viewer query has a 5-minute `staleTime` and `retryOnMount: false`. Without the invalidation, nothing refetches `/v1/me` within the test's 2-second wait: client-side navigation does not refetch, and jsdom fires no focus refetch. The cached viewer then stays `advancedEnabled: false`, so `toBeChecked()` fails. I did not run the pre-fix variant, because doing so would mean editing the candidate.

### Other paths that write Advanced or automatic

None is left without a viewer refresh:

| Path | How the viewer is updated |
| --- | --- |
| Enable automatic on `/pause-and-cost` and the gate card on `/activation` | Both go through `TurnOnAutomatic`, whose hook is fixed here |
| Disable automatic | No web caller exists (`setAutomaticSubmission(false)` is never used; see CR-03) |
| Advanced switch on Settings (`use-toggle-advanced.ts`) | `setViewer` with the server body; on 409 `advanced_locked` it invalidates `viewer` |
| Hidden-route "Turn on Advanced" (`use-turn-on-advanced.ts`) | `setViewer` with the server body |
| Home pause banner (`use-home-pause.ts`) | `setViewer` with the server body |
| Note dismissals (`use-dismiss-simpler.ts`, `use-dismiss-improve.ts`) | `setViewer` with the server body |

No other server writer of `automatic_enabled` or `advanced_enabled` exists (`setAutomatic` and `MeService` only).

### Low notes (non-blocking)

- **Partial fake:** the fake does not model `enabled: false` (contract: `advancedLocked` becomes false) or the non-Operator 409. No web path sends either today. Add both when an off control is built (CR-03).
- **Network-error edge case:** if the server commits but the response is lost (a network error after commit), onError toasts a failure and the viewer stays stale until its 5 minutes pass. This is a rare edge, and the server still refuses switching Advanced off.

### Verification (this reviewer, on the worktree at `b508c741`, read-only)

- **Test file:** `npx vitest run src/app/__tests__/epic-0011-cr01.test.tsx` in `apps/web`: 1 file, 1 test passed (exit 0). Vitest wrote its JSON report under `node_modules/.tmp`, not in source.
- **Typecheck:** `npx tsc --noEmit -p tsconfig.app.json`: no errors. This config may not include the test files; the vitest transform compiled the new test.
- **Lint:** `npx eslint` on the 4 changed files: no output.
- **Not run:** the full web unit suite and e2e. QA owns the rerun of the changed web files.

### TL;DR (delta)

**APPROVE** for CR-01 at `9b0427d6` (product tip `b508c741`).

- The viewer query is now invalidated after enabling automatic.
- The fake matches the contract for the enable path.
- The new in-session ADV:101 test asserts the lock and would fail without the fix.
- No other Advanced or automatic write path skips a viewer refresh.
- Owner items (CR-02, CR-03, CR-07) and the Lows are unchanged.
- Next step: QA's targeted rerun of the changed web files. This verdict authorizes no merge or deploy.
