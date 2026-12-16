# EPIC-0012 Tailoring rules: design decisions (r1)

## Changes in r1

Cause: the owner reported on 2026-12-02 that every application note and resume summary led
with the same two facts, "shared component patterns ... 20%" and "mentored 3 engineers",
whatever the posting asked for. Approved Career Profile version 3 was in force, so the facts
were current and the prompt was the cause. Every v1 decision stands; this revision changes
only how a fact is chosen, never which facts may be claimed.

| Where | v1 | r1 |
|---|---|---|
| `emphasisThemes` | Three regex themes over the profile. Every supported theme reached every prompt | A theme reaches the prompt only when this posting asks for it as well. No posting text keeps the old behaviour |
| Documents system prompt | "Emphasise only the themes listed in `<emphasis>`" | Adds that a theme is listed only for this posting, and that every summary line cites a fact from `<ats_keywords>` or `<emphasis>` while each role's first bullet answers a posting requirement |
| Outreach prompt | `<emphasis>` was sent but never explained; no posting keywords | `<posting_keywords>` block (AC 2.2 already allowed it) and a rule that the first statement says why the role's work interests the Candidate, the rest show what they bring, and every statement answers a posting requirement (FEAT-0014 architecture r2) |

## D27: the posting gates a theme

`emphasisThemes(sections, postingText = "")` keeps the three themes and gives each a second
pattern, read against the posting. A theme is returned only when a fact supports it and the
posting asks for it. With no posting text there is nothing to match, so every supported theme
is kept, as before.

Evidence: Triad's posting asks for data modelling, APIs, security, CI/CD and design systems,
and says nothing about mentoring. Before r1 the resume summary and the application note both
led with mentoring, because the profile matches the mentoring theme. After r1 the mentoring
theme is absent for that posting, and the posting's own keywords are in the prompt.

## D28: posting keywords select the facts, both flows

`keywordsStatedBy` in `ats/ats-score.ts` maps each posting keyword to the facts that state it
(at most three), using the same matching as the ATS score. `DocumentsService` and
`OutreachService` both call it, so a note and a resume for the same job select from the same
requirements. Before r1 the documents flow built this list inline and the outreach flow had
no equivalent; its only steer was the profile-wide `<emphasis>`.

## Tests

- `ats-score.spec.ts`: keyword to facts, the ATS matching rules, and an empty result.
- `document-generation.spec.ts`: a theme the posting does not ask for is left out, the one it
  asks for is kept, no posting text keeps every supported theme, and the system prompt says
  the posting leads.
- `outreach.service.spec.ts`: the `<posting_keywords>` block holds the keywords the profile
  states and leaves out the posting's other keywords.
- `outreach-gate.spec.ts`: the prompt block order with the new block.

## Residual risk

A posting that asks for all three themes leaves the old latitude, and a fact can still be the
right answer for two different jobs. The keyword rule and the "different keywords" instruction
reduce that, but the model may still lead with a repeated fact when it is the best match. A
further step would be to pass the previous application's leading facts and forbid a repeat,
which this revision does not do.
