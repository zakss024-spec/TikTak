# TikTak

TikTak is an original global short-video social app concept. Android is the first target, built with Flutter and Dart.

## Current stage

The repository contains the Flutter UI scaffold, Android native project, GitHub Actions APK workflow, and the first Supabase integration. This is still an early development build, not a production-ready social video platform.

### Implemented in source

- Dark TikTak app shell and bottom navigation
- Initial vertical demo feed with sample video playback
- Liquid Glass surfaces and adjustable blur preference
- Auto Next and Auto Scroll preferences
- Local profile banner photo/video selection
- Discover topic UI and local video draft workflow
- Supabase Flutter client initialization using the project URL and a publishable client key
- Email/password sign-up and sign-in screen
- Auth session gate: signed-in users enter the app shell
- Supabase profile creation trigger on new Auth users
- Core database tables with Row Level Security (RLS)
- Private video Storage bucket and public profile-media bucket with owner-scoped upload policies
- GitHub Actions workflow for Flutter analysis and Android release APK builds

### Backend tables

- `profiles`
- `videos`
- `comments`
- `video_likes`
- `follows`
- `saved_videos`
- `notifications`
- `user_blocks`
- `content_reports`

### Not implemented yet

- Live server-backed video feed, likes, comments, follows, and saved-video screens
- Video upload/publish pipeline, transcoding, moderation review, and thumbnail generation
- Signed-URL playback integration in the Flutter feed
- Real-time notifications and messaging
- Automatic translation and language preference UI
- Creator download permissions and in-app download workflow
- Production account recovery, email/deep-link callback handling, and privacy/settings screens
- Production signing and seamless in-app updates

## Build APK

Open the **Actions** tab and run **TikTak Android APK** (or push to `main`). After the workflow succeeds, download the `TikTak-Android-APK` artifact.

The Android project includes the Kotlin `MainActivity` bridge and Gradle Kotlin DSL configuration. CI refreshes Flutter-generated Android support files, resolves packages, runs `flutter analyze`, builds a release APK, and uploads the artifact.

## Tech stack

- Flutter / Dart
- Kotlin Android bridge
- Supabase Auth, Postgres, Storage, and RLS
- SharedPreferences for local prototype settings

## Security

The Flutter client uses only a Supabase publishable key. Never place a Supabase secret/service-role key or Android signing key in this repository. Database and Storage access must remain protected by RLS and Storage policies.

## Important

A successful source commit does not mean an APK build or end-to-end sign-up test has passed. Check GitHub Actions for the latest build result before distributing an APK.
