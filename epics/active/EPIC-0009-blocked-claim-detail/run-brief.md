# EPIC-0009 Blocked claim detail: run brief

Owner: sam. Opened 2026-11-10. Orchestrator session: this one.
Route chosen by the owner: **full factory pipeline run** (not a scoped single-session fix).

## The request, verbatim

> for Frontend Engineer, Ads at Reddit, I get an error "Document blocked / The cover letter
> included a claim with no matching Career Profile fact, so this Application didn't go ahead.
> Claim: "I work well in remote teams. I acted as the main frontend partner to product, backend
> and testing teams and cut implementation rework by 50%. At another company, I cut production
> crashes by 25%.""
>
> I dont know what it means

The owner then chose: **show the offending word** in the blocked alert, and run it through the
factory pipeline.

## Verified reproduction (orchestrator, 2026-11-10)

Local `eve` stack, database `job-assistant`, Application
`da953cf4-b624-4ffe-977c-c44693c768f6` (Reddit, "Frontend Engineer, Ads"),
state `documents_blocked`, `blocked_document = cover_letter`.

The blocked paragraph cites two approved Career Profile v2 facts:

| Fact | Text |
|---|---|
| `5f16a8f4-fed8-47df-91ad-13011913ba97` | "Acted as the primary frontend partner to product, backend and testing teams, translating ambiguous product requirements into clear technical solutions while identifying scope risks trade offs and reducing implementation rework by 50%." |
| `9612468c-…` | "Identified and resolved stability issues, leading to a 25% reduction in production crashes and improved error observability across critical user journeys" |

Running `validateDocument` with exactly those two facts returns:

```
{ ok: false, reason: "unsupported_claim",
  claim: "I work well in remote teams. I acted as the main frontend partner to product, backend and testing teams and cut implementation rework by 50%. At another company, I cut production crashes by 25%.",
  unsupported: ["remote"] }
```

Against the union of every approved fact the result is the same single token: `remote`.
Deleting only the sentence "I work well in remote teams. " makes the identical paragraph valid.
So the guardrail was right and the message was not: the user is shown a 45-word paragraph and
no indication that one word ("remote") was the problem.

## Current behaviour, by file

| Fact | Where |
|---|---|
| `validateDocument` returns `{ reason, claim, unsupported }`. Five reasons: `unsupported_claim`, `unknown_fact`, `no_fact`, `contact_detail`, `names_target`. | `apps/api/src/documents/document-claims.ts` |
| `unsupported` is the words/numbers no cited fact supports for `unsupported_claim`/`no_fact`; the out-of-order numbers for the CR4-01 number-order failure; `[]` for `contact_detail`, `names_target` and `unknown_fact`. | `document-claims.ts` `checkLine` |
| Only `validation.claim` is persisted; `reason` and `unsupported` are dropped. | `apps/api/src/documents/documents.service.ts` lines 215 to 220 |
| `markBlocked(id, version, kind, claim, at)` writes `blocked_document` and `blocked_claim`. No columns for reason or unsupported. | `apps/api/src/documents/documents.repository.ts` line 231; migration `0005-applications-documents.ts` line 34 |
| The contract exposes `blockedDocument` and `blockedClaim` only. | `packages/contracts/src/documents.ts` `applicationSummarySchema` |
| The web maps the body to `{ document, claim }` and renders C-DOC-3 with the optional line `Claim: "{claim}"`. | `apps/web/src/entities/application/api/application-repository.ts` line 71; `apps/web/src/entities/application/model/copy.ts` lines 18 to 24; `apps/web/src/pages/application-detail/ui/application-detail-page.tsx` lines 212 to 216 |
| C-DOC-3 copy is specified as title, text and the optional claim line only. | `epics/active/EPIC-0001-job-application-assistant/design-spec.r4.md` line 1025 |

All five reasons currently share the one C-DOC-3 sentence, which is only accurate for
`unsupported_claim` and `no_fact`. That is in scope for this epic: the copy has to key off the
reason, or the new line will lie for `contact_detail` (SEC-401) and `names_target` (SEC-403 r2).

## Scope the owner approved

- Show which word or number failed, and say so per reason.
- Persist what is needed to show it, backwards compatibly.
- Existing Applications in `documents_blocked` keep working (no reason stored, old rows).
- No change to the validator's decisions. It must not become more or less strict.

## Out of scope

- Letting the Candidate edit a document or the claim in place.
- Auto-repairing or auto-regenerating after a block.
- Changing which facts are approved, or the Career Profile UI.
- Merge, deployment, or a release verdict.

## Enabled roles and model mapping

`AGENTS.md` role activation policy: default pipeline. Fast-lane decisions:

- **Copywriter: runs.** The change adds user-visible strings (new blocked-alert lines).
- **SEO: skipped.** No public route, rendering, metadata or crawl configuration changes; `/applications/:id` is behind auth and its route is unchanged. Re-raise as `BLOCKER[seo]` if that stops being true.
- Disabled by default and not requested: Growth, Data Analyst, Pentester, Release Manager. No release verdict is produced.

| Step | Role | Model |
|---|---|---|
| 1 | Product Manager | opus |
| 2 | Gherkin Spec Writer | opus |
| 3a | Architect | opus |
| 3b | Product Designer (spec, then review) | opus |
| 3c | Copywriter | sonnet |
| 3d/3e | SEO | skipped (no trigger) |
| 4 | API contract (Backend, contract mode) | opus |
| 5a | Backend implementation | sonnet |
| 5b | Frontend implementation + Designer preview | sonnet |
| 5c | DevOps | sonnet |
| 5d | Security threat model | opus |
| 5e | QA test authoring | sonnet |
| 6a | QA gate (fresh session) | opus |
| 7 | Security candidate review | opus |
| 8 | Fresh independent code review | opus |

Deviations recorded, per `AGENTS.md`:

- Implementers run in the shared checkout rather than isolated worktrees, because the contract,
  the schema and the two apps are disjoint file sets and the owner's checkout has uncommitted
  work that worktrees would not carry.
- The factory controller (`factory/cli.mjs`) is not driving this run. The owner asked for the
  role pipeline; no run record was pinned. Merge and deployment remain unauthorised.

## Cost reporting (reporting_only, per AGENTS.md)

- Mode: `reporting_only`.
- Monetary estimate: **Estimate unavailable.** Reason: the Claude provider instance exposes no
  per-model pricing, so no defensible dollar range exists. Token estimates below are the report.
- Whole-feature token estimate: **350k to 550k** across planning (PM, Gherkin, Architect,
  Designer, contract), implementation (Backend, Frontend, DevOps, QA authoring), and gates
  (QA gate, Designer review, Security threat model and review, independent code review),
  including one expected repair wave. Uncertainty is high: the backend implementation and the
  QA gate dominate and depend on how much of the blocked-alert surface the tests already cover.
- No tier downgrade, skipped gate or permission change follows from this estimate.
