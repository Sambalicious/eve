# EPIC-0007 hardening batch: Security candidate review

- **Candidate:** `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/hardening`, branch `chore/epic-0007-hardening`, HEAD `37248117a52ed70fce20cc0b67609373530a2c32`, base `origin/main` `d0ac0b4`. I reviewed the full `git diff d0ac0b4..3724811` (28 files, +529/−25).
- **Reviewer:** Security, candidate pass. I wrote none of the 10 commits, the threat model or the QA gate.
- **Inputs:** `implementation.md`, `qa-gate.md`, `security-review.md` (Phase 2), `security-review-phase1.md`, `security-review-phase3.md`, `threat-model.r1.md`.
- **Probes:** all ran in a throwaway detached worktree of `3724811` at `$TMPDIR/kilo/sec-hard`, which I removed afterwards (`git worktree list` shows nothing). The candidate is unchanged: clean tree, HEAD `37248117`. Nothing was pushed.

## TL;DR

**Verdict: PASS. No blockers.** All six security items close their findings, and I checked each one against code and probes, not only the report. The two skips add no new risk. I found no Critical, High or Medium issues. There are three Low follow-ups, none of which blocks this batch:

- **SEC-H-01:** the SEC-P2-01 guard checks the URL authority, but a `?host=` query parameter overrides it in `pg`.
- **SEC-H-02:** the SEC-P1-01 lint rule has the residual gaps QA listed, plus a dynamic `import("node:https")` that no current control catches.
- **SEC-H-03:** an informational note on SEC-P1-02. Format characters (bidi, zero-width) and lone surrogates are not stripped, but valid input can't produce them.

Contracts security specs pass 360/360 and the e2e locality unit test passes 4/4 on my copy. This is not merge or release approval.

## Threat model

Unchanged from `threat-model.r1.md`. This batch adds no route, data store, credential or dependency. The threats it touches:

| Actor | Attack vector | Potential impact | Likelihood |
|---|---|---|---|
| Developer or CI misconfiguration | E2E opt-in mode pointed at a shared or production admin database | Superuser deletes destroy postings and AI-call rows | Low |
| Future code path or compromised feed data | Non-LinkedIn or `javascript:` `canonicalUrl` reaches a dashboard `href` | Stored XSS or phishing link in the Candidate's dashboard | Low (DB check and `stackPostTarget` already block it) |
| Future contributor | Adds outbound I/O to the pure link builder | The builder starts making requests and leaks search terms (breaks ADR 0012) | Low |
| Loosened upstream schema | Control characters in search terms | Line injection in labels and the plain-text email body | Low (not reachable while `JOB_CRITERIA_ENTRY_PATTERN` holds) |

## Per-item evidence

### SEC-P1-01: lint coverage of member access (Low → closed for its stated scope)

- **Code:** `packages/contracts/eslint.config.js` adds `no-restricted-properties` for `globalThis`, `window` and `self` × `fetch`, `XMLHttpRequest`, `WebSocket` and `EventSource`, scoped to `src/stack-search-links.ts`. `stack-search-links-lint-guard.spec.ts` has 12 new cases.
- **My lint probes** (one snippet appended to the builder at a time, then `npx eslint`):

| Snippet | ESLint | Other control |
|---|---|---|
| `globalThis.fetch(…)`, `globalThis["fetch"](…)`, `const { fetch: f } = globalThis` | **caught** (`no-restricted-properties`) | runtime stub |
| `globalThis.self.fetch(…)`, `globalThis.window.fetch(…)` | missed | `tsc` TS7017 (no DOM lib) |
| `(0, globalThis).fetch(…)` | missed | `tsc` TS2695 |
| `navigator.sendBeacon`, `new Image().src`, `document.createElement("img").src` | missed | `tsc` errors: `lib: ["ES2022"]` with no DOM types |
| `const g = globalThis; g.fetch(…)`, `Reflect.get(globalThis,"fetch")(…)` | missed | `tsc` passes; the runtime stub test (`stack-search-links.spec.ts`, "no I/O") replaces the global `fetch`, so a call during the builder's run would throw |
| `await import("node:https")`, `import(variable)` | missed | `tsc` passes (`types: ["node"]`). `no-restricted-imports` does not cover `ImportExpression`, and the runtime stub doesn't cover `node:https`. **No current control catches this.** |

- **Judgement:** the finding asked for exactly the three objects × four globals, and that is fixed and tested. The typecheck (no DOM lib) closes the browser-only vectors QA listed. The rest are aliasing and dynamic import, which only a contributor can introduce. The lint rule is a developer guardrail, not an attacker boundary, and a code reviewer would see the change. The residual is logged below as **SEC-H-02 (Low)**. Not a blocker.

### SEC-P1-02: control-character and separator stripping (Low → closed)

