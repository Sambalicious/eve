# EPIC-0014 Outreach messages: architecture (r2)

## Changes in r2

Cause: the owner reported on 2026-12-02 that application notes repeated the same two facts
from application to application while the posting changed, and asked that a note say why the
role's work interests them and what they bring. Approved Career Profile version 3 was in force,
so the facts were current and the write prompt was the cause: `<emphasis>` was built from the
profile alone and was never explained to the model, and the posting keywords that AC 2.2 allows
were not sent.

| Where | v1 and r1 | r2 |
|---|---|---|
| D7 write prompt | `<career_profile>`, `<emphasis>`, `<target>`, `<kind>`, `<budget>`, `<posting>` | Adds `<posting_keywords>` between `<emphasis>` and `<target>` |
| D7 system text | One or two statements that show the work the role needs | The first statement says why this role's work interests the Candidate, naming work a fact in `<posting_keywords>` states; the rest show what the Candidate brings. Every statement answers a posting requirement and covers different keywords rather than repeating one fact |
| D7 judge | An added claim about the Candidate is refused | A statement that says the Candidate wants to keep doing the work its cited facts describe is supported when every skill, tool, number and result comes from those facts. A claim of fit or company praise is still refused |
| Shared emphasis | `emphasisThemes(sections)` over the profile | `emphasisThemes(sections, postingText)` keeps a theme only when the posting asks for it. Documents use the same function (EPIC-0012 D27) |

No contract, route, table or column changes.

## Write prompt (r2)

The block order is:

```
<career_profile>
<emphasis>
<posting_keywords>
<target>
<kind>
<budget>
<posting>
```

`<posting_keywords>` holds the posting's keywords that the profile states, each with the ids
of up to three facts that state it. `OutreachService` builds it with
`keywordsStatedBy(atsKeywords(...), aliased facts)` from `ats/ats-score.ts`, the same helper
the documents flow uses. An empty list leaves an empty block, which tells the model the profile
states none of the posting's keywords; the statements then fall back to the best facts for the
work.

The first statement is the "why this role" sentence. It is still a statement: it cites facts
and passes the same claim check. What r2 adds is the model instruction to name work those facts
state and say the Candidate wants to keep doing it, plus one judge line that accepts that
desire when every skill, tool, number and result in the line comes from the cited facts. The
judge still refuses a claim of fit, praise of the company, or work the facts do not state.

The block carries no data AC 2.2 excludes. Keywords come from the posting row
(`technologies`, `ats_skills`); fact ids are the aliases already in `<career_profile>`.

## Tests

- `outreach.service.spec.ts`: the block holds React and TypeScript with fact `F1`, and leaves
  out the posting's Kubernetes and design systems because no fact states them. The write prompt
  asks for the why statement first, and the judge prompt says a desire for the work its facts
  describe is supported.
- `outreach-gate.spec.ts`: the block order above.
- `document-generation.spec.ts` and `ats-score.spec.ts`: the shared selection, in EPIC-0012 r1.

## Residual risk

The why statement is a preference. The model writes it from the posting's work and the cited
facts, and the judge accepts the desire itself, so Eve states a preference the Candidate did not
write. The owner chose this shape on 2026-12-02; it stays bounded to work the cited facts state,
and it never claims a fit, praise or a skill the facts lack.

A posting whose keywords the profile states in many facts still leaves the choice to the
model. The rule names different keywords, but a repeated fact that is genuinely the best match
for two postings is not blocked in code. Blocking it would need the previous application's
leading facts in the prompt, which this revision does not add.
