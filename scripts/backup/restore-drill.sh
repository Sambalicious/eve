#!/usr/bin/env bash
# Restore drill (docs/ops/backups.md, B.10). Starts a throwaway Postgres and
# three throwaway volumes (documents, resumes, candidates) in their own compose project, restores one backup set
# with restore.sh, checks it against backup.log and the file references, then
# removes the project with its volumes (unless --keep).
#
# Usage: restore-drill.sh --identity FILE [--set UTC_TS] [--backup-dir DIR]
#                         [--project NAME] [--env-file PATH] [--keep]
#   --set       defaults to the newest status=ok set in BACKUP_DIR/backup.log
#   --project   defaults to ja-ops-backup-drill; eve and job-assistant are refused
#   --keep      leave the drill project running for a look around (then remove it with
#               docker compose -p NAME -f scripts/backup/drill.compose.yml down --volumes
#               and docker volume rm NAME_documents NAME_resumes NAME_candidates)
# Exit: restore.sh's exit code (0 restored and verified), 1 the drill database did not
#       start (status=failed step=start, no exit=N line), 2 refused.
# Refusals before any Docker call (arguments, identity, project name, live project,
# database name, backup.log) create nothing and print no "kept" line. After that,
# reason=foreign-project always prints "kept project=NAME" and removes nothing; every
# later exit removes the project, or with --keep leaves it and prints "kept project=NAME".
set -Eeuo pipefail
umask 077

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
# shellcheck source=lib.sh
. "$SCRIPT_DIR/lib.sh"

IDENTITY="" SET_TS="" DIR_ARG="" PROJECT="ja-ops-backup-drill" KEEP=0 ENV_FILE="$REPO_ROOT/.env"
say() { printf '%s eve-drill %s\n' "$(eve_now_iso)" "$*"; }
refuse() { say "status=refused reason=$1"; exit 2; }
while (($#)); do
  case "$1" in
    --identity) IDENTITY="${2:-}"; shift ;;
    --set) SET_TS="${2:-}"; shift ;;
    --backup-dir) DIR_ARG="${2:-}"; shift ;;
    --project) PROJECT="${2:-}"; shift ;;
    --env-file) ENV_FILE="${2:-}"; shift ;;
    --keep) KEEP=1 ;;
    -h | --help) eve_print_help "$0"; exit 0 ;;
    *) refuse unknown-argument ;;
  esac
  shift
done

[[ -n "$IDENTITY" ]] || refuse no-identity
[[ "$PROJECT" =~ ^[a-z0-9][a-z0-9_-]*$ ]] || refuse bad-project
eve_load_env "$ENV_FILE"
unset DB_OWNER_PASSWORD DB_BACKUP_PASSWORD
# SEC-B-04: the drill deletes its project's volumes, so refuse every live-looking name.
eve_is_live_name "$PROJECT" && refuse live-project
eve_is_live_project "$PROJECT" && refuse live-project
[[ "$PROJECT" == "${BACKUP_COMPOSE_PROJECT:-eve}" ]] && refuse live-project
BACKUP_DIR="$(eve_expand_home "${DIR_ARG:-${BACKUP_DIR:-~/eve-backups}}")"
DB_NAME="${POSTGRES_DB:-job_assistant}"
[[ "$DB_NAME" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || refuse bad-db-name
if [[ -z "$SET_TS" ]]; then
  [[ -f "$BACKUP_DIR/backup.log" ]] || refuse no-backup-log
  SET_TS="$(grep -E ' status=ok set=[0-9]{8}T[0-9]{6}Z ' "$BACKUP_DIR/backup.log" | tail -n 1 | sed -E 's/.* status=ok set=([0-9]{8}T[0-9]{6}Z) .*/\1/' || true)"
  [[ -n "$SET_TS" ]] || refuse no-ok-set-in-log
fi

COMPOSE=(docker compose -p "$PROJECT" -f "$SCRIPT_DIR/drill.compose.yml")
export DRILL_DB="$DB_NAME"
# SEC-B-04, F-QA-19: never tear down a project the drill did not create. Every
# existing container of the project, and each existing file volume, must carry the
# drill label. Returns 0 owned (or absent), 1 foreign, 2 a Docker call failed.
check_ownership() {
  local ids id label vols v
  ids="$(docker ps -aq --filter "label=com.docker.compose.project=$PROJECT" 2>/dev/null)" || return 2
  for id in $ids; do
    label="$(docker inspect -f '{{index .Config.Labels "eve.backup.drill"}}' "$id" 2>/dev/null)" || return 2
    [[ "$label" == 1 ]] || return 1
  done
  vols="$(docker volume ls -q 2>/dev/null)" || return 2
  for v in "${PROJECT}_documents" "${PROJECT}_resumes" "${PROJECT}_candidates"; do
    grep -Fxq -- "$v" <<<"$vols" || continue
    label="$(docker volume inspect -f '{{index .Labels "eve.backup.drill"}}' "$v" 2>/dev/null)" || return 2
    [[ "$label" == 1 ]] || return 1
  done
  return 0
}
owned=0
check_ownership || owned=$?
((owned != 2)) || refuse docker-unavailable
((owned != 1)) || refuse foreign-project
# The teardown trap is installed only here, after the check passed: no exit before
# this line can remove anything.
# shellcheck disable=SC2329 # invoked by the EXIT trap below
teardown() {
  local rc=$?
  if ((KEEP)); then
    say "kept project=$PROJECT"
  else
    "${COMPOSE[@]}" down --volumes --remove-orphans >/dev/null 2>&1 || true
    docker volume rm -f "${PROJECT}_documents" "${PROJECT}_resumes" "${PROJECT}_candidates" >/dev/null 2>&1 || true
  fi
  exit "$rc"
}
trap teardown EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
"${COMPOSE[@]}" down --volumes --remove-orphans >/dev/null 2>&1 || true
docker volume rm -f "${PROJECT}_documents" "${PROJECT}_resumes" "${PROJECT}_candidates" >/dev/null 2>&1 || true
say "step=start project=$PROJECT set=$SET_TS"
"${COMPOSE[@]}" up -d --wait >/dev/null 2>&1 || { say "status=failed step=start reason=compose-up"; exit 1; }
eve_wait_pg "$PROJECT" "$DB_NAME" postgres || { say "status=failed step=start reason=postgres-not-ready"; exit 1; }
# Named volumes are created only when a service mounts them: create them now.
docker volume create --label "com.docker.compose.project=$PROJECT" --label eve.backup.drill=1 "${PROJECT}_documents" >/dev/null
docker volume create --label "com.docker.compose.project=$PROJECT" --label eve.backup.drill=1 "${PROJECT}_resumes" >/dev/null
# EPIC-0002 A2: per-Candidate files. restore.sh leaves it empty for a set without a candidates archive.
docker volume create --label "com.docker.compose.project=$PROJECT" --label eve.backup.drill=1 "${PROJECT}_candidates" >/dev/null

set +e
"$SCRIPT_DIR/restore.sh" --env-file "$ENV_FILE" --identity "$IDENTITY" --set "$SET_TS" --backup-dir "$BACKUP_DIR" \
  --target-project "$PROJECT" --target-db "$DB_NAME" --target-db-user postgres \
  --documents-volume "${PROJECT}_documents" --resumes-volume "${PROJECT}_resumes" --candidates-volume "${PROJECT}_candidates"
rc=$?
set -e
if ((rc == 0)); then say "status=ok set=$SET_TS project=$PROJECT"; else say "status=failed set=$SET_TS exit=$rc"; fi
exit "$rc"
