# K-pop Listening Club

The **K-pop Listening Club** (*Starlight Listening Club*) is a music-club demo in [`neiljaywarner/refuge-demo`](https://github.com/neiljaywarner/refuge-demo). It shows how a Refuge club can stay invite-only and keep younger fans safe, with moderation that is saved on the server. It also lets a visitor try running the club themselves in a practice space that clears itself every night.

It reached `main` through these pull requests:

1. [#251](https://github.com/neiljaywarner/refuge-demo/pull/251) — Demo Mode at `/demo/kpop-club`, invite-only entry at `/` (`669796d`)
2. [#252](https://github.com/neiljaywarner/refuge-demo/pull/252) — invite-only sign-in with server-enforced roles (`933e870`)
3. [#254](https://github.com/neiljaywarner/refuge-demo/pull/254) — preteen safety and persisted moderation (`73b4dde`)
4. [#258](https://github.com/neiljaywarner/refuge-demo/pull/258) — opt-in self-serve demo club and nightly reset (`b4423c8`)

---

## Try the demo yourself

On the dedicated club host, open `/`. When the host has **self-serve demo mode** turned on, the sign-in screen shows a welcome card titled **"Welcome to the try-it-out club"**. It explains, in plain words, what this practice club is.

### What "sandbox" means

You may see the word *sandbox* in technical notes. A sandbox is simply a **safe practice space**: a place where you can sign in and click around freely without breaking anything real. This practice club is **not a permanent club yet**. Treat anything you type here as a test.

### Steps

1. Open `/` on the dedicated club host.
2. If the club is empty (for example, right after the nightly reset), create an account or sign in with **your own email**, then verify that email.
3. The first person who signs in with a verified email while the club is empty becomes the **Organizer**.
4. As Organizer, create an **invite code** and share it with anyone else who wants to join.
5. Later visitors sign in with their own email and enter that invite code to join as a **Member**.
6. If you would rather look around without an account, tap **Try Interactive Demo (No Login Needed)**.

If two people sign in at the same moment while the club is empty, the server seats only one of them as Organizer. The other person needs an invite code.

### What "resets daily at 3:00 AM CT" means

Every night at **3:00 AM Central**, the practice club is **cleared back to empty**. Test posts, invite codes, sample members, reports, and moderation history from that day are removed. The next visitor can then try setting up a club from scratch and become the Organizer. **Nothing typed here is permanent**, so please do not store anything you want to keep.

Self-serve mode is **off by default**. A normal club stays invite-only, and only the configured bootstrap organizer account can claim the first organizer seat of an empty club. The welcome card appears only when the server reports that self-serve mode is on.

---

## Ways in

| Path | What a visitor sees |
| :--- | :--- |
| `/` on the dedicated club host | The **Starlight Listening Club** sign-in, with a **Try Interactive Demo (No Login Needed)** button. With self-serve demo mode on, the "Welcome to the try-it-out club" card appears above the form. |
| `/demo/kpop-club` | **Demo Mode**, with the banner *"Demo Mode \| Previewing Organizer & Member Views"* and a switch back to real sign-in. `/demo`, `/demomode`, and `?preset=kpop-club` also open Demo Mode. |

---

## Organizer journey

1. Sign in with a verified email. In self-serve demo mode, the first verified sign-in on an empty club becomes Organizer. Otherwise, only the configured bootstrap organizer account can claim that seat.
2. Create invite codes and share them with the people you want in the club.
3. Review **Reported posts** and choose **Hide**, **Remove**, **Blur spoiler**, or **Dismiss report**.
4. Mute a member if needed, pause the space so members cannot post, and decide whether direct messages are allowed.
5. Read the **audit log**, which lists moderation, invite, join, and role actions. Only organizers can read it.

## Member journey

1. Sign in or create an account, and verify your email.
2. Enter the invite code from the Organizer, pick a **nickname**, and check **I agree to the club rules**.
3. Read and post in the club, and report anything that feels unkind, off-topic, a spoiler, or unsafe.
4. If you did not get an invite, or just want a quick look, use **Try Interactive Demo (No Login Needed)**.

## Demo Mode

Demo Mode needs no login and makes no club sign-in calls. Its sample posts, one seeded reported post, and sample audit entries live only in memory, so they disappear when the page reloads. It is separate from the self-serve practice club, which saves real test activity on the server until the nightly reset.

---

## Invite-only sign-in

- **Accounts:** visitors create an account or sign in, then verify their email. The server checks each sign-in token (signature, audience, issuer, and expiry) and requires a verified email.
- **Invite codes:** organizers create invite codes. Codes are random and stored only as a SHA-256 hash. They have limited uses and an expiry date, can be revoked, and are redeemed atomically in PostgreSQL. The organizer screen describes a new code as working once and expiring in 7 days.
- **Roles:** organizer, moderator, and member are enforced on the server. A request without a token gets `401`; an uninvited, unverified, or wrong-role request gets `403`. The last organizer cannot be removed or demoted.
- **First organizer:** while the club has no members and self-serve demo mode is off, only the configured bootstrap organizer account can claim the first organizer seat. With self-serve demo mode on, the first verified email can claim it. Everyone who arrives later needs an invite.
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
- **Audit log:** moderation, invite, join, and role actions are recorded. The database trigger `club_audit_no_change` refuses updates, deletes, and truncates on `club_audit`, so the log is append-only during normal use. The nightly reset clears the log along with the rest of the practice club, and turns the trigger back on before it finishes. Only organizers can read the log.
- **Privacy:** members appear by display name only, and there is no public member directory.

---

## Nightly reset

The reset script `infra/scripts/reset_club_demo.sh` empties eight club tables: `club_reports`, `club_content`, `club_mutes`, `club_dm_optin`, `club_settings`, `club_invites`, `club_members`, and `club_audit`. It runs in one transaction, and it refuses to run without an explicit confirmation and database name, or when the database container lookup is ambiguous. See [the operations runbook](../ops.md#invite-only-club-sandbox-opt-in) for the safeguards.

---

## Behavior specs and tests

| Spec or test | What it covers | Run by CI? |
| :--- | :--- | :--- |
| [`apps/demo/test/features/club_demo_sandbox.feature`](../../apps/demo/test/features/club_demo_sandbox.feature) | The try-it-out welcome card: hidden when self-serve mode is off, and the plain-English practice-space, Organizer, invite, and daily-reset explanations when it is on. | **Yes.** `bdd_widget_test` generates `club_demo_sandbox_test.dart`, and `flutter test apps/demo/test` runs it. |
| [`apps/demo/test/club_auth_test.dart`](../../apps/demo/test/club_auth_test.dart) | Widget tests for sign-in, joining, organizer actions, and the welcome card copy. | **Yes**, in `flutter test apps/demo/test`. |
| [`apps/demo/test/club_auth.feature`](../../apps/demo/test/club_auth.feature) | Invite-only sign-in, valid and invalid invites, organizer-only invite controls, and no-login Demo Mode. | No. It sits outside `test/features/`, so it is a written spec; `club_auth_test.dart` checks the same behavior. |
| [`apps/demo/test/club_safety.feature`](../../apps/demo/test/club_safety.feature) | Preteen safety: direct messages, pause and mutes, reports, and spoilers. | No. It is a written spec; `club_safety_panel_test.dart` covers the safety screens. |
| [`apps/demo/test/demo_mode_routing.feature`](../../apps/demo/test/demo_mode_routing.feature) | Demo Mode routes and the switch back to sign-in. | No. It is a written spec; `demo_mode_routing_test.dart` checks the routing. |
| [`server/refuge_demo_server/test/club_demo_sandbox.feature`](../../server/refuge_demo_server/test/club_demo_sandbox.feature) | Server rules for self-serve bootstrap, simultaneous first sign-ins, invites, the eight-table nightly reset, and report, hide, and audit behavior. Each scenario names the Dart test that checks it. | No. The server suite does not execute `.feature` files. The named server tests are run locally; CI runs the reset guard check `infra/scripts/verify_club_demo_reset.sh`. |

A live browser walkthrough on the deployed demo covered sign-up, email verification, sign-in, password reset, organizer bootstrap, creating an invite, rejecting an invalid invite, joining with a valid invite, posting, reporting, seeing the report in the organizer queue, hiding the post, and confirming after reloads that the hidden state and audit trail persisted and the hidden post left the member feed.

---

## Known follow-ups

- **Phone numbers and links:** there is no automatic filter for phone numbers or external links in club posts yet. A test post containing both was published without being covered, so today this relies on members reporting it.
- **Accessibility labels:** the club rules checkbox has visible title text, and the report and moderation menus have tooltips, but those controls do not yet expose unique Maestro `Semantics.identifier` labels.

---

Next: [Refuge Demo Platform Wiki Home](./Home.md) · [Technical Architecture](./Technical-Architecture.md) · [Plain-English Overview](./Non-Technical-Overview.md)
