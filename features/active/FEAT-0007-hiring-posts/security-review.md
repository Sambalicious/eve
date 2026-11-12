# Security review: EPIC-0007 Phase 2 candidate verdict (step 7)

Reviewer: fresh Security session. I did not write `threat-model.md` and authored no candidate code or tests.
Candidate: `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0007-p2`, branch `feat/epic-0007-phase2`, HEAD `40771bf67bdd7e99dea048ab327a941fdbc09975`, base `origin/main` `c01f56b`. Working tree clean before and after review (`git status --short` empty).
Scope reviewed: the full `git diff c01f56b..40771bf` (32 files, +2879/−162): web Phase 2 UI, the new `apps/e2e` package, `apps/api/test/qa-check-this-job-paste.int-spec.ts`, the blocked-applications repair, and `pnpm-lock.yaml`.
Inputs: `threat-model.md` (P2-1 to P2-10), `api-contract.md`, `architecture.r1.md`, QA evidence `.runs/epic-0007-p2b/reports/qa-gate.md` (r2, same HEAD).

## TL;DR

**Verdict: PASS.** No Critical, High or Medium findings, and no blockers. The Phase 2 product diff is client-side only: `git diff --quiet c01f56b..40771bf -- apps/api/src packages` exits 0, so the paste route, `checkPastedLink`, `ingestPastedLink`, `locateAts` and `board-http.ts` are unchanged. The new form reuses `usePasteJobLink` (CSRF header, schema-parsed response). Its only dynamic link target is `/postings/${id}`. It has no HTML sinks, reads no URL state into the field, and logs nothing. All ten P2 checks pass with evidence. Where the candidate's own tests did not cover a required case (P2-2b loopback, metadata IP and redirect hosts; P2-4b hostile `applyUrl`; P2-5c hostile title), I ran scratch probes on a detached copy of 40771bf and they passed. The blocked-applications repair changes only client cache invalidation. The server still refuses approval of a declined hold under a row lock, so a declined posting cannot be submitted. The E2E harness runs by default against a throwaway Postgres bound to 127.0.0.1 with synthetic secrets and blocks all live outbound calls. Its opt-in "bring your own stack" mode has no locality guard on a destructive admin URL (SEC-P2-01, Low). Four Low findings in total, all follow-ups.

## Threat model

| Actor | Attack vector | Potential impact | Likelihood |
|---|---|---|---|
| External site or email sender | Lures a signed-in Candidate to `/stack-posts?view=hiring&url=…#…` and hopes the new form pre-fills and auto-submits (CSRF through UI state) | Postings stored in the victim's name; spend | Low: no URL read into the field, explicit submit only, server CSRF unchanged (P2-1) |
| Malicious Candidate | Pastes loopback, metadata-IP, redirecting or LinkedIn URLs to make the api fetch internal hosts (SSRF) | Internal service or cloud-metadata read | Low: api product code unchanged; probe shows no outbound request for any non-ATS host (P2-2) |
| Hostile ATS or hostile pasted value | `javascript:` in `applyUrl`/`applicationUrl`, HTML in `title`/`skipDetail` reaching the result line | Stored XSS or phishing link in the dashboard | Low: links built from `posting.id` only; React text rendering; probe confirms (P2-4, P2-5) |
| Developer or CI misconfiguration | Runs the E2E suite in `E2E_BASE_URL` mode with `E2E_DATABASE_ADMIN_URL` pointing at a shared or production database | `resetPostings()` deletes every `candidate_posting`, unreferenced `job_posting` and posting `ai_call` row | Low: requires deliberately supplying superuser credentials (SEC-P2-01) |
| Second browser tab (stale UI) | Approves a same-company hold already declined elsewhere, now that the refused card stays on screen | A declined posting queued for submission | Very low: server refuses with `posting_declined` under `FOR UPDATE`; tests pass |

## Per-check evidence (threat-model "Required checks for the Phase 2 candidate review")

