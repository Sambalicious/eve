# Owner decision: no frontend positioning in summaries and letters (2026-12-03)

The owner no longer targets frontend-specific roles and does not want the generated documents to introduce them as a frontend engineer. Their real titles stay: the Career Profile facts say "Senior Frontend Engineer" and "Frontend Team Lead", and a resume heading must state a title as its fact states it.

Decision:

- The resume summary never writes frontend, front-end or front end, and never introduces the Candidate as a frontend engineer, developer, lead or specialist. It describes the product and engineering scope the facts show: what the Candidate builds, owns and ships, and for whom.
- The cover letter body follows the same rule. When a cited fact uses the word, the letter writes the concrete work the fact names (the product surface, performance, UI patterns, the teams worked with) instead of the label.
- Experience headings keep their real titles. Skills and experience bullets are out of scope for this rule; they still state what the facts state.
- The backend's opening sentence still names the posting's role, so a posting that is itself frontend still gets its own title there.
- The truth guard is unchanged: reworded lines still cite their facts, and names and numbers still come from them.

Implemented in `generationSystemPrompt` and enforced after generation by `withoutFrontendPositioning` (`apps/api/src/documents/document-generation.ts`): the summary and letter body are stripped of the label and its connector ("frontend and backend" reads "backend"), so a model that ignores the prompt cannot put it back. Pinned by `document-generation.spec.ts` ("keeps frontend out" and "withoutFrontendPositioning").
