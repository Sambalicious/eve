# EPIC-0014 Outreach messages: independent code review

Reviewer: fresh independent session (`.agents/skills/code-review/SKILL.md`). I did not write any of this candidate. I changed no product code, tests or specs. The only file I wrote is this report.

## Findings

### CR-1: BLOCKER[backend-engineer]: the target company's exact name is hidden from the claim check and the judge, so a made-up job at the target company can pass

- **Where:** `apps/api/src/outreach/outreach-rules.ts:148-155` (`checkForm`) and `:340-353` (`checkParts` passes `target = null`).
- **Trigger:** the model writes a Statement such as "I worked at Northwind Labs for 5 years." It cites a real fact (F1, 5 years at Brightwave Ltd), and the Application's company is "Northwind Labs".
- **Evidence:** I ran a scratch probe outside the source tree (`$TMPDIR/cr14/probe/rules.probe.ts`) that calls `splitParts` and `checkParts` directly:
  - The sentence about the target company came out `removed: null, needsJudge: true`.
  - The same sentence with "Contoso" came out `removed: "claim"`.
  - `checkForm` rewrites the exact company name to "the company" before both the claim check and the judge prompt (`judgeItems` sends `checkText`). The judge therefore reads "I worked at the company for 5 years" next to a fact that says 5 years at a company, and it cannot see that the claim is about the Reader's own employer.
  - If the judge says yes, the stored text reads "I worked at Northwind Labs for 5 years." That is an invented employer, which PRD AC 3 ("never an invented … employer") and AC 2.3 forbid. Documents would hard-drop this sentence through `names_target`.
- **Cause:** deviation 2 in CURRENT.md (`names_target` off for outreach, owner-confirmed) was carried out by blanking the names everywhere. It only needed to stop treating the names as claims inside the role/company phrase that AC 2.6 allows. The Ask path needs this blanking. Statements do not.
- **Confidence:** high that code lets it through to the judge. Medium on how often the judge passes it. Either way the guarantee rests on one model reading text with the name blanked out.
- **Fix (owner: backend, product decision for the owner):** in a Statement, the exact company or role title should either fail (pass `LetterTarget`, as documents do, for Statements only) or stay visible to the judge (do not blank it in `checkText` for Statements). Keep the blanking for Asks, where AC 2.6 needs it. Add a rules test for "I worked at <target company> …" and "I was a <target role title> at <target company>".

### CR-2: MAJOR: an Ask that cites facts is checked against those facts, so it can carry numbers and names

- **Where:** `apps/api/src/outreach/outreach-rules.ts:340-345`. `outreachWriteSchema` (`outreach.service.ts:56`) accepts `factIds` on an `ask`.
- **Trigger:** `{ kind: "ask", text: "Would you refer me for {role_phrase}, given my 5 years building React dashboards at Brightwave Ltd?", factIds: ["f1"] }`.
- **Evidence:** the probe returned `removed: null, needsJudge: true`. The same Ask with `factIds: []` returned `removed: "claim"`.
- **What it breaks:**
  - Architecture D5 says Asks are claim-checked "with no facts".
  - PRD AC 2.5 says an ask that makes a claim "is treated as a Statement and fails".
  - CURRENT.md's gate invariant "the Ask cannot carry a number or a name" is not true as built.
  - The claims are fact-backed, so the truth rule mostly holds. What breaks is the rule that an Ask states nothing about the Candidate. The judge's "line with no facts" rule also no longer applies, because the line now has facts.
- **Fix:** check an Ask with `factIds: []`. Either force it in `splitParts` or `checkParts`, or drop an Ask that cites facts. Add a test.

### CR-3: MAJOR: a pause hides a stored blocked cause and its quote (Gherkin violation)

- **Where:** `apps/web/src/features/outreach-messages/ui/outreach-panel.tsx:365-366`. `{!writing && pause === null && notice !== null && <OutreachNotice …/>}` hides every cause notice while a pause is on.
- **What it breaks:** `outreach-pause-and-cost.feature:123-131` ("A Write refused by a pause keeps the blocked cause and its quote … the block still shows the cause line C-OM-26, the label C-OM-53 and the sentence") and the CURRENT.md decision ("the earlier notice and quote stay until a Run actually begins").
- **Evidence:** neither `outreach-section.test.tsx` nor `outreach-section.qa.test.tsx` has a case with a pause and a blocked item together, so nothing catches it.
- **Owner:** frontend-engineer. Show the pause note above the stored cause notice, not instead of it. Add the missing test.

### CR-4: MAJOR: the architecture's structural guards have no tests

These tests are required by architecture r1, and none exists:

