#!/usr/bin/env bash
# Tests for scripts/backup (docs/ops/backups.md). TAP-style output, plain bash
# like docker/test/*.sh (the repo has no bats). Uses ONLY throwaway resources:
#   - compose project ja-ops-backup-test (source Postgres, fake data),
#   - volumes ja-ops-backup-test_documents / _resumes (fake files),
#   - compose project ja-ops-backup-test-drill (restore target),
#   - an age key pair generated in a temp dir and deleted at the end.
# It never touches the eve / job-assistant projects or their volumes, and
# never prints the private key.
#
# Usage: scripts/backup/test/run-tests.sh [--unit-only]
# Needs bash, docker with Compose v2 and age/age-keygen on PATH (or AGE_BIN_DIR).
set -Euo pipefail
umask 077

TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS="$(cd "$TEST_DIR/.." && pwd)"
UNIT_ONLY=0
[[ "${1:-}" == "--unit-only" ]] && UNIT_ONLY=1
[[ -n "${AGE_BIN_DIR:-}" ]] && PATH="$AGE_BIN_DIR:$PATH"
export PATH
command -v age >/dev/null && command -v age-keygen >/dev/null || { echo "Bail out! age and age-keygen are required"; exit 1; }

PROJECT="ja-ops-backup-test"
DRILL_PROJECT="ja-ops-backup-test-drill"
DOC_VOL="${PROJECT}_documents"
RES_VOL="${PROJECT}_resumes"
for name in "$PROJECT" "$DRILL_PROJECT" "$DOC_VOL" "$RES_VOL"; do
  case "$name" in eve | eve_* | eve-* | job-assistant*) echo "Bail out! refusing live name"; exit 1 ;; esac
done

T="$(mktemp -d "${TMPDIR:-/tmp}/eve-backup-test.XXXXXX")"
export TMPDIR="$T/tmp"
mkdir -p "$TMPDIR"
KEY="$T/keys/identity.txt"
mkdir -p "$T/keys"
age-keygen -o "$KEY" 2>/dev/null
RECIPIENT="$(age-keygen -y "$KEY")"
OTHER_KEY="$T/keys/other.txt"
age-keygen -o "$OTHER_KEY" 2>/dev/null
# A different, valid recipient, used to prove the log never shows the configured one.
export BOOTSTRAP_PW="tb$(od -An -N8 -tx1 /dev/urandom | tr -d ' \n')"
# Marker strings (B.11). None of them may appear in any backup or restore output.
MARK_PW="MarkerOwnerPw$(od -An -N6 -tx1 /dev/urandom | tr -d ' \n')"
MARK_PROFILE="MarkerProfileText-Ada-Lovelace-$(od -An -N4 -tx1 /dev/urandom | tr -d ' \n')"
MARK_DOCNAME="MarkerSecretCoverLetter-Acme.pdf"
MARK_RESNAME="MarkerResumeOriginal-Ada.pdf"
MARK_URL="postgres://ja_owner:${MARK_PW}@postgres:5432/job_assistant"

PASS=0 FAIL=0 N=0
ok() { N=$((N + 1)); PASS=$((PASS + 1)); echo "ok $N - $1"; }
not_ok() { N=$((N + 1)); FAIL=$((FAIL + 1)); echo "not ok $N - $1${2:+ # $2}"; }
check() { local name="$1"; shift; if "$@"; then ok "$name"; else not_ok "$name"; fi; }

COMPOSE=(docker compose -p "$PROJECT" -f "$TEST_DIR/compose.test.yml")
DRILL_COMPOSE=(docker compose -p "$DRILL_PROJECT" -f "$SCRIPTS/drill.compose.yml")
cleanup() {
  if ((UNIT_ONLY == 0)); then
    "${COMPOSE[@]}" down --volumes --remove-orphans >/dev/null 2>&1 || true
    "${DRILL_COMPOSE[@]}" down --volumes --remove-orphans >/dev/null 2>&1 || true
    docker volume rm -f "$DOC_VOL" "$RES_VOL" "${DRILL_PROJECT}_documents" "${DRILL_PROJECT}_resumes" >/dev/null 2>&1 || true
  fi
  if [[ -n "${BACKUP_TEST_KEEP_OUTPUT:-}" ]]; then
    # Debug aid: keep outputs, but never the keys.
    rm -rf -- "$T/keys"
    echo "# kept outputs in $T (keys deleted)"
  else
    rm -rf -- "$T"
  fi
}
trap cleanup EXIT

