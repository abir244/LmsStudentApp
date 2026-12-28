# LMS Student App

An offline-first Flutter student application for the LMS API. It provides a
production-ready learning experience with secure authentication, cached
courses and lessons, local notes, notifications, background sync, and video
playback.

## Features

- Secure student login and refresh-token handling
- Offline-first course catalog and lesson progress
- Local SQLite cache with user-scoped logout cleanup
- Mutation queue and cursor-based sync
- Course details, lesson playback, and completion tracking
- Local-first notes with queued sync
- Notifications and unread-state management
- Responsive Material 3 UI for phone, tablet, desktop, and web
- Clear offline, loading, error, retry, and empty states

## Architecture

- `lib/features/*`: MVVM feature modules with Riverpod notifiers
- `lib/core/network`: Dio client, auth interceptor, API error mapping
- `lib/core/storage`: Secure storage and SQLite database
- `lib/core/sync`: Offline mutation queue and delta synchronization
- `lib/core/routing`: GoRouter authentication guards
- `lib/core/theme`: Shared Material 3 design tokens

## API

- Base URL: `https://jobs-task-api.bornocode.com/api/v1`
- WebSocket: `wss://jobs-task-api.bornocode.com/ws`
- API documentation: `https://jobs-task-api.bornocode.com/docs`

The API base URL can be overridden at build time:

```powershell
flutter run --dart-define=API_BASE_URL=https://your-api.example/api/v1
```

## Demo account

- Email: `student@lms.test`
- Password: `password123`

## Run locally

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

For Android builds, use JDK 17 and set `JAVA_HOME` to your JDK 17 installation.

## Git workflow

- Keep `main` releasable.
- Make focused changes on a feature branch.
- Use conventional commit messages.
- Run `flutter analyze`, `flutter test`, and a platform build before merging.
- Never commit secrets, local SDK paths, generated build output, or database files.
