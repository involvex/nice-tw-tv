# Nice TV

Modern Android-first Twitch client built with Flutter. Clean-room implementation inspired by the architecture of third-party clients like Frosty — not a fork.

## Features (MVP → v1.13)

- Twitch frontpage: popular live streams + following feed + clips feed with infinite scroll and live uptime on cards
- Stream- and clip-card swipe shortcuts (watch / profile) with light haptics; chat long-press haptic; history swipe-to-remove with Undo
- TalkBack / VoiceOver Watch and Profile actions on live and clip cards; light haptic on bottom-nav tabs
- Card feed ↔ fullscreen autoplay swipe toggle
- Search (live channels + categories), channel profiles (panels, schedule, clips)
- Watch history with search; VOD shelf, chapters, continue watching, and next-archive handoff
- Live/VOD watch via Twitch embed JS bridge **or** experimental native HLS (quality variants + auto-fallback to embed)
- Playback handoff when a stream/VOD ends (similar live / next archive + optional auto-advance)
- Watch sleep timer, orientation lock, keep-screen-on, and auto-enter Picture-in-Picture toggle
- Android + iOS Picture-in-Picture (embed player) + mini player
- Per-streamer layout profiles (chat placement, density, split ratio, player, accent/quality)
- IRC chat with reconnect, badges, replies, USERNOTICE moments, mention highlight, cheer highlighting, persisted history, in-room search, copy message, clear saved history, 500-character composer limit, and slow-mode cooldown
- BTTV / FFZ / 7TV emotes + live 7TV set updates
- Emote autocomplete and tabbed emote picker with search, Recent, and Favorites
- Live alerts: poll + EventSub WebSocket + local OS notifications with sound/vibration toggles, quiet hours, per-channel mutes, inbox, and a test alert (optional remote FCM via worker)
- Light / dark / high-contrast / system themes with accent customization
- Twitch OAuth (redirect `https://twitch.tv/login`) with multi-account switcher, settings export/import/share, and reset to defaults
- Screen reader labels on chat rows, watch controls, and stream/clip cards, plus Watch / Profile custom actions

## Setup

1. Copy `.env.example` to `.env` and set credentials:

```env
CLIENT_ID=your_twitch_client_id
TOKEN_PROXY_URL=https://nice-tv-token-proxy.involvex.workers.dev
```

For local-only debug without the proxy, you may set `SECRET` instead of `TOKEN_PROXY_URL`.

See [`workers/token-proxy`](workers/token-proxy) (deployed) or [`netlify/functions/twitch-app-token.mts`](netlify/functions/twitch-app-token.mts).

2. In the [Twitch Developer Console](https://dev.twitch.tv/console), set OAuth Redirect URL to:

```text
https://twitch.tv/login
```

3. Run:

```bash
flutter pub get
flutter run
```

## Notes

- Prefer `TOKEN_PROXY_URL` so `SECRET` never ships in release APKs. The proxy is deployed at `https://nice-tv-token-proxy.involvex.workers.dev`.
- Do not commit `.env`.
- Video defaults to the official Twitch embed player for stability; native HLS is experimental but supports named quality variants from the Usher master playlist.
- Live push: EventSub WebSocket + local OS notifications while the app runs. Optional remote FCM via the worker (`FCM_SERVER_KEY` + KV) for killed-state delivery.

## License

MIT — see [LICENSE](LICENSE). Native HLS ships LGPL libmpv; see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Verify / release checklist

```bash
dart format .
flutter analyze
flutter test
```

Release APKs need `android/key.properties` (no debug-key fallback). CI builds
`--split-per-abi` and uploads arm64 only when ≤30 MB. See
[docs/build-and-release.md](docs/build-and-release.md) for IzzyOnDroid steps
(Fastlane metadata + phone screenshots).

Smoke on device: sign in, Following tab, watch + chat send, notifications inbox after a followed channel goes live, native HLS failure falls back to embed.

## Support

If you find Nice TV useful, consider supporting the project:

[![Buy Me a Coffee](https://img.shields.io/badge/Buy_me_a_coffee-FFDD00?style=for-the-badge&logo=buy-me-a-coffee&logoColor=black)](https://buymeacoffee.com/involvex)
[![PayPal](https://img.shields.io/badge/PayPal-00457C?style=for-the-badge&logo=paypal&logoColor=white)](https://paypal.me/involvex)
[![GitHub Sponsor](https://img.shields.io/badge/GitHub_Sponsors-28a745?style=for-the-badge&logo=github&logoColor=white)](https://github.com/involvex/nice-tw-tv?show=sponsor)
[![OpenCode](https://img.shields.io/badge/OpenCode-6366f1?style=for-the-badge&logo=data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCI+PHBhdGggZD0iTTEyIDJDMi40OCAyIDIgNS40OCAyIDEyczQuNDggMTAgMTAgMTAgMTAtNC40OCAxMC0xMFMxNy41MiAyIDEyIDJ6bTAgMThjLTQuNDEgMC04LTMuNTktOC04czMuNTktOCA4LTggOCAzLjU5IDggOC0zLjU5IDgtOCA4eiIvPjwvc3ZnPg==&logoColor=white)](https://opencode.ai/go?ref=XS9FHCZT4C)
[![Bing Rewards](https://img.shields.io/badge/Bing_Rewards-00809D?style=for-the-badge&logo=microsoft&logoColor=white)](https://rewards.bing.com/welcome?rh=14525F68&ref=rafsrchae&form=ML2XE3&OCID=ML2XE3&PUBL=RewardsDO&CREA=ML2XE3)

