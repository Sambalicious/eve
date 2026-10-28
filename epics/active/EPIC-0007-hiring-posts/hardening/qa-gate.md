# EPIC-0007 hardening batch: QA gate

- **Candidate:** `/Users/sambalicious/Desktop/codes/job-assistant-worktrees/hardening`, branch `chore/epic-0007-hardening`, HEAD `37248117a52ed70fce20cc0b67609373530a2c32`, base `origin/main` `d0ac0b4`. Working tree clean before and after the gate. HEAD unchanged at the end.
- **Verifier:** QA gate session. I wrote none of the 10 commits. I added no tests and made no commits, so the candidate is the one the implementer handed off.
- **Inputs (sha256, first 16):** `follow-ups.md` `f4601c29c15ad57d`, `api-contract.r1.md` (candidate copy) `7315c7357746727b`, `implementation.md` `438c4100bd8a1362`.
- **Mutation work:** done in a throwaway detached worktree of the same HEAD (`$TMPDIR/kilo/qa-mut`), never in the candidate. Removed afterwards.
- **Logs:** `.runs/hardening/qa-logs/regression.log`, `e2e-run1-port5299.log`, `e2e-run2.log`.

## TL;DR

**PASS.** All three checks pass on `3724811`. 11 of 11 done items match their findings. Every behaviour change has a test that fails when I remove the fix. No assertion was weakened. Both skips are justified. Regression: 13 of 13 turbo tasks green in a single forced run (contracts 857, api 6897, web 2575, e2e unit 4), with no timeouts to rerun. Full Playwright e2e: 236 of 236 passed. The first e2e attempt failed 234 tests because `E2E_WEB_PORT` moves the web server but not Playwright's `baseURL`. That is a harness defect already present on `origin/main`, not a regression from this batch. No blockers for this batch. I confirmed the implementer's Operator re-paste bug and recorded it below as a follow-up for the morning (FU-4 proposed). Next: Security candidate review and a fresh independent code review of `3724811`. This is not merge or release approval.

## Check 1: affected items

Verdict: **PASS.**

Fail-before means I reverted the fix (or applied a targeted mutation) in the throwaway copy and ran the new tests. All counts below are from my runs, not the implementation report.

| Item | Matches finding | Fail-before evidence (throwaway copy) | Assertions weakened |
|---|---|---|---|
| SEC-P1-01 | Yes. `no-restricted-properties` for `globalThis`/`window`/`self` × `fetch`/`XMLHttpRequest`/`WebSocket`/`EventSource`, scoped to the builder file like the existing rule. | Base `eslint.config.js` restored: 12 of the new cases fail (`refuses globalThis.fetch` … `refuses self.EventSource`). Fix restored: pass. | None |
| SEC-P1-02 | Yes. `unquoted` strips `["\p{Cc}\u2028\u2029]`, then drops blank terms. | Base `stack-search-links.ts` restored: 3 failed of 87 (the changed hostile case and both new control-character cases). | One changed expectation; see judgement below |
| CR-P1-03 | Yes. r1 already had the `"` rule at about line 240. The batch adds the control-character rule and a v1.20.1 changelog row. Doc only. | n/a (documentation) | n/a |
| SEC-P3-01 | Yes, contract option. `canonicalUrl` is `z.string().startsWith("https://www.linkedin.com/")`. Migrations 0013 and 0021 enforce the same `like 'https://www.linkedin.com/%'`, so stored rows still parse. The web parses both list responses with these schemas (`stack-post-repository.ts:50`, `hiring-repository.ts:56`). | Base `stack-posts.ts` restored: every refusal case fails (`javascript:`, `JAVASCRIPT:…`, `data:`, `http:`, look-alike host, …). | None |
| SEC-P2-01 | Yes. Locality check in `global-setup` (E2E_BASE_URL mode) and in `stackState()`. | Mutation "drop the e2e name check": 1 of 4 fails. Mutation "any truthy opt-in": 1 of 4 fails. End to end: `E2E_BASE_URL=… E2E_DATABASE_ADMIN_URL=postgres://u:SECRETPW@db.internal:5432/eve npx playwright test` stops in global setup with the locality error, exit 1, and the password is not printed. Default mode (`127.0.0.1`, `eve_e2e`) passes; see check 3. | None |
| SEC-P2-03 | Yes. Commits the Security probes: 6 SSRF hosts plus CSRF at the api, and hostile posting fields in the web. They guard existing controls, so they pass on old code. That is what the finding asked for. | Mutation "api fetches the pasted URL first" (`discovery-pipeline.ts`): all 6 SSRF cases fail. Mutation "web renders `applyUrl` as an href and the title as HTML" (`paste-job-link-form.tsx`): the web probe fails (`expected [ Array(1) ] to deeply equal []`). The probes have teeth. | None |
| CR-P1-01 | Yes. Integration test for the invitee backfill claim. | Mutation "claim target always `checking`": fails. Mutation "never take the backfill branch": fails. | None |
| CR-P3-02 | Yes. The four Hiring fields are required and the `??` fallbacks are gone. Fixtures pass `hiringVerified: false` with empty lists, which is the old "absent" meaning. | Base `email-stack-posts.spec.ts` against the new types: `tsc` reports a type error. The type change is enforced. The golden fixture's output is unchanged, and its spec passes in the regression run. | DSH:330 was renamed and rebuilt with explicit `false`/empty values. Both of its assertions are kept (`not.toMatch(/Hiring posts/)` and the exact summary line). Not weakened. |
| SEC-P3-02 | Yes, code part. Warning when the run takes more than 6 h. Counts only, no ids or URLs. | Removing the `warnIfOverrun` call fails 2 of 4 (the overrun case and the failing-reader case). | None |
| CR-03 | Yes. `submissionListQueryKey` is exported and `keepLists` matches by prefix. | Full revert of `3d4cd62` (test kept): 1 of 3 fails (the export or prefix test). Predicate forced to always invalidate: 1 of 3 fails (keepLists). Restoring only the old `queryKey[1] !== "list"` predicate passes 3 of 3. That is expected: CR-03 is a refactor with no behaviour change, and the old predicate behaved the same for today's keys. | None |
| CR-P3-05 | Yes. One blank line removed. Lint is clean in the regression run. | n/a | n/a |

