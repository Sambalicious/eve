# EPIC-0007 hardening batch: independent code review

**Verdict: PASS (approve).** No blocking findings. Three Low advisory findings follow. This verdict doesn't approve merge or deployment, and it doesn't replace the Security candidate review.

## Findings

No `BLOCKER` findings in the reviewed scope.

### CR-H-01 (Low, advisory): a `?host=` query parameter gets past the SEC-P2-01 locality check

- **Where:** `apps/e2e/support/database-locality.ts:14-27`, used at `support/global-setup.ts:34` and `support/db.ts:20`.
- **Trigger:** `E2E_DATABASE_ADMIN_URL=postgres://u:p@localhost/eve_e2e?host=db.internal`.
- **Evidence:** `assertDisposableAdminUrl` reads only `new URL(...).hostname`, which is `localhost`, so the check passes. `pg` reads the URL with `pg-connection-string`, and the query parameter overrides the host. I ran `parse('postgres://u:p@localhost/eve_e2e?host=db.internal')` with the repo's own `pg-connection-string`, and it returned host `db.internal`, database `eve_e2e`. Overriding the database name with `?database=` or `?dbname=` does not work: both kept `eve_e2e`.
- **Impact:** low. The check is there to stop a mistake, not an attacker, and this bypass has to be written on purpose. A Unix socket path (`?host=/var/run/...`) is also local, and the check doesn't refuse it.
- **Fix (optional):** refuse any URL that has a `host` search parameter, or check the host that `pg-connection-string` parses. Add one test case for it. Owner: QA test owner.

### CR-H-02 (Low, advisory): the version label and the scope of the `canonicalUrl` tightening

- **Where:** `packages/contracts/src/stack-posts.ts:230-241` and the `api-contract.r1.md:649` changelog row.
- **Compatibility, checked:** `0013-stack-posts.ts:44` and `0021-hiring-posts.ts:57` both enforce `canonical_url like 'https://www.linkedin.com/%'`, and no later migration changes either check. `0016` only changes the unique index. In SQL `LIKE`, `%` matches zero or more characters, and `startsWith` matches the same set of values. So every stored row passes the new schema. The api never parses its own responses with these schemas (I grepped `apps/api/src/stack-posts` and found none). The only runtime consumers are the web repositories (`stack-post-repository.ts:50` and `hiring-repository.ts:56`), plus test fixtures that already use the prefix.
- **Observation 1:** `security-review-phase3.md:143` suggested a **minor** version. The batch calls it v1.20.1, a patch. Either is defensible, because no route or shape changes and all consumers are in this repo. Still, the change tightens a response schema, so a client that sees a bad value now fails, where it used to accept it. The patch label should be confirmed or changed when the next contract revision is written.
- **Observation 2:** the web parses the whole page. If one row breaks the rule, the whole list fails, not just that row. The database checks prevent this today, so it's acceptable as defence in depth.
- **Observation 3:** the email renderer (`email-content.ts:395, :427`) uses `canonicalUrl` from the database directly, with no schema check, so this change doesn't cover the email path. SEC-P3-01 mentioned both "the dashboard and email". The batch applied the fix the finding recommended (tighten the contract), and the database check still covers email. Security should decide whether email needs its own prefix guard.
- Owner: backend-engineer (contracts), with Security for observation 3.

### CR-H-03 (Low, advisory): the e2e `test` script relies on an experimental Node flag

- **Where:** `apps/e2e/package.json:11`, `"test": "node --experimental-strip-types --test support/*.test.ts"`.
- **Fit:** it works with the repo's Node (`.nvmrc` 22.13.0, `engines >=22.13`), where the flag exists and prints an `ExperimentalWarning`. Node 23.6 and later strip types without the flag. It joins the turbo `test` task (`dependsOn ^build`, and the package has no workspace dependencies). It matches the root `factory:test` style, which also uses `node --test`. The shell expands the glob. I ran `pnpm test` in `apps/e2e` on Node v26.6.0: exit 0, 4/4 pass.
- **Note:** the e2e package doesn't use Vitest the way the other packages do. For one pure helper, this is a reasonable choice with no new dependency. No change required.

## Per-item check

