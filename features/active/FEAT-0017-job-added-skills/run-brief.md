# FEAT-0017 Job added skills: run brief

## Owner request (verbatim, 2026-11-21)

> My resume may not cover everything that I need for a job there are some experience that I have but
> not listed on the job or are even easy to be picked up. the issue is that each job different I want
> to be able to add the new skills in the job details application itself and I will be able to
> generate the required documents

## Owner decisions (question tool, 2026-11-21)

| ID | Question | Answer |
|---|---|---|
| OD-1 | Where are skills added on a job's detail page stored? | **Job only, plus an optional "also save to Career Profile".** Stored on that Application, frozen once it is sent. A checkbox also adds it to the Career Profile as a draft that goes through the existing approval path. |
| OD-2 | Skills the Candidate could "easily pick up" but has not used | **Only things the Candidate has done.** Added skills are real experience. Nothing aspirational, no "learning X" wording. |
| OD-3 | Do added skills change Match? | **Yes, recompute Match.** Added facts count toward core Match for that Application, which can make a weak-Match posting eligible for automatic submission. |
| OD-4 | Run depth | **Full pipeline**: PRD through QA, Security and independent code review. |

## Rules this feature amends (CONTEXT.md)

- "Career Profile: ... the only source of claims allowed in generated documents." and "Tailored
  Document: ... from the Career Profile only." This feature adds a second, Application-scoped source:
  facts the Candidate types for one Application. They are Candidate-authored (no source quote), like
  edited Career Profile facts today (`sourceQuote: null`). The truth-guard still requires every
  document line to cite a fact; it gains the Application's added facts as citable facts.
- Match is computed from the Career Profile. With OD-3 it is computed from the Career Profile plus
  that Application's added facts. An Override is still never an Activation Gate sample; whether a
  posting whose Match became strong only through added facts may be an Activation Gate sample is a
  PRD question.

## Known code touchpoints (lead read, not exhaustive)

- Validator: `apps/api/src/documents/document-claims.ts` (`facts` must hold the approved version's
  facts only; unknown ids block as `unknown_fact`).
- Generation: `apps/api/src/documents/documents.service.ts` `generate`, `document-generation.ts`
  prompt and aliases `F1..Fn`.
- Blocked alert causes: `apps/api/src/documents/blocked-claim.ts`, FEAT-0009. Its deferred backlog
  item "Add the missing fact from the alert" is a natural entry point (unsupported terms prefill).
- Career Profile contract: `packages/contracts/src/career-profile.ts`.
- Scope reference: `features/active/FEAT-0012-tailoring-rules/scope.md` (a) and (b).

## Factory pin

- `FACTORY_ROOT` = `PROJECT_ROOT` = `/Users/sambalicious/Desktop/codes/job-assistant` (factory checkout).
- HEAD `2873d07b6cb25c610b9a1eae587baede3a634597`, working tree clean at run start.
- `pnpm agents:stale`: current, 0 behind, policy matches origin/main.
- `models.json` worker row (claude-code): `"worker": "opencode-go/deepseek-v4.1-flash"`.

## Roles

Enabled: Product Manager, Spec Writer, Architect, Designer, Copywriter (new UI strings on the job
detail page), Backend (contract then build), Frontend, QA, DevOps, Security, independent code review.
SEO skipped: no public route changes (the job detail page is behind auth). Re-check when the
Architect states `Public routes changed`.
Disabled: Growth, Data Analyst, Pentester, Release Manager. Run ends at `VERIFIED` at best.

## Cost

Mode: `reporting_only`. Estimate unavailable: no attributable per-feature cost data from earlier
runs to base a range on, and the Flash provider's pricing is not recorded in the repo. Actual cost will
be reported from the ledger only where fully attributable.

## Owner decisions, round 2 (2026-11-21, after prd.md)

Owner example of the need: the ATS score card's "Not in your profile" list
(`apps/web/src/components/application-record/ui/ats-score-card.tsx:28`, `ats.gaps`) showed
"Figma, design systems, component library, error boundaries, CI/CD pipelines, frontend testing, server
components, data fetching, wallet integration, transaction signing, design handoff, data-driven
iteration". The owner has used these but never listed them. That list is the primary entry point.

| ID | Question | Answer |
|---|---|---|
| OD-5 | How much must the Candidate say per added skill? | **Tick, optional one-liner.** Ticking a gap term ("I've used it") adds a skill-only fact: it may appear in the resume Skills section and be named in the cover letter, never as an experience bullet. An optional one-liner ("Set up GitHub Actions CI/CD at Acme") is a full added fact usable as an experience bullet. |
| OD-6 | Save to Career Profile | **Checkbox per skill**, off by default (refines OD-1). |
| OD-7 | Weak Match lifted to strong by added facts | **One-tap confirm first** ("submit with your added skills"), then the automatic queue. |
| OD-8 | Activation Gate sample relying on added facts | **Allowed, marked** on the review screen. |
| OD-9 | Where one-liners print | **The Candidate picks a Career Profile role** per one-liner (dropdown); it prints as a bullet under that role. Ticks without a one-liner go to Skills. |
| OD-10 | Remaining PRD recommendations | **Accepted as written**: 10 per Application, 300 chars each; blocked-alert "Add a fact" in scope (term as hint); editable again after an Uncertain Submission is marked "not submitted"; submission email lists added facts used; outreach (FEAT-0014) keeps Career Profile only. |

## Owner decisions, round 3 (2026-11-21, after prd.r1.md)

| ID | Answer |
|---|---|
| OD-11 | Limits: 10 one-liner facts per Application; skill-only ticks bounded by the gap list, safety ceiling 40 (amends OD-10). |
| OD-12 | A skill-only tick backs a core responsibility or mandatory requirement only when that requirement's text names the skill; one-liners count in full; ticks always count toward ATS coverage. |
| OD-13 | A one-liner written for a ticked gap must name that term. |
| OD-14 | The gap list exists only after first generation; accepted, free-entry "Add a fact" covers the rest. |

`prd.r1.md` is the approved PRD with OD-11 to OD-14 applied as its recommendations.
| OD-15 | Claude dispatch cap raised from 8 to 14 for this run only (owner override, 2026-11-21); ledger checks use `--max-claude 14`. Concurrency caps (2 Claude, 1 advisor) unchanged. |

## Owner decisions, round 4 (2026-11-21, after architecture.md and gherkin/)

These bind and override `prd.r1.md` and the gherkin where they differ.

| ID | Answer |
|---|---|
| OD-16 | Architect BLOCKER 1 (PRD 7.9): keep the existing sample rules. Show an "Added skills used" label on any Activation Gate sample whose documents cite added facts; drop "strong only with added facts". |
| OD-17 | Architect BLOCKER 2 (PRD 7.6): for a lifted Override Application, the "Submit with your added skills" tap is the queue tap. No further confirmation step. |
| OD-18 | Architect BLOCKER 3 (PRD 9.3 vs 9.5): added-fact text appears only in the Confirmed Submission email; never in the daily summary, other emails, or logs. |
| OD-19 | Spec Writer assumptions accepted as written (README gap list: AC 7.9, 4.3, 1.2, 6.3, 2.5, 7.6, 9.1), plus: a one-word skill-only term backs a multi-word requirement that contains it (AC 7.2); one-liner Match cover uses the architecture's conservative stem-overlap rule; PRD 6.2's "approved skills fact cannot later be cited by a bullet" clause is dropped. AC 3.3 ("learning platform") and 5.4 are decided by architecture.md. |
