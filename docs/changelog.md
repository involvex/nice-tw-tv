---
title: Changelog
nav_order: 7
---

# Changelog

All notable changes to Nice TV will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.13.0] - 2026-12-31

### Added
- Sleep timer in Watch (1 / 15 / 30 / 60 minutes, or end of video) with a player overlay countdown
- Orientation lock on Watch: Auto, Landscape, or Portrait, restored when leaving Watch
- Keep screen on while watching (default on)
- Auto-enter Picture-in-Picture setting (default on)
- Chat composer 500-character limit with a remaining-count near the cap
- Slow-mode cooldown that disables Send and shows remaining seconds
- Emote picker Recent and Favorites tabs, with long-press to star an emote

## [1.12.0] - 2026-12-31

### Added
- Pull request CI that runs format, analyze, and tests
- Reset settings to defaults without touching accounts, watch history, or layout profiles
- Send test alert so live-alert sound and vibration toggles can be checked on device
- Share settings export JSON through the system share sheet
- Clear saved chat history from Settings or the chat composer
- Chat long-press actions for Reply and Copy text, plus a Copy message TalkBack action
- Live card uptime labels such as Live 2h 14m, including the TalkBack label

### Changed
- Docs metadata, architecture, and feature lists now match the involvex/nice-tw-tv repo and v1.11+ features

## [1.11.0] - 2026-12-30

### Added
- Clip-card swipe shortcuts: swipe left (or tap) to play, swipe right for the channel profile — card stays in the feed
- History cards swipe left to remove a single entry, with Undo
- TalkBack / VoiceOver custom actions on live and clip cards for Watch and Profile
- Light haptic on bottom-nav tab changes and Live-tab re-tap

### Changed
- Channel profile lookup prefers Helix user id when both id and login are supplied (clip cards pass display names)

## [1.10.0] - 2026-12-26

### Added
- Home stream-card swipe actions: swipe right for channel profile, swipe left (or tap) to watch — card stays in the feed
- Light haptic feedback on those swipes and on chat long-press to reply

### Changed
- Material widget imports now use the `material_ui` package (pinned to `^1.13.0`)
- Android Gradle Plugin 9.3.1 and Kotlin 2.4.20 to match the Flutter 3.50 template defaults

### Fixed
- Release CI builds on JDK 21 so AGP 9.3.1 `lintVitalAnalyzeRelease` does not crash on JDK 17

## [1.9.1] - 2026-12-05

### Fixed
- Pin release CI Flutter to 3.50.1 so tagged APK builds do not fail when floating `stable` resolves an unpublished hotfix

## [1.9.0] - 2026-12-04

### Added
- Live-alert sound and vibration toggles in Settings (Notifications)
- Versioned Android notification channels so sound/vibration changes apply after the first alert

## [1.8.2] - 2026-12-03

### Fixed
- Ship embed-only store APK under 30 MB for IzzyOnDroid (`NICE_TV_EMBED_ONLY` / `storeEmbedOnly`)

## [1.8.1] - 2026-12-03

### Fixed
- Allow `flutter run` without a release keystore while keeping release builds developer-signed
- Release workflow materializes `.env` with `CLIENT_ID` + `TOKEN_PROXY_URL` (never `SECRET`)

## [1.8.0] - 2026-12-03

### Added
- iOS Picture-in-Picture for the default Twitch embed player (manual menu + auto-enter when leaving live Watch)
- Audio background mode so embed playback can continue in the system PiP window

## [1.7.0] - 2026-12-03

### Added
- Screen reader labels for chat rows, watch mute / player region, and home stream/clip cards (TalkBack / VoiceOver)
- Tooltips on chat send, close search, and cancel reply controls

## [1.6.0] - 2026-11-27

### Added
- Multi-account switcher: keep several Twitch logins on device and switch without wiping the others
- Add account from Settings (OAuth parks the current session first)
- Switch / remove saved accounts; sign out only clears the active session

## [1.5.0] - 2026-11-22

### Added
- Channel moments in chat from IRC USERNOTICE (raids, subs, announcements, and related ritual events)
- Mention highlighting when chat messages include your Twitch login
- Playback handoff: when a live stream or VOD ends, offer similar live streams or the next archive
- Auto-advance setting to open the next handoff target automatically

## [1.4.0] - 2026-08-20

### Added
- Chat user cards, in-room search, block list, timeout/ban commands, room-state badges, and persisted history
- Chat timestamps, font size/family, and link masking
- Channel panels, schedule, clips shelf, similar streams, share, and offline followed channels
- Theater mode, VOD chapters, continue-watching shelf, mini player, playback speed, and VOD resume
- High contrast theme, quiet hours, per-channel notification mutes, and settings export/import
- Per-channel accent color and quality overrides

### Changed
- Channel profiles and discovery surfaces are richer without leaving the app

## [1.3.0] - 2026-08-12

### Added
- Category browse from frontpage with card-based infinite scroll
- Emote autocomplete and tabbed emote picker with search
- Live alerts: poll + EventSub WebSocket + local OS notifications
- Optional remote FCM via worker for killed-state delivery
- Share stream/channel via share_plus
- Adaptive launcher icons

### Changed
- Video defaults to official Twitch embed player for stability
- Native HLS remains experimental with named quality variants

### Fixed
- Various chat and emote rendering improvements

## [1.2.0] - 2026-07-15

### Added
- VOD shelf from popular channels' recent archives
- Channel profile pages with stream history
- Search for live channels and categories

### Changed
- Improved following feed infinite scroll performance

## [1.1.0] - 2026-06-20

### Added
- IRC chat with reconnect, badges, and replies
- BTTV / FFZ / 7TV emotes support
- Live 7TV emote-set websocket updates
- Light / dark / system themes with accent customization

### Fixed
- Login flow stability improvements

## [1.0.0] - 2026-05-10

### Added
- Initial release
- Twitch frontpage with popular live streams
- Following feed with infinite scroll
- Live/VOD watch via Twitch embed
- Android Picture-in-Picture
- Twitch OAuth login
