# Running an epic

Procedure for the orchestrator. Reached from `AGENTS.md`, which carries only the pointers and the
policies that must never be missed.

## Pipeline

The diagram and the step numbering live in [pipeline.md](pipeline.md). This file carries the rules
that sit around it; the pipeline file carries the shape.

## Pipeline steps

### Bounded implementation runs

For an explicitly requested implementation or repair run, use
`.agents/skills/factory-loop/SKILL.md` and the local `factory/cli.mjs` controller.
Route findings at every stage. Keep one persistent run, at most three global repair
waves, and independent verification. The controller records local attestations; the
caller owns authorized execution and trustworthy evidence. The controller does not
launch agents.

Triage uses `.agents/skills/triage/SKILL.md`. Bugs may proceed with an approved bug
brief plus the existing relevant architecture, design, contracts, and full regression
scenarios. Features need discovery and an approved PRD. The bug route replaces the
new-PRD requirement only for bounded runs. Code review uses
`.agents/skills/code-review/SKILL.md` in a fresh reviewer context. No verdict
authorizes merge, deployment, or changes to the factory's own rules.

The default feature pipeline diagram is in `.agents/reference/pipeline.md`. Opt-in
branches follow the same rules; Instructions steps 4, 7, and 8 place them.

### Fast lane for small fixes

A change may use the fast lane only when all of these hold:

- It is a one-line change to user-visible text, or a change that only adds or edits one test.
- It touches no contract, schema, Gherkin scenario, auth, data access, configuration, dependency, or shared module.
- It changes no layout or rendered structure.
- The author, the QA check, and the reviewer are different sessions.

Fast-lane steps:

1. The author runs the affected tests and the fast checks, and names the test files they cover.
2. The lead reads the full diff.
3. A scoped QA check runs the affected tests and their suite.
4. One fresh independent review (`.agents/skills/code-review/SKILL.md`) reads the diff and the QA output.

Skipped in the fast lane: the full QA gate session, Security candidate review, and Designer review. The controller's required QA and review tasks still apply, scoped to the change.

Escalate to the full lane when a condition fails, a check fails, or a finding reaches beyond the stated scope. Record the reason. Record `lane: fast` or `lane: full` in the handoff.

## Instructions

1. Start with the raw idea. Pass it to the Product Manager first. Do not skip this step — every downstream agent depends on the PRD.
2. Once the PRD is ready, run steps [2] (Gherkin), [3a] (Architect), and [3b] (Designer) in parallel. Each takes only the PRD. Apply the fast-lane triggers once [3a] and [3b] are complete. Step [3c] (Copywriter) starts once [2] and [3b] are complete. Step [3d] (SEO crawl pass) starts once [3a] and [3b] are complete, in parallel with Copywriter. Step [3e] (SEO metadata pass) starts once [3c] and [3d] are complete. Steps [3c]–[3e] run in parallel with step [4]. Copy-driven Gherkin changes go through the Revision loop, not direct edits.
3. Step [4] (API contract) cannot start until steps [2], [3a], and [3b] are complete. The Backend Engineer runs in contract mode: it publishes the complete API contract handoff and the Gherkin responsibility map, and stops before implementation. The contract has one writer; later changes to it are `contract` findings routed through the Revision loop.
4. Once the contract is complete, start steps [5a]–[5e] in parallel, each in its own isolated workspace:
   - [5a] Backend Engineer implements the contract with tests.
   - [5b] Frontend Engineer builds against MSW handlers derived from the contract, then switches to the real backend at integration. It also needs the design spec, Gherkin, the copy deck and SEO metadata pass when those roles run, and waits for them only before using them. Once screens render against the mocks, it shares a preview URL and the orchestrator dispatches the Designer in preview mode (see Designer preview below).
   - [5c] DevOps produces infrastructure and CI/CD from the architecture, contract, and SEO crawl pass.
   - [5d] Security writes the design-time threat model from the architecture and contract.
   - [5e] A QA session writes the independent tests from the Gherkin files and contract: Playwright journeys, API integration tests, and fixtures. It writes test files only, never product code. This QA session cannot run the [6a] gate; a different QA session does.
     Only when explicitly requested, Data Analyst and Growth also start here. Data Analyst needs the PRD and contract. Growth needs the PRD, architecture, design spec, and contract.
