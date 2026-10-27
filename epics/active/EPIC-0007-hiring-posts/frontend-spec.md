# EPIC-0007 Phase 2 — Frontend handoff (Check this job)

## TL;DR

`/stack-posts` now has line tabs "Stack posts" | "Hiring" (tablist "Stack posts views"). Choosing Hiring pushes `?view=hiring`. Switching views drops `page` and `family`, and Back returns to the previous view. Only the exact value `hiring` selects the Hiring view. Any other value shows Stack posts and stays in the URL. The Stack posts view is the EPIC-0005 page unchanged, and it is mounted only while selected. The Hiring view holds only Check this job, with C-HP-CHECK-HELP-SOLO, and no placeholders for Phases 1 and 3. The paste form is extracted from `AddJobLink` into `PasteJobLinkForm`, and both forms use it through the same `usePasteJobLink`: same endpoint, body `{ url }`, CSRF header, validation, toasts and C-LINK-2 line. Check this job adds three things. A linkedin.com host gets the D7 warning with "Save it anyway", and nothing is sent until the Candidate confirms. A new posting gets the result line "Job Posting saved." with its status badge and View it. The field is read-only while the request is in flight. No API change. Candidate: branch `feat/epic-0007-phase2`, HEAD `c3c24cb548b808698f8c5b78d4792e9cabc18f99` (base `c01f56b`), clean tree. All fast checks pass: 113 test files and 2097 tests on the web suite. No Designer preview ran (see Known gaps).

## Technology choices

| Layer | Choice | Rationale |
|---|---|---|
| Framework / routing | Existing Vite + React Router 7 | Existing app; view state in `useSearchParams` |
| State | URL (`view`) + local form state | Shareable view state in the URL (rule 4); server state only in React Query via `usePasteJobLink` |
| Data fetching | Existing `usePasteJobLink` → `pasteJobLink` repository | No new call; parsing with the exported `pasteJobLinkResponseSchema` is unchanged |
| Styling / components | Tailwind tokens; `Tabs variant="line"`, `Section`, `Alert`, `Button`, `PostingStatusBadge` | DESIGN.md primitives only; no new tokens or primitives |
| Testing | Vitest + RTL + user-event + MSW (existing stateful `createDiscoveryApi`) | The fake parses every body with contract schemas |

## API contract gaps

None identified. Phase 2 reuses `POST /v1/job-postings/links` (api-contract.md, Phase 2).

## Screen-to-endpoint mapping

| Screen / component | Method | Endpoint | Auth | Notes |
|---|---|---|---|---|
| Hiring view › Check this job | POST | `/v1/job-postings/links` | session + `x-csrf-token` | Body `{ url }` only (trimmed); 201/200 `{ created, posting }`; 422 `job_link_empty`/`job_link_invalid`; any other failure → C-ERR-2 toast |
| Hiring view frame | — | none | session (RequireSession) | The Hiring view loads no data in Phase 2; Stack posts queries do not run while it is shown |

## Component architecture

`StackPostsPage` (page) owns the URL view and renders `Tabs` with two `TabsContent` panels. Each panel mounts its view only when active. `StackPostsView` is the former page body, moved verbatim. `HiringView` renders `SectionStack > CheckThisJobSection` and runs `useScrollToHash` so `#check-this-job` deep links focus the heading, ready for the Phase 1 hint link.

`features/paste-job-link` holds the shared `PasteJobLinkForm`, a discriminated union on `kind`:
- `add` takes `help`.
- `check` takes `describedBy`.

`AddJobLink` is now a thin `Section` around `kind="add"`. `CheckThisJobSection` is a thin `Section` (id `check-this-job`, focusable h2) around `kind="check"`, and it takes a `hintShown` flag that defaults to false. Phase 1 passes true while C-HP-HINT is rendered. The pure `isLinkedInHost` lives in `model/`. Copy lives in `entities/stack-post/model/hiring-copy.ts` (`hiringCopy`), keyed by deck slot.

