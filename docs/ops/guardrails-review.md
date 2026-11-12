# Guardrails review: PR #113 (4d71a21b)

I reviewed this independently and did not write the change. I changed nothing except this file and
ran git read-only only. Scratch files went under `$TMPDIR`. Running the suites wrote vitest's own
`apps/web/node_modules/.tmp/test-results.json`.

Verdict: **BLOCKER**. `known-failures` cannot match the reds it lists, and it reports green on a
run whose suites failed. Three other claims are partly true: `test-file` misses one zero-test
case, `artifacts` disagrees with the pipeline, and the preflight receipt certifies nothing on
some clients.

## What I ran

| Command | Result |
|---|---|
| `pnpm agents:check` | `Agent files are in sync.` / `Tier policy: clear.` exit 0 |
| `pnpm agents:test` | `tests 59, pass 59, fail 0` |
| `pnpm factory:test` | `tests 149, pass 142, fail 7` (see M6: one of the 7 is new) |
| `node --test factory/*.test.mjs factory/adapters/*/*.test.mjs .agents/skills/skills.test.mjs scripts/agents/sync.test.mjs` on `git archive 4d71a21b~1` | `tests 95, pass 89, fail 6`. These are the same 6 portability or README failures as at HEAD. `designer owns layout and copy slots ... review mode is wired` passes before the change and fails after it. |
| integration run of `row-level-security`, `cross-candidate`, `simplify-eve-migration` int-specs, JSON report to `$TMPDIR/kf.json` | `Tests 7 failed \| 71 passed (78)`. These are the same 7 reds the doc lists. |
| `pnpm agents:known-failures --report $TMPDIR/kf.json` | `0 known failure(s), 7 unexpected, 7 listed but passing`, exit 1 |
| `pnpm --filter @eve/web exec vitest run` (whole suite) | `Tests 1 failed \| 3440 passed (3441)`, 66 s. Nothing is slower than 5 s; 13 tests are slower than 3 s. |
| `cd apps/api && pnpm exec eslint scripts/live-check` | clean. With `no-explicit-any` forced back to error: `20 problems (20 errors)` |

## BLOCKER

**B1. The known-failures list matches none of the failures it names.**
Files: `docs/ops/known-failures.md:17-23`, `scripts/agents/known-failures.mjs:27`.

- The script compares vitest's `fullName`, which joins the ancestor titles and the test title with
  spaces. The doc rows are paraphrases with a colon and shortened titles. For example:
  - doc: `RLS catalog: every application table is classified, ...`
  - real: `RLS catalog (architecture r2, catalog test) every application table is classified, ...`
  - The registry and simplify-eve rows also drop half of their titles.
- Against a real run of the three files the output is:

  ```
  0 known failure(s), 7 unexpected, 7 listed but passing
    unexpected: RLS catalog (architecture r2, catalog test) every Candidate table's policy keys on ...
    ...
    listed but passing (remove the row): RLS catalog: every Candidate table's policy keys on ...
  exit=1
  ```

- So the check fails on every run of the current tree. Its own advice ("remove the row") would
  delete the whole list.
- The documented command also cannot work as written:
  - The doc says `pnpm agents:known-failures --report apps/api/node_modules/.tmp/test-results.json`.
    Running it gives `ENOENT`.
  - `apps/api/vitest.config.ts` has no JSON reporter. Only `apps/web` writes that file.
  - `pnpm test:file` does not write a report either.
  - The two-command recipe at `docs/ops/known-failures.md:7-8` is therefore broken from both ends.
  - Running one file would also mark the rows from the other two files as "listed but passing".
- The unit test (`known-failures.test.mjs`) uses invented names, so it never touched the real
  shape.

**B2. `known-failures` reports green when a suite fails.**
File: `scripts/agents/known-failures.mjs:23-31`.

