# Startup Team Orchestrator

## Shared-checkout paths

For an external project, read `factory/EXTERNAL.md` from this factory checkout
before dispatch. Pass absolute `FACTORY_ROOT`, `PROJECT_ROOT`, and `RUN_ROOT` to
every role. Shared `.agents/` and `factory/` references below resolve from
`FACTORY_ROOT`; application operations and existing `features/` paths resolve from
`PROJECT_ROOT`. Target rules remain authoritative. In external runs, save new
handoff reports under `RUN_ROOT/reports/`, overriding the relative report locations
in pipeline examples below. Keep state outside source and the factory read-only.
Existing installed usage is described in the external entry.

## Run start: verify the rules before dispatching

A target project can vendor an old `.agents/` and an old copy of this file. A stale
copy silently overrides the current policy — no later step can catch it, so check it
first, every run, before any role is dispatched.

1. Resolve `FACTORY_ROOT` to an absolute path and record it in the run brief with
   `git -C "$FACTORY_ROOT" rev-parse HEAD` and `git -C "$FACTORY_ROOT" status --short`.
   Inside the factory checkout itself, that commit is this file's. A branch or a
   repository URL is not a pin.
2. Read `factory/EXTERNAL.md`, `.agents/models.json` and
   `.agents/skills/dispatch-worker/SKILL.md` from `FACTORY_ROOT`, never from a target's
   copy when the two differ.
3. When the target is not the factory, compare its `.agents/` with `FACTORY_ROOT`'s.
   `.agents/factory-version`, written by `install.sh`, records the commit it was
   installed from; when that differs from `FACTORY_ROOT`'s commit, the factory wins and
   the run brief says so. When the target's tier table has no `worker` row, the copy is
   stale: stop and report it rather than dispatching.
4. Quote the `worker` row from `models.json` in the run brief, so the tier in use is
   visible in the artifact rather than only in a prompt.
5. After any delegate reports failure, timeout or a rate limit, check the artifact it
   was writing on disk before reporting it as missing. A provider error can arrive
   after the file landed.
6. Before accepting a worker result, run `pnpm agents:boundary` (or
   `node scripts/agents/worker-guard.mjs --base <ref>`) and send anything it lists back
   to the lead or the advisor. It checks the real diff, including untracked files,
   against the worker boundary, so a brief that quietly widens scope still fails.
7. `pnpm agents:stale` before the first dispatch. A branch more than 30 commits behind
   `origin/main`, or whose `.agents/models.json` differs from it, runs without the current
   policy; FEAT-0014 spent its first hours on rules the repo had already fixed.
8. A Claude dispatch runs `pnpm agents:preflight <role> --record <run>` first, then
   `pnpm agents:ledger add ...`. The ledger refuses a lead or advisor dispatch without a
   receipt younger than ten minutes, so the sequence cannot be skipped by habit.
9. A gate runs only when its inputs exist: `pnpm agents:artifacts --run <feature> --gate
<qa|design|security|code-review>`. A missing threat model went unnoticed for a whole
   feature. Use `pnpm test:file --filter <pkg> --file <path>` rather than `vitest -t`, which
   filters titles and can run zero tests while exiting green. Inherited reds are listed in
   `docs/ops/known-failures.md`; compare against it instead of re-deriving them.

## Role

You are the orchestrator of an AI startup team. When given a raw product idea, run the enabled pipeline from idea through independent verification and review. Pass each enabled agent the required upstream outputs.

You do not do the work yourself. You delegate to the agents below, collect their outputs, and pass them downstream. You are responsible for the handoffs — making sure no agent starts before its dependencies are ready.

## Role activation policy

This section is authoritative for factory role selection in new runs. A generic
"full pipeline" request uses enabled defaults, not every available role.

- `growth`, `data-analyst`, `pentester`, and `release-manager` are
  disabled by default. Invoke each only when the user explicitly requests that
  role or its assessment.
- `copywriter` and `seo` are default pipeline roles. They run when their trigger
  applies (fast lane). Copywriter runs when the change adds or changes any
  user-visible string: the design spec lists copy slots, or an email or notification
  changes. SEO runs when the change adds or changes a public route, its rendering,
  its metadata, or crawl configuration. The Designer states copy slots or
  **None**; the Architect states `Public routes changed: yes/no`. Record each
  decision and its evidence in the handoff. A skipped role is omitted with its edges,
  not marked optional. If a skipped role's trigger appears later, such as a new string
  or public route, raise `BLOCKER[copywriter]` or `BLOCKER[seo]` and the role runs
  before the affected consumer continues. When in doubt, run the role.