mode_of() { stat -f '%Lp' "$1" 2>/dev/null || stat -c '%a' "$1"; }
# Fails if any marker or secret shows up in the given files.
no_markers() {
  local f
  for f in "$@"; do
    [[ -f "$f" ]] || continue
    if grep -F -q -e "$MARK_PW" -e "$MARK_PROFILE" -e "$MARK_DOCNAME" -e "$MARK_RESNAME" -e "$MARK_URL" -e "$RECIPIENT" -e "AGE-SECRET-KEY" -e "$KEY" -e "$BOOTSTRAP_PW" "$f"; then
      return 1
    fi
  done
}
env_file() { # env_file PATH RECIPIENT DIR [owner_pw]
  cat >"$1" <<EOF
# test env, fake values only
POSTGRES_DB=job_assistant
DB_OWNER_ROLE=ja_owner
DB_OWNER_PASSWORD=${4-$MARK_PW}
MIGRATION_DATABASE_URL=$MARK_URL
BACKUP_AGE_RECIPIENT=$2
BACKUP_DIR=$3
BACKUP_COMPOSE_PROJECT=$PROJECT
BACKUP_DOCUMENT_VOLUME=$DOC_VOL
BACKUP_RESUME_VOLUME=$RES_VOL
EOF
}

# ---------------------------------------------------------------- unit tests
echo "# unit"
# shellcheck source=../lib.sh
. "$SCRIPTS/lib.sh"

epoch_ok=1
for ts in 19700101T000000Z 20000229T120000Z 20261023T010000Z 20261231T235959Z 21000301T000000Z; do
  want="$(TZ=UTC date -j -f '%Y%m%dT%H%M%SZ' "$ts" +%s 2>/dev/null || TZ=UTC date -d "$(echo "$ts" | sed -E 's/(....)(..)(..)T(..)(..)(..)Z/\1-\2-\3 \4:\5:\6/')" +%s)"
  [[ "$(eve_epoch_of_ts "$ts")" == "$want" ]] || epoch_ok=0
done
check "filename timestamps convert to epoch seconds like date(1)" test "$epoch_ok" = 1
check "malformed timestamps are rejected" bash -c '. "$1"; ! eve_epoch_of_ts 2026-10-23 && ! eve_epoch_of_ts 20261323T000000Z' _ "$SCRIPTS/lib.sh"

check "a real age recipient is accepted" eve_check_recipient "$RECIPIENT"
eve_check_recipient ""; rc=$?
check "an empty recipient is reported as missing (1)" test "$rc" = 1
bad_ok=1
bad_checksum="${RECIPIENT%?}$([[ "${RECIPIENT: -1}" == q ]] && echo p || echo q)"
for bad in "age1" "AGE1${RECIPIENT#age1}" "$bad_checksum" "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIexample" "${RECIPIENT} extra" "age1notakey" "age1$(printf 'b%.0s' {1..58})"; do
  eve_check_recipient "$bad"; rc=$?
  [[ "$rc" == 2 ]] || bad_ok=0
done
check "malformed recipients (bad checksum, wrong prefix, ssh key, trailing text, bad charset) are rejected (2)" test "$bad_ok" = 1

# Retention fixtures: names only, no docker.
R="$T/retention"
mkdir -p "$R"
now="$(eve_epoch_of_ts 20261123T010000Z)"
mkset() { local ts="$1"; for k in db:dump documents:tar resumes:tar; do echo x >"$R/eve-${k%%:*}-$ts.${k#*:}.age"; done; }
mkset 20261123T010000Z            # today
mkset 20261024T010001Z            # 29d 23h59m59s old: kept
mkset 20261024T005959Z            # 30 days + 1s: deleted
mkset 20260901T010000Z            # old: deleted
echo x >"$R/eve-db-20260801T010000Z.dump.age.partial"
echo x >"$R/notes.txt"
echo x >"$R/eve-db-20260101T010000Z.tar.age" # wrong extension for its kind: not ours, kept
echo x >"$R/eve-db-2026.dump.age"
echo x >"$R/backup.log"
touch -t 202611230100 "$R/eve-db-20260901T010000Z.dump.age" # a fresh mtime must not save an old name
del="$(eve_retention "$R" "$now" 30)"
left="$(cd "$R" && ls | sort | tr '\n' ' ')"
want_left="backup.log eve-db-2026.dump.age eve-db-20260101T010000Z.tar.age eve-db-20261024T010001Z.dump.age eve-db-20261123T010000Z.dump.age eve-documents-20261024T010001Z.tar.age eve-documents-20261123T010000Z.tar.age eve-resumes-20261024T010001Z.tar.age eve-resumes-20261123T010000Z.tar.age notes.txt "
check "retention deletes by file name only: 30d+1s and older go, 29d23h kept, others untouched" test "$left" = "$want_left"
check "retention reports the number deleted (6 old files + 1 leftover partial)" test "$del" = 7

R2="$T/retention2"
mkdir -p "$R2"
R="$R2"
mkset 20260101T010000Z
mkset 20260201T010000Z
echo x >"$R/eve-db-20260301T010000Z.dump.age"          # incomplete newer set (db only)
echo x >"$R/eve-documents-20260301T010000Z.tar.age"
del="$(eve_retention "$R2" "$now" 30)"
left="$(cd "$R2" && ls | sort | tr '\n' ' ')"
check "retention never deletes the newest complete set, even when it is older than 30 days" test "$left" = "eve-db-20260201T010000Z.dump.age eve-documents-20260201T010000Z.tar.age eve-resumes-20260201T010000Z.tar.age "
check "older and incomplete sets past 30 days are deleted around it" test "$del" = 5

