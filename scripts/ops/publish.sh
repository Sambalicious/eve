#!/usr/bin/env bash
# Publishes an allowlisted slice of this repository into the public repo.
# The private tree stays the workshop: epics, agents, factory and run artifacts never leave it.
#
# Usage:
#   scripts/ops/publish.sh --dry-run                  # copy to a scratch dir, check, report, delete
#   scripts/ops/publish.sh --to ../eve-public         # copy into a clone, check, leave staged
#   scripts/ops/publish.sh --to ../eve-public --tag v0.1.0
#   scripts/ops/publish.sh --to ../eve-public --tag v0.1.0 --push
#
# The allowlist is the design. Only paths listed here can ship; the exclusions below remove the few
# files that live inside an allowed folder but are not for publication. publish-check.sh then scans
# the result for secrets and for anything that should not be there, so a mistake needs two failures.
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

# Paths that ship. Keep this list short and explicit; adding one is a decision.
ALLOW=(
  apps packages docker
  docs
  scripts/backup scripts/ci scripts/ops
  scripts/check-changed.mjs scripts/test-file.mjs scripts/test-file.test.mjs
  CONTEXT.md DESIGN.md README.md LICENSE SECURITY.md CONTRIBUTING.md
  docker-compose.yml .env.example
  package.json pnpm-lock.yaml pnpm-workspace.yaml turbo.json
  tsconfig.base.json tsconfig.json .editorconfig .prettierrc .prettierignore .nvmrc .gitignore
  .github/workflows
)

# Inside an allowed folder, these do not ship.
DENY=(
  docs/ops/agent-models.md
  docs/ops/guardrails-review.md
  docs/ops/token-budget.md
  docs/ops/known-failures.md
  scripts/ops/publish.sh
  scripts/ops/publish-check.sh
)

DEST=""
TAG=""
PUSH=0
DRY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --to) DEST="$2"; shift 2 ;;
    --tag) TAG="$2"; shift 2 ;;
    --push) PUSH=1; shift ;;
    --dry-run) DRY=1; shift ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "unknown flag: $1" >&2; exit 2 ;;
  esac
done

if [ "$DRY" = 1 ]; then
  DEST="$(mktemp -d "${TMPDIR:-/tmp}/eve-publish.XXXXXX")"
  trap 'rm -rf "$DEST"' EXIT
elif [ -z "$DEST" ]; then
  echo "usage: scripts/ops/publish.sh (--dry-run | --to <public repo dir> [--tag vX.Y.Z] [--push])" >&2
  exit 2
fi

mkdir -p "$DEST"

say() { printf '\n== %s\n' "$1"; }

say "Emptying the destination"
if [ "$DRY" = 0 ] && [ -d "$DEST/.git" ]; then
  find "$DEST" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
else
  find "$DEST" -mindepth 1 -maxdepth 1 -exec rm -rf {} +
fi

say "Copying the allowlist"
copied=0
for path in "${ALLOW[@]}"; do
  [ -e "$path" ] || { echo "  missing, skipped: $path"; continue; }
  rsync -a --relative --exclude node_modules --exclude .turbo --exclude dist --exclude test-results --exclude playwright-report --exclude .env "$path" "$DEST/"
  copied=$((copied + 1))
done
echo "  $copied entries copied"

say "Removing the exceptions"
for path in "${DENY[@]}"; do
  if [ -e "$DEST/$path" ]; then
    rm -rf "${DEST:?}/$path"
    echo "  removed: $path"
  fi
done

say "Making the tree standalone"
python3 - "$DEST" <<'PY_EDIT'
import json, pathlib, re, sys
dest = pathlib.Path(sys.argv[1])

pkg_path = dest / "package.json"
if pkg_path.exists():
    pkg = json.loads(pkg_path.read_text())
    drop = {"factory", "factory:test", "agents:sync", "agents:check", "agents:test", "agents:boundary",
            "agents:model", "agents:stale", "agents:artifacts", "agents:preflight", "agents:ledger",
            "agents:known-failures"}
    pkg["scripts"] = {k: v for k, v in pkg.get("scripts", {}).items() if k not in drop}
    pkg_path.write_text(json.dumps(pkg, indent=2) + "\n")
    print(f"  package.json: removed {len(drop)} factory scripts")

workflows = dest / ".github" / "workflows"
for workflow in sorted(workflows.glob("*.yml")) if workflows.exists() else []:
    lines = workflow.read_text().splitlines()
    out: list[str] = []
    skip_job = False
    for line in lines:
        # A whole job about the factory's agent checks has no meaning once those files are gone.
        if re.fullmatch(r"  agents:", line):
            skip_job = True
            if out and out[-1] == "":
                out.pop()
            continue
        if skip_job:
            if re.fullmatch(r"  [a-z0-9_-]+:", line):
                skip_job = False
            else:
                continue
        if re.search(r"pnpm (agents:|factory\b)", line):
            continue
        out.append(line)
    new = "\n".join(out).rstrip() + "\n"
    if new != workflow.read_text():
        workflow.write_text(new)
        print(f"  {workflow.name}: removed the agent job and its steps")
PY_EDIT

say "Checking the result"
if ! "$ROOT/scripts/ops/publish-check.sh" "$DEST"; then
  echo
  echo "Publish check failed. Nothing was committed. Inspect: $DEST" >&2
  exit 1
fi

if [ "$DRY" = 1 ]; then
  say "Dry run summary"
  echo "  files: $(find "$DEST" -type f | wc -l | tr -d ' ')"
  echo "  size:  $(du -sh "$DEST" | cut -f1)"
  echo "  top level:"
  ls -A "$DEST" | sed 's/^/    /'
  echo
  echo "Nothing was written outside a temporary directory."
  exit 0
fi

if [ -n "$TAG" ]; then
  [ -d "$DEST/.git" ] || { echo "$DEST is not a git clone, so it cannot be tagged." >&2; exit 2; }
  say "Committing and tagging $TAG"
  git -C "$DEST" add -A
  if git -C "$DEST" diff --cached --quiet; then
    echo "  no changes against the public repo's last release"
  else
    git -C "$DEST" commit -q -m "Release $TAG"
  fi
  git -C "$DEST" tag -f -a "$TAG" -m "Release $TAG"
  echo "  tagged $TAG"
  if [ "$PUSH" = 1 ]; then
    # The clone may be detached (a tag checked out by hand), and a detached `push origin HEAD` fails.
    # Name the public branch explicitly so the publish works from any checkout state.
    git -C "$DEST" push -q origin "HEAD:main"
    git -C "$DEST" push -q origin "$TAG" --force
    echo "  pushed"
  else
    echo "  not pushed. Review with: git -C $DEST show --stat HEAD"
  fi
fi

say "Done"
echo "Public tree: $DEST"