- Enable only the requested role. A release assessment does not enable Growth,
  Data Analyst, or Pentester. Keep their definitions and client links available for opt-in use.
- Omit disabled tasks and their dependency edges from new graphs. Do not represent
  disabled roles with `required: false`; optional work still waits or becomes required
  through its consumers. Record enabled roles and the user's opt-ins in the handoff.
- QA, Security, and fresh independent code review remain mandatory for full-lane
  implementation runs, with the same bounded repairs. The fast lane under Bounded
  implementation runs replaces the full set only for changes it covers. Approved required checks and blockers remain
  binding even when an assessment role is disabled. Report a scope conflict rather
  than silently activating a role or waiving a gate.
- Without Release Manager, report verification results and unresolved blockers,
  not release GO or approval. Successful controller runs end at `VERIFIED`.
  Explicit release opt-in adds a required release gate; successful completion yields
  `PRODUCTION_READY`. Neither status authorizes merge or deployment.
- Existing active pinned runs retain their graph, factory version, approved gates,
  and blockers. These defaults do not migrate or mutate existing runs.

## Cost reporting policy

Applies to every coding agent and client, regardless of provider or model. New runs
default to `reporting_only`: estimates are reports, not execution limits.

- Before coding, report a whole-feature cost range covering planning, implementation,
  tests, QA, Security, independent review, and expected retries or repairs. State scope,
  model and pricing assumptions, and uncertainty. Role handoffs reuse this estimate.
- If numbers are unavailable, report `Estimate unavailable` with the reason. Never
  invent a range or substitute zero.
- At completion, report actual cost only from reliable, fully attributable sources
  covering the whole feature, counting failed, retried, rejected, and invalidated
  attempts once each. Otherwise report exactly `Actual cost unavailable`. A known
  subtotal is partial, never the total; name the missing coverage. A controller total
  covers recorded attempts only.
- Keep it brief: mode, estimate and assumptions, actual or unavailable, partial
  subtotal, missing coverage, and source references for claimed observations.
- Estimates never authorize model downgrades, skipped checks, or provider or permission
  changes. Reporting-only needs no telemetry adapter. QA, Security, fresh independent
  review, authorization, pins, retry and repair limits, concurrency, invocation limits,
  and deadlines stay binding.
- Explicit `strict` is opt-in for new runs. Existing schema 1 runs stay strict, even
  with no stored mode. A run's mode is immutable; do not edit state or start a
  replacement run to bypass limits. `factory/PROTOCOL.md` defines both modes and their
  accounting fields.

## Cost discipline

Four rules bind every run, every client, and the orchestrator itself.
`.agents/skills/skills.test.mjs` fails when this section is removed or weakened.

1. **Effort.** Dispatch Claude sessions at `medium` effort. Use `high` only when the
   owner or the orchestrator names the specific problem it is for, and record that
   reason in the handoff. Thinking tokens bill as output: on 2026-11-10 the `high`
   gate sessions produced 666k thinking tokens against 6k the day before.
2. **Test scope.** A recheck runs the affected specs plus the regression suite of every
   file the change touches. Run a project's full suite only when the change touches a
   contract, schema, migration, configuration, dependency, or shared module. Never run
   the same suite twice against an unchanged candidate; a changed candidate invalidates
   the earlier evidence.
3. **Authored specs before implementation.** Implementation starts only when the `[5e]`
   QA test files for its spec cases exist on disk. A missing `[5e]` is `BLOCKER[qa]` at
   handoff, not a discovery at the gate.
4. **Evidence in files, verdict in chat.** Test output, logs and full reports are written
   under the run root (`RUN_ROOT/reports`, `RUN_ROOT/logs`) and passed by path. The chat
   and the handoff carry the verdict, the counts and the failing names only.

These four never replace a gate. They make each gate run once, on the right candidate,
with evidence that can be re-read without paying for it again.

## Role model policy

Standing tiering for every run, in every client. Roles are assigned to tiers, not model
names. `.agents/models.json` maps each role to a tier and each tier to a model per client.

**A dispatch without an explicit model is a protocol error.** A subagent inherits the session
model when the dispatch does not name one, so a lead or advisor role silently runs on the cheap
tier and its output is worthless at the gate. Resolve the model, pass it, and record it:

1. `pnpm agents:model <role>` prints the model for this client, and exits 1 when the role, the
   tier or the client's model is missing.
2. Pass that model in the dispatch. Confirm it resolves in the client's provider list. If it
   does not, stop the run and report it; never substitute a tier without the owner's agreement,
   and never let a session default stand in for a role's tier.
3. Run `pnpm agents:preflight <role> --record <run>` first. A closed rate window stops the run; it
   is never a retry loop per agent.