- `failedTests` reads only `assertionResults[].status === "failed"`. It ignores the file-level
  `status`/`message`, `numFailedTestSuites` and `success`. I built real vitest JSON reports:

  | Case | vitest | known-failures (empty list) |
  |---|---|---|
  | `beforeAll` throws (`db down`) | exit 1; `numFailedTestSuites: 1`; tests reported `skipped` | `0 known, 0 unexpected, 0 listed but passing`, **exit 0** |
  | file imports a missing module | exit 1; `assertionResults: []` | **exit 0** |
  | `{}`, `[]`, `{"success":false,"numFailedTests":5}` | n/a | **exit 0** |

- A new test file that fails to load is exactly the "new red" the doc promises cannot hide among
  the known ones. The integration project's `globalSetup` and per-file `beforeAll` are the likely
  places for that to happen.
- Fix: fail on any `testResults[].status === "failed"` whose failures are not all listed, and on
  `success === false` with nothing attributed. Refuse a report that has no `testResults` array.

## MAJOR

**M1. `test-file` counts skipped and todo tests as executed.**
File: `scripts/test-file.mjs:13-14`.

- The parser takes the parenthesised total, which includes skipped and todo tests. Real vitest
  output:

  ```
  Test Files  1 skipped (1)
  Tests  3 skipped (3)        -> countFromOutput = {"files":1,"tests":3}, vitest exit 0
  Tests  1 todo (1)           -> {"files":1,"tests":1}
  ```

- A file gated by `describe.skipIf(!process.env.DATABASE_URL)` therefore reports `3 test(s) executed`
  and exits 0. That is a green run with zero tests executed, the case the script claims to catch.
  The repo uses `skipIf` already, for example `apps/api/test/__golden__/snapshot-guard.spec.ts:69`
  and `apps/api/src/career-profile/resume-text.spec.ts:79` (`16 passed | 1 skipped (17)` reported
  as 17 executed).
- The unit test at `scripts/test-file.test.mjs:12-18` locks this in: it counts `5069 skipped` as
  executed.
- Fix: count `passed + failed` and treat executed == 0 as exit 2.

**M2. The artifact gate's inputs contradict the pipeline it guards.**
File: `scripts/agents/artifacts.mjs:8-25`.

- `code-review` requires `security-review`. But `.agents/reference/orchestrator.md:61` runs [7]
  Security and [8] code review in parallel. The gate either refuses the code review or forces the
  two to run one after the other.
- `orchestrator.md:124-130`, new in this PR, places `security-review.md` and the other review files
  in `features/active/<EPIC>/reviews/`. `artifacts.mjs` looks only in the feature root. With
  `reviews/security-review.md` present, I got:

  ```
  Artifacts for code-review: 1 missing in e3
    - security-review
  ```

- `design` always requires `copy-deck`. But Copywriter is a fast-lane role that is skipped when no
  strings change (`AGENTS.md`, Role activation policy).
- Every gate requires `prd`. But the bug route runs on "an approved bug brief" with no new PRD
  (`orchestrator.md:17-20`).
- On the real features, FEAT-0012, FEAT-0013 and FEAT-F2 are refused for every gate:
  - FEAT-0012 and FEAT-0013 use `scope.md` and `design-decisions.md`.
  - FEAT-0001, 0005, 0008 and 0009 are refused for `code-review` only because `security-review` is
    missing.
- A gate that blocks legitimate runs will be bypassed. Creating an empty `copy-deck.md` is the
  obvious workaround, and it works (see m3).

**M3. The preflight receipt can certify a probe that never ran, and the ledger never binds it to the dispatch.**
Files: `scripts/agents/preflight.mjs:106-118`, `scripts/agents/ledger.mjs:134-147`.

- With `--client claude-code` (no `baseURL`), or opencode with a provider that has no `baseURL`,
  the result is `{kind:"ready", note:"no remote provider to probe"}` and a receipt is written:

  ```
  ready: sonnet  exit=0  -> .preflight-gherkin.json
  HOME=<fake> ... preflight architect --client opencode --record ...  -> ready, receipt written
  ```

- The ledger checks only that `.preflight-<role>.json` exists and is less than 10 minutes old. It
  does not check `model`, `tier` or the receipt's own `role`:
  - A receipt for `sonnet` admitted `--tier lead --model haiku`.
  - A receipt whose body named another role admitted `--model opus`.