| ID | Result | Evidence |
|---|---|---|
| **P2-1** CSRF through the new entry | **Pass** | (a) `grep -rnE 'fetch\(\|XMLHttpRequest\|apiRequest\|dangerouslySetInnerHTML\|innerHTML\|console\.\|window\.open\|href=\|location' apps/web/src/features/paste-job-link/ui apps/web/src/pages/stack-posts` → only `refetch()` matches, no network or DOM sinks. The form calls `usePasteJobLink` (`paste-job-link-form.tsx:53`) → `pasteJobLink(url, await ensureCsrfToken(...))` (`use-paste-job-link.ts:29`) → `apiRequest(JOB_POSTING_LINKS_PATH, { method: "POST", csrfToken, json: { url } })` (`entities/job-posting/api/…:46`). (b) Search-param reads in scope: only `params.get("view")` (`stack-posts-page.tsx:54`) and the existing `params.get("page")` (`:118`). `useScrollToHash` uses the hash only as an element id to scroll and focus to; it never writes a value. Field state starts as `""` (`paste-job-link-form.tsx:46`). The only send triggers are `onSubmit` (`:76`) and the "Save it anyway" `onClick` (`:167`). Scratch probe: opening `/stack-posts?view=hiring&url=<secret>&check=1#<secret>` leaves the field empty and sends no paste after 300 ms. (c) `hiring-view.test.tsx:280` asserts method `POST`, path `/v1/job-postings/links`, body `{ url }` and `x-csrf-token == TEST_CSRF_TOKEN`. `AddJobLink` and Check this job now render the same `PasteJobLinkForm`, so the request is identical by construction. E2E OUT-05 shows the `/postings` form sends `[{ url }]`, and CTJ-02 shows the CSRF header. (d) Scratch api probe on 40771bf: `POST /v1/job-postings/links` with the session cookie and no `x-csrf-token` → `403 csrf_invalid`, no new `job_posting` row, `OutboundRecorder.urls == []`. E2E HV-T1 (wrong token → 403, 0 postings) and HV-T2 (no session → 401 before CSRF) passed in the QA run. |
| **P2-2** SSRF | **Pass** | (a) `git diff --quiet c01f56b..40771bf -- apps/api/src packages` → exit 0. The only `apps/api` change is the test file. (b) The candidate's QA gap test covers `https://www.linkedin.com/jobs/view/…` (`qa-check-this-job-paste.int-spec.ts:156-174`, `outbound.urls == []`, `unsupported_application_system`), and `discovery.int-spec.ts:235` covers an unsupported host. The candidate has no test for loopback, metadata IP or redirect hosts, so I ran a scratch int test on 40771bf (real Nest, Postgres, `OutboundRecorder`, plus a listener on `:5432`, `169.254`, `redirect.example` and `linkedin`). `https://www.linkedin.com/posts/x`, `https://uk.linkedin.com/jobs/view/1`, `http://127.0.0.1:5432/`, `http://169.254.169.254/latest/meta-data/`, `https://redirect.example/job/1` (MSW 302 handler installed) and `http://localhost:5432/x` all returned 201 `pasted_link` / `unsupported_application_system` with no outbound or suspicious request. Result: 7/7 passed (6 SSRF cases plus CSRF). See SEC-P2-03 for the missing committed test. (c) Web MSW: `apps/web/src/shared/testing/setup.ts:17` calls `server.listen({ onUnhandledFrame: "error" })`, the msw 3 name for `onUnhandledRequest` (verified in msw 3.0.3 `shared-options.d.ts:10-15`). E2E OUT-01 and OUT-03 show no browser request to linkedin.com or google.com, with or without the warning. (d) `apps/api/src/discovery/sources/board-http.ts:6` `BOARD_API_HOSTS`, `:40` host and `https://` check, `:68` `redirect: "error"`: present and unchanged. |
| **P2-3** Path tampering in ATS host | **Pass (Low finding remains open)** | `ats-lookup.ts` and `locateAts` do not appear in the diff (API diff empty). The pre-existing Low (`..` board or job id) stays open as SEC-P2-04. |
| **P2-4** Open redirect / `javascript:` in result link | **Pass** | (a) The only `to=` targets in the new UI are `` `/postings/${result.posting.id}` `` (`paste-job-link-form.tsx:183`) and `` `/postings/${result.postingId}` `` (`:194`). The id comes from `pasteJobLinkResponseSchema` (`z.uuid()`). No `href`, `window.open` or `location` uses `applyUrl`, `applicationUrl` or the field value. The warning panel (`:150-171`) has no link. (b) The candidate has no test with a hostile `applyUrl`, so I ran a scratch web test: an MSW 201 with `applicationUrl: "javascript:alert(1)"`, `applyUrl: "javascript:alert(2)"`. No anchor anywhere on the page had a `javascript:` href, and every anchor in the Check this job region starts with `/postings/`. Passed. (c) The pasted value is never bound to `href`. E2E CTJ-01 and CTJ-03 assert `href == /postings/<id>`. |
| **P2-5** XSS from posting data | **Pass** | (a) `git diff … -- apps/web/src \| grep '^+' \| grep -E 'dangerouslySetInnerHTML\|innerHTML\|insertAdjacentHTML'` → none. (b) The result line renders a fixed string, `PostingStatusBadge` (enum map) and a router `Link` with fixed text. No `aria-label` or `title` is built from posting data. (c) Scratch web test with `title: "<img src=x onerror=alert(1)>"` and `company`/`skipDetail: '"><svg onload=…>'`: `img[src=x]` and `svg[onload]` absent, no raw `<img src=x` in `innerHTML`. Passed. In practice the Phase 2 result line does not render title or skipDetail at all. |
| **P2-6** LinkedIn warning not a control | **Pass** | `linkedin-host.ts:9-16`: `new URL(input.trim())`, `hostname.replace(/\.$/, "")`, `=== "linkedin.com" \|\| endsWith(".linkedin.com")`. It strips a trailing dot, which was suggested and is implemented. `linkedin-host.test.ts`: 6 positive (incl. `linkedin.com.`) and 6 negative (`notlinkedin.com`, `linkedin.com.evil.example`, `?ref=linkedin.com`, a Greenhouse board named linkedin) → 12/12. (b) The flag only gates a confirmation step (`paste-job-link-form.tsx:86-90`). The confirmed send passes the same trimmed `warnedFor` string to `paste()` (`:167`, `:71-73`). `hiring-view.test.tsx:540-575` asserts the sent body is exactly `{ url }`. The server result for LinkedIn is unchanged (P2-2 probe). |
| **P2-7** Rate / spend amplification | **Pass** | (a) `disabled={isPasting}` and `aria-busy` on submit (`:143-144`), a guard `if (isPasting) return` in `submit` (`:77`), "Save it anyway" disabled while pending (`:166`). `hiring-view.test.tsx:385` "double-submitting sends one request" passed (95/95 web tests in my run of `paste-job-link`, `hiring-view` and `blocked-applications`). (b) Idempotency: `discovery.int-spec.ts:222` (same URL with `?utm_source` → 200, `created:false`, no outbound) and the QA gap test (`:168-173`) passed (my api run: 4 files, 211/211). Cost pause holds (gap test `:177-190`, no `ai_call`, no spend). (c) The request body is `{ url }` only (`entities/job-posting/api:46`). No new header or field. |
| **P2-8** Tenancy | **Pass** | `cross-candidate.cases.ts:26` covers `POST /v1/job-postings/links` (B pastes A's link → B's own row) and passed in my api run. QA gap test `:193-215`: B's second paste returns `created: true`. E2E CTJ-18 and CTJ-19 pass. No new query keys: the hook invalidates the existing `jobPostingsQueryKey`. |
| **P2-9** Reflected `?view=` | **Pass** | `readView` (`stack-posts-page.tsx:43-44`) compares to the literal `"hiring"`. The raw value is never rendered. The document title comes from `h.docTitle` / `c.pageTitle` (`:55`). `hiring-view.test.tsx:133-155` covers `view=%3Cscript%3E…` → Stack view, no alert. Scratch probe: no `<script>` text and no `script` in `document.title`. |
| **P2-10** Pasted URL leaks | **Pass** | No `console.` in added web lines (grep above). No telemetry call in the new files. The error path uses fixed copy (`toastActionFailed("check the link")`, `LINK_EMPTY`/`LINK_INVALID` keyed by code, `use-paste-job-link.ts:35-38`). Scratch probe: spies on `console.log/info/warn/error/debug` captured no call containing `SECRET123` from a pasted `?token=SECRET123` URL, and the token appears in neither the DOM text nor the title after a successful paste. Server: unchanged; `api-exception.ts` messages are fixed strings. |

