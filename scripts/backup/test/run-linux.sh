#!/usr/bin/env bash
# Runs the backup suite (run-tests.sh) inside a Linux container (debian:stable-slim,
# GNU coreutils and procps), so the scripts are tested on the documented backup-host
# platform as well as on macOS.
#
# Usage: scripts/backup/test/run-linux.sh [--unit-only] [--rebuild]
#   --unit-only  unit cases only (no Docker daemon needed inside, but the socket is
#                still mounted for the cases that ask `docker compose config`)
#   --rebuild    rebuild the cached test image (ja-backup-linux-test:debian)
#   Environment: BACKUP_TEST_PROJECT (default ja-backup-linux-test) is passed on; it
#   must be a throwaway compose project name, as for run-tests.sh.
#
# The repo is mounted read-only at /repo; HOME and TMPDIR are a temp dir inside the
# container, so nothing can reach the owner's ~/eve-backups. The host Docker socket
# is mounted so the integration cases can start their throwaway compose projects;
# the suite mounts only named volumes into its containers, never host paths.
# Exit: the suite's exit code; 2 on bad arguments; 1 if the image cannot be built.
set -Eeuo pipefail

UNIT="" REBUILD=0
for a in "$@"; do
  case "$a" in
    --unit-only) UNIT="--unit-only" ;;
    --rebuild) REBUILD=1 ;;
    -h | --help) sed -n '2,/^set -E/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "run-linux.sh: unknown argument $a" >&2; exit 2 ;;
  esac
done

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
IMAGE="ja-backup-linux-test:debian"
SOCK="${DOCKER_SOCK:-/var/run/docker.sock}"
PROJECT="${BACKUP_TEST_PROJECT:-ja-backup-linux-test}"
case "$PROJECT" in eve* | job-assistant* | job_assistant*) echo "run-linux.sh: refusing live-looking project $PROJECT" >&2; exit 2 ;; esac

if ((REBUILD)) || ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
  docker build -q -t "$IMAGE" - >/dev/null <<'DOCKERFILE' || { echo "run-linux.sh: image build failed" >&2; exit 1; }
FROM debian:stable-slim
RUN apt-get update -qq \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
      bash coreutils procps findutils grep sed gawk perl ca-certificates \
      age docker-cli docker-compose postgresql-client \
 && rm -rf /var/lib/apt/lists/*
DOCKERFILE
fi

# The suite runs as an unprivileged user (uid 1000, as an operator on the backup
# host would), so permission checks behave as there (root would bypass them). It
# gets the socket's group so it can reach the Docker daemon.
SOCK_GID="$(docker run --rm -v "$SOCK:/s" "$IMAGE" stat -c %g /s)"
exec docker run --rm -i \
  --name "${PROJECT}-runner-$$" \
  --user 1000:1000 --group-add "$SOCK_GID" \
  -v "$REPO:/repo:ro" \
  -v "$SOCK:/var/run/docker.sock" \
  -e BACKUP_TEST_PROJECT="$PROJECT" \
  --tmpfs /work:rw,exec,mode=700,uid=1000,gid=1000 \
  -e HOME=/work/home -e TMPDIR=/work/tmp \
  -w /repo \
  "$IMAGE" bash -c 'mkdir -p "$HOME" "$TMPDIR" && exec bash scripts/backup/test/run-tests.sh '"$UNIT"