- `--force` leaves no trace. The appended row is identical to a checked one. The row I added was
  `{"round":"1","role":"nobody","tier":"advisor","model":"opus",...}`.
- The rest behaved correctly:
  - 9:59 old: accepted.
  - 10:01 old: refused.
  - 1 minute in the future: refused.
  - An unparseable `at`: refused.
  - `--tier Lead`: rejected.
- `--record` with no value silently writes nothing and still exits 0. Its usage line
  (`preflight.mjs:3`, `:97`) does not mention `--record`.

**M4. `AGENTS.md` now gives two orders for the same step, and the script enforces only one.**
`AGENTS.md:44-46` (Run start, item 8) says preflight `--record`, then `ledger add`.
`AGENTS.md:158-161` (Role model policy, steps 3-4) says to add the ledger row first, then run
`pnpm agents:preflight <role>` with no `--record`. `docs/ops/agent-models.md:29` matches the old
order too. An orchestrator that follows the Role model policy, which rule 12 tells it to read before
dispatching, now gets `ledger: no fresh preflight receipt`.

**M5. The split leaves dangling references, and moved text is not the only thing that changed.**

- `.agents/rules/12-check-policies-first.md:16,19` is auto-loaded. It sends the agent to the
  `AGENTS.md` sections "Fast lane for small fixes" and "Revision loop". Both now exist only in
  `.agents/reference/orchestrator.md`.
- `AGENTS.md:83-84` says "The fast lane under Bounded implementation runs", which is no longer in
  that file.
- `orchestrator.md:149` says "Follow AGENTS.md Instructions steps 1–8", but the Instructions are in
  `orchestrator.md` itself.
- I diffed the removed lines against `orchestrator.md`. Everything removed reappears word for word,
  except:
  - the team table, which was only reformatted;
  - the "Only when explicitly requested, Data Analyst and Growth..." line. Its indentation went from
    3 to 5 spaces (`orchestrator.md:58`), so it now nests under the [5e] bullet instead of step 4.
- Two sections are new rules, not moved text:
  - `orchestrator.md:124-136` covers reviews in `reviews/` and dispatching in the background. The
    `AGENTS.md:313-324` pointer summarises them.
  - The `reviews/` rule contradicts `.agents/reference/output-files.md:24-39`, which keeps
    `security-review.md`, `design-review.md` and `code-review.md` in the feature root. It also
    contradicts every existing feature and `artifacts.mjs` (see M2).
- The pointer itself is well worded and says when to read the file.

**M6. The split broke a test that CI never runs.**
`.agents/skills/skills.test.mjs:250` asserts that `AGENTS.md` mentions `design-review.md`. That
string moved to `orchestrator.md`. The test passes at `4d71a21b~1` and fails at HEAD:

```
AssertionError [ERR_ASSERTION]: The input did not match the regular expression /design-review\.md/.
```

- `skills.test.mjs` runs in `factory:test`. The PR added its own tests to that same script.
- CI (`.github/workflows/ci.yml:40-41`) runs only `agents:check` and `agents:test`.
- `factory:test` already had 6 red tests, so a seventh went unnoticed.

**M7. The known-failures list makes red isolation tests look normal, and no person owns them.**
File: `docs/ops/known-failures.md:17-23`.

- Six of the seven rows are the RLS catalog and the cross-Candidate route registry.
- I confirmed the failures are list drift:
  - `lead` is present and has RLS: `expected [ Array(36) ] to deeply equal [ Array(35) ]`.
  - The registry: `expected [ …(99) ] to deeply equal [ …(96) ]`.
- But the registry test is what guarantees that every authenticated route has a cross-Candidate
  case. Three `/v1/leads` routes currently have no isolation test. That is a coverage gap, and the
  doc records it as a footnote.
- Every owner cell is "separate `lead` change". That names no person and no issue, and there is no
  date or expiry.
- The simplify-eve row's reason, "fails identically on origin/main", is an observation, not a
  cause.
- I would require an owner (a person or an issue link) and a date added on every row. I would also
  require a statement that security and isolation tests cannot be listed without a linked fix.
