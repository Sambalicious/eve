# FEAT-0017 eve port — independent code review

- Reviewer: independent review sub-agent (claude-opus-5-5), read-only
- Date: 2026-11-21
- Source: eve-factory `2873d07b..2f4ea015` (verified build)
- Port: `eve/main` f8bc5b27 → `port/feat-0017-to-eve` c0ee34bf (worktree `t3-43881f01…`, clean)
- Scope: whether the port kept the source behaviour on eve's refactored structure. Five areas the brief named.

## Verdict: PASS

No blocker or should-fix findings. Two nits, both about future drift. Neither is a defect today.

## Method

- For every file the source changed under `apps/api` and `packages`, I compared the source changeset
  (`git diff 2873d07b 2f4ea015`) with the port changeset (`git diff eve/main port/feat-0017-to-eve`), counting
  only added and removed lines. 82 of the 87 files are byte-identical changesets. Only five differ:
  `added-facts.controller.ts`, `document-claims.ts`, `documents.service.ts`, `create-http-app.ts` (a trailing
  comma only) and `submission.repository.ts`. Five files are changed only in the port: `claim-line.ts`,
  `claim-types.ts`, `generation-run.ts`, `submission-queue.repository.ts` and `access-log.spec.ts` (a config
  stub). I read each of these by hand.
- To catch an eve-only caller, I grepped the whole tree (`apps/api/src`, specs excluded) on both `2f4ea015` and
  the port and compared the hit lists. The searches were for `validateDocument(`, `checkSentence(`,
  `hardFailCounts(`, `needsMeaningCheck(`, `claimContext(`, `factsOf(` and every writer of
  `submission_state: "queued"`.
  - The only differences are eve's restructuring: the `document-claims.ts` facade, `document-validation.ts`,
    `run.claims` in `documents.service.ts`, and the attempt-release writer moving from
    `submission.repository.ts:833` to `submission-attempts.repository.ts:293`.
  - There is no port-only validation or queue writer.
  - Outreach (`outreach-rules.ts`) calls the same facade on both sides and never sees added ids.
- I listed the source-touched files that eve itself changed between `2873d07b` and `eve/main`, so that an
  identical changeset sitting on a different base would not go unchecked: env, worker.module, notification,
  career-profile.service, contracts/documents. I checked the flag plumbing in each.
- Evidence, run on the port worktree without writing any tracked file:
  - `tsc --noEmit` (apps/api) exited 0.
  - The FEAT-0017 and truth-guard unit specs (`qa-added-facts.feat-0017`, `added-fact-claims`, `added-fact-ids`,
    `src/added-facts/*`, `document-claims`, `qa-epic-0012-truth-guard`): 9 files, 458 tests, all passed.
  - Contracts unit specs (`added-facts`, `blocked-claim`, `override`, `simplify-eve`): 4 files, 139 tests, all
    passed.
  - Integration specs via `pnpm test:file --filter @eve/api --project integration`, on throwaway
    testcontainers Postgres, each exiting 0:
    - `added-facts.feat-0017.int-spec.ts`: 263 tests
    - `added-facts-backend.int-spec.ts`: 42 tests
    - `qa-added-facts-migration.feat-0017.int-spec.ts`: 32 tests
    - `converted-feature-guard.int-spec.ts`: 15 tests

    These boot the Nest app, so they exercise the new `@Inject(APP_CONFIG)` on `DocumentsRepository` and
    `SubmissionRepository`, as well as the controller's pipes and its order of checks.
  - Logs are in `/tmp/feat0017-port-review/`.

## 1. Truth guard: clean

- `claim-types.ts:20-22` adds `skill_only_in_bullet | added_fact_hedge` to `HardFailCode`, the same as the
  source's union. `blocked-claim.ts` maps both causes; its changeset is identical.
- `claim-line.ts:31-32`: `addedFactFailure(line, kind, facts)` sits after `contact_detail` and `unknown_fact` and
  before `names_target`, which is the source's exact order (source `document-claims.ts:565-568`). `kind` is the
  function's own parameter. Eve's `LineKind` (`claim-types.ts:72`) is the same seven-member set as
  `AddedFactLineKind`.
- `document-claims.ts` is now eve's facade and the port leaves it unchanged. The only remaining difference from
  the source is the source's move of the matcher helpers out of it, which is not needed on eve (see N-1).
- Eve's other validation paths all go through the one `checkLine`, so none can skip the added-fact rule:
  - `document-validation.ts`: `validateDocument`, `needsMeaningCheck`, `refusedSentence`,
    `letterBlocksOnlyOnUnjudged`, `hardFailCounts` and `checkSentence`.
  - `claim-repair.ts`: `supportedSentences`, `fallBackToFactWording`, `dropUnsupportedSentences` and
    `settleCappedLetter`.