**SEC-P1-02 changed expectation (`line\nbreak` → `linebreak`): accepted, not a weakening.** The old assertion said the builder keeps hostile terms exactly as entered. SEC-P1-02 requires the builder to strip line breaks, so the old oracle now contradicts an approved Security finding. The new expectation changes only that element. It still asserts the other 9 terms byte for byte, and every origin, path and parameter-key assertion in the case is unchanged. The new describe block adds stronger checks: no `\p{Cc}` or U+2028/2029 in labels, expressions or decoded URLs. Valid input cannot reach this path, because `JOB_CRITERIA_ENTRY_PATTERN` (`job-criteria.ts:14`, `/^[\p{L}0-9 .+#\-/_]+$/u`) already refuses control characters. The Gherkin line-break row (`hiring-alert-feeds.feature:522`) is about feed labels, not search terms, so no approved scenario conflicts.

**Skips: both justified.**

- **CR-P3-01:** the finding is gated on "after Security agrees" (`code-review-phase3.md:15`). The review says P3-17 and the "EPIC-0005 tests pass unchanged" rule argue against doing it in this epic. Adding the guard would change approved EPIC-0005 responses: a form-encoded body would get a plain 400 instead of the contract's field errors. This needs a Security sign-off and an EPIC-0005 contract revision first.
- **SEC-P3-03:** it needs a new copy slot (C-DATA-1 is final in `copy-deck.r3.md`) and a new `DELETE …/hiring-feeds/verification` route. Both are product decisions. The finding itself says "Backlog … Not a blocker" (`security-review-phase3.md:145`). The SEC-P3-02 ops note was also skipped: there is no EPIC-0007 DevOps config, and the finding assigns the note to DevOps. Not in scope for a code batch.

**Adversarial note on SEC-P1-01 (not a blocker).** I linted probe snippets against the builder path. The rule catches `globalThis["fetch"]` and `const { fetch } = globalThis`. It misses `globalThis.self.fetch(…)`, `(0, globalThis).fetch(…)`, `navigator.sendBeacon(…)`, `new Image().src = …` and dynamic `import()`. The finding asked for exactly the three objects, and the runtime "no I/O" spec (`stack-search-links.spec.ts`, which stubs globals) still backs up the lint rule. Recorded for Security as residual risk, not a defect in this batch.

## Check 2: regression

Verdict: **PASS.**

- **Command:** `pnpm turbo run typecheck lint test --concurrency=1 --force --continue`
- **Working directory:** the candidate worktree
- **Time:** started about 23:01:50Z, finished 23:05:53Z (4m3s). Load average 5.8 at the start, about 24 at the end.
- **Result:** exit 0. `Tasks: 13 successful, 13 total`. `Cached: 0 cached, 13 total`, and every task logged `cache bypass, force executing`.

| Package | typecheck | lint | test |
|---|---|---|---|
| @eve/contracts (+ build) | pass | pass | 16 files, 857/857 |
| @eve/api | pass | pass | 209 files, 6897/6897 |
| @eve/web | pass | pass | 128 files, 2575/2575 |
| @eve/e2e | pass | pass | `node --test`: 4 tests, 4 pass, 0 fail, 0 skipped |

No test timed out, so no unrelated rerun was needed. The PF-53 wall-clock failure and the web load timeouts seen in the implementer's runs did not occur here. The new e2e `test` script, run on its own (`apps/e2e: pnpm test`): exit 0, 4/4.

## Check 3: e2e

Verdict: **PASS** (run 2). Run 1 was invalid because of the environment; see FU-5.

