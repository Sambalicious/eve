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

---

## Re-review of the fixes (`63e98394..baebb43b`)

Reviewer: the same session that wrote the findings above. I left them unchanged. Candidate: `epic-0014/backend` at `baebb43bc375f8c2ac802e9d3469236ad8038e35`, worktree `job-assistant-worktrees/epic-0014-backend`, clean. Git use was read-only: `log`, `diff`, `show`, `rev-parse`, `merge-base`, `ls-tree`, `status`. I edited no product code or tests. Probes and mutations ran on copies under `$TMPDIR/opencode/cr14/rr/`, outside the tree.

### Status of each finding

**CR-1: resolved for Statements.** `checkForm` (`outreach-rules.ts:158-166`) now neutralises the names in an Ask only. A Statement's tokens are filled with the real names. I probed `splitParts` and `checkParts` against both the old code (63e98394) and the new code. The cited fact was F6, "Frontend Engineer for 5 years at Brightwave Ltd".

| Statement | Old | New |
|---|---|---|
| "I worked at Northwind Labs for 5 years." | judge, sees "the company" | `claim` |
| "I worked at {company_phrase} for 5 years." | judge | `claim` (the check reads the real name) |
| "I built the Northwind Labs dashboard…", "…Northwind Labs's frontend", "Northwind Labs hired me…", "I was {role_phrase} at Brightwave Ltd…", company "Square" | judge | `claim` |
| Fact F7 states "integration with Northwind Labs", sentence "I built a payments integration with Northwind Labs at Brightwave Ltd." | judge | kept by code (correct) |
| Fact F7, sentence "I worked at Northwind Labs on a payments integration." | judge, sees "the company" | judge, sees the real name and F7 |

- Residual, MINOR: a lower-case target name in a Statement ("I worked at northwind labs for 5 years.") reaches the judge, because the claim check only flags capitalised words. The judge does see the real name. Documents' `namesTarget` folds case, so outreach is weaker here. This case was the same before the fix.

**CR-2: resolved.** `splitParts` sets an Ask's `factIds` to `[]` before `realId` runs (`outreach-rules.ts:112`). `checkParts`, `judgeItems`, `applyVerdicts` and `finishPipeline` all read `part.factIds`, so both the check and the judge get no facts, and the stored `sentences[].factIds` is `[]`. `outreach.service.ts:215` is the only caller, and the raw model reply is not used after the split. Probe results:
- "…given my 5 years at Brightwave Ltd?" with F6 cited: `claim`.
- "Would you be open to a short chat?" with F1 cited: goes to the judge with `ids: []` and `facts: []`.

**CR-3: resolved.** `outreach-panel.tsx:371-372` now renders the pause note and then the stored notice. The new test checks that both show, the quote, and their order. `stopped` still requires `pause === null`, so no extra C-OM-29 appears. One edge case is benign: a `startFailure` notice set before a pause stays next to the pause note, which matches the decision that notices stay until a Run begins.

**CR-4: partly resolved.**
- The schema int-spec tests the constraints themselves, not only the insert path. Every rejection names its constraint. I checked it with a mutation: changing `is not distinct from` back to `=` in a copy of the tree fails "rejects a sentence with no cause at all" (1 failed, 26 passed).
- The `is not distinct from` change is correct for every combination. `run_status` is `not null`, and a sentence is accepted only with (`blocked`, `idle`). All of these are rejected: (null, idle), (other, idle), (blocked, running), (null, running). No writer relied on the old null hole: `finishWithoutText`, `claimRun`, `resetInterrupted` and `finishReady` all null the sentence.
- I ran mutations on a copy of the source scan. It **catches**:
  - a new module calling `selectFrom("outreach_message")`;
  - `finishReady` storing `stored` or `ready.body`, or dropping the column;
  - `finishWithoutText` writing `body`;
  - `finishBlocked` losing `last_failure: "blocked"`;
  - a raw `sql` value in another writer.
- It does **not catch**:
  - a second reader inside the two allowed deletion files (`selectFrom("outreach_message").selectAll()` added to `details-deletion.ts` passes);
  - a table name built from parts.
- The D8 Reader-name source test that CR-4 named is still missing: no scan checks that the generation, prompt or pipeline modules avoid `reader_name`. The behavioural test in `outreach.service.spec.ts` (around :194-197) partly covers it. MINOR.

**CR-6: partly resolved.** `outreach.controller.ts:51-57` now parses the path before the body schema. Fastify still rejects bad JSON, a wrong content type and an oversized body before the handler runs, so with a malformed id those return 400, 415 or 413 instead of 404. That is still step 4 ahead of step 3. No test covers the combined case. MINOR.

**CR-9: the misclassification is fixed, but the fix adds a new edge case (NEW-3).** No test covers this path.

**Not fixed, although the commit says "the remaining minors":**
- CR-5, CR-7 and CR-8: the diff does not touch them.
- CR-10: only two comments were fixed. `fillTokens` (`outreach-rules.ts:134`) still uses the role title untrimmed.

### New findings

