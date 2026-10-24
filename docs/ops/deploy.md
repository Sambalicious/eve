# Deploying EPIC-0002 slices A1 and A2

This page lists the steps for the two EPIC-0002 deploys that move live data: A1 (the multi-candidate migration) and A2 (per-Candidate files). Run them in order. Run each deploy from the repository folder on the server, as the backup user. Backups: [backups.md](backups.md).

There is no deploy script. Each step below is one command. Do not continue after a command fails.

## Before any EPIC-0002 deploy (BLOCKER[devops], architecture r2, still open)

A1 cannot be undone without a restore. Before A1 deploys, you must have a verified Postgres backup and a file snapshot:

1. Stop the worker so that no job writes during the backup:

   ```sh
   docker compose stop worker
   ```

2. Take an on-demand backup with Postgres still running. It must end with `status=ok`:

   ```sh
   scripts/backup/backup.sh --on-demand
   ```

3. Verify the set with the restore drill. It must exit 0 (`backups.md`, "Restore drill"):

   ```sh
   scripts/backup/restore-drill.sh --identity ~/eve-backup-identity.txt
   ```

   Run the drill on the computer that holds the identity file. Never copy the identity file to the server.

Deploy only after both commands succeed. Record the backup set timestamp (`set=` in `backup.log`) in the deploy notes.

## A1 deploy

Follow the A1 PR description: run `migrate` once with `CANDIDATE_GOOGLE_SUB` set, then remove that key from `.env`. The api refuses to start while it is set.

## A2 deploy (per-Candidate files)

A2 moves every resume and Tailored Document from the two flat volumes (`job-assistant_resume-data`, `job-assistant_document-data`) into the per-Candidate root (`job-assistant_candidate-data`, `/data/candidates/<candidate_id>/{resumes,documents,exports}`). The api and worker refuse to start until `storage-migrate` has written its marker (`/data/candidates/.storage-migrated`). They also refuse to start while `RESUME_STORAGE_DIR` or `DOCUMENT_STORAGE_DIR` is set.

Order: backup, then `migrate`, then `storage-migrate`, then the api and worker.

1. Remove `RESUME_STORAGE_DIR` and `DOCUMENT_STORAGE_DIR` from `.env` if they are there. The compose file no longer sets them.
2. Stop the api and the worker. Leave Postgres running:

   ```sh
   docker compose stop api worker
   ```

   No process can then write a file between the backup and the move.
3. Back up the database and the file root. The command must exit 0 and end with `status=ok`:

   ```sh
   scripts/backup/backup.sh --on-demand && echo BACKUP_OK
   ```

   This archives both flat volumes, which still hold every file. If it does not print `BACKUP_OK`, stop here and restart the old stack with `docker compose start api worker`.
4. Build the new image and apply the database migrations:

   ```sh
   docker compose build && docker compose up migrate
   ```

   `migrate` must exit 0. A2 adds no migration, so it reports nothing new on a database that already has A1.
5. Move the files. Run this only after step 3 printed `BACKUP_OK`:

   ```sh
   docker compose --profile storage-migrate run --rm storage-migrate
   ```

   The service uses the owner role (`MIGRATION_DATABASE_URL`) and mounts all three volumes read-write. It copies each file and checks its SHA-256 against the database row. It deletes the originals only after every check has passed, then writes the marker. Success looks like `storage:migrate completed: copied N, ...`. A rerun prints `already_complete`.

   On exit 1 it has deleted nothing and written no marker. The error output names each problem by Candidate ID and file name (`missing`, `sha256_mismatch`, `invalid_row`). Fix the cause, then run the command again. It is idempotent and resumes after a crash.
6. Start the api and the worker:

   ```sh
   docker compose up -d api worker
   ```

   Both must reach `healthy` (`docker compose ps`). A container that exits with "Stored files are not in the per-Candidate layout" means step 5 did not complete.
7. Check the files. Open a stored resume and a Tailored Document in the dashboard.

Steps 3 and 5 together form the guard: `&& echo BACKUP_OK` shows that the backup succeeded, and the move runs only after that. To run both in one line, chain them so that the move cannot start after a failed backup:

```sh
scripts/backup/backup.sh --on-demand && docker compose build && docker compose up migrate && docker compose --profile storage-migrate run --rm storage-migrate && docker compose up -d api worker
```

### Backups after A2

`backup.sh` archives `job-assistant_candidate-data` as a fourth encrypted file (`eve-candidates-<UTC>.tar.age`) whenever that volume exists. Before the A2 deploy the volume does not exist, so the run logs `step=candidates status=skipped`. The flat volumes stay in every set: the step 3 backup holds every file there, and later sets hold them empty. `restore.sh` and `restore-drill.sh` restore both kinds of set. See [backups.md](backups.md).

After the first nightly run following A2, check that its `backup.log` line has `candidates_files=N`, with N greater than 0 when any Candidate has files. Then run the restore drill once on that set.

### Rolling back A2

The A2 code cannot read the flat layout, and the pre-A2 code cannot read the per-Candidate layout. Roll back the image and the files together.

- **storage-migrate failed (exit 1).** It deleted nothing and the flat volumes are unchanged. Check out the previous release, then run `docker compose build && docker compose up -d api worker`.
- **After a completed move.** Stop the api and worker. Check out the previous release, then restore the step 3 set into the flat volumes (`backups.md`, "Real disaster: restoring over the live stack"). The step 3 set has no candidates archive, so the restore does not need a candidates target. Files that Candidates uploaded after the move exist only in `job-assistant_candidate-data`, under `<candidate_id>/resumes` and `<candidate_id>/documents`. Copy them back into the flat volumes by file name before you start the old stack. Then start the api and worker.
- Never delete `job-assistant_candidate-data` during a rollback. It is the only copy of files written after the move.