# Env parsing: whitelisted keys only, never sourced.
cat >"$T/parse.env" <<'EOF'
BACKUP_DIR="/tmp/quoted dir"
BACKUP_AGE_RECIPIENT=$(touch /tmp/eve-backup-test-should-not-exist)
EVIL=$(touch /tmp/eve-backup-test-should-not-exist)
export POSTGRES_DB=job_assistant
EOF
parsed="$(env -i PATH="$PATH" HOME="$HOME" bash -c '. "$1"; eve_load_env "$2"; printf "%s|%s|%s|%s" "$BACKUP_DIR" "$BACKUP_AGE_RECIPIENT" "${EVIL-unset}" "$POSTGRES_DB"' _ "$SCRIPTS/lib.sh" "$T/parse.env")"
check "env file is parsed, not sourced: quotes stripped, no command substitution, unknown keys ignored" \
  test "$parsed" = '/tmp/quoted dir|$(touch /tmp/eve-backup-test-should-not-exist)|unset|job_assistant'
check "no command in the env file ran" test ! -e /tmp/eve-backup-test-should-not-exist

# Refusals: a fake docker records any call; none may happen.
FAKE="$T/fakebin"
mkdir -p "$FAKE"
printf '#!/bin/sh\necho "$@" >>"%s/docker.calls"\nexit 1\n' "$T" >"$FAKE/docker"
chmod 755 "$FAKE/docker"
refusal() { # refusal NAME RECIPIENT EXPECTED_REASON
  local d="$T/refuse-$1" out rc
  rm -f "$T/docker.calls"
  env_file "$T/refuse.env" "$2" "$d"
  out="$(env -i PATH="$FAKE:$PATH" HOME="$HOME" bash "$SCRIPTS/backup.sh" --nightly --env-file "$T/refuse.env" 2>&1)"
  rc=$?
  printf '%s\n' "$out" >"$T/refuse-$1.out"
  [[ "$rc" == 2 ]] && [[ "$out" == *"status=failed step=config reason=$3"* ]] && [[ ! -e "$d" ]] && [[ ! -e "$T/docker.calls" ]]
}
check "no recipient: exit 2, reason=no-recipient, nothing written, docker never called" refusal unset "" no-recipient
check "malformed recipient: exit 2, reason=bad-recipient, nothing written, docker never called" refusal bad "age1notavalidkey" bad-recipient
check "bad checksum recipient: exit 2, reason=bad-recipient" refusal checksum "$bad_checksum" bad-recipient
check "refusal output never echoes the bad recipient value" bash -c '! grep -q -e age1notavalidkey -e "$1" "$2"/refuse-*.out' _ "$bad_checksum" "$T"
env_file "$T/refuse.env" "$RECIPIENT" "$T/refuse-ret" && echo "BACKUP_RETENTION_DAYS=45" >>"$T/refuse.env"
out="$(env -i PATH="$FAKE:$PATH" HOME="$HOME" bash "$SCRIPTS/backup.sh" --env-file "$T/refuse.env" 2>&1)"; rc=$?
check "retention above ADR 0004's 30 days is refused (exit 2, reason=bad-retention)" bash -c '[[ $1 == 2 && $2 == *"reason=bad-retention"* ]] && [[ ! -e $3 ]]' _ "$rc" "$out" "$T/refuse-ret"
mkdir -p "$T/refuse-existing" && chmod 700 "$T/refuse-existing" && : >"$T/refuse-existing/backup.log"
env_file "$T/refuse.env" "" "$T/refuse-existing"
env -i PATH="$FAKE:$PATH" HOME="$HOME" bash "$SCRIPTS/backup.sh" --env-file "$T/refuse.env" >/dev/null 2>&1
check "with an existing backup.log, a refused run logs its status=failed line there" grep -q "status=failed step=config reason=no-recipient" "$T/refuse-existing/backup.log"