- No judge answer can release the two new hard fails:
  - `needsMeaningCheck` returns false, because the "accepted" re-check fails on the same hard fail.
  - `dropUnsupportedSentences` (`claim-repair.ts:146`) keeps the `hardFail === undefined` gate.
  - `letterBlocksOnlyOnUnjudged` counts a hard-fail line as judged-blocking.
  - A fallback to the fact's wording that keeps a skill-only id as its first id still fails, so the bullet is
    kept and `validateDocument` blocks it. This is the source's behaviour.
- The backstop invariant holds on eve. `validate()` (`documents.service.ts:507-525`) runs `validateDocument` on
  exactly the `repaired.documents` that `render()` then stores, and nothing changes them in between. Whatever a
  repair path does, a line that still breaks the placement or hedge rule blocks the document.
- The `added:s:` and `added:o:` ids reach `ClaimContext.facts` and `wording` through `claimSectionsOf`
  (`generation-run.ts:63-77`, called at `documents.service.ts:327-351`), so no added id is ever `unknown_fact`.

## 2. Generation: clean

- `prepare` (`documents.service.ts:292-358`) and the source (`documents.service.ts:355-444`) match on:
  - the effective added facts, read only with the flag on;
  - `addedFactsVersion` (`application.added_facts_version` with the flag on, `0` with it off);
  - `addedText`, and `aliasAddedFacts` numbered from the profile's fact count plus 1;
  - the ATS targets, now `atsTargetsOf(keywords, aliased, aliasedAdded.facts)`, which is the same logic moved;
  - the claim sections: one-liners join their role's section, skill-only facts join a titleless `added-skills`
    section, and an orphaned role is dropped;
  - `sectionOfFact`, `wording` and the claim `facts`, all built from the claim sections.
  The posting guard's gap list is still built from the profile text only, as in the source.
- `draft` (`:362-399`):
  - The system prompt gets `addedFacts: aliasedAdded.facts.length > 0`.
  - The prompt carries the added facts.
  - Alias resolution tries the added aliases first and falls back to the profile's.
  - The pipeline order is `withRoleHeadings(claimSections)`, then `keepBulletsUnderTheirRole`, then
    `stripMisplacedSkillOnly`. Hard-fail counting runs on the stripped draft, which is the source's order.
- ATS scoring (`:431-433`) uses the profile text plus the added text.
- `persist` (`:567-594`):
  - `recordDocuments` receives `{ version: run.addedFactsVersion, available, citedByKind, cas: flags.addedFacts }`.
  - `citedByKind` is read from `stored[].content`, which is the content that was rendered and stored. It is
    therefore the same as the source's `finalResume` and `settledLetter.letter`.
  - `outcome.stale` marks the Application `interrupted`, and `requeueAtsHeld` runs only when `recorded`.
- `documents.repository.ts` has a byte-identical changeset. The version recorded on each `tailored_document` is
  `added.version`, the same value `documentsStale` later compares with `application.added_facts_version`.
- Flag off (SEC-001): the record is version `0` with an empty `cited`. `documentsStale` with `flagOn: false`
  therefore returns false after a flag-off regeneration. Stale documents that cite added facts stay stale
  until the Candidate regenerates. `added-facts-gate.ts`, `document-records.ts`, `view.ts`,
  `added-facts.service.ts`, `added-facts.repository.ts` and `added-facts-path-gate.ts` are all byte-identical
  to the source.
- The flag is read once in `DocumentsService` and once in `DocumentsRepository` from `APP_CONFIG`. The worker
  passes it through: `worker.config.ts:95` sets `addedFactsEnabled`, and `worker.module.ts:36` passes it to
  `workerAppConfig`.

## 3. Submission: clean

- In eve, `SubmissionRepository` reads `addedFactsEnabled` once (`submission.repository.ts:63-69`) and passes it
  to the only `SubmissionQueueRepository` constructor (a grep across the repo found no other `new`).
  `SubmissionAttemptsRepository` gets that same `queue` instance.
- `SubmissionQueueRepository.dropDetail` (`submission-queue.repository.ts:142-166`), `addedFactsDocumentsStale`
  (`:169-175`) and `addedFactsQueueRefusal` (`:182-196`) match the source's `submission.repository.ts:532-586`
  line for line. That includes `addedFactsDropDetail`'s order (stale first, then ranked, flag, lift and
  confirmation) and the match read only when the flag is on and the posting is not ranked.
