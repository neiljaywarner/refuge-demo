# Backups (Nightly Postgres to Cloudflare R2)

*Tracks [issue #4](https://github.com/neiljaywarner/refuge-demo/issues/4). Scope: the **refuge-demo** VPS only. This is not about Belong/Refuge production, which stays on Appwrite.*

## In plain English (for everyone)

| Question | Answer |
| :--- | :--- |
| **What is backed up?** | Every database in the demo server's Postgres (the demo rows for `refuge_demo` and `bema_demo`, the PowerSync working store, and the database logins). New demo databases are picked up automatically. |
| **How often?** | Once a night at 03:15 UTC (about 9:15 PM US Central in winter). |
| **Where does it go?** | A **private** Cloudflare R2 bucket, so the copy lives off the VPS. If the server disk dies, the backup survives. |
| **How long is it kept?** | The last 7 nightly copies plus the last 4 Sunday copies, so roughly 4 weeks of history. Older copies are deleted automatically. |
| **What if a night fails?** | The run fails loudly in the server log and can email Neil through a free "did the backup check in?" monitor (optional). A missed night is also made up when the server comes back. |
| **What does it cost?** | **$0 at our size.** R2's free tier is 10 GB of storage and 1 million writes a month, and downloads are always free. Today a full night is well under 1 MB. Past the free tier it is $0.015 per GB-month. |
| **How much can we lose (RPO)?** | Up to about 24 hours of demo changes (the time since the last nightly run). |
| **How long to recover (RTO)?** | Restoring the data takes minutes. Rebuilding a replacement server around it is the longer part: plan on about 1 to 2 hours. |
| **How do we know restore works?** | `restore_test_postgres.sh` restores the newest backup into a throwaway database container, checks file integrity, and compares row counts. It never touches the live database. |

Important: this is a demo environment holding fake data. The point of doing it now is to build the habit and prove the restore **before** anything valuable lives here.

## How it works (technical)

```text
systemd timer 03:15 UTC
  -> refuge-backup.service (user deploy)
     -> infra/scripts/backup_postgres.sh
        1. docker exec postgres: pg_dumpall --globals-only  -> globals.sql.gz
        2. docker exec postgres: pg_dump -Fc -Z 6 <db>      -> <db>.dump   (every non-template DB)
        3. per-table exact row counts                         -> <db>.rowcounts.tsv
        4. SHA256SUMS + DATABASES list
        5. rclone (pinned container image) copy to R2, then `rclone check`
        6. only after a verified upload: prune old sets
        7. optional healthcheck ping (start / success / fail)
```

R2 layout (bucket is private; prefix is `pg` by default):

```text
pg/daily/2026-11-28/{globals.sql.gz, refuge_demo.dump, bema_demo.dump, powersync_storage.dump, *.rowcounts.tsv, DATABASES, SHA256SUMS}
pg/weekly/2026-11-22/...   (Sunday's set, copied server-side)
```

Design notes:

- Dumps run **inside** the existing `postgres` container, so there is no host Postgres client and no exposed DB port. The container is found by its compose label, so the name can change.
- Each database's dump and its row counts come from one exported Postgres snapshot, so the manifest matches the dump exactly even while the app is writing.
- Retention is by **set count**, not file age: newest 7 under `daily/`, newest 4 under `weekly/`. A few missed nights never delete the last good copies. Pruning only runs after the new set uploaded and verified, and only touches directories named `YYYY-MM-DD`.
- `rclone` runs as a pinned container image (`RCLONE_IMAGE`), configured by environment variable. Nothing is installed on the host, and credentials never appear on a command line.
- Two newest local copies stay in `/opt/refuge-demo/backups/` for a fast restore. They are not the off-box copy.
- The `postgres` database itself is skipped on purpose (it is empty system scaffolding). Roles come from the globals dump.
- `globals.sql.gz` contains password **hashes** of the database roles. The bucket is private and the token is bucket-scoped. If this ever protects real member data, add client-side encryption (for example an rclone `crypt` remote) first.

## One-time setup (Cloudflare, about 10 minutes)

R2 is already approved. These steps need Neil's Cloudflare login; nothing here costs money at our size, but Cloudflare may ask for a payment method before R2 can be enabled.

1. Sign in at <https://dash.cloudflare.com> and open **Storage & databases > R2 object storage**. Enable R2 if asked.
2. **Create bucket**. Name it for example `refuge-demo-backups`. Location: Automatic. Storage class: Standard. Leave public access **off**.
3. On the R2 overview page, copy your **Account ID** (right sidebar). The S3 endpoint is `https://<ACCOUNT_ID>.r2.cloudflarestorage.com`.
4. Still on the R2 overview page, choose **API > Manage API tokens** (Account API tokens) and **Create API token**.
   - Permissions: **Object Read & Write**.
   - Specify bucket(s): **Apply to specific buckets only**, choose `refuge-demo-backups`.
   - TTL: forever (or a long date you will put in a calendar).
   - **Create API Token**, then copy the **Access Key ID** and **Secret Access Key** immediately. The secret is shown once. Do not paste either into chat, GitHub, or the repo.
5. On the VPS, as root, edit the root-only file (outside the repo):

   ```bash
   sudo bash /opt/refuge-demo/infra/scripts/install_backup_timer.sh   # creates /etc/refuge-demo/backup.env (0600) if missing
   sudo nano /etc/refuge-demo/backup.env                              # fill in the 4 R2_* values, see infra/backup.env.example
   sudo bash /opt/refuge-demo/infra/scripts/install_backup_timer.sh   # enables the timer once placeholders are gone
   ```

6. Optional alerting: create a free check at <https://healthchecks.io> (period 1 day, grace 3 hours, email Neil) and put its ping URL in `HEALTHCHECK_URL` in the same file.
7. Run once by hand and confirm:

   ```bash
   sudo systemctl start refuge-backup.service
   sudo journalctl -u refuge-backup.service -n 20 --no-pager     # expect "backup: OK set=... databases=3"
   systemctl list-timers refuge-backup.timer                      # next run time
   ```

## Day-to-day operations

| Task | Command (on the VPS) |
| :--- | :--- |
| Run a backup now | `sudo systemctl start refuge-backup.service` |
| See the last run | `sudo journalctl -u refuge-backup.service -n 50 --no-pager` |
| Next scheduled run | `systemctl list-timers refuge-backup.timer` |
| Did the last run fail? | `systemctl is-failed refuge-backup.service` |
| List sets in R2 | `rclone lsf --dirs-only R2:<bucket>/pg/daily/` (via the same pinned container, see the script) |
| Change retention | set `DAILY_KEEP` / `WEEKLY_KEEP` in `/etc/refuge-demo/backup.env` |

## Restore

### 1. Prove a backup restores (safe, run any time)

```bash
set -a; . /etc/refuge-demo/backup.env; set +a   # as root
/opt/refuge-demo/infra/scripts/restore_test_postgres.sh             # newest daily set
/opt/refuge-demo/infra/scripts/restore_test_postgres.sh weekly      # newest weekly set
/opt/refuge-demo/infra/scripts/restore_test_postgres.sh daily 2026-11-28
LOCAL_SET_DIR=/opt/refuge-demo/backups/2026-11-28 /opt/refuge-demo/infra/scripts/restore_test_postgres.sh   # no R2 needed
```

It downloads the set, verifies `SHA256SUMS`, starts a throwaway `postgres:16-alpine` on an isolated Docker network with no published port, restores roles and every database, and compares per-table row counts with (a) the counts recorded at backup time and (b) the live database. Output ends in `PASS` or `FAIL` and the exit code is non-zero on failure. Exit code 2 only means live data changed since that backup (expected for an old set). A tampered or truncated file fails the checksum step.

### 2. Real recovery (server or volume lost)

1. Provision the VPS and bring up the stack as in [`docs/ops.md`](../ops.md) so Postgres 16 is running with the same `.env` passwords.
2. Download the set you want (newest is usually right) from R2 into a scratch folder, for example `rclone copy R2:<bucket>/pg/daily/<DATE> ./restore/` using the same pinned image and `R2_*` variables as the script. Check it: `(cd restore && sha256sum -c SHA256SUMS)`.
3. Restore roles, then each database (on a fresh volume the init script already created the demo databases, so `--clean --if-exists` replaces their contents):

   ```bash
   PG=$(docker ps -q --filter label=com.docker.compose.service=postgres)
   gunzip -c restore/globals.sql.gz | docker exec -i "$PG" psql -U postgres -d postgres   # "already exists" notices are normal
   for db in $(cat restore/DATABASES); do
     docker exec "$PG" psql -U postgres -d postgres -Atc "select 1 from pg_database where datname='$db'" | grep -q 1 \
       || docker exec "$PG" createdb -U postgres "$db"
     docker exec -i "$PG" pg_restore -U postgres -d "$db" --clean --if-exists --exit-on-error < "restore/$db.dump"
   done
   ```

4. Restart the app containers, then PowerSync (its replication slot is not part of a dump; the publication is, and PowerSync recreates the slot on start). Compare row counts with `restore/<db>.rowcounts.tsv`.

**Passwords:** the app secrets in `/opt/refuge-demo/.env` are deliberately **not** in this backup. Restoring `globals.sql.gz` brings back the *old* database role passwords, so the replacement `.env` must carry the **original** `*_DB_PASSWORD` values. Keep a copy of `.env` in Neil's password manager. If it is lost, reset the roles to the new `.env` values before starting the apps: `docker exec "$PG" psql -U postgres -c "ALTER ROLE refuge_demo_user PASSWORD '<new value>'"` (repeat for `bema_demo_user` and the PowerSync role).

Do not restore over a live database that still has good data unless you mean to.

## Test evidence

Verified on the VPS on 2026-11-28 against a local S3-compatible target (same script, same container image, endpoint pointed at a test server) because the R2 bucket does not exist yet:

| Check | Result |
| :--- | :--- |
| Manual backup | 3 databases + roles, set of about 35 KB (68 KB on disk), upload verified with `rclone check` (9 files match) |
| Restore into scratch container | `PASS`: `bema_demo` 3 tables / 0 rows, `powersync_storage` 11 tables / 8 rows, `refuge_demo` 4 tables / 1 row, all matched the backup manifest **and** the live database; about 8 s end to end |
| Retention | Dated sets uploaded in sequence: only the newest 7 daily and 4 weekly remained, and an unrelated stray folder in `daily/` was neither counted nor deleted |
| Tamper test | one byte appended to a dump: checksum step failed, exit code 1, scratch container cleaned up |
| Failure alerting | unreachable endpoint: script exited non-zero, `/fail` ping sent after `/start` |
| Under systemd | `systemctl start refuge-backup.service` as user `deploy` finished `Result=success` |
| Timer | `OnCalendar=*-*-* 03:15:00 UTC` parsed by `systemd-analyze calendar` |

The demo databases hold almost no rows, so the row-count comparison is a light test of data fidelity. It still proves the machinery (dump, checksum, upload, download, restore, compare). Add the first real-R2 run result here once the bucket exists.

## Related

- [`infra/scripts/backup_postgres.sh`](../../infra/scripts/backup_postgres.sh), [`restore_test_postgres.sh`](../../infra/scripts/restore_test_postgres.sh), [`install_backup_timer.sh`](../../infra/scripts/install_backup_timer.sh)
- [`infra/systemd/`](../../infra/systemd/) units and [`infra/backup.env.example`](../../infra/backup.env.example) (placeholders only)
- [Technical Architecture](./Technical-Architecture.md), [Glossary](./Glossary.md)