- D8 source test: the generation, prompt and pipeline modules import neither the name column nor the name accessors.
- D11 item 1 and D13 test 8: a source scan that `finishWithoutText` and `finishBlocked` name no text column, that `first_failed_sentence` is set non-null only in `finishBlocked`, and that no other module names the table.
- D2: the new `outreach-message-schema.int-spec.ts`. It should show the `failed_sentence_blocked` and `failed_sentence_form` checks reject a sentence with a null or other cause, a sentence while running, 401 code points, leading or trailing space, and a control character. It should also cover the `column_privileges` check.

`grep` over `src/outreach/*.spec.ts` and `test/outreach*.ts` finds no source scan and no constraint-rejection test. Today the invariants hold; I read them in the code. Nothing stops a later edit from breaking them quietly. Owner: backend-engineer, or QA.

### CR-5: MINOR: `simplify-eve-migration` is reported as "inherited", but this branch adds its own cause

- **Where:** `apps/api/test/simplify-eve-migration.int-spec.ts:76-91`, and CURRENT.md lines 142-144 and 158-159.
- The table-checksum diff now lists both `lead` and `outreach_message` as unexpected. Fixing `lead` alone will not turn the test green.
- The registry, RLS-catalogue and classification failures name only `lead` and `/v1/leads`, so those are truly inherited.
- Owner: backend-engineer. Either update the expectation or record it in the `lead` fix.

### CR-6: MINOR: PUT checks the body before the path

- **Where:** `apps/api/src/outreach/outreach.controller.ts:50-53`. `parseRequest(body)` runs before `uuid(id)` and `outreachKind(kind)`.
- A malformed id or unknown kind sent with a malformed body gets `400` where the contract's order of checks (§2, step 3 before step 4) requires `404`. Nothing leaks.

### CR-7: MINOR: GET checks the Application without the `FOR SHARE` lock the contract names

- **Where:** `apps/api/src/outreach/outreach.service.ts:119-128`.
- `documents.findApplication`, `repository.read` and `approvedProfileVersion` are three separate transactions, with no `FOR SHARE`. A GET that overlaps a committing deletion can return three Not-written items instead of `404`.
- This is harmless (the next poll returns 404), but contract §2 step 6 says "read under FOR SHARE".

### CR-8: MINOR: log typing and log content claim more than they deliver

- **Where:** `outreach.service.ts:301-304`.
  - `LogValue` includes `` `failed:${string}` ``, so `"failed:" + anyText` type-checks.
  - `event` is a free `string`.
  - D7's "a free string does not type-check" is overstated. All current callers are safe.
- **Where:** `:233`. `outreach.meaning_check_failed` logs `cause: "unexpected"` when the judge call was paused.
- **Where:** `:253`. `quote: "stored"` is logged whenever `finishBlocked` updated the row, even when the writer withheld the sentence for a Reader-name match. D7 asks for `withheld_name`.

### CR-9: MINOR: expiry can turn a race into a failed batch

- **Where:** `apps/api/src/records/retention-runner.ts:146-163` and `details-deletion.ts:81-82`.
- The `not exists` subquery uses the statement snapshot. Suppose a claim commits after that snapshot but before the `FOR UPDATE ... SKIP LOCKED` reaches the row (the claim holds only `FOR SHARE` briefly). The row is selected, and then `deleteDetailsLocked`'s repeated check throws.
- The batch rolls back: it is safe, but it is counted as `failed` instead of `skippedInFlight`, and the run outcome becomes `failed`. The window is narrow.

### CR-10: MINOR: wrong or overclaiming comments, and loose ends

- `outreach.controller.ts:25-27`: "No Outreach route answers 409: 500 while the details are being deleted waits…" is garbled. It reads as if 500 were a status.
- `failed-sentence.ts:21-23`: "no em dash is introduced by the cut". The cut can leave a trailing em dash before " …". It cannot be reached today, because the 400-unit schema comes first.
- `outreach-rules.ts:134`: `fillTokens` inserts `target.roleTitle` untrimmed, while `usableTarget` and `checkForm` trim it. A title with surrounding spaces produces double spaces in the body. Control characters in a title are not refused, unlike the subject.
- Architecture D6 says `composeOutreachText` asserts the total at write time. It does not. The arithmetic holds anyway: 46 ≤ 50.
- `0040-outreach-messages.ts:80`: `run_pair` allows an `idle` row with `run_id` set and `run_started_at` null. Every writer nulls both, so this only weakens the backstop.
- `outreach.service.ts:141-147`: if `finishWithoutText` throws inside the `.catch`, the task promise rejects with no handler. This is the same pattern as `documents.service.ts:214-219`, so it is not a regression.

