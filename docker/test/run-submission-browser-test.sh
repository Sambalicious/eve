#!/usr/bin/env bash
# Slice 5 compose browser test. Builds the api image as ja-s05-backend-api:test,
# starts postgres, browser, egress and the fake ATS server under project
# ja-s05-backend, runs submission-check.mjs, prints its JSON lines, then tears
# everything down with volumes. Never touches job-assistant-* containers.
set -euo pipefail
cd "$(dirname "$0")/../.."
PROJECT=ja-s05-backend
COMPOSE=(docker compose -p "$PROJECT" -f docker-compose.yml -f docker/test/compose.submission-test.yml --env-file docker/test/submission-test.env)
cleanup() { "${COMPOSE[@]}" down --volumes --remove-orphans >/dev/null 2>&1 || true; }
trap cleanup EXIT
cleanup
docker build -q -f apps/api/Dockerfile -t ja-s05-backend-api:test . >/dev/null
"${COMPOSE[@]}" up -d postgres fake-ats egress browser
status=0
"${COMPOSE[@]}" run --rm submission-check || status=$?
if [ "$status" -ne 0 ]; then
  "${COMPOSE[@]}" logs --no-color --tail=60 browser egress fake-ats >&2 || true
fi
exit "$status"
