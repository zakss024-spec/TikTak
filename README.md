# TikTak

TikTak is an original global short-video app concept. The first target is Android, built with Flutter and Dart.

## Current stage

This repository contains the initial Flutter UI scaffold and an Android APK build workflow. It is **not yet a production-ready social video platform**.

### Included in the first scaffold

- Dark TikTak app shell and bottom navigation
- Initial vertical feed UI with placeholder video cards
- Liquid Glass surface component with adjustable blur
- Settings UI for Auto Next, Auto Scroll, and blur intensity
- Profile header/cover layout placeholder
- GitHub Actions workflow to analyze and build a release APK artifact

### Not implemented yet

- Real video playback, upload, and feed API
- Auto Next based on actual video completion
- Clean video download without TikTak watermark
- Authentication, database, messaging, translation, moderation, and creator settings
- Functional profile banner upload and app icon customization

## Build APK

Open the **Actions** tab and run **TikTak Android APK** (or push to `main`). After the workflow succeeds, download the `TikTak-Android-APK` artifact.

The repository now includes the Android native project source (`android/`), including the Kotlin `MainActivity`, Android manifest, Gradle Kotlin DSL configuration, and app resources. CI refreshes Flutter-generated platform support files (including the Gradle wrapper), then runs `flutter analyze`, builds the release APK, and uploads it as an artifact. The APK is currently unsigned for public distribution; release signing and in-app updates will be configured later with a private signing key stored securely in GitHub Actions secrets.

## Tech stack

- Flutter / Dart
- Material 3 with custom glass surfaces
- SharedPreferences for local prototype settings
- Real video playback and media processing will be added with the feed implementation

## Important

Do not put API keys, signing keys, or private credentials in this repository.
