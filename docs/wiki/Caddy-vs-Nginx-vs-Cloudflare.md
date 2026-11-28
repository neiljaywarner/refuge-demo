# Caddy vs. Nginx vs. Cloudflare (Why We Picked Caddy)

If you have never heard of **Caddy**, you are not alone — most developers first encounter **Nginx** or **Cloudflare**. Here is a clear, honest breakdown of what Caddy is, how it compares to Nginx and Cloudflare, and why it fits this VPS spike like a glove.

---

## 1. What Is Caddy?

**[Caddy 2](https://caddyserver.com/)** is an open-source, memory-safe web server and reverse proxy written in Go. Its claim to fame is **Automatic HTTPS by default** ([Caddy Automatic HTTPS Docs](https://caddyserver.com/docs/automatic-https)):
- You write a domain name like `demo.refugesite.com` in a plain text `Caddyfile`.
- Caddy automatically talks to **Let's Encrypt** (via the [ACME protocol](https://letsencrypt.org/how-it-works/)), obtains a free SSL/TLS certificate, redirects all `http://` traffic to `https://`, serves HTTP/2 and HTTP/3, and renews the certificate in the background before it expires — **zero separate Certbot scripts or cron jobs**.

---

## 2. Side-by-Side Comparison

| Dimension | **Caddy 2** *(Used Here)* | **Nginx + Certbot** | **Cloudflare Proxy / `cloudflared` Tunnel** |
| :--- | :--- | :--- | :--- |
| **Primary Role** | On-box web server + reverse proxy + automatic TLS manager | On-box web server + reverse proxy (TLS managed separately) | Global edge CDN / WAF / zero-inbound-port tunnel |
| **Config Size for 2 HTTPS SPA Sites + API Proxy** | **~35 lines** (`Caddyfile` with reusable `(spa_site)` snippet) | **~110–150 lines** across 2 files + Certbot hook configs | Requires moving DNS nameservers to Cloudflare (or CNAME setup) + tunnel daemon config |
| **HTTPS / TLS Certificates** | **Built-in & automatic** (Let's Encrypt + ZeroSSL fallback, auto-renews) | Requires external **Certbot** (`python3-certbot-nginx`) + renewal hooks + reload troubleshooting | Cloudflare edge issues Universal SSL automatically; `cloudflared` skips opening ports `80`/`443` |
| **Works With Porkbun DNS As-Is?** | **Yes** — simple `A` records at Porkbun (`<VPS_PUBLIC_IPV4>`) | **Yes** — simple `A` records at Porkbun | Requires transferring/pointing authoritative DNS to Cloudflare (not always desired on a quick Porkbun setup) |
| **Single-Binary Safety & Reloads** | Zero C memory-corruption CVEs; graceful reloads | C-based; battle-tested ultra-high throughput | Managed SaaS edge + Go tunnel daemon (`cloudflared`) |
| **Static SPA + `.wasm` Handling** | Clean `@static` + `try_files` blocks with native `zstd`/`gzip` | Excellent static speed; slightly noisier `location` regex syntax | Edge caching can aggressively stale-cache `flutter_service_worker.js` unless Cache Rules are tuned carefully |
| **Raw Peak Throughput (100k+ req/s)** | Fast enough to saturate a VPS NIC easily | Marginally higher theoretical C throughput at massive scale | Offloads static bandwidth from origin server completely |

---

## 3. When Would You Pick Each One?

### Pick **Caddy 2** (Our Choice Today) When:
- You own a **Porkbun** domain and a single **$15–$50/yr VPS** and want HTTPS working in **60 seconds** with minimal moving parts.
- You want declarative, readable infrastructure checked right into Git (`infra/Caddyfile`) and syntax-validated in GitHub Actions (`caddy validate`).

### Pick **Nginx (+ Certbot)** When:
- Your team already maintains complex Lua/OpenResty modules, custom C extensions, or large existing Nginx configurations.
- *(Note: On a greenfield Docker Compose stack, Nginx adds an extra Certbot sidecar container and webroot challenge plumbing that Caddy eliminates completely.)*

### Pick **Cloudflare (`cloudflared` Tunnel / Edge Proxy)** When:
- You want **DDoS absorption**, **CDN caching** worldwide, or **zero open firewall ports (`80`/`443` closed)** behind a home lab, NAT, or partner's network.
- **Great news:** Caddy and Cloudflare are **not mutually exclusive**! If a future deployment moves behind a partner's Cloudflare Tunnel (`cloudflared`), you simply point `cloudflared` at Caddy (`http://caddy:80`) or directly at the containers without rewriting any Dart or Flutter code.

---

## 4. Citations & Further Reading

- Caddy Automatic HTTPS & Architecture: [https://caddyserver.com/docs/automatic-https](https://caddyserver.com/docs/automatic-https)
- Caddyfile Concepts (`handle`, `try_files`, snippets): [https://caddyserver.com/docs/caddyfile/concepts](https://caddyserver.com/docs/caddyfile/concepts)
- Let's Encrypt ACME Protocol Overview: [https://letsencrypt.org/how-it-works/](https://letsencrypt.org/how-it-works/)
- Nginx Reverse Proxy & Certbot Comparison Notes: [https://nginx.org/en/docs/](https://nginx.org/en/docs/) · [https://certbot.eff.org/](https://certbot.eff.org/)
- Cloudflare Tunnel (`cloudflared`) Documentation: [https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/)
