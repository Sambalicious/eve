# Code review: EPIC-0007 Phase 2, candidate 40771bf

Reviewer: a fresh, independent code-review session (`.agents/skills/code-review/SKILL.md`). I wrote none of this candidate's code or tests. The review was read-only: no edits, commits or pushes.

## Findings

No blocking findings in the reviewed scope. The advisory observations below need no correction before verification.

| ID | Severity | Blocking | Location | Observation |
|---|---|---|---|---|
| CR-01 | Low | Advisory | `apps/web/src/features/resolve-submission/model/use-submission-action.ts:52-56`, `use-blocked-card.ts:36-48` | After the `posting_declined` refusal, the card keeps "Approve submission" and "Decline posting" until the next list refetch (window focus, navigation, or another action). |
| CR-02 | Low | Advisory | `use-submission-action.ts:62-66` | `keepLists` still invalidates `["submission","summary"]`, so the Home and sidebar Blocked count drops by one while the refused card is still on screen. |
| CR-03 | Low | Advisory | `use-submission-action.ts:64` | The predicate `query.queryKey[1] !== "list"` hard-codes the key shape from `entities/application/model/submission-query.ts:28`. |
| CR-04 | Info | Advisory | `apps/web/src/pages/stack-posts/ui/stack-posts-page.tsx`, `entities/stack-post/index.ts` | Unrelated lines were reflowed to the repo's 80-column Prettier config, which makes the diff noisy. |
| CR-05 | Info | Advisory | `pnpm-lock.yaml` | Adding `apps/e2e` changed the resolved peer set of `eslint-plugin-boundaries`, `@boundaries/elements` and `eslint-module-utils`: `@typescript-eslint/parser` is gone from their peer keys. |
| CR-06 | Info | Advisory | `apps/e2e/package.json`, `turbo.json` | The e2e suite has no turbo task and no CI job. Only `lint` and `typecheck` join the turbo graph. |

Details:

- **CR-01: is it acceptable against EPIC-0001 C-BLOCK-12d? Yes.**
  - What the spec requires:
    - `design-spec.r4.md:282`: an approve request that reaches a declined posting "is refused with `C-BLOCK-12d`".
    - `:1083`: C-BLOCK-12d is **Inline** "You declined this posting on {date WAT}, so it can't be approved."
    - The rule "no approve control is shown on a declined posting" (`:281`) is about the posting detail and Job Postings, not about a refused Blocked card. So the spec does not require removing the button.
  - Why the stale button is safe:
    - A second Approve is refused again by the backend (EPIC-0001 `blocked-and-manual.feature:125`) and shows the same inline text. Nothing is submitted.
    - A Decline click returns the first reason, so the card shows the toast C-BLOCK-12a, which is also correct.
  - Before the fix, the card unmounted and the refusal never showed, which broke the spec. Keeping a stale card with the refusal is the smaller deviation, and it ends at the next refetch.
  - Optional follow-up (Designer decision): hide or disable Approve after an inline C-BLOCK-12d.
  - Owner if pursued: frontend-engineer, after a designer ruling.
- **CR-02:** This is cosmetic and self-heals on the next list refetch. A minimal option is to also skip `summary` under `keepLists`, but the current behaviour shows the backend's true count, which is defensible.
- **CR-03:** A key rename would silently turn `keepLists` back into a full refresh (the safe direction). If another key ever used `"list"` at index 1, it would wrongly be skipped. Suggestion: export a `submissionListQueryKey` prefix and compare against it.
- **CR-04:** The reflowed lines are formatting only (`stack-posts-page.tsx` `StackPostsView` body and helpers, and the barrel exports). No logic changed. I checked them line by line.
- **CR-05:** typecheck and lint of web and api pass in the QA run (12/12 turbo tasks), so this has no functional effect today. Worth a glance from whoever owns the lockfile.
- **CR-06:** This is consistent with FU-3 (devops), which is already logged.

## Verdict and scope

**Verdict: PASS (approve).** The independent review is complete for the recorded candidate. The required QA evidence is verified, and no blocking findings remain. This verdict grants no merge or deploy permission. Release Manager is not enabled, so this is verification, not release approval.

