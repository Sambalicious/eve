# EPIC-0007 Phase 1: Security candidate review

## TL;DR for the engineering manager

**Verdict: PASS. No blocker.** Candidate `feat/epic-0007-phase1` at **`412ee140d7b30622f98060c099a18bcafad3c95c`**. I reviewed the Phase 1 delta `git diff 7d99d2d..412ee14` (62 files) and the conflict resolution in merge commit `7d99d2d`.

Every Phase 1 threat-model check passes on the actual code. I confirmed each one with code reads and with probes in a throwaway worktree, which I have since removed:

- **P1-1 to P1-7:** pass.
- **SEC-E7-04:** fixed. The builder now strips `"` from every term, phrase and hint before it quotes them.
- **P1-B-01:** safe. The `storeOnce` change can only lower a would-be `checking` row to `waiting_to_be_checked`. It can never start an evaluation, and it reads only the caller's own `candidate` row inside the caller's `CandidateTx`.
- **P2-4 and P2-5 after the merge:** still hold.

I found two Low defence-in-depth issues. Neither needs to be fixed before this phase ships.

Overall Phase 1 risk: **Low**.

## Scope, independence and evidence base

- **Reviewer:** a fresh Security session. I did not write the threat model, the contract or any candidate code. I made no commits and pushed nothing. The candidate tree stayed clean: `git status --porcelain` printed 0 lines, and HEAD is still `412ee14`.
- **Scratch work:** `git worktree add --detach $TMPDIR/kilo/sec-p1 412ee14`, then `pnpm install --frozen-lockfile --offline` and a contracts build. Probe specs were written only into that copy. I removed it afterwards with `git worktree remove --force`, and `git worktree list | grep -c sec-p1` printed 0.
- **Inputs:** `threat-model.md` (Phase 1 section, SEC-E7-04), `api-contract.md` (Phase 1), `architecture.r1.md`, `owner-decisions.md` (D12, D13) and QA evidence `.runs/epic-0007-p1/reports/qa-gate.r1.md` (179/179 e2e, web 2449/2449, api green apart from one load timeout that passes when run alone).

### Commands I ran on the candidate copy

| # | Command | Result |
|---|---|---|
| S1 | `npx vitest run src/stack-search-links.spec.ts src/stack-search-links-lint-guard.spec.ts` (contracts) | 94/94 passed |
| S2 | `npx eslint .` (contracts) | clean |
| S3 | `npx vitest run --project unit src/stack-posts/hiring-hints.spec.ts src/notification/email-hiring-links.spec.ts src/stack-posts/stack-posts-lint-guard.spec.ts src/stack-posts/stack-posts-separation.spec.ts` (api) | 102/102 passed |
| S4 | `npx vitest run --project integration test/qa-hiring-search-inputs.int-spec.ts test/paste-evaluation-allowed.int-spec.ts test/hiring-links.int-spec.ts test/cross-candidate.int-spec.ts test/qa-daily-summary-hiring.int-spec.ts test/qa-check-this-job-paste.int-spec.ts` (api, Testcontainers Postgres) | 6 files, 99/99 passed |
| P1 | Builder encoding probe (my own spec, then deleted): hostile terms `a"b`, `50%25`, `x&tbs=qdr:y`, `#h`, `p\r\nSet-Cookie: x`, `Zürich ✓`, `it's`, `\u2028ls`, `a+b`, `%0A`, `" "`, `\t`, `\u0000nul`, `../x` | passed. See the P1-1 row. |
| P2 | `?family=` probe: `__proto__`, `constructor`, `toString`, `hasOwnProperty`, `<script>`, `backend\u0000`, `BACKEND`, `null`, `undefined`, `""` | each falls back to the first allowed family. `buildHiringSearchGroups({ family: "__proto__" \| "constructor" })` returns `[]`. |
| P3 | Lint probe: appended `fetch("https://www.linkedin.com/")`, `import * as h from "node:https"` and `new globalThis.XMLHttpRequest()` to `stack-search-links.ts` and ran eslint | 2 errors: `no-restricted-globals` (fetch) and `no-restricted-imports` (node:https). The `globalThis.` member access was **not** flagged (SEC-P1-01). File restored; eslint clean afterwards. |
| P4 | Email probe (my own api unit spec, then deleted): `renderDailySummary` with terms `<img src=x onerror=alert(1)>`, `"><script>x</script>`, `it's`, `a&b`, `line\r\nBcc: evil@x`, `javascript:alert(1)`, `https://evil.example`, two families and all hints | passed. No `<img` or `<script` in the HTML. Every `<a href>` starts with the LinkedIn base, the Google base or the dashboard `BASE`. Every external one has `target="_blank" rel="noopener noreferrer"`. |