```
apps/web/src/
├── entities/stack-post/model/hiring-copy.ts        (new)
├── features/paste-job-link/
│   ├── model/linkedin-host.ts (+ .test.ts)          (new)
│   └── ui/paste-job-link-form.tsx                   (new, extracted)
│       ui/check-this-job-section.tsx                (new)
│       ui/add-job-link.tsx                          (now uses the shared form)
├── pages/stack-posts/ui/stack-posts-page.tsx        (tabs + views)
└── app/__tests__/hiring-view.test.tsx, hiring-view-helpers.tsx (new)
```

## State management plan

| State | Where | Changes on |
|---|---|---|
| Active view | URL `?view=hiring` | Tab activation (push); Back/Forward |
| Field value, field error | `PasteJobLinkForm` local | Typing; submit; server 422 |
| LinkedIn warning (`warnedFor`: trimmed value) | local, `check` only | Submit with a linkedin.com host; cleared on edit or send |
| Result (created posting / existing id) | local | Paste outcome; cleared on next submit; on edit (`check` only) |
| Posting list cache | React Query (`jobPostingsQueryKey` invalidated by the existing hook) | Successful paste |

## API integration layer

Unchanged. `apiRequest` sends the CSRF token from `ensureCsrfToken`, and the repository parses with the contract schema. The `usePasteJobLink` outcomes are unchanged:
- `created` toasts C-LINK-1.
- `existing` shows the C-LINK-2 line.
- 422 shows the field error.
- Anything else, including network failure and the plain 400 for over 2,048 characters, toasts C-ERR-2.

Pending state disables Check link ("Checking…"). Check this job also makes the field read-only and sets `aria-busy` on the form.

## Implementation and tests

Changed files (`git diff --stat c01f56b HEAD`): 11 files, +1271 −144.
- `apps/web/src/features/paste-job-link/ui/paste-job-link-form.tsx` (new). The shared form. For `add` it renders the same markup and behaviour as the old `AddJobLink`. One addition: `submit` ignores a submit while a request is pending, which the disabled button already blocked.
- `apps/web/src/features/paste-job-link/ui/add-job-link.tsx`: now wraps the shared form. The section heading id is generated by `Section` instead of a custom `-heading` id; nothing referenced it.
- `apps/web/src/features/paste-job-link/ui/check-this-job-section.tsx` (new).
- `apps/web/src/features/paste-job-link/model/linkedin-host.ts` and its `.test.ts` (new). The host is `linkedin.com` or ends with `.linkedin.com` after trimming. URL parsing lowercases the host, and a trailing root dot is ignored. Lookalike hosts, and links that mention LinkedIn only in the path or query, do not match.
- `apps/web/src/features/paste-job-link/index.ts`: exports `CheckThisJobSection` and `CHECK_THIS_JOB_SECTION_ID`.
- `apps/web/src/entities/stack-post/model/hiring-copy.ts` (new) and `index.ts`. The deck copy, verbatim: C-HP-VIEW-STACK, -VIEW-HIRING, -VIEWS-SR, -DOC-TITLE, -CHECK-TITLE, -CHECK-HELP, -CHECK-HELP-SOLO, -CHECK-URL-LABEL, -CHECK-CREATED, -CHECK-VIEW, -LI-WARN, -LI-WARN-SEND. Reused unchanged: "Check link", "Checking…", C-LINK-1, C-LINK-2, C-VAL-LINK-1/2, C-ERR-2. `index.ts` was reformatted by prettier.
- `apps/web/src/pages/stack-posts/ui/stack-posts-page.tsx`: adds the tabs. The Stack posts body moved into `StackPostsView` without logic changes, and prettier reformatted the file (it was not prettier-clean on main).
- `apps/web/src/app/__tests__/hiring-view.test.tsx` and `hiring-view-helpers.tsx` (new). 51 integration tests that run the whole app against MSW stateful fakes. The fakes check CSRF and parse bodies with contract schemas, and unhandled requests are errors (setup `onUnhandledFrame: "error"`; `/v1/job-postings/links` goes to `createDiscoveryApi`).

