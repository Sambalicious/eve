# Owner decision: outreach depth bar (2026-12-03)

The cover letter bar (FEAT-0012 `owner-decision-cover-letter-bar.md`) applies to Outreach messages at their own scale. A note is short, so it carries one argument, not a tour of the resume.

Decision:

- The message argues, the resume lists. A fact may appear in both, but never in the same words: the note says what the fact shows about how the Candidate works (the scope they owned, the decision or trade-off they made, how they worked with other teams, what changed).
- Do not list the stack or the tools. Name a technology only when the sentence needs it.
- A number appears only where it carries the point, once.
- The shape stays as D5/D7: why this role's work interests the Candidate, one or two statements on what they bring, then one ask. The 2 to 4 sentence count, the per-kind character budgets, the truth guard, the judge and every "never write" rule are unchanged.
- The first statement leads with the strongest differentiator when the facts hold one: a software-factory or agentic-delivery fact outranks a shared UI patterns metric, CI/CD setup and any single number, even when another fact matches the posting's keywords more closely, and even when that fact is not in `<posting_keywords>`. See `owner-decision-outreach-lead-fact.md`.
- The referral ask says plainly that a no is fine, and says "referring me for {role_phrase} at {company_phrase}", never "about".
- Existing stored notes keep their text until the Candidate regenerates them.

Implemented in `OUTREACH_SYSTEM_PROMPT` (`apps/api/src/outreach/outreach.service.ts`). Pinned by `outreach-gate.spec.ts` ("owner bar").
