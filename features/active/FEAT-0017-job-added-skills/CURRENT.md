# FEAT-0017 Job added skills: CURRENT

Last refreshed 2026-11-21 by the orchestrator, after design spec. Branch `feat-0017/job-added-skills`
(off main `2873d07b`). Older files are superseded; open one only when a task names it.

## What this feature is

The Candidate can add real experience to one Application from its detail page: tick gap terms from the
ATS card's "Not in your profile" list (skill-only facts), or write a one-liner tied to a Career Profile
role. Documents may cite them; the truth guard still requires every line to cite a fact. Application
Match is recomputed with them and can lift an Override Application to strong, which then queues on one
"Submit with your added skills" tap.

## Latest artifacts (authoritative)

| Artifact | File | Notes |
|---|---|---|
| Run brief + owner decisions | `run-brief.md` | OD-1 to OD-19 bind and override the PRD, gherkin and design where they differ |
| PRD | `prd.r1.md` | `prd.md` superseded |
| Gherkin | `gherkin/` (README.md first) | 323 scenarios, 7 files |
| Architecture | `architecture.md` | Migration 0042, `ADDED_FACTS_ENABLED`, `Public routes changed: no` |
| Design spec | `design-spec.r1.md` | 89 copy slots `C-AF-1..89`; `design-spec.md` superseded (OD-16 marker) |
| Copy deck | `copy-deck.md` | 89 slots, 113 rows |
| API contract | `api-contract.r1.md` | v1.32.0 r1 (SEC-001); deviations accepted below |
| Threat model | `threat-model.md` | 29 threats, SEC-001..009 |
| DevOps | `devops-config.r1.md` (SEC-001) | flag api+worker, migration 0042, rollback runbook |
| Dispatch ledger | `dispatch-ledger.jsonl` | cap 14 Claude dispatches (OD-15) |

## Key decisions (see run-brief.md for full text)

- Skill-only fact: tick of a posting gap term; only resume Skills lines and skill-only letter paragraphs
  may cite it (hard fail `skill_only_in_bullet`). One-liner: ≤300 chars, names its term when tied to a gap,
  prints under its chosen role (OD-5, OD-9, OD-13).
- Limits: 10 one-liners, 40 total (OD-11). Per-fact "also save to my profile", off by default (OD-6).
- Match: skill-only backs a requirement only when the requirement names it; one-liners by stem-overlap
  (OD-12, OD-19). Lifted Override Application queues on one tap; any fact change voids it (OD-7, OD-17).
- Activation Gate: sample rules unchanged; "Added skills used" label when documents cite added facts (OD-16).
- Emails: added-fact text only in the Confirmed Submission email (OD-18). Outreach keeps Career Profile only.
- Designer open questions resolved: no confirm dialog (OD-7/OD-17 make the tap the confirmation); the
  blocked-alert "Add a fact about {term}" button amends FEAT-0009's "no actions" rule (OD-10); the extra tap
  to write a sentence from the Added list is accepted.

## Roles

Enabled: PM, Spec, Architect, Designer, Copywriter, Backend, Frontend, QA, DevOps, Security, code review.
SEO skipped (no public routes). Growth, Data, Pentester, Release Manager disabled; run ends at `VERIFIED`.

## Next step

[5e] done (267/322 scenarios, 55 listed deferrals, reviews/test-plan.md). Build on Flash: contracts package first,
then backend [5a] and frontend [5b] in parallel worktrees; then integration, QA gate, design review, security, code review.

## Copywriter blockers, lead resolution (2026-11-21)

- C-AF-4 "Add {n} skills to this job": 6-word budget accepted for this one button.
- "Tick at least one term.": API-only message, no web slot needed.
- Gherkin: "Strong only with added facts" sample assertions rewritten to OD-16; C-AF-51 final string applied.
- Contact-detail error wording ("emails, phone numbers and links") goes to the API contract / backend to match `containsContactDetail`; open until the contract confirms.

