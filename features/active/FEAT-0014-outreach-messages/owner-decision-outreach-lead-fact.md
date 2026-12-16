# Owner decision: outreach leads with the software factory (2026-12-03)

A generated referral request opened with a shared-UI-patterns metric ("shared component patterns and API conventions ... sped up feature delivery by 20%") and never mentioned the software factory. The owner's strongest differentiator is the software factory: PRDs and about 200 Jira tickets turned into testable product increments, AI-assisted product development, security audit and QA, on a virtual machine that runs continuously. A note that omits it sells the wrong work.

Decision:

- The first statement leads with the differentiator when the facts hold one. A fact that describes designing, deploying or leading an AI-assisted or agentic delivery workflow outranks a shared UI patterns or component conventions metric, CI/CD setup and any single performance number.
- The differentiator leads even when another fact matches the posting's keywords more closely, and even when it is not in `<posting_keywords>`. The rest of the message still answers the posting.
- Keep the fact's own terms and its own result, including its number. The work is called AI-assisted product development.
- The shape, sentence count, per-kind character budgets, truth guard, judge and every "never write" rule are unchanged.
- The referral ask says "referring me for {role_phrase} at {company_phrase}" and says plainly that a no is fine.
- Existing stored notes keep their text until the Candidate regenerates them.

The outreach rule that blocked "AI-assisted" as an AI-written-message disclosure was narrowed: "AI-assisted product development" describes the Candidate's work; only a message that says an AI wrote it is blocked.

The prompt rule alone did not hold: one run led with the factory, the next fell back to mentoring after the judge refused the paraphrase. So the lead is enforced in code. `withLeadFact` (`apps/api/src/outreach/outreach-rules.ts`) always builds the first statement from the factory fact's own words, in the first person, and drops any model sentence that cites the same fact so the note does not say it twice. One model statement and the ask follow. A sentence built from the fact cannot be refused for meaning. If the profile holds no such fact, nothing is inserted.

The outreach rule that blocked "AI-assisted" as an AI-written-message disclosure was narrowed: `ai-generated` and `ai-written` still fail; work described as AI-assisted passes.

Implemented in `withLeadFact` and `OUTREACH_SYSTEM_PROMPT`/`KIND_GUIDANCE` (`apps/api/src/outreach/outreach.service.ts`), and in `outreachRuleIn` (`apps/api/src/outreach/outreach-rules.ts`). Pinned by `outreach-rules.spec.ts` ("withLeadFact", "not an AI-written message") and `outreach-gate.spec.ts` ("leads with the software factory", "plain no").