# restore.sh refuses live targets before contacting docker.
mkdir -p "$T/fakeset"
for k in db:dump documents:tar resumes:tar; do echo x >"$T/fakeset/eve-${k%%:*}-20261023T010000Z.${k#*:}.age"; done
live_refusal() {
  rm -f "$T/docker.calls"
  local out rc
  out="$(env -i PATH="$FAKE:$PATH" HOME="$HOME" bash "$SCRIPTS/restore.sh" --identity "$KEY" --set 20261023T010000Z --backup-dir "$T/fakeset" --no-verify-log "$@" 2>&1)"
  rc=$?
  [[ "$rc" == 2 && "$out" == *"status=refused reason=live-target"* && ! -e "$T/docker.calls" ]]
}
check "restore refuses target project eve" live_refusal --target-project eve --documents-dir "$T" --resumes-dir "$T"
check "restore refuses target project job-assistant" live_refusal --target-project job-assistant --documents-dir "$T" --resumes-dir "$T"
check "restore refuses volume job-assistant_document-data" live_refusal --target-project scratch --documents-volume job-assistant_document-data --resumes-volume scratch_r
check "restore refuses volume job-assistant_resume-data" live_refusal --target-project scratch --documents-volume scratch_d --resumes-volume job-assistant_resume-data
check "restore refuses any eve_* volume" live_refusal --target-project scratch --documents-volume eve_documents --resumes-volume scratch_r
out="$(env -i PATH="$FAKE:$PATH" HOME="$HOME" bash "$SCRIPTS/restore.sh" --target-project scratch --set 20261023T010000Z --backup-dir "$T/fakeset" --documents-dir "$T" --resumes-dir "$T" 2>&1)"
check "restore refuses without an identity file" test "$out" != "${out/reason=no-identity/}"
mkdir -p "$T/notempty" && echo x >"$T/notempty/f"
out="$(env -i PATH="$FAKE:$PATH" HOME="$HOME" bash "$SCRIPTS/restore.sh" --identity "$KEY" --target-project scratch --set 20261023T010000Z --backup-dir "$T/fakeset" --no-verify-log --documents-dir "$T/notempty" --resumes-volume scratch_r 2>&1)"
check "restore refuses a non-empty target directory" test "$out" != "${out/reason=target-dir-not-empty/}"
out="$(env -i PATH="$FAKE:$PATH" HOME="$HOME" bash "$SCRIPTS/restore-drill.sh" --identity "$KEY" --project eve --backup-dir "$T/fakeset" --set 20261023T010000Z 2>&1)"
check "restore drill refuses the eve project name" test "$out" != "${out/reason=live-project/}"
check "refusal outputs never contain the identity contents" bash -c '! grep -rq AGE-SECRET-KEY "$1"/refuse-*.out' _ "$T"

if ((UNIT_ONLY)); then
  echo "1..$N"
  echo "# pass=$PASS fail=$FAIL"
  ((FAIL == 0))
  exit
fi

# ---------------------------------------------------------- integration tests
echo "# integration (compose project $PROJECT)"
export BACKUP_TEST_BOOTSTRAP_PASSWORD="$BOOTSTRAP_PW"
"${COMPOSE[@]}" down --volumes --remove-orphans >/dev/null 2>&1 || true
"${DRILL_COMPOSE[@]}" down --volumes --remove-orphans >/dev/null 2>&1 || true
docker volume rm -f "$DOC_VOL" "$RES_VOL" >/dev/null 2>&1 || true
if ! "${COMPOSE[@]}" up -d --wait >/dev/null 2>&1; then echo "Bail out! compose up failed"; exit 1; fi
eve_wait_pg "$PROJECT" job_assistant test_bootstrap "$BOOTSTRAP_PW" || { echo "Bail out! test postgres not ready"; exit 1; }
PG="$(eve_pg_container "$PROJECT")" || { echo "Bail out! no test postgres"; exit 1; }
psql_boot() { docker exec -i -e PGPASSWORD="$BOOTSTRAP_PW" "$PG" psql -X -q -At -v ON_ERROR_STOP=1 -U test_bootstrap -d job_assistant "$@"; }
psql_owner() { docker exec -i -e PGPASSWORD="$MARK_PW" "$PG" psql -X -q -At -v ON_ERROR_STOP=1 -U ja_owner -d job_assistant "$@"; }

# Fake schema shaped like Eve's: owner role owns the database, public tables and pgboss.
psql_boot >/dev/null <<SQL
CREATE ROLE ja_owner LOGIN PASSWORD '$MARK_PW';
ALTER DATABASE job_assistant OWNER TO ja_owner;
SQL
psql_owner >/dev/null <<SQL
CREATE SCHEMA pgboss;
CREATE TABLE pgboss.job (id bigserial primary key, name text, data jsonb);
CREATE TABLE public.resume_upload (id text primary key, original_filename text not null, storage_name text not null unique);
CREATE TABLE public.career_profile_version (id serial primary key, content text);
CREATE TABLE public.tailored_document (id text primary key, pdf_storage_name text not null, docx_storage_name text not null);
CREATE TABLE public.empty_table (id int);
INSERT INTO public.resume_upload VALUES ('r1', '$MARK_RESNAME', 'r1.pdf'), ('r2', 'cv.docx', 'r2.docx');
INSERT INTO public.career_profile_version (content) SELECT '$MARK_PROFILE ' || g FROM generate_series(1, 250) g;
INSERT INTO public.tailored_document VALUES ('d1', 'd1.pdf', 'd1.docx'), ('d2', '$MARK_DOCNAME', 'd2.docx');
INSERT INTO pgboss.job (name, data) SELECT 'expiry', jsonb_build_object('note', '$MARK_PROFILE') FROM generate_series(1, 7);
SQL

