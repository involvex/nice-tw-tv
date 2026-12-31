---
title: Nice TV
nav_order: 1
---

# Nice TV

Modern Android-first Twitch client built with Flutter. Clean-room implementation inspired by the architecture of third-party clients like Frosty — not a fork.

![Flutter](https://img.shields.io/badge/Flutter-3.13%2B-blue)
![Dart](https://img.shields.io/badge/Dart-latest-blue)
[![License: MIT](https://img.shields.io/badge/License-MIT-green)](../LICENSE)

## Quick Links

- [Getting Started](getting-started.md)
- [Architecture](architecture.md)
- [Contributing](contributing.md)
- [Build & Release](build-and-release.md)
- [Troubleshooting](troubleshooting.md)
- [Changelog](changelog.md)

## Features

- Twitch frontpage: popular live streams + following feed + clips feed with infinite scroll and live uptime on cards
- Stream- and clip-card swipe shortcuts (watch / profile) with light haptics; chat long-press haptic; history swipe-to-remove with Undo
- Card feed ↔ fullscreen autoplay swipe toggle
- Search (live channels + categories), channel profiles (panels, schedule, clips)
- VOD shelf, chapters, continue watching, and next-archive handoff
- Live/VOD watch via Twitch embed JS bridge or experimental native HLS (quality variants + auto-fallback to embed)
- Playback handoff when a stream/VOD ends (similar live / next archive + optional auto-advance)
- Android + iOS Picture-in-Picture (embed player) + mini player
- Per-streamer layout profiles (chat placement, density, split ratio, player, accent/quality)
- IRC chat with reconnect, badges, replies, USERNOTICE moments, mention highlight, cheer highlighting, copy message, and clear saved history
- BTTV / FFZ / 7TV emotes + live 7TV set updates
- Emote autocomplete and tabbed emote picker with search
- Live alerts: poll + EventSub WebSocket + local OS notifications with sound/vibration toggles and a test alert (optional remote FCM via worker)
- Light / dark / high-contrast / system themes with accent customization
- Twitch OAuth (redirect `https://twitch.tv/login`) with multi-account switcher, settings share, and reset to defaults
- Screen reader labels on chat rows, watch controls, and stream/clip cards, plus Watch / Profile custom actions on those cards

## Support

If you find Nice TV useful, consider supporting the project:

- [Buy Me a Coffee](https://buymeacoffee.com/involvex)
- [PayPal](https://paypal.me/involvex)
- [GitHub Sponsor](https://github.com/involvex/nice-tw-tv?show=sponsor)
- [OpenCode](https://opencode.ai/go?ref=XS9FHCZT4C)
- [Bing Rewards](https://rewards.bing.com/welcome?rh=14525F68&ref=rafsrchae&form=ML2XE3&OCID=ML2XE3&PUBL=RewardsDO&CREA=ML2XE3)
