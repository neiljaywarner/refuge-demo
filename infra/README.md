# infra/

Everything the VPS runs, in one place. Operations runbook: [`docs/ops.md`](../docs/ops.md). Nothing here holds a real secret; `*.example` files contain names or placeholders only.

| Path | Purpose |
| :--- | :--- |
| `compose.yaml` | Caddy, Postgres 16 (internal network only), Serverpod demo servers, optional PowerSync |
| `Caddyfile`, `sites/` | TLS and per-host routing, static placeholder pages |
| `postgres/` | First-boot init that creates one database and least-privilege login per demo |
| `powersync/` | PowerSync service config (demo only, `powersync` compose profile) |
| `.env.example` | Names of the app secrets, copied to `/opt/refuge-demo/.env` on the VPS |
| `scripts/bootstrap_vps.sh`, `deploy_stack.sh`, `verify_*.sh` | Provisioning, deploy and verification helpers |

## Backups (nightly Postgres to Cloudflare R2)

Full guide for business and technical readers, including cost, RPO/RTO, one-time Cloudflare setup and restore steps: **[`docs/wiki/Backups.md`](../docs/wiki/Backups.md)** (tracks [#4](https://github.com/neiljaywarner/refuge-demo/issues/4)).

| Path | Purpose |
| :--- | :--- |
| `scripts/backup_postgres.sh` | Dumps roles and every database inside the `postgres` container, uploads to R2, verifies, then prunes (7 daily, 4 weekly) |
| `scripts/restore_test_postgres.sh` | Restores a set into a throwaway Postgres container and compares row counts; never touches the live database |
| `scripts/install_backup_timer.sh` | Installs the systemd units and a root-only `/etc/refuge-demo/backup.env`; enables the timer once real values are set |
| `systemd/refuge-backup.{service,timer}` | Runs the backup daily at 03:15 UTC |
| `backup.env.example` | Placeholders for the R2 endpoint, bucket and bucket-scoped token. The real file lives at `/etc/refuge-demo/backup.env` (root, `0600`), never in the repo |

The older `OFFBOX_BUCKET_URI` / `AWS_*` placeholders in `.env.example` are unused; backups read `/etc/refuge-demo/backup.env` instead.

Quick checks on the VPS:

```bash
systemctl list-timers refuge-backup.timer          # next run
sudo journalctl -u refuge-backup.service -n 20     # last run
```