## Additional checks requested

### E2E harness: database locality, secrets, ports

- Default mode (`apps/e2e/support/global-setup.ts:41-107`): `docker run -d --rm … -p 127.0.0.1::5432 postgres:17-alpine` binds Postgres to loopback on a random port (`:44`). All roles and URLs use `127.0.0.1:${hostPort}` (`:48`, `:63`, `:82`). The api listens on `HOST: "127.0.0.1"` and a free loopback port (`:67`, `:80`). Vite listens on `--host localhost --strictPort` (`:98`). Teardown runs `docker rm -f` (`:38`), also on setup failure (`:108-111`).
- Secrets: every credential is synthetic and hardcoded (`e2e-admin`, `e2e-owner-password`, `e2e-client-secret`, `ACCESS_REQUEST_SECRET: "e2e-…-SYNTHETIC"`). `DATABASE_URL`, `GOOGLE_CLIENT_*`, `ANTHROPIC_API_KEY: ""` and `ACCESS_REQUEST_SECRET` are set after `...process.env` (`:77-92`), so a developer's real values are overridden. Variables that are not overridden (for example `ANTHROPIC_BASE_URL`) are inert: the key is empty and the outbound stub fails every non-loopback request (`outbound-stub.mjs:26-29`). Identities are `@example.com` (`stack.ts:9-10`). The state file and Playwright artifacts (traces, which hold the synthetic session cookie) live under `apps/e2e/test-results/` and `playwright-report/`, both gitignored (`apps/e2e/.gitignore`). `apps/api/Dockerfile` copies only `apps/api`, so the e2e package cannot reach the production image.
- Synthetic session (`db.ts:37-61`): inserts a `dashboard_session` row with `sha256` of a 256-bit token, through the admin URL of the throwaway database. It adds no product-side auth bypass. The real `AuthGuard`, CSRF check and RLS run unchanged.
- Scoped route abort (`check-this-job.phase2.spec.ts:356-367`): it aborts exactly one browser `POST /v1/job-postings/links` (`aborted > 0` → `fallback`), then `unrouteAll()`. It injects a failure only, with no canned first-party response and no effect on other tests (workers: 1).
- **Gap (SEC-P2-01):** in `E2E_BASE_URL` mode (`global-setup.ts:27-31`) the harness accepts any `E2E_DATABASE_ADMIN_URL` without checking that it is local. Fixtures then run destructive superuser deletes (`db.ts:72-78`). Default runs are unaffected.
- Note: the outbound stub lets loopback requests bypass both the handlers and the log (`outbound-stub.mjs:19,27,34`), so OUT-06 does not prove the api made no loopback request. The P2-2 api probe covers this at the integration tier. Informational only.