- Exact name equality is the right shape: substring matching would let a new red hide. It only
  works if the names come from the report itself (see B1).

## MINOR

**m1. `stale`: a malformed `--max-behind` disables the distance check.**
File: `scripts/agents/stale.mjs:28`.

- `--max-behind abc`, or `--max-behind` as the last argument, gives `NaN`, and `behind > NaN` is
  false. `staleReport({behind:500, maxBehind:NaN})` returns `{ ok: true }`. Both CLI cases printed
  `Base: current` with exit 0.
- `--no-fetch` silently trusts whatever local `origin/main` is.
- `git diff origin/main HEAD` compares commits only, so an uncommitted edit to `models.json` is not
  seen.
- Correct cases:
  - No git repo: exit 1 (`stale: Command failed: git rev-list ...`).
  - A missing `origin/main`: also fails through `rev-list`.

**m2. `testTimeout: 15_000` hides a slow-by-design pattern, not a loaded machine.**
File: `apps/web/vite.config.ts:106-108`.

- The 13 slowest tests (3.1–3.4 s each) are all load-error states, for example
  `hiring-view.test.tsx`, `stack-posts-page.test.tsx` and `automatic-expiry.test.tsx`.
- `apps/web/src/app/providers/query-client.ts:6,42` retries 5xx errors twice with TanStack's default
  backoff (1 s + 2 s), so each such test waits about 3 s of real time.
- That leaves only 2 s of headroom under the old 5 s limit, which explains the "different timeout
  each run".
- This is not a product performance problem; the backoff is intended. The fix belongs in the test
  client: `retryDelay: 0` or fake timers. Tripling the timeout also triples the time before a hung
  test is reported.

**m3. `artifacts` checks only that a name exists.**
File: `scripts/agents/artifacts.mjs:46-49`.

- These all pass:
  - an empty `prd.md`;
  - a directory named `api-contract.md`;
  - an empty `gherkin/` directory;
  - a zero-byte file named `gherkin`.
- These behaved correctly:
  - `.r10.md` is accepted;
  - `QA` or ` qa` gives "unknown gate", exit 1;
  - a missing directory lists every input as missing, exit 1.
- `--gate constructor`, `--gate toString` and `--gate __proto__` exit 1, but with the message
  `inputs.filter is not a function`.

**m4. The `eslint` override is defensible.**
File: `apps/api/eslint.config.js:370-375`.

- `scripts/live-check/` is imported only by `apps/api/vitest.live.config.ts`. Nothing in `src/` or
  `test/` imports it, and `tsconfig` builds `src` only.
- All 20 errors are `any` casts against provider responses and test doubles in
  `live-generation.live.ts`.
- One caveat: `scripts/` is not in any `tsconfig` include either. The harness's
  `new DocumentsService(repository as any, ...)` is therefore neither linted for `any` nor
  type-checked.
- If the service signature drifts, the live check, which is cited as evidence in the FEAT-0012
  decisions, can break or mislead silently. A file-level disable plus a `tsconfig` that includes
  the harness would be tighter.

**m5. `test-file` treats `--file` as a substring filter.**
File: `scripts/test-file.mjs:39-46`.

- `--file src/app` ran `87 file(s), 2268 test(s)` and exited 0, although the script claims to run
  one file.
- On a test failure it prints counts only, not the failing names.
- These behaved correctly:
  - An unknown package gave `could not read a summary` (`No projects matched the filters`), exit 2.
  - An unknown `--project` also exited 2.
  - A non-matching path gave `0 file(s), 0 test(s) executed`, exit 2.

**m6. `known-failures` parsing edge cases.**
File: `scripts/agents/known-failures.mjs:7-20`.

- Every case below fails loudly (exit 1); none is silent:
  - An escaped `\|` in a name splits the row.
  - A heading with different case, or a trailing space, means no rows are read, so everything is
    "unexpected".
  - A later table anywhere below the heading is also read, so its header and `---` rows become
    "listed but passing".