| Item | Value |
|---|---|
| Repository | job-assistant, worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0007-p2` |
| Branch | `feat/epic-0007-phase2` |
| Head | `40771bf67bdd7e99dea048ab327a941fdbc09975` |
| Base | `origin/main` = `c01f56b92c1b71f67b78475742ccd0ad5fd974de`. This is also `git merge-base origin/main HEAD`, so a branch review against its intended destination. |
| Timestamp | 2026-10-25T06:34Z |
| Working tree | Clean (`git status --porcelain` empty) at start and at the final drift check. HEAD was unchanged. |
| Diff | `c01f56b..40771bf`: 10 commits, 32 files, +2879/−162 |

Reviewed paths:

- **Read in full:**
  - All web product code: `paste-job-link/*`, `entities/stack-post/*`, `stack-posts-page.tsx`, `resolve-submission/model/*`.
  - `blocked-applications.test.tsx` diff.
  - The head of `hiring-view.test.tsx` and its HV:120 case.
  - The e2e config, `support/global-setup.ts`, `outbound-stub.mjs`, `eslint.config.js`, `tsconfig.json`, `package.json`, and the HV-P2 and HV-T5 tests.
  - The gap-test header in `apps/api/test/qa-check-this-job-paste.int-spec.ts`.
  - The lockfile diff.
- **Skimmed, not read line by line:**
  - The remaining bodies of the 699-line `hiring-view.test.tsx` and the e2e specs. The QA gate maps these to the scenarios, and I relied on that mapping.
- **Not changed:** `apps/api/src` and `packages/`. `git diff --stat` for both is empty, which confirms Phase 2 made no API change.

## Standards and spec coverage

### Sources

Sources: `/Users/sambalicious/Desktop/codes/job-assistant/epics/active/EPIC-0007-hiring-posts/`. Each hash is a sha256 prefix.

| Source | Hash |
|---|---|
| `prd.r1.md` | `171286b2` |
| `owner-decisions.md` (D1–D9) | `a4fc2ca5` |
| `api-contract.md` | `91d1ba93` |
| `design-spec.r1.md` | `fda44689` |
| `copy-deck.r1.md` | `26887941` |
| `gherkin/hiring-view.feature` | `a6271aee` |
| `gherkin/check-this-job.feature` | `1eb7c23d` |
| `gherkin/outbound-and-separation.feature` | `faa8cb68` |

The three Gherkin hashes and the api-contract and copy-deck hashes match the QA gate's input hashes.

Repository rules: `AGENTS.md` (role, policy and test-tier rules), `.prettierrc`, `CONTEXT.md` and `DESIGN.md` (read for terminology and the token `--warning-text`). EPIC-0001 `design-spec.r4.md:282, :1083` and `api-contract.md:111, :679` cover C-BLOCK-12d.

### Behaviour checked

- **Frame (design-spec H1, HV :18–:80):**
  - Line tabs carry `C-HP-VIEWS-SR`, labelled Stack posts then Hiring.
  - Only an exact `view=hiring` opens Hiring. Unknown values stay in the URL (H1 step 4).
  - Switching views pushes history and drops `page` and `family`.
  - The document title is `C-HP-DOC-TITLE` on Hiring and `C-SP-PAGE-TITLE` on Stack posts.
  - Only the active panel mounts, so queries start per view (H1 step 7).
- **Phase gating (AC 1.2, D3):** the Hiring view renders only Check this job, with C-HP-CHECK-HELP-SOLO, and no placeholders. `hintShown` defaults to false, so there is no Phase 1 or Phase 3 leakage: no hiring links, feeds or posts code, and no new endpoints.
- **Check this job (H4, H5, D7):**
  - The section id is `check-this-job`, and the heading has `tabIndex=-1`.
  - The client checks run in spec order: `jobLinkProblem`, then the LinkedIn host check, then sending.
  - `isLinkedInHost` handles the host suffix and the trailing root dot, and rejects lookalikes and path or query mentions. Unit tests cover both sides.
  - The warning is an `Alert` with `role="alert"`, the field is not `aria-invalid`, and focus stays in the field.
  - "Save it anyway" and resubmitting the same value both send.
  - Editing clears the warning and the result line.
  - While sending, the field is read-only and the form has `aria-busy`.
  - On created: a result line with the `PostingStatusBadge` and "View it", and focus returns to the field.
  - On existing: C-LINK-2.
  - Every string matches `copy-deck.r1.md` byte for byte: `hiring-copy.ts` against deck rows 77–80 and 122–131.
- **No API change:** the form sends through the unchanged `usePasteJobLink` and `POST /v1/job-postings/links`, as the Phase 2 api-contract requires.
- **AddJobLink is unchanged in behaviour:**
  - Same input group, help, C-LINK-2 line, clearing on create, focus on error, and region name "Add a job link". Its tests in `setup-checklist.test.tsx:140` and `job-postings.test.tsx:161` pass unchanged.
  - The heading id moved from an explicit `${id}-heading` to `Section`'s generated id, which `aria-labelledby` still uses.
  - The new `if (isPasting) return` guard is unreachable in practice, because the submit button is disabled while pending.
- **The Stack posts view is unchanged:** the same three sections, queries, page-param correction and empty states. Only the indentation and line wrapping changed (CR-04).
- **Blocked-applications fix (QA-R1-01):**
  - Only `posting_declined` returns `"inline"`. Every other refusal path keeps the boolean behaviour.
  - Success paths still call a full `refreshSubmissions`.
  - The `onRefused` call now runs before the refresh starts. It is synchronous, so the timing is unaffected.
  - It matches C-BLOCK-12d. Residuals are CR-01 to CR-03.
- **The e2e package:**
  - It is a pnpm workspace package (`apps/*`) with the same TS and ESLint major versions as api and web, `@types/node` aligned with api, and Playwright pinned to the `playwright-core` version web uses.
  - Its lint rule forbids `page.route` and `context.route`, which enforces the AGENTS.md QA tier 3 rule of no first-party stubbing.
  - It uses an isolated Docker Postgres and preloads an outbound guard that fails all non-loopback hosts. Artifacts are git-ignored.
  - It fits repo conventions, apart from CR-06.

### Test quality

- **HV-P2 scope ruling:** `hiring-view.feature:120` requires only "sent to sign in again" and the return to `view=hiring`. The e2e test asserts the `/sign-in?` URL and `next=/stack-posts?view=hiring` exactly. Dropping `reason=expired` follows the scenario text, not a weakening: the component test HV:120 (`hiring-view.test.tsx:211-216`) still asserts `reason=expired` deterministically, and the race is a pre-existing defect logged as FU-1, which reproduces on base 5/20. Accepted.
- **QA-G-02 eslint-disable:** `check-this-job.phase2.spec.ts:357` disables one line with a written reason. The route returns no canned response. It aborts exactly one POST with `internetdisconnected` and falls back for everything else. The test asserts `aborted === 1`, calls `unrouteAll()`, checks `navigator.onLine === true`, and asserts that no posting was stored. This is failure injection, which is consistent with the rule's intent: no canned first-party responses. Accepted.
- **No weakened assertions:** the original C-BLOCK-12d test is byte-unchanged. The new QA-R1-01 test asserts inside the card with no raised timeout, retry or skip. QA showed it fails 3/3 on a0c21be.

### Partial-conformance gaps

- No E2E covers C-BLOCK-12d; it is component tier only, and it is EPIC-0001 scope.
- I did not view the rendered UI. Designer review covers that.

## Verification

### Commands I ran

All commands ran at 40771bf on a clean tree.

| Command | Exit | Result |
|---|---|---|
| `apps/e2e: pnpm exec tsc -p tsconfig.json --noEmit` | 0 | Pass |
| `apps/e2e: pnpm exec eslint .` | 0 | Pass, with the scoped disable |
| `apps/web: pnpm exec vitest run src/app/__tests__/hiring-view.test.tsx src/app/__tests__/blocked-applications.test.tsx src/app/__tests__/job-postings.test.tsx src/app/__tests__/uncertain*.test.tsx src/features/paste-job-link` | 0 | 6 files, 121/121 passed |

The working tree was still clean after the run.

### QA evidence

Source: `.runs/epic-0007-p2b/reports/qa-gate.md`, run on 40771bf. I treated it as evidence and spot-checked it by reproducing the web, e2e typecheck and e2e lint subsets above.

| Check | Result |
|---|---|
| Turbo typecheck, lint and test | Exit 0, 12/12 tasks |
| Web | 2098/2098 |
| API | 5464/5464 |
| Contracts | 690/690 |
| E2E | 61/61 |
| C-BLOCK-12d stress | 128/128 |

### Not run by me

- The full turbo regression, the api integration suite and the e2e suite (Docker stack). These are covered by the QA gate.
- `prettier --check`: the binary is not installed in the worktree.

### No CI evidence

No CI run exists for this SHA. That is a known environment gap, FU-3 (owner: devops).

## Risks and handoff

- **Residual risks:**
  - The stale Blocked card after C-BLOCK-12d (CR-01, CR-02).
  - The coupling to the query-key shape (CR-03).
  - No CI or quiet-host run (FU-3).
  - Component-only coverage for C-BLOCK-12d.
- **No blockers.** Optional follow-ups:
  - CR-01, CR-02, CR-03: owner frontend-engineer, with a designer ruling for CR-01.
  - CR-05: lockfile owner.
  - CR-06: devops, with FU-3.
- **Required gates still apply:** the Security candidate review must still pass on 40771bf. FU-1 to FU-3 stay out of scope.

## Cost

Mode `reporting_only`. Actual cost unavailable: this session has no token or price telemetry.

## TL;DR

PASS (approve) for `feat/epic-0007-phase2` at `40771bf` against `c01f56b`. I found no blockers.

- Phase 2 matches the frame, H4, H5, D7 and the copy deck, with no API change and no Phase 1 or Phase 3 leakage.
- AddJobLink and the Stack posts view behave as before.
- The HV-P2 scope ruling and the QA-G-02 eslint-disable are justified.
- The C-BLOCK-12d fix satisfies EPIC-0001's inline-refusal spec. The stale Approve button that remains until the next refetch is acceptable (advisory CR-01).

Next: the Security candidate review. This verdict is not merge or deploy approval.