Responsive and design behaviour:
- Tabs: full-width line list, `justify-start overflow-x-auto`, 24px (`gap-6`) above the panel, as on `/postings`.
- Form column: `max-w-xl` at every width, with the button inside the input group, so it is full width at 375 and 576px at the left of the column at 1280.
- Check link is the view's only filled button (D9). Save it anyway is outline `sm`.
- The warning uses `Alert` default (muted fill), `TriangleAlert` in `--warning-text`, and `role="alert"`. The field is not `aria-invalid`.
- The result line is `role="status"` with a wrapping flex row, and the badge comes from `PostingStatusBadge`.
- The warning and the result line fade in over 150ms `cubic-bezier(0.25,1,0.5,1)`; reduced motion turns it off. Neither animates out.
- The field's `aria-describedby` points to the help, the error, the warning and the result.
- The tab panels are named by their tabs. Arrow keys move between tabs.

## Verification evidence

All runs by the Frontend Engineer (author). Directory: `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0007-p2`. Environment: macOS, Node per `.nvmrc`/engines, pnpm 10.14, jsdom. Candidate: `c3c24cb548b808698f8c5b78d4792e9cabc18f99`, clean tree. Run on 2026-10-24 between 19:50Z and 20:10Z.

| Check | Command | Exit | Result |
|---|---|---|---|
| Fast checks (typecheck, lint, test for web and its deps) | `pnpm turbo run typecheck lint test --filter=@eve/web...` | 0 | Tasks 7/7 successful; @eve/web tests: Test Files 113 passed, Tests 2097 passed. Log: `/var/folders/85/_62w7s6936v3_66s0tjcs_kr0000gn/T/kilo/p2-turbo.log` |
| Full web suite | included above (`vitest run` = whole `apps/web` suite) | 0 | 113 files / 2097 tests |
| Prettier on changed files | `npx prettier --check <11 changed files>` | 0 | All matched files use Prettier code style |
| Existing suites before/after the refactor | `pnpm exec vitest run src/app/__tests__/job-postings.test.tsx src/app/__tests__/stack-posts* src/features/paste-job-link` (in apps/web) | 0 | 6 files / 186 tests passed with no test file changed |
| New Phase 2 tests | `pnpm exec vitest run src/app/__tests__/hiring-view.test.tsx` | 0 | 51 passed |

Note: before the first run in this worktree, `@eve/contracts` must be built (`pnpm turbo run build --filter=@eve/contracts`). Turbo does this itself through the `...` filter.

Not run: Playwright E2E, a real backend, and the browser at 375px and 1280px. I did not run the dev server (instructed not to run it in the background), so there was no preview URL and no Designer preview.

## Gherkin scenario coverage

All tests are in `apps/web/src/app/__tests__/hiring-view.test.tsx` (prefix = Gherkin line ID from backend-spec), plus `features/paste-job-link/model/linkedin-host.test.ts`. Every row passed in the runs above.

