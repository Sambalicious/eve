# Owner decision: cover-letter depth bar (2026-12-03)

The owner showed the letter they want Eve to write (Cleanview, Senior Product Engineer): about 400 words, four to six body paragraphs, one argument that moves from why the work matters, through the hardest relevant problem and the decisions made, to what they would bring. It is detailed without reading like a second resume.

Decision:

- The cover letter is an argument, not a fact dump. Facts may appear in both documents, but never in the same words. The letter says what a fact shows about how the Candidate works: the scope they owned, the decision or trade-off they made, how they worked with product, backend or QA, and what changed.
- Do not list the stack or the tools again. Name a technology only when the sentence needs it.
- A number appears only where it carries the point, once.
- Body target: 4 to 6 paragraphs, about 350 to 500 words. The existing schema already allows 6 paragraphs of up to 600 characters each, so no contract change.
- Shape: why this role's work matters and what the Candidate has done like it; the hardest relevant problem in one or two paragraphs; then what the Candidate would bring. Do not walk through every role.
- The backend still writes the greeting, the opening sentence that names the role and employer, the closing sentence and the sign-off. The Employer-name rule in the body is unchanged.
- The truth guard is unchanged: every sentence still cites its facts, every name and number still comes from them, and the meaning check still runs.

Implemented in `generationSystemPrompt` (`apps/api/src/documents/document-generation.ts`). Pinned by `document-generation.spec.ts` ("owner bar").
