# Backups and restore

Eve keeps everything in one Postgres database and its file volumes: two flat volumes before the EPIC-0002 A2 deploy, plus the per-Candidate volume after it. This page covers the nightly encrypted backup of all of them, the on-demand backup before a deploy, checking that last night's run worked, restoring, the monthly restore drill, and getting the files off the machine.

Brief: [backups-brief.md](backups-brief.md) (B.1 to B.14). Decisions: ADR 0004 (nightly backups, kept at most 30 days) and ADR 0008 (evidence snapshots fall under the same 30-day rule).

## What a backup is

Each run writes one set of three files, or four after the EPIC-0002 A2 deploy, into `BACKUP_DIR` (default `~/eve-backups`). The names carry the UTC time of the run:

| File | Contents |
|---|---|
| `eve-db-20261023T010000Z.dump.age` | `pg_dump -Fc` of `POSTGRES_DB`, as `DB_OWNER_ROLE` (not the bootstrap superuser). Includes the `pgboss` schema. |
| `eve-candidates-20261023T010000Z.tar.age` | From EPIC-0002 A2: tar of the `job-assistant_candidate-data` volume (`<candidate_id>/{resumes,documents,exports}` and the `.storage-migrated` marker), mounted read-only. Written only when that volume exists; before the A2 deploy the run logs `step=candidates status=skipped reason=no-volume`. |
| `eve-documents-20261023T010000Z.tar.age` | Tar of the `job-assistant_document-data` volume (tailored documents), mounted read-only. |
| `eve-resumes-20261023T010000Z.tar.age` | Tar of the `job-assistant_resume-data` volume (uploaded résumés), mounted read-only. |

How it works:

- The flat document and resume archives stay in every set. Before `storage:migrate` they hold every file. After it they are empty (0 files), and the files are in the candidates archive. A restore therefore works for sets from either side of the A2 deploy.
- The database is dumped first, then the volumes (candidates, documents, resumes). A restored set can hold orphan files, which the expiry sweep removes later. It cannot hold a row that points at a file that existed when the dump was taken but is missing from the archive.
- Each stream goes straight from `docker exec` or `docker run` into `age -r "$BACKUP_AGE_RECIPIENT"`. No plaintext touches the disk.
- Each file is written as `*.partial` and renamed only after its pipeline succeeds. An interrupted run never leaves a file that looks complete.
- The run sets `umask 077`. `BACKUP_DIR` is `0700`, and every file and `backup.log` is `0600`, owned by the user who runs it.
- The row counts are taken inside the same snapshot as the dump. The restore check then compares like with like.
- A lock folder (`BACKUP_DIR/.backup.lock`, with the run's pid in `.backup.lock/pid`) stops two runs from overlapping. It is taken with `mkdir`, which is atomic on every filesystem (including ExFAT and FAT32 USB disks), and needs no hard links. The second run exits 3 with `step=lock reason=busy`. A lock whose pid is gone, or is no longer a `backup.sh` process, is taken over; only one run at a time may do that (it holds `.backup.lock.takeover` meanwhile). A lock folder without a pid counts as busy for 10 minutes, since a run may be starting.
- After a run is killed (even with `kill -9`), the next run cleans up under the lock: the dead run's `.work.*` folder and its helper containers (labelled `eve.backup.helper=1` and with a key for this `BACKUP_DIR`). The dead run's `*.partial` files stay until the next **successful** run, whose retention step removes them. A run that fails deletes nothing. The partials hold only ciphertext.
- The helper containers run with `--log-driver none`. Their output is the plaintext tar, and any Docker log driver would copy it to the Docker host disk or ship it elsewhere.
- The run refuses to follow a symlinked `backup.log`, and it creates each `.partial` without overwriting an existing path.
- Retention runs only after a complete set is written. It deletes any backup file whose **file-name** timestamp is more than 30 days old, plus any `*.partial` left by a killed run. It goes by the name, not the mtime, because sync tools change mtimes. It never deletes the newest complete set, and it never deletes a file that does not match the backup name pattern. A failed run deletes nothing.
- The private key is never needed on the server. Only the public key (`age1…`) goes in `.env`.

## Install

1. Install `age` on the host (version 1.1 or newer):
   - Debian/Ubuntu: `sudo apt install age`
   - macOS: `brew install age`
   - Other: download a release from https://github.com/FiloSottile/age/releases and put `age` on the `PATH`.
2. On **your own computer, not the server**, create the key pair:

   ```sh
   age-keygen -o ~/eve-backup-identity.txt
   ```

   It prints `Public key: age1…`. Keep `~/eve-backup-identity.txt` safe and **off the server** (a password manager or an offline disk). Without it, no backup can be restored. If you lose it, every existing backup is unreadable.
3. In the server's `.env`, set the public key only. Leave `BACKUP_DIR` empty for `~/eve-backups`:

   ```sh
   BACKUP_AGE_RECIPIENT=age1...
   BACKUP_DIR=
   ```

   Keep comments on their own lines. The scripts read each `KEY=value` line by these rules:

   - Spaces and tabs around the value are removed.
   - An unquoted value ends at the first space or tab that is followed by `#`. That `#` and the rest of the line are dropped.
   - A `#` with no space or tab before it is part of the value (`pa#ss` stays `pa#ss`).
   - A value that is only a comment (`KEY=   # note`) is empty.
   - A value in `"double"` or `'single'` quotes is kept exactly, `#` and spaces included. Anything after the closing quote is dropped. There are no escapes and no `$VAR` expansion.
   - Only the `BACKUP_*`, `POSTGRES_DB`, `DB_OWNER_ROLE` and `DB_OWNER_PASSWORD` keys are read. The file is parsed, never run as shell code.

   `docker compose` reads the same file a little differently: it keeps a comment-only value, and a tab before `#`, as part of the value. No compose service uses the `BACKUP_*` keys, so this changes nothing for the stack.

   `.env.example` lists the optional keys (`BACKUP_RETENTION_DAYS`, `BACKUP_COMPOSE_PROJECT`, `BACKUP_DOCUMENT_VOLUME`, `BACKUP_RESUME_VOLUME`, `BACKUP_CANDIDATE_VOLUME`, `BACKUP_HELPER_IMAGE`). The defaults match `docker-compose.yml`.
4. Run one backup by hand from the repository folder, with the stack up:

   ```sh
   scripts/backup/backup.sh --on-demand
   ```

   It must end with a line containing `status=ok`. Run it as the user who will own the files, not with `sudo`. That user needs to run `docker` and `age`.

The scripts read only these keys from `.env`: `BACKUP_*`, `POSTGRES_DB`, `DB_OWNER_ROLE` and `DB_OWNER_PASSWORD`. They parse the file and never source it. Variables already set in the environment win over `.env`. Use `--env-file PATH` for a different file.

The script refuses to start when `BACKUP_AGE_RECIPIENT` is missing (`reason=no-recipient`) or is not a valid age public key (`reason=bad-recipient`). It exits 2 before it touches Docker, and it writes nothing.

## Schedule (02:00 WAT)

The nightly run is at 02:00 WAT (Africa/Lagos, UTC+1, no daylight saving), which is 01:00 UTC. That is before the worker's 03:00 WAT expiry job. Check the host clock with `timedatectl` (Linux) or `date +%Z`. Then add **one** of these lines with `crontab -e` as the backup user. Replace `/srv/eve` with the repository path.

Host clock in **UTC**:

```cron
PATH=/usr/local/bin:/usr/bin:/bin
0 1 * * * cd /srv/eve && scripts/backup/backup.sh --nightly >/dev/null 2>&1
```

Host clock in **Africa/Lagos**:

```cron
PATH=/usr/local/bin:/usr/bin:/bin
0 2 * * * cd /srv/eve && scripts/backup/backup.sh --nightly >/dev/null 2>&1
```

Notes:

- Cron's default `PATH` often misses `docker` or `age`. Keep the `PATH=` line, and add the folder of `command -v age` if it is somewhere else.
- The output already goes to `BACKUP_DIR/backup.log`, so the lines above discard stdout. For cron mail on failure, set `MAILTO=you@example.com` above the line and end it with `>/dev/null 2>&1 || echo "eve backup failed: see backup.log"`.
- To stop backups, delete the line.
- A macOS dev machine is usually asleep at 02:00, so cron there skips the run. Use a launchd `StartCalendarInterval` job instead, or simply run the on-demand command.

## On-demand backup (before a deploy or migration)

```sh
scripts/backup/backup.sh --on-demand
```

It uses the same encryption, names, modes, log and retention as the nightly run, and logs `mode=on-demand`. The EPIC-0002 deploy steps that need this backup first are in [deploy.md](deploy.md).

After the EPIC-0002 A2 deploy, stored files live in `job-assistant_candidate-data`, which this script does not archive yet. See deploy.md, "After A2: backups miss the new root". If the nightly run is busy, the command exits 3. Wait and run it again.

Exit codes: `0` ok, `1` a step failed, `2` configuration refused, `3` another run holds the lock.

## Is last night's backup OK?

Print the last result line, and check that the last `status=ok` is less than 26 hours old:

```sh
scripts/backup/backup-status.sh
```

It exits 0 when it is fresh. It exits 1 when there is no successful run in the last 26 hours, or when the newest run failed. This makes it easy to wire into any monitor. Use `--max-age-hours N` to change the window. Without the script:

```sh
grep -E 'status=(ok|failed)' ~/eve-backups/backup.log | tail -n 1   # use your BACKUP_DIR if you set one
```

The log holds only times, the run mode, step names, durations, encrypted byte sizes, file counts, the table count, the total row count, a 16-character digest of the per-table counts, and the number of files retention deleted. It never holds passwords, connection URLs, the age key, file names from inside the volumes, or any row values. A failure ends with exactly one line:

```text
... eve-backup mode=nightly status=failed step=<config|lock|db|documents|resumes|encrypt|retention> reason=<code> seconds=N
```

| `step` / `reason` | Meaning | What to do |
|---|---|---|
| `config` / `no-recipient`, `bad-recipient` | `BACKUP_AGE_RECIPIENT` is empty or not an `age1…` public key. | Fix `.env`. |
| `config` / `no-age`, `no-docker` | The tool is not on cron's `PATH`. | Fix the `PATH=` line in the crontab. |
| `lock` / `busy` | Another backup is running. | Wait. |
| `db` / `no-postgres` | The `eve` stack's postgres is not running. | `docker compose up -d`. |
| `db` / `connect`, `pg_dump`, `count` | The owner role could not connect or dump. | Check `DB_OWNER_ROLE` and `DB_OWNER_PASSWORD`. |
| `documents`, `resumes` / `no-volume` | The volume does not exist. | Check the volume names. The script never creates one. |
| `encrypt` / `age` | `age` failed (for example, the disk is full). | Check the free space in `BACKUP_DIR`. |

## Restore

`scripts/backup/restore.sh` decrypts a set with your identity file and restores it:

1. It runs `pg_restore --no-owner --no-acl --exit-on-error` into the postgres of a target compose project.
2. It unpacks the two archives into target volumes or into empty host folders.
3. It checks the result:
   - the table count, the total rows and the per-table count digest match the set's `status=ok` line in `backup.log`;
   - the document and résumé file counts match that line;
   - every `resume_upload.storage_name` and every `tailored_document` PDF and DOCX name exists in the restored folders.

The target database must exist and contain no tables. Target volumes and folders must be empty. The identity file is read by `age` only. It is never copied, printed or logged. Bring it onto the machine for the restore and remove it afterwards.

By default, `restore.sh` refuses the live project (`eve`, `job-assistant`) and the live volumes (`job-assistant_*`, `eve_*`) before it contacts Docker. Restoring over live data is covered only in the disaster runbook below.

`--no-owner --no-acl` means the restored objects belong to `--target-db-user`. The drill uses the drill database's own superuser, so nothing needs to exist first. For the real disaster restore, run `provision-roles` first and restore as `DB_OWNER_ROLE`. `migrate` then re-applies the runtime role's grants (see the runbook).

`restore.sh` reads `BACKUP_DIR` and the configured names from `.env` (or `--env-file PATH`). Besides the default names, it refuses, in any letter case:

- any `eve*`, `job-assistant*` or `job_assistant*` project or volume;
- the configured `BACKUP_COMPOSE_PROJECT`, `BACKUP_DOCUMENT_VOLUME`, `BACKUP_RESUME_VOLUME` and `BACKUP_CANDIDATE_VOLUME`.

For a set with a candidates archive, `restore.sh` needs `--candidates-volume V` or `--candidates-dir D` and refuses without one (`reason=no-candidates-target`). It also refuses a set whose `backup.log` line counts candidates files when that archive is missing. Each `resume_upload` and `tailored_document` row must resolve either to its flat file (pre-A2 set) or to `<candidate_id>/resumes/<name>` or `<candidate_id>/documents/<name>` in the candidates target. A file in another Candidate's folder does not count. For an older three-file set, the step logs `step=candidates status=skipped reason=no-archive`.

The drill applies the same project rule. It also refuses a project that already has containers or file volumes it did not create itself (it labels its own with `eve.backup.drill=1`).

Run `scripts/backup/restore.sh --help` for every option.

## Restore drill (monthly)

Do this once a month, and after any change to the backup scripts. It restores the newest successful set into a throwaway Postgres and three throwaway volumes (documents, resumes, candidates) (compose project `ja-ops-backup-drill`, file `scripts/backup/drill.compose.yml`, no published ports, no network route out). It runs every check above, then removes the project and its volumes. It never touches the live stack.

1. Copy your identity file to the machine that holds the backups, for example to `~/drill-identity.txt`. Run `chmod 600` on it.
2. From the repository folder, run:

   ```sh
   scripts/backup/restore-drill.sh --identity ~/drill-identity.txt
   ```

   Use `--set 20261023T010000Z` for a specific set, and `--backup-dir DIR` if `BACKUP_DIR` is not in `.env`.
3. Expected result. Every line holds counts only:

   ```text
   eve-drill step=start project=ja-ops-backup-drill set=...
   eve-restore step=db status=done tables=N rows=N counts=...
   eve-restore step=documents status=done files=N
   eve-restore step=resumes status=done files=N
   eve-restore step=candidates status=done files=N        (after A2; before it: status=skipped reason=no-archive)
   eve-restore step=references resume_refs=N resume_missing=0 document_refs=N document_missing=0
   eve-restore status=ok set=... verified=backup-log tables=N rows=N documents_files=N resumes_files=N candidates_files=N ...
   eve-drill status=ok set=... project=ja-ops-backup-drill
   ```

   Exit 0 means the backup is restorable. Anything else ends with `status=failed step=... reason=...`. `reason=mismatch,...` names what differs.
4. Delete the identity file again: `rm ~/drill-identity.txt`.
5. Note the date and the result. Use `--keep` if you want to look around in the drill database first. Then remove it with `docker compose -p ja-ops-backup-drill -f scripts/backup/drill.compose.yml down --volumes && docker volume rm ja-ops-backup-drill_documents ja-ops-backup-drill_resumes ja-ops-backup-drill_candidates`.

## Real disaster: restoring over the live stack

Use this only when the live data is lost or damaged. It replaces the live database and the file volumes (two before the A2 deploy, three after).

1. Take a backup of whatever is left, if the stack still starts: `scripts/backup/backup.sh --on-demand`.
2. Stop the writers: `docker compose stop api worker`. Leave `postgres` running.
3. Recreate an empty database and the roles:

   ```sh
   docker compose exec postgres dropdb -U "$POSTGRES_USER" job_assistant
   docker compose exec postgres createdb -U "$POSTGRES_USER" job_assistant
   docker compose run --rm provision-roles
   ```

   Replace `job_assistant` with your `POSTGRES_DB`, and take `POSTGRES_USER` from `.env`.
4. Empty the file volumes. Look at the contents first, because this deletes them:

   ```sh
   docker run --rm -v job-assistant_document-data:/d -v job-assistant_resume-data:/r alpine sh -c 'rm -rf /d/* /d/.[!.]* /r/* /r/.[!.]*'
   ```

   After the A2 deploy, empty `job-assistant_candidate-data` the same way (`-v job-assistant_candidate-data:/c`, then `rm -rf /c/* /c/.[!.]*`).

5. Restore as the owner role, with the live-data flag:

   ```sh
   read -rs PGPASSWORD && export PGPASSWORD   # paste DB_OWNER_PASSWORD; it is not echoed or kept in history
   scripts/backup/restore.sh \
     --identity ~/eve-backup-identity.txt --set 20261023T010000Z \
     --target-project eve --target-db job_assistant --target-db-user ja_owner \
     --documents-volume job-assistant_document-data --resumes-volume job-assistant_resume-data \
     --replace-live-data
   ```

   For a set taken after the A2 deploy, add `--candidates-volume job-assistant_candidate-data`. The restore refuses that set without it. It restores the `.storage-migrated` marker too, so the api and worker start.

   `PGPASSWORD` is needed only if local connections ask for a password. The script never prints it. Run `unset PGPASSWORD` afterwards. The set is looked up in `BACKUP_DIR` from `.env`; add `--backup-dir DIR` if the files are elsewhere. The flag `--replace-live-data` is the only way past the live-target refusal.
6. The archives keep the original owners and modes (`node`, `0700`/`0600`). Check this with `docker run --rm -v job-assistant_document-data:/d alpine ls -ln /d | head -3`.
7. Re-apply the grants and start the stack: `docker compose run --rm migrate && docker compose up -d`.
8. Remove the identity file from the server.

## Off-box copies

Until there is a cloud upload, get copies off the machine by pointing `BACKUP_DIR` at a folder that a sync client already replicates. For example: a Syncthing folder, a Dropbox or iCloud Drive folder, or a mounted remote disk (`sshfs`, NFS, a USB disk that is rotated).

```sh
BACKUP_DIR=/home/eve/Sync/eve-backups
```

- **Every sync peer must be trusted.** age encrypts to your public key, but it does not prove who wrote a file. A peer that can write into the folder can plant a symlink, swap in a forged set (encrypted to the same public key) together with a matching `backup.log` line, or delete backups. Use a **send-only** (one-way) sync from the server: for example, Syncthing "Send Only" on the server and "Receive Only" on the other device, or a mount that only the server writes to. Do not use two-way sync.
- The files are already encrypted, so the sync provider sees only ciphertext. The file names show the backup times, but nothing else.
- Retention deletes sync too. After 30 days, the copies disappear from the other side as well. If you want a longer history somewhere, use a sync mode that keeps deleted files, and know that this keeps data past ADR 0004's 30 days.
- **Never put the age private key in the same synced folder**, or anywhere on the server. The public key in `.env` is enough to make backups.
- `backup.log` syncs as well. It holds no secrets or career data.
- The lock is a folder (`.backup.lock`) inside `BACKUP_DIR`, so it works on any filesystem a sync client or USB disk uses. Exclude `.backup.lock*` and `.work.*` from syncing if the client allows it. Two machines must never share one `BACKUP_DIR`.

## Tests

The scripts have a plain-bash test suite (TAP output). It uses only throwaway resources: compose projects `ja-ops-backup-test` and `ja-ops-backup-test-drill`, fake data, and an age key pair that it generates in a temp folder and deletes afterwards.

```sh
scripts/backup/test/run-tests.sh              # unit + integration (needs docker and age)
scripts/backup/test/run-tests.sh --unit-only  # no docker containers
```

It checks the following:

- refusal with a missing or malformed recipient;
- the lock, including concurrent runs and a stale lock;
- `*.partial` then rename, and cleanup after an interrupted run;
- `0600`/`0700` modes;
- retention by file name, keeping the newest complete set;
- `pg_restore --list` on the decrypted dump, with `pgboss` and the owner role;
- file counts;
- log scrubbing with marker strings for a password, profile text and file names;
- the 26-hour freshness check;
- the full restore drill, including failure when a résumé row points at a missing file, and when the counts differ.