- **Code:** `unquoted` uses `/["\p{Cc}\u2028\u2029]/gu` and drops blank terms (`stack-search-links.ts:175-179`). URL building still uses `encodeURIComponent` (`:40`, and `:188` also encodes `'` as `%27`), unchanged.
- **My probes** (built `dist`, called `buildHiringSearchGroups`):
  - VT and FF stripped (`a\vb\fc` → `abc`). NEL U+0085 stripped. `a\r\n"OR" b` → `aOR b`, which stays inside one quoted phrase, so no operator injection. `he said "x" OR y` → `he said x OR y`, still one phrase.
  - A term that is only U+FEFF, NBSP or ideographic space is dropped (`trim()` covers them). `a%0Ab` stays literal and is encoded as `%250A`, so there is no double-decode.
  - Not stripped: U+200B and U+202E (category Cf). A lone surrogate `\uD800` makes `encodeURIComponent` throw `URIError`. This was already true on base. `JOB_CRITERIA_ENTRY_PATTERN` (`/^[\p{L}0-9 .+#\-/_]+$/u`) refuses all three, so they are unreachable. Logged as informational SEC-H-03.
- The spec asserts that labels, all three expressions and both decoded URLs contain no `\p{Cc}`/U+2028/2029, and that `C#`, `C++`, `CI/CD` and `Zürich` come out byte-identical. The origin, path and key assertions in the hostile-term test are unchanged. **Encoding is still safe.**

### SEC-P2-01: e2e DB locality guard (Low → closed for accidental misuse, one Low residual)