## Verdict and scope

**Verdict: BLOCKER.** CR-1 is a substantiated truth-rule gap. In the skill's terms, `CHANGES_REQUIRED`.

| Item | Value |
|---|---|
| Repository | job-assistant |
| Candidate | branch `epic-0014/backend`, head `1ec59c92d62e317c6124b11ab202322b7a03a3b8` |
| Worktree | frozen at `job-assistant-worktrees/epic-0014-backend/epic-0014-code-review`. The given `git -C` command placed it under `epic-0014-backend/`, not beside it |
| Comparison | `origin/main` = `156d4901…`. Merge-base = `1f87b24c8fa129c07c247116aa16940c8754b4af`. The diff is merge-base..head: 92 files, +17,351 / −73 |
| Timestamp | 2026-11-11 |
| Git use | read-only `rev-parse`, `merge-base` and `diff` only, which I needed to read "the diff against origin/main". Nothing else |
| Final drift check | the worktree is pinned at the same SHA. I made no edits apart from this report |

**Reviewed:**
- All `apps/api/src/outreach/*`.
- Migration 0040, `schema.ts`, `claim-check.ts`, `document-claims.ts`, `document-generation.ts`, `documents.service.ts` and module.
- `details-deletion.ts`, `records.service.ts`, `retention-runner.ts`, `api-exception.ts`.
- `packages/contracts/src/outreach.ts` and `errors.ts`.
- On the web: the outreach repository, query, actions, section, state and panel.
- On the test side: the registry and catalogue test edits, and the outreach test inventory.

**Only skimmed:**
- `outreach-section.tsx` and `outreach-notice.tsx`, beyond the lines quoted above.
- `outreach-copy.ts` string-by-string against the copy deck.
- The MSW fake `shared/testing/outreach-api.ts`.
- E2E support.
- The 1,279-line integration file and the two web test files: I read their structure and sampled cases, not every line.

## Standards and spec coverage

- **Sources:** `prd.r1.md`, `architecture.r1.md`, `api-contract.md` v1.31.0, `design-spec.r1.md` (by reference), `copy-deck.md` (C-OM-37 checked), `CURRENT.md` (decisions, deviations, waivers), and the 10 Gherkin files (pause-and-cost and blocked-quote read in part).
- **Documents unchanged (AC 13.1): holds.**
  - `checkLine` gains `extraOpeners`, which defaults to null and is spread only when set.
  - `judgedKind` is unchanged for every documents kind.
  - `factsOf` moved verbatim. `POSTING_TEXT_LIMIT` is only exported.
  - The documents unit and integration suites pass unedited.
- **Ask claim-checked:** yes for `factIds: []`. Numbers, dates, capitalised words and skills fail; the probe confirms it. No when the Ask cites facts (CR-2).
- **Budget arithmetic: exact.**
  - `outreachLength` counts code points, which equals Postgres `char_length`.
  - Only the trailing non-first Statements are dropped, never the Ask. There is one fallback retry, then `over_budget`.
  - The DB body check uses the same figures. Greeting 46 ≤ 50.
- **Run states: total.**
  - `idle` and `running`, plus the read-time stale mapping, with one consistent ≤ 10-minute boundary across the claim, the GET and the busy check.
  - Every exit of `run()` reaches a writer guarded by `run_id`, or returns where the row cannot exist.
  - Thrown errors map to `unexpected`. A pause stores null.
- **Contract:**
  - Routes, the 202 and 200 responses, strict schemas, and `firstFailedSentence` (required, nullable, non-null only with `blocked` and `idle`, in both the mapper and the DB check) hold.
  - Error code and message are byte-for-byte. CSRF comes from the global guard. The 404 rule holds, with the CR-6 and CR-7 exceptions.
- **Data:**
  - Forced RLS, 0022-form policy, unique key and checks as specified.
  - Deletion goes only through `deleteDetailsLocked`. The busy check is in the manual route, expiry and `deleteDetailsLocked`.
  - Lock order is Application, then outreach row, on every path. Boot recovery touches outreach rows only. I found no deadlock cycle.
  - The 10-minute takeover is correct. The late finisher writes nothing.
- **Security claims checked:**
  - The Reader name is never in the Run's inputs or any prompt, and never logged. Only the two writers read it, under the row lock.
  - The stored sentence is at most 400 code points, trimmed, with no control characters (schema, `capFailedSentence` and DB check).
  - The table is named only in the repository, `details-deletion.ts` and `retention-runner.ts`. The string `"outreach_message"` also appears in `outreach.service.ts`, but only as the ledger purpose.
  - Copy and mailto make no request: `navigator.clipboard` and an anchor `href` only.