## API contract deviations from architecture.md, lead acceptance (2026-11-21)

`api-contract.md` (v1.32.0) is authoritative where it differs from `architecture.md`. Accepted as written:
A-1 flag off → `404 not_found`; A-4 `submit_claimed`/`submitting` are busy, not frozen; A-5 separate
`added_facts_busy`; A-6 confirmation columns kept on fact change (counted only when version matches, enables
"voided"); A-7 `role_snapshot jsonb`; A-8 `added_fact_hedge` own block cause; A-9 `term_not_a_gap` absorbs
`unknown_term`, `invalid_characters` added; A-10 `postingGaps {available, terms}`. Copy for the new causes and
codes: copy-deck.md "Addendum r1" (C-AF-90..93, C-AF-59.characters). Scenario count: 322 (README's 323 is
one high); QA to recount and check the map's owner column.

## DevOps (2026-11-21)

`devops-config.md`: migration 0042 additive, flag `ADDED_FACTS_ENABLED` ("1" = on) api + worker only, web keys off
`addedFacts` presence; e2e global-setup sets it to "1". Carried blockers, routed:
- to the backend build brief: `deleteDetailsLocked` must remove added-fact rows and null the four columns regardless of
  the flag; confirm `submission_state = 'queued'` is the only queue marker rollback (c) clears.
- to the QA gate: rollback SQL + five zero-counts and an up/down/up migration test, testcontainers, two Candidates.

## Threat model (2026-11-21)

`threat-model.md`: 29 threats, SEC-001..009, 24 controls for the candidate review, overall Medium.
SEC-001 (A-11 turned off the stale check when the flag is off) accepted by the lead: with the flag off, documents
whose counter differs and whose `cited` is non-empty stay unsendable; only the lift basis and confirmation are
flag-gated. Written into `api-contract.r1.md` and `devops-config.r1.md` (worker edit, pending at time of writing).
QA authoring [5e] started from api-contract.md: its tests for flag-off gating must follow r1.

## Build step 1: contracts (2026-11-21)

Merged `feat/feat-0017-added-facts-contracts` (worker). Lead reviewed the contract-package diff flagged by
`worker-guard --base 0d0b1f2e` against api-contract.r1.md: accepted. `counts` capped at limits (tightening, per
authored test). Lead widened five older spec tails (override, me, role-relevance, preferences, simplify-eve) for the
v1.32.0 appends, as every earlier version did. `@eve/contracts`: 25 files, 1193 tests pass
(logs/contracts-full.log).

## Build step 3: frontend [5b] (2026-11-21)

Merged `feat/added-facts-web-ui` (`ed4053b8`); worker-guard clear. Web: 183 files, 3402 pass, 12 skipped; typecheck,
lint clean (worker-run). Preview screenshots (375 + 1280) are shown in the PR description, not committed. Lead reviewed the diff: `zod ^4.6.7`
devDependency (matches contracts/api), `contract-handlers.ts` maps the 8 codes, `documents-api.ts` list rows omit
`addedFacts`. Routed to the QA gate (BLOCKER[qa], authored tests):
- e2e :288 expects C-AF-21 in the ATS region with no documents (no ATS card then; design puts it in the Added section).
- e2e :167 expects "1 of 10 sentences" after a skill-only tick (C-AF-19 counts one-liners only).
- e2e :194 expects C-AF-51 after a forged POST outside the page (no UI save happens).
- `added-facts-fixtures.ts` `editableWithFacts()`/`freshLifted()` put whole facts in `addedFactsCited`/`addedFactsUsed`;
  strict `addedFactUsedSchema` rejects them.
Routed to the design review: "Add a fact" stays enabled at 10 sentences (design says aria-disabled; e2e opens the
form at the limit); profile checkbox accessible name is C-AF-7 only, visible C-AF-6 not in it.

## Build step 2: backend [5a] (2026-11-21)

