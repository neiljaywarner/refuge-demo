# Private Dart Pub Registry (`pub.refugesite.com`)

`neiljaywarner/refuge-demo` hosts a private Dart Pub registry on Forgejo 15 LTS (`https://pub.refugesite.com/api/packages/refuge/pub`) so downstream apps (such as `neiljaywarner/refuge-powersync-demo`) can consume `refuge_core`, `refuge_ui`, and `refuge_course_video` via standard `hosted:` dependencies.

## Token Scoping (Never Commit Tokens)
- **Consumers / CI (`FORGEJO_PUB_TOKEN`):** `read:package` scope only.
- **Publishers:** `write:package,read:package` scope.
- `tool/forgejo_pub_cli.dart` is safe to commit because it reads `FORGEJO_PUB_TOKEN` from the environment (or `--token`) and never stores or prints secrets.

## Consumer `pubspec.yaml` Example
```yaml
dependencies:
  refuge_core:
    hosted: https://pub.refugesite.com/api/packages/refuge/pub
    version: ^0.1.0
  refuge_ui:
    hosted: https://pub.refugesite.com/api/packages/refuge/pub
    version: ^0.1.0
  refuge_course_video:
    hosted: https://pub.refugesite.com/api/packages/refuge/pub
    version: ^0.1.0
```

## Local Consumer Setup
```bash
dart pub token add https://pub.refugesite.com/api/packages/refuge/pub --env-var=FORGEJO_PUB_TOKEN
```

## First Account and Package Owner

A fresh `forgejo_data` volume starts Forgejo with `INSTALL_LOCK=true` and `DISABLE_REGISTRATION=true`. Leave both enabled. Do not use the web installer and do not turn on self-registration. The health check can pass before any account exists.

The package owner is the `refuge` user, which owns `/api/packages/refuge/pub`. Create that administrator inside the running `forgejo` service (the container user is `git`), then mint a publisher token. Run `user create` only on first boot. If `refuge` already exists, skip creation and only generate a token. The token is printed once. Export it as `FORGEJO_PUB_TOKEN` and do not commit it.

```bash
docker compose exec -u git forgejo \
  forgejo admin user create \
  --username refuge \
  --password "$FORGEJO_ADMIN_PASSWORD" \
  --email refuge@refugesite.com \
  --admin \
  --must-change-password=false

docker compose exec -u git forgejo \
  forgejo admin user generate-access-token \
  --username refuge \
  --token-name publisher \
  --scopes 'write:package,read:package' \
  --raw
```

Publishers need `write:package,read:package`. Consumers and CI use a separate token with only `read:package`.

## Publishing Workspace Packages
```bash
FORGEJO_PUB_TOKEN=... bash infra/scripts/publish_packages_to_forgejo.sh
```
`tool/forgejo_pub_cli.dart` supports:
- `publish` / `verify` subcommands
- `--url <url>` (defaults to `FORGEJO_PUB_URL` or `https://pub.refugesite.com/api/packages/refuge/pub`)
- `--token <token>` (defaults to `FORGEJO_PUB_TOKEN`)
- `--packages <dir1,dir2>` (defaults to `packages/refuge_core,packages/refuge_ui,packages/refuge_course_video`)

It stages each package into a temp directory, strips `resolution: workspace`, rewrites internal path deps to `hosted:`, inserts `publish_to:` when a package omits it, and publishes. Re-publishing an existing version is treated as success when the client says the version already exists, or when it prints only `Failed to upload the package` and a registry read shows that version is already listed. Any other upload failure still fails the command. The CLI registers the token in a temporary `PUB_CACHE` (not the operator's saved pub credentials) and deletes that cache in `try / finally`.

## Live VPS Safe-Append Runbook (`refuge-vps`)
1. Back up `/opt/refuge-demo/infra/Caddyfile` (`cp /opt/refuge-demo/infra/Caddyfile /opt/refuge-demo/infra/Caddyfile.bak.$(date +%Y%m%d%H%M%S)`).
2. Append only the `pub.refugesite.com` block; never overwrite existing `demo.refugesite.com` or staging routes.
3. Start `forgejo` on the existing web network, reload Caddy, and verify `https://demo.refugesite.com/` (`HTTP 200`) and `https://pub.refugesite.com/api/healthz` (`HTTP 200`).
