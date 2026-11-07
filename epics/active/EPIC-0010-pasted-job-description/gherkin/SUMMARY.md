# EPIC-0010 Gherkin summary

Source: `../prd.md` (commit 721fe910) and the owner decisions on OQ-1 to OQ-7 in `.runs/epic-0010/scope.md`
(all PRD recommended defaults). Messages the Copywriter has yet to write are named by meaning; QA asserts the
copy deck text. Error codes not yet in the contract are named by meaning ("refused as a description too long").

## Files

| File | Key | Area | Scenarios | @manual |
|---|---|---|---|---|
| `paste-description.feature` | PD | PD-1: the description field, link-only unchanged, size bounds, Job title and Company, link validation, no fetch, plain text and no logs | 32 | 0 |
| `pasted-description-evaluation.feature` | EV | PD-2: origin, existing evaluation, unsupported skip, decision display, no hiding (OQ-5), Candidate-only | 22 | 0 |
| `pasted-description-documents.feature` | DOC | PD-3: create after evaluation, PDF and DOCX, truthfulness, ATS score card, determinism | 20 | 0 |
| `manual-only.feature` | MO | PD-4: never queued, claimed, sampled or submitted; cap and Activation Gate; warning; marks; duplicate rule | 18 | 0 |
| `re-paste-and-duplicates.feature` | RP | PD-5: readable ATS link precedence and lookup-failure fallback (OQ-3), re-paste (a) to (d) (OQ-4), concurrency | 25 | 1 |
| `pasted-description-safety.feature` | SAFE | PD-6: prompt injection, spend ledger and ceiling, cost and global pause, invitee guard, retention lifecycle (r1), email | 24 | 0 |
| **Total** | | | **141** | **1** |

Scenario Outlines count once; their Examples rows are extra cases.

## Acceptance criterion to scenario map

Entries are `KEY:line` of the `Scenario` or `Scenario Outline` line.

| AC | Scenarios | Where |
|---|---|---|
| PD-1.1 | 6 | PD:44, PD:58, PD:73, PD:81, PD:338, PD:345 |
| PD-1.2 | 5 | PD:91, PD:99, PD:105, PD:112, PD:124 |
| PD-1.3 | 6 | PD:133, PD:146, PD:161, PD:167, PD:175, PD:181 |
| PD-1.4 | 7 | PD:191, PD:205, PD:211, PD:217, PD:222, PD:227, RP:113 |
| PD-1.5 | 2 | PD:238, PD:252 |
| PD-1.6 | 3 | PD:262, PD:271, PD:284 |
| PD-1.7 | 4 | PD:301, PD:315, PD:321, PD:329 |
| PD-2.1 | 4 | EV:28, EV:34, EV:39, EV:47 |
| PD-2.2 | 5 | EV:57, EV:66, EV:74, EV:81, EV:89 |
| PD-2.3 | 2 | EV:101, EV:115 |
| PD-2.4 | 2 | EV:125, EV:139 |
| PD-2.5 | 5 | EV:149, EV:162, EV:174, EV:182, EV:188 |
| PD-2.6 | 5 | EV:198, EV:207, EV:214, EV:221, RP:240 |
| PD-3.1 | 5 | DOC:25, DOC:44, DOC:59, DOC:65, DOC:202 |
| PD-3.2 | 5 | DOC:76, DOC:85, DOC:98, DOC:105, DOC:210 |
| PD-3.3 | 4 | DOC:116, DOC:122, DOC:130, DOC:136 |
| PD-3.4 | 4 | DOC:146, DOC:155, DOC:163, DOC:175 |
| PD-3.5 | 2 | DOC:186, DOC:193 |
| PD-4.1 | 6 | MO:29, MO:46, MO:60, MO:75, MO:83, MO:207 |
| PD-4.2 | 3 | MO:95, MO:103, MO:111 |
| PD-4.3 | 5 | MO:123, MO:138, MO:147, MO:153, MO:160 |
| PD-4.4 | 2 | MO:170, MO:182 |
| PD-4.5 | 3 | MO:192, MO:199, DOC:202 |
| PD-5.1 | 8 | RP:46, RP:63, RP:72, RP:80, RP:88, RP:96, RP:113, RP:120 |
| PD-5.2 | 6 | RP:130, RP:139, RP:148, RP:156, RP:164, RP:172 |
| PD-5.3 | 2 | RP:182, RP:194 |
| PD-5.4 | 5 | RP:205, RP:214, RP:221, RP:234, RP:240 |
| PD-5.5 | 4 | RP:252, RP:260, RP:267, RP:274 |
| PD-6.1 | 7 | SAFE:29, SAFE:46, SAFE:55, SAFE:65, SAFE:74, SAFE:84, SAFE:92 |
| PD-6.2 | 4 | SAFE:111, SAFE:121, SAFE:131, SAFE:142 |
| PD-6.3 | 5 | SAFE:157, SAFE:166, SAFE:174, SAFE:181, SAFE:188 |
| PD-6.4 | 4 | SAFE:200, SAFE:210, SAFE:218, SAFE:225 |
| PD-6.5 | 4 | SAFE:236, SAFE:244, SAFE:254, SAFE:268 |

