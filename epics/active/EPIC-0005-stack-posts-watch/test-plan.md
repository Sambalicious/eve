# EPIC-0005 QA report: Stack posts watch

**Verdict: PASS.** No blocking findings. 9 `@manual` race scenarios stay pending manual execution, as the Gherkin intends. All findings are Low or Info.

Actor: qa-session (QA Engineer). I did not write any part of this candidate.

Candidate: `feat/epic-0005-stack-posts` @ `91ce7e6cc26eaa0e6d77d7b8807e568682c04a7d`. `git archive` sha256 `1d6830eb7849975b6b6dd49762905b416e3b36d25a8a6eb23057309c699617b6` matched at the start.

During the run the branch gained `b2eb180` (DevOps, docs only: `devops-config.md`, +314 lines). `git diff 91ce7e6 b2eb180 -- apps packages` is empty, so every result below also holds for `b2eb180`.

Work dir: detached scratch worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/e5-qa` at 91ce7e6. W was not modified, except for committing `test-plan.md` (see the end of this report). Time: 2026-10-22 07:44–08:20 UTC. Host load average was 16–25 on 14 cores, so I ran heavy suites one at a time.

Input hashes (sha256, first 16 hex):

| Input | Hash |
|---|---|
| prd.r1.md | `01bbbbb78d231723` |
| api-contract.md | `bae749c9fadbb2f9` |
| backend-spec.md | `b4c8d1c43a6b5875` |
| frontend-spec.md | `80b6602ea40a53cc` |
| copy-deck.md | `e74dea211bb4fab3` |
| seo-plan.md | `7618c8f33334b727` |
| `cat gherkin/*.feature` | `48a962275462b7c8` |

Tools: Node v26.6.0, Docker 28.3.2, Postgres 17-alpine, pg-boss 12.38.0, Vitest 5.0.5, playwright-core 1.64.1 (headless Chromium).

## Test strategy

- **Tier 1, static, unit and component.** Typechecks, lint, contracts tests, API unit tests, and web Vitest/RTL tests with contract MSW handlers. The web tests are mocked component checks, not integration evidence.
- **Tier 2, integration.** The author integration specs run a real Nest API with real session and CSRF, Testcontainers Postgres through the runtime role, and real pg-boss. The production Alert feed client is pointed at a local feed server.
- **Real-stack pass (mine).** Built API and worker from `dist` on the host, Postgres in compose project `ja-e5-qa`, and my own fake Google Alerts feed server on 127.0.0.1:8099 behind the production `ALERT_FEED_TEST_ORIGIN` seam. The allowlist check still runs on the real `https://www.google.com/alerts/feeds/…` URL. Requests went through HTTP with a synthetic session row. A scheduled read ran by enqueueing `stack-posts.read` through pg-boss, picked up by the real worker. The daily summary was rendered by the real `NotificationSender` with an in-process capture mailer: no SMTP, no Gmail.
- **Tier 3, UI journey.** Vite dev (`apps/web`) proxied to the real API, with my own headless Chromium. No route interception and no MSW. The session cookie was injected; Google OAuth was not exercised.

Declared doubles:

| Double | Replaces | Limit |
|---|---|---|
| Fake feed server | Google Alerts | Proves nothing about real Google feed shapes. PRD open question 2 stays open. |
| Capture mailer | Gmail | Does not cover SMTP transport; the existing notifications compose test covers that. |
| Synthetic session | Google sign-in | The OAuth flow is not exercised. |

No real Google, LinkedIn, Gmail or Anthropic was contacted. `ANTHROPIC_API_KEY` was empty.

## Pre-gate

| Check | Result |
|---|---|
| W clean at 91ce7e6 | Yes: `git status --short` empty, HEAD 91ce7e6 |
| `git fetch origin` then `git merge-tree --write-tree HEAD origin/main` (origin/main `ec13181`) | Exit 0, tree `270c93f4…`, no conflicts |
| Migration numbers | 0001–0013 unique. `0004` has two files: `0004-discovery.ts` and its `.seed.ts` data file, which is not a migration entry. `index.ts` registers 13 in order. |

## Execution evidence (full suite, run by me)

Working dir: scratch worktree. Logs: `RUN_ROOT/logs/qa-*.log`.

| Check | Command | Exit | Result | Log |
|---|---|---|---|---|
| Install | `pnpm install --frozen-lockfile` | 0 | pass | qa-install.log |
| Contracts build | `pnpm --filter @eve/contracts build` | 0 | pass | qa-contracts-build.log |
| Contracts test | `packages/contracts: pnpm test` | 0 | 9 files, **372 passed**, 0 failed, 0 skipped | qa-contracts-test.log |
| Contracts typecheck | `pnpm typecheck` | 0 | clean | qa-contracts-tsc.log |
| API typecheck | `apps/api: pnpm typecheck` | 0 | clean | qa-api-tsc.log |
| API unit | `pnpm test:unit` | 0 | 56 files, **2795 passed** | qa-api-unit.log |
| API integration (Testcontainers) | `pnpm test:int` | 0 | 36 files, **1079 passed**, 0 failed. The previously reported flake in `submission.int-spec.ts` did not occur. | qa-api-int.log |
| Web test | `apps/web: pnpm test` | 0 | 69 files, **1225 passed** | qa-web-test.log |
| Web typecheck | `pnpm typecheck` | 0 | clean | qa-web-tsc.log |
| Lint | `pnpm lint --force` (uncached, 3 packages) | 0 | 3/3 | qa-lint.log |
| EPIC-0005 verbose subsets | `vitest --reporter=verbose` on the stack-posts unit, int and contracts files | 0 | unit 148, int 85, contracts 74, all passed; used for the coverage map | qa-e5-*-verbose.log |
| API build / web build | `pnpm build`; `vite build` to a temp dir | 0 | pass | qa-api-build.log, qa-web-build.log |

Totals: **5471 automated tests passed, 0 failed, 0 skipped.**

### Real-stack HTTP pass: 78/78 PASS

Script `RUN_ROOT/qa/http-check.mjs`, log `logs/qa-http-part1.log`.

First runs had 5, then 1, harness failures:
- response key order;
- `/__hits` counting itself;
- no fake route for `/1/42`;
- wrong seed column names (`source_feed_id`, explicit `id`);
- removed-feed post searched on page 1 only, after 100 newer seeded posts.

I fixed each one in the harness and confirmed it against the database. None was a product defect. I reset the DB before each rerun.

Verified on the real stack:

- **Session and CSRF.** No session gives 401 `unauthenticated` with a body of only `code` and `message`, also for writes, before the CSRF check. A missing CSRF token gives 403 `csrf_invalid` and stores nothing.
- **Initial state.** `GET /alert-feeds` returns `{verification:null, feeds:[], limit:10}` with `no-store`. An empty list returns `totalPages 0`.
- **409 before verification.** The exact contract message, with zero feed requests and nothing stored.
- **Verification.**
  - Field errors: `missing`, `invalid` (2026-02-30), `future_date` (tomorrow WAT), blank basis, 501 characters, and both fields missing together.
  - An unknown key returns 400 without `fieldErrors`.
  - Today in WAT is accepted and the basis is stored trimmed.
  - Leap-day upsert leaves one row. An invalid update keeps the previous record.
- **URL and label validation.** 11 bad URL shapes (http, bare host, `:443`, trailing slash, query, fragment, userinfo, non-digits, missing run, over 512, empty) and a 61-character label are all refused with zero feed requests.
- **Registration success.**
  - 201 with the full trimmed URL in `feed.url`, the label trimmed, `…100001`, `storedPosts 2`, `cache-control: no-store`, and exactly 1 feed request.
  - An RSS 2.0 feed with a blank label gives label null and `storedPosts 1`.
  - An empty feed gives `storedPosts 0`.
  - A duplicate (after trimming) is refused with no request.
  - D-E5-2: `/1/42` is masked as `…142`.
- **Each reason code.** One request each, no retry, no redirect followed, nothing stored:

  | Fake reply | Code |
  |---|---|
  | 404, 500 | `unexpected_response` |
  | 301, 302 | `redirected` (the 301 target was not requested) |
  | HTML, XXE/DOCTYPE | `not_a_feed` |
  | 2.5 MiB stream | `too_large` |
  | hang (10.0 s) | `timed_out` |
  | socket reset | `not_reachable` |

- **Masks.** `GET /alert-feeds` lists the feeds oldest first, carries masks only, has no `url` key and no `/alerts/feeds/` anywhere.
- **Posts list.**
  - The job link is ignored and the `?utm` query is stripped from the canonical URL.
  - `<b>` tags are stripped from titles.
  - Source is label plus mask; `dateKind` is `posted` or `found`; an RSS item becomes kind `article`.
  - 7 invalid `?page=` values return 400 `page/invalid`.
  - A page past the end returns `[]` with the real totals.
  - 103 posts give 50/50/3 with no duplicates and dates descending.
  - Seeded posts and the removed feed's posts have `source: null`.
- **Limit and removal.**
  - An 11th feed gives `limit_reached` with no request; a duplicate at the limit also gives `limit_reached`.
  - DELETE returns 204, and 204 again (idempotent). A non-UUID id gives 400; a missing CSRF token gives 403.
  - Posts stay after their feed is removed, and the freed slot registers again.
- **E4.** No non-201 response body contains a full feed URL.

### Worker and scheduled read (real pg-boss)

Logs: `logs/qa-http-part1.log` and the inline evidence below. The worker ran from `dist` via the heartbeat shim `RUN_ROOT/qa/heartbeat-shim.mjs`, because the heartbeat path `/app/run` exists only inside the container.

- **Schedule and queue.** `pgboss.schedule` holds `stack-posts.read | 0 2,8,14,20 * * * | Africa/Lagos`. The queue is `singleton` with `retry_limit 0`.
- **First read.** The job completed with run row `completed | feeds_read 3 | feeds_failed 7 | posts_stored 1`. The 7 failing feeds now have `unexpected_response`; the healthy feeds have a new `last_read_at`. The new post's `source_feed_id` is set.
- **Second read after saving criteria (NestJS, Next.js, React, C#).** The new post matched `{NestJS}`. The earlier post kept `{}`, so stored matches are not recomputed.
- **Global pause.** The run row is `skipped_global_pause | 0 | 0 | 0` with zero feed requests (the fake server's hit counts did not change).

### Daily summary render (real `NotificationSender`, capture mailer)

Evidence: `RUN_ROOT/qa/summary-2026-10-22.json`, `summary-2026-10-23.json`, `logs/qa-summary-*.log`.

First summary, `sent:1`:
- The preheader is `0 skipped, 0 failed, 0 uncertain, 105 new Stack posts.`
- The Stack posts section sits before Spend and opens with C-SP-EMAIL-LINKS-INTRO and the LinkedIn, Google posts and Google articles links (`C%23` encoded).
- `New Stack posts: 105` is followed by 10 items, each with a title link and a `Posted` or `Found` date, then `95 more on your Stack posts page`.
- `Failing Alert feeds` lists `Alert feed (…100004): Unexpected response` and the other failing feeds.
- Checks:
  - no `SNIPPET-SENTINEL` text in the plain text or the HTML (D-E5-4);
  - no `/alerts/feeds/` in either;
  - the injection title appears as text with no `<script>`;
  - all 13 external anchors have `target="_blank" rel="noopener noreferrer"`.

Second summary, next day: the count is `0 new Stack posts.` and the section reads "No new Stack posts.". So the D-E5-3 boundary moved to the previous send.

### Concurrency on the real stack

Script `RUN_ROOT/qa/race.cjs`, log `logs/qa-race.log`.

- 5 parallel POSTs of the same URL gave one 201 and four `duplicate`; one feed row.
- 8 parallel POSTs for 6 free slots gave six 201 and two `limit_reached`; exactly 10 feeds.
- One shared post row results.

### UI journey (real web, API and Postgres): 26 + 12 PASS

Scripts `RUN_ROOT/qa/ui-check.mjs` and `ui-check2.mjs`. Logs `logs/qa-ui.log` and `logs/qa-ui-2.log`. Screenshots `reports/qa-stack-posts-1280.png` and `reports/qa-stack-posts-375.png`.

The first script had 6 harness failures:
- The DOM leak scan matched the URL input's placeholder `https://www.google.com/alerts/feeds/…`, which is expected copy and has no digits. A rescan for `/alerts/feeds/\d` found nothing.
- The duplicate and redirect steps ran after the slot count was already 10, so the API correctly answered `limit_reached`.
- The paging step clicked an ambiguous "Next" locator.

The second script covered each corrected case: 12/12 pass.

Verified in the browser:
- Signed out, `/stack-posts` redirects to `/sign-in?next=%2Fstack-posts` (E2).
- Title "Stack posts · Eve" and the headings Stack posts, Search links, Alert feeds, Posts, in order.
- The sidebar marks Stack posts as the current page.
- Every LinkedIn and Google link (53) has `target="_blank" rel="noopener noreferrer"`.
- Masked rows show; the injection title renders as text.
- "Page 1 of 3"; "Removed feed" shown for posts without a feed.
- At 10 feeds, "The limit is 10 Alert feeds. Remove one to add another." shows.
- Remove through the dialog frees a slot.
- Add shows "Alert feed added.", clears the input, and leaves no full URL in the DOM, `localStorage` or `sessionStorage` (E5).
- Duplicate shows "This feed is already registered." and keeps the typed URL.
- Refusals show "Redirected (not followed)", "Unexpected response", "Not a feed", "Too large" and "Not reachable".
- The Next link goes to `?page=2` ("Page 2 of 3"); `?page=999` shows the last page; `?page=abc` shows page 1.
- History holds only `?page=` (E6). The title stays constant (E10). No JSON-LD, OG or Twitter tags.
- At 375 px: 2-line snippet clamp and no horizontal overflow.
- The browser made no request off 127.0.0.1.

## SEO checks E1–E10

| ID | Result | Evidence |
|---|---|---|
| E1 | PASS | `curl /stack-posts` returns a 916-byte shell with `noindex, nofollow`. No feed, post or criteria strings. |
| E2 | PASS | Signed out, the browser lands on the sign-in page with no data. |
| E3 | PASS | Both GET routes return 401 with a body of `{code,message}` only. |
| E4 | PASS | Full URL appears only in the 201 (with `no-store`). All other response bodies were scanned; integration-spec log assertion; API logs show only id and mask (`…100001`, `…000404`). |
| E5 | PASS | DOM, `localStorage` and `sessionStorage` hold no `/alerts/feeds/\d` after "Alert feed added."; input cleared. |
| E6 | PASS | Navigation history holds only `?page=N`. |
| E7 | PASS | Every external link has `rel="noopener noreferrer"` (web, email and integration tests). |
| E8 | PASS | Rendered email has no snippet, no feed URL, failing lines show label and mask, titles escaped. |
| E9 | PASS | `vite build` output has no robots.txt or sitemap, no `alerts/feeds/<digits>`, and `index.html` keeps `noindex, nofollow` with no `stack-posts` data. |
| E10 | PASS | Title constant across states, `?page`, and writes. No JSON-LD, OG or Twitter tags. |

## Gherkin coverage check

274 scenarios (47 Outlines). Footer counts match the actual scenario count in all 9 files.

I audited the map against the `backend-spec.md` and `frontend-spec.md` coverage tables. I spot-checked named tests in the verbose logs and the web test sources; every named test exists and passed.

Status key:
- **Pass**: a dedicated automated test passed on this candidate.
- **Pass (+RS)**: also verified on my real stack.
- **Construction**: no dedicated test; holds by design.
- **Pending manual**: `@manual`.

| Feature file | Scenarios | Pass | of which +RS | Construction only | Pending manual |
|---|---|---|---|---|---|
| stack-posts-page | 21 | 20 | 9 | 1 (second-tab write reflected after reload) | 0 |
| search-links | 34 | 34 | 6 | 0 | 0 |
| alert-feed-verification | 29 | 27 | 14 | 1 (two tabs, last save wins) | 1 |
| alert-feeds | 67 | 63 | 34 | 0 | 4 |
| stack-post-ingestion | 41 | 39 | 12 | 1 (retention-deleted post stored again as new) | 1 |
| posts-list | 26 | 24 | 15 | 1 (new posts appear only after reload) | 1 |
| daily-summary | 30 | 29 | 12 | 0 | 1 |
| daily-summary-new-posts | 8 | 8 | 2 | 0 | 0 |
| outbound-and-separation | 17 | 16 | 4 | 0 | 1 |
| **Total** | **274** | **260** | **108** | **4** | **9** |

By path tag, the 260 passes cover every `@happy`, `@sad`, `@validation`, `@boundary`, `@permission`, `@duplicate` and `@empty-state` scenario. All automated `@concurrent` scenarios pass; the two-tab verification race is construction only.

Partial row coverage within passing Outlines, accepted because the logic is shared:
- search-links reserved-character Outline: the `.NET` row has a contracts test (`encodes .NET in every link`) but no web render test.
- Groups-of-8 Outline: 6 of 9 rows are rendered in web tests; all 9 are covered by the `buildStackSearchGroups` contracts tests.
- Unreal calendar dates: covered at the unit level in web (jsdom cannot hold them) and through the API on my real stack.
- posts-list "one-line snippet takes one line at 375 px": not measured by the author; I checked the clamp class and the absence of overflow at 375 px. The visual height belongs to Designer review.

The 9 `@manual` scenarios (pending; each needs a controlled timing harness):
1. alert-feed-verification: registration sent at the same moment as the first verification.
2. alert-feeds: two registrations of the same URL at the same moment. I probed this on the real stack (5 parallel: one stored) and the integration test covers it, but the tag stays.
3. alert-feeds: two registrations competing for the 10th slot. Real-stack probe (8 parallel: exactly 10) plus integration test; tag stays.
4. alert-feeds: removing a feed while a scheduled run is reading it. The integration test covers the retry-wait variant.
5. alert-feeds: a scheduled run and a registration fetch for different feeds do not block each other.
6. stack-post-ingestion: registration fetch and scheduled read storing the same post at once.
7. posts-list: paging while retention deletes rows.
8. daily-summary: a post stored while the summary is rendering. A boundary unit test covers the claim edge.
9. outbound-and-separation: a feed read concurrent with discovery.

**PRD AC gaps.** I cross-checked the README AC map: every AC 1.1–9.3 has at least one scenario. No missing scenario found.

## Findings

| ID | Severity | AC | Expected | Actual | Evidence | Owner | Category |
|---|---|---|---|---|---|---|---|
| F-QA-E5-01 | Low | 3.4, 1.2, 5.8, 7.1 | Each scenario has a dedicated executable test, or is tagged `@manual` | 4 scenarios are covered only by construction: two tabs last save wins (alert-feed-verification); second-tab write reflected after reload (stack-posts-page); retention-deleted post stored again as new (stack-post-ingestion); new posts appear only after reload (posts-list) | backend-spec.md and frontend-spec.md coverage tables ("not separately tested" / "not separately automated") | backend-engineer (verification, retention re-store); frontend-engineer (reload rows) | test |
| F-QA-E5-02 | Low | 1.2 (page states) | Alert feeds load-error state has a test, like Search links and Posts | Implemented (`LoadErrorAlert`) but untested | frontend-spec.md "API state coverage" | frontend-engineer | test |
| F-QA-E5-03 | Info | — (docs) | EPIC-0005 contract labelled v1.14.0, matching the EPIC-0001 changelog after the rebase | `api-contract.md` lines 3, 41, 274 and code comments still say v1.13.0 | integration-8a-report.md "Docs follow-up"; `grep v1.13.0 api-contract.md` | backend-engineer | docs |
| F-QA-E5-04 | Info | 5.5, 8.2 | Candidate decides the PENDING copy | C-SP-UNTITLED-POST / -ARTICLE and the mask on labelled email failure lines are built as the deck proposes ("Untitled LinkedIn post"; `React posts (…654321): …`). Not a defect; the decision is still open. | copy-deck.md lines 170, 171, 209 | gherkin (route to PM / Candidate) | requirement |
| F-QA-E5-05 | Info | 6.7, PRD OQ2 | Feed parsing confirmed against a sanitised real Google Alerts feed | Fixtures, the integration fake and my fake server are all synthetic. Live Google shape is unproven. | backend-report.md Gaps; this report "Declared doubles" | backend-engineer (with the Candidate supplying a sample) | evidence |

No `BLOCKER[...]` items. No product code defect found. I authored no product or test code in W. My harness scripts live under `RUN_ROOT/qa/` and are not part of the candidate.

## Edge cases and adversarial scenarios (exercised or noted)

- **Feed content.**
  - Exercised: `<script>` and HTML in titles, an XXE/DOCTYPE feed, an endless stream, a hang to the timeout, socket reset, redirect to another host, a Google redirect wrapping a job link, a `?utm` query on canonical URLs.
  - Not exercised: a non-UTF-8 feed encoding.
- **Masks.** Short digit runs (`/1/42` gives `…142`; `/9000/5` gives `…90005`, fewer than 6 digits because the URL has only 5).
- **Concurrency.** Parallel duplicate registrations and a race for the 10th slot (verified). A summary claim racing a store is unit-covered only.
- **Paging.** Past the end, invalid values, 2,000-post boundary (integration), retention during paging (`@manual`).
- **Pause.** Global pause skips reads but allows registration. Cost pause does not stop reads (integration).

## Risk areas

- **Real Google Alerts feed shape** (redirect `url` parameter, Atom `type="html"`): every fixture is synthetic.
- **Daily summary window (D-E5-3)** depends on `claimed_at` ordering across failed and disabled sends. It is well covered by integration, but it is time logic.
- **Retention at 2,000 posts and 90 days** running alongside reads and paging: there is no shared lock by design.
- **Registration fetch inside the request** (up to 10 s): the API thread waits, and a slow Google answer blocks the user's form for that long.
- **Worker heartbeat path** `/app/run` is container-only. Fine in compose, but any host-run worker needs it. Not EPIC-0005 scope.

## Coverage gaps (manual, monitoring)

- The 9 `@manual` race scenarios.
- Live Google feed sample (F-QA-E5-05).
- Real SMTP delivery of the new section: the existing notifications compose test covers the transport, not the new section.
- Visual review at 375/1280: Designer review owns it; my screenshots are attached.

## Regression safety net

1. `GET /v1/stack-posts` and `/alert-feeds` without a session return 401; with a session, 200 with `no-store`.
2. Registration with a valid feed returns 201 with `url` only in that body; `GET /alert-feeds` returns masks only.
3. `stack-posts.read` is scheduled at `0 2,8,14,20 * * *` Africa/Lagos as a singleton with retry 0, and a run records a `stack_post_run` row.
4. Daily summary renders the Stack posts section before Spend with no snippet and no feed URL.
5. The `/stack-posts` page loads with its three sections, and no browser request leaves the origin.

## Definition of done

- Required automated checks pass on the candidate: 5471/5471.
- Real-stack HTTP 78/78, UI 38/38, SEO E1–E10 all pass.
- 9 `@manual` scenarios are pending a named human executor.
- Findings are Low or Info.

QA verification is not merge or deploy approval.

## Teardown

- Compose project `ja-e5-qa` was taken down with `-v`; 0 containers, volumes or networks remain.
- API, worker, Vite and fake feed processes are stopped; ports 3927, 5937, 8099 and 55433 are free.
- The Playwright MCP page is closed. The temp dirs and the temp file in the scratch worktree are deleted.
- The scratch worktree is removed (see the final note).
- `eve_*` and `ja-s08d-qa` containers were not touched.

## Cost

Mode `reporting_only`. Estimate unavailable (no pricing or usage telemetry). Actual cost unavailable.

## TL;DR for downstream agents

QA verified `feat/epic-0005-stack-posts` @ 91ce7e6, which is also valid for b2eb180 (docs-only change). Verdict **PASS**.

- Full suite green: contracts 372, API unit 2795, API integration 1079, web 1225, typechecks and lint.
- Real stack: Postgres, built API and worker, fake feed server and real web passed 78 HTTP checks, the worker-driven scheduled read, pause skip, summary render and 38 UI checks.
- SEO E1–E10 pass.
- 260/274 scenarios have passing automated tests, 4 hold only by construction (F-QA-E5-01), and 9 are `@manual` pending.
- No blockers. Low test gaps go to backend-engineer and frontend-engineer; Info items go to the backend docs owner and the PM/Candidate.

Next controller route: Security (in parallel), then a fresh independent code review.
