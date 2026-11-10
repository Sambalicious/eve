# EPIC-0009 Blocked claim detail: CURRENT

Last refreshed 2026-11-10 by the orchestrator, after implementation. Older `.rN` files are
superseded; open one only when a task names it.

## What this epic is

The blocked alert (`C-DOC-3`) named a 45-word paragraph but not the claim inside it that failed,
and all validator failures shared one sentence that was true for only two of them. This epic
stores why a document was blocked and which words or numbers failed, and shows both. It also fixes
"Generate again" from a blocked Application, which could not work at all (OD-2).

## Latest artifacts (authoritative)

| Artifact | File | Notes |
|---|---|---|
| Owner decisions | `owner-decisions.md` | OD-1 to OD-7 bind and override the architecture where they differ |
| Run brief | `run-brief.md` | Reproduction and the code facts as of the stale branch; superseded on line numbers by `architecture.r2.md` |
| PRD | `prd.r2.md` | Eight-row taxonomy, AC 1.1 to 11.8 |
| Architecture | `architecture.r2.md` | Path table, migration, contract, deploy order |
| Design spec | `design-spec.r2.md` | Slot list, anatomy, accessibility, 375/1280 |
| Copy deck | `copy-deck.md` | 16 slots, final strings |
| API contract | `api-contract.md` | v1.30.0, three optional fields |
| Gherkin | `gherkin/blocked-claim-detail.r1.feature` | 72 scenarios, all ACs |
| Threat model | `threat-model.md` | 18 threats, TM-0009-16 closed by OD-7 |
| DevOps | `devops-config.md` | Web, then migrate 0039, then api and worker |

## Key decisions

- **OD-1** eight causes: `unsupported_terms`, `number_order`, `no_fact`, `contact_detail`,
  `names_target`, `unknown_fact`, `not_confirmed`, plus a fallback that is never stored.
- **OD-2** `startGenerating` clears every block column in its one UPDATE; `application_blocked_pair`
  is unchanged.
- **OD-3** base is `origin/main` in a worktree, branch `epic-0009/blocked-claim-detail`.
- **OD-4** a term over 120 characters is not stored but is counted in `blockedClaimMoreTerms`.
- **OD-5** reason decides the cause first; `names_target` beats the fallback.
- **OD-6** Sonnet wrote the scope documents, the orchestrator (DeepSeek V4.1 Flash) wrote the code;
  gates stay on Opus.
- **OD-7** the rollback runbook clears the three columns for rows whose details were deleted.

## Implementation as built

| Area | Files |
|---|---|
| Contract | `packages/contracts/src/documents.ts` (BLOCKED_CLAIM_CAUSES, three optional fields), `packages/contracts/src/blocked-claim.spec.ts` |
| Validator seam | `apps/api/src/career-profile/claim-check.ts` (`writtenClaims`, `foldWithMap`, `tokeniseSpans`) |
| Cause + terms | `apps/api/src/documents/blocked-claim.ts` (`describeBlock`, `collectTerms`, `storedTerms`) and its spec |
| Schema | `apps/api/src/db/migrations/0039-blocked-claim-cause.ts`, `schema-markers.ts`, `index.ts`, `schema.ts` |
| Writes | `documents.repository.ts` (`markBlocked`, `startGenerating`, `recordDocuments`), `documents.service.ts` (`summaryOf`), `records/details-deletion.ts` |
| Web | `document-blocked-alert.tsx`, `entities/application/{model,api}`, `copy.ts`, fixtures, `application-detail.test.tsx` |
| Revised spec | `epics/active/EPIC-0001-…/gherkin/tailored-documents.feature` (AC 5.3 outline) |

## Gate status

Last refreshed after the 2026-11-10 gate run, at candidate `32d3ad02`.

- Fast checks green: contracts 1015 tests; api typecheck, 8281 unit tests, documents int-spec 61
  tests (migration 0039 applied for real); web typecheck, lint, 3296 tests.
- API `lint` reports 20 pre-existing `no-explicit-any` errors in
  `apps/api/scripts/live-check/live-generation.live.ts`, untouched by this epic. The changed files
  are lint-clean.
- **QA gate** (Opus, fresh session): FAIL on first pass — B1 locator, B2 unknown kind, B3
  `names_target`, B4 constraint names, B5 deleted-details read rule, B6 migration-list pins. All six
  repaired by the lead (`d2537f9a`), TC-035 corrected against AC 8.4 rather than the contract
  (`ec24cb37`). **Recheck PASS** at `ec24cb37`; scoped recheck PASS at `32d3ad02`.
- **Designer review** (Opus at the time, now lead tier): F1, the pills and quote inherited destructive
  red. Fixed in `65aad996`. **Recheck PASS**: F1 in light and dark, the four previously unseen states
  (term over 32 characters, overflow with no list, `not_confirmed`, dark mode).
- **Security candidate review**: CHANGES_REQUIRED on first pass — BLOCKER-1, `claim-check.ts` mapped
  spans by code point but indexed them by UTF-16 offset, so an astral character garbled stored terms
  and could flip a validation decision; BLOCKER-2, OD-7's rollback step was missing from
  `devops-config.md`. **Recheck PASS** at `32d3ad02`: 250k-case differential with no decision change
  in either direction; step 3a meets OD-7.
- **Independent code review**: see `RUN_ROOT/reports/code-review.md` of the gate run.
- Residual risks: a squared-unit character (for example U+33A1) can swap the order of a word and a
  number from the same source character; no decision changes. Rollback step 3a has not been run
  against a database and says to test it first.
- Provenance: `OD-6` let the Flash orchestrator write the product code before the tier rules
  tightened. The independent code review's `git blame` at `df5be432` (product files only) finds
  about 440 surviving Flash-era lines, not the 59 in `claim-check.ts` this digest used to name:
  about 242 in `apps/api` (from `da603b84`: `claim-check.ts` 59, migration `0039` 58,
  `blocked-claim.ts` 86, `documents.repository.ts` 23, and a few lines each in
  `documents.service.ts`, `schema.ts`, `details-deletion.ts`, `index.ts`, `schema-markers.ts`),
  about 157 in `apps/web` (from `28f5c7dd`: the blocked alert 87, `copy.ts` 32, the repository 22,
  `application.ts` 12, a few more), and 42 in `packages/contracts/src/documents.ts` (from
  `635a8656`). The lead re-reviewed these files and the Security reviewer read and differentially
  tested `claim-check.ts`, but all of it needs the owner's acknowledgment, not a rewrite.
  - The `41ab97e1` commit trailer overstates lead authorship: its B2 to B5 changes (total cause
    mapper, `names_target` precedence, constraint renames, `summaryOf` guard) were written on Flash.
  - `pnpm agents:boundary` exits 1 on this branch. That is expected: it is a path check and the
    branch changes lead-owned paths (contracts, truth-guard, migrations, architecture files).
  - `backend-spec.md` was never written; the OD-6 brief that was to precede the Flash
    implementation did not land. Only `frontend-spec.md` exists.
