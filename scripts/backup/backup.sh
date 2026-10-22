#!/usr/bin/env bash
# Nightly and on-demand encrypted backup of Eve (docs/ops/backups.md, ADR 0004).
#
# Writes three age-encrypted files into BACKUP_DIR (default ~/eve-backups):
#   eve-db-<UTC>.dump.age         pg_dump -Fc of POSTGRES_DB as DB_OWNER_ROLE (SEC-001)
#   eve-documents-<UTC>.tar.age   tar of the document-data volume, mounted read-only
#   eve-resumes-<UTC>.tar.age     tar of the resume-data volume, mounted read-only
# The database is dumped first, then the volumes (B.3). Every stream goes
# straight into `age -r BACKUP_AGE_RECIPIENT`; plaintext never touches the disk.
# Each file is written as *.partial and renamed only after its pipeline succeeded.
# The log holds counts, sizes and durations only, never names, values or secrets.
#
# Usage: backup.sh [--nightly | --on-demand] [--env-file PATH]
# Exit: 0 ok, 1 a step failed, 2 configuration refused, 3 another run holds the lock.
set -Eeuo pipefail
umask 077

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
# shellcheck source=lib.sh
. "$SCRIPT_DIR/lib.sh"

MODE="on-demand"
ENV_FILE="$REPO_ROOT/.env"
while (($#)); do
  case "$1" in
    --nightly) MODE="nightly" ;;
    --on-demand) MODE="on-demand" ;;
    --env-file) ENV_FILE="${2:?--env-file needs a path}"; shift ;;
    -h | --help) sed -n '2,15p' "$0"; exit 0 ;;
    *) echo "eve-backup: unknown argument (see --help)" >&2; exit 2 ;;
  esac
  shift
done

STARTED=$SECONDS
STEP="config"
LOG_FILE=""
LOCK_DIR=""
WORK=""
FINAL_LOGGED=0
RUN_PARTIALS=""

log() {
  local line
  line="$(eve_now_iso) eve-backup mode=$MODE $*"
  printf '%s\n' "$line"
  if [[ -n "$LOG_FILE" ]]; then printf '%s\n' "$line" >>"$LOG_FILE" 2>/dev/null || true; fi
}

fail() {
  local code="$1" reason="$2"
  FINAL_LOGGED=1
  log "status=failed step=$STEP reason=$reason seconds=$((SECONDS - STARTED))"
  exit "$code"
}

cleanup() {
  local rc=$? p
  trap - EXIT
  if ((rc != 0 && FINAL_LOGGED == 0)); then
    FINAL_LOGGED=1
    log "status=failed step=$STEP reason=unexpected seconds=$((SECONDS - STARTED))"
  fi
  for p in $RUN_PARTIALS; do rm -f -- "$p"; done
  [[ -n "$WORK" ]] && rm -rf -- "$WORK"
  [[ -n "$LOCK_DIR" ]] && rm -rf -- "$LOCK_DIR"
  exit "$rc"
}
trap cleanup EXIT
trap 'exit 130' INT TERM HUP

# --- config (nothing is written and nothing is contacted before this passes) ---
eve_load_env "$ENV_FILE"
BACKUP_DIR="$(eve_expand_home "${BACKUP_DIR:-~/eve-backups}")"
[[ -z "${BACKUP_DIR// /}" ]] && BACKUP_DIR="$HOME/eve-backups"
RETENTION_DAYS="${BACKUP_RETENTION_DAYS:-30}"
PROJECT="${BACKUP_COMPOSE_PROJECT:-eve}"
DOC_VOLUME="${BACKUP_DOCUMENT_VOLUME:-job-assistant_document-data}"
RES_VOLUME="${BACKUP_RESUME_VOLUME:-job-assistant_resume-data}"
HELPER_IMAGE="${BACKUP_HELPER_IMAGE:-postgres:17-alpine}"

# A failed config check logs to backup.log only when the folder already exists:
# a refused run creates nothing.
[[ -f "$BACKUP_DIR/backup.log" && -w "$BACKUP_DIR/backup.log" ]] && LOG_FILE="$BACKUP_DIR/backup.log"