- **Code:** `apps/e2e/support/database-locality.ts`. The host must be in {`127.0.0.1`, `localhost`, `::1`, `[::1]`} and the decoded database name must contain `e2e`. The opt-in is `E2E_ALLOW_REMOTE_DB` with exact value `"1"`. The check runs in `global-setup.ts:34` in `E2E_BASE_URL` mode, and in `db.ts` `stackState()`. Every fixture that opens a `pg.Client` (`db.ts:25`, `hiring-db.ts:13`, `hiring-feeds-db.ts:16`) reads `adminUrl` through `stackState()`, so a stale or edited state file is checked too. Default mode's own setup connects to its freshly built `127.0.0.1/eve_e2e`.
- **Opt-in naming:** `E2E_ALLOW_REMOTE_DB=1` is explicit and specific. `true`, `yes`, `0` and an empty value are refused (unit test). The error message prints host and database, never the password (unit test, and QA's end-to-end run).
- **My probes** compared the guard with what `pg-connection-string@2.14.1` actually connects to:

| URL | Guard | `pg` connects to |
|---|---|---|
| `…@127.0.0.1/eve_e2e?host=db.prod.internal` | **allowed** | `db.prod.internal` |
| `…@localhost/eve_e2e?host=/var/run/postgresql` | allowed | local socket (fine) |
| `…@127.0.0.1/eve_e2e?hostaddr=10.0.0.5` | allowed | `127.0.0.1` (pg ignores `hostaddr`) |
| `…@127.0.0.1:5432,db.prod:5432/eve_e2e` | refused | parse error |
| `…@127.0.0.1/eve?dbname=eve_e2e` | refused | `eve` |
| `…@127.1/eve_e2e`, `socket:` form | refused | — (safe direction) |

- **Judgement:** the `?host=` override bypasses the host check, but only if the database name also contains `e2e` and someone writes a `host=` parameter. A pasted production URL won't satisfy both by accident, so the finding's intent ("refuse a mistaken shared or production URL") holds. The fix is small: logged as **SEC-H-01 (Low)**.

### SEC-P2-03: committed probes (Low → closed)

- **Api** (`qa-check-this-job-paste.int-spec.ts`): the six hosts match my Phase 2 appendix. Each host has a tripwire handler: the metadata server answers, `redirect.example` answers with a 302 to Greenhouse, and LinkedIn answers. A `request:start` listener records hosts and asserts that none matches the suspicious set. The test also asserts `outbound.urls == []` and that no model call was made. The CSRF case asserts 403 `csrf_invalid` and that both `job_posting` and `candidate_posting` are empty. Teeth: QA's mutation "api fetches the pasted URL first" fails all 6 cases.
- **Web** (`hiring-view.test.tsx`): `javascript:` in `applicationUrl` and in `applyUrl`, plus HTML in title, company and `skipDetail`. It asserts no `javascript:` href anywhere in the document, at least one link in the region, every region link starts with `/postings/`, and no `img[src=x]` or `svg[onload]`. Teeth: QA's mutation rendering `applyUrl` as an href fails it.
- **Meaningful:** yes. They cover P2-2(b), P2-4(b) and P2-5(c) as the finding asked.

### SEC-P3-01: `canonicalUrl` prefix (Low → closed)

- **Code:** `stackPostSchema.canonicalUrl = z.string().startsWith("https://www.linkedin.com/")`, shared by `stackPostsResponseSchema` and `hiringPostsResponseSchema`. The web parses both list responses through these schemas (`stack-post-repository.ts` `fetchStackPosts`, and `hiring-repository.ts`) before `stack-post-list.tsx:80` uses the value as `href`.
- **My bypass probes** against the built schema. Refused: `https://www.linkedin.com.evil.example/`, `https://www.linkedin.com@evil.example/`, `https://user:pw@www.linkedin.com/`, `HTTPS://WWW.LINKEDIN.COM/x`, `https://www.linkedin.com\@evil.example/`, `https://www%2elinkedin.com/`, `https://www.linkedin.com:443/x`, `\0https://…`, plus the committed `javascript:`, `data:`, `http:`, bare host and leading-space cases. Accepted: `/@evil.example`, `/\\evil.example/x`, `//evil.example/x`, `/%2F%2Fevil.example`, `/\tjavascript:alert(1)` and `/ /x`. **WHATWG `new URL` resolves every accepted value to host `www.linkedin.com` with scheme `https`.** Because the prefix ends in `/`, the authority is fixed, and nothing after it can change host or scheme. The tab case becomes the path `/javascript:alert(1)` on LinkedIn.
- **Existing data:** migrations `0013-stack-posts.ts:44` and `0021-hiring-posts.ts:57` enforce `canonical_url like 'https://www.linkedin.com/%'`, which is case-sensitive and the same prefix. Every stored row parses, so the change is compatible. The api int specs that parse these schemas, and the full e2e run (236/236 per QA), pass.
- **Residual (no finding):** the daily email reads `canonicalUrl` from DB rows, not through the schema (`email-content.ts:395`, `:427`). The DB check still guards that path, and the finding allowed either the contract or the render option.

### SEC-P3-02: overrun warning holds no URLs, basis or PII (Low → closed, code part)

- **Code:** `stack-posts-jobs.ts` `warnIfOverrun`. The message is built only from `Math.floor(elapsed/60000)`, the constant 360 and `hiring.length`: no Candidate id, feed, URL, basis text or error text. The clock is the injected `CLOCK`. The threshold is strictly greater than 6 h.
- **Test:** `stack-posts-jobs.spec.ts` asserts the exact string. In the failing-reader case, the thrown error carries a feed URL and the test asserts that the `warn` calls equal exactly the counts line. The `error` logs touched by this path are existing ones that use `safeErrorSummary` (class name and own frame only). The existing per-Candidate line logs a Candidate UUID, which is pre-existing and not PII content.
- **Ops-doc skip:** acceptable. The finding gave that part to DevOps with EPIC-0002 slice C.

## Skips: no new risk

- **CR-P3-01 (content-type guard):** no code changed, so behaviour matches `d0ac0b4`. A cross-site form-encoded POST still can't carry the `x-csrf-token` header, so the CSRF check refuses it. A same-origin form body only reaches the contract's field validation. No new exposure. If it is ever done, it needs an EPIC-0005 contract revision.
- **SEC-P3-03 (verification-basis retention wording and DELETE route):** no change. It stays the same accepted Low from Phase 3 (SEC-E7-06), with the basis per Candidate under RLS, returned only to its author and never logged. No new risk.

## Rest of the diff

- CR-P3-02 (required Hiring email fields) is type-only. Titles still go through `untrusted()`, and the golden output is unchanged.
- CR-03 (Submission list key prefix) changes only client cache invalidation. Server-side approval checks are untouched.
- CR-P1-01 adds an int test only. CR-P3-05 removes one blank line.
- `apps/e2e/package.json` adds `node --test`, with no new dependency.
- No secrets in the diff. The only credentials are synthetic test values (`e2e-admin`, `SECRET-PASSWORD` in an assertion). No dependency changes.

## Vulnerability findings

| ID | Severity | Component | Description | Recommended fix |
|---|---|---|---|---|
| SEC-H-01 | Low | `apps/e2e/support/database-locality.ts` | The guard reads the host from the URL authority, but `pg` lets a `host=` query parameter override it. `postgres://u:p@127.0.0.1/eve_e2e?host=db.prod.internal` passes the guard and connects to `db.prod.internal`. An accidental bypass needs both a `host=` parameter and a database named `*e2e*`. | Validate the values that `pg` will use: parse with `pg-connection-string`'s `parse()` (already a transitive dependency), then check `host` (and refuse any `host` query parameter unless it is a local socket path or a loopback address) together with `database`. Or simply refuse any URL with a `host`/`hostaddr` search parameter unless `E2E_ALLOW_REMOTE_DB=1`. Add the probe row to `database-locality.test.ts`. Owner: qa test owner / backend-engineer. Follow-up, **not a blocker**. |
| SEC-H-02 | Low | `packages/contracts/eslint.config.js` (ADR 0012 guard) | Residual lint gaps after SEC-P1-01: aliasing (`const g = globalThis; g.fetch`, `Reflect.get`) and dynamic `import("node:https")`/`import(x)`. `tsc` and the runtime stub cover the DOM-only and direct-global cases. Nothing covers dynamic import of a Node network module. Only a contributor can introduce these. | In the builder's override, add `globalThis`, `window` and `self` to `no-restricted-globals` (the builder needs none of them), and add `no-restricted-syntax` for `ImportExpression`. Add a lint-guard case for each. Owner: backend-engineer. Follow-up, **not a blocker**. |
| SEC-H-03 | Low (informational) | `buildHiringSearchGroups` | Cf characters (U+200B, U+202E bidi override) are kept. A lone surrogate makes `encodeURIComponent` throw `URIError` (same as on base). All are unreachable while `JOB_CRITERIA_ENTRY_PATTERN` holds. | When EPIC-0002 B1 loosens the term schema, also strip `\p{Cf}` and lone surrogates (`/\p{Cs}/u`), or reject them at the schema. Owner: backend-engineer, with B1. No action now. |

No `BLOCKER[...]` is raised.

## Authentication and authorization review

The batch does not change sessions, credentials or authorization. CSRF on `POST /v1/job-postings/links` is now pinned by a committed test (403 `csrf_invalid`, nothing stored). No admin or elevated flow is added. The e2e superuser connection is test-only and now locality-guarded (residual SEC-H-01).

## Secrets and credentials review

| Location | Handling | Acceptable | Change |
|---|---|---|---|
| `E2E_DATABASE_ADMIN_URL` (opt-in e2e) | From env, checked by the locality guard; the error never prints the password | Yes | SEC-H-01 hardening |
| Default e2e admin URL `postgres://postgres:e2e-admin@127.0.0.1:<port>/eve_e2e` | Synthetic, throwaway container | Yes | None |
| Test literals (`SECRET-PASSWORD`, `SECRETPW` in QA's run) | Assertion data only | Yes | None |

No production secret appears in the diff.

## Dependency and supply chain risks

No dependency added or upgraded. The e2e `test` script uses Node's built-in `node:test` with `--experimental-strip-types`.

## Data handling and privacy

No new data is collected or stored. The new log line holds counts only. Hostile `canonicalUrl` values are now refused at the client parse instead of reaching an `href`. Verification-basis retention is unchanged (SEC-P3-03, accepted).

## Security checklist

- [x] Link builder strips quotes, controls and line separators; encoding unchanged (SEC-P1-02)
- [x] Member-access outbound globals refused by lint in the builder (SEC-P1-01)
- [ ] Aliasing and dynamic-import lint coverage (SEC-H-02, follow-up)
- [x] `canonicalUrl` limited to `https://www.linkedin.com/` at the contract (SEC-P3-01)
- [x] E2E opt-in mode refuses non-local or non-e2e admin URLs; opt-in is explicit (SEC-P2-01)
- [ ] Guard honours `pg`'s `host=` override (SEC-H-01, follow-up)
- [x] SSRF, CSRF and hostile-render probes committed (SEC-P2-03)
- [x] Scheduled-read overrun warning with no identifiers (SEC-P3-02)
- [ ] Run-time bound noted in DevOps config (SEC-P3-02 ops part, DevOps with EPIC-0002 slice C)
- [ ] Verification-basis clear route and privacy sentence (SEC-P3-03, backlog)

## Overall risk rating

**Low.** The batch only tightens existing controls and adds tests. Each change is narrow, has a failing-before test (confirmed by QA mutation runs), and my own bypass probes confirm it. The three residuals are developer-guardrail gaps or unreachable inputs. None can be triggered by an external attacker against the running product.

## TL;DR for the engineering manager

The hardening batch does what the security findings asked. The dashboard now refuses any post link that isn't a LinkedIn https URL. Search terms can't smuggle line breaks or control characters. The e2e suite refuses to wipe a non-local database unless someone explicitly sets `E2E_ALLOW_REMOTE_DB=1`. The SSRF and XSS probes from the earlier review are now permanent tests. A slow scheduled read now logs a warning that holds no personal data. I tried the obvious bypasses (look-alike hosts, `user@host` tricks, uppercase, backslashes, encoded dots) and none got through. Nothing blocks this batch. Two small follow-ups are worth doing: make the e2e database guard also honour Postgres's `?host=` override (SEC-H-01), and close the remaining lint loopholes for the link builder (SEC-H-02). **Recommendation: PASS. Security is not a merge blocker.** This is not a merge or release approval.

## Cost reporting

Mode `reporting_only`. Estimate unavailable: no pricing or token telemetry in this session. Actual cost unavailable.