## Threat model

These are the Phase 1 threats, restated as they apply to the candidate.

| Actor | Attack vector | Potential impact | Likelihood |
|---|---|---|---|
| Malicious or careless Candidate (own data) | A Framework or Technology term with URL or HTML metacharacters, or a search operator, reaches the built links, the page or the email | Broken or redirected search, or HTML injection into their own email | Low. Terms are encoded, quotes are stripped, HTML is escaped, and the entry pattern refuses most of these characters anyway. |
| External site or email sender | A crafted `/stack-posts?view=hiring&family=…` link | Reflected XSS or a request carrying attacker input | Low. The value is compared only against an allowlist and is never rendered or sent. |
| Invited Candidate (non-Operator) | Pasting links after P1-B-01 so their rows get evaluated, or probing another Candidate's row state | AI spend under D13, or a tenancy leak | Low. The change can only lower a row to waiting. Every read and write is session-scoped under forced RLS. |
| Second Candidate on the same installation | Reading another Candidate's hint terms through `GET /v1/stack-posts/hiring-search-inputs` | Preference disclosure | Low. The route has no ID input and uses `CandidateTx` plus forced RLS. The cross-Candidate test passes. |
| Build or runtime regression | An outbound request to LinkedIn or Google from the builder, the summary or the page | Breaks AC 10.3 and the LinkedIn-terms rationale | Low. Lint guard, throwing-stub test, `OutboundRecorder` int tests and e2e OUT1-01 to OUT1-05. |

## Per-check evidence (threat model Phase 1)

