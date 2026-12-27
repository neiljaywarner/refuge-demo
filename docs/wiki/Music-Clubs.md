# Music Clubs and the K-pop Listening Club

Refuge can host music clubs as calm, invite-only communities. Fans, youth groups, and families can share comeback listening parties, track discussions, and album notes without ads, stranger messages, or an endless recommendation feed.

The featured sample is the fictional **Starlight Listening Club**. Public pages should keep real artist, label, and fan-platform trademarks off the demo. The detailed club walkthrough lives on [K-pop Listening Club](./K-pop-Listening-Club.md).

## What is built

These pieces are in the core app:

- Listening-party cards with a tracklist and timestamped fan notes
- Spaces for announcements, a comeback lounge, listening parties, and fan art
- Spoiler-tagged notes that stay covered until a member taps to reveal them
- Invite-only entry with a verified account and an organizer-issued invite code that expires and has limited uses. This is merged on `main` in `#252` and is not deployed yet.
- Join-time nickname plus agreement to the club rules
- One-tap reporting, a **Reported posts** organizer queue, and one-click hide actions that update member feeds
- Direct messages off until an organizer enables them and both members opt in
- An append-only audit log for moderation, invite, join, and role actions
- **Demo Mode**, so organizers and parents can preview Organizer and Member views with sample data and no real accounts
- Opt-in self-serve practice club (`#258`): when that mode is on, the first verified sign-in on an empty club becomes Organizer, and the club clears itself every night. This is merged on `main` and is not deployed yet.

## What is not live yet

`https://demo.refugesite.com` still shows the fictional Northstar Maker Collective. The K-pop Listening Club Demo Mode path is built in this repository, but it is **not on the live host yet**. Do not send visitors to that path until the live host is updated.

Real sign-in also stays closed until the live identity project is configured. Demo Mode needs no login.

## Sales demo

The sales-site source on `refuge-salesdemo` `main` describes music clubs and the K-pop Listening Club safety features at `/use-cases/#music`, including the follow-up copy from `#55`. It labels the public clickable K-pop demo as not live yet. The public sales website has not been redeployed, so that Music Club section is **not on the live sales site yet**.