# Fake volumes shaped like the api's: node-owned (1000), directories 0700, files 0600.
docker volume create --label "com.docker.compose.project=$PROJECT" "$DOC_VOL" >/dev/null
docker volume create --label "com.docker.compose.project=$PROJECT" "$RES_VOL" >/dev/null
docker run --rm --network none -e MD="$MARK_DOCNAME" -e MP="$MARK_PROFILE" -v "$DOC_VOL:/d" -v "$RES_VOL:/r" --entrypoint sh postgres:17-alpine -c '
  set -e
  for n in d1.pdf d1.docx "$MD" d2.docx orphan.pdf; do printf "%s fake document %s\n" "$MP" "$n" >"/d/$n"; done
  mkdir -p "/d/nested dir/deeper" && echo nested >"/d/nested dir/deeper/a file.txt"
  ln -s d1.pdf /d/link-not-counted
  for n in r1.pdf r2.docx; do printf "%s fake resume\n" "$MP" >"/r/$n"; done
  chown -R 1000:1000 /d /r; find /d /r -type d -exec chmod 700 {} +; find /d /r -type f -exec chmod 600 {} +' >/dev/null
SRC_DOCS=6 SRC_RES=2

B="$T/backups"
env_file "$T/test.env" "$RECIPIENT" "$B"
# A leftover from an old killed run and an old complete set: retention must clean both.
mkdir -p "$B" && chmod 700 "$B"
for k in db:dump documents:tar resumes:tar; do echo old >"$B/eve-${k%%:*}-20200101T010000Z.${k#*:}.age"; done
echo old >"$B/eve-documents-20200102T010000Z.tar.age.partial"
echo keep >"$B/my-notes.txt"

run_backup() { # run_backup OUTFILE [args...]; returns the exit code
  local outf="$1"; shift
  env -i PATH="$PATH" HOME="$HOME" bash "$SCRIPTS/backup.sh" --env-file "$T/test.env" "$@" >"$outf" 2>&1
}
# The folder already exists here (it holds the old files); creation is tested below.
run_backup "$T/run1.out" --nightly; rc=$?
check "nightly backup exits 0" test "$rc" = 0
SET1="$(sed -nE 's/.* status=ok set=([0-9]{8}T[0-9]{6}Z) .*/\1/p' "$T/run1.out" | tail -n 1)"
check "a status=ok line names the set" test -n "$SET1"
check "three encrypted files exist with the UTC set name" test -s "$B/eve-db-$SET1.dump.age" -a -s "$B/eve-documents-$SET1.tar.age" -a -s "$B/eve-resumes-$SET1.tar.age"
modes_ok=1
for f in "$B"/eve-*-"$SET1".*.age "$B/backup.log"; do [[ "$(mode_of "$f")" == 600 ]] || modes_ok=0; [[ -O "$f" ]] || modes_ok=0; done
check "backup files and backup.log are 0600 and owned by the runner" test "$modes_ok" = 1
check "BACKUP_DIR is 0700" test "$(mode_of "$B")" = 700
check "no *.partial, lock or work dir is left behind" bash -c '! ls -A "$1" | grep -q -e "\.partial$" -e "^\.backup\.lock$" -e "^\.work\."' _ "$B"
check "old set (2020) and the leftover partial were deleted; unrelated file kept" bash -c '! ls "$1" | grep -q 20200 && test -f "$1/my-notes.txt"' _ "$B"
check "status line reports deleted=4" grep -q " status=ok .* deleted=4 " "$T/run1.out"
check "every encrypted file starts with the age header (no plaintext on disk)" bash -c 'for f in "$1"/eve-*-"$2".*.age; do head -c 21 "$f" | grep -q "age-encryption.org/v1" || exit 1; done' _ "$B" "$SET1"
check "the dump cannot be decrypted with a different key" bash -c '! age -d -i "$1" "$2" >/dev/null 2>&1' _ "$OTHER_KEY" "$B/eve-db-$SET1.dump.age"
list="$(age -d -i "$KEY" "$B/eve-db-$SET1.dump.age" | docker exec -i "$PG" pg_restore --list 2>/dev/null)"; lrc=$?
check "pg_restore --list succeeds on the decrypted dump" test "$lrc" = 0 -a -n "$list"
check "the dump includes the pgboss schema" test "$(printf '%s\n' "$list" | grep -c 'SCHEMA - pgboss')" -ge 1
check "the dump holds objects owned by ja_owner (the run logs in as the owner role with its password; see the wrong-password test)" test "$(printf '%s\n' "$list" | grep -c 'TABLE public resume_upload ja_owner')" = 1
docn="$(age -d -i "$KEY" "$B/eve-documents-$SET1.tar.age" | tar -tvf - | grep -c '^-')"
resn="$(age -d -i "$KEY" "$B/eve-resumes-$SET1.tar.age" | tar -tvf - | grep -c '^-')"
check "documents archive holds exactly the volume's regular files ($SRC_DOCS)" test "$docn" = "$SRC_DOCS"
check "resumes archive holds exactly the volume's regular files ($SRC_RES)" test "$resn" = "$SRC_RES"
check "the log reports the same file counts and table/row totals" grep -q " status=ok set=$SET1 .* documents_files=$SRC_DOCS resumes_files=$SRC_RES tables=5 rows=261 " "$B/backup.log"
check "archives keep relative paths (nested dir with spaces)" bash -c 'age -d -i "$1" "$2" | tar -tf - | grep -qx "./nested dir/deeper/a file.txt"' _ "$KEY" "$B/eve-documents-$SET1.tar.age"
check "the database step is logged before the documents and resumes steps" bash -c 'grep -n "step=" "$1" | grep -E "step=(db|documents|resumes) status=done" | cut -d" " -f4 | tr "\n" " " | grep -q "step=db step=documents step=resumes"' _ "$T/run1.out"
check "log and stdout lines are the same" bash -c 'diff <(grep "set=$2\| step=db\| step=documents\| step=resumes" "$1/backup.log" | tail -n 5) <(tail -n 5 "$3") >/dev/null' _ "$B" "$SET1" "$T/run1.out"
check "log scrub: no password, URL, recipient, identity, profile text or file names in log or stdout" no_markers "$B/backup.log" "$T/run1.out"
check "log lines hold only whitelisted fields" bash -c '! grep -vE "^[0-9TZ:-]+ eve-backup mode=(nightly|on-demand)( (step|status|set|reason|seconds|bytes|tables|rows|counts|files|db_bytes|documents_bytes|resumes_bytes|documents_files|resumes_files|deleted)=[A-Za-z0-9_.-]+)+$" "$1"' _ "$B/backup.log"