| Acceptance ID | Tag | Scenario | Responsibility | Test |
|---|---|---|---|---|
| HV:18 | @ac-1.1 | Two views, Stack posts selected | FE tabs | `HV:18 …` |
| HV:25 | @ac-1.1 | Choosing Hiring puts view in URL | FE | `HV:25 … HV:47 Back returns` |
| HV:32 | @ac-1.1 | URL with view=hiring opens Hiring | FE | `HV:32 …` |
| HV:39 | @ac-1.1 | View choice not saved | FE | `HV:39 …` (no write, no storage) |
| HV:47 | @ac-1.1 | Back returns to Stack posts | FE | `HV:25 …` |
| HV:53 | @ac-1.1 | Sidebar unchanged | FE | `HV:53 …` |
| HV:60 | @ac-1.1 | Stack posts view unchanged | FE | `HV:60 …` and every existing `stack-posts-*.test.tsx`, unchanged and passing |
| HV:71 | @ac-1.1 | Missing/empty/unknown view → Stack posts | FE | `HV:71 view=…` (6 values; absent is covered by `HV:60`/existing suites) |
| HV:97 | @ac-1.2 | Phase not shipped shows nothing (Phase 2 row) | FE | `HV:97 / HV:288 …` |
| HV:113 | @ac-1.3 | No session → sign-in, no data | FE | `HV:113 …` |
| HV:120 | @ac-1.3 | Expired session → sign-in, returns to view=hiring | Both (FE part) | `HV:120 …` (asserts `next=/stack-posts?view=hiring&reason=expired`) |
| HV:157 | @ac-1.3 | Successful write toasts (paste row) | Both (FE part) | `HV:157 …`, `CTJ:50 …` |
| HV:169 | @ac-1.3 | Refused write shows API error, keeps input | Both (FE part) | `HV:169 …`, `CTJ:78 …` |
| HV:182 | @ac-1.3 | Network failure → retry error, input kept | FE | `HV:182 …` |
| HV:191 | @ac-1.3 | Keyboard reachable (Phase 2 controls) | FE | `HV:191 / HV:198 …` |
| HV:198 | @ac-1.3 | Accessible names | FE | `HV:191 / HV:198 …` |
| HV:219 | @ac-1.3 | Field error linked and announced | FE | `CTJ:78 / HV:219 …` |
| HV:288 | @ac-1.2/1.4/5.1 | Phase 2 alone: solo help, no links section | FE | `HV:97 / HV:288 …` |
| HV:297 | @ac-1.4 | SOLO exactly when hint not rendered (Phase 2 rows) | FE | `HV:97 / HV:288 …`, `CTJ:29 …` (Phase 1 rows pending Phase 1) |
| HV:334 | @ac-1.1 | Two tabs, different views | FE | `HV:334 …` |
| CTJ:29 | @ac-5.1 | One field, one button, solo help | FE | `CTJ:29 …` |
| CTJ:35 | @ac-5.2 | Existing paste request, `url` + CSRF | Both (FE part) | `CTJ:35 / CTJ:44 …` |
| CTJ:44 | @ac-5.2 | No new field, same endpoint | FE | `CTJ:35 / CTJ:44 …` |
| CTJ:50 | @ac-5.3 | New posting: status, View it, cleared, toast | FE | `CTJ:50 …`, `CTJ:53 …`, `H4 step 5 …` |
| CTJ:59 | @ac-5.3 | Already stored → C-LINK-2 + link | FE | `CTJ:59 …` |
| CTJ:69 | @ac-5.3 | Double submit stores one | Both (FE part: disabled while pending) | `CTJ:69 …` |
| CTJ:78 | @ac-5.3 | Empty/invalid show existing errors, keep input | FE | `CTJ:78 / HV:219 …` (5 inputs). The url input sanitises `"   "` to `""` in the DOM, so the test asserts `input.trim()`. |
| CTJ:93 | @ac-5.2/5.3 | 2,048 characters accepted | Both (FE part) | `CTJ:93 …` |
| CTJ:99 | @ac-5.2/5.3 | 2,049 → plain 400, C-ERR-2, input kept, not invalid | Both (FE part) | `CTJ:99 …` |
| CTJ:109 | @ac-5.3 | Spaces trimmed | BE (FE sends trimmed, as before) | `CTJ:109 …` |
| CTJ:116 | @ac-5.4 | Unsupported host: normal created result | Both (FE part) | `CTJ:116 …` |
| CTJ:126 | @ac-5.5 | linkedin.com warns, sends nothing | FE | `CTJ:126 …` (5 URLs), `linkedin-host.test.ts` |
| CTJ:140 | @ac-5.5/5.4 | Save it anyway sends unchanged | Both (FE part) | `CTJ:140 …`, `H5 step 3 …` |
| CTJ:148 | @ac-5.5 | Edit instead: nothing sent, focus kept | FE | `CTJ:148 …` |
| CTJ:155 | @ac-5.5 | Lookalikes get no warning | FE | `CTJ:155 …` (4 URLs), `linkedin-host.test.ts` |
| CTJ:168 | @ac-5.5 | Warning is client-side only | Both (FE part) | `CTJ:140 …` (request equals any paste) |
| CTJ:183 | @ac-5.6 | Same URL through both forms | Both (FE part: same request) | `CTJ:183 / OUT:156 …` |
| OUT:18 / OUT:164 | @ac-10.3/10.5 | Only allowed hosts; no live network | Both (FE part) | MSW `onUnhandledFrame: "error"` across every test above. `CTJ:140` asserts no linkedin request. |
| OUT:156 | @ac-10.4 | Existing paste form unchanged | Both (FE part) | existing `job-postings.test.tsx` "Add a job link (F3)" unchanged and passing; `CTJ:183 / OUT:156 …`; "the existing paste form does not warn for a LinkedIn link" |