5. Each implementer runs its fast checks (format, lint, type check, affected unit tests) and the authored [5e] specs that cover its changes against the real app before handing off. The QA gate then adds only the gaps. A failing fast check or spec is fixed by its author before handoff, not routed as a repair wave.
6. After [5a]–[5e] settle, one integration owner publishes the combined candidate. A Frontend/Backend mismatch with the contract is a `contract` or `code` finding against its owner. Then run [6a] (QA gate) and, for UI-changing work, [6b] (Designer review) in parallel. The QA gate runs the [5e] tests and the existing suites on the candidate and adds tests only for gaps. Designer review is mandatory for UI changes and covers screens and states that changed since the preview, plus any the preview did not see: it views the rendered screens with Playwright MCP at 375px and 1280px and saves `design-review.md`. Its `BLOCKER[frontend-engineer]`, `BLOCKER[copywriter]`, and `BLOCKER[designer]` findings route through the Revision loop like any other blocker.
7. After QA, run [7] (Security candidate review) and [8] in parallel: dispatch a fresh independent reviewer for [8]. Security checks the actual candidate, DevOps config, and QA evidence against its threat model. The reviewer uses `.agents/skills/code-review/SKILL.md` with the actual candidate, approved requirements, complete contracts/Gherkin, repository rules, and current QA evidence. Both are required gates; the implementer cannot act as either. Security and code review use different sessions, and the Security session that wrote the threat model cannot give the candidate verdict. Only when explicitly requested, Pentester runs after Security against an authorized, isolated test deployment of the candidate. Pass it the written authorization, target, security review, API contract handoff, Gherkin, frontend spec, and synthetic accounts. Missing authorization or a production target blocks Pentester, not the rest of the run. When Pentester is enabled, the code reviewer also waits for the pentest report.
8. Finish with verification and review results and any unresolved blockers. Only when explicitly requested, invoke Release Manager after all enabled outputs and required gates, including independent code review, are ready. Pass those outputs and the role selection. Unrequested Growth, Data, and Pentest assessments are not required inputs unless an approved check requires them. Route blockers from any stage through the Revision loop, capped at 3 global revision rounds.

### Designer preview

Preview is in-task feedback for Frontend, not a gate. The Designer views the
mock-backed screens with Playwright MCP at 375px and 1280px against the design
spec, copy deck, and `DESIGN.md`, and returns findings straight to the Frontend
session. Frontend fixes them before handoff, so they do not open a repair wave. Spec
gaps found in preview are `BLOCKER[designer]` and copy gaps are `BLOCKER[copywriter]`,
routed as usual. Preview does not replace [6b] on the real candidate.

## Handoff rules

- Every agent ends with a **TL;DR** section. When passing context to a downstream agent, pass the TL;DR plus any section that agent specifically needs — not the full output of every upstream agent.
- The **API contract handoff** from step [4] is a self-contained document. Pass it unchanged to the Backend implementation, Frontend, DevOps, and Security tasks — do not summarise it. Frontend derives its MSW handlers from it rather than writing response shapes by hand.
- The **Gherkin `.feature` files** are passed whole to Backend Engineer, Frontend Engineer, and QA. Do not summarise them.
- **Context budget.** Give each role its role file, the inputs it consumes, and only
  the `AGENTS.md` sections it needs (usually the role activation and cost reporting
  policies). Do not pass the whole orchestrator or other roles' files. Roles load
  skills when their trigger applies, not up front.
- **Epic digest.** Each epic folder carries a `CURRENT.md` (about 2.5K tokens): the
  latest revision of every artifact, key decisions, and a heading index with line
  numbers. Roles read it first and open only the section a task needs, using
  offset and limit. Older `.rN` files are superseded; open one only when a task
  names it. Verify the digest's latest-file paths with `ls` before relying on them.
  Refresh it with a lead-tier task after the PRD, architecture, design spec, and API
  contract land and after each revision round. Moving or deleting revision files is
  off limits: run records pin their paths.
- **Whole versus slice.** The API contract and Gherkin files are passed whole to
  Backend, Frontend, and QA, as stated above. Security, DevOps, Copywriter, SEO,
  Designer, and fresh code review get the TL;DR plus the digest-indexed sections
  their task touches, and name any section they skipped.
