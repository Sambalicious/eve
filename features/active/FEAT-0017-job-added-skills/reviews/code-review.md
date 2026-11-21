# FEAT-0017 independent code review [8]

**Verdict: REQUEST CHANGES** (skill gate: `CHANGES_REQUIRED`), scoped to flag-on. One blocker, a one-line fix:
`BLOCKER[backend]: CR-1`. Everything else is advisory. With the flag off (default), nothing in this review blocks.

| Item | Value |
|---|---|
| Repository | job-assistant (worktree `t3-f8c21853-…`) |
| Candidate | `feat-0017/job-added-skills` @ `1c7c2ece` (clean tree) |
| Base | `main` `2873d07b` = merge-base of `main` and the candidate |
| Scope | `git diff 2873d07b...1c7c2ece -- apps packages docs .env.example` (123 files, +12 666 / −179) |
| Reviewer | fresh, Opus tier; not an author of the candidate |
| Date | 2026-11-21 |

Counts: important 1 (blocking for flag-on), nit 3, pre_existing 0.

## Findings

### CR-1 (important, BLOCKER for flag-on; reopens SEC-R01): U+FFF9–U+FFFB pass the API rules but fail the 0042 CHECK, so the write is a 500

`BLOCKER[backend]: CR-1; add U+FFF9–U+FFFB to the API's forbidden class so the add/edit rule and the SEC-R01 gap filter
match the 0042 CHECK; evidence logs/code-review-cr1.log.`

- `apps/api/src/added-facts/added-facts-rules.ts:18` (`FORBIDDEN`) vs `apps/api/src/db/migrations/0042-added-facts.ts:44`
  (`FORBIDDEN_CODE_POINTS`, used by `application_added_fact_text_check` at :88-91); also `gap-terms.ts:27`.
- The database class includes `￹-￻` (interlinear annotation characters). The JS rule uses explicit ranges plus
  `\p{Default_Ignorable_Code_Point}`, and Unicode explicitly **excludes** U+FFF9..FFFB from Default_Ignorable. Checked:
  `node -e '/\p{Default_Ignorable_Code_Point}/u.test("￹")'` → `false` (also FFFA, FFFB). Every other DB code point
  is covered by the JS rule. No layer in between catches it: no wire-level character check in
  `packages/contracts/src/added-facts.ts`, and nothing in `apps/api/src/http` maps 23514 (evidence:
  `features/active/FEAT-0017-job-added-skills/logs/code-review-cr1.log`).
- Failure scenarios:
  1. `POST …/added-facts` (or `PATCH`) with a one-liner `"Ran CI￹ at Acme"`: `textProblem` returns null, the insert
     hits CHECK 23514, `duplicateOr` (service :333-336) only maps 23505, so the answer is 500 `internal_error` instead of
     422 `invalid_characters`. Fail-closed (transaction rolls back, nothing written).
  2. A posting gap term holding U+FFF9: `gapTermAllowed` keeps it (it relies on `hasInvalidCharacters`), so it appears in
     `postingGaps.terms`; ticking it stores `text = term` and hits the same CHECK → 500. This is the class of failure the
     SEC-R01 filter was meant to close ("forbidden code points"), so the wave-3 fix has a residual hole.
- Fix: add `￹-￻` to `FORBIDDEN` (one source for both rules), plus one row in `added-facts-rules.spec.ts` for
  `invalid_characters` and one for `gapTermAllowed`. Optional: map 23514 on `application_added_fact_text_check` to 422
  like the 23505 backstop. Owner: backend. Recommended before the flag is turned on; not a verification blocker (no data
  written, no truth-guard effect).

### CR-2 (nit): the lift panel offers a confirm that can only answer 409, then shows the "couldn't save, try again" copy