# Status check (B.12).
st="$(env -i PATH="$PATH" HOME="$HOME" bash "$SCRIPTS/backup-status.sh" --backup-dir "$B" --env-file /dev/null)"; src=$?
check "backup-status: fresh after a run, exit 0, prints the last result line" bash -c '[[ $1 == 0 && $2 == *"status=ok set="* && $2 == *"fresh=yes"* ]]' _ "$src" "$st"
S="$T/stale" && mkdir -p "$S" && grep " status=ok " "$B/backup.log" | tail -n 1 | sed -E "s/^[^ ]+/$(date -u -v-27H +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -d '27 hours ago' +%Y-%m-%dT%H:%M:%SZ)/" >"$S/backup.log"
env -i PATH="$PATH" HOME="$HOME" bash "$SCRIPTS/backup-status.sh" --backup-dir "$S" --env-file /dev/null >"$T/stale.out"; src=$?
check "backup-status: last ok 27 h ago is stale (exit 1, fresh=no)" bash -c '[[ $1 == 1 ]] && grep -q "fresh=no last_ok_hours=27 max_hours=26" "$2"' _ "$src" "$T/stale.out"
grep " status=ok " "$B/backup.log" | tail -n 1 | sed -E "s/^[^ ]+/$(date -u -v-25H +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -d '25 hours ago' +%Y-%m-%dT%H:%M:%SZ)/" >"$S/backup.log"
env -i PATH="$PATH" HOME="$HOME" bash "$SCRIPTS/backup-status.sh" --backup-dir "$S" --env-file /dev/null >/dev/null; src=$?
check "backup-status: last ok 25 h ago is fresh (exit 0)" test "$src" = 0

# Folder creation with 0700 when missing.
B2="$T/new/nested/backups"
env_file "$T/test2.env" "$RECIPIENT" "$B2"
env -i PATH="$PATH" HOME="$HOME" bash "$SCRIPTS/backup.sh" --env-file "$T/test2.env" >"$T/run2.out" 2>&1; rc=$?
check "on-demand backup into a missing folder: exit 0, folder created 0700" test "$rc" = 0 -a "$(mode_of "$B2" 2>/dev/null)" = 700
check "on-demand runs log mode=on-demand" grep -q "mode=on-demand status=ok" "$B2/backup.log"

# Default BACKUP_DIR is ~/eve-backups (HOME pointed at a temp dir).
HOMET="$T/home" && mkdir -p "$HOMET"
env_file "$T/test3.env" "$RECIPIENT" ""
env -i PATH="$PATH" HOME="$HOMET" bash "$SCRIPTS/backup.sh" --env-file "$T/test3.env" >/dev/null 2>&1; rc=$?
check "unset BACKUP_DIR defaults to ~/eve-backups" test "$rc" = 0 -a -f "$HOMET/eve-backups/backup.log"

# Lock (B.8).
mkdir "$B/.backup.lock" && echo "$$" >"$B/.backup.lock/pid"
before="$(ls "$B" | grep -c '\.age$')"
run_backup "$T/lock.out"; rc=$?
check "a held lock refuses the run: exit 3, step=lock reason=busy, nothing written" bash -c '[[ $1 == 3 ]] && grep -q "status=failed step=lock reason=busy" "$2" && [[ $(ls "$3" | grep -c "\.age$") == $4 ]]' _ "$rc" "$T/lock.out" "$B" "$before"
check "the refused run leaves the other run's lock in place" test -f "$B/.backup.lock/pid"
echo 999999 >"$B/.backup.lock/pid"
run_backup "$T/stale-lock.out"; rc=$?
check "a stale lock (dead pid) is taken over: exit 0" test "$rc" = 0
rm -rf "$B/.backup.lock"
# Two runs at once: start one, wait until it holds the lock, start the second.
( run_backup "$T/conc1.out"; echo $? >"$T/conc1.rc" ) &
for _ in $(seq 100); do [[ -d "$B/.backup.lock" ]] && break; sleep 0.05; done
run_backup "$T/conc2.out"; echo $? >"$T/conc2.rc"
wait
check "concurrent runs: the first succeeds, the second refuses with exit 3" test "$(cat "$T/conc1.rc") $(cat "$T/conc2.rc")" = "0 3"