- **NEW-1: MAJOR[backend-engineer], the Ask exemption now lets a claim about the target role pass code by phrasing it as a question.**
  - **Where:** `outreach-rules.ts:162`. The role pattern changed from `(the )?<title> role` to `(the|a|an )?<title>( role)?`, case-insensitive.
  - **Evidence:** the same probe, old code against new.
    - "Would you refer me, since I was a Senior Frontend Engineer at Northwind Labs?": old `claim`, new goes to the judge as "since I was the role at the company?" with no facts.
    - "Would you refer me, given I have been a senior frontend engineer for years?": old `claim`, new goes to the judge.
    - "I was the Senior Frontend Engineer at Northwind Labs, so would you refer me?": old `claim`, new goes to the judge.
  - **Impact:** the stored text would claim the target title at the target employer. The only guard left is the judge's no-facts rule (`outreach.service.ts:365`), reading the line with the names blanked. This is the CR-1 pattern, moved into Asks. It contradicts AC 2.5 ("an ask that makes a claim … fails") and CURRENT.md deviation 1 ("titles in an Ask fail"), which code used to enforce.
  - **Docs:** CURRENT.md:101-102 still says only "the {title} role" is neutral, so the change is not recorded.
  - **Fix:** neutralise only the forms AC 2.6 needs ("the <title> role", "as a <title>" after "join"), and add tests showing that "I was a <title>" and "I have been a <title>" in an Ask fail in code.
- **NEW-2: MAJOR[gherkin + owner], the CR-1 fix contradicts an approved Gherkin scenario, and CURRENT.md does not route it.**
  - `outreach-truth-rule.feature:203-208` ("The role title and company exactly as shown may appear in a statement … Then the Run ends ready") now ends with that sentence removed. `outreach-rules.spec.ts:238` was changed to expect `claim`.
  - PRD AC 2.6 says the names "may appear in the text and are not claims". "Ask only" narrows that.
  - CURRENT.md:195-198 calls this "confirmed by the product spec … narrowed by the code review". CR-1 asked for an owner decision; it did not make one. Deviations 3 and 4 list their Gherkin corrections, but deviation 2 does not.
  - The behaviour is the right direction. It needs a recorded owner decision and a Gherkin revision through the loop, or the QA gate will report a failure.
- **NEW-3: MINOR[backend-engineer], CR-9 skips the whole batch, not just the row with the Run.**
  - **Where:** `retention-runner.ts:185-187` runs `skippedInFlightIds.push(...selected)`.
  - **Impact:** up to 99 other due rows in that rolled-back batch are left out for the rest of the run. `countSkipped` then counts them as `skippedLocked`, which is wrong, and the run reports `completed`. Expiry of those details is delayed by a day and reported under the wrong reason.
  - **Fix:** `continue` without excluding anything, or exclude only the ids that `outreachRunningIds` returns. The next batch's new snapshot already skips the row that has the Run. Add a test.
- **NEW-4: MINOR, the "only finishBlocked stores a value" scan is set-based.** `outreach-source-guard.spec.ts:80-82` collects value names across the whole file. `first_failed_sentence: stored` added to `claimRun`, `resetInterrupted` or `saveReaderName` would pass. Only `finishReady` and `finishWithoutText` get their own check.

### Documents and tests

- **Documents:** no documents source file changed. The new rules spec asserts `validateDocument` still returns `names_target`, and the documents unit and integration suites pass unedited.
- **Test changes:**
  - Two expectations in `outreach-rules.spec.ts` changed, and both match the CR-1 decision: the Statement case is now `claim`, and the "no proper name reaches the judge" check is now Ask-only. The first is the Gherkin conflict in NEW-2.
  - No other test was weakened. The web change only adds a test.

### Verification at `baebb43b` (macOS, Docker testcontainers)

| Command | Result |
|---|---|
| `apps/api: pnpm typecheck` | exit 0 |
| `apps/api: pnpm test:unit` | 157 files; 8562 passed, 9 expected fail, 1 skipped; exit 0 (+20 tests, +1 file) |
| `apps/api: pnpm lint` | exit 1: the same 20 errors, all in `scripts/live-check/live-generation.live.ts` |
| `apps/api: vitest --project integration`, outreach + boot-recovery + schema | 3 files, 113 passed (86 before + 27 new) |
| `apps/api: vitest --project integration`, 18 affected files (outreach ×3, RLS, cross-candidate ×2, database ×3, documents ×2, records ×2, retention ×4, simplify-eve) | 474 passed, 7 failed: the same inherited `lead` failures plus simplify-eve (CR-5) |
| `apps/web: pnpm typecheck`, `pnpm lint` | exit 0, exit 0 |
| `apps/web: vitest run --maxWorkers=4` | 173 files, 3441 passed, exit 0 |
| `apps/web: pnpm test`, first run, default workers | under machine load, 8 files failed to start a worker and 3 timing tests failed (sign-in, stack-feeds, alert-feeds). None is outreach. The rerun above is clean |
| Probes: rules (old vs new), 6 source-scan mutations, 1 migration mutation | the evidence above |

Not run: the full integration project, Playwright, live model calls.

### Re-review verdict

**CHANGES_REQUIRED, no BLOCKER.** CR-1, CR-2 and CR-3 are resolved. CR-4 and CR-6 are partly resolved. NEW-1 and NEW-2 are MAJOR and must be fixed before the gate. NEW-3, NEW-4 and the CR-4 and CR-6 remainders are MINOR. After the fixes, rerun Security on the Ask path: its "an Ask cannot carry a title" evidence is affected by NEW-1.