[[ -n "${BACKUP_AGE_RECIPIENT:-}" ]] || fail 2 no-recipient
command -v age >/dev/null 2>&1 || fail 2 no-age
eve_check_recipient "$BACKUP_AGE_RECIPIENT" || fail 2 bad-recipient
[[ "$BACKUP_DIR" == /* ]] || fail 2 bad-backup-dir
# ADR 0004: backups are kept at most 30 days.
[[ "$RETENTION_DAYS" =~ ^[0-9]{1,3}$ ]] && ((10#$RETENTION_DAYS >= 1 && 10#$RETENTION_DAYS <= 30)) || fail 2 bad-retention
RETENTION_DAYS=$((10#$RETENTION_DAYS))
[[ -n "${POSTGRES_DB:-}" ]] || fail 2 no-database
[[ -n "${DB_OWNER_ROLE:-}" ]] || fail 2 no-owner-role
command -v docker >/dev/null 2>&1 || fail 2 no-docker

# --- folder, log, lock ---
if [[ ! -d "$BACKUP_DIR" ]]; then
  mkdir -p -- "$BACKUP_DIR" || fail 2 cannot-create-dir
fi
chmod 700 "$BACKUP_DIR" || fail 2 cannot-chmod-dir
LOG_FILE="$BACKUP_DIR/backup.log"
[[ -e "$LOG_FILE" ]] || : >"$LOG_FILE"
chmod 600 "$LOG_FILE"

STEP="lock"
LOCK_DIR_PATH="$BACKUP_DIR/.backup.lock"
if ! mkdir "$LOCK_DIR_PATH" 2>/dev/null; then
  holder="$(cat "$LOCK_DIR_PATH/pid" 2>/dev/null || true)"
  if [[ "$holder" =~ ^[0-9]+$ ]] && kill -0 "$holder" 2>/dev/null; then fail 3 busy; fi
  # The holder is gone (killed or crashed): take the stale lock over once.
  rm -rf -- "$LOCK_DIR_PATH"
  mkdir "$LOCK_DIR_PATH" 2>/dev/null || fail 3 busy
fi
LOCK_DIR="$LOCK_DIR_PATH"
echo "$$" >"$LOCK_DIR/pid"

WORK="$(mktemp -d "$BACKUP_DIR/.work.XXXXXX")"
TS="$(eve_now_ts)"
# Two runs in the same second would share names: wait for a fresh second instead of overwriting.
tries=0
while compgen -G "$BACKUP_DIR/eve-*-$TS.*" >/dev/null; do
  tries=$((tries + 1))
  ((tries <= 5)) || fail 1 set-exists
  sleep 1
  TS="$(eve_now_ts)"
done
NOW_EPOCH="$(eve_epoch_of_ts "$TS")"
log "step=start set=$TS"

# finish <partial> <final>: non-empty check, 0600, rename. Prints the byte size.
finish() {
  local partial="$1" final="$2" size
  [[ -s "$partial" ]] || return 1
  chmod 600 "$partial"
  mv -f -- "$partial" "$final"
  size="$(wc -c <"$final" | tr -d ' ')"
  echo "$size"
}

# --- 1. database ---
STEP="db"
t0=$SECONDS
PG="$(eve_pg_container "$PROJECT")" || fail 1 no-postgres
DB_FINAL="$BACKUP_DIR/eve-db-$TS.dump.age"
DB_PARTIAL="$DB_FINAL.partial"
RUN_PARTIALS="$RUN_PARTIALS $DB_PARTIAL"
export EVE_DB_NAME="$POSTGRES_DB" EVE_DB_USER="$DB_OWNER_ROLE" EVE_COUNT_SQL EVE_COUNT_SH
export PGPASSWORD="${DB_OWNER_PASSWORD:-}"
set +e
docker exec -i -e PGPASSWORD -e EVE_DB_NAME -e EVE_DB_USER -e EVE_COUNT_SQL -e EVE_COUNT_SH "$PG" sh -c "$EVE_DUMP_SH" 2>"$WORK/db.err" |
  age -r "$BACKUP_AGE_RECIPIENT" -o "$DB_PARTIAL" 2>"$WORK/age.err"
status=("${PIPESTATUS[@]}")
set -e
unset PGPASSWORD
if ((status[0] != 0)); then
  if grep -q '^EVEFAIL connect' "$WORK/db.err"; then fail 1 connect; fi
  if grep -q '^EVEFAIL count' "$WORK/db.err"; then fail 1 count; fi
  fail 1 pg_dump
fi
if ((status[1] != 0)); then STEP="encrypt"; fail 1 age; fi
counts="$(grep -m1 '^EVECOUNTS ' "$WORK/db.err" || true)"
[[ "$counts" =~ ^EVECOUNTS\ tables=([0-9]+)\ rows=([0-9]+)\ counts=([0-9a-f]{16})$ ]] || fail 1 count
TABLES="${BASH_REMATCH[1]}" ROWS="${BASH_REMATCH[2]}" DIGEST="${BASH_REMATCH[3]}"
DB_BYTES="$(finish "$DB_PARTIAL" "$DB_FINAL")" || fail 1 empty-output
log "step=db status=done seconds=$((SECONDS - t0)) bytes=$DB_BYTES tables=$TABLES rows=$ROWS counts=$DIGEST"

# --- 2./3. volumes, after the dump (B.3) ---
# archive <step> <volume> <kind>: prints "<bytes> <files>".
archive() {
  local step="$1" volume="$2" kind="$3" final partial out files bytes
  final="$BACKUP_DIR/eve-$kind-$TS.tar.age"
  partial="$final.partial"
  # `docker run -v name:` would silently create an empty volume: check first.
  docker volume inspect "$volume" >/dev/null 2>&1 || return 10
  set +e
  docker run --rm -i --network none --read-only --tmpfs /tmp --cap-drop ALL --cap-add DAC_READ_SEARCH \
    --security-opt no-new-privileges:true -v "$volume:/src:ro" --entrypoint sh "$HELPER_IMAGE" -c "$EVE_ARCHIVE_SH" \
    2>"$WORK/$kind.err" </dev/null | age -r "$BACKUP_AGE_RECIPIENT" -o "$partial" 2>"$WORK/age.err"
  local st=("${PIPESTATUS[@]}")
  set -e
  ((st[0] == 0)) || return 11
  ((st[1] == 0)) || return 12
  out="$(grep -m1 '^EVEFILES ' "$WORK/$kind.err" || true)"
  [[ "$out" =~ ^EVEFILES\ files=([0-9]+)$ ]] || return 11
  files="${BASH_REMATCH[1]}"
  bytes="$(finish "$partial" "$final")" || return 13
  echo "$bytes $files"
}

run_archive() {
  local step="$1" volume="$2" kind="$3" t rc result
  STEP="$step"
  t=$SECONDS
  # Tracked here: archive() runs in a subshell, so its variables do not come back.
  RUN_PARTIALS="$RUN_PARTIALS $BACKUP_DIR/eve-$kind-$TS.tar.age.partial"
  set +e
  result="$(archive "$step" "$volume" "$kind")"
  rc=$?
  set -e
  case "$rc" in
    0) ;;
    10) fail 1 no-volume ;;
    11) fail 1 tar ;;
    12) STEP="encrypt"; fail 1 age ;;
    *) fail 1 empty-output ;;
  esac
  log "step=$step status=done seconds=$((SECONDS - t)) bytes=${result% *} files=${result#* }"
  ARCHIVE_RESULT="$result"
}

run_archive documents "$DOC_VOLUME" documents
DOC_BYTES="${ARCHIVE_RESULT% *}" DOC_FILES="${ARCHIVE_RESULT#* }"
run_archive resumes "$RES_VOLUME" resumes
RES_BYTES="${ARCHIVE_RESULT% *}" RES_FILES="${ARCHIVE_RESULT#* }"

# --- 4. retention, only after a complete set (B.7) ---
STEP="retention"
DELETED="$(eve_retention "$BACKUP_DIR" "$NOW_EPOCH" "$RETENTION_DAYS")" || fail 1 delete
[[ "$DELETED" =~ ^[0-9]+$ ]] || fail 1 delete

STEP="done"
FINAL_LOGGED=1
log "status=ok set=$TS db_bytes=$DB_BYTES documents_bytes=$DOC_BYTES resumes_bytes=$RES_BYTES documents_files=$DOC_FILES resumes_files=$RES_FILES tables=$TABLES rows=$ROWS counts=$DIGEST deleted=$DELETED seconds=$((SECONDS - STARTED))"