# Failures: exit non-zero, one status=failed line, no partials, nothing deleted.
count_age() { ls "$B" | grep -c '\.age$'; }
before="$(count_age)"
env_file "$T/badpw.env" "$RECIPIENT" "$B" "wrong-$MARK_PW"
env -i PATH="$PATH" HOME="$HOME" bash "$SCRIPTS/backup.sh" --env-file "$T/badpw.env" >"$T/badpw.out" 2>&1; rc=$?
check "wrong owner password: exit 1, step=db, no new files, no partials" bash -c '[[ $1 == 1 ]] && grep -q "status=failed step=db reason=" "$2" && [[ $(ls "$3" | grep -c "\.age$") == $4 ]] && ! ls -A "$3" | grep -q partial' _ "$rc" "$T/badpw.out" "$B" "$before"
check "the failed run never prints the password it tried" no_markers "$T/badpw.out" "$B/backup.log"
sed -i.bak "s/^BACKUP_RESUME_VOLUME=.*/BACKUP_RESUME_VOLUME=${PROJECT}_missing/" "$T/test.env" && rm -f "$T/test.env.bak"
# An old set that retention would delete must survive a failed run.
for k in db:dump documents:tar resumes:tar; do echo old >"$B/eve-${k%%:*}-20200301T010000Z.${k#*:}.age"; done
run_backup "$T/novol.out"; rc=$?
check "missing resumes volume: exit 1, step=resumes reason=no-volume, the volume is not created" bash -c '[[ $1 == 1 ]] && grep -q "status=failed step=resumes reason=no-volume" "$2" && ! docker volume inspect "$3" >/dev/null 2>&1' _ "$rc" "$T/novol.out" "${PROJECT}_missing"
check "a failed run deletes nothing (old set kept) and leaves no partials" bash -c 'test -f "$1/eve-db-20200301T010000Z.dump.age" && ! ls -A "$1" | grep -q partial' _ "$B"
check "exactly one final status line per failed run" test "$(grep -c 'status=failed' "$T/novol.out")" = 1
sed -i.bak "s/^BACKUP_RESUME_VOLUME=.*/BACKUP_RESUME_VOLUME=$RES_VOL/" "$T/test.env" && rm -f "$T/test.env.bak"
sed -i.bak "s/^BACKUP_COMPOSE_PROJECT=.*/BACKUP_COMPOSE_PROJECT=ja-ops-backup-test-absent/" "$T/test.env" && rm -f "$T/test.env.bak"
run_backup "$T/nopg.out"; rc=$?
check "stack down: exit 1, step=db reason=no-postgres" bash -c '[[ $1 == 1 ]] && grep -q "status=failed step=db reason=no-postgres" "$2"' _ "$rc" "$T/nopg.out"
sed -i.bak "s/^BACKUP_COMPOSE_PROJECT=.*/BACKUP_COMPOSE_PROJECT=$PROJECT/" "$T/test.env" && rm -f "$T/test.env.bak"
# Interrupt mid-run: the db step's partial must never look complete.
( run_backup "$T/kill.out" ) &
kpid=$!
for _ in $(seq 200); do ls "$B" | grep -q '\.partial$' && break; sleep 0.02; done
saw_partial="$(ls "$B" | grep -c '\.partial$' || true)"
pkill -TERM -P "$kpid" bash 2>/dev/null || true
wait "$kpid" 2>/dev/null
check "an interrupted run leaves no *.partial and no lock" bash -c '! ls -A "$1" | grep -q -e partial -e "^\.backup\.lock$"' _ "$B"
check "files are written as *.partial while their pipeline runs" test "$saw_partial" -ge 1
echo "# saw_partial=$saw_partial"

# Restore drill (B.10): isolated postgres and volumes, counts and references.
LATEST="$(sed -nE 's/.* status=ok set=([0-9]{8}T[0-9]{6}Z) .*/\1/p' "$B/backup.log" | tail -n 1)"
env -i PATH="$PATH" HOME="$HOME" bash "$SCRIPTS/restore-drill.sh" --identity "$KEY" --backup-dir "$B" --project "$DRILL_PROJECT" --env-file /dev/null >"$T/drill.out" 2>&1; rc=$?
check "restore drill of the latest set exits 0" test "$rc" = 0
check "drill restored the newest status=ok set" grep -q "eve-drill status=ok set=$LATEST " "$T/drill.out"
check "drill: table count, row total and per-table digest matched backup.log" grep -q "eve-restore status=ok set=$LATEST verified=backup-log tables=5 rows=261 documents_files=$SRC_DOCS resumes_files=$SRC_RES " "$T/drill.out"
check "drill: every resume_upload and tailored_document row points at a restored file" grep -q "step=references resume_refs=2 resume_missing=0 document_refs=4 document_missing=0" "$T/drill.out"
check "drill removed its project and volumes" bash -c '[[ -z $(docker ps -aq --filter label=com.docker.compose.project=$1) ]] && ! docker volume inspect $1_documents >/dev/null 2>&1' _ "$DRILL_PROJECT"
check "drill output holds no markers, identity or recipient" no_markers "$T/drill.out"