| ID | Verdict | Evidence |
|---|---|---|
| **P1-1** URL structure injection | **Pass** | `packages/contracts/src/stack-search-links.ts`: `hiringQuery` (around line 172) applies `encodeURIComponent(value).replace(/'/g, "%27")` to every parameter value. Bases are the fixed constants `LINKEDIN_CONTENT_SEARCH_BASE` and `GOOGLE_SEARCH_BASE` (lines 17 and 18). `hiringGroup` builds `linkedin` and `google` only as `${BASE}?${hiringQuery([...])}`, so no term is placed outside `enc`. Probe P1: for every group, `new URL()` origin+path equals the base, keys are exactly `[keywords, sortBy, datePosted]` and `[q, tbs]`, `hash` is `""`, the href contains no whitespace, `'`, `"`, `<`, `>`, `#` or U+2028, and the decoded `keywords`/`q` equals `linkedinExpression`/`alertsQuery`. Example output: `x&tbs=qdr:y` becomes `%22x%26tbs%3Dqdr%3Ay%22`; CRLF becomes `%0D%0A`; `Zürich ✓` becomes `Z%C3%BCrich%20%E2%9C%93`; `it's` becomes `it%27s`. The candidate's own test `stack-search-links.spec.ts:273` covers `& # ? % \n < C# C++ CI/CD '`, and the byte-for-byte worked example is at `:122`. |
| **P1-2 / SEC-E7-04** Search-operator injection | **Pass (fixed)** | The `unquoted()` helper in `stack-search-links.ts` runs `term.replace(/"/g, "")` and then drops blank terms. It is applied to the technology terms, the hiring phrases, the role phrases and the hint terms before `clause()` quotes them. Chosen behaviour: **strip `"`, and drop the term if nothing is left**. Tests at `stack-search-links.spec.ts:294-318`: `React" OR site:evil.example "` becomes the single quoted term `"React OR site:evil.example "`, with balanced quotes in all three expressions. A quotes-only term is dropped. A hostile hint term is stripped. Upstream, `JOB_CRITERIA_ENTRY_PATTERN = /^[\p{L}0-9 .+#\-/_]+$/u` (`job-criteria.ts:14`) already refuses `"`, `:`, `&`, `%`, `<` and CR/LF in stored terms. |
| **P1-3** No outbound request | **Pass, with one Low gap (SEC-P1-01)** | (a) `packages/contracts/eslint.config.js` puts `no-restricted-globals` (`fetch`, `XMLHttpRequest`, `WebSocket`, `EventSource`) and `no-restricted-imports` (`node:http`, `node:https`, `http`, `https`, `undici`, `undici/*`) on `src/stack-search-links.ts`. Probe P3 confirms both fire. `stack-search-links-lint-guard.spec.ts` asserts the rules. (b) `stack-search-links.spec.ts:322` stubs all four globals to throw and calls every builder export. (c) `hiring-links.int-spec.ts:110` asserts `outbound.urls` equals `[]` across the route and the summary render, and `qa-hiring-search-inputs.int-spec.ts:164` asserts no write, AI call or spend. Both are in run S4. E2E OUT1-01 to OUT1-05 (`outbound-and-separation.phase1.spec.ts`) passed in the QA gate. (d) `grep` for `prefetch`, `preconnect` and `dns-prefetch` in `apps/web/index.html` and `apps/web/src` finds only the unrelated request-access code-split prefetch, with nothing pointing at linkedin.com or google.com. Web links are plain `<a target="_blank" rel="noopener noreferrer">` (`search-group-parts.tsx` `SearchLink`). Gap: the lint rule does not catch member access such as `globalThis.fetch` (SEC-P1-01). The runtime stub test still covers it. |
| **P1-4** `href` scheme and email escaping | **Pass** | Web: the only dynamic hiring hrefs are `group.linkedin` and `group.google` (`hiring-search-links-section.tsx`, `HiringGroupRow`). The other links are the fixed `GOOGLE_ALERTS_URL`, `#check-this-job` and `/settings#job-criteria`. All text, including group labels and the Alerts query in a `<code>`, renders as React children. The Phase 1 web diff has no `dangerouslySetInnerHTML`, `innerHTML` or `insertAdjacentHTML`. Email (`apps/api/src/notification/email-content.ts`): `hiringLinksBlocks` takes hrefs only from the builder and from `${base}/…`. `htmlOf` → `inline-links` runs `escapeHtml(label)` and `externalLink(href, label)` = `<a href="${escapeHtml(href)}" target="_blank" rel="noopener noreferrer" …>${escapeHtml(label)}</a>`. `escapeHtml` escapes `& < > " '`. The family label comes from the fixed `ROLE_FAMILY_LABEL` map keyed by a schema-validated value. Probe P4 and `email-hiring-links.spec.ts:137` (rel/target) and `:166` (escaping) pass. |
| **P1-5** `?family=` tampering | **Pass** | `stack-posts-page.tsx` `useHiringSearchLinks` reads `params.get("family")` only into `resolveHiringFamily(targets, requested)`. That function does `families.find((f) => f === requested) ?? families[0] ?? null`, an equality check against the allowlist. It never indexes an object with the raw value, and the builder also guards with `Object.hasOwn`. What gets rendered is `roleFamilyLabel[family]` for the resolved family, and the `<option>` values come from `state.families`. The select `onChange` re-resolves through `state.families.find`. The hint query is `["stack-posts","hiring-search-inputs"]` with `fetchHiringHintTerms()` → `apiRequest(HIRING_SEARCH_INPUTS_PATH)`, which carries no parameters, so `family` never reaches the API. Tests: `stack-search-links.spec.ts:112` (`__proto__`, `constructor`, `toString`, `<script>` and others), `hiring-search-links.test.tsx:226` (a family change sends no request, `sent` equals `[]`), `:278` (`%3Cscript%3E` and other values fall back with no alert). Probe P2 also passed. |
| **P1-6** Route tenancy, session, CSRF and no-store | **Pass** | `stack-posts.controller.ts`: `@Get("hiring-search-inputs") @Header("cache-control","no-store")` with no `@Param`, `@Query` or `@Body`. The global `AuthGuard` requires the session on every route and CSRF only on PUT, POST and DELETE. The GET is read-only, so CSRF is not needed: the response is not readable cross-origin without CORS, and it changes no state. `StackPostsRepository.hiringHints` is `tenant.run((trx, candidateId) => hiringHintsIn(trx, candidateId))`, and `TenantDatabase.run` sets `eve.candidate_id` with `set_config(…, true)` (`tenant-database.ts:35`). `job_preferences` has RLS enabled and forced, with the `job_preferences_candidate` policy (`0018-owner-preferences.ts:94-96`). The query also filters `candidate_id`. The response schema is `.strict()` with `hintTerms` at most 3 enum values, so no raw preference value can be echoed. Tests in S4: 401 `unauthenticated` and 401 `session_expired` (`qa-hiring-search-inputs.int-spec.ts:87,92`); GET without CSRF returns 200 and ignores `?family=&candidate=<bolaId>` (`:97`); `no-store` (`:54`, `hiring-links.int-spec.ts:125`); cross-Candidate registry row plus test (`cross-candidate.cases.ts`, `cross-candidate.int-spec.ts`: A gets 3 hints, B gets `[]`); Bola with no row does not fall back to the Operator's row (`:158`). Client cache: `use-sign-out.ts:23` calls `queryClient.clear()`, and a 401 removes the session query (`create-app.tsx:22`). |
| **P1-7** No preference values in logs | **Pass** | `hiring-hints.ts`: the only log call is `logger.warn(PREFERENCES_PARSE_FAILED)`, a constant string. `hiring-hints.spec.ts:58` feeds `remoteAccepted: "SECRET-VALUE"` and a pay floor, and asserts the warn calls equal `[["hiring.preferences_parse_failed"]]`. The `hiring-links.int-spec.ts:149` int test does the same against Postgres. No other new `logger.`/`console.` call appears in the Phase 1 product diff. |

## P1-B-01: `storeOnce` consults `evaluationAllowed`

Code: `apps/api/src/discovery/discovery.repository.ts:173-208`, `evaluation-allowed.ts:8`.

| Question | Finding | Evidence |
|---|---|---|
| Can an invitee trigger evaluation or spend? | **No.** The change can only remove evaluation. `state` becomes `waiting_to_be_checked` only when `initial.status === "checking" && !allowed()`, and every other path keeps `startingState`. For a new row, `evaluate` is `state.status === "checking"`, which is false for an invitee. For a backfill claim, `evaluate = await allowed()`, the claim target is `"waiting_to_be_checked"` when that is false, and the result is `claimed && evaluate`. No input from the request reaches `allowed()`. It reads `candidate.role` and `candidate.state` for the session `candidateId`. Downstream defence in depth is unchanged: `PostingEvaluator.evaluateOnce` calls `deferIfNotAllowed` before any reservation (`posting-evaluator.ts:58`), and the worker checks `evaluationAllowed` (`worker/discovery-jobs.ts:94`). | `paste-evaluation-allowed.int-spec.ts:113` (S4): invitee paste returns 201 `waiting_to_be_checked` with no queued job, zero model requests, and no `ai_call` or `spend_entry`. `:130`: repeat paste returns 200 and stays waiting. `:152`: cost pause. `:165-187`: the Operator path is unchanged. |
| Transaction and RLS scope | **One `CandidateTx`.** `identityIn(tx, candidateId)` runs inside the same `tenant.run` transaction as the insert and claim. It is `select role, state from candidate where id = :candidateId`, with `candidateId` from the tenant scope (session), not from the request. `candidate` is the identity table, not a Candidate-data table under `0017`'s policy, but the query is keyed to the caller's own id, so it can return only the caller's own row. Writes go to `candidate_posting` (forced RLS plus an explicit `candidate_id` filter in `claimNotChecked`, `:716-724`). | `discovery.repository.ts:757-759`, `tenant-database.ts:35`, `0017-row-level-security.ts:53-68` |
| Can it leak another Candidate's row status? | **No.** The shared `job_posting` insert is unchanged. Only the caller's `candidate_posting` row is inserted or claimed. The paste response then re-reads through `repository.findPosting(stored.id)` in the caller's scope. Another Candidate who already holds the URL still produces a new `201` row for the caller, with the caller's own status. | `discovery.service.ts:236-250`. `qa-check-this-job-paste.int-spec.ts` CTJ:269 (S4) asserts Ada `ranked` and Bola `waiting_to_be_checked`, with no cross-leak of status, Eligibility or Match. |
| Races and edge cases | `allowed()` is evaluated at most twice per call, inside one transaction. A role change in parallel can only make the result more restrictive or match the previous behaviour, and the evaluator rechecks D13 before it spends. Acceptable. | — |

## Merge `7d99d2d`: regression check for P2-4 and P2-5

The resolution moved the EPIC-0006 B7 hidden line into the shared `PasteJobLinkForm` (`apps/web/src/features/paste-job-link/ui/paste-job-link-form.tsx`).

- **P2-4 (link targets): pass.** The only dynamic targets in `features/paste-job-link/ui/*` are router `Link to={\`/postings/${result.posting.id}\`}` (`:212`) and `to={\`/postings/${result.postingId}\`}` (`:229`). Both ids come from the schema-parsed response (`z.uuid()`). No `href`, `window.open` or `location` uses `applyUrl`, `applicationUrl` or the field value. The LinkedIn warning panel re-sends `warnedFor` and does not link to it.
- **P2-5 (rendering): pass.** The B7 line is `pastedHiddenLine(created, reason)` (`relevance-copy.ts:156`), fixed copy keyed by the `hiddenReasonSchema` enum (`discovery.ts:158`). Status goes through `PostingStatusBadge`. Error copy is fixed (`LINK_EMPTY`, `LINK_INVALID`, `toastActionFailed`). `git diff 40771bf 412ee14 -- apps/web/src/features/paste-job-link apps/web/src/pages/stack-posts` adds no `dangerouslySetInnerHTML`, `innerHTML`, `fetch(`, raw `apiRequest`, `console.` or `window.open`. The paste still goes through `usePasteJobLink` → `pasteJobLink(url, await ensureCsrfToken(...))`, so P2-1 holds.

## Vulnerability findings

| ID | Severity | Component | Description | Recommended fix |
|---|---|---|---|---|
| SEC-P1-01 | Low | `packages/contracts/eslint.config.js` (P1-3 lint guard) | `no-restricted-globals` does not catch member access. Probe P3: `new globalThis.XMLHttpRequest()` (and likewise `globalThis.fetch(...)`, `window.fetch`, `self.fetch`) passes lint in `stack-search-links.ts`. Today the runtime throwing-stub test (`stack-search-links.spec.ts:322`) would catch a call made during the builder's execution, so this is defence in depth only. | Add `no-restricted-properties` for `globalThis`, `window` and `self` × `fetch`, `XMLHttpRequest`, `WebSocket`, `EventSource` on that file, and add a probe case to `stack-search-links-lint-guard.spec.ts`. Owner: backend-engineer. Not a blocker. |
| SEC-P1-02 | Low | `buildHiringSearchGroups` (`unquoted`) and the email `inline-links` label | The builder strips only `"`. Control characters (CR/LF, NUL, U+2028) and URL-like text in a term pass through into `label`, the expressions and the plain-text email part. Probe P4: a term `line\r\nBcc: evil@x` appears as two raw lines in the text part, and `https://evil.example` appears as plain text that a mail client could auto-link. This is **not reachable today**, because `JOB_CRITERIA_ENTRY_PATTERN` refuses control characters and `:`. It is the Candidate's own data in their own email, and headers are not affected: the term is in the body, with the subject and headers fixed. It matters only if B1 loosens the term schema, which is the same "do not trust upstream" reasoning as P1-2. | In `unquoted`, also remove `\p{Cc}` and `\u2028`/`\u2029` (or reuse the contracts control-character check). Optionally run email group labels through the existing `untrusted()` defang. Owner: backend-engineer. Not a blocker; track it with the B1 schema work. |

Carried-over open items from the threat model are unchanged by Phase 1 and remain out of this phase's scope. SEC-E7-01 (`locateAts` `.`/`..` path segments): Phase 1 did not touch `application-url.ts` or `ats-lookup.ts`. SEC-E7-02 (`z.url()` scheme): Phase 1 renders no `applyUrl`. SEC-E7-03 (no per-Candidate paste rate limit): D13 now also stops invitee AI spend at store time. SEC-E7-05 is Phase 3.

## Authentication and authorization review

- **Sessions:** unchanged. The global `AuthGuard` checks the session cookie (`httpOnly`, `sameSite: lax`) on every route, and the new GET is covered (401 `unauthenticated` and `session_expired` tested). CSRF (`timingSafeEqual`) still applies to unsafe methods, and the new route is a safe, read-only GET.
- **Credentials:** Phase 1 does not touch credentials.
- **Authorization decisions:** tenancy comes from `TenantDatabase.run`, which sets `eve.candidate_id` from the session, plus forced RLS on `job_preferences`, `job_criteria` and `candidate_posting`. The route takes no ID input. The D13 gate stays in one function, `evaluationAllowed`, which is now read in four places (store, Check again, evaluator, worker). The new read point cannot bypass it, because it only adds a restriction.
- **Elevated flows:** none added. The summary reader runs in the recipient's `CandidateTx`.

## Secrets and credentials review

Phase 1 adds no secret, key or credential. The links carry only the Candidate's own terms and the fixed hint words, sent from the Candidate's browser to LinkedIn or Google. `rel="noreferrer"` keeps the dashboard URL out of `Referer`. Feed URLs stay masked in email (existing). Nothing to change.

## Dependency and supply chain risks

No new runtime dependency. Phase 1 adds ESLint rules only. Dependency scanning stays as configured on `main`.

## Data handling and privacy

- **Read:** `job_criteria` (frameworks, technologies, target role families) and three `job_preferences` booleans. Nothing is written.
- **Exposure:** the API returns at most 3 enum hint words (strict schema). Other preference values are never serialised (test `qa-hiring-search-inputs.int-spec.ts:142`). The parse-failure log carries no values.
- **Leak paths:** the email contains the Candidate's own terms in search URLs. This is acceptable and by design.
- **Most sensitive data nearby:** pay floor, countries, sponsorship need. None of it leaves the database through Phase 1 apart from the derived booleans "relocation" and "visa sponsorship" in the Candidate's own links, as designed in AC 2.5.

## Security checklist

- [x] TLS: link bases are fixed `https://` constants (no change to transport)
- [x] Secrets in env vars: no new secrets
- [x] Dependency scanning: no new dependencies; existing scanning unchanged
- [x] Input validation: builder encodes every value (P1-1) and strips quotes (P1-2); the `?family=` allowlist (P1-5); strict response schema
- [x] Rate limiting: the route is read-only with no outbound request or AI call; D13 now stops invitee spend at paste time (paste rate limit still in the backlog, SEC-E7-03)
- [x] Logging: constant event, no preference values (P1-7)
- [x] Backups: no new data
- [x] Access control: session-only route, `CandidateTx` plus forced RLS, cross-Candidate registry entry, `no-store`, client cache cleared on sign-out
- [x] No outbound request: lint guard, runtime stub, `OutboundRecorder`, e2e OUT1-*
- [ ] Hardening, not required: SEC-P1-01 (member-access lint) and SEC-P1-02 (control characters in terms)

## Overall risk rating

**Low.** Phase 1 is a pure URL builder that encodes every value and strips quotes. It adds one parameterless, session-scoped, `no-store` GET that returns at most three enum words under forced RLS, and an email part that HTML-escapes every value and takes hrefs only from fixed `https://` bases. The lint, runtime, integration and e2e checks all show there is no outbound path. The one change to the paste path (P1-B-01) is purely restrictive and scoped to the caller's own transaction. The two findings are Low defence-in-depth items that need a future regression or schema loosening to matter.

## Blockers

None. No `BLOCKER[...]` is raised. SEC-P1-01 and SEC-P1-02 are non-blocking backlog items for backend-engineer.

This verdict covers security only, for candidate `412ee14`. It does not authorize merge or deployment, and a fresh independent code review is still required.
