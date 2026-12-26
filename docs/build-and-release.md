---
title: Build & Release
nav_order: 5
---

# Build & Release

This guide covers building the app for release and creating GitHub Releases via tags.

## Build Commands

### Debug Build

```bash
flutter run
```

### Release APK (local)

Release builds **require** `android/key.properties` and a keystore. There is no
debug-key fallback (IzzyOnDroid rejects debug-signed APKs and pins the first
accepted certificate).

```bash
# android/key.properties (gitignored), storeFile relative to android/app/:
# storeFile=upload-keystore.jks
# storePassword=...
# keyAlias=...
# keyPassword=...

# Store / IzzyOnDroid (≤30 MB): omit libmpv, Twitch embed player only.
flutter build apk --release --split-per-abi \
  --dart-define=NICE_TV_EMBED_ONLY=true \
  -PstoreEmbedOnly=true
```

Local full builds (native HLS / media_kit included) omit those flags:

```bash
flutter build apk --release --split-per-abi
```

Store artifacts (IzzyOnDroid ≤30 MB):

```
build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk   # optional if ≤30 MB
```

Do **not** upload the fat `app-release.apk` or x86 splits to IzzyOnDroid.

### Release App Bundle (Play Store)

```bash
flutter build appbundle --release
```

### iOS Build

```bash
flutter build ios --release
```

### Clean Build Artifacts

```bash
flutter clean
flutter pub get
```

## Signing Setup (Android)

Release APKs and AABs must be signed. Nice TV uses a keystore stored in GitHub Secrets for CI.

### Generate a Release Keystore

```bash
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Place the JKS at `android/app/upload-keystore.jks` and create `android/key.properties`:

```properties
storeFile=upload-keystore.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

### Encode for GitHub Secrets

```bash
# On Linux/macOS/Git Bash
base64 upload-keystore.jks | tr -d '\n' > keystore_base64.txt

# On Windows PowerShell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks")) > keystore_base64.txt
```

### Add Secrets to GitHub

Go to **Settings → Secrets and variables → Actions** and add:

| Secret | Description |
|--------|-------------|
| `ANDROID_KEYSTORE_BASE64` | Base64-encoded JKS keystore |
| `ANDROID_KEY_ALIAS` | Key alias (e.g., `upload`) |
| `ANDROID_KEY_PASSWORD` | Key password |
| `ANDROID_STORE_PASSWORD` | Keystore password |
| `TWITCH_CLIENT_ID` | Public Twitch client id (release `.env`) |

## Creating a Release

1. Update the version in `pubspec.yaml`:

   ```yaml
   version: 1.3.1+4
   ```

2. Commit the version bump:

   ```yaml
   git add pubspec.yaml
   git commit -m "chore: bump version to 1.3.1"
   ```

3. Create and push a tag:

   ```bash
   git tag v1.3.1
   git push origin v1.3.1
   ```

4. The GitHub Actions release workflow will:
   - Run the Android build on JDK 21 (AGP 9.3.1 lint crashes on JDK 17; app code still targets Java 17)
   - Materialize a release `.env` (`CLIENT_ID` + `TOKEN_PROXY_URL`, never `SECRET`)
   - Build signed split APKs
   - Fail if arm64 exceeds 30 MB
   - Upload arm64 (and armeabi-v7a when under 30 MB) to the GitHub Release

## IzzyOnDroid checklist

- [ ] Root `LICENSE` (MIT) and `THIRD_PARTY_NOTICES.md` present
- [ ] Fastlane metadata under `fastlane/metadata/android/en-US/` (title, short, full, icon)
- [ ] Phone screenshots in `fastlane/metadata/android/en-US/images/phoneScreenshots/`
- [ ] Tagged GitHub Release with developer-signed arm64 APK ≤30 MB
- [ ] Token proxy redeployed after `workers/token-proxy` changes

## Verification Checklist

```bash
dart format .
flutter analyze
flutter test
```

Smoke on device: sign in, Following tab, watch + chat send, notifications inbox after a followed channel goes live, native HLS failure falls back to embed.
