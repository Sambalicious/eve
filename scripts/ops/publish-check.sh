#!/usr/bin/env bash
# Scans a prepared public tree for secrets and for anything that should never be published.
# Run by publish.sh after copying, and usable on its own against a clone.
#
# Usage: scripts/ops/publish-check.sh <directory>
# Exit 0 clean, 1 problems found, 2 usage error.
set -Eeuo pipefail

DIR="${1:-}"
[ -n "$DIR" ] && [ -d "$DIR" ] || { echo "usage: scripts/ops/publish-check.sh <directory>" >&2; exit 2; }

problems=0
note() { printf '  %s\n' "$1"; problems=$((problems + 1)); }

echo "Publish check: $DIR"

echo "Forbidden paths"
for path in epics .agents factory .runs .opencode .claude scripts/agents docs/ops/agent-models.md AGENTS.md .env node_modules .turbo test-results playwright-report; do
  if [ -e "$DIR/$path" ]; then
    note "present: $path"
  fi
done

echo "Files that must not ship"
for path in .env; do
  [ -e "$DIR/$path" ] && note "present: $path"
done

echo "Secret-shaped strings"
needles='(^[A-Z0-9_]+=(replace-with|change-me)|sk-ant-[A-Za-z0-9]{20,}|tskey-auth-[A-Za-z0-9]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|AGE-SECRET-KEY-1|/Users/[A-Za-z0-9._-]+/|cliproxy)'
if command -v rg >/dev/null; then
  hits="$(rg -l --hidden --no-ignore -g '!pnpm-lock.yaml' -g '!.env.example' -e "$needles" "$DIR" 2>/dev/null || true)"
else
  hits="$(grep -rlE --exclude=pnpm-lock.yaml --exclude=.env.example "$needles" "$DIR" 2>/dev/null || true)"
fi
if [ -n "$hits" ]; then
  for file in $hits; do note "match in ${file#"$DIR"/}"; done
fi

echo "Packaging and CI still reference the factory"
if [ -f "$DIR/package.json" ]; then
  if grep -qE '"(factory|agents:sync|agents:check|agents:test|agents:model|agents:stale|agents:artifacts|agents:preflight|agents:ledger|agents:known-failures)"' "$DIR/package.json"; then
    note "package.json still has factory or agents:* scripts"
  fi
fi
for workflow in "$DIR"/.github/workflows/*; do
  [ -e "$workflow" ] || continue
  if grep -qE 'agents:check|agents:test|factory/cli' "$workflow"; then
    note "${workflow#"$DIR"/} still runs the factory's agent checks"
  fi
done

echo
if [ "$problems" -eq 0 ]; then
  echo "Publish check: clean."
  exit 0
fi
echo "Publish check: $problems problem(s)." >&2
exit 1