**m7. Prettier would break `agents:check`.**
File: `AGENTS.md:146-153`.

- The PR prettier-formatted parts of `AGENTS.md`, including the team table and list spacing.
- Running prettier 3.9.10 on the file also pads the generated tier table, after which
  `sync.mjs --check` would report the file stale. Nothing in `.prettierignore` protects it.
- At `AGENTS.md:48`, the second line of item 9 starts at column 0.

**m8. A web test is red at HEAD and not listed.**

- `src/app/__tests__/stack-feeds-per-candidate.test.tsx:538` (`SFRG:76 a stale page: the 409 shows
  the API message ...`) fails in isolation twice: `pnpm test:file` gave `72 test(s) executed`,
  exit 1.
- It is unrelated to this diff, which changed only the timeout, and it fails in about 100 ms.
- It is not in `docs/ops/known-failures.md`. I did not establish whether it predates the PR.

## Wiring

- `package.json` has the new scripts: `agents:stale`, `agents:artifacts`, `agents:known-failures`
  and `test:file`. Their tests are in both `agents:test` and `factory:test`.
- `agents:check` and CI run none of the new runtime checks. That is reasonable for `stale` and
  `artifacts`, which need run context.
- The only automatic check is the receipt test inside `ledger add`, and only when the orchestrator
  uses the ledger CLI. Everything else is documented in `AGENTS.md` and depends on habit.
- `known-failures` could run in the integration CI job once B1 and B2 are fixed.
- `sync --check` still manages the tier table. The markers are present, and it now also validates
  `.agents/reference/*.md` links, which pass.

## Not verified

- `stale` against a branch that is really more than 30 commits behind, or whose `models.json`
  really differs. I would have needed to write to git; I verified the logic only through
  `staleReport` and by reading the code.
- A preflight probe against a live provider. I did not spend a request on it.
- Whether the m8 web failure predates this PR.

## TL;DR

- **Verdict: BLOCKER.**
- **BLOCKER (2):**
  - B1: none of the seven names in `docs/ops/known-failures.md` matches vitest's `fullName`. A real
    run gives `0 known, 7 unexpected, 7 listed but passing`, and the documented report path is
    never written.
  - B2: `known-failures` exits 0 when a `beforeAll` throws, when an import fails, or when the report
    is empty or summary-only.
- **MAJOR (7):**
  - M1: `test-file` counts skipped and todo tests as executed, so an all-skipped file passes.
  - M2: the `artifacts` code-review gate needs `security-review`, which runs in parallel and now
    lives in `reviews/`. The gate also wrongly requires `copy-deck` and a PRD.
  - M3: the preflight receipt is written without any probe on claude-code, is not bound to the
    model or tier, and `--force` leaves no trace.
  - M4: `AGENTS.md` gives two orders for preflight and the ledger.
  - M5: rule 12, `AGENTS.md:83` and `orchestrator.md:149` point at moved sections, and two new
    rules came in as if they were moved text.
  - M6: the split broke `skills.test.mjs:250`, which CI never runs.
  - M7: red isolation tests are listed with no named owner.
- **MINOR (8):**
  - `stale` accepts a `NaN` limit;
  - the 15 s timeout hides real-time retry backoff;
  - `artifacts` passes on empty files;
  - the `eslint` override is defensible, but the harness is not type-checked;
  - `--file` is a substring filter;
  - parser edge cases fail loudly;
  - prettier would break the tier table;
  - one web test is red and not listed.
- **Verified:**
  - the zero-match path of `test-file`;
  - the ledger receipt window (boundaries included) and `--force`;
  - unknown and wrong-case gate names;
  - the AGENTS.md move is word for word apart from one indentation change;
  - `eslint` is clean.
- **Not verified:**
  - live `stale` with a real branch more than 30 commits behind or real `models.json` drift (it
    would need git writes);
  - a live provider probe;
  - whether the `SFRG:76` red predates this PR.
- **First change:** make `known-failures` take its names from the report's real `fullName`. It
  should also fail on suite-level failures, `success:false` and a missing `testResults`, and the
  API vitest config should write the JSON report the doc points to.