Merged `feat/feat-0017-added-facts-backend` (`cc95c8bc`, merge `b6d36db8`) after one rewrite. Worker-run: api unit 8731 pass / 3 fail
(authored), integration 5271 pass, own backend int spec 21/21 twice; product code typecheck/lint clean.
- Rewrite sent (one): LINK rule in shared `containsContactDetail` rejected (changes flag-off validator/extraction);
  scope it to added-fact text only.
- Accepted contract notes: skill-only-only letter paragraph must be a plain mention (hard fail); confirmation
  `stale` when documents are stale and the Application was lifted or has a voided confirmation.
- [5e] escalation (ladder rung 3, after its one rewrite): the authored int spec
  `apps/api/test/added-facts.feat-0017.int-spec.ts` does not parse (`??`/`||` at :251), 151 type errors, 2 lint,
  wrong `termsCheckedOn` (:158), draft section missing `sourceQuote` (:1524); three truth-guard assertions in
  `qa-added-facts.feat-0017.spec.ts` contradict the sources (:209 gap Figma, :328 judged-supported line, :324 A7 in
  map). Plus the four e2e/fixture items from [5b]. Repaired on the lead tier by the QA gate session before it runs.
- Rewrite result accepted: `contact-detail.ts` unchanged vs `41e23766`; `containsAddedFactContactDetail` used only in
  `added-facts-rules.ts:70`, `generation-facts.ts:35`. Unit 8735 pass / 4 fail (all authored: qa-added-facts :209,
  :324, :328, :333 — :333 expects the shared detector to catch URLs, contradicts the ruling). Own int spec 21/21 twice.
- worker-guard lists 9 lead-owned files (migration 0042 + markers, schema.ts, document-claims.ts, blocked-claim.ts,
  .env.example): all required by the design; lead reviewed and accepted. To Security: `application_added_fact` has a
  plain FK to `application(id)` (as 0040), so ownership of `application_id` rests on the repository's checks; verify.

## Next step

QA gate [6a] (Sonnet): repair the authored specs (lead-tier rung 3), run them and the affected suites, migration
up/down/up and rollback test. Then design review [6b], Security [7], code review [8]. DevOps runbook in
`docs/ops/deploy.md` (worker).

## QA gate [6a] (2026-11-21): FAIL, repair wave 1 dispatched

