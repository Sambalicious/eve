# Agent models and dispatch

Role tiering is generated from `.agents/models.json`. That file assigns every role to a tier
(`lead`, `advisor`, `swarm`, `worker`) and every client to one model per tier. Do not retype a
model name from memory: resolve it.

```sh
pnpm agents:model spec-writer      # anthropic/claude-sonnet-5-5
pnpm agents:model api-contract     # anthropic/claude-opus-5-5
pnpm agents:model worker           # opencode-go/deepseek-v4.1-flash
pnpm agents:model spec-writer --client claude-code
pnpm agents:model --json security-review
```

The script exits 1 and prints what is known when the role, the tier or the client's model is
missing. A non-zero exit means the run stops until the mapping or the provider is fixed.

## Dispatch rule

A role subagent inherits the session model when the dispatch does not name one. That is how a
lead-tier role silently runs on the cheap tier and produces specs nobody reviewed. Therefore:

1. Resolve the model with `pnpm agents:model <role>` before dispatching.
2. Pass it explicitly in the dispatch. A dispatch without a model is a protocol error, not a
   default.
3. Check the model resolves in the client (it must appear in the provider list). If it does not,
   stop the run and report it. Never substitute a tier quietly; a recorded substitution is the
   only acceptable fallback, and only after the owner agrees.
4. Write the dispatch in the run's ledger before the agent starts.

## Dispatch ledger

Every run keeps a ledger in its run folder, one row per dispatch, so drift is visible in the diff
rather than in a post-mortem.

| Round | Role | Tier | Model | Artifact | State |
|---|---|---|---|---|---|
| 1 | product-manager | lead | anthropic/claude-sonnet-5-5 | `prd.md` | done |
| 1 | api-contract | advisor | anthropic/claude-opus-5-5 | `api-contract.md` | done |
| 2 | backend-engineer (bulk) | worker | opencode-go/deepseek-v4.1-flash | `outreach.repository.ts` | running |

## Provider setup

The `anthropic` provider must be configured in your own OpenCode config, pointing at whatever
Anthropic-compatible endpoint you use (a local proxy, a gateway, or the API directly). Nothing about
that endpoint is committed here.

If the provider is unreachable, the lead and advisor tiers are unavailable. Record that and stop;
do not silently downgrade a role. The `swarm` and `worker` tiers stay available.
