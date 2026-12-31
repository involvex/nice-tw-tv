# Nice TV — Roadmap

> **Status:** Forward-looking roadmap, reviewed against the codebase at **v1.13.0 (1.13.0+18)** on 2026-12-31.
> `suggestions.md` is an audit of already-implemented features through v1.11; this file is the plan for what comes next.

## How to read this

- Items are grouped into releases. Each release is a **theme**, not a deadline.
- Every item below was checked against the current code: the hook, file, or API it depends on exists.
  Items that could not be grounded in the codebase are listed under **Evaluated & parked** instead of being promised.
- **Size:** `S` = one small PR (≤ ~1 day) · `M` = 1–3 days / may span 2 PRs · `L` = multi-PR effort.
- **Dep:** adds a package to `pubspec.yaml`. Measure the store APK size after any new dependency.
- Every item has a **Done when** line that can be verified locally (`flutter analyze`, `flutter test`, or a named device check).

## Guardrails (verified constraints every item must respect)

1. **Embed is the default player.** Video plays through the Twitch embed WebView (`assets/twitch_player.html` + `twitch_embed_player.dart`).
   Native `media_kit` HLS is experimental and is **omitted from store builds** (`BuildFlags.embedOnly`, release CI passes `--dart-define=NICE_TV_EMBED_ONLY=true -PstoreEmbedOnly=true`).
   Anything player-related must work in the embed-only build.
2. **Store APK ≤ 30 MB (arm64)** for IzzyOnDroid; the release workflow fails if arm64 exceeds 30 MB.
   New dependencies must be justified and measured.
3. **No `SECRET` in the APK.** Tokens come from the Cloudflare Worker token proxy (`TOKEN_PROXY_URL`); CI materializes a minimal `.env` with only `CLIENT_ID` + `TOKEN_PROXY_URL`.
4. **No new backend / paid third-party API.** Features must work with the anonymous app token or the existing user scopes
   (`chat:read`, `chat:edit`, `user:read:follows`, `user:read:emotes`) and public Helix / IRC / 7TV / BTTV / FFZ / EventSub WebSocket.
5. **Local-first storage.** Prefer `SharedPreferences` stores like `history_store.dart`, `muted_channels_store.dart`, `vod_progress_store.dart`.
   Accounts/tokens stay in `flutter_secure_storage`.
6. **Release toolchain:** Flutter **3.50.1**, JDK **21** (AGP 9.3.1), Java 17 bytecode — same as `.github/workflows/release.yml`.
7. **Accessibility is part of done:** TalkBack / VoiceOver labels and custom actions for any new interactive control (see `test/widget/screen_reader_labels_test.dart`).

## Shipped baseline (through v1.11) — verified present

Audited in `suggestions.md` and confirmed in code:

- Frontpage live feed + Following feed + Clips feed with infinite scroll, sort/filter, language, hide-mature, category chips
- Category browse and category autoplay feeds (`/category/:id`, `/category/:id/autoplay`)
- Search (live channels + categories) with recent-search history
- Channel profile: panels, schedule, clips shelf, similar streams, follow/unfollow, share, offline followed section
- Watch: embed player (default) + experimental native HLS, quality, speed, mute/volume, theater mode, chat placement, per-channel layout profiles
- VOD shelf, chapters, resume, continue-watching shelf, playback handoff + optional auto-advance
- Mini player, Android + iOS PiP for embed, history screen with search and swipe-to-remove
- IRC chat: badges, replies, user cards, in-room search, blocks, timeout/ban, room state badges, persisted history,
  USERNOTICE moments, mention + cheer highlighting, 7TV live emote updates, emote search/picker, timestamps, font controls, link masking
- Notifications: poll + EventSub WebSocket `stream.online`, local OS notifications with sound/vibration toggles + versioned channels,
  quiet hours, per-channel mutes, inbox, optional FCM via Worker
- Multi-account switcher, settings export/import (clipboard), high-contrast theme
- Card gestures: stream & clip swipe (watch/profile), history swipe-to-remove with Undo, TalkBack custom actions, nav haptics
- Screen-reader labels for chat rows, watch controls, stream/clip cards; unit + widget tests for the above

---

## Shipped in v1.12

- PR check workflow (`.github/workflows/ci.yml`)
- Docs and metadata truth pass
- Tagged `v1.11.0`
- Settings: reset to defaults, send test alert, export via share sheet
- Chat: clear saved history, copy message text
- Live cards: uptime label

---

## Shipped in v1.13

- Watch: sleep timer (including a 1-minute option), orientation lock, keep screen on, auto-enter PiP setting
- Chat: 500-character composer limit + counter, slow-mode cooldown, emote Recent/Favorites tabs

---

## Now — v1.14 "Discovery & personalization"

Theme: less noise, more control, working offline.

### 17. Hide a channel from feeds
- **Size:** M · **Dep:** none
- **Scope:** local hidden-channels store (pattern: `blocked_users_store.dart` / `muted_channels_store.dart`); card overflow menu "Hide channel" with Undo SnackBar;
  filter the popular feed, clips feed, following live feed, similar streams, category feeds; manage/unhide in Settings.
- **Done when:** store unit tests; filtering unit tests on the feed controllers; TalkBack action present; undo restores the card.
- **Verified hooks:** feed controllers live in `helix_repository.dart` (`PopularFeedController`, `FollowingFeedController`, `ClipsFeedController`); cards have no overflow menu yet.