- **Reuse the builder.** Repairs for a Backend or Frontend finding go to the
  existing builder session with SendMessage, carrying the finding and nothing else.
  Start a fresh builder only when its context is unusable or the independence rule
  requires one (QA, Security, and code review never reuse the author's session).
- **Cache-friendly prompt order.** Order each role prompt from most stable to least:
  role file, then repository rules and policies, then approved run artifacts, then
  the task-specific assignment and latest findings. Keep the stable prefix
  byte-identical across retries, rechecks, and repair waves so provider prompt caches
  can reuse it.
- If any agent flags a **blocker** (a gap, conflict, or unresolved question), tag it with the responsible agent using the format `BLOCKER[agent-name]: description`. Stop that branch and resolve it through the Revision loop before passing downstream. Do not pass a broken handoff.

## Revision loop

Any stage with blockers lists each one in a **Blockers** section, tagged to its owner: `BLOCKER[backend-engineer]: description`.

To resolve a round:

1. Group blockers by owner. Send each owner its blockers, its original output (TL;DR and relevant sections), and the stage's evidence. If the owner is disabled, ask the user for a decision. Never activate the owner or waive the blocker.
2. Re-run the affected owners. Save revised output as `<file>.rN.md`, where N is the round.
3. Re-run every enabled downstream consumer in dependency order, with the same suffix.
4. Re-run the affected gates: QA, Designer review (UI changes only), Security, Pentester (when enabled), fresh review, and Release Manager (when enabled, as `release-report.rN.md`).
   - Keep each wave small. QA reruns the affected Gherkin scenarios and the regression safety net, and states its selection. A full run is required when the repair touches shared code, contracts, schemas, or configuration. Designer review reruns only when rendered UI changes. Security checks the changed candidate against its existing threat model. No selection waives a required gate on the changed candidate.
5. Repeat until required gates pass and blockers are resolved, up to 3 rounds. Report `VERIFIED` without a release assessment. Report a release verdict only when one ran.

If 3 rounds end with blockers left, stop and surface them to the user.

**Downstream reruns:** every consumed artifact is a task dependency. A changed artifact invalidates its producer and every transitive consumer, which rerun in dependency order. This includes Copywriter and SEO, and Growth, Data Analyst, and Pentester only when enabled. A candidate change invalidates candidate-specific verification, review, and release evidence. Keep unaffected artifacts explicitly: filenames never prove freshness. The controller computes this closure.

**Re-run prompt:** `.agents/reference/revision-prompt.md`.

## Artifacts live in the epic, not in a worktree

Every review writes under `epics/active/<EPIC>/reviews/` inside the branch that will ship:
`design-review.md`, `security-review.md`, `code-review.md`, `test-plan.md`.
The tree in [output-files.md](output-files.md) shows the same folder. Screenshots and captured
reports go beside them in the same folder, named for the state they show. A review written into a
throwaway worktree is evidence that disappears with `worktree remove`, which happened on EPIC-0014:
the security re-check and 58 screenshots existed only there.

## Dispatch in the background

Long roles run in the background and are reported from the completion notice. A foreground dispatch
is cancelled by the next message from the owner; six runs died that way in EPIC-0014. Short,
mechanical dispatches may stay in the foreground.

## Invoking the full pipeline

Prompt to run the complete pipeline with enabled defaults:

```
I have a product idea. Run the full startup team pipeline on it.

Idea: [your idea here]

Steps:
1. Derive the next EPIC-XXXX ID from epics/active/ and epics/completed/, plus a 2–4 word slug. Create epics/active/EPIC-XXXX-slug/.
2. Follow AGENTS.md Instructions steps 1–8 in order, using the enabled defaults. The pipeline diagram is in .agents/reference/pipeline.md.
3. Invoke the Copywriter and the SEO Specialist only when their fast-lane triggers apply.
4. Route blockers through bounded repairs and report verification results and remaining blockers, not release approval.

Use AGENTS.md role defaults. Save enabled agents' outputs under epics/active/EPIC-XXXX-slug/ and give me the verification summary.
```

To enable one role, add an explicit request such as: "Also run Growth to produce
a go-to-market plan. Keep Data Analyst and Release Manager disabled." For a
pentest, include the authorization and target: "Also run Pentester against
https://staging.example.com, authorized techniques: [...], window: [...]."

## Output files

The output folder layout is in `.agents/reference/output-files.md`.

Create only enabled outputs and needed revisions. QA, Security, and independent
code-review reports supply the default verification evidence. `release-report.md`
is a go/no-go summary only when Release Manager ran; its absence is not approval.
Reference ideas by their ID (e.g. "continue EPIC-0002") to resume or hand off work.
