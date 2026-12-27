# Plain-English Overview (Non-Technical Guide)

If you have never worked with **Caddy**, **Docker**, **Serverpod**, or **PostgreSQL**, this page explains what we built and *why* — without drowning you in acronyms.

---

## 1. What Are We Building?

We are launching public interactive demo websites from one open-source codebase, plus a separate sales demo:

1. **`demo.refugesite.com` (Neutral Demo)** — A clean, calm community demo (*"Northstar Maker Collective"*) with fictional members, sample posts, and an upcoming virtual meetup card. No church, religion, or Belong branding.
2. **`bemademo.refugesite.com` (BEMA Palette Preview)** — The exact same platform wearing the dark-and-red visual palette of [BEMA Discipleship](https://www.bemadiscipleship.com/), clearly labeled as an **unofficial fan/demo theme** (and using **zero official logos or cover artwork** until permission is granted).
3. **`salesdemo.refugesite.com` (Sales Demo)** — The proposed-offer marketing site, including study, running, golf, and music-club use cases. See [Music Clubs](./Music-Clubs.md) and [K-pop Listening Club](./K-pop-Listening-Club.md).
4. **Running and golf club demos** — Separate clickable schedule demos linked from the sales site, using fictional clubs and made-up guest names.

The K-pop Listening Club, shown as the fictional **Starlight Listening Club**, is built in this codebase. As of 27 December 2026, `demo.refugesite.com` still serves the Northstar Maker Collective demo, so the public K-pop clickable demo is **not live yet**. The sales-site source includes a Music Club section, and the live sales website has not been redeployed yet.

> **Safety Promise:** The interactive demo sites contain no real person, personal email address, password, or production record. They run on fictional sample data that resets cleanly every night. The sales site shows only the public role addresses `sales@` and `support@` at `refugesite.com`.

---

## 2. How All the Pieces Fit Together (Everyday Analogies)

Think of our single Linux server (the **RackNerd VPS**) like a small apartment building with two locked offices inside:

| Component | Everyday Analogy | Why It Matters |
| :--- | :--- | :--- |
| **Porkbun DNS** | **The Street Address Sign** | Tells browsers worldwide that `demo.refugesite.com` and `bemademo.refugesite.com` live at our server's IP address. |
| **Caddy 2** *(Front Door)* | **Receptionist & Security Desk** | Greets every visitor with automatic HTTPS padlocks (TLS certificates), hands out the web app files, and sends neutral visitors to Office A (`demo`) and BEMA visitors to Office B (`bemademo`). |
| **Flutter Web** | **The Printed Brochure & Interactive Screen** | The visual app running inside your browser (built from Dart into fast web/WebAssembly assets). |
| **Serverpod 4** *(2 Separate Containers)* | **Two Separate Office Staffs** | One independent backend runs `demo`, and another runs `bemademo`. If we restart or upgrade one office, the other stays open without blinking. |
| **PostgreSQL 16** *(1 Shared Vault, 2 Locked Safes)* | **Bank Vault with Two Private Safe-Deposit Boxes** | One database engine stores both sites' data efficiently to save memory, **but** Office A only holds the key to Safe A (`refuge_demo`), and Office B only holds the key to Safe B (`bema_demo`). Even if Office A had a bug, the vault refuses to open Safe B. |
| **Nightly Reset Job** | **Overnight Cleaning Crew** | Public demos get messy when visitors click around and post test messages. Every night (or on command), the cleaning crew restores the tidy sample posts. |
| **Nightly Backup + Restore Test (`pg_dump` / `pg_restore`)** | **Off-Site Fireproof Backup + Practice Drill** | Copies each safe-deposit box out to cloud storage and periodically verifies we can actually unlock and restore the backup — not just hope it works. |

---

## 3. Why This Design Delights Later (No Dead Ends)

- **Want to move one site to its own server later?** Because each demo already has its own backend container and its own database login, splitting them onto separate machines takes minutes — no messy database surgery required.
- **Want to share code without sharing user data?** Both sites share UI widgets and core logic in `packages/`, while every piece of runtime data lives strictly inside its own isolated database.
- **Want to verify things work before a live call?** Automated tests check behavior written in plain English (`.feature` stories like *"Given a visitor opens the BEMA demo, Then they see the unofficial disclaimer banner"*) on every pull request.

- **Want to change pricing copy or UI look without breaking screens?** Shared theme tokens (see [`Theme-Tokens.md`](https://github.com/neiljaywarner/refuge-powersync-demo/blob/main/docs/wiki/Theme-Tokens.md)) and the single-source JSON exporter (see **[Proposed Offer & JSON Exporter](./Proposed-Offer-and-JSON-Exporter.md)**) keep colors, spacing, `$49/mo (proposed)` pricing, and `Coming soon` buttons consistent across apps and websites from one edit.

Next: Browse **[Proposed Offer & JSON Exporter](./Proposed-Offer-and-JSON-Exporter.md)**, the **[Glossary](./Glossary.md)** for quick definitions, or **[Caddy vs. Nginx vs. Cloudflare](./Caddy-vs-Nginx-vs-Cloudflare.md)** to see how our front door works!