| Run | Command | Result |
|---|---|---|
| 1 | `E2E_WEB_PORT=5299 pnpm --filter @eve/e2e e2e`, 23:13:10Z | Exit 1: 234 failed, 2 passed (2.1m). Every failure was `net::ERR_CONNECTION_REFUSED at http://localhost:5199/...`. Global setup started the web server on 5299, but `playwright.config.ts:29` sets `baseURL` to `http://localhost:${DEFAULT_WEB_PORT}` and ignores `E2E_WEB_PORT`. The same line is on `d0ac0b4`. This is an environment and harness failure, not product evidence. Log: `e2e-run1-port5299.log`. |
| 2 | `pnpm --filter @eve/e2e e2e`, default port 5199, which `lsof` showed free at 23:15Z, 23:15:48Z → 23:19:35Z | **Exit 0: 236 passed (3.8m)**, 0 failed, 0 flaky, 0 skipped. Real stack: Postgres 17 in throwaway Docker, the real api and web, the outbound stub, and the declared feed stand-in double. HEAD recorded in the log is `37248117…`. Default global setup uses `postgres://postgres:…@127.0.0.1:<port>/eve_e2e`, which passes the new SEC-P2-01 check. Log: `e2e-run2.log`. HTML report: `apps/e2e/playwright-report/`. |

The SEC-P2-01 refusal path (E2E_BASE_URL with a remote admin URL) is covered under check 1 above.

## Findings

No `BLOCKER` against this batch.

### FU-4 (proposed, for the morning): an Operator re-paste that backfills a posted date leaves the row in `checking` with nothing queued

- **Owner:** backend-engineer, after triage. **Category:** pre-existing product defect (Discovery paste path). **Source:** implementation report "Finding for the owner"; confirmed by this gate. **Not in this batch's scope.**
- **Reproduction (throwaway copy, probe appended to `apps/api/test/paste-evaluation-allowed.int-spec.ts`, not committed):** Operator `ada` pastes `https://boards.greenhouse.io/acme/jobs/4012345` while the ATS returns no date and gets `not_checked`. After `settled()`, she re-pastes the same requisition through `https://boards.greenhouse.io/embed/job_app?for=acme&token=4012345`, now dated, with a model reply queued. Then `settled()`, a 2 s wait, and `settled()` again. Observed: `{"first":"not_checked","again":200,"againBody":"checking","created":false,"row":"checking","queued":[],"model":0}`. Command: `npx vitest run --project integration test/paste-evaluation-allowed.int-spec.ts -t "QA probe"` (exit 0; the probe only logs).
- **Mechanism:** `discovery.repository.ts:203-205` claims the `not_checked` row to `checking` when evaluation is allowed (the Operator case) and returns `evaluate: true`. `DiscoveryPipeline.ingestPastedLink` (`discovery-pipeline.ts:144`) returns `evaluate: stored.result.created && stored.evaluate`, and `created` is false. So no evaluation starts, and nothing else moves the row out of `checking`. The run path (`readSource`) does queue these claims. The `created &&` guard dates from slice 3 (`8387930`).
- **Expected:** a backfill claim on the paste path should either be evaluated, as the run path does, or not be claimed. This is a Discovery behaviour decision (AC-5.8 under D13). Route through triage.

### FU-5 (proposed): `E2E_WEB_PORT` does not reach Playwright's `baseURL`

- **Owner:** QA test owner or devops. **Category:** test-harness defect, pre-existing on `d0ac0b4`. **Source:** this gate, run 1.
- **Actual:** `global-setup.ts:75` serves the web on `E2E_WEB_PORT`, but `playwright.config.ts:29` always uses `DEFAULT_WEB_PORT`. A non-default port fails every browser test with `ERR_CONNECTION_REFUSED`. This matters when two worktrees run e2e at once (the FU-1 case).
- **Correction:** derive `baseURL` from `E2E_WEB_PORT` when it is set. Not changed here, because it is outside this batch and QA does not repair harness code inside a gate.

### Residual risk for Security (advisory)

SEC-P1-01's lint rule has the bypasses listed under check 1. The runtime no-I/O spec still covers the builder.

## Regression safety net

- `pnpm turbo run typecheck lint test --concurrency=1 --force --continue` (all 13 tasks)
- `pnpm --filter @eve/e2e e2e` on the default port, until FU-5 is fixed
- `packages/contracts` `stack-search-links*.spec.ts` and `stack-posts.spec.ts` (builder output and the `canonicalUrl` gate)
- `apps/api` `qa-check-this-job-paste.int-spec.ts` and `paste-evaluation-allowed.int-spec.ts` (paste SSRF, CSRF and evaluation gating)

## Definition of done

All required checks pass on `37248117`. No tests were added, so no candidate change and no stale evidence. The input hashes are recorded above. The remaining gates are Security candidate review and fresh independent code review, in separate sessions. Release Manager is not enabled, so there is no release verdict.

## Cost reporting

Mode `reporting_only`. Estimate unavailable: no pricing or token telemetry in this session. Actual cost unavailable.
