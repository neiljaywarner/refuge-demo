# Private Dart Pub Registry (`pub.refugesite.com`)

`neiljaywarner/refuge-demo` hosts a private Dart Pub registry on Forgejo 15 LTS (`https://pub.refugesite.com/api/packages/refuge/pub`) so downstream apps (such as `neiljaywarner/refuge-powersync-demo`) can consume `refuge_core` and `refuge_ui` via standard `hosted:` dependencies.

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
```

## Local Consumer Setup
```bash
dart pub token add https://pub.refugesite.com/api/packages/refuge/pub --env-var=FORGEJO_PUB_TOKEN
```

## Publishing Workspace Packages
```bash
FORGEJO_PUB_TOKEN=... bash infra/scripts/publish_packages_to_forgejo.sh
```
`tool/forgejo_pub_cli.dart` supports:
- `publish` / `verify` subcommands
- `--url <url>` (defaults to `FORGEJO_PUB_URL` or `https://pub.refugesite.com/api/packages/refuge/pub`)
- `--token <token>` (defaults to `FORGEJO_PUB_TOKEN`)
- `--packages <dir1,dir2>` (defaults to `packages/refuge_core,packages/refuge_ui`)

It stages each package into a temp directory, strips `resolution: workspace`, rewrites internal path deps to `hosted:`, publishes, and cleans up in `try / finally`.

## Live VPS Safe-Append Runbook (`refuge-vps`)
1. Back up `/opt/refuge-demo/infra/Caddyfile` (`cp /opt/refuge-demo/infra/Caddyfile /opt/refuge-demo/infra/Caddyfile.bak.$(date +%Y%m%d%H%M%S)`).
2. Append only the `pub.refugesite.com` block; never overwrite existing `demo.refugesite.com` or staging routes.
3. Start `forgejo` on the existing web network, reload Caddy, and verify `https://demo.refugesite.com/` (`HTTP 200`) and `https://pub.refugesite.com/api/healthz` (`HTTP 200`).
