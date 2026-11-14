# EPIC-0014 Outreach messages: threat model (RETROSPECTIVE)

**This threat model was written after the candidate review, not before it.** The design-time Security dispatch was cancelled, so no threat model existed when the candidate was reviewed. `security-review.md` records that gap in its section 0. This file was then written from the analysis already done in that review, at the owner's request. It is not a design input. Nothing in the build was shaped by it.

Why this matters for how you read it:

- The controls below are the ones I found in the code on `epic-0014/gate` at `f9bfe6c2`. They were not specified in advance and then checked. Each control is listed with the evidence for it, and the evidence is the review's evidence, not a second test.
- The same Security session wrote the candidate review and this file. The pipeline normally keeps the design-time author away from the candidate verdict. That separation did not exist here, so this file adds no independent assurance. A reader who wants independent assurance needs a second Security session to review the candidate against it.
- Severity and likelihood were not rated in `security-review.md`. I assigned them for this file, from the same evidence. They are judgement, and the owner may rate them differently.
- If a design-time model had existed, it might have asked for controls the build lacks. R1 to R7 are the gaps I found. A design-time pass might have found more.

Pass: retrospective threat model, from the candidate review. Candidate: branch `epic-0014/gate`, `f9bfe6c2` (frozen). No test was run for this file, and no file other than this one was changed. No git command was run.

Inputs: the same as `security-review.md`: `architecture.r1.md`, `api-contract.md`, `CURRENT.md`, `apps/api/src/outreach/*`, `packages/contracts/src/outreach.ts`, migration `0040-outreach-messages.ts`, `records/details-deletion.ts`, `records/retention-runner.ts`, the shared claim code (`documents/document-claims.ts`, `career-profile/claim-check.ts`), `ai/model-gateway.ts`, `auth/auth.guard.ts`, `http/api-exception.filter.ts`, `db/tenant-database.ts`, `apps/web/src/features/outreach-messages/**`, and the specs listed in each threat. The format follows `EPIC-0009-blocked-claim-detail/threat-model.md`.

Role selection: default roles. Cost mode `reporting_only`.

## Code facts I checked

| Fact | Where |
|---|---|
| `outreach_message` has forced RLS and one policy, `outreach_message_candidate`, `for all`, with the 0022 predicate (`candidate_id = bound_candidate()` and `= eve.candidate_id`) in both `using` and `with check`. `candidate_id` has a cascade FK and is part of the unique key. | `apps/api/src/db/migrations/0040-outreach-messages.ts:89-92` |
| Every repository statement runs in `TenantDatabase.run`, which needs a `CandidateScope`, binds the transaction, and re-verifies the scope after each statement. Every query also names `candidate_id`. | `db/tenant-database.ts`; `outreach/outreach.repository.ts` |
| The controller maps a malformed uuid and any unknown or snake-case kind slug to `not_found`. The repository returns the same outcome for a missing, foreign or details-deleted Application. The filter renders one fixed body. | `outreach/outreach.controller.ts:57-68`; `outreach.repository.ts:333-342`; `http/api-exception.filter.ts` |
| The Run reads no outreach column. `buildOutreachPrompt` has no parameter for a name or a sentence. The judge prompt holds sentences and facts only. | `outreach/outreach.service.ts:173-258, 369-394` |
| `first_failed_sentence` has one non-null writer, `finishBlocked`. `claimRun`, `finishReady`, `finishWithoutText` and `resetInterrupted` null it in the same statement that changes the cause. CHECK `outreach_message_failed_sentence_blocked` ties it to `last_failure = 'blocked'` and `idle`. `outreachItem` returns it only for `blocked` and not while running. | `outreach.repository.ts:93-240`; migration `:81-86`; `outreach.service.ts:315-330` |
| `mentionsReaderName` runs under the row lock in `finishBlocked` (against the stored name) and in `writeReaderName` (against the stored sentence). It folds case, accents and invisible characters, and matches whole words. | `outreach/failed-sentence.ts:61-82`; `outreach.repository.ts:217-305` |
| `claimRun` is one `insert … on conflict do update … where run_status <> 'running' or run_started_at <= stale`. Every finisher writes `where run_id = $mine`. Claim, read mapping and deletion busy check share `OUTREACH_STALE_RUN_MS` (10 minutes). | `outreach.repository.ts:132-154`; `records/details-deletion.ts:13, 42-58` |
| Both model calls go through `ModelGateway.generateObject`: approval, key, `ledger.reserve`, `ai_call`, one request, settle, with `haltOnGlobalPause: true`. The default ceiling is USD 50 and the hard maximum is USD 100. No route or code path rate-limits or caps concurrent outreach Runs. | `ai/model-gateway.ts:79-148`; `spend/spend-math.spec.ts`; `outreach.service.ts:198-231` |
| The web renders the quote only through `quotableFailedSentence`, as a React text node in a `<blockquote>` with `dir="auto"`, `white-space: pre-wrap`, `overflow-wrap: anywhere`, `unicode-bidi: isolate`. The feature holds no `dangerouslySetInnerHTML`, `innerHTML`, `window.open`, `fetch`, XHR or beacon. | `features/outreach-messages/ui/outreach-notice.tsx:27-33`; `model/outreach-state.ts:38-75` |
| `outreachMailtoHref` uses a fixed `mailto:?subject=…&body=…` scheme, `encodeURIComponent` on both parts, then `%0A` to `%0D%0A`, and returns null above 2,000 characters. The subject collapses CR, LF and every C0 and C1 control. | `packages/contracts/src/outreach.ts:190-277` |
| `checkSentence` wraps the private `checkLine`. `outreach_ask` only changes `judgedKind`. `extraOpeners` defaults to null. Each Ask runs through `checkSentence(…, "outreach_ask", …, OUTREACH_OPENING_WORDS)`. Only `finishReady` writes text, and its input has no field for dropped sentences. | `documents/document-claims.ts:205, 354-366, 525-530`; `career-profile/claim-check.ts:329-358`; `outreach/outreach-rules.ts:324-386` |
| All outreach logging goes through `OutreachService.log`, typed to numbers, booleans and closed unions. The run catch logs `error.name` only. The filter logs a Postgres error by SQLSTATE only. The Anthropic key is read only inside `ModelGateway`. | `outreach.service.ts:290-304, 142-146`; `http/api-exception.filter.ts:136-139` |
| Outside the outreach module, only `records/details-deletion.ts`, `records/retention-runner.ts`, `db/schema.ts`, the migration and test or e2e support name `outreach_message`. | repo-wide grep during the review |