### `@playwright/test` dependency and lockfile

- `apps/e2e/package.json:14` pins `@playwright/test` to exactly `1.64.1` in `devDependencies` of a `private` package. The lockfile adds `@playwright/test@1.64.1` and `playwright@1.64.1` with `sha512` integrity. Both depend only on `playwright-core@1.64.1`, which was already in the lock at that version. No new transitive tree. Microsoft-maintained, first-party package; neither has an install script, and browsers are fetched only by an explicit `playwright install`. `pnpm install --frozen-lockfile --prefer-offline` on 40771bf: exit 0.
- Other new e2e dev deps (`pg`, `@types/pg`, `msw`, eslint, typescript) resolve to versions already in the workspace lock.
- Unrelated churn: the lock also drops the optional peer `@typescript-eslint/parser` from the resolution of `eslint-plugin-boundaries@7.2.0`, `@boundaries/elements` and `eslint-module-utils` in `apps/web` (SEC-P2-02, Low). It is dev-only lint tooling, and the web lint task passed in the QA regression run.

### Blocked-applications change cannot submit a declined posting

- The change (`use-submission-action.ts:52-56`, `use-blocked-card.ts:41-47`) only decides whether the `["submission","list",…]` queries are invalidated after a `posting_declined` refusal. Single Submissions, counts and Applications are still invalidated. It sends no request and changes no request body.
- The server is the control: `submission-state.service.ts:271-273` reads the Application `FOR UPDATE` and throws `posting_declined` (409) when `submission_state === "declined"`, before any state change to `queued`. `submission.int-spec.ts:603` and `:644` (CR5-04) assert this and passed in my run.
- Remaining UX effect (noted by QA): the stale card keeps its "Approve submission" button until the next refetch. A second click is refused again by the server with the same inline message. No security impact.