- Every entry point the source covered is still covered:

  | Entry point | Source | Port |
  |---|---|---|
  | submit-time drop (`dropOf` → `dropDetail`) | `submission.repository.ts:606,730` | `submission-queue.repository.ts:216`, `submission-attempts.repository.ts:216` |
  | `dropUnlessSubmittable` before an automatic attempt | `:313` | `submission-attempts.repository.ts:105` |
  | `dropDetailUnlocked` (view) / `dropQueuedUnlessRanked` | `submission.service.ts:178,210` | `submission.service.ts:194,226` |
  | `sample`, `sample/approve` stale check | `submission-state.service.ts:163,190` | same lines (identical changeset) |
  | `queue` preconditions + `addedFactsQueueRefusal` | `submission-state.service.ts:229-238` | same (identical changeset) |
  | `requeueAtsHeld` stale hold | `documents.repository.ts:155` | same (identical changeset) |
  | confirm route (`queuePreconditions`, `documentsStale`, `manualOnly`) | `added-facts.service.ts:196-210` | identical file; `submissions.manualOnly` delegates to eve's `queue.manualOnly` |

## 4. Controller on eve's request pipes: clean

- `@ZodBody(addAddedFactsRequestSchema | editAddedFactRequestSchema | confirmAddedFactsRequestSchema)` goes
  through `parseRequest`, so a mismatch, including any wire cap (`ADDED_FACT_TEXT_WIRE_MAX`,
  `ADDED_FACT_TERM_WIRE_MAX`, `perRequest`), answers the same `400 bad_request` the service returned before.
- The 422 codes `added_facts_invalid` and `added_facts_limit` are still raised inside the unchanged service,
  after the parse.
- The service parses the body a second time. That is idempotent: the schemas have no transform, and the only
  `.default(false)` (`saveToProfile`) parses the same way again.
- `@ParsedQuery("expectedVersion", …)` keeps the strict digits regex, so an absent, empty, repeated, `1e1` or
  `-0` value still answers 400.
- Order of checks:
  - The `onRequest` path gate still answers session, CSRF, flag-off, malformed `id` or `factId`, and a
    non-owned Application before any body parser. That gate is byte-identical to the source.
  - Moving body parsing into a pipe, which now runs before the in-handler `uuid()` and `assertAvailable()`,
    cannot change a 404 into a 400.
  - Nest runs guards before pipes, so `@ConvertedFeature("submission")` on `confirm`
    (`added-facts.controller.ts:55`) still answers before body validation.

## 5. Migration 0042 and the schema: clean

- The migration directory is identical between `2873d07b` and `eve/main`: 0039 to 0041 are the same files, and
  no `application_candidate_id_idx` or `(id, candidate_id)` key exists yet. `0042-added-facts.ts` is
  byte-identical to the source.
- On eve's schema, the composite foreign key `application_added_fact (application_id, candidate_id) →
  application (id, candidate_id) on delete cascade` and its unique index are therefore valid. So is the
  `blocked_claim_cause_check` drop and re-add, with a down migration that restores 0039's list.
- 0042 is registered in `migrationsFor` (`index.ts`), `SCHEMA_MARKERS` and the index spec. The only differences
  in `schema.ts` from the source are eve's own comment edits.

## Findings

### N-1 (nit): the keyword matcher exists twice on eve

- Location: `apps/api/src/documents/keyword-match.ts:13-68` and
  `apps/api/src/documents/posting-hard-fails.ts:16-87`.
- On the source, the gap matcher (`matchedWords`, `gapWords`, `keywordInWords`, `singular`, `GAP_STOPWORDS`) was
  moved into `keyword-match.ts` and `document-claims.ts` imported it. That is architecture "Keyword matcher
  reuse": one rule behind OD-12, OD-19 and AC 2.3.
- On eve, the truth guard's gap check uses private copies in `posting-hard-fails.ts`, and only
  `application-match.ts` and `added-facts.service.ts` use `keyword-match.ts`.
- The two copies are identical today, so behaviour is unchanged.
- Failure scenario: a later change to one copy only, for example adding a stopword to `posting-hard-fails.ts`,
  makes the Application Match count a ticked term as named while the generation's `gap` hard fail does not
  count it, or the reverse. The lift and the document then disagree about the same term.
- Fix: have `posting-hard-fails.ts` import `gapWords`, `keywordInWords`, `matchedWords` and `singular` from
  `keyword-match.ts`.

### N-2 (nit): the queue repository's flag defaults to off

- Location: `apps/api/src/submission/submission-queue.repository.ts:40-44`.
- The constructor declares `addedFactsEnabled = false` as a default parameter. The only construction today
  (`submission.repository.ts:68`) passes the flag, so this is correct now.
- Failure scenario: a future second `new SubmissionQueueRepository(tenant)`, for example in a worker job or a
  test helper, would apply the flag-off rule silently while `ADDED_FACTS_ENABLED=1`. That path would skip
  `added_facts_unconfirmed` and the flag-on stale rule.
- Fix: make the parameter required.

## Not covered

- I did not run the full api integration suite, only the four FEAT-0017 int-specs listed under Method.
- I did not review the web, the e2e changes or anything outside the five named areas.