## Verification (local, at head 1ec59c92, macOS, Docker testcontainers)

| Command | Result |
|---|---|
| `packages/contracts: pnpm test` | 1095 passed, exit 0 |
| `apps/api: pnpm typecheck` | exit 0 |
| `apps/api: pnpm lint` | **exit 1**: 20 `no-explicit-any` errors, all in `scripts/live-check/live-generation.live.ts`, which this branch does not touch |
| `apps/api: pnpm test:unit` | 156 files; 8542 passed, 9 expected fail, 1 skipped; exit 0 |
| `apps/api: vitest --project unit src/outreach src/records src/documents` | 3036 passed, 9 expected fail |
| `apps/api: vitest --project integration` with outreach, boot-recovery, RLS, cross-candidate (+registry), database, documents (+isolation, QA 0009/0010), records (+isolation), retention (+isolation, worker), simplify-eve | 16 files; 481 passed, **7 failed**: RLS catalogue 4 and registry 2 (`lead` only, inherited), simplify-eve 1 (`lead` and `outreach_message`, CR-5) |
| The two outreach integration files alone | 86 passed |
| `apps/web: pnpm typecheck`, `pnpm lint` | exit 0, exit 0 |
| `apps/web: pnpm test` | 173 files; 3439 passed, **1 failed**: `stack-feeds-per-candidate.test.tsx` SFRG:76, the known flaky file, not outreach |
| Scratch probe of `checkParts` (outside the source tree) | the evidence for CR-1 and CR-2 |

**Not run:**
- The full integration project (about 5,150 tests). I ran the 16 affected files instead.
- The Playwright journey `apps/e2e/tests/outreach.epic14.spec.ts`.
- Live model calls.
- I found no CI evidence for this SHA.

## Risks and handoff

- CR-1 goes to backend-engineer, with an owner decision on how to keep AC 2.6's literal names without giving up the employer check. CR-2 and CR-4 also go to backend-engineer. CR-3 goes to frontend-engineer.
- After the repairs, rerun:
  - the outreach unit, integration and web suites;
  - the documents suites (if CR-1 touches the shared seam);
  - Security on the changed check;
  - a fresh review.
- CR-1 and CR-2 affect the claim-check path that Security's review called holding, so its "Ask cannot carry a number or a name" evidence is affected.
- This review grants no merge or deploy approval.

## TL;DR

- **Verdict: BLOCKER** (`CHANGES_REQUIRED`) on `epic-0014/backend` at `1ec59c92`, against merge-base `1f87b24c` with `origin/main` (`156d4901`).
- **1 BLOCKER[backend-engineer], CR-1:** an exact target company name is replaced with "the company" before the claim check and the judge. A probe showed "I worked at Northwind Labs for 5 years." goes to the judge instead of being dropped, so an invented employer can be stored.
- **3 MAJOR:**
  - CR-2 (backend): an Ask that cites facts can carry fact-backed numbers and names. This contradicts D5, AC 2.5 and the CURRENT.md invariant.
  - CR-3 (frontend): a pause hides a stored blocked cause and quote, which violates `outreach-pause-and-cost.feature:123`. No test covers it.
  - CR-4 (backend or QA): no source-scan or DB-constraint tests for the D2, D8, D11 and D13 invariants.
- **6 MINOR:**
  - CR-5: simplify-eve's failure also includes `outreach_message`, so it isn't purely inherited.
  - CR-6: PUT checks the body before the path.
  - CR-7: GET checks the Application without `FOR SHARE`.
  - CR-8: log typing and log values claim more than they deliver.
  - CR-9: an expiry race can count a batch as failed.
  - CR-10: comments and loose ends.
- **Holding:** Documents unchanged, budget arithmetic exact, run states total, contract schemas and `firstFailedSentence` rules, RLS, the deletion paths and lock order, the 10-minute takeover, the Reader name kept out of prompts and logs, and no request on copy or mailto.
- **Tests:**
  - contracts: 1095 passed.
  - api unit: 8542 passed, 9 expected fail, 1 skipped.
  - api integration (16 affected files): 481 passed, 7 failed; 6 are inherited `lead` failures and 1 also involves `outreach_message`. The outreach files alone: 86 passed.
  - web: 3439 passed, 1 failed (the known flaky stack-feeds test).
  - typechecks pass, web lint passes. api lint fails on a script this branch doesn't touch.
- **Not reviewed:** the full integration project, the Playwright journey, live model behaviour, CI for this SHA, the copy strings line by line, the MSW fake, and every line of the large test files.