## Vulnerability findings

| ID | Severity | Component | Description | Recommended fix |
|---|---|---|---|---|
| SEC-P2-01 | Low | `apps/e2e/support/global-setup.ts:27-31`, `db.ts:72-78` | In `E2E_BASE_URL` mode, `E2E_DATABASE_ADMIN_URL` is used as given. Fixtures connect as that role and run `delete from candidate_posting`, unreferenced `job_posting` and posting `ai_call` rows. A mistaken shared or production admin URL would destroy data. Default mode is safe (throwaway container on 127.0.0.1). | Refuse an admin URL whose host is not `127.0.0.1`, `localhost` or `::1`, or whose database name does not contain `e2e`, unless `E2E_ALLOW_REMOTE_DB=1`. Run the check in `stackState()` too, so `db.ts` cannot be reused without it. |
| SEC-P2-02 | Low | `pnpm-lock.yaml` (web lint deps) | The lockfile changes the peer resolution of `eslint-plugin-boundaries`, `@boundaries/elements` and `eslint-module-utils` (drops `@typescript-eslint/parser`). The Phase 2 change does not explain this. Dev-only; lint passes. | Confirm it is a pnpm re-resolution side effect, or regenerate the lock with only the `apps/e2e` importer added. Mention it in the PR description. |
| SEC-P2-03 | Low | Test coverage (`apps/api/test`, `apps/web/src/app/__tests__`) | Three threat-model test checks are covered only by my scratch probes, not by committed tests: P2-2(b) loopback, metadata-IP, `localhost:5432` and redirecting hosts → no outbound request; P2-4(b) hostile `applyUrl: javascript:` → no non-`/postings/` anchor; P2-5(c) HTML in title and `skipDetail` renders literally. The controls exist; a later regression would go unnoticed. | Add the cases to `qa-check-this-job-paste.int-spec.ts` and `hiring-view.test.tsx` (probe sources: `.runs/epic-0007-p2b/reports/security-review.md` appendix). |
| SEC-P2-04 | Low (existing, carried) | `apps/api/src/discovery/sources/ats-lookup.ts` | P2-3: `board`/`jobId` of `.` or `..` survives `encodeURIComponent`, so the path on a fixed, public, read-only ATS API host can be changed. Not introduced by this epic. | Later Discovery change: allow only `[A-Za-z0-9_-]+` and reject `.`/`..` in `locateAts`. |

Carried, unchanged: SEC-E7-02 (Low), the `applyUrl`/`applicationUrl` contract fields are `z.url()` with any scheme. Phase 2 is safe because it links by `id` only (P2-4).

## Authentication and authorization review

- Sessions: unchanged. `__Host-ja_session`, `httpOnly`, `sameSite: lax`, server-side `dashboard_session` keyed by `sha256(token)`, 14-day idle expiry. E2E HV-P2 shows an expired session goes back to sign-in from the Hiring view.
- Credentials: Google OAuth only. The E2E synthetic session writes a hashed row directly into the throwaway database and adds no product bypass.
- Authorization: the global `AuthGuard` (session first, then CSRF with `timingSafeEqual`) and forced RLS in the Candidate's `CandidateTx` are unchanged. The paste stays scoped to the session Candidate (P2-8). Approval of a declined hold is refused server-side under a row lock.
- Elevated flows: none added. Operator/Candidate roles are unchanged.

