# Private Dart Pub Registry (`pub.refugesite.com`)

`neiljaywarner/refuge-demo` hosts a private Dart Pub registry on Forgejo 15 LTS (`https://pub.refugesite.com/api/packages/refuge/pub`) so downstream apps (such as `neiljaywarner/refuge-powersync-demo`) can consume `refuge_core` and `refuge_ui` via standard `hosted:` dependencies.

## Token Scoping
- **Consumers / CI (`FORGEJO_PUB_TOKEN`):** `read:package` scope only.
- **Publishers:** `write:package,read:package` scope.

## Local Consumer Setup
```bash
dart pub token add https://pub.refugesite.com/api/packages/refuge/pub --env-var=FORGEJO_PUB_TOKEN
```

## Publishing Workspace Packages
```bash
FORGEJO_PUB_TOKEN=... bash infra/scripts/publish_packages_to_forgejo.sh
```
`tool/forgejo_pub_cli.dart` stages each package into a temp directory, strips `resolution: workspace`, rewrites internal path deps to `hosted:`, publishes, and cleans up in `try / finally`.

## Live VPS Safe-Append Runbook (`refuge-vps`)
1. Back up `/opt/refuge-demo/infra/Caddyfile` (`cp /opt/refuge-demo/infra/Caddyfile /opt/refuge-demo/infra/Caddyfile.bak.$(date +%Y%m%d%H%M%S)`).
2. Append only the `pub.refugesite.com` block; never overwrite existing `demo.refugesite.com` or staging routes.
3. Start `forgejo` on the existing web network, reload Caddy, and verify `https://demo.refugesite.com/` (`HTTP 200`) and `https://pub.refugesite.com/api/healthz` (`HTTP 200`).
