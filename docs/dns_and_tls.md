# DNS & Automatic TLS Guide (`#5`, `#6`)

## Porkbun DNS Setup (Zero Apex Disruption)

- Apex (`@` on `refugesite.com`) and wildcard parking records stay untouched.
- Subdomain `A` records (`TTL 300`) point to `<VPS_PUBLIC_IPV4>`:
  - `demo.refugesite.com` -> neutral demo (`#5`)
  - `pub.refugesite.com` -> private Forgejo 15 Dart Pub registry (`#15`)
  - `bemademo.refugesite.com` -> BEMA palette demo (`#6`, scheduled after `#15`)

## Verification Commands

```bash
# Verify DNS resolution
dig +short demo.refugesite.com A
dig +short bemademo.refugesite.com A

# Verify live HTTPS & isolated Serverpod backends
bash infra/scripts/verify_live_domains.sh
```