Backend-only rows (CTJ:164, 180, 196, 202, 211, 218; HV:127, 134, 148; OUT:81, 129, 150) have no UI requirement here. Phase 1 and Phase 3 rows are out of scope.

## API state coverage

Check this job makes no read. For its write:
- [x] Loading: button "Checking…" disabled, field read-only, form `aria-busy`.
- [x] Success: toast and result line, or the C-LINK-2 line.
- [x] Empty: not applicable (no list).
- [x] Error: 422 inline, other failures C-ERR-2 toast with the input kept.

## Known risks and trade-offs

- Only the active view is mounted. Switching views unmounts the other one, so a typed paste value is discarded. This matches design-spec "Unsaved input". Stack posts queries refetch on return according to their React Query staleness.
- The `add` form gains one guard (`if (isPasting) return` on submit). It is behaviourally invisible because the submit button is disabled while pending, and every existing test passes.
- Pause variants C-LINK-5–7 and C-LINK-9/9a are still not built in the shared hook, as on main. Check this job renders exactly what the shared hook renders (design-spec H4 step 2 "whenever the shared form shows them").
- The help-text swap to C-HP-CHECK-HELP is a prop (`hintShown`). Phase 1 must pass it only while C-HP-HINT is rendered.
- Because of the reformat, the diff for `stack-posts-page.tsx` is larger than the logic change. Review it with `git diff -w` or by reading `StackPostsView`, which is moved verbatim.

## Blockers and repair handoff

None. No BLOCKER raised.

Known gaps:
- I did not do the visual check at 375px and 1280px in a browser.
- No Designer preview ran, because the dev server was not allowed in the background. The orchestrator should run Designer preview or review against this candidate.
- QA has not run the real-backend integration or Playwright.

## Development setup

```
cd /Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0007-p2
pnpm install
pnpm turbo run build --filter=@eve/contracts
pnpm --filter @eve/web dev        # http://localhost:5173, proxies /v1 to API_PROXY_TARGET (default http://localhost:3000)
pnpm --filter @eve/web exec vitest run src/app/__tests__/hiring-view.test.tsx
```

Open `/stack-posts?view=hiring`.

## Cost

Mode: reporting_only. Estimate unavailable: I have no shared whole-feature estimate and no pricing telemetry. Actual cost unavailable.

## Commits

- `824843e` EPIC-0007 Phase 2: extract PasteJobLinkForm; add Check this job section and linkedin.com warning
- `c3c24cb` EPIC-0007 Phase 2: Stack posts | Hiring line tabs (?view=hiring) with Check this job

Final HEAD: `c3c24cb548b808698f8c5b78d4792e9cabc18f99`