- `apps/api/src/added-facts/view.ts:143-155` sets `confirmation.state = "required"` whenever the documents are ready, not
  stale, lifted and not (confirmed and queued). `confirm()` (`added-facts.service.ts:205-208`) refuses with 409
  `application_state_conflict` for several of those states: `submission_state = 'queued'` without a confirmation for the
  current counter, `blocked` with `same_company_review`, and any `sample_state` not null.
- Web: `added-facts-actions.ts:26-48` maps `application_state_conflict` (and `manual_application_only`,
  `feature_not_yet_available`) to `network`, which does not reload and renders C-AF "Eve couldn't save that… Try again"
  with a Try again button (`added-facts-lift-panel.tsx:120-132`) that repeats the same 409.
- Concrete path: Application queued while its posting was `ranked` (no confirmation needed), the posting is re-decided to
  `skipped`, the added facts now lift it → panel shows the active button → tap → 409 → generic retry loop. (The submit
  claim later drops it with `added_facts_unconfirmed`, after which confirm works, so it self-heals.)
- Fix (either): web maps `application_state_conflict` to the `conflict` kind (reload + C-AF conflict copy); or the view
  returns `not_required` when confirm's state preconditions cannot hold. Owner: frontend (first option needs no
  contract change).

### CR-4 (nit): `requeueAtsHeld` releases a lifted Application whose confirmation was voided

- `apps/api/src/documents/documents.repository.ts` `requeueAtsHeld` (diff hunk at ~:135-170) filters held rows only by
  `documentsStale`; it does not apply `confirmationRequired` as `queue()` does (`submission.repository.ts`
  `addedFactsQueueRefusal`).
- Scenario: lifted Application, confirmed, claim holds it `blocked/ats_below_minimum`; Candidate edits a fact (`bump`
  does not touch a `blocked` row, confirmation now voided), regenerates; the new resume reaches the minimum →
  `requeueAtsHeld` sets `queued` → the claim drops it with `added_facts_unconfirmed`. Nothing unconfirmed is sent (the
  submit-time gate holds), but the Candidate sees a queue then a drop instead of the lift panel's "required" state.
- Fix: skip rows where `confirmationRequired(...)` holds, as `queue()` does. Owner: backend.

### CR-3 (nit): two stale comments in migration 0042

- `0042-added-facts.ts:123`: "Written NOT VALID then validated, so the table scan holds no long lock". In one migration
  transaction that already holds ACCESS EXCLUSIVE on `application` from the `add column` statements, NOT VALID +
  VALIDATE gives no lock benefit. Harmless at this table size; the comment overstates it.
- `0042-added-facts.ts:12` and `:71` say `text_key` is written by the application code / the api; since SEC-R06 it is
  computed in SQL (`lower(btrim(...))`, `added-facts.repository.ts:103,151`). Owner: backend, doc-only.

No other findings in the reviewed scope.

## What was checked (no finding)

- **Locking / CAS.** `add`, `edit`, `remove`, `confirm` all take `application … FOR UPDATE` first, then frozen → busy →
  `expectedVersion`; `queue()` and the claim lock the same row, so a fact change and a queue/confirm/claim serialize.
  `bump()` increments the counter, rewrites the Match audit and drops a `queued` row with a `documents_stale` event in the
  same transaction (OD-7). Confirm replay at the same counter on a queued row is a 200 no-write. Generation records
  `application.added_facts_version` and re-checks it under `lockLive` in `recordDocuments` (CAS when flag on) and marks
  the run `interrupted`; the facts are read after the version, so any interleaving is caught by the CAS.
- **Confirmation voiding.** Validity is equality `confirmed_version = added_facts_version` everywhere
  (`confirmationRequired`, `addedFactsDropDetail`, view); A-6 keeps the columns for "voided". Details deletion nulls the
  confirmation pair and Match audit and deletes the fact rows regardless of the flag.
