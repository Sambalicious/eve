# Owner decision: the AI-assisted delivery workflow leads the summary (2026-12-03)

The owner's strongest differentiator is the agentic delivery workflow: designed and deployed in production, about 20 Jira tickets turned into testable product increments, with AI-assisted product development, security audit and QA. The generated summaries kept leading with CI/CD setup instead, which is supporting evidence, not the headline.

Decision:

- A fact that describes designing or shipping an AI-assisted or agentic delivery workflow outranks CI/CD setup, deployment plumbing and any single performance metric. It goes in the first summary line, with its scope and result.
- The summary never opens with CI/CD setup or zero-downtime deployment when such a fact exists.
- The workflow is called AI-assisted product development when that is what the facts describe, not "AI-assisted frontend and backend development".
- In an experience bullet, the same fact reads AI-assisted product development instead of listing frontend and backend.
- The cover letter uses the workflow as its main evidence paragraph, ahead of CI/CD or a single metric.
- The truth guard is unchanged: the summary still cites the facts, and every number still comes from them.

Implemented in `generationSystemPrompt` (`apps/api/src/documents/document-generation.ts`). Pinned by `document-generation.spec.ts` ("leads with the AI-assisted delivery workflow").
