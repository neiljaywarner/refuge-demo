# K-pop Listening Club

The **K-pop Listening Club** (*Starlight Listening Club*) is a music-club demo in [`neiljaywarner/refuge-demo`](https://github.com/neiljaywarner/refuge-demo). It shows how a Refuge club can stay invite-only and keep younger fans safe, with moderation that is saved on the server.

It reached `main` on December 26, 2026 through three stacked pull requests, merged in order:

1. [#251](https://github.com/neiljaywarner/refuge-demo/pull/251) — Demo Mode at `/demo/kpop-club`, invite-only entry at `/` (`669796d`)
2. [#252](https://github.com/neiljaywarner/refuge-demo/pull/252) — invite-only sign-in with server-enforced roles (`933e870`)
3. [#254](https://github.com/neiljaywarner/refuge-demo/pull/254) — preteen safety and persisted moderation (`73b4dde`)

---

## Two ways in

| Path | What a visitor sees |
| :--- | :--- |
| `/` on the dedicated club host | The invite-only **Starlight Listening Club** sign-in, with a **Try Interactive Demo (No Login Needed)** button. |
| `/demo/kpop-club` | **Demo Mode**, with the banner *"Demo Mode \| Previewing Organizer & Member Views"* and a switch back to real sign-in. `/demo`, `/demomode`, and `?preset=kpop-club` also open Demo Mode. |

Demo Mode needs no login and makes no club sign-in calls. Its sample posts, one seeded reported post, and sample audit entries live only in memory.

---

## Invite-only sign-in

- **Accounts:** visitors create an account or sign in, then verify their email. The server checks each sign-in token (signature, audience, issuer, and expiry) and requires a verified email.
- **Invite codes:** organizers create invite codes. Codes are random and stored only as a SHA-256 hash. They have limited uses and an expiry date, can be revoked, and are redeemed atomically in PostgreSQL. The organizer screen describes a new code as working once and expiring in 7 days.
- **Roles:** organizer, moderator, and member are enforced on the server. A request without a token gets `401`; an uninvited, unverified, or wrong-role request gets `403`. The last organizer cannot be removed or demoted.
- **First organizer:** while the club has no members, only the configured bootstrap organizer account can claim the first organizer seat. Everyone else needs an invite.
- **Account help:** sign-up, sign-in, email verification, and password reset are part of the sign-in flow. The shared client lives in `packages/refuge_core`.

---

## Preteen safety and persisted moderation

All of these checks are enforced on the server and saved in PostgreSQL:

- **Joining:** a new member picks a **nickname** and checks **I agree to the club rules**. The rules say: be kind; never share your full name, school, address, or phone number; tell an organizer if something feels wrong. The server refuses a join that has not accepted the rules.
- **Reporting:** members can report a post or message as a spoiler, unkind or off-topic, or a safety concern.
- **Reported posts queue:** organizers and moderators see reports under **Reported posts** and can **Hide**, **Remove**, **Blur spoiler**, or **Dismiss report**. A hidden or removed post leaves the member feed, and the change survives a reload.
- **Spoilers:** a blurred post shows *"Spoiler hidden - tap to reveal"*.
- **Mutes and pause:** moderators can mute a member for 1 hour, 24 hours, or until lifted. Organizers can pause the space so members cannot post. Muted members can still read and report.
- **Direct messages:** off by default. They need the organizer to turn them on and both members to opt in. A moderator can act on a direct message only after a participant reports it.
- **Audit log:** moderation, invite, join, and role actions are recorded. The database trigger `club_audit_no_change` refuses updates, deletes, and truncates on `club_audit`, so the log is append-only. Only organizers can read it.
- **Privacy:** members appear by display name only, and there is no public member directory.

---

## How it was checked

- **Automated tests:** BDD feature files and tests cover Demo Mode routing (`apps/demo/test/demo_mode_routing.feature`), invite-only sign-in (`apps/demo/test/club_auth.feature`), and preteen safety (`apps/demo/test/club_safety.feature`), with unit and server tests for `refuge_core` and `server/refuge_demo_server`. CI was green on all three pull requests.
- **Live black-box walkthrough:** a browser walkthrough on the deployed demo covered sign-up, email verification, sign-in, password reset, organizer bootstrap, creating an invite, rejecting an invalid invite, joining with a valid invite, posting, reporting, seeing the report in the organizer queue, hiding the post, and confirming after reloads that the hidden state and audit trail persisted and the hidden post left the member feed.

---

## In progress and known follow-ups

- **Self-serve sandbox and daily reset (in progress, not on `main`):** work is underway so a demo visitor can start as organizer with their own email and so the club resets automatically every day. Today the first organizer seat is still tied to the configured bootstrap organizer account.
- **Phone numbers and links:** there is no automatic filter for phone numbers or external links in club posts yet. A test post containing both was published without being covered, so today this relies on members reporting it.
- **Accessibility labels:** the club rules checkbox has visible title text, and the report and moderation menus have tooltips, but those controls do not yet expose unique Maestro `Semantics.identifier` labels.

---

Next: [Refuge Demo Platform Wiki Home](./Home.md) · [Technical Architecture](./Technical-Architecture.md) · [Plain-English Overview](./Non-Technical-Overview.md)