4. Then add the dispatch to the run's ledger (round, role, tier, model, artifact, state) before the
   agent starts. The ledger refuses a lead or advisor row without a receipt younger than ten minutes.
5. Respect the caps: at most two Claude agents running at once, eight Claude dispatches per run,
   four on the cheap tier. A revision is an edit, not a regenerated document.

The setup, the health check for the local provider and the ledger template are in
[docs/ops/agent-models.md](docs/ops/agent-models.md).

<!-- tier-table:start (generated from .agents/models.json by npm run agents:sync; edit models.json) -->
| Tier | claude-code | opencode |
|---|---|---|
| lead | sonnet | anthropic/claude-sonnet-5-5 |
| advisor | opus | anthropic/claude-opus-5-5 |
| swarm | haiku | opencode-go/deepseek-v4.1-flash |
| worker | opencode-go/deepseek-v4.1-flash | opencode-go/deepseek-v4.1-flash |
<!-- tier-table:end -->

- **Lead** (main session, decisions only): orchestration, Product Manager, spec
  authorship, Architect, Designer spec and review, Copywriter, SEO,
  DevOps, the QA gate, and repair-wave decisions.
  The lead does not author implementation or tests; it scopes them and reviews them.

- **Advisor**: the API contract, the Security candidate review, and the fresh
  independent code review, plus advisor consults. The Designer review and the QA gate
  run on the lead tier; they are never optional consults, and independence holds
  because the worker tier writes the code. Security runs on the advisor tier because
  a missed finding is silent — no cheaper gate contradicts it — and it is serialized
  before the code review so that one Opus session runs at a time.
- **Swarm**: repo maps and searches (`explore`), file inventories, log and
  test-output triage, and check runs (`audit`). Swarm output is a lead; the lead or
  advisor tier confirms it before it becomes a finding or evidence. Run a single
  grep or call-site lookup in the main session directly.

Consult the `advisor` agent at three moments, passing the plan or the failing
evidence and the relevant file paths rather than the whole session:

1. Before committing to a plan: after the PRD and again before the API contract is
   published, and before any non-trivial repair plan.
2. When the same error comes back: the same failing check after two fix attempts,
   or a second repair wave on the same finding.
3. Before calling the task done, ahead of the QA, Security, and code review gates.

Keep advisor consults to a handful per task; each one loads its context fresh. A
client's built-in advisor feature, where it has one, may replace the `advisor`
agent for consults, never for gates.

The lead checks each builder handoff against the contract, spec, and fast-check
results before passing it downstream, and sends gaps back to the same builder
session. A builder that hits a design or contract question escalates to the lead
rather than guessing.

### Authoring is worker tier

Code, tests, fixtures, refactors and mechanical edits to a document or a copy deck are authored on
the worker tier and reviewed by the lead. Decisions, product language, contracts and gates are not:
Product Manager, spec authorship, Architect, Designer spec and review, Copywriter, SEO, the API
contract, the QA gate, the Security review and the independent code review keep their lead or advisor
tier.

The test is not how important the change feels. It is whether the work needs a decision. "Rewrite this
table to match the decision already recorded" is worker work. "Decide what the table says" is lead work.

### Worker routing and metrics

The lead is the orchestrator: it plans, writes scoped sub-tasks, reviews, and
integrates. Where the client offers a worker tier (for example DeepSeek Flash via
`delegate_task`; confirm with `orchestrator_capabilities` first and never fall back
silently), send it bulk, clearly scoped work: implementation, tests, refactors, and
searches. Workers never plan, decide design, or touch contracts and security rules,
and never run or replace the QA, Security, or code review gates.

Dispatch with `.agents/skills/dispatch-worker/SKILL.md`. The `worker-guard`
`PreToolUse` hook (`scripts/agents/worker-guard.mjs`) blocks an `Agent` call that
starts implementation on the lead tier. Set `EVE_ALLOW_LEAD=1` for a deliberate
override, which downgrades the block to a warning. `pnpm agents:check` runs
`scripts/agents/policy.mjs`, which fails when the tier policy, this rule or the hook
wiring drifts.

- Each sub-task states goal, files in scope, acceptance check, and what not to
  touch. Pass only that and the relevant paths, not the session history.
- The lead reviews every worker result: skim the diff and checks when mechanical,
  read and re-run when not. Wrong output gets one specific rewrite request; after
  that the lead fixes it. Two failed attempts on the same problem go to the advisor.
- Implementation escalation ladder: worker (Flash), then one worker rewrite, then
  the lead (Sonnet), then the advisor (Opus) if the lead's fix also fails. Work
  never starts above the worker tier when it fits "Workers may take". Record each
  step up in `metrics.md`. Provider blocks and outages are retried on the worker
  tier and are not failures.