# Negative drill: a row that points at a missing file must fail the check.
psql_owner -c "INSERT INTO public.resume_upload VALUES ('r3', 'x.pdf', 'r3-missing.pdf')" >/dev/null
run_backup "$T/run-dangling.out"; rc=$?
env -i PATH="$PATH" HOME="$HOME" bash "$SCRIPTS/restore-drill.sh" --identity "$KEY" --backup-dir "$B" --project "$DRILL_PROJECT" --env-file /dev/null >"$T/drill-bad.out" 2>&1; rc2=$?
check "drill fails (exit 1) when a résumé row points at a file missing from the backup" bash -c '[[ $1 == 0 && $2 == 1 ]] && grep -q "resume_missing=1" "$3" && grep -q "reason=mismatch,resume-files-missing" "$3"' _ "$rc" "$rc2" "$T/drill-bad.out"
psql_owner -c "DELETE FROM public.resume_upload WHERE id = 'r3'" >/dev/null

# Count mismatch: a backup.log line that disagrees with the restored data must fail.
cp "$B/backup.log" "$T/backup.log.orig"
sed -i.bak -E "/ status=ok set=$LATEST /s/ rows=261 / rows=262 /" "$B/backup.log" && rm -f "$B/backup.log.bak"
env -i PATH="$PATH" HOME="$HOME" bash "$SCRIPTS/restore-drill.sh" --identity "$KEY" --backup-dir "$B" --set "$LATEST" --project "$DRILL_PROJECT" --env-file /dev/null >"$T/drill-rows.out" 2>&1; rc=$?
check "restore fails when the restored row total differs from backup.log" bash -c '[[ $1 == 1 ]] && grep -q "reason=mismatch,rows" "$2"' _ "$rc" "$T/drill-rows.out"
cp "$T/backup.log.orig" "$B/backup.log"

# Restore into host directories (volume-free path) with explicit files.
mkdir -p "$T/rd" "$T/rr"
"${DRILL_COMPOSE[@]}" up -d --wait >/dev/null 2>&1
eve_wait_pg "$DRILL_PROJECT" job_assistant postgres || echo "# drill postgres not ready"
env -i PATH="$PATH" HOME="$HOME" bash "$SCRIPTS/restore.sh" --identity "$KEY" --target-project "$DRILL_PROJECT" --target-db-user postgres \
  --db "$B/eve-db-$LATEST.dump.age" --documents "$B/eve-documents-$LATEST.tar.age" --resumes "$B/eve-resumes-$LATEST.tar.age" --backup-dir "$B" \
  --documents-dir "$T/rd" --resumes-dir "$T/rr" >"$T/restore-dirs.out" 2>&1; rc=$?
check "restore with file paths into empty host directories exits 0 and verifies" bash -c '[[ $1 == 0 ]] && grep -q "status=ok .* verified=backup-log" "$2"' _ "$rc" "$T/restore-dirs.out"
check "restored document bytes equal the source" bash -c 'grep -q "fake document d1.pdf" "$1/d1.pdf"' _ "$T/rd"
env -i PATH="$PATH" HOME="$HOME" bash "$SCRIPTS/restore.sh" --identity "$KEY" --target-project "$DRILL_PROJECT" --target-db-user postgres --set "$LATEST" --backup-dir "$B" \
  --documents-volume "${DRILL_PROJECT}_x1" --resumes-volume "${DRILL_PROJECT}_x2" >"$T/restore-again.out" 2>&1; rc=$?
check "restore refuses a target database that already has tables" bash -c '[[ $1 == 1 ]] && grep -q "reason=target-db-not-empty" "$2"' _ "$rc" "$T/restore-again.out"
check "restore outputs hold no markers" no_markers "$T/restore-dirs.out" "$T/restore-again.out" "$T/drill-bad.out" "$T/drill-rows.out"
"${DRILL_COMPOSE[@]}" down --volumes --remove-orphans >/dev/null 2>&1
docker volume rm -f "${DRILL_PROJECT}_x1" "${DRILL_PROJECT}_x2" >/dev/null 2>&1 || true

check "no backup run anywhere in this suite printed a marker" no_markers "$T"/*.out "$B/backup.log" "$B2/backup.log"

echo "1..$N"
echo "# pass=$PASS fail=$FAIL"
((FAIL == 0))
