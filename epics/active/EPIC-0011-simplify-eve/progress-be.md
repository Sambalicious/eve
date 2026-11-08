# EPIC-0011 backend progress (branch epic-0011/be)

Contract: api-contract.md v1.28.0. Author checks only, not independent verification.

## Done
- Migration 0033-simplify-eve: `candidate_view_setting` (forced RLS, 0022 policy text), seed (Operator on, other active Candidates off with note due, set-based), log-only invariant count, `outcome_type_check` widened with `offer`, lossless down (refuses while `offer` rows exist). Registered in `migrations/index.ts`, `SCHEMA_MARKERS`, `schema.ts`, and every migration-number pin spec (as PR #75 did for 0032).
- C2: `GET /v1/me` four new fields; `PUT /v1/me/advanced` (409 `advanced_locked`); `POST /v1/me/notes/:note/dismiss`; `PUT /v1/submission/automatic {enabled:true}` sets Advanced on in the same transaction. Lock order: `activation_state` FOR UPDATE, then `candidate_view_setting` (`apps/api/src/me/view-setting.ts`).
- C3: `manual-complete` loses `@ConvertedFeature`; Draft path open to every Candidate; blocked path checks the `submission` capability in the service; foreign Application is 404 for everyone.
- C4: `GET /v1/applications` rows carry the five board fields (two bounded `distinct on` queries, no N+1).
- C1: `offer` Outcome end to end (schema type, DB check, endpoints).
- Compile fixes: `api-exception.ts` (status + message for `advanced_locked`), `me.controller.ts`, `records` (OutcomeType), `documents` (list item type).

## Deviations and notes
- Migration seed and invariant count lift FORCE RLS on `candidate_view_setting` / `activation_state` inside the migration transaction and restore it: a migration is one transaction and `bind_candidate` binds it to a single Candidate, so the per-Candidate bind loop in the contract text cannot run for many Candidates. Same visible result.
- Existing specs edited for contract-mandated behaviour: `manual-complete` removed from the guarded-route lists and given an ownership-first registry case; records spec used `offer` as its unknown type (now `promotion`); `/v1/me` expectations gained the four keys; `api-contract-doc.spec.ts` reads the EPIC-0011 error table.
- No automatic-submission test was edited.