Merged `feat/feat-0017-qa-gate` (`1cf4eaa6`, merge `92f62ef7`). Authored specs repaired at lead tier; all suites green
except: e2e 30/40 (tick checkbox accessible name "Figma , I have used this", stray space; BLOCKER[frontend]) and the
0042 `down()` unbound update under forced RLS (dev only; BLOCKER[backend]). Details: `reviews/test-plan.md` "Gate result".
Lead decision: `POST …/added-facts/confirm` gets `@ConvertedFeature("submission")` like `/queue` (it is the queue tap,
OD-17); the contract was silent. Repair wave 1 on Flash covers all three. Open for Security [7]: plain FK on
`application_id` (api returns 404; pinned `it.fails`). Open for design review: Outreach record keeps the blocked text.
- Wave 1 (Flash, `fix/feat-0017-qa-wave1`): label fix (e2e 40/40 twice), 0042 down via `withoutForcedRls` (0033
  pattern), confirm guard (409 `feature_not_yet_available`, same as `/queue`). Follow-up in the same worker: register
  the route in the guard cases with an owned id (lead decision: keep the path gate's 404-before-409 for foreign ids).
- Design review [6b] dispatch hit the Sonnet rate limit (429, reset ~1h23m after 2026-11-21 dispatch); no artifact
  written; ledger row `failed`. Deferred, not waived: re-dispatch after the reset.
- Wave 1 merged (`03dc2c71`). Guard registry: confirm listed with `owned: true` (guard spec seeds Kofi's own
  Application, flag on); cross-candidate parity 21 = 21; three specs 85/85 twice. Lead accepted the 0042 `down`
  change (rls boundary file, dev-only, 0033 pattern). QA gate blockers closed; e2e 40/40 twice.

## Design review [6b] (2026-11-21): CHANGES REQUIRED, repair wave 2

Ran after the rate-limit reset on `7943c6a9` (pre-wave-1; ruling unaffected). Merged `review/feat-0017-design`
(`360e2950`). Blockers: Cancel/Escape focus drops to body (`added-facts-section.tsx:77-80`); per-row profile checkbox
name omits the visible label (WCAG 2.5.3). Lead applied the rulings: spec row "One-liner limit reached" amended (stays
enabled); gherkin lifecycle :334 reworded (Outreach records out of scope); copy deck C-AF-7 r2 = description `{term}`,
name = C-AF-6. Follow-up for FEAT-0014: stored Outreach records keep blocked-sentence text. Notes left open (28px sm
buttons on coarse pointer, alert action looks like text, C-AF-15 placement, limit not announced on open, no-role empty
state with form open): not blockers, listed in reviews/design-review.md.

## Security [7] (2026-11-21): PASS WITH NOTES, repair wave 3

Merged `review/feat-0017-security` (`12fa68f8`). 0 Critical/High, 1 Medium, 5 Low; controls 19 verified, 3 test
gaps, 1 partial (15), 1 missing (5). Lead decisions:
- SEC-R01 (Medium, blocks flag-on): contract r1 line "no text rules" for gap terms REVERSED: the live gap list drops
  terms > 200 code points, with forbidden code points, or with a contact detail/link (api-contract.r1.md edited).
- SEC-R06 (Low): one implementation of `text_key`; a unique violation maps to 422 `duplicate`, never a 500.
- SEC-R05 (Low): add the missing tests (requeueAtsHeld flag-off; log-capture marker; contact header changed after add;
  isSkillOnlyId variants). In wave 3.
- Counter kept on details deletion: accepted (devops-config.r1.md edited).
- SEC-R02 composite FK, SEC-R03 bare `example.com/path`, SEC-R04 confirm duplicates queue() checks: left as notes for
  the code review / later hardening.
- Wave 2 merged (`fb2b24ec`): focus returns to the opener on Cancel/Escape (4 openers tested); profile checkbox name =
  C-AF-6, term via aria-describedby. Web 3420 pass; e2e 40/40 twice. Design blockers closed.
- Wave 3 merged (`98bd0b89`): SEC-R01 gap terms filtered (`gap-terms.ts`), SEC-R06 one SQL key + 23505 → 422
  `duplicate`, SEC-R05 tests added. Backend int 30/30 and QA int 262/262 twice; api unit 0 fail. Lead accepted: a
  > 200-code-point term tick is 400 `bad_request` from the wire cap (contracts `added-facts.ts:206`), not 422;
  fail-closed, nothing written. SEC-R01 flag-on blocker closed.

## Next step

Independent code review [8] (Opus) on this tip. Then final summary; run ends at VERIFIED if clean.

## Code review [8] (2026-11-21): REQUEST CHANGES (flag-on only), repair wave 4

Merged `review/feat-0017-code` (`4319beb9`) on candidate `1c7c2ece`. 1 important, 3 nits. CR-1 reopens SEC-R01: the
API `FORBIDDEN` class misses U+FFF9–FFFB that the 0042 CHECK refuses (500 instead of 422, one-liner and gap terms).
Wave 4 (Flash): add the range + a drift test pinning the API class to the migration's; CR-3 comment fixes. Left as
notes: CR-2 (lift panel can offer a confirm that only 409s; generic "Try again"), CR-4 (`requeueAtsHeld` requeues a
voided lifted Application; the claim drops it, nothing unconfirmed sends). Lead re-verifies wave 4 by tests; no
further Claude dispatch planned (13 of 14 used).
- Wave 4 merged (`38d46d8d`): FORBIDDEN gains U+FFF9–FFFB; drift test pins it to 0042's class; CR-3 comments. Lead
  re-ran rules spec 41/41; worker: backend int 32/32 twice, migration int 14/14, typecheck/lint clean. Lead accepted
  the 0042 edit (comments + `export`, no SQL). CR-1 closed; SEC-R01 closed.

## Status: VERIFIED (2026-11-21, combined recheck 2 on `290136aa` green)

All gates run on the candidate with their repairs: QA [6a] FAIL → wave 1 → green; design [6b] CHANGES REQUIRED →
wave 2 → blockers closed; Security [7] PASS WITH NOTES → wave 3; code review [8] REQUEST CHANGES (flag-on) → wave 4 →
CR-1 closed by lead re-check. No open blockers. Not merged to main, not deployed, flag stays off until the owner turns
it on per `docs/ops/deploy.md` "FEAT-0017".

Open notes (not blockers): design notes (28px sm buttons on coarse pointers, alert action styling, C-AF-15 placement,
limit not announced on open, no-role empty state); SEC-R02 composite FK, SEC-R03 bare-domain links, SEC-R04 confirm
duplicates queue() checks; CR-2 lift panel 409 copy, CR-4 requeue of voided lift. Follow-ups: FEAT-0014 stored
Outreach text; `scripts/agents/artifacts.mjs` looks for reviews in the feature root, not `reviews/`.

Combined recheck on `a0829570` (Flash, logs/final-*.log): e2e 40/40; api unit 8746 pass, 9 expected-fail, 84 skipped,
0 fail; int specs backend 32, QA 262, cross-candidate 21, guard 42, migration 14, all pass; web 3420 pass, 12 skipped;
typecheck + lint clean for api, web, e2e, contracts. Evidence is local only: not pushed, CI not inspected.

## Owner decisions after VERIFIED (2026-11-21)

- Push the branch and open a PR to main (after wave 5).
- Wave 5 before the PR: the user-facing notes (CR-2, alert action styling, limit announced on open, no-role empty
  note), layout (coarse-pointer 44px targets, C-AF-15 under the score), and security hardening (SEC-R02 composite FK
  in 0042, SEC-R03 bare-domain links in added-fact text, SEC-R04 shared queue preconditions). CR-4 stays a follow-up.
- Owner turns `ADDED_FACTS_ENABLED=1` on after deploy, per `docs/ops/deploy.md` "FEAT-0017".
Status returns to VERIFIED only after wave 5 is merged and the combined recheck is green again.
- Wave 5 api merged (`ea3adc2a`): SEC-R02 composite FK `(application_id, candidate_id) → application(id, candidate_id)`
  in 0042 (unique index `(id, candidate_id)`; pin now passes), SEC-R03 bare `host.tld/path` in added-fact text only
  (ASP.NET/C#, Node.js/Express allowed), SEC-R04 shared `queuePreconditions()` + parity test. Worker ran 14 int files
  twice (996 tests each), unit 0 fail. Lead accepted the 0042 edit (FK + index only; policy and grants unchanged).
- Lead self-fix `a237a788`: `cross-candidate-registry.int-spec.ts` expected 409 for the foreign-id confirm since wave 1
  (missed by the combined recheck, which did not run that file); entry now `status: 404` and explicit status wins.
  97/97 twice. api typecheck + lint clean.
- Wave 5 web merged (`ce6b350d`, merge `290136aa`): CR-2 conflict mapping, alert action underline, C-AF-15 under the
  score, C-AF-55 `role="status"`, no-role empty note hidden with focus to the link, coarse-pointer 44px targets. Web
  3423 pass; e2e 40/40 twice. Combined recheck 2 (full api integration project this time) dispatched on Flash.
- Combined recheck 2 on `290136aa` (logs/final2-*.log): e2e 40/40; api unit 8747 pass, 0 fail; api integration full
  project 5560 pass, 1 fail = `stack-feed-scheduled-reads.int-spec.ts` SFS:279 (duplicate cron firing), file untouched
  by this branch, passes 49/49 alone: order-dependent flake, not FEAT-0017; web 3423; contracts 1193; typecheck + lint
  clean in four packages. Pushed and PR opened per owner decision.