## Threat model

| Actor | Attack vector | Potential impact | Likelihood |
|---|---|---|---|
| Malicious invited Candidate | Reads or starts a Run on another Candidate's Application by id, kind or session confusion | Another Candidate's outreach text, Reader name or blocked sentence, which restate career facts | Low (forced RLS, candidate-bound transaction, `candidate_id` in every query, identical 404) |
| Careless engineer or a later feature | Adds a reader of `outreach_message` in email, daily summary or analytics. Logs a name or sentence. Feeds the name into a prompt. | Third-party PII (the Reader's name) leaves the row. The name reaches Anthropic or a log. | Low to Medium (nothing today, and no scan test stops it) |
| Hostile job-posting author | Prompt injection makes the model write markup, a link, bidi controls, Zalgo or a `{token}` into a sentence that the guard then refuses and the page quotes | A deceptive or broken alert on the Candidate's own page. Stored XSS if any sink were not a text node. | Medium for the input, Low for the impact |
| Invited Candidate (accidental or abusive loop) | Presses Write across 3 Kinds on many Applications, repeatedly, or scripts `POST …/write` | Spend up to the installation-wide ceiling, and a cost pause that stops every Candidate | Low to Medium |
| Hostile model reply or hostile Application data | A sentence, company or role title with `&bcc=`, CRLF, `@`, a URL or a handle, aimed at the `mailto:` link or the Copy text | A prefilled mail with an unexpected header, recipient or hidden text | Low |
| Manipulated or sloppy model | A plausible but unsourced claim, or an Ask that carries a fact, reaches the Candidate's copyable text | The Candidate sends a false claim about themselves to a stranger | Medium for the attempt, Low to Medium for success after the guard |
| Careless engineer | Logs `error.message`, a pg `detail`, a sentence or the Reader name. Puts the Anthropic key in a log. | Sentence, name or key in log storage | Low |

## Threats, controls and verification

Severity combines impact and likelihood, as in EPIC-0009. Impact is stated first in each block. "Verified by" names the test or the reading I used in the candidate review. A test counts as evidence only if it ran on the candidate SHA. The counts are in section "Test evidence". Owners are the roles that would fix a gap.

| ID | Threat | Severity | Likelihood |
|---|---|---|---|
| TM-0014-01 | Cross-Candidate isolation and existence leaks | High impact, so rated **Medium** | Low |
| TM-0014-02 | The Reader name (third-party PII) leaves its row | **Medium** | Low |
| TM-0014-03 | The first failed sentence: storage, rendering, hostile content | **Low** | Medium |
| TM-0014-04 | Cost abuse through the paid Write | **Medium** | Low to Medium |
| TM-0014-05 | Clipboard and `mailto:`: network send, header injection | **Low** | Low |
| TM-0014-06 | Content integrity: an unsourced claim reaches the copyable text | **High** | Low to Medium |
| TM-0014-07 | Secrets and logging | **Medium** | Low |

### TM-0014-01. Isolation

| Field | Detail |
|---|---|
| Description | Candidate B reads, writes or triggers a Run on Candidate A's Application, or learns from a response difference that A's Application exists. |
| Severity and likelihood | High impact (career facts and a third party's name). Likelihood Low. Rated **Medium**. |
| Control | Forced RLS and the `outreach_message_candidate` policy. A candidate-bound transaction on every statement. `candidate_id` named in every query. `lockLiveApplication` reads `application` by `candidate_id` under `FOR SHARE`. One `not_found` outcome and one fixed body for a malformed id, an unknown kind, a missing, a foreign and a details-deleted Application. |
| Where it lands | `0040-outreach-messages.ts:89-92`; `outreach.repository.ts` (`lockLiveApplication`, `claimRun`, `writeReaderName`); `outreach.controller.ts:57-68`; `documents.repository.ts:273` (`findApplication`); `http/api-exception.filter.ts`. |
| Verified by | `apps/api/test/outreach.int-spec.ts`: "answers the same not-found for a missing id, a malformed id, another Candidate's Application and a details-deleted Application" (`toEqual(NOT_FOUND)`); "answers 404 on all three routes after the details are deleted by hand"; "RLS between two Candidates" (0 rows visible, an insert with A's id is refused); "answers the same not-found when another Candidate asks for the Application's texts or starts a Run for it" (Anthropic gets 0 requests). `apps/api/test/cross-candidate.cases.ts:168-171` registers the three routes and those cases pass. Policy text verified by reading the migration. |
| Residual risk | (a) The catalog test that asserts every `_candidate` policy's text aborts early on the inherited `lead` failure, so no run has asserted this table's policy text. Reading plus the behavioural test cover it. Owner: backend-engineer, separate change (**R7**). (b) `PUT reader-name` parses the body before it checks the path, so a bad body on a foreign id answers 400 instead of 404. Both answers depend only on the request, so nothing leaks (**R5**). (c) The Application's `company` and `role_title` come from outside this epic, and I did not review their isolation. |

### TM-0014-02. The Reader name

| Field | Detail |
|---|---|
| Description | The Reader's name is third-party PII the Candidate types. It must not reach Anthropic, a log, an email, the daily summary, analytics or another Candidate, and must be deleted with the Application's details. |
| Severity and likelihood | Medium impact (a third party's personal data, no credentials). Likelihood Low today, Medium for a future change. Rated **Medium**. |
| Control | The name lives only in `outreach_message.reader_name`. The Run reads no outreach column and the prompt builders take no name. `finishBlocked` and `writeReaderName` read it inside their own transaction, for one comparison, and never return it. The greeting is composed by `composeOutreachText` at response time. `validateReaderName` refuses controls, bidi and zero-width characters, NBSP, digits, symbols and link-shaped text, and the 422 body never echoes the value. Deleted by `deleteDetailsLocked` (manual, bulk, expiry) and by FK cascade. Only the owning Candidate gets it back. |
| Where it lands | `outreach.service.ts` (`run`, `buildOutreachPrompt`, `log`); `outreach.repository.ts:217-305`; `failed-sentence.ts:61-82`; `packages/contracts/src/outreach.ts:174-188`; `records/details-deletion.ts:94`. |
| Verified by | `outreach.service.spec.ts` ("keeps the Reader name and the Candidate's contact lines out of every call, and reads no outreach column"); `outreach.int-spec.ts` ("does not put the Reader name in the prompt", "logs no model text, Reader name or fact text…", "nulls a stored first failed sentence that holds the new name", "makes no model call and writes no metering row when a name is saved"); `outreach-gate.int-spec.ts` ("leaves a blocked Run's sentence and a saved Reader name in no other table, and in no request to Anthropic", expecting `["outreach_message"]` for both a sentence word and a name word); deletion, bulk deletion and expiry cases in `outreach.int-spec.ts` and `outreach-gate.int-spec.ts`. A repo-wide grep found no other reader of the table or column. |
| Residual risk | (a) Backups keep the name for up to 30 days after deletion, like every detail record (architecture A7). The privacy copy must not promise more. **Owner decision, then copywriter or frontend-engineer**: confirm the wording. I did not review the privacy copy. (b) The email, summary and analytics halves of AC 12.5 and AC 11.6 are waived in `CURRENT.md`, and no test stops a future reader being added (**R2**, backend-engineer). (c) The comparison is deliberately conservative, so a name that is also a common word withholds a quote. This is the safe direction. |

### TM-0014-03. The first failed sentence

| Field | Detail |
|---|---|
| Description | Model text the guard refused is stored and shown back. It may hold markup, a URL, bidi controls, a `{role_phrase}` token or the Reader's name, and it must never become sendable text or leave the row. |
| Severity and likelihood | Low impact (inert text on the owner's own page). Likelihood Medium, because hostile postings are the expected input. Rated **Low**. |
| Control | One non-null writer (`finishBlocked`). CHECK `failed_sentence_blocked` (only with `blocked` and `idle`). CHECK `failed_sentence_form` (1 to 400 code points, trimmed, no control characters). The write schema bounds each sentence to 400 UTF-16 units and refuses controls. `capFailedSentence` cuts at a whole word or returns null. `outreachItem` maps it to null for any other cause or while running. No route accepts it. The web uses `quotableFailedSentence` (blocked only, non-null, no `{…}` token) and renders a text node with `dir="auto"` and `unicode-bidi: isolate`. It never feeds Copy or the link. |
| Where it lands | `0040-outreach-messages.ts:81-86`; `outreach.repository.ts:93-240`; `failed-sentence.ts:29-45`; `outreach.service.ts:45-61, 315-330`; `packages/contracts/src/outreach.ts:297-302`; `outreach-state.ts:58-66`; `outreach-notice.tsx:22-35`. |
| Verified by | `outreach.int-spec.ts` ("keeps a blocked Run's first failed sentence in its own field, never in the text", "clears the stored blocked cause and first failed sentence in the claim", "returns a first failed sentence of exactly 400 code points whole", "refuses a stored first failed sentence of 401 code points at the storage bound", "writes nothing when a Run finishes after the details were deleted"); `outreach.service.spec.ts` mapper cases (null for every other cause, null while running); `outreach-section.test.tsx` ("blocked with a stored sentence shows the cause line, the C-OM-53 label and the sentence verbatim" with `<b>Angular</b> &`, asserting no `<b>` element); `outreach-section.qa.test.tsx` (hostile sentence with quotes, ampersand, `<b>`, 日本語); `outreach-section.gate.test.tsx` (no request on Copy or the link, and the quote never appears in them). Grep of the feature for HTML sinks: none. |
| Residual risk | (a) **No test exercises the `failed_sentence_blocked` or `failed_sentence_form` CHECKs** beyond the 401-point length case. Architecture D2 promised `outreach-message-schema.int-spec.ts` and it does not exist (**R1**, backend-engineer, with QA writing the test). (b) The contract and database allow tab, LF and CR inside the quote, as the write schema does. They display as line breaks. No security effect. (c) Bidi overrides are stored and shown verbatim (architecture A15, accepted). The block context contains them, so a hostile sentence can reorder only its own text. (d) The `{…}` token is withheld by the client helper, not the api, so a future client must use the helper. (e) A stored sentence is model text that outlives the Run, for up to 30 days in backups. |

### TM-0014-04. Cost abuse

| Field | Detail |
|---|---|
| Description | Every Write is a paid model call, and a completed Run frees the claim, so a signed-in Candidate can start another. A loop or a script can spend the installation's budget and trigger the cost pause for everyone. |
| Severity and likelihood | Medium impact (money, then availability for all Candidates). Likelihood Low to Medium: access is limited to invited Candidates, but nothing else limits the loop. Rated **Medium**. |
| Control | One atomic claim per (Candidate, Application, Kind) stops a second Run while one is live (idempotent while running). A 10-minute takeover for stale rows, with every finisher gated on `run_id`. `ModelGateway` reserves before each call, so the ceiling (default USD 50, hard maximum USD 100) refuses a call that would cross it and turns on the cost pause. `haltOnGlobalPause` stops an in-flight call. At most one write call and one judge call per Run, with no automatic retry. `GET` and `PUT reader-name` make no model call. |
| Where it lands | `outreach.repository.ts:132-154`; `outreach.service.ts:135-150, 198-231`; `ai/model-gateway.ts:79-148`; `spend/` (`SpendLedger.reserve`, `parseSpendEnv`); `records/details-deletion.ts:13`. |
| Verified by | `outreach.int-spec.ts`: "starts nothing new for a second request while the first Run is in flight, and reserves no second cost"; "maps a row running for over 10 minutes to idle with cause interrupted"; "starts no Run while the global pause is on…"; "starts no Run when the month's spend is at the ceiling, and turns the cost pause on"; "makes no model call and writes no metering row when a name is saved". `outreach.service.spec.ts` boundary cases at 10 minutes. `outreach-boot-recovery.int-spec.ts`. `spend/spend-math.spec.ts` for the ceiling limits. Reasoning (not a test): I read the controller and guard chain and found no throttle on this route. |
| Residual risk | **No per-Candidate rate limit and no concurrency cap.** A session can run 3 Kinds on N Applications at once, and each Run reserves roughly USD 0.08 plus up to USD 0.03 for the judge (architecture D7 estimate, not re-derived). The bound is the installation-wide ceiling. **Owner decision (R4):** cap concurrent outreach Runs per Candidate, set a minimum gap between completed Runs on one Kind, or accept the Tailored Documents precedent. Then backend-engineer implements the choice. |

### TM-0014-05. Clipboard and `mailto:`

| Field | Detail |
|---|---|
| Description | Copy and "Open in email" must send nothing from Eve and must not let a hostile sentence or Application field add a header, a recipient, a scheme or hidden text. |
| Severity and likelihood | Low impact (the Candidate sees and sends the mail themselves). Likelihood Low. Rated **Low**. |
| Control | Copy is `navigator.clipboard.writeText(item.text)`, with no network call. The link is a plain `<a href>` with no handler. `outreachMailtoHref` builds a fixed `mailto:?subject=&body=` with no recipient, `cc` or `bcc`. Both parts go through `encodeURIComponent`, so `&`, `=`, `?`, `#`, `%`, CR and LF can never start a parameter. The subject collapses all C0 and C1 controls to one space. The body turns `%0A` into `%0D%0A`. The whole href must be at most 2,000 characters or the link is not rendered. `usableTarget` and the outreach rules refuse `@`, `://`, `www.`, brackets and handles. Copy and the link are inert while the Reader-name field differs from the saved name. |
| Where it lands | `packages/contracts/src/outreach.ts:190-277`; `outreach-state.ts:112-115`; `outreach-panel.tsx:193-209, 271-288`; `outreach-rules.ts:225-258`. |
| Verified by | `packages/contracts/src/outreach.spec.ts` (80 tests): line 226 (`"Engineer\r\nBcc: someone"` becomes `"Engineer Bcc: someone"`), lines 239-243 (CRLF body, no `cc=` or `bcc=`, no recipient), and the 2,000 and 2,001 boundary. `outreach-section.gate.test.tsx` (no fetch, XHR or beacon on Copy or on the link). `outreach-section.test.tsx` and `.qa.test.tsx` mailto cases. I also ran Node: `encodeURIComponent("%0A&bcc=x@y.z\r\n")` gives `%250A%26bcc%3Dx%40y.z%0D%0A`. |
| Residual risk | **R3 (backend-engineer, contracts):** `usableTarget` does not refuse control characters in `roleTitle` or `company`. `fillTokens` puts those values into the stored body, so a company containing CR or LF would reach the Copy text and the mail body. It is body content, not header injection, and a CRLF there would become `%0D%0D%0A` (cosmetic). I did not check whether Application ingestion strips controls. Also, the browser and mail client decide what a `mailto:` body does with long or unusual content, and I did not test any client. |

### TM-0014-06. Content integrity

| Field | Detail |
|---|---|
| Description | A sentence that states something the Candidate's approved Career Profile does not support reaches copyable text and is sent to a stranger. The shared guard could be bypassed or weakened by the additive changes, or an Ask could carry a claim. |
| Severity and likelihood | High impact (a false statement about the Candidate, sent under their name). Likelihood Low to Medium: model errors are common, so the rated figure rests on the guard. Rated **High**. |
| Control | Per-sentence checks with the documents claim rules plus an outreach-only rule set (links, contact details, pay, eligibility, relationship, praise, application status, sign-off, Eve or AI mentions, brackets, emoji, Markdown). `{role_phrase}` and `{company_phrase}` are filled by code. A Statement must pass `checkSentence`, with the judge as the only release for lower-case wording. An Ask must pass the code check and be explicitly judged `supported: true`. Only `finishReady` writes text, and its input type has no field for dropped sentences. The shared-code changes (`checkSentence`, `outreach_ask`, `extraOpeners`) are additive and off by default. The posting is truncated, neutralised (`<`, `>`), lends no terms, and is absent from the judge prompt. |
| Where it lands | `documents/document-claims.ts:205, 354-366, 525-530`; `career-profile/claim-check.ts:329-358`; `outreach/outreach-rules.ts` (`outreachRuleIn`, `checkParts`, `applyVerdicts`, `finishPipeline`); `outreach.service.ts:215-258, 369-394`; `outreach.repository.ts:162-186`. |
| Verified by | `outreach-rules.spec.ts` (rule cases, and lines 187-195: an Ask with `15 minutes` and one with `Angular` fail); `outreach.int-spec.ts` ("removes a statement that fails a claim rule from every field of the successful text", "stores nothing about the sentences a successful Run dropped", "never introduces an Ask into an Application note"). The documents, career-profile, outreach and records unit suites: 3,300 pass, 1 fail (the AC 3.4 English-prompt spec, not a control). `CURRENT.md` records a mutation check: restoring the old Ask shortcut fails 8 tests (I did not rerun it). |
| Residual risk | (a) For an Ask, lower-case wording that is not a listed skill is decided only by the judge model, because the Ask cites no fact. A manipulated model could get a plausible unsourced Ask past both calls. Code rules still bound it to no link, no contact detail, no pay or eligibility, no relationship claim and no capitalised word. Low, already accepted in architecture A1 and A5. (b) **`names_target` is not applied to outreach.** This is the late departure from architecture D5 recorded in `CURRENT.md`. **Owner decision:** confirm or revert. Documents are unaffected. (c) A dropped Statement can leave a dangling reference (architecture A6). The Candidate's own reading is the defence. (d) **R6 (backend-engineer):** `outreach-gate.spec.ts` fails because the system prompt does not contain "English" (AC 3.4). It is a functional gap, not a security control. (e) The judge sees model-written text, so an injection aimed at the judge is possible. It is the same exposure as Tailored Documents. |

### TM-0014-07. Secrets and logging

| Field | Detail |
|---|---|
| Description | The Anthropic key, a sentence, the Reader's name or fact text appears in a log, an error body, the ledger or a metering row. |
| Severity and likelihood | Medium impact (key exposure would be High, PII or text in logs Medium). Likelihood Low. Rated **Medium**. |
| Control | The key is read only inside `ModelGateway`. The outreach module imports no config, key or HTTP client. Every outreach log field is a number, a boolean or a closed union (`LogValue`), so a free string does not type-check. The run catch logs `error.name` only. The filter logs a Postgres error by SQLSTATE only. `ai_call` and `spend_entry` receive purpose, tokens, cost and ids. Errors use the fixed envelope and never echo a submitted value. |
| Where it lands | `outreach.service.ts:290-304, 142-146`; `ai/model-gateway.ts:83-84`; `http/api-exception.filter.ts:136-139`; `api-exception.ts` (fixed messages). |
| Verified by | `outreach.int-spec.ts` "logs no model text, Reader name or fact text…" (every logged value is a number or matches `CLOSED_LOG_VALUE`, and none of 8 secret strings appears in the captured output); `outreach-gate.int-spec.ts` (`tablesHolding` finds the sentence and name only in `outreach_message`). Grep of `apps/api/src/outreach` for key, header or URL: none. |
| Residual risk | If someone adds `error.message` to the `run_error` catch, a CHECK violation or Zod message could quote a sentence or the name. **Events that must never gain a free-text field:** any `outreach.*` event, the 500 line in `ApiExceptionFilter`, and `ai_call` / `spend_entry`. No test pins the filter's SQLSTATE-only rule for these routes specifically. |

## Follow-ups and residual risks carried from the review

None of these blocks release. Owners are the roles that would act. "Owner decision" means the product owner decides first.

| Ref | Item | Threat | Owner |
|---|---|---|---|
| R1 | Add `outreach-message-schema.int-spec.ts` with the CHECK cases architecture D2 promised: a sentence with `last_failure` null or not `blocked`, with `running`, 401 code points, leading or trailing space, a control character, and 400 astral characters accepted. | 03 | backend-engineer (QA writes the test) |
| R2 | Add a source-scan test that no file under `apps/api/src` outside the outreach module, records, migrations and `schema.ts` names `outreach_message` (architecture D13 test 8). It guards the waived email, summary and analytics halves. | 02 | backend-engineer |
| R3 | Make `usableTarget` refuse control characters, so company and role cannot put CR or LF into the stored body or Copy text. | 05 | backend-engineer |
| R4 | Decide whether to cap concurrent outreach Runs per Candidate, set a minimum gap between completed Runs on one Kind, or accept the documents precedent. | 04 | owner decision, then backend-engineer |
| R5 | Make `PUT reader-name` check the path (uuid, kind) before it parses the body, to match the contract's order of checks. | 01 | backend-engineer |
| R6 | Fix or correct the failing English-prompt test in `outreach-gate.spec.ts` (AC 3.4). Not a security control. | 06 | backend-engineer |
| R7 | Clear the inherited `lead` catalog failure, so a clean RLS catalog run can assert the `outreach_message_candidate` policy text. | 01 | backend-engineer (separate change, per `CURRENT.md`) |

Other owner decisions raised by this model:

- **Backup promise.** Confirm that the privacy copy says only what is true: the Reader's name and the stored sentence can stay in backups for up to 30 days after deletion (TM-0014-02, TM-0014-03).
- **`names_target` for outreach.** Confirm the late departure from architecture D5, or ask for it to be reverted (TM-0014-06).

## Data handling and privacy

- **New data:** the Reader's name (third-party PII, at most 40 code points), the kept sentences with fact ids, the composed body, a cause string, and for a blocked Run one model sentence of at most 400 code points. All sit in `outreach_message`.
- **Who can access it:** the owning Candidate through the three routes, and operators with database or backup access.
- **Lifecycle:** written by the four Run writers and the name writer. Cleared by `claimRun`, `finishReady`, `finishWithoutText`, boot recovery and a matching name save (sentence), and deleted with the row by `deleteDetailsLocked` and the FK cascade.
- **Must never leave the row:** logs, emails, the daily summary, notifications, analytics, prompts, metering rows and another Candidate's response.
- **Backups:** the backup role copies the table, and deleted rows persist in backups for up to 30 days.

## Test evidence available when this was written

These are the runs from the candidate review on `f9bfe6c2`. I did not rerun them for this file.

| Suite | Result |
|---|---|
| API integration: `outreach.int-spec.ts`, `outreach-gate.int-spec.ts`, `outreach-boot-recovery.int-spec.ts` | 3 files, 102 pass |
| Web: `outreach-section.test.tsx`, `.qa.test.tsx`, `.gate.test.tsx` | 3 files, 106 pass |
| Contracts: `src/outreach.spec.ts` | 80 pass |
| API unit: `src/documents`, `src/career-profile`, `src/outreach`, `src/records` | 3,300 pass, 1 fail (`outreach-gate.spec.ts` English prompt) |
| Isolation catalog: `row-level-security`, `cross-candidate`, `cross-candidate-registry` | 154 pass, 6 fail, all from the inherited `lead` table |

## What the review could not verify

Read this before treating the model as strong evidence.

- **No design-time model existed.** The controls above were found, not specified. Nothing was checked against a pre-written claim.
- **No independent author.** The same session reviewed the candidate and wrote this file.
- **Database CHECK behaviour for `first_failed_sentence`:** no test exercises the "blocked only", "no leading or trailing whitespace" and "no control character" constraints. I read the migration and did not run it against bad input.
- **The catalog policy-text assertion** for `outreach_message_candidate`. The catalog test aborts earlier on the inherited `lead` failure.
- **Application ingestion:** whether `company` or `role_title` can hold control characters before they reach `fillTokens`.
- **End-to-end and rendering:** the Playwright spec `apps/e2e/tests/outreach.epic14.spec.ts` and a browser check at 375px were not run. jsdom cannot measure layout or bidi rendering.
- **Real Anthropic traffic:** the integration suite uses a scripted fake client. Prompt contents were confirmed from captured gateway inputs, not on the wire.
- **Mail clients and browsers:** no `mailto:` handler was tested, so the 2,000-character limit and CRLF handling are as designed, not as observed.
- **The privacy copy**, which must not promise faster deletion from backups.
- **Spend figures:** the USD 0.08 and 0.03 reservations come from architecture D7 and were not recomputed from the price config.
- **The `lead` table and routes:** inherited, outside this epic, and not reviewed.
- **Dependencies, infrastructure and CI/CD:** the review did not cover them. The architecture states no new dependency, secret, env var, host or service. I did not diff the lockfile or the DevOps configuration.

## Security checklist

- [x] Isolation: forced RLS, bound transaction, one 404 for every miss (TM-0014-01). Policy text read, not asserted by the catalog test (R7).
- [x] Reader name: absent from prompts, logs, ledger and other tables (TM-0014-02). Email, summary and analytics have no scan test (R2).
- [ ] CHECK constraints on `first_failed_sentence` exercised by tests (TM-0014-03, R1).
- [x] Output encoding: text nodes only, no HTML sink, no link (TM-0014-03).
- [ ] Cost: a per-Candidate rate or concurrency limit (TM-0014-04, R4, owner decision).
- [x] `mailto:`: fixed scheme, encoded parts, collapsed subject controls, 2,000-character cut (TM-0014-05).
- [ ] `usableTarget` refuses control characters (TM-0014-05, R3).
- [x] Shared guard additive, Ask claim-checked, only `finishReady` writes text (TM-0014-06).
- [ ] `names_target` for outreach confirmed by the owner (TM-0014-06).
- [x] Logging: closed-union fields only, SQLSTATE-only DB errors, key confined to `ModelGateway` (TM-0014-07).
- [ ] Privacy copy states the 30-day backup retention accurately.

## Overall risk rating

**Medium.** The change adds no new public route, secret, dependency, host or environment variable. It stores one table of Candidate-owned text under the same forced RLS and the same deletion path as the other detail records, and nothing in the code lets stored text leave the row. The two items that keep the rating above Low are both about trust in a model and in a shared budget. The claim guard is strong in code but ends in a judge model for lower-case wording, and a valid session can spend up to the installation-wide ceiling with no per-Candidate limit. Neither is a defect against the specs. Both are decisions for the owner. No BLOCKER came out of the candidate review or out of this file.

### Cost reporting

Mode `reporting_only`. No model call or paid service was used for this file, and no test was run.

### Blockers

None.

## TL;DR

- **File:** `epics/active/EPIC-0014-outreach-messages/threat-model.md`. It is retrospective. It was written after the candidate review because the design-time dispatch was cancelled, and the same session wrote both, so it adds no independent assurance.
- **Severities:** TM-0014-01 isolation **Medium** (high impact, low likelihood); TM-0014-02 Reader-name PII **Medium**; TM-0014-03 first failed sentence **Low**; TM-0014-04 cost abuse **Medium**; TM-0014-05 clipboard and `mailto:` **Low**; TM-0014-06 content integrity **High**; TM-0014-07 secrets and logging **Medium**. I assigned these now, because the review did not rate them. Overall rating: **Medium**.
- **Residual risks carried (R1 to R7):**
  - R1: untested database CHECKs on the stored sentence (backend-engineer).
  - R2: no scan test for other readers of the table (backend-engineer).
  - R3: `usableTarget` lets control characters through (backend-engineer).
  - R4: no per-Candidate cost cap (owner decision, then backend-engineer).
  - R5: `PUT` checks the body before the path (backend-engineer).
  - R6: the AC 3.4 English-prompt test fails (backend-engineer).
  - R7: the inherited `lead` red blocks the catalog policy-text check (backend-engineer).
- **Owner must decide:**
  - Whether to cap concurrent outreach Runs per Candidate (R4).
  - Whether to keep `names_target` off for outreach, as the late lead handoff left it.
  - Whether the privacy copy says accurately that the Reader's name and stored sentence can stay in backups for up to 30 days.
- **Blockers:** none.
- **Not verified:**
  - The database CHECKs on bad input and the catalog policy-text assertion.
  - Application ingestion of control characters.
  - The Playwright e2e and a browser check at 375px.
  - Real Anthropic traffic and real mail clients.
  - The privacy copy, the spend figures, the `lead` table, dependencies and infrastructure.
- **Evidence:** no tests were rerun for this file. It reuses the review's runs: API integration 102 pass, web 106 pass, contracts 80 pass, API unit 3,300 pass with 1 non-security failure, isolation catalog 6 fail from the inherited `lead` table.