Every acceptance criterion PD-1.1 to PD-6.5 has at least one scenario. Gaps: none.

## Required sad paths (task checklist)

| Sad path | Where |
|---|---|
| Size bounds (199, 200, 30,000, 30,001, whitespace padding, no truncation, client bypass) | PD:133, PD:146, PD:161, PD:167, PD:175, PD:181 |
| Missing Job title or Company | PD:191, PD:205, RP:113 |
| Re-paste (a) attach, (b) replace, (c) refused once applied, (d) description-only match | RP:130, RP:139, RP:148, RP:182, RP:194, RP:205, RP:214, RP:221 |
| Readable ATS link precedence and lookup-failure fallback | RP:46, RP:63, RP:72, RP:80, RP:96, RP:113, RP:120 |
| Ineligible warning, no confirmation | MO:123, MO:138, MO:147, MO:153 |
| Never auto-submitted, queued, sampled or counted | MO:29, MO:46, MO:60, MO:75, MO:83, MO:95, MO:103, MO:111 |
| Global pause | SAFE:181, SAFE:188 |
| Cost pause (Candidate and global) and ceiling | SAFE:131, SAFE:142, SAFE:157, SAFE:166, SAFE:174 |
| Invitee and authorization | SAFE:200, SAFE:210, SAFE:218, EV:198, EV:207, EV:221, DOC:210, MO:207, PD:338, PD:345 |
| Prompt-injection text | SAFE:29, SAFE:46, SAFE:55, SAFE:65, SAFE:74, SAFE:84, SAFE:92, DOC:136 |
| LinkedIn and Google never requested | PD:262, PD:271 |

## Interpretations (tagged `@interpretation`; the Architect confirms or changes them in the contract)

- I-1 (PD:99): a blank or whitespace-only description field is a link-only paste; the web form sends no
  description. The API refuses a description that is present but under 200 characters after trimming.
- I-2 (PD:222): Job title and Company are cleaned with `cleanPostingName`; empty after cleaning counts as
  missing. Over-length handling is open (see blocker below); the scenario asserts only that nothing over
  200 characters is stored.
- I-3 (RP:214): "normalised text" for OQ-4 (d) is at least trimmed with whitespace runs collapsed, case kept.
- I-4 (RP:156): a known ATS link whose posting already holds the employer's text keeps it; the description is
  not stored and no lookup is made (OQ-3 applied to a known link).
- I-5 (RP:182): a re-paste refused under PD-5.3 stores nothing and links to the existing Application.
- I-6 (RP:88, RP:113): Job title and Company are optional with an ATS link; if its lookup fails and either is
  missing, the request is refused and nothing is stored.
