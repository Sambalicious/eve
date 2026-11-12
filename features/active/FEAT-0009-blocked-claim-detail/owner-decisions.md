# EPIC-0009 owner decisions

## OD-1 Failure-kind taxonomy is fixed at eight kinds plus a fallback (orchestrator ruling, 2026-11-10)

Revision 1 of the PRD listed 14 owner-visible failure kinds; revision 1 of the architecture
listed 10 and introduced three the PRD did not have. Both are rejected. The final taxonomy is
below and is binding on the PRD, the architecture, the design spec, the copy deck, the contract
and the Gherkin scenarios.

Rule: **one kind per remedy a Candidate can act on.** The failing words or numbers carry the
specifics; a distinct message per hard-fail code would produce six sentences that all say the
same thing.

| # | Kind | Validator paths it covers | Terms shown |
|---|---|---|---|
| 1 | `unsupported_terms` | `claim_word`, `gap`, `role_noun`, `borrowed_name`, `posting_term`, `support_inflation`, `completion_word`, `unsourced_quote` | Yes, with the overflow count |
| 2 | `number_order` | `hardFail: "number"` (`numbersFromOneFact` fails) | Yes, the paragraph's numbers, with the overflow count |
| 3 | `no_fact` | `reason: "no_fact"` | Yes, when the validator returns any |
| 4 | `contact_detail` | `reason: "contact_detail"` | No |
| 5 | `names_target` | `reason: "names_target"` | No |
| 6 | `unknown_fact` | `reason: "unknown_fact"` | No |
| 7 | `not_confirmed` | `unsupported_claim` with no `hardFail` (the meaning check did not confirm, or an added scope verb) | No |
| 8 | `fallback` | Application blocked before this release, or a stored cause this web build does not know | No |

Consequences, binding:

- The PRD's extra kinds (`support_inflation`, `role_noun`, `gap`, `borrowed_name`,
  `posting_term`, `completion_word`, `unsourced_quote`, `meaning_unconfirmed`) do not exist as
  kinds. Paths 8 to 15 in PRD revision 1's table collapse into kind 1 and kind 7.
- The architecture's `goal_completion` and `role_overstated` do not exist. `not_confirmed`
  replaces `meaning_unconfirmed` and the architecture's `not_confirmed`, and covers both the
  judge said no and the judge never ran.
- The term list label must be neutral, because kind 1 covers rules where the cited facts may
  contain the word. It may not say "no fact supports these".
- `not_confirmed` never shows a list, even if the validator returns terms, and never says a word
  is missing or that the Career Profile lacks a fact.
- The message for kind 1 must be true for all eight rules it covers: "claims more than the facts
  this paragraph cites support" is the intended reading; the Copywriter owns the final string.
- `names_target`, `unknown_fact`, `contact_detail` and `not_confirmed` must not tell the
  Candidate to add a fact.

## OD-2 Fix Generate again from a blocked Application (owner, 2026-11-10)

In scope: `startGenerating` must clear `blocked_document`, `blocked_claim` and the new columns in
the same UPDATE that sets `generating`, so a blocked Application can recover. The
`application_blocked_pair` check constraint stays as it is. The owner's own Reddit Application is
the acceptance case.

## OD-7 Rollback cleanup answers the Security blocker (orchestrator ruling, 2026-11-10)

TM-0009-16 (deleted-detail rows keep cause and terms after a rollback to a pre-epic image) is
closed without an architecture change: the rollback runbook must run the column-clearing SQL
from `devops-config.md` over every row whose details are deleted, not only over blocked rows.
That is a runbook step, not a migration. TM-0009-04 (one out-of-bound term breaking the
Candidate's own pages) is accepted as a candidate requirement: `summaryOf` guards the term
bounds and the backend carries a property test, as `api-contract.md` already allows.

## OD-6 Implementation staffing (owner, 2026-11-10)

Deviation from the `AGENTS.md` role model policy, approved by the owner. Sonnet writes the
implementation briefs (`backend-spec.md`, `frontend-spec.md`): file by file, exact functions,
signatures, SQL and test cases. The orchestrator (DeepSeek V4.1 Flash) writes the product code
from those briefs. Independence is preserved where it matters: the QA gate, the Designer review,
the Security candidate review and the fresh independent code review all stay on Opus and are
never the session that wrote the code. Sonnet keeps the Copywriter, DevOps and QA test authoring
roles. Recorded here so the deviation is auditable.

## OD-5 Cause precedence: reason first, then hardFail (orchestrator ruling, 2026-11-10)

Where PRD 10.10 and architecture R2-6 disagree on an `unsupported_claim` result that also carries
`names_target`, the architecture wins: `reason` decides first, so the cause is `names_target`, not
the fallback. That combination cannot occur on `3d36603b`, but the mapper must still be total. The
Gherkin's `future_code` case stands as the only fallback-from-an-unknown-cause test.

## OD-4 An oversized term is counted, not stored (orchestrator ruling, 2026-11-10)

The contract caps a stored term at 120 characters. A failing term longer than that is not
stored, but it **does** count toward `blockedClaimMoreTerms`, so the alert's overflow line can
say that more was flagged. Nothing is dropped silently (PRD 1.6). The architecture's "left out
and not counted" is amended to "left out and counted". The design spec's revision 2 must match.

## OD-3 Base is origin/main (owner, 2026-11-10)

The epic is implemented in a worktree from `origin/main` (`3d36603b`), branch
`epic-0009/blocked-claim-detail`, never in the owner's checkout on `feat/apply-anyway`.

## OD-8 Provenance acknowledgment (owner, 2026-11-10)

EPIC-0009's product code began on the Flash orchestrator under OD-6. About 440 lines survive from Flash-era commits: 242 in apps/api, 157 in apps/web, 42 in packages/contracts. The lead re-reviewed every changed file, and Security read and differentially tested claim-check.ts (250k cases, no decision change in either direction). I accept those lines as authored under OD-6 and require no rewrite. `agents:boundary` exits 1 on this branch by design — it reports lead-owned paths, not a worker edit. `backend-spec.md` was never written; that brief did not land.
