# refuge-demo

Open-source demo of the [Refuge](https://github.com/neiljaywarner/refuge) platform: a Flutter client with a self-hosted [Serverpod 4](https://serverpod.dev) backend.

This repository is a **public walking skeleton and sales/demo sandbox**. It is not Belong, and it must never touch Belong production data, members, or credentials.

The review packet's local/GitHub workspace name was `refuge-workspace`, and the public domain is `refugesite.com`. This repo is named `refuge-demo` because the first slice is the open-source demo (Neil's 27 Nov 2026 request). It is meant to grow into that Dart pub workspace monorepo. It is also not the older underscore POC at [neiljaywarner/refuge_demo](https://github.com/neiljaywarner/refuge_demo), which is left alone.

## Demo sites

Two hostname-isolated demos will run on a RackNerd VPS behind Caddy (TLS via Let's Encrypt):

| Site | Purpose |
| --- | --- |
| [demo.refugesite.com](https://demo.refugesite.com) | Neutral Refuge demo (fake community, no real users) |
| [bemademo.refugesite.com](https://bemademo.refugesite.com) | Same platform, themed after [BEMA Discipleship](https://www.bemadiscipleship.com/) |

Each demo app gets its **own Serverpod container** and its **own PostgreSQL database and login**. They do not share rows through a `tenant_slug` column.

The BEMA visual theme (colors, typography, and any logo) is a **fan/demo skin only**. It is not an official BEMA product. Logo and artwork use needs permission from the site owner (BEMA Discipleship / Impact Campus Ministries) before those assets ship.

## Intended monorepo layout

As the walking skeleton lands, this repo should look like a Dart pub workspace:

```text
packages/refuge_core
packages/refuge_ui
packages/refuge_sync_server   # if/when a shared server package is needed
apps/demo                     # demo.refugesite.com (neutral)
apps/bemademo                 # bemademo.refugesite.com (Bema theme)
```

Git tags such as `v0.0.1-spike` should be added only when a slice is actually runnable, not on this bootstrap commit.

## What this is not

- **No real user data.** Seed content uses obviously fake personas only.
- **No secrets in this repo.** API keys, database passwords, JWT signing keys, and Stream credentials live in server env files that are never committed. Do not put secrets in dart-defines, client builds, issues, or pull request comments.
- **No Belong production deploys, members, posts, or credentials.**

## Stack (target)

- Flutter app (web first, then mobile)
- Serverpod 4, self-hosted
- PostgreSQL 16 (one database and role per demo app, one shared Postgres server)
- Caddy in front for HTTPS and hostname routing
- Hosted on an 8 GB RackNerd VPS (not a GCP VM)
- Nightly off-box `pg_dump` backups before any lasting data lives here
- Realistic tests with a coverage *ratchet*, not a hard 100% gate

PowerSync / offline-first sync is optional and is not required for the first walking skeleton.

## Status

The repository was just created. Tracking issues for the walking skeleton, hosting, themes, seed data, and backups live in this repo's Issues tab.

Related context in the Belong/Refuge app repo: [neiljaywarner/refuge#910](https://github.com/neiljaywarner/refuge/issues/910).