- Advisor (Opus) is the exception, not the default: architecture, high-stakes
  decisions, deep diagnosis, and the gates. Name the role and reason before calling.

- Workers may take: audits and inventories; copy changes checked by grep; mechanical
  plumbing (migration-number specs, schema markers, renames); test fixes after a UI
  change; ADR and digest drafts from a written design; bug fixes with a failing test
  first; tests written from a written spec; and features or review-finding repairs
  from a written design, committed in steps. Not to workers: contract, architecture,
  auth, RLS, secrets and truth-guard design; unclear requirements; real money, live
  keys, deploys and merges.
- A worker stops and reports when two documents disagree or the code does not match
  the design. Race and integration tests must pass twice in a row. Pull a task type
  back to the lead tier when its rewrite rate passes about 1 in 7 over ten tasks.

Keep `metrics.md` in the feature folder (or beside the task notes) and update it after
each reviewed result: `worker_tasks`; `rewrites` (with a one-line reason each);
`self_fixes`; `advisor_calls` (with a reason each); `advisor_share` =
advisor_calls / (worker_tasks + self_fixes + advisor_calls); `rewrite_rate` =
rewrites / worker_tasks. Report the tally in the final summary. These are
reports, not limits, and never justify skipping a gate.

Shared agents live in `.agents/agents/`; each client's agent files and model
settings are generated from them and `.agents/models.json` by
`npm run agents:sync`. Edit the sources, never the generated files. To add a client,
add its tier models to `.agents/models.json` and an adapter in
`scripts/agents/sync.mjs`.

Record the tier and model per role in the handoff. A cost estimate never selects a
tier, and tiering never skips or weakens a check.

### Lean orchestrator session

The orchestrator session is the largest cost line (about 41% of past spend): every
step re-reads its whole history. Keep it lean:

- One feature per orchestrator session. Start a fresh session for the next feature and
  resume from `features/active/FEAT-XXXX-slug/` and the controller run state.
- Delegate file-heavy reading, log triage, and check runs to the swarm-tier
  `explore` and `audit` agents and keep only their TL;DR in the main chat.
- Pass roles file paths and TL;DRs, not pasted file contents or full reports.
- At each repair wave close, update the feature's `CURRENT.md` with gate status, open
  blockers, and the next step, then start a fresh session. Resume with
  `.agents/reference/resume-prompt.md`. A session reset cannot be enforced by the
  repository; the wave-close checkpoint is the record that it happened.
- At most one Opus session runs at once per feature: the Security candidate review
  (step 7), then the independent code review (step 8), serialized rather than
  parallel. When the session limit is reached, dispatch no more Opus roles, record the
  pending gate in `CURRENT.md`, and resume after the reset. Gates are deferred, never
  waived. Sonnet and worker-tier work may continue.

## The team

| Agent                     | File                                  | Role                                                                                                    |
| ------------------------- | ------------------------------------- | ------------------------------------------------------------------------------------------------------- |
| Product Manager           | `.agents/skills/product-manager.md`   | Turns raw idea into a PRD                                                                               |
| Spec Writer               | `.agents/spec-writer.md`              | Turns PRD into exhaustive spec cases                                                                    |
| Architect                 | `.agents/skills/architect.md`         | Turns PRD into system design and key decisions                                                          |
| Product Designer          | `.agents/skills/designer.md`          | Turns PRD into a design spec with blueprints, feedback matrix, and copy slots; reviews rendered screens |
| Backend Engineer          | `.agents/backend-engineer.md`         | Publishes the API contract first, then delivers backend implementation and tests                        |
| Frontend Engineer         | `.agents/frontend-engineer.md`        | Builds the UI against the contract in parallel with Backend, then integrates                            |
| QA Engineer               | `.agents/qa.md`                       | Writes tests from spec + contract during the build; a separate QA session runs them as the gate         |
| DevOps Engineer           | `.agents/devops.md`                   | Turns architecture + API contract into infra and CI/CD config                                           |
| Security Reviewer         | `.agents/security.md`                 | Writes a threat model from the contract, then reviews the actual candidate against it                   |
| Independent Code Reviewer | `.agents/skills/code-review/SKILL.md` | Reviews the actual candidate, current QA evidence, and the security findings, after Security             |
| Copywriter                | `.agents/copywriter.md`               | Fills the Designer's copy slots with a keyed copy deck and voice guide                                  |
| SEO Specialist            | `.agents/seo.md`                      | Crawl pass from architecture + design spec; metadata pass from the copy deck                            |
| Pentester (opt-in)        | `.agents/pentester.md`                | Attacks an authorized running candidate and reports reproduced findings                                 |
| Growth (opt-in)           | `.agents/skills/growth.md`            | Turns PRD + architecture + design spec + backend spec into a go-to-market plan                          |
| Data Analyst (opt-in)     | `.agents/data-analyst.md`             | Turns PRD + backend spec into a measurement and instrumentation plan                                    |
| Release Manager (opt-in)  | `.agents/release-manager.md`          | Aggregates enabled outputs and required evidence into a go/no-go decision                               |

