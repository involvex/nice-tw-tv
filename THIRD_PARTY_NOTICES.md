# Third-party notices

Nice TV is MIT-licensed (see [LICENSE](LICENSE)). It also ships or links
third-party components under their own terms.

## libmpv / FFmpeg (Android native HLS via media_kit)

When the native HLS player is enabled, the Android APK includes
`libmpv.so` from [media_kit_libs_android_video](https://pub.dev/packages/media_kit_libs_android_video),
which downloads the **default** flavour of
[media-kit/libmpv-android-video-build](https://github.com/media-kit/libmpv-android-video-build)
(not the GPL `encoders-gpl` flavour).

That default build uses:

- **mpv** with `-Dgpl=false` — LGPL-2.1-or-later
- **FFmpeg** with `--disable-gpl --enable-version3` — LGPL-3.0-or-later

Taken together, `libmpv.so` is distributed under the **GNU Lesser General
Public License version 3 or later**. It is loaded as a shared library
(`System.loadLibrary` / `dlopen`).

Corresponding source for the exact prebuilt binaries is published with each
release of `media-kit/libmpv-android-video-build`. A written offer for source
corresponding to the binaries shipped in a Nice TV release is available for
three years from the distribution date: open an issue at
https://github.com/involvex/nice-tw-tv or email the maintainer listed on that
repository.

Full LGPL-3.0 text: https://www.gnu.org/licenses/lgpl-3.0.html

## Flutter and Dart packages

Other Dart/Flutter dependencies are listed in `pubspec.yaml` / `pubspec.lock`
and are generally available under OSI-approved licenses on pub.dev (MIT,
BSD, Apache-2.0, etc.).

## DM Sans

The DM Sans font files under `assets/fonts/` are licensed under the SIL Open
Font License 1.1. See `assets/fonts/OFL.txt`.

## Twitch, BTTV, FrankerFaceZ, and 7TV

Nice TV talks to those services over the network. Their trademarks and
content remain their owners’. This project is an independent client and is
not affiliated with Twitch Interactive, Inc.