- **Stale rule.** One function `documentsStale` used by view, `queue`, `sample`, `sample/approve`, `requeueAtsHeld`, the
  submit-time drop and `confirm`; flag-off branch matches SEC-001 (stale only when a counter differs and `cited` is
  non-empty). Flag-off generation records version 0 and empty `cited`, so it un-sticks. Defaults (0 / `{available:[],
  cited:[]}`) make nothing stale on deploy.
- **Truth guard.** `added:s:`/`added:o:` ids are built only server-side from row UUIDs; the model sees aliases continuing
  the profile numbering; `resolveFactIds` falls back to profile aliases. Skill-only facts live in a titleless synthetic
  skills section; misplaced skill-only citations are stripped and the hard fail remains (`skill_only_in_bullet`);
  one-liners print only under their own role (`keepBulletsUnderTheirRole`). `citedAddedIds` strips the prefix, and
  `documentView`/`citedAddedFacts` compare against row ids consistently.
- **Duplicates (SEC-R06).** Key computed once in SQL for lookup, insert, update and the CHECK; 23505 on the named
  constraint maps to 422 `duplicate`.
- **Migration 0042.** Additive; forced RLS with the 0022 policy; kind-shape and skill-only `text = term` CHECKs; `down`
  clears the new causes through `withoutForcedRls` (0033 pattern), dev-only.
- **Flag parity.** Flag off: routes 404 before any read, `addedFacts`/`addedFactsUsed` keys absent, generation
  unchanged except recording version 0.
- **Web.** Version taken from the view; conflict/frozen/busy/gone/stale/not_lifted reload view + Application +
  submission; focus returns to the opener on Cancel/Escape and to the alert action after saving from it.
- **Repair-wave test quality.** Inspected every `fix(` commit since the base for removed assertions. Removed `expect`s
  were replaced by equal or stronger ones (`5519ac0e` adds a manual-only case to the not-lifted table; `fb2b24ec`
  renames the checkbox name to C-AF-6 per the design ruling; `1470069f` drops the JS `duplicateKey` unit test along with
  the function and adds int coverage). The only `it.fails` is the known SEC-R02 composite-FK pin. No `.skip`/`.only`.

## Verification

- Commands run: `git diff`/`git show` over the scope and each `fix(` commit; `node -e` regex comparison and greps for
  CR-1, output in `features/active/FEAT-0017-job-added-skills/logs/code-review-cr1.log` (exit 0).
- No suites re-run: QA gate, waves 1-3 and Security evidence under `logs/` cover the tip (backend int 30/30, QA int
  262/262 twice, e2e 40/40 twice, api unit 0 fail, web 3420 pass). CR-1 is settled by the regex definitions, not a test.
- CI for `1c7c2ece` not inspected (no access from this session); local evidence only.

## Risks and handoff

- CR-1 → backend (one-line fix + two spec rows); blocks flag-on, lead to re-open SEC-R01 in CURRENT.md. CR-2 →
  frontend. CR-4 → backend. CR-3 → backend, doc only.
- Known open Lows SEC-R02/R03/R04: no concrete bug found beyond the notes above (CR-2 is a view/confirm mismatch, not a
  duplicated-check bug).
- Unreviewed in depth: preview scenarios, e2e DB support file, `docs/ops/deploy.md` prose.

## TL;DR

REQUEST CHANGES (flag-on scope) on `feat-0017/job-added-skills` @ `1c7c2ece` vs `2873d07b`. Locking, CAS, voiding,
stale rule, truth guard and flag parity hold. One blocker: U+FFF9–FFFB slip past the API character rule and hit the 0042
CHECK as a 500, including through a gap-term tick, so SEC-R01 is not fully closed (one-line fix). Three nits. No merge
or deploy approval implied.

## Resolution (2026-11-21, lead)

CR-1 closed at `3c89b2d0` (U+FFF9–FFFB added; drift test pins the API class to 0042's), CR-3 closed at `38d46d8d`.
Closed by lead re-check and the combined recheck on `a0829570` (`logs/final-*.log`); no second review dispatched.
CR-2 and CR-4 remain notes.