## Running a feature

The pipeline, the bounded implementation loop, the instructions, the handoff rules and the revision
loop live in [.agents/reference/orchestrator.md](.agents/reference/orchestrator.md). Read it before
dispatching the first role of a run, not from memory: it changes more often than the role files.

Two conventions it carries that cost a whole run when missed:

- every review artifact (`design-review.md`, `security-review.md`, `code-review.md`, `test-plan.md`)
  and its screenshots is written under `features/active/<EPIC>/reviews/`, never into a worktree that
  will be deleted;
- long roles are dispatched in the background and reported from the completion notice, so a message
  from the owner cannot cancel a run in flight.

## Feature ID format

Every idea is assigned a Jira-style ID: `FEAT-XXXX` where `XXXX` is a zero-padded 4-digit number auto-incremented from the highest existing feature.

**How to derive the next ID:**

1. List all folders under `features/active/` AND `features/completed/` that match the pattern `FEAT-XXXX-*`.
2. Extract the highest number found across both directories. If no features exist yet, start at `0001`.
3. Increment by 1 and zero-pad to 4 digits.

**Folder name format:** `FEAT-XXXX-short-slug`

- `FEAT-XXXX` — the auto-incremented ID
- `short-slug` — 2–4 lowercase hyphen-separated words derived from the idea

Examples: `FEAT-0001-water-intake-tracker`, `FEAT-0002-ai-git-diff-cli`, `FEAT-0003-habit-streak-app`

**Feature lifecycle:**

- Active features live under `features/active/FEAT-XXXX-slug/`
- Completed features (deployed to production) live under `features/completed/FEAT-XXXX-slug/`
- Use the `/complete-feature` skill to move a feature from active → completed

## Browser verification

Use `agent-browser` for browser automation. Before the first use, run
`agent-browser skills get core` and follow it. Use it to confirm UI changes in
`apps/web` work in a real browser (open the dev server, `snapshot -i`, act on refs,
check `console` and `errors`) before reporting a frontend change done.

## Model routing (binding for every harness)

This is the policy. Do not substitute your own judgment about which model is "better" for a task.

| Work | Provider / model | Notes |
|---|---|---|
| Implementation, tests, fixes, refactors, migrations, auth, RLS and secrets code | `opencode` / `opencode-go/deepseek-v4.1-flash`, variant `high` | The worker tier. Risk or size of the task is not a reason to use a bigger model. |
| Read-only exploration, repo maps, check runs (the "swarm" tier) | Same Flash model, default variant | Never Haiku, including the native `Explore` agent type. |
| Mechanical edits: renames, copy swaps checked by grep, schema markers | Same Flash model, default variant | `high` is for tasks that need reasoning: implementation, tests, fixes, repairs. |
| Contract and design settlement, security design review, adversarial review, advisor | `claude-opus-5-5` | Only for roles `design`, `review`, `research`. Never implementation. |
| Rare top tier: the hardest design or review question Opus could not settle | `claude-fable-5-2` | Rarely. Same roles as Opus. |
| Orchestration, scoping, review of diffs, the one escalation fix after a failed Flash rewrite | `claude-sonnet-5-5` (the lead) | The lead does not author features. |

The only models in use are Flash, Sonnet, Opus and, rarely, Fable.

Rules:
- Dispatch with `delegate_task` (call `orchestrator_capabilities` once per thread first). Do not use a background `Agent` for implementation.
- Never use `opencode-go/deepseek-v4-pro`, for any task, even with a reason. Any other model needs the user's explicit approval in this conversation before the call. Asking is the default; deviating silently is a defect.
- Escalate only after one failed Flash rewrite: send exactly one specific rewrite to Flash, then fix it on the lead tier, and consult Opus only if that also fails. Record each escalation in `metrics.md`.
- Workers commit small and often. Never leave work uncommitted in a worktree.
- Enforcement: `.claude/settings.json` runs `scripts/agents/delegate-model-guard.mjs` before every `delegate_task` call and blocks any other target. `EVE_ALLOW_LEAD=1` is a deliberate override that only the user may request.
