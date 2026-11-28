# Stretch goals

Also open: [demo-Readiness.md](demo-Readiness.md) · [9:30am_check.md](9:30am_check.md) · [28nov_1218am_status_and_progress.md](28nov_1218am_status_and_progress.md)

Saturday 28 Nov 2026. America/Chicago.

Morning target is A- on `https://demo.refugesite.com`. Northstar Maker Collective. A visitor opens a space, posts in it, sends a direct message to a seeded persona, and a reload shows the same rows. No courses, no billing, no video. `clock_hours_plan.md` stays the earlier floor.

## Night order

Start the next item only when the previous one is live. Do not rip out TLS, the shell, or Maestro.

1. Spaces and posts.
2. Direct messages.
3. Seed.
4. PowerSync proof. Required. Self-hosted in this repo's compose, against the demo Postgres. One offline write. A second read shows the same row. No PowerSync Cloud account. No purchase. Issue #34.
5. Tests. Real-world coverage and error-path coverage stay separate. Do not lower the 85 baseline. Do not add a 100% CI gate.

## Sales page

Only after that list is live, only before 9:45am CT, and only if `salesdemo.refugesite.com` resolves. Neil registers it. Do not add DNS. Do not deploy until it resolves.

## Later

Private-app v2 stays a later ceiling. Do not copy private source into this repo.

bemademo keeps its own lower grade. The other two tracks stay public-safe and unscored. No logo. No bucket. No reboot. No DNS edits.

A 01:10 CT search found no label named `demo.refugesite.com` and no issue confident enough to start. The night order above is the work.