## Secrets and credentials review

| Location | Handling | Acceptable | Change |
|---|---|---|---|
| `global-setup.ts` Postgres, owner and runtime role passwords | Hardcoded synthetic values for a throwaway, loopback-only container | Yes | None |
| `global-setup.ts` `GOOGLE_CLIENT_SECRET`, `ACCESS_REQUEST_SECRET`, `ANTHROPIC_API_KEY: ""` | Synthetic or empty, set after `...process.env` so real values are overridden | Yes | None |
| `E2E_DATABASE_ADMIN_URL` (opt-in mode) | Read from env, written to gitignored `test-results/.stack-state.json` | Yes for local use | Add the locality guard (SEC-P2-01) |
| Playwright traces and screenshots on failure | Contain the synthetic session cookie; gitignored | Yes | None |
| Pasted URLs (may hold signed tokens) | Not logged or toasted, sent only in the POST body (P2-10) | Yes | None |
| Web product code | No new secret or env read (`process.env.API_PROXY_TARGET` is in the existing dev-only `vite.config.ts`) | Yes | None |

## Dependency and supply chain risks

- `@playwright/test` and `playwright` 1.64.1: maintained by Microsoft, exact pin, integrity hashes, no install script, dev-only, in a `private` package excluded from the api image. Low risk.
- `msw` 3.0.3 runs inside the E2E api process via `--import`, in the test stack only. The production entry `dist/main.api.js` does not import it.
- `pg` 8.x in e2e: already used by the api. No new tree.
- No product (runtime) dependency added to `apps/web` or `apps/api`.

## Data handling and privacy

Phase 2 collects nothing new. The pasted URL is stored as `applyUrl`/`applicationUrl` on the Candidate's posting, as on `main`. URLs can carry personal or signed tokens. They do not appear in client logs, toasts, the title or telemetry (P2-10), and the result link uses only the posting id. E2E data is synthetic (`@example.com`) in a disposable database. The most harmful leak in scope would be one Candidate learning another's pasted URLs. The tenancy tests show that does not happen (P2-8).

## Security checklist

- [x] No API product change in the Phase 2 diff; paste route, `checkPastedLink`, `ingestPastedLink`, `board-http.ts` (`redirect: "error"`, host allowlist) unchanged (P2-2)
- [x] The new form uses `usePasteJobLink` with the CSRF header; identical request to `AddJobLink`; no URL-driven pre-fill or auto-submit (P2-1)
- [x] "View it" links only to `/postings/${id}` (P2-4)
- [x] No `dangerouslySetInnerHTML` or HTML string sinks (P2-5)
- [x] `isLinkedInHost` parses the hostname with `URL`; positive and negative cases pass; it never changes the request (P2-6)
- [x] Submit disabled while pending; idempotency test passes; no guard-bypass field (P2-7)
- [x] Cross-Candidate paste test passes (P2-8)
- [x] `?view=` never reflected (P2-9); no pasted URL in logs, telemetry or toasts (P2-10)
- [x] No outbound request for linkedin.com, loopback, metadata IP or redirecting hosts (scratch probe); web MSW errors on unhandled requests (P2-2)
- [x] Declined same-company hold cannot be approved (server, row lock); client change affects cache only
- [x] E2E default stack is loopback-only with synthetic secrets and blocks live outbound calls
- [ ] E2E opt-in mode refuses a non-local admin database (SEC-P2-01, follow-up)
- [ ] Committed tests for the P2-2(b), P2-4(b) and P2-5(c) cases (SEC-P2-03, follow-up)
- [x] TLS, rate limiting, backups, logging masks: unchanged from `main`; Phase 2 adds no surface that needs new controls

## Overall risk rating

