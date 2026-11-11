#!/usr/bin/env node
// A gate must not run without its inputs.
// Usage: node scripts/agents/artifacts.mjs --run <epic dir> --gate <qa|design|security|code-review>
import { existsSync, readdirSync } from "node:fs"
import { join } from "node:path"
import { fileURLToPath } from "node:url"

export const GATE_INPUTS = {
  qa: ["prd", "gherkin", "api-contract"],
  design: ["prd", "design-spec", "copy-deck"],
  security: [
    "prd",
    "architecture",
    "design-spec",
    "api-contract",
    "threat-model",
  ],
  "code-review": [
    "prd",
    "architecture",
    "api-contract",
    "design-spec",
    "gherkin",
    "security-review",
  ],
}

export function missingArtifacts(
  dir,
  gate,
  exists = existsSync,
  readdir = readdirSync
) {
  const inputs = GATE_INPUTS[gate]
  if (!inputs)
    throw new Error(
      `unknown gate "${gate}". Known: ${Object.keys(GATE_INPUTS).join(", ")}`
    )
  let entries = []
  try {
    entries = readdir(dir)
  } catch {
    return inputs
  }
  const has = (name) =>
    exists(join(dir, `${name}.md`)) ||
    entries.some((entry) => new RegExp(`^${name}\\.r\\d+\\.md$`).test(entry))
  return inputs.filter((name) =>
    name === "gherkin" ? !entries.includes("gherkin") : !has(name)
  )
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  const args = process.argv.slice(2)
  const flag = (name) => {
    const at = args.indexOf(name)
    return at === -1 ? null : args[at + 1]
  }
  const dir = flag("--run")
  const gate = flag("--gate")
  if (!dir || !gate) {
    process.stderr.write(
      "usage: node scripts/agents/artifacts.mjs --run <epic dir> --gate <qa|design|security|code-review>\n"
    )
    process.exit(1)
  }
  let missing
  try {
    missing = missingArtifacts(dir, gate)
  } catch (error) {
    process.stderr.write(
      `${error instanceof Error ? error.message : String(error)}\n`
    )
    process.exit(1)
  }
  if (missing.length === 0) {
    process.stdout.write(`Artifacts for ${gate}: complete.\n`)
    process.exit(0)
  }
  process.stderr.write(
    `Artifacts for ${gate}: ${missing.length} missing in ${dir}\n`
  )
  for (const name of missing) process.stderr.write(`  - ${name}\n`)
  process.exit(1)
}
