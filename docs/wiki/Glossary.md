# Stack & Operations Glossary

New to one of the tools in this stack? Every term used in `refuge-demo` is explained below in plain language with links to primary docs.

- **ACME (Automatic Certificate Management Environment):** The automated protocol Caddy uses to prove domain ownership to Let's Encrypt and renew HTTPS certificates without manual clicks ([RFC 8555](https://datatracker.ietf.org/doc/html/rfc8555)).
- **ADR (Architecture Decision Record):** A short, dated engineering note explaining *what* technical choice we made, *what* alternatives we rejected, and *why* ([ADR-001 to ADR-009](./ADRs.md)).
- **BDD (Behavior-Driven Development):** Writing tests from a user's perspective using plain-English *Given / When / Then* scenarios (`.feature` files) so both non-technical reviewers and automated runners agree on expected behavior.
- **Caddy / `Caddyfile`:** An open-source Go web server and reverse proxy that provisions HTTPS certificates automatically. See [Caddy vs. Nginx vs. Cloudflare](./Caddy-vs-Nginx-vs-Cloudflare.md) ([caddyserver.com](https://caddyserver.com/docs/)).
- **CI (Continuous Integration):** Automated checks in GitHub Actions (`.github/workflows/ci.yml`) that run formatters, analyzers, Docker container tests, and Flutter builds on every pull request.
- **Coverage Ratchet:** A test guard that records a baseline percentage (`.coverage_baseline`) and fails if a pull request *lowers* coverage, avoiding the traps of a rigid 100% requirement.
- **Dart Pub Workspace:** Dart's built-in monorepo feature (`workspace:` in root `pubspec.yaml`) allowing shared local packages (`refuge_core`, `refuge_ui`) to link cleanly without manual path hacks ([dart.dev](https://dart.dev/tools/pub/workspaces)).
- **Docker Compose (`compose.yaml`):** A recipe file that starts and connects multiple isolated containers (`postgres`, `refuge-demo-server`, `bema-demo-server`, `caddy`) together on private virtual networks.
- **Flutter Web & WASM (WebAssembly):** Compiling Dart/Flutter UI code into browser-native JavaScript/WebAssembly bundles served as static files by Caddy.
- **Healthcheck (`/status`):** A lightweight endpoint answering `200 OK` with JSON metadata (`flavor`, `database`, `dbUser`) so Docker and monitoring scripts know a container is truly healthy, not merely started.
- **Let's Encrypt:** A free, automated, open certificate authority that issues trusted browser HTTPS padlocks ([letsencrypt.org](https://letsencrypt.org/)).
- **`pg_dump` / `pg_restore`:** PostgreSQL's built-in backup and restore tools. We use custom binary format (`-Fc`) so backups are compressed and restorable into a scratch database to prove integrity ([PostgreSQL 16 Docs](https://www.postgresql.org/docs/16/app-pgdump.html)).
- **PostgreSQL 16 (`postgres:16-alpine`):** The relational database storing personas, posts, and scheduled calls, configured here with separate databases and least-privilege roles per demo.
- **Rate Limiting (`HTTP 429`):** Throttling excessive burst requests from one IP or session (returning `429 Too Many Requests` + `Retry-After`) to protect demo token endpoints from abuse.
- **Reverse Proxy:** A server (Caddy) that sits in front of backend services, terminates TLS encryption, and forwards API requests (`/api/*`, `/status`) internally over private Docker networking.
- **Serverpod 4:** A full-stack Dart backend framework that shares models, endpoints, web routing, and PostgreSQL integration seamlessly with Flutter ([docs.serverpod.dev](https://docs.serverpod.dev/)).
- **SPA Fallback (`try_files {path} /index.html`):** Telling the web server to return `index.html` for client-side deep links while still returning real `404`s for missing `.wasm` or `.js` files.
- **SSH Key Authentication (`PasswordAuthentication no`):** Logging into a Linux server using cryptographic key pairs instead of guessable passwords.
- **UFW (Uncomplicated Firewall):** Ubuntu's firewall wrapper ensuring only SSH (`22`), HTTP (`80`), and HTTPS (`443`) are reachable from the public internet.
- **VPS (Virtual Private Server):** A dedicated virtual Linux server (our 8 GB RackNerd KVM box in Dallas, TX) hosting our Docker Compose stack.