- I-7 (MO:199): PD-4.5's "same requisition" for a pasted-description posting with a link means the same
  link for the same Candidate; a description-only posting is its own requisition.

## Blockers and open points

- BLOCKER[product-manager]: OQ-1 requires Job title and Company for description-only pastes and for non-ATS
  links, but does not say what happens when an ATS link is sent with a description and no title or company
  and its lookup fails (OQ-3 fallback). Written as I-6 (refuse, store nothing). Confirm or replace before
  the contract fixes the required fields.
- BLOCKER[architect]: PD-1.4 says names are "bounded like stored posting names", but `cleanPostingName` cuts
  at 200 characters while PD-1.3 forbids cutting the description. The contract must say whether a Job title
  or Company over 200 characters is refused with a named error or cut. PD:222 is neutral until then.
- Architect note (non-blocking): name the exact normalisation for OQ-4 (d) (I-3) and the requisition
  identity of description-only postings (I-7) so PD-4.5 and PD-5.4 tests can be exact.

## Revision r1

Repair wave 2, finding GH-01 (threat model SEC-PD-01, T10-12). Three PD-6.5 scenarios in
`pasted-description-safety.feature` assumed a Job Posting delete route, account deletion and a data export,
none of which exist. They are rewritten to the real lifecycle with no new feature (rule 05): pasted text is
kept while the Candidate holds the posting and is removed through the existing paths exactly like other
posting text; clearing the requisition's minimal record removes the hold and the unheld private row.

| Old (line) | New (line) |
|---|---|
| SAFE:231 "Deleting a pasted-description posting deletes its pasted text" | SAFE:236 "A pasted description is kept while she holds the posting, as other posting text is" |
| SAFE:237 "Account deletion removes pasted descriptions as other posting text" | SAFE:244 "Clearing the requisition's minimal record removes the pasted description" |
| SAFE:243 "A data export includes pasted text as it includes other Job Posting text" | SAFE:254 (Outline) "Pasted text follows the same lifecycle as a pasted link's posting text" |

"Pasted text appears in no email" is unchanged (moved from SAFE:249 to SAFE:268). A five-line r1 note in the
file header shifts every other SAFE scenario down 5 lines; their text is unchanged and the references above
are updated. Scenario count unchanged (141). The architect blocker on retention (threat model) is resolved
for Gherkin under option (a), parity with existing posting text.

## TL;DR

Six feature files, 141 scenarios (1 `@manual`), every PD-x.y mapped. They cover the optional description on
all three paste forms with link-only unchanged; 200 to 30,000-character bounds enforced by the API with no
truncation; typed Job title and Company; link validation and no LinkedIn or Google requests; plain-text
display and no logging; the existing evaluation and generator on pasted text; no EPIC-0006 hiding with a
Pasted mark; documents and the ATS score for any finished decision with a warning and no confirmation;
manual-only enforcement at queue, sample, sample approval and all three submission checks (including
Greenhouse, Lever and Ashby links whose lookup failed); cap and Activation Gate untouched; readable ATS link
precedence and fallback; re-paste rules (a) to (d) and concurrency; prompt injection; spend ledger, ceiling,
cost and global pause; invitee wait; pasted text kept while held and removed when the minimal record is cleared (r1); no email. Two blockers above need answers before the
contract fixes title and company rules.

## Revision r2

QA gate blocker on PD:124 (test-plan.md, `BLOCKER[gherkin]`). CTJ-01 in
`apps/e2e/tests/check-this-job.phase2.spec.ts:48` counts one button in the "Check this job" region; PD:44 now
puts the "Add the job description" toggle there too, so the count is two. Owner decision (2026-11-02): update
the old test. PD:124 (tagged `@r2`) now allows exactly one edit to an existing suite: CTJ-01's region assertion
expects the link submit button plus the toggle. Any other edit to an existing test still fails the scenario.
The toggle stays in the region as PD:44 requires. Line count unchanged, so no scenario moves. Scenario count
unchanged (141).