**Low.** Phase 2 is a client-side reuse of an existing, well-controlled endpoint. The candidate keeps every server control the threat model relies on: CSRF, session-first auth, RLS, the SSRF allowlist with `redirect: "error"`, idempotency and the cost ceilings. The new UI has no auto-submit path, no link built from posting URLs, and no HTML sink. Independent probes on 40771bf confirm the cases that the committed tests do not cover. The remaining findings are a destructive-fixture guard for an opt-in test mode, lockfile churn, missing regression tests, and a pre-existing path-segment issue. None of them can be reached in production through Phase 2.

## TL;DR for the engineering manager

Phase 2 is safe to mark VERIFIED from a security standpoint. The "Check this job" form sends the same CSRF-protected request as the existing paste box, and the server code is untouched. Its only link goes to the posting's own page by id. Hostile titles, `javascript:` URLs, internal IPs and LinkedIn links were all probed and handled safely. The blocked-applications fix only changes what the screen refreshes; the server still refuses to approve a declined posting. Before reusing the E2E harness against any shared stack, add a guard so it refuses a non-local database URL (SEC-P2-01), and commit the three probe cases as regression tests (SEC-P2-03). Neither blocks this candidate.

## Blockers

None.

## Appendix: commands and scratch probes

All probes ran in a detached throwaway worktree of 40771bf (`$TMPDIR/kilo/sec-p2`, `pnpm install --frozen-lockfile --prefer-offline` exit 0, contracts build exit 0), removed afterwards. The candidate worktree was not modified.

- `git diff --quiet c01f56b..40771bf -- apps/api/src packages` → exit 0 (`API/contracts product diff EMPTY`).
- Web scratch `src/app/__tests__/sec-probe.test.tsx` (P2-4b, P2-5c, P2-1b, P2-10, P2-9): `pnpm exec vitest run` → `Tests 3 passed (3)`.
- Api scratch `test/sec-probe.int-spec.ts` (P2-2b ×6, P2-1d): `pnpm exec vitest run --reporter=verbose` → `Tests 7 passed (7)`. Every SSRF case returned 201 `pasted_link`/`unsupported_application_system`; none was refused with 422.
- Candidate tests: `apps/web` `vitest run src/features/paste-job-link src/app/__tests__/hiring-view.test.tsx src/app/__tests__/blocked-applications.test.tsx` → `4 files, 95 passed`. `apps/api` `vitest run test/qa-check-this-job-paste.int-spec.ts test/cross-candidate test/discovery.int-spec.ts test/submission.int-spec.ts` → `4 files, 211 passed`.
- QA r2 evidence on the same HEAD (not rerun by me): full turbo regression exit 0 (web 2098, api 5464, contracts 690); E2E 61/61.

Probe sources, for SEC-P2-03:

```ts
// web: hostile posting fields (P2-4b, P2-5c)
openHiring({ discovery: { nextPasted: () => rankedPosting({
  applicationUrl: "javascript:alert(1)", applyUrl: "javascript:alert(2)",
  title: "<img src=x onerror=alert(1)>", skipDetail: '"><svg onload=alert(4)>',
  status: "skipped", skipReason: "unsupported_application_system", rank: null, origin: "pasted_link" }) } })
// submit a Greenhouse URL, then:
expect([...document.querySelectorAll("a")].map(a => a.getAttribute("href")).filter(h => /javascript:/i.test(h ?? ""))).toEqual([])
expect([...region.querySelectorAll("a")].every(a => a.getAttribute("href")?.startsWith("/postings/"))).toBe(true)
expect(document.querySelector("img[src=x]")).toBeNull()

// api: SSRF hosts (P2-2b); OutboundRecorder.urls must stay []
for (const url of ["http://127.0.0.1:5432/", "http://169.254.169.254/latest/meta-data/",
  "https://redirect.example/job/1" /* MSW 302 → greenhouse */, "http://localhost:5432/x",
  "https://uk.linkedin.com/jobs/view/1"]) { /* POST → 201 pasted_link unsupported_application_system */ }
```