### 18. Watch Later list
- **Size:** M · **Dep:** none
- **Scope:** local saved list of streams / VODs / clips (`watch_later_store.dart`), add/remove from card overflow and the Watch header; new `/saved` route + screen reachable from Home app bar or Settings; store entries like `HistoryEntry`.
- **Done when:** persistence unit tests; navigation test for `/saved`; empty state; swipe-to-remove with Undo (reuse history card pattern).
- **Verified hooks:** `history_store.dart`/`history_entry.dart` model; `app_router.dart` route pattern.

### 19. Share a VOD at the current timestamp
- **Size:** S · **Dep:** none
- **Scope:** in Watch (VOD only) add "Share at current time" that shares `https://twitch.tv/videos/<id>?t=1h2m3s` using existing `share_plus`; rounding helper + unit test.
- **Done when:** sharing from a VOD produces a link that opens the VOD at the position; helper unit-tested.
- **Verified hooks:** position available via `getCurrentPosition()` and `_positionTimer`; `share_plus` already used.

### 20. Offline cache of the last feed
- **Size:** M · **Dep:** none
- **Scope:** persist the last successful popular / following / clips page JSON in SharedPreferences; on network failure show the cached page with a clear "Offline — cached <time>" banner;
  replace on next success. Keep tests hermetic with mocked prefs.
- **Done when:** controller tests: success stores, failure reads cache, refresh clears banner.
- **Verified hooks:** feed state classes already carry `isLoading`/`error`; `sharedPreferencesProvider` is injectable.

### 21. Follow toggle on discovery surfaces
- **Size:** S · **Dep:** none
- **Scope:** small follow/unfollow button on search results (and similar-streams shelf) wired to `FollowController`; signed-out users see "Sign in to follow".
- **Done when:** states update optimistically like profile; widget test for signed-in/signed-out.
- **Verified hooks:** `FollowController` + `isFollowingChannel` exist; search results currently only navigate.

---

## Later — v1.15 "Platform & reach"

Only after v1.12–v1.14 land. These add dependencies or CI runners and need explicit sign-off.

### 22. Android launcher quick actions
- **Size:** M · **Dep:** `quick_actions` (or a small platform channel using `shortcuts.xml`)
- **Scope:** long-press launcher shortcuts: Search, Following, Notifications; route through existing paths (`/search`, `/following`, `/notifications`).
- **Done when:** shortcuts appear on a real launcher and open the right route; no extra permissions; APK size still ≤ 30 MB.

### 23. iOS no-codesign build check in CI
- **Size:** M · **Dep:** none (macOS runner minutes)
- **Scope:** optional workflow (label-gated or path-filtered) running `flutter build ios --no-codesign --debug` with a dummy `.env`.
- **Done when:** one green run proves the iOS project still compiles; cost of runner minutes documented.

### 24. Widget-test tranche for top screens
- **Size:** M · **Dep:** none
- **Scope:** add widget tests for Settings, Notifications inbox, and the Watch control sheet following existing test patterns; not a feature but makes later items cheaper.
- **Done when:** `flutter test` covers at least one interaction per screen and stays under ~2 minutes locally.

---

## Continuous quality track (every PR)

- New logic comes with a unit test; new interactive UI with a widget test (see `test/unit`, `test/widget`).
- Keep `flutter analyze` clean; run `dart format .` before committing.
- Update `docs/changelog.md` and bump `pubspec.yaml` version on release branches; do not commit on `main` directly (use `cursor/*` branches + draft PRs).
- Release CI enforces arm64 ≤ 30 MB and dev-signed APKs; keep `android/key.properties` out of git.
- Smoke on device before tagging: sign in, Following tab, watch + send chat, notification inbox after a go-live, native-HLS fallback to embed.
- Keep this file truthful: strike items when shipped and move details to the changelog.

---

## Evaluated & parked (not scheduled)

Grounded in code/API limits — do not plan around these without new evidence:

| Idea | Why parked |
| --- | --- |
| Chat polls & predictions | Viewer IRC does not carry them; needs PubSub/Helix with extra scopes (`channel:read:polls`, `channel:read:predictions`) and a new EventSub/PubSub client. |
| Auto-translate chat | Needs a third-party translation API/key (new dependency, privacy, outages); conflicts with the no-new-backend guardrail. |
| Volume boost / normalization | Embed JS player exposes no gain control; `media_kit` is experimental and excluded from store builds. |
| Exact stream delay indicator | The embed player does not expose playback latency. |
| Multi-stream side-by-side | Multiple WebViews are memory/bandwidth heavy on low-end devices; embed-only store APK and 30 MB budget make it risky. |
| Clip download | No official Helix download endpoint; GQL clip URIs are undocumented/fragile; adds storage permissions and policy questions. |
| Lock-screen / Now Playing controls | Embed in WebView does not publish a media session; native HLS is not the default. |
| Native `AVPictureInPictureController` for HLS | Out of scope while embed is the default player. |
| Raid/host history API | Helix has no read-history endpoint for raids/hosts. |
| Cloud sync (settings, history, watch later) | Requires a backend/account store; violates the no-backend guardrail. |
| Localization (i18n) | Feasible technically (`flutter_localizations` + ARB), but it is a multi-release string-extraction effort — start only with a dedicated plan. |
| Android TV / bring-your-own-leanback | No focus/DPad navigation work exists; separate UX effort. |
| Settings via FCM killed-state push only | Existing optional Worker FCM requires user-supplied server key; not a core roadmap item. |

---

*Maintained alongside `suggestions.md` (archive). Baseline: v1.13.0.*
