# Refuge Demo Platform Wiki

Welcome to the documentation hub for **`neiljaywarner/refuge-demo`** — an open-source, zero-secret walking skeleton demonstrating independently hosted community portals (**`demo.refugesite.com`** and **`bemademo.refugesite.com`**) powered by **Flutter Web**, **Serverpod 4**, **PostgreSQL 16**, and **Caddy 2**. The sales demo at **`salesdemo.refugesite.com`** lives in [`refuge-salesdemo`](https://github.com/neiljaywarner/refuge-salesdemo).

Whether you are a non-technical stakeholder checking how the demo stays safe, or an engineer digging into TLS routing, database role isolation, and CI coverage ratchets, start with the guide tailored to you:

---

## Start Here

### For Non-Technical Readers & Partners
- **[Plain-English Overview (Non-Technical Guide)](./Non-Technical-Overview.md)** — How the demo websites work, why they never touch real member data, and friendly analogies for every moving part.
- **[Music Clubs and the K-pop Listening Club](./Music-Clubs.md)** — How music clubs fit Refuge, plus the sales-demo honesty notes for the featured listening club.
- **[Proposed Offer & JSON Exporter (Business, Product, Design & Technical)](./Proposed-Offer-and-JSON-Exporter.md)** — How one `$49/mo (proposed)` & `Coming soon` source of truth powers both Flutter demos and static HTML pages without copy drift.
- **[Theme Tokens (`refuge-powersync-demo`)](https://github.com/neiljaywarner/refuge-powersync-demo/blob/main/docs/wiki/Theme-Tokens.md)** — Art, sensory accessibility (`sage` vs `contrast`), white-label business value, and Flutter `ThemeExtension` design.
- **[Glossary of Terms](./Glossary.md)** — Clear, jargon-free explanations (with official links) for *Caddy*, *Reverse Proxy*, *VPS*, *Let's Encrypt*, *Serverpod*, *pg_dump*, *WASM*, *BDD*, and *Coverage Ratchet*.

### For Engineers & Architects
- **[Technical Architecture](./Technical-Architecture.md)** — End-to-end request flow diagrams, Docker network segmentation (`web_net` vs. internal `db_net`), monorepo package layout, and CI/CD pipeline.
- **[Caddy vs. Nginx vs. Cloudflare Deep Dive](./Caddy-vs-Nginx-vs-Cloudflare.md)** — Never heard of Caddy? Compare how Caddy, Nginx + Certbot, and Cloudflare Proxy / Tunnel work, why Caddy was picked for this VPS, and when Cloudflare Tunnel shines later.
- **[Architecture Decision Records (ADR-001 to ADR-009)](./ADRs.md)** — Every major trade-off documented with context, rejected alternatives, consequences, and citations.

### Club Demos
- **[Music Clubs](./Music-Clubs.md)** — How music clubs fit Refuge, plus sales-demo honesty notes for the featured listening club.
- **[K-pop Listening Club](./K-pop-Listening-Club.md)** — Invite-only Starlight Listening Club sign-in at `/` on the dedicated club host, no-login Demo Mode at `/demo/kpop-club`, and preteen safety with persisted moderation and an append-only audit log (merged in `#251`, `#252`, `#254`). With the opt-in self-serve demo (`#258`), the first visitor who signs in with a verified email on an empty club becomes Organizer, a plain-English welcome card explains the practice space, and the club clears itself every night at 3:00 AM CT.

### Operations & Live Project Status
- **[Live Sprint Status (`status.md`)](../../status.md)** & **[27 Nov Spike Plan](../../27novminirefugedemospike.md)**
- **[VPS Operations Runbook (`docs/ops.md`)](../ops.md)**
- **[Backups: nightly Postgres to Cloudflare R2](./Backups.md)** — What is saved, how often, what it costs ($0 at our size), RPO/RTO, one-time Cloudflare setup, and how to restore. Written for business and technical readers.