| Item | Matches its finding, nothing more | Notes |
|---|---|---|
| SEC-P1-01 | Yes | `no-restricted-properties` for `globalThis`/`window`/`self` × the four APIs, scoped to the builder file like the existing rule. There are 12 lint-guard cases. The rule doesn't catch `globalThis.self.fetch` or `navigator.sendBeacon` (QA gate note). The finding listed exactly these three objects, and the runtime no-I/O spec still backs the rule up. |
| SEC-P1-02 | Yes | `["\p{Cc}\u2028\u2029]/gu`, then blank terms are dropped. The same `unquoted` step covers the hiring phrases, the role phrases, the terms and the hint terms (`stack-search-links.ts:220-223`). `\p{Cc}` includes U+0085, and the test asserts it. |
| CR-P1-03 | Yes | r1 already recorded the `"` rule. The batch adds the control-character paragraph and the changelog row. |
| SEC-P3-01 | Yes | See CR-H-02. There are 3 accepted values, each allowed by the database check, and 10 refused values across all three schemas. |
| SEC-P2-01 | Yes | The check runs in `E2E_BASE_URL` mode and in `stackState()`. The opt-in must be exactly `"1"`, and the error doesn't contain the password. See CR-H-01. The `playwright.config.ts` change is only a comment. |
| SEC-P2-03 | Yes | The tests are committed probes, with tripwire handlers for all 6 hosts, plus a CSRF 403 check that nothing was stored. The web test has a hostile `applicationUrl`, `applyUrl`, title, company and `skipDetail`. QA's mutation run showed both probes can fail. |
| CR-P1-01 | Yes | Asserts that the backfill happened (`posted_at` is set). That shows the claim branch ran, not just the stored-URL shortcut. |
| CR-P3-02 | Yes | The four fields are required and the `??` fallbacks are gone. The fixtures pass `false` and `[]`, which is the old "absent" meaning, so the golden output is unchanged. DSH:330 was renamed, and both of its assertions are kept. |
| SEC-P3-02 (code) | Yes | `CLOCK` is global (`ClockModule` is `@Global`, imported in `worker.module.ts:39`), so injecting it adds no module wiring. The warning runs before the stack error is re-thrown, so an overrun is logged even when the read fails. The message holds counts only. The tests cover a 6 h boundary that doesn't warn and a run of 6 h plus 1 min that does. |
| CR-03 | Yes | `submissionListQueryKey` is exported from the entity's public `index.ts`, and `submissionListQueryOptions` builds its key from it. A local prefix helper replaces the hard-coded `queryKey[1]` check. This is a refactor that keeps behaviour the same, and the new tests cover both modes. |
| CR-P3-05 | Yes | One blank line removed. |
| CR-P3-01 skip | Justified | The finding is gated on Security agreeing. The guard would change the approved EPIC-0005 responses: a form-encoded body would get a plain 400 instead of field errors. That needs an EPIC-0005 contract revision. |
| SEC-P3-03 skip | Justified | It needs a new copy slot (C-DATA-1 is final) and a new `DELETE` route, and both are product or Copywriter decisions. The finding itself says "Not a blocker". The SEC-P3-02 DevOps note was also skipped, because the finding assigns it to DevOps. That is reasonable. |

**Test quality.** No assertion was weakened. The one changed expectation is `line\nbreak` → `linebreak` (`stack-search-links.spec.ts:276-277`). It changes only that element, which SEC-P1-02 now requires. The other 9 hostile terms are still compared byte for byte, and the origin, path and parameter-key assertions are unchanged. The new describe block adds stronger checks: no separators appear in labels, expressions or decoded URLs, and valid terms come out identical. Valid input can't reach this path, because `JOB_CRITERIA_ENTRY_PATTERN` already refuses control characters. Accepted.

## Verdict and scope

- **Repository:** job-assistant, worktree `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/hardening`, branch `chore/epic-0007-hardening`.
- **Head:** `37248117a52ed70fce20cc0b67609373530a2c32`. **Destination:** `origin/main` `d0ac0b4ef19ea7622db54a6f35750082a8e3b123`. **Merge-base:** the same SHA, so the branch is directly on top of main.
- **Commits:** 10 (`745bc22` to `3724811`). **Diff:** 28 files, +529/−25. I reviewed all of them, with no exclusions and no binary or generated files.
- **Working tree:** clean before and after (`git status --porcelain` empty). HEAD was unchanged at the end.
- **Review timestamp:** 2026-10-27, about 23:30Z.
- **Gate rationale:** independent (I wrote none of it), the comparison is pinned, I inspected every changed path, QA evidence exists for the exact SHA, and there are no blocking findings. So the verdict is PASS.

## Standards and spec coverage

- **Rules:** `AGENTS.md` (role policies; this review is read-only). I didn't open `CONTEXT.md` or `DESIGN.md` in detail, because no domain terms or UI design changed beyond the test-only web probe.
- **Authority:** `epics/active/EPIC-0007-hiring-posts/follow-ups.md`, `security-review-phase3.md:143-145`, `code-review-phase3.md` (CR-P3-01/02/05), the Phase 1 and Phase 2 findings listed in the follow-ups, `api-contract.r1.md` (the candidate copy), and `EPIC-0005 api-contract.md:274` (the `canonicalUrl` description, which agrees with the prefix).
- **Partial:** there is no separate approval record for v1.20.1 beyond the changelog row. Whether to call it a patch is left to the contract owner (CR-H-02).

## Verification

| Evidence | Result |
|---|---|
| QA gate `.runs/hardening/reports/qa-gate.md`, exact SHA `3724811` | PASS. Turbo `typecheck lint test --force`: 13/13 tasks. Playwright e2e: 236/236. Mutation checks on every behaviour item. |
| Local (mine): `apps/e2e: pnpm test` on Node v26.6.0 | exit 0, 4/4 |
| Local (mine): `packages/contracts: npx vitest run src/stack-posts.spec.ts src/stack-search-links.spec.ts` | exit 0, 338/338 |
| Local (mine): `pg-connection-string` parse probe | Confirms CR-H-01 |
| CI on the exact SHA | None. The branch isn't pushed. |

I didn't re-run the api integration suites or the full e2e suite. I relied on the QA gate's run on the same SHA.

## Risks and handoff

- Residual: the SEC-P1-01 lint rule can be bypassed (Security), and the email path for `canonicalUrl` depends on the database check alone (CR-H-02, Security).
- The pre-existing defects that QA reported (FU-4 Operator backfill stuck in `checking`, FU-5 `E2E_WEB_PORT` baseURL) are outside this batch. Both are routed to their owners through triage.
- Next: Security candidate review of `3724811`, in a separate session. Release Manager isn't enabled, so this run gives a verification result, not a release verdict.

## TL;DR

PASS for `37248117` against `d0ac0b4`. All 11 done items match their findings with no scope creep. The `canonicalUrl` tightening matches both database checks, so stored data still parses. No test was weakened, and the `line\nbreak` change is what SEC-P1-02 requires. CR-03 exports a clean list-key prefix. Both skips are justified. Advisories, all Low: a `?host=` override gets past the e2e locality check, the contract is labelled a patch where Security suggested a minor and the email path isn't covered by the tightening, and the e2e test script relies on an experimental Node flag. This is not merge or deploy approval.
